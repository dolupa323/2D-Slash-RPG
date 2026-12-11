-- 풀려난 검은 날개의 기믹(2026-12-11 S719 — 공방 design/weekboss.js의 gimmick.mod 'wing' · 설계 design/skyPlan.js boss · 10지역 구름 군도 · 검은 발톱 · 뿔과 같은 급)
--  사용자 2026-12-11: "보스들 다 땅에박혀있고 다 잔재랑똑같아 보스들 다르게만들어야해 바람지역보스랑, 단풍지역보스" — 구름 군도에 없던 보스를 새로 지었다(떠 있는 · 날아다니는 보스)
--  · 폭풍의 눈(eye — 공통 기믹 · 못 버티면 거의 전멸): first초 뒤 · 그 뒤 every초마다(하던 패턴이 끝나 서 있을 때) 날개가 하늘로 솟아 화면 밖으로 사라진다(state "soar" — 맞지 않고 패턴을 쓰지 않는다 ·
--    그림 = soar · 솟는 높이 = BossPat.soarAlt). 방이 검은 폭풍에 잠기고 폭풍의 눈(반폭 r)이 살아 있는 사람들의 가운데에서 생겨, 가장 먼 사람이 달려 들어올 때까지 멈춰 있다가
--    speed점/초로 떠돈다(방의 벽 안쪽에서 되돌아온다 · 2026-12-11 — 어디에 서 있었든 피할 수 있게).
--    time초 동안 tick초마다(첫 번째는 눈이 떠돌기 시작할 때부터) 눈 밖(눈의 가운데에서 r + 사람 반폭 5 밖)의 살아 있는 사람마다 최대 체력의 dmg몫(트루 데미지) → 끝나면 날개가 눈의 자리로 떨어져(fall초) 휘청
--    (state "crash" — stagger.time초 · 받는 피해 stagger.mul배 · 그림 = crash). 버티기만 하면 늘 떨어진다(맞힐 틈) · 눈 밖에 내내 있으면 tick 여섯 번 = 132%
--  · 검은 깃 바람길(lane — 갈라 서기): 살아 있는 사람이 min명 이상일 때만 · first초 뒤 · 그 뒤 every초마다(폭풍이 아닐 때) 한 사람에게 검은 깃(time초 — 그 사람을 따라간다) →
--    끝나는 순간(급강하 중에는 터지지 않는다 — 내려앉은 뒤 1.2초는 남긴다) 날개의 가운데에서 그 사람 쪽(side)으로 벽까지 검은 바람이 쓸고 간다: 그쪽(가운데에서 side 쪽으로 -10점부터 · 발이 바닥에서 up점 안)의 사람마다
--    깃이 꽂힌 사람은 최대 체력의 self몫 · 다른 사람은 hit몫(트루 — 깃이 꽂힌 사람은 동료가 없는 쪽으로 · 동료는 그 반대쪽으로)
--  · 날개의 분노(체력 20%)는 기믹이 아니라 phase(rage — 쉬는 틈이 짧아진다 · sim/room.luau)
--  화면에 보내는 것(events type "gim"): eye(폭풍 — 초 · 눈의 자리 · 빠르기 · 반폭 · 방의 끝) · eyeAt(눈의 자리 · 빠르기 — SAY초마다 맞춘다) · storm(바람이 친 사람들) · crash(떨어짐 — 자리 · 휘청 초) ·
--   back(휘청이 끝남) · lane(깃 — 사람 · 초) · laneAt(깃 — 남은 초를 0.5초마다) · gust(바람길 — 사람 · 쪽 · 가운데 · 휩쓸린 수) · unlane(깃이 거둬짐) ·
--   calm(보스가 사라져 폭풍이 걷힘) — client/lune/wingView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)
local BossPat = require(script.Parent.bosspat)

local GAME = require(script.Parent.Parent.config.game)

