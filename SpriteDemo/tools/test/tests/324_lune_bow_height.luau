-- 아르테의 화살(평타 · 폭풍 속사)이 맞는 높이(2026-12-25 S860 사용자: "아르테 평타기 공격들 y축 판정이 너무 안좋아").
--  전에는 화살의 위아래 6점(폭풍 속사 5점)만 맞았다 → kits/bow.luau BAND: 쏜 사람의 발에서 위로 48 · 아래로 20, 뛰어서 쏘면 발밑의 땅까지.
--  ① 서버의 방: 세 칸 위 ~ 한 칸 아래의 적이 네 차수 모두 맞고 타수는 같은 높이의 적과 같다 · 네 칸 위 · 네 칸 아래는 맞지 않는다
--  ② 뛰어서: 한 번 뛴 높이(57점) 어디에서 쏘아도 땅의 적이 맞는다
--  ③ 단: 세 칸 높이의 단 위의 적까지 화살이 간다 · 위에 적이 없으면 두 칸 단에서 막힌다 · 네 칸 벽은 못 넘는다
--  ④ 피해 · 앞으로 닿는 거리 · 꿰뚫는 수는 그대로
--  ⑤ 진짜 사냥터 전부: 위아래 두 칸 안의 적을 다른 직업의 1차만큼은 맞힌다
--  ⑥ 화면: 같은 땅의 적에게 쏜 화살은 전처럼 발에서 12점 위로 난다 · 높이가 다른 적에게는 그림이 그 적의 몸에 닿는다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Physics = req("ReplicatedStorage/shared/lune/sim/physics")
local SUB, T = 1 / 60, 16
local GROUND = 20 -- 땅의 줄(발 = 320)
local Y = GROUND * T

-- 빈 방: 땅 하나 · steps = { { 왼 칸, 오른 칸, 높이(칸) } … }
local function scene(steps)
	local s = table.clone(SCENES.scenes.hunt)
	local w, h = 60, 26
	local rows = {}
	for ty = 0, h - 1 do
		local row = table.create(w, if ty >= GROUND then "#" else ".")
		for _, p in steps or {} do
			for tx = p[1], p[2] do
				if ty >= GROUND - p[3] then
					row[tx + 1] = "#"
				end
			end
		end
		rows[ty + 1] = table.concat(row)
	end
	s.rows, s.w, s.h = rows, w, h
	return s
end
local function setup(tier: number, steps)
	local room = Room.new("hunt", scene(steps), Random.new(11))
	local h = Hero.new(1, "bow")
	h.level, h.job = 160, 4
	h.skills = { bw_arrow = 20, bw_rapid = 20 }
	for k = 2, tier do
		h.skills["bw_arrow" .. k] = 20
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = 200, Y, 1
	for _, m in room.mobs do
		m.state = "gone"
	end
	return room, h
end
local function put(room, i: number, x: number, y: number)
	local m = room.mobs[i]
	m.state, m.a, m.b, m.x, m.y, m.alt = "idle", 0, 9000, x, y, nil
	m.hp, m.maxHp = 1e15, 1e15
	return m
