-- 조작 입력. 기본 키는 공방 「기본 · UI」 탭의 키 표를 따른다(← → 걷기 · ↑ 문과 주민 · ↓ 아래 발판 · Space 뛰기).
--  키는 "하는 일 → 키" 표(BIND)를 거쳐 읽는다 — 유저가 키를 바꾸는 화면(키 설정)이 이 표를 고치게 된다.
--  스마트폰 단추(터치)도 같은 "하는 일" 이름으로 Input.press / Input.release를 부른다.
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Input = {}

-- 하는 일 → 기본 키
Input.BIND = {
	left = Enum.KeyCode.Left,
	right = Enum.KeyCode.Right,
	up = Enum.KeyCode.Up,
	down = Enum.KeyCode.Down,
	jump = Enum.KeyCode.Space,
	pickup = Enum.KeyCode.Z, -- 떨어진 것 줍기(누르고 있으면 차례로 줍는다)
	ride = Enum.KeyCode.N, -- 탈것 타기 · 내리기(2026-10-20 — 제가 정한 키: 다른 일이 쓰지 않는 글쇠)
}
-- 물약과 기술의 키는 여기에 없다 — 키는 퀵슬롯의 칸에 붙는다("slot:<칸>" — boot.luau가 묶는다). 스마트폰 단추는 "potion" · "skill:<기술 id>"를 그대로 누른다(키 없이 Input.press로)

-- 하는 일에 키를 묶는다: action = "slot:<칸>" · "win:<창>"
function Input.bind(action: string, key: Enum.KeyCode)
	Input.BIND[action] = key
end

local defaults: { [string]: Enum.KeyCode } = {}
local base: { [string]: Enum.KeyCode } = {} -- 방향키 타입의 표(처음 markDefaults 때 — Input.applyType이 여기서 시작한다)
local captureFn: ((Enum.KeyCode) -> ())? = nil

-- 다음에 누르는 키 하나를 가로챈다(키 설정 창이 쓴다). nil을 주면 그만둔다
function Input.capture(fn: ((Enum.KeyCode) -> ())?)
	captureFn = fn
end

-- 하는 일의 키를 바꾼다. 그 키를 이미 다른 일이 쓰고 있으면 둘이 자리를 바꾼다
function Input.rebind(action: string, key: Enum.KeyCode)
	local old = Input.BIND[action]
	for other, bound in Input.BIND do
		if other ~= action and bound == key then
			Input.BIND[other] = old
		end
	end
	Input.BIND[action] = key
end

-- 조작 타입의 기본 키를 통째로 깐다(2026-11-24 저녁 — 공방 design/ui.js의 KEYTYPE): def = { move = { left, right, up, down }, slots = { 칸마다의 글쇠 이름 } } — 모두 Enum.KeyCode의 이름.
--  걷기 · 위 · 아래와 퀵슬롯의 칸을 그 타입의 글쇠로 묶고 그것을 "기본"으로 적는다(바꿔 둔 키는 사라진다 — 부른 쪽이 저장된 것을 다시 입힌다). 창을 여는 키 · 줍기 · 탈것은 그대로
function Input.applyType(def)
	local function key(name: string): Enum.KeyCode?
		local ok, k = pcall(function()
			return (Enum.KeyCode :: any)[name]
		end)
		return if ok then k else nil
	end
	-- (먼저 처음의 표로 — 앞 타입에서 바꿔 둔 것이 남지 않게: 방향키 타입의 표(base) — 2026-12-02 WASD 타입이 줍기 · 창의 키도 옮기면서 Input.reset(지금 타입의 기본)이 아니라 base로)
	for action, key in (if next(base) then base else defaults) do
		Input.BIND[action] = key
	end
	for action, name in def.move do
		local k = key(name)
		if k and Input.BIND[action] ~= nil then
			Input.BIND[action] = k
		end
	end
	for i, name in def.slots do
		local k = key(name)
		if k then
			Input.BIND["slot:" .. i] = k
		end
	end
	-- 그 밖의 일(줍기 · 창 — "pickup" · "win:<창>"): 그 타입이 옮긴 것만(2026-12-02 WASD 타입 — 사용자 "퀘스트키 이런것도 다른데 배치")
	for action, name in (def.keys or {}) do
		local k = key(name)
		if k and Input.BIND[action] ~= nil then
			Input.BIND[action] = k
		end
	end
	Input.markDefaults()
