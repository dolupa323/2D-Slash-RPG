-- 늘 보이는 화면(HUD) — 왼쪽 아래의 한 덩어리(레벨 · 이름 · 체력 바 · 경험치 줄) · 가운데 아래의 스킬 칸(물약 + 기술) · 오른쪽 아래의 창을 여는 단추.
--  산나비 계열 도트 게임의 방식(사용자 2026-10-07 "훌룡합니다. 하지만 글씨비율은 좀더 작아야합니다. 그리고 미니맵은 없애세요"):
--   늘 보이는 것은 구석에 작게, 판 없이 — 글은 어두운 테두리를 두른 작은 글씨로 게임 화면 위에 바로 적는다. 미니맵은 없다.
--  아직 없는 칸: 보스 체력(L6) · 버프와 직업 게이지(L7) — 쓸 때가 되면 생긴다(공방의 화면 규칙).
--  자리는 공방 「기본 · UI」 탭의 화면 배치(data/ui.generated.luau — 기준 격자 960x540과 붙는 구석)를 그대로 쓰고, 모양은 화면 틀의 부품(ui/ui.luau)이다.
--  글씨는 제 칸을 넘지 않게 폭을 준다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local Format = require(lune.ui.format)
local Layout = require(lune.ui.layout) -- 치수는 한데 모아 둔 것을 쓴다(자동 검사가 같은 값을 본다)
local Quick = require(lune.ui.quick) -- 퀵슬롯의 셈(칸 수 · 놓는 법)
local RunService = game:GetService("RunService")
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR
local M = Ui.M
local V, K, MN = Layout.VITALS, Layout.SKILLS, Layout.MENU
local HpFx = require(lune.ui.hpFx) -- 체력이 닳고 찰 때의 효과(셈)
local SLOT = K.slot -- 스킬 칸 한 변
local KEY_UP = K.keyUp -- 칸 위의 키 딱지가 차지하는 높이
local COLS, ROWS = K.cols, K.rows -- 스킬 칸: 두 줄 x 여섯
local PIC = M.pic
-- 설명 판(버프 · 경험치 · 퀵슬롯의 설명 — 2026-10-18): 능력치의 설명과 같은 판의 치수 · 제목의 색. 판을 짓는 함수들보다 위에 둔다(퀵슬롯의 설명이 먼저 쓴다)
local TIP = Layout.STAT.tip
local TIPCOLOR = { main = C.gold, sub = C.accent, none = C.dim }
-- 손가락으로 누른 것인가(폰에서는 누를 때도 MouseEnter가 오고 MouseLeave는 오지 않는다 — 그때는 Activated로만 열고 닫는다)
local UIS = game:GetService("UserInputService")
local function touching(): boolean
	return UIS:GetLastInputType() == Enum.UserInputType.Touch
end
-- 메뉴 단추의 그림(창의 이름표 → 그림)
local MENU_PIC = { bag = "menu_bag", equip = "menu_equip", stat = "menu_stat", skill = "menu_skill", quest = "menu_quest", map = "menu_map", auction = "menu_auction", party = "menu_party", cash = "menu_shop", more = "menu_gear" } -- cash = 달빛 상점(2026-10-21 — 단추 줄에)

local Hud = {}
Hud.COLS, Hud.ROWS = COLS, ROWS
Hud.MENU_MAX = MN.max -- 메뉴 단추는 여덟까지 놓인다(나머지는 「메뉴」 단추 안에)

-- 왼쪽 아래 덩어리 안의 자리(shared/lune/ui/layout.luau의 VITALS): 윗줄에 레벨 · 이름, 그 아래 체력 바(숫자는 바 안), 가는 경험치 줄과 %
function Hud.layout()
	local v = UI.hud.vitals
	return { nameY = V.nameY, hpY = V.hpY, hpTextW = V.barW - V.hpPad * 2, xpY = V.xpY, xpTextX = V.barW + V.xpGap, xpTextW = v.w - V.barW - V.xpGap }
end

