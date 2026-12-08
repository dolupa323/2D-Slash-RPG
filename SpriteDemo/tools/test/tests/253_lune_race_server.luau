-- 「달의 계승자」 — 루돌프 레이싱의 서버(server/lune/modules/raceGame.luau) — 혼자 달리는 미니게임
--  (2026-12-09 S686 사용자 "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어" — 2026-12-08 S680의 줄 · 방 · 세 바퀴 시험은 뺐다)
--  ① 창의 판(view) ② 판 열기(닫힘 · 마을 밖 · 죽음 · 씨앗) ③ 판 끝: 서버가 같은 씨앗 · 같은 기록으로 다시 달린 점수 → 눈꽃 · 오늘의 판 · 최고 · 기록판
--  ④ 받지 않는 기록(다른 판 번호 · 틀린 기록 · 차례가 거꾸로 · 빨리 감은 판 · 이미 끝낸 판) ⑤ 하루 5판 · 다음 날 · 짧은 판 · 가방이 찼을 때
--  ⑥ 칭호(한 판 1500점 · 10판) ⑦ 게임을 끄면 판을 버린다 ⑧ 기록판은 오늘 것만 · 이름마다 하나
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local RG = req("ServerScriptService/server/lune/modules/raceGame")
local D = Race.DATA
local W = D.words
local HZ = Race.HZ
local DAY0 = Race.dayAt(D.from)
local function atDay(k: number): number -- 이벤트 k일째의 낮(한국 시간으로 그날)
	return (DAY0 + k) * 86400 + 3 * 3600
end