end

-- 손가락으로 하고 있는가(폰 — stage.luau와 같은 셈)
local function touchLike(): boolean
	local ok, on = pcall(function()
		return require(script.Parent.stage).touchLike()
	end)
	return ok and on == true
end

-- 「위」 글쇠를 화면에 적는 글(문 · 주민 앞의 「↑ 대광장으로」): 방향키 타입이면 ↑ · 아니면 그 글쇠의 이름(W)
function Input.upText(): string
	local k = Input.BIND.up
	if k == Enum.KeyCode.Up or k == nil then
		return "↑"
	end
	return k.Name
end
-- 「↑ …」로 시작하는 자료의 글(룬 · 보상 상자 · 불꽃 쏘기)을 지금의 「위」 글쇠로(2026-12-03 점검: WASD 타입이면 W인데 「↑」로 적혀 있었다).
--  번역(영문)을 먼저 하고 앞의 ↑만 바꾼다 — 「W 불꽃 쏘기」 같은 글은 사전에 없어서
function Input.upFix(text: string): string
	local Lang = require(game:GetService("ReplicatedStorage").shared.lune.lang)
	if touchLike() then
		return (string.gsub(Lang.t(text), "^↑ *", "")) -- (폰에는 위 키가 없다 — 단추의 글이 그 일을 적는다: 2026-12-27 S868)
	end
	return (string.gsub(Lang.t(text), "^↑", Input.upText()))
end
-- 「↑ 마을 어귀로」처럼 이름 앞에 붙는 글쇠(문 · 간이 포탈 · 퀘스트의 자리): 폰이면 이름만(조이스틱을 위로 밀어도 아무 일이 없다 — 2026-12-27 S868)
function Input.upLead(label: string): string
	return if touchLike() then label else Input.upText() .. " " .. label
end
-- 글 속의 「↑」(주민의 말 「문 앞에서 ↑를 누르면 …」 · 안내): WASD 타입이면 그 글쇠, 폰이면 「상호작용 단추」(2026-12-27 S868 — 폰 · WASD 사람에게 없는 키를 누르라고 했다).
--  화면의 말로 바꾼 뒤에 고친다(고친 글은 사전에 없다). ↑가 없으면 받은 글 그대로
Input.BUTTON = "상호작용 단추"
function Input.upShow(text: string): string
	local touch = touchLike()
	local up = Input.upText()
	if typeof(text) ~= "string" or not string.find(text, "↑", 1, true) or (up == "↑" and not touch) then
		return text
	end
	local Lang = require(game:GetService("ReplicatedStorage").shared.lune.lang)
	local shown = Lang.t(text)
	if not touch then
		return (string.gsub(shown, "↑", up))
	end
	shown = string.gsub(shown, "^↑ *", "")
	shown = string.gsub(shown, "↑ ?" .. utf8.char(0xD0A4), "↑") -- (「↑ 키를 누르면」 → 「상호작용 단추를 누르면」 · 일본어 「↑キー」도)
	shown = string.gsub(shown, "↑キー", "↑")
	return (string.gsub(shown, "↑", Lang.t(Input.BUTTON)))
end

-- 지금의 표를 "기본"으로 적어 둔다(기술 · 창의 키까지 다 묶은 뒤에 한 번 부른다)
function Input.markDefaults()
	defaults = table.clone(Input.BIND)
	if not next(base) then
		base = table.clone(Input.BIND) -- (처음 한 번 = 방향키 타입의 표 — 조작 타입을 깔 때 여기서 시작한다)
	end
