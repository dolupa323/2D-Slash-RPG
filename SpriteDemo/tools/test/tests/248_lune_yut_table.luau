-- 「달의 계승자」 — 윷놀이의 판(server/lune/modules/yutGame.luau)과 창(client/lune/ui/yutWindow.luau)(2026-12-07 S670 사용자 "윷놀이 룰로").
--  ① 판 만들기 · 앉기 · 자리(꽉 참 · 이미 앉음 · 판의 수) · 방장이 일어나면 다음 사람 · 모두 일어나면 판이 없어진다
--  ② 방장(컴퓨터 넣기 · 빼기 · 시작 — 두 자리부터)
--  ③ 차례(남의 차례에는 못 둔다 · 없는 말 · 엉뚱한 요청 · 시간이 넘으면 컴퓨터가 대신)
--  ④ 끝까지(사람 둘 = 센다 · 이긴 판 · 칭호 · 결과를 보여 준 뒤 닫는다)
--  ⑤ 판 도중에 나감(컴퓨터가 이어서 · 그 사람은 세지 않는다 · 사람이 다 나가면 판을 닫는다)
--  ⑥ 혼자 + 컴퓨터 = 세지 않는다
--  ⑦ 창 — 가짜 부품은 진짜(ui.luau)와 같은 모양(없는 칸을 읽거나 Frame에 없는 칸에 쓰면 오류 · 메모리 ui-window-build-test):
--     목록 → 앉기 → 끝까지 두기(내 차례에 「윷 던지기」 · 갈 곳 누르기) → 등수 · 이긴 판 → 닫힘 → 목록. 한국어 · 영문 · 스페인어 · 태국어 · 일본어에서 글이 칸에 든다.
--     「갈 곳」 네모가 말들 위(잡을 말 · 업을 말이 선 밭에서도 그 네모가 눌린다) · 두는 동안 새 틀을 짓지 않는다 · 창이 닫혀 있을 때 내 판이 시작되면 창이 열린다
local Yut = req("ReplicatedStorage/shared/lune/sim/yut")
local D = Yut.D
local W = D.words
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local YG = req("ServerScriptService/server/lune/modules/yutGame")

local now = 0
local seed = 7
local function rnd()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local fired, titled, saved, sess = {}, {}, {}, {}
local toClient = nil -- (⑦ 창: 1번 사람에게 보낸 판을 창의 OnClient로)
local function person(uid, name)
	local s = { player = { UserId = uid, Name = "user" .. uid }, name = name, hero = { class = "riven" }, acct = { yut = { w = 0, p = 0 } } }
	sess[uid] = s
	return s
end
local deps = {
	session = function(uid) return sess[uid] end,
	fire = function(name, player, v)
		table.insert(fired, { name = name, uid = player.UserId, v = v })
		if toClient and name == "YutState" and player.UserId == 1 then
			toClient(v)
		end
	end,
	saveSoon = function(s) saved[s.player.UserId] = (saved[s.player.UserId] or 0) + 1 end,
	title = function(s, id) table.insert(titled, { uid = s.player.UserId, id = id }) end,
	clock = function() return now end,
	rng = rnd,
}
local function reset()
	table.clear(YG.tables)
	table.clear(YG.at)
	table.clear(fired)
	table.clear(titled)
	table.clear(saved)
end
local function on(s, action, a, b)
	return YG.on(s, action, a, b, deps)
end
local function lastTo(uid)
	for i = #fired, 1, -1 do
		if fired[i].uid == uid then
			return fired[i].v
		end
	end
	return nil
end
local function seatOf(t, uid)
	for i, s in t.seats do
		if s.uid == uid and not s.bot then
			return i
		end
	end
	return nil
end
-- 판이 끝날 때까지 시간을 흘린다(사람의 차례도 시간이 넘으면 컴퓨터가 둔다)
local function runOut(t)
	for _ = 1, 40000 do
		if YG.tables[t.id] == nil or t.phase ~= "play" then
			return
		end
		now += 0.5
		YG.step(deps)
	end
end
-- 지금 차례의 사람이 둘 수 있는 첫 수(나온 윷의 몇째 · 어느 말)
local function firstMove(st, seat)
	for ri = 1, #st.results do
		local ms = Yut.moves(st, seat, ri)
		if #ms > 0 then
			return ri, ms[1].from
		end
	end
	return nil, nil
end

