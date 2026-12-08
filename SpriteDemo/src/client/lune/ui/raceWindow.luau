-- 루돌프 레이싱의 창(이벤트 창의 배너 → 이 창 — 2026-12-08 S680 · 공방 js/lune/design/winter.js의 WINTER.xmas.race · 창의 치수 = race.win).
--  사용자: "루돌프레이싱 개발들어가고 다른 래이싱게임들 참고해서만들면된다 크레이지아케이드 레이싱맵같은거" → "그냥 바로열리는 추가이벤트개념으로"
--   (크리스마스 창의 한 줄이었다 → 크리스마스와 따로 열리는 이벤트: 이벤트 창의 배너 「루돌프 레이싱」 → 이 창)
--  위 = 그림 띠(푸른 밤 · 루돌프 썰매 · 깃발 · 선물 상자 — 크리스마스 창과 같은 그림 판 ui/winterScene.luau) · 큰 제목 · 한 줄 · 「12월 8일 ~ 1월 27일」 · D-n
--  가운데 = 규칙 칸(차례 · 아이템 · 보상 · 칭호 — 줄마다 두 줄까지) · 오늘의 기록(이 서버 · 빠른 차례 다섯 — 이름은 옮기지 않는다)
--  아래 = 내 일(「오늘 2/5판 · 내 최고 기록 1:45.20」 · 줄에 선 동안 「기다리는 사람 3/8 · 출발까지 12초」 — 그림마다) + 「참가」/「그만」 · 결과 한 줄
--  하는 일은 모두 서버(server/lune/modules/raceGame.luau — ctx.raceDo) · 셈 = shared/lune/sim/race.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Race = require(lune.sim.race)
local EventTab = require(lune.sim.eventTab)
local Titles = require(lune.sim.titles)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local RaceWindow = {}
local C = Ui.COLOR
local D = Race.DATA
local W = Race.WORDS
local K = D.win
local LOOK = require(lune.data["winter.generated"]).event.look
local DLEFT = require(lune.sim.winter).WORDS.dLeft -- (「D-2」 — 「눈꽃 달밤」 창의 말)
local BIND = "LuneRaceWindow"

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 오늘의 기록 칸의 높이: 위 6 · 머리 한 줄 · 4 · 줄들 · 아래 6
function RaceWindow.boardH(): number
	return 6 + Ui.M.small + 4 + K.boardRows * (K.line + 1) + 6
end
-- 규칙 칸의 자리: 글마다 그 줄 수(한 줄 · 두 줄 — 지금 언어의 폭으로 잰다)만큼 → { y … } · 칸의 높이
--  (2026-12-08: 칸마다 두 줄로 두니 한 줄짜리 아래가 비어 사이가 들쭉날쭉했다 — 오프라인 그림으로 봄)
--  칭호 줄의 수는 가장 넓은 것(완주 10/10 · 1등 3/3)으로 잰다 — 수가 늘어 줄이 바뀌어도 겹치지 않게
function RaceWindow.rulesLayout(): ({ number }, number)
	local inner = K.w - 12
	local ys, y = {}, 4
	for i, text in RaceWindow.rules({ f = D.titles.finish.n, w = D.titles.win.n }) do
		ys[i] = y
		local lines = if Ui.measure(text) > inner then 2 else 1
		y += lines * K.line + K.ruleGap
	end
	return ys, y - K.ruleGap + 5
end
-- 창의 속: 그림 띠 · 규칙 칸 · 기록 칸 · 아래 줄(단추) · 결과 한 줄
function RaceWindow.size()
	local _, rh = RaceWindow.rulesLayout()
	return K.w, K.headH + K.gap + rh + K.gap + RaceWindow.boardH() + K.gap + Ui.M.button + 4 + Ui.M.small
end

