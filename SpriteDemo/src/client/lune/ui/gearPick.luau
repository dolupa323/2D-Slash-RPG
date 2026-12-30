-- 장비에 쓰는 것을 먼저 들고 장비를 누른다(2026-12-16 S786 사용자 "윤슬조각 사용 ui가 메이플스토리 환생의 불꽃 사용처럼 되어야해 지금 장비누르고 옵션재설정 눌러서 하는게 직관적이지않아"):
--  가방의 「기타」 탭에서 윤슬 조각을 두 번 누르기 · 오른쪽 클릭 · 상세의 「사용」 → 드는 중(GearPick.tool) — 가방은 「장비」 탭으로 넘어가고 · 마우스 곁에 윤슬 조각 그림이 따라오고(PC) ·
--  상세 판에 「옵션을 재설정할 장비를 누르세요」와 「취소」 → 가방의 장비 · 장착한 장비(장비 창)를 누르면 그 장비의 옵션 재설정 창(cubeWindow)이 열린다(드는 것은 끝난다).
--  그만두기: 「취소」 · 오른쪽 클릭(어디서든 — 그 클릭은 칸의 일을 하지 않는다: rightEaten) · Esc(boot의 escAll — 창은 닫지 않는다) · 가방 창을 닫기 · 다른 탭.
--  낱말은 공방 items.js EXTRA.words(pickHint · pickNote)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Items = require(lune.sim.items)
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)

local GearPick = {}
GearPick.tool = nil :: string? -- 들고 있는 것(윤슬 조각의 이름표) — 없으면 nil
GearPick.SIZE = 20 -- 마우스 곁 그림의 크기(UI 점)
GearPick.GAP = 6 -- 마우스 끝에서 오른쪽 아래로 떨어진 거리(그림이 누르는 자리를 가리지 않게)
GearPick.RIGHT_EAT = 0.6 -- 오른쪽 클릭으로 그만둔 뒤 이만큼(초) 칸의 오른쪽 클릭(장착 · 사용 · 해제)을 받지 않는다 — 누를 때 그만두고, 뗄 때 칸이 받기 때문
GearPick.rightAt = -99 -- 오른쪽 클릭으로 그만둔 때(os.clock)

local cursor: Frame? = nil
local conns = {}
local listeners = {} -- 들기 · 그만두기를 듣는 것(가방 창이 다시 그린다)

local function changed()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

-- 바뀌면 부른다(창이 다시 그린다). 돌려주는 것 = 그만 듣는 함수
function GearPick.listen(fn: () -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

function GearPick.active(): boolean
	return GearPick.tool ~= nil
end

-- 방금 오른쪽 클릭으로 그만두었나(그 클릭을 뗄 때 칸이 받는 오른쪽 클릭은 버린다)
function GearPick.rightEaten(): boolean
	return os.clock() - GearPick.rightAt < GearPick.RIGHT_EAT
end

local function dropCursor()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	if cursor then
		cursor:Destroy()
		cursor = nil
	end
end

local function place(at: Vector2)
	if not cursor or not Stage.ui then
		return
	end
	local origin = Stage.ui.AbsolutePosition
	local s = Stage.uiScale or 1
	cursor.Position = UDim2.fromOffset(math.floor((at.X - origin.X) / s + GearPick.GAP + 0.5), math.floor((at.Y - origin.Y) / s + GearPick.GAP + 0.5))
end

-- 든다(tool = 그것의 이름표). 마우스(PC)면 곁에 그림이 따라온다
function GearPick.start(tool: string)
	dropCursor()
	GearPick.tool = tool
	local def = Items.goods(tool)
	local touch = UIS:GetLastInputType() == Enum.UserInputType.Touch
	if Stage.ui and def and def.icon and not touch then
		local g = Ui.group(Stage.ui, 0, 0, GearPick.SIZE, GearPick.SIZE, "GearPickCursor")
		g.ZIndex = 400
		Ui.worldIcon(g, def.icon, 0, 0, GearPick.SIZE).ZIndex = 2 -- (끌기 그림과 같다 — ui/quickEdit.luau DragGhost)
		cursor = g
		if UIS.GetMouseLocation then
			place(UIS:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()) -- (GetMouseLocation은 Roblox 단추 띠까지 센다 — 2026-12-31 S922)
		end
		if UIS.InputChanged then
			table.insert(conns, UIS.InputChanged:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseMovement then
					place(Vector2.new(input.Position.X, input.Position.Y))
				end
			end))
		end
	end
	if UIS.InputBegan then
		table.insert(conns, UIS.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				GearPick.rightAt = os.clock()
				GearPick.stop()
			end
		end))
	end
	changed()
end

-- 그만둔다(들고 있지 않으면 아무것도 하지 않는다)
function GearPick.stop()
	if GearPick.tool == nil then
		return
	end
	GearPick.tool = nil
	dropCursor()
	changed()
end

-- 장비를 눌렀다: 들고 있으면 그만두고 그 장비의 옵션 재설정 창을 연다 → true. 들고 있지 않거나 장비가 아니면 false(들고 있는 채)
--  (부서진 장비도 연다 — 창이 「재설정」을 끄고 까닭을 보인다: cubeWindow canRoll)
function GearPick.take(it, open: (string, any) -> ()): boolean
	if GearPick.tool == nil or typeof(it) ~= "table" or it.id == nil or it.slot == nil or it.slot == "gem" then -- (룬은 옵션 재설정이 없다 — S792)
		return false
	end
	GearPick.tool = nil
	dropCursor()
	open("cube", it.id)
	changed()
	return true
end

return GearPick