local Wing = {}
local SAY = 0.25 -- 눈의 자리를 화면에 다시 알리는 틈(초)
local LANE_SAY = 0.5 -- 검은 깃(남은 초)을 화면에 다시 알리는 틈(초)
local HERO_W = 5
local SPREAD = 120 -- 눈이 생기는 자리(살아 있는 사람이 없을 때): 방 가운데에서 ± 이만큼
-- 눈은 어디서든 들어올 수 있게(2026-12-11 사용자 "피할수있게 패턴만들어야해" — 그 전: 방 가운데 ± 120에서 생겨 바로 떠돌고 1.5초 뒤 첫 피해 →
--  방 끝에 있던 사람은 곧장 달려도 눈이 반대로 떠가면 다섯 번 = 최대 체력의 110%):
--  살아 있는 사람들의 가운데(가장 왼쪽 · 가장 오른쪽 사람의 한가운데 ± JIT)에서 생기고 · 가장 먼 사람이 달려 들어올 시간(+ REACT)만큼 멈춰 있다가 떠돈다 ·
--  첫 피해는 그 뒤(tick초보다 이르지 않게). 숫자는 제가 정한 것
local JIT = 16
local REACT = 1.0 -- 보고 달리기 시작하는 데 드는 틈(초 — 0.6초 + 여유 0.4초)
local HOLD_MAX = 5.5 -- 눈이 멈춰 있는 가장 긴 시간(방 양 끝에 갈라 서 있어도 5.2초 안에 닿는다)

local function G(mob)
	return mob.def.story.gimmick
end

local function alive(h): boolean
	return h.alive and not h.inCine
end

function Wing.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "wing"
end

-- 하드의 수(gimmick.hard가 한 겹 덮는다 — 검은 뿔 · 꼬리와 같은 법)
local function part(room, mob, key: string)
	local g = G(mob)
	local base = g[key]
	local hard = g.hard and g.hard[key]
	if hard and room.weeklyMode == "hard" then
		local out = table.clone(base)
		for k, v in hard do
			out[k] = v
		end
		return out
	end
	return base
end
Wing.part = part

function Wing.init(room, boss)
	room.wingBoss = true
	local g = G(boss)
	boss.wing = { eyeT = g.eye.first, eye = nil, crash = 0, laneT = g.lane.first, lane = nil }
end

local function trueHit(events, h, mob, frac: number)
	local dmg = Hero.hurt(h, h.maxHp * frac, true) -- (기믹 = 트루 데미지)
	if dmg > 0 then
		table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
	end
end

local function aliveN(heroes): number
	local n = 0
	for _, h in heroes do
		if alive(h) then
			n += 1
		end
	end
	return n
end

-- 눈 안인가(가로만 — 방이 평평하다: 뛰어도 눈 안이면 안전)
function Wing.inEye(eye, h): boolean
	return math.abs(h.x - eye.x) <= eye.r + HERO_W
end

-- 바람길에 휩쓸리는가: 날개의 가운데(bx)에서 side 쪽으로 -10점부터 벽까지 · 발이 바닥(fy)에서 up점 안
function Wing.inLane(bx: number, fy: number, side: number, up: number, h): boolean
	return (h.x - bx) * side >= -10 and fy - h.y < up and h.y <= fy + 4
end

-- 깃이 꽂힌 사람의 쪽: 날개의 가운데보다 오른쪽이면 1 · 왼쪽이면 -1 · 바로 밑이면 날개가 보는 쪽
function Wing.sideOf(bx: number, hx: number, dir: number): number
	if math.abs(hx - bx) < 1 then
		return if dir < 0 then -1 else 1
	end
	return if hx > bx then 1 else -1
end

-- 급강하 중인가(예고하거나 날아오는 동안 — 도약 leap이 있는 패턴)
local LANE_AFTER_LEAP = 1.2 -- 내려앉은 뒤 깃이 터지기까지 남기는 가장 짧은 틈(초 — 반폭 55 밖에서 제자리로 돌아오는 0.8초 + 여유 · 제가 정한 것)
local function leapBusy(mob): boolean
	if (mob.pat or 0) <= 0 or (mob.state ~= "tell" and mob.state ~= "act") then
		return false
	end
	local p = mob.def.story.patterns[mob.pat]
	return p ~= nil and p.leap ~= nil
end
Wing.leapBusy = leapBusy

local function clearLane(mob, events)
	local s = mob.wing
	if s.lane then
		table.insert(events, { type = "gim", k = "unlane", mob = mob.id, hero = s.lane.id })
		s.lane = nil
	end
end

