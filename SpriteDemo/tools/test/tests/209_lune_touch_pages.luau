-- [lune] phone button pages (2026-11-25).
--  The user: "지금 모바일 버튼이 너무 부족하거든? 그래서 메이플 스토리 m 처럼 페이지 넘겨서 설정할수있게해서 1페이지 버튼 넘겨서 2페이지 버튼 이런식으로
--   엄청나게 많은스킬을 배치해서 쓸수있게 해줘야해"
--   (1) shared rules (ui/quick.luau): page count · merge (page over page 1, jump / interact stay) · pageFix (no acts, no button-less slot, no act position)
--   (2) hero: a new character has empty pages · setPage checks what may be placed · pages are saved and read back · moving jump on page 1 frees that button on every page ·
--       a skill that is unlearned leaves every page too
--   (3) server: the TouchSlots remote takes a page and answers with the merged buttons of that page
--   (4) the design: one page button, inside the screen, not on the fight area
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")

-- ---- (1) shared ----
eq(Quick.PAGES, 2, "two pages (the design's QUICK.pages - 2026-12-01, the user: \"3칸까지있는데 그정도는 필요없고 2칸이면충분해\"; it was 3)")
local base = table.create(Quick.N, false)
base[2], base[3], base[13], base[14] = "a1", "a2", "act_jump", "act_interact"
local page = table.create(Quick.N, false)
page[2], page[5], page[13] = "b1", "b2", "b3"
local shown = Quick.merge(base, page)
eq(shown[2], "b1", "page 2's thing shows on slot 2")
eq(shown[3], false, "an empty slot of page 2 shows empty (page 1's a2 does not leak through)")
eq(shown[5], "b2", "slot 5")
eq(shown[13], "act_jump", "jump stays on its button on every page")
eq(shown[14], "act_interact", "interact stays too")
expect(Quick.merge(base, nil)[2] == "a1" and Quick.merge(base, nil)[13] == "act_jump", "no page = page 1")
local fixed = Quick.pageFix(page, base)
eq(fixed[13], false, "pageFix: the thing on page 1's jump button moves away")
expect(table.find(fixed, "b3") ~= nil, "... to a free button of that page (" .. tostring(table.find(fixed, "b3")) .. ")")
local withAct = table.create(Quick.N, false)
withAct[4], withAct[1] = "act_jump", "c1"
local f2 = Quick.pageFix(withAct, base)
expect(table.find(f2, "act_jump") == nil, "pageFix: jump / interact are never stored on a page")
eq(f2[1], false, "pageFix: slot 1 has no button")
expect(table.find(f2, "c1") ~= nil and table.find(f2, "c1") ~= 1, "... its thing moves to a button")
eq(#Quick.blankPages(), Quick.PAGES - 1, "blank pages for pages 2..")

-- ---- (2) hero ----
local h = Hero.new(1, "axion")
Hero.setLevel(h, 60, Hero.jobAt(60))
Hero.maxSkills(h)
eq(#h.tpages, Quick.PAGES - 1, "a new character has pages 2 and 3")
for _, p in h.tpages do
	for k = 1, Quick.N do
		expect(p[k] == false, "... empty")
	end
end
-- two learned active skills
local skills = {}
for id, lv in h.skills do
	if lv > 0 and Hero.canSlot(h, id) then
		table.insert(skills, id)
	end
end
table.sort(skills)
expect(#skills >= 3, "the test character has skills to place (" .. #skills .. ")")
local list = table.create(Quick.N, false)
list[2], list[6] = skills[1], skills[2]
expect(Hero.setPage(h, 2, list), "page 2 is set")
eq(h.tpages[1][2], skills[1], "... slot 2")
eq(h.tpages[1][6], skills[2], "... slot 6")
expect(not Hero.setPage(h, 4, list), "there is no page 4")
expect(not Hero.setPage(h, 2.5, list) and not Hero.setPage(h, "2", list), "a broken page number is refused")
local bad = table.clone(list)
bad[7] = "act_jump"
expect(not Hero.setPage(h, 2, bad), "jump cannot be placed on page 2 (it is page 1's)")
local unknown = table.clone(list)
unknown[8] = "nope_skill"
expect(not Hero.setPage(h, 2, unknown), "an unknown skill is refused")
local twice = table.clone(list)
twice[9] = skills[1]
expect(not Hero.setPage(h, 2, twice), "the same skill twice on one page is refused")
-- the same skill may be on page 1 and on page 2 (then page 2 goes back to what the checks below expect)
local l3 = table.create(Quick.N, false)
l3[2] = h.tslots[2] or skills[3]
expect(Hero.setPage(h, 2, l3), "page 2 may hold a skill page 1 also has")
expect(not Hero.setPage(h, 3, l3), "page 3 does not exist any more")
expect(Hero.setPage(h, 2, list), "page 2 back to the list above")
-- page 1 still works through the same function
local p1 = table.clone(h.tslots)
expect(Hero.setPage(h, 1, p1) and Hero.setPage(h, nil, p1), "page 1 (or no page) = the old phone layout")
-- moving jump on page 1 onto slot 6: page 2's slot 6 thing moves to a free button
local moved = table.clone(h.tslots)
local jumpAt = Quick.find(moved, "act_jump")
moved[jumpAt], moved[6] = moved[6], "act_jump"
expect(Hero.setSlots(h, moved, true), "jump moves to slot 6 on page 1")
eq(h.tslots[6], "act_jump", "page 1: jump on 6")
expect(h.tpages[1][6] == false and table.find(h.tpages[1], skills[2]) ~= nil, "page 2: what sat on 6 moved to a free button (still on the page)")
eq(Quick.merge(h.tslots, h.tpages[1])[6], "act_jump", "page 2 shows jump on 6")
-- saved and read back (with potions: Hero.maxSkills learns more than the character's skill points, and the loader rightly gives such skills back as points)
local potions = table.create(Quick.N, false)
potions[2], potions[3], potions[8] = "potion1", "potion2", "potion3"
local page2Was = table.clone(h.tpages[1])
expect(Hero.setPage(h, 2, potions), "page 2 holds potions")
local back = Hero.unpack(h.id, Hero.pack(h))
for _, k in { 2, 3, 8 } do
	eq(back.tpages[1][k], potions[k], ("saved: page 2 slot %d"):format(k))
end
-- a save from when there were three pages (2026-12-01): what sat on the removed page 3 moves to free buttons of the pages that are left - nothing is on two buttons, nothing valid is dropped
do
	local raw = Hero.pack(h)
	local third = table.create(Quick.N, false)
	third[2], third[5], third[9] = "potion4", "potion2", "nope_thing" -- (potion2 is already on page 2 - it stays where it is · nope_thing is not a thing - dropped)
	raw.tpages[2] = third
	local got = Hero.unpack(h.id, raw)
	eq(#got.tpages, Quick.PAGES - 1, "an old three-page save reads as two pages")
	local function count(what)
		local n = 0
		for _, l in Hero.slotLists(got) do
			for k = 1, Quick.N do
				if l[k] == what and l ~= got.slots then
					n += 1
				end
			end
		end
		return n
	end
	eq(count("potion4"), 1, "page 3's potion4 moved onto a free phone button")
	eq(count("nope_thing"), 0, "an unknown thing on the removed page is dropped")
	eq(count("potion2"), 1, "potion2 was already on page 2 - still once")
	for _, k in { 2, 3, 8 } do
		eq(got.tpages[1][k], potions[k], ("page 2 slot %d kept its own thing"):format(k))
	end
end
h.tpages[1] = page2Was
h.tpages[1] = table.create(Quick.N, false) -- (page 2 held over-learned skills - compare the rest)
back = Hero.unpack(h.id, Hero.pack(h))
for i = 1, Quick.PAGES - 1 do
	for k = 1, Quick.N do
		eq(back.tpages[i][k], h.tpages[i][k], ("saved: page %d slot %d"):format(i + 1, k))
	end
end
-- an old save (before pages) reads as empty pages
local old = Hero.pack(h)
old.tpages = nil
local fromOld = Hero.unpack(h.id, old)
expect(#fromOld.tpages == Quick.PAGES - 1 and fromOld.tpages[1][2] == false, "an old save gets empty pages")
-- unlearning a skill takes it off every page
Hero.resetSkills(h)
for i, p in h.tpages do
	for k = 1, Quick.N do
		local v = p[k]
		expect(v == false or Quick.item(v) ~= nil or Quick.ride(v) ~= nil or (h.skills[v] or 0) > 0, ("after a skill reset, page %d slot %d holds no unlearned skill (%s)"):format(i + 1, k, tostring(v)))
	end
end
expect(typeof(Hero.view(h).tpages) == "table", "the screen is told the pages")

-- ---- (3) server ----
do
	local handlers = {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function() end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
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
		rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
		marketRead = function() return true, nil end,
		marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	World.start()
	local p = { UserId = 20901, Name = "쪽넘김", DisplayName = "쪽넘김", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", "쪽넘김", "riven")
	handlers.Chars(p, "enter", made.id)
	local s = World.session(p)
	local mine = {}
	for id, lv in s.hero.skills do
		if lv > 0 and Hero.canSlot(s.hero, id) then
			table.insert(mine, id)
		end
	end
	table.sort(mine)
	local send = table.create(Quick.N, false)
	send[7] = mine[1]
	local got = handlers.TouchSlots(p, send, 2)
	expect(typeof(got) == "table", "the server answers")
	eq(got[7], mine[1], "the answer = page 2 as the screen shows it")
	eq(got[Quick.ACTS.act_jump.home], "act_jump", "... with jump on its button")
	eq(s.hero.tpages[1][7], mine[1], "page 2 is stored on the character")
	local p1 = handlers.TouchSlots(p, s.hero.tslots)
	expect(typeof(p1) == "table" and p1[2] == s.hero.tslots[2], "no page = page 1 (as before)")
	local none = handlers.TouchSlots(p, send, 9)
	eq(s.hero.tpages[1][7], mine[1], "a page that does not exist changes nothing")
	expect(typeof(none) == "table", "... and the server still answers with page 1")
end

-- ---- (4) the design ----
local pageButtons = 0
for _, t in UI.touch do
	if t.act == "page" then
		pageButtons += 1
		expect(t.x >= 0 and t.y >= 0 and t.x + t.w <= 384 and t.y + t.h <= 216, "the page button is on the screen")
		expect(math.min(t.w, t.h) >= 20, "the page button is big enough for a finger")
	end
end
eq(pageButtons, 1, "one page button")
