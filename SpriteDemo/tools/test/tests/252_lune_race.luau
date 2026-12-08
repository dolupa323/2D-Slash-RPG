-- 「달의 계승자」 — 루돌프 레이싱(2026-12-08 S680 사용자: "루돌프레이싱 개발들어가고 다른 래이싱게임들 참고해서만들면된다 크레이지아케이드 레이싱맵같은거").
--  보는 것:
--   ① 코스(scenes.generated의 xm_race): 혼자 쓰는 방 · 출발 자리 · 체크포인트 · 선물 상자 · 얼음길이 땅 위 · 썰매가 있다
--   ② 길의 셈: 한 바퀴를 따라 「얼마나 갔나」가 줄지 않는다 · 체크포인트의 자리가 차례대로
--   ③ 가상의 썰매 셋이 진짜 움직임(physics)으로 3바퀴를 돈다: 체크포인트를 차례대로 · 마지막 바퀴 · 골인 차례 · 서버의 걸음 검사에 한 번도 걸리지 않는다
--   ④ 걸음 검사: 순간이동 · 출발 전 · 멈칫한 동안
--   ⑤ 아이템: 등수에 따른 무게 · 혼자면 당근 · 눈덩이 · 방울 방패 · 빙판 · 당근
--   ⑥ 끝나는 때 ⑦ 보상(하루 다섯 판 · 칭호) ⑧ 저장(acct.wn.rc) ⑨ 오늘의 기록판
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local G = req("ReplicatedStorage/shared/lune/config/game")
local D = Race.DATA
local T = G.TILE

local sc = SCENES.scenes[D.scene]

-- 발밑(그 자리의 한 점 아래 칸)이 막혀 있거나 발판인가 · 몸이 막힌 칸에 끼지 않았나
local function stands(x: number, y: number): boolean
	local under = P.cell(sc, math.floor(x / T), math.floor(y / T))
	return y % T == 0 and not P.solidBox(sc, x, y) and (under == "#" or under == "=")
end

