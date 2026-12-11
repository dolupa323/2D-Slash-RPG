-- 깨어난 검은 뿔의 기믹(2026-12-10 S710 — 공방 design/weekboss.js의 gimmick.mod 'root' · 설계 design/leafPlan.js boss · 11지역 단풍 계곡 · 검은 발톱과 같은 급)
--  사용자 2026-12-10: (물음 「보스를 넣을까요?」에) "설계마치면 바로작업도 들어가"
--  · 뿌리 다시 감기(bind — 공통 기믹 · 못 풀면 거의 전멸): first초 뒤 · 그 뒤 every초마다(하던 패턴이 끝나 서 있을 때) 뿔이 울부짖는다(state "cry" — 맞지 않고 패턴을 쓰지 않는다 ·
--    그림 = 울음의 한 장). 방의 세 자리(sprouts — x)에 뿌리가 솟는다: 뿌리마다 누군가 그 곁(반폭 r · 바닥에서 up점 안)에 모두 합쳐 hold초 서 있으면 그 뿌리가 뿔을 감는다(감긴 뿌리는 그대로 ·
--    여럿이 한 뿌리에 서도 빨라지지 않는다). 살아 있는 사람의 수만큼(셋까지) 감기면 뿔이 휘청(stagger.time초 — 받는 피해 stagger.mul배 · 그림 = 쓰러짐의 한 장).
--    time초 안에 못 하면 「검은 울음」 — 살아 있는 사람마다 최대 체력의 dmg몫(트루 데미지)
--  · 붉은 낙인(brand — 나눠 맞기): 살아 있는 사람이 min명 이상일 때만 · first초 뒤 · 그 뒤 every초마다(울부짖지 않을 때) 한 사람에게 낙인(time초 — 그 사람을 따라간다) →
--    끝나는 순간 그 사람이 선 자리(반폭 r · 위아래 up)가 터진다: 그 안의 사람 수로 최대 체력의 pool몫을 나눠 맞는다(트루 — 혼자면 pool 그대로: 모여야 산다) ·
--    ban초 > 0이면(하드) 맞은 사람이 그동안 아무 회복도 받지 못한다(h.healBan — 물약 · 치유 · 지속 회복 · 흡혈이 모두 Hero.canHeal을 본다)
--  · 뿔의 분노(체력 20%)는 기믹이 아니라 phase(rage — 쉬는 틈이 짧아진다 · sim/room.luau)
--  화면에 보내는 것(events type "gim"): bind(울부짖음 · 초 · 뿌리 자리 · 반폭 · 필요한 수) · roots(뿌리마다 찬 몫 · 감긴 수 · 남은 초) · bound(감겼다 — 휘청) · cry(실패 — 검은 울음) ·
--   back(휘청이 끝남) · brand(낙인 — 사람 · 초 · 반폭) · burst(터짐 — 자리 · 반폭 · 나눈 사람 수) · unbrand(낙인이 거둬짐) — client/lune/rootView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)

local Root = {}
local SAY = 0.25 -- 뿌리의 찬 몫을 화면에 알리는 틈(초)

local function G(mob)
	return mob.def.story.gimmick
end

local function alive(h): boolean
	return h.alive and not h.inCine
end

function Root.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "root"
end

-- 하드의 수(gimmick.hard가 한 겹 덮는다 — 모래에 묻힌 검은 꼬리와 같은 법)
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
Root.part = part

function Root.init(room, boss)
	room.rootBoss = true
	local g = G(boss)
	boss.root = { bindT = g.bind.first, bind = nil, stagger = 0, brandT = g.brand.first, brand = nil }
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

