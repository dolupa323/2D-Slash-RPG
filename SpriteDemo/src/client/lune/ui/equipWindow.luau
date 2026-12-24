-- 장비 창 — 13부위. 왼쪽에 무기와 방어구 넷(칸 옆에 「Lv.10 +2」), 오른쪽 위에 장신구 여덟(네 칸 x 두 줄). 오른쪽 아래에 능력치 표.
--  능력치 표(2026-10-14 — 사용자: "장비 탭에 지금 전투력, 방어력만 표기되는데 여기에 현재 스텟, 공격력 등 여러 수치가 다 출력되어야하고 크리티컬 확률, 크리티컬 데미지 이런것도 다 나와야합니다."):
--   공격력 · 전투력 · 최대 체력 · 다섯 능력치 · 방어 · 치명타(확률 · 피해) · 주는 피해 · 최종 피해 · 공격 속도 · 받는 피해 · 이동 속도 · 점프력. 줄과 값의 글은 shared/lune/ui/sheet.luau
--  부위를 누르면 그 장비의 상세가 창 옆의 작은 판에 뜬다(ui/itemDetail.luau) — 「해제」로 가방에 넣고, 대장장이 앞에서는 「강화」로 강화 창에 올린다.
--   사용자 2026-10-08: "장비 탭에서 각각의 장비를 선택하면 그 해당장비가 장비창 옆에 작은모달이 떠서 아이템 스펙이 나와야합니다."
--  같은 부위를 두 번 누르면 해제(가방에서 두 번 누르면 장착인 것과 짝). 화면 오른쪽 · 왼쪽의 옆 판(ui/windows.luau). 칸의 크기는 장비 그림의 크기(화면 틀의 배율)를 따른다.
--  위에 탭 「장비 | 룬」(2026-12-16 S792 — 사용자 "로스트아크처럼 ui도 장비들어가서 보석탭이있는식이야 거기에 끼는거거든"):
--   룬 탭 = 룬 칸 11(2026-12-21 S815부터 룬 판 — 가운데 초승달 속 큰 칸 + 양옆 마름모 다섯씩 · 그 전: 네모 칸 여섯 x 두 줄) · 아래에 「룬 효과」 줄(낀 룬마다 「스킬 피해 +n%」 — 적용 안 되는 것은 흐리게)과 오른쪽에 「룬 전투력 +n%」.
--   룬 칸을 누르면 상세(「해제」) · 두 번 누르거나 오른쪽 클릭 = 뺀다(가방의 첫 빈 칸으로). 룬은 가방의 장비 탭에서 두 번 누르면 빈 룬 칸에 낀다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Items = require(lune.sim.items)
local Gem = require(lune.sim.gem) -- 룬(2026-12-16 S792)
local Format = require(lune.ui.format)
local Bag = require(lune.sim.bag) -- (가진 윤슬 조각의 수 — 2026-11-07)
local ItemInfo = require(lune.ui.itemInfo)
local Sheet = require(lune.ui.sheet) -- 능력치 표의 칸 · 값의 글
local Layout = require(lune.ui.layout) -- 치수(자동 검사가 같은 값을 본다)
local RUNE_PANEL = require(lune.data["kit.generated"]).parts.runePanel -- 룬 판(2026-12-21 S815 — 공방 tools/build_lune_ui.mjs: 크기 · 칸마다의 가운데 도트 · 큰 칸의 번호)
local WORDS = require(lune.data["ui.generated"]).words
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)
local Windows = require(script.Parent.windows)
local GearPick = require(script.Parent.gearPick) -- 윤슬 조각을 들고 장착한 장비를 누른다(2026-12-16 S786)

local C = Ui.COLOR
local D = Items.data
local DOUBLE = 0.4 -- 이 안에 같은 칸을 다시 누르면 두 번 누른 것(초)

local EquipWindow = {}
EquipWindow.TEXT_W = Layout.EQUIP.textW -- 부위 이름이나 "Lv.140 +17"이 들어가는 폭
EquipWindow.ACC_COLS = Layout.EQUIP.accCols
EquipWindow.TAB_H = Layout.BAG.gridY -- 「장비 | 룬」 탭 줄의 높이(가방 창의 탭 줄과 같다 — S792)
-- 룬 판의 크기와 왼쪽 끝(창의 속 폭 w의 가운데) — 판은 게임의 굵은 도트라 도트 하나 = ratio점(PC 3 · 태블릿 2.5 · 폰 2)
function EquipWindow.runePanel(w: number, ratio: number): (number, number, number)
	local pw, ph = math.floor(RUNE_PANEL.w * ratio + 0.5), math.floor(RUNE_PANEL.h * ratio + 0.5)
	return math.floor((w - pw) / 2), pw, ph
