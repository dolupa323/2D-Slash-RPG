-- 민속놀이 셋의 셈 — 제기차기 · 연날리기 · 투호(2026-12-23 S846 「설날 대축제」 · 공방 js/lune/design/seol.js SEOL.folk).
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들"
--  2026-12-30 S916 사용자 "설날이벤트는 미니게임들 다 개선해야한다 / 판정이랑 보이는거 직관적이여야하고 … 널뛰기는 삭제하고": 널뛰기를 뺐다 · 제기의 공중 방향 바뀜 · 투호의 바람을 없앴다(보이는 것과 다르게 갔다) ·
--   투호는 떨어질 자리가 보인다(Folk.tuhoLand) · 항아리가 쉬지 않고 오가고 뒤로 갈수록 빨라진다(2026-12-31 S927). 수 = 공방 design/seol.js
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/folkGame.luau · 화면 client/lune/folkView.luau · 시험 304가 같이 쓴다).
--  눈길 질주(sim/race.luau)와 같은 틀: 서버가 준 씨앗으로 시작해 1초에 hz번 셈한다(Folk.tick). 화면은 몇 번째 셈에 무엇을 눌렀는지 적어 두었다가 끝에 보내고(Folk.encode),
--   서버는 같은 씨앗 · 같은 기록으로 처음부터 다시 셈해(Folk.run) 점수를 정한다 → 셈은 + - * / 와 floor만 쓴다(어느 기기에서나 같은 수).
--  누름: 1 = 가운데 누름 · 2 = 가운데 뗌 · 3 = 왼쪽 누름 · 4 = 오른쪽 누름 · 5 = 왼쪽 뗌 · 6 = 오른쪽 뗌
--  판(st)이 모두 가진 것: id · t(셈 수) · over(끝난 까닭 — 없으면 아직) · pts(점수) · lives · ev(이번에 일어난 일들 — 화면이 읽고 비운다: 소리 · 글)
--  좌표 = 보이는 판(320 x 180점)의 점 · y는 아래로 갈수록 크다 · 땅 = D.ground
local SD = require(script.Parent.Parent.data["seol.generated"])
local Days = require(script.Parent.days)

local Folk = {}
local D = SD.folk
Folk.DATA = D
Folk.WORDS = D.words
Folk.COIN = SD.coin.id
local HZ = D.hz
local DT = 1 / HZ
Folk.HZ, Folk.DT = HZ, DT

local DEF = {}
for _, g in D.games do
	DEF[g.id] = g
end
Folk.DEF = DEF

-- ---------- 씨앗의 수(MINSTD — 정수만) ----------
local MOD = 2147483647
local function rnd(st): number -- 0 이상 1 미만
	st.s = (st.s * 48271) % MOD
	return (st.s - 1) / (MOD - 1)
end
function Folk.seed(n: number): number
	return math.floor(math.abs(n)) % (MOD - 1) + 1
end
local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function clamp(v: number, lo: number, hi: number): number
	return if v < lo then lo elseif v > hi then hi else v
end
local function pick(st, lo: number, hi: number): number -- lo ~ hi의 정수
	return lo + math.floor(rnd(st) * (hi - lo + 1))
end
local function ev(st, k: string, a: any?, b: any?)
	if st.ev then
		table.insert(st.ev, { k = k, a = a, b = b })
	end
end

local NEW, TICK, SCORE, PILOT = {}, {}, {}, {}

-- =====================================================================================================
--  ① 제기차기: 제기가 발(side = -1 왼발 · 1 오른발)로 떨어진다. f = 이번에 날아간 셈 · n = 다 날아가는 셈(닿는 순간)
-- =====================================================================================================
local J = DEF.jegi
local function jegiLaunch(st, from: number)
	st.from = from
	st.side = if rnd(st) < 0.5 then -1 else 1
	local h = clamp(st.k / 60, 0, 1)
	st.n = math.floor(math.max(J.fly.to, J.fly.from - st.k * J.fly.step) + (if st.slow then 14 else 0))
	st.h = lerp(J.high[2], J.high[1], h)
	st.f = 0
	st.slow = false
	st.gold = (st.k + 1) % J.pts.goldEvery == 0 -- (열 번째마다 금빛 제기 — 점수 세 배)
