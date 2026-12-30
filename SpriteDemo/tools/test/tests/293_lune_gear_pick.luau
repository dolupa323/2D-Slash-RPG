-- 「달의 계승자」 — 윤슬 조각을 들고 장비를 누른다(2026-12-16 S786 — 메이플 환생의 불꽃처럼).
--  사용자: "윤슬조각 사용 ui가 메이플스토리 환생의 불꽃 사용처럼 되어야해 지금 장비누르고 옵션재설정 눌러서 하는게 직관적이지않아"
--  보는 것(화면 없이 가방 창 · 장비 창을 짓고 누른다 — client/lune/ui/gearPick.luau · bagWindow.luau · equipWindow.luau):
--   ① 소비 탭의 윤슬 조각(2026-12-16 S787 — 전에는 기타 탭): 상세의 「사용」 · 두 번 누르기 · 오른쪽 클릭 → 든다(장비 탭으로 · 상세 = 안내 두 줄 + 「취소」 · 마우스 곁 그림 · 손가락이면 그림 없음)
--   ② 든 채 가방의 장비를 누르면 그 장비의 옵션 재설정 창(cube) — 장착하지 않는다 · 빈 칸은 아무것도 하지 않는다 ③ 장비 창의 장착한 장비도(해제하지 않는다)
--   ④ 그만두기: 「취소」 · 상세의 닫기 · 오른쪽 클릭(그 클릭은 장착 · 해제를 하지 않는다 — 조금 뒤에는 전처럼) · 다른 탭 · 창 닫기 · 다 씀 · 다른 창이 상세를 가져감
--   ⑤ 안내 글이 상세 판에 든다(다섯 언어)
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local WORDS = req("ReplicatedStorage/shared/lune/data/ui.generated").words
local D = Items.data
local EW = Items.EXTRA.words
local TOOL = Items.EXTRA.reroll.id
eq(TOOL, "yunseul", "들고 쓰는 것 = 윤슬 조각")
expect(EW.pickHint == "옵션을 재설정할 장비를 누르세요" and typeof(EW.pickNote) == "string", "안내 글 두 줄이 있다")

local cells, madeTabs, shown, opened, groups = {}, {}, {}, {}, {}
local function frame(name)
	local f = { Name = name, Visible = true, children = {}, AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(100, 100), BackgroundColor3 = Color3.new(0, 0, 0), destroyed = false }
	function f:Destroy()
		f.destroyed = true
	end
	function f:SetAttribute() end
	return f
end
local any = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end })
local function text()
	local t = { frame = frame("Text") }
	function t.set() end
	function t.move() end
	function t.show() end
	function t.color() end
	function t.size() return 10, 10 end
	function t.limit() end
	return t
end
local function sig()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		local c = {}
		function c.Disconnect()
			local i = table.find(s.fns, fn)
			if i then
				table.remove(s.fns, i)
			end
		end
		return c
	end
	function s:Fire(...)
		for _, f in table.clone(self.fns) do
			f(...)
		end
	end
	return s
