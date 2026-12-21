-- 「달의 계승자」 — 무니: 「검」(대검 딜러)과 「가호」(힐러) 두 사람이 한 몸(2026-11-20 — 11-19의 것은 사용자가 틀렸다고 해 다시 짰다 · LUNE_PLAN S475).
--  사용자: "벤전스 오브 엔젤을 사용해서 같은 스킬인데 모드변환에따라 스킬이 달라지는거라니까 … 대검운용 딜러랑 힐러를 스위칭해서 사용하는 마치 두가지 캐릭터가 한가지캐릭터에 합쳐져있는 형태"
--   · "검은 검대로 아예 분리되어야하는거지 스위칭이 가능할뿐" · "좀더 단순하게 딜러, 힐러여야해" · 「검」의 정체성 = 넷 가운데 고르신 달의 위상(세 번째 대검 기술마다 월광 일격) · "좋다 무니 이렇게 픽스하고"
--  보는 것(공방 design/jobs.js의 faces · design/combat.js KIT1.mooni · GRACE · CASTRULE.heal · BUFFS · PLACED):
--   ① 모드와 얼굴: 「가호」의 얼굴은 따로 된 이름표(<이름표>_g) — 레벨은 그 스킬의 것 · 「가호」에서만 쓴다 · 얼굴이 있는 스킬은 「검」에서만
--   ② 달빛 응징(검 — 피해 · 치유 없음) ↔ 달빛 치유(가호 — 치유 · 피해 없음) ③ 달빛 낙하(검) ↔ 달빛 세례(가호 — 같은 맵의 멀리 있는 파티원도)
--   ④ 「가호」의 빛의 공격 넷: 피해가 있다 · 세기는 그 차수 사냥기의 60%(달 수정 · 치유와 상관없다) ⑤ 달빛 손길(가장 다친 한 명 — 앞쪽) · 치유의 빛줄기(나와 앞쪽 줄기)
--   ⑥ 달의 위상: 대검 기술이 맞을 때마다 한 칸 → 세 번째 = 월광 일격(더 세다 · 맞으면 달이 빈다) · 헛치면 그대로 · 「가호」에서는 세지 않는다 · keep초 뒤 풀린다
--   ⑦ 달빛 방울(가호의 사출기): 가장 다친 아군 · 쌍조각이면 둘 · 검에는 없다 ⑧ 버프: 달빛 고취(크리티컬) · 만월의 기도(지속 회복) · 달의 요람(원 안에서만) · 달빛 장막
--   ⑨ 치유의 샘(가호의 설치): 곁의 아군이 2초마다 · 수정 가시(검의 공격) ⑩ 받는 피해 감소: 지키는 마음 5% · 수정 곁의 두 배는 없다 ⑪ 수호령(검 = 쏘기 · 가호 = 치유) ⑫ 사냥기의 범위
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local CAST = COMBAT.cast
local TG = COMBAT.kit.mooni.toggle
local CORE = COMBAT.kit.mooni.core
local SUB = 1 / 60
local X, Y = 2000, 176
local ALL = { mn_shard = 10, mn_reson = 10, mn_spin = 20, mn_thrust = 20, mn_wave = 20, mn_smash = 20, mn_heal = 10, mn_plant = 10, mn_burst = 20, mn_ray = 20, mn_arc = 30, mn_divide = 30, mn_fall = 10, mn_sanct = 20, mn_range = 10, mn_tide = 10, mn_bless = 10 }

local function hero(class: string, skills, id: number?)
	local h = Hero.new(id or 1, class)
	h.level = 150
	h.job = 4
	h.skills = {}
	for sid, lv in skills or {} do
		h.skills[sid] = lv
	end
	Hero.faceSkills(h) -- (게임의 표는 처음부터 이렇다 — 표를 통째로 갈아 끼운 검사만 다시 건다)
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	return h
end
local function dry(at: number?)
	local room, foe = Caster.makeDry(X + (at or 14), Y)
	local c = Caster.new(room)
	return room, foe, c
end
-- 그 스킬을 한 번 쓰고 secs초 돌린다 → 적이 잃은 체력
local function use(c, room, h, id: string, mates, secs: number?, foe)
	local before = if foe then foe.hp else 0
	local ok = c:begin(h, id, 1, mates or { h })
	local events = {}
	for _ = 1, math.floor((secs or 1.6) / SUB) do
		room.time += SUB
		c:step(mates or { h }, SUB, events)
	end
	return ok, (if foe then before - foe.hp else 0), events
end

