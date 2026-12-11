-- 모래에 묻힌 검은 꼬리의 기믹(2026-12-03 — 공방 design/weekboss.js의 gimmick.mod 'sand' · 설계 design/desertPlan.js boss · 9지역 은모래 사막 · 용암 거인과 같은 값)
--  사용자 2026-12-03: "165 지역하나 만들고 / 용암거인이랑 동일밸류로"
--  · 마르는 샘(spring — 공통 기믹 · 못 풀면 거의 전멸): first초 뒤 · 그 뒤 every초마다(하던 패턴이 끝나 서 있을 때) 꼬리가 모래 속으로 숨는다(state "dry" — 맞지 않고 패턴을 쓰지 않는다 ·
--    그림 = 잠행의 끝 장). 방 양쪽 끝의 물길 돌(stones — x) 둘을 동시에(두 사람이 하나씩 · 살아 있는 사람이 하나면 하나만) hold초 밟고 서 있으면 물이 돌아온다 →
--    꼬리가 드러나 휘청(stagger.time초 — 받는 피해 stagger.mul배 · 그림 = 쓰러짐의 첫 장). time초 안에 못 하면 바닥 전체가 개미지옥 — 살아 있는 사람마다 최대 체력의 dmg몫(트루 데미지)
--  · 검은 모래 표식(mark): first초 뒤 · 그 뒤 every초마다(숨지 않았을 때) 한 사람의 머리 위에 표식(time초 — 그 사람을 따라간다) → 끝나는 순간 그 사람이 선 자리(반폭 r · 위아래 up)에서
--    검은 가시가 솟는다 — 곁의 사람도 맞는다(세기 hit — 패턴처럼 · 동료에게서 떨어진다)
--  · 꼬리의 분노(체력 20%)는 기믹이 아니라 phase(rage — 쉬는 틈이 짧아진다 · sim/room.luau)
--  화면에 보내는 것(events type "gim"): dry(숨음 · 초 · 돌 자리 · 반폭 · 필요한 수) · spring(밟은 돌 · 찬 몫 · 남은 초) · wet(물이 돌아옴 — 휘청) · flood(실패 — 개미지옥) ·
--   back(휘청이 끝남) · mark(표식 — 사람 · 초 · 반폭) · spike(가시 — 자리 · 반폭) · unmark(표식이 거둬짐) — client/lune/sandView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)

local Sand = {}
local SAY = 0.25 -- 밟은 몫을 화면에 알리는 틈(초)

local function G(mob)
	return mob.def.story.gimmick
end

local function alive(h): boolean
	return h.alive and not h.inCine
end

function Sand.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "sand"
end

-- 하드의 수(gimmick.hard가 한 겹 덮는다 — 용암 거인의 withHard와 같은 법)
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
Sand.part = part

function Sand.init(room, boss)
	room.sandBoss = true
	local g = G(boss)
	boss.sand = { springT = g.spring.first, dry = nil, stagger = 0, markT = g.mark.first, mark = nil }
end

local function trueHit(events, h, mob, frac: number)
	local dmg = Hero.hurt(h, h.maxHp * frac, true) -- (기믹 = 트루 데미지)
	if dmg > 0 then
		table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
	end
end

-- 물길 돌 곁(반폭 r · 바닥에서 up점 안)에 선 사람이 있는 돌의 수와 그 목록
function Sand.onStones(g, mob, heroes): (number, { boolean })
	local S = g.spring
	local on = {}
	local n = 0
	for i, x in S.stones do
		for _, h in heroes do
			if alive(h) and math.abs(h.x - x) <= S.r and mob.y - h.y < (S.up or 24) and h.y <= mob.y + 4 then
				on[i] = true
				break
			end
		end
		if on[i] then
			n += 1
		else
			on[i] = false
		end
	end
	return n, on
end

-- 살아 있는 사람이 둘 이상이면 돌 둘 · 하나면 하나
function Sand.need(heroes): number
	local n = 0
	for _, h in heroes do
		if alive(h) then
			n += 1
		end
	end
	return math.clamp(n, 1, 2)
end

local function clearMark(mob, events)
	local s = mob.sand
	if s.mark then
		table.insert(events, { type = "gim", k = "unmark", mob = mob.id, hero = s.mark.id })
		s.mark = nil
	end
end

local function startDry(room, mob, heroes, events)
	local g, s = G(mob), mob.sand
	local S = part(room, mob, "spring")
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "dry", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	clearMark(mob, events)
	s.dry = { t = S.time, on = 0, sayT = 0 }
	table.insert(events, { type = "gim", k = "dry", mob = mob.id, t = S.time, stones = g.spring.stones, r = g.spring.r, hold = g.spring.hold, need = Sand.need(heroes) })
