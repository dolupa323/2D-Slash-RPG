-- 아르테의 스킬 이펙트를 진짜 게임 전체에서 점으로 본다(2026-12-25 S859 사용자: "동작이나 화살모양등 이상한부분없는지 정확하게 파악하고 문제있으면 고쳐볼래? 스킬이펙트도 종합점검해봐")
--  그림판(client/lune/canvas.luau)에 실제로 찍힌 점을 장마다 읽는다.
--  ① 4차 평타: 문장이 사라진 뒤 뒤따르는 화살이 칼로 자른 듯한 세로 줄로 잘려 보이지 않는다(그 줄에 닿은 점이 몇 줄뿐)
--  ② 같은 적의 터짐은 하나: 네 발이 이어 맞는 동안 검은 기운이 밝은 터짐을 다시 덮지 않는다(터짐 한가운데가 한 번 희어지면 터짐이 끝날 때까지 희다)
--  ③ 1차(하얀 화살): 평타 한 번이 끝날 때까지 보라색 점이 하나도 없다(맞은 자리의 파편까지)
--  ④ 바람 타기: 바람이 몸보다 앞(가는 쪽)에 그려지지 않는다
--  ⑤ 화살 비: 하늘의 문이 활짝 열린다(너비 60점 이상) · 새 그림 셋이 자료에 있다
--  ⑥ 높은 발판(굽잇길 · 발의 높이 64)에서: 「검은 달」이 화면 위로 잘리지 않는다 · 빈 땅에 떨어지는 화살이 땅 없는 허공에서 터지지 않는다
local W = 384
local ART = req("ReplicatedStorage/shared/lune/data/fxartIdx.generated")
for _, name in { "bw_drop", "bw_wind", "bw_sky2" } do
	expect(ART[name] ~= nil, "그림이 있다 " .. name)
end
local function game(level: number)
	local g = SCREEN_GAME({ seed = 323, who = "bow", order = { "bow" }, admin = true, levels = { bow = level } })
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
	-- 그 자리에 서서 그 스킬을 한 번 쓴다 — 장(1/60초)마다 look(화면, 몇째 장)
	local function cast(id: string, x: number, frames: number, look)
		h.x = x
		Net.FireClient("Warp", rig.player, x, h.y)
		rig.run(0.5)
		state.slots[1] = id
		rig.key(slot, true)
		for i = 1, frames do
			rig.frame(1 / 60)
			if i == 3 then
				rig.key(slot, false)
			end
			look(state.view, i)
		end
		rig.run(1.5)
	end
	return g, cast, state
end
-- 그림판의 점(게임 세계의 자리) — 빈 점은 0
local function px(view, ctx, x: number, y: number): number
	local sx, sy = x - ctx.ox, y - ctx.oy
	if not ctx.used or sx < 0 or sx >= W or sy < 0 or sy >= 216 then
		return 0
	end
	local v = buffer.readu32(ctx.buf, (sy * W + sx) * 4)
	if bit32.rshift(v, 24) == 0 then
		return 0
	end
	return bit32.band(v, 255) * 65536 + bit32.band(bit32.rshift(v, 8), 255) * 256 + bit32.band(bit32.rshift(v, 16), 255) + 0x1000000
end
local VIOLET = { [0x1b57edc] = true, [0x1dcc8f5] = true, [0x17a4fb8] = true }

