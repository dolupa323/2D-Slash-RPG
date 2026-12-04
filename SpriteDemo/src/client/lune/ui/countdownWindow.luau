-- 겨울 카운트다운 창 — 메뉴 「소식」 → 「겨울 카운트다운」 · 도장이 찍힌 날 처음 들어오면 한 번 뜬다(2026-11-24 — 공방 js/lune/design/winter.js).
--  사용자: "겨울이벤트 카운트다운 이벤트는 11월 25일부터~ 12월 2일까지고 겨울이벤트 시작은 12월 3일 부터 시작이야
--   카운트 다운 보상은 출석은 카운트다운때 하는거고 , 보상수령은 겨울이벤트 시작하고 수령할수있는거야"
--  모양(출석 창과 같은 부품): 머리글(「겨울 이벤트까지 D-8」 · 오른쪽 「출석 3/8」) · 칸 여덟(보상 그림 · 수 · 찍힌 칸은 밝게 · 받은 칸 「완료」 · 큰 칸에 ★) ·
--   가르는 줄 아래 이름표 한 줄(「모은 보상」 — 칸을 누르면 「n번째 출석」)과 그 보상의 글 세 줄까지 · 안내(「보상은 12월 3일부터 받습니다」)와 「받기」(겨울 이벤트가 시작해야 켜진다).
--  보상(같은 날 사용자: "좀더 상향 … 140제 17성 확정강화권 … 윤슬조각 몇개"): 칸마다 [물건, 수]들 — 첫 물건이 칸의 그림(sim/countdown.luau Countdown.parts).
--  받는 것은 서버가 한다(ctx.countdownDo → Countdown "claim"). 셈은 shared/lune/sim/countdown.luau. 화면 오른쪽의 옆 판(ui/windows.luau).
--  2026-11-28 다시 그림(사용자 "이벤트 ui 너무 구려 지금 이벤트같지가 않아" — 겉모습 = winter.js countdown.look):
--   위 = 그림 띠(「눈꽃 달밤」 창 · 이벤트 창의 배너와 같은 판 ui/winterScene.luau — 밤하늘 · 달 · 내리는 눈 · 눈 덮인 땅 위의 겨울 이벤트 펫 둘) · 큰 제목 · 「겨울 이벤트까지 D-n」 · 「출석 n/8」 /
--   칸 여덟 위에 「n일째」(찍힌 날 = 금빛 · 받은 날 = 초록) · 큰 칸(★)에 금빛 테 · 칸 아래에 출석 막대 / 그 아래는 전과 같다(이름표 · 보상의 글 · 안내 · 「받기」).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage.shared.lune
local Countdown = require(lune.sim.countdown)
local Items = require(lune.sim.items)
local Titles = require(lune.sim.titles)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local C = Ui.COLOR
local D = Countdown.DATA
local W = Countdown.WORDS
local S = D.layout
local L = D.look
local LOOK = require(lune.data["winter.generated"]).event.look -- (제목 · 금빛 — 「눈꽃 달밤」 창의 머리 띠와 같은 빛깔)
local BIND = "LuneCountdownWindow"

local CountdownWindow = {}

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 칸 여덟의 윗줄(창의 속에서) — 그림 띠 · 「n일째」 아래
function CountdownWindow.cellsY(): number
	return L.head.h + 6 + L.dayH
end

function CountdownWindow.size(): (number, number)
	return S.w, CountdownWindow.cellsY() + S.cell + L.barGap + L.barH + S.lineY + S.labelH + S.giftLines * S.giftLine + S.rowGap + Ui.M.button
end

-- 「12월 3일」
function CountdownWindow.dateText(ymd): string
	return Format.fill(W.date, { m = ymd[2], d = ymd[3] })
end

-- 머리글: 출석하는 날들 = 「겨울 이벤트까지 D-n」 · 그 뒤 = 「겨울 이벤트가 시작됐습니다」
function CountdownWindow.head(v): string
	return if v.phase == "count" then Format.fill(W.head, { n = v.d }) else W.headOpen
end

-- 물건의 이름 · 그림(상자 · 주머니는 레벨대를 뗀 이름 「달가루 상자」 — 크기는 받는 계정의 레벨대가 정한다)
function CountdownWindow.partName(p): string
	if p.box then
		return W[p.what] or p.what
	end
	local g = Items.goods(p.id)
	return if g then g.name else p.id
end
function CountdownWindow.partIcon(p): string
	local g = Items.goods(p.id)
	return if g and g.icon then g.icon else "potion_s"
end

