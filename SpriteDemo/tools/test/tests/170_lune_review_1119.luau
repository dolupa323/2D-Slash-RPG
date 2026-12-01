-- 「달의 계승자」 — 2026-11-19 검토에서 고친 것(사용자: "코드레벨에서 간단하게 확인했을때는 정상인줄알았는데, 사실 여러가지 요소가 엮이면서 실제플레이에서는
--  잘못되는경우 이런케이스를 체크하고 저번에 룬 악용케이스처럼 뭔가 악용여지가 있는것들을 방지하고").
--  보는 것:
--   ① 캐릭터 고르기로 나가는 저장 중에 온 요청은 받지 않는다(World.gated — 저장 사이에 처리된 것이 저장에 빠져 물건이 둘이 되는 길)
--   ② 공중에 떠 있지 못한다(World.hoverStep): 발판 없는 공중에 3초 → 바로 아래 땅으로 · 떨어지는 중 · 사다리 · 보스가 쥔 동안은 아니다
--   ③ 채널의 방(r2a1#c2)에서도 달조각을 줍는다
--   ④ 서버가 옮긴 직후에 온 기술은 긴 보호를 끝내지 않는다
--   ⑤ 보상이 멈춘 사람 · 룬의 저주를 받은 사람이 깎은 몫은 파티원에게도 덜 간다
--   ⑥ 매크로 「다시 확인」: 보스 방에서는 청할 수 없다 · 스스로 청한 문제를 놓치면 3초 보호가 없다
--   ⑦ 굴려 둔 추가 옵션은 그 물건에만 · 캐릭터를 바꾸면 사라진다
--   ⑧ 스킬 내리기는 쓰러져 있으면 안 된다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Bond = req("ReplicatedStorage/shared/lune/sim/bond")

local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
	FireAllClients = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, book = {}, {}
local duringSave: (() -> ())? = nil
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data)
		if duringSave then
			local f = duringSave
			duringSave = nil
			f() -- (저장소에 쓰는 사이에 온 요청)
		end
		disk[id] = data
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local p = { UserId = 17001, Name = "검토손님", DisplayName = "검토손님", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local made = handlers.Chars(p, "create", "검토손님", "mooni")
handlers.Chars(p, "enter", made.id)
local s = World.session(p)
local function warps(): number
	local n = 0
	for _, m in sent do
		if m.name == "Warp" and m.player == p then
			n += 1
		end
	end
	return n
end

-- ---- ② 공중에 떠 있지 못한다 ----
do
	World.jump(p, "hunt")
	s.loading = nil
	local h = s.hero
	local scene = SCENES.scenes.hunt
	local ground = h.y
	eq(World.hoverStep(s), false, "땅 위: 아무 일도 없다")
	eq(s.air, nil, "땅 위에서는 세지 않는다")
	-- 발판 없는 공중(땅에서 40점 위)에 그대로
	h.y = ground - 40
	expect(not Room.physics.solidBox(scene, h.x, h.y), "(시험의 자리가 빈 곳이다)")
	local w0 = warps()
	eq(World.hoverStep(s), false, "뜬 첫 순간: 세기 시작")
	expect(s.air ~= nil, "뜬 때를 적는다")
	World.now += World.HOVER.max - 0.5
	eq(World.hoverStep(s), false, ("%.1f초: 아직"):format(World.HOVER.max - 0.5))
	World.now += 1
	eq(World.hoverStep(s), true, ("%d초를 넘겼다: 땅에 세운다"):format(World.HOVER.max))
	eq(h.y, ground, "바로 아래의 땅으로")
	eq(warps(), w0 + 1, "화면도 그리로 옮긴다(Warp 한 번)")
	-- 떨어지는 중(걸음마다 drop점 넘게 내려간다)은 아니다
	h.y = ground - 200
	World.hoverStep(s)
	local snapped = false
	for _ = 1, 6 do
		World.now += 1
		h.y += World.HOVER.drop + 4
		snapped = snapped or World.hoverStep(s)
	end
	eq(snapped, false, "떨어지는 중에는 세우지 않는다")
	-- 연달아 뛰는 사람(1초마다의 걸음에는 계속 공중으로 잡히지만 그 사이에 땅을 디딘 보고가 있다)은 세우지 않는다
	do
		h.y = ground
		World.hoverStep(s)
		local hop = false
		for _ = 1, 8 do
			s.trust = true
			handlers.Move(p, h.x, ground, 1, s.scene) -- 땅을 디딘 보고
			World.now += 0.5
			h.y = ground - 30 -- 뛰어오른 높이에서 1초 걸음이 돈다
			hop = hop or World.hoverStep(s)
			World.now += 0.5
		end
		eq(hop, false, "연달아 뛰는 사람은 세우지 않는다(8초 동안)")
		h.y = ground
		World.hoverStep(s)
	end
	-- (검토 ⑤) 공중에서 위아래로 조금씩 오가는 것(±3점)으로는 버티지 못한다 — 땅을 디딘 보고가 없으면 3초 뒤에 세운다
	do
		h.y = ground - 40
		World.hoverStep(s)
		local wig = false
		for i = 1, World.HOVER.max + 2 do
			World.now += 1
			h.y = ground - 40 + (if i % 2 == 0 then 3 else -3)
			if World.hoverStep(s) then
				wig = true
				break
			end
		end
		eq(wig, true, "위아래로 3점씩 오가도 세운다")
		eq(h.y, ground, "(바로 아래의 땅으로)")
	end
	-- (밤 검토) 스킬을 쓰는 중: 안 보는 것이 아니라 한도가 길다(HOVER.cast초) — 공중에서 스킬을 연달아 써도 끝내 세운다
	do
		h.y = ground - 40
		World.hoverStep(s)
		local keep = s.skill
		local snapAt = nil
		for i = 1, World.HOVER.cast + 2 do
			World.now += 1
			s.skill = { free = World.now + 5 } -- (내내 스킬을 쓰는 중)
			if World.hoverStep(s) then
				snapAt = i
				break
			end
		end
		s.skill = keep
		expect(snapAt ~= nil and snapAt > World.HOVER.max and snapAt <= World.HOVER.cast + 1, ("스킬을 쓰는 중: %d초에는 아직 · %d초쯤에는 세운다 — %s"):format(World.HOVER.max, World.HOVER.cast, tostring(snapAt)))
		eq(h.y, ground, "(스킬 중에도 바로 아래의 땅으로)")
	end
	-- (밤 검토) 땅속: 몸 상자가 막힌 칸에 걸린 채 3초면 가장 가까운 빈 자리로 꺼낸다
	do
		h.y = ground + 20
		if Room.physics.solidBox(scene, h.x, h.y) then
			local w1 = warps()
			eq(World.hoverStep(s), false, "땅속 첫 순간: 세기 시작")
			World.now += World.HOVER.max - 0.5
			eq(World.hoverStep(s), false, "땅속: 아직")
			World.now += 1
			eq(World.hoverStep(s), true, "땅속에 3초: 꺼낸다")
			eq(h.y, ground, "땅 위로")
			eq(warps(), w1 + 1, "화면도 그리로(Warp 한 번)")
			eq(s.buried, nil, "(센 것을 지운다)")
		else
			expect(false, "(시험의 자리가 땅속이 아니다 — 맵이 바뀌었다)")
		end
		h.y = ground
		World.hoverStep(s)
	end
	-- (검토 ⑤) 맵의 왼쪽 · 오른쪽 끝: 맵 밖의 칸을 땅으로 치지 않는다
	do
		local x0 = h.x
		for _, x in { 2, scene.w * 16 - 2 } do
			local tx = math.clamp(x // 16, 0, scene.w - 1)
			local y = ground - 60
			-- 그 끝의 칸이 정말 빈 곳일 때만 본다(끝에 벽을 세운 맵도 있다)
			if Room.physics.cell(scene, tx, y // 16) ~= "#" and Room.physics.cell(scene, tx, y // 16 + 1) ~= "#" then
				local on = World.grounded(scene, x, y)
				expect(not on, ("맵의 끝(x = %d)의 빈 공중: 땅 위로 치지 않는다"):format(x))
			end
		end
		h.x = x0
	end
	-- 보스가 쥐고 있는 동안은 아니다
	h.y = ground - 40
	h.airFree = true
	World.hoverStep(s)
	World.now += World.HOVER.max + 1
	eq(World.hoverStep(s), false, "보스가 쥔 동안(airFree)은 세우지 않는다")
	h.airFree = nil
	h.y = ground
	-- 사다리 위는 아니다
	local ladKey, lad = nil, nil
	for key, sc in SCENES.scenes do
		if sc.ladders and #sc.ladders > 0 and not sc.inst and not sc.sea and not ladKey then
			ladKey, lad = key, sc.ladders[1]
		end
	end
	expect(ladKey ~= nil, "사다리가 있는 맵이 있다")
	World.jump(p, ladKey)
	s.loading = nil
	h.x, h.y = lad.x, (lad.top + lad.bottom) / 2
	World.hoverStep(s)
	World.now += World.HOVER.max + 1
	eq(World.hoverStep(s), false, "사다리에 매달린 동안은 세우지 않는다")
end

-- ---- ③ 채널의 방에서도 달조각 ----
do
	local shard = nil
	for _, x in Bond.DATA.shards do
		local sc = SCENES.scenes[x.scene]
		if sc and sc.mobs and #sc.mobs > 0 and not sc.inst and not shard then
			shard = x
		end
	end
	expect(shard ~= nil, "사냥터에 놓인 달조각이 있다")
	local key = shard.scene .. "#c2"
	expect(World.jump(p, key), "채널 2의 방으로 간다 " .. key)
	s.loading = nil
	local h = s.hero
	expect(not h.bond.shard[shard.id], "(아직 줍지 않았다)")
	h.x, h.y = shard.x, shard.y
	s.trust = true
	handlers.Move(p, shard.x, shard.y, 1, s.scene)
	expect(h.bond.shard[shard.id] == true, "채널 2의 방(" .. key .. ")에서 달조각을 줍는다")
	eq(Bond.touchShard({ shard = {} }, SCENES.base(key), shard.x, shard.y), shard.id, "방의 이름은 그 맵의 이름으로 견준다")
end

-- ---- ④ 서버가 옮긴 직후에 온 기술 ----
do
	World.jump(p, "hunt")
	expect(s.loading ~= nil, "옮긴 직후: 긴 보호 중")
	local h = s.hero
	handlers.Skill(p, "c_hero", 1, h.x, h.y, 1)
	expect(s.loading ~= nil, "옮긴 직후에 온 기술(옮겨지기 전에 떠난 것일 수 있다)은 긴 보호를 끝내지 않는다")
	World.now += 3
	handlers.Skill(p, "c_hero", 1, h.x, h.y, 1)
	eq(s.loading, nil, "조금 지난 뒤의 기술은 그 전처럼 화면이 열린 것으로 친다")
end

-- ---- ⑧ 스킬 내리기: 쓰러져 있으면 안 된다 ----
do
	local h = s.hero
	h.level, h.job = 60, 2
	Hero.recalc(h)
	h.sp = 30
	local id = nil
	-- 추천대로 찍은 뒤 내릴 수 있는 스킬 하나를 고른다
	Hero.autoSkill(h)
	for sid in h.skills do
		if Hero.canSkillDown(h.class, h.job, h.skills, sid) then
			id = id or sid
		end
	end
	expect(id ~= nil, "내릴 수 있는 스킬이 있다")
	if id then
		local lv = Hero.skillLevel(h, id)
		h.alive = false
		handlers.SkillDown(p, id, 1)
		eq(Hero.skillLevel(h, id), lv, "쓰러져 있으면 스킬을 내리지 못한다")
		h.alive = true
		s.skill = nil
		handlers.SkillDown(p, id, 1)
		eq(Hero.skillLevel(h, id), lv - 1, "살아 있으면 내린다")
	end
end

-- ---- ⑦ 굴려 둔 추가 옵션 ----
do
	local h = s.hero
	local it = { id = 7, ex = { old = true } }
	local other = { id = 7, ex = { old = true } } -- 번호가 같은 다른 물건(가방을 다시 풀면 번호가 1부터라 겹칠 수 있다)
	s.reroll = { id = 7, ex = { new = true }, item = it }
	local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	local find = Bag.find
	Bag.find = function(_, id)
		return if id == 7 then other else nil
	end
	handlers.Item(p, "rerollPick", 7, "after")
	expect(other.ex.old == true and other.ex.new == nil, "번호가 같아도 굴린 그 물건이 아니면 새 옵션을 넣지 않는다")
	Bag.find = function(_, id)
		return if id == 7 then it else nil
	end
	handlers.Item(p, "rerollPick", 7, "after")
	expect(it.ex.new == true, "굴린 그 물건에는 넣는다")
	Bag.find = find
	s.reroll = { id = 7, ex = { new = true }, item = it }
	s.cineOn = { x = true }
	h.alive = true
end

-- ---- ① 나가는 저장 중에 온 요청 ----
do
	World.jump(p, "town")
	s.loading = nil
	local h = s.hero
	h.money = 5000
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local man = nil
	for _, n in SCENES.scenes.town.npcs do
		if n.id == "coachman" then
			man = n
		end
	end
	h.x, h.y = man.x - 10, man.y
	local got: any = "none"
	local sceneDuring = nil
	duringSave = function()
		got = handlers.Coach(p, "r1bv") -- 저장소에 쓰는 사이에 역마차를 탄다
		sceneDuring = s.scene
	end
	local back = handlers.Chars(p, "leave")
	expect(back and back.select ~= nil, "캐릭터 고르기로 나왔다")
	eq(got, nil, "나가는 중에 온 요청은 받지 않는다(대답 없음)")
	eq(SCENES.base(sceneDuring), "town", "나가는 중에는 맵도 옮겨지지 않는다")
	eq(s.leaving, nil, "다 나오면 표시를 지운다")
	eq(s.hero, nil, "캐릭터에서 나왔다")
	eq(s.reroll, nil, "굴려 둔 추가 옵션은 다음 캐릭터로 넘어가지 않는다")
	eq(s.cineOn, nil, "본 컷신의 표시도 넘어가지 않는다")
	local saved = disk[p.UserId]
	expect(saved ~= nil, "저장됐다")
	handlers.Chars(p, "enter", made.id)
	expect(s.hero ~= nil, "다시 들어온다")
	eq(s.hero.money, 5000, "달돈은 그대로(나가는 중의 역마차 삯이 빠지지 않았다)")
	expect(Coach.fare("town", "r1bv") ~= nil, "(그 길은 탈 수 있는 길이다)")
	-- 역마차의 갈 곳은 맵의 이름으로만(방 번호를 붙여 보내도 그 맵으로 — 혼자만의 방이 따로 지어지지 않는다)
	do
		World.jump(p, "town")
		s.loading = nil
		local h2 = s.hero
		h2.x, h2.y = man.x - 10, man.y
		local r = handlers.Coach(p, "r1bv#77")
		expect(r and r.ok, "방 번호를 붙인 이름도 그 맵의 정류장으로 탄다")
		expect(string.find(s.scene, "#77", 1, true) == nil and SCENES.base(s.scene) == "r1bv", "닿은 곳은 그 맵(방 번호가 붙은 방이 아니다) — " .. tostring(s.scene))
	end
end

-- ---- ⑥ 매크로 「다시 확인」 ----
do
	local AUTO = req("ReplicatedStorage/shared/lune/sim/macro").DATA.auto -- (매크로 확인 문제는 설계에서 껐다 — 2026-12-01 밤 S571 · 이 칸은 「다시 확인」의 셈을 보므로 켜 놓고 본다 — 끝에서 되돌린다)
	local QUIZ_WAS = AUTO.quiz
	AUTO.quiz = true
	World.jump(p, "town")
	s.loading = nil
	World.tick(1.1) -- (매크로 확인은 서버의 1초 걸음에서 시작한다)
	local st = s.macro
	expect(st ~= nil, "매크로 확인의 상태가 있다")
	local bossKey = nil
	for key, sc in SCENES.scenes do
		if sc.bosses and #sc.bosses > 0 and not bossKey then
			bossKey = key
		end
	end
	expect(bossKey ~= nil, "보스 방이 있다")
	st.saved.stopped, st.saved.stopUntil, st.check = true, 0, nil
	World.jump(p, bossKey)
	s.loading = nil
	local r = handlers.Macro(p, "again")
	expect(r and r.check == nil and st.check == nil, "보스 방에서는 「다시 확인」을 청해도 문제가 뜨지 않는다 " .. bossKey)
	World.jump(p, "town")
	s.loading = nil
	r = handlers.Macro(p, "again")
	expect(r and r.check ~= nil, "마을에서는 뜬다")
	if r and r.check then
		local wrong = {}
		for i, cell in r.check.cells do
			if not table.find(r.check.top, cell.kind) and #wrong < 3 then
				table.insert(wrong, i)
			end
		end
		s.hero.invuln = 0
		local last = nil
		for _ = 1, 3 do
			last = handlers.Macro(p, "answer", r.check.token, wrong)
		end
		expect(last and last.result == "fail", "세 번 틀리면 놓침")
		eq(s.hero.invuln, 0, "스스로 청한 문제를 놓치면 3초 보호가 없다(되풀이해 내내 맞지 않는 길)")
	end
	st.saved.stopped, st.saved.stopUntil, st.check = false, 0, nil
	AUTO.quiz = QUIZ_WAS
end

-- ---- ⑤ 보상이 멈춘 사람이 깎은 몫 ----
do
	local function run(setup): number
		local scene = table.clone(SCENES.scenes.hunt)
		scene.mobs = { scene.mobs[1] }
		local room = Room.new("hunt", scene, Random.new(9))
		local a, b = Hero.new(17011, "axion"), Hero.new(17012, "riven")
		local mob = room.mobs[1]
		a.x, a.y, a.invuln = mob.x, mob.y, 99
		b.x, b.y, b.invuln = mob.x + 20, mob.y, 99
		local heroes = { [17011] = a, [17012] = b }
		for _ = 1, 200 do
			room:step(heroes, 1 / 20)
			if mob.state ~= "spawn" and mob.state ~= "gone" and mob.state ~= "dead" then
				break
			end
		end
		room.matesOf = function()
			return { a, b }
		end
		setup(a, b)
		local xp0 = b.xp
		local out = room:skillHit(a, { box = { -400, 400, 200, 200 }, mul = 9999, seg = 1, at = 0 }, a.x, a.y, 1, 1, { a, b })
		expect(#out.kills == 1, "한 방에 잡는다")
		return b.xp - xp0
	end
	local plain = run(function() end)
	expect(plain > 0, ("보통: 곁의 파티원도 경험치를 받는다(%d)"):format(plain))
	local stopped = run(function(a)
		a.noReward, a.rewardStop = true, true
	end)
	local pending = run(function(a)
		a.noReward = true -- pending check only (not stopped)
	end)
	expect(pending == plain, "pending macro check on the hitter: mates still get their share")
	eq(stopped, 0, "보상이 멈춘 사람이 잡은 것은 곁의 파티원에게도 가지 않는다")
	local capped = run(function(a)
		a.huntCap = true
	end)
	eq(capped, 0, "하루 사냥 시간이 다 된 사람이 잡은 것도")
	local cursed = run(function(a)
		a.curse = 0.5
	end)
	expect(cursed > 0 and cursed <= math.ceil(plain * 0.5) + 1, ("룬의 저주 50%%: 파티원의 몫도 절반(%d → %d)"):format(plain, cursed))
end

-- ---- (review 4) sort keeps locks / luna hold / rift is not rest ----
do
	local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	local Items = req("ReplicatedStorage/shared/lune/sim/items")
	local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
	local hh = Hero.new(17021, "axion")
	for i = 1, #hh.use do
		hh.use[i] = false
	end
	local stack = Items.goods("potion1").stack
	hh.use[5] = { item = "potion1", n = 3, lock = true }
	hh.use[2] = { item = "potion1", n = 4 }
	hh.use[9] = { item = "potion1", n = 2, lock = true }
	expect(Bag.sort(hh, "use"), "sort the use tab")
	local lockedN, freeN, lockedStacks = 0, 0, 0
	for _, st in hh.use do
		if st and st.item == "potion1" then
			if st.lock then
				lockedN += st.n
				lockedStacks += 1
			else
				freeN += st.n
			end
		end
	end
	eq(lockedN, 5, "sort: locked count stays locked (3 + 2)")
	eq(freeN, 4, "sort: unlocked count stays unlocked")
	expect(stack < 5 or lockedStacks == 1, "sort: locked stacks merge among themselves")
	eq(Bag.countFree(hh, "potion1"), 4, "sort: only the unlocked ones can leave the bag")
	-- luna hold: busy blocks for at most 60 s
	local fake = { lunaBusy = true }
	expect(World.lunaHeld(fake) == true, "luna hold: busy")
	fake.lunaSeen = -1e9 -- (seen long ago)
	expect(World.lunaHeld(fake) == false, "luna hold: a flag stuck for over 60 s no longer blocks")
	fake.lunaBusy = false
	expect(World.lunaHeld(fake) == false, "luna hold: cleared")
	-- macro: a rift room is not rest
	local st = Macro.new(1000, nil)
	st.restEnter = 1000
	Macro.tick(st, 1000 + Macro.REST_STAY + 5, { hunt = false, rift = true }, function() return 0.5 end)
	expect(st.rest ~= 1000 + Macro.REST_STAY + 5, "macro: time in a rift room does not count as rest")
	local st2 = Macro.new(1000, nil)
	st2.restEnter = 1000
	Macro.tick(st2, 1000 + Macro.REST_STAY + 5, { hunt = false }, function() return 0.5 end)
	eq(st2.rest, 1000 + Macro.REST_STAY + 5, "macro: a town still counts as rest")
end

-- ---- server review 2 (2026-11-19 evening): entry while a macro check is up / the shop flag across characters ----
do
	local s2 = World.session(p)
	expect(s2.hero ~= nil, "(still in the world)")
	if s2.hero then
		s2.loading = nil
		s2.hero.inCheck = true
		local r = handlers.Rift(p, "enter", "none")
		expect(typeof(r) == "table" and r.ok == false and r.why == World.CHECK_FIRST, "rift / dungeon entry is refused while a macro check is up - " .. tostring(r and r.why))
		local w = handlers.Week(p, "enter", "none", "normal", false)
		expect(typeof(w) == "table" and w.ok ~= true and w.why == World.CHECK_FIRST, "weekly boss entry is refused while a macro check is up - " .. tostring(w and w.why))
		s2.hero.inCheck = nil
		local r2 = handlers.Rift(p, "enter", "none")
		expect(typeof(r2) == "table" and r2.why ~= World.CHECK_FIRST, "without the check the usual answer comes back - " .. tostring(r2 and r2.why))
		-- the shop flag belongs to the character that left
		s2.shop = World.now
		handlers.Chars(p, "leave")
		eq(s2.shop, nil, "character select clears the shop flag (the next character is not a ghost)")
		eq(s2.hero, nil, "(left to character select)")
	end
end

-- ---- the tick guard (2026-11-19 night): one session / one room failing does not stop the rest of the tick on the real server ----
do
	eq(World.guard, false, "tests run unguarded (errors must show in tests) - only server/lune/boot.luau turns the guard on")
	local okOff = pcall(World.guarded, "t", function() error("boom") end)
	expect(not okOff, "guard off: the error escapes")
	local keepFail, seen, what = World.tickFail, nil, nil
	World.tickFail = function(w, err) what, seen = w, err end
	World.guard = true
	local calls = 0
	local okOn = pcall(World.guarded, "session", function() error("boom", 0) end)
	expect(okOn, "guard on: the error does not escape")
	eq(what, "session", "the failure is reported with its place")
	expect(tostring(seen) == "boom", "and with its message - " .. tostring(seen))
	World.guarded("room", function(a, b) calls += a + b end, 2, 3)
	eq(calls, 5, "guard on: a healthy step runs with its arguments")
	World.guard = false
	World.tickFail = keepFail
	expect(typeof(World.stepSession) == "function" and typeof(World.stepRoom) == "function", "the two guarded steps exist")
end
