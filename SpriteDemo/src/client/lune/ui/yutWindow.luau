-- 윷놀이 창 — 메뉴 → 「함께」 → 「윷놀이」(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로").
--  판에 앉지 않았으면 = 열린 판 목록(「앉기」) · 「판 만들기」 · 「힘 보기」. 앉았으면 = 가운데 말판 · 양옆에 사람마다의 판 · 아래에 나온 윷과 금빛 단추 · 맨 아래 띠에 글 한 줄.
--  2026-12-30 S920 사용자 "윷놀이는 메이플 초능략윷놀이 참고하고 / 디자인도 참고해 말은 원래본인캐릭터 귀여운버전으로 만들어서 말로쓰고":
--   ① 그림 = yut_bg2(두 사람) · yut_bg4(서너 사람 · 기다리는 판) — 자리는 공방 design/yut.js look(점 320 x 180) ② 말 = 여섯 직업의 귀여운 모습(yut_tok — 서기 · 뛰기 · 기뻐하기 · 잡힘 열두 장씩) · 컴퓨터 = 호랑이 · 까치 · 복양이
--   ③ 「달의 힘」: 힘 칸을 누르면 설명 → 「쓰기」 → (고를 것이 있으면) 판에서 고른다 → 서버 "power".
--  내 차례에 옮길 때: 나온 윷(구멍의 짐승 얼굴)을 고르면 옮길 수 있는 말마다 「갈 곳」에 테가 켜지고 내 말이 옅게 선다 → 내 말이나 그 테를 누르면 옮긴다(새 말 = 내 판의 기다리는 말).
--  서버 server/lune/modules/yutGame.luau(Net "Yut" — 돌려받는 것 { ok, msg, list, view } · 판이 바뀌면 "YutState"로 앉은 사람 모두에게) ·
--  규칙 = shared/lune/sim/yut.luau(갈 곳 · 고를 것의 셈도 같은 것) · 수 · 글 · 치수 = 공방 design/yut.js(data/yut.generated).
--  창이 닫혀 있을 때 내 판이 시작되면 창이 저절로 열린다(YutWindow.init — boot가 한 번 부른다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local lune = ReplicatedStorage.shared.lune
local Format = require(lune.ui.format)
local Net = require(lune.net.net)
local Yut = require(lune.sim.yut)
local ASSETS = require(lune.data["assets.generated"])
local Ui = require(script.Parent.ui)
local KitArt = require(script.Parent.Parent.kitArt) -- 윷가락 · 달리는 짐승의 그림(2026-12-30 S916)
local Stage = require(script.Parent.Parent.stage)
local Music = require(script.Parent.Parent.music) -- 윷가락 · 말의 소리(2026-12-23 S846 「설날 대축제」)

local D = Yut.D
local W = D.words
local L = D.look
local B = L.board
local ART = D.art
local PART = ART.kit.parts
local TOK = ART.tok
local C = Ui.COLOR
local VW, VH = D.view[1], D.view[2]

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
local NAVY = hex("#141a3a") -- 큰 글 · 짐승이 달리는 띠의 바탕
local WOOD = hex("#4a1f1a") -- 금빛 단추 위의 글
local VIOLET, ORANGE = hex("#b79cff"), hex("#ffb35c")
local BITS = { hex("#E5534B"), hex("#F2C44C"), hex("#4C9A5E"), hex("#4C7FD0"), hex("#F3EEDD") } -- 색종이
local TOKID = {}
for i, id in TOK.order do
	TOKID[id] = i - 1
end
local CLIP = { idle = 0, hop = 1, joy = 2, hit = 3 }
local BOTS = { "tiger", "magpie", "lamb", "tiger" } -- 컴퓨터의 말(자리마다)

-- 놀이판의 배율: 그림 320 x 180점이 창에 드는 가장 큰 정수 화소의 배율(한 점 = K 창 점). 손가락 화면(스마트폰 — 화소가 잘다)은 1/4 화소까지
local function scaleOf(): (number, number)
	local ui = math.max(0.1, Stage.uiScale)
	local w, h = (Stage.uiW or 960) - 40, (Stage.uiH or 540) - 66 - L.strip
	local px = math.min(L.cap, w / VW, h / VH) * ui
	if px < 3 and Stage.touchLike and Stage.touchLike() then
		px = math.max(1, math.floor(px * 4) / 4)
	else
		px = math.max(1, math.floor(px + 0.02))
	end
	return px / ui, px
end

function YutWindow.size(): (number, number)
	local k = scaleOf()
	return math.floor(VW * k + 0.5), math.floor(VH * k + 0.5) + L.strip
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

-- 결과의 이름(빽도 · 도 ~ 모 · 뒤로 n칸)
local function resName(r: number): string
	return Yut.nameOf(r)
end
-- 도 개 걸 윷 모 = 돼지 · 개 · 양 · 소 · 말(뒤로 = 거꾸로 달린다)
local BEAST = { "pig", "dog", "sheep", "cow", "horse" }
local function beastOf(r: number): string
	return BEAST[math.clamp(math.abs(r), 1, 5)]
end
local function coinOf(r: number): string
	return if r == Yut.BACKDO then "res_rb" else "res_r" .. math.clamp(math.abs(r), 1, 5)
end

-- 밭의 가운데(그림의 점)
local function spotXY(spot: number): (number, number)
	local p = D.spots[spot + 1]
	return B.x + p[1] * B.inner, B.y + p[2] * B.inner
end

function YutWindow.build(body: Frame, _ctx, w: number, h: number)
	local view = {}
	local alive = true
	local me = Players.LocalPlayer and Players.LocalPlayer.UserId or 0
	local data = nil -- 내 판(서버의 viewOf) — nil이면 목록
	local list = {} -- 열린 판들
	local sel = 1 -- 고른 나온 윷
	local busy = false
	local note, noteColor, noteT = "", C.dim, -9
	local dueAt, dueLen, closeAt = nil, 1, nil -- 남은 초를 받은 때로 센 끝
	local anim = nil -- { kind = "throw" | "beast" | "move" | "power", t0, ev, old = 바뀌기 전의 판 }
	local lastN = nil -- 받은 마지막 일의 번호
	local pollT = 0
	local pick = nil -- 힘을 쓰려고 고르는 중: { id, need = { … }, step, tar = {} }
	local K = w / VW
	local px = math.max(1, K * math.max(0.1, Stage.uiScale))
	local born = os.clock()
	-- 판의 점의 m배로 그리는 그림의 배율(정수 화소로 — 점이 고르게)
	local function snap(m: number): number
		if px < 3 and px % 1 ~= 0 then
			return m
		end
		return math.max(1, math.floor(m * px + 0.5)) / px
	end

	------------------------------------------------------------------ 층(그림 = 점 320 x 180을 K배 · 글과 단추 = 창의 점)
	local function artLayer(name: string, z: number): Frame
		local g = Ui.group(body, 0, 0, VW, VH, name)
		g.ZIndex = z
		g.ClipsDescendants = name == "Sky" -- (말은 맨 윗줄에서 뿔이 판 밖으로 조금 나온다 — 자르지 않는다)
		local s = Instance.new("UIScale")
		s.Scale = K
		s.Parent = g
		return g
	end
	local art = artLayer("Art", 1)
	local back = KitArt.image(art, "Board", ART.bg4, 0, 0, VW, VH, 1)
	if px < 3 then -- (그림은 한 점에 3화소 — 그보다 작게 그릴 때는 부드럽게 줄인다)
		back.ResampleMode = Enum.ResamplerMode.Default
	end
	local table_ = Ui.group(art, 0, 0, VW, VH, "Table") -- (잡을 때 판이 덜컹한다)
	table_.ZIndex = 2
	local over = Ui.group(body, 0, 0, w, h, "Over")
	over.ZIndex = 2
	local sky = artLayer("Sky", 3) -- 던진 윷가락 · 달리는 짐승 · 날아가는 말 · 꽃가루
	local words = Ui.group(body, 0, 0, w, h, "Words")
	words.ZIndex = 4

	local function at(f: any, x: number, y: number)
		f.Position = UDim2.fromScale(x / VW, y / VH)
	end
	-- 조각 하나(yut_kit): 닻 = 그림의 가운데(ay를 주면 그 높이)
	--  raw = 배율을 그대로(창의 점 위에 놓는 그림 — 설명 판의 아이콘)
	local function part(parent: Instance, name: string, z: number, m: number?, ay: number?, raw: boolean?)
		local label = Instance.new("ImageLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ScaleType = Enum.ScaleType.Stretch
		label.Image = ASSETS[ART.kit.img] or ""
		label.AnchorPoint = Vector2.new(0.5, ay or 0.5)
		label.ZIndex = z
		label.Parent = parent
		local scale = Instance.new("UIScale")
		scale.Scale = if raw then m or 1 else snap(m or 1)
		scale.Parent = label
		local it = { label = label, part = nil :: string? }
		function it.set(n: string)
			if it.part ~= n then
				local p = PART[n]
				it.part = n
				label.ImageRectOffset = Vector2.new(p[1], p[2])
				label.ImageRectSize = Vector2.new(p[3], p[4])
				label.Size = UDim2.fromOffset(p[3], p[4])
			end
		end
		function it.at(x: number, y: number)
			at(label, x, y)
		end
		function it.show(on: boolean)
			label.Visible = on
		end
		function it.color(c: Color3)
			label.ImageColor3 = c
		end
		function it.fade(t: number)
			label.ImageTransparency = t
		end
		function it.size(q: number)
			scale.Scale = snap(q)
		end
		function it.destroy()
			label:Destroy()
		end
		it.set(name)
		return it
	end
	-- 말 하나(yut_tok): 닻 = 발의 가운데
	local function token(parent: Instance, z: number, m: number)
		local label = Instance.new("ImageLabel")
		label.Name = "Tok"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ScaleType = Enum.ScaleType.Stretch
		label.Image = ASSETS[TOK.img] or ""
		label.AnchorPoint = Vector2.new(TOK.ax / TOK.cw, TOK.ay / TOK.ch)
		label.Size = UDim2.fromOffset(TOK.cw, TOK.ch)
		label.ImageRectSize = Vector2.new(TOK.cw, TOK.ch)
		label.ZIndex = z
		label.Parent = parent
		local scale = Instance.new("UIScale")
		scale.Scale = snap(m)
		scale.Parent = label
		local it = { label = label, cell = -1, flip = false }
		-- who = 말의 이름 · clip = idle · hop · joy · hit · f = 장(0부터)
		function it.set(who: string, clip: string, f: number, flip: boolean?)
			local cell = (TOKID[who] or 0) * TOK.n * 4 + CLIP[clip] * TOK.n + f % TOK.n
			local fl = flip == true
			if it.cell ~= cell or it.flip ~= fl then
				it.cell, it.flip = cell, fl
				local x, y = cell % TOK.cols * TOK.cw, math.floor(cell / TOK.cols) * TOK.ch
				label.ImageRectOffset = Vector2.new(if fl then x + TOK.cw else x, y)
				label.ImageRectSize = Vector2.new(if fl then -TOK.cw else TOK.cw, TOK.ch)
			end
		end
		function it.at(x: number, y: number)
			at(label, x, y)
		end
		function it.show(on: boolean)
			label.Visible = on
		end
		function it.fade(t: number)
			label.ImageTransparency = t
		end
		function it.color(c: Color3)
			label.ImageColor3 = c
		end
		function it.size(q: number)
			scale.Scale = snap(q)
		end
		function it.destroy()
			label:Destroy()
		end
		return it
	end
	local WHITE = Color3.new(1, 1, 1)
	local function iconScale(m: number): number -- 창의 점 위의 아이콘: 정수 화소
		local ui = math.max(0.1, Stage.uiScale)
		return math.max(1, math.floor(m * ui + 0.5)) / ui
	end

	------------------------------------------------------------------ 목록
	local lobby = Ui.group(over, 0, 0, w, h, "Lobby")
	local PADX = math.floor(14 * K)
	local lw = w - PADX * 2
	local LH = h - L.strip
	do
		local plate = Ui.box(lobby, PADX - 10, 8, lw + 20, LH - 16, Color3.fromRGB(14, 14, 28), 0.08)
		Ui.box(plate, 0, 0, lw + 20, 1, EDGE)
		Ui.box(plate, 0, LH - 17, lw + 20, 1, EDGE)
	end
	Ui.text(lobby, W.rules, PADX, 16, lw, { color = C.dim, lines = 2, line = 12 })
	Ui.text(lobby, W.powerGive, PADX, 41, lw, { color = VIOLET, lines = 1 })
	local ROWY = 58
	local rowsN = math.min(D.maxTables, math.floor((LH - ROWY - 46) / L.lobbyRow))
	local noneText = Ui.text(lobby, W.none, PADX, ROWY + 12, lw, { color = C.text })
	local rows = {}
	for i = 1, rowsN do
		local y = ROWY + (i - 1) * L.lobbyRow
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
	local lobbyMsg = Ui.text(lobby, "", PADX, LH - 34, lw - 226, { color = C.dim })
	local makeBtn = Ui.button(lobby, W.make, PADX + lw - 104, LH - 42, 104, function()
		view.send("make")
	end, { main = true, h = 24 })
	makeBtn.frame.Name = "Do_yutMake"
	local lobbyHelp = Ui.button(lobby, W.help, PADX + lw - 214, LH - 42, 104, function()
		view.help(true)
	end, { h = 24 })
	lobbyHelp.frame.Name = "Do_yutHelpLobby"

	local parade = {}
	for i, id in { "axion", "riven", "reaper", "mooni", "salamander", "tiger", "magpie", "lamb" } do
		local tk = token(sky, 20, 1)
		tk.at(VW * (i - 0.5) / 8 * 0.86 + VW * 0.07, 126)
		tk.show(false)
		parade[i] = { tk = tk, who = id }
	end

	------------------------------------------------------------------ 말판: 함정 · 갈 곳 · 말
	local game = Ui.group(over, 0, 0, w, h, "Game")
	local bigSet = {}
	for _, s in D.big do
		bigSet[s] = true
	end
	local HIT = B.hit
	local TOKM = L.tok
	-- 「달빛 문」 · 「폭죽 함정」이 놓인 밭
	local marks = {}
	for i = 1, 6 do
		marks[i] = part(table_, "gate_6", 12, 0.62, 40 / 44)
		marks[i].show(false)
	end
	-- 갈 곳(내 차례에 고른 윷으로 옮길 수 있는 말마다 하나): 테가 켜지고 그 위에 내 말이 옅게 선다 — 누르면 옮긴다
	local ghosts = {}
	for i = 1, 6 do
		local g = Ui.group(table_, 0, 0, HIT, HIT, "Ghost" .. i)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.ZIndex = 60
		local ring = part(table_, "aim", 13, 1)
		ring.show(false)
		local tk = token(table_, 61, TOKM)
		tk.show(false)
		local hit = Ui.hit(g)
		g.Visible = false
		ghosts[i] = { frame = g, from = nil, ring = ring, tk = tk, x = 0, y = 0 }
		hit.Activated:Connect(function()
			local q = ghosts[i]
			if q.from ~= nil then
				view.send("move", sel, q.from)
			end
		end)
	end
	local canMove = {} -- 지금 옮길 수 있는 내 말의 밭 { [밭] = true }(뛴다 · 화살 · 눌린다)
	-- 말(자리마다 넷 — 같은 밭의 말은 맨 앞 하나가 뒤의 말들을 업고 선다 · 수를 적는다)
	local function makePiece(name: string)
		local p = { base = part(table_, "base", 14, TOKM), backs = {}, tk = token(table_, 24, TOKM), who = "axion", n = 1, seat = 1 }
		for i = 1, 3 do
			p.backs[i] = token(table_, 24 - i, TOKM)
			p.backs[i].color(Color3.fromRGB(170, 170, 185))
		end
		function p.show(on: boolean)
			p.base.show(on)
			p.tk.show(on)
			for i = 1, 3 do
				p.backs[i].show(on and p.n > i)
			end
		end
		-- (x, y) = 밭의 가운데 · lift = 떠오른 점
		function p.draw(x: number, y: number, lift: number, clip: string, f: number, flip: boolean?)
			local z = 20 + math.floor(y / 4)
			p.base.at(x, y + 3)
			p.base.color(SEAT[p.seat])
			p.base.fade(math.clamp(0.1 + lift / 40, 0, 0.7))
			p.tk.set(p.who, clip, f, flip)
			p.tk.at(x, y + 5 - lift)
			p.tk.label.ZIndex = z + 4
			for i = 1, 3 do
				if p.n > i then
					p.backs[i].set(p.who, clip, f + i * 3, flip)
					p.backs[i].at(x - i * 4, y + 5 - lift - i * 3)
					p.backs[i].label.ZIndex = z + 4 - i
				end
			end
		end
		p.show(false)
		p.name = name
		return p
	end
	local tokens = {}
	for seat = 1, D.seats do
		tokens[seat] = {}
		for k = 1, D.pieces do
			local p = makePiece("Piece" .. seat .. "_" .. k)
			p.seat = seat
			p.phase = ((seat * 5 + k * 3) % TOK.n)
			local g = Ui.group(table_, 0, 0, HIT, HIT, p.name)
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.ZIndex = 40
			g.Visible = false
			p.frame = g
			p.spot = nil
			local hit = Ui.hit(g)
			p.count = Ui.text(game, "", 0, 0, 26, { font = "body", color = C.gold, align = "center", outline = true }) -- 업은 수(창의 점)
			p.arrow = part(table_, "down", 70, 0.8)
			p.arrow.show(false)
			tokens[seat][k] = p
			hit.Activated:Connect(function()
				if p.spot == nil then
					return
				end
				if pick then
					view.picked(if seat == view.mySeat() then "mine" else "foe", seat, p.spot)
				elseif seat == view.mySeat() and canMove[p.spot] then -- (윷이 구르는 동안에는 canMove가 비어 있다 — 결과를 보기 전에 옮겨지지 않게: 2026-12-30 S921)
					view.send("move", sel, p.spot)
				end
			end)
		end
	end
	local mover = makePiece("Mover")
	-- 힘을 쓸 때 고르는 테(밭마다 하나 — 내 말 · 상대 말 · 빈 밭)
	local aims = {}
	for i = 1, #D.spots do
		local g = Ui.group(table_, 0, 0, HIT, HIT, "Aim" .. i)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.ZIndex = 66
		g.Visible = false
		at(g, spotXY(i - 1))
		local big = bigSet[i - 1] == true
		local ring = part(table_, if big then "aim" else "aim2", 65, 1)
		ring.at(spotXY(i - 1))
		ring.show(false)
		ring.color(ORANGE)
		local hit = Ui.hit(g)
		local a = { frame = g, ring = ring, kind = nil, seat = nil }
		aims[i] = a
		hit.Activated:Connect(function()
			if pick and a.kind then
				view.picked(a.kind, a.seat, i - 1)
			end
		end)
	end

	------------------------------------------------------------------ 양옆: 사람마다의 판(두 벌 — 둘이 두는 판 · 서넛이 두는 판)
	local panels = {}
	local function makePanel(set: any, i: number, tag: string)
		local ox, oy = set.at[i][1], set.at[i][2]
		local g = Ui.group(table_, 0, 0, VW, VH, "Panel" .. tag .. i) -- 그림
		g.Visible = false
		local t = Ui.group(game, 0, 0, w, h, "Seat" .. tag .. i) -- 글 · 누르는 칸
		t.Visible = false
		local p = { art = g, txt = t, set = set, seat = nil, minis = {}, pow = {}, hopT = -9, hitT = -9 }
		-- 차례의 테
		local f = set.frame
		p.glow = {}
		for n, r in { { f[1], f[2], f[3], 1 }, { f[1], f[2] + f[4] - 1, f[3], 1 }, { f[1], f[2], 1, f[4] }, { f[1] + f[3] - 1, f[2], 1, f[4] } } do
			p.glow[n] = Ui.box(g, ox + r[1], oy + r[2], r[3], r[4], C.accent)
			p.glow[n].ZIndex = 3
		end
		-- 모습의 창
		local win = Ui.group(g, ox + set.win[1], oy + set.win[2], set.win[3], set.win[4], "Win")
		win.ClipsDescendants = true
		win.ZIndex = 4
		p.disc = part(win, "base", 1, set.big)
		p.face = token(win, 2, set.big)
		p.fx, p.fy = set.win[3] / 2, set.win[4] - (if set == L.two then 8 else 5)
		-- (이 창의 점으로 — 창의 크기로 나눈다)
		p.disc.label.Position = UDim2.fromScale(p.fx / set.win[3], (p.fy - 1) / set.win[4])
		-- 남은 시간
		p.timeW = set.time[3]
		p.time = Ui.box(g, ox + set.time[1], oy + set.time[2], set.time[3], set.time[4], C.accent)
		p.time.ZIndex = 4
		-- 힘 두 칸
		for n, kind in { "y", "h" } do
			local r = set.pow[n]
			local cx, cy = ox + r[1] + r[3] / 2, oy + r[2] + r[4] / 2
			local ic = part(g, "pw_q", 5, set.icon)
			ic.at(cx, cy)
			local ring = {}
			for q, e in { { r[1] - 1, r[2] - 1, r[3] + 2, 1 }, { r[1] - 1, r[2] + r[4], r[3] + 2, 1 }, { r[1] - 1, r[2] - 1, 1, r[4] + 2 }, { r[1] + r[3], r[2] - 1, 1, r[4] + 2 } } do
				ring[q] = Ui.box(g, ox + e[1], oy + e[2], e[3], e[4], C.gold)
				ring[q].ZIndex = 6
			end
			local hitF = Ui.group(t, math.floor((ox + r[1]) * K), math.floor((oy + r[2]) * K), math.floor(r[3] * K), math.floor(r[4] * K), "Do_yutPow" .. tag .. i .. kind)
			Ui.hit(hitF).Activated:Connect(function()
				if p.seat then
					view.detail(p.seat, kind)
				end
			end)
			p.pow[kind] = { icon = ic, ring = ring, frame = hitF }
		end
		-- 말 넷(기다리는 말 = 또렷이 · 판 위의 말 = 옅게 · 난 말 = 기뻐한다)
		for k = 1, D.pieces do
			local r = set.cells[k]
			local cx, by = ox + r[1] + r[3] / 2, oy + r[2] + r[4] - 1
			local tk = token(g, 5, set.mini)
			tk.at(cx, by)
			local arrow = part(g, "down", 7, 0.7)
			arrow.show(false)
			local hitF = Ui.group(t, math.floor((ox + r[1]) * K), math.floor((oy + r[2]) * K), math.floor(r[3] * K), math.floor(r[4] * K), "Do_yutNew" .. tag .. i .. "_" .. k)
			Ui.hit(hitF).Activated:Connect(function()
				if view.canNew and p.seat == view.mySeat() then
					view.send("move", sel, "new")
				end
			end)
			p.minis[k] = { tk = tk, arrow = arrow, cx = cx, by = by, top = oy + r[2], state = "home", frame = hitF }
		end
		local nr = set.name
		p.name = Ui.text(t, "", math.floor((ox + nr[1]) * K), math.floor((oy + nr[2] + nr[4] / 2) * K) - 6, math.floor(nr[3] * K), { font = if set == L.two then "body" else "small", align = "center" })
		p.crown = KitArt.new(g, "crown", 6)
		p.crown.hide()
		p.crownX, p.crownY = ox + nr[1] + 7, oy + nr[2] + nr[4] / 2
		local wr = set.win
		p.rankPlate = Ui.box(t, math.floor((ox + wr[1] + wr[3] / 2) * K) - 22, math.floor((oy + wr[2]) * K) + 2, 44, 18, NAVY, 0.1)
		p.rankPlate.Visible = false
		p.rank = Ui.text(t, "", math.floor((ox + wr[1] + wr[3] / 2) * K) - 22, math.floor((oy + wr[2]) * K) + 5, 44, { font = "body", align = "center", color = C.gold })
		p.cx, p.cy = ox + wr[1] + wr[3] / 2, oy + wr[2] + wr[4] / 2
		return p
	end
	for i = 1, 2 do
		panels[i] = makePanel(L.two, i, "A")
	end
	for i = 1, 4 do
		panels[2 + i] = makePanel(L.four, i, "B")
	end
	-- 그 자리의 판(지금 보이는 벌에서): 나 = 왼쪽(위) · 그다음 자리들이 차례로
	local shownPanels = {} -- [자리] = 판

	------------------------------------------------------------------ 아래: 나온 윷 · 금빛 단추 · 띠
	local coins = {}
	for i = 1, L.holes.n do
		local cx, cy = L.holes.x + (i - 1) * L.holes.gap, L.holes.y
		local coin = part(table_, "res_r1", 6, 0.75)
		coin.at(cx, cy)
		coin.show(false)
		local ring = part(table_, "aim2", 7, 0.9)
		ring.at(cx, cy)
		ring.color(C.gold)
		ring.show(false)
		local s = math.floor(L.holes.gap * K)
		local f = Ui.group(game, math.floor(cx * K - s / 2), math.floor(cy * K - s / 2), s, s, "Do_yutChip" .. i)
		f.Visible = false
		Ui.hit(f).Activated:Connect(function()
			if data and data.st and data.st.results[i] then
				sel = i
				view.paint()
			end
		end)
		local tx = Ui.text(game, "", math.floor(cx * K - s / 2), math.floor((cy + 3) * K), s, { color = C.text, align = "center", outline = true })
		coins[i] = { coin = coin, ring = ring, frame = f, text = tx, x = cx, y = cy }
	end
	local br = L.btn
	local gold = Ui.group(game, math.floor(br[1] * K), math.floor(br[2] * K), math.floor(br[3] * K), math.floor(br[4] * K), "Do_yutThrow")
	local goldW = math.floor(br[3] * K) - 6
	local goldBig = Ui.text(gold, "", 3, math.floor((br[4] - 2) * K / 2) - 8, goldW, { font = "title", align = "center", color = WOOD })
	local goldSmall = Ui.text(gold, "", 3, math.floor((br[4] - 2) * K / 2) - 6, goldW, { font = "body", align = "center", color = WOOD })
	local function setGold(text: string)
		local big = Ui.measure(text, "title") <= goldW
		goldBig:set(if big then text else "")
		goldSmall:set(if big then "" else text)
	end
	local goldOff = Ui.box(gold, 0, 0, math.floor(br[3] * K), math.floor(br[4] * K), Color3.fromRGB(24, 12, 20), 0.45)
	goldOff.ZIndex = 3
	local goldOn = false
	local goldDo = nil
	Ui.hit(gold).Activated:Connect(function()
		if goldOn and goldDo and not busy then
			goldDo()
		end
	end)
	-- 기다리는 판의 가운데: 방장의 단추
	local hostW = math.floor(100 * K)
	local hostX, hostY = math.floor((160 - 50) * K), math.floor(66 * K)
	local wait = Ui.group(game, hostX, hostY, hostW, 66, "Wait")
	Ui.box(wait, 0, 0, hostW, 66, NAVY, 0.06)
	Ui.box(wait, 0, 0, hostW, 1, EDGE)
	Ui.box(wait, 0, 65, hostW, 1, EDGE)
	local waitText = Ui.text(wait, "", 6, 7, hostW - 12, { align = "center", lines = 2, line = 12 })
	local half = math.floor((hostW - 18) / 2)
	local botBtn = Ui.button(wait, W.bot, 6, 36, half, function()
		view.send("bot")
	end, { h = 24, font = "small" })
	botBtn.frame.Name = "Do_yutBot"
	local botOutBtn = Ui.button(wait, W.botOut, 12 + half, 36, half, function()
		view.send("botOut")
	end, { h = 24, font = "small" })
	botOutBtn.frame.Name = "Do_yutBotOut"
	-- 띠: 글 한 줄 · 「힘 보기」 · 「판에서 나가기」
	local SY = LH + 4
	local leaveW = math.max(74, Ui.measure(W.leave) + 14)
	local helpW = math.max(64, Ui.measure(W.help) + 14)
	local leaveBtn = Ui.button(game, W.leave, w - leaveW, SY, leaveW, function()
		view.send("leave")
	end, { h = 20, font = "small" })
	leaveBtn.frame.Name = "Do_yutLeave"
	local helpBtn = Ui.button(game, W.help, w - leaveW - helpW - 6, SY, helpW, function()
		view.help(true)
	end, { h = 20, font = "small" })
	helpBtn.frame.Name = "Do_yutHelp"
	local status = Ui.text(game, "", 2, SY + 4, w - leaveW - helpW - 20, { font = "body" })

	------------------------------------------------------------------ 힘의 설명 · 힘 보기
	local card = Ui.group(words, 0, 0, w, h, "Card")
	card.ZIndex = 6
	card.Visible = false
	local cd = {} -- 설명 판의 속
	do
		local shade = Ui.box(card, 0, 0, w, h, Color3.fromRGB(8, 8, 18), 0.45)
		Ui.hit(Ui.group(shade, 0, 0, w, h, "Shade")).Activated:Connect(function()
			card.Visible = false
		end)
		local cw, ch = math.min(300, w - 40), 142
		local g = Ui.group(card, math.floor((w - cw) / 2), math.floor((LH - ch) / 2), cw, ch, "Plate")
		g.ZIndex = 2
		Ui.hit(Ui.group(g, 0, 0, cw, ch, "Stop")) -- (판을 눌러도 닫히지 않게)
		Ui.box(g, 0, 0, cw, ch, Color3.fromRGB(18, 18, 36), 0.02)
		Ui.box(g, 0, 0, cw, 1, EDGE)
		Ui.box(g, 0, ch - 1, cw, 1, EDGE)
		local ig = Ui.group(g, 10, 12, 44, 44, "Icon")
		cd.icon = part(ig, "pw_q", 2, iconScale(2), nil, true)
		cd.icon.label.Position = UDim2.fromScale(0.5, 0.5)
		cd.kind = Ui.text(g, "", 62, 12, cw - 72, { color = VIOLET })
		cd.name = Ui.text(g, "", 62, 26, cw - 72, { font = "body" })
		cd.line = Ui.text(g, "", 62, 44, cw - 72, { color = C.text, lines = 3, line = 12 })
		cd.why = Ui.text(g, "", 10, 83, cw - 20, { color = C.dim, lines = 2, line = 12 })
		cd.use = Ui.button(g, W.use, cw - 170, ch - 32, 78, function()
			view.usePower()
		end, { main = true, h = 24 })
		cd.use.frame.Name = "Do_yutUse"
		cd.close = Ui.button(g, W.close, cw - 86, ch - 32, 76, function()
			card.Visible = false
		end, { h = 24 })
		cd.close.frame.Name = "Do_yutCardClose"
	end
	local helpG = nil -- 「힘 보기」(처음 열 때 짓는다)
	function view.help(on: boolean)
		if on and not helpG then
			helpG = Ui.group(words, 0, 0, w, h, "Help")
			helpG.ZIndex = 7
			Ui.hit(Ui.group(helpG, 0, 0, w, h, "Stop"))
			Ui.box(helpG, 0, 0, w, h, Color3.fromRGB(16, 16, 32), 0.02)
			Ui.box(helpG, 0, 0, w, 1, EDGE)
			Ui.box(helpG, 0, h - 1, w, 1, EDGE)
			Ui.text(helpG, W.powerWhen, 10, 6, w - 100, { color = C.dim })
			local cw = math.floor(w / 2)
			local step = math.floor((h - 24) / 8)
			for n, kind in { "y", "h" } do
				for i, p in D.powers[kind] do
					local x, y = (n - 1) * cw + 8, 22 + (i - 1) * step
					local ig = Ui.group(helpG, x, y + 2, 32, 32, "Icon")
					local ic = part(ig, "pw_" .. p.id, 2, iconScale(1.3), nil, true)
					ic.label.Position = UDim2.fromScale(0.5, 0.5)
					Ui.text(helpG, p.name, x + 38, y + 1, cw - 54, { color = if kind == "y" then VIOLET else ORANGE })
					Ui.text(helpG, p.line, x + 38, y + 13, cw - 54, { color = C.text, lines = 2, line = 11 })
				end
			end
			local b = Ui.button(helpG, W.close, w - 74, 3, 66, function()
				view.help(false)
			end, { h = 18, font = "small" })
			b.frame.Name = "Do_yutHelpClose"
		end
		if helpG then
			helpG.Visible = on
		end
	end

	------------------------------------------------------------------ 이펙트(그림의 점) — 짐승이 판을 가로지른다 · 번쩍임 · 꽃가루 · 날아가는 말 · 큰 글
	local fx = {} -- { t0, dur, step(t), destroy() }
	local function addFx(dur: number, step: (number) -> (), destroy: () -> ())
		table.insert(fx, { t0 = os.clock(), dur = dur, step = step, destroy = destroy })
	end
	-- 열두 장짜리 이펙트(gate · bomb · vio · ora)를 한 번
	local function play(name: string, x: number, y: number, from: number, to: number, fps: number, m: number, ay: number?, delay: number?)
		local it = part(sky, name .. "_" .. from, 88, m, ay)
		it.at(x, y)
		it.show(false)
		local dl = delay or 0
		addFx(dl + (to - from + 1) / fps, function(t)
			if t >= dl then
				it.show(true)
				it.set(name .. "_" .. math.clamp(from + math.floor((t - dl) * fps), from, to))
			end
		end, it.destroy)
	end
	local function spark(x: number, y: number)
		local it = KitArt.new(table_, "hit0", 80)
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
		g.ZIndex = 5
		if big and not bare then -- (밝은 밭 위에서도 읽히게 짙은 남색 판을 깐다)
			local tw = Ui.measure(text, "title") + 18
			local plate = Ui.box(g, math.floor((ww - tw) / 2), -5, tw, 26, NAVY, 0.08)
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
	local MX, MY = B.x + B.inner / 2, B.y + B.inner / 2 -- 말판의 가운데
	-- 말판을 가로지르는 남색 띠(위아래 금줄) — 윷가락 · 짐승 · 힘이 그 위에서 논다
	local BANDW = 146
	local band = Ui.box(sky, MX - BANDW / 2, MY - 27, BANDW, 54, NAVY, 0.06)
	band.ZIndex = 80
	band.ClipsDescendants = true
	local bandTop = Ui.box(band, 0, 0, BANDW, 1, EDGE)
	local bandLow = Ui.box(band, 0, 53, BANDW, 1, EDGE)
	band.Visible = false
	local function setBand(open: number)
		band.Visible = open > 0.02
		local bh = math.max(2, math.floor(54 * math.clamp(open, 0, 1)))
		band.Size = UDim2.fromOffset(BANDW, bh)
		band.Position = UDim2.fromOffset(math.floor(MX - BANDW / 2), math.floor(MY - bh / 2))
		bandTop.Position = UDim2.fromOffset(0, 0)
		bandLow.Position = UDim2.fromOffset(0, bh - 1)
	end
	-- 잡힌 말이 제 판으로 날아간다(구르는 장)
	local function flyHome(seat: number, who: string, x: number, y: number, n: number)
		local p = shownPanels[seat]
		local tx, ty = if p then p.cx else MX, if p then p.cy else MY
		for i = 1, math.min(n, 4) do
			local it = token(sky, 95, TOKM)
			it.show(false)
			local dl = (i - 1) * 0.09
			addFx(1 + dl, function(t)
				local q = t - dl
				if q < 0 then
					return
				end
				it.show(true)
				if q < 0.16 then
					it.set(who, "hit", math.floor(q / 0.08))
					it.at(x, y + 5)
				else
					local u = (q - 0.16) / 0.84
					it.set(who, "hit", 3 + math.floor(q * 22) % 5, tx < x)
					it.at(x + (tx - x) * u, y + (ty - y) * u - math.sin(u * math.pi) * 44)
				end
			end, it.destroy)
		end
		if p then
			p.hitT = os.clock() + 0.9
		end
	end
	-- 난 말이 제 판으로 뛰어간다
	local function flyOut(seat: number, who: string, x: number, y: number, n: number)
		local p = shownPanels[seat]
		local tx, ty = if p then p.cx else MX, if p then p.cy + 12 else MY
		for i = 1, math.min(n, 4) do
			local it = token(sky, 95, TOKM)
			it.show(false)
			local dl = (i - 1) * 0.12
			addFx(0.95 + dl, function(t)
				local q = t - dl
				if q < 0 then
					return
				end
				local u = q / 0.95
				it.show(true)
				it.set(who, "joy", math.floor(q * 14), tx < x)
				it.at(x + (tx - x) * u, y + (ty - y) * u - math.sin(u * math.pi) * 40)
			end, it.destroy)
		end
		if p then
			p.hopT = os.clock() + 0.9
		end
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
	view.mySeat = mySeat
	-- 규칙의 판처럼 쓸 것(갈 곳 · 고를 것의 셈) — 받은 판에서
	local function rulesOf(st)
		local ps = {}
		for seat, row in st.pieces do
			local r = {}
			for k, p in row do
				r[k] = { at = p.at, route = p.route or 1, idx = p.idx or 0, goal = p.goal == true }
			end
			ps[seat] = r
		end
		local mk = {}
		for _, m in st.marks or {} do
			mk[m.spot] = { kind = m.kind, seat = m.seat }
		end
		return { pieces = ps, results = st.results or {}, marks = mk, powers = st.powers or {}, phase = st.phase, fresh = st.fresh, powered = st.powered, order = st.order, turn = st.turn, seats = data and data.seats or {} }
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
	-- 그 자리의 말 = 사람은 제 직업의 귀여운 모습 · 컴퓨터는 설날의 동무
	local function whoOf(seat: number): string
		local s = data and data.seats and data.seats[seat]
		if not s or s.bot or not s.cls or not TOKID[s.cls] then
			return BOTS[seat] or BOTS[1]
		end
		return s.cls
	end
	local function say(text: string, color: Color3?)
		note, noteColor, noteT = text, color or C.text, os.clock()
	end

	-- 말들을 판에 놓는다(hideSeat · hideFrom = 옮기는 중이라 숨길 무리)
	local function placeTokens(st, hideSeat: number?, hideFrom: any)
		for seat = 1, D.seats do
			local row = st and st.pieces[seat]
			local first, cnt = {}, {}
			if row then
				for k, p in row do
					if p.at == "board" and p.spot ~= nil then
						cnt[p.spot] = (cnt[p.spot] or 0) + 1
						first[p.spot] = first[p.spot] or k
					end
				end
			end
			for k = 1, D.pieces do
				local tk = tokens[seat][k]
				local p = row and row[k]
				local show = p ~= nil and p.at == "board" and first[p.spot] == k and not (hideSeat == seat and hideFrom == p.spot)
				tk.spot = if show then p.spot else nil
				tk.n = if show then cnt[p.spot] else 1
				tk.who = whoOf(seat)
				tk.frame.Visible = show
				tk.show(show)
				tk.count:show(show and tk.n > 1 and data ~= nil and data.phase ~= "end")
				if show then
					local cx, cy = spotXY(p.spot)
					tk.x, tk.y = cx, cy
					at(tk.frame, cx, cy - 5)
					if tk.n > 1 then
						tk.count:set("x" .. tk.n)
						tk.count:move(math.floor((cx + 9) * K - 13), math.floor((cy + 1) * K))
					end
				else
					tk.arrow.show(false)
				end
			end
		end
		local list_ = st and st.marks or {}
		for i, m in marks do
			local q = list_[i]
			m.show(q ~= nil)
			m.kind = q and q.kind
			if q then
				local cx, cy = spotXY(q.spot)
				m.at(cx, cy + 5)
			end
		end
	end

	-- 양옆의 판
	local function paintPanels(st)
		table.clear(shownPanels)
		local n = data and #data.seats or 0
		local two = data ~= nil and data.phase ~= "wait" and n <= 2
		local set = if two then L.two else L.four
		local img = ASSETS[if two then ART.bg2 else ART.bg4] or ""
		if back.Image ~= img then
			back.Image = img
		end
		local my = mySeat() or 1
		for idx, p in panels do
			local pos = if p.set == L.two then idx else idx - 2
			local on = data ~= nil and p.set == set
			p.art.Visible = on
			p.txt.Visible = on
			p.seat = nil
			if not on then
				continue
			end
			local seat = if pos <= n then (my - 1 + pos - 1) % n + 1 else 0 -- (나부터 차례로 · 빈 자리는 뒤로)
			local s = data.seats[seat]
			local gone = s == nil
			p.name:set(if gone then W.empty else s.name)
			if not gone and s.uid == data.host and not s.bot then -- (방장 = 이름표 왼쪽의 작은 관 — 글로 적으면 한글 이름과 섞여 옮겨지지 않는다)
				p.crown.set("crown", p.crownX, p.crownY, "c", false, 0.5)
			else
				p.crown.hide()
			end
			p.name:color(if gone or s.gone then C.off elseif s.uid == me and not s.bot then C.accent else C.text)
			p.face.show(not gone)
			p.disc.show(not gone)
			for _, m in p.minis do
				m.tk.show(not gone and st ~= nil)
				m.arrow.show(false)
				m.state = "none"
			end
			for _, q in p.pow do
				q.icon.show(not gone and st ~= nil)
				q.frame.Visible = not gone and st ~= nil
				for _, e in q.ring do
					e.Visible = false
				end
			end
			for _, e in p.glow do
				e.Visible = false
			end
			p.time.Visible = false
			p.rank:set("")
			p.rankPlate.Visible = false
			p.turn = false
			if gone then
				continue
			end
			p.seat = seat
			p.who = whoOf(seat)
			shownPanels[seat] = p
			p.disc.color(SEAT[seat])
			if not st then
				continue
			end
			local turn = data.phase == "play" and st.order[st.turn] == seat
			p.turn = turn
			for _, e in p.glow do
				e.Visible = turn
			end
			local row = st.pieces[seat]
			for k, m in p.minis do
				local q = row and row[k]
				m.state = if not q then "none" elseif q.at == "done" then "done" elseif q.at == "board" then "board" else "home"
				m.tk.fade(if m.state == "board" then 0.72 else 0)
			end
			local pw = st.powers and st.powers[seat]
			for _, kind in { "y", "h" } do
				local q = p.pow[kind]
				local id = pw and pw[kind]
				q.icon.show(id ~= nil)
				q.frame.Visible = id ~= nil
				if id then
					local used = pw[kind .. "Used"] == true
					q.icon.set("pw_" .. (if id == "?" then "q" else id))
					q.icon.color(if used then Color3.fromRGB(86, 84, 100) else WHITE)
					local can = seat == my and not used and turn and not busy and Yut.canPower(rulesOf(st), seat, id) and not anim
					for _, e in q.ring do
						e.Visible = can
					end
				end
			end
			if data.phase == "end" and st.ranks then
				for place, r in st.ranks do
					if r == seat then
						p.rank:set(Format.fill(W.rank, { n = place }))
						p.rankPlate.Visible = true
						p.rank:color(if place == 1 then C.gold else C.dim)
					end
				end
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
			say(W.began, C.accent)
		elseif ev.kind == "throw" then
			local t = Format.fill(W.threw, { name = who, res = resName(ev.result) })
			if ev.saved then
				t = W.saved
			elseif ev.again then
				t ..= " · " .. W.again
			elseif ev.lost and #ev.lost > 0 and ev.passed then
				t = W.lost
			end
			say(t)
		elseif ev.kind == "power" then
			say(Format.fill(W.powerBy, { name = who, power = Yut.POWER[ev.id].name }), C.gold)
		elseif ev.kind == "move" then
			local t = Format.fill(W.threw, { name = who, res = resName(ev.result) })
			if ev.mark == "gate" then
				t = Format.fill(W.gated, { name = who })
			elseif ev.mark == "bomb" then
				t = Format.fill(W.bombed, { name = who })
			elseif ev.catch and #ev.catch > 0 then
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
			say(t, if ev.catch and #ev.catch > 0 then C.gold else C.text)
		elseif ev.kind == "leave" then
			say(Format.fill(W.leftGame, { name = ev.name or "" }), C.dim)
		end
	end

	-- 옮기기가 끝난 자리의 일: 문 · 함정 · 잡기 · 업기 · 나기
	local function landed(ev, old)
		local path = ev.path
		local x, y = spotXY(path[#path])
		local who = whoOf(ev.seat)
		if ev.mark == "gate" then
			play("gate", x, y + 5, 6, 11, 12, 0.62, 40 / 44)
			flyOut(ev.seat, who, x, y, ev.stack or 1)
			confetti(x, y - 6, 26)
			pop(W.gatePop, x, y - 22, C.gold, 1.2, true)
			Music.sfx("fk_pouch")
		elseif ev.mark == "bomb" then
			play("bomb", x, y + 5, 3, 11, 14, 0.8, 40 / 44)
			shakeT = os.clock()
			flyHome(ev.seat, who, x, y, ev.stack or 1)
			pop(W.bombPop, x, y - 22, C.red, 1.1, true)
			Music.sfx("yt_catch")
		elseif ev.catch and #ev.catch > 0 then
			spark(x, y - 4)
			shakeT = os.clock()
			for _, c in ev.catch do
				flyHome(c.seat, whoOf(c.seat), x, y, c.n or 1)
			end
			pop(W.catchPop, x, y - 22, C.gold, 1.1, true)
			local p = shownPanels[ev.seat]
			if p then
				p.hopT = os.clock()
			end
		elseif (ev.out or 0) > 0 then
			confetti(x, y - 6, 30)
			flyOut(ev.seat, who, x, y, ev.out)
			pop(W.outPop, x - 14, y - 24, C.gold, 1.2, true)
			Music.sfx("fk_pouch")
		elseif old and ev.from ~= nil then
			for _, p in old.pieces[ev.seat] or {} do -- 제 말이 서 있던 밭에 섰다 = 업었다
				if p.at == "board" and p.spot == path[#path] and p.spot ~= ev.from then
					pop(W.stackPop, x, y - 22, C.accent, 1, true)
					spark(x, y - 4)
					break
				end
			end
		end
	end

	-- 힘이 판에 닿는 때: 고른 밭 · 옮겨 간 밭에서 이펙트
	local function powered(ev)
		local kind = Yut.POWER[ev.id].kind
		local fxn = if kind == "y" then "vio" else "ora"
		if kind == "y" then
			play(fxn, MX, MY, 0, 11, 16, 1)
			return
		end
		if ev.id == "gate" or ev.id == "bomb" then
			local x, y = spotXY(ev.spot)
			if ev.id == "gate" then
				play("gate", x, y + 5, 0, 6, 14, 0.62, 40 / 44)
			else
				play("ora", x, y, 0, 11, 18, 0.8)
			end
			return
		end
		if ev.id == "sendhome" then
			local x, y = spotXY(ev.at)
			play(fxn, x, y, 0, 11, 18, 0.8)
			flyHome(ev.foe, whoOf(ev.foe), x, y, ev.n or 1)
			return
		end
		if ev.id == "shake" then
			shakeT = os.clock()
			for _, m in ev.moves or {} do
				local x, y = spotXY(m.to)
				play(fxn, x, y, 0, 11, 18, 0.7)
			end
			return
		end
		for _, s in { ev.mine or false, ev.at or false, ev.to or false } do
			if s then
				local x, y = spotXY(s)
				play(fxn, x, y, 0, 11, 18, 0.8)
			end
		end
	end

	-- 이긴 사람(판이 끝났다): 판 위에 크게 서서 기뻐한다 · 꽃가루
	local champ = nil
	local function clearChamp()
		if champ then
			champ.tk.destroy()
			champ.disc.destroy()
			champ = nil
		end
	end

	------------------------------------------------------------------ 힘 쓰기
	local cardSeat, cardKind = nil, nil
	-- 힘 칸을 눌렀다: 설명 + (내 것이고 지금 쓸 수 있으면) 「쓰기」
	function view.detail(seat: number, kind: string)
		local st = data and data.st
		local pw = st and st.powers and st.powers[seat]
		local id = pw and pw[kind]
		if not id then
			return
		end
		cardSeat, cardKind = seat, kind
		local def = Yut.POWER[id]
		cd.icon.set("pw_" .. (if def then id else "q"))
		cd.kind:set(if kind == "y" then W.kindY else W.kindH)
		cd.kind:color(if kind == "y" then VIOLET else ORANGE)
		cd.name:set(if def then def.name else "?")
		cd.line:set(if def then def.line else W.powerHidden)
		local mine = seat == mySeat()
		local used = pw[kind .. "Used"] == true
		local can = mine and not used and not busy and Yut.canPower(rulesOf(st), seat, id)
		local turn, phase = myTurn()
		local why = ""
		if used then
			why = W.powerUsed
		elseif mine and not can then
			why = if turn and phase == "throw" and st.fresh and not st.powered then W.powerNo else W.powerWhen
		elseif mine then
			why = W.powerWhen
		end
		cd.why:set(why)
		cd.use.frame.Visible = mine and not used
		cd.use:setEnabled(can)
		card.Visible = true
	end
	function view.usePower()
		local st = data and data.st
		local seat = mySeat()
		if not st or cardSeat ~= seat or not seat then
			return
		end
		local id = st.powers[seat][cardKind]
		card.Visible = false
		if not Yut.canPower(rulesOf(st), seat, id) then
			return
		end
		local need = Yut.POWER[id].need
		if #need == 0 then
			view.send("power", id, {})
		else
			pick = { id = id, need = need, step = 1, tar = {} }
			view.paint()
		end
	end
	-- 판에서 하나를 골랐다
	function view.picked(kind: string, seat: number?, spot: number)
		if not pick or pick.need[pick.step] ~= kind then
			return
		end
		local a = aims[spot + 1]
		if not a.frame.Visible then
			return
		end
		if kind == "mine" then
			pick.tar.mine = spot
		elseif kind == "foe" then
			pick.tar.foe, pick.tar.at = seat, spot
		else
			pick.tar.spot = spot
		end
		pick.step += 1
		if pick.step > #pick.need then
			local q = pick
			pick = nil
			view.send("power", q.id, q.tar)
		else
			view.paint()
		end
	end
	local function paintPick(st)
		for _, a in aims do
			a.frame.Visible = false
			a.ring.show(false)
			a.kind, a.seat = nil, nil
		end
		local seat = mySeat()
		if not pick or not st or not seat then
			return
		end
		local tar = Yut.canPower(rulesOf(st), seat, pick.id) and Yut.targets(rulesOf(st), seat, pick.id, pick.tar.mine) or nil
		if not tar then
			pick = nil
			return
		end
		local kind = pick.need[pick.step]
		local function light(spot: number, who: number?)
			local a = aims[spot + 1]
			a.kind, a.seat = kind, who
			a.frame.Visible = true
			a.ring.show(true)
			a.ring.color(if kind == "mine" then C.accent else ORANGE)
		end
		if kind == "mine" then
			for _, s in tar.mine do
				light(s, seat)
			end
		elseif kind == "foe" then
			for _, f in tar.foe do
				light(f.spot, f.seat)
			end
		else
			for _, s in tar.spot do
				light(s, nil)
			end
		end
	end

	function view.paint()
		if not alive then
			return
		end
		local seated = data ~= nil and data.phase ~= "closed"
		lobby.Visible = not seated
		game.Visible = seated
		view.canNew = false
		if not seated then
			clearChamp()
			anim = nil
			for k = 1, 4 do -- (움직이던 윷가락 · 짐승 · 힘의 그림도 걷는다 — 2026-12-30 S921: 구르는 동안 나가면 목록 위에 남았다)
				view.sticks[k].hide()
			end
			view.beast.hide()
			view.powIcon.show(false)
			table.clear(canMove)
			pick = nil
			card.Visible = false
			placeTokens(nil, nil, nil)
			mover.show(false)
			paintPanels(nil)
			paintPick(nil)
			setBand(0)
			for _, g in ghosts do
				g.frame.Visible = false
				g.ring.show(false)
				g.tk.show(false)
				g.from = nil
			end
			for _, c in coins do
				c.coin.show(false)
				c.ring.show(false)
			end
			noneText:show(#list == 0)
			for _, q in parade do
				q.tk.show(#list <= 2)
			end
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
		for _, q in parade do
			q.tk.show(false)
		end
		local st = data.st
		local my = mySeat()
		local mine, phase = myTurn()
		local waiting = data.phase == "wait"
		local host = data.host == me
		if pick and not (mine and phase == "throw") then
			pick = nil
		end
		-- 말 · 판
		paintPanels(st)
		if anim and (anim.kind == "move" or (anim.kind == "power" and not anim.done)) and anim.old then
			placeTokens(anim.old, if anim.kind == "move" then anim.ev.seat else nil, if anim.kind == "move" then anim.ev.from else nil)
		else
			placeTokens(st, nil, nil)
		end
		paintPick(st)
		-- 맨 아래 글: 방금 일어난 일을 잠깐 · 그다음 지금 할 일
		local line, lineColor = "", C.text
		if waiting then
			line = if #data.seats < D.minPlay then W.needMore elseif host then Format.fill(W.waiting, { n = #data.seats, max = D.seats }) else W.hostWait
		elseif data.phase == "play" and st then
			if pick then
				line, lineColor = if pick.need[pick.step] == "mine" then W.pickMine elseif pick.need[pick.step] == "foe" then W.pickFoe else W.pickSpot, C.gold
			elseif mine then
				line, lineColor = if phase == "throw" then W.turnMe else W.pickMe, C.accent
			else
				line = Format.fill(W.turnOf, { name = nameOf(st.order[st.turn]) })
			end
		elseif data.phase == "end" and st then
			if data.counted == false then
				line = W.noCount
			elseif typeof(data.wins) == "table" and my and typeof(data.wins[my]) == "number" then
				line = Format.fill(W.countWin, { n = data.wins[my] })
			else
				line = Format.fill(W.winner, { name = nameOf(st.winner) })
			end
			if closeAt then
				line ..= " · " .. Format.fill(W.closeIn, { sec = math.max(0, math.ceil(closeAt - os.clock())) })
			end
			lineColor = C.dim
		end
		if note ~= "" and os.clock() - noteT < 2.6 and not pick and data.phase ~= "end" then
			line, lineColor = note, noteColor
		end
		status:set(line)
		status:color(lineColor)
		-- 이긴 사람
		if data.phase == "end" and st and st.winner and not anim then
			if not champ then
				champ = { disc = part(table_, "base", 90, 2.2), tk = token(table_, 91, 2.2), who = whoOf(st.winner), t0 = os.clock() }
				champ.disc.color(SEAT[st.winner])
				champ.disc.at(MX, MY + 34)
				confetti(MX, B.y + 50, 44)
				pop(Format.fill(W.winner, { name = nameOf(st.winner) }), MX, B.y + 24, C.gold, 4, true)
				Music.sfx("rc_newbest")
			end
		elseif data.phase ~= "end" then
			clearChamp()
		end
		-- 나온 윷
		local results = (st and st.results) or {}
		if sel > #results then
			sel = 1
		end
		local rolling = anim ~= nil and (anim.kind == "throw" or anim.kind == "beast")
		for i, c in coins do
			local r = results[i]
			local on = r ~= nil and not waiting and not rolling and data.phase == "play" -- (구르는 동안에는 나온 윷도 감춘다)
			c.coin.show(on)
			c.frame.Visible = on
			c.ring.show(on and i == sel and mine and phase == "move")
			c.text:set(if on and r < Yut.BACKDO then tostring(r) elseif on and i == #coins and #results > #coins then "+" .. (#results - #coins) else "")
			if on then
				c.coin.set(coinOf(r))
			end
		end
		-- 갈 곳
		for _, g in ghosts do
			g.frame.Visible = false
			g.ring.show(false)
			g.tk.show(false)
			g.from = nil
		end
		table.clear(canMove)
		if mine and phase == "move" and st and my and results[sel] and not anim then
			local gi = 0
			for _, m in Yut.moves(rulesOf(st), my, sel) do
				if m.from == "new" then
					view.canNew = true
				else
					canMove[m.from] = true
				end
				gi += 1
				local g = ghosts[gi]
				if g then
					local spot = if m.to == "goal" then 0 else m.to
					g.x, g.y = spotXY(spot :: number)
					at(g.frame, g.x, g.y)
					g.frame.Visible = true
					g.from = m.from
					g.ring.set(if bigSet[spot] then "aim" else "aim2")
					g.ring.color(if #m.catch > 0 then C.red elseif m.to == "goal" then C.gold else C.accent)
					g.ring.at(g.x, g.y)
					g.ring.show(true)
					g.tk.show(true)
				end
			end
		end
		-- 옮길 수 있는 내 말은 「갈 곳」보다 위에서 눌린다(2026-12-30 S921: 뒤의 말이 갈 곳이 앞의 내 말을 덮어, 앞의 말을 눌러도 뒤의 말이 움직였다)
		for seat, row in tokens do
			for _, tk in row do
				tk.frame.ZIndex = if seat == my and tk.spot ~= nil and canMove[tk.spot] then 62 else 40
			end
		end
		-- 금빛 단추: 윷 던지기 · 시작(방장) · 그만두기(고르는 중)
		local label
		if waiting then
			label, goldOn = W.start, host and #data.seats >= D.minPlay
			goldDo = function()
				view.send("start")
			end
		elseif pick then
			label, goldOn = W.cancel, true
			goldDo = function()
				pick = nil
				view.paint()
			end
		else
			label, goldOn = W.throw, mine and phase == "throw" and not anim and data.phase == "play"
			goldDo = function()
				view.send("throw")
			end
		end
		goldOn = goldOn and not busy
		setGold(label)
		goldOff.Visible = not goldOn
		gold.Visible = true
		if data.phase == "end" or (waiting and not host) then -- (누를 것이 없다 — 어둡게만)
			goldOn = false
			goldOff.Visible = true
			setGold("")
		end
		-- 기다리는 판
		wait.Visible = waiting
		if waiting then
			waitText:set(if #data.seats < D.minPlay then W.needMore elseif host then Format.fill(W.waiting, { n = #data.seats, max = D.seats }) else W.hostWait)
		end
		botBtn.frame.Visible = waiting and host
		botOutBtn.frame.Visible = waiting and host
		botBtn:setEnabled(#data.seats < D.seats and not busy)
		local anyBot = false
		for _, s in data.seats do
			anyBot = anyBot or s.bot == true
		end
		botOutBtn:setEnabled(anyBot and not busy)
		leaveBtn:setEnabled(not busy)
	end

	-- 서버가 보낸 내 판을 받는다(YutState · 요청의 대답)
	local wasMine = false
	function view.take(v)
		if not alive or typeof(v) ~= "table" then
			return
		end
		if v.phase == "closed" then
			data, anim, dueAt, closeAt, wasMine = nil, nil, nil, nil, false
			view.paint()
			view.send("list")
			return
		end
		local old = data and data.st
		data = v
		dueAt = if typeof(v.left) == "number" then os.clock() + v.left else nil
		dueLen = if typeof(v.left) == "number" then math.max(1, v.left) else 1
		closeAt = if typeof(v.close) == "number" then os.clock() + v.close else nil
		local ev = v.ev
		if typeof(ev) == "table" and ev.n ~= lastN then
			lastN = ev.n
			if ev.kind == "throw" then
				note = "" -- (결과의 글은 윷가락이 멈춘 뒤에 — 먼저 적으면 던지는 재미가 없다: 2026-12-30 S916)
			else
				tell(ev)
			end
			mover.show(false)
			setBand(0)
			for k = 1, 4 do
				view.sticks[k].hide()
			end
			if view.beast then
				view.beast.hide()
			end
			if view.powIcon then
				view.powIcon.show(false)
			end
			anim = nil
			if ev.kind == "throw" then
				anim = { kind = "throw", t0 = os.clock(), ev = ev, down = {} }
				local p = shownPanels[ev.seat]
				if p then
					p.hopT = os.clock()
				end
				Music.sfx("yt_throw")
			elseif ev.kind == "move" and old and typeof(ev.path) == "table" and #ev.path > 0 then
				anim = { kind = "move", t0 = os.clock(), ev = ev, old = old, step = -1 }
				Music.sfx(if ev.catch and #ev.catch > 0 then "yt_catch" else "yt_move")
			elseif ev.kind == "power" then
				anim = { kind = "power", t0 = os.clock(), ev = ev, old = old }
				pick = nil
				card.Visible = false
				pop(Yut.POWER[ev.id].name, MX, MY - 27 + 27 / K, if Yut.POWER[ev.id].kind == "y" then VIOLET else ORANGE, 1, true, true)
				Music.sfx("fk_perf")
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
					say(r.msg, C.red)
				end
				if typeof(r.view) == "table" then
					if not data or (r.view.seq or 0) >= (data.seq or 0) then
						view.take(r.view)
						return
					end
				else
					data, anim, dueAt, closeAt = nil, nil, nil, nil -- (서버에 내 판이 없다 — 일어났거나 닫혔다)
					YutWindow.last = nil -- (창을 다시 열 때 나온 판이 잠깐 뜨지 않게 — 2026-12-30 S921)
				end
			end
			view.paint()
		end)
	end

	------------------------------------------------------------------ 매 장
	view.sticks = {}
	for k = 1, 4 do
		view.sticks[k] = KitArt.new(sky, "st_flat_0", 90 + k)
		view.sticks[k].hide()
	end
	view.beast = KitArt.new(sky, "a_pig_0", 94)
	view.beast.hide()
	view.powIcon = part(sky, "pw_q", 92, 1.6)
	view.powIcon.show(false)
	local LAND = 0.78 -- 던지고 이만큼 뒤에 떨어진다(그 뒤 throwShow까지 튀다 멈춘다)
	local DRIFT = { -26, -9, 8, 22 }
	local SX = { MX - 24, MX - 8, MX + 8, MX + 24 }
	local function partOf(k: number, flatUp: boolean, ang: number): string
		local kind = if not flatUp then "round" elseif k == 1 and D.backdo then "back" else "flat"
		return "st_" .. kind .. "_" .. (ang % 8)
	end
	local function throwStep(t: number)
		setBand(math.min(1, t / 0.14))
		for k = 1, 4 do
			local tk = t - (k - 1) * 0.05
			local final = anim.ev.sticks and anim.ev.sticks[k] == true
			local y = MY + ({ 1, -1, 1, 0 })[k]
			if tk < 0 then
				view.sticks[k].hide()
			elseif tk < LAND then
				local u = tk / LAND
				local spin = math.floor((1 - (1 - u) ^ 2) * (13 + k * 2)) -- (처음에 빠르고 차차 느리게 구른다)
				local face = if u > 0.86 then final else (math.floor(tk * 15 + k) % 2 == 0)
				view.sticks[k].set(partOf(k, face, if u > 0.95 then 0 else spin), SX[k] + math.sin(u * math.pi) * DRIFT[k], y + 40 * (1 - u) ^ 2 - 4 * 62 * u * (1 - u), "c")
			else
				if not anim.down[k] then
					anim.down[k] = true
					local puff = KitArt.new(sky, "hit2", 89)
					puff.fade(0.35)
					local x = SX[k]
					addFx(0.16, function()
						puff.set("hit2", x, MY + 20, "c")
					end, puff.destroy)
				end
				local b = math.min(1, (tk - LAND) / 0.22)
				view.sticks[k].set(partOf(k, final, if b >= 0.5 then 0 elseif k % 2 == 0 then 1 else 7), SX[k], y - 4 * 9 * b * (1 - b), "c")
			end
		end
	end
	-- 도 개 걸 윷 모: 그 짐승이 띠 위를 가로질러 달린다 + 큰 이름
	local function beastStart()
		local ev = anim.ev
		anim = { kind = "beast", t0 = os.clock(), ev = ev, dur = if math.abs(ev.result) >= 4 then 1.3 else 1.05 }
		for k = 1, 4 do
			view.sticks[k].hide()
		end
		local r = ev.result
		pop(resName(r), MX, MY - 27 + 27 / K, if r >= 4 then C.gold elseif r < 0 then hex("#FFB0A0") else C.text, anim.dur, true, true)
		if ev.again or ev.double or ev.saved then
			pop(if ev.saved then W.saved elseif ev.double then W.doubled else W.again, MX, MY + 34, C.accent, anim.dur)
		end
		if r >= 4 then
			confetti(MX, MY - 10, if r == 5 then 36 else 22)
			Music.sfx("fk_perf")
		end
	end
	local function beastStep(t: number)
		local r, dur = anim.ev.result, anim.dur
		local id = beastOf(r)
		local u = t / dur
		setBand(math.min(1, (dur - t) / 0.12))
		-- 달려 들어와 가운데서 조금 느려졌다가 달려 나간다
		local p = if u < 0.35 then u / 0.35 * 0.42 elseif u < 0.65 then 0.42 + (u - 0.35) / 0.3 * 0.16 else 0.58 + (u - 0.65) / 0.35 * 0.42
		local x0, x1 = MX - 72, MX + 72
		local x = if r < 0 then x1 + (x0 - x1) * p else x0 + (x1 - x0) * p
		view.beast.set("a_" .. id .. "_" .. (math.floor(t * KitArt.KIT.runFps) % (KitArt.KIT.runs[id] or 1)), x, MY + 22, "b", r < 0)
		view.beast.fade(math.clamp(math.max(0.12 - u, u - 0.88) / 0.12, 0, 1))
	end
	local function moveStep(now: number)
		local ev = anim.ev
		local path = ev.path
		local f = (now - anim.t0) / D.stepSec
		if f >= #path then
			mover.show(false)
			local old = anim.old
			anim = nil
			view.paint()
			landed(ev, old)
			return
		end
		local i = math.floor(f)
		local frac = f - i
		local function atSpot(n: number): number
			if n <= 0 then
				return if ev.from == "new" then 0 else ev.from
			end
			return path[n]
		end
		local ax, ay = spotXY(atSpot(i))
		local bx, by = spotXY(atSpot(i + 1))
		local u = math.clamp((frac - 0.18) / 0.62, 0, 1) -- (웅크렸다가 날고 · 내려앉는다)
		mover.seat, mover.who, mover.n = ev.seat, whoOf(ev.seat), ev.stack or 1
		mover.show(true)
		mover.draw(ax + (bx - ax) * u, ay + (by - ay) * u, math.sin(u * math.pi) * 12, "hop", math.min(TOK.n - 1, math.floor(frac * TOK.n)), bx < ax - 0.5)
		mover.tk.label.ZIndex, mover.base.label.ZIndex = 74, 73
		for q = 1, 3 do
			mover.backs[q].label.ZIndex = 74 - q
		end
		if anim.step ~= i then -- 밟고 지나간 밭에 잠깐 불이 켜진다
			anim.step = i
			local lit = part(table_, if bigSet[atSpot(i)] then "aim" else "aim2", 13, 1)
			lit.at(ax, ay)
			lit.color(SEAT[ev.seat])
			addFx(0.35, function(q)
				lit.fade(math.clamp(q / 0.35, 0, 1))
			end, lit.destroy)
		end
	end
	local function powerStep(t: number)
		local ev = anim.ev
		local open = 0.95
		setBand(math.min(1, t / 0.12, (open + 0.12 - t) / 0.12))
		if t < open then
			view.powIcon.set("pw_" .. ev.id)
			view.powIcon.show(t > 0.06)
			view.powIcon.at(MX, MY + 8 - math.max(0, math.sin(math.min(1, t / 0.4) * math.pi)) * 6)
		else
			view.powIcon.show(false)
			if not anim.done then
				anim.done = true
				powered(ev)
				view.paint()
			end
		end
		if t >= D.powerShow then
			anim = nil
			setBand(0)
			view.paint()
		end
	end
	local function panelStep(now: number)
		for _, p in shownPanels do
			local f = math.floor((now - born) * 9)
			local clip, lift = "idle", 0
			if now - p.hopT >= 0 and now - p.hopT < 1.2 then
				clip, f = "joy", math.floor((now - p.hopT) * 12)
			elseif now >= p.hitT and now - p.hitT < 1.4 then
				clip, f = "hit", 9 + math.min(2, math.floor((now - p.hitT) * 5))
			elseif data and data.phase == "end" and data.st and data.st.winner == p.seat then
				clip, f = "joy", math.floor((now - born) * 12)
			elseif p.turn then
				lift = math.max(0, math.sin(now * 6)) * 1.5
			end
			p.face.set(p.who, clip, f + p.seat * 2, p.cx > MX)
			p.face.label.Position = UDim2.fromScale(p.fx / p.set.win[3], (p.fy - lift) / p.set.win[4])
			for k, m in p.minis do
				if m.state ~= "none" then
					m.tk.set(p.who, if m.state == "done" then "joy" else "idle", math.floor((now - born) * (if m.state == "done" then 11 else 8)) + k * 3)
				end
				local up = m.state == "home" and view.canNew and p.seat == mySeat()
				m.arrow.show(up)
				if up then
					m.arrow.at(m.cx, m.top - 1 + math.sin(now * 7) * 1.5)
					m.arrow.color(C.accent)
				end
			end
			if p.turn and dueAt then
				local u = math.clamp((dueAt - now) / dueLen, 0, 1)
				p.time.Visible = true
				p.time.Size = UDim2.fromOffset(math.max(1, math.floor(p.timeW * u)), p.set.time[4])
				p.time.BackgroundColor3 = if u < 0.3 then C.red else C.accent
			end
			for _, e in p.glow do
				e.BackgroundTransparency = 0.15 + 0.35 * (math.sin(now * 5) + 1) / 2
			end
			for _, q in p.pow do
				for _, e in q.ring do
					e.BackgroundTransparency = 0.1 + 0.5 * (math.sin(now * 6) + 1) / 2
				end
			end
		end
		if champ then
			champ.tk.set(champ.who, "joy", math.floor((now - champ.t0) * 12))
			champ.tk.at(MX, MY + 38)
		end
	end
	local lastSec, lastNote = -1, false
	local function frame(dt: number)
		if not alive then
			return
		end
		local now = os.clock()
		if anim then
			local t = now - anim.t0
			if anim.kind == "throw" then
				if t < D.throwShow then
					throwStep(t)
				else
					beastStart()
					tell(anim.ev)
				end
			elseif anim.kind == "beast" then
				if t < anim.dur then
					beastStep(t)
				else
					view.beast.hide()
					setBand(0)
					anim = nil
					view.paint()
				end
			elseif anim.kind == "move" then
				moveStep(now)
			elseif anim.kind == "power" then
				powerStep(t)
			end
		end
		-- 내 차례가 왔다(보여 줄 것이 다 끝난 뒤에 크게)
		if data and not anim then
			local mine, phase = myTurn()
			if mine and not wasMine and phase == "throw" then
				pop(W.myTurn, MX, MY - 6, C.accent, 1.1, true)
			end
			wasMine = mine
		end
		-- 말들: 숨쉰다 · 옮길 수 있는 내 말은 뛰고 그 위에 화살
		local wave = (math.sin(now * 5) + 1) / 2
		local my = if data and data.phase == "play" then mySeat() else nil
		if data then
			for seat, row in tokens do
				for _, tk in row do
					if tk.spot ~= nil then
						local go = seat == my and canMove[tk.spot] == true
						tk.draw(tk.x, tk.y, if go then math.max(0, math.sin(now * 7)) * 3 else 0, "idle", math.floor((now - born) * 9) + tk.phase)
						-- 힘을 쓰려고 고르는 중이면 고를 수 있는 말 위에
						local aim = pick ~= nil and aims[tk.spot + 1].frame.Visible and aims[tk.spot + 1].seat == seat
						tk.arrow.show(go or aim)
						if go or aim then
							tk.arrow.at(tk.x, tk.y - 25 + math.sin(now * 7) * 1.5)
							tk.arrow.color(if aim and seat ~= my then ORANGE else C.accent)
						end
					end
				end
			end
			for _, g in ghosts do
				if g.frame.Visible and my then
					g.ring.fade(0.05 + 0.35 * wave)
					g.tk.set(whoOf(my), "idle", math.floor((now - born) * 9))
					g.tk.at(g.x, g.y + 5)
					g.tk.fade(0.42 + 0.15 * wave)
				end
			end
			for _, m in marks do
				if m.kind == "gate" then
					m.set("gate_" .. (6 + math.floor(now * 8) % 6))
				elseif m.kind == "bomb" then
					m.set("bomb_" .. ({ 0, 1, 2, 1 })[math.floor(now * 7) % 4 + 1])
				end
			end
			if pick then
				for _, a in aims do
					if a.frame.Visible then
						a.ring.fade(0.05 + 0.4 * wave)
					end
				end
			end
		end
		if not data then -- 목록의 말들: 차례로 한 번씩 뛴다
			for i, q in parade do
				local t = (now - born - i * 0.22) % 3.2
				local hop = t >= 0 and t < 0.6
				q.tk.set(q.who, if hop then "hop" else "idle", if hop then math.floor(t / 0.05) else math.floor((now - born) * 9) + i)
				q.tk.label.Position = UDim2.fromScale((i - 0.5) / 8 * 0.86 + 0.07, (126 - (if hop then math.sin(math.clamp((t - 0.12) / 0.36, 0, 1) * math.pi) * 14 else 0)) / VH)
			end
		end
		panelStep(now)
		local sh = now - shakeT
		table_.Position = UDim2.fromOffset(if sh >= 0 and sh < 0.24 then (if math.floor(sh * 25) % 2 == 0 then 1 else -1) else 0, 0)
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
		-- 남은 초 · 잠깐 보이는 글이 바뀌면 다시
		local sec = if closeAt then math.ceil(closeAt - now) else -1
		local fresh = now - noteT < 2.6
		if sec ~= lastSec or fresh ~= lastNote then
			lastSec, lastNote = sec, fresh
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
