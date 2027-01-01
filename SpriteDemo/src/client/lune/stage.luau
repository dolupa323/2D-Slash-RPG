-- 게임 화면의 틀. 층이 둘이다(사용자 2026-10-07: 산나비 계열 도트 게임의 방식 — "훌룡합니다. 하지만 글씨비율은 좀더 작아야합니다"):
--   view = 게임 세계. 384x216도트를 화면에 들어가는 가장 큰 정수 배율로 키워 가운데에 놓는다(도트가 뭉개지지 않게).
--   ui   = 화면의 글씨와 틀. 게임의 도트보다 고운 격자에 따로 그린다 — 1080p에서 960x540(한 점이 화면 2픽셀. 게임의 도트는 5픽셀).
--          격자의 크기는 창 크기에 따라 768x432부터 1152x648까지 달라진다. 그래서 그 안의 것은 화면의 구석(위 · 아래 / 왼쪽 · 가운데 · 오른쪽)에 붙여 놓는다.
--  배율은 층마다 UIScale 하나로 건다 — 그 아래의 모든 것은 그 층의 좌표(1 = 한 점)를 그대로 쓴다.
--  작은 화면(스마트폰): 게임 세계를 정수 배율로만 키우면 화면 높이가 432보다 낮은 폰에서는 1배(384x216)가 되고, 화면 틀의 격자도 384x216이 되어
--   960x540을 기준으로 짠 화면의 칸들이 서로 겹쳐 화면을 다 덮는다(사용자 2026-10-08: "모바일에서 거의 플레이가 불가능한 수준 … ui가 전면을 다가리는").
--   그래서 2배가 안 되는 화면에서는 정수 배율을 버리고 화면에 꽉 차게 키운다 — 화면 틀의 격자는 가장 작은 격자(768x432) 그대로다(화면 틀의 한 점 = 게임 도트의 반).
--  Studio에서 스마트폰 화면을 흉내 내려면 화면 틀(LuneStage)의 속성 Screen = "844x390"처럼 준다(그 크기의 화면인 것처럼 가운데에 그린다). 손가락 단추는 속성 Touch = true.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(ReplicatedStorage.shared.lune.config.game)
local UI = require(ReplicatedStorage.shared.lune.data["ui.generated"])

local Stage = {}
Stage.KEYBOARD_WAIT = 0.6 -- 화면 키보드가 내려가는 동안(글 칸에서 손을 뗀 뒤 이 초 동안) 화면 맞추기를 미룬다(2026-11-19 — 아래 fit)
Stage.CHECK_EVERY = 0.5 -- 화면의 크기가 바뀌었는데 다시 맞추지 못한 것이 있는지 보는 틈(초 — 2026-12-23 S846 · 아래 fit)
Stage.scale = 1 -- 게임 세계의 배율(화면 픽셀 / 게임 도트)
Stage.uiScale = 1 -- 화면 틀의 배율(화면 픽셀 / 화면 틀의 한 점)
Stage.ratio = 1 -- 게임 도트 하나가 화면 틀의 몇 점인가(1080p에서 2.5)
Stage.uiW, Stage.uiH = UI.grid.w, UI.grid.h -- 지금 화면 틀의 격자
Stage.REF_W, Stage.REF_H = UI.grid.w, UI.grid.h -- 자리를 적을 때의 기준 격자(960x540)
Stage.buffDrop = 0 -- 버프 줄이 두 줄이 되어 아래로 내려온 만큼(화면 틀의 점 — hud.luau Hud.setBuffs가 정한다 · 그 아래에 놓이는 판들이 본다: 2026-12-29 S884)
Stage.buffArea = nil :: { x: number, y: number, w: number, h: number }? -- 버프가 놓인 네모(화면 틀의 점 — 줄이 준 뒤에도 잠깐은 그대로 · 버프가 없으면 nil): 위 가운데의 판들이 이것을 피한다(Stage.underBuffs · 2027-01-02 S945)
Stage.insetLeft = 0 -- 화면 왼쪽 위의 Roblox 기본 단추 무리(로고 · 메뉴 · 채팅 · 마이크)가 끝나는 오른쪽 끝(화면 틀의 점 — GuiService.TopbarInset · 2026-12-01 밤 유저 제보 「모바일 채팅 ui」: 폰의 「채팅」 단추가 그 밑에 가려졌다)
Stage.insetTop = 0 -- 화면 왼쪽 위의 Roblox 기본 단추(메뉴 · 채팅)가 가리는 높이(화면 틀의 점) — 왼쪽 위에 붙는 것은 이만큼 내려 놓는다
-- 게임 세계를 정수 배율로 키워 화면보다 커졌을 때 잘려 안 보이는 만큼(아래 scalesFor의 「(다)」 — 2026-12-18 S798h). 잘리지 않으면 0
Stage.CUT_MAX = 0.08 -- 가로 · 세로 어느 쪽이든 게임 세계의 이 몫보다 많이 잘리게 되면 자르지 않는다 [제가 정한 것 — 8%: 1080p 최대화 창은 6.5%]
Stage.cutX, Stage.cutY = 0, 0 -- 왼쪽 · 위에서 잘린 만큼(화면 틀의 점 — 게임 세계의 자리를 화면 틀의 자리로 바꿀 때 뺀다: overlay.luau)
Stage.cutPxX, Stage.cutPxY = 0, 0 -- 같은 것(화면 픽셀)

