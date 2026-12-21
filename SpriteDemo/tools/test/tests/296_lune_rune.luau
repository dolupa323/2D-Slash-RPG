-- 「달의 계승자」 — 룬(2026-12-16 S792). 사용자: "로스트아크 보석 시스템을 가져올거야 룬이라는 이름으로바꿀거고, 로스트아크처럼 ui도 장비들어가서 보석탭이있는식이야
--  거기에 끼는거거든 가방에서는 장비로 들어가고 더블클릭하면 장착되고, 옵션은 스킬퍼뎀+몇퍼센트 이런식인거고 그 옵션은 달돈을 가지고 돌릴수있는거야 랜덤으로 …
--  보스,사냥에서 낮은확률로 뜨는거고 교환가능해 합성해서 더 높은레벨의 보석으로만들수있고 전투력도 오르는 퍼뎀에따라 그 스킬이 어떤점유율을 가졌냐에따라 올라야하고"
--  보는 것: ① 수치(공방 design/gem.js — 점유율의 스킬은 룬을 낄 수 있는 그 직업의 스킬) ② 가방: 장비 탭에 들어가고 장비의 셈(장착 · 팔기 · 분해 · 강화 · 재설정)은 받지 않는다 · 정렬
--   ③ 끼기 · 빼기 · 바꿔 끼기 · 다른 직업의 룬 · 같은 스킬 둘이면 높은 것 하나 ④ 피해 배수(Room:gemMul — 표식 · 분신은 남긴 스킬로) ⑤ 전투력 = 점유율 x % ⑥ 합성 ⑦ 옵션 변경(달돈)
--   ⑧ 저장했다 읽기(가방 · 낀 칸 · 창고 · 잠금) ⑨ 경매장(올리기 · 장부 r_직업 · 분류) ⑩ 떨어지는 확률 ⑪ 화면: 가방 상세의 단추 · 장비 창 「룬」 탭
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
local Market = req("ReplicatedStorage/shared/lune/sim/market")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local GD = Gem.D