-- ---- ① 모드와 얼굴 ----
do
	local h = hero("mooni", ALL)
	h.kit.on = false
	expect(Kit.grace(h), "배우고 꺼 두면 가호")
	h.kit.on = true
	expect(not Kit.grace(h) and Kit.firing(h), "켜 두면 검")
	expect(not Kit.grace(hero("mooni", {})), "달빛 전환을 배우기 전에는 가호가 아니다(검)")
	eq(Kit.base("mn_spin_g"), "mn_spin", "얼굴의 이름표 → 그 스킬")
	eq(Kit.base("mn_spin"), "mn_spin", "스킬은 그대로")
	eq(h.skills.mn_arc_g, 30, "얼굴의 레벨 = 그 스킬의 레벨")
	eq(Hero.skillLevel(h, "mn_heal_g"), 10, "얼굴의 레벨(함수)")
	eq(rawget(h.skills, "mn_arc_g"), nil, "표에는 그 스킬만 적혀 있다")
	eq(Kit.face(h, "mn_spin"), "mn_spin", "검: 그 스킬 그대로")
	expect(Kit.faceOk(h, "mn_spin") and not Kit.faceOk(h, "mn_spin_g"), "검: 얼굴은 쓰지 못한다")
	h.kit.on = false
	eq(Kit.face(h, "mn_spin"), "mn_spin_g", "가호: 그 얼굴로 나간다")
	eq(Kit.face(h, "mn_guard"), "mn_guard", "얼굴이 없는 스킬은 그대로")
	expect(Kit.faceOk(h, "mn_spin_g") and not Kit.faceOk(h, "mn_spin") and Kit.faceOk(h, "mn_guard"), "가호: 얼굴이 있는 스킬은 쓰지 못한다 · 없는 것은 쓴다")
	local n = 0
	for face, base in COMBAT.faceBase do
		n += 1
		expect(Kitset.skill(face) ~= nil, ("%s: 직업 묶음에 그 얼굴이 있다"):format(face))
		expect(CAST[face] ~= nil or COMBAT.buffs[face] ~= nil or COMBAT.placed[face] ~= nil, ("%s: 게임의 수치가 있다"):format(face))
		eq(COMBAT.faceOf[base], face, ("%s: 스킬 → 얼굴"):format(base))
	end
	eq(n, 13, "얼굴 열셋")
	local grown = Hero.new(7, "mooni")
	expect(grown.skills.mn_spin_g ~= nil and grown.skills.mn_spin_g == grown.skills.mn_spin, "새 캐릭터의 표도 얼굴을 읽는다")
end

-- ---- ② 달빛 응징(검) ↔ 달빛 치유(가호) ----
do
	local function cast(id: string, on: boolean)
		local h = hero("mooni", ALL)
		h.kit.on = on
		h.hp = 1
		local room, foe, c = dry()
		local ok, dmg = use(c, room, h, id, { h }, 1.5, foe)
		return ok, h, dmg
	end
	local okS, hs, dmgS = cast("mn_heal", true)
	expect(okS and dmgS > 0, ("검 달빛 응징: 곁의 적이 맞는다(%d)"):format(dmgS))
	eq(hs.hp, 1, "검 달빛 응징: 체력은 차지 않는다")
	local okG, hg, dmgG = cast("mn_heal_g", false)
	expect(okG and hg.hp > 1, ("가호 달빛 치유: 체력이 찬다(%d)"):format(hg.hp))
	eq(dmgG, 0, "가호 달빛 치유: 적은 맞지 않는다")
	eq(CAST.mn_heal.type, "attack", "설계: 달빛 응징 = 공격기")
	expect(CAST.mn_heal_g.heal ~= nil and CAST.mn_heal_g.heal.hp > 0 and CAST.mn_heal_g.cd == 8, "설계: 달빛 치유의 세기 · 다시 쓰기")
end

-- ---- ③ 달빛 낙하(검) ↔ 달빛 세례(가호) ----
do
	local function cast(id: string, on: boolean)
		local h = hero("mooni", ALL)
		h.kit.on = on
		h.hp = 1
		local far = hero("axion", {}, 2)
		far.x, far.hp = X + 900, 1
		local room, foe, c = dry(60)
		room.alliesOf = function()
			return { h, far }
		end
		local _, dmg = use(c, room, h, id, { h, far }, 1.2, foe)
		return h, far, dmg
	end
	local hs, farS, dmgS = cast("mn_fall", true)
	expect(dmgS > 0, "검 달빛 낙하: 적이 맞는다")
	expect(hs.hp == 1 and farS.hp == 1, "검 달빛 낙하: 아무도 차지 않는다")
	local hg, farG, dmgG = cast("mn_fall_g", false)
	eq(dmgG, 0, "가호 달빛 세례: 적은 맞지 않는다")
	expect(hg.hp > 1 and farG.hp > 1, "가호 달빛 세례: 나와 같은 맵의 멀리 있는 파티원이 찬다")
	eq(CAST.mn_fall_g.cd, 9, "설계: 달빛 세례의 다시 쓰기(달빛 낙하와 같은 스킬 — 2026-12-21 S814 12 → 10초 · S824 9초)")
end

-- ---- ④ 「가호」의 빛의 공격 넷 ----
do
	for _, pair in { { "mn_spin", "mn_spin_g", 30 }, { "mn_wave", "mn_wave_g", 60 }, { "mn_burst", "mn_burst_g", 14 }, { "mn_arc", "mn_arc_g", 60 } } do
		local base, face, at = pair[1], pair[2], pair[3]
		local h = hero("mooni", ALL)
		h.kit.on = false
		local room, foe, c = dry(at)
		local ok, dmg, events = use(c, room, h, face, { h }, 2, foe)
		expect(ok and dmg > 0, ("%s: 적이 맞는다(%d)"):format(face, dmg))
		eq(h.kit.phase, 0, ("%s: 달의 위상을 세지 않는다"):format(face))
		eq(CAST[face].type, "mob", ("%s: 사냥기"):format(face))
		eq(CAST[face].base, base, ("%s: 그 스킬"):format(face))
		local healed = 0
		for _, e in events do
			if e.type == "healed" then
				healed += 1
			end
		end
		eq(healed, 0, ("%s: 치유는 없다"):format(face))
	end
	-- 세기: 그 차수 사냥기의 60%
	local w = COMBAT.cast.mn_wave
	expect(math.abs(CAST.mn_wave_g.rate / w.rate - 0.6) < 0.001, ("별빛 소나기의 세기 = 달빛 파도의 60%%(%.4f / %.4f)"):format(CAST.mn_wave_g.rate, w.rate))
	expect(math.abs(CAST.mn_arc_g.rate / CAST.mn_arc.rate - 0.6) < 0.001, "빛의 심판의 세기 = 만월 베기의 60%")
