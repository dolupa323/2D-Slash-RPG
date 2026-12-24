-- 「달의 계승자」 — 겨울 카운트다운(2026-11-24 — 공방 js/lune/design/winter.js)
--  사용자: "겨울이벤트 카운트다운 이벤트는 11월 25일부터~ 12월 2일까지고 겨울이벤트 시작은 12월 3일 부터 시작이야
--   카운트 다운 보상은 출석은 카운트다운때 하는거고 , 보상수령은 겨울이벤트 시작하고 수령할수있는거야"
--  셈: shared/lune/sim/countdown.luau / 저장: account.luau의 cd / 서버: world.luau의 Countdown / 창: client/lune/ui/countdownWindow.luau
--  보는 것: 날짜(한국 시간) · 하루 한 번 도장 · 카운트다운 밖에서는 안 찍힌다 · 12월 3일 전에는 못 받는다 · 앞에서부터 받기 · 가방이 차면 남김 · 여덟 칸이면 칭호 ·
--   받는 기간이 지나면 못 받는다 · 저장 · 서버의 흐름 · 창의 글(한국어 · 영문 모두 칸에 든다) · 「받기」는 받는 기간에만 켜진다
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Countdown = req("ReplicatedStorage/shared/lune/sim/countdown")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local D = WN.countdown

local DAY = 86400
local FROM = 1795532400 -- 2026-11-25 00:00 (한국 시간) = 2026-11-24 15:00 (세계 표준시)
local OPEN = FROM + 8 * DAY -- 2026-12-03 00:00
local END = OPEN + 29 * DAY -- 2027-01-01 00:00 (12월 31일의 끝)

