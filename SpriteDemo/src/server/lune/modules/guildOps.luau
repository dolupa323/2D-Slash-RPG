-- 길드의 이음매: 길드 하우스(World.guildSpot · guildEnter · guildOut · guildLeave) · 길드(modules/guild.luau의 start · Net "Guild") · 길드 보스(World.gboss* · guildBuff · modules/guildWar.luau의 start · Net "GuildWar")
--  · 싸움의 기록(World.dpsLog — 길드 보스 · World.bossLog — 주간 보스) — world.luau의 World.start 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 같다(줄은 들여쓰기까지 그대로 — 다른 곳은 새 방의 번호를 늘리던 두 곳(instSerial += 1)이 world.luau의 nextInst()를 부르게 된 것뿐).
--  world.luau가 읽힐 때 World.start 바로 위에서 Ops.install(World, 그 파일의 것들)을 부르고, 서버가 뜰 때 World.start가 원래 자리에서 Ops.bind(Net)을 부른다.
--  (사이에 있던 친구 · 귓속말의 이음매는 world.luau에 남았다 — 길드와 따로인 기능)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Buffs = require(lune.sim.buffs)
local Hero = require(lune.sim.hero)
local Rank = require(lune.sim.rank) -- 명예의 전당(순위판 셋)
local SCENES = require(lune.data["scenes.generated"])
local Store = require(script.Parent.store)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)

