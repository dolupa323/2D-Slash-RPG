-- [lune] 겨울 패스 프리미엄 선물하기 (2026-12-04 S615 — 사용자: "지금 패스 선물하기 안된다는데?" → "겨울패스 프리미엄 말하는거야").
--  server/lune/modules/cash.luau CashServer.winterPremiumGift(보내는 쪽) · claimGifts → claimPremium(받는 쪽) · sim/winter.luau Winter.giftKey · giftOf · giftPremium ·
--  sim/cash.luau Cash.payGiftAs · gotGiftAs. 선물 상자 = store.luau bmgift_<계정>(달빛 상점의 선물과 같은 길 — 116이 그 길을 본다).
--   ① 열쇠 · 받는 셈  ② 보내지 못하는 것(이벤트 밖 · 나에게 · 없는 닉네임 · 루나 모자람)  ③ 접속 중인 사람에게 → 바로 그 장의 프리미엄  ④ 이미 가진 사람에게는 못 보낸다
--   ⑤ 접속하지 않은 사람 → 기다리는 동안 같은 선물은 또 못 보낸다 → 들어오면 켜진다  ⑥ 받을 때 이미 가졌으면 그 값의 루나로(한 번만)  ⑦ 받는 쪽 저장 실패 → 되돌리고 상자에 남는다
--   ⑧ 이벤트가 끝난 뒤에 받으면 루나로  ⑨ 2차 동안은 2차의 프리미엄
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
local Store = req("ServerScriptService/server/lune/modules/store")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local CashServer = req("ServerScriptService/server/lune/modules/cash")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local WW, CW = Winter.WORDS, Cash.WORDS
local P1, P2 = Winter.PASSES[1], Winter.PASSES[2]
local PRICE = P1.premium.luna
local now = Winter.at(P1.from) + 3600 -- 1차(첫눈 패스) 동안
Winter.clock = function()
	return now
end

-- ① 열쇠 · 받는 셈
eq(Winter.giftKey(1), "wnprem:1", "열쇠 = wnprem:<장>")
expect(Winter.giftOf("wnprem:1") == 1 and Winter.giftOf("wnprem:2") == (if P2 then 2 else nil), "열쇠 → 장")
do -- (2026-12-12 S735) 아직 넣지 못한 프리미엄 선물을 저장했다 읽어도 남는다(전: 버려져 루나만 나가고 선물이 사라졌다)
	local CashS = req("ReplicatedStorage/shared/lune/sim/cash")
	local c = CashS.new()
	c.giftOut = { k = "wnprem:1", uid = 9, to = "나", rid = "L1_2_3", at = 1 }
	local back = CashS.unpack(CashS.pack(c))
	expect(back.giftOut and back.giftOut.k == "wnprem:1" and back.giftOut.rid == "L1_2_3", "「보낼 선물」(겨울 패스 프리미엄) 그대로")
	c.giftOut.k = "wnprem:x"
	expect(CashS.unpack(CashS.pack(c)).giftOut == false, "모르는 열쇠는 버린다")
end
expect(Winter.giftOf("wnprem:9") == nil and Winter.giftOf("bagx") == nil and Winter.giftOf(nil) == nil, "없는 장 · 다른 선물은 아니다")
expect(not Winter.hasPremium(nil, 1), "표가 없으면 프리미엄도 없다")
local t0 = Winter.new()
eq(Winter.giftPremium(t0, 1), "prem", "받으면 켜진다")
expect(Winter.hasPremium(t0, 1) and not Winter.hasPremium(t0, 2), "그 장만")
eq(Winter.giftPremium(t0, 1), "have", "이미 있으면 have")
local tEnd = Winter.new()
eq(Winter.giftPremium(tEnd, 1, Winter.END + 10), "off", "이벤트가 끝났으면 off")
expect(not Winter.hasPremium(tEnd, 1), "… 그때는 바꾸지 않는다")
eq(Winter.giftName(1), P1.name .. " 프리미엄", "선물의 이름")

-- 가짜 세계: 보내는 사람(301) · 이 서버에 있는 받는 사람(302) · 접속하지 않은 받는 사람(303 — 저장된 계정만)
local function account(uid: number, name: string)
	local acct = Account.new()
	Account.add(acct, name, "axion", Hero.pack(Hero.new(uid, "axion")), now)
	data[Account.nameKey(name)] = { u = uid }
	return acct
end
local sessions, saveOk, events = {}, true, {}
sessions[301] = { player = { UserId = 301 }, acct = account(301, "프리보내는이"), loaded = true, name = "프리보내는이" }
sessions[302] = { player = { UserId = 302 }, acct = account(302, "프리받는이"), loaded = true, name = "프리받는이" }
data["acct_303"] = Account.pack(account(303, "프리멀리"))
CashServer.start({
	sessionOf = function(uid)
		return sessions[uid]
	end,
	saveNow = function()
		return saveOk
	end,
	afterSpent = function() end,
	notify = function() end,
	giftSent = function(s, key, to)
		table.insert(events, { "sent", s.player.UserId, key, to })
	end,
	giftGot = function(s, key, from, more)
		table.insert(events, { "got", s.player.UserId, key, from, more and more.luna })
	end,
	now = function()
		return now
	end,
})
local me, you = sessions[301], sessions[302]
local function boxOf(uid)
	local _, list = Store.bmGiftList(uid)
	return list
