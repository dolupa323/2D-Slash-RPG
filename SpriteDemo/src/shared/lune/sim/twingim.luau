-- 쌍둥이 보스(2026-11-14 — 「쌍둥이 수문장」: 공방 design/weekboss.js의 gimmick.mod 'twin' · 설계 design/bossPlan.js)
--  사용자 2026-11-14: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  같은 종류의 보스 둘이 한 방에 선다(공방 export가 장면의 bosses에 둘을 넣는다 — 서로 마주 본다). 둘은 저마다 패턴을 고른다(겹쳐 쓰기 — 사마귀 군주).
--  · 하나가 쓰러지면 남은 쪽에게 시계(revive초)가 걸린다. 그 안에 남은 쪽도 쓰러뜨리면 격파(Weekly.cleared).
--  · 못 하면 남은 쪽이 쓰러진 짝을 일으켜 세운다 — 짝은 최대 체력의 hp몫으로 다시 선다(남은 쪽은 포효 — 그동안 때릴 틈).
--  · 시계가 도는 동안 남은 쪽은 짝의 물빛까지 받아 쉬는 틈이 haste배(오른스타인과 스모우의 둘째 판을 짧게).
--  2026-11-27 사용자 "쌍둥이 수문장, 종지기, 묵은 세머리도 퀘스트와 스토리와 정확하게 이어져야하고 패턴도 독창적인 기막과 파훼하는 재미가 있어야해" — 둘을 더했다:
--  · 맞부딪히는 물막이(clash): first초 뒤 · 그 뒤 every초마다(둘 다 서 있고 하던 것이 끝났을 때) 둘이 저마다 제 쪽 벽으로 물러섰다가(back초) 웅크리고(tell초)
--    서로를 향해 동시에 내달린다(speed). 달리는 몸에 닿은 사람은 세기 hit로 맞고 그 수문장은 거기서 멈춘다. 둘이 다 달리는 채로 near점 안에 닿으면 맞부딪혀
--    둘 다 stun초 한 무릎(state "reel" — 받는 피해 mul배). 파훼 = 가운데에 서 있다가 마지막에 뛰어넘는다(발이 up점보다 높으면 넘어간다)
--  · 수문 잠그기(lock): 짝이 쓰러져 시계가 도는 동안 쓰러진 수문장 곁(r점 안 · 같은 바닥)에 선 사람 수만큼 빨리 잠근다(한 사람 need초) → 잠긴 수문장은 다시 서지 못한다
--    (남은 쪽만 쓰러뜨리면 격파 · 남은 쪽은 끝까지 몰아친다 — solo)
--  화면에 보내는 것(events type "gim"): alone · revive · twinclear · clash(phase back · tell · run — 양 끝 · 남은 초) · clashed(맞부딪힌 자리 · 초) · stop(한쪽이 사람에게 부딪혀 멈춤) ·
--   lock(잠그는 몫 0~1) · locked — client/lune/twinView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local Twin = {}
local HERO_W = 5

local G = GimKit.G

function Twin.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "twin"
end

function Twin.init(room, boss)
	room.twinBoss = true
	boss.twin = true
	local c = G(boss).clash
	if c and not room.clash then
		room.clash = { st = "wait", t = c.first or c.every or 20 }
	end
end

-- 짝(같은 종류의 다른 보스)
function Twin.mate(room, mob)
	for _, b in room.bosses or {} do
		if b ~= mob and b.kind == mob.kind then
			return b
		end
	end
	return nil
end

local function up(b): boolean
	return b.state ~= "dead" and b.state ~= "gone" and b.hp > 0
end

local function pair(room)
	local a, b = nil, nil
	for _, m in room.bosses or {} do
		if m.twin then
			if not a then
				a = m
			elseif not b then
				b = m
			end
		end
	end
	if a and b and b.homeX < a.homeX then
		a, b = b, a -- a = 왼쪽(처음 자리) · b = 오른쪽
	end
	return a, b
end

-- 맞부딪히기를 거둔다(하나가 쓰러졌다 · 싸움이 끝났다): 둘 다 하던 것을 놓는다
local function clashOff(room)
	local c = room.clash
	if not c then
		return
	end
	for _, m in room.bosses or {} do
		if m.twin and m.clashing then
			m.clashing, m.clashRun = nil, nil
			if up(m) and m.state ~= "reel" then
				m.state, m.t, m.rest = "idle", 0, 0.6
			end
		end
	end
	local g = nil
	for _, m in room.bosses or {} do
		if m.twin then
			g = G(m).clash
		end
	end
	c.st, c.t = "wait", (g and g.every) or 20
