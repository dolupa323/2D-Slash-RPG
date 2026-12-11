-- [lune] guild boss / guild ranking / guild skills / guild grades (2026-11-24 evening): sim/guildWar.luau + the whole server flow through the GuildWar remote.
--  The user's spec: a dummy-type guild boss (never dies, no patterns), each member enters (as often as wanted - S614 2026-12-04) and sets a DPS record (the week's best stays), the sum = the guild score,
--  a ranking over ALL guilds, reset every Thursday, last week's rank gives skill points (1st 40, 2nd 38, 3rd 36 ...), two skills of 20 points each
--  (damage +15%, crit chance +10% when maxed), members use them as a buff, the master makes grades with permissions (skill use / manage).
--   (1) sim: the week starts Thursday 00:00 KST - points by rank - enter again (record kept) - record only goes up - weekly roll - settle cuts spent points - skills - grades
--   (2) server: view - enter only from a town, again and again (a lower run keeps the best; another guild's record this week blocks) - the tree never falls - 60 s after the first hit the record is written and the player returns
--   (3) leaving early by another way / logging out inside still writes the record (sum / 60)
--   (4) two guilds on the board - next week 1st = 40 points, 2nd = 38 - skills up/down by master and managers only - buff strength = points / 20
--   (5) grades: add / rename / permissions / assign / delete - a grade without "skill" cannot use the buff - only the master edits grades
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local TICK = 1 / 20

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
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local GW = req("ReplicatedStorage/shared/lune/sim/guildWar")
local War = req("ServerScriptService/server/lune/modules/guildWar")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local D, W = GW.DATA, GW.WORDS

-- ---- (1) sim ----
do
	-- the week
	local t = GW.nextWeek(1795000000)
	eq(GW.weekOf(t), GW.weekOf(t - 1) + 1, "the week changes at nextWeek")
	eq(math.floor((t + GW.KST) / 86400) % 7, 0, "the new week starts on a Thursday (1970-01-01 was a Thursday)")
	eq((t + GW.KST) % 86400, 0, "... at 00:00 KST")
	eq(GW.weekOf(t + 7 * 86400 - 1), GW.weekOf(t), "a week is 7 days long")
	-- points
	eq(GW.points(1), 40, "1st = 40 points")
	eq(GW.points(2), 38, "2nd = 38")
	eq(GW.points(3), 36, "3rd = 36")
	eq(GW.points(20), 2, "20th = 2")
	eq(GW.points(21), 0, "21st = 0")
	eq(GW.points(0), 0, "no rank = 0")
	eq(GW.points("x"), 0, "nonsense = 0")
	eq(GW.MAX_POINTS, 40, "both skills maxed = 40 points")
	local dmgQ, critQ = D.skills[1], D.skills[2]
	expect(math.abs(dmgQ.max * dmgQ.per - 15) < 1e-9 and math.abs(critQ.max * critQ.per - 10) < 1e-9, "maxed: damage +15%, crit chance +10%")
	eq(COMBAT.buffs.g_dmg.fx.dmg, 0.15, "the damage buff at full strength")
	eq(COMBAT.buffs.g_crit.fx.crit, 10, "the crit buff at full strength")
	eq(COMBAT.buffs.g_dmg.dur, D.buff.dur, "the buff's length")
	-- enter / record
	local x, ok = GW.txEnter(nil, "a", "A", 100, 5)
	expect(ok and x.boss.s.a.d == 0, "entering writes an empty record")
	-- (2026-12-04 S614 - the user: "길드 수호목 입장 계속 들어갈수있어야한다고 점수갱신하는거라고") again the same week = allowed
	local same, ok2, why2 = GW.txEnter(x, "a", "A", 100, 6)
	expect(ok2 and why2 == nil and same == nil, "again the same week: allowed, nothing to write")
	local z0 = GW.txEnter(nil, "z", "Z", 100, 5)
	z0 = GW.txScore(z0, "z", 777, 100, 6)
	local zr, okZ = GW.txEnter(z0, "z", "Z2", 100, 7)
	expect(okZ and zr.boss.s.z.n == "Z2" and zr.boss.s.z.d == 777, "again with a new name: the name changes, the record stays")
	local x2, ok3, sum3 = GW.txScore(x, "a", 1234.9, 100, 7)
	expect(ok3 and x2.boss.s.a.d == 1234 and sum3 == 1234, "the record is written (whole number)")
	local x3 = GW.txScore(x2, "a", 500, 100, 8)
	eq(x3.boss.s.a.d, 1234, "a lower record does not replace it")
	local _, ok4 = GW.txScore(x2, "b", 500, 100, 8)
	expect(not ok4, "no record without entering")
	local x4 = GW.txEnter(x3, "b", "B", 100, 9)
	x4 = GW.txScore(x4, "b", 766, 100, 10)
	local total, n = GW.total(x4, 100)
	expect(total == 2000 and n == 2, "the guild score = the sum of the members' records")
	local e, mine = GW.mine(x4, "b", 100)
	expect(e and mine == 766, "my record")
	-- next week
	local x5, ok5 = GW.txEnter(x4, "a", "A", 101, 20)
	expect(ok5 and GW.total(x5, 101) == 0 and x5.last.wk == 100 and x5.last.total == 2000, "a new week starts empty and keeps last week's sum")
	expect(GW.total(x4, 101) == 0 and not GW.mine(x4, "a", 101), "last week's records do not count this week")
	-- settle + skills
	local s1, okS = GW.txSettle(x4, 101, 1)
	expect(okS and s1.sp.pts == 40 and s1.sp.rank == 1, "settle: 1st = 40 points")
	local _, okS2 = GW.txSettle(s1, 101, 5)
	expect(not okS2, "settle only once a week")
	local sk = s1
	for _ = 1, 20 do
		sk = GW.txSkill(sk, "dmg", 1, 101)
	end
	local _, okM, whyM = GW.txSkill(sk, "dmg", 1, 101)
	expect(not okM and whyM == "maxed", "a skill stops at 20")
	for _ = 1, 20 do
		sk = GW.txSkill(sk, "crit", 1, 101)
	end
	eq(GW.used(sk), 40, "all 40 points spent")
	local pw = GW.power(sk, 101)
	expect(pw.dmg.lv == 20 and math.abs(pw.dmg.p - 15) < 1e-9 and pw.crit.lv == 20 and math.abs(pw.crit.p - 10) < 1e-9, "full power = 15% / 10%")
	local p0 = GW.power(sk, 102)
	expect(p0.dmg.lv == 0 and p0.crit.lv == 0, "before this week's points are settled the skills give nothing")
	local s2 = GW.txSettle(sk, 102, 3)
	expect(s2.sp.pts == 36 and s2.sk.dmg == 20 and s2.sk.crit == 16, "fewer points next week: the later skill is cut first")
	local s3 = GW.txSettle(s2, 103, 0)
	expect(s3.sp.pts == 0 and s3.sk.dmg == 0 and s3.sk.crit == 0, "no rank = no points = skills back to 0")
	local _, okP, whyP = GW.txSkill(s3, "dmg", 1, 103)
	expect(not okP and whyP == "noPoint", "no points left")
	local _, okD = GW.txSkill(s3, "dmg", -1, 103)
	expect(not okD, "cannot go below 0")
	expect(not select(2, GW.txSkill(s1, "nope", 1, 101)) and not select(2, GW.txSkill(s1, "dmg", 2, 101)), "nonsense is refused")
	-- grades
	local g0 = GW.new()
	eq(#g0.grades, #D.grades.start, "the starting grades")
	expect(GW.gradeOf(g0, "master", "m").manage and GW.gradeOf(g0, "master", "m").skill, "the master has every right")
	expect(GW.gradeOf(g0, "officer", "o").base == "officer" and GW.canManage(g0, "officer", "o"), "an officer manages")
	expect(GW.gradeOf(g0, "member", "k").id == 2 and GW.canSkill(g0, "member", "k") and not GW.canManage(g0, "member", "k"), "a new member = the first member grade (skill yes, manage no)")
	local g1, okA = GW.txGradeAdd(g0, "정예")
	expect(okA and #g1.grades == 4 and g1.grades[4].base == "member" and g1.grades[4].skill == false, "a new grade starts with no rights")
	local newId = g1.grades[4].id
	expect(not select(2, GW.txGradeAdd(g1, "")) and not select(2, GW.txGradeAdd(g1, string.rep("가", D.grades.nameMax + 1))) and not select(2, GW.txGradeAdd(g1, 5)), "bad grade names are refused")
	local g2 = GW.txGradePerm(g1, newId, "skill")
	expect(g2.grades[4].skill == true and g1.grades[4].skill == false, "a permission toggles (the old table is untouched)")
	local g3 = GW.txAssign(g2, "k", newId, { k = true })
	expect(GW.gradeOf(g3, "member", "k").id == newId, "a member gets the grade")
	expect(not select(2, GW.txAssign(g2, "k", 1, { k = true })), "the officer grade cannot be handed out as a member grade")
	local _, okDel, whyDel = GW.txGradeDel(g3, newId, { k = true })
	expect(not okDel and whyDel == "gradeUsed", "a grade in use cannot be deleted")
	local g4, okDel2 = GW.txGradeDel(g3, newId, {})
	expect(okDel2 and #g4.grades == 3 and g4.mg.k == nil, "after the member left it can be deleted")
	expect(not select(2, GW.txGradeDel(g0, 1, {})), "the officer grade cannot be deleted")
	local g5 = GW.txGradeDel(g0, 3, {})
	local _, okKeep, whyKeep = GW.txGradeDel(g5, 2, {})
	expect(not okKeep and whyKeep == "gradeKeep", "one member grade must remain")
	local full = g0
	for i = 1, D.grades.max - #D.grades.start do
		full = GW.txGradeAdd(full, "직급" .. i)
	end
	local _, okF, whyF = GW.txGradeAdd(full, "하나더")
	expect(not okF and whyF == "gradeFull", "at most " .. D.grades.max .. " grades")
	local g6 = GW.txGradeName(g0, 3, "새내기")
	expect(g6.grades[3].name == "새내기", "rename")
	-- broken documents
	local c = GW.clean({ boss = "x", sk = { dmg = 999, crit = -5 }, grades = { { id = "a" } }, mg = 3, sp = { wk = 1, pts = 9999 } })
	expect(c.sk.dmg <= 20 and c.sk.crit >= 0 and #c.grades >= 2 and c.sp.pts <= 40, "a broken document is repaired, not trusted")
end

-- ---- (2) server ----
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "ct")
	local s = World.session(p)
	Hero.setLevel(s.hero, 150, Hero.jobAt(150))
	s.hero.money = 5000000
	return p, s
end
local pa, a = join(20401, "수호도끼", "axion")
local pb, b = join(20402, "수호무니", "mooni")
local pc, c = join(20403, "수호리븐", "riven")
local pd, d = join(20404, "길드없음", "reaper")
run(1)
local clerk = nil
for _, n in SCENES.scenes.ct.npcs do
	if n.id == "guildclerk" then
		clerk = n
	end
end
local function stand(p, s, x, y)
	s.trust, s.stale = true, nil
	handlers.Move(p, x, y, 1)
	s.hero.x, s.hero.y = x, y
end
local function atClerk(p, s)
	if s.scene ~= "ct" then
		World.jump(p, "ct")
	end
	stand(p, s, clerk.x - 20, clerk.y)
end
local function G(p, ...)
	-- 2026-11-25: 길드를 만들기 전에 「중복 확인」(그것을 통과한 이름만 만든다) — 확인이 막으면 그 대답을 돌려준다(이미 있는 이름 · 쓸 수 없는 이름)
	local action, name = ...
	if action == "create" and typeof(name) == "string" and name ~= "" then
		req("ServerScriptService/server/lune/modules/guild").noGap = true
		local ck = handlers.Guild(p, "check", name)
		if ck and not ck.ok then
			return ck
		end
	end
	return handlers.Guild(p, ...)
end
local function X(p, ...)
	return handlers.GuildWar(p, ...)
end
expect(handlers.GuildWar ~= nil, "the GuildWar remote is handled")
local now0 = 1795000000
local shift = 0
War.clock = function()
	return now0 + shift
end
atClerk(pa, a)
atClerk(pb, b)
atClerk(pc, c)
expect(G(pa, "create", "달빛단").ok, "guild 1")
expect(G(pa, "invite", pb.UserId).ok and G(pb, "accept").ok, "b joins guild 1")
expect(G(pc, "create", "별빛단").ok, "guild 2")
local keyA, keyB = Rank.charKey(pa.UserId, a.cid), Rank.charKey(pb.UserId, b.cid)

do
	local none = X(pd, "view")
	expect(none ~= nil and none.war == nil, "no guild = no board")
	local off = X(pd, "enter")
	expect(not off.ok and off.why == W.off and SCENES.base(d.scene) == "ct", "no guild = cannot enter")
	local v = X(pa, "view", true).war
	expect(v ~= nil and v.count == 2 and v.joined == 0 and v.total == 0 and not v.entered and v.isMaster and v.canManage and v.canSkill, "the master's board")
	eq(#v.rows, 2, "a row per member")
	eq(#v.grades, #D.grades.start, "the starting grades are shown")
	eq(v.pts, 0, "no points in the first week")
	local vb = X(pb, "view", true).war
	expect(not vb.isMaster and not vb.canManage and vb.canSkill and vb.role == "member", "a member's board")
	expect(X(pa, "nope") == nil, "an unknown action is ignored")
end

-- enter: only from a town
local function tree(s)
	local room = World.room(s.scene)
	for _, m in room.mobs do
		if m.kind == D.boss.id then
			return room, m
		end
	end
	return room, nil
end
do
	World.jump(pa, "hunt")
	local far = X(pa, "enter")
	expect(not far.ok and far.why == W.enterTown and a.scene == "hunt", "cannot enter from a hunting map")
	World.jump(pa, "ct")
	stand(pa, a, clerk.x - 40, clerk.y)
	local backX = a.hero.x
	table.clear(sent)
	local go = X(pa, "enter")
	expect(go.ok and go.why == W.entered, "entered: " .. tostring(go.why))
	eq(SCENES.base(a.scene), D.boss.scene, "the player is in the guardian's room")
	expect(a.scene ~= D.boss.scene, "... a room of their own")
	expect(go.war.entered and go.war.joined == 1 and go.war.mine == 0, "the board says: entered, no record yet")
	local room, mob = tree(a)
	expect(mob ~= nil, "the guardian tree stands in the room")
	expect(room.scene.gboss == true and room.scene.dojo == true, "the room measures (gboss) and nothing dies (dojo)")
	local again = X(pa, "enter")
	expect(not again.ok, "cannot enter again from inside")
	run(2)
	expect(room.gb ~= nil and room.gb.on == false and room.gb.sum == 0, "the clock waits for the first hit")
	-- 600,000 damage in the first 30 seconds
	for _ = 1, 60 do
		room:damageMob(mob, 10000, mob.x - 20, a.hero.id)
		run(0.5)
	end
	expect(mob.hp == mob.maxHp and mob.state ~= "dead" and mob.state ~= "gone", "the tree never falls")
	eq(room.gb.sum, 600000, "the room sums the damage")
	eq(SCENES.base(a.scene), D.boss.scene, "still inside at 30 s")
	run(D.boss.time - 30 + 1)
	eq(a.scene, "ct", "after " .. D.boss.time .. " s the player is back where they entered")
	expect(math.abs(a.hero.x - backX) < 40, "... at the same spot")
	local v = X(pa, "view", true).war
	eq(v.mine, 10000, "record = 600,000 / 60 s")
	eq(v.total, 10000, "the guild score")
	expect(v.rows[1].key == keyA and v.rows[1].done and v.rows[1].d == 10000 and not v.rows[2].done, "the member list shows who entered and their score")
	local noted = false
	for _, m in sent do
		if m.name == "ItemDone" and m.player == pa and typeof(m.args[1]) == "table" and typeof(m.args[1].why) == "string" and string.find(m.args[1].why, "10,000", 1, true) ~= nil and m.args[1].action == "gboss" then
			noted = true
		end
	end
	expect(noted, "the player is told the record (the big end-of-run notice: ItemDone action gboss)")
	-- (2026-12-04 S614) enter again the same week: a lower run keeps the week's best
	table.clear(sent)
	local twice = X(pa, "enter")
	expect(twice.ok and twice.why == W.entered, "enter again the same week: " .. tostring(twice.why))
	local room2, mob2 = tree(a)
	expect(mob2 ~= nil, "... a new room with the tree")
	room2:damageMob(mob2, 60000, mob2.x - 20, a.hero.id)
	run(D.boss.time + 2)
	eq(a.scene, "ct", "back after the second run")
	local v2 = X(pa, "view", true).war
	expect(v2.mine == 10000 and v2.total == 10000 and v2.joined == 1, "a lower run (1,000) keeps the best record (10,000) - still one member counted")
	local kept = false
	for _, m in sent do
		local why = m.name == "ItemDone" and m.player == pa and typeof(m.args[1]) == "table" and m.args[1].why
		if typeof(why) == "string" and string.find(why, "1,000", 1, true) and string.find(why, "10,000", 1, true) then
			kept = true
		end
	end
	expect(kept, "the end notice says this run (1,000) and the best that stays (10,000)")
end

-- (3) leaving early by another way still writes the record
do
	stand(pb, b, clerk.x - 30, clerk.y)
	expect(X(pb, "enter").ok, "b enters")
	local room, mob = tree(b)
	for _ = 1, 10 do
		room:damageMob(mob, 30000, mob.x - 20, b.hero.id)
		run(0.5)
	end
	World.jump(pb, "ct")
	run(0.2)
	local v = X(pb, "view", true).war
	eq(v.mine, 5000, "left after 5 s: record = 300,000 / 60")
	eq(v.total, 15000, "the guild score = 10,000 + 5,000")
	eq(v.joined, 2, "both entered")
	-- guild 2 (c alone): a smaller score
	stand(pc, c, clerk.x - 30, clerk.y)
	expect(X(pc, "enter").ok, "c (guild 2) enters")
	local room2, mob2 = tree(c)
	room2:damageMob(mob2, 120000, mob2.x - 20, c.hero.id)
	run(D.boss.time + 2)
	eq(c.scene, "ct", "c is back")
	eq(X(pc, "view", true).war.total, 2000, "guild 2's score")
end

-- the ranking board: every guild, best first
do
	local r = X(pa, "rank")
	expect(r.ok and r.board ~= nil and #r.board.rows == 2, "two guilds on the board")
	expect(r.board.rows[1].name == "달빛단" and r.board.rows[1].score == 15000 and r.board.rows[1].pts == 40 and r.board.rows[1].mine == true, "1st: guild 1 (40 points next week)")
	expect(r.board.rows[2].name == "별빛단" and r.board.rows[2].score == 2000 and r.board.rows[2].pts == 38 and not r.board.rows[2].mine, "2nd: guild 2 (38 points)")
	-- (2026-12-11 S722) a guild whose document can't be read (disbanded / a failed read) keeps its place: the next guild shows the rank and points
	--  it is really paid (settle counts the board's rows the same way). Before, the board renumbered: guild 2 showed "1st · 40" but was paid as 2nd (38)
	do
		local GuildMod = req("ServerScriptService/server/lune/modules/guild")
		local fetch0 = GuildMod.raw.fetch
		local gone = a.hero.guild
		GuildMod.raw.fetch = function(gid, ...)
			if gid == gone then
				return true, nil
			end
			return fetch0(gid, ...)
		end
		local r2 = X(pd, "rank")
		GuildMod.raw.fetch = fetch0
		expect(r2.board ~= nil and #r2.board.rows == 1 and r2.board.rows[1].name == "별빛단" and r2.board.rows[1].r == 2 and r2.board.rows[1].pts == 38, "guild 1 missing: guild 2 still shows 2nd · 38 points (what settle pays)")
	end
	-- the town's ranking stones (hall of fame) get the same ranking: boards.guild from the Rank remote (2026-11-24 night)
	local stones = handlers.Rank(pd)
	expect(stones ~= nil and typeof(stones.guild) == "table" and #stones.guild == 2, "the Rank remote carries the guild board")
	expect(stones.guild[1].name == "달빛단" and stones.guild[1].score == 15000 and stones.guild[2].name == "별빛단" and stones.guild[2].score == 2000, "guild board rows: name and score, best first")
	expect(typeof(stones.play) == "table" and typeof(stones.level) == "table", "... next to the play-time and level boards")
	local rd = X(pd, "rank")
	expect(rd ~= nil and rd.board ~= nil and #rd.board.rows == 2 and rd.war == nil, "a player without a guild can read the board")
	local last = X(pa, "rank", "last")
	expect(last.board.last == true and #last.board.rows == 0, "last week's board is empty in the first week")
	-- no points yet, no skills
	local up = X(pa, "skill", "dmg", 1)
	expect(not up.ok and up.why == W.noPoint, "no points this week")
	local use = X(pa, "use")
	expect(not use.ok and use.why == W.useZero, "nothing to use yet")
end

-- (4) next Thursday: points by last week's rank
do
	shift = 7 * 86400
	run(D.rank.refresh + 1)
	local v = X(pa, "view", true).war
	expect(v.pts == 40 and v.rank == 1, "guild 1 was 1st: 40 points (" .. tostring(v.pts) .. ")")
	expect(v.total == 0 and v.joined == 0 and not v.entered and v.mine == 0, "the new week starts empty")
	local vc = X(pc, "view", true).war
	expect(vc.pts == 38 and vc.rank == 2, "guild 2 was 2nd: 38 points (" .. tostring(vc.pts) .. ")")
	local last = X(pa, "rank", "last")
	expect(#last.board.rows == 2 and last.board.rows[1].name == "달빛단", "last week's board is kept")
	expect(#X(pa, "rank").board.rows == 0, "this week's board is empty")
	local fall = War.rankRows(10)
	expect(#fall == 2 and fall[1].name == "달빛단", "the town stone shows last week's ranking while this week has no record yet")
	-- a member cannot spend points
	local no = X(pb, "skill", "dmg", 1)
	expect(not no.ok and no.why == W.noManage, "a member cannot spend the points")
	for _ = 1, 20 do
		expect(X(pa, "skill", "dmg", 1).ok, "the master spends a point")
		run(0.4)
	end
	local maxed = X(pa, "skill", "dmg", 1)
	expect(not maxed.ok and maxed.why == W.maxed, "20 is the top")
	for _ = 1, 20 do
		X(pa, "skill", "crit", 1)
		run(0.4)
	end
	local full = X(pa, "view", true).war
	expect(full.used == 40 and full.sk.dmg == 20 and full.sk.crit == 20 and math.abs(full.power.dmg.p - 15) < 1e-9 and math.abs(full.power.crit.p - 10) < 1e-9, "all 40 points: +15% / +10%")
	-- use
	Buffs.init(a.hero)
	local base, baseCrit = Buffs.dmg(a.hero), Buffs.crit(a.hero)
	local use = X(pa, "use")
	expect(use.ok and use.why == W.used, "the master uses the guild skills")
	expect(a.hero.buffs.g_dmg ~= nil and a.hero.buffs.g_crit ~= nil, "two buffs are on")
	expect(math.abs(a.hero.buffs.g_dmg.t - D.buff.dur) < 5 and a.hero.buffs.g_dmg.pow == 1, "30 minutes at full strength")
	expect(math.abs(Buffs.dmg(a.hero) / base - 1.15) < 1e-6, "damage x1.15")
	expect(math.abs(Buffs.crit(a.hero) - baseCrit - 10) < 1e-6, "crit chance +10")
	expect(X(pb, "use").ok and b.hero.buffs.g_dmg ~= nil, "a member (grade with skill use) uses them too")
	expect(d.hero.buffs == nil or d.hero.buffs.g_dmg == nil, "a player without a guild has no guild buff")
	-- guild 2: 38 points → 20 + 18
	for _ = 1, 20 do
		X(pc, "skill", "dmg", 1)
		run(0.4)
	end
	for _ = 1, 20 do
		X(pc, "skill", "crit", 1)
		run(0.4)
	end
	local v2 = X(pc, "view", true).war
	expect(v2.sk.dmg == 20 and v2.sk.crit == 18 and v2.used == 38, "guild 2 can only spend 38")
	expect(X(pc, "use").ok and math.abs(c.hero.buffs.g_crit.pow - 0.9) < 1e-9, "its crit buff is 18/20 strong")
	-- take a point back and move it
	expect(X(pc, "skill", "dmg", -1).ok and X(pc, "skill", "crit", 1).ok, "points can be moved")
	local v3 = X(pc, "view", true).war
	expect(v3.sk.dmg == 19 and v3.sk.crit == 19, "19 / 19")
end

-- (5) grades and permissions
do
	run(1)
	local nb = X(pb, "gradeAdd", "정예")
	expect(not nb.ok and nb.why == W.gradeMaster, "only the master makes grades")
	local add = X(pa, "gradeAdd", "정예")
	expect(add.ok and #add.war.grades == 4, "the master adds a grade")
	local id = add.war.grades[4].id
	run(0.5)
	expect(not X(pa, "gradeAdd", "").ok, "an empty name is refused")
	-- turn skill use off for the plain member grade → b cannot use
	run(0.5)
	local off = X(pa, "gradePerm", 2, "skill")
	expect(off.ok and off.war.grades[2].skill == false, "skill use off for the member grade")
	run(0.5)
	local nu = X(pb, "use")
	expect(not nu.ok and nu.why == W.useNo, "that grade cannot use the guild skills")
	-- give b the new grade, allow skill there
	run(0.5)
	expect(X(pa, "gradePerm", id, "skill").ok, "skill use on for the new grade")
	run(0.5)
	local asg = X(pa, "assign", keyB, id)
	expect(asg.ok, "the master gives b the grade")
	local rowB = nil
	for _, r in asg.war.rows do
		if r.key == keyB then
			rowB = r
		end
	end
	expect(rowB ~= nil and rowB.grade == id and rowB.gname == "정예", "the member list shows the new grade")
	run(0.5)
	expect(X(pb, "use").ok, "now b can use the guild skills")
	run(0.5)
	expect(not X(pb, "assign", keyB, 2).ok, "b (no manage right) cannot change grades")
	run(0.5)
	local del = X(pa, "gradeDel", id)
	expect(not del.ok and del.why == W.gradeUsed, "a grade in use is not deleted")
	run(0.5)
	expect(X(pa, "gradeName", id, "선봉").ok, "rename")
	run(0.5)
	-- manage right: b can then spend points and hand out grades, but not edit grades
	expect(X(pa, "gradePerm", id, "manage").ok, "manage on for b's grade")
	run(0.5)
	local vb = X(pb, "view", true).war
	expect(vb.canManage and not vb.isMaster, "b now manages")
	expect(X(pb, "skill", "dmg", -1).ok, "a manager moves skill points")
	run(0.5)
	expect(not X(pb, "gradePerm", id, "skill").ok, "... but only the master edits grades")
	run(0.5)
	expect(not X(pa, "assign", keyA, id).ok, "the master's own grade is fixed")
	run(0.5)
	expect(X(pa, "assign", keyB, 2).ok and X(pa, "gradeDel", id).ok, "moved back and deleted")
	-- an officer gets the officer grade
	run(0.5)
	expect(G(pa, "role", keyB, "officer").ok, "b becomes an officer")
	run(0.5)
	local vo = X(pb, "view", true).war
	expect(vo.canManage and vo.canSkill and vo.role == "officer", "an officer has the officer grade's rights")
end

-- (6) one entry per character per week, even after changing guilds (the week is written on the character)
do
	run(1)
	stand(pc, c, clerk.x - 30, clerk.y)
	local go = X(pc, "enter")
	expect(go.ok, "c enters with guild 2 this week: " .. tostring(go.why))
	local room, mob = tree(c)
	room:damageMob(mob, 60000, mob.x - 20, c.hero.id)
	run(D.boss.time + 2)
	eq(c.scene, "ct", "c is back")
	expect(c.hero.gbw == GW.weekOf(now0 + shift), "the week is written on the character")
	expect(Hero.unpack(c.hero.id, Hero.pack(c.hero)).gbw == c.hero.gbw, "... and saved with it")
	expect(c.hero.gbg ~= nil and Hero.unpack(c.hero.id, Hero.pack(c.hero)).gbg == c.hero.gbg, "the guild of that record is saved too (gbg)")
	-- (S614) again with the same guild: a better run raises the record
	run(1)
	stand(pc, c, clerk.x - 30, clerk.y)
	expect(X(pc, "enter").ok, "c enters again with guild 2")
	local room3, mob3 = tree(c)
	room3:damageMob(mob3, 120000, mob3.x - 20, c.hero.id)
	run(D.boss.time + 2)
	eq(X(pc, "view", true).war.mine, 2000, "a better run (2,000) replaces the record (1,000)")
	local left = G(pc, "leave")
	expect(left.ok and c.hero.guild == nil, "c leaves (guild 2 is disbanded): " .. tostring(left.why))
	run(1)
	atClerk(pa, a)
	atClerk(pc, c)
	c.hero.gout = nil -- (the 24-hour wait before joining again is tested in 207 - here only the guild boss rule matters)
	local inv = G(pa, "invite", pc.UserId)
	expect(inv.ok, "a invites c: " .. tostring(inv.why))
	expect(G(pc, "accept").ok and c.hero.guild == a.hero.guild, "c joins guild 1")
	local v = X(pc, "view", true).war
	expect(v ~= nil and v.blocked == true and not v.entered and v.count == 3, "guild 1's board tells c: recorded for another guild this week")
	local again = X(pc, "enter")
	expect(not again.ok and again.why == W.enterDone and c.scene == "ct", "c cannot enter again for the new guild in the same week")
end

-- (3b) logging out inside the room still writes the record
do
	run(1)
	stand(pb, b, clerk.x - 30, clerk.y)
	local go = X(pb, "enter")
	expect(go.ok, "b enters this week: " .. tostring(go.why))
	local room, mob = tree(b)
	room:damageMob(mob, 60000, mob.x - 20, b.hero.id)
	run(1)
	World.removePlayer(pb)
	run(1)
	local v = X(pa, "view", true).war
	local rowB = nil
	for _, r in v.rows do
		if r.key == keyB then
			rowB = r
		end
	end
	expect(rowB ~= nil and rowB.done and rowB.d == 1000, "logged out inside: record = 60,000 / 60 (" .. tostring(rowB and rowB.d) .. ")")
	eq(v.total, 1000, "... and it counts for the guild")
end
-- (7) the time limit has a safety net (2026-11-24 night - the user: "길드보스 그냥 들어가서 무한으로 패는거면 무슨 기준으로 랭킹을 상정한다는거야 1분이나 이렇게 시간제한을 걸어야"):
--  even if the room's own clock never reports the end, the server sends the player back time + wait + 10 s after entering and writes the record
do
	run(1)
	atClerk(pa, a)
	local go = X(pa, "enter")
	expect(go.ok, "a enters this week: " .. tostring(go.why))
	local room, mob = tree(a)
	room:damageMob(mob, 120000, mob.x - 20, a.hero.id)
	run(0.5)
	room.gb.done = true -- (pretend the room clock is stuck: World.gbossStep never finishes it)
	run(D.boss.time + 5)
	eq(SCENES.base(a.scene), D.boss.scene, "with a stuck room clock the player is still inside after the normal time")
	table.clear(sent)
	run(D.boss.wait + 8)
	eq(a.scene, "ct", "the safety net sends the player back " .. (D.boss.time + D.boss.wait + 10) .. " s after entering")
	local v = X(pa, "view", true).war
	eq(v.mine, 2000, "... and the record is written (120,000 / 60)")
	local told = false
	for _, m in sent do
		if m.name == "ItemDone" and m.player == pa and typeof(m.args[1]) == "table" and m.args[1].action == "gboss" then
			told = true
		end
	end
	expect(told, "... and the player is told")
	-- the normal way still ends at exactly the limit: the room clock stops counting hits after time seconds
	expect(D.boss.time == 60 and D.boss.tries == 0, "the limit is 60 seconds, entries are not limited (S614: tries 0)")
end
-- (8) 2026-12-08 the user: "일부직업 길드보스에서 타이밍맞춰서 각성기 두번돌린다 그리고 무니버프받고 들어가고 … 길드보스는 완전히 본인의 Dps를 증명하는장소여야해
--  버그나, 외부버프가 적용되면안되는거야 자기가쓰는버프만 적용되야해":
--   the awakening is once per entry (it was a 60 s cooldown inside a 60 s window = twice) · buffs someone else cast are taken off on entering (and if one gets in anyway) ·
--   the player's own buffs stay · the winter event's boss damage bonus (an event-wide bonus, not a buff) still counts against the guardian tree
--   (2026-12-08 the user, angry, after I had taken it off: "이벤트 전체버프는 적용이되야지 그건 버프가아니라 개념이다른거잖아")
do
	local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
	local aw = Awaken.idOf("axion")
	expect(aw ~= nil, "axion has an awakening")
	local own, other = nil, nil
	for id, def in Buffs.data do
		if def.who == "axion" and own == nil and not Buffs.hooks[id] then
			own = id
		end
		if def.who == "mooni" and def.fx.dmg and other == nil then
			other = id
		end
	end
	expect(own ~= nil and other ~= nil, "an axion buff and a Mooni damage buff to try with")
	run(1)
	atClerk(pa, a)
	a.hero.skills[aw] = 1
	a.hero.cds[aw], a.hero.awakeLock = nil, nil
	Buffs.give(a.hero, other, 1, a.hero.x, a.hero.y, b.hero.id) -- Mooni (b) put her buff on a
	Buffs.give(a.hero, own, 1, a.hero.x, a.hero.y) -- a cast their own
	expect(a.hero.buffs[other].by == b.hero.id and a.hero.buffs[own].by == nil, "the buffs remember who cast them")
	local go = X(pa, "enter")
	expect(go.ok, "a enters again: " .. tostring(go.why))
	expect(a.hero.buffs[other] == nil, "entering the guardian's room takes off the buff Mooni cast")
	expect(Buffs.has(a.hero, own), "... the player's own buff stays")
	local room, mob = tree(a)
	-- a buff from someone else that gets in by any way is taken off on the next step
	Buffs.give(a.hero, other, 1, a.hero.x, a.hero.y, b.hero.id)
	run(0.1)
	expect(a.hero.buffs[other] == nil, "a buff from someone else inside the room is taken off at once")
	-- the winter event's boss damage bonus
	a.hero.wnBoss = nil
	local plain = room:bossMul(a.hero, mob)
	a.hero.wnBoss = 1.5
	expect(math.abs(room:bossMul(a.hero, mob) - plain * 1.5) < 1e-9, "the winter event's boss damage +50% counts against the guardian tree too (an event bonus, not a buff)")
	local field = World.room("hunt")
	local fake = { def = { boss = true } }
	a.hero.wnBoss = nil
	local fieldPlain = field:bossMul(a.hero, fake)
	a.hero.wnBoss = 1.5
	expect(math.abs(field:bossMul(a.hero, fake) - fieldPlain * 1.5) < 1e-9, "... and against a real boss")
	a.hero.wnBoss = nil
	-- the awakening: once per entry
	stand(pa, a, mob.x - 30, mob.y)
	handlers.Skill(pa, aw, 1, a.hero.x, a.hero.y, 1)
	expect(room.awakeUsed ~= nil and room.awakeUsed[a.hero.id] == true, "the first awakening in the room is taken")
	expect((a.hero.cds[aw] or 0) > World.now + 1000 and a.hero.awakeLock == room, "... and locks the awakening for this run")
	run(4)
	a.hero.cds[aw] = 0 -- (as if the old 60 s cooldown had run out near the end of the 60 s window)
	handlers.Skill(pa, aw, 1, a.hero.x, a.hero.y, 1)
	eq(a.hero.cds[aw], 0, "a second awakening in the same run is refused")
	expect(a.hero.awakeLock == room, "... still locked while inside")
	for _ = 1, 100 do
		if a.scene == "ct" then
			break
		end
		run(1)
	end
	eq(a.scene, "ct", "the run ends")
	run(1.1)
	expect(a.hero.awakeLock == nil and (a.hero.cds[aw] or 0) <= World.now + 60, "after the run the lock is gone (60 s cooldown)")
	local again = X(pa, "enter")
	expect(again.ok, "enter again")
	local room3 = tree(a)
	a.hero.cds[aw] = 0
	expect(Awaken.can(room3, a.hero), "a new entry = a new room = the awakening once again")
	run(D.boss.time + D.boss.wait + 12)
	eq(a.scene, "ct", "back after the third run")
end
War.clock = os.time
