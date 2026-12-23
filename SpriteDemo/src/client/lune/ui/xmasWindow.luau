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

-- 산타 레이드의 줄(2026-12-02 — sim/santa.luau): 선물 칸 아래 · 어떻게 들어가나(두 줄까지) · 무엇을 받나(두 줄까지) · 내 수(한 줄) · 그 아래 오른쪽에 「혼자 입장」 · 「파티 입장」
--  (한 줄씩이면 넘쳤다 — 시험 213: 한국어 434 / 388 · 영문 602 / 388)
--  2026-12-21 S829b(사용자 「레이드로 입장해서 잡는 보스로」): 입장 단추 둘 — 마을에서 누르면 산타의 눈밭으로(서버 santaRaid.luau · ctx.xmasDo("raid" · "raidParty"))
XmasWindow.RAIDSUB = 28 -- 「무엇을 받나」의 줄
XmasWindow.RAIDMINE = 52 -- 내 수의 줄
XmasWindow.RAIDY = 65 -- 입장 단추의 줄(내 수 아래 — 한 줄에 같이 두면 영문 「Enter as Party」가 단추를 넘쳤다 · 줄 사이를 넓게 두면 창이 스마트폰의 화면 틀을 넘었다: 시험 213)
XmasWindow.RAIDBTN = 112 -- 입장 단추 하나의 폭
XmasWindow.RAIDH = XmasWindow.RAIDY + Ui.M.button + 6
local RW = require(lune.sim.santa).WORDS
local RD = require(lune.sim.santa).DATA

function XmasWindow.size()
	return L.w, L.headH + 8 + L.cardH + 8 + XmasWindow.RAIDH + 8 + Ui.M.button + 4 + Ui.M.small
end

-- 칸의 상태 글 · 색(words = 그 창의 글 — 없으면 크리스마스)
function XmasWindow.state(g, words: any?): (string, Color3)
	local T = words or W
	if g.got then
		return T.got, C.green
	elseif g.open then
		return T.take, hex(LOOK.gold)
	end
	return Format.fill(T.wait, { m = g.day[2], d = g.day[3] }), C.dim
end

-- 날마다의 선물 칸들을 그린다(크리스마스 · 설 연휴 ui/seolWindow.luau가 같이 쓴다 — 2026-12-23 S846). opt = { h = 칸 높이, gap = 사이, words, pics = 한 칸의 그림 수 }
function XmasWindow.drawGifts(f: Frame, gifts, w: number, opt)
	local T, cardH, gap = opt.words, opt.h, opt.gap
	local n = #gifts
	local cw = math.floor((w - gap * (n - 1)) / math.max(1, n))
	for i, g in gifts do
		local x = (i - 1) * (cw + gap)
		local stateText, tone = XmasWindow.state(g, T)
		local hot = g.open and not g.got
		local edge = Ui.box(f, x, 0, cw, cardH, if hot then hex(LOOK.gold) else C.line)
		edge.Name = "Gift_" .. g.id
		Ui.box(edge, 1, 1, cw - 2, cardH - 2, hex(if hot then LOOK.chipHot else LOOK.chip))
		Ui.text(edge, Format.fill(T.day, { m = g.day[2], d = g.day[3] }), 0, 6, cw, { align = "center", color = if hot then hex(LOOK.gold) else C.dim })
		Ui.text(edge, g.name, 4, 20, cw - 8, { align = "center", font = "body", color = if g.got then C.dim else C.text })
		-- 보상의 그림(넷까지 — 한 줄 가운데 · 2026-11-28: 두 줄이면 둘째 줄이 보상 글과 겹쳤다) · 수
		local parts = {}
		for _, r in g.give do
			local icon = Winter.partIcon(r)
			if icon and Ui.hasPic(icon) and #parts < (opt.pics or XmasWindow.MAXPICS) then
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
		Ui.text(edge, stateText, 0, cardH - 14, cw, { align = "center", color = tone })
	end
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
	Ui.text(raidEdge, Format.fill(RW.info, { p = RD.party }), 6, 4, w - 12, { color = hex(LOOK.gold), lines = 2, line = 11 })
	Ui.text(raidEdge, Format.fill(RW.infoSub, { d = RD.daily, s = RD.sleighAt, name = sleighName }), 6, XmasWindow.RAIDSUB, w - 12, { color = C.dim, lines = 2, line = 11 })
	local RY, BW = XmasWindow.RAIDY, XmasWindow.RAIDBTN
	local raidMine = Ui.text(raidEdge, "", 6, XmasWindow.RAIDMINE, w - 12, { color = C.text })
	local raidGo = {} -- 입장 단추 둘(크리스마스 동안만 켠다 — 아래 refresh)
	for i, e in { { "raid", RW.enter }, { "raidParty", RW.enterParty } } do
		local b = Ui.button(raidEdge, e[2], w - 6 - (BW + 4) * (3 - i) + 4, RY, BW, function()
			if ctx.xmasDo then
				local res = ctx.xmasDo(e[1])
				if res and not res.ok then
					note, noteTone = res.msg, C.red -- (들어갔으면 방에 들어서며 이 창이 닫힌다 — client/lune/boot.luau)
				end
			end
			if view.refresh then
				view.refresh()
			end
		end)
		b.frame.Name = if i == 1 then "RaidSolo" else "RaidParty"
		table.insert(raidGo, b)
	end
	-- 아래 줄: 「받기」 · 결과
	local by = ry + XmasWindow.RAIDH + 8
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
		for _, b in raidGo do
			b:setEnabled(v ~= nil and v.on == true)
		end
		if not v then
			take:setEnabled(false)
			noteText:set(note or "")
			return
		end
		dLeft:set(if v.on then Format.fill(Winter.WORDS.dLeft, { n = math.ceil(v.left / 86400) }) else W.off) -- (「D-2」 — 「눈꽃 달밤」 창의 말)
		XmasWindow.drawGifts(f, v.gifts, w, { h = L.cardH, gap = L.gap, words = W })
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
	view.refresh()
	return view
end

return XmasWindow
