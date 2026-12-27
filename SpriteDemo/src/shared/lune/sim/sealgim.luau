-- 잠든 첫 용의 기믹 「만월의 숨」 · 「마지막 한 수」(2026-11-14 — 공방 design/weekboss.js의 gimmick.mod 'seal' · 설계 design/bossPlan.js firstdragon — 메이플 루시드 · 엘든 링 포르티삭스를 보고 짠 것)
--  사용자 2026-11-14: "이것도 다만들면 용암거인 이후 보스도 설계하고 만들고있어라 용암거인 이후는 공개는안하고 미리 만들어만 두자"
--  · 만월의 숨(moon): 싸움이 시작되고 first초 뒤 · 그 뒤 every초마다(하던 패턴이 끝난 뒤) 용이 날개를 펴고 달을 부른다(tell초 — 화면에 무덤돌 그림자 셋) →
--    그림자(safe — 점 · 너비 w) 밖에 선 사람은 최대 체력의 dmg몫(기믹 = 막을 수 없는 피해 — 각성기의 무적도 지나 들어간다: S872)
--  · 마지막 한 수(heart): 체력이 at이 되면 첫 용이 일어서며 갈비뼈가 열린다(time초 — state "open"). 그 앞에서는 체력이 at 아래로 내려가지 않는다.
--    열린 동안 보통의 피해는 닿지 않고 각성기만 닿는다: 각성기를 맞힌 사람마다 봉인 한 칸 · 그때 방에 있던 사람 수(최대 max)만큼 차면 첫 용이 다시 물 밑에 묶인다(격파).
--    못 채우면 봉인이 풀려 끝까지 싸운다(쉬는 틈 rest배). 각성기는 보스에서 한 번이라 언제 아껴 두느냐가 싸움이 된다
--  · 검은 맥박(pulse — 회복 금지 · 2026-11-27 사용자 "그리고 잔재에 회복금지패턴 재밌게넣어봐 기믹도넣고"): 싸움이 시작되고 first초 뒤 · 그 뒤 끝나고 every초마다(만월과 겹치지 않게 — 만월까지 gap초도 안 남았으면 만월 뒤로)
--    심장이 크게 뛰며(tell초 — 그동안 다른 패턴을 쓰지 않는다) 살아 있는 사람마다 「검은 핏줄」이 붙는다(time초). 핏줄이 붙은 사람은 아무 회복도 받지 못한다(물약 · 치유 기술 · 지속 회복 · 흡혈 — Hero.canHeal)
--    · beat초마다 심장이 핏줄로 최대 체력의 drain몫을 마신다(쓰러뜨리지는 않는다 — 1이 남는다 · 맞은 것이 아니라 무적 틈을 주지 않는다).
--    파훼 = 호수 물결 사이로 비치는 「달빛 줄기」(beams — start초부터 every초마다 하나씩 n개 · warn초 동안 가는 빛으로 예고 → lit초 동안 너비 w의 빛기둥): 빛기둥 안에 서면 핏줄이 타서 끊어진다.
--    다 끊으면 심장이 멎는다(choke — time초 맞지 않는 동작 없이 서 있고 받는 피해 mul배) · 못 끊은 사람이 남은 채 time이 다 되면 심장이 그 숨을 마셔 남은 사람마다 최대 체력의 gorge몫을 되찾는다.
--    체력 at에서 심장이 열리면(마지막 한 수) 맥박은 그대로 거둔다(벌칙 없이)
--  화면에 보내는 것(events type "gim"): wait(만월까지 남은 초 — 10초마다) · moon(예고 · 남은 초 · 안전한 자리) · moonhit · open(남은 초 · 채울 칸) · seal(찬 칸 · 누가) · sealed · fail ·
--    pulse(남은 초 · 핏줄이 붙은 사람들) · beam(자리 · 예고 · 빛나는 초 · 너비) · burn(끊어진 사람 · 남은 수) · drink(마신 양) · choke(멎은 초) · gorge(남은 사람 수) · pulseOff — client/lune/sealView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)
local Awaken = require(script.Parent.awaken)
local Buffs = require(script.Parent.buffs) -- (용사의 의지가 걸린 동안은 회복 금지가 걸리지 않는다 — 2026-12-01)
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local Seal = {}
Seal.CALL_END = 0.9 -- 예고의 마지막 몇 초에 숨을 뿜는 그림으로(state "moon" — 그 앞은 "mooncall": 날개를 펴고 달을 부르는 그림)