local resized = {} -- 격자가 바뀌었을 때 부를 것들

-- 게임 세계의 배율 s에서 화면 틀의 배율: 격자의 높이가 540에 가장 가깝게(s 2 · 3 → 1, 4 · 5 · 6 → 2, 7 · 8 → 3 …)
function Stage.uiScaleFor(s: number): number
	return math.max(1, math.floor(0.4 * s + 0.5))
end

-- 화면 크기(w x h)에서의 두 배율: 게임 세계의 배율, 화면 틀의 배율.
--  2배 이상 들어가는 화면: 게임 세계는 들어가는 가장 큰 정수 배율(도트가 뭉개지지 않게), 화면 틀은 uiScaleFor.
--  그보다 작은 화면(스마트폰): 게임 세계를 화면에 꽉 차게(소수 배율), 화면 틀의 격자는 가장 작은 격자 그대로(게임 도트 하나 = 화면 틀의 두 점).
--  touch = 손가락으로 하는 화면(태블릿 — 2026-10-23 사용자 "아이패드로 플레이할때 불편하다고하네"): 정수 배율로는 화면을 6% 넘게 비우면(10.2인치 iPad 1080x810 → 2배 = 화면의 38%)
--   폰처럼 꽉 차게 키운다 · 화면 틀은 기준 격자(960x540). [제가 정한 것 — 6%]
--  PC(2026-12-07 S667 — 사용자 "지금 게임 들어가면 f11키를 굳이 눌러야 확대가되거든? 그냥 처음부터 확대로시작하게해줘 … 게임 내부공간을 말하는거야"):
--   전에는 PC를 늘 정수 배율로만 키웠다 — 최대화한 창(1920x1080 화면에서 창 안쪽 약 1916x1010)은 5배가 들어가지 않아 4배(1536x864)로 떨어져 둘레가 검게 비었고,
--   F11(전체 화면 1920x1080)을 눌러야 5배로 꽉 찼다. 이제 PC도 태블릿과 같은 규칙: 정수 배율로 화면을 6% 넘게 비우면 창에 꽉 차게(소수 배율 — 약 4.68배 · 1796x1010) 키운다.
--   1080p · 4K 전체 화면처럼 정수 배율이 꽉 차는 화면은 전과 같다(1440p 전체 화면은 6배 — 화면의 90% — 에서 6.67배로 꽉 찬다 · 768p 노트북은 3배에서 3.56배로). 창의 가로세로 비가 16:9가 아니면 남는 쪽(좌우 또는 위아래)의 띠는 남는다(게임 화면을 자르지 않는다).
--   화면 틀(글씨 · 창)은 PC의 규칙 그대로 가장 큰 격자(1152 x 648)에 맞춘다. [제가 정한 것 — 6% · 자르지 않고 띠를 남김]
--  PC 「(다)」(2026-12-18 S798h — 사용자 "그럼 다 로 진행해봐"): 소수 배율로 꽉 채우면 게임의 점 하나가 화면에서 4화소 · 5화소로 섞여(4.68배) 그림이 찌그러져 보였다(보스가 가장 눈에 띈다).
--   → 한 단계 큰 정수 배율로 키우고 화면 밖으로 넘치는 둘레를 자른다: 최대화한 창 1916x1010 = 5배(1920x1080) — 게임 세계의 위 7점 · 아래 7점이 안 보이고 좌우는 2화소씩.
--   글씨 · 창(화면 틀)은 보이는 판 안에 그대로 놓인다(잘리지 않는다). 자르는 몫이 CUT_MAX를 넘는 창(768p 노트북 전체 화면 1366x768 — 4배면 11%)은 전처럼 꽉 채운다.
--   세 번째 값 = 자르는가. 터치(태블릿 · 폰)는 전과 같다 [제가 정한 것 — 터치 단추가 게임 세계의 자리에 놓여 있어 자르지 않는다]
function Stage.scalesFor(w: number, h: number, touch: boolean?): (number, number, boolean?)
	local fitScale = math.min(w / G.VIEW_W, h / G.VIEW_H)
	if fitScale >= 2 then
		local s = math.floor(fitScale)
		if touch and s < fitScale * 0.94 then
			return fitScale, fitScale * G.VIEW_W / UI.grid.w
		end
		if not touch and s < fitScale * 0.94 then
			local c = s + 1
			local hideX, hideY = math.max(0, 1 - w / (G.VIEW_W * c)), math.max(0, 1 - h / (G.VIEW_H * c))
			if math.max(hideX, hideY) <= Stage.CUT_MAX then
				return c, math.max(1, c * G.VIEW_W / UI.grid.max.w), true -- (다) 정수 배율로 키우고 둘레를 자른다 · 화면 틀 = 같은 배율의 전체 화면과 같은 크기
			end
			return fitScale, math.max(1, fitScale * G.VIEW_W / UI.grid.max.w) -- (PC의 창: 꽉 차게 · 화면 틀 = 가장 큰 격자 — S667)
		end
		if not touch then
			-- PC(2026-12-03 사용자 "Pc기준 ui너무크다"): 화면 틀을 가장 큰 격자(UI.grid.max — 1152 x 648)에 맞춘다 — 1080p = 1.67배(전: 2배 · 960 x 540 — UI가 83%로) ·
			--  900p = 1.33배(전: 2배 · 768 x 432) · 1440p = 2배(전과 같다) · 4K = 3.33배(전: 4배). 768p 노트북 = 1배(전과 같다 — 1보다 작게는 하지 않는다).
			--  정수가 아닌 배율이라 글자 점이 1 ~ 2화소로 조금 고르지 않을 수 있다(태블릿 · 폰은 전부터 그렇게 그린다). 터치 PC는 손가락 단추가 작아지지 않게 전과 같다(아래) — 제가 정한 것
			return s, math.max(1, s * G.VIEW_W / UI.grid.max.w)
		end
		return s, Stage.uiScaleFor(s)
	end
	local s = math.max(0.5, fitScale)
	return s, s * G.VIEW_W / UI.grid.min.w