end

-- ---- ⑤ 치유: 달빛 손길(한 명) · 치유의 빛줄기(나와 앞쪽) ----
do
	local function party()
		local h = hero("mooni", ALL)
		h.kit.on = false
		local front = hero("axion", {}, 2) -- 앞쪽 60점 — 많이 다쳤다
		local back = hero("riven", {}, 3) -- 등 뒤 100점 — 가장 많이 다쳤다
		local far = hero("reaper", {}, 4) -- 앞쪽 300점
		front.x, back.x, far.x = X + 60, X - 100, X + 300
		front.hp, back.hp, far.hp = math.floor(front.maxHp * 0.4), 1, 1
		h.hp = math.floor(h.maxHp * 0.8)
		local room, _, c = dry(600)
		room.alliesOf = function()
			return { h, front, back, far }
		end
		return h, front, back, far, room, c
	end
	local h, front, back, far, room, c = party()
	local hpH, hpF = h.hp, front.hp
	local ok = use(c, room, h, "mn_thrust_g", { h, front, back, far }, 1.2)
	expect(ok and front.hp > hpF, "달빛 손길: 앞쪽에서 가장 다친 한 명이 찬다")
	eq(front.hp - hpF, math.floor(front.maxHp * CAST.mn_thrust_g.heal.hp + 0.5), "달빛 손길: 최대 체력의 hp만큼(마스터)")
	expect(h.hp == hpH and back.hp == 1 and far.hp == 1, "달빛 손길: 나 · 등 뒤 · 멀리 있는 사람은 차지 않는다")
	eq(CAST.mn_thrust_g.cd, 4, "설계: 달빛 손길의 다시 쓰기")
	-- 다친 사람이 없으면 나
	local h2, front2, _, _, room2, c2 = party()
	front2.hp = front2.maxHp
	local was = h2.hp
	use(c2, room2, h2, "mn_thrust_g", { h2, front2 }, 1.2)
	expect(h2.hp > was, "달빛 손길: 앞쪽에 다친 사람이 없으면 내가 찬다")
	-- 빛줄기: 나와 앞쪽 줄기 위
	local h3, front3, back3, far3, room3, c3 = party()
	local a, b = h3.hp, front3.hp
	use(c3, room3, h3, "mn_ray_g", { h3, front3, back3, far3 }, 1.2)
	expect(h3.hp > a and front3.hp > b, "치유의 빛줄기: 나와 앞쪽 줄기 위의 아군이 찬다")
	expect(back3.hp == 1 and far3.hp == 1, "치유의 빛줄기: 등 뒤 · 줄기 밖은 차지 않는다")
	eq(CAST.mn_ray_g.cd, 10, "설계: 치유의 빛줄기의 다시 쓰기")
end

-- ---- ⑥ 달의 위상 ----
do
	local h = hero("mooni", ALL)
	h.kit.on = true
	local room, foe, c = dry()
	foe.hp, foe.maxHp = 1e12, 1e12
	local _, d1 = use(c, room, h, "mn_smash", { h }, 1.4, foe)
	eq(h.kit.phase, 1, "대검 기술이 맞으면 달이 한 칸")
	expect(Kit.empower(h, "boss") == nil, "한 칸: 아직 월광 일격이 아니다")
	local _, d2 = use(c, room, h, "mn_smash", { h }, 1.4, foe)
	eq(h.kit.phase, CORE.need - 1, "두 번째: 두 칸(가득)")
	local mult = Kit.empower(h, "boss")
	expect(mult ~= nil and mult > 1 + CORE.moon / 100 - 0.001, ("가득: 다음 대검 기술은 월광 일격(x%.2f)"):format(mult or 0))
	eq(Kit.empower(h, "attack"), nil, "사냥기 · 보스기가 아니면 월광 일격이 아니다")
	local _, d3 = use(c, room, h, "mn_smash", { h }, 1.4, foe)
	eq(h.kit.phase, 0, "월광 일격이 맞으면 달이 빈다")
	expect(d3 > d1 * (1 + CORE.moon / 100) * 0.8, ("월광 일격은 더 세다(%d → %d)"):format(d1, d3))
	expect(math.abs(d2 - d1) < d1 * 0.2, "둘째는 보통 세기")
	-- 헛치면 달은 그대로 남는다
	local w = hero("mooni", ALL)
	w.kit.on = true
	w.kit.phase = CORE.need - 1
	local roomW, _, cW = dry(900)
	use(cW, roomW, w, "mn_smash", { w }, 1.4)
	eq(w.kit.phase, CORE.need - 1, "헛친 월광 일격: 달이 그대로 남는다")
	-- 공격기(수정 가시 · 달빛 응징)는 세지 않는다
	local k = hero("mooni", ALL)
	k.kit.on = true
	local roomK, foeK, cK = dry(40)
	foeK.hp, foeK.maxHp = 1e12, 1e12
	local _, spike = use(cK, roomK, k, "mn_plant", { k }, 1.4, foeK)
	expect(spike > 0, ("수정 가시: 앞의 적이 맞는다(%d)"):format(spike))
	eq(k.kit.phase, 0, "수정 가시는 달을 채우지 않는다")
	eq(CAST.mn_plant.type, "attack", "설계: 수정 가시 = 공격기")
	eq(CAST.mn_plant.cd, 8, "설계: 수정 가시의 다시 쓰기")
	-- 가호: 가득 차 있어도 월광 일격이 아니다 · 풀리는 시간
	k.kit.phase = CORE.need - 1
	k.kit.on = false
	eq(Kit.empower(k, "mob"), nil, "가호: 월광 일격이 없다")
	k.kit.on = true
	k.kit.phaseT = 0
	Kit.tick(k, CORE.keep - 0.5)
	eq(k.kit.phase, CORE.need - 1, "keep초 전: 달이 남아 있다")
	local changed = Kit.tick(k, 1)
	expect(changed and k.kit.phase == 0, "keep초 동안 맞히지 못하면 달이 풀린다")
	eq(Kit.view(k).phase, 0, "화면에 보내는 값")
	eq(Kit.view(hero("axion", {})).phase, nil, "다른 직업에는 없다")
	-- 장치를 배우기 전
	local n = hero("mooni", { mn_shard = 10, mn_smash = 20 })
	n.kit.on = true
	expect(not Kit.phaseHit(n, nil, false, "boss"), "달의 위상을 배우기 전에는 세지 않는다")
