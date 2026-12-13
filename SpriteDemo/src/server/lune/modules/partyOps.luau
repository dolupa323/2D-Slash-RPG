-- 파티의 요청(Net "Party" — 초대 · 받기 · 거절 · 나가기 · 이 서버의 사람 목록)과 파티를 묻는 World 함수들(partyShut · placeFor · partyWho · sameParty · sceneOf) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  파티에서 빼기(partyLeave)는 나가기 · 접속 끊김이 같이 써서 world.luau에 남겼다. world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Party = require(lune.sim.party)
local SCENES = require(lune.data["scenes.generated"])
local Tutorial = require(lune.sim.tutorial) -- 튜토리얼 「달빛 꿈」(2026-10-14)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local book, byUser, fire, isBot, partyLeave, sendParty, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 파티: 초대 · 받기 · 거절 · 나가기 · 이 서버의 사람 목록(who — 2026-11-21). 처음부터 맺는다(사용자 2026-10-13: "게임시작부터 그냥 열리면되지 왜 10부터인가요?" — 전에는 Lv.10부터였다). 초대는 같은 맵에 있는 사람에게만.
--  문턱은 공방의 창 목록(data/ui.generated.luau의 windows — 파티 창이 열리는 레벨)에서 읽는다: 화면과 서버가 같은 수를 쓴다
local PARTY_FROM = 1
for _, w in require(ReplicatedStorage.shared.lune.data["ui.generated"]).windows do
	if w.id == "party" then
		PARTY_FROM = w.from
	end
end
local function partyNote(player, why: string)
	fire("ItemDone", player, { action = "party", ok = false, why = why })
end
Ops.world.PARTY_AGAIN = 10 -- 거절한 사람을 다시 초대할 수 있을 때까지(초) [제가 정한 것]
Ops.world.PARTY_RESEND = 45 -- 답이 없던 초대를 같은 사람에게 다시 보낼 수 있을 때까지(초 — 초대가 살아 있는 30초 + 15초) [제가 정한 것]
-- 2026-11-21 플레이어의 의견(사용자 "스크린샷에 파티의견 반영해주고"): 「파티 초대를 같은 서버에 있는 사람이면 다 보낼 수 있게 … 파티원 위치도 표시해 주셨으면」
--  → 초대는 이 서버에 캐릭터로 들어와 있는 사람이면 맵이 달라도 된다(그 전: 같은 맵의 사람만). 주고받지 못하는 곳 = 튜토리얼의 꿈(처음 온 사람에게 모르는 사람의 초대가 뜨지 않게) · 매크로 감옥 [제가 정한 것]
--  멀리서도 보낼 수 있게 된 만큼, 답이 없던 초대를 같은 사람에게 곧바로 되풀이해 띄우지 못하게 PARTY_RESEND초를 둔다(받거나 거절하면 풀린다)
function Ops.world.partyShut(s): boolean
	local sc = if s.scene then SCENES.scenes[s.scene] else nil
	return s.scene == nil or Tutorial.isDream(s.scene) or (sc ~= nil and sc.jail == true)
end
-- 이 서버의 사람들(파티 창의 초대 목록 — Party "who"): { id, name, class, level, scene } — 초대를 받을 수 없는 곳의 사람은 뺀다
-- 보는 사람(viewer — 세션)에게 알려 줄 자리: 닫힌 지역의 맵 · 공개하지 않는 보스의 방(shared/lune/ui/partyPlace.luau Place.hidden)은 관리자에게만 — 아니면 false(화면은 빈 글)
function Ops.world.placeFor(scene: any, viewer: any): any
	if require(lune.ui.partyPlace).hidden(scene) and not (viewer and viewer.player and not isBot(viewer.player) and Admin.is(viewer.player)) then
		return false
	end
	return scene