end
NEW.jegi = function(st)
	st.k, st.combo, st.best = 0, 0, 0
	st.busy, st.pause = 0, 30
	st.lives = J.lives
	st.leg, st.legT = 1, 0 -- 마지막으로 찬 발 · 그 뒤의 셈(화면)
	st.slow = true
	jegiLaunch(st, 0)
end
-- 차기로 치는 앞뒤 셈(찰수록 좁아진다)
local function jegiOk(st): number
	return math.floor(lerp(J.win.ok, J.win.okTo, clamp(st.k / 150, 0, 1)) + 0.5)
end
-- 제기의 자리(발에서 잰 가로 x · 땅에서 잰 높이 y)
function Folk.jegiAt(st): (number, number)
	local u = clamp(st.f / st.n, 0, 1.4)
	local x = lerp(st.from * J.side, st.side * J.side, u) -- (한쪽으로 곧게 — S916: 공중에서 꺾이던 것을 없앴다)
	return x, J.foot + 4 * st.h * u * (1 - u)
end
-- 고리: 닿기까지 남은 몫(1 = 고리가 뜨기 시작 · 0 = 과녁에 딱 · 그 뒤 음수) — 화면이 그린다. 없으면 nil(아직 멀다)
function Folk.jegiRing(st): number?
	local left = st.n - st.f
	return if st.pause > 0 or left > J.ring then nil else left / J.ring
end
-- 지금 누르면 무엇인가("perf" · "good" · "ok" · nil = 아직/늦었다)
function Folk.jegiNow(st): string?
	local off = math.abs(st.f - st.n)
	return if st.pause > 0 then nil elseif off <= J.win.perf then "perf" elseif off <= J.win.good then "good" elseif off <= jegiOk(st) then "ok" else nil
end
TICK.jegi = function(st, codes)
	st.legT += 1
	if st.busy > 0 then
		st.busy -= 1
	end
	if st.pause > 0 then
		st.pause -= 1
		return
	end
	for _, code in codes do
		local side = if code == 3 then -1 elseif code == 4 then 1 else 0
		if side ~= 0 and st.busy == 0 then
			local off = math.abs(st.f - st.n)
			st.leg, st.legT = side, 0
			if side == st.side and off <= jegiOk(st) then
				local kind = if off <= J.win.perf then "perf" elseif off <= J.win.good then "good" else "ok"
				st.k += 1
				st.combo += 1
				if st.combo > st.best then
					st.best = st.combo
				end
				local add = J.pts[kind] + math.min(J.pts.comboMax, math.floor(st.combo / J.pts.comboEvery) * J.pts.combo)
				if st.gold then
					add *= J.pts.gold
				end
				st.pts += add
				ev(st, "kick", kind, add)
				jegiLaunch(st, side)
				return
			end
			st.busy = J.early
			ev(st, "miss")
		end
	end
	st.f += 1
	if st.f > st.n + jegiOk(st) then
		st.lives -= 1
		st.combo = 0
		ev(st, "drop")
		if st.lives <= 0 then
			st.over = "drop"
			return
		end
		st.pause, st.busy, st.slow = J.pause, 0, true
		jegiLaunch(st, 0)
	end
end
SCORE.jegi = function(st)
	return st.pts
end
PILOT.jegi = function(st, mem)
	-- 잘하는 사람: 닿는 순간에서 err셈 벗어나 그쪽 발로(mem.err = 0이면 늘 딱)
	if st.pause > 0 or st.busy > 0 then
		return {}
	end
	if mem.k ~= st.k then
		mem.k, mem.off = st.k, (if mem.err then mem.err() else 0)
	end
	return if st.f == st.n + mem.off then { if st.side < 0 then 3 else 4 } else {}
end

