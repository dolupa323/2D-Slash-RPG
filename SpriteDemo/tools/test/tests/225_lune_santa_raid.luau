-- 「달의 계승자」 — 산타 레이드(2026-12-02 S578 → 2026-12-21 S829b: 들어가서 잡는 레이드 —
--  사용자 「아니 마을에 뜨는 보스가 아니라 레이드로 입장해서 잡는 보스로 만들라는거야 일반스킬로 일반레이드하는」).
--  sim/santa.luau · server/lune/modules/santaRaid.luau · sim/room.luau(count · firm · noLoot · deadTime) · 공방 design/winter.js WINTER.xmas.raid · design/combat.js MOBS.xm_santa · design/maps.js xm_santa
--  보는 것:
--   ① 자료: 방 「산타의 눈밭」(쉬는 곳 · 파티마다 따로 · 나가는 문) · 산타 몬스터(맞은 횟수 · 멈칫하지 않음 · 드롭 없음 · 화면 위 막대) · 산타의 그림(지금 있는 걷기 · 던지기 · 쓰러짐) · 곡 · 썰매 · 굴림
--   ② 셈: 체력 = 사람 수 x hits · 진짜 스킬 타 하나에 1(레벨 · 장비와 상관없이) · 눈덩이를 던진다 · 쓰러뜨리면 "down" → down초 뒤 "back" · 시간이 다 되면 "gone" → "back" · 다시 나오지 않는다
--   ③ 서버: 입장(크리스마스 · 마을 · 혼자 / 같은 마을의 파티원 party명까지) · 선물(방의 모두 · 하루 daily번 · sleighAt번째에 썰매 · 가방이 차면 되돌림) · 돌아가는 자리 · 시간 초과
--   ④ 저장(acct.wn.sr) · 크리스마스 창의 수
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local Santa = req("ReplicatedStorage/shared/lune/sim/santa")
local Xmas = req("ReplicatedStorage/shared/lune/sim/xmas")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Party = req("ReplicatedStorage/shared/lune/sim/party")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local D = Santa.DATA
local W = D.words
local EVE = Xmas.FROM + 3600 -- 크리스마스 이브
local HIT = COMBAT.skills.ax_combo.hits[1]

local function hero(id: number, lv: number)
	local h = Hero.new(id, "axion")
	Hero.setLevel(h, lv)
	h.skills.ax_combo = 20
	Hero.recalc(h)
	h.alive, h.hp = true, h.maxHp
	return h
end
-- 산타 앞에 서서 진짜 스킬 타 한 번(1차 보스기의 첫 타) → 맞은 타의 목록 · 쓰러뜨린 목록
local function strike(room, h, mob)
	h.x, h.y, h.dir = mob.x - 14, mob.y, 1
	return room:skillHit(h, HIT, h.x, h.y, 1, 1, nil, "boss", "ax_combo")
end
local seq = 0
local function newRoom()
	seq += 1
	local key = D.scene .. "#" .. seq
	return Room.new(key, SCENES.scenes[key], Random.new(seq)), key
end

