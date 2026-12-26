-- 모래시계 의자(2026-12-26 S861 사용자 "모래시계의자 / 앉으면 플레이어가 모래가되서 / 모래시계안에 들어가는걸로만들어"):
--  앉으면 영웅이 발부터 모래로 부서져 위 유리로 빨려 든다 → 유리 안의 모래 = 그 사람의 색(몸 · 산 로브 색 · 무기 색의 알갱이), 모래 더미에 그 영웅의 얼굴이 떠 있고 눈을 깜박인다 →
--  위 유리에서 아래 유리로 천천히 흘러내린다 → 다 떨어지면 거꾸로 흘러 올라간다(되풀이) → 일어나면 알갱이가 몸으로 모인다. 아무도 앉지 않은 모래시계는 전처럼 흰 모래.
--  얼굴 = 그 영웅의 서기 그림 첫 장에서 얼굴 자리만(CH.sand.face — 새로 그린 점이 없다). 유리 = 빈 유리 한 장(chars의 empty 동작) · 유리 안의 줄마다의 폭 = 의자 자료의 sand.
--  차례 · 초 · 모래의 양은 제가 정한 것(CH.sand). chairView.luau가 부른다
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local data = ReplicatedStorage.shared.lune.data
local CH = require(data["chair.generated"])
local CHARS = require(data["chars.generated"])
local ASSETS = require(data["assets.generated"])
local DYE = require(data["dye.generated"])
local ImgRetry = require(script.Parent.imgRetry)

local S = CH.sand
local floor, ceil, min, max, clamp = math.floor, math.ceil, math.min, math.max, math.clamp
local WHITE = Color3.new(1, 1, 1)

local Sand = {}
Sand.__index = Sand

local function rgb(n: number): Color3
	return Color3.fromRGB(bit32.rshift(n, 16), bit32.band(bit32.rshift(n, 8), 255), bit32.band(n, 255))
end
local ROBE = {}
for _, q in DYE.robe do
	ROBE[q.id] = rgb(q.rgb)
end

-- 앉은 뒤 t초: 영웅이 모래가 된 몫(0 = 그대로 · 1 = 다 부서졌다)
function Sand.meltAt(t: number): number
	return clamp((t - S.start) / S.melt, 0, 1)
end

-- 그 영웅의 모래 색: 몸(산 로브 색이면 그 색) · 그늘 · 무기 색 둘 · 흰색
function Sand.tone(class: string, look: any): any
	local hero = DYE.heroes[class]
	local pair = S.tone[class] or (hero and hero.base)
	if hero and typeof(look) == "table" and look.point and hero.chips and hero.chips[look.point] then
		pair = hero.chips[look.point]
	end
	local main = (typeof(look) == "table" and look.robe and ROBE[look.robe]) or rgb(DYE.bodyRgb)
	return {
		main = main,
		shade = Color3.new(main.R * S.shade, main.G * S.shade, main.B * S.shade),
		a = if pair then rgb(pair[1]) else WHITE,
		b = if pair then rgb(pair[2]) else WHITE,
	}
end

-- 유리 안의 줄들: up = 목 바로 위부터 위로 · down = 바닥부터 위로({ y, x0, x1 })
local function halves(rows, neck)
	local up, down = {}, {}
	for _, r in rows do
		if r[1] < neck[1] then
			table.insert(up, 1, r)
		elseif r[1] > neck[2] then
			table.insert(down, 1, r)
		end
	end
	return up, down
end

-- 위 유리에 모래 u점: 줄마다 { y, 왼, 오른 } — 맨 위의 덜 찬 줄은 가운데가 꺼진 두 토막
local function upSpans(up, u: number)
	local out, top = {}, nil
	for _, r in up do
		if u < 1 then
			break
		end
		local w = r[3] - r[2] + 1
		if u >= w then
			table.insert(out, { r[1], r[2], r[3] })
		else
			local left = ceil(u / 2)
			table.insert(out, { r[1], r[2], r[2] + left - 1 })
			if u - left >= 1 then
				table.insert(out, { r[1], r[3] - floor(u - left) + 1, r[3] })
			end
		end
		top = r[1]
		u -= w
	end
	return out, top
end
-- 아래 유리의 더미(꼭대기 높이 H): 가운데가 솟은 비탈
local function heap(down, H: number, cx: number)
	local out, area, top = {}, 0, nil
	for k, r in down do
		local hw = (H - (k - 1)) / S.slope
		if hw < 0.5 then
			break
		end
		local a, b = max(r[2], floor(cx - hw + 0.5)), min(r[3], floor(cx + hw + 0.5) - 1)
		if b >= a then
			table.insert(out, { r[1], a, b })
			area += b - a + 1
			top = r[1]
		end
	end
	return out, area, top
