-- 한 적 위의 피해 숫자 줄(2026-12-15 S775 — sim/lines.luau Lines.place · client/lune/hitLink.luau)
--  사용자: "무영섬 설명은 9번에 나눠 283%의 피해인데 왜 타수는 3이야" · "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야"
--  그 전: 타마다 첫 줄이 머리 위의 같은 자리에서 떠서, 0.05초 사이로 오는 무영 섬의 세 타(타마다 3줄)가 같은 세 자리에 포개져 숫자가 3개로 보였다.
--   분신의 숫자는 적의 옆에 따로 줄을 섰다(S733).
--  보는 것: ① 리븐의 공격 스킬마다(분신 둘 · 표식 · 독) 서버가 보낸 타의 시각 그대로 화면의 자리를 다시 셈 — 늘 15줄(105점) 안 ·
--     15줄이 차지 않는 스킬은 어느 두 숫자도 둘 다 또렷한 동안(흐린 색이 되기 전) 한 줄(7점)보다 가까워지지 않는다
--     (0.5초 안에 숫자가 15개를 넘는 스킬 — 그림자 난무 · 각성기 같은 것 — 은 15줄이 차서 첫 자리부터 다시 쌓는다: 따로 보이는 수 · 그 전의 수를 적는다)
--   ② 무영 섬: 스킬 창의 「9번」 = 내 숫자 9개가 다 따로 보인다(그 전의 셈으로는 3자리) ③ 분신의 숫자 = 그때 떠 있는 내 숫자들의 위에(쉐도우 파트너처럼)
--   ④ 난무를 2초 누르고 있기 · 다른 직업의 센 기술도 같은 셈
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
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
local LIFE, CLEAR, ROW, STAGGER = Lines.NUM.life, Lines.NUM.life * Lines.NUM.fade, Lines.R.rise, Lines.R.stagger
local H = ROW - 0.01 -- 숫자 하나의 높이(3x5 숫자 + 위아래 테두리 = 7점 = 줄 사이)
local DIGIT = 5 -- 숫자 글자의 높이(테두리끼리만 닿으면 읽힌다 — 그 전의 셈에서 「따로 보이는 자리」를 셀 때)
-- 화면에서 숫자가 늦게 뜨는 타(kits/riven.luau procs): 둘째 분신 = CLONE.gap(0.08초) · 표식 공명 = 번개 뒤 0.06초
local SHOW = { clone1 = 0.08, reson = 0.06 }

local function hero(class: string, skills, level: number?)
	local h = Hero.new(1, class)
	h.level = level or 171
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

