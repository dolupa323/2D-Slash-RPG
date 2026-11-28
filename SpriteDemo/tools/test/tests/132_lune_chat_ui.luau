-- 「달의 계승자」 — 우리 게임의 채팅 창(client/lune/chat.luau — 2026-11-06 사용자: "이제 로블록스 채팅이 아닌 우리 게임 자체 채팅구현하자")을 화면 없이 짓고 써 본다.
--  가짜 부품은 진짜(client/lune/ui/ui.luau)와 같은 모양이다 — 없는 칸을 읽으면 바로 오류(2026-10-26 능력치 창: Ui.text에 없는 .frame을 적어 창이 짓다 멈췄다).
--  보는 것: PC 작게(글 세 줄 · 탭 없음 · 「+」) → 받은 글이 맨 아래 줄에(이름 · 글 따로) → 크게(탭 넷 · 여덟 줄 · 「−」) → 탭을 누르면 그 글만 →
--           보낼 곳 단추 · 적고 Enter = 보내기(칸이 비워진다) · 너무 긴 글은 칸에서 자른다 → 휠로 올려 보기 → 폰(「×」 · 닫힌 채 시작 · 열고 닫기) · 언어가 바뀌어도 다시 짓는다
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local CU = UI.chatUi

local function strict(t, what)
	return setmetatable(t, {
		__index = function(_, k)
			error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
		end,
	})
end
local function sig()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end }
	end
	function s:Fire(...)
		for _, f in self.fns do
			f(...)
		end
	end
	return s
end
local frames = {}
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), gone = false, InputBegan = sig(), InputChanged = sig(), InputEnded = sig() }
	function f:Destroy()
		f.gone = true
	end
	function f:IsA(class)
		return class == "GuiObject" or class == "Frame"
	end
	table.insert(frames, f)
	return f
end
local texts = {}
local function textItem(value, opts)
	local label = { Frame = frame("Text"), Width = 40, Height = 12 }
	local it = { label = label, value = value, opts = opts or {}, tint = (opts or {}).color, x = 0, y = 0, shown = true, parent = false, width = 0 }
	function it.set(_, v)
		it.value = v
	end
	function it.color(_, c)
		it.tint = c
	end
	function it.move(_, x, y)
		it.x, it.y = x, y
	end
	function it.show(_, on)
		it.shown = on
	end
	function it.size()
		return #it.value * 3, 12
	end
	function it.destroy() end
	table.insert(texts, it)
	return strict(it, "글 칸(Ui.text)")
