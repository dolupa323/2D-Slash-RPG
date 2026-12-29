-- 빛 효과(2026-12-29 S890 — 공방 js/lune/design/light.js · 그림은 tools/lune_light.mjs가 미리 굽는다 · 물든 숲 하나였던 S866을 모든 맵으로).
--  사용자: "이거 너무 맘에드는데 이거 게임에 넣을수 있어?" · "현재랑 똑같은 플레이감각이어야해 갑자기 느려지거나 하면안되거든?"(12-27) ·
--   "그리고 pixelcore 빛작업하던거 로블록스에서 구현하는거 마저 작업해보자 / 그리고 on, off 할수있게"(12-29)
--  원본 그림은 그대로 두고 그 위에 겹치기만 한다. 도트를 셈하지 않는다 — 색 · 투명도 · 자리만 바꾼다(스튜디오에서 잰 값: 구운 맵 한 겹 0.08ms · 원형 그러데이션 하나 0.16ms):
--   1단계 = 구운 맵 빛(base 달빛과 그늘 · lamp 등불과 문의 빛) · 2단계 = + 캐릭터 · 몬스터가 곁의 빛을 받는다(몸 위에 흰 시트 셋 — 화면 왼쪽 · 오른쪽 · 위에서 온 빛)
--   3단계 = + 움직이는 빛이 땅을 비춘다(스킬 · 몸에 등을 단 몬스터 — rev 그림의 한 조각에 UIGradient 원형)
--  움직임 · 판정 · 서버는 이 파일을 모른다. 여기서 오류가 나면 빛만 꺼진다(LightView.update의 pcall). 「게임 설정」의 「빛 효과」를 끄면 아무것도 놓지 않고 그림도 받지 않는다(끈 화면 = 이 파일이 없던 때와 같다)
--  땅과 뜬 발판의 새 그림은 장면의 그림 그 자체다(2026-12-29 S896 — 공방 design/skin.js). 빛은 그 위에 얹기만 한다: 켜고 끄는 것은 빛뿐
--  맵을 여는 막(curtain.luau)이 빛 그림까지 다 기다린다(2026-12-29 S896 — 사용자 "지금 포탈타서 이동하면  래거시가 나오고, 에셋전면교체 되고 빛이 갑자기 켜져  이게 딜레이 있는게 첫번째 문제"):
--   막이 걷힐 때 빛은 이미 다 켜져 있다. S890에서는 막이 걷힌 뒤에 받아 rule.appear초에 걸쳐 밝아졌다. 이웃 맵의 것은 미리 받아 둔다(preload.luau) — 다음 문에서 기다리는 것이 거의 없게.
--   rule.appear는 이제 맵 안에 선 채로 설정에서 켰을 때만 쓴다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage.shared.lune
local G = require(lune.config.game)
local ASSETS = require(lune.data["assets.generated"])
local CHARS = require(lune.data["chars.generated"])
local SCENES = require(lune.data["scenes.generated"])
local COMBAT = require(lune.data["combat.generated"])
local LIGHT = require(lune.data["light.generated"])
local Stage = require(script.Parent.stage)
local Warm = require(script.Parent.warm)
local ViewOpts = require(script.Parent.viewOpts)

local R = LIGHT.rule
local BODY, SPOT, SKILL = R.body, R.spot, R.skill

local function rgb(c): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local TONES = {}
for i, c in R.tones do
	TONES[i] = rgb(c)
end
local MOON = rgb(R.moon.rgb)
local SKILLTONE = {}
for id, c in SKILL.tone do
	SKILLTONE[id] = rgb(c)
end

local LightView = {}
LightView.level = 0 -- 지금 단계(0 = 꺼짐)
LightView.cap = 3 -- 느려져서 낮춘 뒤의 위 끝(이 접속 동안)
LightView.studio = RunService:IsStudio() -- (자동 검사가 바꾼다)
LightView.lowered = 0 -- 느려져서 낮춘 횟수(확인용)

