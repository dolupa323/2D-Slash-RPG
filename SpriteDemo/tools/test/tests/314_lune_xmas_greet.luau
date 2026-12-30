-- 2026-12-30 S916: 새해 인사(2027년 1월 1일 0시 — 경험치 쿠폰 3 + 떡국)로 본다 — 사용자 "그리고 1월1일 되자마자  신년새해인사랑 경쿠 3개 , 기타아이템 떡국  새해복많이받으세요 이런거". 크리스마스 인사는 자료만 확인한다(지났다)
-- 「달의 계승자」 — 크리스마스 0시 인사와 경험치 쿠폰 10개(2026-12-24 S852 — server greet.luau · sim/event.luau Event.GREETS · 공방 event.js EVENTS.greets).
--  사용자: "당장내가 12시 땡하면 인게임 전체공지로 크리스마스인사랑 경쿠 10개씩 접속해있는유저들한테 뿌릴거야 그거 작업해줘"
--  보는 것(가짜 시계를 진짜 날짜로 맞춰 자정을 넘긴다): ① 때 · 물건 · 수 ② 0시 전에는 아무 일도 없다 → 0시가 되면 접속한 모두에게 인사 한 번 + 쿠폰 10개 · 다시 주지 않는다
--   ③ 그때 캐릭터를 고르던 사람은 들어오면 받는다 · 나갔다 들어와도 · 같은 계정의 다른 캐릭터로도 또 받지 않는다 · 10분이 지나 들어온 사람은 받지 않는다
--   ④ 가방이 모자라면 들어가는 만큼 + 나머지는 선물 상자(자리를 비우고 다시 들어오면 받는다) · 상자에 못 적으면 다시 해 본다
--   ⑤ 관리자 「나에게만」 = 표시를 남기지 않는다 · 「모두에게」 = 지금 + 다른 서버 · 이미 받은 계정은 빼고 · 못 알리면 못 알렸다고 한다 · 관리자가 아니면 듣지 않는다 ⑥ 다른 서버에서 온 소식 · 이상한 소식
local handlers, fired = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(fired, { name = name, player = player, args = { ... } })
	end,
	FireAllClients = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
local published, subs, pubFail = {}, {}, false
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
SERVICE("MessagingService", {
	PublishAsync = function(_, topic, data)
		if pubFail and topic == "LuneGreet" then
			error("장애")
		end
		table.insert(published, { topic = topic, data = data })
	end,
	SubscribeAsync = function(_, topic, fn) subs[topic] = fn end,
})
local disk, book, boxes, boxFail, boxTries = {}, {}, {}, 0, 0
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	giftAdd = function(uid, g)
		boxTries += 1
		if boxFail > 0 then
			boxFail -= 1
			return nil
		end
		boxes[uid] = boxes[uid] or {}
		table.insert(boxes[uid], g)
		return true
	end,
	giftTake = function(uid, name)
		local mine, keep = {}, {}
		for _, g in boxes[uid] or {} do
			table.insert(if g.name == name then mine else keep, g)
		end
		boxes[uid] = keep
		return true, mine
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Greet = req("ServerScriptService/server/lune/modules/greet")
local Event = req("ReplicatedStorage/shared/lune/sim/event")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local OWNER = 10311679477 -- 게임의 주인(관리자 — server admin.luau)

