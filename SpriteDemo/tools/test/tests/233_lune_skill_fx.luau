-- 「달의 계승자」 — 설명만 있고 효과가 없던 스킬 넷을 실제로(2026-12-03 사용자 "피해 실제로 넣어야하고"):
--  맞불(살라맨더 sl_cross) 되받아치기 · 수정 방벽(무니 mn_wall) 보호막 · 달의 축복(무니 mn_bless) 상태 이상 시간 − · 깊은 호흡(액시온 ax_charge2) 모으는 동안 덜 받고 그만큼 강타 +.
--  수(되받아치기 초당 피해 x1.5 · 보호막 최대 체력 30% · 상태 이상 시간 -50% · 받는 피해 -30% / 강타 +20%까지)는 제가 정한 것 — 공방 design/combat.js.
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives")

local function hero(id: number, class: string, skills)
	local h = Hero.new(id, class)
	h.level = 150
	Hero.grantJob(h)
	for sid, lv in skills or {} do
		h.skills[sid] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y = 300, 176
	h.invuln = 0
	return h
end
local function liveMob(room)
	for _, m in room.mobs do
		if m.hp and m.hp > 0 and m.state ~= "dead" and m.state ~= "gone" and not m.afk then
			m.state = "idle"
			m.hp, m.maxHp = 1e9, 1e9
			return m
		end
	end
	return nil
end

-- ---- 맞불: 3초 동안 맞지 않고, 맞을 때마다 그 적에게 되받아친다(한 적에게 0.3초에 한 번) ----
do
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(7))
	local mob = liveMob(room)
	local h = hero(1, "salamander", { sl_cross = 5 })
	room.heroes = { [h.id] = h }
	expect(Buffs.cast(h, "sl_cross", 0) ~= nil, "맞불을 걸었다")
	expect(Buffs.counter(h) > 0, ("되받아치는 세기 %.2f"):format(Buffs.counter(h)))
	local before = mob.hp
	local events = {}
	room:hurtHero(events, h, mob, 1)
	eq(h.hp, h.maxHp, "맞불 동안 피해를 받지 않는다")
	expect(mob.hp < before, ("친 적이 되받아치기에 맞았다(%d)"):format(before - mob.hp))
	local once = before - mob.hp
	local mid = mob.hp
	h.invuln = 0
	room:hurtHero({}, h, mob, 1)
	eq(mob.hp, mid, "0.3초 안에 또 맞으면 되받아치지 않는다")
	room.time += 0.35
	h.invuln = 0
	room:hurtHero({}, h, mob, 1)
	expect(mob.hp < mid, "0.3초가 지나면 다시 되받아친다")
	expect(math.abs((mid - mob.hp) - once) <= once * 0.05 + 1, "같은 세기")
	-- 맞불이 없으면 되받아치지 않는다(버티기 — 액시온)
	local a = hero(2, "axion", { ax_brace = 5 })
	room.heroes = { [a.id] = a }
	Buffs.cast(a, "ax_brace", 0)
	local m2 = mob.hp
	room:hurtHero({}, a, mob, 1)
	eq(mob.hp, m2, "다른 생존기는 되받아치지 않는다")
end