local now = nil -- 지금 장면의 것

-- 이 접속에서 빛 효과를 쓸 수 있는가
function LightView.allowed(): boolean
	return R.open == "all" or (R.open == "studio" and LightView.studio == true)
end

-- 지금 켤 단계: 설정에서 끄면 0 · 폰은 1부터 · 느려져서 낮췄으면 그 아래로
function LightView.wanted(): number
	if not LightView.allowed() or not ViewOpts.lightOn() then
		return 0
	end
	return math.min(LightView.cap, if Stage.touchLike() then R.levels.touch else R.levels.pc)
end

-- ---------- 캐릭터의 장 → 빛 시트의 자리 ----------
local sheetOf: { [any]: any } = {} -- [장] = { 판, u, v, 등 dx, dy, 색 번호 }
local known: { [string]: { string } | false } = {} -- [캐릭터] = 그 빛 시트의 판들(없으면 false)
local function know(who: string)
	local got = known[who]
	if got ~= nil then
		return got
	end
	local sheets, char = LIGHT.bodies[who], CHARS.chars[who]
	if not sheets or not char then
		known[who] = false
		return false
	end
	local pages, seen = {}, {}
	for name, clip in char.clips do
		local list = sheets[name]
		for i, f in clip.frames do
			local e = list and list[i]
			if f and e then
				sheetOf[f] = e
				if not seen[e[1]] then
					seen[e[1]] = true
					local id = ASSETS[LIGHT.pages[e[1]]]
					if id and id ~= "" then
						table.insert(pages, id)
					end
				end
			end
		end
	end
	known[who] = pages
	return pages
end

-- 몸 하나에 빛 시트 셋을 얹는다(그림의 아이 — 자리 · 크기 · 보이기 · 배율을 몸이 그대로 물려준다)
local function attach(sprite)
	local pages = know(sprite.who)
	if not pages or #pages == 0 then
		return nil
	end
	local rec = { ver = 0, labels = {}, flash = 0, who = sprite.who }
	for i = 1, 3 do -- 1 = 화면 왼쪽에서 온 빛 · 2 = 오른쪽 · 3 = 위
		local o = Instance.new("ImageLabel")
		o.Name = "Lit" .. i
		o.BackgroundTransparency = 1
		o.BorderSizePixel = 0
		o.ResampleMode = Enum.ResamplerMode.Pixelated
		o.ScaleType = Enum.ScaleType.Stretch
		o.Size = UDim2.fromScale(1, 1)
		o.ZIndex = 3 -- 염색한 로브 · 무기의 겹(1)보다 위
		o.Visible = false
		o.Parent = sprite.label
		rec.labels[i] = { o = o, ver = -1, page = 0, on = false, a = -1, c = nil }
	end
	Warm.bind(rec.labels[1].o, pages)
	sprite.lit = rec
	sprite.lastF = nil -- 다음에 그릴 때 지금 장을 알려 준다(sprite.luau의 set)
	table.insert(now.recs, sprite)
	return rec
end

local function detachAll()
	for _, sprite in now.recs do
		if sprite.lit then
			for _, l in sprite.lit.labels do
				l.o:Destroy()
			end
			sprite.lit = nil
		end
	end
	table.clear(now.recs)
end

-- ---------- 장면 ----------
function LightView.leave()
	if now then
		if now.deep then
			now.deep.BackgroundColor3 = now.deepC
		end
		detachAll()
		now.group:Destroy()
		now = nil
	end
	LightView.level = 0
end

