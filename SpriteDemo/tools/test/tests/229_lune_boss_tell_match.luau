-- 보스 공격의 경고 장판 = 실제 판정(2026-12-02 사용자 "지금보스 공격들 실제판정이랑 보이는경고장판이랑 일치안할텐데")
--  ① 모든 스토리 보스의 「치는 자리」(zone · 끓는 숨의 띠 band): 방의 벽에서 벽까지 · 발 높이마다 사람을 세워 서버의 진짜 판정(Room:bossStrike)을 돌리고,
--     화면이 그리는 장판(BossFx.tell — 기록하는 가짜 붓)과 맞댄다: 「몸(발에서 위로 17 · 가로 ±5)이 장판에 닿는다」 = 「맞는다」
--     (그 전: 장판을 보스가 움직이는 범위 ± 20까지만 칠해서 벽 곁 40 ~ 60점은 장판 밖으로 보이는데 맞았다 — 홍수 · 큰 단지 · 숨 · 돌풍 · 용암 바닥)
--  ② 사람마다 · 가장 먼 사람 · 방 곳곳의 자리(spots.aim each · far · rand): 용암 거인 밖의 보스도 자리가 생기고(서버) 화면에 그 자리를 보낸다
--     (그 전: 종지기 자명종 · 묵은 세머리 뒤 머리의 불덩이 · 하늘의 숨 · 잠든 첫 용 수정 비 · 물기둥은 몸짓만 — 장판도 판정도 없었다)
--  ③ 높은 것(발이 lift 넘게 떠야 맞는 화살 · 검기 · 끓는 숨): 서 있는 몸이 장판에 닿지 않고 · lift까지 뛴 몸은 닿는다
--  ④ 내달리기: 장판이 몸의 반 너비만큼 앞뒤로 더(서버는 달리는 몸 ± 반 너비에 닿은 사람을 친다)
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local BossFx = req("ReplicatedStorage/shared/lune/bossfx")
local BossPat = req("ReplicatedStorage/shared/lune/sim/bosspat")
local HW, HH = 5, BossFx.HERO_H

-- 기록하는 가짜 붓: rect만 모은다(그 밖의 것은 아무것도 하지 않는다)
local function recorder()
	local rects = {}
	local c = setmetatable({ rects = rects }, { __index = function()
		return function() end
	end })
	function c:rect(x, y, w, h)
		table.insert(rects, { x, y, w, h })
	end
	return c
end
-- 몸(가운데 x · 발 높이 f — 바닥 fy에서 위로)이 장판 가운데 하나에 닿는가(화면의 점은 정수 — 1점 너그럽게)
local function touches(rects, fy: number, x: number, f: number, slack: number): boolean
	local bx0, bx1, by0, by1 = x - HW, x + HW, fy - f - HH, fy - f
	for _, r in rects do
		if bx1 >= r[1] - slack and bx0 <= r[1] + r[3] + slack and by1 >= r[2] - slack and by0 <= r[2] + r[4] + slack then
			return true
		end
	end
	return false
end

-- 방의 벽(화면 bossView와 같은 셈: 보스가 선 바닥 바로 위 줄의 막힌 칸 사이)
local function walls(sc, b)
	local row = sc.rows[math.floor((b.y - 1) / 16) + 1]
	local mid = math.floor(b.x / 16)
	local a, c = mid, mid
	while a > 0 and string.sub(row, a, a) ~= "#" do
		a -= 1
	end
	while c < sc.w - 1 and string.sub(row, c + 2, c + 2) ~= "#" do
		c += 1
	end
	return a * 16, (c + 1) * 16
end

local where = {} -- [보스] = { 장면, 자리 }
for key, sc in SCENES.scenes do
	for _, b in sc.bosses or {} do
		local def = COMBAT.mobs[b.kind]
		if def and def.story and not where[b.kind] then
			where[b.kind] = { key = key, sc = sc, b = b }
		end
	end
end

local function openRoom(kind: string)
	local w = where[kind]
	local room = Room.new(w.key .. "#wn1", w.sc, Random.new(7))
	local h = Hero.new(1, "axion")
	Hero.setLevel(h, 200)
	h.x, h.y = w.b.x - 120, w.b.y
	local heroes = { [h.id] = h }
	for _ = 1, 10 do
		room:step(heroes, 1 / 20)
	end
	local m
	for _, mm in room.bosses do
		if mm.kind == kind then
			m = mm
		end
	end
	return room, heroes, h, m
end

-- ---- ① 치는 자리 · 끓는 숨의 띠: 서버의 진짜 판정 = 화면의 장판 ----
local checked, bad = 0, {}
for kind, w in where do
	local def = COMBAT.mobs[kind]
	local wl, wr = walls(w.sc, w.b)
	for _, p in def.story.patterns do
		if (p.zone or p.band) and not p.leap and not p.summon and not p.grab and not p.hook then
			local room, heroes, h, m = openRoom(kind)
			if m.lava then
				m.lava.heroes = heroes
			end
			local fy = m.y
			for _, dir in { 1, -1 } do
				m.x, m.dir, m.alt = (w.b.range[1] + w.b.range[2]) / 2, dir, 0
				local ctx = recorder()
				BossFx.tell(ctx, m.x, fy, dir, p, 1, w.b.range[1], w.b.range[2], nil, nil, def.story.mark, wl, wr, def.body[1] / 2)
				local miss = 0
				for x = wl + HW, wr - HW, 6 do
					for _, f in { 0, 8, 16, 30, 46, 60, 80, 120 } do
						h.x, h.y, h.hp, h.alive, h.invuln = x, fy - f, h.maxHp, true, 0
						local ev = {}
						room:bossStrike(m, p, heroes, ev)
						local hit = h.hp < h.maxHp
						local seen = touches(ctx.rects, fy, x, f, 1)
						local seenTight = touches(ctx.rects, fy, x, f, -1)
						checked += 1
						-- 맞았는데 장판에 닿지 않았다 · 장판에 확실히 닿았는데 맞지 않았다
						if (hit and not seen) or (not hit and seenTight) then
							miss += 1
							if miss <= 2 then
								table.insert(bad, ("%s %s(dir %d): x %d · 발 %d — 맞음 %s · 장판 %s"):format(kind, p.id, dir, x, f, tostring(hit), tostring(seen)))
							end
						end
					end
				end
			end
		end
	end