end

-- 하나가 쓰러졌다(Room:damageMob이 부른다). 짝이 살아 있으면 짝에게 시계를 걸고 true(아직 격파가 아니다) · 둘 다 쓰러졌으면 false(격파)
function Twin.down(room, mob): boolean
	local mate = Twin.mate(room, mob)
	room.gimQ = room.gimQ or {}
	clashOff(room)
	mob.reel = 0
	if mate and up(mate) then
		mate.alone, mate.aloneOf = G(mob).revive, mob
		mob.aloneOf, mob.alone = nil, nil
		mob.lock, mob.locked, mob.lockSent = 0, false, 0
		table.insert(room.gimQ, { type = "gim", k = "alone", mob = mate.id, down = mob.id, t = G(mob).revive })
		return true
	end
	if mate then
		mate.alone, mate.aloneOf, mate.solo = nil, nil, nil
	end
	table.insert(room.gimQ, { type = "gim", k = "twinclear", mob = mob.id })
	return false
end

-- 쉬는 틈의 배(sim/room.luau의 rageOf가 곱한다): 짝을 잃고 홀로 남은 동안 haste배(잠근 뒤에도 — solo)
function Twin.haste(mob): number
	if (mob.alone or mob.solo) and Twin.is(mob) then
		return G(mob).haste or 1
	end
	return 1
end

-- 받는 피해: 맞부딪혀 한 무릎 꿇은 동안 mul배
function Twin.dmgIn(room, mob, dmg: number): number
	local c = G(mob).clash
	if c and (mob.reel or 0) > 0 then
		return math.max(1, math.floor(dmg * (c.mul or 1) + 0.5))
	end
	return dmg
end

-- 다가갈 자리(Room:stepBoss — 걷는 때): 짝이 서 있으면 저마다 제 쪽에서(처음 자리가 왼쪽인 수문장 = 사람의 왼쪽 · 오른쪽 = 오른쪽) keep만큼 떨어진 곳 —
--  둘이 한 자리에 겹쳐 하나로 보이지 않게 · 협공(2026-11-14 공방 시험 탭에서 둘이 겹쳐 하나만 보였다). 짝이 없으면 nil(보통 보스처럼 다가간다)
function Twin.goal(room, mob, target): number?
	local mate = Twin.mate(room, mob)
	if not (mate and up(mate) and target) then
		return nil
	end
	local side = if mob.homeX < mate.homeX then -1 elseif mob.homeX > mate.homeX then 1 else (if mob.id < mate.id then -1 else 1)
	return math.clamp(target.x + side * mob.def.story.keep, mob.a, mob.b)
end

-- 맞부딪히기에 쓰는 패턴(돌진의 그림 — 예고 · 내달리기): 패턴 dash의 차례
local function dashIdx(mob): number
	for i, p in mob.def.story.patterns or {} do
		if p.dash then
			return i
		end
	end
	return 0
end

-- 보스의 걸음 앞에서(Room:stepBoss): 맞부딪히기 · 한 무릎이 이끌면 true(그 걸음은 여기서 끝 — 움직임은 Twin.tick이)
function Twin.boss(room, mob, heroes, dt: number, events): boolean
	if (mob.reel or 0) > 0 then
		mob.reel -= dt
		mob.state = "reel"
		if mob.reel <= 0 then
			mob.reel = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "up", mob = mob.id })
		end
		return true
	end
	return mob.clashing == true
end

local function inBody(mob, h, up_: number): boolean
	local hw = mob.def.body and mob.def.body[1] / 2 or 24
	return h.alive and not h.inCine and math.abs(h.x - mob.x) <= hw + HERO_W and mob.y - h.y < up_ and h.y <= mob.y + 4
end