end

function Sand.new(layer: Instance, q: any, class: string, look: any, seed: number)
	local self = setmetatable({}, Sand)
	self.q, self.class = q, class
	self.up, self.down = halves(q.sand.rows, q.sand.neck)
	self.cx = (q.w - 1) / 2 + 0.5
	self.seed = seed
	self.tones = Sand.tone(class, look)
	local holder = Instance.new("Frame")
	holder.Name = "ChairSand"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(q.w, q.h)
	holder.Parent = layer
	self.holder = holder
	local flyer = holder:Clone()
	flyer.Name = "ChairGrains"
	flyer.Parent = layer
	self.flyer = flyer
	self.rows, self.specks, self.stream = {}, {}, {}
	self.pool, self.grains = {}, {}
	self.lastK = 0
	self.rng = Random.new(seed)
	-- 알갱이의 자리(유리 안의 칸마다 정해진 것 — 모래가 그 칸에 있을 때만 보인다)
	local T = self.tones
	for _, r in q.sand.rows do
		if r[1] < q.sand.neck[1] or r[1] > q.sand.neck[2] then
			for x = r[2], r[3] do
				local n = (x * 7349 + r[1] * 9151 + x * r[1] * 37) % 100
				local c = if n < S.speck[1] then T.a elseif n < S.speck[1] + S.speck[2] then T.b elseif n < S.speck[1] + S.speck[2] + S.speck[3] then WHITE else nil
				if c then
					table.insert(self.specks, { x = x, y = r[1], c = c })
				end
			end
		end
	end
	return self
end