function Hud.init()
	local root = Stage.group(Stage.ui, "Hud", 100)
	Hud.root = root

	-- 왼쪽 아래 덩어리: 레벨(노랑) · 이름 / 체력 바 — 숫자는 바 안에 / 가는 경험치 줄과 그 옆의 %
	local v = UI.hud.vitals
	local L = Hud.layout()
	local box = Stage.placeRect(root, "Vitals", v)
	Hud.vitalsBox = box
	Hud.level = Ui.text(box, "Lv.1", 0, L.nameY, 60, { color = C.gold, outline = true })
	Hud.name = Ui.text(box, "", 40, L.nameY, v.w - 40, { outline = true })
	-- 보스의 출현까지 남은 시간(2026-11-05 사용자: "게임 왼쪽 아래에 캐릭터 ui 닉네임 위에 빨간시간이 표시되고 그시간이 다되면 보스 출현이야"): 닉네임 바로 위 · 빨강 · 「용암 거인 출현까지 47:12」(Hud.step이 고친다)
	Hud.reveal = Ui.text(box, "", 0, L.nameY - M.small - V.revealGap, v.w, { color = C.red, outline = true })
	Hud.revealText = ""
	Hud.hp = Ui.bar(box, 0, L.hpY, V.barW, V.hpH, C.hp, C.hpDark)
	-- 체력이 닳고 찰 때의 효과(사용자 2026-10-13: "체력 다는거나  회복되는게 잘 보이지않습니다. 효과가 좀 들어가야해요"):
	--  띠 안에 닳은 자리(밝은 색) · 찬 자리(풀빛)를 빨간 띠 아래에 깔고, 번쩍임을 맨 위에 덮는다. 띠 오른쪽 위에 「-23 · +60」이 떠오른다. 셈은 shared/lune/ui/hpFx.luau, 장마다 Hud.step이 그린다
	do
		local F = HpFx.F
		local function hex(h: string): Color3
			return Color3.fromRGB(tonumber(h:sub(2, 3), 16) :: number, tonumber(h:sub(4, 5), 16) :: number, tonumber(h:sub(6, 7), 16) :: number)
		end
		Hud.hpIn = { w = V.barW - 2, h = V.hpH - 2 }
		Hud.hpLag = Ui.box(Hud.hp.frame, 1, 1, 0, Hud.hpIn.h, hex(F.lagColor))
		Hud.hpLag.Name = "Lag"
		Hud.hpGain = Ui.box(Hud.hp.frame, 1, 1, 0, Hud.hpIn.h, hex(F.gainColor))
		Hud.hpGain.Name = "Gain"
		Hud.hp.fill.ZIndex = 2 -- 빨간 띠는 그 둘 위에
		Hud.hpLag.ZIndex, Hud.hpGain.ZIndex = 1, 1
		-- 보호막(노란빛) · 받는 피해 감소(하늘빛)의 칸: 빨간 띠 바로 뒤(2026-12-10 — 셈은 HpFx.guard · HpFx.cells)
		local G = HpFx.GUARD
		Hud.hpShield = Ui.box(Hud.hp.frame, 1, 1, 0, Hud.hpIn.h, Color3.fromRGB(G.shield[1], G.shield[2], G.shield[3]))
		Hud.hpShield.Name = "Shield"
		Hud.hpCut = Ui.box(Hud.hp.frame, 1, 1, 0, Hud.hpIn.h, Color3.fromRGB(G.cut[1], G.cut[2], G.cut[3]))
		Hud.hpCut.Name = "Cut"
		Hud.hpCut.BackgroundTransparency = G.cutAlpha
		Hud.hpShield.ZIndex, Hud.hpCut.ZIndex = 2, 2
		Hud.hpFlash = Ui.box(Hud.hp.frame, 1, 1, Hud.hpIn.w, Hud.hpIn.h, Color3.new(1, 1, 1))
		Hud.hpFlash.Name = "Flash"
		Hud.hpFlash.ZIndex = 3
		Hud.hpFlash.BackgroundTransparency = 1
		Hud.hpFlashHeal = hex(F.gainColor)
		Hud.hpDelta = Ui.text(box, "", 0, L.hpY - M.small - 1, V.barW, { align = "right", outline = true })
		Hud.hpFx = HpFx.new()
	end
	Hud.hpText = Ui.text(box, "", V.hpPad, L.hpY + math.floor((V.hpH - M.small) / 2), L.hpTextW, { align = "center", outline = true }) -- (테두리: 흰 보호막 칸 위에서도 읽히게 — 2026-12-10)
	Hud.hpText.label.Frame.ZIndex = 6
	Hud.hpTextWidth = L.hpTextW
	Hud.xp = Ui.bar(box, 0, L.xpY, V.barW, V.xpH, C.accent)
	Hud.xp.frame.Name = "Xp"
	Hud.xpText = Ui.text(box, "0.00%", L.xpTextX, L.xpY - 3, L.xpTextW, { color = C.dim, outline = true })
	-- 경험치 줄의 설명(2026-10-18 — 공방 ui.js XPTIP): 줄(과 그 옆의 %)에 마우스를 올리면(폰은 톡 — 한 번 더 톡 하면 닫힘) 덩어리 위에 지금 · 필요한 경험치와 남은 것
	local xpOver = Instance.new("TextButton")
	xpOver.Name = "XpOver"
	xpOver.Text = ""
	xpOver.BackgroundTransparency = 1
	xpOver.Position = UDim2.fromOffset(0, L.xpY - 5)
	xpOver.Size = UDim2.fromOffset(UI.hud.vitals.w, V.xpH + 10)
	xpOver.ZIndex = 8
	xpOver.Parent = box
	xpOver.MouseEnter:Connect(function()
		if not touching() then -- 손가락은 Activated로만(누를 때도 MouseEnter가 온다)
			Hud.showXpTip(box)
		end
	end)
	xpOver.MouseLeave:Connect(function()
		if not touching() then
			Hud.hideXpTip()
		end
	end)
	xpOver.Activated:Connect(function(input)
		if input and input.UserInputType == Enum.UserInputType.Touch and Hud.xpTip then
			Hud.hideXpTip()
		else
			Hud.showXpTip(box)
		end
	end)

	-- 스킬 칸: 어두운 칸에 그림 · 개수(오른쪽 아래) · 다시 쓰기까지 남은 시간(어두운 덮개와 초). 키 이름은 칸 위의 딱지에 적는다(그림을 가리지 않게).
	--  퀵슬롯이다: 칸마다 키가 하나 붙어 있고, 물약 · 스킬을 칸에 놓아 쓴다(아래의 「퀵슬롯」)
	local s = UI.hud.skills
	Hud.skillRoot = Stage.placeRect(root, "Skills", s)
	Hud.slots = {}
	for i = 1, COLS * ROWS do
		local cell = Ui.slot(Hud.skillRoot, 0, 0, SLOT)
		cell.frame.Name = "Slot" .. i
		local pad = math.floor((SLOT - PIC) / 2)
		local pic = Ui.pic(cell.frame, nil, pad, pad)
		local veil = Ui.box(cell.frame, pad, pad, PIC, PIC, C.ink, 0.35)
		veil.Name = "Veil"
		veil.ZIndex = 3
		veil.Visible = false
		-- 다시 쓰기가 끝난 순간 그림이 한 번 하얗게 번쩍인다(2026-10-18 — 시험 탭의 sk.flash와 같다 · Hud.step이 흐리게 한다)
		local ready = Ui.box(cell.frame, pad, pad, PIC, PIC, Color3.new(1, 1, 1), 1)
		ready.Name = "Ready"
		ready.ZIndex = 4
		ready.Visible = false
		-- 강화된 스킬의 빛(2026-11-04 — 살라맨더: 열기가 가득하면 사냥기 · 보스기): 그림 위의 흰 빛 + 칸 테두리 네 변(직업의 색 · edge점) — Hud.step이 숨 쉬듯 밝기를 바꾼다(공방 ui/paint.js와 같다)
		local GL = Quick.DATA.glow
		local light = Ui.box(cell.frame, pad, pad, PIC, PIC, Color3.new(1, 1, 1), 1)
		light.Name = "Glow"
		light.ZIndex = 4
		light.Visible = false
		local edges = {}
		for _, r in { { 0, 0, SLOT, GL.edge }, { 0, SLOT - GL.edge, SLOT, GL.edge }, { 0, GL.edge, GL.edge, SLOT - 2 * GL.edge }, { SLOT - GL.edge, GL.edge, GL.edge, SLOT - 2 * GL.edge } } do
			local e = Ui.box(cell.frame, r[1], r[2], r[3], r[4], C.accent)
			e.Name = "GlowEdge"
			e.ZIndex = 5
			e.Visible = false
			table.insert(edges, e)
		end
		local slot = { frame = cell.frame, cell = cell, back = cell.frame:FindFirstChild("uSlot") :: ImageLabel, pic = pic, veil = veil, ready = ready, readyT = 0, pad = pad, what = false :: any, id = nil :: string?, shown = nil :: string?, keyName = "", light = light, edges = edges, glow = false }
		-- 퀵슬롯은 자리가 늘 같다(여섯 x 두 줄 — 칸마다 키 하나)
		local px, py = Layout.slotPlace(i, COLS * ROWS, Stage.uiW)
		cell.frame.Position = UDim2.fromOffset(px, py)
		-- 누르는 자리: 칸과 그 위의 키 딱지까지. 스킬 창이 열려 있을 때 칸을 누르거나 끌어 고친다(ui/quickEdit.luau가 받는다)
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Position = UDim2.fromOffset(0, -KEY_UP)
		hit.Size = UDim2.fromOffset(SLOT, SLOT + KEY_UP)
		hit.ZIndex = 9
		hit.Parent = cell.frame
		Ui.onTap(hit, function() -- (디버그 AI의 손가락도 Studio에서 누른다 — client/lune/finger.luau)
			if Hud.onSlotClick then
				Hud.onSlotClick(i)
			end
		end)
		hit.InputBegan:Connect(function(input)
			if Hud.onSlotPress then
				Hud.onSlotPress(i, input)
			end
		end)
		-- 칸의 설명(2026-10-18 — 메이플처럼 · PC): 마우스를 올리면 칸 위에 그 스킬 · 물건의 이름 · 효과(스킬 창을 열어 고치는 중이거나 끄는 중에는 띄우지 않는다)
		hit.MouseEnter:Connect(function()
			if not touching() then
				Hud.showSlotTip(i)
			end
		end)
		hit.MouseLeave:Connect(function()
			if Hud.slotTipAt == i then
				Hud.hideSlotTip()
			end
		end)
		slot.key = Ui.keycap(cell.frame, "", math.floor(SLOT / 2), -KEY_UP)
		slot.count = Ui.text(cell.frame, "", 0, SLOT - 11, SLOT - 2, { align = "right", outline = true, z = 6 })
		slot.wait = Ui.text(cell.frame, "", 0, math.floor((SLOT - M.small) / 2), SLOT, { align = "center", outline = true, z = 7 })
		table.insert(Hud.slots, slot)
	end
	Hud.byId = {} -- [기술 id] = 칸
	-- 놓을 스킬을 골랐을 때 칸들 위에 뜨는 안내
	Hud.pickHint = Ui.text(Hud.skillRoot, Quick.DATA.words.pick, 0, -16, s.w, { align = "center", color = C.accent, outline = true })
	Hud.pickHint:show(false)

	-- 화면 틀의 격자가 바뀌면 퀵슬롯의 간격도 바뀐다(좁은 격자에서는 칸 사이가 4점 — 2026-10-21 일곱 x 두 줄)
	Stage.onResize(function()
		for i, slot in Hud.slots do
			local px, py = Layout.slotPlace(i, COLS * ROWS, Stage.uiW)
			slot.frame.Position = UDim2.fromOffset(px, py)
		end
	end)
	Hud.menuRoot = Stage.placeRect(root, "Menu", UI.hud.menu)
	-- 화면 틀의 격자가 바뀌면 단추의 간격도 바뀐다(가장 작은 격자에서는 스킬 칸에 닿지 않게 촘촘하다)
	Stage.onResize(Hud.placeMenu)
	Stage.onResize(function() -- (화면이 바뀌면 왼쪽 아이콘 줄 · 버프 · 체력 막대도 새 Roblox 단추 띠에 맞춰 다시 놓는다 — 2026-12-31 S922: 창을 키우면 아이콘이 Roblox 단추 밑으로 들어갔다)
		if Hud.sideRoot then
			Hud.setTouch(Hud.touch == true)
		end
	end)
	-- 버프 자리(오른쪽 위): 켜 둔 사출기 · 직업의 장치(영혼 · 열기 · 수정)가 그림으로, 그 아래에 수(공방 「기본 · UI」 탭의 3번 칸)
	Hud.buffRoot = Stage.placeRect(root, "Buffs", UI.hud.buffs)
	Hud.buffs = {}
	-- 왼쪽 아이콘 줄(2026-11-27 사용자 — 메이플 화면 사진과 함께 "이런느낌이야 좌측에 이벤트, 출석체크, 퀘스트창 이런거가 직관적으로 접근할수있는게 보여버려 메뉴로 접근하는건 별도고"):
	--  맨 왼쪽 위에서 아래로 배경 없는 그림만(공방 basics.js SIDE — 이벤트 · 출석 · 퀘스트 · 스케줄러 · 업적) · 누르면 Hud.onSide(id)(boot — 그 창) · 받을 것이 있으면 노란 점(Hud.setSide) ·
	--  PC는 그림에 마우스를 올리면 오른쪽에 그 창의 이름(키가 있으면 키도). 이벤트는 열린 이벤트가 있을 때만(없으면 아래 그림들이 당겨 올라간다).
	--  자리 = 공방 basics.js HUD 「왼쪽 아이콘 줄」 · 폰 = HUDTOUCH · 왼손 배치 = HUDTOUCH_LEFT(가로 — dir 'left') — 아래 setTouch
	--  (2026-11-26 ~ 27의 「이벤트」 단추 하나가 이 줄의 첫 칸이 됐다 — Hud.setEvent는 그대로 쓴다)
	local sr, SD = UI.hud.side, UI.side
	if sr and SD then
		local root2 = Stage.placeRect(root, "Side", sr)
		Hud.sideRoot, Hud.side, Hud.sideDir = root2, {}, "down"
		local names = {}
		for _, w in UI.windows or {} do
			names[w.id] = if w.key then w.name .. " (" .. w.key .. ")" else w.name
		end
		-- 마우스를 올린 때의 이름: 그 창의 지금 키(2026-12-03 점검 — 그 전: 설계의 기본 키 그대로라 WASD 타입에서 「퀘스트 (J)」였는데 J는 2번 칸이었다)
		local function sideName(id: string): string
			for _, w in UI.windows or {} do
				if w.id == id then
					local key = require(script.Parent.input).BIND["win:" .. id]
					return if key then w.name .. " (" .. Format.key(key.Name) .. ")" else w.name
				end
			end
			return names[id] or id
		end
		local half = math.floor(SD.gap / 2)
		for _, id in SD.items do
			local f = Ui.group(root2, 0, 0, SD.size, SD.size, "Side_" .. id)
			Ui.pic(f, (UI.menuIcon and UI.menuIcon[id]) or "menu_gear", math.floor((SD.size - PIC) / 2), math.floor((SD.size - PIC) / 2))
			local dot = Ui.box(f, SD.size - 5, -1, 6, 6, C.ink)
			Ui.box(dot, 1, 1, 4, 4, C.gold)
			dot.ZIndex = 7
			dot.Visible = false
			local tip = Ui.text(f, names[id] or id, SD.size + 6, math.floor((SD.size - 12) / 2), 90, { outline = true, color = C.text })
			tip.label.Frame.Visible = false
			local hit = Ui.hit(f)
			hit.Position = UDim2.fromOffset(-8, -half) -- (눌리는 영역: 옆으로 8점 · 위아래로 틈의 반 — 폰의 손가락 · 이웃 그림과 겹치지 않게)
			hit.Size = UDim2.new(1, 16, 1, half * 2)
			hit.Activated:Connect(function()
				if Hud.onSide then
					Hud.onSide(id)
				end
			end)
			hit.MouseEnter:Connect(function()
				tip:set(sideName(id))
				tip.label.Frame.Visible = not Hud.touch -- (이름은 PC에서만 — 폰은 마우스가 없다)
			end)
			hit.MouseLeave:Connect(function()
				tip.label.Frame.Visible = false
			end)
			Hud.side[id] = { frame = f, dot = dot, tip = tip, show = id ~= "event", ready = false }
		end
		Hud.layoutSide()
		-- (예전 이름 — 이벤트의 칸: 시험 · boot가 쓴다)
		Hud.eventRoot, Hud.eventDot = Hud.side.event and Hud.side.event.frame, Hud.side.event and Hud.side.event.dot
	end
	return Hud
