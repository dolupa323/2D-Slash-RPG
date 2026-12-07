-- 「달의 계승자」 — 윷놀이의 규칙(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로")
--  보는 것:
--   ① 자료: 29밭 · 네 길 · 칭호
--   ② 윷가락: 도 · 개 · 걸 · 윷 · 모 · 빽도의 꼴과 셈(가락마다 반반)
--   ③ 길: 모 · 뒷모 · 방에 「서야」 꺾는다 · 지나치면 그대로 · 참먹이에 닿거나 지나면 난다 · 빽도(도 자리 → 참먹이 → 다음에 난다)
--   ④ 업기 · 잡기(업힌 말도 모두 처음으로 · 한 번 더)
--   ⑤ 차례: 윷 · 모는 한 번 더 · 모아 둔 윷은 아무 차례로 · 판에 말이 없을 때의 빽도는 버린다 · [도, 빽도]면 도로 낸 말을 빽도로 옮길 수 있다
--   ⑥ 이기기 · 등수 ⑦ 컴퓨터(잡기를 먼저 · 컴퓨터끼리 1,000판이 모두 끝난다)
local Yut = req("ReplicatedStorage/shared/lune/sim/yut")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local D = Yut.D

local function seq(list)
	local i = 0
	return function()
		i += 1
		return list[(i - 1) % #list + 1]
	end
end
local function game(n)
	local seats = {}
	for i = 1, n do
		seats[i] = { id = i, name = "사람" .. i, bot = false, cls = "axion" }
	end
	local st = Yut.new(seats, seq({ 0.99 }))
	st.order = {}
	for i = 1, n do
		st.order[i] = i
	end
	return st
end
local function put(st, seat, k, route, idx)
	local p = st.pieces[seat][k]
	p.at, p.route, p.idx, p.goal = "board", route, idx, false
end
local function spotOf(st, seat, k)
	local p = st.pieces[seat][k]
	return if p.at == "board" then Yut.spotOf(p.route, p.idx) else p.at
end

-- ① 자료
do
	eq(#D.spots, 29, "판은 29밭(문화체육관광부)")
	eq(D.pieces, 4, "한 사람 말 넷")
	local seen = {}
	for _, r in Yut.ROUTES do
		for _, s in r do
			seen[s] = true
		end
	end
	local n = 0
	for s = 0, 28 do
		if seen[s] then
			n += 1
		end
	end
	eq(n, 29, "네 길이 29밭을 모두 지난다")
	eq(#Yut.ROUTES[1], 20, "바깥 한 바퀴 = 20밭(참먹이에서 참먹이까지)")
	-- 칭호 둘은 게임에 내놓았을 때만 칭호 목록에(D.live — 2026-12-07 S671 사용자 「지금은 게임에 넣지마」 → false)
	for _, t in D.titles do
		if D.live then
			expect(Titles.def(t.id) ~= nil, "칭호 " .. t.id .. "이 있다")
		else
			expect(Titles.def(t.id) == nil, "내놓기 전이라 칭호 " .. t.id .. "는 목록에 없다")
		end
	end
end

-- ② 윷가락
do
	local function r(list)
		local _, res = Yut.roll(seq(list))
		return res
	end
	-- rng() < flat(0.5) = 평평한 면이 위
	eq(r({ 0.9, 0.9, 0.9, 0.9 }), 5, "넷 다 엎어지면 모")
	eq(r({ 0.1, 0.1, 0.1, 0.1 }), 4, "넷 다 젖혀지면 윷")
	eq(r({ 0.9, 0.1, 0.9, 0.9 }), 1, "하나 = 도")
	eq(r({ 0.1, 0.9, 0.9, 0.9 }), Yut.BACKDO, "표시한 가락 하나만 = 빽도")
	eq(r({ 0.1, 0.1, 0.9, 0.9 }), 2, "둘 = 개")
	eq(r({ 0.1, 0.1, 0.1, 0.9 }), 3, "셋 = 걸")
	local rng = Random.new(7)
	local count = {}
	local N = 32000
	for _ = 1, N do
		local _, res = Yut.roll(function()
			return rng:NextNumber()
		end)
		count[res] = (count[res] or 0) + 1
	end
	local want = { [Yut.BACKDO] = 1, [1] = 3, [2] = 6, [3] = 4, [4] = 1, [5] = 1 }
	for res, w in want do
		local got = (count[res] or 0) / N
		expect(math.abs(got - w / 16) < 0.012, ("%s의 셈 %.3f ≈ %.3f"):format(Yut.nameOf(res), got, w / 16))
	end
	local ch = Yut.chance()
	local sum = 0
	for _, v in ch do
		sum += v
	end
	expect(math.abs(sum - 1) < 1e-9, "셈의 합 = 1")
end

-- ③ 길
do
	local st = game(2)
	local p = st.pieces[1][1]
	local function go(res)
		local r2, i2, path, done = Yut.step(p, res)
		if done then
			p.at = "done"
		else
			p.at, p.route, p.idx = "board", r2, i2
			p.goal = res == Yut.BACKDO and i2 == 0
		end
		return path, done
	end
	-- 집에서 모 → 모(5)에 선다 → 안길(2)
	go(5)
	eq(Yut.spotOf(p.route, p.idx), 5, "집에서 모 = 모 자리")
	eq(p.route, 2, "모에 서면 안길로 꺾는다")
	local path = go(1)
	eq(path[1], 20, "모에서 도 = 모도")
	go(2)
	eq(Yut.spotOf(p.route, p.idx), 22, "모도에서 개 = 방")
	eq(p.route, 4, "방에 서면 참먹이 쪽")
	go(1)
	eq(Yut.spotOf(p.route, p.idx), 27, "방에서 도 = 참먹이 쪽(사려)")
	local _, done = go(2)
	expect(done, "사려에서 개 = 참먹이에 닿아 난다")
	-- 모를 지나치면 그대로 바깥
	p.at, p.route, p.idx = "board", 1, 3
	go(3)
	eq(Yut.spotOf(p.route, p.idx), 6, "걸 자리에서 걸 = 모를 지나 뒷도(바깥 그대로)")
	-- 뒷모에 서면 꺾고 · 방을 지나치면 찌모 쪽(2의 길) / 뒷모 쪽 안길은 방을 지나 참먹이로
	p.route, p.idx = 1, 9
	go(1)
	eq(p.route, 3, "뒷모에 서면 안길(3)")
	go(1)
	eq(Yut.spotOf(p.route, p.idx), 25, "뒷모에서 도 = 뒷모도")
	go(3)
	eq(Yut.spotOf(p.route, p.idx), 27, "뒷모도에서 걸 = 방을 지나 사려")
	p.route, p.idx = 2, 7 -- 모개(21)
	go(2)
	eq(Yut.spotOf(p.route, p.idx), 23, "모개에서 개 = 방을 지나 속윷(찌모 쪽)")
	go(2)
	eq(Yut.spotOf(p.route, p.idx), 15, "속윷에서 개 = 찌모")
	eq(p.route, 2, "찌모 뒤의 바깥은 들어온 길 그대로")
	go(Yut.BACKDO)
	eq(Yut.spotOf(p.route, p.idx), 24, "찌모에서 빽도 = 들어온 길로 한 칸(속모)")
	-- 바깥으로 찌모에서
	p.route, p.idx = 1, 15
	go(Yut.BACKDO)
	eq(Yut.spotOf(p.route, p.idx), 14, "바깥으로 온 찌모에서 빽도 = 찌윷")
	-- 빽도: 모도 → 모(5)에 서면 안길 · 방 다음 칸에서 빽도 → 방에 섰으니 참먹이 쪽
	p.route, p.idx = 2, 6
	go(Yut.BACKDO)
	eq(Yut.spotOf(p.route, p.idx), 5, "모도에서 빽도 = 모")
	eq(p.route, 2, "빽도로 모에 서도 꺾는다")
	p.route, p.idx = 2, 9 -- 속윷(23)
	go(Yut.BACKDO)
	eq(Yut.spotOf(p.route, p.idx), 22, "속윷에서 빽도 = 방")
	go(1)
	eq(Yut.spotOf(p.route, p.idx), 27, "빽도로 방에 서도 참먹이 쪽으로 꺾는다")
	-- 도 자리에서 빽도 = 참먹이에 선다 → 다음에 무엇이 나와도 난다
	p.at, p.route, p.idx, p.goal = "board", 1, 1, false
	go(Yut.BACKDO)
	eq(Yut.spotOf(p.route, p.idx), 0, "도에서 빽도 = 참먹이")
	expect(p.goal, "참먹이에 섰다")
	local _, d2 = go(1)
	expect(d2, "참먹이에 선 말은 도로도 난다")
	-- 끝 밭에서 남는 칸은 버린다
	p.at, p.route, p.idx = "board", 1, 19
	local _, d3 = go(5)
	expect(d3, "날윷에서 모 = 난다(남는 칸은 버린다)")
end

-- ④ 업기 · 잡기
do
	local st = game(2)
	put(st, 1, 1, 1, 2)
	put(st, 1, 2, 1, 2) -- 개 자리에 둘(업힘)
	put(st, 2, 1, 1, 5)
	put(st, 2, 2, 1, 5) -- 남의 둘이 모 자리에
	st.phase, st.results, st.throws = "move", { 3 }, 0
	local moves = Yut.moves(st, 1, 1)
	local found
	for _, m in moves do
		if m.from == 2 then
			found = m
		end
	end
	expect(found ~= nil and #found.ks == 2, "업힌 둘은 한 수로 함께 간다")
	eq(found.to, 5, "개 자리에서 걸 = 모")
	eq(#found.catch, 1, "모 자리의 남의 말을 잡는다")
	local ev = Yut.move(st, 1, 2)
	expect(ev ~= nil and ev.again, "잡으면 한 번 더")
	eq(ev.catch[1].n, 2, "업힌 남의 말 둘이 함께 잡혔다")
	eq(st.pieces[2][1].at, "home", "잡힌 말은 처음으로")
	eq(st.pieces[2][2].at, "home", "업혀 있던 말도 처음으로")
	eq(st.phase, "throw", "한 번 더 던진다")
	eq(Yut.current(st), 1, "차례는 그대로")
	eq(spotOf(st, 1, 1), 5, "잡은 말은 모에")
	eq(st.pieces[1][1].route, 2, "모에 섰으니 안길")
	-- 제 말 위에 서면 업는다
	local st2 = game(2)
	put(st2, 1, 1, 1, 4)
	st2.phase, st2.results, st2.throws = "move", { 4 }, 0
	local ev2 = Yut.move(st2, 1, "new")
	expect(ev2 ~= nil, "새 말을 윷으로 낸다")
	eq(spotOf(st2, 1, 2), 4, "새 말 = 윷 자리")
	local st3 = st2
	eq(#Yut.stacks(st3, 1)[4], 2, "윷 자리에 제 말 둘 = 업혔다")
	-- 나기: 업힌 둘이 함께 난다
	local st4 = game(2)
	put(st4, 1, 1, 1, 18)
	put(st4, 1, 2, 1, 18)
	st4.phase, st4.results, st4.throws = "move", { 2 }, 0
	local ev4 = Yut.move(st4, 1, 18)
	eq(ev4.out, 2, "업힌 둘이 함께 난다")
	eq(Yut.doneCount(st4, 1), 2, "난 말 둘")
end

-- ⑤ 차례
do
	local st = game(2)
	local ev = Yut.throw(st, { true, true, true, true }, 4)
	expect(ev.again and st.phase == "throw" and st.throws == 1, "윷 = 한 번 더 던진다")
	Yut.throw(st, { false, false, false, false }, 5)
	expect(st.phase == "throw" and st.throws == 1, "모 = 또 한 번 더")
	Yut.throw(st, { false, true, false, false }, 1)
	eq(st.phase, "move", "도에서 던지기가 끝나 옮긴다")
	eq(#st.results, 3, "나온 윷 셋(윷 · 모 · 도)을 모아 둔다")
	-- 아무 차례로: 도부터 쓴다
	local e1 = Yut.move(st, 3, "new")
	expect(e1 ~= nil and e1.result == 1, "모아 둔 윷 가운데 도를 먼저 쓴다")
	eq(spotOf(st, 1, 1), 1, "도 = 도 자리")
	Yut.move(st, 2, 1) -- 모(5): 도 자리 → 모도? 1 + 5 = 6(뒷도) — 모를 지나쳤다
	eq(spotOf(st, 1, 1), 6, "도 자리에서 모 = 뒷도(모를 지나쳤다)")
	Yut.move(st, 1, 6) -- 윷: 뒷도 → 뒷모(10)
	eq(spotOf(st, 1, 1), 10, "뒷도에서 윷 = 뒷모")
	eq(Yut.current(st), 2, "다 쓰면 다음 사람")
	eq(st.phase, "throw", "다음 사람이 던진다")
	-- 판에 말이 없을 때의 빽도 = 버리고 다음 차례
	local ev2 = Yut.throw(st, { true, false, false, false }, Yut.BACKDO)
	expect(ev2.passed and #ev2.lost == 1, "판에 말이 없어 빽도를 버린다")
	eq(Yut.current(st), 1, "차례가 넘어간다")
	-- [모, 빽도]: 모로 낸 말을 빽도로 옮길 수 있다(버리지 않는다)
	local st3 = game(2)
	Yut.throw(st3, { false, false, false, false }, 5)
	Yut.throw(st3, { true, false, false, false }, Yut.BACKDO)
	eq(st3.phase, "move", "[모, 빽도] = 옮긴다")
	eq(#st3.results, 2, "빽도를 버리지 않았다")
	eq(#Yut.moves(st3, 1, 2), 0, "빽도는 아직 둘 곳이 없다")
	Yut.move(st3, 1, "new")
	eq(st3.phase, "move", "모로 낸 뒤 빽도가 남았다")
	Yut.move(st3, 1, 5)
	eq(spotOf(st3, 1, 1), 4, "모 자리에서 빽도 = 윷 자리")
	eq(Yut.current(st3), 2, "다 썼다 = 다음 사람")
	-- 판에 제 말이 있으면 빽도는 남는다 · 마지막 빽도를 쓸 곳이 없으면 버린다
	local st4 = game(2)
	st4.pieces[1][1].at = "done"
	Yut.throw(st4, { true, false, false, false }, Yut.BACKDO)
	eq(Yut.current(st4), 2, "판에 말이 없으면(난 말뿐) 빽도를 버린다")
	-- 엉뚱한 수는 받지 않는다
	local st5 = game(2)
	expect(Yut.move(st5, 1, "new") == nil, "던지기 전에는 옮기지 못한다")
	Yut.throw(st5, { false, true, false, false }, 1)
	expect(Yut.move(st5, 1, 7) == nil, "없는 말은 옮기지 못한다")
	expect(Yut.throw(st5, { false, false, false, false }, 5) == nil, "옮길 차례에 던지지 못한다")
end

-- ⑥ 이기기 · 등수
do
	local st = game(3)
	for k = 1, 3 do
		st.pieces[2][k].at = "done"
	end
	put(st, 2, 4, 1, 19)
	st.pieces[1][1].at = "done"
	put(st, 1, 2, 1, 10)
	st.turn = 2
	st.phase, st.results, st.throws = "move", { 1 }, 0
	local ev = Yut.move(st, 1, 19)
	expect(ev.win, "네 말이 다 나면 이긴다")
	eq(st.winner, 2, "이긴 자리")
	eq(st.phase, "end", "판이 끝난다")
	eq(st.ranks[1], 2, "1등 = 이긴 사람")
	eq(st.ranks[2], 1, "2등 = 난 말이 많은 사람")
	eq(st.ranks[3], 3, "3등")
end

-- ⑦ 컴퓨터
do
	local st = game(2)
	put(st, 1, 1, 1, 3)
	put(st, 2, 1, 1, 6)
	put(st, 1, 2, 1, 12)
	st.phase, st.results, st.throws = "move", { 2, 3 }, 0
	local ri, from = Yut.bot(st)
	eq(st.results[ri], 3, "잡을 수 있는 걸을 고른다")
	eq(from, 3, "걸 자리의 말로 뒷도의 남의 말을 잡는다")
	-- 컴퓨터끼리 1,000판
	local rng = Random.new(11)
	local function rnd()
		return rng:NextNumber()
	end
	local ended, turns, maxTurns = 0, 0, 0
	for g = 1, 1000 do
		local n = 2 + g % 3
		local seats = {}
		for i = 1, n do
			seats[i] = { id = 0, name = "컴퓨터" .. i, bot = true }
		end
		local s = Yut.new(seats, rnd)
		local guard = 0
		while s.phase ~= "end" and guard < 20000 do
			guard += 1
			if s.phase == "throw" then
				local sticks, res = Yut.roll(rnd)
				Yut.throw(s, sticks, res)
			else
				local a, b = Yut.bot(s)
				local e = Yut.move(s, a :: number, b)
				if not e then
					error("컴퓨터가 둔 수를 받지 않았다")
				end
			end
		end
		if s.phase == "end" then
			ended += 1
			turns += s.turns
			maxTurns = math.max(maxTurns, s.turns)
		end
	end
	eq(ended, 1000, "컴퓨터끼리 1,000판이 모두 끝난다")
	print(("[YUT] 컴퓨터끼리 1,000판(2 ~ 4명) — 한 판 평균 %.1f차례 · 가장 긴 판 %d차례"):format(turns / 1000, maxTurns))
end

-- ⑧ 화면에 보낼 판
do
	local st = game(2)
	put(st, 1, 1, 2, 6)
	local v = Yut.view(st)
	eq(v.pieces[1][1].spot, 20, "판의 말 = 밭 번호로 보낸다")
	eq(v.pieces[1][2].at, "home", "집의 말")
	eq(v.phase, "throw", "단계")
end
