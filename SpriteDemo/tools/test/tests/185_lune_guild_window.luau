-- 「달의 계승자」 — 길드 창(client/lune/ui/guildWindow.luau — 2026-11-24)을 화면 없이 짓고 눌러 본다.
--  가짜 부품은 진짜와 같은 모양이다 — 없는 칸을 읽으면 바로 오류(기억 ui-window-build-test: 2026-10-26 능력치 창이 글 칸에 없는 .frame 하나로 통째로 비었다).
--  보는 것:
--   ① 길드가 없을 때: 「길드가 없다」 · 받은 초대의 「받기」 · 「거절」 · 다솜 앞이 아니면 「길드 만들기」가 없다
--   ② 다솜 앞 + 길드 없음: 이름 칸이 보이고, 이름이 비면 안 보내고, 적으면 create를 보낸다
--   ③ 길드장: 이름 · 사람 수 · 공지 고치기(저장 → notice) · 길드원 줄을 고르면 내보내기 / 직위 / 넘기기(두 번 눌러야 보낸다)
--   ④ 길드원: 고치기 · 초대 탭 · 남에게 하는 단추가 없다 · 「길드 나가기」는 두 번 눌러야
--   ⑤ 초대 탭: 사람 여덟 모두 줄이 생기고(스크롤) 누르면 invite + 「보냄」
--   ⑥ 다솜 앞 + 길드: 길드 하우스 열기(길드장 · 두 번) / 길드 하우스로 / 길드원에게는 글만
--   ⑦ 창의 높이가 스마트폰의 창 높이 안 · 안 된 까닭이 까닭 줄에 적힌다 · 열려 있는 동안 20초마다 다시 읽고 닫으면 멈춘다
local function frame(name, parent)
	local f = { Name = name, Visible = true, ZIndex = 1, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), parent = parent, dead = false }
	function f:Destroy() f.dead = true end
	return f
end
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
	end })
end
-- 그 부품이 아직 화면에 있나(위의 틀 가운데 지워진 것이 없다)
local function live(f)
	while f do
		if f.dead then
			return false
		end
		f = f.parent
	end
	return true
end
local texts, buttons, scrolls, fields, hits, tabs = {}, {}, {}, {}, {}, {}
local shownText = {} -- 화면에 낸 게임의 글(사람이 지은 이름 · 공지 = raw는 뺀다) — 끝에서 영문으로 바꿔 본다(2026-11-24)
local function seen(t)
	if typeof(t) == "string" and t ~= "" then
		shownText[t] = true
	end
end
local UiMock
UiMock = {
	COLOR = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end }),
	M = { body = 12, small = 9, bodyLine = 16, smallLine = 13, button = 26 },
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group", parent)
		f.x, f.y, f.w, f.h = x, y, w, h
		return f
	end,
	box = function(parent) return frame("Box", parent) end,
	text = function(parent, t, x, y, w, opts)
		local it = { label = { Frame = frame("Text", parent) }, text = t, parent = parent, x = x, y = y, w = w, raw = opts ~= nil and opts.raw == true }
		if not it.raw then
			seen(t)
		end
		function it.set(_, v)
			it.text = v
			if not it.raw then
				seen(v)
			end
		end
		function it.color() end
		table.insert(texts, it)
		return strict(it, "글 칸(Ui.text)")
	end,
	holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
	scroll = function(parent, x, y, w, h, contentH)
		local f = frame("Scroll", parent)
		f.h, f.contentH = h, contentH
		table.insert(scrolls, f)
		return f
	end,
	field = function(parent, x, y, w, h, placeholder)
		local holder = frame("Field", parent)
		local box = { Text = "", Parent = holder, placeholder = placeholder, y = y, w = w, h = h }
		seen(placeholder)
		table.insert(fields, box)
		return strict(box, "적는 칸(Ui.field)")
	end,
	hit = function(parent)
		local h = { parent = parent, Activated = {} }
		function h.Activated:Connect(fn) h.fn = fn end
		table.insert(hits, h)
		return h
	end,
	tab = function(parent, text, x, y, onClick)
		local t = { frame = frame("Tab", parent), width = #text * 4, on = false, text = text, click = onClick, x = x }
		seen(text)
		function t.setOn(_, on) t.on = on end
		table.insert(tabs, t)
		return strict(t, "탭(Ui.tab)")
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button", parent), click = onClick, text = text, enabled = true, x = x, y = y, w = w, h = opts and opts.h or 26 }
		seen(text)
		function b.setText(_, v)
			b.text = v
			seen(v)
		end
		function b.setEnabled(_, on) b.enabled = on end
		b.main = opts ~= nil and opts.main == true
		function b.setMain(_, on) b.main = on end
		table.insert(buttons, b)
		return strict(b, "단추(Ui.button)")
	end,
	worldIcon = function(parent, name, x, y, s)
		local f = frame("Icon", parent)
		f.icon, f.x, f.y, f.s = name, x, y, s
		return f
	end,
	measure = function(t) return #t * 4 end,
}
MOCK("Client/lune/ui/ui", strict(UiMock, "Ui"))

local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local GuildWindow = req("Client/lune/ui/guildWindow")
local WORDS, ROLES, RULE = UI.guild.words, UI.guild.roles, UI.guild.rule

local function button(name)
	local found = nil
	for _, b in buttons do
		if b.frame.Name == name and live(b.frame) then
			found = b
		end
	end
	return found
end
local function hasText(s)
	for _, t in texts do
		if live(t.label.Frame) and string.find(t.text, s, 1, true) then
			return true
		end
	end
	return false
end
local function liveTabs()
	local out = {}
	for _, t in tabs do
		if live(t.frame) then
			table.insert(out, t)
		end
	end
	return out
end
local function rowHit(i)
	local found = nil
	for _, h in hits do
		if h.parent.Name == "Row" .. i and live(h.parent) then
			found = h
		end
	end
	return found
end
local function liveScroll()
	local found = nil
	for _, s in scrolls do
		if live(s) then
			found = s
		end
	end
	return found
end

local got = nil
local sent, fetched = {}, 0
local ctx = {
	guild = function() return got end,
	guildFetch = function() fetched += 1 end,
	guildDo = function(...) table.insert(sent, { ... }) end,
}
local body = nil
local function open(arg)
	local w, h = GuildWindow.size()
	if body then
		body:Destroy() -- 앞에서 연 창을 닫는다(그 창의 부품은 더 세지 않는다)
	end
	body = frame("Body")
	local ok, view = pcall(GuildWindow.build, body, ctx, w, h, arg)
	expect(ok, "길드 창을 끝까지 짓는다(" .. tostring(arg) .. ") — " .. tostring(view))
	return ok and view or nil
