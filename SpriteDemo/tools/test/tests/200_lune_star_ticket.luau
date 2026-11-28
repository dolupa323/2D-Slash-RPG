-- 「달의 계승자」 — 「140제 17성 확정 강화권」(2026-11-24 — 공방 js/lune/design/items.js의 STAR_TICKETS)
--  사용자: "카운트다운 보상 좀더 상향되어야해요 140제 17성 확정강화권 이런것도 넣고 윤슬조각 몇개 넣고 좀더 탐나는보상으로 설계되어야합니다"
--  셈: shared/lune/sim/items.luau(Items.ticketFor · ticketWhy) · bag.luau(Bag.useTicket) / 서버: world.luau의 Item "starTicket"
--  보는 것: Lv.140 장비(가방 · 낀 것)가 17성이 된다 · 강화권 하나가 사라진다 · 달가루가 들지 않는다 · 단계가 다른 장비 · 17성 이상 · 부서진 것 · 창고의 것 · 강화권이 없을 때는 안 된다 ·
--   경매장에 올리지 못한다 · 서버의 흐름 · 글이 영문으로 바뀐다
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Lang = req("ReplicatedStorage/shared/lune/lang")

local T = ITEMS.TICKETS.list[1]
local W = ITEMS.TICKETS.words

-- ---- 1) 자료 ----
eq(T.id, "ticket_star17", "강화권의 이름표")
eq(T.stage, 140, "140제")
eq(T.star, 17, "17성")
local g = Items.goods(T.id)
expect(g ~= nil and g.tab == "etc" and g.kind == "starTicket", "기타 탭의 물건")
expect(g.bound == true and Items.bound({ id = T.id, n = 1 }) == true or g.bound == true, "경매장에 올리지 못한다(bound)")
expect(T.star < ITEMS.ENHANCE.max, "17성은 상한(22성)보다 낮다")

-- ---- 2) 셈 ----
local h = Hero.new(1, "riven")
local it = Items.make("weapon", 140, 3, "riven")
it.star = 3
expect(Bag.add(h, it) ~= nil, "장비가 가방에")
local id = it.id -- (Bag.add gives the slot; the item number is it.id)
expect(Bag.find(h, id) == it, "가방에서 그 장비를 찾는다")
local used, why = Bag.useTicket(h, id)
expect(used == nil and why == W.none, "강화권이 없으면 안 된다 — " .. tostring(why))
eq(it.star, 3, "그대로 3성")
Bag.give(h, T.id, 2)
local dust0, money0 = h.dust, h.money
used, why = Bag.useTicket(h, id)
expect(used ~= nil and why == nil, "쓴다 — " .. tostring(why))
eq(it.star, 17, "17성이 됐다")
eq(it.fails, 0, "실패 셈은 0")
eq(Bag.count(h, T.id), 1, "강화권 하나가 사라졌다")
expect(h.dust == dust0 and h.money == money0, "달가루 · 달돈이 들지 않는다")
used, why = Bag.useTicket(h, id)
expect(used == nil and why ~= nil and string.find(why, "17", 1, true) ~= nil, "이미 17성이면 안 된다 — " .. tostring(why))
eq(Bag.count(h, T.id), 1, "강화권은 그대로")
-- 18성인 장비
local high = Items.make("hat", 140, 3)
high.star = 18
Bag.add(h, high)
local hid = high.id
used, why = Bag.useTicket(h, hid)
expect(used == nil, "17성보다 높은 장비에는 안 된다(별이 내려가지 않는다)")
eq(Bag.find(h, hid).star, 18, "18성 그대로")
-- 단계가 다른 장비
for _, stage in { 130, 120, 20 } do
	local other = Items.make("hat", stage, 3)
	Bag.add(h, other)
	local oid = other.id
	used, why = Bag.useTicket(h, oid)
	expect(used == nil and why ~= nil and string.find(why, "140", 1, true) ~= nil, ("Lv.%d 장비에는 안 된다 — %s"):format(stage, tostring(why)))
	eq(Bag.find(h, oid).star, 0, "별이 그대로")
