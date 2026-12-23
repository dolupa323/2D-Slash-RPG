-- 민속놀이의 화면 — 제기차기 · 연날리기 · 투호 · 널뛰기(2026-12-23 S846 「설날 대축제」 · 공방 js/lune/design/seol.js SEOL.folk).
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들"
--  셈 = shared/lune/sim/folk.luau(서버와 같은 셈 — 화면은 누른 때를 적어 끝에 보낸다) · 서버 = server/lune/modules/folkGame.luau(「Folk」 요청: "start" · "end")
--  눈길 질주의 화면(raceView.luau)과 같은 틀: 화면을 통째로 덮는 판(그 동안 캐릭터는 마을에 서 있고 게임의 키는 버린다 — boot.luau가 보는 RaceView.active가 이 판도 센다) ·
--   보이는 판 320 x 180점을 zoom배로 · 준비 → 놀이 → 기록 보내기 → 결과판(「한 번 더」 · 「나가기」). 그리는 것만 놀이마다 다르다(DRAW[놀이] = { build, step }).
--  누름: PC = 뛰기 키 · ↑ · 스페이스(가운데) · ← →(왼쪽 · 오른쪽) / 폰 · 마우스 = 화면(연날리기 · 투호 = 아무 데나 · 제기차기 · 널뛰기 = 왼쪽 반 · 오른쪽 반)
--  그림 = Codex 시안을 옮긴 도트(design/ambient.js amb_fk_* · 배경 folk_far · folk_near) · 캐릭터는 내 직업의 게임 그림 그대로
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Folk = require(lune.sim.folk)
local Format = require(lune.ui.format)
local ASSETS = require(lune.data["assets.generated"])
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite)
local Ui = require(script.Parent.ui.ui)

local FolkView = {}
local D = Folk.DATA
local W = D.words
local A = D.art
local LK = D.look
local H = D.hud
local C = Ui.COLOR
local M = Ui.M
local VW, VH = D.view[1], D.view[2]
local ZOOM = D.zoom
local G = D.ground
local DT = Folk.DT
local TITLE_H = 22
FolkView.Z = 40 -- 화면 틀(Holder) 안의 차례(눈길 질주와 같다 — 둘은 한꺼번에 열리지 않는다)
FolkView.pilot = nil :: ((any) -> { number })? -- 시험 · 디버그의 손(셈마다 넣을 누름)

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local opts = nil -- init이 받은 것: { invoke(action, a), hero() → { who, look }, touch(), keys() → { side = { left, right }, mid = { … } }, keyName(), closeWins(), sfx(key), after(view), closed() }
local R = nil -- 지금 판
local ui = nil -- 그려 둔 것
local conns = {}

local function sfx(key: string)
	if opts and opts.sfx then
		opts.sfx(key)
	end
end
function FolkView.active(): boolean
	return ui ~= nil
end
function FolkView.state()
	return R
end

-- ---------- 누름 ----------
--  src = 키 · 손가락 하나 · side = "mid" | "left" | "right". 같은 쪽을 둘이 누르고 있으면 처음 누를 때 · 모두 뗄 때만 적는다
local PRESS = { mid = 1, left = 3, right = 4 }
local RELEASE = { mid = 2, left = 5, right = 6 }
local function hold(src: any, on: boolean, side: string?)
	if not R then
		return
	end
	if not on then
		side = R.holds[src]
	end
	if not side then
		return
	end
	if R.phase ~= "run" then
		R.holds[src] = nil
		return
	end
	local function any(): boolean
		for _, s in R.holds do
			if s == side then
				return true
			end
		end
		return false
	end
	local had = any()
	R.holds[src] = if on then side else nil
	local has = any()
	if has and not had then
		table.insert(R.pending, PRESS[side])
	elseif had and not has then
		table.insert(R.pending, RELEASE[side])
	end
end
-- 그 키가 이 놀이에서 무엇인가(제기차기는 왼쪽 · 오른쪽만 · 연 · 투호는 어느 키든 가운데)
local function sideOf(key: Enum.KeyCode): string?
	local k = if opts and opts.keys then opts.keys() else { side = {}, mid = {} }
	local mode = R and R.def.keys
	local left = key == Enum.KeyCode.Left or key == k.side[1]
	local right = key == Enum.KeyCode.Right or key == k.side[2]
	local mid = key == Enum.KeyCode.Space or key == Enum.KeyCode.Up or table.find(k.mid, key) ~= nil
	if mode == "hold" then
		return if mid or left or right then "mid" else nil
	elseif left then
		return "left"
	elseif right then
		return "right"
	end
	return if mid and mode ~= "side" then "mid" else nil
end

-- ---------- 그리기: 부품 ----------
local function image(parent: Instance, name: string, img: string, w: number, h: number): ImageLabel
	return Stage.image(parent, name, ASSETS[img] or "", w, h)
