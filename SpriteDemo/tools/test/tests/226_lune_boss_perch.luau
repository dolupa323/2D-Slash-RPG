-- 성벽 거인 · 쇠사슬 간수 — 몸에 붙거나 공중 발판에 서서 잡던 것(2026-12-02 유저 의견 → 사용자 "보스개선은하고")
--  ① 앞쪽이면 몸에 붙어도 맞는다(zone.from 0) · 등 뒤는 그대로 피할 자리
--  ② 성벽 돌 던지기: 발판 위의 사람에게만 · 그 발판의 높이에서 터진다 · 뛰어내리면 피한다
--  ③ 등롱 불꽃: 터지기 0.4초 전까지 겨눈 사람을 따라간다 · 그 뒤에 비키면 피한다 · 발판 위에서는 더 자주
--  ④ 화면에 보내는 겨눈 발판의 높이(열다섯째) · BossPat.floorBelow
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local BossPat = req("ReplicatedStorage/shared/lune/sim/bosspat")
local DT = 1 / 20
local KEY = "r1c4"
local scene = SCENES.scenes[KEY]
local FLOOR = scene.spawn.y
local PLAT = FLOOR - 48 -- 망루 꼭대기의 공중 발판(칸 11 ~ 14 · 30 ~ 33)
local PLAT_X = 13 * 16 -- 왼쪽 발판의 가운데쯤

local function hero(id: number, quest: string)
	local h = Hero.new(id, "riven")
	Hero.setLevel(h, 28)
	h.x, h.y = scene.spawn.x, FLOOR
	h.quests[quest] = { done = false, c = {} }
	return h
end
local function run(room, heroes, seconds: number, each)
	local events = {}
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, e in room:step(heroes, DT) do
			table.insert(events, e)
		end
		if each then
			each()
		end
	end
	return events
end
local function hurts(events, id): number
	local n = 0
	for _, e in events do
		if e.type == "hurt" and e.hero == id then
			n += 1
		end
	end
	return n
end
local function bossOf(room, kind: string)
	for _, m in room.bosses do
		if m.kind == kind then
			return m
		end
	end
	return nil
end
local function patOf(def, id: string)
	for i, p in def.story.patterns do
		if p.id == id then
			return p, i
		end
	end
	error("없는 패턴 " .. id)
end

-- ---- ④ 바닥 · 발판 ----
eq(BossPat.floorBelow(scene, PLAT_X, PLAT), PLAT, "발판 위에 선 사람 = 그 발판의 높이")
eq(BossPat.floorBelow(scene, PLAT_X, PLAT - 30), PLAT, "발판 위로 뛰어오른 사람 = 내려설 발판의 높이")
eq(BossPat.floorBelow(scene, PLAT_X, FLOOR - 20), FLOOR, "발판 아래에서 뛴 사람 = 바닥")
eq(BossPat.floorBelow(scene, 400, PLAT), FLOOR, "발판이 없는 곳 = 바닥")
-- 발판 끝에 몸 가운데가 허공에 걸쳐 선 사람(2026-12-02 전면 점검 — 그 전: 몸 가운데 칸 하나만 봐서 아래 바닥에서 터졌다 · 발판이 up보다 높으면 안 맞았다)
eq(BossPat.floorBelow(scene, 15 * 16 + 3, PLAT), PLAT, "발판 오른쪽 끝에 걸쳐 선 사람 = 그 발판")
eq(BossPat.floorBelow(scene, 11 * 16 - 4, PLAT), PLAT, "발판 왼쪽 끝에 걸쳐 선 사람 = 그 발판")
eq(BossPat.floorBelow(scene, 15 * 16 + 6, PLAT), FLOOR, "몸이 발판에서 다 벗어나면 = 바닥")

-- ---- 자료 ----
for _, kind in { "towerlieutenant", "scoutcaptain" } do
	local def = COMBAT.mobs[kind]
	for _, p in def.story.patterns do
		if p.zone then
			eq(p.zone.from <= 0, true, ("%s %s: 앞쪽이면 몸에 붙어도 맞는다(zone.from %d)"):format(kind, p.id, p.zone.from))
		end
	end
