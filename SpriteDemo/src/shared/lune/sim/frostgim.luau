-- 얼어붙은 검은 발톱의 기믹(2026-12-03 — 공방 design/weekboss.js의 gimmick.mod 'frost' · 설계 design/snowPlan.js boss · 8지역 얼음 산맥 · 잔재와 같은 급)
--  사용자 2026-12-03: "추가지역, 보스,스토리 개발해 … 잔재랑 동급 보스 추가"
--  · 꺼져 가는 화톳불(cold): 방의 추위가 every초마다 살아 있는 사람마다 한 칸씩 쌓인다(max칸이 되면 얼어붙어 최대 체력의 dmg몫 — 기믹 = 트루 데미지 · 칸은 0으로).
--    방 양쪽의 화톳불(fires의 x) 가운데 켜진 하나(lit) 곁(반폭 r)에 warm초 서 있으면 칸이 0으로 녹는다. swap초마다 켜진 쪽이 바뀐다(꺼진 쪽은 녹이지 못한다).
--    바뀌는 때 = 추위가 쌓이는 두 때의 한가운데(처음 swap + every/2초 — 35 · 65 · 95초 …: 쌓이는 때는 10 · 20 · 30초 …) · 두 시계는 += 로 밀리지 않는다
--    (2026-12-20 S812 — Discord 버그 제보 「얼어붙은 검은발톱」 · 의견 「검은발톱」 「5단계 되기 1초 전에 모닥불에 들어가면 얼어버린다」:
--     그 전 = 30초마다 불이 바뀌는 바로 그 걸음(또는 몇 걸음 뒤)에 칸이 쌓여, 켜진 불 곁에 서 있던 사람도 「꺼진 불 곁」으로 한 칸을 받았다 — 4칸이면 그 자리에서 얼어붙어 최대 체력의 60%)
--    얼음 감옥에 갇힌 동안은 칸이 쌓이지 않는다(움직이지 못해 불로 갈 수 없다 — 패턴에 맞지 않게 한 S712와 같은 까닭 · 2026-12-20 S812:
--     그 전 = 4칸에서 갇히면 갇힌 채 얼어붙고(60%) 감옥이 깨져(80%) 보스의 몸짓 없이 쓰러졌다)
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
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local Frost = {}

local G = GimKit.G

local alive = GimKit.alive

function Frost.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "frost"
end

