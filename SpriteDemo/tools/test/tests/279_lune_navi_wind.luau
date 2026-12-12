-- 「달의 계승자」 — 바람 맵(10지역 구름 군도)의 길찾기 화살표(shared/lune/ui/naviMesh.luau · navi.luau · sim/wind.luau — 2026-12-13 S740):
--  사용자: "지금 바람지역  바람기구에서 길찾기 아예고장나버리는데 방향 반대로나오고 걍 개지랄을 해버리잖아"
--  화면(boot.luau)과 같은 규칙으로 화살표를 다시 셈하고, 그것만 보는 사람이 실제 조작(걷기 · 뛰기 · 2단 점프 · 하단 점프 · 바람 기둥 · 튀는 구름 · 날개 발판)으로 간다. 0.15초 늦게 반응한다.
--   「위」 = 제자리로 뛴다(옆을 누르지 않는다) — 고치기 전: 맵 열둘의 길 7,395개 중 3,622개를 못 갔다(「위」인데 안 닿음 2,248 · 좌우로 오감 836 · 45초가 지나도 못 닿음 499 · 「아래」인데 못 내려감 39)
--  ① 바람 맵 모두: 발판마다(튀는 구름 위에서도) 모든 문 · 주민 · 몬스터까지 ② 엉뚱한 키를 섞는 사람 · 돌아다니는 몬스터 여럿 ③ 기둥 · 구름 · 나는 동안의 화살표
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local G = req("ReplicatedStorage/shared/lune/config/game")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local Wind = req("ReplicatedStorage/shared/lune/sim/wind")
local Mesh = req("ReplicatedStorage/shared/lune/ui/naviMesh")
local Navi = req("ReplicatedStorage/shared/lune/ui/navi")
local T = G.TILE
local HALF = G.BOX_W / 2
local DT = 1 / 60
local DELAY = 9 -- 사람이 화살표를 보고 손이 움직이기까지(장)

-- 화면(boot.luau)의 규칙 그대로: 언제 다시 셈하고 무엇을 띄우는가
local function eyes(key, target, mobs)
	local st = { dir = nil, at = -9, mark = nil }
	return function(body, now)
		if Navi.footing then
			local fx, fy, mark = Navi.footing(key, body)
			if mark == "fly" then
				st.dir, st.mark = "none", mark
			elseif mark == nil and st.dir ~= nil then
				st.mark = nil
			elseif st.dir == nil or (fx and (now - st.at >= 0.1 or mark ~= st.mark)) then
				st.at, st.mark = now, mark
				local a = Navi.arrowTo(target, key, fx or body.x, fy or body.y, {}, mobs, mark)
				st.dir = if a then a.dir else "none"
			end
		elseif st.dir == nil or (body.ground and now - st.at >= 0.1) then
			st.at = now
			local a = Navi.arrowTo(target, key, body.x, body.y, {}, mobs)
			st.dir = if a then a.dir else "none"
		end
		return st.dir
	end
end

