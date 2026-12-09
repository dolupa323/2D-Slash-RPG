-- 「달의 계승자」 — 루돌프 레이싱: 혼자 달리는 미니게임의 셈(2026-12-09 S686 사용자: "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  보는 것(shared/lune/sim/race.luau):
--   ① 길: 같은 씨앗 = 같은 길 · 발판의 높이 · 틈의 폭 · 장애물은 발판 위(내려선 자리 · 끝을 비움) · 고드름 천장의 높이 · 눈송이 · 아이템의 자리
--   ② 몸놀림: 뛰지 않으면 첫 틈에 떨어진다 · 짧게 누름 < 길게 누름 · 공중에서 한 번 더(두 번까지) · 고드름 밑에서 뛰면 맞는다 · 벽에 막히면 떨어진다
--   ③ 잘 뛰는 사람(길을 지을 때 쓴 자리에서 누른다)이 씨앗 서른 개 모두 떨어지지 않고 한 번도 맞지 않는다 — 넘을 수 없는 틈 · 피할 수 없는 장애물이 없다
--   ④ 서버의 다시 달리기(Race.run)가 화면의 한 셈씩과 같은 결과 · 기록의 검사(Race.valid)
--   ⑤ 체력(줄어드는 빠르기 · 부딪힘 · 당근) · 방울(자석) · 점수 ⑥ 보상(하루 다섯 판 · 짧은 판 · 칭호) ⑦ 저장(acct.wn.rc) ⑧ 오늘의 기록판
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local D = Race.DATA
local C = D.course
local HZ = Race.HZ

local function at(y, m, d, hour)
	return (Race.dayAt({ y, m, d }) * 86400 - 9 * 3600) + (hour or 0) * 3600
end

-- 잘 뛰는 사람: 길을 지을 때 쓴 자리(발판의 jumpAt · 장애물의 jumpAt)에서 길게 누르고, 넓은 틈이면 꼭대기에서 한 번 더 · 땅에 서면 뗀다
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
			if opts.press and opts.press(st) then
				want = true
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

-- ① 길
do
	local a = Race.new(Race.seed(12345))
	local b = Race.new(Race.seed(12345))
	Race.grow(a.c, 30000)
	Race.grow(b.c, 30000)
	eq(#a.c.plats, #b.c.plats, "같은 씨앗 = 같은 수의 발판")
	local same = #a.c.items == #b.c.items and #a.c.obs == #b.c.obs
	for i, p in a.c.plats do
		local q = b.c.plats[i]
		same = same and p.x0 == q.x0 and p.x1 == q.x1 and p.top == q.top
	end
	expect(same, "같은 씨앗 = 같은 길(발판 · 장애물 · 아이템)")
	local other = Race.new(Race.seed(999))
	Race.grow(other.c, 30000)
	expect(other.c.plats[3].x0 ~= a.c.plats[3].x0 or other.c.plats[3].top ~= a.c.plats[3].top, "다른 씨앗 = 다른 길")
	eq(Race.seed(0) >= 1 and Race.seed(-5) >= 1 and Race.seed(2 ^ 40) < 2147483647, true, "씨앗은 1 ~ 2147483646")

	local bad = {}
	local kinds = { snowman = 0, ice = 0, roof = 0 }
	local wides = 0
	for s = 1, 30 do
		local st = Race.new(Race.seed(s * 7919))
		local c = st.c
		Race.grow(c, 20000)
		for i, p in c.plats do
			p.i = i
			if p.top < C.top[1] or p.top > C.top[2] then
				table.insert(bad, ("씨앗 %d 발판 %d 높이 %d"):format(s, i, p.top))
			end
			if i > 1 then
				local gap = p.x0 - c.plats[i - 1].x1
				local v = Race.speedAt(c.plats[i - 1].x1)
				if gap < 12 or gap > v * C.wide[2] + 1 then
					table.insert(bad, ("씨앗 %d 틈 %d = %d점"):format(s, i, gap))
				end
				if p.wide then
					wides += 1
				end
				expect(p.land >= p.x0 - 3 and p.land < p.x1, "내려선 자리는 발판 위")
			end
		end
		for _, o in c.obs do
			kinds[o.k] += 1
			-- 장애물은 한 발판 위(앞 · 뒤 끝을 비움 · 내려선 자리 뒤)
			local host = nil
			for _, p in c.plats do
				if o.x >= p.x0 and o.x + o.w <= p.x1 then
					host = p
				end
			end
			if not host then
				table.insert(bad, ("씨앗 %d 장애물 %s %d가 발판 밖"):format(s, o.k, o.x))
			else
				if o.x < host.land then
					table.insert(bad, ("씨앗 %d 장애물 %s가 내려서는 자리 %d 앞(%d)"):format(s, o.k, host.land, o.x))
				end
				if host.x1 - (o.x + o.w) < Race.speedAt(c.plats[math.max(1, host.i - 1)].x1) * C.edge[2] - 1 then -- (길을 지을 때의 빠르기 = 앞 발판 끝의 것)
					table.insert(bad, ("씨앗 %d 장애물 %s가 발판 끝에 붙었다"):format(s, o.k))
				end
				if o.k == "roof" then
					eq(o.bottom, host.top - C.roof.gap, "고드름 천장의 아래 = 윗면에서 gap점 위")
				else
					eq(o.bottom, host.top, "땅의 장애물은 윗면에 선다")
				end
			end
		end
		-- 아이템: 순서대로(조금의 앞뒤는 괜찮다) · 눈송이 · 당근 · 방울 · 선물 상자가 다 나온다
		local n = { flake = 0, carrot = 0, bell = 0, box = 0 }
		for i, it in c.items do
			n[it.k] += 1
			if i > 1 and it.x < c.items[i - 1].x - 30 then
				table.insert(bad, ("씨앗 %d 아이템 차례 %d"):format(s, i))
			end
		end
		if n.flake < 200 or n.carrot < 8 or n.bell < 3 or n.box < 10 then
			table.insert(bad, ("씨앗 %d 아이템 수 눈송이 %d 당근 %d 방울 %d 상자 %d"):format(s, n.flake, n.carrot, n.bell, n.box))
		end
	end
	eq(#bad, 0, "길의 짜임: " .. table.concat(bad, " · ", 1, math.min(#bad, 6)))
	expect(kinds.snowman > 30 and kinds.ice > 30 and kinds.roof > 30 and wides > 20, ("장애물이 고루 나온다(눈사람 %d · 얼음 %d · 고드름 %d · 넓은 틈 %d)"):format(kinds.snowman, kinds.ice, kinds.roof, wides))
	-- 그림이 있다
	for _, k in { "snowman", "ice" } do
		expect(CHARS.chars[C.obs[k].art] ~= nil, "장애물 그림 " .. C.obs[k].art)
	end
	for _, k in { "carrot", "bell", "box" } do
		expect(CHARS.chars[D.art[k]] ~= nil, "아이템 그림 " .. D.art[k])
	end
end

-- ② 몸놀림
do
	-- 뛰지 않으면 첫 틈에서 떨어진다
	local st = Race.new(Race.seed(5))
	while not st.over do
		Race.tick(st, nil)
	end
	eq(st.over, "fall", "뛰지 않으면 첫 틈에 떨어진다")
	expect(st.x < st.c.plats[2].x0 + 1, "떨어진 몸은 다음 발판의 벽 앞")
	expect(st.t < HZ * 8, "떨어지기까지 8초 안")
	-- 짧게 누름 < 길게 누름(꼭대기의 높이)
	local function peak(holdTicks: number, second: boolean?)
		local s2 = Race.new(Race.seed(5))
		local y0 = s2.y
		local top = y0
		Race.tick(s2, { 1 })
		local twice = false
		for i = 1, HZ do
			local codes = {}
			if i == holdTicks then
				table.insert(codes, 2)
			end
			if second and not twice and s2.vy >= 0 then
				table.insert(codes, 1)
				twice = true
			end
			Race.tick(s2, codes)
			top = math.min(top, s2.y)
		end
		return y0 - top, s2
	end
	local short = peak(1)
	local long = peak(HZ)
	local double, s3 = peak(HZ, true)
	expect(short > 12 and short < 30, ("짧게 누르면 낮게(%.1f점)"):format(short))
	expect(long > 40 and long < 60, ("길게 누르면 높이(%.1f점)"):format(long))
	expect(double > long + 20, ("공중에서 한 번 더(%.1f점)"):format(double))
	eq(s3.air <= 2, true, "공중에서 뛰는 것은 두 번까지")
	-- 세 번째 누름은 뛰지 않는다
	local s4 = Race.new(Race.seed(5))
	Race.tick(s4, { 1 })
	for _ = 1, 10 do
		Race.tick(s4, nil)
	end
	Race.tick(s4, { 2, 1 })
	local vy2 = s4.vy
	for _ = 1, 5 do
		Race.tick(s4, nil)
	end
	Race.tick(s4, { 2, 1 })
	expect(s4.vy > vy2, "세 번째 누름은 뛰지 않는다")
	-- 발판 끝을 막 지나도 coyote 동안은 땅에서 뛴다
	local s5 = Race.new(Race.seed(5))
	local p1 = s5.c.plats[1]
	while s5.ground do
		Race.tick(s5, nil)
	end
	expect(s5.x > p1.x1 - 4, "발판 끝을 지나 떨어지기 시작")
	Race.tick(s5, { 1 })
	eq(s5.air, 1, "발판 끝을 막 지난 뒤의 누름 = 땅에서 뛰기(한 번 더가 남는다)")
	-- 고드름 천장 밑에서 뛰면 맞는다 · 그냥 지나가면 안 맞는다(잘 뛰는 사람으로 천장 끝까지 — 한 번은 천장 밑에서 한 번 더 누른다)
	local roof, seed = nil, nil
	for s = 1, 60 do
		local r = Race.new(Race.seed(s))
		Race.grow(r.c, 9000)
		for _, o in r.c.obs do
			if o.k == "roof" then
				roof, seed = o, Race.seed(s)
				break
			end
		end
		if roof then
			break
		end
	end
	expect(roof ~= nil, "첫 9000점 안에 고드름 천장이 있다")
	if roof then
		local b1 = bot(seed, HZ * 200, { untilX = roof.x + roof.w + 20 })
		local pressed = false
		local b2 = bot(seed, HZ * 200, {
			untilX = roof.x + roof.w + 20,
			press = function(st)
				if not pressed and st.x >= roof.x + 4 then
					pressed = true
					return true
				end
				return false
			end,
		})
		eq(b1.over, nil, "천장까지 잘 달린다")
		eq(b1.hits, 0, "고드름 밑을 뛰지 않고 지나가면 안 맞는다")
		eq(b2.hits, 1, "고드름 밑에서 뛰면 맞는다")
		expect(b2.hp < b1.hp - D.hp.hit + 1, "맞으면 체력이 hit만큼 준다")
	end
end

-- ③ 잘 뛰는 사람
local bestRun = nil
do
	local bad = {}
	local far = 0
	for s = 1, 30 do
		local st, log = bot(Race.seed(s * 104729), HZ * D.limit)
		if st.over == "fall" or st.hits > 0 then
			table.insert(bad, ("씨앗 %d: %s · 맞음 %d · x %d"):format(s, tostring(st.over), st.hits, st.x))
		end
		far = math.max(far, st.x)
		if s == 1 then
			bestRun = { seed = Race.seed(s * 104729), log = log, st = st }
		end
	end
	eq(#bad, 0, "잘 뛰는 사람이 떨어지거나 맞았다: " .. table.concat(bad, " · ", 1, math.min(#bad, 5)))
	print(("[252] 잘 뛰는 사람(씨앗 1): %s · %d초 · %dm · 눈송이 %d · 상자 %d · 당근 %d · 점수 %d"):format(
		tostring(bestRun.st.over), math.floor(bestRun.st.t / HZ), Race.meters(bestRun.st), bestRun.st.flakes, bestRun.st.boxes, bestRun.st.carrots, Race.score(bestRun.st)))
	expect(bestRun.st.over == "hp", "끝내는 체력이 다 되어 끝난다(줄어드는 빠르기가 커진다)")
	-- (2026-12-09 S695 사용자 "체력 줄어드는거 속도 줄여야해 … 3000쯤에서 고정": 전에는 1 ~ 3분(약 128초 · 3,000점에서 끝) → 5분 넘게 · 시간 제한 전에 끝)
	expect(bestRun.st.t > HZ * 300 and bestRun.st.t < HZ * D.limit, ("잘 뛰면 5분 넘게 달리고 시간 제한(%d초) 전에 체력이 다 된다"):format(D.limit))
	expect(Race.score(bestRun.st) > 6000, "잘 뛰면 3,000점에서 멈추지 않는다(6,000점 넘게)")
	expect(bestRun.st.flakes > 150 and bestRun.st.carrots >= 5, "가는 길의 눈송이 · 당근을 줍는다")
	expect(Race.score(bestRun.st) >= D.titles.score.n, ("잘 뛰면 「썰매왕」의 점수(%d)에 닿는다(%d점)"):format(D.titles.score.n, Race.score(bestRun.st)))
end

-- ④ 서버의 다시 달리기
do
	local c0 = os.clock()
	local r = Race.run(bestRun.seed, bestRun.log, bestRun.st.t)
	local cost = os.clock() - c0
	print(("[252] 서버가 다시 달리는 데 걸린 시간: %d초짜리 판 → %.0fms"):format(math.floor(bestRun.st.t / HZ), cost * 1000))
	expect(cost < 1, "S695: 판이 길어져도(약 6분 30초) 서버가 다시 달리는 데 1초가 안 걸린다")
	eq(r.t, bestRun.st.t, "다시 달려도 같은 셈 수")
	eq(r.x, bestRun.st.x, "다시 달려도 같은 자리")
	eq(Race.score(r), Race.score(bestRun.st), "다시 달려도 같은 점수")
	eq(r.over, bestRun.st.over, "다시 달려도 같은 끝")
	-- 중간에 그만두면 그 셈까지
	local half = math.floor(bestRun.st.t / 2)
	local h = Race.run(bestRun.seed, bestRun.log, half)
	eq(h.t, half, "그만둔 셈까지만 달린다")
	eq(h.over, nil, "그만두면 끝난 까닭이 없다(quit)")
	eq(Race.result(h).why, "quit", "결과의 까닭 = quit")
	-- 기록의 검사
	expect(Race.valid(bestRun.log, bestRun.st.t), "바른 기록")
	expect(not Race.valid({ Race.encode(5, 1), Race.encode(3, 1) }, 10), "셈이 거꾸로 가면 안 된다")
	expect(not Race.valid({ Race.encode(5, 3) }, 10), "모르는 누름")
	expect(not Race.valid({ Race.encode(50, 1) }, 10), "끝난 셈 뒤의 누름")
	expect(not Race.valid({ 1.5 }, 10), "정수가 아닌 수")
	expect(not Race.valid({ "x" }, 10), "수가 아닌 것")
	expect(not Race.valid({}, D.limit * HZ + 1), "한 판의 가장 긴 초를 넘는 셈")
	expect(not Race.valid(nil, 10), "기록이 없다")
	local long = {}
	for i = 1, Race.MAX_LOG + 1 do
		long[i] = Race.encode(i, 1)
	end
	expect(not Race.valid(long, D.limit * HZ), "너무 긴 기록")
end

-- ⑤ 체력 · 방울 · 점수
do
	local st = Race.new(Race.seed(77))
	local hp0 = st.hp
	Race.tick(st, nil)
	expect(st.hp < hp0 and hp0 - st.hp < 0.1, "체력은 셈마다 조금씩 준다")
	-- 달린 초가 길수록 빨리 준다
	local early = (D.hp.drain + D.hp.more * 1) * Race.DT
	local late = (D.hp.drain + D.hp.more * 100) * Race.DT
	expect(late > early, "100초 뒤에는 처음보다 빨리 준다")
	expect(late < early * 1.5, "S695: 100초 뒤에도 처음의 1.5배가 안 된다(전에는 2배 넘게 — 2분쯤에 끝났다)")
	-- 당근 · 방울 · 선물 상자를 주우면
	local it = { k = "carrot", x = st.x + 2, y = st.y - 9 }
	table.insert(st.c.items, st.ii, it)
	st.hp = 50
	Race.tick(st, nil)
	expect(it.got and st.hp > 70, "당근 = 체력 +" .. D.items.carrot)
	local bell = { k = "bell", x = st.x + 2, y = st.y - 9 }
	table.insert(st.c.items, st.ii, bell)
	Race.tick(st, nil)
	expect(bell.got and st.magnet > 0, "방울 = 자석")
	local farFlake = { k = "flake", x = st.x + 30, y = st.y - 40 }
	table.insert(st.c.items, st.ii, farFlake)
	local pts = st.pts
	Race.tick(st, nil)
	expect(farFlake.got and st.pts >= pts + D.items.flake, "자석이면 멀리 있는 눈송이도 끌려온다")
	st.magnet = 0
	local farFlake2 = { k = "flake", x = st.x + 30, y = st.y - 40 }
	table.insert(st.c.items, st.ii, farFlake2)
	Race.tick(st, nil)
	expect(not farFlake2.got, "자석이 없으면 멀리 있는 눈송이는 그대로")
	eq(Race.score(st), Race.meters(st) + st.pts, "점수 = 달린 m + 아이템의 점수")
	eq(Race.meters({ x = 1234 }), 123, "1m = " .. D.meter .. "점")
	-- 체력이 다 되면 끝
	st.hp = 0.01
	Race.tick(st, nil)
	eq(st.over, "hp", "체력이 다 되면 끝")
	eq(st.hp, 0, "끝난 체력은 0")
end

-- ⑥ 보상
do
	local t = {}
	local day1 = at(2026, 12, 10, 12)
	local res = { score = 900, m = 600 }
	local coin, titles, why = Race.reward(t, res, day1)
	eq(coin, math.floor(900 / D.reward.per), "눈꽃 = 점수 / per")
	eq(why, nil, "첫 판은 받는다")
	eq(#titles, 0, "칭호는 아직")
	eq(Race.coin(10), D.reward.min, "점수가 낮아도 min은 받는다")
	eq(Race.coin(999999), D.reward.max, "한 판에 max까지")
	local c2, t2, w2 = Race.reward(t, { score = 300, m = D.reward.minM - 1 }, day1)
	eq(c2, 0, "minM m를 못 간 판은 받지 않는다")
	eq(w2, "short", "까닭 = short")
	eq(#t2, 0, "짧은 판은 칭호에도 세지 않는다")
	eq(t.rc.f, 1, "짧은 판은 달린 판으로 세지 않는다")
	for _ = 2, D.reward.daily do
		Race.reward(t, res, day1)
	end
	eq(Race.today(t, day1), D.reward.daily, "하루 " .. D.reward.daily .. "판")
	local c3, _, w3 = Race.reward(t, res, day1)
	eq(c3, 0, "여섯째 판은 눈꽃이 없다")
	eq(w3, "capped", "까닭 = capped")
	eq(t.rc.f, D.reward.daily + 1, "보상이 없는 판도 달린 판으로 센다")
	local c4 = Race.reward(t, res, at(2026, 12, 11, 0))
	expect(c4 > 0 and Race.today(t, at(2026, 12, 11, 1)) == 1, "한국 시간 0시에 하루가 바뀐다")
	Race.undo(t)
	eq(Race.today(t, at(2026, 12, 11, 1)), 0, "가방이 차서 못 받은 판은 하루의 수에서 되돌린다")
	-- 칭호: 열 판째 · 한 판의 점수
	local tt = {}
	local got = {}
	for i = 1, D.titles.runs.n do
		local _, ts = Race.reward(tt, res, day1)
		for _, id in ts do
			got[id] = i
		end
	end
	eq(got[D.titles.runs.id], D.titles.runs.n, "열째 판에 「루돌프 레이서」")
	local _, ts2 = Race.reward(tt, { score = D.titles.score.n, m = 2000 }, day1)
	expect(table.find(ts2, D.titles.score.id) ~= nil, "한 판의 점수가 " .. D.titles.score.n .. "이면 「썰매왕」")
	eq(tt.rc.s, D.titles.score.n, "가장 높은 점수")
	for _, id in { D.titles.runs.id, D.titles.score.id } do
		expect(Titles.def(id) ~= nil, "칭호가 있다 " .. id)
	end
end

-- ⑦ 저장(겨울 기록 안의 rc) · 앞의 레이스(S680)의 기록 이어 받기
do
	local wn = Winter.new and Winter.new() or {}
	wn.rc = { d = 20, n = 3, f = 7, w = 2, b = 10520 }
	Race.rec(wn)
	eq(wn.rc.f, 7, "S680의 완주 수는 달린 판으로 이어진다")
	eq(wn.rc.n, 3, "오늘의 판은 이어진다")
	eq(wn.rc.s, 0, "가장 빠른 기록(시간)은 점수가 아니다 — 0부터")
	eq(wn.rc.b, nil, "S680의 b는 버린다")
	local packed = Race.pack(wn.rc)
	eq(packed.s, 0, "저장되는 칸 s")
	eq(packed.b, nil, "저장에 b가 없다")
	local back = Race.unpack({ d = 21, n = 2, f = 9, s = 1234 })
	expect(back.d == 21 and back.n == 2 and back.f == 9 and back.s == 1234, "읽어 들이기")
	local bad = Race.unpack({ d = "x", n = -3, f = 1.5, s = 9e9 })
	expect(bad.d == -1 and bad.n == 0 and bad.f == 0 and bad.s == 0, "이상한 값은 버린다")
	if Winter.pack and Winter.unpack then
		local w = Winter.unpack(nil)
		w.rc = { d = 5, n = 1, f = 2, s = 300 }
		local again = Winter.unpack(Winter.pack(w))
		expect(again.rc and again.rc.s == 300 and again.rc.f == 2, "겨울 기록과 함께 저장 · 읽기")
	end
end

-- ⑧ 전체 순위(모든 서버 — S695: 전에는 서버마다의 오늘 기록판 · 읽어 둔 줄에 내 기록을 넣는 셈)
do
	local rows = {}
	eq(Race.rankPut(rows, 1, 500), 1, "첫 기록 = 1등")
	eq(Race.rankPut(rows, 2, 900), 1, "더 높은 점수가 위")
	eq(Race.rankOf(rows, 1), 2, "앞의 1등은 2등으로")
	eq(Race.rankPut(rows, 1, 400), 2, "자기 기록보다 낮으면 그대로(자리만 알려 준다)")
	eq(rows[2].score, 500, "낮은 점수로 바뀌지 않는다")
	eq(#rows, 2, "한 사람 하나")
	eq(Race.rankPut(rows, 1, 1000), 1, "자기 기록을 넘으면 오른다")
	eq(#rows, 2, "바뀌어도 한 사람 하나")
	eq(Race.rankPut(rows, 3, 900), 3, "같은 점수면 먼저 낸 사람이 위")
	for i = 1, D.rank.top + 3 do
		Race.rankPut(rows, 100 + i, 10 + i)
	end
	eq(#rows, D.rank.top, "읽어 두는 줄은 " .. D.rank.top .. "줄")
	eq(Race.rankPut(rows, 999, 1), nil, "낮은 기록은 읽어 둔 줄 밖")
	eq(Race.rankOf(rows, 999), nil, "줄 밖이면 자리가 없다")
	expect(D.board <= D.rank.top, "창에 보내는 줄은 읽어 둔 줄 안에서")
end

-- 열리는 날(이벤트 창의 배너와 같은 날 — 시험 201도 본다)
do
	eq(Race.on(at(2026, 12, 7, 23)), false, "12월 7일 밤: 닫힘")
	eq(Race.on(at(2026, 12, 8)), true, "12월 8일 0시: 열림")
	eq(Race.on(at(2027, 1, 27, 23)), true, "1월 27일 밤: 열림")
	eq(Race.on(at(2027, 1, 28)), false, "1월 28일: 닫힘")
end

-- 뛰는 일(화면의 소리 — 2026-12-09 S693): 땅에서 = air 1 · 공중에서 한 번 더 = air 2 · 두 번 뛴 뒤의 누름은 뛰지 않으니 일도 없다
do
	local s = Race.new(Race.seed(4242))
	s.ev = {}
	Race.tick(s, { 1 })
	Race.tick(s, { 2 })
	Race.tick(s, { 1 })
	Race.tick(s, { 2 })
	local vy = s.vy
	Race.tick(s, { 1 })
	local jumps = {}
	for _, e in s.ev do
		if e.k == "jump" then
			table.insert(jumps, e.air)
		end
	end
	eq(table.concat(jumps, ","), "1,2", "뛰는 일 = 땅에서(1) · 한 번 더(2) — 세 번째 누름은 일이 없다")
	expect(s.vy > vy, "세 번째 누름은 몸을 다시 올리지 않는다(떨어지는 쪽으로 빨라진다)")
	-- 같은 누름을 화면 없이(ev 없이) 달린 몸과 같다 — 서버가 다시 달리는 셈은 그대로
	local q = Race.new(Race.seed(4242))
	for _, codes in { { 1 }, { 2 }, { 1 }, { 2 }, { 1 } } do
		Race.tick(q, codes)
	end
	expect(q.x == s.x and q.y == s.y and q.vy == s.vy and q.air == s.air, "일을 적어도 적지 않아도 몸은 같다")
end
