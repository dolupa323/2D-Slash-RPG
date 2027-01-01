-- 무기 스킨 뽑기 상자 · 염색 뽑기 상자의 겹(2026-12-30 S914 — 공방 design/skinbox.js · 그림판 assetpack/lune/bm/wskin/build.py).
--  sprite.luau가 부른다: 영웅의 그림(label)의 아이로 얹어 자리 · 크기 · 보이기 · 좌우를 따른다.
--   무기 스킨 = 장마다 달라지는 점만 담은 판(DYE.skins의 sheet) — 늘 보이는 겹(Skin) + 서기 · 달리기에서 움직이는 겹(SkinA: q.anim)
--   뿔 염색 = 뿔(살라맨더는 머리카락)의 흰 점 판(DYE.horns.page) — 뿌리에서 몇째 점인가마다 한 겹(Horn1 …)에 색을 입힌다. 뿔의 모양은 한 점도 바뀌지 않는다
--  (2027-01-01 S935 사용자 「뿔 염색들 시트마다 빈부분 생기잖아 빨간색 염색약썼는데 뿔흰부분보여버리고」: 겹을 제 칸만 한 네모로 얹으면 소수 배율(최대화 창 4.68배 · 폰)에서
--   로블록스가 몸 그림과 겹의 네모를 따로 화소에 맞춰 1화소씩 어긋나고, 그 틈으로 원래 흰 뿔 · 민트 날이 보였다(스튜디오에서 재현). → 뿔은 겹을 몸 그림과 똑같은 네모로 그리고 그 칸만 보이게 자른다(over · inside).
--   무기 스킨은 그 밑에 가리개(DYE.cover — 염색 판과 같은 자리 · 몸 그림과 똑같은 네모)를 깔아 원래 날을 그 스킨의 색으로 먼저 덮는다)
--  자리 = DYE.skinCells · DYE.horns.cells(열쇠 = 그 장의 염색 판 칸 "ux,uy" · 염색 판에 없는 몸은 "p판,x,y")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local data = ReplicatedStorage.shared.lune.data
local DYE = require(data["dye.generated"])
local ASSETS = require(data["assets.generated"])
local ImgRetry = require(script.Parent.imgRetry)
local Warm = require(script.Parent.warm)

local SkinLayer = {}
local SKIN, HORN = {}, {}
for _, q in DYE.skins do
	if q.sheet then
		SKIN[q.id] = q
	end
end
for _, q in DYE.horns.list do
	HORN[q.id] = q
end
SkinLayer.SKIN, SkinLayer.HORN = SKIN, HORN
local HZ = 15 -- 염색의 색을 1초에 몇 번 고치나(제가 정한 것 — 눈에 매끄럽고 사람이 많아도 가볍다)
SkinLayer.HZ = HZ

local sin, floor, max, min = math.sin, math.floor, math.max, math.min

-- 색(0xRRGGBB) → 0 ~ 1의 세 수
local function rgb(n: number): (number, number, number)
	return bit32.rshift(n, 16) / 255, bit32.band(bit32.rshift(n, 8), 255) / 255, bit32.band(n, 255) / 255
end
local function mix(a: number, b: number, t: number): (number, number, number)
	local r1, g1, b1 = rgb(a)
	local r2, g2, b2 = rgb(b)
	return r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t
