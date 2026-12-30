-- 문 · 포탈을 지나 다른 장면으로 가기(Net "Travel" — onTravel)와 쓰러진 뒤 마을로 돌아가기(Net "Return" — onReturn) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다. World.start가 Ops.onTravel · Ops.onReturn을 outside()로 감싸 신호에 단다(옮기기 전과 같다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Hero = require(lune.sim.hero)
local Party = require(lune.sim.party)
local Quests = require(lune.sim.quests)
local Rift = require(lune.sim.rift) -- 수정 틈 토벌(은달 항구의 반복 던전 — 2026-10-16)
local SCENES = require(lune.data["scenes.generated"])
local Tutorial = require(lune.sim.tutorial) -- 튜토리얼 「달빛 꿈」(2026-10-14)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local book, fire, moveTo, place, riftExitSpot, roomOf, rooms, roster, sendParty, sendSelf, sendWho, sessions, tutChanged -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

local function onTravel(player, to: string)
	local s = sessions[player]
	if not s or not s.hero or not s.hero.alive then
		return nil
	end
	local scene = SCENES.scenes[s.scene]
	for _, p in scene.portals do
		if p.to == to and math.abs(p.x - s.hero.x) <= 28 and math.abs(p.y - s.hero.y) <= 28 then
			if p.dungeon or p.weekly then
				return nil -- 던전의 문(2026-10-21) · 보스의 문(2026-10-24): 맵을 옮기지 않는다 — 앞에서 ↑ = 던전 · 보스 창(들어가기는 Rift · Week "enter")
			end
			if not Quests.portalOpen(s.hero.quests, p) then
				return nil -- 그 퀘스트를 받아야 · 끝내야 열리는 문(달의 사당 안의 「사당 지하」 · 마을의 나루): 화면에도 보이지 않는다
			end
			local waking = Tutorial.isDream(s.scene)
			if waking and not Tutorial.canExit(s.hero.tut) then
				return nil -- 꿈의 빛나는 문: 미션을 다 하기 전에는 열리지 않는다
			end
			-- @home = 들어온 마을(개인 연무장의 나가는 문 — 2026-10-26): 마지막으로 들른 마을 · 작은 마을(없으면 시작 마을) · 그 마을의 연무장 문 앞으로(아래 back)
			if to == "@home" then
				to = if s.hero.home and SCENES.homes[s.hero.home] and rawget(SCENES.scenes, s.hero.home) then s.hero.home else SCENES.start
			end
			local dest = SCENES.scenes[to]
			local x, y = dest.spawn.x, dest.spawn.y
			for _, back in dest.portals do
				if back.to == SCENES.base(s.scene) then -- (따로 된 방에서 나왔으면 그 장면의 문으로)
					x, y = back.x, back.y
				elseif back.weekly and require(lune.sim.weekly).boss(back.weekly) and require(lune.sim.weekly).isRoomOf(require(lune.sim.weekly).boss(back.weekly), SCENES.base(s.scene)) then -- (지역 이름의 한도 — 여기서 부른다 · 방이 여럿인 보스는 그 가운데 어느 방이든)
					x, y = back.x - 30, back.y -- 보스 방에서 걸어 나왔다: 그 보스의 문 앞(2026-10-27 — 그림자 능선 꼭대기의 무너진 아치. 전에는 그 맵의 처음 자리로 떨어졌다)
				end
			end
			local broom = rooms[s.field]
			if broom and broom.box then
				to, x, y = World.boxDoor(broom.box.boss) -- 보상의 방에서 나왔다: 그 보스의 문 앞(2026-10-28 — 방의 문은 하나라도 보스마다 다른 곳으로)
			end
			if SCENES.base(s.scene) == "in_gboss" and World.gbossOut then
				World.gbossFinish(s) -- (2026-11-24 저녁) 길드 보스의 방에서 문으로 나왔다: 그때까지의 기록을 적고 들어온 자리로
				to, x, y = World.gbossOut(s)
			end
			if SCENES.base(s.scene) == require(lune.sim.santa).DATA.scene and World.santaOut then
				to, x, y = World.santaOut(s) -- 산타 레이드의 방에서 문으로 나왔다: 들어온 자리로(2026-12-21 S829b)
			end
			if SCENES.base(s.scene) == "ct_guild" and to == "ct" then
				to, x, y = World.guildOut(s) -- (2026-11-24) out of the guild house: back to the spot the player came from (a town) - else next to the guild clerk
				s.guildIn = nil
			end
			local fromTier = Rift.tierOfKey(s.scene)
			if fromTier then
				x, y = riftExitSpot(fromTier) -- 토벌에서 나왔다: 토벌대장 앞 · 던전에서 나왔다: 그 문 앞
			end
			local from = s.scene
			if waking and not s.hero.tut.course then
				x += World.WAKE_STEP -- (사당의 처음 자리는 나가는 문의 자리다 — 2026-11-19 새 플레이어 조사: 깨자마자 ↑ 한 번에 마을로 나가 사제를 지나쳤다 → 문에서 조금 안쪽에 선다)
			end
			place(s, to, x, y)
			to = s.scene -- 파티마다 따로 들어가는 장면이면 그 파티의 방(r1c4#5)
			if waking then -- 꿈에서 깨어났다: 튜토리얼을 마친다 · 이 계정의 다음 캐릭터는 건너뛸 수 있다
				Tutorial.finish(s.hero.tut)
				if s.acct then
					s.acct.tutDone = true
				end
				s.dirty = true
				sendSelf(s)
			end
			local room = roomOf(s.field):describe(s.hero.id)
			room.who = roster(to)
			sendWho(from)
			sendWho(to)
			sendParty(Party.members(book, player.UserId)) -- 파티원이 어느 맵에 있는지 바뀌었다
			return { scene = to, x = s.hero.x, y = s.hero.y, room = room } -- place가 땅 속에서 꺼낸 자리(2026-10-21)
		end
	end
	return nil
end

-- 쓰러진 사람이 마을로 돌아간다(「마을로 돌아갈까요?」 상자의 단추). 쓰러지고 조금 지난 뒤부터 받는다.
--  돌아가는 곳 = 마지막으로 들른 마을 · 작은 마을(없으면 시작 마을 — 설계 journey.js의 HOMES). 마을 사이를 바로 오가는 기능은 없다(사용자 2026-10-11: 걸어서 다닌다)
local function onReturn(player)
	local s = sessions[player]
	if not s or not s.hero or not Hero.canReturn(s.hero) then
		return
	end
	-- 주간 보스의 방에서 싸우는 동안(2026-10-27 데스 카운트 — sim/weekly.luau): 마을로 가지 않는다. 하나 쓰고 그 방의 처음 자리에서 일어난다(「일어나기」) ·
	--  다 썼으면(「나가기」) 보스의 문 앞으로. 파티원의 소생으로 일어난 사람은 여기에 오지 않는다(줄지 않는다)
	local wroom = rooms[s.field]
	if wroom and wroom.weekly and (wroom.weekly.state == "clear" or wroom.weekly.state == "fail") then -- (fail = 시간이 다 됐다: 곧 모두 문 앞으로 간다 — 2026-12-31 S922 전에는 혼자 마을로 떨어졌다)
		-- (2026-11-19 검토: 보스가 쓰러질 때 쓰러져 있던 사람이 보상의 방으로 옮겨지기 전에 단추를 누르면 마을로 가 버려 보상의 방에 들지 못했다 — 그 방의 처음 자리에서 일어난다 · 데스 카운트는 쓰지 않는다)
		local sc = SCENES.scenes[s.scene]
		moveTo(s, s.scene, sc.spawn.x, sc.spawn.y)
		return
	end
	if wroom and wroom.weekly and wroom.weekly.state == "fight" then
		local Weekly = require(lune.sim.weekly) -- (지역 이름의 한도 — 여기서 부른다)
		if Weekly.useLife(wroom, s.hero.id) > 0 then
			local sc = SCENES.scenes[s.scene]
			moveTo(s, s.scene, sc.spawn.x, sc.spawn.y)
		else
			local b = Weekly.boss(wroom.weekly.boss)
			local dsc = SCENES.scenes[b.door.scene]
			local dy = dsc.spawn.y
			for _, p in dsc.portals do
				if p.weekly == b.id then
					dy = p.y
				end
			end
			moveTo(s, b.door.scene, b.door.x - 30, dy)
		end
		return
	end
	-- 던전 · 토벌에서 쓰러졌다: 먼 마을이 아니라 걸어 나올 때와 같은 자리(그 던전의 문 앞 · 토벌대장 앞)로(2026-12-27 S868 — 그 문까지 다시 걸어와야 했다. 오늘 횟수는 깼을 때만 준다)
	local tier = Rift.tierOfKey(s.scene)
	if tier then
		local x, y = riftExitSpot(tier)
		moveTo(s, if Rift.isDungeon(tier) then tier.door.scene else Rift.DATA.scene, x, y)
		return
	end
	Hero.revive(s.hero)
	local homeKey = if s.hero.home and SCENES.homes[s.hero.home] and SCENES.scenes[s.hero.home] then s.hero.home else SCENES.start
	if not s.hero.tut.done and SCENES.scenes[Tutorial.dataOf(s.hero.tut).scene] then
		homeKey = if Tutorial.isDream(s.scene) then s.scene else Tutorial.dataOf(s.hero.tut).scene -- 꿈(튜토리얼)에서 쓰러지면 꿈의 처음으로(마을로 나가지 않는다 · 그 꿈의 방 그대로)
	end
	local scene = SCENES.scenes[homeKey]
	local from = s.scene
	place(s, homeKey, scene.spawn.x, scene.spawn.y, true)
	local room = roomOf(s.field):describe(s.hero.id)
	room.who = roster(s.scene)
	fire("Revive", s.player, { scene = s.scene, x = s.hero.x, y = s.hero.y, room = room })
	if Tutorial.isDream(homeKey) then
		tutChanged(s) -- 꿈에서 되살아났다: 물약 미션이면 다시 조금 다친 채로(체력이 가득하면 물약을 마실 수 없어 미션이 막혔다 — 2026-10-18 검토)
	end
	sendSelf(s)
	sendWho(from)
	sendWho(s.scene)
	sendParty(Party.members(book, s.hero.id))
end

Ops.onTravel, Ops.onReturn = onTravel, onReturn

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	book, fire, moveTo, place, riftExitSpot, roomOf, rooms, roster, sendParty, sendSelf, sendWho, sessions, tutChanged = d.book, d.fire, d.moveTo, d.place, d.riftExitSpot, d.roomOf, d.rooms, d.roster, d.sendParty, d.sendSelf, d.sendWho, d.sessions, d.tutChanged
	for _, name in { "book", "fire", "moveTo", "place", "riftExitSpot", "roomOf", "rooms", "roster", "sendParty", "sendSelf", "sendWho", "sessions", "tutChanged" } do
		assert(d[name] ~= nil, "travelOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
