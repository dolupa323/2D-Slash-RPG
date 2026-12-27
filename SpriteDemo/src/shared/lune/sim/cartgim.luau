-- 발굴단의 모래 거상의 기믹(2026-12-04 S625 — 공방 design/weekboss.js의 gimmick.mod 'cart' · 설계 design/desertPlan.js DESERT_BOSSES · 9지역 은모래 사막 · 노말만)
--  사용자 2026-12-04: "160레벨에도 컨텐츠좀 더 쌓자 스토리에 어울리는 보스 만들고 160대에 보스 2마리정도 만들고 노말만 만들고 …" → "진행해"
--  · 모래 수레꾼(carts — 공통 기믹): first초 뒤 · 그 뒤 every초마다 방의 양쪽 끝(from — 점)에서 모래 꼭두각시(kind — 9지역 「파묻힌 길」의 몬스터 그림)가 하나씩 나와
--    모래 수레를 밀며 거상에게 걸어간다(speed점/초 — 치지 않는다 · 맞으면 쓰러진다: 체력 = 거상 최대 체력의 hp몫).
--      - 거상의 몸(반폭 reach)에 닿으면 수레의 모래로 몸을 고친다: 최대 체력의 heal몫 + 「모래 갑옷」(armor.time초 — 받는 피해 armor.mul배 · armor.max겹까지 — 겹마다 곱한다)
--      - 그 판의 꼭두각시를 모두 쓰러뜨리면 거상의 몸에 금이 간다(crack.time초 — 받는 피해 crack.mul배)
--    꼭두각시 = 기믹의 졸개(gimAdd "cart" — 스스로 치지 않는다 · 경험치 · 물건 없음 · 이 모듈이 걸린다)
--  화면에 보내는 것(events type "gim"): carts(나옴 — 졸개 번호들) · fix(닿아 고침 — 겹 · 초) · crack(모두 쓰러뜨림 — 초) · armorOff(갑옷이 다 풀림) · mend(금이 아묾) — client/lune/cartView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local Cart = {}

local G = GimKit.G

function Cart.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "cart"
end

-- 기믹의 졸개 자리(처음에는 없다 — state "gone" · away): 용암 거인의 심장과 같은 꼴(sim/lavagim.luau newAdd)
local function newAdd(room, boss, C)
	local kind = C.kind
	local def = COMBAT.mobs[kind]
	-- (최대 체력은 처음부터 내보낼 때의 값 — 보스의 최대 체력은 방이 생긴 뒤 바뀌지 않는다. 2026-12-11 S722: 전에는 1로 두었다가 내보낼 때 바꿔,
	--  화면은 방에 들어올 때 받은 최대 체력 1을 그대로 써서 이 졸개의 체력 띠가 한 번도 뜨지 않았다(mobsView — 체력 < 최대 체력일 때만))
	local hp = math.max(1, math.floor(boss.maxHp * C.hp + 0.5)) -- (sendWave와 같은 셈)
	local add = {
		id = #room.mobs + 1, kind = kind, def = def, lv = boss.lv, homeX = boss.x, y = boss.y, a = boss.a, b = boss.b, x = boss.x, dir = 1,
		state = "gone", t = 0, hp = hp, maxHp = hp, cd = 0, wait = 0, goal = boss.x, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
		add = true, away = true, gimAdd = "cart", hpAdd = true,
	}
	table.insert(room.mobs, add)
	table.insert(boss.adds, add)
	return add
end

function Cart.init(room, boss)
	room.cartBoss = true
	local C = GimKit.part(room, boss, "carts") -- (하드의 수는 gimmick.hard.carts가 덮는다 — 2026-12-27 S866)
	boss.cart = { C = C, t = C.first, armor = {}, crack = 0, wave = nil, adds = {} }
	for _ = 1, #C.from do
		table.insert(boss.cart.adds, newAdd(room, boss, C))
	end
end

local function out(add): boolean
	return not add.away and add.state ~= "gone" and add.state ~= "dead"
end