-- ---- 수정 방벽: 원 안의 파티원이 덜 받은 피해만큼 무니에게 보호막 → 무니가 맞으면 보호막이 먼저 막는다 ----
do
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(9))
	local mob = liveMob(room)
	local m = hero(11, "mooni", { mn_wall = 5 })
	local r = hero(12, "riven", {})
	r.x = m.x + 20
	room.heroes = { [m.id] = m, [r.id] = r }
	Buffs.give(m, "mn_wall", 1, m.x, m.y)
	Buffs.give(r, "mn_wall", 1, m.x, m.y)
	local wc, cap = Buffs.wall(r)
	expect(wc > 0 and cap > 0, ("파티원에게 걸린 방벽: 줄이는 몫 %.2f · 보호막 한도 %.2f"):format(wc, cap))
	room:hurtHero({}, r, mob, 3)
	expect((m.shield or 0) > 0, ("파티원이 맞자 무니에게 보호막이 쌓였다(%d)"):format(m.shield or 0))
	for _ = 1, 40 do
		r.invuln = 0
		room:hurtHero({}, r, mob, 3)
	end
	expect(m.shield <= m.maxHp * cap + 0.5, "보호막은 최대 체력의 한도까지")
	local sh = m.shield
	local events = {}
	m.invuln = 0
	room:hurtHero(events, m, mob, 1)
	local blocked = false
	for _, e in events do
		if e.type == "shield" then
			blocked = true
		end
	end
	expect(m.shield < sh and blocked, "무니가 맞으면 보호막이 먼저 막는다(화면에 「보호막」)")
	eq(m.hp, m.maxHp, "보호막이 다 막으면 체력은 그대로")
	-- 무니 혼자여도 제 몸이 덜 받은 것이 보호막이 된다(2026-12-10 — 설명 「나와 원 안의 파티원이 받는 피해 -. 줄인 피해는 내 보호막이 된다」대로 · 전에는 파티원의 것만)
	local m3 = hero(13, "mooni", { mn_wall = 5 })
	room.heroes = { [m3.id] = m3 }
	Buffs.give(m3, "mn_wall", 1, m3.x, m3.y)
	room:hurtHero({}, m3, mob, 1)
	expect(m3.hp < m3.maxHp, "첫 한 대는 체력이 닳는다(이 한 대가 제가 만든 보호막을 먹지 않는다)")
	expect((m3.shield or 0) > 0, ("혼자서도 맞자 보호막이 쌓였다(%d)"):format(m3.shield or 0))
	local hp3, sh3 = m3.hp, m3.shield
	m3.invuln = 0
	room:hurtHero({}, m3, mob, 1)
	expect(m3.hp == hp3 or m3.shield < sh3 + 1, "다음 한 대는 보호막이 먼저 막는다")
	-- 체력 바에 보일 것(Room:guardOf): 보호막 · 받는 피해 감소(방벽 30% · 지키는 마음 …)
	local gs, gc = room:guardOf(m3)
	eq(math.floor(gs + 0.5), math.floor(m3.shield + 0.5), "체력 바의 보호막 = 쌓인 보호막")
	expect(gc >= 0.3 and gc < 0.95, ("체력 바의 받는 피해 감소 %.1f%%(방벽 30%% 이상)"):format(gc * 100))
	local ratio = room:cutMul(m3)
	expect(math.abs((1 - gc) - ratio) < 1e-9, "체력 바의 감소 = 맞을 때 쓰는 곱(Room:cutMul)과 같다")
	m3.buffs = {}
	room:step({ m3 }, 0.05)
	eq(m3.shield or 0, 0, "방벽이 끝나면 보호막도 사라진다")
	local _, gc2 = room:guardOf(m3)
	expect(gc2 < gc, ("방벽이 끝나면 감소가 준다(%.1f%% → %.1f%%)"):format(gc * 100, gc2 * 100))
end

