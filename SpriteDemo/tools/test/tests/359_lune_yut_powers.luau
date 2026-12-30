-- 윷놀이 「달의 힘」(2026-12-30 S920 사용자 "윷놀이는 메이플 초능략윷놀이 참고하고 / 디자인도 참고해 말은 원래본인캐릭터 귀여운버전으로 만들어서 말로쓰고")
--  ① 자료: 윷의 힘 여덟 · 말의 힘 여덟 · 그림 조각 · 말의 장 ② 나눠 받기(사람끼리 겹치지 않게) · 쓸 수 있는 때(제 차례 · 던지기 전 · 한 차례에 하나 · 한 번씩)
--  ③ 힘 열여섯이 저마다 하는 일 ④ 뒤로 걷기 · 문 · 함정 ⑤ 서버: 남의 힘은 "?" · 엉뚱한 요청 · 시간이 넘은 사람의 힘은 쓰지 않는다 · 컴퓨터는 쓴다 ⑥ 무작위로 끝까지 400판
local Yut = req("ReplicatedStorage/shared/lune/sim/yut")
local YG = req("ServerScriptService/server/lune/modules/yutGame")
local D = Yut.D
local W = D.words
local seed = 11
local function rnd()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end

-- ① 자료
do
	local ids, names = {}, {}
	for _, kind in { "y", "h" } do
		eq(#D.powers[kind], 8, kind .. ": 여덟")
		for _, p in D.powers[kind] do
			expect(not ids[p.id] and not names[p.name], p.id .. ": 번호 · 이름이 저마다 다르다")
			ids[p.id], names[p.name] = true, true
			local a = D.art.kit.parts["pw_" .. p.id]
			expect(a ~= nil and a[3] == 22 and a[4] == 22, p.id .. ": 제 그림 22 x 22")
			expect(type(p.line) == "string" and #p.line > 0 and Yut.POWER[p.id].kind == kind, p.id .. ": 설명")
			for _, n in p.need or {} do
				expect(n == "mine" or n == "foe" or n == "spot", p.id .. ": 고를 것 " .. n)
			end
		end
	end
	for _, n in { "pw_q", "res_r1", "res_r2", "res_r3", "res_r4", "res_r5", "res_rb", "base", "aim", "aim2", "down" } do
		expect(D.art.kit.parts[n] ~= nil, "그림 조각 " .. n)
	end
	for _, n in { "gate", "bomb", "vio", "ora" } do
		for i = 0, 11 do
			expect(D.art.kit.parts[n .. "_" .. i] ~= nil, "이펙트 " .. n .. " " .. i)
		end
	end
	local T = D.art.tok
	eq(#T.order, 9, "말 = 여섯 직업 + 컴퓨터의 동무 셋")
	eq(T.n, 12, "서기 · 뛰기 · 기뻐하기 · 잡힘이 열두 장씩")
	expect(T.cols * T.cw <= 1024 and math.ceil(#T.order * 48 / T.cols) * T.ch <= 1024, "한 판에 든다")
end

local function table_(n: number)
	local seats = {}
	for i = 1, n do
		seats[i] = { id = i, name = "p" .. i, bot = false }
	end
	local st = Yut.new(seats, rnd)
	return st
end
-- 판을 정한 모습으로: 차례 = 1번 자리 · 힘 = 준 것
local function setup(y: string, h: string, n: number?)
	local st = table_(n or 2)
	st.order = { 1, 2 }
	if (n or 2) > 2 then
		st.order = { 1, 2, 3 }
	end
	st.turn, st.powers[1].y, st.powers[1].h = 1, y, h
	return st
end
local function put(st, seat, k, route, idx)
	local p = st.pieces[seat][k]
	p.at, p.route, p.idx, p.goal = "board", route, idx, false
	return Yut.spotOf(route, idx)
end
local function at(st, seat, k)
	local p = st.pieces[seat][k]
	return if p.at == "board" then Yut.spotOf(p.route, p.idx) else p.at
end

-- ② 나눠 받기 · 때
for _ = 1, 60 do
	local st = table_(4)
	local y, h = {}, {}
	for s = 1, 4 do
		local p = st.powers[s]
		expect(p.y and p.h and not y[p.y] and not h[p.h], "네 사람의 힘이 겹치지 않는다")
		y[p.y], h[p.h] = true, true
	end
end
do
	local st = setup("gold", "shake")
	put(st, 2, 1, 1, 3)
	expect(Yut.canPower(st, 1, "gold") and Yut.canPower(st, 1, "shake"), "제 차례 · 던지기 전 = 쓸 수 있다")
	expect(not Yut.canPower(st, 2, st.powers[2].y), "남의 차례에는 못 쓴다")
	expect(not Yut.canPower(st, 1, "geol"), "받지 않은 힘은 못 쓴다")
	expect(Yut.power(st, 1, "gold", {}, rnd) ~= nil, "쓴다")
	expect(not Yut.canPower(st, 1, "shake"), "한 차례에 하나만")
	local sticks, r = Yut.roll(rnd, st.mod)
	expect(r == 4 and sticks[1] and sticks[2] and sticks[3] and sticks[4], "「금빛 윷」 = 꼭 윷(가락 넷이 모두 엎어진다)")
	Yut.throw(st, sticks, r)
	eq(st.phase, "throw", "윷은 한 번 더")
	expect(st.mod.force == nil, "꼭 나오는 것은 첫 던지기에만")
	expect(not Yut.canPower(st, 1, "shake"), "던진 뒤에는 못 쓴다")
	st.phase, st.throws = "move", 0
	Yut.nextTurn(st)
	Yut.nextTurn(st)
	expect(not Yut.canPower(st, 1, "gold") and Yut.canPower(st, 1, "shake"), "다음 차례: 쓴 힘은 없고 남은 힘은 있다")
end

-- ③ 윷의 힘
do
	local st = setup("dogae", "shake")
	local ev = Yut.power(st, 1, "dogae", {}, rnd)
	expect(ev and st.phase == "move" and #st.results == 2 and st.results[1] == 1 and st.results[2] == 2 and st.throws == 0, "「도개의 걸음」 = 던지지 않고 도 · 개")
	st = setup("geol", "shake")
	Yut.power(st, 1, "geol", {}, rnd)
	eq(select(2, Yut.roll(rnd, st.mod)), 3, "「걸 약속」 = 걸")
	st = setup("backdo", "shake")
	expect(not Yut.canPower(st, 1, "backdo"), "「뒷걸음」 = 뒤로 갈 말이 없으면 못 쓴다")
	put(st, 1, 1, 1, 1)
	expect(Yut.power(st, 1, "backdo", {}, rnd) ~= nil and select(2, Yut.roll(rnd, st.mod)) == Yut.BACKDO, "「뒷걸음」 = 빽도")
	st = setup("twice", "shake")
	Yut.power(st, 1, "twice", {}, rnd)
	local ev2 = Yut.throw(st, { false, true, true, false }, 2)
	expect(#st.results == 2 and st.results[1] == 2 and st.results[2] == 2 and ev2.double == true, "「두 번 걷기」 = 개 둘")
	st = setup("domo", "shake")
	Yut.power(st, 1, "domo", {}, rnd)
	local saw = {}
	for _ = 1, 60 do
		saw[select(2, Yut.roll(rnd, st.mod))] = true
	end
	expect(saw[1] and saw[5] and not saw[2] and not saw[3] and not saw[4] and not saw[-1], "「모 아니면 도」 = 도와 모만")
	st = setup("save", "shake")
	Yut.power(st, 1, "save", {}, rnd)
	local e3 = Yut.throw(st, { false, true, true, true }, 3)
	expect(e3.saved and e3.passed and Yut.current(st) == 2 and st.saved[1][1] == 3, "「아껴 두기」 = 걸을 미루고 차례를 넘긴다")
	Yut.nextTurn(st)
	expect(st.results[1] == 3 and st.phase == "throw" and st.saved[1] == nil, "다음 제 차례에 그 걸이 와 있다")
	Yut.throw(st, { false, true, false, false }, 1)
	expect(#st.results == 2 and st.phase == "move", "새로 던진 도와 함께 쓴다")
	st = setup("walkback", "shake")
	put(st, 1, 1, 1, 7)
	Yut.power(st, 1, "walkback", {}, rnd)
	Yut.throw(st, { false, true, true, true }, 3)
	eq(st.results[1], -3, "「거꾸로 걷기」 = 걸이 뒤로 3칸")
	eq(Yut.nameOf(-3), W.backs[2], "이름 = 「뒤로 3칸」")
	local mv = Yut.move(st, 1, 7)
	expect(mv and at(st, 1, 1) == 4 and #mv.path == 3, "7밭의 말이 4밭으로(지나온 밭 셋)")
	-- 참먹이를 지나쳐 뒤로 가지는 않는다
	st = setup("walkback", "shake")
	put(st, 1, 1, 1, 2)
	st.results, st.phase, st.throws, st.fresh = { -5 }, "move", 0, false
	Yut.move(st, 1, 2)
	expect(at(st, 1, 1) == 0 and st.pieces[1][1].goal, "뒤로 5칸이어도 참먹이까지만 — 다음에 무엇이 나와도 난다")
end

-- ③ 말의 힘
do
	local st = setup("gold", "sendhome")
	expect(not Yut.canPower(st, 1, "sendhome"), "「집으로!」 = 상대 말이 없으면 못 쓴다")
	local s = put(st, 2, 1, 1, 8)
	put(st, 2, 2, 1, 8)
	expect(Yut.power(st, 1, "sendhome", { foe = 2, at = 3 }, rnd) == nil and not st.powers[1].hUsed, "없는 밭을 고르면 쓰이지 않는다")
	expect(Yut.power(st, 1, "sendhome", { foe = 1, at = s }, rnd) == nil, "내 말은 고를 수 없다")
	local ev = Yut.power(st, 1, "sendhome", { foe = 2, at = s }, rnd)
	expect(ev and ev.n == 2 and at(st, 2, 1) == "home" and at(st, 2, 2) == "home" and st.phase == "throw" and st.throws == 1, "업힌 말까지 처음으로 · 그 뒤에 윷을 던진다")
	st = setup("gold", "carry")
	put(st, 1, 1, 1, 6)
	expect(Yut.power(st, 1, "carry", { mine = 6 }, rnd) ~= nil, "「업어 주기」")
	expect(at(st, 1, 2) == 6 and st.pieces[1][2].route == st.pieces[1][1].route, "기다리던 말이 그 말과 같은 밭 · 같은 길")
	st = setup("gold", "swap")
	put(st, 1, 1, 1, 2)
	put(st, 2, 1, 1, 17)
	expect(Yut.power(st, 1, "swap", { mine = 2, foe = 2, at = 17 }, rnd) ~= nil and at(st, 1, 1) == 17 and at(st, 2, 1) == 2, "「자리 바꾸기」")
	for _ = 1, 40 do
		st = setup("gold", "pull")
		put(st, 1, 1, 1, 6)
		put(st, 2, 1, 1, 16)
		local e = Yut.power(st, 1, "pull", { mine = 6, foe = 2, at = 16 }, rnd)
		expect(e and e.to >= 7 and e.to <= 9 and at(st, 2, 1) == e.to, "「내 앞으로」 = 1 ~ 3칸 앞")
	end
	st = setup("gold", "close")
	put(st, 1, 1, 1, 1)
	put(st, 2, 1, 1, 13)
	expect(Yut.power(st, 1, "close", { mine = 1, foe = 2, at = 13 }, rnd) ~= nil and at(st, 1, 1) == 12, "「바짝 뒤로」 = 상대 말의 한 칸 뒤")
	st = setup("gold", "close", 3)
	put(st, 1, 1, 1, 1)
	put(st, 2, 1, 1, 13)
	put(st, 3, 1, 1, 12)
	local tar = Yut.targets(st, 1, "close", 1)
	expect(tar and #tar.foe == 1 and tar.foe[1].spot == 12, "그 뒤에 남의 말이 있으면 고를 수 없다")
	for _ = 1, 40 do
		st = setup("gold", "shake", 3)
		put(st, 1, 1, 1, 1)
		put(st, 1, 2, 1, 1)
		put(st, 2, 1, 1, 13)
		put(st, 3, 1, 2, 8)
		st.marks[9] = { kind = "bomb", seat = 2 }
		local e = Yut.power(st, 1, "shake", {}, rnd)
		local a, b, c = at(st, 1, 1), at(st, 2, 1), at(st, 3, 1)
		expect(e and a == at(st, 1, 2) and a ~= b and b ~= c and a ~= c and a ~= 0 and b ~= 0 and c ~= 0 and a ~= 9 and b ~= 9 and c ~= 9, "「말판 흔들기」 = 저마다 다른 빈 밭(업은 말은 함께)")
		for s1 = 1, 3 do
			for _, p in st.pieces[s1] do
				if p.at == "board" then
					local r2, i2 = Yut.settle(p.route, Yut.spotOf(p.route, p.idx))
					expect(r2 == p.route and i2 == p.idx, "흩어진 말의 길이 그 밭에 맞다")
				end
			end
		end
	end
end

-- ④ 문 · 함정
do
	local st = setup("gold", "gate")
	put(st, 2, 1, 1, 4)
	expect(Yut.power(st, 1, "gate", { spot = 4 }, rnd) == nil and Yut.power(st, 1, "gate", { spot = 0 }, rnd) == nil and Yut.power(st, 1, "gate", { spot = 29 }, rnd) == nil and Yut.power(st, 1, "gate", { spot = 2.5 }, rnd) == nil, "말이 있는 밭 · 참먹이 · 없는 밭에는 놓지 못한다")
	expect(Yut.power(st, 1, "gate", { spot = 2 }, rnd) ~= nil and st.marks[2].kind == "gate", "빈 밭에 문을 놓는다")
	Yut.throw(st, { false, true, true, false }, 2)
	local ev = Yut.move(st, 1, "new")
	expect(ev.mark == "gate" and ev.out == 1 and at(st, 1, 1) == "done" and st.marks[2] == nil, "새 말이 개로 그 밭에 서면 바로 난다 · 문은 사라진다")
	st = setup("gold", "bomb")
	st.marks[3] = { kind = "bomb", seat = 2 }
	put(st, 1, 1, 1, 1)
	put(st, 1, 2, 1, 1)
	st.results, st.phase, st.throws, st.fresh = { 2 }, "move", 0, false
	ev = Yut.move(st, 1, 1)
	expect(ev.mark == "bomb" and at(st, 1, 1) == "home" and at(st, 1, 2) == "home" and st.marks[3] == nil, "함정에 서면 업힌 말까지 처음으로")
	st = setup("gold", "bomb")
	st.marks[3] = { kind = "bomb", seat = 2 }
	put(st, 1, 1, 1, 1)
	st.results, st.phase, st.throws, st.fresh = { 3 }, "move", 0, false
	Yut.move(st, 1, 1)
	expect(at(st, 1, 1) == 4 and st.marks[3] ~= nil, "지나치기만 하면 아무 일도 없다")
	-- 문으로 마지막 말이 나면 이긴다
	st = setup("gold", "gate")
	for k = 2, 4 do
		st.pieces[1][k].at = "done"
	end
	st.marks[1] = { kind = "gate", seat = 2 }
	st.results, st.phase, st.throws, st.fresh = { 1 }, "move", 0, false
	ev = Yut.move(st, 1, "new")
	expect(ev.win and st.phase == "end" and st.winner == 1, "마지막 말이 문으로 나면 이긴다")
end

-- ⑤ 서버
do
	local now, sess, last = 0, {}, {}
	local deps = {
		session = function(uid) return sess[uid] end,
		fire = function(name, player, v) last[player.UserId] = v end,
		saveSoon = function() end,
		title = function() end,
		clock = function() return now end,
		rng = rnd,
	}
	local function person(uid, name)
		local s = { player = { UserId = uid, Name = "user" .. uid }, name = name, hero = { class = "riven" }, acct = { yut = { w = 0, p = 0 } } }
		sess[uid] = s
		return s
	end
	table.clear(YG.tables)
	table.clear(YG.at)
	local A, B2 = person(1, "Garam"), person(2, "Narae")
	YG.on(A, "make", nil, nil, deps)
	YG.on(B2, "join", YG.at[1], nil, deps)
	YG.on(A, "start", nil, nil, deps)
	local t = YG.tables[YG.at[1]]
	for uid = 1, 2 do
		local v = last[uid]
		for i, s in t.seats do
			local p = v.st.powers[i]
			if s.uid == uid then
				expect(p.y == t.st.powers[i].y and p.h == t.st.powers[i].h, "제 힘은 보인다")
			else
				expect(p.y == "?" and p.h == "?", "남이 아직 쓰지 않은 힘은 ?로만 보낸다")
			end
		end
	end
	local seat = Yut.current(t.st)
	local who, other = sess[t.seats[seat].uid], sess[t.seats[3 - seat].uid]
	t.st.powers[seat].y, t.st.powers[seat].h = "geol", "bomb"
	local seq = t.seq
	local r = YG.on(other, "power", "geol", {}, deps)
	expect(not r.ok and t.seq == seq, "남의 차례에는 힘을 쓰지 못한다")
	for _, bad in { { "gold", {} }, { 5, {} }, { "bomb", {} }, { "bomb", { spot = 0 / 0 } }, { "bomb", { spot = "3" } }, { "bomb", { spot = -1 } }, { "bomb", { spot = 1e9 } }, { "bomb", "x" }, { {}, {} } } do
		local q = YG.on(who, "power", bad[1], bad[2], deps)
		expect(not q.ok and t.seq == seq and not t.st.powered, "엉뚱한 요청은 받지 않는다")
	end
	r = YG.on(who, "power", "bomb", { spot = 3 }, deps)
	expect(r.ok and t.ev.kind == "power" and t.ev.id == "bomb" and t.st.marks[3] ~= nil, "「폭죽 함정」을 놓는다")
	expect(last[other.player.UserId].st.powers[seat].h == "bomb" and last[other.player.UserId].st.powers[seat].y == "?" and last[other.player.UserId].st.marks[1].spot == 3, "쓴 힘과 함정은 상대에게도 보인다 · 남은 힘은 그대로 ?")
	expect(t.due - now > D.throwSec + D.powerShow - 0.01, "힘을 보여 주는 동안은 던지는 시간이 줄지 않는다")
	expect(not YG.on(who, "power", "geol", {}, deps).ok, "한 차례에 하나만")
	expect(YG.on(who, "throw", nil, nil, deps).ok, "그다음 윷을 던진다")
	-- 시간이 넘은 사람: 던지기 · 옮기기만 대신한다
	local used = 0
	for _ = 1, 4000 do
		if t.phase ~= "play" then break end
		now += 1
		YG.step(deps)
		if t.ev.kind == "power" and t.ev.n > 2 then used += 1 end
	end
	eq(t.phase, "end", "끝까지 간다")
	eq(used, 0, "시간이 넘은 사람의 힘을 컴퓨터가 대신 쓰지 않는다")
	expect(last[1].st.powers[1].y ~= "?" and last[1].st.powers[2].y ~= "?", "끝난 판에서는 모두 보인다")
	-- 컴퓨터는 힘을 쓴다
	local pw, games = 0, 0
	for _ = 1, 25 do
		table.clear(YG.tables)
		table.clear(YG.at)
		YG.on(A, "make", nil, nil, deps)
		for _ = 1, 3 do
			YG.on(A, "bot", nil, nil, deps)
		end
		YG.on(A, "start", nil, nil, deps)
		local q = YG.tables[YG.at[1]]
		local lastN = 0
		for _ = 1, 6000 do
			if q.phase ~= "play" then break end
			now += 0.7
			YG.step(deps)
			if q.ev.n ~= lastN then
				lastN = q.ev.n
				if q.ev.kind == "power" then
					pw += 1
					expect(q.seats[q.ev.seat].bot, "힘을 쓴 것은 컴퓨터")
				end
			end
		end
		eq(q.phase, "end", "컴퓨터 셋과의 판이 끝난다")
		games += 1
	end
	expect(pw / games > 2.5, ("컴퓨터 셋이 한 판에 힘을 %.1f번 쓴다(많아야 6번)"):format(pw / games))
	print(("[윷놀이] 컴퓨터 셋이 한 판에 힘을 %.1f번"):format(pw / games))
	table.clear(YG.tables)
	table.clear(YG.at)
end

-- ⑥ 무작위로 끝까지: 규칙이 어긋나지 않는다 · 언제나 끝난다
do
	local turns, worst, count = 0, 0, {}
	for game = 1, 400 do
		local n = 2 + game % 3
		local st = table_(n)
		local guard = 0
		while st.phase ~= "end" and guard < 6000 do
			guard += 1
			local seat = Yut.current(st)
			if st.phase == "throw" then
				local id, tar
				if rnd() < 0.5 then
					id, tar = Yut.botPower(st, rnd)
				elseif st.fresh and rnd() < 0.3 then -- 아무 힘이나 아무 데나
					local p = st.powers[seat]
					local w = if rnd() < 0.5 then p.y else p.h
					local g = Yut.canPower(st, seat, w) and Yut.targets(st, seat, w)
					if g then
						local m = g.mine[math.floor(rnd() * #g.mine) + 1]
						g = Yut.targets(st, seat, w, m)
						local f = g and g.foe[math.floor(rnd() * #g.foe) + 1]
						id, tar = w, { mine = m, foe = f and f.seat, at = f and f.spot, spot = g and g.spot[math.floor(rnd() * #g.spot) + 1] }
					end
				end
				if id then
					local ev = Yut.power(st, seat, id, tar, rnd)
					if ev then
						count[id] = (count[id] or 0) + 1
					end
				end
				if st.phase == "throw" and Yut.current(st) == seat then
					local s, r = Yut.roll(rnd, st.mod)
					Yut.throw(st, s, r)
				end
			else
				local ri, from = Yut.bot(st)
				if not ri then
					expect(false, "둘 수가 없는데 옮길 차례다")
					break
				end
				if not Yut.move(st, ri, from) then
					expect(false, "컴퓨터의 수가 안 된다")
					break
				end
			end
			-- 한 밭에 두 사람의 말이 함께 서지 않는다 · 문과 함정 위에 말이 없다
			local on = {}
			for s1, ps in st.pieces do
				for _, p in ps do
					if p.at == "board" then
						local spot = Yut.spotOf(p.route, p.idx)
						if (on[spot] or s1) ~= s1 or st.marks[spot] then
							expect(false, ("판 %d: %d밭에 두 사람의 말 · 또는 문/함정 위의 말"):format(game, spot))
						end
						on[spot] = s1
					end
				end
			end
		end
		expect(st.phase == "end", "판 " .. game .. "이 끝난다")
		turns += st.turns
		worst = math.max(worst, st.turns)
	end
	local miss = {}
	for id in Yut.POWER do
		if not count[id] then
			table.insert(miss, id)
		end
	end
	eq(#miss, 0, "열여섯 힘이 모두 쓰였다 " .. table.concat(miss, " "))
	print(("[윷놀이] 400판 · 한 판 평균 %.0f차례 · 가장 긴 판 %d차례"):format(turns / 400, worst))
end