end
local began, moved = sig(), sig()
local lastInput = Enum.UserInputType.MouseMovement
SERVICE("UserInputService", { InputBegan = began, InputChanged = moved, GetLastInputType = function() return lastInput end, GetMouseLocation = function() return Vector2.new(100, 60) end })
SERVICE("GuiService", { GetGuiInset = function() return Vector2.new(0, 0) end })
local stageUi = frame("StageUi")
MOCK("Client/lune/stage", { ratio = 2.5, uiScale = 2, ui = stageUi })
MOCK("Client/lune/ui/ui", {
	COLOR = any,
	M = { small = 10, body = 12, button = 24, pic = 18 },
	measure = function(s) return #s * 4 end,
	box = function() return frame("Box") end,
	group = function(parent, _, _, _, _, name)
		local g = frame(name or "Group")
		g.parent = parent
		table.insert(groups, g)
		return g
	end,
	worldIcon = function(_, icon)
		local f = frame("Icon")
		f.icon = icon
		return f
	end,
	tab = function(_, name, _, _, fn)
		local t = { width = 40, click = fn, name = name, frame = frame("Tab") }
		function t.setOn() end
		table.insert(madeTabs, t)
		return t
	end,
	text = function()
		return text()
	end,
	button = function(_, label, _, _, _, fn)
		local b = { frame = frame("Button"), label = label, click = fn }
		function b.setEnabled() end
		function b.setText() end
		return b
	end,
	scroll = function(_, _, _, _, h, contentH, barW)
		local s = frame("Scroll")
		s.CanvasSize = UDim2.fromOffset(0, contentH)
		s.CanvasPosition = Vector2.new(0, 0)
		s.ScrollingEnabled = contentH > h
		s.ScrollBarThickness = barW
		return s
	end,
	line = function() return frame("Line") end,
	part = function() return frame("Part") end, -- (룬 판 — 2026-12-21 S815)
	smallIcon = function() return frame("Icon") end,
})
MOCK("Client/lune/ui/itemCell", {
	size = function() return 40 end,
	icon = function() return "x" end,
	color = function() return Color3.fromRGB(1, 2, 3) end,
	at = function() return nil end,
	over = function() return true end,
	new = function(parent, x, y, onClick)
		local c = { frame = frame("Cell"), parent = parent, x = x, y = y, onClick = onClick }
		c.hit = { InputBegan = { Connect = function(_, fn) c.began = fn end }, MouseEnter = { Connect = function(_, fn) c.enter = fn end }, MouseLeave = { Connect = function(_, fn) c.leave = fn end }, MouseButton2Click = { Connect = function(_, fn) c.right = fn end } }
		function c.set(_, item, o)
			c.item, c.o = item, o
		end
		table.insert(cells, c)
		return c
	end,
	socket = function(parent, x, y, onClick) -- (룬 칸 — 마름모 · 2026-12-21 S815: new와 같은 꼴)
		local c = { frame = frame("Cell"), parent = parent, x = x, y = y, onClick = onClick }
		c.hit = { InputBegan = { Connect = function(_, fn) c.began = fn end }, MouseEnter = { Connect = function(_, fn) c.enter = fn end }, MouseLeave = { Connect = function(_, fn) c.leave = fn end }, MouseButton2Click = { Connect = function(_, fn) c.right = fn end } }
		function c.set(_, item, o)
			c.item, c.o = item, o
		end
		table.insert(cells, c)
		return c
	end,
})
MOCK("Client/lune/ui/itemDetail", { show = function(_, spec) shown.spec = spec end, hide = function() shown.spec = nil end, pinned = function() return nil end })
MOCK("Client/lune/ui/windows", { refresh = function() end, open = function(name, arg) table.insert(opened, { name, arg }) end })
MOCK("Client/lune/ui/countBox", { open = function() return true end, hide = function() end, isOpen = function() return false end })
local GearPick = req("Client/lune/ui/gearPick")
local BagWindow = req("Client/lune/ui/bagWindow")
local EquipWindow = req("Client/lune/ui/equipWindow")

local hat = { id = 7, slot = "hat", stage = 1, q = 2, star = 0 }
local hat2 = { id = 8, slot = "hat", stage = 1, q = 2, star = 0 }
local worn = { id = 9, slot = "weapon", stage = 1, q = 2, star = 0 }
local bag = { size = 24, gear = { hat, hat2 }, use = { { item = TOOL, n = 5 }, { item = "potion1", n = 3 } }, etc = { { item = "mat_ore1", n = 3 } }, equip = { weapon = worn },
	store = { gear = {}, use = {}, etc = {} }, storeSize = 24, growCost = false, dust = 0, essence = 0 }
local me = { level = 10, money = 100, class = "riven" }
local sends, presses = {}, {}
local ui = {}
local ctx = {
	ui = ui,
	bag = function() return bag end,
	me = function() return me end,
	send = function(...) table.insert(sends, { ... }) end,
	quick = { dragging = function() return false end, press = function(id) table.insert(presses, id or false) end, pick = function() end },
}
local GEAR, USE = table.find(D.BAG.tabs, "장비"), table.find(D.BAG.tabs, "소비")
expect(GEAR ~= nil and USE ~= nil, "(준비) 가방의 「장비」 · 「소비」 탭")
local function btn(label)
	for _, b in (shown.spec and shown.spec.buttons) or {} do
		if b.text == label then
			return b
		end
	end
	return nil
end
local function picking(): boolean
	return shown.spec ~= nil and typeof(shown.spec.key) == "string" and string.sub(shown.spec.key, 1, 5) == "pick|"
end

local w, h = BagWindow.size()
local view = BagWindow.build(frame("Body"), ctx, w, h)
view.refresh()

