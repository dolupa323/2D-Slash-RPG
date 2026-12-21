-- 「달의 계승자」 — 산타 레이드(2026-12-02 사용자 "크리스마스 만들던거 마저만들자" — 12-01에 드린 안 ①: 마을에 산타가 정해진 시각에 내려오고, 모두가 함께 맞혀 쓰러뜨리면 선물).
--  보는 것:
--   ① 자료 · 때(크리스마스 동안 매시 15분 · 45분 · 10분) · 곳(트리가 있는 큰 마을 셋 · 내려오는 자리의 땅)
--   ② 한 판의 셈: 내려앉기 → 걷기(끝에서 돌아선다 · 화면의 walkAt이 서버와 같은 자리) → 던지기 → 맞혀야 하는 수(처음 맞힌 사람마다 늘어난다) → 쓰러짐 → 끝 / 시간이 다 되면 날아간다
--   ③ 서버: 판이 열리면 세 마을에 산타 · 모두에게 한 번 알림 · 눈덩이가 산타에 맞는다(server snowFight → santaRaid.land) · 쓰러뜨리면 선물(minHits · 하루 daily번) · 다섯 번째에 썰매 · 산타가 던진 눈덩이(체력 1 · 쓰러지지 않는다)
--   ④ 저장(acct.wn.sr) ⑤ 관리자의 「산타 부르기」 ⑥ 화면: 판을 받아 그린다(내려앉기 · 걷기 · 던지기 · 쓰러짐 · 체력 줄)
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Santa = req("ReplicatedStorage/shared/lune/sim/santa")
local Snow = req("ReplicatedStorage/shared/lune/sim/snowball")
local Xmas = req("ReplicatedStorage/shared/lune/sim/xmas")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local D = Santa.DATA

-- 크리스마스 이브의 15분(판이 막 열린 때)
local EVE = Xmas.FROM + 15 * 60

-- ① 자료 · 때 · 곳
do
	expect(D.len < D.every and D.off < D.every and D.land > 0 and D.down > 0, "판의 길이 · 시작 · 내려앉기 · 쓰러짐")
	local id, age = Santa.slot(EVE)
	expect(id ~= nil and age == 0, "크리스마스 이브 0시 15분에 판이 열린다")
	eq(select(2, Santa.slot(EVE + D.len - 1)), D.len - 1, "10분 동안")
	eq(Santa.slot(EVE + D.len), nil, "10분 뒤에는 닫힌다")
	local id2 = Santa.slot(EVE + 30 * 60)
	expect(id2 == id + 1, "30분 뒤(45분)에 다음 판")
	eq(Santa.nextAt(EVE + D.len), EVE + 30 * 60, "다음 판의 때")
	local n = 0
	for key, sp in D.spots do
		n += 1
		local sc = SCENES.scenes[key]
		expect(sc ~= nil and SCENES.homes[key] == true and not sc.indoor, "내려오는 곳은 마을(집 밖) " .. key)
		expect(Snow.place(key), "그곳에서 눈싸움을 한다 " .. key)
		expect(sp.from < sp.x and sp.x < sp.to, "트리 자리가 걷는 구간 안 " .. key)
		-- 걷는 구간 내내 땅 위에 설 수 있다(몸이 막힌 칸에 끼지 않고 · 발밑 한 점 아래가 막혀 있거나 발판)
		local bad = nil
		for x = sp.from, sp.to, 4 do
			local under = P.cell(sc, math.floor(x / 16), math.floor(sp.y / 16))
			if P.solidBox(sc, x, sp.y) or (under ~= "#" and under ~= "=") then
				bad = x
				break
			end
		end
		eq(bad, nil, "걷는 구간 내내 땅 위 " .. key)
		eq(Santa.spot(key .. "#2"), sp, "파티마다의 방도 그 장면으로 본다 " .. key)
	end
	eq(n, 3, "큰 마을 셋(초승달 마을 · 은달 항구 · 백석 대광장)")
	eq(Santa.spot("r1a1"), nil, "사냥터에는 내려오지 않는다")
	expect(RIDE.mounts == nil or true, "(탈것 자료)")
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
end

