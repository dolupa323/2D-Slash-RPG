-- 「달의 계승자」 — 잠든 첫 용: 용암 거인 뒤의 첫 보스 · 기믹 「만월의 숨」 · 「마지막 한 수」(2026-11-14 — 닫아 둔다 = 관리자만).
--  사용자: "이것도 다만들면 용암거인 이후 보스도 설계하고 만들고있어라 용암거인 이후는 공개는안하고 미리 만들어만 두자"
--  보는 것: ① 자료(문 = 용의 무덤의 첫 용의 머리뼈 · 방 = 첫 용의 잠자리 · 보스 퀘스트 = 이슬의 「달이 다시 찰 때」(5편 끝 뒤) · 관리자만 · 동작)
--   ② 만월의 숨: 무덤돌 그림자 안은 맞지 않고 밖은 최대 체력의 85%
--   ③ 마지막 한 수: 체력 25% 아래로 내려가지 않다가 심장이 열린다 · 열린 동안 보통의 피해는 0 · 각성기를 맞힌 사람마다 봉인 한 칸(같은 사람은 한 번) · 다 차면 격파
--   ④ 못 채우면 봉인이 풀려 몰아친다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Seal = req("ReplicatedStorage/shared/lune/sim/sealgim")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
local WM = req("ReplicatedStorage/shared/lune/ui/worldmap")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("firstdragon")
expect(b ~= nil and b.room == "r5fd" and b.quest == "wq11" and b.door.scene == "r5c1", "잠든 첫 용: 방 첫 용의 잠자리 · 보스 퀘스트 · 문은 용의 무덤")
expect(b ~= nil and not b.dev, "release false를 지웠다(2026-11-26 — 금요일 저녁에 열린다)")
-- 못 박은 출현 시각(2026-11-26 사용자 "잔재만 금요일 저녁에 공개되면된다"): 2026-11-27(금) 20:00 KST = 11:00 UTC
local RV = req("ReplicatedStorage/shared/lune/sim/reveal")
eq(b.reveal and b.reveal.at, 1795788000, "출현 시각 = 2026-11-27 23:00 KST")
eq(os.date("!%Y-%m-%d %H:%M", 1795788000 + 9 * 3600), "2026-11-27 23:00", "(KST로 읽으면 금요일 23:00)")
expect(b.reveal.open ~= nil and #b.reveal.lines >= 6 and #b.reveal.marks >= 5, "출현의 안내 글 · 떡밥의 말 · 알림의 때")
local savedAt = RV.at.firstdragon
RV.at.firstdragon = nil -- (서버가 아직 보내지 않았어도 자료의 시각으로 센다)
expect(not RV.open("firstdragon", 1795788000 - 1), "그 1초 전에는 닫혀 있다")
expect(RV.open("firstdragon", 1795788000), "그 시각에 열린다")
eq(RV.left("firstdragon", 1795788000 - 3600), 3600, "남은 시간 = 자료의 시각에서")
RV.at.firstdragon = savedAt
local door
for _, p in SCENES.scenes.r5c1.portals do
	if p.weekly == "firstdragon" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq11", "용의 무덤의 첫 용의 머리뼈 = 보스의 문")
local def = COMBAT.mobs.firstdragon
local G = def.story.gimmick
expect(G ~= nil and G.mod == "seal" and G.heart.at == 0.25 and G.heart.time == 30 and #G.moon.safe == 3, "기믹: 만월의 숨(그림자 셋) · 마지막 한 수(25% · 30초)")
expect(def.speed == 0 and not def.story.fixed, "걷지 않고 돌아보기만 한다")
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "breath", "wing", "rain", "pillar", "moon", "open", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
local q = Quests.def("wq11")
expect(q ~= nil and q.after == "r5m15" and q.giver == "shrinekeeper" and q.playable == true and q.reveal == "firstdragon", "보스 퀘스트: 이슬의 「달이 다시 찰 때」(5편 끝 뒤) · 출현한 뒤에 받는다")
local _, wn = WM.nodeOf("r5fd")
local _, wl = WM.nodeOf("r5c1")
eq(wn, wl, "월드맵: 보스 방은 용의 무덤과 같은 자리")

-- ---- 방 ----
local scene = SCENES.scenes.r5fd
local FLOOR = scene.spawn.y
local function open(seed: number, xs)
	local room = Room.new("r5fd#wn" .. seed, scene, Random.new(seed))
	local heroes = {}
	for i, x in xs do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 165)
		p.x, p.y = x, FLOOR
		heroes[p.id] = p
	end
	for _ = 1, 30 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "firstdragon" then
			boss = m
		end
	end
	return room, heroes, boss
end
local function run(room, heroes, seconds: number, events, keep)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, p in heroes do
			if keep then
				p.x, p.y = keep[p.id] or p.x, FLOOR
			end
		end
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end

-- ---- ② 만월의 숨: 그림자 안 / 밖 ----
do
	local room, heroes, m = open(1, { G.moon.safe[1], 200 })
	expect(m ~= nil and m.seal ~= nil, "첫 용이 선다(봉인의 셈이 붙었다)")
	local inS, outS
	for _, p in heroes do
		if p.x == G.moon.safe[1] then
			inS = p
		else
			outS = p
		end
	end
	m.state, m.rest = "idle", 99
	m.seal.moonT = 0
	local keep = { [inS.id] = inS.x, [outS.id] = outS.x }
	local ev = {}
	run(room, heroes, 0.1, ev, keep)
	expect(m.seal.moon ~= nil and (m.state == "mooncall" or m.state == "moon"), "만월을 부른다(예고)")
	local sent
	for _, e in ev do
		if e.type == "gim" and e.k == "moon" then
			sent = e
		end
	end
	expect(sent ~= nil and sent.safe and #sent.safe == 3, "화면에 그림자 셋을 보낸다")
	inS.invuln, outS.invuln = 0, 0
	inS.hp, outS.hp = inS.maxHp, outS.maxHp
	local hp0 = outS.hp
	run(room, heroes, G.moon.tell + 0.2, ev, keep)
	eq(inS.hp, inS.maxHp, "무덤돌 그림자 안은 맞지 않는다")
	expect(hp0 - outS.hp >= math.floor(outS.maxHp * G.moon.dmg) - 1, "그림자 밖은 최대 체력의 85%(막을 수 없는 피해)")
	expect(m.seal.moon == nil and m.seal.moonT > 0, "만월이 지나고 다음 만월까지의 시계가 돈다")
end

-- ---- ③ 마지막 한 수: 25%에서 멈춤 → 심장 → 각성기로 봉인 → 격파 ----
do
	local room, heroes, m = open(2, { 250, 650 })
	local list = {}
	for _, p in heroes do
		table.insert(list, p)
	end
	room:damageMob(m, m.maxHp * 2, list[1].x, list[1].id)
	eq(m.hp, math.ceil(m.maxHp * G.heart.at), "심장이 열리기 전에는 체력 25% 아래로 내려가지 않는다")
	local ev = {}
	run(room, heroes, 0.2, ev)
	eq(m.state, "open", "심장이 열린다(state open)")
	eq(m.seal.need, 2, "봉인 칸 = 그때 방에 있던 사람 수")
	local hp1 = m.hp
	room:damageMob(m, 5000, list[1].x, list[1].id)
	eq(m.hp, hp1, "열린 동안 보통의 피해는 닿지 않는다")
	expect(Seal.immune(room, m), "열린 동안 맞지 않는다(Room:strike)")
	local aw = Awaken.idOf("riven")
	expect(not Seal.awaken(room, m, list[1], "riven_q1"), "각성기가 아닌 기술은 봉인을 채우지 않는다")
	eq(m.seal.n, 0, "(봉인 0칸 그대로)")
	expect(not Seal.awaken(room, m, list[1], aw), "첫 사람의 각성기 = 봉인 한 칸")
	expect(not Seal.awaken(room, m, list[1], aw), "같은 사람은 한 번만 센다")
	eq(m.seal.n, 1, "봉인 1칸")
	expect(Seal.awaken(room, m, list[2], aw), "둘째 사람의 각성기 = 봉인이 다 찼다")
	eq(m.hp, 0, "첫 용이 다시 물 밑에 묶여 쓰러진다(격파)")
	local sealed = false
	for _, e in room.gimQ or {} do
		if e.k == "sealed" then
			sealed = true
		end
	end
	expect(sealed, "화면에 알린다(sealed)")
end

-- ---- ④ 못 채우면 몰아친다 ----
do
	local room, heroes, m = open(3, { 250 })
	room:damageMob(m, m.maxHp, 250, nil)
	local ev = {}
	run(room, heroes, 0.2, ev)
	eq(m.state, "open", "심장이 열린다")
	run(room, heroes, G.heart.time + 0.5, ev)
	local fail = false
	for _, e in ev do
		if e.type == "gim" and e.k == "fail" then
			fail = true
		end
	end
	expect(fail and m.state ~= "open" and m.seal.rage, "30초 안에 못 채우면 봉인이 풀린다")
	eq(Seal.haste(m), G.heart.rest, "풀린 뒤에는 쉬는 틈이 짧다(몰아친다)")
	local hp0 = m.hp
	room:damageMob(m, 100, 250, nil)
	eq(hp0 - m.hp, 100, "그 뒤에는 보통의 피해가 다시 닿는다")
end

-- ---- ⑤ 수정 비: 박힌 수정이 6초 남는다(닿으면 아프다) ----
do
	local room, heroes, m = open(4, { 600 })
	local P = {}
	for _, q in def.story.patterns do
		P[q.id] = q
	end
	expect(P.rain and P.rain.spots.stay == 6, "수정 비의 수정은 6초 박혀 남는다(stay)")
	-- (2026-12-10 S699 사용자 "지금 수정위치 공중에뜨는거 알아?": 박힌 장 hold가 옛 그림의 2째 그대로라 에테르로 다시 그린 11장에서는 떨어지던 수정이 바닥 17점 위에 6초 멈춰 있었다)
	local fx = CHARS.chars[def.sprite].clips[P.rain.spots.fx]
	local fr = fx and fx.frames[P.rain.spots.hold + 1] -- (hold = 0부터 센 장)
	expect(fr ~= nil and fr[7] + fr[5] >= fx.fh - 2, "박힌 수정의 장이 바닥에 닿아 있다(장의 아래 끝 = 칸의 아래 끝 · 공중에 뜨지 않는다)")
	local fall = 0
	for i = 1, P.rain.spots.hold do
		local f = fx.frames[i]
		if f[7] + f[5] < fx.fh - 2 then
			fall += 1
		end
	end
	expect(fall / fx.fps <= 0.25, ("수정이 떨어지는 동안(바닥에 닿기 전의 장) %.2f초 ≤ 0.25초"):format(fall / fx.fps))
	room.blasts = room.blasts or {}
	table.insert(room.blasts, { mob = m, x = 600, y = FLOOR, t = 0.01, def = P.rain.spots, mul = 1 })
	run(room, heroes, 0.2)
	expect(room.stays ~= nil and #room.stays == 1, "떨어진 자리에 수정이 박혀 남는다")
	run(room, heroes, P.rain.spots.stay + 0.2)
	local left = 0
	for _, st in room.stays do
		if st.x == 600 then
			left += 1 -- (그동안 첫 용이 새로 쓴 수정 비의 수정은 세지 않는다 — 2026-12-02부터 수정 비가 정말 떨어진다)
		end
	end
	eq(left, 0, "6초 뒤 사라진다")
end

-- ---- ⑥ 검은 맥박(회복 금지 — 2026-11-27 사용자 "그리고 잔재에 회복금지패턴 재밌게넣어봐 기믹도넣고") ----
--  핏줄이 붙는다 → 아무 회복도 못 받는다(물약은 가방에 그대로) → 심장이 마신다(쓰러뜨리지 않는다) → 달빛 줄기에 서면 끊어진다 → 다 끊으면 심장이 멎는다 / 남으면 잔재가 체력을 되찾는다
do
	local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local P = G.pulse
	expect(P ~= nil and P.time > 0 and P.beams.n >= 3 and P.choke.mul > 1 and G.words.banned ~= nil, "검은 맥박의 자료(핏줄 · 달빛 줄기 · 멎은 심장 · 말)")
	expect(def.story.anim and def.story.anim.poses and def.story.anim.poses.pulse and def.story.anim.poses.choke, "자세: 예고(pulse) · 멎은 심장(choke)")
	local room, heroes, m = open(5, { 200, 600 })
	local list = {}
	for _, p in heroes do
		table.insert(list, p)
	end
	table.sort(list, function(x, y)
		return x.id < y.id
	end)
	local a, c = list[1], list[2]
	a.x, c.x = 200, 600
	local keep = { [a.id] = 200, [c.id] = 600 }
	local function begin(ev)
		m.state, m.rest = "idle", 99
		m.seal.moonT, m.seal.pulseT = 999, 0
		run(room, heroes, 0.1, ev, keep)
		expect(m.seal.pulse ~= nil and m.state == "pulse", "심장이 크게 뛴다(예고 — state pulse)")
		m.seal.pulse.nextBeam = 999 -- (자동 검사는 달빛 줄기를 손으로 놓는다)
	end
	local function beam(x: number)
		local p = m.seal.pulse
		table.insert(p.beams, { x = x, lit = p.age, till = p.age + 2 })
	end
	-- 만월과 겹치지 않는다
	m.state, m.rest = "idle", 99
	m.seal.moonT, m.seal.pulseT = 10, 0
	run(room, heroes, 0.1, nil, keep)
	expect(m.seal.pulse == nil and m.seal.pulseT > 10, "만월까지 맥박이 다 뛸 틈이 없으면 만월 뒤로 미룬다")
	-- 핏줄 · 회복 금지
	local ev = {}
	begin(ev)
	expect(Seal.latched(m, a) and Seal.latched(m, c), "살아 있는 사람마다 검은 핏줄")
	local sent
	for _, e in ev do
		if e.type == "gim" and e.k == "pulse" then
			sent = e
		end
	end
	expect(sent ~= nil and #sent.who == 2, "화면에 핏줄이 붙은 사람들을 보낸다")
	a.hp = math.floor(a.maxHp * 0.5)
	expect(not Hero.canHeal(a), "핏줄이 붙은 사람은 회복할 수 없다")
	Bag.give(a, "potion4", 3)
	a.potionWait = 0
	local healed, why = Hero.drink(a, "potion4")
	expect(healed == nil and why == G.words.banned, "물약을 마시지 못한다 — " .. tostring(why))
	eq(Bag.count(a, "potion4"), 3, "물약은 가방에 그대로")
	local hp0 = a.hp
	a.buffs = a.buffs or {}
	eq(Buffs.regen(a, 5), 0, "지속 회복도 차지 않는다")
	eq(a.hp, hp0, "(체력 그대로)")
	-- 예고가 끝나면 패턴을 다시 고른다(맥박은 그대로)
	run(room, heroes, P.tell, ev, keep)
	expect(m.state ~= "pulse" and m.seal.pulse ~= nil, "예고 뒤에는 다시 싸운다(맥박은 그대로 뛴다)")
	m.rest = 99
	-- 심장이 마신다(쓰러뜨리지 않는다)
	c.hp = 2
	local a0 = a.hp
	run(room, heroes, P.beat + 0.1, ev, keep)
	m.rest = 99
	eq(a0 - a.hp, math.floor(a.maxHp * P.drain + 0.5), "beat초마다 최대 체력의 drain몫을 마신다")
	expect(c.alive and c.hp == 1, "마셔도 쓰러뜨리지 않는다(1이 남는다)")
	local soft = false
	for _, e in ev do
		if e.type == "hurt" and e.hero == a.id and e.soft then
			soft = true
		end
	end
	expect(soft, "맞은 것이 아니다(soft — 깜박임 · 무적 틈 없음)")
	-- 달빛 줄기에 서면 그 사람의 핏줄만 끊어진다
	beam(200)
	run(room, heroes, 0.1, ev, keep)
	m.rest = 99
	expect(not Seal.latched(m, a) and Hero.canHeal(a), "달빛 줄기에 선 사람의 핏줄이 끊어진다 → 회복이 된다")
	expect(Seal.latched(m, c) and not Hero.canHeal(c), "줄기 밖의 사람은 그대로")
	healed = Hero.drink(a, "potion4")
	expect(healed ~= nil and healed > 0, "끊어진 뒤에는 물약을 마신다")
	-- 남은 채 끝나면 잔재가 체력을 되찾는다
	m.hp = math.floor(m.maxHp * 0.8)
	local mh = m.hp
	ev = {}
	run(room, heroes, P.time, ev, keep)
	local gorge
	for _, e in ev do
		if e.type == "gim" and e.k == "gorge" then
			gorge = e
		end
	end
	expect(gorge ~= nil and gorge.n == 1, "끝까지 남은 사람 1 — 잔재가 그 숨을 마신다")
	expect(m.hp - mh >= math.floor(m.maxHp * P.gorge) - 1, "남은 사람마다 최대 체력의 gorge몫을 되찾는다")
	expect(m.seal.pulse == nil and Hero.canHeal(c), "맥박이 끝나면 회복이 된다")
	-- 다 끊으면 심장이 멎는다(받는 피해 mul배)
	begin({})
	run(room, heroes, P.tell, nil, keep)
	beam(200)
	beam(600)
	ev = {}
	run(room, heroes, 0.1, ev, keep)
	expect(m.seal.choke ~= nil and m.state == "choke", "핏줄을 다 끊으면 심장이 멎는다(state choke)")
	m.hp = math.floor(m.maxHp * 0.8)
	eq(Seal.dmgIn(room, m, 1000), 1300, "멎은 동안 받는 피해 1.3배")
	run(room, heroes, P.choke.time + 0.1, nil, keep)
	expect(m.seal.choke == nil and m.state ~= "choke", "멎은 시간이 지나면 다시 선다")
	-- 심장이 열리면 맥박은 벌칙 없이 거둔다
	begin({})
	room:damageMob(m, m.maxHp * 2, 200, a.id)
	run(room, heroes, 0.2, nil, keep)
	expect(m.state == "open" and m.seal.pulse == nil and Hero.canHeal(a) and Hero.canHeal(c), "마지막 한 수(심장이 열림)에서 맥박을 거둔다")
end

-- ---- ⑦ 몸에 붙어 치는 사람(2026-12-02 사용자 "가운데 딱붙어서 때리는데 클리어나오면안되지") ----
--  그 전: 달빛 숨은 몸에서 30 · 뼈 날개는 20점부터라 몸에 붙으면 아무 패턴도 맞지 않았다 → 둘 다 0부터 + 「수정 가시」(몸 둘레 좌우 110 · 뛰어도 맞는다)
do
	local P = {}
	for _, q in def.story.patterns do
		P[q.id] = q
	end
	expect(P.spike ~= nil and P.spike.zone.from < 0 and P.spike.zone.to > 0 and P.spike.zone.up >= 999, "수정 가시: 몸 양쪽 · 뛰어도 맞는다")
	expect(P.breath.zone.from <= 0 and P.wing.zone.from <= 0, "달빛 숨 · 뼈 날개가 몸에 붙은 사람도 친다")
	local room, heroes, m = open(6, { 400, 460, 700 })
	local list = {}
	for _, p in heroes do
		table.insert(list, p)
	end
	table.sort(list, function(x, y)
		return x.id < y.id
	end)
	local function hitBy(p, who)
		for _, h in heroes do
			h.invuln, h.hp, h.alive = 0, h.maxHp, true
		end
		local ev = {}
		room:bossStrike(m, p, heroes, ev)
		local got = {}
		for _, e in ev do
			if e.hero then
				got[e.hero] = true
			end
		end
		return got
	end
	m.dir = 1
	list[1].x, list[2].x, list[3].x = m.x - 20, m.x + 20, m.x + 300
	list[1].y, list[2].y, list[3].y = FLOOR - 40, FLOOR, FLOOR -- 왼쪽 사람은 뛰어 있다
	local got = hitBy(P.spike)
	expect(got[list[1].id] and got[list[2].id], "수정 가시: 몸 양쪽에 붙은 사람을 친다(경고 동안 뛴 적이 없으면 치는 순간 떠 있어도 — 뛴 사람은 ⑧)")
	expect(not got[list[3].id], "수정 가시: 멀리 물러난 사람은 맞지 않는다")
	list[1].y = FLOOR
	list[2].x = m.x + 5
	got = hitBy(P.breath)
	expect(got[list[2].id], "달빛 숨: 앞쪽으로 몸에 붙은 사람도 맞는다")
	expect(not got[list[1].id], "달빛 숨: 등 뒤는 그대로 피할 자리")
	got = hitBy(P.wing)
	expect(got[list[2].id], "뼈 날개: 앞쪽으로 몸에 붙은 사람도 맞는다")
end

-- ---- ⑧ 경고를 보고 뛰면 피한다(2026-12-10 S699 사용자 "근거리 패턴 경고장판보고 점프하면 피해져야지") ----
--  전에는 치는 그 순간에 발이 up보다 높아야만 피했다: 경고를 보자마자 뛰면 0.84초 뒤 내려앉아 뼈 날개(예고 1.0초)를 맞았고,
--  수정 가시(1.2초 · 뛰어도 맞음)는 달리기 92점/초로 몸 가운데에서 범위 끝까지 갈 수 없었다 → jumpDodge: 경고가 뜬 동안 한 번이라도 바닥에서 8점 넘게 떠올랐으면 맞지 않는다
do
	local P, idx = {}, {}
	for i, q in def.story.patterns do
		P[q.id], idx[q.id] = q, i
	end
	expect(P.spike.jumpDodge and P.wing.jumpDodge, "수정 가시 · 뼈 날개 = 경고를 보고 뛰면 피한다(jumpDodge)")
	expect(not P.breath.jumpDodge and not P.rain.jumpDodge and not P.pillar.jumpDodge, "다른 패턴은 그대로")
	for _, id in { "spike", "wing" } do
		local room, heroes, m = open(7, { 300, 300 })
		local list = {}
		for _, h in heroes do
			table.insert(list, h)
		end
		table.sort(list, function(x, y)
			return x.id < y.id
		end)
		local stay, hop = list[1], list[2]
		m.seal.moonT, m.seal.pulseT = 999, 999
		m.dir = 1
		stay.x, hop.x = m.x + 30, m.x + 30 -- 둘 다 몸 앞에 붙어 있다
		for _, h in heroes do
			h.invuln, h.hp, h.alive = 0, h.maxHp, true
		end
		room:bossBegin(m, idx[id], nil, stay)
		local tell = P[id].tell
		local t = 0
		for _ = 1, math.floor((tell + 0.15) / DT + 0.5) do
			t += DT
			stay.y = FLOOR
			-- 경고가 뜨자마자(0.1초) 뛰어 0.84초 동안 떠 있다가 내려앉는다 — 치는 순간에는 바닥에 서 있다
			hop.y = if t >= 0.1 and t < 0.94 then FLOOR - 40 else FLOOR
			stay.x, hop.x = m.x + 30, m.x + 30
			room:step(heroes, DT)
		end
		expect(stay.hp < stay.maxHp, P[id].name .. ": 경고 동안 서 있던 사람은 맞는다")
		eq(hop.hp, hop.maxHp, P[id].name .. ": 경고를 보고 뛰었다가 치기 전에 내려앉은 사람도 맞지 않는다")
	end
end

-- ---- ⑨ 바인드 면역을 화면에 보낸다(2026-12-10 S699 사용자 "면역 90초는 보스 체력바 밑에 떠야하는거고") ----
do
	local room, heroes, m = open(8, { 300 })
	m.bindImm = 55.2
	local row
	for _, r in room:snapshot() do
		if r[1] == m.id then
			row = r
		end
	end
	expect(row ~= nil and row[16] == 56, "스냅샷의 열여섯째 = 보스가 다시 묶이지 않는 남은 초(올림)")
	expect(row ~= nil and row[13] == false and row[14] == false and row[15] == false, "그 앞의 칸은 false로 채운다(배열에 구멍이 없다)")
	m.bindImm = 0
	for _, r in room:snapshot() do
		if r[1] == m.id then
			row = r
		end
	end
	expect(row[16] == nil, "면역이 없으면 보내지 않는다")
	local W = Weekly.DATA.words
	expect(W.bindImm ~= nil and string.find(W.bindImm, "{t}", 1, true) ~= nil, "보스 바 밑의 글 「바인드 면역 {t}」")
	local EN = req("ReplicatedStorage/shared/lune/data/lang_en.generated")
	local ES = req("ReplicatedStorage/shared/lune/data/lang_es.generated")
	local TH = req("ReplicatedStorage/shared/lune/data/lang_th.generated")
	local JA = req("ReplicatedStorage/shared/lune/data/lang_ja.generated")
	for name, D in { en = EN, es = ES, th = TH, ja = JA } do
		local dict = D.words or D
		local hit = false
		for k, v in dict do
			if k == W.bindImm and type(v) == "string" and string.find(v, "{1}", 1, true) then
				hit = true
			end
		end
		expect(hit, "「바인드 면역 {t}」의 " .. name .. " 번역")
	end
end
