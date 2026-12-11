-- 「달의 계승자」 — 깨어난 검은 뿔: 11지역 단풍 계곡의 주간 보스(2026-12-10 S710 · 2026-12-11 S720 사용자 "단풍도 바로열리는거야"로 지역과 함께 열었다 — 그 전: 관리자만)
--  사용자 2026-12-10: (물음 「11지역에 보스를 넣을까요?」에) "설계마치면 바로작업도 들어가"
--  보는 것: ① 자료(문 = 단풍 아래(r11d4) · 방 잘린 뿌리 밑 · 보스 퀘스트 = 촌장 홍엽의 「깨어나는 골짜기」(첫 메인 뒤 Lv.190) · 공개 · 동작(Aether) · 기믹의 자세 · 보상 · 칭호 · 주화)
--   ② 뿌리 다시 감기: 뿔이 울부짖는 동안 맞지 않는다 · 살아 있는 사람 수만큼(셋까지) 뿌리 곁에 1.5초 — 뿔이 휘청(받는 피해 1.3배) · 못 하면 최대 체력의 85%(트루) · 혼자면 뿌리 하나
--   ③ 붉은 낙인: 터지는 자리 안의 사람 수로 나눠 맞는다(모이면 산다) · 멀리 떨어진 사람은 맞지 않는다 · 혼자면 낙인이 없다
--   ④ 하드: 뿌리 시간이 짧고 · 낙인에 맞은 사람은 8초 동안 회복을 받지 못한다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Root = req("ReplicatedStorage/shared/lune/sim/rootgim")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("blackhorn")
expect(b ~= nil and b.room == "r11fd" and b.quest == "wq16" and b.door.scene == "r11d4" and b.boxRoom == "wkbox_horn", "검은 뿔: 방 잘린 뿌리 밑 · 보스 퀘스트 · 문은 단풍 아래 · 보상의 방")
expect(b ~= nil and not b.dev, "공개한 보스(2026-12-11 S720 — 그 전 S710 ~ S719: release false = 관리자만)")
expect(b ~= nil and b.normal.need == 190 and b.hard.need == 195, "노말 Lv.190 · 하드 Lv.195")
local door
for _, p in SCENES.scenes.r11d4.portals do
	if p.weekly == "blackhorn" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq16", "단풍 아래의 보스 문")
