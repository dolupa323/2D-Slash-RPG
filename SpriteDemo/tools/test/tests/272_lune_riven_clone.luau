-- 「달의 계승자」 — 리븐 「그림자 분신」이 모든 공격 스킬을 따라 친다 · 분신마다 피해 숫자(2026-12-12 S733)
--  사용자 "A로해야지 데미지표기도되어야하고"(A = 1차의 베기만 따라 치던 분신이 2~4차 스킬 · 각성기까지 따라 치고, 그만큼 %를 낮춘다)
--  보는 것: ① 공격 스킬마다 내 타 하나하나에 첫 분신 40% · 둘째 분신(쌍영) 20%가 따로 온다(화면의 숫자 하나씩) ② 버프가 없으면 없다
--   ③ 반 박자(0.25초) 늦게 ④ 보스 기록의 스킬 몫 = 「그림자 분신」의 줄 ⑤ 분신이 마무리해도 종결의 다시 쓰기가 돌아온다
--   ⑥ 쓰러진 뒤에는 치지 않는다 ⑦ 화면: 둘째 분신은 조금 늦게 · 숫자를 띄운다 ⑧ 추천대로 찍기는 쌍영 1을 먼저
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
COMBAT.rules.critChance = 0
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
req("ReplicatedStorage/shared/lune/sim/room") -- (Caster.makeDry를 넣어 준다)
local Riven = req("ReplicatedStorage/shared/lune/kits/riven")
local SUB = 1 / 60
local X, Y = 2000, 176
local FX, TWIN = COMBAT.buffs.rv_clone.fx, COMBAT.passive.rv_clone2.fx.clones

local function near(a: number, b: number, tol: number, msg: string)
	expect(math.abs(a - b) <= tol, ("%s — %s (기대 %s)"):format(msg, tostring(a), tostring(b)))
end

local function hero(skills)
	local h = Hero.new(1, "riven")
	h.level = 171
	h.skills = { rv_mark = 10, rv_mark2 = 10 }
	for id, lv in skills do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	h.dmgBoost = 50 -- (피해 숫자가 작으면 반올림이 크다)
	if Kit.firing(h) then
		Kit.toggle(h) -- 잔영 베기는 끈다(확률이라)
	end
	return h
end

