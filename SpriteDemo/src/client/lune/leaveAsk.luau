-- 「캐릭터 선택」을 누르면 뜨는 물음 상자(2026-12-28 S881).
--  디스코드 제보 「캐릭터 선택」(sinoob): "캐릭터 선택을 2번 누르게 바뀌었는데 한번누르면 전체 창이 꺼지면서 다시 전체창 다시 켜서 눌러야해요" — 사용자 "확인해서 고쳐"
--  12-27 S868에 잘못 눌러 보스 · 던전에서 나가지는 일을 막으려고 「메뉴에서 8초 안에 한 번 더」로 바꿨는데, 메뉴는 고르면 닫히는 판이라 메뉴를 다시 열어야 했다
--  → 화면 가운데의 상자 하나: 「나가기」 · 「취소」. 상자 밖을 눌러도 닫힌다(말은 모두 이미 쓰던 것 — 다섯 언어)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local LeaveAsk = {}
LeaveAsk.W, LeaveAsk.H, LeaveAsk.PAD = 216, 92, 14
LeaveAsk.box = nil :: Frame?

function LeaveAsk.clear()
	if LeaveAsk.box then
		LeaveAsk.box:Destroy()
		LeaveAsk.box = nil
	end
end

function LeaveAsk.show(onLeave: () -> ())
	LeaveAsk.clear()
	local W, H, P = LeaveAsk.W, LeaveAsk.H, LeaveAsk.PAD
	local root = Ui.group(Stage.ui, 0, 0, 0, 0, "LeaveAsk")
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 480 -- (메뉴 판 160 · 창의 닫기 × 300 위 · 알림 520 아래)
	LeaveAsk.box = root
	local back = Instance.new("TextButton")
	back.Name = "LeaveBack"
	back.Text = ""
	back.AutoButtonColor = false
	back.BackgroundColor3 = Ui.COLOR.ink
	back.BackgroundTransparency = 0.55
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.Parent = root
	back.Activated:Connect(LeaveAsk.clear)
	local holder = Ui.group(root, 0, 0, W, H, "Box")
	holder.Position = UDim2.fromOffset(math.floor((Stage.uiW - W) / 2), math.floor((Stage.uiH - H) / 2))
	holder.ZIndex = 2
	local shield = Instance.new("TextButton") -- (상자의 빈 곳을 눌러도 닫히지 않게)
	shield.Name = "Shield"
	shield.Text = ""
	shield.AutoButtonColor = false
	shield.BackgroundTransparency = 1
	shield.Size = UDim2.fromScale(1, 1)
	shield.ZIndex = 0
	shield.Parent = holder
	local panel = Ui.panel(holder, 0, 0, W, H)
	Ui.text(panel, "캐릭터 선택", P, 16, W - P * 2, { font = "body", align = "center" })
	local bw = math.floor((W - P * 2 - 8) / 2)
	local by = H - P - ((Ui.M and Ui.M.button) or 24)
	Ui.button(panel, "나가기", P, by, bw, function()
		LeaveAsk.clear()
		onLeave()
	end, { main = true }).frame.Name = "Leave"
	Ui.button(panel, "취소", P + bw + 8, by, bw, LeaveAsk.clear).frame.Name = "Stay"
end

return LeaveAsk