-- ---- 1) 자료 · 날짜 ----
eq(D.days, 8, "여덟 칸")
eq(#D.rewards, D.days, "칸마다 보상")
eq(D.title.at, D.days, "칭호는 마지막 칸")
expect(Titles.def(D.title.id) ~= nil, "칭호가 칭호 목록에 있다")
-- 칸의 보상 = [물건, 수]들: 물건은 있는 아이템이거나 dustBox · moneyBag(달빛 상점의 달가루 상자 · 달돈 주머니 — 레벨대마다)
local want = {} -- 여덟 칸의 합 { [설계의 이름] = 수 }
for i, r in D.rewards do
	expect(#r >= 1, "빈 칸이 없다 " .. i)
	for _, e in r do
		local what, n = e[1], e[2]
		expect(what == "dustBox" or what == "moneyBag" or Items.goods(what) ~= nil, ("있는 물건 %d %s"):format(i, tostring(what)))
		expect(typeof(n) == "number" and n > 0 and n == math.floor(n), "보상의 수 " .. i)
		want[what] = (want[what] or 0) + n
	end
end
eq(want.ticket_star17, 1, "140제 17성 확정 강화권 하나")
expect((want.yunseul_nt or 0) >= 5, "윤슬 조각 몇 개")
expect(Items.goods("ticket_star17") ~= nil and Items.bound({ id = "ticket_star17" }) == true or Items.goods("ticket_star17").bound == true, "강화권은 경매장에 올리지 못한다")
for _, k in D.big do
	expect(k >= 1 and k <= D.days, "큰 칸의 번호")
end
-- 레벨대(달가루 상자 · 달돈 주머니의 크기)
eq(Countdown.bandOf(1), 1, "Lv.1의 레벨대")
eq(Countdown.bandOf(35), 30, "Lv.35의 레벨대")
eq(Countdown.bandOf(200), 150, "Lv.200의 레벨대(가장 높은 150)")
expect(Items.goods("bm_dust_150") ~= nil and Items.goods("bm_money_150") ~= nil, "그 레벨대의 상자 · 주머니가 있다")
eq(Countdown.parts(2, 150)[1].id, "bm_dust_150", "달가루 상자 = 그 레벨대의 것")
eq(Countdown.parts(7, 1)[1].id, "ticket_star17", "일곱째 칸 = 강화권")
eq(Countdown.FROM, FROM, "11월 25일 0시(한국 시간)")
eq(Countdown.OPEN, OPEN, "12월 3일 0시(한국 시간)")
eq(Countdown.END, END, "12월 31일의 끝")
eq(select(1, Countdown.phase(FROM - 1)), "before", "11월 24일 23:59:59 = 아직")
local p, d = Countdown.phase(FROM)
expect(p == "count" and d == 8, ("첫날 = D-8 (%s %d)"):format(p, d))
p, d = Countdown.phase(FROM + DAY - 1)
expect(p == "count" and d == 8, "첫날의 끝도 D-8")
p, d = Countdown.phase(FROM + DAY)
expect(p == "count" and d == 7, "둘째 날 = D-7")
p, d = Countdown.phase(OPEN - 1)
expect(p == "count" and d == 1, "12월 2일 23:59:59 = D-1")
eq(select(1, Countdown.phase(OPEN)), "claim", "12월 3일 0시 = 받는 기간")
eq(select(1, Countdown.phase(END - 1)), "claim", "12월 31일 23:59:59 = 받는 기간")
eq(select(1, Countdown.phase(END)), "over", "1월 1일 = 끝")
expect(not Countdown.shown(FROM - 1) and Countdown.shown(FROM) and Countdown.shown(END - 1) and not Countdown.shown(END), "메뉴에 보이는 때 = 카운트다운 ~ 받는 기간")

-- ---- 2) 도장 ----
local t = Countdown.new()
expect(not Countdown.checkIn(t, FROM - 60), "카운트다운 전에는 안 찍힌다")
expect(Countdown.checkIn(t, FROM + 60), "첫날 들어오면 찍힌다")
expect(not Countdown.checkIn(t, FROM + 3600), "같은 날 두 번은 아니다")
eq(t.n, 1, "도장 하나")
expect(Countdown.checkIn(t, FROM + DAY + 5), "다음 날 또")
expect(Countdown.checkIn(t, FROM + 4 * DAY + 5), "이틀을 빠져도 쌓인다")
eq(t.n, 3, "도장 셋")
eq(Countdown.ready(t, FROM + 4 * DAY + 5), 0, "카운트다운 동안은 받을 것이 없다(메뉴의 점 없음)")
eq(Countdown.ready(t, OPEN + 5), 3, "받는 기간: 받을 칸 셋")
-- 보충 도장(2026-12-05 사용자 "카운트다운 출석체크 왜고장난거야? 맨날접속했는데" — 퍼블리시 전에 열린 옛 서버에서 논 날은 찍히지 않았고 어느 날인지는 기록에 없다):
--  도장이 하나 이상 · 여덟 개가 안 된 계정은 받는 기간 동안 접속한 날마다 하나씩 더 찍힌다
expect(D.makeUp ~= nil and D.makeUp ~= false, "보충 도장이 켜져 있다(공방 winter.js countdown.makeUp)")
expect(Countdown.makeUpOn(t, OPEN + 5), "도장 셋인 계정 = 보충 도장을 받는다")
expect(Countdown.checkIn(t, OPEN + 5), "겨울 이벤트가 시작한 뒤에 들어오면 보충 도장")
eq(t.n, 4, "넷")
expect(not Countdown.checkIn(t, OPEN + 3600), "보충 도장도 하루 하나")
eq(Countdown.ready(t, OPEN + 3600), 4, "받을 칸 넷")
expect(Countdown.view(t, OPEN + 3600).mk == true, "창에 알린다(보충 도장의 안내 한 줄)")
for i = 1, 4 do
	expect(Countdown.checkIn(t, OPEN + i * DAY + 5), "다음 날 또 보충 " .. i)
end
eq(t.n, 8, "여덟에서 멈춘다")
expect(not Countdown.checkIn(t, OPEN + 6 * DAY + 5) and not Countdown.makeUpOn(t, OPEN + 6 * DAY + 5), "여덟이면 더 찍히지 않는다")
expect(Countdown.view(t, OPEN + 6 * DAY + 5).mk == nil, "여덟이면 안내도 없다")
-- 출석 늘리기(2026-12-06 사용자: "카운트다운 이벤트 출석 기간 늘려주자 … 후발주자들 못받는거 조금 서럽잖아"): 한 번도 오지 않은 계정도 받는 기간(12월 31일까지) 동안 날마다 하나
eq(D.makeUp.min, 0, "도장이 없는 계정도 보충 도장을 받는다(makeUp.min 0)")
local none = Countdown.new()
expect(Countdown.checkIn(none, OPEN + 5) and none.n == 1, "카운트다운에 한 번도 오지 않은 계정도 12월 3일에 들어오면 도장 하나")
expect(not Countdown.checkIn(none, OPEN + 3600) and none.n == 1, "하루 하나")
local lateMk = Countdown.new()
Countdown.checkIn(lateMk, FROM + 100)
expect(not Countdown.checkIn(lateMk, END + 5) and lateMk.n == 1, "받는 기간이 지나면 보충 도장도 없다")
-- 밀린 도장(2026-12-06 사용자: "지금 12월6일이니까 못받은 도장 채워주고" — 공방 winter.js countdown.backPay = 12월 3 ~ 6일):
--  받는 기간에 처음 들어오면 계정에 한 번 — 그 날들 가운데 오늘 전의 날 수만큼 · 오늘의 도장은 따로 하나 · 여덟에서 멈춘다
expect(typeof(D.backPay) == "table", "밀린 도장이 켜져 있다")
local DEC6, DEC7, DEC20 = OPEN + 3 * DAY + 5, OPEN + 4 * DAY + 5, OPEN + 17 * DAY + 5
local late = Countdown.new()
eq(Countdown.backPayDays(late, DEC6), 3, "12월 6일에 처음 들어오면 밀린 날 = 3 · 4 · 5일")
expect(Countdown.checkIn(late, DEC6), "12월 6일: 찍혔다")
eq(late.n, 4, "밀린 셋 + 오늘 하나 = 넷")
expect(not Countdown.checkIn(late, DEC6 + 3600) and late.n == 4, "같은 날 다시 들어와도 더 없다")
expect(Countdown.checkIn(late, DEC7) and late.n == 5, "다음 날은 하나만(밀린 도장은 한 번)")
eq(Countdown.backPayDays(late, DEC20), 0, "이미 받았다")
local late7 = Countdown.new()
Countdown.checkIn(late7, DEC7)
eq(late7.n, 5, "12월 7일에 처음 = 밀린 넷(3 ~ 6일) + 오늘 하나")
local late20 = Countdown.new()
Countdown.checkIn(late20, DEC20)
eq(late20.n, 5, "12월 20일에 처음이어도 밀린 날은 3 ~ 6일의 넷까지 + 오늘 하나")
local six = Countdown.new()
for i = 0, 5 do
	Countdown.checkIn(six, FROM + i * DAY + 100)
end
eq(six.n, 6, "카운트다운에 여섯 날 온 계정")
expect(Countdown.checkIn(six, DEC6) and six.n == 8, "밀린 셋을 더해도 여덟에서 멈춘다")
local eight = Countdown.new()
for i = 0, 7 do
	Countdown.checkIn(eight, FROM + i * DAY + 100)
end
expect(not Countdown.checkIn(eight, DEC6) and eight.n == 8, "여덟인 계정은 그대로")
local over = Countdown.new()
expect(not Countdown.checkIn(over, END + 5) and over.n == 0, "받는 기간이 지나면 밀린 도장도 없다")
local back = Countdown.unpack(Countdown.pack(late))
expect(back.bp == true and back.n == 5, "밀린 도장을 받았다는 것이 저장된다(두 번 받지 않는다)")
expect(Countdown.unpack({ id = D.id, n = 2, got = 0, last = -1 }).bp == false, "예전에 저장된 계정은 아직 받지 않은 것")
-- 여덟 날을 다 온 사람
local full = Countdown.new()
for i = 0, 7 do
	expect(Countdown.checkIn(full, FROM + i * DAY + 100), "날마다 " .. i)
end
eq(full.n, 8, "여덟 칸")
expect(not Countdown.checkIn(full, FROM + 7 * DAY + 200), "여덟을 넘지 않는다")

-- ---- 3) 받기 ----
local h = Hero.new(1, "riven")
h.titles = h.titles or {}
local function have(hero, what, band)
	local id = if what == "dustBox" then "bm_dust_" .. band elseif what == "moneyBag" then "bm_money_" .. band else what
	return Bag.count(hero, id)
