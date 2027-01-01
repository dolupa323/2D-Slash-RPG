-- 「설날 대축제」 창의 「놀이」 탭 — 제기차기 · 연날리기 · 투호 · 윷놀이(2026-12-23 S846 · 공방 js/lune/design/seol.js SEOL.folk.tab).
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들"
--  왼쪽 = 놀이 넷(그림 · 이름 · 오늘 엽전을 받은 판) / 오른쪽 = 고른 놀이의 움직이는 그림 · 하는 법 두 줄 · 받는 엽전 · 내 최고와 순위 · 「시작」 · 전체 순위 다섯 줄(모든 서버).
--  윷놀이 = 「윷판 열기」 → 윷놀이 창(ui/yutWindow.luau — 여럿이 두거나 컴퓨터와 둔다).
--  winterWindow.luau가 그 탭에서 부른다: FolkTab.build(틀, ctx, 폭, 높이, tell(글, 색), refresh()) → { step(t) · destroy() }. 서버의 판 = ctx.folk()(modules/folkGame.luau의 view)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Folk = require(lune.sim.folk)
local Format = require(lune.ui.format)
local WN = require(lune.data["winter.generated"])
local Ui = require(script.Parent.ui)
local Sprite = require(script.Parent.Parent.sprite)
local KitArt = require(script.Parent.Parent.kitArt) -- 설날 놀이의 그림 조각(2026-12-30 S916)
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
FolkTab.LIST = {} -- { { id, name, icon } … } 놀이 셋 + 윷놀이
for _, g in D.games do
	table.insert(FolkTab.LIST, { id = g.id, name = g.name, icon = g.icon })