-- 감아야 하는 뿌리의 수: 살아 있는 사람의 수(셋까지 · 적어도 하나)
function Root.need(g, heroes): number
	return math.clamp(aliveN(heroes), 1, #g.bind.sprouts)
end

-- 뿌리마다 곁(반폭 r · 바닥에서 up점 안)에 선 사람이 있나
function Root.onSprouts(g, mob, heroes): { boolean }
	local B = g.bind
	local on = {}
	for i, x in B.sprouts do
		on[i] = false
		for _, h in heroes do
			if alive(h) and math.abs(h.x - x) <= B.r and mob.y - h.y < (B.up or 24) and h.y <= mob.y + 4 then
				on[i] = true
				break
			end
		end
	end
	return on
end

local function clearBrand(mob, events)
	local s = mob.root
	if s.brand then
		table.insert(events, { type = "gim", k = "unbrand", mob = mob.id, hero = s.brand.id })
		s.brand = nil
	end
end

local function startBind(room, mob, heroes, events)
	local g, s = G(mob), mob.root
	local B = part(room, mob, "bind")
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "cry", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	clearBrand(mob, events)
	local fill = {}
	for i in g.bind.sprouts do
		fill[i] = 0
	end
	s.bind = { t = B.time, fill = fill, sayT = 0 }
	table.insert(events, { type = "gim", k = "bind", mob = mob.id, t = B.time, sprouts = g.bind.sprouts, r = g.bind.r, hold = g.bind.hold, need = Root.need(g, heroes) })
end

-- 보스의 걸음 앞에서(Room:stepBoss): 울부짖거나 휘청이면 true(패턴을 고르지 않는다)
function Root.boss(room, mob, heroes, dt: number, events): boolean
	local g, s = G(mob), mob.root
	-- ① 휘청(뿌리가 뿔을 다시 감았다)
	if s.stagger > 0 then
		s.stagger -= dt
		if s.stagger <= 0 then
			s.stagger = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "back", mob = mob.id })
		end
		return true
	end
	-- ② 뿌리 다시 감기: 울부짖는 동안
	local b = s.bind
	if b then
		local B = part(room, mob, "bind")
		b.t -= dt
		local on = Root.onSprouts(g, mob, heroes)
		local done = 0
		for i, f in b.fill do
			if f < B.hold and on[i] then
				f = math.min(B.hold, f + dt)
				b.fill[i] = f
			end
			if f >= B.hold then
				done += 1
			end
		end
		local need = Root.need(g, heroes)
		b.sayT -= dt
		if b.sayT <= 0 then
			b.sayT = SAY
			local n = {}
			for i, f in b.fill do
				n[i] = f / B.hold
			end
			table.insert(events, { type = "gim", k = "roots", mob = mob.id, on = on, n = n, done = done, t = math.max(0, b.t), T = B.time, need = need }) -- (T = 전체 초: 다시 들어온 사람의 화면이 막대를 새로 그린다 — 2026-12-11)
		end
		if done >= need then
			s.bind, s.bindT = nil, B.every
			s.stagger = B.stagger.time
			mob.state, mob.t = "stagger", 0
			table.insert(events, { type = "gim", k = "bound", mob = mob.id, t = B.stagger.time })
		elseif b.t <= 0 then
			s.bind, s.bindT = nil, B.every
			for _, h in heroes do
				if alive(h) then
					trueHit(events, h, mob, B.dmg)
				end
			end
			mob.state, mob.t, mob.rest = "idle", 0, 1.0
			table.insert(events, { type = "gim", k = "cry", mob = mob.id })
		end
		return true
	end
	-- ③ 붉은 낙인(나눠 맞기)
	local R = part(room, mob, "brand")
	if s.brand then
		local m = s.brand
		local h = heroes[m.id]
		if not (h and alive(h)) then
			clearBrand(mob, events)
			s.brandT = R.every
		else
			m.t -= dt
			if m.t <= 0 then
				local x, y = h.x, h.y
				local inside = {}
				for _, o in heroes do
					if alive(o) and math.abs(o.x - x) <= R.r + 5 and math.abs(o.y - y) <= R.up then
						table.insert(inside, o)
					end
				end
				local share = R.pool / math.max(1, #inside)
				for _, o in inside do
					trueHit(events, o, mob, share)
					if (R.ban or 0) > 0 and o.alive then
						o.healBan = math.max(o.healBan or 0, R.ban)
						o.healBanWhy = g.words.banWhy
					end
				end
				table.insert(events, { type = "gim", k = "burst", mob = mob.id, hero = m.id, x = x, y = y, r = R.r, n = #inside, ban = R.ban or 0 })
				s.brand, s.brandT = nil, R.every
			end
		end
	else
		s.brandT -= dt
		if s.brandT <= 0 then
			if aliveN(heroes) < (R.min or 2) then
				s.brandT = 3 -- (혼자면 낙인이 없다 — 둘이 되면 곧 온다)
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
				s.brand = { id = id, t = R.time }
				table.insert(events, { type = "gim", k = "brand", mob = mob.id, hero = id, t = R.time, r = R.r })
			end
		end
	end
	-- ④ 뿌리를 다시 감을 때가 됐다: 하던 패턴이 끝나 서 있을 때 울부짖는다
	s.bindT -= dt
	if s.bindT <= 0 and mob.state == "idle" then
		startBind(room, mob, heroes, events)
		return true
	end
	return false
end

-- 울부짖는 동안은 맞지 않는다(직접 맞히는 것도 — sim/room.luau의 strike)
function Root.immune(room, mob): boolean
	return mob.root ~= nil and mob.root.bind ~= nil
end

-- 받는 피해: 뿌리가 다시 감아 휘청이면 더
function Root.dmgIn(room, mob, dmg: number): number
	local s = mob.root
	if s and s.stagger > 0 then
		return math.max(1, math.floor(dmg * part(room, mob, "bind").stagger.mul + 0.5))
	end
	if s and s.bind then
		return 0
	end
	return dmg
end

-- 방을 떠나거나 싸움이 끝났다: 낙인을 거둔다
function Root.stop(room, mob, events)
	local s = mob and mob.root
	if not s then
		return
	end
	clearBrand(mob, events)
	s.bind = nil
	s.stagger = 0
end

return Root
