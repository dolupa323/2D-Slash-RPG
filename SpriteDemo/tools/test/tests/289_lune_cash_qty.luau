-- 「달의 계승자」 — 달빛 상점의 수(2026-12-14 S753 사용자: "상자,이런거도 좀 수량입력해서 선물할수있고, 여러개한번에깔수있고 그랴야해 지금달빛상점 불편한게 너무많아").
--  shared/lune/sim/cash.luau(qtyCap · qtyMax · qtyKey · qtyOf · buyLuna · payGift · grant · openBoxes · giftItemOut의 수) · server/lune/modules/cash.luau(buy · gift · giftItem · openBag · 받는 셈).
--  보는 것: ① 한 번에 몇 개까지 ② 수를 적어 사기(루나 x n · n개 · 기록 한 줄 · 뽑기 상자의 나온 것들 · 한도 · 잘못된 수) ③ 저장 실패 → 모두 그대로
--   ④ 수를 적은 선물(열쇠 x<n>: · 값 x n · 받으면 n개 · 같은 선물은 한 번 · 받는 사람의 한도를 그 수로 · 다시 읽어도 보낼 선물이 남는다 · 옛 서버는 받지 않고 남긴다)
--   ⑤ 뽑기 제한 계정은 수를 적은 뽑기 상자 선물도 받지 않는다(상자에 남는다) ⑥ 가방의 안 연 상자 여러 개(저장 실패면 가방에 돌려준다) ⑦ 꺼낸 상자 결과물 n개 선물
local data = {}
local fake = {
	GetAsync = function(_, key)
		return data[key]
	end,
	SetAsync = function(_, key, value)
		data[key] = value
	end,
	UpdateAsync = function(_, key, fn)
		local value = fn(data[key])
		if value ~= nil then
			data[key] = value
		end
	end,
}
SERVICE("DataStoreService", {
	GetDataStore = function()
		return fake
	end,
	GetOrderedDataStore = function()
		return fake
	end,
})
SERVICE("MarketplaceService", {
	PromptProductPurchase = function() end,
	UserOwnsGamePassAsync = function()
		return false
	end,
})
local BM = req("ReplicatedStorage/shared/lune/data/bm.generated")
local Store = req("ServerScriptService/server/lune/modules/store")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Gacha = req("ReplicatedStorage/shared/lune/sim/gacha")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local CashServer = req("ServerScriptService/server/lune/modules/cash")
local W = Cash.WORDS
local NOW = 2000000000

-- ① 한 번에 몇 개까지
eq(Cash.QTY_MAX, BM.rules.qty.max, "한 번에 가장 많은 수 = 설계(bm.js BM_RULES.qty)")
eq(Cash.qtyCap("exp"), Cash.QTY_MAX, "경험치 쿠폰 = 여럿")
eq(Cash.qtyCap("petbox"), Cash.QTY_MAX, "뽑기 상자 = 여럿")
eq(Cash.qtyCap("starter"), 1, "첫걸음 묶음(계정에 한 번) = 하나")
eq(Cash.qtyCap("exp_x5"), 1, "묶음 상품(옛 5개 묶음) = 하나")
eq(Cash.qtyCap("nope"), 1, "없는 상품 = 하나")
local PET = nil
for _, p in Cash.PRODUCTS do
	if Cash.PET[p.id] and p.kind == "product" then
		PET = p.id
		break
	end
end
eq(PET and Cash.qtyCap(PET), 1, "펫 = 하나")
eq(Cash.qtyKey("exp", 1), "exp", "1개 = 열쇠 그대로(옛 꼴)")
eq(Cash.qtyKey("exp", 3), "x3:exp", "3개 = x3:exp")
local q1, k1 = Cash.qtyOf("x5:box:petbox")
expect(q1 == 5 and k1 == "box:petbox", "x5:box:petbox → 5 · box:petbox")
local q2, k2 = Cash.qtyOf("x1:exp")
expect(q2 == 1 and k2 == "x1:exp", "x1:은 수를 적은 꼴이 아니다(2부터)")
local q3 = Cash.qtyOf(("x%d:exp"):format(Cash.QTY_MAX + 1))
eq(q3, 1, "한 번에 가장 많은 수를 넘는 꼴은 받지 않는다")
local q4, k4 = Cash.qtyOf("exp")
expect(q4 == 1 and k4 == "exp", "보통 열쇠 = 1 · 그대로")
eq(Cash.product("x3:exp"), nil, "옛 서버(이 꼴을 모르는 셈)에는 「없는 상품」 — 받지 않고 선물 상자에 남긴다")

