-- 「교환」 창 — 같은 마을의 두 사람이 물건과 달돈을 맞바꾼다(2026-12-24 S853 사용자: "1대1 거래 교환도 만들어야하는데").
--  넓은 창 — 혼자 쓴다. 왼쪽 = 내가 주는 것(아홉 칸 · 달돈) · 가운데 = 상대가 주는 것 · 오른쪽 = 내 가방(장비 · 소비 · 기타). 아래 = 안내 한 줄 · 「확정」 · 「교환 취소」
--   가방의 물건을 누르면 올라가고(묶음은 수를 묻는다) · 올린 것을 누르면 내려온다. 상대의 칸을 누르면(마우스는 올리기만 해도) 상세가 뜬다.
--   둘 다 확정하면 바뀐다. 한쪽이 무엇이든 바꾸면 두 사람의 확정이 풀리고 잠깐(D.lock초) 다시 확정할 수 없다 — 서버가 정한다(server/lune/modules/tradeOps.luau).
--  창의 모습은 서버가 보낸다(Net "TradeView" → ctx.tradeView()) · 부탁은 ctx.trade(하는 일, …). 창을 닫으면 교환이 취소된다.
--  글과 치수 = 공방 js/lune/design/trade.js · 셈 = shared/lune/sim/trade.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Trade = require(lune.sim.trade)
local Items = require(lune.sim.items)
local Format = require(lune.ui.format)
local AuctionView = require(lune.ui.auctionView)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)
local CountBox = require(script.Parent.countBox)

local C = Ui.COLOR
local D, W = Trade.DATA, Trade.WORDS
local K = D.win
local ROWS = math.ceil(D.slots / K.cols)
local BAG = Items.data.BAG
local OWNER = "trade"

local TradeWindow = { wide = true }
TradeWindow.OWNER = OWNER
TradeWindow.NOTE = 4 -- 까닭 · 「바뀌었다」가 떠 있는 시간(초)

-- 자리(칸의 한 변 S에서): 셈만 — 시험이 본다
function TradeWindow.plan(S: number)
	local gw = K.cols * S
	local bw = K.bagCols * S + K.bar + 2
	local gridY = K.headH
	local moneyY = gridY + ROWS * S + 6
	local subY = moneyY + K.moneyH + 4
	local stateY = subY + 26
	local bottom = stateY + 12
	return { gw = gw, bw = bw, youX = gw + K.gap, bagX = (gw + K.gap) * 2, gridY = gridY, moneyY = moneyY, subY = subY, stateY = stateY, bottom = bottom, w = (gw + K.gap) * 2 + bw, h = bottom + K.footH }
end
function TradeWindow.size(): (number, number)
	local p = TradeWindow.plan(ItemCell.size())
	return p.w, p.h
end

-- 가방의 한 탭을 창에 보일 꼴로: 든 칸만, 올린 만큼을 뺀 수로 → { { slot, it(보일 것), left(더 올릴 수 있는 수), can, why } … }
--  offer = 내가 올린 것(서버가 준 것 — { items = { { row, id? } … } })
function TradeWindow.bagRows(bag, tab: string, offer)
	local out = {}
	if not bag or not bag[tab] then
		return out
	end
	local ids, used = {}, {}
	for _, e in if offer then offer.items else {} do
		if e.id then
			ids[e.id] = true
		elseif e.row.g then
			used[e.row.g] = (used[e.row.g] or 0) + e.row.n
		end
	end
	for slot = 1, bag.size or #bag[tab] do
		local it = bag[tab][slot]
		if it then
			local can, why = Trade.can(it)
			local left, seen = 1, it
			if it.item then
				left = it.n
				if can and (used[it.item] or 0) > 0 then -- (서버도 앞 칸의 묶음부터 덜어 낸다 — Bag.takeFree)
					local cut = math.min(left, used[it.item])
					used[it.item] -= cut
					left -= cut
				end
				seen = { item = it.item, n = left, lock = it.lock }
			elseif ids[it.id] then
				left = 0
			end
			table.insert(out, { slot = slot, it = seen, left = left, can = can and left > 0, why = why })
		end
	end
	return out
end

function TradeWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local alive = true
	local S = ItemCell.size()
	local P = TradeWindow.plan(S)
	local tab = 1
	local v = nil :: any -- 서버가 준 창의 모습
	local note, noteTone, noteAt = "", C.red, -math.huge
	local pin, peek = nil :: any, nil :: any -- 상세를 보는 칸 { from = "me" · "you" · "bag", i }
	local paint

	local function say(text: string?, tone: Color3?)
		if text and text ~= "" then
			note, noteTone, noteAt = text, tone or C.red, os.clock()
		end
	end
	local function call(action: string, a: any, b: any, c: any)
		ctx.trade(action, a, b, c, function(res)
			if alive then
				say(if res then (if res.ok then nil else res.why) else Trade.WHY.off)
				paint()
			end
		end)
	end
	local function lockLeft(): number
		return if v then math.max(0, (v.lock or 0) - (os.clock() - (v.at or 0))) else 0
	end
	local function running(): boolean
		return v ~= nil and v.run == true
	end

	-- ---------- 상세를 볼 칸(마우스를 올린다 · 상대의 것은 누르면 붙는다) ----------
	local function hover(cell, from: string, i: number)
		cell.hit.MouseEnter:Connect(function()
			if cell.item ~= nil and pin == nil and UIS:GetLastInputType() ~= Enum.UserInputType.Touch then
				peek = { from = from, i = i }
				paint()
			end
		end)
		cell.hit.MouseLeave:Connect(function()
			if peek and peek.from == from and peek.i == i then
				peek = nil
				paint()
			end
		end)
	end

	-- ---------- 두 사람의 것 ----------
	local function panel(x: number, from: string, onCell: (number, any) -> ())
		local q = { cells = {} } :: any
		for i = 1, D.slots do
			local cell = ItemCell.new(body, x + ((i - 1) % K.cols) * S, P.gridY + math.floor((i - 1) / K.cols) * S, function(it)
				onCell(i, it)
			end, S)
			cell.frame.Name = (if from == "me" then "Mine_" else "Theirs_") .. i
			hover(cell, from, i)
			q.cells[i] = cell
		end
		Ui.smallIcon(body, "coin", x - 3, P.moneyY + 2)
		q.sub = Ui.text(body, "", x, P.subY, P.gw, { color = C.dim, lines = 2 })
		q.state = Ui.text(body, "", x, P.stateY, P.gw, { color = C.dim })
		return q
	end
	Ui.text(body, W.mine, 0, 2, P.gw, { color = C.accent })
	local mine = panel(0, "me", function(i, it)
		if it and not running() then
			peek = nil
			call("pull", i)
		end
	end)
	local lvText = Ui.text(body, "", P.youX, 2, P.gw, { color = C.gold })
	local nameText = Ui.text(body, "", P.youX, 2, P.gw, { raw = true })
	local yours = panel(P.youX, "you", function(i, it)
		pin = if it and not (pin and pin.i == i) then { from = "you", i = i } else nil
		peek = nil
		paint()
	end)
	local yourMoney = Ui.text(body, "", P.youX + 18, P.moneyY + 6, P.gw - 18, { color = C.gold })
	Ui.box(body, P.youX - math.floor(K.gap / 2), 0, 1, P.bottom, C.line).Name = "Split"
	Ui.box(body, P.bagX - math.floor(K.gap / 2), 0, 1, P.bottom, C.line).Name = "Split"

	-- 내 달돈: 적고 칸을 떠나면(Enter · 다른 데를 누르면) 올린다
	local moneyBox = Ui.field(body, 18, P.moneyY, P.gw - 18, K.moneyH, "0")
	moneyBox.Name = "TradeMoney"
	local function have(): number
		local me = ctx.me()
		return if me then me.money or 0 else 0
	end
	moneyBox:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = AuctionView.digits(moneyBox.Text)
		local n = tonumber(clean)
		if n and n > have() then
			clean = if have() > 0 then ("%d"):format(have()) else ""
		end
		if clean ~= moneyBox.Text then
			moneyBox.Text = clean
		end
	end)
	local function boxText(): string
		return if v and v.me.m > 0 then ("%d"):format(v.me.m) else ""
	end
	moneyBox.FocusLost:Connect(function()
		if not alive or not v then
			return
		end
		local n = tonumber(moneyBox.Text) or 0
		if running() then
			moneyBox.Text = boxText()
		elseif n ~= v.me.m then
			call("money", n)
		end
	end)

	-- ---------- 내 가방 ----------
	local tabs = {}
	local tx = P.bagX
	local grid = Ui.group(body, P.bagX, P.gridY, P.bw, P.bottom - P.gridY, "Bag")
	local scroll: ScrollingFrame? = nil
	local bagCells, bagKey, rows = {}, "", {} :: { any }
	for i, name in BAG.tabs do
		tabs[i] = Ui.tab(body, name, tx, 0, function()
			if tab ~= i then
				tab, bagKey, peek = i, "", nil
				CountBox.hide(OWNER)
				paint()
			end
		end)
		tx += tabs[i].width + 14
	end
	local emptyText = Ui.text(body, W.bagEmpty, P.bagX, P.gridY + S, P.bw, { align = "center", color = C.dim })
	local function onBag(i: number)
		local r = rows[i]
		if not r or running() then
			return
		elseif not r.can then
			say(r.why or (if r.it.item then Trade.WHY.count else nil))
			paint()
			return
		end
		peek = nil
		local key = BAG.keys[tab]
		if r.it.item and r.left > 1 then
			local g = Items.goods(r.it.item)
			CountBox.open({ owner = OWNER, kind = "trade", icon = ItemCell.icon(r.it), name = if g then g.name else "", hi = r.left, n = r.left, onYes = function(n: number)
				call("put", key, r.slot, n)
			end })
		else
			call("put", key, r.slot, 1)
		end
	end
	local function fillBag()
		rows = TradeWindow.bagRows(ctx.bag(), BAG.keys[tab], if v then v.me else nil)
		local parts = {}
		for i, r in rows do
			parts[i] = ("%d:%s:%s:%s:%s"):format(r.slot, tostring(r.it.item or r.it.id), tostring(r.it.n or r.it.star), tostring(r.can), tostring(r.it.lock == true))
		end
		local key = tab .. "|" .. table.concat(parts, "|")
		emptyText:show(#rows == 0)
		if key == bagKey then
			return
		end
		bagKey = key
		local at = if scroll then scroll.CanvasPosition else Vector2.zero
		grid:ClearAllChildren()
		bagCells = {}
		local viewH = P.bottom - P.gridY
		local sc = Ui.scroll(grid, 0, 0, P.bw, viewH, math.ceil(#rows / K.bagCols) * S, K.bar)
		scroll = sc
		for i, r in rows do
			local cell = ItemCell.new(sc, ((i - 1) % K.bagCols) * S, math.floor((i - 1) / K.bagCols) * S, function()
				onBag(i)
			end, S)
			cell.frame.Name = "Bag_" .. r.slot
			cell:set(r.it, { locked = not r.can })
			hover(cell, "bag", i)
			bagCells[i] = cell
		end
		sc.CanvasPosition = at
	end

	-- ---------- 아래: 안내 · 단추 ----------
	local fy = P.bottom + K.footH - K.btnH
	Ui.line(body, 0, P.bottom + 4, w)
	local textW = w - K.btnW * 2 - 6 - 10
	local noteText = Ui.text(body, "", 0, fy - 1, textW, { lines = 2, color = C.dim })
	local okButton = Ui.button(body, W.ok, w - K.btnW * 2 - 6, fy, K.btnW, function()
		if v and not running() then
			CountBox.hide(OWNER)
			if v.me.ok then
				call("unok")
			else
				call("ok", v.rev)
			end
		end
	end, { main = true, h = K.btnH })
	okButton.frame.Name = "TradeOk"
	local stopButton = Ui.button(body, W.cancel, w - K.btnW, fy, K.btnW, function()
		if not running() then
			call("close")
		end
	end, { h = K.btnH })
	stopButton.frame.Name = "TradeStop"
	view.parts = { mine = mine, yours = yours, note = noteText, ok = okButton, money = moneyBox, yourMoney = yourMoney, name = nameText, lv = lvText, tabs = tabs, plan = P } -- (시험이 본다)
	view.bag = function()
		return bagCells, rows
	end

	-- 고른 칸의 물건
	local function itemAt(q: any): any
		if not q or not v then
			return nil
		elseif q.from == "bag" then
			local r = rows[q.i]
			return if r then r.it else nil
		end
		local e = (if q.from == "me" then v.me else v.you).items[q.i]
		return if e then AuctionView.item(e.row) else nil
	end
	local function detail()
		if pin and not itemAt(pin) then
			pin = nil
		end
		local q = pin or peek
		local it, me, bag = itemAt(q), ctx.me(), ctx.bag()
		if not it or not me or CountBox.owner() == OWNER then
			ItemDetail.hide(OWNER)
			return
		end
		ItemDetail.show(OWNER, {
			peek = pin == nil,
			key = ("%s|%s|%d|%d|%s"):format(OWNER, q.from, q.i, if v then v.rev else 0, tostring(pin ~= nil)),
			item = it,
			info = AuctionView.info(it, me, if bag and not it.item then bag.equip[it.slot] else nil),
			buttons = {},
			onClose = function()
				pin, peek = nil, nil
				ItemDetail.hide(OWNER)
				paint()
			end,
		})
	end

	paint = function()
		if not alive then
			return
		end
		for i, t in tabs do
			t:setOn(i == tab)
		end
		if v then
			for i = 1, D.slots do
				local a, b = v.me.items[i], v.you.items[i]
				mine.cells[i]:set(if a then AuctionView.item(a.row) else nil, { selected = v.me.ok })
				yours.cells[i]:set(if b then AuctionView.item(b.row) else nil, { selected = v.you.ok or (pin ~= nil and pin.i == i) })
			end
			lvText:set(Format.fill(W.lv, { lv = v.with.level }))
			local lw = lvText:size()
			nameText:limit(math.max(20, P.gw - lw - 5))
			nameText:move(P.youX + lw + 5, 2)
			nameText:set(v.with.name)
			yourMoney:set(Format.comma(v.you.m))
			yourMoney:color(if v.you.m > 0 then C.gold else C.off)
			local feeNote = Format.fill(W.feeNote, { fee = D.fee })
			mine.sub:set(if v.me.m > 0 then Format.fill(W.getMine, { n = Format.comma(Trade.net(v.me.m)) }) else feeNote)
			yours.sub:set(if v.you.m > 0 then Format.fill(W.getTheirs, { n = Format.comma(Trade.net(v.you.m)) }) else "")
			for _, q in { { mine, v.me }, { yours, v.you } } do
				q[1].state:set(if q[2].ok then W.ready else W.picking)
				q[1].state:color(if q[2].ok then C.accent else C.dim)
			end
			if not moneyBox:IsFocused() and moneyBox.Text ~= boxText() then
				moneyBox.Text = boxText()
			end
			moneyBox.TextEditable = not running()
		end
		fillBag()
		-- 안내 한 줄
		local left = lockLeft()
		local text, tone = W.hint, C.dim
		if running() then
			text, tone = W.running, C.accent
		elseif os.clock() - noteAt < TradeWindow.NOTE then
			text, tone = note, noteTone
		elseif v and v.me.ok then
			text, tone = W.waitOther, C.accent
		elseif left > 0 then
			text = Format.fill(W.wait, { n = math.ceil(left) })
		elseif v and v.you.ok then
			text, tone = W.otherReady, C.gold
		end
		noteText:set(text)
		noteText:color(tone)
		local any = v ~= nil and (#v.me.items + #v.you.items > 0 or v.me.m > 0 or v.you.m > 0)
		okButton:setText(if v and v.me.ok then W.unok else W.ok)
		okButton:setMain(not (v and v.me.ok))
		okButton:setEnabled(v ~= nil and not running() and (v.me.ok or (any and left <= 0)))
		stopButton:setEnabled(not running())
		detail()
	end

	function view.refresh()
		if not alive then
			return
		end
		local now = ctx.tradeView()
		if now and now ~= v then
			-- 상대가 올린 것이 바뀌었다(내가 이미 무언가 보고 있었다): 크게 알린다
			if v and not (Trade.same(now.you.items, v.you.items) and now.you.m == v.you.m) then
				say(W.changed, C.gold)
				pin = nil
			end
			v = now
		end
		if ctx.tradeNote then
			say(ctx.tradeNote()) -- (바꾸지 못한 까닭 — 상대가 확정을 눌러 일어난 것)
		end
		paint()
	end
	function view.destroy()
		alive = false
		ItemDetail.hide(OWNER)
		CountBox.hide(OWNER)
		if ctx.tradeView() then
			ctx.trade("close") -- 창을 닫았다 = 교환 취소(서버가 끝낸 것이면 이미 비어 있다)
		end
	end
	-- 남은 초 · 잠깐 뜨는 까닭은 시간이 흐르면 바뀐다
	task.spawn(function()
		while alive do
			task.wait(0.25)
			if alive and (lockLeft() > 0 or os.clock() - (v and v.at or 0) < D.lock + 1 or os.clock() - noteAt < TradeWindow.NOTE + 1) then
				paint()
			end
		end
	end)
	view.refresh()
	return view
end

return TradeWindow
