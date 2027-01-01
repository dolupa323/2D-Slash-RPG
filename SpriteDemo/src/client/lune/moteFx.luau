-- 무기 스킨 · 뿔 염색에서 떠다니는 작은 그림(2026-12-30 S914 — 공방 design/skinbox.js · 수 = assetpack/lune/bm/wskin/out/spec.json · 그림 = wskin_fx.png).
--  weaponFx.luau가 장마다 부른다(그린 뒤 — 내 영웅 · 다른 사람 · 달빛 상점의 미리보기). 한 점 = 영웅의 한 점(아르테의 반 점 그림도 몸의 한 점).
--  무기(DYE.skins의 motes): 무기의 자리(DYE.spots)에서 — drop 맺혀 떨어져 튄다 · leaf 흔들리며 떨어져 땅에 잠깐 남는다 · twinkle 반짝 · rise 위로 · float 둥실 · rune 글자가 떠오름 · ghost 고개를 내밀고 올라감 ·
--   ripple 번지는 고리 · spark 튀는 불똥 · shoot 별똥별 · jit 깨진 조각 · pop 번쩍 · bubble 무기 위에 뜨는 말풍선 · 낙서(영웅을 따라간다 · 한 번에 하나)
--  뿔(DYE.horns.list의 motes): 뿔에서 세 점 넘게 떨어진 곳에서만 · 영웅 뒤에 그린다(뿔의 모양이 달라 보이지 않게 — 사용자 "뿔은 뿔 원본모양이 바뀌면안되는거고")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local data = ReplicatedStorage.shared.lune.data
local DYE = require(data["dye.generated"])
local ASSETS = require(data["assets.generated"])
local SkinLayer = require(script.Parent.skinLayer)

local RECT = DYE.skinFx.rects
local PAGE = DYE.skinFx.page
local CAP = 24 -- 한 영웅 둘레에 한꺼번에 뜨는 수(제가 정한 것)
local HEAD = 24 -- 발밑에서 뿔 끝까지(점)
local sin, cos, floor, max, min, random = math.sin, math.cos, math.floor, math.max, math.min, math.random
local WHERE = { drop = "low", leaf = "low", ghost = "top", bubble = "top", rune = "top" }

local MoteFx = {}
MoteFx.__index = MoteFx
function MoteFx.new()
	return setmetatable({ owners = {}, clock = 0 }, MoteFx)
end

local function newLabel(): ImageLabel
	local o = Instance.new("ImageLabel")
	o.Name = "Mote"
	o.BackgroundTransparency = 1
	o.BorderSizePixel = 0
	o.ResampleMode = Enum.ResamplerMode.Pixelated
	o.ScaleType = Enum.ScaleType.Stretch
	o.Image = ASSETS[PAGE] or ""
	o.Visible = false
	return o
end
local function drop(o: any, i: number)
	local p = table.remove(o.parts, i)
	p.d.Visible = false
	table.insert(o.pool, p.d)
end
local function release(o: any)
	for i = #o.parts, 1, -1 do
		drop(o, i)
	end
	if o.bee then
		o.bee.Visible = false
	end
end

-- 그림 name을 가운데 (x, y)에 · D = 한 점 · a = 진하기 · flip = 뒤집는다
local function draw(d: ImageLabel, name: string, x: number, y: number, D: number, a: number, flip: boolean?)
	local r = RECT[name]
	if not r or a <= 0.02 then
		d.Visible = false
		return
	end
	local w, h = r[3], r[4]
	d.Size = UDim2.fromOffset(floor(w * D + 0.5), floor(h * D + 0.5))
	d.Position = UDim2.fromOffset(floor(x - w * D / 2 + 0.5), floor(y - h * D / 2 + 0.5))
	if flip then
		d.ImageRectOffset, d.ImageRectSize = Vector2.new(r[1] + w, r[2]), Vector2.new(-w, h)
	else
		d.ImageRectOffset, d.ImageRectSize = Vector2.new(r[1], r[2]), Vector2.new(w, h)
	end
	d.ImageTransparency = 1 - a
	d.Visible = true
end

