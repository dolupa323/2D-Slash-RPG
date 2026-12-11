-- 「달의 계승자」 — 종지기: 빈 장신구 구간의 둘째 보스 · 기믹 「멈춘 시각」(2026-11-14 — 관리자만).
--  사용자: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  보는 것: ① 자료(문 = 멈춘 종탑의 큰 종 · 방 = 종의 방 · 보스 퀘스트 = 새봄의 「멈춘 태엽」 뒤 · 관리자만 · 걷지 않는다 · 동작 · 패턴)
--   ② 체력 60%에서 시계 속으로 숨는다(맞지 않는다) → 태엽 상자 넷 → 다 부수면 떨어져 휘청(더 아프다)
--   ③ 못 부수면 남은 상자마다 체력을 되찾는다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Clock = req("ReplicatedStorage/shared/lune/sim/clockgim")
local DT = 1 / 20
-- 2026-11-27(사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"): 아래 끝에 ⑤ 바늘이 가리키는 상자만 부서진다 · ⑥ 거꾸로 도는 바늘(3초 전 자리로 · 자명종) · ⑦ 이야기

-- ---- ① 자료 ----
local b = Weekly.boss("bellringer")
expect(b ~= nil and b.room == "r4cm" and b.quest == "wq09" and b.door.scene == "r4cl", "종지기: 방 종의 방 · 보스 퀘스트 · 문은 멈춘 종탑")
expect(b ~= nil and not b.dev and b.reveal == nil, "공개 — 퍼블리시하면 바로 열린다(2026-11-26 사용자: 일반 보스 라인)")
local door
for _, p in SCENES.scenes.r4cl.portals do
	if p.weekly == "bellringer" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq09", "멈춘 종탑의 큰 종 = 보스의 문(보스 퀘스트를 끝내야 열린다)")
local scene = SCENES.scenes.r4cm
expect(scene ~= nil and scene.bosses ~= nil and #scene.bosses == 1 and #scene.mobs == 0, "보스 방에는 종지기만")
local def = COMBAT.mobs.bellringer
local G = def.story.gimmick
expect(G ~= nil and G.mod == "clock" and G.at[1] == 0.6 and G.at[2] == 0.3 and G.boxes.n == 4, "기믹: 60% · 30%에 숨는다 · 태엽 상자 넷")
expect(COMBAT.mobs[G.boxes.kind] ~= nil and COMBAT.mobs[G.boxes.kind].gim == "clockbox" and CHARS.chars[G.boxes.kind] ~= nil, "태엽 상자(졸개)와 그 그림")
eq(def.speed, 0, "걷지 않는다(종 밑을 지킨다)")
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "slam", "sweep", "alarm", "ring", "stagger", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
local P = {}
for _, p in def.story.patterns do
	P[p.id] = p
end
for _, id in { "slam", "sweep", "alarm", "toll", "ring", "combo" } do
	expect(P[id] ~= nil, "패턴 " .. id)
end
local q = Quests.def("wq09")
expect(q ~= nil and q.after == "r4s7" and q.giver == "clockgirl" and q.playable == true and q.reveal == false, "보스 퀘스트: 새봄의 「멈춘 태엽」 뒤 · 받을 수 있다(공개)")

-- ---- 방 ----
local FLOOR = scene.spawn.y
local function open(seed: number)
	local room = Room.new("r4cm#wn" .. seed, scene, Random.new(seed))
	local p = Hero.new(seed, "riven")
	Hero.setLevel(p, 127)
	p.x, p.y = 60, FLOOR
	local heroes = { [seed] = p }
	for _ = 1, 30 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "bellringer" then
			boss = m
		end
	end
	return room, p, heroes, boss
end
local function run(room, p, heroes, seconds: number, events)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		p.x, p.y = 60, FLOOR
		p.invuln = 1
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end
local function boxes(m)
	local out = {}
	for _, a in m.clock.boxes do
		if not a.away and a.state ~= "dead" and a.state ~= "gone" then
			table.insert(out, a)
		end
	end
	return out
end

-- ---- ② 숨기 → 상자를 다 부순다 → 휘청 ----
do
	local room, p, heroes, m = open(1)
	expect(m ~= nil and m.state ~= "gone", "종지기가 선다")
	-- (2026-12-11 S722) 상자 자리는 숨기 전(놓이기 전)부터 최대 체력이 놓일 때의 값 — 화면은 방에 들어올 때 받은 최대 체력으로 체력 띠를 그린다(전에는 1이라 띠가 뜨지 않았다)
	for _, a in m.clock.boxes do
		expect(a.away and a.maxHp == math.max(1, math.floor(m.maxHp * G.boxes.hp + 0.5)) and a.maxHp > 1, "놓이기 전의 태엽 상자도 최대 체력 = 종지기 x " .. G.boxes.hp)
	end
	local x0 = m.x
	run(room, p, heroes, 3)
	eq(m.x, x0, "걷지 않는다")
	room:damageMob(m, math.floor(m.maxHp * 0.45), p.x, p.id)
	local ev = {}
	run(room, p, heroes, 0.5, ev)
	eq(m.state, "hide", "60% 아래 — 시계 속으로 숨는다")
	local hid = false
	for _, e in ev do
		if e.type == "gim" and e.k == "hide" then
			hid = true
		end
	end
	expect(hid, "화면에 알린다(Gim hide)")
	eq(#boxes(m), 4, "태엽 상자 넷이 놓인다")
	expect(Clock.immune(room, m), "숨은 동안은 맞지 않는다")
	local hp0 = m.hp
	run(room, p, heroes, 0.6)
	for _, a in boxes(m) do
		room:damageMob(a, a.hp + 10, p.x, p.id)
	end
	run(room, p, heroes, 0.2)
	eq(m.state, "stagger", "넷을 다 부수면 시계에서 떨어져 휘청")
	eq(m.hp, hp0, "되찾은 체력 없음")
	expect(Clock.dmgIn(room, m, 100) == math.floor(100 * G.stagger.mul + 0.5), "휘청인 동안 더 아프다")
	run(room, p, heroes, G.stagger.time + 0.5)
	expect(m.state ~= "stagger", "휘청이 끝난다")
end

-- ---- ③ 못 부수면 되찾는다 ----
do
	local room, p, heroes, m = open(2)
	room:damageMob(m, math.floor(m.maxHp * 0.45), p.x, p.id)
	run(room, p, heroes, 0.5)
	eq(m.state, "hide", "숨었다")
	local one = boxes(m)[1]
	room:damageMob(one, one.hp + 10, p.x, p.id)
	local hp0 = m.hp
	local ev = {}
	run(room, p, heroes, G.time + 0.5, ev)
	expect(m.state ~= "hide", "시간이 다 되면 나온다")
	eq(m.hp, math.min(m.maxHp, hp0 + math.floor(m.maxHp * G.heal * 3 + 0.5)), "남은 상자 셋만큼 되찾는다")
	eq(#boxes(m), 0, "남은 상자는 사라진다")
end

-- ---- ⑤ 바늘 · ⑥ 거꾸로 도는 바늘 · ⑦ 이야기(2026-11-27) ----
do
	local Clock = req("ReplicatedStorage/shared/lune/sim/clockgim")
	local G2 = COMBAT.mobs.bellringer.story.gimmick
	expect(G2.hand == 3 and G2.rewind and G2.rewind.lag == 3 and G2.rewind.tell == 5, "기믹 자료: 바늘 3초 · 되감기(예고 5초 · 3초 전)")
	local sc = SCENES.scenes.r4cm
	local FL = sc.spawn.y
	local room = Room.new("r4cm#wn77", sc, Random.new(77))
	local p = Hero.new(77, "riven")
	Hero.setLevel(p, 127)
	p.x, p.y = 200, FL
	local heroes = { [77] = p }
	for _ = 1, 30 do
		room:step(heroes, DT)
	end
	local m
	for _, b in room.bosses do
		if b.kind == "bellringer" then
			m = b
		end
	end
	-- 바늘: 숨게 하고 가리키는 상자만 맞는다
	m.clock.rwT = 999
	m.hp = math.floor(m.maxHp * 0.59)
	m.state = "idle"
	local ev = {}
	for _ = 1, 3 do
		p.invuln, p.hp = 1, p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			table.insert(ev, e)
		end
	end
	expect(m.clock.hide ~= nil and m.clock.hide.order ~= nil, "숨으면 바늘의 차례가 섞인다")
	local pointed = m.clock.hide.order[m.clock.hide.hand]
	local other = nil
	for _, add in m.clock.boxes do
		if add ~= pointed then
			other = add
		end
	end
	expect(not Clock.boxImmune(room, pointed) and Clock.boxImmune(room, other), "바늘이 가리키는 상자만 맞는다")
	local hand = false
	for _, e in ev do
		if e.type == "gim" and e.k == "hand" then
			hand = true
		end
	end
	expect(hand, "바늘이 가리키는 상자를 화면에 알린다(Gim hand)")
	local before = m.clock.hide.hand
	room:damageMob(pointed, pointed.hp + 5, p.x, p.id)
	room:step(heroes, DT)
	expect(m.clock.hide == nil or m.clock.hide.hand ~= before, "가리키던 상자가 부서지면 바늘이 다음 상자로")
	-- 되감기: 숨지 않은 채로 시작
	local room2 = Room.new("r4cm#wn78", sc, Random.new(78))
	local q = Hero.new(78, "riven")
	Hero.setLevel(q, 127)
	q.x, q.y = 150, FL
	local h2 = { [78] = q }
	for _ = 1, 30 do
		room2:step(h2, DT)
	end
	local m2
	for _, b in room2.bosses do
		if b.kind == "bellringer" then
			m2 = b
		end
	end
	m2.clock.rwT, m2.state, m2.rest = 0, "idle", 5
	local ev2 = {}
	local t = 0
	local spots = nil
	local warped = nil
	for _ = 1, math.floor(6 / DT) do
		-- 처음 2.5초는 x 150 → 그 뒤 x 600으로 옮겨 간다(되감기면 3초 전 = 150으로 돌아온다)
		q.x = if t < 2.5 then 150 else 600 -- (되감기는 예고 5초 끝에 3초 전 = 2초 때의 자리로)
		q.y = FL
		q.invuln, q.hp = 1, q.maxHp or q.hp
		for _, e in room2:step(h2, DT) do
			table.insert(ev2, e)
			if e.type == "gim" and e.k == "rewind" then
				spots = e.spots
			elseif e.type == "warp" and e.hero == 78 then
				warped = e
			end
		end
		t += DT
		if warped then
			break
		end
	end
	expect(spots ~= nil and #spots >= 3, "되감기 예고: 바닥에 자명종 자리 " .. tostring(spots and #spots))
	expect(warped ~= nil and math.abs(warped.x - 150) < 1, "예고가 끝나면 3초 전 자리로 돌아온다(x 600 → " .. tostring(warped and warped.x) .. ")")
	eq(q.x, 150, "서버의 자리도 그 자리")
	local rewound = false
	for _, e in ev2 do
		if e.type == "gim" and e.k == "rewound" then
			rewound = true
		end
	end
	expect(rewound and m2.state == "idle", "자명종이 터지고 다시 싸운다(Gim rewound)")
	-- 자명종 자리에서 3초 전을 보냈으면 맞는다
	m2.clock.rwT, m2.state, m2.rest = 0, "idle", 5
	local sx = nil
	local hurt = false
	t = 0
	warped = nil
	for _ = 1, math.floor(6 / DT) do
		for _, e in room2:step(h2, DT) do
			if e.type == "gim" and e.k == "rewind" then
				sx = e.spots[1]
			elseif e.type == "warp" and e.hero == 78 then
				warped = e
			elseif e.type == "hurt" and e.hero == 78 then
				hurt = true
			end
		end
		q.x = if sx and t < 2.5 then sx else 600
		q.y = FL
		q.invuln, q.hp = 0, q.maxHp or q.hp
		t += DT
		if warped and hurt then
			break
		end
	end
	expect(hurt, "3초 전에 자명종 위에 있었으면 되돌아가 맞는다")
	-- 이야기
	local qd = Quests.def("wq09")
	eq(qd.chain, "wq09b", "보스 퀘스트가 끝나면 「시각을 알리는 종」을 바로 받는다")
	eq(qd.name, "다시 감기는 태엽", "퀘스트 이름(인형은 오천 년 동안 시각마다 종을 쳤다 — 「오천 년 만의 종소리」에서)")
	local q2 = Quests.def("wq09b")
	expect(q2 ~= nil and q2.endNpc == "clockgirl" and q2.steps[1].type == "beat" and q2.steps[1].mob == "bellringer", "쓰러뜨리고 새봄에게 알린다")
end

-- ---- ⑧ 실제 공격(기술의 타)으로 상자가 부서진다(2026-11-28) ----
--  사용자 "지금 상자 안부서진다던데?": 상자가 놓일 때의 「spawn」에 그대로 머물러(기믹 졸개는 방의 걸음이 움직이지 않는다 — Room:stepMob)
--  기술 · 평타의 범위(Room:mobsInBox — spawn은 건너뛴다)에 한 번도 들지 않았다. 위의 ② · ③ · ⑤는 damageMob으로 피해를 바로 넣어 이것을 보지 못했다
--  → 여기서는 기술의 타(Room:skillHit)로 친다
do
	local room, p, heroes, m = open(8)
	m.clock.rwT = 999
	room:damageMob(m, math.floor(m.maxHp * 0.45), p.x, p.id)
	run(room, p, heroes, 1.0)
	eq(m.state, "hide", "⑧ 숨었다")
	local function swing(at, mul: number)
		return room:skillHit(p, { box = { -20, 20, 40, 10 }, mul = mul, seg = 1, at = 0 }, at.x, at.y, 1, 1)
	end
	local h = m.clock.hide
	local pointed = h.order[h.hand]
	local other = nil
	for _, add in m.clock.boxes do
		if add ~= pointed then
			other = add
		end
	end
	expect(pointed.state ~= "spawn", "⑧ 놓인 지 1초 — 상자가 맞을 수 있는 상태(지금 " .. tostring(pointed.state) .. ")")
	local o0 = other.hp
	swing(other, 1)
	eq(other.hp, o0, "⑧ 바늘이 가리키지 않는 상자는 기술에도 맞지 않는다")
	local p0 = pointed.hp
	swing(pointed, 1)
	expect(pointed.hp < p0, "⑧ 바늘이 가리키는 상자는 기술에 깎인다(" .. p0 .. " → " .. pointed.hp .. ")")
	expect(pointed.state ~= "spawn" and pointed.state ~= "dead", "⑧ 맞은 상자는 다시 맞을 수 있다(지금 " .. tostring(pointed.state) .. ")")
	-- 바늘을 따라 넷을 다 부순다
	for _ = 1, 4 do
		local hh = m.clock.hide
		if not hh then
			break
		end
		swing(hh.order[hh.hand], 1e9)
		run(room, p, heroes, 0.2)
	end
	eq(m.state, "stagger", "⑧ 기술로 바늘을 따라 넷을 다 부수면 시계에서 떨어져 휘청")
end
