-- 「달의 계승자」 — 겨울 이벤트의 「겨울 내내」 + 대형마을의 눈싸움 한 판(2026-12-01).
--  사용자: "겨울이벤트가 기간이 엄청긴데 그거에 비해 불륨이 좀 작은느낌이야 좀 더 겨울내내 플레이에대한 이벤트설계를 고민해보자" → "대형마을에서 눈싸움하는거 만들고 가~바 전부 만들어"
--  공방 design/winter.js의 more · snowball.match → sim/winterMore.luau · sim/winter.luau · sim/snowball.luau · server modules/snowFight.luau
--  보는 것: ① 자료 ② 주 · 덤 · 끝 주의 눈꽃 2배 · 끝난 뒤 상점만 ③ 주간 테마(미션 · 도장 · 다음 주에 새로) ④ 도장 보상 ⑤ 눈꽃 사냥터 ⑥ 모두 함께 눈사람
--   ⑦ 겨울 등급 ⑧ 눈꽃 달력 ⑨ 저장 ⑩ 받을 것의 수 · 화면에 보내는 판 ⑪ 눈싸움 한 판(때 · 곳 · 팀 · 점수 · 끝난 뒤의 눈꽃 · 하루의 수)
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Snow = req("ReplicatedStorage/shared/lune/sim/snowball")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local More = Winter.More
local MD = More.DATA
local D = Winter.DATA
local FROM, END, DAY, WEEK = Winter.FROM, Winter.END, 86400, 7 * 86400
local COIN = D.coin.id

local function account()
	local acct = Account.new()
	local h = Hero.new(1, "riven")
	local c = Account.add(acct, "겨울이", "riven", Hero.pack(h), 0)
	acct.wn = Winter.new()
	return acct, h, c.id
end
local function wk(n: number, plus: number?): number
	return FROM + (n - 1) * WEEK + (plus or 3600)
end