end

function Input.reset()
	for action, key in defaults do
		Input.BIND[action] = key
	end
end

-- 저장할 꼴: 기본과 다른 것만 { [하는 일] = 키 이름 }
function Input.export()
	local out = {}
	for action, key in Input.BIND do
		if defaults[action] ~= key then
			out[action] = key.Name
		end
	end
	return out
end

-- 저장된 것을 입힌다(모르는 일 · 모르는 키는 건너뛴다)
function Input.import(map)
	if typeof(map) ~= "table" then
		return
	end
	for action, name in map do
		if Input.BIND[action] ~= nil and typeof(name) == "string" then
			local ok, key = pcall(function()
				return (Enum.KeyCode :: any)[name]
			end)
			if ok and key then
				Input.rebind(action, key)
			end
		end
	end
end

local held: { [string]: boolean } = {}
local pressed: { [string]: boolean } = {} -- 누른 순간(한 번 읽으면 지워진다)
local byKey: { [string]: boolean } = {} -- 키보드로 누른 하는 일(아래 Input.poll이 뗄 수 있는 것 — 폰 단추로 누른 것은 건드리지 않는다)
local wasDown: { [string]: boolean } = {} -- 지난 장면에 그 키가 눌려 있었는가(Input.poll)
local imeFresh = 0 -- 무슨 키인지 모르는 글쇠가 방금 눌렸다(남은 장면 수 — Input.poll은 이때만 IsKeyDown으로 누른다)
local wasBlocked = false -- 지난 장면에 게임의 키를 받지 않고 있었는가(채팅 · 메뉴 — 바뀌는 장면에 키보드로 누른 것을 모두 뗀다)

function Input.press(action: string)
	if not held[action] then
		pressed[action] = true
	end
	held[action] = true
end

function Input.release(action: string)
	held[action] = nil
end

function Input.held(action: string): boolean
	return held[action] == true
end

-- 읽지 않은 「누른 순간」을 모두 버린다(누르고 있는 것은 그대로) — 막이 걷히거나 · 일어나거나 · 장면이 끝나 조작이 돌아올 때(2026-10-18 검토:
--  문을 지나며 화면이 까만 동안 ↑를 한 번 더 누르면, 막이 걷히자마자 그 ↑로 들어온 문을 다시 지나 되돌아갔다 — 기술 · 뛰기 · 창 열기도 같았다)
function Input.flush()
	table.clear(pressed)
end

-- 누른 순간이었는가(읽으면 지운다)
function Input.take(action: string): boolean
	local was = pressed[action] == true
	pressed[action] = nil
	return was
end

-- 누른 순간인가(읽어도 지우지 않는다 — 기술의 거두는 동작을 뛰기로 끊을 때: 그 뛰기는 이어지는 걸음이 Input.take로 그대로 읽어 뛴다 · 2026-12-16 S791)
function Input.peek(action: string): boolean
	return pressed[action] == true
end

function Input.axis(): number
	return (if held.right then 1 else 0) - (if held.left then 1 else 0)
end

local function actionOf(key: Enum.KeyCode): string?
	for action, bound in Input.BIND do
		if bound == key then
			return action
		end
	end
	return nil
end

-- 한글 입력기가 받아 가는 키(글자 A ~ Z · Space): 한글 상태에서 이 키의 뗀 소식이 사라지거나 「모르는 글쇠」로 온다(아래 Input.poll)
local IME_KEYS: { [any]: boolean } = { [Enum.KeyCode.Space] = true }
for c = string.byte("A"), string.byte("Z") do
	IME_KEYS[(Enum.KeyCode :: any)[string.char(c)]] = true
end
local function imeKey(key: Enum.KeyCode): boolean
	return IME_KEYS[key] == true
