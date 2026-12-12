-- 「달의 계승자」 — 하늘의 맵 끝(2026-12-13 S743 — shared/lune/sim/physics.luau의 P.cell):
--  맵 위(ty < 0)에서는 좌우가 열려 있어, 맨 위 발판의 끝에서 두 번 뛰면 맵 밖(x < 0 · x > 폭)의 y 0에 섰다: 화면에서 사라지고 서버는 그 자리를 받지 않는다.
--  모든 맵을 쓸어 찾았다(걸어서 두 번 뛰어 나갈 수 있던 맵 23곳 — 구름 군도 열하나 · 바닷속 여섯 …).
--  ① 좌우 밖은 하늘에서도 막힌 칸 · 천장이 없는 맵의 위는 그대로 빈 칸
--  ② 모든 맵: 끝 가까운 발판마다 바깥으로 두 번 뛰어도(뛰는 때 여섯 가지) 맵 안에 있다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local T = 16
local keys = {}
for key, sc in SCENES.scenes do
	if not string.find(key, "#", 1, true) then
		table.insert(keys, key)
	end
end
table.sort(keys)
local open, sides, tried, out = 0, 0, 0, {}
for _, key in keys do
	local sc = SCENES.scenes[key]
	for ty = -6, -1 do
		if P.cell(sc, -1, ty) ~= "#" or P.cell(sc, sc.w, ty) ~= "#" then
			sides += 1
		end
	end
	if string.sub(sc.rows[1], 5, 5) ~= "#" and P.cell(sc, 4, -1) == "." then
		open += 1
	end
	local hit = nil
	for ty = 1, math.min(sc.h - 1, 8) do -- (두 번 뛰어 하늘에 닿는 높이의 발판만)
		for tx = 0, sc.w - 1 do
			local k = P.cell(sc, tx, ty)
			if not hit and (tx < 14 or tx > sc.w - 15) and (k == "#" or k == "=") and not P.solidBox(sc, tx * T + 8, ty * T) then
				local dir = if tx < sc.w / 2 then -1 else 1
				for _, again in { 14, 18, 22, 26, 30, 36 } do
					local b = { x = tx * T + 8, y = ty * T, vx = 0, vy = 0, ground = true, air = 0 } :: any
					tried += 1
					for i = 1, 150 do
						P.step(sc, b, { mx = dir, jump = i == 1 or i == again }, 1 / 60)
						if b.x < 3 or b.x > sc.w * T - 3 then
							hit = ("%s 발판 %d,%d → %.0f,%.0f"):format(key, tx * T + 8, ty * T, b.x, b.y)
							break
						end
					end
				end
			end
		end
	end
	if hit then
		table.insert(out, hit)
	end
end
eq(sides, 0, "좌우 밖은 하늘에서도 막혀 있다")
expect(open > 200, "천장이 없는 맵의 위는 그대로 빈 칸 · " .. open)
expect(tried > 2000, "뛰어 본 수 " .. tried)
for i = 1, math.min(5, #out) do
	print("  [맵 밖]", out[i])
end
eq(#out, 0, ("모든 맵(%d곳): 끝에서 바깥으로 두 번 뛰어도 맵 안에 있다"):format(#keys))
