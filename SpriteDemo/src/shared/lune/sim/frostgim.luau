-- 얼어붙은 검은 발톱의 기믹(2026-12-03 — 공방 design/weekboss.js의 gimmick.mod 'frost' · 설계 design/snowPlan.js boss · 8지역 얼음 산맥 · 잔재와 같은 급)
--  사용자 2026-12-03: "추가지역, 보스,스토리 개발해 … 잔재랑 동급 보스 추가"
--  · 꺼져 가는 화톳불(cold): 방의 추위가 every초마다 살아 있는 사람마다 한 칸씩 쌓인다(max칸이 되면 얼어붙어 최대 체력의 dmg몫 — 기믹 = 트루 데미지 · 칸은 0으로).
--    방 양쪽의 화톳불(fires의 x) 가운데 켜진 하나(lit) 곁(반폭 r)에 warm초 서 있으면 칸이 0으로 녹는다. swap초마다 켜진 쪽이 바뀐다(꺼진 쪽은 녹이지 못한다).
--  · 얼음 감옥(prison): first초 뒤 · 그 뒤 every초마다 살아 있는 사람 하나가 time초 동안 얼음에 갇힌다(h.iced — 움직이지도 기술을 쓰지도 못한다: 화면은 몸을 그 자리에 묶고
--    서버는 기술을 받지 않는다). 다른 사람이 그 곁(가로 near · 세로 nearUp)에 모두 합쳐 need초 서 있으면 얼음이 녹아 풀린다.
--    못 풀면 time이 끝날 때 얼음이 깨지며 최대 체력의 dmg몫(트루 데미지). 살아 있는 사람이 min보다 적으면(혼자) 가두지 않는다(풀어 줄 사람이 없다).
--    [제가 정한 것 — 설계의 「다른 사람이 얼음을 두 번 치면 풀린다」 대신: 얼음 덩이를 맞힐 몬스터로 따로 세우면 새 그림 · 판정이 들고 폰에서 겨누기 어렵다 → 곁에 서는 것으로(화톳불과 같은 법)]
--  · 얼어붙음(chill — 패턴 「서리 숨」 등 chill초가 적힌 패턴에 맞으면): h.frost초(상태 이상 — Buffs.AILS: 용사의 의지로 풀고 · 달의 축복이 줄인다).
--    걸음이 느려진다(화면 — 서버가 "chill"로 알린다 · 풀리면 "thaw"). [제가 정한 것 — 설계의 「기술이 느리다」는 넣지 않았다: 기술의 빠르기는 서버와 화면이 따로 세는 값이라 두 곳이 어긋나기 쉽다]
--  · 발톱의 포효(체력 25%)는 기믹이 아니라 phase(rage — 쉬는 틈이 짧아진다 · sim/room.luau)
--  화면에 보내는 것(events type "gim"): fire(켜진 쪽 · 다음 바뀌기까지) · cold(사람마다 칸) · warm(녹음) · freeze(얼어붙어 맞음) · prison(갇힘) · rescue(녹는 몫) · free(풀림) · shatter(깨짐) ·
--   chill(얼어붙음 · 초) · thaw(풀림) — client/lune/frostView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)
local Buffs = require(script.Parent.buffs)

local Frost = {}

local function G(mob)
	return mob.def.story.gimmick
end

local function alive(h): boolean
	return h.alive and not h.inCine
end

function Frost.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "frost"
end

function Frost.init(room, boss)
	room.frostBoss = true
	local g = G(boss)
	boss.frost = {
		coldT = g.cold.every, cold = {}, warm = {}, lit = 1, swapT = g.cold.swap, told = false,
		prisonT = g.prison.first, prison = nil, chilled = {},
	}
end

-- 켜진 화톳불의 x(방의 왼쪽 끝 · 오른쪽 끝 — 설계의 fires)
function Frost.fireX(g, lit: number): number
	return g.cold.fires[lit] or g.cold.fires[1]
end

-- 그 사람이 켜진 화톳불 곁에 있는가
function Frost.nearFire(g, lit: number, h): boolean
	return math.abs(h.x - Frost.fireX(g, lit)) <= g.cold.r
end

local function trueHit(events, h, mob, frac: number)
	local dmg = Hero.hurt(h, h.maxHp * frac, true) -- (기믹 = 트루 데미지)
	if dmg > 0 then
		table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
	end
end

local function freePrison(room, mob, events, k: string)
	local f = mob.frost
	local p = f.prison
	if not p then
		return
	end
	f.prison = nil
	f.prisonT = G(mob).prison.every
	local h = p.h
	if h then
		h.iced = 0
	end
	table.insert(events, { type = "gim", k = k, mob = mob.id, hero = p.id })
end