end
local function lastLog(acct)
	return acct.bm.log[#acct.bm.log]
end
local function claim(s)
	s.bmGiftDone, s.bmGiftNext = nil, 0
	CashServer.giftTick(s)
end

-- ② 보내지 못하는 것
local keep = now
now = Winter.FROM - 10
me.acct.bm.luna = 5000
local ok, why = CashServer.winterPremiumGift(me, "프리받는이")
expect(not ok and why == WW.off, "이벤트 전에는 보내지 못한다 — " .. tostring(why))
now = keep
ok, why = CashServer.winterPremiumGift(me, "프리보내는이")
expect(not ok and why == WW.premiumGiftSelf, "나에게는 못 보낸다 — " .. tostring(why))
ok, why = CashServer.winterPremiumGift(me, "아무도아닌이")
expect(not ok and why == "「아무도아닌이」 닉네임은 없다", "없는 닉네임 — " .. tostring(why))
ok, why = CashServer.winterPremiumGift(me, "  ")
expect(not ok and why == CW.giftNeedName, "닉네임을 적지 않았다 — " .. tostring(why))
me.acct.bm.luna = PRICE - 1
ok, why = CashServer.winterPremiumGift(me, "프리받는이")
expect(not ok and why == WW.lunaShort and #boxOf(302) == 0, "루나가 모자라면 보내지 못한다 — " .. tostring(why))
me.acct.bm.luna = 5000

-- ③ 이 서버에 있는 사람에게 → 바로 그 장의 프리미엄
local spent
ok, why, _, spent = CashServer.winterPremiumGift(me, " 프리받는이 ")
expect(ok and spent == PRICE, "보냈다 — " .. tostring(why))
eq(me.acct.bm.luna, 5000 - PRICE, "보낸 사람의 루나가 그 장의 값만큼 줄었다")
local lg = lastLog(me.acct)
expect(lg and lg.k == "gift:wnprem:1" and lg.d == -PRICE and lg.l == 5000 - PRICE, "결제의 기록에 gift:wnprem:1 · -값 · 남은 루나")
expect(me.acct.bm.giftOut == false, "받는 상자에 넣었으니 「보낼 선물」을 지웠다")
expect(not Winter.hasPremium(me.acct.wn, 1), "보낸 사람의 프리미엄은 켜지지 않는다")
local box = boxOf(302)
expect(#box == 1 and box[1].k == "wnprem:1" and box[1].from == "프리보내는이", "받는 계정의 선물 상자에 wnprem:1")
expect(events[1] and events[1][1] == "sent" and events[1][3] == "wnprem:1" and events[1][4] == "프리받는이", "보낸 사람에게 「보냈다」(CashGot wnprem:1)")
local luna0 = you.acct.bm.luna or 0
claim(you)
expect(Winter.hasPremium(you.acct.wn, 1), "받는 사람의 1차 프리미엄이 켜졌다")
expect(not Winter.hasPremium(you.acct.wn, 2), "2차는 그대로")
eq(you.acct.bm.luna or 0, luna0, "루나로 바꾸지 않았다")
eq(#boxOf(302), 0, "선물 상자를 비웠다")
local got = events[#events]
expect(got and got[1] == "got" and got[2] == 302 and got[3] == "wnprem:1" and got[4] == "프리보내는이" and got[5] == nil, "받는 사람에게 「프리보내는이님이 보낸 선물」")
local wnSaved = Winter.unpack(Winter.pack(you.acct.wn))
expect(Winter.hasPremium(wnSaved, 1), "저장했다가 읽어도 켜져 있다")
claim(you)
eq(you.acct.bm.luna or 0, luna0, "두 번 받지 않는다")

-- ④ 이미 가진 사람에게는 못 보낸다(루나 그대로)
local before = me.acct.bm.luna
ok, why = CashServer.winterPremiumGift(me, "프리받는이")
expect(not ok and why == Format.fill(WW.premiumGiftHave, { to = "프리받는이", name = Winter.giftName(1) }), "이미 가진 사람 — " .. tostring(why))
eq(me.acct.bm.luna, before, "루나 그대로")

-- ⑤ 접속하지 않은 사람 → 기다리는 동안 같은 선물은 또 못 보낸다 → 들어오면 켜진다
ok, why = CashServer.winterPremiumGift(me, "프리멀리")
expect(ok, "접속하지 않은 사람에게도 보낸다 — " .. tostring(why))
eq(#boxOf(303), 1, "그 계정의 상자에")
before = me.acct.bm.luna
ok, why = CashServer.winterPremiumGift(me, "프리멀리")
expect(not ok and why == Format.fill(WW.premiumGiftWait, { to = "프리멀리", name = Winter.giftName(1) }), "아직 받지 않은 같은 선물이 있으면 못 보낸다 — " .. tostring(why))
eq(me.acct.bm.luna, before, "루나 그대로")
sessions[303] = { player = { UserId = 303 }, acct = Account.unpack(data["acct_303"]), loaded = true, name = "프리멀리" }
claim(sessions[303])
expect(Winter.hasPremium(sessions[303].acct.wn, 1), "들어오면 1차 프리미엄이 켜진다(겨울 이벤트에 처음 들어온 계정도)")
eq(#boxOf(303), 0, "상자를 비웠다")

-- ⑥ 받을 때 이미 가졌으면 그 값의 루나로(한 번만)
Store.bmGiftAdd(302, { k = "wnprem:1", rid = "TESTX1", from = "누군가", to = "프리받는이", at = now })
luna0 = you.acct.bm.luna or 0
claim(you)
eq(you.acct.bm.luna, luna0 + PRICE, "이미 가졌다 → 그 값의 루나")
lg = lastLog(you.acct)
expect(lg and lg.k == "wnprem:1" and lg.d == PRICE and lg.l == luna0 + PRICE, "받는 쪽 기록에 +값 · 남은 루나")
got = events[#events]
expect(got and got[1] == "got" and got[5] == PRICE, "알림에 루나로 받은 수")
Store.bmGiftAdd(302, { k = "wnprem:1", rid = "TESTX1", from = "누군가", to = "프리받는이", at = now }) -- (저장 뒤 상자에서 지우기 전에 서버가 꺼졌다 — 같은 번호가 다시)
claim(you)
eq(you.acct.bm.luna, luna0 + PRICE, "같은 선물 번호는 한 번만")
eq(#boxOf(302), 0, "상자는 비운다")

-- ⑦ 받는 쪽 저장 실패 → 되돌리고 상자에 남는다 · 다음에 받는다
data["acct_304"] = Account.pack(account(304, "프리넷째"))
sessions[304] = { player = { UserId = 304 }, acct = Account.unpack(data["acct_304"]), loaded = true, name = "프리넷째" }
ok, why = CashServer.winterPremiumGift(me, "프리넷째")
expect(ok, "넷째에게 보냈다 — " .. tostring(why))
saveOk = false
claim(sessions[304])
expect(not Winter.hasPremium(sessions[304].acct.wn, 1), "저장하지 못했으면 켜지 않은 것으로 되돌린다")
eq(#boxOf(304), 1, "선물은 상자에 남는다")
saveOk = true
claim(sessions[304])
expect(Winter.hasPremium(sessions[304].acct.wn, 1) and #boxOf(304) == 0, "다음에 받는다")

-- ⑧ 이벤트가 끝난 뒤에 받으면 루나로
data["acct_305"] = Account.pack(account(305, "프리늦게"))
ok, why = CashServer.winterPremiumGift(me, "프리늦게")
expect(ok, "다섯째에게 보냈다(접속하지 않음) — " .. tostring(why))
now = Winter.END + 60
sessions[305] = { player = { UserId = 305 }, acct = Account.unpack(data["acct_305"]), loaded = true, name = "프리늦게" }
local l5 = sessions[305].acct.bm.luna or 0
claim(sessions[305])
expect(not Winter.hasPremium(sessions[305].acct.wn, 1) and sessions[305].acct.bm.luna == l5 + PRICE, "이벤트가 끝난 뒤에 받았다 → 그 값의 루나")
ok, why = CashServer.winterPremiumGift(me, "프리받는이")
expect(not ok and why == WW.off, "끝난 뒤에는 보내지 못한다 — " .. tostring(why))

-- ⑨ 2차 동안은 2차의 프리미엄
if P2 then
	now = Winter.at(P2.from) + 3600
	data["acct_306"] = Account.pack(account(306, "프리여섯"))
	sessions[306] = { player = { UserId = 306 }, acct = Account.unpack(data["acct_306"]), loaded = true, name = "프리여섯" }
	local l0 = me.acct.bm.luna
	ok, why, _, spent = CashServer.winterPremiumGift(me, "프리여섯")
	expect(ok and spent == P2.premium.luna and me.acct.bm.luna == l0 - P2.premium.luna, "2차의 값 — " .. tostring(why))
	expect(boxOf(306)[1] and boxOf(306)[1].k == "wnprem:2", "열쇠 wnprem:2")
	claim(sessions[306])
	expect(Winter.hasPremium(sessions[306].acct.wn, 2) and not Winter.hasPremium(sessions[306].acct.wn, 1), "2차 프리미엄만 켜진다")
	-- 1차 프리미엄을 받은 사람도 2차는 따로 받는다
	ok, why = CashServer.winterPremiumGift(me, "프리받는이")
	expect(ok, "1차를 가진 사람에게 2차를 보낸다 — " .. tostring(why))
	claim(you)
	expect(Winter.hasPremium(you.acct.wn, 2), "2차도 켜졌다")
end
Winter.clock = os.time
