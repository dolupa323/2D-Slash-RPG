-- 「달의 계승자」 — 모래에 묻힌 검은 꼬리: 9지역 은모래 사막의 보스(용암 거인과 같은 값 · 2026-12-03 · 닫아 둔다 = 관리자만)
--  사용자: "165 지역하나 만들고 / 용암거인이랑 동일밸류로" · 같은 날 "내가 그림찢어서 애니메이션만들지말라고 몇번말했냐 … 보스마저만들고"
--  보는 것: ① 자료(문 = 꼬리가 잠든 곳 · 메인의 「봉인석 살피기」 자리와 떨어짐 · 방 · 보스 퀘스트 = 바람솔의 「꺼지는 사막」(메인 끝 뒤) · 관리자만 · 값 = 용암 거인 ·
--   동작(대기도 통째로 그린 장) · 기믹의 자세 · 보상 · 칭호 · 주화)
--   ② 마르는 샘: 꼬리가 숨는다(맞지 않는다) · 두 사람이 양쪽 물길 돌을 함께 밟으면 물이 돌아와 휘청(받는 피해 1.3배) · 못 하면 바닥이 꺼져 최대 체력의 85% · 혼자면 돌 하나
--   ③ 검은 모래 표식: 표식이 붙은 사람 자리에서 가시가 솟는다 — 곁의 사람도 맞고 · 멀리 떨어진 사람은 맞지 않는다
--   ④ 하드는 샘이 더 빨리 마른다(gimmick.hard)
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Sand = req("ReplicatedStorage/shared/lune/sim/sandgim")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("blacktail")
expect(b ~= nil and b.room == "r9fd" and b.quest == "wq13" and b.door.scene == "r9d4" and b.boxRoom == "wkbox_tail", "검은 꼬리: 방 꺼진 샘의 바닥 · 보스 퀘스트 · 문은 꼬리가 잠든 곳 · 보상의 방")
expect(b ~= nil and not b.dev, "공개된 보스(2026-12-03 S606 사용자 \"8,9지역, 보스도 바로 공개여\" — 그 전: release false · 관리자만)")
expect(b ~= nil and b.normal.need == 160 and b.hard.need == 165, "노말 Lv.160 · 하드 Lv.165")
local lg = Weekly.boss("lavagiant")
expect(lg ~= nil and b ~= nil and b.normal.hp == lg.normal.hp and b.hard.hp == lg.hard.hp and b.hard.hit == lg.hard.hit and b.hard.tempo == lg.hard.tempo,
	"체력 배수 · 하드의 세기 · 쉬는 틈 = 용암 거인과 같다")
-- 노말의 세기: 거인 노말(보스 Lv.150 · 들어오는 Lv.120 — 세기 1에 리븐 25.9%)과 같은 아픔을 같은 레벨(세기 1에 약 5.3%)에서 = 1.3 x 25.9 / 5.3
expect(b ~= nil and math.abs(b.normal.hit - 1.3 * 25.9 / 5.3) < 0.01, "노말의 세기 6.35 = 거인 노말의 아픔을 같은 레벨에서 — " .. tostring(b and b.normal.hit))
local door
for _, p in SCENES.scenes.r9d4.portals do
	if p.weekly == "blacktail" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq13", "꼬리가 잠든 곳의 보스 문")
do
	local spot = nil
	for _, d in req("ReplicatedStorage/shared/lune/data/quests.generated").list do
		if d.id == "r9m10" then
			for _, st in d.steps do
				if st.type == "use" then
					spot = st
				end
			end
		end
	end
	expect(spot ~= nil and door ~= nil and math.abs(spot.x - door.x) >= 48, ("보스 문과 메인 「봉인석 살피기」 자리는 3칸 넘게 떨어져 있다(↑가 가장 가까운 것을 잡는다) — %s · %s"):format(tostring(spot and spot.x), tostring(door and door.x)))
