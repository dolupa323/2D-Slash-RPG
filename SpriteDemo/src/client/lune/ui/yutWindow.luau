-- 윷놀이 창 — 메뉴 → 「함께」 → 「윷놀이」(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로").
--  판에 앉지 않았으면 = 열린 판 목록(「앉기」) · 「판 만들기」 · 「힘 보기」. 앉았으면 = 가운데 말판 · 양옆에 사람마다의 판 · 아래에 나온 윷과 금빛 단추 · 맨 아래 띠에 글 한 줄.
--  2026-12-30 S920 사용자 "윷놀이는 메이플 초능략윷놀이 참고하고 / 디자인도 참고해 말은 원래본인캐릭터 귀여운버전으로 만들어서 말로쓰고":
--   ① 그림 = yut_bg2(두 사람) · yut_bg4(서너 사람 · 기다리는 판) — 자리는 공방 design/yut.js look(점 320 x 180) ② 말 = 여섯 직업의 귀여운 모습(yut_tok — 서기 · 뛰기 · 기뻐하기 · 잡힘 열두 장씩) · 컴퓨터 = 호랑이 · 까치 · 복양이
--   ③ 「달의 힘」: 힘 칸을 누르면 설명 → 「쓰기」 → (고를 것이 있으면) 판에서 고른다 → 서버 "power".
--  2026-12-31 S927 사용자 "윷놀이 자꾸 말이랑 화면창 움직이게하지말고 정적으로 있게해야하고 / 글씨체 그냥 글씨체 들어간부분있잖아 / 말을 선택하고 뽑은 윷중에 뭘쓸지를 선택을해야지 지금 그냥 말누르면 바로 가버리네 /
--   편의, ui 접근성 불편함은 다 체크를 해야할거아니야 / 경우의수 보이는것도 다른말이 그자리에 있으면 잘 보이지도않고":
--   ① 가만히 있는 판: 말 · 얼굴 · 테 · 단추는 움직이지 않는다(숨쉬기 · 통통 뛰기 · 깜박임 · 판의 흔들림 · 가로지르는 짐승 · 떠오르는 글을 모두 뺐다). 움직이는 것 = 던진 윷가락 · 실제로 옮겨지는 말 · 잡혀 돌아가는 말 · 쓴 힘 · 시간 막대뿐.
--   ② 내 차례에 옮길 때: 움직일 말을 누른다(금빛 테 = 고를 수 있는 말 · 민트 테 = 고른 말 · 고를 것이 하나뿐이면 미리 골라 둔다) → 아래 줄이 「쓸 윷」 단추가 되고, 갈 자리마다 그 윷의 그림이 맨 앞에 놓인다 → 단추나 그 자리를 누르면 간다.
--      말만 눌러서는 가지 않는다. 다른 말을 누르면 바꿔 고르고, 고른 말을 다시 누르면 푼다.
--   ③ 큰 글(단추 · 나온 윷 · 「내 차례!」 · 「잡았다!」)은 그림의 점 크기로 키운 테두리 글씨(lettering).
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
local UiSound = require(script.Parent.Parent.uiSound)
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
YutWindow.mine = false -- 지금 내 차례인가(창을 닫아 둔 동안 차례가 오면 한 번 알린다 — 2026-12-31 S927)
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
		local st = v.phase == "play" and v.st or nil
		local s = st and v.seats and v.seats[st.order[st.turn]]
		local mine = s ~= nil and s ~= false and not s.bot and not s.gone and Players.LocalPlayer ~= nil and s.uid == Players.LocalPlayer.UserId
		if current then
			current.take(v)
		elseif v.phase == "play" and typeof(v.ev) == "table" and v.ev.kind == "start" and windows then
			windows.open("yut")
		elseif mine and not YutWindow.mine and windows and windows.toast then
			windows.toast(W.awayTurn)
		end
		YutWindow.mine = mine
	end)
end

-- 결과의 이름(빽도 · 도 ~ 모 · 뒤로 n칸)
local function resName(r: number): string
	return Yut.nameOf(r)
