-- 숯돌의 화로(2026-11-05 — 공방 js/lune/design/bosscoin.js · 메이플의 앱솔랩스 · 아케인셰이드 코인처럼). 화롯골의 대장장이 숯돌에게 말을 걸면 가방과 나란히 뜬다. arg = 세트("fireheart").
--  사용자: "보스잡아서 나오는 코어랑 합쳐서 코인을 만들고 그걸로 150제 장비를 구할수 있는거야 메이플 스우, 데미안, 루시드, 윌 같은 방식이다".
--  대장장이 창의 「제작」 줄과 같은 짜임(줄마다 윗줄 [그림] 이름 · [단추] / 아랫줄 [재료 그림] 이름 가진/든 수 — 모자라면 흐림 · 다 있으면 초록):
--   첫 줄 = 「화심 주화」(거인의 심장핵 1 + 거인의 불씨핵 20 → [벼리기]) · 그 아래 = 화심 세트(내 직업의 무기 · 투구 · 갑옷 · 건틀릿 · 장화 — 화심 주화 5 · 2 → [교환]) · 장비 그림을 누르면 상세 판.
--   맨 아래 = 방금 벼린 것 · 안내(Lv.150부터 · 경매장에 올릴 수 없다). 셈 = sim/bosscoin.luau · 서버 = world.luau의 Item "coinMake" · "coinBuy"(숯돌 곁에서만).
--  모양은 공방 시험 탭 js/lune/ui/paint.js의 paintCoinShop과 같다(치수 = UILAYOUT.coinshop).
--  2026-12-11 S715(사용자 "로스트아크처럼 계승방식을 사용해서 계승할수있게"): 위에 탭 둘 「교환」 · 「계승」. 계승 = 대장장이의 「강화」 탭과 같은 짜임 —
--   위 = [옮길 장비] · [받을 장비] 칸(누르면 내린다) / 「받을 장비 ★15 → ★18」 · 오르는 옵션(두 줄까지) · 「높은 단계 — …」 · [달돈] 값 · 「계승」 / 결과(없으면 흐리게 「옮길 장비는 사라진다」) ·
--   아래 = 가방의 보스 주화 장비(내 직업 — 누르면 빈 칸부터 올린다 · 올린 것을 누르면 내린다). 셈 = sim/bosscoin.luau의 inheritInfo · 서버 = Item "inherit"(그 곳 곁에서만).
--  2026-12-12 S726(사용자 "계승할때 경고줘야지 별만옮겨진다고"): 두 칸을 고르면 결과 줄(두 줄)에 붉게 「별만 옮긴다 — 성능 · 추가 옵션은 옮기지 않는다 · 옮길 장비는 사라진다」 ·
--   「계승」을 한 번 누르면 단추가 「정말 계승?」 · 줄이 「… 3초 안에 한 번 더 누르면 계승한다」 — 3초 안에 다시 눌러야 서버에 보낸다(퀘스트 「정말 포기」 · 스킬 「정말 초기화?」와 같은 짜임).
--   다른 장비를 고르거나 내리거나 탭을 바꾸면 처음으로.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Items = require(lune.sim.items)
local Bag = require(lune.sim.bag)
local BossCoin = require(lune.sim.bosscoin)
local ItemInfo = require(lune.ui.itemInfo)
local Format = require(lune.ui.format)
local Layout = require(lune.ui.layout)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)

local C = Ui.COLOR
local S = Layout.COINSHOP
local IC = Layout.SHOP.iconS
local TX = IC + 6
local WD = BossCoin.WORDS
local IW = BossCoin.IWORDS -- 계승의 말(2026-12-11 S715)
local LINE = 16

-- 재료의 글을 칸에 맞춘다(2026-11-24 영문 — 셈 shared/lune/ui/format.luau Format.fitTail): 이름이 길면 끝을 …로 · 수는 남긴다
local function fitMat(text: string, width: number): string
	local ok, out = pcall(function()
		return Format.fitTail(require(game:GetService("ReplicatedStorage").shared.lune.lang).t(text), width, Ui.measure)
	end)
	return if ok then out else text
end