end

-- 키보드로 누른 것을 뗀다(only가 있으면 그 키로 누른 것만 — 폰 단추로 누른 것은 건드리지 않는다)
local tapLeft: { [string]: number } = {} -- 한 번 누름으로만 친 것(남은 장면 수 — 아래 「한글 상태로 본다」)
local function dropKeys(only: ((Enum.KeyCode) -> boolean)?)
	for action in byKey do
		local key = Input.BIND[action]
		if not only or (key ~= nil and only(key)) then
			byKey[action] = nil
			held[action] = nil
			tapLeft[action] = nil
		end
	end
end

-- ---- 한글 상태로 본다(2026-12-02 사용자: "한글채팅을치고나서 키보드입력이맛이가바려" → "막혼자서 움직이고 스킬나가고") ----
--  10-31의 고침(아래 ③ ④)은 「모르는 글쇠」 소식이 와야 글자 키를 뗐다 — 한글 상태의 글자 키는 누름만 영문 키로 오고 뗌은 아무 소식 없이 사라질 수 있어
--  (DevForum 2025-09-30 「Microsoft Korean input shows extra English key character at the beginning」) 그 키가 눌린 채로 남아 WASD 이동 · 스킬이 저절로 이어졌다.
--  그래서 글 칸(채팅 · 이름 · 경매 …)에 한글을 친 뒤 · 모르는 글쇠가 온 뒤를 「한글 상태」로 본다: 그동안 글자 키(A ~ Z)는 한 번 누름으로만 친다(TAP_FRAMES 장면 뒤 저절로 뗀다 —
--  눌린 채로 남지 않는다 · 길게 누르기 = 차징 · WASD로 걷기는 되지 않는다) + 「한글 입력 상태」 알림. 같은 글자 키의 누름과 뗌이 둘 다 오면 영문으로 돌아온 것 — 보통으로 돌아간다.
--  Space · 방향키 · Ctrl · Shift는 이 버그를 타지 않아 그대로다. 실제 한글 상태의 소식은 이 컴퓨터에서 재현되지 않아 확인하지 못했다(시험 73은 소식을 흉내 낸다)
Input.imeSuspect = false
Input.TAP_FRAMES = 2
local cleanWait: { [any]: boolean } = {} -- 한글 상태로 보는 동안 누름이 온 글자 키 — 그 키의 뗌이 오면 영문으로 돌아왔다
local imeShown = -math.huge
local function letterKey(key: Enum.KeyCode): boolean
	return IME_KEYS[key] == true and key ~= Enum.KeyCode.Space
end
local function setSuspect()
	if not Input.imeSuspect then
		Input.imeSuspect = true
		dropKeys(letterKey)
	end
	table.clear(cleanWait)
end
-- 글 칸에 한글을 쳤다: 한글 상태로 보고 알림(1분에 한 번)
function Input.suspectIme(now: number?)
	setSuspect()
	local t = now or os.clock()
	if t - imeShown >= Input.IME_GAP then
		imeShown = t
		if Input.onIme then
			Input.onIme()
		end
	end
end
-- 한글(완성형 · 자모)이 든 글인가
function Input.hasHangul(text: string): boolean
	local ok, found = pcall(function()
		for _, c in utf8.codes(text) do
			if (c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x3131 and c <= 0x318E) or (c >= 0x1100 and c <= 0x11FF) then
				return true
			end
		end
		return false
	end)
	return ok and found == true
end

-- 채팅의 적는 칸에 글을 치는 중인가(boot가 chat.luau의 Chat.focused · 수량 창을 넣는다). 우리 채팅 창(2026-11-06)의 칸은 GetFocusedTextBox로도 보이지만,
--  2026-10-13 ~ 11-06의 Roblox 입력줄은 보이지 않아 따로 물었다 — 그대로 둔다(채팅에 친 글자 Q · W · A …가 스킬로 나가지 않게)
Input.typing = nil :: (() -> boolean)?
Input.paused = false -- 캐릭터 고르기 화면에 가 있는 동안에는 게임의 키를 받지 않는다(boot.luau의 toSelect)

