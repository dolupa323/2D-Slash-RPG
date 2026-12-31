-- 2026-12-31 S926 — 사용자 "17성 강화권은 엄청 비싸야해  이벤트 꼬박꼬박 참여해야 모은 엽전 절반넘게 써야할정도 / 그리고 설날패스 이미 구매한사람은 잘 적용되는거지?"
--  ① 「140제 17성 확정 강화권」의 값 = 여섯 주를 빠짐없이 했을 때 모이는 엽전의 반을 넘는다(보상을 고쳐 엽전이 늘면 여기서 걸린다) · 그래도 축제의 3주차에 시작해 닿을 수 있다 · 계정에 하나
--  ② 옛 판(12-31 0시의 S903)에서 설날 패스를 산 계정: 프리미엄 · 점수 · 사냥 경험치 덤이 그대로 · 이미 받은 칸도 새 보상을 한 번 받는다 · 두 번은 아니다 · 다른 장(첫눈 패스)은 건드리지 않는다
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local More = Winter.More
local Folk = req("ReplicatedStorage/shared/lune/sim/folk")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Days = req("ReplicatedStorage/shared/lune/sim/days")
local Seolday = req("ReplicatedStorage/shared/lune/data/seol.generated")
local D, M = Winter.DATA, More.DATA
local YEOP = Winter.COIN2
local function at(y: number, m: number, d: number, h: number?): number
	return Days.at({ y, m, d }, 9) + (h or 12) * 3600
end
local JAN = at(2027, 1, 2)
local function yeop(give): number
	local n = 0
	for _, g in give or {} do
		n += if g.id == YEOP then g.n else 0
	end
	return n
end