-- 무기의 자리 가운데 하나: low = 아래쪽 · top = 위쪽 · any = 아무 데나(셋을 뽑아 고른다)
local function spotOf(spots: { number }, where: string): (number, number)
	local bx, by = 0, 0
	for i = 1, if where == "any" then 1 else 3 do
		local k = random(1, #spots // 2)
		local x, y = spots[k * 2 - 1], spots[k * 2]
		if i == 1 or (where == "low" and y > by) or (where == "top" and y < by) then
			bx, by = x, y
		end
	end
	return bx, by
end

-- 하나를 띄운다. g = 이 장의 자리들(foot · 무기 · 뿔)
local function spawn(o: any, e: any, horn: boolean, g: any)
	local D = g.D
	local m = e.m
	local p = { m = m, e = e, horn = horn, t = 0, ph = random() * 6.28, life = (e.life or 9) * (0.85 + 0.3 * random()), pick = e.s[random(1, #e.s)] } :: any
	if horn then
		local x0, x1, y0 = g.hx0, g.hx1, g.hy0
		local sd = if g.moving then (if g.right then -1 else 1) elseif random() < 0.5 then -1 else 1
		p.sd = sd
		if m == "rise" then
			p.x, p.y = x0 + random() * (x1 - x0), y0 - (6 + random() * 2) * D
		elseif m == "fall" then
			p.x, p.y = if sd < 0 then x0 - (7 + random() * 5) * D else x1 + (7 + random() * 5) * D, y0 + (random() * 4 - 5) * D
			p.life = 2.6 * (0.85 + 0.3 * random())
		elseif random() < 0.5 then
			p.x, p.y = if sd < 0 then x0 - (6 + random() * 4) * D else x1 + (6 + random() * 4) * D, y0 + (random() * 4 - 2) * D
		else
			p.x, p.y = x0 + random() * (x1 - x0), y0 - (7 + random() * 4) * D
		end
	else
		local sx, sy = spotOf(g.spots, e.where or WHERE[m] or "any")
		p.x = if g.right then g.x + (sx + 0.5) * g.s else g.x + (g.w - sx - 0.5) * g.s
		p.y = g.y + (sy + 0.5) * g.s
		if m == "bubble" then
			for _, q in o.parts do
				if q.m == "bubble" then
					return
				end
			end
			p.rx = g.cx - g.fx
			p.ry = min(g.top, g.fy - HEAD * D) - (if e.boil then 9 else 6) * D - g.fy
		elseif m == "drop" then
			p.st, p.vy = 0, 0
		elseif m == "spark" then
			p.vx, p.vy, p.life = random() * 32 - 16, -14 - random() * 20, 0.7
		elseif m == "shoot" then
			p.x, p.y, p.life = g.cx + 14 * D, g.cy - 14 * D, 0.45
		elseif m == "jit" then
			p.x += random(-3, 3) * D
			p.y += random(-2, 2) * D
		elseif m == "float" then
			local a = random() * 6.28
			p.x += cos(a) * 4 * D
			p.y += sin(a) * 3 * D
		elseif m == "ghost" then
			p.life = 1.75
		end
	end
	p.gy = g.fy
	local d = table.remove(o.pool) or newLabel()
	d.Parent = g.label.Parent
	d.ZIndex = g.label.ZIndex + (if horn then -1 else 1)
	p.d = d
	table.insert(o.parts, p)
end

-- 하나를 dt초 움직이고 그린다 → 끝났으면 true
local function move(p: any, dt: number, g: any, clock: number): boolean
	local D, m, e, s = g.D, p.m, p.e, p.e.s
	p.t += dt
	local t = p.t
	local a0 = 1 - g.label.ImageTransparency
	if p.horn then
		if m == "rise" then
			p.y += e.vy * D * dt
			p.x += sin(t * 4 + p.ph) * 3 * D * dt
		elseif m == "fall" then
			p.y += 9 * D * dt
			p.x += (p.sd * 1.5 + cos(t * 3 + p.ph) * 7) * D * dt
		end
		local r = RECT[p.pick]
		local hw, hh = r[3] * D / 2 + 3 * D, r[4] * D / 2 + 3 * D
		if t >= p.life or p.y > p.gy - 2 * D or (p.x + hw > g.hx0 and p.x - hw < g.hx1 and p.y + hh > g.hy0 and p.y - hh < g.hy1) then
			return true -- (뿔에 닿을 만큼 가까워지면 사라진다)
		end
		draw(p.d, p.pick, p.x, p.y, D, a0 * (1 - max(0, t / p.life - 0.6) / 0.4))
		return false
	end
	if m == "drop" then
		if p.st == 0 then
			draw(p.d, s[1], p.x, p.y + D, D, a0)
			if t > 0.34 then
				p.st = 1
			end
		elseif p.st == 1 then
			p.vy += 170 * dt
			p.y += p.vy * D * dt
			draw(p.d, s[min(#s, if p.vy > 45 then 3 else 2)], p.x, p.y + D, D, a0)
			if p.y >= p.gy - D then
				p.st, p.t = 2, 0
			end
		else
			local st = e.st or 0.13 -- 튀는 장 하나의 시간(수묵 무기의 먹은 천천히 번진다 — 2027-01-01 S941)
			local all = if e.st then st * #e.splash else 0.26
			if t > all or not e.splash then
				return true
			end
			draw(p.d, e.splash[min(#e.splash, 1 + floor(t / st))], p.x, p.gy - D, D, a0 * (if e.st then min(1, (all - t) / (st * 0.8)) else 0.9))
		end
		return false
	elseif m == "leaf" then
		if p.y < p.gy - D then
			p.y += 11 * D * dt
			p.x += cos(t * 3 + p.ph) * 13 * D * dt
			p.g = 0
		else
			p.g = (p.g or 0) + dt
			if p.g > 0.8 then
				return true
			end
		end
		draw(p.d, if p.g > 0 then s[1] else s[floor((t * 3 + p.ph) / 1.57) % #s + 1], p.x, p.y, D, a0 * (if p.g < 0.4 then 1 else 1 - (p.g - 0.4) / 0.4))
		return false
	elseif m == "rise" or m == "rune" or m == "float" then
		p.y += e.vy * D * dt
		p.x += sin(t * 4 + p.ph) * (if m == "rune" then 1.5 else 3) * D * dt
	elseif m == "ghost" then
		if t > 0.45 then
			p.y -= 9 * D * dt
			p.x += sin(t * 3 + p.ph) * 5 * D * dt
		end
	elseif m == "spark" then
		p.vy += 90 * dt
		p.x += p.vx * D * dt
		p.y += p.vy * D * dt
		if p.y > p.gy then
			return true
		end
	elseif m == "shoot" then
		p.x -= 62 * D * dt
		p.y += 38 * D * dt
	end
	if t >= p.life then
		return true
	end
	local k = t / p.life
	local fade = 1 - max(0, k - 0.6) / 0.4
	if m == "bubble" then
		local name = p.pick
		if e.boil and floor(clock / 0.4) % 2 == 1 then
			name ..= "b" -- (낙서의 선이 꿈틀거린다 — 크레파스)
		end
		draw(p.d, name, g.fx + p.rx, g.fy + p.ry + (if t < 0.07 then D else 0), D, a0 * (if k < 0.9 or e.boil then 1 else 0.5))
	elseif m == "twinkle" then
		draw(p.d, s[min(#s, 1 + floor(k * #s))], p.x, p.y, D, a0 * 0.95)
	elseif m == "ripple" then
		draw(p.d, s[min(#s, 1 + floor(k * #s))], p.x, p.y, D, a0 * (1 - k * 0.6))
	elseif m == "ghost" then
		draw(p.d, if t < 0.22 then s[1] elseif t < 0.45 then s[2] else s[3 + floor(t / 0.28) % 2], p.x, p.y - (if t < 0.22 then 2 else 4) * D, D, a0 * 0.92 * (1 - max(0, k - 0.55) / 0.45))
	elseif m == "jit" then
		draw(p.d, p.pick, p.x + ((floor(t / 0.12) % 2) * 2 - 1) * D, p.y, D, a0 * 0.95)
	elseif m == "pop" then
		draw(p.d, s[1], p.x, p.y + (e.dy or 0) * D, D, a0 * (if k < 0.7 then 1 else 0.5))
	elseif m == "rune" then
		draw(p.d, p.pick, p.x, p.y, D, a0 * min(1, k / 0.2) * fade)
	elseif m == "shoot" then
		draw(p.d, s[1], p.x, p.y, D, a0 * min(1, k * 5) * fade)
	else
		draw(p.d, p.pick, p.x, p.y, D, a0 * fade)
	end
	return false
end

-- 이 장의 자리들(점이 아니라 화면 틀의 자리): 왼쪽 위 · 한 점 · 발밑 · 무기의 가운데 · 뿔의 네모
local function geometry(sp: any): any
	local box, char = sp.box, sp.char
	local f = box.f
	local s = box.s
	local g = { label = sp.label, x = box.x, y = box.y, s = s, right = box.right, w = f[4], D = s * (if char.sizeExact then 1 / (char.size or 1) else 1) } :: any
	local fx = char.ox - f[6]
	g.fx = box.x + (if box.right then fx else f[4] - fx) * s
	g.fy = box.y + (char.oy - f[7]) * s
	local spots = f[8] and DYE.spots[f[8] .. "," .. f[9]]
	if spots and #spots >= 2 then
		g.spots = spots
		local sx, sy, top = 0, 0, math.huge
		for i = 1, #spots, 2 do
			sx += spots[i]
			sy += spots[i + 1]
			top = min(top, spots[i + 1])
		end
		local n = #spots / 2
		g.cx = box.x + (if box.right then sx / n + 0.5 else f[4] - sx / n - 0.5) * s
		g.cy = box.y + (sy / n + 0.5) * s
		g.top = box.y + top * s
	end
	local c = SkinLayer.hornCell(f)
	if c then
		local l = if box.right then c[5] else f[4] - c[5] - c[3]
		g.hx0, g.hx1 = box.x + l * s, box.x + (l + c[3]) * s
		g.hy0, g.hy1 = box.y + c[6] * s, box.y + (c[6] + c[4]) * s
	end
	return g
end

local NONE = {}
function MoteFx:step(sprites: { any }, dt: number)
	self.clock += dt
	local seen = {}
	for _, sp in sprites do
		local label = sp and sp.label
		local box = sp and sp.box
		local skin = sp and sp.sheetQ
		local horn = sp and sp.hornQ
		if (skin or horn) and label and label.Parent and label.Visible and box and box.f then
			local wl, hl = if skin then skin.motes else NONE, if horn then horn.motes else NONE
			if #wl > 0 or #hl > 0 then
				seen[sp] = true
				local o = self.owners[sp]
				if not o or o.skin ~= skin or o.horn ~= horn then
					if o then
						release(o)
					end
					o = { skin = skin, horn = horn, parts = {}, pool = if o then o.pool else {}, bee = o and o.bee, acc = {} }
					self.owners[sp] = o
				end
				local g = geometry(sp)
				g.moving = o.lastX ~= nil and math.abs(g.fx - o.lastX) > 12 * g.D * dt -- (걷는다 — 뿔에서 떠나는 것은 등 뒤로)
				o.lastX = g.fx
				for i = 1, #wl + #hl do
					local isH = i > #wl
					local e = if isH then hl[i - #wl] else wl[i]
					if e.m == "bee" then
						if g.hx0 then
							local d = o.bee or newLabel()
							o.bee = d
							d.Parent = label.Parent
							d.ZIndex = label.ZIndex - 1
							local a = self.clock * 1.7
							draw(d, e.s[1], (g.hx0 + g.hx1) / 2 + cos(a) * 8 * g.D, g.hy0 - 9 * g.D + sin(a * 2) * 1.5 * g.D, g.D, 1 - label.ImageTransparency, sin(a) >= 0)
						elseif o.bee then
							o.bee.Visible = false
						end
					elseif (isH and g.hx0) or (not isH and g.spots) then
						local acc = (o.acc[i] or (0.4 + random() * 0.5)) + dt * e.rate
						while acc >= 1 do
							acc -= 1
							if #o.parts < CAP then
								spawn(o, e, isH, g)
							end
						end
						o.acc[i] = acc
					end
				end
				if not g.hx0 then -- (뿔이 없는 장 — 닿는지 볼 자리가 없다)
					g.hx0, g.hx1, g.hy0, g.hy1 = 0, 0, 0, 0
				end
				for i = #o.parts, 1, -1 do
					local p = o.parts[i]
					if p.d.Parent ~= label.Parent or move(p, dt, g, self.clock) then
						drop(o, i)
					end
				end
			end
		end
	end
	for sp, o in self.owners do
		if not seen[sp] then
			release(o)
			if not (sp.label and sp.label.Parent) then
				for _, d in o.pool do
					d:Destroy()
				end
				if o.bee then
					o.bee:Destroy()
				end
				self.owners[sp] = nil
			end
		end
	end
end

function MoteFx:destroy()
	for _, o in self.owners do
		release(o)
		for _, d in o.pool do
			d:Destroy()
		end
		if o.bee then
			o.bee:Destroy()
		end
	end
	table.clear(self.owners)
end

return MoteFx