end

-- 보스의 걸음 앞에서(Room:stepBoss): 숨어 있거나 휘청이면 true(패턴을 고르지 않는다)
function Sand.boss(room, mob, heroes, dt: number, events): boolean
	local g, s = G(mob), mob.sand
	-- ① 휘청(물이 돌아와 드러났다)
	if s.stagger > 0 then
		s.stagger -= dt
		if s.stagger <= 0 then
			s.stagger = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "back", mob = mob.id })
		end
		return true
	end
	-- ② 마르는 샘: 숨어 있는 동안
	local d = s.dry
	if d then
		local S = part(room, mob, "spring")
		d.t -= dt
		local n, on = Sand.onStones(g, mob, heroes)
		local need = Sand.need(heroes)
		if n >= need then
			d.on += dt
		else
			d.on = 0
		end
		d.sayT -= dt
		if d.sayT <= 0 then
			d.sayT = SAY
			table.insert(events, { type = "gim", k = "spring", mob = mob.id, on = on, n = math.min(1, d.on / S.hold), t = math.max(0, d.t), T = S.time, need = need }) -- (T = 전체 초: 다시 들어온 사람의 화면이 막대를 새로 그린다 — 2026-12-11)
		end
		if d.on >= S.hold then
			s.dry, s.springT = nil, S.every
			s.stagger = S.stagger.time
			mob.state, mob.t = "stagger", 0
			table.insert(events, { type = "gim", k = "wet", mob = mob.id, t = S.stagger.time })
		elseif d.t <= 0 then
			s.dry, s.springT = nil, S.every
			for _, h in heroes do
				if alive(h) then
					trueHit(events, h, mob, S.dmg)
				end
			end
			mob.state, mob.t, mob.rest = "idle", 0, 1.0
			table.insert(events, { type = "gim", k = "flood", mob = mob.id })
		end
		return true
	end
	-- ③ 검은 모래 표식
	local M = part(room, mob, "mark")
	if s.mark then
		local m = s.mark
		local h = heroes[m.id]
		if not (h and alive(h)) then
			clearMark(mob, events)
			s.markT = M.every
		else
			m.t -= dt
			if m.t <= 0 then
				local x, y = h.x, h.y
				for _, o in heroes do
					if alive(o) and math.abs(o.x - x) <= M.r + 5 and math.abs(o.y - y) <= M.up then
						room:hurtHero(events, o, mob, M.hit, false, false, "mark")
					end
				end
				table.insert(events, { type = "gim", k = "spike", mob = mob.id, hero = m.id, x = x, y = y, r = M.r })
				s.mark, s.markT = nil, M.every
			end
		end
	else
		s.markT -= dt
		if s.markT <= 0 then
			local pick = {}
			for id, h in heroes do
				if alive(h) then
					table.insert(pick, id)
				end
			end
			if #pick == 0 then
				s.markT = 3
			else
				table.sort(pick, function(a, b)
					return tostring(a) < tostring(b)
				end)
				local id = pick[room.rng:NextInteger(1, #pick)]
				s.mark = { id = id, t = M.time }
				table.insert(events, { type = "gim", k = "mark", mob = mob.id, hero = id, t = M.time, r = M.r })
			end
		end
	end
	-- ④ 샘이 마를 때가 됐다: 하던 패턴이 끝나 서 있을 때 숨는다
	s.springT -= dt
	if s.springT <= 0 and mob.state == "idle" then
		startDry(room, mob, heroes, events)
		return true
	end
	return false
end

-- 숨어 있는 동안은 맞지 않는다(직접 맞히는 것도 — sim/room.luau의 strike)
function Sand.immune(room, mob): boolean
	return mob.sand ~= nil and mob.sand.dry ~= nil
end

-- 받는 피해: 물이 돌아와 휘청이면 더
function Sand.dmgIn(room, mob, dmg: number): number
	local s = mob.sand
	if s and s.stagger > 0 then
		return math.max(1, math.floor(dmg * part(room, mob, "spring").stagger.mul + 0.5))
	end
	if s and s.dry then
		return 0
	end
	return dmg
end

-- 방을 떠나거나 싸움이 끝났다: 표식을 거둔다
function Sand.stop(room, mob, events)
	local s = mob and mob.sand
	if not s then
		return
	end
	clearMark(mob, events)
	s.dry = nil
	s.stagger = 0
end

return Sand
