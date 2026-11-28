-- 「달의 계승자」 — 묵은 용: 빈 장신구 구간의 셋째 보스 · 기믹 「세 머리 꺾기」(2026-11-14 — 관리자만).
--  사용자: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  보는 것: ① 자료(문 = 용의 둥지의 큰 둥지 · 방 = 묵은 용의 둥지 속 · 보스 퀘스트 = 솔뫼의 「용 비늘 피리」 뒤 · 관리자만 · 걷지도 돌아보지도 않는다 · 동작 · 패턴)
--   ② 2026-11-27 헛친 머리(사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"): 머리의 공격이 아무도 못 맞히면 그 머리가 드러난다(gape) · 맞히면 드러나지 않는다 ·
--      드러나지 않은 머리는 아무리 쳐도 꺾이지 않는다 · 드러난 머리만 게이지가 찬다 · 꺾인 머리의 패턴은 쓰지 않는다 · 셋을 다 꺾으면 쓰러진다(더 아프다)
--   ③ window초 안에 못 꺾으면 다시 고개를 든다 · ④ 이야기: 쓰러뜨리고 알리는 퀘스트(wq10b — 보스 퀘스트가 끝나면 바로 받는다 · 격파로 센다)
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Heads = req("ReplicatedStorage/shared/lune/sim/headsgim")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("olddragon")
expect(b ~= nil and b.room == "r4dm" and b.quest == "wq10" and b.door.scene == "r4dl", "묵은 용: 방 둥지 속 · 보스 퀘스트 · 문은 용의 둥지")
expect(b ~= nil and not b.dev and b.reveal == nil, "공개 — 퍼블리시하면 바로 열린다(2026-11-26 사용자: 일반 보스 라인)")
local door
for _, p in SCENES.scenes.r4dl.portals do
	if p.weekly == "olddragon" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq10", "용의 둥지의 큰 둥지 = 보스의 문")
local def = COMBAT.mobs.olddragon
local G = def.story.gimmick
expect(G ~= nil and G.mod == "heads" and G.window == 30 and G.open == 4 and G.slump.time == 12, "기믹: 헛친 머리(드러남 4초 · 셋을 30초 안에 · 쓰러짐 12초)")
expect(def.story.anim.poses and def.story.anim.poses.gape1 and def.story.anim.poses.gape1[1] == "bite" and def.story.anim.poses.gape3[1] == "spit", "드러난 머리의 자세(물기 · 숨 · 불덩이의 한 장)")
expect(def.story.fixed == true and def.speed == 0, "걷지도 돌아보지도 않는다")
expect(def.story.face == -1, "그림은 문 쪽(왼쪽)을 본다(face -1 — 그림은 오른쪽을 보고 그렸다: 뒤집지 않으면 사람에게 등을 보인다)")
local _, wn = req("ReplicatedStorage/shared/lune/ui/worldmap").nodeOf("r4dm")
local _, wl = req("ReplicatedStorage/shared/lune/ui/worldmap").nodeOf("r4dl")
eq(wn, wl, "월드맵: 보스 방은 그 굴(용의 둥지)과 같은 자리")
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "bite", "breath", "spit", "tail", "gust", "fly", "roar", "slump", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
local P = {}
for _, p in def.story.patterns do
	P[p.id] = p
end
expect(P.bite and P.bite.head == 1 and P.breathLow and P.breathLow.head == 2 and P.spit and P.spit.head == 3, "머리마다의 패턴(앞 = 물기 · 가운데 = 숨 · 뒤 = 불덩이)")
local q = Quests.def("wq10")
expect(q ~= nil and q.after == "r4s9" and q.giver == "ranger" and q.playable == true and q.reveal == false, "보스 퀘스트: 솔뫼의 「세머리 비늘 피리」 뒤 · 받을 수 있다(공개)")
eq(q and q.chain, "wq10b", "보스 퀘스트가 끝나면 「다시 잠든 뒷산」을 바로 받는다")
local q2 = Quests.def("wq10b")
expect(q2 ~= nil and q2.giver == "ranger" and q2.endNpc == "ranger" and q2.steps[1].type == "beat" and q2.steps[1].mob == "olddragon" and #q2.done >= 5, "쓰러뜨리고 솔뫼에게 알린다(격파 한 번 · 뒷이야기)")

-- ---- 방 ----
local scene = SCENES.scenes.r4dm
local FLOOR = scene.spawn.y
local function open(seed: number)
	local room = Room.new("r4dm#wn" .. seed, scene, Random.new(seed))
	local p = Hero.new(seed, "riven")
	Hero.setLevel(p, 142)
	p.x, p.y = 300, FLOOR
	local heroes = { [seed] = p }
	for _ = 1, 30 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "olddragon" then
			boss = m
		end
	end
	return room, p, heroes, boss
end
local function run(room, p, heroes, seconds: number, events)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		p.x, p.y = 300, FLOOR
		p.invuln = 1
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end

-- ---- ② 헛친 머리 → 꺾는다 → 쓰러진다 ----
local function idxOf(id: string): number
	for i, p in def.story.patterns do
		if p.id == id then
			return i
		end
	end
	return 0
end
do
	local room, p, heroes, m = open(1)
	expect(m ~= nil and m.state ~= "gone", "묵은 세머리가 선다")
	local dir0 = m.dir
	run(room, p, heroes, 2)
	eq(m.dir, dir0, "돌아보지 않는다")
	local need = math.ceil(m.maxHp * G.gauge) + 1
	-- 드러나지 않은 머리는 꺾이지 않는다
	room:damageMob(m, need, p.x, p.id)
	expect(not m.heads.broken[1] and not m.heads.broken[2], "드러나지 않은 머리는 아무리 쳐도 꺾이지 않는다")
	-- 앞 머리의 물기를 헛치게 한다(멀리 서 있다)
	m.state, m.rest, m.chain = "idle", 0, nil
	room:bossBegin(m, idxOf("bite"), nil, p)
	local ev = {}
	for _ = 1, math.floor(6 / DT) do
		p.x, p.y = 200, FLOOR
		p.invuln = 1
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			table.insert(ev, e)
		end
		if m.heads.gape then
			break
		end
	end
	expect(m.heads.gape ~= nil and m.heads.gape.head == 1 and m.state == "gape1", "물기가 헛치면 앞 머리가 드러난다(state gape1)")
	local said = false
	for _, e in ev do
		if e.type == "gim" and e.k == "gape" and e.head == 1 then
			said = true
		end
	end
	expect(said, "화면에 알린다(Gim gape)")
	expect(not Heads.can(room, m, P.breathLow), "드러난 동안 세머리는 아무것도 하지 않는다")
	room:damageMob(m, need, p.x, p.id)
	expect(m.heads.broken[1] and not m.heads.broken[2], "드러난 앞 머리를 치면 꺾인다")
	expect(not Heads.can(room, m, P.bite) and Heads.can(room, m, P.breathLow), "꺾인 앞 머리의 물기는 쓰지 않는다 · 가운데 머리는 쓴다")
	eq(m.heads.window, G.window, "첫 머리를 꺾으면 시계가 돈다")
	-- 가운데 · 뒤(드러난 것으로 두고 친다)
	m.heads.gape = { head = 2, t = 4 }
	room:damageMob(m, need, p.x, p.id)
	m.heads.gape = { head = 3, t = 4 }
	room:damageMob(m, need, p.x, p.id)
	eq(m.state, "slump", "셋을 다 꺾으면 쓰러진다")
	local hp0 = m.hp
	room:damageMob(m, 100, p.x, p.id)
	eq(hp0 - m.hp, math.floor(100 * G.slump.mul + 0.5), "쓰러져 있는 동안 더 아프다")
	ev = {}
	run(room, p, heroes, G.slump.time + 0.5, ev)
	expect(m.state ~= "slump", "쓰러짐이 끝난다")
	expect(not m.heads.broken[1] and m.heads.gauge[1] == 0, "세 머리가 다시 선다(처음부터)")
	local up = false
	for _, e in ev do
		if e.type == "gim" and e.k == "up" then
			up = true
		end
	end
	expect(up, "화면에 알린다(Gim up)")
end
-- 맞히면 드러나지 않는다(물기에 맞았다)
do
	local room, p, heroes, m = open(3)
	run(room, p, heroes, 1)
	m.state, m.rest, m.chain = "idle", 0, nil
	room:bossBegin(m, idxOf("bite"), nil, p)
	local hit = false
	for _ = 1, math.floor(6 / DT) do
		p.x, p.y = m.x + m.dir * 80, FLOOR -- 물기의 띠 안(앞 40 ~ 140)
		p.invuln = 0
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			if e.type == "hurt" and e.hero == p.id then
				hit = true
			end
		end
		if m.state == "idle" and not m.heads.pend then
			break
		end
	end
	expect(hit, "(물기에 맞았다)")
	expect(m.heads.gape == nil and not string.find(m.state, "gape", 1, true), "공격이 맞으면 그 머리는 드러나지 않는다")
end

-- ---- ③ 늦으면 다시 고개를 든다 ----
do
	local room, p, heroes, m = open(2)
	local need = math.ceil(m.maxHp * G.gauge) + 1
	m.heads.gape = { head = 1, t = 4 }
	room:damageMob(m, need, p.x, p.id)
	expect(m.heads.broken[1], "앞 머리가 꺾였다")
	local ev = {}
	run(room, p, heroes, G.window + 0.5, ev)
	local regrow = false
	for _, e in ev do
		if e.type == "gim" and e.k == "regrow" then
			regrow = true
		end
	end
	expect(regrow and not m.heads.broken[1], "30초 안에 셋을 못 꺾으면 꺾인 머리가 다시 고개를 든다")
end

-- ---- ④ 이야기: 보스 퀘스트 → 쓰러뜨리고 알리기 ----
do
	local h = Hero.new(77, "riven")
	Hero.setLevel(h, 140)
	h.quests.r4s9 = { done = true, c = {} }
	h.quests.wq10 = { done = false, c = { 1 } }
	local reward = Hero.questDone(h, "wq10")
	expect(reward ~= nil, "보스 퀘스트를 끝낸다(문 앞)")
	expect(h.quests.wq10b ~= nil and not h.quests.wq10b.done, "끝나자마자 「다시 잠든 뒷산」을 받는다")
	eq(#Quests.onBeat(h.quests, "bellringer"), 0, "다른 보스의 격파는 세지 않는다")
	eq(#Quests.onBeat(h.quests, "olddragon"), 1, "묵은 세머리를 격파하면 센다")
	expect(Quests.isReady(h.quests, "wq10b"), "이제 솔뫼에게 돌려줄 수 있다")
end