end
table.insert(FolkTab.LIST, { id = "yut", name = D.yut.name, icon = D.yut.icon })

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 그림 칸: 그 놀이의 배경 그림(땅 둘레를 잘라) 위에서 놀이가 움직인다(2026-12-30 S916 — 놀이의 판과 같은 그림)
local function picture(parent: Instance, x: number, y: number, w: number, h: number, id: string)
	local f = Ui.group(parent, x, y, w, h, "Show")
	f.ClipsDescendants = true
	local world, ratio = WinterScene.world(f, 0, 0, w, h, DOT)
	local ww, hh = w / ratio, h / ratio
	local gy = hh - 9 -- 땅의 윗줄
	local img = A.back[id]
	if img then
		local g = (Folk.DEF[id] and Folk.DEF[id].ground) or 150
		local rx = math.max(0, math.floor((320 - ww) / 2)) + (T.shift[id] or 0)
		KitArt.image(world, "Scene", img, 0, 0, math.min(ww, 320), hh, 1, { rx, math.max(0, math.min(180 - hh, g - gy)), math.min(ww, 320), hh })
	end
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
	local cx = ww / 2
	local step
	if id == "jegi" then
		local hero, jegi, ring = put(me, 4), KitArt.new(world, "jegi0", 6), KitArt.new(world, "ring4", 5)
		local spots = { KitArt.new(world, "spot0", 3), KitArt.new(world, "spot0", 3) }
		step = function(t: number)
			local u = (t / 1.2) % 1
			local k = math.floor(t / 1.2) % 2
			local side = if k == 0 then 1 else -1
			for i, sp in spots do
				sp.set(if (i == 1) == (side < 0) then "spot1" else "spot0", cx + (if i == 1 then -20 else 20), gy - 8, "c")
				sp.fade(if (i == 1) == (side < 0) then 0 else 0.55)
			end
			jegi.set(if u < 0.4 then "jegi0" elseif math.floor(t * 9) % 2 == 0 then "jegi1" else "jegi2", cx - side * 20 + side * 40 * u, gy - 4 - 4 * 30 * u * (1 - u), "b")
			local left = math.clamp((1 - u) / 0.55, 0, 1)
			if left < 1 then
				ring.set("ring" .. math.floor(left * 5 + 0.5), cx + side * 20, gy - 8, "c")
				ring.color(hex(if u > 0.9 then LK.gold else "#F3EEDD"))
			else
				ring.hide()
			end
			local kick = u < 0.14
			set(hero, if kick then "jump" else "idle", if kick then 0.05 else t, cx, gy - (if kick then 2 else 0), -side, not kick)
		end
	elseif id == "kite" then
		local hero, kite, bird, coin = put(me, 5), put("amb_fk_kite", 6), put("amb_fk_bird", 5), put("amb_fk_coin", 4)
		local town = {}
		for i, part in { "pine", "thatch", "bare", "giwa" } do
			town[i] = KitArt.new(world, part, 2)
			town[i].color(hex(A.town.tint))
		end
		local field = { KitArt.new(world, "field", 3), KitArt.new(world, "field", 3), KitArt.new(world, "field", 3), KitArt.new(world, "field", 3) }
		local cord = Instance.new("Frame")
		cord.BorderSizePixel = 0
		cord.BackgroundColor3 = hex(LK.string)
		cord.BackgroundTransparency = 0.2
		cord.AnchorPoint = Vector2.new(0.5, 0.5)
		cord.ZIndex = 4
		cord.Parent = world
		step = function(t: number)
			local names = { "pine", "thatch", "bare", "giwa" }
			for i, it in town do
				it.set(names[i], (i * 96 - t * 14) % (ww + 100) - 40, gy + 12, "b")
			end
			for i, it in field do
				it.set("field", (i - 1) * 128 - (t * 26) % 128, gy - 1, "tl")
			end
			local kx, ky = cx + 14 + math.sin(t * 0.9) * 3, 15 + math.sin(t * 1.7) * 3
			local hx = cx - 40
			set(hero, "run", t, hx, gy, 1)
			set(kite, "idle", 0, kx, ky, 1)
			set(bird, "idle", t, ww - (t * 24) % (ww + 40) + 20, 14 + math.sin(t * 2) * 2, 1) -- (그림은 왼쪽을 본다)
			set(coin, "idle", 0, ww - (t * 24 + 90) % (ww + 40) + 20, 30, 1)
			local x0, y0, x1, y1 = hx + 6, gy - 14, kx - 2, ky + 8
			cord.Position = UDim2.fromOffset((x0 + x1) / 2, (y0 + y1) / 2)
			cord.Size = UDim2.fromOffset(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2), 1)
			cord.Rotation = math.deg(math.atan2(y1 - y0, x1 - x0))
		end
	elseif id == "tuho" then
		local hero, jar = put(me, 4), put("amb_fk_jar", 5)
		local mark = KitArt.new(world, "mark", 8)
		local path = {}
		for i = 1, 9 do
			path[i] = Ui.box(world, 0, 0, 2, 2, hex(LK.gold))
			path[i].ZIndex = 5
		end
		local fly = {}
		for _, k in { "arrow_u", "arrow", "arrow_d", "arrow_dd" } do
			fly[k] = put("amb_fk_" .. k, 7)
		end
		step = function(t: number)
			local hx, jx = cx - 60, cx + 40
			local c = t % 3
			local top = gy - 34
			local function at(u: number, to: number): (number, number)
				return hx + 8 + (to - hx - 8) * u, gy - 16 + (top - gy + 16) * u - 4 * 16 * u * (1 - u)
			end
			local aim = c < 1.4
			local land = if aim then jx - 46 + 46 * math.min(1, c / 1.25) else jx -- (떨어질 자리가 항아리로 온다)
			for i, p in path do
				p.Visible = aim
				local px, py = at(i / 10, land)
				p.Position = UDim2.fromOffset(math.floor(px), math.floor(py))
			end
			if aim then
				mark.set("mark", land, top - 3 + math.floor(math.sin(t * 9) + 0.5), "b")
				mark.color(hex(if math.abs(land - jx) < 7 then LK.gold else "#B9C0D4"))
			else
				mark.hide()
			end
			local u = (c - 1.4) / 0.7
			set(hero, if u > 0 and u < 0.35 then "jump" else "idle", if u > 0 and u < 0.35 then 0.05 else t, hx, gy, 1, not (u > 0 and u < 0.35))
			set(jar, "idle", 0, jx, gy + 1, 1)
			local show = if u <= 0 or u >= 1 then "" elseif u < 0.35 then "arrow_u" elseif u < 0.62 then "arrow" elseif u < 0.86 then "arrow_d" else "arrow_dd"
			for k, it in fly do
				if it then
					if k == show then
						local ax, ay = at(u, jx)
						set(it, "idle", 0, ax, ay, 1)
					else
						it.sp.label.Visible = false
					end
				end
			end
		end
	else
		-- 윷놀이(2026-12-30 S920): 새 놀이판 — 왼쪽 창에 내 캐릭터의 귀여운 말 · 오른쪽 창에 설날의 동무 · 가운데서 윷가락 넷이 구르고 짐승이 달려 지나간다
		local TK = require(lune.data["yut.generated"]).art.tok
		local function toy(who: string, px: number): (string, number) -> ()
			local base = 0
			for i, id in TK.order do
				if id == who then
					base = (i - 1) * TK.n * 4
				end
			end
			local label = KitArt.image(world, "Toy", TK.img, px - TK.ax, gy + 1 - TK.ay, TK.cw, TK.ch, 4, { 0, 0, TK.cw, TK.ch })
			return function(clip: string, i: number)
				local cell = base + (if clip == "joy" then TK.n * 2 else 0) + i % TK.n
				label.ImageRectOffset = Vector2.new(cell % TK.cols * TK.cw, math.floor(cell / TK.cols) * TK.ch)
			end
		end
		local bw = math.min(ww, 300) -- (말판의 가운데 — 새 놀이판 yut_bg2: 한 점에 3화소 · 2026-12-30 S920)
		KitArt.image(world, "Room", "yut_bg2.png", 0, 0, bw, hh, 1, { math.floor(160 - bw / 2) * 3, math.floor(64 - hh / 2) * 3, bw * 3, hh * 3 })
		local me = WinterScene.me or WinterScene.ME_DEFAULT
		local left = toy(if table.find(TK.order, me) then me else WinterScene.ME_DEFAULT, 22)
		local right = toy("tiger", bw - 23)
		local sticks = {}
		for k = 1, 4 do
			sticks[k] = KitArt.new(world, "st_flat_0", 5)
		end
		local beasts = { "pig", "dog", "sheep", "cow", "horse" }
		local run = KitArt.new(world, "a_pig_0", 5)
		local kinds = { "back", "flat", "round", "flat" }
		step = function(t: number)
			local c = t % 2.6
			local n = math.floor(t / 2.6)
			for k = 1, 4 do
				local u = math.clamp((c - k * 0.05) / 0.8, 0, 1)
				local air = u > 0 and u < 1
				local kind = if (n + k) % 3 == 0 then "round" else kinds[k]
				if air and math.floor(c * 14 + k) % 2 == 0 then
					kind = "round"
				end
				sticks[k].set(("st_%s_%d"):format(kind, if air then math.floor(c * 13 + k) % 8 else (k * 3) % 8), bw / 2 + (k - 2.5) * 17, hh / 2 + 1 - 4 * 24 * u * (1 - u), "c")
			end
			local turn = n % 2 == 0
			left(if turn and c > 0.9 then "joy" else "idle", math.floor(t * (if turn and c > 0.9 then 12 else 9)))
			right(if not turn and c > 0.9 then "joy" else "idle", math.floor(t * (if not turn and c > 0.9 then 12 else 9)) + 4)
			local id2 = beasts[n % 5 + 1]
			local p = (c - 0.9) / 1.5
			if p > 0 and p < 1 then
				run.set("a_" .. id2 .. "_" .. (math.floor(t * KitArt.KIT.runFps) % (KitArt.KIT.runs[id2] or 1)), 60 + (bw - 120) * p, gy + 4, "b")
				run.fade(math.clamp(math.max(0.14 - p, p - 0.86) / 0.14, 0, 1))
			else
				run.hide()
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
	-- 왼쪽: 놀이 넷(칸의 가운데에 그림 · 이름 · 오늘)
	for i, g in FolkTab.LIST do
		local on = g.id == sel
		local c = Ui.box(f, 0, (i - 1) * T.row, T.listW, T.row - 3, hex(if on then L.chipHot else L.chip))
		c.Name = "Folk_" .. g.id
		Ui.box(c, 0, 0, T.listW, 1, if on then C.accent else C.line)
		if on then
			Ui.box(c, 0, 0, 2, T.row - 3, C.accent)
		end
		if Ui.hasPic(g.icon) then
			Ui.pic(c, g.icon, 6, math.floor((T.row - 3 - 24) / 2))
		end
		local ty = math.floor((T.row - 3 - 26) / 2)
		Ui.text(c, g.name, 35, ty, T.listW - 38, { color = if on then hex(L.gold) else C.text })
		local n, max = FolkTab.today(v, g.id)
		Ui.text(c, Format.fill(W.today, { n = n, d = max }), 35, ty + 14, T.listW - 38, { color = if n >= max then C.green else C.dim })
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
		Ui.text(f, if best > 0 or (mine and (mine.f or 0) > 0) then Format.fill(W.best, { n = best }) else W.bestNone, rx, y + 14, rw - btnW - 8, { color = if best > 0 then C.accent else C.dim }) -- (0점으로 끝낸 판도 해 본 것 — 2026-12-31 S922)
		local go
		go = Ui.button(f, W.start, rx + rw - btnW, y + 12, btnW, function()
			if not ctx.folkStart then
				return
			end
			go:setEnabled(false)
			task.spawn(function()
				local res = ctx.folkStart(sel)
				if res and res.busy then
					go:setEnabled(true) -- (먼저 물은 판이 곧 열린다 — 2027-01-02 S946)
				elseif not (res and res.ok) then
					go:setEnabled(true) -- (대답이 아예 없으면 창이 다시 그려지지 않는다 — 2026-12-30 S921)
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