end
h.level = 152 -- (레벨대 150의 상자 · 주머니)
local got, why = Countdown.claim(full, h, OPEN - 1)
expect(got == 0 and why == "early", "12월 3일 전에는 못 받는다(early)")
eq(Bag.count(h, "ticket_star17"), 0, "아무것도 들어오지 않았다")
eq(full.got, 0, "받은 칸 0")
local title
got, why, title = Countdown.claim(full, h, OPEN)
expect(got == 8 and why == nil, ("12월 3일 0시부터 받는다 — 여덟 칸(%s %s)"):format(tostring(got), tostring(why)))
for what, n in want do
	eq(have(h, what, 150), n, "가방에 들어왔다 " .. what)
end
eq(title, D.title.id, "여덟 칸을 다 받으면 칭호")
expect(h.titles[D.title.id] == true, "칭호가 그 캐릭터에게")
got = Countdown.claim(full, h, OPEN + 10)
eq(got, 0, "두 번 받지 못한다")
eq(Bag.count(h, "ticket_star17"), 1, "강화권은 하나뿐")
-- 일곱 칸인 사람: 강화권은 받고(일곱째 칸) 칭호는 없다 · 레벨대는 그 캐릭터의 레벨로(밖에서 주지 않으면)
local seven = Countdown.new()
for i = 0, 6 do
	Countdown.checkIn(seven, FROM + i * DAY + 100)
