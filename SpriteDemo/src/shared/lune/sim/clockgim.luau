-- 종지기의 기믹 「멈춘 시각」(2026-11-14 — 공방 design/weekboss.js의 gimmick.mod 'clock' · 설계 design/bossPlan.js bellkeeper · 파풀라투스를 보고 짠 것)
--  사용자 2026-11-14: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  · 체력이 at의 몫(60% · 30%) 아래로 내려가면 종지기가 큰 시계 속으로 숨는다(state "hide" — 맞지 않고 보이지 않는다 · 패턴을 쓰지 않는다)
--    → 방 곳곳(boxes.at)에 태엽 상자(boxes.kind — 체력 = 종지기 최대 체력의 boxes.hp몫)가 넷 놓인다. time초 안에:
--      · 넷을 다 부수면 종지기가 시계에서 떨어져 stagger.time초 휘청(받는 피해 stagger.mul배)
--      · 못 부수면 남은 상자 하나마다 최대 체력의 heal몫을 되찾고 다시 나온다(남은 상자는 사라진다)
--  2026-11-27 사용자 "쌍둥이 수문장, 종지기, 묵은 세머리도 퀘스트와 스토리와 정확하게 이어져야하고 패턴도 독창적인 기막과 파훼하는 재미가 있어야해":
--  · 바늘(hand): 숨은 동안 큰 시계의 바늘이 가리키는 상자만 부서진다(다른 상자는 맞지 않는다 — Clock.boxImmune). hand초마다 다음 상자로(차례는 숨을 때마다 섞인다) ·
--    가리키던 상자가 부서지면 바로 다음 상자로. 바늘을 따라 방을 뛰어다닌다(그 전: 아무 상자나 넷 — 파풀라투스와 같았다)
--  · 거꾸로 도는 바늘(rewind): rewind.first초 뒤 · 그 뒤 rewind.every초마다(숨지 않고 휘청이지 않을 때 · 하던 패턴이 끝났을 때) 인형이 자명종을 굴리고 바늘을 거꾸로 감는다
--    (state "alarm" — tell초: 바닥 n자리에 자명종). tell이 끝나는 순간 방의 모두가 lag초 전에 서 있던 자리로 돌아가고(서버가 옮긴다 — events "warp") 자명종이 터진다
--    (그 자리와 그 위 · 반폭 r · 세기 hit). 파훼 = 「3초 뒤의 나」가 설 자리를 고른다 — 예고의 처음 (tell - lag)초 안에 자명종이 없는 자리로 가 서 있으면 된다
--  화면에 보내는 것(events type "gim"): hide(남은 초 · 상자 수) · hand(가리키는 상자) · box(남은 상자) · out(떨어짐 · 휘청) · heal(되찾은 체력) · back(휘청이 끝남) ·
--   rewind(예고 — 초 · lag · 자명종 자리 · r) · rewound(되감김 · 터진 자리) · last(쓰러짐) — client/lune/clockView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local root = script.Parent.Parent
local COMBAT = require(root.data["combat.generated"])
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local Clock = {}
local HERO_W = 5
-- 상자가 놓이는 시간(그동안은 나타나는 중 — 맞지 않는다)과 맞아 멈칫한 뒤 다시 서는 시간(용암 거인의 혹과 같다 — sim/lavagim.luau Gim.tick).
--  2026-11-28 사용자 "지금 상자 안부서진다던데?": 기믹 졸개는 방의 걸음(Room:stepMob)이 상태를 바꾸지 않아 상자가 「spawn」에 그대로 머물렀고,
--  기술 · 평타의 범위(Room:mobsInBox)는 spawn을 건너뛰어 상자가 한 번도 맞지 않았다 → 숨은 동안 여기서 세운다(Clock.boss)
local BOX_UP, BOX_HIT = 0.6, 0.15

local G = GimKit.G

