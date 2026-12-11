-- 「달의 계승자」 — 구간 던전이 Lv.30부터 160까지 끊기지 않는다(2026-12-01 — 공방 design/dungeon.js의 dg3 ~ dg13 · maps.js의 문 · city.js에 이은 퀘스트 dq03 ~ dq13).
--  사용자: "지금 던전형식으로 경험치많이주는 컨텐츠 레벨대가 끊겨있어 최소 150라인까지는 던전들이 만들어져야해"
--  보는 것: ① 열셋 · 구간이 10레벨씩 이어진다(30 ~ 160) ② 던전마다 장면(몰려오기 163마리 · 그 레벨) · 문(그 방에 서 있고 퀘스트를 끝내야 열린다) · 큰 「!!」 퀘스트(그 레벨 · 문 앞에서 끝난다 · 주는 사람이 어딘가 서 있다)
--   ③ 던전마다 방을 돌려 본다: 몬스터가 가운데의 사람에게 몰려온다(제자리 몬스터 · 나는 몬스터도) · 나오는 대로 쓰러뜨리면 완료 ④ 들어가는 레벨 · 보상(Lv.150부터는 Lv.149의 셈)
local Rift = req("ReplicatedStorage/shared/lune/sim/rift")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local DG = Rift.DUNGEON
local SW = DG.swarm