local SLOPPY = nil
local function play(key, sx, sy, target, mobs, gx, gy, trace)
	local scene = SCENES.scenes[key]
	local body = { x = sx, y = sy, vx = 0, vy = 0, ground = true, air = 0 }
	local look = eyes(key, target, mobs)
	local goal = Mesh.below(key, gx, gy)
	local hist = {}
	local tries, last, onSurf, flips, lastH, still, wait, wantDouble = 0, nil, nil, 0, nil, 0, 0, false
	for f = 1, 60 * 45 do
		local now = f * DT
		hist[f] = look(body, now)
		local dir = hist[math.max(1, f - DELAY)]
		if trace and dir ~= last then
			print(("   %.2f초 (%d, %d)%s%s %s"):format(now, body.x, body.y, if body.ground then "" else " 공중", if body.lift then " 기둥" else "", tostring(dir)))
		end
		last = dir
		if not body.ground then
			wait = 0 -- 내려서면 화살표를 다시 본 뒤에 움직인다
		else
			local s = Mesh.standing(key, body.x, body.y)
			if s ~= onSurf then
				onSurf, flips, lastH, tries = s, 0, nil, 0
			end
			if mobs and #mobs > 1 then
				for _, m in mobs do
					if math.abs(m.x - body.x) <= Navi.MOB_NEAR.x and math.abs(m.y - body.y) <= Navi.MOB_NEAR.y then
						return nil, now
					end
				end
			elseif s == goal and math.abs(gx - body.x) <= (if target.kind == "hunt" then Navi.MOB_NEAR.x else Navi.NEAR_X) then
				return nil, now
			end
		end
		local input = { mx = 0, jump = false, down = false }
		if dir == "left" or dir == "right" then
			local h = if dir == "left" then -1 else 1
			if body.ground and lastH and h ~= lastH then
				flips += 1
				if flips > 2 then
					return ("한 발판에서 좌우로 오간다(%d, %d)"):format(body.x, body.y), now
				end
			end
			lastH = if body.ground then h else lastH
			input.mx = h
			if still >= 6 and body.ground then
				input.jump, still = true, 0
			end
		elseif dir == "up" or dir == "enter" then
			if body.ground then
				wait += 1
				if dir == "enter" then
					if Wind.launch(scene, body) then
						wait = 0
					elseif wait > 30 then
						return ("「들어가기」인데 들어갈 것이 없다(%d, %d)"):format(body.x, body.y), now
					end
				elseif wait >= 15 then
					input.jump, wait = true, 0
					tries += 1
					wantDouble = tries % 2 == 0
					if tries > 4 then
						return ("「위」인데 네 번 뛰어도 닿지 않는다(%d, %d)"):format(body.x, body.y), now
					end
				end
			elseif wantDouble and not body.lift and (body.vy or 0) >= 0 then
				input.jump, wantDouble = true, false
			end
		elseif dir == "down" then
			if body.ground then
				wait += 1
				if wait >= 15 then
					input.jump, input.down, wait = true, true, 0
					tries += 1
					if tries > 4 then
						return ("「아래」인데 내려가지 못한다(%d, %d)"):format(body.x, body.y), now
					end
				end
			end
		end
		if SLOPPY then
			if f >= (SLOPPY.till or 0) and SLOPPY.rnd:NextNumber() < 0.008 then
				SLOPPY.till = f + SLOPPY.rnd:NextInteger(6, 40)
				SLOPPY.mx = SLOPPY.rnd:NextInteger(-1, 1)
				SLOPPY.jump = SLOPPY.rnd:NextNumber() < 0.6
			end
			if f < (SLOPPY.till or 0) then
				input.mx, input.jump, input.down = SLOPPY.mx, SLOPPY.jump, false
				SLOPPY.jump = false
				tries, flips = 0, 0
			elseif input.jump and lastH and SLOPPY.rnd:NextNumber() < 0.3 then
				input.mx = lastH -- 걷던 쪽을 누른 채 뛴다
				SLOPPY.till, SLOPPY.mx, SLOPPY.jump = f + 10, lastH, false
				tries = 0
			end
			flips = math.min(flips, 1)
		end
		for _, m in mobs or {} do
			if m.v then
				m.x += m.v * DT
				if m.x < m.x0 or m.x > m.x1 then
					m.v = -m.v
					m.x = math.clamp(m.x, m.x0, m.x1)
				end
			end
		end
		local px, g0 = body.x, body.ground
		if P.step(scene, body, input, DT) == "respawn" then
			return "맵 아래로 떨어졌다", now
		end
		still = if input.mx ~= 0 and g0 and body.ground and body.x == px then still + 1 else 0
	end
	return ("시간이 다 됐다 — 45초 뒤에도 (%d, %d)"):format(body.x, body.y), 45
end


