-- 「달의 계승자」 — 칭호를 아이템처럼: 가방 「칭호」 탭 · 계정의 칭호 창고(2026-12-05 S632).
--  사용자: "칭호 계정내에서 창고로 교환가능하게하자 지금 능력치탭에서 칭호를 끼는데 칭호를 가방에 칭호탭을 만들고 거기에 칭호를 아이템처럼 장착하는식으로 하고
--   계정내에서 캐릭터들 자유롭게 이동할수있게하자"
--  보는 것: ① 셈(sim/titles.luau — 맡기기 · 찾기 · 한 계정에 같은 칭호는 하나 · 빼기) ② 계정의 저장 ③ 서버(창고지기 앞에서만 · 다른 캐릭터가 찾는다 ·
--   다시 주지 않는다 · 기록이 빼는 칭호는 계정을 본다) ④ 가방 창의 칭호 탭 · 창고 창의 칭호 탭(화면 없이 짓고 누른다) ⑤ 탭 줄 · 칭호의 줄 · 글이 칸에 든다
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local FirstClear = req("ReplicatedStorage/shared/lune/sim/firstClear")
local W = Titles.WORDS

-- ① 셈
local function hero(list)
	local h = { titles = {}, title = nil, titleBox = {}, titleOther = {} }
	for _, id in list or {} do
		h.titles[id] = true
	end
	return h
end
do
	local h = hero({ "pumpkin", "max10" })
	h.title = "pumpkin"
	expect(Titles.has(h, "pumpkin") and not Titles.has(h, "snowstep"), "가진 것은 가졌고 · 없는 것은 없다")
	local ok, why = Titles.boxIn(h, "pumpkin")
	expect(ok == true and why == nil, "맡긴다")
	expect(h.titles.pumpkin == nil and h.titleBox.pumpkin == true and h.title == nil, "가방에서 빠지고 · 창고에 들어가고 · 달고 있던 것은 뗀다")
	expect(Titles.has(h, "pumpkin"), "창고에 있어도 이 계정이 가진 것")
	eq(Titles.give(h, "pumpkin"), false, "창고에 있는 칭호는 다시 주지 않는다")
	ok, why = Titles.boxIn(h, "pumpkin")
	expect(not ok and why == W.notHave, "가방에 없는 것은 맡기지 못한다 — " .. tostring(why))
	h.titles.pumpkin = true -- (그 전에 캐릭터마다 따로 받아 둔 같은 칭호 — 둘이다)
	ok, why = Titles.boxIn(h, "pumpkin")
	expect(not ok and why == W.inBox and h.titles.pumpkin == true, "창고에 이미 있으면 맡기지 못한다(하나를 잃지 않게)")
	ok, why = Titles.boxOut(h, "pumpkin")
	expect(not ok and why == W.have, "이미 가진 것은 찾지 못한다")
	h.titles.pumpkin = nil
	ok = Titles.boxOut(h, "pumpkin")
	expect(ok == true and h.titles.pumpkin == true and h.titleBox.pumpkin == nil and h.title == nil, "찾는다 — 가방의 칭호 탭에(달지는 않는다)")
	ok, why = Titles.boxOut(h, "snowstep")
	expect(not ok and why == W.notHave, "창고에 없는 것은 찾지 못한다")
	ok, why = Titles.boxIn(h, "nope")
	expect(not ok and why == W.notHave, "모르는 칭호는 받지 않는다")
	-- 다른 캐릭터가 가진 것
	h.titleOther = { snowstep = true }
	eq(Titles.give(h, "snowstep"), false, "다른 캐릭터가 가진 칭호는 다시 주지 않는다")
	eq(Titles.give(h, "firstsnow"), true, "어디에도 없는 칭호는 준다")
	-- 계정의 칭호(황금왕 · 운영자)는 전처럼 그 계정의 캐릭터마다 준다 — 다른 캐릭터가 가졌어도 · 이 캐릭터 · 창고에 있으면 아니다
	h.titleOther.goldking = true
	eq(Titles.give(h, "goldking"), true, "황금왕: 다른 캐릭터가 가졌어도 이 캐릭터도 받는다(계정의 칭호 — 전과 같다)")
	h.titles.goldking = nil
	h.titleBox.goldking = true
	eq(Titles.give(h, "goldking"), false, "황금왕: 창고에 있으면 주지 않는다(찾아 쓴다)")
	h.titleBox.goldking = nil
	-- 손님(창고가 이어지지 않은 캐릭터)
	local guest = { titles = { max10 = true } }
	ok = Titles.boxIn(guest, "max10")
	expect(not ok and guest.titles.max10, "창고가 없는 캐릭터는 맡기지 못한다")
	-- 가득
	local full = hero()
	for i = 1, Titles.MAX do
		full.titles["x" .. i] = true
	end
	full.titleBox.snowstep = true
	ok, why = Titles.boxOut(full, "snowstep")
	expect(not ok and why == (string.gsub(W.full, "{n}", tostring(Titles.MAX))) and full.titleBox.snowstep, "가방의 칭호가 마흔이면 찾지 못한다 — " .. tostring(why))
	eq(Titles.give(full, "pumpkin"), false, "마흔이면 새로 받지 않는다(저장에서 넘치는 것은 사라지므로)")
	-- 빼기(운영자 · 황금왕 · 최초 격파)
	local r = hero({ "goldking" })
	r.title = "goldking"
	r.titleBox.gm = true
	expect(Titles.revoke(r, "goldking") and r.titles.goldking == nil and r.title == nil, "빼면 가방에서 빠지고 뗀다")
	expect(Titles.revoke(r, "gm") and r.titleBox.gm == nil, "창고의 것도 뺀다")
	eq(Titles.revoke(r, "gm"), false, "없으면 뺀 것이 없다")
	-- 다른 캐릭터들(저장된 꼴)
	local acct = Account.new()
	acct.chars = { { id = 1, hero = { titles = { "max1", "pumpkin" } } }, { id = 2, hero = { titles = { "snowstep", "nope" } } }, { id = 3, hero = {} } }
	local o = Titles.others(acct, 1)
	expect(o.snowstep == true and o.max1 == nil and o.pumpkin == nil and o.nope == nil, "다른 캐릭터들의 칭호(들어온 캐릭터 · 모르는 것은 뺀다)")
	-- 화면의 「나」에서 본다(이벤트 상점의 「가졌다」)
	expect(Titles.hasInView({ titles = {}, titleBox = { "pumpkin" } }, "pumpkin"), "화면: 창고에 있으면 가졌다")
	expect(Titles.hasInView({ titles = {}, titleOther = { "max1" } }, "max1"), "화면: 다른 캐릭터가 가졌으면 가졌다")
	expect(not Titles.hasInView({ titles = { "max1" } }, "pumpkin") and not Titles.hasInView(nil, "max1"), "화면: 없으면 없다")
	-- 최초 격파의 기록에 이 계정의 캐릭터가 있는가
	local list = { { at = 1, members = { { key = "c501_2", name = "가", class = "riven" } } } }
	expect(FirstClear.userIn(list, 501) and not FirstClear.userIn(list, 50) and not FirstClear.userIn(list, 5012) and not FirstClear.userIn(nil, 501), "기록에 그 계정의 캐릭터가 있는가(번호의 앞부분이 같은 다른 계정은 아니다)")