function Input.init()
	UserInputService.InputBegan:Connect(function(input)
		-- 로블록스 기본 조작이 방향키를 먼저 가져가므로 "처리됨" 표시는 보지 않는다. 글자를 치는 중(채팅 등)에만 받지 않는다.
		if input.UserInputType ~= Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox() or Input.paused or (Input.typing ~= nil and Input.typing()) then
			return -- paused = 캐릭터 고르기 화면에 가 있다(게임의 키를 받지 않는다)
		end
		if captureFn then
			-- 키 설정 중: 이 키를 새 키로 넘긴다(Esc와 알 수 없는 키는 받지 않는다)
			-- Enter는 채팅의 키라 받지 않는다(2026-11-06 — 우리 채팅 창: Enter = 적는 칸으로)
			if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.Return and input.KeyCode ~= Enum.KeyCode.KeypadEnter then
				local fn = captureFn
				captureFn = nil
				fn(input.KeyCode)
			end
			return
		end
		if input.KeyCode.Value == 0 then
			Input.imeAt = os.clock() -- 무슨 키인지 모르는 글쇠(한글 입력 상태로 보인다 — 아래 Input.poll)
			imeFresh = 2
			dropKeys(imeKey) -- 한글 상태에서 글자를 또 눌렀다 — 앞서 글자 · Space로 누른 것은 뗀 소식이 사라졌을 수 있다(2026-10-31)
			setSuspect() -- (2026-12-02 — 그 뒤의 글자 키는 한 번 누름으로만)
			return
		end
		local action = actionOf(input.KeyCode)
		if Input.imeSuspect and letterKey(input.KeyCode) then
			cleanWait[input.KeyCode] = true -- 이 키의 뗌이 오면 영문으로 돌아왔다
			if action then
				Input.press(action)
				byKey[action] = true
				tapLeft[action] = Input.TAP_FRAMES -- 한 번 누름으로만(뗌 소식이 사라져도 눌린 채로 남지 않는다)
			end
			return
		end
		if action then
			Input.press(action)
			byKey[action] = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode.Value == 0 then
			dropKeys(imeKey) -- 한글 입력기가 뗀 소식을 「모르는 글쇠」로 바꿔 보냈다 — 어느 키인지 모르니 글자 · Space로 누른 것을 모두 뗀다(2026-10-31)
			return
		end
		if Input.imeSuspect and cleanWait[input.KeyCode] then
			Input.imeSuspect = false -- 같은 글자 키의 누름과 뗌이 둘 다 왔다 = 영문으로 돌아왔다(2026-12-02)
			table.clear(cleanWait)
		end
		local action = actionOf(input.KeyCode)
		if action then
			Input.release(action)
			byKey[action] = nil
		end
	end)
	-- 창이 뒤로 가면 누르고 있던 키를 모두 뗀 것으로 친다
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(held)
		table.clear(pressed)
		table.clear(byKey)
		table.clear(tapLeft)
	end)
	-- 글 칸(채팅 · 이름 · 경매 …)에 한글을 쳤으면 칸을 떠날 때 한글 상태로 본다(2026-12-02) — 보내며 칸을 비우는 채팅도 치는 동안 본 글로 안다
	local focused = UserInputService.TextBoxFocused
	local released = UserInputService.TextBoxFocusReleased
	if focused and released then
		local watch: RBXScriptConnection? = nil
		local sawHangul = false
		focused:Connect(function(box: TextBox)
			sawHangul = Input.hasHangul(box.Text)
			if watch then
				watch:Disconnect()
			end
			watch = box:GetPropertyChangedSignal("Text"):Connect(function()
				if not sawHangul and Input.hasHangul(box.Text) then
					sawHangul = true
				end
			end)
		end)
		released:Connect(function(box: TextBox)
			if watch then
				watch:Disconnect()
				watch = nil
			end
			if sawHangul or Input.hasHangul(box.Text) then
				sawHangul = false
				if UserInputService.KeyboardEnabled == false then
					return -- 키보드가 없는 폰: 한/영 키도 · 글자 키의 스킬도 없다 — 알리지 않는다(2026-12-02 전면 점검 — 그 전: 폰에서 한글 채팅마다 1분에 한 번 「한/영 키를 눌러」 알림)
				end
				Input.suspectIme()
			end
		end)
	end
	-- 장면마다 키의 지금 상태로 맞춘다(게임의 장면 LuneFrame — 카메라 바로 앞 — 보다 먼저)
	RunService:BindToRenderStep("LuneInputPoll", Enum.RenderPriority.Input.Value, function()
		Input.poll(os.clock())
	end)
