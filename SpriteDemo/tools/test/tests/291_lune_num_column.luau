-- 피해 숫자의 차례 · 자리(2026-12-15 S776 — sim/lines.luau Lines.schedule · Lines.stack · client/lune/effects.luau Effects:queue · Effects:number(key) · client/lune/hitLink.luau)
--  사용자: "데미지가 사냥터에서 왜이렇게 더럽게나가 메이플처럼 깨끗하게나가야지 지금 보스도 마찬가지고 왜 따로나가
--   따로나갈거면 한번출력뒤에 타다다 , 타다다, 타다다 이런식으로나가던가 왜 한번에출력되는데 3개뜨고 띄워서 3개뜨고 이러는거야"
--  (앞: S775 "무영섬 … 왜 타수는 3이야" · "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야" · "일반몹 사냥할때는 아직도 겹겹이 나오잖아")
--  그 전(S775): 타마다 줄을 0.045초 사이로 따로 띄워, 0.05초 사이로 오는 무영 섬의 세 타의 줄이 서로 끼어 거의 같은 때에 3개씩 떴고,
--   자리는 화면의 모든 숫자를 피한 「가장 낮은 빈자리」라 차례가 뒤섞였고 옆줄로 흩어졌다 · 숫자마다 좌우 ±4점 흔들렸다.
--  보는 것: 서버가 보낸 타(분신 · 표식 · 독 · 공명 · 쓰러뜨린 뒤의 줄까지)를 화면이 하듯 다시 띄운다(hitLink: 타마다 Lines.schedule → 그 때 Lines.stack) —
--   보통 숫자(7점)와 가장 큰 스킨(달빛 11점)으로.
--   ① 한 적의 숫자는 하나씩: 붙은 두 숫자 사이 ≥ gap초 · 다른 타의 묶음 사이 ≥ gap + pause초(앞 줄이 lag초 넘게 밀렸을 때 빼고 — 센다)
--   ② 이어 쌓은 숫자는 늘 그 줄의 앞 숫자 바로 위(닿게) · 같은 x — 좌우로 흔들리지 않는다
--   ③ 어느 두 숫자도 둘 다 또렷한 동안 닿지 않는다
--   ④ 무영 섬: 사냥터 몬스터(한 번에 쓰러진다) 한 마리에 숫자 9개가 한 줄에 「타다다 · 타다다 · 타다다」
--   ⑤ 사냥: 직업마다 사냥기를 모인 다섯(4점 간격) · 흩어진 다섯(25점 간격)에 — 체력이 많은 것 · 한 번에 쓰러지는 것
--     (한 번에 숫자 80개 넘게 뜨는 것만 겹쳐도 된다 — 무영 섬 · 다섯 마리 · 달빛 스킨 85개: 다 따로 놓을 자리가 화면에 없다)
--   ⑥ 데미지 소리(2026-12-15 S779 — 사용자 "지금 데미지 한번에 띄우면서 소리가 너무 겹쳐서들려" · Lines.soundGate · hitLink): 숫자마다 소리를 청하면
--     한 순간(SOUND.gap초 안)에 하나만 나고 · 새 소리는 앞 소리를 끄므로 제 크기로 울리는 소리는 늘 하나(잦아드는 fade초의 앞 소리는 따로 센다) ·
--     마지막 숫자가 끝까지 내는 소리이면 마지막으로 난 소리도 끝까지 내는 소리다 · 그 전(숫자마다 소리)과 한꺼번에 울리던 수를 견준다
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
local C = Lines.COL
local CLEAR = Lines.NUM.life * Lines.NUM.fade
local OLD_STAGGER = Lines.R.stagger -- (그 전: 타마다 줄을 이 초 사이로)
-- 화면에서 숫자가 늦게 뜨는 타(kits/riven.luau procs): 둘째 분신 = CLONE.gap(0.08초) · 표식 공명 = 번개 뒤 0.06초
local SHOW = { clone1 = 0.08, reson = 0.06 }
-- 숫자판: 보통(3x5 · 테두리까지 7점) · 가장 큰 스킨(달빛 — 11점)
local SHEETS = { { name = "보통 숫자", s = KIT.parts.dmg }, { name = "스킨 달빛", s = KIT.parts.dmg_moon } }
expect(KIT.parts.dmg.ch == 7 and KIT.parts.dmg_moon.ch == 11, "숫자판의 높이: 보통 7 · 달빛 11")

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