-- 졸개(태엽 상자): 처음에는 없다(away) — 숨을 때 놓인다. 체력이 있는 졸개(hpAdd — 보통의 졸개처럼 맞는다 · 경험치 · 물건 없음)
local function newAdd(room, boss, kind: string)
	local def = COMBAT.mobs[kind]
	-- (최대 체력은 처음부터 내보낼 때의 값 — 보스의 최대 체력은 방이 생긴 뒤 바뀌지 않는다. 2026-12-11 S722: 전에는 1로 두었다가 내보낼 때 바꿔,
	--  화면은 방에 들어올 때 받은 최대 체력 1을 그대로 써서 이 졸개의 체력 띠가 한 번도 뜨지 않았다(mobsView — 체력 < 최대 체력일 때만))
	local hp = math.max(1, math.floor(boss.maxHp * G(boss).boxes.hp + 0.5)) -- (hide와 같은 셈)
	local add = {
		id = #room.mobs + 1, kind = kind, def = def, lv = boss.lv, homeX = boss.x, y = boss.y, a = boss.a, b = boss.b, x = boss.x, dir = 1,
		state = "gone", t = 0, hp = hp, maxHp = hp, cd = 0, wait = 0, goal = boss.x, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
		add = true, away = true, gimAdd = "clockbox", hpAdd = true, clockOf = boss,
	}
	table.insert(room.mobs, add)
	table.insert(boss.adds, add)
	return add
end

function Clock.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "clock"
end

function Clock.init(room, boss)
	room.clockBoss = true
	local rw = G(boss).rewind
	boss.clock = { done = {}, hide = nil, stagger = 0, boxes = {}, rwT = rw and rw.first or nil, rw = nil }
	for _ = 1, G(boss).boxes.n do
		table.insert(boss.clock.boxes, newAdd(room, boss, G(boss).boxes.kind))
	end
end

local function boxUp(add): boolean
	return not add.away and add.state ~= "dead" and add.state ~= "gone" and add.hp > 0
end
local function boxesLeft(mob): number
	local n = 0
	for _, add in mob.clock.boxes do
		if boxUp(add) then
			n += 1
		end
	end
	return n
end
Clock.left = boxesLeft

-- 숨은 동안은 맞지 않는다(직접 맞히는 것도 — sim/room.luau의 strike)
function Clock.immune(room, mob): boolean
	return mob.clock ~= nil and mob.clock.hide ~= nil
end

-- 바늘이 가리키지 않는 태엽 상자는 맞지 않는다(2026-11-27 — 바늘이 없는 설계면 늘 맞는다)
function Clock.boxImmune(room, add): boolean
	local boss = add.clockOf
	local h = boss and boss.clock and boss.clock.hide
	if not (h and h.order) then
		return false
	end
	return h.order[h.hand] ~= add
end

-- 받는 피해: 휘청이면 더
function Clock.dmgIn(room, mob, dmg: number): number
	local c = mob.clock
	if c and c.stagger > 0 then
		return math.max(1, math.floor(dmg * G(mob).stagger.mul + 0.5))
	end
	return dmg
end

-- 바늘을 다음 상자로(남은 것 가운데 차례대로 — 한 바퀴를 돌면 처음부터)
local function nextHand(room, mob, events)
	local h = mob.clock.hide
	if not (h and h.order) then
		return
	end
	local n = #h.order
	for step = 1, n do
		local i = (h.hand + step - 1) % n + 1
		if boxUp(h.order[i]) then
			h.hand, h.handT = i, G(mob).hand
			local add = h.order[i]
			table.insert(events, { type = "gim", k = "hand", mob = mob.id, add = add.id, x = add.x, t = G(mob).hand })
			return
		end
	end
end

