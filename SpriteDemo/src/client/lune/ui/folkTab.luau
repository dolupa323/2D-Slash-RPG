-- 「설날 대축제」 창의 「놀이」 탭 — 제기차기 · 연날리기 · 투호 · 널뛰기 · 윷놀이(2026-12-23 S846 · 공방 js/lune/design/seol.js SEOL.folk.tab).
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들"
--  왼쪽 = 놀이 다섯(그림 · 이름 · 오늘 엽전을 받은 판) / 오른쪽 = 고른 놀이의 움직이는 그림 · 하는 법 두 줄 · 받는 엽전 · 내 최고와 순위 · 「시작」 · 전체 순위 다섯 줄(모든 서버).
--  윷놀이 = 「윷판 열기」 → 윷놀이 창(ui/yutWindow.luau — 여럿이 두거나 컴퓨터와 둔다).
--  winterWindow.luau가 그 탭에서 부른다: FolkTab.build(틀, ctx, 폭, 높이, tell(글, 색), refresh()) → { step(t) · destroy() }. 서버의 판 = ctx.folk()(modules/folkGame.luau의 view)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Folk = require(lune.sim.folk)
local Format = require(lune.ui.format)
local WN = require(lune.data["winter.generated"])
local ASSETS = require(lune.data["assets.generated"])
local Ui = require(script.Parent.ui)
local Sprite = require(script.Parent.Parent.sprite)
local WinterScene = require(script.Parent.winterScene)

local FolkTab = {}
local C = Ui.COLOR
local D = Folk.DATA
local W = D.words
local A = D.art
local T = D.tab
local LK = D.look
local L = WN.event.look
local DOT = 1 -- 그림 칸의 한 점 = 창 1점(머리 띠의 1.5점이면 뛰어오른 사람 · 꽂힌 화살이 칸 위로 잘렸다)

FolkTab.sel = "jegi" -- 고른 놀이(창을 닫았다 열어도 남는다)
FolkTab.LIST = {} -- { { id, name, icon } … } 놀이 넷 + 윷놀이
for _, g in D.games do
	table.insert(FolkTab.LIST, { id = g.id, name = g.name, icon = g.icon })