-- 내 일의 글(서버가 준 판 v · 줄에 선 동안의 q = { n, max, leftAt } · now = q의 시계) · 색
function RaceWindow.raceLine(v, q, now: number?): (string, Color3)
	if q then
		return Format.fill(W.waiting, { n = q.n, max = q.max, s = math.max(0, math.ceil((q.leftAt or 0) - (now or 0))) }), hex(LOOK.gold)
	elseif not v then
		return W.line, C.dim
	elseif v.racing then
		return W.racing, C.text
	elseif v.queued then
		return W.joined, hex(LOOK.gold)
	elseif not v.on then
		return W.closed, C.dim
	end
	local line = Format.fill(W.today, { n = v.today or 0, d = v.daily or D.reward.daily })
	if (v.best or 0) > 0 then
		line ..= " · " .. Format.fill(W.best, { time = Race.clock(v.best / 100) })
	end
	return line, C.text
end

-- 칭호의 이름(없으면 이름표)
local function titleName(id: string): string
	local t = Titles.def(id)
	return if t and t.name then t.name else id
end

-- 규칙 칸의 글 넷(차례 · 아이템 · 보상 · 칭호 — v = 서버가 준 판: 완주 f · 1등 w)
function RaceWindow.rules(v): { string }
	local R, T = D.reward, D.titles
	return {
		W.how,
		W.items,
		Format.fill(W.reward, { d = R.daily, fin = R.finish, dnf = R.dnf, a = R.rank[1], b = R.rank[2], c = R.rank[3] }),
		-- (칭호의 이름 자리 = {ta} · {tb}: {a} · {b}는 번역의 틀에서 숫자 자리라 이름이 영문으로 바뀌지 않았다)
		Format.fill(W.titleLine, { ta = titleName(T.finish.id), f = math.min(v and v.f or 0, T.finish.n), fn = T.finish.n, tb = titleName(T.win.id), w = math.min(v and v.w or 0, T.win.n), wn = T.win.n }),
	}
end

function RaceWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local note, noteTone = nil, nil
	local t0 = os.clock()
	-- 그림 띠(밤하늘 · 썰매 · 깃발 · 선물 상자 — 오른쪽 끝에서 달 앞까지)
	local headF = Ui.group(body, 0, 0, w, K.headH, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, K.headH, { ground = K.ground, sky = K.sky, dot = 1 })
	local rowW = scene.rowWidth(K.stand, 4)
	local rowX = w - 30 - rowW
	scene.row(K.stand, rowX, 4)
	-- 글은 그림 줄의 왼쪽에만 · D-n은 큰 제목의 오른쪽
	local textW = math.max(120, math.min(200, rowX - 12 - 6))
	local titleW = math.min(Ui.measure(W.name, "title"), 180)
	Ui.text(headF, W.name, 13, 9, 180, { font = "title", color = hex(LOOK.titleShade) })
	Ui.text(headF, W.name, 12, 8, 180, { font = "title", color = hex(LOOK.title) })
	local dLeft = Ui.text(headF, "", 12 + titleW + 8, 14, math.max(40, textW - titleW - 8), { color = hex(LOOK.purse) })
	Ui.text(headF, W.line, 12, 31, textW, { color = hex(LOOK.sub), lines = 2, line = 11 })
	Ui.text(headF, Format.fill(W.when, { ma = D.from[2], da = D.from[3], mb = D.to[2], db = D.to[3] }), 12, K.ground - 17, textW, { color = hex(LOOK.purse) }) -- (눈 둔덕 위 — 둔덕은 땅에서 5 ~ 6점 솟는다)
	-- 규칙 칸(글의 줄 수만큼)
	local ry = K.headH + K.gap
	local ruleYs, rulesH = RaceWindow.rulesLayout()
	local rulesF = Ui.box(body, 0, ry, w, rulesH, C.line)
	rulesF.Name = "Rules"
	Ui.box(rulesF, 1, 1, w - 2, rulesH - 2, hex(LOOK.chip))
	local ruleTexts = {}
	for i, y in ruleYs do
		ruleTexts[i] = Ui.text(rulesF, "", 6, y, w - 12, { color = if i == 1 then hex(LOOK.gold) else C.text, lines = 2, line = K.line })
	end
	-- 오늘의 기록
	local by = ry + rulesH + K.gap
	local bh = RaceWindow.boardH()
	local boardF = Ui.box(body, 0, by, w, bh, C.line)
	boardF.Name = "Board"
	Ui.box(boardF, 1, 1, w - 2, bh - 2, hex(LOOK.chip))
	Ui.text(boardF, W.board, 6, 6, w - 12, { color = hex(LOOK.gold) })
	local rows = {}
	for i = 1, K.boardRows do
		local y = 6 + Ui.M.small + 4 + (i - 1) * (K.line + 1)
		rows[i] = {
			n = Ui.text(boardF, "", 6, y, 16, { color = C.dim }),
			name = Ui.text(boardF, "", 24, y, w - 24 - 76, { raw = true }), -- (사람 이름은 옮기지 않는다)
			time = Ui.text(boardF, "", w - 76, y, 70, { align = "right" }),
		}
	end
	local noneText = Ui.text(boardF, "", 24, 6 + Ui.M.small + 4, w - 30, { color = C.dim })
	-- 아래 줄: 내 일 · 「참가」/「그만」 · 결과 한 줄
	local fy = by + bh + K.gap
	local mine = Ui.text(body, "", 0, fy + math.floor((Ui.M.button - Ui.M.small) / 2), w - K.btnW - 8, { color = C.text })
	local noteText = Ui.text(body, "", 0, fy + Ui.M.button + 4, w, { color = C.dim })
	local shown = ""
	local function raceState()
		local v, q, now = nil, nil, nil
		if ctx.race then
			v, q, now = ctx.race()
		end
		return v, q, now
	end
	local btn = Ui.button(body, W.join, w - K.btnW, fy, K.btnW, function()
		if ctx.raceDo then
			local v, q = raceState()
			local res = ctx.raceDo(if q or (v and v.queued) then "cancel" else "join")
			if res and res.msg then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			end
		end
		view.refresh()
	end, { main = true })
	btn.frame.Name = "RaceJoin"
	-- 내 일 · 단추(줄에 선 동안은 그림마다 — 출발까지의 초가 줄어든다)
	local function mineRefresh()
		local v, q, now = raceState()
		local text, tone = RaceWindow.raceLine(v, q, now)
		if text ~= shown then
			shown = text
			mine:set(text)
			mine:color(tone)
		end
		local queued = q ~= nil or (v ~= nil and v.queued == true)
		btn:setText(if queued then W.cancel else W.join)
		btn:setEnabled(v ~= nil and (queued or (v.on == true and not v.racing)))
	end

	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
		if ctx.race and select(2, ctx.race()) then
			mineRefresh()
		end
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	function view.refresh()
		local v = raceState()
		-- D-n(오늘이 마지막 날이면 D-0 · 닫혔으면 「지금은 열려 있지 않다」)
		local now = EventTab.clock()
		local on = Race.on(now)
		dLeft:set(if on then Format.fill(DLEFT, { n = Race.dayAt(D.to) - Race.day(now) }) else "")
		for i, text in RaceWindow.rules(v) do
			ruleTexts[i]:set(text)
		end
		local board = (v and v.board) or {}
		for i, r in rows do
			local e = board[i]
			r.n:set(if e then tostring(i) else "")
			r.name:set(if e then tostring(e.name) else "")
			r.time:set(if e then Race.clock(e.time) else "")
		end
		noneText:set(if #board == 0 then W.none else "")
		mineRefresh()
		noteText:set(note or (if v and not v.on then W.off else ""))
		noteText:color(noteTone or C.dim)
	end
	if ctx.raceFetch then
		ctx.raceFetch()
	end
	view.refresh()
	return view
end

return RaceWindow