-- 보스의 걸음 앞에서(Room:stepBoss — 패턴은 그대로 돈다: 늘 false)
function Frost.boss(room, mob, heroes, dt: number, events): boolean
	local g, f = G(mob), mob.frost
	local C, P = g.cold, g.prison
	-- ① 화톳불: swap초마다 켜진 쪽이 바뀐다(처음 한 번 + 바뀔 때마다 알린다)
	f.swapT -= dt
	if f.swapT <= 0 then
		f.swapT = C.swap
		f.lit = if f.lit == 1 then 2 else 1
		f.told = false
	end
	if not f.told then
		f.told = true
		table.insert(events, { type = "gim", k = "fire", mob = mob.id, lit = f.lit, x = Frost.fireX(g, f.lit), t = f.swapT, r = C.r })
	end
	-- ② 녹이기: 켜진 화톳불 곁에 warm초
	for id, h in heroes do
		if alive(h) and Frost.nearFire(g, f.lit, h) then
			f.warm[id] = (f.warm[id] or 0) + dt
			if f.warm[id] >= C.warm and (f.cold[id] or 0) > 0 then
				f.cold[id] = 0
				table.insert(events, { type = "gim", k = "warm", mob = mob.id, hero = id })
			end
		else
			f.warm[id] = 0
		end
	end
	-- ③ 추위가 쌓인다(곁에서 녹이는 중인 사람은 쌓이지 않는다)
	f.coldT -= dt
	if f.coldT <= 0 then
		f.coldT = C.every
		local list = {}
		for id, h in heroes do
			if alive(h) then
				if not Frost.nearFire(g, f.lit, h) then
					f.cold[id] = (f.cold[id] or 0) + 1
					if f.cold[id] >= C.max then
						f.cold[id] = 0
						trueHit(events, h, mob, C.dmg)
						table.insert(events, { type = "gim", k = "freeze", mob = mob.id, hero = id })
					end
				end
				list[tostring(id)] = f.cold[id] or 0
			end
		end
		table.insert(events, { type = "gim", k = "cold", mob = mob.id, n = list, max = C.max, t = C.every })
	end
	-- ④ 얼음 감옥
	local p = f.prison
	if p then
		local h = p.h
		p.t -= dt
		if not (h and alive(h)) then
			freePrison(room, mob, events, "free")
		else
			h.iced = math.max(p.t, 0.05)
			local near = false
			for id, o in heroes do
				if id ~= p.id and alive(o) and (o.iced or 0) <= 0 and math.abs(o.x - p.x) <= P.near and math.abs(o.y - p.y) <= P.nearUp then
					near = true
					break
				end
			end
			if near then
				p.got += dt
				p.sayT -= dt
				if p.sayT <= 0 then
					p.sayT = 0.25
					table.insert(events, { type = "gim", k = "rescue", mob = mob.id, hero = p.id, n = math.min(1, p.got / P.need) })
				end
			end
			if p.got >= P.need then
				freePrison(room, mob, events, "free")
			elseif p.t <= 0 then
				trueHit(events, h, mob, P.dmg)
				freePrison(room, mob, events, "shatter")
			end
		end
	else
		f.prisonT -= dt
		if f.prisonT <= 0 then
			local pick = {}
			for id, h in heroes do
				if alive(h) and (h.iced or 0) <= 0 then
					table.insert(pick, id)
				end
			end
			if #pick < P.min then
				f.prisonT = 5 -- (혼자 남았다 — 풀어 줄 사람이 생기면 다시 본다)
			else
				table.sort(pick, function(a, b)
					return tostring(a) < tostring(b)
				end)
				local id = pick[room.rng:NextInteger(1, #pick)]
				local h = heroes[id]
				f.prison = { id = id, h = h, x = h.x, y = h.y, t = P.time, got = 0, sayT = 0 }
				h.iced = P.time
				table.insert(events, { type = "gim", k = "prison", mob = mob.id, hero = id, x = h.x, y = h.y, t = P.time, need = P.need })
			end
		end
	end
	-- ⑤ 얼어붙음이 끝났거나 풀렸다(용사의 의지) — 화면의 느린 걸음을 바로 거둔다
	for id in f.chilled do
		local h = heroes[id]
		if not h or (h.frost or 0) <= 0 then
			f.chilled[id] = nil
			table.insert(events, { type = "gim", k = "thaw", mob = mob.id, hero = id })
		end
	end
	return false
end

-- 패턴에 맞았다(Room:hurtHero가 부른다): 그 패턴에 chill초가 적혀 있으면 얼어붙음(용사의 의지가 걸린 동안은 걸리지 않는다)
function Frost.chill(room, mob, h, patId: string?, events)
	if not (mob.frost and patId and h.alive) then
		return
	end
	local secs = nil
	for _, p in mob.def.story.patterns or {} do
		if p.id == patId then
			secs = p.chill
			break
		end
	end
	if not secs or secs <= 0 or Buffs.immune(h) then
		return
	end
	h.frost = math.max(h.frost or 0, secs)
	mob.frost.chilled[h.id] = true
	table.insert(events, { type = "gim", k = "chill", mob = mob.id, hero = h.id, t = secs, resist = Buffs.resist(h) })
end

-- 방을 떠나거나 싸움이 끝났다: 갇힌 사람을 풀고 얼어붙음을 거둔다
function Frost.stop(room, mob, events)
	local f = mob and mob.frost
	if not f then
		return
	end
	if f.prison then
		freePrison(room, mob, events, "free")
	end
	for id in f.chilled do
		f.chilled[id] = nil
		table.insert(events, { type = "gim", k = "thaw", mob = mob.id, hero = id })
	end
end

return Frost