-- 맞부딪히기의 한 걸음(Twin.tick이 부른다)
local function stepClash(room, heroes, dt: number, events)
	local c = room.clash
	local a, b = pair(room)
	if not (a and b) then
		return
	end
	local g = G(a).clash
	if not (up(a) and up(b)) or a.alone or b.alone or a.solo or b.solo then
		if c.st ~= "wait" then
			clashOff(room)
		end
		return
	end
	if c.st == "wait" then
		if (a.reel or 0) > 0 or (b.reel or 0) > 0 then
			return
		end
		c.t -= dt
		local free = function(m)
			return m.state == "idle" or m.state == "run"
		end
		if c.t <= 0 and free(a) and free(b) then
			-- 시작: 둘 다 하던 것을 놓고 제 쪽 벽으로 물러선다
			for _, m in { a, b } do
				room:bossSpotsOff(m)
				m.clashing, m.clashRun, m.clashHit = true, nil, {}
				m.chain, m.chainPat, m.quick, m.alt = nil, 0, 1, 0
				m.state, m.t, m.pat = "run", 0, 0
			end
			c.st, c.t = "back", g.back
			table.insert(events, { type = "gim", k = "clash", mob = a.id, mate = b.id, phase = "back", t = g.back + g.tell, l = a.a, r = b.b })
		end
		return
	end
	if c.st == "back" then
		c.t -= dt
		for _, m in { a, b } do
			local wall = if m == a then m.a else m.b
			local left = math.max(0.05, c.t + dt)
			local d = wall - m.x
			m.dir = if d < 0 then -1 elseif d > 0 then 1 else m.dir
			m.x = math.clamp(m.x + d * math.min(1, dt / left), m.a, m.b)
			m.state = "run"
		end
		if c.t <= 0 then
			c.st, c.t = "tell", g.tell
			for _, m in { a, b } do
				m.dir = if m == a then 1 else -1
				m.pat, m.t, m.state = dashIdx(m), 0, if dashIdx(m) > 0 then "tell" else "idle"
			end
			table.insert(events, { type = "gim", k = "clash", mob = a.id, mate = b.id, phase = "tell", t = g.tell, l = a.x, r = b.x })
		end
		return
	end
	if c.st == "tell" then
		c.t -= dt
		if c.t <= 0 then
			c.st = "run"
			for _, m in { a, b } do
				m.clashRun, m.t = true, 0
				m.state = if dashIdx(m) > 0 then "dash" else "run"
			end
			table.insert(events, { type = "gim", k = "clash", mob = a.id, mate = b.id, phase = "run", l = a.x, r = b.x })
		end
		return
	end
	-- 내달린다: 사람에게 부딪히면 그 자리에서 선다 · 둘이 다 달리는 채로 닿으면 맞부딪힌다
	for _, m in { a, b } do
		if m.clashRun then
			m.x = math.clamp(m.x + m.dir * g.speed * dt, m.a, m.b)
			for id, h in heroes do
				if not m.clashHit[id] and inBody(m, h, g.up) then
					m.clashHit[id] = true
					room:hurtHero(events, h, m, g.hit)
					m.clashRun = false -- 부딪혀 선다(물막이는 사람을 밀고 지나가지 않는다)
					table.insert(events, { type = "gim", k = "stop", mob = m.id, x = m.x })
					break
				end
			end
		end
	end
	local gap = math.abs(b.x - a.x)
	if gap <= g.near or a.x >= b.x then
		if a.clashRun and b.clashRun then
			-- 맞부딪혔다: 둘 다 한 무릎(받는 피해 mul배)
			local mid = (a.x + b.x) / 2
			for _, m in { a, b } do
				m.clashing, m.clashRun = nil, nil
				m.reel, m.state, m.t = g.stun, "reel", 0
			end
			c.st, c.t = "wait", g.every
			table.insert(events, { type = "gim", k = "clashed", mob = a.id, mate = b.id, x = mid, t = g.stun })
			return
		end
		a.clashRun, b.clashRun = false, false
	end
	if not a.clashRun and not b.clashRun then
		-- 둘 다 섰다(사람에게 부딪혔다): 끝 — 잠깐 굳어 있다가 다시 고른다
		for _, m in { a, b } do
			m.clashing = nil
			m.state, m.t, m.rest = "idle", 0, 0.8
		end
		c.st, c.t = "wait", g.every
	end
end

