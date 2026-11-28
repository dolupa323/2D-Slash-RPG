-- 「달의 계승자」 — 2026-11-19 불편한 것 고치기에서 손댄 창을 화면 없이 짓고 눌러 본다(가짜 부품은 진짜와 같은 모양 — 없는 칸을 읽으면 바로 오류).
--  까닭(기억 ui-window-build-test — 2026-10-26 능력치 창이 글 칸에 없는 .frame 하나로 통째로 비었다): 창을 고치면 그 창을 짓는 시험이 있어야 한다.
--  보는 것:
--   ① 파티 창: 끝까지 짓고 채운다 · 같은 맵의 사람이 넷을 넘어도 모두 줄이 생긴다(스크롤) · 「초대」를 누르면 「보냄」 · 「파티 나가기」는 두 번 눌러야
--   ② 짧은 알림(Guide.toast): 「안 된 까닭」이 창 위의 층(z 520)에 뜨고 시간이 지나면 사라진다 · 빈 글은 띄우지 않는다
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollingEnabled = false, ScrollBarThickness = 0 }
	function f:Destroy() end
	return f
end
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
	end })
end
local texts, buttons, scrolls, groups = {}, {}, {}, {}
local function textItem(t, parent)
	local it = { label = { Frame = frame("Text"), Width = 40, Height = 12 }, text = t, shown = true, parent = parent }
	function it.set(_, v) it.text = v end
	function it.color(_, c) it.c = c end
	function it.move() end
	function it.show(_, on) it.shown = on end
	function it.size() return 40, 12 end
	function it.destroy() end
	table.insert(texts, it)
	return strict(it, "글 칸(Ui.text)")
end
local UiMock = {
	COLOR = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end }),
	M = { body = 12, small = 9, bodyLine = 16, smallLine = 13, button = 26 },
	group = function(_, x, y, w, h, name) return frame(name or "Group") end,
	box = function() return frame("Box") end,
	line = function() return frame("Line") end,
	text = function(parent, t) return textItem(t, parent) end,
	scroll = function(_, x, y, w, h, contentH)
		local f = frame("Scroll")
		f.h, f.contentH = h, contentH
		table.insert(scrolls, f)
		return f
	end,
	button = function(parent, text, x, y, w, onClick)
		local b = { frame = frame("Button"), click = onClick, text = text, enabled = true, parent = parent }
		function b.setText(_, v) b.text = v end
		function b.setEnabled(_, on) b.enabled = on end
		function b.setMain() end
		table.insert(buttons, b)
		return strict(b, "단추(Ui.button)")
	end,
	measure = function(t) return #t * 4 end,
}
MOCK("Client/lune/ui/ui", UiMock)
MOCK("Client/lune/stage", {
	REF_W = 960, REF_H = 540, uiW = 960, uiH = 540, ui = frame("Ui"),
	group = function(_, name, z)
		local f = frame(name)
		f.z = z
		groups[name] = f
		return f
	end,
	place = function(_, name, at, x, y, w, h)
		local f = frame(name)
		f.at, f.x, f.y, f.w, f.h = at, x, y, w, h
		groups[name] = f
		return f
	end,
	move = function() end,
})

