-- 「달의 계승자」 — 펫이 자리를 잡는다(2026-12-13 S743 — client/lune/rideView.luau의 petStep):
--  사용자: "내가 디버깅하라고 엄청많이말했는데 왜아직도 버그가나오냐" → 정해 둔 상황만 보지 않고, 모든 맵의 설 자리에 영웅을 세우고 펫을 둘레 곳곳에 놓아 「이상한 움직임」을 센다.
--  (그 검사에서 나온 것: 54,000자리에서 영웅이 서 있는데 끝없이 뛰는 펫 63번 · 떨어진 물건이 있으면 207번)
--  ① 물건을 쫓아 벽을 뛰어넘는 동안 포기하고 되돌아서지 않는다 → 벽 건너의 것을 줍는다
--  ② 영웅보다 두 칸 위에서 뛰어도 「너무 멀다」며 순간 이동하지 않는다
--  ③ 영웅이 턱 위에 서 있으면 펫은 그 밑에서 쉰다(끝없이 뛰지 않는다) · 영웅이 움직이면 다시 따라온다
--  ④ 못 가는 물건은 두 번 가 보고 만다 · 영웅이 자리를 옮기면 다시 가 본다
--  ⑥ 벽을 밀고 서 있는 영웅 · 맵 끝에서 걷는 영웅: 펫이 벽에 대고 뛰지 않는다
--  ⑤ 모든 맵: 영웅이 서면 6초 안에(물건이 있으면 12초) 펫이 멈추고 · 멀리 남지 않고 · 순간 이동을 되풀이하지 않는다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
MOCK("Client/lune/sprite", {
	new = function(_, id)
		local s = { char = { id = id }, label = { Visible = true } }
		function s.set() end
		function s.destroy() end
		return s
	end,
	frameAt = function()
		return 1
	end,
	sizeOn = function(v)
		return v
	end,
})
local RideView = req("Client/lune/rideView")
local T, STEP = 16, 1 / 60

local function pet(scene, behind: number, x: number, y: number)
	local v = RideView.new(nil :: any, 2, scene) :: any
	v.behind = behind
	v.body = { x = x, y = y, vx = 0, vy = 0, ground = true, air = 0 }
	return v
end
-- sec초 동안 걷는다. 돌려주는 것: 마지막 last초 동안 움직인 길이 · 가장 높이 오른 자리
local function go(v, hero, sec: number, last: number, drops, onPick)
	local b, moved, top = v.body, 0, v.body.y
	local n = math.floor(sec * 60 + 0.5)
	for i = 1, n do
		v.at = (v.at or 100) + STEP
		local x, y = b.x, b.y
		v:petStep(v.at, hero, drops, onPick)
		top = math.min(top, b.y)
		if i > n - last * 60 then
			moved += math.abs(b.x - x) + math.abs(b.y - y)
		end
	end
	return moved, top