-- =====================================================================================================
--  ② 연날리기: 연은 화면의 x에 있고 하늘이 왼쪽으로 흐른다. dist = 날아간 거리(점)
-- =====================================================================================================
local K = DEF.kite
local function kiteSpeed(dist: number): number
	return lerp(K.speed.from, K.speed.to, clamp(dist / K.speed.ramp, 0, 1))
end
Folk.kiteSpeed = kiteSpeed
-- 다음 장애물 하나(그 뒤에 엽전 줄)를 at에 놓는다
local function kiteGrow(st)
	local at = st.nextX
	local hard = clamp(at / K.hard, 0, 1)
	local total = 0
	for _, k in { "cloud", "birds", "pole", "lamp" } do
		total += K.kinds[k]
	end
	local r, kind = rnd(st) * total, "cloud"
	for _, k in { "cloud", "birds", "pole", "lamp" } do
		if r < K.kinds[k] then
			kind = k
			break
		end
		r -= K.kinds[k]
	end
	local more = 0
	local free: number -- 지나갈 만한 높이(그 앞뒤에 엽전 줄을 놓는다)
	if kind == "cloud" then
		local y = pick(st, K.top + 14, K.bottom - 24)
		table.insert(st.obs, { k = "cloud", x = at, y = y, w = K.cloud.w, h = K.cloud.h })
		free = if y > (K.top + K.bottom) / 2 then y - 34 else y + K.cloud.h + 26
	elseif kind == "birds" then
		local n = pick(st, K.birds.n[1], K.birds.n[2])
		local y = pick(st, K.top + 12, K.bottom - 30)
		-- 까치는 하늘보다 빨리 날아온다: 연에 닿을 때 제자리(at)에 오도록 그만큼 멀리서 떠난다 · 떼의 길이만큼 다음 장애물을 미룬다
		--  (2026-12-23 시험 304: 그냥 놓으니 앞의 구름 · 깃대를 따라잡아 한꺼번에 와서 피할 수 없는 자리가 생겼다)
		local lead = K.birds.fast * math.max(0, at - st.dist - K.x) / kiteSpeed(st.dist)
		more = (n - 1) * K.birds.space * 0.7
		for i = 1, n do
			table.insert(st.obs, { k = "bird", x = at + lead + (i - 1) * K.birds.space, y = clamp(y + pick(st, -8, 8), K.top, K.bottom - 14), w = K.birds.w, h = K.birds.h, v = K.birds.fast })
		end
		free = if y > (K.top + K.bottom) / 2 then y - 34 else y + 38
	elseif kind == "pole" then
		local h = pick(st, K.pole.h[1], math.floor(lerp(K.pole.h[1] + 10, K.pole.h[2], hard)))
		table.insert(st.obs, { k = "pole", x = at, y = K.ground - h, w = K.pole.w, h = h })
		free = K.ground - h - 28
	else
		local h = pick(st, K.lamp.h[1], math.floor(lerp(K.lamp.h[1] + 10, K.lamp.h[2], hard)))
		table.insert(st.obs, { k = "lamp", x = at, y = 0, w = K.lamp.w, h = h })
		free = h + 30
	end
	free = clamp(free, K.top + 8, K.bottom - 10)
	local gap = lerp(K.gap[1], K.gap[2], hard)
	if at >= st.nextPouch then
		table.insert(st.items, { k = "pouch", x = at + gap * 0.5, y = pick(st, K.top + 14, K.bottom - 18) })
		st.nextPouch = at + pick(st, K.pouch.every[1], K.pouch.every[2])
	elseif rnd(st) < K.coins.odds then
		for i = 1, K.coins.n do
			local u = (i - 1) / (K.coins.n - 1)
			table.insert(st.items, { k = "coin", x = at + 8 + (i - 1) * K.coins.space, y = free - 10 * 4 * u * (1 - u) + 5 })
		end
	end
	st.nextX = at + gap * (0.85 + rnd(st) * 0.4) + more
end
NEW.kite = function(st)
	st.dist, st.y, st.vy, st.hold = 0, K.y0, 0, false
	st.lives, st.inv = K.lives, 0
	st.obs, st.items, st.coins, st.pouches = {}, {}, 0, 0
	st.nextX, st.nextPouch = K.first, 700
