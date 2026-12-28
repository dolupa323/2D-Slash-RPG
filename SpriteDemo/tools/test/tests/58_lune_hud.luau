-- 「달의 계승자」 — 늘 보이는 화면(client/lune/hud.luau)을 화면 없이 실제로 돌려 본다(2026-10-18).
--  까닭: 같은 날 넣은 설명 판(버프 · 경험치 줄 · 퀵슬롯 칸)에서 아래쪽에 선언한 지역 변수(TIP)를 위쪽 함수가 써서, 마우스를 올릴 때마다 오류가 나고 판이 쌓이는 버그가 있었다
--  (컴파일 · 다른 검사는 지나갔다 — 화면 모듈은 GUI가 있어야 해서 돌려 보지 않았다). 몬스터 그리기 검사(24)처럼 가짜 화면 틀 · UI 부품을 끼워 hud.luau는 진짜로 돌린다.
--  보는 것: 처음 짓기 · 내 상태 · 버프 줄과 그 설명(마우스 · 손가락) · 경험치 줄의 설명 · 퀵슬롯 칸 · 칸의 설명 · 다시 쓰기의 덮개와 끝난 순간의 반짝임 · 다 쓴 물약의 붉은 0 · 메뉴 단추의 점
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})

-- ---- 가짜 화면 틀 ----
local frames = {} -- 만든 틀들(이름으로 찾는다)
local function frame(name: string?, parent)
	local f = { Name = name or "Frame", Visible = true, Parent = parent, ZIndex = 1, BackgroundTransparency = 0, ImageTransparency = 0,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(10, 10), AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(10, 10) }
	function f:Destroy()
		self.destroyed = true
	end
	function f:FindFirstChild(n)
		return frame(n, self)
	end
	table.insert(frames, f)
	return f
end
local function alive(name: string): number
	local n = 0
	for _, f in frames do
		if f.Name == name and not f.destroyed then
			n += 1
		end
	end
	return n
end
local madeButtons = {} -- Ui.button으로 지은 단추(폰의 「해제하기」 — 2026-12-05)
local COLOR = setmetatable({}, { __index = function(_, k) return k end }) -- 색은 이름 그대로(붉은 0을 「red」로 본다)
local M = { small = 10, body = 12, pic = 18, button = 24, key = 12 }
local function textItem(parent, text, x, y, w, opts)
	local item = { value = text, x = x, y = y, w = w, shown = true, tint = opts and opts.color, frame = frame("Text", parent) }
	item.label = { SetMaxWidth = function() end, Frame = frame("Label", parent) }
	function item.set(_, v) item.value = v end
	function item.color(_, c) item.tint = c end
	function item.move(_, nx, ny) item.x, item.y = nx, ny end
	function item.show(_, on) item.shown = on end
	function item.size() return pixelText.Measure(item.value, (opts and opts.font) or "small"), 10 end
	return item