-- ---- ① 판 · 자리 ----
do
	reset()
	local A, B, C, E, F = person(1, "Garam"), person(2, "Narae"), person(3, "Daon"), person(4, "Raon"), person(5, "Maru")
	local r = on(A, "make")
	expect(r.ok and r.view and r.view.phase == "wait", "판을 만든다")
	eq(#r.list, 1, "목록에 판 하나")
	eq(r.list[1].host, "Garam", "목록 = 방장의 이름")
	eq(YG.at[1], r.view.id, "만든 사람이 그 판에 앉는다")
	expect(lastTo(1) and lastTo(1).phase == "wait", "앉은 사람에게 판을 보낸다(YutState)")
	r = on(A, "make")
	expect(not r.ok and r.msg == W.busy, "이미 앉았으면 또 만들지 못한다")
	local id = YG.at[1]
	r = on(B, "join", id)
	expect(r.ok and #r.view.seats == 2, "둘째가 앉는다")
	expect(lastTo(1) and #lastTo(1).seats == 2, "먼저 앉은 사람에게도 바뀐 판을 보낸다")
	r = on(B, "join", id)
	eq(r.msg, W.busy, "같은 사람이 또 앉지 못한다")
	on(C, "join", id)
	on(E, "join", id)
	r = on(F, "join", id)
	eq(r.msg, W.full, "네 자리가 차면 앉지 못한다")
	r = on(F, "join", 9999)
	eq(r.msg, W.gone, "없는 판")
	r = on(B, "start")
	expect(not r.ok and r.view.phase == "wait", "방장이 아니면 시작하지 못한다")
	r = on(B, "bot")
	expect(not r.ok and #r.view.seats == 4, "방장이 아니면 컴퓨터를 넣지 못한다")
	on(A, "leave")
	eq(YG.at[1], nil, "일어나면 자리가 빈다")
	eq(YG.tables[id].host, 2, "방장이 일어나면 다음 사람이 방장")
	eq(#YG.tables[id].seats, 3, "자리 셋")
	on(B, "leave")
	on(C, "leave")
	YG.left(E, deps)
	eq(YG.tables[id], nil, "기다리는 판에서 모두 일어나면 판이 없어진다(게임을 나간 사람 = YG.left)")
	reset()
	for k = 1, D.maxTables do
		expect(on(person(100 + k, "T" .. k), "make").ok, "판 " .. k)
	end
	r = on(person(200, "Tenth"), "make")
	eq(r.msg, W.tooMany, ("판이 %d개면 더 만들지 못한다"):format(D.maxTables))
end

-- ---- ② 방장: 컴퓨터 · 시작 ----
do
	reset()
	local A = person(1, "Garam")
	on(A, "make")
	local r = on(A, "start")
	expect(not r.ok and r.msg == W.needMore, "혼자서는 시작하지 못한다(두 자리부터)")
	r = on(A, "bot")
	expect(r.ok and #r.view.seats == 2 and r.view.seats[2].bot, "컴퓨터를 넣는다")
	on(A, "bot")
	on(A, "bot")
	r = on(A, "bot")
	eq(r.msg, W.full, "네 자리가 차면 컴퓨터도 넣지 못한다")
	r = on(A, "botOut")
	eq(#r.view.seats, 3, "컴퓨터를 뺀다")
	on(A, "botOut")
	on(A, "botOut")
	r = on(A, "botOut")
	eq(#r.view.seats, 1, "컴퓨터가 없으면 뺄 것이 없다")
end

-- ---- ③ 차례 · ④ 끝까지(사람 둘) ----
do
	reset()
	now = 0
	local A, B = person(1, "Garam"), person(2, "Narae")
	A.acct.yut.w, B.acct.yut.w = 9, 9 -- (한 판을 더 이기면 열 판 = 칭호)
	on(A, "make")
	local id = YG.at[1]
	on(B, "join", id)
	local r = on(A, "start")
	local t = YG.tables[id]
	expect(r.ok and t.phase == "play" and t.st ~= nil, "시작")
	eq(t.humans, 2, "사람 둘로 시작")
	eq(r.view.ev.kind, "start", "첫 일 = start")
	expect(lastTo(2) and lastTo(2).ev and lastTo(2).ev.kind == "start", "다른 사람에게도 「시작」을 보낸다(창이 저절로 열린다)")
	expect(typeof(r.view.left) == "number" and math.abs(r.view.left - D.throwSec) < 0.01, "남은 초 = 던지기 시간 " .. tostring(r.view.left))
	-- 남의 차례에는 못 던진다
	local cur = Yut.current(t.st)
	local mine, other = sess[t.seats[cur].uid], sess[t.seats[3 - cur].uid]
	local seq0 = t.seq
	r = on(other, "throw")
	expect(not r.ok and t.seq == seq0 and t.st.phase == "throw", "남의 차례에는 던지지 못한다")
	-- 옮길 차례가 될 때까지 지금 차례의 사람이 던진다
	local moved = false
	for _ = 1, 60 do
		local seat = Yut.current(t.st)
		local who = sess[t.seats[seat].uid]
		if t.st.phase == "throw" then
			r = on(who, "throw")
			expect(r.ok and t.ev.kind == "throw", "내 차례에 던진다")
		else
			local notMe = sess[t.seats[3 - seat].uid]
			local before = #t.st.results
			r = on(notMe, "move", 1, "new")
			expect(not r.ok and #t.st.results == before, "남의 차례에는 옮기지 못한다")
			r = on(who, "move", 1, 13)
			expect(not r.ok and #t.st.results == before, "말이 없는 밭은 옮기지 못한다")
			r = on(who, "move", "x", {})
			expect(not r.ok and #t.st.results == before, "엉뚱한 값은 받지 않는다")
			r = on(who, "move", 99, "new")
			expect(not r.ok and #t.st.results == before, "없는 윷")
			r = on(who, "throw")
			expect(not r.ok, "옮길 차례에는 던지지 못한다")
			r = on(who, 123)
			expect(not r.ok, "없는 일")
			local ri, from = firstMove(t.st, seat)
			local n0 = t.ev.n
			r = on(who, "move", ri, from)
			expect(r.ok and t.ev.kind == "move" and t.ev.n == n0 + 1, "갈 수 있는 수를 둔다")
			expect(lastTo(notMe.player.UserId).ev.kind == "move", "옮긴 것을 다른 사람도 받는다")
			moved = true
			break
		end
	end
	expect(moved, "옮길 차례가 온다")
	-- 시간이 넘으면 컴퓨터가 대신 둔다
	expect(t.due ~= nil, "사람의 차례에는 끝나는 때가 있다")
	local n1 = t.ev.n
	now = t.due - 0.1
	YG.step(deps)
	eq(t.ev.n, n1, "시간 안에는 기다린다")
	now = t.due + 0.01
	YG.step(deps)
	eq(t.ev.n, n1 + 1, "시간이 넘으면 컴퓨터가 그 사람 대신 한 수")
	-- 끝까지
	runOut(t)
	eq(t.phase, "end", "판이 끝난다")
	local win = t.st.winner
	local winUid = t.seats[win].uid
	local loseUid = t.seats[3 - win].uid
	eq(sess[winUid].acct.yut.w, 10, "이긴 사람의 이긴 판 +1")
	eq(sess[loseUid].acct.yut.w, 9, "진 사람은 그대로")
	expect(A.acct.yut.p == 1 and B.acct.yut.p == 1, "둘 다 끝까지 둔 판 +1")
	expect(#titled == 1 and titled[1].uid == winUid and titled[1].id == D.titles[1].id, "열 판 = 칭호 「" .. D.titles[1].name .. "」")
	expect((saved[1] or 0) >= 1 and (saved[2] or 0) >= 1, "둘 다 저장")
	local v = lastTo(1)
	expect(v.phase == "end" and v.counted == true, "끝난 판 = 센 판")
	expect(typeof(v.wins) == "table" and v.wins[win] == 10 and v.wins[3 - win] == 9, "창에 보낼 이긴 판 수(자리마다)")
	for i = 1, #t.seats do
		expect(v.wins[i] ~= nil, "이긴 판 수는 빈칸 없는 배열 " .. i)
	end
	expect(typeof(v.close) == "number" and v.close <= D.endStay, "닫히기까지 남은 초")
	expect(typeof(v.st.ranks) == "table" and v.st.ranks[1] == win, "1등 = 이긴 사람")
	-- 결과를 보여 준 뒤 닫는다
	now += D.endStay - 1
	YG.step(deps)
	expect(YG.tables[id] ~= nil, "결과를 보여 주는 동안은 그대로")
	now += 2
	YG.step(deps)
	eq(YG.tables[id], nil, "endStay초 뒤에 판이 닫힌다")
	expect(lastTo(1).phase == "closed" and lastTo(2).phase == "closed", "앉은 사람들에게 「닫힘」")
	expect(YG.at[1] == nil and YG.at[2] == nil, "자리 표도 지운다")
end

-- ---- ⑤ 판 도중에 나감 ----
do
	reset()
	now = 0
	local A, B, C = person(1, "Garam"), person(2, "Narae"), person(3, "Daon")
	on(A, "make")
	local id = YG.at[1]
	on(B, "join", id)
	on(C, "join", id)
	on(A, "start")
	local t = YG.tables[id]
	local sa = seatOf(t, 1)
	on(A, "leave")
	expect(t.st.seats[sa].bot and t.st.seats[sa].gone, "판 도중에 일어난 자리 = 컴퓨터가 이어서 둔다")
	eq(t.ev.kind, "leave", "남은 사람에게 「나갔다」")
	eq(lastTo(2).ev.name, "Garam", "나간 사람의 이름")
	expect(lastTo(2).seats[sa].gone == true, "창에 그 자리가 흐리게(gone)")
	expect(on(A, "make").ok, "일어난 사람은 다른 판을 만들 수 있다")
	runOut(t)
	eq(t.phase, "end", "끝까지 간다")
	eq(A.acct.yut.p, 0, "나간 사람은 세지 않는다")
	expect(B.acct.yut.p == 1 and C.acct.yut.p == 1, "남은 사람은 센다")
	reset()
	on(A, "make")
	id = YG.at[1]
	on(B, "join", id)
	on(A, "start")
	YG.left(A, deps)
	expect(YG.tables[id] ~= nil, "한 사람이 남으면 판은 이어진다")
	YG.left(B, deps)
	eq(YG.tables[id], nil, "두는 판에서 사람이 모두 나가면 판이 없어진다")
end

-- ---- ⑥ 혼자 + 컴퓨터 ----
do
	reset()
	now = 0
	local A = person(1, "Garam")
	on(A, "make")
	on(A, "bot")
	on(A, "start")
	local t = YG.tables[YG.at[1]]
	eq(t.humans, 1, "사람 하나 + 컴퓨터")
	runOut(t)
	eq(t.phase, "end", "혼자 + 컴퓨터 판도 끝난다")
	expect(not t.counted and A.acct.yut.p == 0 and A.acct.yut.w == 0 and #titled == 0, "사람 하나인 판은 세지 않는다(칭호도 없다)")
	expect(lastTo(1).counted == false, "창에 「세지 않는다」를 알린다")
end

-- ---- ⑦ 창 ----
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
for key, meta in KIT.font.more or {} do
	pixelText.RegisterMore(key, meta, "rbxassetid://1")
end
pixelText.SetMarks(KIT.font.thai)

local INFO = setmetatable({}, { __mode = "k" }) -- [틀] = { parent, kind, press }
local frames, texts, buttons = {}, {}, {}
local FRAME_PROPS = { Name = true, Visible = true, Position = true, Size = true, BackgroundColor3 = true, BackgroundTransparency = true, ZIndex = true, ClipsDescendants = true, Parent = true }
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
	end })
end
-- 진짜 Frame처럼: 있는 칸만 쓰고 읽는다
local function frame(name, parent, x, y, w, h, kind)
	local props = { Name = name, Visible = true, ZIndex = 1, Position = UDim2.fromOffset(x or 0, y or 0), Size = UDim2.fromOffset(w or 0, h or 0), BackgroundTransparency = 0, Parent = parent }
	local f = setmetatable({}, {
		__index = function(_, k)
			if k == "Destroy" then
				return function() INFO[_].gone = true end
			end
			if FRAME_PROPS[k] then
				return props[k]
			end
			error(("Frame에 없는 칸 「%s」을 읽었다"):format(tostring(k)), 2)
		end,
		__newindex = function(_, k, v)
			if not FRAME_PROPS[k] then
				error(("Frame에 없는 칸 「%s」에 썼다"):format(tostring(k)), 2)
			end
			props[k] = v
		end,
	})
	INFO[f] = { parent = parent, kind = kind or "frame", w = w or 0, h = h or 0 }
	table.insert(frames, f)
	return f
end
local function shown(f)
	while f do
		if f.Visible == false or INFO[f].gone then
			return false
		end
		f = INFO[f].parent
	end
	return true
end
local function absXY(f)
	local x, y = 0, 0
	while f and INFO[f] do
		x += f.Position.X.Offset
		y += f.Position.Y.Offset
		f = INFO[f].parent
	end
	return x, y
end
local TEXT_OPTS = { font = true, outline = true, color = true, lines = true, line = true, z = true, raw = true, align = true }
local COLOR = {}
for name, c in KIT.ui.colors do
	COLOR[name] = Color3.fromRGB(c[1], c[2], c[3])
end
strict(COLOR, "Ui.COLOR")
local function isColor(c)
	return typeofMock(c) == "Color3" -- (mock.luau의 typeof — 가짜 Color3를 알아본다)
end
MOCK("Client/lune/ui/ui", strict({
	COLOR = COLOR,
	measure = function(text, font)
		return (pixelText.Measure(text, font or "small"))
	end,
	group = function(parent, x, y, w, h, name)
		return frame(name or "Group", parent, x, y, w, h, "group")
	end,
	box = function(parent, x, y, w, h, color, alpha, ...)
		assert(select("#", ...) == 0, "Ui.box는 색 · 비침까지만 받는다")
		assert(color == nil or isColor(color), "Ui.box의 색은 Color3")
		assert(alpha == nil or type(alpha) == "number", "Ui.box의 비침은 수")
		return frame("Box", parent, x, y, w, h, "box")
	end,
	text = function(parent, value, x, y, width, opts)
		opts = opts or {}
		for k in opts do
			assert(TEXT_OPTS[k], "Ui.text에 없는 opts." .. tostring(k))
		end
		assert(opts.font == nil or opts.font == "small" or opts.font == "body" or opts.font == "title", "글씨 이름")
		assert(opts.color == nil or isColor(opts.color), "Ui.text의 색은 Color3")
		assert(opts.align == nil or opts.align == "left" or opts.align == "center" or opts.align == "right", "align")
		local label = { Frame = frame("Text", parent, x, y, width, 12, "text"), Width = 40, Height = 12 }
		local it = { label = label }
		local rec = { value = value, parent = parent, width = width, font = opts.font or "small", lines = opts.lines or 1, frame = label.Frame }
		function it.set(_, v)
			assert(type(v) == "string", "글 칸에는 글(string)만 " .. typeof(v))
			rec.value = v
		end
		function it.color(_, c)
			assert(isColor(c), "글 칸의 색은 Color3")
		end
		function it.move() end
		function it.show(_, on)
			label.Frame.Visible = on
		end
		function it.size() return 40, 12 end
		function it.destroy() end
		table.insert(texts, rec)
		return strict(it, "글 칸(Ui.text)")
	end,
	hit = function(parent)
		local h = frame("Hit", parent, 0, 0, INFO[parent].w, INFO[parent].h, "hit")
		local sig = { Connect = function(_, fn) INFO[parent].press = fn end }
		INFO[h].sig = sig
		-- (진짜 TextButton: Activated · MouseEnter …) — 창은 Activated만 쓴다
		return setmetatable({}, { __index = function(_, k)
			if k == "Activated" then
				return sig
			end
			error("Ui.hit에 없는 칸 「" .. tostring(k) .. "」", 2)
		end, __newindex = function(_, k, v) h[k] = v end })
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		opts = opts or {}
		for k in opts do
			assert(k == "main" or k == "h" or k == "font" or k == "pad", "Ui.button에 없는 opts." .. tostring(k))
		end
		local h = opts.h or 26
		local b = { frame = frame("Button", parent, x, y, w, h, "button"), enabled = true }
		local rec = { value = text, parent = parent, width = w - 6, font = opts.font or (if h >= 26 then "body" else "small"), lines = 1, frame = b.frame, button = b, click = onClick }
		function b.setEnabled(_, on)
			assert(type(on) == "boolean", "setEnabled에는 참 · 거짓 " .. typeof(on))
			b.enabled = on
		end
		function b.setText(_, v)
			assert(type(v) == "string", "단추 글은 string")
			rec.value = v
		end
		function b.setMain(_, on)
			assert(type(on) == "boolean", "setMain에는 참 · 거짓 " .. typeof(on))
		end
		table.insert(texts, rec)
		table.insert(buttons, rec)
		return strict(b, "단추(Ui.button)")
	end,
}, "Ui"))
local bound = {}
SERVICE("RunService", { BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
SERVICE("Players", { LocalPlayer = { UserId = 1 } })
local onClient = {}
local wDeps = table.clone(deps)
wDeps.clock = function() return clock.now end
MOCK("Client/lune/music", { sfx = function() end }) -- (윷가락 · 말의 소리 — 2026-12-23 S846)
MOCK("ReplicatedStorage/shared/lune/net/net", {
	Invoke = function(name, action, a, b)
		assert(name == "Yut", "창이 부르는 것은 Yut")
		return YG.on(sess[1], action, a, b, wDeps)
	end,
	OnClient = function(name, fn) onClient[name] = fn end,
})
-- 사람 · 펫을 세우는 틀 · 화면의 배율은 가짜로(그림 조각 kitArt는 진짜 — 없는 조각의 이름을 쓰면 아래에서 걸린다: 2026-12-30 S916)
MOCK("Client/lune/stage", { uiScale = 5 / 3, uiW = 1152, uiH = 648 })
MOCK("Client/lune/ui/winterScene", { world = function(parent, x, y, w, h, dot)
	return frame("World", parent, x, y, w, h, "group"), dot
end, sizeOf = function() return 24, 26 end })
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated").chars
MOCK("Client/lune/sprite", { has = function(id) return CHARS[id] ~= nil end, sizeOn = function(n) return n end, frameAt = function() return 1 end, new = function(_, id)
	assert(CHARS[id] ~= nil, "없는 캐릭터 " .. tostring(id))
	return { char = CHARS[id], set = function() end, destroy = function() end }
end })
do
	local make = Instance.new
	Instance.new = function(c)
		local i = make(c)
		rawset(i, "Destroy", function() end)
		return i
	end
end
local KitArt = req("Client/lune/kitArt")
local noPart = {}
do
	local new0 = KitArt.new
	KitArt.new = function(...)
		local it = new0(...)
		local set0 = it.set
		it.set = function(name, ...)
			if not KitArt.KIT.parts[name] then
				noPart[tostring(name)] = true
			end
			return set0(name, ...)
		end
		return it
	end
end
local YW = req("Client/lune/ui/yutWindow")
local opened = {}
YW.init(req("ReplicatedStorage/shared/lune/net/net"), { open = function(id) table.insert(opened, id) end })
expect(onClient.YutState ~= nil, "창이 YutState를 듣는다(boot가 init을 부른다)")
toClient = function(v) onClient.YutState(v) end

local function tick(dt)
	clock.now += dt
	YG.step(wDeps)
	for _, fn in bound do
		fn(dt)
	end
end
local function byName(name)
	for _, f in frames do
		if f.Name == name and not INFO[f].gone then
			return f
		end
	end
	return nil
end
local function btn(name)
	for _, r in buttons do
		if r.frame.Name == name and not INFO[r.frame].gone then
			return r
		end
	end
	return nil
end
local function press(r, what)
	expect(r ~= nil and shown(r.frame) and r.button.enabled, what .. " — 보이고 눌린다")
	if r and r.button.enabled then
		r.click()
	end
end
local function hasText(value)
	for _, r in texts do
		if r.value == value and shown(r.frame) then
			return true
		end
	end
	return false
end
local function fits(tag)
	for _, it in texts do
		if type(it.value) == "string" and it.value ~= "" and shown(it.frame) then
			local font = it.font
			if it.lines == 1 then
				local wd = pixelText.Measure(it.value, font)
				if wd > it.width and font == "body" and Lang.code ~= "ko" then
					wd = pixelText.Measure(it.value, "small")
				end
				expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, it.width))
			else
				local wrapped = pixelText.Wrap(it.value, it.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= it.lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, it.lines, Lang.t(it.value), n))
			end
			if Lang.code ~= "ko" then
				expect(not Lang.hasHangul(Lang.t(it.value)), ("%s: 한글이 남지 않는다 「%s」 → 「%s」"):format(tag, it.value, Lang.t(it.value)))
			end
		end
	end
end
local function inside(tag, w, h, body)
	for _, f in frames do
		local inf = INFO[f]
		-- (그림의 층 「Art」의 것은 점의 자리(배율이 따로)라 여기서 재지 않는다 · 뜨는 글 「Pop」은 잠깐 떴다 사라진다)
		local skip = false
		local up = f
		while up do
			skip = skip or up.Name == "Art" or up.Name == "Sky" or up.Name == "Pop"
			up = INFO[up].parent
		end
		if not skip and not inf.gone and shown(f) and inf.kind ~= "hit" and f ~= body then
			local x, y = absXY(f)
			expect(x >= -8 and y >= 0 and x + inf.w <= w and y + inf.h <= h, ("%s: 창 안에 「%s」(%d, %d, %d x %d)"):format(tag, f.Name, x, y, inf.w, inf.h))
		end
	end
end

for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	reset()
	table.clear(frames)
	table.clear(texts)
	table.clear(buttons)
	table.clear(opened)
	YW.last = nil
	local A, B = person(1, "Garam"), person(2, "Narae")
	local w, h = YW.size()
	expect(w + 36 <= 768 and h + 44 + 20 <= 432, ("%s: 스마트폰의 화면 틀에 들어간다(%d x %d)"):format(code, w, h))
	local body = frame("Body", nil, 0, 0, w, h, "group")
	local ok, view = pcall(YW.build, body, {}, w, h)
	expect(ok, code .. ": 창을 끝까지 짓는다 — " .. tostring(view))
	if not ok then
		continue
	end
	-- 목록(판이 없다)
	expect(shown(byName("Lobby")) and not shown(byName("Game")), code .. ": 앉지 않았으면 목록")
	expect(hasText(W.none), code .. ": 「열린 판이 없습니다」")
	fits(code .. " 빈 목록")
	-- 다른 사람이 판을 연다 → 2초 뒤 목록에 보인다
	on(B, "make")
	tick(2.1)
	expect(not hasText(W.none) and hasText("Narae"), code .. ": 2초마다 목록을 다시 묻는다 — 연 사람의 이름")
	expect(hasText(Format.fill(W.waiting, { n = 1, max = D.seats })), code .. ": 「기다리는 중 1 / 4」")
	fits(code .. " 목록")
	inside(code .. " 목록", w, h, body)
	-- 앉기 → 판
	press(btn("Do_yutJoin1"), code .. ": 「앉기」")
	expect(YG.at[1] ~= nil, code .. ": 그 판에 앉았다")
	expect(shown(byName("Game")) and not shown(byName("Lobby")), code .. ": 앉으면 판")
	expect(hasText(W.hostWait), code .. ": 방장이 아니면 「방장이 「시작」을 누르면 …」")
	expect(not shown(btn("Do_yutStart").frame), code .. ": 방장이 아니면 「시작」이 없다")
	fits(code .. " 기다리는 판")
	inside(code .. " 기다리는 판", w, h, body)
	-- 방장이 컴퓨터를 넣고 시작한다(1번 사람의 창은 YutState로 받는다)
	on(B, "bot")
	on(B, "start")
	local t = YG.tables[YG.at[1]]
	expect(t and t.phase == "play", code .. ": 시작")
	expect(hasText(W.began), code .. ": 「판이 시작되었습니다」")
	local function nButtons(): number -- 누르는 것의 수(짐승 · 색종이 같은 이펙트의 틀은 세지 않는다)
		local n = 0
		for _, f in frames do
			n += if INFO[f].kind == "button" or INFO[f].kind == "hit" then 1 else 0
		end
		return n
	end
	local nFrames = nButtons()
	-- 갈 곳 네모는 말들 위
	local gz, pz = math.huge, -math.huge
	for _, f in frames do
		if string.match(f.Name, "^Ghost%d") then
			gz = math.min(gz, f.ZIndex)
		elseif string.match(f.Name, "^Piece%d") then
			pz = math.max(pz, f.ZIndex)
		end
	end
	expect(gz > pz, ("%s: 「갈 곳」 네모(ZIndex %s)가 말(ZIndex %s) 위"):format(code, tostring(gz), tostring(pz)))
	-- 끝까지: 내 차례면 누른다 · 아니면 기다린다(B는 시간이 넘어 컴퓨터가 대신 · 컴퓨터는 제 차례에)
	local myThrows, myMoves, ghostPress, chipPress = 0, 0, 0, 0
	local sawCatch = false
	local checks = 0
	for step = 1, 30000 do
		if t.phase ~= "play" then
			break
		end
		tick(0.25)
		if t.phase ~= "play" then
			break
		end
		local seat = Yut.current(t.st)
		if t.seats[seat].uid == 1 and not t.st.seats[seat].bot then
			local thr = btn("Do_yutThrow")
			if t.st.phase == "throw" and thr.button.enabled then
				press(thr, code .. ": 「윷 던지기」")
				myThrows += 1
			elseif t.st.phase == "move" then
				-- 보이는 갈 곳을 누른다(없으면 다른 나온 윷을 고른다)
				local g = nil
				for i = 1, 6 do
					local f = byName("Ghost" .. i)
					if f and shown(f) then
						g = f
						break
					end
				end
				if g then
					local n0 = t.ev.n
					INFO[g].press()
					if t.ev.n == n0 + 1 and t.ev.kind == "move" then
						myMoves += 1
						ghostPress += 1
						if t.ev.catch and #t.ev.catch > 0 then
							sawCatch = true
						end
					end
				else
					-- (고른 윷으로는 갈 곳이 없다 — 다음 나온 윷을 고른다: 차례로 하나씩)
					local nChips = math.min(#t.st.results, D.look.chip.max)
					if nChips > 0 then
						chipPress += 1
						local c = btn("Do_yutChip" .. ((chipPress - 1) % nChips + 1))
						if c and shown(c.frame) and c.button.enabled then
							c.click()
						end
					end
				end
			end
		end
		if step % 60 == 0 and checks < 12 then
			checks += 1
			fits(("%s 두는 중 %d"):format(code, checks))
			inside(("%s 두는 중 %d"):format(code, checks), w, h, body)
		end
	end
	eq(t.phase, "end", code .. ": 판이 끝난다")
	expect(myThrows > 0 and myMoves > 0, ("%s: 창의 단추로 던지고(%d) 옮겼다(%d)"):format(code, myThrows, myMoves))
	eq(nButtons(), nFrames, code .. ": 두는 동안 단추를 다시 짓지 않는다(누른 것이 사라지지 않게)")
	tick(0.25)
	-- 끝난 판: 등수 · 이긴 판
	expect(hasText(Format.fill(W.rank, { n = 1 })) and hasText(Format.fill(W.rank, { n = 3 })), code .. ": 자리마다 등수")
	local mySeat = seatOf(t, 1)
	expect(hasText(Format.fill(W.countWin, { n = A.acct.yut.w })), ("%s: 「이긴 판 %d」"):format(code, A.acct.yut.w))
	expect(t.wins[mySeat] == A.acct.yut.w, code .. ": 이긴 판 수 = 계정의 수")
	fits(code .. " 끝난 판")
	inside(code .. " 끝난 판", w, h, body)
	-- 「· 」로 이은 맨 위 줄은 앞뒤가 그대로 번역된다(그려 보니 영문이 「Table closes in Narae wins! · 13s」였다 — {sec}가 글 자리라 앞 글까지 잡았다 → lang NUMSLOT에 sec)
	if code ~= "ko" then
		for _, pair in { { Format.fill(W.winner, { name = "Narae" }), Format.fill(W.closeIn, { sec = 13 }) }, { Format.fill(W.turnOf, { name = "Narae" }), Format.fill(W.left, { sec = 9 }) }, { W.turnMe, Format.fill(W.left, { sec = 12 }) } } do
			eq(Lang.t(pair[1] .. " · " .. pair[2]), Lang.t(pair[1]) .. " · " .. Lang.t(pair[2]), code .. ": 이은 줄의 번역 「" .. pair[1] .. " · " .. pair[2] .. "」")
		end
	end
	-- 닫힘 → 목록
	tick(D.endStay + 0.5)
	expect(YG.at[1] == nil, code .. ": 판이 닫혔다")
	expect(shown(byName("Lobby")) and not shown(byName("Game")), code .. ": 닫히면 다시 목록")
	-- 「판 만들기」 → 방장의 단추 → 혼자서는 「시작」이 꺼져 있다 → 컴퓨터 넣기 → 시작 → 「판에서 나가기」
	press(btn("Do_yutMake"), code .. ": 「판 만들기」")
	expect(shown(btn("Do_yutStart").frame) and not btn("Do_yutStart").button.enabled, code .. ": 혼자면 「시작」이 꺼져 있다")
	expect(hasText(W.needMore), code .. ": 「두 자리 이상이면 …」")
	press(btn("Do_yutBot"), code .. ": 「컴퓨터 넣기」")
	fits(code .. " 방장")
	inside(code .. " 방장", w, h, body)
	press(btn("Do_yutStart"), code .. ": 「시작」")
	expect(YG.tables[YG.at[1]].phase == "play", code .. ": 컴퓨터와 시작")
	for _ = 1, 400 do
		tick(0.25)
		local t2 = YG.tables[YG.at[1]]
		if t2.phase == "play" and t2.st.phase == "throw" and t2.seats[Yut.current(t2.st)].uid == 1 then
			press(btn("Do_yutThrow"), code .. ": 컴퓨터와 — 던지기")
			break
		end
	end
	press(btn("Do_yutLeave"), code .. ": 「판에서 나가기」")
	expect(YG.at[1] == nil and shown(byName("Lobby")), code .. ": 나가면 목록")
	view.destroy()
	eq(next(bound), nil, code .. ": 창을 닫으면 매 장의 일을 푼다")
	-- 창이 닫혀 있을 때 내 판이 시작되면 창이 열린다
	on(A, "make")
	on(A, "bot")
	on(A, "start")
	expect(#opened == 1 and opened[1] == "yut", code .. ": 창이 닫혀 있어도 내 판이 시작되면 창을 연다")
	expect(YW.last and YW.last.phase == "play", code .. ": 받은 판을 둔다(창을 열면 그것부터)")
end
eq(next(noPart), nil, "없는 그림 조각을 쓰지 않는다 — " .. tostring(next(noPart)))
Lang.set("ko")
pixelText.SetTranslator(nil)
toClient = nil
