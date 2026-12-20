-- 「달의 계승자」 — 빼빼로 데이 접속 선물(2026-11-10 — 공방 design/event.js EVENTS.gifts · sim/event.luau Event.giveGifts · 서버 world.luau 1초 걸음).
--  사용자: "11월 11일에 그냥 접속하는 유저들한테 기타아이템에다가 빼빼로 아이템 지급하고 못받은 유저들을 위한 빼빼로다. 이렇게 설명적히게해서 아이템 추가해줘"
--  보는 것: ① 물건(기타 탭 · 이름 · 설명 그대로 · 경매장 불가 갈래) ② 날(한국 시간 11월 11일 0시 ~ 23:59:59) ③ 계정마다 해마다 한 번 · 다음 해 다시
--   ④ 가방 「기타」 탭이 가득하면 못 받고 자리가 나면 받는다 ⑤ 받은 해가 계정 저장에 남는다
local Event = req("ReplicatedStorage/shared/lune/sim/event")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Account = req("ReplicatedStorage/shared/lune/sim/account")

-- ① 물건
local g = nil
for _, x in Event.GIFTS do
	if x.id == "pepero" then
		g = x
	end
end
expect(g ~= nil and g.on[1] == 11 and g.on[2] == 11 and g.tz == 9 and g.n == 1, "빼빼로 데이: 11월 11일(한국 시간) · 하나")
local def = Items.goods("etc_pepero")
expect(def ~= nil and def.tab == "etc" and def.name == "빼빼로", "기타 탭의 「빼빼로」")
eq(def and def.text, "못받은 유저들을 위한 빼빼로다.", "설명 = 사용자의 말 그대로")
eq(def and def.kind, "event", "기간 이벤트의 물건(경매장에 올리지 못한다 — 호박 사탕과 같다)")

-- ② 날: 2026-11-11 0시(한국) = 2026-11-10 15:00(세계 표준시)
local function utc(y, mo, d, h, mi, s)
	return os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s }) + (os.time() - os.time(os.date("!*t", os.time())))
end
local start = utc(2026, 11, 10, 15, 0, 0)
eq(os.date("!%Y-%m-%d %H:%M", start), "2026-11-10 15:00", "셈의 기준 시각(세계 표준시)")
expect(not (Event.giftDay(g, start - 1)), "11월 10일 23:59:59(한국)에는 아니다")
expect((Event.giftDay(g, start)), "11월 11일 0시(한국)부터")
expect((Event.giftDay(g, start + 86399)), "11월 11일 23:59:59(한국)까지")
expect(not (Event.giftDay(g, start + 86400)), "11월 12일 0시(한국)부터는 아니다")