end
-- 나온 윷의 그림: 도 개 걸 윷 모 = 돼지 · 개 · 양 · 소 · 말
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
	local from = nil :: any -- 고른 말: 밭의 번호 | "new"(기다리는 말) — 2026-12-31 S927
	local srcs = {} :: { [any]: any } -- 지금 움직일 수 있는 말마다의 쓸 수 있는 윷 { [밭 | "new"] = { { ri, res, to, tag } … } }
	local busy = false
	local note, noteColor, noteT = "", C.dim, -9
	local dueAt, dueLen, closeAt = nil, 1, nil -- 남은 초를 받은 때로 센 끝
	local anim = nil -- { kind = "throw" | "result" | "move" | "power", t0, ev, old = 바뀌기 전의 판 }
	local lastN = nil -- 받은 마지막 일의 번호
	local pollT = 0
	local pick = nil -- 힘을 쓰려고 고르는 중: { id, need = { … }, step, tar = {} }
	local K = w / VW
	local px = math.max(1, K * math.max(0.1, Stage.uiScale))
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
	local table_ = Ui.group(art, 0, 0, VW, VH, "Table")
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

	-- 꾸민 큰 글(2026-12-31 S927 사용자 "글씨체 그냥 글씨체 들어간부분있잖아"): 도트 글씨를 그림의 점만큼 키우고 짙은 테두리 · 그림자 · 위아래 두 빛을 입힌다. 폭 maxW · 높이 maxH(창의 점)에 드는 가장 큰 것.
	--  (cx, cy) = 글의 가운데(창의 점). 가만히 있는 글이다
	local FACES = { { "title", 16 }, { "body", 12 }, { "small", 10 } }
	local EDGES = { { -1, -1 }, { 0, -1 }, { 1, -1 }, { 2, -1 }, { -1, 0 }, { 2, 0 }, { -1, 1 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { -1, 2 }, { 0, 2 }, { 1, 2 }, { 2, 2 } }
	local function lettering(parent: Instance, cx: number, cy: number, maxW: number, maxH: number, z: number)
		local ui = math.max(0.1, Stage.uiScale)
		local root = Ui.group(parent, 0, 0, 0, 0, "Lettering")
		root.ZIndex = z
		local it = { root = root, text = nil :: string?, w = 0, h = 0, cx = cx, cy = cy }
		local top, low = hex("#FFF7DF"), hex("#FFD27A")
		function it.set(text: string, c1: Color3?, c2: Color3?)
			top, low = c1 or top, c2 or low
			if it.text == text and not c1 then
				return
			end
			it.text = text
			for _, d in root:GetChildren() do
				d:Destroy()
			end
			it.w, it.h = 0, 0
			if text == "" then
				return
			end
			-- 그 칸에 드는 가장 큰 것(글씨의 높이 x 정수 화소 — 점이 고르게)
			local font, q, best = "small", 1, 0
			for _, f in FACES do
				for n = math.max(1, math.floor(px + 0.5)), 1, -1 do
					if (Ui.measure(text, f[1]) + 3) * n / ui <= maxW and (f[2] + 3) * n / ui <= maxH then
						if f[2] * n > best then
							font, q, best = f[1], n, f[2] * n
						end
						break
					end
				end
			end
			local tall = if font == "title" then 16 elseif font == "body" then 12 else 10
			local tw, th = Ui.measure(text, font) + 3, tall + 3
			local s = q / ui
			it.w, it.h = tw * s, th * s
			root.Position = UDim2.fromOffset(math.floor(it.cx - it.w / 2), math.floor(it.cy - it.h / 2))
			local g = Ui.group(root, 0, 0, tw, th, "Text")
			local sc = Instance.new("UIScale")
			sc.Scale = s
			sc.Parent = g
			local W0 = tw + 40 -- (줄임표가 붙지 않게 넉넉히)
			local dark = hex("#1c0f16")
			for _, d in EDGES do
				Ui.text(g, text, 1 + d[1], 1 + d[2], W0, { font = font, color = dark, z = 1 })
			end
			local half = math.floor(tall / 2)
			local clip = Ui.group(g, 0, 1 + half, W0, th, "Low")
			clip.ClipsDescendants = true
			clip.ZIndex = 3
			for b = 0, 1 do
				Ui.text(g, text, 1 + b, 1, W0, { font = font, color = top, z = 2 })
				Ui.text(clip, text, 1 + b, -half, W0, { font = font, color = low, z = 3 })
			end
		end
		function it.move(x: number, y: number)
			it.cx, it.cy = x, y
			root.Position = UDim2.fromOffset(math.floor(x - it.w / 2), math.floor(y - it.h / 2))
		end
		function it.show(on: boolean)
			root.Visible = on
		end
		return it
	end
	local LOOK = { -- 글의 두 빛(위 · 아래)
		gold = { hex("#FFF7DF"), hex("#FFD27A") },
		mint = { hex("#EAFFF6"), hex("#7FE6CF") },
		red = { hex("#FFE9E2"), hex("#FF9C8C") },
		violet = { hex("#F6EEFF"), hex("#C3A6FF") },
		orange = { hex("#FFF3E0"), hex("#FFB968") },
		dim = { hex("#A2947F"), hex("#8D7F6B") },
	}

	------------------------------------------------------------------ 목록
	local lobby = Ui.group(over, 0, 0, w, h, "Lobby")
	local PADX = math.floor(14 * K)
	local lw = w - PADX * 2
	local LH = h - L.strip
	do
		Ui.box(lobby, 0, 0, w, LH, Color3.fromRGB(14, 14, 28), 0.04) -- (말판을 다 덮는다 — 가장자리에 놀이판의 금테가 남아 지저분했다: 2026-12-31 S927)
		Ui.box(lobby, 0, 0, w, 1, EDGE)
		Ui.box(lobby, 0, LH - 1, w, 1, EDGE)
	end
	Ui.text(lobby, W.rules, PADX, 14, lw, { color = C.text, lines = 2, line = 12 })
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
		tk.set(id, "idle", 0) -- (가만히 선다)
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
	-- 갈 자리(말을 고르면 쓸 수 있는 윷마다 하나 — 2026-12-31 S927): 그 밭의 맨 앞에 그 윷의 그림 · 둘레에 테 · 칸 수 · 「잡기 / 업기 / 나기」. 누르면 그 윷을 쓴다.
	--  그 밭에 선 말은 옅어진다(전에는 옅은 내 말을 그 밭에 세워, 다른 말이 있으면 뒤에 가려 보이지 않았다)
	local dests = {}
	for i = 1, 8 do
		local g = Ui.group(table_, 0, 0, HIT, HIT, "Dest" .. i)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.ZIndex = 72
		g.Visible = false
		local disc = part(table_, "res_r1", 70, 0.9)
		disc.show(false)
		local ring = part(table_, "aim", 71, 1)
		ring.show(false)
		local n = Ui.text(game, "", 0, 0, 30, { font = "body", align = "center", outline = true, z = 6 })
		local pill = Ui.box(game, 0, 0, 10, 13, NAVY)
		pill.ZIndex = 6
		pill.Visible = false
		local pillEdge = Ui.box(pill, 0, 12, 10, 1, EDGE)
		local tag = Ui.text(pill, "", 0, 1, 90, { align = "left", z = 7 })
		dests[i] = { frame = g, disc = disc, ring = ring, n = n, pill = pill, pillEdge = pillEdge, tag = tag, opt = nil :: any }
		Ui.hit(g).Activated:Connect(function()
			local o = dests[i].opt
			if o then
				view.use(o)
			end
		end)
	end
	-- 말(자리마다 넷 — 같은 밭의 말은 맨 앞 하나가 뒤의 말들을 업고 선다 · 수를 적는다)
	local function makePiece(name: string)
		local p = { base = part(table_, "base", 14, 1), backs = {}, tk = token(table_, 24, TOKM), who = "axion", n = 1, seat = 1 }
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
		function p.fade(t: number)
			p.tk.fade(t)
			for i = 1, 3 do
				p.backs[i].fade(t)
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
					p.backs[i].set(p.who, clip, f, flip)
					p.backs[i].at(x - i * 3, y + 5 - lift - i * 3)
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
			local g = Ui.group(table_, 0, 0, HIT, HIT, p.name)
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.ZIndex = 40
			g.Visible = false
			p.frame = g
			p.spot = nil
			local hit = Ui.hit(g)
			p.count = Ui.text(game, "", 0, 0, 26, { font = "body", color = C.gold, align = "center", outline = true }) -- 업은 수(창의 점)
			p.ring = part(table_, "aim", 60, 1) -- 고를 수 있는 말(금빛) · 고른 말(민트)의 테 — 말보다 앞
			p.ring.show(false)
			tokens[seat][k] = p
			hit.Activated:Connect(function()
				if p.spot == nil then
					return
				end
				if pick then
					view.picked(if seat == view.mySeat() then "mine" else "foe", seat, p.spot)
				elseif seat == view.mySeat() then -- (말만 눌러서는 가지 않는다 — 고르기만: 2026-12-31 S927)
					view.choose(p.spot)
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
			local ring = {} -- 새 말로 고를 수 있는 칸의 테(금빛 · 고르면 민트)
			for q, e in { { r[1], r[2], r[3], 1 }, { r[1], r[2] + r[4] - 1, r[3], 1 }, { r[1], r[2], 1, r[4] }, { r[1] + r[3] - 1, r[2], 1, r[4] } } do
				ring[q] = Ui.box(g, ox + e[1], oy + e[2], e[3], e[4], C.gold)
				ring[q].ZIndex = 7
				ring[q].Visible = false
			end
			local hitF = Ui.group(t, math.floor((ox + r[1]) * K), math.floor((oy + r[2]) * K), math.floor(r[3] * K), math.floor(r[4] * K), "Do_yutNew" .. tag .. i .. "_" .. k)
			Ui.hit(hitF).Activated:Connect(function()
				if p.seat == view.mySeat() and p.minis[k].state == "home" then
					view.choose("new")
				end
			end)
			p.minis[k] = { tk = tk, ring = ring, cx = cx, by = by, top = oy + r[2], state = "home", frame = hitF }
		end
		local nr = set.name
		p.name = Ui.text(t, "", math.floor((ox + nr[1]) * K), math.floor((oy + nr[2] + nr[4] / 2) * K) - 6, math.floor(nr[3] * K), { font = if set == L.two then "body" else "small", align = "center" })
		p.tint = Ui.box(g, ox + nr[1] + 3, oy + nr[2] + nr[4] - 1, nr[3] - 6, 1, C.line) -- 그 자리의 말의 색(발밑의 원판과 같은 색 — 직업이 같은 사람끼리도 갈라 보이게)
		p.tint.ZIndex = 6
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
		local s = math.floor(L.holes.gap * K)
		local tx = Ui.text(game, "", math.floor(cx * K - s / 2), math.floor((cy + 3) * K), s, { color = C.text, align = "center", outline = true })
		coins[i] = { coin = coin, text = tx, x = cx, y = cy }
	end
	local br = L.btn
	local gold = Ui.group(game, math.floor(br[1] * K), math.floor(br[2] * K), math.floor(br[3] * K), math.floor(br[4] * K), "Do_yutThrow")
	local goldText = lettering(gold, br[3] * K / 2, (br[4] - 1.5) * K / 2, math.floor(br[3] * K) - 4, math.floor((br[4] - 1) * K), 4)
	local function setGold(text: string, on: boolean)
		local c = if on then LOOK.gold else LOOK.dim
		goldText.set(text, c[1], c[2])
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
	-- 「쓸 윷」의 줄(내가 옮길 차례 — 구멍과 금빛 단추의 자리를 덮는다): 나온 윷마다 단추 하나(같은 윷은 한 단추에 x n). 말을 고르기 전에는 어둡다
	local barX, barY = math.floor(87.5 * K), math.floor(154.5 * K)
	local barW, barH = math.floor(145 * K), math.floor(21.5 * K)
	local bar = Ui.group(game, barX, barY, barW, barH, "Bar")
	bar.ZIndex = 7
	Ui.box(bar, 0, 0, barW, barH, NAVY)
	Ui.box(bar, 0, 0, barW, 1, EDGE)
	Ui.box(bar, 0, barH - 1, barW, 1, EDGE)
	local chips = {}
	for i = 1, 8 do
		local f = Ui.group(bar, 0, 3, 40, barH - 6, "Do_yutPick" .. i)
		f.ZIndex = 2
		f.Visible = false
		local back_ = Ui.box(f, 0, 0, 40, barH - 6, hex("#2a2f5c"))
		local edge = {}
		for q = 1, 4 do
			edge[q] = Ui.box(f, 0, 0, 1, 1, EDGE)
			edge[q].ZIndex = 3
		end
		local ig = Ui.group(f, 0, 0, 2, 2, "Icon")
		ig.ZIndex = 4
		local coinS = snap(if barH >= 38 then 0.75 else 0.6) * K
		local coin = part(ig, "res_r1", 4, coinS, nil, true)
		coin.label.Position = UDim2.fromScale(0.5, 0.5)
		local name = Ui.text(f, "", 0, 0, 40, { outline = true, z = 6 })
		local tag = Ui.text(f, "", 0, 0, 40, { outline = true, z = 6 })
		chips[i] = { frame = f, back = back_, edge = edge, icon = ig, coin = coin, coinS = coinS, name = name, tag = tag, opt = nil :: any, res = nil :: number? }
		Ui.hit(f).Activated:Connect(function()
			local q = chips[i]
			if q.opt then
				view.use(q.opt)
			elseif q.res then
				view.say(W.pickFirst, C.gold)
				view.paint()
			end
		end)
	end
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
		if data and data.phase == "play" then
			view.askLeave() -- (두는 중에는 한 번 묻는다 — 잘못 누르면 그 판을 잃었다: 2026-12-31 S927)
		else
			view.send("leave")
		end
	end, { h = 20, font = "small" })
	leaveBtn.frame.Name = "Do_yutLeave"
	local helpBtn = Ui.button(game, W.help, w - leaveW - helpW - 6, SY, helpW, function()
		view.help(true)
	end, { h = 20, font = "small" })
	helpBtn.frame.Name = "Do_yutHelp"
	local SECW = 34
	local status = Ui.text(game, "", 2, SY + 4, w - leaveW - helpW - 20 - SECW, { font = "body" })
	local secText = Ui.text(game, "", w - leaveW - helpW - 14 - SECW, SY + 4, SECW, { font = "body", align = "right" }) -- 이 차례의 남은 초(2026-12-31 S927 — 전에는 막대뿐이었다)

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
	-- 판에서 나갈까요?(두는 중)
	local quit = Ui.group(words, 0, 0, w, h, "Quit")
	quit.ZIndex = 8
	quit.Visible = false
	do
		local shade = Ui.box(quit, 0, 0, w, h, Color3.fromRGB(8, 8, 18), 0.45)
		Ui.hit(Ui.group(shade, 0, 0, w, h, "Shade")).Activated:Connect(function()
			quit.Visible = false
		end)
		local cw, ch = math.min(300, w - 40), 92
		local g = Ui.group(quit, math.floor((w - cw) / 2), math.floor((LH - ch) / 2), cw, ch, "Plate")
		g.ZIndex = 2
		Ui.hit(Ui.group(g, 0, 0, cw, ch, "Stop"))
		Ui.box(g, 0, 0, cw, ch, Color3.fromRGB(18, 18, 36), 0.02)
		Ui.box(g, 0, 0, cw, 1, EDGE)
		Ui.box(g, 0, ch - 1, cw, 1, EDGE)
		Ui.text(g, W.quitAsk, 10, 12, cw - 20, { font = "body", align = "center" })
		Ui.text(g, W.quitLine, 10, 32, cw - 20, { color = C.dim, align = "center", lines = 2, line = 12 })
		local bw = math.floor((cw - 26) / 2)
		local yes = Ui.button(g, W.quitYes, 10, ch - 32, bw, function()
			quit.Visible = false
			view.send("leave")
		end, { h = 24 })
		yes.frame.Name = "Do_yutQuitYes"
		local no = Ui.button(g, W.quitNo, 16 + bw, ch - 32, bw, function()
			quit.Visible = false
		end, { main = true, h = 24 })
		no.frame.Name = "Do_yutQuitNo"
	end
	function view.askLeave()
		card.Visible = false
		quit.Visible = true
	end
	-- 도움말: 「하는 법」 · 「달의 힘」 두 장(처음 열 때 짓는다 — 2026-12-31 S927: 전에는 힘의 목록만 있고 두는 법은 목록의 두 줄뿐이었다)
	local helpG, helpPages, helpTabs = nil, {}, {}
	local helpAt = "how"
	local function helpShow(id: string)
		helpAt = id
		for k, g in helpPages do
			g.Visible = k == id
		end
		for k, t in helpTabs do
			t:setOn(k == id)
		end
	end
	function view.help(on: boolean)
		if on and not helpG then
			helpG = Ui.group(words, 0, 0, w, h, "Help")
			helpG.ZIndex = 7
			Ui.hit(Ui.group(helpG, 0, 0, w, h, "Stop"))
			Ui.box(helpG, 0, 0, w, h, Color3.fromRGB(16, 16, 32), 0.02)
			Ui.box(helpG, 0, 0, w, 1, EDGE)
			Ui.box(helpG, 0, h - 1, w, 1, EDGE)
			local tx = 10
			for _, q in { { "how", W.howTab }, { "pow", W.powers } } do
				local t = Ui.tab(helpG, q[2], tx, 5, function()
					helpShow(q[1])
				end)
				t.frame.Name = "Do_yutHelp_" .. q[1]
				helpTabs[q[1]] = t
				tx += Ui.measure(q[2]) + 22
			end
			local TOP = 28
			-- 하는 법
			local how = Ui.group(helpG, 0, TOP, w, h - TOP, "How")
			helpPages.how = how
			local rowH = math.floor((h - TOP - 4) / #W.how)
			for i, q in W.how do
				local y = (i - 1) * rowH + 2
				if q[1] == "res" then
					Ui.text(how, q[2], 14, y + 2, w - 28, { font = "body" })
					local cw = math.floor((w - 28) / 6)
					for k, r in { 1, 2, 3, 4, 5, Yut.BACKDO } do
						local ig = Ui.group(how, 14 + (k - 1) * cw + 10, y + math.floor(rowH / 2) + 7, 2, 2, "Icon")
						local ic = part(ig, coinOf(r), 2, iconScale(1), nil, true)
						ic.label.Position = UDim2.fromScale(0.5, 0.5)
						Ui.text(how, resName(r), 14 + (k - 1) * cw + 23, y + math.floor(rowH / 2) + 3, cw - 24, { color = C.gold })
					end
				else
					local ig = Ui.group(how, 28, y + math.floor(rowH / 2), 2, 2, "Icon")
					local ic = part(ig, q[1], 2, iconScale(1.2), nil, true)
					ic.label.Position = UDim2.fromScale(0.5, 0.5)
					Ui.text(how, q[2], 52, y + math.floor(rowH / 2) - 11, w - 64, { font = "body", lines = 2, line = 13 })
				end
				if i > 1 then
					Ui.box(how, 14, y - 1, w - 28, 1, C.line, 0.6)
				end
			end
			-- 달의 힘
			local pow = Ui.group(helpG, 0, TOP, w, h - TOP, "Pow")
			helpPages.pow = pow
			Ui.text(pow, W.powerWhen, 10, 0, w - 20, { color = C.dim })
			local cw = math.floor(w / 2)
			local step = math.floor((h - TOP - 14) / 8)
			for n, kind in { "y", "h" } do
				for i, q in D.powers[kind] do
					local x, y = (n - 1) * cw + 8, 13 + (i - 1) * step
					local ig = Ui.group(pow, x, y + 1, 32, 32, "Icon")
					local ic = part(ig, "pw_" .. q.id, 2, iconScale(1.2), nil, true)
					ic.label.Position = UDim2.fromScale(0.5, 0.5)
					Ui.text(pow, q.name, x + 38, y + 1, cw - 54, { color = if kind == "y" then VIOLET else ORANGE })
					Ui.text(pow, q.line, x + 38, y + 13, cw - 54, { color = C.text, lines = 2, line = 11 })
				end
			end
			local b = Ui.button(helpG, W.close, w - 74, 3, 66, function()
				view.help(false)
			end, { h = 20, font = "small" })
			b.frame.Name = "Do_yutHelpClose"
			helpShow(helpAt)
		end
		if helpG then
			helpG.Visible = on
		end
	end

	------------------------------------------------------------------ 이펙트(그림의 점) — 번쩍임 · 꽃가루(이겼을 때) · 날아가는 말 · 큰 글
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
	-- 잠깐 뜨는 큰 글(그림의 점 (x, y)) — 꾸민 글씨 · 짙은 판 위에 · 움직이지 않는다(2026-12-31 S927). bare = 판 없이(남색 띠 위)
	local function pop(text: string, x: number, y: number, look: { Color3 }, dur: number?, bare: boolean?, size: number?)
		local g = Ui.group(words, 0, 0, w, 2, "Pop")
		g.ZIndex = 5
		local it = lettering(g, 0, 0, math.floor(w * 0.6), math.floor((size or 14) * K), 3)
		it.set(text, look[1], look[2])
		local cx = math.clamp(x * K, it.w / 2 + 8, w - it.w / 2 - 8)
		local cy = math.clamp(y * K, it.h / 2 + 6, LH - it.h / 2 - 6)
		it.move(cx, cy)
		if not bare then
			local bw, bh = math.floor(it.w + 7 * K), math.floor(it.h + 3 * K)
			local plate = Ui.box(g, math.floor(cx - bw / 2), math.floor(cy - bh / 2), bw, bh, NAVY, 0.06)
			Ui.box(plate, 0, 0, bw, 1, EDGE)
			Ui.box(plate, 0, bh - 1, bw, 1, EDGE)
		end
		addFx(dur or 1, function() end, function()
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
	local function setBand(on: boolean)
		band.Visible = on
	end
	bandTop.Position = UDim2.fromOffset(0, 0)
	bandLow.Position = UDim2.fromOffset(0, 53)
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
	view.say = say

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
					tk.draw(cx, cy, 0, "idle", 0) -- (가만히 선다)
					tk.fade(0)
					tk.count:color(C.gold)
					if tk.n > 1 then
						tk.count:set("x" .. tk.n)
						tk.count:move(math.floor((cx + 9) * K - 13), math.floor((cy + 1) * K))
					end
				end
				tk.ring.at(tk.x or 0, tk.y or 0)
				tk.ring.show(false)
			end
		end
		local list_ = st and st.marks or {}
		for i, m in marks do
			local q = list_[i]
			m.show(q ~= nil)
			if q then
				m.set(if q.kind == "gate" then "gate_6" else "bomb_0")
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
			p.tint.Visible = not gone
			for _, m in p.minis do
				m.tk.show(not gone and st ~= nil)
				for _, e in m.ring do
					e.Visible = false
				end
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
			p.tint.BackgroundColor3 = SEAT[seat]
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
				local can = m.state == "home" and seat == my and srcs.new ~= nil and not pick
				for _, e in m.ring do
					e.Visible = can
					e.BackgroundColor3 = if from == "new" then C.accent else C.gold
				end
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
		if ev.auto and ev.seat == mySeat() then
			say(W.autoPlay, C.red)
			return
		end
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
			pop(W.gatePop, x, y - 26, LOOK.gold, 1.2)
			Music.sfx("fk_pouch")
		elseif ev.mark == "bomb" then
			play("bomb", x, y + 5, 3, 11, 14, 0.8, 40 / 44)
			flyHome(ev.seat, who, x, y, ev.stack or 1)
			pop(W.bombPop, x, y - 26, LOOK.red, 1.1)
			Music.sfx("yt_catch")
		elseif ev.catch and #ev.catch > 0 then
			spark(x, y - 4)
			for _, c in ev.catch do
				flyHome(c.seat, whoOf(c.seat), x, y, c.n or 1)
			end
			pop(W.catchPop, x, y - 30, LOOK.gold, 1.1)
			local p = shownPanels[ev.seat]
			if p then
				p.hopT = os.clock()
			end
		elseif (ev.out or 0) > 0 then
			flyOut(ev.seat, who, x, y, ev.out)
			pop(W.outPop, x - 14, y - 30, LOOK.gold, 1.2)
			Music.sfx("fk_pouch")
		elseif old and ev.from ~= nil then
			for _, p in old.pieces[ev.seat] or {} do -- 제 말이 서 있던 밭에 섰다 = 업었다
				if p.at == "board" and p.spot == path[#path] and p.spot ~= ev.from then
					pop(W.stackPop, x, y - 30, LOOK.mint, 1)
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

	------------------------------------------------------------------ 말을 고르고 → 쓸 윷을 고른다(2026-12-31 S927)
	-- 지금 움직일 수 있는 말마다의 쓸 수 있는 윷(같은 윷이 여럿이면 하나로) — 내가 옮길 차례가 아니면 빈 표
	local function readSrcs()
		table.clear(srcs)
		local st = data and data.st
		local my = mySeat()
		local mine, phase = myTurn()
		if not (st and my and mine and phase == "move" and not anim) then
			return
		end
		local rules = rulesOf(st)
		local mineAt = {}
		for _, q in st.pieces[my] do
			if q.at == "board" and q.spot ~= nil then
				mineAt[q.spot] = true
			end
		end
		local seen = {}
		for ri, res in st.results do
			if not seen[res] then
				seen[res] = true
				for _, m in Yut.moves(rules, my, ri) do
					local tag = if m.to == "goal" then "goal" elseif #m.catch > 0 then "catch" elseif mineAt[m.to] and m.to ~= m.from then "stack" else nil
					srcs[m.from] = srcs[m.from] or {}
					table.insert(srcs[m.from], { from = m.from, ri = ri, res = res, to = m.to, tag = tag })
				end
			end
		end
		if from ~= nil and not srcs[from] then
			from = nil
		end
		if from == nil then -- 고를 것이 하나뿐이면 미리 골라 둔다
			local only, n = nil, 0
			for k in srcs do
				only, n = k, n + 1
			end
			if n == 1 then
				from = only
			end
		end
	end
	function view.choose(k: any)
		if busy or anim or pick or not srcs[k] then
			return
		end
		local n = 0
		for _ in srcs do
			n += 1
		end
		from = if from == k and n > 1 then nil else k
		note = ""
		UiSound.tap()
		view.paint()
	end
	function view.use(o: any)
		if busy or anim or pick or from == nil or o.from ~= from then
			return
		end
		from = nil
		view.send("move", o.ri, o.from)
	end
	local TAGC = { catch = "#FF8E7E", stack = "#7FE6CF", goal = "#FFD27A" }
	local TAGW = { catch = W.tagCatch, stack = W.tagStack, goal = W.tagGoal }
	-- 고른 말의 갈 자리 · 아래의 「쓸 윷」 줄
	local function paintChoice(st, my: number?)
		local list_ = if from ~= nil then srcs[from] or {} else {}
		local onSpot = {}
		for i, q in dests do
			local o = list_[i]
			q.opt = o
			q.frame.Visible = o ~= nil
			q.disc.show(o ~= nil)
			q.ring.show(o ~= nil)
			q.n:show(o ~= nil)
			q.pill.Visible = o ~= nil and o.tag ~= nil
			if o then
				local spot = if o.to == "goal" then 0 else o.to
				local x, y = spotXY(spot)
				local k = onSpot[spot] or 0 -- (걸 · 윷 · 모가 모두 「나기」면 같은 밭이다 — 옆으로 조금씩 비켜 놓는다)
				onSpot[spot] = k + 1
				x, y = x - k * 15, y
				at(q.frame, x, y)
				q.disc.set(coinOf(o.res))
				q.disc.at(x, y)
				q.ring.at(x, y)
				q.ring.color(hex(if o.tag then TAGC[o.tag] else "#FFFFFF"))
				q.n:set(if o.res == Yut.BACKDO then "-1" else tostring(o.res))
				q.n:move(math.floor((x + 6) * K - 15), math.floor((y + 9) * K - 12))
				if o.tag then
					q.tag:set(TAGW[o.tag])
					q.tag:color(hex(TAGC[o.tag]))
					local pw = Ui.measure(TAGW[o.tag]) + 8
					q.tag:move(4, 1)
					q.pill.Size = UDim2.fromOffset(pw, 13)
					q.pillEdge.Size = UDim2.fromOffset(pw, 1)
					q.pillEdge.BackgroundColor3 = hex(TAGC[o.tag])
					q.pill.Position = UDim2.fromOffset(math.floor(math.clamp(x * K - pw / 2, 0, w - pw)), math.floor((y + 11.5) * K))
				end
			end
		end
		for _, row in tokens do
			for _, tk in row do
				if tk.spot ~= nil then
					local can = tk.seat == my and srcs[tk.spot] ~= nil and not pick
					tk.ring.show(can)
					tk.ring.color(if from == tk.spot then C.accent else C.gold)
					local under = onSpot[tk.spot] ~= nil and from ~= tk.spot
					tk.fade(if under then 0.45 else 0)
					tk.count:show(tk.n > 1 and not under)
				end
			end
		end
		-- 아래 줄: 나온 윷(같은 것은 하나로)
		local mine, phase = myTurn()
		local on = st ~= nil and data.phase == "play" and mine and phase == "move" and not anim
		bar.Visible = on
		if not on then
			return
		end
		local kinds, count = {}, {}
		for _, res in st.results do
			if not count[res] then
				table.insert(kinds, res)
			end
			count[res] = (count[res] or 0) + 1
		end
		local n = math.min(#kinds, #chips)
		local gap = 3
		local cw = math.min(math.floor(48 * K), math.floor((barW - 6 - (n - 1) * gap) / math.max(1, n)))
		local x0 = math.floor((barW - (cw * n + gap * (n - 1))) / 2)
		local ch = barH - 6
		for i, q in chips do
			local res = kinds[i]
			q.frame.Visible = res ~= nil
			q.res, q.opt = res, nil
			if res == nil then
				continue
			end
			for _, o in list_ do
				if o.res == res then
					q.opt = o
				end
			end
			local ok = q.opt ~= nil
			local edge = if ok then (if q.opt.tag then hex(TAGC[q.opt.tag]) else C.accent) else hex("#5a5f86")
			q.frame.Position = UDim2.fromOffset(x0 + (i - 1) * (cw + gap), 3)
			q.frame.Size = UDim2.fromOffset(cw, ch)
			q.back.Size = UDim2.fromOffset(cw, ch)
			q.back.BackgroundColor3 = if ok then hex("#2f3f6e") else hex("#20233f")
			for e, b in { { 0, 0, cw, 1 }, { 0, ch - 1, cw, 1 }, { 0, 0, 1, ch }, { cw - 1, 0, 1, ch } } do
				q.edge[e].Position, q.edge[e].Size = UDim2.fromOffset(b[1], b[2]), UDim2.fromOffset(b[3], b[4])
				q.edge[e].BackgroundColor3 = edge
			end
			local tagText = if ok and q.opt.tag then TAGW[q.opt.tag] elseif count[res] > 1 then "x" .. count[res] else ""
			local nw, tw = Ui.measure(resName(res)), if tagText ~= "" then Ui.measure(tagText) else 0
			local cd_ = math.floor(19 * q.coinS + 0.5) -- 그림의 폭
			local side = cd_ + 5 + math.max(nw, tw) + 6 <= cw -- 옆으로 나란히 드는가(아니면 그림 아래에 이름)
			q.name:set("") -- (폭을 먼저 바꾸면 앞의 글이 잘린다)
			q.tag:set("")
			q.coin.set(coinOf(res))
			q.coin.fade(if ok then 0 else 0.45)
			q.name:color(if ok then C.text else C.dim)
			q.tag:color(if ok and q.opt.tag then hex(TAGC[q.opt.tag]) else C.gold)
			if side then
				local x1 = math.floor((cw - (cd_ + 5 + math.max(nw, tw))) / 2)
				q.icon.Position = UDim2.fromOffset(x1 + math.floor(cd_ / 2) - 1, math.floor(ch / 2) - 1)
				local two = tagText ~= ""
				q.name:limit(nw + 4)
				q.name:move(x1 + cd_ + 5, math.floor(ch / 2) - (if two then 11 else 5))
				q.tag:limit(math.max(8, tw + 4))
				q.tag:move(x1 + cd_ + 5, math.floor(ch / 2) + 1)
				q.tag:set(tagText)
			else
				q.icon.Position = UDim2.fromOffset(math.floor(cw / 2) - 1, math.floor((ch - 11) / 2))
				q.name:limit(cw)
				q.name:move(math.max(0, math.floor((cw - nw) / 2)), ch - 12)
				q.tag:set("") -- (좁은 칸 — 갈 자리에 적혀 있다)
			end
			q.name:set(resName(res))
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
		if not seated then
			clearChamp()
			anim = nil
			for k = 1, 4 do -- (움직이던 윷가락 · 힘의 그림도 걷는다 — 2026-12-30 S921: 구르는 동안 나가면 목록 위에 남았다)
				view.sticks[k].hide()
			end
			view.powIcon.show(false)
			table.clear(srcs)
			from = nil
			pick = nil
			card.Visible = false
			quit.Visible = false
			placeTokens(nil, nil, nil)
			mover.show(false)
			paintPanels(nil)
			paintPick(nil)
			setBand(false)
			paintChoice(nil, nil)
			for _, c in coins do
				c.coin.show(false)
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
		if data.phase ~= "play" then
			quit.Visible = false
		end
		-- 말 · 판
		readSrcs()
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
				line, lineColor = if phase == "throw" then W.turnMe elseif from ~= nil then W.pickRes else W.pickMe, C.accent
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
				champ.tk.set(champ.who, "joy", 4)
				champ.tk.at(MX, MY + 38)
				confetti(MX, B.y + 50, 44)
				pop(Format.fill(W.winner, { name = nameOf(st.winner) }), MX, B.y + 14, LOOK.gold, 4)
				Music.sfx("rc_newbest")
			end
		elseif data.phase ~= "end" then
			clearChamp()
		end
		-- 나온 윷
		local results = (st and st.results) or {}
		local rolling = anim ~= nil and (anim.kind == "throw" or anim.kind == "result")
		for i, c in coins do
			local r = results[i]
			local on = r ~= nil and not waiting and data.phase == "play" and not (rolling and i == #results) -- (구르는 동안에는 막 나온 윷만 감춘다)
			c.coin.show(on)
			c.text:set(if on and i == #coins and #results > #coins then "+" .. (#results - #coins) elseif on then (if r == Yut.BACKDO then "-1" else tostring(r)) else "")
			if on then
				c.coin.set(coinOf(r))
			end
		end
		paintChoice(st, my)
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
		local lit = goldOn
		goldOn = goldOn and not busy
		setGold(label, lit) -- (보내는 동안에는 어둡게 하지 않는다 — 누를 때마다 깜박였다: 2026-12-31 S927)
		goldOff.Visible = not lit
		gold.Visible = true
		if data.phase == "end" or (waiting and not host) then -- (누를 것이 없다 — 어둡게만)
			goldOn = false
			goldOff.Visible = true
			setGold("", false)
		end
		-- 기다리는 판
		wait.Visible = waiting
		if waiting then
			waitText:set(if #data.seats < D.minPlay then W.needMore elseif host then Format.fill(W.waiting, { n = #data.seats, max = D.seats }) else W.hostWait)
		end
		botBtn.frame.Visible = waiting and host
		botOutBtn.frame.Visible = waiting and host
		botBtn:setEnabled(#data.seats < D.seats)
		local anyBot = false
		for _, s in data.seats do
			anyBot = anyBot or s.bot == true
		end
		botOutBtn:setEnabled(anyBot)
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
			from = nil -- (판이 바뀌었다 — 말을 새로 고른다)
			if ev.kind == "throw" then
				note = "" -- (결과의 글은 윷가락이 멈춘 뒤에 — 먼저 적으면 던지는 재미가 없다: 2026-12-30 S916)
			else
				tell(ev)
			end
			mover.show(false)
			setBand(false)
			for k = 1, 4 do
				view.sticks[k].hide()
			end
			if view.powIcon then
				view.powIcon.show(false)
			end
			anim = nil
			if ev.kind == "throw" then
				anim = { kind = "throw", t0 = os.clock(), ev = ev, down = {} }
				setBand(true)
				Music.sfx("yt_throw")
			elseif ev.kind == "move" and old and typeof(ev.path) == "table" and #ev.path > 0 then
				anim = { kind = "move", t0 = os.clock(), ev = ev, old = old, step = -1 }
				Music.sfx(if ev.catch and #ev.catch > 0 then "yt_catch" else "yt_move")
			elseif ev.kind == "power" then
				anim = { kind = "power", t0 = os.clock(), ev = ev, old = old }
				pick = nil
				card.Visible = false
				setBand(true)
				pop(Yut.POWER[ev.id].name, MX, MY - 17, if Yut.POWER[ev.id].kind == "y" then LOOK.violet else LOOK.orange, 0.95, true)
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
	-- 멈춘 윷가락 위에 나온 이름을 크게(가만히 — 2026-12-31 S927: 전에는 그 짐승이 띠 위를 달려 지나갔다)
	local function resultStart()
		throwStep(99) -- (다 멈춘 모습으로)
		local ev = anim.ev
		anim = { kind = "result", t0 = os.clock(), ev = ev }
		local r = ev.result
		pop(resName(r), MX, MY - 38, if r >= 4 then LOOK.gold elseif r < 0 then LOOK.red else LOOK.mint, D.resultShow, false, 16)
		if ev.again or ev.double or ev.saved then
			pop(if ev.saved then W.saved elseif ev.double then W.doubled else W.again, MX, MY + 36, LOOK.gold, D.resultShow, false, 12)
		end
		if r >= 4 then
			Music.sfx("fk_perf")
		end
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
		mover.draw(ax + (bx - ax) * u, ay + (by - ay) * u, math.sin(u * math.pi) * 8, "hop", math.min(TOK.n - 1, math.floor(frac * TOK.n)), bx < ax - 0.5)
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
		if t < open then
			view.powIcon.set("pw_" .. ev.id)
			view.powIcon.show(true)
			view.powIcon.at(MX, MY + 9)
		else
			view.powIcon.show(false)
			setBand(false)
			if not anim.done then
				anim.done = true
				powered(ev)
				view.paint()
			end
		end
		if t >= D.powerShow then
			anim = nil
			setBand(false)
			view.paint()
		end
	end
	local function panelStep(now: number)
		for _, p in shownPanels do
			-- 얼굴 · 기다리는 말: 가만히 선다. 잡거나 잡혔을 때 · 이겼을 때만 그 표정으로 바뀐다(움직이지 않는다 — 2026-12-31 S927)
			local clip, f = "idle", 0
			if now >= p.hopT and now - p.hopT < 1.2 then
				clip, f = "joy", 4
			elseif now >= p.hitT and now - p.hitT < 1.4 then
				clip, f = "hit", 10
			elseif data and data.phase == "end" and data.st and data.st.winner == p.seat then
				clip, f = "joy", 4
			end
			p.face.set(p.who, clip, f, p.cx > MX)
			p.face.label.Position = UDim2.fromScale(p.fx / p.set.win[3], p.fy / p.set.win[4])
			for _, m in p.minis do
				if m.state ~= "none" then
					m.tk.set(p.who, if m.state == "done" then "joy" else "idle", if m.state == "done" then 4 else 0)
				end
			end
			if p.turn and dueAt then
				local u = math.clamp((dueAt - now) / dueLen, 0, 1)
				p.time.Visible = true
				p.time.Size = UDim2.fromOffset(math.max(1, math.floor(p.timeW * u)), p.set.time[4])
				p.time.BackgroundColor3 = if u < 0.3 then C.red else C.accent
			end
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
					resultStart()
					tell(anim.ev)
				end
			elseif anim.kind == "result" then
				if t >= D.resultShow then
					for k = 1, 4 do
						view.sticks[k].hide()
					end
					setBand(false)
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
				pop(W.myTurn, MX, MY, LOOK.mint, 1)
			end
			wasMine = mine
		end
		panelStep(now)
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
		-- 이 차례의 남은 초(사람의 차례만)
		local left = if data and data.phase == "play" and dueAt then math.clamp(math.ceil(dueAt - now), 0, if data.st.phase == "throw" then D.throwSec else D.moveSec) else -1
		if left ~= view.leftShown then
			view.leftShown = left
			secText:set(if left >= 0 then Format.fill(W.left, { sec = left }) else "")
			secText:color(if left <= 5 then C.red else C.text)
		end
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