end
local h2 = Hero.new(2, "axion")
h2.titles = h2.titles or {}
got, why, title = Countdown.claim(seven, h2, OPEN + 5)
expect(got == 7 and title == nil and not h2.titles[D.title.id], "일곱 칸 = 칭호 없음")
eq(Bag.count(h2, "ticket_star17"), 1, "일곱 칸이면 강화권을 받는다(하루는 빠져도 된다)")
eq(Bag.count(h2, "bm_dust_" .. Countdown.bandOf(h2.level)), 3, "달가루 상자는 그 캐릭터의 레벨대의 것")
-- 밖에서 준 레벨대(계정의 가장 높은 캐릭터)가 먼저다
do
	local one = Countdown.new()
	Countdown.checkIn(one, FROM + 100)
	Countdown.checkIn(one, FROM + DAY + 100)
	local low = Hero.new(4, "reaper")
	low.titles = low.titles or {}
	local g = Countdown.claim(one, low, OPEN + 5, 140)
	eq(g, 2, "두 칸")
	eq(Bag.count(low, "bm_dust_140"), 1, "계정의 레벨대 140의 달가루 상자")
end
-- 받는 기간이 지나면
local lateOne = Countdown.new()
Countdown.checkIn(lateOne, FROM + 100)
got, why = Countdown.claim(lateOne, h2, END + 1)
expect(got == 0 and why == "late", "받는 기간이 지나면 못 받는다(late)")
-- 가방이 차면 거기서 멈추고 남긴다(첫 칸 = 경험치 쿠폰)
do
	local h3 = Hero.new(3, "mooni")
	h3.titles = h3.titles or {}
	local two = Countdown.new()
	Countdown.checkIn(two, FROM + 100)
	Countdown.checkIn(two, FROM + DAY + 100)
	local room = Bag.room(h3, "bm_exp")
	if room and room > 0 and room < 1e7 then
		Bag.give(h3, "bm_exp", room) -- 소비 탭을 가득
	end
	if Bag.room(h3, "bm_exp") == 0 then
		local before = Bag.count(h3, "bm_exp")
		local g3, w3 = Countdown.claim(two, h3, OPEN + 5)
		expect(g3 == 0 and w3 ~= nil, "가방이 차면 받지 못하고 까닭을 준다")
		eq(two.got, 0, "남겨 둔다")
		eq(Bag.count(h3, "bm_exp"), before, "들어온 것이 없다")
	end
end