end
function Ops.world.partyWho(viewer: any)
	local list = {}
	for _, o in sessions do
		if o.hero and o.scene and o.name ~= "" and not World.partyShut(o) then
			table.insert(list, { id = o.player.UserId, name = o.name, class = o.hero.class, level = o.hero.level, scene = World.placeFor(o.scene, viewer) })
		end
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end
local function onParty(player, action: string, target: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	local me = player.UserId
	if action == "who" then
		fire("PartyWho", player, World.partyWho(s))
		return
	end
	if action == "invite" then
		local other = if typeof(target) == "number" then byUser[target] else nil
		if s.hero.level < PARTY_FROM then
			return partyNote(player, ("파티는 Lv.%d부터 맺는다"):format(PARTY_FROM))
		elseif not other or not other.hero then
			return partyNote(player, "이 서버에 없는 사람이다")
		elseif other ~= s and (World.partyShut(s) or World.partyShut(other)) then
			return partyNote(player, "지금은 초대할 수 없는 곳에 있다")
		elseif s.inviteSent and World.now - (s.inviteSent[target] or -1e9) < World.PARTY_RESEND and not Party.ask(book, target, World.now) then
			return partyNote(player, "방금 초대한 사람이다 — 잠시 뒤에 다시 초대한다")
		elseif other.hero.level < PARTY_FROM then
			return partyNote(player, ("상대가 Lv.%d이 안 됐다"):format(PARTY_FROM))
		elseif s.inviteWait and (s.inviteWait[target] or 0) > World.now then
			return partyNote(player, "방금 거절한 사람이다 — 잠시 뒤에 다시 초대한다") -- (2026-11-19 검토: 거절하자마자 다시 보낼 수 있어 초대 창을 되풀이해 띄울 수 있었다 — 거절한 뒤 PARTY_AGAIN초)
		end
		local ok, why = Party.invite(book, me, target, World.now)
		if not ok then
			return partyNote(player, why)
		end
		s.inviteSent = s.inviteSent or {}
		s.inviteSent[target] = World.now
		fire("PartyAsk", other.player, { from = me, name = s.name })
		if isBot(other.player) then
			other.botAccept = World.now + 1 -- 확인용 가짜 사람은 조금 뒤에 받는다
		end
	elseif action == "accept" then
		local asked = Party.ask(book, me, World.now)
		local party, why = Party.accept(book, me, World.now)
		fire("PartyAsk", player, { from = false })
		if not party then
			return partyNote(player, why)
		end
		local inviter = asked and byUser[asked.from]
		if inviter and inviter.inviteSent then
			inviter.inviteSent[me] = nil -- 받았다: 나갔다가 다시 초대할 때 기다리지 않는다
		end
		-- 업적: 다른 사람과 처음 파티를 맺는다 — 들어온 사람과 파티의 다른 사람들 모두(이미 해낸 사람에게는 셈만 오른다)
		for _, uid in party.members do
			local ms = byUser[uid]
			if ms and ms.acct then
				Achieve.add(ms.acct.ach, "party")
			end
		end
		sendParty(party.members)
	elseif action == "decline" then
		local from = Party.decline(book, me)
		fire("PartyAsk", player, { from = false })
		local fs = from and byUser[from]
		if fs then
			fs.inviteWait = fs.inviteWait or {}
			fs.inviteWait[me] = World.now + World.PARTY_AGAIN
			if fs.inviteSent then
				fs.inviteSent[me] = nil -- 거절했다: 거절 뒤의 기다림(PARTY_AGAIN)만 본다
			end
			partyNote(fs.player, ("%s — 초대를 거절했다"):format(s.name))
		end
	elseif action == "leave" then
		local left = partyLeave(me)
		sendParty(left)
		sendParty({ me })
	end
end

-- 같은 파티인가 · 어느 맵에 있나(채팅이 누구에게 갈지 정할 때 쓴다 — server/lune/modules/chat.luau)
function Ops.world.sameParty(a: number, b: number): boolean
	return Party.same(book, a, b)
end
function Ops.world.sceneOf(userId: number): string?
	local s = byUser[userId]
	return if s and s.hero then s.scene else nil
end

Ops.onParty = onParty

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	book, byUser, fire, isBot, partyLeave, sendParty, sessions = d.book, d.byUser, d.fire, d.isBot, d.partyLeave, d.sendParty, d.sessions
	for _, name in { "book", "byUser", "fire", "isBot", "partyLeave", "sendParty", "sessions" } do
		assert(d[name] ~= nil, "partyOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
