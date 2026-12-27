-- 경매장 창 — 메뉴의 「경매장」(Y)으로 마을에서 연다. 은달 항구의 경매사 「금송」에게 말을 걸어도 열린다(넓은 창 — 혼자 쓴다).
--  사용자 2026-10-06: "경매장으로 전부 거래가능하게 할겁니다" · 2026-10-13: "메이플 식 경매장을 말하는거긴합니다."
--  **2026-12-26 S862 다시 짬 — 사용자: "경매장 전체보기도 있어야해 / 지금 세부조정해야만 매물보이잖아 / 메이플 경매장처럼 되어야해 / 경매장 ui도 메이플 경매장처럼 되어야하고"**
--   짜임 = 메이플 옥션(공식 안내 maplestory.nexon.com 게임정보 394 — 2026년 7월의 새 화면): 탭 다섯(구매 · 시세 · 찜 목록 · 판매 중 · 완료) · 오른쪽 위에 가진 달돈과 「판매 등록」
--   구매 = 왼쪽 검색 필터(찾는 글 · 분류 단추 — 처음은 「전체」 · 직업/부위 · 가격 · 레벨 · 성능 · 별 · 초기화/검색) + 오른쪽 매물 줄(그림 · 이름 · 개수와 개당 값 | 합계 · 남은 시간 | ♥ · 시세 · 구매)
--          정렬(낮은 가격 · 높은 가격 · 최근 등록 · 마감 임박) · 쪽 넘기기. 창을 열면 모든 분류의 매물이 바로 보인다. 분류를 누르면 바로 다시 찾고, 적는 칸은 「검색」 · Enter로.
--          「구매」 = 구매하기 창(지금 개당 최저가 · 7일 평균 거래가 · 수량 · 합계 — 한 번 더 묻는다) · 줄을 누르면 그 물건의 상세가 옆에 뜬다. 산 것은 「완료」에 「낙찰」로.
--   시세 = 같은 필터로 최근에 거래된 것들(새것부터) · 「매물」 = 그 이름의 매물 찾기
--   찜 목록 = ♥를 누른 것들(지금 판매 중 · 판매 완료 · 판매 종료)
--   판매 중 = 올려 둔 것들(「취소」) · 「판매 등록」 → 등록 화면: 왼쪽 가방의 올릴 수 있는 물건 · 오른쪽 양식(최저가 · 평균가 · 수량 · 가격 · 기간 · 수수료 · 보증금 · 받는 금액)
--   완료 = 낙찰 → 「수령」 · 판매 완료 → 「대금 수령」 · 미판매 → 「반환」 「재등록」 · 아래에 「모두 받기」.
--  사고 올리고 받는 것은 모두 서버가 정한다(ctx.market → Market — server/lune/modules/auction.luau). 적는 글과 셈은 shared/lune/ui/auctionView.luau(자동 검사가 같은 것을 본다),
--  낱말과 숫자는 공방 js/lune/design/economy.js의 AUCTION, 치수는 UILAYOUT.auction2(필터 · 매물 줄) · auction(등록 화면 · 판매 · 완료 줄).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Market = require(lune.sim.market)
local Items = require(lune.sim.items) -- (로벅스로 산 아이템인가 — paid · 2026-10-30)
local Bag = require(lune.sim.bag) -- (잠긴 물건의 말 — Bag.LOCKED · 2026-12-11 S722)
local Format = require(lune.ui.format)
local Layout = require(lune.ui.layout)
local View = require(lune.ui.auctionView)
local Lang = require(lune.lang)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)

local C = Ui.COLOR
local L2 = Layout.AUCTION2
local M = Market.DATA
local W = Market.WORDS
local MOON = require(lune.sim.moonMarket).WORDS -- 달돈 마켓의 글(그 창으로 가는 단추 — 2026-12-23 S847)
-- 등록 화면 · 판매 · 완료의 줄은 있던 치수 그대로(창의 높이와 위 줄만 새 것으로)
local S = table.clone(Layout.AUCTION)
S.w, S.h, S.top = L2.w, L2.h, L2.top

local AuctionWindow = { wide = true }
AuctionWindow.CANCEL_SURE, AuctionWindow.CANCEL_WAIT = "정말 취소?", 3 -- 판매 취소(보증금을 돌려받지 못한다): 누르면 이 글로 바뀌고 이 시간(초) 안에 다시 눌러야 취소한다(2026-11-19 검토)
AuctionWindow.HEART = "♥"

function AuctionWindow.size(): (number, number)
	return L2.w, L2.h
end

-- [그림 칸] 하나(목록의 줄 · 양식의 위): 칸과 그 안의 그림
local function iconCell(parent: Instance, x: number, y: number)
	local cell = Ui.slot(parent, x, y, S.icon)
	cell.frame.Name = "Icon"
	local icon = Ui.smallIcon(cell.frame, "coin", 3, 3)
	icon.Visible = false
	return cell, icon
end

-- (2026-11-19 검토) 목록을 다시 지을 때 보던 자리를 지킨다 — 그 전에는 줄을 누를 때마다 · 서버의 대답이 올 때마다 목록이 맨 위로 돌아가, 아래쪽 물건을 보다가 다시 내려야 했다
local keepY = setmetatable({}, { __mode = "k" }) -- [목록의 틀] = 마지막 스크롤 높이
local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if typeof(child) == "Instance" and child:IsA("ScrollingFrame") then
			keepY[frame] = (child :: ScrollingFrame).CanvasPosition.Y
		end
		child:Destroy()
	end
end
local keepSig = setmetatable({}, { __mode = "k" }) -- [목록의 틀] = 그 목록의 모습(찾는 글 · 차례 · 갈래) — 달라지면 맨 위에서 시작한다
local function keepScroll(holder: Instance, sc: ScrollingFrame, sig: string?)
	local same = keepSig[holder] == sig
	keepSig[holder] = sig
	local y = keepY[holder]
	if not same then
		keepY[holder] = 0
		return
	end
	if typeof(y) == "number" and y > 0 and typeof(sc) == "Instance" then
		sc.CanvasPosition = Vector2.new(0, y)
		task.defer(function() -- (틀의 크기가 셈해진 뒤에 한 번 더 — 만들자마자 넣은 값이 0으로 눌릴 수 있다)
			pcall(function()
				sc.CanvasPosition = Vector2.new(0, y)
			end)
		end)
	end
end

-- 적는 칸을 보이거나 감춘다(칸의 틀째로)
local function showField(box, on: boolean)
	local holder = box.Parent
	if holder then
		holder.Visible = on
	else
		box.Visible = on
	end
end

function AuctionWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local dead = false
	local tab = "buy"
	local q = Market.newQuery() -- 지금 찾는 것(구매 · 시세가 같이 쓴다)
	local found = { rows = {}, total = 0, page = 1, pages = 1, kind = "buy" } -- 서버가 준 그 쪽의 줄들
	local wishOn: { [string]: boolean } = {} -- 찜한 줄의 번호
	local wishList = {} -- 찜 목록(서버가 준 것)
	local mine = {} -- 내 것(판매 · 완료 탭이 나눠 쓴다)
	local used, max = 0, M.slots
	local serverNow, gotAt = os.time(), os.clock() -- 서버의 시계(남은 시간은 이것으로 센다)
	local busy = false
	local note, noteTone = "", "dim"
	local paidLock = false -- 이 계정은 로벅스로 산 아이템을 거래할 수 없다(로블록스 정책 — 서버가 대답마다 알린다 · 2026-10-30)
	local ask, askQty = nil, 1 :: number? -- 구매하기 창의 줄 · 그 수(수량 칸이 비었으면 nil)
	local askQuote = nil -- 그 물건의 시세 요약 { low, avg, n }
	local detail = nil -- 상세를 보는 줄(구매 · 찜 목록에서 누른 것)
	local sellView = "list" -- 판매 탭: "list" 판매 중인 것들 · "form" 등록 화면
	local pick = nil :: { tab: string, slot: number }? -- 등록 화면에서 고른 가방의 칸
	local pickQuote, pickKey = nil, "" -- 고른 물건의 시세 요약 · 어느 물건의 것인가
	local count, priceText, hours = 1, "", M.hours[1]
	local sellKey = "" -- 가방의 올릴 수 있는 것들이 달라졌는지 견주는 글

	local pageH = h - S.top - S.footH
	local function now(): number
		return serverNow + math.floor(os.clock() - gotAt)
	end

	local paint -- 아래에서 정한다: 단추의 쓸 수 있음 · 지갑 · 알림 줄
	local fillList, fillWish, fillSelling, fillBag, fillDone, paintForm, paintFilter, paintAsk

	-- 서버에 부탁한다(한 번에 하나). after(res) = 답이 온 뒤에 할 일 · quiet = 알림 줄을 건드리지 않는다(찜 · 시세 요약)
	local waiting = nil -- 기다리는 사이에 또 부탁했다(마지막 것만): 다시 찾기 { force } · 찜 · 시세 요약 { call = 함수 }
	local call
	local function search(force: boolean?)
		if busy then
			waiting = { force = force == true }
			return
		end
		local kind = if tab == "log" then "log" else "buy"
		local text = string.gsub(q.name, "^[ \t]*(.-)[ \t]*$", "%1") -- (%s 대신 — 한글의 가운데 바이트를 지우지 않게)
		local send = { cat = q.cat, sub = q.sub, name = text, lo = q.lo, hi = q.hi, lvLo = q.lvLo, lvHi = q.lvHi, tier = q.tier, star = q.star, sort = q.sort, page = q.page }
		if text ~= "" and Lang.code ~= "ko" and not Lang.hasHangul(text) then
			send.names = View.koNames(text, Lang.t) -- (한국어가 아닌 화면: 제 말로 적은 이름 → 한국어 이름들)
			if #send.names == 0 then
				send.names = { text }
			end
		end
		call("search", kind, send, force == true, nil, function(res)
			if res and res.ok and res.rows and res.kind == (if tab == "log" then "log" else "buy") then
				found = { rows = res.rows, total = res.total, page = res.page, pages = res.pages, kind = res.kind }
				q.page = res.page
				fillList()
			end
		end)
	end
	call = function(action: string, a: any, b: any, c: any, d: any, after: ((any) -> ())?, quiet: boolean?)
		if busy then
			if quiet then
				waiting = { call = function()
					call(action, a, b, c, d, after, quiet)
				end }
			end
			return
		end
		busy = true
		if not quiet then
			note, noteTone = W.wait, "dim"
		end
		paint()
		task.spawn(function()
			local res = ctx.market(action, a, b, c, d)
			busy = false
			if dead then
				return
			end
			if res then
				if typeof(res.now) == "number" then
					serverNow, gotAt = res.now, os.clock()
				end
				if typeof(res.used) == "number" then
					used, max = res.used, res.max or max
					-- 로벅스로 산 아이템을 거래할 수 없는 계정인가(로블록스 정책 — 서버가 대답마다 알린다 · 2026-10-30): 바뀌면 판매 목록을 다시 그린다
					local was = paidLock
					paidLock = res.paidLock == true
					if was ~= paidLock and fillBag then
						fillBag(true)
					end
				end
				if res.wished then
					table.clear(wishOn)
					for _, id in res.wished do
						wishOn[id] = true
					end
				end
				if res.mine then
					mine = res.mine
					fillSelling()
					fillDone()
				end
				if not quiet or not res.ok then
					note, noteTone = res.msg or res.why or "", if res.ok then "accent" else "red"
				end
			else
				note, noteTone = W.why.off, "red"
			end
			if after then
				after(res)
			end
			paint()
			if busy then
				return -- (after가 다른 부탁을 했다 — 그 답이 이어서 본다)
			end
			-- 답을 기다리는 사이에 다시 찾으라고 했거나 탭을 바꿨다(그때의 부탁은 busy라 버려졌다): 이어서 받아 온다
			local w2 = waiting
			waiting = nil
			if w2 and w2.call then
				w2.call()
			elseif (tab == "sell" or tab == "done") and action ~= "mine" and action ~= "quote" and not (res and res.mine) then
				call("mine", false)
			elseif tab == "wish" and action ~= "wishes" and action ~= "quote" then
				view.wishes()
			elseif (tab == "buy" or tab == "log") and (w2 or (action ~= "search" and action ~= "quote" and action ~= "wish")) then
				search(w2 ~= nil and w2.force)
			end
		end)
	end
	function view.wishes()
		call("wishes", nil, nil, nil, nil, function(res)
			if res and res.wish then
				wishList = res.wish
				fillWish()
			end
		end)
	end

	-- ---------- 위: 탭 · 판매한 수 · 지갑 · 「판매 등록」 ----------
	local tabs = {}
	local doneDot: Frame? = nil -- 「완료」 탭의 노란 점(2026-10-31)
	local pages = {}
	local function showPages()
		for key, page in pages do
			page.Visible = key == tab or (key == "buy" and tab == "log")
		end
	end
	local function setTab(id: string)
		if tab == id then
			return
		end
		tab, ask, detail = id, nil, nil
		if id == "done" and ctx.auctionSeen then
			ctx.auctionSeen()
		end
		showPages()
		if not busy then
			note = ""
		end
		if id == "buy" or id == "log" then
			q.page = 1
			found = { rows = {}, total = 0, page = 1, pages = 1, kind = id }
			fillList()
			search(false)
		elseif id == "wish" then
			fillWish()
			view.wishes()
		else
			call("mine", false)
		end
		paint()
	end
	local tx = 0
	for i, id in View.TABS do
		tabs[i] = Ui.tab(body, W.tabs5[i], tx, 0, function()
			if id == "sell" then
				sellView = "list"
			end
			setTab(id)
			paint()
		end)
		if id == "done" then -- 노란 점(2026-10-31): 팔린 것이 생겼다 — 이 탭을 열면 꺼진다(메뉴 단추 「경매」의 점과 같은 까닭 · 같은 그림)
			doneDot = Ui.box(tabs[i].frame, tabs[i].width + 1, -2, 6, 6, C.ink)
			Ui.box(doneDot, 1, 1, 4, 4, C.gold)
			doneDot.ZIndex = 9
			doneDot.Visible = false
		end
		tx += tabs[i].width + 14
	end
	local sellTop = Ui.button(body, W.sell, w - L2.sellW, -4, L2.sellW, function()
		sellView = "form"
		if tab ~= "sell" then
			setTab("sell")
		end
		fillBag(true)
		paint()
	end, { h = 21, main = true })
	sellTop.frame.Name = "SellOpen"
	local purseX = w - L2.sellW - 8 - L2.purseW
	Ui.smallIcon(body, "coin", purseX, -3)
	local money = Ui.text(body, "", purseX + 21, 1, L2.purseW - 21, { color = C.gold })
	local slots = Ui.text(body, "", purseX - 6 - L2.slotsW, 1, L2.slotsW, { align = "right", color = C.dim })
	Ui.line(body, 0, 20, w)

	-- ---------- 고르는 목록(펼침): 단추 바로 아래에 모두 보이고 고른 것은 민트 · 목록 밖을 누르면 닫힌다 ----------
	local dropped: Frame? = nil
	local function closeDrop()
		if dropped then
			dropped:Destroy()
			dropped = nil
		end
	end
	local function openDrop(list: { any }, current: any, x: number, y: number, width: number, name: string, onPick: (any) -> ())
		if dropped then
			closeDrop()
			return
		end
		local rowH = 21
		local holder = Ui.group(body, 0, 0, w, h, "Drop")
		holder.ZIndex = 40
		local away = Ui.hit(holder)
		away.ZIndex = 1
		away.Activated:Connect(closeDrop)
		local tall = #list * rowH + 6
		local panel = Ui.panel(holder, x, math.min(y, h - tall), width, tall)
		panel.ZIndex = 2
		for i, c in list do
			local b = Ui.button(panel, c.name, 3, 3 + (i - 1) * rowH, width - 6, function()
				closeDrop()
				onPick(c.id)
			end, { h = 19, main = c.id == current })
			b.frame.Name = name .. "_" .. tostring(c.id)
		end
		dropped = holder
	end
	-- 펼침 단추(글 + 작은 세모)
	local function dropButton(parent: Instance, x: number, y: number, width: number, name: string, onTap: () -> ())
		local b = Ui.button(parent, "", x, y, width, onTap, { h = L2.btnH })
		b.frame.Name = name
		for k = 0, 2 do
			local tri = Ui.box(b.frame, width - 12 + k, math.floor(L2.btnH / 2) - 1 + k, 5 - k * 2, 1, C.dim)
			tri.ZIndex = 8
		end
		return b
	end

	-- ---------- 구매 · 시세 ----------
	local pBuy = Ui.group(body, 0, L2.top, w, h - L2.top, "BuyPage")
	pages.buy = pBuy
	-- (가) 왼쪽: 검색 필터
	local fpH = h - L2.top
	local side = Ui.panel(pBuy, 0, 0, L2.leftW, fpH)
	side.Name = "Filter"
	local pad = L2.pad
	local iw = L2.leftW - pad * 2
	local fy = pad
	local nameBox = Ui.field(side, pad, fy, iw, L2.field, W.search)
	nameBox.Name = "AuctionName"
	fy += L2.field + 6
	local cats = { { id = "all", name = W.pickAll } }
	for _, c in View.cats() do
		table.insert(cats, c)
	end
	-- 「전체」 = 맨 위 한 줄 · 그 아래 분류 chipCols개씩
	local chipW = math.floor((iw - (L2.chipCols - 1) * L2.chipGap) / L2.chipCols)
	local chips = {}
	for i, c in cats do
		local k = i - 2
		local x = if i == 1 then pad else pad + (k % L2.chipCols) * (chipW + L2.chipGap)
		local y = if i == 1 then fy else fy + (1 + math.floor(k / L2.chipCols)) * (L2.chipH + L2.chipGap)
		chips[i] = Ui.button(side, c.name, x, y, if i == 1 then iw else chipW, function()
			if q.cat ~= c.id then
				q.cat, q.sub, q.page = c.id, "all", 1
				paintFilter()
				search(false)
			end
		end, { h = L2.chipH, main = c.id == q.cat })
		chips[i].frame.Name = "Cat_" .. c.id
	end
	fy += (1 + math.ceil((#cats - 1) / L2.chipCols)) * (L2.chipH + L2.chipGap) + 4
	local vx, vw = pad + L2.labelW, iw - L2.labelW
	local subLabel = Ui.text(side, "", pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local subY = fy
	local subButton
	subButton = dropButton(side, vx, fy, vw, "SubPick", function()
		openDrop(View.subs(q.cat), q.sub, vx, L2.top + subY + L2.btnH + 1, vw, "Sub", function(id)
			if q.sub ~= id then
				q.sub, q.page = id, 1
				paintFilter()
				search(false)
			end
		end)
	end)
	fy += L2.line
	local function numField(y: number, x: number, width: number, name: string, digits: number)
		local box = Ui.field(side, x, y, width, L2.field, "")
		box.Name = name
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = string.sub((string.gsub((string.gsub(box.Text, "%D", "")), "^0+", "")), 1, digits)
			if clean ~= box.Text then
				box.Text = clean
			end
		end)
		return box
	end
	Ui.text(side, W.minPrice, pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local loBox = numField(fy, vx, vw, "PriceLo", View.PRICE_DIGITS)
	fy += L2.line
	Ui.text(side, W.maxPrice, pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local hiBox = numField(fy, vx, vw, "PriceHi", View.PRICE_DIGITS)
	fy += L2.line
	local halfW = math.floor((vw - 12) / 2)
	Ui.text(side, W.level, pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local lvLoBox = numField(fy, vx, halfW, "LvLo", 3)
	Ui.text(side, "~", vx + halfW, fy + 6, 12, { align = "center", color = C.dim })
	local lvHiBox = numField(fy, vx + halfW + 12, vw - halfW - 12, "LvHi", 3)
	fy += L2.line
	Ui.text(side, W.tier, pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local tierY = fy
	local tierButton
	tierButton = dropButton(side, vx, fy, vw, "TierPick", function()
		openDrop(View.tiers(), q.tier or 0, vx, L2.top + tierY + L2.btnH + 1, vw, "Tier", function(id)
			local v = if id == 0 then nil else id
			if q.tier ~= v then
				q.tier, q.page = v, 1
				paintFilter()
				search(false)
			end
		end)
	end)
	fy += L2.line
	Ui.text(side, W.star, pad, fy + 6, L2.labelW - 4, { color = C.dim })
	local starBox = numField(fy, vx, halfW, "StarLo", 2)
	Ui.text(side, "★ ~", vx + halfW + 4, fy + 6, 34, { color = C.dim })
	local boxes = { nameBox, loBox, hiBox, lvLoBox, lvHiBox, starBox }
	-- 적은 것을 찾는 것에 옮긴다(거꾸로 적었으면 바꿔 준다)
	local function readBoxes()
		local lo, hi, lvLo, lvHi = tonumber(loBox.Text), tonumber(hiBox.Text), tonumber(lvLoBox.Text), tonumber(lvHiBox.Text)
		if lo and hi and lo > hi then
			lo, hi = hi, lo
			loBox.Text, hiBox.Text = tostring(lo), tostring(hi)
		end
		if lvLo and lvHi and lvLo > lvHi then
			lvLo, lvHi = lvHi, lvLo
			lvLoBox.Text, lvHiBox.Text = tostring(lvLo), tostring(lvHi)
		end
		q.name, q.lo, q.hi, q.lvLo, q.lvHi, q.star = nameBox.Text, lo, hi, lvLo, lvHi, tonumber(starBox.Text)
	end
	local function go()
		readBoxes()
		q.page = 1
		search(false)
	end
	for _, box in boxes do
		box.FocusLost:Connect(function(enter: boolean)
			if enter then
				go()
			end
		end)
	end
	local by = fpH - pad - L2.btnH
	local resetW = math.floor(iw * 0.42)
	Ui.button(side, W.reset, pad, by, resetW, function()
		local sort = q.sort
		q = Market.newQuery()
		q.sort = sort
		for _, box in boxes do
			box.Text = ""
		end
		paintFilter()
		search(false)
	end, { h = L2.btnH }).frame.Name = "FilterReset"
	Ui.button(side, W.go, pad + resetW + 6, by, iw - resetW - 6, go, { h = L2.btnH, main = true }).frame.Name = "FilterGo"
	paintFilter = function()
		for i, c in cats do
			chips[i]:setMain(c.id == q.cat)
		end
		local subs = View.subs(q.cat)
		subLabel:set(if #subs > 0 then View.subLabel(q.cat) else W.subJob)
		subLabel:color(if #subs > 0 then C.dim else C.off)
		subButton:setText(if #subs > 0 then View.nameIn(subs, q.sub) else W.pickAll)
		subButton:setEnabled(#subs > 0)
		tierButton:setText(View.nameIn(View.tiers(), q.tier or 0))
	end

	-- (나) 오른쪽: 몇 건 · 정렬 · 새로 고침 · 줄들 · 쪽
	local lx, lw = L2.listX, w - L2.listX
	local foundText = Ui.text(pBuy, "", lx, 5, lw - L2.sortW - L2.refreshW - 12, { color = C.text })
	local sortButton
	sortButton = dropButton(pBuy, w - L2.sortW, 0, L2.sortW, "SortPick", function()
		openDrop(View.sorts(), q.sort, w - L2.sortW, L2.top + L2.btnH + 1, L2.sortW, "Sort", function(id)
			if q.sort ~= id then
				q.sort, q.page = id, 1
				sortButton:setText(View.nameIn(View.sorts(), id))
				search(false)
			end
		end)
	end)
	sortButton:setText(View.nameIn(View.sorts(), q.sort))
	local refresh = Ui.button(pBuy, W.refresh, w - L2.sortW - 4 - L2.refreshW, 0, L2.refreshW, function()
		readBoxes()
		search(true)
	end, { h = L2.btnH })
	refresh.frame.Name = "Refresh"
	local listH = fpH - L2.headH - L2.footH
	local listHolder = Ui.group(pBuy, lx, L2.headH, lw, listH, "List")
	local midX = w - L2.pageW - 40 -- 쪽 넘기기는 오른쪽 아래(왼쪽은 알림 줄)
	local pageText = Ui.text(pBuy, "", midX - 40, fpH - L2.footH + 9, 80, { align = "center", color = C.text })
	local function turn(d: number)
		local to = math.clamp(found.page + d, 1, found.pages)
		if to ~= found.page then
			q.page = to
			search(false)
		end
	end
	local prev = Ui.button(pBuy, "<", midX - 40 - L2.pageW, fpH - L2.footH + 4, L2.pageW, function()
		turn(-1)
	end, { h = 20 })
	prev.frame.Name = "PagePrev"
	local nextB = Ui.button(pBuy, ">", midX + 40, fpH - L2.footH + 4, L2.pageW, function()
		turn(1)
	end, { h = 20 })
	nextB.frame.Name = "PageNext"

	-- 합계 · 그 아래 글(남은 시간 · 언제)
	local function moneyAt(parent: Instance, x: number, y: number, total: number, sub: string, tone: any)
		Ui.smallIcon(parent, "coin", x, y)
		Ui.text(parent, Format.comma(total), x + 20, y + 4, L2.priceW - 20, { color = C.gold })
		Ui.text(parent, sub, x + 20, y + 18, L2.timeW - 20, { color = tone })
	end
	-- 물건(그림 · 이름 · 아래 글) — 줄의 왼쪽
	local function thing(row: Frame, it: any, price: number, nw: number, on: boolean)
		local me, bag = ctx.me(), ctx.bag()
		local cell, icon = iconCell(row, 0, 6)
		cell:setOn(on)
		Ui.setWorldIcon(icon, ItemCell.icon(it))
		local nx = S.icon + 8
		Ui.text(row, View.bare(it), nx, 6, nw, { color = C[View.tone(it)] or C.text })
		if it.item then
			Ui.text(row, View.each(it, price), nx, 21, nw, { color = C.dim })
		elseif me then
			local sub, tone = View.sub(it, me, if bag then bag.equip[it.slot] else nil)
			Ui.text(row, sub, nx, 21, nw, { color = C[tone] or C.dim })
		end
	end
	local rowButtons = {}
	local function heart(parent: Instance, x: number, y: number, r: any)
		local b
		b = Ui.button(parent, AuctionWindow.HEART, x, y, L2.heartW, function()
			local on = not wishOn[r.id]
			call("wish", r.b, r.id, on, nil, function(res)
				if res and res.ok then
					b:setMain(wishOn[r.id] == true)
					if tab == "wish" then
						view.wishes()
					end
				end
			end, true)
		end, { h = L2.btnH, main = wishOn[r.id] == true })
		b.frame.Name = "Wish"
	end
	local function buyButton(parent: Instance, x: number, y: number, r: any)
		if r.mine then
			Ui.text(parent, W.selling, x, y + 6, L2.buyW, { align = "center", color = C.dim }) -- 내가 올린 것: 단추 자리에 「판매 중」
			return
		end
		local b = Ui.button(parent, W.buy, x, y, L2.buyW, function()
			ask, askQty, askQuote = r, 1, nil
			paintAsk(true)
			paint()
			call("quote", r.b, r.id, nil, nil, function(res)
				if ask and ask.id == r.id then
					askQuote = if res and res.quote then res.quote else {}
				end
			end, true)
		end, { h = L2.btnH })
		b.frame.Name = "Buy"
		table.insert(rowButtons, { row = r, button = b })
	end
	local function findName(it: any, id: string) -- 그 이름으로 다른 탭에서 찾는다(「시세」 · 「매물」)
		local sort = q.sort
		q = Market.newQuery()
		q.sort = sort
		for _, box in boxes do
			box.Text = ""
		end
		nameBox.Text = Lang.t(View.bare(it))
		q.name = nameBox.Text
		paintFilter()
		if tab == id then
			search(false)
		else
			setTab(id)
		end
	end
	fillList = function()
		clear(listHolder)
		if tab ~= "wish" then
			table.clear(rowButtons)
		end
		foundText:set(Format.fill(W.found, { n = Format.comma(found.total) }))
		pageText:set(("%d / %d"):format(found.page, found.pages))
		local rows = found.rows
		if #rows == 0 then
			if not busy then
				Ui.text(listHolder, if tab == "log" then W.logEmpty else W.empty, 0, 14, lw, { align = "center", color = C.dim })
			end
			return
		end
		local sc = Ui.scroll(listHolder, 0, 0, lw, listH, #rows * L2.row, L2.bar)
		keepScroll(listHolder, sc, table.concat({ tab, q.cat, tostring(q.sub), q.name, q.sort, tostring(found.page) }, "|"))
		local cw = lw - L2.bar - 2
		local isLog = found.kind == "log"
		local bx = cw - (if isLog then L2.seeW else L2.buyW)
		local sx = bx - 3 - L2.seeW -- 「시세」
		local hx = sx - 3 - L2.heartW
		local mx = (if isLog then bx else hx) - 6 - L2.priceW
		local nw = mx - 6 - (S.icon + 8)
		local t = now()
		for i, r in rows do
			local y = (i - 1) * L2.row
			local it = View.item(r.it)
			if it then
				local row = Ui.group(sc, 0, y, mx + L2.priceW, L2.row, "Row")
				thing(row, it, r.p, nw, detail ~= nil and detail.id == r.id)
				moneyAt(row, mx, 2, r.p * Market.units(r.it), if isLog then View.ago(r.t, t) else View.left(r.e, t), C.dim)
				if i > 1 then
					Ui.line(sc, 0, y, cw)
				end
				local yb = y + math.floor((L2.row - L2.btnH) / 2)
				if isLog then
					Ui.button(sc, W.find, bx, yb, L2.seeW, function()
						findName(it, "buy")
					end, { h = L2.btnH }).frame.Name = "FindSale"
				else
					Ui.hit(row).Activated:Connect(function()
						detail = if detail and detail.id == r.id then nil else r
						fillList()
						paint()
					end)
					heart(sc, hx, yb, r)
					Ui.button(sc, W.see, sx, yb, L2.seeW, function()
						findName(it, "log")
					end, { h = L2.btnH }).frame.Name = "SeeLog"
					buyButton(sc, bx, yb, r)
				end
			end
		end
	end

	-- ---------- 찜 목록 ----------
	local pWish = Ui.group(body, 0, S.top, w, pageH, "WishPage")
	pages.wish = pWish
	local wishHolder = Ui.group(pWish, 0, 0, w, pageH - 4, "List")
	fillWish = function()
		clear(wishHolder)
		if tab ~= "wish" then
			return
		end
		table.clear(rowButtons)
		if #wishList == 0 then
			Ui.text(wishHolder, W.wishEmpty, 0, 14, w, { align = "center", color = C.dim })
			Ui.text(wishHolder, Format.fill(W.wishNote, { n = M.wishMax, d = M.wishDays }), 0, 34, w, { align = "center", color = C.dim })
			return
		end
		local sc = Ui.scroll(wishHolder, 0, 0, w, pageH - 4, #wishList * L2.row, L2.bar)
		keepScroll(wishHolder, sc)
		local cw = w - L2.bar - 2
		local bx = cw - L2.buyW
		local sx = bx - 3 - L2.seeW
		local hx = sx - 3 - L2.heartW
		local mx = hx - 6 - L2.priceW
		local nw = mx - 6 - (S.icon + 8)
		local t = now()
		for i, r in wishList do
			local y = (i - 1) * L2.row
			local it = View.item(r.it)
			if it then
				local live = r.state == "selling"
				local row = Ui.group(sc, 0, y, mx + L2.priceW, L2.row, "Row")
				thing(row, it, r.p, nw, detail ~= nil and detail.id == r.id)
				moneyAt(row, mx, 2, r.p * Market.units(r.it), if live then View.left(r.e, t) elseif r.state == "sold" then W.sold else W.closed, if live then C.dim else C.red)
				if i > 1 then
					Ui.line(sc, 0, y, cw)
				end
				Ui.hit(row).Activated:Connect(function()
					detail = if detail and detail.id == r.id then nil else r
					fillWish()
					paint()
				end)
				wishOn[r.id] = true
				local yb = y + math.floor((L2.row - L2.btnH) / 2)
				heart(sc, hx, yb, r)
				Ui.button(sc, W.see, sx, yb, L2.seeW, function()
					findName(it, "log")
				end, { h = L2.btnH }).frame.Name = "SeeLog"
				if live then
					buyButton(sc, bx, yb, r)
				end
			end
		end
	end

	-- ---------- 구매하기 창(한 번 더 묻는다) ----------
	local askLayer = Ui.group(body, 0, 0, w, h, "AskLayer")
	askLayer.ZIndex = 60
	askLayer.Visible = false
	local veil = Ui.box(askLayer, -Ui.WIN.pad, -Ui.WIN.head, w + Ui.WIN.pad * 2, h + Ui.WIN.head + Ui.WIN.foot, Color3.new(0, 0, 0), 0.45)
	veil.Name = "Veil"
	Ui.hit(veil) -- (창 밖은 눌리지 않는다)
	local aw, ah = L2.buyBoxW, 226
	local box = Ui.panel(askLayer, math.floor((w - aw) / 2), math.floor((h - ah) / 2) - 8, aw, ah)
	box.Name = "BuyBox"
	box.ZIndex = 3
	local ap, aiw = 14, aw - 28
	Ui.text(box, W.buyTitle, ap, 12, aiw, { font = "body", color = C.gold })
	local _, askIcon = iconCell(box, ap, 34)
	local askName = Ui.text(box, "", ap + S.icon + 8, 33, aiw - S.icon - 8, { font = "body" })
	local askSub = Ui.text(box, "", ap + S.icon + 8, 50, aiw - S.icon - 8, { color = C.dim })
	Ui.line(box, ap, 67, aiw)
	Ui.text(box, W.low, ap, 76, 150, { color = C.dim })
	local lowText = Ui.text(box, "", ap + 150, 76, aiw - 150, { align = "right" })
	Ui.text(box, Format.fill(W.avg, { d = M.avgDays }), ap, 92, 150, { color = C.dim })
	local avgText = Ui.text(box, "", ap + 150, 92, aiw - 150, { align = "right" })
	local qtyY = 110
	local qtyLabel = Ui.text(box, W.count, ap, qtyY + 6, 60, { color = C.dim })
	local maxW2, stepW, numW = 44, 24, 60
	local qtyX = ap + aiw - maxW2 - 4 - stepW - 4 - numW - 4 - stepW
	local qtyBox
	local function setQty(n: number)
		if ask then
			askQty = math.clamp(n, 1, View.askMax(ask, (ctx.me() or { money = 0 }).money))
			qtyBox.Text = tostring(askQty)
			paintAsk(false)
		end
	end
	local minus = Ui.button(box, "-", qtyX, qtyY, stepW, function()
		setQty((askQty or 1) - 1)
	end, { h = L2.btnH })
	qtyBox = Ui.field(box, qtyX + stepW + 4, qtyY, numW, L2.btnH, "1")
	qtyBox.Name = "BuyCount"
	qtyBox.TextXAlignment = Enum.TextXAlignment.Center
	local plus = Ui.button(box, "+", qtyX + stepW + 4 + numW + 4, qtyY, stepW, function()
		setQty((askQty or 0) + 1)
	end, { h = L2.btnH })
	local maxB = Ui.button(box, Layout.COUNT.words.max, ap + aiw - maxW2, qtyY, maxW2, function()
		setQty(1e9)
	end, { h = L2.btnH })
	maxB.frame.Name = "BuyMax"
	Ui.text(box, W.sum, ap, qtyY + 33, 60, { color = C.dim })
	local sumText = Ui.text(box, "", ap + 60, qtyY + 33, aiw - 60, { align = "right", color = C.gold })
	Ui.text(box, W.buySure, ap, qtyY + 54, aiw, { align = "center", color = C.accent })
	local bw2 = math.floor((aiw - 6) / 2)
	local askYes = Ui.button(box, W.buy, ap, ah - 14 - 26, bw2, function()
		local r, n = ask, askQty
		if r and n then
			ask = nil
			call("buy", r.b, r.id, n, r.p)
		end
	end, { main = true })
	askYes.frame.Name = "BuyYes"
	Ui.button(box, W.cancel, ap + bw2 + 6, ah - 14 - 26, aiw - bw2 - 6, function()
		ask = nil
		paint()
	end).frame.Name = "BuyNo"
	qtyBox:GetPropertyChangedSignal("Text"):Connect(function()
		if not ask then
			return
		end
		local text, n = View.count(qtyBox.Text, ask.l or 1)
		if text ~= qtyBox.Text then
			qtyBox.Text = text
			return
		end
		askQty = n
		paintAsk(false)
	end)
	paintAsk = function(fresh: boolean)
		local r = ask
		askLayer.Visible = r ~= nil
		if not r then
			return
		end
		local me = ctx.me()
		local it = View.item(r.it)
		if not it then
			return
		end
		local stack = it.item ~= nil and it.n > 1
		if fresh then
			Ui.setWorldIcon(askIcon, ItemCell.icon(it))
			askName:set(View.bare(it))
			askName:color(C[View.tone(it)] or C.text)
			local bag = ctx.bag()
			askSub:set(if it.item then View.each(it, r.p) elseif me then (View.sub(it, me, if bag then bag.equip[it.slot] else nil)) else "")
			qtyBox.Text = "1"
			qtyLabel:show(stack)
			showField(qtyBox, stack)
			minus.frame.Visible, plus.frame.Visible, maxB.frame.Visible = stack, stack, stack
		end
		local function priceOf(v: any): string
			return if askQuote == nil then "…" elseif v then Format.comma(v) else W.noDeal
		end
		lowText:set(priceOf(askQuote and askQuote.low))
		avgText:set(priceOf(askQuote and askQuote.avg))
		local total = r.p * (askQty or 0)
		sumText:set(Format.comma(total))
		local short = me == nil or me.money < total
		sumText:color(if short then C.red else C.gold)
		askYes:setEnabled(not busy and askQty ~= nil and not short)
	end

	-- ---------- 판매 ----------
	local pSell = Ui.group(body, 0, S.top, w, pageH, "Sell")
	pages.sell = pSell
	-- (가) 판매 중인 것들
	local pList = Ui.group(pSell, 0, 0, w, pageH, "Selling")
	local cw = w - S.bar - 2 -- 미는 막대를 뺀 줄의 폭
	-- 값의 자리: [달돈] 값(오른쪽 맞춤 — 묶음은 그 아래 「개당」)
	local function priceAt(parent: Instance, px: number, y: number, price: number, stack: boolean)
		Ui.smallIcon(parent, "coin", px - 19, y + 5)
		Ui.text(parent, Format.comma(price), px, if stack then y + 3 else y + 9, S.priceW, { align = "right", color = C.gold })
		if stack then
			Ui.text(parent, W.unit, px, y + 15, S.priceW, { align = "right", color = C.dim })
		end
	end
	local sellingTop = 0
	local sellingH = pageH - sellingTop - 18
	local sellingHolder = Ui.group(pList, 0, sellingTop, w, sellingH, "List")
	Ui.text(pList, Format.fill(W.depositNote, { n = Format.comma(M.deposit) }), 0, pageH - 12, w, { color = C.dim })
	local sellingButtons = {}
	fillSelling = function()
		clear(sellingHolder)
		sellingButtons = {}
		local list = View.sellingRows(mine)
		if #list == 0 then
			Ui.text(sellingHolder, W.sellEmpty, 0, 10, w, { align = "center", color = C.dim })
			return
		end
		local sc = Ui.scroll(sellingHolder, 0, 0, w, sellingH, #list * S.row, S.bar)
		keepScroll(sellingHolder, sc)
		local bx = cw - S.btnW
		local px = bx - 8 - S.priceW
		local nx = S.icon + 6
		local nw = px - 19 - 8 - nx
		local t = now()
		for i, r in list do
			local y = (i - 1) * S.row
			local it = View.item(r.it)
			if it then
				local _, icon = iconCell(sc, 0, y + 2)
				Ui.setWorldIcon(icon, ItemCell.icon(it))
				Ui.text(sc, View.name(it), nx, y + 2, nw, { color = C[View.tone(it)] or C.text })
				Ui.text(sc, View.sellNote(r, t), nx, y + 15, nw, { color = C.accent })
				priceAt(sc, px, y, r.p, View.isStack(it))
				-- (2026-11-19 검토: 취소하면 보증금을 돌려받지 못하는데 누르자마자 취소됐다 — 누르면 「정말 취소?」로 바뀌고 CANCEL_WAIT초 안에 다시 눌러야 취소한다)
				local button
				local armedAt = -99
				button = Ui.button(sc, W.cancel, bx, y + 3, S.btnW, function()
					if os.clock() - armedAt < AuctionWindow.CANCEL_WAIT then
						armedAt = -99
						call("settle", r.id, "back")
					else
						armedAt = os.clock()
						button:setText(AuctionWindow.CANCEL_SURE)
						task.delay(AuctionWindow.CANCEL_WAIT + 0.1, function()
							if os.clock() - armedAt >= AuctionWindow.CANCEL_WAIT then
								pcall(function()
									button:setText(W.cancel)
								end)
							end
						end)
					end
				end, { h = S.btnH })
				table.insert(sellingButtons, button)
			end
		end
	end
	-- (나) 등록 화면: 왼쪽 = 가방의 올릴 수 있는 것, 오른쪽 = 양식
	local pForm = Ui.group(pSell, 0, 0, w, pageH, "Form")
	local bagHead = Ui.text(pForm, W.pick, 0, 2, S.listW - S.backW - 8, { color = C.dim })
	Ui.button(pForm, W.back, S.listW - S.backW, -3, S.backW, function()
		sellView = "list"
		paint()
	end, { h = 20 })
	-- 분류 단추(2026-12-23 S849): 전체 + 구매 탭과 같은 분류 — 한 줄에 S.pickCols개씩
	local pickCats, pickCat = View.pickCats(), "all"
	local pickButtons = {}
	local pickW = math.floor((S.listW - (S.pickCols - 1) * S.pickGap) / S.pickCols)
	for i, c in pickCats do
		local col, line = (i - 1) % S.pickCols, math.floor((i - 1) / S.pickCols)
		pickButtons[i] = Ui.button(pForm, c.name, col * (pickW + S.pickGap), 20 + line * (S.pickH + S.pickGap), pickW, function()
			if pickCat ~= c.id then
				pickCat = c.id
				fillBag(true)
			end
		end, { h = S.pickH, main = c.id == pickCat })
		pickButtons[i].frame.Name = "PickCat_" .. c.id
	end
	local bagTop = 20 + math.ceil(#pickCats / S.pickCols) * (S.pickH + S.pickGap) + 2
	local bagH = pageH - bagTop - 4
	local bagHolder = Ui.group(pForm, 0, bagTop, S.listW, bagH, "List")
	local bagCells = {}
	-- 로벅스로 산 아이템인데 이 계정은 거래할 수 없다(로블록스 정책 — 2026-10-30)
	local function locked(it): boolean
		return paidLock and it ~= nil and it.item ~= nil and (Items.goods(it.item) or {}).paid == true
	end
	-- 가방에서 잠근 물건(2026-11-11 아이템 잠금): 서버는 등록을 「잠긴 물건이다 — 먼저 잠금을 푼다」로 거절한다 → 화면도 그 말을 적고 「등록」을 끈다
	--  (2026-12-11 S722 — 전에는 목록에 나와 「등록」이 켜졌고, 값을 적고 누르면 그제야 거절됐다)
	local function held(it): boolean
		return it ~= nil and it.lock == true
	end
	-- 고른 칸의 물건(가방이 그 사이에 달라졌으면 nil)
	local function picked()
		local bag = ctx.bag()
		if not pick or not bag then
			return nil
		end
		local it = bag[pick.tab] and bag[pick.tab][pick.slot]
		return if it and Market.sellable(it) then it else nil
	end
	local fx, fw = S.formX, w - S.formX
	local vx = fx + S.labelW -- 값의 자리
	local _, formIcon = iconCell(pForm, fx, 0)
	local formName = Ui.text(pForm, "", fx + S.icon + 6, 0, fw - S.icon - 6, { font = "body" })
	local formSub = Ui.text(pForm, "", fx + S.icon + 6, 16, fw - S.icon - 6, { color = C.dim })
	Ui.text(pForm, W.low, fx, 36, 130, { color = C.dim })
	local formLow = Ui.text(pForm, "", fx + 130, 36, fw - 130, { align = "right" })
	Ui.text(pForm, Format.fill(W.avg, { d = M.avgDays }), fx, 50, 130, { color = C.dim })
	local formAvg = Ui.text(pForm, "", fx + 130, 50, fw - 130, { align = "right" })
	local y1 = 68
	local countLabel = Ui.text(pForm, W.count, fx, y1 + 6, S.labelW - 4, { color = C.dim })
	local countBox = Ui.field(pForm, vx, y1, S.qtyField, S.field, "1")
	local countOf = Ui.text(pForm, "", vx + S.qtyField + 6, y1 + 6, S.ofW, { color = C.dim })
	countBox:GetPropertyChangedSignal("Text"):Connect(function()
		local it = picked()
		local text, n = View.count(countBox.Text, if it and it.item then it.n else 1)
		if text ~= countBox.Text then
			countBox.Text = text
			return
		end
		count = n or 0 -- 0 = 칸이 비었다(「등록」이 눌리지 않는다)
		paintForm()
	end)
	local y2 = y1 + S.formRow
	local priceLabel = Ui.text(pForm, W.price, fx, y2 + 6, S.labelW - 4, { color = C.dim })
	local priceBox = Ui.field(pForm, vx, y2, S.priceField, S.field, "0")
	Ui.smallIcon(pForm, "coin", vx + S.priceField + 6, y2 + 2)
	local totalText = Ui.text(pForm, "", vx, y2 + S.field + 3, fw - S.labelW, { color = C.dim })
	local y3 = y2 + S.formRow + 12
	Ui.text(pForm, W.period, fx, y3 + 6, S.labelW - 4, { color = C.dim })
	local hourButtons = {}
	for i, hrs in M.hours do
		hourButtons[i] = Ui.button(pForm, Format.fill(W.hours, { n = hrs }), vx + (i - 1) * (S.hourW + 6), y3, S.hourW, function()
			hours = hrs
			paintForm()
		end, { h = S.btnH })
	end
	local y4 = y3 + S.formRow
	Ui.text(pForm, Format.fill(W.fee, { pct = M.fee }), fx, y4, S.labelW - 4, { color = C.dim })
	local feeText = Ui.text(pForm, "", vx, y4, fw - S.labelW, { color = C.dim })
	local y5 = y4 + 16
	Ui.text(pForm, W.deposit, fx, y5, S.labelW - 4, { color = C.dim })
	local depositText = Ui.text(pForm, Format.comma(M.deposit), vx, y5, fw - S.labelW, { color = C.dim })
	local y6 = y5 + 16
	Ui.text(pForm, W.get, fx, y6 + 4, S.labelW - 4, { color = C.dim })
	local getIcon = Ui.smallIcon(pForm, "coin", vx - 3, y6)
	local getText = Ui.text(pForm, "", vx + 18, y6 + 4, fw - S.labelW - 18, { color = C.gold })
	local y7 = y6 + 26
	local register = Ui.button(pForm, W.register, vx, y7, S.registerW, function()
		local it = picked()
		local me = ctx.me()
		local form = View.form(count, priceText, hours, if me then me.money else 0)
		if it and pick and form.ok then
			call("list", pick.tab, pick.slot, if it.item then count else 1, { form.price, hours }, function(res)
				if res and res.ok then
					pick, priceText = nil, "" -- (등록한 뒤에도 등록 화면에 남는다 — 2026-12-27 S868: 전에는 「판매 중」 목록으로 넘어가 다섯 개를 올리려면 「판매 등록」을 다섯 번 더 눌러야 했다 · 등록했다는 글은 아래 줄에)
					priceBox.Text = ""
				end
				fillBag(true)
			end)
		end
	end, { main = true })
	Ui.text(pForm, Format.fill(W.depositNote, { n = Format.comma(M.deposit) }), fx, y7 + Ui.M.button + 8, fw, { color = C.dim, lines = 2 })
	priceBox:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = View.digits(priceBox.Text)
		if clean ~= priceBox.Text then
			priceBox.Text = clean
			return
		end
		priceText = clean
		paintForm()
	end)
	paintForm = function()
		local it = picked()
		local function priceOf(v: any): string
			return if it == nil then "" elseif pickQuote == nil then "…" elseif v then Format.comma(v) else W.noDeal
		end
		formLow:set(priceOf(pickQuote and pickQuote.low))
		formAvg:set(priceOf(pickQuote and pickQuote.avg))
		local me, bag = ctx.me(), ctx.bag()
		if not it then
			pick = nil
		end
		local stack = it ~= nil and it.item ~= nil
		if it and it.item then
			count = math.clamp(count, 0, it.n)
		else
			count = 1
		end
		Ui.setWorldIcon(formIcon, if it then ItemCell.icon(it) else nil)
		formName:set(if it then View.name(if it.item then { item = it.item, n = math.max(1, count) } else it) else "")
		formName:color(if it then C[View.tone(it)] or C.text else C.text)
		local sub = ""
		if it and me then
			sub = View.sub(it, me, if bag and not it.item then bag.equip[it.slot] else nil)
		end
		if locked(it) then
			sub = W.paidLock
		elseif held(it) then
			sub = Bag.LOCKED
		end
		local full = max > 0 and used >= max -- 올린 것 + 「완료」에서 아직 받지 않은 것이 한도에 찼다: 단추가 꺼지는 까닭(2026-12-27 S868 — 전에는 말없이 꺼져 있었다)
		if full then
			sub = W.why.slots
		end
		formSub:set(sub)
		formSub:color(if locked(it) or held(it) or full then C.red else C.dim)
		countLabel:show(stack)
		showField(countBox, stack)
		countOf:show(stack)
		countOf:set(if it and it.item then View.of(it.n) else "")
		priceLabel:set(if stack then W.unitPrice else W.price)
		local form = View.form(count, priceText, hours, if me then me.money else 0)
		totalText:set(if stack and form.price then Format.fill(W.total, { n = Format.comma(form.total) }) else "")
		for i, b in hourButtons do
			b:setMain(M.hours[i] == hours)
		end
		feeText:set(if form.price then Format.comma(form.fee) else "")
		depositText:color(if form.short then C.red else C.dim)
		getIcon.Visible = form.price ~= nil
		getText:set(if form.price then Format.comma(form.pay) else "")
		register:setEnabled(not busy and it ~= nil and form.ok and count >= 1 and used < max and not locked(it) and not held(it))
		for _, c in bagCells do
			c.cell:setOn(pick ~= nil and c.tab == pick.tab and c.slot == pick.slot)
		end
	end
	-- 왼쪽 목록: 가방의 올릴 수 있는 것들(가방이 달라졌을 때만 다시 그린다)
	fillBag = function(force: boolean?)
		local me, bag = ctx.me(), ctx.bag()
		local list = View.sellables(bag, pickCat)
		for i, c in pickCats do
			pickButtons[i]:setMain(c.id == pickCat)
		end
		local parts = {}
		for _, e in list do
			table.insert(parts, ("%s%d:%s"):format(e.tab, e.slot, View.name(e.it)))
		end
		local key = table.concat(parts, "|") .. (if paidLock then "|L" else "")
		if key == sellKey and not force then
			paintForm()
			return
		end
		sellKey = key
		clear(bagHolder)
		bagCells = {}
		bagHead:set(if #list > 0 then W.pick elseif pickCat ~= "all" then W.pickNone else W.none)
		if #list > 0 and me then
			local sc = Ui.scroll(bagHolder, 0, 0, S.listW, bagH, #list * S.row, S.bar)
			keepScroll(bagHolder, sc)
			local rw = S.listW - S.bar - 2
			local nx = S.icon + 6
			for i, e in list do
				local row = Ui.group(sc, 0, (i - 1) * S.row, rw, S.row, "Row")
				local cell, icon = iconCell(row, 0, 2)
				Ui.setWorldIcon(icon, ItemCell.icon(e.it))
				Ui.text(row, View.name(e.it), nx, 2, rw - nx, { color = C[View.tone(e.it)] or C.text })
				local sub, tone = View.sub(e.it, me, if bag and not e.it.item then bag.equip[e.it.slot] else nil)
				if locked(e.it) then
					sub, tone = W.paidLock, "red"
				elseif held(e.it) then
					sub, tone = Bag.LOCKED, "red"
				end
				Ui.text(row, sub, nx, 15, rw - nx, { color = C[tone] or C.dim })
				Ui.hit(row).Activated:Connect(function()
					pick = { tab = e.tab, slot = e.slot }
					count = if e.it.item then e.it.n else 1 -- 처음에는 그 묶음 전부
					countBox.Text = tostring(count)
					-- 그 물건의 시세 요약(지금 최저가 · 평균 거래가 — 값을 매길 때 본다: 메이플 옥션의 판매하기 창)
					pickQuote, pickKey = nil, e.tab .. e.slot .. View.name(e.it)
					local key2 = pickKey
					call("quote", "bag", { e.tab, e.slot }, nil, nil, function(res)
						if key2 == pickKey then
							pickQuote = if res and res.quote then res.quote else {}
						end
					end, true)
					paintForm()
				end)
				bagCells[i] = { cell = cell, tab = e.tab, slot = e.slot }
			end
		end
		paintForm()
	end

	-- ---------- 완료 ----------
	local pDone = Ui.group(body, 0, S.top, w, pageH, "Done")
	pages.done = pDone
	local doneH = pageH - 30
	local doneHolder = Ui.group(pDone, 0, 0, w, doneH, "List")
	Ui.text(pDone, Format.fill(W.keep, { n = M.keepDays }), 0, pageH - 16, w - S.allW - 8, { color = C.dim })
	local allButton = Ui.button(pDone, W.all, w - S.allW, pageH - 24, S.allW, function()
		call("all")
	end, { h = S.btnH, main = true })
	local doneButtons = {}
	local doneCount = 0
	fillDone = function()
		clear(doneHolder)
		doneButtons = {}
		local list = View.doneRows(mine)
		doneCount = #list
		if #list == 0 then
			Ui.text(doneHolder, W.doneEmpty, 0, 10, w, { align = "center", color = C.dim })
			return
		end
		local bx2 = cw - S.btnW
		local bx1 = bx2 - 4 - S.btnW
		local nx = S.icon + 6
		-- 받을 대금의 칸은 줄마다: 숫자가 값의 칸보다 길면 그만큼 넓히고 이름 · 아래 글의 폭을 그만큼 줄인다(S845)
		local pxs, nws = {}, {}
		for i, d in list do
			pxs[i] = bx1 - 8 - View.amountW(d.amount, S.priceW, Ui.measure)
			nws[i] = pxs[i] - 19 - 8 - nx
		end
		-- 줄 아래의 글(판매 완료 · n개 판매 · 구매자 …)은 폭에 드는 만큼씩 줄로 나눈다 — 사 간 사람이 여럿이면 모두 적혀서 길다(S844 2026-12-22 사용자 "외 n 명은 어떻게 알수있어"):
		--  줄의 높이 = S.row + 넘친 줄마다 DONE_LINE(작은 글 한 줄)
		local DONE_LINE = 13
		local lines, tops, total = {}, {}, 0
		for i, d in list do
			lines[i] = View.packLines(d.parts or { d.text }, nws[i], Ui.measure)
			tops[i] = total
			total += S.row + math.max(0, #lines[i] - 1) * DONE_LINE
		end
		local sc = Ui.scroll(doneHolder, 0, 0, w, doneH, total, S.bar)
		keepScroll(doneHolder, sc)
		for i, d in list do
			local y = tops[i]
			local it = View.item(d.it)
			if it then
				local px, nw = pxs[i], nws[i]
				local _, icon = iconCell(sc, 0, y + 2)
				Ui.setWorldIcon(icon, ItemCell.icon(it))
				Ui.text(sc, View.name(it), nx, y + 2, nw, { color = C[View.tone(it)] or C.text })
				for k, line in lines[i] do
					Ui.text(sc, line, nx, y + 15 + (k - 1) * DONE_LINE, nw, { color = C[d.tone] or C.text })
				end
				if d.amount then
					Ui.smallIcon(sc, "coin", px - 19, y + 5)
					Ui.text(sc, Format.comma(d.amount), px, y + 9, bx1 - 8 - px, { align = "right", color = C.gold })
				end
				-- 단추는 오른쪽 끝부터(하나면 맨 오른쪽 자리)
				for k, b in d.buttons do
					local x = if #d.buttons == 1 or k == 2 then bx2 else bx1
					local button = Ui.button(sc, b.text, x, y + 3, S.btnW, function()
						call("settle", d.row.id, b.what)
					end, { h = S.btnH, main = b.main })
					table.insert(doneButtons, button)
				end
			end
		end
	end

	-- ---------- 그린다 ----------
	local footLine = Ui.line(body, 0, h - S.footH + 4, w)
	local noteText = Ui.text(body, "", 0, h - S.footH + 12, w, { color = C.dim }) -- 찜 · 판매 · 완료의 알림 줄
	local noteBuy = Ui.text(pBuy, "", lx, fpH - L2.footH + 3, midX - 40 - L2.pageW - 8 - lx, { color = C.dim, lines = 2 }) -- 구매 · 시세의 알림(쪽 단추 왼쪽 · 긴 말은 두 줄)
	-- 달돈 마켓으로(루나 ↔ 달돈 — 2026-12-23 S847): 이 창을 닫고 그 창을 연다
	if ctx.openMoon then
		Ui.button(pBuy, MOON.open, w - L2.sortW - 4 - L2.refreshW - 4 - 118, 0, 118, function()
			ctx.openMoon()
		end, { h = L2.btnH }).frame.Name = "MoonMarket"
	end
	paint = function()
		local me = ctx.me()
		for i, id in View.TABS do
			tabs[i]:setOn(id == tab)
		end
		if doneDot then
			doneDot.Visible = tab ~= "done" and ctx.auctionSold ~= nil and ctx.auctionSold()
		end
		money:set(if me then Format.short(me.money) else "")
		slots:set(View.slots(used, max))
		refresh:setEnabled(not busy)
		prev:setEnabled(found.page > 1)
		nextB:setEnabled(found.page < found.pages)
		sortButton.frame.Visible = tab ~= "log"
		refresh.frame.Position = UDim2.fromOffset(if tab == "log" then w - L2.refreshW else w - L2.sortW - 4 - L2.refreshW, 0)
		if tab ~= "buy" and tab ~= "log" then
			closeDrop()
		end
		for _, b in rowButtons do
			b.button:setEnabled(me ~= nil and me.money >= b.row.p)
		end
		for _, b in sellingButtons do
			b:setEnabled(not busy)
		end
		for _, b in doneButtons do
			b:setEnabled(not busy)
		end
		sellTop:setEnabled(not (tab == "sell" and sellView == "form"))
		allButton:setEnabled(not busy and doneCount > 0)
		pList.Visible = sellView == "list"
		pForm.Visible = sellView == "form"
		local onBuy = tab == "buy" or tab == "log"
		footLine.Visible = not onBuy
		paintAsk(false)
		-- 상세: 누른 줄의 물건(그 줄이 목록에서 사라졌으면 닫는다)
		local shown = nil
		if detail and me then
			for _, r in if tab == "buy" then found.rows elseif tab == "wish" then wishList else {} do
				if r.id == detail.id then
					shown = r
				end
			end
		end
		local dit = if shown then View.item(shown.it) else nil
		if shown and dit then
			local bag = ctx.bag()
			ItemDetail.show("auction", {
				key = ("auction|%s|%d|%d"):format(shown.id, shown.l or 1, me.level),
				item = dit,
				info = View.info(dit, me, if bag and not dit.item then bag.equip[dit.slot] else nil),
				buttons = {},
				onClose = function()
					detail = nil
					if tab == "wish" then
						fillWish()
					else
						fillList()
					end
					paint()
				end,
			})
		else
			detail = nil
			ItemDetail.hide("auction")
		end
		noteText:set(if onBuy then "" else note)
		noteText:color(C[noteTone] or C.dim)
		noteBuy:set(if onBuy then note else "")
		noteBuy:color(C[noteTone] or C.dim)
		if tab == "sell" and sellView == "form" then
			paintForm()
		end
	end

	-- 내 상태(달돈 · 가방)가 바뀌었다
	function view.refresh()
		if dead then
			return
		end
		if tab == "sell" and sellView == "form" then
			fillBag(false)
		end
		paint()
	end

	function view.destroy()
		dead = true
		ItemDetail.hide("auction")
	end
	function view.query() -- (시험이 본다)
		return q, found, tab, wishList
	end

	showPages()
	paintFilter()
	fillWish()
	fillSelling()
	fillDone()
	fillList()
	paint()
	search(false)
	return view
end

return AuctionWindow