end
MOCK("Client/lune/stage", {
	ui = frame("StageUi"),
	uiW = 960,
	uiH = 540,
	buffDrop = 0, -- (버프가 두 줄이면 내려온 만큼 — 2026-12-29 S884 · 진짜 화면은 시험 345)
	uiScale = 1,
	group = function(parent, name) return frame(name, parent) end,
	placeRect = function(parent, name, r) local f = frame(name, parent) if r then f.Position, f.Size = UDim2.fromOffset(r.x, r.y), UDim2.fromOffset(r.w, r.h) end return f end,
	atPosition = function(_, x, y) return UDim2.fromOffset(x, y) end,
	move = function(frame, _, x, y) frame.Position = UDim2.fromOffset(x, y) end, -- (진짜 Stage.move — 2026-11-12)
	onResize = function() end,
})
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	M = M,
	text = textItem,
	box = function(parent, x, y, w, h, color, alpha) local f = frame("Box", parent) f.BackgroundColor3 = color f.BackgroundTransparency = alpha or 0 return f end,
	pic = function(parent, name) local f = frame("Pic", parent) f.pic = name return f end,
	setPic = function(f, name) f.pic = name end,
	measure = function(text) return (pixelText.Measure(text, "small")) end,
	group = function(parent, x, y, w, h, name) local f = frame(name, parent) f.Position = UDim2.fromOffset(x, y) return f end,
	part = function(parent, name) return frame(name, parent) end,
	slot = function(parent) local s = { frame = frame("Slot", parent), on = false } function s.setOn(_, on) s.on = on end return s end,
	bar = function(parent) local b = { frame = frame("Bar", parent), fill = frame("Fill", parent), ratio = 0 } function b.set(_, r) b.ratio = r end return b end,
	keycap = function(parent, text) local k = { value = text or "", frame = frame("Key", parent) } function k.set(_, v) k.value = v end function k.color() end return k end,
	button = function(parent, label, x, y, w, fn) local b = { frame = frame("Button", parent), label = label, click = fn } function b.setEnabled() end function b.setText() end table.insert(madeButtons, b) return b end,
	hit = function(f) return { Activated = { Connect = function(_, fn) f.click = fn end }, MouseEnter = { Connect = function(_, fn) f.enter = fn end }, MouseLeave = { Connect = function(_, fn) f.leave = fn end } } end,
	onTap = function(hit, fn) hit.Activated:Connect(fn) end, -- (누르면 하는 일 — 디버그 AI의 손가락도 같은 것을 부른다: 2026-12-14 S746)
})
local lastInput: any = Enum.UserInputType.MouseMovement
SERVICE("UserInputService", { GetLastInputType = function() return lastInput end, GetMouseLocation = function() return Vector2.new(5, 5) end })
SERVICE("GuiService", { GetGuiInset = function() return Vector2.new(0, 0) end })
SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end } })

local Hud = req("Client/lune/hud")
Hud.init()
local function button(name: string, nth: number?): any
	local k = 0
	for _, inst in CREATED do
		if inst.ClassName == "TextButton" and inst.Name == name and not inst.destroyed and not (inst.Parent and inst.Parent.destroyed) then
			k += 1
			if k == (nth or 1) then
				return inst
			end
		end
	end
	return nil
end

-- ---- 내 상태 · 경험치 줄의 설명 ----
Hud.setSelf({ level = 12, hp = 100, maxHp = 200, xp = 483, need = 1120, ap = 0, sp = 0 })
local xpOver = button("XpOver")
expect(xpOver ~= nil, "경험치 줄 위에 누르는 자리")
xpOver.MouseEnter:Fire()
expect(Hud.xpTip ~= nil and alive("XpTip") == 1, "마우스를 올리면 경험치 설명")
local t = Hud.xpTipText(483, 1120, 12)
expect(t.lines[1] == "483 / 1,120 (43.12%)" and t.lines[2] == "다음 레벨까지 637", "경험치 설명의 글 — " .. t.lines[1] .. " / " .. t.lines[2])
Hud.setSelf({ level = 12, hp = 100, maxHp = 200, xp = 500, need = 1120, ap = 0, sp = 0 })
expect(alive("XpTip") == 1, "떠 있는 동안 경험치가 오르면 새 판 하나로(쌓이지 않는다)")
xpOver.MouseLeave:Fire()
expect(Hud.xpTip == nil and alive("XpTip") == 0, "벗어나면 닫힌다")