local Ops = {}
-- world.luau의 것들(install이 채운다 — bind는 서버가 뜰 때 World.start가 부른다)
local World: any
local byUser, filtered, fire, isBot, moveTo, nearNpcId, nextInst, rooms, saveNow, sendBuffs, sendSelf, sendWho, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 서버가 뜰 때 World.start가 부른다: Net = 문을 거치는 Net(World.gated)
function Ops.bind(Net)
	-- 길드 하우스(2026-11-24): 길드마다 방 하나 `ct_guild#<번호>`(이 서버에서 — 번호는 인스턴스의 것 · 방이 비면 닫히고 다시 들어오면 새로 열린다: 방에는 아무것도 남기지 않는다).
	--  들어가기 = 다솜에게서(modules/guild.luau가 길드 · 하우스를 본 뒤 부른다) · 나오기 = 문(밖으로 → 은달 항구의 다솜 곁) · 길드에서 빠지면 바로 밖으로
	function World.guildSpot()
		local sc = SCENES.scenes.ct
		for _, n in sc.npcs or {} do
			if n.id == "guildclerk" then
				return n.x - 24, n.y
			end
		end
		return sc.spawn.x, sc.spawn.y
	end
	function World.guildEnter(s, gid)
		local Guild = require(script.Parent.guild)
		local key = Guild.houses[gid]
		if not key or not rooms[key] then
			key = "ct_guild#" .. nextInst()
			Guild.houses[gid] = key
		end
		-- 놓아 둔 의자(2026-12-21 S831): 방에 들어서기 전에 의자 자리 표를 그 길드의 문서대로(방이 새로 열렸으면 옛 방의 것은 걷힌다)
		pcall(function()
			require(script.Parent.chairOps).place(key, gid, Guild.chairsFor(gid))
		end)
		local sc = SCENES.scenes.ct_guild
		if s.scene and SCENES.base(s.scene) ~= "ct_guild" then
			s.guildBack = { scene = s.scene, x = s.hero.x, y = s.hero.y } -- 들어온 자리(2차 — 마을 어디서든 들어온다: 나오면 여기로)
		end
		s.guildIn = gid
		moveTo(s, key, sc.spawn.x, sc.spawn.y)
	end
	-- 하우스에서 나갈 곳: 들어온 자리(아직 마을일 때) · 없으면 은달 항구의 다솜 곁
	function World.guildOut(s)
		local b = s.guildBack
		s.guildBack = nil
		if b and typeof(b.scene) == "string" and rawget(SCENES.scenes, b.scene) ~= nil and Town.is(b.scene) and SCENES.base(b.scene) ~= "ct_guild" then
			return b.scene, b.x, b.y
		end
		local x, y = World.guildSpot()
		return "ct", x, y
	end
	function World.guildLeave(s, gid)
		if s.scene and SCENES.base(s.scene) == "ct_guild" then
			local to, x, y = World.guildOut(s)
			s.guildIn = nil
			moveTo(s, to, x, y)
		end
	end
	-- 길드(2026-11-24 — modules/guild.luau · 셈 sim/guild.luau): 여기는 이음매만(맨 위 지역 변수를 더하지 않는다)
	require(script.Parent.guild).start({
		held = World.held,
		sessions = function()
			return sessions
		end,
		byUser = function(userId)
			return byUser[userId]
		end,
		fire = fire,
		sendSelf = sendSelf,
		sendWho = sendWho,
		saveNow = saveNow,
		nearClerk = function(s)
			return nearNpcId(s, "guildclerk")
		end,
		inTown = function(s) -- 마을인가(달빛 상점 · 경매장과 같은 잣대 — sim/town.luau)
			return typeof(s.scene) == "string" and SCENES.base(s.scene) ~= "ct_guild" and Town.is(s.scene)
		end,
		inHouse = function(s)
			return typeof(s.scene) == "string" and SCENES.base(s.scene) == "ct_guild"
		end,
		filtered = filtered,
		clock = os.time,
		spent = function(s, what, cost)
			Analytics.custom(s, what, cost)
		end,
		enterHouse = function(s, gid)
			World.guildEnter(s, gid)
		end,
		-- 길드 하우스의 의자(2026-12-21 S831 — modules/guild.luau의 chairPut · chairOff · tick)
		-- 놓을 자리(S842 하우스 꾸미기 — modules/guild.luau chairPut): 서버가 아는 내 자리 · 보는 쪽 그대로 → { id, x, y, d, lv?, cp? } | nil, 까닭("floor" · "door")
		--  평평한 바닥 위(발밑 1점 안에 칸의 땅 — 공중 · 계단의 비탈 · 사다리가 아니다) · 문과 간이 포탈에서 가로 DOOR_GAP점 안이 아니다(같은 층 — 의자의 빈 자리와 문이 ↑ 한 키를 다투지 않게)
		chairSpot = function(s, chairId: string)
			local h = s.hero
			local scene = h and s.scene and SCENES.scenes[s.scene]
			if not scene or not h.alive then
				return nil, "floor"
			end
			local P = require(lune.sim.physics)
			local on, land = World.grounded(scene, h.x, h.y)
			if not on or land == nil or math.abs(land - h.y) > 1 or P.ladderAt(scene, h.x, h.y) ~= nil or P.solidBox(scene, h.x, land) then
				return nil, "floor"
			end
			local x, y = math.floor(h.x + 0.5), land
			local gap = require(lune.sim.guild).RULE.chairDoor or 28
			for _, list in { scene.portals or {}, scene.warps or {} } do
				for _, d in list do
					if math.abs(d.y - y) <= 8 and math.abs(d.x - x) < gap then
						return nil, "door"
					end
				end
			end
			local q = require(lune.sim.chair).BY[chairId]
			local board = q ~= nil and q.board == true
			return { id = chairId, x = x, y = y, d = if h.dir == -1 then -1 else 1, lv = if board then h.level else nil, cp = if board then require(lune.sim.hero).power(h) else nil }, nil
		end,
		chairCount = function(s, id) -- 그 계정이 지금 가진 그 의자의 수
			return if s.acct ~= nil then require(lune.sim.cash).count(s.acct.bm, id) else 0
		end,
		syncChairs = function(gid, list) -- 그 길드의 하우스 방이 이 서버에 열려 있으면 의자 자리 표를 맞춘다
			local key = require(script.Parent.guild).houses[gid]
			if key and rooms[key] then
				require(script.Parent.chairOps).place(key, gid, list)
			end
		end,
		leaveHouse = function(s, gid)
			World.guildLeave(s, gid)
		end,
	})
	-- 길드 보스 · 랭킹 · 스킬 · 직급(2026-11-24 저녁 — modules/guildWar.luau · 셈 sim/guildWar.luau · 공방 design/guildwar.js): 여기는 이음매만
	--  방 = in_gboss#<번호>(그 사람만의 방) · 들어온 자리(s.gbBack)로 돌아간다 · 재는 것은 방(sim/room.luau의 self.gb)이 한다
	function World.gbossEnter(s)
		local sc = SCENES.scenes.in_gboss
		if not sc then
			return
		end
		s.gbBack = { scene = s.scene, x = s.hero.x, y = s.hero.y }
		s.gbSum = 0
		s.gbAt = World.now -- 들어간 때(안전망 — 아래 World.gbossGuard)
		-- 남이 걸어 준 버프(파티원 · 무니의 버프 …)는 걷는다 — 제가 건 버프만 든다(2026-12-08 사용자: "무니버프받고 들어가고 … 자기가쓰는버프만 적용되야해" · sim/buffs.luau Buffs.dropOthers)
		World.gbossOwnOnly(s)
		moveTo(s, "in_gboss#" .. nextInst(), sc.spawn.x + 30, sc.spawn.y)
	end
	-- 길드 보스의 방: 남이 걸어 준 버프를 걷는다(들어갈 때 · 방이 돌 때마다 — 혹시 들어온 것도). 걷었으면 화면에 알린다
	function World.gbossOwnOnly(s): boolean
		local h = s.hero
		if not h or not h.buffs or #Buffs.dropOthers(h) == 0 then
			return false
		end
		sendSelf(s)
		sendBuffs(s)
		return true
	end
	function World.gbossOut(s)
		local b = s.gbBack
		s.gbBack = nil
		if b and typeof(b.scene) == "string" and rawget(SCENES.scenes, SCENES.base(b.scene) or b.scene) ~= nil and Town.is(b.scene) then
			return b.scene, b.x, b.y
		end
		local home = if s.hero.home and SCENES.homes[s.hero.home] and rawget(SCENES.scenes, s.hero.home) then s.hero.home else SCENES.start
		return home, SCENES.scenes[home].spawn.x, SCENES.scenes[home].spawn.y
	end
	-- 기록을 적는다(한 번만 — s.gbRun이 있을 때): 방의 합(없으면 마지막으로 본 합)
	function World.gbossFinish(s)
		if not s.gbRun then
			return
		end
		local room = s.scene and rooms[s.scene]
		local sum = if room and room.gb then room.gb.sum else (s.gbSum or 0)
		local h, cid, uid, guest = s.hero, s.cid, s.player and s.player.UserId, s.guest == true
		task.spawn(function()
			local dps = require(script.Parent.guildWar).finish(s, sum)
			pcall(Analytics.custom, s, "GuildBoss", dps, tostring(h.level))
			pcall(World.dpsLog, h, uid, cid, guest, dps) -- 밸런스 지표로 모은다(2026-11-25)
		end)
	end
	-- 길드 보스 한 판의 기록을 모은다(2026-11-25 사용자: "이걸 다 수집해서 이게 약간 밸런스지표로 삼으면되는거야 … 어떤 스펙에서 어느정도 dps 가 나오는지 정확하게 파악할수있는거지"
	--  — shared sim/dpsLog.luau · 저장 store.luau Store.dpsAdd · 보기 = 관리 창 「DPS」 탭 → 아래 onAdmin "dps").
	--  적지 않는 것: 손님 · 관리자의 피해 배율 / 무적이 켜진 판 · 피해 0. 그 주(목요일 0시) · 그 직업의 문서에 캐릭터마다 가장 높은 한 줄
	function World.dpsLog(h, uid: any, cid: any, guest: boolean, dps: number): boolean
		if guest or not h or h.dmgBoost or h.god or typeof(uid) ~= "number" or typeof(cid) ~= "number" or not Store.dpsAdd then
			return false
		end
		local DpsLog = require(lune.sim.dpsLog)
		local Awaken = require(lune.sim.awaken)
		local aw = Awaken.idOf(h.class)
		local row = DpsLog.row(h, Hero.power(h), aw ~= nil and (h.skills[aw] or 0) > 0, dps, os.time())
		if not row then
			return false
		end
		local key = Rank.charKey(uid, cid)
		return Store.dpsAdd(require(lune.sim.guildWar).weekOf(os.time()), h.class, function(old)
			return DpsLog.put(old, key, row)
		end)
	end
	-- 레이드 보스 기록(2026-11-29 사용자: "보스에서 찍히는 dps도 수집해야하고 우리가 밸런스패치할수있는 근거자료를 계속수집해야해 다른 상용rpg처럼" — shared sim/bossLog.luau):
	--  주간 보스(노말 · 하드 · 연습)의 싸움이 끝날 때 한 번 — kind = "clear" 격파 · "fail" 시간 초과 · "quit" 싸우던 방이 비었다(모두 나갔다 · 데스 카운트를 다 썼다).
	--  격파면 그 자리의 사람마다 한 줄(그 주 · 보스 · 난이도 · 직업의 문서 — 캐릭터마다 가장 높은 것) + 스킬의 몫(늘 더한다). 끝날 때마다 판의 문서에 한 판.
	--  적지 않는 것: 아무도 치지 않은 방 · 관리자의 피해 배율 / 무적이 한 번이라도 있었던 판(통째로 — 시간이 진짜가 아니다: wk.taint) · 손님 · 봇의 줄. 보기 = 관리 창 「보스 DPS」 탭(onAdmin "boss")
	function World.bossLog(room, here, kind: string): boolean
		local wk = room and room.weekly
		if not wk or wk.logged then
			return false
		end
		wk.logged = true
		if not wk.hit0 or wk.taint or not Store.logAdd then
			return false
		end
		local BossLog = require(lune.sim.bossLog)
		local Awaken = require(lune.sim.awaken)
		local now = os.time()
		local week = require(lune.sim.weekly).weekOf(now)
		local secs = BossLog.secs(wk)
		local stats = wk.stats or {}
		local deaths = 0
		for _, st in stats do
			deaths += tonumber(st.deaths) or 0
		end
		local classes, people, byClass = {}, {}, {}
		if kind == "clear" then
			for _, s in here do
				if s.hero and not isBot(s.player) then
					table.insert(people, s)
					table.insert(classes, s.hero.class)
				end
			end
			for _, s in people do
				local h = s.hero
				local st = stats[tostring(h.id)]
				local uid, cid = s.player and s.player.UserId, s.cid
				if st and not s.guest and typeof(uid) == "number" and typeof(cid) == "number" then
					local aw = Awaken.idOf(h.class)
					local list = byClass[h.class] or {}
					byClass[h.class] = list
					table.insert(list, {
						key = Rank.charKey(uid, cid),
						row = BossLog.row(h, Hero.power(h), aw ~= nil and (h.skills[aw] or 0) > 0, st, secs, #people, wk.practice, now),
						sk = if typeof(st.sk) == "table" then table.clone(st.sk) else nil,
					})
				end
			end
		end
		local ev = { kind = kind, secs = secs, deaths = deaths, classes = classes, practice = wk.practice == true, dp = if wk.dp then table.clone(wk.dp) else nil } -- dp = 쓰러뜨린 패턴마다의 수(2026-11-29)
		local boss, mode = wk.boss, wk.mode
		task.spawn(function()
			for class, list in byClass do
				pcall(Store.logAdd, BossLog.docName(week, boss, mode, class), function(old)
					return BossLog.put(old, list)
				end)
			end
			pcall(Store.logAdd, BossLog.runName(week, boss, mode), function(old)
				return BossLog.run(old, ev)
			end)
		end)
		return true
	end
	-- 안전망(2026-11-24 밤 — 사용자: "길드보스 그냥 들어가서 무한으로 패는거면 무슨 기준으로 랭킹을 상정한다는거야 1분이나 이렇게 시간제한을 걸어야"):
	--  방의 시계(sim/room.luau의 self.gb — 첫 타격부터 time초 · 치지 않아도 wait초 뒤부터)가 어떤 까닭으로든 끝을 알리지 못해도, 들어간 지 time + wait + 10초가 지나면
	--  그때까지의 합으로 기록을 적고 들어온 자리로 돌려보낸다. 1초마다 World.stepSession이 부른다
	function World.gbossGuard(s)
		if not s.gbAt or not s.hero or typeof(s.scene) ~= "string" or SCENES.base(s.scene) ~= "in_gboss" then
			return
		end
		local B = require(lune.data["guildwar.generated"]).boss
		if World.now - s.gbAt < B.time + B.wait + 10 then
			return
		end
		s.gbAt = nil
		World.gbossFinish(s)
		local to, x, y = World.gbossOut(s)
		moveTo(s, to, x, y)
	end
	function World.gbossStep(key, room, here)
		local g = room.gb
		for _, s in here do
			s.gbSum = g.sum
			World.gbossOwnOnly(s) -- (남이 건 버프가 어떤 길로든 들어왔으면 걷는다 — 2026-12-08)
		end
		if g.t < g.time or g.done then
			return
		end
		g.done = true
		for _, s in here do
			World.gbossFinish(s)
			local to, x, y = World.gbossOut(s)
			moveTo(s, to, x, y)
		end
	end
	function World.guildBuff(s, id, pow, dur)
		local h = s.hero
		Buffs.give(h, id, pow, h.x, h.y)
		if h.buffs[id] then
			h.buffs[id].t, h.buffs[id].dur = dur, dur
		end
		sendSelf(s)
		sendBuffs(s)
	end
	require(script.Parent.guildWar).start({
		inTown = function(s)
			return typeof(s.scene) == "string" and SCENES.base(s.scene) ~= "ct_guild" and SCENES.base(s.scene) ~= "in_gboss" and Town.is(s.scene)
		end,
		enterBoss = function(s)
			World.gbossEnter(s)
		end,
		giveBuff = function(s, id, pow, dur)
			World.guildBuff(s, id, pow, dur)
		end,
		filtered = filtered,
	})
	Net.OnServer("GuildWar", Analytics.wrap("GuildWar", function(player, action, a, b)
		local s = sessions[player]
		if not s or s.shop then
			return nil
		end
		return require(script.Parent.guildWar).onRemote(s, action, a, b)
	end, World.session))
	Net.OnServer("Guild", Analytics.wrap("Guild", function(player, action, a, b)
		local s = sessions[player]
		if not s or s.shop then
			return nil
		end
		return require(script.Parent.guild).onRemote(s, action, a, b)
	end, World.session))
end

-- world.luau가 읽힐 때(World.start 바로 위에서) 부른다: 그 파일의 것들을 받아 둔다
function Ops.install(w, d)
	World = w
	byUser, filtered, fire, isBot, moveTo, nearNpcId, nextInst, rooms, saveNow, sendBuffs, sendSelf, sendWho, sessions = d.byUser, d.filtered, d.fire, d.isBot, d.moveTo, d.nearNpcId, d.nextInst, d.rooms, d.saveNow, d.sendBuffs, d.sendSelf, d.sendWho, d.sessions
	for _, name in { "byUser", "filtered", "fire", "isBot", "moveTo", "nearNpcId", "nextInst", "rooms", "saveNow", "sendBuffs", "sendSelf", "sendWho", "sessions" } do
		assert(d[name] ~= nil, "guildOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	return Ops
end

return Ops