end
local AHEAD = 420
TICK.kite = function(st, codes)
	for _, code in codes do
		if code == 1 or code == 3 or code == 4 then
			st.hold = true
		elseif code == 2 or code == 5 or code == 6 then
			st.hold = false
		end
	end
	local v = kiteSpeed(st.dist)
	st.dist += v * DT
	while st.nextX < st.dist + AHEAD do
		kiteGrow(st)
	end
	st.vy = clamp(st.vy + (if st.hold then -K.up else K.down) * DT, -K.vmax, K.vmax)
	st.y += st.vy * DT
	if st.y < K.top then
		st.y, st.vy = K.top, 0
	end
	if st.inv > 0 then
		st.inv -= 1
	end
	local hw, hh = K.body[1] / 2, K.body[2] / 2
	local hurt = false
	if st.y > K.bottom then -- 땅에 닿았다: 다시 떠오르며 연줄 하나
		st.y, st.vy = K.bottom, -K.vmax * 0.9
		hurt = true
	end
	local cx = st.dist + K.x
	for i = #st.obs, 1, -1 do
		local o = st.obs[i]
		if o.v then
			o.x -= o.v * DT
		end
		if o.x + o.w < st.dist - 30 then
			table.remove(st.obs, i)
		elseif st.inv == 0 and cx + hw > o.x and cx - hw < o.x + o.w and st.y + hh > o.y and st.y - hh < o.y + o.h then
			hurt = true
		end
	end
	for i = #st.items, 1, -1 do
		local it = st.items[i]
		local r = if it.k == "pouch" then K.pouch.r else K.coins.r
		local dx, dy = it.x - cx, it.y - st.y
		if dx * dx + dy * dy <= r * r then
			table.remove(st.items, i)
			if it.k == "pouch" then
				st.pouches += 1
				st.pts += K.pouch.pts
			else
				st.coins += 1
				st.pts += K.coins.pts
			end
			ev(st, it.k)
		elseif it.x < st.dist - 30 then
			table.remove(st.items, i)
		end
	end
	if hurt and st.inv == 0 then
		st.lives -= 1
		st.inv = math.floor(K.guard * HZ)
		ev(st, "cut")
		if st.lives <= 0 then
			st.over = "cut"
		end
	end
end
SCORE.kite = function(st)
	return math.floor(st.dist / K.meter) + st.pts
end
PILOT.kite = function(st, mem)
	-- 앞(120점)의 장애물에 모두 걸리지 않는 높이 가운데 지금 자리에서 가장 가까운 곳으로 간다(가까운 장애물일수록 크게 피한다)
	local cx = st.dist + K.x
	local want, low = 74, 1e9
	local pad = K.body[2] / 2 + 5
	for y = K.top + 4, K.bottom - 8, 4 do
		local cost = math.abs(y - st.y) + math.abs(y - 78) * 0.15
		for _, o in st.obs do
			local dx = o.x - cx
			if dx + o.w > -12 and dx < 120 then
				local over = math.min(y + pad - o.y, o.y + o.h - (y - pad)) -- (겹치는 깊이 — 0보다 크면 걸린다)
				if over > 0 then
					cost += 400 + over * 8 - math.max(0, dx) * 2
				end
			end
		end
		if cost < low then
			want, low = y, cost
		end
	end
	local was = mem.on == true
	local on = st.y + st.vy * 0.22 > want + (if was then -1 else 1) -- (한 번 누르면 조금 지나서 뗀다 — 셈마다 눌렀다 떼면 기록이 MAX_LOG를 넘었다)
	mem.on = on
	return if on and not was then { 1 } elseif was and not on then { 2 } else {}
end

