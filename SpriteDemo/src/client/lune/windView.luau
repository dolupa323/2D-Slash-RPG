-- 바람의 모습(2026-12-09 S698 — 사용자 "마을에서 바람타고 다니는 재미있는 요소들도 만들고" · scene.winds · 움직임 = shared/lune/sim/wind.luau):
--  바람 기둥 = 기둥 폭 안에서 위로 흐르는 가는 흰 줄 + 흔들리며 오르는 깃털(조사: Shovel Knight는 바람의 방향을 날아가는 잎으로 보여 준다 — LUNE_PLAN S698)
--  날개 발판 = 그 위에 서 있는 동안 날아갈 길을 점으로(민트 — 앞으로 흐르며 깜빡인다) · 튀는 구름 · 날기 = 바람 자국(흰 점이 퍼지며 사라진다)
--  땅(20) · 포탈(22) 앞, 주민(30) · 캐릭터(50) 뒤 — 놓인 것이 캐릭터를 가리지 않는다. 공방 시험 탭(luneTab.js)이 같은 식으로 그린다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Stage = require(script.Parent.stage)
local Kit = require(script.Parent.ui.kit)
local Ui = require(script.Parent.ui.ui)
local Wind = require(lune.sim.wind)

local WindView = {}
WindView.Z = 24
local WHITE = Color3.fromRGB(246, 243, 234) -- 구름 흰빛(10지역의 색 — looks/sky/make_prompts.py)
local MINT = Ui.COLOR.accent
local STREAK = { alpha = 0.45, speed = 1.8, per = 36, min = 3, max = 14 } -- 줄: 투명도 · 오르는 빠르기(기둥의 배수) · 몇 점마다 한 줄 · 가장 적게 · 많이
local PUFF = { n = 6, life = 0.35, speed = 70 } -- 바람 자국: 점 수 · 사는 시간(초) · 퍼지는 빠르기(점/초)

local now = nil

function WindView.leave()
	if now then
		now.layer:Destroy()
		now = nil
	end
end

-- 장면에 들어섰다(맵 틀이 새로 지어졌다): view = SceneView(world)
function WindView.enter(view, scene)
	WindView.leave()
	if not view or not scene or not scene.winds then
		return
	end
	now = { scene = scene, layer = Stage.group(view.world, "Wind", WindView.Z), lifts = {}, pads = {}, puffs = {}, t = 0 }
	local rng = Random.new(7)
	for _, w in scene.winds do
		if w.k == "lift" then
			local L = { w = w, streaks = {}, feathers = {} }
			local h = w.bottom - w.top
			local n = math.clamp(math.floor(h / STREAK.per), STREAK.min, STREAK.max)
			for k = 1, n do
				local len = rng:NextInteger(7, 13)
				table.insert(L.streaks, { f = Kit.box(now.layer, 0, 0, 1, len, WHITE, STREAK.alpha), x = rng:NextNumber(w.x1 + 3, w.x2 - 4), ph = (k - 1) / n + rng:NextNumber(0, 0.05), len = len })
			end
			for k = 1, 3 do
				table.insert(L.feathers, { f = Kit.box(now.layer, 0, 0, 2, 1, WHITE, 0.1), x = (w.x1 + w.x2) / 2 + rng:NextNumber(-6, 6), ph = k / 3, sw = rng:NextNumber(0, 6.28) })
			end
			table.insert(now.lifts, L)
		elseif w.k == "pad" then
			local P = { w = w, dots = {} }
			for k, p in w.arc or {} do
				if k > 1 then
					local d = Kit.box(now.layer, p[1] - 1, p[2] - 9, 2, 2, MINT, 0.3) -- (발밑의 길 → 몸 가운데 높이)
					d.Visible = false
					table.insert(P.dots, d)
				end
			end
			table.insert(now.pads, P)
		end
	end
end

-- 바람 자국(튀는 구름에서 튕겼다 · 날개 발판에서 날았다): (x, y) = 발밑
function WindView.puff(x: number, y: number)
	if not now then
		return
	end
	for k = 1, PUFF.n do
		local a = math.pi * (k - 0.5) / PUFF.n -- 아래 반원(왼쪽 → 오른쪽)으로 퍼진다
		table.insert(now.puffs, { f = Kit.box(now.layer, x, y, 2, 2, WHITE, 0.1), x = x, y = y, vx = -math.cos(a) * PUFF.speed, vy = -math.sin(a) * PUFF.speed * 0.4, t = 0 })
	end
end

-- 한 장(boot의 그리기 — 1초에 60번): body = 내 몸(날개 발판 위에 섰으면 그 길을 보인다)
function WindView.update(dt: number, body)
	if not now then
		return
	end
	now.t += dt
	local t = now.t
	for _, L in now.lifts do
		local w = L.w
		local h = math.max(1, w.bottom - w.top)
		for _, s in L.streaks do
			local fr = (s.ph + t * Wind.W.rise * STREAK.speed / h) % 1 -- 0 = 바닥 → 1 = 꼭대기
			s.f.Position = UDim2.fromOffset(math.floor(s.x), math.floor(w.bottom - fr * h - s.len))
			s.f.BackgroundTransparency = STREAK.alpha + (1 - STREAK.alpha) * math.max(0, math.abs(fr - 0.5) * 2 - 0.6) / 0.4 -- 양 끝에서 흐려진다
		end
		for _, f in L.feathers do
			local fr = (f.ph + t * Wind.W.rise / h) % 1
			f.f.Position = UDim2.fromOffset(math.floor(f.x + math.sin(t * 3 + f.sw) * 4), math.floor(w.bottom - fr * h - 6))
		end
	end
	local on = nil
	if body then
		local _, w = Wind.padAt(now.scene, body)
		on = w
	end
	for _, P in now.pads do
		local show = P.w == on
		local n = #P.dots
		for k, d in P.dots do
			d.Visible = show
			if show then
				local head = (t * 14) % (n + 4) -- 앞으로 흐르는 밝은 점 넷
				d.BackgroundTransparency = if k <= head and k > head - 4 then 0 else 0.45
			end
		end
	end
	for i = #now.puffs, 1, -1 do
		local p = now.puffs[i]
		p.t += dt
		if p.t >= PUFF.life then
			p.f:Destroy()
			table.remove(now.puffs, i)
		else
			p.x += p.vx * dt
			p.y += p.vy * dt
			p.f.Position = UDim2.fromOffset(math.floor(p.x), math.floor(p.y))
			p.f.BackgroundTransparency = 0.1 + 0.9 * p.t / PUFF.life
		end
	end
end

return WindView