local def = COMBAT.mobs.blackhorn
local G = def.story.gimmick
expect(G ~= nil and G.mod == "root" and #G.bind.sprouts == 3, "기믹: 뿌리 셋 · 붉은 낙인")
expect(def.speed > 0 and def.story.keep < 999, "걷는다 — 땅에 박혀 서 있지 않다(2026-12-11 S718 사용자 \"보스들 다 땅에박혀있고 다 잔재랑똑같아\")")
do
	local kinds = {}
	for _, p in def.story.patterns do
		if p.dash then kinds.dash = true end
		if p.leap then kinds.leap = true end
		expect(not p.spots, "서서 바닥에 표시를 뿌리는 패턴(잔재의 꼴)이 없다 — " .. p.id)
	end
	expect(kinds.dash and kinds.leap, "내달리고(돌진) · 뛰어오른다(도약)")
end
local scene = SCENES.scenes.r11fd
for _, sx in G.bind.sprouts do
	expect(sx > 32 and sx < scene.w * 16 - 32, "뿌리는 방 안 — " .. sx)
end
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "run", "gore", "upper", "charge", "stuck", "leap", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
for _, p in def.story.patterns do
	if p.clip then
		expect(char and char.clips[p.clip] ~= nil, ("패턴 %s의 동작 %s"):format(p.id, p.clip))
	end
end
local A = def.story.anim
expect(A.poses and A.poses.cry and A.poses.cry[1] == "roar" and A.poses.stagger and A.poses.stagger[1] == "death", "기믹의 자세: 울부짖음 = 포효의 한 장 · 휘청 = 쓰러짐의 한 장")
local q = Quests.def("wq16")
expect(q ~= nil and q.after == "r11m1" and q.giver == "leafelder" and q.lv == 190, "보스 퀘스트: 촌장 홍엽의 「깨어나는 골짜기」 — 첫 메인(r11m1) 뒤 Lv.190부터")
expect(q ~= nil and q.playable ~= false, "보스 퀘스트를 받을 수 있다(2026-12-11 S720 — 그 전: 받을 수 없었다)")
do
	local hero = { alive = true, level = 190, quests = { r11m1 = { done = true, c = {} }, wq16 = { done = true, c = {} } }, rift = {} }
	eq(Weekly.canEnter(hero, b, "normal", os.time()), nil, "보스 퀘스트를 끝낸 Lv.190은 노말에 들어간다")
	expect(Weekly.canEnter(hero, b, "hard", os.time()) ~= nil, "Lv.190은 하드에 못 들어간다(하드 Lv.195)")
	hero.level = 195
	eq(Weekly.canEnter(hero, b, "hard", os.time()), nil, "Lv.195은 하드에 들어간다")
end
local function findId(t, id: string, seen)
	if typeof(t) ~= "table" or seen[t] then
		return nil
	end
	seen[t] = true
	if t.id == id then
		return t
	end
	for _, v in t do
		local hit = findId(v, id, seen)
		if hit then
			return hit
		end
	end
	return nil
end
local medal = findId(ITEMS, "horn_medal", {})
expect(medal ~= nil and medal.slot == "medal" and medal.stage == 190, "단풍 뿔 훈장(Lv.190 훈장)")
for _, id in { "etc_bh_shard", "etc_bh_sap", "etc_bh_coin" } do
	expect(findId(ITEMS, id, {}) ~= nil, "보스 주화의 아이템 " .. id)
end

-- ---- 방 ----
local FLOOR = scene.spawn.y
local function open(seed: number, xs, mode: string?)
	local room = Room.new("r11fd#wn" .. seed, scene, Random.new(seed))
	room.weeklyMode = mode
	local heroes = {}
	for i, x in xs do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 195)
		p.x, p.y = x, FLOOR
		heroes[p.id] = p
	end
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "blackhorn" then
			boss = m
		end
	end
	if boss then
		boss.state, boss.t = "idle", 0 -- (나타나는 동안(spawn)은 기믹이 돌지 않는다 — 다 나타난 뒤부터 본다)
	end
	return room, heroes, boss
end
-- 패턴이 끼어들지 않게(쉬는 틈만 늘린다 — 울부짖음 · 휘청은 기믹이 이끈다)
local function run(room, heroes, seconds: number, events, keep, boss)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, p in heroes do
			if keep and keep[p.id] then
				p.x, p.y = keep[p.id], FLOOR
			end
			p.hp = if p.alive then math.max(p.hp, 1) else p.hp
		end
		if boss then
			boss.rest = 99
		end
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end
local function find(ev, k: string, hero)
	for _, e in ev do
		if e.type == "gim" and e.k == k and (hero == nil or e.hero == hero) then
			return e
		end
	end
	return nil
end
local function hurtOf(ev, id): number
	local n = 0
	for _, e in ev do
		if e.type == "hurt" and e.hero == id then
			n += e.dmg
		end
	end
	return n
end
local S1, S2 = G.bind.sprouts[1], G.bind.sprouts[3]