-- =====================================================================================================
--  ③ 투호: 누르고 있으면 힘(0 ~ 1 ~ 0 …)이 오르내린다 → 떼면 던진다. shot = 던진 화살의 수 · dist = 항아리의 자리 · dir = 가는 쪽 · v = 빠르기
-- =====================================================================================================
local T = DEF.tuho
local function tri(t: number, half: number): number -- 0 → 1 → 0 …(half셈에 한 번 오른다)
	local p = (t % (half * 2)) / half
	return if p <= 1 then p else 2 - p
end
-- 항아리가 한 셈에 움직인다: 두 끝 사이를 쉬지 않고 오간다(끝에 닿으면 돌아선다) — 겨누는 동안에도 · 화살이 나는 동안에도(2026-12-31 S927)
local function jarStep(x: number, dir: number, v: number): (number, number)
	x += dir * v
	if x > T.dist[2] then
		x, dir = 2 * T.dist[2] - x, -1
	elseif x < T.dist[1] then
		x, dir = 2 * T.dist[1] - x, 1
	end
	return x, dir
end
-- n셈 뒤에 항아리가 있을 자리(시험의 손이 어림한다)
function Folk.tuhoJar(st, n: number): number
	local x, dir = st.dist, st.dir
	for _ = 1, n do
		x, dir = jarStep(x, dir, st.v)
	end
	return x
end
local function tuhoNext(st)
	st.shot += 1
	st.phase, st.pt = "aim", 0
	local u = (st.shot - 1) / (T.throws - 1)
	st.swing = math.floor(lerp(T.swing.from, T.swing.to, u))
	st.v = lerp(T.move[1], T.move[2], u) -- 항아리의 빠르기(셈마다 점 — 화살마다 빨라진다)
end
NEW.tuho = function(st)
	st.shot, st.streak, st.hits, st.ears = 0, 0, 0, 0
	st.hold, st.ct, st.power = false, 0, 0
	st.lives = T.throws
	st.dist = pick(st, T.dist[1], T.dist[2])
	st.dir = if pick(st, 0, 1) < 0.5 then -1 else 1
	tuhoNext(st)
end
-- 지금의 힘(0 ~ 1 — 세모꼴로 오르내린다)
function Folk.tuhoPower(st, ct: number?): number
	return tri(ct or st.ct, st.swing)
end
-- 지금 떼면 떨어질 자리(x0에서 잰 가로 — 화면의 화살표 · 점선)
function Folk.tuhoLand(st): number
	return T.reach[1] + Folk.tuhoPower(st) * T.reach[2]
end
-- 날아가는 화살의 자리(x0에서 잰 가로 · y) — u = 0 ~ 1 · range = 떨어질 자리(없으면 던진 것)
function Folk.tuhoAt(st, u: number, range: number?): (number, number)
	return (range or st.range) * u, lerp(T.handY, T.mouthY, u) - 4 * T.arc * u * (1 - u)
end
-- 그 자리는 무엇인가("mouth" · "ear" · "miss")
function Folk.tuhoKind(off: number): string
	local a = math.abs(off)
	return if a <= T.mouth then "mouth" elseif a <= T.ear then "ear" else "miss"
end
TICK.tuho = function(st, codes)
	st.pt += 1
	st.dist, st.dir = jarStep(st.dist, st.dir, st.v)
	if st.phase == "aim" then
		for _, code in codes do
			if code == 1 or code == 3 or code == 4 then
				if not st.hold then
					st.hold, st.ct = true, 0
				end
			elseif st.hold and (code == 2 or code == 5 or code == 6) then
				st.hold = false
				if st.ct >= T.charge then
					st.power = Folk.tuhoPower(st)
					st.range = Folk.tuhoLand(st)
					st.phase, st.pt = "fly", 0
					ev(st, "throw")
					return
				end
			end
		end
		if st.hold then
			st.ct += 1
		end
	elseif st.phase == "fly" then
		if st.pt >= T.fly then
			local off = st.range - st.dist
			local kind = Folk.tuhoKind(off)
			local add = 0
			if kind == "miss" then
				st.streak = 0
			else
				st.streak += 1
				st.hits += 1
				if kind == "ear" then
					st.ears += 1
				end
				add = T.pts[kind] + math.min(T.pts.streakMax, (st.streak - 1) * T.pts.streak)
				if st.shot == T.throws then
					add *= T.pts.last
				end
				st.pts += add
			end
			st.off, st.kind = off, kind
			st.phase, st.pt = "land", 0
			ev(st, kind, add, off)
		end
	else
		if st.pt >= T.pause then
			st.lives -= 1
			if st.shot >= T.throws then
				st.over = "done"
				return
			end
			tuhoNext(st)
		end
	end
