-- 배의 갑판에서 화면 위 가운데의 판: 「은달 항구까지 42초」(2026-10-16 — sim/voyage.luau · 서버가 Voyage로 알린다).
--  사용자 2026-10-16: "왜 대도시로 넘어갈때 배타는건 구현을 안합니까 왜 그냥 포탈이에요" — 선장에게 말을 걸어 배에 오르면 갑판에서 바다를 건넌다(배가 닿으면 서버가 내려 준다).
--  자리 · 크기는 토벌의 위의 판(UILAYOUT.riftHud)과 같다. 시계만 받은 뒤로 흐르게 한다(닿는 때는 서버가 정한다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Voyage = require(lune.sim.voyage)
local Layout = require(lune.ui.layout)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR

local VoyageView = {}
VoyageView.left = nil :: number? -- 닿기까지 남은 초(배 위에 있을 때만)
VoyageView.dest = ""

function VoyageView.init(root: Frame)
	local H = Layout.RIFT_HUD
	local box = Stage.place(root, "Voyage", "tc", math.floor((Stage.REF_W - H.w) / 2), H.y, H.w, 24)
	box.Visible = false
	Ui.panel(box, 0, 0, H.w, 24)
	VoyageView.box = box
	VoyageView.text = Ui.text(box, "", 10, 7, H.w - 20, { align = "center", color = C.text })
end

function VoyageView.draw()
	if not VoyageView.left then
		return
	end
	VoyageView.text:set(Voyage.leftText({ dest = VoyageView.dest }, VoyageView.left))
end

-- 판의 윗자리: 폰에서는 버프 줄과 겹치면 그 아래(riftView.luau의 RiftView.top과 같다 — 2027-01-02 S945)
function VoyageView.top(): number
	local H = Layout.RIFT_HUD
	if not Stage.touchLike() then
		return H.y
	end
	local y = H.yTouch or H.y
	return y + Stage.underBuffs(VoyageView.box.Name, "tc", math.floor((Stage.REF_W - H.w) / 2), y, VoyageView.box.Size.X.Offset, VoyageView.box.Size.Y.Offset)
end

-- 판의 아래 끝 — 보이지 않으면 nil(boot.luau의 Guide.setBelow)
function VoyageView.bottom(): number?
	if not (VoyageView.box and VoyageView.box.Visible) then
		return nil
	end
	local H = Layout.RIFT_HUD
	return VoyageView.top() + VoyageView.box.Size.Y.Offset
end
-- 자리: 폰에서는 버프 줄 아래(두 줄이면 그만큼 더 — 2026-12-29 S884)
function VoyageView.place()
	local H = Layout.RIFT_HUD
	Stage.move(VoyageView.box, "tc", math.floor((Stage.REF_W - H.w) / 2), VoyageView.top()) -- (Stage.move: 옮긴 만큼 · 화면 안 — 검토 ⑥)
end

function VoyageView.start(left: number, dest: string)
	VoyageView.left, VoyageView.dest = left, dest
	pcall(VoyageView.place) -- 폰에서는 버프 줄 아래(2026-11-19 폰 검토 — riftView.luau의 RiftView.top과 같은 까닭)
	VoyageView.box.Visible = true
	VoyageView.draw()
end

function VoyageView.stop()
	VoyageView.left = nil
	if VoyageView.box then
		VoyageView.box.Visible = false
	end
end

-- 매 장면: 초가 바뀔 때만 다시 그린다
function VoyageView.update(dt: number)
	if not VoyageView.left then
		return
	end
	local before = math.ceil(VoyageView.left)
	VoyageView.left = math.max(0, VoyageView.left - dt)
	if math.ceil(VoyageView.left) ~= before then
		VoyageView.draw()
	end
end

return VoyageView