-- 물건들 { [what] = 수 }(차례 order)를 글로: 「윤슬 조각 5개 · 경험치 쿠폰 2개」
local function listText(order: { any }): string
	local out = {}
	for _, p in order do
		table.insert(out, Format.fill(W.item, { name = CountdownWindow.partName(p), n = p.n }))
	end
	return table.concat(out, " · ")
end

-- 칭호의 글(「칭호 「첫눈을 기다린 자」」)
local function titleText(): string
	local def = Titles.def(D.title.id)
	return if def then Format.fill(W.titleGift, { name = def.name }) else ""
end

-- 칸 k의 보상을 글로(칭호가 걸린 칸이면 뒤에 칭호)
function CountdownWindow.giftText(k: number): string
	local text = listText(Countdown.parts(k, 1))
	if k == D.title.at then
		text ..= " · " .. titleText()
	end
	return text
end

-- 칸 from ~ to의 물건을 더한 것(같은 물건끼리 · 처음 나온 차례로)
function CountdownWindow.sum(from: number, to: number): { any }
	local order, by = {}, {}
	for k = from, to do
		for _, p in Countdown.parts(k, 1) do
			local have = by[p.what]
			if have then
				have.n += p.n
			else
				by[p.what] = p
				table.insert(order, p)
			end
		end
	end
	return order
end

-- 아래 한 줄: 이름표 · 보상의 글 · 밝게 칠할 것인가(받을 것이 있다). sel = 누른 칸
function CountdownWindow.label(v, sel: number?): (string, string, boolean)
	if sel then
		return Format.fill(W.day, { n = sel }), CountdownWindow.giftText(sel), false
	end
	local ready = v.n - v.got
	if ready <= 0 then
		if v.got > 0 then
			return W.all, "", false
		end
		return Format.fill(W.day, { n = 1 }), CountdownWindow.giftText(1), false -- (아직 도장이 없다: 첫 칸의 것)
	end
	local text = listText(CountdownWindow.sum(v.got + 1, v.n))
	if v.got < D.title.at and v.n >= D.title.at then
		text ..= " · " .. titleText()
	end
	return if v.phase == "claim" then Format.fill(W.ready, { n = ready }) else W.sum, text, v.phase == "claim"
end

-- 안내 한 줄(「받기」의 왼쪽)
function CountdownWindow.note(v): string
	if v.phase == "count" then
		return Format.fill(W.note, { date = CountdownWindow.dateText(D.open) })
	end
	if v.mk and W.noteMakeUp then
		return Format.fill(W.noteMakeUp, { date = CountdownWindow.dateText(D.claimTo) }) -- 보충 도장(2026-12-05): 도장이 여덟 개가 안 된 계정
	end
	return Format.fill(W.noteOpen, { date = CountdownWindow.dateText(D.claimTo) })
end

-- 칸의 그림 · 수(그 칸의 첫 물건)
function CountdownWindow.cell(k: number): (string, string)
	local p = Countdown.parts(k, 1)[1]
	if not p then
		return "potion_s", ""
	end
	return CountdownWindow.partIcon(p), Format.short(p.n)
end

function CountdownWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local sel: number? = nil
	local note, noteTone = nil, nil
	-- 그림 띠: 판 · 오른쪽에 펫 둘 · 큰 제목(그림자) · 「겨울 이벤트까지 D-n」 · 「출석 n/8」 판
	local K = L.head
	local headF = Ui.group(body, 0, 0, w, K.h, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, K.h, { ground = K.ground, dot = K.dot })
	local petsW = scene.rowWidth(L.pets, L.petGap)
	scene.row(L.pets, w - L.petsRight - petsW, L.petGap)
	local textW = w - L.petsRight - petsW - 16 -- (펫의 왼쪽까지)
	Ui.text(headF, W.title, 13, K.titleY + 1, textW, { font = "title", color = hex(LOOK.titleShade) })
	Ui.text(headF, W.title, 12, K.titleY, textW, { font = "title", color = hex(LOOK.title) })
	local head = Ui.text(headF, "", 12, K.subY, textW, { font = "body", color = hex(LOOK.purse) })
	local chip = Ui.box(headF, 10, K.chipY - 2, 76, 16, hex(LOOK.titleShade))
	chip.BackgroundTransparency = 0.35
	local count = Ui.text(headF, "", 15, K.chipY + 1, 68, { color = hex(LOOK.sub) })
	-- 칸 여덟(가운데로) · 칸 위의 「n일째」 · 큰 칸의 금빛 테
	local cy = CountdownWindow.cellsY()
	local rowW = D.days * S.cell + (D.days - 1) * S.gap
	local x0 = math.floor((w - rowW) / 2)
	local cells = {}
	for k = 1, D.days do
		local c = {}
		local cx = x0 + (k - 1) * (S.cell + S.gap)
		c.day = Ui.text(body, Format.fill(W.dayN, { n = k }), cx - 2, cy - L.dayH, S.cell + 4, { align = "center", color = C.dim })
		if table.find(D.big, k) then
			Ui.box(body, cx - 1, cy - 1, S.cell + 2, S.cell + 2, hex(LOOK.gold)).Name = "Big" .. k
		end
		c.slot = Ui.slot(body, cx, cy, S.cell)
		c.slot.frame.Name = "Stamp" .. k
		if table.find(D.big, k) then
			Ui.smallIcon(c.slot.frame, "star", S.cell - 13, 1)
		end
		c.pic = Ui.pic(c.slot.frame, nil, math.floor((S.cell - 24) / 2), 3)
		c.num = Ui.text(c.slot.frame, "", 2, S.cell - 12, S.cell - 4, { align = "right", outline = true })
		c.taken = Ui.text(c.slot.frame, W.taken, 0, math.floor((S.cell - Ui.M.small) / 2), S.cell, { align = "center", color = C.green })
		Ui.hit(c.slot.frame).Activated:Connect(function()
			sel = if sel == k then nil else k -- 칸을 누르면 그 칸의 보상이 아래에(한 번 더 누르면 모은 것으로)
			view.refresh()
		end)
		cells[k] = c
	end
	local barY = cy + S.cell + L.barGap
	local bar = Ui.bar(body, x0, barY, rowW, L.barH, C.accent, C.panel2) -- 출석 막대(찍힌 날 / 여덟)
	local y = barY + L.barH + S.lineY
	Ui.line(body, 0, y - 4, w)
	local label = Ui.text(body, "", 0, y + 2, w, { color = C.dim })
	local gift = Ui.text(body, "", 0, y + S.labelH + 2, w, { color = C.gold, lines = S.giftLines, line = S.giftLine }) -- (여덟 칸의 합은 한 줄에 안 든다 — 세 줄까지)
	local by = y + S.labelH + S.giftLines * S.giftLine + S.rowGap
	local noteText = Ui.text(body, "", 0, by + math.floor((Ui.M.button - Ui.M.small) / 2), w - S.btnW - 8, { color = C.dim })
	local take = Ui.button(body, W.take, w - S.btnW, by, S.btnW, function()
		local res = ctx.countdownDo("claim")
		if res and res.view then
			if res.why == "early" then
				note, noteTone = Format.fill(W.early, { date = CountdownWindow.dateText(D.open) }), C.red
			elseif res.why == "late" then
				note, noteTone = W.late, C.red
			elseif res.why then
				note, noteTone = Format.fill(W.full, { n = res.view.n - res.view.got }), C.red
			elseif (res.got or 0) > 0 then
				note, noteTone = W.got, C.green
			end
			sel = nil
		end
		view.refresh()
	end, { main = true })
	take.frame.Name = "Take"

	-- 장마다: 그림 띠의 눈 · 펫
	local t0 = os.clock()
	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	function view.refresh()
		local v = ctx.countdown()
		if not v then
			head:set("")
			count:set("")
			bar:set(0)
			take:setEnabled(false)
			return
		end
		head:set(CountdownWindow.head(v))
		count:set(Format.fill(W.count, { n = v.n, days = v.days }))
		bar:set(math.clamp(v.n / math.max(1, v.days), 0, 1))
		for k, c in cells do
			local taken, stamped = k <= v.got, k > v.got and k <= v.n
			c.day:color(if taken then C.green elseif stamped then hex(LOOK.gold) else C.dim)
			c.slot:setOn(stamped or sel == k)
			c.taken:show(taken)
			c.pic.Visible = not taken
			c.num:show(not taken)
			if not taken then
				local icon, num = CountdownWindow.cell(k)
				Ui.setPic(c.pic, icon)
				c.pic.ImageTransparency = if k <= v.n then 0 else 0.45 -- 아직 찍지 못한 칸은 흐리게
				c.num:set(num)
				c.num:color(if k <= v.n then C.text else C.dim)
			end
		end
		local text, what, hot = CountdownWindow.label(v, sel)
		label:set(text)
		label:color(if hot then C.accent else C.dim)
		gift:set(what)
		noteText:set(note or CountdownWindow.note(v))
		noteText:color(noteTone or C.dim)
		take:setEnabled(v.phase == "claim" and v.n - v.got > 0)
	end
	if ctx.countdownFetch then
		ctx.countdownFetch() -- 열 때 서버의 지금 판을 받아 온다(받으면 다시 그린다)
	end
	view.refresh()
	return view
end

return CountdownWindow