-- ① 바람 맵 모두
do
	local keys = {}
	for key, sc in SCENES.scenes do
		if sc.winds and sc.rows then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	expect(#keys >= 12, "바람이 있는 맵 " .. #keys)
	local n, bad, took = 0, 0, 0
	for _, key in keys do
		local sc = SCENES.scenes[key]
		Mesh.work(key)
		local goals = {}
		for _, p in sc.portals or {} do
			table.insert(goals, { "문 " .. p.to, p.x, p.y, { scene = key, kind = "spot", x = p.x, y = p.y } })
		end
		for _, p in sc.npcs or {} do
			table.insert(goals, { "주민 " .. p.id, p.x, p.y, { scene = key, kind = "npc", npc = p.id } })
		end
		for i, m in sc.mobs or {} do
			table.insert(goals, { ("몬스터 %s %d"):format(m.kind, i), m.x, m.y, { scene = key, kind = "hunt", mob = m.kind }, { { id = i, kind = m.kind, x = m.x, y = m.y } } })
		end
		for _, s in Mesh.of(key).surfaces do
			for sx = s.x0 + HALF + 1, s.x1 - HALF - 1, (if key == "r10t" then 96 else 320) do
				if not P.solidBox(sc, sx, s.y) then
					for _, g in goals do
						n += 1
						local no, t = play(key, sx, s.y, g[4], g[5], g[2], g[3])
						if no then
							bad += 1
							if bad <= 12 then
								expect(false, ("화살표만 보고 가면 닿는다 %s (%d, %d)%s → %s: %s"):format(key, sx, s.y, if s.cloud then " 구름 위" else "", g[1], no))
							end
						else
							took += t
						end
					end
				end
			end
		end
	end
	eq(bad, 0, "바람 맵에서 화살표만 보고 못 가는 길")
	expect(n >= 900, "가 본 길 " .. n)
	print(("[바람 길찾기] 맵 %d곳 · 길 %d · 못 간 길 %d · 평균 %.1f초"):format(#keys, n, bad, took / math.max(1, n - bad)))
end

-- ③ 장치 위의 화살표
do
	local key = "r10a1"
	local sc = SCENES.scenes[key]
	local li, l = nil, nil
	for i, w in sc.winds do
		if w.k == "lift" and w.bottom == 416 then
			li, l = i, w
		end
	end
	local up = { scene = key, kind = "spot", x = 669, y = 80 }
	local here = { scene = key, kind = "spot", x = 480, y = 416 }
	local body = { x = (l.x1 + l.x2) / 2, y = (l.top + l.bottom) / 2, ground = false, vy = -150, lift = li }
	local fx, fy, on = Navi.footing(key, body)
	eq(on, "lift", "바람 기둥에 실려 있다")
	eq(Navi.arrowTo(up, key, fx, fy, {}, nil, on).dir, "up", "위로 가는 길: 실려 가는 내내 「위」")
	eq(Navi.arrowTo(here, key, fx, fy, {}, nil, on).dir, "right", "바닥의 오른쪽으로 가는 길인데 잘못 탔다: 내릴 쪽을 가리킨다")
	local ci, c = nil, nil
	for i, w in sc.winds do
		if w.k == "cloud" then
			ci, c = i, w
		end
	end
	body = { x = c.x1 + 40, y = c.y - 60, ground = false, vy = -50, cloud = ci, cloudX = c.x1 + 40, bounced = 3 }
	fx, fy, on = Navi.footing(key, body)
	expect(on == "cloud3" and fy == c.y and fx == c.x1 + 40, "튀는 구름에서 떠 있는 동안: 튕긴 자리에서 셈한다")
	local a = Navi.arrowTo(up, key, fx, fy, {}, nil, on)
	expect(a.mapped and (a.dir == "left" or a.dir == "right"), "구름에서 나갈 쪽을 가리킨다 " .. tostring(a.dir))
	body = { x = 700, y = 300, ground = false, vy = -50, fly = { vx = -203, t = 0.5 } }
	fx, fy, on = Navi.footing("r10t", body)
	expect(fx == nil and on == "fly", "날개 발판으로 나는 동안: 화살표를 감춘다")
	fx, fy, on = Navi.footing(key, { x = 300, y = 400, ground = false, vy = 10 })
	expect(fx == nil and on == nil, "여느 뜀: 땅에 있을 때의 방향을 그대로 둔다")
	-- 날개 발판 위에서는 ↑(들어가기와 같은 빠른 위쪽)
	local pad = nil
	for _, w in SCENES.scenes.r10t.winds do
		if w.k == "pad" and w.y == 560 then
			pad = w
		end
	end
	Mesh.work("r10t")
	local e = Mesh.route("r10t", (pad.x1 + pad.x2) / 2, pad.y, 390, 160)
	expect(e ~= nil and e ~= "same" and e.kind == "pad", "바람개비 마을 1층 끝의 날개 발판 → 맨 위 섬: 날아간다")
	eq(Navi.arrowTo({ scene = "r10t", kind = "spot", x = 390, y = 160 }, "r10t", (pad.x1 + pad.x2) / 2, pad.y, {}, nil, "ground").dir, "enter", "날개 발판 위: ↑를 누르라고 가리킨다")
end

-- ② 엉뚱한 키를 섞는 사람
local n, bad, took = 0, 0, 0
for _, key in { "r10t", "r10a1", "r10a3", "r10c2", "r10d1" } do
	local sc = SCENES.scenes[key]
	Mesh.work(key)
	local rnd = Random.new(740)
	for k = 1, 60 do
		SLOPPY = { rnd = rnd }
		local s = Mesh.of(key).surfaces[rnd:NextInteger(1, #Mesh.of(key).surfaces)]
		local sx = rnd:NextNumber(s.x0 + HALF + 1, s.x1 - HALF - 1)
		local target, mobs, gx, gy
		if k % 2 == 0 and sc.mobs and #sc.mobs > 0 then
			mobs = {}
			for i, m in sc.mobs do
				if rnd:NextNumber() < 0.5 then
					table.insert(mobs, { id = i, kind = m.kind, x = m.x, y = m.y, x0 = m.range[1], x1 = m.range[2], v = rnd:NextNumber(10, 30) })
				end
			end
			if #mobs < 2 then
				continue
			end
			target, gx, gy = { scene = key, kind = "hunt", mob = sc.mobs[1].kind }, mobs[1].x, mobs[1].y
		else
			local p = sc.portals[rnd:NextInteger(1, #sc.portals)]
			target, gx, gy = { scene = key, kind = "spot", x = p.x, y = p.y }, p.x, p.y
		end
		n += 1
		local no, t = play(key, sx, s.y, target, mobs, gx, gy)
		if no then
			bad += 1
			print(("[헤맴] %s (%d, %d) → (%d, %d)%s: %s"):format(key, sx, s.y, gx, gy, if mobs then " 몬스터 " .. #mobs else "", no))
		else
			took += t
		end
	end
end
print(("[엉뚱한 키를 섞은 사람] 길 %d · 못 간 길 %d · 평균 %.1f초"):format(n, bad, took / math.max(1, n - bad)))
expect(bad == 0, "못 간 길 " .. bad)