local G = GimKit.G

local alive = GimKit.alive

function Seal.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "seal"
end

function Seal.init(room, boss)
	room.sealBoss = true
	local P = G(boss).pulse
	boss.seal = { moonT = G(boss).moon.first, moon = nil, heart = nil, opened = false, got = {}, n = 0, need = 0, rage = false, pulseT = P and P.first or nil, pulse = nil, choke = nil }
end

-- ---------- 검은 맥박(회복 금지 — 2026-11-27) ----------
local function veins(p): number
	local n = 0
	for _ in p.veins do
		n += 1
	end
	return n
end

-- 핏줄이 떨어진다(끊어짐 · 쓰러짐 · 방을 떠남 · 끝남): 회복이 다시 된다
local function unlatch(h)
	h.healBan, h.healBanWhy = 0, nil
end

-- 맥박을 거둔다(심장이 열렸다 · 보스가 쓰러졌다 — 벌칙 없이)
function Seal.pulseStop(room, mob, events)
	local s = mob.seal
	if not (s and s.pulse) then
		return
	end
	for _, h in s.pulse.veins do
		unlatch(h)
	end
	s.pulse = nil
	if events then
		table.insert(events, { type = "gim", k = "pulseOff", mob = mob.id })
	end
end

local function pulseStart(room, mob, heroes, events)
	local s, g = mob.seal, G(mob)
	local P = g.pulse
	local p = { age = 0, beat = P.beat, veins = {}, beams = {}, nextBeam = P.beams.start, made = 0, freed = 0, released = false }
	local who = {}
	for _, h in heroes do
		if alive(h) then
			p.veins[h.id] = h
			if not Buffs.immune(h) then -- (용사의 의지 — 핏줄은 붙지만 그 3초 동안은 회복이 된다: 아래 맥박이 끝나고 다시 건다)
				h.healBan, h.healBanWhy = P.time + 1, g.words.banned
			end
			table.insert(who, h.id)
		end
	end
	s.pulse = p
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "pulse", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	table.insert(events, { type = "gim", k = "pulse", mob = mob.id, t = P.time, tell = P.tell, who = who })
end

