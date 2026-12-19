-- 「달의 계승자」 — 층이 없는 맵에서 영웅이 화면 위로 나가려 하면 카메라가 위로 따라간다(2026-12-14 S747 — client/lune/sceneView.luau):
--  S743의 움직임 검사에서 높은 발판에서 2단 점프하면 영웅이 화면 위로 나가 0.2 ~ 1.2초 안 보이는 맵이 60곳 넘게 나왔다
--  (층이 있는 맵만 카메라가 위로 따라갔다). 물음 「카메라가 영웅이 화면 위로 나가려 할 때만 위로 따라가게 할까요?」 → 사용자 "따라가는게맞아".
--  진짜 SceneView로 층이 없는 맵 모두에서 서 있기 · 2단 점프 · 내려서기를 해 본다:
--   ① 땅에서 뛰면 화면은 전과 같다(카메라 그대로 · 배경 겹의 자리도 전의 식 그대로 · 채움 숨김)
--   ② 높은 데서 뛰어도 발밑이 화면 위끝에서 40점 아래(머리가 화면 안) · 내려오면 제자리
--   ③ 올라간 동안 배경도 맵과 함께 내려가고(땅과 배경 사이가 벌어지지 않는다) 가장 위 겹의 윗변 위는 채움이 덮는다
--   ④ 장면(퀘스트 연출 — camOverride) 중에는 따라가지 않는다 · 층이 있는 맵은 전의 식(채움 없음)
--   ⑤ 모든 배경 겹 그림의 윗줄 색이 있다(client/lune/skyTop.luau — 없으면 python tools/make_sky_top.py)
local g = SCREEN_GAME({ seed = 288, who = "riven", levels = { riven = 200 } })
local SCENES, state = g.SCENES, g.state
local SceneView = g.creq("Client/lune/sceneView")
local SKY_TOP = g.creq("Client/lune/skyTop")
local Kit = g.creq("Client/lune/ui/kit")
local G = g.sreq("ReplicatedStorage/shared/lune/config/game")
local VIEW, OVER = g.Stage.view, state.over
local TOP, HARD = 48, 40

local function round(v: number): number
	return math.floor(v + 0.5)
end

-- ⑤ 윗줄 색
local miss = {}
for key, s in SCENES.scenes do
	for _, l in s.layers do
		if SKY_TOP[l.img] == nil and not table.find(miss, l.img) then
			table.insert(miss, l.img)
		end
	end
