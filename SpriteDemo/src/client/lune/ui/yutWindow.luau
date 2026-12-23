-- 윷놀이 창 — 메뉴 → 「함께」 → 「윷놀이」(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로").
--  판에 앉지 않았으면 = 열린 판 목록(「앉기」) · 「판 만들기」. 앉았으면 = 왼쪽 29밭의 판 · 오른쪽 자리 · 윷가락 · 나온 윷 · 「윷 던지기」 · 「새 말」 · 「일어나기」.
--  내 차례에 옮길 때: 나온 윷(칩)을 고르면 옮길 수 있는 말마다 「갈 곳」이 판에 빈 네모로 보인다 → 내 말이나 그 네모를 누르면 옮긴다.
--  서버 server/lune/modules/yutGame.luau(Net "Yut" — 돌려받는 것 { ok, msg, list, view } · 판이 바뀌면 "YutState"로 앉은 사람 모두에게) ·
--  규칙 = shared/lune/sim/yut.luau(갈 곳의 셈도 같은 것) · 수 · 글 · 치수 = 공방 design/yut.js(data/yut.generated).
--  창이 닫혀 있을 때 내 판이 시작되면 창이 저절로 열린다(YutWindow.init — boot가 한 번 부른다).
--  윷가락 · 말 · 판은 코드로 그린 것(그림이 아직 없다 — 임시).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local lune = ReplicatedStorage.shared.lune
local Format = require(lune.ui.format)
local Net = require(lune.net.net)
local Yut = require(lune.sim.yut)
local Ui = require(script.Parent.ui)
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
local MAT, LINE, SPOT, EDGE = hex(L.mat), hex(L.line), hex(L.spotFill), hex(L.spotEdge)
local FLAT, ROUND, MARK, BACKMARK = hex(L.flat), hex(L.round), hex(L.mark), hex(L.backdoMark)

function YutWindow.size(): (number, number)
	return L.w, L.h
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

-- 밭의 가운데(판의 왼쪽 위에서)
local function spotXY(spot: number): (number, number)
	local p = D.spots[spot + 1]
	local inner = B.size - 2 * B.margin
	return B.margin + p[1] * inner, B.margin + p[2] * inner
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

	-- 맨 위 한 줄
	local status = Ui.text(body, "", 0, 0, w, { font = "body" })

	------------------------------------------------------------------ 목록
	local lobby = Ui.group(body, 0, 0, w, h, "Lobby")
	Ui.text(lobby, W.rules, 0, 2, w, { color = C.dim, lines = 2 })
	local noneText = Ui.text(lobby, W.none, 0, L.lobbyTop + 6, w, { color = C.dim })
	local rows = {}
	for i = 1, D.maxTables do
		local y = L.lobbyTop + (i - 1) * L.lobbyRow
		local line = Ui.box(lobby, 0, y + L.lobbyRow - 1, w, 1, C.line, 0.6)
		local name = Ui.text(lobby, "", 2, y + 6, 150, { font = "body" })
		local info = Ui.text(lobby, "", 156, y + 7, w - 156 - 72, { color = C.dim })
		local btn = Ui.button(lobby, W.join, w - 64, y + 1, 64, function()
			local t = list[i]
			if t then
				view.send("join", t.id)
			end
		end, { h = 22 })
		btn.frame.Name = "Do_yutJoin" .. i
		rows[i] = { line = line, name = name, info = info, btn = btn }
	end
	local lobbyMsg = Ui.text(lobby, "", 0, h - 18, w - 110, { color = C.dim })
	local makeBtn = Ui.button(lobby, W.make, w - 100, h - 24, 100, function()
		view.send("make")
	end, { main = true, h = 24 })
	makeBtn.frame.Name = "Do_yutMake"

	------------------------------------------------------------------ 판
	local game = Ui.group(body, 0, 0, w, h, "Game")
	local board = Ui.group(game, B.x, L.top, B.size, B.size + B.foot, "Board")
	Ui.box(board, 0, 0, B.size, B.size + B.foot, MAT)
	-- 바깥 네모의 선
	do
		local a, z = spotXY(10) -- 왼쪽 위
		local x1, y1 = spotXY(0) -- 오른쪽 아래
		Ui.box(board, a - 1, z - 1, x1 - a + 2, 2, LINE)
		Ui.box(board, a - 1, y1 - 1, x1 - a + 2, 2, LINE)
		Ui.box(board, a - 1, z - 1, 2, y1 - z + 2, LINE)
		Ui.box(board, x1 - 1, z - 1, 2, y1 - z + 2, LINE)
		-- 안길 두 줄(점선)
		local function dots(s0: number, s1: number)
			local ax, ay = spotXY(s0)
			local bx, by = spotXY(s1)
			local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
			local n = math.floor(len / B.dotGap)
			for k = 0, n do
				local f = k / n
				Ui.box(board, math.floor(ax + (bx - ax) * f - B.dot / 2), math.floor(ay + (by - ay) * f - B.dot / 2), B.dot, B.dot, LINE)
			end
		end
		dots(5, 15)
		dots(10, 0)
	end
	-- 밭
	local bigSet = {}
	for _, s in D.big do
		bigSet[s] = true
	end
	for s = 0, 28 do
		local cx, cy = spotXY(s)
		local size = if bigSet[s] then B.bigSpot else B.spot
		Ui.box(board, math.floor(cx - size / 2), math.floor(cy - size / 2), size, size, EDGE)
		Ui.box(board, math.floor(cx - size / 2) + 1, math.floor(cy - size / 2) + 1, size - 2, size - 2, SPOT)
	end
	do -- 「참먹이」 = 오른쪽 아래 모서리 밑(멍석에 덧댄 줄 — 판의 선 · 점선과 겹치지 않는다)
		local _, gy = spotXY(0)
		Ui.text(board, W.goal, B.size - 2 - 100, gy + B.bigSpot / 2 + 2, 100, { color = EDGE, align = "right" })
	end
	-- 갈 곳(내 차례에 고른 윷으로 옮길 수 있는 말마다 하나) — 말들 위에 놓는다(ZIndex 3: 잡을 말 · 업을 말이 서 있는 밭에서도 이 네모가 눌린다 ·
	--  속이 빈 테두리라 그 밭의 말이 보인다). (전에는 말 아래에 있어 남의 말이 선 밭을 누르면 그 말의 밭을 보내 서버가 받지 않았다 — 시험 248)
	local ghosts = {}
	for i = 1, 6 do
		local g = Ui.group(board, 0, 0, B.hit, B.hit, "Ghost" .. i)
		g.ZIndex = 3
		local o = B.piece + 4
		local e0 = math.floor((B.hit - o) / 2)
		Ui.box(g, e0, e0, o, 2, C.accent)
		Ui.box(g, e0, e0 + o - 2, o, 2, C.accent)
		Ui.box(g, e0, e0, 2, o, C.accent)
		Ui.box(g, e0 + o - 2, e0, 2, o, C.accent)
		local hit = Ui.hit(g)
		g.Visible = false
		ghosts[i] = { frame = g, from = nil }
		hit.Activated:Connect(function()
			local q = ghosts[i]
			if q.from ~= nil then
				view.send("move", sel, q.from)
			end
		end)
	end
	-- 말(자리마다 넷 — 같은 밭의 말은 맨 앞 하나만 보이고 수를 적는다)
	local tokens = {}
	local function makeToken(parent: Instance, color: Color3, name: string)
		local g = Ui.group(parent, 0, 0, B.hit, B.hit, name)
		local o = (B.hit - B.piece) / 2
		local back = Ui.box(g, o, o, B.piece, B.piece, Color3.new(0.1, 0.08, 0.06))
		local fill = Ui.box(back, 1, 1, B.piece - 2, B.piece - 2, color)
		local count = Ui.text(g, "", 0, o + 2, B.hit, { color = Color3.new(0.1, 0.08, 0.06), align = "center" })
		return g, count, fill
	end
	for seat = 1, D.seats do
		tokens[seat] = {}
		for k = 1, D.pieces do
			local g, count = makeToken(board, SEAT[seat], "Piece" .. seat .. "_" .. k)
			local hit = Ui.hit(g)
			g.Visible = false
			local tk = { frame = g, count = count, spot = nil }
			tokens[seat][k] = tk
			hit.Activated:Connect(function()
				if tk.spot ~= nil then
					view.send("move", sel, tk.spot)
				end
			end)
		end
	end
	local mover, moverCount, moverFill = makeToken(board, SEAT[1], "Mover")
	mover.ZIndex = 4 -- (옮기는 말은 모든 것 위)
	mover.Visible = false

	-- 오른쪽 줄
	local SX, SW = L.side.x, L.side.w
	local seatRows = {}
	for i = 1, D.seats do
		local y = L.top + (i - 1) * L.seatH
		local g = Ui.group(game, SX, y, SW, L.seatH, "Seat" .. i)
		local mark = Ui.box(g, 0, 6, 10, 10, SEAT[i])
		local turn = Ui.box(g, -6, 9, 3, 4, C.accent)
		local name = Ui.text(g, "", 14, 6, 104, { font = "body" })
		local minis = {}
		for k = 1, D.pieces do
			local m = Ui.box(g, 122 + (k - 1) * 10, 8, 8, 8, SEAT[i])
			minis[k] = m
		end
		-- 끝난 판의 등수(작은 네모 넷의 자리에 — 두는 동안은 네모가 집 · 판 · 난 말을 보여 준다: 난 말 = 금색)
		local home = Ui.text(g, "", 122, 7, SW - 122, { color = C.dim })
		seatRows[i] = { frame = g, mark = mark, turn = turn, name = name, minis = minis, home = home }
	end
	-- 윷가락
	local sticks = {}
	local SK = L.stick
	for k = 1, 4 do
		local x = SX + (k - 1) * (SK.w + SK.gap)
		local g = Ui.group(game, x, SK.y, SK.w, SK.h, "Stick" .. k)
		local face = Ui.box(g, 0, 0, SK.w, SK.h, ROUND)
		local marks = {}
		for m = 1, 3 do
			marks[m] = Ui.box(face, math.floor(SK.w / 2) - 1, math.floor(SK.h * m / 4) - 1, 2, 2, MARK)
		end
		local back = Ui.box(face, math.floor(SK.w / 2) - 1, 2, 2, 3, BACKMARK)
		back.Visible = false
		sticks[k] = { frame = g, face = face, marks = marks, back = back, x = x }
	end
	local resultText = Ui.text(game, "", SX + 4 * (SK.w + SK.gap) + 6, SK.y + 6, SW - 4 * (SK.w + SK.gap) - 6, { font = "body", color = C.accent })
	local resultSub = Ui.text(game, "", SX + 4 * (SK.w + SK.gap) + 6, SK.y + 24, SW - 4 * (SK.w + SK.gap) - 6, { color = C.dim })
	local function setStick(k: number, flatUp: boolean)
		local st = sticks[k]
		st.face.BackgroundColor3 = if flatUp then FLAT else ROUND
		for _, m in st.marks do
			m.Visible = flatUp
		end
		st.back.Visible = flatUp and k == 1 and D.backdo
	end
	-- 나온 윷(눌러 고른다)
	local chips = {}
	local CH = L.chip
	for i = 1, CH.max do
		local b = Ui.button(game, "", SX + (i - 1) * (CH.w + CH.gap), CH.y, CH.w, function()
			sel = i
			view.paint()
		end, { h = CH.h, font = "small" })
		b.frame.Name = "Do_yutChip" .. i
		b.frame.Visible = false
		chips[i] = b
	end
	-- 단추
	local throwBtn = Ui.button(game, W.throw, SX, L.btnY, 110, function()
		view.send("throw")
	end, { main = true, h = 26 })
	throwBtn.frame.Name = "Do_yutThrow"
	local newBtn = Ui.button(game, W.newPiece, SX + 116, L.btnY, SW - 116, function()
		view.send("move", sel, "new")
	end, { h = 26 })
	newBtn.frame.Name = "Do_yutNew"
	-- 방장의 단추(기다리는 판)
	local botBtn = Ui.button(game, W.bot, SX, SK.y, 100, function()
		view.send("bot")
	end, { h = 24 })
	botBtn.frame.Name = "Do_yutBot"
	local botOutBtn = Ui.button(game, W.botOut, SX + 104, SK.y, SW - 104, function()
		view.send("botOut")
	end, { h = 24 })
	botOutBtn.frame.Name = "Do_yutBotOut"
	local startBtn = Ui.button(game, W.start, SX, SK.y + 30, SW, function()
		view.send("start")
	end, { main = true, h = 26 })
	startBtn.frame.Name = "Do_yutStart"
	local msgText = Ui.text(game, "", SX, L.msgY, SW, { color = C.dim, lines = 2 })
	local leaveBtn = Ui.button(game, W.leave, SX + SW - 110, L.leaveY, 110, function()
		view.send("leave")
	end, { h = 24 })
	leaveBtn.frame.Name = "Do_yutLeave"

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
			local hidHome = false
			for k = 1, D.pieces do
				local tk = tokens[seat][k]
				local p = row and row[k]
				local show = p ~= nil and p.at == "board" and first[p.spot] == k
				if show and hideSeat == seat and hideFrom == p.spot then
					show = false
				end
				if p and hideSeat == seat and hideFrom == "new" and p.at == "home" and not hidHome then
					hidHome = true -- (새 말 = 집의 말 하나)
				end
				tk.frame.Visible = show
				tk.spot = if show then p.spot else nil
				if show then
					local cx, cy = spotXY(p.spot)
					tk.frame.Position = UDim2.fromOffset(math.floor(cx - B.hit / 2), math.floor(cy - B.hit / 2))
					tk.count:set(if cnt[p.spot] > 1 then tostring(cnt[p.spot]) else "")
				end
			end
		end
	end

	-- 오른쪽 자리들
	local function paintSeats(st)
		for i = 1, D.seats do
			local r = seatRows[i]
			local s = data and data.seats and data.seats[i]
			r.frame.Visible = s ~= nil
			if s then
				local label = s.name
				if s.uid == data.host and not s.bot then
					label = label .. " (" .. W.host .. ")"
				end
				r.name:set(label)
				r.name:color(if s.uid == me and not s.bot then C.accent elseif s.gone then C.off else C.text)
				local row = st and st.pieces[i]
				for k = 1, D.pieces do -- (작은 네모: 집 = 제 색 · 판 위 = 흐린 제 색 · 난 말 = 금색)
					local p = row and row[k]
					local m = r.minis[k]
					if not p or p.at == "home" then
						m.BackgroundColor3, m.BackgroundTransparency = SEAT[i], 0
					elseif p.at == "board" then
						m.BackgroundColor3, m.BackgroundTransparency = SEAT[i], 0.7
					else
						m.BackgroundColor3, m.BackgroundTransparency = C.gold, 0
					end
				end
				-- 끝난 판 = 작은 네모 대신 등수(「1등」 — 칸이 좁아 「난 말 n / 4」 글은 두지 않는다: 시험 248이 다섯 말에서 잰다)
				local place = nil
				if data.phase == "end" and st and st.ranks then
					for p, seat in st.ranks do
						if seat == i then
							place = p
						end
					end
				end
				for _, m in r.minis do
					m.Visible = place == nil
				end
				r.home:set(if place then Format.fill(W.rank, { n = place }) else "")
				r.home:color(if place == 1 then C.gold else C.dim)
				r.turn.Visible = st ~= nil and data.phase == "play" and st.order[st.turn] == i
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

	function view.paint()
		if not alive then
			return
		end
		local seated = data ~= nil and data.phase ~= "closed"
		lobby.Visible = not seated
		game.Visible = seated
		if not seated then
			status:set("")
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
		-- 윷가락 · 나온 윷
		local showSticks = data.phase == "play" -- (기다리는 판 · 끝난 판에는 윷가락이 없다)
		for k = 1, 4 do
			sticks[k].frame.Visible = showSticks
		end
		resultText:show(showSticks)
		resultSub:show(showSticks)
		local results = (st and st.results) or {}
		if sel > #results then
			sel = 1
		end
		for i, b in chips do
			local r = results[i]
			b.frame.Visible = r ~= nil and not waiting
			if r then
				b:setText(resName(r))
				b:setMain(i == sel and mine and phase == "move")
				b:setEnabled(mine and phase == "move" and not busy)
			end
		end
		-- 갈 곳
		for _, g in ghosts do
			g.frame.Visible = false
			g.from = nil
		end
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
				end
				gi += 1
				local g = ghosts[gi]
				if g then
					local spot = if m.to == "goal" then 0 else m.to
					local cx, cy = spotXY(spot :: number)
					g.frame.Position = UDim2.fromOffset(math.floor(cx - B.hit / 2), math.floor(cy - B.hit / 2))
					g.frame.Visible = true
					g.from = m.from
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
		-- 알림 두 줄: 마지막 일 · 끝난 판이면 「이긴 판 n」(센 판) 또는 「사람 둘 이상이 끝까지 둔 판만 셉니다」(이긴 사람은 맨 위 줄에 있다 — 두 줄 칸에 셋째 줄이 생기지 않게)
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
			tell(ev)
			if ev.kind == "throw" then
				anim = { kind = "throw", t0 = os.clock(), ev = ev }
				Music.sfx("yt_throw")
			elseif ev.kind == "move" and old and typeof(ev.path) == "table" and #ev.path > 0 then
				anim = { kind = "move", t0 = os.clock(), ev = ev, old = old }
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

	-- 매 장: 윷가락이 구르고 · 말이 밭을 건너고 · 남은 초
	local lastSec = -1
	local function frame(dt: number)
		if not alive then
			return
		end
		local now = os.clock()
		if anim and anim.kind == "throw" then
			local t = now - anim.t0
			if t < D.throwShow then
				for k = 1, 4 do
					local st = sticks[k]
					local flip = math.floor((t * 14 + k * 0.7)) % 2 == 0
					setStick(k, flip)
					local hop = math.abs(math.sin(t * 9 + k)) * 10 * (1 - t / D.throwShow)
					st.frame.Position = UDim2.fromOffset(st.x, SK.y - math.floor(hop))
				end
				resultText:set("")
				resultSub:set("")
			else
				for k = 1, 4 do
					setStick(k, anim.ev.sticks and anim.ev.sticks[k] == true)
					sticks[k].frame.Position = UDim2.fromOffset(sticks[k].x, SK.y)
				end
				resultText:set(resName(anim.ev.result))
				resultSub:set(if anim.ev.again then W.again else "")
				anim = nil
				view.paint()
			end
		elseif anim and anim.kind == "move" then
			local ev = anim.ev
			local path = ev.path
			local t = now - anim.t0
			local steps = #path
			local f = t / D.stepSec
			if f >= steps then
				mover.Visible = false
				anim = nil
				view.paint()
			else
				local i = math.floor(f)
				local frac = f - i
				local function at(n: number): (number, number)
					if n <= 0 then
						if ev.from == "new" then
							return spotXY(0)
						end
						return spotXY(ev.from)
					end
					return spotXY(path[n])
				end
				local ax, ay = at(i)
				local bx, by = at(i + 1)
				local x = ax + (bx - ax) * frac
				local y = ay + (by - ay) * frac - math.sin(frac * math.pi) * 6
				moverFill.BackgroundColor3 = SEAT[ev.seat] or SEAT[1]
				moverCount:set(if (ev.stack or 1) > 1 then tostring(ev.stack) else "")
				mover.Position = UDim2.fromOffset(math.floor(x - B.hit / 2), math.floor(y - B.hit / 2))
				mover.Visible = true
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
