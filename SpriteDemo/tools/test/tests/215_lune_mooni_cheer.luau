-- [lune] Mooni's 달빛 고취 (mn_smash_g) on the server - 2026-11-29, the user:
--  "무니 달빛고취 버블쌓거나 할때 파티원이랑있을때 쓰면 내부쿨같은거 돌아? 고취가 어쩔때 시퀀스가 씹히는 현상이 있다는데 조건을모르겠어서 버그재현은 못하고있어"
--  Same day, the user: "달빛고취가 옮겨가능게 뭐야 파티 전체적용이지" → 달빛 고취 = Mooni + every party member in the same map (fx.party 9999 · it used to move to ONE member in front - fx.one 140)
--   and "전투력 랭킹에 길드스킬쓰면 반영되서 올라가버려" → the power (Hero.power) leaves crit buffs out (guild skill 「수호목의 눈」, 달빛 고취 …)
--  What this pins down (the real server path: handlers.Skill → world.luau onSkill → Buffs.cast → party buff → Kit.haloSpend → World.haloCheer):
--   ① no hidden cooldown: cast again and again in the same tick / 0.05 s apart - it lands every time (the buff's cd is 0)
--   ② with a party: Mooni AND every party member in the same map get it (behind her, far away, on another floor) · a member in another map does not
--   ⑥ the power and the power board: a crit buff does not raise Hero.power · an offline row written with the buff is lowered from the save (World.rankSyncPower)
--   ③ with bubbles: all bubbles go into 만월의 고취 at the same press, and the next press right after still casts 달빛 고취 (no cooldown from the bubbles)
--   ④ in the Blade mode the server ignores the Grace face (a sequence entry is skipped there on purpose)
--   ⑤ the Skill packet limit (net.luau drops anything above it silently) leaves room for a full skill sequence while attacking
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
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
local disk, names, ranks = {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function(board, key, v) ranks[board .. "|" .. key] = v end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function run(seconds)
	for _ = 1, math.max(1, math.floor(seconds / TICK + 0.5)) do
		World.tick(TICK)
	end
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "hunt")
	local s = World.session(p)
	s.hero.level, s.hero.job = 120, 4
	s.hero.maxHp = math.max(s.hero.maxHp, 5000)
	s.hero.hp = s.hero.maxHp
	return p, s
end
local function stand(s, x, y)
	s.trust, s.stale = true, nil
	s.hero.x, s.hero.y = x, y
end

local ID = "mn_smash_g"
local def = COMBAT.buffs[ID]
local HALO = COMBAT.kit.mooni.halo
expect(def ~= nil and def.fx.one == nil and def.fx.party == 9999, "달빛 고취 = a party buff for the same map (fx.party 9999 - not one person)")
eq(def.cd, 0, "달빛 고취 has no cooldown in the design")

local pm, m = join(21501, "고취무니", "mooni")
local pa, a = join(21502, "고취도끼", "axion")
-- a Mooni in 「가호」 who has learned 달빛 전환 · 달빛 고취 · 달무리 (as test 86)
m.hero.skills.mn_shard, m.hero.skills.mn_smash, m.hero.skills.mn_heal, m.hero.skills.mn_reson = 10, 20, 10, 10
m.hero.kit.on = false
run(0.5)
local Y = m.hero.y
local function cast()
	handlers.Skill(pm, ID, 1, m.hero.x, m.hero.y, 1)
end

-- ① solo (the axion far away, not in a party yet): every press lands, no cooldown is written
do
	stand(m, 300, Y)
	stand(a, 900, Y)
	m.hero.dir = 1
	for i = 1, 5 do
		m.hero.buffs[ID] = nil
		cast()
		expect(Buffs.has(m.hero, ID), ("solo: press %d in the same tick lands on Mooni"):format(i))
	end
	expect((m.hero.cds[ID] or 0) == 0, "no cooldown is written for 달빛 고취")
	for i = 1, 5 do
		run(0.05)
		m.hero.buffs[ID].t = 1
		cast()
		eq(m.hero.buffs[ID].t, def.dur, ("solo: press %d 0.05 s later refreshes it to %d s"):format(i, def.dur))
	end
end

-- ② party
handlers.Party(pm, "invite", 21502)
handlers.Party(pa, "accept")
expect(World.sameParty(21501, 21502), "a party of two")
run(0.2)
do
	m.hero.dir = 1
	stand(m, 300, Y)
	-- in front · behind · far away · another floor: everyone in the same map gets it, and Mooni keeps it too
	for _, at in { { 340, Y, "in front" }, { 240, Y, "60 px behind" }, { 1200, Y, "900 px away" }, { 340, Y - 200, "200 px up" } } do
		stand(a, at[1], at[2])
		m.hero.buffs[ID], a.hero.buffs[ID] = nil, nil
		cast()
		expect(Buffs.has(m.hero, ID) and Buffs.has(a.hero, ID), ("party: Mooni and the member (%s) both get it"):format(at[3]))
	end
	-- pressing again keeps it on both (nothing is taken off anyone)
	cast()
	expect(Buffs.has(m.hero, ID) and Buffs.has(a.hero, ID), "party: pressing again refreshes both")
	-- (2026-12-08) the buff remembers who cast it: the member's copy carries Mooni's number, Mooni's own copy none - the guild boss room takes the member's off (Buffs.dropOthers)
	expect(a.hero.buffs[ID].by == m.hero.id and m.hero.buffs[ID].by == nil, "party: the member's buff says Mooni cast it, Mooni's own says nothing")
	-- a member in another map: not
	World.jump(pa, "r1a1")
	a.hero.buffs[ID] = nil
	cast()
	expect(Buffs.has(m.hero, ID) and not Buffs.has(a.hero, ID), "party: a member in another map does not get it")
	World.jump(pa, "hunt")
	run(0.2)
end

-- ③ bubbles: everything is spent at that press, and the next press still casts
do
	stand(m, 300, Y)
	stand(a, 340, Y)
	m.hero.dir = 1
	a.hero.buffs[HALO.buff], m.hero.buffs[HALO.buff], a.hero.buffs[ID], m.hero.buffs[ID] = nil, nil, nil, nil
	m.hero.kit.halo = HALO.need * HALO.cell
	cast()
	expect(m.hero.kit.halo == 0 and a.hero.buffs[HALO.buff] ~= nil and m.hero.buffs[HALO.buff] ~= nil, "3 bubbles: all spent → 만월의 고취 on Mooni and the member")
	expect(Buffs.has(a.hero, ID) and Buffs.has(m.hero, ID), "... and 달빛 고취 itself on both")
	expect(a.hero.buffs[HALO.buff].by == m.hero.id and m.hero.buffs[HALO.buff].by == nil, "만월의 고취: the member's copy says Mooni cast it (2026-12-08)")
	a.hero.buffs[ID] = nil
	cast()
	expect(Buffs.has(a.hero, ID), "the very next press (same tick, no bubbles left) still casts 달빛 고취 - no cooldown after spending bubbles")
end

-- ④ 「검」: the Grace face is ignored by the server (a sequence skips it there; a raw packet does nothing)
do
	m.hero.kit.on = true
	stand(a, 900, Y)
	m.hero.buffs[ID], a.hero.buffs[ID] = nil, nil
	cast()
	expect(not Buffs.has(m.hero, ID) and not Buffs.has(a.hero, ID), "Blade mode: 달빛 고취 does not go out")
	m.hero.kit.on = false
end

-- ⑤ the packet limit: a full skill sequence (one entry every ok seconds) while attacking at a normal pace must fit in the bucket
do
	local PK = req("ReplicatedStorage/shared/lune/net/packets")
	local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local SD = UI.skillWords.seq
	local lim = PK.Skill.RateLimit
	local n = SD.kinds.skill.size -- the longest skill sequence
	local secs = (n - 1) * SD.ok
	local attacks = 4 * secs -- (4 skill packets a second from attacking at the same time - a quick dealer's pace, MY number)
	local left = lim.Burst + lim.PerSecond * secs - n - attacks
	expect(left >= 1, ("a %d-entry sequence over %.2f s + attacking (%d packets) fits the Skill limit (%d/s, burst %d): %.1f tokens left"):format(n, secs, math.floor(attacks), lim.PerSecond, lim.Burst, left))
end

-- ⑥ the power and the power board (2026-11-29 - the user: "전투력 랭킹에 길드스킬쓰면 반영되서 올라가버려")
do
	local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
	local Passives = req("ReplicatedStorage/shared/lune/sim/passives")
	local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
	local h = a.hero
	h.buffs.g_crit, h.buffs.g_dmg, h.buffs[ID] = nil, nil, nil
	local base = Hero.power(h)
	local fightBase = (Passives.crit(h, false))
	Buffs.give(h, "g_crit", 1, h.x, h.y) -- (the guild skill 「수호목의 눈」 at its top)
	Buffs.give(h, "g_dmg", 1, h.x, h.y) -- (「수호목의 힘」)
	Buffs.give(h, ID, 1, h.x, h.y) -- (달빛 고취)
	expect(Buffs.crit(h) > 0, "the crit buffs are on")
	eq(Hero.power(h), base, "power does not move with guild skill / 달빛 고취 buffs on")
	expect((Passives.crit(h, false)) > fightBase, "... but the crit chance in a fight still has them")
	-- the server writes the board without the buffs
	local s = World.session(pa)
	local key = Rank.charKey(pa.UserId, s.cid)
	s.rankSent = nil
	World.saveAll() -- (pushRank runs with the save)
	local wrote = ranks["power|" .. key]
	expect(wrote == nil or wrote == base, ("the power row written while buffed = the power without buffs (%s vs %d)"):format(tostring(wrote), base))
	h.buffs.g_crit, h.buffs.g_dmg, h.buffs[ID] = nil, nil, nil
	-- an offline character's row written with a buff (before this fix) is lowered from the save
	World.removePlayer(pa)
	run(0.2)
	World.rankSyncState.at, World.rankSyncState.busy = {}, false
	ranks["power|" .. key] = nil
	World.rankSync({ { key = key, score = base + 5000 } }, "power")
	eq(ranks["power|" .. key], base, "power board: a row higher than the save's power is lowered to it")
	World.rankSyncState.at, World.rankSyncState.busy = {}, false
	ranks["power|" .. key] = nil
	World.rankSync({ { key = key, score = base - 10 } }, "power")
	eq(ranks["power|" .. key], nil, "power board: a lower row is not raised here (the player's own server writes it)")
end