-- ---- ① 파티 창 ----
do
	local Party = req("ReplicatedStorage/shared/lune/sim/party")
	local PartyWindow = req("Client/lune/ui/partyWindow")
	local sent = {}
	local others = {}
	for i = 1, 7 do
		table.insert(others, { id = 100 + i, level = 10 + i, name = "곁사람" .. i })
	end
	local party = nil
	local ctx = {
		send = function(...) table.insert(sent, { ... }) end,
		me = function() return { level = 30 } end,
		party = function() return party end,
		myId = function() return 1 end,
		others = function() return others end,
	}
	local w, h = PartyWindow.size()
	local ok, view = pcall(PartyWindow.build, frame("Body"), ctx, w, h)
	expect(ok, "파티 창을 끝까지 짓는다 — " .. tostring(view))
	if ok then
		local ok2, err = pcall(view.refresh)
		expect(ok2, "채운다 — " .. tostring(err))
		local invites = {}
		for _, b in buttons do
			if b.text == "초대" and b.frame.Visible then
				table.insert(invites, b)
			end
		end
		eq(#invites, 7, "같은 맵의 사람 일곱 모두에 「초대」 단추(그 전: 넷까지만)")
		expect(#scrolls == 1 and scrolls[1].ScrollingEnabled == true and scrolls[1].CanvasSize.Y.Offset >= 7 * (26 + 4), "넷을 넘으면 스크롤이 켜지고 일곱 줄만큼 길다")
		local seen = 0
		for _, t in texts do
			if string.find(t.text, "곁사람", 1, true) then
				seen += 1
			end
		end
		eq(seen, 7, "일곱 사람의 이름이 모두 적힌다")
		-- 초대: 누르면 서버에 보내고 그 단추가 「보냄」(꺼진다)
		invites[6].click()
		local last = sent[#sent]
		expect(last and last[1] == "Party" and last[2] == "invite" and last[3] == 106, "여섯째 사람을 초대한다")
		eq(invites[6].text, PartyWindow.SENT, "누른 단추가 「보냄」")
		view.refresh()
		expect(invites[6].text == PartyWindow.SENT and invites[6].enabled == false, "다시 그려도 「보냄」 · 꺼져 있다")
		expect(invites[5].text == "초대" and invites[5].enabled == true, "다른 줄은 그대로")
		-- 파티 나가기: 두 번 눌러야
		party = { leader = 1, members = { { id = 1, level = 30, name = "나" }, { id = 101, level = 11, name = "곁사람1" } } }
		view.refresh()
		local leave = nil
		for _, b in buttons do
			if b.text == "파티 나가기" then
				leave = b
			end
		end
		expect(leave ~= nil and leave.enabled, "「파티 나가기」가 눌린다")
		if leave then
			local n = #sent
			leave.click()
			eq(#sent, n, "한 번 누르면 아직 나가지 않는다")
			eq(leave.text, "한 번 더 눌러 확인", "단추의 글이 바뀐다")
			leave.click()
			last = sent[#sent]
			expect(#sent == n + 1 and last[1] == "Party" and last[2] == "leave", "다시 누르면 나간다")
			eq(leave.text, "파티 나가기", "글이 돌아온다")
		end
		-- 같은 맵에 아무도 없으면
		others = {}
		view.refresh()
		local none = false
		for _, t in texts do
			none = none or t.text == "아무도 없다"
		end
		expect(none, "아무도 없으면 「아무도 없다」")
		expect(scrolls[1].ScrollingEnabled == false, "넷 이하면 스크롤이 꺼진다")
	end
end

-- ---- ② 짧은 알림 ----
do
	MOCK("ReplicatedStorage/shared/lune/ui/guideText", { W = 300, LINES = 2 })
	local Guide = req("Client/lune/guide")
	local n = #texts
	local ok, err = pcall(Guide.toast, "가방이 가득하다", "bad")
	expect(ok, "짧은 알림을 띄운다 — " .. tostring(err))
	expect(groups.Toast ~= nil and groups.Toast.z == Guide.TOAST.z and Guide.TOAST.z > 500 and Guide.TOAST.z < 900, "창(150) · 달빛 상점(500) 위 · 룬(900) 아래의 층")
	expect(groups.ToastBox ~= nil and groups.ToastBox.at == "bc" and groups.ToastBox.Visible == true, "화면 아래 가운데에 보인다")
	eq(#texts, n + 1, "글 칸 하나")
	eq(texts[#texts].text, "가방이 가득하다", "그 글이 적힌다")
	eq(Guide.toastNow, "가방이 가득하다", "지금 떠 있는 글")
	Guide.toast("달돈이 모자란다", "bad")
	eq(#texts, n + 1, "새 글은 같은 칸을 바꾼다(칸을 또 만들지 않는다)")
	eq(texts[#texts].text, "달돈이 모자란다", "새 글")
	Guide.toast("", "bad")
	Guide.toast(nil)
	eq(texts[#texts].text, "달돈이 모자란다", "빈 글은 띄우지 않는다")
	local okStep = pcall(function()
		for _ = 1, 40 do
			Guide.step(0.1)
		end
	end)
	expect(okStep and groups.ToastBox.Visible == false and Guide.toastNow == nil, ("%.1f초가 지나면 사라진다"):format(Guide.TOAST.seconds))
end

-- ---- (3) phone: a right-side window starts below the shortcut row when it fits (Windows.topFor) ----
do
	UiMock.WIN = UiMock.WIN or { w = 300, pad = 8 }
	local StageMock = req("Client/lune/stage")
	local bar = { on = false, touch = false, size = function() return 284, 44 end }
	MOCK("Client/lune/touchBar", bar)
	local ok, Windows = pcall(req, "Client/lune/ui/windows")
	expect(ok, "windows.luau loads - " .. tostring(Windows))
	if ok then
		local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
		local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
		local TOP = Layout.WIN.top
		local under = UI.touchBar.y + 44 + Windows.BAR_GAP
		StageMock.uiH = 432
		eq(Windows.topFor("right", 300), TOP, "PC / no shortcut row: the usual top")
		bar.on, bar.touch = true, true
		eq(Windows.topFor("right", 300), under, "phone with the row: below the row")
		expect(under >= UI.touchBar.y + UI.touchBar.tile, "below the row means the tiles stay uncovered")
		eq(Windows.topFor("left", 300), TOP, "left-side window: the row is on the right, nothing changes")
		eq(Windows.topFor("right", 432 - under), TOP, "a window too tall to fit below the row keeps the usual top (never shrunk further)")
		eq(Windows.topFor("right", 432 - under - 2), under, "exactly fitting: below the row")
		bar.touch = false
		eq(Windows.topFor("right", 300), TOP, "row hidden (keyboard mode): the usual top")
		-- (2026-11-24 night) while the left button / a finger is down the open windows are not redrawn (a redraw destroys the button under the cursor and the click is lost)
		expect(Windows.pressing() == false, "nothing is pressed at first")
		Windows.press(true)
		expect(Windows.pressing() == true, "pressed: redraws are held")
		local okHeld = pcall(Windows.refresh, { level = 1 })
		expect(okHeld, "a refresh while pressed is put aside without an error")
		Windows.press(false)
		expect(Windows.pressing() == false, "released: redraws go on")
		advance(0.2)
		Windows.press(true)
		advance(1.2)
		expect(Windows.pressing() == false, "a press held longer than a second (a drag, a lost release) no longer holds redraws")
		Windows.press(false)
		StageMock.uiH = 540
	end
end
