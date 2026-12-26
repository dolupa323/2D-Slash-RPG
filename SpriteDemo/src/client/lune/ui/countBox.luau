-- 수량 창 — 수를 정해야 하는 일(사기 · 팔기 · 버리기 · 맡기기 · 찾기 · 나누기)을 누르면 화면 가운데에 뜬다(메이플스토리의 수량 창처럼).
--  사용자 2026-10-21: "잡화상점에서 물약이나 달가루 구매할때 1개 아니면 10개밖에 못사잖아 이거 수량 입력하는 모달 받아서 처리해야지 이렇게하면안되는거야 모든 곳에서 수량받아서 처리해"
--  전에는 상점이 「1 · 10」 단추, 가방 · 창고는 상세 판의 「-10 -1 +1 +10」이었다. 경매장은 그 창 안의 수량 칸 그대로(이미 적는다).
--  짜임(공방 js/lune/design/ui.js의 UILAYOUT.count — 횡스크롤 시험 탭의 paintCount와 같은 그림):
--   묻는 글(WORDS.ask — 노랑) · [그림] 이름 · [−] [수량 칸] [+] [최대] · 왼쪽 「1 ~ 99개」 · 오른쪽 합계(살 때 — 모자라면 빨강) / 받을 달돈(팔 때) · 「사기 · 취소」
--  수량 칸에 바로 적는다(숫자만 · 최대를 넘으면 최대로 · 비면 확인이 눌리지 않는다 — 셈은 shared/lune/ui/countPick.luau) · Enter = 확인. PC에서는 열리자마자 칸에 적을 수 있다(적힌 수가 골라져 있다)
--  창 밖은 눌리지 않는다(어두운 막) · 한 번에 하나 — 그 창(owner)이 닫히면 같이 닫힌다(CountBox.hide(owner))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Layout = require(lune.ui.layout)
local Format = require(lune.ui.format)
local CountPick = require(lune.ui.countPick)
local WORDS = require(lune.data["ui.generated"]).words
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local M = Ui.M
local K = Layout.COUNT
local KW = K.words

local CountBox = {}

local layer: Frame? = nil
local tops = {} -- [층] = 그 층의 틀(spec.z — 달빛 상점의 공간(500) 위에 띄울 때 · 2026-12-14 S753)
local shown = nil -- { owner, holder, field, yes(), no(), n }

local function root(z: number?): Frame
	if z then
		if not tops[z] or not tops[z].Parent then
			tops[z] = Stage.group(Stage.ui, "CountBoxTop", z)
		end
		return tops[z]
	end
	if not layer then
		layer = Stage.group(Stage.ui, "CountBox", 170) -- 상세 판(156) · 메뉴(160) 위
	end
	return layer :: Frame
end

function CountBox.shown(): boolean
	return shown ~= nil
end

-- 지금 떠 있는 창의 주인(없으면 nil)
function CountBox.owner(): string?
	return if shown then shown.owner else nil
end

-- 닫는다. owner를 주면 그 창의 것일 때만
function CountBox.hide(owner: string?)
	if shown and (owner == nil or shown.owner == owner) then
		shown.holder:Destroy()
		shown = nil
	end
end