local CoinWindow = {}
CoinWindow.ROWS = 6 -- 주화 한 줄 + 장비 다섯 줄(무기 · 방어구 넷)
CoinWindow.TABS = { { "buy", IW.tabBuy or "교환" }, { "inherit", IW.tab or "계승" } } -- (2026-12-11 S715)
CoinWindow.BUY_SURE = "정말 교환?" -- 「교환」을 한 번 누른 뒤의 글(2026-12-27 S868)
CoinWindow.SURE_WAIT = 3 -- 「정말 계승?」을 다시 누를 수 있는 초(2026-12-12 S726 — 퀘스트 포기의 DROP_WAIT와 같다)

-- 「계승」을 한 번 눌러 둔 채인가: 그때 고른 두 장비가 그대로이고 3초가 지나지 않았다
function CoinWindow.armed(ui, now: number): boolean
	local a = ui and ui.inheritArmed
	return a ~= nil and a.from == ui.inheritFrom and a.to == ui.inheritTo and now - a.at <= CoinWindow.SURE_WAIT
end

CoinWindow.LIST_ROWS = 2 -- 계승 목록에 한 번에 보이는 줄(더 있으면 굴린다)
-- 계승 탭에서 장비 목록이 시작하는 높이(장비 칸의 한 변 cs — 화면 배율마다 41 ~ 59점): 탭 줄 · 칸 둘 · 글 네 줄 · 단추 · 결과 두 줄 · 안내 두 줄
function CoinWindow.listTop(cs: number): number
	return (S.tabH or 0) + 2 * (cs + 4) + (4 * LINE + 6) + (((Ui.M and Ui.M.button) or 24) + 4) + (2 * LINE + 6) + 28
end
-- 창의 속: 계승 목록이 창 안에 두 줄 들어가는 높이까지(2026-12-28 S881 — 디스코드 제보 「계승창 버그」 "장비 선택창 자체도 살짝 튀어나가있습니다": 전에는 340점으로 굳어 있어,
--  칸이 커진 뒤(2026-12-03 PC 화면 배율) 목록이 창 아래로 21점 나갔다)
function CoinWindow.size(): (number, number)
	local cs = ItemCell.size()
	return S.w, math.max(S.h, CoinWindow.listTop(cs) + CoinWindow.LIST_ROWS * cs)
end
function CoinWindow.title(arg: any): string?
	return BossCoin.words(BossCoin.set(arg) or BossCoin.DATA.sets[1]).title -- (흑월 = 「등롱 사당의 달불」 — 2026-11-27)
end

-- 그 장비의 상세 판(만들기 전의 것 — 「팔면 · 분해하면」은 뺀다)
function CoinWindow.info(u, me, bag)
	local item = Items.makeUnique(u.id)
	local info = ItemInfo.gear(item, { level = me.level, class = me.class, spec = me.spec, equip = bag and bag.equip }, bag and bag.equip[u.slot] or nil, false)
	local notes = {}
	for _, n in info.notes do
		if n[2] ~= "dim" then
			table.insert(notes, n)
		end
	end
	table.insert(notes, { WD.note, "dim" })
	info.notes = notes
	return info, item
end

-- 성능의 이름(「빼어난」)
local function qualityName(q: number): string
	local Q = Items.data.QUALITY[q]
	return if Q then Q.name else ""
end

-- 줄의 재료 글 「거인의 불씨핵 12/20」 · 다 있는가
local function part(bag, id: string, need: number, W)
	local g = Items.goods(id)
	local have = Bag.countIn(bag, id)
	return Format.fill((W or WD).part, { name = if g then g.name else id, have = math.min(have, 9999), need = need }), have >= need, if g then g.icon else ""
end

-- 계승: 고를 수 있는 장비 = 가방(장착하지 않은 것)의 보스 주화 장비 가운데 내 직업의 것(칸 차례)
function CoinWindow.inheritChoices(bag, class: string?): { any }
	local out = {}
	for i = 1, #((bag and bag.gear) or {}) do
		local it = bag.gear[i]
		if it and BossCoin.isGear(it) and (class == nil or Items.classOf(it) == nil or Items.classOf(it) == class) then
			table.insert(out, it)
		end
	end
	return out
end
local function gearIn(bag, id: any)
	if not bag or id == nil then
		return nil
	end
	for _, it in bag.gear or {} do
		if it and it.id == id then
			return it
		end
	end
	return nil