-- 그 장면의 빛: 따로 된 방 · 채널(r1a1#c2)은 그 맵의 것 · 토벌의 맵은 바탕 사냥터의 것
local function mapOf(key: string): any
	local k = string.match(key, "^[^#]+") or key
	return LIGHT.maps[k] or LIGHT.maps[LIGHT.like[k] or ""]
end

-- 구운 맵 빛의 조각들을 놓는다. on = 처음부터 켠 채로(막 뒤에서 놓는 것 — 막이 이 그림들을 기다린다) · 아니면 그림을 받고 나서 start가 밝힌다
local function place(group: Frame, list: any, name: string, z: number, on: boolean): { any }
	local out = {}
	for i, p in list do
		local img = ASSETS[LIGHT.pages[p[1]]] or ""
		local o = Stage.image(group, name .. i, if on then img else "", p[4], p[5])
		o.ImageRectOffset, o.ImageRectSize = Vector2.new(p[2], p[3]), Vector2.new(p[4], p[5])
		o.Position = UDim2.fromOffset(p[6], p[7])
		o.ImageTransparency = if on and name == "Base" then 0 else 1 -- (등불의 진하기는 숨쉬기가 적는다)
		o.ZIndex = z
		out[i] = { o = o, img = img }
	end
	return out
end

local function build(level: number, first: boolean?)
	local map = now.map
	LightView.level = level
	now.group.Visible = level >= 1
	if level >= 1 and not now.pieces then -- (끈 채 들어온 맵에서 켰다 — 그때 놓는다)
		now.pieces = { base = place(now.group, map.base, "Base", 1, first == true), lamp = place(now.group, map.lamp, "Lamp", 2, first == true) }
		now.seen, now.started = if first then 1 else 0, first == true
	end
	if level >= 3 and not now.spots then
		now.spots = {}
		for i = 1, SPOT.n do
			local rev = map.rev[1] -- (첫 조각의 판을 미리 걸어 둔다 — 막이 기다린다)
			local o = Stage.image(now.group, "Spot" .. i, rev and ASSETS[LIGHT.pages[rev[1]]] or "", SPOT.r * 2, SPOT.r * 2)
			o.ImageRectSize = Vector2.new(SPOT.r * 2, SPOT.r * 2)
			o.ZIndex = 3
			o.Visible = false
			local g = Instance.new("UIGradient") -- 가운데에서 둘레로 옅어진다(값은 한 번만 넣는다 — 바꾸면 비싸다)
			g.Type = Enum.GradientType.Radial
			g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) })
			g.Parent = o
			now.spots[i] = { o = o, a = 0, key = nil, x = -1, y = -1, t = -1, c = nil, page = if rev then rev[1] else 0 }
		end
	end
	if level < 3 and now.spots then
		for _, s in now.spots do
			s.o.Visible, s.a, s.key = false, 0, nil
		end
	end
	if level < 2 then
		detachAll()
	end
end

-- 땅 그림 아래로 이어지는 띠(sceneView의 Deep): 다시 찍은 땅의 맨 아랫줄 색으로(빛 효과를 끄면 본디 색) — 2026-12-29 S892
local function deepen(k: number)
	local d = now.deep
	if d and now.map.deep then
		d.BackgroundColor3 = now.deepC:Lerp(rgb(now.map.deep), k)
	end
end

-- 장면에 들어섰다: 빛을 구운 맵이면 겹을 놓는다(땅 바로 위 · 사다리 · 문 · 주민 · 캐릭터보다 뒤)
function LightView.enter(view, key: string)
	LightView.leave()
	local map = mapOf(key)
	if not map or not view or not LightView.allowed() then
		Warm.group("light", {})
		return
	end
	local group = Stage.group(view.world, "Light", 20)
	now = { key = key, map = map, view = view, group = group, pieces = nil, started = false, seen = 0, recs = {}, dyn = {}, n = 0, clock = 0, flickAt = -1, frame = 0, secT = 0, secN = 0, bad = 0 }
	for i = 1, 16 do
		now.dyn[i] = {}
	end
	local ground = view.world:FindFirstChild("Ground")
	now.deep = ground and ground:FindFirstChild("Deep") or nil
	now.deepC = now.deep and now.deep.BackgroundColor3
	build(LightView.wanted(), true)
	Warm.group("light", if LightView.level >= 1 then LightView.pagesOf(key) else {}) -- 이 맵의 빛 판 모두(움직이는 빛 · 몬스터의 몸까지) — 막이 기다리고, 있는 동안 쥔다
	if LightView.level >= 1 then
		deepen(1)
	end