end

-- 쓰는 칸이 n개일 때 i째 칸의 자리(스킬 칸 틀 안): 여섯까지는 아랫줄에 가운데로 모으고, 일곱째부터는 윗줄에 같은 식으로.
--  줄마다 위에 키 딱지의 자리(KEY_UP)를 둔다
Hud.KEY_UP = KEY_UP
Hud.slotPlace = Layout.slotPlace

-- ---------- 퀵슬롯 ----------  사용자 2026-10-07: "스킬키를 단축키에 등록하기 쉬워야합니다 … 중앙에 있는 퀵슬롯이랑 스킬 배치랑 쉽게 되어야해요"
--  키는 칸에 붙는다(칸마다 하나). 열두 칸(두 줄)이 늘 보이고 빈 칸은 흐리다(사용자 2026-10-07: "키 위에 edrf12 이 라인도 평소에 보여야합니다").
--  공방의 횡스크롤 시험 탭(js/lune/ui/paint.js의 paintHud)과 같은 그림이다.
Hud.touchSlotAt = nil :: ((Vector2) -> number?)? -- 스마트폰의 칸 단추: 그 자리의 칸 · 고르는 중 · 끌어 올린 칸(touch.luau가 채운다)
Hud.touchPick = nil :: ((boolean) -> ())?
Hud.touchHot = nil :: ((number?) -> ())?
Hud.countOf = nil :: ((string) -> number)? -- 가방에 든 그 소비 아이템의 수(boot.luau가 넣는다 — 칸의 숫자)
Hud.onSlotClick = nil :: ((number) -> ())? -- 칸을 눌렀다
Hud.onSlotPress = nil :: ((number, InputObject) -> ())? -- 칸을 누르기 시작했다(끌기)
Hud.edit, Hud.pick, Hud.pulse, Hud.hot, Hud.top = false, false, false, nil :: number?, false
Hud.active = {} :: { [string]: boolean } -- 켜 둔 것(온오프 사출기): 그 칸에 민트 테두리가 켜진다

-- 칸들의 모습을 다시 그린다: 보이는 줄 · 빈 칸의 흐림 · 반짝임(놓을 스킬을 골랐을 때) · 마우스가 올라간 칸
function Hud.paintSlots()
	for i, slot in Hud.slots do
		slot.frame.Visible = true
		local on = (Hud.pick and Hud.pulse) or Hud.hot == i or (slot.what ~= false and Hud.active[slot.what] == true)
		slot.cell:setOn(on)
		slot.back.ImageTransparency = if slot.what or on then 0 else 1 - Quick.DATA.emptyAlpha
		slot.key:color(if slot.what then C.text else C.dim)
	end
	Hud.pickHint:show(Hud.pick)
end

-- 가방이 바뀌었다: 소비 아이템이 놓인 칸의 숫자를 다시 적는다(다 쓰면 0 — 칸에는 남는다)
function Hud.setCounts()
	for _, slot in Hud.slots do
		if slot.item then
			local n = if Hud.countOf then Hud.countOf(slot.item) else 0
			slot.count:set(tostring(n))
			slot.count:color(if n == 0 then C.red else C.text) -- 다 쓴 소비 아이템은 붉은 0(2026-10-18)
		end
	end
end

-- 칸마다 놓인 것을 그린다. list[i] = { what = 스킬 · 소비 아이템의 이름표 · false, key = 그 칸의 키 이름 }
function Hud.setSlots(list)
	table.clear(Hud.byId)
	Hud.top = false
	for i, slot in Hud.slots do
		local it = list[i]
		local what = if it then it.what or false else false
		slot.what = what
		local goods = if what then Quick.item(what) else nil
		slot.id = if what and not goods then what else nil -- 스킬(다시 쓰기까지의 시간이 덮인다)
		slot.item = if goods then what else nil -- 소비 아이템(가방에 든 수가 적힌다)
		slot.keyName = if it then Format.keyShort(it.key) else ""
		Ui.setPic(slot.pic, if what then Quick.pic(what) else nil)
		slot.key:set(slot.keyName)
		slot.veil.Visible = false
		slot.wait:set("")
		slot.shown = nil
		slot.ringShown = nil -- (다른 스킬이 놓였다 — 띠를 지운다)
		for _, e in slot.ring or {} do
			e.Visible = false
		end
		local n = if slot.item and Hud.countOf then Hud.countOf(slot.item) else 0
		local mark = Quick.seqMark(what) -- 시퀀스의 칸: 구석에 「S1」 · 「B1」(2026-10-30)
		slot.count:set(if slot.item then tostring(n) elseif mark then mark else "")
		slot.count:color(if slot.item and n == 0 then C.red elseif mark then C.accent else C.text)
		if slot.id then
			Hud.byId[slot.id] = slot
		elseif slot.item and Quick.isPotion(slot.item) then
			Hud.byId[slot.item] = slot -- 물약도 다시 마시기까지가 덮인다(2026-10-27 사용자 "포션 … 3초 쿨타임")
		end
		if what and Layout.slotCell(i) == 2 then
			Hud.top = true -- 윗줄에 놓인 것이 있다
		end
	end
	Hud.paintSlots()
end

-- ---------- 칸의 설명(2026-10-18) ----------  글은 boot가 짓는다(Hud.slotTipOf(what) → { kind, title, tag, lines } · 없으면 띄우지 않는다)
Hud.slotTipOf = nil :: ((string) -> any)?
Hud.slotTipAt = nil :: number?
local slotTip: Frame? = nil
function Hud.hideSlotTip()
	if slotTip then
		slotTip:Destroy()
		slotTip = nil
	end
	Hud.slotTipAt = nil
end
function Hud.showSlotTip(i: number)
	Hud.hideSlotTip()
	local slot = Hud.slots[i]
	if not slot or not slot.what or Hud.edit or Hud.pick or Hud.touch or not Hud.slotTipOf then
		return
	end
	local t = Hud.slotTipOf(slot.what)
	if not t then
		return
	end
	local frame, h = Hud.tipPanel(Hud.skillRoot, t, "SlotTip")
	local px = Layout.slotPlace(i, COLS * ROWS, Stage.uiW)
	local w = UI.hud.skills.w
	frame.Position = UDim2.fromOffset(math.clamp(px + math.floor(SLOT / 2) - math.floor(TIP.w / 2), math.min(0, w - TIP.w), math.max(0, w - TIP.w)), -h - 4) -- 퀵슬롯 덩어리 위에(위 칸을 가리지 않게)
	slotTip = frame
	Hud.slotTipAt = i
end

-- 그 칸의 키 이름(딱지에 적힌 것)
function Hud.slotKey(i: number): string
	return Hud.slots[i].keyName
end

-- 고치는 중인가(스킬 창이 열려 있다): 윗줄까지 다 보인다
function Hud.setEdit(on: boolean)
	Hud.edit = on
	Hud.paintSlots()
end

-- 놓을 스킬을 골랐다 · 끌고 있다: 칸들이 반짝인다
local pulseConn: RBXScriptConnection? = nil
function Hud.setPick(on: boolean)
	if Hud.pick == on then
		return
	end
	Hud.pick = on
	if Hud.touchPick then
		Hud.touchPick(on) -- 스마트폰: 칸 단추들이 밝아진다(touch.luau)
	end
	if pulseConn then
		pulseConn:Disconnect()
		pulseConn = nil
	end
	if on then
		local half = Quick.DATA.blink / 2
		Hud.pulse = true
		pulseConn = RunService.Heartbeat:Connect(function()
			local now = math.floor(os.clock() / half) % 2 == 0
			if now ~= Hud.pulse then
				Hud.pulse = now
				Hud.paintSlots()
			end
		end)
	end
	Hud.paintSlots()
end

-- 마우스가 올라간 칸(끌고 있을 때)
function Hud.setHot(i: number?)
	if Hud.hot ~= i then
		Hud.hot = i
		if Hud.touchHot then
			Hud.touchHot(i)
		end
		Hud.paintSlots()
	end
end