end
local function along(c: { number }, t: number): (number, number, number) -- 뿌리 → 끝
	t = max(0, min(0.9999, t)) * (#c - 1)
	local i = floor(t)
	return mix(c[i + 1], c[min(#c, i + 2)], t - i)
end
local function around(c: { number }, p: number): (number, number, number) -- 돌고 도는 색(사이 색은 한 단)
	p %= #c
	local i = floor(p)
	local f = p - i
	return mix(c[i + 1], c[(i + 1) % #c + 1], if f < 0.34 then 0 elseif f < 0.67 then 0.5 else 1)
end
local function hash(x: number, y: number): number
	local v = sin(x * 127.1 + y * 311.7) * 43758.5453
	return v - floor(v)
end

-- 뿌리에서 i째(0부터) 점의 색 — L = 그 뿔의 끝(가장 먼 점의 차례) · tm = 초. 공방 dev/s911/dyeanim.py colour와 같은 셈
function SkinLayer.hornColor(q: any, sala: boolean, i: number, L: number, tm: number): (number, number, number)
	local c = if sala and q.sala then q.sala else q.c
	local k = q.k
	L = max(1, L)
	local t = i / L
	if k == "solid" then
		return rgb(c[1])
	elseif k == "grad" then
		return along(c, t)
	elseif k == "stripe" then
		return rgb(c[i % 2 + 1])
	elseif k == "bands" then
		return rgb(c[i % #c + 1])
	elseif k == "flow" then
		return around(c, i * q.w - tm * q.v)
	elseif k == "fire" then
		return along(c, 0.12 + 0.62 * t + 0.26 * sin(i * 1.1 - tm * 9) + 0.10 * sin(tm * 5.3 + i * 2.7))
	elseif k == "lava" then
		local w = (i - tm * 2.2) % 6
		return rgb(if w < 1 then c[4] elseif w < 2 then c[3] elseif w < 3 or w >= 5.4 then c[2] else c[1])
	elseif k == "star" then
		local r = hash(i * 3, L)
		if r < 0.36 and sin(tm * 2.6 + r * 40) > -0.2 then
			return rgb(c[3])
		end
		return rgb(if t < 0.55 then c[1] else c[2])
	elseif k == "run" or k == "glint" then
		local p = if k == "run" then (tm * 9) % (L + 9) else (tm * 11) % (L + 24)
		if math.abs(i - p) < 0.7 then
			return rgb(c[3])
		end
		return along({ c[1], c[2] }, t)
	elseif k == "breathe" then
		local r, g, b = along(c, t * 0.7)
		local m1, m2, m3 = rgb(c[3])
		local w = (0.5 + 0.5 * sin(tm * 2.4 - i * 0.25)) * 0.75
		return r + (m1 - r) * w, g + (m2 - g) * w, b + (m3 - b) * w
	end
	return 1, 1, 1
end
local STILL = { solid = true, grad = true, stripe = true, bands = true } -- 색이 움직이지 않는 것(한 번만 입힌다)

-- 무기 스킨의 움직이는 겹: 지금 몇째 겹(0 = 얹지 않는다) · 얼마나 진하게
function SkinLayer.phase(a: any, tm: number): (number, number)
	if not a then
		return 0, 0
	elseif a.t == "seq" then
		return a.list[floor(tm / a.every) % #a.list + 1], 1
	elseif a.t == "sin" then
		return 1, 0.5 + 0.5 * sin(tm * a.w)
	elseif a.t == "beat" then
		local b = (tm % a.period) / a.period
		local p = if b < 0.16 then 1 - b / 0.16 else max(0, 1 - math.abs(b - 0.26) / 0.1) * 0.7
		return if p > 0 then 1 else 0, p
	elseif a.t == "sweep" then
		local u = tm % a.period
		return if u < a.step then 1 elseif u < a.step * 2 then 2 else 0, 1
	end
	return 0, 0
end

-- 그 장의 칸(장의 표마다 한 번만 찾는다). 없으면 false
local skinOf: { [any]: any }, hornOf: { [any]: any } = {}, {}
local function keyOf(f: any): string
	return if f[8] then f[8] .. "," .. f[9] else "p" .. f[1] .. "," .. f[2] .. "," .. f[3]
end
function SkinLayer.skinCell(f: any): any
	local c = skinOf[f]
	if c == nil then
		c = DYE.skinCells[keyOf(f)] or false
		skinOf[f] = c
	end
	return c
end
function SkinLayer.hornCell(f: any): any
	local c = hornOf[f]
	if c == nil then
		c = DYE.horns.cells[keyOf(f)] or false
		hornOf[f] = c
	end
	return c
end

local function child(sp: any, name: string, image: string, z: number, parent: any?): ImageLabel
	local o = Instance.new("ImageLabel")
	o.Name = name
	o.BackgroundTransparency = 1
	o.BorderSizePixel = 0
	o.ResampleMode = Enum.ResamplerMode.Pixelated
	o.ScaleType = Enum.ScaleType.Stretch
	o.ZIndex = z
	o.Visible = false
	o.Image = ImgRetry.of(ASSETS[image] or "")
	o.Parent = parent or sp.label
	return o
end
-- 몸 그림과 똑같은 네모로 그릴 겹을 담는 틀(칸 밖을 자른다)
local function frame(sp: any, name: string, z: number): Frame
	local o = Instance.new("Frame")
	o.Name = name
	o.BackgroundTransparency = 1
	o.BorderSizePixel = 0
	o.ClipsDescendants = true
	o.ZIndex = z
	o.Visible = false
	o.Parent = sp.label
	return o
end
-- 그 겹(o)이 살아 있는 동안 그 판을 쥐어 둔다(동작이 바뀔 때 늦게 뜨지 않게 — warm.luau)
local function warm(o: ImageLabel, image: string)
	local id = ASSETS[image]
	if id then
		pcall(Warm.bind, o, { id })
	end
end

-- 입힌다 · 벗긴다(이름표 또는 nil) → 겹이 하나라도 있는가. 바뀐 것이 없으면 그대로
function SkinLayer.wear(sp: any, skinId: any, hornId: any)
	local skin, horn = SKIN[skinId], HORN[hornId]
	if sp.sheetQ ~= skin then
		sp.sheetQ = skin
		for _, k in { "skinB", "skinX", "skinA" } do
			if sp[k] then
				sp[k]:Destroy()
				sp[k] = nil
			end
		end
		if skin then
			sp.skinB = child(sp, "Skin", skin.sheet, 2)
			sp.ovBase = nil -- (새 겹에도 지금의 비침을 입힌다 — 2026-12-30 S921: 「다른 사람의 캐릭터」를 흐리게 해 두면 갈아 낀 무기만 또렷했다)
			warm(sp.skinB, skin.sheet)
			sp.skinX = child(sp, "SkinX", DYE.cover, 1) -- 가리개(스킨의 둘째 색 — 가장자리의 그늘처럼 보인다)
			sp.skinX.Size = UDim2.fromScale(1, 1)
			warm(sp.skinX, DYE.cover)
			if skin.anim and skin.deltas > 0 then
				sp.skinA = child(sp, "SkinA", skin.sheet, 3)
			end
		end
	end
	if sp.hornQ ~= horn then
		sp.hornQ = horn
		for _, o in sp.hornL or {} do
			o:Destroy()
		end
		if sp.hornC then
			sp.hornC:Destroy()
			sp.hornC = nil
		end
		sp.hornL = if horn then {} else nil
		if horn then
			sp.hornC = frame(sp, "HornC", 4)
			sp.hornL[1] = child(sp, "Horn1", DYE.horns.page, 1, sp.hornC)
			warm(sp.hornL[1], DYE.horns.page)
		end
	end
	sp.over = (skin ~= nil or horn ~= nil) or nil
end

-- 칸 하나를 영웅의 장 위에: x · y = 판의 자리 · w · h · ox · oy = 장의 왼쪽 위에서 · right = 오른쪽을 본다 · k = 한 점의 크기 · rows = 보이는 줄 수(모래시계 — 없으면 모두)
local function put(o: ImageLabel, f: any, right: boolean, k: number, x: number, y: number, w: number, h: number, ox: number, oy: number, rows: number?)
	if rows then
		h = min(h, rows - oy)
		if h <= 0 then
			o.Visible = false
			return false
		end
	end
	o.Position = UDim2.fromOffset((if right then ox else f[4] - ox - w) * k, oy * k)
	o.Size = UDim2.fromOffset(w * k, h * k)
	if right then
		o.ImageRectOffset = Vector2.new(x, y)
		o.ImageRectSize = Vector2.new(w, h)
	else
		o.ImageRectOffset = Vector2.new(x + w, y)
		o.ImageRectSize = Vector2.new(-w, h)
	end
	o.Visible = true
	return true
end

-- 몸 그림과 똑같은 네모로: 틀(c)은 칸(x · y · w · h — 판의 자리 · ox · oy = 장에서의 자리)의 둘레 반 점까지만 보이고, 겹(o)은 몸 그림의 네모(f[4] x 보이는 줄) 그대로 — 점의 경계가 몸 그림과 한 화소도 어긋나지 않는다.
--  (판의 칸 사이는 한 점씩 비어 있다 — 반 점 여유에 이웃 칸이 들어오지 않는다)
local function over(c: Frame, f: any, right: boolean, w: number, h: number, ox: number, oy: number, rows: number?): boolean
	local W, H = f[4], rows or f[5]
	h = min(h, H - oy)
	if h <= 0 then
		c.Visible = false
		return false
	end
	local x = if right then ox else W - ox - w
	c.Position = UDim2.fromScale((x - 0.5) / W, (oy - 0.5) / H)
	c.Size = UDim2.fromScale((w + 1) / W, (h + 1) / H)
	c.Visible = true
	return true
end
local function inside(o: ImageLabel, f: any, right: boolean, x: number, y: number, w: number, h: number, ox: number, oy: number, rows: number?)
	local W, H = f[4], rows or f[5]
	h = min(h, H - oy)
	o.Position = UDim2.fromScale(-((if right then ox else W - ox - w) - 0.5) / (w + 1), -(oy - 0.5) / (h + 1))
	o.Size = UDim2.fromScale(W / (w + 1), H / (h + 1))
	if right then
		o.ImageRectOffset = Vector2.new(x - ox, y - oy)
		o.ImageRectSize = Vector2.new(W, H)
	else
		o.ImageRectOffset = Vector2.new(x - ox + W, y - oy)
		o.ImageRectSize = Vector2.new(-W, H)
	end
	o.Visible = true
end

-- 영웅의 장이 바뀌었다(sprite.luau의 set): 겹들을 그 장에 맞춘다
function SkinLayer.cut(sp: any, f: any, right: boolean, k: number, rows: number?)
	sp.ovF, sp.ovR, sp.ovK, sp.ovRows = f, right, k, rows
	sp.skinPh, sp.skinAl, sp.hornT = nil, nil, nil
	if sp.skinB then
		local c = SkinLayer.skinCell(f)
		if c then
			put(sp.skinB, f, right, k, c[1], c[2], c[3], c[4], c[5], c[6], rows)
		else
			sp.skinB.Visible = false
		end
		local x = sp.skinX
		x.Visible = c ~= false and f[8] ~= nil
		if x.Visible then
			local w, h = f[4], rows or f[5]
			x.ImageRectOffset = Vector2.new(if right then f[8] else f[8] + w, f[9])
			x.ImageRectSize = Vector2.new(if right then w else -w, h)
		end
	end
	local L = sp.hornL
	if L then
		local c = SkinLayer.hornCell(f)
		local n = if not c then 0 elseif sp.hornQ.k == "solid" then 1 else c[7]
		for i = #L + 1, n do
			L[i] = child(sp, "Horn" .. i, DYE.horns.page, 1, sp.hornC)
		end
		local seen = c and over(sp.hornC, f, right, c[3], c[4], c[5], c[6], rows)
		if not seen then
			sp.hornC.Visible = false
		end
		for i, o in L do
			if seen and i <= n then
				local at = if sp.hornQ.k == "solid" then 0 else i -- (한 색 = 뿔 모두를 담은 첫 칸 하나)
				inside(o, f, right, c[1] + at * (c[3] + 1), c[2], c[3], c[4], c[5], c[6], rows)
			else
				o.Visible = false
			end
		end
		sp.hornN = n
		sp.hornEnd = if c then c[7] - 1 else 1
	end
end

-- 장면마다: 움직이는 겹 · 흐르는 색 · 부르는 쪽이 바꾼 색 · 투명도(tint · base — 흐리게 보기 · 캐릭터 고르기)
function SkinLayer.tick(sp: any, now: number)
	local l = sp.label
	local base, tint = l.ImageTransparency, l.ImageColor3
	local toned = sp.ovBase ~= base or sp.ovTint ~= tint
	if toned then
		sp.ovBase, sp.ovTint = base, tint
		if sp.skinB then
			sp.skinB.ImageTransparency, sp.skinB.ImageColor3 = base, tint
			local r, g, b = rgb(sp.sheetQ.ramp[2])
			sp.skinX.ImageColor3 = Color3.new(r * tint.R, g * tint.G, b * tint.B)
			sp.skinX.ImageTransparency = if base > 0.01 then 1 else 0 -- (흐리게 보는 동안은 한 겹만 — 두 겹이 겹치면 무기만 또렷해진다: S921)
		end
	end
	local a = sp.skinA
	if a and sp.ovF then
		local ph, al = SkinLayer.phase(sp.sheetQ.anim, now)
		al = floor(al * 12 + 0.5) / 12
		local c = SkinLayer.skinCell(sp.ovF)
		if not c or c[7] < 0 or al <= 0 then
			ph = 0
		end
		if ph ~= sp.skinPh then
			sp.skinPh = ph
			if ph > 0 then
				put(a, sp.ovF, sp.ovR, sp.ovK, c[7], c[8] + (ph - 1) * DYE.skinDh, c[3], c[4], c[5], c[6], sp.ovRows)
			else
				a.Visible = false
			end
		end
		if toned or sp.skinAl ~= al then
			sp.skinAl = al
			a.ImageTransparency, a.ImageColor3 = 1 - (1 - base) * al, tint
		end
	end
	local L = sp.hornL
	if L and sp.hornN then
		local q = sp.hornQ
		local t = if STILL[q.k] then 0 else floor(now * HZ)
		if toned or sp.hornT ~= t then
			sp.hornT = t
			local tm = t / HZ
			local sala = sp.who == "salamander"
			for i = 1, sp.hornN do
				local r, g, b = SkinLayer.hornColor(q, sala, i - 1, sp.hornEnd, tm)
				L[i].ImageColor3 = Color3.new(r * tint.R, g * tint.G, b * tint.B)
				L[i].ImageTransparency = base
			end
		end
	end
end

return SkinLayer