end

-- 설정이 바뀌었다 · 단계가 낮아졌다
function LightView.refresh()
	if now then
		local was = LightView.level
		build(LightView.wanted())
		if was < 1 or LightView.level < 1 then
			Warm.group("light", if LightView.level >= 1 then LightView.pagesOf(now.key) else {})
		end
		deepen(if LightView.level >= 1 then now.seen else 0)
	end
end

-- 이 맵이 쓰는 빛 그림들: 맵의 빛 + 그 맵 몬스터의 몸 빛(preload.luau가 이웃 맵의 것을 미리 받는다 — 꺼 두었으면 없다)
function LightView.pagesOf(key: string): { string }
	local map, out, seen = mapOf(key), {}, {}
	if not map or LightView.wanted() < 1 then
		return out
	end
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(out, id)
		end
	end
	local level = LightView.wanted()
	for _, list in if level >= 3 then { map.base, map.lamp, map.rev } else { map.base, map.lamp } do
		for _, p in list do
			add(ASSETS[LIGHT.pages[p[1]]])
		end
	end
	local sc = SCENES.scenes[string.match(key, "^[^#]+") or key]
	if level >= 2 and sc then
		for who in SKILLTONE do -- 영웅의 몸 빛(나와 곁의 사람들 — 한두 판에 모여 있다). 숨김 직업의 것은 그 직업이 화면에 있을 때 받는다(attach)
			if who ~= "bow" then
				for _, id in know(who) or {} do
					add(id)
				end
			end
		end
		for _, m in sc.mobs or {} do
			local def = COMBAT.mobs[m.kind]
			for _, id in know(def and def.sprite or m.kind) or {} do
				add(id)
			end
		end
	end
	return out
end

-- ---------- 매 장면 ----------
-- 맵 안에 선 채로 설정에서 켰다: 그림을 걸고, 다 오면(또는 WAIT초가 지나면) 서서히 밝힌다. 맵을 옮길 때는 막 뒤에서 이미 다 켜져 있다(seen = 1)
local WAIT = 6
local function start(dt: number, busy: boolean)
	local P = now.pieces
	if not now.started then
		if busy then
			return
		end
		now.started, now.waited = true, 0
		for _, list in P do
			for _, e in list do
				e.o.Image = e.img
			end
		end
	end
	if now.seen >= 1 then
		return
	end
	now.waited += dt
	if now.seen == 0 and now.waited < WAIT then
		for _, list in P do
			for _, e in list do
				if e.o.IsLoaded == false and e.img ~= "" then
					return
				end
			end
		end
	end
	now.seen = math.min(1, now.seen + dt / R.appear)
	for _, e in P.base do
		e.o.ImageTransparency = 1 - now.seen
	end
	deepen(now.seen)
	now.flickAt = -1 -- (등불도 같은 만큼 — 아래 숨쉬기가 다시 적는다)
end

local function push(key: any, x: number, y: number, r: number, k: number, c: Color3, first: number)
	if now.n >= #now.dyn or k <= 0.02 then
		return
	end
	now.n += 1
	local d = now.dyn[now.n]
	d.key, d.x, d.y, d.r, d.k, d.c, d.first, d.used = key, x, y, r, k, c, first, false
end