end

-- ② 계정의 저장
do
	local a = Account.new()
	expect(typeof(a.titleBox) == "table" and next(a.titleBox) == nil, "새 계정 = 빈 칭호 창고")
	a.titleBox = { pumpkin = true, max1 = true }
	local back = Account.unpack(Account.pack(a))
	eq(table.concat(Titles.listOf(back.titleBox), ","), "max1,pumpkin", "저장하고 되살려도 창고의 칭호가 그대로(높은 차례)")
	local old = Account.pack(Account.new())
	old.titleBox = nil
	expect(next(Account.unpack(old).titleBox) == nil, "그 전의 저장 = 빈 칭호 창고")
	local bad = Account.pack(Account.new())
	bad.titleBox = { "nope", 5, "snowstep", "snowstep" }
	eq(table.concat(Titles.listOf(Account.unpack(bad).titleBox), ","), "snowstep", "모르는 것 · 이상한 값은 버린다")
end

-- ③ 서버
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
SERVICE("RunService", { Heartbeat = signal(), IsStudio = function() return false end })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end,
	rankTop = function() return {} end,
	goldKingGet = function() return true, nil end,
	goldKingSettle = function(_, rec) return rec end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	firstMaxGet = function() return nil end,
	firstMaxClaim = function(rec) return true, rec end,
	classFirstGet = function() return true, nil end,
	classFirstClaim = function(_, rec) return rec end,
	maxTenGet = function() return {} end,
	capThreeGet = function() return {} end,
	capThreeAdd = function() return {} end,
	maxTenAdd = function() return {} end,
})
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local TitleServer = req("ServerScriptService/server/lune/modules/titles")
local FC = req("ServerScriptService/server/lune/modules/firstClear")
local function last(name)
	for i = #sent, 1, -1 do
		if sent[i].name == name then
			return sent[i].args[1]
		end
	end
	return nil
