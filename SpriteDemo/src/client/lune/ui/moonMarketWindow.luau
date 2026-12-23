-- 달돈 마켓 창 — 플레이어끼리 루나와 달돈을 바꾼다(2026-12-23 S847 사용자: "메이플 메소마켓같이 루나랑 달돈 호환되게만들자").
--  메뉴 「거래」 → 「달돈 마켓」 · 경매장 창의 「달돈 마켓」 단추로 연다(마을에서만). 넓은 창 — 혼자 쓴다.
--   위 = 「달돈 사기」 · 「달돈 팔기」 탭 / 가진 달돈 · 루나
--   왼쪽 = 팔려는 달돈(싼 값부터 다섯 줄) · 최근 거래와 7일 평균 · 사려는 달돈(비싼 값부터 다섯 줄) · 날마다의 평균 값(막대 열넷). 줄을 누르면 그 값이 오른쪽에 적힌다.
--   오른쪽 = 값(1,000만 달돈당 루나) · 수량 · 내는 것 · 받는 것 · 「주문」(한 번 더 묻는다) / 내 주문(「그만두고 받기」 · 「받기」) / 내 거래
--  넣고 받는 것은 모두 서버가 정한다(ctx.moonMarket → Net "MoonMarket" — server/lune/modules/moonMarket.luau). 셈 = shared/lune/sim/moonMarket.luau · 글과 숫자 = 공방 js/lune/design/moonMarket.js
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local M = require(lune.sim.moonMarket)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local D, W, WHY = M.DATA, M.WORDS, M.WHY

local MoonWindow = { wide = true }
local LEFT = 246 -- 왼쪽 단의 폭
local RX = 262 -- 오른쪽 단의 자리
local ROW = 14 -- 호가 한 줄
local POLL = 10 -- 열어 둔 동안 장부를 다시 보는 간격(초 — 서버가 D.cache초마다 한 번만 읽는다)

function MoonWindow.size(): (number, number)
	return D.win.w, D.win.h
end

local function money(units: number): string
	return Format.short(units * M.UNIT)
end
-- 적은 글에서 수만(자리 수 len까지) → 고친 글, 수(없으면 nil)
function MoonWindow.digits(text: string, len: number, most: number): (string, number?)
	local clean = string.sub((string.gsub(text, "%D", "")), 1, len)
	local n = tonumber(clean)
	if not n then
		return "", nil
	elseif n > most then
		return tostring(most), most
	end
	return clean, n
end

function MoonWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local dead, busy = false, false
	local side = "b" -- "b" 사기 · "s" 팔기
	local book, ord, log = nil :: any, nil :: any, {} :: any -- 호가 · 내 주문 · 내 거래(서버가 준 것)
	local luna = nil :: number?
	local gotAt = os.clock() -- 받은 때(남은 시간을 이것으로 센다)
	local note, tone = "", C.dim
	local ask = false -- 「주문할까요?」를 묻는 중
	local price, count = nil :: number?, 1 :: number?
	local touched = false -- 값을 직접 적었는가(처음에는 바로 거래되는 값을 넣어 둔다)
	local paint

	local function have(): number
		local me = ctx.me()
		return if me then me.money or 0 else 0
	end
	-- 지금 바로 이루어지는 값(없으면 nil)
	local function instant(): number?
		if not book then
			return nil
		end
		local first = (if side == "b" then book.asks else book.bids)[1]
		return if first then first.p else nil
	end
	local function most(): number -- 지금 낼 수 있는 가장 많은 수량
		if side == "s" then
			return math.clamp(math.floor(have() / M.UNIT), 0, D.maxUnits)
		elseif not price or price <= 0 then
			return D.maxUnits
		end
		return math.clamp(math.floor((luna or 0) / price), 0, D.maxUnits)
	end

	-- ---------- 위: 탭 · 지갑 ----------
	local tabs = {}
	local tx = 0
	local priceBox, countBox
	local function fillPrice(p: number?)
		price = p
		if priceBox then
			priceBox.Text = if p then tostring(p) else ""
		end
	end
	local function setSide(id: string)
		if side == id then
			return
		end
		side, ask, touched, note = id, false, false, ""
		fillPrice(instant() or M.reference(book))
		paint()
	end
	for _, t in { { "b", W.buy }, { "s", W.sell } } do
		local id = t[1]
		tabs[id] = Ui.tab(body, t[2], tx, 0, function()
			setSide(id)
		end)
		tx += tabs[id].width + 16
	end
	local lunaText = Ui.text(body, "", w - 76, 1, 76, { color = C.text })
	Ui.smallIcon(body, "bm_luna", w - 76 - 21, -3)
	local moneyText = Ui.text(body, "", w - 76 - 21 - 8 - 90, 1, 90, { color = C.gold })
	Ui.smallIcon(body, "coin", w - 76 - 21 - 8 - 90 - 21, -3)
	Ui.line(body, 0, 20, w)

	-- ---------- 왼쪽: 호가 ----------
	local function ladder(y: number, title: string, warm: boolean)
		Ui.text(body, title, 0, y, LEFT, { color = C.dim })
		local rows = {}
		for i = 1, D.show do
			local f = Ui.group(body, 0, y + 14 + (i - 1) * ROW, LEFT, ROW, "Level")
			local back = Ui.box(f, 0, 1, 1, ROW - 2, if warm then C.gold else C.accent, 0.82)
			local p = Ui.text(f, "", 6, 2, 96, { color = if warm then C.gold else C.accent })
			local q = Ui.text(f, "", 106, 2, LEFT - 112, { align = "right" })
			local row = { frame = f, p = 0 }
			local hit = Ui.hit(f)
			Ui.onTap(hit, function()
				if row.p > 0 then
					touched, ask = true, false
					fillPrice(row.p)
					paint()
				end
			end)
			function row.set(level: any, top: number)
				row.p = if level then level.p else 0
				back.Visible = level ~= nil
				if level then
					back.Size = UDim2.fromOffset(math.max(2, math.floor(LEFT * level.q / math.max(1, top))), ROW - 2)
					p:set(Format.fill(W.level, { p = Format.comma(level.p) }))
					q:set(money(level.q))
					q:color(if level.mine then C.accent else C.text)
				else
					p:set(if i == 1 then W.empty else "")
					q:set("")
				end
				p:color(if not level then C.off elseif warm then C.gold else C.accent)
			end
			rows[i] = row
		end
		return rows
	end
	local askRows = ladder(26, W.asks, true)
	local midY = 26 + 14 + D.show * ROW + 5
	Ui.line(body, 0, midY, LEFT)
	local lastText = Ui.text(body, "", 0, midY + 6, 118, { color = C.text })
	local avgText = Ui.text(body, "", 122, midY + 6, LEFT - 122, { align = "right", color = C.dim })
	Ui.line(body, 0, midY + 21, LEFT)
	local bidY = midY + 27
	local bidRows = ladder(bidY, W.bids, false)
	-- 날마다의 평균 값
	local chartY = bidY + 14 + D.show * ROW + 5
	Ui.line(body, 0, chartY, LEFT)
	Ui.text(body, W.chart, 0, chartY + 6, LEFT, { color = C.dim })
	local chartH = h - (chartY + 20)
	local chart = Ui.group(body, 0, chartY + 20, LEFT, chartH, "Chart")
	local function drawChart()
		chart:ClearAllChildren()
		local days = if book then book.days else {}
		local top = 0
		for _, d in days do
			top = math.max(top, d.p)
		end
		local step = math.floor(LEFT / D.chart)
		Ui.box(chart, 0, chartH - 1, step * D.chart - 2, 1, C.line)
		for _, d in days do
			local x = (D.chart - 1 + d.d) * step -- (d.d = 오늘 0 · 어제 -1 …)
			if x >= 0 and top > 0 then
				local bh = math.max(2, math.floor((chartH - 3) * d.p / top))
				Ui.box(chart, x, chartH - 1 - bh, step - 2, bh, if d.d == 0 then C.accent else C.dim)
			end
		end
	end

	-- ---------- 오른쪽: 값 · 수량 · 내는 것 · 받는 것 ----------
	local rw = w - RX
	local line = Ui.box(body, RX - 9, 26, 1, h - 26, C.line)
	line.Name = "Split"
	Ui.text(body, Format.fill(W.per, { unit = Format.short(M.UNIT) }), RX, 26, rw, { color = C.dim })
	local LX, FX = RX, RX + 52 -- 이름표 · 칸
	Ui.text(body, W.price, LX, 46, 48)
	priceBox = Ui.field(body, FX, 40, 70, 22, "0")
	priceBox.Name = "Price"
	local nowButton = Ui.button(body, "", FX + 76, 40, rw - 52 - 76, function()
		local p = instant()
		if p then
			touched, ask = true, false
			fillPrice(p)
			paint()
		end
	end, { h = 22 })
	nowButton.frame.Name = "Now"
	Ui.text(body, W.count, LX, 73, 48)
	countBox = Ui.field(body, FX, 67, 44, 22, "1")
	countBox.Name = "Count"
	countBox.Text = "1"
	local timesText = Ui.text(body, Format.fill(W.times, { unit = Format.short(M.UNIT) }), FX + 50, 73, 76, { color = C.dim })
	local maxButton = Ui.button(body, W.max, w - 60, 67, 60, function()
		count, ask = math.max(1, most()), false
		countBox.Text = tostring(count)
		paint()
	end, { h = 22 })
	maxButton.frame.Name = "Max"
	Ui.text(body, W.pay, LX, 98, 48, { color = C.dim })
	local payCoin, payLuna = Ui.smallIcon(body, "coin", FX - 2, 94), Ui.smallIcon(body, "bm_luna", FX - 2, 94)
	local payText = Ui.text(body, "", FX + 20, 98, rw - 52 - 20)
	Ui.text(body, W.get, LX, 116, 48, { color = C.dim })
	local getCoin, getLuna = Ui.smallIcon(body, "coin", FX - 2, 112), Ui.smallIcon(body, "bm_luna", FX - 2, 112)
	local getText = Ui.text(body, "", FX + 20, 116, 70)
	local feeText = Ui.text(body, "", FX + 94, 116, rw - 52 - 94, { align = "right", color = C.dim }) -- (값과 한 글로 붙이지 않는다 — 다른 언어로 옮길 때 글마다 따로 찾는다)
	-- 알림 · 묻는 글(두 줄) / 단추
	local noteText = Ui.text(body, "", RX, 134, rw, { lines = 2, line = 12, color = C.dim })
	local warnText = Ui.text(body, "", RX, 158, rw, { color = C.red })
	local BY = 172
	local orderButton, yesButton, noButton
	local request
	orderButton = Ui.button(body, W.order, RX, BY, rw, function()
		ask, note = true, ""
		paint()
	end, { main = true })
	orderButton.frame.Name = "Order"
	yesButton = Ui.button(body, W.yes, RX, BY, math.floor((rw - 6) / 2), function()
		ask = false
		if price and count then
			request("place", side, price, count)
		end
	end, { main = true })
	yesButton.frame.Name = "Yes"
	noButton = Ui.button(body, W.no, RX + rw - math.floor((rw - 6) / 2), BY, math.floor((rw - 6) / 2), function()
		ask = false
		paint()
	end)
	noButton.frame.Name = "No"
	priceBox:GetPropertyChangedSignal("Text"):Connect(function()
		local text, n = MoonWindow.digits(priceBox.Text, 5, D.priceMax)
		if text ~= priceBox.Text then
			priceBox.Text = text
			return
		end
		if n ~= price then
			price, ask, touched = n, false, true
			paint()
		end
	end)
	countBox:GetPropertyChangedSignal("Text"):Connect(function()
		local text, n = MoonWindow.digits(countBox.Text, 3, D.maxUnits)
		if text ~= countBox.Text then
			countBox.Text = text
			return
		end
		if n ~= count then
			count, ask = n, false
			paint()
		end
	end)

	-- ---------- 오른쪽 아래: 내 주문 · 내 거래 ----------
	local OY = BY + Ui.M.button + 7
	Ui.line(body, RX, OY, rw)
	Ui.text(body, W.mine, RX, OY + 7, 58, { color = C.dim })
	local ordText = Ui.text(body, "", RX + 62, OY + 7, rw - 62, { align = "right" })
	local TAKEW = 104
	local ordDone = Ui.text(body, "", RX, OY + 23, rw - TAKEW - 6, { color = C.dim })
	local ordLeft = Ui.text(body, "", RX, OY + 36, rw - TAKEW - 6, { color = C.dim })
	local takeButton = Ui.button(body, W.take, w - TAKEW, OY + 23, TAKEW, function()
		if ord then
			request("take", ord.id)
		end
	end, { h = 22 })
	takeButton.frame.Name = "Take"
	local GY = OY + 52
	Ui.line(body, RX, GY, rw)
	Ui.text(body, W.log, RX, GY + 6, rw, { color = C.dim })
	local logRows = {}
	for i = 1, D.mineShow do
		local y = GY + 20 + (i - 1) * 13
		logRows[i] = { Ui.text(body, "", RX, y, 118), Ui.text(body, "", RX + 122, y, rw - 122, { align = "right", color = C.dim }) }
	end

	-- ---------- 그리기 ----------
	local function leftText(): string
		local s = math.max(0, (ord.left or 0) - math.floor(os.clock() - gotAt))
		return Format.fill(W.left, { d = math.floor(s / 86400), h = math.floor(s % 86400 / 3600) })
	end
	function paint()
		if dead then
			return
		end
		for id, t in tabs do
			t:setOn(id == side)
		end
		moneyText:set(Format.comma(have()))
		lunaText:set(if luna then Format.comma(luna) else "")
		local function rows(list, src)
			local top = 1
			for _, l in src do
				top = math.max(top, l.q)
			end
			for i, r in list do
				r.set(src[i], top)
			end
		end
		rows(askRows, if book then book.asks else {})
		rows(bidRows, if book then book.bids else {})
		lastText:set(if book and book.last then Format.fill(W.last, { p = Format.comma(book.last) }) else W.noTrade)
		avgText:set(if book and book.avg then Format.fill(W.avg, { p = Format.comma(book.avg) }) else "")
		local quick = instant()
		nowButton:setText(if quick then Format.fill(W.now, { p = Format.comma(quick) }) else W.nowNone)
		nowButton:setEnabled(quick ~= nil)
		-- 내는 것 · 받는 것
		local buy = side == "b"
		payCoin.Visible, payLuna.Visible, getCoin.Visible, getLuna.Visible = not buy, buy, buy, not buy
		local why = nil
		local sum = (price or 0) * (count or 0)
		if price and count and count >= 1 and price >= D.priceMin then
			local fee = M.fee(sum)
			payText:set(if buy then Format.comma(sum) else money(count))
			getText:set(if buy then money(count) else Format.comma(sum - fee))
			feeText:set(if not buy and fee > 0 then Format.fill(W.fee, { n = Format.comma(fee) }) else "")
			if ord then
				why = WHY.have
			elseif buy and luna and luna < sum then
				why = WHY.luna
			elseif not buy and have() < count * M.UNIT then
				why = WHY.money
			end
		else
			payText:set("-")
			getText:set("-")
			feeText:set("")
			why = if price then WHY.count else WHY.price
		end
		payText:color(if why == WHY.luna or why == WHY.money then C.red else C.text)
		-- 묻는 글 · 알림
		if ask and why then
			ask = false
		end
		local gap = if price then M.gap(price, book) else nil
		local far = if gap and math.abs(gap) >= D.warn then Format.fill(if gap > 0 then W.high else W.low, { n = math.abs(gap) }) else ""
		if ask then
			local text = Format.fill(if buy then W.askBuy else W.askSell, { luna = Format.comma(if buy then sum else sum - M.fee(sum)), money = money(count or 0) })
			noteText:set(text)
			noteText:color(C.text)
			warnText:set(far)
		else
			noteText:set(if busy then W.wait elseif note ~= "" then note elseif why and (ord or touched) then why else Format.fill(W.rule, { fee = D.fee, d = D.days }))
			noteText:color(if busy or note == "" then C.dim else tone)
			warnText:set(if why then "" else far)
		end
		orderButton.frame.Visible = not ask
		yesButton.frame.Visible, noButton.frame.Visible = ask, ask
		orderButton:setText(if buy then W.orderBuy else W.orderSell)
		orderButton:setEnabled(not busy and why == nil and book ~= nil)
		maxButton:setEnabled(not busy and ord == nil)
		-- 내 주문
		if ord then
			ordText:set(Format.fill(if ord.s == "b" then W.mineBuy else W.mineSell, { money = money(ord.n), p = Format.comma(ord.p) }))
			ordText:color(C.text)
			local state = ord.state
			ordDone:set(if state == "unknown" then "" elseif state == "back" then W.notIn elseif state == "done" then W.done else Format.fill(W.filled, { a = money(ord.done or 0), n = money(ord.n) }))
			ordLeft:set(if state == "open" then leftText() elseif state == "ended" then W.ended else "")
			takeButton:setText(if state == "open" then W.stop else W.take)
			takeButton:setMain(state ~= "open" and state ~= "unknown")
			takeButton:setEnabled(not busy)
		else
			ordText:set(W.mineNone)
			ordText:color(C.off)
			ordDone:set("")
			ordLeft:set("")
		end
		takeButton.frame.Visible = ord ~= nil
		-- 내 거래(새것부터)
		for i, r in logRows do
			local e = log[#log + 1 - i]
			r[1]:set(if e then Format.fill(if e.s == "b" then W.logBuy else W.logSell, { money = money(e.q) }) elseif i == 1 then W.logNone else "")
			r[1]:color(if e then C.text else C.off)
			r[2]:set(if e then Format.fill(if e.s == "b" then W.logPaid else W.logGot, { luna = Format.comma(e.l) }) else "")
		end
	end

	-- 서버에 부탁한다(한 번에 하나). quiet = 틈틈이 다시 보기(알림 글을 건드리지 않는다)
	function request(action: string, a: any, b: any, c: any)
		if busy or dead then
			return
		end
		local quiet = action == "view"
		if not quiet then
			busy = true
			paint()
		end
		task.spawn(function()
			local res = ctx.moonMarket(action, a, b, c)
			if dead then
				return
			end
			if not quiet then
				busy = false
			elseif busy then
				return -- (다시 보는 사이에 주문을 넣었다 — 그 답이 더 새롭다)
			end
			if res then
				if res.view then
					book, gotAt = res.view, os.clock()
					ord = res.ord
				elseif res.ord ~= nil then
					ord = res.ord
				end
				log = res.log or log
				luna = res.luna or luna
				if not quiet then
					note, tone = if res.say then M.say(res.say) else res.why or "", if res.ok then C.green else C.red
				elseif res.why then
					note, tone = res.why, C.red
				end
				if not touched then
					fillPrice(instant() or M.reference(book))
				end
				drawChart()
			elseif not quiet then
				note, tone = WHY.off, C.red
			end
			paint()
		end)
	end

	function view.refresh()
		paint()
	end
	function view.destroy()
		dead = true
	end
	local function poll()
		if not dead then
			request("view")
			task.delay(POLL, poll)
		end
	end
	paint()
	drawChart()
	poll()
	return view
end

return MoonWindow