-- ---- 체력 바의 칸(2026-12-10 — shared/lune/ui/hpFx.luau HpFx.guard · HpFx.cells · format.luau F.hp) ----
do
	local HpFx = req("ReplicatedStorage/shared/lune/ui/hpFx")
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	local r, s, e = HpFx.guard(500, 1000, 0, 0)
	eq(r, 0.5, "보호막 · 감소가 없으면 그대로 체력 / 최대")
	eq(s + e, 0, "칸 없음")
	r, s, e = HpFx.guard(500, 1000, 200, 0)
	eq(r, 0.5, "보호막 200: 빨간 띠는 그대로")
	eq(s, 0.2, "보호막 = 200 / 1000")
	r, s, e = HpFx.guard(1000, 1000, 300, 0)
	expect(math.abs(r + s - 1) < 1e-9 and math.abs(s - 300 / 1300) < 1e-9, "가득 찬 체력 + 보호막이면 바를 합(1300)에 맞춘다")
	r, s, e = HpFx.guard(700, 1000, 0, 0.3)
	expect(math.abs(e - 300 / 1000) < 1e-6, ("감소 30%%: 체력 700이 더 버티는 몫 = 300(%.3f)"):format(e))
	local x, sw, ew = HpFx.cells(100, 0.5, 0.2, 0.3)
	eq(x, 50, "보호막은 빨간 띠의 끝에서")
	eq(sw, 20, "보호막 폭")
	eq(ew, 30, "감소 폭")
	x, sw, ew = HpFx.cells(99, 0.333, 0.333, 0.334)
	expect(x + sw + ew <= 99, "반올림해도 바를 넘지 않는다")
	local function measure(t: string): number
		return #t * 5
	end
	eq(Format.hp(1200, 2000, 200, measure, 300), "1200+300/2000", "보호막이 있으면 「지금+보호막/최대」")
	eq(Format.hp(1200, 2000, 200, measure, 0), "1200/2000", "보호막이 없으면 그대로")
	local st = HpFx.new()
	HpFx.set(st, 0.5, 500)
	HpFx.set(st, 0.4, 500)
	eq(st.flash, 0, "체력은 그대로이고 눈금만 바뀌면 번쩍이지 않는다")
	eq(st.fill, 0.4, "눈금이 바뀐 자리로 옮긴다")
end

-- ---- 달의 축복: 상태 이상(회복 금지)이 빨리 풀린다 ----
do
	local plain = hero(21, "mooni", {})
	local blessed = hero(22, "mooni", { mn_bless = 10 })
	Buffs.give(blessed, "mn_bless", 1, 0, 0)
	expect(Buffs.resist(blessed) > 0.3, ("상태 이상 시간 −%d%%"):format(math.floor(Buffs.resist(blessed) * 100 + 0.5)))
	plain.healBan, blessed.healBan = 4, 4
	for _ = 1, 30 do
		Hero.tick(plain, 0.1)
		Hero.tick(blessed, 0.1)
	end
	expect(plain.healBan > 0.5 and blessed.healBan == 0, ("3초 뒤: 그냥 %.1f초 남음 · 축복 %.1f초(먼저 풀렸다)"):format(plain.healBan, blessed.healBan))
end

-- ---- 깊은 호흡: 모으는 동안 덜 받고, 덜 받은 만큼 그 강타가 세진다 ----
do
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(13))
	local mob = liveMob(room)
	local function hit(breath: boolean): (number, any)
		local h = hero(31, "axion", { ax_charge2 = 10 })
		room.heroes = { [h.id] = h }
		if breath then
			h.pass.breathTill = room.time + 5
		end
		room:hurtHero({}, h, mob, 1)
		return h.maxHp - h.hp, h
	end
	local fx = Passives.get(hero(30, "axion", { ax_charge2 = 10 }), "breath")
	expect(fx ~= nil, "깊은 호흡을 배웠다")
	local normal = hit(false)
	local less, h = hit(true)
	expect(normal > 0 and less < normal * 0.85, ("모으는 동안 덜 받는다(%d → %d)"):format(normal, less))
	expect((h.pass.breathSaved or 0) > 0, "덜 받은 피해가 쌓였다")
	local mul = Passives.breathTake(h)
	expect(mul > 1 and mul <= 1 + fx.breathMax + 1e-6, ("그 강타의 피해 x%.3f"):format(mul))
	eq(h.pass.breathSaved, nil, "쓴 뒤 비운다")
	eq(Passives.breathTake(h), 1, "다음 강타는 그대로")
	local Hero2 = req("ReplicatedStorage/shared/lune/sim/hero")
	expect(table.find(Hero2.CLOCK_PASS, "breathTill") ~= nil, "모으는 동안(breathTill)은 방을 옮기면 시계를 따라 옮겨진다(Hero.CLOCK_PASS)")
end
