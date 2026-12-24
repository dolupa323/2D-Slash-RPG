-- 「달의 계승자」 — 장비 추가 옵션 · 윤슬 조각(2026-11-07 — 공방 js/lune/design/items.js 4-1b EXTRA · 게임 shared/lune/sim/items.luau).
--  사용자: "모든 장비에 메이플스토리 추가옵션 같은 개념을 부여할거야 … 150제 장비는 3가지의 추가 옵션이 부여된다 장비 능력치 옆에 연두색으로 + 몇 이라고 뜨고 …
--   현재 우리 게임에 존재하는 모든 능력치들이 동등환 확률로 부여될수 있고 장비가 태어날때 완전한 랜덤으로 부여되는 능력치야 그리고 이 능력치를 재설정 할수있는 도구가 있는데"
--  가짜 환경은 추가 옵션을 끈다(mock.luau의 shared.LUNE_NOEXTRA) — 이 파일만 켠다.
shared.LUNE_NOEXTRA = false
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Market = req("ReplicatedStorage/shared/lune/sim/market")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local ItemInfo = req("ReplicatedStorage/shared/lune/ui/itemInfo")
local Odds = req("ReplicatedStorage/shared/lune/ui/odds")
local EX = Items.EXTRA
local K = #Items.exPool(nil) -- 무기가 아닌 장비에 나오는 종류(무기는 보스 공격 시 데미지까지 하나 더 — 2026-12-16 S784)