end
expect(checked > 5000, ("서버의 판정과 장판을 맞댄 자리 %d"):format(checked))
expect(#bad == 0, "치는 자리 · 띠: 맞는 곳 = 장판이 닿는 곳 — " .. table.concat(bad, " / "))

-- ---- ② 사람마다 · 가장 먼 사람 · 방 곳곳의 자리 ----
local nOwn = 0
for kind, w in where do
	local def = COMBAT.mobs[kind]
	for i, p in def.story.patterns do
		if p.spots and (p.spots.aim == "each" or p.spots.aim == "far" or p.spots.aim == "rand") then
			local room, heroes, h, m = openRoom(kind)
			if m.lava then
				m.lava.heroes = heroes
			end
			room.blasts, room.gimQ = {}, {}
			room.heroes = heroes
			room:bossBegin(m, i, 1, h)
			local want = if p.spots.aim == "rand" then p.spots.n else 1
			eq(#room.blasts, want, ("%s 「%s」(%s): 서버가 고른 자리"):format(kind, p.name or p.id, p.spots.aim))
			local sent = nil
			for _, e in room.gimQ do
				if e.k == "spots" and e.mob == m.id and e.pat == i then
					sent = e
				end
			end
			expect(sent ~= nil and #sent.list == #room.blasts, ("%s 「%s」: 화면에 그 자리를 보낸다"):format(kind, p.name or p.id))
			if p.spots.aim == "each" and room.blasts[1] then
				expect(math.abs(room.blasts[1].x - math.clamp(h.x, 32 + p.spots.r, w.sc.w * 16 - 32 - p.spots.r)) < 0.01, kind .. ": 사람의 발밑")
			end
			nOwn += 1
		end
	end
end
expect(nOwn >= 13, ("서버가 고르는 자리의 패턴 %d(용암 거인 8 · 종지기 1 · 묵은 세머리 2 · 잠든 첫 용 2)"):format(nOwn))
-- (잠든 첫 용의 수정 비: 고른 자리가 터지면 그대로 박혀 남는다)
do
	local room, heroes, h, m = openRoom("firstdragon")
	for i, p in COMBAT.mobs.firstdragon.story.patterns do
		if p.id == "rain" then
			room.blasts = {}
			room.heroes = heroes
			room:bossBegin(m, i, 1, h)
			for _, b in room.blasts do
				b.t = 0.01
			end
			h.x = 9999 -- (맞지 않게 비켜 둔다)
			room:step(heroes, 1 / 20)
			eq(#(room.stays or {}), p.spots.n, "수정 비: 떨어진 일곱 자리에 수정이 박힌다")
		end
	end
end

-- ---- ③ 높은 것: 서 있으면 장판에 닿지 않고 · lift까지 뛰면 닿는다 ----
local nHigh = 0
for kind, def in COMBAT.mobs do
	if def.story then
		for _, p in def.story.patterns do
			local lift = (p.wave and p.wave.dir == "front" and not p.zone and p.wave.lift) or (p.band and p.band.lo)
			if lift and lift > 0 then
				local ctx = recorder()
				BossFx.tell(ctx, 400, 300, 1, p, 1, 0, 800, nil, nil, nil, 0, 800, 10)
				local ahead = if p.wave then 400 + p.wave.at + 40 else math.clamp(400 + (p.band.from + p.band.to) / 2, 10, 790)
				expect(not touches(ctx.rects, 300, ahead, 0, 0), ("%s %s: 서 있는 몸은 장판에 닿지 않는다(맞지 않는다)"):format(kind, p.id))
				expect(touches(ctx.rects, 300, ahead, lift, 0), ("%s %s: 발이 %d 뜬 몸은 장판에 닿는다(맞는다)"):format(kind, p.id, lift))
				nHigh += 1
			end
		end
	end
end
expect(nHigh >= 4, ("높은 것 %d(높은 화살 · 높은 검기 · 높은 숨 · 끓는 숨)"):format(nHigh))

-- ---- ④ 내달리기: 끝에서 몸의 반 너비만큼 더 ----
for kind, def in COMBAT.mobs do
	if def.story then
		for _, p in def.story.patterns do
			if p.dash then
				local hw = def.body[1] / 2
				local ctx = recorder()
				BossFx.tell(ctx, 300, 300, 1, p, 1, 100, 600, nil, nil, nil, 32, 736, hw)
				local r = ctx.rects[#ctx.rects]
				expect(r ~= nil and r[1] <= 300 - hw + 1 and r[1] + r[3] >= 600 + hw - 1, ("%s %s: 내달리기의 장판 = 처음 몸의 뒤 끝 ~ 끝에 닿은 몸의 앞 끝(반 너비 %d)"):format(kind, p.id, hw))
			end
		end
	end
end