end
SCORE.tuho = function(st)
	return st.pts
end
PILOT.tuho = function(st, mem)
	if st.phase ~= "aim" then
		return {}
	end
	if not st.hold then
		return if st.pt == 20 then { 1 } else {}
	end
	if mem.shot ~= st.shot then
		mem.shot, mem.off = st.shot, (if mem.err then mem.err() else 0)
	end
	-- 떨어질 자리가 「그때 항아리가 올 자리」에 오는 셈에(mem.off셈 어긋나게)
	local land = T.reach[1] + tri(math.max(0, st.ct - mem.off), st.swing) * T.reach[2]
	return if st.ct >= T.charge and math.abs(land - Folk.tuhoJar(st, T.fly + 1)) <= (T.reach[2] / st.swing + st.v) / 2 + 0.01 then { 2 } else {}
end

-- =====================================================================================================
--  모두 같은 것
-- =====================================================================================================
function Folk.new(id: string, seed: number)
	local st = { id = id, s = Folk.seed(seed), t = 0, pts = 0, over = nil :: string? }
	NEW[id](st)
	return st
end
function Folk.tick(st, codes: { number }?)
	if st.over then
		return
	end
	TICK[st.id](st, codes or {})
	st.t += 1
	if not st.over and st.t >= DEF[st.id].limit * HZ then
		st.over = "limit"
	end
end
function Folk.score(st): number
	return math.max(0, math.floor(SCORE[st.id](st)))
end
function Folk.result(st)
	return { score = Folk.score(st), why = st.over or "quit", t = st.t }
end
-- 잘하는 손(시험 · 관리자의 디버그 AI): mem = 그 손의 기억({ err = 어긋나는 셈을 돌려주는 함수 }) → 이번 셈에 넣을 누름들
function Folk.pilot(st, mem): { number }
	return PILOT[st.id](st, mem)
end

-- ---------- 누른 기록 ----------
Folk.MAX_LOG = 6000
function Folk.encode(t: number, code: number): number
	return t * 8 + code
end
function Folk.valid(id: any, log: any, n: any): boolean
	local def = if typeof(id) == "string" then DEF[id] else nil
	if not def or typeof(n) ~= "number" or n ~= math.floor(n) or n < 0 or n > def.limit * HZ then
		return false
	end
	if typeof(log) ~= "table" or #log > Folk.MAX_LOG then
		return false
	end
	local last = -1
	for i, e in log do
		if typeof(i) ~= "number" or typeof(e) ~= "number" or e ~= math.floor(e) or e < 0 then
			return false
		end
		local code = e % 8
		local t = (e - code) / 8
		if code < 1 or code > 6 or t < last or t > n then
			return false
		end
		last = t
	end
	return true
end
function Folk.run(id: string, seed: number, log: { number }, n: number)
	local st = Folk.new(id, seed)
	local i = 1
	local codes = {}
	while not st.over and st.t < n do
		table.clear(codes)
		while log[i] and math.floor(log[i] / 8) == st.t do
			table.insert(codes, log[i] % 8)
			i += 1
		end
		Folk.tick(st, codes)
	end
	return st
end

-- ---------- 날 ----------
function Folk.day(at: number): number
	return Days.dayOf(at, SD.tz)
end
local FROM, TO = Days.civil(SD.from[1], SD.from[2], SD.from[3]), Days.civil(SD.to[1], SD.to[2], SD.to[3])
-- 축제가 열렸나(at = 그 계정의 지금 — 관리자의 이벤트 미리 보기면 옮긴 시계)
function Folk.on(at: number): boolean
	local d = Folk.day(at)
	return d >= FROM and d <= TO
