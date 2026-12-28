--!native
--!optimize 2
-- 점 그림판 — 공방 시험 탭의 이펙트(dino-workshop/js/lune/fx.js · kits/*.js)는 캔버스에 점을 하나씩 찍어 그린다.
--  사용자 2026-10-08: "시험탭의 이펙트를 게임으로 옮기세요" — 게임도 같은 식으로 찍는다: 게임 화면 크기(384x216)의 EditableImage 두 장(캐릭터 뒤 · 앞)에
--  장마다 지우고 다시 찍는다. 그리는 쪽(client/lune/fx.luau · shared/lune/kits)은 시험 탭의 코드를 줄마다 옮긴 것이라, 캔버스의 2D 문맥에서 쓰던 것만 흉내 낸다:
--    ctx.fillStyle = c      → ctx:style(c)   (c = 0xRRGGBB)
--    ctx.globalAlpha = a    → ctx:alpha(a)   (0~1)
--    ctx.fillRect(x, y, w, h) → ctx:rect(x, y, w, h)   (게임 세계의 좌표 — 카메라만큼 밀어 찍는다. 화면 밖은 잘린다)
--  그림판은 맵 틀(world) 안에 카메라 자리로 놓여 화면에 붙어 있다(화면을 흔들면 같이 흔들린다).
--  EditableImage를 만들지 못하는 기기에서는 아무것도 찍지 않는다(게임은 그대로 돈다 — 이펙트만 안 보인다).
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(ReplicatedStorage.shared.lune.config.game)

local W, H = G.VIEW_W, G.VIEW_H
local SIZE = Vector2.new(W, H)
-- 찍은 줄만 지우고 올린다(2026-12-08 최적화 — 사용자 "게임이점점 무거워서 플레이시 랙이걸리는데"):
--  전에는 이펙트가 있는 장마다 그림판 전체(384x216 = 331KB)를 지우고 통째로 올렸다(그림판 셋). Studio에서 잰 값(PC — 올리는 쪽의 CPU만):
--  전체 올리기 23.8µs · 60줄 5.2µs · 전체 지우기 4.2µs · 60줄 1.1µs. 이제 이번 장에 찍은 줄(y0 ~ y1)과 화면에 남은 줄만
--  BAND줄씩 나눈 띠로 올린다(띠마다 같은 크기의 버퍼를 한 번 만들어 다시 쓴다 — WritePixelsBuffer는 버퍼의 길이가 네모의 크기와 같아야 한다)
local BAND = 24
local BANDS = math.ceil(H / BAND)

local Ctx = {}
Ctx.__index = Ctx

local function newCtx(name: string)
	local self = setmetatable({}, Ctx)
	self.buf = buffer.create(W * H * 4)
	self.ox, self.oy = 0, 0 -- 카메라(게임 세계의 좌표에서 뺀다)
	self.r, self.g, self.b, self.a = 255, 255, 255, 255
	self.veil = 1
	self.packed = 0xffffffff
	self.used = false -- 이번 장에 찍은 것이 있다
	self.shown = false -- 화면에 지난 장의 그림이 남아 있다
	self.y0, self.y1 = H, 0 -- 이번 장에 찍은 줄(y0 ≤ 줄 < y1 — 비었으면 y0 ≥ y1)
	self.sy0, self.sy1 = H, 0 -- 화면에 올라가 있는 그림의 줄
	self.stage = {} -- [띠] = 그 띠의 버퍼(올릴 때 옮겨 담는다)
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ScaleType = Enum.ScaleType.Stretch
	label.Size = UDim2.fromOffset(W, H)
	label.Active = false
	self.label = label
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = SIZE })
	end)
	if ok and image then
		self.image = image
		label.ImageContent = Content.fromObject(image)
	else
		warn("[lune] 점 그림판을 만들지 못했다 — 이펙트를 그리지 않는다: " .. tostring(image))
	end
	return self
end

function Ctx:style(c: number)
	local r, g, b = bit32.band(bit32.rshift(c, 16), 255), bit32.band(bit32.rshift(c, 8), 255), bit32.band(c, 255)
	self.r, self.g, self.b = r, g, b
	self.packed = r + g * 256 + b * 65536 + 255 * 16777216
end

function Ctx:alpha(a: number)
	self.a = math.clamp(math.floor(a * 255 * self.veil + 0.5), 0, 255)
end
-- 그 뒤로 찍는 것을 모두 이만큼만 진하게(1 = 그대로): 흐리게 보기로 한 다른 사람의 몸에 붙은 것(cast.luau — 2026-12-29 S885)
function Ctx:setVeil(v: number)
	self.veil = v
	self.a = math.floor(255 * v + 0.5)
end

-- 네모를 채운다. 좌표와 크기는 가장 가까운 점으로 맞춘다
function Ctx:rect(x: number, y: number, w: number, h: number)
	local x0 = math.floor(x + 0.5) - self.ox
	local y0 = math.floor(y + 0.5) - self.oy
	local x1 = x0 + math.floor(w + 0.5)
	local y1 = y0 + math.floor(h + 0.5)
	if x0 < 0 then
		x0 = 0
	end
	if y0 < 0 then
		y0 = 0
	end
	if x1 > W then
		x1 = W
	end
	if y1 > H then
		y1 = H
	end
	local a = self.a
	if x1 <= x0 or y1 <= y0 or a <= 0 then
		return
	end
	self.used = true
	if y0 < self.y0 then
		self.y0 = y0
	end
	if y1 > self.y1 then
		self.y1 = y1
	end
	local buf = self.buf
	if a >= 255 then
		local v = self.packed
		for yy = y0, y1 - 1 do
			local i = (yy * W + x0) * 4
			for _ = x0, x1 - 1 do
				buffer.writeu32(buf, i, v)
				i += 4
			end
		end
		return
	end
	-- 비치는 점: 먼저 찍힌 점 위에 얹는다
	local r, g, b = self.r, self.g, self.b
	local inv = 255 - a
	for yy = y0, y1 - 1 do
		local i = (yy * W + x0) * 4
		for _ = x0, x1 - 1 do
			local da = buffer.readu8(buf, i + 3)
			if da == 0 then
				buffer.writeu8(buf, i, r)
				buffer.writeu8(buf, i + 1, g)
				buffer.writeu8(buf, i + 2, b)
				buffer.writeu8(buf, i + 3, a)
			else
				local rest = da * inv / 255
				local oa = a + rest
				buffer.writeu8(buf, i, math.floor((r * a + buffer.readu8(buf, i) * rest) / oa + 0.5))
				buffer.writeu8(buf, i + 1, math.floor((g * a + buffer.readu8(buf, i + 1) * rest) / oa + 0.5))
				buffer.writeu8(buf, i + 2, math.floor((b * a + buffer.readu8(buf, i + 2) * rest) / oa + 0.5))
				buffer.writeu8(buf, i + 3, math.floor(oa + 0.5))
			end
			i += 4
		end
	end
end

-- 그림(점 자료 { w, h, buf })의 한 조각을 찍는다 — 캔버스의 translate · scale · drawImage 대신.
--  자르는 네모 (sx, sy, w, h) · (x, y) = 기준점(게임 세계의 좌표) · (lx, ly) = 기준점에서 조각의 왼쪽 위까지 · flip = 기준점에서 좌우로 뒤집는다 · sc = 배(1 · 2) · mul = 불투명도의 배수
function Ctx:blit(src, sx: number, sy: number, w: number, h: number, x: number, y: number, lx: number, ly: number, flip: boolean?, sc: number?, mul: number?)
	local keepA, keepR, keepG, keepB, keepP = self.a, self.r, self.g, self.b, self.packed
	local base = keepA * (mul or 1)
	if base <= 0 then
		return
	end
	local s = sc or 1
	local data, sw = src.buf, src.w
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local at = ((sy + j) * sw + sx + i) * 4
			local sa = buffer.readu8(data, at + 3)
			if sa > 0 then
				local r, g, b = buffer.readu8(data, at), buffer.readu8(data, at + 1), buffer.readu8(data, at + 2)
				self.r, self.g, self.b = r, g, b
				self.packed = r + g * 256 + b * 65536 + 255 * 16777216
				self.a = math.floor(sa * base / 255 + 0.5)
				local px = lx + i
				self:rect(x + (if flip then -(px + 1) else px) * s, y + (ly + j) * s, s, s)
			end
		end
	end
	self.a, self.r, self.g, self.b, self.packed = keepA, keepR, keepG, keepB, keepP
end

-- 그림의 한 조각을 점 그대로 뒤집거나 직각으로 세워 찍는다(2026-12-23 S845 궁수 — 가시 화살의 열여섯 방향 · 아래로 떨어지는 큰 화살: 돌리거나 기울이지 않고 점을 그대로 옮긴다).
--  자르는 네모 (sx, sy, w, h) · (x, y) = 기준점(게임 세계의 좌표) · (px, py) = 조각 안의 기준점 · (a, b, c, d) = 조각의 점 (u, v)(기준점에서)를 화면의 (a·u + c·v, b·u + d·v)로 옮긴다
--  — 값은 -1 · 0 · 1뿐(공방 캔버스의 transform(a, b, c, d, 0, 0)과 같은 셈). mul = 불투명도의 배수
function Ctx:blitMap(src, sx: number, sy: number, w: number, h: number, x: number, y: number, px: number, py: number, a: number, b: number, c: number, d: number, mul: number?)
	local keepA, keepR, keepG, keepB, keepP = self.a, self.r, self.g, self.b, self.packed
	local base = keepA * (mul or 1)
	if base <= 0 then
		return
	end
	local data, sw = src.buf, src.w
	local bx, by = math.floor(x + 0.5), math.floor(y + 0.5)
	local ax, ay = math.min(0, a) + math.min(0, c), math.min(0, b) + math.min(0, d) -- 뒤집힌 축에서는 점의 네모가 한 칸 앞에서 시작한다
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local at = ((sy + j) * sw + sx + i) * 4
			local sa = buffer.readu8(data, at + 3)
			if sa > 0 then
				local r, g, bl = buffer.readu8(data, at), buffer.readu8(data, at + 1), buffer.readu8(data, at + 2)
				self.r, self.g, self.b = r, g, bl
				self.packed = r + g * 256 + bl * 65536 + 255 * 16777216
				self.a = math.floor(sa * base / 255 + 0.5)
				local u, v = i - px, j - py
				self:rect(bx + a * u + c * v + ax, by + b * u + d * v + ay, 1, 1)
			end
		end
	end
	self.a, self.r, self.g, self.b, self.packed = keepA, keepR, keepG, keepB, keepP
end

-- 그림의 한 조각을 돌려 찍는다(2026-11-03 리퍼 사슬낫 — 사용자 "낫의 날은 천천히 돌아가고"): 가장 가까운 점을 읽는다(점이 뭉개지지 않는다).
--  자르는 네모 (sx, sy, w, h) · (x, y) = 기준점(게임 세계의 좌표) · (px, py) = 조각 안의 기준점 · ang = 돌리는 각(라디안 · 화면에서 시계 방향) ·
--  flip = 기준점에서 좌우로 뒤집은 뒤 돌린다 · mul = 불투명도의 배수. 공방 kits/reaper.js의 blitRot과 같은 셈
function Ctx:blitRot(src, sx: number, sy: number, w: number, h: number, x: number, y: number, px: number, py: number, ang: number, flip: boolean?, mul: number?)
	local keepA, keepR, keepG, keepB, keepP = self.a, self.r, self.g, self.b, self.packed
	local base = keepA * (mul or 1)
	if base <= 0 then
		return
	end
	local data, sw = src.buf, src.w
	local c, s = math.cos(ang), math.sin(ang)
	local r = math.ceil(math.sqrt(math.max(px, w - px) ^ 2 + math.max(py, h - py) ^ 2)) + 1
	local bx, by = math.floor(x + 0.5), math.floor(y + 0.5)
	for dy = -r, r do
		for dx = -r, r do
			local lx = dx * c + dy * s
			local ly = -dx * s + dy * c
			if flip then
				lx = -lx
			end
			local ix, iy = math.floor(px + lx + 0.5), math.floor(py + ly + 0.5)
			if ix >= 0 and iy >= 0 and ix < w and iy < h then
				local at = ((sy + iy) * sw + sx + ix) * 4
				local sa = buffer.readu8(data, at + 3)
				if sa >= 128 then
					local cr, cg, cb = buffer.readu8(data, at), buffer.readu8(data, at + 1), buffer.readu8(data, at + 2)
					self.r, self.g, self.b = cr, cg, cb
					self.packed = cr + cg * 256 + cb * 65536 + 255 * 16777216
					self.a = math.floor(sa * base / 255 + 0.5)
					self:rect(bx + dx, by + dy, 1, 1)
				end
			end
		end
	end
	self.a, self.r, self.g, self.b, self.packed = keepA, keepR, keepG, keepB, keepP
end

-- 한 장을 시작한다: 지난 장을 지우고 카메라를 받는다
function Ctx:begin(camX: number, camY: number)
	if self.used then
		if self.y1 > self.y0 then
			buffer.fill(self.buf, self.y0 * W * 4, 0, (self.y1 - self.y0) * W * 4) -- (지난 장에 찍은 줄만)
		end
		self.used = false
	end
	self.y0, self.y1 = H, 0
	self.ox, self.oy = camX, camY
	self.r, self.g, self.b, self.a, self.packed = 255, 255, 255, 255, 0xffffffff
	self.label.Position = UDim2.fromOffset(camX, camY)
end

-- 찍은 것을 화면에 올린다(찍은 것도 남은 것도 없으면 아무것도 하지 않는다)
function Ctx:present()
	if self.image and (self.used or self.shown) then
		-- 이번 장에 찍은 줄 ∪ 화면에 남은 줄(지운 것도 올려야 화면에서 사라진다)
		local a0, a1 = math.min(self.y0, self.sy0), math.max(self.y1, self.sy1)
		if a1 > a0 then
			local b0, b1 = a0 // BAND, (a1 - 1) // BAND
			if b0 == 0 and b1 == BANDS - 1 then
				self.image:WritePixelsBuffer(Vector2.zero, SIZE, self.buf) -- (모든 줄 — 한 번에)
			else
				for b = b0, b1 do
					local top = b * BAND
					local rows = math.min(BAND, H - top)
					local st = self.stage[b]
					if not st then
						st = buffer.create(W * rows * 4)
						self.stage[b] = st
					end
					buffer.copy(st, 0, self.buf, top * W * 4, W * rows * 4)
					self.image:WritePixelsBuffer(Vector2.new(0, top), Vector2.new(W, rows), st)
				end
			end
		end
	end
	self.shown = self.used
	if self.used then
		self.sy0, self.sy1 = self.y0, self.y1
	else
		self.sy0, self.sy1 = H, 0
	end
end

local Canvas = {}
Canvas.W, Canvas.H = W, H

local back: any, front: any, top: any = nil, nil, nil

-- 맵 틀에 붙인다(장면이 바뀔 때마다 — 그림판은 한 번만 만들어 다시 쓴다). 캐릭터 뒤의 것 · 앞의 것 ·
--  맨 위의 것(2026-12-07 S665 — 무니의 달 수정처럼 무엇에도 가려지면 안 되는 것만: 이름표 · 피해 숫자의 층보다 위. 찍은 것이 없는 장에는 올리지 않는다)
function Canvas.attach(world: Instance, zBack: number, zFront: number, zTop: number?)
	if not back then
		back, front, top = newCtx("FxBack"), newCtx("FxFront"), newCtx("FxTop")
	end
	back.label.ZIndex, front.label.ZIndex, top.label.ZIndex = zBack, zFront, zTop or (zFront + 1)
	back.label.Parent, front.label.Parent, top.label.Parent = world, world, world
	return back, front, top
end

-- 장면을 치울 때: 그림판을 떼어 둔다(없애지 않는다)
function Canvas.detach()
	if back then
		back.label.Parent, front.label.Parent, top.label.Parent = nil, nil, nil
	end
end

return Canvas
