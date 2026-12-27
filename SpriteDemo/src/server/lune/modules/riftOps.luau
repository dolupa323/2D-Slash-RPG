-- 수정 틈 토벌 · 던전의 입장(Net "Rift" — onRift)과 토벌을 마친 방의 보상(riftPay — World.stepRoom이 부른다) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  토벌에서 나와 서는 곳(riftExitSpot) · 옮기기(moveTo · World.moveGroup)는 다른 곳도 쓰므로 world.luau에 남겼다. 방 번호(riftSerial)는 여기서만 쓴다.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다(World.CHECK_FIRST도 그때 단다 — bossEntry.luau도 쓴다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Bag = require(lune.sim.bag)
local Bond = require(lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(캐릭터마다 — 2026-10-16)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local Hero = require(lune.sim.hero)
local Items = require(lune.sim.items)
local Party = require(lune.sim.party)
local Quests = require(lune.sim.quests)
local Rift = require(lune.sim.rift) -- 수정 틈 토벌(은달 항구의 반복 던전 — 2026-10-16)
local SCENES = require(lune.data["scenes.generated"])

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local book, byUser, fire, inRoom, nearNpcId, roomOf, sendBag, sendSelf, sendWho, sessions, toRoom -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

local function riftReply(s, ok: boolean?, why: string?)
	local now = os.time()
	local done = {} -- 던전마다 오늘 끝냈는가(2026-10-21)
	for _, t in Rift.DUNGEON.tiers do
		done[t.id] = Rift.dungeonDone(s.hero.rift, t.id, now)
	end
	return { ok = ok == true, why = why, left = Rift.left(s.hero.rift, now), clears = s.hero.rift.clears, dungeonDone = done }
end
-- 던전에 들어간다(2026-10-21 — 수정 거울숲): 그 문 앞(같은 맵 · 가로 60점 안)에서 · 문이 열렸고(퀘스트) · 레벨 · 오늘 아직 안 했을 때.
--  party = true면 같은 맵의 파티원도 함께(그 사람도 들어갈 수 있을 때 · 장면을 보는 중이 아닐 때 — 넷까지) · 아니면 혼자
Ops.world.CHECK_FIRST = "매크로 확인에 먼저 답해야 한다" -- 확인이 떠 있는 채 던전 · 균열 · 주간 보스에 들어가려 할 때의 답(2026-11-19) [글은 제가 정한 것]
local riftSerial = 0
local function onRift(player, action: string, id: any, party: any)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	if action == "view" then
		return riftReply(s, true)
	elseif action ~= "enter" then
		return riftReply(s, nil, "모르는 일이다")
	elseif s.hero.inCheck then
		return riftReply(s, nil, World.CHECK_FIRST) -- (2026-11-19 검토: 확인이 떠 있는 60초는 맞지 않고 몬스터가 못 본다 — 문 앞에서 「다시 확인」을 청하고 들어가면 첫 패턴을 그냥 넘겼다)
	end
	local function dungeonEnter(s, t, party: boolean) -- (world.luau의 지역 이름이 Luau의 한도(200)에 닿아 onRift 안에 둔다)
		local now = os.time()
		if SCENES.base(s.scene) ~= t.door.scene or math.abs(s.hero.x - t.door.x) > 60 then -- (채널의 방 r2b4#c2도 그 맵 — 2026-11-12)
			return riftReply(s, nil, "던전의 문 앞에서 들어갈 수 있다")
		end
		local why = Rift.canDungeon(s.hero, t, now)
		if why then
			return riftReply(s, nil, why)
		end
		-- (2026-11-19 검토 — 던전 · 균열 · 주간 보스의 「파티 입장」 세 곳 모두: 달빛 상점 안에 있는 파티원(ms.shop) · 매크로 문제가 떠 있는 파티원(inCheck) · 캐릭터 고르기로 나가는 중인 파티원(leaving)은
		--  데려가지 않는다 — 그 전에는 방으로 옮겨지기만 하고 방의 걸음에서는 빠져(상점) 보상이 없거나, 60초 동안 맞지도 치지도 않는 채(문제) 들어갔다)
		local going = { s }
		local left = {} -- 함께 못 들어가는 파티원과 까닭(bossEntry.luau와 같다 — 2026-12-27 S868)
		if party then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms and ms ~= s and ms.hero and ms.scene == s.scene then
					local w = Rift.canDungeon(ms.hero, t, now)
					if w == nil and (ms.shop or ms.leaving or ms.hero.inCheck or ms.hero.inCine) then
						w = "지금은 입장할 수 없다"
					elseif w == nil and #going >= Rift.DUNGEON.party then
						w = "자리가 찼다"
					end
					if w then
						table.insert(left, { ms, w })
					end
				end
				if ms and ms ~= s and ms.hero and ms.scene == s.scene and not ms.shop and not ms.leaving and not ms.hero.inCheck and #going < Rift.DUNGEON.party and not Rift.canDungeon(ms.hero, t, now) and not ms.hero.inCine then
					table.insert(going, ms)
				end
			end
			if #going < 2 then
				return riftReply(s, nil, if left[1] then ("%s — %s"):format(left[1][1].name, left[1][2]) else Rift.DUNGEON.words.partyNone)
			end
			for _, l in left do
				fire("ItemDone", l[1].player, { action = "party", ok = false, why = ("파티원이 먼저 들어갔다 — %s"):format(l[2]) })
				fire("ItemDone", s.player, { action = "party", ok = false, why = ("%s — %s"):format(l[1].name, l[2]) })
			end
		end
		riftSerial += 1
		local key = t.id .. "#" .. riftSerial
		local room = roomOf(key)
		local sc = SCENES.scenes[key]
		local group = {}
		for i, ms in going do
			table.insert(group, { ms, key, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
			Analytics.custom(ms, "DungeonEnter", 1, t.id)
		end
		World.moveGroup(group) -- (한꺼번에 — 2026-11-12)
		toRoom(key, "RiftView", Rift.view(room))
		return riftReply(s, true)
	end
	local t = Rift.tier(id)
	if t and Rift.isDungeon(t) then
		return dungeonEnter(s, t, party == true)
	end
	if not t then
		return riftReply(s, nil, "모르는 토벌이다")
	elseif s.scene ~= Rift.DATA.scene or not nearNpcId(s, Rift.DATA.npc) then
		return riftReply(s, nil, "토벌대장 앞에서 들어갈 수 있다")
	elseif not Bond.opened(s.hero.bond, Rift.DATA.npc) then
		return riftReply(s, nil, "먼저 인사를 나눠야 한다") -- 만나면 열리는 사람(토벌대장 — 2026-10-16)
	end
	local why = Rift.canEnter(s.hero, t)
	if why then
		return riftReply(s, nil, why)
	end
	riftSerial += 1
	local key = t.id .. "#" .. riftSerial
	local room = roomOf(key)
	local sc = SCENES.scenes[key]
	local going: { any } = { s }
	for _, uid in Party.members(book, player.UserId) do
		local ms = byUser[uid]
		-- 같은 맵의 파티원이 함께 들어간다 — 그 사람도 토벌대장과 인사를 나눴고 · 장면(퀘스트 연출)을 보는 중이 아닐 때만(2026-10-18 검토: 인사 전의 파티원 · 장면 중인 파티원도 끌려갔다)
		if ms and ms ~= s and ms.hero and ms.hero.alive and ms.scene == s.scene and not ms.shop and not ms.leaving and not ms.hero.inCheck and #going < Rift.DATA.party and not Rift.canEnter(ms.hero, t)
			and Bond.opened(ms.hero.bond, Rift.DATA.npc) and not ms.hero.inCine then
			table.insert(going, ms)
		end
	end
	local group = {}
	for i, ms in going do
		table.insert(group, { ms, key, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
		Analytics.custom(ms, "RiftEnter", 1, t.id)
	end
	World.moveGroup(group) -- (한꺼번에 — 2026-11-12)
	toRoom(key, "RiftView", Rift.view(room))
	return riftReply(s, true)
end
-- 완료: 그 방의 사람마다 보상(오늘 횟수가 남았으면 경험치 · 달돈 · 달가루 · 확률로 장비). 횟수가 없으면 보상 없이 끝낸 수만 센다
local function riftPay(key: string, room)
	local t = Rift.tier(room.rift.tier)
	local now = os.time()
	if Rift.isDungeon(t) then
		-- 던전 완료(2026-10-21): 오늘 처음이면 끝낸 때 내 레벨의 한 레벨 경험치의 pay.need배를 한꺼번에 · 하루 한 번(한국 시간 자정에 다시)
		for _, s in inRoom(key) do
			local h = s.hero
			s.dirty = true
			if not Rift.dungeonMark(h.rift, t.id, now) then
				fire("RiftPay", s.player, { none = true, dungeon = true })
				continue
			end
			local xp = Rift.dungeonXp(h.level)
			local ups = Hero.gainXp(h, xp)
			Analytics.custom(s, "DungeonClear", 1, t.id)
			if s.acct then
				require(lune.sim.winter).count(s.acct.wn, "dungeon", 1) -- 겨울 패스의 미션(2026-11-24 — 그날 그 던전의 첫 완료만: 위의 dungeonMark)
				World.winterMark(s, "dungeon", t.id) -- 눈꽃 여정(2026-11-27)
			end
			fire("Gain", s.player, { xp = xp, ups = ups, level = h.level })
			if ups > 0 then
				fire("Quests", s.player, Quests.view(h.quests))
				sendWho(key)
			end
			sendSelf(s)
			fire("RiftPay", s.player, { xp = xp, dungeon = true })
		end
		return
	end
	for _, s in inRoom(key) do
		local h = s.hero
		h.rift.clears += 1
		s.dirty = true
		if s.acct then
			Achieve.add(s.acct.ach, "rift") -- 업적: 토벌을 n번
			Cash.passAdd(s.acct, "rift", now) -- 달빛 패스: 토벌 한 번 = 달빛 3
			require(lune.sim.winter).count(s.acct.wn, "rift", 1) -- 겨울 패스의 미션(2026-11-24)
			World.winterMark(s, "rift", t.id) -- 눈꽃 여정(2026-11-27)
		end
		Analytics.custom(s, "RiftClear", 1, t.id)
		if not Rift.use(h.rift, now) then
			fire("RiftPay", s.player, { none = true, left = 0 })
			continue
		end
		local pay = t.pay
		local xp = Rift.riftXp(t, h.level) -- (Lv.200이면 0 — 받지 못하는 경험치를 화면에 적지 않게 · 2026-12-11 S721)
		local ups = Hero.gainXp(h, xp)
		h.money += pay.money
		h.dust += pay.dust
		local gear = Rift.rollGear(t, room.lootRng, h.class)
		local full = false
		if gear then
			if Bag.add(h, gear) then
				sendBag(s)
			else
				gear, full = nil, true
			end
		end
		fire("Gain", s.player, { xp = xp, ups = ups, level = h.level, money = pay.money, dust = pay.dust }) -- 달돈 · 달가루도 획득 알림에(2026-10-18 검토)
		if ups > 0 then
			fire("Quests", s.player, Quests.view(h.quests))
			sendWho(key)
		end
		sendSelf(s)
		sendBag(s)
		fire("RiftPay", s.player, { xp = xp, money = pay.money, dust = pay.dust, gear = gear, gearName = if gear then Items.name(gear) else nil, full = full, left = Rift.left(h.rift, now) })
	end
end

Ops.onRift, Ops.riftPay = onRift, riftPay

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	book, byUser, fire, inRoom, nearNpcId, roomOf, sendBag, sendSelf, sendWho, sessions, toRoom = d.book, d.byUser, d.fire, d.inRoom, d.nearNpcId, d.roomOf, d.sendBag, d.sendSelf, d.sendWho, d.sessions, d.toRoom
	for _, name in { "book", "byUser", "fire", "inRoom", "nearNpcId", "roomOf", "sendBag", "sendSelf", "sendWho", "sessions", "toRoom" } do
		assert(d[name] ~= nil, "riftOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
