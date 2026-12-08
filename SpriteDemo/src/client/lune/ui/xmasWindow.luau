-- 크리스마스의 선물 창(이벤트 창의 배너 → 이 창 — 2026-11-28 · 공방 js/lune/design/winter.js의 WINTER.xmas).
--  사용자: "12월 24일부터 26일까지는 크리스마스 이벤트 별도로 … 이벤트에 크리스마스 이벤트 뜨면서 유저들한테 여러 선물주면된다. 코인도 조금주고 이런저런 크리스마스 선물도주고"
--  위 = 그림 띠(「눈꽃 달밤」 창과 같은 그림 판 ui/winterScene.luau — 붉은빛이 도는 밤 · 트리 · 크리스마스 펫) · 큰 제목 · 「날마다 산타의 선물 — 12월 26일까지 받는다」 · D-n
--  가운데 = 날마다의 선물 칸 셋(12월 24 · 25 · 26일): 날짜 · 선물의 이름 · 보상의 그림과 수 · 「받음」(초록) / 「받을 수 있다」(금빛 테) / 「12월 25일에」(흐림)
--  아래 = 「받기」(열린 선물 가운데 받지 않은 것을 모두 — 서버가 준다: ctx.xmasDo("claim")) · 결과 한 줄. 셈 = shared/lune/sim/xmas.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Xmas = require(lune.sim.xmas)
local Winter = require(lune.sim.winter)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local XmasWindow = {}
local C = Ui.COLOR
local D = Xmas.DATA
local W = Xmas.WORDS
local L = D.look
local LOOK = require(lune.data["winter.generated"]).event.look
local BIND = "LuneXmasWindow"
XmasWindow.PETS = { "pet_xm_rudolph", "pet_xm_penguin" } -- 그림 띠에 서는 크리스마스 펫(그림이 있는 것만 — 없으면 트리만 · 2026-11-28: 셋이면 줄이 넓어 부제 글 밑으로 들어갔다)
XmasWindow.TREE = "amb_xmas_tree" -- 그림 띠의 트리(마을의 것과 같은 그림 — 있으면)
-- 선물 칸 안의 자리(칸 높이 L.cardH = 130): 날짜 6 · 이름 20 · 보상 그림 한 줄 38(24점 + 수) · 보상 글 66(네 줄까지 — 110에서 끝 · 12-25의 보상 넷) · 상태 116
XmasWindow.MAXPICS, XmasWindow.PICY, XmasWindow.GIFTY = 4, 38, 66

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 산타 레이드의 줄(2026-12-02 — sim/santa.luau): 선물 칸 아래 · 언제 어디(두 줄까지) · 어떻게 무엇을(두 줄까지) · 내 수(한 줄)
--  (한 줄씩이면 넘쳤다 — 시험 213: 한국어 434 / 388 · 영문 602 / 388)
--  (2026-12-08 S680: 72 → 68 — 아래에 루돌프 레이싱의 줄이 들어와 폰의 틀(높이 368)에 맞췄다 · 글 자리 4 · 28 · 52)
XmasWindow.RAIDH = 68
local RW = require(lune.sim.santa).WORDS
local RD = require(lune.sim.santa).DATA
-- 루돌프 레이싱의 줄(2026-12-08 S680 — sim/race.luau · 서버 raceGame.luau): 산타 레이드 아래 한 줄 · 이름(금빛) · 내 일 · 오른쪽 「참가」/「그만」
--  내 일 = 기다리는 동안 「기다리는 사람 3/8 · 출발까지 12초」(매 그림마다) · 아니면 「오늘 2/5판 · 내 최고 기록 1:45.20」 · 닫혀 있으면 「크리스마스에만 열린다」
XmasWindow.RACEH = Ui.M.button
XmasWindow.RACEBTN = 64
local RaceW = require(lune.sim.race).WORDS
local Race = require(lune.sim.race)

function XmasWindow.size()
	return L.w, L.headH + 8 + L.cardH + 8 + XmasWindow.RAIDH + 6 + XmasWindow.RACEH + 6 + Ui.M.button + 4 + Ui.M.small
end

-- 레이스 줄의 글(서버가 준 판 v · 줄에 선 동안의 q = { n, max, leftAt } · now = q의 시계) · 색
function XmasWindow.raceLine(v, q, now: number?): (string, Color3)
	if q then
		return Format.fill(RaceW.waiting, { n = q.n, max = q.max, s = math.max(0, math.ceil((q.leftAt or 0) - (now or 0))) }), hex(LOOK.gold)
	elseif not v then
		return RaceW.line, C.dim
	elseif v.racing then
		return RaceW.racing, C.text
	elseif v.queued then
		return RaceW.joined, hex(LOOK.gold)
	elseif not v.on then
		return RaceW.closed, C.dim
	end
	local line = Format.fill(RaceW.today, { n = v.today or 0, d = v.daily or Race.DATA.reward.daily })
	if (v.best or 0) > 0 then
		line ..= " · " .. Format.fill(RaceW.best, { time = Race.clock(v.best / 100) })
	end
	return line, C.text
