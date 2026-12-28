-- 병아리 지원(2026-12-05 S649 — 공방 js/lune/design/chick.js · sim/chick.luau · client ui/chickWindow.luau · 이벤트 창의 personal 배너).
--  사용자: "아예기존 캐릭터가없는 신규유저들에게 병아리지원이벤트 상시적용되는거 설계해서 만들어봐"
--  S650 사용자: "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자 / 그리고 병아리 이벤트+달빛버닝이 가능해야해"
--  ① 자료 ② 누가(캐릭터가 없거나 모두 Lv.50 이하인 계정의 새 캐릭터 · 지우면 다음 캐릭터 · 계정에 한 번) ②-2 달빛 버닝과 함께 ③ 경험치 덤 ④ 출석(들어온 날마다) ⑤ 받기 ⑥ 저장
--  ⑦ 창(「새 캐릭터로 시작」도) ⑧ 이벤트 창의 배너 ⑨ 고르기 · 만들기 화면의 글
local CK = req("ReplicatedStorage/shared/lune/data/chick.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local Chick = req("ReplicatedStorage/shared/lune/sim/chick")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local DAY = 86400
local T0 = 1796000000 -- (어느 날 — 날 번호만 쓴다)

-- 계정에 캐릭터 하나를 만든다(서버 world.luau Chars "create"와 같은 차례: 만들기 전에 Chick.open으로 본다) → 그 캐릭터의 번호 · 병아리가 됐나 · 영웅 · open의 답
--  level = 저장된 레벨(이미 있던 캐릭터를 꾸밀 때)
local function create(acct, name, class, level)
	local how = Chick.open(acct)
	local h = Hero.new(1, class or "riven")
	h.level = level or 1
	local c = Account.add(acct, name, class or "riven", Hero.pack(h), 0)
	local got = Chick.made(acct, how, c.id, T0)
	return c.id, got, h, how
end

-- ---- ① 자료 ----
do
	expect(CK.grad == 100, "졸업 Lv.100")
	local prev = 0
	for _, r in CK.levels do
		expect(r.lv > prev, "성장 보상의 레벨이 차례대로 " .. r.lv)
		prev = r.lv
		for _, g in r.give do
			expect(g.k ~= "item" or (g.id ~= "bm_exp" and g.id ~= "bm_drop" and g.id ~= "yunseul"), ("Lv.%d: 경매장에 오르는 쿠폰 · 윤슬은 넣지 않는다(공짜 보상 = 교환 불가 — 사용자 11-25)"):format(r.lv))
			local icon = Winter.partIcon(g)
			expect(g.k == "gear" or g.k == "title" or (icon ~= nil and KIT.parts.pics.icons[icon] ~= nil), ("Lv.%d: 보상의 그림이 UI 키트에 있다(%s)"):format(r.lv, tostring(icon)))
		end
	end
	eq(#CK.levels, 13, "성장 보상 열세 칸")
	eq(CK.attend.days, 7, "출석 일곱 칸")
	local pet = nil
	for _, q in RIDE.pets do
		if q.id == CK.pet then
			pet = q
		end
	end
	expect(pet ~= nil and pet.free == "chick", "펫 「아기 병아리」가 있다(팔지 않는다 — free chick)")
	local CH = req("ReplicatedStorage/shared/lune/data/chars.generated").chars[CK.pet]
	expect(CH ~= nil and (CH.size or 1) <= 0.45, "펫의 크기 = 다른 이벤트 펫처럼 작게(영웅보다 작게 — 시험 64가 키를 본다)")
	expect(Cash.NTAG[CK.ntag] ~= nil, "이름표 「병아리 이름표」가 있다")
	expect(KIT.parts.pics.icons["ride_" .. CK.pet] ~= nil and KIT.parts.icons.icons["ride_" .. CK.pet] ~= nil, "펫의 아이콘(18 · 24)이 UI 키트에")
	for _, t in CK.titles do
		expect(Titles.def(t.id) ~= nil, "칭호가 칭호 목록에 " .. t.id)
	end
	local e = EventTab.find("chick")
	expect(e ~= nil and e.personal == true and e.win == "chick", "이벤트 창의 배너(그 계정의 것)")
	-- 버닝과 같은 레벨의 장비 칸은 별도 같게(달빛 버닝의 줄)
	for _, r in CK.levels do
		for _, g in r.give do
			if g.k == "gear" then
				local want = if g.stage <= 20 then 3 elseif g.stage <= 50 then 5 elseif g.stage <= 90 then 7 else 10
				eq(g.star, want, ("Lv.%d 장비의 별 = 달빛 버닝과 같은 줄"):format(r.lv))
			end
		end
	end
end

-- ---- ② 누가 ----
do
	local acct = Account.new()
	local a, got = create(acct, "병아리하나")
	expect(got and Chick.isChick(acct, a), "캐릭터를 한 번도 만들지 않은 계정의 첫 캐릭터 = 병아리")
	local b, got2 = create(acct, "둘째")
	expect(not got2 and not Chick.isChick(acct, b), "둘째 캐릭터는 병아리가 아니다")
	-- 지우면 다음 캐릭터가 이어받는다(받은 것은 그대로)
	acct.ck.got[5] = true
	Chick.deleted(acct, a)
	Account.remove(acct, a)
	expect(acct.ck.id == false, "졸업 전에 병아리를 지우면 자리가 빈다")
	local c, got3 = create(acct, "셋째")
	expect(got3 and Chick.isChick(acct, c), "다음에 만든 캐릭터가 병아리를 이어받는다")
	expect(acct.ck.got[5] == true, "받은 보상은 받은 것으로 남는다(다시 받지 못한다)")
	-- 졸업한 병아리를 지우면 그대로(다시 생기지 않는다)
	acct.ck.gd = true
	Chick.deleted(acct, c)
	expect(acct.ck.id == c, "졸업한 병아리를 지워도 자리가 비지 않는다")
	-- S656(2026-12-06 사용자 "지금 병아리 기준이 아무것도 안되는 캐릭터가 병아리 적용되는경우가 있고"): 지운 뒤 이어받기도 기준에 맞을 때만
	--  (전에는 기준과 상관없이 — 병아리를 지운 뒤 남은 캐릭터를 Lv.50 넘게 키운 오래된 계정의 새 캐릭터도 병아리가 됐다)
	do
		local inh = Account.new()
		local p1 = create(inh, "첫병아리")
		local _, _, keep = create(inh, "남은캐릭")
		Chick.deleted(inh, p1)
		Account.remove(inh, p1)
		inh.chars[1].hero.level = 120 -- (남은 캐릭터를 Lv.120까지 키웠다 · 만든 때 0 = 오래된 계정)
		expect(keep ~= nil and inh.ck.id == false, "자리가 비었다")
		local _, gotX, _, howX = create(inh, "기준밖")
		expect(not gotX and howX == nil and inh.ck.id == false, "남은 캐릭터가 Lv.51 넘고 시작한 지 5일이 지났으면 이어받지 않는다(S656)")
		for _, ch in inh.chars do
			ch.made = T0 - 2 * DAY -- (시작한 지 이틀 된 계정이면 레벨이 높아도 이어받는다 — S651의 기준)
		end
		eq(Chick.open(inh, nil, nil, T0), "again", "시작한 지 5일 안이면 이어받는다(S656)")
	end
	-- 계정 전의 옛 저장을 옮긴 캐릭터 = 만든 때를 모른다(0 · 오래됨) — 전에는 옮긴 때로 적혀 「시작한 지 5일 안」이 오래 키운 캐릭터에도 맞았다(S656)
	do
		local oh = Hero.new(1, "riven")
		oh.level = 90
		local moved = Account.adopt(Hero.pack(oh), T0)
		eq(moved.chars[1].made, 0, "옛 저장의 캐릭터는 만든 때 0")
		expect(not Chick.isNew(moved, T0) and Chick.open(moved, nil, nil, T0) == nil, "그 계정(Lv.90)은 병아리 지원을 받지 않는다(S656)")
	end
	-- S650 사용자 "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자":
	--  이미 캐릭터가 있던 계정(이 기능 전의 저장 — 칸이 없다)이라도 모든 캐릭터가 Lv.50 이하면 새 캐릭터가 병아리
	local function oldAccount(levels)
		local old = Account.new()
		for i, lv in levels do
			local h = Hero.new(1, "riven")
			h.level = lv
			Account.add(old, "옛" .. i, "riven", Hero.pack(h), 0)
		end
		local saved = Account.pack(old)
		saved.ck = nil -- (그 전의 저장에는 칸이 없다)
		return Account.unpack(saved)
	end
	eq(CK.openMax, 50, "받을 수 있는 계정 = 모든 캐릭터가 Lv.50 이하")
	local back = oldAccount({ 12, 50 })
	eq(Chick.open(back), "low", "Lv.12 · Lv.50 캐릭터만 가진 계정 = 받을 수 있다(Lv.50 포함)")
	expect(Account.view(back).ckNew == true, "만들기 화면에 「이 캐릭터는 병아리 지원을 받습니다」(ckNew)")
	local d, got4 = create(back, "새캐릭터")
	expect(got4 and Chick.isChick(back, d), "모든 캐릭터가 Lv.50 이하인 계정의 새 캐릭터 = 병아리")
	for _, c in back.chars do
		expect(Chick.isChick(back, c.id) == (c.id == d), "이미 있던 캐릭터는 병아리가 되지 않는다 · 새 캐릭터만 " .. c.name)
	end
	expect(Chick.open(back) == nil and Account.view(back).ckNew == false, "계정에 한 번 — 다음 새 캐릭터는 아니다")
	local tags = 0
	for _, c in Account.view(back).chars do
		if c.chick then
			tags += 1
			eq(c.id, d, "고르기 화면의 「병아리」 표시 = 병아리 캐릭터")
		end
	end
	eq(tags, 1, "고르기 화면의 「병아리」 표시는 하나")
	local high = oldAccount({ 12, 51 })
	local e, got6 = create(high, "높은계정")
	expect(Chick.open(high) == nil and not got6 and not Chick.isChick(high, e) and high.ck == false, "Lv.51 캐릭터가 하나라도 있으면 받지 않는다")
	expect(Account.view(high).ckNew == false, "그 계정의 만들기 화면에는 알리지 않는다")
	-- 들어와 있는 캐릭터는 지금 레벨로 본다(저장된 레벨보다 새것)
	local live = oldAccount({ 40 })
	local lid = live.chars[1].id
	eq(Chick.open(live, lid, 40), "low", "Lv.40으로 들어와 있다 = 받을 수 있다")
	eq(Chick.open(live, lid, 51), nil, "그 캐릭터가 Lv.51이 되면 닫힌다")
	-- 모든 캐릭터를 지운 계정(병아리 기록이 없다) = 「아예 캐릭터가 없는」 계정
	local gone = Account.new()
	local x = create(gone, "곧지움")
	gone.ck = false
	Account.remove(gone, x)
	local _, got5, _, how5 = create(gone, "다시")
	expect(got5 and how5 == "new", "캐릭터가 하나도 없는 계정의 새 캐릭터 = 병아리(지운 적이 있어도)")
	-- 기록이 있는 계정은 다시 열리지 않는다(지워도 이어받기만 — 받은 것은 그대로)
	local once = Account.new()
	local o1 = create(once, "한번")
	once.ck.gd = true
	Chick.deleted(once, o1)
	Account.remove(once, o1)
	local _, got7 = create(once, "또")
	expect(not got7 and Chick.open(once) == nil, "졸업한 계정은 캐릭터를 모두 지워도 다시 받지 못한다")
end

-- ---- ②-2 달빛 버닝과 함께(S650 사용자 "병아리 이벤트+달빛버닝이 가능해야해") ----
do
	local at = Winter.FROM + 3 * DAY -- (겨울 이벤트 동안)
	local acct = Account.new()
	-- 서버의 만들기와 같은 차례: 병아리(Chick.open → made) 다음에 버닝(Winter.burnPick)
	local a, got, h = create(acct, "버닝병아리")
	expect(got and Chick.isChick(acct, a), "새 계정의 첫 캐릭터 = 병아리")
	expect(Winter.burnPick(acct.wn, a, 1, at) == true, "그 캐릭터를 버닝으로도 정할 수 있다")
	Winter.apply(acct.wn, h, a, at)
	Chick.apply(acct, h, a)
	expect(h.burn ~= nil and h.ckXp == 1, "한 캐릭터에 버닝(레벨업 1+1)과 병아리 덤(+100%)이 함께")
	expect(Cash.expMul(h) >= 2 - 1e-9, ("사냥 경험치 배율 = 병아리 덤이 들어간다(%.2f배)"):format(Cash.expMul(h)))
	h.level, h.xp = 10, 0
	local ups = Hero.gainXp(h, Hero.xpNeed(h))
	expect(ups == 2 and h.level == 12, ("Lv.10에서 한 레벨 = 버닝으로 두 레벨(%d → Lv.%d)"):format(ups, h.level))
	-- 이미 버닝 캐릭터가 있는 계정(Lv.50 이하)도 새 캐릭터로 병아리를 받는다(버닝은 아니다)
	local acct2 = Account.new()
	local b1 = create(acct2, "버닝먼저")
	acct2.ck = false -- (병아리 기록이 없는 계정으로)
	Winter.burnPick(acct2.wn, b1, 1, at)
	local b2, got2 = create(acct2, "그다음")
	expect(got2 and Chick.isChick(acct2, b2) and acct2.wn.burn == b1, "버닝 캐릭터가 있어도 Lv.50 이하면 새 캐릭터가 병아리")
end

-- ---- ②-3 시작한 지 5일 안(S651 사용자 "레밸은 높아도 시작한지 5일 이내라면 키운캐릭터도 병아리지원받을수있고 이미완료한것도 보상받을수있게") ----
do
	local NOW = T0 + 40 * DAY
	eq(CK.newDays, 5, "시작한 지 5일")
	-- 캐릭터마다 { 레벨, 며칠 전에 만들었나 }
	local function account(list)
		local acct = Account.new()
		for i, it in list do
			local h = Hero.new(1, "riven")
			h.level = it[1]
			Account.add(acct, "키운" .. i, "riven", Hero.pack(h), if it[2] then NOW - it[2] * DAY else 0)
		end
		return acct
	end
	local a = account({ { 72, 3 } })
	local cid = a.chars[1].id
	expect(Chick.isNew(a, NOW) and Chick.canPick(a, NOW), "3일 전에 시작한 Lv.72 계정 = 키운 캐릭터로 정할 수 있다")
	eq(Chick.open(a, nil, nil, NOW), "fresh", "그 계정의 새 캐릭터도 받는다(fresh — 레벨 상관없이)")
	local v = Chick.view(a, cid, 72, NOW)
	expect(v ~= nil and v.open and v.pick and v.lv == 72 and v.pct == 20 and v.can == 10 and v.name == "키운1",
		("창의 판 = 「이 캐릭터로 시작」 · 덤 +20%% · 지난 보상 10칸(%s)"):format(if v then tostring(v.can) else "nil"))
	local h = Hero.new(1, "riven")
	h.level = 72
	local ok = Chick.pick(a, h, cid, NOW)
	expect(ok and Chick.isChick(a, cid) and h.ckXp == 0.2, "정했다: 키운 캐릭터 = 병아리 · 덤 +20%")
	expect(a.ck.told == true and a.ck.gt == false, "시작 알림은 띄우지 않는다(정한 답이 알린다)")
	eq(Chick.levelReady(a, cid, 72), 10, "이미 지난 레벨 보상 10칸을 받을 수 있다(Lv.5 ~ 70)")
	local got = 0
	for _, r in CK.levels do
		got += Chick.takeLevel(a, h, cid, r.lv)
		for i = 1, #h.gear do
			h.gear[i] = false
		end
	end
	eq(got, 10, "Lv.5 ~ 70 보상을 모두 받았다(Lv.80 이상은 아직)")
	expect(a.bm.pets[CK.pet] == true, "Lv.10의 펫 「아기 병아리」도")
	expect(not Chick.canPick(a, NOW) and not Chick.pick(a, h, cid, NOW), "계정에 한 번 — 다시 정하지 못한다")
	expect(Chick.open(a, nil, nil, NOW) == nil, "정한 뒤 새 캐릭터는 아니다")
	-- Lv.100을 넘은 캐릭터: 곧 졸업(덤 없음 · 졸업 알림 없음) · 열세 칸 모두
	local big = account({ { 120, 1 } })
	local bh = Hero.new(1, "riven")
	bh.level = 120
	expect(Chick.pick(big, bh, big.chars[1].id, NOW) and big.ck.gd and big.ck.gt and bh.ckXp == nil, "Lv.120 = 곧 졸업 · 덤 없음 · 졸업 알림도 없음")
	eq(Chick.levelReady(big, big.chars[1].id, 120), 13, "Lv.120 = 열세 칸 모두 받을 수 있다")
	-- 5일의 끝
	expect(Chick.canPick(account({ { 72, 5 } }), NOW), "딱 5일(120시간) = 아직 안")
	local late = account({ { 72, 5 } })
	late.chars[1].made -= 1
	expect(not Chick.canPick(late, NOW) and Chick.open(late, nil, nil, NOW) == nil, "5일하고 1초 = 지났다(Lv.72 = 받지 않는다)")
	-- 5일이 지났지만 모두 Lv.50 이하 = 새 캐릭터만(S650 그대로) · 키운 캐릭터로는 정하지 못한다
	local low = account({ { 30, 9 } })
	expect(Chick.open(low, nil, nil, NOW) == "low" and not Chick.canPick(low, NOW), "9일 된 Lv.30 계정 = 새 캐릭터만")
	local lv2 = Chick.view(low, low.chars[1].id, 30, NOW)
	expect(lv2 and lv2.open and not lv2.pick, "그 창 = 「새 캐릭터로 시작」(정하는 단추 없음)")
	-- 5일 안이고 모두 Lv.50 이하면 둘 다(키운 캐릭터로 · 새 캐릭터로)
	local both = account({ { 30, 2 } })
	expect(Chick.open(both, nil, nil, NOW) == "low" and Chick.canPick(both, NOW), "2일 된 Lv.30 계정 = 새 캐릭터도 · 키운 캐릭터도")
	-- 시작한 때 = 가장 먼저 만든 캐릭터
	local two = account({ { 72, 1 }, { 20, 8 } })
	expect(not Chick.isNew(two, NOW), "8일 전에 만든 캐릭터가 있으면 5일이 지났다")
	expect(not Chick.isNew(account({ { 72 } }), NOW), "만든 때를 모르면(0) 오래된 것으로")
	-- 남의 캐릭터 · 없는 캐릭터로는 정하지 못한다
	local other = account({ { 72, 1 } })
	expect(not Chick.pick(other, bh, 999, NOW) and other.ck == false, "그 계정에 없는 캐릭터로는 정하지 못한다")
	-- 만들 때(서버의 차례): 5일 안 · Lv.72 계정의 새 캐릭터 = 병아리
	local mk = account({ { 72, 2 } })
	local how = Chick.open(mk, nil, nil, NOW)
	local nc = Account.add(mk, "새로", "riven", Hero.pack(Hero.new(1, "riven")), NOW)
	expect(how == "fresh" and Chick.made(mk, how, nc.id, NOW) and Chick.isChick(mk, nc.id), "5일 안 · Lv.72 계정이 만든 새 캐릭터 = 병아리")
end

-- ---- ③ 경험치 덤 ----
do
	eq(Chick.xpPct(1), 100, "Lv.1 +100%")
	eq(Chick.xpPct(29), 100, "Lv.29 +100%")
	eq(Chick.xpPct(30), 50, "Lv.30 +50%")
	eq(Chick.xpPct(69), 50, "Lv.69 +50%")
	eq(Chick.xpPct(70), 20, "Lv.70 +20%")
	eq(Chick.xpPct(99), 20, "Lv.99 +20%")
	eq(Chick.xpPct(100), 0, "Lv.100 졸업 = 덤 없음")
	local acct = Account.new()
	local a, _, h = create(acct, "경험치")
	Chick.apply(acct, h, a)
	expect(h.ckXp == 1, "병아리 캐릭터에게 h.ckXp = 1.0")
	expect(math.abs(Cash.expMul(h) - 2) < 1e-9, "사냥 경험치 배율 2배(덤 +100%)")
	local b, _, h2 = create(acct, "남")
	Chick.apply(acct, h2, b)
	expect(h2.ckXp == nil, "다른 캐릭터에게는 덤이 없다")
	h.level = 100
	local gd, now = Chick.apply(acct, h, a)
	expect(gd and now and acct.ck.gd and h.ckXp == nil, "Lv.100 = 졸업 · 덤이 끝난다")
	local _, again = Chick.apply(acct, h, a)
	expect(not again, "졸업은 한 번만 「막」 된다")
	h.level = 50
	Chick.apply(acct, h, a)
	expect(h.ckXp == nil, "졸업 뒤에는 레벨이 낮아도 덤이 없다")
end

-- ---- ④ 출석 ----
do
	local acct = Account.new()
	create(acct, "출석")
	expect(Chick.tick(acct, T0), "첫날 한 칸")
	expect(not Chick.tick(acct, T0 + 3600), "같은 날은 한 번")
	eq(acct.ck.an, 1, "칸 1")
	expect(Chick.tick(acct, T0 + 5 * DAY), "며칠 건너뛰고 와도 다음 칸(이어서 오지 않아도 된다)")
	eq(acct.ck.an, 2, "칸 2")
	for k = 3, 9 do
		Chick.tick(acct, T0 + (k + 10) * DAY)
	end
	eq(acct.ck.an, 7, "일곱 칸에서 멈춘다")
	-- 한국 시간의 자정에 바뀐다
	local acct2 = Account.new()
	create(acct2, "자정")
	local midnight = (Chick.dayOf(T0) + 1) * DAY - 9 * 3600 -- 다음 날 0시(한국 시간)
	Chick.tick(acct2, midnight - 1)
	expect(Chick.tick(acct2, midnight), "한국 시간 0시에 다음 날")
end

-- ---- ⑤ 받기 ----
do
	local acct = Account.new()
	local a, _, h = create(acct, "받기")
	local b = create(acct, "남")
	local n, why = Chick.takeLevel(acct, h, a, 5)
	expect(n == 0 and why == "low", "Lv.1은 Lv.5 칸을 받지 못한다")
	h.level = 12
	n, why = Chick.takeLevel(acct, h, b, 5)
	expect(n == 0 and why == "not", "병아리가 아닌 캐릭터로는 받지 못한다")
	n, why = Chick.takeLevel(acct, h, a, 7)
	expect(n == 0 and why == "bad", "없는 칸")
	eq(Chick.levelReady(acct, a, 12), 2, "Lv.12 = Lv.5 · 10 두 칸")
	n = Chick.takeLevel(acct, h, a, 10)
	eq(n, 1, "Lv.10 칸을 받았다")
	expect(acct.bm.pets[CK.pet] == true, "펫 「아기 병아리」가 계정에")
	local gears, bound = 0, 0
	for _, it in h.gear do
		if type(it) == "table" and it.star == 3 then
			gears += 1
			if Items.bound(it) then
				bound += 1
			end
		end
	end
	expect(gears >= 5 and bound == gears, ("장비 한 벌(별 3 · 교환 불가) %d / %d"):format(bound, gears))
	n, why = Chick.takeLevel(acct, h, a, 10)
	expect(n == 0 and why == "had", "같은 칸은 한 번")
	-- 출석
	n, why = Chick.takeAtt(acct, h, a, 1)
	expect(n == 0 and why == "wait", "들어온 날이 없으면 출석 칸을 받지 못한다")
	acct.ck.an = 7
	-- S656(2026-12-06 사용자 "지금 병아리 기준이 아무것도 안되는 캐릭터가 병아리 적용되는경우가 있고"): 같은 계정의 다른 캐릭터는 출석 칸을 받지 못한다 · 노란 점도 없다
	n, why = Chick.takeAtt(acct, h, b, 1)
	expect(n == 0 and why == "not" and not acct.ck.ag[1], "병아리가 아닌 캐릭터로는 출석 칸도 받지 못한다(S656)")
	eq(Chick.ready(acct, b, 12), 0, "병아리가 아닌 캐릭터에는 받을 것이 없다(노란 점 · S656)")
	expect(Chick.ready(acct, a, 12) >= 7, "병아리 캐릭터에는 출석 일곱 칸이 받을 것으로")
	for k = 1, 7 do
		n = Chick.takeAtt(acct, h, a, k)
		eq(n, 1, ("출석 %d칸을 받았다"):format(k))
	end
	expect(acct.bm.ntags[CK.ntag] == true, "7일째 = 이름표 「병아리 이름표」가 계정에")
	expect(Titles.has(h, CK.attTitle), "7일째 = 칭호 「부지런한 병아리」")
	eq(Chick.attReady(acct), 0, "다 받았다")
	-- 다 받으면 배너가 사라진다
	expect(Chick.shown(acct), "성장 보상이 남았으면 배너가 있다")
	h.level = 100
	for _, r in CK.levels do
		Chick.takeLevel(acct, h, a, r.lv)
		-- (가방이 차면 비운다 — 장비 열두 벌)
		for i = 1, #h.gear do
			h.gear[i] = false
		end
	end
	expect(Chick.allDone(acct) and not Chick.shown(acct), "모두 받으면 배너가 사라진다")
	expect(Titles.has(h, CK.title), "Lv.100 = 칭호 「다 자란 병아리」")
end

-- ---- ⑥ 저장 ----
do
	local acct = Account.new()
	local a = create(acct, "저장")
	acct.ck.got[5], acct.ck.got[10] = true, true
	acct.ck.an, acct.ck.ad, acct.ck.ag[1] = 3, 20000, true
	acct.ck.told = true
	local back = Account.unpack(Account.pack(acct))
	expect(typeof(back.ck) == "table" and back.ck.id == a, "병아리 캐릭터의 번호가 남는다")
	expect(back.ck.got[5] and back.ck.got[10] and not back.ck.got[15], "받은 성장 보상")
	expect(back.ck.an == 3 and back.ck.ad == 20000 and back.ck.ag[1] and not back.ck.ag[2], "출석 칸 · 받은 칸")
	expect(back.ck.told == true and back.ck.gd == false, "알림 · 졸업")
	acct.ck.id = false
	local back2 = Account.unpack(Account.pack(acct))
	expect(back2.ck ~= false and back2.ck.id == false, "지워서 빈 자리도 남는다")
	expect(Account.unpack(Account.pack(Account.new())).ck == false, "받지 않는 계정 = false")
end

-- ---- ⑦ 창 ----
local texts, buttons, boxes, groups, pics, hits = {}, {}, {}, {}, {}, {}
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1 }
	function f:Destroy()
		f.gone = true
	end
	return f
end
local function alive(f)
	while f do
		if f.gone then
			return false
		end
		f = f.parent
	end
	return true
end
local COLOR = setmetatable({}, { __index = function(_, k) return k end })
MOCK("Client/lune/ui/ui", {
	holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
	COLOR = COLOR,
	M = { small = 10, smallLine = 14, body = 12, button = 26 },
	measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
	text = function(parent, value, x, y, width, opts)
		local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
		function it.set(_, v) it.value = v end
		function it.color(_, c) it.tint = c end
		function it.show(_, on) it.shown = on end
		table.insert(texts, it)
		return it
	end,
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group")
		f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
		table.insert(groups, f)
		return f
	end,
	box = function(parent, x, y, w, h, color)
		local f = frame("Box")
		f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
		table.insert(boxes, f)
		return f
	end,
	hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
	pic = function(parent, name, x, y)
		local p = { parent = parent, name = name, x = x, y = y }
		table.insert(pics, p)
		return p
	end,
	smallIcon = function(parent, name, x, y)
		local p = { parent = parent, name = name, x = x, y = y, small = true }
		table.insert(pics, p)
		return p
	end,
	hit = function(parent)
		local hh = { parent = parent }
		hh.Activated = { Connect = function(_, fn) hh.fn = fn; parent.press = fn end }
		table.insert(hits, hh)
		return hh
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
		function b.setEnabled(_, on) b.enabled = on end
		table.insert(buttons, b)
		return b
	end,
})
local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
local sprites = {}
MOCK("Client/lune/stage", { uiScale = 2, scale = 5, ratio = 2, onResize = function() end })
MOCK("Client/lune/sprite", {
	has = function(id) return CHARS_ALL.chars[id] ~= nil end,
	new = function(parent, id)
		local sp = { char = CHARS_ALL.chars[id], label = { Parent = true }, who = id, frames = 0, parent = parent }
		function sp.set() sp.frames += 1 end
		function sp.destroy() sp.gone = true end
		table.insert(sprites, sp)
		return sp
	end,
	frameAt = function() return 1 end,
	sizeOn = function(s) return s end,
})
local bound = {}
SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
local function fits(tag)
	for _, it in texts do
		if type(it.value) == "string" and it.value ~= "" and alive(it.parent) then
			local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
			local lines = it.opts.lines or 1
			if lines == 1 then
				local wd = pixelText.Measure(it.value, font)
				if wd > it.width and font == "body" and Lang.code ~= "ko" then
					wd = pixelText.Measure(it.value, "small")
				end
				expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, it.width))
			else
				local wrapped = pixelText.Wrap(it.value, it.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
			end
			expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
		end
	end
end
local function named(prefix)
	local out = {}
	for _, b in boxes do
		if type(b.Name) == "string" and string.sub(b.Name, 1, #prefix) == prefix and alive(b) then
			out[b.Name] = b
		end
	end
	return out
end
do
	local CW = req("Client/lune/ui/chickWindow")
	eq(CW.attState({ ag = {}, an = 3, mine = false }, 1), "wait", "창: 병아리가 아닌 캐릭터에는 출석 칸의 「받기」가 없다(S656)")
	eq(CW.attState({ ag = {}, an = 3, mine = true }, 1), "take", "창: 병아리 캐릭터는 들어온 날의 칸을 받는다")
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local acct = Account.new()
		local a, _, h = create(acct, "Chicky")
		create(acct, "Second") -- (영문 이름 — 캐릭터 이름은 번역하지 않는다)
		h.level = 12
		acct.ck.an = 2
		local sent = {}
		local me = { level = 12, ck = { an = 2 } }
		local ctx = {
			me = function() return me end,
			chick = function() return Chick.view(acct, a, h.level, T0) end,
			chickDo = function(action, x)
				table.insert(sent, { action, x })
				local n = if action == "take" then Chick.takeLevel(acct, h, a, x) else Chick.takeAtt(acct, h, a, x)
				return { ok = n > 0, msg = if n > 0 then "ok" else "no" }
			end,
		}
		table.clear(texts)
		table.clear(boxes)
		table.clear(groups)
		table.clear(pics)
		table.clear(hits)
		table.clear(sprites)
		CW.sel = nil
		local w, hh = CW.size()
		expect(w + 36 <= 768 and hh + 44 + 20 <= 432, ("%s: 스마트폰의 화면 틀에 들어간다(%d x %d)"):format(code, w, hh))
		local view = CW.build(frame("Body"), ctx, w, hh)
		fits(code .. " 창")
		local road, att = named("Road_"), named("Att_")
		local nr, na = 0, 0
		for _ in road do
			nr += 1
		end
		for _ in att do
			na += 1
		end
		eq(nr, 13, code .. ": 성장 보상 마디 열셋")
		eq(na, 7, code .. ": 출석 칸 일곱")
		for _, b in road do
			expect(b.x >= 0 and b.x + b.w <= w, code .. ": 마디가 창 안에 " .. b.Name)
		end
		for _, b in att do
			expect(b.x >= 0 and b.x + b.w <= w and b.y + b.h <= hh, code .. ": 출석 칸이 창 안에 " .. b.Name)
		end
		-- 띠의 펫 · 경험치 줄
		expect(#sprites >= 1, code .. ": 띠에 병아리가 선다")
		local xpShown = false
		for _, it in texts do
			if it.value == Format.fill(Chick.WORDS.xpLine, { n = 100, lv = 29 }) then
				xpShown = true
			end
		end
		expect(xpShown, code .. ": 띠에 「사냥 경험치 +100% · Lv.29까지」")
		-- 받을 수 있는 마디(Lv.5 · 10)를 누르면 그 칸을 받는다
		expect(road.Road_10 and road.Road_10.press, code .. ": Lv.10 마디를 누를 수 있다")
		road.Road_10.press()
		expect(#sent == 1 and sent[1][1] == "take" and sent[1][2] == 10, code .. ": Lv.10 마디 = take 10")
		-- 받지 못하는 마디는 아래 칸에 그 보상의 글만
		road.Road_50.press()
		eq(#sent, 1, code .. ": Lv.50 마디는 보내지 않는다")
		local det = false
		for _, it in texts do
			if it.value == Format.fill(Chick.WORDS.at, { n = 50 }) and alive(it.parent) then
				det = true
			end
		end
		expect(det, code .. ": 아래 칸 = 「Lv.50」의 보상")
		-- 출석 칸
		att = named("Att_")
		att.Att_1.press()
		expect(sent[#sent][1] == "att" and sent[#sent][2] == 1, code .. ": 출석 1칸 = att 1")
		att = named("Att_")
		att.Att_5.press()
		expect(sent[#sent][2] ~= 5, code .. ": 아직인 출석 칸은 보내지 않는다")
		fits(code .. " 누른 뒤")
		-- 내 상태가 같으면 다시 짓지 않는다
		local nb = #boxes
		for _ = 1, 20 do
			view.refresh(me)
		end
		eq(#boxes, nb, code .. ": 바뀐 것이 없으면 다시 짓지 않는다")
		-- 병아리가 아닌 캐릭터로 연 창
		local ctx2 = { chick = function() return Chick.view(acct, a + 1, 30, T0) end }
		table.clear(texts)
		CW.build(frame("Body2"), ctx2, w, hh)
		fits(code .. " 다른 캐릭터")
		-- 아직 시작하지 않은 계정(모든 캐릭터가 Lv.50 이하 — S650): 「새 캐릭터를 만들면 그 캐릭터가 병아리가 된다」
		local low = Account.new()
		local l1 = create(low, "Lowbie")
		low.ck = false
		expect(Chick.view(low, l1, 51, T0) == nil, code .. ": Lv.51이면 창의 판이 없다")
		local lv3 = Chick.view(low, l1, 30, T0)
		expect(lv3 ~= nil and lv3.open == true and lv3.ready == 0, code .. ": Lv.30 계정 = 「새 캐릭터로 시작」의 판")
		table.clear(texts)
		table.clear(boxes)
		local sentLow = 0
		local v3 = CW.build(frame("Body3"), { chick = function() return lv3 end, chickDo = function() sentLow += 1 return { ok = false } end }, w, hh)
		fits(code .. " 새 캐릭터로 시작")
		local saw, sawXp = false, false
		for _, it in texts do
			if it.value == Chick.WORDS.openStatus and alive(it.parent) then
				saw = true
			end
			if it.value == Format.fill(Chick.WORDS.openXp, { n = 100 }) then
				sawXp = true
			end
		end
		expect(saw and sawXp, code .. ": 「새 캐릭터를 만들면 …」 · 「새 캐릭터: 사냥 경험치 +100%」")
		local road3 = named("Road_")
		road3.Road_5.press()
		eq(sentLow, 0, code .. ": 시작 전에는 받기를 보내지 않는다")
		v3.destroy()
		-- 시작한 지 5일 안(S651): 「이 캐릭터로 시작」 → 한 번 더 묻기 → 정하기 = pick
		local fa = Account.new()
		local fh = Hero.new(1, "riven")
		fh.level = 72
		local fc = Account.add(fa, "Grown", "riven", Hero.pack(fh), T0 - 2 * DAY)
		local pv = Chick.view(fa, fc.id, 72, T0)
		expect(pv ~= nil and pv.pick and pv.can == 10, code .. ": 시작한 지 2일 · Lv.72 = 「이 캐릭터로 시작」의 판")
		table.clear(texts)
		table.clear(boxes)
		table.clear(buttons)
		local sentPick = {}
		local v4 = CW.build(frame("Body4"), { chick = function() return pv end, chickDo = function(action, x)
			table.insert(sentPick, { action, x })
			return { ok = true, msg = "ok" }
		end }, w, hh)
		fits(code .. " 이 캐릭터로 시작")
		local function btn(nm)
			local found = nil
			for _, b in buttons do
				if b.frame.Name == nm and alive(b.parent) then
					found = b
				end
			end
			return found
		end
		local sawPick = false
		for _, it in texts do
			if it.value == Format.fill(Chick.WORDS.pickGifts, { n = 10 }) and alive(it.parent) then
				sawPick = true
			end
		end
		expect(sawPick, code .. ": 「지난 레벨 보상 10칸도 받는다」")
		expect(btn("PickBtn") ~= nil, code .. ": 「이 캐릭터로 시작」 단추")
		btn("PickBtn").click()
		expect(#sentPick == 0 and btn("PickYes") ~= nil and btn("PickNo") ~= nil, code .. ": 누르면 한 번 더 묻는다(아직 보내지 않는다)")
		fits(code .. " 묻기")
		btn("PickNo").click()
		expect(btn("PickBtn") ~= nil and btn("PickYes") == nil and #sentPick == 0, code .. ": 그만두기 = 처음으로")
		btn("PickBtn").click()
		btn("PickYes").click()
		expect(#sentPick == 1 and sentPick[1][1] == "pick", code .. ": 정하기 = pick")
		v4.destroy()
		view.destroy()
		expect(bound.LuneChickWindow == nil, code .. ": 창을 닫으면 장마다의 일이 멈춘다")
	end
end

-- ---- ⑧ 이벤트 창의 배너(그 계정의 것) ----
do
	local EW = req("Client/lune/ui/eventWindow")
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		EventTab.clock = function() return Winter.at({ 2027, 3, 3 }) + 3600 end -- (겨울 배너가 없는 날)
		EventTab.mine.chick = nil
		eq(#EventTab.list(), 0, code .. ": 받지 않는 계정 = 배너 없음")
		local CWD = Chick.WORDS
		EventTab.mine.chick = { text = Format.fill(CWD.bannerState, { lv = 12, max = 100 }),
			lines = { Format.fill(CWD.xpLine, { n = 100, lv = 29 }), Format.fill(CWD.lvGift, { lv = 10, what = Winter.partText({ k = "pet", id = CK.pet }) }) } }
		local list = EventTab.list()
		expect(#list == 1 and list[1].def.id == "chick", code .. ": 병아리 지원의 배너")
		table.clear(texts)
		table.clear(groups)
		table.clear(sprites)
		local opened = nil
		local w, h = EW.size()
		EW.build(frame("Body"), { eventOpen = function(e) opened = e end, eventReady = function(id) return id == "chick" end }, w, h)
		fits(code .. " 배너")
		local banner = nil
		for _, g in groups do
			if g.Name == "Banner_chick" and alive(g) then
				banner = g
			end
		end
		expect(banner ~= nil, code .. ": 배너가 지어진다")
		local S = WN.tab.layout
		for _, it in texts do
			if it.parent == banner then
				expect(it.y + 10 <= S.h - S.ground, ("%s: 배너의 글이 풀밭 위에 「%s」"):format(code, Lang.t(it.value)))
			end
		end
		expect(#sprites >= 1, code .. ": 배너에 병아리가 선다")
		banner.press()
		expect(opened ~= nil and opened.win == "chick", code .. ": 누르면 병아리 지원 창")
		-- 아직 시작하지 않은 계정의 배너(S650 — boot.luau가 me.ck.open으로 짓는 그대로)
		EventTab.mine.chick = { text = CWD.openState, lines = { Format.fill(CWD.openXp, { n = Chick.xpPct(1) }), Format.fill(CWD.openRule, { lv = CK.openMax }) } }
		table.clear(texts)
		table.clear(groups)
		EW.build(frame("BodyOpen"), { eventOpen = function() end, eventReady = function() return false end }, w, h)
		fits(code .. " 「새 캐릭터로 시작」 배너")
		-- 시작한 지 5일 안 · 키운 캐릭터(S651 — boot.luau가 me.ck.pick으로 짓는 그대로)
		EventTab.mine.chick = { text = CWD.pickState, lines = { Format.fill(CWD.pickXp, { n = 20 }), Format.fill(CWD.pickGifts, { n = 10 }) } }
		table.clear(texts)
		table.clear(groups)
		EW.build(frame("BodyPick"), { eventOpen = function() end, eventReady = function() return true end }, w, h)
		fits(code .. " 「이 캐릭터로 시작」 배너")
		EventTab.mine.chick = nil
	end
	EventTab.clock = os.time
end

-- ---- ⑨ 캐릭터 고르기 · 만들기 화면의 글(S650 — client title.luau: 만들기 화면 제목 아래 300 · 고르기 화면의 표시 · 지우기 경고 348에 세 줄) ----
for _, code in { "ko", "en" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	local CWD = Chick.WORDS
	local lines = { CWD.createNote, Format.fill(CWD.xpLine, { n = Chick.xpPct(1), lv = Chick.xpTo(1) }), Format.fill(CWD.lvGift, { lv = 10, what = Winter.partText({ k = "pet", id = CK.pet }) }), CWD.createBurn }
	for _, s in lines do
		local wd = pixelText.Measure(s, "small")
		expect(wd <= 300, ("%s: 만들기 화면의 글이 300 안에 「%s」(%d)"):format(code, Lang.t(s), wd))
		expect(not (code == "en" and Lang.hasHangul(Lang.t(s))), code .. ": 영문 " .. Lang.t(s))
	end
	expect(pixelText.Measure(CWD.tag, "small") <= 120, code .. ": 「병아리」 표시")
	-- 창 아래 칸의 단추(S651 — 높이 24 = 작은 글꼴 · 글 칸 = 폭 - 6)
	for _, it in { { CWD.pickBtn, 118 }, { CWD.pickYes, 74 }, { CWD.pickNo, 74 } } do
		local wd = pixelText.Measure(it[1], "small")
		expect(wd <= it[2], ("%s: 단추의 글이 든다 「%s」(%d / %d)"):format(code, Lang.t(it[1]), wd, it[2]))
		expect(not (code == "en" and Lang.hasHangul(Lang.t(it[1]))), code .. ": 단추 영문 " .. Lang.t(it[1]))
	end
	local wrapped = pixelText.Wrap(CWD.removeChick, 348, "small")
	expect(select(2, string.gsub(wrapped, "\n", "")) + 1 <= 3, code .. ": 지우기 경고가 세 줄 안에")
	expect(not (code == "en" and Lang.hasHangul(Lang.t(CWD.removeChick))), code .. ": 지우기 경고 영문")
end
if not LANG_SWEEP then
	pixelText.SetTranslator(nil)
end
Lang.set("ko")