-- ①②④⑤ 4차
do
	local g, cast, state = game(200)
	local dummy
	for _, m in state.mobs.mobs do
		if (m.dead or -1) < 0 then
			dummy = dummy or m
		end
	end
	expect(dummy ~= nil, "허수아비가 있다")
	-- 평타
	local HX = 60
	local x0 = HX + 21 -- 문장의 가운데 줄(화살의 그림이 나오는 자리 — kits/bow.luau CORE)
	local worst, sawArrow = 0, false
	local whiteAt, darkAfter = nil, 0
	cast("bw_arrow", HX, 75, function(view, i)
		local f = view.fxFront
		local y = math.floor(state.body.y + 0.5)
		if i > 30 then -- (0.5초 뒤 — 문장이 다 사라졌다: 장이 끝나는 때 0.5초). 그 줄에서 이어진 점의 수
			local run = 0
			for yy = y - 40, y + 4 do
				run = if px(view, f, x0, yy) ~= 0 then run + 1 else 0
				worst = math.max(worst, run)
			end
		end
		for xx = x0 + 20, x0 + 60 do
			sawArrow = sawArrow or px(view, f, xx, y - 12) ~= 0
		end
		-- 터짐의 한가운데(가장 밝은 자리): 처음 희어진 뒤 0.3초 동안
		if not whiteAt then
			for yy = y - 24, y - 6 do
				local c = px(view, f, math.floor(dummy.x + 0.5), yy)
				if c == 0x1ffffff and px(view, f, math.floor(dummy.x + 0.5) - 5, yy) == 0x1ffffff and px(view, f, math.floor(dummy.x + 0.5) + 5, yy) == 0x1ffffff then
					whiteAt = { i, yy }
					break
				end
			end
		elseif i - whiteAt[1] <= 14 and px(view, f, math.floor(dummy.x + 0.5), whiteAt[2]) == 0x1232931 then
			darkAfter += 1
		end
	end)
	expect(sawArrow, "화살이 그려졌다")
	expect(worst <= 6, "문장이 사라진 뒤 화살이 세로 줄로 잘려 보이지 않는다 — 그 줄에 이어진 점 " .. worst)
	print("[아르테] 화살이 나오는 줄에 이어진 점", worst)
	expect(whiteAt ~= nil, "4차의 터짐이 희게 타오른다")
	eq(darkAfter, 0, "이어 맞는 동안 검은 기운이 밝은 터짐을 덮지 않는다")
	-- 바람 타기: 뒤 그림판의 점이 몸을 그린 자리보다 앞에 없다
	local ahead, sawWind = 0, false
	cast("bw_glide", 40, 24, function(view)
		local b = view.fxBack
		local bx = math.floor(state.drawX + 0.5)
		local y = math.floor(state.body.y + 0.5)
		for yy = y - 24, y do
			for xx = bx - 30, bx - 4 do
				sawWind = sawWind or px(view, b, xx, yy) ~= 0
			end
			for xx = bx + 2, bx + 40 do
				if px(view, b, xx, yy) ~= 0 then
					ahead += 1
				end
			end
		end
	end)
	expect(sawWind, "바람이 몸 뒤에 그려졌다")
	eq(ahead, 0, "바람이 몸보다 앞에 나오지 않는다")
	-- 화살 비: 하늘의 문
	local wide = 0
	cast("bw_rain", 180, 60, function(view)
		local f = view.fxFront
		local y = math.floor(state.body.y + 0.5) - 74
		local a, b = nil, nil
		for xx = 120, 240 do
			if px(view, f, xx, y) ~= 0 then
				a = a or xx
				b = xx
			end
		end
		if a then
			wide = math.max(wide, b - a + 1)
		end
	end)
	expect(wide >= 60, "하늘의 문이 활짝 열린다 — " .. wide)
	-- ⑥ 높은 발판
	g.World.jump(g.rig.player, "r1b2")
	g.rig.run(5)
	local h, Net = g.session().hero, g.sreq("ReplicatedStorage/shared/lune/net/net")
	local rows = g.SCENES.scenes.r1b2.rows
	local function solid(x: number, y: number): boolean
		local c = string.sub(rows[math.floor(y / 16) + 1], math.floor(x / 16) + 1, math.floor(x / 16) + 1)
		return c == "#" or c == "="
	end
	h.y = 64
	expect(solid(408, 64) and not solid(408, 63), "굽잇길의 높은 발판")
	local moonRows = 0 -- 다 떠오른 달의 흰 테가 보이는 줄(달의 지름 58)
	cast("bw_deluge", 408, 40, function(view, i)
		if i < 24 then
			return
		end
		local n = 0
		for yy = view.camY, 63 do
			for xx = 408 - 28, 408 + 40 do
				if px(view, view.fxBack, xx, yy) == 0x1ffffff then
					n += 1
					break
				end
			end
		end
		moonRows = math.max(moonRows, n)
	end)
	expect(moonRows >= 46, "높은 발판에서도 달이 거의 다 보인다 — 58줄 가운데 " .. moonRows)
	h.y = 64
	local air, drops = 0, 0
	cast("bw_rain", 408, 70, function(view)
		local f = view.fxFront
		local run = 0
		for xx = 408 - 190, 408 + 190 do
			local on = px(view, f, xx, 62) ~= 0
			run = if on and not solid(math.clamp(xx, 0, 400 * 16), 64) then run + 1 else 0
			air = math.max(air, run)
			drops += if on then 1 else 0
		end
	end)
	expect(drops > 0, "화살이 떨어졌다")
	expect(air <= 16, "땅이 없는 허공에서는 터지지 않는다(발판 끝에서 터지면 그 반 — 14점쯤 — 이 밖으로 나온다) — " .. air)
	g.close()
end
-- ③ 1차
do
	local g, cast = game(10)
	local n, white = 0, 0
	cast("bw_arrow", 60, 90, function(view)
		for _, ctx in { view.fxBack, view.fxFront } do
			if ctx.used then
				for at = ctx.y0 * W * 4, ctx.y1 * W * 4 - 4, 4 do
					local v = buffer.readu32(ctx.buf, at)
					if bit32.rshift(v, 24) > 0 then
						local c = bit32.band(v, 255) * 65536 + bit32.band(bit32.rshift(v, 8), 255) * 256 + bit32.band(bit32.rshift(v, 16), 255) + 0x1000000
						if VIOLET[c] then
							n += 1
						elseif c == 0x1ffffff then
							white += 1
						end
					end
				end
			end
		end
	end)
	expect(white > 0, "1차: 흰 화살이 그려졌다")
	eq(n, 0, "1차: 보라색 점이 하나도 없다")
	g.close()
end