end

-- 칸의 상태 글 · 색
function XmasWindow.state(g): (string, Color3)
	if g.got then
		return W.got, C.green
	elseif g.open then
		return W.take, hex(LOOK.gold)
	end
	return Format.fill(W.wait, { m = g.day[2], d = g.day[3] }), C.dim
end

function XmasWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local note, noteTone = nil, nil
	local holder: Frame? = nil
	local t0 = os.clock()
	local K = { h = L.headH, ground = L.ground }
	-- 그림 띠
	local headF = Ui.group(body, 0, 0, w, K.h, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, K.h, { ground = K.ground, sky = L.sky, dot = 1.5 })
	do -- 트리 · 크리스마스 펫(그림이 있는 것만 — 오른쪽 끝에서 달 앞까지)
		local stand = { XmasWindow.TREE }
		for _, id in XmasWindow.PETS do
			table.insert(stand, id)
		end
		local rw = scene.rowWidth(stand, 4)
		K.rowX = w - 30 - rw
		scene.row(stand, K.rowX, 4)
	end
	-- 글은 그림 줄의 왼쪽에만(부제 두 줄 · 그림과 6점 띄움) · D-n은 큰 제목의 오른쪽(땅 띠 위에 두면 흐려 보였다 — 2026-11-28)
	local textW = math.max(120, math.min(200, (K.rowX or w) - 12 - 6))
	local titleW = Ui.measure(W.title, "title")
	Ui.text(headF, W.title, 13, 9, 180, { font = "title", color = hex(LOOK.titleShade) })
	Ui.text(headF, W.title, 12, 8, 180, { font = "title", color = hex(LOOK.title) })
	Ui.text(headF, W.line, 12, 32, textW, { color = hex(LOOK.sub), lines = 2, line = 12 })
	local dLeft = Ui.text(headF, "", 12 + math.min(titleW, 180) + 8, 14, math.max(40, textW - math.min(titleW, 180) - 8), { color = hex(LOOK.purse) })
	-- 산타 레이드의 줄(선물 칸 아래)
	local ry = K.h + 8 + L.cardH + 8
	local raidEdge = Ui.box(body, 0, ry, w, XmasWindow.RAIDH, C.line)
	raidEdge.Name = "SantaRaid"
	Ui.box(raidEdge, 1, 1, w - 2, XmasWindow.RAIDH - 2, hex(LOOK.chip))
	local sleighName = (string.match(Winter.partText({ k = "mount", id = RD.sleigh }), "「(.-)」")) or RD.sleigh
	Ui.text(raidEdge, RW.info, 6, 4, w - 12, { color = hex(LOOK.gold), lines = 2, line = 11 })
	Ui.text(raidEdge, Format.fill(RW.infoSub, { n = RD.minHits, d = RD.daily, s = RD.sleighAt, name = sleighName }), 6, 28, w - 12, { color = C.dim, lines = 2, line = 11 })
	local raidMine = Ui.text(raidEdge, "", 6, 52, w - 12, { color = C.text })
	-- 루돌프 레이싱의 줄(산타 레이드 아래)
	local cy = ry + XmasWindow.RAIDH + 6
	local rbw = XmasWindow.RACEBTN
	local raceEdge = Ui.box(body, 0, cy, w - rbw - 6, XmasWindow.RACEH, C.line)
	raceEdge.Name = "RudolphRace"
	Ui.box(raceEdge, 1, 1, w - rbw - 8, XmasWindow.RACEH - 2, hex(LOOK.chip))
	local ty = math.floor((XmasWindow.RACEH - Ui.M.small) / 2)
	local nameW = math.min(130, Ui.measure(RaceW.name))
	Ui.text(raceEdge, RaceW.name, 6, ty, nameW, { color = hex(LOOK.gold) })
	local raceMine = Ui.text(raceEdge, "", 6 + nameW + 10, ty, w - rbw - 6 - (6 + nameW + 10) - 6, { color = C.text })
	local raceShown = ""
	local function raceState()
		local v, q, now = nil, nil, nil
		if ctx.race then
			v, q, now = ctx.race()
		end
		return v, q, now
	end
	local raceBtn = Ui.button(body, RaceW.join, w - rbw, cy, rbw, function()
		if ctx.raceDo then
			local v, q = raceState()
			local res = ctx.raceDo(if q or (v and v.queued) then "cancel" else "join")
			if res and res.msg then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			end
		end
		view.refresh()
	end)
	raceBtn.frame.Name = "RaceJoin"
	local function raceRefresh()
		local v, q, now = raceState()
		local text, tone = XmasWindow.raceLine(v, q, now)
		if text ~= raceShown then
			raceShown = text
			raceMine:set(text)
			raceMine:color(tone)
		end
		local queued = q ~= nil or (v ~= nil and v.queued == true)
		raceBtn:setText(if queued then RaceW.cancel else RaceW.join)
		raceBtn:setEnabled(v ~= nil and (queued or (v.on == true and not v.racing)))
	end
	-- 아래 줄: 「받기」 · 결과
	local by = cy + XmasWindow.RACEH + 6
	local take = Ui.button(body, W.take, w - 90, by, 90, function()
		if ctx.xmasDo then
			local res = ctx.xmasDo("claim")
			if res then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			end
		end
		view.refresh()
	end, { main = true })
	take.frame.Name = "Take"
	local noteText = Ui.text(body, "", 0, by + math.floor((Ui.M.button - Ui.M.small) / 2), w - 98, { color = C.dim })

	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
		if ctx.race and select(2, ctx.race()) then -- (줄에 선 동안만 — 출발까지의 초가 줄어든다)
			raceRefresh()
		end
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	function view.refresh()
		local v = ctx.xmas and ctx.xmas()
		if holder then
			holder:Destroy()
		end
		holder = Ui.group(body, 0, K.h + 8, w, L.cardH, "Gifts")
		local f = holder :: Frame
		raceRefresh()
		if not v then
			take:setEnabled(false)
			noteText:set(note or "")
			return
		end
		dLeft:set(if v.on then Format.fill(Winter.WORDS.dLeft, { n = math.ceil(v.left / 86400) }) else W.off) -- (「D-2」 — 「눈꽃 달밤」 창의 말)
		local n = #v.gifts
		local cw = math.floor((w - L.gap * (n - 1)) / math.max(1, n))
		for i, g in v.gifts do
			local x = (i - 1) * (cw + L.gap)
			local stateText, tone = XmasWindow.state(g)
			local hot = g.open and not g.got
			local edge = Ui.box(f, x, 0, cw, L.cardH, if hot then hex(LOOK.gold) else C.line)
			edge.Name = "Gift_" .. g.id
			Ui.box(edge, 1, 1, cw - 2, L.cardH - 2, hex(if hot then LOOK.chipHot else LOOK.chip))
			Ui.text(edge, Format.fill(W.day, { m = g.day[2], d = g.day[3] }), 0, 6, cw, { align = "center", color = if hot then hex(LOOK.gold) else C.dim })
			Ui.text(edge, g.name, 4, 20, cw - 8, { align = "center", font = "body", color = if g.got then C.dim else C.text })
			-- 보상의 그림(넷까지 — 한 줄 가운데 · 2026-11-28: 두 줄이면 둘째 줄이 보상 글과 겹쳤다) · 수
			local parts = {}
			for _, r in g.give do
				local icon = Winter.partIcon(r)
				if icon and Ui.hasPic(icon) and #parts < XmasWindow.MAXPICS then
					table.insert(parts, { icon = icon, n = if r.n and r.n > 1 then Format.short(r.n) else "" })
				end
			end
			local rowW = #parts * 28 - 4
			for k, p in parts do
				local px = math.floor((cw - rowW) / 2) + (k - 1) * 28
				local py = XmasWindow.PICY
				local pic = Ui.pic(edge, p.icon, px, py)
				if g.got then
					pic.ImageTransparency = 0.6
				end
				if p.n ~= "" then
					Ui.text(edge, p.n, px, py + 14, 26, { align = "right", outline = true })
				end
			end
			Ui.text(edge, Winter.giftText(g.give), 4, XmasWindow.GIFTY, cw - 8, { align = "center", color = C.dim, lines = 4, line = 11 })
			Ui.text(edge, stateText, 0, L.cardH - 14, cw, { align = "center", color = tone })
		end
		take:setEnabled(v.ready > 0)
		if v.raid then
			raidMine:set(Format.fill(RW.mine, { n = v.raid.n, d = v.raid.d, k = math.min(v.raid.k, v.raid.s), s = v.raid.s }))
		end
		noteText:set(note or (if v.on then W.line else W.off))
		noteText:color(noteTone or C.dim)
	end
	if ctx.xmasFetch then
		ctx.xmasFetch()
	end
	if ctx.raceFetch then
		ctx.raceFetch()
	end
	view.refresh()
	return view
end

return XmasWindow
