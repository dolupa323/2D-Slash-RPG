-- 「달의 계승자」 — 1차의 온오프 사출기 · 핵심 장치 · 패시브(shared/lune/sim/kit.luau · room.luau의 kitAfter). 공방 js/lune/design/combat.js의 KIT1.
--  사용자 2026-10-08: "스킬중에 지금 온오프, 차지 이런거 구현 안된건가요" · "지금 옮기던 작업을 하다가 만거죠?" — 사냥기 · 보스기 · 이동기만 옮기고 멈춰 있던 것을 마저 옮겼다.
--  방(Room)에 졸개 둘을 세워 놓고 기술의 한 타를 직접 넣어 본다(서버를 거치는 것 — 켜고 끄기 · 모은 시간 — 은 13_lune_world.luau).
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0 -- 치명타는 따로 본다(22_lune_passives.luau의 치명타 검사) — 이 파일은 치명타 없이 피해를 그대로 잰다
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives") -- (용광로 심장의 잔열 — 2026-12-01 밤 S574)
local RULES = COMBAT.rules
local KIT = COMBAT.kit
local FLOOR = CLASSES.skillRule.floor

local X, Y = 300, 176

local function near(a, b, tol, msg)
	expect(math.abs(a - b) <= tol * math.max(1, math.abs(b)), ("%s (기대 %s, 실제 %s)"):format(msg, tostring(b), tostring(a)))
end

-- 방 하나와 그 직업의 캐릭터(Lv.20), 내 앞에 세운 졸개 둘(쓰러지지 않게 체력을 넉넉히). skills = 배운 스킬 { [이름표] = 레벨 }
local function arena(class: string, skills, seed: number?)
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(seed or 7))
	local h = Hero.new(1, class)
	h.level = 20
	for id, lv in skills or {} do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y = X, Y
	for i, mob in room.mobs do
		mob.state, mob.t = "idle", 0
		mob.a, mob.b = 0, 2000
		mob.y = Y
		mob.x = 1500 + i * 30 -- 멀리 치워 둔다
		mob.hp, mob.maxHp = 1e12, 1e12
	end
	local a, b = room.mobs[1], room.mobs[2]
	a.x, b.x = X + 20, X + 90
	return room, h, a, b
end

-- 그 기술의 n째 타를 넣는다. 맞은 졸개는 조금 밀리고 멈칫한다 — 같은 자리에서 거듭 쳐 보려고 넣은 뒤에 제자리로 돌려놓는다
local function strike(room, h, id: string, n: number, opts)
	local def = COMBAT.skills[id]
	local keep = {}
	for i, mob in room.mobs do
		keep[i] = mob.x
	end
	local out = room:skillHit(h, def.hits[n], h.x, h.y, 1, 1, nil, def.type, id, opts)
	for i, mob in room.mobs do
		mob.x = keep[i]
		if mob.state == "hit" then
			mob.state, mob.t = "idle", 0
		end
	end
	return out
end

local function procs(out, kind: string)
	local list = {}
	for _, e in out.hits do
		if e.proc == kind then
			table.insert(list, e)
		end
	end
	return list
end

local function mains(out)
	local list = {}
	for _, e in out.hits do
		if not e.proc then
			table.insert(list, e)
		end
	end
	return list
end