-- ① 상세의 「사용」
madeTabs[USE].click()
view.refresh()
eq(cells[1].item and cells[1].item.item, TOOL, "(준비) 소비 탭 첫 칸 = 윤슬 조각")
cells[1].onClick(cells[1].item)
view.refresh()
local useB = btn(WORDS.use)
expect(useB ~= nil and useB.main == true and shown.spec.buttons[1] == useB, "소비 탭 윤슬 조각의 상세: 첫 단추 = 「사용」(큰 단추)")
expect(btn(WORDS.quick) == nil, "윤슬 조각에는 「퀵슬롯」 단추가 없다(들고 장비를 눌러야 쓰인다 — S787)")
cells[1].began({ UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(0, 0) })
expect(#presses == 1 and presses[1] == false, "윤슬 조각을 끌어도 퀵슬롯에 놓을 것으로 넘기지 않는다")
cells[2].onClick(cells[2].item)
view.refresh()
expect(shown.spec ~= nil and btn(WORDS.use) ~= nil and btn(WORDS.quick) ~= nil, "다른 소비 물건(물약)에는 「사용」 · 「퀵슬롯」이 그대로")
cells[2].began({ UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(0, 0) })
expect(#presses == 2 and presses[2] == "potion1", "물약은 끌면 퀵슬롯에 놓을 것으로 넘긴다")
cells[1].onClick(cells[1].item)
view.refresh()
btn(WORDS.use).onClick()
view.refresh()
expect(GearPick.active() and GearPick.tool == TOOL, "「사용」 → 윤슬 조각을 든다")
eq(cells[1].item, hat, "가방이 「장비」 탭으로 넘어간다")
expect(picking(), "상세 판 = 드는 중의 판")
local notes = shown.spec.info.notes
expect(notes[1][1] == EW.pickHint and notes[1][2] == "accent" and notes[2][1] == EW.pickNote and notes[2][2] == "dim", "안내 두 줄이 맨 위(「옵션을 재설정할 장비를 누르세요」 민트)")
expect(#shown.spec.buttons == 1 and shown.spec.buttons[1].text == WORDS.askNo, "단추는 「취소」 하나")
expect(shown.spec.item.item == TOOL and shown.spec.item.n == 5, "상세의 그림 = 윤슬 조각 · 가진 수 5")
local cur = groups[#groups]
expect(cur ~= nil and cur.Name == "GearPickCursor" and cur.parent == stageUi and not cur.destroyed, "마우스 곁에 윤슬 조각 그림")
expect(cur and cur.Position.X.Offset == math.floor(100 / 2 + GearPick.GAP + 0.5) and cur.Position.Y.Offset == math.floor(60 / 2 + GearPick.GAP + 0.5), "그림 = 마우스 오른쪽 아래 6점")
moved:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = Vector2.new(200, 80) })
expect(cur.Position.X.Offset == math.floor(200 / 2 + GearPick.GAP + 0.5) and cur.Position.Y.Offset == math.floor(80 / 2 + GearPick.GAP + 0.5), "그림이 마우스를 따라간다")
view.refresh()
view.refresh()
expect(GearPick.active() and picking(), "다시 그려도 든 채(가방을 새로 받아도)")

-- ② 든 채 가방의 장비를 누른다
cells[5].onClick(nil)
view.refresh()
expect(GearPick.active() and #opened == 0, "빈 칸을 누르면 아무것도 하지 않는다(든 채)")
cells[2].onClick(hat2)
view.refresh()
expect(#opened == 1 and opened[1][1] == "cube" and opened[1][2] == 8, "누른 장비(8번)의 옵션 재설정 창이 열린다")
expect(not GearPick.active() and cur.destroyed, "드는 것은 끝나고 마우스 곁 그림이 사라진다")
eq(#sends, 0, "장착하지 않는다")
cells[2].onClick(hat2)
view.refresh()
eq(#sends, 0, "곧바로 한 번 더 눌러도 두 번 누르기(장착)가 되지 않는다")

-- ① 두 번 누르기 · 오른쪽 클릭으로 든다
madeTabs[USE].click()
view.refresh()
cells[1].onClick(cells[1].item)
cells[1].onClick(cells[1].item)
view.refresh()
expect(GearPick.active() and cells[1].item == hat, "소비 탭 윤슬 조각을 두 번 누르면 든다(장비 탭으로)")

-- ④ 오른쪽 클릭으로 그만둔다 — 그 클릭은 장착하지 않는다
began:Fire({ UserInputType = Enum.UserInputType.MouseButton2 })
view.refresh()
expect(not GearPick.active() and not picking(), "오른쪽 클릭(누를 때)에 그만둔다")
cells[1].right()
eq(#sends, 0, "그 오른쪽 클릭을 뗄 때 칸이 받아도 장착하지 않는다")
clock.now += GearPick.RIGHT_EAT + 0.1
cells[1].right()
expect(#sends == 1 and sends[1][2] == "equip" and sends[1][3] == 7, "조금 뒤의 오른쪽 클릭은 전처럼 장착")
table.clear(sends)
madeTabs[USE].click()
view.refresh()
cells[1].right()
view.refresh()
expect(GearPick.active() and cells[1].item == hat, "소비 탭 윤슬 조각을 오른쪽 클릭하면 든다")
cells[1].right()
eq(#sends, 0, "든 채 장비를 오른쪽 클릭해도 장착하지 않는다")

-- ④ 「취소」 · 닫기
shown.spec.buttons[1].onClick()
view.refresh()
expect(not GearPick.active() and not picking(), "「취소」로 그만둔다")
view.startPick()
view.refresh()
shown.spec.onClose()
view.refresh()
expect(not GearPick.active(), "상세 판의 닫기로 그만둔다")
-- 다른 탭
view.startPick()
view.refresh()
madeTabs[GEAR + 1].click()
view.refresh()
expect(not GearPick.active(), "다른 탭을 누르면 그만둔다")
-- 다른 창이 상세 판을 가져갔다
view.startPick()
view.refresh()
ui.detail = "equip"
view.refresh()
expect(not GearPick.active(), "다른 창이 상세 판을 쓰면 그만둔다")
-- 다 썼다
view.startPick()
view.refresh()
local keep = bag.use[1]
bag.use[1] = false
view.refresh()
expect(not GearPick.active(), "윤슬 조각이 없어지면 그만둔다")
bag.use[1] = keep
-- 손가락: 그림 없이 든다
lastInput = Enum.UserInputType.Touch
local nGroups = #groups
view.startPick()
view.refresh()
expect(GearPick.active() and #groups == nGroups, "손가락(폰)이면 마우스 곁 그림이 없다")
lastInput = Enum.UserInputType.MouseMovement
-- 창을 닫는다
view.destroy()
expect(not GearPick.active(), "가방 창을 닫으면 그만둔다")

-- ③ 장비 창의 장착한 장비
local view2 = BagWindow.build(frame("Body"), ctx, w, h)
view2.refresh()
local first = #cells + 1
local ew, eh = EquipWindow.size()
local ev = EquipWindow.build(frame("Body"), ctx, ew, eh)
ev.refresh(me)
local wornCell = nil
for i = first, #cells do
	if cells[i].item == worn then
		wornCell = cells[i]
	end
end
expect(wornCell ~= nil, "(준비) 장비 창에 낀 무기의 칸")
table.clear(opened)
view2.startPick()
view2.refresh()
wornCell.onClick(worn)
expect(#opened == 1 and opened[1][1] == "cube" and opened[1][2] == 9 and not GearPick.active(), "장비 창의 낀 장비를 누르면 그 장비의 옵션 재설정 창")
eq(#sends, 0, "해제하지 않는다")
wornCell.onClick(worn)
eq(#sends, 0, "곧바로 한 번 더 눌러도 두 번 누르기(해제)가 되지 않는다")
view2.startPick()
view2.refresh()
began:Fire({ UserInputType = Enum.UserInputType.MouseButton2 })
wornCell.right()
expect(not GearPick.active() and #sends == 0, "장비 창: 오른쪽 클릭은 그만두기만(해제하지 않는다)")
clock.now += GearPick.RIGHT_EAT + 0.1
wornCell.right()
expect(#sends == 1 and sends[1][2] == "unequip", "조금 뒤의 오른쪽 클릭은 전처럼 해제")
view2.destroy()
ev.destroy()

-- ⑤ 안내 글이 상세 판에 든다(작은 글씨 · 판의 속 폭 · 알림 글의 줄 수 — 한국어가 아니면 한 줄 더: client/lune/ui/itemDetail.luau)
do
	local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	local pixelText = req("Client/ui/pixelText")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.RegisterMore("small", KIT.font.more.small, "")
	local inner, K = Layout.detailInner(), Layout.DETAIL
	for _, L in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(L)
		for _, k in { "pickHint", "pickNote" } do
			local s = Lang.t(EW[k])
			local lines = #string.split(pixelText.Wrap(s, inner, "small"), "\n")
			local max = K.noteLines + (if L == "ko" then 0 else 1)
			expect(lines <= max and (L == "ko" or not Lang.hasHangul(s)), ("[%s] 안내 글 %s이 상세 판에 든다(%d줄 / %d줄): %s"):format(L, k, lines, max, s))
		end
	end
	Lang.set("ko")
end