end
local function frame(parent: Instance, name: string, w: number, h: number, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end
local function box(parent: Instance, x: number, y: number, w: number, h: number, color: string, z: number?): Frame
	local b = Ui.box(parent, x, y, w, h, hex(color))
	b.ZIndex = z or 2
	return b
end
local function prop(parent: Instance, id: string, z: number?)
	return Sprite.new(parent, "amb_fk_" .. id, z or 5)
end
-- 떠오르는 작은 글(「딱 맞다!」 · 「+15」): (x, y) = 세계의 점 · 세계와 함께 움직인다
local function pop(text: string, x: number, y: number, color: string?)
	if not ui or text == "" then
		return
	end
	table.insert(ui.pops, { text = text, x = x, y = y, t = 0, color = color or LK.gold })
end

-- 두 점을 잇는 실(가는 틀을 돌려 놓는다)
local function line(f: Frame, x0: number, y0: number, x1: number, y1: number)
	local dx, dy = x1 - x0, y1 - y0
	local len = math.sqrt(dx * dx + dy * dy)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset((x0 + x1) / 2, (y0 + y1) / 2)
	f.Size = UDim2.fromOffset(len, 1)
	f.Rotation = math.deg(math.atan2(dy, dx))
end

-- 하늘 · 먼 산 · 집들(가로로 이어진 그림) · 땅
local function buildYard(parent: Instance)
	local sky = frame(parent, "Sky", VW, VH, 1)
	local bands = frame(sky, "Bands", VW, VH, 1) -- (널뛰기에서 오르면 노을이 아래로 내려간다)
	for i, b in A.sky do
		box(bands, 0, b[2], VW, if i == #A.sky then VH - b[2] else b[3], b[1], 1)
	end
	local space = box(sky, 0, 0, VW, VH, A.space, 1) -- (널뛰기 — 오를수록 짙어진다)
	space.BackgroundTransparency = 1
	local starF, stars = frame(sky, "Stars", VW, VH, 1), {}
	for i = 1, A.starN do
		local s = box(starF, (i * 97 + 31) % VW, (i * 57 + 11) % (VH - 20), 1, 1, LK.string, 1)
		s.BackgroundTransparency = 0.2 + (i % 5) * 0.12
		if i > 24 then
			s.Visible = false -- (아래에서는 스물넷 — 오르면 모두 보인다)
		end
		stars[i] = s
	end
	local yard = frame(parent, "Yard", VW, VH, 2)
	local layers = {}
	for _, key in { "far", "near" } do
		local l = A[key]
		local g = frame(yard, key, VW, VH, 1)
		local tiles = {}
		for k = 1, math.ceil(VW / l.w) + 1 do
			tiles[k] = image(g, "Tile" .. k, l.img, l.w, l.h)
		end
		table.insert(layers, { def = l, tiles = tiles })
	end
	-- 땅: 윗면 두 줄 · 속 · 군데군데 눈
	local ground = frame(yard, "Ground", VW, VH, 2)
	box(ground, 0, G, VW, VH + 60, LK.ground, 2)
	box(ground, 0, G, VW, 2, LK.groundTop, 2)
	box(ground, 0, G + 12, VW, VH + 60, LK.groundDark, 2)
	local snow = frame(yard, "Snow", VW * 3, 4, 3)
	snow.Position = UDim2.fromOffset(0, G - 1)
	for i = 0, 17 do
		box(snow, i * 54 + (i * 23) % 31, 0, 12 + (i * 7) % 15, 1, LK.snow, 3)
		box(snow, i * 54 + (i * 23) % 31 - 2, 1, 18 + (i * 7) % 15, 1, LK.snow, 3)
	end
	return { sky = sky, bands = bands, space = space, stars = stars, yard = yard, layers = layers, snow = snow }
end
local function scrollYard(b, dist: number)
	for _, L in b.layers do
		local l = L.def
		local shift = (dist * l.f) % l.w
		for k, t in L.tiles do
			t.Position = UDim2.fromOffset(math.floor((k - 1) * l.w - shift + 0.5), l.y)
		end
	end
	b.snow.Position = UDim2.fromOffset(-math.floor(dist % 972), G - 1)
end

-- 내 캐릭터(없으면 nil)
local function heroSprite(parent: Instance, z: number?)
	local h = if opts and opts.hero then opts.hero() else nil
	if not h or not h.who then
		return nil
	end
	local sp = Sprite.new(parent, h.who, z or 8)
	if h.look then
		sp:setLook(h.look)
	end
	return sp
end
local function heroSet(sp, clip: string, t: number, x: number, y: number, dir: number, loop: boolean?)
	if not sp then
		return
	end
	if not sp.char.clips[clip] then
		clip = "idle"
	end
	sp:set(clip, Sprite.frameAt(sp.char, clip, math.max(0, t), if loop == false then true else false), x, y, dir)
end

local DRAW = {}

-- ---------- ① 제기차기 ----------
DRAW.jegi = {
	build = function()
		local w = ui.world
		ui.hero = heroSprite(w)
		ui.jegi = prop(w, "jegi", 9)
		ui.shadow = box(w, 0, G, 8, 1, LK.edge, 4)
		ui.pads = {}
		for i, side in { -1, 1 } do -- 발밑의 두 자리(제기가 떨어질 쪽이 밝아진다)
			local p = box(w, VW / 2 + side * Folk.DEF.jegi.side - 8, G + 3, 16, 3, LK.dim, 4)
			ui.pads[i] = p
		end
	end,
	step = function(st, now: number)
		local cx = VW / 2
		local J = Folk.DEF.jegi
		scrollYard(ui.back, 0)
		local x, y = Folk.jegiAt(st)
		if st.pause > 0 then
			x, y = 0, J.foot + 10
		end
		ui.jegi:set("idle", 1, cx + x, G - y - 4, 1)
		ui.jegi.label.ImageColor3 = if st.gold then Color3.fromRGB(255, 214, 120) else Color3.new(1, 1, 1)
		local near = math.clamp(1 - y / 70, 0.2, 1)
		ui.shadow.Position = UDim2.fromOffset(math.floor(cx + x - 5 * near), G)
		ui.shadow.Size = UDim2.fromOffset(math.max(2, math.floor(10 * near)), 1)
		for i, side in { -1, 1 } do
			local on = st.pause <= 0 and st.side == side
			local due = on and st.n - st.f <= 12
			ui.pads[i].BackgroundColor3 = hex(if due then LK.gold elseif on then LK.blue else LK.dim)
			ui.pads[i].BackgroundTransparency = if on then 0 else 0.6
		end
		local kicked = st.legT < 10
		heroSet(ui.hero, if kicked then "jump" else "idle", if kicked then 0.05 else now, cx, G - (if kicked then 2 else 0), if st.leg < 0 then -1 else 1, not kicked)
	end,
	sub = function(st): string
		return if st.combo >= 5 then Format.fill(W.combo, { n = st.combo }) else ""
	end,
	event = function(st, e)
		local x = VW / 2 + st.leg * Folk.DEF.jegi.side
		if e.k == "kick" then
			pop(W[e.a] .. " +" .. e.b, x, G - 34, if e.a == "perf" then LK.gold elseif e.a == "good" then LK.green else LK.blue)
			sfx(if e.a == "perf" then "fk_perf" else "fk_kick")
		elseif e.k == "miss" then
			pop(W.miss, x, G - 30, LK.dim)
			sfx("fk_miss")
		elseif e.k == "drop" then
			pop(W.drop, VW / 2, G - 34, LK.red)
			sfx("fk_drop")
		end
	end,
}

-- ---------- ② 연날리기 ----------
DRAW.kite = {
	build = function()
		local w = ui.world
		ui.hero = heroSprite(w)
		ui.string = box(w, 0, 0, 10, 1, LK.string, 6)
		ui.string.BackgroundTransparency = 0.35
		ui.kite = prop(w, "kite", 9)
		ui.obs, ui.items = {}, {}
	end,
	step = function(st, now: number)
		local K = Folk.DEF.kite
		scrollYard(ui.back, st.dist)
		local hx = 34
		heroSet(ui.hero, "run", st.t * DT * (Folk.kiteSpeed(st.dist) / K.speed.from), hx, G, 1)
		local tilt = math.floor(math.sin(now * 6) * 1.2 + 0.5)
		ui.kite:set("idle", 1, K.x, st.y + tilt, 1)
		ui.kite.label.Visible = not (st.inv > 0 and math.floor(now * 12) % 2 == 0)
		line(ui.string, hx + 6, G - 14, K.x - 2, st.y + 8)
		-- 장애물 · 줍는 것: 표를 그대로 이름표로(지나간 것은 셈이 표에서 뺀다)
		for o, v in ui.obs do
			v.keep = false
		end
		for _, o in st.obs do
			local x = o.x - st.dist
			if x < VW + 40 then
				local v = ui.obs[o]
				if not v then
					v = {}
					if o.k == "cloud" then
						v.sp = prop(ui.world, "cloud", 7)
					elseif o.k == "bird" then
						v.sp = prop(ui.world, "bird", 7)
					elseif o.k == "pole" then
						v.f = frame(ui.world, "Pole", 5, 10, 6)
						box(v.f, 0, 0, 4, G - o.y - 30, "#2a2018", 6)
						box(v.f, 1, 0, 2, G - o.y - 30, "#c08a3c", 6)
						for k = 0, math.floor((G - o.y - 30) / 8) do
							box(v.f, 1, k * 8 + 5, 2, 1, "#8a5e28", 6)
						end
						v.sp = prop(ui.world, "flag", 7)
					else
						v.f = frame(ui.world, "Cord", 3, 10, 6)
						box(v.f, 0, 0, 1, o.h - 24, LK.heart, 6)
						box(v.f, 1, 0, 1, o.h - 24, LK.gold, 6)
						v.sp = prop(ui.world, "silk", 7)
					end
					ui.obs[o] = v
				end
				v.keep = true
				if o.k == "cloud" then
					v.sp:set("idle", 1, x + o.w / 2, o.y + o.h / 2 + 1, 1)
				elseif o.k == "bird" then
					v.sp:set("idle", Sprite.frameAt(v.sp.char, "idle", now + o.w + (o.y % 5) * 0.1), x + o.w / 2, o.y + o.h / 2, 1) -- (그림은 왼쪽을 본다 — 날아오는 쪽)
				elseif o.k == "pole" then
					v.sp:set("idle", 1, x + 7, o.y + 34, 1) -- (그림의 왼쪽 끝 = 깃대 — 아래의 대나무 막대와 이어진다)
					v.f.Position = UDim2.fromOffset(math.floor(x), math.floor(o.y + 32))
				else
					v.sp:set("idle", 1, x + o.w / 2, o.h - 25, 1)
					v.f.Position = UDim2.fromOffset(math.floor(x + o.w / 2 - 1), 0)
				end
			end
		end
		for o, v in ui.obs do
			if not v.keep then
				v.sp:destroy()
				if v.f then
					v.f:Destroy()
				end
				ui.obs[o] = nil
			end
		end
		for _, v in ui.items do
			v.keep = false
		end
		for i, it in st.items do
			local x = it.x - st.dist
			if x < VW + 20 then
				local v = ui.items[it]
				if not v then
					v = { sp = prop(ui.world, it.k, 6) }
					ui.items[it] = v
				end
				v.keep = true
				v.sp:set("idle", 1, x, it.y + math.floor(math.sin(now * 5 + it.x * 0.05) * 1.5 + 0.5), 1)
			end
		end
		for it, v in ui.items do
			if not v.keep then
				v.sp:destroy()
				ui.items[it] = nil
			end
		end
	end,
	sub = function(st): string
		return ("%dm"):format(math.floor(st.dist / Folk.DEF.kite.meter))
	end,
	event = function(st, e)
		local K = Folk.DEF.kite
		if e.k == "coin" then
			sfx("fk_coin")
		elseif e.k == "pouch" then
			pop("+" .. K.pouch.pts, K.x + 10, st.y - 16, LK.gold)
			sfx("fk_pouch")
		elseif e.k == "cut" then
			pop(W.cut, K.x + 14, st.y - 18, LK.red)
			ui.flashT = 0.25
			sfx("fk_cut")
		end
	end,
}

-- ---------- ③ 투호 ----------
DRAW.tuho = {
	build = function()
		local w = ui.world
		ui.hero = heroSprite(w)
		ui.jar = prop(w, "jar", 6)
		ui.arrows = {} -- 날아가는 기울기마다의 그림(하나만 보인다) · "v" = 병에 꽂힌 것(입의 구멍 아래는 잘라 낸다 — 촉이 병 속에 있다)
		local mouth = frame(w, "Mouth", VW, Folk.DEF.tuho.mouthY + 2, 8)
		mouth.ClipsDescendants = true
		for _, k in { "arrow", "arrow_u", "arrow_d", "arrow_dd", "arrow_v" } do
			ui.arrows[k] = prop(if k == "arrow_v" then mouth else w, k, 8)
		end
		ui.flag = prop(w, "flag", 4)
		ui.stuck = {} -- 땅에 떨어진 화살들
		-- 힘 막대(캐릭터 머리 위): 채워지는 줄 · 바람이 없을 때 맞는 자리(금빛 눈금)
		local g = H.gauge
		ui.gauge = frame(w, "Gauge", 64, 8, 9)
		box(ui.gauge, 0, 0, 64, 7, LK.edge, 9)
		ui.gaugeFill = box(ui.gauge, 1, 1, 1, 5, LK.green, 9)
		ui.gaugeMark = box(ui.gauge, 0, -2, 2, 11, LK.gold, 9)
		ui.gaugeLast = box(ui.gauge, 0, 1, 1, 5, LK.string, 9) -- 바로 앞에 던진 힘
		ui.gaugeLast.Visible = false
	end,
	step = function(st, now: number)
		local T = Folk.DEF.tuho
		scrollYard(ui.back, 0)
		if ui.shotSeen ~= st.shot then
			ui.shotSeen = st.shot
			for _, s in ui.stuck do
				s:destroy()
			end
			table.clear(ui.stuck)
		end
		local jx = T.x0 + st.dist
		ui.jar:set("idle", 1, jx, G + 1, 1)
		ui.flag:set("idle", 1, 16, G + 1, if st.wind < 0 then -1 else 1)
		ui.flag.label.Visible = st.shot >= T.wind.from
		heroSet(ui.hero, if st.phase == "fly" and st.pt < 12 then "jump" else "idle", if st.phase == "fly" then 0.05 else now, T.x0 - 12, G, 1, st.phase ~= "fly")
		-- 힘 막대
		ui.gauge.Position = UDim2.fromOffset(T.x0 - 34, G - 46)
		ui.gauge.Visible = st.phase == "aim"
		local p = if st.hold then Folk.tuhoPower(st.ct) else 0
		ui.gaugeFill.Size = UDim2.fromOffset(math.max(1, math.floor(62 * p + 0.5)), 5)
		ui.gaugeFill.BackgroundColor3 = hex(if p > 0.85 then LK.red elseif p > 0.5 then LK.gold else LK.green)
		local want = math.clamp((st.dist - T.reach[1]) / T.reach[2], 0, 1)
		ui.gaugeMark.Position = UDim2.fromOffset(math.floor(1 + 62 * want), -2)
		-- 화살
		local show, ax, ay = "arrow", T.x0 - 6, T.handY - 6
		if st.phase == "fly" then
			local u = math.clamp(st.pt / T.fly, 0, 1)
			local x, y = Folk.tuhoAt(st, u)
			local x2, y2 = Folk.tuhoAt(st, math.min(1, u + 0.03))
			local slope = (y2 - y) / math.max(0.5, x2 - x)
			show = if slope < -0.27 then "arrow_u" elseif slope < 0.27 then "arrow" elseif slope < 1.1 then "arrow_d" else "arrow_dd"
			ax, ay = T.x0 + x, y
		elseif st.phase == "land" then
			if st.kind == "miss" then
				local x, y = Folk.tuhoAt(st, 1)
				local fall = math.min(1, st.pt / 8)
				show, ax, ay = "arrow_dd", T.x0 + x + 4 * fall, y + (G - 10 - y) * fall
			else
				local off = if st.kind == "mouth" then 0 elseif st.off < 0 then -8 else 8
				show, ax, ay = "arrow_v", jx + off, T.mouthY
			end
		end
		for k, sp in ui.arrows do
			if k == show then
				sp:set("idle", 1, ax, ay, 1)
			else
				sp.label.Visible = false
			end
		end
	end,
	sub = function(st): string
		local T = Folk.DEF.tuho
		local a = if st.shot >= T.throws then W.last else Format.fill(W.arrow, { n = math.min(st.shot, T.throws) })
		local b = if st.shot < T.wind.from then "" elseif st.wind == 0 then W.calm else (if st.wind < 0 then "← " else "→ ") .. Format.fill(W.wind, { n = math.floor(math.abs(st.wind) / T.wind.step) })
		return if b == "" then a else a .. " · " .. b
	end,
	event = function(st, e)
		local T = Folk.DEF.tuho
		local jx = T.x0 + st.dist
		if e.k == "throw" then
			ui.gaugeLast.Visible = true
			ui.gaugeLast.Position = UDim2.fromOffset(math.floor(1 + 61 * st.power), 1)
			sfx("fk_throw")
		elseif e.k == "mouth" or e.k == "ear" then
			pop(W[e.k] .. " +" .. e.a, jx, T.mouthY - 26, if e.k == "ear" then LK.blue else LK.gold)
			sfx("fk_in")
		elseif e.k == "miss" then
			pop(W.out2, T.x0 + st.range + st.wind, G - 30, LK.dim)
			sfx("fk_miss")
		end
	end,
}

-- ---------- ④ 널뛰기 ----------
local ARM = 36 -- 널의 가운데에서 끝(사람이 서는 자리)까지
DRAW.neol = {
	build = function()
		local w = ui.world
		ui.plank = prop(w, "plank_t", 5)
		ui.straw = prop(w, "straw", 4)
		ui.hero = heroSprite(w)
		-- 함께 뛰는 사람: 내 직업이 아닌 리븐 · 무니(그림 띠의 「함께 달리는 친구」와 같은 셈)
		local who = if ui.hero and ui.hero.who == "riven" then "mooni" else "riven"
		ui.pal = Sprite.new(w, who, 8)
		ui.items, ui.puffs = {}, {}
		ui.moon = prop(w, "moon", 3)
		for i = 1, 26 do -- 하늘의 구름(높이마다 — 오르며 지나간다)
			local p = prop(w, "puff", 3)
			ui.puffs[i] = { sp = p, x = (i * 113 + 40) % (VW + 40) - 20, y = 150 + i * 96 }
		end
		-- 오른쪽의 높이 줄: 땅에서 달까지
		local b = frame(ui.play, "Height", 6, 120, 12)
		b.Position = UDim2.fromOffset(VW - 14, 30)
		box(b, 0, 0, 4, 120, LK.edge, 12)
		box(b, 1, 1, 2, 118, LK.dim, 12)
		ui.heightTop = box(b, -1, 0, 6, 2, LK.gold, 13)
		ui.heightNow = box(b, -2, 118, 8, 3, LK.heart, 13)
	end,
	step = function(st, now: number)
		local N = Folk.DEF.neol
		local px = VW / 2
		local cam = math.max(0, st.y - 88) -- 카메라가 오른 높이
		ui.camY = cam
		ui.world.Position = UDim2.fromOffset(0, math.floor(cam + 0.5))
		ui.back.yard.Position = UDim2.fromOffset(0, math.floor(cam + 0.5))
		ui.back.bands.Position = UDim2.fromOffset(0, math.floor(cam * 0.3))
		ui.back.space.BackgroundTransparency = 1 - math.clamp(cam / 1400, 0, 1) * 0.92
		local stars = ui.back.stars
		local seen = 24 + math.floor(math.clamp(cam / 1200, 0, 1) * (#stars - 24))
		if ui.starSeen ~= seen then
			ui.starSeen = seen
			for i, s in stars do
				s.Visible = i <= seen
			end
		end
		scrollYard(ui.back, 0)
		-- 널: 내가 공중 = 상대 쪽이 내려가 있다(왼쪽 끝이 아래) · 상대가 공중 = 내 쪽이 아래
		local mineUp = st.phase == "air"
		ui.straw:set("idle", 1, px, G + 1, 1)
		ui.plank:set("idle", 1, px, G - 11, if mineUp then 1 else -1)
		local low, high = G - 8, G - 20
		-- 나
		local hx, hy = px + ARM + st.x, high - st.y
		if st.phase == "air" then
			heroSet(ui.hero, if st.vy > 0 then "jump" else "fall", 0.05, hx, math.min(low, low - st.y), if st.x < -2 then 1 elseif st.x > 2 then -1 else -1, false)
		else
			heroSet(ui.hero, "idle", now, px + ARM + (if st.phase == "land" then st.x else 0), low, -1)
		end
		-- 상대: 내가 널에 있는 동안(rest) 짧게 뛰었다 내려온다
		local ph = 0
		if st.phase == "rest" then
			local u = math.clamp(st.pt / N.rest, 0, 1)
			ph = 4 * 34 * u * (1 - u)
		end
		local pc = ui.pal
		heroSet(pc, if st.phase == "rest" then (if st.pt < N.rest / 2 then "jump" else "fall") else "idle", if st.phase == "rest" then 0.05 else now, px - ARM, (if mineUp then low else (if st.phase == "rest" then high else high)) - ph, 1, st.phase ~= "rest")
		-- 줍는 것
		for _, v in ui.items do
			v.keep = false
		end
		for _, it in st.items do
			local v = ui.items[it]
			if not v then
				v = { sp = prop(ui.world, "coin", 7) }
				ui.items[it] = v
			end
			v.keep = true
			v.sp:set("idle", 1, px + ARM + it.x, low - it.y, 1)
		end
		for it, v in ui.items do
			if not v.keep then
				v.sp:destroy()
				ui.items[it] = nil
			end
		end
		for i, p in ui.puffs do
			p.sp:set("idle", 1, p.x + math.sin(now * 0.3 + i) * 5, G - p.y, 1)
		end
		ui.moon:set("idle", 1, px + ARM, G - N.moon - 40, 1)
		local k = math.clamp(st.y / N.moon, 0, 1)
		ui.heightNow.Position = UDim2.fromOffset(-2, math.floor(117 - 116 * k))
		ui.heightTop.Position = UDim2.fromOffset(-1, math.floor(117 - 116 * math.clamp(st.max / N.moon, 0, 1)))
	end,
	sub = function(st): string
		return Format.fill(W.height, { n = math.floor(math.max(0, if st.phase == "air" then st.y else st.max) / Folk.DEF.neol.meter) })
	end,
	event = function(st, e)
		local x = VW / 2 + ARM
		if e.k == "coin" then
			sfx("fk_coin")
		elseif e.k == "jump" then
			sfx("fk_jump")
		elseif e.k == "perf" or e.k == "good" or e.k == "ok" then
			pop(W[e.k], x, G - 40, if e.k == "perf" then LK.gold elseif e.k == "good" then LK.green else LK.blue)
			sfx(if e.k == "perf" then "fk_perf" else "fk_kick")
		elseif e.k == "weak" or e.k == "off" then
			pop(if e.k == "weak" then W.weak else W.off2, x, G - 40, LK.red)
			sfx("fk_drop")
		elseif e.k == "moon" then
			sfx("fk_moon")
		end
	end,
}

-- ---------- 화면 틀 ----------
local function bigText(text: string, sub: string?, color: Color3?, secs: number?)
	if not ui then
		return
	end
	ui.msg:set(text)
	ui.msgShade:set(text)
	ui.msg:color(color or C.text)
	ui.msgSub:set(sub or "")
	ui.msgUntil = if secs then os.clock() + secs else math.huge
	ui.msgBox.Visible = true
end

local function buildHud()
	if ui.hud then
		ui.hud:Destroy()
	end
	local uw, uh = Stage.uiW, Stage.uiH
	local hud = frame(ui.root, "Hud", uw, uh, 5)
	local sc = Instance.new("UIScale")
	sc.Scale = Stage.uiScale
	sc.Parent = hud
	ui.hud = hud
	-- 누르는 판(화면 가득 — 단추보다 아래): 제기차기 · 널뛰기는 왼쪽 반 · 오른쪽 반
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 1
	tap.Parent = hud
	tap.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			local side = "mid"
			if R and R.def.keys ~= "hold" then
				local at = tap.AbsolutePosition.X + tap.AbsoluteSize.X / 2
				side = if input.Position.X < at then "left" else "right"
			end
			hold(input, true, side)
		end
	end)
	local pad = H.pad
	local left = math.max(pad, Stage.insetLeft + 6)
	local top = pad + Stage.insetTop
	-- 남은 목숨(제기 · 연줄 · 화살 · 널): 작은 네모들
	ui.hearts = {}
	local n = R.def.lives or R.def.throws or 3
	for i = 1, n do
		local e = Ui.box(hud, left + (i - 1) * 12, top + 2, 9, 9, hex(LK.edge))
		e.ZIndex = 3
		local f = Ui.box(e, 1, 1, 7, 7, hex(LK.heart))
		f.ZIndex = 3
		ui.hearts[i] = f
	end
	ui.scoreShade = Ui.text(hud, "", 1, pad + 1, uw, { font = "title", align = "center", color = Color3.fromRGB(20, 16, 30) })
	ui.score = Ui.text(hud, "", 0, pad, uw, { font = "title", align = "center", color = hex(LK.gold) })
	ui.sub = Ui.text(hud, "", 0, pad + TITLE_H + 4, uw, { align = "center", outline = true })
	ui.shown = {}
	local qw = H.quit
	ui.quit = Ui.button(hud, W.quit, uw - pad - qw, top, qw, function()
		FolkView.quit()
	end, { h = M.button })
	ui.quit.frame.ZIndex = 4
	ui.quit.frame.Name = "FolkQuit"
	-- 하는 법(처음 몇 초): 폰 = 손가락의 말 · PC = 키의 이름
	local touch = opts and opts.touch and opts.touch()
	local tip = if touch then W.tipTouch[R.game] else Format.fill(W.tip[R.game], { key = if opts and opts.keyName then opts.keyName() else "Space" })
	ui.tip = Ui.text(hud, tip, 0, uh - pad - M.small - 6, uw, { align = "center", outline = true })
	local mw = math.min(uw - 20, 420)
	local msgBox = Ui.group(hud, math.floor((uw - mw) / 2), math.floor(uh * 0.3), mw, 60, "Msg")
	msgBox.ZIndex = 4
	msgBox.Visible = false
	ui.msgBox = msgBox
	ui.msgShade = Ui.text(msgBox, "", 1, 1, mw, { font = "title", align = "center", color = Color3.fromRGB(20, 16, 30) })
	ui.msg = Ui.text(msgBox, "", 0, 0, mw, { font = "title", align = "center" })
	ui.msgSub = Ui.text(msgBox, "", 0, TITLE_H + 8, mw, { font = "body", align = "center", outline = true })
	ui.msgUntil = 0
	-- 떠오르는 글의 자리(넷까지 돌려 쓴다)
	ui.popText = {}
	for i = 1, 4 do
		local g = Ui.group(hud, 0, 0, 160, 14, "Pop" .. i)
		g.ZIndex = 3
		g.Visible = false
		ui.popText[i] = { f = g, t = Ui.text(g, "", 0, 0, 160, { align = "center", outline = true }) }
	end
	ui.result = nil
	if R and (R.res or R.err) and R.phase == "result" then
		FolkView.drawResult()
	end
end

-- 결과판: 놀이의 이름 · 점수 · 엽전 · 내 최고 · 오늘 · 한 줄 · 「한 번 더」 · 「나가기」
function FolkView.drawResult()
	if not ui or not R then
		return
	end
	if ui.result then
		ui.result:Destroy()
	end
	local E = H.result
	local res = R.res
	local rows, notes = {}, {}
	if res then
		table.insert(rows, { W.rScore, Format.fill(W.score, { n = res.score }), hex(LK.gold) })
		table.insert(rows, { W.rCoin, if (res.coin or 0) > 0 then "+" .. res.coin else "-", if (res.coin or 0) > 0 then hex(LK.green) else C.dim })
		table.insert(rows, { W.rBest, Format.fill(W.score, { n = res.best or 0 }), C.text })
		table.insert(rows, { W.rToday, ("%d/%d"):format(res.today or 0, res.daily or D.daily), C.text })
		if res.newBest then
			table.insert(notes, { W.newBest, hex(LK.gold) })
		end
		if res.cut == "short" then
			table.insert(notes, { Format.fill(W.short, { n = D.minT }), C.dim })
		elseif res.cut == "capped" then
			table.insert(notes, { Format.fill(W.capped, { n = res.daily or D.daily }), C.dim })
		elseif res.cut == "full" then
			table.insert(notes, { W.full, hex(LK.red) })
		end
		if res.board then
			table.insert(notes, { Format.fill(W.boardAt, { n = res.board }), hex(LK.gold) })
		end
	elseif R.err then
		table.insert(notes, { R.err, hex(LK.red) })
	end
	local uw, uh = Stage.uiW, Stage.uiH
	local w = E.w
	local h = E.pad * 2 + M.body + 8 + #rows * E.row + 4 + #notes * (M.small + 4) + 6 + M.button
	local panel = Ui.panel(ui.hud, math.floor((uw - w) / 2), math.max(4, math.floor((uh - h) / 2)), w, h)
	panel.ZIndex = 6
	panel.Name = "Result"
	ui.result = panel
	local y = E.pad
	Ui.text(panel, Format.fill(W.result, { name = R.def.name }), 0, y, w, { font = "body", align = "center", color = hex(LK.gold) })
	y += M.body + 8
	for _, r in rows do
		Ui.text(panel, r[1], E.pad, y, 120, { color = C.dim })
		Ui.text(panel, r[2], w - E.pad - 150, y, 150, { align = "right", color = r[3] })
		y += E.row
	end
	y += 4
	for _, n in notes do
		Ui.text(panel, n[1], E.pad, y, w - E.pad * 2, { align = "center", color = n[2] })
		y += M.small + 4
	end
	y += 6
	local bw = math.floor((w - E.pad * 2 - 8) / 2)
	local again = Ui.button(panel, W.again, E.pad, y, bw, function()
		FolkView.again()
	end, { main = true })
	again.frame.Name = "FolkAgain"
	local out = Ui.button(panel, W.out, E.pad + bw + 8, y, bw, function()
		FolkView.close()
	end)
	out.frame.Name = "FolkOut"
	ui.quit.frame.Visible = false
	ui.tip:show(false)
end

-- ---------- 판 열기 · 닫기 ----------
function FolkView.close()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	if ui then
		ui.root:Destroy()
	end
	ui, R = nil, nil
	if opts and opts.closed then
		opts.closed()
	end
end

function FolkView.open(game: string, id: number, seed: number)
	if ui then
		FolkView.close()
	end
	if opts and opts.closeWins then
		opts.closeWins()
	end
	R = { game = game, def = Folk.DEF[game], id = id, seed = seed, st = Folk.new(game, seed), phase = "ready", readyT = D.ready, acc = 0, log = {}, pending = {}, holds = {}, runT = 0, endT = 0, mem = {} }
	R.st.ev = {}
	local root = Instance.new("Frame")
	root.Name = "LuneFolk"
	root.BackgroundColor3 = hex(A.sky[1][1])
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = FolkView.Z
	root.Active = true
	root.Parent = Stage.view and Stage.view.Parent
	ui = { root = root, pops = {}, flashT = 0, camY = 0 }
	local play = frame(root, "Play", VW, VH, 1)
	play.BackgroundTransparency = 0
	play.BackgroundColor3 = hex(A.sky[1][1])
	play.ClipsDescendants = true
	play.Position = UDim2.fromOffset(-(Stage.cutPxX or 0), -(Stage.cutPxY or 0))
	local ps = Instance.new("UIScale")
	ps.Scale = Stage.scale * ZOOM
	ps.Parent = play
	ui.play, ui.playScale = play, ps
	ui.back = buildYard(play)
	ui.world = frame(play, "World", 1, 1, 4)
	local flash = box(play, 0, 0, VW, VH, LK.red, 14)
	flash.BackgroundTransparency = 1
	ui.flash = flash
	DRAW[game].build()
	buildHud()
	bigText(W.ready, R.def.name, C.text, nil)
	sfx("rc_ready") -- (준비 · 시작 · 최고 기록의 소리는 눈길 질주와 같다)
	table.insert(conns, UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local side = sideOf(input.KeyCode)
		if side then
			hold(input.KeyCode, true, side)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		hold(if input.UserInputType == Enum.UserInputType.Keyboard then input.KeyCode else input, false)
	end))
end

-- 서버에 판을 연다 → 열면 판을 띄운다. 돌려주는 것 = 서버의 대답(창이 글을 적는다)
function FolkView.begin(game: string)
	if not opts or not opts.invoke then
		return nil
	end
	local res = opts.invoke("start", game)
	if res and res.ok and typeof(res.seed) == "number" then
		FolkView.open(res.game or game, res.id, res.seed)
	end
	return res
end
function FolkView.again()
	local game = R and R.game
	if not game then
		return
	end
	local res = FolkView.begin(game)
	if res and not res.ok and res.msg and ui and R then
		R.res, R.err = nil, res.msg
		FolkView.drawResult()
	end
end

local function send()
	if not R or R.phase == "send" or R.phase == "result" then
		return
	end
	R.phase = "send"
	R.holds = {}
	local mine = R
	task.spawn(function()
		local res = opts and opts.invoke and opts.invoke("end", { id = mine.id, n = mine.st.t, log = mine.log })
		if R ~= mine then
			return
		end
		if res and res.ok and res.res then
			mine.res = res.res
			if res.res.newBest then
				sfx("rc_newbest")
			end
		else
			mine.err = (res and res.msg) or W.lost
		end
		mine.phase = "result"
		if opts and opts.after and res and res.view then
			opts.after(res.view)
		end
	end)
end

function FolkView.quit()
	if not R or R.phase == "ready" then
		FolkView.close() -- (아직 시작하지 않았다 — 판을 버린다)
		return
	end
	if R.phase == "run" then
		bigText(W.quitDone, nil, C.text, 1.0)
		R.endT = 0.6
		send()
	end
end

-- ---------- 매 장면 ----------
function FolkView.update(dt: number)
	if not ui or not R then
		return
	end
	local now = os.clock()
	local st = R.st
	local draw = DRAW[R.game]
	if R.phase == "ready" then
		R.readyT -= dt
		if R.readyT <= 0 then
			R.phase = "run"
			R.acc = 0
			bigText(W.go, nil, hex(LK.gold), 0.7)
			sfx("rc_go")
		end
	elseif R.phase == "run" then
		R.acc += dt
		local steps = 0
		while R.acc >= DT and steps < 6 and not st.over do
			if FolkView.pilot then
				for _, code in FolkView.pilot(st, R.mem) do
					table.insert(R.pending, code)
				end
			end
			local codes = R.pending
			R.pending = {}
			if #R.log + #codes > Folk.MAX_LOG then
				codes = {} -- (서버가 받는 기록의 길이를 넘었다 — 1초에 25번 넘게 내내 누른 판: 그 뒤의 누름만 받지 않는다. 넘긴 기록은 판이 통째로 버려진다)
			end
			for _, code in codes do
				table.insert(R.log, Folk.encode(st.t, code))
			end
			Folk.tick(st, codes)
			R.acc -= DT
			steps += 1
		end
		if steps >= 6 then
			R.acc = 0 -- (화면이 많이 밀렸다 — 그만큼은 늦게 논다. 서버는 진짜 시간보다 긴 판만 막는다)
		end
		R.runT += dt
		if st.over then
			local good = st.over == "moon" or st.over == "done"
			bigText(if st.over == "moon" then W.moon elseif st.over == "limit" then W.limit else W.over, nil, hex(if good then LK.gold else LK.red), 1.3)
			if not good then
				sfx("gameover")
			end
			R.endT = 1.2
			send()
		end
	end
	if R.phase == "send" or R.phase == "result" then
		R.endT -= dt
		if R.phase == "result" and R.endT <= 0 and not ui.result then
			ui.msgBox.Visible = false
			FolkView.drawResult()
		elseif R.phase == "send" and R.endT <= -0.3 then
			bigText(W.saving, nil, C.dim, nil)
		end
	end
	for _, e in st.ev do
		draw.event(st, e)
	end
	table.clear(st.ev)
	draw.step(st, now)
	-- 맞음의 번쩍
	ui.flashT = math.max(0, ui.flashT - dt)
	ui.flash.BackgroundTransparency = 1 - math.min(1, ui.flashT / 0.25) * 0.4
	-- 떠오르는 글(세계의 점 → 화면 틀의 점)
	local k = Stage.scale * ZOOM / Stage.uiScale
	while #ui.pops > #ui.popText do
		table.remove(ui.pops, 1)
	end
	for i = #ui.pops, 1, -1 do
		ui.pops[i].t += dt
		if ui.pops[i].t > 0.8 then
			table.remove(ui.pops, i)
		end
	end
	for i, slot in ui.popText do
		local p = ui.pops[i]
		slot.f.Visible = p ~= nil
		if p then
			if slot.text ~= p.text then
				slot.text = p.text
				slot.t:set(p.text)
			end
			slot.t:color(hex(p.color))
			local sx = p.x * k - (Stage.cutX or 0)
			local sy = (p.y + (ui.camY or 0) - p.t * 16) * k - (Stage.cutY or 0)
			slot.f.Position = UDim2.fromOffset(math.floor(math.clamp(sx - 80, 0, math.max(0, Stage.uiW - 160))), math.floor(sy))
		end
	end
	-- 화면 틀: 목숨 · 점수 · 한 줄
	for i, f in ui.hearts do
		f.BackgroundColor3 = hex(if i <= st.lives then LK.heart else LK.heartOff)
	end
	local score = Folk.score(st)
	if ui.shown.score ~= score then
		ui.shown.score = score
		local text = Format.fill(W.score, { n = score })
		ui.score:set(text)
		ui.scoreShade:set(text)
	end
	local sub = draw.sub(st)
	if ui.shown.sub ~= sub then
		ui.shown.sub = sub
		ui.sub:set(sub)
	end
	if not ui.result then
		ui.tip:show(R.phase == "ready" or (R.phase == "run" and R.runT < H.tip))
	end
	if ui.msgBox.Visible and now > ui.msgUntil then
		ui.msgBox.Visible = false
	end
end

function FolkView.init(options)
	opts = options
	Stage.onResize(function()
		if ui then
			ui.playScale.Scale = Stage.scale * ZOOM
			ui.play.Position = UDim2.fromOffset(-(Stage.cutPxX or 0), -(Stage.cutPxY or 0))
			buildHud()
		end
	end)
end

return FolkView
