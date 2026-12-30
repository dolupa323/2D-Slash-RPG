-- 윷놀이 창 — 메뉴 → 「함께」 → 「윷놀이」(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로").
--  판에 앉지 않았으면 = 열린 판 목록(「앉기」) · 「판 만들기」. 앉았으면 = 왼쪽 29밭의 판 · 오른쪽 자리 · 윷가락 · 나온 윷 · 「윷 던지기」 · 「새 말」 · 「일어나기」.
--  내 차례에 옮길 때: 나온 윷(칩)을 고르면 옮길 수 있는 말마다 「갈 곳」이 판에 빈 네모로 보인다 → 내 말이나 그 네모를 누르면 옮긴다.
--  서버 server/lune/modules/yutGame.luau(Net "Yut" — 돌려받는 것 { ok, msg, list, view } · 판이 바뀌면 "YutState"로 앉은 사람 모두에게) ·
--  규칙 = shared/lune/sim/yut.luau(갈 곳의 셈도 같은 것) · 수 · 글 · 치수 = 공방 design/yut.js(data/yut.generated).
--  창이 닫혀 있을 때 내 판이 시작되면 창이 저절로 열린다(YutWindow.init — boot가 한 번 부른다).
--  2026-12-30 S916 사용자 "윷놀이는 에셋 다 입혀서 재밋게 보이게 해야되는거야 지금처럼 그냥 기계식으로 띡띡 하는게아니라": 놀이판을 통째로 그림으로 —
--   대청마루의 멍석 · 수놓은 말판 · 나무 말 · 윷가락(던지면 솟아 구르다 떨어진다) · 도 개 걸 윷 모 = 돼지 · 개 · 양 · 소 · 말이 판을 가로질러 달린다 ·
--   말은 밭마다 폴짝 뛴다 · 잡으면 판이 덜컹하고 잡힌 말이 제 자리로 날아간다 · 업기 · 나기 · 이긴 사람 · 자리마다 제 직업의 모습(컴퓨터 = 호랑이 · 까치 · 복양이)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local lune = ReplicatedStorage.shared.lune
local Format = require(lune.ui.format)
local Net = require(lune.net.net)
local Yut = require(lune.sim.yut)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene) -- (사람 · 펫을 세우는 틀)
local KitArt = require(script.Parent.Parent.kitArt) -- 윷가락 · 말 · 밭 · 짐승의 그림(2026-12-30 S916)
local Sprite = require(script.Parent.Parent.sprite)
local Stage = require(script.Parent.Parent.stage)
local Music = require(script.Parent.Parent.music) -- 윷가락 · 말의 소리(2026-12-23 S846 「설날 대축제」)

local D = Yut.D
local W = D.words
local L = D.look
local B = L.board
local C = Ui.COLOR

local YutWindow = {}
YutWindow.last = nil -- 서버가 마지막으로 보낸 내 판(YutState · 닫힌 판 = phase "closed")
local current = nil -- 열린 창(받은 판을 넘긴다)

local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local SEAT = {}
for i, c in D.colors do
	SEAT[i] = hex(c)
end
local EDGE = hex(L.spotEdge)
local NAVY = hex("#1C2347") -- 큰 글 · 짐승이 달리는 띠의 바탕
local BITS = { hex("#E5534B"), hex("#F2C44C"), hex("#4C9A5E"), hex("#4C7FD0"), hex("#F3EEDD") } -- 색종이

-- 놀이판의 배율: 그림 320 x 180점이 창에 드는 정수 화소의 배율(한 점 = K 창 점 · 1080p에서 3화소)
local function scaleOf(): number
	local ui = math.max(0.1, Stage.uiScale)
	local px = math.max(1, math.floor(L.dot * ui + 0.5))
	if (Stage.uiH or 0) > 0 then
		while px > 1 and D.view[2] * px / ui > Stage.uiH - 46 do -- (폰처럼 낮은 화면)
			px -= 1
		end
	end
	return px / ui
end

function YutWindow.size(): (number, number)
	local k = scaleOf()
	return math.floor(D.view[1] * k + 0.5), math.floor(D.view[2] * k + 0.5)
end

-- boot가 한 번: 서버가 보내는 내 판을 받는다
function YutWindow.init(net, windows)
	net.OnClient("YutState", function(v)
		if typeof(v) ~= "table" then
			return
		end
		YutWindow.last = v
		if current then
			current.take(v)
		elseif v.phase == "play" and typeof(v.ev) == "table" and v.ev.kind == "start" and windows then
			windows.open("yut")
		end
	end)
end

-- 결과의 이름(빽도 · 도 ~ 모)
local function resName(r: number): string
	return Yut.nameOf(r)
end
-- 도 개 걸 윷 모 = 돼지 · 개 · 양 · 소 · 말(빽도 = 뒤로 달리는 돼지)
local BEAST = { "pig", "dog", "sheep", "cow", "horse" }
local function beastOf(r: number): string
	return if r < 0 then "pig" else BEAST[math.clamp(r, 1, 5)]
end

-- 밭의 가운데(그림의 점 — 판 그림의 자리 board에서)
local function spotXY(spot: number): (number, number)
	local p = D.spots[spot + 1]
	return math.floor(B.x + B.margin + p[1] * B.inner + 0.5), math.floor(B.y + B.margin + p[2] * B.inner + 0.5)
end