-- 화면의 그 자리(입력의 자리)에 있는 칸. 키 딱지까지 그 칸으로 친다
function Hud.slotAt(at: Vector2): number?
	if Hud.touch and Hud.touchSlotAt then
		return Hud.touchSlotAt(at) -- 스마트폰: 화면의 칸 단추가 PC의 칸과 같은 것이다(touch.luau)
	end
	for i, slot in Hud.slots do
		if slot.frame.Visible and Hud.skillRoot.Visible then
			local p, size = slot.frame.AbsolutePosition, slot.frame.AbsoluteSize
			local up = size.Y * KEY_UP / SLOT
			if at.X >= p.X and at.X < p.X + size.X and at.Y >= p.Y - up and at.Y < p.Y + size.Y then
				return i
			end
		end
	end
	return nil
end

-- 기술을 다시 쓰기까지 남은 시간(초). total = 그 기술의 다시 쓰기 시간. 화면마다 불러도 된다(바뀔 때만 고쳐 그린다)
function Hud.setCooldown(id: string, remain: number, total: number)
	local slot = Hud.byId[id]
	if not slot then
		return
	end
	local rows = if remain > 0 and total > 0 then math.clamp(math.ceil(PIC * remain / total), 1, PIC) else 0
	local text = if remain >= 1 and remain < 10000 then tostring(math.ceil(remain)) else "" -- (10000초 넘게 = 잠김 — 보스와의 싸움에서 쓴 각성기: 칸만 어둡다 · 2026-11-14)
	local key = rows .. ":" .. text
	if slot.shown == key then
		return
	end
	if slot.veil.Visible and rows == 0 then
		slot.readyT = Hud.READY_T -- 다시 쓰기가 끝났다: 한 번 하얗게
	end
	slot.shown = key
	slot.veil.Visible = rows > 0
	slot.veil.Position = UDim2.fromOffset(slot.pad, slot.pad + (PIC - rows))
	slot.veil.Size = UDim2.fromOffset(PIC, rows)
	slot.wait:set(text)
end

-- 칸 둘레를 도는 띠(무니 — 지금 모드가 아닌 쪽 얼굴의 다시 쓰기 · 2026-11-25 사용자 "검상태이면 검스킬들은 원래대로 쿨타임표기가되고, 그 검스킬에 해당되는 가호스킬의 쿨타임은 주변테두리에 민트색 쿨타임이 돌게 … pc, 모바일 전부"):
--  칸의 위 가운데에서 시계 방향으로, 남은 시간만큼의 길이(줄어들며 위 가운데로 돌아간다) · 굵기 2점 · color = 그 얼굴의 색. remain <= 0이면 없다
local RING_T = 2
function Hud.setRing(id: string, remain: number, total: number, color: Color3)
	local slot = Hud.byId[id]
	if not slot then
		return
	end
	local k = if remain > 0 and total > 0 then math.clamp(remain / total, 0, 1) else 0
	local key = ("%d_%.3f_%.3f_%.3f"):format(math.ceil(k * 96), color.R, color.G, color.B)
	if slot.ringShown == key then
		return
	end
	slot.ringShown = key
	if not slot.ring then
		slot.ring = {}
		for i = 1, 5 do
			local e = Ui.box(slot.frame, 0, 0, 0, 0, color)
			e.Name = "Ring"
			e.ZIndex = 6
			e.Visible = false
			slot.ring[i] = e
		end
	end
	local S, T = SLOT, RING_T
	local left = k * S * 4
	-- 길: 위 오른쪽 반 → 오른쪽 → 아래 → 왼쪽 → 위 왼쪽 반
	local segs = { S / 2, S, S, S, S / 2 }
	for i, len in segs do
		local l = math.floor(math.clamp(left, 0, len) + 0.5)
		left -= len
		local e = slot.ring[i]
		e.BackgroundColor3 = color
		e.Visible = l > 0
		if l > 0 then
			if i == 1 then
				e.Position, e.Size = UDim2.fromOffset(S / 2, 0), UDim2.fromOffset(l, T)
			elseif i == 2 then
				e.Position, e.Size = UDim2.fromOffset(S - T, 0), UDim2.fromOffset(T, l)
			elseif i == 3 then
				e.Position, e.Size = UDim2.fromOffset(S - l, S - T), UDim2.fromOffset(l, T)
			elseif i == 4 then
				e.Position, e.Size = UDim2.fromOffset(0, S - l), UDim2.fromOffset(T, l)
			else
				e.Position, e.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(l, T)
			end
		end
	end
end

-- 메뉴 단추: 창마다 그림 단추 하나, 그 아래에 이름(그림만으로는 무엇을 여는지 모른다 — 사용자 2026-10-07 "무슨기능인지 인지가 하나도안됩니다").
-- 메뉴 단추들을 지금의 격자에 맞는 간격으로 놓는다
function Hud.placeMenu()
	for _, item in Hud.menu or {} do
		item.frame.Position = UDim2.fromOffset(Layout.menuX(item.i, item.n, Stage.uiW), 0)
	end
end

-- 끌어 옮기기(2026-11-06 사용자: "게임내 팝업 ui들 퀘스트, 인벤토리 이런거 버튼있잖아 이런것도 드래그앤 드랍으로 위치 바꿀수있게 해줘"):
--  단추를 누른 채 Hud.MENU_DRAG점 넘게 움직이면 그 단추의 그림이 마우스(손가락)를 따라오고, 놓은 자리의 단추 자리로 끼워 넣는다(그 사이 단추들은 한 칸씩 밀린다) → onMove(새 차례)
--  움직이지 않고 떼면 지금처럼 그 창이 열린다. 놓을 자리의 단추는 민트 테두리. 단추 줄 밖에 놓으면 그만둔다
Hud.MENU_DRAG = 6
Hud.menuDrag = nil -- 누르고 있는 단추 { id, input, start, moved, ghost, endT }
-- 그 화면의 점(마우스 · 손가락)이 어느 메뉴 단추 위인가 → 이름표 · 없으면 nil
function Hud.menuAt(at: Vector2): string?
	for id, item in Hud.menu or {} do
		if item.frame.Visible then
			local p, size = item.frame.AbsolutePosition, item.frame.AbsoluteSize
			if at.X >= p.X and at.X < p.X + size.X and at.Y >= p.Y and at.Y < p.Y + size.Y then
				return id
			end
		end
	end
	return nil
end
-- 끌기를 끝낸다(at = 놓은 자리 · nil = 그만둔다)
function Hud.menuDrop(at: Vector2?)
	local d = Hud.menuDrag
	Hud.menuDrag = nil
	if not d then
		return
	end
	if d.ghost then
		d.ghost:Destroy()
	end
	Hud.setOpen(Hud.openSet or {})
	if not d.moved then
		return
	end
	Hud.menuDragEnd = os.clock() -- (뗄 때 함께 오는 「눌렀다」를 버린다)
	local to = if at then Hud.menuAt(at) else nil
	if not to or to == d.id or not Hud.menuOnMove then
		return
	end
	local order = {}
	for _, item in Hud.menuList or {} do
		table.insert(order, item.id)
	end
	local from, at2 = table.find(order, d.id), table.find(order, to)
	if from and at2 then
		table.remove(order, from)
		table.insert(order, at2, d.id)
		Hud.menuOnMove(order)
	end