end

-- ---- ⑦ 달빛 방울(가호의 사출기) ----
do
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(5))
	local function setup(skills)
		local h = hero("mooni", skills)
		local m1, m2 = hero("axion", {}, 2), hero("riven", {}, 3)
		local mob = room.mobs[1]
		h.x, h.y, m1.x, m1.y, m2.x, m2.y = mob.x, mob.y, mob.x + 60, mob.y, mob.x - 60, mob.y
		room.alliesOf = function()
			return { h, m1, m2 }
		end
		h.kit.on = false
		h.kit.at = -99
		m1.hp, m2.hp = math.floor(m1.maxHp * 0.5), math.floor(m2.maxHp * 0.7)
		return h, m1, m2, function()
			room:kitAfter(h, { { mob = mob, dmg = 100 } }, h.x, h.y, nil, 1000, { h, m1, m2 }, { hits = {}, kills = {} }, nil)
		end
	end
	local h, m1, m2, hit = setup({ mn_shard = 10, mn_reson = 10 })
	local a, b = m1.hp, m2.hp
	hit()
	eq(m1.hp - a, math.max(1, math.floor(m1.maxHp * TG.heal * Kit.scale(h, "toggle") + 0.5)), "가호: 가장 다친 아군이 최대 체력의 heal만큼 찬다")
	eq(m2.hp, b, "가호: 쌍조각이 없으면 한 명만")
	local again = m1.hp
	hit()
	eq(m1.hp, again, "가호: healCd초 안에는 다시 차지 않는다")
	room.time += TG.healCd + 0.01
	hit()
	expect(m1.hp > again, "가호: healCd초 뒤에는 다시 찬다")
	h.kit.on = true
	room.time += TG.healCd + 0.01
	local s1 = m1.hp
	hit()
	eq(m1.hp, s1, "검: 달빛 방울이 없다")
	-- 쌍조각 · 꿰뚫는 조각
	room.time += 10
	local h2, n1, n2, hit2 = setup({ mn_shard = 10, mn_reson = 10, mn_shard2 = 10, mn_shard3 = 10 })
	local c1, c2 = n1.hp, n2.hp
	hit2()
	expect(n1.hp > c1 and n2.hp > c2, "가호 + 쌍조각: 다친 아군 둘이 찬다")
	eq(n1.hp - c1, math.max(1, math.floor(n1.maxHp * TG.heal * Kit.scale(h2, "toggle") * (1 + COMBAT.kitUp.mooni.pierce.heal) + 0.5)), "가호 + 꿰뚫는 조각: 치유량 +")
end