end
eq(Items.ticketFor(Items.make("hat", 130, 3)), nil, "Lv.130 장비에 쓰는 강화권은 없다")
-- 부서진 장비
local broken = Items.make("suit", 140, 3)
broken.broken = true
Bag.add(h, broken)
local bid = broken.id
used, why = Bag.useTicket(h, bid)
expect(used == nil and why == W.broken, "부서진 장비에는 안 된다")
eq(Bag.count(h, T.id), 1, "강화권은 그대로")
-- 낀 장비
local h2 = Hero.new(2, "axion")
h2.level = 150
local wear = Items.make("weapon", 140, 3, "axion")
Bag.add(h2, wear)
local wid = wear.id
local okEquip = Bag.equip(h2, wid)
Bag.give(h2, T.id, 1)
if okEquip then
	local worn = h2.equip.weapon
	expect(worn ~= nil, "무기를 꼈다")
	used, why = Bag.useTicket(h2, worn.id)
	expect(used ~= nil, "낀 장비에도 쓴다 — " .. tostring(why))
	eq(worn.star, 17, "낀 무기가 17성")
	eq(Bag.count(h2, T.id), 0, "강화권을 썼다")
end
-- 없는 장비
used, why = Bag.useTicket(h, 999999)
expect(used == nil and why ~= nil, "없는 장비")

-- ---- 3) 서버의 흐름 ----
do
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
		loadAccount = function(aid) return disk[aid] end,
		saveAccount = function(aid, data) disk[aid] = data; return true end,
		loadOld = function() return nil end,
		nameOwner = function(key) return names[key] end,
		claimName = function(key, aid) names[key] = aid; return true end,
		freeName = function(key) names[key] = nil end,
		rankSet = function() end,
		rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	local SBag = req("ReplicatedStorage/shared/lune/sim/bag")
	local SItems = req("ReplicatedStorage/shared/lune/sim/items")
	World.start()
	local player = { UserId = 20001, Name = "길손20001", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end }
	handlers.Ready(player)
	local made = handlers.Chars(player, "create", "강화권시험", "riven")
	handlers.Chars(player, "enter", made.id)
	local s = World.session(player)
	local gear = SItems.make("weapon", 140, 3, "riven")
	gear.star = 5
	SBag.add(s.hero, gear)
	local gid = gear.id
	local function done()
		local last = nil
		for _, m in sent do
			if m.name == "ItemDone" and m.args[1] and m.args[1].action == "starTicket" then
				last = m.args[1]
			end
		end
		return last
	end
	-- 강화권이 없다
	table.clear(sent)
	handlers.Item(player, "starTicket", gid)
	local r = done()
	expect(r ~= nil and r.ok == false and r.why ~= nil, "강화권이 없으면 서버가 거절한다")
	eq(gear.star, 5, "별이 그대로")
	-- 강화권이 있다
	SBag.give(s.hero, T.id, 1)
	table.clear(sent)
	handlers.Item(player, "starTicket", gid)
	r = done()
	expect(r ~= nil and r.ok == true and r.result and r.result.star == 17, "서버가 17성으로 만든다")
	eq(gear.star, 17, "장비가 17성")
	eq(SBag.count(s.hero, T.id), 0, "강화권이 사라졌다")
	-- 한 번 더(강화권이 없다)
	table.clear(sent)
	handlers.Item(player, "starTicket", gid)
	r = done()
	expect(r ~= nil and r.ok == false, "두 번은 안 된다")
	eq(gear.star, 17, "17성 그대로")
end

-- ---- 4) 영문 ----
do
	Lang.set("en")
	local texts = { g.name, g.short, g.text, (string.gsub(W.use, "{n}", "17")), (string.gsub(W.done, "{n}", "17")), W.none, (string.gsub(W.stage, "{lv}", "140")), (string.gsub(W.high, "{n}", "17")), W.broken, W.store }
	for _, t in texts do
		local out = Lang.t(t)
		expect(not Lang.hasHangul(out), "영문으로 바뀐다 — " .. t .. " => " .. out)
	end
	Lang.set("ko")
end