local function startEye(room, mob, heroes, events)
	local s = mob.wing
	local E = part(room, mob, "eye")
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "soar", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	clearLane(mob, events)
	local lo, hi = BossPat.bounds(room.scene)
	local a, b = math.huge, -math.huge
	for _, h in heroes do
		if alive(h) then
			a, b = math.min(a, h.x), math.max(b, h.x)
		end
	end
	local x
	if a <= b then
		x = (a + b) / 2 + room.rng:NextNumber(-JIT, JIT)
	else
		x = (lo + hi) / 2 + room.rng:NextNumber(-SPREAD, SPREAD)
	end
	x = math.clamp(x, lo + E.r, hi - E.r)
	local far = 0
	for _, h in heroes do
		if alive(h) then
			far = math.max(far, math.abs(h.x - x))
		end
	end
	local hold = math.clamp((far - (E.r + HERO_W)) / GAME.RUN + REACT, 0, HOLD_MAX)
	local v = (if room.rng:NextNumber() < 0.5 then -1 else 1) * E.speed
	s.eye = { x = x, v = v, r = E.r, t = E.time, tick = math.max(E.tick, hold), hold = hold, sayT = SAY, lo = lo + E.r, hi = hi - E.r }
	table.insert(events, { type = "gim", k = "eye", mob = mob.id, t = E.time, x = x, v = if hold > 0 then 0 else v, hold = hold, r = E.r, lo = lo + E.r, hi = hi - E.r, rise = E.rise })
end

-- 눈의 빠르기(화면에 보내는 것): 멈춰 있는 동안 0
local function eyeV(eye): number
	return if (eye.hold or 0) > 0 then 0 else eye.v
end
Wing.eyeV = eyeV

-- 눈이 떠돈다(벽 안쪽에서 되돌아온다)
function Wing.drift(eye, dt: number)
	eye.x += eye.v * dt
	if eye.x < eye.lo then
		eye.x, eye.v = eye.lo + (eye.lo - eye.x), math.abs(eye.v)
	elseif eye.x > eye.hi then
		eye.x, eye.v = eye.hi - (eye.x - eye.hi), -math.abs(eye.v)
	end
end