-- ---- ⑧ 버프: 달빛 고취 · 만월의 기도 · 달의 요람 · 달빛 장막 · 「검」에서는 나에게만 ----
do
	local B = COMBAT.buffs
	local h = hero("mooni", ALL)
	h.kit.on = false
	local base = Passives.crit(h, false)
	local pow = Buffs.cast(h, "mn_smash_g", 0)
	expect(pow ~= nil, "달빛 고취를 건다")
	eq(Buffs.crit(h), B.mn_smash_g.fx.crit, "달빛 고취: 크리티컬 확률 +(마스터)")
	eq((Passives.crit(h, false)), base + B.mn_smash_g.fx.crit, "크리티컬의 셈에 든다")
	eq(B.mn_smash_g.dur, 60, "설계: 달빛 고취 60초(갱신 버프)")
	expect(B.mn_smash_g.fx.one == nil and B.mn_smash_g.fx.party == 9999, "설계: 달빛 고취는 나와 같은 맵의 파티원 모두(2026-11-29 — 그 전: 한 명에게만)")
	-- 만월의 기도: 1초마다 최대 체력의 1%
	local r = hero("mooni", ALL)
	r.kit.on = false
	r.hp = 1
	expect(Buffs.cast(r, "mn_divide_g", 0) ~= nil, "만월의 기도를 건다")
	local got = 0
	for _ = 1, 60 do
		got += Buffs.regen(r, 1 / 60)
	end
	expect(math.abs(got - r.maxHp * B.mn_divide_g.fx.regen) <= 1, ("만월의 기도: 1초에 최대 체력의 regen만큼(%d)"):format(got))
	eq(r.hp, 1 + got, "찬 만큼 체력이 오른다")
	r.hp = r.maxHp
	eq(Buffs.regen(r, 1), 0, "가득 차 있으면 차지 않는다")
	expect(B.mn_divide_g.dur == 8 and B.mn_divide_g.cd == 30, "설계: 만월의 기도 8초 · 다시 쓰기 30초")
	-- 달의 요람: 원 안에서만 받는 피해 − · 회복
	local z = hero("mooni", ALL)
	z.kit.on = false
	expect(Buffs.cast(z, "mn_sanct_g", 0) ~= nil, "달의 요람을 편다")
	expect(math.abs(Buffs.cut(z) - (1 - B.mn_sanct_g.fx.cut)) < 1e-6, "달의 요람: 원 안에서 받는 피해 −")
	eq(Buffs.dmg(z), 1, "달의 요람: 데미지는 오르지 않는다")
	z.hp = 1
	expect(Buffs.regen(z, 2) > 0, "달의 요람: 원 안에서 찬다")
	z.x += B.mn_sanct_g.fx.near + 20
	eq(Buffs.cut(z), 1, "달의 요람: 원 밖에서는 듣지 않는다")
	z.hp = 1
	eq(Buffs.regen(z, 2), 0, "달의 요람: 원 밖에서는 차지 않는다")
	-- 달의 성역(검): 데미지만
	local s = hero("mooni", ALL)
	s.kit.on = true
	expect(Buffs.cast(s, "mn_sanct", 0) ~= nil, "달의 성역을 편다")
	expect(Buffs.dmg(s) > 1 and Buffs.cut(s) == 1, "달의 성역: 데미지 + · 받는 피해 −는 없다")
	-- 달빛 장막
	local g = hero("mooni", ALL)
	g.kit.on = false
	expect(Buffs.cast(g, "mn_range_g", 0) ~= nil, "달빛 장막을 건다")
	expect(math.abs(Buffs.cut(g) - (1 - B.mn_range_g.fx.cut)) < 1e-6, "달빛 장막: 받는 피해 −")
	expect(B.mn_range_g.dur == 5 and B.mn_range_g.cd == 60, "설계: 달빛 장막 5초 · 다시 쓰기 60초")
	-- 다시 쓰기는 얼굴마다 따로 돈다
	expect((g.cds.mn_range_g or 0) > 0 and (g.cds.mn_range or 0) == 0, "얼굴의 다시 쓰기는 그 스킬과 따로 돈다")
	expect(B.mn_tide.fx.graceParty == nil and B.mn_bless.fx.graceParty == nil and B.mn_tide.fx.party == 9999 and B.mn_bless.fx.party == 9999, "설계: 달의 숨결 · 달의 축복은 두 모드 모두 같은 맵의 파티원에게(2026-12-21 S818)")
end

-- ---- ⑨ 치유의 샘(가호의 설치) ----
do
	local PL = COMBAT.placed.mn_plant_g
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(9))
	local h = hero("mooni", ALL)
	h.kit.on = false
	local near, far = hero("axion", {}, 2), hero("riven", {}, 3)
	h.x, h.y = 400, 176
	near.x, near.y, far.x, far.y = h.x + 50, h.y, h.x + PL.range + 80, h.y
	h.hp, near.hp, far.hp = 1, 1, 1
	room.alliesOf = function()
		return { h, near, far }
	end
	local p = room:place(h, "mn_plant_g", 1, { hits = {}, kills = {} })
	expect(p ~= nil and p.def.kind == "spring", "치유의 샘이 놓인다")
	local events = {}
	for _ = 1, math.floor((PL.every * 2 + 0.3) / SUB) do
		room.time += SUB
		room:stepPlaced({ h, near, far }, SUB, events)
	end
	local want = math.max(1, math.floor(near.maxHp * PL.heal + 0.5)) * 2
	eq(near.hp - 1, want, "치유의 샘: 곁의 아군이 every초마다 최대 체력의 heal만큼(두 번)")
	expect(h.hp > 1, "치유의 샘: 곁의 나도 찬다")
	eq(far.hp, 1, "치유의 샘: 거리 밖은 차지 않는다")
	h.kit.on = true
	local was = near.hp
	for _ = 1, math.floor((PL.every + 0.1) / SUB) do
		room.time += SUB
		room:stepPlaced({ h, near, far }, SUB, events)
	end
	expect(near.hp > was, "치유의 샘: 놓은 뒤 「검」으로 바꿔도 남은 시간 동안 채운다")
	expect(PL.life == 20 and PL.cd == 30 and PL.cast == "instant", "설계: 치유의 샘 20초 · 다시 쓰기 30초")
	eq(#room.crystals, 0, "땅의 수정은 없다")
end

-- ---- ⑩ 받는 피해 감소 ----
do
	local h = hero("mooni", { mn_shard = 10, mn_reson = 10, mn_oath = 10 })
	local P = COMBAT.kit.mooni.passive
	expect(math.abs(Kit.cut(h, false) - (1 - P.cut / 100)) < 1e-9, "지키는 마음: 받는 피해 −")
	eq(P.cut, 5, "설계: 지키는 마음 5%")
	eq(Kit.cut(h, true), Kit.cut(h, false), "수정 곁의 두 배는 없다")
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(3))
	expect(not room:nearCrystal(h), "땅의 수정이 없다")
	eq(COMBAT.buffs.mn_bless.fx.cut, 0.08, "설계: 달의 축복 8%")
	eq(COMBAT.buffs.mn_wall.fx.cut, 0.3, "설계: 수정 방벽 30%")
	eq(COMBAT.buffs.mn_sanct.fx.cut, nil, "설계: 달의 성역에는 받는 피해 −가 없다")