function YutWindow.build(body: Frame, _ctx, w: number, h: number)
	local view = {}
	local alive = true
	local me = Players.LocalPlayer and Players.LocalPlayer.UserId or 0
	local data = nil -- 내 판(서버의 viewOf) — nil이면 목록
	local list = {} -- 열린 판들
	local sel = 1 -- 고른 나온 윷
	local busy = false
	local note, noteColor = "", C.dim
	local dueAt, closeAt = nil, nil -- 남은 초를 받은 때로 센 끝
	local anim = nil -- { kind = "throw" | "move", t0, ev, old = 옮기기 전의 판 }
	local lastN = nil -- 받은 마지막 일의 번호
	local pollT = 0
	local K = w / D.view[1]
	local born = os.clock()

	------------------------------------------------------------------ 그림(한 점 = K 창 점)
	local art = Ui.group(body, 0, 0, D.view[1], D.view[2], "Art")
	art.ZIndex = 1
	art.ClipsDescendants = true
	do
		local s = Instance.new("UIScale")
		s.Scale = K
		s.Parent = art
	end
	KitArt.image(art, "Room", "yut_bg.png", 0, 0, D.view[1], D.view[2], 1)
	local shaker = Ui.group(art, 0, 0, D.view[1], D.view[2], "Table") -- (잡을 때 판이 덜컹한다)
	shaker.ZIndex = 2
	KitArt.image(shaker, "Malpan", "yut_board.png", B.x, B.y, B.size, B.size, 1)
	-- 글 · 단추의 층(창의 점)
	local over = Ui.group(body, 0, 0, w, h, "Over")
	over.ZIndex = 2
	-- 그 위의 그림(던진 윷가락 · 달리는 짐승 · 날아가는 말 · 꽃가루)과 맨 위의 큰 글
	local sky = Ui.group(body, 0, 0, D.view[1], D.view[2], "Sky")
	sky.ZIndex = 3
	sky.ClipsDescendants = true
	do
		local s = Instance.new("UIScale")
		s.Scale = K
		s.Parent = sky
	end
	local words = Ui.group(body, 0, 0, w, h, "Words")
	words.ZIndex = 4

	------------------------------------------------------------------ 목록
	local lobby = Ui.group(over, 0, 0, w, h, "Lobby")
	local PADX = math.floor(18 * K)
	local lw = w - PADX * 2
	do
		local back = Ui.box(lobby, PADX - 10, 10, lw + 20, h - 20, Color3.fromRGB(16, 18, 28), 0.12)
		Ui.box(back, 0, 0, lw + 20, 1, EDGE)
		Ui.box(back, 0, h - 21, lw + 20, 1, EDGE)
	end
	Ui.text(lobby, W.rules, PADX, 18, lw, { color = C.dim, lines = 2 })
	local noneText = Ui.text(lobby, W.none, PADX, L.lobbyTop + 22, lw, { color = C.text })
	local rows = {}
	for i = 1, D.maxTables do
		local y = L.lobbyTop + 16 + (i - 1) * L.lobbyRow
		local line = Ui.box(lobby, PADX, y + L.lobbyRow - 1, lw, 1, C.line, 0.6)
		local name = Ui.text(lobby, "", PADX + 2, y + 6, 180, { font = "body" })
		local info = Ui.text(lobby, "", PADX + 190, y + 7, lw - 190 - 72, { color = C.dim })
		local btn = Ui.button(lobby, W.join, PADX + lw - 64, y + 1, 64, function()
			local t = list[i]
			if t then
				view.send("join", t.id)
			end
		end, { h = 22 })
		btn.frame.Name = "Do_yutJoin" .. i
		rows[i] = { line = line, name = name, info = info, btn = btn }
	end
	local lobbyMsg = Ui.text(lobby, "", PADX, h - 32, lw - 116, { color = C.dim })
	local makeBtn = Ui.button(lobby, W.make, PADX + lw - 110, h - 40, 110, function()
		view.send("make")
	end, { main = true, h = 24 })
	makeBtn.frame.Name = "Do_yutMake"

	------------------------------------------------------------------ 판: 불 켜진 밭 · 말
	local game = Ui.group(over, 0, 0, w, h, "Game")
	local bigSet = {}
	for _, s in D.big do
		bigSet[s] = true
	end
	local HIT = B.hit
	-- 갈 곳(내 차례에 고른 윷으로 옮길 수 있는 말마다 하나): 밭에 불이 켜지고 그 위에 내 말이 옅게 선다 — 누르면 옮긴다
	local ghosts = {}
	for i = 1, 6 do
		local g = Ui.group(shaker, 0, 0, HIT, HIT, "Ghost" .. i)
		g.ZIndex = 60
		local lit = KitArt.new(g, "s1", 1)
		local horse = KitArt.new(g, "p1", 2)
		horse.fade(0.4)
		local flag = KitArt.new(g, "crown", 3)
		flag.hide()
		local hit = Ui.hit(g)
		g.Visible = false
		ghosts[i] = { frame = g, from = nil, lit = lit, horse = horse, flag = flag, big = false }
		hit.Activated:Connect(function()
			local q = ghosts[i]
			if q.from ~= nil then
				view.send("move", sel, q.from)
			end
		end)
	end
	-- 말(자리마다 넷 — 같은 밭의 말은 맨 앞 하나가 뒤의 말들을 업고 선다 · 수를 적는다)
	local tokens = {}
	local function makeToken(parent: Instance, seat: number, name: string)
		local g = Ui.group(parent, 0, 0, HIT, HIT, name)
		local backs = {}
		for i = 3, 1, -1 do -- 업힌 말들(뒤에 겹쳐)
			backs[i] = KitArt.new(g, "p" .. seat, 4 - i)
			backs[i].hide()
		end
		local horse = KitArt.new(g, "p" .. seat, 5)
		local tk = { frame = g, horse = horse, backs = backs, seat = seat, spot = nil, n = 1 }
		-- 그리기: jump = 뛰는 모습 · lift = 떠오른 점 · n = 업은 수
		function tk.draw(jump: boolean, lift: number, n: number, flip: boolean?)
			local cx, base = HIT / 2, HIT / 2 + 6
			local part = (if jump then "q" else "p") .. tk.seat
			for i = 1, 3 do
				if n > i then
					tk.backs[i].set(part, cx - i * 3, base - lift - i * 3, "b", flip)
				else
					tk.backs[i].hide()
				end
			end
			tk.horse.set(part, cx, base - lift, "b", flip)
			tk.n = n
		end
		return tk
	end
	for seat = 1, D.seats do
		tokens[seat] = {}
		for k = 1, D.pieces do
			local tk = makeToken(shaker, seat, "Piece" .. seat .. "_" .. k)
			local hit = Ui.hit(tk.frame)
			tk.frame.Visible = false
			tokens[seat][k] = tk
			tk.count = Ui.text(game, "", 0, 0, 24, { color = C.gold, align = "center", outline = true }) -- 업은 수(창의 점 — 말의 오른쪽 위)
			hit.Activated:Connect(function()
				if tk.spot ~= nil then
					view.send("move", sel, tk.spot)
				end
			end)
		end
	end
	local mover = makeToken(shaker, 1, "Mover")
	mover.frame.ZIndex = 70 -- (옮기는 말은 모든 것 위)
	mover.frame.Visible = false

	------------------------------------------------------------------ 오른쪽: 자리 · 윷가락 · 나온 윷 · 단추
	local SX, SW = math.floor(L.side.x * K), math.floor(L.side.w * K)
	local status = Ui.text(game, "", SX, math.floor(L.top * K), SW, { font = "body", outline = true, lines = 2, line = 13 })
	local SEATY = math.floor(L.top * K) + 28
	local seatRows = {}
	local SH = L.seatH
	for i = 1, D.seats do
		local g = Ui.group(game, SX, SEATY + (i - 1) * SH, SW, SH - 2, "Seat" .. i)
		local bg = Ui.box(g, 0, 0, SW, SH - 2, Color3.fromRGB(16, 18, 28), 0.35)
		Ui.box(g, 0, 0, 3, SH - 2, SEAT[i])
		local glow = Ui.box(g, 0, 0, SW, 1, C.accent)
		local wf, ratio = WinterScene.world(g, 4, 0, 28, SH - 2, 1)
		wf.ClipsDescendants = true
		local name = Ui.text(g, "", 36, 2, SW - 40)
		local minis = {}
		for k = 1, D.pieces do
			minis[k] = { it = KitArt.new(g, "m" .. i, 3), x = 36 + (k - 1) * 13, y = 13 }
		end
		local home = Ui.text(g, "", 36, 13, SW - 40, { color = C.dim })
		seatRows[i] = { frame = g, bg = bg, glow = glow, name = name, minis = minis, home = home, world = wf, ratio = ratio, sp = nil, who = nil, hopT = -9, hitT = -9, turn = false, feet = 0 }
	end
	-- 윷가락 넷(그림: 여덟 방향으로 돌린 장 — 던지면 솟아 구르다 떨어진다)
	local sticks = {}
	local SK = L.stick
	for k = 1, 4 do
		local shade = Ui.box(art, 0, 0, 12, 3, Color3.fromRGB(12, 12, 20), 0.55)
		shade.ZIndex = 3
		sticks[k] = { it = KitArt.new(sky, "st_flat_0", 90 + k), shade = shade, x = SK.x + (k - 1) * SK.gap, y = SK.y + ({ 2, -1, 1, -2 })[k], flat = false }
	end
	local rx, ry = math.floor((SK.x + 4 * SK.gap - 5) * K), math.floor((SK.y - 10) * K)
	local resultText = Ui.text(game, "", rx, ry, SX + SW - rx, { font = "body", color = C.accent, outline = true })
	local resultSub = Ui.text(game, "", rx, ry + 18, SX + SW - rx, { color = C.gold, outline = true })
	local function partOf(k: number, flatUp: boolean, ang: number): string
		local kind = if not flatUp then "round" elseif k == 1 and D.backdo then "back" else "flat"
		return "st_" .. kind .. "_" .. (ang % 8)
	end
	local function setStick(k: number, flatUp: boolean, ang: number?, dx: number?, lift: number?)
		local st = sticks[k]
		st.flat = flatUp
		st.it.set(partOf(k, flatUp, ang or 0), st.x + (dx or 0), st.y - (lift or 0), "c")
		local up = lift or 0
		st.shade.Position = UDim2.fromOffset(math.floor(st.x + (dx or 0) - 6), st.y + 22)
		st.shade.BackgroundTransparency = math.clamp(0.55 + up / 120, 0.55, 1)
	end
	-- 나온 윷(눌러 고른다): 짐승의 얼굴 + 이름
	local chips = {}
	local CH = L.chip
	local chipY = math.floor(CH.y * K)
	local chipW = math.floor((SW - (CH.max - 1) * CH.gap) / CH.max)
	for i = 1, CH.max do
		local x = SX + (i - 1) * (chipW + CH.gap)
		local b = Ui.button(game, "", x, chipY, chipW, function()
			sel = i
			view.paint()
		end, { h = CH.h, font = "small" })
		b.frame.Name = "Do_yutChip" .. i
		b.frame.Visible = false
		local face = KitArt.new(game, "h_pig", 5)
		face.hide()
		chips[i] = { b = b, face = face, x = x + chipW / 2, y = chipY }
	end
	-- 단추
	local BY = math.floor(L.btnY * K)
	local bw1 = math.floor(SW * 0.56)
	local throwBtn = Ui.button(game, W.throw, SX, BY, bw1, function()
		view.send("throw")
	end, { main = true, h = 26 })
	throwBtn.frame.Name = "Do_yutThrow"
	local newBtn = Ui.button(game, W.newPiece, SX + bw1 + 6, BY, SW - bw1 - 6, function()
		view.send("move", sel, "new")
	end, { h = 26 })
	newBtn.frame.Name = "Do_yutNew"
	-- 방장의 단추(기다리는 판)
	local WY = math.floor(SK.y * K) - 34
	local half = math.floor((SW - 6) / 2)
	local botBtn = Ui.button(game, W.bot, SX, WY, half, function()
		view.send("bot")
	end, { h = 24 })
	botBtn.frame.Name = "Do_yutBot"
	local botOutBtn = Ui.button(game, W.botOut, SX + half + 6, WY, SW - half - 6, function()
		view.send("botOut")
	end, { h = 24 })
	botOutBtn.frame.Name = "Do_yutBotOut"
	local startBtn = Ui.button(game, W.start, SX, WY + 32, SW, function()
		view.send("start")
	end, { main = true, h = 28 })
	startBtn.frame.Name = "Do_yutStart"
	local msgText = Ui.text(game, "", SX, BY + 32, SW - 4, { color = C.text, lines = 2, outline = true })
	local leaveBtn = Ui.button(game, W.leave, 6, h - 22, math.max(74, Ui.measure(W.leave) + 14), function()
		view.send("leave")
	end, { h = 18, font = "small" })
	leaveBtn.frame.Name = "Do_yutLeave"

	------------------------------------------------------------------ 이펙트(그림의 점) — 짐승이 판을 가로지른다 · 번쩍임 · 꽃가루 · 날아가는 말 · 큰 글
	local fx = {} -- { t0, dur, step(t), destroy() }
	local function addFx(dur: number, step: (number) -> (), destroy: () -> ())
		table.insert(fx, { t0 = os.clock(), dur = dur, step = step, destroy = destroy })
	end
	local function spark(x: number, y: number)
		local it = KitArt.new(shaker, "hit0", 80)
		addFx(0.3, function(t)
			it.set("hit" .. math.clamp(math.floor(t / 0.1), 0, 2), x, y, "c")
		end, it.destroy)
	end
	local function confetti(x: number, y: number, n: number)
		for i = 1, n do
			local a = (i * 2.399) % 6.283
			local v = 40 + (i * 37) % 60
			local vx, vy = math.cos(a) * v, -math.abs(math.sin(a)) * v - 40
			local b = Ui.box(sky, 0, 0, 2, if i % 3 == 0 then 1 else 2, BITS[(i - 1) % #BITS + 1])
			b.ZIndex = 96
			addFx(1.4, function(t)
				b.Position = UDim2.fromOffset(math.floor(x + vx * t), math.floor(y + vy * t + 85 * t * t))
				b.BackgroundTransparency = math.clamp((t - 0.9) / 0.5, 0, 1)
			end, function()
				b:Destroy()
			end)
		end
	end
	-- 떠오르는 글(그림의 점 (x, y)) · big = 큰 글씨
	local function pop(text: string, x: number, y: number, color: Color3, dur: number?, big: boolean?, bare: boolean?)
		local ww = 280
		local g = Ui.group(words, 0, 0, ww, 24, "Pop")
		g.ZIndex = 8
		if big and not bare then -- (밝은 말판 위에서도 읽히게 짙은 남색 판을 깐다)
			local tw = Ui.measure(text, "title") + 18
			local plate = Ui.box(g, math.floor((ww - tw) / 2), -5, tw, 26, NAVY, 0.12)
			Ui.box(plate, 0, 0, tw, 1, EDGE)
			Ui.box(plate, 0, 25, tw, 1, EDGE)
		end
		if big then
			Ui.text(g, text, 1, 1, ww, { font = "title", align = "center", color = Color3.fromRGB(14, 12, 26) })
		end
		Ui.text(g, text, 0, 0, ww, { font = if big then "title" else "body", align = "center", color = color, outline = not big })
		addFx(dur or 1, function(t)
			local rise = math.min(1, t / 0.18)
			g.Position = UDim2.fromOffset(math.floor(math.clamp(x * K - ww / 2, 0, w - ww)), math.floor(y * K - 10 - rise * 10 - t * 4))
		end, function()
			g:Destroy()
		end)
	end
	-- 도 개 걸 윷 모: 그 짐승이 판을 가로질러 달린다 + 큰 이름
	local function beast(r: number, again: boolean)
		local id = beastOf(r)
		local frames = KitArt.KIT.runs[id] or 1
		local it = KitArt.new(sky, "a_" .. id .. "_0", 94)
		local shade = Ui.box(sky, 0, 0, 26, 3, Color3.fromRGB(20, 14, 24), 0.6)
		shade.ZIndex = 93
		local dur = if r >= 4 then 1.3 else 1.1
		local mx, my = B.x + B.size / 2, B.y + B.size / 2
		-- 판을 가로지르는 남색 띠(위아래 금줄) — 그 위로 달린다
		local band = Ui.box(sky, B.x + 5, my - 24, B.size - 10, 46, NAVY, 0.1)
		band.ZIndex = 92
		Ui.box(band, 0, 0, B.size - 10, 1, EDGE)
		Ui.box(band, 0, 45, B.size - 10, 1, EDGE)
		addFx(dur, function(t)
			local u = t / dur
			local open = math.min(1, t / 0.12, (dur - t) / 0.12) -- (펼쳐졌다 접힌다)
			band.Size = UDim2.fromOffset(B.size - 10, math.max(2, math.floor(46 * open)))
			band.Position = UDim2.fromOffset(B.x + 5, math.floor(my - 1 - 23 * open))
			-- 달려 들어와 가운데서 조금 느려졌다가 달려 나간다
			local p = if u < 0.35 then u / 0.35 * 0.42 elseif u < 0.65 then 0.42 + (u - 0.35) / 0.3 * 0.16 else 0.58 + (u - 0.65) / 0.35 * 0.42
			local x0, x1 = B.x - 24, B.x + B.size + 24
			local x = if r < 0 then x1 + (x0 - x1) * p else x0 + (x1 - x0) * p
			it.set("a_" .. id .. "_" .. (math.floor(t * KitArt.KIT.runFps) % frames), x, my + 18, "b", r < 0)
			shade.Position = UDim2.fromOffset(math.floor(x - 13), my + 16)
		end, function()
			it.destroy()
			shade:Destroy()
			band:Destroy()
		end)
		pop(resName(r), mx, my - 6, if r >= 4 then C.gold elseif r < 0 then hex("#FFB0A0") else C.text, dur, true, true)
		if again then
			pop(W.again, mx, my + 26, C.accent, dur)
		end
		if r >= 4 then
			confetti(mx, my - 10, if r == 5 then 36 else 22)
			Music.sfx("fk_perf")
		end
	end
	-- 잡힌 말이 제 자리로 날아간다
	local function flyHome(seat: number, x: number, y: number, n: number)
		local it = KitArt.new(sky, "q" .. seat, 95)
		local tx, ty = L.side.x + 8, (SEATY + (seat - 0.5) * SH) / K
		addFx(0.8, function(t)
			local u = t / 0.8
			local odd = math.floor(t * 12) % 2 == 0
			it.set((if odd then "q" else "p") .. seat, x + (tx - x) * u, y + (ty - y) * u - math.sin(u * math.pi) * 46, "c", odd)
		end, it.destroy)
		if seatRows[seat] then
			seatRows[seat].hitT = os.clock() + 0.7
		end
		pop("-" .. n, x + 10, y - 2, C.red, 0.8)
	end
	local shakeT = -9

	------------------------------------------------------------------ 셈
	local function mySeat(): number?
		if not data or not data.seats then
			return nil
		end
		for i, s in data.seats do
			if s.uid == me and not s.bot then
				return i
			end
		end
		return nil
	end
	-- 규칙의 판처럼 쓸 것(갈 곳의 셈) — 받은 판의 말들 + 나온 윷
	local function rulesOf(st)
		local ps = {}
		for seat, row in st.pieces do
			local r = {}
			for k, p in row do
				r[k] = { at = p.at, route = p.route or 1, idx = p.idx or 0, goal = p.goal == true }
			end
			ps[seat] = r
		end
		return { pieces = ps, results = st.results or {} }
	end
	local function myTurn(): (boolean, string?)
		local st = data and data.st
		if not st or data.phase ~= "play" then
			return false, nil
		end
		local seat = st.order[st.turn]
		local s = data.seats[seat]
		return s ~= nil and s.uid == me and not s.bot and not s.gone, st.phase
	end
	local function nameOf(seat: number?): string
		local s = data and data.seats and seat and data.seats[seat]
		if not s then
			return ""
		end
		return s.name
	end

	-- 말들을 판에 놓는다(hideSeat · hideFrom = 옮기는 중이라 숨길 무리)
	local canMove = {} -- 지금 옮길 수 있는 내 말의 밭 { [밭] = true }(살짝 뛴다)
	local function placeTokens(st, hideSeat: number?, hideFrom: any)
		for seat = 1, D.seats do
			local row = st and st.pieces[seat]
			local first = {}
			local cnt = {}
			if row then
				for k, p in row do
					if p.at == "board" and p.spot ~= nil then
						cnt[p.spot] = (cnt[p.spot] or 0) + 1
						if not first[p.spot] then
							first[p.spot] = k
						end
					end
				end
			end
			for k = 1, D.pieces do
				local tk = tokens[seat][k]
				local p = row and row[k]
				local show = p ~= nil and p.at == "board" and first[p.spot] == k
				if show and hideSeat == seat and hideFrom == p.spot then
					show = false
				end
				tk.frame.Visible = show
				tk.spot = if show then p.spot else nil
				tk.count:show(show and cnt[p.spot] > 1)
				if show then
					local cx, cy = spotXY(p.spot)
					tk.frame.Position = UDim2.fromOffset(math.floor(cx - HIT / 2), math.floor(cy - HIT / 2))
					tk.frame.ZIndex = 20 + math.floor(cy / 6)
					tk.draw(false, 0, cnt[p.spot])
					if cnt[p.spot] > 1 then
						tk.count:set("x" .. cnt[p.spot])
						tk.count:move(math.floor((cx + 7) * K - 12), math.floor((cy - 16) * K))
					end
				end
			end
		end
	end

	-- 오른쪽 자리들: 사람 = 제 직업의 모습 · 컴퓨터 = 설날의 동무(호랑이 · 까치 · 복양이)
	local BOTS = { "pet_sl_tiger", "pet_sl_magpie", "pet_sl_lamb", "pet_sl_tiger" }
	local function faceOf(i: number, s): string
		if s.bot or not s.cls or not Sprite.has(s.cls) then
			return BOTS[i]
		end
		return s.cls
	end
	local function paintSeats(st)
		for i = 1, D.seats do
			local r = seatRows[i]
			local s = data and data.seats and data.seats[i]
			r.frame.Visible = s ~= nil
			if s then
				local who = faceOf(i, s)
				if r.who ~= who then
					r.who = who
					if r.sp then
						r.sp:destroy()
					end
					r.sp = Sprite.new(r.world, who, 2)
					local _, tall = WinterScene.sizeOf(who)
					r.feet = math.max((SH - 4) / r.ratio, tall + 1) -- (칸보다 큰 모습은 얼굴이 보이게 아래를 자른다)
				end
				local label = s.name
				if s.uid == data.host and not s.bot then
					label = label .. " (" .. W.host .. ")"
				end
				r.name:set(label)
				r.name:color(if s.uid == me and not s.bot then C.accent elseif s.gone then C.off else C.text)
				local row = st and st.pieces[i]
				-- 끝난 판 = 작은 말 대신 등수
				local place = nil
				if data.phase == "end" and st and st.ranks then
					for p, seat in st.ranks do
						if seat == i then
							place = p
						end
					end
				end
				for k = 1, D.pieces do -- (작은 말: 집 = 제 색 · 판 위 = 옅게 · 난 말 = 금빛)
					local p = row and row[k]
					local m = r.minis[k]
					if place then
						m.it.hide()
					elseif p and p.at ~= "home" and p.at ~= "board" then
						m.it.set("m0", m.x, m.y, "tl")
						m.it.fade(0)
					else
						m.it.set("m" .. i, m.x, m.y, "tl")
						m.it.fade(if p and p.at == "board" then 0.65 else 0)
					end
				end
				r.home:set(if place then Format.fill(W.rank, { n = place }) else "")
				r.home:color(if place == 1 then C.gold else C.dim)
				local turn = st ~= nil and data.phase == "play" and st.order[st.turn] == i
				r.glow.Visible = turn
				r.bg.BackgroundColor3 = if turn then Color3.fromRGB(58, 48, 30) else Color3.fromRGB(16, 18, 28)
				r.bg.BackgroundTransparency = if turn then 0.1 else 0.35
				r.turn = turn
			end
		end
	end

	-- 알림 한 줄(마지막 일)
	local function tell(ev)
		if typeof(ev) ~= "table" then
			return
		end
		local who = nameOf(ev.seat)
		if ev.kind == "start" then
			note, noteColor = W.began, C.accent
		elseif ev.kind == "throw" then
			local t = Format.fill(W.threw, { name = who, res = resName(ev.result) })
			if ev.again then
				t ..= " · " .. W.again
			end
			if ev.lost and #ev.lost > 0 and ev.passed then
				t = W.lost
			end
			note, noteColor = t, C.text
		elseif ev.kind == "move" then
			local t = Format.fill(W.threw, { name = who, res = resName(ev.result) })
			if ev.catch and #ev.catch > 0 then
				local whoC = nameOf(ev.catch[1].seat)
				if ev.seat == mySeat() then
					t = Format.fill(W.caught, { name = whoC })
				elseif ev.catch[1].seat == mySeat() then
					t = Format.fill(W.caughtBy, { name = who })
				else
					t = Format.fill(W.caughtOther, { name = who, who = whoC })
				end
			elseif (ev.out or 0) > 0 then
				t = Format.fill(W.out, { name = who })
			end
			if ev.win then
				t = Format.fill(W.winner, { name = who })
			end
			note, noteColor = t, if ev.catch and #ev.catch > 0 then C.gold else C.text
		elseif ev.kind == "leave" then
			note, noteColor = Format.fill(W.leftGame, { name = ev.name or "" }), C.dim
		end
	end

	-- 옮기기가 끝난 자리의 일: 잡기 · 업기 · 나기
	local function landed(ev, old)
		local path = ev.path
		local x, y = spotXY(path[#path])
		if ev.catch and #ev.catch > 0 then
			spark(x, y - 4)
			shakeT = os.clock()
			for _, c in ev.catch do
				flyHome(c.seat, x, y - 6, c.n or 1)
			end
			pop(W.catchPop, x, y - 20, C.gold, 1.1, true)
		elseif (ev.out or 0) > 0 then
			confetti(x, y - 6, 30)
			local crown = KitArt.new(sky, "crown", 96)
			local tx, ty = L.side.x + 30, (SEATY + (ev.seat - 0.4) * SH) / K
			addFx(0.9, function(t)
				local u = math.min(1, t / 0.8)
				crown.set("crown", x + (tx - x) * u, y + (ty - y) * u - math.sin(u * math.pi) * 40, "c")
			end, crown.destroy)
			pop(W.outPop, x - 14, y - 22, C.gold, 1.2, true)
			if seatRows[ev.seat] then
				seatRows[ev.seat].hopT = os.clock()
			end
			Music.sfx("fk_pouch")
		elseif old and ev.from ~= nil then
			for _, p in old.pieces[ev.seat] or {} do -- 제 말이 서 있던 밭에 섰다 = 업었다
				if p.at == "board" and p.spot == path[#path] and p.spot ~= ev.from then
					pop(W.stackPop, x, y - 20, C.accent, 1, true)
					spark(x, y - 4)
					break
				end
			end
		end
	end

	-- 이긴 사람(판이 끝났다): 판 위에 크게 서서 뛴다 · 꽃가루
	local champ = nil
	local function clearChamp()
		if champ then
			champ.sp:destroy()
			champ.frame:Destroy()
			champ = nil
		end
	end

	function view.paint()
		if not alive then
			return
		end
		local seated = data ~= nil and data.phase ~= "closed"
		lobby.Visible = not seated
		game.Visible = seated
		if not seated then
			clearChamp()
			status:set("")
			for k = 1, 4 do
				sticks[k].it.hide()
				sticks[k].shade.Visible = false
			end
			placeTokens(nil, nil, nil)
			for _, g in ghosts do
				g.frame.Visible = false
				g.from = nil
			end
			local n = #list
			noneText:show(n == 0)
			for i, r in rows do
				local t = list[i]
				local on = t ~= nil
				r.name:show(on)
				r.info:show(on)
				r.line.Visible = on
				r.btn.frame.Visible = on
				if t then
					r.name:set(t.host)
					r.info:set(if t.phase == "wait" then Format.fill(W.waiting, { n = t.n, max = t.max }) else W.playing)
					r.btn:setEnabled(t.phase == "wait" and t.n < t.max and not busy)
				end
			end
			lobbyMsg:set(note)
			lobbyMsg:color(noteColor)
			makeBtn:setEnabled(not busy)
			return
		end
		local st = data.st
		local my = mySeat()
		local mine, phase = myTurn()
		local waiting = data.phase == "wait"
		local host = data.host == me
		-- 맨 위 줄
		local line = ""
		if waiting then
			line = if #data.seats < D.minPlay then W.needMore elseif host then Format.fill(W.waiting, { n = #data.seats, max = D.seats }) else W.hostWait
		elseif data.phase == "play" and st then
			if mine then
				line = if phase == "throw" then W.turnMe else W.pickMe
			else
				line = Format.fill(W.turnOf, { name = nameOf(st.order[st.turn]) })
			end
			if dueAt then
				line ..= " · " .. Format.fill(W.left, { sec = math.max(0, math.ceil(dueAt - os.clock())) })
			end
		elseif data.phase == "end" and st then
			line = Format.fill(W.winner, { name = nameOf(st.winner) })
			if closeAt then
				line ..= " · " .. Format.fill(W.closeIn, { sec = math.max(0, math.ceil(closeAt - os.clock())) })
			end
		end
		status:set(line)
		status:color(if mine then C.accent else C.text)
		-- 자리 · 말
		paintSeats(st)
		local moving = anim and anim.kind == "move"
		if moving then
			placeTokens(anim.old, anim.ev.seat, anim.ev.from)
		else
			placeTokens(st, nil, nil)
		end
		-- 이긴 사람
		if data.phase == "end" and st and st.winner and not moving then
			if not champ then
				local s = data.seats[st.winner]
				local side = math.floor(B.size * K)
				local wf, ratio = WinterScene.world(over, math.floor(B.x * K), math.floor(B.y * K), side, side, L.champDot)
				wf.ZIndex = 6
				champ = { frame = wf, ratio = ratio, sp = Sprite.new(wf, faceOf(st.winner, s), 3), t0 = os.clock() }
				confetti(B.x + B.size / 2, B.y + 60, 44)
				pop(Format.fill(W.winner, { name = nameOf(st.winner) }), B.x + B.size / 2, B.y + 34, C.gold, 4, true)
				Music.sfx("rc_newbest")
			end
		elseif data.phase ~= "end" then
			clearChamp()
		end
		-- 윷가락 · 나온 윷
		local showSticks = data.phase == "play" -- (기다리는 판 · 끝난 판에는 윷가락이 없다)
		for k = 1, 4 do
			if not showSticks then
				sticks[k].it.hide()
			elseif not (anim and anim.kind == "throw") then
				setStick(k, sticks[k].flat)
			end
			sticks[k].shade.Visible = showSticks
		end
		resultText:show(showSticks)
		resultSub:show(showSticks)
		local results = (st and st.results) or {}
		if sel > #results then
			sel = 1
		end
		for i, c in chips do
			local r = results[i]
			local on = r ~= nil and not waiting and not (anim and anim.kind == "throw") -- (구르는 동안에는 나온 윷도 감춘다)
			c.b.frame.Visible = on
			if r and on then
				c.b:setText(resName(r))
				c.b:setMain(i == sel and mine and phase == "move")
				c.b:setEnabled(mine and phase == "move" and not busy)
				c.face.set("h_" .. beastOf(r), c.x, c.y + 3, "b")
			else
				c.face.hide()
			end
		end
		-- 갈 곳
		for _, g in ghosts do
			g.frame.Visible = false
			g.from = nil
		end
		table.clear(canMove)
		local homeLeft = false
		if my and st then
			for _, p in st.pieces[my] do
				if p.at == "home" then
					homeLeft = true
				end
			end
		end
		local canNew = false
		if mine and phase == "move" and st and my and results[sel] and not moving then
			local moves = Yut.moves(rulesOf(st), my, sel)
			local gi = 0
			for _, m in moves do
				if m.from == "new" then
					canNew = true
				else
					canMove[m.from] = true
				end
				gi += 1
				local g = ghosts[gi]
				if g then
					local spot = if m.to == "goal" then 0 else m.to
					local cx, cy = spotXY(spot :: number)
					g.frame.Position = UDim2.fromOffset(math.floor(cx - HIT / 2), math.floor(cy - HIT / 2))
					g.frame.Visible = true
					g.from = m.from
					g.big = bigSet[spot] == true
					g.lit.set(if g.big then "b1" else "s1", HIT / 2, HIT / 2, "c")
					g.horse.set("p" .. my, HIT / 2, HIT / 2 + 6, "b")
					if m.to == "goal" then
						g.flag.set("crown", HIT / 2, 2, "c")
					else
						g.flag.hide()
					end
				end
			end
		end
		-- 단추
		throwBtn.frame.Visible = not waiting and data.phase == "play"
		throwBtn:setEnabled(mine and phase == "throw" and not busy and not (anim and anim.kind == "throw"))
		newBtn.frame.Visible = not waiting and data.phase == "play"
		newBtn:setEnabled(canNew and homeLeft and not busy)
		botBtn.frame.Visible = waiting and host
		botOutBtn.frame.Visible = waiting and host
		startBtn.frame.Visible = waiting and host
		botBtn:setEnabled(#data.seats < D.seats and not busy)
		local anyBot = false
		for _, s in data.seats do
			if s.bot then
				anyBot = true
			end
		end
		botOutBtn:setEnabled(anyBot and not busy)
		startBtn:setEnabled(#data.seats >= D.minPlay and not busy)
		-- 알림 두 줄: 마지막 일 · 끝난 판이면 「이긴 판 n」(센 판) 또는 「사람 둘 이상이 끝까지 둔 판만 셉니다」(이긴 사람은 맨 위 줄에 있다 — 두 줄 칸에 셋을 적으면 잘린다: 시험 248)
		local msg = note
		if data.phase == "end" then
			if data.counted == false then
				msg = W.noCount
			elseif typeof(data.wins) == "table" and my and typeof(data.wins[my]) == "number" then
				msg = Format.fill(W.countWin, { n = data.wins[my] })
			end
		end
		msgText:set(msg)
		msgText:color(noteColor)
		leaveBtn:setEnabled(not busy)
	end

	-- 서버가 보낸 내 판을 받는다(YutState · 요청의 대답)
	function view.take(v)
		if not alive or typeof(v) ~= "table" then
			return
		end
		if v.phase == "closed" then
			data, anim, dueAt, closeAt = nil, nil, nil, nil
			mover.frame.Visible = false
			view.paint()
			view.send("list")
			return
		end
		local old = data and data.st
		data = v
		dueAt = if typeof(v.left) == "number" then os.clock() + v.left else nil
		closeAt = if typeof(v.close) == "number" then os.clock() + v.close else nil
		local ev = v.ev
		if typeof(ev) == "table" and ev.n ~= lastN then
			lastN = ev.n
			if ev.kind == "throw" then
				note = "" -- (결과의 글은 윷가락이 멈춘 뒤에 — 먼저 적으면 던지는 재미가 없다: 2026-12-30 S916)
			else
				tell(ev)
			end
			mover.frame.Visible = false
			if ev.kind == "throw" then
				anim = { kind = "throw", t0 = os.clock(), ev = ev, down = {} }
				if seatRows[ev.seat] then
					seatRows[ev.seat].hopT = os.clock()
				end
				Music.sfx("yt_throw")
			elseif ev.kind == "move" and old and typeof(ev.path) == "table" and #ev.path > 0 then
				anim = { kind = "move", t0 = os.clock(), ev = ev, old = old, step = -1 }
				Music.sfx(if ev.catch and #ev.catch > 0 then "yt_catch" else "yt_move")
			end
		end
		view.paint()
	end

	-- 서버에 보낸다(대답의 판 · 목록으로 다시 그린다)
	function view.send(action: string, a: any, b: any)
		if busy and action ~= "list" then
			return
		end
		if action ~= "list" then
			busy = true
			view.paint()
		end
		task.spawn(function()
			local ok, r = pcall(Net.Invoke, "Yut", action, a, b)
			if action ~= "list" then
				busy = false
			end
			if not alive then
				return
			end
			if ok and typeof(r) == "table" then
				list = if typeof(r.list) == "table" then r.list else list
				if typeof(r.msg) == "string" then
					note, noteColor = r.msg, C.red
				end
				if typeof(r.view) == "table" then
					if not data or (r.view.seq or 0) >= (data.seq or 0) then
						view.take(r.view)
						return
					end
				else
					data, anim, dueAt, closeAt = nil, nil, nil, nil -- (서버에 내 판이 없다 — 일어났거나 닫혔다)
				end
			end
			view.paint()
		end)
	end

	-- 매 장: 윷가락이 솟아 구르다 떨어지고 · 말이 밭마다 폴짝 뛰고 · 이펙트 · 남은 초
	local lastSec = -1
	local LAND = 0.78 -- 던지고 이만큼 뒤에 떨어진다(그 뒤 throwShow까지 튀다 멈춘다)
	local DRIFT = { -26, -9, 8, 22 }
	local function throwStep(t: number)
		for k = 1, 4 do
			local tk = t - (k - 1) * 0.05
			local final = anim.ev.sticks and anim.ev.sticks[k] == true
			if tk < 0 then
				setStick(k, sticks[k].flat)
			elseif tk < LAND then
				local u = tk / LAND
				local spin = math.floor((1 - (1 - u) ^ 2) * (13 + k * 2)) -- (처음에 빠르고 차차 느리게 구른다)
				local face = if u > 0.86 then final else (math.floor(tk * 15 + k) % 2 == 0)
				setStick(k, face, if u > 0.95 then 0 else spin, math.sin(u * math.pi) * DRIFT[k], 4 * 74 * u * (1 - u))
			else
				if not anim.down[k] then
					anim.down[k] = true
					local s = sticks[k]
					local puff = KitArt.new(art, "hit2", 89)
					puff.fade(0.35)
					addFx(0.16, function()
						puff.set("hit2", s.x, s.y + 18, "c")
					end, puff.destroy)
				end
				local b = math.min(1, (tk - LAND) / 0.22)
				setStick(k, final, if b >= 0.5 then 0 elseif k % 2 == 0 then 1 else 7, 0, 4 * 9 * b * (1 - b))
			end
		end
	end
	local function moveStep(now: number)
		local ev = anim.ev
		local path = ev.path
		local f = (now - anim.t0) / D.stepSec
		if f >= #path then
			mover.frame.Visible = false
			local old = anim.old
			anim = nil
			view.paint()
			landed(ev, old)
			return
		end
		local i = math.floor(f)
		local frac = f - i
		local function at(n: number): number
			if n <= 0 then
				return if ev.from == "new" then 0 else ev.from
			end
			return path[n]
		end
		local ax, ay = spotXY(at(i))
		local bx, by = spotXY(at(i + 1))
		local x = ax + (bx - ax) * frac
		local y = ay + (by - ay) * frac
		mover.seat = ev.seat
		mover.draw(frac < 0.8, math.sin(math.min(1, frac / 0.85) * math.pi) * 11, ev.stack or 1, bx < ax)
		mover.frame.Position = UDim2.fromOffset(math.floor(x - HIT / 2), math.floor(y - HIT / 2))
		mover.frame.Visible = true
		if anim.step ~= i then -- 밟고 지나간 밭에 잠깐 불이 켜진다
			anim.step = i
			local part = if bigSet[at(i)] then "b1" else "s1"
			local lit = KitArt.new(shaker, part, 10)
			lit.set(part, ax, ay, "c")
			addFx(0.35, function(q)
				lit.fade(math.clamp(q / 0.35, 0, 1))
			end, lit.destroy)
		end
	end
	local function seatStep(now: number)
		for _, r in seatRows do
			if r.sp and r.frame.Visible then
				local clip, lift = "idle", 0
				if now - r.hopT < 0.45 then
					clip, lift = "jump", math.sin((now - r.hopT) / 0.45 * math.pi) * 5
				elseif r.hitT <= now and now - r.hitT < 0.5 and r.sp.char.clips.hit then
					clip = "hit"
				elseif r.turn then
					lift = math.max(0, math.sin(now * 6)) * 1.5
				end
				if not r.sp.char.clips[clip] then
					clip = "idle"
				end
				r.sp:set(clip, Sprite.frameAt(r.sp.char, clip, now - born, false), 14 / r.ratio, r.feet - lift, 1, 1 / Sprite.sizeOn(r.sp.char.size or 1))
			end
		end
		if champ then
			local u = ((now - champ.t0) % 0.7) / 0.7
			local clip = if champ.sp.char.clips.jump and u < 0.6 then "jump" else "idle"
			local side = B.size * K / champ.ratio
			local lift = if u < 0.6 then math.sin(u / 0.6 * math.pi) * 8 else 0
			champ.sp:set(clip, if clip == "jump" then 1 else Sprite.frameAt(champ.sp.char, "idle", now - born, false), side / 2, side * 0.74 - lift, 1, 1 / Sprite.sizeOn(champ.sp.char.size or 1))
		end
	end
	local function frame(dt: number)
		if not alive then
			return
		end
		local now = os.clock()
		if anim and anim.kind == "throw" then
			local t = now - anim.t0
			if t < D.throwShow then
				throwStep(t)
				resultText:set("")
				resultSub:set("")
			else
				for k = 1, 4 do
					setStick(k, anim.ev.sticks and anim.ev.sticks[k] == true)
				end
				resultText:set(resName(anim.ev.result))
				resultSub:set(if anim.ev.again then W.again else "")
				beast(anim.ev.result, anim.ev.again == true)
				tell(anim.ev)
				anim = nil
				view.paint()
			end
		elseif anim and anim.kind == "move" then
			moveStep(now)
		end
		-- 옮길 수 있는 내 말은 살짝 뛰고 · 갈 곳의 불은 숨쉰다
		local wave = (math.sin(now * 5) + 1) / 2
		for _, g in ghosts do
			if g.frame.Visible then
				g.lit.fade(0.12 + 0.18 * wave)
				g.horse.fade(0.35 + 0.2 * wave)
			end
		end
		local my = if data and data.phase == "play" then mySeat() else nil
		if my then
			for _, tk in tokens[my] do
				if tk.frame.Visible and tk.spot ~= nil then
					tk.draw(false, if canMove[tk.spot] then math.max(0, math.sin(now * 7)) * 3 else 0, tk.n)
				end
			end
		end
		seatStep(now)
		local sh = now - shakeT
		shaker.Position = UDim2.fromOffset(if sh >= 0 and sh < 0.24 then (if math.floor(sh * 25) % 2 == 0 then 1 else -1) else 0, 0)
		for i = #fx, 1, -1 do
			local e = fx[i]
			local t = now - e.t0
			if t >= e.dur then
				table.remove(fx, i)
				e.destroy()
			else
				e.step(t)
			end
		end
		-- 남은 초가 바뀌면 맨 위 줄을 다시
		local sec = if dueAt then math.ceil(dueAt - now) elseif closeAt then math.ceil(closeAt - now) else -1
		if sec ~= lastSec then
			lastSec = sec
			view.paint()
		end
		-- 목록은 2초마다
		if not data then
			pollT += dt
			if pollT >= 2 then
				pollT = 0
				view.send("list")
			end
		end
	end
	local bindName = "YutWindow" .. tostring(math.random(1, 1e9))
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value, frame)

	function view.refresh(_me) end
	function view.destroy()
		alive = false
		if current == view then
			current = nil
		end
		pcall(function()
			RunService:UnbindFromRenderStep(bindName)
		end)
	end

	current = view
	-- 처음: 받아 둔 내 판이 있으면 그것부터 · 서버에 목록과 내 판을 묻는다
	if YutWindow.last and YutWindow.last.phase ~= "closed" then
		view.take(YutWindow.last)
	else
		view.paint()
	end
	view.send("list")
	return view
end

return YutWindow