-- ---- 4) 저장 ----
local packed = Countdown.pack(full)
local u = Countdown.unpack(packed)
expect(u.n == 8 and u.got == 8 and u.last == full.last and u.id == D.id, "저장한 대로")
expect(Countdown.unpack(nil).n == 0, "없는 저장 = 새 판")
expect(Countdown.unpack({ id = "other", n = 5, got = 2, last = 3 }).n == 0, "다른 카운트다운의 기록 = 새 판")
expect(Countdown.unpack({ id = D.id, n = 99, got = -1, last = "x" }).n == 0, "이상한 수는 버린다")
expect(Countdown.unpack({ id = D.id, n = 3, got = 5, last = 3 }).got == 0, "찍은 것보다 많이 받았다고 적을 수 없다")
local acct = Account.new()
acct.cd.n, acct.cd.last = 4, 20790
local ua = Account.unpack(Account.pack(acct))
eq(ua.cd.n, 4, "계정이 카운트다운을 저장한다")
local old = Account.pack(Account.new())
old.cd = nil
eq(Account.unpack(old).cd.n, 0, "옛 저장 = 새 판")

-- ---- 5) 서버의 흐름 ----
do
	local now = FROM - 3600
	Countdown.clock = function()
		return now
	end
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
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local disk, names = {}, {}
	MOCK("ServerScriptService/server/lune/modules/store", {
		loadAccount = function(id) return disk[id] end,
		saveAccount = function(id, data) disk[id] = data; return true end,
		loadOld = function() return nil end,
		nameOwner = function(key) return names[key] end,
		claimName = function(key, id) names[key] = id; return true end,
		freeName = function(key) names[key] = nil end,
		rankSet = function() end,
		rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	local CD = req("ReplicatedStorage/shared/lune/sim/countdown") -- (the server's copy of the module)
	CD.clock = function()
		return now
	end
	World.start()
	expect(handlers.Countdown ~= nil, "서버가 카운트다운을 듣는다")
	local player = { UserId = 19901, Name = "길손19901", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end }
	handlers.Ready(player)
	local made = handlers.Chars(player, "create", "겨울시험", "riven")
	handlers.Chars(player, "enter", made.id)
	local s = World.session(player)
	eq(s.acct.cd.n, 0, "카운트다운 전에 들어오면 도장이 없다")
	local r = handlers.Countdown(player, "view")
	expect(r and r.view.phase == "before" and r.fresh == false, "아직")
	-- 카운트다운의 첫날이 됐다(게임 중에 자정이 지났다)
	now = FROM + 30
	table.clear(sent)
	World.tick(1.1)
	eq(s.acct.cd.n, 1, "자정이 지나면 도장이 찍힌다")
	local told = false
	for _, m in sent do
		told = told or m.name == "AttendNew"
	end
	expect(told, "화면에 판을 다시 물으라고 알린다(AttendNew)")
	r = handlers.Countdown(player, "view")
	expect(r.fresh == true and r.view.phase == "count" and r.view.d == 8 and r.view.n == 1 and r.view.today == true, "오늘 처음 — 창을 한 번 띄운다 · D-8 · 1/8")
	r = handlers.Countdown(player, "view")
	eq(r.fresh, false, "두 번째로 물을 때는 띄우지 않는다")
	r = handlers.Countdown(player, "claim")
	expect(r.got == 0 and r.why == "early", "카운트다운 동안에는 받지 못한다")
	eq(Bag.count(s.hero, "bm_exp"), 0, "들어온 것이 없다")
	-- 둘째 날
	now = FROM + DAY + 30
	World.tick(1.1)
	eq(s.acct.cd.n, 2, "둘째 날의 도장")
	-- 메뉴의 점: 카운트다운 동안은 0
	local selfMsg = nil
	for _, m in sent do
		if m.name == "Self" then
			selfMsg = m.args[1]
		end
	end
	expect(selfMsg ~= nil and selfMsg.cdReady == 0, "카운트다운 동안 메뉴의 점은 없다")
	-- 겨울 이벤트가 시작했다
	now = OPEN + 30
	table.clear(sent)
	World.tick(1.1)
	eq(s.acct.cd.n, 3, "시작한 뒤에는 보충 도장이 하나(2026-12-05 — 접속 중에도 자정이 지나면 · 하루 하나)")
		World.tick(1.1)
		eq(s.acct.cd.n, 3, "같은 날 더는 아니다")
	r = handlers.Countdown(player, "view")
	expect(r.view.phase == "claim" and r.view.n == 3 and r.view.got == 0 and r.view.mk == true, "받는 기간 · 보충 도장의 안내")
	r = handlers.Countdown(player, "claim")
	expect(r.got == 3 and r.why == nil and r.title == nil, ("세 칸을 받는다(%s %s)"):format(tostring(r.got), tostring(r.why)))
	eq(Bag.count(s.hero, "bm_exp_nt"), 2, "경험치 쿠폰 둘이 가방에 — 교환 불가 쪽 (2026-12-20 S809: 이벤트의 공짜 경험치 쿠폰 = bm_exp_nt 교환 불가)")
	eq(Bag.count(s.hero, "bm_exp"), 0, "상점의 (교환되는) 경험치 쿠폰은 오지 않는다")
	eq(Bag.count(s.hero, "bm_dust_" .. Countdown.bandOf(s.hero.level)), 1, "달가루 상자 하나(계정의 가장 높은 레벨대)")
	selfMsg = nil
	for _, m in sent do
		if m.name == "Self" then
			selfMsg = m.args[1]
		end
	end
	expect(selfMsg ~= nil and selfMsg.cdReady == 0, "다 받았다 — 메뉴의 점 0")
	r = handlers.Countdown(player, "claim")
	eq(r.got, 0, "두 번 받지 못한다")
	-- 저장에 남는다
	expect(Account.pack(s.acct).cd.got == 3 and Account.pack(s.acct).cd.n == 3, "받은 칸 · 보충 도장이 저장된다")
	Countdown.clock = os.time
	CD.clock = os.time
end

-- ---- 6) 창 ----
do
	local texts, buttons, slots, bars = {}, {}, {}, {}
	local function frame(name)
		local f = { Name = name, Visible = true }
		function f:Destroy() end
		return f
	end
	local COLOR = setmetatable({}, { __index = function(_, k) return k end })
	MOCK("Client/lune/ui/ui", {
		COLOR = COLOR,
		M = { small = 10, smallLine = 14, body = 12, button = 26 },
		measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
		text = function(_, value, x, y, width, opts)
			local it = { value = value, x = x, y = y, width = width, shown = true, opts = opts or {} }
			it.label = { maxW = width }
			function it.label.SetMaxWidth(_, w) it.label.maxW = w end
			function it.set(_, v) it.value = v end
			function it.color(_, c) it.tint = c end
			function it.move(_, nx, ny) it.x, it.y = nx, ny end
			function it.show(_, on) it.shown = on end
			table.insert(texts, it)
			return it
		end,
		slot = function(_, x, y, size)
			local it = { frame = frame("Slot"), on = false, x = x, y = y, size = size }
			function it.setOn(_, on) it.on = on end
			table.insert(slots, it)
			return it
		end,
		smallIcon = function() return frame("Icon") end,
		pic = function() return { Visible = true, ImageTransparency = 0 } end,
		setPic = function(label, name) label.pic = name end,
		line = function() return frame("Line") end,
		hit = function(parent) return { Activated = { Connect = function(_, fn) parent.press = fn end } } end,
		button = function(_, text, x, y, w, onClick, opts)
			local b = { frame = frame("Button"), text = text, x = x, w = w, enabled = true, click = onClick, opts = opts or {} }
			function b.setEnabled(_, on) b.enabled = on end
			function b.setText(_, v) b.text = v end
			table.insert(buttons, b)
			return b
		end,
		-- (2026-11-28 그림 띠 · 출석 막대 — 사용자 "이벤트 ui 너무 구려 지금 이벤트같지가 않아")
		group = function(_, x, y, w, h, name) local f = frame(name or "Group"); f.x, f.y, f.w, f.h = x, y, w, h; return f end,
		box = function(_, x, y, w, h) local f = frame("Box"); f.x, f.y, f.w, f.h = x, y, w, h; return f end,
		bar = function(_, x, y, w, h)
			local b = { x = x, y = y, w = w, h = h, ratio = 0 }
			function b.set(_, r) b.ratio = r end
			table.insert(bars, b)
			return b
		end,
	})
	-- 그림 띠의 펫(Sprite) · 장마다(BindToRenderStep) — 가짜로
	local bound = {}
	SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
	local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local sprites = {}
	MOCK("Client/lune/stage", { uiScale = 2, scale = 5, ratio = 2, onResize = function() end })
	MOCK("Client/lune/sprite", {
		has = function(id) return CHARS_ALL.chars[id] ~= nil end,
		new = function(_, id)
			local sp = { char = CHARS_ALL.chars[id], label = { Parent = true }, who = id, frames = 0 }
			function sp.set() sp.frames += 1 end
			function sp.destroy() sp.gone = true end
			table.insert(sprites, sp)
			return sp
		end,
		frameAt = function() return 1 end,
		sizeOn = function(s) return s end,
	})
	local CW = req("Client/lune/ui/countdownWindow")
	local w, hgt = CW.size()
	expect(w + 36 <= 768 and hgt + 44 + 20 <= 432, ("스마트폰의 화면 틀(768x432)에 들어간다(%d x %d)"):format(w, hgt))
	expect(D.days * D.layout.cell + (D.days - 1) * D.layout.gap <= w, "칸 여덟이 창의 폭에 든다")
	local state = { view = nil, did = nil, res = nil }
	local ctx = {
		countdown = function() return state.view end,
		me = function() return { level = 30 } end,
		countdownDo = function(action) state.did = action return state.res end,
	}
	-- 글이 칸에 드는가(창과 같은 셈: 본문 글씨 한 줄이 넘으면 영문 화면은 작은 글씨)
	local function fits(tag)
		for _, it in texts do
			if it.shown and type(it.value) == "string" and it.value ~= "" then
				local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small" -- (title = 그림 띠의 큰 제목 — 2026-11-28)
				local width = it.label.maxW or it.width
				local lines = it.opts.lines or 1
				if lines > 1 then
					local n = #string.split(pixelText.Wrap(it.value, width, font), "\n")
					expect(n <= lines, ("%s: 글이 %d줄에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
				else
					local wd = pixelText.Measure(it.value, font)
					if wd > width and font == "body" and Lang.code ~= "ko" then
						wd = pixelText.Measure(it.value, "small")
					end
					expect(wd <= width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, width))
				end
			end
		end
		for _, b in buttons do
			local font = if (b.opts.h or 26) >= 26 and not b.opts.font then "body" else "small"
			local wd = pixelText.Measure(b.text, font)
			if wd > b.w - 6 and Lang.code ~= "ko" then
				wd = pixelText.Measure(b.text, "small")
			end
			expect(wd <= b.w - 6, ("%s: 단추의 글이 든다 「%s」(%d / %d)"):format(tag, Lang.t(b.text), wd, b.w - 6))
		end
	end
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		table.clear(texts)
		table.clear(buttons)
		table.clear(slots)
		table.clear(bars)
		state.view = { phase = "count", d = 8, n = 1, got = 0, days = 8, today = true }
		local view = CW.build(frame("Body"), ctx, w, hgt)
		eq(#slots, 8, code .. ": 칸 여덟")
		local take = buttons[1]
		expect(take ~= nil and take.enabled == false, code .. ": 카운트다운 동안 「받기」는 꺼져 있다")
		expect(slots[1].on and not slots[2].on, code .. ": 찍힌 칸만 밝다")
		fits(code .. " D-8 1/8")
		-- 그림 띠 · 「n일째」 · 출석 막대(2026-11-28)
		local days = 0
		for _, it in texts do
			if string.match(it.value, "^" .. string.gsub(D.words.dayN, "{n}", "%%d+") .. "$") then
				days += 1
			end
		end
		eq(days, 8, code .. ": 칸마다 위에 「n일째」")
		expect(#bars == 1 and math.abs(bars[1].ratio - 1 / 8) < 1e-6, code .. ": 출석 막대 = 1/8")
		expect(#sprites >= 2, code .. ": 그림 띠에 펫이 선다")
		expect(bound.LuneCountdownWindow ~= nil, code .. ": 장마다 눈 · 펫을 움직인다")
		local before = sprites[1].frames
		bound.LuneCountdownWindow()
		expect(sprites[1].frames > before, code .. ": 장마다 펫의 장을 넘긴다")
		view.destroy()
		expect(bound.LuneCountdownWindow == nil, code .. ": 창을 닫으면 장마다의 일이 멈춘다")
		table.clear(sprites)
		-- 칸마다 눌러 본다(칸의 보상 글)
		for k = 1, 8 do
			slots[k].frame.press()
			fits(code .. " 칸 " .. k)
		end
		slots[8].frame.press() -- (한 번 더 = 모은 것으로)
		-- 날마다
		for n = 1, 8 do
			state.view = { phase = "count", d = 9 - n, n = n, got = 0, days = 8, today = true }
			view.refresh()
			fits(code .. " 출석 " .. n)
			expect(take.enabled == false, code .. ": 아직 못 받는다 " .. n)
		end
		-- 받는 기간
		for _, n in { 0, 1, 5, 8 } do
			state.view = { phase = "claim", d = 0, n = n, got = 0, days = 8, today = false }
			view.refresh()
			fits(code .. " 받는 기간 " .. n)
			eq(take.enabled, n > 0, code .. ": 받을 칸이 있으면 「받기」가 켜진다 " .. n)
		end
		-- 보충 도장(2026-12-05): 도장이 여덟 개가 안 된 계정 — 안내 한 줄이 「빠진 도장은 12월 31일까지 접속한 날마다 하나씩 찍힙니다」 · 칸에 든다
		state.view = { phase = "claim", d = 0, n = 6, got = 2, days = 8, today = true, mk = true }
		view.refresh()
		fits(code .. " 보충 도장")
		local mkNote = CW.note(state.view)
		expect(mkNote ~= CW.note({ phase = "claim" }) and string.find(mkNote, "31", 1, true) ~= nil, code .. ": 보충 도장의 안내(12월 31일까지) — " .. mkNote)
		-- 「받기」: 서버에 claim을 보낸다 · 답대로 글
		state.view = { phase = "claim", d = 0, n = 8, got = 0, days = 8, today = false }
		view.refresh()
		state.res = { view = { phase = "claim", d = 0, n = 8, got = 8, days = 8, today = false }, got = 8 }
		state.did = nil
		take.click()
		eq(state.did, "claim", code .. ": 「받기」가 서버에 claim을 보낸다")
		state.view = state.res.view
		view.refresh()
		fits(code .. " 다 받음")
		expect(take.enabled == false, code .. ": 다 받으면 꺼진다")
		expect(slots[8].on == false, code .. ": 받은 칸은 밝지 않다")
		-- 가방이 찼다 · 이르다 · 늦다
		for _, res in {
			{ view = { phase = "claim", d = 0, n = 8, got = 3, days = 8, today = false }, got = 3, why = "full" },
			{ view = { phase = "count", d = 2, n = 6, got = 0, days = 8, today = true }, got = 0, why = "early" },
			{ view = { phase = "over", d = 0, n = 6, got = 0, days = 8, today = false }, got = 0, why = "late" },
		} do
			state.res = res
			take.click()
			state.view = res.view
			view.refresh()
			fits(code .. " " .. res.why)
		end
		-- 머리글 · 안내
		eq(CW.head({ phase = "count", d = 3 }), string.gsub(D.words.head, "{n}", "3"), code .. ": 머리글 D-3")
		eq(CW.head({ phase = "claim", d = 0 }), D.words.headOpen, code .. ": 시작한 뒤의 머리글")
		expect(string.find(CW.note({ phase = "count" }), "12", 1, true) ~= nil, code .. ": 안내에 12월 3일")
		-- 화면 위의 알림(가장 긴 수로)
		local date = CW.dateText(D.open)
		local Format = req("ReplicatedStorage/shared/lune/ui/format")
		local sub = Format.fill(D.words.bannerSub, { n = 8, days = 8, date = date })
		local sub2 = Format.fill(D.words.bannerOpenSub, { n = 8 })
		expect(pixelText.Measure(sub, "small") <= 420 and pixelText.Measure(sub2, "small") <= 420, ("%s: 알림의 둘째 줄이 화면에 든다(%d · %d)"):format(code, pixelText.Measure(sub, "small"), pixelText.Measure(sub2, "small")))
		expect(not (code == "en" and (Lang.hasHangul(Lang.t(sub)) or Lang.hasHangul(Lang.t(sub2)) or Lang.hasHangul(Lang.t(CW.giftText(8))) or Lang.hasHangul(Lang.t(CW.giftText(3))))), "en: 알림 · 보상 글에 한글이 남지 않는다")
	end
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
end