end

-- ---- ⑪ 수정 수호령: 검 = 쏘기 · 가호 = 치유 ----
do
	local PL = COMBAT.placed.mn_guard
	local function run(on: boolean, hurt: boolean)
		local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(9))
		local h = hero("mooni", { mn_guard = 15, mn_shard = 10, mn_reson = 10 })
		local mob = room.mobs[1]
		mob.state = "idle"
		h.x, h.y = mob.x - 30, mob.y
		h.kit.on = on
		if hurt then
			h.hp = math.floor(h.maxHp * 0.5)
		end
		local hpWas, mobWas = h.hp, mob.hp
		room:place(h, "mn_guard", 1, { hits = {}, kills = {} })
		local events = {}
		for _ = 1, math.floor((PL.every * 2 + 0.5) / SUB) do
			room.time += SUB
			room:stepPlaced({ h }, SUB, events)
		end
		return h.hp - hpWas, mobWas - mob.hp
	end
	local healG, dmgG = run(false, true)
	expect(healG > 0 and dmgG == 0, "가호: 수호령이 치유만 한다")
	local healS, dmgS = run(true, true)
	expect(healS == 0 and dmgS > 0, "검: 수호령이 쏘기만 한다")
end

-- ---- ⑫ 사냥기의 범위(11-19 그대로): 달빛 파도가 등 뒤의 적도 · 공명 폭발이 앞뒤 90점 ----
do
	local function hits(id: string, at: number): number
		local h = hero("mooni", ALL)
		h.kit.on = true
		local room, foe, c = dry(at)
		local _, dmg = use(c, room, h, id, { h }, 2, foe)
		return dmg
	end
	expect(hits("mn_wave", -40) > 0, "달빛 파도: 등 뒤의 적도 맞는다")
	expect(hits("mn_burst", 80) > 0, "공명 폭발: 앞 80점의 적이 맞는다")
	expect(hits("mn_burst", -80) > 0, "공명 폭발: 뒤 80점의 적이 맞는다")
	eq(hits("mn_burst", 130), 0, "공명 폭발: 130점은 닿지 않는다")
end

