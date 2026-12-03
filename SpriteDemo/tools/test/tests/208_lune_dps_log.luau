-- [lune] guild boss records as a balance gauge (2026-11-25).
--  The user: "이제 최선의 dps 를 계속 길드보스 허수아비로 치잖아 이걸 다 수집해서 이게 약간 밸런스지표로 삼으면되는거야 이론상 최대 dps 를 유저가 계속 뽑아주는거라서
--   어떤 스펙에서 어느정도 dps 가 나오는지 정확하게 파악할수있는거지"
--   (1) sim/dpsLog.luau: the row of a run (class · level · power · weapon stars · armor stars · awakening · damage per second) - one row per character, the better one stays -
--       a class's numbers (count · average · top · average power · damage per point of power) - pages, strongest power first
--   (2) server: World.dpsLog writes the row into that week's document of that class - not for guests, admin damage multipliers, invincibility, 0 damage
--   (3) admin: the "dps" command returns the five classes' numbers and one class's rows - only for the admin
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
local disk, names, docs = {}, {}, {}
local readFails = false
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
	dpsAdd = function(week, class, put)
		local name = ("dps_%d_%s"):format(week, class)
		local new = put(docs[name])
		if new ~= nil then
			docs[name] = new
		end
		return true
	end,
	dpsGet = function(week, class)
		if readFails then
			return nil
		end
		return docs[("dps_%d_%s"):format(week, class)] or {}
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local Dps = req("ReplicatedStorage/shared/lune/sim/dpsLog")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local GW = req("ReplicatedStorage/shared/lune/sim/guildWar")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")

local function hero(id, class, level, weapon, armor)
	local h = Hero.new(id, class)
	Hero.setLevel(h, level, Hero.jobAt(level))
	Hero.maxSkills(h)
	local stage = Items.stageOf(level)
	for _, slot in Items.data.GEAR do
		local it = Items.make(slot, stage, Items.data.NORMAL, class)
		it.star = if slot == "weapon" then weapon else armor
		h.equip[slot] = it
	end
	Hero.recalc(h)
	return h
end