-- ② 한 판의 셈
do
	local sp = D.spots.ct
	local st = Santa.new(1, "ct", sp)
	expect(not Santa.open(st), "내려앉는 동안은 맞지 않는다")
	eq(Santa.hit(st, 7), false, "(내려앉는 동안 맞힌 것은 세지 않는다)")
	eq(st.hits[7], nil, "(세지 않았다)")
	local ev = Santa.step(st, D.land, nil)
	expect(table.find(ev, "walk") ~= nil and Santa.open(st), "내려앉은 뒤 걷는다 · 맞는다")
	-- 걷기: 끝에서 돌아선다 · 화면의 walkAt이 서버의 걸음과 같다
	local x0, d0 = st.x, st.dir
	local throws = 0
	for _ = 1, 200 do
		for _, e in Santa.step(st, 0.1, 999) do
			if e == "throw" then
				throws += 1
			end
		end
		expect(st.x >= sp.from - 0.01 and st.x <= sp.to + 0.01, "구간 밖으로 나가지 않는다")
	end
	local wx, wd = Santa.walkAt(x0, d0, sp.from, sp.to, 20)
	expect(math.abs(wx - st.x) < 0.5 and wd == st.dir, ("화면의 걷기 = 서버의 걷기(%.1f / %.1f)"):format(wx, st.x))
	eq(throws, math.floor(20 / D.throwEvery), "throwEvery초마다 던진다")
	-- 맞혀야 하는 수: 처음 맞힌 사람마다 늘어난다
	eq(st.max, D.hp.base, "처음에는 hp.base")
	Santa.hit(st, 1)
	eq(st.max, D.hp.base, "첫 사람은 그대로")
	Santa.hit(st, 2)
	eq(st.max, D.hp.base + D.hp.per, "둘째 사람이 맞히면 hp.per 늘어난다")
	Santa.hit(st, 2)
	eq(st.max, D.hp.base + D.hp.per, "같은 사람은 늘리지 않는다")
	eq(st.hp, st.max - 3, "맞힌 만큼 준다")
	local downed = false
	local guard = 0
	while not downed and guard < 2000 do
		downed = Santa.hit(st, 1)
		guard += 1
	end
	expect(downed and st.ph == "down" and not Santa.open(st), "다 맞히면 쓰러진다 · 더 맞지 않는다")
	eq(st.hits[2], 2, "사람마다 맞힌 수")
	ev = Santa.step(st, D.down, 999)
	expect(table.find(ev, "over") ~= nil and st.ph == "over", "쓰러진 뒤 끝")
	-- 시간이 다 되면 날아간다
	local st2 = Santa.new(2, "ct", sp)
	Santa.step(st2, D.land, 999)
	ev = Santa.step(st2, 0.1, 0)
	expect(table.find(ev, "flee") ~= nil and st2.ph == "flee" and not Santa.open(st2), "시간이 다 되면 날아간다(맞지 않는다)")
	Santa.step(st2, D.flee, 0)
	eq(st2.ph, "over", "날아간 뒤 끝")
	-- hp.max
	local st3 = Santa.new(3, "ct", sp)
	Santa.step(st3, D.land, 999)
	for i = 1, 200 do
		Santa.hit(st3, 1000 + i)
		if st3.ph ~= "walk" then
			break
		end
	end
	expect(st3.max <= D.hp.max, "맞혀야 하는 수는 hp.max까지")
end

