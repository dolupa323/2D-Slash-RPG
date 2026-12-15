-- 피해 숫자의 자리(2026-12-15 S775 — sim/lines.luau Lines.placeAt · client/lune/effects.luau Effects:number(stack) · client/lune/hitLink.luau)
--  사용자: "무영섬 설명은 9번에 나눠 283%의 피해인데 왜 타수는 3이야" · "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야" · "일반몹 사냥할때는 아직도 겹겹이 나오잖아"
--  그 전: 타마다 첫 줄이 머리 위의 같은 자리에서 떠서, 0.05초 사이로 오는 무영 섬의 세 타(타마다 3줄)가 같은 세 자리에 포개져 숫자가 3개로 보였다 · 분신의 숫자는 적의 옆에 따로(S733).
--   첫 S775: 한 적의 숫자끼리만 7점씩 피했다 — 사냥터에 모인 몬스터들의 숫자끼리 · 데미지 스킨의 큰 숫자(8 ~ 11점)는 여전히 겹겹이 겹쳤다.
--  보는 것: 서버가 보낸 타의 시각 그대로(분신 둘 · 표식 · 독 · 공명까지) 화면의 자리를 다시 셈 — 보통 숫자(7점)와 가장 큰 스킨(달빛 11점)으로.
--   ① 리븐의 공격 스킬마다 한 마리 ② 무영 섬: 스킬 창의 「N번」 = 내 숫자 N개가 다 따로 보인다 · 분신의 첫 숫자는 같은 줄의 내 숫자들 위(쉐도우 파트너처럼)
--   ③ 사냥: 직업마다 사냥기를 모여 있는 몬스터 다섯(4점 간격) · 흩어진 다섯(25점 간격)에 — 옆 몬스터의 숫자와도 겹치지 않는다
--   늘: 첫 자리에서 15줄(105점) 안 · 머리 위 줄이 차면 옆줄(때린 사람의 반대쪽부터 양옆 3줄까지) · 옆줄까지 다 차서 겹쳐 띄운 숫자가 없으면
--     가로로 겹치는 어느 두 숫자도 둘 다 또렷한 동안 위아래로 닿지 않는다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
COMBAT.rules.critChance = 0
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
req("ReplicatedStorage/shared/lune/sim/room") -- (Caster.makeDry를 넣어 준다)
local Lines = req("ReplicatedStorage/shared/lune/sim/lines")
local SkillDamage = req("ReplicatedStorage/shared/lune/ui/skillDamage")
local SUB = 1 / 60
local X, Y = 2000, 176
local BASE = 120 -- 머리 위 첫 자리(화면의 y — 몬스터가 다 같은 종류라 같다)
local CLEAR, ROW, STAGGER = Lines.NUM.life * Lines.NUM.fade, Lines.R.rise, Lines.R.stagger
local JITTER = 4 -- effects.luau NUM_JITTER(좌우로 ±4점)
-- 화면에서 숫자가 늦게 뜨는 타(kits/riven.luau procs): 둘째 분신 = CLONE.gap(0.08초) · 표식 공명 = 번개 뒤 0.06초
local SHOW = { clone1 = 0.08, reson = 0.06 }
-- 숫자판: 보통(3x5 · 테두리까지 7점) · 가장 큰 스킨(달빛 — 11점)
local SHEETS = { { name = "보통 숫자", s = KIT.parts.dmg }, { name = "스킨 달빛", s = KIT.parts.dmg_moon } }
expect(KIT.parts.dmg.ch == 7 and KIT.parts.dmg_moon.ch == 11, "숫자판의 높이: 보통 7 · 달빛 11")
local rise = Lines.rise -- (client/lune/effects.luau가 숫자를 이 값으로 띄운다)

local function hero(class: string, skills)
	local h = Hero.new(1, class)
	h.level = 171
	h.skills = if class == "riven" then { rv_mark = 10, rv_mark2 = 10, rv_poison = 10, rv_clone = 10, rv_clone2 = 10 } else {}
	for id, lv in skills do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	h.dmgBoost = 50
	if Kit.firing(h) then
		Kit.toggle(h) -- 잔영 베기 같은 확률의 사출기는 끈다
	end
	if class == "riven" then
		Buffs.cast(h, "rv_clone", 0)
	end
	return h