end

function Stage.init()
	-- Roblox가 기본으로 띄우는 것 가운데 이 게임이 쓰지 않는 것을 끈다.
	--  참가자 목록은 보이지 않을 때에도 화면 오른쪽 위를 덮어 그 자리의 단추(스마트폰 메뉴 · 창의 닫기)를 가로챈다.
	--  기본 조이스틱 · 뛰기 단추는 우리 터치 단추(touch.luau)와 겹친다. 채팅은 그대로 둔다.
	pcall(function()
		for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
			StarterGui:SetCoreGuiEnabled(kind, false)
		end
		GuiService.TouchControlsEnabled = false
		-- 스마트폰은 가로 화면으로만 쓴다(세로로 세우면 게임 화면이 화면 폭에 맞춰 아주 작아진다)
		Players.LocalPlayer:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "LuneStage"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 0
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Stage.gui = gui -- (먼저 — 처음 맞출 때 Touch 속성을 본다: Stage.touchLike)

	-- 게임 화면 밖(배율이 딱 맞지 않을 때의 가장자리)은 검게 덮는다
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
	back.BorderSizePixel = 0
	back.Parent = gui

	-- 틀(holder)은 화면의 정수 점 자리에 놓는다(가운데가 반 점에 걸리면 도트가 어긋난다). 그 안의 층에만 배율을 건다
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.ClipsDescendants = true
	holder.Parent = gui

	local view = Instance.new("Frame")
	view.Name = "View"
	view.Size = UDim2.fromOffset(G.VIEW_W, G.VIEW_H)
	view.BorderSizePixel = 0
	view.Parent = holder

	local viewScale = Instance.new("UIScale")
	viewScale.Parent = view

	local ui = Instance.new("Frame")
	ui.Name = "Ui"
	ui.BackgroundTransparency = 1
	ui.BorderSizePixel = 0
	ui.ZIndex = 10
	ui.Parent = holder

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = ui

	local keyboardUntil = 0 -- 이때까지는 다시 맞추지 않는다(화면 키보드가 내려가는 동안 — 아래)
	-- 마지막으로 맞춘 화면의 크기(2026-12-23 S846 — 디스코드 제보 「엄」: 폰에서 게임 화면이 왼쪽 아래에 작게 나오고 나머지가 검었다):
	--  사진(2868 x 1320 = 956 x 440점)의 게임 화면은 왼쪽 62 · 위 306 · 폭 440점 — 그 폰을 세로로 세운 화면(440 x 860)에서 fit이 내는 값과 같다.
	--  폰을 세로로 든 채 들어오면 처음 맞출 때 화면이 아직 세로이고, 가로로 돌아간 뒤의 다시 맞추기가 아래의 「화면 키보드가 떠 있으면 미룬다」에 걸리거나
	--  (Roblox 앱의 검색 칸에서 막 들어온 때) 크기 바뀜을 놓치면 세로에서 잰 자리 그대로 남았다. 미룬 맞추기를 다시 부르는 것은 키보드가 내려갔다는 신호뿐이었다.
	--  → ① 화면이 세로 ↔ 가로로 돌아갔으면 키보드와 상관없이 맞춘다(키보드는 높이만 줄인다) ② 0.5초마다 크기를 견줘 다르면 다시 맞춘다(미룬 것도 이때)
	local fitted: Vector2? = nil
	local function fit()
		-- 손가락 화면에서 글 칸을 쓰는 동안은 다시 맞추지 않는다(2026-11-11 밤 — 사용자: "모바일에서 경매장 액수라던지 뭐 다른 숫자를 입력해야하는 소요가 생기면 그냥 와다다 ui 가 꺼져버리는 버그"):
		--  글 칸을 누르면 화면 키보드가 올라오며 화면 틀의 크기 · Roblox 단추 띠의 높이가 바뀐다 → 배율 · 띠가 달라졌다고 보고 onResize를 불러 창을 모두 닫았다(ui/windows.luau).
		--  키보드가 떠 있는 동안은 그대로 두고, 칸에서 손을 떼면(TextBoxFocusReleased — 아래) 그때 한 번 맞춘다: 키보드가 내려가 크기가 돌아와 있으면 바뀐 것이 없어 창이 그대로다
		--  2026-11-19(사용자: "쿠폰 ui에서 쿠폰쓰고 확인 누르면 그대로 창이 꺼져버리네"): 화면 키보드의 「확인」을 누르면 칸에서 손이 먼저 떼이고 키보드는 그 뒤에 내려간다 —
		--  손을 뗀 바로 그때 맞추면 화면 크기가 아직 키보드에 줄어든 채라 배율이 바뀐 것으로 보고 창을 모두 닫았다(쿠폰의 결과 글도 못 봤다).
		--  → 키보드가 보이는 동안(OnScreenKeyboardVisible) · 손을 뗀 뒤 KEYBOARD_WAIT초 동안은 맞추지 않고, 그 뒤에 한 번 맞춘다(크기가 돌아와 있으면 바뀐 것이 없어 창이 그대로다)
		local real = gui.AbsoluteSize
		local turned = fitted == nil or ((fitted :: Vector2).X > (fitted :: Vector2).Y) ~= (real.X > real.Y) -- (처음이거나 화면이 돌아갔다 — 위 ①)
		if not turned and Stage.touchLike() and (UserInputService:GetFocusedTextBox() ~= nil or UserInputService.OnScreenKeyboardVisible or os.clock() < keyboardUntil) then
			return
		end
		fitted = real
		local size = real
		local fake = gui:GetAttribute("Screen")
		if typeof(fake) == "string" then
			local fw, fh = fake:match("^(%d+)x(%d+)$")
			if fw and fh then
				size = Vector2.new(math.min(real.X, tonumber(fw) :: number), math.min(real.Y, tonumber(fh) :: number))
			end
		end
		local s, us, cut = Stage.scalesFor(size.X, size.Y, Stage.touchLike())
		local hw, hh = math.floor(G.VIEW_W * s + 0.5), math.floor(G.VIEW_H * s + 0.5)
		-- 보이는 판: 게임 세계를 화면보다 크게 키웠으면(「(다)」 — 둘레를 자른다) 화면의 크기까지 · 잘린 만큼은 양쪽에 반씩
		local vw, vh = hw, hh
		if cut then
			vw, vh = math.min(hw, math.floor(size.X)), math.min(hh, math.floor(size.Y))
		end
		local cpx, cpy = math.floor((hw - vw) / 2), math.floor((hh - vh) / 2)
		local uiW, uiH = G.VIEW_W * s / us, G.VIEW_H * s / us
		if cut then
			uiW, uiH = math.floor(vw / us), math.floor(vh / us) -- (화면 틀 = 보이는 판 — 글씨 · 창이 잘린 곳에 놓이지 않는다)
		end
		local changed = s ~= Stage.scale or us ~= Stage.uiScale or uiW ~= Stage.uiW or uiH ~= Stage.uiH or cpx ~= Stage.cutPxX or cpy ~= Stage.cutPxY
		local scaled = changed -- (배율 · 격자가 정말 바뀌었는가 — onResize의 fn에 넘긴다: 창은 이때만 닫는다 · 2026-11-11 밤)
		Stage.scale, Stage.uiScale, Stage.ratio = s, us, s / us
		Stage.uiW, Stage.uiH = uiW, uiH
		Stage.cutPxX, Stage.cutPxY = cpx, cpy
		Stage.cutX, Stage.cutY = cpx / us, cpy / us
		viewScale.Scale = s
		view.Position = UDim2.fromOffset(-cpx, -cpy)
		uiScale.Scale = us
		ui.Size = UDim2.fromOffset(Stage.uiW, Stage.uiH)
		holder.Size = UDim2.fromOffset(vw, vh)
		local top = math.floor((real.Y - vh) / 2)
		local left = math.floor((real.X - vw) / 2)
		holder.Position = UDim2.fromOffset(left, top)
		-- Roblox 기본 단추의 띠(화면 위 58픽셀쯤)가 게임 화면의 위쪽을 얼마나 덮는가
		local okInset, inset = pcall(function()
			return GuiService:GetGuiInset()
		end)
		local insetWas = Stage.insetTop
		Stage.insetTop = if okInset then math.max(0, math.ceil((inset.Y - top) / us)) else 0
		local okBar, bar = pcall(function()
			return GuiService.TopbarInset
		end)
		local leftWas = Stage.insetLeft
		Stage.insetLeft = if okBar and bar then math.max(0, math.ceil((bar.Min.X - left) / us)) else 0
		changed = changed or Stage.insetLeft ~= leftWas
		changed = changed or Stage.insetTop ~= insetWas -- (배율이 같아도 창의 높이가 바뀌어 Roblox 단추 띠가 덮는 높이가 바뀌면 다시 놓는다 — 달빛 상점의 윗줄: 2026-11-10)
		if changed then
			for _, fn in resized do
				fn(scaled) -- scaled = 배율이 바뀌었다(false = Roblox 단추 띠만 — 다시 놓기만 하면 된다)
			end
			if scaled then
				Stage.replaceMoved() -- 옮겨 둔 판을 새 격자에서 다시 놓는다(S832 — 아래)
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	gui:GetAttributeChangedSignal("Screen"):Connect(fit)
	-- 글 칸에서 손을 뗐다: 쓰는 동안 미뤄 둔 맞추기를 한 번(키보드가 내려가며 크기가 바뀌는 것보다 먼저 오면 그 크기 바뀜이 다시 부른다 — 2026-11-11 밤)
	--  2026-11-19: 바로가 아니라 키보드가 다 내려간 뒤에(KEYBOARD_WAIT초 — 그 사이의 크기 바뀜도 건너뛴다) · 키보드가 사라졌다는 신호에도 한 번
	local function later()
		keyboardUntil = os.clock() + Stage.KEYBOARD_WAIT
		task.delay(Stage.KEYBOARD_WAIT + 0.05, fit)
	end
	UserInputService.TextBoxFocusReleased:Connect(later)
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(function()
		if not UserInputService.OnScreenKeyboardVisible then
			later()
		end
	end)
	Stage.refit = fit -- 터치인가가 바뀌면(touch.luau) 다시 맞춘다
	fit()
	task.spawn(function() -- 화면의 크기가 마지막으로 맞춘 것과 다르면 다시 맞춘다(위 ② — 같으면 아무것도 하지 않는다)
		while gui.Parent do
			task.wait(Stage.CHECK_EVERY)
			if gui.AbsoluteSize ~= fitted then
				fit()
			end
		end
	end)

	Stage.gui = gui
	Stage.view = view
	Stage.ui = ui
	return Stage
end

-- 손가락으로 하는 화면인가(터치 단추를 켜는 판단 — touch.luau · countBox.luau가 같이 쓴다). 2026-10-23:
--  전에는 TouchEnabled and not KeyboardEnabled — iPad에 키보드 케이스를 끼우면 KeyboardEnabled가 켜져 터치 단추가 아예 나오지 않았을 수 있다.
--  → Roblox의 PreferredInput(마지막으로 쓴 입력 — 터치를 쓰면 Touch)이 있으면 그것으로. Studio에서는 화면 틀의 속성 Touch(true · false)가 앞선다
function Stage.touchLike(): boolean
	local forced = if Stage.gui then Stage.gui:GetAttribute("Touch") else nil
	if forced ~= nil then
		return forced == true
	end
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end)
	if ok then
		return pref
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- 화면 틀의 격자가 바뀌면(창 크기가 바뀌어 배율이 달라지면) fn을 부른다
-- 돌려주는 것: 그 함수를 빼는 함수(화면을 닫을 때 — 2026-10-18 검토: 캐릭터 고르기를 열 때마다 하나씩 쌓여 닫힌 화면을 붙들고 있었다)
function Stage.onResize(fn: (scaled: boolean?) -> ()): () -> () -- (scaled = 배율이 바뀌었는가 — false면 Roblox 단추 띠만 바뀌었다: 2026-11-11 밤)
	table.insert(resized, fn)
	return function()
		local i = table.find(resized, fn)
		if i then
			table.remove(resized, i)
		end
	end