local function dot(parent: Instance, name: string, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Visible = false
	f.Parent = parent
	return f
end
-- 그림의 점 [x0, x1] x [y, y + h - 1]에(왼쪽을 보면 뒤집는다)
function Sand:put(f: Frame, x0: number, x1: number, y: number, h: number, c: Color3)
	local left = if self.flip then self.q.w - 1 - x1 else x0
	f.Position = UDim2.fromOffset(left, y)
	f.Size = UDim2.fromOffset(x1 - x0 + 1, h)
	f.BackgroundColor3 = c
	f.Visible = true
end

-- 얼굴(그 영웅의 서기 그림에서 얼굴 자리만 · 로브 색을 샀으면 그 겹도)
function Sand:faceLabel()
	if self.face then
		return self.face
	end
	local F = S.face[self.class]
	local char = CHARS.chars[self.class]
	local f = char and char.clips.idle.frames[1]
	if not F or not f then
		return nil
	end
	local size = char.size or 1
	local k = floor(1 / size + 0.5) -- (궁수: 그림의 두 칸 = 한 점)
	local function cut(image: string, ox: number, oy: number, color: Color3, parent: Instance)
		local l = Instance.new("ImageLabel")
		l.Name = "Face"
		l.BackgroundTransparency = 1
		l.BorderSizePixel = 0
		l.ResampleMode = Enum.ResamplerMode.Pixelated
		l.ScaleType = Enum.ScaleType.Stretch
		l.Image = ImgRetry.of(ASSETS[image] or "")
		l.ImageColor3 = color
		l:SetAttribute("Ox", (ox + F.x * k))
		l:SetAttribute("Oy", (oy + F.y * k))
		l.Parent = parent
		return l
	end
	local face = cut(CHARS.pages[f[1]], f[2], f[3], WHITE, self.holder)
	face.ZIndex = 5
	face.Size = UDim2.fromOffset(F.w, F.h)
	self.faceOver = nil
	if f[8] and self.tones.main ~= rgb(DYE.bodyRgb) then
		local over = cut(DYE.body, f[8], f[9], self.tones.main, face)
		over.Size = UDim2.fromScale(1, 1)
		self.faceOver = over
	end
	self.faceK = k
	self.blink = dot(self.holder, "Blink", 6)
	self.face = face
	return face
end
local function turn(l: ImageLabel, w: number, h: number, flip: boolean)
	local x, y = l:GetAttribute("Ox") :: number, l:GetAttribute("Oy") :: number
	l.ImageRectOffset = Vector2.new(if flip then x + w else x, y)
	l.ImageRectSize = Vector2.new(if flip then -w else w, h)
end

-- 모래를 다시 그린다(양이 바뀌었을 때만)
function Sand:paint(u: number, d: number)
	local spans, upTop = upSpans(self.up, u)
	-- 아래: 넓이가 d가 되는 높이
	local H, best = 0, 0
	if d >= 1 then
		for h = 1, 60 do
			local _, area = heap(self.down, h / 2, self.cx)
			if area > d then
				break
			end
			best = h / 2
		end
		H = max(best, 0.5)
	end
	local pile, _, downTop = heap(self.down, H, self.cx)
	self.upTop, self.downTop = upTop, downTop
	local T = self.tones
	local n = 0
	local cover = {}
	local function row(y: number, a: number, b: number, c: Color3)
		n += 1
		local f = self.rows[n]
		if not f then
			f = dot(self.holder, "Row", 1)
			self.rows[n] = f
		end
		self:put(f, a, b, y, 1, c)
	end
	for _, s in spans do
		row(s[1], s[2], s[3], T.main)
		table.insert(cover, s)
	end
	for _, s in pile do
		row(s[1], s[2], s[3], T.main)
		table.insert(cover, s)
	end
	for _, s in pile do -- 더미의 왼쪽 비탈 = 그늘
		local w = min(2, s[3] - s[2])
		if w > 0 then
			row(s[1], s[2], s[2] + w - 1, T.shade)
		end
	end
	for k = n + 1, #self.rows do
		self.rows[k].Visible = false
	end
	for _, p in self.specks do
		local on = false
		for _, s in cover do
			if s[1] == p.y and p.x >= s[2] and p.x <= s[3] then
				on = true
				break
			end
		end
		if on then
			if not p.f then
				p.f = dot(self.holder, "Speck", 2)
			end
			self:put(p.f, p.x, p.x, p.y, 1, p.c)
		elseif p.f then
			p.f.Visible = false
		end
	end
end

-- 날아가는 알갱이
function Sand:grain(sx: number, sy: number, ex: number, ey: number, bend: number, life: number, now: number)
	local T = self.tones
	local r = self.rng:NextNumber()
	local c = if r < 0.62 then T.main elseif r < 0.8 then T.a elseif r < 0.88 then T.b else WHITE
	local f = table.remove(self.pool) or dot(self.flyer, "Grain", 1)
	f.BackgroundColor3 = c
	f.Size = UDim2.fromOffset(1, 1)
	table.insert(self.grains, { f = f, sx = sx, sy = sy, ex = ex, ey = ey, bend = bend, at = now, life = life })
end
function Sand:stepGrains(now: number)
	for i = #self.grains, 1, -1 do
		local g = self.grains[i]
		local k = (now - g.at) / g.life
		if k >= 1 then
			g.f.Visible = false
			table.insert(self.pool, g.f)
			table.remove(self.grains, i)
		else
			local e = k * k * (3 - 2 * k)
			local x = g.sx + (g.ex - g.sx) * e + math.sin(k * math.pi) * g.bend
			local y = g.sy + (g.ey - g.sy) * e
			g.f.Position = UDim2.fromOffset(floor((if self.flip then self.q.w - 1 - x else x) + 0.5), floor(y + 0.5))
			g.f.Visible = true
		end
	end
end

-- 매 장면: t = 앉은 뒤의 초 · (x, y) = 의자의 땅 가운데(세계의 점) · d = 의자가 보는 쪽 · z = 앉은 영웅의 층 · seat = 자리(발바닥 줄의 { x, y })
function Sand:update(t: number, now: number, x: number, y: number, d: number, z: number, seat: any, heroH: number)
	local flip = d == -1
	if self.flip ~= flip then
		self.flip = flip
		self.sig = nil
	end
	local px, py = floor(x + 0.5) - self.q.foot[1], floor(y + 0.5) - self.q.foot[2]
	if self.px ~= px or self.py ~= py then
		self.px, self.py = px, py
		self.holder.Position, self.flyer.Position = UDim2.fromOffset(px, py), UDim2.fromOffset(px, py)
	end
	if self.z ~= z then
		self.z = z
		self.holder.ZIndex, self.flyer.ZIndex = z, z + 1
	end
	local V = S.volume
	local k = Sand.meltAt(t)
	-- 부서지는 줄마다 알갱이가 위 유리로
	if k > self.lastK then
		if t < S.start + S.melt + 0.3 then
			for row = floor(self.lastK * heroH), floor(k * heroH) - 1 do
				local sy = seat.y - row
				for _ = 1, S.grains do
					local side = if self.rng:NextNumber() < 0.5 then -1 else 1
					self:grain(seat.x + self.rng:NextInteger(-7, 7), sy, self.cx + self.rng:NextInteger(-9, 8), (self.upTop or 21) - 1, side * self.rng:NextInteger(3, 11), S.fly * (0.8 + 0.4 * self.rng:NextNumber()), now)
				end
			end
		end
		self.lastK = k
	end
	local t1 = S.start + S.melt + S.fly
	local u, dn, flow = 0, 0, 0 -- flow: 1 = 흘러내림 · -1 = 거꾸로
	if t < t1 then
		u = V * clamp((t - S.start - S.fly * 0.6) / (S.melt + S.fly * 0.4), 0, 1)
	else
		local c = (t - t1) % (S.drain + S.hold + S.rise + S.hold)
		if c < S.drain then
			dn = V * c / S.drain
			flow = 1
		elseif c < S.drain + S.hold then
			dn = V
		elseif c < S.drain + S.hold + S.rise then
			dn = V * (1 - (c - S.drain - S.hold) / S.rise)
			flow = -1
		end
		u = V - dn
	end
	local sig = floor(u) * 1000 + floor(dn)
	if sig ~= self.sig then
		self.sig = sig
		self:paint(floor(u), floor(dn))
	end
	-- 목을 지나는 줄기(10장/초로 흔들린다)
	local beat = floor(now * 12)
	local on = flow ~= 0
	if beat ~= self.beat or on ~= self.streamOn then
		self.beat, self.streamOn = beat, on
		local y0 = self.q.sand.neck[1]
		local y1 = (self.downTop or 45) - 1
		local mid = floor(self.cx)
		for i = 1, 5 do
			local f = self.stream[i]
			if not f then
				f = dot(self.holder, "Stream", 3)
				self.stream[i] = f
			end
			if not on then
				f.Visible = false
			else
				local span = max(1, y1 - y0 + 1)
				local step = (if flow > 0 then beat else -beat) + i * 5
				local a = y0 + (step * 2) % span
				local len = min(4, y1 - a + 1)
				self:put(f, mid - (step % 2), mid - (step % 2), a, max(1, len), if i % 3 == 0 then self.tones.a else self.tones.main)
			end
		end
	end
	-- 얼굴
	local F = S.face[self.class]
	local fy = nil
	if F and t >= S.start + S.melt * 0.7 then
		local upY = if self.upTop then max(S.faceTop, self.upTop + 2) else nil
		local lowY = if self.downTop then self.downTop + 3 else nil
		if upY and u >= 8 and upY + F.h - 1 <= 20 then
			fy = upY
		elseif lowY and flow >= 0 and lowY + F.h - 1 <= 44 then
			fy = lowY
		end
	end
	local face = if fy then self:faceLabel() else self.face
	if face then
		if fy then
			local w = F.w
			local left = floor(self.cx - w / 2)
			if flip then
				left = self.q.w - left - w
			end
			if self.faceFlip ~= flip then
				self.faceFlip = flip
				turn(face, F.w * self.faceK, F.h * self.faceK, flip)
				if self.faceOver then
					turn(self.faceOver, F.w * self.faceK, F.h * self.faceK, flip)
				end
			end
			-- 자리가 크게 바뀌면(위 ↔ 아래) 잠깐 감았다가
			if self.fy and math.abs(self.fy - fy) > 6 then
				self.faceAt = now + 0.35
			end
			if self.fy ~= fy then
				self.fy = fy
				face.Position = UDim2.fromOffset(left, fy)
			end
			face.Visible = now >= (self.faceAt or 0)
			local shut = (now + self.seed % 7 * 0.6) % 3.4 < 0.14
			local E = F.eye
			if shut and face.Visible then
				local ex = left + (if flip then F.w - E[1] - E[3] else E[1])
				self.blink.Position = UDim2.fromOffset(ex, fy + E[2])
				self.blink.Size = UDim2.fromOffset(E[3], E[4])
				self.blink.BackgroundColor3 = if F.lid then rgb(F.lid) else self.tones.shade
				self.blink.Visible = true
			else
				self.blink.Visible = false
			end
		else
			face.Visible, self.blink.Visible = false, false
		end
	end
	self:stepGrains(now)
end

-- 일어났다: 모래를 걷고 알갱이만 몸(그림의 점 seat 둘레)으로 모인다 → 남은 초
function Sand:burst(now: number, bodyX: number, bodyY: number)
	self.holder.Visible = false
	for _ = 1, S.out.n do
		self:grain(self.cx + self.rng:NextInteger(-9, 8), self.rng:NextInteger(10, 43), bodyX + self.rng:NextInteger(-6, 6), bodyY - self.rng:NextInteger(1, 18), self.rng:NextInteger(-8, 8), S.out.t * (0.7 + 0.6 * self.rng:NextNumber()), now)
	end
	self.dieAt = now + S.out.t * 1.3 + 0.05
end

function Sand:destroy()
	self.holder:Destroy()
	self.flyer:Destroy()
end

return Sand