-- ① 코스
do
	expect(sc ~= nil, "코스 맵이 있다 " .. tostring(D.scene))
	eq(sc.race, true, "레이스의 맵 표시")
	eq(sc.inst, "solo", "판마다 따로인 방(파티원을 따라 들어가지 않는다)")
	eq(#sc.warps + #sc.portals, 0, "문 · 포탈이 없다(나가는 길 = 「나가기」 · 끝)")
	eq(SCENES.homes[D.scene], nil, "마을이 아니다(쓰러졌을 때 돌아가는 곳이 되지 않는다)")
	for i = 1, D.max do
		local x, y = Race.grid(i)
		expect(stands(x, y), "출발 자리 " .. i .. "가 땅 위 (" .. x .. ", " .. y .. ")")
		expect(x < D.cps[1].x, "출발 자리 " .. i .. "가 Start 앞")
	end
	for i, cp in D.cps do
		local y = if cp.lane == "top" then D.path.upTop else D.path.upBottom
		expect(stands(cp.x, y), "체크포인트 " .. i .. "가 그 길의 땅 위")
		eq(Race.lane(y), cp.lane, "체크포인트 " .. i .. "의 길")
	end
	for i, b in D.boxes do
		-- 상자 바로 밑이 땅이거나(바닥의 상자), 48점 아래가 땅(뛰어서 닿는 상자 — 한 번 뛰기 57점)
		expect(stands(b[1], b[2]) or stands(b[1], b[2] + 48), "선물 상자 " .. i .. "가 땅 위거나 뛰어서 닿는 높이")
	end
	for i, p in D.pads do
		for x = p[1], p[2], 8 do
			expect(stands(x, p[3]), "얼음길 " .. i .. "이 땅 위 x " .. x)
		end
	end
	local sleigh = nil
	for _, m in RIDE.mounts or {} do
		if m.id == D.sleigh then
			sleigh = m
		end
	end
	expect(sleigh ~= nil, "빌려 타는 루돌프 썰매가 있다 " .. tostring(D.sleigh))
	local have = {}
	for _, t in Titles.LIST do
		have[t.id] = true
	end
	expect(have[D.titles.finish.id] and have[D.titles.win.id], "칭호 둘(루돌프 레이서 · 썰매왕)이 칭호 목록에")
	eq(Race.GOAL, D.laps * Race.CPN + 1, "골인 = Start를 밟고 다섯 체크포인트를 세 바퀴")
end

-- ② 길의 셈
do
	for i = 2, Race.CPN do
		expect(Race.CPS[i] > Race.CPS[i - 1], "체크포인트 " .. i .. "가 앞의 것보다 멀리")
	end
	expect(Race.CPS[Race.CPN] < Race.LAP, "마지막 체크포인트가 한 바퀴 안")
	-- 고리를 따라 점을 찍어 「얼마나 갔나」가 줄지 않는지
	local P2 = D.path
	local pts = {}
	for x = P2.start, 2270, 16 do
		table.insert(pts, { x, P2.upTop })
	end
	for y = P2.holeTop, P2.holeBottom, 8 do
		table.insert(pts, { 2350, y })
	end
	for x = 2350, 130, -16 do
		table.insert(pts, { x, P2.upBottom })
	end
	for _, s in { { 112, 320 }, { 80, 272 }, { 56, 256 }, { 40, 224 }, { 40, 190 } } do
		table.insert(pts, s)
	end
	for x = 64, P2.start - 1, 16 do
		table.insert(pts, { x, P2.upTop })
	end
	local last, bad = -1, nil
	for _, p in pts do
		local a = Race.along(p[1], p[2])
		if a < last - 0.001 then
			bad = p[1] .. "," .. p[2]
			break
		end
		last = a
	end
	eq(bad, nil, "한 바퀴를 따라 얼마나 갔나가 줄지 않는다")
	expect(last <= Race.LAP and last > Race.LAP - 40, "한 바퀴의 끝 = 길이의 끝")
end

-- ③ 가상의 썰매 셋이 3바퀴를 돈다(진짜 움직임 · 1/60초씩 · 0.1초마다 서버에 자리를 알린다)
local function newRace(n: number, now: number)
	local people = {}
	for i = 1, n do
		table.insert(people, { uid = 100 + i, name = "racer" .. i, cls = "axion" })
	end
	local st = Race.new(1, D.scene .. "#r1", people, now)
	return st
end

-- 길 위의 썰매 한 대: 언덕(y가 200 위)에서는 오른쪽 · 그 아래는 왼쪽 · 앞이 막히면 뛴다(땅에서 · 꼭대기 곁에서 한 번 더)
local function bot(st, uid)
	local r = st.racers[uid]
	local body = { x = r.x, y = r.y, vx = 0, vy = 0, ground = true, air = 0 }
	return { r = r, body = body, rejects = 0, events = {}, minProg = -math.huge, dip = 0 }
end
local function drive(b, now: number)
	local body = b.body
	local dir = if body.y <= 200 then 1 else -1
	local blocked = P.solidBox(sc, body.x + dir * 3, body.y)
	local jump = false
	if blocked and body.ground then
		jump = true
	elseif blocked and not body.ground and (body.air or 0) < G.AIR_JUMPS and body.vy > -40 then
		jump = true
	end
	local frozen = now < b.r.stunTill and now - b.r.stunAt > 0.3
	return { mx = if frozen then 0 else dir, jump = jump and not frozen, speed = Race.speedMul(b.r, now) }
end

do
	local now = 5000
	local st = newRace(3, now)
	local bots = {}
	for _, uid in st.list do
		table.insert(bots, bot(st, uid))
	end
	st.phase = "count"
	st.goAt = now -- 바로 출발
	st.phase = "run"
	local rng = Random.new(7)
	local frame = 0
	local dt = 1 / 60
	local items = {}
	local x0s = {}
	while now < st.goAt + D.limit and not Race.over(st, now) do
		frame += 1
		now += dt
		for i, b in bots do
			if not b.r.fin then
				local x0 = b.body.x
				P.step(sc, b.body, drive(b, now), dt)
				x0s[i] = x0s[i] or x0
			end
		end
		if frame % 6 == 0 then
			for i, b in bots do
				if not b.r.fin then
					local rx0, ry0 = b.r.x, b.r.y
					if not Race.allow(st, b.r, rx0, b.body.x, now) then
						b.rejects += 1
					end
					local ev = Race.step(st, b.r, b.body.x, b.body.y, now, rng:NextNumber())
					for _, e in ev do
						table.insert(b.events, e)
						if e.k == "box" then
							items[e.item] = (items[e.item] or 0) + 1
						end
					end
					-- 든 아이템은 바로 쓴다(빙판은 뒤에)
					if b.r.item then
						Race.use(st, b.r, if b.body.y <= 200 then 1 else -1, now)
					end
					if not b.r.fin then
						local p = Race.progress(b.r)
						if p < b.minProg then
							b.dip = math.max(b.dip, b.minProg - p)
						end
						b.minProg = math.max(b.minProg, p)
					end
				end
			end
		end
	end
	for i, b in bots do
		expect(b.r.fin ~= nil, "썰매 " .. i .. "가 골인했다 (k " .. b.r.k .. " · 자리 " .. math.floor(b.body.x) .. ", " .. math.floor(b.body.y) .. ")")
		eq(b.rejects, 0, "썰매 " .. i .. "의 걸음이 서버 검사에 걸리지 않았다")
		expect(b.dip <= 24, "썰매 " .. i .. "의 등수 셈이 뒤로 크게 가지 않는다(가장 크게 준 것 " .. math.floor(b.dip) .. "점)")
		local cps, laps, finals = {}, 0, 0
		for _, e in b.events do
			if e.k == "cp" then
				table.insert(cps, e.n)
			elseif e.k == "lap" then
				laps += 1
			elseif e.k == "final" then
				finals += 1
			end
		end
		local want = {}
		for _ = 1, D.laps do
			for n = 1, Race.CPN do
				table.insert(want, n)
			end
		end
		eq(table.concat(cps, ","), table.concat(want, ","), "썰매 " .. i .. "가 체크포인트를 차례대로(Start → 1 → 2 → 3 → 4)")
		eq(laps, D.laps, "썰매 " .. i .. "의 바퀴 알림 " .. D.laps .. "번")
		eq(finals, 1, "썰매 " .. i .. "의 「마지막 바퀴!」 한 번")
		if b.r.fin then
			expect(b.r.fin > 60 and b.r.fin < D.limit - 30, "썰매 " .. i .. "의 기록이 알맞다(" .. Race.clock(b.r.fin) .. ")")
		end
	end
	local places = {}
	for _, b in bots do
		places[b.r.place or 0] = true
	end
	expect(places[1] and places[2] and places[3], "골인 차례 1 · 2 · 3")
	expect(next(items) ~= nil, "길을 돌며 선물 상자를 주웠다")
	local rows = Race.results(st)
	eq(rows[1].place, 1, "결과의 첫 줄 = 1등")
	expect(rows[1].time <= rows[2].time and rows[2].time <= rows[3].time, "결과가 기록 차례")
	print(string.format("  [레이싱] 3바퀴 기록 %s · %s · %s · 주운 아이템 %s", Race.clock(rows[1].time), Race.clock(rows[2].time), Race.clock(rows[3].time), (function()
		local out = {}
		for k, n in items do
			table.insert(out, k .. " " .. n)
		end
		table.sort(out)
		return table.concat(out, " · ")
	end)()))
end

-- ④ 걸음 검사
do
	local now = 7000
	local st = newRace(2, now)
	local r = st.racers[st.list[1]]
	Race.count(st, now)
	expect(not Race.allow(st, r, r.x, r.x + 30, now + 1), "출발 전에는 앞으로 나가지 못한다")
	expect(Race.allow(st, r, r.x, r.x + 3, now + 1), "출발 전에도 제자리에서 조금은 움직인다")
	st.phase = "run"
	local t = st.goAt + 1
	r.budAt = t
	expect(not Race.allow(st, r, r.x, r.x + 400, t + 0.1), "순간이동은 받지 않는다")
	r.bud, r.budAt = 0, t
	expect(Race.allow(st, r, r.x, r.x + G.RUN * D.speed * 0.5, t + 0.5), "레이스의 빠르기로 0.5초 = 받는다")
	Race.hit(r, t + 1, 1.2)
	r.bud, r.budAt = Race.BUD_CAP, t + 1
	expect(not Race.allow(st, r, r.x, r.x + 30, t + 1.5), "맞아서 멈칫한 동안에는 앞으로 나가지 못한다")
	expect(Race.allow(st, r, r.x, r.x + 30, t + 2.3), "멈칫이 끝나면 다시")
end

-- ⑤ 아이템
do
	local now = 8000
	local st = newRace(4, now)
	st.phase, st.goAt = "run", now
	local a, b, c, d = st.racers[101], st.racers[102], st.racers[103], st.racers[104]
	a.k, a.x, a.y = 1, 1000, 176
	b.k, b.x, b.y = 1, 900, 176
	c.k, c.x, c.y = 1, 600, 176
	d.k, d.x, d.y = 1, 400, 176
	local w1, w4 = Race.weights(st, a), Race.weights(st, d)
	expect(w1.ice + w1.bell > w1.carrot + w1.snowball, "1등은 빙판 · 방울 방패가 잘 나온다")
	expect(w4.carrot + w4.snowball > w4.ice + w4.bell, "꼴찌는 당근 · 눈덩이가 잘 나온다")
	eq(Race.roll(st, d, 0), "carrot", "무게의 첫 칸 = 당근")
	-- 눈덩이: 앞에서 가장 가까운 사람(c → b)
	d.item = "snowball"
	local e = Race.use(st, d, 1, now + 1)
	eq(e and e.to, c, "눈덩이가 바로 앞사람에게")
	eq(e.res, "hit", "맞았다")
	expect(c.stunTill > now + 1, "맞은 사람이 멈칫")
	-- 방울 방패가 막는다
	b.item = "bell"
	Race.use(st, b, 1, now + 1)
	c.item = "snowball"
	local e2 = Race.use(st, c, 1, now + 2)
	eq(e2.to, b, "눈덩이가 앞사람 b에게")
	eq(e2.res, "blocked", "방울 방패가 막았다")
	eq(b.bellTill, 0, "막은 방패는 사라진다")
	-- 앞에 아무도 없으면 빗나간다
	a.item = "snowball"
	local e3 = Race.use(st, a, 1, now + 2)
	eq(e3.to, nil, "1등의 눈덩이는 빗나간다")
	-- 빙판: 쓴 사람의 뒤에 깔린다 · 쓴 사람은 곧바로는 밟지 않는다 · 뒤의 사람이 밟으면 멈칫
	a.item = "ice"
	local e4 = Race.use(st, a, 1, now + 3)
	eq(e4.trap.x, a.x - D.items.ice.back, "빙판은 보는 쪽의 뒤")
	local tx = e4.trap.x
	local ev = Race.step(st, a, tx, 176, now + 3.1)
	eq(#ev, 0, "쓴 사람은 곧바로 밟지 않는다")
	local ev2 = Race.step(st, b, tx, 176, now + 3.2)
	local trapHit = false
	for _, x in ev2 do
		if x.k == "trap" and x.res == "hit" then
			trapHit = true
		end
	end
	expect(trapHit, "뒤의 사람이 빙판을 밟아 멈칫")
	eq(#st.traps, 0, "밟힌 빙판은 사라진다")
	-- 당근: 빨라진다
	d.item = "carrot"
	Race.use(st, d, 1, now + 4)
	eq(Race.speedMul(d, now + 4.5), D.speed * D.items.carrot.mul, "당근 = 빨라짐")
	eq(Race.speedMul(d, now + 4 + D.items.carrot.t + 0.1), D.speed, "시간이 지나면 그대로")
	-- 혼자 달리면 당근만
	local solo = newRace(1, now)
	solo.phase, solo.goAt = "run", now
	eq(Race.roll(solo, solo.racers[101], 0.99), "carrot", "혼자 달리면 당근")
end

-- ⑥ 끝나는 때
do
	local now = 9000
	local st = newRace(2, now)
	st.phase, st.goAt = "run", now
	expect(not Race.over(st, now + 10), "달리는 중")
	st.racers[101].fin, st.racers[101].place, st.places, st.firstAt = 90, 1, 1, now + 90
	expect(not Race.over(st, now + 90 + D.after - 1), "1등이 들어온 뒤 " .. D.after .. "초까지는 기다린다")
	expect(Race.over(st, now + 90 + D.after), "1등이 들어온 뒤 " .. D.after .. "초면 끝")
	local st2 = newRace(2, now)
	st2.phase, st2.goAt = "run", now
	Race.leave(st2, 101)
	expect(not Race.over(st2, now + 5), "한 사람이 남아 달린다")
	Race.leave(st2, 102)
	expect(Race.over(st2, now + 5), "모두 나가면 끝")
	local st3 = newRace(2, now)
	st3.phase, st3.goAt = "run", now
	expect(Race.over(st3, now + D.limit), D.limit .. "초면 끝")
	local rows = Race.results(st2)
	expect(rows[1].left and rows[2].left, "나간 사람은 결과에 나갔다고")
end

-- ⑦ 보상
do
	local t = Winter.new()
	local at = 1766534400 + 3600 -- (아무 날)
	local row1 = { place = 1, fin = true, time = 95.5, left = false }
	local row4 = { place = 4, fin = true, time = 120, left = false }
	local coin, titles = Race.reward(t, row1, 4, at)
	eq(coin, D.reward.finish + D.reward.rank[1], "1등 = 완주 + 1등의 덤")
	eq(#titles, 0, "칭호는 아직")
	eq(Race.reward(t, row4, 4, at), D.reward.finish, "4등 = 완주만")
	eq(Race.reward(t, { place = 2, fin = false, left = false }, 1, at), D.reward.dnf, "못 들어옴 = 조금")
	eq(Race.reward(t, { place = 3, fin = true, time = 99, left = true }, 3, at), 0, "나간 사람 = 없음")
	eq(Race.reward(t, row1, 1, at), D.reward.finish, "혼자 들어온 판의 1등 = 완주만(덤 없음 — 다른 사람이 나가 버린 판도)")
	Race.reward(t, row4, 4, at) -- (다섯째 판)
	eq(Race.today(t, at), D.reward.daily, "오늘 " .. D.reward.daily .. "판")
	local c6, _, why = Race.reward(t, row1, 4, at)
	eq(c6, 0, "하루 " .. D.reward.daily .. "판을 넘으면 눈꽃 없음")
	eq(why, "capped", "그 까닭")
	eq(Race.today(t, at + 86400), 0, "다음 날 다시")
	eq(t.rc.b, 9550, "가장 빠른 기록(0.01초)")
	-- 칭호: 완주 10판 · 셋 이상 들어온 판의 1등 3번
	local t2 = Winter.new()
	local got = {}
	for i = 1, 12 do
		local _, ts = Race.reward(t2, row1, if i <= 2 then 2 else 3, at + i * 86400)
		for _, id in ts do
			got[id] = (got[id] or 0) + 1
		end
		if i == 4 then
			eq(got[D.titles.win.id], nil, "둘만 들어온 판의 1등은 세지 않는다(3판 중 2판)")
		end
		if i == 5 then
			eq(got[D.titles.win.id], 1, "셋 이상 들어온 판의 1등 3번 = 썰매왕")
		end
	end
	eq(got[D.titles.finish.id], 1, "완주 10판 = 루돌프 레이서(한 번만)")
	eq(got[D.titles.win.id], 1, "썰매왕도 한 번만")
	Race.undo(t2)
	expect(Race.today(t2, at + 12 * 86400) == 0, "가방이 차서 주지 못하면 그 판을 되돌린다")
end

-- ⑧ 저장
do
	local t = Winter.new()
	Race.reward(t, { place = 1, fin = true, time = 80.25, left = false }, 3, 1766534400)
	local back = Winter.unpack(Winter.pack(t))
	eq(back.rc.f, 1, "완주 수가 저장된다")
	eq(back.rc.w, 1, "1등 수가 저장된다")
	eq(back.rc.b, 8025, "가장 빠른 기록이 저장된다")
	eq(back.rc.n, 1, "그날의 판 수가 저장된다")
	local bad = Race.unpack({ d = "x", n = -3, f = 1.5, w = 2, b = 9e9 })
	expect(bad.d == -1 and bad.n == 0 and bad.f == 0 and bad.w == 2 and bad.b == 0, "이상한 저장은 그 칸만 처음 값")
	local old = Winter.pack(Winter.new())
	old.rc = nil
	eq(Winter.unpack(old).rc.f, 0, "레이싱 전의 저장 = 기록 없음")
end

-- ⑨ 오늘의 기록판
do
	local list = {}
	local at = 1766534400
	for i = 1, 12 do
		Race.boardAdd(list, "p" .. i, 100 - i, at)
	end
	eq(#list, D.board, "기록판은 " .. D.board .. "줄")
	eq(list[1].name, "p12", "가장 빠른 것이 위")
	eq(Race.boardAdd(list, "slow", 999, at), nil, "느린 기록은 들어가지 못한다")
	eq(Race.boardAdd(list, "fast", 10, at), 1, "빠른 기록은 1위로")
	Race.boardAdd(list, "next", 50, at + 86400)
	eq(#list, 1, "날이 바뀌면 어제의 기록은 지운다")
end