end
do
	local p = patOf(COMBAT.mobs.towerlieutenant, "rubble")
	expect(p.high and p.high >= 16 and p.spots.aim == "perch" and p.spots.look == "rock" and p.spots.fx ~= nil and p.tell >= 1.2, "성벽 돌 던지기: 발판 위에서만 · 발판의 높이 · 돌 · 터지는 그림 · 예고 1.2초 넘게")
	local f = patOf(COMBAT.mobs.scoutcaptain, "flame")
	expect(f.spots.aim == "perch" and f.spots.follow and f.spots.follow >= 0.3 and f.spots.look == "flame" and f.spots.fx ~= nil and f.tell - f.spots.follow >= 1, "등롱 불꽃: 따라가다 멈춘다(멈춘 뒤 비킬 틈) · 그림")
	local fh = patOf(COMBAT.mobs.scoutcaptain, "flameHigh")
	expect(fh.high ~= nil and fh.every < f.every, "등롱 불꽃: 발판 위에서는 더 자주")
end

-- ---- ① · ② 성벽 거인 ----
do
	local room = Room.new(KEY, scene, Random.new(5))
	local h = hero(1, "r1m7")
	local heroes = { [1] = h }
	run(room, heroes, 1.5)
	local lt = bossOf(room, "towerlieutenant")
	expect(lt ~= nil and lt.state ~= "gone", "성벽 거인이 선다")
	local function force(id: string, target)
		local _, i = patOf(lt.def, id)
		lt.rest, lt.state = 0, "idle"
		room:bossSpotsOff(lt)
		room.blasts = nil
		room:bossStart(lt, i, target)
	end
	-- 몸에 붙어 서 있으면(앞쪽 10점) 내려찍기에 맞는다
	lt.x, lt.dir = 400, 1
	h.x, h.y, h.invuln = lt.x + 10, FLOOR, 0
	force("smash", h)
	eq(hurts(run(room, heroes, 1.4), 1), 1, "내려찍기: 몸에 붙어 서 있어도 맞는다")
	-- 등 뒤는 그대로 피할 자리
	lt.state, lt.pat = "idle", 0
	force("smash", nil)
	lt.dir = 1
	h.x, h.invuln = lt.x - 20, 0
	eq(hurts(run(room, heroes, 1.4), 1), 0, "내려찍기: 등 뒤에서는 안 맞는다")
	-- 성벽 돌 던지기는 발판 위의 사람에게만 고른다
	lt.state, lt.pat, lt.used, lt.lastPat = "idle", 0, {}, 0
	lt.tgtUp = 0
	expect(not room:bossCan(lt, (patOf(lt.def, "rubble")), 200), "바닥에 선 사람에게는 던지지 않는다")
	lt.tgtUp = 48
	expect(room:bossCan(lt, (patOf(lt.def, "rubble")), 200), "발판 위의 사람에게는 던진다")
	-- 실제로 고른다: 발판 위에 서 있으면 몇 번 안에 성벽 돌 던지기가 나온다
	lt.x = 420
	h.x, h.y = PLAT_X, PLAT
	local seen = false
	for _ = 1, 12 do
		lt.state, lt.pat, lt.rest = "idle", 0, 0
		run(room, heroes, 6, function()
			h.x, h.y = PLAT_X, PLAT
			if lt.state == "tell" and lt.def.story.patterns[lt.pat].id == "rubble" then
				seen = true
			end
		end)
		if seen then
			break
		end
	end
	expect(seen, "발판 위에 서 있으면 성벽 돌 던지기를 쓴다")
	-- 던진 자리 = 그 발판의 높이(화면에도 그 높이를 보낸다) · 그 자리에 서 있으면 맞는다
	lt.state, lt.pat = "idle", 0
	h.x, h.y, h.invuln = PLAT_X, PLAT, 0
	force("rubble", h)
	local row = room:snapshot()[lt.id]
	eq(row[15], PLAT, "화면에 겨눈 발판의 높이를 보낸다(열다섯째)")
	expect(row[13] == false and row[14] == false, "그 앞의 칸은 false로 채운다(빈칸이 없게)")
	local ok = true
	for _, b in room.blasts do
		ok = ok and b.y == PLAT
	end
	expect(#room.blasts == 2 and ok, ("돌 둘이 발판의 높이에 떨어진다(%d)"):format(#room.blasts))
	local p = patOf(lt.def, "rubble")
	local hp0 = h.hp
	eq(hurts(run(room, heroes, p.tell + 0.2, function()
		h.x, h.y = PLAT_X, PLAT
	end), 1), 1, "발판에 서 있으면 맞는다")
	expect(h.hp < hp0, "체력이 깎였다")
	-- 뛰어내리면(바닥으로) 피한다
	lt.state, lt.pat = "idle", 0
	h.x, h.y, h.invuln = PLAT_X, PLAT, 0
	force("rubble", h)
	h.y = FLOOR
	eq(hurts(run(room, heroes, p.tell + 0.2, function()
		h.y = FLOOR
	end), 1), 0, "발판에서 뛰어내리면 피한다")
end

-- ---- ③ 쇠사슬 간수 ----
do
	local room = Room.new(KEY, scene, Random.new(6))
	local h = hero(1, "r1m8")
	local heroes = { [1] = h }
	run(room, heroes, 1.5)
	local cap = bossOf(room, "scoutcaptain")
	expect(cap ~= nil and cap.state ~= "gone", "쇠사슬 간수가 선다")
	local function force(id: string, target)
		local _, i = patOf(cap.def, id)
		cap.rest, cap.state = 0, "idle"
		room:bossSpotsOff(cap)
		room.blasts = nil
		cap.target = target and target.id or cap.target
		room:bossStart(cap, i, target)
	end
	-- 몸에 붙어도 쇠공 내려치기에 맞는다
	cap.x, cap.dir = 400, 1
	h.x, h.y, h.invuln = cap.x + 10, FLOOR, 0
	force("slash", h)
	eq(hurts(run(room, heroes, 1.4), 1), 1, "쇠공 내려치기: 몸에 붙어 서 있어도 맞는다")
	-- 등롱 불꽃: 따라온다
	local f = patOf(cap.def, "flame")
	cap.state, cap.pat = "idle", 0
	h.x, h.y, h.invuln = 600, FLOOR, 0
	force("flame", h)
	eq(room.blasts[1].x, 600, "불꽃이 겨눈 사람의 자리에")
	-- 따라가는 동안 발판 위로 옮겨 간다
	h.x, h.y = PLAT_X, PLAT
	run(room, heroes, 0.5)
	expect(room.blasts[1] and room.blasts[1].x == PLAT_X and room.blasts[1].y == PLAT, "따라온다 — 발판 위로 옮겨 가면 그 자리 · 그 높이로")
	eq(room:snapshot()[cap.id][15], PLAT, "화면에 그 높이를 보낸다")
	-- 멈춘 뒤에 비키면 피한다
	run(room, heroes, f.tell - f.spots.follow - 0.5 + 0.1)
	local stopX = room.blasts[1].x
	h.x = PLAT_X + 120
	h.y = FLOOR
	run(room, heroes, 0.1)
	eq(room.blasts[1] and room.blasts[1].x, stopX, "터지기 직전에는 더 따라오지 않는다")
	eq(hurts(run(room, heroes, f.spots.follow + 0.2), 1), 0, "멈춘 뒤에 비키면 맞지 않는다")
	-- 비키지 않으면 맞는다
	cap.state, cap.pat = "idle", 0
	h.x, h.y, h.invuln = 600, FLOOR, 0
	force("flame", h)
	eq(hurts(run(room, heroes, f.tell + 0.2), 1), 1, "그대로 있으면 맞는다")
	-- 발판 위에서는 flameHigh도 고를 수 있다 · 바닥에서는 아니다
	cap.tgtUp = 0
	expect(not room:bossCan(cap, (patOf(cap.def, "flameHigh")), 100), "바닥에서는 flameHigh를 고르지 않는다")
	cap.tgtUp = 48
	cap.used = {}
	expect(room:bossCan(cap, (patOf(cap.def, "flameHigh")), 100), "발판 위에서는 flameHigh")
end

-- ---- 날아가는 것의 그림(화면 — BossFx.thrown): 돌 · 불꽃이 예고 내내 그려지고 끝에 표시된 자리로 간다 ----
do
	local BossFx = req("ReplicatedStorage/shared/lune/bossfx")
	for _, look in { "rock", "flame" } do
		for _, k in { 0, 0.3, 0.6, 0.9, 1 } do
			local n, lastX, lastY = 0, 0, 0
			local ctx = {
				style = function() end,
				alpha = function() end,
				rect = function(_, x, y)
					n += 1
					lastX, lastY = x, y
				end,
			}
			BossFx.thrown(ctx, look, 300, 100, 500, 128, k)
			expect(n > 40, ("%s k=%.1f: 그린다(%d점)"):format(look, k, n))
			if k == 1 then
				expect(math.abs(lastX - 500) <= 8 and math.abs(lastY - 128) <= 8, ("%s: 끝에는 표시된 자리(%d, %d)"):format(look, lastX, lastY))
			end
		end
	end
end