-- 그 스킬을 한 번 쓴다 → 내 타의 목록 · 분신의 타의 목록(늦은 타는 때가 되면 푼다)
local function cast(h, id: string, hp: number?)
	local room, foe = Caster.makeDry(X + 14, Y)
	if hp then
		foe.hp, foe.maxHp = hp, hp
	end
	foe.poison = { [h.id] = 1e9 } -- 중독된 적(섬영 · 종결이 고르는 적 — 2026-12-15 S774, 그 전: 표식 하나를 남겨 두었다)
	local c = Caster.new(room)
	c.dry = true
	local mine, clone, notes, passive = {}, {}, {}, {}
	local strike = room.strike
	local PASSIVE = { pop = true, reson = true, venom = true } -- 표식이 터지는 타 · 표식 공명 · 독(분신이 따라 치지 않는 패시브의 타 — S774)
	room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local proc = extra and extra.proc
		table.insert(if proc == "clone" then clone elseif proc and PASSIVE[proc] then passive else mine, { at = room.time, dmg = dealt, i = extra and extra.i, proc = proc, mark = nil, dead = dead })
		if extra and extra.proc == "clone" then
			notes[tostring(room.noteSkill)] = true
		end
		return dead, dealt
	end
	local function tick()
		room.time += SUB
		foe.rend = 0
		if room.laters then
			for i = #room.laters, 1, -1 do
				local job = room.laters[i]
				if room.time >= job.at then
					table.remove(room.laters, i)
					job.fn({ hits = {}, kills = {} })
				end
			end
		end
		c:sub(SUB)
	end
	c:dryCast(h, id, 0, tick, 0.6)
	if id == "rv_smoke" then -- 월영 비수: 발밑에 꽂고 → 옮겨 갔다가 한 번 더 눌러 돌아오며 벤다
		h.x += 60
		c:dryCast(h, id, 0, tick)
	end
	local guard = 0
	while (#c.timers > 0 or #c.shots > 0 or (room.laters and #room.laters > 0)) and guard < 20 do
		tick()
		guard += SUB
	end
	return mine, clone, notes, room, foe, c, passive
end
local function sum(list, i: number?): number
	local s = 0
	for _, e in list do
		if i == nil or e.i == i then
			s += e.dmg
		end
	end
	return s
end

-- ① ~ ④ 공격 스킬마다
local ATTACK = {}
for _, t in CLASSES.classes.riven.tiers do
	for _, sk in t.skills do
		local def = COMBAT.cast[sk.id]
		if def and def.who == "riven" and def.type ~= "move" then
			table.insert(ATTACK, { sk.id, sk.name, sk.max })
		end
	end
end
table.insert(ATTACK, { "rv_origin", "만영일섬(각성기)", 1 })
expect(#ATTACK >= 10, "2~4차의 공격 스킬과 각성기가 다 있다: " .. #ATTACK)
for _, e in ATTACK do
	local id, name, max = e[1], e[2], e[3]
	-- 버프가 없으면 따라 치지 않는다
	local plain = hero({ [id] = max, rv_clone = 10, rv_clone2 = 10 })
	local mine0, clone0 = cast(plain, id)
	expect(#mine0 > 0, name .. ": 맞는다")
	eq(#clone0, 0, name .. ": 분신이 없으면 따라 치지 않는다")
	-- 분신 하나(쌍영을 배우지 않았다)
	local one = hero({ [id] = max, rv_clone = 10 })
	Buffs.cast(one, "rv_clone", 0)
	local mine1, clone1, notes1 = cast(one, id)
	eq(#clone1, #mine1, name .. ": 내 타마다 분신이 한 번")
	near(sum(clone1) / sum(mine1), FX.echo, 0.002, name .. ": 분신의 피해 = 그 타의 40%")
	expect(notes1.rv_clone == true and next(notes1, "rv_clone") == nil, name .. ": 보스 기록에는 「그림자 분신」의 몫으로")
	-- 분신 둘
	local two = hero({ [id] = max, rv_clone = 10, rv_clone2 = 10 })
	Buffs.cast(two, "rv_clone", 0)
	local mine2, clone2 = cast(two, id)
	eq(#clone2, #mine2 * 2, name .. ": 쌍영이면 내 타마다 숫자가 둘")
	near(sum(clone2, 0) / sum(mine2), FX.echo, 0.002, name .. ": 첫 분신 40%")
	near(sum(clone2, 1) / sum(mine2), FX.echo * TWIN, 0.002, name .. ": 둘째 분신 20%")
	near(clone2[1].at - mine2[1].at, FX.after, SUB * 1.5, name .. ": 반 박자 늦게")
end

-- ⑤ 종결: 내 타로는 살아남고 표식(0.14초 뒤 — S774) · 분신(0.25초 뒤)이 마무리한다 → 쿨타임이 바로 돌아온다
--  (피는 실제로 잰 피해로 정한다: 내 타 → 내 표식이 터짐 → 첫 분신의 차례)
do
	local skills = { rv_execute = 15, rv_clone = 10, rv_clone2 = 10, rv_poison = 10 }
	local h = hero(skills)
	Buffs.cast(h, "rv_clone", 0)
	local mine, clone, _, _, _, _, passive = cast(h, "rv_execute")
	local own = sum(mine)
	expect(#passive > 0 and passive[1].proc == "pop" and passive[1].at < clone[1].at, "종결: 내 표식이 분신보다 먼저 터진다")
	local pop = passive[1].dmg
	for _, case in {
		{ "내 타에 쓰러짐", own * 0.5, true },
		{ "표식이 마무리", own + pop * 0.5, true },
		{ "분신이 마무리", own + pop + clone[1].dmg * 0.5, true },
		{ "살아남음", (own + sum(passive) + sum(clone)) * 2, false },
	} do
		local who = hero(skills)
		Buffs.cast(who, "rv_clone", 0)
		who.cds.rv_execute = 20
		local _, _, _, _, foe = cast(who, "rv_execute", case[2])
		expect((foe.hp <= 0) == case[3], "종결 · " .. case[1] .. ": 쓰러졌는가")
		expect((who.cds.rv_execute == nil) == case[3], "종결 · " .. case[1] .. ": 쓰러지면 다시 쓰기가 바로 돌아온다")
	end
end

-- ⑤-2 잔영 베기(rv_star)가 마무리해도 종결의 쿨타임이 돌아온다(2026-12-19 S804q — 디스코드 버그・제보 「리븐종결스킬」 12-10 "가끔 한방컷 내도 쿨이 돌아요":
--  그 전에는 Room:kitAfter의 잔영 · 잔영의 표식에 killed를 넘기지 않았다)
do
	local h = hero({ rv_execute = 15, rv_star = 10 })
	if not Kit.firing(h) then
		Kit.toggle(h)
	end
	expect(Kit.firing(h), "잔영 베기를 켰다")
	local room, foe = Caster.makeDry(X + 14, Y)
	room.rng = { NextNumber = function() return 0 end } -- (잔영이 늘 나온다)
	foe.hp = 1
	local out = { hits = {}, kills = {} }
	local n = 0
	room:kitAfter(h, { { mob = foe, dmg = 1000 } }, h.x, h.y, nil, 1, nil, out, { mark = true, id = "rv_execute", killed = function()
		n += 1
	end })
	expect(foe.hp <= 0, "잔영이 쓰러뜨렸다")
	eq(n, 1, "잔영이 마무리하면 종결의 쿨타임을 돌려주는 것(killed)을 부른다")
end

-- ⑥ 친 뒤에 내가 쓰러지면 분신의 타는 나가지 않는다
do
	local h = hero({ rv_clone = 10 })
	Buffs.cast(h, "rv_clone", 0)
	local room, foe = Caster.makeDry(X + 14, Y)
	local out = { hits = {}, kills = {} }
	room:cloneAfter(h, { { mob = foe, dmg = 1000 } }, { x = X, y = Y, dir = 1 })
	h.alive = false
	room.laters[1].fn(out)
	eq(#out.hits, 0, "쓰러진 뒤에는 분신도 치지 않는다")
	h.alive = true
	room.laters[1].fn(out)
	eq(#out.hits, 1, "살아 있으면 친다")
	eq(out.hits[1].proc, "clone", "화면에 알리는 이름 = 분신")
	eq(out.hits[1].dmg, 400, "1000의 40%")
end

-- ⑦ 화면: 분신의 타마다 벤 자국과 숫자(o.land) — 둘째 분신은 조금 늦게
do
	local timers, cuts, landed = {}, 0, 0
	local g = {
		tone = "t",
		rnd = function() return 0.5 end,
		after = function(t, fn) table.insert(timers, { t, fn }) end,
		fx = { cut = function() cuts += 1 end },
	}
	local m = { x = 0, y = 0, h = 0 }
	local function land() landed += 1 end
	Riven.procs.clone(g, m, { land = land, i = 0 })
	eq(landed, 1, "첫 분신: 바로 숫자")
	Riven.procs.clone(g, m, { land = land, i = 1 })
	eq(landed, 1, "둘째 분신: 아직")
	eq(#timers, 1, "둘째 분신은 늦게")
	expect(timers[1][1] > 0 and timers[1][1] <= 0.15, "둘째 분신의 틈 0.15초 안")
	timers[1][2]()
	eq(landed, 2, "둘째 분신: 숫자")
	eq(cuts, 2, "벤 자국도 하나씩")
end

-- ⑧ 추천대로 찍기: 4차 첫 포인트는 쌍영 1 — 그 뒤는 사냥기부터(쌍영을 10까지 먼저 찍지 않는다)
do
	local h = Hero.new(1, "riven")
	h.level, h.job = 100, 4
	h.sp = Hero.spLeft(h, 4) + Hero.spLeft(h, 3) + Hero.spLeft(h, 2) + Hero.spLeft(h, 1)
	Hero.autoSkill(h)
	expect(Hero.skillLevel(h, "rv_clone") >= 1, "3차의 그림자 분신을 배웠다")
	eq(Hero.skillLevel(h, "rv_clone2"), 1, "Lv.100: 쌍영 1")
	h.level = 110
	h.sp = 999
	Hero.autoSkill(h)
	eq(Hero.skillLevel(h, "rv_clone2"), 1, "Lv.110: 쌍영은 그대로 1(사냥기 · 보스기가 먼저)")
	expect(Hero.skillLevel(h, "rv_phantom") > 10, "Lv.110: 무영 섬에 찍는다")
end
