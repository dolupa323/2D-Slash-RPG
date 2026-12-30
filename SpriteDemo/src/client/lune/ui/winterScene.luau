-- 겨울의 그림 판(2026-11-28 — 사용자 "겨울 이벤트 작업 마저하고 이벤트 ui 너무 구려 지금 이벤트같지가 않아"):
--  밤하늘의 띠 · 별 · 달 · 내리는 눈 · 눈 덮인 땅과 언덕 · 땅 위에 서서 움직이는 펫.
--  빛깔 · 자리는 공방 js/lune/design/winter.js의 WINTER.event.look(폭 440점 · 땅 72점의 띠에서 정한 것 — 판의 크기에 맞춰 늘인다).
--  「눈꽃 달밤」 창의 머리 띠(ui/winterWindow.luau) · 이벤트 창의 배너(ui/eventWindow.luau) · 겨울 카운트다운 창의 머리 띠(ui/countdownWindow.luau)가 같이 쓴다.
--  움직임(눈 · 펫의 장)은 판을 만든 창이 BindToRenderStep 하나에서 scene.step(t)로 넘긴다(창이 닫히면 그 창의 view.destroy가 푼다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local WN = require(lune.data["winter.generated"])
local CHARS = require(lune.data["chars.generated"])
local Ui = require(script.Parent.ui)
local Sprite = require(script.Parent.Parent.sprite)
local Stage = require(script.Parent.Parent.stage)

local WinterScene = {}
local L = WN.event.look
local BASE_W, BASE_G = 440, L.head.ground -- (look의 자리 · 띠는 이 크기의 판에서 정했다)

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 내 직업(boot가 캐릭터를 받을 때 넣는다) — 그림 띠의 "me@run" = 내 캐릭터가 달리는 모습(2026-12-09 S687 「눈길 질주」의 배너 · 창). 아직 모르면 리븐
WinterScene.me = nil :: string?
WinterScene.ME_DEFAULT = "riven"

-- 그림 띠에 세울 것의 이름 → (그림 · 동작): "amb_snowman" = 그 그림의 서기 · "riven@run" = 그 그림의 run 동작 · "me@run" = 내 직업의 run 동작
function WinterScene.parse(id: string): (string, string)
	local who, clip = string.match(id, "^(.-)@(.+)$")
	if not who then
		return id, "idle"
	end
	if who == "me" then
		who = WinterScene.me or WinterScene.ME_DEFAULT
	elseif who == "pal" then -- (달빛 동행의 「함께 달리는 친구」 — 내 직업이 아닌 리븐 · 무니: 2026-12-18 S800)
		who = if (WinterScene.me or WinterScene.ME_DEFAULT) == "riven" then "mooni" else "riven"
	end
	return who, clip
end

-- 펫 · 탈것의 서기 첫 장(동작을 적었으면 그 동작의 첫 장)의 보이는 폭 · 높이(점) — 없는 그림이면 0, 0
function WinterScene.sizeOf(id: string): (number, number)
	local who, clip = WinterScene.parse(id)
	if not Sprite.has(who) then
		return 0, 0
	end
	local c = CHARS.chars[who]
	local f1 = c and c.clips and c.clips[clip] and c.clips[clip].frames[1]
	return (f1 and f1[4]) or 0, (f1 and f1[5]) or 0
end

-- 한 점 = 창 dot점이 되는 틀(화면의 정수 화소로 반올림 — 염색 미리보기와 같은 셈) → 틀 · 한 점의 창 점
--  fit = 이 크기를 넘지 않게 내림(2026-12-31 S924 — 칸에 꼭 맞춘 크기를 반올림하면 커져서 「꼬마 호랑이」의 귀가 장터 카드 위에서 잘렸다)
function WinterScene.world(parent: Instance, x: number, y: number, ww: number, hh: number, dot: number, fit: boolean?): (Frame, number)
	local dotPx = math.max(1, math.floor(dot * Stage.uiScale + (if fit then 0.01 else 0.5)))
	if fit and dot * Stage.uiScale < 1 then
		dotPx = dot * Stage.uiScale -- (폰에서 긴 탈것(눈썰매 98점)은 한 점 = 한 화소로도 넘친다 — 그때만 조금 줄인다)
	end
	local ratio = dotPx / Stage.uiScale
	local f = Instance.new("Frame")
	f.Name = "World"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(ww / ratio, hh / ratio)
	f.Parent = parent
	local s = Instance.new("UIScale")
	s.Scale = ratio
	s.Parent = f
	return f, ratio
end

-- 달: 가운데 (mx, my) · 반지름 r — 왼쪽 위가 밝은 원과 옅은 무늬(look.moon의 r에 맞춘 무늬를 r에 맞춰 줄인다)
local function moon(parent: Instance, mx: number, my: number, r: number, look: any?)
	local M = look or L.moon -- (look = 해의 빛깔 — 병아리 지원의 봄 판: { light, mid, spots, r? })
	M = { light = M.light or L.moon.light, mid = M.mid or L.moon.mid, spots = M.spots or {}, r = M.r or L.moon.r }
	for dy = -r, r do
		local half = math.floor(math.sqrt(r * r - dy * dy) + 0.5)
		if half > 0 then
			Ui.box(parent, mx - half, my + dy, half * 2, 1, hex(M.mid))
			local lit = math.max(0, half - math.ceil(r / 3) - math.max(0, dy))
			if lit > 0 then
				Ui.box(parent, mx - half, my + dy, lit + math.floor(half / 2), 1, hex(M.light))
			end
		end
	end
	local k = r / M.r
	for _, c in M.spots do
		local sz = math.max(1, math.floor(c[3] * k + 0.5))
		Ui.box(parent, mx + math.floor(c[1] * k + 0.5), my + math.floor(c[2] * k + 0.5), sz, sz, hex(M.mid)).BackgroundTransparency = 0.15
	end
end

-- 판을 만든다: parent 안의 (x, y)에 w x h.
--  opt = { ground = 눈 덮인 땅의 윗줄(판 안의 y · 없으면 h - 14) · sky = 하늘의 띠(없으면 look.sky) · aurora = 오로라의 띠들(없으면 없다) · moon = { x, y, r } | false(없으면 오른쪽 위 끝) ·
--          flakes = 내리는 눈의 수(없으면 look의 수를 폭에 맞춰) · dot = 펫 한 점의 창 점(없으면 look.head.dot) · name = 틀의 이름 }
--  돌려주는 것: scene = { frame · ground · ratio · stand(id, cx) · row(ids, x, gap) · rowWidth(ids, gap) · step(t) }
function WinterScene.new(parent: Instance, x: number, y: number, w: number, h: number, opt)
	opt = opt or {}
	local g = opt.ground or (h - 14)
	local frame = Ui.group(parent, x, y, w, h, opt.name or "Scene")
	frame.ClipsDescendants = true
	local scene = { frame = frame, w = w, h = h, ground = g }
	local flakes, sprites = {}, {}
	-- 하늘(위가 짙다 — 띠의 자리를 땅의 높이에 맞춰 늘인다)
	local sky = opt.sky or L.sky
	for i, b in sky do
		local y0 = math.floor(b[2] * g / BASE_G + 0.5)
		local y1 = if i == #sky then g else math.floor((b[2] + b[3]) * g / BASE_G + 0.5)
		if y1 > y0 then
			Ui.box(frame, 0, y0, w, y1 - y0, hex(b[1]))
		end
	end
	-- 오로라(2026-12-01 밤 2 — 「오로라 새해」의 하늘): 띠마다 물결치는 윗줄에서 아래로 드리운 커튼 —
	--  [y 윗줄 · amp 흔들림 · period 물결의 폭 · top 밝은 윗단의 두께 · drop 드리운 길이 · 색 · fade 윗단의 옅음 · fadeDrop 드리운 것의 옅음 · from 시작하는 x] · step점마다 한 줄
	for _, a in opt.aurora or {} do
		local step = 4
		local x0 = math.floor((a.from or 0) * w / BASE_W / step) * step -- (from · to = 띠가 걸린 x — 제목 · 이름 뒤와 달 앞에는 걸지 않는다)
		local x1 = math.min(w, math.floor((a.to or BASE_W) * w / BASE_W))
		for x = x0, x1 - 1, step do
			local k = math.clamp(math.min(x - x0, x1 - x) / 48, 0.15, 1) -- (양 끝 48점은 가늘고 옅게 — 뚝 끊겨 보이지 않게)
			local ay = math.floor((a.y + a.amp * math.sin((x / a.period) * math.pi * 2)) * g / BASE_G + 0.5)
			local cw = math.min(step, x1 - x)
			local drop = math.floor(a.drop * k * (0.75 + 0.25 * math.sin(x / a.period * math.pi * 5 + 1)) + 0.5) -- (커튼의 길이가 조금씩 다르다)
			if drop > 0 then
				local low = Ui.box(frame, x, ay + a.top, cw, drop, hex(a.color))
				low.BackgroundTransparency = 1 - (1 - a.fadeDrop) * k
				low.Name = "Aurora"
			end
			local top = Ui.box(frame, x, ay, cw, a.top, hex(a.color))
			top.BackgroundTransparency = 1 - (1 - a.fade) * k
			top.Name = "Aurora"
		end
	end
	-- 별(stars = false면 없다 — 봄의 낮 하늘: 병아리 지원 2026-12-05)
	if opt.stars ~= false then
		for _, s in L.stars do
			local sx, sy = math.floor(s[1] * w / BASE_W), math.floor(s[2] * g / BASE_G)
			if sy < g - 6 then
				Ui.box(frame, sx, sy, 1, 1, hex(L.starColor))
			end
		end
	end
	-- 달(sun = { light, mid, spots } 이면 그 빛깔의 해 — 같은 자리 · 같은 크기)
	if opt.moon ~= false then
		local mo = opt.moon or { w - (BASE_W - L.moon.x), L.moon.y, L.moon.r }
		moon(frame, mo[1], mo[2], mo[3], opt.sun)
	end
	-- 내리는 눈(자리 · 빠르기는 차례로 정한다 — 장마다 같다)
	local flakeRoot = Ui.group(frame, 0, 0, w, g, "Flakes")
	do
		local F = L.flakes
		local n = opt.flakes or math.max(6, math.floor(F.n * w / BASE_W + 0.5))
		for i = 1, n do
			local sz = if i % 4 == 0 then 2 else 1
			local b = Ui.box(flakeRoot, 0, 0, sz, sz, hex(opt.flakeColor or F.color)) -- (flakeColor = 날리는 꽃잎의 빛깔 — 봄의 판)
			b.BackgroundTransparency = if sz == 1 then 0.25 else 0.05
			local x0 = (i * 97 + 13) % w
			local y0 = (i * 53 + 7) % g
			local sp = F.speed[1] + (i * 7 % (F.speed[2] - F.speed[1] + 1))
			table.insert(flakes, { b = b, x0 = x0, y0 = y0, sp = sp, ph = i * 0.9 })
			b.Position = UDim2.fromOffset(x0, y0)
		end
	end
	-- 눈 덮인 땅 · 언덕(언덕은 층마다 양쪽 3점씩 좁다 · land = { top, mid, shade } 이면 그 빛깔의 풀밭 — 봄의 판)
	do
		local Sn = opt.land or L.snow
		Ui.box(frame, 0, g, w, h - g, hex(Sn.mid))
		Ui.box(frame, 0, g, w, 1, hex(Sn.top))
		Ui.box(frame, 0, h - 3, w, 3, hex(Sn.shade))
		for _, d in L.drifts do
			local dx, hh, dw = math.floor(d[1] * w / BASE_W), math.min(d[2], math.max(2, math.floor(g / 12))), math.floor(d[3] * w / BASE_W)
			for k = 1, hh do
				local cut = (hh - k + 1) * 3
				Ui.box(frame, dx + cut, g - k, math.max(2, dw - cut * 2), 1, hex(if k == hh then Sn.top else Sn.mid))
			end
		end
	end
	-- 펫이 서는 틀
	local wf, ratio = WinterScene.world(frame, 0, 0, w, h, opt.dot or L.head.dot)
	scene.ratio = ratio

	-- 펫 하나를 세운다: 발의 가운데 = 판의 cx점 · 발 = 땅의 윗줄 → 세운 것(없는 그림이면 nil)
	function scene.stand(id: string, cx: number)
		local who, clip = WinterScene.parse(id)
		if not Sprite.has(who) then
			return nil
		end
		local sp = Sprite.new(wf, who, 3)
		if not (sp.char.clips and sp.char.clips[clip]) then
			clip = "idle" -- (그 동작이 없는 그림 — 서기)
		end
		-- 가운데에 기준점이 있는 소품(당근 · 얼음 결정 · 방울 — 달리기 판에서 떠 있게 그린 것)은 그림의 아래 끝이 땅에 닿게 올린다(S687 — 전에는 반쯤 눈에 묻혔다)
		local f1 = sp.char.clips[clip].frames[1]
		local sink = if f1 and sp.char.oy then math.max(0, (f1[7] or 0) + f1[5] - sp.char.oy) else 0
		local item = { sp = sp, clip = clip, x = cx / ratio, y = (g + 1) / ratio - sink, phase = #sprites * 0.37, scale = 1 / Sprite.sizeOn(sp.char.size or 1) }
		table.insert(sprites, item)
		sp:set(clip, 1, item.x, item.y, 1, item.scale)
		return item
	end
	-- 펫 여럿의 폭(판의 점) — 사이 gap점
	function scene.rowWidth(ids: { string }, gap: number): number
		local total, n = 0, 0
		for _, id in ids do
			local pw = WinterScene.sizeOf(id)
			if pw > 0 then
				total += pw * ratio
				n += 1
			end
		end
		return total + math.max(0, n - 1) * gap
	end
	-- 펫 여럿을 왼쪽 끝 x부터 차례로 세운다 → 오른쪽 끝(판의 점)
	function scene.row(ids: { string }, x0: number, gap: number): number
		local at = x0
		for _, id in ids do
			local pw = WinterScene.sizeOf(id) * ratio
			if pw > 0 then
				scene.stand(id, at + pw / 2)
				at += pw + gap
			end
		end
		return at - gap
	end
	-- 장마다: 내리는 눈(아래로 · 옆으로 살랑) · 펫의 서기 장
	function scene.step(t: number)
		local F = L.flakes
		for _, fl in flakes do
			local fy = (fl.y0 + t * fl.sp) % g
			local fx = fl.x0 + math.sin(t * 0.8 + fl.ph) * F.sway
			fl.b.Position = UDim2.fromOffset(math.floor(fx + 0.5), math.floor(fy))
		end
		for _, it in sprites do
			if it.sp.label.Parent then
				it.sp:set(it.clip, Sprite.frameAt(it.sp.char, it.clip, t + it.phase, false), it.x, it.y, 1, it.scale)
			end
		end
	end
	return scene
end

return WinterScene