end
function Hud.menuDragInit()
	if Hud.menuDragOn then
		return
	end
	Hud.menuDragOn = true
	if not (UIS.InputChanged and UIS.InputEnded and UIS.WindowFocusReleased) then
		return -- (입력 신호가 없는 곳 — 시험의 가짜 화면)
	end
	UIS.InputChanged:Connect(function(input)
		local d = Hud.menuDrag
		if not d then
			return
		end
		local mouse = input.UserInputType == Enum.UserInputType.MouseMovement and d.input.UserInputType == Enum.UserInputType.MouseButton1
		if not mouse and input ~= d.input then
			return
		end
		local at = Vector2.new(input.Position.X, input.Position.Y)
		if not d.moved and (at - d.start).Magnitude > Hud.MENU_DRAG * Stage.uiScale then
			d.moved = true
			local s = MN.slot
			local ghost = Ui.group(Stage.ui, 0, 0, s, s, "MenuGhost")
			ghost.ZIndex = 400
			Ui.slot(ghost, 0, 0, s):setOn(true)
			Ui.pic(ghost, MENU_PIC[d.id] or "menu_gear", math.floor((s - PIC) / 2), math.floor((s - PIC) / 2)).ZIndex = 2
			d.ghost = ghost
		end
		if d.moved and d.ghost then
			local origin = Stage.ui.AbsolutePosition
			local s = MN.slot
			d.ghost.Position = UDim2.fromOffset(math.floor((at.X - origin.X) / Stage.uiScale - s / 2 + 0.5), math.floor((at.Y - origin.Y) / Stage.uiScale - s / 2 + 0.5))
			local hot = Hud.menuAt(at)
			for id, item in Hud.menu or {} do
				item.cell:setOn(id == hot or (Hud.openSet or {})[id] == true)
			end
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local d = Hud.menuDrag
		if d and (input == d.input or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType == d.input.UserInputType)) then
			Hud.menuDrop(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	UIS.WindowFocusReleased:Connect(function()
		Hud.menuDrop(nil)
	end)
end

--  누르면 그 창이 열린다. list = { { id, name, key } … } — 여덟까지, 오른쪽 끝에 붙여 놓는다 · onMove(새 차례) = 끌어 옮겼다(없으면 옮기지 않는다)
function Hud.setMenu(list, onClick: (string) -> (), onMove: (({ string }) -> ())?)
	for _, old in Hud.menu or {} do
		old.frame:Destroy()
	end
	Hud.menu = {}
	Hud.menuList = list
	Hud.menuOnMove = onMove
	Hud.menuDragInit()
	local r = UI.hud.menu
	local n = math.min(#list, Hud.MENU_MAX)
	local s = MN.slot
	for i, item in list do
		if i > Hud.MENU_MAX then
			break -- 칸을 넘는 것은 그리지 않는다
		end
		local frame = Ui.group(Hud.menuRoot, Layout.menuX(i, n, Stage.uiW), 0, s, r.h, "Menu_" .. item.id)
		local cell = Ui.slot(frame, 0, 0, s)
		Ui.pic(cell.frame, MENU_PIC[item.id] or "menu_gear", math.floor((s - PIC) / 2), math.floor((s - PIC) / 2))
		-- 이름은 칸보다 넓을 수 있다(「퀘스트」) — 칸의 가운데에 맞춰 옆 칸과의 사이까지 쓴다
		local label = Ui.text(frame, Layout.menuLabel(item.id, item.name), -math.floor((MN.labelW - s) / 2), MN.labelY, MN.labelW, { align = "center", outline = true })
		-- 눈에 띄게 하는 표시: 오른쪽 위의 노란 점(찍을 점수가 남았다) · 반짝임(새로 생겼다)
		local dot = Ui.box(frame, s - 5, -1, 6, 6, C.ink)
		Ui.box(dot, 1, 1, 4, 4, C.gold)
		dot.ZIndex = 7
		dot.Visible = false
		local flash = Ui.box(frame, 1, 1, s - 2, s - 2, C.text, 0.4)
		flash.ZIndex = 8
		flash.Visible = false
		local hit = Ui.hit(frame)
		-- 단축키(2026-11-13 사용자 "pc 버전의 ux 를 개선"): 마우스를 올리면 칸 위에 그 창의 키 딱지(퀵슬롯의 딱지와 같은 그림 — 늘 보이지는 않는다: 10-08 개편의 이름표 그대로) ·
		--  키는 「키 설정」에서 바꾼 대로(drawKeyHints가 다시 짓는다) · 손가락은 아니다
		local keyText = Format.keyShort(item.key or "")
		local cap = nil
		if keyText ~= "" then
			cap = Ui.keycap(frame, keyText, math.floor(s / 2), -KEY_UP)
			cap.frame.Name = "KeyHint"
			cap.frame.Visible = false
		end
		local enter, leave = hit.MouseEnter, hit.MouseLeave -- (시험의 가짜 화면에는 없을 수 있다)
		if enter and leave then
			enter:Connect(function()
				if cap and not touching() then
					cap.frame.Visible = true
				end
			end)
			leave:Connect(function()
				if cap then
					cap.frame.Visible = false
				end
			end)
		end
		hit.Activated:Connect(function()
			if (Hud.menuDrag and Hud.menuDrag.moved) or os.clock() - (Hud.menuDragEnd or -1) < 0.25 then
				return -- 끌어 옮긴 것(창을 열지 않는다)
			end
			onClick(item.id)
		end)
		local began = hit.InputBegan -- (시험의 가짜 화면에는 없다)
		if began then began:Connect(function(input)
			if onMove and not Hud.menuDrag and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				Hud.menuDrag = { id = item.id, input = input, start = Vector2.new(input.Position.X, input.Position.Y), moved = false }
			end
		end) end
		frame.Visible = not Hud.touch
		Hud.menu[item.id] = { frame = frame, cell = cell, label = label, dot = dot, flash = flash, mark = false, i = i, n = n, keyHint = cap }
	end
	Hud.setOpen(Hud.openSet or {})
	for id, on in Hud.marks do -- 단추를 다시 지어도 점은 그대로(가방이 가득 찼다 · 찍을 점수 … — 2026-10-18)
		Hud.markMenu(id, on)
	end
end

-- 열려 있는 창의 단추는 민트(테두리와 이름). set = { [창 id] = true }
Hud.onOpenSet = nil :: ((set: any) -> ())? -- 열린 창이 바뀌었다(boot — 바로가기 판의 칸도 민트로 · 2026-11-13)
function Hud.setOpen(set)
	Hud.openSet = set
	if Hud.onOpenSet then
		Hud.onOpenSet(set)
	end
	for id, item in Hud.menu or {} do
		local on = set[id] == true
		item.cell:setOn(on)
		item.label:color(if on then C.accent else C.text)
	end
end

-- 켜 둔 것(온오프 사출기)의 이름표들: 그 칸에 테두리가 켜진다
function Hud.setActive(ids: { [string]: boolean })
	Hud.active = ids
	Hud.paintSlots()
end

-- 버프 자리를 그린다. list = { { pic = 그림(화면의 24도트 그림 이름), text = 그림 아래의 글(수 · 없으면 ""), hot = 밝게(달아오름) } … } — 오른쪽 끝부터 왼쪽으로 놓는다
local BUFF_PITCH = PIC + 6
-- 한 줄에 다 들어가지 않으면 아랫줄로(2026-12-29 S884 사용자 "무니 버프 지금 아이콘 안뜨는건 뭐야"): 전에는 왼쪽으로 끝없이 뻗어, 폰에서는 일곱째 칸부터 「채팅」 단추 밑에 깔리고
--  PC에서는 아홉째 칸부터 보스 체력 줄의 틀에 걸렸다(버프가 가장 많은 무니에게 두드러졌다)
local BUFF_ROW = PIC + 16 -- 줄과 줄 사이(그림 + 남은 시간의 글)
local BUFF_HOLD = 3 -- 한 줄로 돌아와도 이만큼은 아래의 판을 올리지 않는다(초 — 버프가 끊겼다 이어질 때 보스 체력 줄이 오르내리지 않게)
Hud.blocks = {} :: { () -> (number?, number?, number?, number?) } -- 버프 줄의 왼쪽을 막는 것들의 자리(화면 틀의 점 — x, y, w, h · 없으면 nil): boot가 단다
-- 한 줄에 들어가는 칸 수: 버프 자리의 오른쪽 끝에서 왼쪽으로, 처음 막히는 것까지
--  막는 것의 자리는 「제자리」로 본다 — 버프 줄 때문에 내려가 있는 자리로 보면 둘이 서로를 밀어 되풀이한다(2027-01-02 S945 — Stage.underBuffs)
local function buffCorner(): (number, number) -- 버프 자리의 오른쪽 위(화면 틀의 점)
	local p = Hud.buffRoot.Position
	return p.X.Scale * Stage.uiW + p.X.Offset + UI.hud.buffs.w, p.Y.Scale * Stage.uiH + p.Y.Offset
end
function Hud.buffCols(): number
	local right, top = buffCorner()
	local left = 4
	for _, get in Hud.blocks do
		local x, y, w, h = get()
		if x and y and w and h and y < top + BUFF_ROW - 2 and y + h > top and x + w < right - BUFF_PITCH * 3 then
			left = math.max(left, x + w + 6)
		end
	end
	return math.max(3, math.floor((right - left + 6) / BUFF_PITCH))
end
-- i번째 칸의 자리(버프 자리 안의 점)
local function buffAt(i: number, cols: number): (number, number)
	local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
	return UI.hud.buffs.w - (col + 1) * BUFF_PITCH + 6, row * BUFF_ROW
end
Hud.onDrop = nil :: (() -> ())? -- 버프 줄의 아래 끝이 바뀌었다(그 아래의 판들을 옮긴다 — boot)
local dropLow = nil :: number? -- 줄이 준 때
local rowsHeld = 0 -- 자리를 비워 둔 줄 수(줄이 줄어도 BUFF_HOLD초 동안은 그대로)
local areaKey = ""
local function setDrop(n: number, cols: number)
	local rows = math.ceil(n / cols)
	if rows < rowsHeld then
		dropLow = dropLow or os.clock()
		if os.clock() - (dropLow :: number) >= BUFF_HOLD then
			rowsHeld, dropLow = rows, nil
		end
	else
		rowsHeld, dropLow = rows, nil
	end
	local drop = math.max(0, rowsHeld - 1) * BUFF_ROW
	local area = nil
	if rowsHeld > 0 then -- (너비 = 한 줄에 놓일 수 있는 칸 모두: 버프가 하나 늘고 줄 때마다 아래의 판이 움직이지 않게)
		local right, top = buffCorner()
		local w = cols * BUFF_PITCH - 6
		area = { x = right - w, y = top, w = w, h = rowsHeld * BUFF_ROW - 2 }
	end
	local key = if area then ("%d:%d:%d:%d"):format(area.x, area.y, area.w, area.h) else ""
	if drop ~= Stage.buffDrop or key ~= areaKey then
		Stage.buffDrop, Stage.buffArea, areaKey = drop, area, key
		if Hud.onDrop then
			Hud.onDrop()
		end
	end
end
-- ---------- 버프 그림의 설명(2026-10-18 — 공방 ui.js BUFFTIP · 시험 탭의 buffTipOf) ----------
--  그림에 마우스를 올리면(폰은 톡 — 한 번 더 톡 하면 닫힌다) 버프 줄 아래에 능력치의 설명과 같은 판이 뜬다. 글은 boot의 paintBuffs가 칸마다 지어 준다(b.tip = { kind, title, tag, lines }).
--  1초마다 칸을 다시 지어도 보던 칸의 설명은 이어서 뜬다(남은 시간이 바뀐다) — 마우스가 그 칸을 벗어났으면 닫는다
local TIP_DOWN = 38 -- (31 → 38: 남은 시간의 글 아랫부분을 덮고 있었다 — 2026-12-27 S865) 판의 윗줄(버프 줄의 위에서 — 그림 밑의 남은 시간을 가리지 않게)
Hud.buffList = {}
Hud.tipAt = nil :: number? -- 설명이 떠 있는 칸의 차례
local tipFrame: Frame? = nil
local tipTouch = false -- 손가락으로 연 설명(마우스의 자리로 닫지 않는다)
-- 폰의 「해제하기」 단추(2026-12-05 — 손가락으로 연 설명의 바로 아래 오른쪽 · 그 칸에 off가 있을 때만): 설명 판은 1초마다 다시 지어지지만(남은 시간)
--  단추는 다시 짓지 않고 자리만 옮긴다 — 누르는 사이에 다시 지으면 누른 것이 사라진다(2026-11-24 「나」가 올 때마다 다시 짓던 창의 교훈)
local tipBtn = nil :: { holder: Frame, i: number }?
local function dropTipBtn()
	if tipBtn then
		tipBtn.holder:Destroy()
		tipBtn = nil
	end
end

function Hud.hideBuffTip()
	if tipFrame then
		tipFrame:Destroy()
		tipFrame = nil
	end
	dropTipBtn()
	Hud.tipAt = nil
end

-- 설명 판 하나를 parent에 짓는다(능력치의 설명과 같은 판): t = { kind, title, tag, lines }. 돌려주는 것 = 판 · 높이(자리는 부른 쪽이 놓는다)
-- 설명 판을 띄우는 맨 위 층(2026-11-07 사용자 "채팅창이랑 경험치바에 마우스 올렸을때 보이는거랑 겹치거나 … z인덱스"): 판은 그 칸(parent) 안에 지었는데
--  HUD 안에서 나중에 지은 것(채팅 · 파티 칸 · 보스 바 …)이 같은 z라 판을 덮었다 → 판은 이 층(창 150 · 상세 판 156 위 · 메뉴 160 아래)에, 자리는 그 칸에 붙은 채
Hud.tips = nil :: Frame?
function Hud.tipLayer(): Frame
	if not Hud.tips or not Hud.tips.Parent then
		Hud.tips = Stage.group(Stage.ui, "Tips", 158)
	end
	return Hud.tips :: Frame
end

function Hud.tipPanel(parent: Instance, t, name: string): (Frame, number)
	local color = TIPCOLOR[t.kind] or C.accent
	local inner = TIP.w - TIP.pad * 2
	-- 그 칸의 자리(기준 격자)에 놓인 빈 틀 — 부르는 쪽은 예전처럼 그 칸에 대한 자리를 frame.Position에 적는다 · 판을 지우면 틀도 지운다
	local at = Instance.new("Frame")
	at.Name = name .. "At"
	at.BackgroundTransparency = 1
	at.BorderSizePixel = 0
	at.Size = UDim2.fromOffset(0, 0)
	local okAt, d = pcall(function()
		return (parent :: GuiObject).AbsolutePosition - Stage.ui.AbsolutePosition
	end)
	if okAt and typeof(d) == "Vector2" then
		at.Position = UDim2.fromOffset(math.floor(d.X / Stage.uiScale + 0.5), math.floor(d.Y / Stage.uiScale + 0.5))
	end
	at.Parent = Hud.tipLayer()
	local frame = Ui.group(at, 0, 0, TIP.w, 10, name)
	local okEv, ev = pcall(function()
		return (frame :: any).Destroying
	end)
	if okEv and ev then
		ev:Connect(function()
			at:Destroy()
		end)
	end
	frame.ZIndex = 20
	local back = Ui.part(frame, "uTip", 0, 0, TIP.w, 10)
	local title = Ui.text(frame, t.title, TIP.pad, TIP.pad, inner, { font = "body", color = color })
	if t.tag and t.tag ~= "" then
		local tw = title:size()
		Ui.text(frame, t.tag, TIP.pad + tw + 8, TIP.pad + 2, inner - tw - 8, { color = color })
	end
	local y = TIP.pad + TIP.title
	for k, line in t.lines do
		if line ~= "" then
			local tint = if k > 1 then (if t.kind == "none" then C.dim else C.accent) elseif t.kind == "none" then C.red else C.text
			local label = Ui.text(frame, line, TIP.pad, y, inner, { lines = TIP.lines, line = TIP.line, color = tint })
			local _, lh = label:size()
			y += math.max(1, math.floor(lh / TIP.line + 0.5)) * TIP.line
		end
	end
	local h = y - (TIP.line - M.small) + TIP.pad
	frame.Size = UDim2.fromOffset(TIP.w, h)
	back.Size = UDim2.fromOffset(TIP.w, h)
	return frame, h
end

function Hud.showBuffTip(i: number)
	if tipFrame then
		tipFrame:Destroy()
		tipFrame = nil
	end
	local b = Hud.buffList[i]
	if not b or not b.tip then
		Hud.tipAt = nil
		return
	end
	Hud.tipAt = i
	local frame, tipH = Hud.tipPanel(Hud.buffRoot, b.tip, "BuffTip")
	-- 그 그림의 오른쪽 끝에 맞춘다 — 화면 왼쪽 밖으로 나가면 민다
	local bx, by = buffAt(i, Hud.buffCols())
	local TIP_DOWN = TIP_DOWN + by -- (아랫줄의 칸이면 그 줄 아래에)
	local left = bx + PIC - TIP.w
	local rootX = (Hud.buffRoot.AbsolutePosition.X - Stage.ui.AbsolutePosition.X) / Stage.uiScale -- (기준 격자 안의 자리 — 넓은 화면의 검은 띠를 빼고)
	if rootX + left < 4 then
		left = 4 - rootX
	end
	frame.Position = UDim2.fromOffset(left, TIP_DOWN)
	tipFrame = frame
	-- 폰: 손가락으로 연 설명이고 풀 수 있는 칸이면 판 바로 아래 오른쪽에 「해제하기」(같은 칸이면 단추는 그대로 · 자리만)
	local BT = UI.buffTip
	if tipTouch and b.off and BT and BT.offBtn then
		local bw = BT.offBtnW or 64
		local ax, ay = 0, 0
		local okAt, d = pcall(function()
			return Hud.buffRoot.AbsolutePosition - Stage.ui.AbsolutePosition
		end)
		if okAt and typeof(d) == "Vector2" then
			ax, ay = math.floor(d.X / Stage.uiScale + 0.5), math.floor(d.Y / Stage.uiScale + 0.5)
		end
		local pos = UDim2.fromOffset(ax + left + TIP.w - bw, ay + TIP_DOWN + tipH + 2)
		if tipBtn and tipBtn.i == i then
			tipBtn.holder.Position = pos
		else
			dropTipBtn()
			local holder = Ui.group(Hud.tipLayer(), 0, 0, bw, M.button, "BuffOffBtn")
			holder.Position = pos
			holder.ZIndex = 21
			local btn = Ui.button(holder, BT.offBtn, 0, 0, bw, function()
				Hud.buffOff(i)
			end)
			btn.frame.Name = "Do_buffOff"
			tipBtn = { holder = holder, i = i }
		end
	else
		dropTipBtn()
	end
end

-- 마우스가 아직 그 칸 위에 있나(칸을 다시 지은 뒤 — 새 칸에는 MouseEnter가 오지 않을 수 있다)
local function stillOver(frame: GuiObject): boolean
	local at = game:GetService("UserInputService"):GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
	local p, s = frame.AbsolutePosition, frame.AbsoluteSize
	return at.X >= p.X and at.X < p.X + s.X and at.Y >= p.Y and at.Y < p.Y + s.Y
end

-- 버프 칸 i를 푼다(그 칸에 off가 있을 때만 — 오른쪽 클릭 · 자동 검사). 풀었으면 true
function Hud.buffOff(i: number): boolean
	local b = Hud.buffList and Hud.buffList[i]
	if b and b.off then
		Hud.hideBuffTip()
		b.off()
		return true
	end
	return false
end

function Hud.setBuffs(list)
	local cols = Hud.buffCols()
	setDrop(#list, cols)
	local key = { tostring(cols) }
	for i, b in list do
		key[i + 1] = b.pic .. ":" .. b.text .. ":" .. tostring(b.hot == true)
	end
	local sig = table.concat(key, "|")
	Hud.buffList = list
	if Hud.buffSig == sig then
		return
	end
	Hud.buffSig = sig
	-- 보던 칸의 설명을 새 글로(그 칸이 없어졌거나 마우스가 벗어났으면 닫는다)
	local function refreshTip()
		local at = Hud.tipAt
		if at then
			local item = Hud.buffs[at]
			if item and (tipTouch or stillOver(item.frame)) then
				Hud.showBuffTip(at)
			else
				Hud.hideBuffTip()
			end
		end
	end
	-- 그림 · 차례 · 강조가 그대로면(1초마다 남은 초만 바뀐다) 칸을 다시 짓지 않고 글만 바꾼다(2026-10-18 검토 — 1초마다 칸마다 7개를 만들고 지웠다)
	local shapeKey = { tostring(cols) }
	for i, b in list do
		shapeKey[i + 1] = b.pic .. ":" .. tostring(b.hot == true) .. ":" .. tostring(b.text ~= "")
	end
	local shape = table.concat(shapeKey, "|")
	if Hud.buffShape == shape and #Hud.buffs == #list then
		for i, b in list do
			local item = Hud.buffs[i]
			if item.label and item.text ~= b.text then
				item.label:set(b.text)
				item.text = b.text
			end
		end
		refreshTip()
		return
	end
	Hud.buffShape = shape
	for _, item in Hud.buffs do
		item.frame:Destroy()
	end
	table.clear(Hud.buffs)
	for i, b in list do
		local bx, by = buffAt(i, cols)
		local frame = Ui.group(Hud.buffRoot, bx, by, PIC, PIC + 14, "Buff" .. i)
		Ui.pic(frame, b.pic, 0, 0)
		if b.hot then
			local edge = Instance.new("UIStroke")
			edge.Color = C.accent
			edge.Thickness = 1
			edge.Parent = frame:FindFirstChild("Pic") or frame
		end
		local label = nil
		if b.text ~= "" then
			label = Ui.text(frame, b.text, -8, PIC + 2, PIC + 16, { align = "center", outline = true, color = if b.hot then C.gold else C.text })
		end
		-- 설명(마우스를 올리면 · 손가락으로 톡)
		local over = Instance.new("TextButton")
		over.Name = "Over"
		over.Text = ""
		over.BackgroundTransparency = 1
		over.Size = UDim2.fromOffset(PIC, PIC + 14)
		over.ZIndex = 8
		over.Parent = frame
		over.MouseEnter:Connect(function()
			if touching() then
				return -- 손가락은 Activated로만
			end
			tipTouch = false
			Hud.showBuffTip(i)
		end)
		over.MouseLeave:Connect(function()
			if Hud.tipAt == i and not tipTouch and not touching() then
				Hud.hideBuffTip()
			end
		end)
		over.Activated:Connect(function(input)
			local touch = input and input.UserInputType == Enum.UserInputType.Touch
			if touch and Hud.tipAt == i then
				Hud.hideBuffTip()
			else
				tipTouch = touch == true
				Hud.showBuffTip(i)
			end
		end)
		-- 오른쪽 클릭 = 그 버프를 푼다(2026-12-05 — 스킬의 버프 · 리퍼의 소환수 · 켜 둔 사출기: 칸의 off · boot의 paintBuffs가 단다). 누를 때의 목록에서 찾는다(칸은 그대로 두고 글만 바꾸므로)
		local right = (over :: any).MouseButton2Click -- (시험의 가짜 화면에는 없을 수 있다)
		if right then
			right:Connect(function()
				Hud.buffOff(i)
			end)
		end
		Hud.buffs[i] = { frame = frame, label = label, text = b.text }
	end
	refreshTip()
end

-- 스마트폰 단추가 켜지면 키가 적힌 칸(스킬 칸 · 메뉴 단추)은 숨긴다 — 그 자리에 손가락 단추가 온다
--  체력 덩어리는 아래 가운데로 옮긴다(왼쪽 아래에는 이동 패드가 온다 — data/ui.generated.luau의 hudTouch)
function Hud.setTouch(on: boolean)
	Hud.touch = on
	local v = if on and Hud.left and UI.hudTouchLeft and UI.hudTouchLeft.vitals then UI.hudTouchLeft.vitals elseif on and UI.hudTouch.vitals then UI.hudTouch.vitals else UI.hud.vitals -- (왼손 배치 — 2026-11-14)
	local vx = if on and Hud.legacy and UI.touchOld then UI.touchOld.vitalsX else v.x -- 예전 배치(2026-10-28)의 체력 막대 자리
	Stage.move(Hud.vitalsBox, v.at, vx, v.y) -- (옮긴 자리 · 화면 안 — 2026-11-12)
	-- 버프 자리: 스마트폰에서는 오른쪽 위의 「메뉴」 단추만큼 왼쪽으로 · 바로가기 배치는 그 판의 왼쪽(2026-11-13 — 공방 basics.js TOUCH_BAR.buffs)
	local bf = if on and Hud.bar and UI.touchBar then UI.touchBar.buffs elseif on and UI.hudTouch.buffs then UI.hudTouch.buffs else UI.hud.buffs
	Stage.move(Hud.buffRoot, bf.at, bf.x, bf.y)
	if Hud.sideRoot then -- 왼쪽 아이콘 줄(2026-11-27): PC · 폰 = 맨 왼쪽 위에서 아래로 · 왼손 배치 = 버프 줄 왼쪽에 가로로(왼쪽 세로줄은 뒤집힌 손가락 단추)
		local sd = if on and Hud.left and UI.hudTouchLeft and UI.hudTouchLeft.side then UI.hudTouchLeft.side elseif on and UI.hudTouch.side then UI.hudTouch.side else UI.hud.side
		Hud.sideDir = sd.dir or "down"
		Stage.move(Hud.sideRoot, sd.at, sd.x, sd.y)
		Hud.layoutSide()
	end
	Hud.skillRoot.Visible = not on and not Hud.locked
	for _, item in Hud.menu or {} do
		item.frame.Visible = not on
	end
end

-- 왼손 배치(2026-11-14): 체력 막대는 가운데에서 거울 자리(공방 basics.js HUDTOUCH_LEFT)
Hud.left = false
function Hud.setLeft(on: boolean)
	Hud.left = on == true
	if Hud.touch and Hud.vitalsBox then
		Hud.setTouch(true)
	end
end
-- 폰 단추 배치(2026-10-28 — 게임 설정 창): 예전 배치면 체력 막대도 그때의 자리로
Hud.legacy = false
Hud.bar = false -- 바로가기 배치(2026-11-13): 버프가 오른쪽 위 바로가기 판의 왼쪽
function Hud.setBar(on: boolean)
	Hud.bar = on == true
	if Hud.touch and Hud.vitalsBox then
		Hud.setTouch(true)
	end
end
function Hud.setLegacy(on: boolean)
	Hud.legacy = on == true
	if Hud.touch and Hud.vitalsBox then
		Hud.setTouch(true)
	end
end

-- 이벤트 단추(2026-11-26): show = 열린 이벤트가 있다 · ready = 받을 것이 있다(노란 점) · Hud.onEvent = 눌렀다(boot)
Hud.onEvent = nil :: (() -> ())?
function Hud.setEvent(show: boolean, ready: boolean)
	Hud.setSide("event", show, ready)
end

-- 왼쪽 아이콘 줄(2026-11-27): 보이는 그림만 차례로 늘어놓는다(dir "down" = 위에서 아래로 · "left" = 오른쪽에서 왼쪽으로 — 왼손 배치)
Hud.onSide = nil :: ((string) -> ())?
function Hud.layoutSide()
	local SD = UI.side
	if not (Hud.side and SD) then
		return
	end
	local n, k = 0, 0
	for _, id in SD.items do
		if Hud.side[id] and Hud.side[id].show then
			n += 1
		end
	end
	local len = math.max(SD.size, n * SD.size + math.max(0, n - 1) * SD.gap)
	local across = Hud.sideDir == "left"
	Hud.sideRoot.Size = if across then UDim2.fromOffset(len, SD.size) else UDim2.fromOffset(SD.size, len)
	for _, id in SD.items do
		local it = Hud.side[id]
		if it then
			it.frame.Visible = it.show
			if it.show then
				local at = k * (SD.size + SD.gap)
				it.frame.Position = if across then UDim2.fromOffset(len - SD.size - at, 0) else UDim2.fromOffset(0, at)
				k += 1
			end
			it.dot.Visible = it.show and it.ready
			-- 가로(왼손 배치)면 이름은 그림 아래 · 세로면 오른쪽
			if across then
				it.tip:move(-30, SD.size + 4)
			else
				it.tip:move(SD.size + 6, math.floor((SD.size - 12) / 2))
			end
		end
	end
end
-- 그 칸을 보일지 · 받을 것이 있는지(노란 점)
function Hud.setSide(id: string, show: boolean, ready: boolean)
	local it = Hud.side and Hud.side[id]
	if not it then
		return
	end
	if it.show ~= show or it.ready ~= ready then
		it.show, it.ready = show, ready
		Hud.layoutSide()
	end
end

-- 메뉴 단추를 눈에 띄게(찍을 점수가 남았을 때 등)
Hud.marks = {} :: { [string]: boolean } -- 단추마다 점이 켜져 있어야 하는가(단추를 다시 지을 때 되살린다)
Hud.onMark = nil :: (() -> ())? -- 점이 바뀌었다(boot — 폰의 「메뉴」 단추 · 바로가기 판의 점을 다시 맞춘다 · 2026-11-13)
function Hud.markMenu(id: string, on: boolean)
	local changed = Hud.marks[id] ~= on
	Hud.marks[id] = on
	if changed and Hud.onMark then
		Hud.onMark()
	end
	local item = Hud.menu and Hud.menu[id]
	if item and item.mark ~= on then
		item.mark = on
		item.dot.Visible = on
	end
end

-- 새로 생긴 메뉴 단추는 한 번 반짝인다(공방의 화면 규칙: 쓸 때가 되면 하나씩 생기고, 생길 때 한 번 반짝인다)
function Hud.flashMenu(id: string)
	local item = Hud.menu and Hud.menu[id]
	if not item or item.flashing then
		return
	end
	item.flashing = true
	task.spawn(function()
		for i = 1, 8 do
			if not item.frame.Parent then
				return
			end
			item.flash.Visible = i % 2 == 1
			task.wait(0.14)
		end
		item.flashing = false
		if item.frame.Parent then
			item.flash.Visible = false
		end
	end)
end

-- 왼쪽 아래 덩어리에 적는 내 이름
function Hud.setName(name: string)
	Hud.name:set(name)
end

-- 경험치의 % 글(소수 둘째 자리까지 — 메이플처럼)
function Hud.xpLabel(xp: number, need: number): string
	return ("%.2f%%"):format(math.clamp(xp / math.max(1, need), 0, 1) * 100)
end

-- 내 상태(서버가 보낸 것)를 그린다
-- 스킬 칸을 잠근다: 새 캐릭터는 사제에게 첫 기술을 배운 뒤에 칸이 생긴다(공방 basics.js의 UNLOCK — "스킬 칸: 사당을 나서면")
Hud.locked = false
function Hud.setLocked(on: boolean)
	if Hud.locked ~= on then
		Hud.locked = on
		Hud.skillRoot.Visible = not Hud.touch and not on
	end
	require(script.Parent.touch).setLocked(on) -- 폰의 기술 단추도(2026-12-03 점검)
end

-- 체력 바를 효과의 상태대로 그린다
function Hud.drawHp()
	local st, I = Hud.hpFx, Hud.hpIn
	if st.fill == nil then
		return
	end
	local function px(v: number): number
		return math.floor(I.w * math.clamp(v, 0, 1) + 0.5)
	end
	Hud.hp:set(st.fill)
	do -- 보호막 · 받는 피해 감소(2026-12-10): 지금의 체력(st.to) 끝에서부터
		local g = Hud.hpGuard or { s = 0, e = 0 }
		local x, sw, ew = HpFx.cells(I.w, st.to, g.s, g.e)
		Hud.hpShield.Position = UDim2.fromOffset(1 + x, 1)
		Hud.hpShield.Size = UDim2.fromOffset(sw, I.h)
		Hud.hpCut.Position = UDim2.fromOffset(1 + x + sw, 1)
		Hud.hpCut.Size = UDim2.fromOffset(ew, I.h)
	end
	Hud.hpLag.Size = UDim2.fromOffset(if st.lag > st.fill then px(st.lag) else 0, I.h)
	Hud.hpGain.Size = UDim2.fromOffset(if st.gain > st.fill then px(st.gain) else 0, I.h)
	Hud.hpFlash.BackgroundColor3 = if st.kind == "heal" then Hud.hpFlashHeal else Color3.new(1, 1, 1)
	Hud.hpFlash.BackgroundTransparency = 1 - HpFx.F.flashA * st.flash / HpFx.F.flash
	local text, up = HpFx.deltaText(st)
	Hud.hpDelta:set(text or "")
	if text then
		Hud.hpDelta:color(if st.delta > 0 then C.green else C.red)
		Hud.hpDelta:move(0, Hud.layout().hpY - M.small - 1 - up)
	end
end

-- 강화된 스킬의 칸이 빛난다(2026-11-04 사용자 "강화된 스킬들은 퀵슬롯에서 빛나는거야" — 살라맨더: 열기가 가득하면 사냥기 · 보스기). 장마다 boot가 부른다.
--  on = 빛나는 때인가 · color = 직업의 색(0xRRGGBB). 빛나는 칸 = 놓인 것이 Hud.glowable(boot가 넣는다)인 칸. 숨(glowK 0 ~ 1)은 Hud.step이 흘린다 — 폰의 칸 단추도 이 값을 쓴다(touch.luau)
Hud.glowOn, Hud.glowColor, Hud.glowK, Hud.glowT = false, C.accent, 0, 0
Hud.glowable = nil :: ((string) -> boolean)?
function Hud.setGlow(on: boolean, color: number)
	if on then
		Hud.glowColor = Color3.fromRGB(bit32.band(bit32.rshift(color, 16), 255), bit32.band(bit32.rshift(color, 8), 255), bit32.band(color, 255))
	end
	Hud.glowOn = on
	for _, slot in Hud.slots or {} do
		local lit = on and slot.what ~= false and Hud.glowable ~= nil and Hud.glowable(slot.what)
		if lit ~= slot.glow then
			slot.glow = lit
			slot.light.Visible = lit
			for _, e in slot.edges do
				e.Visible = lit
				e.BackgroundColor3 = Hud.glowColor
			end
		end
	end
end

-- 장마다(boot의 그리는 고리가 부른다): 체력 바의 효과를 흘려보낸다
Hud.READY_T = 0.3 -- 다시 쓰기가 끝난 칸이 하얗게 번쩍이는 시간(초)
-- 출현을 기다리는 보스의 남은 시간 글(없으면 "") — shared/lune/sim/reveal.luau · 화면은 서버가 보낸 출현 시각(boot의 Reveal)
function Hud.revealLine(): string
	local Reveal = require(lune.sim.reveal)
	local WD = require(lune.sim.weekly).DATA
	local best, bestLeft = nil, math.huge
	for _, b in WD.bosses do
		local left = Reveal.left(b.id)
		if b.reveal and left and left > 0 and left < bestLeft then
			best, bestLeft = b, left
		end
	end
	if not best then
		return ""
	end
	return Format.fill(WD.words.revealHud, { name = best.name, t = Reveal.clockText(bestLeft) })
end

function Hud.step(dt: number)
	if Hud.reveal then
		local line = Hud.revealLine()
		if line ~= Hud.revealText then
			Hud.revealText = line
			Hud.reveal:set(line)
		end
	end
	local st = Hud.hpFx
	if st and not HpFx.idle(st) then
		HpFx.step(st, dt)
		Hud.drawHp()
	end
	local GL = Quick.DATA.glow
	Hud.glowT += dt
	Hud.glowK = 0.5 + 0.5 * math.sin(Hud.glowT * GL.speed)
	for _, slot in Hud.slots or {} do
		if slot.readyT > 0 then
			slot.readyT = math.max(0, slot.readyT - dt)
			slot.ready.Visible = slot.readyT > 0
			slot.ready.BackgroundTransparency = 1 - 0.6 * slot.readyT / Hud.READY_T
		end
		if slot.glow then -- 강화된 스킬: 숨 쉬듯(Hud.setGlow)
			slot.light.BackgroundTransparency = 1 - (GL.light[1] + (GL.light[2] - GL.light[1]) * Hud.glowK)
			for _, e in slot.edges do
				e.BackgroundTransparency = 1 - (GL.edgeA[1] + (GL.edgeA[2] - GL.edgeA[1]) * Hud.glowK)
			end
		end
	end
end

-- 다른 캐릭터로 들어왔다: 앞 캐릭터의 체력과 견주어 효과가 뜨지 않게 처음으로 돌린다
function Hud.resetHp()
	Hud.hpFx = HpFx.new()
	if Hud.hpDelta then
		Hud.hpDelta:set("")
		Hud.hpFlash.BackgroundTransparency = 1
		Hud.hpLag.Size = UDim2.fromOffset(0, Hud.hpIn.h)
		Hud.hpGain.Size = UDim2.fromOffset(0, Hud.hpIn.h)
	end
end

-- 경험치 줄의 설명: 덩어리(box) 위에 — 지금 / 필요한 경험치(%) · 다음 레벨까지
Hud.xpTip = nil :: Frame?
Hud.xpTipBox = nil :: Instance? -- 설명 판이 붙는 칸(판은 맨 위 층에 있어 판의 Parent가 칸이 아니다 — 2026-11-07)
Hud.lastXp = nil :: { xp: number, need: number, level: number }?
function Hud.hideXpTip()
	if Hud.xpTip then
		Hud.xpTip:Destroy()
		Hud.xpTip = nil
	end
end
function Hud.xpTipText(xp: number, need: number, level: number)
	local W = UI.xpTip
	local pct = ("%.2f"):format(math.clamp(xp / math.max(1, need), 0, 1) * 100)
	return { kind = "main", title = W.title, tag = "Lv." .. level, lines = { Format.fill(W.now, { xp = Format.comma(xp), need = Format.comma(need), pct = pct }), Format.fill(W.left, { n = Format.comma(math.max(0, need - xp)) }) } }
end
function Hud.showXpTip(box: Instance)
	Hud.hideXpTip()
	local x = Hud.lastXp
	if not x then
		return
	end
	Hud.xpTipBox = box
	local frame, h = Hud.tipPanel(box, Hud.xpTipText(x.xp, x.need, x.level), "XpTip")
	frame.Position = UDim2.fromOffset(0, -h - 6)
	Hud.xpTip = frame
end

-- 체력의 글 · 띠(내 상태가 올 때 · 체력만 찼을 때 — 2026-12-08 Hp 패킷)
--  shield · cut = 보호막 · 받는 피해 감소(2026-12-10 — 바에 그 수치만큼 잇고, 보호막은 글에도 「지금+보호막/최대」)
function Hud.setHp(hp: number, maxHp: number, shield: number?, cut: number?)
	local r, s, e = HpFx.guard(hp, maxHp, shield, cut)
	Hud.hpGuard = { s = s, e = e }
	Hud.hpText:set(Format.hp(hp, maxHp, Hud.hpTextWidth, Ui.measure, shield))
	HpFx.set(Hud.hpFx, math.clamp(r, 0, 1), hp) -- 띠는 Hud.step이 효과와 함께 그린다
	Hud.drawHp()
end

function Hud.setSelf(me)
	Hud.lastXp = { xp = me.xp, need = me.need, level = me.level }
	if Hud.xpTip then
		Hud.showXpTip(Hud.xpTipBox :: Instance) -- 떠 있는 동안 경험치가 오르면 새 수로
	end
	local level = "Lv." .. me.level
	Hud.level:set(level)
	Hud.name:move(Ui.measure(level) + V.nameGap, V.nameY) -- 이름은 레벨 글 바로 뒤에
	Hud.name.label:SetMaxWidth(UI.hud.vitals.w - Ui.measure(level) - V.nameGap, 1)
	Hud.setHp(me.hp, me.maxHp, me.shield, me.cut)
	Hud.xp:set(me.xp / math.max(1, me.need))
	Hud.xpText:set(Hud.xpLabel(me.xp, me.need))
	Hud.markMenu("stat", me.ap > 0)
	Hud.markMenu("skill", me.sp > 0)
end

return Hud