-- 달빛 줄기의 자리: 방 안을 beams.step점 칸으로 나눈 자리 가운데 바로 앞 줄기에서 apart점 넘게 떨어진 곳 하나(없으면 아무 칸)
local function beamX(room, mob, B, prev: number?): number
	local lo, hi = (mob.a or 96) + B.w, (mob.b or 800) - B.w
	local spots, far = {}, {}
	local x = lo
	while x <= hi do
		table.insert(spots, x)
		if not prev or math.abs(x - prev) >= B.apart then
			table.insert(far, x)
		end
		x += B.step
	end
	local list = if #far > 0 then far else spots
	if #list == 0 then
		return (lo + hi) / 2
	end
	return list[room.rng:NextInteger(1, #list)]
end

-- 심장이 핏줄로 마신다: 쓰러뜨리지 않는다(1이 남는다) · 무적 틈을 주지 않는다(맞은 것이 아니다) · 시험용 무적 · 연출 중에는 마시지 않는다(각성기를 쓰는 동안에도 마신다 — S872)
local function drink(h, amount: number): number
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

-- 맥박이 뛰는 동안(보스의 걸음마다). 보스를 붙들어 두면(예고 · 멎은 심장) true
local function pulseTick(room, mob, heroes, dt: number, events): boolean
	local s, g = mob.seal, G(mob)
	local P, B = g.pulse, g.pulse.beams
	local p = s.pulse
	p.age += dt
	-- 쓰러졌거나 방을 떠난 사람의 핏줄은 떨어진다(일어나도 다시 붙지 않는다)
	local here = {}
	for _, h in heroes do
		here[h] = true
	end
	for id, h in p.veins do
		if not here[h] or not alive(h) then
			p.veins[id] = nil
			unlatch(h)
		else
			if not Buffs.immune(h) then -- (용사의 의지가 걸린 동안은 다시 걸지 않는다 — 끝나면 핏줄이 남아 있는 한 다시 걸린다 · 2026-12-01)
				h.healBan = math.max(h.healBan or 0, 0.5) -- (끝날 때까지 — 날파리의 물약 막힘처럼 방이 다시 건다)
				h.healBanWhy = h.healBanWhy or G(mob).words.banned
			end
		end
	end
	-- 달빛 줄기: 하나씩 · 예고(warn) → 빛기둥(lit)
	if p.made < B.n and p.age >= p.nextBeam then
		local x = beamX(room, mob, B, if #p.beams > 0 then p.beams[#p.beams].x else nil)
		table.insert(p.beams, { x = x, lit = p.age + B.warn, till = p.age + B.warn + B.lit })
		p.made += 1
		p.nextBeam += B.every
		table.insert(events, { type = "gim", k = "beam", mob = mob.id, x = x, warn = B.warn, lit = B.lit, w = B.w })
	end
	for _, b in p.beams do
		if p.age >= b.lit and p.age < b.till then
			for id, h in p.veins do
				if math.abs(h.x - b.x) <= B.w / 2 then
					p.veins[id] = nil
					unlatch(h)
					p.freed += 1
					table.insert(events, { type = "gim", k = "burn", mob = mob.id, who = id, name = h.name, left = veins(p), x = b.x })
				end
			end
		end
	end
	-- 핏줄이 다 끊어졌다: 심장이 멎는다(한 사람이라도 끊었을 때 — 모두 쓰러져 떨어진 것이면 그냥 끝)
	if next(p.veins) == nil then
		s.pulse = nil
		s.pulseT = P.every
		if p.freed > 0 then
			s.choke = P.choke.time
			room:bossSpotsOff(mob)
			mob.state, mob.t, mob.pat = "choke", 0, 0
			mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
			table.insert(events, { type = "gim", k = "choke", mob = mob.id, t = P.choke.time })
			return true
		end
		table.insert(events, { type = "gim", k = "pulseOff", mob = mob.id })
		return false
	end
	-- 맥박: beat초마다 핏줄로 마신다
	p.beat -= dt
	if p.beat <= 0 then
		p.beat += P.beat
		local sum = 0
		for _, h in p.veins do
			local d = drink(h, h.maxHp * P.drain)
			if d > 0 then
				sum += d
				table.insert(events, { type = "hurt", hero = h.id, dmg = d, hp = h.hp, from = mob.x, dead = false, soft = true })
			end
		end
		table.insert(events, { type = "gim", k = "drink", mob = mob.id, sum = sum })
	end
	-- 다 됐다: 남은 사람의 숨을 마셔 체력을 되찾는다
	if p.age >= P.time then
		local n = veins(p)
		for _, h in p.veins do
			unlatch(h)
		end
		s.pulse = nil
		s.pulseT = P.every
		local heal = math.floor(mob.maxHp * P.gorge * n + 0.5)
		mob.hp = math.min(mob.maxHp, mob.hp + heal)
		table.insert(events, { type = "gim", k = "gorge", mob = mob.id, n = n, heal = heal })
		return false
	end
	-- 예고: 심장이 크게 뛰는 동안은 서 있는다 → 그 뒤 패턴을 다시 고른다(맥박은 그대로 뛴다)
	if p.age < P.tell then
		mob.state = "pulse"
		return true
	elseif not p.released then
		p.released = true
		s.told = false -- (만월 시계가 다시 돈다 — 남은 초를 바로 알린다: S870)
		mob.state, mob.t, mob.rest = "idle", 0, 0.5
	end
	return false
end

-- 그 사람에게 핏줄이 붙어 있나(화면 · 시험)
function Seal.latched(mob, h): boolean
	local p = mob and mob.seal and mob.seal.pulse
	return p ~= nil and p.veins[h.id] ~= nil
end

-- 그 자리가 무덤돌 그림자 안인가
function Seal.safe(g, x: number): boolean
	for _, sx in g.moon.safe do
		if math.abs(x - sx) <= g.moon.w / 2 then
			return true
		end
	end
	return false
end

-- 기믹 동작(만월 · 열린 심장) 동안은 다른 패턴을 쓰지 않는다
function Seal.can(room, mob, p): boolean
	local s = mob.seal
	return not (s and (s.moon or s.heart))
end

-- 맞지 않는 때: 심장이 열린 동안(각성기만 닿는다 — Seal.awaken)
function Seal.immune(room, mob): boolean
	return mob.seal ~= nil and mob.seal.heart ~= nil
end

-- 받는 피해: 심장이 열리기 전에는 체력이 at 아래로 내려가지 않는다 · 열린 동안 0
function Seal.dmgIn(room, mob, dmg: number): number
	local s = mob.seal
	if not s then
		return dmg
	end
	if s.heart then
		return 0
	end
	if s.choke then
		dmg *= G(mob).pulse.choke.mul -- 심장이 멎은 동안 더 받는다(검은 맥박의 핏줄을 다 끊었다 — 2026-11-27)
	end
	if not s.opened then
		local floor = math.ceil(mob.maxHp * G(mob).heart.at)
		if mob.hp - dmg < floor then
			return math.max(0, mob.hp - floor)
		end
	end
	return dmg
end

-- 쉬는 틈의 배율(봉인이 풀린 뒤 몰아친다)
function Seal.haste(mob): number
	return if mob.seal and mob.seal.rage then G(mob).heart.rest or 1 else 1
end

-- 지금 모습(그 방에서 쓰러졌다가 다시 일어나 화면을 새로 그린 사람에게 — world.luau World.sendGim · 2026-12-26 S863). again = 소리 · 큰 말 없이 모습만
--  (2026-12-27 S870 — 전에는 열린 심장만 보냈다: 검은 맥박의 핏줄 · 달빛 줄기 · 만월의 그림자 · 멎은 심장 · 「만월까지 n초」도)
function Seal.now(mob): { any }
	local s, g = mob.seal, G(mob)
	if not s then
		return {}
	end
	if s.heart then
		return {
			{ type = "gim", k = "open", mob = mob.id, t = s.heart, need = s.need, again = true },
			{ type = "gim", k = "seal", mob = mob.id, n = s.n, need = s.need, again = true },
		}
	end
	if s.moon then
		return { { type = "gim", k = "moon", mob = mob.id, t = s.moon, T = g.moon.tell, safe = g.moon.safe, w = g.moon.w, again = true } }
	end
	local out = { { type = "gim", k = "wait", mob = mob.id, t = math.max(0, s.moonT), again = true } }
	local p = s.pulse
	if p then
		local P, who = g.pulse, {}
		for id in p.veins do
			table.insert(who, id)
		end
		table.insert(out, { type = "gim", k = "pulse", mob = mob.id, t = math.max(0, P.time - p.age), tell = math.max(0, P.tell - p.age), who = who, again = true })
		for _, b in p.beams do
			if p.age < b.till then
				table.insert(out, { type = "gim", k = "beam", mob = mob.id, x = b.x, warn = P.beams.warn, lit = P.beams.lit, w = P.beams.w, age = p.age - (b.lit - P.beams.warn), again = true })
			end
		end
	elseif s.choke then
		table.insert(out, { type = "gim", k = "choke", mob = mob.id, t = s.choke, again = true })
	end
	return out
end

-- 각성기가 열린 심장에 닿았다(sim/caster.luau Caster:strike — 그 타의 기술이 각성기일 때). 봉인을 다 채워 쓰러뜨렸으면 true
function Seal.awaken(room, mob, hero, skillId: string?): boolean
	local s = mob.seal
	if not (s and s.heart and Awaken.is(skillId)) or s.got[hero.id] then
		return false
	end
	s.got[hero.id] = true
	s.n += 1
	room.gimQ = room.gimQ or {}
	table.insert(room.gimQ, { type = "gim", k = "seal", mob = mob.id, n = s.n, need = s.need, who = hero.id, name = hero.name })
	if s.n < s.need then
		return false
	end
	-- 봉인이 다 찼다: 첫 용이 다시 물 밑에 묶인다(격파 — 남은 체력을 한 번에. 친 사람의 몫(MVP)에는 넣지 않는다)
	s.heart = nil
	s.sealed = true
	table.insert(room.gimQ, { type = "gim", k = "sealed", mob = mob.id })
	room:damageMob(mob, mob.hp, mob.x, nil)
	return true
end

-- 보스의 걸음 앞에서(Room:stepBoss): 기믹이 이끌면 true
function Seal.boss(room, mob, heroes, dt: number, events): boolean
	local s, g = mob.seal, G(mob)
	-- 심장이 열려 있다
	if s.heart then
		s.heart -= dt
		mob.state = "open"
		if s.heart <= 0 then
			s.heart = nil
			s.rage = true
			s.told = false -- (멈췄던 만월 시계가 다시 돈다 — 아래 choke와 같다)
			mob.state, mob.t, mob.rest = "idle", 0, 1.0
			table.insert(events, { type = "gim", k = "fail", mob = mob.id, n = s.n, need = s.need })
		end
		return true
	end
	-- 체력 at: 심장이 열린다(만월을 부르던 중이어도 거둔다)
	if not s.opened and mob.hp <= math.ceil(mob.maxHp * g.heart.at) then
		Seal.pulseStop(room, mob, events) -- (검은 맥박은 벌칙 없이 거둔다 · 멎은 심장도 — 2026-11-27)
		s.opened, s.moon, s.choke, s.pulseT = true, nil, nil, nil
		s.heart = g.heart.time
		s.got, s.n = {}, 0
		local n = 0
		for _, h in heroes do
			if alive(h) then
				n += 1
			end
		end
		s.need = math.clamp(n, 1, g.heart.max)
		room:bossSpotsOff(mob)
		mob.state, mob.t, mob.pat = "open", 0, 0
		mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
		table.insert(events, { type = "gim", k = "open", mob = mob.id, t = g.heart.time, need = s.need })
		return true
	end
	-- 멎은 심장(검은 맥박의 핏줄을 다 끊었다): 서 있기만 한다
	if s.choke then
		s.choke -= dt
		mob.state = "choke"
		if s.choke <= 0 then
			s.choke = nil
			-- 만월 시계는 심장이 멎은 동안(과 맥박이 시작되는 동안) 멈춰 있었다 → 다시 도는 때에 남은 초를 바로 알린다(2026-12-27 S870 사용자 "만월까지 남은시간 표시도 갑자기 5초였다가 10초로 늘어난다는데":
			--  전에는 화면만 계속 줄다가 10초마다 오는 알림에서 튀었다). 시계가 멈추는 것 자체는 그대로
			s.told = false
			mob.state, mob.t, mob.rest = "idle", 0, 0.8
			table.insert(events, { type = "gim", k = "pulseOff", mob = mob.id })
		end
		return true
	end
	-- 검은 맥박이 뛰는 중
	if s.pulse and pulseTick(room, mob, heroes, dt, events) then
		return true
	end
	-- 만월의 숨: 예고 중
	if s.moon then
		s.moon -= dt
		mob.state = if s.moon > Seal.CALL_END then "mooncall" else "moon"
		if s.moon <= 0 then
			s.moon = nil
			s.moonT = g.moon.every
			for _, h in heroes do
				if alive(h) and not Seal.safe(g, h.x) then
					Hero.noGrace(h) -- (맞은 직후의 무적으로 만월을 넘기지 못하게 — S872)
					local dmg = Hero.hurt(h, h.maxHp * g.moon.dmg, true, true) -- (기믹 = 트루 데미지 — 2026-11-05)
					if dmg > 0 then
						table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
					end
				end
			end
			mob.state, mob.t, mob.rest = "idle", 0, 1.0
			table.insert(events, { type = "gim", k = "moonhit", mob = mob.id })
		end
		return true
	end
	-- 만월까지의 시계(하던 패턴이 끝나 서 있을 때 부른다) · 화면에 남은 초를 처음 한 번 + 10초마다 알린다(늦게 들어온 사람도 「만월까지 n초」를 본다)
	local before = s.moonT
	s.moonT -= dt
	if not s.told or math.floor(before / 10) ~= math.floor(s.moonT / 10) then
		s.told = true
		table.insert(events, { type = "gim", k = "wait", mob = mob.id, t = math.max(0, s.moonT) })
	end
	-- 검은 맥박의 시계(맥박 · 멎은 심장이 끝난 뒤부터 센다): 만월까지 맥박이 다 뛸 틈(tell + time + gap)이 없으면 만월 뒤로 미룬다
	local P = g.pulse
	if P and s.pulseT and not s.pulse and not s.opened then
		s.pulseT -= dt
		if s.pulseT <= 0 and mob.state == "idle" then
			if s.moonT > P.time + P.gap then
				pulseStart(room, mob, heroes, events)
				return true
			end
			s.pulseT = math.max(0, s.moonT) + g.moon.tell + P.gap
		end
	end
	if s.moonT <= 0 and mob.state == "idle" and not s.pulse then
		s.moon = g.moon.tell
		room:bossSpotsOff(mob)
		mob.state, mob.t, mob.pat = "mooncall", 0, 0
		mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
		table.insert(events, { type = "gim", k = "moon", mob = mob.id, t = g.moon.tell, safe = g.moon.safe, w = g.moon.w })
		return true
	end
	return false
end

-- 화면(보스 바 아래 줄): 만월까지 남은 초 · 지금 무엇
function Seal.view(mob): (string, number)
	local s = mob.seal
	if not s then
		return "", 0
	end
	if s.heart then
		return "open", s.heart
	elseif s.moon then
		return "moon", s.moon
	end
	return "wait", s.moonT
end

return Seal
