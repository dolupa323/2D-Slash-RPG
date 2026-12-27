-- 「달의 계승자」 — 2~4차의 쓰는 스킬(shared/lune/sim/caster.luau). 공방 js/lune/design/combat.js의 CASTRULE · CAST.
--  사용자 2026-10-08: "작업 이어서 하세요"(2~4차의 남은 스킬). 직업 묶음(shared/lune/kits)의 그 스킬을 서버가 돌린다:
--  재 보기(쓰는 시간 · 몫의 합) · 피해의 크기(붙어 있는 적 한 마리가 다 맞으면 설계의 피해) · 구간의 차례 · 모은 단계 · 바인드 · 넘어뜨리기 · 갈라짐 · 순간이동 · 회복 · 영혼/열기/수정.
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0 -- 치명타는 따로 본다(22_lune_passives.luau의 치명타 검사) — 이 파일은 치명타 없이 피해를 그대로 잰다
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local CAST = COMBAT.cast
local RULES = COMBAT.rules
local SUB = 1 / 60
local X, Y = 2000, 176

local function near(a, b, tol, msg)
	expect(math.abs(a - b) <= tol * math.max(1, math.abs(b)), ("%s (기대 %s, 실제 %s)"):format(msg, tostring(b), tostring(a)))
end

-- 그 직업의 Lv.120 캐릭터(스킬은 직접 넣는다 — 처음 받는 것 말고는 배우지 않았다)
local function hero(class: string, skills)
	local h = Hero.new(1, class)
	h.level = 120
	h.skills = {}
	for id, lv in skills or {} do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	return h
end

-- 재 볼 때 쓰는 빈 방(졸개 하나)에서 그 스킬을 진짜 피해로 돌린다. 방 · 졸개 · 돌리는 것 · 한 걸음을 돌려준다
local function dry(h, at: number?)
	local room, foe = Caster.makeDry(X + (at or 14), Y)
	local c = Caster.new(room)
	c.dry = true
	local function tick()
		room.time += SUB
		foe.rend = 0 -- 갈라짐이 얹는 것은 따로 본다
		c:sub(SUB)
	end
	return room, foe, c, tick
end
local function drain(c, tick)
	local guard = 0
	while (#c.timers > 0 or #c.shots > 0) and guard < 20 do
		tick()
		guard += SUB
	end
end
local function total(a): number
	local sum = 0
	for _, e in a.out.hits do
		sum += e.dmg
	end
	return sum
end

-- ---- 1) 자료: 설계의 쓰는 스킬마다 있고(소생만 빼고), 묶음에 그 스킬이 있고, 게임에 들어와 있다 ----
do
	local kinds = { mob = true, boss = true, attack = true, nuke = true, bind = true, heal = true }
	local seen, hid = 0, 0
	for class, c in CLASSES.classes do
		for _, t in c.tiers do
			for _, sk in t.skills do
				if t.job >= 2 and kinds[sk.type] and not COMBAT.skills[sk.id] and not COMBAT.placed[sk.id] then
					if c.hidden then
						hid += 1 -- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845 · 그 직업의 것은 tests/302_lune_bow.luau가 본다)
					else
						seen += 1
					end
					local def = CAST[sk.id]
					expect(def ~= nil, "쓰는 스킬의 자료가 있다 " .. sk.id)
					if def then
						eq(def.who, class, "직업 " .. sk.id)
						eq(def.job, t.job, "차수 " .. sk.id)
						eq(def.max, sk.max, "마스터 레벨 " .. sk.id)
						local skill, kit = Kitset.skill(sk.id)
						expect(skill ~= nil and kit.who == class, "직업 묶음에 그 스킬이 있다 " .. sk.id)
						expect(skill.instant or #skill.segs > 0, "동작이 있거나 바로 나간다 " .. sk.id)
						expect(Hero.ready(sk.id), "게임에 들어와 있다(포인트가 찍힌다) " .. sk.id)
						if sk.cd then
							eq(def.cd, sk.cd, "다시 쓰기는 스킬 목록의 것 " .. sk.id)
							local CD_FOR = { ax_crack = 12, rv_cleave = 12, mn_fall = 12, sl_wyrm = 12, bw_deluge = 12 } -- (2026-12-21 S814 · S824 — 다시 쓰기만 12 → 10 → 9초 · 한 번의 피해는 12초 때 그대로: 공방 combat.js CAST의 cdFor)
							near(def.cdTime, (CD_FOR[sk.id] or sk.cd) * 0.2, 1e-6, "다시 쓰기의 20%를 쓰는 시간에 더한다 " .. sk.id)
						end
					end
				end
			end
		end
	end
	eq(seen, 50, "2~4차의 쓰는 스킬 50개(2026-11-23 무니의 소생을 뺐다 · 2026-11-20 무니의 수정 심기가 수정 가시 — 쓰는 스킬 — 가 되어 하나 늘었다 · 2026-11-04 살라맨더의 큰 한 방 셋 — 열 방출 · 용광로 주먹 · 작은 태양 — 을 패시브로 · 2026-11-03 살라맨더 화로 · 작은 태양 → 큰 한 방 · 2026-10-30 리븐 월영 비수 — 전에는 설치 연막탄 · 소생까지 · 이동기는 세지 않는다 — 2026-10-24 무니 4차 달빛 낙하 · 리븐 그림자 창 · 천지 가르기(연쇄 순보는 이동기로 빠짐) · 2026-10-25 액시온 월광 균열 · 리퍼 백귀야행 · 살라맨더 화룡 승천 · 리퍼 망자의 손(망령 돌진은 이동기로 빠짐))")
	eq(hid, 4, "궁수(숨김 · 가제 — 2026-12-23 S845)의 2~4차 쓰는 스킬 넷(화살 비 · 밀어내는 화살 · 폭풍 속사 · 전체기 — 평타의 강화 · 버프 · 바람 타기는 세지 않는다)")
	expect(not Hero.ready("mn_revive") and CAST.mn_revive == nil, "소생은 없다(2026-11-23 사용자 \"무니 소생 삭제하고\")")
	-- 차수의 배수: 앞 차수의 1.4배씩 — 2차 1.4 · 3차 1.96 · 4차 2.744(사냥기는 x0.7)
	near(CAST.ax_rend.rate, N.data.POWER.dps * 1.4, 1e-3, "2차 보스기의 초당 피해")
	near(CAST.ax_crescent.rate, N.data.POWER.dps * 0.7 * 1.4, 1e-3, "2차 사냥기의 초당 피해")
	-- (tune = 따로 조정한 배수 — 2026-10-27 회전 내려치기 · 처단 x1.15 · 단죄 · 참수 x1.3: 설계의 사다리는 그것을 나눠 본다)
	near(CAST.ax_wheel.rate / (CAST.ax_wheel.tune or 1), N.data.POWER.dps * 1.96, 1e-3, "3차 보스기(회전 내려치기 — 2026-10-25 도약 강타가 이동기 「돌격」이 됐다)")
	near(CAST.ax_execute.rate / (CAST.ax_execute.tune or 1), N.data.POWER.dps * 2.744, 1e-3, "4차 보스기")
	near(CAST.ax_wheel.tune or 1, 1.15, 1e-6, "회전 내려치기 +15%(2026-10-27 사용자 \"액시온 회전내려치기 조금 상향\")")
	near(CAST.rp_judge.tune or 1, 1.3, 1e-6, "단죄 +30%(2026-10-27 사용자 \"리퍼 단죄는 좀더 상향\")")
	expect((CAST.ax_execute.tune or 1) >= (CAST.ax_wheel.tune or 1), "처단도 회전 내려치기만큼은(4차 레벨 1 > 3차 마스터를 지킨다 — 2026-11-06 실제 초당으로 맞춰 1.35)")
	near(CAST.rp_behead.tune, 3.0008, 1e-6, "참수 3.0008(2026-12-12 S729 사용자 \"리퍼의 극딜을 키우고, 살라의 평딜을 키우고 … 극딜,평딜비율 조절\": 평딜 x0.9613 · 종언의 낫 x1.8869 — 그 전 3.1216: 2026-12-12 S728 사용자 \"파티에서도 리븐=살라>엑시온=리퍼>무니 … 수치를 버프해서 상향평준화\": 리퍼 x1.1677 — 그 전 2.6733: 2026-12-04 S622 사용자 \"액시온 그대로두고 나머지를 상향해서 맞춰\": 리퍼의 4차 · 각성기 · 소환수 x1.407로 허수아비 = 액시온 — 그 전 1.9: 2026-12-01 소환 리퍼: 본체 = 전체의 절반이 되게 허수아비 기준으로 — 그 전 1.74(2026-11-24: 사신화의 공격 속도가 한기 서림과 겹치지 않게 되어 줄어든 만큼 — 그 전 1.47: 2026-11-10 사용자 \"리퍼 4차 보스기 … 퍼뎀 살짝버프하고 공속 살짝빠르게\" — 단죄 1.3보다 위)")
	-- 새 차수의 스킬은 레벨 1부터 앞 차수의 같은 갈래 스킬을 마스터한 것보다 세다(사용자 2026-10-08: "당연히 1차 마스터보다 2차 1레벨 스킬이 강해야합니다. 이건 기본이에요")
	--  같은 시간 동안 넣는 피해로 견준다: 레벨 1 = 앞 차수 마스터의 1.1배 · 마스터 = 1.4배
	local FLOORC = COMBAT.castRule.floor
	near(FLOORC, 1.1 / 1.4, 1e-3, "2~4차의 쓰는 스킬은 레벨 1에서 마스터의 78.6%")
	near(Caster.scale(1, 20), FLOORC, 1e-6, "레벨 1의 세기")
	near(Caster.scale(20, 20), 1, 1e-6, "마스터의 세기")
	eq(Caster.scale(0, 20), 0, "배우지 않았으면 0")
	for class, c in CLASSES.classes do
		if c.hidden then
			continue -- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845 · 그 직업의 것은 tests/302_lune_bow.luau가 본다): 사냥기 · 보스기를 차수마다 새로 배우지 않고 평타 하나가 차수마다 강화된다(사용자 2026-12-23)
		end
		for _, kind in { "mob", "boss" } do
			local prev = N.data.POWER.dps * (if kind == "mob" then RULES.mobShare else 1) -- 1차를 마스터했을 때 1초에 넣는 피해(전투력의 몇 배)
			local prevReal = prev -- 따로 조정한 배수(tune)까지 넣은 값 — 「레벨 1 > 앞 차수 마스터」는 이것으로 본다
			for job = 2, 4 do
				local found = nil
				for _, sk in c.tiers[job].skills do
					if sk.type == kind then
						found = sk
					end
				end
				expect(found ~= nil and CAST[found.id] ~= nil, ("%s %d차의 %s가 있다"):format(class, job, kind))
				if found and CAST[found.id] then
					local real = CAST[found.id].rate
					local master = real / (CAST[found.id].tune or 1)
					local first = master * Caster.scale(1, found.max)
					expect(real * Caster.scale(1, found.max) > prevReal, ("%s %d차 %s 레벨 1(%.3f)이 앞 차수 마스터(%.3f)보다 세다"):format(class, job, found.id, real * Caster.scale(1, found.max), prevReal))
					near(first / prev, 1.1, 0.002, ("레벨 1 = 앞 차수 마스터의 1.1배 %s"):format(found.id))
					near(master / prev, 1.4, 0.002, ("마스터 = 앞 차수 마스터의 1.4배 %s"):format(found.id))
					prev, prevReal = master, real
				end
			end
		end
	end
	-- 회전 내려치기(2026-10-25 — 도약 강타 대신 새 3차 보스기): 붙어 있는 적이 세 번 맞는다
	eq(CAST.ax_wheel.at, nil, "회전 내려치기는 붙어 있는 적으로 잰다")
	-- 새 차수가 열리면 그 차수의 사냥기 · 보스기가 레벨 1로 생긴다 · 퀵슬롯에 놓을 수 있다
	local h = Hero.new(2, "axion")
	while h.level < 30 do
		Hero.gainXp(h, N.xpNeed(h.level) - h.xp)
	end
	eq(h.skills.ax_crescent, nil, "Lv.30이 됐어도 전직하기 전에는 2차 사냥기가 없다")
	expect(Hero.advance(h, 2), "2차로 전직한다")
	eq(h.skills.ax_crescent, 1, "Lv.30: 2차 사냥기가 레벨 1로 생긴다")
	eq(h.skills.ax_rend, 1, "Lv.30: 2차 보스기가 레벨 1로 생긴다")
	expect(Hero.canSlot(h, "ax_crescent"), "배운 2차 스킬은 퀵슬롯에 놓는다")
	eq(Hero.canSlot(h, "ax_whirl"), false, "배우지 않은 것은 못 놓는다")