end
-- 작은 맵: 줄 = 16점 칸(# 막힌 칸 · = 얇은 발판)
local function map(rows)
	return { w = #rows[1], h = #rows, rows = rows, spawn = { x = 24, y = 16 } }
end
local function at(x: number, y: number)
	return { x = x, y = y, dir = 1, moving = false, air = false }
end

-- ① 두 칸 벽 건너의 물건
do
	local sc = map({
		"........................",
		"........................",
		"........................",
		"........................",
		"..........##............",
		"..........##............",
		"########################",
	})
	local hero = at(200, 96)
	local drops, got = { { x = 136, y = 96, born = 0 } }, 0
	local v = pet(sc, 64, 220, 96)
	go(v, hero, 4, 1, drops, function(id)
		got += 1
		drops[id] = nil
	end)
	eq(got, 1, "벽(두 칸)을 뛰어넘어 건너편의 물건을 줍는다(전에는 꼭대기에서 포기하고 되돌아섰다)")
	expect(math.abs(v.body.x - hero.x) <= 70 and v.body.ground, ("주운 뒤 영웅 곁에 선다(%.0f)"):format(v.body.x))
end

-- ② 영웅보다 두 칸 위에서 물건을 쫓아 뛴다 → 순간 이동하지 않는다
do
	local sc = map({
		"........................",
		"........................",
		"........................",
		"............##..........",
		"............##..........",
		"........######..........",
		"........######..........",
		"########################",
	})
	local hero = at(110, 112)
	local drops = { { x = 200, y = 48, born = 0 } }
	local v = pet(sc, 64, 150, 80)
	local _, top = go(v, hero, 1.1, 0.1, drops, function(id)
		drops[id] = nil
	end)
	expect(top <= 36, ("물건을 쫓아 뛰었다(꼭대기 %.0f — 영웅보다 %.0f점 위)"):format(top, 112 - top))
	eq(v.warps, 0, "두 칸 위에서 뛰어오르는 동안 영웅 곁으로 튀지 않는다")
end

-- ③ 영웅이 높은 턱(두 칸) 위 · 그 턱 앞의 머리 위에 얇은 발판(맵 r2bl의 생김새)
do
	local sc = map({
		".................#######",
		".................#######",
		".................#######",
		".................#######",
		".........====....#######",
		".............###########",
		".............###########",
		"########################",
	})
	local hero = at(249, 80)
	local v = pet(sc, 90, 72, 112)
	local moved = go(v, hero, 10, 3)
	expect(moved < 5, ("영웅이 턱 위에 서 있으면 펫은 쉰다(마지막 3초에 %.0f점)"):format(moved))
	hero.x, hero.y = 60, 112
	moved = go(v, hero, 6, 1)
	expect(math.abs(v.body.x - hero.x) <= 96 and moved < 5, ("영웅이 옮기면 다시 따라온다(%.0f)"):format(v.body.x))
end

-- ④ 못 가는 물건(여섯 칸 벽 건너): 두 번 가 보고 만다 · 영웅이 옮기면 다시
do
	local sc = map({
		"..........##............",
		"..........##............",
		"..........##............",
		"..........##............",
		"..........##............",
		"..........##............",
		"########################",
	})
	local hero = at(230, 96)
	local drops = { { x = 140, y = 96, born = 0 } }
	local v = pet(sc, 64, 260, 96)
	local moved = go(v, hero, 14, 4, drops, function() end)
	expect(moved < 5, ("못 가는 물건 앞에서 되풀이하지 않는다(마지막 4초에 %.0f점)"):format(moved))
	expect(v.warps <= 2, "순간 이동은 많아야 두 번 · " .. v.warps)
	eq(v.goal, nil, "그 물건은 이제 고르지 않는다")
	hero.x = 200
	go(v, hero, 0.2, 0.1, drops, function() end)
	eq(v.goal, 1, "영웅이 자리를 옮기면 다시 가 본다")
end

-- ⑥ 영웅이 벽을 밀고 있는 동안(빠르기는 있고 자리는 그대로) · 맵의 끝 가까이에서 걷는 동안: 펫이 맵 끝 · 벽에 대고 되풀이해 뛰지 않는다
--  (던전 「수정 틈」을 도는 검사에서 나왔다: 왼쪽 끝 가까운 바위를 오른쪽으로 밀고 있으면 둘째 · 셋째 펫이 왼쪽 끝에서 끝없이 뛰었다)
do
	local sc = map({
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		".....###................",
		"########################",
	})
	local flat = map({ "........................", "........................", "........................", "........................", "........................", "........................", "########################" })
	for _, behind in { 64, 90, 116 } do
		local v = pet(sc, behind, 10, 96)
		v.pet = { char = { id = "x" }, set = function() end, destroy = function() end }
		v.petClip = function()
			return "idle", 1
		end
		local airs, now = 0, 100
		for i = 1, 60 * 12 do
			now += STEP
			v:update(now, STEP, 75, 96, 1, true, false, false, nil, nil)
			if i > 60 * 5 and not v.body.ground then
				airs += 1
			end
		end
		eq(airs, 0, ("벽을 밀고 서 있으면 %d점 뒤의 펫도 선다"):format(behind))
		eq(v.warps, 0, "순간 이동도 하지 않는다")
		-- 맵 끝에서 걷기: 왼쪽 끝에서 두 걸음 앞까지 오간다 — 갈 곳은 맵 안
		v = pet(flat, behind, 20, 96)
		v.pet = { char = { id = "x" }, set = function() end, destroy = function() end }
		v.petClip = function()
			return "idle", 1
		end
		local x, dir = 10, 1
		airs = 0
		for _ = 1, 60 * 8 do
			now += STEP
			x += dir * 1.5
			if x > 70 or x < 8 then
				dir = -dir
			end
			v:update(now, STEP, x, 96, dir, true, false, false, nil, nil)
			airs += if v.body.ground then 0 else 1
		end
		eq(airs, 0, ("맵 끝에서 오갈 때 %d점 뒤의 펫이 벽에 대고 뛰지 않는다"):format(behind))
	end
end

-- ⑤ 모든 맵의 설 자리(네 칸마다 한 곳)
do
	local rng = Random.new(743)
	local keys = {}
	for key, sc in SCENES.scenes do
		if not string.find(key, "#", 1, true) and not sc.race and not sc.jail and not sc.sea then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local total, bad = 0, {}
	for _, key in keys do
		local scene = SCENES.scenes[key]
		local spots = {}
		for ty = 1, scene.h - 1 do
			for tx = 0, scene.w - 1 do
				local k = P.cell(scene, tx, ty)
				if (k == "#" or k == "=") and not P.solidBox(scene, tx * T + 8, ty * T) then
					table.insert(spots, { tx * T + 8, ty * T })
				end
			end
		end
		for i = rng:NextInteger(1, 4), #spots, 4 do
			local hero = at(spots[i][1], spots[i][2])
			local near, close = {}, {}
			for _, s in spots do
				if math.abs(s[1] - hero.x) <= 250 and math.abs(s[2] - hero.y) <= 72 then
					table.insert(near, s)
					if math.abs(s[1] - hero.x) <= 96 then
						table.insert(close, s)
					end
				end
			end
			local s = near[rng:NextInteger(1, #near)]
			local q = close[rng:NextInteger(1, #close)]
			local drops = if rng:NextInteger(1, 2) == 1 then { { x = q[1], y = q[2], born = 0 } } else nil
			local v = pet(scene, ({ 64, 90, 116 })[rng:NextInteger(1, 3)], s[1], s[2])
			local moved = go(v, hero, if drops then 15 else 9, 3, drops, drops and function(id)
				drops[id] = nil
			end)
			total += 1
			local b = v.body
			if moved > 20 or math.abs(b.x - hero.x) > 140 or math.abs(b.y - hero.y) > 80 or v.warps > 3 then
				table.insert(bad, ("%s 영웅 %d,%d 펫 %d,%d → %.0f,%.0f 움직임 %.0f 순간 이동 %d"):format(key, hero.x, hero.y, s[1], s[2], b.x, b.y, moved, v.warps))
			end
		end
	end
	expect(total > 4000, "살핀 자리 " .. total)
	for i = 1, math.min(5, #bad) do
		print("  [펫]", bad[i])
	end
	eq(#bad, 0, ("모든 맵: 영웅이 서면 펫도 멈춘다(%d자리)"):format(total))
end