end
local def = COMBAT.mobs.blacktail
local G = def.story.gimmick
expect(G ~= nil and G.mod == "sand" and #G.spring.stones == 2, "기믹: 물길 돌 둘 · 검은 모래 표식")
expect(def.speed == 0, "걷지 않고 돌아보기만 한다")
local scene = SCENES.scenes.r9fd
for _, sx in G.spring.stones do
	expect(sx > 32 and sx < scene.w * 16 - 32, "물길 돌은 방 안 — " .. sx)
end
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "slam", "sweep", "cast", "pit", "burrow", "emerge", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
expect(char and char.clips.idle and #char.clips.idle.frames >= 4, "대기 = 통째로 그린 네 자세(조각내 옮기지 않는다)")
for _, p in def.story.patterns do
	if p.clip then
		expect(char and char.clips[p.clip] ~= nil, ("패턴 %s의 동작 %s"):format(p.id, p.clip))
	end
end
local A = def.story.anim
expect(A.poses and A.poses.dry and A.poses.dry[1] == "burrow" and A.poses.stagger and A.poses.stagger[1] == "death", "기믹의 자세: 숨음 = 잠행의 끝 장 · 휘청 = 쓰러짐의 첫 장")
local q = Quests.def("wq13")
expect(q ~= nil and q.after == "r9m1" and q.giver == "oasiselder" and q.lv == 160 and q.playable == true, "보스 퀘스트: 촌장 하랑의 「꺼지는 사막」 — 사막에 닿은 뒤(r9m1) Lv.160부터 = 노말 입장 레벨(2026-12-03 S609 — 그 전: 바람솔 · 메인 끝 r9m10 Lv.170 뒤라 실제 입장이 Lv.170)")
-- 실제 입장 레벨 = 표의 입장 레벨(2026-12-03 S609 사용자 "보스퀘스트를 따로빼서 입장컷을 맞춰야지"): 첫 메인(r9m1)만 끝낸 책으로 Lv.160에 보스 퀘스트를 받고 노말에 들어간다 · Lv.159은 못 받는다 · 하드는 Lv.165부터
do
	local book = { r9m1 = { done = true, c = {} } }
	eq(Quests.state(book, 159, "wq13"), Quests.state({}, 159, "wq13"), "Lv.159: 보스 퀘스트를 아직 받지 못한다(첫 메인을 끝냈어도)")
	expect(Quests.state(book, 159, "wq13") ~= "open", "Lv.159에는 「받을 수 있음」이 아니다")
	eq(Quests.state(book, 160, "wq13"), "open", "Lv.160 · 첫 메인만 끝냄: 보스 퀘스트를 받을 수 있다")
	local hero = { alive = true, level = 160, quests = { r9m1 = { done = true, c = {} }, wq13 = { done = true, c = {} } }, rift = {} }
	local bb = Weekly.boss("blacktail")
	eq(Weekly.canEnter(hero, bb, "normal", os.time()), nil, "모래에 묻힌 검은 꼬리: 보스 퀘스트를 끝낸 Lv.160은 노말에 들어간다")
	expect(Weekly.canEnter(hero, bb, "hard", os.time()) ~= nil, "Lv.160은 하드에 못 들어간다(하드 Lv.165)")
	hero.level = 165
	eq(Weekly.canEnter(hero, bb, "hard", os.time()), nil, "Lv.165은 하드에 들어간다")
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
local medal = findId(ITEMS, "tail_medal", {})
expect(medal ~= nil and medal.slot == "medal" and medal.stage == 160, "모래 꼬리 훈장(Lv.160 훈장)")
for _, id in { "etc_bt_scale", "etc_bt_sand", "etc_bt_coin" } do
	expect(findId(ITEMS, id, {}) ~= nil, "보스 주화의 아이템 " .. id)
end

-- ---- 방 ----
local FLOOR = scene.spawn.y
local function open(seed: number, xs, mode: string?)
	local room = Room.new("r9fd#wn" .. seed, scene, Random.new(seed))
	room.weeklyMode = mode
	local heroes = {}
	for i, x in xs do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 165)
		p.x, p.y = x, FLOOR
		heroes[p.id] = p
	end
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "blacktail" then
			boss = m
		end
	end
	if boss then
		boss.state, boss.t = "idle", 0 -- (나타나는 동안(spawn)은 기믹이 돌지 않는다 — 다 나타난 뒤부터 본다)
	end
	return room, heroes, boss
end
-- 패턴이 끼어들지 않게(쉬는 틈만 늘린다 — 숨음 · 휘청은 기믹이 이끈다)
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
local S1, S2 = G.spring.stones[1], G.spring.stones[2]

-- ---- ② 마르는 샘 ----
do
	-- 둘이 함께 밟는다
	local room, heroes, m = open(1, { 300, 600 })
	expect(m ~= nil and m.sand ~= nil, "검은 꼬리가 선다(기믹의 셈이 붙었다)")
	local a, c
	for _, h in heroes do
		if h.x == 300 then
			a = h
		else
			c = h
		end
	end
	m.sand.markT = 999
	m.sand.springT = 0.05
	local keep = { [a.id] = 300, [c.id] = 600 }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local dry = find(ev, "dry")
	expect(dry ~= nil and dry.need == 2 and m.state == "dry", "샘이 마른다 — 꼬리가 숨고 돌 둘이 필요하다")
	expect(Sand.immune(room, m), "숨은 동안은 맞지 않는다")
	-- 한쪽만 밟으면 차지 않는다
	keep[a.id] = S1
	ev = {}
	run(room, heroes, G.spring.hold + 0.3, ev, keep, m)
	expect(m.sand.dry ~= nil and find(ev, "wet") == nil, "한 사람만 밟으면 물이 돌아오지 않는다")
	-- 둘이 함께
	keep[c.id] = S2
	ev = {}
	run(room, heroes, G.spring.hold + 0.3, ev, keep, m)
	local wet = find(ev, "wet")
	expect(wet ~= nil and m.state == "stagger" and m.sand.dry == nil, "양쪽 물길 돌을 함께 1.5초 — 물이 돌아와 꼬리가 휘청인다")
	expect(not Sand.immune(room, m), "드러난 꼬리는 맞는다")
	eq(Sand.dmgIn(room, m, 100), math.floor(100 * G.spring.stagger.mul + 0.5), "휘청이는 동안 받는 피해 1.3배")
	local spr = find(ev, "spring")
	expect(spr ~= nil and spr.on and spr.on[1] == true and spr.on[2] == true, "밟은 돌이 화면에 간다")
	ev = {}
	run(room, heroes, G.spring.stagger.time + 0.3, ev, keep, m)
	expect(find(ev, "back") ~= nil and m.state == "idle", "휘청이 끝나면 다시 선다")
end
do
	-- 못 하면 바닥이 꺼진다(85% — 트루 데미지)
	local room, heroes, m = open(2, { 300, 600 })
	m.sand.markT = 999
	m.sand.springT = 0.05
	local keep = {}
	for id, h in heroes do
		keep[id] = h.x
		h.hp = h.maxHp
	end
	local ev = {}
	run(room, heroes, G.spring.time + 0.5, ev, keep, m)
	expect(find(ev, "flood") ~= nil and m.sand.dry == nil, "샘이 말랐다 — 바닥이 꺼진다")
	for id, h in heroes do
		local hurt = hurtOf(ev, id)
		expect(math.abs(hurt - math.floor(h.maxHp * G.spring.dmg)) <= 2, ("바닥이 꺼지면 최대 체력의 85%% — %d / %d"):format(hurt, h.maxHp))
	end
end
do
	-- 혼자면 돌 하나
	local room, heroes, m = open(3, { 400 })
	local p
	for _, h in heroes do
		p = h
	end
	m.sand.markT = 999
	m.sand.springT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, { [p.id] = 400 }, m)
	local dry = find(ev, "dry")
	expect(dry ~= nil and dry.need == 1, "혼자면 물길 돌 하나")
	ev = {}
	run(room, heroes, G.spring.hold + 0.3, ev, { [p.id] = S2 }, m)
	expect(find(ev, "wet") ~= nil, "혼자서 돌 하나를 1.5초 — 물이 돌아온다")