-- 띄운다. spec = {
--   owner = 띄운 창("shop" · "bag" · "store") · kind = 하는 일(WORDS.ask의 이름표) · icon = 그림의 이름 · name = 이름
--   hi = 고를 수 있는 가장 많은 수(1 이상) · n = 처음 수(없으면 CountPick.first) · each = 하나의 값(살 때 — 합계) · money = 가진 달돈(살 때)
--   gainEach = 하나를 팔 때 받는 달돈(팔 때) · gainDust = function(n) 분해하면 받는 달가루(물약 · 귀환 주문서 — 2026-10-27) · onYes = function(n) 확인했을 때 · onNo = function() 취소했을 때(없어도 된다)
--   z = 띄울 층(없으면 170 — 달빛 상점의 공간(500) 안에서는 그 위 · 2026-12-14 S753) · costWord · shortWord = 합계 · 모자랄 때의 글(없으면 달돈의 것 — 루나로 살 때 「합계 {n} 루나」 · 「루나가 모자란다」) }
function CountBox.open(spec)
	CountBox.hide()
	local words = WORDS.ask[spec.kind]
	local lo, hi = 1, math.max(1, spec.hi)
	local holder = Stage.group(root(spec.z), "Box", 1)
	-- 어두운 막: 창 밖을 누르지 못한다(누르면 아무 일도 없다)
	local veil = Instance.new("TextButton")
	veil.Name = "Veil"
	veil.Text = ""
	veil.AutoButtonColor = false
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0.55
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.Parent = holder
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(K.w, K.h)
	box.Parent = holder
	local panel = Ui.panel(box, 0, 0, K.w, K.h)
	local inner = K.w - K.pad * 2
	Ui.text(panel, words[1], K.pad, K.titleY, inner, { font = "body", color = C.gold })
	local slot = Ui.slot(panel, K.pad, K.itemY, K.iconS)
	Ui.smallIcon(slot.frame, spec.icon or "coin", math.floor((K.iconS - 18) / 2), math.floor((K.iconS - 18) / 2))
	Ui.text(panel, spec.name or "", K.pad + K.iconS + 6, K.itemY + math.floor((K.iconS - M.body) / 2), inner - K.iconS - 6, { font = "body" })
	-- [−] [수량 칸] [+] … [최대]
	local x = K.pad
	local field
	local n: number? = nil
	local paint
	local function refocus() -- PC: 단추를 누른 뒤 다시 칸으로(2026-11-19 검토 — 단추를 누르면 칸의 초점이 풀려, 그 뒤의 Enter가 확인이 아니라 채팅 칸을 열었다)
		if not Stage.touchLike() then
			pcall(function()
				field:CaptureFocus()
				field.CursorPosition = #field.Text + 1
			end)
		end
	end
	-- 창 밖(어두운 막)을 눌러 칸의 초점이 풀렸다: 다시 칸으로(Enter가 아무 일도 하지 않게 되지 않게 — 2026-11-19 검토 ②)
	pcall(function()
		veil.Activated:Connect(function()
			refocus()
		end)
	end)
	local function setN(v: number?)
		n = v
		local text = if v then tostring(v) else ""
		if field.Text ~= text then
			field.Text = text
		end
		paint()
	end
	local minus = Ui.button(panel, "-", x, K.fieldY, K.stepW, function()
		setN(CountPick.step(n, -1, lo, hi))
		refocus()
	end, { pad = { 10, 2, 8, 8 } }) -- (눌리는 영역을 넓힌다 — 2026-11-19 폰 검토: 28x26 · 위는 물건 줄 · 아래는 안내 글까지 8점씩 비어 있다)
	minus.frame.Name = "Minus"
	x += K.stepW + K.gap
	field = Ui.field(panel, x, K.fieldY, K.fieldW, M.button, "")
	field.Name = "CountInput"
	field.TextXAlignment = Enum.TextXAlignment.Center
	x += K.fieldW + K.gap
	local plus = Ui.button(panel, "+", x, K.fieldY, K.stepW, function()
		setN(CountPick.step(n, 1, lo, hi))
		refocus()
	end, { pad = { 2, 2, 8, 8 } })
	plus.frame.Name = "Plus"
	Ui.button(panel, KW.max, K.pad + inner - K.maxW, K.fieldY, K.maxW, function()
		setN(hi)
		refocus()
	end).frame.Name = "Max"
	Ui.text(panel, Format.fill(KW.range, { lo = lo, hi = hi }), K.pad, K.noteY, math.floor(inner / 2), { color = C.dim })
	local sum = Ui.text(panel, "", K.pad + math.floor(inner / 2), K.noteY, inner - math.floor(inner / 2), { align = "right", color = C.gold })
	local half = math.floor((inner - 6) / 2)
	local state = { owner = spec.owner, holder = holder, field = field }
	local function yes()
		if not n or n < lo or n > hi then
			return
		end
		if spec.each and spec.money and spec.each * n > spec.money then
			return
		end
		local count = n
		CountBox.hide()
		spec.onYes(count)
	end
	local function no()
		CountBox.hide()
		if spec.onNo then
			spec.onNo()
		end
	end
	local yesBtn = Ui.button(panel, words[2], K.pad, K.buttonY, half, yes, { main = true })
	yesBtn.frame.Name = "Yes"
	Ui.button(panel, WORDS.askNo, K.pad + half + 6, K.buttonY, inner - half - 6, no).frame.Name = "No"
	paint = function()
		local ok = n ~= nil and n >= lo and n <= hi
		if spec.each then
			local total = spec.each * (n or 0)
			local short = spec.money ~= nil and total > spec.money
			sum:set(if short then (spec.shortWord or KW.short) else Format.fill(spec.costWord or KW.cost, { n = Format.comma(total) }))
			sum:color(if short then C.red else C.gold)
			ok = ok and not short
		elseif spec.gainEach then
			sum:set(Format.fill(KW.gain, { n = Format.comma(spec.gainEach * (n or 0)) }))
		elseif spec.gainDust then
			-- 분해(물약 · 귀환 주문서 — 2026-10-27): 받을 달가루 · 0이면 분해하지 않는다(작은 물약은 14개부터)
			local d = spec.gainDust(n or 0)
			sum:set(Format.fill(KW.gainDust, { n = Format.comma(d) }))
			sum:color(if d >= 1 then C.accent else C.red)
			ok = ok and d >= 1
		else
			sum:set("")
		end
		yesBtn:setEnabled(ok)
		minus:setEnabled(n ~= nil and n > lo)
		plus:setEnabled(n == nil or n < hi)
		state.n = n
	end
	field:GetPropertyChangedSignal("Text"):Connect(function()
		local text, v = CountPick.parse(field.Text, hi)
		if text ~= field.Text then
			field.Text = text -- 다시 불린다
			return
		end
		n = v
		paint()
	end)
	field.FocusLost:Connect(function(enter: boolean)
		-- (2026-11-19 검토: 폰에서는 자판의 「확인」이 자판을 닫을 뿐이다 — 그 전에는 수를 적고 자판을 닫으려 누른 「확인」이 바로 사고팔았다. PC의 Enter는 그대로 확인)
		if enter and not Stage.touchLike() then
			yes()
		end
	end)
	state.yes, state.no = yes, no
	shown = state
	setN(math.clamp(spec.n or CountPick.first(spec.kind, hi), lo, hi))
	-- PC: 열리자마자 칸에 적는다(적힌 수가 골라져 있어 바로 고쳐 적힌다). 폰은 칸을 눌러야 자판이 뜬다
	if not Stage.touchLike() then -- (2026-10-23 — 터치 단추와 같은 판단)
		pcall(function()
			field:CaptureFocus()
			field.SelectionStart = 1
			field.CursorPosition = #field.Text + 1
		end)
	end
	return state