-- 보스의 걸음 앞에서(Room:stepBoss): 솟았거나 떨어져 휘청이면 true(패턴을 고르지 않는다)
function Wing.boss(room, mob, heroes, dt: number, events): boolean
	local s = mob.wing
	-- ① 휘청(폭풍이 걷혀 떨어졌다)
	if s.crash > 0 then
		s.crash -= dt
		if s.crash <= 0 then
			s.crash = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "back", mob = mob.id })
		end
		return true
	end
	-- ② 폭풍의 눈: 하늘로 솟은 동안
	local eye = s.eye
	if eye then
		local E = part(room, mob, "eye")
		if (eye.hold or 0) > 0 then
			eye.hold -= dt -- (모두가 들어올 때까지 멈춰 있다)
		else
			Wing.drift(eye, dt)
		end
		eye.t -= dt
		eye.tick -= dt
		if eye.tick <= 0 then
			eye.tick += E.tick
			local hit = {}
			for id, h in heroes do
				if alive(h) and not Wing.inEye(eye, h) then
					trueHit(events, h, mob, E.dmg)
					table.insert(hit, id)
				end
			end
			table.insert(events, { type = "gim", k = "storm", mob = mob.id, hit = hit, x = eye.x })
		end
		eye.sayT -= dt
		if eye.sayT <= 0 then
			eye.sayT = SAY
			-- (반폭 · 방의 끝도 함께 — 폭풍 중에 「일어나기」로 방에 다시 들어온 사람의 화면이 이것으로 눈을 새로 그린다 · 2026-12-11 S719 점검)
			table.insert(events, { type = "gim", k = "eyeAt", mob = mob.id, x = eye.x, v = eyeV(eye), t = math.max(0, eye.t), r = eye.r, lo = eye.lo, hi = eye.hi })
		end
		if eye.t <= 0 then
			-- 폭풍이 걷힌다: 날개가 눈의 자리로 떨어져 휘청
			s.eye, s.eyeT = nil, E.every
			mob.x = math.clamp(eye.x, mob.a, mob.b)
			s.crash = E.fall + E.stagger.time
			mob.state, mob.t = "crash", 0
			table.insert(events, { type = "gim", k = "crash", mob = mob.id, x = mob.x, t = s.crash, fall = E.fall })
		end
		return true
	end
	-- ③ 검은 깃 바람길(갈라 서기)
	local L = part(room, mob, "lane")
	if s.lane then
		local m = s.lane
		local h = heroes[m.id]
		if not (h and alive(h)) then
			clearLane(mob, events)
			s.laneT = L.every
		else
			if leapBusy(mob) then
				-- 급강하(예고 · 날아오는 중)에는 깃이 터지지 않는다 — 내려앉은 뒤 LANE_AFTER_LEAP초는 남긴다(2026-12-11 사용자 "피할수있게 패턴만들어야해":
				--  그 전에는 깃이 꽂힌 사람이 벽에 몰린 채 급강하를 피해 동료 쪽으로 빠진 순간 바람길이 터지면 둘 중 하나는 맞았다)
				m.t = math.max(m.t, LANE_AFTER_LEAP)
			else
				m.t -= dt
			end
			m.sayT = (m.sayT or LANE_SAY) - dt
			if m.sayT <= 0 and m.t > 0 then
				-- (깃이 꽂힌 사람 · 남은 초를 다시 알린다 — 「일어나기」로 다시 들어온 사람의 화면이 깃 · 바람길을 새로 그린다)
				m.sayT = LANE_SAY
				table.insert(events, { type = "gim", k = "laneAt", mob = mob.id, hero = m.id, t = m.t, T = L.time, up = L.up })
			end
			if m.t <= 0 then
				local side = Wing.sideOf(mob.x, h.x, mob.dir)
				local n = 0
				for id, o in heroes do
					if alive(o) and Wing.inLane(mob.x, mob.y, side, L.up, o) then
						trueHit(events, o, mob, if id == m.id then L.self else L.hit)
						n += 1
					end
				end
				table.insert(events, { type = "gim", k = "gust", mob = mob.id, hero = m.id, side = side, x = mob.x, n = n })
				s.lane, s.laneT = nil, L.every
			end
		end
	else
		s.laneT -= dt
		if s.laneT <= 0 then
			if aliveN(heroes) < (L.min or 2) then
				s.laneT = 3 -- (혼자면 깃이 없다 — 둘이 되면 곧 온다)
			else
				local pick = {}
				for id, h in heroes do
					if alive(h) then
						table.insert(pick, id)
					end
				end
				table.sort(pick, function(a, c)
					return tostring(a) < tostring(c)
				end)
				local id = pick[room.rng:NextInteger(1, #pick)]
				s.lane = { id = id, t = L.time, sayT = LANE_SAY }
				table.insert(events, { type = "gim", k = "lane", mob = mob.id, hero = id, t = L.time, up = L.up })
			end
		end
	end
	-- ④ 폭풍의 때가 됐다: 하던 패턴이 끝나 서 있을 때 솟는다
	s.eyeT -= dt
	if s.eyeT <= 0 and mob.state == "idle" then
		startEye(room, mob, heroes, events)
		return true
	end
	return false
end

-- 떨어지는 중인가: 폭풍이 걷힌 뒤 fall초(화면 위에서 바닥으로 내려오는 동안 — 그림 = BossPat.soarAlt)
local function falling(room, mob): boolean
	local s = mob.wing
	return s ~= nil and s.crash > 0 and s.crash > part(room, mob, "eye").stagger.time
end

-- 솟은 동안 · 떨어지는 동안은 맞지 않는다(직접 맞히는 것도 — sim/room.luau의 strike)
--  (2026-12-11 S719 점검: 떨어지는 0.4초에 하늘에 그려진 날개가 맞았다 — 바닥에 닿은 뒤부터 맞는다)
function Wing.immune(room, mob): boolean
	return mob.wing ~= nil and (mob.wing.eye ~= nil or falling(room, mob))
end

-- 받는 피해: 떨어져 휘청이면 더 · 솟은 동안 · 떨어지는 동안 0
function Wing.dmgIn(room, mob, dmg: number): number
	local s = mob.wing
	if s and falling(room, mob) then
		return 0
	end
	if s and s.crash > 0 then
		return math.max(1, math.floor(dmg * part(room, mob, "eye").stagger.mul + 0.5))
	end
	if s and s.eye then
		return 0
	end
	return dmg
end

-- 방을 떠나거나 싸움이 끝났다: 깃을 거둔다
function Wing.stop(room, mob, events)
	local s = mob and mob.wing
	if not s then
		return
	end
	clearLane(mob, events)
	if s.eye then
		-- (폭풍이 걷혔다고 화면에 알린다 — 시간이 다 돼 보스가 사라질 때 폭풍 그림이 남지 않게 · 2026-12-11 S719 점검)
		table.insert(events, { type = "gim", k = "calm", mob = mob.id })
	end
	s.eye = nil
	s.crash = 0
end

return Wing