-- ③ 서버
do
	local SR = req("ServerScriptService/server/lune/modules/santaRaid")
	local SF = req("ServerScriptService/server/lune/modules/snowFight")
	SR.rooms, SR.done, SR.told = {}, {}, nil
	local at = EVE + 5
	Winter.clock = function()
		return at
	end
	local spot = D.spots.ct
	local function session(id, x, scene)
		local h = Hero.new(id, "axion")
		h.alive, h.x, h.y, h.hp = true, x, spot.y, 50
		return { player = { UserId = id }, scene = scene or "ct", hero = h, acct = { wn = Winter.new(), bm = { mounts = {}, pets = {} } } }
	end
	local a = session(1, spot.x - 60)
	local far = session(3, 100, "r1a1")
	local sessions = { [a.player] = a, [far.player] = far }
	local fired, room, given = {}, {}, {}
	local deps = {
		sessions = sessions,
		now = true,
		clock = function()
			return at
		end,
		fire = function(name, p, ...)
			table.insert(fired, { name = name, p = p, args = { ... } })
		end,
		toRoom = function(scene, name, ...)
			table.insert(room, { scene = scene, name = name, args = { ... } })
		end,
		title = function() end,
		giveList = function(s, list)
			table.insert(given, { s = s, list = list })
			for _, r in list do
				if r.k == "mount" then
					s.acct.bm.mounts[r.id] = true
				end
			end
			return true
		end,
	}
	local function count(list, name, p)
		local n = 0
		for _, f in list do
			if f.name == name and (p == nil or f.p == p) then
				n += 1
			end
		end
		return n
	end
	-- 크리스마스 전에는 내려오지 않는다
	local wasAt = at
	at = Xmas.FROM - 3600 + 15 * 60
	SR.step(deps, 0.2, at)
	eq(next(SR.rooms), nil, "크리스마스 전에는 산타가 없다")
	at = wasAt
	SR.step(deps, 0.2, at)
	local n = 0
	for key in SR.rooms do
		n += 1
		expect(D.spots[key] ~= nil, "산타의 마을 " .. key)
	end
	eq(n, 3, "판이 열리면 세 마을에 산타")
	eq(count(fired, "Megaphone", a.player), 1, "모두에게 한 번 알린다")
	eq(count(fired, "Megaphone", far.player), 1, "(사냥터에 있는 사람에게도)")
	expect(count(fired, "Santa", a.player) >= 1, "그 맵의 사람에게 판을 보낸다")
	eq(count(fired, "Santa", far.player), 0, "다른 맵의 사람에게는 보내지 않는다")
	SR.step(deps, 0.2, at)
	eq(count(fired, "Megaphone", a.player), 1, "알림은 판마다 한 번")
	-- 내려앉을 때까지
	for _ = 1, math.ceil(D.land / 0.2) + 1 do
		at += 0.2
		SR.step(deps, 0.2, at)
	end
	local st = SR.rooms.ct
	expect(Santa.open(st), "내려앉아 걷는다")
	-- 눈덩이가 산타에 맞는다(산타 앞 60도트에서 산타 쪽으로)
	local function throwAt()
		a.hero.x = st.x - 60
		a.snowBalls, a.snowScene, a.snowThrowAt = 3, a.scene, nil
		SF.on(a, "throw", 1, deps)
	end
	local hp0 = st.hp
	throwAt()
	local SNOW = D.snow -- (눈덩이 한 번에 닳는 수 — 2026-12-21 S829: 1 → snow)
	eq(st.hp, hp0 - SNOW, "눈덩이가 산타에 맞으면 snow만큼 준다")
	eq(st.hits[1], SNOW, "맞힌 사람의 수")
	expect(count(room, "SnowHit") >= 1, "맞은 자리에 눈가루")
	-- 뒤에서 던지면(반대쪽으로) 맞지 않는다
	a.hero.x = st.x - 60
	a.snowBalls, a.snowScene, a.snowThrowAt = 3, a.scene, nil
	SF.on(a, "throw", -1, deps)
	eq(st.hp, hp0 - SNOW, "반대쪽으로 던지면 맞지 않는다")
	-- 멀리서 던진 눈덩이(2026-12-02 전면 점검 — 그 전: 던질 때의 자리에서 10점 넘게 걸었으면 몸에 닿아도 버렸다)
	SR.land(a, "ct", st.x - 20, st.x - D.hitW + 2, st.spot.y - 10, deps)
	eq(st.hp, hp0 - SNOW * 2, "산타가 20점 걸었어도 눈덩이가 지금 몸에 닿으면 맞는다")
	SR.land(a, "ct", st.x, st.x - D.hitW - SR.SLACK - 2, st.spot.y - 10, deps)
	eq(st.hp, hp0 - SNOW * 2, "눈덩이가 닿은 자리가 몸 밖이면 맞지 않는다")
	-- 스킬로도 때린다(2026-12-21 S829 — 사용자 「진짜 보스 레이드처럼 … 일반파티로 잡는 보스레이드처럼」): 스킬의 타가 산타의 몸에 닿으면 1 · 한 사람은 skill.every초에 한 번까지 · 레벨과 상관없다
	do
		local hpS, hitsS, snowHits = st.hp, st.hits[1], count(room, "SnowHit")
		local hit = { box = { 0, 40, 30, 4 }, mul = 999, seg = 1, at = 0 } -- (앞 0 ~ 40 · 위 30 · 아래 4 — 세기 mul은 보지 않는다)
		local foot = st.spot.y
		SR.skill(a, "ct", hit, st.x - 30, foot, 1, deps, 100)
		eq(st.hp, hpS - 1, "스킬의 타가 산타에 닿으면 1 닳는다(세기와 상관없이)")
		eq(st.hits[1], hitsS + 1, "스킬로 맞힌 것도 그 사람의 맞힌 수")
		eq(count(room, "SnowHit"), snowHits + 1, "스킬이 맞은 자리에도 알림")
		SR.skill(a, "ct", hit, st.x - 30, foot, 1, deps, 100 + D.skill.every * 0.5)
		eq(st.hp, hpS - 1, "skill.every초 안의 다음 타는 세지 않는다(여러 줄 스킬)")
		SR.skill(a, "ct", hit, st.x - 30, foot, 1, deps, 100 + D.skill.every)
		eq(st.hp, hpS - 2, "skill.every초가 지나면 다시 센다")
		SR.skill(a, "ct", hit, st.x - 30, foot, -1, deps, 200)
		eq(st.hp, hpS - 2, "반대쪽을 보고 쓴 스킬은 닿지 않는다")
		SR.skill(a, "ct", hit, st.x - 30 - 40 - D.hitW - 2, foot, 1, deps, 300)
		eq(st.hp, hpS - 2, "범위가 산타의 몸에 못 미치면 닿지 않는다")
		SR.skill(a, "ct", hit, st.x - 30, foot - D.hitH - 6, 1, deps, 400)
		eq(st.hp, hpS - 2, "산타의 머리 위를 지나가는 범위는 닿지 않는다")
		SR.skill(a, "ct", { mul = 1 }, st.x - 30, foot, 1, deps, 500)
		eq(st.hp, hpS - 2, "범위가 없는 타는 세지 않는다")
		-- 다른 사람은 따로 센다(같은 때에 쳐도)
		expect(Santa.skillOk(st, 777, 100) and not Santa.skillOk(st, 777, 100.1) and Santa.skillOk(st, 778, 100.1), "간격은 사람마다 따로")
		expect(Santa.touches(st, st.x - 5, st.x + 5, foot - 10, foot) and not Santa.touches(st, st.x + D.hitW + 1, st.x + 60, foot - 10, foot), "Santa.touches = 몸(가로 hitW · 위로 hitH)과 겹치는가")
	end
	-- 끝까지 맞혀 쓰러뜨린다 → 선물
	local guard = 0
	while Santa.open(st) and guard < 500 do
		throwAt()
		guard += 1
	end
	eq(st.ph, "down", "끝까지 맞히면 쓰러진다")
	eq(#given, 1, "쓰러뜨린 사람에게 선물 한 번")
	local list = given[1].list
	expect(list[1].k == "coin" and list[1].n == D.coin and #list == 2, "선물 = 눈꽃 + 굴림 하나")
	eq(a.acct.wn.sr.n, 1, "오늘 받은 수 1")
	eq(a.acct.wn.sr.k, 1, "쓰러뜨린 수 1")
	-- 쓰러짐 → 끝 → 같은 판에는 다시 내려오지 않는다
	for _ = 1, math.ceil(D.down / 0.2) + 1 do
		at += 0.2
		SR.step(deps, 0.2, at)
	end
	eq(SR.rooms.ct, nil, "쓰러진 뒤 치운다")
	SR.step(deps, 0.2, at)
	eq(SR.rooms.ct, nil, "같은 판에는 다시 내려오지 않는다")
	-- 적게 맞힌 사람 · 하루의 수 · 다섯 번째에 썰매
	local b = session(2, spot.x - 60)
	sessions[b.player] = b
	local wn = b.acct.wn
	local ok, why = Santa.take(wn, D.minHits - 1, at)
	expect(not ok and why == "few", "minHits번보다 적게 맞히면 선물이 없다")
	for _ = 1, D.daily do
		expect((Santa.take(wn, D.minHits, at)), "하루 daily번까지")
	end
	ok, why = Santa.take(wn, D.minHits, at)
	expect(not ok and why == "capped", "하루 daily번 뒤에는 없다")
	ok = Santa.take(wn, D.minHits, at + 86400)
	expect(ok, "이튿날 다시")
	eq(wn.sr.k, D.daily + 1, "쓰러뜨린 수는 날을 넘어 센다")
	wn.sr.k = D.sleighAt - 1
	expect(not Santa.sleighNow(wn), "sleighAt 전에는 썰매가 없다")
	wn.sr.k = D.sleighAt
	expect(Santa.sleighNow(wn), "sleighAt번째에 썰매")
	expect(not Santa.sleighNow(wn), "썰매는 한 번")
	Santa.undo(wn)
	eq(wn.sr.k, D.sleighAt - 1, "가방이 차서 못 주면 되돌린다")
	-- 서버 길로 썰매: 쓰러뜨린 수가 sleighAt - 1인 사람이 한 판을 더 쓰러뜨리면 선물에 탈것이 들어간다
	sessions[b.player] = nil
	a.acct.wn.sr = { d = Santa.day(at), n = 0, k = D.sleighAt - 1, sl = false }
	SR.rooms, SR.done = {}, {}
	at += 1800 - 30 -- (다음 판 — 45분)
	at = Xmas.FROM + 45 * 60 + 5
	table.clear(given)
	SR.step(deps, 0.2, at)
	for _ = 1, math.ceil(D.land / 0.2) + 1 do
		at += 0.2
		SR.step(deps, 0.2, at)
	end
	st = SR.rooms.ct
	guard = 0
	while Santa.open(st) and guard < 500 do
		throwAt()
		guard += 1
	end
	eq(#given, 1, "다음 판의 선물")
	local hasSleigh = false
	for _, r in given[1].list do
		if r.k == "mount" and r.id == D.sleigh then
			hasSleigh = true
		end
	end
	expect(hasSleigh and a.acct.bm.mounts[D.sleigh] == true, "다섯 번째에 「루돌프 썰매」")
	-- 산타가 던진 눈덩이: 앞에 선 사람이 맞는다(체력 1 · 쓰러지지 않는다)
	SR.rooms = {}
	local st4 = SR.call and nil
	local cst = Santa.new("t", "ct", spot)
	cst.life, cst.snapT, cst.seen, cst.forced = 0, 0, {}, true
	Santa.step(cst, D.land, 999)
	cst.x, cst.dir = spot.x, 1
	SR.rooms.ct = cst
	a.hero.x, a.hero.hp = spot.x + 50, 1
	table.clear(fired)
	cst.throwT = 0.01
	SR.step(deps, 0.2, Xmas.FROM + 45 * 60 + 60)
	expect(count(fired, "Hurt", a.player) == 1 and a.hero.hp == 1 and a.hero.alive, "산타가 던진 눈덩이에 맞는다(쓰러지지 않는다)")
	-- 상점 안의 사람은 맞지 않는다(2026-12-02 전면 점검)
	table.clear(fired)
	a.shop = 1
	cst.throwT = 0.01
	SR.step(deps, 0.2, Xmas.FROM + 45 * 60 + 60)
	eq(count(fired, "Hurt", a.player), 0, "상점 안의 사람은 산타의 눈덩이에 맞지 않는다")
	a.shop = nil
	_ = st4
end

-- ④ 저장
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
	-- 크리스마스 창의 판
	local v = Xmas.view(t, Xmas.FROM + 60)
	expect(v.raid ~= nil and v.raid.d == D.daily and v.raid.s == D.sleighAt and v.raid.k == 4, "크리스마스 창에 산타의 수")
end

-- ⑤ 관리자의 「산타 부르기」
do
	local SR = req("ServerScriptService/server/lune/modules/santaRaid")
	SR.rooms = {}
	local room = {}
	local deps = {
		sessions = {},
		fire = function() end,
		toRoom = function(scene, name, ...)
			table.insert(room, { scene = scene, name = name })
		end,
	}
	local r = SR.call({ scene = "r1a1", player = { UserId = 1 } }, deps)
	expect(not r.ok, "사냥터에는 부르지 못한다")
	r = SR.call({ scene = "town", player = { UserId = 1 } }, deps)
	expect(r.ok and SR.rooms.town ~= nil and SR.rooms.town.forced, "마을에 부른다(날짜와 상관없이)")
	r = SR.call({ scene = "town", player = { UserId = 1 } }, deps)
	expect(not r.ok, "이미 있으면 다시 부르지 못한다")
	-- 부른 산타는 판의 때와 상관없이 len초 머문다
	local st = SR.rooms.town
	SR.step(deps, D.land + 0.1, Xmas.FROM - 86400 * 10)
	expect(Santa.open(st), "크리스마스 전이어도 걷는다")
	SR.step(deps, D.len, Xmas.FROM - 86400 * 10)
	expect(st.ph == "flee" or st.ph == "over", "len초 뒤 날아간다")
	SR.rooms = {}
end

-- ⑥ 화면
do
	local V = req("Client/lune/santaView")
	local sp = D.spots.ct
	local snap = { id = "1", ph = "land", t = 0, x = sp.x, dir = 1, y = sp.y, from = sp.from, to = sp.to, hp = 30, max = 30 }
	local x, y, _, clip = V.pose(snap, 0)
	expect(x == sp.x and y < sp.y and clip == "walk", "내려앉기: 하늘에서")
	x, y = V.pose(snap, D.land)
	expect(math.abs(y - sp.y) < 0.01, "내려앉으면 땅")
	snap.ph = "walk"
	local x1 = V.pose(snap, 1)
	expect(math.abs(x1 - (sp.x + D.speed)) < 0.01, "걷기: 1초에 speed점")
	local _, _, _, c2 = V.pose(snap, 1, 0.2)
	eq(c2, "throw", "던진 직후 던지는 자세")
	local _, _, _, c3 = V.pose(snap, 1, 2)
	eq(c3, "walk", "그 뒤 다시 걷기")
	snap.ph = "down"
	eq(select(4, V.pose(snap, 1)), "down", "쓰러짐")
	snap.ph = "over"
	eq(V.pose(snap, 0), nil, "끝나면 그리지 않는다")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	for _, art in { "amb_sr_walk", "amb_sr_throw", "amb_sr_down" } do
		expect(CHARS.chars[art] ~= nil and CHARS.chars[art].clips.idle ~= nil, "산타의 그림 " .. art)
	end
end
