-- 「달의 계승자」 — 루돌프 레이싱의 서버(server/lune/modules/raceGame.luau — 2026-12-08 S680 사용자 "루돌프레이싱 개발들어가고 … 크레이지아케이드 레이싱맵같은거").
--  ① 줄(참가 · 이미 · 닫힘 · 데려갈 수 없는 곳 · 그만)
--  ② 모으기(20초 — 혼자라도) → 한 방으로 한꺼번에 · 출발 자리 · 썰매 · 「start」 · 줄이 빈다
--  ③ 화면이 열릴 때까지 기다림 → 3 · 2 · 1 → 출발 전에는 앞으로 못 감
--  ④ 둘이 진짜 움직임으로 3바퀴 → 골인 → 결과 · 눈꽃(1등 · 2등의 덤) · 오늘의 판 · 기록판 → 20초 뒤 들어오기 전의 자리로
--  ⑤ 가득 차면 5초 뒤 출발 · 아홉째는 다음 판
--  ⑥ 도중에 「나가기」 · 다른 길로 방을 떠남 · 접속 끊김 = 나간 것(보상 없음) · 모두 나가면 판을 닫는다
--  ⑦ 가방이 차면 눈꽃 없이 그 판을 되돌린다 ⑧ 출발할 때 데려갈 수 없는 곳이면 줄에서 뺀다
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Xmas = req("ReplicatedStorage/shared/lune/sim/xmas")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local G = req("ReplicatedStorage/shared/lune/config/game")
local RG = req("ServerScriptService/server/lune/modules/raceGame")
local D = Race.DATA
local W = D.words
local sc = SCENES.scenes[D.scene]

local now = 0
local AT = Xmas.FROM + 3600
local seed = 11
local function rnd()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local fired, roomFired, titled, coins, sess = {}, {}, {}, {}, {}
local rooms = 0
local function person(uid: number, name: string, scene: string?)
	local s = { player = { UserId = uid }, name = name, hero = { id = uid, class = "riven", alive = true, x = 300 + uid, y = 176, home = "town" }, acct = { wn = Winter.new() }, scene = scene or "r1a1" }
	sess[uid] = s
	return s
end
local deps
deps = {
	session = function(uid)
		return sess[uid]
	end,
	fire = function(name, player, kind, v)
		table.insert(fired, { name = name, uid = player.UserId, kind = kind, v = v })
	end,
	toRoom = function(key, name, kind, v)
		table.insert(roomFired, { key = key, kind = kind, v = v })
		for uid, s in sess do
			if s.scene == key then
				table.insert(fired, { name = name, uid = uid, kind = kind, v = v })
			end
		end
	end,
	moveGroup = function(list)
		for _, m in list do
			m[1].scene, m[1].hero.x, m[1].hero.y = m[2], m[3], m[4]
		end
	end,
	-- (world.luau place: 레이스의 방이 아닌 곳으로 옮기면 그 판에서 나간 것 — 같은 법)
	moveTo = function(s, key, x, y)
		if s.race and SCENES.base(key) ~= "xm_race" then
			RG.left(s, deps)
		end
		s.scene, s.hero.x, s.hero.y = key, x, y
	end,
	newRoom = function()
		rooms += 1
		return "xm_race#" .. rooms
	end,
	canPull = function(s)
		return s.hero.alive and not s.blocked and not s.race
	end,
	placeOk = function(key)
		return not string.find(key, "xm_race", 1, true)
	end,
	home = function(s)
		return "town", 100, 176
	end,
	open = function(s)
		return not s.closed
	end,
	at = function(s)
		return AT + now
	end,
	clock = function()
		return now
	end,
	rng = rnd,
	give = function(s, n)
		if s.full then
			return false
		end
		coins[s.player.UserId] = (coins[s.player.UserId] or 0) + n
		return true
	end,
	title = function(s, id)
		table.insert(titled, { uid = s.player.UserId, id = id })
	end,
	saveSoon = function() end,
	sendWho = function() end,
}
local function reset()
	table.clear(RG.queue)
	RG.queueAt, RG.fullAt = nil, nil
	table.clear(RG.races)
	table.clear(RG.at)
	table.clear(RG.board)
	table.clear(fired)
	table.clear(roomFired)
	table.clear(titled)
	table.clear(coins)
	table.clear(sess)
