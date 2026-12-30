-- 「달의 계승자」 — 윷놀이의 판(server/lune/modules/yutGame.luau)과 창(client/lune/ui/yutWindow.luau)(2026-12-07 S670 사용자 "윷놀이 룰로").
--  ① 판 만들기 · 앉기 · 자리(꽉 참 · 이미 앉음 · 판의 수) · 방장이 일어나면 다음 사람 · 모두 일어나면 판이 없어진다
--  ② 방장(컴퓨터 넣기 · 빼기 · 시작 — 두 자리부터)
--  ③ 차례(남의 차례에는 못 둔다 · 없는 말 · 엉뚱한 요청 · 시간이 넘으면 컴퓨터가 대신)
--  ④ 끝까지(사람 둘 = 센다 · 이긴 판 · 칭호 · 결과를 보여 준 뒤 닫는다)
--  ⑤ 판 도중에 나감(컴퓨터가 이어서 · 그 사람은 세지 않는다 · 사람이 다 나가면 판을 닫는다)
--  ⑥ 혼자 + 컴퓨터 = 세지 않는다
--  (창 = 시험 360 — 진짜 화면에서 · 「달의 힘」 = 시험 359: 2026-12-30 S920)
local Yut = req("ReplicatedStorage/shared/lune/sim/yut")
local D = Yut.D
local W = D.words
local YG = req("ServerScriptService/server/lune/modules/yutGame")

local now = 0
local seed = 7
local function rnd()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local fired, titled, saved, sess = {}, {}, {}, {}
local function person(uid, name)
	local s = { player = { UserId = uid, Name = "user" .. uid }, name = name, hero = { class = "riven" }, acct = { yut = { w = 0, p = 0 } } }
	sess[uid] = s
	return s
end
local deps = {
	session = function(uid) return sess[uid] end,
	fire = function(name, player, v)
		table.insert(fired, { name = name, uid = player.UserId, v = v })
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