-- ---- ② 뿌리 다시 감기 ----
do
	-- 둘이 각자 다른 뿌리 곁에 선다
	local room, heroes, m = open(1, { 300, 600 })
	expect(m ~= nil and m.root ~= nil, "검은 뿔이 선다(기믹의 셈이 붙었다)")
	local a, c
	for _, h in heroes do
		if h.x == 300 then
			a = h
		else
			c = h
		end
	end
	m.root.brandT = 999
	m.root.bindT = 0.05
	local keep = { [a.id] = 300, [c.id] = 600 }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local bind = find(ev, "bind")
	expect(bind ~= nil and bind.need == 2 and m.state == "cry", "뿔이 울부짖는다 — 뿌리 둘을 감아야 한다")
	expect(Root.immune(room, m), "울부짖는 동안은 맞지 않는다")
	eq(Root.dmgIn(room, m, 100), 0, "울부짖는 동안 받는 피해 0")
	-- 한 뿌리만 감으면 모자란다
	keep[a.id] = S1
	ev = {}
	run(room, heroes, G.bind.hold + 0.3, ev, keep, m)
	expect(m.root.bind ~= nil and find(ev, "bound") == nil, "한 뿌리만 감으면 뿔이 휘청이지 않는다")
	-- 둘이 같은 뿌리에 서도 모자란다(감긴 뿌리는 하나)
	keep[c.id] = S1 + 8
	ev = {}
	run(room, heroes, G.bind.hold + 0.3, ev, keep, m)
	expect(m.root.bind ~= nil and find(ev, "bound") == nil, "둘이 한 뿌리에 서면 여전히 하나")
	-- 다른 뿌리로
	keep[c.id] = S2
	ev = {}
	run(room, heroes, G.bind.hold + 0.3, ev, keep, m)
	expect(find(ev, "bound") ~= nil and m.state == "stagger" and m.root.bind == nil, "뿌리 둘이 감겼다 — 뿔이 휘청인다")
	expect(not Root.immune(room, m), "휘청이는 뿔은 맞는다")
	eq(Root.dmgIn(room, m, 100), math.floor(100 * G.bind.stagger.mul + 0.5), "휘청이는 동안 받는 피해 1.3배")
	local roots = find(ev, "roots")
	expect(roots ~= nil and roots.need == 2, "뿌리의 찬 몫이 화면에 간다")
	ev = {}
	run(room, heroes, G.bind.stagger.time + 0.3, ev, keep, m)
	expect(find(ev, "back") ~= nil and (m.state == "idle" or m.state == "run"), "휘청이 끝나면 다시 선다(S718부터 걷는다 — 곧바로 다가오기도 한다)")
end
do
	-- 못 하면 「검은 울음」(85% — 트루 데미지)
	local room, heroes, m = open(2, { 300, 600 })
	m.root.brandT = 999
	m.root.bindT = 0.05
	local keep = {}
	for id, h in heroes do
		keep[id] = h.x
		h.hp = h.maxHp
	end
	local ev = {}
	run(room, heroes, G.bind.time + 0.5, ev, keep, m)
	expect(find(ev, "cry") ~= nil and m.root.bind == nil, "못 감았다 — 검은 울음")
	for id, h in heroes do
		local hurt = hurtOf(ev, id)
		expect(math.abs(hurt - math.floor(h.maxHp * G.bind.dmg)) <= 2, ("검은 울음은 최대 체력의 85%% — %d / %d"):format(hurt, h.maxHp))
	end
end
do
	-- 혼자면 뿌리 하나
	local room, heroes, m = open(3, { 300 })
	local p
	for _, h in heroes do
		p = h
	end
	m.root.brandT = 999
	m.root.bindT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, { [p.id] = 300 }, m)
	local bind = find(ev, "bind")
	expect(bind ~= nil and bind.need == 1, "혼자면 뿌리 하나")
	ev = {}
	run(room, heroes, G.bind.hold + 0.3, ev, { [p.id] = S2 }, m)
	expect(find(ev, "bound") ~= nil, "혼자서 뿌리 하나를 1.5초 — 뿔이 휘청인다")
end