end
local function cast(room, h, id: string, secs: number)
	local c = room.caster
	local a = c:actor(h)
	a.out = { hits = {}, kills = {} }
	expect(c:begin(h, id, 1, nil), "쓴다 " .. id)
	for _ = 1, math.floor(secs / SUB) do
		room.time += SUB
		c:sub(SUB)
	end
	eq(#c.errors, 0, "묶음의 오류 없음" .. (if c.errors[1] then " — " .. c.errors[1] else ""))
	return a.out.hits
end
local function count(hits, m): (number, number)
	local n, dmg = 0, 0
	for _, e in hits do
		if e.mob == m.id then
			n += 1
			dmg += e.dmg
		end
	end
	return n, dmg
end

-- ①④
local WANT = { 2, 3, 6, 8 } -- (화살 수 + 터지는 촉)
for tier = 1, 4 do
	for _, dy in { -48, -32, -16, 0, 16, 32 } do
		local room, h = setup(tier)
		local m = put(room, 1, 200 + 70, Y + dy)
		local n = count(cast(room, h, "bw_arrow", 1.2), m)
		local body = m.def.body
		if dy < 32 or (body and body[2] >= 14) then
			eq(n, WANT[tier], ("평타 %d차: 높이 %d의 적이 맞는 타수"):format(tier, dy))
		end
	end
	for _, dy in { -68, 64 } do
		local room, h = setup(tier)
		local m = put(room, 1, 200 + 70, Y + dy)
		eq(count(cast(room, h, "bw_arrow", 1.2), m), 0, ("평타 %d차: 높이 %d의 적은 맞지 않는다"):format(tier, dy))
	end
end
for _, dy in { -48, -16, 0, 16 } do
	local room, h = setup(4)
	local m = put(room, 1, 200 + 70, Y + dy)
	expect(count(cast(room, h, "bw_rapid", 1.5), m) >= 6, ("폭풍 속사: 높이 %d의 적이 이어 맞는다"):format(dy))
end
do -- 앞으로 닿는 거리 · 꿰뚫는 수
	local function reach(dy: number): number
		local far = 0
		for d = 200, 290, 2 do
			local room, h = setup(1)
			local m = put(room, 1, 200 + d, Y + dy)
			if count(cast(room, h, "bw_arrow", 1.2), m) > 0 then
				far = d
			end
		end
		return far
	end
	local a, b = reach(0), reach(-32)
	eq(a, b, "앞으로 닿는 거리는 높이와 상관없이 같다")
	print("[아르테] 평타가 앞으로 닿는 거리", a)
	local room, h = setup(1)
	local list = {}
	for i = 1, 5 do
		list[i] = put(room, i, 200 + 30 * i, Y - (i % 3) * 16)
	end
	local hits = cast(room, h, "bw_arrow", 1.2)
	local n = 0
	for _, m in list do
		n += count(hits, m)
	end
	eq(n, 6, "1차: 화살 둘이 셋씩만 꿰뚫는다")
end

-- ② 뛰어서
for up = 0, 57, 3 do
	for _, tier in { 1, 4 } do
		local room, h = setup(tier)
		h.y = Y - up
		local m = put(room, 1, 200 + 70, Y)
		eq(count(cast(room, h, "bw_arrow", 1.2), m), WANT[tier], ("평타 %d차: %d점 뛴 자리에서 쏘아도 땅의 적이 맞는다"):format(tier, up))
	end
end

-- ③ 단: 앞 80점(칸 17)부터 높이 k칸
for k = 1, 4 do
	local room, h = setup(1, { { 17, 40, k } })
	local m = put(room, 1, 200 + 150, Y - k * T)
	local n = count(cast(room, h, "bw_arrow", 1.2), m)
	eq(n, if k <= 3 then 2 else 0, ("%d칸 단 위의 적"):format(k))
end
do -- 위에 적이 없으면 두 칸 단에서 멈춘다(땅 속을 날아가지 않는다)
	local room, h = setup(1, { { 17, 40, 2 } })
	local far = 0
	local c = room.caster
	expect(c:begin(h, "bw_arrow", 1, nil), "쓴다")
	for _ = 1, 72 do
		room.time += SUB
		c:sub(SUB)
		for _, p in c.shots do
			far = math.max(far, p.x)
		end
	end
	expect(far > 240 and far <= 17 * T + 8, "적이 없는 두 칸 단에서 막힌다 — " .. math.floor(far))
end

-- ⑤ 진짜 사냥터: 땅에 서서 가로 200점 · 위아래 두 칸 안의 적
do
	local all, new, old, axion = 0, 0, 0, 0
	for id, s in SCENES.scenes do
		if not s.rows then
			continue
		end
		local ok, room = pcall(Room.new, id, s, Random.new(3))
		if not ok or not room or not room.mobs then
			continue
		end
		for _, m in room.mobs do
			if m.def.boss then
				continue
			end
			local _, lift, hh = Room.bodyOf(m)
			local foot = m.y - lift
			for tx = math.max(1, math.floor((m.x - 200) / T)), math.min(s.w - 2, math.floor((m.x + 200) / T)) do
				if math.abs(tx * T + 8 - m.x) < 16 then
					continue
				end
				for ty = math.floor((m.y - 32) / T), math.floor((m.y + 32) / T) do
					local under, at = Physics.cell(s, tx, ty), Physics.cell(s, tx, ty - 1)
					if (under == "#" or under == "=") and at ~= "#" then
						local y = ty * T
						all += 1
						new += if foot >= y - 50 and foot - hh <= y + 20 then 1 else 0
						old += if foot >= y - 20 and foot - hh <= y - 6 then 1 else 0
						axion += if foot >= y - 44 and foot - hh <= y + 4 then 1 else 0
					end
				end
			end
		end
	end
	print(("[아르테] 두 칸 안의 적: 전 %.1f%% · 지금 %.1f%% · 액시온의 1차 %.1f%%"):format(old / all * 100, new / all * 100, axion / all * 100))
	expect(new >= axion and new / all > 0.98, "다른 직업의 1차보다 낮지 않다")
end

-- ⑥ 화면(진짜 화면 + 서버 코드 — SCREEN_GAME)
do
	local W = 384
	local g = SCREEN_GAME({ seed = 324, who = "bow", order = { "bow" }, admin = true, levels = { bow = 200 } })
	local rig, state = g.rig, g.state
	local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
	local function closeAll()
		for _, w in g.Windows.all() do
			if g.Windows.isOpen(w.id) then
				g.Windows.close(w.id)
			end
		end
	end
	rig.run(2)
	closeAll()
	g.World.jump(rig.player, "in_dojo")
	rig.run(5)
	closeAll()
	rig.run(1)
	local h = g.session().hero
	local slot = g.Input.BIND["slot:1"].Name
	local dummy
	for _, m in state.mobs.mobs do
		if (m.dead or -1) < 0 then
			dummy = dummy or m
		end
	end
	local groundY = h.y
	local HX = dummy.x - 110
	-- 화살의 그림이 나는 줄: 촉이 지나는 자리(문장에서 40점 앞)에 찍힌 점의 가운데 줄 — 발에서 위로 몇 점
	local function fly(mobUp: number): (number, number)
		dummy.info.y = groundY - mobUp
		h.x = HX
		Net.FireClient("Warp", rig.player, HX, h.y)
		rig.run(0.5)
		state.slots[1] = "bw_arrow"
		rig.key(slot, true)
		local best, seen, near = nil, 0, 999
		for i = 1, 60 do
			rig.frame(1 / 60)
			if i == 3 then
				rig.key(slot, false)
			end
			dummy.info.y = groundY - mobUp
			for _, p in state.cast.shots do
				if p.mid then
					best = best or p
					if p == best then
						seen += 1
						local top, bottom = dummy.info.y - dummy.def.body[2], dummy.info.y
						if math.abs(p.x - dummy.x) < 24 then
							near = math.min(near, math.max(0, top - p.mid, p.mid - bottom))
						end
					end
				end
			end
		end
		expect(best ~= nil and seen > 3, "화살이 화면에 떴다")
		rig.run(1.2)
		return groundY - best.mid, near
	end
	local flat, near0 = fly(0)
	expect(math.abs(flat - 12) <= 6, "같은 땅의 적: 화살은 전처럼 발에서 12점 언저리로 난다 — " .. flat)
	eq(near0, 0, "같은 땅의 적: 화살이 몸을 지난다")
	for _, up in { 48, 32, -16 } do
		local _, near = fly(up)
		expect(near <= 2, ("높이 %d의 적: 화살의 그림이 그 적의 몸에 닿는다 — 떨어진 점 %d"):format(up, near))
	end
	g.close()
end