-- 수문 잠그기의 한 걸음: 쓰러진 수문장 곁에 선 사람 수만큼
local function stepLock(room, b, heroes, dt: number, events)
	local m = b.aloneOf
	local L = G(b).lock
	if not (L and m) or m.locked then
		return
	end
	local n = 0
	for _, h in heroes do
		if h.alive and not h.inCine and math.abs(h.x - m.x) <= L.r and math.abs(h.y - m.y) <= 24 then
			n += 1
		end
	end
	if n <= 0 then
		return
	end
	m.lock = (m.lock or 0) + dt * n
	local p = math.clamp(m.lock / L.need, 0, 1)
	if p >= 1 then
		-- 잠갔다: 쓰러진 수문장은 다시 서지 못한다 · 남은 쪽의 시계는 멈추고 끝까지 몰아친다
		m.locked = true
		b.alone, b.aloneOf, b.solo = nil, nil, true
		table.insert(events, { type = "gim", k = "locked", mob = m.id, by = b.id })
	elseif p - (m.lockSent or 0) >= 0.1 then
		m.lockSent = p
		table.insert(events, { type = "gim", k = "lock", mob = m.id, p = p })
	end
end

-- 지금 모습(방에서 되살아나 화면을 새로 그린 사람에게 — sim/gimNow.luau · 2026-12-27 S870): 홀로 남은 쪽의 시계 · 잠그는 몫 · 잠긴 수문장 · 맞부딪히는 물막이
function Twin.now(mob, room): { any }
	local out = {}
	if mob.alone and mob.aloneOf then
		local g = G(mob)
		table.insert(out, { type = "gim", k = "alone", mob = mob.id, down = mob.aloneOf.id, t = math.max(0, mob.alone), T = g.revive })
		if g.lock and (mob.aloneOf.lock or 0) > 0 then
			table.insert(out, { type = "gim", k = "lock", mob = mob.aloneOf.id, p = math.clamp(mob.aloneOf.lock / g.lock.need, 0, 1) })
		end
	elseif mob.solo then
		local mate = Twin.mate(room, mob)
		if mate and mate.locked then
			table.insert(out, { type = "gim", k = "locked", mob = mate.id, by = mob.id })
		end
	end
	local c = room.clash
	local a, b = pair(room)
	if c and c.st ~= "wait" and a == mob and b then -- (둘이 함께 하는 것이라 왼쪽 수문장 때 한 번만)
		local g = G(a).clash
		table.insert(out, { type = "gim", k = "clash", mob = a.id, mate = b.id, phase = c.st, t = if c.st == "back" then c.t + g.tell else c.t, l = if c.st == "back" then a.a else a.x, r = if c.st == "back" then b.b else b.x })
	end
	return out
end

-- 매 걸음(Room:step): 맞부딪히기 · 남은 쪽의 시계 · 수문 잠그기 · 다 되면 쓰러진 짝을 일으킨다
function Twin.tick(room, heroes, dt: number, events)
	if room.weekly and room.weekly.state ~= "fight" then
		return
	end
	if room.clash then
		stepClash(room, heroes, dt, events)
	end
	for _, b in room.bosses or {} do
		if b.alone then
			if not up(b) then
				b.alone, b.aloneOf = nil, nil
			else
				stepLock(room, b, heroes, dt, events)
				if b.alone then
					b.alone -= dt
				end
				if b.alone and b.alone <= 0 then
					local m = b.aloneOf
					b.alone, b.aloneOf = nil, nil
					if m and not up(m) and not m.locked then
						local g = G(m)
						-- 쓰러진 짝이 다시 선다(최대 체력의 hp몫) — 남은 쪽은 포효(그동안 때릴 틈)
						room:bossSpotsOff(m)
						m.away, m.fought = false, true
						m.state, m.t, m.hp, m.target = "spawn", 0, math.max(1, math.floor(m.maxHp * g.hp + 0.5)), nil
						m.pat, m.rest, m.used = 0, 0, {}
						m.chain, m.chainPat, m.quick, m.aim, m.alt = nil, 0, 1, 0, 0
						m.bind, m.bindImm, m.stun, m.rend, m.cracks, m.marks = 0, 0, 0, 0, 0, nil
						m.lock, m.locked, m.lockSent, m.reel = 0, false, 0, 0
						if b.state ~= "roar" then
							room:bossSpotsOff(b)
							b.state, b.t, b.pat = "roar", 0, 0
							b.chain, b.chainPat, b.quick = nil, 0, 1
						end
						if room.clash then
							room.clash.st, room.clash.t = "wait", G(m).clash and G(m).clash.every or 20
						end
						table.insert(events, { type = "gim", k = "revive", mob = m.id, by = b.id, hp = m.hp })
					end
				end
			end
		end
	end
end

return Twin