-- ---- ③ 붉은 낙인 ----
do
	local room, heroes, m = open(4, { 300, 320, 700 })
	local near, mid, far
	for _, h in heroes do
		if h.x == 300 then
			near = h
		elseif h.x == 320 then
			mid = h
		else
			far = h
		end
	end
	m.root.bindT = 999
	m.root.brandT = 0.05
	local keep = { [near.id] = 300, [mid.id] = 320, [far.id] = 700 }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local br = find(ev, "brand")
	expect(br ~= nil and br.t == G.brand.time, "한 사람의 머리 위에 붉은 낙인")
	m.root.brand.id = near.id
	for _, h in heroes do
		h.hp = h.maxHp
	end
	ev = {}
	run(room, heroes, G.brand.time + 0.2, ev, keep, m)
	local bu = find(ev, "burst")
	expect(bu ~= nil and bu.x == 300 and bu.n == 2, "낙인이 터진다 — 그 자리 안의 두 사람이 나눠 맞는다")
	local share = G.brand.pool / 2
	for _, h in { near, mid } do
		expect(math.abs(hurtOf(ev, h.id) - math.floor(h.maxHp * share)) <= 2, ("둘이면 한 사람에 최대 체력의 %d%%"):format(math.floor(share * 100 + 0.5)))
	end
	eq(hurtOf(ev, far.id), 0, "멀리 떨어진 동료는 맞지 않는다")
	expect(m.root.brand == nil and m.root.brandT > 0, "낙인이 끝나고 다음 낙인을 기다린다")
	expect((near.healBan or 0) == 0, "노말: 낙인에 맞아도 회복은 막히지 않는다")
end
do
	-- 혼자면 낙인이 없다(나눌 사람이 없으니)
	local room, heroes, m = open(5, { 300 })
	m.root.bindT = 999
	m.root.brandT = 0.05
	local ev = {}
	run(room, heroes, 1, ev, nil, m)
	eq(find(ev, "brand"), nil, "혼자면 붉은 낙인이 없다")
end

-- ---- ④ 하드 ----
do
	local room, heroes, m = open(6, { 300, 320 }, "hard")
	m.root.brandT = 999
	m.root.bindT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, nil, m)
	local bind = find(ev, "bind")
	expect(bind ~= nil and bind.t == G.hard.bind.time, "하드: 뿌리를 감을 시간이 짧다(" .. tostring(G.hard.bind.time) .. "초)")
end
do
	local room, heroes, m = open(7, { 300, 320 }, "hard")
	local a
	for _, h in heroes do
		if h.x == 300 then
			a = h
		end
	end
	m.root.bindT = 999
	m.root.brandT = 0.05
	local keep = {}
	for id, h in heroes do
		keep[id] = h.x
	end
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	m.root.brand.id = a.id
	ev = {}
	run(room, heroes, G.brand.time + 0.2, ev, keep, m)
	expect(find(ev, "burst") ~= nil, "하드: 낙인이 터진다")
	for _, h in heroes do
		expect((h.healBan or 0) > G.hard.brand.ban - 1 and not Hero.canHeal(h), "하드: 낙인에 맞은 사람은 8초 동안 회복을 받지 못한다")
	end
end