end

-- 그 스킬을 한 번 쓴다(몬스터 xs = 영웅 앞 몇 점) → 화면에 뜨는 숫자들 { at, line, proc, i, own, mob = 몇째 몬스터, value }
local function cast(h, id: string, xs: { number }, hold: number?)
	local room, first = Caster.makeDry(X + xs[1], Y)
	local foes = { first }
	for k = 2, #xs do
		local m = table.clone(first)
		m.id, m.x, m.homeX = k, X + xs[k], X + xs[k]
		room.mobs[k] = m
		foes[k] = m
	end
	for _, m in foes do
		m.hp, m.maxHp = 1e12, 1e12
		m.poison = { [h.id] = 1e9 }
	end
	local which = {}
	for k, m in foes do
		which[m] = k
	end
	local c = Caster.new(room)
	c.dry = true
	local nums = {}
	local strike = room.strike
	room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local e = out and out.hits and out.hits[#out.hits]
		if e and which[mob] and e.mob == mob.id then
			local proc = e.proc
			local delay = if proc == "clone" and e.i == 1 then SHOW.clone1 elseif proc == "reson" then SHOW.reson else 0
			local parts = e.lines or { e.dmg }
			for line = 1, #parts do
				-- 첫 줄은 그 타의 그림이 닿는 순간(늦게 뜨는 타는 그만큼) · 둘째 줄부터 stagger초 사이로(hitLink.luau)
				table.insert(nums, { at = room.time + (if line == 1 then delay else (line - 1) * STAGGER), line = line, proc = proc, i = e.i, own = proc == nil, mob = which[mob], value = parts[line] })
			end
		end
		return dead, dealt
	end
	local function tick()
		room.time += SUB
		for _, m in foes do
			m.rend = 0
		end
		if room.laters then
			for k = #room.laters, 1, -1 do
				local job = room.laters[k]
				if room.time >= job.at then
					table.remove(room.laters, k)
					job.fn({ hits = {}, kills = {} })
				end
			end
		end
		c:sub(SUB)
	end
	c:dryCast(h, id, 0, tick, hold or 0.6)
	if id == "rv_smoke" then -- 월영 비수: 발밑에 꽂고 → 옮겨 갔다가 한 번 더 눌러 돌아오며 벤다(시험 272와 같다)
		h.x += 60
		c:dryCast(h, id, 0, tick)
	end
	local guard = 0
	while (#c.timers > 0 or #c.shots > 0 or (room.laters and #room.laters > 0)) and guard < 20 do
		tick()
		guard += SUB
	end
	table.sort(nums, function(a, b)
		return a.at < b.at
	end)
	return nums
end

-- 숫자 하나의 폭(ui/kit.luau Kit.dmgTake: 스킨의 앞 그림 + 숫자마다 adv + 1)
local function widthOf(value: number, s): number
	local digits = #tostring(math.max(0, math.floor(value + 0.5)))
	return (if s.mark then s.mark[3] + 1 else 0) + digits * s.adv + 1
end
-- 자리를 준다 — now: 지금의 셈(Lines.placeAt) · old: S775 전의 셈(타마다 머리 위 첫 자리에서 7점씩 · 분신은 적의 옆에 따로, 둘째 분신은 한 줄 + 1 아래)
--  → 첫 자리부터 다시 띄운 수
local function layout(nums, s, xs): number
	local rng = Random.new(5)
	local fulls = 0
	for k, n in nums do
		n.w, n.h = widthOf(n.value, s), s.ch
		local jx = X + xs[n.mob] + rng:NextNumber(-JITTER, JITTER)
		local live = {}
		for j = 1, k - 1 do
			local o = nums[j]
			if n.at - o.at < Lines.NUM.life then
				table.insert(live, { x = o.x, w = o.w, h = o.h, y = o.y, age = n.at - o.at })
			end
		end
		n.y, n.full, n.x = Lines.placeAt(live, jx, n.w, n.h, BASE, 1) -- (영웅이 왼쪽에서 친다 → 옆줄은 오른쪽부터)
		n.side = math.abs(n.x - jx) > 0.5
		fulls += if n.full then 1 else 0
		if n.proc == "clone" then
			n.ox, n.oy = jx + (n.w * 1.15 + 6), BASE + (if n.i == 1 then ROW + 1 else 0)
		else
			n.ox, n.oy = jx, BASE - ROW * (n.line - 1)
		end
	end
	return fulls
end
-- a · b가 가로로 겹치면, 둘 다 또렷한 동안 위의 숫자 아래 끝과 아래 숫자 위 끝 사이가 가장 좁을 때(음수 = 겹친 점) — 가로로 안 겹치면 nil
local function slack(a, b, xk: string, yk: string): number?
	if math.abs(a[xk] - b[xk]) >= (a.w + b.w) / 2 then
		return nil
	end
	local t0, t1 = math.max(a.at, b.at), math.min(a.at, b.at) + CLEAR
	if t1 < t0 then
		return nil
	end
	local best = math.huge
	local t = t0
	while t <= t1 + 1e-9 do
		local ta, tb = a[yk] - rise(t - a.at), b[yk] - rise(t - b.at)
		local upper, d = if ta <= tb then a else b, math.abs(ta - tb)
		best = math.min(best, d - upper.h)
		t += 0.005
	end
	return best
end
-- 따로 보이는 숫자의 수: 뜨는 순간, 또렷한 다른 숫자와 숫자 글자가 겹치면(테두리 1점씩만 닿는 것은 읽힌다) 가려진 것으로 센다
local function shown(list, xk: string, yk: string, only): number
	local seen = 0
	for k, n in list do
		if only == nil or only(n) then
			local alone = true
			for j = 1, k - 1 do
				local o = list[j]
				if n.at - o.at < CLEAR and math.abs(n[xk] - o[xk]) < (n.w + o.w) / 2 then
					local tn, to = n[yk], o[yk] - rise(n.at - o.at)
					local upper = if tn <= to then n else o
					if math.abs(tn - to) < upper.h - 2 then
						alone = false
						break
					end
				end
			end
			seen += if alone then 1 else 0
		end
	end
	return seen
end
-- 15줄 안 · 첫 자리부터 다시 띄운 것이 없으면 어느 두 숫자도 닿지 않는다 → 가장 좁을 때
local function check(name: string, nums, fulls: number): number
	local worst = math.huge
	for k, n in nums do
		expect(BASE - n.y <= Lines.R.max * ROW + 1e-6, name .. ": 15줄 높이 안: " .. (BASE - n.y))
		for j = 1, k - 1 do
			local g = slack(n, nums[j], "x", "y")
			if g then
				worst = math.min(worst, g)
				if fulls == 0 then
					expect(g >= -1e-6, ("%s: %d번째 숫자(%s %.2f초)와 %d번째(%s %.2f초)가 %.1f점 겹친다"):format(name, k, n.proc or "내 타", n.at, j, nums[j].proc or "내 타", nums[j].at, -g))
				end
			end
		end
	end
	return worst
end
local function maxOf(class: string, id: string): number?
	for _, t in CLASSES.classes[class].tiers do
		for _, s in t.skills do
			if s.id == id then
				return s.max
			end
		end
	end
	return nil
end
local function report(name: string, nums, s, xs, sheetName: string)
	local fulls = layout(nums, s, xs)
	local worst = check(name .. " · " .. sheetName, nums, fulls)
	local sides, left = 0, 0
	for _, n in nums do
		sides += if n.side then 1 else 0
		left = math.max(left, math.abs(n.x - (X + xs[n.mob])))
	end
	print(("  %s · %s: 숫자 %d개 — 따로 보이는 것 %d개(S775 전 %d개) · 옆줄에 %d개(가장 멀리 %d점) · 자리가 없어 겹친 것 %d개 · 가장 좁을 때 %s"):format(
		name, sheetName, #nums, shown(nums, "x", "y"), shown(nums, "ox", "oy"), sides, math.floor(left + 0.5), fulls, if worst == math.huge then "-" else ("%.1f점"):format(worst)))
	return fulls
end

-- ① 리븐의 공격 스킬마다(한 마리)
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
local ONE = { 14 }
for _, e in ATTACK do
	local id, name, max = e[1], e[2], e[3]
	local nums = cast(hero("riven", { [id] = max }), id, ONE)
	expect(#nums > 0, name .. ": 숫자가 뜬다")
	for _, sh in SHEETS do
		report(name, nums, sh.s, ONE, sh.name)
	end
end

-- ② 무영 섬: 스킬 창의 「N번」 = 내 숫자 N개가 다 따로 보인다(분신 · 표식의 숫자와도) · 분신의 첫 숫자는 그때 떠 있는 내 숫자들의 위
do
	local lv = maxOf("riven", "rv_phantom") or 0
	expect(lv > 0, "무영 섬이 있다")
	local text = SkillDamage.text("rv_phantom", lv)
	local want = tonumber(text and text:match("(%d+)번에 나눠")) or 0
	expect(want > 0, "무영 섬의 스킬 창에 「N번에 나눠」가 있다: " .. tostring(text))
	local nums = cast(hero("riven", { rv_phantom = lv }), "rv_phantom", ONE)
	for _, sh in SHEETS do
		layout(nums, sh.s, ONE)
		local mine = 0
		for _, n in nums do
			mine += if n.own then 1 else 0
		end
		eq(mine, want, "무영 섬: 내 숫자 = 스킬 창의 「" .. want .. "번」")
		local isOwn = function(n)
			return n.own
		end
		eq(shown(nums, "x", "y", isOwn), want, ("무영 섬 · %s: 내 숫자 %d개가 다 따로 보인다"):format(sh.name, want))
		print(("  무영 섬 · %s: 스킬 창 「%s」 — 내 숫자 %d개가 지금 %d개로 보인다 · S775 전 %d개"):format(sh.name, text, mine, shown(nums, "x", "y", isOwn), shown(nums, "ox", "oy", isOwn)))
		local first
		for _, n in nums do
			if n.proc == "clone" then
				first = n
				break
			end
		end
		expect(first ~= nil, "무영 섬: 분신의 숫자가 있다")
		if first then
			for _, o in nums do
				if o.own and not o.side and not first.side and o.at < first.at and first.at - o.at < CLEAR then -- (머리 위 줄이 차서 옆줄에 갔으면 보지 않는다 — 달빛 스킨처럼 큰 숫자)
					expect(first.y + first.h <= o.y - rise(first.at - o.at) + 1e-6, ("%s: 분신의 첫 숫자(%.2f초)는 떠 있는 내 숫자(%.2f초)의 위에"):format(sh.name, first.at, o.at))
				end
			end
		end
	end
end

-- ③ 사냥: 직업마다 사냥기(type = mob) — 모여 있는 다섯 마리 · 흩어진 다섯 마리
do
	local PACKS = { { name = "모인 다섯(4점 간격)", xs = { 14, 18, 22, 26, 30 } }, { name = "흩어진 다섯(25점 간격)", xs = { 14, 39, 64, 89, 114 } } }
	local tried = 0
	for class, def in CLASSES.classes do
		if def.tiers then
			for _, t in def.tiers do
				for _, s in t.skills do
					local c = COMBAT.cast[s.id]
					if s.type == "mob" and c and c.who == class and c.type ~= "move" then
						for _, pack in PACKS do
							local ok, nums = pcall(cast, hero(class, { [s.id] = s.max }), s.id, pack.xs)
							if ok and #nums > 0 then
								tried += 1
								local mobs = {}
								for _, n in nums do
									mobs[n.mob] = true
								end
								local hitN = 0
								for _ in mobs do
									hitN += 1
								end
								for _, sh in SHEETS do
									report(("%s %s · %s(맞은 몬스터 %d)"):format(class, s.name, pack.name, hitN), nums, sh.s, pack.xs, sh.name)
								end
							elseif not ok then
								print(("  %s %s · %s: 이 셈으로는 쓰지 못했다(%s)"):format(class, s.name, pack.name, tostring(nums)))
							end
						end
					end
				end
			end
		end
	end
	expect(tried >= 10, "사냥기를 여럿 재었다: " .. tried)
end
