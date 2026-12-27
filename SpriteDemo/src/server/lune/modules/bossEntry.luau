-- 보스에 들어가기: 주간 보스의 문 앞 「입장」(Net "Week") · 새 보스 방으로 옮기기(World.enterWeekly) · 파티 찾기(Net "Finder" · World.finder*) — world.luau의 World.start 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  world.luau가 읽힐 때 World.start 바로 위에서 Ops.install(World, 그 파일의 것들)을 부르고, 서버가 뜰 때 World.start가 원래 자리에서 Ops.bind(Net, outside)로 신호를 단다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local TextService = game:GetService("TextService")
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local CLASSES = require(lune.data["classes.generated"])
local Hero = require(lune.sim.hero)
local Party = require(lune.sim.party)
local Room = require(lune.sim.room)
local SCENES = require(lune.data["scenes.generated"])

local Ops = {}
-- world.luau의 것들(install이 채운다 — bind는 서버가 뜰 때 World.start가 부른다)
local World: any
local book, byUser, fire, partyLeave, roomOf, rooms, sendParty, sessions, toRoom -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 서버가 뜰 때 World.start가 부른다: Net = 문을 거치는 Net(World.gated) · outside = 달빛 상점 안에서는 받지 않게 감싸는 것(World.outside와 같은 것)
function Ops.bind(Net, outside)
	-- 주간 보스(2026-10-24 — sim/weekly.luau · 공방 design/weekboss.js): "view" → 보스마다 이번 주의 격파 · "enter" 보스 · 난이도 · 파티인가 → 그 보스의 문 앞(같은 맵 · 가로 60점 안)에서,
	--  문이 열렸고(보스 퀘스트) · 레벨 · 이번 주 아직이면 <방>#wn번호 · #wh번호의 따로 된 방으로. party = 같은 맵의 파티원(그 사람도 들어갈 수 있을 때 · 넷까지)도 함께
	local weekSerial = 0
	Net.OnServer("Week", Analytics.wrap("Week", outside(function(player, action: any, id: any, mode: any, party: any, practice: any) -- practice = 연습으로 들어간다(2026-11-10)
		local Weekly = require(lune.sim.weekly)
		local s = sessions[player]
		if not s or not s.hero then
			return nil
		end
		local now = os.time()
		local function reply(ok: boolean?, why: string?)
			return { ok = ok == true, why = why, view = Weekly.view(s.hero.rift, now) }
		end
		if action == "view" then
			return reply(true)
		elseif action == "open" then
			-- 보상의 방의 상자를 연다(2026-10-28 — 받을 사람이 상자 곁에서 ↑): 보상이 흩어진다(sim/weekly.luau의 openBox)
			local room = rooms[s.field]
			local why = if room then Weekly.canOpen(room, s.hero) else "보상 상자가 없다"
			if why then
				return reply(nil, why)
			end
			local list, item = Weekly.openBox(room, room.lootRng or room.rng)
			for _, d in list or {} do
				toRoom(s.scene, "DropAdd", Room.dropView(d))
			end
			room.box.changed = false
			toRoom(s.scene, "BoxView", Weekly.boxView(room))
			if item then
				Analytics.custom(s, "WeeklyUnique", 1, item.u)
			end
			return reply(true)
		elseif action ~= "enter" then
			return reply(nil, "모르는 일이다")
		elseif s.hero.inCheck then
			return reply(nil, World.CHECK_FIRST) -- (2026-11-19 검토 — onRift와 같은 까닭)
		end
		local b = Weekly.boss(id)
		if not b or (mode ~= "normal" and mode ~= "hard") then
			return reply(nil, "모르는 보스다")
		elseif b.dev and not Admin.is(player) then
			return reply(nil, Weekly.DATA.words.closed) -- 퍼블리시하지 않는 보스(2026-11-04 용암 거인 — 관리자만 들어가 본다)
		elseif SCENES.base(s.scene) ~= b.door.scene or math.abs(s.hero.x - b.door.x) > 60 then -- (채널의 방 r2b4#c2 · r3b3#c3도 그 문의 맵 — 2026-11-12: 보스 문이 사냥 맵에 있는 그림자 사수 · 불씨 도둑 두목)
			return reply(nil, "보스의 문 앞에서 들어갈 수 있다")
		end
		local why = Weekly.canEnter(s.hero, b, mode, now, practice == true)
		if why then
			return reply(nil, why)
		end
		local going = { s }
		local left = {} -- 같은 맵에 있지만 함께 못 들어가는 파티원 { 사람, 까닭 }(2026-12-27 S868 — 전에는 말없이 두고 들어갔고, 아무도 못 들어가면 「함께 들어갈 파티원이 이 맵에 없다」고 했다)
		if party == true then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms and ms ~= s and ms.hero and ms.scene == s.scene then
					local w = Weekly.canEnter(ms.hero, b, mode, now, practice == true)
					if w == nil and (ms.shop or ms.leaving or ms.hero.inCheck or ms.hero.inCine) then
						w = "지금은 입장할 수 없다"
					elseif w == nil and #going >= Weekly.DATA.party then
						w = "자리가 찼다"
					end
					if w then
						table.insert(left, { ms, w })
					end
				end
				if ms and ms ~= s and ms.hero and ms.scene == s.scene and not ms.shop and not ms.leaving and not ms.hero.inCheck and #going < Weekly.DATA.party and not Weekly.canEnter(ms.hero, b, mode, now, practice == true) and not ms.hero.inCine then
					table.insert(going, ms)
				end
			end
			if #going < 2 then
				return reply(nil, if left[1] then ("%s — %s"):format(left[1][1].name, left[1][2]) else Weekly.DATA.words.partyNone)
			end
			for _, l in left do
				fire("ItemDone", l[1].player, { action = "party", ok = false, why = ("파티원이 먼저 들어갔다 — %s"):format(l[2]) })
				fire("ItemDone", s.player, { action = "party", ok = false, why = ("%s — %s"):format(l[1].name, l[2]) })
			end
		end
		World.enterWeekly(going, b, mode, practice == true)
		return reply(true)
	end), World.session))
	-- 보스에 들어가는 순간 스킬의 쿨타임이 모두 돌아와 있다(2026-12-27 S871 사용자 "보스 실패해서 나온다음에 다시 재시도할때 굳이 밖에서 스킬쿨타임 다 기자리고 들어가야해 …
	--  그냥 보스 들어가면 다 쿨타임 돌아있는상태이면 안되는거야?"). 노말 · 하드 · 연습 모두(파티원도 저마다). 각성기도 — 보스마다 한 번이라 새 싸움에서 다시 한 번.
	--  버프 · 게이지 · 물약 대기는 그대로. 용암 거인의 다음 방으로 넘어갈 때(rewardRoom toStage)는 같은 싸움이라 풀지 않는다 · 길드 보스는 기록을 재는 곳이라 그대로(world.luau DojoCd와 같은 까닭)
	function World.freshSkills(s)
		local h = s.hero
		if not h then
			return
		end
		require(lune.sim.awaken).release(h, nil, World.now) -- (방금 진 싸움의 각성기 잠금이 아직 안 풀렸을 수 있다 — 1초마다 본다)
		for id in h.cds do
			fire("Cool", s.player, id, 0)
		end
		for id in s.cds or {} do
			fire("Cool", s.player, id, 0)
		end
		table.clear(h.cds)
		s.cds = nil
	end
	-- 그 사람들을 그 보스의 새 방(<방>#wn번호)으로(문 앞의 「입장」 · 파티 찾기의 「출발」 — 2026-11-05 떼어 냄)
	function World.enterWeekly(going, b, mode: string, practice: boolean?): string
		local Weekly = require(lune.sim.weekly) -- (지역 이름의 한도 — 여기서 부른다)
		weekSerial += 1
		local key = Weekly.key(b, mode, weekSerial, practice) -- (연습이면 <방>#wp… — 2026-11-10)
		local room = roomOf(key)
		local sc = SCENES.scenes[key]
		local group = {}
		for i, ms in going do
			World.freshSkills(ms)
			if practice then
				Weekly.practiceUse(ms.hero.rift, os.time()) -- 들어간 사람마다 오늘의 연습 하나
				ms.dirty = true
			end
			table.insert(group, { ms, key, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
			Analytics.custom(ms, if practice then "WeeklyPractice" else "WeeklyEnter", 1, b.id .. "_" .. mode)
		end
		-- (2026-11-19 검토: 들어간 사람이 올려 둔 파티 찾기의 글은 내린다 — 그 전에는 파티 찾기의 [시작]으로 들어갈 때만 내려, 보스 창의 입장으로 들어가면 글이 문 앞에 남아 신청을 받았다)
		if World.finderBook then
			local touched = {}
			for _, ms in going do
				local uid = ms.player.UserId
				local r = if World.finderBook.rooms[uid] then require(lune.sim.finder).close(World.finderBook, uid) else nil
				if r then
					table.insert(touched, uid)
					for _, a in r.apps do
						table.insert(touched, a)
					end
				end
			end
			if #touched > 0 and World.finderPush then
				World.finderPush(touched)
			end
		end
		World.moveGroup(group) -- (한꺼번에 — 2026-11-12: 파티원이 막이 걷히기 전에 다 보이게)
		toRoom(key, "WeekView", Weekly.roomView(room))
		return key
	end
	-- 파티 찾기(2026-11-05 — sim/finder.luau · 창 client/lune/ui/finderWindow.luau). 사용자: "파티 보스라서 파티구하고 방만들고 막 이런 UI도 있어야해" · 고르심: 같은 서버만 · 방장이 수락 →
	--  같은 날 다시: "메뉴탭에서 접근하는게 아니라 해당 던전에서 파티방을 만드는거야 … 로스트아크 파티모집 어떻게하는지 … 공부하고만들어" — 로스트아크의 레이드 파티 찾기 꼴:
	--  보스마다 따로(그 보스의 문 → 보스 창의 [파티 찾기]) · 등록 · 신청 · 입장은 그 문 앞에서(같은 맵 · 가로 Finder.NEAR점 안) · 입장 = 모두 문 앞에 있을 때 그 보스 방으로(World.enterWeekly).
	--  방의 사람 = 방장의 파티(수락하면 여기서 그 사람을 방장의 파티에 넣는다 — Party.invite → accept). 제목은 Roblox의 TextService로 거른다(다른 사람에게 보이는 글).
	--  action: "view"(보스) · "make"(보스, 난이도, { title, step, same }) · "apply"(방장) · "withdraw" · "accept" · "deny"(사람) · "start" · "leave"(방장 = 모집 취소 · 파티원 = 파티를 나간다).
	--  바뀌면 그 방의 사람 · 신청한 사람 · 상대에게 새 화면(FinderView)을 보낸다. 대답 = 부른 사람의 화면 { ok, why, boss, rooms, mine, me, max, steps, titleMax }
	World.finderBook = require(lune.sim.finder).new()
	function World.finderParty()
		return {
			members = function(uid)
				return Party.members(book, uid)
			end,
			leader = function(uid)
				local p = Party.of(book, uid)
				return if p then p.leader else uid
			end,
			classOf = function(uid)
				local t = byUser[uid]
				return if t and t.hero then t.hero.class else nil
			end,
		}
	end
	-- 그 사람이 그 보스의 문 앞에 있나(같은 맵 · 가로 Finder.NEAR점 안)
	function World.atDoor(t, b): boolean
		local Finder = require(lune.sim.finder)
		return t ~= nil and t.hero ~= nil and b ~= nil and SCENES.base(t.scene) == b.door.scene and math.abs(t.hero.x - b.door.x) <= Finder.NEAR -- (채널의 방도 — 2026-11-12)
	end
	function World.finderView(s, why: string?, bossId: any?)
		local Finder, Weekly = require(lune.sim.finder), require(lune.sim.weekly)
		local fb, P = World.finderBook, World.finderParty()
		local me = s.player.UserId
		local mineR = Finder.roomOf(fb, P, me)
		local boss = Weekly.boss(bossId) or (mineR and Weekly.boss(mineR.boss)) or Weekly.boss(s.finderBoss)
		if not boss then
			return { ok = why == nil, why = why, rooms = {}, mine = nil, max = Finder.MAX, steps = Finder.LV_STEPS, titleMax = Finder.TITLE_MAX }
		end
		s.finderBoss = boss.id -- (마지막으로 연 보스 — 서버가 먼저 보내는 화면에 쓴다)
		local CL = CLASSES.classes
		local function who(uid)
			local t = byUser[uid]
			if t and t.hero then
				return { id = uid, name = t.name, lv = t.hero.level, power = Hero.power(t.hero), class = (CL[t.hero.class] and CL[t.hero.class].name) or t.hero.class, here = World.atDoor(t, boss) }
			end
			return { id = uid, name = "?", lv = 0, power = 0, class = "", here = false }
		end
		local myInfo = { level = s.hero.level, class = s.hero.class }
		local rooms = {}
		for _, r in Finder.list(fb, P, boss.id) do
			local members = {}
			for _, uid in P.members(r.leader) do
				local w = who(uid)
				w.leader = uid == r.leader
				table.insert(members, w)
			end
			table.insert(rooms, { id = r.leader, mode = r.mode, title = r.title, lv = r.minLv, same = r.sameClass, n = r.n, leader = who(r.leader).name, members = members,
				applied = fb.app[me] == r.leader, mine = P.leader(me) == r.leader,
				-- (2026-12-11 S722) 신청할 때 서버가 보는 것(이번 주 격파 · 문이 열렸나 — Weekly.canEnter)도 본다: 전에는 방의 조건만 보아 「참가 신청」이 켜졌고, 누르면 그제야 거절됐다
				can = Finder.canApply(fb, P, me, r.leader, myInfo) or Weekly.canEnter(s.hero, boss, r.mode, os.time()) })
		end
		local mine = nil
		if mineR then
			local members, apps = {}, {}
			for _, uid in P.members(mineR.leader) do
				local w = who(uid)
				w.leader = uid == mineR.leader
				table.insert(members, w)
			end
			if mineR.leader == me then
				for _, uid in mineR.apps do
					table.insert(apps, who(uid))
				end
			end
			local mb = Weekly.boss(mineR.boss)
			mine = { boss = if mb then mb.name else mineR.boss, bossId = mineR.boss, mode = mineR.mode, title = mineR.title, lv = mineR.minLv, same = mineR.sameClass, lead = mineR.leader == me, members = members, apps = apps }
		end
		local modes = {}
		for _, m in Weekly.MODES do
			if boss[m] then
				table.insert(modes, { id = m, need = boss[m].need, can = Weekly.canEnter(s.hero, boss, m, os.time()) == nil })
			end
		end
		return { ok = why == nil, why = why, boss = { id = boss.id, name = boss.name, modes = modes }, rooms = rooms, mine = mine, here = World.atDoor(s, boss),
			max = Finder.MAX, steps = Finder.LV_STEPS, titleMax = Finder.TITLE_MAX }
	end
	-- 그 사람들에게 새 화면을 보낸다(부른 사람은 대답으로 받는다)
	function World.finderPush(ids, except: number?)
		local seen = {}
		for _, uid in ids do
			local t = byUser[uid]
			if uid ~= except and not seen[uid] and t and t.hero then
				seen[uid] = true
				fire("FinderView", t.player, World.finderView(t))
			end
		end
	end
	-- 그 방에 걸린 사람들(파티원 · 신청한 사람)
	local function finderAll(r): { number }
		local P = World.finderParty()
		local ids = table.clone(P.members(r.leader))
		for _, uid in r.apps do
			table.insert(ids, uid)
		end
		return ids
	end
	-- 파티에서 빠졌다(나가기 · 접속을 끊음 — partyLeave): 그 사람의 신청을 거두고 · 방장이었으면 모집을 닫고 · 남은 사람들에게 알린다
	function World.finderLeft(uid: number, left)
		local Finder = require(lune.sim.finder)
		local fb, P = World.finderBook, World.finderParty()
		local touched = table.clone(left or {})
		local at = fb.app[uid] and fb.rooms[fb.app[uid]]
		if at then
			table.insert(touched, at.leader)
		end
		Finder.withdraw(fb, uid)
		local own = fb.rooms[uid]
		if own then
			for _, id in finderAll(own) do
				table.insert(touched, id)
			end
			Finder.close(fb, uid)
		end
		for _, r in Finder.sweep(fb, P) do
			for _, id in r.apps do
				table.insert(touched, id)
			end
		end
		World.finderPush(touched, uid)
	end
	Net.OnServer("Finder", Analytics.wrap("Finder", outside(function(player, action: any, a: any, b2: any, c: any)
		local Finder, Weekly = require(lune.sim.finder), require(lune.sim.weekly)
		local s = sessions[player]
		if not s or not s.hero or typeof(action) ~= "string" then
			return nil
		end
		local me = player.UserId
		local fb, P = World.finderBook, World.finderParty()
		local now = os.time()
		local why = nil
		local viewBoss = nil
		local before = Finder.roomOf(fb, P, me)
		local touched = if before then finderAll(before) else {}
		if fb.app[me] and fb.rooms[fb.app[me]] then
			for _, id in finderAll(fb.rooms[fb.app[me]]) do
				table.insert(touched, id)
			end
		end
		local function bossOK(id): any
			local bb = Weekly.boss(id)
			if bb and (bb.dev or not require(lune.sim.reveal).open(bb.id)) and not Admin.is(player) then
				return nil -- 퍼블리시하지 않는 보스 · 아직 출현하지 않은 보스(2026-11-05 — 관리자만)
			end
			return bb
		end
		if action == "view" then
			viewBoss = bossOK(a) and a or nil
		elseif action == "make" then
			local bb = bossOK(a)
			local form = if typeof(c) == "table" then c else {}
			viewBoss = a
			if not bb then
				why = "모르는 보스다"
			elseif not World.atDoor(s, bb) then
				why = "보스의 문 앞에서 등록한다"
			elseif b2 ~= "normal" and not (b2 == "hard" and bb.hard) then
				why = "모르는 난이도다"
			elseif typeof(form.step) ~= "number" or Finder.LV_STEPS[form.step] == nil then
				why = "모르는 조건이다"
			else
				why = Weekly.canEnter(s.hero, bb, b2, now)
				local title = if why then "" else Finder.cleanTitle(form.title)
				if not why and title ~= "" then
					local ok, filtered = pcall(function()
						return TextService:FilterStringAsync(title, me):GetNonChatStringForBroadcastAsync()
					end)
					if not ok or typeof(filtered) ~= "string" then
						why = "제목을 거르지 못했다 — 다시 등록해 주세요"
					else
						title = filtered
					end
				end
				-- (제목을 거르는 동안 기다린다 — 2026-11-19 검토: 그 사이 캐릭터 고르기로 나갔으면 방장에게 캐릭터가 없는 글이 남았다 · 문 앞을 떠났어도 등록됐다)
				if not why and (sessions[s.player] ~= s or not s.hero or s.leaving or not World.atDoor(s, bb)) then
					why = "보스의 문 앞에서 등록한다"
				end
				if not why then
					local _, w2 = Finder.make(fb, P, me, { boss = bb.id, mode = b2, title = if title ~= "" then title else Weekly.DATA.words.finderTitle or "", minLv = bb[b2].need + Finder.LV_STEPS[form.step], sameClass = form.same == true })
					why = w2
				end
			end
		elseif action == "apply" then
			local r = typeof(a) == "number" and fb.rooms[a] or nil
			local bb = r and bossOK(r.boss)
			if not r or not bb then
				why = "없는 방이다"
			else
				viewBoss = r.boss
				if not World.atDoor(s, bb) then
					why = "보스의 문 앞에서 신청한다"
				else
					why = Weekly.canEnter(s.hero, bb, r.mode, now)
				end
				if not why then
					local _, w2 = Finder.apply(fb, P, me, a, { level = s.hero.level, class = s.hero.class })
					why = w2
					if not why then
						for _, id in finderAll(r) do
							table.insert(touched, id)
						end
					end
				end
			end
		elseif action == "withdraw" then
			Finder.withdraw(fb, me)
		elseif action == "accept" then
			local t = typeof(a) == "number" and byUser[a] or nil
			local r, w2 = Finder.accept(fb, P, me, a)
			if not r then
				why = w2
			elseif not t or not t.hero then
				why = "그 사람이 이 서버에 없다"
			else
				-- (2026-11-19 검토: 신청한 사람에게 다른 사람의 초대가 걸려 있으면 — 30초 — 여기의 초대가 「이미 초대를 받고 있는 사람이다」로 실패해, 신청은 이미 거둬졌는데 파티에도 못 들어왔다. 스스로 신청한 것이 먼저다)
				local ask = book.asks[a]
				if ask then -- (방장 자신이 앞서 보낸 초대가 걸려 있어도 같은 실패였다 — 검토 ⑥)
					book.asks[a] = nil
					fire("PartyAsk", t.player, { from = false })
				end
				local ok, w3 = Party.invite(book, me, a, World.now)
				if not ok then
					why = w3
				else
					local party, w4 = Party.accept(book, a, World.now)
					if not party then
						why = w4
					else
						sendParty(party.members)
						table.insert(touched, a)
					end
				end
			end
		elseif action == "deny" then
			local _, w2 = Finder.deny(fb, me, a)
			why = w2
			if typeof(a) == "number" then
				table.insert(touched, a)
			end
		elseif action == "leave" then
			if fb.rooms[me] then
				Finder.close(fb, me)
			elseif before then
				local left = partyLeave(me) -- (그 안에서 World.finderLeft가 남은 사람들에게 알린다)
				sendParty(left)
				sendParty({ me })
			end
		elseif action == "start" then
			local r, members = Finder.check(fb, P, me)
			if not r then
				why = members
			else
				local bb = Weekly.boss(r.boss)
				local going = {}
				for _, uid in members do
					local ms = byUser[uid]
					if not ms or not ms.hero then
						why = "파티원이 이 서버에 없다"
						break
					elseif not World.atDoor(ms, bb) then
						why = ("%s — 보스의 문 앞에 없다"):format(ms.name)
						break
					elseif ms.hero.inCine or not ms.hero.alive or ms.leaving or ms.hero.inCheck or ms.shop then -- (나가는 저장 중 · 매크로 확인 중인 사람도 — 2026-11-19 검토: 다른 세 입장에는 있던 검사가 여기만 없었다)
						why = ("%s — 지금은 입장할 수 없다"):format(ms.name)
						break
					end
					local w5 = bb and Weekly.canEnter(ms.hero, bb, r.mode, now)
					if w5 or not bb then
						why = ("%s — %s"):format(ms.name, w5 or "모르는 보스다")
						break
					end
					table.insert(going, ms)
				end
				if not why then
					Finder.close(fb, me)
					World.enterWeekly(going, bb, r.mode)
				end
			end
		else
			return nil
		end
		for _, cr in Finder.sweep(fb, P) do
			for _, id in cr.apps do
				table.insert(touched, id)
			end
		end
		local after = Finder.roomOf(fb, P, me)
		if after then
			for _, id in finderAll(after) do
				table.insert(touched, id)
			end
		end
		if action ~= "view" then
			World.finderPush(touched, me)
		end
		return World.finderView(s, why, viewBoss)
	end), World.session))
end

-- world.luau가 읽힐 때(World.start 바로 위에서) 부른다: 그 파일의 것들을 받아 둔다
function Ops.install(w, d)
	World = w
	book, byUser, fire, partyLeave, roomOf, rooms, sendParty, sessions, toRoom = d.book, d.byUser, d.fire, d.partyLeave, d.roomOf, d.rooms, d.sendParty, d.sessions, d.toRoom
	for _, name in { "book", "byUser", "fire", "partyLeave", "roomOf", "rooms", "sendParty", "sessions", "toRoom" } do
		assert(d[name] ~= nil, "bossEntry: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	return Ops
end

return Ops