-- 그 몸의 스킬 빛: 쓰는 동안 켜졌다가 서서히 꺼진다
local function flash(sprite, casting: boolean, class: string, dir: number, dt: number)
	local rec = sprite.lit or attach(sprite)
	if not rec then
		return
	end
	rec.flash = if casting then math.min(1, rec.flash + dt / SKILL.rise) else math.max(0, rec.flash - dt / SKILL.fall)
	local c = SKILLTONE[class]
	if rec.flash > 0 and c and sprite.lastX and sprite.label.Visible then
		push(sprite, sprite.lastX + dir * SKILL.ahead, sprite.lastY - SKILL.up, SKILL.r, SKILL.k * rec.flash * (1 - sprite.label.ImageTransparency), c, 1)
	end
end

local side, tone = { 0, 0, 0 }, { MOON, MOON, MOON } -- 지금 셈하는 몸의 세 쪽(표를 다시 쓴다)
local function take(dx: number, dy: number, r: number, k: number, c: Color3)
	if dx > r or dx < -r or dy > r or dy < -r then
		return
	end
	local d = math.sqrt(dx * dx + dy * dy)
	if d >= r then
		return
	end
	local v = k * (1 - d / r)
	if d < 1 then
		d = 1
	end
	local i = if dx < 0 then 1 else 2
	local h = v * math.min(1, math.abs(dx) / d * 1.1)
	if h > side[i] then
		side[i], tone[i] = h, c
	end
	local up = v * -dy / d
	if up > side[3] then
		side[3], tone[3] = up, c
	end
end

local function light(sprite, order: number)
	local rec = sprite.lit or attach(sprite)
	if not rec or not rec.f then
		return
	end
	local label = sprite.label
	if not label.Visible then
		return
	end
	local x, y = sprite.lastX, sprite.lastY - BODY.reach
	local cam = now.view.camX
	if x < cam - 40 or x > cam + G.VIEW_W + 40 then
		return
	end
	if rec.who ~= sprite.who then -- (같은 자리에서 다른 그림으로 — 아르테의 활을 문에 건 몸: Sprite:swap)
		rec.who = sprite.who
		know(sprite.who)
	end
	local e = sheetOf[rec.f]
	-- 세기는 두 장면에 한 번(몸마다 어긋나게) · 장이 바뀌면 자리는 바로
	if (now.frame + order) % 2 == 0 or rec.s1 == nil then
		side[1], side[2], side[3] = 0, 0, R.moon.k
		tone[3] = MOON
		for _, l in now.map.lamps do
			take(l[1] - x, l[2] - y, l[3], l[4], TONES[l[5]])
		end
		for i = 1, now.n do
			local d = now.dyn[i]
			if d.key ~= sprite then
				take(d.x - x, d.y - y, d.r, d.k, d.c)
			end
		end
		if e and e[6] then -- 제 몸의 불빛
			local own = if LIGHT.glow[sprite.who] then BODY.ownMob else BODY.ownElse
			take((if rec.right then e[4] else -e[4]), e[5] + BODY.reach, BODY.ownR, own, TONES[e[6]])
		end
		rec.s1, rec.s2, rec.s3 = side[1], side[2], side[3]
		rec.c1, rec.c2, rec.c3 = tone[1], tone[2], tone[3]
	end
	local see = 1 - label.ImageTransparency
	local w = rec.f[4]
	for i = 1, 3 do
		local l = rec.labels[i]
		local s = if i == 1 then rec.s1 elseif i == 2 then rec.s2 else rec.s3
		local a = if e and s >= BODY.min then math.floor(math.min(BODY.cap, s * BODY.mul) * see * 24 + 0.5) / 24 else 0
		if a <= 0 then
			if l.on then
				l.on = false
				l.o.Visible = false
			end
		else
			if l.ver ~= rec.ver then
				l.ver = rec.ver
				if l.page ~= e[1] then
					l.page = e[1]
					l.o.Image = ASSETS[LIGHT.pages[e[1]]] or ""
				end
				-- 시트의 차례: 그림의 왼쪽 · 오른쪽 · 위. 왼쪽을 보는 몸은 뒤집어 그리므로 왼쪽과 오른쪽이 바뀐다
				local k = if i == 3 then 2 elseif (i == 1) == rec.right then 0 else 1
				local u = e[2] + k * (w + 1)
				if rec.right then
					l.o.ImageRectOffset, l.o.ImageRectSize = Vector2.new(u, e[3]), Vector2.new(w, rec.h)
				else
					l.o.ImageRectOffset, l.o.ImageRectSize = Vector2.new(u + w, e[3]), Vector2.new(-w, rec.h)
				end
			end
			local c = if i == 1 then rec.c1 elseif i == 2 then rec.c2 else rec.c3
			if l.c ~= c then
				l.c = c
				l.o.ImageColor3 = c
			end
			if l.a ~= a then
				l.a = a
				l.o.ImageTransparency = 1 - a
			end
			if not l.on then
				l.on = true
				l.o.Visible = true
			end
		end
	end