end

-- 수 없이 묻는 상자(2026-12-26 S861 사용자 "경쿠,드쿠 사용할때 확인문구한번띄워"): 수량 창과 같은 자리 · 같은 판 — 묻는 글(노랑) · [그림] 이름 · 설명(lines줄까지) · 아래 줄(왼쪽 · 오른쪽) · 「사용 · 취소」
--  spec = { owner · kind · icon · name · text = 설명 · left · right = 아래 줄의 글(없으면 비운다) · onYes() · onNo() }. Enter = 사용(PC)
CountBox.ASK = { textY = 62, lines = 3 } -- [자리 · 줄 수는 제가 정한 것]
function CountBox.ask(spec)
	CountBox.hide()
	local words = WORDS.ask[spec.kind]
	local lineH = M.smallLine
	local noteY = CountBox.ASK.textY + lineH * CountBox.ASK.lines + 2
	local buttonY = noteY + lineH + 8
	local h = buttonY + M.button + K.pad
	local holder = Stage.group(root(spec.z), "Box", 1)
	local veil = Instance.new("TextButton")
	veil.Name = "Veil"
	veil.Text = ""
	veil.AutoButtonColor = false
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0.55
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.Parent = holder
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(K.w, h)
	box.Parent = holder
	local panel = Ui.panel(box, 0, 0, K.w, h)
	local inner = K.w - K.pad * 2
	Ui.text(panel, words[1], K.pad, K.titleY, inner, { font = "body", color = C.gold })
	local slot = Ui.slot(panel, K.pad, K.itemY, K.iconS)
	Ui.smallIcon(slot.frame, spec.icon or "coin", math.floor((K.iconS - 18) / 2), math.floor((K.iconS - 18) / 2))
	Ui.text(panel, spec.name or "", K.pad + K.iconS + 6, K.itemY + math.floor((K.iconS - M.body) / 2), inner - K.iconS - 6, { font = "body" })
	Ui.text(panel, spec.text or "", K.pad, CountBox.ASK.textY, inner, { lines = CountBox.ASK.lines })
	local rightW = math.floor(inner * 0.4)
	Ui.text(panel, spec.left or "", K.pad, noteY, inner - rightW, { color = C.gold })
	Ui.text(panel, spec.right or "", K.pad + inner - rightW, noteY, rightW, { align = "right", color = C.dim })
	local half = math.floor((inner - 6) / 2)
	local function yes()
		CountBox.hide()
		spec.onYes()
	end
	local function no()
		CountBox.hide()
		if spec.onNo then
			spec.onNo()
		end
	end
	Ui.button(panel, words[2], K.pad, buttonY, half, yes, { main = true }).frame.Name = "Yes"
	Ui.button(panel, WORDS.askNo, K.pad + half + 6, buttonY, inner - half - 6, no).frame.Name = "No"
	shown = { owner = spec.owner, holder = holder, yes = yes, no = no, ask = true }
	return shown
end

-- (시험용 · 화면이 부르는 것과 같다) 칸에 적은 것처럼 · 확인 · 취소 · 지금의 수
function CountBox.type(text: string)
	if shown and shown.field then
		shown.field.Text = text
	end
end
function CountBox.yes()
	if shown then
		shown.yes()
	end
end
function CountBox.no()
	if shown then
		shown.no()
	end
end
function CountBox.value(): number?
	return if shown then shown.n else nil
end

-- PC: 상자가 떠 있는데 칸의 초점이 풀려 있을 때(꺼진 − · + 를 눌렀다 …)의 Enter도 확인이다(2026-11-19 검토 ② — 그 전에는 Enter가 아무 일도 하지 않았다:
--  칸에 초점이 있을 때의 Enter는 칸의 FocusLost가 받는다 — 그때는 초점이 있는 칸이 있으므로 여기서는 지나친다)
pcall(function()
	UserInputService.InputBegan:Connect(function(input)
		if shown and not Stage.touchLike() and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter) and not UserInputService:GetFocusedTextBox() then
			local now = shown
			task.defer(function() -- (한 박자 뒤에: 같은 Enter를 채팅 칸이 「상자가 닫혔다」로 보고 열지 않게 — 2026-12-26 S861)
				if shown == now then
					now.yes()
				end
			end)
		end
	end)
end)

return CountBox
