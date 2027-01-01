-- 민속놀이의 화면 — 제기차기 · 연날리기 · 투호(2026-12-23 S846 「설날 대축제」 · 공방 js/lune/design/seol.js SEOL.folk).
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
local KitArt = require(script.Parent.kitArt) -- 설날 놀이의 그림 조각(2026-12-30 S916)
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
local G = D.ground -- 지금 놀이의 땅의 윗줄(놀이마다 배경 그림의 땅이 다르다 — FolkView.open이 맞춘다: 2026-12-30 S916)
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

-- ---------- 배경(2026-12-30 S916 — 놀이마다 제 그림 한 장: 제기차기 = 설날 아침의 마당 · 투호 = 궁궐 뒤뜰 · 연날리기 = 하늘 + 지나가는 마을) ----------
local function buildBack(parent: Instance, game: string)
	local b = { town = nil :: any }
	local back = frame(parent, "Back", VW, VH, 1)
	KitArt.image(back, "Scene", A.back[game], 0, 0, VW, VH, 1)
	if game == "kite" then
		-- 지나가는 마을: 조각들이 하늘보다 빠르게(f) 흐른다 · 맨 앞은 눈밭(내 캐릭터가 달린다)
		local T = A.town
		local layer = frame(parent, "Town", VW, VH, 2)
		local cells = {}
		local span = 0
		for i, id in T.list do
			local w = (KitArt.size(id))
			local it = KitArt.new(layer, id, 1)
			it.color(hex(T.tint))
			cells[i] = { it = it, id = id, x = span, w = w }
			span += w + T.gap[(i - 1) % #T.gap + 1]
		end
		local g = frame(parent, "Field", VW, VH, 3)
		local tiles = {}
		local tw = (KitArt.size("field"))
		for k = 1, math.ceil(VW / tw) + 1 do
			tiles[k] = KitArt.new(g, "field", 1)
		end
		b.town = { cells = cells, span = span, tiles = tiles, tw = tw, base = T.base, f = T.f }
	end
	return b
end
local function scrollBack(b, dist: number)
	local t = b.town
	if not t then
		return
	end
	local off = dist * t.f
	for _, c in t.cells do
		local x = (c.x - off) % t.span
		if x > t.span - c.w then
			x -= t.span -- (왼쪽 끝에 걸친 조각)
		end
		if x < VW then
			c.it.set(c.id, x, t.base - select(2, KitArt.size(c.id)), "tl")
		else
			c.it.hide()
		end
	end
	local gx = dist % t.tw
	for k, it in t.tiles do
		it.set("field", (k - 1) * t.tw - gx, G - 2, "tl")
	end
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

-- ---------- 번쩍임 · 종이 꽃가루(세계의 점) ----------
--  번쩍임 = 세 장(hit0 → hit1 → hit2)이 0.24초 · 꽃가루 = 색종이 조각이 튀어 올랐다 떨어진다
local BITS = { "#E5534B", "#F2C44C", "#4C9A5E", "#4C7FD0", "#F3EEDD" }
local function spark(x: number, y: number, big: boolean?)
	if not ui then
		return
	end
	table.insert(ui.sparks, { it = KitArt.new(ui.world, "hit0", 12), x = x, y = y, t = 0, big = big })
end
local function confetti(x: number, y: number, n: number)
	if not ui then
		return
	end
	for i = 1, n do
		local a = (i * 2.399) % 6.283
		local v = 46 + (i * 37) % 50
		local b = box(ui.world, 0, 0, 2, if i % 3 == 0 then 1 else 2, BITS[(i - 1) % #BITS + 1], 13)
		table.insert(ui.bits, { b = b, x = x, y = y, vx = math.cos(a) * v, vy = -math.abs(math.sin(a)) * v - 40, t = 0 })
	end
end
local function stepBits(dt: number)
	for i = #ui.sparks, 1, -1 do
		local s = ui.sparks[i]
		s.t += dt
		if s.t >= 0.24 then
			s.it.destroy()
			table.remove(ui.sparks, i)
		else
			s.it.set("hit" .. math.floor(s.t / 0.08), s.x, s.y, "c")
			if not s.big then
				s.it.fade(0.1)
			end
		end
	end
	for i = #ui.bits, 1, -1 do
		local b = ui.bits[i]
		b.t += dt
		b.vy += 190 * dt
		b.x += b.vx * dt
		b.y += b.vy * dt
		if b.t > 1.1 then
			b.b:Destroy()
			table.remove(ui.bits, i)
		else
			b.b.Position = UDim2.fromOffset(math.floor(b.x), math.floor(b.y))
			b.b.BackgroundTransparency = math.clamp((b.t - 0.7) / 0.4, 0, 1)
		end
	end
end

local DRAW = {}

-- ---------- ① 제기차기 ----------
--  발마다 과녁(동그라미) — 제기가 떨어질 쪽만 켜진다. 바깥 고리가 줄어들어 과녁에 딱 맞는 순간이 누를 때:
--   고리의 색 = 지금 누르면 무엇인가(흰빛 = 아직 · 파랑 = 아슬아슬 · 초록 = 좋다 · 금 = 딱 맞다 — sim Folk.jegiNow와 같은 셈)
local RING = { perf = LK.gold, good = LK.green, ok = LK.blue }
DRAW.jegi = {
	build = function()
		local w = ui.world
		local J = Folk.DEF.jegi
		ui.shadow = box(w, 0, G, 8, 1, LK.edge, 4)
		ui.shadow.BackgroundTransparency = 0.4
		ui.hero = heroSprite(w, 6)
		ui.spots, ui.keys = {}, {}
		for i, side in { -1, 1 } do
			ui.spots[i] = KitArt.new(w, "spot0", 7)
			ui.keys[i] = KitArt.new(w, if side < 0 then "key_l" else "key_r", 7)
			ui.keys[i].set(if side < 0 then "key_l" else "key_r", VW / 2 + side * J.side, G + 11, "c")
		end
		ui.ring = KitArt.new(w, "ring11", 10)
		ui.jegi = KitArt.new(w, "jegi0", 9)
	end,
	step = function(st, now: number)
		local cx = VW / 2
		local J = Folk.DEF.jegi
		local x, y = Folk.jegiAt(st)
		if st.pause > 0 then
			x, y = 0, 64
		end
		-- 제기: 오를 때는 깃이 모이고 내려올 때는 좌우로 살랑인다
		local u = st.f / st.n
		local fr = if st.pause > 0 or u < 0.35 then "jegi0" else (if math.floor(now * 9) % 2 == 0 then "jegi1" else "jegi2")
		ui.jegi.set(fr, cx + x, G - y + 7, "b")
		ui.jegi.color(if st.gold then Color3.fromRGB(255, 226, 140) else Color3.new(1, 1, 1))
		local near = math.clamp(1 - y / 90, 0.2, 1)
		ui.shadow.Position = UDim2.fromOffset(math.floor(cx + x - 6 * near), G)
		ui.shadow.Size = UDim2.fromOffset(math.max(3, math.floor(12 * near)), 1)
		local ring = Folk.jegiRing(st)
		local kind = Folk.jegiNow(st)
		for i, side in { -1, 1 } do
			local on = st.pause <= 0 and st.side == side
			local tx, ty = cx + side * J.side, G - J.foot
			ui.spots[i].set(if on then "spot1" else "spot0", tx, ty, "c")
			ui.spots[i].color(hex(if on and kind then RING[kind] else "#EFE6CF"))
			ui.spots[i].fade(if on then 0 else 0.55)
			ui.keys[i].fade(if on then 0 else 0.6)
			ui.keys[i].color(hex(if on and kind then RING[kind] else "#EFE6CF"))
			if on then
				if ring and ring > -0.25 then
					ui.ring.set("ring" .. math.clamp(math.floor(math.max(0, ring) * 11 + 0.5), 0, 11), tx, ty, "c")
					ui.ring.color(if kind then hex(RING[kind]) else hex("#F3EEDD"))
				else
					ui.ring.hide()
				end
			end
		end
		if st.pause > 0 then
			ui.ring.hide()
		end
		local kicked = st.legT < 12
		heroSet(ui.hero, if kicked then "jump" else "idle", if kicked then 0.05 else now, cx, G - (if kicked then 3 else 0), if st.leg < 0 then -1 else 1, not kicked)
	end,
	sub = function(st): string
		return if st.combo >= 5 then Format.fill(W.combo, { n = st.combo }) else ""
	end,
	event = function(st, e)
		local J = Folk.DEF.jegi
		local x = VW / 2 + st.leg * J.side
		if e.k == "kick" then
			pop(W[e.a] .. " +" .. e.b, x, G - 40, if e.a == "perf" then LK.gold elseif e.a == "good" then LK.green else LK.blue)
			spark(x, G - J.foot, e.a == "perf")
			if st.combo > 0 and st.combo % J.pts.comboEvery == 0 then
				confetti(VW / 2, G - 60, 18)
			end
			sfx(if e.a == "perf" then "fk_perf" else "fk_kick")
		elseif e.k == "miss" then
			pop(W.miss, x, G - 36, LK.dim)
			sfx("fk_miss")
		elseif e.k == "drop" then
			pop(W.drop, VW / 2, G - 40, LK.red)
			ui.flashT = 0.2
			sfx("fk_drop")
		end
	end,
}

-- ---------- ② 연날리기 ----------
--  맞는 자리 = 보이는 연의 몸통(꼬리는 아니다) · 까치 떼는 들어오기 전에 화면 오른쪽 끝에 느낌표가 뜬다(그 높이에)
DRAW.kite = {
	build = function()
		local w = ui.world
		ui.hero = heroSprite(w)
		ui.string = box(w, 0, 0, 10, 1, LK.string, 6)
		ui.string.BackgroundTransparency = 0.25
		ui.kite = prop(w, "kite", 9)
		ui.obs, ui.items, ui.warns = {}, {}, {}
		for i = 1, 4 do
			ui.warns[i] = KitArt.new(w, "warn", 11)
		end
	end,
	step = function(st, now: number)
		local K = Folk.DEF.kite
		scrollBack(ui.back, st.dist)
		local hx = 34
		heroSet(ui.hero, "run", st.t * DT * (Folk.kiteSpeed(st.dist) / K.speed.from), hx, G, 1)
		ui.kite:set("idle", 1, K.x, st.y + 2, 1)
		ui.kite.label.Visible = not (st.inv > 0 and math.floor(now * 6) % 2 == 0)
		line(ui.string, hx + 6, G - 14, K.x - 1, st.y + 9)
		-- 장애물 · 줍는 것: 표를 그대로 이름표로(지나간 것은 셈이 표에서 뺀다)
		for _, v in ui.obs do
			v.keep = false
		end
		local wn = 0
		for _, o in st.obs do
			local x = o.x - st.dist
			if o.k == "bird" and x >= VW - 4 and wn < #ui.warns then -- 곧 들어올 까치
				local v = Folk.kiteSpeed(st.dist) + (o.v or 0)
				if (x - VW) / v <= K.warn then
					wn += 1
					ui.warns[wn].set("warn", VW - 12, o.y + o.h / 2, "c")
					ui.warns[wn].fade(if math.floor(now * 5) % 2 == 0 then 0 else 0.35)
				end
			end
			if x < VW + 40 then
				local v = ui.obs[o]
				if not v then
					v = {}
					if o.k == "cloud" then
						v.sp = prop(ui.world, "cloud", 7)
					elseif o.k == "bird" then
						v.sp = prop(ui.world, "bird", 7)
					elseif o.k == "pole" then
						v.f = frame(ui.world, "Pole", 6, 10, 6)
						box(v.f, 0, 0, 6, G - o.y - 30, "#2a2018", 6)
						box(v.f, 1, 0, 4, G - o.y - 30, "#c08a3c", 6)
						box(v.f, 1, 0, 1, G - o.y - 30, "#e0b060", 6)
						for k = 0, math.floor((G - o.y - 30) / 8) do
							box(v.f, 1, k * 8 + 5, 4, 1, "#8a5e28", 6)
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
					v.sp:set("idle", 1, x + o.w / 2, o.y + o.h / 2 + math.floor(math.sin(now * 2 + o.w) + 0.5), 1)
				elseif o.k == "bird" then
					v.sp:set("idle", Sprite.frameAt(v.sp.char, "idle", now + o.w + (o.y % 5) * 0.1), x + o.w / 2, o.y + o.h / 2, 1) -- (그림은 왼쪽을 본다 — 날아오는 쪽)
				elseif o.k == "pole" then
					v.sp:set("idle", 1, x + 8, o.y + 34, 1) -- (그림의 왼쪽 끝 = 깃대 — 아래의 대나무 막대와 이어진다)
					v.f.Position = UDim2.fromOffset(math.floor(x), math.floor(o.y + 32))
				else
					v.sp:set("idle", 1, x + o.w / 2, o.h - 25, 1)
					v.f.Position = UDim2.fromOffset(math.floor(x + o.w / 2 - 1), 0)
				end
			end
		end
		for i = wn + 1, #ui.warns do
			ui.warns[i].hide()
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
		for _, it in st.items do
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
			spark(K.x + 4, st.y, false)
			sfx("fk_coin")
		elseif e.k == "pouch" then
			pop("+" .. K.pouch.pts, K.x + 10, st.y - 18, LK.gold)
			confetti(K.x + 4, st.y, 14)
			sfx("fk_pouch")
		elseif e.k == "cut" then
			pop(W.cut, K.x + 14, st.y - 20, LK.red)
			ui.flashT = 0.25
			sfx("fk_cut")
		end
	end,
}

-- ---------- ③ 투호 ----------
--  누르고 있으면 날아갈 길(점들)과 떨어질 자리(굵은 화살표)가 앞뒤로 움직인다 — 떼면 그 자리에 떨어진다. 항아리는 화살이 나는 동안에도 쉬지 않고 오간다: 떨어질 때 항아리가 올 자리에 맞춰 뗀다.
--   (2026-12-31 S927 사용자 "투호는 너무 쉽잖아  항아리가 계속 움직여야지": 「지금 떼면 들어간다」를 알려 주던 화살표의 색을 없앴다)
local PATH = 13
DRAW.tuho = {
	build = function()
		local w = ui.world
		ui.hero = heroSprite(w)
		ui.jar = prop(w, "jar", 6)
		ui.arrows = {} -- 날아가는 기울기마다의 그림(하나만 보인다) · "v" = 항아리에 꽂힌 것(입의 구멍 아래는 잘라 낸다 — 촉이 항아리 속에 있다)
		local mouth = frame(w, "Mouth", VW, Folk.DEF.tuho.mouthY + 2, 8)
		mouth.ClipsDescendants = true
		for _, k in { "arrow", "arrow_u", "arrow_d", "arrow_dd", "arrow_v" } do
			ui.arrows[k] = prop(if k == "arrow_v" then mouth else w, k, 8)
		end
		ui.path = {}
		for i = 1, PATH do
			local dot = box(w, 0, 0, 4, 4, LK.edge, 7) -- (밝은 하늘 위에서도 보이게 짙은 테두리)
			ui.path[i] = { f = dot, core = box(dot, 1, 1, 2, 2, "#F3EEDD", 8) }
		end
		ui.mark = KitArt.new(w, "mark", 10)
		ui.hand = KitArt.new(w, "hand", 10)
	end,
	step = function(st, now: number)
		local T = Folk.DEF.tuho
		local jx = T.x0 + st.dist
		ui.jar:set("idle", 1, jx, G + 1, 1)
		heroSet(ui.hero, if st.phase == "fly" and st.pt < 12 then "jump" else "idle", if st.phase == "fly" then 0.05 else now, T.x0 - 12, G, 1, st.phase ~= "fly")
		-- 날아갈 길 · 떨어질 자리
		local aim = st.phase == "aim" and st.hold
		for _, p in ui.path do
			p.f.Visible = aim
		end
		if aim then
			local land = Folk.tuhoLand(st)
			local col = hex(LK.gold)
			for i, p in ui.path do
				local x, y = Folk.tuhoAt(st, i / (PATH + 1), land)
				p.f.Position = UDim2.fromOffset(math.floor(T.x0 + x) - 1, math.floor(y) - 1)
				p.core.BackgroundColor3 = col
			end
			ui.mark.set("mark", T.x0 + land, T.mouthY - 6 + (if math.floor(now * 6) % 2 == 0 then 0 else 1), "b")
			ui.mark.color(col)
			ui.hand.hide()
		else
			ui.mark.hide()
			if st.phase == "aim" then -- 아직 누르지 않았다: 항아리 위에 손가락
				ui.hand.set("hand", jx, T.mouthY - 8 + math.floor(math.sin(now * 5) * 2 + 0.5), "b")
			else
				ui.hand.hide()
			end
		end
		-- 화살
		local show, ax, ay = "arrow_u", T.x0 - 4, T.handY - 6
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
		return if st.shot >= T.throws then W.last else Format.fill(W.arrow, { n = math.min(st.shot, T.throws) })
	end,
	event = function(st, e)
		local T = Folk.DEF.tuho
		local jx = T.x0 + st.dist
		if e.k == "throw" then
			sfx("fk_throw")
		elseif e.k == "mouth" or e.k == "ear" then
			pop(W[e.k] .. " +" .. e.a, jx, T.mouthY - 26, if e.k == "ear" then LK.blue else LK.gold)
			spark(jx + (if e.k == "mouth" then 0 elseif st.off < 0 then -8 else 8), T.mouthY, e.k == "mouth")
			if e.k == "mouth" then
				confetti(jx, T.mouthY - 4, if st.streak >= 3 then 20 else 10)
			end
			sfx("fk_in")
		elseif e.k == "miss" then
			pop(W.out2, T.x0 + st.range, G - 36, LK.dim)
			sfx("fk_miss")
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
	-- 누르는 판(화면 가득 — 단추보다 아래): 제기차기는 왼쪽 반 · 오른쪽 반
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
	-- 남은 목숨: 놀이마다 제 그림(제기 = 빨간 심장 · 연 = 얼레 · 투호 = 화살 — 2026-12-30 S916: 전에는 작은 네모)
	ui.hearts = {}
	local n = R.def.lives or R.def.throws or 3
	local icon = D.hud.life[R.game]
	local iw = (KitArt.size(icon))
	for i = 1, n do
		local e = KitArt.new(hud, icon, 3)
		e.set(icon, left + (i - 1) * (iw + 2), top, "tl")
		ui.hearts[i] = e
	end
	-- (밝은 아침 하늘 위에서도 읽히게 점수 뒤에 짙은 판 — 2026-12-30 S916)
	local plate = Ui.box(hud, math.floor(uw / 2) - 78, pad - 5, 156, TITLE_H + M.small + 14, Color3.fromRGB(20, 16, 30), 0.42)
	plate.ZIndex = 1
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
	ui.tip = Ui.text(hud, tip, 0, pad + TITLE_H + 26, uw, { align = "center", outline = true }) -- (위에 — 아래에 두면 제기차기의 발밑 단추와 겹쳤다: 2026-12-30 S916)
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
	local again
	again = Ui.button(panel, W.again, E.pad, y, bw, function()
		again:setEnabled(false) -- (대답이 올 때까지 — 두 번 누르지 않게: 2027-01-02 S945)
		FolkView.again()
		if again.frame.Parent then
			again:setEnabled(true)
		end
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
local WAIT, asked = 10, nil :: number? -- 판을 여는 중이면 물은 때(아래 FolkView.begin)
function FolkView.close()
	asked = nil -- (여는 중에 닫았다 — 창의 「시작」을 바로 받는다. 서버는 같은 판을 준다: 2027-01-02 S946)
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
	G = Folk.DEF[game].ground or D.ground
	R = { game = game, def = Folk.DEF[game], id = id, seed = seed, st = Folk.new(game, seed), phase = "ready", readyT = D.ready, acc = 0, log = {}, pending = {}, holds = {}, runT = 0, endT = 0, mem = {} }
	R.st.ev = {}
	local root = Instance.new("Frame")
	root.Name = "LuneFolk"
	root.BackgroundColor3 = hex("#8FA6D6")
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = FolkView.Z
	root.Active = true
	root.Parent = Stage.view and Stage.view.Parent
	ui = { root = root, pops = {}, flashT = 0, camY = 0, sparks = {}, bits = {} }
	local play = frame(root, "Play", VW, VH, 1)
	play.BackgroundTransparency = 0
	play.BackgroundColor3 = hex("#8FA6D6")
	play.ClipsDescendants = true
	play.Position = UDim2.fromOffset(-(Stage.cutPxX or 0), -(Stage.cutPxY or 0))
	local ps = Instance.new("UIScale")
	ps.Scale = Stage.scale * ZOOM
	ps.Parent = play
	ui.play, ui.playScale = play, ps
	ui.back = buildBack(play, game)
	ui.world = frame(play, "World", 1, 1, 4)
	local flash = box(play, 0, 0, VW, VH, LK.red, 14)
	flash.BackgroundTransparency = 1
	ui.flash = flash
	DRAW[game].build()
	buildHud()
	bigText(W.ready, R.def.name, C.text, nil)
	sfx("rc_ready") -- (준비 · 시작 · 최고 기록의 소리는 눈길 질주와 같다)
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		-- (← →는 로블록스 기본 조작이 먼저 가져가 늘 「처리됨」으로 온다 — 그 표시를 보지 않고, 글자를 치는 중에만 받지 않는다(input.luau와 같게): 2026-12-30 S921)
		if input.UserInputType ~= Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox() then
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
--  from = 「한 번 더」를 누른 판: 대답이 오기 전에 그 판을 닫았으면 새 판을 띄우지 않는다(2026-12-30 S921)
--  여는 중에 또 누른 것은 모르는 체한다(2027-01-02 S945 — 디스코드 제보 「투호 278점 · 기록을 보내지 못했다」): 대답이 오기 전에 「한 번 더」를 두 번 누르면 서버는 판을 둘 열어 뒤의 것만 기억하고
--   화면은 먼저 온 판을 놀아, 끝낸 기록이 반드시 버려졌다. (WAIT초 넘게 대답이 없으면 다시 누를 수 있다)
function FolkView.begin(game: string, from: any?)
	if not opts or not opts.invoke then
		return nil
	end
	if asked and os.clock() - asked < WAIT then
		return { ok = true, busy = true }
	end
	local mine = os.clock()
	asked = mine
	local res = opts.invoke("start", game)
	if asked == mine then
		asked = nil
	end
	if from and R ~= from then
		return nil
	end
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
	local res = FolkView.begin(game, R)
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
	-- 뗀 소식이 오지 않은 손가락(누른 채 Roblox 메뉴를 열었다)은 놓은 것으로 — 그대로 두면 그 판 내내 누름이 먹지 않는다(2026-12-31 S922)
	for src in table.clone(R.holds) do
		if typeof(src) == "Instance" and (src.UserInputState == Enum.UserInputState.End or src.UserInputState == Enum.UserInputState.Cancel) then
			hold(src, false)
		end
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
			local good = st.over == "done"
			if good then
				confetti(VW / 2, 70, 40)
			end
			bigText(if st.over == "limit" then W.limit else W.over, nil, hex(if good then LK.gold else LK.red), 1.3)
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
	stepBits(dt)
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
		f.color(if i <= st.lives then Color3.new(1, 1, 1) else hex(LK.heartOff))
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