end
table.sort(miss)
expect(#miss == 0, "모든 배경 겹 그림의 윗줄 색이 skyTop에 있다(없는 것: " .. table.concat(miss, ", ", 1, math.min(#miss, 5)) .. " — python tools/make_sky_top.py)")

-- 전의 식(lift 0일 때의 배경 겹 자리)
local function oldOy(scene, l, cy: number): number
	if l.f >= 2 then
		return l.y - cy
	elseif scene.tall or scene.indoor then
		return round(l.y - cy * l.f * 0.5)
	end
	return l.y - cy
end

local keys = {}
for key, s in SCENES.scenes do
	if not s.tall then
		table.insert(keys, key)
	end
end
table.sort(keys)

local bad = {} -- 까닭 → { n, 첫 맵 }
local function fail(why: string, key: string)
	local b = bad[why]
	if not b then
		b = { n = 0, first = key }
		bad[why] = b
	end
	b.n += 1
end

local lifted, skyFallback, groundMoved = 0, 0, 0
for _, key in keys do
	local scene = SCENES.scenes[key]
	local v = SceneView.new(VIEW, key, scene, OVER)
	local base = G.GROUND_Y - Kit.GROUND - (scene.camUp or 0)
	local x = math.min(scene.w * G.TILE / 2, 200)
	local clock = 0
	local maxLift, minFeet = 0, math.huge
	if v.topFill then
		local topY, colored = math.huge, false
		for _, l in scene.layers do
			topY = math.min(topY, l.y)
		end
		for _, l in scene.layers do
			if l.y == topY and SKY_TOP[l.img] then
				colored = true
			end
		end
		if not colored then
			skyFallback += 1
		end
	end
	local function frame(y: number, grounded: boolean)
		clock += 1 / 60
		v:update(x, y, clock, grounded, false)
		local lift = base - v.camY
		maxLift = math.max(maxLift, lift)
		minFeet = math.min(minFeet, y - v.camY)
		if lift < 0 then
			fail("카메라가 제자리보다 아래로 감", key)
		end
		if v.world.Position.Y.Offset ~= -v.camY then
			fail("맵 틀의 자리가 카메라와 다름", key)
		end
		local minTop = math.huge
		for _, layer in v.layers do
			local oy = layer.labels[1].Position.Y.Offset
			minTop = math.min(minTop, oy)
			if oy ~= oldOy(scene, layer.def, base) + lift then
				fail("배경 겹이 맵과 함께 내려가지 않음", key)
			end
		end
		if v.topFill then
			local f = v.topFill
			if lift > 0 and minTop > 0 then
				if not (f.Visible and f.Position.Y.Offset <= 0 and f.Position.Y.Offset + G.VIEW_H >= minTop) then
					fail("가장 위 겹의 윗변 위가 비었다", key)
				end
			elseif f.Visible then
				fail("올라가지 않았는데 채움이 보인다", key)
			end
		end
	end
	local function stand(y: number, sec: number)
		for _ = 1, math.floor(sec * 60) do
			frame(y, true)
		end
	end
	-- 2단 점프(게임의 수 — 첫 번째가 꼭대기 가까이에서 두 번째)
	local function hop(y0: number)
		local y, vy, second = y0, -G.JUMP, false
		for _ = 1, 600 do
			vy = math.min(vy + G.GRAVITY / 60, G.MAX_FALL)
			y += vy / 60
			if not second and vy > -30 then
				second, vy = true, -G.JUMP * G.JUMP2
			end
			if y >= y0 and vy > 0 then
				break
			end
			frame(y, false)
		end
	end

	-- ① 땅에서: 전과 같다
	local ground = base + Kit.GROUND
	stand(ground, 0.5)
	if v.camY ~= base then
		fail("땅에 서 있는데 카메라가 제자리가 아님", key)
	end
	maxLift = 0
	hop(ground)
	if maxLift > 0 then
		groundMoved += 1
		fail("땅에서 뛰었는데 카메라가 움직임", key)
	end
	stand(ground, 0.5)
	-- ② 높은 데서: 발밑 화면 자리 110 · 70 · 40 · 20점에 서서 뛴다
	for _, at in { 110, 70, 40, 20 } do
		local y0 = base + at
		stand(y0, 2)
		local feet = y0 - v.camY
		if at >= TOP and v.camY ~= base then
			fail("발밑이 넉넉한 높이에 섰는데 카메라가 제자리가 아님", key)
		elseif at < TOP and math.abs(feet - TOP) > 1 then
			fail("높은 발판에 섰는데 발밑이 화면 위끝에서 48점이 아님", key)
		end
		minFeet = math.huge
		hop(y0)
		if minFeet < HARD - 1 then
			fail(("뛰는 동안 발밑이 화면 위끝에서 %d점 안으로 들어옴"):format(HARD), key)
		end
		stand(ground, 3)
		if v.camY ~= base or (v.topFill and v.topFill.Visible) then
			fail("땅에 내려와 3초가 지났는데 제자리로 돌아오지 않음", key)
		end
	end
	if maxLift > 0 then
		lifted += 1
	end
	-- ④ 장면 중에는 따라가지 않는다
	v.camOverride = x
	stand(base + 20, 0.5)
	frame(base - 60, false)
	if v.camY ~= base then
		fail("장면(camOverride) 중에 카메라가 위로 따라감", key)
	end
	v.camOverride = nil
	v:destroy()
end
local whys = {}
for why, b in bad do
	table.insert(whys, ("%s — %d번(처음 %s)"):format(why, b.n, b.first))
end
table.sort(whys)
for _, w in whys do
	print("  " .. w)
end
expect(#whys == 0, ("층이 없는 맵 %d곳: 땅에서는 그대로 · 높은 데서 뛰어도 머리가 화면 안 · 배경이 함께 · 위가 비지 않는다 · 장면 중에는 그대로"):format(#keys))
expect(groundMoved == 0, "땅에서 뛸 때는 어느 맵에서도 카메라가 움직이지 않는다(평소 화면은 전과 같다)")
expect(lifted == #keys, ("높은 데서 뛰면 모든 맵에서 위로 따라간다(%d / %d)"):format(lifted, #keys))
print(("  층이 없는 맵 %d곳 · 채움이 하늘 색으로 가는 맵(가장 위 겹의 윗줄이 비었다) %d곳"):format(#keys, skyFallback))

-- ④ 층이 있는 맵: 채움 없음 · 위로 따라가는 셈을 쓰지 않는다
local tallKey
for key, s in SCENES.scenes do
	if s.tall then
		tallKey = key
		break
	end
end
local tv = SceneView.new(VIEW, tallKey, SCENES.scenes[tallKey], OVER)
tv:update(100, 200, 1, true, false)
tv:update(100, 120, 1.1, false, false)
expect(tv.topFill == nil and tv.liftF == nil, "층이 있는 맵(" .. tallKey .. ")은 전의 세로 카메라 그대로(채움 없음)")
tv:destroy()

-- ⑥ 나는 탈것 「달빛 그리폰」(2026-12-20 S810 — 사용자 「날때 카메라 이동 이상하고」): 탄 영웅은 몸의 기준점보다 seatUp(34)점 높이 앉는다
--  · 층이 없는 맵: 가장 높이(fly.top) 날아 떠 있어도 · 오르는 동안에도 발밑(몸)이 화면 위끝에서 CAM_TOP_HARD + 34점 아래(탄 사람의 머리가 화면 안)
--  · 층이 있는 맵: 날고 있으면 땅에서처럼 늘 따라간다 — 오르는 동안 카메라가 한 장도 서 있지 않는다(전에는 위 48점 안에서는 서 있다가 넘으면 14로 몰아 따라감) ·
--    한 장에 6점 넘게 튀지 않는다 · 떠 있으면 1초 안에 발이 화면의 땅 줄(Kit.GROUND)로 · 맨 위까지 올라도 탄 사람의 머리가 화면 안(fly.top 80 − 카메라 0 ≥ 34 + 46)
do
	local RIDE = g.sreq("ReplicatedStorage/shared/lune/data/ride.generated")
	local m = nil
	for _, q in RIDE.mounts do
		if q.id == "mount_top200_griffin" then
			m = q
		end
	end
	local FM, UP = m.fly, -m.seat.dy
	eq(UP, 34, "그리폰에 탄 영웅은 몸보다 34점 높이 앉는다(seat.dy)")
	expect(FM.top - 0 >= UP + 46, ("층이 있는 맵의 맨 위(카메라 0)에서도 탄 사람의 머리가 화면 안 — top %d ≥ %d"):format(FM.top, UP + 46))
	-- 층이 없는 맵 모두: 땅에서 날아올라 맨 위(top)에서 2초 떠 있다가 내려온다
	local badFlat, first = 0, nil
	for _, key in keys do
		local scene = SCENES.scenes[key]
		local v = SceneView.new(VIEW, key, scene, OVER)
		local base = G.GROUND_Y - Kit.GROUND - (scene.camUp or 0)
		local x, clock, y = math.min(scene.w * G.TILE / 2, 200), 0, base + Kit.GROUND
		local worst = math.huge
		local function f(flying: boolean, ground: boolean)
			clock += 1 / 60
			v:update(x, y, clock, ground, false, flying, UP)
			worst = math.min(worst, y - v.camY)
		end
		for _ = 1, 30 do
			f(false, true)
		end
		while y > FM.top do
			y = math.max(FM.top, y - FM.rise / 60)
			f(true, false)
		end
		for _ = 1, 120 do
			f(true, false)
		end
		local hover = y - v.camY
		while y < base + Kit.GROUND do
			y = math.min(base + Kit.GROUND, y + FM.sink / 60)
			f(true, false)
		end
		for _ = 1, 180 do
			f(false, true)
		end
		if worst < HARD + UP - 1 or hover < TOP + UP - 1 or v.camY ~= base then
			badFlat += 1
			first = first or ("%s(가장 위 %.0f · 떠 있을 때 %.0f · 끝 %s)"):format(key, worst, hover, tostring(v.camY == base))
		end
		v:destroy()
	end
	expect(badFlat == 0, ("층이 없는 맵 %d곳: 날아도 탄 사람의 머리가 화면 안 · 떠 있으면 발밑이 위끝에서 %d점 · 내려오면 제자리(어긋난 곳 %d — 처음 %s)"):format(#keys, TOP + UP, badFlat, tostring(first)))
	-- 층이 있는 맵 모두: 바닥 가까이에서 날아올라 맨 위까지 · 1초 떠 있기 · 내려오기
	local tallN, badTall, firstT = 0, 0, nil
	for key, scene in SCENES.scenes do
		if scene.tall then
			tallN += 1
			local v = SceneView.new(VIEW, key, scene, OVER)
			local clock, y = 0, scene.h * G.TILE - 2 * G.TILE
			local still, jump, worst, why = 0, 0, math.huge, nil
			local function f(flying: boolean, ground: boolean)
				clock += 1 / 60
				local before = v.camY
				v:update(200, y, clock, ground, false, flying, UP)
				if clock > 1.5 / 60 then
					jump = math.max(jump, math.abs(v.camY - before)) -- (첫 장은 카메라가 처음 자리를 잡는다)
				end
				worst = math.min(worst, y - v.camY)
				return v.camY ~= before
			end
			for _ = 1, 60 do
				f(false, true)
			end
			local rising, bottom = 0, v.camY -- (bottom = 바닥 가까이에서 선 카메라 — 맵의 아래끝에 막혀 있을 수 있다)
			while y > FM.top do
				y = math.max(FM.top, y - FM.rise / 60)
				rising += 1
				local moved = f(true, false)
				if rising > 20 and y - Kit.GROUND > 20 and y - Kit.GROUND < bottom - 20 and not moved then
					still += 1 -- (오르는 동안 카메라가 서 있던 장 — 맵의 맨 위(카메라 0) · 아래끝에 막힌 동안은 빼고)
				end
			end
			for _ = 1, 60 do
				f(true, false)
			end
			local hoverFeet = y - v.camY
			if still > 0 then
				why = "오르는 동안 카메라가 서 있던 장 " .. still
			elseif jump > 6 then
				why = "한 장에 카메라가 " .. jump .. "점 튐"
			elseif worst < UP + 46 then
				why = ("탄 사람의 머리가 화면 위로 잘림(발 %d)"):format(worst)
			elseif v.camY > 0 and math.abs(hoverFeet - Kit.GROUND) > 1 then
				why = ("떠 있는데 발이 땅 줄(%d)에 오지 않음 — %d"):format(Kit.GROUND, hoverFeet)
			end
			if why then
				badTall += 1
				firstT = firstT or (key .. ": " .. why)
			end
			v:destroy()
		end
	end
	expect(tallN > 0 and badTall == 0, ("층이 있는 맵 %d곳: 날면 늘 부드럽게 따라가고 탄 사람의 머리가 화면 안(어긋난 곳 %d — 처음 %s)"):format(tallN, badTall, tostring(firstT)))
end