-- ---- 버프 줄과 그 설명 ----
local tipOf = function(title) return { kind = "sub", title = title, tag = "", lines = { "효과 한 줄", "남은 시간 12초" } } end
Hud.setBuffs({ { pic = "skill_ax_breath", text = "12", tip = tipOf("전투 호흡") }, { pic = "buff_death", text = "12분", tip = { kind = "none", title = "약해짐", tag = "", lines = { "쓰러진 벌칙", "남은 시간 12분", "달빛 부적" } } } })
local over1 = button("Over", 1)
expect(over1 ~= nil and button("Over", 2) ~= nil, "버프 그림마다 누르는 자리")
over1.MouseEnter:Fire()
expect(Hud.tipAt == 1 and alive("BuffTip") == 1, "마우스를 올리면 그 버프의 설명")
over1.MouseEnter:Fire()
expect(alive("BuffTip") == 1, "다시 올려도 판은 하나")
over1.MouseLeave:Fire()
expect(Hud.tipAt == nil and alive("BuffTip") == 0, "벗어나면 닫힌다")
-- 손가락: 누를 때 MouseEnter도 오지만 그것으로 열지 않는다 — 톡 = 열기 · 한 번 더 = 닫기
lastInput = Enum.UserInputType.Touch
local over2 = button("Over", 2)
over2.MouseEnter:Fire()
expect(Hud.tipAt == nil, "손가락의 MouseEnter로는 열지 않는다")
over2.Activated:Fire({ UserInputType = Enum.UserInputType.Touch })
expect(Hud.tipAt == 2 and alive("BuffTip") == 1, "톡 하면 연다")
-- 1초마다 칸을 다시 지어도(남은 시간이 바뀜) 손가락으로 연 설명은 이어서 뜬다
Hud.setBuffs({ { pic = "skill_ax_breath", text = "11", tip = tipOf("전투 호흡") }, { pic = "buff_death", text = "11분", tip = { kind = "none", title = "약해짐", tag = "", lines = { "쓰러진 벌칙", "남은 시간 11분" } } } })
expect(Hud.tipAt == 2 and alive("BuffTip") == 1, "칸을 다시 지어도 설명이 이어진다(하나)")
button("Over", 2).Activated:Fire({ UserInputType = Enum.UserInputType.Touch })
expect(Hud.tipAt == nil and alive("BuffTip") == 0, "한 번 더 톡 하면 닫는다")
lastInput = Enum.UserInputType.MouseMovement
-- 오른쪽 클릭 = 그 버프를 푼다(2026-12-05 사용자 "버프나 리퍼 소환수 이런거 마우스 우클릭으로 우측상단애있는 버프아이콘누르면 해제되게해야해"):
--  off가 있는 칸(스킬의 버프 · 리퍼의 소환수 · 켜 둔 사출기 — boot의 paintBuffs)만 · 약해짐 같은 칸은 그대로
do
	local offed = {}
	Hud.setBuffs({ { pic = "skill_ax_breath", text = "10", tip = tipOf("전투 호흡"), off = function() table.insert(offed, "ax_breath") end }, { pic = "buff_death", text = "10분", tip = { kind = "none", title = "약해짐", tag = "", lines = { "쓰러진 벌칙" } } } })
	button("Over", 1).MouseEnter:Fire()
	local right = (button("Over", 1) :: any).MouseButton2Click
	if right and right.Fire then
		right:Fire()
	else
		Hud.buffOff(1)
	end
	eq(table.concat(offed, ","), "ax_breath", "스킬 버프의 칸을 오른쪽 클릭하면 푼다")
	expect(Hud.tipAt == nil, "풀 때 설명은 닫는다")
	eq(Hud.buffOff(2), false, "off가 없는 칸(약해짐)은 풀리지 않는다")
	eq(#offed, 1, "약해짐은 그대로")
	-- 폰(2026-12-05 — 오른쪽 클릭이 없다): 톡 해서 연 설명의 바로 아래에 「해제하기」 · 1초마다 칸을 다시 지어도 단추는 그대로(누르는 사이에 사라지지 않게)
	local UIDATA = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local list = function(t) return { { pic = "skill_ax_breath", text = t, tip = tipOf("전투 호흡"), off = function() table.insert(offed, "ax_breath") end }, { pic = "buff_death", text = "9분", tip = { kind = "none", title = "약해짐", tag = "", lines = { "쓰러진 벌칙" } } } } end
	lastInput = Enum.UserInputType.Touch
	Hud.setBuffs(list("9"))
	button("Over", 1).Activated:Fire({ UserInputType = Enum.UserInputType.Touch })
	expect(Hud.tipAt == 1 and alive("BuffOffBtn") == 1, "톡 하면 설명과 함께 「해제하기」 단추")
	local btn = madeButtons[#madeButtons]
	eq(btn and btn.label, UIDATA.buffTip.offBtn, "단추의 글 = 「해제하기」")
	local made = #madeButtons
	Hud.setBuffs(list("8"))
	expect(Hud.tipAt == 1 and alive("BuffOffBtn") == 1 and #madeButtons == made, "1초 뒤 칸을 다시 지어도 단추는 새로 짓지 않는다(하나)")
	btn.click()
	eq(#offed, 2, "「해제하기」를 누르면 푼다")
	expect(Hud.tipAt == nil and alive("BuffOffBtn") == 0, "풀면 설명과 단추가 닫힌다")
	button("Over", 2).Activated:Fire({ UserInputType = Enum.UserInputType.Touch })
	expect(Hud.tipAt == 2 and alive("BuffOffBtn") == 0, "풀 수 없는 칸(약해짐)에는 단추가 없다")
	button("Over", 2).Activated:Fire({ UserInputType = Enum.UserInputType.Touch })
	lastInput = Enum.UserInputType.MouseMovement
	Hud.setBuffs(list("7"))
	button("Over", 1).MouseEnter:Fire()
	expect(Hud.tipAt == 1 and alive("BuffOffBtn") == 0, "마우스로 연 설명에는 단추가 없다(오른쪽 클릭)")
	button("Over", 1).MouseLeave:Fire()
end

-- ---- 퀵슬롯: 칸 · 칸의 설명 · 다시 쓰기 ----
Hud.countOf = function(id) return if id == "potion1" then 0 else 5 end
Hud.setSlots({ { what = "potion1", key = "LeftControl" }, { what = "ax_slam", key = "Q" } })
local potion = Hud.slots[1]
expect(potion.count.value == "0" and potion.count.tint == "red", "다 쓴 물약은 붉은 0")
Hud.countOf = function() return 7 end
Hud.setCounts()
expect(potion.count.value == "7" and potion.count.tint == "text", "다시 생기면 흰 숫자")
Hud.slotTipOf = function(what) return { kind = "sub", title = what, tag = "사냥기 · Lv.3", lines = { "설명", "효과" } } end
local hit2 = button("Hit", 2)
expect(hit2 ~= nil, "칸마다 누르는 자리")
for _ = 1, 3 do
	hit2.MouseEnter:Fire()
end
expect(Hud.slotTipAt == 2 and alive("SlotTip") == 1, "칸에 마우스를 올리면 설명 하나(여러 번 올려도 쌓이지 않는다)")
hit2.MouseLeave:Fire()
expect(Hud.slotTipAt == nil and alive("SlotTip") == 0, "벗어나면 닫힌다")
Hud.showSlotTip(3)
expect(alive("SlotTip") == 0, "빈 칸에는 설명이 없다")
Hud.setCooldown("ax_slam", 3, 5)
local skill = Hud.slots[2]
expect(skill.veil.Visible == true and skill.wait.value == "3", "다시 쓰기의 덮개와 남은 초")
Hud.setCooldown("ax_slam", 0, 5)
expect(skill.veil.Visible == false and skill.readyT > 0, "다시 쓰기가 끝나면 반짝임이 시작된다")
Hud.step(0.1)
expect(skill.ready.Visible == true and skill.ready.BackgroundTransparency < 1, "반짝이는 동안 하얀 덮개가 보인다")
Hud.step(1)
expect(skill.ready.Visible == false, "곧 사라진다")
-- 칸 둘레를 도는 띠(2026-11-25 — 무니: 지금 모드가 아닌 쪽 얼굴의 다시 쓰기): 남은 만큼 위 가운데에서 시계 방향 · 끝나면 사라진다 · 다른 스킬이 놓이면 지운다
do
	local mint = Color3.fromRGB(80, 220, 190)
	Hud.setRing("ax_slam", 5, 5, mint)
	local lit = 0
	for _, e in skill.ring or {} do
		if e.Visible then
			lit += 1
			expect(e.BackgroundColor3 == mint, "ring: the colour given")
		end
	end
	eq(lit, 5, "ring: full time = all five pieces of the border")
	Hud.setRing("ax_slam", 1.25, 5, mint)
	lit = 0
	for _, e in skill.ring do
		lit += if e.Visible then 1 else 0
	end
	expect(lit == 2, "ring: a quarter left = top-right half + part of the right side (" .. lit .. ")")
	Hud.setRing("ax_slam", 0, 5, mint)
	lit = 0
	for _, e in skill.ring do
		lit += if e.Visible then 1 else 0
	end
	eq(lit, 0, "ring: gone when the cooldown is over")
	Hud.setRing("no_such_skill", 3, 5, mint) -- (칸에 없는 스킬 — 아무 일도 없다)
end

-- ---- 메뉴 단추의 점: 단추를 다시 지어도 남는다 ----
local menu = { { id = "bag", name = "가방" }, { id = "auction", name = "경매장" }, { id = "more", name = "메뉴" } }
Hud.setMenu(menu, function() end)
Hud.markMenu("bag", true)
Hud.setMenu(menu, function() end)
expect(Hud.menu.bag.dot.Visible == true and Hud.menu.auction.dot.Visible ~= true, "가방의 점이 단추를 다시 지은 뒤에도 남는다")
Hud.markMenu("bag", false)
Hud.setMenu(menu, function() end)
expect(Hud.menu.bag.dot.Visible ~= true, "끈 점은 다시 지어도 꺼져 있다")
-- ---- 메뉴 단추의 단축키(2026-11-13 — PC: 마우스를 올리면 칸 위에 키 딱지 · 벗어나면 숨김 · 손가락은 아니다 · 키가 없는 「메뉴」는 없다) ----
do
	local km = { { id = "bag", name = "가방", key = "I" }, { id = "auction", name = "경매장", key = "" }, { id = "more", name = "메뉴", key = "" } }
	Hud.setMenu(km, function() end)
	local bagItem = Hud.menu.bag
	expect(bagItem.keyHint ~= nil and bagItem.keyHint.value == "I", "가방 단추에 키 딱지 「I」")
	expect(bagItem.keyHint.frame.Visible == false, "처음에는 숨어 있다(10-08 개편의 이름표 그대로)")
	expect(Hud.menu.auction.keyHint == nil and Hud.menu.more.keyHint == nil, "키가 없는 단추에는 딱지가 없다")
	bagItem.frame.enter()
	expect(bagItem.keyHint.frame.Visible == true, "마우스를 올리면 키 딱지가 보인다")
	bagItem.frame.leave()
	expect(bagItem.keyHint.frame.Visible == false, "벗어나면 숨는다")
	lastInput = Enum.UserInputType.Touch
	bagItem.frame.enter()
	expect(bagItem.keyHint.frame.Visible == false, "손가락이면 보이지 않는다")
	lastInput = Enum.UserInputType.MouseMovement
end

-- ---- 왼쪽 아이콘 줄(2026-11-27 사용자 — 메이플 화면 사진과 함께 "좌측에 이벤트, 출석체크, 퀘스트창 이런거가 직관적으로 접근할수있는게 보여버려 메뉴로 접근하는건 별도고") ----
--  (2026-11-26의 「이벤트」 단추가 이 줄의 첫 칸이 됐다)
do
	local UIG = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local SD = UIG.side
	expect(SD ~= nil and #SD.items == 5 and SD.items[1] == "event", "줄의 칸 다섯(이벤트 · 출석 · 퀘스트 · 스케줄러 · 업적)")
	expect(Hud.sideRoot ~= nil and Hud.side ~= nil, "왼쪽 아이콘 줄이 지어진다")
	for _, id in SD.items do
		local it = Hud.side[id]
		expect(it ~= nil and it.frame ~= nil and it.dot ~= nil, "칸이 있다 " .. id)
		local pic = nil
		for _, f in frames do
			if f.Parent == it.frame and f.pic then
				pic = f.pic
			end
		end
		eq(pic, UIG.menuIcon[id], "그 창의 그림(메뉴와 같은 그림) " .. id)
	end
	expect(Hud.eventRoot == Hud.side.event.frame and Hud.eventDot == Hud.side.event.dot, "이벤트 칸 = 예전 이벤트 단추의 이름")
	expect(Hud.side.event.frame.Visible == false, "열린 이벤트가 없으면 이벤트 칸은 안 보인다(처음)")
	eq(Hud.side.attend.frame.Position.Y.Offset, 0, "이벤트가 없으면 출석이 맨 위로 당겨진다")
	Hud.setEvent(true, false)
	expect(Hud.side.event.frame.Visible == true and Hud.side.event.dot.Visible == false, "열린 이벤트가 있으면 보인다 · 받을 것이 없으면 점 없음")
	eq(Hud.side.event.frame.Position.Y.Offset, 0, "이벤트가 맨 위")
	eq(Hud.side.attend.frame.Position.Y.Offset, SD.size + SD.gap, "그 아래 출석(그림 + 틈)")
	eq(Hud.side.achieve.frame.Position.Y.Offset, 4 * (SD.size + SD.gap), "맨 아래 업적")
	Hud.setEvent(true, true)
	expect(Hud.side.event.dot.Visible == true, "받을 것이 있으면 노란 점")
	Hud.setSide("attend", true, true)
	expect(Hud.side.attend.dot.Visible == true, "출석: 받을 칸이 있으면 노란 점")
	Hud.setSide("attend", true, false)
	Hud.setEvent(false, true)
	expect(Hud.side.event.frame.Visible == false and Hud.side.event.dot.Visible == false, "이벤트가 끝나면 숨는다")
	local opened = {}
	Hud.onSide = function(id)
		table.insert(opened, id)
	end
	Hud.side.quest.frame.click()
	Hud.side.attend.frame.click()
	eq(table.concat(opened, ","), "quest,attend", "누르면 그 창(boot의 Hud.onSide — 메뉴로 여는 것과 같은 창)")
	-- 이름(PC): 마우스를 올리면 보이고 떼면 숨는다
	Hud.side.quest.frame.enter()
	expect(Hud.side.quest.tip.label.Frame.Visible == true, "PC: 마우스를 올리면 그 창의 이름")
	Hud.side.quest.frame.leave()
	expect(Hud.side.quest.tip.label.Frame.Visible == false, "떼면 숨는다")
	-- 자리: PC · 폰 · 왼손 배치(가로)
	Hud.setTouch(true)
	eq(Hud.sideRoot.Position.X.Offset, UIG.hudTouch.side.x, "폰: 맨 왼쪽")
	eq(Hud.sideDir, "down", "폰: 위에서 아래로")
	Hud.setLeft(true)
	eq(Hud.sideRoot.Position.X.Offset, UIG.hudTouchLeft.side.x, "왼손 배치: 버프 줄 왼쪽")
	eq(Hud.sideDir, "left", "왼손 배치: 가로로(왼쪽 세로줄은 뒤집힌 손가락 단추)")
	expect(Hud.side.attend.frame.Position.Y.Offset == 0 and Hud.side.attend.frame.Position.X.Offset > Hud.side.quest.frame.Position.X.Offset, "가로: 오른쪽에서 왼쪽으로(출석이 퀘스트보다 오른쪽)")
	Hud.setLeft(false)
	Hud.setTouch(false)
	eq(Hud.sideDir, "down", "PC: 다시 위에서 아래로")
	eq(Hud.sideRoot.Position.X.Offset, UIG.hud.side.x, "PC: 맨 왼쪽")
	eq(Hud.sideRoot.Position.Y.Offset, UIG.hud.side.y, "PC: 맨 위(파티원 칸은 그 오른쪽)")
end