end

-- ---- 2) 재 보기: 스킬마다 쓰는 시간과 몫의 합이 나온다 · 묶음의 코드가 오류 없이 돈다 ----
do
	for id, def in CAST do
		local p = Caster.profile(id, 0)
		eq(#p.errors, 0, "묶음의 코드가 오류 없이 돈다 " .. id .. (if p.errors[1] then " — " .. p.errors[1] else ""))
		local skill = Kitset.skill(id)
		if skill.instant then
			eq(p.time, def.time or 0, "바로 나가는 스킬은 쓰는 시간이 0(따로 정한 것 — 리븐 섬영 0.4: 2026-10-31 동작이 없는 기술이 되었다 — 은 그 값) " .. id)
		else
			expect(p.time > 0.2 and p.time < (if def.type == "awaken" then 4 elseif skill.holdFor and def.w then 6 else 3), ("쓰는 시간이 말이 된다 %s %.2f"):format(id, p.time)) -- (누르고 있는 스킬 — 궁수의 폭풍 속사 5.3초: 2026-12-23 S845 — 은 끝까지 누른 시간) -- (각성기는 동작 둘 ~ 셋을 잇는다 — 2026-11-14)
		end
		if def.type == "heal" or def.type == "move" then -- (묶기는 2026-12-22 S837부터 묶는 순간 한 타를 친다 — 아래 6)의 저승 사슬 · 수정 감옥)
			eq(p.measured, 0, "회복 · 이동기(연쇄 순보 — 2026-10-24)는 피해가 없다 " .. id)
		else
			expect(p.measured > 0, "붙어 있는 적이 맞는다 " .. id)
		end
	end
	-- 따로 정한 것
	eq(Caster.profile("mn_burst", 0).w, 10, "공명 폭발: 내 둘레를 직접 치는 타(10)가 기준 — 수정은 덤(2026-10-26)")
	for _, id in { "sl_vent", "sl_furnace", "sl_sun" } do
		expect(CAST[id] == nil, id .. ": 큰 한 방은 뺐다 — 열기 폭발을 키우는 패시브(2026-11-04)")
	end
	-- 몇 가지는 값을 못 박아 둔다(묶음의 값이 바뀌면 알게)
	near(Caster.profile("ax_rend", 0).w, 10, 1e-6, "쪼개기: 모아 쪼개는 한 방 10(2026-10-28 액시온 리마스터 — 예전 두 번 6 + 8)")
	near(Caster.profile("ax_execute", 0).w, 12, 1e-6, "월광 처단: 한 방 12(예전 처단 12 + 다섯 번째마다 40)")
	near(Caster.profile("rv_kill", 0).w, 36, 1e-6, "암살: 여섯 번 x 3 + 마무리 18")
	near(Caster.profile("rp_judge", 0).w, 27, 1e-6, "단죄: 9 x 3")
	near(Caster.profile("mn_divide", 0).w, 40, 1e-6, "월광 대참: 22 + 18")
	near(Caster.profile("ax_crescent", 0).time, 0.667, 0.03, "초승달 가르기의 쓰는 시간")
end

-- ---- 3) 피해: 붙어 있는 적 한 마리가 다 맞으면 설계의 피해 = 전투력 x rate x (쓰는 시간 + cdTime) x 스킬 레벨의 세기 ----
do
	for id, def in CAST do
		local p = Caster.profile(id, 0)
		if p.measured <= 0 then
			continue
		end
		local h = hero(def.who, { [id] = def.max })
		local room, foe, c, tick = dry(h, def.at)
		local a = c:actor(h)
		for _ = 1, 10 do
			h.x, h.y, h.dir = X, Y, 1
			foe.x, foe.stun, foe.bind, foe.bindImm = X + (def.at or 14), 0, 0, 0
			c:dryCast(h, id, 0, tick)
		end
		drain(c, tick)
		eq(#c.errors, 0, "오류 없이 돈다 " .. id)
		-- 사냥기는 일반 몬스터에게 +50% · 보스기는 보스가 아니면 보정이 없다 · 그 밖은 누구에게나 +50%
		local fit = if def.type == "boss" then 1 else 1 + RULES.targetBonus / 100
		-- real = 실제 피해에만 곱하는 몫(2026-11-06 — 직업의 장치 때문에 설계보다 더 · 덜 들어가는 기술 · 공방 combat.js CAST)
		-- mob = 보스가 아닌 적에게 곱하는 수(백귀야행 x4 — 2026-11-09 · 여기의 적은 보스가 아니다)
		local want = Hero.powerRaw(h) * def.rate * (p.time + def.cdTime) * RULES.dmgScale * fit * 10 * (p.measured / p.w) * (def.real or 1) * (def.mob or 1)
		near(total(a), want, 0.05, "열 번 쓴 피해의 합 = 설계의 피해 " .. id)
	end
	-- 스킬 레벨의 세기: 레벨 1은 마스터의 40%
	local function sum(lv: number): number
		local h = hero("reaper", { rp_judge = lv })
		local _, _, c, tick = dry(h)
		for _ = 1, 10 do
			c:dryCast(h, "rp_judge", 0, tick)
		end
		drain(c, tick)
		return total(c:actor(h))
	end
	near(sum(1) / sum(20), COMBAT.castRule.floor, 0.04, "레벨 1의 피해는 마스터의 78.6%")
	-- 진짜 피해로: 「초승달 가르기」 레벨 1이 마스터한 「대지 강타」보다 1초에 더 넣는다(110%)
	do
		local a = hero("axion", { ax_crescent = 1, ax_slam = 20 })
		local _, _, c, tick = dry(a)
		for _ = 1, 40 do
			a.x, a.dir = X, 1
			c:dryCast(a, "ax_crescent", 0, tick)
		end
		drain(c, tick)
		local perSecNew = total(c:actor(a)) / 40 / Caster.profile("ax_crescent", 0).time
		local slam = COMBAT.skills.ax_slam
		local room, foe = Caster.makeDry(X + 20, Y)
		local old = 0
		for _ = 1, 40 do
			for _, hit in slam.hits do
				if not hit.except then
					foe.x, foe.state = X + 20, "idle"
					for _, e in room:skillHit(a, hit, X, Y, 1, 1, nil, "mob", nil).hits do
						old += e.dmg
					end
				end
			end
		end
		local time = 0
		for _, sg in slam.segs do
			time += sg.time
		end
		local perSecOld = old / 40 / time
		expect(perSecNew > perSecOld, ("초승달 가르기 레벨 1(%.0f/초)이 마스터한 대지 강타(%.0f/초)보다 세다"):format(perSecNew, perSecOld))
		near(perSecNew / perSecOld, 1.1, 0.04, "앞 차수 마스터의 110%")
	end
end

-- ---- 4) 구간의 차례: 화면이 구간을 잇고, 서버는 너무 이르지 않은지만 본다 ----
do
	local h = hero("riven", { rv_kill = 30 })
	local room, _, c = dry(h)
	c.dry = false
	local function run(t: number)
		for _ = 1, math.floor(t / SUB + 0.5) do
			room.time += SUB
			c:sub(SUB)
		end
	end
	local segs = Kitset.skill("rv_kill").segs
	local T1 = Caster.segTime("riven", segs[1])
	eq(c:begin(h, "rv_kill", 2, nil), false, "둘째 구간부터 시작하지 못한다")
	eq(c:begin(h, "nope", 1, nil), false, "없는 스킬")
	eq(c:begin(h, "ax_rend", 1, nil), false, "남의 직업의 스킬")
	expect(c:begin(h, "rv_kill", 1, nil), "첫 구간")
	expect(c:busy(h), "쓰는 중")
	eq(c:begin(h, "rv_kill", 1, nil), false, "쓰는 중에는 다시 시작하지 못한다")
	eq(c:begin(h, "rv_kill", 2, nil), false, "앞 구간이 한창일 때는 잇지 못한다")
	run(T1 - 0.1)
	expect(c:begin(h, "rv_kill", 2, nil), "앞 구간이 끝날 즈음에는 이어진다")
	eq(c:actor(h).skill.i, 2, "둘째 구간")
	eq(c:begin(h, "rv_kill", 3, nil), false, "없는 구간")
	-- 알림이 오지 않으면: 구간이 끝나고 조금 기다렸다가 스킬이 끝난다
	run(Caster.segTime("riven", segs[2]) + 0.1)
	expect(c:actor(h).skill ~= nil and c:actor(h).skill.done, "구간은 끝났고 다음 알림을 기다린다")
	eq(c:busy(h), false, "다른 스킬을 시작할 수 있다")
	run(0.4)
	eq(c:actor(h).skill, nil, "기다리다 끝난다")
	-- 막 끝난 구간의 다음 구간이 조금 늦게 와도 받는다
	expect(c:begin(h, "rv_kill", 1, nil), "다시 첫 구간")
	run(T1 + 0.35)
	eq(c:actor(h).skill, nil, "첫 구간이 끝나고 기다리다 끝났다")
	expect(c:begin(h, "rv_kill", 2, nil), "막 끝난 구간의 다음은 조금 늦어도 받는다")
	run(1)
	eq(c:begin(h, "rv_kill", 2, nil), false, "한참 뒤에는 받지 않는다")
	-- 쓰러지면 끊긴다
	expect(c:begin(h, "rv_kill", 1, nil), "첫 구간")
	h.alive = false
	run(0.1)
	eq(c:actor(h).skill, nil, "쓰러지면 스킬이 끊긴다")
	eq(c:begin(h, "rv_kill", 1, nil), false, "쓰러져서는 못 쓴다")
	-- 방을 나가면 그 사람의 것이 걷힌다
	h.alive = true
	local other = hero("riven", { rv_kill = 30 })
	expect(c:begin(other, "rv_kill", 1, nil), "다른 사람")
	c:step({ h }, SUB, {})
	eq(c.actors[other], nil, "방에 없는 사람의 것은 걷힌다")
end

