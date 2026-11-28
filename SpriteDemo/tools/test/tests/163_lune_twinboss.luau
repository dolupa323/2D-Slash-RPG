-- 「달의 계승자」 — 쌍둥이 수문장: 빈 장신구 구간의 보스 · 같은 보스 둘이 한 방에 선다(2026-11-14 — 관리자만).
--  사용자: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  보는 것: ① 자료(문 = 옛 수로의 쌍둥이 수문 · 방 = 수문 안 저수조에 둘 · 보스 퀘스트 = 도담의 「수문 열쇠」 뒤 · 관리자만 · 동작 여덟 · 패턴 여섯)
--   ② 하나가 쓰러지면 격파가 아니다 — 남은 쪽에 15초 시계 → 그 안에 남은 쪽도 쓰러뜨리면 격파
--   ③ 못 하면 쓰러진 짝이 절반의 체력으로 다시 선다(남은 쪽은 포효) ④ 홀로 남은 동안 쉬는 틈 0.7배
--   2026-11-27(사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"): ⑤ 맞부딪히는 물막이 — 가운데에서 뛰어넘으면 둘이 맞부딪혀 한 무릎(더 아프다) · 서 있으면 맞고 둘 다 선다
--   ⑥ 수문 잠그기 — 쓰러진 수문장 곁에 서면 잠긴다(다시 서지 못한다 · 남은 쪽만 쓰러뜨리면 격파) ⑦ 이야기: 보스 퀘스트 → 「물이 돌아온 우물」
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Twin = req("ReplicatedStorage/shared/lune/sim/twingim")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("sluicekeeper")
expect(b ~= nil and b.room == "r4bm" and b.quest == "wq08" and b.door.scene == "r4bl", "쌍둥이 수문장: 방 수문 안 저수조 · 보스 퀘스트 · 문은 옛 수로")
expect(b ~= nil and not b.dev and b.reveal == nil, "공개 — 퍼블리시하면 바로 열린다(2026-11-26 사용자: 일반 보스 라인)")
local door
for _, p in SCENES.scenes.r4bl.portals do
	if p.weekly == "sluicekeeper" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq08", "옛 수로의 쌍둥이 수문 = 보스의 문(보스 퀘스트를 끝내야 열린다)")
local scene = SCENES.scenes.r4bm
expect(scene ~= nil and scene.bosses ~= nil and #scene.bosses == 2 and #scene.mobs == 0, "보스 방에는 수문장 둘만")
local def = COMBAT.mobs.sluicekeeper
local G = def.story.gimmick
expect(G ~= nil and G.mod == "twin" and G.revive == 15 and G.hp == 0.5 and G.haste == 0.7, "기믹: 쌍둥이(15초 · 절반 · 0.7배)")
eq(scene.bosses[1].kind, "sluicekeeper", "첫째 수문장")
eq(scene.bosses[2].x - scene.bosses[1].x, G.gap * 2, "둘은 방 가운데에서 gap씩 떨어져 선다")
eq(def.story.week.normal.lv, 112, "노말 보스 Lv.112")
eq(def.story.week.hard.lv, 127, "하드 보스 Lv.127")
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "run", "thrust", "slam", "wheel", "dash", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
local P = {}
for _, p in def.story.patterns do
	P[p.id] = p
	if p.clip then
		expect(char.clips[p.clip] ~= nil and def.story.anim[p.clip] ~= nil, ("%s: 동작 %s"):format(p.id, p.clip))
	end
end
for _, id in { "thrust", "slam", "flood", "dash", "spouts", "combo" } do
	expect(P[id] ~= nil, "패턴 " .. id)
end
local q = Quests.def("wq08")
expect(q ~= nil and q.big and q.after == "r4s4" and q.giver == "mason" and q.steps[1].type == "use", "보스 퀘스트: 도담의 「수문 열쇠」 뒤 · 수문 열쇠 꽂기")
expect(q ~= nil and q.playable == true and q.reveal == false, "보스 퀘스트를 받을 수 있다(공개)")

-- ---- 방 ----
local FLOOR = scene.spawn.y
local function open(seed: number)
	local room = Room.new("r4bm#wn" .. seed, scene, Random.new(seed))
	local p = Hero.new(seed, "riven")
	Hero.setLevel(p, 112)
	p.x, p.y = 40, FLOOR
	local heroes = { [seed] = p }
	local twins = {}
	for _ = 1, 30 do
		room:step(heroes, DT)
	end
	for _, m in room.bosses do
		if m.kind == "sluicekeeper" then
			table.insert(twins, m)
		end
	end
	return room, p, heroes, twins
end
local function run(room, p, heroes, seconds: number, events)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		p.x, p.y = 40, FLOOR
		p.invuln = 1
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end

-- ---- ② 둘을 함께 ----
do
	local room, p, heroes, tw = open(1)
	eq(#tw, 2, "방에 수문장 둘이 선다")
	expect(room.weekly ~= nil and room.weekly.state == "fight", "싸움이 시작됐다")
	expect(tw[1].state ~= "gone" and tw[2].state ~= "gone", "둘 다 나와 있다")
	room:damageMob(tw[1], tw[1].hp + 10, p.x, p.id)
	eq(tw[1].state, "dead", "하나가 쓰러졌다")
	eq(room.weekly.state, "fight", "하나만 쓰러뜨리면 격파가 아니다")
	eq(tw[2].alone, G.revive, "남은 쪽에 15초 시계")
	eq(Twin.haste(tw[2]), G.haste, "홀로 남은 동안 쉬는 틈 0.7배")
	local ev = {}
	run(room, p, heroes, 1, ev)
	local alone = false
	for _, e in ev do
		if e.type == "gim" and e.k == "alone" and e.mob == tw[2].id then
			alone = true
		end
	end
	expect(alone, "화면에 「짝을 잃었다」를 알린다(Gim alone)")
	expect(tw[2].alone ~= nil and tw[2].alone < G.revive and tw[2].alone > G.revive - 2, "시계가 흐른다")
	room:damageMob(tw[2], tw[2].hp + 10, p.x, p.id)
	eq(room.weekly.state, "clear", "시계 안에 남은 쪽도 쓰러뜨리면 격파")
end

-- ---- ③ 못 하면 일으켜 세운다 ----
do
	local room, p, heroes, tw = open(2)
	room:damageMob(tw[2], tw[2].hp + 10, p.x, p.id)
	local ev = {}
	run(room, p, heroes, G.revive + 0.5, ev)
	local revived = false
	for _, e in ev do
		if e.type == "gim" and e.k == "revive" and e.mob == tw[2].id then
			revived = true
		end
	end
	expect(revived, "15초가 지나면 쓰러진 짝을 일으켜 세운다(Gim revive)")
	expect(tw[2].state ~= "dead" and tw[2].state ~= "gone", "쓰러진 짝이 다시 섰다")
	expect(tw[2].hp <= math.floor(tw[2].maxHp * G.hp + 0.5) and tw[2].hp > 0, "절반의 체력으로")
	eq(tw[1].alone, nil, "시계는 끝났다")
	eq(Twin.haste(tw[1]), 1, "다시 둘이면 쉬는 틈이 돌아온다")
	eq(room.weekly.state, "fight", "싸움은 이어진다")
	-- 다시 하나를 쓰러뜨리면 시계가 다시 걸린다
	room:damageMob(tw[1], tw[1].hp + 10, p.x, p.id)
	eq(tw[2].alone, G.revive, "다시 쓰러뜨리면 다시 15초")
	room:damageMob(tw[2], tw[2].hp + 10, p.x, p.id)
	eq(room.weekly.state, "clear", "둘 다 눕히면 격파")
end

-- ---- ⑤ 맞부딪히는 물막이 ----
local function clashRun(room, p, heroes, tw, jump: boolean)
	local mid = (tw[1].a + tw[1].b) / 2
	room.clash.st, room.clash.t = "wait", 0
	for _, m in tw do
		m.state, m.rest, m.chain, m.pat = "idle", 99, nil, 0 -- (맞부딪히기 앞에 다른 패턴을 쓰지 않게)
	end
	local ev = {}
	for _ = 1, math.floor(9 / DT) do
		p.x = mid
		-- 뛰어넘는다: 달려드는 동안만 발이 높다(그 전에는 바닥)
		p.y = if jump and room.clash.st == "run" then FLOOR - 40 else FLOOR
		p.invuln = 0
		p.hp = p.maxHp or p.hp
		local going = room.clash.st ~= "wait"
		for _, e in room:step(heroes, DT) do
			if going or e.type == "gim" then
				table.insert(ev, e) -- (맞음은 맞부딪히기 동안의 것만 센다)
			end
		end
		if room.clash.st == "wait" and room.clash.t > 1 then
			break
		end
	end
	return ev
end
do
	local room, p, heroes, tw = open(4)
	expect(G.clash and G.clash.every == 22 and G.lock and G.lock.need == 3, "기믹 자료: 맞부딪히기(22초마다) · 잠그기(3초)")
	expect(def.story.anim.poses and def.story.anim.poses.reel and def.story.anim.poses.reel[1] == "death", "한 무릎의 자세(쓰러지는 동작의 한 장)")
	local ev = clashRun(room, p, heroes, tw, true)
	local phases, clashed = {}, false
	for _, e in ev do
		if e.type == "gim" and e.k == "clash" then
			phases[e.phase] = true
		elseif e.type == "gim" and e.k == "clashed" then
			clashed = true
		end
	end
	expect(phases.back and phases.tell and phases.run, "물러서기 · 웅크리기 · 내달리기를 화면에 알린다")
	expect(clashed, "가운데에서 뛰어넘으면 둘이 맞부딪힌다(Gim clashed)")
	expect((tw[1].reel or 0) > 0 and (tw[2].reel or 0) > 0 and tw[1].state == "reel", "둘 다 한 무릎(state reel)")
	local hp0 = tw[1].hp
	room:damageMob(tw[1], 100, p.x, p.id)
	eq(hp0 - tw[1].hp, math.floor(100 * G.clash.mul + 0.5), "한 무릎 꿇은 동안 더 아프다")
	local hurt = false
	for _, e in ev do
		if e.type == "hurt" and e.hero == p.id then
			hurt = true
		end
	end
	expect(not hurt, "뛰어넘은 사람은 맞지 않는다")
end
do
	local room, p, heroes, tw = open(5)
	local ev = clashRun(room, p, heroes, tw, false)
	local hurt, clashed = false, false
	for _, e in ev do
		if e.type == "hurt" and e.hero == p.id then
			hurt = true
		elseif e.type == "gim" and e.k == "clashed" then
			clashed = true
		end
	end
	expect(hurt, "가운데에 서 있기만 하면 맞는다")
	expect(not clashed and (tw[1].reel or 0) <= 0, "사람에게 부딪혀 선다 — 맞부딪히지 않는다")
end

-- ---- ⑥ 수문 잠그기 ----
do
	local room, p, heroes, tw = open(6)
	room.clash.t = 999 -- (맞부딪히기는 이 셈에서 빼 둔다)
	room:damageMob(tw[1], tw[1].hp + 10, p.x, p.id)
	eq(tw[2].alone, G.revive, "남은 쪽에 시계")
	local ev = {}
	for _ = 1, math.floor((G.lock.need + 0.5) / DT) do
		p.x, p.y = tw[1].x, FLOOR
		p.invuln = 1
		p.hp = p.maxHp or p.hp
		for _, e in room:step(heroes, DT) do
			table.insert(ev, e)
		end
	end
	local locked = false
	for _, e in ev do
		if e.type == "gim" and e.k == "locked" and e.mob == tw[1].id then
			locked = true
		end
	end
	expect(locked and tw[1].locked == true, "쓰러진 수문장 곁에 3초 서 있으면 수문이 잠긴다(Gim locked)")
	eq(tw[2].alone, nil, "잠그면 시계가 멈춘다")
	eq(Twin.haste(tw[2]), G.haste, "남은 쪽은 끝까지 몰아친다")
	run(room, p, heroes, G.revive + 1)
	expect(tw[1].state == "dead" or tw[1].state == "gone", "잠긴 수문장은 다시 서지 못한다")
	room:damageMob(tw[2], tw[2].hp + 10, p.x, p.id)
	eq(room.weekly.state, "clear", "남은 쪽만 쓰러뜨리면 격파")
end

-- ---- ⑦ 이야기 ----
do
	local q1 = Quests.def("wq08")
	eq(q1.chain, "wq08b", "보스 퀘스트가 끝나면 「물이 돌아온 우물」을 바로 받는다")
	local q2 = Quests.def("wq08b")
	expect(q2 ~= nil and q2.giver == "mason" and q2.endNpc == "mason" and q2.steps[1].type == "beat" and q2.steps[1].mob == "sluicekeeper", "쓰러뜨리고 도담에게 알린다")
	local h = Hero.new(88, "riven")
	Hero.setLevel(h, 110)
	h.quests.r4s4 = { done = true, c = {} }
	h.quests.wq08 = { done = false, c = { 1 } }
	expect(Hero.questDone(h, "wq08") ~= nil and h.quests.wq08b ~= nil, "문에서 끝나자마자 받는다")
	eq(#Quests.onBeat(h.quests, "sluicekeeper"), 1, "격파로 센다")
	expect(Quests.isReady(h.quests, "wq08b"), "도담에게 돌려줄 수 있다")
end