-- ① 때 · 물건 · 수
local X = Event.GREETS[1]
expect(X.id == "xmas26" and #X.gifts == 1 and X.gifts[1].id == "bm_exp_nt" and X.gifts[1].n == 10 and X.span == 600 and X.hand == 600, "크리스마스 인사의 자료는 그대로다")
local G = Event.GREETS[2]
expect(G ~= nil and G.id == "newyear27", "새해 인사가 자료에 있다")
eq(os.date("!%Y-%m-%d %H:%M:%S", G.at + 9 * 3600), "2027-01-01 00:00:00", "때 = 2027년 1월 1일 0시(한국 시간)")
eq(G.span, 86400, "1월 1일 하루 동안")
eq(G.hand, 600, "손으로 연 것은 10분")
local COUPON, SOUP = "bm_exp_nt", "etc_tteokguk"
expect(#G.gifts == 2 and G.gifts[1].id == COUPON and G.gifts[1].n == 3 and G.gifts[2].id == SOUP and G.gifts[2].n == 1, "경험치 쿠폰(교환할 수 없는 것) 3개 + 떡국 1개")
local def = Items.goods(COUPON)
expect(def ~= nil and def.name == "경험치 쿠폰" and def.kind == "bmExp" and def.tab == "use", "가방 「소비」 탭의 「경험치 쿠폰」")
local soup = Items.goods(SOUP)
expect(soup ~= nil and soup.name == "떡국" and soup.tab == "etc" and soup.icon == SOUP and string.find(soup.text, "새해 복 많이 받으세요", 1, true) ~= nil, "가방 「기타」 탭의 「떡국」 — " .. tostring(soup and soup.text))
eq(req("ReplicatedStorage/shared/lune/sim/market").sellable({ item = SOUP, n = 1 }), nil, "떡국은 경매장에 올리지 못한다")
expect(string.find(G.words.text, "경험치 쿠폰 3개", 1, true) ~= nil and string.find(G.words.text, "떡국", 1, true) ~= nil, "인사 글의 수 = 주는 수")
expect(not Event.greetOn(G, G.at - 1) and Event.greetOn(G, G.at) and Event.greetOn(G, G.at + 86399) and not Event.greetOn(G, G.at + 86400), "0시 ~ 23시 59분 59초")
eq(Greet.pick(X.at - 100).id, "xmas26", "관리 창의 단추: 크리스마스 전 = 크리스마스 인사")
eq(Greet.pick(X.at + 601).id, "newyear27", "크리스마스가 지나면 = 새해 인사")
eq(Greet.pick(G.at + 90000).id, "newyear27", "모두 지났으면 마지막 것")

local base0 = clock.base
local function nowT(): number -- 서버가 보는 지금(가짜 시계 — 시험 파일의 os.time은 진짜 시계다)
	return clock.base + math.floor(clock.now)
end
local function setTime(t: number)
	clock.base = t - math.floor(clock.now)
end
local function pass(sec: number) -- 시간을 흘린다(0.5초씩 — 시계 · 기다리는 일 · 서버의 틱)
	for _ = 1, math.ceil(sec / 0.5) do
		advance(0.5)
		World.tick(0.5)
	end
end
setTime(G.at - 60)
World.start()
expect(subs.LuneGreet ~= nil, "다른 서버의 소식을 듣는다(LuneGreet)")

local function person(uid: number)
	local p = { UserId = uid, Name = "u" .. uid, DisplayName = "u" .. uid, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	return p
end
local function make(p, name: string, class: string?)
	local made = handlers.Chars(p, "create", name, class or "axion")
	return made.id
end
local function go(p, id)
	handlers.Chars(p, "enter", id)
	local s = World.session(p)
	s.hero.tut.done = true
	return s
end
local function coupons(p): number
	local s = World.session(p)
	return if s and s.hero then Bag.count(s.hero, COUPON) else -1
end
local function soups(p): number
	local s = World.session(p)
	return if s and s.hero then Bag.count(s.hero, SOUP) else -1
end
local function hello(p): number -- 인사를 받은 수
	local n = 0
	for _, f in fired do
		if f.name == "Megaphone" and f.player == p and f.args[1] == G.words.text and f.args[2] == G.words.head then
			n += 1
		end
	end
	return n
end
local function heard(p, text: string): boolean
	for _, f in fired do
		if f.name == "Megaphone" and f.player == p and f.args[1] == text then
			return true
		end
	end
	return false
end

local admin = person(OWNER)
go(admin, make(admin, "인사관리자"))
local one = person(9101)
local oneA, oneB = make(one, "인사하나"), make(one, "인사하나둘", "riven")
go(one, oneA)
local lobby = person(9102) -- 캐릭터를 고르는 화면에 있다
local lobbyId = make(lobby, "인사고르는")
local full = person(9103) -- 가방 「소비」 탭에 쿠폰이 하나만 들어간다
local fullId = make(full, "인사가득")
local fs = go(full, fullId)
do
	local other = Items.goods("bm_exp")
	local guard = 0
	Bag.give(fs.hero, COUPON, def.stack - 1)
	while Bag.room(fs.hero, "bm_drop") > 0 and guard < 400 do
		guard += 1
		Bag.give(fs.hero, "bm_drop", math.min(Bag.room(fs.hero, "bm_drop"), Items.goods("bm_drop").stack))
	end
	expect(other ~= nil, "(거래되는 쿠폰은 따로 있다)")
	eq(Bag.room(fs.hero, COUPON), 1, "쿠폰 자리가 하나")
end
local fullBefore = coupons(full)

-- ② 0시 전 → 0시
pass(57)
expect(nowT() < G.at, "아직 0시 전이다")
for _, p in { admin, one } do
	expect(coupons(p) == 0 and hello(p) == 0, "0시 전에는 인사도 쿠폰도 없다 — " .. p.Name)
end
eq(hello(full), 0, "0시 전에는 없다(가방이 찬 사람)")
pass(5)
expect(nowT() >= G.at and nowT() <= G.at + 3, "0시를 막 넘었다")
for _, p in { admin, one } do
	eq(coupons(p), 3, "0시: 경험치 쿠폰 3개 — " .. p.Name)
	eq(soups(p), 1, "0시: 떡국 한 그릇 — " .. p.Name)
	eq(hello(p), 1, "0시: 인사 한 번 — " .. p.Name)
end
pass(20)
expect(coupons(one) == 3 and soups(one) == 1, "다시 주지 않는다")
eq(hello(one), 1, "인사도 한 번")
eq(World.session(one).acct.evGift.newyear27, 2027, "계정에 받은 표시")
eq(#published, 0, "저절로 나가는 것은 다른 서버에 알리지 않는다(서버마다 제 시계로)")

-- ③ 고르던 사람 · 다시 들어온 사람 · 다른 캐릭터 · 늦은 사람
eq(hello(lobby), 0, "고르는 화면에서는 아직")
go(lobby, lobbyId)
pass(3)
expect(coupons(lobby) == 3 and soups(lobby) == 1 and hello(lobby) == 1, "들어오면 바로 받는다")
World.removePlayer(one)
pass(1)
local one2 = person(9101)
go(one2, oneA)
pass(3)
expect(coupons(one2) == 3 and soups(one2) == 1, "나갔다 들어와도 그대로(저장됐다)")
eq(hello(one2), 0, "다시 인사하지 않는다")
World.removePlayer(one2)
local one3 = person(9101)
go(one3, oneB)
pass(3)
expect(coupons(one3) == 0 and hello(one3) == 0, "같은 계정의 다른 캐릭터로 또 받지 않는다")

-- ④ 가방이 모자란 사람: 하나는 가방에 · 둘은 상자에 · 떡국은 기타 탭이라 바로 · 알린다
eq(soups(full), 1, "떡국은 바로")
eq(coupons(full), fullBefore + 1, "들어가는 만큼은 바로")
eq(hello(full), 1, "인사도 받는다")
local box = boxes[9103] or {}
expect(#box == 1 and box[1].id == COUPON and box[1].n == 2, "나머지 둘은 선물 상자에")
expect(heard(full, req("ServerScriptService/server/lune/modules/gifts").WORDS.kept), "남은 것은 다음 접속 때 받는다고 알린다")
Bag.take(World.session(full).hero, "bm_drop", Items.goods("bm_drop").stack)
World.removePlayer(full)
pass(1)
local full2 = person(9103)
go(full2, fullId)
pass(3)
eq(coupons(full2), fullBefore + 3, "자리를 비우고 다시 들어오면 나머지 둘")
eq(#(boxes[9103] or {}), 0, "상자를 비웠다")

-- 낮에 들어온 사람도 받는다 · 하루가 지나면 받지 않는다
setTime(G.at + 15 * 3600)
local noon = person(9110)
go(noon, make(noon, "인사낮에"))
pass(3)
expect(coupons(noon) == 3 and soups(noon) == 1 and hello(noon) == 1, "1월 1일 오후 3시에 들어와도 받는다")
setTime(G.at + 86401)
local late = person(9104)
go(late, make(late, "인사늦은이"))
pass(15)
expect(coupons(late) == 0 and soups(late) == 0 and hello(late) == 0, "1월 2일에 들어오면 받지 않는다")

-- ⑤ 관리자
eq(handlers.Admin(late, "greet", "all"), nil, "관리자가 아니면 듣지 않는다")
eq(handlers.Admin(late, "greet", "me"), nil, "관리자가 아니면 저에게도 못 준다")
pass(2)
expect(coupons(late) == 0 and #published == 0, "(아무 일도 없다)")
local r = handlers.Admin(admin, "greet", "me")
expect(r and r.ok, "「나에게만」 — " .. tostring(r and r.msg))
expect(coupons(admin) == 6 and soups(admin) == 2 and hello(admin) == 2, "관리자에게만 글과 쿠폰이 또 온다(이미 받았어도)")
eq(coupons(late), 0, "다른 사람에게는 안 간다")
r = handlers.Admin(admin, "greet", "뭐")
expect(r and not r.ok, "모르는 명령")
r = handlers.Admin(admin, "greet", "all")
expect(r and r.ok, "「모두에게」 — " .. tostring(r and r.msg))
expect(#published == 1 and published[1].topic == "LuneGreet" and published[1].data.id == "newyear27", "다른 서버에 알린다")
pass(3)
expect(coupons(late) == 3 and soups(late) == 1 and hello(late) == 1, "아직 안 받은 사람이 받는다")
expect(coupons(admin) == 6 and coupons(lobby) == 3, "이미 받은 계정은 또 받지 않는다")

-- 「나에게만」은 받은 표시를 남기지 않는다(0시 전에 해 봐도 0시에 또 받는다)
do
	local s = World.session(admin)
	s.acct.evGift.newyear27 = nil
	handlers.Admin(admin, "greet", "me")
	eq(s.acct.evGift.newyear27, nil, "표시를 남기지 않는다")
end

-- ⑥ 다른 서버에서 온 소식(이 서버의 관리자가 누른 것이 아니다)
Greet.reset()
setTime(G.at + 86400 + 7200)
local far = person(9105)
go(far, make(far, "인사먼서버"))
pass(3)
eq(coupons(far), 0, "닫혀 있다")
for _, bad in { {}, { id = "없는것", till = nowT() + 500 }, { id = "newyear27" }, { id = "newyear27", till = "x" }, "글" } do
	subs.LuneGreet({ Data = bad })
end
pass(2)
eq(coupons(far), 0, "이상한 소식은 버린다")
subs.LuneGreet({ Data = { id = "newyear27", till = nowT() + 999999 } })
pass(2)
expect(coupons(far) == 3 and hello(far) == 1, "다른 서버에서 「모두에게」를 누르면 이 서버의 사람도 받는다")
expect(Greet.live(nowT() + 601) == nil, "이상하게 먼 때가 와도 10분을 넘겨 열리지 않는다")

-- 다른 서버에 알리지 못했다 → 세 번 해 보고 그렇다고 한다
Greet.reset()
pubFail = true
local got = nil
task.spawn(function()
	got = handlers.Admin(admin, "greet", "all")
end)
pass(10)
expect(got ~= nil and got.ok == false and string.find(got.msg, "이 서버에만", 1, true) ~= nil, "못 알렸으면 못 알렸다고 — " .. tostring(got and got.msg))
pubFail = false

-- 상자에 적지 못하면 다시 해 본다
do
	local again = person(9106)
	local id = make(again, "인사상자")
	local s = go(again, id)
	local guard = 0
	while Bag.room(s.hero, "bm_drop") > 0 and guard < 400 do
		guard += 1
		Bag.give(s.hero, "bm_drop", math.min(Bag.room(s.hero, "bm_drop"), Items.goods("bm_drop").stack))
	end
	eq(Bag.room(s.hero, COUPON), 0, "자리가 하나도 없다")
	boxFail, boxTries = 2, 0
	task.spawn(function()
		handlers.Admin(admin, "greet", "all")
	end)
	pass(10)
	expect(boxTries == 3 and #(boxes[9106] or {}) == 1 and boxes[9106][1].n == 3, "두 번 실패해도 세 번째에 상자에 세 개")
	eq(hello(again), 1, "인사는 한 번")
end
clock.base = base0

-- ⑦ 다섯 언어: 옮긴 글이 있고 · 수가 들어 있고 · 화면 위 큰 알림(guide.luau — 폭 480점 · 제목 한 줄 · 글 두 줄) 안에 들어간다
do
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	local text = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	text.SetTranslator(nil)
	text.Register("small_o", KIT.font.small_o, {})
	text.RegisterMore("small_o", KIT.font.more.small_o, "")
	text.Register("body", KIT.font.body, {})
	text.RegisterMore("body", KIT.font.more.body, "")
	text.SetMarks(KIT.font.thai)
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		local head, line = Lang.t(G.words.head), Lang.t(G.words.text)
		expect(code == "ko" or (head ~= G.words.head and line ~= G.words.text), code .. ": 옮긴 글이 있다 — " .. head .. " / " .. line)
		expect(string.find(line, "3", 1, true) ~= nil and string.find(line, "#", 1, true) == nil, code .. ": 수가 들어 있다 — " .. line)
		expect(text.Measure(head, "body") <= 480, code .. ": 제목이 한 줄에")
		local n = #string.split(text.Wrap(line, 480, "small_o", true), "\n")
		expect(n <= 2, ("%s: 글이 두 줄 안(%d줄)"):format(code, n))
	end
	Lang.set("ko")
end