end

-- 땅을 비추는 자리들: 가장 앞서는 것(스킬 → 화면 가운데에 가까운 꼬리불) SPOT.n개. 자리가 바뀌면 앞의 것이 꺼지고 새것이 켜진다
local function spots(dt: number)
	local mid = now.view.camX + G.VIEW_W / 2
	for _ = 1, SPOT.n do
		local best, bs = nil, -1e9
		for i = 1, now.n do
			local d = now.dyn[i]
			if not d.used then
				local s = d.first * 1000 - math.abs(d.x - mid)
				if s > bs then
					best, bs = d, s
				end
			end
		end
		if not best then
			break
		end
		best.used = true
	end
	for _, s in now.spots do
		local mine = nil
		if s.key ~= nil then
			for i = 1, now.n do
				local d = now.dyn[i]
				if d.used and d.key == s.key then
					mine = d
					d.used = false
					break
				end
			end
		end
		s.d = mine
	end
	for _, s in now.spots do
		if not s.d and s.a <= 0 then
			s.key = nil
			for i = 1, now.n do
				local d = now.dyn[i]
				if d.used then
					d.used = false
					s.key, s.d = d.key, d
					break
				end
			end
		end
		local d = s.d
		s.a = if d then math.min(1, s.a + dt / SPOT.fade) else math.max(0, s.a - dt / SPOT.fade)
		if s.a <= 0 then
			if s.o.Visible then
				s.o.Visible = false
			end
		else
			if d then
				s.k = d.k
				local x, y = math.floor(math.clamp(d.x, 0, now.map.w) + 0.5), math.floor(math.clamp(d.y, 0, now.map.h) + 0.5)
				if s.x ~= x or s.y ~= y then
					s.x, s.y = x, y
					local p = nil -- 그 자리의 조각(가운데가 c0 ~ c1 · 네모가 조각 안에 다 들어갈 때 — 땅에서 먼 하늘이면 비출 것이 없다)
					for _, q in now.map.rev do
						if x >= q[8] and x <= q[9] and y - SPOT.r >= q[7] and y + SPOT.r <= q[7] + q[5] then
							p = q
							break
						end
					end
					s.none = p == nil
					if p then
						if s.page ~= p[1] then
							s.page = p[1]
							s.o.Image = ASSETS[LIGHT.pages[p[1]]] or ""
						end
						s.o.Position = UDim2.fromOffset(x - SPOT.r, y - SPOT.r)
						s.o.ImageRectOffset = Vector2.new(p[2] + x - SPOT.r - p[6], p[3] + y - SPOT.r - p[7])
					end
				end
				if s.c ~= d.c then
					s.c = d.c
					s.o.ImageColor3 = d.c
				end
			end
			local t = 1 - math.floor((s.k or 0) * SPOT.mul * s.a * 32 + 0.5) / 32
			if s.t ~= t then
				s.t = t
				s.o.ImageTransparency = t
			end
			local on = not s.none
			if s.o.Visible ~= on then
				s.o.Visible = on
			end
		end
	end
end