end
local tabs, buttons, fields, closes, hits = {}, {}, {}, 0, {}
local COLOR = setmetatable({}, { __index = function(_, k) return k end })
MOCK("Client/lune/ui/ui", strict({
	COLOR = COLOR,
	group = function(_, x, y, w, h, name)
		local f = frame(name or "Group")
		f.x, f.y, f.w, f.h = x, y, w, h
		return f
	end,
	box = function(_, x, y, w, h)
		local f = frame("Box")
		f.x, f.y, f.w, f.h = x, y, w, h
		return f
	end,
	text = function(parent, value, x, y, width, opts)
		local it = textItem(value, opts)
		it.x, it.y, it.width, it.parent = x, y, width, parent
		return it
	end,
	tab = function(_, text, x, y, onClick)
		local it = { frame = frame("Tab"), width = #text * 3, text = text, on = false, click = onClick }
		function it.setOn(_, on)
			it.on = on
		end
		tabs[text] = it
		return strict(it, "탭(Ui.tab)")
	end,
	button = function(_, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button"), click = onClick, text = text, main = (opts or {}).main == true, enabled = true, h = (opts or {}).h }
		function b.setText(_, v)
			b.text = v
		end
		function b.setEnabled(_, on)
			b.enabled = on
		end
		function b.setMain(_, on)
			b.main = on
		end
		buttons[text] = b
		return strict(b, "단추(Ui.button)")
	end,
	field = function(_, x, y, w, h, placeholder)
		local changed = sig()
		local tb = { Text = "", PlaceholderText = placeholder, FocusLost = sig(), focused = false, w = w, captured = 0 }
		function tb:GetPropertyChangedSignal(prop)
			assert(prop == "Text", "적는 칸에서 듣는 것은 Text뿐")
			return changed
		end
		function tb:IsFocused()
			return tb.focused
		end
		function tb:CaptureFocus()
			tb.focused = true
			tb.captured += 1
		end
		function tb:ReleaseFocus()
			tb.focused = false
		end
		tb.changed = changed
		table.insert(fields, tb)
		return tb
	end,
	measure = function(text) return #text * 3 end, -- (탭의 폭 — 위 tab과 같은 셈)
	closeButton = function(_, x, y, onClick)
		closes += 1
		local f = frame("Close")
		f.click = onClick
		return f
	end,
	hit = function()
		local h = { Activated = sig() }
		table.insert(hits, h)
		return h
	end,
}, "Ui"))
local resized = {}
MOCK("Client/lune/stage", strict({
	uiScale = 2,
	uiW = 960,
	uiH = 540,
	REF_W = 960, -- (채팅 창을 옮긴 자리를 화면 안으로 묶는 셈 — 2026-11-09)
	REF_H = 540,
	atPosition = function(_, x, y)
		return UDim2.fromOffset(x, y)
	end,
	move = function(frame, _, x, y) -- (진짜 Stage.move — 옮긴 만큼 · 화면 안 · 2026-11-12)
		frame.Position = UDim2.fromOffset(x, y)
	end,
	insetTop = 0,
	place = function(_, name, at, x, y, w, h)
		local f = frame(name)
		f.at, f.x, f.y, f.w, f.h = at, x, y, w, h
		return f
	end,
	onResize = function(fn)
		table.insert(resized, fn)
	end,
}, "Stage"))
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small_o", KIT.font.small_o, {})
MOCK("Client/modules/ui/pixelText", pixelText)
local sent = {}
local onMsg = nil
local function channel(name)
	return {
		Name = name,
		SendAsync = function(self, text)
			table.insert(sent, { self.Name, text })
			return { Status = Enum.TextChatMessageStatus.Success }
		end,
	}
end
local channels = { RBXGeneral = channel("RBXGeneral"), [CU.party.channel] = channel(CU.party.channel), [CU.guild.channel] = channel(CU.guild.channel) }
local channelFolder = {
	FindFirstChild = function(_, k)
		return channels[k]
	end,
	WaitForChild = function(_, k) -- (귓속말 채널 — 서버가 막 지은 채널을 기다린다: 2026-11-28)
		return channels[k]
	end,
}
local tcsDescendants = {} -- 끝에서 Roblox의 입력줄 설정을 넣어 본다(맡기지 않는다)
local sendingMessage = sig()
SERVICE("TextChatService", {
	GetDescendants = function()
		return tcsDescendants
	end,
	DescendantAdded = sig(),
	SendingMessage = sendingMessage,
	MessageReceived = {
		Connect = function(_, fn)
			onMsg = fn
		end,
	},
	FindFirstChild = function(_, name)
		return if name == "TextChannels" then channelFolder else nil
	end,
	WaitForChild = function(_, name)
		return if name == "TextChannels" then channelFolder else nil
	end,
})
SERVICE("Players", {
	LocalPlayer = { UserId = 7 },
	GetPlayerByUserId = function(_, id)
		return {
			GetAttribute = function()
				return if id == 7 then "달토끼" else "별빛"
			end,
		}
	end,
})
local UIS = { InputBegan = sig(), InputChanged = sig(), InputEnded = sig(), focused = nil }
function UIS:GetFocusedTextBox()
	return UIS.focused
end
SERVICE("UserInputService", UIS)

local Chat = req("Client/lune/chat")
local root = frame("HudRoot")
local ok, err = pcall(Chat.init, root)
expect(ok, "채팅 창을 끝까지 짓는다 — " .. tostring(err))
if ok then
	local function holder()
		for i = #frames, 1, -1 do
			local f = frames[i]
			if f.Name == "Chat" and not f.gone then
				return f
			end
		end
		return nil
	end
	local function liveRows()
		local out = {}
		local now = holder()
		for _, t in texts do
			if t.opts.raw and t.parent == now then
				table.insert(out, t)
			end
		end
		return out
	end
	local small = UI.hud.chat
	local h = holder()
	expect(h ~= nil and h.at == small.at and h.x == small.x, "PC: HUD 「채팅」 칸의 자리에")
	eq(h and h.y, small.y + small.h - CU.layout.small.h, "작게: 판의 아래 끝 = 칸의 아래 끝(위로 자란다)")
	eq(#liveRows(), CU.layout.small.lines * 2, "작게: 글 세 줄(이름 · 글 칸 둘씩)")
	eq(next(tabs), nil, "작게: 탭이 없다")
	expect(buttons["일반"] and buttons["일반"].main and buttons["파티"] and not buttons["파티"].main, "보낼 곳 둘 — 처음은 「일반」")
	eq(buttons["일반"].h, CU.inputH, "보낼 곳 단추는 입력줄 높이")
	local field = fields[#fields]
	eq(field.PlaceholderText, CU.hint, "적는 칸의 안내 「Enter로 채팅」")
	-- 받은 글: 맨 아래 줄에 이름과 글이 따로(이름 = 캐릭터의 이름)
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "안녕하세요", Status = Enum.TextChatMessageStatus.Success })
	local rows = liveRows()
	local lastHead, lastBody = rows[#rows - 1], rows[#rows]
	expect(lastHead.value == "별빛: " and lastBody.value == "안녕하세요", "맨 아래 줄 = 「별빛: 」 + 「안녕하세요」")
	expect(lastHead.tint ~= nil and lastHead.tint.hex == string.lower(CU.nameColor) and lastBody.tint.hex == string.lower(CU.textColor), "이름 · 글의 색")
	expect(lastBody.x > lastHead.x, "글은 이름 뒤에서 시작한다")
	-- 크게: 탭 넷 · 여덟 줄 · 판이 위로 자란다
	local toggles = #hits
	expect(toggles >= 2, "「+ / −」 · 「_」(최소화 — 2026-11-07) 단추가 있다")
	hits[#hits - 1].Activated:Fire() -- (입력줄 오른쪽 끝: 「_」가 맨 끝 · 그 왼쪽이 「+ / −」)
	h = holder()
	eq(h and h.y, small.y + small.h - CU.layout.big.h, "크게: 아래 끝은 그대로 · 위로 자란다")
	eq(#liveRows(), CU.layout.big.lines * 2, "크게: 글 여덟 줄")
	for _, t in CU.tabs do
		if t.id ~= "guild" then
			expect(tabs[t.name] ~= nil, "탭 " .. t.name)
		end
	end
	expect(tabs["전체"].on and not tabs["파티"].on, "처음 탭 = 전체")
	-- 파티 글을 받고 파티 탭을 누르면 그 글만
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = CU.party.channel }, Text = "보스 가요", Status = Enum.TextChatMessageStatus.Success })
	tabs["파티"].click()
	eq(Chat.tab, "party", "파티 탭을 골랐다")
	local shown = {}
	for _, t in liveRows() do
		if t.value ~= "" then
			table.insert(shown, t.value)
		end
	end
	expect(table.concat(shown, "|") == "[파티] 별빛: |보스 가요", "파티 탭에는 파티 글만 — " .. table.concat(shown, "|"))
	tabs["전체"].click()
	-- 길드(2026-11-24 — 길드 시스템): 길드가 없는 사람의 판은 전과 똑같다(탭 넷 · 보낼 곳 둘 · 적는 칸의 폭 그대로). 길드가 생기면 「길드」 탭 · 보낼 곳이 생긴다
	do
		local ChatLog = req("ReplicatedStorage/shared/lune/ui/chatLog")
		local Lb = CU.layout.big
		expect(tabs["길드"] == nil and buttons["길드"] == nil, "길드가 없으면 「길드」 탭 · 보낼 곳이 없다")
		local xs2, fx2, fw2 = ChatLog.inputRow(Lb, 2)
		eq(fields[#fields].w, fw2, "길드가 없으면 적는 칸의 폭 = 보낼 곳 둘일 때의 폭")
		expect(#xs2 == 2 and fx2 + fw2 == Lb.fieldX + Lb.fieldW and fw2 == Lb.fieldW + Lb.chanW + 3 and fw2 >= 120, ("보낼 곳 둘: 칸의 오른쪽 끝은 그대로 · 폭 %d(120 이상)"):format(fw2))
		for name, Lc in CU.layout do
			local xs3, fx3, fw3 = ChatLog.inputRow(Lc, #CU.send)
			expect(#Lc.chanX == #CU.send and fx3 == Lc.fieldX and fw3 == Lc.fieldW and xs3[3] == Lc.chanX[3], name .. ": 보낼 곳 셋의 셈 = 자료의 판")
			expect(Lc.chanX[#Lc.chanX] + Lc.chanW <= Lc.fieldX and Lc.fieldW >= 100, ("%s: 보낼 곳 셋이 적는 칸과 겹치지 않고 칸의 폭 %d ≥ 100"):format(name, Lc.fieldW))
		end
		Chat.setGuild(true)
		expect(tabs["길드"] ~= nil and buttons["길드"] ~= nil and not buttons["길드"].main, "길드가 생기면 「길드」 탭 · 보낼 곳이 생긴다(처음에는 꺼져 있다)")
		eq(fields[#fields].w, Lb.fieldW, "길드가 있으면 적는 칸 = 자료의 폭(보낼 곳 셋)")
		expect(tabs["전체"].on and buttons["일반"].main, "판을 다시 지어도 보던 탭 · 보낼 곳 그대로")
		-- 길드 채널의 글은 「[길드] 이름: 」 · 길드 탭에는 그 글만 · 줄 전체가 chatUi.guild.color
		onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = CU.guild.channel }, Text = "길드 하우스로", Status = Enum.TextChatMessageStatus.Success })
		tabs["길드"].click()
		eq(Chat.tab, "guild", "길드 탭을 골랐다")
		local seen, tints = {}, {}
		for _, t in liveRows() do
			if t.value ~= "" then
				table.insert(seen, t.value)
				table.insert(tints, t.tint and t.tint.hex or "?")
			end
		end
		expect(table.concat(seen, "|") == "[길드] 별빛: |길드 하우스로", "길드 탭에는 길드 글만 — " .. table.concat(seen, "|"))
		expect(tints[1] == string.lower(CU.guild.color) and tints[2] == string.lower(CU.guild.color), "길드 글의 색 — " .. table.concat(tints, "|"))
		expect(CU.guild.color ~= CU.party.color and CU.guild.color ~= CU.noteColor and CU.guild.color ~= CU.nameColor and CU.guild.color ~= CU.textColor, "길드의 색이 다른 글의 색과 다르다")
		expect(CU.guild.channel ~= CU.party.channel and CU.guild.channel ~= "RBXGeneral", "길드 채널의 이름이 다른 채널과 다르다")
		tabs["파티"].click()
		seen = {}
		for _, t in liveRows() do
			if t.value ~= "" then
				table.insert(seen, t.value)
			end
		end
		expect(table.concat(seen, "|") == "[파티] 별빛: |보스 가요", "파티 탭에 길드 글이 섞이지 않는다 — " .. table.concat(seen, "|"))
		tabs["전체"].click()
		-- 길드로 보낸다
		buttons["길드"].click()
		expect(buttons["길드"].main and not buttons["일반"].main and not buttons["파티"].main, "「길드」를 고르면 그것만 민트")
		local f = fields[#fields]
		local n = #sent
		f.focused = true
		f.Text = "길드 있어요"
		f.FocusLost:Fire(true)
		expect(#sent == n + 1 and sent[#sent][1] == CU.guild.channel and sent[#sent][2] == "길드 있어요", "Enter = 길드 채널로 보낸다")
		local function told()
			local c = 0
			for _, e in Chat.log.list do
				c += if e.kind == "note" and e.text == CU.noGuild then 1 else 0
			end
			return c
		end
		eq(told(), 0, "길드가 있으면 알림이 없다")
		-- 길드에서 막 나온 틈(판이 아직 안 바뀌었다)에 보내면 「나에게만 보인다」고 알린다
		Chat.inGuild = false
		f.focused = true
		f.Text = "길드 있나요"
		f.FocusLost:Fire(true)
		eq(told(), 1, "길드가 없으면 「길드가 없어 나에게만 보인다」")
		Chat.inGuild = true
		-- 길드에서 나오면: 길드 탭을 보던 중 · 길드로 보내던 중이면 전체 · 일반으로 · 탭과 단추가 사라진다 · 적는 칸이 다시 넓어진다
		tabs["길드"].click()
		f = fields[#fields]
		f.Text = "적던 글"
		f.changed:Fire()
		tabs["길드"], buttons["길드"] = nil, nil
		Chat.setGuild(false)
		expect(Chat.tab == "all" and Chat.sendTo == "near", "길드에서 나오면 전체 탭 · 일반으로 — " .. Chat.tab .. " · " .. Chat.sendTo)
		expect(tabs["길드"] == nil and buttons["길드"] == nil, "「길드」 탭 · 보낼 곳이 사라진다")
		expect(tabs["전체"].on and buttons["일반"].main, "전체 탭 · 「일반」이 켜져 있다")
		eq(fields[#fields].w, fw2, "적는 칸이 다시 보낼 곳 둘일 때의 폭")
		eq(fields[#fields].Text, "적던 글", "판을 다시 지어도 적던 글이 남는다")
		fields[#fields].Text = ""
		fields[#fields].changed:Fire()
		Chat.setGuild(false)
	end
	-- 보낼 곳 · 적고 Enter = 보내기
	buttons["파티"].click()
	expect(buttons["파티"].main and not buttons["일반"].main, "「파티」를 고르면 민트")
	field = fields[#fields]
	eq(field.MultiLine, false, "Enter = 칸을 떠나며 보낸다(줄바꿈을 받지 않는다)")
	-- Enter = 보낸다(처음처럼 — 2026-11-07: 줄바꿈 · 기다리기 · 커서 옮기기 · Roblox에 맡기기 · 보이는 글 모두 한글의 마지막 글자를 되살리지 못했다)
	local count = #sent
	field.focused = true
	field.Text = "같이 가요"
	field.FocusLost:Fire(true)
	expect(sent[#sent] and sent[#sent][1] == CU.party.channel and sent[#sent][2] == "같이 가요", "Enter = 파티로 보낸다")
	eq(#sent, count + 1, "한 번만 보낸다")
	eq(field.Text, "", "보내면 칸이 비워진다")
	-- (11-07: 「보이는 글」(ContentText)을 지켜보는 길은 걷었다 — 조합 중인 글자는 ContentText에도 없었다. Roblox의 버그: 한글의 마지막 글자는 스페이스로 확정해야 간다)
	buttons["일반"].click()
	field.Text = "안 보낸다"
	local before = #sent
	field.FocusLost:Fire(false)
	eq(#sent, before, "Enter 없이 칸을 떠나면 보내지 않는다(적던 글은 남는다)")
	eq(field.Text, "안 보낸다", "적던 글이 남는다")
	field.Text = string.rep("가", CU.maxLen + 10)
	field.changed:Fire()
	eq(utf8.len(field.Text), CU.maxLen, "칸에서 maxLen자까지만")
	field.Text = ""
	-- Enter = 적는 칸으로(PC)
	clock.now += 1
	UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.Return })
	eq(field.captured, 1, "Enter를 누르면 적는 칸으로")
	field.focused = false
	-- 휠로 올려 본다(글이 칸보다 많을 때)
	for i = 1, 20 do
		onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "줄 " .. i, Status = Enum.TextChatMessageStatus.Success })
	end
	local area
	for i = #frames, 1, -1 do
		if frames[i].Name == "LogArea" and not frames[i].gone then
			area = frames[i]
			break
		end
	end
	expect(area ~= nil, "글 칸 위에 휠 · 끌기를 받는 자리")
	if area then
		area.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseWheel, Position = { Z = 1 } })
		expect(Chat.scroll > 0, "휠을 올리면 지난 글 쪽으로")
	end
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "새 글", Status = Enum.TextChatMessageStatus.Success })
	expect(Chat.scroll > 0, "올려 보는 동안 새 글이 와도 그 자리 그대로")
	-- 최소화(2026-11-07 사용자 "채팅시스템 최소화도 가능해야한다 메이플 채팅이랑 똑같이"): 「_」 = 가장 최근 글 한 줄 + 입력줄(아래 끝 그대로) · 「□」 = 접기 전 크기로
	local bigH = holder()
	hits[#hits].Activated:Fire()
	h = holder()
	eq(Chat.min, true, "「_」를 누르면 최소화")
	eq(h and h.y, bigH.y + bigH.h - CU.layout.min.h, "최소화: 아래 끝은 그대로")
	eq(#liveRows(), CU.layout.min.lines * 2, "최소화: 글 한 줄")
	eq(Chat.scroll, 0, "최소화하면 맨 아래 글")
	hits[#hits].Activated:Fire()
	h = holder()
	eq(Chat.min, false, "「□」를 누르면 편다")
	eq(h and h.h, bigH.h, "펴면 접기 전 크기(크게) 그대로")
	-- 폰: 「×」 · 닫힌 채 시작 · 열고 닫기 · 단추를 숨기고 보인다
	local opened = {}
	Chat.onOpen = function(on)
		table.insert(opened, on)
	end
	local closesBefore = closes
	Chat.setTouch(true)
	h = holder()
	expect(h ~= nil and h.at == UI.hudTouch.chat.at and h.y == UI.hudTouch.chat.y, "폰: HUDTOUCH 「채팅」의 자리(위 끝 그대로)")
	eq(h and h.Visible, false, "폰: 닫힌 채 시작")
	eq(closes, closesBefore + 1, "폰: 판 안에 「×」")
	eq(fields[#fields].PlaceholderText, CU.hintTouch, "폰의 안내 「눌러서 채팅」")
	Chat.toggle()
	eq(h.Visible, true, "「채팅」 단추 = 연다")
	eq(opened[#opened], true, "열리면 boot가 단추를 숨긴다")
	Chat.setOpen(false)
	eq(h.Visible, false, "「×」 = 닫는다")
	-- (2026-11-19 phone review) left-hand layout: the panel moves to the top right (below the shortcut row) - the mirrored skill buttons take the bottom left
	do
		local L = UI.hudTouchLeft and UI.hudTouchLeft.chat
		expect(L ~= nil and L.at == "tr" and L.h == UI.hudTouch.chat.h and L.w == UI.hudTouch.chat.w, "design: the left-hand layout has its own chat spot (top right, same size)")
		expect(L ~= nil and L.y >= UI.touchBar.y + UI.touchBar.tile, "design: it starts below the shortcut row")
		Chat.setOpen(true)
		Chat.setLeft(true)
		local hl = holder()
		expect(hl ~= nil and L ~= nil and hl.at == L.at and hl.x == L.x and hl.y == L.y, "left-hand: the panel is built at the left-hand spot")
		eq(hl and hl.Visible, true, "left-hand: an open panel stays open through the move")
		Chat.setLeft(false)
		local hr = holder()
		expect(hr ~= nil and hr.at == UI.hudTouch.chat.at and hr.x == UI.hudTouch.chat.x and hr.y == UI.hudTouch.chat.y, "back to the usual phone spot")
		Chat.setOpen(false)
		h = holder()
	end
	-- 언어가 바뀌면 다시 짓는다(탭의 폭)
	local n = #frames
	local ok2, err2 = pcall(Chat.build)
	expect(ok2 and #frames > n, "다시 짓는다 — " .. tostring(err2))
	-- 화면 크기가 바뀌어도 그대로면 다시 짓지 않는다 · 바뀌면 다시
	for _, fn in resized do
		fn()
	end
	n = #frames
	for _, fn in resized do
		fn()
	end
	eq(#frames, n, "격자 · 띠가 그대로면 다시 짓지 않는다")
	-- Roblox 채팅에 칸을 맡기지 않는다(2026-11-07: 맡긴 칸은 스크립트로 잡을 수 없어 Enter로 열리지 않았고, 마지막 글자도 그대로 빠졌다)
	local barCfg = { ClassName = "ChatInputBarConfiguration", Enabled = true }
	table.insert(tcsDescendants, barCfg)
	-- 귓속말(2026-11-28 사용자 "귓속말이 지금 귓속말이 맞아? 그냥 채팅으로 나오는거같은데"): 친구 창의 「귓속말」 → 보낼 곳 「귓말」(그 사람에게만) · 적는 칸의 안내 ·
	--  받은 글 「[귓속말] 보낸 사람 → 나: 」 · 보낸 글 「[귓속말] 나 → 상대: 」 · 연보라 · 「귓속말」 탭 · 「일반」을 누르면 일반으로 · /ㅈ(한글 자판의 /w)
	do
		local WCH = "LuneWhisper_7_8"
		channels[WCH] = channel(WCH)
		Chat.openWhisper = function(name)
			return WCH, if name == "별빛" then "별빛" else name, nil
		end
		Chat.setTouch(false) -- (PC 크게 — 탭이 보인다)
		Chat.setBig(true)
		expect(buttons["귓말"] == nil, "귓속말 상대가 없으면 「귓말」 단추가 없다")
		Chat.whisper("별빛")
		expect(buttons["귓말"] ~= nil and buttons["귓말"].main and not buttons["일반"].main, "친구 창의 「귓속말」 = 보낼 곳 「귓말」이 켜진다")
		local f = fields[#fields]
		eq(f.PlaceholderText, "별빛 님에게 귓속말", "적는 칸 = 「별빛 님에게 귓속말」")
		local n = #sent
		f.focused = false
		f.Text = "비밀이야"
		f.FocusLost:Fire(true)
		expect(#sent == n + 1 and sent[#sent][1] == WCH and sent[#sent][2] == "비밀이야", "「귓말」이 켜져 있으면 적은 글이 두 사람의 채널로")
		onMsg({ TextSource = { UserId = 7 }, TextChannel = { Name = WCH }, Text = "비밀이야", Status = Enum.TextChatMessageStatus.Success })
		onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = WCH }, Text = "알았어", Status = Enum.TextChatMessageStatus.Success })
		tabs["귓속말"].click()
		eq(Chat.tab, "whisper", "「귓속말」 탭")
		local seen, tints = {}, {}
		for _, t in liveRows() do
			if t.value ~= "" then
				table.insert(seen, t.value)
				table.insert(tints, t.tint and t.tint.hex or "?")
			end
		end
		eq(table.concat(seen, "|"), "[귓속말] 나 → 별빛: |비밀이야|[귓속말] 별빛 → 나: |알았어", "귓속말 탭에는 귓속말만 · 보낸 글 「나 → 별빛」 · 받은 글 「별빛 → 나」")
		local allW = true
		for _, x in tints do
			allW = allW and x == string.lower(CU.whisper.color)
		end
		expect(allW, "귓속말 줄은 모두 연보라 — " .. table.concat(tints, "|"))
		tabs["전체"].click()
		buttons["일반"].click()
		expect(buttons["일반"].main and buttons["귓말"] and not buttons["귓말"].main, "「일반」을 누르면 일반으로(「귓말」 단추는 남는다)")
		eq(fields[#fields].PlaceholderText, CU.hint, "적는 칸의 안내가 「Enter로 채팅」으로")
		n = #sent
		f = fields[#fields]
		f.focused = false
		f.Text = "/ㅈ 별빛 또 봐"
		f.FocusLost:Fire(true)
		expect(#sent == n + 1 and sent[#sent][1] == WCH and sent[#sent][2] == "또 봐", "한글 자판으로 친 「/ㅈ 이름 할 말」도 귓속말")
		expect(Chat.sendTo == "whisper" and buttons["귓말"].main, "/w로 보내면 보낼 곳이 그 사람에게로")
		buttons["일반"].click()
		Chat.openWhisper = nil
		-- 탭 여섯(귓속말을 더한 뒤)이 판의 폭 안에 든다 — 한국어 · 영어, 진짜 도트 글씨의 폭(Ui.tab = 글의 폭 · 사이 10점 · 폰은 오른쪽 끝에 「×」)
		local Lang = req("ReplicatedStorage/shared/lune/lang")
		pixelText.Register("small", KIT.font.small, {}) -- (탭의 글 = 작은 글씨)
		for _, code in { "ko", "en" } do
			Lang.set(code)
			for _, mode in { "big", "touch" } do
				local Lc = CU.layout[mode]
				local sum = 0
				for _, t in CU.tabs do
					sum += (pixelText.Measure(Lang.t(t.name), "small"))
				end
				local right = if Lc.close then Lc.closeX - 4 else UI.hud.chat.w - CU.pad
				local full = CU.pad + 2 + sum + 10 * (#CU.tabs - 1)
				local tight = CU.pad + 2 + sum + Chat.TAB_GAP_MIN * (#CU.tabs - 1)
				expect(tight <= right, ("%s · %s: 탭 여섯 — 사이를 %d점으로 좁히면 끝 %d ≤ %d(사이 10점이면 %d)"):format(code, mode, Chat.TAB_GAP_MIN, tight, right, full))
				if code == "ko" then
					expect(full <= right, ("한국어 %s: 탭 사이 10점 그대로 든다(%d ≤ %d)"):format(mode, full, right))
				end
			end
		end
		Lang.set("ko")
	end
	local ok3, err3 = pcall(Chat.build)
	expect(ok3, "다시 짓는다 — " .. tostring(err3))
	eq(barCfg.TextBox, nil, "우리 칸을 Roblox 채팅에 넘기지 않는다")
	-- 옮긴 자리(2026-11-09 사용자 "채팅창 위치 웹처럼 자유롭게 배치할수있는기능"): 판 위 가운데의 손잡이 · 옮긴 만큼 · 화면 밖으로는 나가지 않는다 · 처음 자리로
	Chat.setTouch(false) -- (PC만 옮긴다 — 폰은 처음 자리 그대로)
	Chat.setPos(nil)
	local p0 = holder()
	local gripFound = false
	for _, f in frames do
		if f.Name == "Grip" and not f.gone then
			gripFound = true
		end
	end
	expect(gripFound, "PC: 판 위의 손잡이(Grip)")
	Chat.setPos({ x = 100, y = -50 })
	local p1 = holder()
	expect(p1.x == p0.x + 100 and p1.y == p0.y - 50, ("옮긴 만큼 놓인다(%d, %d → %d, %d)"):format(p0.x, p0.y, p1.x, p1.y))
	Chat.setPos({ x = 5000, y = -5000 })
	local p2 = holder()
	expect(p2.x + p2.w <= 960 and p2.y >= 6, ("화면 밖으로 나가지 않는다(손잡이까지 — %d, %d)"):format(p2.x, p2.y))
	Chat.setPos(nil)
	local p3 = holder()
	expect(p3.x == p0.x and p3.y == p0.y, "처음 자리로 돌아간다")
	-- 계정에 남는 꼴(sim/account.luau sound.chat): 정수 x · y만 · 틀리면 처음 자리
	local Account = req("ReplicatedStorage/shared/lune/sim/account")
	local good = Account.cleanSound({ music = 3, sfx = 3, on = true, chat = { x = 120, y = -40 } })
	expect(good and good.chat and good.chat.x == 120 and good.chat.y == -40, "옮긴 자리를 계정에 적는다")
	local bad = Account.cleanSound({ music = 3, sfx = 3, on = true, chat = { x = 1.5, y = "a" } })
	expect(bad and bad.chat == nil, "꼴이 틀린 자리는 버린다(처음 자리)")
end