-- 시험 252와 같은 손: 다음 발판의 jumpAt에서 누르고 · 넓은 틈이면 오래 누르고 · 아니면 내려올 때 한 번 더 · 땅의 장애물은 jumpAt에서 뛴다
local function bot(seed: number, maxT: number, opts: any?)
	opts = opts or {}
	local st = Race.new(seed)
	local log = {}
	local holding, twice = false, false
	local doneObs = {}
	while not st.over and st.t < maxT and not (opts.untilX and st.x >= opts.untilX) do
		local codes = {}
		local c = st.c
		if st.ground and holding then
			table.insert(codes, 2)
			holding, twice = false, false
		end
		if st.ground then
			local np = c.plats[st.pi + 1]
			local want = np ~= nil and st.x >= np.jumpAt
			for i = st.oi, math.min(#c.obs, st.oi + 3) do
				local o = c.obs[i]
				if o.k ~= "roof" and not doneObs[i] and st.x >= o.jumpAt and st.x < o.x + o.w then
					doneObs[i] = true
					want = true
				end
			end
			if want then
				table.insert(codes, 1)
				holding = true
				twice = not (np ~= nil and np.wide and st.x >= np.jumpAt)
			end
		elseif holding and not twice and st.vy >= 0 then
			table.insert(codes, 2)
			table.insert(codes, 1)
			twice = true
		end
		for _, code in codes do
			table.insert(log, Race.encode(st.t, code))
		end
		Race.tick(st, codes)
	end
	return st, log
end

local T, AT = 0, atDay(2)
local rv = 0.25
local gave, titled = {}, {}
local saved = 0
local function person(uid: number, name: string)
	return { player = { UserId = uid }, name = name, acct = { wn = Winter.new() }, town = true, alive = true, full = false }
end
local deps = {
	open = function(_s)
		return Race.on(AT)
	end,
	canRun = function(s)
		return s.town and s.alive
	end,
	at = function(_s)
		return AT
	end,
	clock = function()
		return T
	end,
	rng = function()
		return rv
	end,
	give = function(s, n)
		if s.full then
			return false
		end
		gave[s.player.UserId] = (gave[s.player.UserId] or 0) + n
		return true
	end,
	title = function(s, id)
		table.insert(titled, { uid = s.player.UserId, id = id })
	end,
	saveSoon = function()
		saved += 1
	end,
	name = function(s)
		return s.name
	end,
}
local function titledOf(uid: number, id: string): number
	local n = 0
	for _, e in titled do
		if e.uid == uid and e.id == id then
			n += 1
		end
	end
	return n
end
-- 판을 열고 손(bot)으로 달린 뒤 끝을 보낸다 → 서버의 대답 · 손이 달린 판(st)
local function play(s, seedPick: number?, maxT: number?)
	rv = seedPick or rv
	local r = RG.on(s, "start", nil, deps)
	assert(r.ok, "판이 열리지 않았다: " .. tostring(r.msg))
	local st, log = bot(r.seed, maxT or HZ * D.limit)
	T += D.ready + st.t / HZ + 0.5
	local e = RG.on(s, "end", { id = r.id, n = st.t, log = log }, deps)
	return e, st, r
end

-- ① 창의 판: 처음엔 아무것도 없다
do
	local s = person(1, "Garam")
	local v = RG.on(s, "view", nil, deps).view
	expect(v.on == true and v.running == false and v.today == 0 and v.daily == D.reward.daily and v.best == 0 and v.f == 0 and #v.board == 0, "처음의 창: 열림 · 오늘 0판 · 최고 0 · 기록판 빔")
end

-- ② 판 열기
do
	local s = person(2, "Daon")
	AT = atDay(-1)
	local r = RG.on(s, "start", nil, deps)
	expect(not r.ok and r.msg == W.off and RG.runs[2] == nil, "이벤트 전날: 「" .. W.off .. "」")
	AT = atDay(Race.dayAt(D.to) - DAY0 + 1)
	r = RG.on(s, "start", nil, deps)
	expect(not r.ok and r.msg == W.off, "이벤트가 끝난 다음 날: 열지 않는다")
	AT = atDay(2)
	s.town = false
	r = RG.on(s, "start", nil, deps)
	expect(not r.ok and r.msg == W.town and RG.runs[2] == nil, "마을 밖: 「" .. W.town .. "」")
	s.town, s.alive = true, false
	r = RG.on(s, "start", nil, deps)
	expect(not r.ok and r.msg == W.town, "죽어 있으면 열지 않는다")
	s.alive = true
	rv = 0.25
	r = RG.on(s, "start", nil, deps)
	expect(r.ok and typeof(r.id) == "number" and typeof(r.seed) == "number" and r.seed >= 1 and r.seed < 2147483647 and r.seed == math.floor(r.seed), "마을에서 연다: 판 번호 · 씨앗(1 ~ 2147483646)")
	expect(r.view.running == true and RG.runs[2] and RG.runs[2].id == r.id and RG.runs[2].seed == r.seed and RG.runs[2].at == T, "서버가 판을 적어 둔다(번호 · 씨앗 · 연 때)")
	rv = 0.75
	local r2 = RG.on(s, "start", nil, deps)
	expect(r2.ok and r2.id ~= r.id and r2.seed ~= r.seed and RG.runs[2].id == r2.id, "다시 열면(「한 번 더」) 새 판 · 다른 씨앗 — 앞의 판은 버린다")
	local e = RG.on(s, "end", { id = r.id, n = 10, log = {} }, deps)
	expect(not e.ok and e.msg == W.lost and RG.runs[2] and RG.runs[2].id == r2.id, "버린 판의 끝은 받지 않는다(지금 판은 그대로)")
	RG.left(s, deps)
end

-- ③ 판 끝: 서버가 다시 달려 정한다
local firstScore = 0
do
	local s = person(3, "Narae")
	local e, st = play(s, 0.31)
	expect(e.ok and e.res, "끝: 받았다")
	local res = e.res
	firstScore = res.score
	eq(res.score, Race.score(st), "서버가 다시 달린 점수 = 화면(손)이 달린 점수")
	eq(res.m, Race.meters(st), "거리(m)")
	eq(res.flakes, st.flakes, "눈송이")
	expect(res.score >= D.titles.score.n, ("손은 한 판에 %d점을 넘긴다(%d점 · %dm · %.0f초)"):format(D.titles.score.n, res.score, res.m, st.t / HZ))
	eq(res.coin, Race.coin(res.score), "눈꽃 = 점수 / " .. D.reward.per .. "(" .. D.reward.min .. " ~ " .. D.reward.max .. ")")
	eq(gave[3], res.coin, "그 눈꽃이 가방에 들어갔다")
	expect(res.cut == false and res.newBest == true and res.best == res.score and res.today == 1 and res.daily == D.reward.daily, "첫 판: 최고 기록 · 오늘 1판")
	eq(res.board, 1, "오늘의 기록 1등")
	expect(s.dirty == true and saved > 0, "저장을 부른다")
	expect(RG.runs[3] == nil and e.view.running == false and e.view.today == 1 and e.view.best == res.score and e.view.f == 1, "판이 닫히고 창의 판이 바뀐다")
	expect(#e.view.board == 1 and e.view.board[1].name == "Narae" and e.view.board[1].score == res.score, "기록판에 이름 · 점수")
	eq(titledOf(3, D.titles.score.id), 1, "칭호 「" .. D.titles.score.id .. "」(한 판 " .. D.titles.score.n .. "점)")
	eq(titledOf(3, D.titles.runs.id), 0, "10판 칭호는 아직")
	local again = RG.on(s, "end", { id = 1, n = 10, log = {} }, deps)
	expect(not again.ok and again.msg == W.lost and gave[3] == res.coin, "끝낸 판을 다시 보내도 받지 않는다(눈꽃 그대로)")
	-- 더 낮은 점수의 판: 최고 · 기록판의 자리는 그대로
	local e2 = play(s, 0.5, HZ * 20)
	expect(e2.ok and e2.res.score < res.score and e2.res.newBest == false and e2.res.best == res.score and e2.res.board == false, "낮은 판: 최고 · 기록판 그대로")
	eq(e2.res.today, 2, "그래도 오늘 2판(보상)")
end

-- ④ 받지 않는 기록
do
	local s = person(4, "Bora")
	local function open()
		local r = RG.on(s, "start", nil, deps)
		assert(r.ok)
		return r
	end
	local r = open()
	local e = RG.on(s, "end", { id = r.id + 1, n = 10, log = {} }, deps)
	expect(not e.ok and e.msg == W.lost and RG.runs[4] ~= nil, "다른 판 번호: 받지 않는다(판은 그대로)")
	e = RG.on(s, "end", "x", deps)
	expect(not e.ok and RG.runs[4] ~= nil, "표가 아닌 것: 받지 않는다")
	e = RG.on(s, "end", { id = r.id, n = 10, log = { "a" } }, deps)
	expect(not e.ok and e.msg == W.lost and RG.runs[4] == nil, "틀린 기록: 받지 않고 판을 버린다")
	r = open()
	e = RG.on(s, "end", { id = r.id, n = 100, log = { Race.encode(50, 1), Race.encode(20, 2) } }, deps)
	expect(not e.ok and RG.runs[4] == nil, "차례가 거꾸로인 기록: 받지 않는다")
	r = open()
	e = RG.on(s, "end", { id = r.id, n = 100, log = { Race.encode(120, 1) } }, deps)
	expect(not e.ok and RG.runs[4] == nil, "끝보다 뒤에 누른 기록: 받지 않는다")
	r = open()
	e = RG.on(s, "end", { id = r.id, n = D.limit * HZ + 1, log = {} }, deps)
	expect(not e.ok and RG.runs[4] == nil, "제한 시간보다 긴 판: 받지 않는다")
	-- 빨리 감기: 연 뒤 (준비 + 10초)가 흘렀으면 (10 + 넉넉히 " .. RG.SLACK .. "초) x 60셈까지만
	r = open()
	T += D.ready + 10
	local most = math.floor((10 + RG.SLACK) * HZ)
	e = RG.on(s, "end", { id = r.id, n = most + 1, log = {} }, deps)
	expect(not e.ok and e.msg == W.lost and RG.runs[4] == nil and (gave[4] or 0) == 0, ("빨리 감은 판(%d셈 > %d): 받지 않는다"):format(most + 1, most))
	r = open()
	T += D.ready + 10
	e = RG.on(s, "end", { id = r.id, n = most, log = {} }, deps)
	expect(e.ok, ("흐른 시간 안의 판(%d셈): 받는다"):format(most))
	r = open()
	RG.left(s, deps)
	e = RG.on(s, "end", { id = r.id, n = 10, log = {} }, deps)
	expect(RG.runs[4] == nil and not e.ok and e.msg == W.lost, "⑦ 게임을 끄면 달리던 판을 버린다")
end

-- ⑤ 하루 5판 · 다음 날 · 짧은 판 · 가방
do
	local s = person(5, "Haru")
	local coins = 0
	for k = 1, D.reward.daily do
		local e = play(s, 0.1 + k * 0.07, HZ * 30)
		expect(e.ok and e.res.coin >= D.reward.min and e.res.cut == false and e.res.today == k, ("오늘 %d판째: 눈꽃 %d"):format(k, e.ok and e.res.coin or -1))
		coins += e.ok and e.res.coin or 0
	end
	eq(gave[5], coins, "다섯 판의 눈꽃이 모두 들어갔다")
	local e = play(s, 0.9, HZ * 30)
	expect(e.ok and e.res.coin == 0 and e.res.cut == "capped" and e.res.today == D.reward.daily and gave[5] == coins, "여섯째 판: 눈꽃 없음(「" .. W.capped .. "」)")
	eq(Race.rec(s.acct.wn).f, D.reward.daily + 1, "달린 판(칭호)은 여섯째도 센다")
	-- 짧은 판(minM m 미만): 세지 않는다
	local r = RG.on(s, "start", nil, deps)
	T += D.ready + 1
	local e2 = RG.on(s, "end", { id = r.id, n = 30, log = {} }, deps)
	expect(e2.ok and e2.res.m < D.reward.minM and e2.res.cut == "short" and e2.res.coin == 0 and e2.res.board == false and e2.res.newBest == false, ("%dm 못 간 판: 세지 않는다(%dm)"):format(D.reward.minM, e2.ok and e2.res.m or -1))
	eq(Race.rec(s.acct.wn).f, D.reward.daily + 1, "짧은 판은 달린 판에도 들지 않는다")
	-- 다음 날
	AT = atDay(3)
	local v = RG.on(s, "view", nil, deps).view
	eq(v.today, 0, "다음 날: 오늘 0판")
	eq(#v.board, 0, "⑧ 다음 날의 기록판은 빈다(어제 것은 보이지 않는다)")
	-- 가방이 찼다: 눈꽃 없이 · 오늘의 판도 되돌린다 · 기록은 남는다
	s.full = true
	local e3 = play(s, 0.44, HZ * 30)
	expect(e3.ok and e3.res.coin == 0 and e3.res.cut == "full" and e3.res.today == 0, "가방이 참: 눈꽃 없음 · 오늘의 판도 세지 않는다")
	expect(e3.res.board == 1, "가방이 차도 기록판에는 오른다")
	s.full = false
	local e4 = play(s, 0.45, HZ * 30)
	expect(e4.ok and e4.res.coin > 0 and e4.res.today == 1, "가방을 비우면 다시 받는다(오늘 1판)")
	AT = atDay(2)
end

-- ⑥ 10판 칭호
do
	local s = person(6, "Sora")
	for k = 1, D.titles.runs.n do
		play(s, 0.05 + k * 0.03, HZ * 12)
	end
	expect(Race.rec(s.acct.wn).f >= D.titles.runs.n, "열 판을 달렸다")
	expect(titledOf(6, D.titles.runs.id) >= 1, "칭호 「" .. D.titles.runs.id .. "」(" .. D.titles.runs.n .. "판)")
end

-- ⑧ 기록판: 이름마다 가장 높은 것 하나 · 높은 차례
do
	local list = RG.board
	local names = {}
	for _, e in list do
		if e.day == Race.day(AT) then
			expect(not names[e.name], "기록판에 한 이름은 한 번 " .. e.name)
			names[e.name] = true
		end
	end
	for i = 2, #list do
		expect(list[i - 1].score >= list[i].score, "기록판은 점수가 높은 차례")
	end
	expect(names.Sora and not names.Haru, "기록판에는 그날 것만 — 다른 날(⑤의 다음 날 · Haru)의 기록은 지운다")
	expect(firstScore > 0, "③의 첫 판 점수 " .. firstScore)
	expect(#list <= D.board, "기록판은 " .. D.board .. "줄까지")
end