-- ---- 5) 힘 모으기: 모은 단계는 서버가 흐른 시간으로 센다 · 단계마다 피해 + ----
do
	local core = COMBAT.kit.axion.core
	local function charged(held: number, full: boolean): number
		local h = hero("axion", { ax_crescent = 20, ax_charge = 10, ax_fullmoon = 20 })
		local room, _, c = dry(h)
		c.dry = false
		if full then
			Buffs.cast(h, "ax_fullmoon", 0)
		end
		expect(c:begin(h, "ax_crescent", 1, nil), "모으는 구간")
		local base = Caster.segTime("axion", Kitset.skill("ax_crescent").segs[1])
		for _ = 1, math.floor((base + held) / SUB + 0.5) do
			room.time += SUB
			c:sub(SUB)
		end
		local ok, lv = c:begin(h, "ax_crescent", 2, nil)
		expect(ok, "모은 뒤의 구간")
		return lv
	end
	local per1 = Kitset.skill("ax_crescent").segs[1].per -- 사냥기의 한 단계(0.2초 — 2026-10-28)
	eq(charged(0, false), 0, "톡 누르면 모으지 않은 것")
	eq(charged(per1 + 0.02, false), 1, "한 단계의 시간 = 한 단계")
	eq(charged(per1 * 2 + 0.02, false), 2, "두 배 = 두 단계")
	eq(charged(per1 * 2 + 0.12, false), 2, "더 눌러도 두 단계까지")
	eq(charged(0, true), 2, "만월: 모으지 않아도 끝까지 모은 것으로")
	-- 힘 모으기를 배우지 않았으면 모이지 않는다
	local plain = hero("axion", { ax_crescent = 20 })
	local per, levels = Caster.chargeOf(plain, {})
	eq(levels, 0, "배우지 않으면 0단계")
	near(per, COMBAT.castRule.charge, 1e-6, "한 단계가 모이는 시간")
	-- 모은 한 방: 모은 시간만큼(쓰는 시간 + 단계 x per) ÷ 쓰는 시간 x (1 + 단계 x 그 레벨의 bonus — 마스터 12%) — 2026-10-28 사용자 "시간을 생각해서 dps 계산을해서"
	local function sum(lv: number): number
		local h = hero("axion", { ax_crescent = 20, ax_charge = 10 })
		local _, _, c, tick = dry(h)
		for _ = 1, 10 do
			h.x, h.dir = X, 1
			c:dryCast(h, "ax_crescent", lv, tick)
		end
		drain(c, tick)
		return total(c:actor(h))
	end
	local zero = sum(0)
	local T = Caster.profile("ax_crescent", 0).time
	for n = 1, 2 do
		local want = (1 + n * core.bonus[2]) * (T + n * per1) / T
		near(sum(n) / zero, want, 0.06 * want, ("%d단계: 모은 시간만큼 · 단계마다 초당 피해 +12%%(마스터)"):format(n))
	end
	-- 2~4차의 모든 모으는 기술: 끝까지(4단계 — 만근) 모은 한 방의 초당 피해가 톡톡 친 것의 1 + 4 x bonus배
	local h4 = hero("axion", { ax_charge = 10, ax_charge2 = 10, ax_echo4 = 1 })
	for _, id in { "ax_crescent", "ax_rend", "ax_whirl", "ax_wheel", "ax_moonfall", "ax_execute" } do
		h4.skills[id] = 30
		local s1 = Kitset.skill(id).segs[1]
		local p = Caster.profile(id, 0)
		local mul = Kit.chargeMul(h4, 4, p.time, s1.per)
		near(mul * p.time / (p.time + 4 * s1.per), 1 + 4 * core.bonus[2], 1e-9, "끝까지 모은 초당 피해 = 1 + 4 x bonus배 " .. id)
		expect(s1.per == (if COMBAT.cast[id].type == "mob" then 0.2 else 0.3), "한 단계: 사냥기 0.2초 · 보스기 0.3초 " .. id)
		expect(s1.walk ~= nil and s1.walk > 0 and s1.turn == true, "모으는 동안 걷고 돌아본다 " .. id)
	end
end

-- ---- 6) 졸개에 걸리는 것: 갈라짐(받는 피해 +) · 넘어뜨리기 · 바인드 ----
do
	local function arena(seed: number)
		local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(seed))
		for i, mob in room.mobs do
			mob.state, mob.t = "idle", 0
			mob.a, mob.b = 0, 4000
			mob.y = 176
			mob.x = 2000 + i * 30
			mob.hp, mob.maxHp = 1e12, 1e12
		end
		return room, room.mobs[1], room.mobs[2]
	end
	-- 갈라짐: 쪼개기에 맞은 적은 5초 동안 누구에게 맞든 20% 더 아프다
	local a = hero("axion", { ax_rend = 20 })
	a.x, a.y = 300, 176
	local room, foe = arena(31)
	foe.x = 314
	room.caster.dry = true
	local function tick()
		room.time += SUB
		room.caster:sub(SUB)
	end
	room.caster:dryCast(a, "ax_rend", 0, tick)
	near(foe.rend, 5, 0.1, "쪼개기: 갈라짐 5초")
	local hit = COMBAT.skills.ax_combo.hits[1]
	a.skills.ax_combo = 20
	local function avg(): number
		local s = 0
		for _ = 1, 200 do
			foe.x, foe.state = 314, "idle"
			for _, e in room:skillHit(a, hit, a.x, a.y, 1, 1, nil, "boss", "ax_combo").hits do
				s += e.dmg
			end
		end
		return s
	end
	foe.rend = 5
	local torn = avg()
	foe.rend = 0
	near(torn / avg(), 1 + COMBAT.castRule.rend, 0.03, "갈라진 적은 20% 더 아프다(1차 기술에도)")
	foe.rend = 5
	room:step({}, 6)
	eq(foe.rend, 0, "5초 뒤에 풀린다")

	-- 지진: 앞의 보통 적을 1.5초 넘어뜨린다 — 그동안 움직이지도 치지도 못한다
	local q = hero("axion", { ax_quake = 15 })
	q.x, q.y = 300, 176
	local room2, foe2, far2 = arena(32)
	foe2.x = 340
	room2.caster.dry = true
	room2.caster:dryCast(q, "ax_quake", 0, function()
		room2.time += SUB
		room2.caster:sub(SUB)
	end)
	expect(foe2.stun > 1, "지진: 넘어졌다 " .. tostring(foe2.stun))
	eq(far2.stun or 0, 0, "멀리 있는 적은 넘어지지 않는다")
	local at = foe2.x
	foe2.state, foe2.target = "idle", 1
	local hurt = 0
	for _ = 1, 20 do
		for _, e in room2:step({ [1] = q }, 0.05) do
			if e.type == "hurt" then
				hurt += 1
			end
		end
	end
	eq(hurt, 0, "넘어진 동안에는 치지 못한다")
	near(foe2.x, at, 0.001, "움직이지도 못한다")
	room2:step({}, 1)
	eq(foe2.stun, 0, "1.5초 뒤에 일어난다")

	-- 저승 사슬: 둘레의 적을 10초 묶는다 · 풀린 뒤 90초 동안은 다시 묶이지 않는다 · 방의 요약(Snap)에 묶인 시간이 실린다
	local r = hero("reaper", { rp_chains = 15 })
	r.x, r.y = 300, 176
	local room3, foe3, far3 = arena(33)
	foe3.x = 380
	local function cast3()
		room3.caster.dry = true
		room3.caster:dryCast(r, "rp_chains", 0, function()
			room3.time += SUB
			room3.caster:sub(SUB)
		end)
		room3.caster.dry = false
	end
	-- (2026-12-22 S837 사용자 "기댓값상 바인드도 들어가는게 맞잖아 그럼 빼는게아니라 바인드스킬에 데미지를넣어": 묶는 순간 한 타 — 묶이지 않는 적(다시 묶이지 않는 동안)도 맞는다)
	local hp3, farHp3 = foe3.hp, far3.hp
	cast3()
	near(foe3.bind, 10, 0.2, "저승 사슬: 10초 묶인다")
	eq(far3.bind or 0, 0, "멀리 있는 적은 묶이지 않는다")
	local dmg3 = hp3 - foe3.hp
	expect(dmg3 > 0, ("저승 사슬: 묶는 순간 피해를 준다(%d)"):format(dmg3))
	eq(far3.hp, farHp3, "멀리 있는 적은 맞지 않는다")
	near(foe3.bindImm, 10 + COMBAT.castRule.bindImm, 0.2, "묶인 시간 + 90초 동안 다시 묶이지 않는다")
	local row = nil
	for _, s in room3:snapshot() do
		if s[1] == foe3.id then
			row = s
		end
	end
	expect(row ~= nil and row[7] > 9, "요약의 일곱째 = 묶인 시간")
	local at3 = foe3.x
	foe3.state, foe3.target = "idle", 1
	local hurt3 = 0
	for _ = 1, 100 do
		for _, e in room3:step({ [1] = r }, 0.05) do
			if e.type == "hurt" then
				hurt3 += 1
			end
		end
	end
	eq(hurt3, 0, "묶인 동안에는 치지 못한다")
	near(foe3.x, at3, 0.001, "움직이지도 못한다")
	room3:step({}, 5.2)
	eq(foe3.bind, 0, "10초 뒤에 풀린다")
	foe3.x = 380
	local hp3b = foe3.hp
	cast3()
	eq(foe3.bind, 0, "풀린 뒤 90초 동안은 다시 묶이지 않는다")
	expect(hp3b - foe3.hp > 0, "묶이지 않는 동안에도 피해는 들어간다")
	room3:step({}, 91)
	foe3.x, foe3.state = 380, "idle"
	cast3()
	near(foe3.bind, 10, 0.2, "그 뒤에는 다시 묶인다")
	-- 수정 감옥(무니)도 같다
	local m = hero("mooni", { mn_prison = 15 })
	m.x, m.y = 300, 176
	local room4, foe4 = arena(34)
	foe4.x = 380
	room4.caster.dry = true
	local hp4 = foe4.hp
	room4.caster:dryCast(m, "mn_prison", 0, function()
		room4.time += SUB
		room4.caster:sub(SUB)
	end)
	near(foe4.bind, 10, 0.2, "수정 감옥: 10초 묶인다")
	eq(foe4.bindKind, "crystal", "수정에 가둔다")
	expect(hp4 - foe4.hp > 0, ("수정 감옥: 가두는 순간 피해를 준다(%d)"):format(hp4 - foe4.hp))
	-- 스킬 창의 %: 피해가 있으니 「지금 Lv.n」 줄에 %가 나온다 · 세기는 설계의 묶기 몫(rate x (쓰는 시간 + cdTime) x 스킬 레벨의 세기)
	local SkillDamage = req("ReplicatedStorage/shared/lune/ui/skillDamage")
	for _, id in { "mn_prison", "rp_chains" } do
		local def = COMBAT.cast[id]
		local d1, d15 = SkillDamage.cast(id, 1), SkillDamage.cast(id, def.max)
		expect(d1 ~= nil and d15 ~= nil and d15.pct > d1.pct and d1.pct > 100, ("%s: 스킬 창에 %% 피해가 나온다(Lv.1 %s%% → Lv.%d %s%%)"):format(id, d1 and tostring(math.floor(d1.pct + 0.5)) or "-", def.max, d15 and tostring(math.floor(d15.pct + 0.5)) or "-"))
		local p = Caster.profile(id, 0)
		expect(d15 ~= nil and math.abs(d15.pct - def.rate * (p.time + def.cdTime) * 100) < 1, id .. ": 마스터의 % = 설계의 rate x (쓰는 시간 + cdTime)")
		expect(SkillDamage.castText(id, def.max) ~= nil, id .. ": 스킬 창의 피해 글")
		print(("[S837] %s 스킬 창: Lv.1 %.0f%% · Lv.%d %.0f%% · 쓰는 시간 %.2f초 · %d줄 — %s"):format(id, d1.pct, def.max, d15.pct, p.time, d15.n, tostring(SkillDamage.castText(id, def.max))))
	end
end