end
local function lastTo(uid, kind)
	for i = #fired, 1, -1 do
		if fired[i].uid == uid and fired[i].kind == kind then
			return fired[i].v
		end
	end
	return nil
end
local function step(secs: number)
	local t = 0
	while t < secs - 1e-9 do
		now += 0.2
		t += 0.2
		RG.step(deps)
	end
end

-- ① 줄
do
	reset()
	now = 0
	local a, b = person(1, "가람"), person(2, "나래")
	local v = RG.on(a, "view", nil, deps)
	expect(v.ok and v.view.on and v.view.queued == false and v.view.today == 0 and v.view.daily == D.reward.daily, "창의 레이스 칸")
	local j = RG.on(a, "join", nil, deps)
	expect(j.ok and j.view.queued == 1, "참가 → 줄의 첫째")
	eq(lastTo(1, "queue").n, 1, "기다리는 사람에게 줄의 수")
	eq(RG.on(a, "join", nil, deps).msg, W.already, "이미 줄에 섰다")
	b.closed = true
	eq(RG.on(b, "join", nil, deps).msg, W.off, "열리지 않은 때")
	b.closed, b.blocked = false, true
	eq(RG.on(b, "join", nil, deps).msg, W.cant, "보스 · 던전 · 이야기의 방에서는 줄을 서지 못한다")
	b.blocked = false
	local c = RG.on(a, "cancel", nil, deps)
	expect(c.ok and c.view.queued == false, "그만 → 줄에서 빠진다")
	eq(RG.queueAt, nil, "빈 줄")
end

-- 썰매 한 대(시험 252와 같은 몸놀림): 언덕에서는 오른쪽 · 굴에서는 왼쪽 · 막히면 뛴다
local function newBot(s)
	return { s = s, body = { x = s.hero.x, y = s.hero.y, vx = 0, vy = 0, ground = true, air = 0 }, rejects = 0 }
end
local function drive(b, r)
	local body = b.body
	local dir = if body.y <= 200 then 1 else -1
	local blocked = P.solidBox(sc, body.x + dir * 3, body.y)
	local jump = (blocked and body.ground) or (blocked and not body.ground and (body.air or 0) < G.AIR_JUMPS and body.vy > -40)
	local frozen = r and now < r.stunTill and now - r.stunAt > 0.3
	local mul = if r then Race.speedMul(r, now) else D.speed
	return { mx = if frozen then 0 else dir, jump = jump and not frozen, speed = mul }
end
-- 0.1초 동안 모두를 움직이고 자리를 알린다(서버가 받지 않으면 서버가 아는 자리로 되돌아간다 — Warp)
local function tick(bots, st, go: boolean)
	for _ = 1, 6 do
		for _, b in bots do
			if go and b.s.scene == st.key then
				P.step(sc, b.body, drive(b, st.racers[b.s.player.UserId]), 1 / 60)
			end
		end
	end
	now += 0.1
	for _, b in bots do
		local s = b.s
		if s.scene == st.key then
			if RG.move(s, s.hero.x, s.hero.y, b.body.x, b.body.y, deps) then
				s.hero.x, s.hero.y = b.body.x, b.body.y
			else
				b.rejects += 1
				b.body.x, b.body.y = s.hero.x, s.hero.y
			end
		end
	end
	if math.floor(now * 10 + 0.5) % 2 == 0 then
		RG.step(deps)
	end
end

