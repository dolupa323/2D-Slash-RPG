-- 「달의 계승자」 — 보스 주화 장비 · 최초 격파(2026-11-05).
--  사용자: "퍼클 이벤트도 들어가야해 최초 격파 3 파티까지야 3인이 아니고 3파티 퍼클 칭호 깨자마자 바로 지급되어야하고, 전 서버에 메시지 송출된다 누구,누구, 누구가 잡았다고
--   그리고 보상 설계도 … 메이플 스우, 데미안처럼 150제 장비를 만들수있는 코어를 드롭할거고 … 사냥하면 나오는 보조 코어랑 보스잡아서 나오는 코어랑 합쳐서 코인을 만들고 그걸로 150제 장비를 구할수 있는거야"
--  보는 것: ① 자료(화심 세트 — 핵 둘 · 주화 · 장비 아홉: 무기 다섯(직업마다) · 방어구 넷 — Lv.150 · 빼어난) · 용암 거인의 보상에 심장핵 · 숯돌 = coinshop
--   ② 벼리기(심장핵 1 + 불씨핵 20 → 주화 1 · 모자라면 까닭) · 교환(주화 → 내 직업의 무기 · 방어구 — 남의 직업 무기는 아니다) · 받은 장비가 맞는 꼴 · 제 그림 · 이름
--   ③ 경매장: 심장핵 · 주화 · 화심 장비는 못 올린다 · 불씨핵은 올린다
--   ④ 불씨핵 = 화산 기슭 · 갈라진 비탈 · 분화구 가장자리의 몬스터만(약 2%) · 다른 떨어지는 것의 흐름은 그대로 · 다른 맵 · 보스는 아니다
--   ⑤ 최초 격파의 셈(sim/firstClear.luau): 세 파티까지 · 이미 기록에 있는 사람이 섞인 파티는 아니다 · 이름들
--   ⑥ 서버의 흐름(World.firstClear → server modules/firstClear.luau): 자리를 얻으면 그 자리에서 칭호 · 이 서버의 모두에게 FirstClear(차례 · 이름들) · 기록에 없는 캐릭터의 칭호는 뺀다
local TICK = 1 / 20
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local BossCoin = req("ReplicatedStorage/shared/lune/sim/bosscoin")
local Market = req("ReplicatedStorage/shared/lune/sim/market")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local FirstClear = req("ReplicatedStorage/shared/lune/sim/firstClear")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local KITPIC = req("ReplicatedStorage/shared/lune/data/kit.generated")

-- ---- ① 자료 ----
local set = BossCoin.set("fireheart")
expect(set ~= nil and set.boss == "lavagiant" and set.npc == "firesmith", "화심 세트 = 용암 거인 · 숯돌")
eq(Items.data.NPCDO.firesmith, "coinshop", "숯돌 = 숯돌의 화로")
for _, id in { set.core, set.sub.id, set.coin.id } do
	local g = Items.goods(id)
	expect(g ~= nil and g.tab == "etc", "기타 아이템 " .. id)
end
eq(set.coin.core, 1, "주화 = 심장핵 하나")
eq(set.coin.sub, 20, "+ 불씨핵 스물(메이플의 앱솔랩스 코인처럼)")
local all = BossCoin.gear(set, nil)
-- 직업의 수(숨김 직업까지 — 궁수 2026-12-23 S845 사용자 "당연히만들어야지 신캐릭터가 게임 진행하는데 다똑같이가능해야하는거아 다른캐릭들이랑": 처음엔 궁수를 빼 놓아 주화 장비를 하나도 못 바꿨다)
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local NCLS, HIDDEN = 0, {}
for id, c in CLASSES.classes do
	NCLS += 1
	if c.hidden then
		table.insert(HIDDEN, id)
	end