end
EquipWindow.GEM_LINE = 13 -- 「룬 효과」 줄 사이
EquipWindow.GEM_SLOT_W = 54 -- 「룬 효과」 줄의 칸 번호(「11번 칸」 · 「Ranura 11」)의 폭

-- 속의 짜임: 왼쪽 = 칸 하나 + 글, 오른쪽 = 장신구 네 칸
local function metrics()
	local w, _, rx = Layout.equipBody(Stage.ratio)
	return ItemCell.size(), rx, w
end

function EquipWindow.size(): (number, number)
	local w, h = Layout.equipBody(Stage.ratio)
	return w, h + EquipWindow.TAB_H
end

-- 룬 전투력의 글: 1.0321 → 「3.21」(끝의 0은 뺀다)
function EquipWindow.gemPct(k: number?): string
	local p = math.max(0, ((k or 1) - 1) * 100)
	local t = ("%.2f"):format(p)
	t = string.gsub(t, "0+$", "")
	t = string.gsub(t, "%.$", "")
	return t
end

function EquipWindow.build(root: Frame, ctx, w: number, h: number)
	local ui = ctx.ui
	local S, RX = metrics()
	local GW = Gem.W
	local TAB_H = EquipWindow.TAB_H
	local page = "gear" -- 지금 보이는 탭(「장비」 · 「룬」 — 창을 열 때마다 장비부터)
	local body = Ui.group(root, 0, TAB_H, w, h - TAB_H, "GearPage") -- 장비 탭의 속(칸 · 능력치 표)
	local runePage = Ui.group(root, 0, TAB_H, w, h - TAB_H, "RunePage")
	runePage.Visible = false
	local gemSel: number? = nil -- 고른 룬 칸
	local gemClick = { slot = 0, t = 0 }
	local nameW = w - RX
	local selected: string? = nil
	local peek: string? = nil -- 마우스를 올린 부위(2026-11-13 — 가방 창의 peek과 같다: 고른 것이 없을 때 정보만 · 벗어나면 닫힌다 · 마우스만)
	local lastClick = { slot = "", t = 0 }
	local view = {}
	local rows = {}
	local left, right = 0, 0
	local function redraw()
		Windows.refresh(ctx.me())
	end
	for _, slot in D.SLOTS do
		local isAcc = slot.kind == "장신구"
		local x, y
		if isAcc then
			x, y = RX + (right % EquipWindow.ACC_COLS) * S, math.floor(right / EquipWindow.ACC_COLS) * S
			right += 1
		else
			x, y = 0, left * (S + 2)
			left += 1
		end
		local cell = ItemCell.new(body, x, y, function(it)
			local now = os.clock()
			if GearPick.active() then
				-- 윤슬 조각을 들고 있다(2026-12-16 S786 — 메이플 환생의 불꽃처럼): 장착한 장비를 누르면 그 장비의 옵션 재설정 창(빈 칸은 아무것도 하지 않는다)
				if it then
					GearPick.take(it, Windows.open)
				end
				lastClick = { slot = "", t = 0 } -- (그 뒤의 한 번 더 누르기가 두 번 누르기 — 해제 — 가 되지 않게)
				redraw()
				return
			end
			local twice = it ~= nil and lastClick.slot == slot.id and now - lastClick.t < DOUBLE
			lastClick = { slot = if twice then "" else slot.id, t = now }
			if twice then
				ctx.send("Item", "unequip", slot.id) -- 두 번 누르기: 해제
				selected = nil
			elseif it then
				selected = slot.id
				ui.detail = "equip"
			else
				selected = nil
			end
			redraw()
		end, S)
		-- 오른쪽 클릭 = 해제(두 번 누르기와 같은 일 — 2026-11-13 PC)
		local right = (cell.hit :: any).MouseButton2Click
		if right then
			right:Connect(function()
				if cell.item and not GearPick.active() and not GearPick.rightEaten() then -- (윤슬 조각을 든 오른쪽 클릭 = 그만두기 — 해제하지 않는다 · S786)
					ctx.send("Item", "unequip", slot.id)
					selected, peek = nil, nil
					redraw()
				end
			end)
		end
		cell.hit.MouseEnter:Connect(function()
			local BagWindow = require(script.Parent.bagWindow)
			local dragging = ctx.quick ~= nil and ctx.quick.dragging ~= nil and ctx.quick.dragging() -- (가방의 것을 끌고 지나갈 때는 띄우지 않는다)
			if BagWindow.canPeek(cell.item ~= nil, selected ~= nil, false, ui.detail or ItemDetail.pinned(), "equip", "equip", dragging, UIS:GetLastInputType() == Enum.UserInputType.Touch) then
				peek = slot.id
				view.refresh()
			end
		end)
		cell.hit.MouseLeave:Connect(function()
			if peek == slot.id then
				peek = nil
				view.refresh()
			end
		end)
		-- 무기 · 방어구는 칸 옆에 한 줄(장신구는 고르면 상세 판에 이름이 뜬다)
		local text = if isAcc then nil else Ui.text(body, "", x + S + 8, y + math.floor((S - 10) / 2), EquipWindow.TEXT_W, { color = C.dim })
		rows[slot.id] = { cell = cell, text = text, slot = slot }
	end
	local ny = 2 * S + 12
	Ui.line(body, RX, ny, nameW)
	-- 능력치 표: 칸마다 이름(왼쪽 · 흐리게 — 능력치는 주 노랑 · 부 민트 · 안 쓰는 것 흐림)과 값(오른쪽)
	local sheet = {}
	for _, cell in Sheet.cells(nameW) do
		local label = Ui.text(body, Sheet.name(cell.id), RX + cell.x, ny + cell.y, cell.w, { color = C.dim })
		local value = Ui.text(body, "", RX + cell.x, ny + cell.y, cell.w, { color = if cell.id == "power" then C.gold else C.text, align = "right" })
		sheet[cell.id] = { label = label, value = value, w = cell.w }
	end
	local TONE = { main = C.gold, sub = C.accent, none = C.dim, hp = C.text }

	-- 탭 「장비 | 룬」(S792)
	local tabs = {}
	local function setPage(to: string)
		if page ~= to then
			page = to
			selected, peek, gemSel = nil, nil, nil
			ui.equipAsk, ui.equipTicket = nil, nil
			if ui.detail == "equip" then
				ui.detail = nil
			end
			ItemDetail.hide("equip")
		end
		redraw()
	end
	do
		local tx = 0
		for _, t in { { "gear", GW.gearTab }, { "gem", GW.tab } } do
			local item = Ui.tab(root, t[2], tx, 0, function()
				setPage(t[1])
			end)
			tabs[t[1]] = item
			tx += item.width + 12
		end
	end
	-- 룬 탭: 룬 판 위의 칸 11(2026-12-21 S815 — 왼쪽 다섯 · 가운데 큰 칸 · 오른쪽 다섯: 칸 번호는 그 차례)
	local gemCells = {}
	local K = Stage.ratio
	local panelX, panelW, panelH = EquipWindow.runePanel(w, K)
	Ui.part(runePage, "runePanel", panelX, 0, panelW, panelH)
	for i = 1, Gem.SLOTS do
		local at = RUNE_PANEL.sockets[i]
		local cell = ItemCell.socket(runePage, panelX + (at[1] + 0.5) * K, (at[2] + 0.5) * K, function(it)
			local now = os.clock()
			local twice = it ~= nil and gemClick.slot == i and now - gemClick.t < DOUBLE
			gemClick = { slot = if twice then 0 else i, t = now }
			if twice then
				ctx.send("Item", "gemOff", i) -- 두 번 누르기: 뺀다(가방의 첫 빈 칸으로)
				gemSel = nil
			elseif it then
				gemSel = i
				ui.detail = "equip"
			else
				gemSel = nil
			end
			redraw()
		end, K, i == RUNE_PANEL.big)
		local rc = (cell.hit :: any).MouseButton2Click
		if rc then
			rc:Connect(function()
				if cell.item and not GearPick.active() and not GearPick.rightEaten() then
					ctx.send("Item", "gemOff", i)
					gemSel = nil
					redraw()
				end
			end)
		end
		gemCells[i] = cell
	end
	local gly = panelH + 6
	Ui.line(runePage, 0, gly, w)
	local gemHead = Ui.text(runePage, GW.head, 0, gly + 6, w, { color = C.dim })
	local gemPower = Ui.text(runePage, "", 0, gly + 6, w, { color = C.gold, align = "right" })
	local gemRows = {}
	local listY = gly + 22
	local room = math.max(1, math.floor((h - TAB_H - listY) / EquipWindow.GEM_LINE)) -- (줄이 창의 높이 안 — 넘치면 마지막 줄이 「…」)
	local SLOT_W = EquipWindow.GEM_SLOT_W
	for i = 1, math.min(room, Gem.SLOTS + 1) do
		local y = listY + (i - 1) * EquipWindow.GEM_LINE
		-- 칸 번호(흐리게)와 효과를 따로 쓴다 — 한 글로 붙이면 번역이 「{스킬} 피해」의 스킬 자리에 칸 번호까지 넣었다(태국어 「ดาเมจ ช่อง 1 …」)
		gemRows[i] = { slot = Ui.text(runePage, "", 0, y, SLOT_W - 4, { color = C.dim }), text = Ui.text(runePage, "", SLOT_W, y, w - SLOT_W, {}), wide = Ui.text(runePage, "", 0, y, w, { color = C.dim }) }
	end
	local gemNone = Ui.text(runePage, GW.none, 0, listY, w, { color = C.dim, lines = 3 })

	-- 고른 부위의 상세 판(창 옆)
	local function gemDetail(bag, me)
		local v = if gemSel and bag.gems then bag.gems[gemSel] else nil
		if not v then
			gemSel = nil
			if ui.detail == "equip" then
				ui.detail = nil
			end
			ItemDetail.hide("equip")
			return
		end
		local at = gemSel
		ItemDetail.show("equip", {
			key = table.concat({ "gemOn", at, v.id, v.lv, tostring(v.g), tostring(v.who), tostring(v.on), me.class }, "|"),
			info = ItemInfo.gem(v, me, true, not v.on),
			item = v,
			buttons = { { text = GW.unequip, main = true, onClick = function()
				ctx.send("Item", "gemOff", at)
				gemSel = nil
				redraw()
			end } },
			onClose = function()
				gemSel = nil
				redraw()
			end,
		})
	end

	local function detail(bag, me)
		if ui.detail ~= "equip" then
			selected = nil -- 다른 창에서 골랐다
			gemSel = nil
		end
		if page == "gem" then
			gemDetail(bag, me)
			return
		end
		local it = if selected then bag.equip[selected] else nil
		if not it then
			selected = nil
			if ui.detail == "equip" then
				ui.detail = nil -- 고른 것이 없다: 주인 표시를 푼다(2026-11-14)
			end
			-- 마우스를 올린 부위: 정보만(단추 없음)
			local pin = ItemDetail.pinned()
			local pe = if peek and ui.detail == nil and (pin == nil or pin == "equip") then bag.equip[peek] else nil
			if pe then
				local BagWindow = require(script.Parent.bagWindow)
				ItemDetail.show("equip", {
					peek = true,
					key = table.concat({ "peek", "equip", pe.id, pe.q, pe.star, me.level, BagWindow.exKey(pe) }, "|"),
					info = ItemInfo.gear(pe, { level = me.level, class = me.class, spec = me.spec, equip = bag.equip }, nil, true),
					item = pe,
					buttons = {},
					onClose = function()
						peek = nil
						ItemDetail.hide("equip")
					end,
				})
				return
			end
			peek = nil
			ItemDetail.hide("equip")
			return
		end
		peek = nil
		local slotId = selected
		local buttons = { { text = WORDS.unequip, main = true, onClick = function()
			ctx.send("Item", "unequip", slotId)
			selected = nil
			redraw()
		end } }
		if ui.service == "forge" then
			table.insert(buttons, { text = WORDS.toForge, onClick = function()
				ctx.toForge(it.id)
			end })
		end
		-- 윤슬 조각(2026-11-07 — 낀 장비의 추가 옵션도 다시 굴린다): 「옵션 재설정」은 한 번 묻는다 · 「확률 보기」
		local BagWindow = require(script.Parent.bagWindow)
		local askReroll = ui.equipAsk == it.id
		local askTicket = ui.equipTicket == it.id -- 17성 강화권을 쓸지 묻는 중(2026-11-24)
		local ticket = BagWindow.ticketOf(bag, it)
		local spec = {
			key = table.concat({ "equip", it.id, it.q, it.star, tostring(it.broken), me.level, ui.service or "-", BagWindow.exKey(it), Bag.countUse(bag, BagWindow.TOOL or ""), tostring(askReroll), tostring(askTicket), tostring(ticket ~= nil) }, "|"),
			info = ItemInfo.gear(it, { level = me.level, class = me.class, spec = me.spec, equip = bag.equip }, nil, true),
			item = it,
			buttons = buttons,
			onClose = function()
				selected = nil
				ui.equipAsk = nil
				ui.equipTicket = nil
				redraw()
			end,
		}
		if askTicket and ticket then
			spec.ask = ItemDetail.ask("starTicket", nil, 1, 1, {
				yes = function()
					ctx.send("Item", "starTicket", it.id)
					ui.equipTicket = nil
					redraw()
				end,
				no = function()
					ui.equipTicket = nil
					redraw()
				end,
			})
		elseif askReroll then
			spec.ask = ItemDetail.ask("reroll", nil, 1, 1, {
				yes = function()
					ctx.send("Item", "reroll", it.id)
					ui.equipAsk = nil
					redraw()
				end,
				no = function()
					ui.equipAsk = nil
					redraw()
				end,
			})
		else
			BagWindow.rerollButtons(bag, it, function(text, onClick)
				table.insert(buttons, { text = text, onClick = onClick })
			end, function()
				ui.equipAsk = it.id
				redraw()
			end)
			BagWindow.ticketButton(bag, it, function(text, onClick)
				table.insert(buttons, { text = text, onClick = onClick })
			end, function()
				ui.equipTicket = it.id
				redraw()
			end)
		end
		ItemDetail.show("equip", spec) -- (info의 equip = 세트 효과의 낀 수 — 2026-11-05)
	end

	function view.refresh()
		local bag, me = ctx.bag(), ctx.me()
		if not bag or not me then
			return
		end
		detail(bag, me)
		tabs.gear:setOn(page == "gear")
		tabs.gem:setOn(page == "gem")
		body.Visible = page == "gear"
		runePage.Visible = page == "gem"
		if page == "gem" then
			-- 룬 탭: 칸 · 「룬 효과」 줄(낀 칸의 차례 — 적용 안 되는 것은 흐리게 「· 적용 안 됨」) · 룬 전투력
			local gems = bag.gems or {}
			local n, anyOff = 0, false
			for i, cell in gemCells do
				local v = gems[i]
				cell:set(if v then v else nil, { selected = i == gemSel })
				if v then
					n += 1
					local row = gemRows[n]
					if row then
						row.slot:set(Format.fill(GW.slotN, { n = i }))
						row.text:set(if v.on then Gem.effectText(v) else Gem.effectText(v) .. " · " .. GW.off)
						row.text:color(if v.on then C.accent else C.dim)
						row.wide:set("")
						anyOff = anyOff or not v.on
					end
				end
			end
			if anyOff and gemRows[n + 1] then
				n += 1
				gemRows[n].slot:set("")
				gemRows[n].text:set("")
				gemRows[n].wide:set(GW.same)
			end
			for i = n + 1, #gemRows do
				gemRows[i].slot:set("")
				gemRows[i].text:set("")
				gemRows[i].wide:set("")
			end
			gemNone:show(n == 0)
			gemHead:set(GW.head)
			gemPower:set(Format.fill(GW.power, { p = EquipWindow.gemPct(bag.gemK) }))
			return
		end
		for id, row in rows do
			local it = bag.equip[id]
			row.cell:set(it, { selected = id == selected })
			if row.text then
				if it then
					row.text:set(if it.star > 0 then ("Lv.%d ★%d"):format(it.stage, it.star) else ("Lv.%d"):format(it.stage)) -- 별(2026-10-15 — 「+n」에서)
					row.text:color(ItemCell.color(it))
				else
					row.text:set(row.slot.name)
					row.text:color(C.dim)
				end
			end
		end
		local values = Sheet.values(me)
		for id, cell in sheet do
			cell.value:set(values[id] or "")
			cell.label:limit(Sheet.labelW(cell.w, (cell.value:size()))) -- (이름은 값의 왼쪽까지만 — 2026-12-14 S756)
			local tone = Sheet.tone(me.class, id)
			if tone then
				cell.label:color(TONE[tone])
			end
		end
	end

	function view.destroy()
		ItemDetail.hide("equip")
		if ui.detail == "equip" then
			ui.detail = nil
		end
	end
	return view
end

return EquipWindow