local function hide(room, mob, events)
	local g, c = G(mob), mob.clock
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "hide", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	c.hide = { t = g.time }
	local hp = math.max(1, math.floor(mob.maxHp * g.boxes.hp + 0.5))
	for i, add in c.boxes do
		local x = g.boxes.at[(i - 1) % #g.boxes.at + 1]
		add.away, add.state, add.t = false, "spawn", 0
		add.x, add.homeX, add.goal, add.y = math.clamp(x, mob.a, mob.b), x, x, mob.y
		add.hp, add.maxHp, add.target = hp, hp, nil
	end
	table.insert(events, { type = "gim", k = "hide", mob = mob.id, t = g.time, n = #c.boxes })
	if g.hand then
		-- 바늘의 차례: 숨을 때마다 섞는다
		local order = table.clone(c.boxes)
		for i = #order, 2, -1 do
			local j = room.rng:NextInteger(1, i)
			order[i], order[j] = order[j], order[i]
		end
		c.hide.order, c.hide.hand, c.hide.handT = order, 0, 0
		nextHand(room, mob, events)
		-- 처음 가리키는 상자는 놓이는 시간(BOX_UP)만큼 더 가리킨다 — 맞을 수 있는 시간이 다른 상자와 같게(화면의 띠도 같이)
		c.hide.handT += BOX_UP
		local e = events[#events]
		if e and e.k == "hand" then
			e.t += BOX_UP
		end
	end
end

-- 지금 모습(그 방에서 쓰러졌다가 다시 일어나 화면을 새로 그린 사람에게 — world.luau World.sendGim · 2026-12-26 S863). again = 소리 · 큰 말 없이 모습만
function Clock.now(mob): { any }
	local c = mob.clock
	if c and c.rw then
		-- 거꾸로 도는 바늘의 예고(2026-12-27 S871 — 빠져 있었다: 되살아난 사람은 자명종 자리도 남은 초도 못 본 채 되감기고 터졌다)
		local R = G(mob).rewind
		return { { type = "gim", k = "rewind", mob = mob.id, t = math.max(0, R.tell - c.rw.t), lag = R.lag, spots = c.rw.spots, r = R.r, again = true } }
	end
	if not c or not c.hide then
		return {}
	end
	local out = { { type = "gim", k = "hide", mob = mob.id, t = math.max(0, c.hide.t), n = boxesLeft(mob), again = true } }
	local add = c.hide.order and c.hide.order[c.hide.hand]
	if add and boxUp(add) and (c.hide.handT or 0) > 0 then
		table.insert(out, { type = "gim", k = "hand", mob = mob.id, add = add.id, x = add.x, t = c.hide.handT, again = true })
	end
	return out
end

local function finish(room, mob, events)
	local g, c = G(mob), mob.clock
	local left = boxesLeft(mob)
	c.hide = nil
	for _, add in c.boxes do
		add.away, add.state, add.t = true, "gone", 0
	end
	if left <= 0 then
		-- 넷을 다 부쉈다: 시계에서 떨어져 휘청(받는 피해가 크다)
		c.stagger = g.stagger.time
		mob.state, mob.t = "stagger", 0
		table.insert(events, { type = "gim", k = "out", mob = mob.id, t = g.stagger.time })
	else
		local heal = math.floor(mob.maxHp * g.heal * left + 0.5)
		mob.hp = math.min(mob.maxHp, mob.hp + heal)
		mob.state, mob.t, mob.rest = "idle", 0, 0.6
		table.insert(events, { type = "gim", k = "heal", mob = mob.id, n = left, hp = heal })
	end
end

-- 거꾸로 도는 바늘: 자명종 자리를 고른다(방을 64점 칸으로 나눠 n칸 — 고르지 않은 칸이 피할 자리)
local function rewindSpots(room, mob, R): { number }
	local slots = {}
	local x = mob.a + 24
	while x <= mob.b - 24 do
		table.insert(slots, x)
		x += 64
	end
	for i = #slots, 2, -1 do
		local j = room.rng:NextInteger(1, i)
		slots[i], slots[j] = slots[j], slots[i]
	end
	local out = {}
	for i = 1, math.min(R.n, math.max(1, #slots - 2)) do -- (늘 두 칸 넘게는 비워 둔다)
		table.insert(out, slots[i])
	end
	table.sort(out)
	return out
end

local function rewindStart(room, mob, heroes, events)
	local R, c = G(mob).rewind, mob.clock
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "alarm", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	c.rw = { t = 0, spots = rewindSpots(room, mob, R), hist = {} }
	for id, h in heroes do
		c.rw.hist[id] = { { t = 0, x = h.x, y = h.y } }
	end
	table.insert(events, { type = "gim", k = "rewind", mob = mob.id, t = R.tell, lag = R.lag, spots = c.rw.spots, r = R.r })
end

local function rewindEnd(room, mob, heroes, events)
	local R, c = G(mob).rewind, mob.clock
	local rw = c.rw
	c.rw = nil
	local back = rw.t - R.lag
	-- lag초 전의 자리로(그 뒤에 들어온 사람은 처음 적힌 자리 — 없으면 그대로)
	for id, h in heroes do
		if h.alive and not h.inCine then
			local list = rw.hist[id]
			local pick = nil
			for _, s in list or {} do
				if s.t <= back + 1e-6 then
					pick = s
				end
			end
			pick = pick or (list and list[1])
			if pick and (math.abs(pick.x - h.x) > 1 or math.abs(pick.y - h.y) > 1) then
				h.x, h.y = pick.x, pick.y
				table.insert(events, { type = "warp", hero = id, x = pick.x, y = pick.y })
			end
		end
	end
	-- 자명종이 터진다(그 자리와 그 위 — 높이와 상관없이)
	for _, h in heroes do
		if h.alive and not h.inCine then
			for _, sx in rw.spots do
				if math.abs(h.x - sx) <= R.r + HERO_W then
					room:hurtHero(events, h, mob, R.hit)
					break
				end
			end
		end
	end
	mob.state, mob.t, mob.rest = "idle", 0, 0.8
	c.rwT = R.every
	table.insert(events, { type = "gim", k = "rewound", mob = mob.id, spots = rw.spots })
end

-- 보스의 걸음 앞에서(Room:stepBoss): 숨은 동안 · 휘청 · 되감기가 이끌면 true(그 걸음은 여기서 끝) · 숨을 때인지 본다
function Clock.boss(room, mob, heroes, dt: number, events): boolean
	local c, g = mob.clock, G(mob)
	if c.stagger > 0 then
		c.stagger -= dt
		if c.stagger <= 0 then
			c.stagger = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "back", mob = mob.id })
		else
			mob.state = "stagger"
		end
		return true
	end
	if c.hide then
		c.hide.t -= dt
		mob.state = "hide"
		-- 상자: 놓이고 BOX_UP초 뒤 맞을 수 있게 선다 · 맞아 멈칫한 것은 BOX_HIT초 뒤 다시 선다(add.t는 Room:stepMob이 늘린다)
		for _, add in c.boxes do
			if not add.away then
				if add.state == "spawn" and add.t >= BOX_UP then
					add.state, add.t = "idle", 0
				elseif add.state == "hit" and add.t >= BOX_HIT then
					add.state, add.t = "idle", 0
				end
			end
		end
		if c.hide.order then
			c.hide.handT -= dt
			if c.hide.handT <= 0 or not boxUp(c.hide.order[c.hide.hand]) then
				nextHand(room, mob, events)
			end
		end
		if boxesLeft(mob) <= 0 or c.hide.t <= 0 then
			finish(room, mob, events)
		end
		return true
	end
	if c.rw then
		-- 되감기 예고: 사람마다 자리를 적는다(0.1초마다) · 끝나면 lag초 전으로
		c.rw.t += dt
		mob.state = "alarm"
		for id, h in heroes do
			local list = c.rw.hist[id]
			if not list then
				list = {}
				c.rw.hist[id] = list
			end
			local last = list[#list]
			if not last or c.rw.t - last.t >= 0.1 then
				table.insert(list, { t = c.rw.t, x = h.x, y = h.y })
			end
		end
		if c.rw.t >= g.rewind.tell then
			rewindEnd(room, mob, heroes, events)
		end
		return true
	end
	if mob.state == "idle" or mob.state == "run" then
		for i, at in g.at do
			if not c.done[i] and mob.hp <= mob.maxHp * at then
				c.done[i] = true
				hide(room, mob, events)
				return true
			end
		end
		if c.rwT then
			c.rwT -= dt
			if c.rwT <= 0 then
				rewindStart(room, mob, heroes, events)
				return true
			end
		end
	end
	return false
end

-- 상자가 부서졌다(Room:damageMob이 부른다 — 쓰러진 기믹 졸개)
function Clock.boxDown(room, add)
	for _, mob in room.bosses or {} do
		if mob.clock then
			for _, b in mob.clock.boxes do
				if b == add then
					room.gimQ = room.gimQ or {}
					table.insert(room.gimQ, { type = "gim", k = "box", mob = mob.id, add = add.id, x = add.x, y = add.y, left = boxesLeft(mob) })
					return
				end
			end
		end
	end
end

return Clock