-- ① 자료
do
	eq(#MD.themes, 10, "주간 테마 열(열 주 — 2026-12-23 S846 「설날 대축제」가 2월 10일까지: 그 전 여덟)")
	local kinds = {}
	for _, k in More.KINDS do
		kinds[k] = true
	end
	for i, th in MD.themes do
		eq(#th.missions, 3, th.id .. ": 미션 셋")
		for _, m in th.missions do
			expect(kinds[m.what] and m.n >= 1 and MD.words.mission[m.what] ~= nil, ("%s: 미션 %s의 수 · 글이 있다"):format(th.id, tostring(m.what)))
		end
		local n = 0
		for k in th.bonus do
			n += 1
			expect(k == "xp" or k == "dust" or k == "boss" or k == "snow" or k == "yeop", th.id .. ": 덤의 갈래 " .. k)
		end
		eq(n, if i == 10 then 2 else 1, th.id .. ": 그 주의 덤 하나(설날 주간만 눈꽃 · 엽전 둘)")
		eq(#MD.zone.weeks[i] == 0, i == 10, th.id .. ": 눈꽃 사냥터의 지역(끝 주만 모든 지역)")
		for _, r in MD.zone.weeks[i] do
			expect(MD.zone.names[r] ~= nil, th.id .. ": 지역의 이름 " .. r)
		end
	end
	expect(MD.themes[10].bonus.snow == 2 and MD.themes[10].bonus.yeop == 2, "끝 주(설날 주간) = 눈꽃 · 엽전 2배")
	local last = 0
	-- (2026-12-01 밤 — 차수: 1차 = 1 ~ 4주차 · 2차 = 5 ~ 10주차(2026-12-23 S846 — 그 전 8주차). 모은 도장의 보상 · 등급 · 달력은 차수마다 따로)
	eq(MD.phaseWeeks, 4, "한 차수 = 네 주")
	eq(More.PHASES, 2, "차수 둘")
	eq(#MD.stamps, 2, "도장 보상: 차수마다")
	for p, list in MD.stamps do
		last = 0
		for _, g in list do
			expect(g.at > last and g.at <= MD.phaseWeeks and #g.give >= 1, ("%d차: 도장 보상의 개수는 커진다 · 네 주 안"):format(p))
			last = g.at
		end
	end
	eq(#MD.snowman.gifts, #MD.snowman.goals, "눈사람: 단계마다 선물")
	last = 0
	for _, g in MD.snowman.goals do
		expect(g > last, "눈사람의 문턱은 커진다")
		last = g
	end
	last = 0
	local rankIds = {}
	for p, list in MD.rank.tiers do
		last = 0
		for _, r in list do
			expect(r.at > last and #r.give >= 1, "등급의 문턱은 커진다 " .. r.id)
			expect(rankIds[r.id] == nil, "등급의 이름표는 차수끼리 겹치지 않는다 " .. r.id)
			rankIds[r.id] = p
			last = r.at
		end
		-- 그 차수의 3주차에 시작해 두 주를 다 하면 맨 위 등급에 닿는다(패스 600 x 2 + 도장 둘 — 사용자 "3주차에 시작하면 끝에닿지못한다는건 … 설계가 잘못된거야 … 겨울등급도 마찬가지")
		expect(last <= 2 * Winter.DATA.pass.weekCap + 2 * MD.rank.stamp, ("%d차: 맨 위 등급 %d점 ≤ 두 주의 패스 + 도장 둘"):format(p, last))
	end
	expect(MD.cal.n == 14 and #MD.cal.each >= 1, "달력: 차수마다 14칸(네 주 28일의 절반 — 그 차수의 3주차에 시작해도 날마다 오면 끝까지)")
	eq(#MD.cal.big, 2, "달력의 큰 칸: 차수마다")
	for p, big in MD.cal.big do
		for k in big do
			expect(tonumber(k) ~= nil and tonumber(k) <= More.calN(p), "달력의 큰 칸은 그 축제의 칸 안(14 · 20)")
		end
	end
	expect(Titles.def("winterkeeper") ~= nil and Titles.def("winterpeak") ~= nil and Titles.def("aurorakeeper") ~= nil and Titles.def("aurorapeak") ~= nil and Titles.def("firstfest") ~= nil, "축제마다 끝의 칭호가 있다(첫눈: 도장지기 · 첫눈의 별 · 주인공 / 오로라: 도장지기 · 새해의 빛)")
	-- 공짜 보상은 교환할 수 없는 것(경매장에 올릴 수 없는 것)만 — 눈꽃 · 쿠폰 · 윤슬 조각 · 상자 · 칭호(사용자 11-25 「기본」)
	local function each(fn)
		fn(MD.stamp)
		for _, list in MD.stamps do
			for _, g in list do
				fn(g.give)
			end
		end
		for _, g in MD.snowman.gifts do
			fn(g)
		end
		for _, list in MD.rank.tiers do
			for _, r in list do
				fn(r.give)
			end
		end
		fn(MD.cal.each)
		for _, big in MD.cal.big do
			for _, g in big do
				fn(g)
			end
		end
	end
	each(function(list)
		for _, r in list do
			expect(r.k == "coin" or r.k == "title" or r.k == "box" or (r.k == "item" and Items.goods(r.id) ~= nil), "보상의 갈래 " .. tostring(r.k) .. " " .. tostring(r.id))
		end
	end)
end

-- ② 주 · 덤 · 끝 주 · 끝난 뒤
do
	eq(More.weekNo(FROM), 1, "시작한 순간 = 1주차")
	eq(More.weekNo(FROM + WEEK), 2, "한 주 뒤 = 2주차")
	eq(More.weekNo(END - 1), 10, "끝나기 직전 = 10주차")
	eq(More.weekNo(FROM - 1), nil, "시작 전에는 없다")
	eq(More.weekNo(END), nil, "끝난 뒤에는 없다")
	local acct, h, cid = account()
	Winter.apply(acct.wn, h, cid, wk(1))
	expect(math.abs((h.wnXp or 0) - 0.05) < 1e-9, "1주차의 덤: 사냥 경험치 +5%")
	Winter.apply(acct.wn, h, cid, wk(2))
	expect(h.wnXp == nil and math.abs((h.wnDust or 0) - 1.1) < 1e-9, "2주차의 덤: 달가루 +10%(1주차의 것은 없다)")
	Winter.apply(acct.wn, h, cid, wk(3))
	expect(math.abs((h.wnBoss or 0) - 1.05) < 1e-9, "3주차의 덤: 보스 데미지 +5%")
	eq(More.snowMul(wk(7)), 1, "7주차: 눈꽃 그대로")
	eq(More.snowMul(wk(10)), 2, "10주차: 눈꽃 2배")
	eq(Winter.bossGoods("hard", wk(7))[1].n, D.boss.hard, "주간 보스의 눈꽃: 7주차 그대로")
	eq(Winter.bossGoods("hard", wk(10))[1].n, D.boss.hard * 2, "주간 보스의 눈꽃: 10주차 2배")
	acct.wn.hunt.wk, acct.wn.hunt.kills = Winter.weekOf(wk(10)), D.hunt.perStep
	local coin = Winter.huntClaim(acct.wn, acct, h, wk(10), 1)
	eq(coin, D.hunt.coin * 2, "눈 치우기의 눈꽃: 10주차 2배")
	expect(More.shopOpen(END) and More.shopOpen(END + 4 * DAY - 1) and not More.shopOpen(END + 4 * DAY) and not More.shopOpen(END - 1), "끝난 뒤 나흘만 상점")
	local have = Bag.count(h, COIN)
	local ok = Winter.buy(acct.wn, acct, h, "potion", END + DAY, 1, 0.5)
	expect(ok == true and Bag.count(h, COIN) < have, "끝난 뒤 나흘 안에는 눈꽃 상점에서 살 수 있다")
	local ok2, why2 = Winter.buy(acct.wn, acct, h, "potion", END + 5 * DAY, 1, 0.5)
	expect(ok2 == nil and why2 == D.words.off, "그 뒤에는 상점도 닫힌다")
end

-- ③ 주간 테마 · ④ 도장 보상
do
	local acct, h = account()
	local wn = acct.wn
	local now = wk(1)
	local th = MD.themes[1]
	expect(not More.stampReady(wn.mo, now), "처음에는 도장을 받을 수 없다")
	local ok, bad = Winter.moreClaim(wn, acct, h, "stamp", nil, now, 1)
	expect(ok == nil and bad == "not", "미션을 다 하지 않으면 받지 못한다")
	for _, m in th.missions do
		if m.what == "day" then
			for d = 0, m.n - 1 do
				More.dayTick(wn.mo, now + d * DAY)
			end
		else
			Winter.count(wn, m.what, m.n, now) -- (겨울 패스의 미션과 같은 길 — 서버가 부르는 그 함수)
		end
	end
	eq(wn.mo.c.kill, 3000, "처치의 수가 주간 테마에 적힌다")
	expect(More.stampReady(wn.mo, now + 3 * DAY), "미션 셋을 다 하면 도장을 받을 수 있다")
	local c0 = Bag.count(h, COIN)
	ok = Winter.moreClaim(wn, acct, h, "stamp", nil, now + 3 * DAY, 1)
	expect(ok == true and Bag.count(h, COIN) == c0 + 200 and More.stampCount(wn.mo) == 1, "도장 하나 · 눈꽃 200")
	ok, bad = Winter.moreClaim(wn, acct, h, "stamp", nil, now + 3 * DAY, 1)
	expect(ok == nil and bad == "got", "같은 주에 두 번은 받지 못한다")
	-- 다음 주: 수가 새로
	expect(not More.stampReady(wn.mo, wk(2)) and (wn.mo.c.kill or 0) == 0 and More.stampCount(wn.mo) == 1, "다음 주에는 미션의 수가 새로 · 도장은 남는다")
	-- 도장 보상
	ok, bad = Winter.moreClaim(wn, acct, h, "stamps", 2, wk(2), 1)
	expect(ok == nil and bad == "not", "도장이 모자라면 도장 보상을 받지 못한다")
	for n = 2, 3 do
		wn.mo.st[n] = true
	end
	eq(More.stampCount(wn.mo, 1), 3, "1차의 도장 셋")
	local titles
	ok, titles = Winter.moreClaim(wn, acct, h, "stamps", 3, wk(3), 1)
	expect(ok == true and table.find(titles, "winterkeeper") ~= nil and table.find(Titles.owned(h), "winterkeeper") ~= nil, "첫눈 축제의 도장 셋 = 칭호 「첫눈의 도장지기」")
	ok, bad = Winter.moreClaim(wn, acct, h, "stamps", 3, wk(3), 1)
	expect(ok == nil and bad == "got", "도장 보상은 한 번")
	ok, bad = Winter.moreClaim(wn, acct, h, "stamps", 4, wk(3), 1)
	expect(ok == nil and bad == "not", "도장 넷의 보상은 아직")
	-- 2차: 새로 센다 · 1차에서 닿고 안 받은 것은 { p = 1 }로 받는다 · 아직 오지 않은 차수는 안 된다
	ok, bad = Winter.moreClaim(wn, acct, h, "stamps", { p = 2, v = 2 }, wk(3), 1)
	expect(ok == nil and bad == "not", "1차 동안에는 2차의 것을 받지 못한다")
	eq(More.phaseNo(wk(4)), 1, "넷째 주 = 1차")
	eq(More.phaseNo(wk(5)), 2, "다섯째 주 = 2차")
	eq(More.stampCount(wn.mo, 2), 0, "2차의 도장은 새로 센다")
	ok, bad = Winter.moreClaim(wn, acct, h, "stamps", 2, wk(5), 1)
	expect(ok == nil and bad == "not", "2차에서는 2차의 도장으로 센다(1차의 셋은 치지 않는다)")
	ok = Winter.moreClaim(wn, acct, h, "stamps", { p = 1, v = 2 }, wk(5), 1)
	expect(ok == true, "1차에서 닿고 안 받은 도장 보상(2개)은 2차에서도 받는다")
	wn.mo.st[5], wn.mo.st[6], wn.mo.st[7] = true, true, true
	ok, titles = Winter.moreClaim(wn, acct, h, "stamps", 3, wk(7), 1)
	expect(ok == true and #titles == 1 and titles[1] == "aurorakeeper", "오로라 새해의 도장 셋 = 그 축제의 칭호 「오로라의 도장지기」(2026-12-01 밤 2 — 축제마다 끝의 칭호가 다르다)")
	do
		local back0 = Winter.unpack(Winter.pack(wn))
		expect(back0.mo.sg[102] == true and back0.mo.sg[103] == true and back0.mo.sg[203] == true and back0.mo.sg[104] == nil, "받은 도장 보상(차수 x 100 + 개수)이 저장된다")
	end
	ok, bad = Winter.moreClaim(wn, acct, h, "stamp", nil, END + 60, 1)
	expect(ok == nil and bad == "off", "이벤트가 끝나면 받지 못한다")
end

-- ⑤ 이번 주의 눈꽃 사냥터
do
	local acct = account()
	local mo = acct.wn.mo
	local Z = MD.zone
	local now = wk(1)
	local got = 0
	for _ = 1, Z.per - 1 do
		got += More.zoneKill(mo, "r1", now)
	end
	eq(got, 0, "per마리 전에는 없다")
	eq(More.zoneKill(mo, "r1", now), Z.coin, "per마리째에 눈꽃")
	eq(More.zoneKill(mo, "r2", now), 0, "그 주의 지역이 아니면 세지 않는다")
	expect(More.zoneIn("r5", now) and not More.zoneIn("r6", now), "1주차의 지역 = 초승 고개 · 윤슬 호수")
	local sum = Z.coin
	for _ = 1, Z.per * 200 do
		sum += More.zoneKill(mo, "r5", now)
	end
	eq(sum, Z.cap, "한 주의 상한까지만")
	eq(More.zoneKill(mo, "r2", wk(2, 0)), 0, "다음 주: 수가 새로(첫 마리)")
	eq(mo.zg, 0, "다음 주: 받은 수 0")
	local m8 = More.new()
	local s8 = 0
	for _ = 1, Z.per do
		s8 += More.zoneKill(m8, "r3", wk(10))
	end
	eq(s8, Z.coin * 2, "끝 주: 모든 지역 · 눈꽃 2배")
end

-- ⑥ 모두 함께 눈사람 · ⑦ 겨울 등급 · ⑧ 눈꽃 달력
do
	local acct, h = account()
	local wn = acct.wn
	local now = wk(2)
	local total0 = More.total
	More.total = 0
	eq(More.snowStage(0), 0, "눈사람 0단계")
	local ok, bad = Winter.moreClaim(wn, acct, h, "snowman", 1, now, 1)
	expect(ok == nil and bad == "not", "문턱 전에는 받지 못한다")
	More.total = MD.snowman.goals[2]
	eq(More.snowStage(More.total), 2, "문턱 둘을 넘으면 2단계")
	expect(Winter.moreClaim(wn, acct, h, "snowman", 1, now, 1) == true and Winter.moreClaim(wn, acct, h, "snowman", 2, now, 1) == true, "넘은 단계의 선물을 받는다")
	ok, bad = Winter.moreClaim(wn, acct, h, "snowman", 1, now, 1)
	expect(ok == nil and bad == "got", "단계마다 한 번")
	ok, bad = Winter.moreClaim(wn, acct, h, "snowman", 3, now, 1)
	expect(ok == nil and bad == "not", "아직 넘지 않은 단계")
	-- 등급
	eq(More.points(wn, 1), 0, "처음 점수 0")
	wn.p[1].pts = 300
	wn.mo.st[1] = true
	eq(More.points(wn, 1), 300 + MD.rank.stamp, "점수 = 그 차수의 패스 + 그 차수의 도장")
	wn.jr.got.any = true
	eq(More.points(wn, 1), 300 + MD.rank.stamp + MD.rank.journey, "… + 받은 여정 미션")
	eq(More.rankOf(More.points(wn, 1), 1).id, "t2", "1차의 등급(650점 = 함박눈)")
	expect(Winter.moreClaim(wn, acct, h, "rank", "t1", now, 1) == true, "넘은 등급의 보상")
	ok, bad = Winter.moreClaim(wn, acct, h, "rank", "t3", now, 1)
	expect(ok == nil and bad == "not", "아직 넘지 않은 등급")
	ok, bad = Winter.moreClaim(wn, acct, h, "rank", "u1", now, 1)
	expect(ok == nil and bad == "not", "1차 동안에는 2차의 등급을 받지 못한다")
	wn.p[1].pts = 1200
	wn.mo.st[2] = true
	local titles
	ok, titles = Winter.moreClaim(wn, acct, h, "rank", "t5", now, 1)
	expect(ok == true and table.find(titles, "winterpeak") ~= nil, "첫눈 등급의 맨 위(1,200 + 도장 둘 600 = 1,800) = 칭호 「첫눈의 별」")
	-- 2차의 등급: 2차의 패스 · 도장으로 따로 · 1차에서 넘고 안 받은 등급은 2차에서도 받는다
	eq(More.points(wn, 2), 0, "2차의 점수는 새로 0점부터(눈꽃 여정의 점수는 첫눈 등급의 것 — 2026-12-30 S916)")
	ok, bad = Winter.moreClaim(wn, acct, h, "rank", "u1", wk(5), 1)
	expect(ok == nil and bad == "not", "2차의 점수가 모자라면 2차의 등급을 받지 못한다")
	expect(Winter.moreClaim(wn, acct, h, "rank", "t2", wk(5), 1) == true, "1차에서 넘고 안 받은 등급(t2)은 2차에서도 받는다")
	wn.p[2].pts = 600
	expect(Winter.moreClaim(wn, acct, h, "rank", "u2", wk(5), 1) == true, "오로라 패스 600점 = 오로라 등급 「여명」")
	wn.p[2].pts = 1200
	wn.mo.st[5], wn.mo.st[6] = true, true
	ok, titles = Winter.moreClaim(wn, acct, h, "rank", "u5", wk(6), 1)
	expect(ok == true and table.find(titles, "aurorapeak") ~= nil and table.find(titles, "winterpeak") == nil, "오로라 등급의 맨 위 = 그 축제의 칭호 「새해의 빛」(첫눈의 것과 다르다 — 2026-12-01 밤 2)")
	expect(More.tiersOf(1)[5].name ~= More.tiersOf(2)[5].name and More.tiersOf(1)[1].name ~= More.tiersOf(2)[1].name, "등급의 이름도 축제마다 다르다")
	-- 달력
	local mo = wn.mo
	expect(More.dayTick(mo, now), "날이 바뀌면 달력 한 칸")
	expect(not More.dayTick(mo, now + 3600), "같은 날은 한 번")
	for d = 1, 60 do
		More.dayTick(mo, math.min(END - 60, now + d * DAY))
	end
	eq(mo.cal[1], MD.cal.n, "1차의 달력은 14칸까지")
	eq(mo.cal[2], More.calN(2), "2차의 달력은 20칸까지(다섯째 주부터 2차의 칸이 찬다)")
	local c0, y0 = Bag.count(h, COIN), Bag.count(h, Winter.COIN2)
	expect(Winter.moreClaim(wn, acct, h, "cal", nil, END - 60, 1) == true and mo.cg[2] == mo.cal[2] and mo.cg[1] == 0, "지금 차수(2차)의 달력을 받는다 · 1차의 것은 그대로")
	expect(Bag.count(h, Winter.COIN2) > y0 or Bag.count(h, COIN) > c0, "엽전이 들어왔다")
	ok, bad = Winter.moreClaim(wn, acct, h, "cal", nil, END - 60, 1)
	expect(ok == nil and bad == "not", "받을 칸이 없으면 받지 못한다")
	expect(Winter.moreClaim(wn, acct, h, "cal", { p = 1 }, END - 60, 1) == true and mo.cg[1] == mo.cal[1], "1차의 달력은 { p = 1 }로 2차에서도 받는다")
	-- ⑨ 저장 · ⑩ 받을 것 · 판
	local back = Winter.unpack(Winter.pack(wn))
	expect(back.mo.st[1] == true and back.mo.sm[2] == true and back.mo.rk.t5 == true and back.mo.rk.u2 == true and back.mo.cal[1] == mo.cal[1] and back.mo.cal[2] == mo.cal[2] and back.mo.cg[1] == mo.cg[1] and back.mo.cg[2] == mo.cg[2], "저장했다 읽어도 같다")
	local v = Winter.view(wn, acct, 1, wk(2))
	expect(v.more ~= nil and v.more.n == 2 and v.more.phase == 1 and v.more.cal == mo.cal[1] and v.more.total == More.total and v.more.pts == More.points(wn, 1), "화면에 보내는 판(지금 차수의 것)")
	expect(#v.more.phases == 2 and v.more.phases[2].cal == mo.cal[2] and v.more.phases[1].stamps == More.stampCount(mo, 1), "판에 차수마다의 것")
	local v5 = Winter.view(wn, acct, 1, wk(6))
	expect(v5.more.phase == 2 and v5.more.pts == More.points(wn, 2), "2차에는 2차의 것이 지금 것")
	-- 옛 저장(차수가 없던 때 — 달력이 수 하나)은 1차의 것으로 읽는다
	do
		local old = More.pack(mo)
		old.cal, old.cg = 9, 4
		local u = More.unpack(old)
		expect(u.cal[1] == 9 and u.cg[1] == 4 and u.cal[2] == 0, "옛 저장의 달력은 1차의 칸으로")
	end
	local fresh = account()
	More.total = 0
	eq(More.ready(fresh.wn.mo, fresh.wn, wk(1)), 0, "새 계정: 받을 것 0")
	More.dayTick(fresh.wn.mo, wk(1))
	More.total = MD.snowman.goals[1]
	eq(More.ready(fresh.wn.mo, fresh.wn, wk(1)), 2, "달력 한 칸 + 눈사람 1단계 = 받을 것 2")
	More.total = total0
end

-- ⑪ 대형마을의 눈싸움 한 판
do
	local MT = Snow.MATCH
	expect(MT ~= nil and #MT.scenes >= 1 and MT.len < MT.every and MT.win > MT.lose, "한 판의 자료")
	for _, sc in MT.scenes do
		expect(Snow.place(sc) and Snow.matchScene(sc) and Snow.matchScene(sc .. "#2"), "큰 마을(눈싸움을 하는 곳 · 채널도) " .. sc)
	end
	expect(not Snow.matchScene(SCENES.start) or table.find(MT.scenes, SCENES.start) ~= nil, "첫 마을은 한 판의 곳이 아니다")
	local T = (math.floor(FROM / MT.every) + 4) * MT.every
	local id, left = Snow.matchAt(T + 10)
	expect(id ~= nil and left == MT.len - 10, "정각 · 30분부터 len초 동안")
	eq(Snow.matchAt(T + MT.len + 1), nil, "그 뒤에는 없다")
	local SF = req("ServerScriptService/server/lune/modules/snowFight")
	local clock, at = 0, T + 10
	Winter.clock = function()
		return at
	end
	local function session(uid, x, scene)
		local h = Hero.new(uid, "axion")
		h.alive, h.x, h.y, h.hp = true, x, 200, 50
		return { player = { UserId = uid }, scene = scene, hero = h, acct = { wn = Winter.new() } }
	end
	local BIG = MT.scenes[1]
	local a, b, c = session(1, 100, BIG), session(2, 160, BIG), session(3, 100, SCENES.start)
	local sessions = { [a.player] = a, [b.player] = b, [c.player] = c }
	local fired, gave = {}, {}
	local deps = {
		sessions = sessions, now = true,
		clock = function()
			return clock
		end,
		fire = function(name, p, ...)
			table.insert(fired, { name = name, p = p, args = { ... } })
		end,
		toRoom = function() end,
		title = function() end,
		give = function(s, n)
			gave[s.player.UserId] = (gave[s.player.UserId] or 0) + n
			return true -- (가방에 들어갔다 — 2026-12-01 밤: 못 받으면 false)
		end,
	}
	local function throw(s)
		clock += 1
		SF.on(s, "scoop", 1, deps)
		clock += 1
		SF.on(s, "throw", 1, deps)
	end
	SF.tick(deps, at)
	local told = 0
	for _, f in fired do
		if f.name == "Megaphone" and f.args[1] == MT.words.start then
			told += 1
			expect(f.p ~= c.player, "첫 마을의 사람에게는 알리지 않는다")
		end
	end
	eq(told, 2, "큰 마을의 두 사람에게 시작을 알린다")
	SF.tick(deps, at + 5)
	local again = 0
	for _, f in fired do
		if f.name == "Megaphone" and f.args[1] == MT.words.start then
			again += 1
		end
	end
	eq(again, 2, "한 판에 한 번만 알린다")
	for _ = 1, MT.minHits do
		throw(a)
	end
	local m = SF.matches[BIG]
	expect(m ~= nil and m.team[1] ~= m.team[2], "던진 사람 · 맞은 사람이 서로 다른 팀에 든다")
	eq(m.score[m.team[1]], MT.minHits, "맞힌 만큼 그 팀의 점수")
	eq(m.score[m.team[2]], 0, "맞은 팀은 0")
	local scoreSeen = false
	for _, f in fired do
		if f.name == "SnowMatch" and f.p == b.player and typeof(f.args[1]) == "string" then
			scoreSeen = true
		end
	end
	expect(scoreSeen, "점수가 바뀌면 그 판의 사람에게 알린다(SnowMatch)")
	expect((a.acct.wn.mo.c.snow or 0) >= MT.minHits, ("던진 수가 주간 테마의 「눈덩이 n번 던지기」에 적힌다(%s — 2026-12-01 밤: 맞히기 → 던지기)"):format(tostring(a.acct.wn.mo.c.snow)))
	-- 끝: 이긴 팀의 다섯 번 넘게 맞힌 사람 = win · 한 번도 못 맞힌 사람은 눈꽃이 없다
	table.clear(fired)
	at = T + MT.len + 5
	SF.tick(deps, at)
	eq(gave[1], MT.win, "이긴 팀(다섯 번 맞힘) = 눈꽃 win")
	eq(gave[2], nil, "맞히지 못한 사람은 받지 못한다")
	eq(SF.matches[BIG], nil, "판이 닫힌다")
	local result = 0
	for _, f in fired do
		if f.name == "Megaphone" then
			result += 1
		end
	end
	eq(result, 2, "두 사람에게 결과를 알린다")
	-- 하루의 수
	local mo = More.new()
	for i = 1, MT.daily do
		expect(More.matchTake(mo, at, MT.daily), ("오늘 %d번째 보상"):format(i))
	end
	expect(not More.matchTake(mo, at, MT.daily), "하루의 수를 넘으면 받지 못한다")
	expect(More.matchTake(mo, at + DAY, MT.daily), "다음 날은 다시")
	Winter.clock = os.time
end

-- 달력의 큰 칸(2026-12-01 밤 최종 점검 — 자료의 열쇠가 글 "7" · "14"라 More.calGift가 수로 찾지 못해 늘 달돈 30을 줬다): 두 차수 모두 7 · 14일째는 자료의 큰 보상
do
	for p, big in (if MD.cal.big[1] == nil then { MD.cal.big } else MD.cal.big) do
		for key, want in big do
			local got = More.calGift(tonumber(key) :: number, p)
			expect(got == want, ("달력 %d차 %s일째 = 큰 보상(달돈 %d개가 아니다)"):format(p, tostring(key), MD.cal.each[1].n))
		end
		local plain = More.calGift(1, p)
		expect(plain == (if p >= 2 then MD.cal.each2 else MD.cal.each), ("달력 %d차 1일째 = 보통 칸"):format(p))
	end
end
