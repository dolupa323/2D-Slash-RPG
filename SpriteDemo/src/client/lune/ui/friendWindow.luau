-- 친구 창(메뉴 「함께」 → 「친구」 — 2026-11-27 사용자 "오케이 1,2,3 작업해" ③ · 메이플의 친구 목록 · 귓속말).
--  셈 = shared/lune/sim/friend.luau · 서버 = server/lune/modules/friend.luau(패킷 Friend — 돌려주는 것 { ok, why, view }) · 글 · 수 = 공방 js/lune/design/ui.js FRIEND(data/ui.generated의 friend).
--  2026-11-28 다시(사용자 "친구신청을 이서버의 사람에서 신청하는게아니라 친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼"):
--   위: 「친구 n/50」 · 오른쪽 「친구 신청」(누르면 이 창 안에 상자 — 닉네임 칸 · 「보내기」 · 「닫기」 · Enter = 보내기 · 안 되면 까닭을 상자 안에 빨갛게)
--   탭 셋: 「친구」 · 「받은 신청 n」(한 줄 = 「Lv.n 이름」 + 「수락」 「거절」) · 「보낸 신청 n」(한 줄 = 이름 · 「기다리는 중」 + 「취소」)
--   「친구」 탭: 한 줄 = 「Lv.150 이름」 · 그 맵(접속 중일 때 · 알리지 않는 자리는 「어딘가」) · 같은 서버(연두) / 다른 서버(민트) / 접속 안 함(흐림).
--    줄을 누르면 아래에 「귓속말」(같은 서버일 때만 — 채팅의 보낼 곳이 그 사람에게로 바뀐다) · 「지우기」(한 번 더 눌러 확인)
--   (2026-11-27의 「이 서버의 사람」 탭 · 늘 같은 자리의 「받은 신청」 줄은 걷었다)
--  열려 있는 동안 POLL초마다 다시 읽는다(상자가 떠 있는 동안은 다시 그리지 않는다 — 적던 칸을 잃지 않게). [창의 꼴 · 치수는 제가 정한 것]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local SCENES = require(lune.data["scenes.generated"])
local Lang = require(lune.lang)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local F = UI.friend
local WORDS, RULE = F.words, F.rule
local W = 300
local ROW = 20
local ROWS = 8
local BTN = Ui.M.button
local POLL = 20 -- 열려 있는 동안 다시 읽는 간격(초)
local SURE = 6 -- 「한 번 더」가 살아 있는 시간(초 — 길드 창과 같다)

local FriendWindow = {}
FriendWindow.W, FriendWindow.ROW, FriendWindow.ROWS = W, ROW, ROWS
FriendWindow.tab = "list"
FriendWindow.NAME_W = 132 -- 「Lv.150 이름」의 폭
FriendWindow.STATE_W = 64 -- 「같은 서버」 · 「접속 안 함」의 폭
FriendWindow.ADD_W = 84 -- 「친구 신청」 단추의 폭
FriendWindow.PICK_W = 44 -- 줄 끝의 「수락」 · 「거절」 · 「취소」 단추의 폭
FriendWindow.SURE = SURE
-- 화면의 말에 맞춘 폭(2026-12-06 S663 스페인어 — 「Rechazar」 47점 · 「Este servidor」 66점이 칸을 넘어 「…」로 잘렸다):
--  단추 · 상태 칸은 그 말이 가장 넓은 것이 드는 폭(단추는 글 양옆 3점씩) · 한국어 · 영문은 늘 위의 폭 그대로
function FriendWindow.pickW(): number
	local most = 0
	for _, t in { WORDS.yes, WORDS.no, WORDS.cancel } do
		most = math.max(most, Ui.measure(t))
	end
	return math.max(FriendWindow.PICK_W, most + 8)
end
function FriendWindow.stateW(): number
	local most = 0
	for _, t in { WORDS.same, WORDS.other, WORDS.offline } do
		most = math.max(most, Ui.measure(t))
	end
	return math.max(FriendWindow.STATE_W, most)
end
-- 위에서부터의 자리(시험 211이 겹치지 않는지 잰다)
local Y = { head = 0, tabs = 26, list = 48 }
Y.act = Y.list + ROW * ROWS + 4
Y.why = Y.act + BTN + 4
FriendWindow.Y = Y
-- 친구 신청 상자(창 안 · 위 줄(친구 n/50 · 「친구 신청」) 아래에서부터 — 2026-11-28 그림으로 보니 y 8이면 위 줄을 덮었다)
local M = { x = 12, y = 30, w = W - 24, title = 10, hint = 32, hintLines = 3, field = 80, fieldH = 22, btn = 110, why = 140, h = 160 } -- (안내 세 줄 — 두 줄이면 한국어가 「…」로 잘렸다: 2026-11-28 그림)
FriendWindow.M = M