-- ---- 1) 자료 ----
for _, class in CLASSES.order do
	local k = KIT[class]
	expect(k ~= nil and #k.skills == 2, "직업마다 장치가 있다 " .. class)
	for _, id in k.skills do
		expect(COMBAT.skills[id] ~= nil and COMBAT.skills[id].who == class and Kit.follows(id), "따라붙는 기술 " .. id)
	end
	for _, role in { "toggle", "core", "passive" } do
		local id = k[role].id
		local info = Kit.skill(id)
		expect(info ~= nil and info.who == class and info.role == role, ("%s의 %s = %s"):format(class, role, id))
		local found = false
		for _, sk in CLASSES.classes[class].skills do
			if sk.id == id then
				found = sk.type == role and sk.max == info.max
			end
		end
		expect(found, "설계의 1차 스킬 목록에 같은 갈래 · 같은 마스터 레벨로 있다 " .. id)
		eq(#COMBAT.kitEffects[id], info.max, "레벨마다의 효과 글 " .. id)
		for lv, text in COMBAT.kitEffects[id] do
			expect(typeof(text) == "string" and #text > 0, ("효과 글 %s Lv.%d"):format(id, lv))
		end
		expect(COMBAT.kitEffects[id][1] ~= COMBAT.kitEffects[id][info.max], "레벨 1과 마스터의 효과가 다르다 " .. id)
	end
end
eq(Kit.skill("ax_slam"), nil, "주력기는 장치가 아니다")
eq(Kit.skill(7), nil, "이름표가 글이 아니면 없다")
expect(not Kit.follows("ax_dash") and not Kit.follows("no_such"), "이동기에는 따라붙지 않는다")
for _, c in COMBAT.kitCheck.charge do
	near(Kit.chargeBonus(c[1], c[2]), c[3], 1e-6, ("힘 모으기의 단계마다 피해 Lv.%d"):format(c[1]))
end

-- ---- 2) 배우지 않았으면 아무것도 따라 나가지 않는다 ----
for _, class in CLASSES.order do
	local room, h, a = arena(class, nil)
	local id = KIT[class].skills[2]
	for _ = 1, 30 do
		local out = strike(room, h, id, 1, nil)
		for _, e in out.hits do
			expect(e.proc == nil and e.crit == nil and e.mark == nil, "배우지 않은 장치는 없다 " .. class)
		end
		expect(out.kit == nil and out.heal == nil and out.crystals == nil, "장치의 일도 없다 " .. class)
	end
	eq(#room.crystals, 0, "수정도 없다 " .. class)
	eq(h.kit.heat, 0, "열기도 없다 " .. class)
	eq(Kit.toggle(h), nil, "배우지 않은 사출기는 켜지지 않는다 " .. class)
	expect(not h.kit.on and not Kit.firing(h), "꺼져 있다 " .. class)
	eq(Kit.attack(h), 1, "공격력 그대로 " .. class)
	eq(Kit.maxHp(h), 1, "체력 그대로 " .. class)
	eq(Kit.dodge, nil, "회피라는 셈이 없다 " .. class)
	eq(Kit.cut(h, true), 1, "받는 피해 그대로 " .. class)
	local run, jump = Kit.move(h)
	expect(run == 1 and jump == 1, "걸음 그대로 " .. class)
	expect(a.marks == nil, "표식 없음 " .. class)
end

-- ---- 3) 액시온: 메아리 도끼 · 힘 모으기 · 묵직한 몸 ----
do
	local tg = KIT.axion.toggle
	local room, h, a = arena("axion", { ax_echo = 10 })
	eq(Kit.toggle(h), true, "배운 사출기를 켠다")
	expect(Kit.firing(h) and Kit.isToggle(h, "ax_echo") and not Kit.isToggle(h, "rv_star"), "켜졌다")
	-- 메아리 도끼(2026-10-28 리마스터 — 고르심 「다 모은 한 방에만」): 끝까지 모아 친 한 방이 맞은 적마다 하나 · 그 타 피해의 share배(1). 모으지 않은 타 · 덜 모은 타에는 없다
	local levels = Kit.chargeLevels(h)
	local fullOpts = { mul = 1, reach = 0, level = levels }
	for _ = 1, 6 do
		eq(#procs(strike(room, h, "ax_combo", 1, nil), "echo"), 0, "모으지 않은 타에는 떨어지지 않는다")
	end
	eq(#procs(strike(room, h, "ax_combo", 1, { mul = 1, reach = 0, level = levels - 1 }), "echo"), 0, "덜 모은 타에도 떨어지지 않는다")
	for _ = 1, 5 do
		local out = strike(room, h, "ax_combo", 1, fullOpts)
		local main, list = mains(out), procs(out, "echo")
		eq(#main, 1, "모아 친 한 방은 한 숫자")
		eq(#list, 1, "끝까지 모아 친 한 방에 하나")
		if #list == 1 and #main == 1 then
			eq(list[1].mob, a.id, "그 적에게 떨어진다")
			eq(list[1].dmg, math.max(1, math.floor(main[1].dmg * tg.share + 0.5)), "그 타 피해만큼(share 1)")
			expect(list[1].sy < a.y - 30 and math.abs(list[1].sx - a.x) <= 4, "머리 위에서 떨어진다(맞고 조금 밀린 그 자리)")
		end
	end
	eq(Kit.toggle(h), false, "끈다")
	for _ = 1, 3 do
		eq(#procs(strike(room, h, "ax_combo", 1, fullOpts), "echo"), 0, "꺼 두면 나가지 않는다")
	end
	-- 레벨 1이면 그 타의 FLOOR배(스킬 레벨의 세기)
	local room1, h1 = arena("axion", { ax_echo = 1 })
	Kit.toggle(h1)
	local out1 = strike(room1, h1, "ax_combo", 1, fullOpts)
	local e1 = procs(out1, "echo")[1]
	expect(e1 ~= nil and e1.dmg == math.max(1, math.floor(mains(out1)[1].dmg * tg.share * FLOOR + 0.5)), "레벨 1의 메아리 도끼는 그 타의 FLOOR배")
	-- 메아리 도끼로 쓰러뜨려도 잡은 것이다(경험치 · 떨어지는 것) — 흩어짐 없이 재어 그 타 · 도끼의 피해를 정해 둔다(도끼가 그 타의 0.2배라 흩어짐 ±10%면 갈리지 않는다)
	local spread = COMBAT.rules.spread
	COMBAT.rules.spread = 0
	local roomK, hK, aK = arena("axion", { ax_echo = 10 })
	Kit.toggle(hK)
	local xp0 = hK.xp + hK.level * 1e9
	local probe = strike(roomK, hK, "ax_combo", 1, fullOpts)
	aK.hp = math.floor(mains(probe)[1].dmg * (1 + tg.share / 2)) -- 제 타로는 안 쓰러지고 메아리 도끼(그 타의 share배)로 쓰러지게
	local outK = strike(roomK, hK, "ax_combo", 1, fullOpts)
	COMBAT.rules.spread = spread
	expect(outK ~= nil and #outK.kills == 1 and outK.kills[1].mob == aK.id and #procs(outK, "echo") == 1, "메아리 도끼가 쓰러뜨린 것도 잡은 것으로 친다")
	expect(hK.xp + hK.level * 1e9 > xp0, "경험치를 받는다")

	-- 힘 모으기
	local core = KIT.axion.core
	local hc = Hero.new(2, "axion")
	local lv0, m0, r0 = Kit.charge(hc, "ax_slam", 5)
	expect(lv0 == 0 and m0 == 1 and r0 == 0 and Kit.chargeTime(hc, "ax_slam") == 0, "배우지 않았으면 모이지 않는다")
	hc.skills.ax_charge = 10
	eq(Kit.chargeTime(hc, "ax_slam"), core.per.ax_slam * core.levels, "대지 강타를 끝까지 모으는 시간")
	eq(Kit.chargeTime(hc, "ax_combo"), core.per.ax_combo * core.levels, "도끼 내려찍기를 끝까지 모으는 시간")
	eq(Kit.chargeTime(hc, "ax_dash"), 0, "돌진은 모을 수 없다")
	-- 다른 직업(2026-12-10 — 대시보드 오류 「kit:413: attempt to index number with 'rv_fan'」 하루 800번 남짓): 리븐의 core.per는 숫자(표식의 세기)라
	--  폰의 단추를 누르고 있을 때 이어 쓸지 묻는 셈(boot repeats → chargeTime)이 끊겼다 — 어느 직업의 어느 1차 기술이든 끊기지 않고 0 · 0단계
	for class, kd in KIT do
		local ho = Hero.new(2, class)
		if kd.core.id then -- (핵심 장치가 없는 직업 — 궁수: 2026-12-23 S845 — 은 찍을 것이 없다 · 아래의 셈은 그대로 끊기지 않아야 한다)
			ho.skills[kd.core.id] = 10
		end
		for _, id in kd.skills do
			local okT, tm = pcall(Kit.chargeTime, ho, id)
			local okC, lvC = pcall(Kit.charge, ho, id, 5)
			local okA, mulA = pcall(Kit.chargeAt, ho, 2, id)
			expect(okT and okC and okA, ("%s %s: 모으기 셈이 끊기지 않는다 — %s"):format(class, id, tostring(if not okT then tm elseif not okC then lvC else mulA)))
			if class ~= "axion" then
				expect(okT and tm == 0 and okC and lvC == 0, ("%s %s: 모을 수 없다(0초 · 0단계)"):format(class, id))
			end
		end
	end
	-- 모은 한 방 = 모으지 않은 한 방 x (쓰는 시간 + 단계 x per) ÷ 쓰는 시간 x (1 + 단계 x bonus) — 끝까지 모으면 초당 피해가 1 + 단계 x bonus배(2026-10-28 사용자 "시간을 생각해서 dps 계산을해서")
	local function timeOf(id)
		local t = 0
		for _, sg in COMBAT.skills[id].segs do
			t += sg.time
		end
		return t
	end
	local per, T = core.per.ax_slam, timeOf("ax_slam")
	for _, c in { { 0, 0 }, { per - 0.01, 0 }, { per, 1 }, { per * 2 - 0.01, 1 }, { per * 2, 2 }, { 9, 2 }, { -1, 0 } } do
		local lv, mul, reach = Kit.charge(hc, "ax_slam", c[1])
		eq(lv, c[2], ("대지 강타를 %.2f초 모으면 %d단계"):format(c[1], c[2]))
		near(mul, (1 + c[2] * core.bonus[2]) * (T + c[2] * per) / T, 1e-9, "모은 시간만큼 · 단계마다 초당 피해 +12%(마스터)")
		near(mul * T / (T + c[2] * per), 1 + c[2] * core.bonus[2], 1e-9, "그 단계로 치면 초당 피해가 1 + 단계 x bonus배")
		eq(reach, c[2] * core.reach, "단계마다 닿는 거리 +10")
	end
	eq((Kit.charge(hc, "ax_combo", core.per.ax_combo)), 1, "도끼 내려찍기는 per초에 한 단계")
	expect(core.per.ax_slam < core.per.ax_combo, "사냥기(대지 강타)가 보스기(도끼 내려찍기)보다 빨리 모인다")
	hc.skills.ax_charge = 1
	near(select(2, Kit.charge(hc, "ax_slam", per * 2)), (1 + 2 * core.bonus[1]) * (T + 2 * per) / T, 1e-9, "레벨 1이면 단계마다 초당 피해 +8%")
	-- 끝까지 모은 한 방이 그 시간 동안 톡톡 친 것보다 세다(어느 레벨이든)
	for _, lv in { 1, 5, 10 } do
		hc.skills.ax_charge = lv
		for _, id in { "ax_slam", "ax_combo" } do
			local n, mul = Kit.charge(hc, id, 9)
			local t = timeOf(id)
			expect(n == 2 and mul / (t + n * core.per[id]) > 1.1 / t, ("끝까지 모은 %s의 초당 피해가 톡톡 친 것의 1.1배를 넘는다 Lv.%d"):format(id, lv))
		end
	end
	hc.skills.ax_charge = 1
	-- 모아 친 타: 피해가 그 배수만큼, 닿는 거리가 그만큼 는다(같은 씨앗의 방 둘로 견준다 — 흩어짐이 같다)
	local roomA, hA, aA = arena("axion", { ax_charge = 10 }, 11)
	local roomB, hB, aB = arena("axion", { ax_charge = 10 }, 11)
	local _, mul2, reach2 = Kit.charge(hA, "ax_slam", 0.6)
	local plain = strike(roomA, hA, "ax_slam", 1, nil)
	local charged = strike(roomB, hB, "ax_slam", 1, { mul = mul2, reach = reach2 })
	-- 피해는 정수로 반올림된다: 비율의 허용 = 두 타의 반올림 몫(0.5씩)만큼(2026-10-28 — 방어구의 공격력이 붙어 보통 타가 57(실제 57.4) · 모아 친 타 121이 되어 0.01을 넘었다)
	near(charged.hits[1].dmg / plain.hits[1].dmg, mul2, math.max(0.01, (1 + mul2) * 0.5 / plain.hits[1].dmg), "끝까지 모아 치면 피해가 그 배수만큼")
	expect(charged.hits[1].big == true, "모아 친 타는 센 타로 뜬다")
	local slamBox = COMBAT.skills.ax_slam.hits[1].box
	aA.x, aB.x = X + slamBox[2] + 12, X + slamBox[2] + 12 -- 보통은 닿지 않는 자리(졸개의 몸 반폭 6을 넘어서)
	eq(#strike(roomA, hA, "ax_slam", 1, nil).hits, 0, "모으지 않으면 닿지 않는다")
	eq(#strike(roomB, hB, "ax_slam", 1, { mul = mul2, reach = reach2 }).hits, 1, "모으면 20도트 더 닿는다")

	-- 묵직한 몸: 최대 체력 +20%(마스터) — 올릴 때마다 는다
	local hg = Hero.new(3, "axion")
	hg.level, hg.sp = 20, 10
	Hero.recalc(hg)
	local base = N.hpOf("axion", 20, 0)
	eq(hg.maxHp, base, "배우기 전의 체력")
	expect(Hero.skillUp(hg, "ax_grit"), "묵직한 몸을 올린다")
	eq(hg.maxHp, math.floor(base * (1 + KIT.axion.passive.hp / 100 * FLOOR) + 0.5), "레벨 1에 +8%")
	for _ = 2, 10 do
		Hero.skillUp(hg, "ax_grit")
	end
	eq(hg.maxHp, math.floor(base * (1 + KIT.axion.passive.hp / 100) + 0.5), "마스터에 +20%")
	local backG = Hero.unpack(3, Hero.pack(hg))
	eq(backG.maxHp, hg.maxHp, "다시 들어와도 그 체력이다")
end

-- ---- 4) 리븐: 표식 · 그림자 표창 · 날랜 몸 ----
do
	local core, tg, pas = KIT.riven.core, KIT.riven.toggle, KIT.riven.passive
	local room, h, a, b = arena("riven", { rv_mark = 10 })
	b.x = 1400 -- 혼자 세운다
	local first = strike(room, h, "rv_double", 1, nil)
	expect(#first.hits == 1 and first.hits[1].mark == core.time and first.hits[1].crit == nil, "베기에 맞으면 표식 8초(처음 맞을 때는 표식이 없었다)")
	-- 표식은 쌓이지 않는다 — 곧 하나씩 터진다(2026-12-15 S774 · 그 전: 졸개에 표식 8초가 남았다)
	eq(room:marksOf(h, a), 0, "표식은 졸개에 남지 않는다(곧 터진다 — 시험 111)")
	expect(room.laters ~= nil and #room.laters >= 1, "터질 표식이 줄에 섰다(Room:later)")
	-- 표식으로 크리티컬 확률이 오르지 않는다(2026-12-15 S774 사용자 "크리티컬확률을 없애는방향으로" — 그 전: 표식이 있는 적에게 +30%)
	--  크리티컬은 줄(숫자 하나)마다 따로 굴린다(타수 나누기 — 2026-10-14) — 줄마다 센다
	local crits, n = 0, 0
	for _ = 1, 600 do
		local e = strike(room, h, "rv_double", 1, nil).hits[1]
		for i in e.lines or { e.dmg } do
			n += 1
			if (e.crits and e.crits[i]) or (not e.crits and e.crit) then
				crits += 1
			end
		end
		if e.crit then
			expect(e.big == true, "치명타는 센 타로 뜬다")
		end
	end
	eq(crits, 0, ("표식을 거듭 남겨도 치명타가 없다(이 파일은 기본 확률 0) — %d / %d"):format(crits, n))
	room.time += core.time + 1
	local e2 = strike(room, h, "rv_double", 1, nil).hits[1]
	expect(e2.crit == nil and e2.mark == core.time, "맞을 때마다 표식을 알린다")
	-- 쓰러지면 표식이 터지는 차례 · 중독도 지워진다
	a.hp = 1
	local dead = strike(room, h, "rv_double", 1, nil)
	expect(#dead.kills == 1 and a.marks == nil and a.poison == nil and a.popAt == nil, "쓰러진 졸개의 표식 · 중독은 지워진다")

	-- 그림자 표창: 40% 확률로, 가까운 다른 적에게(없으면 그 적에게) — 그 타 피해의 45%, 표식을 남긴다
	local roomS, hS, aS, bS = arena("riven", { rv_star = 10, rv_mark = 10 })
	Kit.toggle(hS)
	bS.x = X + 120 -- 베기에는 안 맞고 표창은 닿는 자리
	local stars, toOther = 0, 0
	for _ = 1, n do
		aS.marks, bS.marks = nil, nil
		local out = strike(roomS, hS, "rv_double", 1, nil)
		local list = procs(out, "star")
		expect(#list <= 1, "한 타에 표창은 하나까지")
		if #list == 1 then
			stars += 1
			if list[1].mob == bS.id then
				toOther += 1
			end
			eq(list[1].dmg, math.max(1, math.floor(mains(out)[1].dmg * tg.share + 0.5)), "그 타 피해의 45%")
			expect(list[1].mark == core.time and list[1].markN == 1, "표창이 표식을 남긴다(맞은 기록에 하나 — 곧 터진다)")
		end
	end
	expect(stars > n * 0.32 and stars < n * 0.48, ("표창이 날아갈 확률 40%% — %d / %d"):format(stars, n))
	eq(toOther, stars, "가까운 다른 적에게 날아간다")
	bS.x = 1400
	local self1 = nil
	for _ = 1, 60 do
		local list = procs(strike(roomS, hS, "rv_double", 1, nil), "star")
		if #list == 1 then
			self1 = list[1]
			break
		end
	end
	expect(self1 ~= nil and self1.mob == aS.id, "다른 적이 없으면 그 적에게 날아간다")

	-- 날랜 몸: 걸음 +10% · 뛰는 힘 +5% · 받는 피해 -10%
	local hn = Hero.new(4, "riven")
	hn.skills.rv_nimble = 10
	local run, jump = Kit.move(hn)
	near(run, 1 + pas.run / 100, 1e-9, "걸음 +10%")
	near(jump, 1 + pas.jump / 100, 1e-9, "뛰는 힘 +5%")
	near(1 - Kit.cut(hn), pas.cut / 100, 1e-9, "받는 피해 -10%")
	local view = Hero.view(hn)
	near(view.run, 1 + pas.run / 100, 1e-9, "화면에 걸음의 배수가 간다")
	near(view.jump, 1 + pas.jump / 100, 1e-9, "화면에 뛰는 힘의 배수가 간다")
	-- 회피는 없다(2026-12-29 S901 사용자 "회피를 삭제해야해"): 천 번 맞으면 천 번 맞는다 · 그 자리의 받는 피해 감소만큼 덜 아프다
	local roomN = Room.new("hunt", SCENES.scenes.hunt, Random.new(5))
	local bare = Hero.new(5, "riven")
	local function pain(h)
		local sum, hits = 0, 0
		for _ = 1, 1000 do
			h.invuln, h.hp, h.alive = 0, h.maxHp, true
			local events = {}
			roomN:hurtHero(events, h, roomN.mobs[1], 6)
			expect(events[1] == nil or events[1].type ~= "dodge", "피했다는 소식이 없다")
			hits += if h.hp < h.maxHp then 1 else 0
			sum += h.maxHp - h.hp
		end
		return sum / 1000, hits
	end
	local a, na = pain(hn)
	local b, nb = pain(bare)
	eq(na, 1000, "늘 맞는다(날랜 몸)")
	eq(nb, 1000, "늘 맞는다")
	near(a / b, 1 - pas.cut / 100, 0.12, "받는 피해 -10%")
	expect(a < b, "날랜 몸을 배우면 덜 아프다")
end

-- ---- 5) 리퍼: 사신 게이지 · 사신화 · 혼불 · 생기 흡수 ----
do
	local core, tg, pas = KIT.reaper.core, KIT.reaper.toggle, KIT.reaper.passive
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	-- (2026-12-01 소환 리퍼 — 사용자 "사신화 자체를 삭제하고 … 소환수를 소환" · "그냥 게이지 자체를 없애자": 사신 게이지 · 사신화 · 혼불을 보던 검사는 걷었다 → 217_lune_reaper_summoner)
	expect(core.gauge == nil and core.form == nil and COMBAT.buffs.rp_form == nil, "게이지 · 사신화가 설계에 없다")
	local roomG, hG, aG = arena("reaper", { rp_soul = 10 })
	strike(roomG, hG, "rp_double", 1, nil)
	eq(hG.kit.mark, aG, "낫 기술이 맞은 적 = 지목의 적(소환수가 먼저 노릴 적)")
	eq(Hero.skillLevel(Hero.new(9, "reaper"), "rp_form"), 1, "두건 쓴 눈은 1차부터(처음부터 준다 — 그 전의 사신화처럼)")
	local roomW, hW = arena("reaper", { rp_wisp = 10 })
	Kit.toggle(hW)
	eq(#procs(strike(roomW, hW, "rp_double", 1, nil), "wisp"), 0, "지목을 켜 두어도 따라 나가는 타(혼불)는 없다")
	expect(tg.focus > 0 and Kit.focus(hW) > 1, "지목된 적에게 소환수의 데미지 +")
	near(core.sumDmg, 0.2, 1e-9, "망령 지배: 소환수의 데미지 +20%(마스터)")

	-- 생기 흡수(2026-10-31 사용자: "피흡도 처치시 흡혈로 해서 보스전에서는 흡혈효율이 좋지않은데 사냥에서는 흡혈 잘되게"): 맞히기만 해서는 되찾지 않는다 · 쓰러뜨릴 때마다 최대 체력의 kill%
	local roomD, hD, aD, bD = arena("reaper", { rp_drain = 10 })
	bD.x = X + 30 -- 둘이 같이 맞는다
	hD.hp = math.floor(hD.maxHp / 2)
	local hp0 = hD.hp
	local outD = strike(roomD, hD, "rp_double", 1, nil)
	eq(#mains(outD), 2, "둘이 맞는다")
	eq(outD.heal, nil, "맞히기만 해서는 되찾지 않는다(보스전에서는 흡혈이 거의 없다)")
	eq(hD.hp, hp0, "체력 그대로")
	aD.hp, bD.hp = 1, 1 -- 한 대에 쓰러진다
	local outK = strike(roomD, hD, "rp_double", 1, nil)
	local healWant = math.max(1, math.floor(hD.maxHp * pas.kill / 100 + 0.5))
	expect(#outK.kills == 2 and outK.heal == healWant * 2 and hD.hp == hp0 + healWant * 2, ("둘을 쓰러뜨리면 둘만큼 — 한 마리에 최대 체력의 %d%% (%s)"):format(pas.kill, tostring(outK.heal)))
end

-- ---- 6) 무니: 달의 위상 · 수정 조각 · 지키는 마음(2026-11-20 — 땅의 수정(수정 공명)은 없앤다: 사용자 "좀더 단순하게 딜러, 힐러여야해" · 자세한 것은 169) ----
do
	local core, tg, pas = KIT.mooni.core, KIT.mooni.toggle, KIT.mooni.passive
	local room, h, a = arena("mooni", { mn_reson = 10 })
	a.hp, a.maxHp = 1e9, 1e9
	h.x = a.x - 14
	local out1 = strike(room, h, "mn_spin", 1, nil)
	expect(#mains(out1) >= 1, "대검이 맞는다")
	eq(#room.crystals, 0, "땅에 수정이 맺히지 않는다")
	eq(out1.crystals, nil, "수정을 알리지 않는다")
	eq(h.kit.phase, 1, "대검 기술(1차)이 맞으면 달이 한 칸")
	strike(room, h, "mn_thrust", 1, nil)
	eq(h.kit.phase, core.need - 1, "두 번째: 가득")
	expect(Kit.empower(h, "mob") ~= nil and Kit.empower(h, "boss") ~= nil, "가득 찬 뒤의 대검 기술은 월광 일격")
	-- 수정 조각: 대검에서 하나(땅의 수정이 없다)
	local roomT, hT = arena("mooni", { mn_reson = 10, mn_shard = 10 })
	hT.kit.on = true
	roomT.mobs[1].hp, roomT.mobs[1].maxHp = 1e9, 1e9
	hT.x = roomT.mobs[1].x - 14
	local s1 = procs(strike(roomT, hT, "mn_thrust", 1, nil), "shard")
	expect(#s1 == 1 and s1[1].sx == hT.x, "조각 하나가 대검에서 날아간다")
	expect(tg.heal > 0 and tg.healCd > 0, "설계: 달빛 방울")

	-- 지키는 마음: 받는 피해 -5%(수정 곁의 두 배는 없다)
	local ho = Hero.new(6, "mooni")
	ho.skills.mn_oath = 10
	near(Kit.cut(ho, false), 1 - pas.cut / 100, 1e-9, "받는 피해 -5%")
	eq(Kit.cut(ho, true), Kit.cut(ho, false), "수정 곁의 두 배는 없다")
	local roomO = Room.new("hunt", SCENES.scenes.hunt, Random.new(5))
	roomO.mobs[1].lv = 100
	local plainHero = Hero.new(7, "mooni")
	for _, x in { ho, plainHero } do
		x.level = 100
		Hero.recalc(x)
		x.hp, x.x, x.y = x.maxHp, X, Y
	end
	local function hitOnce(who)
		who.invuln, who.hp = 0, who.maxHp
		local events = {}
		roomO:hurtHero(events, who, roomO.mobs[1], 1)
		return events[1].dmg
	end
	local base = hitOnce(plainHero)
	near(hitOnce(ho) / base, 1 - pas.cut / 100, 0.03, "맞으면 5% 덜 아프다")
	expect(not roomO:nearCrystal(ho), "땅의 수정이 없다")
end

-- ---- 7) 살라맨더: 열기 · 불티 · 뜨거운 피 ----
do
	local core, tg, pas = KIT.salamander.core, KIT.salamander.toggle, KIT.salamander.passive
	local room, h, a = arena("salamander", { sl_heat = 10 })
	-- 연환(2026-11-30 사용자 "서로다른스킬로 쌓아서 터지는 콤보형"): 「직전에 센 기술과 다른」 연환 기술을 맞힐 때만 한 단(gain 20) — 같은 기술을 거듭 맞히면 오르지 않는다.
	--  50부터 달아오름: 맞힐 때마다 불꽃이 한 번 더(그 타의 20%). (그 전 2026-11-04: 아무 기술이나 맞을 때마다 + gain 34)
	local each = core.gain
	local hits = math.ceil(core.max / each) + 1
	local ids = { "sl_punch", "sl_meteor" }
	eq(core.chain.step, core.gain, "한 번 = 한 단(gain = chain.step)")
	eq(Kit.chainSteps(h), 0, "처음은 0단")
	for i = 1, hits do
		do
			-- 직전에 센 기술을 한 번 더: 오르지 않는다(이음만 잇는다)
			local keepHeat = h.kit.heat
			if i > 1 then
				h.kit.heatT = 1
				strike(room, h, ids[(i - 1) % 2 + 1], 1, nil)
				expect(h.kit.heat == keepHeat and h.kit.heatT == 0, ("같은 기술을 거듭 맞히면 오르지 않는다 · 이음은 이어진다 %d"):format(i))
			end
		end
		local out = strike(room, h, ids[i % 2 + 1], 1, nil)
		near(h.kit.heat, math.min(core.max, i * each), 1e-6, ("열기 %d"):format(i))
		eq(Kit.chainSteps(h), math.min(5, i), ("연환 %d단"):format(i))
		near(Kit.chainMul(h), 1 + math.min(5, i) * core.chain.dmg * Kit.scale(h, "core"), 1e-9, ("단마다 데미지 +3%%(열기 마스터) — %d단"):format(i))
		expect(out.kit == true, "열기가 올랐다고 알린다")
		local flames = procs(out, "flame")
		if i * each >= core.hot then
			-- (불덩이 던지기는 곁의 적도 맞는다 — 맞은 적마다 불꽃 하나)
			expect(#flames == #mains(out) and #flames >= 1 and flames[1].mob == mains(out)[1].mob and flames[1].dmg == math.max(1, math.floor(mains(out)[1].dmg * core.share + 0.5)), ("달아오르면 불꽃이 한 번 더 %d"):format(i))
		else
			eq(#flames, 0, ("아직 달아오르지 않았다 %d"):format(i))
		end
	end
	expect(Kit.hot(h) and Kit.view(h).hot == true and Kit.view(h).heat == core.max, "달아올랐다")
	-- 달아오름은 강화판으로 열기를 써도 이어진다(2026-11-07 사용자 "계속 때리고 막타치면 열기 빠지는데 뎀감효과가 깜빡깜빡 거리는거"): 열기가 0이 돼도 꺼지지 않고, 식어서 기준 아래로 내려갈 때만 꺼진다(아래)
	do
		local keep = h.kit.heat
		h.kit.heat = 0
		expect(Kit.hot(h) and Kit.view(h).hot == true, "강화판으로 열기를 다 써도 달아오름(받는 피해 감소)은 이어진다")
		h.kit.heat = keep
	end
	-- 끊긴다(2026-11-30): cool초(3) 동안 아무것도 맞히지 못하면 한꺼번에 0단 · 달아오름도 풀린다(그 전 2026-11-03: 6초 뒤부터 초마다 15씩 식었다)
	local changed = Kit.tick(h, core.cool - 0.5)
	expect(not changed and h.kit.heat == core.max, "끊기는 때 전에는 그대로다")
	local cut = Kit.tick(h, 0.6)
	expect(cut and h.kit.heat == 0 and not Kit.hot(h) and h.kit.chainLast == nil, "cool초 동안 못 맞히면 한꺼번에 0단 · 달아오름이 풀린다(알린다)")
	eq(Kit.chainSteps(h), 0, "끊기면 0단")
	strike(room, h, "sl_punch", 1, nil)
	eq(h.kit.heatT, 0, "맞히면 끊기는 때를 다시 센다")
	a.x = 1400
	local heat0 = h.kit.heat
	h.kit.chainLast = nil -- (직전에 센 기술이 없어도)
	strike(room, h, "sl_punch", 1, nil)
	eq(h.kit.heat, heat0, "못 맞히면 오르지 않는다")
	-- 한 판에 한 번: 같은 판(opts)의 둘째 타는 세지 않는다 · 서로 다른 기술 다섯 판이면 가득(여섯째가 용권) · 차수와 상관없다
	a.x = X + 14
	local job0 = h.job
	h.job, h.kit.heat, h.kit.chainLast = 4, 0, nil
	for i = 1, 5 do
		local cast = { mul = 1, reach = 0, level = 0 }
		strike(room, h, ids[i % 2 + 1], 1, cast)
		strike(room, h, ids[i % 2 + 1], 2, cast)
		near(h.kit.heat, math.min(core.max, i * core.gain), 1e-6, ("한 판에 한 번 — %d판"):format(i))
	end
	eq(h.kit.heat, core.max, "서로 다른 기술 다섯 판이면 가득(여섯째가 용권)")
	-- 끓는 피(3차 패시브 마스터 — 2026-12-01 밤 S574): 쌓이는 빠르기는 그대로(한 번에 gain · 다섯 번이면 가득 — 사용자 "끓는 피는 연환이 더 빨리쌓이는효과는 있어서는안된다") · 끊기기까지 cool x (1 + slow)
	do
		local P2 = COMBAT.passive.sl_heat2.fx
		local roomH, hH = arena("salamander", { sl_heat = 10, sl_heat2 = 10 })
		for i = 1, 5 do
			strike(roomH, hH, ids[i % 2 + 1], 1, nil)
			near(hH.kit.heat, math.min(core.max, i * core.gain), 1e-6, ("끓는 피 — %d번(빨리 쌓지 않는다)"):format(i))
		end
		eq(hH.kit.heat, core.max, "끓는 피여도 다섯 번이면 가득")
		Kit.tick(hH, core.cool + 0.1)
		eq(hH.kit.heat, core.max, "끓는 피: cool초가 지나도 아직 이어진다")
		Kit.tick(hH, core.cool * P2.slow)
		eq(hH.kit.heat, 0, "끓는 피: cool x (1 + slow)초 뒤에 끊긴다")
	end
	-- 연환에 들지 않는 것(놓인 것 · 따라붙는 것 — id 없이)은 이음만 잇는다 · 열기를 배우지 않았으면 단도 배수도 없다
	do
		local _, hN = arena("salamander", { sl_heat = 10 })
		hN.kit.heat, hN.kit.heatT = 40, 2
		Kit.gainHeat(hN, nil, nil)
		expect(hN.kit.heat == 40 and hN.kit.heatT == 0, "id 없이 맞힌 것: 오르지 않고 이음만 잇는다")
		local _, hZ = arena("salamander", {})
		hZ.kit.heat = 100
		expect(Kit.chainSteps(hZ) == 0 and Kit.chainMul(hZ) == 1, "열기를 배우지 않았으면 연환의 단 · 배수가 없다")
		expect(Kit.chainPair(hN, "sl_punch", "sl_slam") and not Kit.chainPair(hN, "sl_punch", "sl_punch") and not Kit.chainPair(hN, "sl_punch", "sl_roll") and not Kit.chainPair(hZ, "sl_punch", "sl_slam"), "잇기의 짝: 서로 다른 연환 기술끼리 · 열기를 배운 사람만")
	end
	-- 폭주 동안은 서버의 열기도 가득한 채 고정(2026-11-03 — 열기 폭발이 서버의 열기를 쓴다)
	h.buffs.sl_overheat = { t = 20, dur = 20 }
	h.kit.heat = 10
	Kit.tick(h, 0.1)
	eq(h.kit.heat, core.max, "폭주 동안 열기 가득")
	h.buffs.sl_overheat = nil
	h.job, h.kit.heat = job0, 0

	-- 강화판(2026-11-04 사용자 "게이지를 가득채우면 불길에 휩싸이면서 사냥기, 보스기 가 강화되고 강화된 스킬들은 퀵슬롯에서 빛나는거야 그리고 그 스킬을 사용하면 열기가 모두 소모되면서
	--  원래스킬이아니라 더 강력한 스킬이 나가는거라고"): 열기가 가득(폭주면 늘) 찬 채 쓴 사냥기 · 보스기의 판 = Kit.empower — 열기를 모두 쓰고(용광로 심장이면 enhAfter에서) 그 판의 모든 타 x (1 + x[차수] x 열기의 세기 + 패시브의 enh).
	--  화면이 그리지 않은 판(want false) · 사냥기도 보스기도 아닌 것 · 덜 찬 열기는 강화하지 않는다(열기 그대로). 강화판의 타는 열기를 채우지 않는다(kitAfter의 opts.enh)
	do
		local enh = core.enh
		local roomB, hB, aB, bB = arena("salamander", { sl_heat = 10 })
		hB.kit.heat = core.max - 1
		eq(Kit.empower(hB, "boss", nil), nil, "덜 찼으면 강화판이 아니다")
		eq(hB.kit.heat, core.max - 1, "열기 그대로")
		hB.kit.heat = core.max
		eq(Kit.empower(hB, "boss", false), nil, "화면이 강화판으로 그리지 않은 판은 강화하지 않는다")
		eq(Kit.empower(hB, "attack", nil), nil, "공격기(화룡 승천)는 강화판이 없다")
		eq(Kit.empower(hB, "nuke", true), nil, "큰 기술(화산권)은 강화판이 없다")
		eq(hB.kit.heat, core.max, "그동안 열기는 가득한 채")
		local mul = Kit.empower(hB, "mob", true, "sl_meteor")
		near(mul or 0, 1 + enh.x[1] * Kit.scale(hB, "core"), 1e-9, "1차 사냥기의 강화판 = 1 + x[1] x 열기의 세기")
		eq(hB.kit.heat, 0, "열기를 모두 썼다")
		-- 용권은 그 자신이 새 이음의 첫 기술(2026-11-30): 바로 뒤에 같은 기술을 맞혀도 오르지 않고, 다른 기술이면 오른다
		eq(hB.kit.chainLast, "sl_meteor", "용권으로 쓴 기술이 직전에 센 기술이 된다")
		strike(roomB, hB, "sl_meteor", 1, nil)
		eq(hB.kit.heat, 0, "용권 바로 뒤의 같은 기술: 오르지 않는다")
		strike(roomB, hB, "sl_punch", 1, nil)
		eq(hB.kit.heat, core.gain, "용권 뒤의 다른 기술: 한 단")
		hB.kit.chainLast = nil
		-- 1차의 판(skillHit의 opts): 같은 타가 그 배수만큼 세고, 열기를 채우지 않는다
		hB.kit.heat = 0
		local base = mains(strike(roomB, hB, "sl_punch", 1, nil))[1].dmg
		local heat1 = hB.kit.heat
		hB.kit.heat = 0
		local boosted = mains(strike(roomB, hB, "sl_punch", 1, { mul = mul, reach = 0, level = 0, enh = true }))[1].dmg
		near(boosted / base, mul, RULES.spread / 50 + 0.02, "강화판의 타 = 보통 타 x 배수")
		expect(heat1 > 0 and hB.kit.heat == 0, "보통 타는 열기를 채우고 강화판의 타는 채우지 않는다")
		-- 1차 강화판의 범위(core.enh.first): 불덩이 던지기(2026-11-04 1차 사냥기)는 앞으로 60 더 · 위로 3배 — 보통 판이 못 닿는 자리(앞 180 · 위 40)의 적이 맞는다
		local far = enh.first.sl_meteor
		local keepX, keepY, keepB = aB.x, aB.y, bB.x
		aB.x, aB.y, bB.x = hB.x + 180, hB.y - 40, hB.x + 1200
		eq(#mains(strike(roomB, hB, "sl_meteor", 1, nil)), 0, "보통 불덩이 던지기는 앞 180 · 위 40에 닿지 않는다")
		expect(#mains(strike(roomB, hB, "sl_meteor", 1, { mul = 1, reach = far.reach, tall = far.up, level = 0, enh = true })) == 1, "강화판 불덩이 던지기는 닿는다")
		aB.x, aB.y, bB.x = keepX, keepY, keepB
		-- 4차 · 패시브(폭열 · 용광로 심장 · 백열 — 다 마스터): 배수 + 셋의 enh · 쓴 뒤 연환 0 · 용광로 심장의 잔열(after초)
		local P = COMBAT.passive
		hB.skills.sl_vent, hB.skills.sl_furnace, hB.skills.sl_sun = 10, 10, 15
		hB.job = 4
		Hero.recalc(hB)
		hB.kit.heat = core.max
		mul = Kit.empower(hB, "boss", nil)
		near(mul or 0, 1 + enh.x[4] * Kit.scale(hB, "core") + P.sl_vent.fx.enh + P.sl_furnace.fx.enh + P.sl_sun.fx.enh, 1e-9, "4차의 강화판 = 1 + x[4] x 열기의 세기 + 폭열 + 용광로 심장 + 백열")
		eq(hB.kit.heat, 0, "용권은 다섯 단을 모두 쓴다(용광로 심장도 — 2026-12-01 밤 S574 · 그 전: 열기 14 ~ 20이 남았다)")
		eq(hB.kit.afterT, P.sl_furnace.fx.after, "용광로 심장: 용권을 쓴 뒤 잔열 " .. P.sl_furnace.fx.after .. "초")
		local atk0 = Passives.atk(hB)
		Kit.tick(hB, P.sl_furnace.fx.after + 0.1)
		eq(hB.kit.afterT, 0, "잔열이 다 줄었다")
		near(atk0 / Passives.atk(hB), 1 + P.sl_furnace.fx.afterDmg, 1e-6, "잔열 동안 데미지 +" .. P.sl_furnace.fx.afterDmg * 100 .. "%")
		-- 폭주: 열기가 가득한 채 — 쓸 때마다 강화판 · 열기는 그대로
		hB.buffs.sl_overheat = { t = 20, dur = 20, pow = 1 }
		hB.kit.heat = 10
		expect(Kit.empower(hB, "mob", nil) ~= nil and Kit.empower(hB, "boss", nil) ~= nil, "폭주 동안은 덜 찼어도 늘 강화판")
		eq(hB.kit.heat, 10, "폭주 동안은 열기를 쓰지 않는다(Kit.tick이 가득으로 고정한다)")
		hB.buffs.sl_overheat = nil
		-- 다른 직업은 강화판이 없다
		local _, hR = arena("reaper", {})
		eq(Kit.empower(hR, "boss", true), nil, "리퍼는 강화판이 없다")
		-- 2~4차의 판(Caster:begin): 가득 찬 채 시작하면 ctx.enh · g.s.enh · 열기를 쓴다 / 화면이 false면 그대로
		local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
		local roomC, hC = arena("salamander", { sl_heat = 10, sl_slam = 20 })
		hC.job = 2
		hC.kit.heat = core.max
		local cast = Caster.new(roomC)
		local ok, _, began = cast:begin(hC, "sl_slam", 1, nil, { hot = false })
		expect(ok and began == false and hC.kit.heat == core.max, "화면이 그리지 않은 판: 보통으로 · 열기 그대로")
		cast:drop(hC)
		ok, _, began = cast:begin(hC, "sl_slam", 1, nil, { hot = true })
		local act = cast.actors[hC]
		expect(ok and began == true and act.skill.ctx.enh ~= nil and rawget(act.g.s, "enh") == true and hC.kit.heat == 0, "가득 찬 채 시작한 화염 강타 = 강화판(ctx.enh · g.s.enh) · 열기를 썼다")
		near(act.skill.ctx.enh, 1 + enh.x[2] * Kit.scale(hC, "core"), 1e-9, "2차의 배수")
	end

	-- 불티: 주먹이 맞을 때마다 가까운 다른 적(없으면 그 적)에게 — 그 타 피해의 18%
	local roomE, hE, aE, bE = arena("salamander", { sl_ember = 10 })
	Kit.toggle(hE)
	bE.x = X + 120
	for _ = 1, 20 do
		local out = strike(roomE, hE, "sl_punch", 1, nil)
		local list = procs(out, "ember")
		expect(#list == 1 and list[1].mob == bE.id and list[1].dmg == math.max(1, math.floor(mains(out)[1].dmg * tg.share + 0.5)), "맞을 때마다 불티가 다른 적에게")
	end
	bE.x = 1400
	local alone = procs(strike(roomE, hE, "sl_punch", 1, nil), "ember")
	expect(#alone == 1 and alone[1].mob == aE.id, "다른 적이 없으면 그 적에게")
	-- 사출기의 타는 사출기를 다시 부르지 않는다
	eq(#strike(roomE, hE, "sl_punch", 1, nil).hits, 2, "제 타 하나 + 불티 하나뿐")

	-- 뜨거운 피: 초마다 최대 체력의 regen%(2026-10-23 0.5 → 0.3 — 피흡 너프) · 달아오름 동안 걸음 +10%
	local hb = Hero.new(8, "salamander")
	hb.level = 30
	hb.skills.sl_blood, hb.skills.sl_heat = 10, 10
	Hero.recalc(hb)
	hb.hp = math.floor(hb.maxHp / 2)
	local hp0, healedSum = hb.hp, 0
	for _ = 1, 100 do
		local _, healed = Kit.tick(hb, 0.1)
		healedSum += healed
	end
	near(healedSum + hb.kit.regen, hb.maxHp * pas.regen / 100 * 10, 0.05, ("10초에 최대 체력의 %s%%(찬 것 + 아직 1 못 채운 나머지)"):format(tostring(pas.regen * 10)))
	eq(hb.hp, hp0 + healedSum, "체력이 찬다")
	hb.hp = hb.maxHp
	eq(select(2, Kit.tick(hb, 5)), 0, "가득하면 차지 않는다")
	expect((Kit.move(hb)) == 1, "식어 있으면 걸음 그대로")
	hb.kit.heat = core.hot
	near((Kit.move(hb)), 1 + pas.run / 100, 1e-9, "달아오름 동안 걸음 +10%")
end

-- ---- 8) 켜 둔 것은 저장된다 · 퀵슬롯에 놓인다 ----
do
	local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
	for _, class in CLASSES.order do
		local id = KIT[class].toggle.id
		local h = Hero.new(9, class)
		h.level = 10 -- 스킬 포인트를 받은 레벨(받은 것보다 많이 찍힌 저장은 스킬을 되돌린다)
		expect(not Hero.canSlot(h, id), "배우지 않은 사출기는 칸에 놓지 못한다 " .. class)
		h.skills[id] = 1
		expect(Hero.canSlot(h, id), "배운 사출기는 칸에 놓는다 " .. class)
		expect(not Hero.canSlot(h, KIT[class].core.id) and not Hero.canSlot(h, KIT[class].passive.id), "장치 · 패시브는 칸에 놓지 않는다 " .. class)
		local placed = Quick.place(h.slots, id, 6)
		expect(placed ~= nil and Hero.setSlots(h, placed) and h.slots[6] == id, "퀵슬롯에 놓인다 " .. class)
		eq(Kit.toggle(h), true, "켠다 " .. class)
		expect(Hero.view(h).kit.on == true and Hero.pack(h).kitOn == true, "켠 것이 화면과 저장에 실린다 " .. class)
		local back = Hero.unpack(9, Hero.pack(h))
		expect(back ~= nil and back.kit.on == true and back.slots[6] == id, "다시 들어와도 켜져 있고 칸에 그대로다 " .. class)
		local saved = Hero.pack(h)
		saved.skills[id] = nil
		expect(Hero.unpack(9, saved).kit.on == false, "배우지 않은 사출기는 켜진 채로 되살아나지 않는다 " .. class)
		for _, other in CLASSES.order do
			if other ~= class then
				expect(not Hero.canSlot(h, KIT[other].toggle.id), "다른 직업의 사출기는 놓지 못한다")
			end
		end
	end
end

-- ---- 사출기 강화(2~4차 패시브 — COMBAT.kitUp): 하나 더 · 번지고 튕기고 · 더 자주 더 세게 ----
do
	local UP = COMBAT.kitUp
	-- 그 타의 기록을 갈래로 센다
	local function count(out, kind)
		local n, sum, list = 0, 0, {}
		for _, e in out.hits do
			if e.proc == kind then
				n += 1
				sum += e.dmg
				table.insert(list, e)
			end
		end
		return n, sum, list
	end
	-- 액시온(2026-10-28 리마스터 — 모두 끝까지 모아 친 한 방에만): 무거운 메아리(도끼의 피해 +) · 울리는 메아리(둘레로 번진다) · 만근(한 단계 더 · 더 세게)
	do
		local room, h, a, b = arena("axion", { ax_echo = 10, ax_echo2 = 10, ax_echo3 = 10 })
		h.level = 120
		h.kit.on = true
		b.x = a.x + 10 -- 옆에 붙은 졸개(번지는 범위 안 · 내려찍기에도 맞는다)
		local out = strike(room, h, "ax_combo", 1, { mul = 1, reach = 0, level = Kit.chargeLevels(h) })
		local n, _, list = count(out, "echo")
		eq(n, #mains(out), "맞은 적마다 도끼 하나")
		local mainA, echoA = nil, nil
		for _, e in out.hits do
			if not e.proc and e.mob == a.id then
				mainA = e.dmg
			end
		end
		for _, e in list do
			if e.mob == a.id then
				echoA = e.dmg
			end
			eq(e.up, 3, "배운 강화를 같이 알린다(무거운 메아리 + 번짐)")
		end
		expect(mainA ~= nil and echoA ~= nil, "그 적에게 떨어진다")
		if mainA and echoA then
			near(echoA / mainA, KIT.axion.toggle.share * (1 + UP.axion.two.share), 0.02, "무거운 메아리: 도끼의 피해 +50%")
		end
		expect((count(out, "splash")) >= 1, "울리는 메아리: 옆의 졸개에게 번진다")
		-- 만근: 힘 모으기 한 단계 더 · 도끼 더 세게
		local room2, h2 = arena("axion", { ax_echo = 10, ax_echo4 = 10 })
		h2.level = 120
		h2.kit.on = true
		eq(Kit.chargeLevels(h2), KIT.axion.core.levels + UP.axion.fast.levels, "만근: 힘 모으기 한 단계 더")
		eq((count(strike(room2, h2, "ax_combo", 1, { mul = 1, reach = 0, level = KIT.axion.core.levels }), "echo")), 0, "만근이면 그 전의 끝 단계로는 모자란다")
		local out2 = strike(room2, h2, "ax_combo", 1, { mul = 1, reach = 0, level = Kit.chargeLevels(h2) })
		local m2, e2 = mains(out2)[1], select(3, count(out2, "echo"))[1]
		expect(m2 ~= nil and e2 ~= nil, "만근: 끝까지 모으면 떨어진다")
		if m2 and e2 then
			near(e2.dmg / m2.dmg, KIT.axion.toggle.share * (1 + UP.axion.fast.more), 0.02, "만근: 도끼의 데미지 +30%")
		end
	end
	-- 리븐: 쌍표창 · 되돌아오는 표창 · 피의 표창(확률이 70%까지)
	do
		local room, h, a, b = arena("riven", { rv_star = 10, rv_mark = 10, rv_star2 = 10, rv_star3 = 10, rv_star4 = 10 })
		h.level = 120
		h.kit.on = true
		local casts, stars, hops = 0, 0, 0
		for _ = 1, 300 do
			local out = strike(room, h, "rv_double", 1)
			local n, _, list = count(out, "star")
			if n > 0 then
				casts += 1
			end
			for _, e in list do
				if e.hop then
					hops += 1
				else
					stars += 1
				end
			end
		end
		near(casts / 300, UP.riven.fast.chance / 100, 0.12, "피의 표창: 마스터에 70%")
		near(stars / casts, 2, 0.05, "쌍표창: 나갈 때마다 둘")
		expect(hops >= casts, "되돌아오는 표창: 튕긴다 " .. hops)
	end
	-- 리퍼: (2026-12-01 소환 리퍼 — 사용자 "사신화 자체를 삭제하고 … 소환수를 소환" · "그냥 게이지 자체를 없애자": 사신 게이지 · 사신화 · 혼불을 보던 검사는 걷었다 → 217_lune_reaper_summoner)
	expect(next(UP.reaper) == nil, "리퍼에게는 사출기를 강화하는 것이 없다(혼불이 없다)")
	-- 무니: 쌍조각 · 꿰뚫는 조각
	do
		local room, h, a, b = arena("mooni", { mn_shard = 10, mn_shard2 = 10, mn_shard3 = 10 })
		h.level = 120
		h.kit.on = true
		b.x = a.x + 40 -- 맞은 적 뒤에 선 졸개
		local out = strike(room, h, "mn_thrust", 1)
		eq((count(out, "shard")), 2, "쌍조각: 조각 둘")
		expect((count(out, "pierce")) >= 1, "꿰뚫는 조각: 뒤의 졸개도 맞는다")
	end
	-- 살라맨더: 겹불티(달아오름 동안 하나 더) · 옮겨붙는 불티 · 불새(더 세게)
	do
		local room, h, a, b = arena("salamander", { sl_ember = 10, sl_heat = 10, sl_ember2 = 10, sl_ember3 = 10 })
		h.level = 120
		h.kit.on = true
		b.x = a.x + 2000 -- 한 마리만 맞게
		local cold = strike(room, h, "sl_punch", 1)
		eq((count(cold, "ember")), 1, "식어 있을 때는 불티 하나")
		h.kit.heat = 100
		local hot = strike(room, h, "sl_punch", 1)
		local n, _, list = count(hot, "ember")
		eq(n, 2, "겹불티: 달아오름 동안 둘")
		b.x = a.x + 60 -- 옆의 졸개: 옮겨붙는다
		local hop = 0
		for _, e in strike(room, h, "sl_punch", 1).hits do
			if e.proc == "ember" and e.hop then
				hop += 1
			end
		end
		expect(hop >= 1, "옮겨붙는 불티 " .. hop)
	end
end