-- 느려짐을 막는다: sec초의 평균이 fps 아래로 times번 이어지면 한 단계 낮춘다(구운 맵 빛 = 1단계 아래로는 낮추지 않는다). 창이 멈췄던 긴 장면 · 맵에 막 들어선 wait초(그림을 받는 동안)는 세지 않는다
local function guard(dt: number)
	if LightView.level <= 1 or dt > 0.25 or now.clock < R.guard.wait then
		return
	end
	now.secT += dt
	now.secN += 1
	if now.secT < R.guard.sec then
		return
	end
	local fps = now.secN / now.secT
	now.secT, now.secN = 0, 0
	now.bad = if fps < R.guard.fps then now.bad + 1 else 0
	if now.bad >= R.guard.times then
		now.bad = 0
		LightView.cap = LightView.level - 1
		LightView.lowered += 1
		print(("[lune] 빛 효과를 %d단계로 낮췄다 — 초당 %d장"):format(LightView.cap, math.floor(fps + 0.5)))
		LightView.refresh()
	end
end

-- hero = 내 그림(sprite) · casting = 스킬을 쓰는 중 · mobs · others = 그 화면의 목록(boot.luau의 draw 끝에서)
local function step(dt: number, hero, class: string, dir: number, casting: boolean, mobs, others, busy: boolean)
	now.frame += 1
	now.clock += dt
	start(dt, busy)
	if now.seen <= 0 then
		return
	end
	-- 붙박이 빛의 숨쉬기: 투명도 하나만 1초에 hz번
	local F = R.flicker
	local at = math.floor(now.clock * F.hz)
	if at ~= now.flickAt then
		now.flickAt = at
		local t = at / F.hz
		local v = 1 - (1 - math.clamp(F.base + F.amp[1] * math.sin(t * F.w[1]) + F.amp[2] * math.sin(t * F.w[2]), 0, 1)) * now.seen
		for _, e in now.pieces.lamp do
			e.o.ImageTransparency = v
		end
	end
	if LightView.level >= 2 then
		now.n = 0
		if hero then
			flash(hero, casting, class, dir, dt)
		end
		if others then
			for _, o in others.list do
				if o.placed then
					flash(o.sprite, o.act ~= nil and o.alive == true, o.class, o.dir, dt)
				end
			end
		end
		if mobs then
			for _, m in mobs.mobs do
				local q = LIGHT.glow[m.sprite.who]
				local rec = if q then m.sprite.lit or attach(m.sprite) else nil
				if rec and rec.f and m.sprite.label.Visible then
					local e = sheetOf[rec.f]
					if e and e[6] then
						push(m.sprite, m.sprite.lastX + (if rec.right then e[4] else -e[4]), m.sprite.lastY + e[5], q.r, q.k * (1 - m.sprite.label.ImageTransparency), TONES[e[6]], 0)
					end
				end
			end
		end
		local order = 0
		if hero then
			light(hero, order)
		end
		if others then
			for _, o in others.list do
				order += 1
				if o.placed then
					light(o.sprite, order)
				end
			end
		end
		if mobs then
			for _, m in mobs.mobs do
				order += 1
				if LIGHT.bodies[m.sprite.who] then
					light(m.sprite, order)
				end
			end
		end
	end
	if LightView.level >= 3 then
		spots(dt)
	end
	guard(dt)
end

-- busy = 막이 닫혀 있는가(문을 지나는 중)
function LightView.update(dt: number, hero, class: string, dir: number, casting: boolean, mobs, others, busy: boolean?)
	if not now or LightView.level < 1 then
		return
	end
	local ok, err = pcall(step, dt, hero, class, dir, casting, mobs, others, busy == true)
	if not ok then
		warn("[lune] 빛 효과에서 오류 — 빛만 끈다: " .. tostring(err))
		LightView.cap = 0
		pcall(LightView.leave)
	end
end

-- 지금 놓인 것(자동 검사 · 확인용)
function LightView.now()
	return now
end

return LightView