-- ③ 계정마다 해마다 한 번
local acct = Account.new()
local h = Hero.new(1, "riven")
Hero.setLevel(h, 30)
local given, full = Event.giveGifts(acct, h, start + 3600)
eq(#given, 1, "그날 처음: 받는다")
eq(#full, 0, "가방에 자리가 있다")
eq(Bag.count(h, "etc_pepero"), 1, "가방에 빼빼로 하나")
local again = Event.giveGifts(acct, h, start + 7200)
eq(#again, 0, "같은 날 다시는 아니다(계정마다 한 번)")
local h2 = Hero.new(2, "axion")
eq(#Event.giveGifts(acct, h2, start + 9000), 0, "같은 계정의 다른 캐릭터도 아니다")
eq(#Event.giveGifts(acct, h, start + 86400 * 2), 0, "날이 지나면 없다")
local nextYear = utc(2027, 11, 10, 15, 30, 0)
eq(#Event.giveGifts(acct, h, nextYear), 1, "다음 해 11월 11일에는 다시")

-- ④ 가방 「기타」 탭이 가득하면 못 받고, 자리가 나면 받는다
do
	local a2 = Account.new()
	local hb = Hero.new(3, "mooni")
	Hero.setLevel(hb, 30)
	local guard = 0
	while Bag.room(hb, "etc_pepero") > 0 and guard < 500 do
		guard += 1
		Bag.give(hb, "etc_candy", Items.goods("etc_candy").stack)
	end
	eq(Bag.room(hb, "etc_pepero"), 0, "기타 탭을 가득 채웠다")
	local g1, f1 = Event.giveGifts(a2, hb, start + 60)
	expect(#g1 == 0 and #f1 == 1, "가득: 못 받는다(다음에 다시)")
	eq(a2.evGift.pepero, nil, "받은 해를 적지 않는다")
	-- 한 칸 비운다
	local stack = Items.goods("etc_candy").stack
	Bag.take(hb, "etc_candy", stack)
	local g2 = Event.giveGifts(a2, hb, start + 120)
	eq(#g2, 1, "자리가 나면 받는다")
	eq(Bag.count(hb, "etc_pepero"), 1, "빼빼로 하나")
end

-- ⑤ 저장
do
	local back = Account.unpack(Account.pack(acct))
	expect(back ~= nil and back.evGift.pepero == 2027, "받은 해가 계정 저장에 남는다")
	local old = Account.pack(Account.new())
	old.evGift = nil
	local b2 = Account.unpack(old)
	-- (evGift에는 경험치 보정을 한 번 했다는 표시 xpfix150 · xpcut1209 · xpback1209도 든다 — 2026-12-09 S689 · S690 · S691 sim/account.luau: 선물만 센다)
	local function gifts(t)
		local n = 0
		for id in t do
			if id ~= Account.XPFIX_ID and id ~= Account.XPCUT_ID and id ~= Account.XPBACK_ID then
				n += 1
			end
		end
		return n
	end
	expect(b2 ~= nil and gifts(b2.evGift) == 0, "그 전의 저장 = 아직 안 받음")
	local bad = Account.pack(Account.new())
	bad.evGift = { pepero = "x", [string.rep("a", 30)] = 2026 }
	local b3 = Account.unpack(bad)
	expect(b3 ~= nil and gifts(b3.evGift) == 0, "이상한 값은 버린다")
end

-- ⑥ 손난로 · 크리스마스 케이크(2026-12-20 S805 — 사용자 "기타아이탬 2개만들어줘 / 오늘접속하면 주는 손난로 / 항상따뜻하길 바래요 라고 설명적힌 /
--    하나는 크리스마스케이크 이브랑 크리스마스당일 접속유저한테지급, / 솔로인 유저를 놀리는내용으로")
do
	local function gift(id)
		for _, x in Event.GIFTS do
			if x.id == id then
				return x
			end
		end
		return nil
	end
	-- 손난로: 12월 21일 ~ 23일(한국) · 계정마다 한 번(2026-12-21 S817 — 사용자 "손난로 게시하는 일자로 바꾸고" · 전에는 12월 20일 하루)
	local w = gift("warmer")
	expect(w ~= nil and w.on[1] == 12 and w.on[2] == 21 and w.to ~= nil and w.to[1] == 12 and w.to[2] == 23 and w.tz == 9 and w.n == 1, "손난로: 12월 21일 ~ 23일(한국 시간) · 하나")
	local wd = Items.goods("etc_warmer")
	expect(wd ~= nil and wd.tab == "etc" and wd.name == "손난로" and wd.kind == "event", "기타 탭의 「손난로」(경매장 불가 갈래)")
	eq(wd and wd.text, "항상 따뜻하길 바래요.", "손난로 설명 = 사용자의 말")
	eq(wd and wd.icon, "etc_warmer", "손난로는 제 그림")
	local w0 = utc(2026, 12, 20, 15, 0, 0) -- 12월 21일 0시(한국)
	expect(not (Event.giftDay(w, w0 - 1)), "12월 20일 23:59:59(한국)에는 아니다")
	expect((Event.giftDay(w, w0)), "12월 21일 0시(한국)부터")
	expect((Event.giftDay(w, w0 + 86400 * 3 - 1)), "12월 23일 23:59:59(한국)까지")
	expect(not (Event.giftDay(w, w0 + 86400 * 3)), "12월 24일 0시(한국)부터는 아니다")

	-- 크리스마스 케이크: 12월 24일 0시 ~ 25일 23:59:59(한국) · 계정마다 한 번
	local c = gift("xmascake")
	expect(c ~= nil and c.on[1] == 12 and c.on[2] == 24 and c.to ~= nil and c.to[1] == 12 and c.to[2] == 25 and c.tz == 9 and c.n == 1, "케이크: 12월 24일 ~ 25일(한국 시간) · 하나")
	local cd = Items.goods("etc_xmascake")
	expect(cd ~= nil and cd.tab == "etc" and cd.name == "크리스마스 케이크" and cd.kind == "event", "기타 탭의 「크리스마스 케이크」(경매장 불가 갈래)")
	expect(cd ~= nil and string.find(cd.text, "혼자", 1, true) ~= nil, "케이크 설명은 혼자인 사람을 놀린다")
	eq(cd and cd.icon, "etc_xmascake", "케이크는 제 그림")
	local c0 = utc(2026, 12, 23, 15, 0, 0) -- 12월 24일 0시(한국)
	expect(not (Event.giftDay(c, c0 - 1)), "12월 23일 23:59:59(한국)에는 아니다")
	expect((Event.giftDay(c, c0)), "12월 24일 0시(한국)부터")
	expect((Event.giftDay(c, c0 + 86400 + 3600)), "12월 25일(한국)에도")
	expect((Event.giftDay(c, c0 + 86400 * 2 - 1)), "12월 25일 23:59:59(한국)까지")
	expect(not (Event.giftDay(c, c0 + 86400 * 2)), "12월 26일 0시(한국)부터는 아니다")

	-- 받기: 21일에 손난로만 · 24일에 케이크 · 25일에 다시는 아니다 · 이브에 안 들어온 계정은 25일에 받는다
	local a = Account.new()
	local hh = Hero.new(4, "salamander")
	Hero.setLevel(hh, 30)
	local g1 = Event.giveGifts(a, hh, w0 + 3600)
	expect(#g1 == 1 and g1[1].id == "warmer", "12월 21일: 손난로 하나")
	eq(#Event.giveGifts(a, hh, w0 + 86400 + 3600), 0, "22일에는 다시 주지 않는다(계정마다 한 번)")
	eq(Bag.count(hh, "etc_warmer"), 1, "가방에 손난로 하나")
	eq(Bag.count(hh, "etc_xmascake"), 0, "21일에는 케이크가 없다")
	local g2 = Event.giveGifts(a, hh, c0 + 600)
	expect(#g2 == 1 and g2[1].id == "xmascake", "12월 24일: 케이크 하나")
	eq(#Event.giveGifts(a, hh, c0 + 86400 + 600), 0, "25일에는 다시 주지 않는다(계정마다 한 번)")
	eq(Bag.count(hh, "etc_xmascake"), 1, "케이크는 하나")
	local a3 = Account.new()
	local h3 = Hero.new(5, "reaper")
	Hero.setLevel(h3, 30)
	local g3 = Event.giveGifts(a3, h3, c0 + 86400 + 600)
	expect(#g3 == 1 and g3[1].id == "xmascake", "이브에 안 들어온 계정은 25일에 받는다")
	eq(#Event.giveGifts(a3, h3, utc(2027, 12, 24, 3, 0, 0)), 1, "다음 해 크리스마스에는 다시")

	-- 해를 넘는 기간(12월 31일 ~ 1월 1일)은 시작한 해로 센다 — 두 날에 두 번 주지 않는다
	local ny = { id = "ny", on = { 12, 31 }, to = { 1, 1 }, tz = 9, n = 1, item = "etc_warmer" }
	local on1, y1 = Event.giftDay(ny, utc(2026, 12, 30, 16, 0, 0))
	local on2, y2 = Event.giftDay(ny, utc(2026, 12, 31, 16, 0, 0))
	expect(on1 and on2 and y1 == 2026 and y2 == 2026, "12월 31일 · 1월 1일 = 같은 해(2026)")
	expect(not (Event.giftDay(ny, utc(2027, 1, 1, 16, 0, 0))), "1월 2일은 아니다")
end
