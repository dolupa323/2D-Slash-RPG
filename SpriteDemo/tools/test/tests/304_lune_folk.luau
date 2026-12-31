-- 「설날 대축제」의 셈과 서버(2026-12-23 S846 · 사용자 "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들")
--  ① 세 놀이의 셈: 같은 씨앗 · 같은 기록이면 언제나 같은 점수 · 잘하는 손과 서툰 손의 차이 · 아무것도 누르지 않으면 끝난다 · 엽전이 정한 폭 안 · 넘을 수 없는 자리가 없다
--  ② 서버(folkGame.luau): 열고 닫기(축제 밖 · 마을 밖) · 다시 센 점수 · 하루 2판 · 다음 날 · 짧은 판 · 가방이 찬 때 · 받지 않는 기록(빨리 감기 · 다른 판 · 이미 끝낸 판) · 칭호 · 순위 · 윷놀이
--  ③ 날짜: 12월 30일 = 첫눈 축제 · 31일 0시 = 설날 대축제 · 2월 10일 끝 · 그 뒤 나흘은 상점만
--  ④ 상점 둘: 「설날 장터」는 엽전을 낸다(눈꽃은 그대로) · 둘째 축제 전에는 사지 못한다
--  ⑤ 모두 함께 달집 · 엽전 사냥터 · 설날 주간 2배 · 「설날 여정」의 첫 장 · 저장하고 되살리기
--  ⑥ 설 연휴 선물(2월 6 ~ 9일): 빠진 날도 뒤에 받는다 · 계정에 한 번 · 공짜 보상은 교환할 수 없다
local Folk = req("ReplicatedStorage/shared/lune/sim/folk")
local Seolday = req("ReplicatedStorage/shared/lune/sim/seolday")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local More = Winter.More
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Days = req("ReplicatedStorage/shared/lune/sim/days")
local FG = req("ServerScriptService/server/lune/modules/folkGame")
local D, W, HZ = Folk.DATA, Folk.DATA.words, Folk.HZ
local YEOP, SNOW = Folk.COIN, Winter.DATA.coin.id
local DAY = 86400
local function at(y: number, m: number, d: number, h: number?): number -- 한국 시각
	return Days.at({ y, m, d }, 9) + (h or 12) * 3600
end
local GAMES = { "jegi", "kite", "tuho" } -- (널뛰기는 2026-12-30 S916에 뺐다)

-- ---------- ① 셈 ----------
local q = 777
local function r01(): number
	q = (q * 48271) % 2147483647
	return q / 2147483647
end
local function play(id: string, seed: number, skill: number, maxT: number?)
	local st = Folk.new(id, seed)
	local mem = { err = function()
		return math.floor((r01() + r01() + r01() - 1.5) / 0.75 * skill + 0.5)
	end }
	local log, late = {}, {}
	while not st.over and st.t < (maxT or 1e9) do
		local codes = Folk.pilot(st, mem)
		if id == "kite" and skill > 0 then -- (연날리기의 서툰 손 = 그만큼 늦게 누르는 손)
			table.insert(late, codes)
			codes = if #late > skill + 2 then table.remove(late, 1) else {}
		end
		for _, c in codes do
			table.insert(log, Folk.encode(st.t, c))
		end
		Folk.tick(st, codes)
	end
	return st, log
