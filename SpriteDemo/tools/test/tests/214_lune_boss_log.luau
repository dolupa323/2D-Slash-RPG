-- [lune] raid boss records as a balance gauge (2026-11-29).
--  The user: "보스에서 찍히는 dps도 수집해야하고 우리가 밸런스패치할수있는 근거자료를 계속수집해야해 다른 상용rpg처럼"
--   (1) sim/bossLog.luau: a character's row of a cleared fight (spec + DPS on the boss + party · seconds · deaths · practice) · one class document (best row per character,
--       skill damage always adds) · skill shares · the run document (tries · clears · time-outs · given up · times · deaths · party sizes · classes)
--   (2) the room counts damage per skill (sim/room.luau Room:skillHit · sim/caster.luau → room.noteSkill → sim/weekly.luau Weekly.note) and when the fight started (wk.hit0)
--   (3) server: a real weekly boss fight (handlers.Week · handlers.Skill) writes the class document and the run document on clear · a time-out · an emptied room = given up ·
--       an admin damage multiplier in the room = nothing written
--   (4) admin: the "boss" command returns the run numbers, five classes and one class's rows + skill shares - only for the admin
--  (the admin window's 「보스 DPS」 tab is built and pressed with the other tabs in 30_lune_admin.luau)
local TICK = 1 / 20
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
local Boss = req("ReplicatedStorage/shared/lune/sim/bossLog")
local Dps = req("ReplicatedStorage/shared/lune/sim/dpsLog")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end

-- ---- (1) sim ----
do
	eq(Boss.docName(2900, "lavagiant", "hard", "riven"), "bdps_2900_lavagiant_hard_riven", "class document name")
	eq(Boss.runName(2900, "lavagiant", "hard"), "brun_2900_lavagiant_hard", "run document name")
	expect(#Boss.docName(99999, "sluicekeeper", "normal", "salamander") <= 50, "the longest name fits a DataStore key (50)")
	eq(Boss.secs({ t = 130, hit0 = 10 }), 120, "fight seconds = from the first hit")
	eq(Boss.secs({ t = 130 }), 0, "nobody hit = 0")
	local h = Hero.new(1, "riven")
	Hero.setLevel(h, 150, Hero.jobAt(150))
	Hero.recalc(h)
	local st = { dmg = 360000000, gim = 5, deaths = 2 }
	local row = Boss.row(h, 50000, true, st, 120, 3, false, 1800000000)
	expect(row ~= nil, "a cleared fight makes a row")
	eq(row.d, 3000000, "damage per second on the boss = damage / fight seconds")
	expect(row.c == "riven" and row.lv == 150 and row.pw == 50000 and row.aw == 1, "spec: class · level · power · awakening (sim/dpsLog.luau Dps.row)")
	expect(row.n == 3 and row.s == 120 and row.dt == 2 and row.p == nil, "party size · seconds · deaths · not practice")
	eq(Boss.row(h, 1, false, st, 120, 9, true, 1).n, Boss.PARTY, "party size capped at four")
	eq(Boss.row(h, 1, false, st, 120, 1, true, 1).p, 1, "practice = 1")
	expect(Boss.row(h, 1, false, st, Boss.MIN_SECS - 0.5, 1, false, 1) == nil, "a fight shorter than MIN_SECS is not a record")
	expect(Boss.row(h, 1, false, { dmg = 0, deaths = 0 }, 60, 1, false, 1) == nil, "no damage = no record")
	-- the class document
	local doc = Boss.put(nil, { { key = "c1_1", row = row, sk = { rv_a = 300, etc = 100 } } })
	expect(doc ~= nil and doc.rows.c1_1.d == 3000000 and doc.sk.rv_a == 300 and doc.sk.etc == 100, "first fight: row + skill damage")
	local low = Boss.row(h, 50000, true, { dmg = 1200, deaths = 0 }, 60, 1, false, 2)
	local d2 = Boss.put(doc, { { key = "c1_1", row = low, sk = { rv_a = 50, rv_b = 10 } } })
	expect(d2 ~= nil and d2.rows.c1_1.d == 3000000, "a lower fight keeps the better row")
	expect(d2.sk.rv_a == 350 and d2.sk.rv_b == 10 and d2.sk.etc == 100, "... but its skill damage still adds")
	expect(doc.sk.rv_a == 300, "(the old document is not touched - UpdateAsync may call again)")
	expect(Boss.put(d2, { { key = "c1_1", row = low } }) == nil, "nothing new = nothing to write")
	local full = { rows = {} }
	for i = 1, Boss.CAP do
		full.rows["k" .. i] = { c = "riven", lv = 1, pw = 1, ws = 0, as = 0, aw = 0, d = 1, t = 1 }
	end
	expect(Boss.put(full, { { key = "new", row = row } }) == nil, "a full document takes no new character")
	local many = {}
	for i = 1, Boss.SKILLS + 6 do
		many["s" .. i] = i
	end
	local trimmed = Boss.put(nil, { { key = "x", row = row, sk = many } })
	local n = 0
	for id in trimmed.sk do
		n += 1
		expect(tonumber(string.sub(id, 2)) > 6, "the biggest skill sums are kept " .. id)
	end
	eq(n, Boss.SKILLS, "skill sums kept: SKILLS")
	-- shares
	local sh = Boss.shares(d2)
	expect(#sh == 3 and sh[1][1] == "rv_a" and math.abs(sh[1][2] - 350 / 460) < 1e-9, "shares, biggest first")
	eq(#Boss.shares(d2, 1), 1, "top k")
	eq(#Boss.shares(nil), 0, "no document = no shares")
	-- the run document
	local r = Boss.run(nil, { kind = "clear", secs = 300, deaths = 3, classes = { "riven", "mooni", "riven" }, practice = false })
	r = Boss.run(r, { kind = "clear", secs = 200.7, deaths = 1, classes = { "axion" }, practice = true })
	r = Boss.run(r, { kind = "fail" })
	r = Boss.run(r, { kind = "quit" })
	expect(Boss.run(r, { kind = "what" }) == nil, "an unknown end is not written")
	local v = Boss.runView(r)
	expect(v.tries == 4 and v.clears == 2 and v.fails == 1 and v.quits == 1 and v.practice == 1, "tries · clears · time-outs · given up · practice clears")
	eq(v.rate, 0.5, "clear rate")
	eq(v.avg, 250, "average clear seconds")
	eq(v.best, 200, "fastest clear")
	eq(v.deaths, 2, "deaths per clear")
	eq(v.party, 2, "average party (3 + 1) / 2")
	expect(v.np[1] == 1 and v.np[3] == 1 and v.np[2] == 0 and v.np[4] == 0, "party sizes of clears")
	expect(v.cc.riven == 2 and v.cc.mooni == 1 and v.cc.axion == 1, "characters per class in clears")
	local none = Boss.runView(nil)
	expect(none.tries == 0 and none.rate == 0 and none.avg == 0 and none.np[1] == 0, "no document = zeros")
	eq(Boss.clock(372), "6:12", "clock m:ss")
	eq(Boss.clock(5), "0:05", "clock under a minute")
	-- Dps.page takes a page size (the guild boss tab keeps Dps.PER)
	local pg = { rows = {} }
	for i = 1, 20 do
		pg.rows["k" .. i] = { c = "riven", lv = 1, pw = i, ws = 0, as = 0, aw = 0, d = i, t = i }
	end
	local rows7, pages7 = Dps.page(pg, 1, Boss.PER)
	expect(#rows7 == Boss.PER and pages7 == math.ceil(20 / Boss.PER), "pages of Boss.PER rows")
	local rows8 = Dps.page(pg, 1)
	eq(#rows8, Dps.PER, "without a size = Dps.PER (guild boss tab unchanged)")
	-- the room notes the skill and the first hit
	local room = {}
	local B = Weekly.boss("shadowarcher")
	Weekly.start(room, "normal", B)
	room.weekly.t = 7
	room.noteSkill = "rv_a"
	Weekly.note(room, 1, { kind = B.id }, 100)
	room.noteSkill = nil
	room.weekly.t = 9
	Weekly.note(room, 1, { kind = B.id }, 40)
	Weekly.note(room, 1, { kind = "arrowpost" }, 999)
	local s1 = Weekly.statOf(room, 1)
	expect(s1.dmg == 140 and s1.sk.rv_a == 100 and s1.sk.etc == 40 and s1.sk.arrowpost == nil, "damage per skill on the boss only · without a skill = etc")
	eq(room.weekly.hit0, 7, "the first hit's time")
end

-- ---- (2)(3) server: a real fight ----
local B = Weekly.boss("shadowarcher")
local uid = 21400
local function join(class: string, level: number)
	uid += 1
	local name = "보록" .. uid
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, class)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	Hero.setLevel(s.hero, level, Hero.jobAt(level))
	Hero.maxSkills(s.hero)
	Hero.recalc(s.hero)
	s.hero.quests[B.quest] = { done = true, c = {} }
	s.hero.hp = s.hero.maxHp
	World.jump(p, B.door.scene)
	s.trust, s.stale = true, nil
	s.hero.x = B.door.x
	return p, s
end
local function bossOf(key)
	for _, m in World.room(key).bosses do
		if m.kind == B.id then
			return m
		end
	end
	return nil
end
local function enter(p, s, mode, practice)
	World.jump(p, B.door.scene)
	s.trust, s.stale = true, nil
	s.hero.x = B.door.x
	s.hero.hp, s.hero.alive = s.hero.maxHp, true
	local r = handlers.Week(p, "enter", B.id, mode, false, practice)
	expect(r and r.ok, "into the boss room: " .. tostring(r and r.why))
	run(0.5)
	local room = World.room(s.scene)
	local m = bossOf(s.scene)
	m.hp, m.maxHp = 1e12, 1e12 -- (stays up while the skills are measured)
	return room, m
end
local function cast(p, s, m, id)
	s.trust, s.stale = true, nil
	s.hero.x, s.hero.y, s.hero.dir = m.x - 14, m.y, 1
	s.hero.alive, s.hero.hp = true, s.hero.maxHp
	if s.hero.mp then
		s.hero.mp = s.hero.maxMp or s.hero.mp
	end
	table.clear(s.hero.cds or {})
	handlers.Skill(p, id, 1, s.hero.x, s.hero.y, 1)
end
-- a riven's 1st-tier boss skill (sim/room.luau Room:skillHit) and the highest tier's boss skill (sim/caster.luau)
local function bossSkill(tier)
	for _, sk in CLASSES.classes.riven.tiers[tier].skills do
		if sk.type == "boss" then
			return sk.id
		end
	end
	return nil
end
local first, high = bossSkill(1), bossSkill(4)
expect(first ~= nil and high ~= nil and COMBAT.cast[high] ~= nil, ("riven boss skills: tier 1 %s · tier 4 %s"):format(tostring(first), tostring(high)))

local WEEK = nil
local p, s = join("riven", 150)
do
	local room, m = enter(p, s, "normal", false)
	local wk = room.weekly
	for _ = 1, 4 do
		cast(p, s, m, first)
		run(1)
		cast(p, s, m, high)
		run(1.5)
	end
	local st = wk.stats[tostring(s.hero.id)]
	expect(st ~= nil and st.dmg > 0, "the room counted the hero's damage on the boss")
	local sum = 0
	for _, d in (st and st.sk) or {} do
		sum += d
	end
	eq(sum, st and st.dmg, "the skill damage adds up to the damage on the boss")
	expect(st and st.sk and (st.sk[first] or 0) > 0, ("tier-1 skill counted under its own id (%s): %s"):format(first, tostring(st and st.sk and st.sk[first])))
	expect(st and st.sk and (st.sk[high] or 0) > 0, ("tier-4 skill counted under its own id (%s): %s"):format(high, tostring(st and st.sk and st.sk[high])))
	expect(room.noteSkill == nil, "the room's skill note is cleared after the hits")
	expect(wk.hit0 ~= nil and wk.hit0 < wk.t, "the fight's start is known")
	local secs = Boss.secs(wk)
	local dmg = st.dmg
	-- the boss falls
	m.hp = 1
	room:strike(s.hero, m, 10, m.x, {}, { hits = {}, kills = {} })
	expect(wk.state == "clear", "cleared")
	run(0.2)
	expect(wk.logged == true, "the fight is logged once")
	for name in docs do
		WEEK = tonumber(string.match(name, "^brun_(%d+)_shadowarcher_normal$")) or WEEK
	end
	expect(WEEK ~= nil, "the run document is named brun_<week>_<boss>_<mode>")
	WEEK = WEEK or 0
	local doc = docs[Boss.docName(WEEK, B.id, "normal", "riven")]
	local key = Rank.charKey(p.UserId, s.cid)
	local row = doc and doc.rows[key]
	expect(row ~= nil, "the class document has the character's row")
	if row then
		expect(row.c == "riven" and row.lv == 150 and row.pw == Hero.power(s.hero) and row.n == 1 and row.dt == 0 and row.p == nil, "row: spec · party 1 · no deaths · not practice")
		expect(math.abs(row.s - math.floor(secs)) <= 1, ("row: fight seconds %d (room %.1f)"):format(row.s, secs))
		-- (the world logs the fight at its next tick after the blow: the clock may be up to one more step on - DPS between dmg / (secs + 0.3) and dmg / secs)
		expect(row.d >= math.floor((dmg + 1) / (secs + 0.3)) and row.d <= dmg / secs + 1, ("row: DPS = damage on the boss / seconds (%d vs %.0f)"):format(row.d, dmg / secs))
	end
	expect(doc and (doc.sk[first] or 0) > 0 and (doc.sk[high] or 0) > 0 and (doc.sk.etc or 0) > 0, "the class document sums the skills (the last blow had no skill = etc)")
	local rv = Boss.runView(docs[Boss.runName(WEEK, B.id, "normal")])
	expect(rv.tries == 1 and rv.clears == 1 and rv.np[1] == 1 and rv.cc.riven == 1 and rv.practice == 0, "run: one try, one clear, solo, a riven")
	expect(math.abs(rv.best - math.floor(secs)) <= 1, "run: the clear time")
	run(Weekly.DATA.box.after + 1) -- (to the reward room - nothing more is written)
	eq(Boss.runView(docs[Boss.runName(WEEK, B.id, "normal")]).tries, 1, "nothing written twice")
end

-- a time-out (hard practice - this week's clear is done) · an emptied room (practice) · an admin damage multiplier (practice)
do
	local room, m = enter(p, s, "hard", true)
	cast(p, s, m, first)
	run(0.5)
	-- (2026-11-29) a fall in the fight is written under what knocked the hero down: the boss body in its current pattern
	m.pat = 1
	s.hero.invuln = 0 -- (the short guard after entering the room)
	room:hurtHero({}, s.hero, m, 1, true) -- (kill = true - the gimmick insta-kill path)
	expect(not s.hero.alive, "the hero fell")
	local patId = m.def.story.patterns[1].id
	eq(room.weekly.dp and room.weekly.dp[patId], 1, "the fall is counted under the boss's pattern " .. tostring(patId))
	s.hero.alive, s.hero.hp = true, s.hero.maxHp
	room.weekly.time = room.weekly.t + 0.5
	run(1)
	expect(room.weekly.state == "fail", "timed out")
	local rv = Boss.runView(docs[Boss.runName(WEEK, B.id, "hard")])
	expect(rv.tries == 1 and rv.fails == 1 and rv.clears == 0, "run (hard): one try, one time-out (practice rooms count too)")
	expect(rv.dp[1] and rv.dp[1][1] == patId and rv.dp[1][2] == 1, "run (hard): the deaths per pattern are written with the time-out")
	expect(docs[Boss.docName(WEEK, B.id, "hard", "riven")] == nil, "a time-out writes no class row")
	run(Weekly.DATA.failBack + 1)

	local proom, pm = enter(p, s, "normal", true)
	expect(proom.weekly.practice == true, "a practice room")
	cast(p, s, pm, first)
	run(0.5)
	World.jump(p, B.door.scene) -- (leaves while fighting - the room empties)
	run(1)
	local rv2 = Boss.runView(docs[Boss.runName(WEEK, B.id, "normal")])
	expect(rv2.tries == 2 and rv2.quits == 1 and rv2.clears == 1, "run (normal): the emptied room is a try that was given up")

	local aroom, am = enter(p, s, "normal", true)
	s.hero.dmgBoost = 5
	run(0.2)
	s.hero.dmgBoost = nil
	cast(p, s, am, first)
	run(6)
	am.hp = 1
	aroom:strike(s.hero, am, 10, am.x, {}, { hits = {}, kills = {} })
	run(0.2)
	expect(aroom.weekly.state == "clear" and aroom.weekly.taint == true, "cleared with an admin damage multiplier seen in the room")
	local rv3 = Boss.runView(docs[Boss.runName(WEEK, B.id, "normal")])
	expect(rv3.tries == 2 and rv3.practice == 0, "that fight is not written (its clock is not real)")
	run(Weekly.PRACTICE.back + 1)
end

-- ---- (4) admin ----
do
	local OWNER = 10311679477
	local function person(id, name)
		return { UserId = id, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	end
	local pUser = person(21490, "보스기록손님")
	handlers.Ready(pUser)
	handlers.Chars(pUser, "enter", handlers.Chars(pUser, "create", "보스기록손님", "axion").id)
	local pAdmin = person(OWNER, "보스기록주인")
	handlers.Ready(pAdmin)
	handlers.Chars(pAdmin, "enter", handlers.Chars(pAdmin, "create", "보스기록주인", "axion").id)
	expect(handlers.Admin(pUser, "boss", 0, "shadowarcher|normal|", 1) == nil, "a player who is not the admin gets no answer")
	local got = handlers.Admin(pAdmin, "boss", 0, "shadowarcher|normal|", 1)
	expect(typeof(got) == "table" and got.ok == true and typeof(got.boss) == "table", "the admin gets the boss records: " .. tostring(got and got.msg))
	local b = got.boss
	expect(b.back == 0 and b.boss == "shadowarcher" and b.mode == "normal" and b.class == nil, "summary of this week · that boss · that mode")
	expect(b.run.tries == 2 and b.run.clears == 1, "the run numbers")
	for _, id in CLASSES.order do
		expect(typeof(b.sum[id]) == "table" and typeof(b.sum[id].n) == "number", "numbers for " .. id)
	end
	eq(b.sum.riven.n, 1, "riven: one character")
	expect(typeof(b.top.riven) == "table" and typeof(b.top.riven[1]) == "string" and b.top.riven[2] > 0, "riven: the biggest skill and its share")
	expect(b.top.axion == nil, "axion: no skill")
	local one = handlers.Admin(pAdmin, "boss", 0, "shadowarcher|normal|riven", 1)
	expect(one.ok and one.boss.class == "riven" and #one.boss.rows == 1 and #one.boss.sk >= 3, "one class: its rows and skill shares")
	local hard = handlers.Admin(pAdmin, "boss", 0, "shadowarcher|hard|riven", 1)
	expect(hard.ok and hard.boss.run.fails == 1 and #hard.boss.rows == 0, "hard: a time-out, no rows")
	local junk = handlers.Admin(pAdmin, "boss", 0, "없는보스|이상|직업", 1)
	expect(junk.ok and junk.boss.boss == Weekly.DATA.bosses[1].id and junk.boss.mode == Weekly.MODES[1] and junk.boss.class == nil, "unknown boss / mode / class = the first boss · normal · summary")
	local last = handlers.Admin(pAdmin, "boss", 1, "shadowarcher|normal|", 1)
	expect(last.ok and last.boss.back == 1 and last.boss.run.tries == 0, "last week is another document (empty here)")
	readFails = true
	local bad = handlers.Admin(pAdmin, "boss", 0, "shadowarcher|normal|", 1)
	expect(bad.ok == false and bad.boss == nil, "a failed read is said, not shown as 'no records'")
	readFails = false
	-- (2026-12-04 S614) any week back to the first one, or all weeks merged (-1): run numbers add · the fastest clear is the smallest · rows stay per week · skill damage adds
	expect(typeof(b.maxBack) == "number" and b.maxBack >= 1, "the reply says how far back the weeks go")
	table.clear(World.pastLogs)
	docs[Boss.runName(WEEK - 1, "shadowarcher", "normal")] = { tr = 3, cl = 2, cs = 400, best = 1, dt = 4, fl = 1, np = { ["2"] = 2 }, cc = { riven = 2, mooni = 2 }, dp = { zzfar = 50 } }
	docs[Boss.docName(WEEK - 1, "shadowarcher", "normal", "riven")] = { rows = { [Rank.charKey(9, 1)] = { c = "riven", lv = 100, pw = 10, ws = 0, as = 0, aw = 0, d = 5, t = 1 } }, sk = { zzskill = 1e12 } }
	local all = handlers.Admin(pAdmin, "boss", -1, "shadowarcher|normal|riven", 1)
	expect(all.ok and all.boss.back == -1, "all weeks: back = -1 · " .. tostring(all.msg))
	eq(all.boss.run.tries, b.run.tries + 3, "all weeks: tries add")
	eq(all.boss.run.clears, b.run.clears + 2, "all weeks: clears add")
	eq(all.boss.run.best, 1, "all weeks: the fastest clear of any week")
	expect(all.boss.run.dp[1] and all.boss.run.dp[1][1] == "zzfar", "all weeks: deaths per pattern add (last week's pattern is the most)")
	eq(all.boss.sum.riven.n, 2, "all weeks: this week's riven row + last week's")
	expect(all.boss.sk[1] and all.boss.sk[1][1] == "zzskill", "all weeks: skill damage adds up (last week's huge skill is the biggest share)")
	expect(string.find(all.msg, "모든 주", 1, true) ~= nil, "the status line says all weeks: " .. tostring(all.msg))
	local m = Boss.mergeRuns({ { tr = 1, best = 90 }, { tr = 2, best = 60, dp = { a = 1 } }, "x" })
	expect(m.tr == 3 and m.best == 60 and m.dp.a == 1, "mergeRuns: counts add · smallest best · broken document skipped")
end

-- ---- (5) summons are booked under their own skill (2026-12-02 user "소환수 딜비중도 낮은거같고" - before this, every summon hit was "etc" = 「그 밖」 in the admin tab) ----
do
	local rp, rs = join("reaper", 150)
	local room, m = enter(rp, rs, "normal", true)
	local SUMS = { "rp_form", "rp_wisp2", "rp_ghost", "rp_ghost2" }
	for _, id in SUMS do
		cast(rp, rs, m, id)
		run(0.2)
	end
	run(8)
	local st = room.weekly.stats[tostring(rs.hero.id)]
	local got = 0
	for _, id in SUMS do
		if st and st.sk and (st.sk[id] or 0) > 0 then
			got += 1
		end
	end
	expect(got >= 3, ("summon damage on the boss is under the summon's skill id (%d of 4 summons hit in 8 s): %s"):format(got, tostring(st and st.sk and st.sk.etc)))
	expect(st == nil or (st.sk.etc or 0) == 0, "no summon damage left in 「그 밖」")
	expect(room.noteSkill == nil, "the room's skill note is cleared after the summon hits")
end
