-- 「달의 계승자」 — 스킬 창의 % 피해 · 스마트폰의 단추(칸 1의 단추가 없다) · 스마트폰 메뉴의 스크롤.
--  사용자 2026-10-13(폰에서 해 보고): "모바일에서 상호작용 버튼 아래에 있는 버튼 없애고 메뉴탭 열었을때 스크롤이 되어야해 모든메뉴를 접근할수가 없다
--                     그리고 스킬 퍼뎀같은거 스킬 창에 설명에 나와있어야해  메이플처럼 / 스킬레벨 추가로 찍으면 퍼뎀올라가는것도 보여야하고"
--  보는 것: ① 스킬 창에 적히는 %가 서버가 주는 피해 그대로인가(전투력 x % x 피해 숫자의 배율 x 쓰임의 보정) — 1차의 사냥기 · 보스기와 2~4차의 쓰는 스킬 모두
--           ② 레벨마다 글이 있고, 한 레벨을 찍을 때마다 적힌 수가 달라지는가 ③ 공방이 만든 글 = 게임의 수로 만든 글
--           ④ 폰의 단추에 칸 1이 없고 상호작용 단추 아래가 비어 있는가 · 새 캐릭터의 물약이 단추가 있는 칸에 놓이는가 · 전에 칸 1에 놓아 둔 것이 옮겨지는가
--           ⑤ 폰의 메뉴가 가장 작은 화면 틀에서도 화면 안에 서고, 넘치는 단추는 밀어서 다 닿는가
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local SkillDamage = req("ReplicatedStorage/shared/lune/ui/skillDamage")
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local _ = Room
local RULES = COMBAT.rules
local CAST = COMBAT.cast
local SUB = 1 / 60
local X, Y = 2000, 176

-- 흩어짐 · 치명타 없이 잰다(끝에서 되돌린다)
local keepSpread, keepCrit = RULES.spread, RULES.critChance
RULES.spread, RULES.critChance = 0, 0

local function near(a, b, tol, msg)
	expect(math.abs(a - b) <= tol * math.max(1, math.abs(b)), ("%s (기대 %s, 실제 %s)"):format(msg, tostring(b), tostring(a)))
end
local function same(a, b)
	for i = 1, Quick.N do
		if (a[i] or false) ~= (b[i] or false) then
			return false
		end
	end
	return true
end
local function hero(class: string, skills)
	local h = Hero.new(1, class)
	h.level = 60
	h.dmgBoost = 50 -- (2026-10-15: 새 스펙에서 Lv.1 차림의 피해 숫자가 작아 반올림이 커서 키워 잰다 — 관리자의 시험용 배율과 같은 것)
	h.skills = {}
	for id, lv in skills do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	return h
end
local function numbers(text: string)
	local out = {}
	for n in text:gmatch("(%d+)%%") do
		table.insert(out, tonumber(n))
	end
	return out
end