end
CoinWindow.gearIn = gearIn
-- 계승으로 오르는 옵션의 글: 「공격력 300 → 420」 · 방어구는 「올스탯 … · 공격력 … · 방어력 …」(받을 장비의 별이 star가 되면)
function CoinWindow.gainText(dst, star: number): string
	local now = Items.options(dst).total
	local nextIt = table.clone(dst)
	nextIt.star = star
	local after = Items.options(nextIt).total
	local W2 = Items.data.WORDS
	local parts = {}
	for _, k in ItemInfo.ORDER do
		if now[k] ~= nil then
			table.insert(parts, ("%s %s → %s"):format(W2[k], Format.short(now[k]), Format.short(after[k])))
		end
	end
	return table.concat(parts, " · ")
end
-- 계승 칸에 적는 줄들(화면 없이 셈할 수 있게): { 별, 오르는 옵션, 안내, 값 } · 단추를 켤까 · 까닭(빨강)
--  「옮길 장비는 사라진다」는 안내 줄에 이어 쓰면 영어 · 스페인어에서 창(300)을 넘어서(2026-12-11 잼) 결과 줄에 흐리게 적는다(까닭 · 결과가 없을 때)
function CoinWindow.inheritLines(src, dst, money: number): ({ string }, boolean, string?)
	if not src or not dst then
		return { "", "", "", "" }, false, nil
	end
	local info, why = BossCoin.inheritInfo(nil, src, dst)
	if not info then
		return { "", "", "", "" }, false, why
	end
	-- 값은 짧게(1200만 · 12M — 값이 모두 짧게 적어도 딱 떨어지는 수라 잃는 자리가 없다 · 2026-12-13 S737: 쉼표로 적으면 스페인어가 칸 203을 넘는다).
	--  조금 모자라 가진 것이 값과 같은 글로 반올림되면 가진 것을 내림해 적는다(「1.4억 (가진 것 1.4억)」인데 모자란다고 하지 않게)
	local costText, haveText = Format.short(info.money), Format.short(money)
	if money < info.money and haveText == costText then
		local step = 10 ^ (math.floor(math.log10(money)) - 1)
		haveText = Format.short(math.floor(money / step) * step)
	end
	local lines = {
		Format.fill(IW.stars, { a = dst.star, b = info.star }),
		CoinWindow.gainText(dst, info.star),
		if info.same then IW.same else IW.up,
		Format.fill(IW.cost, { n = costText, have = haveText }),
	}
	if money < info.money then
		return lines, false, (IW.why or {}).money
	end
	return lines, true, nil
end
-- 계승 목록의 칸을 눌렀다: 올린 것이면 내린다 · 아니면 빈 칸(옮길 → 받을)부터 · 둘 다 차 있으면 받을 장비를 바꾼다
function CoinWindow.pick(ui, it)
	if not it then
		return
	end
	if ui.inheritFrom == it.id then
		ui.inheritFrom = nil
	elseif ui.inheritTo == it.id then
		ui.inheritTo = nil
	elseif ui.inheritFrom == nil then
		ui.inheritFrom = it.id
	else
		ui.inheritTo = it.id
	end
	ui.inheritWhy, ui.coinResult, ui.inheritArmed = nil, nil, nil
end