-- ---- ⑬ 달무리(「가호」의 정체성 — 2026-11-21 "달무리 컨셉 확정하고 적용하고" → 2026-11-23 버블: 사용자 "로아 바드 처럼 만들어서 … 공격을하면 게이지를 쌓아서 버블이 생성이 되고
--   그 버블 하나 있을땐 하나 소모되고 , 3개있을땐 3개 소모되고 하는식으로 많이 소모할수록 성능이 좋게 되는거지 3버블 힐이 될수도, 3버블 공격버프가 될수도 있는거지") ----
--  「가호」의 공격이 맞으면 게이지가 gain만큼(기술 하나에 한 번) → cell이 차면 버블 하나(need개까지) → 달빛 치유(만월의 치유) · 달빛 고취(만월의 고취)를 쓰면 있는 버블을 모두 쓴다(많을수록 세다) · 「검」에서는 차지도 쓰이지도 않는다
do
	local HALO = COMBAT.kit.mooni.halo
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local CELL, MAX = HALO.cell, HALO.need * HALO.cell
	expect(HALO ~= nil and HALO.need == 3 and CELL > 0 and HALO.gain > 0 and HALO.gain < CELL, "설계: 버블 셋 · 공격 한 번으로는 버블 하나가 차지 않는다")
	for n = 2, HALO.need do
		expect(HALO.dmg[n] > HALO.dmg[n - 1] and HALO.dur[n] > HALO.dur[n - 1], ("설계: 만월의 고취는 버블이 많을수록 세고 길다(%d개)"):format(n))
		expect(HALO.heal[n] > HALO.heal[n - 1] and HALO.cutT[n] > HALO.cutT[n - 1], ("설계: 만월의 치유는 버블이 많을수록 세고 보호가 길다(%d개)"):format(n))
		-- 많이 모아 쓸수록 이득: 버블 하나에 얻는 「데미지 + x 지속」이 는다
		expect(HALO.dmg[n] * HALO.dur[n] / n > HALO.dmg[n - 1] * HALO.dur[n - 1] / (n - 1), ("설계: 버블 하나에 얻는 몫이 는다(%d개)"):format(n))
	end
	eq(COMBAT.buffs[HALO.buff].fx.dmg, HALO.dmg[HALO.need], "설계: 만월의 고취의 버프 = 3버블의 데미지 +")
	eq(COMBAT.buffs[HALO.ward].fx.cut, HALO.cut, "설계: 만월의 보호 = 받는 피해 −")
	eq(COMBAT.buffs[HALO.buff].dur, HALO.dur[HALO.need], "설계: 만월의 고취의 지속(3버블)")
	eq(COMBAT.buffs[HALO.ward].dur, HALO.cutT[HALO.need], "설계: 만월의 보호의 지속(3버블)")
	local h = hero("mooni", ALL)
	h.kit.on = false
	local room, foe, c = dry()
	foe.hp, foe.maxHp = 1e12, 1e12
	eq(h.kit.halo, 0, "처음에는 비어 있다")
	use(c, room, h, "mn_spin_g", { h }, 1.6, foe)
	eq(h.kit.halo, HALO.gain, "달빛 구슬이 맞으면 게이지가 찬다(한 번에 gain)")
	eq(Kit.haloCount(h), 0, "아직 버블은 없다")
	expect(Kit.haloSpend(h, "mn_heal_g") == 0 and h.kit.halo == HALO.gain, "버블이 없으면 터뜨리지 못한다(게이지는 그대로)")
	use(c, room, h, "mn_burst_g", { h }, 1.4, foe)
	eq(h.kit.halo, HALO.gain * 2, "달꽃 개화가 맞으면 한 번 더")
	use(c, room, h, "mn_thrust_g", { h }, 1.2, foe)
	eq(h.kit.halo, HALO.gain * 2, "치유(달빛 손길)는 달무리를 채우지 않는다")
	-- 게이지가 cell을 넘으면 버블 하나 · 남은 게이지는 이어진다
	h.kit.halo = CELL - HALO.gain + 2
	use(c, room, h, "mn_burst_g", { h }, 1.4, foe)
	eq(h.kit.halo, CELL + 2, "게이지가 이어서 찬다")
	eq(Kit.haloCount(h), 1, "버블 하나")
	expect(not Kit.haloFull(h), "셋이 다 찬 것은 아니다")
	-- 끝까지: need x cell에서 멈춘다
	h.kit.halo = MAX - 1
	use(c, room, h, "mn_burst_g", { h }, 1.4, foe)
	eq(h.kit.halo, MAX, "가득(버블 셋)에서 멈춘다")
	use(c, room, h, "mn_burst_g", { h }, 1.4, foe)
	eq(h.kit.halo, MAX, "가득 찬 뒤에는 더 차지 않는다")
	eq(Kit.haloCount(h), HALO.need, "버블 셋")
	eq(Kit.view(h).halo, MAX, "화면에 보내는 값 = 게이지의 점수")
	eq(Kit.view(hero("axion", {})).halo, nil, "다른 직업에는 없다")
	expect(Kit.haloFull(h), "가득")
	expect(Kit.haloSpend(h, "mn_spin_g") == 0 and Kit.haloSpend(h, "mn_heal") == 0 and h.kit.halo == MAX, "터뜨리는 스킬(달빛 치유 · 달빛 고취의 얼굴)이 아니면 쓰이지 않는다")
	-- 헛친 공격은 채우지 않는다
	local w = hero("mooni", ALL)
	w.kit.on = false
	local roomW, _, cW = dry(900)
	use(cW, roomW, w, "mn_burst_g", { w }, 1.4)
	eq(w.kit.halo, 0, "헛친 공격은 달무리를 채우지 않는다")
	-- 「검」에서는 차지도 쓰이지도 않는다 · 찬 것은 모드를 바꿔도 남는다
	h.kit.on = true
	expect(Kit.haloCount(h) == 0 and Kit.haloSpend(h, "mn_heal_g") == 0 and Kit.haloSpend(h, "mn_smash_g") == 0, "검: 달무리를 쓰지 못한다")
	use(c, room, h, "mn_spin", { h }, 1.4, foe)
	eq(h.kit.halo, MAX, "검: 대검 기술은 달무리를 건드리지 않는다")
	h.kit.on = false
	expect(Kit.haloFull(h), "가호로 돌아오면 찬 달무리가 그대로다")
	-- 터뜨릴 스킬을 배우기 전(1차)에는 차지 않는다
	local young = hero("mooni", { mn_shard = 10, mn_reson = 10, mn_spin = 20, mn_thrust = 20 })
	young.kit.on = false
	local roomY, foeY, cY = dry()
	foeY.hp, foeY.maxHp = 1e12, 1e12
	use(cY, roomY, young, "mn_spin_g", { young }, 1.6, foeY)
	eq(young.kit.halo, 0, "달빛 치유 · 달빛 고취를 배우기 전에는 차지 않는다")
	-- 만월의 치유: 있는 버블을 모두 쓴다 — 치유량 +heal[n] · 닿는 아군에게 「moonlit」(n = 쓴 버블의 수) · 남은 게이지는 그대로
	local function healOnce(bubbles: number, extra: number)
		local m = hero("mooni", ALL, 31)
		m.kit.on = false
		m.kit.halo = bubbles * CELL + extra
		local mate = hero("axion", {}, 32)
		mate.x = m.x + 40
		mate.maxHp = 1e9 -- (큰 체력: 치유량이 상한에 닿지 않게 — 버블마다의 차이를 본다)
		mate.hp = 1
		m.hp = 1
		local roomH, _, cH = dry(900)
		local _, _, events = use(cH, roomH, m, "mn_heal_g", { m, mate }, 1.2)
		local lit, litN = 0, nil
		for _, e in events do
			if e.type == "moonlit" then
				lit += 1
				litN = e.n
			end
		end
		return mate.hp - 1, lit, m.kit.halo, litN
	end
	local plain, litPlain, leftPlain = healOnce(0, 40)
	expect(plain > 0 and litPlain == 0 and leftPlain == 40, "버블이 없는 달빛 치유: 치유만 · 게이지는 그대로")
	local prev = plain
	for n = 1, HALO.need do
		local got, lit, left, litN = healOnce(n, 7)
		expect(math.abs(got - plain * (1 + HALO.heal[n])) <= plain * 0.002 + 2, ("만월의 치유(버블 %d개): 치유량 +%d%%(%d → %d)"):format(n, HALO.heal[n] * 100, plain, got))
		expect(got > prev, ("버블이 많을수록 치유가 크다(%d개)"):format(n))
		eq(lit, 2, ("만월의 치유(버블 %d개): 닿는 아군 둘(나 · 파티원)에게 만월의 보호"):format(n))
		eq(litN, n, "보호의 길이를 정하는 버블 수가 함께 간다")
		eq(left, 7, ("버블 %d개를 모두 쓰고 남은 게이지는 그대로"):format(n))
		prev = got
	end
	-- 버프의 셈
	local t = hero("axion", {}, 33)
	Buffs.give(t, HALO.buff, 1, 0, 0)
	expect(math.abs(Buffs.dmg(t) - (1 + HALO.dmg[HALO.need])) < 1e-6, "만월의 고취(3버블): 주는 피해 +")
	Buffs.give(t, HALO.buff, HALO.dmg[1] / HALO.dmg[HALO.need], 0, 0)
	expect(math.abs(Buffs.dmg(t) - (1 + HALO.dmg[1])) < 1e-6, "만월의 고취(1버블): 세기 = 3버블에 대한 비율")
	Buffs.give(t, HALO.ward, 1, 0, 0)
	t.buffs[HALO.buff] = nil
	expect(math.abs(Buffs.cut(t) - (1 - HALO.cut)) < 1e-6, "만월의 보호: 받는 피해 −")
	-- 달빛 고취로 터뜨린다(셈): 쓴 버블의 수 · 남은 게이지
	local ch = hero("mooni", ALL, 34)
	ch.kit.on = false
	ch.kit.halo = 2 * CELL + 30
	eq(Kit.haloSpend(ch, "mn_smash_g"), 2, "버블 둘이면 둘을 모두 쓴다")
	eq(ch.kit.halo, 30, "남은 게이지는 그대로")
	eq(Kit.haloSpend(ch, "mn_smash_g"), 0, "버블이 없으면 터뜨리지 못한다")
	ch.kit.halo = CELL
	eq(Kit.haloSpend(ch, "mn_smash_g"), 1, "버블 하나면 하나")
	ch.kit.halo = MAX
	eq(Kit.haloSpend(ch, "mn_smash_g"), 3, "버블 셋이면 셋")
	eq(ch.kit.halo, 0, "모두 쓰면 빈다")
end
-- ---- (14) client kit code runs: halo cells over the head, which quickslot cells glow (2026-11-21) -- a fake canvas that accepts any call and counts them
do
	local MOONI = req("ReplicatedStorage/shared/lune/kits/mooni")
	local HALO = COMBAT.kit.mooni.halo
	local function g0(toggle: boolean, halo: number, orbs: number)
		local g = { toggle = toggle, x = 100, y = 100, dir = 1, clock = 1.25, tone = { w = 1, l = 2, n = 3, d = 4 }, has = function()
			return false
		end }
		MOONI.init(g)
		g.s.halo, g.s.orbs = halo, orbs
		return g
	end
	local function drawn(g): number
		local calls = 0
		local ctx = setmetatable({}, { __index = function()
			return function()
				calls += 1
			end
		end })
		local ok, err = pcall(function()
			MOONI.drawBack(ctx, g)
			MOONI.draw(ctx, g)
		end)
		expect(ok, "mooni kit draw runs: " .. tostring(err))
		return calls
	end
	local MAXP = HALO.need * HALO.cell -- (2026-11-23: the value is gauge points; a bubble = cell points)
	local none, two, full = drawn(g0(false, 0, 0)), drawn(g0(false, 2 * HALO.cell + 40, 0)), drawn(g0(false, MAXP, 0))
	expect(two > none and full > none, ("grace: halo bubbles are drawn when the gauge has points (%d / %d / %d)"):format(none, two, full))
	expect(drawn(g0(false, 30, 0)) > none, "grace: the gauge line is drawn before the first bubble")
	eq(drawn(g0(true, MAXP, 0)), drawn(g0(true, 0, 0)), "sword: the halo is not drawn")
	expect(drawn(g0(true, 0, 2)) > drawn(g0(true, 0, 0)), "sword: the moon phase orbs are drawn")
	expect(MOONI.haloReady(g0(false, MAXP, 0)) and MOONI.haloReady(g0(false, HALO.cell, 0)) and not MOONI.haloReady(g0(false, HALO.cell - 1, 0)) and not MOONI.haloReady(g0(true, MAXP, 0)), "haloReady: grace with at least one bubble")
	local gg, gs = g0(false, MAXP, 0), g0(true, 0, 2)
	expect(MOONI.glowOf("mn_heal", gg) and MOONI.glowOf("mn_smash", gg) and not MOONI.glowOf("mn_spin", gg) and not MOONI.glowOf("mn_divide", gg), "grace: only the two outlet cells glow")
	expect(MOONI.glowOf("mn_spin", gs) and MOONI.glowOf("mn_divide", gs) and not MOONI.glowOf("mn_heal", gs), "sword: the greatsword cells (mob / boss) glow")
	expect(MOONI.ready(gs) and not MOONI.ready(gg), "ready (moonlight strike) is sword only")
end