-- ---------- ① 값 ----------
do
	local star
	for _, item in D.shop do
		if item.id == "sl_star" then
			star = item
		end
	end
	expect(star and star.goods == "ticket_star17" and star.limit == 1 and star.per == nil, "강화권은 축제 내내 계정에 하나")
	-- weeks = 하는 주의 수(끝에서부터) · folk = 민속놀이 한 판의 엽전 · yut = 윷놀이 한 판 · 나머지는 모두 채운다
	local function total(weeks: number, folk: number, yut: number): number
		local mul = 0
		for i = 0, weeks - 1 do
			mul += if i == 0 then 2 else 1 -- (끝 주 = 엽전 2배)
		end
		eq(More.yeopMul(at(2027, 2, 6)), 2, "끝 주는 엽전 2배")
		local n = mul * 7 * (#Folk.DATA.games * Folk.DATA.daily * folk + Folk.DATA.yut.daily * yut) -- 놀이
		n += mul * D.hunt.steps * D.hunt.p2.coin2 -- 눈 치우기
		n += weeks * M.zone.cap -- 엽전 사냥터
		n += weeks * yeop(M.stamp2) -- 주간 도장
		for _, s in M.stamps[2] do
			n += yeop(s.give)
		end
		for _, t in M.rank.tiers[2] do
			n += yeop(t.give)
		end
		for _, g in M.daljip.gifts do
			n += yeop(g)
		end
		for i = 1, M.cal.ns[2] do
			n += yeop(M.cal.big[2][tostring(i)] or M.cal.big[2][i] or M.cal.each2)
		end
		for _, step in D.pass.phases[2].free do
			n += yeop(step)
		end
		for _, ch in D.journey.chapters do
			if ch.phase == 2 then
				n += yeop(ch.give)
				for _, m in ch.missions do
					n += yeop(m.give)
				end
			end
		end
		for _, g in Seolday.day.gifts do
			n += yeop(g.give)
		end
		return n
	end
	local all, late = total(6, 15, 40), total(4, 15, 40)
	print(("    여섯 주를 빠짐없이 = 엽전 %d · 3주차에 시작 = %d · 강화권 = %d(%d%%)"):format(all, late, star.cost, math.floor(star.cost / all * 100)))
	expect(star.cost > all / 2, "강화권의 값은 빠짐없이 모은 엽전의 반을 넘는다")
	expect(star.cost > total(6, 30, 60) / 2, "놀이를 잘해 더 모은 사람에게도 반을 넘는다")
	expect(star.cost <= late, "3주차에 시작해도 빠짐없이 하면 닿는다")
	for _, item in D.shop do
		expect(item.cur ~= "coin2" or item == star or item.cost * 5 < star.cost, "장터에서 가장 비싸다: " .. item.id)
	end
	-- 사 본다: 하나 모자라면 못 산다 · 딱 맞으면 산다 · 둘은 못 산다(엽전은 한 칸 9999개 — 여러 칸에서 빠진다)
	local acct = Account.new()
	acct.wn = Winter.new()
	local h = Hero.new(1, "riven")
	Bag.give(h, YEOP, star.cost - 1)
	expect(not Winter.buy(acct.wn, acct, h, "sl_star", JAN), "하나 모자라면 못 산다")
	eq(Bag.count(h, YEOP), star.cost - 1, "못 샀으면 엽전도 그대로")
	Bag.give(h, YEOP, 1 + star.cost)
	expect(Winter.buy(acct.wn, acct, h, "sl_star", JAN), "모으면 산다")
	eq(Bag.count(h, "ticket_star17"), 1, "강화권 하나")
	eq(Bag.count(h, YEOP), star.cost, "값만큼 빠졌다")
	expect(not Winter.buy(acct.wn, acct, h, "sl_star", JAN), "한 계정에 하나")
	eq(Bag.count(h, YEOP), star.cost, "두 번째는 빠지지 않는다")
end

-- ---------- ② 옛 판에서 산 설날 패스 ----------
do
	-- 옛 판이 적은 그대로(sim/winter.luau packPass — rv가 없다): 600점 = 10단계 · 무료 1 ~ 7과 9 · 프리미엄 1 ~ 5와 10을 받았다
	local old = Winter.pack(Winter.new())
	old.pass = { wk = 10, c = {}, wp = 600, pts = 1200, free = 20, paid = 18, fx = {}, px = { 20 }, prem = true }
	old.pass2 = { wk = Winter.weekOf(JAN), c = { daily = 7, kill = 2000 }, wp = 600, pts = 600, free = 7, paid = 5, fx = { 9 }, px = { 10 }, prem = true }
	old.jr.n, old.hunt.all2 = nil, nil
	local acct = Account.new()
	acct.wn = Winter.unpack(old)
	local wn = acct.wn
	local h = Hero.new(1, "riven")
	Winter.premiumOf(wn, JAN)
	expect(Winter.hasPremium(wn, 2), "산 프리미엄이 그대로")
	expect(not Winter.canPremium(wn, JAN), "다시 사게 하지 않는다")
	eq(wn.pass.pts, 600, "모은 점수가 그대로")
	eq(Winter.passStep(wn), 10, "10단계 그대로")
	Winter.apply(wn, h, 1, JAN)
	local with = h.wnXp or 0
	wn.pass.prem = false
	Winter.apply(wn, h, 1, JAN)
	expect(math.abs(with - (h.wnXp or 0) - D.pass.phases[2].premium.xp / 100) < 1e-6, "프리미엄의 사냥 경험치 덤이 붙는다")
	wn.pass.prem = true
	-- 첫눈 패스는 그대로: 받은 칸을 다시 주지 않는다
	expect(wn.p[1].free == 20 and wn.p[1].paid == 18 and wn.p[1].px[20] == true and wn.p[1].prem == true, "첫눈 패스의 받은 칸은 그대로")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { pass = 1, line = "paid", step = 5 }), 0, "첫눈 패스를 두 번 받을 수 없다")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { pass = 1, line = "paid", step = 19 }), 1, "첫눈 패스의 남은 칸은 받는다")
	-- 받은 칸도 새 보상을 받는다
	local free, paid = Winter.passReady(wn, JAN)
	eq(free, 10, "무료 열 칸이 모두 열린다")
	eq(paid, 10, "프리미엄 열 칸이 모두 열린다")
	local y0, s0 = Bag.count(h, YEOP), Bag.count(h, "yunseul")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 1 }), 1, "프리미엄 1단계를 새 보상으로")
	eq(Bag.count(h, YEOP) - y0, 200, "새 보상 = 엽전 200개")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 5 }), 1, "프리미엄 5단계를 새 보상으로")
	eq(Bag.count(h, "yunseul") - s0, 5, "새 보상 = 윤슬 조각 5개")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 5 }), 0, "같은 칸은 한 번만")
	eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 11 }), 0, "닿지 않은 칸은 아직")
	-- 저장했다 다시 들어와도(여러 번) 또 비우지 않는다
	for i = 1, 3 do
		local v = Winter.pack(acct.wn)
		eq(v.pass2.rv, D.pass.phases[2].rv, "보상판의 번호를 적는다")
		acct.wn = Winter.unpack(v)
		wn = acct.wn
		Winter.premiumOf(wn, JAN)
		eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = 1 }), 0, "다시 들어와도 받은 칸은 받은 칸(" .. i .. ")")
		expect(Winter.passGot(wn, "paid", 5) and not Winter.passGot(wn, "paid", 2) and Winter.hasPremium(wn, 2), "받은 칸 · 남은 칸 · 프리미엄이 그대로(" .. i .. ")")
	end
	-- 끝까지: 프리미엄 줄에 적힌 것을 모두 받는다(옛 판의 끝 보상 둘 — 설날 이름표 · 색동 데미지 스킨 — 도 새 줄에 있다)
	wn.pass.pts = D.pass.steps * D.pass.per
	local left = select(2, Winter.passReady(wn, JAN))
	eq(left, D.pass.steps - 2, "남은 프리미엄 칸")
	for k = 1, D.pass.steps do
		if not Winter.passGot(wn, "paid", k) then
			eq(Winter.passClaim(wn, acct, h, JAN, 1, { line = "paid", step = k }), 1, "프리미엄 " .. k .. "단계")
		end
	end
	expect(acct.bm.ntags.ntag_seol and acct.bm.dskins.dsk_saekdong and acct.bm.wskins.wskin_saekdong, "이름표 · 데미지 스킨 · 색동 무기가 모두 들어온다")
	eq(Bag.count(h, "ticket_star17"), 1, "17단계의 강화권도")
	-- 산 적이 없는 계정 · 아무것도 받지 않은 계정은 그대로
	local none = Winter.pack(Winter.new())
	none.pass2 = { wk = Winter.weekOf(JAN), c = {}, wp = 0, pts = 120, free = 2, paid = 0, fx = {}, px = {}, prem = false }
	local w2 = Winter.unpack(none)
	Winter.premiumOf(w2, JAN)
	expect(not Winter.hasPremium(w2, 2) and w2.pass.pts == 120, "사지 않은 사람은 산 것이 되지 않는다")
	local f2, p2 = Winter.passReady(w2, JAN)
	expect(f2 == 2 and p2 == 0, "무료 줄만 다시 받는다")
	-- 옛 판에서 보낸 프리미엄 선물도 같은 열쇠
	eq(Winter.giftOf(Winter.giftKey(2)), 2, "선물의 열쇠")
	eq(Winter.giftPremium(w2, 2, JAN), "prem", "옛 판에서 받은 선물이 켜진다")
	expect(Winter.hasPremium(Winter.unpack(Winter.pack(w2)), 2), "저장해도 남는다")
end