-- ① 열셋 · 구간이 이어진다
eq(#DG.tiers, 13, "던전 열셋(Lv.30 ~ 200)")
eq(DG.tiers[1].lv, 30, "첫 던전은 Lv.30부터")
eq(DG.tiers[#DG.tiers].lvMax, N.LEVEL_CAP, "마지막 던전은 레벨 상한(200)까지 — Lv.160을 넘은 사람도 하루 한 번 들어갈 던전이 있다(2026-12-01 밤 점검: 겨울 이벤트의 「던전 n번」)")
for i = 2, #DG.tiers do
	eq(DG.tiers[i].lv, DG.tiers[i - 1].lvMax, ("구간이 이어진다: %s → %s"):format(DG.tiers[i - 1].id, DG.tiers[i].id))
	if i < #DG.tiers then
		eq(DG.tiers[i].lvMax - DG.tiers[i].lv, 10, DG.tiers[i].id .. " = 10레벨 구간")
	end
end
for lv = 30, N.LEVEL_CAP do
	local n = 0
	for _, t in DG.tiers do
		if lv >= t.lv and lv <= t.lvMax then
			n += 1
		end
	end
	expect(n >= 1, ("Lv.%d에 들어갈 던전이 있다"):format(lv))
end

-- 주는 사람이 서 있는 곳
local function standsIn(npc: string): string?
	for id, sc in SCENES.scenes do
		if typeof(sc) == "table" and sc.npcs then
			for _, n in sc.npcs do
				if n.id == npc then
					return id
				end
			end
		end
	end
	return nil
end

local names = {}
for _, t in DG.tiers do
	local id = t.id
	-- ② 자료
	expect(Rift.tier(id) ~= nil and Rift.isDungeon(Rift.tier(id)), id .. " = 던전")
	expect(names[t.name] == nil, id .. "의 이름이 겹치지 않는다: " .. t.name)
	names[t.name] = true
	local sc = SCENES.scenes[id]
	expect(sc ~= nil and sc.dungeon == id and sc.rift == id and sc.swarm == true, id .. " 장면(던전 · 몰려오기)")
	eq(t.total, 4 * SW.per + SW.last + SW.elites, id .. " 몬스터 수")
	eq(#sc.mobs, t.total, id .. " 장면의 몬스터 수")
	local elites = 0
	for _, m in sc.mobs do
		eq(m.lv, t.mobLv, id .. " 몬스터의 레벨 " .. m.kind)
		if m.elite then
			elites += 1
			eq(m.kind, t.elite, id .. " 정예의 종류")
		end
	end
	eq(elites, SW.elites, id .. " 정예 셋")
	expect(t.mobLv >= t.lv and t.mobLv <= t.lvMax, id .. " 몬스터의 레벨이 구간 안")
	eq(sc.portals[1].to, t.door.scene, id .. " 나가는 문 = 문이 선 방")
	local home = SCENES.scenes[t.door.scene]
	expect(home ~= nil, id .. " 문이 선 방이 있다: " .. tostring(t.door.scene))
	local door = nil
	for _, p in (home and home.portals) or {} do
		if p.dungeon == id then
			door = p
		end
	end
	expect(door ~= nil and door.to == id and door.done == t.quest, id .. " 문은 그 퀘스트를 끝내야 열린다")
	if door and home then
		eq(door.x, t.door.x, id .. " 문의 자리")
		expect(door.x > 40 and door.x < home.w * 16 - 40, id .. " 문이 방 안에 있다")
		for _, p in home.portals do
			if p ~= door then
				expect(math.abs(p.x - door.x) >= 5 * 16, ("%s 문이 다른 문과 5칸 넘게 떨어져 있다(%s · %d점)"):format(id, tostring(p.to), math.abs(p.x - door.x)))
			end
		end
	end
	local q = Quests.def(t.quest)
	expect(q ~= nil and q.big == true, id .. " 퀘스트 = 큰 「!!」")
	if q then
		eq(q.lv, t.lv, id .. " 퀘스트가 그 구간의 첫 레벨에 열린다")
		eq(q.giver, t.npc, id .. " 주는 사람")
		eq(q.endNpc, false, id .. " 그 자리에서 끝난다")
		eq(q.scene, t.door.scene, id .. " 퀘스트의 맵 = 문이 선 방")
		eq(q.steps[1].type, "use", id .. " 문에 손 대기")
		if door then
			expect(math.abs(q.steps[1].x - door.x) <= 30, id .. " 손 대는 자리 = 그 문 앞")
		end
		expect(standsIn(q.giver) ~= nil, id .. " 주는 사람이 어딘가 서 있다: " .. tostring(q.giver))
		expect(q.reward.xp > 0 and q.reward.money > 0, id .. " 퀘스트 보상")
	end

	-- ③ 방을 돌려 본다
	local room = Room.new(id .. "#1", SCENES.scenes[id .. "#1"], Random.new(11))
	local R = room.rift
	expect(R ~= nil and R.dungeon and R.swarm == true and R.total == t.total, id .. " 몰려오기의 방")
	local h = Hero.new(8200, "riven")
	h.level, h.x, h.y = t.lv + 5, sc.spawn.x, sc.spawn.y
	h.invuln = 1e9
	local heroes = { [h.id] = h }
	for _ = 1, math.floor((Rift.START + 9) / 0.05) do
		room:step(heroes, 0.05)
	end
	eq(R.state, "run", id .. " 싸우는 중")
	local near, alive = 0, 0
	for _, m in room.mobs do
		if m.wave and not m.away and m.state ~= "dead" and m.state ~= "gone" then
			alive += 1
			if math.abs(m.x - h.x) <= 110 then
				near += 1
			end
		end
	end
	expect(alive >= 6 and near >= 4, ("%s 몬스터가 가운데로 몰려왔다(서 있는 %d · 곁에 %d)"):format(id, alive, near))
	-- 종류마다 한 마리씩: 1초에 몰려오는 빠르기만큼 움직인다(제자리 몬스터 · 나는 몬스터도)
	local seen = {}
	for _, m in room.mobs do
		if m.wave and not seen[m.kind] then
			seen[m.kind] = true
			local was = { away = m.away, state = m.state, x = m.x, cd = m.cd, t = m.t, pace = m.pace }
			m.away, m.state, m.x, m.pace, m.cd, m.t = false, "idle", m.a + 20, 1, 99, 0
			local x0 = m.x
			room:stepMob(m, heroes, 1, {})
			expect(m.x - x0 >= SW.speed * 0.99, ("%s %s도 1초에 %d점쯤 몰려온다(%.1f)"):format(id, m.kind, SW.speed, m.x - x0))
			m.away, m.state, m.x, m.cd, m.t, m.pace = was.away, was.state, was.x, was.cd, was.t, was.pace
		end
	end
	local xp0 = h.xp
	for _ = 1, 6000 do
		room:step(heroes, 0.05)
		for _, m in room.mobs do
			if m.wave and not m.away and (m.state == "idle" or m.state == "run" or m.state == "atk") and math.random() < 0.02 then
				room:damageMob(m, m.hp + 1, m.x, h.id)
			end
		end
		if R.state ~= "run" then
			break
		end
	end
	eq(R.state, "clear", id .. " 모두 쓰러뜨리면 완료")
	eq(R.left, 0, id .. " 남은 몬스터 0")
	eq(h.xp, xp0, id .. " 하나하나는 경험치를 주지 않는다")

	-- ④ 들어가는 레벨
	local p = Hero.new(8300, "axion")
	p.rift = Rift.new()
	p.quests = { [t.quest] = { done = true, c = {} } }
	p.level = t.lv
	eq(Rift.canDungeon(p, t, 1760000000), nil, id .. " 구간의 첫 레벨에 들어간다")
	p.level = t.lvMax
	eq(Rift.canDungeon(p, t, 1760000000), nil, id .. " 구간의 끝 레벨에 들어간다")
	p.level = t.lv - 1
	expect(Rift.canDungeon(p, t, 1760000000) ~= nil, id .. " 구간 아래는 못 들어간다")
	p.level = t.lvMax + 1
	expect(Rift.canDungeon(p, t, 1760000000) ~= nil, id .. " 구간 위는 못 들어간다")
	p.level = t.lv
	p.quests = {}
	expect(Rift.canDungeon(p, t, 1760000000) ~= nil, id .. " 퀘스트를 끝내기 전에는 닫혀 있다")
end

-- 보상: 그 레벨의 한 레벨 경험치의 pay.need배 · Lv.150부터는 Lv.149의 셈(150부터의 곡선을 쓰지 않는다)
for _, lv in { 35, 55, 75, 95, 115, 135, 149 } do
	eq(Rift.dungeonXp(lv), math.max(1, math.floor(N.xpNeed(lv) * DG.pay.need + 0.5)), ("Lv.%d의 보상 = 한 레벨의 %d%%"):format(lv, DG.pay.need * 100))
end
eq(Rift.dungeonXp(155), Rift.dungeonXp(149), "Lv.155의 보상 = Lv.149의 셈")
expect(Rift.dungeonXp(145) > Rift.dungeonXp(135) and Rift.dungeonXp(135) > Rift.dungeonXp(55), "보상은 레벨을 따라 커진다")
-- Lv.200(상한)은 경험치를 받지 않는다(Hero.gainXp) — 던전 · 토벌의 창과 완료 판에 받지 못하는 수를 적지 않는다(2026-12-11 S721)
eq(Rift.dungeonXp(N.LEVEL_CAP), 0, "Lv.200의 던전 보상 경험치 = 0(「거울 호수」 Lv.150~200)")
expect(Rift.dungeonXp(N.LEVEL_CAP - 1) > 0, "Lv.199는 그대로 받는다")
for _, t in Rift.DATA.tiers do
	eq(Rift.riftXp(t, N.LEVEL_CAP - 1), t.pay.xp, t.id .. " 토벌: Lv.199는 pay.xp 그대로")
	eq(Rift.riftXp(t, N.LEVEL_CAP), 0, t.id .. " 토벌: Lv.200은 경험치 0")
end

-- 스케줄러(sim/schedule.luau): 던전의 줄은 지금 레벨의 구간 것 · 오늘 끝낸 것만(열셋을 다 적지 않는다) · Lv.30 아래에는 첫 던전 하나
do
	local Schedule = req("ReplicatedStorage/shared/lune/sim/schedule")
	local Attend = req("ReplicatedStorage/shared/lune/sim/attend")
	local NOW = 1760000000
	local function rows(level: number, doneId: string?)
		local h = Hero.new(8400, "axion")
		h.level = level
		h.rift = Rift.new()
		if doneId then
			Rift.dungeonMark(h.rift, doneId, NOW)
		end
		local out = {}
		for _, r in Schedule.view(h, { att = Attend.new() }, NOW).daily do
			if string.sub(r.id, 1, 8) == "dungeon:" then
				table.insert(out, string.sub(r.id, 9))
			end
		end
		return table.concat(out, ",")
	end
	eq(rows(1), "dg1", "Lv.1 — 첫 던전 하나(잠김)")
	eq(rows(35), "dg1", "Lv.35 — 그 구간의 던전")
	eq(rows(40), "dg1,dg2", "Lv.40 — 두 구간에 걸친 레벨은 둘")
	eq(rows(95), "dg7", "Lv.95")
	eq(rows(155), "dg13", "Lv.155")
	eq(rows(125, "dg9"), "dg9,dg10", "오늘 끝낸 던전은 구간을 벗어나도 적는다")
	eq(rows(170), "dg13", "Lv.160을 넘어도 마지막 던전의 줄이 있다")
end

-- 던전 창의 글(client ui/dungeonWindow.luau — 속의 폭 UI.layout.dungeon.w): 이름은 한 줄(폭 - 80) · 설명은 textLines줄 안에 — 한국어 · 영어 모두
do
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	local pixelText = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.Register("body", KIT.font.body, {})
	local UIG = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local S = UIG.layout.dungeon
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		for _, t in DG.tiers do
			local n = #string.split(pixelText.Wrap(t.text, S.w, "small"), "\n")
			expect(n <= S.textLines, ("%s %s: 설명이 %d줄에 든다(%d줄)"):format(code, t.id, S.textLines, n))
			local wd = pixelText.Measure(t.name, "body")
			expect(wd <= S.w - 80, ("%s %s: 이름이 한 줄에 든다(%d / %d)"):format(code, t.id, wd, S.w - 80))
			expect(not (code == "en" and Lang.hasHangul(Lang.t(t.name))), ("%s %s: 영문 이름"):format(code, t.id))
		end
	end
	Lang.set("ko")
	pixelText.SetTranslator(Lang.t)
end

-- 큰 「!!」: 구간의 첫 레벨이 되면 주는 사람의 머리 위에 뜬다(그 사람이 선 맵 가운데 적어도 한 곳 — 주민은 제가 선 지역의 퀘스트만 준다) · 그 아래 레벨에는 없다 · 끝내면 없다
--  (같은 사람이 다른 큰 퀘스트도 준다 — 하늬 · 아궁 할멈: 그것들은 모두 끝낸 책으로 본다)
local QD = req("ReplicatedStorage/shared/lune/data/quests.generated")
for _, t in DG.tiers do
	local q = Quests.def(t.quest)
	local at, below, after = nil, false, false
	local others = {}
	for _, d in QD.list do
		if d.id ~= t.quest then
			others[d.id] = { done = true, c = {} }
		end
	end
	local done = table.clone(others)
	done[t.quest] = { done = true, c = {} }
	for id, sc in SCENES.scenes do
		if typeof(sc) == "table" and sc.npcs and not string.find(id, "#") then
			for _, n in sc.npcs do
				if n.id == q.giver then
					if Quests.mark(table.clone(others), t.lv, q.giver, sc.region, sc.also) == "!!" then
						at = at or id
					end
					if Quests.mark(table.clone(others), t.lv - 1, q.giver, sc.region, sc.also) == "!!" then
						below = true
					end
					if Quests.mark(done, t.lv, q.giver, sc.region, sc.also) == "!!" then
						after = true
					end
				end
			end
		end
	end
	expect(at ~= nil, ("%s: Lv.%d에 %s의 머리 위에 큰 「!!」가 뜨는 맵이 있다"):format(t.id, t.lv, tostring(q.giver)))
	expect(not below, ("%s: Lv.%d에는 아직 없다"):format(t.id, t.lv - 1))
	expect(not after, t.id .. ": 끝낸 뒤에는 없다")
end