end

-- 도트 좌표에 놓는 그림 한 장(도트 그림용 설정)
function Stage.image(parent: Instance, name: string, image: string, w: number, h: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ScaleType = Enum.ScaleType.Stretch
	label.Size = UDim2.fromOffset(w, h)
	label.Image = image
	label.Parent = parent
	return label
end

-- 그림을 담는 빈 틀(겹치는 차례를 틀 단위로 정한다)
function Stage.group(parent: Instance, name: string, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

-- 화면 틀의 층에 놓는 자리. at = 붙는 구석("tl" · "tc" · "tr" · "bl" · "bc" · "br"), (x, y) = 기준 격자(960x540)에서의 자리.
--  격자가 달라져도 그 구석에서의 거리가 같게 놓인다. 돌려주는 틀 안에서는 (0, 0)부터 그대로 쓴다.
function Stage.atPosition(at: string, x: number, y: number): UDim2
	local fy = if at:sub(1, 1) == "b" then 1 else 0
	local side = at:sub(2, 2)
	local fx = if side == "r" then 1 elseif side == "c" then 0.5 else 0
	-- 왼쪽 위에 붙는 것은 Roblox 기본 단추 아래로 내린다
	local down = if at == "tl" then Stage.insetTop else 0
	return UDim2.new(fx, x - Stage.REF_W * fx, fy, y - Stage.REF_H * fy + down)
end

-- ---------- 옮긴 자리 · 화면 안으로(2026-11-12 사용자: "지금 채팅창처럼 모든 ui 가 끌어서 자리를 옮길수 있어야해 지금 모바일에서 잘려보이는경우 엄청많아") ----------
--  Stage.moved[판의 이름] = 처음 자리에서 옮긴 만큼 { x, y }(화면 틀의 점) — 「UI 배치」(ui/arrange.luau) · 창의 제목 줄 끌기(ui/windows.luau)가 고치고,
--   계정의 화면 설정에 기기 종류(pc · touch)마다 저장한다(viewOpts.luau ViewOpts.ui · sim/account.luau sound.ui).
--  Stage.fit = 판이 화면 밖으로 나가지 않게: 화면 틀보다 작은 판은 화면 안으로 민다(폰의 작은 격자 768x432에서 기준 격자 960x540으로 놓은 판의 끝이 잘려 보였다) ·
--   화면보다 큰 판(배경 · 덮개)은 그 쪽으로는 그대로 둔다
Stage.moved = {} :: { [string]: { x: number, y: number, gw: number?, gh: number? } } -- (gw · gh = 옮길 때의 격자 — 아래 Stage.movedOffset)
Stage.placed = {} :: { [string]: any } -- [이름] = { frame, at, x, y, w, h } — 마지막으로 놓인 판(「UI 배치」가 끌 판을 찾는다)
local function anchorOf(at: string): (number, number, number)
	local fy = if at:sub(1, 1) == "b" then 1 else 0
	local side = at:sub(2, 2)
	local fx = if side == "r" then 1 elseif side == "c" then 0.5 else 0
	return fx, fy, if at == "tl" then Stage.insetTop else 0
end
function Stage.fit(at: string, x: number, y: number, w: number, h: number): (number, number)
	local fx, fy, down = anchorOf(at)
	local left = fx * Stage.uiW + x - Stage.REF_W * fx
	local top = fy * Stage.uiH + y - Stage.REF_H * fy + down
	if w <= Stage.uiW then
		x += math.clamp(left, 0, Stage.uiW - w) - left
	end
	if h <= Stage.uiH then
		y += math.clamp(top, 0, Stage.uiH - h) - top
	end
	return x, y
end
-- 느슨하게 화면 안으로(창을 끌 때 — 2026-11-12 사용자: "창 끌어다 자리 바꾸는거 모바일에서 어느정도 터치보정이 되어야해 영역밖으로 끌어다놓는다고하면 바로 제자리로 돌아가는게 너무판정이 빡세다"):
--  창 전체가 아니라 — 위의 제목 줄(keepH)은 늘 화면 안 · 오른쪽 끝(닫기 X가 있다)은 화면 안 · 왼쪽과 아래로는 keepW · keepH만 남으면 화면 밖으로 나가도 된다
function Stage.fitLoose(at: string, x: number, y: number, w: number, h: number, keepW: number, keepH: number): (number, number)
	local fx, fy, down = anchorOf(at)
	local left = fx * Stage.uiW + x - Stage.REF_W * fx
	local top = fy * Stage.uiH + y - Stage.REF_H * fy + down
	local lo, hi = -(w - keepW), Stage.uiW - w
	if hi >= lo then
		x += math.clamp(left, lo, hi) - left
	end
	local tlo, thi = 0, Stage.uiH - keepH
	if thi >= tlo then
		y += math.clamp(top, tlo, thi) - top
	end
	return x, y
end

-- 옮긴 만큼을 지금의 격자에서 쓸 값으로(2026-12-21 S831 — 디스코드 제보 「화면 크게하면 두개가 겹쳐보여요!」):
--  옮긴 만큼은 그 판이 붙는 구석(at)에서 잰 거리라, 판을 화면의 반대쪽으로 옮겨 두면(아래에 붙는 메뉴 단추 줄을 맨 위로) 격자의 높이가 바뀔 때(창 606 → 전체 화면 648점)
--  그 판만 반대쪽 구석을 따라 움직여, 위에 붙어 제자리에 있는 판(버프 줄)과 겹쳤다.
--  → 옮길 때의 격자(gw x gh)를 같이 적어 두고, 그때 판의 한가운데가 놓인 쪽(가로 · 세로를 셋으로 나눠 왼쪽 · 가운데 · 오른쪽 / 위 · 가운데 · 아래)을 기준으로 다시 잰다:
--   위쪽에 놓아 둔 판은 격자가 달라져도 위에서의 거리가 같다. 놓인 쪽이 붙는 구석과 같으면(대부분) 전과 똑같다. gw가 없는 것(창의 자리)은 전 그대로
local function third(c: number): number
	return if c < 1 / 3 then 0 elseif c > 2 / 3 then 1 else 0.5
end
function Stage.movedOffset(off: any, at: string, x: number, y: number, w: number, h: number): (number, number)
	if not off then
		return 0, 0
	end
	local gw, gh = off.gw, off.gh
	if typeof(gw) ~= "number" or typeof(gh) ~= "number" or (gw == Stage.uiW and gh == Stage.uiH) then
		return off.x, off.y
	end
	local fx, fy = anchorOf(at)
	local left = fx * gw + x - Stage.REF_W * fx + off.x
	local top = fy * gh + y - Stage.REF_H * fy + off.y
	local nx, ny = third((left + w / 2) / gw), third((top + h / 2) / gh)
	return off.x + (nx - fx) * (Stage.uiW - gw), off.y + (ny - fy) * (Stage.uiH - gh)
end
-- 그 이름의 판을 (x, y)(처음 자리)에 놓을 때의 자리: 옮긴 만큼을 더하고 화면 안으로
function Stage.movedPosition(name: string, at: string, x: number, y: number, w: number, h: number): UDim2
	local off = Stage.moved[name]
	if off then
		local ox, oy = Stage.movedOffset(off, at, x, y, w, h)
		x, y = x + ox, y + oy
	end
	x, y = Stage.fit(at, x, y, w, h)
	return Stage.atPosition(at, x, y)
end
-- 격자가 바뀌었다: 옮겨 둔 판(옮길 때의 격자가 적힌 것)을 지금의 격자에서 다시 놓는다(2026-12-21 S832 — S831의 검토에서 찾은 것):
--  판의 자리는 붙는 구석에서의 거리라 격자가 바뀌면 판이 그 구석을 따라가는데, S831은 「놓인 쪽에서의 거리」를 판을 놓는 순간에만 셈했다 —
--  게임 중에 창을 키우면(제보의 바로 그 경우) 다시 놓는 곳이 없어 메뉴 단추 줄이 전처럼 42점 내려와 버프 줄을 덮었고, 전체 화면에서 접속해 창으로 줄이면 화면 밖으로 나갔다.
--  위 fit()이 격자를 바꾼 뒤(판을 새로 짓는 곳들이 다 돈 다음) 부른다. 옮기지 않은 판 · 격자가 적히지 않은 것(창)은 건드리지 않는다
function Stage.replaceMoved()
	for name, rec in Stage.placed do
		local off = Stage.moved[name]
		if off and typeof(off.gw) == "number" and typeof(off.gh) == "number" and rec.frame and rec.frame.Parent then
			rec.frame.Position = Stage.movedPosition(name, rec.at, rec.x, rec.y, rec.frame.Size.X.Offset, rec.frame.Size.Y.Offset)
		end
	end
end
-- 이미 놓인 판을 다시 놓는다(그 판이 제 자리를 바꿀 때 — 옮긴 만큼 · 화면 안을 지킨다). 판의 크기는 지금의 Size
function Stage.move(frame: GuiObject, at: string, x: number, y: number)
	local w, h = frame.Size.X.Offset, frame.Size.Y.Offset
	frame.Position = Stage.movedPosition(frame.Name, at, x, y, w, h)
	local rec = Stage.placed[frame.Name]
	if rec and rec.frame == frame then
		rec.at, rec.x, rec.y, rec.w, rec.h = at, x, y, w, h
	end
end

-- 화면 틀에 놓인 판의 지금 자리(화면 틀의 점 — x, y, w, h)
function Stage.rect(f: GuiObject): (number, number, number, number)
	local p, s = f.Position, f.Size
	return p.X.Scale * Stage.uiW + p.X.Offset, p.Y.Scale * Stage.uiH + p.Y.Offset, s.X.Scale * Stage.uiW + s.X.Offset, s.Y.Scale * Stage.uiH + s.Y.Offset
end

function Stage.place(parent: Instance, name: string, at: string, x: number, y: number, w: number, h: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = Stage.movedPosition(name, at, x, y, w, h)
	frame.Size = UDim2.fromOffset(w, h)
	frame.Parent = parent
	Stage.placed[name] = { frame = frame, at = at, x = x, y = y, w = w, h = h }
	return frame
end

-- 그 이름의 판을 (x, y)에 놓으면 차지할 자리(화면 틀의 점 — x, y, w, h). 지금 어디에 내려가 있든 그 자리로 센다
function Stage.rectAt(name: string, at: string, x: number, y: number, w: number, h: number): (number, number, number, number)
	local p = Stage.movedPosition(name, at, x, y, w, h)
	return p.X.Scale * Stage.uiW + p.X.Offset, p.Y.Scale * Stage.uiH + p.Y.Offset, w, h
end
-- 위 가운데의 판(보스 체력 줄 · 토벌 · 배의 남은 시간)이 버프 줄을 피해 내려갈 만큼: 그 판의 제자리가 버프가 놓인 네모(Stage.buffArea)와 겹칠 때만, 그 바로 아래까지(pad = 틀의 장식이 양옆으로 나온 만큼)
--  2027-01-02 S945(디스코드 제보 「가만히 있질 못하네요 — 폰만 이래요」): 전에는 겹치지 않아도 줄 수만큼 내려갔다. 버프 자리를 메뉴 줄 아래로 옮긴 폰에서는
--   체력 줄에 막혀 두 줄 → 체력 줄이 비켜 준다 → 막는 것이 없어 한 줄 → 3초 뒤 체력 줄이 돌아온다 → 또 두 줄 …로, 버프 셋이 3.3초마다 아랫줄로 내려갔다 올라왔다
function Stage.underBuffs(name: string, at: string, x: number, y: number, w: number, h: number, pad: number?): number
	local a = Stage.buffArea
	if not a then
		return 0
	end
	local p = pad or 0
	local rx, ry = Stage.rectAt(name, at, x, y, w, h)
	if rx - p < a.x + a.w and rx + w + p > a.x and ry < a.y + a.h and ry + h > a.y then
		return math.max(0, math.ceil(a.y + a.h + 6 - ry))
	end
	return 0
end

-- 화면 칸(data/ui.generated.luau의 hud.*)의 자리에 놓는 틀
function Stage.placeRect(parent: Instance, name: string, r): Frame
	return Stage.place(parent, name, r.at, r.x, r.y, r.w, r.h)
end

return Stage
