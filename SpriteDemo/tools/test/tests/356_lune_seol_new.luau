-- 「설날 대축제」를 새로(2026-12-30 S916 — 사용자 "설날이벤트는 미니게임들 다 개선해야한다 … 널뛰기는 삭제하고 / 윷놀이는 에셋 다 입혀서 재밋게 … / 그리고 여정도 설날여정이 새로 시작되어야하는거야 /
--  눈치우기도 새로 버프진행이 생기는거고 새로운 버프가 생기는거고 / 패스도 손보고  보상들도 다 개선하고"). 민속놀이의 셈 = 304 · 화면 = 305 · 306 · 윷놀이 = 247 · 248 · 인사 = 314 · 315
--  ① 설날 여정: 다섯 장이 12월 31일부터 · 그 축제에 한 것만 센다 · 합 · 점수의 미션 · 받기 · 저장 · 눈꽃 여정도 그대로 이어진다
--  ② 눈 치우기: 둘째 축제의 누적이 0번부터 · 새 버프 다섯이 실제로 붙는다(달돈 · 드롭률 · 일반 몬스터 피해) · 첫눈 버프를 잃지 않는다 · 엽전도 받는다
--  ③ 보상: 의자 · 염색 · 무기 스킨을 진짜로 받는다 · 공짜로 받는 것은 교환할 수 없다 · 이름과 그림이 있다 · 사흘째 주에 시작해도 끝까지 닿는다 ④ 등급은 새로 0점부터
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local More = Winter.More
local Folk = req("ReplicatedStorage/shared/lune/sim/folk")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Days = req("ReplicatedStorage/shared/lune/sim/days")
local PARTS = req("ReplicatedStorage/shared/lune/data/kit.generated").parts
local D = Winter.DATA
local YEOP = Winter.COIN2
local function at(y: number, m: number, d: number, h: number?): number
	return Days.at({ y, m, d }, 9) + (h or 12) * 3600
end
local DEC, JAN = at(2026, 12, 20), at(2027, 1, 10)
local function person()
	local acct = Account.new()
	acct.wn = Winter.new()
	local h = Hero.new(1, "riven")
	return acct, h, acct.wn
end
local SEOL = {}
for _, ch in D.journey.chapters do
	if ch.phase == 2 then
		table.insert(SEOL, ch)
	end
end

-- ---------- ① 설날 여정 ----------
eq(#SEOL, 5, "설날 여정 = 다섯 장")
do
	local old = 0
	for _, ch in D.journey.chapters do
		old += if ch.phase == nil then 1 else 0
	end
	eq(old, 5, "눈꽃 여정 다섯 장도 그대로 있다")
	local acct, h, wn = person()
	-- 첫눈 축제에 한 것은 설날 여정에 들지 않는다
	Winter.count(wn, "kill", 9000, DEC)
	Winter.count(wn, "daily", 30, DEC)
	Winter.count(wn, "boss", 5, DEC)
	eq(#Winter.journeyTick(wn, 1, { level = 50 }, DEC), 0, "첫눈 축제에는 설날 여정이 없다")
	eq(#Winter.journeyTick(wn, 1, { level = 50 }, JAN), 0, "축제가 바뀌어도 그 전에 한 것은 세지 않는다(새로 시작)")
	eq(Winter.journeyReady(wn, JAN, 2), 0, "받을 것도 없다")
	-- 합의 미션: 모자라면 아직 · 채우면 그 자리에서
	Winter.count(wn, "kill", 1499, JAN)
	local v = Winter.view(wn, acct, 1, JAN)
	eq(v.jr.have.s2_kill, 1499, "화면에 지금까지의 수가 간다")
	eq(#Winter.journeyTick(wn, 1, { level = 50 }, JAN), 0, "1499마리 = 아직")
	Winter.count(wn, "kill", 1, JAN)
	local done = Winter.journeyTick(wn, 1, { level = 50 }, JAN)
	expect(#done == 1 and done[1].id == "s2_kill", "1500마리 = 미션 완료")
	eq(Winter.missionPhase("s2_kill"), 2, "설날 여정의 미션")
	eq(Winter.missionPhase("lv10"), 1, "눈꽃 여정의 미션")
	eq(#Winter.journeyTick(wn, 1, { level = 50 }, JAN), 0, "두 번 알리지 않는다")
	-- 다른 일을 적을 때도 바로 찬다(일일 의뢰를 끝내면 10초를 기다리지 않는다)
	Winter.count(wn, "daily", 7, JAN)
	local got = Winter.journeyMark(wn, "daily", nil, nil, nil, nil, JAN)
	local ids = {}
	for _, m in got do
		ids[m.id] = true
	end
	expect(ids.s2_daily, "일일 의뢰 7개 = 그 자리에서 완료")
	-- 점수의 미션
	Folk.rec(wn).s.jegi = Folk.DEF.jegi.master - 1
	eq(#Winter.journeyTick(wn, 1, { level = 50 }, JAN), 0, "1점 모자라면 아직")
	Folk.rec(wn).s.jegi = Folk.DEF.jegi.master
	local d2 = Winter.journeyTick(wn, 1, { level = 50 }, JAN)
	expect(#d2 == 1 and d2[1].id == "s4_jegi", "한 판에 " .. Folk.DEF.jegi.master .. "점 = 미션 완료")
	-- 받기: 칸 하나씩 · 엽전이 들어온다 · 한 번만
	local n = Winter.journeyClaim(wn, acct, h, JAN, 1, "m:s2_kill")
	eq(n, 1, "미션 하나를 받는다")
	eq(Bag.count(h, YEOP), 100, "엽전 100")
	eq(Winter.journeyClaim(wn, acct, h, JAN, 1, "m:s2_kill"), 0, "두 번 받지 못한다")
	eq(select(2, Winter.journeyClaim(wn, acct, h, JAN, 1, "c:s2")), "none", "장의 미션을 다 받기 전에는 장 보상이 없다")
	-- 저장하고 되살리기
	local back = Winter.unpack(Winter.pack(wn))
	eq(back.jr.n.kill, 1500, "합도 저장된다")
	expect(back.jr.done.s4_jegi and back.jr.got.s2_kill, "다 한 것 · 받은 것도")
	eq(Winter.unpack({ id = D.id, jr = { n = { kill = -5, daily = "x", nope = 3 } } }).jr.n.kill, nil, "망가진 수는 버린다")
end
-- 다섯 장을 끝까지: 모든 미션을 채우고 모두 받는다
do
	local acct, h, wn = person()
	h.level = 100
	Bag.unlockAll = Bag.unlockAll
	for _, ch in SEOL do
		for _, m in ch.missions do
			if m.k == "sum" then
				local have = wn.jr.n[m.what] or 0
				if have < m.n then
					Winter.sum(wn, m.what, m.n - have, JAN)
				end
			elseif m.k == "score" then
				Folk.rec(wn).s[m.id2] = m.n
			elseif m.k == "folk" then
				Winter.journeyMark(wn, "folk", m.id2, nil, nil, nil, JAN)
			else
				expect(false, m.id .. ": 설날 여정에 레벨 · 전직 같은 미션이 있다(누구나 할 수 있어야 한다)")
			end
		end
	end
	Winter.journeyTick(wn, 1, { level = 100 }, JAN)
	for i, ch in SEOL do
		for _, m in ch.missions do
			eq(Winter.journeyClaim(wn, acct, h, JAN, 1, "m:" .. m.id), 1, i .. "장 " .. m.id .. " 받기")
		end
		eq(Winter.journeyClaim(wn, acct, h, JAN, 1, "c:" .. ch.id), 1, i .. "장 보상 받기")
	end
	local c = acct.bm
	expect(c.pets.pet_sl_magpie, "1장: 펫 까치")
	expect(c.bubbles.bub_bangpae, "2장: 방패연 말풍선")
	expect(c.chairs and c.chairs.chair_tteokguk, "3장: 의자 「떡국 밥상」")
	expect(c.horns and c.horns.horn_lantern, "4장: 「청사초롱 염색」")
	expect(c.mounts.mount_sl_kite, "5장: 탈것")
	expect(h.titles.seoltrip and h.titles.seolsun, "칭호 둘")
	expect(Cash.setHorn(acct, "horn_lantern", h) == true and h.horn == "horn_lantern", "받은 염색을 장착한다")
	-- 저장(계정의 유료 칸)에서도 남는다
	local again = Account.unpack(Account.pack(acct))
	expect(again.bm.chairs.chair_tteokguk and again.bm.horns.horn_lantern, "다시 들어와도 의자 · 염색이 있다")
end

-- ---------- ② 눈 치우기 ----------
do
	local H, P2 = D.hunt, D.hunt.p2
	local acct, h, wn = person()
	-- 첫눈 축제에 열 번 치웠다
	wn.hunt.all = 10
	Winter.apply(wn, h, 1, DEC)
	expect(h.wnXp == 0.05 and h.wnDust ~= nil and h.wnMoney == nil and h.wnDrop == nil and h.wnMob == nil, "첫눈 축제의 버프만")
	Winter.apply(wn, h, 1, JAN)
	expect(h.wnDust ~= nil and h.wnXp ~= nil, "둘째 축제가 되어도 첫눈에서 연 버프는 그대로다")
	eq(wn.hunt.all2, 0, "설날의 누적은 0번부터")
	local line, total = Winter.buffLine(wn.hunt, 2)
	expect(line == P2.buffs and total == 0, "둘째 축제의 화면은 새 사다리")
	expect(Winter.buffLine(wn.hunt, 1) == H.buffs, "첫눈 축제의 화면은 그 사다리")
	-- 한 번: 눈꽃 + 엽전 + 쿠폰
	Winter.killed(wn, H.perStep, JAN)
	local coin, bad, opened, yeop = Winter.huntClaim(wn, acct, h, JAN, 1)
	expect(coin == H.coin and bad == nil and #opened == 0 and yeop == P2.coin2, "한 번 치우면 눈꽃 " .. H.coin .. " + 엽전 " .. P2.coin2)
	eq(Bag.count(h, YEOP), P2.coin2, "엽전이 가방에")
	eq(Bag.count(h, "bm_exp_nt"), 1, "경험치 쿠폰 1")
	expect(wn.hunt.all == 11 and wn.hunt.all2 == 1, "두 누적이 함께 오른다(잃는 것이 없다)")
	eq(wn.jr.n.hunt, 1, "설날 여정에도 센다")
	-- 버프가 차례로 열리고 실제로 붙는다
	local seen = {}
	for i, b in P2.buffs do
		wn.hunt.all2 = b.at - 1
		wn.hunt.kills, wn.hunt.got = H.perStep, 0
		local _, _, op = Winter.huntClaim(wn, acct, h, JAN, 1)
		expect(#op == 1 and op[1] == b, ("%d번째에 「%s」가 열린다"):format(b.at, Winter.buffText(b)))
		seen[Winter.buffText(b)] = true
		expect(i == 1 or b.at > P2.buffs[i - 1].at, "차례로")
	end
	Winter.apply(wn, h, 1, JAN)
	expect(math.abs(h.wnMoney - 1.1) < 1e-9 and math.abs(h.wnDrop - 0.1) < 1e-9 and math.abs(h.wnMob - 1.1) < 1e-9, "달돈 +10% · 드롭률 +10% · 일반 몬스터 피해 +10%")
	expect(h.wnXp >= 0.15 and h.wnBoss ~= nil, "사냥 경험치는 첫눈 +5%에 설날 +10%가 더해진다")
	h.dropLeft, h.passDrop = 0, 0
	eq(Cash.dropMul(h), 1.1, "드롭률의 셈에 들어간다")
	-- 끝까지 네 주(한 주 다섯 번)에 닿는다
	expect(P2.buffs[#P2.buffs].at <= 4 * H.steps, "3주차에 시작해도 마지막 버프까지 닿는다")
	-- 이벤트가 끝나면 모두 사라진다
	Winter.apply(wn, h, 1, at(2027, 2, 12))
	expect(h.wnMoney == nil and h.wnDrop == nil and h.wnMob == nil and h.wnXp == nil, "이벤트가 끝나면 없다")
	local back = Winter.unpack(Winter.pack(wn))
	eq(back.hunt.all2, wn.hunt.all2, "설날의 누적도 저장된다")
	-- 방: 보통 몬스터에게 +10% · 보스에게는 아니다
	local Room = req("ReplicatedStorage/shared/lune/sim/room")
	local fake = { scene = {} }
	h.wnMob = 1.1
	eq(Room.bossMul(fake, h, { def = {} }), 1.1, "보통 몬스터에게 주는 피해 +10%")
	h.wnBoss = nil
	local b1 = Room.bossMul(fake, h, { def = { boss = true } })
	h.wnMob = nil
	eq(Room.bossMul(fake, h, { def = { boss = true } }), b1, "보스에게는 붙지 않는다")
	eq(Room.bossMul(fake, h, { def = {} }), 1, "버프가 없으면 그대로")
end

-- ---------- ③ 보상 ----------
do
	-- 공짜로 받는 것 가운데 경매장에 올릴 수 있는 것이 없다(드롭률 쿠폰 · 상자는 전부터 그대로 — 사용자가 정한 것은 경험치 쿠폰 · 윤슬 조각)
	local function free(list, where: string)
		for _, r in list do
			if r.k == "item" then
				expect(r.id ~= "bm_exp" and r.id ~= "yunseul", where .. ": 공짜 보상의 " .. r.id .. "는 교환할 수 없는 것이어야 한다")
				expect(Items.goods(r.id) ~= nil, where .. ": 있는 물건 — " .. r.id)
			end
			expect(Winter.partText(r) ~= "" and (r.id == nil or not string.find(Winter.partText(r), tostring(r.id), 1, true)), where .. ": 이름이 있다 — " .. Winter.partText(r))
			if r.k ~= "title" and r.k ~= "gear" then
				local icon = Winter.partIcon(r, 60)
				expect(icon ~= nil and PARTS.pics.icons[icon] ~= nil, where .. ": 그림이 있다 — " .. tostring(icon))
			end
		end
	end
	for _, ch in SEOL do
		free(ch.give, ch.name)
		for _, m in ch.missions do
			free(m.give, m.name)
		end
	end
	local P = D.pass.phases[2]
	for k = 1, D.pass.steps do
		free(P.free[k], "설날 패스 무료 " .. k)
		for _, r in P.free[k] do
			expect(r.k ~= "potion" and r.id ~= "scroll_return", "설날 패스에 물약 · 귀환 주문서 칸이 없다(" .. k .. ")")
		end
	end
	eq(P.paid[20][1].id, "wskin_saekdong", "설날 패스 프리미엄의 끝 = 색동 무기")
	-- 프리미엄의 끝을 진짜로 받는다
	local acct, h, wn = person()
	Winter.premiumOf(wn, JAN)
	wn.pass.pts, wn.pass.prem = D.pass.steps * D.pass.per, true
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 20 }), 1, "20단계 프리미엄 받기")
	expect(acct.bm.wskins.wskin_saekdong, "무기 스킨이 계정에 들어온다")
	expect(Cash.setWskin(acct, "wskin_saekdong", h) == true and h.wskin == "wskin_saekdong", "장착한다")
	-- 상자에서는 나오지 않고 · 거래할 물건도 없다
	for bid, b in req("ReplicatedStorage/shared/lune/data/bm.generated").boxes do
		for _, e in b.pool do
			local id = e[1] or e.id
			expect(id ~= "wskin_saekdong" and id ~= "horn_lantern" and id ~= "chair_tteokguk", "뽑기 상자 " .. tostring(bid) .. "에서 나오지 않는다")
		end
	end
	for _, id in { "wskin_saekdong", "horn_lantern", "chair_tteokguk" } do
		eq(Items.goods("bm_cos_" .. id), nil, id .. ": 경매장에 올릴 물건으로 꺼낼 수 없다")
	end
	-- 장터: 강화권은 하나만
	local wn2 = Winter.new()
	local a2 = Account.new()
	a2.wn = wn2
	local h2 = Hero.new(1, "riven")
	Bag.give(h2, YEOP, 40000)
	expect(Winter.buy(wn2, a2, h2, "sl_star", JAN), "장터에서 17성 강화권을 산다")
	expect(not Winter.buy(wn2, a2, h2, "sl_star", JAN), "한 계정에 하나")
	eq(Bag.count(h2, YEOP), 22000, "값은 한 번만")
end

-- ---------- ④ 등급은 새로 ----------
do
	local _, _, wn = person()
	for _, ch in D.journey.chapters do
		if ch.phase == nil then
			for _, m in ch.missions do
				wn.jr.got[m.id], wn.jr.done[m.id] = true, true
			end
		end
	end
	expect(More.points(wn, 1) > 0, "눈꽃 여정의 점수는 첫눈 등급에")
	eq(More.points(wn, 2), 0, "복 등급은 0점부터")
	wn.jr.got.fk_jegi = true
	eq(More.points(wn, 2), More.DATA.rank.journey, "설날 여정의 미션 하나 = " .. More.DATA.rank.journey .. "점")
end