-- ① 수치
eq(Gem.MAX, 10, "룬의 가장 높은 레벨")
eq(Gem.SLOTS, 11, "룬 칸")
eq(#GD.pct, Gem.MAX, "레벨마다 피해 %")
eq(#GD.reroll, Gem.MAX, "레벨마다 옵션 변경 달돈")
for i = 2, Gem.MAX do
	expect(GD.pct[i] > GD.pct[i - 1] and GD.reroll[i] >= GD.reroll[i - 1], ("Lv.%d의 %% · 달돈이 아래 레벨보다 크다"):format(i))
end
for _, class in { "axion", "riven", "reaper", "mooni", "salamander" } do
	local list = Gem.skills(class)
	expect(#list >= 6, ("%s: 룬을 낄 수 있는 스킬 %d개"):format(class, #list))
	local per = GD.share[class]
	expect(per ~= nil and #per == 4, class .. ": 차수 넷의 점유율")
	for j, t in per or {} do
		local sum = 0
		for id, p in t do
			sum += p
			expect(Gem.fits(class, id), ("%s %d차 점유율의 %s = 룬을 낄 수 있는 그 직업의 스킬"):format(class, j, id))
		end
		expect(sum > 50 and sum <= 100.5, ("%s %d차 점유율의 합 %.1f"):format(class, j, sum))
	end
end

-- ② 가방
local h = Hero.new(1, "riven")
h.level, h.job = 150, 4
h.money = 0
local rng = Random.new(7)
local a = Gem.make("riven", "rv_kill", 1)
expect(Items.valid(a) and Items.isGem(a) and Gem.is(a), "룬의 꼴")
eq(Items.sellPrice(a), 0, "상점 값 0")
eq(Items.dismantle(a), 0, "분해 달가루 0")
expect(typeof(Items.name(a)) == "string" and string.find(Items.name(a), "Lv.1", 1, true) ~= nil, "이름 = 「Lv.1 룬」: " .. tostring(Items.name(a)))
local sa = Bag.add(h, a)
expect(sa ~= nil and h.gear[sa] == a and typeof(a.id) == "number", "가방의 장비 탭에 들어간다(번호가 붙는다)")
expect(not Bag.equip(h, a.id), "장비처럼 끼지 않는다")
expect(Bag.sell(h, "gear", sa) == nil and h.gear[sa] == a, "상점에 팔지 않는다")
expect(Bag.dismantle(h, a.id) == nil and h.gear[sa] == a, "분해하지 않는다")
expect(Bag.reroll(h, a.id, rng) == nil, "윤슬 조각의 옵션 재설정이 없다")
expect(Bag.enhance(h, a.id, rng) == nil, "강화하지 않는다")
local _, _, nDis = Bag.dismantleMany(h, { a.id })
expect((nDis or 0) == 0 and h.gear[sa] == a, "여러 개 분해에서 빠진다")
local hat = Items.make("hat", 20, 2)
Bag.add(h, hat)
local b2 = Gem.make("riven", "rv_double", 3)
Bag.add(h, b2)
expect(Bag.sort(h, "gear"), "룬과 장비가 섞여도 정렬된다")
local seen = {}
for i = 1, Bag.size(h) do
	if h.gear[i] then
		table.insert(seen, h.gear[i])
	end
end
expect(#seen == 3 and seen[1] == hat and Gem.is(seen[2]) and seen[2].lv == 3 and seen[3] == a, "정렬: 장비 먼저 · 룬은 뒤에(높은 레벨부터)")
local v = Bag.view(h)
expect(typeof(v.gems) == "table" and #v.gems == Gem.SLOTS and v.gemK == 1, "보낼 꼴: 룬 칸 11(빈 칸 false) · 룬 전투력 1")

-- ③ 끼기 · 빼기
local p0 = Hero.power(h)
local at = Bag.gemOn(h, a.id)
eq(at, 1, "빈 첫 칸에 낀다")
expect(h.gems[1] == a and Bag.find(h, a.id) == nil, "낀 룬은 가방에서 빠진다")
expect(h.gemFx and h.gemFx.rv_kill == GD.pct[1], "효과: 「rv_kill」 피해 +" .. GD.pct[1] .. "%")
local other = Gem.make("axion", "ax_wheel", 5)
Bag.add(h, other)
local okOther, whyOther = Bag.gemOn(h, other.id)
expect(okOther == nil and whyOther == Gem.W.notMine, "다른 직업의 룬은 끼지 않는다")
local big = Gem.make("riven", "rv_kill", 10)
Bag.add(h, big)
eq(Bag.gemOn(h, big.id), 2, "둘째 칸")
expect(h.gemFx.rv_kill == GD.pct[10], "같은 스킬 둘이면 높은 것 하나(Lv.10 = " .. GD.pct[10] .. "%)")
local vs = Gem.viewSlots(h)
expect(vs[1].on == false and vs[2].on == true, "화면: 낮은 것은 「적용 안 됨」")
-- ⑤ 전투력 = 점유율 x %
local k = Gem.powerK(h)
local want = 1 + GD.share.riven[4].rv_kill * GD.pct[10] / 10000
expect(math.abs(k - want) < 1e-9, ("룬 전투력 배수 %.4f = 1 + 점유율 %.1f x %d%% / 10000"):format(k, GD.share.riven[4].rv_kill, GD.pct[10]))
local p1 = Hero.power(h)
expect(math.abs(p1 / p0 - k) < 0.002, ("전투력이 그 배수만큼 오른다(%d → %d)"):format(p0, p1))
local sv = Hero.specView(h)
expect(math.abs(sv.gemK - k) < 1e-9, "능력치의 셈에도 같은 배수")
h.job = 1
expect(Gem.powerK(h) == 1, "1차의 점유율에 rv_kill이 없으면 오르지 않는다")
h.job = 4
-- ④ 피해 배수
expect(math.abs(Room.gemMul({ noteSkill = "rv_kill" }, h) - (1 + GD.pct[10] / 100)) < 1e-9, "그 스킬의 피해 x 1.4")
eq(Room.gemMul({ noteSkill = "rv_cross" }, h), 1, "다른 스킬은 그대로")
expect(math.abs(Room.gemMul({ noteSkill = "rv_mark", gemKey = "rv_kill" }, h) - 1.4) < 1e-9, "표식 · 분신 = 남긴 스킬의 룬으로")
eq(Room.gemMul({ noteSkill = "rv_kill" }, Hero.new(2, "riven")), 1, "룬이 없으면 1")
-- 바꿔 끼기 · 빼기
local c3 = Gem.make("riven", "rv_cross", 4)
local sc = Bag.add(h, c3)
eq(Bag.gemOn(h, c3.id, 1), 1, "찬 칸에 끼면 바꾼다")
expect(h.gems[1] == c3 and h.gear[sc] == a, "빠진 룬은 끼운 룬이 있던 가방 칸으로")
expect(Bag.gemOff(h, 2), "뺀다")
expect(h.gems[2] == false and Bag.find(h, big.id) == big and h.gemFx.rv_kill == nil, "가방으로 · 효과도 빠진다")
expect(not Bag.gemOff(h, 5), "빈 칸은 뺄 수 없다")
for i = 1, Gem.SLOTS do
	if not h.gems[i] then
		h.gems[i] = Gem.make("riven", "rv_step", 1)
	end
end
local full, whyFull = Bag.gemOn(h, big.id)
expect(full == nil and whyFull == Gem.W.full, "룬 칸이 다 찼으면 「" .. Gem.W.full .. "」")
for i = 2, Gem.SLOTS do
	h.gems[i] = false
end
Gem.refresh(h)

-- ⑥ 합성
local fives = {}
for i = 1, 4 do
	local g = Gem.make("riven", "rv_step", 5)
	Bag.add(h, g)
	fives[i] = g
end
fives[4].lock = true
local nBefore = 0
for _, it in h.gear do
	if it and Gem.is(it) and it.lv == 5 then
		nBefore += 1
	end
end
local fused, whyFuse = Bag.gemFuse(h, fives[1].id, rng)
expect(fused ~= nil and fused.lv == 6 and fused.who == "riven" and Gem.fits("riven", fused.g), "Lv.5 셋 → Lv.6 하나(내 직업의 스킬): " .. tostring(whyFuse))
local nAfter = 0
for _, it in h.gear do
	if it and Gem.is(it) and it.lv == 5 then
		nAfter += 1
	end
end
eq(nBefore - nAfter, GD.fuse, "같은 레벨 " .. GD.fuse .. "개가 쓰인다")
expect(Bag.find(h, fives[4].id) == fives[4], "잠근 룬은 쓰지 않는다")
local few, whyFew = Bag.gemFuse(h, fives[4].id, rng)
expect(few == nil and whyFew == Bag.LOCKED, "잠근 룬으로는 합성하지 않는다")
fives[4].lock = nil
local few2, whyFew2 = Bag.gemFuse(h, fives[4].id, rng)
expect(few2 == nil and typeof(whyFew2) == "string" and string.find(whyFew2, tostring(GD.fuse), 1, true) ~= nil, "모자라면 「같은 레벨의 룬이 3개」: " .. tostring(whyFew2))
local top = Gem.make("riven", "rv_step", Gem.MAX)
Bag.add(h, top)
local mx, whyMax = Bag.gemFuse(h, top.id, rng)
expect(mx == nil and whyMax == Gem.W.maxed, "가장 높은 레벨은 합성하지 않는다")

-- ⑥-2 합성 창의 합성 — 재료 셋을 고른다(2026-12-21 S820 사용자 "합성도 로스트아크 보석합성방식 … 그렇게 만들어야해" — Bag.gemFusePick)
do
	local hp = Hero.new(7, "riven")
	hp.level = 150
	local function give(lv, skill)
		local g = Gem.make("riven", skill or "rv_step", lv)
		Bag.add(hp, g)
		return g
	end
	local a, b, c, d = give(3), give(3, "rv_kill"), give(3, "rv_cross"), give(3)
	local other = give(4)
	local _, _, slotA = Bag.find(hp, a.id)
	local none, whyTwo = Bag.gemFusePick(hp, { a.id, b.id }, rng)
	expect(none == nil and string.find(whyTwo, tostring(GD.fuse), 1, true) ~= nil, "재료가 둘이면 안 된다: " .. tostring(whyTwo))
	local dup, whyDup = Bag.gemFusePick(hp, { a.id, a.id, b.id }, rng)
	expect(dup == nil and whyDup ~= nil, "같은 룬을 두 번 올리면 안 된다")
	local mix, whyMix = Bag.gemFusePick(hp, { a.id, b.id, other.id }, rng)
	expect(mix == nil and whyMix == Gem.W.fuseSame, "레벨이 다르면 「" .. Gem.W.fuseSame .. "」: " .. tostring(whyMix))
	c.lock = true
	local lk, whyLock = Bag.gemFusePick(hp, { a.id, b.id, c.id }, rng)
	expect(lk == nil and whyLock == Bag.LOCKED, "잠근 룬은 재료가 못 된다")
	c.lock = nil
	local gone, whyGone = Bag.gemFusePick(hp, { a.id, b.id, 99999 }, rng)
	expect(gone == nil and whyGone ~= nil, "가방에 없는 번호는 안 된다")
	local worn = give(3)
	expect(Bag.gemOn(hp, worn.id), "(준비) 룬 하나를 낀다")
	local wornPick = Bag.gemFusePick(hp, { a.id, b.id, worn.id }, rng)
	expect(wornPick == nil and Bag.find(hp, a.id) == a and Bag.find(hp, b.id) == b, "낀 룬은 재료가 못 된다 · 안 되면 아무것도 사라지지 않는다")
	local made, whyMade = Bag.gemFusePick(hp, { a.id, b.id, c.id }, rng)
	expect(made ~= nil and made.lv == 4 and made.who == "riven" and Gem.fits("riven", made.g), "고른 Lv.3 셋 → Lv.4 하나(내 직업의 스킬): " .. tostring(whyMade))
	expect(Bag.find(hp, a.id) == nil and Bag.find(hp, b.id) == nil and Bag.find(hp, c.id) == nil, "고른 셋이 사라진다")
	expect(Bag.find(hp, d.id) == d and Bag.find(hp, other.id) == other, "고르지 않은 룬은 그대로다")
	expect(hp.gear[slotA] == made, "새 룬은 첫 재료의 칸에")
	local top3 = { give(Gem.MAX), give(Gem.MAX), give(Gem.MAX) }
	local mx3, whyMx3 = Bag.gemFusePick(hp, { top3[1].id, top3[2].id, top3[3].id }, rng)
	expect(mx3 == nil and whyMx3 == Gem.W.maxed, "가장 높은 레벨 셋은 합성하지 않는다")
	expect(Bag.gemFusePick(hp, "x", rng) == nil and Bag.gemFusePick(hp, nil, rng) == nil, "꼴이 틀린 재료는 받지 않는다")
end

-- ⑥-3 일괄 합성(Bag.gemFuseAll — 로스트아크의 「합성 목표 레벨」): 잠그지 않은 룬을 낮은 레벨부터 셋씩 → 목표 레벨까지
do
	local hp = Hero.new(7, "riven")
	hp.level = 150
	local function give(lv)
		local g = Gem.make("riven", "rv_step", lv)
		Bag.add(hp, g)
		return g
	end
	local function count(lv)
		local n = 0
		for _, it in hp.gear do
			if it and Gem.is(it) and it.lv == lv then
				n += 1
			end
		end
		return n
	end
	for _ = 1, 10 do
		give(1) -- Lv.1 열(하나는 잠근다 → 아홉)
	end
	local keep = give(1)
	keep.lock = true
	local two = { give(2), give(2) } -- Lv.2 둘(+ Lv.1 아홉에서 셋 = 다섯 → Lv.3 하나 · Lv.2 둘 남음)
	local three = give(3)
	local four = give(4) -- 목표 레벨의 룬 · 그 위는 재료가 아니다
	local worn = give(1)
	expect(Bag.gemOn(hp, worn.id), "(준비) Lv.1 하나를 낀다")
	local bad, whyBad = Bag.gemFuseAll(hp, 1, rng)
	expect(bad == nil and whyBad ~= nil and Bag.gemFuseAll(hp, Gem.MAX + 1, rng) == nil and Bag.gemFuseAll(hp, 2.5, rng) == nil and Bag.gemFuseAll(hp, "3", rng) == nil, "목표 레벨은 2 ~ " .. Gem.MAX .. "의 정수")
	local out, whyAll = Bag.gemFuseAll(hp, 4, rng)
	-- Lv.1 열(잠근 하나 · 낀 하나 빼고) → 합성 3번 · 하나 남음 / Lv.2 = 2 + 3 = 5 → 1번 · 둘 남음 / Lv.3 = 1 + 1 = 2 → 0번
	expect(out ~= nil and out.n == 4 and out.to == 4, "일괄 합성 Lv.4까지: 합성 4번 — " .. tostring(out and out.n) .. " " .. tostring(whyAll))
	eq(count(1), 2, "Lv.1은 남은 하나 + 잠근 하나")
	eq(count(2), 2, "Lv.2는 둘 남는다")
	eq(count(3), 2, "Lv.3은 둘(있던 하나 + 만든 하나)")
	eq(count(4), 1, "목표 레벨의 룬은 그대로다")
	expect(Bag.find(hp, keep.id) == keep and Bag.find(hp, three.id) == three and Bag.find(hp, four.id) == four, "잠근 룬 · 모자란 레벨의 룬 · 목표 레벨의 룬은 그대로")
	expect(hp.gems[1] == worn and worn.lv == 1, "낀 룬은 쓰지 않는다")
	expect(Bag.find(hp, two[1].id) == two[1] and Bag.find(hp, two[2].id) == two[2], "같은 레벨은 가방의 앞쪽 칸부터 쓴다 — 뒤 칸의 Lv.2 둘이 남는다")
	local madeLv = {}
	for _, it in out.made do
		madeLv[it.lv] = (madeLv[it.lv] or 0) + 1
		expect(Gem.fits("riven", it.g) and Bag.find(hp, it.id) == it, "새 룬은 내 직업의 스킬 · 가방에 있다")
	end
	expect(madeLv[3] == 1 and #out.made == 1, "남은 새 룬 = Lv.3 하나(재료로 다시 쓰인 새 Lv.2 셋은 세지 않는다)")
	local again, whyAgain = Bag.gemFuseAll(hp, 4, rng)
	expect(again == nil and string.find(whyAgain, tostring(GD.fuse), 1, true) ~= nil, "더 합칠 것이 없으면 까닭: " .. tostring(whyAgain))
	-- Lv.1 스물일곱 → Lv.4 하나(합성 9 + 3 + 1 = 13번)
	local h27 = Hero.new(8, "riven")
	h27.level = 150
	h27.bagGrow = (h27.bagGrow or 0) + 1 -- (가방 한 번 늘림 — 27개가 들어가게)
	local added = 0
	for _ = 1, 27 do
		if Bag.add(h27, Gem.make("riven", "rv_step", 1)) then
			added += 1
		end
	end
	if added == 27 then
		local o27 = Bag.gemFuseAll(h27, 4, rng)
		local left = 0
		for _, it in h27.gear do
			if it and Gem.is(it) then
				left += 1
				eq(it.lv, 4, "Lv.1 스물일곱 → Lv.4")
			end
		end
		expect(o27 ~= nil and o27.n == 13 and left == 1 and #o27.made == 1, "Lv.1 스물일곱 → 합성 13번 · Lv.4 하나")
	else
		local o = Bag.gemFuseAll(h27, 3, rng)
		expect(o ~= nil and o.n == math.floor(added / 3) + math.floor(math.floor(added / 3) / 3), ("Lv.1 %d개 → Lv.3까지 합성 %d번"):format(added, o and o.n or -1))
	end
end

-- ⑦ 옵션 변경
local cost = Gem.rerollCost(big.lv)
eq(cost, GD.reroll[10], "Lv.10 옵션 변경 달돈")
h.money = cost - 1
local r0, whyMoney = Bag.gemReroll(h, big.id, rng)
expect(r0 == nil and whyMoney == Gem.W.noMoney and h.money == cost - 1, "달돈이 모자라면 바꾸지 않는다")
h.money = cost * 3
for _ = 1, 20 do
	local before = big.g
	local r1, _, paid = Bag.gemReroll(h, big.id, rng)
	expect(r1 == big and paid == cost and big.g ~= before and Gem.fits("riven", big.g) and big.lv == 10, "스킬이 다른 것으로(레벨 그대로)")
	h.money = cost * 3
end
local mine = Bag.gemReroll(h, other.id, rng)
expect(mine == other and other.who == "riven" and Gem.fits("riven", other.g), "다른 직업의 룬을 바꾸면 내 직업의 룬")
big.lock = true
expect(Bag.gemReroll(h, big.id, rng) == nil, "잠근 룬은 바꾸지 않는다")
big.lock = nil

-- ⑧ 저장했다 읽기
big.lock = true
local sIdx = nil
for i = 1, Bag.size(h) do
	if h.gear[i] == top then
		sIdx = i
	end
end
expect(Bag.storeIn(h, "gear", sIdx), "창고에 맡긴다")
local data = Hero.pack(h)
local h2 = Hero.unpack(1, data)
local function same(x, y)
	return x and y and x.slot == y.slot and x.lv == y.lv and x.g == y.g and x.who == y.who and x.lock == y.lock
end
expect(same(h2.gems[1], h.gems[1]) and h2.gems[2] == false, "낀 칸이 그대로")
local b2x = Bag.find(h2, big.id)
local any2 = false
for _, it in h2.gear do
	if it and same(it, big) then
		any2 = true
	end
end
expect(any2, "가방의 룬이 그대로(잠금도)")
local inStore = false
for _, it in h2.store.gear do
	if it and same(it, top) then
		inStore = true
	end
end
expect(inStore, "창고의 룬이 그대로")
expect(h2.gemFx ~= nil and h2.gemFx.rv_cross == h.gemFx.rv_cross, "읽으면 효과를 다시 셈한다")
local ids = {}
local dup = false
local function idOf(it)
	if it and it.id then
		if ids[it.id] then
			dup = true
		end
		ids[it.id] = true
	end
end
for _, it in h2.gear do
	idOf(it)
end
for _, it in h2.gems do
	idOf(it)
end
for _, it in h2.equip do
	idOf(it)
end
expect(not dup, "읽은 뒤 번호가 겹치지 않는다")
local _ = b2x
eq(Gem.unpackRow({ "gem", 99, 1, 0, "riven", 0, 0, "rv_kill" }), nil, "레벨이 틀린 줄은 버린다")
eq(Gem.unpackRow({ "gem", 3, 1, 0, "nobody", 0, 0, "rv_kill" }), nil, "없는 직업의 줄은 버린다")
expect(Gem.unpackRow({ "gem", 3, 1, 0, "riven", 0, 0, "gone_skill" }) ~= nil, "없어진 스킬의 룬도 잃지 않는다(효과만 없다)")

-- ⑧-2 묶기 스킬은 룬 대상이 아니다(2026-12-22 S836 사용자: "수정감옥 데미지 증가 룬에 뜨는데 수정감옥 쓸때 데미지 출력이 안되는데 … 룬에 들어가면 안되는건데 넣은거야?" — 네: 피해가 없는 스킬이다)
--  · 새로 나오지 않는다(떨어짐 · 옵션 변경) · 이미 가진 것(가방 · 창고 · 낀 것)은 들어올 때 그 직업의 다른 스킬의 룬으로(레벨 · 잠금 그대로) · 룬 상세에 「보스 피해 몫」 줄이 없다
do
	local CL = req("ReplicatedStorage/shared/lune/data/classes.generated")
	local binds = 0
	for class, c in CL.classes do
		for _, tier in c.tiers or {} do
			for _, sk in tier.skills or {} do
				if sk["type"] == "bind" then
					binds += 1
					expect(not Gem.fits(class, sk.id), ("%s의 묶기 스킬 %s는 룬 대상이 아니다"):format(class, sk.name))
					expect(Gem.skillName(sk.id) == sk.name, ("대상이 아니어도 이름은 나온다(%s) — 경매장에 남은 룬"):format(sk.name))
				end
			end
		end
	end
	expect(binds >= 2, "묶기 스킬(수정 감옥 · 저승 사슬)을 봤다")
	expect(not Gem.fits("mooni", "mn_prison") and not Gem.fits("reaper", "rp_chains"), "수정 감옥 · 저승 사슬은 룬 대상이 아니다")
	local rng = Random.new(7)
	for _ = 1, 400 do
		local g1, g2 = Gem.rollSkill(rng, "mooni"), Gem.rollSkill(rng, "reaper")
		expect(g1 ~= "mn_prison" and g2 ~= "rp_chains", "굴려도 나오지 않는다")
	end
	-- 이미 가진 것: 가방 둘(하나는 잠금) · 창고 하나 · 낀 것 하나 + 멀쩡한 룬 하나(그대로)
	local m = Hero.new(1, "mooni")
	m.level, m.job = 150, 4
	local okSkill = Gem.skills("mooni")[1]
	local a1, a2, a3, a4, keep = Gem.make("mooni", "mn_prison", 3), Gem.make("mooni", "mn_prison", 7), Gem.make("mooni", "mn_prison", 5), Gem.make("mooni", "mn_prison", 10), Gem.make("mooni", okSkill, 4)
	a2.lock = true
	local other = Gem.make("reaper", "rp_chains", 2) -- (다른 직업의 룬도 — 그 룬의 직업의 스킬로)
	for _, it in { a1, a2, a3, keep, other } do
		expect(Bag.add(m, it) ~= nil, "가방에 넣는다")
	end
	local at3 = nil
	for i = 1, Bag.size(m) do
		if m.gear[i] == a3 then
			at3 = i
		end
	end
	expect(Bag.storeIn(m, "gear", at3), "하나는 창고에")
	m.gems = m.gems or table.create(Gem.SLOTS, false)
	a4.id = m.nextItem
	m.nextItem += 1
	m.gems[2] = a4
	Gem.refresh(m)
	expect(m.gemFx == nil, "수정 감옥의 룬은 껴도 효과가 없다(대상이 아니다)")
	-- 저장했다 읽은 뒤(실제 길 — 캐릭터로 들어올 때 서버가 Gem.fixGone을 부른다)
	local m2 = Hero.unpack(1, Hero.pack(m))
	local before = { gear = 0, store = 0, gems = 0, lv = 0 }
	local function count(hh, into)
		for _, it in hh.gear do
			if Gem.is(it) then
				into.gear += 1
				into.lv += it.lv
			end
		end
		for _, it in hh.store.gear do
			if Gem.is(it) then
				into.store += 1
				into.lv += it.lv
			end
		end
		for _, it in hh.gems do
			if Gem.is(it) then
				into.gems += 1
				into.lv += it.lv
			end
		end
	end
	count(m2, before)
	eq(Gem.fixGone(m2), 5, "빠진 스킬의 룬 다섯(가방 셋 · 창고 하나 · 낀 것 하나)을 바꿨다")
	local after = { gear = 0, store = 0, gems = 0, lv = 0 }
	count(m2, after)
	expect(after.gear == before.gear and after.store == before.store and after.gems == before.gems and after.lv == before.lv, "룬의 수 · 레벨의 합은 그대로(가진 것이 줄지 않는다)")
	eq(after.gear + after.store + after.gems, 6, "룬 여섯 그대로")
	local locks, kept = 0, false
	local function check(it)
		if Gem.is(it) then
			expect(Gem.fits(it.who, it.g), ("바꾼 뒤: %s의 %s = 그 직업의 룬 대상 스킬"):format(it.who, tostring(it.g)))
			if it.lock then
				locks += 1
				eq(it.lv, 7, "잠근 룬은 잠긴 채 · 레벨 그대로")
			end
			if it.lv == 4 then
				kept = it.g == okSkill
			end
		end
	end
	for _, it in m2.gear do
		check(it)
	end
	for _, it in m2.store.gear do
		check(it)
	end
	for _, it in m2.gems do
		check(it)
	end
	eq(locks, 1, "잠금 하나 그대로")
	expect(kept, "멀쩡한 룬은 건드리지 않는다")
	expect(Gem.is(m2.gems[2]) and m2.gems[2].lv == 10 and m2.gemFx ~= nil and m2.gemFx[m2.gems[2].g] == Gem.pct(10), "낀 Lv.10 룬은 그 칸에 그대로 · 이제 효과가 있다")
	eq(Gem.fixGone(m2), 0, "다시 불러도 더 바꾸지 않는다")
	local m3 = Hero.unpack(1, Hero.pack(m))
	Gem.fixGone(m3)
	local function sig(hh)
		local t = {}
		for _, it in hh.gear do
			if Gem.is(it) then
				table.insert(t, it.g .. it.lv)
			end
		end
		for _, it in hh.gems do
			if Gem.is(it) then
				table.insert(t, it.g .. it.lv)
			end
		end
		return table.concat(t, ",")
	end
	eq(sig(m3), sig(m2), "같은 저장을 다시 읽으면 같은 스킬로 바뀐다(저장이 실패해 다시 읽어도 같다)")
	-- 룬 상세(가방 · 장비 창 · 경매장이 같이 쓴다): 「보스 피해 몫」 줄이 없다
	expect(GD.words.shareHead == nil, "「보스 피해 몫」 글이 설계에 없다")
end

-- ⑨ 경매장
big.lock = nil
local row = Market.pack(big)
local back = Market.unpack(row)
expect(same(back, big), "경매장의 꼴로 갔다 와도 그대로")
expect(Market.sellable(big), "경매장에 올린다(교환 가능)")
eq(Market.boardOf(row), "r_riven", "장부 = 그 직업의 룬")
expect(Market.isBoard("r_riven"), "r_riven 장부가 있다")
local hasCat = false
for _, c in Market.cats() do
	if c.id == "gem" then
		hasCat = true
	end
end
expect(hasCat, "경매장 분류에 「룬」")

-- ⑩ 떨어지는 확률(공방 design/gem.js drop)
do
	local r = Random.new(11)
	local n, lvOk = 0, true
	local N = 400000
	for _ = 1, N do
		local g = Gem.rollDrop(r, "riven", "mob")
		if g then
			n += 1
			lvOk = lvOk and g.lv >= 1 and g.lv <= #GD.drop.mob.lv and g.who == "riven"
		end
	end
	local rate = n / N * 100
	expect(math.abs(rate - GD.drop.mob.chance) < GD.drop.mob.chance * 0.35 and lvOk, ("사냥 졸개: %.4f%% (정한 것 %.2f%%)"):format(rate, GD.drop.mob.chance))
	-- 2026-12-21 S816 사용자 "사냥터에서는 1레벨 룬만 나오고, 스토리보스에서는 안뜨고, 노말에서는 안뜨고, 하드에서는 1레벨짜리 여러개 한 3~4개 뜨는거야 풀드랍기준"
	eq(#GD.drop.mob.lv, 1, "사냥터의 룬은 Lv.1만")
	eq(GD.drop.boss, nil, "스토리 보스의 룬 줄이 없다")
	eq(GD.drop.weekly.normal, nil, "주간 노말의 룬 줄이 없다")
	n = 0
	for _ = 1, 20000 do
		if Gem.rollDrop(r, "riven", "boss") or Gem.rollDrop(r, "riven", "boss", 1.75) then
			n += 1
		end
	end
	eq(n, 0, "스토리 보스는 룬을 떨어뜨리지 않는다")
	n = 0
	for _ = 1, 3000 do
		n += #Gem.rollWeekly(r, "riven", "normal") + #Gem.rollWeekly(r, "riven", "normal", 1.75)
	end
	eq(n, 0, "주간 노말의 상자에는 룬이 없다")
	-- 하드: 드롭 배율마다의 수(1 = 2개 · 1.25 = 2 ~ 3개 · 1.5 = 3개 · 1.75 = 3 ~ 4개 반반) · 모두 Lv.1 · 내 직업
	for _, case in { { 1, 2, 2 }, { 1.25, 2, 3 }, { 1.5, 3, 3 }, { 1.75, 3, 4 } } do
		local mul, lo, hi = case[1], case[2], case[3]
		local seenLo, seenHi, total, ok = 0, 0, 0, true
		local N2 = 4000
		for _ = 1, N2 do
			local list = Gem.rollWeekly(r, "riven", "hard", mul)
			total += #list
			if #list == lo then
				seenLo += 1
			end
			if #list == hi then
				seenHi += 1
			end
			ok = ok and #list >= lo and #list <= hi
			for _, g in list do
				ok = ok and g.lv == 1 and g.who == "riven" and Gem.valid(g)
			end
		end
		expect(ok and seenLo > 0 and seenHi > 0, ("주간 하드 x%.2f: %d ~ %d개 · 모두 Lv.1"):format(mul, lo, hi))
		expect(math.abs(total / N2 - GD.drop.weekly.hard.n * mul) < 0.05, ("주간 하드 x%.2f: 평균 %.3f개 (정한 것 %.2f)"):format(mul, total / N2, GD.drop.weekly.hard.n * mul))
	end
	eq(#Gem.rollWeekly(r, "nobody", "hard"), 0, "없는 직업은 상자에도 없다")
	eq(Gem.rollDrop(r, "nobody", "mob"), nil, "없는 직업은 없다")
end

-- ⑪ 화면(가방 상세 · 장비 창 「룬」 탭 — 293과 같은 가짜 화면)
do
	local WORDS = req("ReplicatedStorage/shared/lune/data/ui.generated").words
	local GW = Gem.W
	local cells, madeTabs, shown, texts = {}, {}, {}, {}
	local function frame(name)
		local f = { Name = name, Visible = true, children = {}, AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(100, 100), BackgroundColor3 = Color3.new(0, 0, 0), destroyed = false }
		function f:Destroy()
			f.destroyed = true
		end
		function f:SetAttribute() end
		return f
	end
	local anyColor = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end })
	local function sig()
		local s = { fns = {} }
		function s:Connect(fn)
			table.insert(self.fns, fn)
			return { Disconnect = function() end }
		end
		function s:Fire(...)
			for _, f in table.clone(self.fns) do
				f(...)
			end
		end
		return s
	end
	SERVICE("UserInputService", { InputBegan = sig(), InputChanged = sig(), GetLastInputType = function() return Enum.UserInputType.MouseMovement end, GetMouseLocation = function() return Vector2.new(0, 0) end })
	MOCK("Client/lune/stage", { ratio = 2.5, uiScale = 2, ui = frame("StageUi"), uiH = 432 })
	local madeParts = {}
	MOCK("Client/lune/ui/ui", {
		COLOR = anyColor,
		M = { small = 10, body = 12, button = 24, pic = 18 },
		measure = function(s) return #s * 4 end,
		box = function() return frame("Box") end,
		group = function(parent, _, _, _, _, name)
			local g = frame(name or "Group")
			g.parent = parent
			return g
		end,
		worldIcon = function() return frame("Icon") end,
		part = function(parent, name, x, y, w, h)
			local f = frame(name)
			f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
			table.insert(madeParts, f)
			return f
		end,
		tab = function(_, name, _, _, fn)
			local t = { width = 40, click = fn, name = name, frame = frame("Tab"), on = false }
			function t.setOn(_, on)
				t.on = on
			end
			table.insert(madeTabs, t)
			return t
		end,
		text = function(parent, value)
			local t = { frame = frame("Text"), parent = parent, value = value, shown = true }
			function t.set(_, s)
				t.value = s
			end
			function t.move() end
			function t.show(_, on)
				t.shown = on
			end
			function t.color() end
			function t.size() return 10, 10 end
			function t.limit() end
			table.insert(texts, t)
			return t
		end,
		button = function(_, label, _, _, _, fn)
			local b = { frame = frame("Button"), label = label, click = fn }
			function b.setEnabled() end
			function b.setText() end
			return b
		end,
		scroll = function(_, _, _, _, hh, contentH, barW)
			local s = frame("Scroll")
			s.CanvasSize = UDim2.fromOffset(0, contentH)
			s.CanvasPosition = Vector2.new(0, 0)
			s.ScrollingEnabled = contentH > hh
			s.ScrollBarThickness = barW
			return s
		end,
		line = function() return frame("Line") end,
		smallIcon = function() return frame("Icon") end,
	})
	MOCK("Client/lune/ui/itemCell", {
		size = function() return 40 end,
		icon = function() return "x" end,
		color = function() return Color3.fromRGB(1, 2, 3) end,
		at = function() return nil end,
		over = function() return true end,
		new = function(parent, x, y, onClick)
			local c = { frame = frame("Cell"), parent = parent, x = x, y = y, onClick = onClick }
			c.hit = { InputBegan = { Connect = function(_, fn) c.began = fn end }, MouseEnter = { Connect = function(_, fn) c.enter = fn end }, MouseLeave = { Connect = function(_, fn) c.leave = fn end }, MouseButton2Click = { Connect = function(_, fn) c.right = fn end } }
			function c.set(_, item, o)
				c.item, c.o = item, o
			end
			table.insert(cells, c)
			return c
		end,
		socket = function(parent, x, y, onClick, ratio, big)
			local c = { frame = frame("Socket"), parent = parent, x = x, y = y, onClick = onClick, socket = true, ratio = ratio, big = big == true }
			c.hit = { InputBegan = { Connect = function(_, fn) c.began = fn end }, MouseEnter = { Connect = function(_, fn) c.enter = fn end }, MouseLeave = { Connect = function(_, fn) c.leave = fn end }, MouseButton2Click = { Connect = function(_, fn) c.right = fn end } }
			function c.set(_, item, o)
				c.item, c.o = item, o
			end
			table.insert(cells, c)
			return c
		end,
	})
	MOCK("Client/lune/ui/itemDetail", { show = function(_, spec) shown.spec = spec end, hide = function() shown.spec = nil end, pinned = function() return nil end, ask = function() return { text = "", yes = {}, no = {} } end })
	local opened = {}
	MOCK("Client/lune/ui/windows", { refresh = function() end, open = function(id, arg) table.insert(opened, { id, arg }) end })
	MOCK("Client/lune/ui/countBox", { open = function() return true end, hide = function() end, isOpen = function() return false end })
	local BagWindow = req("Client/lune/ui/bagWindow")
	local EquipWindow = req("Client/lune/ui/equipWindow")
	local function btn(label)
		for _, b in (shown.spec and shown.spec.buttons) or {} do
			if b.text == label then
				return b
			end
		end
		return nil
	end

	local r1 = Gem.view(Gem.make("riven", "rv_kill", 4))
	r1.id = 31
	local r2 = Gem.view(Gem.make("riven", "rv_cross", 4))
	r2.id = 32
	local r3 = Gem.view(Gem.make("riven", "rv_step", 4))
	r3.id = 33
	local hatV = { id = 7, slot = "hat", stage = 1, q = 2, star = 0 }
	local wornGem = Gem.view(Gem.make("riven", "rv_kill", 7))
	wornGem.id, wornGem.on = 40, true
	local lowGem = Gem.view(Gem.make("riven", "rv_kill", 2))
	lowGem.id, lowGem.on = 41, false
	local gems = table.create(Gem.SLOTS, false)
	gems[1], gems[3] = wornGem, lowGem
	local bag = { size = 24, gear = { r1, hatV, r2, r3 }, use = {}, etc = {}, equip = {}, store = { gear = {}, use = {}, etc = {} }, storeSize = 24, growCost = false, dust = 0, essence = 0, gems = gems, gemK = 1.0321 }
	local me = { level = 150, money = GD.reroll[4] * 2, class = "riven" }
	local sends = {}
	local ui = {}
	local ctx = {
		ui = ui,
		bag = function() return bag end,
		me = function() return me end,
		send = function(...) table.insert(sends, { ... }) end,
		quick = { dragging = function() return false end, press = function() end, pick = function() end },
	}
	local w, hh = BagWindow.size()
	local view = BagWindow.build(frame("Body"), ctx, w, hh)
	view.refresh()
	eq(cells[1].item, r1, "(준비) 가방의 장비 탭 첫 칸 = 룬")
	cells[1].onClick(r1)
	view.refresh()
	local names = {}
	for _, b in (shown.spec and shown.spec.buttons) or {} do
		table.insert(names, b.text)
	end
	local list = table.concat(names, " · ")
	expect(btn(GW.equip) and btn(GW.equip).main == true and btn(GW.fuse) and btn(GW.reroll) and btn(WORDS.discard) and btn(WORDS.lock), "룬의 상세 단추 = 장착 · 합성 · 옵션 변경 · 버리기 · 잠금: " .. list)
	expect(btn(WORDS.dismantle) == nil and btn(WORDS.sell) == nil, "분해 · 팔기 단추가 없다: " .. list)
	expect(btn(GW.fuse).off ~= true, "합성 단추가 켜져 있다")
	btn(GW.reroll).onClick()
	view.refresh()
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	expect(shown.spec.ask and string.find(shown.spec.ask.text, Format.comma(GD.reroll[4]), 1, true) ~= nil and shown.spec.ask.yes.text == GW.reroll, "옵션 변경은 한 번 묻는다(달돈 " .. Format.comma(GD.reroll[4]) .. ")")
	shown.spec.ask.yes.onClick()
	expect(#sends == 1 and sends[1][1] == "Item" and sends[1][2] == "gemReroll" and sends[1][3] == 31, "묻고 「옵션 변경」 → 서버 gemReroll")
	view.refresh()
	btn(GW.fuse).onClick()
	view.refresh()
	expect(#sends == 1 and #opened == 1 and opened[1][1] == "gemfuse" and opened[1][2] == 31 and (shown.spec == nil or shown.spec.ask == nil), "「합성」 → 룬 합성 창이 그 룬으로 열린다(묻지 않는다 · 서버에 보내지 않는다 — S820)")
	view.refresh()
	btn(GW.equip).onClick()
	expect(#sends == 2 and sends[2][2] == "gemOn" and sends[2][3] == 31, "「장착」 → 서버 gemOn")
	-- 두 번 누르기 = 장착
	view.refresh()
	cells[3].onClick(r2)
	cells[3].onClick(r2)
	expect(#sends == 3 and sends[3][2] == "gemOn" and sends[3][3] == 32, "가방에서 룬을 두 번 누르면 낀다")
	-- 같은 레벨이 모자라도 합성 단추는 켜져 있다(창이 열린다 — 까닭은 창에서 본다 · S820)
	bag.gear = { r1, hatV }
	view.refresh()
	cells[1].onClick(r1)
	view.refresh()
	expect(btn(GW.fuse) and btn(GW.fuse).off ~= true, "같은 레벨이 모자라도 합성 단추는 켜져 있다")
	view.destroy()

	-- 룬 합성 창(2026-12-21 S820 — client/lune/ui/gemFuseWindow.luau): 재료 칸 셋 · 결과 칸 · 가방의 룬 목록 · 일괄 합성의 레벨 단추
	do
		local Fuse = req("Client/lune/ui/gemFuseWindow")
		local Format = req("ReplicatedStorage/shared/lune/ui/format")
		local L = req("ReplicatedStorage/shared/lune/data/ui.generated").layout.gemFuse
		expect(L ~= nil and L.lvFrom == 2 and L.lvTo == 9, "공방의 치수 — 일괄 합성 단추 Lv.2 ~ Lv.9")
		eq(Fuse.title(31), GW.fuseTitle, "창의 제목")
		local function rune(id, lv, skill, lock)
			local v = Gem.view(Gem.make("riven", skill or "rv_kill", lv))
			v.id, v.lock = id, lock
			return v
		end
		local a4, b4, c4, d4 = rune(31, 4), rune(32, 4, "rv_cross"), rune(33, 4, "rv_step"), rune(34, 4, "rv_step", true)
		local l1 = {}
		for i = 1, 9 do
			l1[i] = rune(50 + i, 1)
		end
		local top = rune(70, Gem.MAX)
		local fbag = { size = 24, gear = { a4, hatV, b4, c4, d4, top, false }, gems = gems }
		for _, v in l1 do
			table.insert(fbag.gear, v)
		end
		local fsends = {}
		local fui = {}
		local fctx = { ui = fui, bag = function() return fbag end, send = function(...) table.insert(fsends, { ... }) end }
		local fw, fh = Fuse.size()
		expect(fw == L.w and fh > 0, "창의 크기")
		local fv = Fuse.build(frame("FuseBody"), fctx, fw, fh, 31)
		local function fbtn(label)
			for _, b in fv.buttons do
				if b.text == label then
					return b
				end
			end
			return nil
		end
		local function lvBtn(lv)
			return fbtn((string.gsub(GW.lvTag, "{lv}", tostring(lv))))
		end
		-- 목록: 룬만 · 레벨 높은 것부터
		eq(#fv.cells, 14, "목록에는 가방의 룬만(장비 · 빈 칸은 없다)")
		expect(fv.cells[1].item == top and fv.cells[2].item == a4 and fv.cells[6].item == l1[1], "목록은 레벨 높은 것부터 · 같은 레벨은 가방의 차례")
		expect(fv.cells[1].o.locked == true and fv.cells[5].item == d4 and fv.cells[5].o.locked == true and fv.cells[2].o.locked ~= true, "Lv.10 · 잠근 룬은 어둡다")
		-- 누른 룬이 첫 칸에 · 같은 레벨의 잠그지 않은 둘이 채워진다
		expect(fv.slots[1].item == a4 and fv.slots[2].item ~= nil and fv.slots[3].item ~= nil and fv.slots[2].item ~= d4 and fv.slots[3].item ~= d4, "누른 룬이 첫 재료 칸에 · 같은 레벨의 잠그지 않은 둘이 채워진다")
		expect(fv.out.item ~= nil and fv.out.item.lv == 5, "결과 칸 = 다음 레벨(Lv.5)")
		expect(fbtn(GW.fuse) and fbtn(GW.fuse).on == true, "셋이 차면 「합성」이 켜진다")
		expect(fv.cells[2].o.selected == true and fv.cells[3].o.selected == true and fv.cells[4].o.selected == true and fv.cells[5].o.selected ~= true, "재료 칸에 올린 룬은 목록에서 고른 빛")
		fbtn(GW.fuse).fn()
		local s1 = fsends[1]
		expect(#fsends == 1 and s1[1] == "Item" and s1[2] == "gemFuse" and s1[3] == 31 and s1[4] ~= s1[5] and (s1[4] == 32 or s1[4] == 33) and (s1[5] == 32 or s1[5] == 33), "「합성」 → 서버 gemFuse(재료 셋의 번호)")
		-- 재료 칸을 누르면 뺀다
		fv.slots[2].onClick(fv.slots[2].item)
		expect(fv.slots[3].item == nil and fv.out.item == nil and fbtn(GW.fuse).on == false, "재료 칸을 누르면 그 룬을 뺀다 · 「합성」이 꺼진다")
		fbtn(GW.fuse).fn()
		eq(#fsends, 1, "셋이 안 차면 보내지 않는다")
		-- 잠근 룬 · Lv.10은 올라가지 않는다
		fv.cells[5].onClick(d4)
		fv.cells[1].onClick(top)
		expect(fv.slots[3].item == nil, "잠근 룬 · Lv.10은 올라가지 않는다")
		-- 다른 레벨을 누르면 재료를 비우고 그 룬부터
		fv.cells[6].onClick(l1[1])
		expect(fv.slots[1].item == l1[1] and fv.slots[2].item == nil, "다른 레벨을 누르면 재료를 비우고 그 룬부터")
		fv.cells[7].onClick(l1[2])
		fv.cells[8].onClick(l1[3])
		expect(fv.slots[3].item == l1[3] and fv.out.item.lv == 2 and fbtn(GW.fuse).on == true, "목록에서 셋을 눌러 채운다")
		fv.cells[9].onClick(l1[4])
		expect(fv.slots[1].item == l1[1] and fv.slots[3].item == l1[3], "칸이 다 찼으면 더 올라가지 않는다")
		-- 합성한 뒤(재료가 가방에서 사라졌다): 재료 칸이 비고 결과가 안내 줄에
		local made = rune(90, 2, "rv_cross")
		fbag.gear = { a4, hatV, b4, c4, d4, top, made, l1[4], l1[5], l1[6], l1[7], l1[8], l1[9] }
		fui.gemNote = { text = "결과 글", good = true }
		fv.refresh()
		expect(fv.slots[1].item == nil and fbtn(GW.fuse).on == false, "합성한 뒤에는 재료 칸이 빈다")
		local seen = false
		for _, t in texts do
			if t.value == "결과 글" then
				seen = true
			end
		end
		expect(seen, "방금 만든 룬의 글이 안내 줄에 뜬다")
		-- 일괄 합성: 셈
		local n3, k3 = Fuse.plan(Fuse.runes(fbag), 3)
		expect(n3 == 3 and k3 == 1, ("Lv.3까지: Lv.1 여섯 → 합성 2번 · Lv.2 셋(1 + 2) → 1번 = %d번 · Lv.3 %d개"):format(n3, k3))
		eq(select(1, Fuse.plan(Fuse.runes(fbag), 2)), 2, "Lv.2까지: Lv.1 여섯 → 합성 2번")
		local n5, k5 = Fuse.plan(Fuse.runes(fbag), 5)
		expect(n5 == 4 and k5 == 1, ("Lv.5까지: Lv.1 여섯 → 2 · Lv.2 셋 → 1 · Lv.3 하나 → 0 · Lv.4 셋(잠근 것 빼고) → 1 = 합성 %d번 · Lv.5 %d개"):format(n5, k5))
		expect(lvBtn(2) and lvBtn(2).on == true and lvBtn(9) and lvBtn(9).on == true and lvBtn(10) == nil and lvBtn(1) == nil, "일괄 합성 단추 = Lv.2 ~ Lv.9")
		lvBtn(5).fn()
		local asked = false
		local want = Format.fill(GW.fuseAllAsk, { lv = 5, n = n5, k = k5 })
		for _, t in texts do
			if t.value == want then
				asked = true
			end
		end
		expect(asked, "레벨 단추를 누르면 묻는다: " .. want)
		eq(#fsends, 1, "묻기 전에는 보내지 않는다")
		expect(fbtn(GW.fuse) == nil and fbtn(WORDS.askNo) ~= nil, "묻는 동안은 「일괄 합성」 · 「취소」")
		fbtn(WORDS.askNo).fn()
		expect(#fsends == 1 and fbtn(GW.fuse) ~= nil, "「취소」 → 보내지 않고 돌아온다")
		lvBtn(5).fn()
		local doAll
		for _, b in fv.buttons do
			if b.text == GW.fuseAll and b.b.frame.Name == "DoAll" then
				doAll = b
			end
		end
		expect(doAll ~= nil and doAll.on == true, "묻는 줄의 「일괄 합성」 단추")
		doAll.fn()
		expect(#fsends == 2 and fsends[2][2] == "gemFuseAll" and fsends[2][3] == 5, "「일괄 합성」 → 서버 gemFuseAll(목표 레벨)")
		-- 합칠 것이 없으면 레벨 단추가 꺼진다
		fbag.gear = { a4, d4, top }
		fv.refresh()
		expect(lvBtn(2).on == false and lvBtn(5).on == false and lvBtn(9).on == false, "합칠 룬이 없으면 레벨 단추가 꺼진다")
		-- 잠근 룬 · 없는 룬으로 열면 빈 칸으로
		local fv2 = Fuse.build(frame("FuseBody2"), fctx, fw, fh, 34)
		expect(fv2.slots[1].item == nil, "잠근 룬으로 열면 재료 칸이 비어 있다")
		fbag.gear = {}
		local fv3 = Fuse.build(frame("FuseBody3"), fctx, fw, fh, nil)
		expect(#fv3.cells == 0 and fv3.slots[1].item == nil, "룬이 없어도 창이 뜬다")
	end

	-- 「룬 옵션 변경」 창(2026-12-21 S822 — client/lune/ui/gemRollWindow.luau · 룬 세공사에게 말을 걸면 열린다): 고른 룬 · 바뀔 수 있는 스킬 · 비용 · 가방의 룬 목록 · 「옵션 변경」
	do
		local Roll = req("Client/lune/ui/gemRollWindow")
		local Format = req("ReplicatedStorage/shared/lune/ui/format")
		local L = req("ReplicatedStorage/shared/lune/data/ui.generated").layout.gemRoll
		expect(L ~= nil and L.poolH > 0 and L.rows == 2, "공방의 치수 gemRoll")
		eq(Roll.title(nil), GW.rollTitle, "창의 제목 = 룬 옵션 변경")
		local function rune(id, lv, who, skill, lock)
			local v = Gem.view(Gem.make(who, skill, lv))
			v.id, v.lock = id, lock
			return v
		end
		local a4, b1, c4 = rune(31, 4, "riven", "rv_kill"), rune(32, 1, "riven", "rv_cross"), rune(33, 4, "riven", "rv_step", true)
		local other = rune(34, 2, "axion", Gem.skills("axion")[1])
		local rbag = { size = 24, gear = { b1, hatV, a4, c4, other, false }, gems = gems }
		local money = 1e9
		local rsends, rui = {}, {}
		local rctx = { ui = rui, bag = function() return rbag end, me = function() return { class = "riven", money = money } end, send = function(...) table.insert(rsends, { ... }) end }
		local rw, rh = Roll.size()
		expect(rw == L.w and rh > 0, "창의 크기")
		local rv = Roll.build(frame("RollBody"), rctx, rw, rh, nil)
		local function has(value)
			for _, t in texts do
				if t.value == value then
					return true
				end
			end
			return false
		end
		-- 처음: 고른 룬이 없다
		expect(rv.pick == nil and rv.top.item == nil and rv.buttons[1].text == GW.reroll and rv.buttons[1].on == false, "주민에게서 열면 고른 룬이 없다 · 「옵션 변경」이 꺼져 있다")
		eq(#rv.cells, 4, "목록에는 가방의 룬만(장비 · 빈 칸은 없다)")
		expect(rv.cells[1].item == a4 and rv.cells[2].item == c4 and rv.cells[3].item == other and rv.cells[4].item == b1, "목록은 레벨 높은 것부터 · 같은 레벨은 가방의 차례")
		expect(rv.cells[2].o.locked == true and rv.cells[1].o.locked ~= true and rv.cells[3].o.locked ~= true, "잠근 룬만 어둡다(다른 직업의 룬은 바꿀 수 있다)")
		expect(has(GW.rollPick), "안내: 아래에서 룬을 누른다")
		rv.buttons[1].fn()
		eq(#rsends, 0, "고르지 않으면 보내지 않는다")
		-- 고른다
		rv.cells[1].onClick(a4)
		expect(rv.pick == 31 and rv.top.item == a4 and rv.cells[1].o.selected == true and rv.buttons[1].on == true, "룬을 누르면 위 칸에 올라가고 「옵션 변경」이 켜진다")
		local all = Gem.skills("riven")
		expect(#rv.pool == #all - 1 and table.find(rv.pool, "rv_kill") == nil, ("바뀔 수 있는 스킬 = 내 직업의 스킬에서 지금 스킬을 뺀 것(%d가지)"):format(#rv.pool))
		expect(has(Format.fill(GW.rollPool, { n = #rv.pool })), "「바뀔 수 있는 스킬 n가지」")
		expect(has(Gem.skillName(rv.pool[1])) and has(Gem.skillName(rv.pool[#rv.pool])), "그 스킬들의 이름이 뜬다")
		expect(has(Format.fill(GW.rollCost, { money = Format.comma(Gem.rerollCost(4)) })) and has(Format.fill(GW.rollHave, { money = Format.comma(money) })), "비용 · 가진 달돈")
		rv.buttons[1].fn()
		expect(#rsends == 1 and rsends[1][1] == "Item" and rsends[1][2] == "gemReroll" and rsends[1][3] == 31 and rsends[1][4] == nil, "「옵션 변경」 → 서버 gemReroll(그 룬의 번호) — 묻지 않는다")
		-- 잠근 룬은 고를 수 없다
		rv.cells[2].onClick(c4)
		eq(rv.pick, 31, "잠근 룬은 눌러도 고르지 않는다")
		-- 다른 직업의 룬: 내 직업의 스킬 모두
		rv.cells[3].onClick(other)
		expect(rv.pick == 34 and #rv.pool == #all, "다른 직업의 룬 → 내 직업의 스킬 모두가 나올 수 있다")
		-- 다시 누르면 내려놓는다
		rv.cells[3].onClick(other)
		expect(rv.pick == nil and rv.buttons[1].on == false, "고른 룬을 다시 누르면 내려놓는다")
		-- 달돈이 모자라면 꺼진다
		rv.cells[1].onClick(a4)
		money = Gem.rerollCost(4) - 1
		rv.refresh()
		expect(rv.pick == 31 and rv.buttons[1].on == false and has(GW.noMoney), "달돈이 모자라면 「옵션 변경」이 꺼지고 까닭이 뜬다")
		rv.buttons[1].fn()
		eq(#rsends, 1, "달돈이 모자라면 보내지 않는다")
		-- 바뀐 뒤: 결과가 안내 줄에
		money = 1e9
		rui.gemRollNote = { text = "바뀐 글", good = true }
		rv.refresh()
		expect(has("바뀐 글") and rv.pick == 31 and rv.buttons[1].on == true, "방금 바뀐 옵션이 안내 줄에 뜬다 · 그 룬을 이어서 다시 돌릴 수 있다")
		-- 고른 룬이 가방에서 사라지면(팔았다 · 꼈다) 고른 것이 풀린다
		rbag.gear = { b1 }
		rv.refresh()
		expect(rv.pick == nil and rv.top.item == nil and #rv.cells == 1, "고른 룬이 가방에서 사라지면 빈 칸으로")
		-- 번호를 주고 열면 그 룬이 올라가 있다 · 룬이 없어도 창이 뜬다
		local rv2 = Roll.build(frame("RollBody2"), rctx, rw, rh, 32)
		expect(rv2.pick == 32 and rv2.top.item == b1 and rui.gemRollNote == nil, "룬의 번호로 열면 그 룬이 올라가 있다 · 전의 결과 글은 지운다")
		rbag.gear = {}
		local rv3 = Roll.build(frame("RollBody3"), rctx, rw, rh, nil)
		expect(#rv3.cells == 0 and rv3.pick == nil and has(GW.fuseEmpty), "룬이 없어도 창이 뜬다")
	end
	-- 룬 세공사(2026-12-21 S822 — 공방 design/gem.js GEM.npc · js/lune/coachSpot.js gemNpc): 큰 마을 열 곳에 서 있고 말을 걸면 「룬 옵션 변경」 창
	do
		local SC = req("ReplicatedStorage/shared/lune/data/scenes.generated").scenes
		eq(Items.data.NPCDO.runecutter, "gem", "룬 세공사 → 「룬 옵션 변경」 창(NPCDO)")
		local towns = { "town", "ct", "r3t", "r5t", "r6t", "r7t", "r8t", "r9t", "r10t", "r11t" }
		for _, key in towns do
			local me = nil
			for _, n in SC[key].npcs or {} do
				if n.id == "runecutter" then
					expect(me == nil, key .. ": 룬 세공사는 한 사람")
					me = n
				end
			end
			expect(me ~= nil and me.name == "세공사" and me.role == "룬" and me.stone == false and #me.lines == 2, key .. ": 룬 세공사가 서 있다")
			if me then
				for _, o in SC[key].npcs do
					if o ~= me and math.abs(o.y - me.y) < 4 then
						expect(math.abs(o.x - me.x) >= 30, ("%s: 다른 주민 %s과 30점 넘게 떨어져 있다(%d)"):format(key, tostring(o.id), math.abs(o.x - me.x)))
					end
				end
				for _, pt in SC[key].portals or {} do
					if math.abs(pt.y - me.y) < 4 then
						expect(math.abs(pt.x - me.x) >= 32, ("%s: 문과 32점 넘게 떨어져 있다(%d)"):format(key, math.abs(pt.x - me.x)))
					end
				end
			end
		end
		local count = 0
		for _, sc in SC do
			for _, n in sc.npcs or {} do
				if n.id == "runecutter" then
					count += 1
				end
			end
		end
		eq(count, #towns, "룬 세공사는 그 열 마을에만 있다")
	end

	-- 장비 창 「룬」 탭
	local first = #cells + 1
	local nTabs = #madeTabs
	local ew, eh = EquipWindow.size()
	local _, baseH = req("ReplicatedStorage/shared/lune/ui/layout").equipBody(2.5)
	eq(eh, baseH + EquipWindow.TAB_H, "장비 창의 속 = 전의 속 + 탭 줄")
	local ev = EquipWindow.build(frame("Body"), ctx, ew, eh)
	ev.refresh()
	local gearTab, runeTab = madeTabs[nTabs + 1], madeTabs[nTabs + 2]
	expect(gearTab and runeTab and gearTab.name == GW.gearTab and runeTab.name == GW.tab, "탭 「장비 | 룬」")
	expect(gearTab.on and not runeTab.on, "처음에는 장비 탭")
	runeTab.click()
	ev.refresh()
	expect(runeTab.on and not gearTab.on, "룬 탭으로")
	local gemCells = {}
	for i = first, #cells do
		if cells[i].parent and cells[i].parent.Name == "RunePage" then
			table.insert(gemCells, cells[i])
		end
	end
	eq(#gemCells, Gem.SLOTS, "룬 칸 11")
	-- 룬 판(2026-12-21 S815 — 사용자 "룬 장착 슬롯 그냥 네모나게 하는게 아니라 좀더 멋지게 만들어야하고" → 시안 「c」): 가운데 초승달 속 큰 칸 + 양옆 마름모 다섯씩
	do
		local RP = req("ReplicatedStorage/shared/lune/data/kit.generated").parts.runePanel
		eq(#RP.sockets, Gem.SLOTS, "룬 판의 칸 = 룬 칸의 수")
		local panel = nil
		for _, f in madeParts do
			if f.Name == "runePanel" and f.parent and f.parent.Name == "RunePage" then
				panel = f
			end
		end
		expect(panel ~= nil, "룬 탭에 룬 판이 그려진다")
		local px, pw, ph = EquipWindow.runePanel(ew, 2.5)
		expect(panel and panel.x == px and panel.w == pw and panel.h == ph and panel.y == 0, "룬 판 = 창의 가운데 · 도트의 2.5배")
		local nBig = 0
		for i, c in gemCells do
			local at = RP.sockets[i]
			expect(c.socket == true and c.ratio == 2.5, "룬 칸은 마름모 칸(ItemCell.socket) " .. i)
			expect(math.abs(c.x - (px + (at[1] + 0.5) * 2.5)) < 1e-6, "칸의 가운데 x = 판의 그 도트 " .. i)
			expect(math.abs(c.y - (at[2] + 0.5) * 2.5) < 1e-6, "칸의 가운데 y = 판의 그 도트 " .. i)
			eq(c.big, i == RP.big, "큰 칸은 가운데 하나 " .. i)
			nBig += if c.big then 1 else 0
		end
		eq(nBig, 1, "큰 칸 하나")
		-- 룬 그림(마름모 — 작은 칸 18도트 · 큰 칸 24도트)이 서로 겹치지 않고 판 안에 든다 · 누르는 네모는 이웃과 한 변의 3분의 1 넘게 겹치지 않는다
		local function half(i: number): number
			return (if i == RP.big then RP.bigGem else RP.gem) / 2
		end
		for i, a in RP.sockets do
			expect(a[1] - half(i) >= 0 and a[1] + half(i) <= RP.w - 1 and a[2] - half(i) >= 0 and a[2] + half(i) <= RP.h - 1, ("룬 그림이 판 안 %d"):format(i))
			for j = i + 1, #RP.sockets do
				local b = RP.sockets[j]
				expect(math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) > half(i) + half(j), ("룬 그림이 겹치지 않는다 %d · %d"):format(i, j))
				local hi, hj = (if i == RP.big then RP.bigHit else RP.hit) / 2, (if j == RP.big then RP.bigHit else RP.hit) / 2
				local ox, oy = hi + hj - math.abs(a[1] - b[1]), hi + hj - math.abs(a[2] - b[2])
				expect(ox <= 0 or oy <= 0 or math.min(ox, oy) <= RP.hit / 3, ("누르는 자리가 거의 겹치지 않는다 %d · %d"):format(i, j))
			end
		end
		-- 화면 배율마다(폰 2 · 태블릿 2.5 · PC 3) 판이 창의 속 폭 안에 든다
		local L = req("ReplicatedStorage/shared/lune/ui/layout")
		for _, ratio in { 2, 2.5, 3 } do
			local bw = L.equipBody(ratio)
			local x0, w0 = EquipWindow.runePanel(bw, ratio)
			expect(x0 >= 0 and x0 + w0 <= bw, ("룬 판이 장비 창 안(배율 %s — %d / %d)"):format(tostring(ratio), w0, bw))
		end
	end
	expect(gemCells[1].item == wornGem and gemCells[3].item == lowGem and gemCells[2].item == nil, "낀 룬이 그 칸에")
	local power, offLine = false, false
	for _, t in texts do
		if t.value == string.gsub(GW.power, "{p}", "3.21") then
			power = true
		end
		if typeof(t.value) == "string" and string.find(t.value, GW.off, 1, true) and string.find(t.value, Gem.effectText(lowGem), 1, true) then
			offLine = true
		end
	end
	expect(power, "「" .. string.gsub(GW.power, "{p}", "3.21") .. "」")
	expect(offLine, "낮은 룬의 줄 = 「… · " .. GW.off .. "」")
	gemCells[1].onClick(wornGem)
	ev.refresh()
	expect(shown.spec and shown.spec.item == wornGem and btn(GW.unequip) ~= nil, "룬 칸을 누르면 상세(「해제」)")
	local nS = #sends
	btn(GW.unequip).onClick()
	expect(#sends == nS + 1 and sends[#sends][2] == "gemOff" and sends[#sends][3] == 1, "「해제」 → 서버 gemOff(칸 1)")
	ev.refresh()
	clock.now += 1
	gemCells[3].onClick(lowGem)
	gemCells[3].onClick(lowGem)
	expect(#sends == nS + 2 and sends[#sends][2] == "gemOff" and sends[#sends][3] == 3, "두 번 누르면 뺀다")
	gemCells[3].right()
	expect(#sends == nS + 3 and sends[#sends][3] == 3, "오른쪽 클릭도 뺀다")
	gearTab.click()
	ev.refresh()
	expect(gearTab.on and shown.spec == nil, "장비 탭으로 돌아가면 룬의 상세가 닫힌다")
	ev.destroy()
	eq(EquipWindow.gemPct(1), "0", "룬 전투력 글: 없음 = 0")
	eq(EquipWindow.gemPct(1.2), "20", "1.2 → 20")
	eq(EquipWindow.gemPct(1.0005), "0.05", "작은 것은 소수 둘째 자리까지")
end

-- ⑫ 그림(2026-12-16 S792 — 사용자 「아이콘너가알아서해」 · gem1 ~ gem10): 레벨마다 18도트(땅에 떨어진 것 — Kit.icon) · 24도트(칸 — ui.luau PIC_ITEMS의 「gem」) 그림이 있다
do
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	for lv = 1, Gem.MAX do
		expect(KIT.parts.icons.icons["gem" .. lv] ~= nil, ("Lv.%d 룬의 18도트 그림"):format(lv))
		expect(KIT.parts.pics.icons["gem" .. lv] ~= nil, ("Lv.%d 룬의 24도트 그림"):format(lv))
	end
end