function CoinWindow.build(body: Frame, ctx, w: number, h: number, arg: any)
	local view = {}
	local set = BossCoin.set(arg) or BossCoin.DATA.sets[1]
	local WD = BossCoin.words(set) -- 그 세트의 말(흑월 = 사당의 달불 · 「맺기」 — 2026-11-27)
	local ui = ctx.ui or {}
	local rows = {}
	local bw = S.btnW
	local busyAt = -9
	local TOP = S.tabH or 0
	local tab = "buy"
	-- ---- 위: 탭 둘(2026-12-11 S715) ----
	local tabs = {}
	local tx = 0
	for i, t in CoinWindow.TABS do
		tabs[i] = Ui.tab(body, t[2], tx, 2, function()
			if tab ~= t[1] then
				tab = t[1]
				ItemDetail.hide("coinshop")
				ui.coinResult, ui.inheritWhy, ui.inheritArmed = nil, nil, nil
				view.refresh()
			end
		end)
		tabs[i].frame.Name = "Tab_" .. t[1]
		tx += tabs[i].width + 16
	end
	local buyRoot = Ui.group(body, 0, 0, w, h, "Buy")
	for i = 1, CoinWindow.ROWS do
		local y = TOP + (i - 1) * S.row
		local row = {}
		row.cell = Ui.slot(buyRoot, 0, y, IC)
		row.cell.frame.Name = "Icon"
		row.icon = Ui.smallIcon(row.cell.frame, "coin", 3, 3)
		Ui.hit(row.cell.frame).Activated:Connect(function()
			local me, bag = ctx.me(), ctx.bag()
			if row.u and me then
				local info, item = CoinWindow.info(row.u, me, bag)
				ItemDetail.show("coinshop", { key = "coin:" .. row.u.id, info = info, item = item, buttons = {} })
			end
		end)
		row.name = Ui.text(buyRoot, "", TX, y + 5, w - TX - bw - 8, { font = "body" })
		row.btn = Ui.button(buyRoot, if i == 1 then WD.make else WD.buy, w - bw, y + 1, bw, function()
			-- 빨리 두 번 누르면 두 번 쓴다 — 0.8초 안의 다시 누름은 받지 않는다(대장장이의 제작과 같다)
			if os.clock() - busyAt <= 0.8 or not set then
				return
			end
			-- 장비 교환은 한 번 더 묻는다(2026-12-27 S868): 몇 주 모은 주화가 옆줄을 잘못 누른 한 번에 사라졌다(교환한 장비는 돌려놓을 수 없다)
			if i ~= 1 and row.u and not (ui.coinSure and ui.coinSure.id == row.u.id and os.clock() - ui.coinSure.at <= CoinWindow.SURE_WAIT) then
				local mine = { id = row.u.id, at = os.clock() }
				ui.coinSure = mine
				view.refresh()
				task.delay(CoinWindow.SURE_WAIT + 0.05, function()
					if ui.coinSure == mine then
						ui.coinSure = nil
						if buyRoot.Parent then
							view.refresh()
						end
					end
				end)
				return
			end
			ui.coinSure = nil
			busyAt = os.clock()
			if i == 1 then
				ctx.send("Item", "coinMake", set.id, 1)
			elseif row.u then
				ctx.send("Item", "coinBuy", set.id, row.u.id)
			end
		end, { h = S.btnH })
		row.btn.frame.Name = if i == 1 then "Make" else "Buy" .. i
		row.mats = {}
		for k = 1, 2 do
			local mx = TX + (k - 1) * S.matW
			row.mats[k] = { icon = Ui.smallIcon(buyRoot, "coin", mx, y + 25), text = Ui.text(buyRoot, "", mx + 21, y + 29, S.matW - 25, { color = C.dim }) }
		end
		rows[i] = row
	end
	local ny = TOP + CoinWindow.ROWS * S.row + S.noteY
	local result = Ui.text(buyRoot, "", 0, ny, w, { color = C.accent })
	Ui.text(buyRoot, WD.note, 0, ny + 16, w, { color = C.dim, lines = 2 })

	-- ---- 계승(2026-12-11 S715) ----
	local inRoot = Ui.group(body, 0, 0, w, h, "Inherit")
	local CS = ItemCell.size()
	local iy = TOP
	local fromCell = ItemCell.new(inRoot, 0, iy, function()
		ui.inheritFrom, ui.inheritWhy, ui.coinResult, ui.inheritArmed = nil, nil, nil, nil
		view.refresh()
	end, CS)
	fromCell.frame.Name = "From"
	Ui.text(inRoot, IW.from, CS + 8, iy + 2, w - CS - 8, { color = C.dim })
	local fromName = Ui.text(inRoot, "", CS + 8, iy + 18, w - CS - 8, { font = "body" })
	iy += CS + 4
	local toCell = ItemCell.new(inRoot, 0, iy, function()
		ui.inheritTo, ui.inheritWhy, ui.coinResult, ui.inheritArmed = nil, nil, nil, nil
		view.refresh()
	end, CS)
	toCell.frame.Name = "To"
	Ui.text(inRoot, IW.to, CS + 8, iy + 2, w - CS - 8, { color = C.dim })
	local toName = Ui.text(inRoot, "", CS + 8, iy + 18, w - CS - 8, { font = "body" })
	iy += CS + 4
	-- 오르는 옵션은 두 줄까지(방어구 = 올스탯 · 공격력 · 방어력 셋 — 영어 · 스페인어 · 태국어 · 일본어는 한 줄을 넘는다, 2026-12-11 잼)
	local iLines = {
		Ui.text(inRoot, "", 0, iy, w, { font = "body", color = C.gold }),
		Ui.text(inRoot, "", 0, iy + LINE + 2, w, { color = C.accent, lines = 2 }),
		Ui.text(inRoot, "", 0, iy + 3 * LINE + 2, w, { color = C.dim }),
	}
	iy += 4 * LINE + 6
	local goW = 68 -- 값 글의 칸 = w - 21 - 68 - 8 = 203(스페인어 「Monedas Lunares 680,000 (tienes 12.3M)」 200) · 단추 글 62(「정말 계승?」 59 — 2026-12-12 S726: 64 → 68)
	local costIcon = Ui.smallIcon(inRoot, "coin", 0, iy)
	local costText = Ui.text(inRoot, "", 21, iy + 4, w - 21 - goW - 8)
	local go = Ui.button(inRoot, IW.go, w - goW, iy, goW, function()
		if os.clock() - busyAt <= 0.8 or not set or not ui.inheritFrom or not ui.inheritTo then
			return
		end
		-- 한 번 누르면 「정말 계승?」(경고 줄) — 3초 안에 다시 눌러야 보낸다(2026-12-12 S726)
		if not CoinWindow.armed(ui, os.clock()) then
			local mine = { from = ui.inheritFrom, to = ui.inheritTo, at = os.clock() }
			ui.inheritArmed = mine
			ui.coinResult, ui.inheritWhy = nil, nil
			view.refresh()
			task.delay(CoinWindow.SURE_WAIT + 0.05, function()
				if ui.inheritArmed == mine then
					ui.inheritArmed = nil
					view.refresh()
				end
			end)
			return
		end
		ui.inheritArmed = nil
		busyAt = os.clock()
		ui.coinResult, ui.inheritWhy = nil, nil
		ctx.send("Item", "inherit", set.id, ui.inheritFrom, ui.inheritTo)
		view.refresh()
	end, { main = true })
	go.frame.Name = "Inherit"
	iy += ((Ui.M and Ui.M.button) or 24) + 4
	local iResult = Ui.text(inRoot, "", 0, iy, w, { lines = 2 }) -- (경고 · 「한 번 더」 줄은 두 줄 — 2026-12-12 S726: 네 말 모두 두 줄 안)
	iy += 2 * LINE + 6
	if Ui.line then
		Ui.line(inRoot, 0, iy - 3, w)
	end
	Ui.text(inRoot, IW.list, 0, iy, w, { color = C.dim, lines = 2 }) -- 영어 363 · 스페인어 356 · 태국어 291 > 300 → 두 줄
	iy += 28
	local cols = math.max(1, math.floor(w / CS))
	local listH = math.max(1, math.floor((h - iy) / CS)) * CS -- (줄에 딱 맞게 — 반쯤 잘린 줄이 없게)
	local list = Ui.scroll(inRoot, 0, iy, w + 6, listH, listH, 3)
	list.Name = "Choices"
	local picks = {}
	local function makePick(i: number)
		local col, r = (i - 1) % cols, math.floor((i - 1) / cols)
		local p = {}
		p.cell = ItemCell.new(list, col * CS, r * CS, function(it)
			CoinWindow.pick(ui, it)
			view.refresh()
		end, CS)
		picks[i] = p
		return p
	end

	local function refreshInherit(bag, me)
		local choices = CoinWindow.inheritChoices(bag, me.class)
		local rowsN = math.max(1, math.ceil(#choices / cols))
		for i = #picks + 1, math.max(#choices, cols * math.max(1, math.floor(listH / CS))) do
			makePick(i)
		end
		Ui.setCanvas(list, rowsN * CS) -- (전에는 속만 늘리고 굴리기를 켜지 않아 첫 줄 — 다섯 칸 — 뒤의 장비를 고를 수 없었다: 2026-12-28 S881)
		for i, p in picks do
			local it = choices[i]
			p.cell.frame.Visible = i <= math.max(rowsN, math.floor(listH / CS)) * cols
			p.cell:set(it, { selected = it ~= nil and (it.id == ui.inheritFrom or it.id == ui.inheritTo) })
		end
		local src, dst = gearIn(bag, ui.inheritFrom), gearIn(bag, ui.inheritTo)
		if not src then
			ui.inheritFrom = nil
		end
		if not dst then
			ui.inheritTo = nil
		end
		fromCell:set(src)
		toCell:set(dst)
		fromName:set(if src then ItemCell.label(src) else IW.pickFrom)
		fromName:color(if src then ItemCell.color(src) else C.dim)
		toName:set(if dst then ItemCell.label(dst) else IW.pickTo)
		toName:color(if dst then ItemCell.color(dst) else C.dim)
		local texts, can, why = CoinWindow.inheritLines(src, dst, me.money or 0)
		for k = 1, 3 do
			iLines[k]:set(texts[k])
		end
		costText:set(texts[4])
		costIcon.Visible = texts[4] ~= ""
		go:setEnabled(can)
		local armed = can and CoinWindow.armed(ui, os.clock())
		go:setText(if armed then IW.sure or IW.go else IW.go)
		local done = ui.coinResult
		local bad = ui.inheritWhy or why
		-- 경고(2026-12-12 S726): 두 장비를 골랐으면 「별만 옮긴다 …」 · 한 번 눌렀으면 「… 3초 안에 한 번 더 누르면 계승한다」 — 둘 다 붉게
		iResult:set(if done then done elseif bad then bad elseif armed then IW.sureLine or IW.gone elseif texts[1] ~= "" then IW.warn or IW.gone else "")
		iResult:color(if done then C.accent else C.red)
	end

	function view.refresh()
		local bag, me = ctx.bag(), ctx.me()
		if not bag or not me or not set then
			return
		end
		for i, t in tabs do
			t:setOn(CoinWindow.TABS[i][1] == tab)
		end
		buyRoot.Visible = tab == "buy"
		inRoot.Visible = tab == "inherit"
		if tab == "inherit" then
			refreshInherit(bag, me)
			return
		end
		-- 첫 줄: 주화
		local coin = Items.goods(set.coin.id)
		local r1 = rows[1]
		Ui.setWorldIcon(r1.icon, if coin then coin.icon else "coin")
		r1.name:set(Format.fill(WD.have, { name = if coin then coin.name else "" }) .. " " .. Format.comma(Bag.countIn(bag, set.coin.id)))
		r1.name:color(C.gold)
		local okAll = true
		for k, need in { { set.core, set.coin.core }, { set.sub.id, set.coin.sub } } do
			local text, ok, icon = part(bag, need[1], need[2], WD)
			Ui.setWorldIcon(r1.mats[k].icon, icon)
			r1.mats[k].text:set(fitMat(text, S.matW - 25))
			r1.mats[k].text:color(if ok then C.green else C.dim)
			okAll = okAll and ok
		end
		r1.btn:setEnabled(okAll)
		-- 장비: 내 직업의 무기 · 방어구 넷
		local list = BossCoin.gear(set, me.class)
		for i = 2, CoinWindow.ROWS do
			local row = rows[i]
			local u = list[i - 1]
			row.u = u
			local on = u ~= nil
			row.cell.frame.Visible, row.btn.frame.Visible = on, on
			row.name:show(on)
			row.mats[1].text:show(on)
			row.mats[2].text:show(on)
			if u then
				local item = Items.makeUnique(u.id)
				Ui.setWorldIcon(row.icon, ItemCell.icon(item))
				row.name:set(u.name)
				row.name:color(ItemCell.color(item))
				local text, ok, icon = part(bag, set.coin.id, u.cost, WD)
				Ui.setWorldIcon(row.mats[1].icon, icon)
				row.mats[1].text:set(fitMat(text, S.matW - 25))
				row.mats[1].text:color(if ok then C.green else C.dim)
				Ui.setWorldIcon(row.mats[2].icon, nil)
				row.mats[2].text:set(Format.fill(WD.gearSub, { lv = u.stage, q = qualityName(u.q) }))
				row.mats[2].text:color(C.dim)
				row.btn:setEnabled(ok)
				if i ~= 1 then
					row.btn:setText(if row.u and ui.coinSure and ui.coinSure.id == row.u.id then CoinWindow.BUY_SURE else WD.buy)
				end
			end
		end
		local made = ui and ui.coinResult
		result:set(if made then Format.fill(WD.made, { name = made }) else "")
	end
	function view.destroy()
		ItemDetail.hide("coinshop")
		if ui then
			ui.coinResult, ui.inheritFrom, ui.inheritTo, ui.inheritWhy, ui.inheritArmed = nil, nil, nil, nil, nil
		end
	end
	return view
end

return CoinWindow