-- ① 자료
do
	local sc = rawget(SCENES.scenes, D.scene)
	expect(sc ~= nil, "방 " .. tostring(D.scene) .. "가 게임에 실렸다")
	expect(sc.santa == true and sc.rest == true and sc.inst == "party", "산타의 방 · 쉬는 곳(사냥터가 아니다) · 파티마다 따로")
	expect(not Room.huntRoom(sc), "사냥터로 치지 않는다(정예 · 이벤트 드롭 · 룬 드롭이 없다)")
	expect(SCENES.scenes[D.scene .. "#7"] == sc, "번호가 붙은 방도 같은 장면")
	expect(#sc.portals == 1 and sc.portals[1].to == "@home", "나가는 문 하나")
	expect(#sc.mobs == 1 and sc.mobs[1].kind == D.mob, "몬스터는 산타 하나")
	expect(sc.spawn.x < sc.mobs[1].x, "들어서는 자리는 산타의 왼쪽")
	local def = COMBAT.mobs[D.mob]
	expect(def ~= nil and def.count == true and def.firm == true and def.noLoot == true and def.bar == true, "산타: 맞은 횟수 · 멈칫하지 않음 · 드롭 없음 · 화면 위 막대")
	expect(def.atk and def.atk.shot and def.atk.shot.ball == true and def.atk.mul <= 1, "눈덩이를 던진다(약하게)")
	expect((def.deadTime or 0) >= D.down, "쓰러진 그림이 돌아갈 때까지 남는다")
	local c = CHARS.chars[def.sprite]
	expect(c ~= nil, "산타의 그림 " .. tostring(def.sprite))
	for _, clip in { "idle", "run", "atk", "death" } do
		expect(c and c.clips[clip] ~= nil and #c.clips[clip].frames > 0, "산타의 동작 " .. clip)
	end
	eq(MUSIC.scene[D.scene], D.music, "산타의 방의 곡")
	expect(MUSIC.tracks == nil or MUSIC.tracks[D.music] ~= nil, "그 곡이 실렸다")
	local sleigh = nil
	for _, m in RIDE.mounts or {} do
		if m.id == D.sleigh then
			sleigh = m
		end
	end
	expect(sleigh ~= nil, "썰매 탈것이 있다 " .. tostring(D.sleigh))
	local w = 0
	for _, e in D.roll do
		w += e.w
	end
	expect(w > 0 and #D.roll >= 2, "선물의 굴림")
	expect(D.hits >= 100 and D.party >= 2 and D.time > 60 and D.down > 0 and D.failBack > 0, "수(맞혀야 하는 수 · 사람 수 · 시간)")
	for _, k in { "enter", "enterParty", "start", "down", "gone", "got", "capped", "full", "off", "noTown", "partyNone", "busy", "info", "infoSub", "mine" } do
		expect(typeof(W[k]) == "string" and W[k] ~= "", "말 " .. k)
	end
end

-- ② 셈
do
	eq(Santa.hits(1), D.hits, "혼자 = hits")
	eq(Santa.hits(3), D.hits * 3, "셋 = hits x 3")
	eq(Santa.hits(99), D.hits * D.party, "party명까지만 센다")
	eq(Santa.hits(0), D.hits, "적어도 한 사람 몫")
	local room = newRoom()
	local mob = Santa.mobOf(room)
	expect(mob ~= nil and mob.kind == D.mob, "방에 산타가 있다")
	local R = Santa.setup(room, 2, 37)
	eq(mob.maxHp, D.hits * 2, "둘이 들어가면 체력 = hits x 2")
	eq(mob.hp, mob.maxHp, "가득")
	eq(mob.lv, 37, "레벨 = 가장 낮은 사람")
	expect(R == room.santa and R.state == "fight" and R.n == 2, "방의 판")
	mob.state, mob.t = "idle", 0
	-- 진짜 스킬 타: 레벨 200이 쳐도 · 레벨 10이 쳐도 타 하나에 1
	local big, small = hero(1, 200), hero(2, 10)
	local hp0 = mob.hp
	local out = strike(room, big, mob)
	expect(#out.hits >= 1, "스킬이 산타에 닿는다")
	local nBig = 0
	for _, e in out.hits do
		if e.mob == mob.id then
			nBig += 1
		end
	end
	eq(hp0 - mob.hp, nBig, "Lv.200의 타 하나에 1")
	expect(mob.state ~= "hit", "맞아도 멈칫하지 않는다(하던 동작 그대로)")
	hp0 = mob.hp
	out = strike(room, small, mob)
	local nSmall = 0
	for _, e in out.hits do
		if e.mob == mob.id then
			nSmall += 1
		end
	end
	expect(nSmall >= 1 and hp0 - mob.hp == nSmall, "Lv.10의 타 하나에도 1")
	-- 방이 도는 동안 눈덩이를 던진다(앞에 선 사람에게)
	local shot = false
	big.x, big.y = mob.x - 120, mob.y
	mob.cd, mob.state, mob.t = 0, "idle", 0
	for _ = 1, 600 do
		for _, e in room:step({ [big.id] = big }, 1 / 30) do
			if e.type == "shot" and e.kind == D.mob then
				shot = true
			end
		end
		if shot then
			break
		end
	end
	expect(shot, "산타가 눈덩이를 던진다")
	expect(big.alive, "(눈덩이에 쓰러지지 않는다)")
	-- 싸우는 동안은 일이 없다
	eq(Santa.step(room, 0.2), nil, "싸우는 동안은 일이 없다")
	-- 끝까지 맞혀 쓰러뜨린다 → 경험치 · 드롭 없음
	local xp0, guard, kills = big.xp, 0, nil
	while mob.hp > 0 and guard < 5000 do
		mob.state = if mob.state == "dead" then mob.state else "idle"
		local o = strike(room, big, mob)
		if #o.kills > 0 then
			kills = o.kills
		end
		guard += 1
	end
	expect(mob.hp <= 0 and mob.state == "dead", "맞혀야 하는 수를 다 맞히면 쓰러진다")
	expect(kills ~= nil and kills[1].xp == 0 and #kills[1].loot == 0, "쓰러뜨려도 경험치 · 드롭이 없다(선물은 서버가 준다)")
	eq(big.xp, xp0, "(경험치 그대로)")
	eq(#room.drops, 0, "(땅에 떨어진 것 없음)")
	eq(Santa.step(room, 0.2), "down", "쓰러뜨렸다 → down")
	expect(mob.away == true, "다시 나오지 않는다")
	eq(Santa.step(room, 0.2), nil, "한 번만 알린다")
	-- 쓰러진 그림은 down초 동안 남는다
	for _ = 1, math.floor((D.down - 1) * 10) do
		room:step({ [big.id] = big }, 0.1)
	end
	eq(mob.state, "dead", "down초가 되기 전에는 쓰러진 그림 그대로")
	local ev = nil
	for _ = 1, math.ceil(D.down / 0.2) + 2 do
		ev = ev or Santa.step(room, 0.2)
	end
	eq(ev, "back", "down초 뒤 밖으로")
	eq(Santa.step(room, 0.2), nil, "밖으로도 한 번만")
	for _ = 1, 400 do
		room:step({ [big.id] = big }, 0.1)
	end
	expect(mob.state == "gone" and mob.hp <= 0, "40초가 지나도 다시 나오지 않는다")
	-- 시간이 다 되면 날아간다
	local room2 = newRoom()
	local mob2 = Santa.mobOf(room2)
	Santa.setup(room2, 1, 50)
	eq(Santa.step(room2, D.time - 1), nil, "time초 전에는 그대로")
	eq(Santa.step(room2, 1), "gone", "time초가 되면 날아간다")
	expect(mob2.state == "gone" and mob2.away == true, "산타가 사라진다")
	eq(Santa.step(room2, D.failBack - 0.1), nil, "failBack초 전")
	eq(Santa.step(room2, 0.2), "back", "failBack초 뒤 밖으로")
	-- 판이 없는 방(산타의 방이 아닌 곳)에서는 아무 일도 없다
	eq(Santa.step({ mobs = {} }, 1), nil, "판이 없으면 아무 일도 없다")
end

-- ③ 서버
do
	local SR = req("ServerScriptService/server/lune/modules/santaRaid")
	local at = EVE
	local clockWas = Winter.clock
	Winter.clock = function()
		return at
	end
	local book = Party.newBook()
	local byUser, rooms, fired, moved, said, given = {}, {}, {}, {}, {}, {}
	local inst = 0
	local bagFull = false
	local World = {}
	World.moveGroup = function(group)
		for _, g in group do
			g[1].scene, g[1].hero.x, g[1].hero.y = g[2], g[3], g[4]
			table.insert(moved, { s = g[1], to = g[2], x = g[3], y = g[4] })
		end
	end
	World.snowDeps = function()
		return {
			giveList = function(s, list)
				if bagFull then
					return false
				end
				table.insert(given, { s = s, list = list })
				return true
			end,
		}
	end
	SR.install(World, {
		book = book,
		byUser = byUser,
		fire = function(name, p, ...)
			table.insert(fired, { name = name, p = p, args = { ... } })
		end,
		moveTo = function(s, to, x, y)
			s.scene, s.hero.x, s.hero.y = to, x, y
			table.insert(moved, { s = s, to = to, x = x, y = y })
		end,
		nextInst = function()
			inst += 1
			return inst
		end,
		roomOf = function(key)
			rooms[key] = rooms[key] or Room.new(key, SCENES.scenes[key], Random.new(inst + 100))
			return rooms[key]
		end,
		toRoom = function(key, name, ...)
			table.insert(said, { key = key, name = name, args = { ... } })
		end,
	})
	expect(typeof(World.santaEnter) == "function" and typeof(World.santaStep) == "function" and typeof(World.santaOut) == "function", "World에 셋이 붙는다")
	local function session(id: number, lv: number, scene: string?)
		local h = hero(id, lv)
		h.x, h.y = 200 + id, 176
		local s = { player = { UserId = id }, scene = scene or "town", hero = h, acct = { wn = Winter.new(), bm = { mounts = {}, pets = {} } } }
		byUser[id] = s
		return s
	end
	local function here(key)
		local list = {}
		for _, s in byUser do
			if s.scene == key then
				table.insert(list, s)
			end
		end
		return list
	end
	local function megaTo(p)
		local list = {}
		for _, f in fired do
			if f.name == "Megaphone" and f.p == p then
				table.insert(list, f.args[1])
			end
		end
		return list
	end
	-- 쓰러뜨린다(진짜 스킬 타로) → 방의 한 걸음
	local function down(key, s)
		local room = rooms[key]
		local mob = Santa.mobOf(room)
		local guard = 0
		while mob.hp > 0 and guard < 5000 do
			mob.state = if mob.state == "dead" then mob.state else "idle"
			strike(room, s.hero, mob)
			guard += 1
		end
		World.santaStep(key, room, here(key), 0.2)
		return room
	end
	local function wait(key, sec: number)
		for _ = 1, math.ceil(sec / 0.2) + 1 do
			World.santaStep(key, rooms[key], here(key), 0.2)
		end
	end

	local a = session(1, 120)
	-- 들어갈 수 없는 때
	at = Xmas.FROM - 3600
	local ok, why = World.santaEnter(a, false, false)
	expect(not ok and why == W.off, "크리스마스 전에는 「" .. W.off .. "」")
	at = Xmas.END + 60
	ok, why = World.santaEnter(a, false, false)
	expect(not ok and why == W.off, "크리스마스 뒤에도 닫혀 있다")
	at = EVE
	a.scene = "r1a1"
	ok, why = World.santaEnter(a, false, false)
	expect(not ok and why == W.noTown, "사냥터에서는 「" .. W.noTown .. "」")
	a.scene = "town"
	a.hero.alive = false
	ok, why = World.santaEnter(a, false, false)
	expect(not ok and why == W.busy, "쓰러져 있으면 들어가지 못한다")
	a.hero.alive = true
	ok, why = World.santaEnter(a, true, false)
	expect(not ok and why == W.partyNone, "파티가 없는데 「파티 입장」이면 「" .. W.partyNone .. "」")
	eq(#moved, 0, "(들어가지 못한 동안 아무도 옮기지 않았다)")

	-- 혼자 입장
	local x0, y0 = a.hero.x, a.hero.y
	ok, why = World.santaEnter(a, false, false)
	expect(ok and why == nil, "크리스마스 · 마을이면 들어간다")
	local key = a.scene
	expect(string.find(key, "^" .. D.scene .. "#%d+$") ~= nil, "새 방 " .. tostring(key))
	local room = rooms[key]
	local mob = Santa.mobOf(room)
	eq(mob.maxHp, D.hits, "혼자 = 체력 hits")
	eq(mob.lv, 120, "산타의 레벨 = 그 사람의 레벨")
	expect(a.santaBack and a.santaBack.scene == "town" and a.santaBack.x == x0 and a.santaBack.y == y0, "들어온 자리를 적어 둔다")
	expect(a.hero.x == SCENES.scenes[key].spawn.x and a.hero.y == SCENES.scenes[key].spawn.y, "방의 시작 자리에 선다")
	expect(#said == 1 and said[1].key == key and said[1].name == "Megaphone" and said[1].args[1] == W.start, "방에 「" .. W.start .. "」")
	-- 쓰러뜨린다 → 선물
	down(key, a)
	eq(#given, 1, "쓰러뜨리면 선물 한 번")
	expect(given[1].s == a and given[1].list[1].k == "coin" and given[1].list[1].n == D.coin and #given[1].list == 2, "선물 = 눈꽃 + 굴림 하나")
	eq(a.acct.wn.sr.n, 1, "오늘 받은 수 1")
	eq(a.acct.wn.sr.k, 1, "쓰러뜨린 수 1")
	expect(said[2] and said[2].args[1] == W.down, "방에 「" .. W.down .. "」")
	World.santaStep(key, room, here(key), 0.2)
	eq(#given, 1, "선물은 한 판에 한 번")
	-- down초 뒤 들어온 자리로
	wait(key, D.down)
	expect(a.scene == "town" and a.hero.x == x0 and a.hero.y == y0, "down초 뒤 들어온 마을의 그 자리로")
	eq(a.santaBack, nil, "(적어 둔 자리는 지운다)")

	-- 하루 daily번
	for i = 2, D.daily do
		expect((World.santaEnter(a, false, false)), "다시 들어간다 " .. i)
		down(a.scene, a)
		wait(a.scene, D.down)
	end
	eq(#given, D.daily, "하루 daily번까지 선물")
	expect((World.santaEnter(a, false, false)), "횟수를 다 써도 들어갈 수는 있다")
	local keyCap = a.scene
	table.clear(fired)
	down(keyCap, a)
	eq(#given, D.daily, "daily번 뒤에는 선물이 없다")
	expect(megaTo(a.player)[1] ~= nil and megaTo(a.player)[1] ~= "", "그 까닭을 알린다")
	eq(a.acct.wn.sr.k, D.daily, "쓰러뜨린 수는 받은 판만 센다")
	wait(keyCap, D.down)
	-- 이튿날 다시 · sleighAt번째에 썰매
	at = EVE + 86400
	a.acct.wn.sr.k = D.sleighAt - 1
	expect((World.santaEnter(a, false, false)), "이튿날 들어간다")
	table.clear(given)
	down(a.scene, a)
	local hasSleigh = false
	for _, r in given[1] and given[1].list or {} do
		if r.k == "mount" and r.id == D.sleigh then
			hasSleigh = true
		end
	end
	expect(hasSleigh, "선물을 sleighAt번 받으면 썰매")
	expect(a.acct.wn.sr.sl == true, "썰매를 받았다고 적는다")
	wait(a.scene, D.down)
	-- 가방이 차면 되돌린다
	local nWas, kWas = a.acct.wn.sr.n, a.acct.wn.sr.k
	bagFull = true
	expect((World.santaEnter(a, false, false)), "(가방이 찬 채 들어간다)")
	table.clear(fired)
	down(a.scene, a)
	expect(a.acct.wn.sr.n == nWas and a.acct.wn.sr.k == kWas, "가방이 차서 못 받으면 수를 되돌린다")
	eq(megaTo(a.player)[1], W.full, "「" .. W.full .. "」")
	bagFull = false
	wait(a.scene, D.down)

	-- 파티 입장: 같은 마을의 파티원만 · 체력 = 사람 수 x hits · 레벨 = 가장 낮은 사람
	local b, c, d = session(2, 45), session(3, 180, "ct"), session(4, 90)
	for _, s in { b, c, d } do
		assert(Party.invite(book, 1, s.player.UserId, at))
		assert(Party.accept(book, s.player.UserId, at))
	end
	d.hero.alive = false -- (쓰러져 있는 파티원은 데려가지 않는다)
	table.clear(moved)
	ok, why = World.santaEnter(a, true, false)
	expect(ok, "파티 입장: " .. tostring(why))
	local keyP = a.scene
	expect(b.scene == keyP, "같은 마을의 파티원이 함께 들어간다")
	expect(c.scene == "ct", "다른 맵의 파티원은 그대로")
	expect(d.scene == "town", "쓰러져 있는 파티원은 그대로")
	local mobP = Santa.mobOf(rooms[keyP])
	eq(mobP.maxHp, D.hits * 2, "둘 = 체력 hits x 2")
	eq(mobP.lv, 45, "산타의 레벨 = 가장 낮은 사람")
	expect(a.hero.x ~= b.hero.x, "(겹쳐 서지 않는다)")
	-- 둘이 함께 쓰러뜨린다 → 둘 다 선물(오늘의 수가 남은 사람만)
	table.clear(given)
	at = EVE + 86400 * 2 - 3600 * 12 -- (크리스마스 안의 다른 날 — a의 하루 수가 새로)
	if not Xmas.on(at) then
		at = EVE + 86400
		a.acct.wn.sr.n = 0
	end
	down(keyP, b)
	local got = {}
	for _, g in given do
		got[g.s] = true
	end
	expect(got[b] == true, "함께 있던 파티원도 선물")
	expect(got[a] == true or a.acct.wn.sr.n >= D.daily, "들어간 사람도 선물(오늘의 수가 남았으면)")
	wait(keyP, D.down)
	expect(a.scene == "town" and b.scene == "town", "둘 다 마을로")

	-- 사람 수는 party명까지
	d.hero.alive = true
	local extra = {}
	for i = 1, D.party + 2 do
		local s = session(100 + i, 60)
		extra[i] = s
	end
	local book2 = Party.newBook()
	_ = book2
	-- (파티의 사람 수 한도는 sim/party.luau가 정한다 — 여기서는 들어간 수만 본다)
	table.clear(moved)
	expect((World.santaEnter(a, true, false)), "파티 입장(여럿)")
	local nIn = 0
	for _, s in byUser do
		if s.scene == a.scene then
			nIn += 1
		end
	end
	expect(nIn >= 2 and nIn <= D.party, ("들어간 사람은 party명까지(%d)"):format(nIn))
	eq(Santa.mobOf(rooms[a.scene]).maxHp, D.hits * nIn, "체력 = 들어간 사람 수 x hits")

	-- 시간이 다 되면: 선물 없이 밖으로
	local keyT = a.scene
	table.clear(given)
	table.clear(said)
	World.santaStep(keyT, rooms[keyT], here(keyT), D.time + 1)
	expect(said[1] and said[1].args[1] == W.gone, "방에 「" .. W.gone .. "」")
	wait(keyT, D.failBack)
	eq(#given, 0, "못 잡으면 선물이 없다")
	expect(a.scene == "town", "밖으로")

	-- 문으로 나갈 때 돌아가는 자리
	a.santaBack = { scene = "town", x = 333, y = 176 }
	local to, bx, by = World.santaOut(a)
	expect(to == "town" and bx == 333 and by == 176, "문으로 나가면 들어온 자리")
	a.santaBack = { scene = "r1a1", x = 10, y = 10 }
	to, bx, by = World.santaOut(a)
	expect(SCENES.homes[to] == true and bx == SCENES.scenes[to].spawn.x, "적어 둔 곳이 마을이 아니면 그 사람의 마을")
	to = World.santaOut(a)
	expect(SCENES.homes[to] == true, "적어 둔 것이 없어도 마을로")

	-- 관리자의 확인(날짜와 상관없이)
	at = Xmas.FROM - 86400 * 30
	a.scene = "town"
	ok = World.santaEnter(a, false, true)
	expect(ok and string.find(a.scene, "^" .. D.scene .. "#") ~= nil, "관리자는 크리스마스 전에도 들어간다")
	Winter.clock = clockWas
end

-- ④ 저장 · 크리스마스 창
do
	local t = Winter.new()
	Santa.rec(t)
	t.sr.d, t.sr.n, t.sr.k, t.sr.sl = 20000, 2, 4, true
	local back = Winter.unpack(Winter.pack(t))
	expect(back.sr.d == 20000 and back.sr.n == 2 and back.sr.k == 4 and back.sr.sl == true, "산타의 기록이 저장된다")
	local fresh = Winter.unpack(Winter.pack(Winter.new()))
	expect(fresh.sr.k == 0 and fresh.sr.sl == false, "없으면 새 판")
	local odd = Santa.unpack({ d = "x", n = -3, k = 1.5, sl = "y" })
	expect(odd.d == -1 and odd.n == 0 and odd.k == 0 and odd.sl == false, "꼴이 이상하면 새 판")
	local v = Xmas.view(t, Xmas.FROM + 60)
	expect(v.raid ~= nil and v.raid.d == D.daily and v.raid.s == D.sleighAt and v.raid.k == 4, "크리스마스 창에 산타의 수")
	-- 하루의 수 · 썰매
	local wn = Winter.new()
	for _ = 1, D.daily do
		expect((Santa.take(wn, EVE)), "하루 daily번까지")
	end
	local ok, why = Santa.take(wn, EVE)
	expect(not ok and why == "capped", "daily번 뒤에는 없다")
	expect((Santa.take(wn, EVE + 86400)), "이튿날 다시")
	eq(wn.sr.k, D.daily + 1, "쓰러뜨린 수는 날을 넘어 센다")
	wn.sr.k = D.sleighAt - 1
	expect(not Santa.sleighNow(wn), "sleighAt 전에는 썰매가 없다")
	wn.sr.k = D.sleighAt
	expect(Santa.sleighNow(wn), "sleighAt번째에 썰매")
	expect(not Santa.sleighNow(wn), "썰매는 한 번")
	Santa.undo(wn)
	eq(wn.sr.k, D.sleighAt - 1, "되돌리기")
end