end

-- ---- ③ 검은 모래 표식 ----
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
	m.sand.springT = 999
	m.sand.markT = 0.05
	local keep = { [near.id] = 300, [mid.id] = 320, [far.id] = 700 }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local mk = find(ev, "mark")
	expect(mk ~= nil and mk.t == G.mark.time, "한 사람의 머리 위에 검은 모래 표식")
	-- 표식이 붙은 사람을 왼쪽 무리(300)에 둔다
	m.sand.mark.id = near.id
	for _, h in heroes do
		h.hp = h.maxHp
	end
	ev = {}
	run(room, heroes, G.mark.time + 0.2, ev, keep, m)
	local sp = find(ev, "spike")
	expect(sp ~= nil and sp.x == 300, "표식이 끝나면 그 사람이 선 자리에서 가시가 솟는다")
	expect(hurtOf(ev, near.id) > 0, "표식이 붙은 사람이 맞는다")
	expect(hurtOf(ev, mid.id) > 0, "곁(반폭 40 안)의 동료도 맞는다")
	eq(hurtOf(ev, far.id), 0, "멀리 떨어진 동료는 맞지 않는다")
	expect(m.sand.mark == nil and m.sand.markT > 0, "표식이 끝나고 다음 표식을 기다린다")
end

-- ---- ④ 하드 ----
do
	local room, heroes, m = open(5, { 300, 600 }, "hard")
	m.sand.markT = 999
	m.sand.springT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, nil, m)
	local dry = find(ev, "dry")
	expect(dry ~= nil and dry.t == G.hard.spring.time, "하드: 샘이 더 빨리 마른다(" .. tostring(G.hard.spring.time) .. "초)")
	ev = {}
	run(room, heroes, 0.6, ev, nil, m)
	local sp = find(ev, "spring")
	expect(sp ~= nil and sp.T == G.hard.spring.time and sp.t > 0, "샘 신호에 전체 초(T)도 간다(다시 들어온 사람의 화면이 막대를 새로 그린다 — 2026-12-11 S719 점검)")
end

-- ---- ⑤ 화면: 샘이 마르는 중에 「일어나기」로 다시 들어왔다(화면이 새로 생겼다 — 2026-12-11 S719 점검 · 날개와 같은 실수) ----
do
	local SandView = req("Client/lune/sandView")
	local adds = {}
	local fx = { add = function(_, fn) table.insert(adds, fn) end, shards = function() end, rise = function() end }
	local boss = { id = 1, x = 450, info = { y = FLOOR }, def = def }
	local bv = { list = { { m = boss } }, fx = fx, sound = function() end }
	local sv = SandView.new(bv, { me = 7, words = G.words, stones = G.spring.stones, r = G.spring.r, float = function() end, people = function() return {} end })
	local canvas = setmetatable({}, { __index = function() return function() end end })
	local ok, err = pcall(function()
		SandView.event(sv, { k = "spring", mob = 1, on = { true, false }, n = 0.3, t = 6, T = 10, need = 2 })
		for _, fn in adds do
			fn(canvas, 0.5)
		end
	end)
	expect(ok and sv.dry ~= nil and sv.dry.t == 10 and sv.count == 1, "다시 들어온 화면: 샘 신호로 마른 샘 막대를 새로 그린다 — " .. tostring(err))
end