-- ---- (1) sim ----
do
	local gear = table.clone(Items.data.GEAR)
	table.remove(gear, table.find(gear, "weapon"))
	table.sort(gear)
	local armor = table.clone(Dps.ARMOR)
	table.sort(armor)
	eq(table.concat(armor, ","), table.concat(gear, ","), "the armor slots = the game's gear slots without the weapon")
	local h = hero(1, "riven", 150, 17, 5)
	local row = Dps.row(h, Hero.power(h), true, 2503492.7, 1800000000)
	expect(row ~= nil, "a run makes a row")
	eq(row.c, "riven", "class")
	eq(row.lv, 150, "level")
	eq(row.pw, Hero.power(h), "power = the power the player sees")
	eq(row.ws, 17, "weapon stars")
	eq(row.as, 20, "armor stars summed (4 x 5)")
	eq(row.aw, 1, "awakening learned")
	eq(row.d, 2503492, "damage per second (whole number)")
	eq(row.t, 1800000000, "when")
	expect(Dps.row(h, 100, false, 0, 1) == nil and Dps.row(h, 100, false, 0.4, 1) == nil, "a run without damage is not a record")
	eq(Dps.row(h, 100, false, 5, 1).aw, 0, "not awakened = 0")
	-- one row per character, the better one stays
	local doc = Dps.put(nil, "c1_1", row)
	expect(doc ~= nil and doc.rows.c1_1.d == 2503492, "the first row is written")
	expect(Dps.put(doc, "c1_1", Dps.row(h, row.pw, true, 2000000, 2)) == nil, "a lower run of the same character changes nothing")
	local up = Dps.put(doc, "c1_1", Dps.row(h, row.pw, true, 2600000, 3))
	expect(up ~= nil and up.rows.c1_1.d == 2600000, "a higher run replaces it")
	expect(doc.rows.c1_1.d == 2503492, "(the old document is not touched - UpdateAsync may call again)")
	local two = Dps.put(up, "c2_1", Dps.row(h, 20000, false, 1000000, 4))
	expect(two ~= nil and two.rows.c1_1 ~= nil and two.rows.c2_1 ~= nil, "another character adds a row")
	-- the cap
	local full = { rows = {} }
	for i = 1, Dps.CAP do
		full.rows["k" .. i] = { c = "riven", lv = 150, pw = 100, ws = 0, as = 0, aw = 0, d = 10, t = 1 }
	end
	expect(Dps.put(full, "new", row) == nil, "a full document takes no new character")
	expect(Dps.put(full, "k1", row) ~= nil, "... but a character already in it can still improve")
	-- numbers of a class
	local s = Dps.summary(two)
	eq(s.n, 2, "count")
	eq(s.avg, math.floor((2600000 + 1000000) / 2), "average")
	eq(s.top, 2600000, "top")
	eq(s.pw, math.floor((row.pw + 20000) / 2), "average power")
	expect(math.abs(s.per - (3600000 / (row.pw + 20000))) < 1e-9, "damage per point of power = sum of damage / sum of power")
	local none = Dps.summary(nil)
	expect(none.n == 0 and none.avg == 0 and none.per == 0, "no document = zeros")
	expect(Dps.summary({ rows = { a = "x", b = { d = "1" } } }).n == 0, "broken rows are not counted")
	-- pages, strongest power first
	local many = { rows = {} }
	for i = 1, 19 do
		many.rows["k" .. i] = { c = "riven", lv = 150, pw = 1000 + i, ws = 0, as = 0, aw = 0, d = 100 * i, t = i }
	end
	local rows, pages, page = Dps.page(many, 1)
	eq(pages, math.ceil(19 / Dps.PER), "pages")
	expect(#rows == Dps.PER and page == 1 and rows[1].pw == 1019 and rows[2].pw == 1018, "page 1 = the strongest first")
	local last, _, at = Dps.page(many, 99)
	expect(at == pages and #last == 19 - (pages - 1) * Dps.PER and last[#last].pw == 1001, "a page beyond the end = the last page")
	local first = Dps.page(many, "x")
	expect(#first == Dps.PER, "a broken page number = page 1")
end

-- ---- (2) server ----
local WEEK = nil -- (the game modules run on the test clock - a bare os.time() here is the real one: the week is read back from the document's name)
do
	local h = hero(2, "mooni", 150, 17, 5)
	expect(World.dpsLog(h, 5001, 1, false, 2281936), "a run is written")
	for name in docs do
		WEEK = tonumber(string.match(name, "^dps_(%d+)_mooni$")) or WEEK
	end
	expect(WEEK ~= nil, "the document is named dps_<week>_<class>")
	WEEK = WEEK or 0
	local _ = GW
	local doc = docs[("dps_%d_mooni"):format(WEEK)]
	local key = Rank.charKey(5001, 1)
	expect(doc ~= nil and doc.rows[key] ~= nil and doc.rows[key].d == 2281936 and doc.rows[key].pw == Hero.power(h), "... into this week's document of the class, under the character's key")
	eq(doc.rows[key].aw, if (h.skills[Awaken.idOf("mooni")] or 0) > 0 then 1 else 0, "awakening as the character has it")
	expect(not World.dpsLog(h, 5001, 1, true, 3000000), "a guest's run is not written")
	h.dmgBoost = 5
	expect(not World.dpsLog(h, 5001, 1, false, 9000000), "an admin damage multiplier: not written")
	h.dmgBoost = nil
	h.god = true
	expect(not World.dpsLog(h, 5001, 1, false, 9000000), "invincibility: not written")
	h.god = nil
	expect(not World.dpsLog(h, 5001, 1, false, 0), "0 damage: not written")
	expect(not World.dpsLog(h, nil, 1, false, 100) and not World.dpsLog(nil, 5001, 1, false, 100), "no player / no hero: not written")
	eq(doc.rows[key].d, 2281936, "the row is still the real one")
	World.dpsLog(h, 5001, 1, false, 2000000)
	eq(docs[("dps_%d_mooni"):format(WEEK)].rows[key].d, 2281936, "a lower run keeps the better row")
	World.dpsLog(hero(3, "mooni", 160, 20, 10), 5002, 1, false, 3100000)
	World.dpsLog(hero(4, "riven", 150, 17, 5), 5003, 2, false, 2503492)
end

-- ---- (3) admin ----
do
	local OWNER = 10311679477
	local function person(uid, name)
		return { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	end
	local function enter(uid, name)
		local p = person(uid, name)
		handlers.Ready(p)
		local made = handlers.Chars(p, "create", name, "axion")
		handlers.Chars(p, "enter", made.id)
		return p
	end
	local pUser = enter(5101, "디피에스손님")
	local pAdmin = enter(OWNER, "디피에스주인")
	expect(handlers.Admin(pUser, "dps", 0, "mooni", 1) == nil, "a player who is not the admin gets no answer")
	local got = handlers.Admin(pAdmin, "dps", 0, "mooni", 1)
	expect(typeof(got) == "table" and got.ok == true and typeof(got.dps) == "table", "the admin gets the records: " .. tostring(got and got.msg))
	local d = got.dps
	eq(d.back, 0, "this week")
	eq(d.class, "mooni", "the class asked for")
	for _, id in CLASSES.order do
		expect(typeof(d.sum[id]) == "table" and typeof(d.sum[id].n) == "number", "numbers for " .. id)
	end
	eq(d.sum.mooni.n, 2, "mooni: two characters")
	eq(d.sum.mooni.top, 3100000, "mooni: top")
	eq(d.sum.mooni.avg, math.floor((2281936 + 3100000) / 2), "mooni: average")
	eq(d.sum.riven.n, 1, "riven: one")
	eq(d.sum.axion.n, 0, "axion: none")
	expect(#d.rows == 2 and d.rows[1].lv == 160 and d.rows[1].ws == 20 and d.rows[1].as == 40 and d.rows[2].d == 2281936, "the rows of the class, strongest power first")
	expect(string.find(got.msg, "3", 1, true) ~= nil, "the status line says how many records (3)")
	local other = handlers.Admin(pAdmin, "dps", 0, "없는직업", 1)
	eq(other.dps.class, CLASSES.order[1], "an unknown class = the first class")
	local lastWeek = handlers.Admin(pAdmin, "dps", 1, "mooni", 1)
	expect(lastWeek.ok and lastWeek.dps.back == 1 and lastWeek.dps.sum.mooni.n == 0 and #lastWeek.dps.rows == 0, "last week is another document (empty here)")
	readFails = true
	local bad = handlers.Admin(pAdmin, "dps", 0, "mooni", 1)
	expect(bad.ok == false and bad.dps == nil, "a failed read is said, not shown as 'no records'")
	readFails = false
	-- (2026-12-04 S614 - the user: "보스 dps 무슨 지난주랑 이번주밖에 못봐? 이거 수집해야하는 데이터라고 계속 모아야 밸런스패치를하지")
	--  any week back to the first one (Dps.FIRST), or all weeks merged (-1) - a character's rows of two weeks stay two rows
	expect(typeof(d.maxBack) == "number" and d.maxBack >= 1, "the reply says how far back the weeks go (at least last week)")
	table.clear(World.pastLogs)
	local k1, k9 = Rank.charKey(5001, 1), Rank.charKey(5009, 1)
	docs[("dps_%d_mooni"):format(WEEK - 1)] = { rows = {
		[k1] = { c = "mooni", lv = 140, pw = 1000, ws = 0, as = 0, aw = 0, d = 500000, t = 1 },
		[k9] = { c = "mooni", lv = 120, pw = 900, ws = 0, as = 0, aw = 0, d = 400000, t = 2 },
	} }
	local all = handlers.Admin(pAdmin, "dps", -1, "mooni", 1)
	expect(all.ok and all.dps.back == -1 and all.dps.maxBack == d.maxBack, "all weeks: back = -1")
	eq(all.dps.sum.mooni.n, 4, "all weeks: this week's two rows + last week's two")
	eq(all.dps.sum.mooni.top, 3100000, "all weeks: the top of every week")
	eq(all.dps.sum.riven.n, 1, "all weeks: riven's one row")
	expect(string.find(all.msg, "모든 주", 1, true) ~= nil and string.find(all.msg, "~", 1, true) ~= nil, "the status line says all weeks and the dates: " .. tostring(all.msg))
	local wk1 = handlers.Admin(pAdmin, "dps", 1, "mooni", 1)
	expect(wk1.dps.back == 1 and wk1.dps.sum.mooni.n == 2 and wk1.dps.sum.mooni.top == 500000, "last week alone: its two rows")
	expect(string.find(wk1.msg, "지난주 · ", 1, true) ~= nil, "the status line: " .. tostring(wk1.msg))
	docs[("dps_%d_mooni"):format(WEEK - 1)] = { rows = {} }
	eq(handlers.Admin(pAdmin, "dps", 1, "mooni", 1).dps.sum.mooni.n, 2, "a past week is read once per server (it does not change any more)")
	local far = handlers.Admin(pAdmin, "dps", 9999, "mooni", 1)
	expect(far.ok and far.dps.back == far.dps.maxBack, "a week before the first one = the first one")
	eq(handlers.Admin(pAdmin, "dps", -5, "mooni", 1).dps.back, 0, "a broken week = this week")
	local m = Dps.merge({ { week = 10, doc = { rows = { a = { d = 1, pw = 1 } } } }, { week = 11, doc = { rows = { a = { d = 2, pw = 1 }, b = { d = 3, pw = 1 } } } }, { week = 12, doc = "x" } })
	expect(m.rows["a@10"] ~= nil and m.rows["a@11"] ~= nil and m.rows["b@11"] ~= nil and Dps.summary(m).n == 3, "merge: every week's rows stay their own · a broken document is skipped")
end

-- (4) the admin window's "DPS" tab is built, pressed and measured with the other tabs in 30_lune_admin.luau (it needs that test's screen parts)