-- ---- 5) untradeable (2026-11-25) ----
--  The user: "지금 17성 주문서 당연히 교환불가에 주문서도 교환불가여야하고 주문서를 발라서 17성으로 만든 아이템도 교환불가가 되어야하는거야 이건 기본이거든?
--   안그러면 그냥 출석체크에서 부계정을 만들어버리면 17성아이템이 무한복사가되버려"
--  the ticket itself cannot be listed · gear raised by a ticket cannot be listed - still not after more enhancing, after saving and loading, in storage and back ·
--  plain 17-star gear (enhanced the normal way) still can · the item detail says so
do
	local Market = req("ReplicatedStorage/shared/lune/sim/market")
	local ItemInfo = req("ReplicatedStorage/shared/lune/ui/itemInfo")
	local Hero2 = req("ReplicatedStorage/shared/lune/sim/hero")
	local Bag2 = req("ReplicatedStorage/shared/lune/sim/bag")
	local hh = Hero2.new(91, "axion")
	Hero2.setLevel(hh, 150, Hero2.jobAt(150))
	-- the ticket
	local okT, whyT = Market.sellable({ item = T.id, n = 1 })
	expect(okT == nil and whyT == Market.WHY.bound, "the ticket cannot be listed on the auction: " .. tostring(whyT))
	-- two equal Lv.140 weapons: one raised by the ticket, one "enhanced the normal way" to the same stars
	local a = Items.make("weapon", 140, Items.data.NORMAL, "axion")
	local b = Items.make("weapon", 140, Items.data.NORMAL, "axion")
	a.star, b.star = 5, T.star
	local ida = Bag2.add(hh, a)
	local idb = Bag2.add(hh, b)
	expect(ida ~= nil and idb ~= nil, "both in the bag")
	expect(Market.sellable(a) == true, "before the ticket: tradeable")
	Bag2.give(hh, T.id, 1)
	local used, whyU, it = Bag2.useTicket(hh, a.id)
	expect(used ~= nil and it == a and a.star == T.star, "the ticket is used: " .. tostring(whyU))
	eq(a.nt, true, "the gear is marked untradeable")
	expect(Items.bound(a) == true, "Items.bound says so")
	local okA, whyA = Market.sellable(a)
	expect(okA == nil and whyA == Market.WHY.bound, "gear raised by a ticket cannot be listed: " .. tostring(whyA))
	expect(Market.sellable(b) == true and b.nt == nil and not Items.bound(b), "gear enhanced the normal way to the same stars can still be listed")
	-- the saved row keeps it (bag row = auction row)
	local row = Items.packRow(a)
	eq(row[11], 1, "the saved row: 11th = 1")
	expect(row[8] ~= nil and row[9] ~= nil and row[10] ~= nil, "no hole in the row before it")
	local rb = Items.packRow(b)
	eq(rb[11], nil, "a plain item's row has no 11th")
	local back = Market.unpack(row)
	expect(back ~= nil and back.nt == true and Items.bound(back), "read back from a row: still untradeable")
	a.lock = true
	local rl = Items.packRow(a)
	expect(rl[10] == 1 and rl[11] == 1, "locked and untradeable together")
	a.lock = nil
	-- save and load the character
	local loaded = Hero2.unpack(hh.id, Hero2.pack(hh))
	local found, plain = nil, nil
	for _, g2 in loaded.gear do
		if g2 and g2.star == T.star and g2.nt then
			found = g2
		elseif g2 and g2.star == T.star then
			plain = g2
		end
	end
	expect(found ~= nil and Market.sellable(found) == nil, "after saving and loading: still untradeable")
	expect(plain ~= nil and Market.sellable(plain) == true, "... and the plain one still tradeable")
	-- more enhancing does not clear it
	a.star = math.min(Items.starCap(a.stage), a.star + 1)
	expect(Market.sellable(a) == nil, "after enhancing further: still untradeable")
	-- the screen is told, and the detail says it
	local view = Bag2.view(hh)
	local seen = nil
	for _, g2 in view.gear do
		if g2 and g2.id == a.id then
			seen = g2
		end
	end
	expect(seen ~= nil and seen.nt == true, "the screen's copy of the item carries the mark")
	local function noted(info, text)
		for _, n in info.notes do
			if n[1] == text then
				return true
			end
		end
		return false
	end
	local BOUND = "교환 불가 — 경매장에 올릴 수 없다"
	local me = { class = "axion", level = 150, equip = {}, spec = nil }
	expect(noted(ItemInfo.gear(seen, me, nil, false), BOUND), "the item detail of the gear says untradeable")
	local plainInfo = ItemInfo.gear({ id = 1, slot = "weapon", stage = 140, q = Items.data.NORMAL, star = T.star, who = "axion", fails = 0 }, me, nil, false)
	expect(not noted(plainInfo, BOUND), "a plain item's detail does not")
	expect(noted(ItemInfo.goods(T.id, me, 1), BOUND), "the ticket's detail says untradeable")
end