end

-- 키의 지금 상태로 맞춘다(2026-10-21 사용자: "로블록스에서 한글쓴다음에 키가 안먹히는 버그가있거든? 로블록스에서 유명한 버그야 이거 확인해봐"):
--  알려진 것 — Windows에서 한/영 키가 「한」인 동안 Roblox에서 글자 키가 먹지 않거나, 누른 키가 영어로 다시 누를 때까지 눌린 채로 남는다
--  (나무위키 「Roblox」의 2019년 기록 · DevForum 「Movement key in Korean doesn't work」 2021 — 게임 안에서만, Studio에서는 나지 않는다고 했다). 채팅에 한글을 친 뒤 그대로 두면 이 상태다.
--  우리 게임은 이동이 방향키 · 뛰기가 Space라 그대로지만, 퀵슬롯(Q W E R A S D F X) · 줍기(Z) · 탈것(N) · 창의 키는 글자다 — 누름 · 뗌 소식만 믿으면 스킬 키가 눌린 채로 남아 계속 나가거나 먹지 않는다.
--  그래서 ① 묶인 키마다 UserInputService:IsKeyDown을 장면마다 본다: 뗐는데 눌린 채인 것은 떼고(키보드로 누른 것만) · 이번 장면에 새로 눌린 것을 모르면 누른다(소식과 둘 중 먼저 온 것 —
--   글을 치는 중 · 캐릭터 고르기 · 키 설정 · Roblox 메뉴가 열린 동안에는 누르지 않는다. 그동안 눌려 있던 키는 뗐다가 다시 눌러야 먹는다)
--  ② 무슨 키인지 모르는 글쇠(KeyCode 0 — Unknown · None)가 오고 그 장면에 묶인 키가 하나도 눌려 있지 않으면 한 번으로 센다 → 3초 안에 두 번이면 Input.onIme(boot가 큰 알림 「한글 입력 상태」)를 부른다(1분에 한 번).
--  IsKeyDown이 한글 상태에서 맞게 나오는지 · 한글 상태의 글쇠가 KeyCode 0으로 오는지는 이 컴퓨터에서 확인하지 못했다(Studio에서는 이 버그가 나지 않는다고 한다) — 맞지 않으면 둘 다 아무 일도 하지 않는다
-- 고침(2026-10-31 사용자: "한글 채팅 치고나서 방향이 무슨 입력이 있는것처럼 막 움직이는 버그가 있어 영문으로 채팅 다시 치면 잘 동작하고"):
--  한글 상태에서는 Roblox가 글자 키의 뗀 소식을 놓쳐 IsKeyDown이 영문으로 그 키를 다시 누를 때까지 눌린 채로 남는다(DevForum 2025-09-30 「Microsoft Korean input shows extra
--  English key character at the beginning」: 한글 단어의 첫 키가 영문 키로 들어간다 — 추정: 첫 누름은 영문 키로 오고 뗌은 입력기가 가져간다). ①은 IsKeyDown을 믿었으므로 그 키가 계속 눌려
--  스킬(섬영 · 질풍 일섬처럼 몸이 움직이는 것)이 저절로 나가고, 눌린 채인 것이 깜빡이면 그때마다 새로 눌렀다. 그래서
--  ③ IsKeyDown으로 누르는 것은 무슨 키인지 모르는 글쇠가 방금 눌린 장면(그 장면과 다음 장면)에만 — 누른 소식 없이 IsKeyDown만 바뀐 것은 누르지 않는다
--  ④ 모르는 글쇠가 오면(누름이든 뗌이든) 글자 · Space로 누른 것을 모두 뗀다(뗀 소식이 모르는 글쇠로 바뀌어 왔거나 사라졌다) — 방향키 · Ctrl · Shift로 누른 것은 그대로
--  ⑤ 채팅 · 메뉴를 열거나 닫는 장면에 키보드로 누르고 있던 것을 모두 뗀다(채팅을 한 번 열고 닫으면 눌린 채로 남은 키가 풀린다)
Input.onIme = nil :: (() -> ())?
Input.IME_WORDS = { head = "한글 입력 상태", line = "글자 키가 먹지 않으면 한/영 키를 눌러 영문으로 바꿔 주세요" } -- 큰 알림의 제목 · 아랫줄(제가 정한 글)
Input.imeAt = nil :: number?
local imeMiss: { number } = {}
Input.IME_GAP, Input.IME_WINDOW, Input.IME_COUNT = 60, 3, 2
-- 알아내기(자동 검사가 바꿔 끼운다)
Input.isDown = function(key: Enum.KeyCode): boolean
	return UserInputService:IsKeyDown(key)
end
Input.blocked = function(): boolean
	return Input.paused or captureFn ~= nil or UserInputService:GetFocusedTextBox() ~= nil or (Input.typing ~= nil and Input.typing()) or GuiService.MenuIsOpen
end

function Input.poll(now: number)
	local blocked = Input.blocked()
	if blocked ~= wasBlocked then
		wasBlocked = blocked
		dropKeys(nil) -- 채팅 · 메뉴를 열거나 닫는 장면: 키보드로 누르고 있던 것을 모두 뗀다(눌린 채로 남은 키가 채팅 뒤로 이어지지 않게)
	end
	-- 한 번 누름으로만 친 것을 뗀다(한글 상태로 보는 동안의 글자 키 — 2026-12-02)
	for action, n in tapLeft do
		if n <= 1 then
			tapLeft[action] = nil
			if byKey[action] then
				byKey[action] = nil
				held[action] = nil
			end
		else
			tapLeft[action] = n - 1
		end
	end
	local fresh = imeFresh > 0
	imeFresh = math.max(imeFresh - 1, 0)
	local anyDown = false
	for action, key in Input.BIND do
		local down = Input.isDown(key)
		if down then
			anyDown = true
			if fresh and not wasDown[action] and not held[action] and not blocked then
				Input.press(action)
				byKey[action] = true
				if Input.imeSuspect and letterKey(key) then
					tapLeft[action] = Input.TAP_FRAMES -- (한글 상태: 한 번 누름으로만 — IsKeyDown도 눌린 채로 남을 수 있다)
				end
			end
		elseif byKey[action] then
			byKey[action] = nil
			held[action] = nil
		end
		wasDown[action] = down or nil
	end
	if Input.imeAt then
		Input.imeAt = nil
		if not anyDown then
			table.insert(imeMiss, now)
			while imeMiss[1] and now - imeMiss[1] > Input.IME_WINDOW do
				table.remove(imeMiss, 1)
			end
			if #imeMiss >= Input.IME_COUNT and now - imeShown >= Input.IME_GAP then
				imeShown = now
				table.clear(imeMiss)
				if Input.onIme then
					Input.onIme()
				end
			end
		end
	end
end

return Input