-- 한 판을 내보낸다: 양쪽 끝에서 하나씩
local function sendWave(room, mob, events)
	local c = mob.cart
	local C = c.C
	local hp = math.max(1, math.floor(mob.maxHp * C.hp + 0.5))
	local ids = {}
	for i, add in c.adds do
		local x = C.from[i]
		add.away, add.state, add.t, add.hp, add.maxHp = false, "run", 0, hp, hp
		add.x, add.homeX, add.y = x, x, mob.y
		add.a, add.b = math.min(x, mob.a), math.max(x, mob.b)
		add.dir = if mob.x >= x then 1 else -1
		add.bind, add.stun, add.rend, add.cracks, add.marks = 0, 0, 0, 0, nil
		table.insert(ids, add.id)
	end
	c.wave = { n = #ids, down = 0, fixed = 0 }
	table.insert(events, { type = "gim", k = "carts", mob = mob.id, adds = ids, hp = hp })
end

local function hide(add)
	add.away, add.state, add.t, add.target = true, "gone", 0, nil
end

-- 지금 모습(그 방에서 쓰러졌다가 다시 일어나 화면을 새로 그린 사람에게 — world.luau World.sendGim · 2026-12-26 S863). again = 소리 · 큰 말 없이 모습만
function Cart.now(mob): { any }
	local c, out = mob.cart, {}
	if not c then
		return out
	end
	local ids = {}
	for _, add in c.adds do
		if not add.away and add.state ~= "gone" and add.state ~= "dead" then
			table.insert(ids, add.id)
		end
	end
	if #ids > 0 then
		table.insert(out, { type = "gim", k = "carts", mob = mob.id, adds = ids, again = true })
	end
	local t = 0
	for _, left in c.armor do
		t = math.max(t, left)
	end
	if t > 0 then
		table.insert(out, { type = "gim", k = "fix", mob = mob.id, n = #c.armor, t = t, again = true })
	end
	if c.crack > 0 then
		table.insert(out, { type = "gim", k = "crack", mob = mob.id, t = c.crack, again = true })
	end
	return out
end

-- 받는 피해의 배(갑옷 겹 · 금)
local function mul(mob): number
	local c = mob.cart
	local C = c.C
	local k = 1
	for _ in c.armor do
		k *= C.armor.mul
	end
	if c.crack > 0 then
		k *= C.crack.mul
	end
	return k
end
Cart.mul = mul

-- 보스의 걸음 앞에서(Room:stepBoss): 패턴은 그대로 돈다(거상은 수레꾼과 함께 싸운다) — 늘 false
function Cart.boss(room, mob, heroes, dt: number, events): boolean
	local c = mob.cart
	local C = c.C
	-- 갑옷 · 금의 시계
	local n0 = #c.armor
	for i = #c.armor, 1, -1 do
		c.armor[i] -= dt
		if c.armor[i] <= 0 then
			table.remove(c.armor, i)
		end
	end
	if n0 > 0 and #c.armor == 0 then
		table.insert(events, { type = "gim", k = "armorOff", mob = mob.id })
	end
	if c.crack > 0 then
		c.crack -= dt
		if c.crack <= 0 then
			c.crack = 0
			table.insert(events, { type = "gim", k = "mend", mob = mob.id })
		end
	end
	-- 걸어가는 꼭두각시
	local w = c.wave
	if w then
		for _, add in c.adds do
			if out(add) then
				local dx = mob.x - add.x
				add.dir = if dx >= 0 then 1 else -1
				local hw = C.reach
				if math.abs(dx) <= hw then
					-- 닿았다: 수레의 모래로 몸을 고친다
					hide(add)
					w.fixed += 1
					mob.hp = math.min(mob.maxHp, mob.hp + math.floor(mob.maxHp * C.heal + 0.5))
					if #c.armor >= C.armor.max then
						table.remove(c.armor, 1)
					end
					table.insert(c.armor, C.armor.time)
					table.insert(events, { type = "gim", k = "fix", mob = mob.id, add = add.id, n = #c.armor, t = C.armor.time, hp = mob.hp })
				else
					add.x += add.dir * math.min(C.speed * dt, math.abs(dx))
					add.state = "run"
				end
			elseif not add.away and add.state == "dead" then
				-- 쓰러졌다(맞아 체력이 0 — 방이 dead로 · 쓰러진 뒤의 시간 t는 Room:stepMob이 센다) — 이 판에서 센다
				if add.t >= 0.9 then
					hide(add)
				end
				if not add.counted then
					add.counted = true
					w.down += 1
				end
			end
		end
		local left = 0
		for _, add in c.adds do
			if out(add) or (not add.away and add.state == "dead") then
				left += 1
			end
		end
		if left == 0 then
			if w.down >= w.n then
				c.crack = C.crack.time
				table.insert(events, { type = "gim", k = "crack", mob = mob.id, t = C.crack.time })
			end
			for _, add in c.adds do
				add.counted = nil
			end
			c.wave = nil
		end
	else
		c.t -= dt
		if c.t <= 0 and mob.state ~= "dead" then
			c.t = C.every
			sendWave(room, mob, events)
		end
	end
	return false
end

-- 받는 피해: 모래 갑옷이면 덜 · 금이 갔으면 더
function Cart.dmgIn(room, mob, dmg: number): number
	if not mob.cart or dmg <= 0 then
		return dmg
	end
	return math.max(1, math.floor(dmg * mul(mob) + 0.5))
end

-- 방을 떠나거나 싸움이 끝났다: 꼭두각시를 거둔다
function Cart.stop(room, mob, events)
	local c = mob and mob.cart
	if not c then
		return
	end
	for _, add in c.adds do
		hide(add)
		add.counted = nil
	end
	c.wave, c.armor, c.crack = nil, {}, 0
end

return Cart