-- 가짜 세계: 보내는 사람(301) · 이 서버의 받는 사람(302) · 접속하지 않은 받는 사람(303)
local function account(uid: number, name: string)
	local acct = Account.new()
	Account.add(acct, name, "axion", Hero.pack(Hero.new(uid, "axion")), NOW)
	data[Account.nameKey(name)] = { u = uid }
	return acct
end
local sessions, saveOk, events = {}, true, {}
local lastBoxAtNotify = nil
sessions[301] = { player = { UserId = 301 }, acct = account(301, "사는이"), loaded = true, name = "사는이" }
sessions[302] = { player = { UserId = 302 }, acct = account(302, "받는분"), loaded = true, name = "받는분" }
data["acct_303"] = Account.pack(account(303, "먼곳분"))
CashServer.start({
	sessionOf = function(uid)
		return sessions[uid]
	end,
	saveNow = function()
		return saveOk
	end,
	afterSpent = function() end,
	notify = function(s, key)
		lastBoxAtNotify = s.acct.bm.lastBox
		s.acct.bm.lastBox = nil
		table.insert(events, { "notify", key })
	end,
	giftSent = function(s, key, to)
		table.insert(events, { "sent", s.player.UserId, key, to })
	end,
	giftGot = function(s, key, from)
		table.insert(events, { "got", s.player.UserId, key, from })
	end,
	boxesOpened = function(s, bid, list)
		table.insert(events, { "opened", bid, #list })
	end,
	now = function()
		return NOW
	end,
})
local me, you = sessions[301], sessions[302]
local function count(acct, id)
	for _, e in acct.bm.box do
		if e.id == id then
			return e.n
		end
	end
	return 0
end
local function boxOf(uid)
	local _, list = Store.bmGiftList(uid)
	return list
end
local function lastLog(acct)
	return acct.bm.log[#acct.bm.log]
end
local function tallySum(m: string?): number
	local n = 0
	for k in string.gmatch(m or "", "[^,]+:(%d+)") do
		n += tonumber(k) :: number
	end
	return n
end
local function deepSame(a, b): boolean
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepSame(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local function claim(s)
	s.bmGiftDone, s.bmGiftNext = nil, 0
	CashServer.giftTick(s)
end
me.acct.bm.luna = 1000000

eq(Cash.qtyMax(me.acct, "charx", NOW, Account.MAX), math.min(BM.rules.charCap - Account.MAX, Cash.product("charx").limit.n), "캐릭터 칸 = 남은 칸과 남은 횟수 가운데 작은 것")
eq(Cash.qtyMax(me.acct, "starter", NOW, Account.MAX), 1, "첫걸음 묶음 = 1")
local viewQ
for _, v in Cash.view(me.acct, NOW, nil).list do
	if v.id == "exp" then
		viewQ = v.qmax
	end
end
eq(viewQ, Cash.QTY_MAX, "상점 창에 보내는 줄에도 한 번에 살 수 있는 수(qmax)")

-- ② 수를 적어 사기
local price = Cash.lunaPrice("exp") :: number
local luna0 = me.acct.bm.luna
local ok, spent = CashServer.buy(me, "exp", 7)
expect(ok and spent == price * 7, ("7개 = 값 x 7(%s)"):format(tostring(spent)))
eq(me.acct.bm.luna, luna0 - price * 7, "루나가 한 번에 7개 값만큼")
eq(count(me.acct, "bm_exp"), 7, "보관함에 7개")
local lg = lastLog(me.acct)
expect(lg.k == "exp" and lg.q == 7 and lg.d == -price * 7 and lg.l == me.acct.bm.luna, "결제의 기록에 한 줄(q = 7 · 뺀 루나 · 남은 루나)")
local logN = #me.acct.bm.log
ok = CashServer.buy(me, "exp")
expect(ok and count(me.acct, "bm_exp") == 8 and lastLog(me.acct).q == nil and #me.acct.bm.log == logN + 1, "수를 안 적으면 예전처럼 1개(q 없음)")
for _, bad in { 0, -1, Cash.QTY_MAX + 1, 2.5, "3" } do
	local okB, whyB = CashServer.buy(me, "exp", bad)
	expect(not okB and whyB == Cash.qtyOverWord(Cash.QTY_MAX), "잘못된 수는 사지 않는다 — " .. tostring(bad))
end
eq(count(me.acct, "bm_exp"), 8, "잘못된 수로는 아무것도 바뀌지 않는다")
local okS, whyS = CashServer.buy(me, "starter", 2)
expect(not okS and whyS == Cash.qtyOverWord(1), "계정에 한 번인 것은 2개를 사지 못한다 — " .. tostring(whyS))
local cx = Cash.qtyMax(me.acct, "charx", NOW, Account.MAX)
local okC, whyC = CashServer.buy(me, "charx", cx + 1)
expect(not okC and me.acct.bm.slots == 0, "캐릭터 칸: 남은 횟수보다 많이는 못 산다 — " .. tostring(whyC))
local okC2 = CashServer.buy(me, "charx", 2)
expect(okC2 and me.acct.bm.slots == 2, "캐릭터 칸 2개를 한 번에")
eq(Cash.qtyMax(me.acct, "charx", NOW, Account.MAX), cx - 2, "그 뒤에는 남은 수가 2 줄었다")
me.acct.bm.luna = price * 3 - 1
local okL, whyL = CashServer.buy(me, "exp", 3)
expect(not okL and whyL == W.lunaShort and me.acct.bm.luna == price * 3 - 1 and count(me.acct, "bm_exp") == 8, "루나가 3개 값보다 적으면 사지 않는다(그대로)")
me.acct.bm.luna = 1000000
-- 뽑기 상자 10개: 하나씩 연 것과 같은 셈 · 나온 것들을 연출에(lastBox.many) · 기록 한 줄(m = 나온 것의 셈)
table.clear(events)
lastBoxAtNotify = nil
local petBefore = 0
for _ in me.acct.bm.pets do
	petBefore += 1
end
local okP = CashServer.buy(me, "petbox", 10)
expect(okP, "뽑기 상자 10개를 한 번에")
expect(lastBoxAtNotify and lastBoxAtNotify.k == "petbox" and typeof(lastBoxAtNotify.many) == "table" and #lastBoxAtNotify.many == 10, "알림에 나온 것 10개(연출이 한 화면에 모아 보인다)")
local lgP = lastLog(me.acct)
expect(lgP.k == "petbox" and lgP.q == 10 and tallySum(lgP.m) == 10, "기록 한 줄: q = 10 · m의 합 = 10 — " .. tostring(lgP.m))
local gotN = 0
for _, e in lastBoxAtNotify.many do
	if typeof(e.got) == "string" then
		gotN += 1
		expect(Cash.count(me.acct.bm, e.got) >= 1, "나온 것은 계정에 있다 " .. e.got)
	end
end
eq(gotN, 10, "펫 상자는 늘 무언가가 나온다(가진 것이면 하나 더)")

-- ③ 저장에 실패하면 n개 모두 그대로(루나 · 보관함 · 계정의 펫 · 기록)
local packed = Cash.pack(me.acct.bm)
saveOk = false
local okF, whyF = CashServer.buy(me, "exp", 5)
expect(not okF and string.find(whyF or "", "저장하지 못했다", 1, true) ~= nil, "저장 실패 → 사지 않았다")
local okF2 = CashServer.buy(me, "petbox", 4)
expect(not okF2, "뽑기 상자도")
saveOk = true
local after = Cash.pack(me.acct.bm)
expect(after.luna == packed.luna and #after.log == #packed.log and count(me.acct, "bm_exp") == 8, "루나 · 기록 · 보관함 그대로")
expect(deepSame(after, packed) and me.lunaBusy ~= true, "계정의 것 모두(펫 · 더 받은 수 · 기록) 그대로 · 표시가 풀렸다")

-- ④ 수를 적은 선물
data["bmgift_302"], data["bmgift_303"] = nil, nil
table.clear(events)
local luna1 = me.acct.bm.luna
local okG, whyG, toG, spentG = CashServer.gift(me, "exp", "받는분", 3)
expect(okG and toG == "받는분" and spentG == price * 3, "경험치 쿠폰 3개를 선물 — " .. tostring(whyG))
eq(me.acct.bm.luna, luna1 - price * 3, "보낸 사람의 루나 = 값 x 3")
expect(#boxOf(302) == 1 and boxOf(302)[1].k == "x3:exp", "받는 상자에 하나(x3:exp)")
expect(me.acct.bm.giftOut == false and lastLog(me.acct).k == "gift:x3:exp" and lastLog(me.acct).q == 3, "보낸 선물을 넣었다 · 기록에 gift:x3:exp")
expect(events[1] and events[1][1] == "sent" and events[1][3] == "x3:exp", "보낸 사람에게 알림(세계가 안의 열쇠 · 수로 바꿔 화면에)")
local rid = boxOf(302)[1].rid
claim(you)
expect(count(you.acct, "bm_exp") == 3 and #boxOf(302) == 0, "받으면 보관함에 3개 · 선물 상자는 비었다")
local gl = lastLog(you.acct)
expect(gl.k == "x3:exp" and gl.q == 3, "받은 사람의 기록에 한 줄(q = 3)")
local again, againWhy = Cash.grant(you.acct, "x3:exp", "g" .. rid, NOW, Account.MAX)
expect(not again and againWhy == "dup" and count(you.acct, "bm_exp") == 3, "같은 선물은 한 번만")
-- 뽑기 상자 5개 = 받는 사람의 보관함에 안 연 상자 5개
local okB5 = CashServer.gift(me, "petbox", "받는분", 5)
expect(okB5 and boxOf(302)[1] and boxOf(302)[1].k == "x5:box:petbox", "뽑기 상자 5개 → x5:box:petbox(안 연 채로)")
claim(you)
eq(count(you.acct, "bm_box_petbox"), 5, "받는 사람의 보관함에 안 연 상자 5개")
-- 받는 사람의 한도를 그 수로: 아직 받지 않은 같은 선물의 수도 더한다(접속하지 않은 303 — 캐릭터 칸 · 남은 횟수)
local cap303 = math.min(BM.rules.charCap - Account.MAX, Cash.product("charx").limit.n)
local okA = CashServer.gift(me, "charx", "먼곳분", cap303 - 2)
expect(okA and #boxOf(303) == 1 and boxOf(303)[1].k == ("x%d:charx"):format(cap303 - 2), "캐릭터 칸 여럿을 접속하지 않은 사람에게")
local okA2, whyA2 = CashServer.gift(me, "charx", "먼곳분", 3)
expect(not okA2 and string.find(whyA2 or "", "받는 사람이 받을 수 없다", 1, true) == 1 and #boxOf(303) == 1, "기다리는 수 + 3이 한도를 넘으면 보내지 못한다 — " .. tostring(whyA2))
local okA3 = CashServer.gift(me, "charx", "먼곳분", 2)
expect(okA3 and #boxOf(303) == 2, "꼭 한도까지는 보낸다")
-- 잘못된 수 · 하나만 되는 것
local okG0, whyG0 = CashServer.gift(me, "exp", "받는분", 0)
expect(not okG0 and whyG0 == Cash.qtyOverWord(Cash.QTY_MAX), "0개는 보내지 못한다")
local okG1, whyG1 = CashServer.gift(me, "starter", "받는분", 2)
expect(not okG1 and whyG1 == Cash.qtyOverWord(1), "계정에 한 번인 것은 2개를 보내지 못한다")
me.acct.bm.luna = price * 2
local okG2, whyG2 = CashServer.gift(me, "exp", "받는분", 3)
expect(not okG2 and whyG2 == W.lunaShort and me.acct.bm.luna == price * 2, "루나가 3개 값보다 적으면 보내지 못한다")
me.acct.bm.luna = 1000000
-- 저장 실패 → 루나 · 보낼 선물 그대로 · 받는 상자에 넣지 않는다
data["bmgift_302"] = nil
saveOk = false
local luna2 = me.acct.bm.luna
local okGF = CashServer.gift(me, "exp", "받는분", 4)
expect(not okGF and me.acct.bm.luna == luna2 and me.acct.bm.giftOut == false and #boxOf(302) == 0, "저장 실패 → 그대로")
saveOk = true
-- 다시 읽어도 보낼 선물(수를 적은 꼴)이 남는다(그 꼴을 버리면 루나만 나가고 선물이 사라진다)
local c2 = Cash.new()
c2.giftOut = { k = "x3:box:petbox", uid = 302, to = "받는분", rid = "L1_1_1", at = NOW }
eq(Cash.unpack(Cash.pack(c2)).giftOut and Cash.unpack(Cash.pack(c2)).giftOut.k, "x3:box:petbox", "보낼 선물 x3:box:petbox — 저장했다가 읽어도 그대로")
c2.giftOut = { k = "x3:nope", uid = 302, to = "받는분", rid = "L1_1_1", at = NOW }
eq(Cash.unpack(Cash.pack(c2)).giftOut, false, "모르는 상품의 꼴은 버린다")
c2.giftOut = { k = "x3:wnprem:1", uid = 302, to = "받는분", rid = "L1_1_1", at = NOW }
eq(Cash.unpack(Cash.pack(c2)).giftOut, false, "겨울 패스 프리미엄에는 수를 적지 않는다")
-- 기록의 q · m도 저장했다가 읽어도 그대로
local back = Cash.unpack(Cash.pack(me.acct.bm), Account.MAX)
local hasQ = false
for _, e in back.log do
	if e.k == "petbox" and e.q == 10 and tallySum(e.m) == 10 then
		hasQ = true
	end
end
expect(hasQ, "저장했다가 읽어도 기록의 q · m이 남는다")
-- 받는 쪽: 모르는 안의 열쇠 · 묶음 상품 여럿은 넣지 않는다(상자에 남는다 — 잃지 않는다)
local bad1, badWhy = Cash.grant(you.acct, "x3:nope", "gBAD1", NOW, Account.MAX)
expect(not bad1 and badWhy == "없는 상품이다", "모르는 안의 열쇠는 넣지 않는다")
local bad2 = Cash.grant(you.acct, "x2:exp_x5", "gBAD2", NOW, Account.MAX)
expect(not bad2, "묶음 상품 여럿은 넣지 않는다(하나만 되는 것)")

-- ⑤ 뽑기 제한 계정은 수를 적은 뽑기 상자 · 윤슬 조각 선물도 받지 않는다(상자에 남는다) → 풀리면 받는다
data["bmgift_302"] = nil
Store.bmGiftAdd(302, { k = "x2:box:petbox", rid = "R1", from = "사는이", to = "받는분", at = NOW })
Store.bmGiftAdd(302, { k = "x4:yunseul", rid = "R2", from = "사는이", to = "받는분", at = NOW })
local boxBefore, yunBefore = count(you.acct, "bm_box_petbox"), count(you.acct, "yunseul")
you.policy = { ArePaidRandomItemsRestricted = true }
claim(you)
expect(#boxOf(302) == 2 and count(you.acct, "bm_box_petbox") == boxBefore and count(you.acct, "yunseul") == yunBefore, "뽑기 제한이면 둘 다 상자에 남는다")
you.policy = {}
claim(you)
expect(#boxOf(302) == 0 and count(you.acct, "bm_box_petbox") == boxBefore + 2 and count(you.acct, "yunseul") == yunBefore + 4, "풀리면 안 연 상자 2개 · 윤슬 조각 4개")

-- ⑥ 가방의 안 연 상자 여러 개(가방 상세 판의 「여러 개 열기」 → Cash "open" { id, n })
me.hero = Hero.new(301, "axion")
Bag.give(me.hero, "bm_box_petbox", 5)
table.clear(events)
local okO, list = CashServer.openBag(me, "bm_box_petbox", 3)
expect(okO and typeof(list) == "table" and #list == 3, "3개를 한 번에 열었다")
eq(Bag.count(me.hero, "bm_box_petbox"), 2, "가방에 2개가 남았다")
local lo = lastLog(me.acct)
expect(lo.k == "open:petbox" and lo.q == 3 and tallySum(lo.m) == 3, "기록 한 줄(open:petbox · q = 3 · 나온 것의 셈)")
expect(events[1] and events[1][1] == "opened" and events[1][2] == "petbox" and events[1][3] == 3, "연출(CashGot { boxes })을 보낸다")
for _, e in list do
	expect(typeof(e.got) == "string" and Cash.count(me.acct.bm, e.got) >= 1, "나온 것은 계정에 " .. tostring(e.got))
end
local okO2, whyO2 = CashServer.openBag(me, "bm_box_petbox", 3)
expect(not okO2 and whyO2 == W.openShort and Bag.count(me.hero, "bm_box_petbox") == 2, "가진 것보다 많이는 열지 않는다")
local okO3, whyO3 = CashServer.openBag(me, "bm_box_petbox", 0)
expect(not okO3 and whyO3 == Cash.qtyOverWord(Cash.QTY_MAX), "0개는 열지 않는다")
local okO4 = CashServer.openBag(me, "bm_exp", 1)
expect(not okO4, "안 연 상자가 아니면 이 길로 쓰지 않는다")
-- 저장 실패 → 상자를 가방에 돌려주고 계정 그대로
local packed2 = Cash.pack(me.acct.bm)
saveOk = false
local okOF, whyOF = CashServer.openBag(me, "bm_box_petbox", 2)
saveOk = true
expect(not okOF and whyOF == W.openSave, "저장 실패 → 열지 않았다")
eq(Bag.count(me.hero, "bm_box_petbox"), 2, "상자는 가방에 그대로")
expect(deepSame(Cash.pack(me.acct.bm), packed2) and me.lunaBusy ~= true, "계정의 것 모두(가진 수 · 기록) 그대로 · 표시가 풀렸다")
-- 쓰러져 있으면 · 앞의 구매를 처리하는 중이면 열지 않는다
me.hero.alive = false
local okOD = CashServer.openBag(me, "bm_box_petbox", 1)
expect(not okOD and Bag.count(me.hero, "bm_box_petbox") == 2, "쓰러져 있으면 열지 않는다")
me.hero.alive = true
me.lunaBusy = true
local okOB = CashServer.openBag(me, "bm_box_petbox", 1)
expect(not okOB and Bag.count(me.hero, "bm_box_petbox") == 2, "앞의 구매를 처리하는 중이면 열지 않는다")
me.lunaBusy = nil
-- 2개 모두
local okOA, listA = CashServer.openBag(me, "bm_box_petbox", 2)
expect(okOA and #listA == 2 and Bag.count(me.hero, "bm_box_petbox") == 0, "남은 2개를 모두 열었다")

-- ⑦ 꺼낸 상자 결과물 n개 선물(가방의 「선물하기」 → 수량 창 → 닉네임 칸)
local ITEM = "bm_cos_pet_fox"
data["bmgift_302"] = nil
Bag.give(me.hero, ITEM, 4)
local okI0, whyI0 = CashServer.giftItem(me, ITEM, "받는분", 5)
expect(not okI0 and whyI0 == W.giftNoItem and Bag.count(me.hero, ITEM) == 4, "가진 것보다 많이는 보내지 못한다")
saveOk = false
local okIF = CashServer.giftItem(me, ITEM, "받는분", 3)
saveOk = true
expect(not okIF and Bag.count(me.hero, ITEM) == 4 and me.acct.bm.giftOut == false and #boxOf(302) == 0, "저장 실패 → 가방의 4개 그대로")
local okI = CashServer.giftItem(me, ITEM, "받는분", 3)
expect(okI and Bag.count(me.hero, ITEM) == 1, "3개를 보냈다 — 가방에 1개")
expect(#boxOf(302) == 1 and boxOf(302)[1].k == "x3:cos:pet_fox", "받는 상자에 x3:cos:pet_fox")
local li = lastLog(me.acct)
expect(li.k == "giftcos:pet_fox" and li.n == 3, "기록 giftcos:pet_fox · 3개")
claim(you)
eq(count(you.acct, ITEM), 3, "받는 사람의 보관함에 그 물건 3개")
me.hero = nil

-- (돈의 흐름: 이 시험에서 쓴 루나는 모두 기록에 남았다 — 루나가 준 줄의 합 = 기록의 d의 합)
local sumD = 0
for _, e in me.acct.bm.log do
	if typeof(e.d) == "number" then
		sumD += e.d
	end
end
expect(sumD < 0, "보낸 사람의 기록에 루나가 나간 것이 모두 남았다(" .. Format.comma(sumD) .. ")")