end
local function last()
	return sent[#sent] or {}
end
local function guildView(role, house, notice)
	local can = { invite = role ~= "member", notice = role ~= "member", kick = role ~= "member", master = role == "master", house = role == "master" }
	return { id = "g1", name = "달빛단", notice = notice or "", house = house == true, count = 3, max = RULE.max, me = "k_me", role = role, can = can,
		members = {
			{ key = "k_boss", name = "길드장님", level = 150, role = "master", here = true },
			{ key = "k_off", name = "부길드", level = 120, role = "officer", here = false },
			{ key = "k_mem", name = "새내기", level = 31, role = "member", here = true },
		} }
end

-- ---- ⑦ 크기 ----
do
	local w, h = GuildWindow.size()
	local limit = 318
	expect(h <= limit, ("창의 속 높이 %d가 스마트폰의 창 높이 %d 안"):format(h, limit))
	expect(w <= Layout.WIN.bodyW + 80, ("창의 속 폭 %d"):format(w))
	local Y = GuildWindow.Y
	-- 공지 = 제목 한 줄 + 글 두 줄(작은 글 한 줄 13점) — 그 아래에 탭(높이 16) · 목록 · 단추 세 줄 · 까닭 줄
	expect(Y.notice + 14 + 2 * 13 <= Y.tabs and Y.notice + 14 + 18 <= Y.tabs and Y.tabs + 16 <= Y.list and Y.list + GuildWindow.LIST_H <= Y.act and Y.act + 26 <= Y.leave and Y.leave + 26 <= Y.clerk and Y.clerk + 26 <= Y.why, "줄들이 위에서부터 겹치지 않는다")
end

-- ---- ① 길드가 없을 때 ----
do
	got = nil
	local view = open(nil)
	if view then
		eq(fetched, 1, "열면 서버에 한 번 묻는다")
		expect(hasText("…"), "받기 전에는 「…」")
		got = { guild = false, ask = false, who = {} }
		view.refresh()
		expect(hasText(WORDS.none), "「길드가 없다」")
		expect(hasText(WORDS.noneHint), "어디서 만드는지 적는다")
		expect(button("Make") == nil, "다솜 앞이 아니면 「길드 만들기」가 없다")
		expect(fields[#fields - 1].Parent.Visible == false and fields[#fields].Parent.Visible == false, "이름 칸 · 공지 칸이 숨어 있다")
		expect(button("Accept") == nil, "초대가 없으면 「받기」가 없다")
		got = { guild = false, ask = { name = "길드장님", guild = "달빛단" }, who = {} }
		view.refresh()
		expect(hasText("길드장님") and hasText("달빛단"), "받은 초대에 보낸 사람 · 길드 이름이 적힌다")
		local acc, dec = button("Accept"), button("Decline")
		expect(acc ~= nil and dec ~= nil, "「받기」 · 「거절」")
		if acc and dec then
			eq(acc.text, WORDS.yes, "받기의 글")
			expect(acc.x + acc.w <= dec.x, "두 단추가 겹치지 않는다")
			acc.click()
			eq(last()[1], "accept", "받기를 누르면 accept")
			dec.click()
			eq(last()[1], "decline", "거절을 누르면 decline")
		end
		got = { guild = false, ask = false, who = {}, why = "길드가 가득 찼다" }
		view.refresh()
		expect(hasText("길드가 가득 찼다"), "안 된 까닭이 까닭 줄에 적힌다")
		-- 다시 읽기
		advance(20.5)
		eq(fetched, 2, "열려 있는 동안 20초 뒤에 다시 묻는다")
		view.destroy()
		advance(45)
		eq(fetched, 2, "닫으면 더 묻지 않는다")
	end
end

-- ---- ② 다솜 앞 + 길드 없음 ----
do
	got = { guild = false, ask = false, who = {} }
	local view = open("clerk")
	if view then
		local nameBox = fields[#fields - 1]
		eq(nameBox.placeholder, WORDS.clerkName, "이름 칸")
		expect(nameBox.Parent.Visible == true, "이름 칸이 보인다")
		local make = button("Make")
		expect(make ~= nil, "「길드 만들기」")
		expect(hasText(tostring(RULE.from)), "드는 값 · 레벨이 적힌다")
		local check = button("Check")
		expect(check ~= nil, "「중복 확인」(2026-11-25)")
		if make and check then
			expect(nameBox.w + 4 <= check.x and check.x + check.w + 4 <= make.x, "이름 칸 · 「중복 확인」 · 「길드 만들기」가 겹치지 않는다")
			local n = #sent
			make.click()
			eq(#sent, n, "이름이 비면 보내지 않는다")
			nameBox.Text = "달빛단"
			make.click()
			eq(#sent, n, "확인하지 않은 이름은 보내지 않는다")
			check.click()
			expect(#sent == n + 1 and last()[1] == "check" and last()[2] == "달빛단", "「중복 확인」은 check를 보낸다")
			got = { guild = false, ask = false, who = {}, checked = "달빛단" }
			view.refresh()
			make = button("Make")
			make.click()
			expect(#sent == n + 2 and last()[1] == "create" and last()[2] == "달빛단", "확인을 통과한 이름이면 create를 보낸다")
			nameBox.Text = "다른이름"
			make.click()
			eq(#sent, n + 2, "확인한 뒤 이름을 고치면 보내지 않는다")
		end
		-- 다솜 앞에서 초대도 와 있을 때(2026-11-24 — Studio에서 지어 보니 「받기 · 거절」이 「길드 만들기」 줄과 겹쳤다): 위에서부터 안내 · 초대의 글 · 단추 · 드는 값 · 이름 칸
		got = { guild = false, ask = { name = "길드장님", guild = "달빛단" }, who = {} }
		view.refresh()
		local acc, mk = button("Accept"), button("Make")
		local askText, costText, hintText = nil, nil, nil
		for _, t in texts do
			if live(t.label.Frame) then
				if string.find(t.text, "길드장님", 1, true) then
					askText = t
				elseif t.text == WORDS.noneHint then
					hintText = t
				elseif string.find(t.text, tostring(RULE.from), 1, true) then
					costText = t
				end
			end
		end
		expect(acc ~= nil and mk ~= nil and askText ~= nil and costText ~= nil and hintText ~= nil, "초대와 「길드 만들기」가 함께 뜬다")
		if acc and mk and askText and costText and hintText then
			local line = 13 -- 작은 글 한 줄
			expect(hintText.y + 2 * line <= askText.y, ("안내 두 줄(%d) 아래에 초대의 글(%d)"):format(hintText.y, askText.y))
			expect(askText.y + 2 * line <= acc.y, ("초대의 글 두 줄(%d) 아래에 단추(%d)"):format(askText.y, acc.y))
			expect(acc.y + acc.h <= costText.y, ("받기 · 거절(%d ~ %d) 아래에 드는 값(%d)"):format(acc.y, acc.y + acc.h, costText.y))
			expect(costText.y + line <= mk.y and mk.y == nameBox.y, ("드는 값(%d) 아래에 이름 칸 · 「길드 만들기」(%d)"):format(costText.y, mk.y))
			expect(mk.y + mk.h <= GuildWindow.Y.why, "「길드 만들기」가 까닭 줄 위")
		end
		view.destroy()
	end
end

-- ---- ③ 길드장 ----
do
	GuildWindow.tab = "members"
	got = { guild = guildView("master", false, "토요일 9시 보스"), who = {} }
	got.guild.me = "k_boss"
	local view = open(nil)
	if view then
		expect(hasText("달빛단"), "길드 이름")
		expect(hasText("3/" .. RULE.max), "사람 수 3/" .. RULE.max)
		expect(hasText("토요일 9시 보스"), "공지")
		expect(hasText(ROLES.master) and hasText(ROLES.officer) and hasText(ROLES.member), "직위 셋이 적힌다")
		expect(hasText("Lv.150 길드장님") and hasText("Lv.31 새내기"), "레벨 · 이름")
		eq(#liveTabs(), 5, "탭 다섯(길드원 / 초대 + 보스 / 스킬 / 직급 — 2026-11-24 저녁)")
		local sc = liveScroll()
		expect(sc ~= nil and sc.contentH == 3 * GuildWindow.ROW, "목록의 길이 = 세 줄")
		-- 공지 고치기
		local edit = button("Edit")
		expect(edit ~= nil, "「고치기」")
		if edit then
			edit.click()
			local noticeBox = fields[#fields]
			expect(noticeBox.Parent.Visible == true, "공지 칸이 보인다")
			eq(noticeBox.Text, "토요일 9시 보스", "지금 공지가 칸에 들어 있다")
			local save, cancel = button("Save"), button("Cancel")
			expect(save ~= nil and cancel ~= nil and button("Edit") == nil, "「저장」 · 「취소」")
			if save and cancel then
				expect(noticeBox.w <= save.x and save.x + save.w <= cancel.x, "칸 · 저장 · 취소가 겹치지 않는다")
				noticeBox.Text = "일요일로 바꿈"
				save.click()
				expect(last()[1] == "notice" and last()[2] == "일요일로 바꿈", "저장을 누르면 notice")
			end
			view.refresh()
			expect(fields[#fields].Parent.Visible == false and button("Edit") ~= nil, "저장한 뒤 칸이 숨는다")
		end
		-- 나를 고르면 단추가 없다
		rowHit(1).fn()
		expect(button("Kick") == nil and button("Give") == nil, "나를 고르면 할 일이 없다")
		-- 부길드장을 고른다
		rowHit(2).fn()
		local kick, role, give = button("Kick"), button("Role"), button("Give")
		expect(kick ~= nil and role ~= nil and give ~= nil, "부길드장을 고르면 내보내기 · 직위 · 넘기기")
		if kick and role and give then
			eq(role.text, WORDS.down, "부길드장에게는 「길드원으로」")
			expect(kick.x + kick.w <= role.x and role.x + role.w <= give.x and give.x + give.w <= GuildWindow.W, "세 단추가 겹치지 않고 창 안")
			local n = #sent
			kick.click()
			eq(#sent, n, "내보내기를 한 번 누르면 아직 안 보낸다")
			kick = button("Kick")
			eq(kick.text, WORDS.sure, "글이 「한 번 더」로 바뀐다")
			kick.click()
			expect(#sent == n + 1 and last()[1] == "kick" and last()[2] == "k_off", "다시 누르면 kick")
			-- 한 번 누르고 기다리면 풀린다
			button("Give").click()
			eq(button("Give").text, WORDS.sure, "넘기기 한 번")
			advance(GuildWindow.SURE + 0.5)
			eq(button("Give").text, WORDS.give, "「한 번 더」의 시간(6초)이 지나면 글이 돌아온다")
			n = #sent
			button("Give").click()
			eq(#sent, n, "풀린 뒤의 첫 누름은 다시 한 번째")
			button("Give").click()
			expect(last()[1] == "master" and last()[2] == "k_off", "넘기기 두 번 → master")
			button("Role").click()
			button("Role").click()
			expect(last()[1] == "role" and last()[2] == "k_off" and last()[3] == "member", "직위 두 번 → role member")
		end
		-- 길드원을 고른다
		rowHit(2).fn() -- 풀기
		rowHit(3).fn()
		role = button("Role")
		expect(role ~= nil and role.text == WORDS.up, "길드원에게는 「부길드장으로」")
		if role then
			role.click()
			button("Role").click()
			expect(last()[1] == "role" and last()[2] == "k_mem" and last()[3] == "officer", "role officer")
		end
		expect(hasText(WORDS.houseOpenAt), "하우스가 없으면 길드장에게 어디서 여는지 적는다")
		expect(button("HouseBuy") == nil and button("HouseGo") == nil, "다솜 앞이 아니면 길드 하우스 단추가 없다")
		view.destroy()
	end
end

-- ---- ⑤ 초대 탭 ----
do
	GuildWindow.tab = "members"
	local who = {}
	for i = 1, 8 do
		table.insert(who, { id = 200 + i, name = "곁사람" .. i, level = 30 + i })
	end
	got = { guild = guildView("officer", false), who = who }
	got.guild.me = "k_off"
	local view = open(nil)
	if view then
		local ts = liveTabs()
		eq(#ts, 5, "부길드장에게도 초대 탭(+ 보스 / 스킬 / 직급)")
		ts[2].click()
		eq(GuildWindow.tab, "invite", "초대 탭으로")
		local sc = liveScroll()
		expect(sc ~= nil and sc.Name == "Who" and sc.contentH == 8 * GuildWindow.ROW and sc.contentH > sc.h, "여덟 사람 — 목록이 스크롤된다")
		local n = 0
		for i = 1, 8 do
			n += if button("Invite" .. i) then 1 else 0
		end
		eq(n, 8, "여덟 모두에 「초대」")
		expect(hasText("Lv.38 곁사람8"), "여덟째 사람의 이름")
		local b = button("Invite5")
		if b then
			expect(b.h <= GuildWindow.ROW, "단추가 줄 높이 안")
			b.click()
			expect(last()[1] == "invite" and last()[2] == 205, "다섯째를 초대한다")
			view.refresh()
			b = button("Invite5")
			expect(b.text == WORDS.sent and b.enabled == false, "누른 줄이 「보냄」 · 꺼진다")
			expect(button("Invite4").text == WORDS.invite and button("Invite4").enabled == true, "다른 줄은 그대로")
		end
		-- 부길드장: 길드원은 내보낼 수 있고 직위 · 넘기기는 없다
		liveTabs()[1].click()
		rowHit(3).fn()
		expect(button("Kick") ~= nil and button("Role") == nil and button("Give") == nil, "부길드장은 길드원을 내보내기만")
		rowHit(3).fn()
		rowHit(1).fn()
		expect(button("Kick") == nil, "부길드장은 길드장을 내보낼 수 없다")
		got.who = {}
		liveTabs()[2].click()
		expect(hasText(WORDS.inviteHead), "초대할 사람이 없으면 글")
		view.destroy()
	end
end

-- ---- ④ 길드원 ----
do
	-- 탭이 「초대」에 남아 있어도 길드원에게는 길드원 목록
	GuildWindow.tab = "invite"
	got = { guild = guildView("member", true), who = {} }
	got.guild.me = "k_mem"
	local view = open(nil)
	if view then
		eq(#liveTabs(), 4, "길드원에게는 초대 탭이 없다(길드원 + 보스 / 스킬 / 직급)")
		eq(GuildWindow.tab, "members", "남아 있던 초대 탭이 풀린다")
		local sc = liveScroll()
		expect(sc ~= nil and sc.Name == "Members", "길드원 목록이 보인다")
		expect(button("Edit") == nil, "길드원에게는 「고치기」가 없다")
		expect(hasText(WORDS.noticeEmpty), "공지가 없으면 「공지가 없다」")
		rowHit(2).fn()
		expect(button("Kick") == nil and button("Role") == nil and button("Give") == nil, "길드원은 남에게 할 일이 없다")
		local leave = button("Leave")
		expect(leave ~= nil, "「길드 나가기」")
		if leave then
			local n = #sent
			leave.click()
			eq(#sent, n, "한 번 누르면 아직 안 나간다")
			eq(button("Leave").text, WORDS.sure, "글이 바뀐다")
			button("Leave").click()
			expect(#sent == n + 1 and last()[1] == "leave", "다시 누르면 leave")
			eq(button("Leave").text, WORDS.leave, "글이 돌아온다")
		end
		view.destroy()
	end
end

-- ---- ⑥ 다솜 앞 + 길드 ----
do
	GuildWindow.tab = "members"
	got = { guild = guildView("master", false), who = {} }
	got.guild.me = "k_boss"
	local view = open("clerk")
	if view then
		local buy = button("HouseBuy")
		expect(buy ~= nil and button("HouseGo") == nil, "길드장 · 집이 없으면 「길드 하우스 열기」")
		if buy then
			expect(string.find(buy.text, "2,000,000", 1, true) ~= nil, "값 2,000,000이 단추에 적힌다 — " .. buy.text)
			local n = #sent
			buy.click()
			eq(#sent, n, "한 번 누르면 아직 안 산다")
			eq(button("HouseBuy").text, WORDS.sure, "글이 바뀐다")
			button("HouseBuy").click()
			expect(#sent == n + 1 and last()[1] == "house", "다시 누르면 house")
		end
		got.guild.house = true
		view.refresh()
		local go = button("HouseGo")
		expect(go ~= nil and button("HouseBuy") == nil, "집이 있으면 「길드 하우스로」")
		if go then
			go.click()
			eq(last()[1], "enter", "누르면 enter")
		end
		expect(fields[#fields - 1].Parent.Visible == false, "길드가 있으면 이름 칸이 숨는다")
		view.destroy()
	end
	got = { guild = guildView("member", false), who = {} }
	got.guild.me = "k_mem"
	view = open("clerk")
	if view then
		expect(button("HouseBuy") == nil and button("HouseGo") == nil and hasText(WORDS.houseNo), "길드원 · 집이 없으면 글만")
		view.destroy()
	end
end

-- ---- invite sentence (2026-11-24): the template follows the player's language, the names stay as typed ----
do
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	local ko = GuildWindow.askText("Moon", "Halo")
	expect(string.find(ko, "Moon", 1, true) ~= nil and string.find(ko, "Halo", 1, true) ~= nil and not string.find(ko, "{", 1, true), "ask text (ko): both names filled, no slot left - " .. ko)
	Lang.set("en")
	local party = UI.chatUi.party.tag -- a Korean word that IS in the dictionary: as a name it must stay Korean
	local en = GuildWindow.askText(party, party)
	local shownTag = Lang.t(party)
	Lang.set("ko")
	expect(shownTag ~= party, "the dictionary does translate that word on its own")
	expect(not string.find(en, "{", 1, true), "ask text (en): no slot left - " .. en)
	local plain = 0
	local from = 1
	while true do
		local a, b = string.find(en, party, from, true)
		if not a then
			break
		end
		plain += 1
		from = b + 1
	end
	eq(plain, 2, "ask text (en): both names stay as typed - " .. en)
	expect(string.find(en, "invites", 1, true) ~= nil, "ask text (en): the sentence itself is English - " .. en)
	expect(WORDS.yes ~= WORDS.no and WORDS.yes ~= "" and WORDS.here ~= "", "words for accept / decline / online exist")
end

-- ---- invite popup (client/lune/guildAsk.luau — 2026-11-24: the first build read the box layout from a table that does not exist and broke the moment an invite arrived) ----
do
	local placed = {}
	MOCK("Client/lune/stage", {
		place = function(parent, name, at, x, y, w, h)
			local f = frame(name, nil)
			f.at, f.x, f.y, f.w, f.h = at, x, y, w, h
			table.insert(placed, f)
			return f
		end,
	})
	UiMock.panel = function(parent, x, y, w, h)
		local f = frame("Panel", parent)
		f.w, f.h = w, h
		return f
	end
	local PARTY = Layout.PARTY.ask
	local GuildAsk = req("Client/lune/guildAsk")
	local answers = {}
	local ok, err = pcall(GuildAsk.show, frame("Root"), { name = "길드장님", guild = "달빛단" }, function(a) table.insert(answers, a) end)
	expect(ok, "the invite popup builds - " .. tostring(err))
	if ok then
		local box = placed[#placed]
		expect(box ~= nil and box.at == PARTY.at and box.x == PARTY.x and box.w == PARTY.w, "popup: same column as the party invite box")
		expect(box ~= nil and box.y >= PARTY.y + PARTY.h, ("popup: below the party invite box (party %d..%d, guild from %d)"):format(PARTY.y, PARTY.y + PARTY.h, box and box.y or -1))
		local acc, dec, text = nil, nil, nil
		for _, b in buttons do
			if live(b.frame) and b.frame.Name == "Accept" then acc = b end
			if live(b.frame) and b.frame.Name == "Decline" then dec = b end
		end
		for _, t in texts do
			if live(t.label.Frame) and string.find(t.text, "길드장님", 1, true) and string.find(t.text, "달빛단", 1, true) then text = t end
		end
		expect(acc ~= nil and dec ~= nil and text ~= nil, "popup: sentence with both names + two buttons")
		if acc and dec and text then
			expect(text.y + 2 * 13 <= acc.y and acc.y + acc.h <= PARTY.h, ("popup: two text lines (%d) above the buttons (%d), buttons inside the box (%d)"):format(text.y, acc.y, PARTY.h))
			expect(acc.x + acc.w <= dec.x and dec.x + dec.w <= PARTY.w, "popup: buttons side by side inside the box")
			acc.click()
			eq(answers[#answers], "accept", "popup: accept answers accept")
			expect(GuildAsk.prompt == nil and box.dead, "popup: closes after the answer")
		end
		-- a new invite replaces the old box · declining answers decline · it goes away by itself after askLife
		GuildAsk.show(frame("Root"), { name = "길드장님", guild = "달빛단" }, function(a) table.insert(answers, a) end)
		local first = placed[#placed]
		GuildAsk.show(frame("Root"), { name = "부길드", guild = "달빛단" }, function(a) table.insert(answers, a) end)
		expect(first.dead and placed[#placed] ~= first and not placed[#placed].dead, "popup: a new invite replaces the old box")
		advance(RULE.askLife + 1)
		expect(placed[#placed].dead and GuildAsk.prompt == nil, "popup: goes away after askLife seconds")
		GuildAsk.show(frame("Root"), { name = false }, function() end)
		expect(GuildAsk.prompt == nil, "popup: name = false clears it")
	end
end

-- ---- 2026-11-24 사용자: "마을이라면 어디서든길드 탭을 통해서 길드하우스에 들어갈수 있어야해" ----
--  ⑧ 하우스가 있으면 어디서 열었든 「길드 하우스로」: 마을이면 눌린다 · 마을이 아니면 꺼지고 글이 까닭을 말한다 · 하우스 안에서는 꺼져 있다
--  ⑨ 가구를 사는 탭 · 단추는 없다(같은 날 사용자: "가구 구매 이런거 없애고 , 허수아비 인형도 있으면 안되는거야")
--  ⑩ 하우스 안: 깃발 사이 벽에 길드 이름(client/lune/guildHouse.luau)
do
	local town, inside = true, false
	ctx.inTown = function() return town end
	ctx.inGuildHouse = function() return inside end
	GuildWindow.tab = "members"
	got = { guild = guildView("member", true), who = {} }
	got.guild.me = "k_mem"
	local view = open(nil)
	if view then
		local go = button("HouseGo")
		expect(go ~= nil and go.enabled and go.text == WORDS.clerkGo, "마을에서: 다솜 앞이 아니어도 「길드 하우스로」가 눌린다")
		if go then
			local n = #sent
			go.click()
			expect(#sent == n + 1 and last()[1] == "enter", "누르면 enter")
		end
		town = false
		view.refresh()
		go = button("HouseGo")
		expect(go ~= nil and not go.enabled and go.text == WORDS.houseTown, "마을이 아니면 꺼지고 「마을에서 들어갈 수 있다」")
		town, inside = true, true
		view.refresh()
		-- 하우스 안(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야"): 그 자리에 「하우스 꾸미기」 하나 → 꾸미기 창을 연다
		--  (전 S831: 「내 의자 놓기」 · 「내 의자 치우기」 — 먼저 의자에 앉아야 했다)
		expect(button("HouseGo") == nil, "하우스 안에서는 「길드 하우스로」가 없다")
		expect(button("ChairPut") == nil and button("ChairOff") == nil and WORDS.chairPut == nil and WORDS.chairOff == nil and UI.guild.why.chairSit == nil, "전의 「내 의자 놓기」 · 「내 의자 치우기」 · 「먼저 내 의자에 앉는다」는 없다")
		local deco = button("Decor")
		expect(deco ~= nil and deco.enabled and deco.text == WORDS.decor and deco.w == GuildWindow.size(), "하우스 안: 「하우스 꾸미기」(창의 폭)")
		if deco then
			local opened, n = 0, #sent
			ctx.openDecor = function()
				opened += 1
			end
			deco.click()
			expect(opened == 1 and #sent == n, "누르면 꾸미기 창을 연다(서버에 보내는 것은 없다)")
			ctx.openDecor = nil
		end
		inside = false
		view.destroy()
	end
	-- 가구 사기는 없다: 탭 · 글 · 치수
	got = { guild = guildView("master", true), who = {} }
	got.guild.me = "k_boss"
	view = open(nil)
	if view then
		eq(#liveTabs(), 5, "길드장: 탭 다섯(길드원 / 초대 / 보스 / 스킬 / 직급) — 「하우스」 탭은 없다")
		for _, b in buttons do
			expect(not (live(b.frame) and string.sub(b.frame.Name, 1, 5) == "Deco_"), "가구를 사는 단추가 없다")
		end
		view.destroy()
	end
	expect(WORDS.tabHouse == nil and WORDS.decoBuy == nil and UI.guild.deco == nil and GuildWindow.DECO_BTN_W == nil, "가구 사기의 글 · 설계 · 치수가 없다")
	GuildWindow.tab = "members"
	ctx.inTown, ctx.inGuildHouse = nil, nil
end

do
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	local scene = SCENES.scenes.ct_guild
	local HALL = UI.guild.hall
	local groups = {}
	MOCK("Client/lune/stage", {
		group = function(parent, name, z)
			local f = frame(name, parent)
			f.z, f.kids = z, {}
			function f:GetChildren() return f.kids end
			table.insert(groups, f)
			return f
		end,
	})
	local plainText = UiMock.text
	UiMock.text = function(parent, ...)
		local it = plainText(parent, ...)
		if rawget(parent, "kids") then
			table.insert(parent.kids, it.label.Frame)
		end
		return it
	end
	local House = req("Client/lune/guildHouse")
	eq(House.nameOf({ guild = { name = "달빛단" } }), "달빛단", "길드 이름")
	eq(House.nameOf({ guild = false }), "", "길드 화면이 없으면 빈 글")
	eq(House.nameOf(nil), "", "아직 못 받았으면 빈 글")
	local world = frame("World")
	local function names()
		local layer = groups[#groups]
		local out = {}
		for _, t in texts do
			if t.parent == layer and not t.label.Frame.dead then
				table.insert(out, t)
			end
		end
		return layer, out
	end
	local ok, err = pcall(House.enter, { world = world }, scene, { guild = { name = "달빛단" } })
	expect(ok, "하우스 안의 길드 이름을 끝까지 그린다 — " .. tostring(err))
	if ok then
		local layer, list = names()
		expect(layer.parent == world and layer.z == House.Z and layer.z > 10 and layer.z < 20, "층 = 놓인 것 위 · 땅과 캐릭터 뒤")
		expect(#list == 1 and list[1].text == "달빛단" and list[1].y == HALL.name.y and list[1].x + list[1].w / 2 == HALL.name.x, "깃발 사이에 길드 이름")
		expect(HALL.name.y >= HALL.bannerY and HALL.name.y + 9 <= scene.spawn.y - 24, "이름은 깃발 아래 · 서 있는 캐릭터의 머리 위")
		House.set({ guild = { name = "달빛단" } })
		local _, same = names()
		expect(#same == 1 and same[1] == list[1], "같은 이름이 오면 그대로 둔다")
		House.set({ guild = { name = "새이름" } })
		local _, changed = names()
		expect(#changed == 1 and changed[1].text == "새이름" and list[1].label.Frame.dead, "이름이 바뀌면 다시 그린다(겹쳐 그리지 않는다)")
		-- 늦게 받는 경우: 처음에는 모르고 들어왔다가 서버의 대답이 온다
		House.enter({ world = world }, scene, nil)
		local _, none = names()
		eq(#none, 0, "아직 못 받았으면 이름이 없다")
		House.set({ guild = { name = "달빛단" } })
		local layer2, late = names()
		expect(#late == 1 and late[1].text == "달빛단", "대답이 오면 이름이 적힌다")
		House.leave()
		expect(layer2.dead, "떠나면 지운다")
		local n = #groups
		House.set({ guild = { name = "달빛단" } })
		House.enter({ world = world }, SCENES.scenes.ct, { guild = { name = "달빛단" } })
		eq(#groups, n, "떠난 뒤 · 다른 장면에서는 그리지 않는다")
	end
	UiMock.text = plainText
end

-- ---- ⑧ 탭 「보스」 「스킬」 「직급」(2026-11-24 저녁 — ui/guildWarTabs.luau · 탭마다의 자세한 것은 시험 205) ----
--  창을 열면 그 판도 묻는다 · 그 탭들에서는 「길드 나가기」 · 「길드 하우스로」가 없다 · 직급 이름 칸은 「직급」 탭의 길드장에게만 보인다 · 앞의 탭으로 돌아오면 전과 같다
do
	rawset(UiMock, "pic", function(parent) return frame("Pic", parent) end)
	local WAR = req("ReplicatedStorage/shared/lune/data/guildwar.generated")
	local grades = {}
	for _, g in WAR.grades.start do
		table.insert(grades, { id = g.id, name = g.name, base = g.base, skill = g.skill, manage = g.manage })
	end
	local function warView(master)
		return { week = 1, next = 0, total = 0, joined = 0, count = 2, entered = false, mine = 0, pts = 4, rank = 19, used = 1, sk = { dmg = 1, crit = 0 },
			power = { dmg = { lv = 1, p = 0.75 }, crit = { lv = 0, p = 0 } }, grades = grades, role = if master then "master" else "member", canSkill = true, canManage = master, isMaster = master,
			rows = { { key = "k_boss", name = "길드장님", role = "master", grade = 0, gname = WAR.grades.master, done = false, d = 0 }, { key = "k_mem", name = "새내기", role = "member", grade = 2, gname = "길드원", done = false, d = 0 } } }
	end
	local warNow, warFetched, warSent, warWhy = nil, 0, {}, nil
	ctx.war = function() return warNow end
	ctx.warBoard = function() return nil end
	ctx.warWhy = function() return warWhy end
	ctx.warFetch = function() warFetched += 1 end
	ctx.warDo = function(...) table.insert(warSent, { ... }) end
	GuildWindow.tab = "members"
	got = { guild = guildView("master", true), who = {} }
	got.guild.me = "k_boss"
	local view = open(nil)
	if view then
		local gradeField = fields[#fields - 2]
		eq(gradeField.placeholder, WAR.words.gradeField, "직급 이름 칸")
		eq(warFetched, 1, "창을 열면 보스 · 스킬 · 직급의 판도 묻는다")
		expect(button("Leave") ~= nil and button("HouseGo") ~= nil and gradeField.Parent.Visible == false, "「길드원」 탭: 나가기 · 하우스 단추가 있고 직급 이름 칸은 숨어 있다")
		local ts = liveTabs()
		expect(ts[3].text == WAR.words.tabs.boss and ts[4].text == WAR.words.tabs.skill and ts[5].text == WAR.words.tabs.grade, "탭의 차례: 길드원 · 초대 · 보스 · 스킬 · 직급")
		ts[3].click()
		eq(GuildWindow.tab, "boss", "「보스」 탭")
		eq(warFetched, 2, "탭을 누르면 판을 다시 묻는다")
		expect(hasText("…") and button("Leave") == nil and button("HouseGo") == nil, "판을 받기 전에는 「…」 · 이 탭에는 나가기 · 하우스 단추가 없다")
		warNow = warView(true)
		view.refresh()
		expect(button("BossEnter") ~= nil and button("RankOpen") ~= nil and button("Leave") == nil, "판이 오면 「입장」 · 「길드 랭킹」")
		expect(liveTabs()[3].on and not liveTabs()[1].on, "「보스」 탭에 밑줄")
		button("BossEnter").click()
		eq(#warSent, 0, "「입장」은 한 번 눌러서는 보내지 않는다")
		eq(button("BossEnter").text, WORDS.sure, "글이 「한 번 더」로 바뀐다")
		button("BossEnter").click()
		eq(warSent[#warSent][1], "enter", "한 번 더 누르면 enter")
		warWhy = "마을에서 들어간다"
		view.refresh()
		expect(hasText("마을에서 들어간다"), "안 된 까닭이 까닭 줄에")
		warWhy = nil
		liveTabs()[4].click()
		eq(GuildWindow.tab, "skill", "「스킬」 탭")
		expect(button("SkillUse") ~= nil and button("Up_dmg") ~= nil and gradeField.Parent.Visible == false, "스킬 탭: 「길드 스킬 쓰기」 · + 단추 · 직급 이름 칸은 숨는다")
		button("Up_dmg").click()
		expect(warSent[#warSent][1] == "skill" and warSent[#warSent][2] == "dmg" and warSent[#warSent][3] == 1, "+를 누르면 skill dmg 1")
		liveTabs()[5].click()
		eq(GuildWindow.tab, "grade", "「직급」 탭")
		expect(gradeField.Parent.Visible == true and button("GradeAdd") ~= nil, "길드장: 직급 이름 칸 · 「직급 추가」가 보인다")
		local add = button("GradeAdd")
		expect(gradeField.y + gradeField.h <= add.y + add.h and gradeField.y == add.y and gradeField.w <= add.x, "이름 칸은 「직급 추가」의 왼쪽 같은 줄")
		gradeField.Text = "선봉"
		add.click()
		expect(warSent[#warSent][1] == "gradeAdd" and warSent[#warSent][2] == "선봉", "이름을 적고 누르면 gradeAdd")
		warNow = warView(false)
		view.refresh()
		expect(gradeField.Parent.Visible == false and button("GradeAdd") == nil, "길드장이 아니면 이름 칸 · 「직급 추가」가 없다")
		liveTabs()[1].click()
		eq(GuildWindow.tab, "members", "「길드원」 탭으로")
		expect(button("Leave") ~= nil and button("HouseGo") ~= nil and gradeField.Parent.Visible == false and liveScroll() ~= nil and liveScroll().Name == "Members", "돌아오면 전과 같다")
		-- 열려 있는 동안: 앞의 탭에서는 판을 다시 묻지 않고, 그 탭들에서는 20초마다 같이 묻는다
		local n = warFetched
		advance(20.5)
		eq(warFetched, n, "「길드원」 탭에서는 보스의 판을 다시 묻지 않는다")
		liveTabs()[3].click()
		n = warFetched
		advance(20.5)
		eq(warFetched, n + 1, "「보스」 탭이 열려 있으면 20초마다 다시 묻는다")
		view.destroy()
	end
	GuildWindow.tab = "members"
	ctx.war, ctx.warBoard, ctx.warWhy, ctx.warFetch, ctx.warDo = nil, nil, nil, nil, nil
end

-- ---- ⑨ 누르는 도중에 단추가 사라지지 않는다(2026-11-24 밤 — 사용자: "길드하우스 만드는것도 한번더 뜨면서 안되고, 숲의수호목입장도 한번더 뜨면서 안되고") ----
--  창 틀은 서버가 내 상태를 보낼 때마다 view.refresh(me)를 부른다(1초에 스무 번까지). 전에는 그때마다 속을 다시 지어, 누르고 떼는 사이에 단추가 사라졌다.
--  이제 보여 주는 것(서버의 대답 · 마을인가 · 하우스 안인가)이 그대로면 다시 짓지 않는다 — 「한 번 더」가 뜬 단추도 그대로 있고, 6초 안에 다시 누르면 된다
do
	local WAR = req("ReplicatedStorage/shared/lune/data/guildwar.generated")
	local grades = {}
	for _, g in WAR.grades.start do
		table.insert(grades, { id = g.id, name = g.name, base = g.base, skill = g.skill, manage = g.manage })
	end
	local warNow = { week = 1, next = 0, total = 0, joined = 0, count = 1, entered = false, mine = 0, pts = 0, rank = 0, used = 0, sk = { dmg = 0, crit = 0 },
		power = { dmg = { lv = 0, p = 0 }, crit = { lv = 0, p = 0 } }, grades = grades, role = "master", canSkill = true, canManage = true, isMaster = true,
		rows = { { key = "k_boss", name = "길드장님", role = "master", grade = 0, gname = WAR.grades.master, done = false, d = 0 } } }
	local warSent, town = {}, true
	ctx.war = function() return warNow end
	ctx.warBoard = function() return nil end
	ctx.warWhy = function() return nil end
	ctx.warFetch = function() end
	ctx.warDo = function(...) table.insert(warSent, { ... }) end
	ctx.inTown = function() return town end
	expect(GuildWindow.SURE >= 5, ("「한 번 더」는 %d초 동안 살아 있다(읽고 다시 누를 만큼)"):format(GuildWindow.SURE))
	-- 다솜 앞 · 길드장 · 하우스 없음
	GuildWindow.tab = "members"
	got = { guild = guildView("master", false), who = {} }
	got.guild.me = "k_boss"
	local view = open("clerk")
	if view then
		local me = { level = 150 }
		local buy = button("HouseBuy")
		expect(buy ~= nil, "「길드 하우스 열기」")
		for _ = 1, 40 do
			view.refresh(me) -- 서버가 내 상태를 보낸다(바뀐 것 없음)
		end
		expect(button("HouseBuy") == buy and live(buy.frame), "내 상태가 와도 단추는 그대로다(다시 짓지 않는다)")
		local n = #sent
		buy.click()
		eq(#sent, n, "한 번 눌러서는 보내지 않는다")
		local again = button("HouseBuy")
		eq(again.text, WORDS.sure, "「한 번 더」")
		for _ = 1, 40 do
			view.refresh(me)
		end
		expect(button("HouseBuy") == again and live(again.frame), "「한 번 더」가 뜬 단추도 내 상태가 오는 동안 그대로 있다")
		advance(4)
		expect(button("HouseBuy").text == WORDS.sure, "4초 뒤에도 「한 번 더」")
		button("HouseBuy").click()
		eq(last()[1], "house", "다시 누르면 house를 보낸다")
		-- 서버의 대답(새 화면)이 오면 다시 짓는다
		got = { guild = guildView("master", true), who = {} }
		got.guild.me = "k_boss"
		view.refresh(me)
		expect(button("HouseBuy") == nil and button("HouseGo") ~= nil, "대답이 오면 다시 그린다(「길드 하우스로」)")
		-- 마을을 벗어나면(같은 대답이어도) 다시 그린다
		local go = button("HouseGo")
		town = false
		view.refresh(me)
		expect(button("HouseGo") ~= go and button("HouseGo").enabled == false, "마을 밖이 되면 단추가 꺼진 것으로 다시 그려진다")
		town = true
		view.refresh(me)
		-- 보스 탭: 「입장」도 같다
		liveTabs()[3].click()
		local enter = button("BossEnter")
		expect(enter ~= nil, "「입장」")
		for _ = 1, 40 do
			view.refresh(me)
		end
		expect(button("BossEnter") == enter and live(enter.frame), "내 상태가 와도 「입장」은 그대로다")
		enter.click()
		local armedBtn = button("BossEnter")
		eq(armedBtn.text, WORDS.sure, "「한 번 더」")
		for _ = 1, 40 do
			view.refresh(me)
		end
		expect(button("BossEnter") == armedBtn, "「한 번 더」가 뜬 「입장」도 그대로다")
		advance(4)
		button("BossEnter").click()
		eq(warSent[#warSent] and warSent[#warSent][1], "enter", "다시 누르면 enter를 보낸다")
		-- 판이 바뀌면(서버의 새 대답) 다시 짓는다
		local was = button("BossEnter")
		warNow = table.clone(warNow)
		warNow.entered, warNow.mine = true, 1234
		view.refresh(me)
		-- (2026-12-04 S614 — 사용자 "길드 수호목 입장 계속 들어갈수있어야한다고 점수갱신하는거라고": 들어간 뒤에도 「입장」은 켜져 있다 · 이번 주에 다른 길드의 기록을 냈을 때만 꺼진다)
		expect(button("BossEnter") ~= was and button("BossEnter").enabled == true, "들어간 뒤의 판이 오면 다시 그려지고 「입장」은 켜진 채다(몇 번이든)")
		local was2 = button("BossEnter")
		warNow = table.clone(warNow)
		warNow.entered, warNow.blocked = false, true
		view.refresh(me)
		expect(button("BossEnter") ~= was2 and button("BossEnter").enabled == false, "이번 주에 다른 길드의 기록을 냈다는 판이 오면 「입장」이 꺼진다")
		-- 서버의 대답을 기다리는 동안(2026-11-24 밤 — 사용자: "누르고 한번더 뜨고 아무 피드백이 없으니까 한번더만 계속누르고 … 로딩창을 넣던가 해야될거아니야"):
		--  창의 속을 덮고 무슨 일을 하는 중인지 적는다 · 대답이 오면 걷는다
		do
			local busyText = nil
			ctx.guildBusy = function() return busyText end
			local function cover()
				local found = nil
				for _, h in hits do
					if h.parent.Name == "Busy" and live(h.parent) then
						found = h.parent
					end
				end
				return found
			end
			view.refresh(me)
			expect(cover() == nil, "기다리는 일이 없으면 덮개가 없다")
			busyText = WAR.words.busyEnter
			view.refresh(me) -- (boot가 일을 보낸 직후 부른다)
			local c = cover()
			expect(c ~= nil and c.ZIndex >= 50, "기다리는 동안 창의 속을 덮는다(단추들보다 위 — 누름을 덮개가 받는다)")
			expect(c ~= nil and c.w == GuildWindow.W and c.h == GuildWindow.Y.why, "덮개는 창의 속 전체")
			expect(hasText(WAR.words.busyEnter), "무슨 일을 하는 중인지 적는다(「수호목의 빈터로 들어가는 중…」)")
			for _ = 1, 20 do
				view.refresh(me)
			end
			expect(cover() == c, "기다리는 동안 내 상태가 와도 덮개는 그대로다")
			busyText = nil
			view.refresh(me)
			expect(cover() == nil and not hasText(WAR.words.busyEnter), "대답이 오면 덮개를 걷는다")
			for _, k in { "busyHouse", "busyGoHouse", "busyCreate", "busyEnter", "busyOther", "slow" } do
				expect(typeof(WAR.words[k]) == "string" and WAR.words[k] ~= "", "기다리는 글 " .. k)
				seen(WAR.words[k])
			end
			ctx.guildBusy = nil
		end
		-- 「한 번 더」의 시간이 지나면 처음 글로 돌아온다
		warNow = table.clone(warNow)
		warNow.entered = false
		view.refresh(me)
		button("BossEnter").click()
		eq(button("BossEnter").text, WORDS.sure, "다시 「한 번 더」")
		advance(GuildWindow.SURE + 0.5)
		eq(button("BossEnter").text, WAR.words.enter, ("%d초가 지나면 「입장」으로 돌아온다"):format(GuildWindow.SURE))
		view.destroy()
	end
	GuildWindow.tab = "members"
	ctx.war, ctx.warBoard, ctx.warWhy, ctx.warFetch, ctx.warDo, ctx.inTown = nil, nil, nil, nil, nil, nil
end

-- ---- 하우스 꾸미기 창(2026-12-22 S842 — client/lune/ui/decorWindow.luau) ----
--  사용자 "의자배치도 똑바로 안되고 / 내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야"
do
	local Decor = req("Client/lune/ui/decorWindow")
	local CH = req("ReplicatedStorage/shared/lune/data/chair.generated")
	local ids = {}
	for _, q in CH.list do
		table.insert(ids, q.id)
	end
	local A1, A2, A3, A4 = ids[1], ids[2], ids[3], ids[4]
	local nameOf = {}
	for _, q in CH.list do
		nameOf[q.id] = q.name
	end
	local ME, MATE, OTHER = "c7_1", "c7_2", "c9_1" -- 나 · 내 계정의 다른 캐릭터 · 다른 사람
	expect(Decor.sameAccount(MATE, ME) and not Decor.sameAccount(OTHER, ME) and not Decor.sameAccount("c77_1", ME) and not Decor.sameAccount(nil, ME), "같은 계정의 캐릭터가 놓은 것인가(c7 ↔ c77은 아니다)")
	local function gv(chairs)
		return { me = ME, chairs = chairs, chairMax = RULE.chairMax, chairPer = RULE.chairPer }
	end
	-- 이름 칸의 폭(굴림 막대를 뺀 234에서 그림 24 + 틈 6 + 단추마다 54) · 줄의 높이 — 이 두 폭에 다섯 말의 의자 이름이 두 줄 안에 드는지는 시험 246이 진짜 글꼴로 잰다
	eq(Decor.nameW(234, 2), 96, "이름 칸: 단추 둘 곁 96")
	eq(Decor.nameW(234, 1), 150, "이름 칸: 단추 하나 곁 150")
	expect(Decor.rowH({ kind = "head" }) == 16 and Decor.rowH({ kind = "note" }) == 16 and Decor.rowH({ kind = "owned" }) == 30 and Decor.rowH({ kind = "placed", mine = true }) == 30 and Decor.rowH({ kind = "placed", mine = false }) == 42, "줄의 높이: 갈래 · 안내 16 · 의자 30 · 길드원의 의자 42(「누구의 것」 한 줄 더)")
	-- 목록의 줄
	local rows, total, mine = Decor.rows(gv({}), { chairs = {} })
	expect(#rows == 4 and rows[1].kind == "head" and rows[1].text == WORDS.decorPlaced and rows[2].text == WORDS.decorNoPlaced and rows[3].text == WORDS.decorOwned and rows[4].text == WORDS.decorNone and total == 0 and mine == 0, "빈 하우스 · 가진 의자 없음: 갈래 둘과 안내 둘")
	local placed = {
		{ key = "g:x:" .. ME .. ":1", by = ME, n = 1, name = "나", id = A1, x = 100, y = 336, d = 1, off = true },
		{ key = "g:x:" .. OTHER .. ":2", by = OTHER, n = 2, name = "남", id = A2, x = 200, y = 336, d = 1, off = false },
		{ key = "g:x:" .. MATE .. ":3", by = MATE, n = 3, name = "부캐", id = A3, x = 300, y = 336, d = 1, off = false },
	}
	rows, total, mine = Decor.rows(gv(placed), { chairs = { A1, A2, A3, A4 }, extra = { [A3] = 1 } })
	local kinds = {}
	for _, r in rows do
		table.insert(kinds, if r.kind == "placed" then "p:" .. r.c.id .. (if r.mine then "*" else "") elseif r.kind == "owned" then "o:" .. r.id else r.kind)
	end
	eq(table.concat(kinds, " "), ("head p:%s* head o:%s o:%s o:%s"):format(A1, A2, A3, A4),
		"놓은 의자 = 내 것만(남의 것은 치울 수 없으면 안 보인다) · 가진 의자 = 아직 놓지 않은 것(내가 놓은 것 · 부캐가 놓은 하나뿐인 것은 빠진다 — 둘 가진 것은 남는다)")
	expect(total == 3 and mine == 1, "하우스의 수 3 · 내가 놓은 수 1")
	placed[2].off = true
	rows = Decor.rows(gv(placed), { chairs = { A1 } })
	expect(#rows == 5 and rows[2].kind == "placed" and rows[2].mine == true and rows[3].kind == "placed" and rows[3].mine == false and rows[5].kind == "note" and rows[5].text == WORDS.decorAll, "길드장: 치울 수 있는 남의 의자도 「놓은 의자」에 · 가진 것을 모두 놓았으면 「가진 의자를 모두 놓았다」")
	placed[2].off = false

	-- 창을 짓고 눌러 본다
	local hold, asked, inside, cash, fetchedCash = nil, {}, true, { chairs = { A1, A2, A3, A4 }, extra = {} }, 0
	got = { guild = gv({}) }
	local dctx = {
		guild = function() return got end,
		guildFetch = function() end,
		cash = function() return cash end,
		cashFetch = function() fetchedCash += 1 end,
		inGuildHouse = function() return inside end,
		decorHold = function() return hold end,
		decorSet = function(h) hold = h end,
		decorDo = function(action, a, done) table.insert(asked, { action = action, a = a, done = done }) end,
	}
	local w, h = Decor.size()
	expect(h <= 318 and w <= Layout.WIN.bodyW + 80, ("꾸미기 창의 속 %dx%d가 스마트폰의 창 높이 318 안"):format(w, h))
	if body then
		body:Destroy()
	end
	body = frame("Body")
	local ok, view = pcall(Decor.build, body, dctx, w, h)
	expect(ok, "꾸미기 창을 끝까지 짓는다 — " .. tostring(view))
	if ok then
		eq(fetchedCash, 0, "가진 것을 이미 받았으면 다시 묻지 않는다")
		expect(hasText(WORDS.decorHint) and hasText(WORDS.decorNoPlaced) and hasText(nameOf[A1]) and hasText(nameOf[A4]), "안내 · 「아직 놓은 의자가 없다」 · 가진 의자의 이름들")
		expect(hasText((string.gsub(string.gsub(string.gsub(string.gsub(WORDS.decorCount, "{n}", "0"), "{max}", tostring(RULE.chairMax)), "{m}", "0"), "{per}", tostring(RULE.chairPer)))), "「하우스 0/30 · 내가 놓은 것 0/3」")
		local here, cancel = button("DecorHere"), button("DecorCancel")
		expect(here ~= nil and cancel ~= nil and not here.enabled and not cancel.enabled and here.text == WORDS.decorHere and cancel.text == WORDS.decorCancel and here.x + here.w <= cancel.x, "든 것이 없으면 「여기에 놓기」 · 「취소」는 눌리지 않는다")
		local put1, put4 = button("DecorPut1"), button("DecorPut4")
		expect(put1 ~= nil and put4 ~= nil and put1.enabled and put1.text == WORDS.decorPut and button("DecorPut5") == nil, "가진 의자 넷마다 「놓기」")
		local sc0 = liveScroll()
		expect(sc0 ~= nil and sc0.h == 176 and sc0.contentH == 16 * 3 + 30 * 4, ("목록: 갈래 · 안내 16점 셋 + 의자 30점 넷(%s)"):format(tostring(sc0 and sc0.contentH)))
		-- 「놓기」 = 그 의자를 든다(서버에 보내지 않는다 — 발밑에 비쳐 보이는 것은 boot가 한다)
		put1.click()
		expect(hold ~= nil and hold.id == A1 and hold.n == nil and #asked == 0, "「놓기」를 누르면 그 의자를 든다(아직 서버에 보내지 않는다)")
		here, cancel = button("DecorHere"), button("DecorCancel")
		expect(here.enabled and cancel.enabled and hasText((string.gsub(WORDS.decorHold, "{name}", nameOf[A1]))) and button("DecorPut1").main == true and button("DecorPut2").main == false, "든 뒤: 「여기에 놓기」 · 「취소」가 눌리고 「「이름」 — 놓을 자리로 걸어간다」 · 그 줄의 단추가 켜진다")
		cancel.click()
		expect(hold == nil and not button("DecorHere").enabled and #asked == 0, "「취소」 = 내려놓는다")
		button("DecorPut2").click()
		button("DecorHere").click()
		expect(#asked == 1 and asked[1].action == "chair" and asked[1].a.id == A2 and asked[1].a.n == nil, "「여기에 놓기」 → chair { id }")
		expect(not button("DecorHere").enabled and not button("DecorPut1").enabled, "대답을 기다리는 동안은 단추를 받지 않는다")
		button("DecorHere").click()
		eq(#asked, 1, "기다리는 동안 다시 눌러도 한 번만 보낸다")
		-- 서버가 받았다: 길드 화면에 놓인 의자가 생기고 든 것을 내려놓는다
		got = { guild = gv({ { key = "g:x:" .. ME .. ":1", by = ME, n = 1, name = "나", id = A2, x = 100, y = 336, d = 1, off = true } }) }
		asked[1].done(true, WORDS.chairPutNote)
		expect(hold == nil and hasText(WORDS.chairPutNote) and button("DecorMove1") ~= nil and button("DecorOff1") ~= nil and button("DecorPut4") == nil and button("DecorPut3") ~= nil, "놓은 뒤: 「놓은 의자」에 그 의자(「옮기기」 · 「치우기」) · 「가진 의자」에서는 빠진다")
		expect(button("DecorMove1").x + button("DecorMove1").w <= button("DecorOff1").x and button("DecorMove1").text == WORDS.decorMove and button("DecorOff1").text == WORDS.decorOff, "두 단추가 겹치지 않는다")
		-- 「옮기기」 = 그 의자를 든다(번호) → 「여기에 놓기」 → chair { n }
		button("DecorMove1").click()
		expect(hold ~= nil and hold.id == A2 and hold.n == 1, "「옮기기」를 누르면 놓아 둔 그 의자를 든다")
		button("DecorHere").click()
		expect(#asked == 2 and asked[2].action == "chair" and asked[2].a.n == 1 and asked[2].a.id == nil, "「여기에 놓기」 → chair { n }")
		asked[2].done(false, UI.guild.why.chairDoor)
		expect(hold ~= nil and hasText(UI.guild.why.chairDoor) and button("DecorHere").enabled, "안 됐으면 까닭을 적고 든 채로 둔다(다른 자리에서 다시 누른다)")
		button("DecorCancel").click()
		-- 「치우기」 → chairOff { n }
		button("DecorOff1").click()
		expect(#asked == 3 and asked[3].action == "chairOff" and asked[3].a.n == 1 and asked[3].a.who == nil, "「치우기」 → chairOff { n }")
		got = { guild = gv({}) }
		asked[3].done(true, WORDS.chairOffNote)
		expect(button("DecorOff1") == nil and button("DecorPut4") ~= nil and hasText(WORDS.chairOffNote), "치운 뒤: 다시 「가진 의자」로")
		-- 길드장: 남의 의자의 「치우기」 → chairOff { n, who } · 그 줄에 「이름의 것」(이름은 raw)
		got = { guild = gv({ { key = "g:x:" .. OTHER .. ":5", by = OTHER, n = 5, name = "남의이름", id = A3, x = 1, y = 336, d = 1, off = true } }) }
		view.refresh()
		expect(button("DecorOff1") ~= nil and button("DecorMove1") == nil and hasText((string.gsub(WORDS.decorBy, "{name}", "남의이름"))), "남의 의자: 「치우기」만 · 「이름의 것」")
		button("DecorOff1").click()
		expect(#asked == 4 and asked[4].a.n == 5 and asked[4].a.who == OTHER, "남의 의자 → chairOff { n, who }")
		asked[4].done(true, WORDS.chairOffNote)
		-- 같은 바탕이면 목록을 다시 짓지 않는다(굴린 자리가 남는다) · 바뀌면 다시 짓는다
		got = { guild = gv({}) }
		view.refresh()
		local keep = liveScroll()
		view.refresh()
		expect(liveScroll() == keep, "바뀐 것이 없으면 목록을 다시 짓지 않는다")
		cash = { chairs = { A1 }, extra = {} }
		view.refresh()
		expect(liveScroll() ~= keep and button("DecorPut1") ~= nil and button("DecorPut2") == nil, "가진 의자가 바뀌면 다시 짓는다")
		-- 하우스 밖: 든 것을 내려놓고 「길드 하우스 안에서만 꾸밀 수 있다」 · 「놓기」가 꺼진다
		button("DecorPut1").click()
		inside = false
		view.refresh()
		expect(hold == nil and hasText(WORDS.decorOut) and not button("DecorPut1").enabled and not button("DecorHere").enabled, "하우스 밖에서는 꾸미지 못한다")
		inside = true
		view.refresh()
		button("DecorPut1").click()
		expect(hold ~= nil, "(준비) 다시 든다")
		view.destroy()
		expect(hold == nil, "창을 닫으면 든 것을 내려놓는다")
		-- 가진 것을 아직 받지 않았으면 묻는다
		cash = nil
		body:Destroy()
		body = frame("Body")
		local ok2, view2 = pcall(Decor.build, body, dctx, w, h)
		expect(ok2 and fetchedCash == 1 and hasText(WORDS.decorNone), "가진 것을 받기 전: 서버에 묻고 「가진 의자가 없다」")
		if ok2 then
			view2.destroy()
		end
	end
	got = nil
end

-- ---- English (2026-11-24 user: check that everything updated is translated) ----
--  every game text this file put on screen (guild window in all its states, invite popup) must come out of the translator without Hangul.
--  names and notices typed by players are drawn raw and are not in this list.
do
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	Lang.set("en")
	local bad, n = {}, 0
	for t in shownText do
		n += 1
		local out = Lang.t(t)
		if Lang.hasHangul(out) then
			table.insert(bad, t .. "  =>  " .. out)
		end
	end
	-- the composed lines the window builds itself, with real values
	local W2, R2 = UI.guild.words, UI.guild.rule
	for _, t in {
		(string.gsub(string.gsub(W2.members, "{n}", "30"), "{max}", "30")),
		W2.house .. " — " .. W2.houseNo,
		W2.house .. " — " .. W2.houseOpenAt,
		W2.clerkBuy .. " — 2,000,000",
		(string.gsub(string.gsub(W2.clerkMakeCost, "{n}", "30,000"), "{lv}", tostring(R2.from))),
	} do
		n += 1
		local out = Lang.t(t)
		if Lang.hasHangul(out) then
			table.insert(bad, t .. "  =>  " .. out)
		end
	end
	-- every reason / notice the server can send, filled the way the server fills it
	for k, t in UI.guild.why do
		n += 1
		local filled = (string.gsub(t, "{n}", tostring(R2.from)))
		if Lang.hasHangul(Lang.t(filled)) then
			table.insert(bad, "why." .. k .. ": " .. filled .. "  =>  " .. Lang.t(filled))
		end
	end
	for _, k in { "made", "joined", "left", "kicked", "disbanded", "houseGot", "invited", "declined" } do
		n += 1
		local filled = (string.gsub(W2[k], "{name}", "Halo"))
		if Lang.hasHangul(Lang.t(filled)) then
			table.insert(bad, "words." .. k .. ": " .. filled .. "  =>  " .. Lang.t(filled))
		end
	end
	Lang.set("ko")
	table.sort(bad)
	expect(n >= 60, "English: texts gathered - " .. n)
	eq(#bad, 0, "English: every guild text translates - " .. table.concat(bad, " | "))
end

-- 길드 찾기 · 가입 신청 · 받은 신청(2026-11-25 — 메이플식)
do
	got = { guild = false, ask = false, who = {}, apply = false, found = false }
	local view = open(nil)
	if view then
		local findBox = fields[#fields - 3]
		expect(findBox.Parent.Visible == true, "apply: the find field shows without a guild")
		local find = button("Find")
		expect(find ~= nil, "apply: 「찾기」")
		if find then
			findBox.Text = "달빛단"
			local n = #sent
			find.click()
			expect(#sent == n + 1 and last()[1] == "find" and last()[2] == "달빛단", "apply: find sends the name")
		end
		got = { guild = false, ask = false, who = {}, apply = false, found = { gid = "1_2", name = "달빛단", master = "길드장님", n = 3, max = 30, notice = "" } }
		view.refresh()
		local ap = button("Apply")
		expect(ap ~= nil and hasText("길드장님"), "apply: the found guild card")
		if ap then
			expect(ap.y + ap.h <= GuildWindow.Y.why, "apply: the button is above the reason line")
			ap.click()
			expect(last()[1] == "apply" and last()[2] == "1_2", "apply: sends the guild id")
		end
		got = { guild = false, ask = false, who = {}, apply = { gid = "1_2", name = "달빛단" }, found = false }
		view.refresh()
		local un = button("Unapply")
		expect(un ~= nil and findBox.Parent.Visible == false, "apply: while applying = withdraw button, no find field")
		if un then
			un.click()
			expect(last()[1] == "unapply", "apply: withdraw")
		end
		view.destroy()
	end
end

-- 추천 길드 · 찾은 길드의 목록 · 찾은 길드의 카드의 보스 순위 · 받은 신청의 둘째 줄(직업 · 전투력) — 2026-11-30(디스코드 「길드 추천」의 의견 → 사용자 "이 스크린샷 의견 반영해주고")
do
	local L, NONE, ROW = GuildWindow.LIST, GuildWindow.NONE, GuildWindow.ROW
	local W = GuildWindow.W
	-- 자리: 띠는 안내 아래에서 「길드 찾기」의 줄 위까지 · 다솜 앞이면 「길드 만들기」의 값 줄 위까지 · 받은 초대 · 남은 시간 아래
	local top, rows = GuildWindow.listBand(false, false, false)
	expect(top >= NONE.hint + 26 and rows >= 5 and top + L.head + rows * ROW <= NONE.find, ("list: plain view = %d rows above the find line"):format(rows))
	local top2, rows2 = GuildWindow.listBand(true, false, false)
	expect(rows2 >= 2 and top2 + L.head + rows2 * ROW <= NONE.cost, "list: at the clerk the list ends above the make row")
	local top3, rows3 = GuildWindow.listBand(false, true, false)
	expect(top3 >= NONE.askBtn + 26 and rows3 >= 2 and top3 + L.head + rows3 * ROW <= NONE.find, "list: with an invite the list starts under its buttons")
	local top4, rows4 = GuildWindow.listBand(false, false, true)
	expect(top4 >= NONE.ask + 26 and rows4 >= 3, "list: with the rejoin wait text the list starts under it")
	local _, rows5 = GuildWindow.listBand(true, true, false)
	eq(rows5, 0, "list: clerk + invite = no room, no list")
	-- 줄의 칸이 겹치지 않는다
	expect(L.name[1] + L.name[2] <= L.count[1] and L.count[1] + L.count[2] <= L.rank[1] and L.rank[1] + L.rank[2] <= W - 5 - L.btn, "list: name / members / rank / button do not overlap")
	local list = {}
	for i = 1, 7 do
		table.insert(list, { gid = "g_" .. i, name = "길드" .. i, n = if i == 3 then 30 else i, max = 30, rank = if i == 2 then 3 elseif i == 4 then 12 else false })
	end
	local function listScroll()
		local sc = nil
		for _, s in scrolls do
			if live(s) and s.Name == "GuildList" then
				sc = s
			end
		end
		return sc
	end
	got = { guild = false, ask = false, who = {}, apply = false, found = false, list = { found = false, rows = list } }
	local view = open(nil)
	if view then
		expect(hasText(WORDS.listHead), "list: the head")
		local sc = listScroll()
		expect(sc ~= nil and sc.h == rows * ROW and sc.contentH == 7 * ROW and sc.contentH > sc.h, "list: seven guilds scroll inside the band")
		expect(hasText("길드7") and hasText("7/30") and hasText("30/30"), "list: names and member counts")
		expect(hasText((string.gsub(WORDS.listRank, "{r}", "3"))) and hasText((string.gsub(WORDS.listRank, "{r}", "12"))), "list: guild boss ranks")
		local b1, b3 = button("ListApply1"), button("ListApply3")
		expect(b1 ~= nil and b1.text == WORDS.listApply and b1.enabled and b1.h <= ROW and b1.x + b1.w <= W - 5, "list: the apply button of a row")
		expect(b3 ~= nil and b3.text == WORDS.listFull and b3.enabled == false, "list: a full guild cannot be applied to")
		if b1 then
			b1.click()
			expect(last()[1] == "apply" and last()[2] == "g_1", "list: the row button sends that guild")
		end
		-- 신청한 길드의 줄은 「신청함」
		got = { guild = false, ask = false, who = {}, apply = { gid = "g_5", name = "길드5" }, found = false, list = { found = false, rows = list } }
		view.refresh()
		local b5 = button("ListApply5")
		expect(b5 ~= nil and b5.text == WORDS.listApplied and b5.enabled == false and button("ListApply1").enabled, "list: the row I applied to is marked, others stay open")
		-- 다시 가입까지 남은 시간이 있으면 신청하지 못한다
		got = { guild = false, ask = false, who = {}, apply = false, found = false, rejoin = 3600, list = { found = false, rows = list } }
		view.refresh()
		expect(button("ListApply1") ~= nil and button("ListApply1").enabled == false, "list: no applying during the rejoin wait")
		-- 찾는 중이면 제목이 바뀐다 · 줄이 없으면 글
		got = { guild = false, ask = false, who = {}, apply = false, found = false, list = { found = true, rows = { list[2] } } }
		view.refresh()
		expect(hasText(WORDS.listFound) and not hasText(WORDS.listHead), "list: the other head while searching")
		got = { guild = false, ask = false, who = {}, apply = false, found = false, list = { found = false, rows = {} } }
		view.refresh()
		expect(hasText(WORDS.listEmpty), "list: the empty text")
		-- 목록을 못 받았으면(false) 그리지 않는다
		got = { guild = false, ask = false, who = {}, apply = false, found = false, list = false }
		view.refresh()
		expect(not hasText(WORDS.listHead) and hasText(WORDS.none), "list: no list from the server = the old view")
		-- 빈 칸으로 찾기 = 찾기를 거둔다
		local find = button("Find")
		fields[#fields - 3].Text = ""
		local n = #sent
		find.click()
		expect(#sent == n + 1 and last()[1] == "find" and last()[2] == "", "find: an empty field clears the search")
		-- 찾은 길드의 카드에 길드 보스 순위
		got = { guild = false, ask = false, who = {}, apply = false, found = { gid = "1_2", name = "달빛단", master = "길드장님", n = 3, max = 30, notice = "", rank = 4 }, list = false }
		view.refresh()
		local rankLine = (string.gsub(WORDS.cardRank, "{r}", "4"))
		expect(hasText(rankLine), "card: the guild boss rank line")
		for _, t in texts do
			if live(t.label.Frame) and t.text == rankLine then
				expect(t.y + 13 <= GuildWindow.Y.why, "card: the rank line is above the reason line")
			end
		end
		view.destroy()
	end
	-- 다솜 앞: 짧은 목록 + 만들기 줄이 그대로
	got = { guild = false, ask = false, who = {}, apply = false, found = false, list = { found = false, rows = list } }
	view = open("clerk")
	if view then
		local sc = listScroll()
		expect(sc ~= nil and sc.h == rows2 * ROW and button("Make") ~= nil and button("Check") ~= nil, "list: at the clerk a short list sits above the make row")
		view.destroy()
	end
	-- 받은 가입 신청: 둘째 줄에 직업 · 전투력(전투력을 모르는 옛 신청은 직업만)
	local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
	GuildWindow.tab = "invite"
	got = { guild = guildView("master", false), who = { { id = 301, name = "곁사람", level = 35 } },
		apps = { { key = "a1", name = "신청일", class = "reaper", level = 77, power = 12345, at = 1 }, { key = "a2", name = "신청이", class = "mooni", level = 41, power = false, at = 2 } } }
	got.guild.me = "k_boss"
	view = open(nil)
	if view then
		local sc = liveScroll()
		expect(sc ~= nil and sc.Name == "Who" and sc.contentH == 2 * GuildWindow.APP_ROW + ROW, "profile: two-line application rows + one invite row")
		local info1 = GuildWindow.appInfo("reaper", 12345)
		expect(string.find(info1, CLASSES.classes.reaper.name, 1, true) ~= nil and string.find(info1, "12,345", 1, true) ~= nil, "profile: class and power - " .. info1)
		eq(GuildWindow.appInfo("mooni", false), CLASSES.classes.mooni.name, "profile: an old application shows the class only")
		expect(hasText(info1) and hasText("Lv.77 신청일") and hasText("Lv.41 신청이"), "profile: the lines are drawn")
		local a1, r2, inv = button("Approve1"), button("Reject2"), button("Invite1")
		expect(a1 ~= nil and r2 ~= nil and inv ~= nil and r2.y >= GuildWindow.APP_ROW and r2.y + r2.h <= 2 * GuildWindow.APP_ROW and inv.y >= 2 * GuildWindow.APP_ROW, "profile: buttons sit in their own rows")
		for _, t in texts do
			if live(t.label.Frame) and t.text == info1 then
				expect(t.y >= 14 and t.y + 13 <= GuildWindow.APP_ROW and t.x + t.w <= W, "profile: the second line is inside the row")
			end
		end
		if a1 then
			a1.click()
			expect(last()[1] == "approve" and last()[2] == "a1", "profile: approve still sends the key")
		end
		view.destroy()
	end
	GuildWindow.tab = "members"
	-- English: 새 글이 모두 바뀐다(틀은 값을 채운 꼴로)
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	Lang.set("en")
	local bad = {}
	for _, t in { WORDS.listHead, WORDS.listFound, WORDS.listEmpty, WORDS.listApply, WORDS.listApplied, WORDS.listFull } do
		if Lang.hasHangul(Lang.t(t)) then
			table.insert(bad, t)
		end
	end
	for _, t in { GuildWindow.fill(WORDS.listRank, { "r" }, { 12 }), GuildWindow.fill(WORDS.cardRank, { "r" }, { 4 }), GuildWindow.appInfo("salamander", 27237), GuildWindow.appInfo("axion", false) } do
		if Lang.hasHangul(t) or string.find(t, "{", 1, true) then
			table.insert(bad, t)
		end
	end
	expect(GuildWindow.fill(WORDS.listCount, { "n", "max" }, { 3, 30 }) == "3/30", "English: the member count needs no words")
	-- 영문 글이 칸에 든다(진짜 글꼴의 영문 한 글자를 넉넉히 6점으로 본다)
	local function fits(t: string, w: number): boolean
		return #t * 6 <= w
	end
	expect(fits(Lang.t(WORDS.listApply), L.btn) and fits(Lang.t(WORDS.listApplied), L.btn) and fits(Lang.t(WORDS.listFull), L.btn), "English: the row button words fit the button")
	expect(fits(GuildWindow.fill(WORDS.listRank, { "r" }, { 20 }), L.rank[2]), "English: the rank fits its column - " .. GuildWindow.fill(WORDS.listRank, { "r" }, { 20 }))
	Lang.set("ko")
	eq(#bad, 0, "English: the new guild texts translate - " .. table.concat(bad, " | "))
end