end
table.insert(FolkTab.LIST, { id = "yut", name = D.yut.name, icon = D.yut.icon })

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 그림 칸: 하늘 · 먼 산과 집들 · 땅 위의 놀이(움직인다)
local function picture(parent: Instance, x: number, y: number, w: number, h: number, id: string)
	local f = Ui.group(parent, x, y, w, h, "Show")
	f.ClipsDescendants = true
	local ground = h - 9
	local sky = A.sky
	local last = sky[#sky]
	for i, b in sky do
		local y0 = math.floor(b[2] * ground / last[2] * 0.9 + 0.5)
		Ui.box(f, 0, y0, w, h - y0, hex(b[1]))
	end
	for i = 1, 16 do
		Ui.box(f, (i * 71 + 13) % w, (i * 37 + 5) % math.max(8, ground - 30), 1, 1, hex(LK.string)).BackgroundTransparency = 0.3
	end
	local world, ratio = WinterScene.world(f, 0, 0, w, h, DOT)
	local ww, gy = w / ratio, ground / ratio
	-- 집들(땅에 붙는다 — 그림의 아래 끝 = 땅)
	local near = A.near
	for k = 0, math.ceil(ww / near.w) do
		local img = Instance.new("ImageLabel")
		img.Name = "Near" .. k
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = ASSETS[near.img] or ""
		img.Size = UDim2.fromOffset(near.w, near.h)
		img.Position = UDim2.fromOffset(k * near.w - 60, math.floor(gy - near.h))
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ZIndex = 1
		img.Parent = world
	end
	local g = Ui.box(f, 0, ground, w, h - ground, hex(LK.ground))
	Ui.box(g, 0, 0, w, 1, hex(LK.groundTop))
	-- 세우기 · 옮기기
	local function put(who: string, z: number?, into: Instance?)
		if not Sprite.has(who) then
			return nil
		end
		local sp = Sprite.new(into or world, who, z or 4)
		return { sp = sp, scale = 1 / Sprite.sizeOn(sp.char.size or 1) }
	end
	local function set(it, clip: string, t: number, px: number, py: number, dir: number, loop: boolean?)
		if not it then
			return
		end
		if not it.sp.char.clips[clip] then
			clip = "idle"
		end
		it.sp:set(clip, Sprite.frameAt(it.sp.char, clip, t, loop == false), px, py, dir, it.scale)
	end
	local me = WinterScene.me or WinterScene.ME_DEFAULT
	local pal = if me == "riven" then "mooni" else "riven"
	local cx = ww / 2
	local lamps = { put("amb_fk_lamp", 2), put("amb_fk_lamp", 2) }
	set(lamps[1], "idle", 0, 14, gy + 1, 1)
	set(lamps[2], "idle", 0, ww - 14, gy + 1, -1)
	local step
	if id == "jegi" then
		local hero, jegi = put(me, 4), put("amb_fk_jegi", 5)
		step = function(t: number)
			local u = (t / 1.1) % 1
			local k = math.floor(t / 1.1) % 2
			local from = if k == 0 then -9 else 9
			set(jegi, "idle", 0, cx + from + (-2 * from) * u, gy - 12 - 4 * 24 * u * (1 - u), 1)
			local kick = u < 0.16
			set(hero, if kick then "jump" else "idle", if kick then 0.05 else t, cx, gy - (if kick then 2 else 0), if k == 0 then -1 else 1, not kick)
		end
	elseif id == "kite" then
		local hero, kite, bird = put(me, 4), put("amb_fk_kite", 5), put("amb_fk_bird", 4)
		local cord = Instance.new("Frame")
		cord.BorderSizePixel = 0
		cord.BackgroundColor3 = hex(LK.string)
		cord.BackgroundTransparency = 0.3
		cord.AnchorPoint = Vector2.new(0.5, 0.5)
		cord.ZIndex = 3
		cord.Parent = world
		step = function(t: number)
			local kx, ky = cx + 14 + math.sin(t * 0.9) * 3, 13 + math.sin(t * 1.7) * 2
			local hx = cx - 34
			set(hero, "run", t, hx, gy, 1)
			set(kite, "idle", 0, kx, ky, 1)
			set(bird, "idle", t, ww - 40 - (t * 14) % 60, 12 + math.sin(t * 2) * 2, 1) -- (그림은 왼쪽을 본다)
			local x0, y0, x1, y1 = hx + 6, gy - 14, kx - 2, ky + 8
			cord.Position = UDim2.fromOffset((x0 + x1) / 2, (y0 + y1) / 2)
			cord.Size = UDim2.fromOffset(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2), 1)
			cord.Rotation = math.deg(math.atan2(y1 - y0, x1 - x0))
		end
	elseif id == "tuho" then
		local hero, jar = put(me, 4), put("amb_fk_jar", 5)
		local mouth = Instance.new("Frame") -- (꽂힌 화살: 병의 입 아래는 잘라 낸다 — 촉이 병 속에 있다)
		mouth.BackgroundTransparency = 1
		mouth.Size = UDim2.fromOffset(ww, math.floor(gy - 32))
		mouth.ClipsDescendants = true
		mouth.ZIndex = 6
		mouth.Parent = world
		local fly = {}
		for _, k in { "arrow_u", "arrow", "arrow_d", "arrow_dd", "arrow_v" } do
			fly[k] = put("amb_fk_" .. k, 6, if k == "arrow_v" then mouth else nil)
		end
		step = function(t: number)
			local hx, jx = cx - 44, cx + 44
			local u = (t % 2.4) / 0.9
			set(hero, if u < 0.25 then "jump" else "idle", if u < 0.25 then 0.05 else t, hx, gy, 1, u >= 0.25)
			set(jar, "idle", 0, jx, gy + 1, 1)
			local show, ax, ay = "arrow_v", jx, gy - 34
			if u < 1 then
				ax = hx + 6 + (jx - hx - 6) * u
				ay = gy - 14 - 20 * u - 4 * 12 * u * (1 - u)
				show = if u < 0.35 then "arrow_u" elseif u < 0.65 then "arrow" elseif u < 0.88 then "arrow_d" else "arrow_dd"
			end
			for k, it in fly do
				if it then
					if k == show then
						set(it, "idle", 0, ax, ay, 1)
					else
						it.sp.label.Visible = false
					end
				end
			end
		end
	elseif id == "neol" then
		local a, b, plank, straw = put(pal, 5), put(me, 5), put("amb_fk_plank_t", 4), put("amb_fk_straw", 3)
		step = function(t: number)
			local k = math.floor(t / 0.8) % 2 -- 0 = 오른쪽이 뜬다 · 1 = 왼쪽이 뜬다
			local u = (t / 0.8) % 1
			local up = 4 * 15 * u * (1 - u)
			local low, high = gy - 8, gy - 19
			set(straw, "idle", 0, cx, gy + 1, 1)
			set(plank, "idle", 0, cx, gy - 11, if k == 0 then 1 else -1)
			local air = if u < 0.5 then "jump" else "fall"
			set(a, if k == 1 then air else "idle", if k == 1 then 0.05 else t, cx - 36, if k == 1 then high - up else low, 1, k ~= 1)
			set(b, if k == 0 then air else "idle", if k == 0 then 0.05 else t, cx + 36, if k == 0 then high - up else low, -1, k ~= 0)
		end
	else
		-- 윷놀이: 마주 앉은 두 사람 사이의 윷(놀이의 그림) · 곁의 복양이
		local a, b, lamb = put(pal, 4), put(me, 4), put("pet_sl_lamb", 4)
		local iconX = math.floor(cx * ratio) - 12
		local mat = Ui.box(f, iconX - 14, ground - 2, 52, 3, hex("#c8b48a"))
		mat.ZIndex = 5
		local icon = nil
		if Ui.hasPic(D.yut.icon) then
			icon = Ui.pic(f, D.yut.icon, iconX, ground - 27)
			icon.ZIndex = 6
		end
		step = function(t: number)
			set(a, "idle", t, cx - 34, gy, 1)
			set(b, "idle", t + 0.4, cx + 34, gy, -1)
			set(lamb, "idle", t, cx - 62, gy, 1)
			if icon then
				icon.Position = UDim2.fromOffset(iconX, ground - 27 - math.floor(math.abs(math.sin(t * 2.2)) * 6 + 0.5))
			end
		end
	end
	step(0)
	return step