end
local keeperAt, keeperScene = nil, nil
for key, sc in SCENES.scenes do
	for _, n in sc.npcs or {} do
		if n.id == "keeper" and (keeperScene == nil or key < keeperScene) then
			keeperAt, keeperScene = n, key
		end
	end
end
expect(keeperAt ~= nil, "창고지기가 있는 곳")
local p = { UserId = 24201, Name = "o24201", DisplayName = "o", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local A = handlers.Chars(p, "create", "칭호갑", "riven")
local B = handlers.Chars(p, "create", "칭호을", "mooni")
expect(A and A.ok and B and B.ok, "한 계정에 캐릭터 둘")
local function enter(id)
	handlers.Chars(p, "enter", id)
	local s = World.session(p)
	s.hero.level = math.max(s.hero.level, Items.data.OPEN.store)
	return s, s.hero
end
local function toKeeper(s)
	World.jump(p, keeperScene)
	s.trust, s.stale = true, nil
	s.hero.x, s.hero.y = keeperAt.x + 10, keeperAt.y
end
local s, ha = enter(A.id)
expect(ha.titleBox ~= nil and ha.titleBox == s.acct.titleBox, "들어오면 계정의 칭호 창고가 이어진다(같은 표)")
expect(ha.titleOther ~= nil and next(ha.titleOther) == nil, "다른 캐릭터들의 칭호(아직 없음)")
Titles.give(ha, "pumpkin")
Titles.wear(ha, "pumpkin")
handlers.Item(p, "titleIn", "pumpkin")
local done = last("ItemDone")
expect(done and done.action == "titleIn" and done.ok == false and ha.titles.pumpkin == true, "창고지기 앞이 아니면 맡기지 못한다 — " .. tostring(done and done.why))
toKeeper(s)
table.clear(sent)
handlers.Item(p, "titleIn", "pumpkin")
done = last("ItemDone")
expect(done and done.ok == true, "창고지기 앞에서 맡긴다 — " .. tostring(done and done.why))
expect(ha.titles.pumpkin == nil and s.acct.titleBox.pumpkin == true and ha.title == nil, "가방에서 빠져 계정의 창고에 · 달고 있던 것은 뗐다")
local me = last("Self")
expect(me and table.find(me.titleBox, "pumpkin") ~= nil and table.find(me.titles, "pumpkin") == nil and me.title == false, "화면의 「나」에 창고의 칭호가 온다(가방의 것 · 단 것은 빠졌다)")
expect(last("Who") ~= nil, "방 사람들의 이름표도 다시 보낸다(단 칭호를 맡겼다)")
expect(s.dirty == true, "저장할 것으로 적는다")
eq(Titles.give(ha, "pumpkin"), false, "창고에 맡긴 칭호는 이벤트 · 기록이 다시 주지 않는다")
handlers.Item(p, "titleIn", "pumpkin")
expect(last("ItemDone").ok == false, "두 번 맡기지 못한다")
-- 다른 캐릭터로 찾는다
handlers.Chars(p, "leave")
local hb
s, hb = enter(B.id)
expect(hb.titleBox.pumpkin == true, "다른 캐릭터로 들어가도 같은 창고")
toKeeper(s)
handlers.Item(p, "titleOut", "pumpkin")
done = last("ItemDone")
expect(done and done.ok == true and hb.titles.pumpkin == true and s.acct.titleBox.pumpkin == nil, "다른 캐릭터가 찾는다 — " .. tostring(done and done.why))
expect(hb.title == nil, "찾기만 해서는 달지 않는다")
handlers.Title(p, "pumpkin")
eq(hb.title, "pumpkin", "가방의 칭호 탭에서 단다(서버 Title — 전과 같은 길)")
handlers.Item(p, "titleOut", "pumpkin")
expect(last("ItemDone").ok == false, "창고에 없는 것은 찾지 못한다")
handlers.Chars(p, "leave")
-- 처음 캐릭터: 다른 캐릭터가 가진 것을 안다
s, ha = enter(A.id)
expect(ha.titleOther.pumpkin == true, "다른 캐릭터(칭호을)가 가진 칭호를 안다(저장된 캐릭터에서 센다)")
eq(Titles.give(ha, "pumpkin"), false, "다른 캐릭터가 가진 칭호는 다시 주지 않는다(같은 칭호가 둘이 되지 않게)")
-- 기록이 빼는 칭호는 계정을 본다: 최초 격파의 기록에 칭호을(B)만 있다 → 옮겨 받은 칭호갑(A)에서 빼지 않는다
local now = os.time()
FC.reset({ lavagiant = { { at = 1, members = { { key = Rank.charKey(p.UserId, B.id), name = "칭호을", class = "mooni" } } } } })
TitleServer.reset({}, { axion = false, riven = false, reaper = false, mooni = false, salamander = false }, nil, {})
ha.titles.fc_lavagiant = true
TitleServer.grant(World.session(p), nil, false, now, false)
expect(ha.titles.fc_lavagiant == true, "기록의 캐릭터가 이 계정에 있으면 옮겨 받은 캐릭터에서 빼지 않는다")
-- 기록에 이 계정이 없으면: 캐릭터 · 창고에서 모두 뺀다
FC.reset({ lavagiant = { { at = 1, members = { { key = "c999_1", name = "남", class = "riven" } } } } })
ha.titleBox.fc_lavagiant = true
TitleServer.grant(World.session(p), nil, false, now, false)
expect(ha.titles.fc_lavagiant == nil and ha.titleBox.fc_lavagiant == nil, "기록에 이 계정이 없으면 캐릭터와 창고에서 모두 뺀다")
-- 운영자: 관리자가 아니면 창고의 것도 뺀다 · 관리자면 창고에 있는 것을 캐릭터에 다시 주지 않는다
ha.titleBox.gm = true
TitleServer.grant(World.session(p), nil, false, now, false)
expect(ha.titleBox.gm == nil, "관리자가 아닌데 창고에 운영자 칭호가 있으면 뺀다")
ha.titleBox.gm = true
local got = TitleServer.grant(World.session(p), nil, false, now, true)
expect(ha.titleBox.gm == true and ha.titles.gm == nil and table.find(got, "gm") == nil, "관리자 계정: 창고에 맡긴 운영자 칭호를 캐릭터에 다시 주지 않는다")
ha.titleBox.gm = nil
got = TitleServer.grant(World.session(p), nil, false, now, true)
expect(ha.titles.gm == true and table.find(got, "gm") ~= nil, "관리자 계정: 어디에도 없으면 준다(전과 같다)")
-- 저장
handlers.Chars(p, "leave")
local saved = disk[p.UserId] and Account.unpack(disk[p.UserId])
expect(saved ~= nil, "저장했다")
if saved then
	expect(next(saved.titleBox) == nil, "찾은 칭호는 창고에 남지 않는다")
	local bHero = nil
	for _, c in saved.chars do
		if c.id == B.id then
			bHero = c.hero
		end
	end
	expect(bHero and table.find(bHero.titles, "pumpkin") ~= nil and bHero.title == "pumpkin", "찾은 캐릭터에 저장된다(달고 있다)")
end
World.removePlayer(p)

-- ⑤ 탭 줄 · 칭호의 줄 · 글이 칸에 든다(진짜 글꼴로 잰다 — 한국어 · 영문, 여러 화면)
local pixelText = req("Client/ui/pixelText")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local BMW = req("ReplicatedStorage/shared/lune/data/bm.generated").shop.words
local D = Items.data
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local function measure(s)
	return (pixelText.Measure(s, "small"))
end
local screens = { { 1920, 1080, false }, { 1600, 900, false }, { 1366, 768, false }, { 1280, 720, false }, { 2560, 1440, false }, { 2532, 1170, true }, { 2340, 1080, true }, { 1334, 750, true }, { 2048, 1536, true } }
local StageReal = req("Client/lune/stage") -- (진짜의 셈 — scalesFor는 화면 없이 돈다 · ④가 가짜로 바꾸기 전에 잰다)
local function check(lang)
	Lang.set(lang)
	pixelText.SetTranslator(if lang == "ko" then nil else Lang.t)
	local bagNames = table.clone(D.BAG.tabs)
	table.insert(bagNames, BMW.bagTab)
	table.insert(bagNames, W.tab)
	local tabsW = 0
	for i, name in bagNames do
		tabsW += measure(Lang.t(name)) + (if i < #bagNames then 16 else 0)
	end
	local countW = measure("48 / 48")
	local ratios = {}
	for _, sc in screens do
		local s, us = StageReal.scalesFor(sc[1], sc[2], sc[3])
		table.insert(ratios, s / us)
	end
	local worst = math.huge
	for _, r in ratios do
		local bw = Layout.BAG.cols * Layout.cellFor(r)
		worst = math.min(worst, bw)
		expect(tabsW + 6 <= bw - countW, ("[%s] 가방의 탭 다섯이 위 오른쪽의 수와 겹치지 않는다 — 탭 %d + 수 %d · 창 %d(배율 %.2f)"):format(lang, tabsW, countW, bw, r))
		local rowW = bw - 3 - 3
		for _, t in Titles.LIST do
			local nm = Lang.t(t.name)
			expect(8 + measure(nm) + 8 <= rowW, ("[%s] 칭호의 줄에 이름이 든다 — %s %d / %d"):format(lang, nm, measure(nm), rowW))
		end
		local storeNames = table.clone(D.BAG.tabs)
		table.insert(storeNames, W.tab)
		local sW = 0
		for i, name in storeNames do
			sW += measure(Lang.t(name)) + (if i < #storeNames then 16 else 0)
		end
		expect(sW + 6 <= bw - countW, ("[%s] 창고의 탭 넷이 위 오른쪽의 수와 겹치지 않는다 — %d · 창 %d"):format(lang, sW, bw))
	end
	print(("  [%s] 가방 탭 줄 %d점 · 수 %d점 · 가장 좁은 가방 %d점"):format(lang, tabsW, countW, worst))
	expect(measure(Lang.t(W.empty)) <= worst - 6 and measure(Lang.t(W.boxEmpty)) <= worst - 6, ("[%s] 빈 탭의 글이 한 줄에 든다"):format(lang))
end
check("ko")
check("en")
pixelText.SetTranslator(nil)
Lang.set("ko")

-- ④ 창 — 가방의 칭호 탭 · 창고의 칭호 탭(화면 없이 짓는다)
local WORDS = req("ReplicatedStorage/shared/lune/data/ui.generated").words
local madeTabs, texts, shown, hitsMade = {}, {}, {}, {}
local cellsMade, countSpec = {}, nil -- (가방의 칸 · 수량 창 — 아래 ⑤ 2026-12-14 S753)
local function frame(name)
	local f = { Name = name, Visible = true, children = {}, AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(100, 100), BackgroundColor3 = Color3.new(0, 0, 0) }
	function f:Destroy() end
	function f:SetAttribute() end -- (속성 — 디버그 AI의 손가락이 찾는 이름표: 2026-12-14 S746)
	return f
end
local any = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end })
local function text(_, value)
	local t = { frame = frame("Text"), text = value or "", shown = true, label = { Frame = frame("TextFrame"), Width = 10, Height = 10 } }
	function t.set(_, v) t.text = v end
	function t.move() end
	function t.show(_, on) t.shown = on end
	function t.color(_, c) t.c = c end
	function t.size() return 10, 10 end
	table.insert(texts, t)
	return t
end
MOCK("Client/lune/stage", { ratio = 2.5, uiScale = 2 })
MOCK("Client/lune/ui/ui", {
	COLOR = any,
	M = { small = 10, body = 12, button = 24, pic = 18 },
	measure = function(s) return #s * 4 end,
	box = function() return frame("Box") end,
	group = function(_, _, _, _, _, name) return frame(name or "Group") end,
	hit = function()
		local h = { Activated = { Connect = function(self, fn) self.fn = fn end } }
		table.insert(hitsMade, h)
		return h
	end,
	tab = function(parent, name, x, y, fn)
		local t = { width = 40, click = fn, name = name, frame = frame("Tab") }
		function t.setOn() end
		table.insert(madeTabs, t)
		return t
	end,
	text = function(parent, value)
		return text(parent, value)
	end,
	button = function(parent, label, x, y, w, fn)
		local b = { frame = frame("Button"), label = label, click = fn }
		function b.setEnabled() end
		function b.setText() end
		return b
	end,
	scroll = function(parent, x, y, w, h, contentH, barW)
		local f = frame("Scroll")
		f.CanvasSize = UDim2.fromOffset(0, contentH)
		f.CanvasPosition = Vector2.new(0, 0)
		f.ScrollingEnabled = contentH > h
		f.ScrollBarThickness = barW
		return f
	end,
	line = function() return frame("Line") end,
	smallIcon = function() return frame("Icon") end,
})
MOCK("Client/lune/ui/itemCell", {
	size = function() return 40 end,
	icon = function() return "x" end,
	at = function() return nil end,
	over = function() return true end,
	new = function(parent, x, y, onClick)
		local c = { frame = frame("Cell"), onClick = onClick }
		c.hit = { InputBegan = { Connect = function() end }, MouseEnter = { Connect = function() end }, MouseLeave = { Connect = function() end }, MouseButton2Click = { Connect = function() end } }
		function c.set(_, item) c.item = item end
		table.insert(cellsMade, c)
		return c
	end,
})
MOCK("Client/lune/ui/itemDetail", { show = function(_, spec) shown.spec = spec end, hide = function() shown.spec = nil end, pinned = function() return nil end })
MOCK("Client/lune/ui/windows", { refresh = function() end })
MOCK("Client/lune/ui/countBox", { open = function(spec) countSpec = spec return true end, hide = function() end, isOpen = function() return countSpec ~= nil end })
local BagWindow = req("Client/lune/ui/bagWindow")
local ShopWindow = req("Client/lune/ui/shopWindow")
local TitleListMod = req("Client/lune/ui/titleList")
local bag = { size = 24, gear = {}, use = {}, etc = {}, equip = {}, store = { gear = {}, use = {}, etc = {} }, storeSize = 24, growCost = false, dust = 0, essence = 0 }
local my = { level = 100, money = 100, class = "riven", titles = { "max1", "pumpkin" }, title = "pumpkin", titleBox = { "snowstep" }, titleOther = {} }
local sends = {}
local ui = {}
local ctx = {
	ui = ui,
	bag = function() return bag end,
	me = function() return my end,
	send = function(...) table.insert(sends, { ... }) end,
	quick = { dragging = function() return false end, press = function() end },
}
local function lastSend()
	return sends[#sends] or {}
end
local function hasText(v)
	for _, t in texts do
		if t.text == v and t.shown ~= false then
			return true
		end
	end
	return false
end
local w, h = BagWindow.size()
local bview = BagWindow.build(frame("Body"), ctx, w, h)
eq(#madeTabs, 5, "가방의 탭 다섯")
eq(madeTabs[5].name, W.tab, "다섯째 탭 = 「칭호」")
expect(bview.titleList and bview.titleList.frame == nil, "칭호 탭을 열기 전에는 줄의 틀을 짓지 않는다")
bview.refresh()
madeTabs[5].click()
bview.refresh()
local TL = bview.titleList
expect(TL.frame ~= nil and TL.frame.Visible == true, "칭호 탭을 열면 칭호의 줄이 보인다")
eq(TL.count, 2, "가진 칭호 둘이 줄에")
eq(TL.rows[1].label.text, Titles.def("max1").name, "첫 줄 = 「최초의 계승자」")
eq(TL.rows[2].label.text, Titles.def("pumpkin").name, "둘째 줄 = 「호박 수확자」")
expect(TL.rows[2].edge.Visible == true and TL.rows[1].edge.Visible == false, "단 칭호에 민트 줄")
expect(hasText("2 / " .. Titles.MAX), "위 오른쪽에 가진 수 / 가질 수 있는 수")
expect(TL.frame.ScrollingEnabled == false, "줄이 칸 안에 들면 스크롤이 없다")
-- 줄이 칸을 넘으면 밀어 본다(2026-12-05 사용자 "가방 칭호탭 스크롤이 안되는데?" — 그 전: 틀을 지을 때 꺼진 스크롤을 켜지 않았다)
do
	local many = {}
	for i = 1, 12 do
		table.insert(many, Titles.LIST[i].id)
	end
	local keep = my.titles
	my.titles = many
	bview.refresh()
	expect(TL.count == 12 and TL.frame.ScrollingEnabled == true and TL.frame.ScrollBarThickness > 0, "칭호가 칸보다 많으면 스크롤이 켜지고 막대가 보인다")
	expect(TL.frame.CanvasSize.Y.Offset == 12 * (TitleListMod.ROW + TitleListMod.GAP), "스크롤의 속 = 줄 열둘")
	my.titles = keep
	bview.refresh()
	expect(TL.frame.ScrollingEnabled == false, "다시 줄면 스크롤이 꺼진다")
end
-- 누르면 상세 판
TL.rows[2].hit.Activated.fn()
bview.refresh()
local sp = shown.spec
expect(sp and sp.noCell == true and sp.info.name == Titles.def("pumpkin").name, "누르면 상세 판(그림 칸 없이 이름)")
expect(sp and string.find(sp.info.sub, W.worn, 1, true) ~= nil, "단 칭호의 상세 = 「칭호 · 장착 중」")
expect(sp and sp.buttons[1].text == WORDS.unequip and #sp.buttons == 1, "단 칭호 = 「해제」 하나(창고지기 앞이 아니다)")
sp.buttons[1].onClick()
expect(lastSend()[1] == "Title" and lastSend()[2] == "", "「해제」 → 칭호를 뗀다")
TL.rows[1].hit.Activated.fn()
bview.refresh()
sp = shown.spec
expect(sp and sp.buttons[1].text == WORDS.equip and sp.info.name == Titles.def("max1").name, "달지 않은 칭호 = 「장착」")
sp.buttons[1].onClick()
expect(lastSend()[1] == "Title" and lastSend()[2] == "max1", "「장착」 → 그 칭호를 단다")
-- 두 번 누르기 = 장착 · 해제
local n0 = #sends
TL.rows[1].hit.Activated.fn()
TL.rows[1].hit.Activated.fn()
expect(#sends == n0 + 1 and lastSend()[1] == "Title" and lastSend()[2] == "max1", "두 번 누르면 단다")
TL.rows[2].hit.Activated.fn()
TL.rows[2].hit.Activated.fn()
expect(lastSend()[1] == "Title" and lastSend()[2] == "", "단 칭호를 두 번 누르면 뗀다")
-- 창고지기 앞(창고 창이 열려 있다): 「맡기기」
ui.service = "store"
TL.rows[1].hit.Activated.fn()
bview.refresh()
sp = shown.spec
local storeBtn = nil
for _, b in sp and sp.buttons or {} do
	if b.text == WORDS.toStore then
		storeBtn = b
	end
end
expect(storeBtn ~= nil, "창고지기 앞에서는 「맡기기」가 붙는다")
if storeBtn then
	storeBtn.onClick()
	expect(lastSend()[1] == "Item" and lastSend()[2] == "titleIn" and lastSend()[3] == "max1", "「맡기기」 → 서버 titleIn")
end
-- 맡겨서 가방에서 빠지면 상세가 닫힌다
TL.rows[1].hit.Activated.fn()
bview.refresh()
my.titles = { "pumpkin" }
bview.refresh()
expect(shown.spec == nil, "가방에서 빠진 칭호의 상세는 닫힌다")
eq(TL.count, 1, "줄 하나")
expect(TL.rows[2].frame.Visible == false, "남는 줄은 숨긴다(다시 짓지 않는다)")
my.titles = {}
bview.refresh()
expect(hasText(W.empty), "칭호가 없으면 「" .. W.empty .. "」")
-- 다른 탭은 칸
madeTabs[1].click()
bview.refresh()
expect(TL.frame.Visible == false, "다른 탭에서는 칭호의 줄이 숨는다")
my.titles = { "max1", "pumpkin" }
-- 창고의 칭호 탭
table.clear(madeTabs)
shown.spec = nil
local sw, sh = ShopWindow.size("store")
local sview = ShopWindow.build(frame("Body"), ctx, sw, sh, "store")
eq(#madeTabs, 4, "창고의 탭 넷(장비 · 소비 · 기타 · 칭호)")
eq(madeTabs[4].name, W.tab, "넷째 탭 = 「칭호」")
sview.refresh()
madeTabs[4].click()
sview.refresh()
local ST = sview.titleList
expect(ST.frame ~= nil and ST.frame.Visible == true and ST.count == 1, "창고의 칭호 탭 = 맡긴 칭호의 줄")
eq(ST.rows[1].label.text, Titles.def("snowstep").name, "맡긴 칭호의 이름")
ST.rows[1].hit.Activated.fn()
sview.refresh()
sp = shown.spec
expect(sp and sp.noCell and sp.buttons[1].text == WORDS.take, "누르면 상세 판에 「찾기」")
sp.buttons[1].onClick()
expect(lastSend()[1] == "Item" and lastSend()[2] == "titleOut" and lastSend()[3] == "snowstep", "「찾기」 → 서버 titleOut")
-- 찾으면 가방이 칭호 탭을 보여 준다(가방 창이 열려 있다)
bview.refresh()
expect(TL.frame.Visible == true, "찾으면 가방은 칭호 탭으로")
ST.rows[1].hit.Activated.fn()
ST.rows[1].hit.Activated.fn()
expect(lastSend()[2] == "titleOut", "두 번 누르면 찾는다")
my.titleBox = {}
sview.refresh()
expect(hasText(W.boxEmpty), "맡긴 것이 없으면 「" .. W.boxEmpty .. "」")
madeTabs[1].click()
sview.refresh()
expect(ST.frame.Visible == false, "창고의 다른 탭에서는 칭호의 줄이 숨는다")
sview.destroy()
bview.destroy()

-- ⑤ 가방의 달빛 상점 물건 여럿(2026-12-14 S753 — 사용자: "상자,이런거도 좀 수량입력해서 선물할수있고, 여러개한번에깔수있고"):
--  안 연 상자 2개 이상 = 상세 판에 「여러 개 열기」 → 수량 창(최대 = 가진 수) → 그 수를 연다 / 1개 = 그 단추 없음
--  꺼낸 상자 결과물 2개 이상의 「선물하기」 → 수량 창 → 그 수로 닉네임 칸 / 1개 = 바로 닉네임 칸
do
	local BMW = req("ReplicatedStorage/shared/lune/data/bm.generated").shop.words
	local opened, giftAsk = {}, {}
	ctx.openBoxes = function(id, n) table.insert(opened, { id, n }) end
	ctx.openGiftItem = function(id, n) table.insert(giftAsk, { id, n }) end
	bag.use = { { item = "bm_box_petbox", n = 4 }, { item = "bm_cos_pet_fox", n = 3 }, { item = "bm_box_mountbox", n = 1 }, { item = "bm_cos_pet_jelly", n = 1 } }
	table.clear(madeTabs)
	table.clear(cellsMade)
	shown.spec = nil
	local bw, bh = BagWindow.size()
	local bv = BagWindow.build(frame("Body"), ctx, bw, bh)
	bv.refresh()
	madeTabs[2].click()
	bv.refresh()
	local function pick(id)
		shown.spec = nil
		for _, c in cellsMade do
			if c.item and c.item.item == id then
				c.onClick(c.item)
				bv.refresh()
				return shown.spec
			end
		end
		return nil
	end
	local function btn(sp, label)
		for _, b in (sp and sp.buttons) or {} do
			if b.text == label then
				return b
			end
		end
		return nil
	end
	local sp4 = pick("bm_box_petbox")
	local many = btn(sp4, BMW.openMany)
	expect(many ~= nil, "안 연 상자 4개: 상세 판에 「" .. BMW.openMany .. "」")
	if many then
		countSpec = nil
		many.onClick()
		expect(countSpec and countSpec.kind == "openBox" and countSpec.owner == "bag" and countSpec.hi == 4, "→ 수량 창(열기 · 가진 4개까지)")
		if countSpec then
			countSpec.onYes(3)
			expect(opened[1] and opened[1][1] == "bm_box_petbox" and opened[1][2] == 3, "3을 고르면 그 상자 3개를 연다")
		end
	end
	expect(btn(pick("bm_box_mountbox"), BMW.openMany) == nil, "안 연 상자 1개: 「여러 개 열기」 없음(「사용」으로 하나)")
	local g3 = btn(pick("bm_cos_pet_fox"), BMW.giftItem)
	expect(g3 ~= nil, "꺼낸 결과물 3개: 「" .. BMW.giftItem .. "」")
	if g3 then
		countSpec = nil
		g3.onClick()
		expect(countSpec and countSpec.kind == "giftItem" and countSpec.hi == 3, "→ 수량 창(선물 · 가진 3개까지)")
		if countSpec then
			countSpec.onYes(2)
			expect(giftAsk[1] and giftAsk[1][1] == "bm_cos_pet_fox" and giftAsk[1][2] == 2, "2를 고르면 2개로 닉네임 칸")
		end
	end
	local g1 = btn(pick("bm_cos_pet_jelly"), BMW.giftItem)
	if g1 then
		countSpec = nil
		g1.onClick()
		expect(countSpec == nil and giftAsk[2] and giftAsk[2][1] == "bm_cos_pet_jelly" and giftAsk[2][2] == nil, "1개뿐이면 수량 창 없이 바로 닉네임 칸")
	else
		expect(false, "꺼낸 결과물 1개에도 「선물하기」")
	end
	bv.destroy()
end