end
expect(NCLS >= 6 and #HIDDEN >= 1, "직업 여섯(숨김 직업 궁수까지)")
eq(#all, 5 * NCLS, "장비 = 부위 다섯 x 직업 수(무기 · 방어구 모두 직업 전용: 2026-11-05 · 숨김 직업까지)")
local weapons, armor = 0, 0
for _, u in all do
	eq(u.stage, 150, u.name .. " — Lv.150")
	expect(u.bound == true and u.icon ~= nil and u.cost > 0 and u.who ~= nil and u.roll == true, u.name .. " — 교환 불가 · 제 그림 · 값 · 직업 · 성능을 굴린다")
	if u.slot == "weapon" then
		weapons += 1
		eq(u.cost, 5, "무기 = 주화 5")
	else
		armor += 1
		eq(u.cost, 2, "방어구 = 주화 2")
	end
end
expect(weapons == NCLS and armor == 4 * NCLS, "무기 = 직업마다 하나 · 방어구 = 직업마다 넷")
eq(#BossCoin.gear(set, "riven"), 5, "리븐에게 보이는 것 = 제 무기 하나 + 제 방어구 넷")
for _, u in BossCoin.gear(set, "mooni") do
	eq(u.who, "mooni", "무니에게 보이는 것은 모두 무니의 것 — " .. u.name)
end
local lava = Weekly.boss("lavagiant")
local heartPay = nil
for _, g in lava.pay.normal.goods do
	if g.id == set.core then
		heartPay = g
	end
end
expect(heartPay ~= nil and heartPay.n == 1, "용암 거인의 보상에 심장핵 하나(받는 사람마다)")
expect(lava.first ~= nil and lava.first.parties == 3 and Titles.def(lava.first.title) ~= nil, "최초 격파 = 세 파티 · 칭호가 있다")
eq(Titles.def(lava.first.title).rule, "firstClear", "칭호의 규칙 = firstClear")

-- ---- ② 벼리기 · 교환 ----
local h = Hero.new(1, "riven")
h.level = 150
local why0 = BossCoin.canMake(h, set, 1)
expect(why0 ~= nil, "아무것도 없으면 벼리지 못한다: " .. tostring(why0))
Bag.give(h, set.core, 1)
Bag.give(h, set.sub.id, 19)
local why1 = BossCoin.canMake(h, set, 1)
expect(why1 ~= nil and string.find(why1, Items.goods(set.sub.id).name, 1, true) ~= nil, "불씨핵이 열아홉이면 모자란다 — 까닭에 그 이름: " .. tostring(why1))
Bag.give(h, set.sub.id, 1)
eq(BossCoin.maxMake(h, set), 1, "벼릴 수 있는 수 = 하나")
expect(BossCoin.make(h, "fireheart", 1) == true, "벼린다")
expect(Bag.count(h, set.core) == 0 and Bag.count(h, set.sub.id) == 0 and Bag.count(h, set.coin.id) == 1, "핵 둘이 빠지고 주화 하나")
local spear = BossCoin.gear(set, "riven")[1]
eq(spear.slot, "weapon", "리븐의 첫 줄 = 무기")
local _, wShort = BossCoin.buy(h, "fireheart", spear.id)
expect(wShort ~= nil, "주화 하나로는 무기를 못 산다: " .. tostring(wShort))
Bag.give(h, set.coin.id, 6)
local axeId = nil
for _, u in all do
	if u.who == "axion" and u.slot == "weapon" then
		axeId = u.id
	end
end
local _, wClass = BossCoin.buy(h, "fireheart", axeId, Random.new(1))
eq(wClass, "내 직업의 장비가 아니다", "남의 직업 무기는 바꾸지 못한다")
local got = BossCoin.buy(h, "fireheart", spear.id, Random.new(3))
expect(got ~= nil and got.u == spear.id and got.who == "riven" and got.stage == 150, "주화 다섯 → 화심 창")
expect(Items.valid(got), "받은 장비의 꼴이 맞다(저장 · 불러오기)")
local qn = Items.data.QUALITY[got.q].name
eq(Items.name(got), if got.q == Items.data.NORMAL then spear.name else qn .. " " .. spear.name, "이름 = (성능) 화심 창")
eq(Bag.count(h, set.coin.id), 2, "주화 일곱 - 다섯 = 둘")
local helm = nil
for _, u in BossCoin.gear(set, "riven") do
	if u.slot == "hat" then
		helm = u
	end
end
local gotHelm = BossCoin.buy(h, "fireheart", helm.id, Random.new(4))
expect(gotHelm ~= nil and Bag.count(h, set.coin.id) == 0, "주화 둘 → 화심 투구")
local wrong = table.clone(got)
wrong.who = "axion"
expect(not Items.valid(wrong), "직업이 바뀐 화심 창은 꼴이 틀렸다")
expect(Items.valid(gotHelm), "화심 투구의 꼴이 맞다")
eq(Items.classOf(gotHelm), "riven", "화심 투구(리븐)의 직업 = 리븐")
local hm = Hero.new(5, "mooni")
hm.level = 150
local okW, whyW = Bag.canWear(hm, gotHelm)
expect(not okW and whyW == "다른 직업의 장비다", "무니는 리븐의 화심 투구를 끼지 못한다 — " .. tostring(whyW))
expect(Bag.canWear(h, gotHelm), "리븐은 낀다")
-- 성능은 교환할 때 굴린다(사냥터 드롭과 같은 비율 — 낡은 10 · 허름한 20 · 보통 40 · 좋은 22 · 빼어난 8%)
do
	local seen = {}
	local rng = Random.new(11)
	local hb = Hero.new(6, "riven")
	hb.level = 150
	for _ = 1, 600 do
		Bag.give(hb, set.coin.id, 2)
		local it = BossCoin.buy(hb, "fireheart", helm.id, rng)
		if it then
			seen[it.q] = (seen[it.q] or 0) + 1
			Bag.dismantle(hb, it.id)
		end
	end
	local Q = Items.data.QUALITY
	for qi, q in Q do
		local n = seen[qi] or 0
		expect(n > 600 * q.pct / 100 * 0.5 and n < 600 * q.pct / 100 * 1.6, ("%s이 약 %d%%(600번에 %d)"):format(q.name, q.pct, n))
	end
end
-- 세기: 150제 18성 ≈ 140제 22성(무기 공격력 · 방어구 올스탯 — 2026-11-05 사용자 "140제 22성수치가 150제 18성정도로")
do
	local w150 = Items.makeUnique(spear.id, Items.data.NORMAL)
	w150.star = 18
	local w140 = Items.make("weapon", 140, Items.data.NORMAL, "riven")
	w140.star = 22
	local a, b = Items.options(w150).total.atk, Items.options(w140).total.atk
	expect(math.abs(a - b) / b < 0.02, ("무기: 150제 18성 %d ≈ 140제 22성 %d"):format(a, b))
	local h150 = Items.makeUnique(helm.id, Items.data.NORMAL)
	h150.star = 18
	local h140 = Items.make("hat", 140, Items.data.NORMAL)
	h140.star = 22
	local c, d = Items.options(h150).total.stat, Items.options(h140).total.stat
	expect(math.abs(c - d) / d < 0.02, ("방어구: 150제 18성 올스탯 %d ≈ 140제 22성 %d"):format(c, d))
	local s22 = Items.makeUnique(spear.id, Items.data.NORMAL)
	s22.star = 22
	expect(Items.options(s22).total.atk > b, "같은 22성이면 150제가 더 세다")
	eq(Items.sum({ w150 }).atk, a, "장착한 것의 합(Items.sum)도 같은 셈")
end
-- 세트 효과(보스 전리품 · 화심)
do
	local hs = Hero.new(7, "riven")
	local function u(id)
		return Items.makeUnique(id, Items.data.NORMAL)
	end
	local list = {}
	local fh = BossCoin.gear(set, "riven")
	eq(Items.setBonus({ u(fh[1].id) }).stat, 0, "화심 하나 = 세트 효과 없음")
	table.insert(list, u(fh[1].id))
	table.insert(list, u(fh[2].id))
	local b2 = Items.setBonus(list)
	local G = Items.gearSet("fireheart")
	expect(G ~= nil and b2.stat == (G.steps[1].stat or 0), "화심 둘 = 2세트(올스탯)")
	for i = 3, 5 do
		table.insert(list, u(fh[i].id))
	end
	local b5 = Items.setBonus(list)
	local want = { stat = 0, atk = 0, def = 0 }
	for _, st in G.steps do
		want.stat += st.stat or 0
		want.atk += st.atk or 0
		want.def += st.def or 0
	end
	expect(b5.stat == want.stat and b5.atk == want.atk and b5.def == want.def, ("화심 다섯 = 모든 단계(올스탯 +%d · 공격력 +%d · 방어력 +%d)"):format(want.stat, want.atk, want.def))
	expect(b5.atk > 0 and b5.atk < Items.options(list[1]).total.atk * 0.15, "너무 세지 않다(무기 공격력의 15% 아래)")
	local mixed = { u(fh[1].id), u(BossCoin.gear(set, "mooni")[2].id) }
	eq(Items.setBonus(mixed).stat, G.steps[1].stat, "직업이 달라도 같은 세트로 센다")
	local acc = { u("archer_eye"), u("vice_pauldron") }
	local A = Items.gearSet("bossacc")
	expect(A ~= nil and Items.setBonus(acc).stat == A.steps[1].stat, "보스 전리품 둘 = 2세트")
	table.insert(acc, u("thief_belt"))
	table.insert(acc, u("lava_ring"))
	local a4 = Items.setBonus(acc)
	expect(a4.stat > Items.setBonus({ u("archer_eye"), u("vice_pauldron"), u("thief_belt") }).stat, "넷이면 더")
	local plain = Items.sum({ u("archer_eye") }).stat
	local withSet = Items.sum({ u("archer_eye"), u("vice_pauldron") }).stat
	expect(withSet > plain * 2, "Items.sum에 세트 효과가 든다")
	local _ = hs
	-- 2026-12-27 S866 사용자: "장신구 세트는 다 별개로 만들어야하는거야 / 한 장신구가 여러개의 세트효과를 가질수없어" — 장신구 하나 = 세트 하나
	local function sum(...)
		local l = {}
		for _, id in { ... } do
			table.insert(l, u(id))
		end
		return Items.setCounts(l), Items.setBonus(l)
	end
	local inSet = {}
	for _, g in Items.data.GEARSETS do
		for _, id in g.pieces or {} do
			expect(inSet[id] == nil, ("한 장신구는 세트 하나에만: %s (%s · %s)"):format(id, tostring(inSet[id]), g.id))
			inSet[id] = g.id
			expect(Items.unique(id) ~= nil and Items.setOf(id) == g.id, "세트의 장신구가 있다: " .. id)
		end
	end
	for _, x in Items.data.UNIQUES do
		if x.slot ~= "weapon" and Items.data.BOSSCOIN and not x.who then
			expect((Items.setOf(x.id) ~= nil) == (x.slot ~= "medal"), "보스 훈장만 세트가 없다: " .. x.id)
		end
	end
	local BA, SA, MA = Items.gearSet("bossacc"), Items.gearSet("sandacc"), Items.gearSet("moonacc")
	local function all(g)
		local n = { stat = 0, atk = 0, def = 0 }
		for _, st in g.steps do
			n.stat += st.stat
			n.atk += st.atk
			n.def += st.def
		end
		return n
	end
	local c1, s1 = sum("whale_eye", "sigil_pauldron")
	expect(c1.sandacc == 2 and s1.stat == SA.steps[1].stat and s1.atk == SA.steps[1].atk, "사막 눈장식 + 견장 = 은모래 2세트")
	local c2, s2 = sum("whale_eye", "sigil_pauldron", "whale_belt", "sigil_ring", "warden_ear", "bell_mask", "wyrm_fang", "horn_medal")
	expect(c2.sandacc == 4 and c2.moonacc == 3 and c2.bossacc == nil, "은모래 넷 + 만월성 셋은 함께 찬다(훈장은 어느 쪽도 아니다)")
	expect(s2.stat == all(SA).stat + all(MA).stat and s2.atk == all(SA).atk + all(MA).atk and s2.def == all(SA).def + all(MA).def, "두 세트의 모든 단계를 함께 받는다")
	expect(all(BA).stat < all(SA).stat and all(BA).atk < all(SA).atk, "은모래 넷이 보스 전리품 넷보다 세다")
	for _, medal in { "first_scale", "tail_medal", "claw_medal", "wing_medal", "horn_medal" } do
		expect(next((sum(medal))) == nil, "훈장은 세트로 세지 않는다: " .. medal)
	end
	-- S865(훈장까지 세던 때)에 받던 만큼 아래로 내려가지 않는다: 은모래 둘 + 훈장 = 25 · 16 · 30 / 만월성 셋 + 훈장 = 42 · 26 · 30 / 만월성 둘 + 훈장 = 22 · 13
	local _, k1 = sum("whale_eye", "sigil_pauldron", "tail_medal")
	local _, k2 = sum("warden_ear", "bell_mask", "wyrm_fang", "tail_medal")
	local _, k3 = sum("warden_ear", "wyrm_fang", "tail_medal")
	expect(k1.stat >= 25 and k1.atk >= 16 and k1.def >= 30 and k2.stat >= 42 and k2.atk >= 26 and k2.def >= 30 and k3.stat >= 22 and k3.atk >= 13, "어제의 두 세트에서 받던 것보다 줄지 않는다")
	local broken = u("whale_eye")
	broken.broken = true
	eq(Items.setCounts({ broken, u("sigil_pauldron") }).sandacc, 1, "부서진 것은 세지 않는다")
	-- 옛 눈장식 · 견장(세트 넷)에서 사막의 것으로 바꾸면 전투력이 뚜렷이 오른다(그 전 0.3%)
	local function power(eye, sh, belt, ring)
		local h = Hero.new(9, "riven")
		Hero.setLevel(h, 170, 4)
		for _, id in { eye, sh, belt or "thief_belt", ring or "lava_ring", "warden_ear", "bell_mask", "wyrm_fang", "horn_medal" } do
			local it = u(id)
			it.star = 12
			it.ex = {}
			h.equip[it.slot] = it
		end
		return Hero.power(h)
	end
	local up = power("whale_eye", "sigil_pauldron") / power("archer_eye", "vice_pauldron")
	expect(up > 1.02 and up < 1.15, ("사막 장신구 둘로 바꾸면 전투력 +%.1f%%"):format((up - 1) * 100))
	local up4 = power("whale_eye", "sigil_pauldron", "whale_belt", "sigil_ring") / power("whale_eye", "sigil_pauldron")
	-- (여기 캐릭터는 장신구만 낀 몸이라 크게 보인다 — 무기 · 방어구까지 갖추면 전리품 넷 → 은모래 넷이 Lv.170 +13% · Lv.178 +12% · Lv.200 +9%: 2026-12-27에 잼)
	expect(up4 > 1.02 and up4 < 1.4, ("허리띠 · 반지까지 은모래 넷이면 거기서 +%.1f%%"):format((up4 - 1) * 100))
	print(("[세트] Lv.170 리븐: 전리품 넷 → 사막 둘 +%.1f%% → 은모래 넷 +%.1f%%"):format((up - 1) * 100, (up4 - 1) * 100))
	-- 상세 판: 그 세트의 머리 · 장비 이름 · 단계 / 훈장에는 세트 줄이 없다
	local Info = req("ReplicatedStorage/shared/lune/ui/itemInfo")
	local hh = Hero.new(9, "riven")
	Hero.setLevel(hh, 200, 4)
	hh.equip.eye = u("whale_eye")
	local function notes(id)
		local text = ""
		for _, n in Info.gear(u(id), { level = 200, class = "riven", equip = hh.equip, spec = nil }, nil, false).notes do
			text ..= n[1] .. "\n"
		end
		return text
	end
	local text = notes("whale_belt")
	expect(text:find("은모래 세트 1/4", 1, true) ~= nil and text:find("만월성", 1, true) == nil, "허리띠의 상세 = 은모래 하나와 낀 수")
	expect(text:find("고래 숨결 눈장식 · 붉은 표식 견장 · 고래 숨결 허리띠 · 붉은 표식 반지", 1, true) ~= nil, "세트의 장비 이름이 적힌다")
	expect(notes("horn_medal"):find("세트", 1, true) == nil, "훈장의 상세에는 세트 줄이 없다")
end

-- ---- ③ 경매장 ----
expect(Market.sellable({ item = set.core, n = 1 }) == nil, "심장핵은 경매장에 올리지 못한다")
expect(Market.sellable({ item = set.coin.id, n = 1 }) == nil, "주화도")
expect(Market.sellable(got) == nil, "화심 장비도")
expect(Market.sellable({ item = set.sub.id, n = 5 }) == true, "불씨핵은 올린다(사냥하는 사람이 판다)")

-- ---- ④ 불씨핵 드롭 ----
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Event = req("ReplicatedStorage/shared/lune/sim/event")
Event.clock = function()
	return 1798761600 -- 2027-01-01(이벤트 밖 — 사탕이 섞이지 않게)
end
local function embers(scene: string, boss: boolean?): (number, number)
	local room = Room.new(scene, SCENES.scenes[scene], Random.new(7))
	local hh = Hero.new(2, "axion")
	hh.weak = 0
	local mob = room.mobs[1]
	mob.boss = boss
	local n, other = 0, 0
	for _ = 1, 3000 do
		for _, d in room:lootFor(hh, mob) do
			if d.goods == set.sub.id then
				n += 1
			else
				other += 1
			end
		end
	end
	return n, other
end
for _, m in set.sub.maps do
	local n = embers(m)
	expect(n > 3000 * set.sub.pct / 100 * 0.55 and n < 3000 * set.sub.pct / 100 * 1.5, ("%s: 불씨핵 약 %d%%(3000마리에 %d)"):format(m, set.sub.pct, n))
end
eq((embers("r4a1")), 0, "다른 맵(외성 밖 들판)은 떨어뜨리지 않는다")
eq((embers("r3d1", true)), 0, "보스는 아니다")

-- ---- ⑤ 최초 격파의 셈 ----
local function party(...)
	local ms = {}
	for _, k in { ... } do
		table.insert(ms, { key = k, name = "n" .. k, class = "riven" })
	end
	return { at = 1, members = ms }
end
local l1, r1 = FirstClear.add(nil, party("a", "b"), 3)
expect(l1 ~= nil and r1 == 1, "첫 파티 = 1")
local lx, rx, wx = FirstClear.add(l1, party("b", "c"), 3)
expect(lx == nil and rx == nil and wx == "already", "이미 기록에 있는 사람이 섞이면 아니다")
local l2, r2 = FirstClear.add(l1, party("c"), 3)
local l3, r3 = FirstClear.add(l2, party("d", "e", "f", "g"), 3)
expect(r2 == 2 and r3 == 3, "둘째 · 셋째")
local _, r4, w4 = FirstClear.add(l3, party("h"), 3)
expect(r4 == nil and w4 == "full", "세 파티가 차면 끝")
eq(FirstClear.rankOf(l3, "e"), 3, "e = 셋째 파티")
eq(FirstClear.names(party("x", "y", "z")), "nx, ny, nz", "알림의 이름들 「A, B, C」")

-- ---- ⑥ 서버의 흐름 ----
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
local published = {}
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal(), IsStudio = function() return false end })
SERVICE("MessagingService", { PublishAsync = function(_, topic, data) table.insert(published, { topic = topic, data = data }) end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names, fcDisk = {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	goldKingGet = function() return true, nil end, goldKingSettle = function(_, rec) return rec end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	firstMaxGet = function() return nil end, firstMaxClaim = function(rec) return true, rec end,
	classFirstGet = function() return true, nil end, classFirstClaim = function(_, rec) return rec end,
	maxTenGet = function() return {} end, maxTenAdd = function() return {} end,
	firstClearGet = function(boss) return true, fcDisk[boss] or {} end,
	firstClearAdd = function(boss, entry, cap)
		local new, rank = FirstClear.add(fcDisk[boss], entry, cap)
		if new then
			fcDisk[boss] = new
		end
		return rank, fcDisk[boss] or {}
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "town")
	return p, World.session(p)
end
local function count(name, p)
	local n = 0
	for _, e in sent do
		if e.name == name and (p == nil or e.player == p) then
			n += 1
		end
	end
	return n
end
local function lastFirst(p)
	for i = #sent, 1, -1 do
		if sent[i].name == "FirstClear" and sent[i].player == p then
			return sent[i].args[1]
		end
	end
	return nil
end
local p1, s1 = join(7101, "달그림자", "riven")
local p2, s2 = join(7102, "수정바람", "axion")
local p3, s3 = join(7103, "은빛도끼", "mooni")
local p4, s4 = join(7104, "분홍불씨", "reaper")
local _p5, s5 = join(7105, "새벽별", "salamander")
local p6, s6 = join(7106, "구경꾼", "riven")
local Reveal = req("ReplicatedStorage/shared/lune/sim/reveal")
Reveal.at.lavagiant = Reveal.clock() - 1 -- (출현한 뒤처럼 — 모듈의 시계)
local boss = { id = "lavagiant", name = "용암 거인", first = { parties = 3, title = "fc_lavagiant" } }
eq(World.firstClear ~= nil, true, "World.firstClear가 있다")
local beforeTitle = count("TitleGot", p1)
World.firstClear(boss, { s1, s2 })
eq(#(fcDisk.lavagiant or {}), 1, "첫 파티가 세계 기록에 적혔다")
expect(s1.hero.titles.fc_lavagiant and s2.hero.titles.fc_lavagiant, "격파한 그 자리에서 칭호(둘 다)")
expect(count("TitleGot", p1) > beforeTitle, "칭호 알림(TitleGot)")
local news = lastFirst(p6)
expect(news ~= nil and news.n == 1 and news.max == 3 and news.boss == "용암 거인", "이 서버의 모두에게(같이 싸우지 않은 사람도) 「최초 격파 1/3 — 용암 거인」")
eq(news and news.names, "달그림자, 수정바람", "이름들")
expect(#published == 1 and published[1].topic == "LuneFirstClear", "다른 서버로 보냈다(MessagingService)")
expect(not s6.hero.titles.fc_lavagiant, "같이 싸우지 않은 사람은 칭호가 없다")
World.firstClear(boss, { s1, s3 })
eq(#fcDisk.lavagiant, 1, "기록에 있는 사람이 섞인 파티는 셈하지 않는다")
expect(not s3.hero.titles.fc_lavagiant, "그 파티의 새 사람도 받지 않는다")
World.firstClear(boss, { s3 })
World.firstClear(boss, { s4 })
eq(#fcDisk.lavagiant, 3, "셋째 파티까지")
eq(lastFirst(p6).n, 3, "알림 「3/3」")
expect(s3.hero.titles.fc_lavagiant and s4.hero.titles.fc_lavagiant, "둘째 · 셋째 파티도 칭호")
World.firstClear(boss, { s5 })
eq(#fcDisk.lavagiant, 3, "넷째 파티는 없다")
expect(not s5.hero.titles.fc_lavagiant, "넷째 파티는 칭호가 없다")
World.firstClear({ id = "lavagiant", name = "용암 거인", first = boss.first, dev = true }, { s5 })
eq(#fcDisk.lavagiant, 3, "퍼블리시하지 않은 보스(dev)는 셈하지 않는다")
-- 기록에 없는 캐릭터가 가진 칭호는 뺀다(Studio에서 시험한 것이 남지 않게)
Titles.give(s6.hero, "fc_lavagiant")
run(1.2)
expect(not s6.hero.titles.fc_lavagiant, "기록에 없는 사람의 「거인을 잠재운 자」는 빠진다")
expect(s1.hero.titles.fc_lavagiant, "기록에 있는 사람은 그대로")
local _ = p2
local __ = p3
local ___ = p4

-- ---- ⑦ 숯돌의 화로 창(client/lune/ui/coinWindow.luau)을 화면 없이 지어 본다 ----
local texts, buttons, icons, tabsMade, cellsMade = {}, {}, {}, {}, {}
local function frame(name)
	return { Name = name, Visible = true }
end
local COLOR = setmetatable({}, { __index = function(_, k)
	return k
end })
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	text = function(parent, value, x, y, width, opts)
		local t = { value = value, x = x, y = y, width = width, shown = true }
		function t.set(_, v)
			t.value = v
		end
		function t.color(_, c)
			t.tint = c
		end
		function t.show(_, on)
			t.shown = on
		end
		table.insert(texts, t)
		return t
	end,
	slot = function()
		return { frame = frame("Slot") }
	end,
	smallIcon = function()
		local l = { Visible = true }
		table.insert(icons, l)
		return l
	end,
	setWorldIcon = function(label, name)
		label.Visible = name ~= nil
		label.icon = name
	end,
	hit = function()
		return { Activated = { Connect = function() end } }
	end,
	button = function(parent, label, x, y, w, onClick, opts)
		local it = { frame = frame("Button"), text = label, x = x, w = w, click = onClick, enabled = true }
		function it.setEnabled(_, on)
			it.enabled = on
		end
		function it.setText(_, v) -- (2026-12-12 S726: 「계승」 → 「정말 계승?」)
			it.text = v
		end
		table.insert(buttons, it)
		return it
	end,
	-- (2026-12-11 S715: 탭 「교환 · 계승」 · 계승 칸 · 목록)
	tab = function(parent, label, x, y, onClick)
		local t = { frame = frame("Tab"), width = 40, text = label, click = onClick, on = false }
		function t.setOn(_, on)
			t.on = on
		end
		table.insert(tabsMade, t)
		return t
	end,
	group = function(parent, x, y, w, h, name)
		return frame(name or "Group")
	end,
	setCanvas = function(f, contentH) f.CanvasSize = UDim2.fromOffset(0, contentH) f.contentH = contentH end, -- (2026-12-28 S881)
	scroll = function()
		return frame("Scroll")
	end,
	line = function() end,
	M = { button = 24 },
})
MOCK("Client/lune/ui/itemCell", {
	icon = function(it)
		local u = it.u and Items.unique(it.u)
		return if u then u.icon else "w_spear"
	end,
	color = function()
		return "gold"
	end,
	label = function(it)
		return Items.name(it)
	end,
	size = function()
		return 40
	end,
	new = function(parent, x, y, onClick)
		local c = { frame = frame("Cell"), click = onClick }
		function c.set(_, it, opts)
			c.it, c.opts = it, opts
		end
		table.insert(cellsMade, c)
		return c
	end,
})
MOCK("Client/lune/ui/itemDetail", { show = function() end, hide = function() end })
local CW = req("Client/lune/ui/coinWindow")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local cw, chh = CW.size()
eq(cw, Layout.COINSHOP.w, "창의 폭 = 공방의 치수")
local hb = Hero.new(3, "reaper")
hb.level = 150
Bag.give(hb, set.core, 1)
Bag.give(hb, set.sub.id, 25)
Bag.give(hb, set.coin.id, 3)
local bagView = { gear = {}, use = {}, etc = {}, equip = {} }
for i = 1, Bag.size(hb) do
	bagView.etc[i] = hb.etc[i]
end
local sentItem = {}
local ctx = {
	me = function()
		return { level = 150, class = "reaper" }
	end,
	bag = function()
		return bagView
	end,
	send = function(...)
		table.insert(sentItem, { ... })
	end,
	ui = {},
}
local okB, view = pcall(CW.build, frame("Body"), ctx, cw, chh, "fireheart")
expect(okB, "창을 짓는다 " .. tostring(view))
if okB then
	view.refresh()
	eq(buttons[1].text, BossCoin.WORDS.make, "첫 줄 = 벼리기")
	expect(buttons[1].enabled, "심장핵 1 · 불씨핵 25 → 벼리기가 켜진다")
	buttons[1].click()
	expect(sentItem[1] and sentItem[1][2] == "coinMake" and sentItem[1][3] == "fireheart", "벼리기 = 서버에 coinMake(세트)")
	local names = {}
	for _, t in texts do
		if t.shown and typeof(t.value) == "string" then
			names[t.value] = true
		end
	end
	expect(names["화심 낫"] and not names["화심 창"], "리퍼에게는 화심 낫(남의 무기는 보이지 않는다)")
	expect(names["화심 투구"] and names["화심 장화"], "방어구 넷")
	expect(not buttons[2].enabled, "주화 셋으로는 무기(5)를 못 바꾼다")
	expect(buttons[3].enabled, "주화 셋으로 방어구(2)는 바꾼다")
	for _, t in texts do
		if t.width then
			expect((t.x or 0) + t.width <= cw + 1, "글은 창의 폭 안: " .. tostring(t.value))
		end
	end
	for _, b in buttons do
		expect(b.x + b.w <= cw + 1, "단추는 창의 폭 안")
	end
	view.destroy()
end

-- ---- ⑦ 흑월 주화(2026-11-27 사용자 "검은 심장의 잔재에서 별개로 심장핵이랑, 사냥하면서 나오는것도 다른데서 나와서 다른 코인을 만들어서 화심장비를 만들수있는곳도 따로 있어야지 … 메이플 루시드, 윌 이나 스우, 데미안 같은거야") ----
--  잔재는 거인의 심장핵을 주지 않는다 · 제 핵(검은 심장의 파편) · 제 사냥 핵(흑월 수정 — 잔재 둘레 사냥터 셋) · 제 주화(흑월 주화) · 제 곳(등롱 사당의 달불)에서 같은 화심 장비
do
	local bm = BossCoin.set("blackmoon")
	expect(bm ~= nil and bm.boss == "firstdragon" and bm.npc == "moonforge" and bm.gearOf == "fireheart", "흑월 주화 = 검은 심장의 잔재 · 등롱 사당의 달불 · 화심 장비")
	expect(bm.core ~= set.core and bm.sub.id ~= set.sub.id and bm.coin.id ~= set.coin.id, "핵 · 사냥 핵 · 주화가 모두 화심과 다르다")
	for _, id in { bm.core, bm.sub.id, bm.coin.id } do
		local g = Items.goods(id)
		expect(g ~= nil and g.tab == "etc" and g.icon == id, "기타 아이템 · 제 그림 " .. id)
	end
	eq(Items.data.NPCDO.moonforge, "coinshop", "등롱 사당의 달불 = 주화의 곳")
	local forge = nil
	for _, n in SCENES.scenes.r5b1.npcs or {} do
		if n.id == "moonforge" then
			forge = n
		end
	end
	expect(forge ~= nil and forge.stone == true, "달불은 등롱 사당(r5b1)의 그림 없는 자리(사당 그림 앞)")
	-- 잔재의 보상: 파편(노말 1 · 하드 2) · 거인의 심장핵은 없다
	local fd = Weekly.boss("firstdragon")
	for mode, n in { normal = 1, hard = 2 } do
		local rm, fh = 0, 0
		for _, g in fd.pay[mode].goods do
			if g.id == bm.core then
				rm += g.n
			elseif g.id == set.core then
				fh += g.n
			end
		end
		eq(rm, n, "잔재 " .. mode .. ": 검은 심장의 파편 " .. n)
		eq(fh, 0, "잔재 " .. mode .. ": 거인의 심장핵은 주지 않는다")
	end
	local lava = Weekly.boss("lavagiant")
	local lfh = 0
	for _, g in lava.pay.normal.goods do
		if g.id == set.core then
			lfh += g.n
		end
	end
	eq(lfh, 1, "용암 거인은 그대로 거인의 심장핵")
	-- 사냥 핵: 잔재 둘레의 사냥터 셋에서만
	for _, m in { "r5b2", "r5a5", "r5a7" } do
		local found = false
		for _, x in BossCoin.subsAt(m) do
			found = found or x.id == bm.sub.id
		end
		expect(found, "흑월 수정이 나오는 사냥터 " .. m)
	end
	for _, x in BossCoin.subsAt("r3d1") do
		expect(x.id ~= bm.sub.id, "화산 기슭에서는 흑월 수정이 나오지 않는다")
	end
	-- 맺기 · 교환: 같은 화심 장비를 흑월 주화로
	local hb = Hero.new(41, "riven")
	Bag.give(hb, bm.core, 1)
	Bag.give(hb, bm.sub.id, 20)
	Bag.give(hb, set.core, 3) -- (거인의 심장핵은 흑월 주화의 재료가 아니다)
	expect(BossCoin.make(hb, "blackmoon", 1) == true, "파편 1 + 흑월 수정 20 → 흑월 주화")
	eq(Bag.count(hb, bm.coin.id), 1, "흑월 주화 하나")
	eq(Bag.count(hb, set.core), 3, "거인의 심장핵은 그대로")
	local list = BossCoin.gear(bm, "riven")
	local fhList = BossCoin.gear(set, "riven")
	eq(#list, #fhList, "흑월 주화로 바꾸는 장비 = 화심 장비(같은 다섯)")
	expect(list[1] ~= nil and list[1].set == "fireheart", "같은 장비(세트 fireheart)")
	Bag.give(hb, bm.coin.id, 10)
	local spearU = nil
	for _, u in list do
		if u.slot == "weapon" then
			spearU = u
		end
	end
	local got2 = BossCoin.buy(hb, "blackmoon", spearU.id, Random.new(9))
	expect(got2 ~= nil and got2.u == spearU.id, "흑월 주화로 화심 무기를 받는다")
	eq(Bag.count(hb, bm.coin.id), 11 - spearU.cost, "주화를 값만큼 낸다")
	local hz = Hero.new(42, "riven")
	Bag.give(hz, set.coin.id, 10)
	local none, why = BossCoin.buy(hz, "blackmoon", spearU.id, Random.new(9))
	expect(none == nil and why ~= nil, "화심 주화로는 달불에서 바꾸지 못한다(흑월 주화가 든다)")
	local W2 = BossCoin.words(bm)
	expect(W2.title == "등롱 사당의 달불" and W2.make == "맺기" and W2.buy == BossCoin.WORDS.buy, "창의 말: 제 것이 먼저 · 없는 것은 숯돌의 화로의 말")
	-- 경매장: 파편 · 주화는 못 올린다 · 흑월 수정은 올린다(화심과 같다)
	expect(Items.goods(bm.core).bound == true and Items.goods(bm.coin.id).bound == true and Items.goods(bm.sub.id).bound ~= true, "파편 · 주화는 교환 불가 · 흑월 수정은 사고판다")
end

-- ---- ⑧ 170 · 190제 보스 장비 · 계승(2026-12-11 S715 — 사용자 "검은발톱은 170제 장비, 바람신지역은 180제장비, 단풍지역은 190제 장비 이렇게 보스들을 통해 만들수 있고,
--  로스트아크처럼 계승방식을 사용해서 계승할수있게 설계한다") ----
do
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	local fs, lf = BossCoin.set("frostcoin"), BossCoin.set("leafcoin")
	expect(fs ~= nil and not fs.gearOf and fs.stage == 170 and fs.boss == "blackclaw", "서리 주화 = 검은 발톱 · 제 장비(흑빙) · Lv.170")
	expect(lf ~= nil and not lf.gearOf and lf.stage == 190 and lf.boss == "blackhorn", "단풍 주화 = 검은 뿔 · 제 장비(홍엽) · Lv.190")
	local ws = BossCoin.set("windcoin") -- (2026-12-11 S719: 구름 군도의 보스 「풀려난 검은 날개」를 지어 게임에 넣었다 — 그 전에는 없었다)
	expect(ws ~= nil and not ws.gearOf and ws.stage == 180 and ws.boss == "blackwing", "바람 주화 = 검은 날개 · 제 장비(흑풍) · Lv.180")
	for _, st in { fs, ws, lf } do
		local list = BossCoin.gear(st, nil)
		eq(#list, 5 * NCLS, st.name .. ": 장비 = 부위 다섯 x 직업 수")
		-- 숨김 직업(궁수)도 제 무기 하나 + 제 방어구 넷 · 무기는 제 그림(다른 직업의 그림과 다르다)
		for _, hid in HIDDEN do
			local mine = BossCoin.gear(st, hid)
			eq(#mine, 5, st.name .. ": " .. hid .. "에게 보이는 것 = 제 무기 하나 + 제 방어구 넷")
			for _, u in mine do
				if u.slot == "weapon" then
					eq(u.icon, "u_" .. st.id .. "_weapon_" .. hid, st.name .. ": " .. hid .. "의 무기는 제 그림")
					expect(KITPIC.parts.pics.icons[u.icon] ~= nil and KITPIC.parts.icons.icons[u.icon] ~= nil, st.name .. ": " .. hid .. "의 무기 그림이 두 크기의 판에 있다")
				end
			end
		end
		for _, u in list do
			expect(u.stage == st.stage and u.bound and u.roll and u.who ~= nil and string.find(u.icon, "^u_" .. st.id) ~= nil, u.name .. " — 단계 · 교환 불가 · 굴림 · 직업 · 제 그림")
		end
		local G = Items.gearSet(st.id)
		expect(G ~= nil and #G.steps == 4, st.name .. ": 세트 효과 넷")
		eq(Items.data.NPCDO[st.npc], "coinshop", st.name .. "의 곳 = 주화의 곳")
		expect(BossCoin.words(st).note ~= BossCoin.WORDS.note, st.name .. ": 창의 안내가 제 장비의 것(화심이 아니다)")
	end
	local function u1(setId, slot, who)
		for _, u in Items.data.UNIQUES do
			if u.set == setId and u.slot == slot and u.who == who then
				return Items.makeUnique(u.id, Items.data.NORMAL)
			end
		end
		return nil
	end
	local function at(it, star)
		local c = table.clone(it)
		c.star = star
		return c
	end
	-- 세기: 앞 단계 22성 = 다음 단계 18성(보통 성능 — 2% 안)
	local fhW, fsW, lfW = u1("fireheart", "weapon", "riven"), u1("frostcoin", "weapon", "riven"), u1("leafcoin", "weapon", "riven")
	local a, b = Items.options(at(fhW, 22)).total.atk, Items.options(at(fsW, 18)).total.atk
	expect(math.abs(a - b) / a < 0.02, ("무기: 화심 22성 %d ≈ 흑빙 18성 %d"):format(a, b))
	local fhH, fsH = u1("fireheart", "hat", "riven"), u1("frostcoin", "hat", "riven")
	local c, d = Items.options(at(fhH, 22)).total.stat, Items.options(at(fsH, 18)).total.stat
	expect(math.abs(c - d) / c < 0.02, ("투구 올스탯: 화심 22성 %d ≈ 흑빙 18성 %d"):format(c, d))
	expect(Items.options(at(lfW, 0)).total.atk > Items.options(at(fsW, 0)).total.atk, "같은 별이면 홍엽 > 흑빙")
	local wsW = u1("windcoin", "weapon", "riven")
	expect(Items.options(at(wsW, 0)).total.atk > Items.options(at(fsW, 0)).total.atk and Items.options(at(lfW, 0)).total.atk > Items.options(at(wsW, 0)).total.atk, "같은 별이면 흑빙 < 흑풍 < 홍엽")
	-- 하드의 완제: 검은 발톱 = 흑빙 · 검은 뿔 = 홍엽 · 용암 거인 = 화심 그대로
	for boss, want in { blackclaw = "frostcoin", blackwing = "windcoin", blackhorn = "leafcoin", lavagiant = "fireheart" } do
		local bb = Weekly.boss(boss)
		local seen, n = {}, 0
		for i = 1, 60 do
			for _, it in Weekly.rollMore(bb, "hard", Random.new(i), 100, { "riven" }) do
				local s = Items.unique(it.u).set
				if not seen[s] then
					seen[s] = true
					n += 1
				end
			end
		end
		expect(seen[want] == true and n == 1, boss .. " 하드의 완제 = " .. want .. "만")
	end
	-- 계승
	local h = Hero.new(51, "riven")
	h.level = 190
	h.money = 200000000
	local function put(it)
		Bag.add(h, it)
		return it
	end
	local src = put(at(fhW, 22))
	local dst = put(at(fsW, 0))
	local info, why = BossCoin.inheritInfo(h, src, dst)
	expect(info ~= nil and why == nil and info.star == 18 and not info.same, ("화심 22성 → 흑빙 18성(별은 줄고 세기는 같다): %s %s"):format(tostring(info and info.star), tostring(why)))
	eq(info and info.money, 50000000, "값 = 흑빙 ★18의 달돈")
	local beforeAtk = Items.options(src).total.atk
	local got, gotWhy = BossCoin.inherit(h, src.id, dst.id)
	expect(got ~= nil and got.star == 18, "계승했다 — 흑빙 창 ★18 " .. tostring(gotWhy))
	expect(Bag.find(h, src.id) == nil, "옮길 장비는 사라졌다")
	eq(h.money, 200000000 - 50000000, "달돈을 냈다")
	-- 계승 값(2026-12-13 S737 — 사용자 "너무 적잖아 어느정도 달돈 소각역할도해야해"): 옮긴 뒤의 별 · 받을 장비의 단계가 높을수록 비싸다
	for stage, row in {
		[150] = { [1] = 700000, [10] = 700000, [12] = 2100000, [15] = 8400000, [17] = 17500000, [18] = 35000000, [22] = 70000000 },
		[170] = { [1] = 1000000, [10] = 1000000, [11] = 3000000, [13] = 6000000, [14] = 6000000, [15] = 12000000, [16] = 12000000, [17] = 25000000, [18] = 50000000, [19] = 70000000, [20] = 100000000, [22] = 100000000 },
		[180] = { [14] = 7200000, [15] = 14400000, [17] = 30000000, [18] = 60000000, [22] = 120000000 },
		[190] = { [9] = 1400000, [14] = 8400000, [15] = 16800000, [17] = 35000000, [18] = 70000000, [22] = 140000000 },
	} do
		for star, want in row do
			eq(BossCoin.inheritCost(stage, star), want, ("계승 값 — Lv.%d 장비 ★%d"):format(stage, star))
		end
		for star = 2, 22 do
			expect(BossCoin.inheritCost(stage, star) >= BossCoin.inheritCost(stage, star - 1), ("별이 높을수록 싸지지 않는다 Lv.%d ★%d"):format(stage, star))
		end
	end
	for _, set in BossCoin.DATA.sets do
		expect((BossCoin.INHERIT.money.stage or {})[tostring(set.stage)] ~= nil, "모든 보스 주화 장비의 단계에 계승 값이 있다: " .. tostring(set.stage))
	end
	expect(Items.options(got).total.atk >= beforeAtk, "세기는 줄지 않았다")
	-- 같은 단계 = 별 그대로
	local s2 = put(at(fhW, 17))
	local d2 = put(at(fhW, 3))
	local i2 = BossCoin.inheritInfo(h, s2, d2)
	expect(i2 ~= nil and i2.star == 17 and i2.same, "화심 17성 → 화심: 17성 그대로")
	-- 안 되는 것들
	local W = BossCoin.IWORDS.why
	local _, w1 = BossCoin.inheritInfo(h, put(at(fsW, 20)), put(at(fhW, 0)))
	eq(w1, W.down, "높은 단계 → 낮은 단계는 안 된다")
	local _, w2 = BossCoin.inheritInfo(h, put(at(fhW, 5)), put(at(fsW, 9)))
	eq(w2, W.star, "옮길 장비의 별이 낮으면 안 된다")
	local _, w3 = BossCoin.inheritInfo(h, put(at(fhW, 20)), put(at(fsH, 0)))
	eq(w3, W.slot, "부위가 다르면 안 된다")
	local _, w4 = BossCoin.inheritInfo(h, put(at(fhW, 20)), put(at(u1("frostcoin", "weapon", "axion"), 0)))
	eq(w4, W.cls, "직업이 다르면 안 된다")
	local _, w5 = BossCoin.inheritInfo(h, put(at(fhW, 20)), put(Items.make("weapon", 170, Items.data.NORMAL, "riven")))
	eq(w5, W.boss, "사냥 장비로는 안 된다(보스 장비끼리만 — 대장장이의 별 옮기기는 없다)")
	local _, w6 = BossCoin.inheritInfo(h, put(at(fhW, 22)), put(at(fsW, 18)))
	eq(w6, W.strong, "받을 장비가 이미 그만큼 세면 안 된다")
	local lockSrc = put(at(fhW, 20))
	lockSrc.lock = true
	local _, w7 = BossCoin.inheritInfo(h, lockSrc, put(at(fsW, 0)))
	eq(w7, W.locked, "잠긴 장비는 안 된다")
	local wornSrc = put(at(fhW, 20))
	local wornDst = put(at(fsW, 0))
	Bag.equip(h, wornDst.id)
	local _, w8 = BossCoin.inheritInfo(h, wornSrc, wornDst)
	eq(w8, W.worn, "장착한 장비는 벗고 한다")
	local poor = Hero.new(52, "riven")
	poor.money = 100
	local ps, pd = at(fhW, 20), at(fsW, 0)
	Bag.add(poor, ps)
	Bag.add(poor, pd)
	local _, w9 = BossCoin.inherit(poor, ps.id, pd.id)
	eq(w9, W.money, "달돈이 모자라면 안 된다")
	expect(Bag.find(poor, ps.id) ~= nil and pd.star == 0, "안 됐으면 아무것도 바뀌지 않는다")
	expect(Items.transfer == nil and Bag.transfer == nil, "대장장이의 별 옮기기는 여전히 없다(2026-10-15)")
	-- 강화권 표시(교환 불가)도 옮긴다
	local ts, td = put(at(fhW, 17)), put(at(fsW, 0))
	ts.nt = true
	h.money = 200000000
	local tgot = BossCoin.inherit(h, ts.id, td.id)
	expect(tgot ~= nil and tgot.nt == true, "강화권으로 올린 별의 교환 불가 표시도 옮긴다")
	-- 창: 탭 「교환 · 계승」 · 계승 탭에서 두 칸을 고르면 「계승」이 켜지고 서버에 inherit(세트, 옮길, 받을)
	texts, buttons, tabsMade, cellsMade = {}, {}, {}, {}
	local hc = Hero.new(53, "riven")
	hc.level = 190
	local cs, cd = at(fhW, 22), at(fsW, 0)
	Bag.add(hc, cs)
	Bag.add(hc, cd)
	local bv = { gear = {}, use = {}, etc = {}, equip = {} }
	for i = 1, Bag.size(hc) do
		bv.gear[i] = hc.gear[i]
	end
	local sent2, ui2 = {}, {}
	local ctx2 = {
		me = function()
			return { level = 190, class = "riven", money = 200000000 }
		end,
		bag = function()
			return bv
		end,
		send = function(...)
			table.insert(sent2, { ... })
		end,
		ui = ui2,
	}
	local okW, v2 = pcall(CW.build, frame("Body"), ctx2, cw, chh, "frostcoin")
	expect(okW, "계승이 든 창을 짓는다 " .. tostring(v2))
	if okW then
		v2.refresh()
		expect(#tabsMade == 2 and tabsMade[1].text == BossCoin.IWORDS.tabBuy and tabsMade[2].text == BossCoin.IWORDS.tab, "탭 둘 「교환 · 계승」")
		tabsMade[2].click()
		local choice = {}
		for _, cl in cellsMade do
			if cl.it then
				table.insert(choice, cl)
			end
		end
		expect(#choice >= 2, "가방의 보스 장비가 목록에 보인다")
		CW.pick(ui2, cs)
		CW.pick(ui2, cd)
		v2.refresh()
		local go = nil
		for _, bt in buttons do
			if bt.text == BossCoin.IWORDS.go then
				go = bt
			end
		end
		expect(go ~= nil and go.enabled, "두 칸을 고르면 「계승」이 켜진다")
		local lines = CW.inheritLines(cs, cd, 200000000)
		eq(lines[4], "달돈 5000만 (가진 것 2억)", "값 줄 — 짧게")
		local few, can, red = CW.inheritLines(cs, cd, 49999999)
		expect(few[4] == "달돈 5000만 (가진 것 4900만)" and not can and red == BossCoin.IWORDS.why.money, "조금 모자라면 가진 것을 내림해 적는다(값과 같은 글이 되지 않게): " .. few[4])
		local none = CW.inheritLines(cs, cd, 0)
		eq(none[4], "달돈 5000만 (가진 것 0)", "하나도 없을 때")
		eq(lines[1], Format.fill(BossCoin.IWORDS.stars, { a = 0, b = 18 }), "「받을 장비 ★0 → ★18」")
		-- 경고(2026-12-12 S726 — 사용자 "계승할때 경고줘야지 별만옮겨진다고"): 두 칸을 고르면 붉게 · 한 번 누르면 「정말 계승?」 · 3초 안에 다시 눌러야 보낸다
		local IW = BossCoin.IWORDS
		local function lineOf(value)
			for _, t in texts do
				if t.value == value then
					return t
				end
			end
			return nil
		end
		expect(IW.warn ~= nil and string.find(IW.warn, "별만", 1, true) ~= nil and IW.sure ~= nil and IW.sureLine ~= nil, "경고의 말이 자료에 있다(공방 design/bosscoin.js)")
		local warnLine = lineOf(IW.warn)
		expect(warnLine ~= nil and warnLine.tint == "red", "두 칸을 고르면 붉게 「" .. tostring(IW.warn) .. "」")
		if go then
			go.click()
		end
		eq(#sent2, 0, "한 번 누르면 아직 보내지 않는다")
		eq(go and go.text, IW.sure, "한 번 누르면 단추가 「정말 계승?」")
		local sureLine = lineOf(IW.sureLine)
		expect(sureLine ~= nil and sureLine.tint == "red", "줄이 「… 3초 안에 한 번 더 누르면 계승한다」(붉게)")
		-- 3초가 지나면 처음으로
		advance(CW.SURE_WAIT + 0.2)
		eq(go and go.text, IW.go, "3초가 지나면 단추가 다시 「계승」")
		expect(lineOf(IW.warn) ~= nil, "줄도 다시 「별만 옮긴다 …」")
		if go then
			go.click()
		end
		eq(#sent2, 0, "3초가 지난 뒤의 누름은 다시 첫 누름")
		-- 다른 장비를 고르면 처음으로
		CW.pick(ui2, cd)
		CW.pick(ui2, cd)
		v2.refresh()
		eq(go and go.text, IW.go, "받을 장비를 내렸다 다시 올리면 「계승」부터")
		if go then
			go.click()
		end
		advance(1)
		if go then
			go.click()
		end
		local last = sent2[#sent2]
		eq(#sent2, 1, "3초 안에 두 번 눌러야 한 번 보낸다")
		expect(last and last[2] == "inherit" and last[3] == "frostcoin" and last[4] == cs.id and last[5] == cd.id, "계승 = 서버에 inherit(세트, 옮길, 받을)")
		eq(go and go.text, IW.go, "보낸 뒤 단추는 다시 「계승」")
		v2.destroy()
	end
end