-- ---- 1) 1차의 사냥기 · 보스기 ----
do
	local seen = 0
	for class, c in CLASSES.classes do
		for _, sk in c.tiers[1].skills do
			if sk.type ~= "mob" and sk.type ~= "boss" then
				expect(COMBAT.skills[sk.id] == nil or SkillDamage.firstParts(sk.id, 1) == nil, "공격 스킬이 아닌 것에는 % 피해가 없다 " .. sk.id)
				continue
			end
			seen += 1
			local def = COMBAT.skills[sk.id]
			eq(#COMBAT.kitEffects[sk.id], def.max, "레벨마다 글이 있다 " .. sk.id)
			local before = nil
			for lv = 1, def.max do
				local text = SkillDamage.text(sk.id, lv)
				-- 공방이 만든 글(공방의 시험 탭이 보는 글)과 게임의 수로 만든 글이 같다
				eq(SkillDamage.firstText(sk.id, lv), text, ("공방의 글 = 게임의 셈 %s Lv.%d"):format(sk.id, lv))
				expect(text ~= nil and #numbers(text) >= 1, ("%%가 적혀 있다 %s Lv.%d"):format(sk.id, lv))
				expect(text ~= before, ("한 레벨을 찍으면 적힌 수가 달라진다 %s Lv.%d — %s"):format(sk.id, lv, tostring(text)))
				before = text
				expect(pixelText.Measure(text, "small") <= Layout.SKILL.detailW * 3, ("세 줄 안에 든다 %s Lv.%d"):format(sk.id, lv))
			end
			expect(SkillDamage.text(sk.id, 1):find(("쓰는 시간 %.1f초"):format(math.floor(def.time * 10 + 0.5) / 10), 1, true) ~= nil, "쓰는 시간이 적혀 있다 " .. sk.id)
			eq(SkillDamage.text(sk.id, 0), nil, "배우기 전(Lv.0)의 「지금」은 없다 " .. sk.id)
			eq(SkillDamage.text(sk.id, def.max + 1), nil, "마스터의 「다음」은 없다 " .. sk.id)
			-- 서버가 주는 피해: 붙어 있는 졸개 한 마리에게 타마다 — 전투력 x % x 피해 숫자의 배율 x 쓰임의 보정(사냥기는 일반 몬스터에게 +50%)
			for _, lv in { 1, 2, 11, def.max } do
				local h = hero(class, { [sk.id] = lv })
				local room, foe = Caster.makeDry(X + 14, Y)
				local parts = SkillDamage.firstParts(sk.id, lv)
				local fit = if sk.type == "boss" then 1 else 1 + RULES.targetBonus / 100
				local got, want, n = 0, 0, 0
				for i, hit in def.hits do
					if parts[i].side then
						continue -- 가운데 타의 범위 밖의 적만 맞는 타: 붙어 있는 적은 맞지 않는다
					end
					local res = room:skillHit(h, hit, h.x, h.y, 1, Hero.skillScale(lv, def.max), nil, sk.type, nil)
					eq(#res.hits, 1, ("붙어 있는 졸개가 그 타에 맞는다 %s %d번째"):format(sk.id, i))
					for _, e in res.hits do
						expect(e.mob == foe.id, "맞은 것은 그 졸개다")
						got += e.dmg
					end
					want += Hero.powerRaw(h) * parts[i].pct / 100 * RULES.dmgScale * fit
					n += 1
				end
				expect(math.abs(got - want) <= n * 0.51, ("적힌 %% = 서버의 피해 %s Lv.%d (적힌 대로면 %.1f, 실제 %d)"):format(sk.id, lv, want, got))
				-- 글에 적힌 합(정수)도 그 피해와 반올림 안에서 맞는다
				local list = numbers(SkillDamage.text(sk.id, lv))
				local text = SkillDamage.text(sk.id, lv)
				local shown = if text:find("번에 나눠", 1, true) then list[1] elseif #list == 1 and n > 1 then list[1] * n else list[1] -- 「n번에 나눠 모두 x%」는 합 · 「x%의 피해로 n번」은 한 타의 것
				near(got / (Hero.powerRaw(h) * RULES.dmgScale * fit) * 100, shown, 0.02, ("글에 적힌 수 = 실제 피해 %s Lv.%d"):format(sk.id, lv))
			end
		end
	end
	eq(seen, 10, "다섯 직업의 1차 사냥기 · 보스기 열 개")
	-- 양옆으로 번지는 타(대지 강타): 가운데 타의 범위 밖에 선 졸개는 그 타만 맞는다 — 적힌 「번진 타」의 %
	do
		local def = COMBAT.skills.ax_slam
		local h = hero("axion", { ax_slam = 20 })
		local room, foe = Caster.makeDry(X + 70, Y)
		local parts = SkillDamage.firstParts("ax_slam", 20)
		local got, side = 0, 0
		for i, hit in def.hits do
			local res = room:skillHit(h, hit, h.x, h.y, 1, 1, nil, "mob", nil)
			for _, e in res.hits do
				got += e.dmg
			end
			if parts[i].side then
				side += parts[i].pct
			end
		end
		expect(side > 0 and foe ~= nil, "대지 강타에는 번지는 타가 있다")
		near(got, Hero.powerRaw(h) * side / 100 * RULES.dmgScale * (1 + RULES.targetBonus / 100), 0.01, "범위 밖의 졸개는 번진 타만큼만 맞는다")
		expect(SkillDamage.text("ax_slam", 20):find("번진 타", 1, true) ~= nil, "글에 번진 타가 적혀 있다")
	end
end

-- ---- 2) 2~4차의 쓰는 스킬: 잰 값으로 적는다 ----
do
	local shown, kinds = 0, { one = 0, sum = 0, avg = 0, full = 0 }
	for id, def in CAST do
		local p = Caster.profile(id, 0)
		local c1 = SkillDamage.cast(id, 1)
		if p.measured <= 0 or def.rate <= 0 then
			eq(c1, nil, "피해가 없는 스킬(묶기 · 회복)에는 적지 않는다 " .. id)
			if def.heal and def.heal.hp and not COMBAT.kitEffects[id] then
				-- 치유 스킬(2026-11-21 S490): 「지금 · 다음」 줄에 치유량을 적는다 — 「최대 체력의 n% 회복」
				local t = SkillDamage.text(id, 1)
				expect(t ~= nil and t:find("회복", 1, true) ~= nil and t:find("%", 1, true) ~= nil, "치유 스킬에는 치유량을 적는다 " .. id .. " — " .. tostring(t))
			else
				eq(SkillDamage.text(id, 1), if COMBAT.kitEffects[id] then COMBAT.kitEffects[id][1] else nil, "효과 글만 " .. id)
			end
			continue
		end
		if COMBAT.kitEffects[id] then
			continue -- 효과 글이 따로 있는 스킬은 그 글을 그대로 적는다
		end
		shown += 1
		expect(c1 ~= nil, "그 스킬의 % 피해가 있다 " .. id)
		kinds[c1.kind] += 1
		local before = nil
		for lv = 1, def.max do
			local text = SkillDamage.text(id, lv)
			expect(text ~= nil and #numbers(text) == 1, ("%%가 하나 적혀 있다 %s Lv.%d — %s"):format(id, lv, tostring(text)))
			expect(text ~= before, ("한 레벨을 찍으면 적힌 수가 달라진다 %s Lv.%d — %s"):format(id, lv, tostring(text)))
			before = text
			expect(pixelText.Measure(text, "small") <= Layout.SKILL.detailW * 2, ("두 줄 안에 든다 %s Lv.%d"):format(id, lv))
		end
		expect((p.time > 0) == (SkillDamage.text(id, 1):find("쓰는 시간", 1, true) ~= nil), "쓰는 시간은 동작이 있는 스킬에만 적힌다 " .. id)
		eq(SkillDamage.text(id, 0), nil, "Lv.0 " .. id)
		eq(SkillDamage.text(id, def.max + 1), nil, "마스터 다음 " .. id)
		near(SkillDamage.cast(id, def.max).pct, def.rate * (p.time + def.cdTime) * 100, 1e-6, "마스터의 % = 초당 피해 x (쓰는 시간 + 다시 쓰기의 몫) " .. id)
		if def.max > 1 then -- (마스터 레벨 1인 각성기는 레벨 1이 곧 마스터 — 2026-11-14)
			near(c1.pct / SkillDamage.cast(id, def.max).pct, COMBAT.castRule.floor, 1e-6, "레벨 1은 마스터의 78.6% " .. id)
		end
		-- 진짜 피해로: 붙어 있는 졸개에게 열 번 쓴 합 = 적힌 % x 10(장치를 다 갖췄을 때가 기준인 것은 빈 방에서 잰 몫만큼)
		for _, lv in { 1, def.max } do
			local h = hero(def.who, { [id] = lv })
			h.level = 120
			Hero.recalc(h)
			local room, foe = Caster.makeDry(X + (def.at or 14), Y)
			local c = Caster.new(room)
			c.dry = true
			local function tick()
				room.time += SUB
				foe.rend = 0
				c:sub(SUB)
			end
			local a = c:actor(h)
			for _ = 1, 10 do
				h.x, h.y, h.dir = X, Y, 1
				foe.x, foe.stun, foe.bind, foe.bindImm = X + (def.at or 14), 0, 0, 0
				c:dryCast(h, id, 0, tick)
			end
			local guard = 0
			while (#c.timers > 0 or #c.shots > 0) and guard < 20 do
				tick()
				guard += SUB
			end
			local got = 0
			for _, e in a.out.hits do
				got += e.dmg
			end
			local fit = if def.type == "boss" then 1 else 1 + RULES.targetBonus / 100
			-- real = 직업의 장치 때문에 설계의 %보다 더 · 덜 들어가는 기술의 실제 피해에만 곱하는 몫(2026-11-06 — 스킬 창은 설계의 % · 차수의 사다리 그대로 · 공방 combat.js CAST)
			-- mob = 보스가 아닌 적에게 곱하는 수(백귀야행 x4 — 2026-11-09 · 스킬 창에 「보스가 아닌 적에게는 4배」로 적힌다 · 여기의 적은 보스가 아니다)
			local want = Hero.powerRaw(h) * SkillDamage.cast(id, lv).pct / 100 * RULES.dmgScale * fit * 10 * (p.measured / p.w) * (def.real or 1) * (def.mob or 1)
			near(got, want, 0.05, ("적힌 %% = 서버의 피해 %s Lv.%d"):format(id, lv))
		end
	end
	expect(shown >= 35, "쓰는 스킬 서른다섯 넘게 % 피해가 적힌다 — " .. shown)
	expect(kinds.sum > 0, "여러 타(줄)짜리가 있다 — 타수 나누기(2026-10-14)로 한 타짜리도 여러 줄로 적힌다")
	eq(kinds.full, 1, "「다 맞으면 모두 n%」로 적는 스킬은 궁수(숨김 · 가제 — 2026-12-23 S845)의 누르고 있는 스킬 「폭풍 속사」 하나뿐 · 장치를 다 갖췄을 때가 기준인 스킬은 없다(공명 폭발은 2026-10-26 S238부터 수정 없이 친 값이 기준 · 살라맨더의 큰 한 방 셋은 2026-11-04에 뺐다)")
	-- 2차 레벨 1은 1차 마스터보다 세다는 것이 적힌 수로도 보인다(같은 시간으로 견준다 — 사용자 2026-10-08)
	for class, c in CLASSES.classes do
		if c.hidden then
			continue -- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845 · 그 직업의 것은 tests/302_lune_bow.luau가 본다): 사냥기 · 보스기가 따로 없다(평타 하나가 차수마다 강화된다)
		end
		for _, kind in { "mob", "boss" } do
			local first, second = nil, nil
			for _, sk in c.tiers[1].skills do
				if sk.type == kind then
					first = sk
				end
			end
			for _, sk in c.tiers[2].skills do
				if sk.type == kind then
					second = sk
				end
			end
			local d1 = COMBAT.skills[first.id]
			local sum = 0
			for _, p in SkillDamage.firstParts(first.id, d1.max) do
				if not p.side then
					sum += p.pct
				end
			end
			local c2 = SkillDamage.cast(second.id, 1)
			local p2 = Caster.profile(second.id, 0)
			expect(c2.pct / (p2.time + CAST[second.id].cdTime) > sum / d1.time, ("%s: 2차 %s Lv.1의 초당 %%가 1차 %s 마스터보다 크다"):format(class, second.id, first.id))
		end
	end
end

-- ---- 3) 스마트폰의 단추: 칸 1의 단추가 없다 ----
do
	local slots, act = {}, nil
	for _, t in UI.touch do
		if t.slot then
			slots[t.slot] = t
		end
	end
	act = slots[Quick.ACTS.act_interact.home] -- 상호작용이 처음 놓이는 칸 단추(2026-10-21 — 전의 상호작용 단추 자리)
	expect(slots[1] == nil, "칸 1의 단추는 없다(상호작용 단추 아래에 있던 것)")
	for i = 2, 12 do
		expect(slots[i] ~= nil, "칸 " .. i .. "의 단추가 있다")
	end
	-- 2026-10-21(사용자: "상호작용, 점프키 같은거 위치 다 바꿀수있어야해요 드래그앤 드랍으로 다른 버튼들처럼"): 전의 점프 · 상호작용 단추가 칸 13 · 14의 단추가 되었다
	expect(slots[13] ~= nil and slots[14] ~= nil, "칸 13 · 14의 단추가 있다(처음에는 점프 · 상호작용)")
	eq(slots[Quick.ACTS.act_jump.home], slots[13], "점프는 처음에 칸 13(전의 점프 단추 자리)")
	eq(#Quick.TOUCH, 13, "단추가 있는 칸은 열셋(칸 2 ~ 14)")
	for _, t in UI.touch do
		expect(t.act ~= "jump" and t.act ~= "interact", "따로 된 점프 · 상호작용 단추는 없다 — " .. t.name)
	end
	for _, t in UI.touch do
		if t ~= act and t.kind ~= "hud" then
			local under = t.y >= act.y + act.h and t.y < act.y + act.h + 40 and t.x < act.x + act.w and t.x + t.w > act.x
			expect(not under, "상호작용 단추 바로 아래에 다른 단추가 없다 — " .. t.name)
		end
	end
	-- 공방의 셈으로 손본 본보기와 같다
	for i, row in UI.quick.touchCheck do
		expect(same(Quick.touchFix(row[1]), row[2]), "공방의 셈과 같다 " .. i)
	end
	for class, c in CLASSES.classes do
		local start = Quick.touchStart(c.skills)
		local pc = Quick.start(c.skills)
		expect(start[1] == false and start[5] == Quick.START_POTION, class .. ": 새 캐릭터의 물약은 칸 5의 단추에")
		expect(start[2] == pc[2] and start[3] == pc[3] and start[4] == pc[4], class .. ": 사냥기 · 보스기 · 이동기는 큰 단추 그대로")
		expect(start[13] == "act_jump" and start[14] == "act_interact", class .. ": 새 캐릭터의 폰 배치 — 점프 · 상호작용은 전의 그 단추 자리(칸 13 · 14)")
		local h = Hero.new(1, class)
		expect(same(h.tslots, start), class .. ": 새 캐릭터의 폰 배치")
		expect(same(h.slots, pc) and h.slots[1] == Quick.START_POTION, class .. ": PC의 퀵슬롯은 그대로(물약은 첫 칸)")
		for i = 1, Quick.N do
			expect(not h.tslots[i] or slots[i] ~= nil, class .. ": 놓인 것은 모두 단추가 있는 칸에 있다 " .. i)
		end
	end
	-- 전에 칸 1에 놓아 둔 것: 들어올 때 단추가 있는 첫 빈 칸으로 옮겨진다
	local h = Hero.new(1, "axion")
	local sk = h.slots[2]
	local saved = Hero.pack(h)
	saved.tslots = { "potion1", sk, false, false, false, false, false, false, false, false, false, false }
	local back = Hero.unpack(1, saved)
	expect(back ~= nil and back.tslots[1] == false and back.tslots[3] == "potion1" and back.tslots[2] == sk, "전에 칸 1에 놓아 둔 물약은 단추가 있는 첫 빈 칸(칸 3)으로")
	-- 자리가 없으면 빠진다 · 이미 맞는 배치는 그대로
	local full = { "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l" }
	local fixed = Quick.touchFix(full)
	expect(fixed[1] == false and fixed[2] == "b" and fixed[12] == "l", "단추가 다 찼으면 칸 1의 것은 빠진다")
	expect(same(Quick.touchFix(fixed), fixed), "한 번 손본 것은 다시 손봐도 그대로")
	-- 클라이언트가 칸 1에 놓아 보내도 서버가 옮겨 둔다
	local h2 = Hero.new(2, "riven")
	local sent = table.clone(h2.tslots)
	sent[1], sent[5] = sent[5], false
	expect(Hero.setSlots(h2, sent, true) and h2.tslots[1] == false and h2.tslots[5] == Quick.START_POTION, "칸 1로 보낸 것은 단추가 있는 칸으로 돌아온다")
end

-- ---- 4) 스마트폰의 메뉴: 화면에 들어가고, 넘치면 민다 ----
do
	local K = Layout.TOUCHMENU
	local minH, refH, maxH = UI.grid.min.h, UI.grid.h, UI.grid.max.h
	for _, uiH in { minH, refH, maxH } do
		for n = 1, 20 do
			local m = Layout.touchMenu(n, uiH)
			expect(m.top + m.h + K.bottom <= uiH, ("판이 화면 안에 선다 — 단추 %d개 · 높이 %d"):format(n, uiH))
			eq(m.contentH, n * K.row - (K.row - K.btnH), "단추들의 높이 " .. n)
			eq(m.scroll, m.contentH > m.viewH, "넘칠 때만 민다 " .. n)
			expect(m.viewH >= K.btnH, "단추 하나는 온전히 보인다")
			expect(m.btnW + (if m.scroll then K.bar + K.pad else 0) + K.pad * 2 == m.w, "단추와 막대가 판의 폭에 든다")
			-- 끝까지 밀면 마지막 단추가 다 보인다
			local lastTop = (n - 1) * K.row
			expect(lastTop + K.btnH - math.max(0, m.contentH - m.viewH) <= m.viewH, "끝까지 밀면 마지막 단추가 보인다 " .. n)
		end
	end
	-- 지금의 메뉴(창 열 개쯤 + 단추 배치 · 캐릭터 선택 · 소리 설정 = 열셋): 폰의 화면 틀에서는 민다
	local phone = Layout.touchMenu(13, minH)
	expect(phone.scroll and phone.viewH >= K.row * 6, "폰에서 열셋은 밀어서 본다 · 한 번에 여섯 넘게 보인다")
	expect(pixelText.Measure("캐릭터 선택", "body") <= phone.btnW - 12, "가장 긴 단추의 글이 막대를 뺀 폭에 든다")
	expect(K.btnH >= 32 and K.row > K.btnH, "손가락으로 누를 만한 높이 · 단추 사이가 떨어져 있다")
end

-- ---- 5) 채팅 = 우리 게임의 채팅 창(2026-11-06 — client/lune/chat.luau · 셈 shared/lune/ui/chatLog.luau) ----
--  사용자 2026-11-06: "이제 로블록스 채팅이 아닌 우리 게임 자체 채팅구현하자" (2026-10-13 ~ 11-06에는 Roblox의 기본 채팅 창이었다 — 그 검사는 이것으로 바꿨다)
--  보는 것: 글 다듬기 · 지난 글 수 · 탭 · 줄 나누기(앞머리는 첫 줄에만 · 폭 안) · 남의 글은 영문으로 바꾸지 않는다 · 스크롤 · 판의 치수 = 공방의 셈 ·
--           Roblox의 기본 화면을 끈다 · 보내는 채널 · 보내지 못한 까닭 · 받은 글의 이름(캐릭터의 이름) · 폰의 점
do
	local CU = UI.chatUi
	local Log = req("ReplicatedStorage/shared/lune/ui/chatLog")
	-- 다듬기
	eq(Log.clean("  안녕&lt;b&gt;\n하세요\t "), "안녕<b> 하세요", "Roblox가 바꿔 보낸 꾸밈 글자를 되돌리고 줄바꿈은 빈칸 · 앞뒤 빈칸을 지운다")
	eq(Log.clean("<font color='#ff0000'>Slow down</font>", true), "Slow down", "Roblox의 알림 글은 꾸밈 꼬리표를 지운다")
	eq(Log.clean("<b>그대로</b>"), "<b>그대로</b>", "사람이 친 글의 < >는 그대로(꾸밈으로 읽지 않는다)")
	eq(Log.clean(42), "", "글이 아닌 것")
	eq(Log.clean("가" .. string.char(0xEA)), "가?", "깨진 글자는 ?")
	eq(Log.cut("가나다라", 2), "가나", "글자 수로 자른다")
	eq(Log.cut("abc", 5), "abc", "짧으면 그대로")
	-- 지난 글은 keep개까지
	local log = Log.new()
	for i = 1, CU.keep + 5 do
		Log.add(log, "near", "달토끼", "글" .. i)
	end
	eq(#log.list, CU.keep, "지난 글은 keep개까지")
	eq(log.list[1].text, "글6", "오래된 것부터 버린다")
	eq(Log.add(log, "near", "a", ""), nil, "빈 글은 넣지 않는다")
	eq(Log.add(log, "shout", "a", "x"), nil, "모르는 갈래는 넣지 않는다") -- (2026-11-27: 귓속말 whisper가 생겨 본보기를 바꿨다)
	-- 귓속말(2026-11-27): 알림 탭을 뺀 모든 탭에 · 앞머리 「[귓속말] 이름: 」
	do
		local lw = Log.new()
		local e = Log.add(lw, "whisper", "별빛", "안녕")
		expect(e ~= nil and Log.shows("all", "whisper") and Log.shows("near", "whisper") and Log.shows("party", "whisper") and Log.shows("guild", "whisper") and not Log.shows("note", "whisper"), "귓속말은 알림 탭을 뺀 모든 탭에")
		eq(Log.head(e, "[파티]", "[길드]", "[귓속말]"), "[귓속말] 별빛: ", "귓속말의 앞머리")
	end
	-- 탭 · 앞머리
	local l2 = Log.new()
	Log.add(l2, "near", "달토끼", "안녕")
	Log.add(l2, "party", "별빛", "가자")
	Log.add(l2, "note", "누구", "[공지] 점검")
	local flat = function(t)
		return t
	end
	eq(#Log.rows(l2, "all", 999, flat, "[파티]"), 3, "전체 = 모두")
	eq(#Log.rows(l2, "near", 999, flat, "[파티]"), 1, "일반 탭")
	eq(#Log.rows(l2, "party", 999, flat, "[파티]"), 1, "파티 탭")
	eq(#Log.rows(l2, "note", 999, flat, "[파티]"), 1, "알림 탭")
	local rows = Log.rows(l2, "all", 999, flat, "[Party]")
	eq(rows[1].head, "달토끼: ", "일반: 앞머리 = 「이름: 」")
	eq(rows[1].body, "안녕", "일반: 글")
	eq(rows[2].head, "[Party] 별빛: ", "파티: 꼬리표(그 사람의 언어) + 이름")
	eq(rows[2].kind, "party", "파티의 줄")
	eq(rows[3].head, "", "알림은 앞머리가 없다")
	eq(rows[3].body, "[공지] 점검", "알림의 글")
	eq(l2.list[3].name, nil, "알림에는 이름이 없다")
	-- 줄 나누기(실제 글씨로): 긴 글은 여러 줄 · 앞머리는 첫 줄에만 · 모든 줄이 칸의 폭 안
	pixelText.Register("small_o", KIT.font.small_o, {})
	local wrap = function(t, w)
		return pixelText.Wrap(t, w, "small_o", true)
	end
	local Ls = Log.layout("small")
	local long = Log.new()
	Log.add(long, "near", "달토끼", string.rep("가나다라마바사 ", 12))
	local lr = Log.rows(long, "all", Ls.logW, wrap, "[파티]")
	expect(#lr >= 3, ("긴 글은 여러 줄(%d줄)"):format(#lr))
	eq(lr[1].head, "달토끼: ", "첫 줄에 앞머리")
	for i, r in lr do
		expect(pixelText.Measure(r.head .. r.body, "small_o", true) <= Ls.logW, ("%d째 줄이 칸의 폭(%d) 안"):format(i, Ls.logW))
		if i > 1 then
			eq(r.head, "", ("%d째 줄에는 앞머리가 없다"):format(i))
		end
	end
	expect(Log.rows(long, "all", Ls.logW, wrap, "[파티]")[1] == lr[1], "같은 폭이면 나눈 줄을 다시 쓴다")
	-- 남이 친 글은 영문으로 바꾸지 않는다(raw) — 게임의 말은 바꾼다
	pixelText.SetTranslator(function()
		return "BAG"
	end)
	eq(pixelText.Wrap("가방", 200, "small", true), "가방", "raw: 사람이 친 글은 그대로")
	eq(pixelText.Wrap("가방", 200, "small"), "BAG", "게임의 말은 그 사람의 언어로")
	eq(pixelText.Fit("가방", 200, 1, "small", true), "가방", "raw: 줄이기도 그대로")
	pixelText.SetTranslator(nil)
	-- 스크롤: 맨 아래부터 · 올린 만큼 · 끝에서 멈춘다
	local first, sc, top = Log.view(20, 8, 0)
	expect(first == 13 and sc == 0 and top == 12, "맨 아래 여덟 줄(13~20)")
	first = Log.view(20, 8, 5)
	eq(first, 8, "다섯 줄 올리면 8~15")
	first, sc = Log.view(20, 8, 99)
	expect(first == 1 and sc == 12, "맨 위에서 멈춘다")
	first, sc = Log.view(3, 8, 4)
	expect(first == 1 and sc == 0, "줄이 칸보다 적으면 올릴 수 없다")
	eq(Log.thumb(3, 8, 0, 112), nil, "줄이 칸보다 적으면 막대가 없다")
	local at, len = Log.thumb(20, 8, 0, 112)
	expect(at ~= nil and len ~= nil and at + len == 112, "맨 아래를 볼 때 막대는 아래 끝")
	at = Log.thumb(20, 8, 12, 112)
	eq(at, 0, "맨 위를 볼 때 막대는 위 끝")
	-- 판의 치수(자료 = 공방 ui.js의 chatLayout): 높이 = 줄 수에서 · 입력줄과 적는 칸이 판 안 · PC의 칸 = 크게 한 판 · 폰의 칸 = 폰의 판
	for _, m in { "small", "big", "touch" } do
		local Lc = Log.layout(m)
		-- (2026-11-19: the phone layout has its own input-row height and channel-button width - Lc.inputH / Lc.chanW)
		eq(Lc.inputH, if m == "touch" then CU.inputHTouch else CU.inputH, m .. ": input row height")
		eq(Lc.chanW, if m == "touch" then CU.chanWTouch else CU.chanW, m .. ": channel button width")
		eq(Lc.logY + Lc.lines * CU.lineH + CU.gap, Lc.inputY, m .. ": 글 칸 아래에 입력줄")
		eq(Lc.inputY + (Lc.inputH or CU.inputH) + CU.pad, Lc.h, m .. ": 입력줄 아래가 판의 끝")
		-- (2026-11-24 — 길드: 자료의 판은 보낼 곳 셋(길드가 있을 때) · 길드가 없으면 둘이라 적는 칸이 전의 폭 그대로다 — Log.inputRow)
		expect(Lc.fieldX + Lc.fieldW <= UI.hud.chat.w - CU.pad and Lc.fieldW >= 100, m .. ": 적는 칸이 판 안 · 너무 좁지 않다(보낼 곳 셋)")
		local _, fx2, fw2 = Log.inputRow(Lc, 2)
		expect(fx2 + fw2 == Lc.fieldX + Lc.fieldW and fw2 >= 120, m .. ": 길드가 없을 때(보낼 곳 둘)의 적는 칸은 120 이상")
		expect(Lc.chanX[#Lc.chanX] + (Lc.chanW or CU.chanW) < Lc.fieldX, m .. ": 보낼 곳 단추가 적는 칸과 겹치지 않는다")
	end
	eq(UI.hud.chat.h, Log.layout("big").h, "PC의 칸 = 크게 한 판(아래 끝을 두고 위로 자란다)")
	eq(UI.hudTouch.chat.h, Log.layout("touch").h, "폰의 칸 = 폰의 판")
	expect(Log.layout("small").tabs == false and Log.layout("big").tabs and Log.layout("touch").close and not Log.layout("touch").toggle, "작게 = 탭 없음 · 폰 = 「×」(「+ / −」 없음)")
	expect(Log.layout("big").lines > Log.layout("small").lines, "크게 하면 줄이 늘어난다")
	-- 보내지 못한 까닭
	eq(Log.failText("Floodchecked"), CU.fail.Floodchecked, "너무 빨리 보냈다")
	eq(Log.failText("Weird"), CU.fail.other, "모르는 까닭")
	eq(Log.failText(nil), CU.fail.other, "까닭이 없다")

	-- 화면 코드(client/lune/chat.luau) — 화면 틀은 짓지 않고(root 없이) 끄기 · 보내기 · 받기만 본다
	local configs = {}
	local function cfg(class: string)
		local o = { ClassName = class, Enabled = true }
		configs[class] = o
		return o
	end
	local sent = {}
	local reply = { Status = Enum.TextChatMessageStatus.Success }
	local function channel(name)
		return {
			Name = name,
			SendAsync = function(self, text)
				table.insert(sent, { self.Name, text })
				return reply
			end,
		}
	end
	local channels = { RBXGeneral = channel("RBXGeneral"), [CU.party.channel] = channel(CU.party.channel) }
	local onMsg = nil
	local function sig()
		return { Connect = function() end }
	end
	SERVICE("TextChatService", {
		GetDescendants = function()
			return { cfg("ChatWindowConfiguration"), cfg("ChatInputBarConfiguration"), cfg("ChannelTabsConfiguration"), cfg("BubbleChatConfiguration") }
		end,
		DescendantAdded = sig(),
		MessageReceived = {
			Connect = function(_, fn)
				onMsg = fn
			end,
		},
		WaitForChild = function(_, name)
			return if name == "TextChannels"
				then {
					FindFirstChild = function(_, k)
						return channels[k]
					end,
				}
				else nil
		end,
	})
	SERVICE("Players", {
		LocalPlayer = { UserId = 7 },
		GetPlayerByUserId = function(_, id)
			local names = { [7] = "달토끼", [8] = "별빛" }
			if id == 7 or id == 8 or id == 9 then
				return {
					GetAttribute = function()
						return names[id]
					end,
				}
			end
			return nil
		end,
	})
	SERVICE("UserInputService", {
		InputBegan = sig(),
		InputChanged = sig(),
		InputEnded = sig(),
		GetFocusedTextBox = function()
			return nil
		end,
	})
	MOCK("Client/lune/stage", {
		onResize = function() end,
		uiScale = 2,
		placeRect = function()
			return { Visible = true }
		end,
		atPosition = function(_, x, y)
			return { X = { Scale = 0, Offset = x }, Y = { Scale = 0, Offset = y } }
		end,
		move = function(frame, _, x, y) -- (진짜 Stage.move — 옮긴 만큼 · 화면 안 · 2026-11-12)
			frame.Position = { X = { Scale = 0, Offset = x }, Y = { Scale = 0, Offset = y } }
		end,
	})
	MOCK("Client/lune/ui/ui", { COLOR = setmetatable({}, { __index = function() return "c" end }) })
	MOCK("Client/modules/ui/pixelText", pixelText) -- (게임에서의 자리 — 묶음은 client/modules를 Client로 얹는다)
	local Chat = req("Client/lune/chat")
	Chat.init(nil)
	eq(configs.ChatWindowConfiguration.Enabled, false, "Roblox의 채팅 창을 끈다")
	eq(configs.ChatInputBarConfiguration.Enabled, false, "Roblox의 입력줄을 끈다")
	eq(configs.ChannelTabsConfiguration.Enabled, false, "Roblox의 채널 탭을 끈다")
	eq(configs.BubbleChatConfiguration.Enabled, true, "그 밖의 설정은 건드리지 않는다")
	expect(onMsg ~= nil, "받은 글을 듣는다(MessageReceived)")
	eq(Chat.focused(), false, "적는 칸이 없으면 글을 치는 중이 아니다")
	-- 받기: 이름 = 캐릭터의 이름 · 채널 = 일반 / 파티 · Roblox의 알림 · 보내지 못한 글은 넣지 않는다
	local function last()
		return Chat.log.list[#Chat.log.list]
	end
	local OK = Enum.TextChatMessageStatus.Success
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "안녕 &lt;3", Status = OK })
	expect(last().kind == "near" and last().name == "별빛" and last().text == "안녕 <3", "일반의 글: 캐릭터의 이름 · 꾸밈 글자를 되돌린다")
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = CU.party.channel }, Text = "보스 가요", Status = OK })
	eq(last().kind, "party", "파티 채널의 글")
	onMsg({ TextSource = { UserId = 9 }, TextChannel = { Name = "RBXGeneral" }, Text = "누구게", Status = OK })
	eq(last().name, "?", "캐릭터의 이름을 모르면 ?(Roblox의 이름은 쓰지 않는다)")
	onMsg({ TextSource = nil, TextChannel = { Name = "RBXSystem" }, Text = "<font color='#ff0000'>Too fast</font>", Status = OK })
	expect(last().kind == "note" and last().text == "Too fast", "Roblox의 알림 = 알림 탭(꾸밈 꼬리표를 지운다)")
	local n = #Chat.log.list
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "막힌 글", Status = Enum.TextChatMessageStatus.TextFilterFailed })
	eq(#Chat.log.list, n, "보내지 못한 글은 넣지 않는다")
	-- 폰: 닫혀 있는 동안 남의 글이 오면 점 · 내 글 · 알림은 아니다
	local unread = false
	Chat.onUnread = function(on)
		unread = on
	end
	Chat.touch, Chat.open = true, false
	onMsg({ TextSource = { UserId = 7 }, TextChannel = { Name = "RBXGeneral" }, Text = "내 글", Status = OK })
	eq(unread, false, "내 글은 점을 켜지 않는다")
	Chat.note("알림 하나")
	eq(unread, false, "알림은 점을 켜지 않는다")
	onMsg({ TextSource = { UserId = 8 }, TextChannel = { Name = "RBXGeneral" }, Text = "남의 글", Status = OK })
	eq(unread, true, "닫혀 있는 동안 남의 글이 오면 점")
	Chat.setOpen(true)
	eq(unread, false, "열면 점이 꺼진다")
	Chat.touch, Chat.open = false, false
	-- 보내기: 일반 = RBXGeneral · 파티 = 파티 채널 · 다듬고 자른다 · 빈 글은 보내지 않는다
	eq(Chat.send("   "), false, "빈 글은 보내지 않는다")
	eq(#sent, 0, "아무것도 보내지 않았다")
	Chat.send("  안녕하세요  ")
	expect(sent[1] ~= nil and sent[1][1] == "RBXGeneral" and sent[1][2] == "안녕하세요", "일반으로 보낸다(앞뒤 빈칸을 지우고)")
	Chat.setSend("party")
	Chat.hasParty = function()
		return false
	end
	Chat.send("파티 갈 사람")
	expect(sent[2] ~= nil and sent[2][1] == CU.party.channel, "파티로 보낸다")
	eq(last().text, CU.noParty, "파티가 없으면 나에게만 보인다는 알림")
	Chat.setSend("near")
	Chat.send(string.rep("가", CU.maxLen + 30))
	eq(sent[3] and utf8.len(sent[3][2]), CU.maxLen, "maxLen자까지만 보낸다")
	reply = { Status = Enum.TextChatMessageStatus.Floodchecked }
	Chat.send("빨리빨리")
	eq(last().text, CU.fail.Floodchecked, "보내지 못하면 까닭을 알림으로")
	reply = { Status = OK }
	Chat.scroll = 5
	Chat.send("맨 아래로")
	eq(Chat.scroll, 0, "보내면 맨 아래로")
	-- 파티원 칸: 늘 제자리(Roblox 채팅 창 아래로 내리지 않는다)
	local PartyHud = req("Client/lune/partyHud")
	PartyHud.init({}, function() end)
	local r = UI.hud.party
	PartyHud.setTop(150)
	eq(PartyHud.box.Position.Y.Offset, r.y, "파티원 칸은 늘 제자리")
end

RULES.spread, RULES.critChance = keepSpread, keepCrit