-- ② ~ ④ 둘이 한 판
do
	reset()
	now = 0
	local a, b = person(1, "가람", "r1a1"), person(2, "나래", "town")
	a.hero.x, b.hero.x = 410, 777
	RG.on(a, "join", nil, deps)
	now = 3
	RG.on(b, "join", nil, deps)
	step(D.gather - 3 - 0.4)
	eq(next(RG.races), nil, "모으는 " .. D.gather .. "초 동안은 출발하지 않는다")
	step(0.6)
	local id, st = next(RG.races)
	expect(st ~= nil, D.gather .. "초가 지나면 출발")
	if not st then
		return
	end
	eq(a.scene, st.key, "가람이 레이스의 방으로")
	eq(b.scene, st.key, "나래도 같은 방으로")
	eq(a.race, id, "달리는 판의 표시")
	eq(a.raceRide, D.sleigh, "모두가 보는 탈것 = 루돌프 썰매")
	local gx1 = Race.grid(1)
	eq(a.hero.x, gx1, "먼저 선 사람이 앞자리")
	local sv = lastTo(1, "start")
	expect(sv and sv.me == 1 and #sv.racers == 2 and sv.key == st.key, "「start」 — 나 · 달리는 사람들")
	eq(#RG.queue, 0, "줄이 비었다")
	eq(RG.on(a, "join", nil, deps).msg, W.racing, "달리는 중에는 다시 줄을 서지 못한다")
	-- ③ 화면이 열릴 때까지(둘 다 자리를 알릴 때까지)
	step(1)
	eq(st.phase, "load", "화면이 열리기를 기다린다")
	local bots = { newBot(a), newBot(b) }
	tick(bots, st, false)
	step(0.2)
	eq(st.phase, "count", "둘의 화면이 열렸다 → 3 · 2 · 1")
	eq(lastTo(2, "count").go, D.count, "「count」")
	expect(not RG.move(a, a.hero.x, a.hero.y, a.hero.x + 30, a.hero.y, deps), "출발 전에는 앞으로 나가지 못한다")
	step(D.count + 0.2)
	eq(st.phase, "run", "출발!")
	-- ④ 3바퀴
	local guard = 0
	while st.phase ~= "end" and guard < 3000 * 10 do
		guard += 1
		tick(bots, st, true)
	end
	eq(st.phase, "end", "판이 끝났다")
	for i, bt in bots do
		eq(bt.rejects, 0, "썰매 " .. i .. "의 걸음을 서버가 모두 받았다")
	end
	local res = lastTo(1, "result")
	expect(res ~= nil and #res.rows == 2, "결과판")
	if res then
		local r1, r2 = res.rows[1], res.rows[2]
		expect(r1.fin and r2.fin, "둘 다 골인")
		eq(r1.coin, D.reward.finish + D.reward.rank[1], "1등 = 완주 + 1등의 덤")
		eq(r2.coin, D.reward.finish + D.reward.rank[2], "2등 = 완주 + 2등의 덤")
		eq(coins[r1.uid], r1.coin, "눈꽃이 가방에")
		eq(r1.today, 1, "오늘 1판")
		eq(r1.board, 1, "기록판 1위")
		eq(#res.board, 2, "기록판에 둘")
		expect(r1.best and r1.best > 0, "가장 빠른 기록")
		eq(sess[r1.uid].acct.wn.rc.f, 1, "완주 1판이 계정에")
	end
	eq(#titled, 0, "칭호는 아직(완주 10판 · 셋 이상의 판에서 1등 3번)")
	step(D.result - 0.4)
	eq(a.scene, st.key, "결과를 보는 동안은 방에")
	step(0.6)
	eq(a.scene, "r1a1", "가람이 들어오기 전의 맵으로")
	eq(a.hero.x, 410, "들어오기 전의 자리")
	eq(b.scene, "town", "나래도")
	eq(a.race, nil, "판의 표시가 걷혔다")
	eq(a.raceRide, nil, "썰매도")
	eq(RG.races[id], nil, "판이 닫혔다")
	expect(lastTo(1, "bye") ~= nil, "「bye」")
	local v = RG.on(a, "view", nil, deps).view
	eq(v.today, 1, "창: 오늘 1판")
	eq(#v.board, 2, "창: 오늘의 기록판")
end

-- ⑤ 가득 차면 5초 뒤 · 아홉째는 다음 판
do
	reset()
	now = 0
	local ps = {}
	for i = 1, D.max + 1 do
		ps[i] = person(10 + i, "p" .. i)
		RG.on(ps[i], "join", nil, deps)
	end
	expect(RG.fullAt ~= nil, "가득 찼다")
	step(D.fullWait - 0.2)
	eq(next(RG.races), nil, "가득 차고 " .. D.fullWait .. "초까지는 기다린다")
	step(0.4)
	local _, st = next(RG.races)
	expect(st ~= nil and #st.list == D.max, "가득 차고 " .. D.fullWait .. "초 → " .. D.max .. "명이 출발")
	eq(#RG.queue, 1, "아홉째는 줄에 남는다")
	eq(RG.queue[1], 10 + D.max + 1, "그 사람")
	expect(RG.queueAt ~= nil and math.abs(RG.queueAt - now) < 0.3, "다음 판을 새로 모은다")
	eq(lastTo(10 + D.max + 1, "queue").at, 1, "남은 사람에게 줄의 첫째라고")
end

-- ⑥ 도중에 나감
do
	reset()
	now = 0
	local a, b, c = person(1, "가람"), person(2, "나래"), person(3, "다온")
	for _, s in { a, b, c } do
		RG.on(s, "join", nil, deps)
	end
	step(D.gather + 0.2)
	local id, st = next(RG.races)
	local bots = { newBot(a), newBot(b), newBot(c) }
	tick(bots, st, false)
	step(0.2)
	step(D.count + 0.2)
	eq(st.phase, "run", "출발")
	for _ = 1, 50 do
		tick(bots, st, true)
	end
	-- 「나가기」
	local o = RG.on(a, "out", nil, deps)
	expect(o.ok, "나가기")
	eq(a.scene, "r1a1", "들어오기 전의 맵으로")
	eq(a.race, nil, "판의 표시가 걷혔다")
	expect(st.racers[1].left, "판에서는 나간 사람")
	expect(lastTo(2, "gone").uid == 1, "남은 사람에게 「나갔다」")
	-- 다른 길로 방을 떠남(귀환 주문서 …)
	deps.moveTo(b, "town", 100, 176)
	expect(st.racers[2].left and b.race == nil, "다른 길로 떠나면 나간 것")
	-- 접속 끊김
	RG.left(c, deps)
	sess[3] = nil
	expect(st.racers[3].left, "끊기면 나간 것")
	step(0.4)
	eq(RG.races[id], nil, "모두 나가면 판을 닫는다")
	eq(next(coins), nil, "나간 사람은 아무것도 받지 않는다")
end

-- ⑦ 가방이 차면 · ⑧ 출발할 때 데려갈 수 없는 곳
do
	reset()
	now = 0
	local a, b = person(1, "가람"), person(2, "나래")
	a.full = true
	RG.on(a, "join", nil, deps)
	RG.on(b, "join", nil, deps)
	b.blocked = true -- (줄을 선 뒤에 보스의 방에 들어갔다)
	step(D.gather + 0.2)
	local _, st = next(RG.races)
	eq(#st.list, 1, "데려갈 수 없는 사람은 빼고 출발")
	eq(lastTo(2, "msg").text, W.cant, "뺀 사람에게 알림")
	eq(b.scene, "r1a1", "그 사람은 그대로")
	eq(b.race, nil, "판의 표시 없음")
	local bots = { newBot(a) }
	tick(bots, st, false)
	step(0.2)
	step(D.count + 0.2)
	local guard = 0
	while st.phase ~= "end" and guard < 30000 do
		guard += 1
		tick(bots, st, true)
	end
	local res = lastTo(1, "result")
	expect(res and res.rows[1].fin, "혼자 골인")
	eq(res and res.rows[1].coin, 0, "가방이 차서 눈꽃을 받지 못했다")
	eq(res and res.rows[1].why, "full", "그 까닭")
	eq(Race.today(a.acct.wn, AT + now), 0, "그 판은 오늘의 수에서 되돌린다")
	eq(a.acct.wn.rc.f, 1, "완주는 센다(칭호)")
	-- 아이템이 없는데 쓰기
	eq(RG.on(a, "use", 1, deps).ok, false, "든 아이템이 없다")
end
