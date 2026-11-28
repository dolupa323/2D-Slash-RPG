-- [lune] guild: 24 hours before joining again after leaving or being kicked (2026-11-24 night).
--  The user: "길드 추방당하거나 길드 탈퇴하면 24시간 뒤에 길드가입할수있게".
--   (1) leaving writes the time on the character (hero.gout) - the guild window is told how long is left - the character cannot be invited and is not listed
--   (2) an invitation that is already pending cannot be accepted during the wait (the reason says how long is left)
--   (3) creating a NEW guild is not blocked (my decision) - leaving it starts the wait again
--   (4) after 24 hours the character can be invited and joins
--   (5) being kicked starts the wait too - also when the kick happened on another server / while offline (the time comes from the guild's log, not from when it was noticed)
--   (6) the time is saved with the character
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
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
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Sim = req("ReplicatedStorage/shared/lune/sim/guild")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local GuildServer = req("ServerScriptService/server/lune/modules/guild")
local RULE, WHY = Sim.RULE, Sim.DATA.why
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
local pa, a = join(20701, "하루장", "axion")
local pb, b = join(20702, "하루원", "mooni")
local pc, c = join(20703, "하루셋", "riven")
run(1)
local clerk = nil
for _, n in SCENES.scenes.ct.npcs do
	if n.id == "guildclerk" then
		clerk = n
	end
end
local function atClerk(p, s)
	if s.scene ~= "ct" then
		World.jump(p, "ct")
	end
	s.trust, s.stale = true, nil
	handlers.Move(p, clerk.x - 20, clerk.y, 1)
	s.hero.x, s.hero.y = clerk.x - 20, clerk.y
end
-- the game modules run on the test clock (a bare os.time() in a test is the real one): read "now" back from the module itself
local function mnow()
	return 4e9 + RULE.rejoin - GuildServer.rejoinLeft({ gout = 4e9 })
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
local function listed(view, uid)
	for _, o in view.who or {} do
		if o.id == uid then
			return true
		end
	end
	return false
end
atClerk(pa, a)
atClerk(pb, b)
atClerk(pc, c)
eq(RULE.rejoin, 86400, "the wait is 24 hours")
expect(G(pa, "create", "하루길드").ok, "guild made")
local gid = a.hero.guild
local keyA, keyB, keyC = Rank.charKey(pa.UserId, a.cid), Rank.charKey(pb.UserId, b.cid), Rank.charKey(pc.UserId, c.cid)
eq(GuildServer.rejoinLeft(b.hero), 0, "a character that never left a guild does not wait")
expect(listed(G(pa, "view").view, pb.UserId), "b is listed as someone who can be invited")
expect(G(pa, "invite", pb.UserId).ok and G(pb, "accept").ok and b.hero.guild == gid, "b joins")

-- (1) leaving
do
	local t0 = mnow()
	local left = G(pb, "leave")
	expect(left.ok and b.hero.guild == nil, "b leaves")
	expect(typeof(b.hero.gout) == "number" and math.abs(b.hero.gout - t0) <= 2, "the time of leaving is written on the character")
	expect(left.view.rejoin ~= nil and left.view.rejoin > RULE.rejoin - 10 and left.view.rejoin <= RULE.rejoin, "the window is told how long is left (" .. tostring(left.view.rejoin) .. ")")
	run(RULE.again + 1)
	local inv = G(pa, "invite", pb.UserId)
	expect(not inv.ok and inv.why == WHY.rejoinOther, "b cannot be invited: " .. tostring(inv.why))
	expect(not listed(G(pa, "view").view, pb.UserId), "b is not listed during the wait")
	expect(listed(G(pa, "view").view, pc.UserId), "c (never in a guild) is still listed")
end

-- (2) a pending invitation cannot be accepted during the wait
do
	expect(G(pa, "invite", pc.UserId).ok, "c is invited")
	c.hero.gout = mnow() - 3600 -- (as if c had left another guild an hour ago)
	local acc = G(pc, "accept")
	expect(not acc.ok and c.hero.guild == nil, "c cannot accept during the wait")
	local want = (string.gsub(string.gsub(WHY.rejoin, "{a}", "23"), "{b}", "0"))
	eq(acc.why, want, "the reason says how long is left (23 hours 0 minutes)")
	expect(not G(pc, "accept").ok, "the invitation is gone")
	c.hero.gout = nil
end

-- (3) a new guild can be made during the wait; leaving it starts the wait again
do
	local made = G(pb, "create", "하루새길드")
	expect(made.ok and b.hero.guild ~= nil and b.hero.guild ~= gid, "b makes a guild of their own during the wait: " .. tostring(made.why))
	advance(3600)
	local t1 = mnow()
	expect(G(pb, "leave").ok and b.hero.guild == nil, "b leaves it (alone = disbanded)")
	expect(math.abs(b.hero.gout - t1) <= 2, "the wait starts again from now")
end

-- (4) after 24 hours
do
	advance(RULE.rejoin - 60)
	run(1)
	expect(GuildServer.rejoinLeft(b.hero) > 0 and not G(pa, "invite", pb.UserId).ok, "a minute before the end: still waiting")
	advance(120)
	run(1)
	eq(GuildServer.rejoinLeft(b.hero), 0, "24 hours later the wait is over")
	eq(G(pb, "view").view.rejoin, 0, "the window is told")
	expect(G(pa, "invite", pb.UserId).ok and G(pb, "accept").ok and b.hero.guild == gid, "b is invited and joins again")
end

-- (5) kicked
do
	local t2 = mnow()
	expect(G(pa, "kick", keyB).ok and b.hero.guild == nil, "a kicks b")
	expect(math.abs(b.hero.gout - t2) <= 2, "being kicked starts the wait")
	run(RULE.again + 1)
	expect(not G(pa, "invite", pb.UserId).ok, "b cannot be invited back at once")
	-- kicked on another server five hours ago, noticed only now
	run(RULE.again + 1)
	expect(G(pa, "invite", pc.UserId).ok and G(pc, "accept").ok and c.hero.guild == gid, "c joins")
	local doc = GuildServer.memory["g_" .. gid]
	local when = mnow() - 5 * 3600
	local kicked, done = Sim.txKick(doc, keyA, keyC, when)
	expect(done and kicked ~= nil and kicked.members[keyC] == nil, "(the guild document says c was kicked five hours ago)")
	GuildServer.memory["g_" .. gid] = kicked
	local seen = G(pc, "view", true)
	expect(c.hero.guild == nil, "c notices on the next read")
	eq(c.hero.gout, when, "the wait counts from when c was kicked, not from when c noticed")
	expect(seen.view.rejoin > 19 * 3600 - 10 and seen.view.rejoin <= 19 * 3600, "19 hours are left (" .. tostring(seen.view.rejoin) .. ")")
end

-- (6) saved with the character
do
	local back = Hero.unpack(b.hero.id, Hero.pack(b.hero))
	eq(back.gout, b.hero.gout, "the time is saved and restored")
	local fresh = Hero.unpack(a.hero.id, Hero.pack(a.hero))
	eq(fresh.gout, nil, "a character that never left has none")
end