-- ---- 7) 순간이동: 서버도 그 자리로 옮겨 적는다(섬영 — 가까운 적의 뒤 · 2026-10-31 동작이 없는 기술: 누른 순간 옮기고 0.03초 뒤 벤다) ----
do
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(41))
	local h = hero("riven", { rv_step = 10 })
	h.x, h.y = 60, 176 -- 시작 평지(0~14칸) 위: 2026-10-10에 사냥터를 줄이면서 옛 자리(300 · 390)는 다리와 턱이 됐다
	for i, mob in room.mobs do
		mob.state, mob.t = "idle", 0
		mob.a, mob.b, mob.y = 0, 4000, 176
		mob.x = 2000 + i * 30
		mob.hp, mob.maxHp = 1e12, 1e12
	end
	local foe = room.mobs[1]
	foe.x = 150
	room.caster.dry = true
	local function tickR()
		room.time += SUB
		room.caster:sub(SUB)
	end
	room.caster:dryCast(h, "rv_step", 0, tickR)
	for _ = 1, 10 do -- (동작이 없는 기술은 dryCast가 곧바로 돌아온다 — 0.03초 뒤의 베기까지 흘린다)
		tickR()
	end
	near(h.x, foe.x + 18, 6, "섬영: 적의 뒤로 옮겨졌다")
	eq(h.dir, -1, "적 쪽을 돌아본다")
	local hits = room.caster:actor(h).out.hits
	expect(#hits >= 1 and hits[1].mob == foe.id, "옮겨진 자리에서 벤다")
	-- 적이 없으면 앞으로 100(2026-10-31 — 전에는 80)
	local lone = hero("riven", { rv_step = 10 })
	lone.x, lone.y = 300, 176
	foe.x = 3000
	room.caster:dryCast(lone, "rv_step", 0, tickR)
	near(lone.x, 400, 1, "적이 없으면 앞으로 100")
end

-- ---- 8) 회복(달빛 치유): 나와 가까운 파티원의 체력을 되돌린다 ----
do
	local def = CAST.mn_heal_g -- (2026-11-20: 달빛 치유 = 「가호」의 얼굴 — 따로 된 이름표 · 레벨은 mn_heal의 것)
	local function cast(lv: number)
		local h = Hero.faceSkills(hero("mooni", { mn_heal = lv, mn_shard = 10 }))
		h.kit.on = false -- 「가호」
		local near1, far1 = hero("axion"), hero("riven")
		near1.id, far1.id = 2, 3
		near1.x, far1.x = X + 100, X + 400
		h.hp, near1.hp, far1.hp = 1, 1, 1
		local room, _, c = dry(h)
		c.dry = false
		expect(c:begin(h, "mn_heal_g", 1, { h, near1, far1 }), "달빛 치유")
		local events = {}
		for _ = 1, 80 do
			room.time += SUB
			c:step({ h }, SUB, events)
		end
		return h, near1, far1, events
	end
	local h, near1, far1, events = cast(10)
	near(h.hp, 1 + math.floor(h.maxHp * def.heal.hp + 0.5), 1e-6, "나: 최대 체력의 30%(마스터)")
	near(near1.hp, 1 + math.floor(near1.maxHp * def.heal.hp + 0.5), 1e-6, "가까운 파티원도")
	eq(far1.hp, 1, "멀리 있는 파티원은 닿지 않는다")
	local n = 0
	for _, e in events do
		if e.type == "healed" then
			n += 1
			expect(e.amount > 0 and e.by == h.id, "누가 얼마나 채웠는지 알린다")
		end
	end
	eq(n, 2, "체력이 찬 사람마다 알린다")
	local low = cast(1)
	near(low.hp, 1 + math.floor(low.maxHp * def.heal.hp * CLASSES.skillRule.floor + 0.5), 1e-6, "레벨 1: 그 70%(1레벨의 세기 — skillRule.floor)")
	-- 가득 차 있으면 넘치지 않는다
	local full = Hero.faceSkills(hero("mooni", { mn_heal = 10, mn_shard = 10 }))
	full.kit.on = false
	local room, _, c, tick = dry(full)
	c:dryCast(full, "mn_heal_g", 0, tick)
	eq(full.hp, full.maxHp, "넘치지 않는다")
	eq(#c.events, 0, "채운 것이 없으면 알리지 않는다")
	expect(room ~= nil, "방")
end

-- ---- 9) 직업의 장치와 맞물린다: 영혼(리퍼) · 열기(살라맨더) · 수정(무니) · 표식(리븐) · 사출기 ----
do
	-- 영혼 수확(2026-12-01 소환 리퍼 — 게이지가 없다): 맞은 적이 지목의 적이 된다
	local r = hero("reaper", { rp_reap = 10, rp_soul = 10 })
	r.job = 2
	local _, foeR, c, tick = dry(r)
	c:dryCast(r, "rp_reap", 0, tick)
	expect(r.kit.mark ~= nil and (foeR == nil or r.kit.mark == foeR), "영혼 수확이 맞은 적 = 지목의 적")
	-- 참수: 세 번(사신화의 추가타는 없다 — 2026-12-01)
	local b = hero("reaper", { rp_behead = 30, rp_soul = 10 })
	local _, _, cb, tickB = dry(b)
	cb:dryCast(b, "rp_behead", 0, tickB)
	drain(cb, tickB)
	eq(#cb:actor(b).out.hits, 3, "참수: 세 번")

	-- (큰 한 방 셋의 검사는 뺐다 — 2026-11-04 살라맨더 리마스터 둘째 판: 열기 폭발은 19_lune_kit)

	-- 공명 폭발(2026-10-26 고침 — 사용자 "무니 3차 만들어봐"): 내 둘레를 직접 친다(10 — 맞으면 수정이 맺힌다) + 맺혀 있는 수정마다 터진다(6) — 수정은 깨지지 않는다
	local m = hero("mooni", { mn_burst = 20, mn_reson = 10 })
	local room, foe, cm, tickM = dry(m)
	local p = Caster.profile("mn_burst", 0)
	local function burstOnce(): number
		local before = cm:actor(m).out
		local n0 = #before.hits
		cm:dryCast(m, "mn_burst", 0, tickM)
		local out = cm:actor(m).out
		local sum = 0
		for i, e in out.hits do
			if e.mob == foe.id and (out ~= before or i > n0) then -- (이번에 쓴 것만)
				sum += e.dmg
			end
		end
		return sum
	end
	local design = Hero.powerRaw(m) * CAST.mn_burst.rate * p.time * RULES.dmgScale * 1.5 -- (사냥기가 졸개에게 +50%)
	near(burstOnce(), design, 0.12, "수정이 없어도 설계의 피해(100%) — 내 둘레를 직접 친다")
	-- (2026-11-20: 땅의 수정이 없다 — 공명 폭발은 내 둘레를 직접 치는 것뿐)
	eq(#room.crystals, 0, "땅의 수정이 없다")

	-- 표식(리븐): 표식을 남기는 타만 남긴다 — 표식은 쌓이지 않고 곧 하나씩 터진다(2026-12-15 S774 · 그 전: 암살의 마무리 · 연막 순보 · 섬영이 표식을 태워 그만큼 셌다)
	local v = hero("riven", { rv_kill = 30, rv_step = 10, rv_mark = 10 })
	local roomV, foeV, cv, tickV = dry(v)
	cv:dryCast(v, "rv_kill", 0, tickV)
	local hits = cv:actor(v).out.hits
	eq(#hits, 7, "암살: 여섯 번 + 마무리")
	local marked = 0
	for i = 1, 6 do
		if hits[i].mark then
			marked += 1
		end
	end
	eq(marked, 3, "여섯 번 가운데 세 번이 표식을 남긴다")
	expect(hits[7].mark ~= nil, "마무리도 표식을 남긴다(S774)")
	eq(roomV:marksOf(v, foeV), 0, "표식은 졸개에 쌓이지 않는다")
	-- 섬영: 베는 타 하나 · 표식을 남긴다(터지는 타는 조금 뒤 방이 따로 — Room:later · 시험 111)
	local before = #cv:actor(v).out.hits
	v.x, v.dir = X, 1
	cv:dryCast(v, "rv_step", 0, tickV)
	drain(cv, tickV) -- (동작이 없는 기술 — 0.03초 뒤의 베기까지)
	local outV = cv:actor(v).out.hits
	eq(#outV - before, 1, "섬영은 베는 타 하나")
	expect(outV[#outV].mark ~= nil, "섬영이 표식을 남긴다(S774)")

	-- 사출기: 2~4차의 도끼질에도 메아리 도끼가 따라 나간다 — 1차와 같은 셈(2026-10-28 리마스터: 끝까지 모아 친 한 방에만)
	local e = hero("axion", { ax_rend = 20, ax_echo = 10, ax_charge = 10 })
	e.kit.on = true
	local _, _, ce, tickE = dry(e)
	local function echoesOf(lv: number): number
		local before = #ce:actor(e).out.hits
		ce:dryCast(e, "ax_rend", lv, tickE)
		drain(ce, tickE)
		local n, hits = 0, ce:actor(e).out.hits
		for i = before + 1, #hits do
			if hits[i].proc == "echo" then
				n += 1
			end
		end
		return n
	end
	eq(echoesOf(0), 0, "모으지 않은 쪼개기에는 없다")
	eq(echoesOf(Kit.chargeLevels(e) - 1), 0, "덜 모은 쪼개기에도 없다")
	eq(echoesOf(Kit.chargeLevels(e)), 1, "끝까지 모아 친 쪼개기에 하나(붙어 있는 적 하나)")
	-- 열기: 2~4차의 주먹에도 오른다
	local s = hero("salamander", { sl_blast = 20, sl_heat = 10 })
	local _, _, cs, tickS = dry(s)
	cs:dryCast(s, "sl_blast", 0, tickS)
	drain(cs, tickS)
	local hc = COMBAT.kit.salamander.core
	near(s.kit.heat, hc.gain, 1e-6, "작열권 두 타 = 한 판: 열기 + gain 한 번(2026-11-04 사용자 \"게이지도 3타정도 치면 4번째 공격이 강화공격으로\" — 그 전: 타마다)")
	expect(Kit.level(s, "core") > 0, "열기를 배웠다")
end

-- ---- 10) 누르고 있는 스킬: 오래 누를수록 타가 는다 ----
do
	local function hits(hold: number): number
		local h = hero("riven", { rv_flurry = 20 })
		local _, _, c, tick = dry(h)
		c:dryCast(h, "rv_flurry", 0, tick, hold)
		return #c:actor(h).out.hits
	end
	local short, long = hits(0), hits(2)
	expect(short >= 2 and short <= 3, "난도질: 톡 누르면 두세 타 " .. short)
	expect(long >= 15 and long <= 17, "난도질: 2초 누르면 1초에 8타쯤 " .. long)
end

-- (「때까지」 구간이 있는 스킬의 다시 쓰기 시간 검사 — 도약 강타가 2026-10-25 이동기 「돌격」이 되어 그런 구간이 있는 스킬이 없다. 셈은 caster.luau에 그대로 있다)

-- ---- 달빛 낙하(무니 4차 — 2026-10-24 사용자 "스킬 이펙트만 순차적으로 떨어지는거고 데미지는 스킬 실행하는시점에 동시판정들어가야한다" → "쿨타임 12초고 전맵에 닿아야하는거야") ----
--  쓰는 순간(첫 걸음) 맵의 모든 적(멀리 · 뒤 · 다른 층)이 맞고, 레이저가 차례로 떨어지는 동안에는 더 맞지 않는다
do
	local h = hero("mooni", { mn_fall = 10 })
	local room, first, c, tick = dry(h)
	room.mobs = {}
	local SPOT = { { 14, 0 }, { 60, 0 }, { 110, 0 }, { 195, 0 }, { -30, 0 }, { 230, 0 }, { -60, 0 }, { 900, 0 }, { -700, 0 }, { 80, -96 }, { 2500, -200 } }
	for i, d in SPOT do
		local m = table.clone(first)
		m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
		room.mobs[i] = m
	end
	expect(c:begin(h, "mn_fall", 1, nil) == true, "달빛 낙하를 쓴다")
	tick()
	local a = c:actor(h)
	local now = {}
	for _, e in a.out.hits do
		now[e.mob] = true
	end
	for i, d in SPOT do
		expect(now[i] == true, ("쓰는 순간 맞는다 — 내 앞 %d도트 · 높이 %d의 적"):format(d[1], d[2]))
	end
	local n0 = #a.out.hits
	for _ = 1, 150 do
		tick()
	end
	drain(c, tick)
	eq(#a.out.hits, n0, "레이저가 떨어지는 동안에는 더 맞지 않는다(판정은 쓰는 순간 한 번)")
	eq(COMBAT.cast.mn_fall.cd, 9, "다시 쓰기 9초(2026-12-21 S824 — S814 10초 · 그 전 12초)")
end

-- ---- 수정 산맥을 20까지 찍어 둔 캐릭터(2026-10-24 마스터 20 → 10): 불러오면 10이 되고 넘친 10포인트는 4차 포인트로 돌아온다(다른 스킬은 그대로) ----
do
	local fresh = Hero.new(1, "mooni")
	fresh.level, fresh.job = 150, 4
	Hero.recalc(fresh)
	local earned = Hero.spLeft(fresh, 4) -- Lv.150이 4차에서 받는 포인트
	local arc = math.min(30, earned - 20 - 10) -- 수정 산맥 20 + 만월 베기 arc가 받은 포인트 안 · 달빛 낙하 10을 찍을 자리를 남긴다
	local function saved(rangeLv: number)
		local h = Hero.new(1, "mooni")
		h.level, h.job = 150, 4
		Hero.recalc(h)
		local data = Hero.pack(h)
		data.skills.mn_range, data.skills.mn_arc = rangeLv, arc
		return Hero.unpack(1, data)
	end
	expect(arc >= 1, ("Lv.150의 4차 포인트 %d — 만월 베기 %d"):format(earned, arc))
	local old, now = saved(20), saved(10)
	eq(old.skills.mn_range, 10, "수정 산맥 20 → 불러오면 10(새 마스터)")
	eq(old.skills.mn_arc, arc, "다른 스킬은 그대로(만월 베기)")
	eq(Hero.spLeft(old, 4), Hero.spLeft(now, 4), ("넘친 10포인트가 4차 포인트로 남는다(%d)"):format(Hero.spLeft(old, 4)))
	eq(Hero.spLeft(old, 4), earned - 10 - (arc - 1), "남은 4차 포인트 = 받은 것 − 수정 산맥 10 − 만월 베기(처음부터 받은 1레벨은 빼고)")
	expect(Hero.spLeft(old, 4) >= 10, "달빛 낙하를 마스터(10)할 포인트가 있다")
	eq(Caster.scale(old.skills.mn_range, CAST.mn_range.max), 1, "수정 산맥 10 = 새 마스터라 세기는 전과 같은 100%")
end

-- ---- 리븐(2026-10-24 사용자 "연쇄순보는 쿨타임 5초 이동기로 재설계 … 그림자분신 … 마스터레벨을 10 … 사냥기는 새로 설계해서 넣어 … 월식 … 10 … 큰 창이 휘둘러지고 화면이 잘리는듯한 모션 … 광역기 12초짜리 전맵") ----
do
	local tiers = CLASSES.classes.riven.tiers
	local function maxOf(id: string): number?
		for _, t in tiers do
			for _, sk in t.skills do
				if sk.id == id then
					return sk.max
				end
			end
		end
		return nil
	end
	eq(maxOf("rv_clone"), 10, "그림자 분신 마스터 10")
	eq(maxOf("rv_eclipse"), 10, "월식 마스터 10")
	eq(maxOf("rv_chain"), 5, "연쇄 순보 마스터 5")
	eq(maxOf("rv_lance"), 20, "그림자 창(새 3차 사냥기) 마스터 20")
	eq(maxOf("rv_cleave"), 10, "천지 가르기 마스터 10")
	eq(CAST.rv_chain.type, "move", "연쇄 순보 = 이동기")
	eq(CAST.rv_chain.cd, 5, "연쇄 순보 다시 쓰기 5초")
	eq(CAST.rv_cleave.cd, 9, "천지 가르기 다시 쓰기 9초(2026-12-21 S824 — S814 10초 · 그 전 12초)")
	-- 연쇄 순보: 피해 없이 앞으로 세 번 순간이동 — 레벨 1에서 모두 120 · 마스터에서 180도트
	for _, case in { { 1, 60 }, { 5, 90 } } do -- (120 · 180 → 60 · 90 — 2026-10-25 사용자 "전체적으로 이동기 너무 길어")
		local h = hero("riven", { rv_chain = case[1] })
		local room, foe, c, tick = dry(h)
		foe.x = X + 3000
		local x0 = h.x
		c:dryCast(h, "rv_chain", 0, tick)
		drain(c, tick)
		near(h.x - x0, case[2], 1, ("연쇄 순보 Lv.%d: 앞으로 %d도트"):format(case[1], case[2]))
		eq(#c:actor(h).out.hits, 0, "연쇄 순보는 피해가 없다")
	end
	-- 섬광 연참(2026-10-30 리븐 리마스터 — 전에는 그림자 창): 앞 150도트 안 · 같은 층의 적 다섯까지 사이를 순간이동하며 벤다(중독된 적부터 — 2026-12-15 S774 · 그 전: 표식이 있는 적부터) · 끝난 자리에 선다
	do
		local h = hero("riven", { rv_lance = 20, rv_mark = 10 })
		local room, first, c, tick = dry(h)
		room.mobs = {}
		for i, d in { { 30, 0 }, { 120, 0 }, { 180, 0 }, { 100, -80 }, { -40, 0 }, { 60, 0 }, { 90, 0 }, { 140, 0 } } do
			local m = table.clone(first)
			m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
			room.mobs[i] = m
		end
		room.mobs[8].poison = { [h.id] = room.time + 8 } -- 중독된 적(앞 140)이 먼저
		c:dryCast(h, "rv_lance", 0, tick)
		drain(c, tick)
		local hit, order = {}, {}
		for _, e in c:actor(h).out.hits do
			if not hit[e.mob] then
				table.insert(order, e.mob)
			end
			hit[e.mob] = true
		end
		local n = 0
		for _ in hit do
			n += 1
		end
		eq(n, 5, "섬광 연참: 다섯 마리까지")
		eq(order[1], 8, "섬광 연참: 중독된 적부터")
		expect(hit[1] and hit[6] and hit[7] and hit[2], "섬광 연참: 그다음 가까운 차례(앞 30 · 60 · 90 · 120)")
		expect(not hit[3], "섬광 연참: 다섯이 넘으면 먼 것(앞 180)은 안 맞는다")
		expect(not hit[4], "섬광 연참: 다른 층(80도트 위)은 안 맞는다")
		expect(not hit[5], "섬광 연참: 뒤의 적은 안 맞는다")
		expect(math.abs(h.x - room.mobs[2].x) <= 30, ("섬광 연참: 마지막 적 곁에 선다(나 %.0f · 적 %.0f)"):format(h.x, room.mobs[2].x))
	end
	-- 월영 비수(2026-10-30 — 전에는 연막탄): 처음 = 꽂기(다시 쓰기를 지운다 · 피해 없음) → 다시 = 비수 자리로 순간이동하며 길의 적을 벤다 · 다시 쓰기 그대로
	do
		local h = hero("riven", { rv_smoke = 10, rv_mark = 10 })
		local room, first, c, tick = dry(h)
		room.mobs = {}
		local m = table.clone(first)
		m.id, m.x, m.homeX, m.goal, m.y = 1, X + 60, X + 60, X + 60, Y
		room.mobs[1] = m
		local x0 = h.x
		h.cds.rv_smoke = room.time + 10
		c:dryCast(h, "rv_smoke", 0, tick)
		for _ = 1, 30 do -- (drain은 쓰지 않는다 — 꽂힌 비수(날아가는 것과 같은 꼴 · 10초)가 사라질 때까지 돌린다)
			tick()
		end
		eq(h.cds.rv_smoke, nil, "월영 비수: 꽂은 동안은 다시 쓰기가 돌지 않는다")
		eq(#c:actor(h).out.hits, 0, "월영 비수: 꽂기는 피해가 없다")
		h.x = X + 120 -- 적을 건너 앞으로 갔다
		c:actor(h).out = { hits = {}, kills = {} }
		h.cds.rv_smoke = room.time + 10
		c:dryCast(h, "rv_smoke", 0, tick)
		drain(c, tick)
		near(h.x, x0, 1, "월영 비수: 다시 누르면 비수 자리로 돌아온다")
		local cut = false
		for _, e in c:actor(h).out.hits do
			if e.mob == 1 then
				cut = true
			end
		end
		expect(cut, "월영 비수: 돌아오는 길의 적을 벤다")
		expect(h.cds.rv_smoke ~= nil, "월영 비수: 돌아온 뒤부터 다시 쓰기가 돈다")
	end
	-- 천지 가르기: 가르는 순간 맵의 모든 적(멀리 · 뒤 · 다른 층)이 한꺼번에
	do
		local h = hero("riven", { rv_cleave = 10 })
		local room, first, c, tick = dry(h)
		room.mobs = {}
		local SPOT = { { 14, 0 }, { 300, 0 }, { -500, 0 }, { 60, -120 }, { 2500, -200 } }
		for i, d in SPOT do
			local m = table.clone(first)
			m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
			room.mobs[i] = m
		end
		c:dryCast(h, "rv_cleave", 0, tick)
		drain(c, tick)
		local hit, n = {}, 0
		for _, e in c:actor(h).out.hits do
			if not hit[e.mob] then
				n += 1
			end
			hit[e.mob] = true
		end
		eq(n, #SPOT, "천지 가르기: 맵의 모든 적이 맞는다")
		near(h.x, X, 1, "천지 가르기: 좌우로 내달린 뒤 처음 자리로 돌아온다(2026-10-24 다시 만듦)")
	end
end

-- ---- 4차 광역기 셋(2026-10-25 사용자 "무니, 리븐 광역기 만든것처럼 엑시온, 리퍼, 살라맨더 4차 스킬포인트 조정해서 그 빈포인트로 투자하는 완전 멋진 광역기만들자") ----
--  큰 기술(달빛 기둥 · 사신 강림 · 화염 질주) 마스터 20 → 10 · 새 광역기 마스터 10 · 다시 쓰기 12초 · 쓰는 순간 맵의 모든 적(멀리 · 뒤 · 다른 층)이 한 번씩
for _, case in { { "axion", "ax_crack", "ax_pillars", "월광 균열" }, { "reaper", "rp_parade", "rp_advent", "백귀야행" }, { "salamander", "sl_wyrm", "sl_dragon", "파공권" } } do -- (화룡 승천 → 파공권: 2026-11-30)
	local cls, id, low, name = case[1], case[2], case[3], case[4]
	local function maxOf(sid: string): number?
		for _, t in CLASSES.classes[cls].tiers do
			for _, sk in t.skills do
				if sk.id == sid then
					return sk.max
				end
			end
		end
		return nil
	end
	eq(maxOf(low), 10, name .. ": 줄인 큰 기술 " .. low .. " 마스터 10")
	eq(maxOf(id), 10, name .. " 마스터 10")
	local wantCd = if id == "rp_parade" then 12 else 9 -- (2026-12-21 S824 사용자 "그럼 리퍼제외 9초로하자" — 10 → 9초 · 2026-12-21 S814 사용자 "리퍼 제외하고 전체 광역기 스킬있잖아 이거 쿨타임 2초씩 깎아" — 백귀야행만 12초)
	eq(CAST[id].cd, wantCd, name .. (" 다시 쓰기 %d초"):format(wantCd))
	eq(CAST[id].cdTime, 2.4, name .. ": 한 번 쓸 때의 피해는 12초 때 그대로(cdTime 2.4 — 공방 combat.js cdFor)")
	local h = hero(cls, { [id] = 10 })
	local room, first, c, tick = dry(h)
	room.mobs = {}
	local SPOT = { { 14, 0 }, { 300, 0 }, { -500, 0 }, { 60, -120 }, { 2500, -200 } }
	for i, d in SPOT do
		local m = table.clone(first)
		m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
		room.mobs[i] = m
	end
	c:dryCast(h, id, 0, tick)
	drain(c, tick)
	local hit, n, lines = {}, 0, 0
	for _, e in c:actor(h).out.hits do
		if not hit[e.mob] then
			n += 1
		end
		hit[e.mob] = true
		lines += 1
	end
	eq(n, #SPOT, name .. ": 맵의 모든 적이 맞는다(멀리 · 뒤 · 다른 층)")
end

-- ---- 살라맨더 리마스터 1단계(2026-11-30 사용자 "이제 게임에옮기자" — 공방 kits/salamander.js의 새 모습을 옮김) ----
--  화산권 = 불주먹 아홉(0.095초마다 · 몫 1씩) + 내리꽂기(1.16초 · 몫 13) — 그 전: 솟는 주먹 8 + 0.3초 뒤 터짐 14(합 22는 같다)
--  파공권(그 전 화룡 승천) = 주먹 자국이 박히는 때(주먹 4째 장 + 0.1초)에 맵의 모든 적이 한꺼번에 — 그 전: 4째 장에 바로
--  염왕권 = 누를 때마다 주먹 하나씩 세 번(셋째는 용이 무는 때 0.23초 뒤)
do
	local function run(id: string, at: number)
		local h = hero("salamander", { [id] = 10 })
		local room, _, c, tick = dry(h, at)
		local t0, times = room.time, {}
		local function tick2()
			tick()
			while #times < #c:actor(h).out.hits do
				table.insert(times, room.time - t0)
			end
		end
		c:dryCast(h, id, 0, tick2)
		local guard = 0
		while (#c.timers > 0 or #c.shots > 0) and guard < 20 do
			tick2()
			guard += SUB
		end
		return times, c:actor(h).out.hits
	end
	do
		local times, hits = run("sl_dragon", 70)
		local early = 0
		for _, t in times do
			early += if t < 1.1 then 1 else 0
		end
		eq(early, 9, "화산권: 내리꽂기 전까지 불주먹 아홉 타")
		near(times[1] or 0, 0.2, 0.03, "화산권: 첫 주먹 0.2초(0.15 + 날아오는 0.05)")
		near((times[9] or 0) - (times[1] or 0), 8 * 0.095, 0.03, "화산권: 주먹 아홉이 0.095초마다")
		near(times[10] or 0, 1.16, 0.03, "화산권: 내리꽂기 1.16초")
		expect(#times > 11, "화산권: 터진 자리가 불탄다(내리꽂은 때부터 0.5초마다) " .. #times)
		local small, last = nil, hits[10]
		for i = 1, 9 do
			if hits[i] and not hits[i].crit then
				small = hits[i]
				break
			end
		end
		if small and last and not last.crit then -- (크리티컬이 아닌 타끼리 — 피해의 흩어짐만큼 넉넉히)
			near(last.dmg / small.dmg, 13, 0.25, "화산권: 내리꽂기의 몫 13 = 주먹 하나(1)의 열세 배")
		end
	end
	do
		local times, hits = run("sl_wyrm", 300)
		eq(#hits, 1, "파공권: 멀리 있는 적(300도트)도 한 번 맞는다")
		near(times[1] or 0, 4 / 16 + 0.1, 0.04, "파공권: 주먹 자국이 박히는 때(4째 장 0.25초 + 0.1초)에 맞는다 — 그 전: 4째 장에 바로")
	end
	do
		local _, hits = run("sl_king", 14)
		eq(#hits, 3, "염왕권: 주먹 셋 = 세 타(셋째에 날아가던 빈 주먹은 없다)")
		-- 2026-12-08 제보 "염왕권 사거리가 이상해용": 1 · 2타는 머리가 그려진 곳(내 앞 30점)까지 — 그 전에는 그림 없이 날아가는 상자가 168점까지 맞았다. 셋째(무는 머리 · 앞 8 ~ 132점)는 그대로
		local _, far = run("sl_king", 80)
		eq(#far, 1, "염왕권: 80점 떨어진 적은 셋째(무는 머리)만 맞는다 — 1 · 2타는 40점까지")
		-- 2026-12-22 S838(사용자 "염왕권 보이는것보다 지금 사거리가 짧아"): 1 · 2타 = 머리 끝에서 튀는 불티가 닿는 곳까지(30 → 40점 · 강화판 49 → 60점)
		--  (주먹마다 적을 3점 민다 — 40점 떨어진 적: 몸의 가까운 끝 34점 → 첫 주먹 뒤 37점: 둘 다 40점 안. 그 전(30점까지)에는 첫 주먹부터 닿지 않아 셋째만 맞았다)
		local _, edge = run("sl_king", 40)
		eq(#edge, 3, "염왕권: 40점 떨어진 적(몸의 가까운 끝 34점 — 머리 끝 30점 밖 · 불티가 닿는 곳)은 세 타 모두 맞는다")
		local _, past = run("sl_king", 50)
		eq(#past, 1, "염왕권: 50점 떨어진 적(몸의 가까운 끝 44점)은 1 · 2타에 맞지 않는다 — 40점까지")
		local _, out = run("sl_king", 170)
		eq(#out, 0, "염왕권: 170점 떨어진 적(제보 영상의 허수아비)은 맞지 않는다")
	end
end

-- ---- 리퍼 3차(2026-10-25 사용자 "리퍼도 망령돌진 일반 이동기로 변경하고 사냥기 추가하자 리븐작업한것처럼") ----
--  망령 돌진 = 이동기(마스터 5 · 다시 쓰기 5초 · 피해 없음 · 레벨 1 120 → 마스터 180도트) · 새 사냥기 망자의 손(마스터 20 · 앞 130도트 · 제 층만) · 망령 소환 15 → 10
do
	local function maxOf(id: string): number?
		for _, t in CLASSES.classes.reaper.tiers do
			for _, sk in t.skills do
				if sk.id == id then
					return sk.max
				end
			end
		end
		return nil
	end
	eq(maxOf("rp_drag"), 5, "망령 돌진 마스터 5")
	eq(maxOf("rp_hands"), 20, "망자의 손(새 3차 사냥기) 마스터 20")
	eq(maxOf("rp_ghost"), 10, "망령 소환 마스터 10")
	eq(CAST.rp_drag.type, "move", "망령 돌진 = 이동기")
	eq(CAST.rp_drag.cd, 5, "망령 돌진 다시 쓰기 5초")
	for _, case in { { 1, 60 }, { 5, 90 } } do -- (120 · 180 → 60 · 90 — 2026-10-25 사용자 "전체적으로 이동기 너무 길어")
		local h = hero("reaper", { rp_drag = case[1] })
		local room, foe, c, tick = dry(h)
		foe.x = X + 3000
		local x0 = h.x
		c:dryCast(h, "rp_drag", 0, tick)
		drain(c, tick)
		near(h.x - x0, case[2], 1, ("망령 돌진 Lv.%d: 앞으로 %d도트"):format(case[1], case[2]))
		eq(#c:actor(h).out.hits, 0, "망령 돌진은 피해가 없다")
	end
	-- 그림자 흡혈(2026-11-03 사용자 "던져서 붙잡고끌러온다는 개념이 강한구조야" — 사슬낫): 한 번 친다 — 양옆 196도트 · 위 64도트까지 · 12마리까지(다른 기술은 한 타에 8마리) ·
	--  맞은 적은 리퍼 곁으로 끌려온다. 앞 · 뒤 240 · 위 90은 안 맞는다
	local h = hero("reaper", { rp_hands = 20 })
	local room, first, c, tick = dry(h)
	room.mobs = {}
	for i, d in { { 30, 0 }, { 120, 0 }, { 185, 0 }, { 240, 0 }, { -150, 0 }, { 70, -48 }, { 70, -90 }, { -240, 0 } } do
		local m = table.clone(first)
		m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
		m.a, m.b = X - 400, X + 400
		room.mobs[i] = m
	end
	c:dryCast(h, "rp_hands", 0, tick)
	drain(c, tick)
	local hit = {}
	for _, e in c:actor(h).out.hits do
		hit[e.mob] = true
	end
	expect(hit[1] and hit[2] and hit[3], "그림자 흡혈: 앞 30 · 120 · 185도트의 적")
	expect(hit[5], "그림자 흡혈: 뒤 150도트의 적도 맞는다(양옆으로 펼쳐진다)")
	expect(hit[6], "그림자 흡혈: 위 48도트의 적도 맞는다")
	expect(not hit[4] and not hit[8], "그림자 흡혈: 앞 · 뒤 240도트의 적은 안 맞는다")
	expect(not hit[7], "그림자 흡혈: 위 90도트의 적은 안 맞는다")
	expect(math.abs(room.mobs[3].x - X) <= 20, ("그림자 흡혈: 앞 185도트의 적이 리퍼 곁으로 끌려왔다(%.0f)"):format(room.mobs[3].x - X))
	expect(math.abs(room.mobs[5].x - X) <= 20, ("그림자 흡혈: 뒤 150도트의 적도 리퍼 곁으로 끌려왔다(%.0f)"):format(room.mobs[5].x - X))
	local n = 0
	for _, e in c:actor(h).out.hits do
		if e.mob == 1 then
			n += 1
		end
	end
	eq(n, 1, "그림자 흡혈: 한 번 친다(단타)")
	-- 12마리까지(한 타에 8마리라는 보통의 제한보다 많다): 맞는 곳 안에 열넷을 세우면 가까운 열둘이 맞는다
	room.mobs = {}
	for i = 1, 14 do
		local m = table.clone(first)
		local d = 10 + i * 13
		m.id, m.x, m.homeX, m.goal, m.y = i, X + d, X + d, X + d, Y
		room.mobs[i] = m
	end
	c:actor(h).out = { hits = {}, kills = {} }
	c:dryCast(h, "rp_hands", 0, tick)
	drain(c, tick)
	local seen = {}
	for _, e in c:actor(h).out.hits do
		seen[e.mob] = true
	end
	local got = 0
	for _ in seen do
		got += 1
	end
	eq(got, 12, "그림자 흡혈: 12마리까지 맞는다")
end

-- ---- 살라맨더 · 액시온(2026-10-25 사용자 "샐래맨더도 불꽃돌진 일반이동기로 쿨타임달고 보스기 추가 · 불덩이 던지기 선딜 줄이고 · 4차 화염해일 점프해서 쓸수있게 ·
--      액시온도 도약강타 일반 이동기로 바꾸고 앞으로 돌진하는스킬로 바꾸고 쿨타임달고 보스기 새로 만들어 · 몰아치기는 범위늘리고 키다운하는동안 점프 대쉬 할수있게해 이속도 원래이속으로") ----
do
	local function maxOf(cls: string, id: string): number?
		for _, t in CLASSES.classes[cls].tiers do
			for _, sk in t.skills do
				if sk.id == id then
					return sk.max
				end
			end
		end
		return nil
	end
	for _, c in { { "salamander", "sl_rush", 5 }, { "salamander", "sl_blast", 20 }, { "salamander", "sl_tough", 5 }, { "axion", "ax_leap", 5 }, { "axion", "ax_wheel", 20 }, { "axion", "ax_pulse", 10 } } do
		eq(maxOf(c[1], c[2]), c[3], ("%s 마스터 %d"):format(c[2], c[3]))
	end
	for _, id in { "sl_rush", "ax_leap" } do
		eq(CAST[id].type, "move", id .. " = 이동기")
		eq(CAST[id].cd, 5, id .. " 다시 쓰기 5초")
		for _, case in { { 1, 60 }, { 5, 90 } } do -- (120 · 180 → 60 · 90 — 2026-10-25 사용자 "전체적으로 이동기 너무 길어")
			local h = hero(if id == "sl_rush" then "salamander" else "axion", { [id] = case[1] })
			local room, foe, c, tick = dry(h)
			foe.x = X + 3000
			local x0 = h.x
			c:dryCast(h, id, 0, tick)
			drain(c, tick)
			near(h.x - x0, case[2], 1, ("%s Lv.%d: 앞으로 %d도트"):format(id, case[1], case[2]))
			eq(#c:actor(h).out.hits, 0, id .. "는 피해가 없다")
		end
	end
	-- 새 보스기: 붙어 있는 적에게 작열권 두 번 · 천근 내려치기 한 방(2026-10-28 액시온 리마스터 — 예전 회전 내려치기 세 번)
	for _, case in { { "salamander", "sl_blast", 2 }, { "axion", "ax_wheel", 1 } } do
		local h = hero(case[1], { [case[2]] = 20 })
		local _, _, c, tick = dry(h)
		c:dryCast(h, case[2], 0, tick)
		drain(c, tick)
		local n = 0
		for _, e in c:actor(h).out.hits do
			if not e.proc then
				n += 1
			end
		end
		expect(n >= case[3], ("%s: 붙어 있는 적이 %d번 넘게 맞는다(%d — 타수 나누기 포함)"):format(case[2], case[3], n))
	end
	-- 화염 해일: 공중(땅 40도트 위)에서 쓰면 그 높이에서 나간다(2026-10-25 사용자 "점프한 위치에서 해일이 나가야지") — 그 높이의 적이 맞는다 · 쓰는 동안 떠 있다.
	--  2026-11-04 2차 사냥기로 옮기며 다른 직업의 2차 사냥기에 맞췄다(사용자 "2차 사냥기 화염해일의 범위가 너무 넓잖아 … 평균 2차 사냥기 밸류에 맞춰야지"): 양쪽 90점씩 · 위 30 · 아래 10 —
	--   60 · 80도트 옆(같은 높이)은 맞고, 140도트 옆 · 40 아래 땅 · 40 위는 맞지 않는다
	do
		local h = hero("salamander", { sl_tide = 20 }) -- (2026-11-04 2차 사냥기 — 마스터 20)
		local room, first, c, tick = dry(h)
		h.y = Y - 40
		room.mobs = {}
		for i, d in { { 60, -40 }, { 80, -40 }, { 60, 0 }, { 140, -40 }, { 60, -80 } } do
			local m = table.clone(first)
			m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
			room.mobs[i] = m
		end
		c:dryCast(h, "sl_tide", 0, tick)
		drain(c, tick)
		local hit = {}
		for _, e in c:actor(h).out.hits do
			hit[e.mob] = true
		end
		expect(hit[1] and hit[2], "화염 해일: 공중에서 쓰면 그 높이(40도트 위)의 적이 맞는다")
		expect(not hit[3] and not hit[4] and not hit[5], "화염 해일: 40 아래 땅(그 높이에서 나간다) · 140도트 옆 · 40 위의 적은 맞지 않는다")
		expect(Kitset.skill("sl_tide").segs[1].float == true, "쓰는 동안 그 자리에 떠 있다(float)")
		-- 선딜(2026-10-27 사용자 "샐래맨더 4차 화염해일 선딜 좀 줄이자"): 해일이 나가는 장(7)까지 0.39초 → 0.2초 아래
		local s1 = Kitset.skill("sl_tide").segs[1]
		local pre = (7 - (s1.from or 0)) / s1.fps
		expect(pre <= 0.25, ("화염 해일: 선딜 %.2f초(0.25초 아래 — 처음 0.39초)"):format(pre))
		-- 후딜(2026-10-27 사용자 "4차 사냥기도 마찬가지"): 해일이 나간 장(7)부터 끝까지 0.3초 안
		local tsegs = Kitset.skill("sl_tide").segs
		local post = (tsegs[1].to - 7) / tsegs[1].fps
		for i = 2, #tsegs do
			post += (tsegs[i].to - tsegs[i].from + 1) / tsegs[i].fps
		end
		expect(post <= 0.42, ("화염 해일: 후딜 %.2f초(0.42초 안)"):format(post))
		-- 한 번 쓰는 시간(2026-10-28 사용자 "공속이 너무 빨라졌어 원래 이전보다는 빨라야하는게 맞는데 지금은 너무빨라"): 처음 1.0초보다 빠르고 · 0.45초보다는 느리게
		local total = 0
		for _, sg in tsegs do
			total += (sg.to - (sg.from or 0) + 1) / sg.fps
		end
		expect(total > 0.55 and total < 0.8, ("화염 해일: 한 번 %.2f초(0.55 ~ 0.8초 — 처음 1.0초 · 너무 빨랐던 0.45초 사이)"):format(total))
	end
	-- 불덩이 던지기(2026-10-27 사용자 "곡사로 던지는게아니라 메이플스토리에 플레임 위자드처럼 직사로 던지고 던지고 던지고 받고받고받고 …"): 셋이 손 높이로 곧게 나갔다가 손으로 돌아온다.
	--  2026-11-04 1차 사냥기로 옮겼다(사용자 "1차 사냥기를 불덩이 던지기") — 1차의 판정은 상자(COMBAT.skills · 서버 world.luau): 불덩이마다 한 번(셋) · 앞 148까지 · 위 20까지(땅에서 40 위의 적은 맞지 않는다) · 200 너머는 닿지 않는다
	do
		local def = COMBAT.skills.sl_meteor
		expect(def ~= nil and def.job == 1 and def.type == "mob" and COMBAT.cast.sl_meteor == nil, "불덩이 던지기 = 1차 사냥기(쓰는 스킬이 아니다)")
		eq(#def.hits, 3, "불덩이 던지기: 불덩이마다 한 번(셋)")
		for _, hit in def.hits do
			expect(hit.box[2] >= 120 and hit.box[2] < 200 and hit.box[3] < 40, "불덩이 던지기: 앞 120 · 140쯤까지 · 200은 닿지 않고 · 40 위는 닿지 않는다")
		end
		expect(def.hits[3].mul > def.hits[1].mul, "셋째(마무리)가 조금 세다")
		-- 후딜(2026-10-27 사용자 "3차 불덩이 날릴때 날리고 후 경직이 너무심해"): 셋째를 던진 뒤 0.2초 안에 풀린다(불덩이는 그 뒤에 돌아와 잡힌다)
		local segs = Kitset.skill("sl_meteor").segs
		local after = 0
		for i, sg in segs do
			if i == 3 then
				after += (sg.to - 12 + 1) / sg.fps -- 셋째의 던지는 장(12)부터
			elseif i > 3 then
				after += (sg.to - sg.from + 1) / sg.fps
			end
		end
		expect(after <= 0.2, ("불덩이 던지기: 셋째를 던진 뒤 %.2f초에 풀린다(0.2초 안)"):format(after))
		expect(def.time <= 0.65, ("불덩이 던지기: 한 번 %.2f초(던지기 셋 + 짧게 거두기)"):format(def.time))
		-- 화염 광선(2026-11-04 4차 사냥기 — 쓰는 스킬): 화면 끝까지(앞 300도트의 적도 맞는다)
		expect(COMBAT.cast.sl_beam ~= nil and COMBAT.cast.sl_beam.job == 4 and COMBAT.skills.sl_beam == nil, "화염 광선 = 4차 사냥기(쓰는 스킬)")
		local hb = hero("salamander", { sl_beam = 30 })
		local roomB, firstB, cb, tickB = dry(hb)
		roomB.mobs = {}
		for i, d in { { 60, 0 }, { 300, 0 }, { 420, 0 }, { 150, 26 }, { 150, 56 } } do
			local m = table.clone(firstB)
			m.id, m.x, m.homeX, m.goal, m.y = i, X + d[1], X + d[1], X + d[1], Y + d[2]
			roomB.mobs[i] = m
		end
		cb:dryCast(hb, "sl_beam", 0, tickB)
		drain(cb, tickB)
		local hitB = {}
		for _, e in cb:actor(hb).out.hits do
			hitB[e.mob] = true
		end
		expect(hitB[1] and hitB[2] and not hitB[3], "화염 광선: 앞 60 · 300도트의 적이 맞고 420도트는 닿지 않는다(364까지)")
		expect(hitB[4] and not hitB[5], "화염 광선: 발밑 26 아래의 적도 맞고(아래로 34까지 — 2026-11-04 사용자 \"하단판정이 더 후하게\") 56 아래는 맞지 않는다")
	end
	-- 몰아치기: 범위 ±56(전에는 ±40) — 앞 50도트의 적도 맞는다
	do
		local h = hero("axion", { ax_whirl = 20 })
		local room, first, c, tick = dry(h, 50)
		c:dryCast(h, "ax_whirl", 0, tick, 0.6)
		drain(c, tick)
		expect(#c:actor(h).out.hits > 0, "몰아치기: 앞 50도트의 적이 맞는다")
	end
end


do -- 살라맨더의 가득 찬 열기 — 불꽃 갓(2026-11-04 사용자 "좀더 멋지고 간략하게 수정하고 캐쉬 무기의 색깔에 영향받게해줘"): 머리 자리를 따라 · 캐시 무기의 색 · 왼쪽을 보면 뒤집힌다 · 쓰러짐 · 탈것 위에서는 없다
	local SALA = req("ReplicatedStorage/shared/lune/kits/salamander")
	local HEADS = req("ReplicatedStorage/shared/lune/data/salaHeads.generated")
	local function crest(o)
		local rects, cur = {}, nil
		local ctx = {}
		function ctx:style(c)
			cur = c
		end
		function ctx:rect(x, y, w, hh)
			table.insert(rects, { x = x, y = y, w = w, c = cur })
		end
		local g = { s = { fullOn = o.full ~= false }, pose = o.pose or { clip = "idle", f = 0 }, wskin = o.wskin, riding = o.riding or false, sitting = o.sitting or false, hero = { scale = 1 }, x = 100, y = 100, dir = o.dir or 1, clock = 0, tone = {}, has = function()
			return false
		end }
		SALA.drawBack(ctx, g)
		return rects
	end
	local right, left = crest({}), crest({ dir = -1 })
	expect(#right > 40, "불꽃 갓: 가득 차면 머리 위에 그린다 " .. #right)
	local top, minX = math.huge, math.huge
	for _, r in right do
		top, minX = math.min(top, r.y), math.min(minX, r.x)
	end
	local hx, hy = HEADS.idle[1][1], HEADS.idle[1][2]
	-- (2026-11-30 리마스터: 이 직업은 0.9배로 그린다 — kits/salamander.luau의 SIZE · 불꽃 갓의 자리도 발밑에서 0.9배)
	local function sz(v: number): number
		return math.floor(v * SALA.size + 0.5)
	end
	eq(SALA.size, 0.9, "살라맨더: 그리는 크기 0.9(2026-11-30)")
	eq(top, 100 + sz(hy - 9), "불꽃 갓: 가면 위 9점에서 솟는다(대기 첫 장 — 0.9배)")
	eq(minX, 100 + sz(hx - 2), "불꽃 갓: 가면 왼쪽 2점 뒤부터(0.9배)")
	local mirror = {}
	for _, r in left do
		mirror[(2 * 100 - r.x - 1) .. "," .. r.y .. "," .. r.c] = true
	end
	local same = 0
	for _, r in right do
		same += if mirror[r.x .. "," .. r.y .. "," .. r.c] then 1 else 0
	end
	eq(same, #right, "불꽃 갓: 왼쪽을 보면 발밑에서 뒤집힌다")
	local PINK = { [0xc9281f] = true, [0xf2561d] = true, [0xffc23d] = true, [0xfff3a6] = true } -- (2026-11-30 분홍 → 불색 — 이름 PINK는 그대로)
	local GOLD = { [0x6b4210] = true, [0xb8801e] = true, [0xf2c040] = true, [0xfff2a8] = true }
	local okPink, okGold, gold = 0, 0, crest({ wskin = "wskin_gold" })
	for _, r in right do
		okPink += if PINK[r.c] then 1 else 0
	end
	for _, r in gold do
		okGold += if GOLD[r.c] then 1 else 0
	end
	eq(okPink, #right, "불꽃 갓: 캐시 무기가 없으면 직업의 불색(2026-11-30 — 그 전 분홍)")
	eq(SALA.tone, "fire", "살라맨더: 직업 색 = 불색(2026-11-30)")
	eq(okGold, #gold, "불꽃 갓: 황금 무기를 장착하면 황금의 네 색")
	local run = crest({ pose = { clip = "run", f = 2 } })
	local runTop = math.huge
	for _, r in run do
		runTop = math.min(runTop, r.y)
	end
	eq(runTop, 100 + sz(HEADS.run[3][2] - 9), "불꽃 갓: 달리기의 장마다 머리를 따라간다(0.9배)")
	eq(#crest({ pose = { clip = "death", f = 3 } }), 0, "불꽃 갓: 쓰러지는 동안은 없다")
	eq(#crest({ riding = true }), 0, "불꽃 갓: 탈것 위에서는 없다")
	eq(#crest({ sitting = true }), 0, "불꽃 갓: 의자에 앉은 동안은 없다(2026-12-22 S839)")
	eq(#crest({ full = false }), 0, "불꽃 갓: 가득 차지 않으면 없다")
end

do -- 살라맨더 리마스터의 그림(2026-11-30): 모든 기술 · 몸을 감는 불띠 · 연환 칸의 「그리는 길」을 가짜 화면으로 한 번씩 돌린다 — 화면 쪽은 진짜 게임에서만 돌아 여기서 오류를 미리 본다
	--  (보통판 · 강화판 · 캐시 무기) 오류 없이 돌고 · 무엇이든 찍고 · 트는 그림(pfx_sl_*)이 모두 캐릭터 그림판에 있다
	local SALA = req("ReplicatedStorage/shared/lune/kits/salamander")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local function world(enh: boolean, heat: number, wskin: string?)
		local out = { rects = 0, byColor = {}, plays = {}, alpha = {}, pics = {} }
		local afters, adds, shots = {}, {}, {}
		local cur = 0
		local ctx = {}
		function ctx:style(c)
			cur = c
		end
		function ctx:alpha(_a) end
		function ctx:rect(_x, _y, _w, _h)
			out.rects += 1
			out.byColor[cur] = (out.byColor[cur] or 0) + 1
		end
		out.ctx = ctx
		local noop = function() end
		local fx = setmetatable({ add = function(_life, fn, _o)
			table.insert(adds, fn)
		end }, { __index = function()
			return noop
		end })
		local seed = 7
		local mob = { x = 160, y = 100, h = 16, boss = true }
		local g = setmetatable({
			x = 100, y = 100, dir = 1, clock = 1.23, held = 1, ground = true, floorY = 100, toggle = false, riding = false, wskin = wskin, fx = fx, authority = false,
			own = true, -- (내 캐릭터 — 파공권의 화면 깨짐 · 주먹 자국은 쓴 사람의 화면에만: 2026-12-08 S676 kits/salamander.luau pagong의 mine)
			tone = { d = 1, n = 2, l = 3, w = 4 },
			s = { heat = heat, enh = enh, lastHit = 0, emberAt = 0, aura = 0, step = 0, fullOn = heat >= 100, enhAt = -9, links = 0 },
			hero = { scale = 1, vx = 0 }, pose = { clip = "idle", f = 0 }, cam = { x = -92, y = -38 },
			fwd = function(d)
				return 100 + d
			end,
			rnd = function()
				seed = (seed * 16807) % 2147483647
				return seed / 2147483647
			end,
			sk = function()
				return 10
			end,
			has = function()
				return false
			end,
			after = function(_d, fn)
				table.insert(afters, fn)
			end,
			play = function(who, clip, _x, _y, _dir, o)
				out.plays[who] = clip
				out.alpha[who] = o and o.alpha
			end,
			spriteOf = function(who)
				table.insert(out.pics, who)
			end,
			shot = function(o)
				table.insert(shots, o)
				return o
			end,
			mobs = function()
				return { mob }
			end,
			blink = function(d) -- (텔레포트 — 2026-12-27 S869: 떠난 자리, 닿은 자리)
				return 0, d
			end,
		}, { __index = function()
			return noop
		end })
		out.g = g
		function out.flush()
			local guard = 0
			while (#afters > 0 or #adds > 0 or #shots > 0) and guard < 500 do
				guard += 1
				if #afters > 0 then
					table.remove(afters, 1)()
				elseif #adds > 0 then
					local fn = table.remove(adds, 1)
					for i = 0, 20 do
						fn(ctx, math.min(0.999, i / 20))
					end
				else
					local o = table.remove(shots, 1)
					local p = table.clone(o)
					p.t, p.life, p.k = 0.1, o.life or 1, 0.3
					if type(o.update) == "function" then
						o.update(p)
					end
					if type(o.draw) == "function" then
						o.draw(ctx, p)
					end
					if o.every then
						o.every[2](p)
					end
					if type(o.finish) == "function" then
						o.finish(p)
					end
				end
			end
		end
		return out
	end
	for _, case in { { false, 60 }, { true, 100, "wskin_gold" } } do
		local w = world(case[1], case[2], case[3])
		local label = if case[1] then "강화판" else "보통판"
		local ok, err = pcall(function()
			for _, sk in SALA.skills do
				if string.sub(sk.id, 1, 3) == "sl_" then
					if sk.cast then
						sk.cast(w.g)
					end
					for _, s in sk.segs or {} do
						if s.start then
							s.start(w.g)
						end
						for _, fn in s.ev or {} do
							fn(w.g)
						end
						if s.every then
							s.every[2](w.g)
						end
					end
					w.flush()
				end
			end
			w.g.s.heat, w.g.s.links = case[2], 0
			SALA.tick(w.g, 0.016) -- (단이 올랐다 — 불띠 끝의 불티 · 5단이면 포효)
			eq(w.g.s.links, math.floor(case[2] / 20), "연환(" .. label .. "): 열기 " .. case[2] .. " = " .. math.floor(case[2] / 20) .. "단")
			SALA.empower(w.g)
			w.g.s.heat = case[2]
			SALA.drawBack(w.ctx, w.g)
			SALA.draw(w.ctx, w.g)
			w.flush()
		end)
		expect(ok, "살라맨더 리마스터(" .. label .. "): 모든 기술의 그림이 오류 없이 돈다 " .. tostring(err))
		expect(w.rects > 500, "살라맨더 리마스터(" .. label .. "): 그림을 찍는다 " .. w.rects)
		local want = if case[1]
			then { "pfx_sl_coilslam2", "pfx_sl_headburst2", "pfx_sl_claw2", "pfx_sl_firebarrage", "pfx_sl_fistprint", "pfx_sl_headroar", "pfx_sl_headbite" }
			else { "pfx_sl_coilslam", "pfx_sl_headburst", "pfx_sl_claw", "pfx_sl_firebarrage", "pfx_sl_fistprint", "pfx_sl_headroar_s", "pfx_sl_headbite_m" }
		for _, who in want do
			expect(w.plays[who] ~= nil, "살라맨더 리마스터(" .. label .. "): 그림 " .. who .. "을 튼다")
		end
		for who, clip in w.plays do
			expect(CHARS.chars[who] ~= nil and CHARS.chars[who].clips[clip] ~= nil, "살라맨더 리마스터: 트는 그림 " .. who .. "이 캐릭터 그림판에 있다")
		end
		eq(w.alpha[if case[1] then "pfx_sl_headroar" else "pfx_sl_headroar_s"], 0.85, "염왕권(" .. label .. "): 용 머리는 옅게(85%)")
		if case[1] then -- 열기 100(5단) · 황금 무기: 띠 끝에 황금 용 머리 · 칸 다섯이 모두 찬다
			eq(w.pics[#w.pics], "pfx_sl_minihead_gold", "연환 5단: 띠 끝의 용 머리는 캐시 무기의 색 그림")
			expect(CHARS.chars.pfx_sl_minihead_gold ~= nil and CHARS.chars.pfx_sl_minihead ~= nil, "연환: 용 머리 그림이 캐릭터 그림판에 있다")
		else
			eq(#w.pics, 0, "연환 3단: 아직 용 머리가 없다")
		end
	end
	do -- 연환 칸 다섯: 열기 20마다 한 칸(빈 칸 = 0x393e46)
		for _, case in { { 0, 5 }, { 19, 5 }, { 20, 4 }, { 60, 2 }, { 99, 1 }, { 100, 0 } } do
			local w = world(false, case[1])
			SALA.draw(w.ctx, w.g)
			eq(w.byColor[0x393e46] or 0, case[2], "연환 칸: 열기 " .. case[1] .. "이면 빈 칸 " .. case[2])
		end
		local w = world(false, 100)
		w.g.sk = function()
			return 0
		end
		SALA.draw(w.ctx, w.g)
		eq(w.byColor[0x393e46] or 0, 0, "연환 칸: 열기를 배우지 않았으면 그리지 않는다")
	end
	do -- 의자에 앉은 동안은 게이지 그림을 그리지 않는다(2026-12-22 S839 사용자 "게이지직업들 의자앉을때 게이지안보이개해라" — 화면 cast.luau의 g.sitting · 탈것 위와 같다)
		local up = world(false, 60)
		SALA.draw(up.ctx, up.g)
		expect(up.rects > 0 and (up.byColor[0x393e46] or 0) == 2, "연환 칸: 서 있으면 그린다(열기 60 = 빈 칸 둘)")
		local sit = world(false, 60)
		sit.g.sitting = true
		SALA.draw(sit.ctx, sit.g)
		eq(sit.rects, 0, "연환 칸 · 몸을 감는 불의 용: 의자에 앉은 동안은 그리지 않는다")
		local MOONI = req("ReplicatedStorage/shared/lune/kits/mooni")
		local HALO = req("ReplicatedStorage/shared/lune/data/combat.generated").kit.mooni.halo
		local function halo(o)
			local n = 0
			local noop = function() end
			local ctx = setmetatable({}, { __index = function(_, k)
				return if k == "rect" then function()
					n += 1
				end else noop
			end })
			local g = setmetatable({ x = 100, y = 100, dir = 1, clock = 0.5 --[[ (0이면 수정 둘이 모두 몸 뒤쪽 반에 있다) ]], toggle = o.toggle or false, riding = false, sitting = o.sitting or false, tone = { d = 1, n = 2, l = 3, w = 4 },
				s = { halo = HALO.cell * 2, orbs = 2 }, has = function()
					return false
				end }, { __index = function()
				return noop
			end })
			MOONI.draw(ctx, g)
			return n
		end
		expect(halo({}) > 0, "무니의 버블: 서 있으면 머리 위에 그린다")
		eq(halo({ sitting = true }), 0, "무니의 버블: 의자에 앉은 동안은 그리지 않는다")
		expect(halo({ toggle = true }) > 0, "무니의 달의 위상 수정: 서 있으면 그린다")
		eq(halo({ toggle = true, sitting = true }), 0, "무니의 달의 위상 수정: 의자에 앉은 동안은 그리지 않는다")
	end
end

-- ---- 잇기(살라맨더의 연환 — 2026-11-30 사용자 "서로다른스킬로 쌓아서 터지는 콤보형" · 공방 kits/salamander.js의 cancel): 기술의 타가 모두 나간 뒤 다른 연환 기술을 누르면 거두는 동작을 건너뛴다 ----
do
	local h = hero("salamander", { sl_heat = 10, sl_slam = 20, sl_blast = 20, sl_beam = 30 })
	local _, _, c, tick = dry(h, 14)
	expect(c:begin(h, "sl_blast", 1, nil), "작열권을 쓴다")
	local a = c.actors[h]
	eq(Caster.hitsOut(a.skill.s, a.skill.i, a.skill.t), false, "타가 나가기 전이다")
	eq(c:canCut(h, "sl_beam"), false, "타가 나가기 전에는 잇지 못한다")
	eq(c:begin(h, "sl_beam", 1, nil), false, "타가 나가기 전: 다른 기술을 받지 않는다")
	local guard = 0
	while a.skill and a.skill.id == "sl_blast" and not Caster.hitsOut(a.skill.s, a.skill.i, a.skill.t) and guard < 3 do
		tick()
		guard += SUB
	end
	expect(a.skill ~= nil and a.skill.id == "sl_blast" and c:busy(h), "타가 다 나갔고 아직 거두는 동작 중이다(다른 직업이면 못 쓴다)")
	local used = a.skill.t
	expect(used < Caster.profile("sl_blast", 0).time * 0.6, ("작열권의 타는 동작의 앞쪽에서 나간다(%.2f초)"):format(used))
	eq(c:canCut(h, "sl_blast"), false, "같은 기술로는 잇지 못한다")
	eq(c:canCut(h, "sl_rush"), false, "연환에 들지 않는 기술(이동기)로는 잇지 못한다")
	expect(c:canCut(h, "sl_beam"), "다른 연환 기술로는 잇는다")
	eq(c:begin(h, "sl_blast", 1, nil), false, "같은 기술은 받지 않는다(거두는 동작이 끝나야)")
	expect(c:begin(h, "sl_beam", 1, nil), "거두는 동작을 건너뛰고 화염 광선으로 넘어간다")
	eq(a.skill.id, "sl_beam", "지금 쓰는 것은 화염 광선")
	eq(#c.errors, 0, "오류 없이 돈다(잇기)")
	-- 열기를 배우지 않았으면 잇지 못한다 · 다른 직업은 잇기가 없다
	local h2 = hero("salamander", { sl_blast = 20, sl_beam = 30 })
	local _, _, c2, tick2 = dry(h2, 14)
	expect(c2:begin(h2, "sl_blast", 1, nil), "작열권(열기를 배우지 않은 사람)")
	for _ = 1, 30 do
		tick2()
	end
	expect(c2:busy(h2) and not c2:canCut(h2, "sl_beam"), "열기를 배우지 않았으면 잇지 못한다")
	local h3 = hero("riven", { rv_kill = 20 })
	local _, _, c3 = dry(h3, 14)
	expect(c3:begin(h3, "rv_kill", 1, nil) and not c3:canCut(h3, "rv_kill"), "다른 직업은 잇기가 없다")
	-- 구간의 타가 나간 때(Caster.hitsOut): 타가 있는 구간 = 마지막 타의 장 · 누르고 있는 구간 = 가장 짧은 시간 · 타가 없는 구간 = 첫 구간이 아닐 때
	eq(Caster.hitsOut({ evs = { { 6 } }, fps = 20 }, 1, 0.29), false, "마지막 타의 장 전")
	eq(Caster.hitsOut({ evs = { { 6 } }, fps = 20 }, 1, 0.31), true, "마지막 타의 장 뒤")
	eq(Caster.hitsOut({ evs = { { 6 } }, fps = 20 }, 1, 0.2, 0.15), true, "서버는 화면의 시계가 앞선 몫(0.15초)을 봐준다")
	eq(Caster.hitsOut({ evs = {}, hold = true, min = 0.4 }, 1, 0.3), false, "누르고 있는 구간: 가장 짧은 시간 전")
	eq(Caster.hitsOut({ evs = {}, hold = true, min = 0.4 }, 1, 0.4), true, "누르고 있는 구간: 가장 짧은 시간 뒤")
	eq(Caster.hitsOut({ evs = {} }, 1, 5), false, "타가 없는 첫 구간은 잇지 못한다")
	eq(Caster.hitsOut({ evs = {} }, 2, 0), true, "타가 없는 뒤 구간(거두는 동작)은 바로 잇는다")
end