function FriendWindow.size(): (number, number)
	return W, Y.why + 14
end

function FriendWindow.line(level: number, name: string): string
	return ("Lv.%d %s"):format(level, name)
end
-- 틀의 글을 그 사람의 언어로 바꾼 뒤 이름을 넣는다(이름은 사람이 지은 것이라 바꾸지 않는다 — 영문 틀의 자리는 {1})
function FriendWindow.fill(t: string, name: any): string
	local out = Lang.t(t)
	local who = tostring(name)
	for _, slot in { "{name}", "{1}" } do
		out = string.gsub(out, slot, function()
			return who
		end)
	end
	return out
end
-- 탭의 글: 「받은 신청 3」(없으면 수를 붙이지 않는다)
function FriendWindow.tabText(t: string, n: number?): string
	return if n and n > 0 then Lang.t(t) .. " " .. tostring(n) else Lang.t(t)
end
-- 그 맵의 이름(접속 중일 때): 장면의 열쇠 → 이름 · false = 알리지 않는 자리(「어딘가」) · 모르면 빈 글
function FriendWindow.placeName(place: any): string
	if place == false then
		return WORDS.somewhere
	end
	if typeof(place) ~= "string" then
		return ""
	end
	local base = if SCENES.base then SCENES.base(place) else place
	local sc = SCENES.scenes[base or place]
	return if sc then sc.name else ""
end
-- 상태의 글과 색: 같은 서버(연두) · 다른 서버(민트) · 접속 안 함(흐림)
function FriendWindow.state(r): (string, Color3)
	if r.same then
		return WORDS.same, C.green or C.accent
	elseif r.on then
		return WORDS.other, C.accent
	end
	return WORDS.offline, C.dim
end

function FriendWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local alive = true
	local holder: Frame? = nil
	local selected: string? = nil -- 고른 친구의 열쇠
	local armed = { key = "", at = -99 }
	local modal = { open = false, text = "", why = "", busy = false }
	FriendWindow.modal = modal
	local why = Ui.text(body, "", 0, Y.why, w, { color = C.red })

	local function act(action: string, a: any, done: ((boolean, string?) -> ())?)
		if ctx.friendDo then
			ctx.friendDo(action, a, done)
		end
	end
	local function sure(key: string, fn: () -> ())
		if armed.key == key and os.clock() - armed.at < SURE then
			armed.key, armed.at = "", -99
			fn()
			view.refresh()
			return
		end
		armed.key, armed.at = key, os.clock()
		task.delay(SURE + 0.1, function()
			if alive and armed.key == key and os.clock() - armed.at >= SURE then
				armed.key = ""
				pcall(view.refresh)
			end
		end)
		view.refresh()
	end
	local function label(key: string, text: string): string
		return if armed.key == key and os.clock() - armed.at < SURE then WORDS.sure else text
	end

	local function listTab(p: Frame, got)
		local rows = got.rows or {}
		if #rows == 0 then
			Ui.text(p, WORDS.none, 0, Y.list + 4, w, { color = C.dim })
			Ui.text(p, WORDS.noneHint, 0, Y.list + 20, w, { color = C.dim, lines = 2 })
			return
		end
		local scroll = Ui.scroll(p, 0, Y.list, w, ROW * ROWS, #rows * ROW, 3)
		local pick = nil
		local stateW = FriendWindow.stateW()
		for i, r in rows do
			local y = (i - 1) * ROW
			if r.key == selected then
				Ui.box(scroll, 0, y, w - 5, ROW - 1, C.panelHot or C.panel2)
				pick = r
			end
			Ui.text(scroll, FriendWindow.line(r.level, r.name), 2, y + 4, FriendWindow.NAME_W, { raw = true, color = if r.on then C.text else C.dim })
			if r.on then
				Ui.text(scroll, FriendWindow.placeName(r.place), FriendWindow.NAME_W + 6, y + 4, w - 5 - FriendWindow.NAME_W - 12 - stateW, { color = C.dim })
			end
			local text, color = FriendWindow.state(r)
			Ui.text(scroll, text, w - 5 - stateW, y + 4, stateW, { align = "right", color = color })
			local hit = Ui.group(scroll, 0, y, w - 5, ROW, "Row" .. i)
			Ui.hit(hit).Activated:Connect(function()
				selected = if selected == r.key then nil else r.key
				view.refresh()
			end)
		end
		if pick then
			local bw = math.floor((w - 8) / 2)
			local wb = Ui.button(p, WORDS.whisper, 0, Y.act, bw, function()
				if ctx.friendWhisper then
					ctx.friendWhisper(pick.name)
				end
			end)
			wb:setEnabled(pick.whisper == true)
			wb.frame.Name = "Whisper"
			local rb = Ui.button(p, label("Remove:" .. pick.key, WORDS.remove), bw + 8, Y.act, bw, function()
				sure("Remove:" .. pick.key, function()
					selected = nil
					act("remove", pick.key)
				end)
			end)
			rb.frame.Name = "Remove"
		end
	end

	-- 받은 신청: 「Lv.n 이름」 + 「수락」 「거절」
	local function inTab(p: Frame, got)
		local ins = got.ins or {}
		if #ins == 0 then
			Ui.text(p, WORDS.inNone, 0, Y.list + 4, w, { color = C.dim })
			return
		end
		local scroll = Ui.scroll(p, 0, Y.list, w, ROW * ROWS, #ins * ROW, 3)
		local bw = FriendWindow.pickW()
		for i, e in ins do
			local y = (i - 1) * ROW
			Ui.text(scroll, FriendWindow.line(e.level, e.name), 2, y + 4, w - 5 - bw * 2 - 12, { raw = true })
			local yes = Ui.button(scroll, WORDS.yes, w - 5 - bw * 2 - 4, y + 1, bw, function()
				act("accept", e.key)
			end, { h = ROW - 2, main = true })
			yes.frame.Name = "Accept" .. i
			local no = Ui.button(scroll, WORDS.no, w - 5 - bw, y + 1, bw, function()
				act("decline", e.key)
			end, { h = ROW - 2 })
			no.frame.Name = "Decline" .. i
		end
	end

	-- 보낸 신청: 이름 · 「기다리는 중」 + 「취소」
	local function outTab(p: Frame, got)
		local outs = got.outs or {}
		if #outs == 0 then
			Ui.text(p, WORDS.outNone, 0, Y.list + 4, w, { color = C.dim })
			return
		end
		local scroll = Ui.scroll(p, 0, Y.list, w, ROW * ROWS, #outs * ROW, 3)
		local bw = FriendWindow.pickW()
		for i, o in outs do
			local y = (i - 1) * ROW
			Ui.text(scroll, o.name, 2, y + 4, FriendWindow.NAME_W, { raw = true })
			Ui.text(scroll, WORDS.waiting, FriendWindow.NAME_W + 6, y + 4, w - 5 - bw - 12 - FriendWindow.NAME_W, { color = C.dim })
			local b = Ui.button(scroll, WORDS.cancel, w - 5 - bw, y + 1, bw, function()
				act("cancel", o.t)
			end, { h = ROW - 2 })
			b.frame.Name = "Cancel" .. i
		end
	end

	-- 친구 신청 상자(창 안 — 목록 대신 그린다)
	local function modalDraw(p: Frame)
		Ui.panel(p, M.x, M.y, M.w, M.h).Name = "AddBox"
		local ix, iw = M.x + 10, M.w - 20
		Ui.text(p, WORDS.modalTitle, ix, M.y + M.title, iw, { font = "body", color = C.gold })
		Ui.text(p, WORDS.modalHint, ix, M.y + M.hint, iw, { color = C.dim, lines = M.hintLines })
		local box = Ui.field(p, ix, M.y + M.field, iw, M.fieldH, WORDS.field)
		box.Text = modal.text
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local t = box.Text
			if utf8.len(t) and (utf8.len(t) :: number) > 20 then
				t = string.sub(t, 1, (utf8.offset(t, 21) or (#t + 1)) - 1)
				box.Text = t
			end
			modal.text = t
		end)
		local function go()
			local name = string.match(modal.text, "^%s*(.-)%s*$") or ""
			if modal.busy then
				return
			end
			if name == "" then
				modal.why = F.why.name
				view.refresh()
				return
			end
			modal.busy, modal.why = true, ""
			view.refresh()
			act("send", name, function(ok: boolean, text: string?)
				modal.busy = false
				if ok then
					modal.open, modal.text, modal.why = false, "", ""
					FriendWindow.tab = "out"
				else
					modal.why = text or ""
				end
				if alive then
					view.refresh()
				end
			end)
		end
		box.FocusLost:Connect(function(enter: boolean)
			if enter then
				go()
			end
		end)
		local bw = math.floor((iw - 8) / 2)
		local send = Ui.button(p, WORDS.send, ix, M.y + M.btn, bw, go, { main = true })
		send.frame.Name = "Send"
		send:setEnabled(not modal.busy)
		Ui.button(p, WORDS.close, ix + bw + 8, M.y + M.btn, bw, function()
			modal.open, modal.why = false, ""
			view.refresh()
		end).frame.Name = "Close"
		if modal.why ~= "" then
			Ui.text(p, modal.why, ix, M.y + M.why, iw, { color = C.red })
		end
		if not modal.busy then
			task.defer(function()
				pcall(function()
					box:CaptureFocus()
				end)
			end)
		end
	end

	local drawn = nil
	local function rebuild()
		drawn = { got = ctx.friend and ctx.friend() or nil, busy = ctx.friendBusy and ctx.friendBusy() or nil }
		if holder then
			holder:Destroy()
		end
		local p = Ui.group(body, 0, 0, w, Y.why, "Friend")
		holder = p
		local got = drawn.got
		if not got then
			Ui.text(p, "…", 0, Y.head + 4, w, { color = C.dim })
			why:set("")
			return
		end
		local count = (string.gsub(string.gsub(Lang.t(WORDS.count), "{n}", tostring(got.count or 0)), "{max}", tostring(got.max or RULE.max)))
		count = (string.gsub(string.gsub(count, "{1}", tostring(got.count or 0)), "{2}", tostring(got.max or RULE.max)))
		Ui.text(p, count, 0, Y.head + 4, w - FriendWindow.ADD_W - 8, { font = "body", color = C.gold, raw = true })
		local add = Ui.button(p, WORDS.add, w - FriendWindow.ADD_W, Y.head, FriendWindow.ADD_W, function()
			modal.open, modal.why = not modal.open, ""
			view.refresh()
		end, { h = 22, main = not modal.open })
		add.frame.Name = "Add"
		if modal.open then
			modalDraw(p)
			why:set("")
			return
		end
		local tx = 0
		local tabs = {
			{ "list", Lang.t(WORDS.tabList) },
			{ "in", FriendWindow.tabText(WORDS.tabIn, #(got.ins or {})) },
			{ "out", FriendWindow.tabText(WORDS.tabOut, #(got.outs or {})) },
		}
		for _, t in tabs do
			local tab = Ui.tab(p, t[2], tx, Y.tabs, function()
				if FriendWindow.tab ~= t[1] then
					FriendWindow.tab = t[1]
					selected = nil
					view.refresh()
				end
			end)
			tab:setOn(FriendWindow.tab == t[1])
			if tab.frame then
				tab.frame.Name = "Tab_" .. t[1]
			end
			tx += tab.width + 12
		end
		if FriendWindow.tab == "in" then
			inTab(p, got)
		elseif FriendWindow.tab == "out" then
			outTab(p, got)
		else
			listTab(p, got)
		end
		why:set(got.why or "")
	end
	-- (보던 자리를 지킨다 — 20초마다 다시 물어 다시 지으면 목록이 맨 위로 돌아갔다: 2026-12-29 S884)
	local function redraw()
		Ui.holdScroll(body, FriendWindow.tab .. tostring(modal.open), rebuild)
	end
	-- 창 틀이 부른다(Windows.refresh(me) — 1초에 여러 번): 서버의 대답이 바뀌었을 때만 다시 짓는다(누르던 단추가 사라지지 않게 — 길드 창과 같다).
	--  친구 신청 상자가 떠 있는 동안은 틀이 부르는 것으로는 다시 짓지 않는다(적던 칸의 초점을 잃지 않게)
	function view.refresh(me: any)
		if me ~= nil and drawn then
			if modal.open then
				return
			end
			local g, b = ctx.friend and ctx.friend() or nil, ctx.friendBusy and ctx.friendBusy() or nil
			if g == drawn.got and b == drawn.busy then
				return
			end
		end
		redraw()
	end
	-- 받은 신청 상자의 「친구 창」 등에서 바로 그 탭을 연다
	function view.showTab(id: string)
		FriendWindow.tab = id
		modal.open = false
		redraw()
	end
	function view.destroy()
		alive = false
	end
	view.refresh()
	if ctx.friendFetch then
		ctx.friendFetch()
		task.spawn(function()
			while alive do
				task.wait(POLL)
				if alive then
					ctx.friendFetch()
				end
			end
		end)
	end
	return view
end

return FriendWindow