end

-- 놀이 하나의 오늘(서버의 판 v에서) → 오늘 엽전을 받은 판 · 하루의 판
function FolkTab.today(v, id: string): (number, number)
	local g = v and v.games and v.games[id]
	return (g and g.today) or 0, (g and g.daily) or Folk.daily(id)
end

function FolkTab.build(f: Frame, ctx, w: number, h: number, tell: (string, Color3?) -> (), refresh: () -> ())
	local view = {}
	local v = ctx.folk and ctx.folk()
	local sel = FolkTab.sel
	-- 왼쪽: 놀이 다섯
	for i, g in FolkTab.LIST do
		local on = g.id == sel
		local c = Ui.box(f, 0, (i - 1) * T.row, T.listW, T.row - 3, hex(if on then L.chipHot else L.chip))
		c.Name = "Folk_" .. g.id
		Ui.box(c, 0, 0, T.listW, 1, if on then C.accent else C.line)
		if on then
			Ui.box(c, 0, 0, 2, T.row - 3, C.accent)
		end
		if Ui.hasPic(g.icon) then
			Ui.pic(c, g.icon, 6, 6)
		end
		Ui.text(c, g.name, 35, 6, T.listW - 38, { color = if on then hex(L.gold) else C.text })
		local n, max = FolkTab.today(v, g.id)
		Ui.text(c, Format.fill(W.today, { n = n, d = max }), 35, 20, T.listW - 38, { color = if n >= max then C.green else C.dim })
		Ui.hit(c).Activated:Connect(function()
			if FolkTab.sel ~= g.id then
				FolkTab.sel = g.id
				if ctx.folkFetch then
					ctx.folkFetch(g.id) -- (그 놀이의 전체 순위)
				end
				refresh()
			end
		end)
	end
	-- 오른쪽
	local rx = T.listW + 8
	local rw = w - rx
	local step = picture(f, rx, 0, rw, T.show, sel)
	local how = W.how[sel]
	local y = T.show + 5
	Ui.text(f, how[1], rx, y, rw, { color = hex(L.gold) })
	Ui.text(f, how[2], rx, y + 13, rw, { color = C.text, lines = 2, line = 12 })
	y += 40
	local btnW = 92
	if sel == "yut" then
		local Y = D.yut
		Ui.text(f, W.yutLine, rx, y, rw, { color = C.dim, lines = 2, line = 12 })
		local mul = (v and v.mul) or 1
		Ui.text(f, Format.fill(W.yutReward, { a = Y.humans * mul, b = Y.bots * mul, d = Y.daily }), rx, y + 28, rw, { color = C.text, lines = 2, line = 12 })
		if mul > 1 then
			Ui.text(f, Format.fill(W.reward2, { x = mul }), rx, y + 56, rw - btnW - 8, { color = C.accent })
		end
		local b = Ui.button(f, W.yutOpen, rx + rw - btnW, y + 56, btnW, function()
			if ctx.yutOpen then
				ctx.yutOpen()
			end
		end, { main = true })
		b.frame.Name = "FolkYut"
	else
		local def = Folk.DEF[sel]
		local mine = v and v.games and v.games[sel]
		local mul = (v and v.mul) or 1
		Ui.text(f, Format.fill(W.reward, { d = Folk.daily(sel), min = def.coin.min * mul, max = def.coin.max * mul }), rx, y, rw, { color = C.dim })
		local best = (mine and mine.best) or 0
		Ui.text(f, if best > 0 then Format.fill(W.best, { n = best }) else W.bestNone, rx, y + 14, rw - btnW - 8, { color = if best > 0 then C.accent else C.dim })
		local go
		go = Ui.button(f, W.start, rx + rw - btnW, y + 12, btnW, function()
			if not ctx.folkStart then
				return
			end
			go:setEnabled(false)
			task.spawn(function()
				local res = ctx.folkStart(sel)
				if not (res and res.ok) then
					tell((res and res.msg) or W.lost, C.red) -- (열리면 놀이의 판이 화면을 덮는다 — folkView.luau)
					refresh()
				end
			end)
		end, { main = true })
		go.frame.Name = "FolkStart"
		-- 전체 순위(모든 서버)
		local board = v and v.board
		if board and board.game ~= sel then
			board = nil
		end
		local by = y + 40
		if mul > 1 then
			Ui.text(f, Format.fill(W.reward2, { x = mul }), rx, y + 27, rw - btnW - 8, { color = C.accent })
		end
		Ui.box(f, rx, by - 1, rw, 1, C.line)
		Ui.text(f, W.board, rx, by + 3, 140, { color = hex(L.gold) })
		if board then
			Ui.text(f, if board.place then Format.fill(W.myRank, { n = board.place }) elseif best > 0 then Format.fill(W.myOut, { n = board.top }) else "", rx + 144, by + 3, rw - 144, { align = "right", color = C.accent })
			for i, r in board.rows do
				local ry = by + 5 + i * 12
				if ry + 10 > h then
					break
				end
				Ui.text(f, tostring(i), rx + 2, ry, 14, { color = if i <= 3 then hex(L.gold) else C.dim })
				Ui.text(f, r.name, rx + 20, ry, rw - 110, { color = if board.place == i then C.accent else C.text })
				Ui.text(f, Format.fill(W.points, { n = r.score }), rx + rw - 86, ry, 86, { align = "right", color = if board.place == i then C.accent else C.text })
			end
			if #board.rows == 0 then
				Ui.text(f, W.none, rx, by + 18, rw, { color = C.dim })
			end
		end
	end
	view.step = step
	return view
end

return FolkTab