end
eq(#D.games, 3, "민속놀이 셋(널뛰기 없음)")
expect(Folk.DEF.neol == nil and not Folk.valid("neol", {}, 10) and W.how.neol == nil, "널뛰기는 어디에도 없다")
eq(Folk.unpack({ d = 5, n = { neol = 2, jegi = 1 }, f = { neol = 9 }, s = { neol = 300 } }).s.neol, nil, "널뛰기의 옛 기록은 버린다")
for _, id in GAMES do
	local def = Folk.DEF[id]
	local good, bad, n = 0, 0, 12
	for k = 1, n do
		local st, log = play(id, 9000 + k * 77, 0)
		expect(Folk.valid(id, log, st.t), id .. ": 기록이 서버의 검사를 지난다")
		local again = Folk.run(id, 9000 + k * 77, log, st.t)
		eq(Folk.score(again), Folk.score(st), id .. ": 서버가 다시 센 점수 = 화면의 점수")
		eq(again.t, st.t, id .. ": 끝난 때도 같다")
		eq(again.over, st.over, id .. ": 끝난 까닭도 같다")
		good += Folk.score(st)
		local b = play(id, 9000 + k * 77, 7)
		bad += Folk.score(b)
		for _, s in { Folk.score(st), Folk.score(b) } do
			local c = Folk.coin(id, s)
			expect(c >= def.coin.min and c <= def.coin.max, ("%s: %d점 → 엽전 %d(정한 폭 %d ~ %d)"):format(id, s, c, def.coin.min, def.coin.max))
		end
	end
	expect(good > bad, ("%s: 잘하는 손이 서툰 손보다 높다(%d > %d)"):format(id, good / n, bad / n))
	-- 아무것도 누르지 않는다: 제한 시간 안에 끝나고 · 점수가 낮다
	local idle = Folk.new(id, 5)
	while not idle.over do
		Folk.tick(idle, {})
	end
	expect(idle.t <= def.limit * HZ, id .. ": 손을 놓으면 제한 시간 안에 끝난다 — " .. tostring(idle.over))
	expect(Folk.score(idle) < good / n / 3, ("%s: 손을 놓은 점수 %d는 잘하는 손의 1/3보다 낮다"):format(id, Folk.score(idle)))
	-- 마구 누르기(여섯 셈마다): 잘하는 손보다 낮다
	local mash = Folk.new(id, 5)
	while not mash.over do
		Folk.tick(mash, if mash.t % 6 == 0 then { 3, 5 } elseif mash.t % 6 == 3 then { 4, 6 } else {})
	end
	expect(Folk.score(mash) < good / n * 0.8, ("%s: 마구 누른 점수 %d < 잘하는 손 %d의 80%%"):format(id, Folk.score(mash), good / n))
end
-- 연날리기: 막힌 자리마다 사람이 지날 틈이 있다(씨앗 40개 · 실수 없는 손이 연줄 셋을 다 쓰고 끝나는 판이 드물다)
do
	local cutAll = 0
	for k = 1, 40 do
		local st = play("kite", 31 * k, 0)
		if st.over ~= "limit" and st.t < 40 * HZ then
			cutAll += 1
		end
	end
	expect(cutAll == 0, ("연날리기: 실수 없는 손이 40초 전에 끝나는 판 %d개(씨앗 40개)"):format(cutAll))
end
-- 보이는 대로 맞는다(2026-12-30 S916 사용자 "판정이랑 보이는거 직관적이여야하고")
do
	-- 투호(2026-12-31 S927 사용자 "투호는 너무 쉽잖아  항아리가 계속 움직여야지"): 항아리는 첫 화살부터 쉬지 않고 오간다(겨눌 때 · 날아갈 때 · 다음 화살을 기다릴 때 모두) ·
	--  떼는 순간 보이던 자리(Folk.tuhoLand)에 떨어지고, 그때 항아리가 있는 자리로 점수가 된다 · 화살마다 빨라진다
	local T, stops, turns, lastV = Folk.DEF.tuho, 0, 0, 0
	for k = 1, 60 do
		local st = Folk.new("tuho", 100 + k * 13)
		while st.shot < (k % 10) + 1 and not st.over do
			local x0 = st.dist
			Folk.tick(st, Folk.pilot(st, {}))
			stops += if math.abs(st.dist - x0) < 0.2 then 1 else 0
		end
		local wait = 20 + (k * 7) % 90
		Folk.tick(st, { 1 })
		for _ = 1, wait do
			Folk.tick(st, {})
		end
		local land = Folk.tuhoLand(st)
		Folk.tick(st, { 2 })
		eq(st.phase, "fly", "투호: 떼면 던진다")
		expect(math.abs(st.range - land) < 1e-9, "투호: 보이던 자리로 날아간다")
		local will, dir = Folk.tuhoJar(st, T.fly), st.dir
		local kind = Folk.tuhoKind(st.range - will)
		while st.phase == "fly" do
			local x0 = st.dist
			Folk.tick(st, {})
			stops += if math.abs(st.dist - x0) < 0.2 then 1 else 0
			expect(st.dist >= T.dist[1] and st.dist <= T.dist[2], "투호: 항아리가 화면 밖으로 나가지 않는다")
		end
		turns += if st.dir ~= dir then 1 else 0
		expect(math.abs(st.dist - will) < 1e-6, "투호: 날아가는 동안에도 항아리가 같은 빠르기로 간다")
		eq(st.kind, kind, ("투호: 떨어진 순간 화살과 항아리가 있는 그대로 된다(%s)"):format(kind))
		if k <= 10 then
			lastV = math.max(lastV, st.v)
		end
	end
	expect(stops <= turns + 60, ("투호: 항아리가 서 있는 셈이 없다(끝에서 돌아설 때 빼고) — %d"):format(stops))
	expect(T.move[2] > T.move[1] and lastV > T.move[1] * 1.5, "투호: 화살마다 빨라진다")
	expect(Folk.DEF.tuho.pts.mouth > Folk.DEF.tuho.pts.ear and Folk.tuhoKind(0) == "mouth", "투호: 한가운데가 귀보다 점수가 높다")
	-- 항아리에 화살표가 온 때 떼면(옛 방법) 거의 들어가지 않는다 · 앞을 어림한 손은 들어간다
	local old, new = 0, 0
	for k = 1, 12 do
		local st = Folk.new("tuho", 500 + k * 31)
		while not st.over do
			local codes = {}
			if st.phase == "aim" then
				if not st.hold then
					codes = if st.pt == 20 then { 1 } else {}
				elseif st.ct >= T.charge and math.abs(Folk.tuhoLand(st) - st.dist) <= 2 then
					codes = { 2 }
				end
			end
			Folk.tick(st, codes)
		end
		old += Folk.score(st)
		new += Folk.score((play("tuho", 500 + k * 31, 0)))
	end
	print(("    투호: 항아리를 보고 바로 뗀 손 %d점 · 앞을 어림한 손 %d점(열두 판 평균)"):format(old / 12, new / 12))
	expect(old / 12 < 60 and new / 12 > 200, "투호: 지금 항아리가 있는 자리가 아니라 올 자리에 던져야 한다")
	-- 제기차기: 고리는 닿는 셈에 딱 과녁이 되고 · 그때의 색 = 누르면 나오는 것
	for k = 1, 60 do
		local st = Folk.new("jegi", 7 + k * 31)
		st.ev = {}
		local off = (k % 31) - 15
		while st.pause > 0 or st.f < st.n + off do
			Folk.tick(st, {})
			if st.over then
				break
			end
			if st.k == 0 and st.lives < Folk.DEF.jegi.lives then
				break
			end
		end
		if st.lives == Folk.DEF.jegi.lives and st.f == st.n + off then
			local kind = Folk.jegiNow(st)
			local ring = Folk.jegiRing(st)
			expect(ring ~= nil and math.abs(ring * Folk.DEF.jegi.ring + off) < 1e-6, "제기: 고리의 크기 = 닿기까지 남은 셈")
			table.clear(st.ev)
			Folk.tick(st, { if st.side < 0 then 3 else 4 })
			local e = st.ev[1]
			eq(if e and e.k == "kick" then e.a else nil, kind, ("제기: 보이는 색대로 된다(%d셈 어긋남)"):format(off))
		end
	end
	-- 연: 맞는 자리는 보이는 몸통보다 크지 않다(그림 22 x 20 — 꼬리 빼고)
	expect(Folk.DEF.kite.body[1] <= 18 and Folk.DEF.kite.body[2] <= 20, "연: 맞는 자리가 그림보다 크지 않다")
end
-- 여정의 「한 판에 n점」은 보통 손이 닿는 수다(어긋남 5셈쯤의 손 열두 판 가운데 반 넘게)
for _, id in GAMES do
	local def, hit = Folk.DEF[id], 0
	for k = 1, 12 do
		hit += if Folk.score(play(id, 4000 + k * 91, 4)) >= def.master then 1 else 0
	end
	expect(hit >= 6, ("%s: 여정의 %d점에 보통 손이 열두 판에 %d번 닿는다"):format(id, def.master, hit))
end
-- 틀린 기록
expect(not Folk.valid("jegi", { 9, 8 }, 100), "차례가 거꾸로인 기록 · 없는 누름 = 거절")
expect(not Folk.valid("jegi", { Folk.encode(50, 3), Folk.encode(40, 3) }, 100), "때가 거꾸로 = 거절")
expect(not Folk.valid("jegi", { Folk.encode(200, 3) }, 100), "끝난 뒤의 누름 = 거절")
expect(not Folk.valid("jegi", {}, Folk.DEF.jegi.limit * HZ + 1), "제한 시간보다 긴 판 = 거절")
expect(not Folk.valid("nope", {}, 1) and not Folk.valid("jegi", "x", 1) and not Folk.valid("jegi", {}, 1.5), "모르는 놀이 · 표가 아닌 기록 · 소수 = 거절")

-- ---------- ② 서버 ----------
local NOW, T, RV = at(2027, 1, 10), 0, 0.3
local gave, titled, told, together, journeyed, raised = {}, {}, {}, 0, {}, {}
local function person(uid: number, name: string)
	local acct = Account.new()
	acct.wn = Winter.new()
	return { player = { UserId = uid }, name = name, acct = acct, town = true, full = false }
end
local TOP = { jegi = { { key = "900", score = 99999 }, { key = "901", score = 90 } } }
local deps = {
	at = function() return NOW end,
	canRun = function(s) return s.town end,
	clock = function() return T end,
	rng = function() RV = (RV * 7.3 + 0.11) % 1 return RV end,
	give = function(s, n)
		if s.full then
			return false
		end
		gave[s.player.UserId] = (gave[s.player.UserId] or 0) + n
		return true
	end,
	title = function(s, id) table.insert(titled, s.player.UserId .. ":" .. id) end,
	saveSoon = function() end,
	name = function(s) return s.name end,
	journey = function(_s, done) for _, m in done do table.insert(journeyed, m.id or m) end end,
	together = function(n) together += n end,
	rankRaise = function(game, uid, score) raised[game .. ":" .. uid] = score return true end,
	rankTop = function(game) return true, TOP[game] or {} end,
	rankName = function(uid) return "P" .. uid end,
}
local function on(s, action, a)
	return FG.on(s, action, a, deps)
end
-- 한 판을 끝까지(서버가 준 씨앗으로) → 서버의 대답 · 화면의 점수
local function round(s, id: string, skill: number, opt: any?)
	opt = opt or {}
	local r = on(s, "start", id)
	if not r.ok then
		return r, 0
	end
	local st, log = play(id, r.seed, skill, opt.maxT)
	T += D.ready + (opt.fast and st.t / HZ * 0.3 or st.t / HZ)
	return on(s, "end", { id = opt.id or r.id, n = st.t, log = log }), Folk.score(st)
end
local a = person(1, "Haru")
do
	NOW = at(2026, 12, 30, 23)
	local r = on(a, "start", "jegi")
	expect(not r.ok and r.msg == W.off, "12월 30일(첫눈 축제)에는 놀이를 열지 못한다")
	eq(on(a, "view", "jegi").view.on, false, "창의 판: 닫힘")
	NOW = at(2026, 12, 31, 0)
	expect(on(a, "start", "jegi").ok, "12월 31일 0시부터 열린다")
	NOW = at(2027, 2, 10, 23)
	expect(on(a, "start", "jegi").ok, "2월 10일 밤까지 열린다")
	NOW = at(2027, 2, 11, 0)
	expect(not on(a, "start", "jegi").ok, "2월 11일에는 닫힌다")
	NOW = at(2027, 1, 10)
	a.town = false
	eq(on(a, "start", "jegi").msg, W.town, "마을 밖에서는 열지 못한다")
	a.town = true
	expect(not on(a, "start", "nope").ok, "모르는 놀이는 열지 못한다")
end
for i, id in GAMES do
	local s = person(10 + i, "P" .. i)
	local r, score = round(s, id, 0)
	expect(r.ok, id .. ": 끝까지 논 판을 받는다 " .. tostring(r.msg))
	eq(r.res.score, score, id .. ": 서버가 센 점수 = 화면의 점수")
	eq(r.res.coin, Folk.coin(id, score), id .. ": 엽전")
	eq(gave[10 + i], r.res.coin, id .. ": 가방에 들어간 엽전")
	expect(r.res.newBest and r.res.best == score, id .. ": 최고 기록")
	eq(raised[id .. ":" .. (10 + i)], score, id .. ": 순위판에 올린 점수")
	eq(r.view.games[id].today, 1, id .. ": 오늘 1판")
	local r2 = round(s, id, 3)
	expect(r2.ok and r2.res.coin > 0, id .. ": 둘째 판도 엽전")
	local before = gave[10 + i]
	local r3 = round(s, id, 3)
	expect(r3.ok and r3.res.coin == 0 and r3.res.cut == "capped", id .. ": 셋째 판은 엽전이 없다(점수는 남는다)")
	eq(gave[10 + i], before, id .. ": 셋째 판에 엽전이 들어오지 않는다")
	NOW += DAY
	expect(round(s, id, 3).res.coin > 0, id .. ": 다음 날에는 다시 받는다")
	NOW -= DAY
	-- 최고 기록은 낮아지지 않는다
	local best = Folk.rec(s.acct.wn).s[id]
	round(s, id, 7)
	expect(Folk.rec(s.acct.wn).s[id] >= best, id .. ": 최고 기록은 낮아지지 않는다")
end
do -- 받지 않는 판
	local s = person(20, "X")
	expect(not round(s, "jegi", 0, { fast = true }).ok, "빨리 감은 판(진짜 시간의 30%)은 받지 않는다")
	expect(not round(s, "jegi", 0, { id = 999999 }).ok, "다른 판의 번호는 받지 않는다")
	local r = on(s, "start", "tuho")
	local st, log = play("tuho", r.seed, 0)
	T += 400
	expect(on(s, "end", { id = r.id, n = st.t, log = log }).ok, "(바른 판은 받는다)")
	expect(not on(s, "end", { id = r.id, n = st.t, log = log }).ok, "이미 끝낸 판은 다시 받지 않는다")
	local r2 = on(s, "start", "jegi")
	T += 100
	expect(not on(s, "end", { id = r2.id, n = 100, log = { Folk.encode(500, 3) } }).ok, "틀린 기록은 받지 않는다")
	FG.left(s)
	local short = round(s, "kite", 0, { maxT = HZ * 3 })
	expect(short.ok and short.res.cut == "short" and short.res.coin == 0, "5초도 안 논 판은 세지 않는다")
	eq(Folk.today(s.acct.wn, "kite", NOW), 0, "짧은 판은 하루의 판을 쓰지 않는다")
	s.full = true
	local full = round(s, "kite", 0)
	expect(full.ok and full.res.cut == "full" and full.res.coin == 0, "가방이 찼으면 엽전이 없다고 알린다")
	eq(Folk.today(s.acct.wn, "kite", NOW), 0, "가방이 찬 판은 하루의 판을 돌려준다")
	s.full = false
	expect(round(s, "kite", 0).res.coin > 0, "자리를 비우면 그날 다시 받는다")
	local g = on(s, "start", "tuho")
	FG.left(s)
	expect(g.ok and not on(s, "end", { id = g.id, n = 600, log = {} }).ok, "게임을 끄면 놀던 판은 버린다")
end
do -- 순위 · 이름
	local v = on(a, "view", "jegi").view
	eq(v.board.rows[1].score, 99999, "전체 순위 1등(다른 서버의 기록)")
	eq(v.board.rows[1].name, "P900", "순위의 이름")
	expect(#v.board.rows <= D.board, "창에는 다섯 줄까지")
	eq(v.board.place, false, "아직 놀지 않은 사람은 자리가 없다")
	local v2 = on({ player = { UserId = 11 }, name = "P1", acct = a.acct }, "view", "jegi").view
	expect(v2.board.place and v2.board.place >= 2, "논 사람은 제 자리를 본다")
end
do -- 칭호(점수)
	local want = {}
	for _, t in titled do
		want[(t:gsub("^%d+:", ""))] = true
	end
expect(want.fkneol == nil, "널뛰기의 칭호는 없다")
	for _, g in D.games do
		expect(Winter.DATA ~= nil and g.title.id ~= nil, "칭호 " .. g.title.id)
	end
end
do -- 윷놀이의 엽전
	local s = person(30, "Y")
	expect(FG.yutDone(s, 2, deps) ~= nil and gave[30] == D.yut.humans, "사람과 둔 윷 = 엽전 " .. D.yut.humans)
	FG.yutDone(s, 1, deps)
	eq(gave[30], D.yut.humans + D.yut.bots, "컴퓨터와 둔 윷 = 엽전 " .. D.yut.bots)
	eq(FG.yutDone(s, 2, deps), W.yutCap, "하루 2판까지")
	eq(gave[30], D.yut.humans + D.yut.bots, "셋째 판은 엽전이 없다")
	NOW = at(2026, 12, 20)
	eq(FG.yutDone(s, 2, deps), nil, "축제가 아니면 아무것도 주지 않는다")
	NOW = at(2027, 1, 10)
end
expect(together > 0, "엽전을 받은 판은 모두 함께 달집에 쌓인다")

-- ---------- ③ 날짜 ----------
eq(Winter.phaseOf(at(2026, 12, 30, 23)), 1, "12월 30일 = 첫눈 축제")
eq(Winter.phaseOf(at(2026, 12, 31, 0)), 2, "12월 31일 0시 = 설날 대축제")
eq(Winter.DATA.pass.phases[2].fest, "설날 대축제", "둘째 축제의 이름")
expect(Winter.on(at(2027, 2, 10, 23)) and not Winter.on(at(2027, 2, 11, 0)), "이벤트의 끝 = 2월 10일")
expect(More.shopOpen(at(2027, 2, 14, 23)) and not More.shopOpen(at(2027, 2, 15, 0)), "끝난 뒤 상점만 2월 14일까지")

-- ---------- ④ 상점 ----------
do
	local s = person(40, "S")
	local h = Hero.new(1, "riven")
	h.money = 0
	local wn = s.acct.wn
	Bag.give(h, YEOP, 5000)
	Bag.give(h, SNOW, 5000)
	local pet = nil
	local seolN, snowN = 0, 0
	for _, item in Winter.DATA.shop do
		if item.cur == "coin2" then
			seolN += 1
			expect(item.phase == 2, item.id .. ": 설날 장터의 물건은 둘째 축제부터")
			expect(Winter.coinOf(item) == YEOP, item.id .. ": 값 = 엽전")
			pet = pet or (item.kind == "pet" and item) or nil
		else
			snowN += 1
			expect(Winter.coinOf(item) == SNOW, item.id .. ": 값 = 눈꽃")
		end
	end
	expect(seolN >= 10 and snowN >= 10, ("설날 장터 %d가지 · 눈꽃 상점 %d가지"):format(seolN, snowN))
	local ok = Winter.buy(wn, s.acct, h, pet.id, at(2026, 12, 20))
	expect(not ok, "첫눈 축제 때는 설날 장터의 펫을 사지 못한다")
	local y0, s0 = Bag.count(h, YEOP), Bag.count(h, SNOW)
	local ok2, why = Winter.buy(wn, s.acct, h, pet.id, at(2027, 1, 10))
	expect(ok2, "설날 장터의 펫을 산다 " .. tostring(why))
	eq(Bag.count(h, YEOP), y0 - pet.cost, "엽전이 값만큼 줄었다")
	eq(Bag.count(h, SNOW), s0, "눈꽃은 그대로다")
	expect(not Winter.buy(wn, s.acct, h, pet.id, at(2027, 1, 10)), "이미 가진 펫은 다시 사지 못한다")
	eq(Bag.count(h, YEOP), y0 - pet.cost, "못 산 것은 값을 내지 않는다")
end
do -- 엽전은 경매장에 올리지 못한다(모아서 바꾸는 것)
	local Market = req("ReplicatedStorage/shared/lune/sim/market")
	expect(req("ReplicatedStorage/shared/lune/sim/items").goods(YEOP) ~= nil, "엽전 = 가방의 물건")
	eq(Market.sellable({ item = YEOP, n = 10 }), nil, "엽전은 경매장에 올리지 못한다")
end

-- ---------- ⑤ 매주 · 달집 · 여정 ----------
do
	local n1 = More.weekNo(at(2026, 12, 31))
	eq(More.phaseOfWeek(n1), 2, "12월 31일의 주 = 둘째 축제")
	eq(More.phaseOfWeek(n1 - 1), 1, "그 앞 주 = 첫눈 축제")
	eq(More.weeksOf(1) + More.weeksOf(2), #More.DATA.themes, "주마다 어느 축제인지 빠짐없이")
	expect(More.zoneCoin2(at(2027, 1, 10)) and not More.zoneCoin2(at(2026, 12, 20)), "둘째 축제의 사냥터는 엽전을 준다")
	eq(More.yeopMul(at(2027, 2, 7)), 2, "설날 주간 = 엽전 2배")
	eq(More.yeopMul(at(2027, 1, 10)), 1, "다른 주는 그대로")
	local s = person(50, "Z")
	NOW = at(2027, 2, 7)
	local r, score = round(s, "jegi", 0)
	eq(r.res.coin, Folk.coin("jegi", score) * 2, "설날 주간의 한 판 = 엽전 2배")
	NOW = at(2027, 1, 10)
	-- 달집: 단계마다 모두에게 · 눈사람의 단계와 섞이지 않는다
	local acct = Account.new()
	acct.wn = Winter.new()
	local h = Hero.new(1, "riven")
	local g = More.DATA.daljip.goals
	local keepA, keepB = More.total, More.total2
	More.total, More.total2 = 0, g[1]
	local v = Winter.view(acct.wn, acct, 1, at(2027, 1, 10)).more
	eq(v.phase, 2, "지금 = 둘째 축제")
	eq(v.phases[2].total, g[1], "달집의 합")
	eq(v.phases[1].total, 0, "눈사람의 합은 따로")
	More.total, More.total2 = keepA, keepB
	-- 「설날 여정」(2026-12-30 S916): 첫 장 = 놀이 셋 + 윷놀이 한 판씩(자세히는 시험 356)
	local ch = nil
	for _, c in Winter.JOURNEY.chapters do
		if c.phase == 2 and not ch then
			ch = c
		end
	end
	expect(ch ~= nil and ch.id == "s1" and #ch.missions == 4, "설날 여정 1장 — 미션 넷")
	local wn = acct.wn
	eq(#Winter.journeyMark(wn, "folk", "jegi", nil, nil, nil, at(2026, 12, 20)), 0, "첫눈 축제 때는 세지 않는다")
	eq(#Winter.journeyMark(wn, "folk", "jegi", nil, nil, nil, at(2027, 1, 10)), 1, "제기차기 한 판 → 미션 하나")
	-- 저장하고 되살리기: 엽전을 받은 판 · 최고 기록 · 설 연휴의 받은 것
	local p = person(60, "Save")
	NOW = at(2027, 2, 7)
	round(p, "tuho", 0)
	Seolday.claim(p.acct.wn, p.acct, h, NOW, 1)
	local back = Winter.unpack(Winter.pack(p.acct.wn))
	eq(Folk.today(back, "tuho", NOW), 1, "되살린 뒤에도 오늘 1판")
	eq(Folk.rec(back).s.tuho, Folk.rec(p.acct.wn).s.tuho, "되살린 뒤에도 최고 기록")
	eq(Seolday.ready(back, NOW), 0, "되살린 뒤에도 받은 선물은 받은 것")
	eq(#Folk.unpack({ d = "x", n = { jegi = -4 }, f = 3, s = { jegi = 1.5 } }).n, 0, "망가진 기록은 버린다")
	NOW = at(2027, 1, 10)
end

-- ---------- ⑥ 설 연휴 선물 ----------
do
	local acct = Account.new()
	acct.wn = Winter.new()
	local h = Hero.new(1, "riven")
	local wn = acct.wn
	eq(Seolday.ready(wn, at(2027, 2, 5, 23)), 0, "2월 5일 = 아직")
	eq(Seolday.ready(wn, at(2027, 2, 6, 0)), 1, "2월 6일 0시 = 첫 선물")
	eq(Seolday.ready(wn, at(2027, 2, 9, 23)), 4, "마지막 날에는 빠진 날의 것까지 넷")
	local n = Seolday.claim(wn, acct, h, at(2027, 2, 7), 1)
	eq(n, 2, "설날에 받으면 둘(까치 설날 · 설날)")
	expect(Bag.count(h, YEOP) == 1500, "엽전 500 + 1000 = 1500개")
	local _, why = Seolday.claim(wn, acct, h, at(2027, 2, 7), 1)
	eq(why, "none", "한 번 더 누르면 받을 것이 없다")
	eq(Seolday.claim(wn, acct, h, at(2027, 2, 9), 1), 2, "남은 둘은 9일에")
	eq(select(2, Seolday.claim(wn, acct, h, at(2027, 2, 10), 1)), "off", "2월 10일에는 닫힌다")
	-- 크리스마스와 섞이지 않는다
	local Xmas = req("ReplicatedStorage/shared/lune/sim/xmas")
	eq(Xmas.ready(wn, at(2027, 2, 7)), 0, "크리스마스의 선물은 이미 지났다")
	expect(Xmas.rec(wn) ~= Seolday.rec(wn), "크리스마스와 설 연휴의 기록은 따로")
end