-- 그 스킬을 한 번 쓴다(몬스터 xs = 영웅 앞 몇 점 · hp = 몬스터의 체력) → 서버가 보낸 타들 { at = 화면에 닿는 때, mob = 몇째 몬스터, e = 그 타의 칸(lines · more) }
local function cast(h, id: string, xs: { number }, hp: number, hold: number?)
	local room, first = Caster.makeDry(X + xs[1], Y)
	local foes = { first }
	for k = 2, #xs do
		local m = table.clone(first)
		m.id, m.x, m.homeX = k, X + xs[k], X + xs[k]
		room.mobs[k] = m
		foes[k] = m
	end
	for _, m in foes do
		m.hp, m.maxHp = hp, hp
		m.poison = { [h.id] = 1e9 }
	end
	local which = {}
	for k, m in foes do
		which[m] = k
	end
	local c = Caster.new(room)
	c.dry = true
	local hits = {}
	local strike = room.strike
	room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local e = out and out.hits and out.hits[#out.hits]
		if e and which[mob] and e.mob == mob.id then
			local proc = e.proc
			local delay = if proc == "clone" and e.i == 1 then SHOW.clone1 elseif proc == "reson" then SHOW.reson else 0
			table.insert(hits, { at = room.time + delay, mob = which[mob], e = e, n = #hits + 1 }) -- (e.more는 Caster:strike가 이 뒤에 붙인다 — 같은 칸이라 나중에 읽는다)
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
	table.sort(hits, function(a, b)
		return if a.at == b.at then a.n < b.n else a.at < b.at
	end)
	return hits
end

-- 숫자 하나의 폭(ui/kit.luau Kit.dmgTake: 스킨의 앞 그림 + 숫자마다 adv + 1)
local function widthOf(value: number, s): number
	local digits = #tostring(math.max(0, math.floor(value + 0.5)))
	return (if s.mark then s.mark[3] + 1 else 0) + digits * s.adv + 1
end

-- 화면이 하듯 띄운다 → 숫자들 { show = 뜨는 때, old = 그 전에 뜨던 때, mob, hit, line, per, own, x, y, w, h, cont = 이어 쌓았나 }
local function client(hits, s, xs)
	local qs, nums = {}, {}
	for hi, hit in hits do
		local e = hit.e
		local all = table.clone(e.lines or { e.dmg })
		local per = #all
		for _, d in e.more or {} do
			table.insert(all, d)
		end
		qs[hit.mob] = qs[hit.mob] or {}
		local times = Lines.schedule(qs[hit.mob], hit.at, #all, per)
		for i, t in times do
			table.insert(nums, { show = t, old = hit.at + (i - 1) * OLD_STAGGER, mob = hit.mob, hit = hi, line = i, per = per, own = e.proc == nil, value = all[i], whole = i == #all and e.proc ~= "clone" })
		end
	end
	table.sort(nums, function(a, b)
		if a.show ~= b.show then
			return a.show < b.show
		end
		return if a.hit ~= b.hit then a.hit < b.hit else a.line < b.line
	end)
	local cols, live = {}, {}
	for _, n in nums do
		for _, f in live do
			f.t = n.show - f.at
		end
		n.w, n.h = widthOf(n.value, s), s.ch
		local col = cols[n.mob]
		local prev = col and col.last
		local x, y, c2 = Lines.stack(cols, n.mob, X + xs[n.mob], n.w, n.h, BASE, 1, s.adv) -- (effects.luau: 숫자 한 자리쯤의 폭)
		n.x, n.y = x, y
		n.cont = prev ~= nil and c2.last == prev -- (이어 쌓았다 = 그 줄의 마지막이 그대로)
		if n.cont then
			n.prevTop = Lines.topOf(prev)
			n.prevX = prev.x
		end
		for _, o in live do -- (Lines.stack 4) · 5): 넘친 줄의 옛 숫자를 지웠다 — 이 숫자가 뜨는 때에 사라진다)
			if o.cut and not o.cutAt then
				o.cutAt = n.show
			end
		end
		local f = { y = y, t = 0, big = false, at = n.show, x = x }
		n.f = f
		Lines.push(c2, f, n.w, n.h)
		table.insert(live, f)
	end
	return nums
end

-- 둘 다 또렷한 동안 가장 좁을 때의 사이(음수 = 겹친 점) — 가로로 안 겹치면 nil
local function slack(a, b): number?
	if math.abs(a.x - b.x) >= (a.w + b.w) / 2 then
		return nil
	end
	local function till(n): number -- (또렷한 끝 — 지운 숫자는 지운 때 바로 앞까지)
		return if n.f and n.f.cutAt then n.f.cutAt - 1e-6 else n.show + CLEAR
	end
	local t0, t1 = math.max(a.show, b.show), math.min(till(a), till(b))
	if t1 < t0 then
		return nil
	end
	local best = math.huge
	local t = t0
	while t <= t1 + 1e-9 do
		local ta, tb = a.y - Lines.rise(t - a.show), b.y - Lines.rise(t - b.show)
		local upper = if ta <= tb then a else b
		best = math.min(best, math.abs(ta - tb) - upper.h)
		t += 0.005
	end
	return best
end

-- 재기: ① 차례 ② 한 줄 ③ 겹침
local function measure(name: string, nums)
	local byMob = {}
	for _, n in nums do
		byMob[n.mob] = byMob[n.mob] or {}
		table.insert(byMob[n.mob], n)
	end
	local fast, closeNew, closeOld, cols, mobs = 0, math.huge, math.huge, 0, 0
	for _, list in byMob do
		mobs += 1
		local olds = {}
		for k, n in list do
			table.insert(olds, n.old)
			if k > 1 then
				local p = list[k - 1]
				local d = n.show - p.show
				closeNew = math.min(closeNew, d)
				local want = C.gap + (if n.hit ~= p.hit or (n.line - 1) % n.per == 0 then C.pause else 0)
				if d < want - 1e-6 then
					fast += 1 -- (앞 줄이 밀려 빨리 띄운 것 — Lines.schedule의 lag)
					expect(d >= C.gap * 0.5 - 1e-6 or d < 1e-9, ("%s: 몬스터 %d의 숫자 사이가 gap의 반보다 좁다(%.3f초)"):format(name, n.mob, d))
				end
			end
			if not n.cont then
				cols += 1
			else
				expect(math.abs(n.x - n.prevX) < 1e-6, name .. ": 이어 쌓은 숫자는 앞 숫자와 같은 x")
				expect(math.abs(n.y + n.h - n.prevTop) < 1e-6, ("%s: 이어 쌓은 숫자는 앞 숫자의 바로 위(%.2f점 떨어짐)"):format(name, n.prevTop - (n.y + n.h)))
			end
		end
		table.sort(olds)
		for k = 2, #olds do
			closeOld = math.min(closeOld, olds[k] - olds[k - 1])
		end
	end
	local overlaps, worst = 0, math.huge
	for k, n in nums do
		for j = 1, k - 1 do
			local g = slack(n, nums[j])
			if g then
				worst = math.min(worst, g)
				if g < -1e-6 then
					overlaps += 1
				end
			end
		end
	end
	return { fast = fast, closeNew = closeNew, closeOld = closeOld, cols = cols, mobs = mobs, overlaps = overlaps, worst = worst }
end
local function line(name: string, sheet: string, nums, r): string
	return ("  %s · %s: 숫자 %d개 · 몬스터 %d · 줄 %d개 · 한 몬스터에서 가장 붙은 두 숫자 %s초(그 전 %s초) · 밀려 빨리 띄운 것 %d · 겹친 쌍 %d · 가장 좁을 때 %s"):format(
		name, sheet, #nums, r.mobs, r.cols,
		if r.closeNew == math.huge then "-" else ("%.3f"):format(r.closeNew), if r.closeOld == math.huge then "-" else ("%.3f"):format(r.closeOld),
		r.fast, r.overlaps, if r.worst == math.huge then "-" else ("%.1f점"):format(r.worst))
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

-- ① ~ ③ 리븐의 공격 스킬마다(한 마리 · 체력이 많다 = 보스)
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
	local hits = cast(hero("riven", { [id] = max }), id, ONE, 1e12)
	expect(#hits > 0, name .. ": 숫자가 뜬다")
	for _, sh in SHEETS do
		local nums = client(hits, sh.s, ONE)
		local r = measure(name .. " · " .. sh.name, nums)
		eq(r.overlaps, 0, ("%s · %s: 한 마리 위의 숫자끼리 겹치지 않는다(가장 좁을 때 %s)"):format(name, sh.name, tostring(r.worst)))
		print(line(name, sh.name, nums, r))
	end
end

-- ④ 무영 섬: 사냥터 몬스터(체력 1 — 첫 타에 쓰러진다) 한 마리 · 보스(쓰러지지 않는다)
do
	local lv = maxOf("riven", "rv_phantom") or 0
	local text = SkillDamage.text("rv_phantom", lv)
	local want = tonumber(text and text:match("(%d+)번에 나눠")) or 0
	expect(want == 9, "무영 섬의 스킬 창 「9번에 나눠」: " .. tostring(text))
	for _, sh in SHEETS do
		local nums = client(cast(hero("riven", { rv_phantom = lv }), "rv_phantom", ONE, 1), sh.s, ONE)
		eq(#nums, want, ("무영 섬 · 사냥터 몬스터 · %s: 숫자 = 스킬 창의 「%d번」"):format(sh.name, want))
		local gaps, inCol = {}, true
		for k = 2, #nums do
			table.insert(gaps, ("%.3f"):format(nums[k].show - nums[k - 1].show))
			inCol = inCol and nums[k].cont and nums[k].y < nums[k - 1].y
		end
		expect(inCol, ("무영 섬 · %s: 9개가 한 줄에 아래부터 차례로"):format(sh.name))
		-- 타다다 · 타다다 · 타다다: 묶음 안 = gap · 묶음 사이 = gap + pause
		for k = 2, #nums do
			local d = nums[k].show - nums[k - 1].show
			local boundary = (k - 1) % 3 == 0
			local w = if boundary then C.gap + C.pause else C.gap
			expect(math.abs(d - w) < 1e-6, ("무영 섬 · %s: %d번째 숫자의 사이(%s) %.3f초 = %.3f초"):format(sh.name, k, if boundary then "묶음 사이" else "묶음 안", d, w))
		end
		local r = measure("무영 섬 · 사냥터 · " .. sh.name, nums)
		eq(r.overlaps, 0, "무영 섬 · 사냥터 · " .. sh.name .. ": 겹치지 않는다")
		print(line("무영 섬 · 사냥터 몬스터 한 마리", sh.name, nums, r) .. " · 사이(초) " .. table.concat(gaps, " "))
	end
	local hits = cast(hero("riven", { rv_phantom = lv }), "rv_phantom", ONE, 1e12)
	for _, sh in SHEETS do
		local nums = client(hits, sh.s, ONE)
		local own, simult = 0, 0
		local olds = {}
		for _, n in nums do
			if n.own then
				own += 1
				table.insert(olds, n.old)
			end
		end
		-- 그 전: 같은 때(0.02초 안)에 붙어 뜨던 내 숫자 쌍
		table.sort(olds)
		for k = 2, #olds do
			simult += if olds[k] - olds[k - 1] < 0.02 then 1 else 0
		end
		eq(own, want, "무영 섬 · 보스: 내 숫자 = 9")
		local r = measure("무영 섬 · 보스 · " .. sh.name, nums)
		eq(r.overlaps, 0, "무영 섬 · 보스 · " .. sh.name .. ": 겹치지 않는다")
		print(line("무영 섬 · 보스(분신 · 표식까지)", sh.name, nums, r) .. (" · 그 전에 0.02초 안에 붙어 뜨던 내 숫자 쌍 %d"):format(simult))
	end
end

-- ⑤ 사냥: 직업마다 사냥기(type = mob) — 모인 다섯 · 흩어진 다섯 × 체력이 많은 것 · 한 번에 쓰러지는 것
do
	local PACKS = { { name = "모인 다섯(4점 간격)", xs = { 14, 18, 22, 26, 30 } }, { name = "흩어진 다섯(25점 간격)", xs = { 14, 39, 64, 89, 114 } } }
	local tried, total, bad, badList = 0, 0, 0, {}
	for class, def in CLASSES.classes do
		if def.tiers then
			for _, t in def.tiers do
				for _, s in t.skills do
					local c = COMBAT.cast[s.id]
					if s.type == "mob" and c and c.who == class and c.type ~= "move" then
						for _, pack in PACKS do
							for _, hp in { 1e12, 1 } do
								local ok, hits = pcall(cast, hero(class, { [s.id] = s.max }), s.id, pack.xs, hp)
								if ok and #hits > 0 then
									tried += 1
									for _, sh in SHEETS do
										local nums = client(hits, sh.s, pack.xs)
										local name = ("%s %s · %s · %s"):format(class, s.name, pack.name, if hp == 1 then "한 번에 쓰러짐" else "버팀")
										local r = measure(name .. " · " .. sh.name, nums)
										total += 1
										if r.overlaps > 0 then
											bad += 1
											table.insert(badList, ("%s · %s(숫자 %d개)"):format(name, sh.name, #nums))
											-- 겹쳐도 되는 것: 한 번에 숫자가 80개 넘게 뜨는 것뿐 — 다 따로 놓으려면 화면 너비(384점)보다 넓은 자리가 든다(무영 섬 · 모인 다섯 · 달빛 스킨 = 85개 · 마리마다 17개 x 11점)
											expect(#nums >= 80, ("사냥: %s · %s — 숫자 %d개인데 겹친다(쌍 %d · %.1f점)"):format(name, sh.name, #nums, r.overlaps, r.worst))
										end
										print(line(name, sh.name, nums, r))
									end
								elseif not ok then
									print(("  %s %s · %s: 이 셈으로는 쓰지 못했다(%s)"):format(class, s.name, pack.name, tostring(hits)))
								end
							end
						end
					end
				end
			end
		end
	end
	expect(tried >= 10, "사냥기를 여럿 재었다: " .. tried)
	print(("  ⑤ 사냥기 %d가지 x 숫자판 2 = %d번 중 숫자가 겹친 것 %d번%s"):format(tried, total, bad, if bad > 0 then " — " .. table.concat(badList, " · ") else ""))
end

-- ⑥ 데미지 소리: 사냥기마다 모인 다섯 · 흩어진 다섯 · 한 마리(버팀 · 한 번에 쓰러짐) — 내 숫자가 뜰 때마다 소리를 청한다(hitLink의 show)
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	local SHORT = MUSIC.sfx.damage.upto -- 짧은 소리의 길이(초 — 앞에서부터 upto까지만)
	local WHOLE = 0.685 -- 끝까지 내는 소리의 길이(공방 design/music.js의 damage sec)
	local S = Lines.SOUND
	-- 한꺼번에 울리는 소리의 가장 많은 수: sounds = { { at, len } } — 소리는 [at, at + len) 동안 울린다
	local function peak(sounds): number
		local edges = {}
		for _, s in sounds do
			table.insert(edges, { s.at, 1 })
			table.insert(edges, { s.at + s.len, -1 })
		end
		table.sort(edges, function(a, b)
			if a[1] ~= b[1] then
				return a[1] < b[1]
			end
			return a[2] < b[2] -- (같은 때면 끝나는 것 먼저)
		end)
		local n, most = 0, 0
		for _, e in edges do
			n += e[2]
			most = math.max(most, n)
		end
		return most
	end
	local PACKS = { { name = "모인 다섯", xs = { 14, 18, 22, 26, 30 } }, { name = "흩어진 다섯", xs = { 14, 39, 64, 89, 114 } }, { name = "한 마리", xs = { 14 } } }
	local tried, worstOld, worstNew, worstFade, worstName, asked, played = 0, 0, 0, 0, "", 0, 0
	local ids = {} -- (잰 기술)
	for class, def in CLASSES.classes do
		if def.tiers then
			for _, t in def.tiers do
				for _, s in t.skills do
					local c = COMBAT.cast[s.id]
					if (s.type == "mob" or s.type == "boss") and c and c.who == class and c.type ~= "move" then
						for _, pack in PACKS do
							for _, hp in { 1e12, 1 } do
								local ok, hits = pcall(cast, hero(class, { [s.id] = s.max }), s.id, pack.xs, hp)
								if ok and #hits > 0 then
									tried += 1
									ids[s.id] = true
									local nums = client(hits, KIT.parts.dmg, pack.xs)
									local old, new, fading, st, cur = {}, {}, {}, {}, nil
									local name = ("%s %s · %s · %s"):format(class, s.name, pack.name, if hp == 1 then "한 번에 쓰러짐" else "버팀")
									for _, n in nums do -- (nums는 뜨는 때의 차례 — 화면과 같다)
										asked += 1
										table.insert(old, { at = n.show, len = if n.whole then WHOLE else SHORT })
										if Lines.soundGate(st, n.show, n.whole) then
											played += 1
											if cur then
												expect(n.show - cur.at >= S.gap - 1e-9 or (n.whole and not cur.whole), name .. ": 소리 둘이 gap초 안에 났다")
												if n.show < cur.at + cur.len then -- (새 소리가 나면 앞 소리는 fade초 동안 잦아들며 꺼진다)
													table.insert(fading, { at = n.show, len = math.min(S.fade, cur.at + cur.len - n.show) })
												end
												cur.len = math.min(cur.len, n.show - cur.at)
											end
											cur = { at = n.show, len = if n.whole then WHOLE else SHORT, whole = n.whole }
											table.insert(new, cur)
										end
									end
									local last = nums[#nums]
									if last and last.whole then
										expect(cur ~= nil and cur.whole == true, name .. ": 마지막 숫자의 끝까지 내는 소리가 났다")
									end
									local po, pn = peak(old), peak(new)
									local all = table.clone(new)
									table.move(fading, 1, #fading, #all + 1, all)
									expect(pn <= 1, ("%s: 제 크기로 한꺼번에 울리는 소리 %d개(하나만)"):format(name, pn))
									if po > worstOld then
										worstOld, worstName = po, name
									end
									worstNew = math.max(worstNew, pn)
									worstFade = math.max(worstFade, peak(all))
								end
							end
						end
					end
				end
			end
		end
	end
	expect(tried >= 20, "소리를 잰 사냥기 · 보스기: " .. tried)
	local nIds = 0
	for _ in ids do
		nIds += 1
	end
	print(("  ⑥ 데미지 소리: 기술 %d가지 (사냥기 · 보스기) x 몬스터 셋 x 체력 둘 — 청한 소리 %d개 중 낸 것 %d개 · 한꺼번에 울리는 소리 가장 많을 때 그 전 %d개(%s) → 이제 %d개(잦아드는 %.2f초의 앞 소리까지 %d개)")
		:format(nIds, asked, played, worstOld, worstName, worstNew, S.fade, worstFade))
end

-- ⑦ 보스전(2026-12-16 S780 — 사용자 "왜 리븐 보스전하면 데미지 여기저기 뜨는거야?"): 리븐이 보스기 · 사냥기를 6초 동안 쉬지 않고 이어 쓴다(분신 · 표식 · 공명까지) —
--   한 적의 숫자는 늘 그 머리 위 가운데 한 줄(옆 줄로 가지 않는다) · 겹치지 않는다 · 넘쳐서 지운 숫자는 적어도 MIN_SEEN초는 보였다
--   (그 전: 4차 보스기 · 보통 숫자 144개 중 45개가 19점 옆 줄 · 달빛 스킨 83개가 좌우 42점까지)
do
	local function fight(h, ids, secs: number)
		local room, boss = Caster.makeDry(X + 14, Y)
		boss.hp, boss.maxHp = 1e12, 1e12
		boss.poison = { [h.id] = 1e9 }
		local c = Caster.new(room)
		c.dry = true
		local hits = {}
		local strike = room.strike
		room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
			local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
			local e = out and out.hits and out.hits[#out.hits]
			if e and mob == boss and e.mob == mob.id then
				local proc = e.proc
				local delay = if proc == "clone" and e.i == 1 then SHOW.clone1 elseif proc == "reson" then SHOW.reson else 0
				table.insert(hits, { at = room.time + delay, mob = 1, e = e, n = #hits + 1 })
			end
			return dead, dealt
		end
		local function tick()
			room.time += SUB
			boss.rend = 0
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
		local k, casts = 0, 0
		while room.time < secs do
			k = k % #ids + 1
			local ok = pcall(c.dryCast, c, h, ids[k], 0, tick, 0.6)
			casts += 1
			if not ok then
				tick()
			end
		end
		local guard = 0
		while (#c.timers > 0 or #c.shots > 0 or (room.laters and #room.laters > 0)) and guard < 5 do
			tick()
			guard += SUB
		end
		table.sort(hits, function(a, b)
			return if a.at == b.at then a.n < b.n else a.at < b.at
		end)
		return hits, casts
	end
	local MIN_SEEN = 0.2 -- (제가 정한 바닥 — 달빛 스킨 · 초당 24개에서 잰 가장 짧은 것 0.25초)
	local function report(name, h, ids)
		local hits, casts = fight(h, ids, 6)
		for _, sh in SHEETS do
			local nums = client(hits, sh.s, { 14 })
			local r = measure("보스전 " .. name .. " · " .. sh.name, nums)
			eq(r.overlaps, 0, ("보스전 %s · %s: 겹치지 않는다"):format(name, sh.name))
			local side, far, colsX, heads, cuts, seen = 0, 0, {}, 0, 0, math.huge
			for _, n in nums do
				local dx = n.x - (X + 14)
				if math.abs(dx) > 0.5 then
					side += 1
				end
				far = math.max(far, math.abs(dx))
				colsX[math.floor(dx + 0.5)] = true
				if not n.cont then
					heads += 1
				end
				if n.f.cutAt then
					cuts += 1
					seen = math.min(seen, n.f.cutAt - n.show)
				end
			end
			eq(side, 0, ("보스전 %s · %s: 숫자가 다 머리 위 가운데 한 줄에"):format(name, sh.name))
			if cuts > 0 then
				expect(seen >= MIN_SEEN, ("보스전 %s · %s: 지운 숫자도 %.2f초는 보였다(가장 짧게 %.2f초)"):format(name, sh.name, MIN_SEEN, seen))
			end
			local xs = {}
			for x in colsX do
				table.insert(xs, x)
			end
			table.sort(xs)
			print(("  ⑦ %s · %s: 6초 · 쓴 횟수 %d · 숫자 %d개(초당 %.1f) · 머리 위 가운데 밖 %d개 · 가장 먼 옆 %d점 · 줄을 새로 세운 것 %d번 · 줄의 x %s · 넘쳐서 지운 것 %d개(가장 짧게 %.2f초 보임)")
				:format(name, sh.name, casts, #nums, #nums / 6, side, far, heads, table.concat(xs, ","), cuts, if cuts > 0 then seen else 0))
		end
	end
	for _, id in { "rv_kill", "rv_flurry", "rv_cross", "rv_phantom" } do
		report(id, hero("riven", { [id] = 30, rv_kill = 30, rv_flurry = 20, rv_cross = 20, rv_phantom = 30 }), { id })
	end
	report("rv_kill + rv_flurry 번갈아", hero("riven", { rv_kill = 30, rv_flurry = 20 }), { "rv_kill", "rv_flurry" })
end