-- 서리 낙인(brand — 하드만 · 2026-12-04 S619 — 사용자 "175보스는 힐금지 패턴같은거 엄청 살벌하게 넣어라 계속 무니 끼고 패턴다맞으면서 그냥 보스가 깨지잖아"):
--  first초 뒤 · 그 뒤 낙인이 모두 끝나고 every초마다 발톱이 울부짖고(tell초 — 패턴은 그대로 돈다) 살아 있는 사람마다 「서리 낙인」이 time초 붙는다.
--  낙인이 붙은 동안: 아무 회복도 받지 못한다(h.healBan — 물약 · 치유 기술 · 무니의 회복 · 지속 회복 · 흡혈이 모두 Hero.canHeal을 본다) ·
--   beat초마다 최대 체력의 drain몫을 얼음이 빼앗는다(쓰러뜨리지는 않는다 — 1이 남는다 · 맞은 것이 아니라 무적 틈을 주지 않는다) ·
--   보스의 패턴에 맞을 때마다 낙인이 add초 길어진다(최대 max초 — 「맞으면서 버티기」를 막는다). 용사의 의지로도 막지 못한다 [제가 정한 것 — 잔재의 검은 핏줄은 막힌다]
--  화면에 보내는 것: brandTell(예고 · 초) · brand(붙은 사람들 · 초) · brandAdd(길어짐 · 남은 초) · brandOff(풀림) — 숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local function brandOn(room, g): boolean
	if g.brand == nil then
		return false
	elseif g.brand.hard ~= true then
		return true
	end
	-- 하드인가: 주간의 셈(room.weekly.mode) · 없으면 방 이름(<방>#wh번호 · 연습 #wph번호 — sim/weekly.luau Weekly.ofKey와 같은 꼴)
	if room.weekly ~= nil and room.weekly.mode ~= nil then
		return room.weekly.mode == "hard"
	end
	return typeof(room.key) == "string" and string.match(room.key, "#wp?h%d+$") ~= nil
end

function Frost.init(room, boss)
	room.frostBoss = true
	local g = G(boss)
	boss.frost = {
		coldT = g.cold.every, cold = {}, warm = {}, lit = 1, swapT = g.cold.swap + g.cold.every / 2, told = false, -- (불이 바뀌는 때 = 쌓이는 두 때의 한가운데 — 위 머리 설명 · S812)
		prisonT = g.prison.first, prison = nil, chilled = {},
		brandT = nil, brandWait = g.brand ~= nil, brandTell = nil, branded = {}, beatT = 0, -- (brandWait: 하드인지는 첫 걸음에서 본다 — 기믹을 세울 때는 아직 room.weekly가 없다: Room.new가 Weekly.start를 나중에 부른다)
	}
end

-- 서리 낙인을 거둔다(그 사람)
local function unbrand(f, id, h, events, mob)
	f.branded[id] = nil
	if h then
		h.healBan, h.healBanWhy = 0, nil
	end
	table.insert(events, { type = "gim", k = "brandOff", mob = mob.id, hero = id })
end

-- 얼음이 체온을 빼앗는다: 쓰러뜨리지 않는다(1이 남는다) · 무적 틈을 주지 않는다 · 시험용 무적 · 연출 중에는 빼앗지 않는다(잔재의 맥박과 같다)
local function chillDrain(h, amount: number): number
	if not h.alive or h.god or h.inCine or h.inCheck then
		return 0
	end
	local dmg = math.min(math.max(1, math.floor(amount + 0.5)), h.hp - 1)
	if dmg <= 0 then
		return 0
	end
	h.hp -= dmg
	return dmg
end

-- 서리 낙인의 걸음(Frost.boss가 부른다)
local function brandTick(room, mob, heroes, dt: number, events)
	local g, f = G(mob), mob.frost
	local B = g.brand
	if f.brandWait then
		f.brandWait = nil
		if brandOn(room, g) then
			f.brandT = B.first
		end
	end
	if not f.brandT then
		return
	end
	if f.brandTell then
		f.brandTell -= dt
		if f.brandTell <= 0 then
			f.brandTell = nil
			local list = {}
			for id, h in heroes do
				if alive(h) then
					f.branded[id] = B.time
					h.healBan = math.max(h.healBan or 0, B.time)
					h.healBanWhy = g.words.brandWhy
					table.insert(list, id)
				end
			end
			f.beatT = B.beat
			table.insert(events, { type = "gim", k = "brand", mob = mob.id, heroes = list, t = B.time })
		end
	elseif next(f.branded) == nil then
		f.brandT -= dt
		if f.brandT <= 0 then
			f.brandT = B.every
			f.brandTell = B.tell
			table.insert(events, { type = "gim", k = "brandTell", mob = mob.id, t = B.tell })
		end
	end
	if next(f.branded) == nil then
		return
	end
	f.beatT -= dt
	local beat = f.beatT <= 0
	if beat then
		f.beatT += B.beat
	end
	for id, left in f.branded do
		local h = heroes[id]
		if not (h and alive(h)) then
			unbrand(f, id, h, events, mob)
		else
			left -= dt
			if left <= 0 then
				unbrand(f, id, h, events, mob)
			else
				f.branded[id] = left
				h.healBan = math.max(h.healBan or 0, left) -- (방이 걸음마다 다시 건다 — 달의 축복으로 빨리 줄어도 낙인이 남은 동안은 막힌다)
				h.healBanWhy = g.words.brandWhy
				if beat then
					local d = chillDrain(h, h.maxHp * B.drain)
					if d > 0 then
						table.insert(events, { type = "hurt", hero = h.id, dmg = d, hp = h.hp, from = mob.x, dead = false, soft = true })
					end
				end
			end
		end
	end
end

-- 낙인이 붙은 사람이 패턴에 맞았다(Room:hurtHero가 부른다 — landed = 정말 맞았다): 낙인이 add초 길어진다(최대 max초)
function Frost.brandHit(room, mob, h, landed: boolean, events)
	local f = mob.frost
	local left = f and f.branded[h.id]
	if not (left and landed and h.alive) then
		return
	end
	local B = G(mob).brand
	local t = math.min(B.max, left + B.add)
	f.branded[h.id] = t
	h.healBan = math.max(h.healBan or 0, t)
	table.insert(events, { type = "gim", k = "brandAdd", mob = mob.id, hero = h.id, t = t, add = t - left })
end

-- 켜진 화톳불의 x(방의 왼쪽 끝 · 오른쪽 끝 — 설계의 fires)
function Frost.fireX(g, lit: number): number
	return g.cold.fires[lit] or g.cold.fires[1]
end

-- 그 사람이 켜진 화톳불 곁에 있는가
function Frost.nearFire(g, lit: number, h): boolean
	return math.abs(h.x - Frost.fireX(g, lit)) <= g.cold.r
end

local trueHit = GimKit.trueHit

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

-- 지금 모습(방에서 다시 일어나 화면을 새로 그린 사람에게 서버가 보낸다 — world.luau World.sendGim · 2026-12-26 S861):
--  켜진 화톳불 · 사람마다의 추위 칸 · 갇힌 사람(남은 초 · 녹은 몫) · 서리 낙인이 붙은 사람(남은 초). 아직 첫 걸음 전이면(told = false) 빈 목록 — 곧 fire가 간다
function Frost.now(mob): { any }
	local g, f = G(mob), mob.frost
	local out = {}
	if not f or not f.told then
		return out
	end
	table.insert(out, { type = "gim", k = "fire", mob = mob.id, lit = f.lit, x = Frost.fireX(g, f.lit), t = f.swapT, r = g.cold.r })
	local list = {}
	for id, n in f.cold do
		list[tostring(id)] = n
	end
	table.insert(out, { type = "gim", k = "cold", mob = mob.id, n = list, max = g.cold.max, t = f.coldT })
	local p = f.prison
	if p then
		table.insert(out, { type = "gim", k = "prison", mob = mob.id, hero = p.id, x = p.x, y = p.y, t = p.t, need = g.prison.need })
		table.insert(out, { type = "gim", k = "rescue", mob = mob.id, hero = p.id, n = math.min(1, p.got / g.prison.need) })
	end
	for id, left in f.branded do
		table.insert(out, { type = "gim", k = "brandAdd", mob = mob.id, hero = id, t = left, add = 0 })
	end
	return out
end

-- 보스의 걸음 앞에서(Room:stepBoss — 패턴은 그대로 돈다: 늘 false)
function Frost.boss(room, mob, heroes, dt: number, events): boolean
	local g, f = G(mob), mob.frost
	local C, P = g.cold, g.prison
	-- ① 화톳불: swap초마다 켜진 쪽이 바뀐다(처음 한 번 + 바뀔 때마다 알린다)
	f.swapT -= dt
	if f.swapT <= 0 then
		f.swapT += C.swap -- (+= — 쌓이는 시계와 어긋나 밀리지 않게 · S812)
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
		f.coldT += C.every -- (+= — 불이 바뀌는 때와 늘 5초씩 떨어져 있게 · S812)
		local list = {}
		for id, h in heroes do
			if alive(h) then
				if not Frost.nearFire(g, f.lit, h) and (h.iced or 0) <= 0 then -- (얼음 감옥에 갇힌 동안은 쌓이지 않는다 — S812)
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
		if not (h and heroes[p.id] == h and alive(h)) then -- (방을 나간 사람도 — 2026-12-31 S922: 문으로 나간 뒤에도 붙들려 있다가 다른 맵에서 체력의 80%를 잃었다)
			if h and heroes[p.id] ~= h then
				h.iced = 0
			end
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
	-- ⑥ 서리 낙인(하드만 — 2026-12-04 S619)
	brandTick(room, mob, heroes, dt, events)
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
	for id in f.branded do
		unbrand(f, id, room.heroes and room.heroes[id] or nil, events, mob) -- (서리 낙인 — 회복 금지를 바로 푼다 · 2026-12-04 S619)
	end
	f.brandTell = nil
end

return Frost
