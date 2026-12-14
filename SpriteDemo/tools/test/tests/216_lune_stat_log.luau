-- [lune] more balance evidence (2026-11-29) - the user: "밸런스 근거 수집좋다"
--   (1) sim/statLog.luau: level bands · adding buffers into the week documents (act · lvt) · the admin views · the level clock
--   (2) server: a character counts once a week (World.activeOf - h.actWk saved) · a single level-up records its play seconds (World.statLevel via Analytics.levelHook) ·
--       the buffer is written once a minute (World.statFlush) · the admin "stat" command · guests are not counted
--   (3) deaths per boss pattern: Room.causeOf · Weekly.noteDeath · sim/bossLog.luau run dp / runView dp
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
	censusAdd = function() return true end,
	logAdd = function(name, put)
		local new = put(docs[name])
		if new ~= nil then
			docs[name] = new
		end
		return true
	end,
	logGet = function(name)
		if readFails then
			return nil
		end
		return docs[name] or {}
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Stat = req("ReplicatedStorage/shared/lune/sim/statLog")
local Boss = req("ReplicatedStorage/shared/lune/sim/bossLog")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
World.start()

-- ---- (1) sim ----
do
	eq(Stat.band(1), 1, "Lv.1 = band 1")
	eq(Stat.band(29), 1, "Lv.29 = band 1")
	eq(Stat.band(30), 2, "Lv.30 (2nd job) = band 2")
	eq(Stat.band(100), 4, "Lv.100 (4th job) = band 4")
	eq(Stat.band(150), 5, "Lv.150 = band 5")
	eq(Stat.band(200), 6, "Lv.200 = band 6")
	eq(Stat.band(999), #Stat.BANDS, "beyond = the last band")
	local covered = 0
	for i, b in Stat.BANDS do
		expect(b[1] <= b[2] and (i == 1 or b[1] == Stat.BANDS[i - 1][2] + 1), "bands follow each other " .. i)
		covered += b[2] - b[1] + 1
	end
	eq(covered, 200, "the bands cover Lv.1 ~ 200")
	-- act
	local buf = {}
	Stat.bufAct(buf, "riven", 35)
	Stat.bufAct(buf, "riven", 40)
	Stat.bufAct(buf, "mooni", 150)
	local doc = Stat.addAct(nil, buf)
	expect(doc.riven["2"] == 2 and doc.mooni["5"] == 1, "act: per class and band")
	local doc2 = Stat.addAct(doc, { riven = { [2] = 1 } })
	expect(doc2.riven["2"] == 3 and doc.riven["2"] == 2, "act: adds (the old document is not touched)")
	expect(Stat.addAct(doc2, {}) == nil, "act: nothing to add = nil")
	local av = Stat.actView(doc2, CLASSES.order)
	expect(av.riven.cells[2] == 3 and av.riven.total == 3 and av.mooni.total == 1 and av.axion.total == 0, "act view: cells and totals")
	-- lvt
	local lb = {}
	Stat.bufLvt(lb, "axion", 120, 600)
	Stat.bufLvt(lb, "axion", 121, 900)
	Stat.bufLvt(lb, "axion", 20, 60)
	local ld = Stat.addLvt(nil, lb)
	expect(ld.axion["120"][1] == 1 and ld.axion["120"][2] == 600 and ld.axion["121"][2] == 900, "lvt: per class and level { n, s }")
	ld = Stat.addLvt(ld, { axion = { [120] = { 1, 300 } } })
	expect(ld.axion["120"][1] == 2 and ld.axion["120"][2] == 900, "lvt: adds")
	local lv = Stat.lvtView(ld, CLASSES.order)
	local c4 = lv.axion.cells[Stat.band(120)]
	expect(c4.n == 3 and math.abs(c4.min - (900 + 900) / 3 / 60) < 1e-9, "lvt view: average minutes per level in the band (n = 3)")
	expect(lv.axion.cells[1].n == 1 and lv.axion.cells[1].min == 1, "lvt view: band 1 = 1 minute")
	expect(lv.axion.total.n == 4 and math.abs(lv.axion.total.min - 1860 / 4 / 60) < 1e-9, "lvt view: the total")
	expect(lv.riven.cells[1].min == nil and lv.riven.total.n == 0, "lvt view: no level-ups = no number")
	eq(Stat.minText(nil), "-", "no number = -")
	eq(Stat.minText(12.34), "12.3", "under 100 minutes: one decimal")
	eq(Stat.minText(1234.6), "1235", "100 minutes and more: whole")
	-- the clock
	local l, s, lvL, lvAt = Stat.levelUp(nil, nil, 5000, 40, 41)
	expect(l == nil and lvL == 41 and lvAt == 5000, "first level-up after the build: only starts the clock")
	l, s, lvL, lvAt = Stat.levelUp(41, 5000, 5600, 41, 42)
	expect(l == 41 and s == 600 and lvL == 42 and lvAt == 5600, "next single level-up: Lv.41 took 600 s")
	l, s = Stat.levelUp(42, 5600, 5700, 42, 45)
	expect(l == nil, "several levels at once: not recorded (the clock restarts)")
	l = Stat.levelUp(30, 5600, 5700, 42, 43)
	expect(l == nil, "a clock from another level: not recorded")
end

-- ---- (3) deaths per pattern (sim) ----
do
	local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
	local lava = COMBAT.mobs.lavagiant
	local p1 = lava.story.patterns[1]
	eq(Room.causeOf({ boss = true, def = lava, pat = 1 }), p1.id, "the boss body during a pattern = that pattern")
	eq(Room.causeOf({ boss = true, def = lava, pat = 0 }), "boss", "the boss body between patterns = boss")
	eq(Room.causeOf({ boss = true, def = lava, pat = 1 }, "quake"), "quake", "a hazard left by a pattern names it")
	eq(Room.causeOf({ gimAdd = "magmanode", kind = "magmanode" }), "gim:magmanode", "a gimmick add")
	eq(Room.causeOf({ kind = "imp" }), "add:imp", "a summoned add")
	local room = {}
	Weekly.start(room, "normal", Weekly.boss("lavagiant"))
	Weekly.noteDeath(room, p1.id)
	Weekly.noteDeath(room, p1.id)
	Weekly.noteDeath(room, "boss")
	expect(room.weekly.dp[p1.id] == 2 and room.weekly.dp.boss == 1, "deaths are counted per cause during the fight")
	Weekly.cleared(room)
	Weekly.noteDeath(room, "boss")
	eq(room.weekly.dp.boss, 1, "not after the fight")
	local r = Boss.run(nil, { kind = "fail", dp = room.weekly.dp })
	r = Boss.run(r, { kind = "clear", secs = 100, classes = { "riven" }, dp = { boss = 4, quake = 1 } })
	local v = Boss.runView(r)
	expect(v.dp[1][1] == "boss" and v.dp[1][2] == 5 and v.dp[2][1] == p1.id and v.dp[2][2] == 2, "run document: deaths per cause summed over every fight, most first")
	local many = {}
	for i = 1, Boss.CAUSES + 5 do
		many["c" .. i] = i
	end
	local capped = Boss.runView(Boss.run(nil, { kind = "quit", dp = many }))
	eq(#capped.dp, Boss.CAUSES, "causes kept: the biggest CAUSES")
end

-- ---- (2) server ----
local uid = 21600
local function join(class: string, level: number)
	uid += 1
	local name = "근거" .. uid
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, class)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	Hero.setLevel(s.hero, level, Hero.jobAt(level))
	return p, s
end
do
	World.statFlush() -- (start from an empty buffer)
	table.clear(docs)
	local p, s = join("riven", 40)
	-- (entering the world already counted it - at Lv.1, its level when first seen this week; the test clock is not the modules' clock, so the week is read back)
	local WEEK = s.hero.actWk
	expect(typeof(WEEK) == "number", "entering marks the character for this week")
	World.activeOf(s)
	World.activeOf(s)
	eq(s.hero.actWk, WEEK, "still the same week")
	World.statFlush()
	local name = nil
	for n in docs do
		name = string.match(n, "^act_%d+$") and n or name
	end
	expect(name ~= nil, "the week's act document is written")
	local doc = docs[name or ""] or {}
	eq(doc.riven and doc.riven[tostring(Stat.band(1))], 1, "counted once this week, in the band of its level when first seen (entering + two more calls)")
	expect(doc.riven[tostring(Stat.band(40))] == nil, "a later level does not count it again")
	expect(Hero.pack(s.hero).actWk == WEEK and Hero.unpack(uid, Hero.pack(s.hero)).actWk == WEEK, "the week is saved")
	-- a guest is not counted
	s.guest = true
	s.hero.actWk = nil
	World.activeOf(s)
	expect(s.hero.actWk == nil, "a guest is not counted")
	s.guest = nil
	-- (S760 2026-12-14 - the official site's 「직업별 인원」) cur_<week>: the same characters at their CURRENT level band
	do
		local cn = nil
		World.curOf(s) -- entering counted it at Lv.1 (written by the flush above) · it is Lv.40 now → moves
		eq(s.hero.curWk, WEEK, "cur: marked for this week")
		eq(s.hero.curB, Stat.band(40), "cur: its band now")
		World.statFlush()
		for n in docs do
			cn = string.match(n, "^cur_%d+$") and n or cn
		end
		expect(cn == Stat.curName(WEEK), "cur: the week's cur document is written · " .. tostring(cn))
		local cd = docs[cn or ""] or {}
		eq(cd.riven and cd.riven[tostring(Stat.band(40))], 1, "cur: counted in its current band")
		eq((cd.riven and cd.riven[tostring(Stat.band(1))]) or 0, 0, "cur: not left in the band it had when it entered")
		expect(typeof(cd.since) == "number", "cur: since = when the document was first written")
		local since = cd.since
		World.curOf(s)
		World.curOf(s)
		expect(Stat.empty(World.statBuf.cur), "cur: same band again = nothing to add")
		Hero.setLevel(s.hero, 160, Hero.jobAt(160))
		World.curOf(s)
		World.statFlush()
		cd = docs[cn or ""] or {}
		eq(cd.riven[tostring(Stat.band(40))], 0, "cur: a level-up into another band takes it out of the old band")
		eq(cd.riven[tostring(Stat.band(160))], 1, "cur: … and puts it in the new one")
		eq(cd.since, since, "cur: since stays")
		local back = Hero.unpack(uid, Hero.pack(s.hero))
		expect(back.curWk == WEEK and back.curB == Stat.band(160), "cur: the week and band are saved")
		-- a new week: only +1 in the band (no -1 from last week's band)
		s.hero.curWk = WEEK - 1
		World.curOf(s)
		local wb = World.statBuf.cur[WEEK]
		expect(wb and wb.riven and wb.riven[Stat.band(160)] == 1 and wb.riven[Stat.band(40)] == nil, "cur: first seen in a week = +1 only")
		World.statFlush()
		-- a guest is not counted
		s.guest = true
		s.hero.curWk = nil
		World.curOf(s)
		expect(s.hero.curWk == nil and Stat.empty(World.statBuf.cur), "cur: a guest is not counted")
		s.guest = nil
		-- the sim side
		local d1 = Stat.addCur(nil, { riven = { [3] = 1 } }, 5000)
		expect(d1.since == 5000 and d1.riven["3"] == 1, "addCur: a new document gets since")
		local d2 = Stat.addCur(d1, { riven = { [3] = -2, [4] = 1 } }, 9000)
		expect(d2.since == 5000 and d2.riven["3"] == 0 and d2.riven["4"] == 1 and d1.riven["3"] == 1, "addCur: never below 0 · since kept · old document untouched")
		expect(Stat.addCur(d2, { riven = { [3] = 0 } }, 9000) == nil, "addCur: nothing to add = nil")
		local saved = Hero.unpack(uid, (function()
			local pk = Hero.pack(s.hero)
			pk.curB = nil
			return pk
		end)())
		expect(saved.curWk == nil, "cur: a save without the band is counted again (week dropped)")
		Hero.setLevel(s.hero, 40, Hero.jobAt(40))
		s.hero.curWk, s.hero.curB = WEEK, Stat.band(40)
	end
	-- (S762 — the official site session's review) the save made when leaving holds what was counted just before it
	--  (it used to be counted after the save → not saved → counted again on the next visit: old band short by one · new band one too many)
	do
		local Account = req("ReplicatedStorage/shared/lune/sim/account")
		local p2, s2 = join("axion", 40) -- entering counted it at Lv.1
		local cid = s2.cid
		World.statFlush()
		local cn = Stat.curName(WEEK)
		local before = docs[cn] and docs[cn].axion and docs[cn].axion[tostring(Stat.band(1))] or 0
		Hero.setLevel(s2.hero, 70, Hero.jobAt(70))
		World.removePlayer(p2) -- the last save (no save in between)
		local acct = Account.unpack(disk[p2.UserId])
		local c = acct and Account.find(acct, cid)
		local hd = c and c.hero
		expect(hd ~= nil and hd.curWk == WEEK and hd.curB == Stat.band(70), "leaving: the last save holds the band counted just before it · " .. tostring(hd and hd.curB))
		expect(hd ~= nil and hd.actWk == WEEK, "leaving: the last save holds the week counted")
		World.statFlush(true) -- (wait = written before it returns — World.stop uses this)
		local cd = docs[cn] or {}
		eq(cd.axion and cd.axion[tostring(Stat.band(70))], 1, "leaving: counted once in the new band")
		eq(cd.axion and cd.axion[tostring(Stat.band(1))], before - 1, "leaving: taken out of the band it entered with")
		-- back in the same week: nothing moves again
		handlers.Ready(p2)
		handlers.Chars(p2, "enter", cid)
		World.wake(p2)
		local s3 = World.session(p2)
		expect(s3 and s3.hero and s3.hero.curB == Stat.band(70) and s3.hero.actWk == WEEK, "back the same week: the saved week and band come back")
		World.statFlush(true)
		cd = docs[cn] or {}
		eq(cd.axion[tostring(Stat.band(70))], 1, "back the same week: not counted again")
		eq(Stat.empty(World.statBuf.act) and Stat.empty(World.statBuf.cur), true, "back the same week: nothing waiting to be written")
		World.removePlayer(p2)
		World.statFlush(true)
	end
	-- the buffers are kept per week (the week it was counted in — not the week when written)
	do
		s.hero.actWk = WEEK - 3
		World.activeOf(s)
		expect(World.statBuf.act[WEEK] ~= nil and World.statBuf.act[WEEK - 3] == nil, "act: buffered under the week it was counted in")
		World.statFlush(true)
		expect(docs[Stat.actName(WEEK)] ~= nil, "act: written to that week's document")
	end
	-- the level clock through the real level-up path (Analytics.watch → Analytics.levelHook)
	local Analytics = req("ServerScriptService/server/lune/modules/analytics")
	expect(type(Analytics.levelHook) == "function", "world hooks into the analytics level-up")
	s.hero.played = 1000
	World.statLevel(s, 40, 41)
	expect(s.hero.lvL == 41 and s.hero.lvAt == 1000, "first level-up starts the clock")
	s.hero.played = 1450
	World.statLevel(s, 41, 42)
	World.statFlush()
	local lname = nil
	for n in docs do
		lname = string.match(n, "^lvt_%d+$") and n or lname
	end
	local ld = docs[lname or ""] or {}
	expect(ld.riven and ld.riven["41"] and ld.riven["41"][1] == 1 and ld.riven["41"][2] == 450, "Lv.41 → 42 took 450 play seconds (written by the flush)")
	local back = Hero.unpack(uid, Hero.pack(s.hero))
	expect(back.lvL == 42 and back.lvAt == 1450, "the clock is saved")
	-- the admin command
	local OWNER = 10311679477
	local pa = { UserId = OWNER, Name = "근거주인", DisplayName = "근거주인", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(pa)
	handlers.Chars(pa, "enter", handlers.Chars(pa, "create", "근거주인", "axion").id)
	expect(handlers.Admin(p, "stat", 0, "act") == nil, "a player who is not the admin gets no answer")
	local got = handlers.Admin(pa, "stat", 0, "act")
	expect(got and got.ok and got.stat.view == "act" and got.stat.rows.riven.cells[Stat.band(1)] == 1, "admin: this week's active characters")
	local got2 = handlers.Admin(pa, "stat", 0, "lvt")
	expect(got2 and got2.ok and got2.stat.view == "lvt" and got2.stat.rows.riven.total.n == 1 and math.abs(got2.stat.rows.riven.total.min - 7.5) < 1e-9, "admin: level time (450 s = 7.5 min)")
	local last = handlers.Admin(pa, "stat", 1, "act")
	expect(last and last.ok and last.stat.back == 1 and last.stat.rows.riven.total == 0, "admin: last week is another document")
	readFails = true
	local bad = handlers.Admin(pa, "stat", 0, "lvt")
	expect(bad and bad.ok == false, "a failed read is said")
	readFails = false
	-- (2026-12-04 S614) any week back to the first one, or all weeks merged (-1): characters per band add (character-weeks) · level-ups and their seconds add
	expect(typeof(got.stat.maxBack) == "number" and got.stat.maxBack >= 1, "the reply says how far back the weeks go")
	table.clear(World.pastLogs)
	docs[Stat.actName(WEEK - 1)] = { riven = { [tostring(Stat.band(1))] = 4 } }
	docs[Stat.lvtName(WEEK - 1)] = { riven = { ["42"] = { 1, 1050 } } }
	local all = handlers.Admin(pa, "stat", -1, "act")
	expect(all and all.ok and all.stat.back == -1 and all.stat.rows.riven.cells[Stat.band(1)] == 5, "all weeks: this week's 1 + last week's 4 · " .. tostring(all and all.msg))
	local allT = handlers.Admin(pa, "stat", -1, "lvt")
	expect(allT and allT.ok and allT.stat.rows.riven.total.n == 2 and math.abs(allT.stat.rows.riven.total.min - (450 + 1050) / 2 / 60) < 1e-9, "all weeks: level time = all seconds / all level-ups")
	local wk1 = handlers.Admin(pa, "stat", 1, "act")
	expect(wk1 and wk1.ok and wk1.stat.rows.riven.total == 4, "last week alone")
	local m = Stat.merge("act", { { a = { ["1"] = 2 } }, { a = { ["1"] = 3, ["2"] = 1 } }, "x" })
	expect(m.a["1"] == 5 and m.a["2"] == 1, "merge: bands add · broken document skipped")
end
