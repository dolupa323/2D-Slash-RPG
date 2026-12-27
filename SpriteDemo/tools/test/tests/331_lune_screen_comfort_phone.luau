-- 불편 점검(2026-12-27 S868) — 폰 화면에서만 다른 것(시험 330의 짝)
--  ① 이벤트 창에서 배너를 누르면 뒤 창은 감춰지고, 새 창을 닫으면 다시 보인다 · 감춰진 창의 단추를 누르면 그 창이 나온다 ② 낮은 단추의 눌리는 영역이 넓다
--  ③ 싸우는 중에 빈 단추를 스쳐도 「단추 배치」로 들어가지 않는다 · 쉬는 때는 하나 고르면 바로 끝난다 ④ 글 속의 ↑는 「상호작용 단추」 · 문의 이름표에는 ↑가 없다
--  ⑤ 각성기는 단추가 있는 칸에 놓인다 ⑥ 싸우는 중의 손가락은 옆 사람의 창을 열지 않는다
local g = SCREEN_GAME({
	seed = 331,
	who = "salamander",
	before = function(rig)
		rig.touchMode(true)
		rig.resize(832, 419)
	end,
})
local rig, state, World, Windows, Input = g.rig, g.state, g.World, g.Windows, g.Input
local PT = g.creq("Client/modules/ui/pixelText")
local Touch = g.creq("Client/lune/touch")
local Quick = g.creq("ReplicatedStorage/shared/lune/ui/quick")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local Awaken = g.sreq("ReplicatedStorage/shared/lune/sim/awaken")
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.3)
end
local function holder(id: string)
	for _, d in g.ui():GetDescendants() do
		if d.Name == "Window_" .. id then
			return d
		end
	end
	return nil
end
rig.run(3)
World.jump(rig.player, "town")
rig.run(4)
closeAll()

-- ① 겹치는 창
Windows.open("event", nil, true)
rig.run(0.5)
Windows.open("winter", nil, true)
rig.run(0.5)
expect(Windows.isOpen("event") and Windows.isOpen("winter"), "두 창이 열려 있다")
expect(holder("winter").Visible == true and holder("event").Visible == false, "겹치는 뒤 창은 감춘다")
Windows.close("winter")
rig.run(0.3)
expect(holder("event").Visible == true, "새 창을 닫으면 다시 보인다")
Windows.open("winter", nil, true)
rig.run(0.3)
Windows.toggle("event")
rig.run(0.3)
expect(Windows.isOpen("event") and holder("event").Visible == true and not Windows.isOpen("winter"), "감춰진 창의 단추 = 그 창을 보여 준다")
closeAll()
Windows.open("bag", nil, true)
Windows.open("equip", nil, true)
rig.run(0.5)
expect(holder("bag").Visible == true and holder("equip").Visible == true, "겹치지 않는 두 창은 나란히")
closeAll()

-- ② 낮은 단추
Windows.open("auction", nil, true)
rig.run(0.8)
local low = 0
for _, b in rig.buttons() do
	if string.find(rig.fullName(b.t), "Filter.Cat_", 1, true) then
		low = math.max(low, b.h)
	end
end
expect(low >= 24, ("경매장 분류 단추의 눌리는 높이 %.0f점(그 전 18점)"):format(low))
closeAll()

-- ③ 빈 단추
do
	local empty = nil
	for _, i in Quick.TOUCH do
		if not state.touchSlots[i] and Touch.frameOf("slot", i) then
			empty = i
			break
		end
	end
	expect(empty ~= nil, "빈 단추가 있다")
	local f = Touch.frameOf("slot", empty)
	local x, y = f.AbsolutePosition.X + f.AbsoluteSize.X / 2, f.AbsolutePosition.Y + f.AbsoluteSize.Y / 2
	state.skillAt = state.clock
	rig.press(x, y)
	rig.run(0.3)
	expect(Touch.arranging ~= true, "방금 스킬을 썼으면 빈 단추를 스쳐도 배치로 들어가지 않는다")
	rig.run(4)
	closeAll() -- (들어온 날의 출석 · 카운트다운 창이 그사이 떴다)
	rig.press(x, y)
	rig.run(0.3)
	expect(Touch.arranging == true, "쉬는 때는 전처럼 놓을 것의 목록이 뜬다")
	for _, b in rig.buttons() do
		if string.find(rig.fullName(b.t), "TouchChooser", 1, true) and string.find(rig.fullName(b.t), "List", 1, true) then
			rig.press(b.x, b.y)
			break
		end
	end
	rig.run(0.5)
	expect(Touch.arranging ~= true, "하나 고르면 배치가 끝난다")
end

-- ④ 글 속의 ↑
eq(Input.upShow("문 앞에서 ↑ 키를 누르면 지나가요."), "문 앞에서 상호작용 단추를 누르면 지나가요.", "폰: 상호작용 단추")
eq(Input.upFix("↑ 룬 해방"), "룬 해방", "앞의 ↑는 뗀다")
do
	local arrows = 0
	for _, t in PT.Texts() do
		if string.sub(t, 1, #"↑ ") == "↑ " then
			arrows += 1
		end
	end
	eq(arrows, 0, "문 · 간이 포탈의 이름표에 ↑가 없다")
end

-- ⑤ 각성기
do
	local h = g.session().hero
	local id = Awaken.idOf(h.class)
	for _, slots in Hero.slotLists(h) do
		for i, what in slots do
			if what == id then
				slots[i] = false
			end
		end
	end
	h.skills[id] = 1
	Hero.slotAwaken(h)
	local at, page = Quick.find(h.tslots, id), 1
	for p, list in h.tpages or {} do
		if not at and Quick.find(list, id) then
			at, page = Quick.find(list, id), p + 1
		end
	end
	expect(at ~= nil and table.find(Quick.TOUCH, at) ~= nil, ("각성기가 단추가 있는 칸에 놓인다 — %s쪽 %s칸"):format(tostring(page), tostring(at)))
end

-- ⑥ 싸우는 중
state.skillAt = state.clock
expect(state.fighting() == true, "방금 스킬을 썼으면 싸우는 중")
rig.run(4)
expect(state.fighting() == false, "3초가 지나면 아니다")
for _, key in rig.order do
	expect(false, "화면 오류: " .. string.sub(tostring(key), 1, 300))
end
g.close()