-- ---- ⑤ 화면(client/lune/rootView.luau): 서버의 Gim 신호를 모두 받아 그려도 오류가 없고, 조각에 넘기는 색 묶음에 n · l이 다 있다 ----
--  (2026-12-11 S712: ROOT에 n이 · LEAF에 l이 없어 뿌리가 솟을 때 · 끊길 때 조각의 색이 비어 Play에서 매 장 「canvas:60 rshift … got nil」 오류가 났다.
--   그때는 이 화면을 돌려 보는 시험이 없었다 — 그래서 여기서 화면을 신호마다 돌리고, 가짜 그림판은 빈 색을 받으면 바로 실패한다)
do
	local RootView = req("Client/lune/rootView")
	for name, t in RootView.TONES do
		expect(typeof(t.n) == "number" and typeof(t.l) == "number", "조각에 넘기는 색 묶음 " .. name .. "에 n · l이 있다")
	end
	local bad = {}
	local function strictStyle(_, c)
		if typeof(c) ~= "number" then
			table.insert(bad, tostring(c))
		end
	end
	local canvas = setmetatable({ style = strictStyle }, { __index = function() return function() end end })
	local adds, shards = {}, 0
	local function checkTone(tone, what: string)
		if typeof(tone) ~= "table" or typeof(tone.n) ~= "number" or typeof(tone.l) ~= "number" then
			table.insert(bad, what .. "의 색 묶음에 n · l이 없다")
		end
	end
	local fx = {
		add = function(life, fn) table.insert(adds, fn) end,
		shards = function(_, _, _, tone) shards += 1 checkTone(tone, "fx.shards") end,
		rise = function(_, _, _, tone) checkTone(tone, "fx.rise") end,
	}
	local boss = { id = 1, x = 520, info = { y = FLOOR }, def = def }
	local bv = { list = { { m = boss } }, fx = fx, sound = function() end }
	local floats = 0
	local sv = RootView.new(bv, {
		me = 7,
		words = G.words,
		sprouts = G.bind.sprouts,
		r = G.bind.r,
		float = function() floats += 1 end,
		people = function() return { { id = 7, x = 300, y = FLOOR, me = true }, { id = 8, x = 340, y = FLOOR } } end,
	})
	local ok, err = pcall(function()
		local function drawAll()
			for _, fn in adds do
				fn(canvas, 0.5)
			end
		end
		RootView.event(sv, { k = "bind", mob = 1, t = 10, need = 2, sprouts = G.bind.sprouts, r = G.bind.r })
		RootView.event(sv, { k = "roots", mob = 1, on = { true, false, false }, n = { 1, 0.5, 0 }, done = 1, need = 2, t = 8 })
		drawAll()
		RootView.event(sv, { k = "bound", mob = 1 })
		RootView.event(sv, { k = "bind", mob = 1, t = 10, need = 2 })
		RootView.event(sv, { k = "cry", mob = 1 })
		RootView.event(sv, { k = "brand", mob = 1, hero = 7, t = 5, r = 48 })
		drawAll()
		RootView.event(sv, { k = "burst", mob = 1, x = 300, y = FLOOR, n = 2 })
		RootView.event(sv, { k = "brand", mob = 1, hero = 8, t = 5, r = 48 })
		drawAll()
		RootView.event(sv, { k = "unbrand", mob = 1 })
		drawAll()
	end)
	expect(ok, "신호를 모두 받아 그려도 오류가 없다 — " .. tostring(err))
	expect(#bad == 0, "빈 색이 그림판이나 조각에 가지 않는다 — " .. table.concat(bad, " · "))
	expect(shards >= 4 and floats >= 3, ("뿌리 · 잎 · 낙인의 조각이 튀고(%d) · 말이 뜬다(%d)"):format(shards, floats))
	-- 뿌리 감기 중에 「일어나기」로 다시 들어왔다(화면이 새로 생겼다 — 2026-12-11 S719 점검 · 날개와 같은 실수): 다음 roots 신호로 막대를 새로 그린다
	local sv2 = RootView.new(bv, { me = 7, words = G.words, sprouts = G.bind.sprouts, r = G.bind.r, float = function() end, people = function() return {} end })
	local ok2, err2 = pcall(function()
		RootView.event(sv2, { k = "roots", mob = 1, on = { true, false, false }, n = { 0.5, 0, 0 }, done = 0, need = 2, t = 6, T = 10 })
		for _, fn in adds do
			fn(canvas, 0.5)
		end
	end)
	expect(ok2 and sv2.bind ~= nil and sv2.bind.t == 10 and sv2.need == 2, "다시 들어온 화면: 뿌리 신호로 뿌리 감기 막대를 새로 그린다 — " .. tostring(err2))
end

-- ---- ⑥ 조각의 색(shared/lune/fx.luau): 한쪽이 빠진 색 묶음이 와도 그림판에는 늘 색이 간다(S712 — 다른 화면이 같은 실수를 해도 매 장 오류가 나지 않게) ----
do
	local Fx = req("ReplicatedStorage/shared/lune/fx")
	local f = Fx.new()
	f.shards(100, 100, 9, { n = 0x112233 }, { kind = "mix" })
	f.shards(100, 100, 9, { l = 0x445566 }, { kind = "dot" })
	f.rise(100, 100, 6, { n = 0x778899 })
	f.update(0.05)
	local got, bad = 0, 0
	local canvas = setmetatable({
		style = function(_, c)
			if typeof(c) == "number" then
				got += 1
			else
				bad += 1
			end
		end,
	}, { __index = function() return function() end end })
	local ok, err = pcall(function() f.draw(canvas, false) end)
	expect(ok and bad == 0 and got > 0, ("빠진 색 묶음의 조각도 있는 색으로 그린다(색 %d · 빈 색 %d) — %s"):format(got, bad, tostring(err)))
end

-- ---- ⑦ 다시 지은 몸(2026-12-11 S718 — 사용자 "보스들 다 땅에박혀있고 다 잔재랑똑같아"): 걷는다 · 돌진은 벽까지 가서 뿔이 박힌다(돌아보지 않는다) · 도약은 겨눈 사람의 자리에 내려앉는다 ----
do
	local function patIdx(id: string): number
		for i, p in def.story.patterns do
			if p.id == id then
				return i
			end
		end
		error("없는 패턴 " .. id)
	end
	-- 걷기: 쉬는 동안 가장 가까운 사람에게 다가간다(서는 거리 keep 앞에서 멈춘다)
	local room, heroes, m = open(7, { 700 })
	m.root.brandT, m.root.bindT = 999, 999
	local hero = next(heroes) and heroes[next(heroes)]
	local x0 = m.x
	run(room, heroes, 2, nil, { [hero.id] = 700 }, m)
	expect(m.x > x0 + 40, ("쉬는 동안 걸어 다가온다(%d → %d)"):format(x0, m.x))
	-- 돌진 → 박힌 뿔
	room, heroes, m = open(8, { 250 })
	m.root.brandT, m.root.bindT = 999, 999
	hero = heroes[next(heroes)]
	m.x, m.dir, m.rest = 600, 1, 0
	room:bossStart(m, patIdx("rush"), hero)
	local sawDash, stuckDir, wall = false, nil, nil
	for _ = 1, math.floor(6 / DT) do
		hero.x, hero.y = 250, FLOOR
		hero.hp = math.max(hero.hp, 1)
		room:step(heroes, DT)
		local p = def.story.patterns[m.pat]
		if m.state == "dash" then
			sawDash = true
		elseif p and p.id == "stuck" and stuckDir == nil then
			stuckDir, wall = m.dir, m.x
		end
	end
	expect(sawDash, "돌진: 내달린다")
	expect(wall ~= nil and math.abs(wall - m.a) <= 1, ("돌진은 사람을 지나 벽(%d)까지 간다 — 멈춘 자리 %s"):format(m.a, tostring(wall)))
	expect(stuckDir == -1, "박힌 뿔은 사람이 등 뒤에 있어도 돌아보지 않는다(내달린 쪽을 본다)")
	-- 도약: 겨눈 사람의 자리에 내려앉는다
	room, heroes, m = open(9, { 300 })
	m.root.brandT, m.root.bindT = 999, 999
	hero = heroes[next(heroes)]
	m.x, m.rest = 600, 0
	room:bossStart(m, patIdx("leap"), hero)
	local landed = nil
	for _ = 1, math.floor(3 / DT) do
		hero.x, hero.y = 300, FLOOR
		hero.hp = math.max(hero.hp, 1)
		room:step(heroes, DT)
		if m.landed and landed == nil then
			landed = m.x
		end
	end
	expect(landed ~= nil and math.abs(landed - 300) <= 2, ("도약은 겨눈 사람의 자리(300)에 내려앉는다 — %s"):format(tostring(landed)))
end