-- 그 스킬을 한 번 쓴다 → 화면에 뜨는 숫자들 { at = 뜨는 초, line = 몇째 줄, proc, own = 내가 직접 친 줄인가 }(한 마리 — 붙어 있는 적)
local function cast(h, id: string, hold: number?)
	local room, foe = Caster.makeDry(X + 14, Y)
	foe.hp, foe.maxHp = 1e12, 1e12
	foe.poison = { [h.id] = 1e9 }
	local c = Caster.new(room)
	c.dry = true
	local nums = {}
	local strike = room.strike
	room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local e = out and out.hits and out.hits[#out.hits]
		if e and mob == foe and e.mob == mob.id then
			local proc = e.proc
			local delay = if proc == "clone" and e.i == 1 then SHOW.clone1 elseif proc == "reson" then SHOW.reson else 0
			local n = if e.lines then #e.lines else 1
			for line = 1, n do
				-- 첫 줄은 그 타의 그림이 닿는 순간(늦게 뜨는 타는 그만큼) · 둘째 줄부터 stagger초 사이로(hitLink.luau)
				table.insert(nums, { at = room.time + (if line == 1 then delay else (line - 1) * STAGGER), line = line, proc = proc, i = e.i, own = proc == nil })
			end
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

local rise = Lines.rise -- (client/lune/effects.luau가 숫자를 이 값으로 띄운다)
-- 숫자들에 높이를 준다 — 지금의 셈(Lines.place · full = 15줄이 차서 첫 자리부터 다시 띄운 것) · 그 전의 셈(타마다 머리 위 첫 자리부터 줄을 쌓았다 · 분신은 적의 옆에 따로 — 둘째 분신은 한 줄 + 1 아래)
local function place(nums): number
	local live, fulls = {}, 0
	for _, n in nums do
		n.off, n.full = Lines.place(live, n.at)
		fulls += if n.full then 1 else 0
		n.old = if n.proc == "clone" then (if n.i == 1 then ROW + 1 else 0) else ROW * (n.line - 1)
	end
	return fulls
end
-- a와 b가 둘 다 또렷한 동안 가장 가까웠던 높이 차
local function closest(a, b, key: string): number
	local t0, t1 = math.max(a.at, b.at), math.min(a.at, b.at) + CLEAR
	local best = math.huge
	local t = t0
	while t <= t1 do
		best = math.min(best, math.abs((a[key] + rise(t - a.at)) - (b[key] + rise(t - b.at))))
		t += 0.005
	end
	return best
end
-- 따로 보이는 숫자의 수: 뜨는 순간 또렷한 다른 숫자와 글자(5점)가 포개지면 가려진 것으로 센다
local function spots(list, key: string, skip): number
	local seen = 0
	for i, n in list do
		if not (skip and skip(n)) then
			local alone = true
			for j = 1, i - 1 do
				local o = list[j]
				if not (skip and skip(o)) and n.at - o.at < CLEAR and math.abs(n[key] - (o[key] + rise(n.at - o.at))) < DIGIT then
					alone = false
					break
				end
			end
			if alone then
				seen += 1
			end
		end
	end
	return seen
end
local function isClone(n)
	return n.proc == "clone"
end
local function notClone(n)
	return n.proc ~= "clone"
end
-- 그 전의 셈으로 따로 보이던 수: 가운데 줄 + 옆줄(분신)
local function before(nums): number
	return spots(nums, "old", isClone) + spots(nums, "old", notClone)
end
-- 15줄이 차지 않았으면(fulls = 0) 어느 두 숫자도 또렷한 동안 한 줄보다 가까워지지 않는다 · 늘 15줄 안 → 가장 가까웠던 차 · 가장 높이
local function check(name: string, nums, fulls: number): (number, number)
	local worst, top = math.huge, 0
	for i, n in nums do
		top = math.max(top, n.off)
		for j = 1, i - 1 do
			local o = nums[j]
			if n.at - o.at < CLEAR then
				local g = closest(n, o, "off")
				worst = math.min(worst, g)
				if fulls == 0 then
					expect(g >= H, ("%s: %d번째 숫자(%s %.2f초)와 %d번째(%s %.2f초)가 %.1f점까지 가까워진다"):format(name, i, n.proc or "내 타", n.at, j, o.proc or "내 타", o.at, g))
				end
			end
		end
	end
	expect(top <= Lines.R.max * ROW + 1e-6, name .. ": 15줄 높이 안: " .. top)
	return worst, top
end

-- ① 리븐의 공격 스킬마다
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
	local nums = cast(hero("riven", { [id] = max }), id)
	expect(#nums > 0, name .. ": 숫자가 뜬다")
	local fulls = place(nums)
	local own, clones = 0, 0
	for _, n in nums do
		own += if n.own then 1 else 0
		clones += if n.proc == "clone" then 1 else 0
	end
	expect(clones > 0, name .. ": 분신의 숫자가 있다")
	local worst, top = check(name, nums, fulls)
	print(("  %s: 숫자 %d개(내 타 %d · 분신 %d · 표식 · 공명 %d) — 따로 보이는 것 %d개(그 전 %d개) · 15줄이 차서 첫 자리부터 %d번 · 가장 가까울 때 %.1f점 · 가장 높이 %d점"):format(
		name, #nums, own, clones, #nums - own - clones, spots(nums, "off"), before(nums), fulls, worst, math.floor(top + 0.5)))
end

-- ② 무영 섬: 스킬 창의 「N번」 = 내 숫자 N개가 다 따로 보인다 ③ 분신의 숫자는 그때 떠 있는 내 숫자들의 위에
do
	local lv = 0
	for _, t in CLASSES.classes.riven.tiers do
		for _, sk in t.skills do
			if sk.id == "rv_phantom" then
				lv = sk.max
			end
		end
	end
	expect(lv > 0, "무영 섬이 있다")
	local text = SkillDamage.text("rv_phantom", lv)
	local want = tonumber(text and text:match("(%d+)번에 나눠")) or 0
	expect(want > 0, "무영 섬의 스킬 창에 「N번에 나눠」가 있다: " .. tostring(text))
	local nums = cast(hero("riven", { rv_phantom = lv }), "rv_phantom")
	place(nums)
	local mine = {}
	for _, n in nums do
		if n.own then
			table.insert(mine, n)
		end
	end
	eq(#mine, want, "무영 섬: 내 숫자 = 스킬 창의 「" .. want .. "번」")
	-- 내 숫자마다: 뜨는 순간 떠 있는 어느 숫자(분신 · 표식까지)와도 글자가 포개지지 않는다 · 내 숫자끼리는 또렷한 동안 내내 한 줄 넘게
	local shown = 0
	for _, n in mine do
		local alone = true
		for _, o in nums do
			if o ~= n and o.at <= n.at and n.at - o.at < CLEAR and math.abs(n.off - (o.off + rise(n.at - o.at))) < DIGIT then
				alone = false
			end
		end
		shown += if alone then 1 else 0
	end
	eq(shown, want, "무영 섬: 내 숫자 " .. want .. "개가 다 따로 보인다(분신 · 표식의 숫자와도)")
	for i = 1, #mine do
		for j = i + 1, #mine do
			expect(closest(mine[i], mine[j], "off") >= H, ("무영 섬: 내 숫자 %d번째와 %d번째가 또렷한 동안 한 줄 넘게 떨어져 있다"):format(i, j))
		end
	end
	local was = spots(mine, "old")
	expect(was < want, "그 전의 셈으로는 내 숫자가 포개졌다")
	print(("  무영 섬: 스킬 창 「%s」 — 내 숫자 %d개가 지금 %d개로 보인다 · 그 전 %d개"):format(text, #mine, shown, was))
	-- ③ 분신의 첫 숫자(내 숫자들이 아직 머리 위 첫 자리 가까이에 있을 때 온다)는 그 위에 쌓인다 — 옆줄이 아니라 같은 줄(쉐도우 파트너처럼).
	--  (그 뒤의 분신 숫자는 첫 자리가 비면 첫 자리부터 — 내 숫자들이 한 줄 넘게 올라간 뒤)
	local first
	for _, n in nums do
		if n.proc == "clone" then
			first = n
			break
		end
	end
	expect(first ~= nil, "무영 섬: 분신의 숫자가 있다")
	if first then
		for _, o in mine do
			if o.at < first.at and first.at - o.at < CLEAR then
				expect(first.off >= o.off + rise(first.at - o.at) + H, ("분신의 첫 숫자(%.2f초 · %.1f점)는 떠 있는 내 숫자(%.2f초)의 위에"):format(first.at, first.off, o.at))
			end
		end
	end
end

-- ④ 난무를 2초 누르고 있기 · 다른 직업의 센 기술(같은 셈을 모든 직업이 쓴다)
do
	local function sk(class: string, id: string): number?
		for _, t in CLASSES.classes[class].tiers do
			for _, s in t.skills do
				if s.id == id then
					return s.max
				end
			end
		end
		return nil
	end
	local more = { { "riven", "rv_flurry", "잔영 난무 2초 누르기", 2 } }
	for class, def in CLASSES.classes do
		if class ~= "riven" and def.tiers then
			-- 그 직업의 가장 높은 차수의 공격 스킬 하나(극딜기가 있으면 그것)
			local pick, pickName
			for _, t in def.tiers do
				for _, s in t.skills do
					local c = COMBAT.cast[s.id]
					if c and c.who == class and c.type ~= "move" and (pick == nil or s.type == "nuke") then
						pick, pickName = s.id, s.name
					end
				end
			end
			if pick then
				table.insert(more, { class, pick, pickName })
			end
		end
	end
	for _, e in more do
		local class, id, name, hold = e[1], e[2], e[3], e[4]
		local max = sk(class, id)
		if max then
			local ok, nums = pcall(cast, hero(class, { [id] = max }), id, hold)
			if ok and #nums > 0 then
				local fulls = place(nums)
				local worst, top = check(name, nums, fulls)
				print(("  %s(%s): 숫자 %d개 — 따로 %d개(그 전 %d개) · 첫 자리부터 다시 %d번 · 가장 가까울 때 %.1f점 · 가장 높이 %d점"):format(name, class, #nums, spots(nums, "off"), before(nums), fulls, worst, math.floor(top + 0.5)))
			else
				print(("  %s(%s): 이 셈으로는 쓰지 못했다(%s)"):format(name, class, if ok then "숫자 없음" else tostring(nums)))
			end
		end
	end
end