end

-- ---------- 계정의 기록(겨울 기록 t = acct.wn 안의 fk) ----------
--  { d = 한국 시간의 날 번호 · n = { [놀이] = 그날 엽전을 받은 판 } · f = { [놀이] = 논 판 } · s = { [놀이] = 가장 높은 점수 } }(놀이 = 셋 + "yut")
local IDS = {}
for _, g in D.games do
	table.insert(IDS, g.id)
end
table.insert(IDS, "yut")
Folk.IDS = IDS
local function whole(x: any, lo: number, hi: number): boolean
	return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
end
function Folk.unpack(v: any)
	local r = { d = -1, n = {}, f = {}, s = {} }
	if typeof(v) ~= "table" then
		return r
	end
	r.d = if whole(v.d, -1, 1e7) then v.d else -1
	for _, key in { "n", "f", "s" } do
		if typeof(v[key]) == "table" then
			for _, id in IDS do
				if whole(v[key][id], 1, 1e7) then
					r[key][id] = v[key][id]
				end
			end
		end
	end
	return r
end
function Folk.rec(t)
	if typeof(t.fk) ~= "table" or typeof(t.fk.n) ~= "table" then
		t.fk = Folk.unpack(t.fk)
	end
	return t.fk
end
function Folk.pack(r)
	if typeof(r) ~= "table" or typeof(r.n) ~= "table" then
		return nil
	end
	return { d = r.d, n = table.clone(r.n), f = table.clone(r.f), s = table.clone(r.s) }
end
function Folk.today(t, id: string, at: number): number
	local r = Folk.rec(t)
	return if r.d == Folk.day(at) then (r.n[id] or 0) else 0
end
function Folk.daily(id: string): number
	return if id == "yut" then D.yut.daily else D.daily
end
local function takeDay(t, id: string, at: number): boolean -- 오늘의 판 하나를 쓴다(다 썼으면 false)
	local r = Folk.rec(t)
	local d = Folk.day(at)
	if r.d ~= d then
		r.d, r.n = d, {}
	end
	if (r.n[id] or 0) >= Folk.daily(id) then
		return false
	end
	r.n[id] = (r.n[id] or 0) + 1
	return true
end
-- 한 판의 엽전(mul = 그 주의 덤 — 설날 주간 2배)
function Folk.coin(id: string, score: number, mul: number?): number
	local c = DEF[id].coin
	return clamp(math.floor(score / c.per), c.min, c.max) * (mul or 1)
end
-- 한 판의 보상(res = Folk.result) → 엽전, 새로 받을 칭호들, 까닭("short" · "capped" · nil)
function Folk.reward(t, id: string, res, at: number, mul: number?): (number, { string }, string?)
	if res.t < D.minT * HZ then
		return 0, {}, "short"
	end
	local r, def = Folk.rec(t), DEF[id]
	r.f[id] = (r.f[id] or 0) + 1
	if res.score > (r.s[id] or 0) then
		r.s[id] = res.score
	end
	local titles = {}
	if res.score >= def.title.n then
		table.insert(titles, def.title.id)
	end
	if not takeDay(t, id, at) then
		return 0, titles, "capped"
	end
	return Folk.coin(id, res.score, mul), titles, nil
end
-- 윷놀이를 끝까지 두었다(humans = 시작할 때의 사람 수) → 엽전, 까닭
function Folk.yutReward(t, humans: number, at: number, mul: number?): (number, string?)
	local r = Folk.rec(t)
	r.f.yut = (r.f.yut or 0) + 1
	if not takeDay(t, "yut", at) then
		return 0, "capped"
	end
	return (if humans >= 2 then D.yut.humans else D.yut.bots) * (mul or 1), nil
end
-- 엽전을 주지 못했다(가방이 찼다): 그날의 판 수만 되돌린다
function Folk.undo(t, id: string)
	local r = Folk.rec(t)
	r.n[id] = math.max(0, (r.n[id] or 0) - 1)
end

return Folk