-- ① 줄 수: Lv.150 이상 3 · 70 이상 2 · 그 아래 1
eq(K, 14, "종류는 열네 가지(힘 · 민첩 · 지능 · 운 · 올스탯 · 공격력 · 방어력 · 최대 체력 · 크리티컬 확률 · 크리티컬 데미지 · 데미지 · 최종 데미지 · 받는 피해 감소 · 이동 속도)")
eq(#EX.pool, 15, "모두 열다섯 가지(보스 공격 시 데미지 = 무기에만 — S784)")
eq(#Items.exPool("weapon"), 15, "무기 = 열다섯 가지")
eq(Items.exCount(150), 3, "Lv.150 장비 = 3줄")
eq(Items.exCount(200), 3, "Lv.200 = 3줄")
eq(Items.exCount(149), 2, "Lv.149 = 2줄")
eq(Items.exCount(70), 2, "Lv.70 = 2줄")
eq(Items.exCount(69), 1, "Lv.69 = 1줄")
eq(Items.exCount(1), 1, "Lv.1 = 1줄")

-- ② 굴리기: 종류는 겹치지 않고 · 값은 그 범위 안 · 종류마다 같은 확률(n/k)
do
	local rng = Random.new(7)
	local seen, bad, n = {}, 0, 7000
	for _ = 1, n do
		local ex = Items.rollExtra(150, rng)
		local here = {}
		if #ex ~= 3 then
			bad += 1
		end
		for _, e in ex do
			local lo, hi = Items.exRange(e.k, 150)
			if here[e.k] or e.v < lo or e.v > hi or e.v ~= math.floor(e.v) then
				bad += 1
			end
			here[e.k] = true
			seen[e.k] = (seen[e.k] or 0) + 1
		end
	end
	eq(bad, 0, "7000번 굴려 줄 수 · 겹침 · 범위가 틀린 것")
	local want = n * 3 / K
	local worst = 0
	for _, p in Items.exPool(nil) do
		worst = math.max(worst, math.abs((seen[p.id] or 0) - want) / want)
	end
	expect(worst < 0.08, ("종류마다 같은 확률(가장 먼 것이 기대의 %.1f%% 차이 — 8%% 안)"):format(worst * 100))
	for _, p in EX.pool do
		local lo, hi = Items.exRange(p.id, 150)
		expect(lo >= 1 and hi >= lo, "범위 " .. p.id .. (" %d~%d"):format(lo, hi))
		local lo1 = Items.exRange(p.id, 1)
		expect(lo1 >= 1, "Lv.1에서도 적어도 1 " .. p.id)
	end
	local alo, ahi = Items.exRange("str", 150)
	eq(alo, math.floor(0.4 * N.armorStat(150) + 0.5), "힘 = 0.4 x 그 레벨 방어구 올스탯부터")
	eq(ahi, math.floor(N.armorStat(150) + 0.5), "힘 = 1.0 x 그 레벨 방어구 올스탯까지")
	local clo, chi = Items.exRange("crit", 150)
	eq(clo .. "~" .. chi, "1~3", "Lv.150 크리티컬 확률 1~3%")
end

-- ③ 태어날 때: 가방에 들어오면 붙는다 · 저장 → 불러오기에 그대로 · 옛 저장(9째가 없는 것)은 불러올 때 굴린다
local h = Hero.new(1, "axion")
h.level = 150
Hero.recalc(h)
for _, it in h.equip do
	eq(#(it.ex or {}), 1, "처음 받는 차림(Lv.1)에도 1줄 " .. it.slot)
end
local it = Items.make("weapon", 140, Items.NORMAL, "axion")
eq(it.ex, nil, "만들기만 하면 아직 없다(가방 · 장비 칸에 들어올 때 태어난다)")
Bag.add(h, it)
eq(#it.ex, 2, "Lv.140 무기 = 2줄")
do
	local saved = Bag.pack(h)
	local h2 = Hero.new(2, "axion")
	Bag.unpack(h2, saved)
	local same = true
	for i = 1, Bag.size(h2) do
		local a, b = h.gear[i], h2.gear[i]
		if (a == nil) ~= (b == nil) or (a and (#a.ex ~= #b.ex or a.ex[1].k ~= b.ex[1].k or a.ex[1].v ~= b.ex[1].v or a.ex[2].v ~= b.ex[2].v)) then
			same = false
		end
	end
	expect(same, "저장 → 불러오기: 추가 옵션이 그대로")
	-- 옛 저장(2026-11-07 전 — 9째가 없다)
	local old = { "weapon", 150, Items.NORMAL, 3, "axion", 0, 0 }
	saved.gear[1] = old
	local h3 = Hero.new(3, "axion")
	Bag.unpack(h3, saved)
	eq(#(h3.gear[1].ex or {}), 3, "옛 장비(9째 없음)는 불러올 때 3줄이 붙는다(Lv.150)")
	-- 망가진 9째(모르는 종류 · 겹침)도 다시 굴린다
	saved.gear[1] = { "weapon", 150, Items.NORMAL, 3, "axion", 0, 0, false, { "str", 5, "str", 7, "xx", 1 } }
	local h4 = Hero.new(4, "axion")
	Bag.unpack(h4, saved)
	expect(Items.exValid(h4.gear[1]), "꼴이 틀린 추가 옵션은 새로 굴린다")
end
do
	local row = Market.pack(it)
	eq(#row, 9, "경매장 장부: 9째 = 추가 옵션")
	local back = Market.unpack(row)
	eq(back.ex[1].k .. back.ex[1].v .. back.ex[2].k .. back.ex[2].v, it.ex[1].k .. it.ex[1].v .. it.ex[2].k .. it.ex[2].v, "경매장 장부 → 물건: 추가 옵션이 그대로(산 사람에게 같은 옵션)")
	local bare = Market.pack(Items.make("hat", 10, Items.NORMAL))
	eq(#bare, 7, "추가 옵션 · 이름표가 없는 장비의 줄은 7칸(빈 데가 없다)")
end

-- ④ 셈에 든다: 공격력 · 올스탯 · 방어력 = Items.sum · 힘(주스탯) = Hero.spec · 크리티컬 · 최종 데미지 = 패시브의 합 · 최대 체력 · 이동 속도 = 키트 · 데미지 = 버프의 배수
do
	local w = h.equip.weapon
	local function set(list)
		w.ex = list
	end
	set({})
	local base = Items.sum(Bag.worn(h))
	local sp0 = Hero.spec(h)
	local crit0, mul0 = Passives.crit(h, false)
	local run0 = Kit.move(h)
	local hp0 = Hero.maxHpOf(h)
	local dmg0 = Buffs.dmg(h)
	local fin0 = Passives.finalMul(h)
	local cut0 = Passives.cut(h, false)
	local pow0 = Hero.power(h)
	set({ { k = "atk", v = 10 }, { k = "all", v = 20 }, { k = "def", v = 30 } })
	local s1 = Items.sum(Bag.worn(h))
	eq(s1.atk - base.atk, 10, "추가 옵션 공격력 +10 → 공격력 합 +10")
	eq(s1.stat - base.stat, 20, "추가 옵션 올스탯 +20 → 올스탯 합 +20")
	eq(s1.def - base.def, 30, "추가 옵션 방어력 +30 → 방어력 합 +30")
	expect(Hero.power(h) > pow0, "공격력 · 올스탯이 붙으면 전투력이 오른다")
	set({ { k = "str", v = 50 }, { k = "dex", v = 7 } })
	local sp1 = Hero.spec(h)
	eq(sp1.stats.str - sp0.stats.str, 50, "추가 옵션 힘 +50 → 힘 +50")
	eq(sp1.stats.dex - sp0.stats.dex, 7, "추가 옵션 민첩 +7 → 민첩 +7")
	eq(sp1.main - sp0.main, 50, "액시온의 주스탯(힘)에 든다")
	eq(sp1.stats.int - sp0.stats.int, 0, "지능은 그대로")
	set({ { k = "crit", v = 3 }, { k = "critDmg", v = 5 }, { k = "final", v = 2 } })
	local crit1, mul1 = Passives.crit(h, false)
	eq(crit1 - crit0, 3, "크리티컬 확률 +3%")
	expect(math.abs((mul1 - mul0) - 0.05) < 1e-9, "크리티컬 데미지 +5%(배수 +0.05)")
	expect(math.abs(Passives.finalMul(h) - fin0 - 0.02) < 1e-9, "최종 데미지 +2%")
	set({ { k = "hp", v = 4 }, { k = "run", v = 3 }, { k = "dmg", v = 4 } })
	expect(math.abs(Kit.move(h) - run0 - 0.03) < 1e-9, "이동 속도 +3%")
	eq(Hero.maxHpOf(h), math.floor(hp0 * 1.04 + 0.5), "최대 체력 +4%")
	expect(math.abs(Buffs.dmg(h) / dmg0 - 1.04) < 1e-9, "데미지 +4%(피해의 버프 배수에)")
	expect(Hero.power(h) > pow0, "데미지 %도 전투력에 든다")
	set({ { k = "cut", v = 3 } })
	expect(math.abs(Passives.cut(h, false) / cut0 - 0.97) < 1e-9, "받는 피해 감소 3% → 받는 피해 x 0.97")
	w.broken = true
	expect(Kit.move(h) == run0 and Passives.cut(h, false) == cut0, "부서진 장비(흔적)의 추가 옵션은 쳐 주지 않는다")
	w.broken = false
	set({ { k = "str", v = 5 } })
end

-- ⑤ 윤슬 조각: 없으면 안 된다 · 있으면 하나를 쓰고 줄 수 그대로 새로 굴린다 · 낀 장비도
do
	local tool = EX.reroll.id
	local g = Items.goods(tool)
	expect(g ~= nil and g.tab == "use" and not g.bound, "윤슬 조각 = 소비 탭(2026-12-16 S787 — 전에는 기타) · 경매장에 올린다(2026-12-24 S855)")
	local res, why = Bag.reroll(h, it.id)
	eq(res, nil, "조각이 없으면 재설정하지 못한다")
	eq(why, EX.words.noTool, "까닭 = 「윤슬 조각이 없다」")
	Bag.give(h, tool, 3)
	local before = Items.packEx(it)
	local rng = Random.new(99)
	local changed = false
	for _ = 1, 3 do
		local ex = Bag.reroll(h, it.id, rng)
		expect(ex ~= nil and #ex == 2, "재설정: Lv.140 = 2줄 그대로")
		if table.concat(Items.packEx(it), ",") ~= table.concat(before, ",") then
			changed = true
		end
	end
	expect(changed, "세 번 굴리면 옵션이 바뀐다")
	eq(Bag.count(h, tool), 0, "한 번에 하나씩 쓴다(3개 → 0개)")
	Bag.give(h, tool, 1)
	local wid = h.equip.weapon.id
	expect(Bag.reroll(h, wid, rng) ~= nil, "낀 장비도 재설정된다")
	h.equip.weapon.broken = true
	Bag.give(h, tool, 1)
	local r2, why2 = Bag.reroll(h, wid, rng)
	expect(r2 == nil and why2 ~= nil, "부서진 흔적은 재설정하지 못한다")
	h.equip.weapon.broken = false
	eq(Bag.count(h, tool), 1, "못 했으면 조각이 줄지 않는다")
end

-- ⑥ 상세 판: 같은 종류 줄 끝의 연두 「+n」(4째 칸) · 그 밖은 아래에 연두 줄 · 확률 창의 글(줄마다 합 100%)
do
	local arm = Items.make("hat", 150, Items.NORMAL)
	arm.ex = { { k = "all", v = 21 }, { k = "crit", v = 2 }, { k = "dex", v = 40 } }
	local info = ItemInfo.gear(arm, { level = 150, class = "axion" }, nil, false)
	local statRow, critRow, dexRow
	for _, r in info.rows do
		if r[1] == Items.data.WORDS.stat then
			statRow = r
		elseif r[1] == "크리티컬 확률" then
			critRow = r
		elseif r[1] == "민첩" then
			dexRow = r
		end
	end
	expect(statRow and statRow[4] == "+21", "올스탯 줄 끝에 「+21」(연두 — 4째 칸)")
	expect(critRow and critRow[2] == "+2%" and critRow[3] == "extra", "크리티컬 확률은 아래 줄 「+2%」 연두")
	expect(dexRow and dexRow[2] == "+40" and dexRow[3] == "extra", "민첩은 아래 줄 「+40」 연두")
	local o = Odds.reroll(150)
	eq(#o.head, 5, "확률 창 머리 글: 줄 수 · 1~3째 줄 · 값")
	eq(#o.rows, K, "확률 창: 종류 열넷과 범위")
	local sum = 0
	for i = 1, 3 do
		local left = K - i + 1
		sum = left * tonumber(("%.4f"):format(100 / left))
		expect(math.abs(sum - 100) < 0.01, ("%d째 줄: %d가지 x %.4f%% = 100%%"):format(i, left, 100 / left))
	end
	expect(string.find(o.head[2], "7.1429", 1, true) ~= nil, "첫 줄 = 14가지 가운데 하나 — 각 7.1429%")
end

-- ⑨ 「장착하면 전투력 ±n」 = 실제로 바뀌는 전투력(2026-12-10 S708 — 사용자 "적용되지 않는 스펙도있고"):
--  그 전에는 크리티컬 확률 · 크리티컬 데미지 줄을 +0으로 · 데미지 %를 이미 가진 것에 곱해 많게 · 세트 효과는 빼고 적었다
do
	local cls = "riven"
	local hh = Hero.new(70801, cls)
	Hero.setLevel(hh, 150, Hero.jobAt(150))
	Hero.autoStat(hh)
	for _, s in Items.data.SLOTS do
		local e = Items.make(s.id, 140, Items.NORMAL, if s.id == "weapon" then cls else nil)
		e.ex = {}
		hh.equip[s.id] = e
	end
	hh.equip.eye = Items.makeUnique("archer_eye")
	hh.equip.shoulder = Items.makeUnique("vice_pauldron")
	hh.equip.ring = Items.makeUnique("lava_ring")
	for _, slot in { "eye", "shoulder", "ring" } do
		hh.equip[slot].ex = {}
	end
	hh.equip.ring.ex = { { k = "dmg", v = 20 }, { k = "crit", v = 3 } }
	Hero.recalc(hh)
	local P = Hero.power(hh)
	local view = Hero.specView(hh)
	local function check(slot: string, alt, label: string)
		local pre = ItemInfo.wearDiff(alt, hh.equip[slot], view, cls, hh.equip)
		local was = hh.equip[slot]
		hh.equip[slot] = alt
		local real = Hero.power(hh) - P
		hh.equip[slot] = was
		expect(math.abs(pre - real) <= 1 and real ~= 0, ("%s: 상세 %+d · 실제 %+d"):format(label, pre, real))
	end
	for _, ex in { { { k = "critDmg", v = 5 } }, { { k = "crit", v = 3 } }, { { k = "dmg", v = 4 } }, { { k = "final", v = 2 } }, { { k = "luk", v = 50 }, { k = "atk", v = 10 } } } do
		local alt = table.clone(hh.equip.weapon)
		alt.ex = ex
		check("weapon", alt, "무기의 추가 옵션 " .. ex[1].k)
	end
	local belt = Items.makeUnique("thief_belt")
	belt.ex = {}
	check("belt", belt, "보스 장신구 세트의 넷째(허리띠)")
	local d = ItemInfo.wearDiff(belt, hh.equip.belt, view, cls) -- (equip을 안 주면 세트의 몫은 빠진다 — 본보기 · 상점)
	expect(d < ItemInfo.wearDiff(belt, hh.equip.belt, view, cls, hh.equip), "세트의 몫이 더해진다")
end

-- ⑩ 보스 공격 시 데미지(2026-12-16 S784 사용자 "무기에만 보스공격시 데미지 뜨게하자 밸류 제일높게 그래서 보공+공격력+주스텟 띄우는게 최종으로")
do
	local blo, bhi = Items.exRange("boss", 150)
	eq(blo .. "~" .. bhi, "5~10", "Lv.150 보스 공격 시 데미지 5~10%")
	-- 레벨로 줄지 않는다(2026-12-16 S787c 사용자 "윤슬조각으로 수치조정할때 보스공격시 데미지 옵션은 수치자체가 높음으로써 밸류가 1등이어야하는거고")
	for _, st in { 1, 10, 50, 90, 140, 190 } do
		local lo, hi = Items.exRange("boss", st)
		eq(lo .. "~" .. hi, "5~10", ("Lv.%d 무기도 5~10%%(레벨로 줄지 않는다)"):format(st))
	end
	-- 그 전에 굴려진 낮은 값(예: Lv.50 무기의 2%)은 맞는 꼴 — 깎거나 다시 굴리지 않는다
	local old = Items.make("weapon", 50, 2, "axion")
	old.ex = { { k = "boss", v = 2 } }
	expect(Items.exValid(old), "옛 범위로 굴려진 보공 2% = 맞는 꼴(그대로 둔다)")
	-- 무기에만 나온다
	local rng = Random.new(11)
	local onWeapon, onOther, n = 0, 0, 6000
	for _ = 1, n do
		for _, e in Items.rollExtra(150, rng, "weapon") do
			if e.k == "boss" then
				onWeapon += 1
			end
		end
		for _, slot in { "hat", "suit", "ring", "belt" } do
			for _, e in Items.rollExtra(150, rng, slot) do
				if e.k == "boss" then
					onOther += 1
				end
			end
		end
	end
	eq(onOther, 0, "무기가 아닌 장비에는 나오지 않는다(6000번 x 네 부위)")
	local want = n * 3 / 15
	expect(math.abs(onWeapon - want) / want < 0.1, ("무기에는 15가지 가운데 하나로 나온다(%d번 — 기대 %d)"):format(onWeapon, want))
	-- 꼴 검사: 무기가 아닌 장비에 보공이 붙어 있으면 틀린 꼴 → 새로 굴린다
	local wpn = Items.make("weapon", 150, 2, "axion")
	wpn.ex = { { k = "boss", v = 10 }, { k = "atk", v = 15 }, { k = "int", v = 70 } }
	expect(Items.exValid(wpn), "무기의 보공 = 맞는 꼴")
	local arm = Items.make("suit", 150, 2)
	arm.ex = { { k = "boss", v = 10 }, { k = "atk", v = 15 }, { k = "int", v = 70 } }
	expect(not Items.exValid(arm), "갑옷의 보공 = 틀린 꼴")
	Items.ensureExtra(arm)
	local stillBoss = false
	for _, e in arm.ex do
		stillBoss = stillBoss or e.k == "boss"
	end
	expect(Items.exValid(arm) and not stillBoss, "틀린 꼴은 새로 굴린다(보공 없이)")
	-- 재설정도 부위대로
	local rr = Random.new(3)
	local bad = 0
	for _ = 1, 2000 do
		for _, e in Items.reroll(arm, rr) do
			if e.k == "boss" then
				bad += 1
			end
		end
	end
	eq(bad, 0, "갑옷을 재설정해도 보공은 나오지 않는다")
	-- 확률 창: 무기 = 15가지(각 6.6667%) · 다른 부위 = 14가지(각 7.1429%)
	local ow, oa = Odds.reroll(150, "weapon"), Odds.reroll(150, "suit")
	eq(#ow.rows, 15, "무기의 확률 창 = 15가지")
	eq(#oa.rows, 14, "갑옷의 확률 창 = 14가지")
	expect(string.find(ow.head[2], "6.6667", 1, true) ~= nil and string.find(ow.head[2], "15", 1, true) ~= nil, "무기 첫 줄 = 15가지 가운데 하나 — 각 6.6667%")
	expect(string.find(oa.head[2], "7.1429", 1, true) ~= nil, "갑옷 첫 줄 = 14가지 가운데 하나 — 각 7.1429%")
	-- 전투력: 보공 10% = 전투력 x 1.10 · 상세의 「장착하면 전투력」 = 실제 바뀌는 수
	local cls = "axion"
	local hb = Hero.new(70901, cls)
	Hero.setLevel(hb, 150, Hero.jobAt(150))
	Hero.autoStat(hb)
	for _, sl in Items.data.SLOTS do
		local e = Items.make(sl.id, 150, Items.NORMAL, if sl.id == "weapon" then cls else nil)
		e.ex = {}
		hb.equip[sl.id] = e
	end
	Hero.recalc(hb)
	local P0 = Hero.power(hb)
	local view = Hero.specView(hb)
	local alt = table.clone(hb.equip.weapon)
	alt.ex = { { k = "boss", v = 10 } }
	local pre = ItemInfo.wearDiff(alt, hb.equip.weapon, view, cls, hb.equip)
	hb.equip.weapon = alt
	local P1 = Hero.power(hb)
	expect(math.abs(P1 / P0 - 1.10) < 0.002, ("보공 10%% = 전투력 x 1.10(%d → %d)"):format(P0, P1))
	expect(math.abs(pre - (P1 - P0)) <= 1, ("상세의 「장착하면 전투력」 %+d = 실제 %+d"):format(pre, P1 - P0))
	-- 같은 자리의 가장 센 다른 줄보다 보공이 높다(사용자 "밸류 제일높게")
	local best, bestK = -math.huge, ""
	for _, p in Items.exPool("weapon") do
		if p.id ~= "boss" then
			local _, hi = Items.exRange(p.id, 150)
			local a2 = table.clone(alt)
			a2.ex = { { k = p.id, v = hi } }
			local d = ItemInfo.wearDiff(a2, alt, view, cls, hb.equip) -- (alt = 보공 10 → 그 줄의 가장 큰 값으로 바꾸면)
			if d > best then
				best, bestK = d, p.id
			end
		end
	end
	expect(best < 0, ("보공 +10%%보다 센 줄이 없다(가장 가까운 것 %s — 보공을 그것으로 바꾸면 %+d)"):format(bestK, best))
	-- 실제 피해: 보스를 칠 때 Room:bossMul에 x 1.10(다른 데미지 %가 없을 때) · 보스가 아니면 1 · 연무장의 인형에도 보공만
	local Room = req("ReplicatedStorage/shared/lune/sim/room")
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local boss, mob = { def = { boss = true } }, { def = {} }
	local field, dojo = { scene = {} }, { scene = { dojo = true } }
	hb.equip.weapon.ex = {}
	local m0 = Room.bossMul(field, hb, boss)
	hb.equip.weapon.ex = { { k = "boss", v = 10 } }
	local m1 = Room.bossMul(field, hb, boss)
	expect(math.abs(m1 / m0 - 1.10) < 1e-9, ("보스(다른 데미지 %% 없음): 보정 x 1.10(%.3f → %.3f)"):format(m0, m1))
	eq(Room.bossMul(field, hb, mob), 1, "보스가 아닌 졸개에게는 그대로")
	expect(math.abs(Room.bossMul(dojo, hb, mob) - 1.10) < 1e-9, "연무장의 인형에는 보공만 x 1.10")
	-- 메이플식(2026-12-16 S787 사용자 "메이플식으로바꾸고 … 데미지=보스 공격시 데미지 … 데미지는 사냥에서도 적용이되는거고 보스 공격시 데미지는 보스에서만"):
	--  보공은 데미지 %와 한 칸에 더한다 — 데미지 20% + 보공 10% = 보스에게 x 1.30(따로 곱하면 1.32) · 졸개에게 x 1.20
	hb.equip.hat.ex = { { k = "dmg", v = 20 } }
	local dmgMul = Buffs.dmg(hb)
	expect(math.abs(dmgMul - 1.20) < 1e-9, ("(준비) 데미지 20%% = x 1.20(%.3f)"):format(dmgMul))
	local onBoss = dmgMul * Room.bossMul(field, hb, boss) / m0 -- (m0 = 직업의 보스 보정 — 보공과 상관없는 몫)
	expect(math.abs(onBoss - 1.30) < 1e-9, ("보스에게: 데미지 20%% + 보공 10%% = x 1.30 — 한 칸에 더한다(%.4f)"):format(onBoss))
	expect(math.abs(dmgMul * Room.bossMul(field, hb, mob) - 1.20) < 1e-9, "졸개에게: 데미지 20%만 x 1.20(보공은 보스에서만)")
	expect(math.abs(dmgMul * Room.bossMul(dojo, hb, mob) - 1.30) < 1e-9, "연무장의 인형에게도 x 1.30")
	local Pd = Hero.power(hb)
	local withBoss = hb.equip.weapon
	local bare = table.clone(withBoss)
	bare.ex = {}
	hb.equip.weapon = bare
	local Pn = Hero.power(hb)
	local pre2 = ItemInfo.wearDiff(withBoss, bare, Hero.specView(hb), cls, hb.equip)
	expect(math.abs(Pd / Pn - 1.30 / 1.20) < 0.002, ("전투력도 한 칸에: 데미지 20%%일 때 보공 10%% = x 1.30/1.20(%d → %d)"):format(Pn, Pd))
	expect(math.abs(pre2 - (Pd - Pn)) <= 1, ("상세의 「장착하면 전투력」도 한 칸에 %+d = 실제 %+d"):format(pre2, Pd - Pn))
	hb.equip.weapon = withBoss
	hb.equip.hat.ex = {}
	hb.equip.weapon.ex = { { k = "boss", v = 10 } }
	hb.equip.weapon.broken = true
	expect(math.abs(Room.bossMul(field, hb, boss) - m0) < 1e-9, "부서진 무기의 보공은 쳐 주지 않는다")
	hb.equip.weapon.broken = nil
	-- 보스 피해는 모두 한 칸(2026-12-16 S787c 사용자 "보스피해는 다 동일개념인거야"):
	--  겨울 이벤트의 사냥 버프 「보스 피해 +5%」(hero.wnBoss = 1.05) + 무기 보공 10% + 데미지 20% = 보스에게 x 1.35(따로 곱하면 1.386) · 연무장의 인형에는 겨울 버프가 없다(전처럼)
	hb.equip.hat.ex = { { k = "dmg", v = 20 } }
	hb.wnBoss = 1.05
	local w = Buffs.dmg(hb) * Room.bossMul(field, hb, boss) / m0
	expect(math.abs(w - 1.35) < 1e-9, ("보스에게: 데미지 20%% + 보공 10%% + 겨울 5%% = x 1.35 — 한 칸에 더한다(%.4f)"):format(w))
	expect(math.abs(Buffs.dmg(hb) * Room.bossMul(dojo, hb, mob) - 1.30) < 1e-9, "연무장의 인형에게는 겨울 버프 없이 x 1.30")
	eq(Room.bossMul(field, hb, mob), 1, "졸개에게는 겨울 버프도 그대로(1)")
	hb.wnBoss = nil
	hb.equip.hat.ex = {}
end

-- ⑪ 보스 줄 = 어느 레벨의 무기에서도 전투력 1등(2026-12-16 S787c 사용자 "윤슬조각으로 수치조정할때 보스공격시 데미지 옵션은 수치자체가 높음으로써 밸류가 1등이어야하는거고")
--  가장 어려운 때로 잰다: 장비 13칸에 그 레벨의 데미지 % 가장 큰 값(모자 한 칸에 몰아서 — 전투력은 합만 본다) · 다섯 직업 모두 ·
--  보공의 낮은 값 > 다른 줄의 낮은 값 가운데 가장 센 것 · 보공의 높은 값 > 다른 줄의 높은 값 가운데 가장 센 것(전투력 — 상세의 「장착하면 전투력」과 같은 셈)
do
	local TOP = Items.data.STAGES[#Items.data.STAGES]
	local stages = table.clone(Items.data.STAGES)
	for _, s in { 150, 170, 180, 190 } do -- (보스 코인 무기의 레벨 — 방어구는 Lv.140까지)
		table.insert(stages, s)
	end
	for _, W in stages do
		local arm = math.min(W, TOP)
		for _, cls in { "riven", "salamander", "reaper", "axion", "mooni" } do
			local hb = Hero.new(70901, cls)
			local lv = math.clamp(W, 10, 200)
			Hero.setLevel(hb, lv, Hero.jobAt(lv))
			Hero.autoStat(hb)
			local D = 0
			for _, sl in Items.data.SLOTS do
				local st = if sl.id == "weapon" then W else arm
				local e = Items.make(sl.id, st, Items.NORMAL, if sl.id == "weapon" then cls else nil)
				e.ex = {}
				hb.equip[sl.id] = e
				local _, dh = Items.exRange("dmg", st)
				D += dh
			end
			Hero.recalc(hb)
			hb.equip.hat.ex = { { k = "dmg", v = D } }
			local view = Hero.specView(hb)
			local base = hb.equip.weapon
			local function gain(k, v)
				local a = table.clone(base)
				a.ex = { { k = k, v = v } }
				return ItemInfo.wearDiff(a, base, view, cls, hb.equip)
			end
			local blo, bhi = Items.exRange("boss", W)
			local bestLo, bestHi, kLo, kHi = -math.huge, -math.huge, "", ""
			for _, p in Items.exPool("weapon") do
				if p.id ~= "boss" then
					local lo, hi = Items.exRange(p.id, W)
					local gl, gh = gain(p.id, lo), gain(p.id, hi)
					if gl > bestLo then
						bestLo, kLo = gl, p.id
					end
					if gh > bestHi then
						bestHi, kHi = gh, p.id
					end
				end
			end
			local gl, gh = gain("boss", blo), gain("boss", bhi)
			expect(gl > bestLo, ("무기 Lv.%d %s(데미지 %d%%): 보공 낮은 값 %d%% 전투력 %+d > %s 낮은 값 %+d"):format(W, cls, D, blo, gl, kLo, bestLo))
			expect(gh > bestHi, ("무기 Lv.%d %s(데미지 %d%%): 보공 높은 값 %d%% 전투력 %+d > %s 높은 값 %+d"):format(W, cls, D, bhi, gh, kHi, bestHi))
		end
	end
end
shared.LUNE_NOEXTRA = true

-- 교환(2026-12-24 S855 사용자 "그리고 윤슬조각 교환가능이 되어야해"): 상점 · 보스에서 얻은 윤슬 조각은 경매장 · 1대1 교환에 올린다.
--  이벤트 · 쿠폰으로 받은 것(yunseul_nt)만 교환 불가 — 여러 계정에서 공짜로 받아 옮기지 못하게(경험치 쿠폰 bm_exp_nt와 같은 규칙). 재설정에는 둘 다 쓰이고 교환 불가부터 쓴다
do
	expect(Market.sellable({ item = "yunseul", n = 5 }) == true, "윤슬 조각은 경매장에 올라간다")
	local ok, why = Market.sellable({ item = "yunseul_nt", n = 5 })
	expect(ok == nil and why == Market.WHY.bound, "이벤트로 받은 윤슬 조각은 못 올린다")
	eq(Market.boardOf(Market.pack({ item = "yunseul", n = 5 })), "u", "소비 장부에")
	local h = Hero.new(9, "axion")
	Bag.give(h, "yunseul", 2)
	Bag.give(h, "yunseul_nt", 1)
	local it = Items.make("ring", 150, 1, "axion")
	Bag.add(h, it)
	expect(Bag.reroll(h, it.id) ~= nil, "재설정했다")
	expect(Bag.count(h, "yunseul_nt") == 0 and Bag.count(h, "yunseul") == 2, "교환 불가부터 쓴다")
	expect(Bag.reroll(h, it.id) ~= nil and Bag.count(h, "yunseul") == 1, "그다음 교환 가능한 것")
	expect(Bag.reroll(h, it.id) ~= nil and Bag.reroll(h, it.id) == nil, "다 쓰면 못 한다")
end
