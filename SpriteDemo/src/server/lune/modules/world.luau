-- 「달의 계승자」 서버의 세계 — 사람들이 어느 장면에 있는지, 장면마다의 방(졸개 · 떨어진 것), 싸움의 판정과 보상.
--  셈은 shared/lune/sim(room · hero)이 하고, 여기는 사람(Player)과 패킷을 그 셈에 잇는 일만 한다.
--  서버 시간은 tick이 흘린 시간(World.now)으로 센다 — 테스트가 tick을 직접 불러 똑같이 돌릴 수 있다.
--  저장은 계정 하나에 통째로 한다(store.luau · sim/account.luau): 그 사람의 캐릭터들 + 캐릭터들이 같이 쓰는 창고. 들어올 때 읽고, 바뀌면 표시해 두었다가 틈틈이, 그리고 나갈 때 쓴다.
--  들어온 사람은 먼저 캐릭터 고르기 화면에 있다(Ready가 계정의 캐릭터들을 준다) — 만들기 · 삭제 · 들어가기는 Chars 패킷. 들어가야 세계에 캐릭터가 선다.
--  캐릭터의 이름은 만들 때 짓는다(Roblox의 이름을 쓰지 않는다 — 사용자 2026-10-10). 겹치는 이름은 이름 장부(store.luau)가 막고, 글 거르기(TextService)를 거친다.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Net = require(lune.net.net)
local G = require(lune.config.game)
local N = require(lune.config.numbers)
local SCENES = require(lune.data["scenes.generated"])
local COMBAT = require(lune.data["combat.generated"])
local Hero = require(lune.sim.hero)
local Account = require(lune.sim.account)
local Rank = require(lune.sim.rank) -- 명예의 전당(순위판 셋)
local Room = require(lune.sim.room)
local Caster = require(lune.sim.caster) -- 몸을 옮기는 스킬의 목록(Caster.MOVERS — onMove)
local Bag = require(lune.sim.bag)
local Items = require(lune.sim.items)
local Party = require(lune.sim.party)
local Quests = require(lune.sim.quests)
local Daily = require(lune.sim.daily) -- 일일 의뢰(마을의 게시판)
local Tutorial = require(lune.sim.tutorial) -- 튜토리얼 「달빛 꿈」(2026-10-14)
local Cine = require(lune.cine) -- 퀘스트 연출(2026-10-15): 본 장면의 id를 거른다
local Market = require(lune.sim.market) -- 경매장의 셈(장부를 바꾸는 법 · 맡긴 것과 견주는 법)
local Format = require(lune.ui.format) -- 글 속의 {이름}을 채운다(경매장의 알림)
local Kit = require(lune.sim.kit)
local Buffs = require(lune.sim.buffs)
local Quick = require(lune.ui.quick) -- 스마트폰의 단추 배치(단추가 없는 칸의 것을 옮긴다)
local Passives = require(lune.sim.passives) -- 2~4차의 패시브(충격파 · 넘치는 힘 · 꺼지지 않는 불은 여기서 때를 본다)
local CLASSES = require(lune.data["classes.generated"])
local Store = require(script.Parent.store)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)
local SHOPSPACE = require(lune.data["bm.generated"]).shop.space -- 달빛 상점의 공간(글 · 키)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Attend = require(lune.sim.attend) -- 출석(계정에 하루 한 칸 — 2026-10-15)
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Rift = require(lune.sim.rift) -- 수정 틈 토벌(은달 항구의 반복 던전 — 2026-10-16)
local Voyage = require(lune.sim.voyage) -- 배(초승달 마을 ↔ 은달 항구 — 선장에게 말을 건다 · 2026-10-16)
local Bond = require(lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(캐릭터마다 — 2026-10-16)

local TICK = 1 / 20
local SNAP_EVERY = 2 -- 걸음 몇 번에 한 번 졸개의 모습을 보낸다(초당 10번)
local MOVE_SLACK = 90 -- 한 번의 보고에서 이보다 멀리 가 있으면 믿지 않는다(도트)
-- 시간에 따른 몫(2026-10-18 검토): 보고마다 MOVE_SLACK까지 받으면 연달아 보내 순식간에 맵 끝까지 갔다(1초에 1,800점쯤) — 가로로는 1초에 MOVE_RATE점씩 차고
--  MOVE_CAP점까지 모이는 몫 안에서만 받는다. 달리기 92점/초 · 버프 · 1차 대쉬(짧게 200~520점/초)가 넉넉히 들어간다. 맵을 옮긴 직후의 첫 보고는 JUMP_SLACK 안에서만
local MOVE_RATE, MOVE_CAP, JUMP_SLACK = 300, 180, 360
-- 위로 가는 몫(2026-10-18 검토: 세로는 보고마다 180점까지만 보아 연달아 보내면 날았다) — 1초에 UP_RATE점씩 차고 UP_CAP점까지.
--  뛰기 57점 + 공중 뛰기 41점(0.8초쯤) · 사다리 1초에 80점 · 도약 49점이 넉넉히 든다. 떨어지는 것(아래로)은 세지 않는다
local UP_RATE, UP_CAP = 240, 160
-- 그 자리 가까이(MOVE_SLACK 안)에 맵의 바닥이 뚫린 칸이 있는가 — 거기서만 맵 아래로 떨어질 수 있다(onMove의 시작 자리 받기)
local function holeNear(scene, x: number): boolean
	local bottom = scene.h - 1
	for tx = math.floor((x - MOVE_SLACK) / G.TILE), math.floor((x + MOVE_SLACK) / G.TILE) do
		if tx >= 0 and tx < scene.w and string.sub(scene.rows[bottom + 1], tx + 1, tx + 1) ~= "#" then
			return true
		end
	end
	return false
end
-- 장면을 옮긴 뒤 화면이 열릴 때까지(화면은 막을 치고 새 장면의 그림을 불러온다 — client/lune/curtain.luau):
--  LOAD_GUARD = 그동안 피해를 받지 않는 가장 긴 시간(초). 화면이 열려 첫 자리 보고나 첫 기술이 오면 거기서부터 보통의 들어선 뒤 보호(RULES.arrive)로 바뀐다
--  LOAD_STALE = 서버가 먼저 옮긴 뒤(마을로 돌아가기 · 관리 이동) 이 시간(초) 안에 온, 옮겨 놓은 자리에서 먼 자리 보고는 옮겨지기 전에 떠난 늦은 보고로 보고 받지 않는다(옛 장면의 자리를 새 장면의 자리로 믿지 않는다)
local LOAD_GUARD, LOAD_STALE = 12, 2
local WARP_SLACK, WARP_TIME = 280, 1.5 -- 2~4차의 스킬을 쓴 직후(초)에는 이만큼(도트) 멀리 간 자리도 받는다 — 순간이동하는 스킬(연막 순보 · 급습 · 연쇄 순보 …)과 길게 내달리는 스킬
local SAVE_EVERY = 60 -- 바뀐 캐릭터를 이 간격(초)으로 저장한다
local STOP_WAIT = 20 -- 서버가 닫힐 때 쓰고 있는 저장을 기다리는 시간의 위(초 — 로블록스가 닫히는 서버에 주는 30초 안)
-- 같은 계정이 다른 서버에서 하는 중일 때(modules/store.luau의 잠금): 이만큼 다시 물어 보고(서버를 옮겨 올 때 앞 서버가 저장을 끝내고 잠금을 푼다) 끝내 안 풀리면 내보낸다
-- 계정을 잡을 때 기다리는 수 · 사이(초) — 1.5초 x 24번 = 36초.
--  2026-10-21 퍼블리시한 게임의 오류 보고: 게임을 고쳐 올린 때(서버들이 닫히며 사람들을 새 서버로 옮김) 「계정을 다른 서버가 잡고 있다 — 내보낸다」가 열 명 넘게.
--  닫히는 서버는 Roblox가 주는 30초 안에 모두를 저장하고 잠금을 푸는데(World.stop), 전에는 새 서버가 7.5초(1.5초 x 6번)만 기다리고 내보냈다 → 30초보다 길게 기다린다
--  (화면은 서버가 답할 때까지 2초마다 다시 묻는다 — 60초까지: client boot의 Ready)
local LOCK_TRIES, LOCK_WAIT = 24, 1.5
-- (내보내는 글은 로블록스의 창이 띄운다 — 우리 글꼴 · 영문 바꾸기를 거치지 않아 두 말로 함께 적는다: 2026-10-27 영문)
local LOCK_KICK = "이 계정은 다른 서버에서 하는 중입니다. 잠시 뒤에 다시 들어와 주세요. / This account is playing on another server. Please rejoin in a moment."
local LOAD_KICK = "저장소가 지금 답하지 않습니다. 잠시 뒤에 다시 들어와 주세요. / Save data is not responding right now. Please rejoin in a moment." -- 계정을 읽지 못했다(2026-10-18 검토: 빈 계정으로 들여보내면 저장된 것을 덮어썼다)
local function holdAccount(userId: number): boolean
	return Store.lock == nil or Store.lock(userId) == true
end
local function kick(player, text: string)
	pcall(function()
		player:Kick(text)
	end)
end

local World = {}
Analytics.levelHook = function(s, from, to) -- 레벨 시간(밸런스 근거 — 2026-11-29: World.statLevel · 분석이 레벨업을 볼 때 부른다)
	World.statLevel(s, from, to)
end
-- 이동 몫을 지금까지의 시간만큼 채운다(onMove · skillPlace)
--  흐른 시간 = 서버 시계(World.now)와 실제 시계(os.clock) 가운데 긴 것: 서버가 잠깐 멈추면 World.now는 0.25초까지만 흐르게 되어 있어(Heartbeat의 acc),
--  그동안 정상으로 걸은 거리도 몫을 넘어 되돌려질 수 있었다(2026-10-18 검토 — 자동 검사는 World.now만 흘린다)
local function refillMove(s)
	local clock = os.clock()
	local dt = math.max(0, World.now - (s.moveAt or World.now), clock - (s.moveClock or clock))
	s.moveBudget = math.min(MOVE_CAP, (s.moveBudget or MOVE_CAP) + dt * MOVE_RATE)
	s.upBudget = math.min(UP_CAP, (s.upBudget or UP_CAP) + dt * UP_RATE)
	s.moveAt, s.moveClock = World.now, clock
end
-- 기술을 쓴 자리: 화면이 말한 자리가 서버가 아는 자리 곁(가로 40 · 세로 60)이면 받아 적는다 — 이동 몫에서 뺀다(2026-10-18 검토:
--  몫 밖이라, 받아 주지 않을 기술 요청을 연달아 보내 1초에 300점 넘게 옆으로 · 480점 위아래로 갔다)
local function skillPlace(s, x: number, y: number)
	local hero = s.hero
	local dx = math.abs(x - hero.x)
	if dx > 40 or math.abs(y - hero.y) > 60 then
		return
	end
	refillMove(s)
	local up = math.max(0, hero.y - y)
	if dx <= s.moveBudget and up <= s.upBudget then
		s.moveBudget -= dx
		s.upBudget -= up
		hero.x, hero.y = x, y
	end
end
World.now = 0

local sessions = {} -- [Player] = { player, hero, scene, skill = { id, seg, at }, moved }
local leaving = {} -- [UserId] = true — 나가며 저장하는 중(World.removePlayer · addPlayer가 기다린다)
local rooms = {} -- [장면 이름] = Room
local pending = {} -- 조금 뒤에 풀 판정들 { at, fn } · 1차 기술의 타면 cast(그 판 = s.skill) · seg(구간)도
local ticks = 0
local acc = 0
local seed = 20261006
local questRng = Random.new(seed + 78) -- 퀘스트의 모으는 물건을 굴린다(기술 판정보다 앞에 있어야 한다)

local byUser = {} -- [사람 번호] = 그 사람의 자리(sessions의 것)
local book = Party.newBook() -- 파티 장부(sim/party.luau)

-- 확인용 가짜 사람인가. 가짜 사람은 표(table)이고, 진짜는 Player다 — 진짜 Player에서 없는 값을 읽으면 오류가 나므로 꼭 이 함수로 묻는다
local bots = {} -- [가짜 사람] = true
local function isBot(player): boolean
	return bots[player] == true
end

-- 보내기는 여기를 거친다. 가짜 사람에게는 보내지 않는다
local function fire(name: string, player, ...)
	if isBot(player) then
		return
	end
	Net.FireClient(name, player, ...)
end

local function roomOf(key: string)
	local room = rooms[key]
	if not room then
		seed += 1
		room = Room.new(key, SCENES.scenes[key], Random.new(seed))
		-- 방이 스스로 치는 것(독 · 소환 · 장판)도 그 순간의 같은 맵 파티원과 경험치 · 퀘스트를 나눈다(2026-10-18 검토 — 전에는 쓴 사람 혼자)
		room.matesOf = function(h)
			return World.matesIn(key, h)
		end
		room.alliesOf = function(h) -- 치유 · 수호령이 닿는 같은 맵의 파티원 모두(레벨 차이를 보지 않는다 — 2026-10-24)
			return World.alliesIn(key, h)
		end
		rooms[key] = room
	end
	return room
end

-- 그 방에 있는 사람들. 달빛 상점에 들어가 있는 사람(s.shop)은 빠진다(2026-10-21 사용자 "메이플스토리 캐시샵처럼 아예 무적공간으로 들어가버리는 형태"):
--  다른 사람의 이름표에서 사라지고 · 방이 돌 때 몬스터가 노리거나 때리지 못하고(room:step에 들지 않는다) · 방의 소식을 받지 않는다. 나오면 moveTo로 같은 자리에 다시 들어온다
local function inRoom(key: string)
	local list = {}
	for _, s in sessions do
		if s.hero and s.scene == key and not s.shop then
			table.insert(list, s)
		end
	end
	return list
end

local function toRoom(key: string, name: string, ...)
	for _, s in inRoom(key) do
		fire(name, s.player, ...)
	end
end
-- 그 방에서 그 사람의 남은 것(늦은 타 · 놓인 것 · 달 수정)을 버린다(Room:forget) — 걷힌 달 수정(무니 2026-11-23)은 방에 남은 사람들에게 알린다
local function forgetIn(room, key: string, hero)
	local gone = room:forget(hero)
	if gone then
		toRoom(key, "Crystal", { add = {}, gone = gone })
	end
end

-- 그 방 사람들의 이름표를 방 사람들에게 다시 알린다(누가 들고 났을 때 · 레벨이 올랐을 때)
local function roster(key: string)
	local list = {}
	for _, s in inRoom(key) do
		-- pet = 꺼내 둔 펫 · ride = 탄 탈것(2026-10-20 — 다른 사람의 화면도 같이 그린다)
		local bm = s.acct and s.acct.bm
		table.insert(list, { id = s.hero.id, name = s.name, class = s.hero.class, level = s.hero.level, pet = bm and bm.petOut or false, pets = if bm then Cash.petsOut(bm) else {}, ride = if s.riding and bm then bm.mount else false, look = s.hero.look, wskin = Cash.heroWskin(s.acct, s.hero), -- wskin = 그 캐릭터가 낀 캐시 무기(2026-11-03 — 전에는 계정의 것)
			 dskin = bm and bm.dskin or false, bubble = bm and bm.bubble or false, ntag = bm and bm.ntag or false, title = s.hero.title or false, guild = s.hero.gname or false }) -- ntag = 장착한 이름표 테두리(2026-11-10) -- bubble = 장착한 말풍선 꾸밈(2026-11-07) -- dskin = 장착한 데미지 스킨(2026-10-29 — 그 사람이 때린 숫자의 모습) -- look = 무기 · 로브 색(염색 — 2026-10-22) · wskin = 장착한 캐시 무기(2026-10-23) · title = 단 칭호(2026-10-26)
	end
	return list
end
local function sendWho(key: string)
	toRoom(key, "Who", key, roster(key))
end

-- 파티원들에게 파티의 모습을 알린다. ids = 알릴 사람들(파티에서 나간 사람도 넣으면 "파티 없음"을 받는다)
local function sendParty(ids)
	for _, id in ids do
		local s = byUser[id]
		if s and s.hero then
			local party = Party.of(book, id)
			local info = { leader = if party then party.leader else false, members = {} }
			if party then
				for _, m in party.members do
					local ms = byUser[m]
					if ms and ms.hero then
						local shield, cut = World.guardOf(ms) -- 보호막 · 받는 피해 감소(파티 창의 체력 바 — 2026-12-10)
						table.insert(info.members, { id = m, name = ms.name, class = ms.hero.class, level = ms.hero.level, hp = ms.hero.hp, maxHp = ms.hero.maxHp, shield = shield, cut = cut, scene = World.placeFor(ms.scene, s) }) -- (닫힌 지역 · 비공개 보스의 방은 관리자에게만 — 아래 World.placeFor)
					end
				end
			end
			fire("PartyInfo", s.player, info)
		end
	end
end

-- 내 상태(화면에 보내는 것): 캐릭터의 모습에 걸린 버프 · 다시 쓰기까지 남은 시간 · 공격 속도의 배수를 얹는다(서버의 시간으로 셈한다)
local function selfView(s)
	local view = Hero.view(s.hero)
	view.buffs = Buffs.view(s.hero, World.now)
	-- 1차 기술의 다시 쓰기(리퍼 「저승문」 60초 — 이 세션의 s.cds · onSkill)도 남은 시간을 얹는다(2026-12-11 S722).
	--  전에는 보내지 않아, 캐릭터 고르기를 오가면 화면은 다시 쓰기를 지우고(adopt) 「쓸 수 있음」으로 보였는데 서버는 남은 시간 동안 말없이 버렸다
	for id, at in s.cds or {} do
		if at > World.now then
			view.buffs.cds[id] = math.max(view.buffs.cds[id] or 0, at - World.now)
		end
	end
	view.tut = Tutorial.pack(s.hero.tut) -- 튜토리얼의 진행(꿈의 미션 판)
	view.tutSkip = s.acct ~= nil and s.acct.tutDone == true -- 「건너뛰기」를 보일까(이 계정이 한 번 끝냈다)
	view.haste = Buffs.haste(s.hero)
	view.chargeCut = Kit.chargeCut(s.hero) -- 힘이 모이는 시간을 줄이는 몫(액시온 「전투 호흡」 — 2026-10-28)
	local here = s.scene and rooms[s.scene] -- (방을 새로 짓지 않는다 — 옮기는 중이면 없다)
	view.shield, view.cut = World.guardOf(s) -- 보호막 · 받는 피해 감소(체력 바 — 2026-12-10)
	s.guardKey = World.guardKey(view.shield, view.cut)
	view.surge = if here and s.hero.pass then math.max(0, s.hero.pass.surge - here.time) else 0 -- 넘치는 힘의 남은 초(화면이 2단계에서 모으기 시작한다 — 2026-10-28)
	view.rekindle = if here and s.hero.pass then math.max(0, s.hero.pass.rekindle - here.time) else 0 -- 재점화가 다시 버틸 수 있을 때까지의 초(살라맨더 — 버프 줄에 · 2026-11-03 사용자 "재사용 쿨 알수가 없어서 버프처럼 위에 보여야하고")
	view.guild, view.gname = s.hero.guild or false, s.hero.gname or false -- 든 길드(2026-11-24 — 길드 창 · 내 이름표)
	view.titles, view.title = require(lune.sim.titles).owned(s.hero), s.hero.title or false -- 가진 칭호 · 단 칭호(능력치 창 · 내 이름표 — 2026-10-26)
	view.titleBox = require(lune.sim.titles).listOf(s.hero.titleBox) -- 창고에 맡긴 칭호 · 이 계정의 다른 캐릭터가 가진 칭호(가방 · 창고의 「칭호」 탭 · 이벤트 상점의 「가졌다」 — 2026-12-05)
	view.titleOther = require(lune.sim.titles).listOf(s.hero.titleOther)
	if s.acct then
		view.attReady = Attend.ready(s.acct.att) -- 받을 출석 칸 · 업적 보상의 수(「메뉴」 단추의 점 — 2026-10-15)
		if World.evApply then
			World.evApply(s) -- 관리자의 이벤트 미리 보기(2026-11-24 밤): 기록이 새로 지어졌어도 그 계정의 날짜를 다시 단다
		end
		view.evShift = s.evShift -- (관리자만 — 화면이 같은 날짜로 본다)
		view.cdReady = if s.acct.cd then require(lune.sim.countdown).ready(s.acct.cd) else 0 -- 받을 카운트다운 칸(받는 기간에만 — 2026-11-24)
		view.keyType = s.acct.keyType or false -- 조작 타입(2026-11-24 저녁 — 화면이 그 타입의 기본 키를 깐다)
		view.wnReady = if s.acct.wn then require(lune.sim.winter).ready(s.acct.wn, s.cid, s.hero.level) else 0 -- 겨울 이벤트의 받을 것(이벤트 동안만 — 2026-11-24)
		view.xmReady = if s.acct.wn then require(lune.sim.xmas).ready(s.acct.wn) else 0 -- 크리스마스의 받을 선물(12-24 ~ 12-26 — 2026-11-28)
		view.burnOn = s.hero.burn ~= nil -- 지금 캐릭터가 달빛 버닝 중인가(레벨업 알림의 「+1레벨」)
		do -- 병아리 지원(2026-12-05 S649 — sim/chick.luau): 받을 것의 수(배너 · 왼쪽 아이콘의 노란 점) · 배너를 보일까 · 배너의 지금(병아리 캐릭터의 레벨 · 덤)
			--  배너 · 노란 점은 병아리 캐릭터로 들어와 있을 때만(2026-12-06 S656 사용자 "지금 병아리 기준이 아무것도 안되는 캐릭터가 병아리 적용되는경우가 있고" — 전에는 같은 계정의 다른 캐릭터에도 배너가 떠 출석 칸을 받았다)
			local Chick = require(lune.sim.chick)
			local mine = Chick.isChick(s.acct, s.cid)
			view.ckReady = Chick.ready(s.acct, s.cid, s.hero.level)
			local how = if typeof(s.acct.ck) == "table" then nil else Chick.open(s.acct, s.cid, s.hero.level)
			local pick = (how == "low" or how == "fresh") and Chick.canPick(s.acct, os.time())
			view.ck = if mine and Chick.shown(s.acct) then { mine = true, pct = if s.hero.ckXp then math.floor(s.hero.ckXp * 100 + 0.5) else 0, gd = s.acct.ck.gd == true, an = s.acct.ck.an }
				-- (아직 시작하지 않았지만 받을 수 있다: 모든 캐릭터가 Lv.50 이하 — 「새 캐릭터로 시작」 배너 · S650 / 시작한 지 5일 안 — 「이 캐릭터로 시작」(pick) · S651)
				elseif how == "low" or how == "fresh" then { open = true, pick = pick or nil }
				else false
			if pick then
				view.ckReady += 1 -- (정할 수 있다 = 할 일이 있다 — 이벤트 아이콘의 노란 점)
			end
		end
		view.achReady = Achieve.ready(s.acct.ach)
	end
	-- 관리자에게만: 관리 창을 여는 단추가 보이고(화면), 지금 켜 둔 시험용 값들을 안다. 관리자가 아니면 이 칸들이 아예 없다
	if Admin.is(s.player) then
		view.admin = { xp = s.hero.xpBoost or 1, dmg = s.hero.dmgBoost or 1, god = s.hero.god == true }
	end
	return view
end
local function sendSelf(s)
	s.dirty = true
	fire("Self", s.player, selfView(s))
end
-- 몬스터의 모습(Snap)을 보낼 줄만 고른다(2026-12-08 최적화 — 사용자 "게임이점점 무거워서 플레이시 랙이걸리는데"):
--  전에는 방의 모든 칸(쓰러져 사라진 칸까지)을 초당 10번 보냈다 — 던전(몬스터 칸 163)은 한 사람에게 초당 약 178KB(하네스로 잰 값),
--  Roblox 개발자 포럼이 권하는 한도(약 50KB/s — 공식 문서에서는 확인하지 못함)를 넘었다.
--  이제: 지난번에 보낸 것과 달라진 칸(흐른 시간은 「보낸 값 + 그 뒤의 시간」에서 벗어났을 때)과, 1초 넘게 보내지 않은 칸만 보낸다.
--  화면(mobsView.luau MobsView:apply)은 받은 줄만 고치고 흐른 시간은 스스로 센다 — 보내지 않은 칸은 그대로 이어진다.
--  1초마다 다시 보내는 것: 맵에 들어오는 사이에 한 번 놓친 칸도 1초 안에 맞는다(전에는 0.1초).
--  줄 끝의 비어 있는 값(0 · false — 묶임 · 넘어짐 · 패턴 · 겨눔 · 연속기 · 빠르기 · 화상)은 떼고 보낸다: 화면은 없는 값을 0으로 읽는다.
--   높이(13째) · 겨눈 발판의 높이(15째)의 0은 뗄 수 없다(화면이 「있다」로 읽는다).
World.SNAP_KEEP = 1 -- 바뀌지 않은 칸도 이 초마다 한 번은 다시 보낸다
function World.snapTrim(row)
	local n = #row
	while n > 6 do
		local v = row[n]
		if v == false or v == nil or (v == 0 and n ~= 13 and n ~= 15) then
			n -= 1
		else
			break
		end
	end
	if n == #row then
		return row
	end
	return table.move(row, 1, n, 1, table.create(n))
end
function World.snapDelta(room, list, now: number)
	local sent = room.snapSent
	if not sent then
		sent = {}
		room.snapSent = sent
	end
	local out = {}
	for _, row in list do
		local was = sent[row[1]]
		local send = was == nil or now - was.at >= World.SNAP_KEEP - 1e-6
		if not send then
			local old = was.row
			for i = 2, math.max(#row, #old) do
				if i ~= 5 and row[i] ~= old[i] then
					send = true
					break
				end
			end
			if not send and math.abs(row[5] - (old[5] + (now - was.at))) > 0.06 then
				send = true -- 같은 모습을 새로 시작했다(흐른 시간이 거꾸로) · 멈췄다
			end
		end
		if send then
			sent[row[1]] = { row = row, at = now }
			table.insert(out, World.snapTrim(row))
		end
	end
	return out
end
-- 체력만 찼다(2026-12-08 최적화 — 지속 회복): 내 상태 전체 대신 체력 둘만(packets.luau Hp)
--  보호막 · 받는 피해 감소도 같이(2026-12-10 사용자 "모든 보호막, 피해감소 기능은 그 수치만큼 체력바에 즉각적으로 보여지게하기" — 화면의 체력 바가 그 수치만큼 늘려 그린다)
function World.sendHp(s)
	s.dirty = true
	local shield, cut = World.guardOf(s)
	s.guardKey = World.guardKey(shield, cut)
	fire("Hp", s.player, s.hero.hp, s.hero.maxHp, shield, cut)
end
-- 그 사람의 보호막 · 받는 피해 감소(그 방의 Room:guardOf — 방이 없으면(옮기는 중) 0, 0)
function World.guardOf(s): (number, number)
	local here = s.scene and rooms[s.scene]
	if not here or not s.hero then
		return 0, 0
	end
	return here:guardOf(s.hero)
end
-- 화면에 보낸 보호막 · 피해 감소가 바뀌었는가를 보는 열쇠(보호막은 1 단위 · 감소는 0.1% 단위)
function World.guardKey(shield: number, cut: number): string
	return math.floor(shield + 0.5) .. ":" .. math.floor(cut * 1000 + 0.5)
end
-- 장치만 바뀌었다(2026-12-08 최적화): 살라맨더의 열기 · 리퍼의 게이지 · 무니의 달 · 넘치는 힘은 칠 때마다 바뀐다 — 전에는 그때마다 내 상태 전체(Self)를 보냈다.
--  화면(boot.luau의 Kit)은 장치의 모습만 고친다. 넘치는 힘의 남은 초는 selfView와 같은 셈
function World.sendKit(s)
	s.dirty = true
	local here = s.scene and rooms[s.scene]
	local surge = if here and s.hero.pass then math.max(0, s.hero.pass.surge - here.time) else 0
	fire("Kit", s.player, Kit.view(s.hero), surge)
end
-- 눈꽃 여정(2026-11-27 — sim/winter.luau Winter.journeyMark · journeyTick): 새로 다 한 미션마다 알림 · 메뉴의 노란 점(내 상태)을 다시
-- (World의 칸으로 — 이 파일의 맨 바깥 local이 로블록스의 한도 200에 닿아 있다)
function World.winterJourney(s, done)
	if not done or #done == 0 then
		return
	end
	local WW = require(lune.sim.winter).WORDS
	for _, m in done do
		fire("Megaphone", s.player, Format.fill(WW.journeyNew, { name = m.name }))
		Analytics.custom(s, "WinterJourney", 1, m.id)
	end
	sendSelf(s)
end
function World.winterMark(s, k: string, id: any, mode: any)
	if s.acct and s.acct.wn then
		World.winterJourney(s, require(lune.sim.winter).journeyMark(s.acct.wn, k, id, mode))
	end
end
-- 방의 사람들에게: 이 사람에게 걸린 버프가 바뀌었다(그 사람의 몸에 버프의 모습이 보인다)
local function sendBuffs(s)
	local list = Buffs.view(s.hero, World.now).list
	for _, other in inRoom(s.scene) do
		if other ~= s then
			fire("Buffs", other.player, s.hero.id, list)
		end
	end
end

-- 리퍼의 소환수(2026-12-01): 그 사람의 소환수 표를 방의 모두에게(자기에게도) — 화면이 그 표에 맞춘다(Sums · sim/kit.luau Kit.sumsView)
-- 잇기의 때(2026-12-02 제보 "살라 불덩이 한발만 쏘고 해일로 캔슬하면 게이지 안차용 … 캔슬이 오히려 딜로스"): 1차 기술은 저절로 이어지는 구간을 한꺼번에 예약한다(sk.parts[구간] = { from · out }).
--  화면(client boot.luau chainCut → Caster.hitsOut)은 「지금 구간」의 타가 나가면 잇는다 → 서버도 지금 구간으로 본다.
--  그 전: 모든 구간의 마지막 타(sk.out — 불덩이 셋째)까지 기다려, 첫 불덩이 뒤에 누른 해일은 화면에만 나가고 서버가 버렸다(피해 · 연환 없음) · 화면이 그리지 않은 둘째 · 셋째 불덩이는 서버가 쳤다.
--  돌려주는 것: 이을 수 있는가 · 지금 구간(타가 없는 구간 = 거두는 동작이면 첫 구간이 아닐 때 — Caster.hitsOut과 같다)
-- 서버가 적은 그 1차 기술의 때가 화면보다 늦는 몫(2026-12-03 점검 — 화면 ↔ 서버 맞대기): 화면은 제 시계로 그 기술을 끝내고 바로 다음 기술을 보내는데,
--  ① 앞 기술이 끝나기 전에 와서 줄을 선 요청은 시각을 앞 기술이 끝난 때로 적는다(lead — 아래 1차 기술 · 0.35초까지) ② 쓰는 도중에 공격 속도가 오르면 화면은 그 순간부터 빨리 돈다(서버의 free는 시작 때의 빠르기).
--  그 전: 다음 기술(2~4차 · 잇기 · 모으기의 다음 구간)은 0.1 ~ 0.15초만 기다려 줘서 화면에는 스킬이 나가고 다시 쓰기가 도는데 서버가 통째로 버렸다(피해 없음).
--  이제 그 몫만큼만 더 기다려 준다(0.45초를 넘지 않는다 — 줄을 서도 시각은 앞 기술이 끝난 때라 빨라지지 않는다)
function World.lag(sk, hero): number
	local lead = sk.lead or 0
	local h0 = sk.haste or 1
	local h1 = if hero then Buffs.haste(hero) else h0
	local drift = if h1 > h0 then math.max(0, sk.free - (sk.at or sk.free)) * (1 - h0 / h1) else 0 -- (버프가 언제 걸렸는지 몰라 가장 클 때 — 처음부터 그 빠르기였을 때의 몫)
	return math.clamp(lead + drift, 0, 0.45)
end
function World.cutReady(sk, now: number, hero: any?): (boolean, number?)
	local slack = World.lag(sk, hero) -- (위 World.lag — 서버의 때가 늦은 몫)
	local parts = sk.parts
	if not parts or next(parts) == nil then
		return now >= (sk.out or sk.free) - 0.1 - slack, nil
	end
	local cur, first = nil, math.huge
	for k, p in parts do
		first = math.min(first, k) -- (지금 구간을 못 찾으면 — 시계가 조금 앞선 요청 — 첫 구간으로 본다)
		if p.from <= now + slack and (cur == nil or k > cur) then -- (지금 구간 = 이미 시작한 마지막 구간 — 여유 0.1초는 이을 수 있는 때에만 준다)
			cur = k
		end
	end
	cur = cur or first
	local p = parts[cur]
	local at = p.cutAt or p.out
	if at then
		return now >= at - 0.1 - slack, cur
	end
	return cur > 1, cur
end
-- 그 1차 기술의 index째 구간을 이을 수 있게 되는 때(화면의 Caster.hitsOut과 같은 셈): 그 구간의 마지막 장면(ev)을 지났다 —
--  불덩이 던지기는 「던지는 장」(불덩이가 닿는 때가 아니다 — 서버의 타는 날아가는 시간만큼 늦게 친다) · 타가 없는 구간(거두는 동작)은 첫 구간이 아니면 바로 · 모르면 nil(그 구간의 마지막 타)
function World.segCutAt(id: string, index: number, from: number, haste: number): number?
	local ks = require(lune.kitset).skill(id)
	local seg = ks and ks.segs and ks.segs[index]
	if not seg then
		return nil
	end
	local last = -1
	for _, e in seg.evs or {} do
		if e[1] > last then
			last = e[1]
		end
	end
	if seg.cutEv then
		last = seg.cutEv -- (연타형 구간: 첫 타의 장 뒤부터 — 화면 Caster.cutOpen과 같다 · 2026-12-04 불주먹 연타)
	end
	if last >= 0 then
		return from + math.max(0, last - (seg.from or 0)) / (seg.fps or 14) / math.max(0.1, haste)
	elseif seg.hold then
		return from + (seg.cut or seg.min or 0.15) / math.max(0.1, haste)
	end
	return if index > 1 then from else nil
end
-- 잇기로 끊긴 1차 기술(sk)의 뒤 구간(cur보다 뒤)의 아직 나가지 않은 타를 버린다(화면은 그 구간을 그리지 않는다)
--  연타형 구간(cutEv — 2026-12-04 불주먹 연타)이면 지금 구간에서도 그 장 뒤의 타(둘째 주먹)를 버린다 — 화면은 첫 주먹에서 끊어 둘째를 그리지 않는다
--  (그 장까지의 타는 남긴다: 서버의 시계가 늦어 첫 주먹이 아직 안 나갔어도 친다 · 여유 0.06초)
function World.cutRest(sk, cur: number)
	local part = sk.parts and sk.parts[cur]
	local ks = require(lune.kitset).skill(sk.id)
	local segDef = ks and ks.segs and ks.segs[cur]
	local trimAt = if segDef and segDef.cutEv and part and part.cutAt then part.cutAt + 0.06 else math.huge
	for i = #pending, 1, -1 do
		local job = pending[i]
		if job.cast == sk and ((job.seg or 0) > cur or ((job.seg or 0) == cur and job.at > trimAt)) then
			table.remove(pending, i)
		end
	end
end
function World.sendSums(s) -- (World의 것으로 둔다 - 이 파일의 맨 바깥 local이 200개에 닿아 있다)
	if not s.hero or s.hero.class ~= "reaper" or not s.scene then
		return
	end
	local view = Kit.sumsView(s.hero)
	for _, other in inRoom(s.scene) do
		fire("Sums", other.player, s.hero.id, view)
	end
end

-- 가방 · 장비 · 창고가 바뀌었다(전투력도 바뀔 수 있어 내 상태도 같이 보낸다).
--  모으는 퀘스트의 숫자는 가방에 든 수다 — 가방이 바뀔 때마다 맞추고, 달라졌으면 퀘스트도 알린다(주웠다 · 버렸다 · 돌려줬다)
local function sendBag(s)
	if Hero.syncQuests(s.hero) then
		fire("Quests", s.player, Quests.view(s.hero.quests))
	end
	fire("Bag", s.player, Bag.view(s.hero))
	sendSelf(s)
end

--  pushed = 서버가 먼저 옮겼다(화면은 아직 모른다 — 마을로 돌아가기 · 관리 이동 · 확인용 명령): 화면이 그것을 알기 전에 보낸 옛 자리의 보고가 뒤따라 올 수 있다.
--   문(Travel)은 화면이 멈춰 서서 서버에 묻는 것이라 그런 보고가 없다
-- 다시 들어올 때 시작할 장면(과 자리 — 없으면 그 장면의 시작 자리): 마지막으로 있던 맵 그대로. 다만 —
--  배 · 비행선의 갑판 = 그 탈것이 닿는 곳(내리는 자리) · 토벌의 방(rf1#번호) · 스토리 보스의 방 · 꿈 = 그 맵에서 가장 가까운 마을(ret)
--  · 없어진 장면(맵을 고쳐 지웠다) = 마지막으로 들른 마을 · 시작 마을. 마지막 맵이 없는 옛 저장 = 마지막으로 들른 마을
local voyageLanding: (any) -> (number, number)
local function resumeScene(h): (string, number?, number?)
	local key = h.last
	if typeof(key) == "string" then
		key = (require(lune.sim.channel).split(key)) -- 채널의 방(r1a1#c2 — 2026-11-12)은 그 맵으로(다시 들어오면 그때의 채널로 — place가 정한다)
	end
	local home = if h.home and SCENES.homes[h.home] and rawget(SCENES.scenes, h.home) then h.home else SCENES.start
	if typeof(key) ~= "string" then
		return home, nil, nil
	end
	local base = string.match(key, "^(.-)#c?w?p?[nh]?%d+$") or key
	local sc = rawget(SCENES.scenes, base)
	if not sc then
		return home, nil, nil
	end
	local ride = Voyage.onShip(base)
	if ride then
		local x, y = voyageLanding(ride)
		return ride.to, x, y
	end
	if base ~= key or sc.rift or sc.inst or (sc.bosses and #sc.bosses > 0) or Tutorial.isDream(base) then
		return if sc.ret and rawget(SCENES.scenes, sc.ret) then sc.ret else home, nil, nil
	end
	return base, nil, nil
end

-- 파티마다 따로 들어가는 장면(scene.inst — 공방 export: 스토리 보스의 방 · 이야기의 방 · 꿈)에 들어갈 때의 방 이름.
--  사용자 2026-10-21: "파티마다 따로 되어야합니다 … 한서버에 100명 있으면 차례를 엄청나게 기다려야하는겁니다. 설계부터가 잘못됬어요 솔로게임처럼되어있습니다"
--  이미 그 장면의 방에 있으면 그 방 그대로 · 같은 파티의 누가 그 장면의 방에 있으면 그 방 · 아니면 새 방(<장면>#번호 — 수정 틈 토벌의 방과 같은 꼴). 사람이 없어진 방은 닫는다(World 고리)
local instSerial = 0
local function roomKeyFor(s, key: string): string
	local sc = rawget(SCENES.scenes, key)
	if not sc or not sc.inst then
		-- 채널(2026-11-12 — sim/channel.luau · 공방 design/world.js CHANNELS): 사냥 맵이면 그 사람의 채널의 방(<맵>#c<채널> — 채널 1은 맵 이름 그대로) · 그 밖은 그대로
		--  같은 파티의 누가 그 맵에 있으면 그 사람의 채널로 따라간다(들어올 때 사람이 적은 채널로 흩어져도 파티는 같은 방에서 사냥한다 — 메이플은 파티원이 같은 채널이어야 한다) ·
		--  「채널」 창에서 스스로 바꿀 때(s.channelForce)는 고른 채널 그대로
		local Channel = require(lune.sim.channel)
		if sc and not s.channelForce and Channel.splits(key) then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms and ms ~= s and ms.hero and ms.scene and SCENES.base(ms.scene) == key then
					local _, ch = Channel.split(ms.scene)
					s.channel = ch
					return ms.scene
				end
			end
		end
		return Channel.key(key, s.channel) -- 여느 장면 · 이미 방의 이름(#번호 · #c번호)
	end
	if s.scene and s.scene ~= key and SCENES.base(s.scene) == key then
		return s.scene
	end
	-- 개인 연무장(inst "solo" — 2026-10-26 사용자: "개인연무장은 개인한명만 들어갈수있고 각각플레이어는 따로쓰는거야"): 파티원의 방으로도 들어가지 않는다 — 늘 새 방
	for _, uid in (if sc.inst == "solo" then {} else Party.members(book, s.player.UserId)) do
		local ms = byUser[uid]
		-- (주간 보스의 방 <방>#wn번호 · #wh번호에는 따라 들어가지 않는다 — 보스의 문에서 들어간 사람만: 2026-10-24)
		if ms and ms ~= s and ms.hero and ms.scene and ms.scene ~= key and SCENES.base(ms.scene) == key and not string.find(ms.scene, "#w", 1, true) then
			return ms.scene
		end
	end
	instSerial += 1
	return key .. "#" .. instSerial
end

-- 그 사람을 그 장면(방)의 (x, y)에 둔다. 파티마다 따로 들어가는 장면이면 그 파티의 방으로 — 부른 쪽은 옮긴 뒤 s.scene을 쓴다(넘긴 key와 다를 수 있다)
local function place(s, key: string, x: number, y: number, pushed: boolean?)
	key = roomKeyFor(s, key)
	if s.gbRun and s.scene and s.scene ~= key and World.gbossFinish and SCENES.base(s.scene) == "in_gboss" then
		World.gbossFinish(s) -- (2026-11-24) left the guild boss room by any way (scroll, coach, summon, admin move): write the record first
	end
	if s.hero and s.scene and s.scene ~= key and rooms[s.scene] and rooms[s.scene].box then
		World.boxLeave(s, s.scene) -- 보상의 방을 떠난다(문 · 마을 귀환 주문서 · 관리 이동 — 2026-12-03): 그 사람의 몫을 그 자리에서
	end
	if s.hero and s.scene and s.scene ~= key and rooms[s.scene] and rooms[s.scene].weekly then
		World.clearLeave(s, s.scene) -- 격파하고 보상의 방이 열리기 전에(2026-12-12 S735)
	end
	if s.hero then
		s.hero.airFree = nil -- (2026-11-19 검토 ②: 보스에게 쥐인 채 방을 떠나면 — 방이 비어 더 돌지 않는다 — 표시가 남아 그 뒤로 공중 검사를 받지 않았다)
		s.buried = nil
	end
	s.air, s.groundAt = nil, nil
	if not Voyage.onShip(key) then
		s.voyage = nil -- 배에서 내렸다(닿았거나 · 귀환 주문서 · 쓰러져 돌아감)
	end
	-- 방마다 시계가 따로다: 캐릭터에 적힌 방의 시각을 새 방의 시계로(Hero.shiftClock — 2026-10-18 검토)
	local fromRoom = if s.scene then rooms[s.scene] else nil
	local carrySums = nil
	if fromRoom and s.scene ~= key then
		Hero.shiftClock(s.hero, roomOf(key).time - fromRoom.time)
		carrySums = fromRoom:takeRoam(s.hero) -- 리퍼의 소환수는 데리고 간다(2026-12-01 사용자 "맵을 옮겨도 따라와야지" — 아래에서 새 방에 놓는다)
		forgetIn(fromRoom, s.scene, s.hero) -- 떠난 방에 남은 늦은 타를 버린다(Room:forget)
	end
	if s.shop then -- 달빛 상점 안에 있는데 옮겨졌다(관리 이동 등 — 2026-12-12 S735): 상점에서 나온 것으로. 전에는 「상점 안」이 남아 새 맵에서 걷기 · 기술 · 문이 모두 버려졌다
		s.shop = nil
		carrySums = s.carrySums or carrySums -- 맡아 둔 소환수도 데리고 간다
		s.carrySums = nil
	end
	local movedRoom = s.scene ~= key
	s.scene = key
	if movedRoom and s.hero and Party.of(book, s.player.UserId) then
		sendParty(Party.members(book, s.player.UserId)) -- (2026-11-21) party members see where I am now, whichever way I moved (admin move / return / coach / jump did not re-send before)
	end
	require(script.Parent.macroGuard).onScene(s, key) -- 매크로 확인: 마을 · 실내에 들르면 쉼(2026-10-23)
	require(script.Parent.runeGuard).onScene(s, key) -- 룬 · 별똥별 조각(2026-11-07): 떠 있던 별똥별은 사라지고 새 맵의 룬을 알린다
	s.hero.x, s.hero.y = Room.physics.freeSpot(SCENES.scenes[key], x, y) -- 세우는 자리가 땅 속이면 가장 가까운 빈 자리로(화면도 같은 셈으로 꺼낸다 — 2026-10-21 폰에서 끼임)
	if carrySums then
		roomOf(key):bringRoam(s.hero, carrySums) -- 데리고 온 소환수를 새 자리 곁에(남은 시간 그대로) — 화면에는 방이 열릴 때 알린다(arrived의 sendSums)
	end
	s.skill = nil
	s.hero.last = key -- 다시 들어오면 여기서 시작한다(resumeScene이 들어가면 안 되는 곳을 가린다)
	Hero.arrive(s.hero) -- 들어선 뒤 잠깐은 피해를 받지 않는다
	s.jumped = true -- 다음 자리 보고는 거리와 상관없이 받는다
	-- 화면은 이제 막을 치고 새 장면의 그림을 불러온다: 화면이 열릴 때까지(첫 자리 보고 · 첫 기술 — arrived) 피해를 받지 않는다
	-- 마을 · 작은 마을에 들렀다: 쓰러졌을 때 돌아오는 곳이 된다(빠른 이동은 없다 — 걸어서 다닌다)
	if SCENES.homes[key] and s.hero.home ~= key then
		s.hero.home = key
		s.dirty = true
	end
	if s.acct then
		Achieve.visited(s.acct.ach, key) -- 업적: 그 지역의 맵을 모두 들른다
	end
	-- 퀘스트의 「들르기」(2026-10-16 — 「항구의 첫날」처럼 도시를 둘러보는 퀘스트)
	if #Quests.onVisit(s.hero.quests, key) > 0 then
		s.dirty = true
		fire("Quests", s.player, Quests.view(s.hero.quests))
	end
	s.loading = World.now
	s.stale = if pushed then World.now else nil
	s.hero.invuln = math.max(s.hero.invuln, LOAD_GUARD)
end

-- 옮긴 뒤 화면이 열렸다(첫 자리 보고나 첫 기술이 왔다): 여기서부터 보통의 들어선 뒤 보호를 센다
local function arrived(s)
	if s.loading then
		s.loading = nil
		s.hero.invuln = COMBAT.rules.arrive
		-- 화면이 열렸다: 방 사람들과 버프의 모습(거신의 큰 몸 등)을 서로 알린다(2026-10-18 검토 — 버프는 바뀔 때만 보내, 새로 온 사람에게는 먼저 와 있던 사람의 버프가 보이지 않았다)
		if s.hero then
			sendBuffs(s)
			World.sendSums(s) -- 데리고 온 소환수(리퍼 — 2026-12-01)
			for _, other in inRoom(s.scene) do
				if other ~= s and other.hero then
					if other.hero.class == "reaper" then
						fire("Sums", s.player, other.hero.id, Kit.sumsView(other.hero)) -- 먼저 와 있던 리퍼의 소환수
					end
					fire("Buffs", s.player, other.hero.id, Buffs.view(other.hero, World.now).list)
				end
			end
		end
	end
end

-- 확인용 임시 캐릭터(Studio에서만): Workspace의 속성 LuneGuest = 직업 이름(axion · riven · reaper · mooni · salamander)을 적고 Play를 누르면
--  저장하지 않는 임시 캐릭터로 들어온다 — Lv.20쯤 · 1차 스킬을 모두 마스터(사출기 · 장치 · 패시브를 직업마다 바로 본다).
--  내 캐릭터의 저장은 읽지도 쓰지도 지우지도 않는다: 속성을 지우고 다시 Play를 누르면 내 캐릭터 그대로다. 실제 서버에서는 아무 일도 하지 않는다.
--  "new"를 적으면 처음 온 사람처럼 로딩 화면 · 캐릭터 만들기부터 Lv.1로 시작한다(게임의 첫 5분을 볼 때 — 2026-10-10).
--  "select"를 적으면 캐릭터가 셋 있는 임시 계정으로 캐릭터 고르기 화면부터 본다(삭제 · 이름 짓기 · 캐릭터를 바꿔 창고를 같이 쓰는지).
--  레벨을 같이 적으면("riven:120") 그 레벨로 들어온다 — 그 레벨까지 열린 차수의 스킬을 모두 마스터한다(2~4차를 본다). 안 적으면 Lv.22쯤(1차).
--  "직업:레벨:cast" = 2~4차의 쓰는 스킬을 퀵슬롯에 차례로 놓는다(Ctrl · Q · A · W · S · E · D · R · F · 1 · 2).
--  디버그 AI(2026-12-13 S744 — Workspace의 속성 LuneBot = "quest:직업:레벨" · client/lune/debugBot.luau): LuneGuest가 없으면 그 직업 · 레벨의 임시 캐릭터로 들어온다.
--  글을 읽는 셈은 sim/botSpec.luau 한 곳(화면의 디버그 AI도 같은 것으로 임시 캐릭터인지 본다)
function World.guest(): (string?, number?, string?)
	local ok, guest, bot = pcall(function()
		if not RunService:IsStudio() then
			return nil, nil
		end
		return workspace:GetAttribute("LuneGuest"), workspace:GetAttribute("LuneBot")
	end)
	if not ok then
		return nil, nil, nil
	end
	return require(lune.sim.botSpec).pick(guest, bot, CLASSES.classes) -- (맨 위에 두지 않는다: 이 파일은 지역 이름이 한도 200개에 닿아 있다)
end

local function guestHero(userId: number, class: string, level: number?, mode: string?)
	local h = Hero.new(userId, class)
	if level then
		while h.level < math.clamp(level, 1, N.LEVEL_CAP) do
			Hero.gainXp(h, N.xpNeed(h.level) - h.xp)
		end
	else
		Hero.gainXp(h, 60000)
	end
	Hero.autoStat(h)
	-- 확인용 캐릭터는 그 레벨의 차수까지 전직한 것으로 친다(2~4차를 바로 본다). 전직 퀘스트를 보려면 LuneGuest = "new"로 만들어 Debug로 레벨을 올린다
	Hero.advanceAll(h)
	h.quests[Quests.FIRST.quest] = { done = true, c = {} } -- 첫 퀘스트(사제에게 기술을 배운다)도 끝낸 것으로
	h.tut = Tutorial.finished() -- 꿈(튜토리얼)도 깬 것으로
	for _, tier in CLASSES.classes[class].tiers do
		if tier.job <= h.job then
			for _, sk in tier.skills do
				if Hero.ready(sk.id) then -- 게임에 들어와 있는 스킬만(아직 없는 것은 진짜 캐릭터도 못 찍는다)
					h.skills[sk.id] = sk.max
				end
			end
		end
	end
	-- 사출기는 퀵슬롯의 윗줄 첫 칸(E)과 스마트폰의 그 단추에 놓아 둔다(바로 켜 본다)
	local toggle = Kit.data[class].toggle.id
	h.slots[7], h.tslots[7] = toggle, toggle
	-- 배운 설치 · 소환은 아랫줄의 빈 칸(W · S)에
	local free = 5
	for _, tier in CLASSES.classes[class].tiers do
		for _, sk in tier.skills do
			local placed = COMBAT.placed[sk.id]
			if free <= 6 and placed and not Buffs.instant(sk.id) and (h.skills[sk.id] or 0) > 0 then -- 바로 걸리는 버프이기도 한 것(작은 태양)은 버프 칸에 간다
				h.slots[free], h.tslots[free] = sk.id, sk.id
				free += 1
			end
		end
	end
	-- 배운 버프는 그 옆 칸들(D · R · F · 1 · 2)에 차수 차례로 놓아 둔다
	local at = 8
	for _, tier in CLASSES.classes[class].tiers do
		for _, sk in tier.skills do
			if at <= 12 and Buffs.instant(sk.id) and Buffs.learned(h, sk.id) then
				h.slots[at], h.tslots[at] = sk.id, sk.id
				at += 1
			end
		end
	end
	-- 2~4차의 쓰는 스킬을 차수 차례로 칸에 놓는다(확인용 — 물약 · 1차 기술의 칸을 덮는다. 대쉬(Shift)는 둔다)
	if mode == "cast" then
		local order, at = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12 }, 1
		for _, i in order do
			h.slots[i], h.tslots[i] = false, false
		end
		for _, tier in CLASSES.classes[class].tiers do
			for _, sk in tier.skills do
				if COMBAT.cast[sk.id] and (h.skills[sk.id] or 0) > 0 and order[at] then
					h.slots[order[at]], h.tslots[order[at]] = sk.id, sk.id
					at += 1
				end
			end
		end
	end
	h.tslots = Quick.touchFix(h.tslots) -- 스마트폰에는 칸 1의 단추가 없다(2026-10-13) — 거기 놓인 것은 단추가 있는 빈 칸으로
	Hero.recalc(h)
	h.hp = h.maxHp
	return h
end

-- 지금 하고 있는 캐릭터를 계정의 표에 적는다(창고는 캐릭터가 아니라 계정에 — 같은 계정의 다른 캐릭터가 꺼낼 수 있다)
local function commit(s)
	if not s.hero or not s.acct or not s.cid then
		return
	end
	local c = Account.find(s.acct, s.cid)
	if c then
		local data = Hero.pack(s.hero)
		s.acct.store = data.bag.store
		data.bag.store = nil
		c.hero = data
	end
end

-- 명예의 전당의 판(서버가 Rank.REFRESH초마다 한 번 읽어 둔 것 — 아래 rankBoards). pushRank가 관리자의 줄을 지우면 비운다
local rankCache, rankAt = nil, -math.huge
-- 명예의 전당: 지금 하는 캐릭터의 레벨 · 전투력을 순위판에 올린다(달라졌을 때만). 임시 계정의 것은 이 서버의 메모리에만 둔다(저장소에 쓰지 않는다)
-- 직업별 인구(2026-11-21 사용자 "지금 직업별 인구수 말해줘"): 캐릭터가 이 판 이후 처음 접속했을 때 그 직업에 +1(캐릭터에 cen — 저장) · 관리자 · 임시 계정 · 이름 없는 캐릭터는 세지 않는다(pushRank가 거른 뒤 부른다).
--  저장소에 적힌 뒤에 표시한다(못 적었으면 다음 접속 때 다시) · 한 세션에 한 번만 해 본다. 지우면 −1(아래 Chars "delete"). 관리 창 「계정 → 직업별 인구」(onAdmin "census")
function World.censusOf(s)
	local h = s.hero
	if not h or h.cen or s.cenTried or s.guest or not Store.censusAdd then
		return
	end
	s.cenTried = true
	local class = h.class
	task.spawn(function()
		if Store.censusAdd(class, 1, os.time()) and s.hero == h then
			h.cen = true
			s.dirty = true
		end
	end)
end
-- 밸런스 근거 더(2026-11-29 사용자 "밸런스 근거 수집좋다" — shared sim/statLog.luau): 이번 주에 논 캐릭터(직업 x 레벨 구간) · 레벨 하나에 걸린 시간(직업 x 레벨).
--  서버는 모아 두었다가(World.statBuf) 1분마다 한 번 저장소에 더한다(World.statFlush — World.tick이 부른다). 손님 · 관리자(pushRank가 거른다) · 봇(분석이 보지 않는다)은 세지 않는다
World.statBuf = { act = {}, lvt = {} }
World.statT = 0
function World.activeOf(s)
	local h = s.hero
	if not h or s.guest or isBot(s.player) then
		return
	end
	local week = require(lune.sim.weekly).weekOf(os.time())
	if h.actWk == week then
		return
	end
	h.actWk = week
	s.dirty = true
	require(lune.sim.statLog).bufAct(World.statBuf.act, h.class, h.level)
end
-- 레벨이 올랐다(server analytics.luau Analytics.watch가 본 때 — 관리자 · 손님 · 봇은 보지 않는다)
function World.statLevel(s, from: number, to: number)
	local h = s.hero
	if not h or s.guest then
		return
	end
	local Stat = require(lune.sim.statLog)
	local lv, secs, lvL, lvAt = Stat.levelUp(h.lvL, h.lvAt, h.played or 0, from, to)
	if lv and secs then
		Stat.bufLvt(World.statBuf.lvt, h.class, lv, secs)
	end
	h.lvL, h.lvAt = lvL, lvAt
	s.dirty = true
end
-- 모은 것을 저장소에 더한다(1분마다 · 그 주의 문서 act_<주> · lvt_<주>) — 못 적으면 버퍼로 되돌리지 않는다(근거 자료라 조금 잃어도 된다 · 두 번 더하지 않게)
function World.statFlush()
	local buf = World.statBuf
	local Stat = require(lune.sim.statLog)
	if (Stat.empty(buf.act) and Stat.empty(buf.lvt)) or not Store.logAdd then
		return
	end
	World.statBuf = { act = {}, lvt = {} }
	local week = require(lune.sim.weekly).weekOf(os.time())
	task.spawn(function()
		if not Stat.empty(buf.act) then
			pcall(Store.logAdd, Stat.actName(week), function(old)
				return Stat.addAct(old, buf.act)
			end)
		end
		if not Stat.empty(buf.lvt) then
			pcall(Store.logAdd, Stat.lvtName(week), function(old)
				return Stat.addLvt(old, buf.lvt)
			end)
		end
	end)
end
local function pushRank(s)
	if not s.hero or not s.acct or not s.cid or s.name == "" then
		return
	end
	local h = s.hero
	local key = Rank.charKey(s.player.UserId, s.cid)
	-- 관리자 계정의 캐릭터는 명예의 전당에 올리지 않는다(2026-10-15 사용자: "명예의 전당집계에서 제 어드민 계정 캐릭터들은 올라가면안됩니다") — 이미 올라간 것은 지운다(한 번)
	if Admin.is(s.player) then
		if s.rankCleared ~= key then
			s.rankCleared = key
			Store.rankRemove("level", key)
			Store.rankRemove("power", key)
			Store.rankRemove("play", key)
			Store.rankInfoRemove(key)
			rankCache = nil
		end
		return
	end
	World.censusOf(s) -- 직업별 인구(2026-11-21): 아직 세지 않은 캐릭터면 한 번 센다
	World.activeOf(s) -- 이번 주에 논 캐릭터(2026-11-29 — sim/statLog.luau): 이번 주에 처음이면 그 직업 · 레벨 구간에 하나
	local sent = s.rankSent or {}
	s.rankSent = sent
	local fixAt = Rank.MAX_FIX[key] -- 저장본에서 찾은 오른 때(2026-10-24 — sim/rank.luau)
	if h.level >= N.MAX_LEVEL and fixAt and (not h.maxAt or h.maxAt > fixAt) then
		h.maxAt = fixAt
		s.dirty = true
	end
	if h.level >= N.MAX_LEVEL and not h.maxAt then
		h.maxAt = os.time() -- 만렙에 오른 때가 적히기 전(2026-10-24)에 만렙이 되었고 MAX_FIX에도 없는 캐릭터: 서버가 처음 본 때로 채운다
		s.dirty = true
	end
	local level, power = Rank.levelScore(h.level, h.xp, Hero.xpNeed(h), h.maxAt, h.capAt), Hero.power(h) -- capAt = Lv.200에 오른 때(2026-11-11 — 200끼리의 차례)
	if sent.key ~= key or sent.name ~= s.name then
		Store.rankInfoSet(key, { name = s.name, class = h.class }, s.guest == true)
		sent.key, sent.name, sent.level, sent.power, sent.play = key, s.name, nil, nil, nil
	end
	if sent.level ~= level then
		sent.level = level
		Store.rankSet("level", key, level, s.guest == true)
	end
	if sent.power ~= power then
		sent.power = power
		Store.rankSet("power", key, power, s.guest == true)
	end
	-- 플레이 시간 판(2026-11-21 사용자: "플레이 타임랭킹도 추가하고" — sim/rank.luau의 play): 이 캐릭터로 논 시간(초). 들어올 때 한 번 · 그 뒤로는 Rank.PLAY_EVERY초(10분)를 더 놀았을 때마다만 쓴다
	--  (논 시간은 1초마다 바뀐다 — 저장할 때마다 쓰면 한 사람이 1분에 한 번씩 저장소에 쓴다)
	local played = math.floor(h.played or 0)
	if played >= Rank.PLAY_MIN and (sent.play == nil or played - sent.play >= Rank.PLAY_EVERY) then
		sent.play = played
		Store.rankSet("play", key, played, s.guest == true)
	end
end

-- 계정을 저장한다. 확인용 임시 계정은 계정의 표에만 적고(캐릭터를 바꿔 들어가도 창고 · 레벨이 이어지게) 저장소에는 쓰지 않는다
--  차례: 계정을 먼저 쓰고 순위판은 그 뒤에 쓴다(2026-10-12 — 그 앞에는 순위판(쓸 때마다 기다린다)을 먼저 써서, 서버가 닫히는 중이면 정작 계정이 마지막에 밀려 쓰이지 못할 수 있었다)
--  saving = 지금 저장소에 쓰고 있는 것의 수: 서버가 닫힐 때 World.stop이 이것이 0이 될 때까지 기다린다(나가는 사람의 저장이 끝나기 전에 서버가 닫히지 않게)
local saving = 0
local stopping = false -- 서버가 닫히는 중(World.stop)
local function saveAccount(s)
	if not s.acct or not s.loaded then
		return
	end
	commit(s)
	if s.guest then
		pushRank(s)
		return
	end
	s.dirty, s.soon = false, nil
	saving += 1
	local ok, done = pcall(Store.saveAccount, s.player.UserId, Account.pack(s.acct))
	if not ok then
		warn("[lune] 저장하다 오류: " .. tostring(done))
	end
	if not ok or done == false then
		s.dirty = true -- 저장하지 못했다: 다음 틈틈이 저장에서 다시 해 본다(2026-10-18 검토 — 전에는 다른 것이 바뀔 때까지 다시 하지 않았다)
	end
	if not stopping then
		pcall(pushRank, s) -- (서버가 닫히는 중이면 순위판은 건너뛴다 — 계정의 저장이 30초 안에 다 끝나게)
	end
	saving -= 1
end

-- 곧 저장한다(키 설정 · 퀵슬롯처럼 바꾸자마자 나가기 쉬운 것): SAVE_SOON초 뒤에 — 그 사이 또 바꾸면 그때부터 다시 센다(연달아 바꾸는 동안에는 한 번만 쓴다)
--  사용자 2026-10-12: "지금 키세팅을하고 다시접속하면 키세팅이 초기화됩니다." — 바꾼 것은 60초마다 도는 저장을 기다렸고, 그 전에 나가면 나갈 때의 저장 하나에만 걸려 있었다
local SAVE_SOON = 4
local function saveSoon(s)
	s.dirty = true
	s.soon = os.clock() + SAVE_SOON
end

-- 이름표(다른 사람의 화면 — 채팅의 이름)에 쓰이게 사람에게 적어 둔다
local function markName(s)
	if not isBot(s.player) then
		s.player:SetAttribute("LuneName", if s.hero then s.name else nil)
	end
end

-- 잃은 이름 되돌리기(2026-11-11 밤 — 사용자: "LaNu 라는 닉네임을 원래 가지고있던사람이 닉네임이 지금 이름짓기인데 닉네임 뺏겨서 LaNu 라는 닉네임이 유실된이후에 되찾지못하고있어"):
--  10-26 옛 코드(들어올 때마다 Roblox 글 거르기에 다시 물어 가려지면 이름을 비우던 것 — S222에서 고침)가 지운 이름이다. Roblox의 거르기가 지금도 이 이름을 가려
--  주인이 다시 지으려 해도 「사용할 수 없는 이름」이 된다(nameFree) → 그 사람이 들어올 때 그 캐릭터의 이름이 비어 있으면 처음 지었던 이름으로 되돌린다
--  (처음 지을 때 이미 거른 이름이라 Roblox의 거르기는 다시 묻지 않는다 · 우리 금칙어 · 운영자 사칭은 다시 본다). 장부의 그 이름이 다른 사람의 것이면 되돌리지 않고 서버 출력에 남긴다.
--  한 번 되돌리면 이름이 비어 있지 않아 다시 하지 않는다. 사람 · 캐릭터 번호는 2026-10-26에 운영 저장소에서 읽어 둔 것(LUNE_PLAN S222)
--  2026-11-12 사용자 "LaNu 아직 닉네임 되찾지못하는데?" → 고친 것 셋: ① 고르기 화면이 되돌리기보다 먼저 열릴 수 있었다(계정을 다 읽은 표시 s.loaded 뒤에 장부를 기다리는 사이 Ready가
--   목록을 보냈다 — 화면엔 「이름 짓기」가 남고, 거기에 「LaNu」를 적으면 Roblox 거르기가 또 막았다) → s.preparing이 풀릴 때까지 Ready가 기다린다
--   ② 캐릭터 번호(cid)가 맞지 않거나 그 캐릭터에 이미 다른 이름이 있으면, 이름이 빈 캐릭터 가운데 같은 직업(class) · 가장 높은 레벨의 것에
--   ③ 그 사람이 「이름 짓기」로 이 이름을 직접 적어도 지어진다(World.isRestoreName — nameFree가 Roblox 거르기를 건너뛴다)
World.NAME_RESTORE = { [8514539943] = { { cid = 1, name = "LaNu", class = "reaper" } } }
-- 이 사람이 되찾을 이름인가(대소문자 · 띄어쓰기 무시 — 장부의 열쇠로 견준다)
function World.isRestoreName(userId: number, name: any): boolean
	if typeof(name) ~= "string" then
		return false
	end
	for _, r in World.NAME_RESTORE[userId] or {} do
		if Account.nameKey(r.name) == Account.nameKey(name) then
			return true
		end
	end
	return false
end
-- 되돌릴 캐릭터: 그 번호의 캐릭터가 이름이 비어 있으면 그것 · 아니면 이름이 빈 캐릭터 가운데 같은 직업 · 가장 높은 레벨(없으면 이름이 빈 것 가운데 가장 높은 레벨)
function World.restoreTarget(acct, r) -- (모듈 한 단의 지역 이름이 200개 한도라 World에 단다)
	local c = Account.find(acct, r.cid)
	if c and c.name == "" then
		return c
	end
	local best, bestSame = nil, false
	for _, x in acct.chars do
		if x.name == "" then
			local same = r.class ~= nil and x.class == r.class
			local lv = if typeof(x.hero) == "table" and typeof(x.hero.level) == "number" then x.hero.level else 1
			local blv = if best and typeof(best.hero) == "table" and typeof(best.hero.level) == "number" then best.hero.level else 0
			if not best or (same and not bestSame) or (same == bestSame and lv > blv) then
				best, bestSame = x, same
			end
		end
	end
	return best
end
function World.nameRestore(s)
	local list = World.NAME_RESTORE[s.player.UserId]
	if not list or s.guest or not s.acct then
		return
	end
	local changed = false
	for _, r in list do
		local c = World.restoreTarget(s.acct, r)
		if Account.hasName(s.acct, r.name) then
			continue -- 이미 그 이름의 캐릭터가 있다(되돌렸거나 · 스스로 지었다)
		end
		if c and not Account.nameBanned(r.name, false) then
			local mine = Store.claimName(Account.nameKey(r.name), s.player.UserId, os.time())
			if mine then
				c.name = r.name
				changed = true
				warn(("[이름] 잃은 이름을 되돌렸다: %d의 %s번 캐릭터 → %s"):format(s.player.UserId, tostring(c.id), r.name))
				Analytics.custom(s, "NameRestore", 1, "ok")
			else
				warn(("[이름] 잃은 이름을 되돌리지 못했다(장부 %s — 남의 것이거나 열지 못함): %d · %s"):format(tostring(mine), s.player.UserId, r.name))
				Analytics.custom(s, "NameRestore", 0, if mine == nil then "store" else "taken")
			end
		elseif not c then
			warn(("[이름] 잃은 이름을 되돌릴 캐릭터가 없다(이름이 빈 캐릭터 없음): %d · %s"):format(s.player.UserId, r.name))
			Analytics.custom(s, "NameRestore", 0, "nochar")
		end
	end
	if changed then
		saveAccount(s)
	end
end

-- 들어온 사람의 자리를 만든다. 계정을 읽어 둔다 — 캐릭터는 고르기 화면에서 들어갈 때 선다(onChars의 enter).
--  계정이 없는데 예전 저장(계정이 생기기 전의 캐릭터 하나)이 있으면 그 캐릭터를 첫 캐릭터로 옮긴다(이름은 비어 있다 — 들어가기 전에 짓는다). 예전 저장은 그대로 둔다.
function World.addPlayer(player)
	if sessions[player] then
		return
	end
	-- 같은 서버에서 막 나간 그 사람의 저장이 아직 쓰이는 중이면 끝날 때까지 기다린다(길어도 20초) — 그 전에 읽으면 옛 계정을 읽고,
	--  앞 자리의 잠금 풀기가 새 자리의 잠금을 풀었다(잠금이 서버 번호로만 적힌다 — 2026-10-18 검토)
	local waitedLeave = 0
	while leaving[player.UserId] and waitedLeave < 20 do
		waitedLeave += task.wait(0.2) or 0.2
	end
	if sessions[player] then
		return
	end
	local s = { player = player, hero = nil, acct = nil, cid = nil, scene = SCENES.start, skill = nil, jumped = true, loaded = false, dirty = false, name = "" }
	s.channel = World.leastChannel() -- 채널(2026-11-12): 들어올 때 — 채널 1이 찰 때까지는 1 · 그 뒤로는 사람이 가장 적은 채널
	sessions[player] = s
	-- 로블록스의 정책(나라 · 나이에 따라 다르다 — 유료 아이템 거래 등). 읽지 못하면 nil(막지 않는다)
	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and typeof(info) == "table" then
			s.policy = info
		end
	end)
	byUser[player.UserId] = s
	local guest, guestLevel, guestMode = World.guest()
	if guest == "new" or guest == "select" then
		s.guest = true -- 저장하지 않는 임시 계정: 캐릭터 만들기부터 해 본다(이름 장부에도 적지 않는다)
		s.acct = Account.new()
		if guest == "select" then
			for _, row in { { "달빛도끼", "axion", 12 }, { "밤의창", "riven", 31 }, { "", "mooni", 5 } } do
				local h = Hero.new(player.UserId, row[2])
				while h.level < row[3] do
					Hero.gainXp(h, N.xpNeed(h.level) - h.xp)
				end
				h.tut = Tutorial.finished()
				h.quests[Quests.FIRST.quest] = { done = true, c = {} } -- 자란 캐릭터다: 첫 퀘스트는 끝낸 것으로(전직 퀘스트는 그대로 — Lv.31 캐릭터로 「2차 전직」을 받은 모습을 본다)
				Hero.autoStat(h)
				local data = Hero.pack(h)
				data.bag.store = nil
				Account.add(s.acct, row[1], row[2], data, 0)
			end
		end
		s.loaded = true
		return
	end
	if guest then
		s.guest = true -- 저장하지 않는다(removePlayer · saveAll · 확인용 reset이 모두 건너뛴다)
		s.hero = guestHero(player.UserId, guest, guestLevel, guestMode)
		s.name = "시험 " .. CLASSES.classes[guest].name
		local scene = SCENES.scenes[s.scene]
		s.hero.x, s.hero.y = scene.spawn.x, scene.spawn.y
		-- 확인용 캐릭터도 서 있는 마을에는 들른 것이다(보통 캐릭터는 들어올 때 place가 적는다)
		if SCENES.homes[s.scene] then
			s.hero.home = s.scene
		end
		roomOf(s.scene)
		s.loaded = true
		markName(s)
		return
	end
	-- 계정을 읽기 전에 이 서버가 그 계정을 잡는다: 다른 서버가 잡고 있으면 읽지 않는다(두 서버가 번갈아 저장하면 물건이 복사된다)
	local held = false
	for attempt = 1, LOCK_TRIES do
		if holdAccount(player.UserId) then
			held = true
			break
		end
		if attempt < LOCK_TRIES then
			task.wait(LOCK_WAIT)
		end
		if sessions[player] ~= s then
			return -- 기다리는 사이에 나갔다
		end
	end
	if not held then
		s.guest, s.locked = true, true -- 이 자리에서는 아무것도 저장하지 않는다
		warn(("[lune] %d의 계정을 다른 서버가 잡고 있다 — 내보낸다"):format(player.UserId))
		kick(player, LOCK_KICK)
		return
	end
	s.held = true
	-- 읽지 못했다(라이브의 저장소가 답하지 않는다): 빈 계정으로 들여보내면 나갈 때 저장된 것을 덮어쓴다 — 저장하지 않고 내보낸다(잠금도 푼다)
	local function cannotRead()
		s.guest, s.locked = true, true
		if s.held and Store.unlock then
			Store.unlock(player.UserId)
		end
		s.held = false
		warn(("[lune] %d의 계정을 읽지 못했다 — 저장하지 않고 내보낸다"):format(player.UserId))
		kick(player, LOAD_KICK)
	end
	if sessions[player] ~= s then
		if Store.unlock then
			Store.unlock(player.UserId) -- 잡는 사이에 나갔다: 잠금을 남기지 않는다(150초 동안 다른 서버로 못 들어갔다 — 2026-10-18 검토)
		end
		s.held = false
		return
	end
	local data, failed = Store.loadAccount(player.UserId)
	if failed then
		cannotRead()
		return
	end
	-- 계정을 푸는 데서 오류가 나면(망가진 저장) 읽지 못한 것으로 친다 — 덮어쓰지 않고 다시 들어오라고 알린다(2026-10-18 검토: 오류로 멈춰 40초 동안 검은 화면이었다)
	local acct = nil
	-- 경험치 보정(2026-12-09 S692 — 사용자 "정확히해야지"): Lv.151 ~ 199 캐릭터가 있고 아직 보정하지 않은 계정은 곡선이 바뀐 네 때의 저장본을 읽어
	--  레벨마다 그때 낸 값으로 다시 센다(shared sim/account.luau Account.xpHist · xpFix — 읽지 못하면 넉넉한 쪽)
	local xpHist = nil
	if data and Account.xpFixNeeded(data) then
		local okH, res = pcall(Account.xpHist, function(at: number)
			return Store.accountAt(player.UserId, at)
		end)
		xpHist = if okH then res else { fallback = true }
		if xpHist.fallback then
			warn(("[lune] %d의 경험치 보정: 저장본을 읽지 못해 12-01 뒤의 값으로 셌다"):format(player.UserId))
		end
		if sessions[player] ~= s then
			return -- 읽는 사이에 나갔다(아무것도 저장하지 않았다 — 다음에 들어올 때 다시)
		end
	end
	-- 검은 발톱의 보상을 바뀐 보상으로(2026-12-11 S724 — 사용자 "발톱은 바뀐보상으로 지급을해야지" · shared sim/bcFix.luau): 새 버전에 처음 들어올 때 계정마다 한 번.
	--  검은 발톱을 깬 캐릭터가 있으면 첫 주가 끝난 때(12-10 0시)의 저장본을 읽어 첫 주의 격파를 센다 · 없으면 읽지 않고 「셌다」만 적는다(뒤에 새 보상으로 깬 것을 다시 세지 않게)
	local bcHist = nil
	if data then
		local BcFix = require(lune.sim.bcFix)
		if BcFix.needed(data) then
			local okB, res = pcall(BcFix.hist, function(at: number)
				return Store.accountAt(player.UserId, at)
			end)
			bcHist = if okB then res else { fallback = true }
			if bcHist.fallback then
				warn(("[lune] %d의 검은 발톱 보상: 12-10 저장본을 읽지 못해 첫 주를 하드로 쳤다"):format(player.UserId))
			end
			if sessions[player] ~= s then
				return -- 읽는 사이에 나갔다(아무것도 저장하지 않았다 — 다음에 들어올 때 다시)
			end
		else
			bcHist = { w1 = {} }
		end
	end
	if data then
		local okU, res = pcall(Account.unpack, data, xpHist, bcHist)
		if not okU then
			warn("[lune] 계정을 풀지 못했다: " .. tostring(res))
			cannotRead()
			return
		end
		acct = res
		-- 경험치 보정의 기록(S692): 세계 기록 xpfix_1209 = { { u = 사용자 번호, t = 때, fb = 저장본을 읽지 못했나, c = { { id, name, lv = 보정 전 레벨, xp = 보정 전 막대, add = 더한 경험치, at = 네 때의 레벨 } } } }
		--  (관리자가 대시보드 「데이터 저장소」 LuneWorld_v1에서 본다 · 2,000줄까지)
		-- 검은 발톱의 보상(S724)의 기록: 세계 기록 bcfix_1211 = { { u = 사용자 번호, t = 때, give = 돌려줄 서리 주화, got = 받은 조각, shard · coin = 남은 것, gear = 화심 장비의 주화 값, fb, c = 캐릭터마다 } }
		--  (깬 캐릭터가 있는 계정만 · 관리자가 대시보드 「데이터 저장소」 LuneWorld_v1에서 본다 · 2,000줄까지)
		if acct.bcFixRow then
			local row, uid = acct.bcFixRow, player.UserId
			acct.bcFixRow = nil
			if #row.c > 0 then
				task.spawn(function()
					Store.logAdd("bcfix_1211", function(old)
						local list = if typeof(old) == "table" then old else {}
						if #list < 2000 then
							table.insert(list, { u = uid, t = os.time(), give = row.give, got = row.got, shard = row.shard, coin = row.coin, gear = row.gear, fb = row.fb, c = row.c })
						end
						return list
					end)
				end)
			end
		end
		if acct.xpFixRows then
			local rows, fb, uid = acct.xpFixRows, xpHist and xpHist.fallback == true, player.UserId
			acct.xpFixRows = nil
			task.spawn(function()
				Store.logAdd("xpfix_1209", function(old)
					local list = if typeof(old) == "table" then old else {}
					if #list < 2000 then
						table.insert(list, { u = uid, t = os.time(), fb = fb, c = rows })
					end
					return list
				end)
			end)
		end
	end
	local adopted = false
	if not acct and not data then
		local old, oldFailed = Store.loadOld(player.UserId)
		if oldFailed then
			cannotRead()
			return
		end
		if sessions[player] ~= s then
			return -- 읽는 사이에 나갔다
		end
		acct = Account.adopt(old, os.time())
		adopted = #acct.chars > 0
	end
	if sessions[player] ~= s then
		return -- 읽는 사이에 나갔다
	end
	if not acct then
		-- 저장된 것이 있는데 읽을 수 없는 꼴이다: 덮어쓰지 않게 이 자리에서는 저장하지 않는다
		warn(("[lune] %d의 계정을 읽을 수 없는 꼴이다 — 이번에는 저장하지 않는다"):format(player.UserId))
		acct = Account.new()
		s.guest = true
	end
	s.acct = acct
	s.loaded = true
	-- 쓴 쿠폰의 보상을 지금의 목록에 맞춘다(쿠폰 펫을 바꿨을 때 — CashServer.syncCoupons · 2026-10-21)
	if CashServer.syncCoupons(acct) and not s.guest then
		saveAccount(s)
	elseif adopted then
		saveAccount(s)
	end
	s.preparing = true -- (아래 둘이 저장소를 기다리는 동안 Ready가 고르기 화면의 목록을 보내지 않게 — 2026-11-12 LaNu)
	CashServer.boxReset(s) -- 상자 판매 바로잡기(2026-11-10 — 판매 기록에 있는 세 사람 · 계정에 한 번 · 결제를 받기 전에)
	pcall(World.nameRestore, s) -- 잃은 이름 되돌리기(2026-11-11 밤 — LaNu · 잘못돼도 들어오는 것은 막지 않는다)
	s.preparing = nil
	Analytics.joined(s)
end

-- 세계에서 나온다(캐릭터 고르기 화면으로 · 나갈 때): 저장하고, 파티에서 빠지고, 방 사람들의 이름표에서도 빠진다
-- 파티에서 뺀다: 남은 파티원들을 돌려주고, 이 사람이 보낸 초대를 받은 사람들의 초대 상자를 닫는다(2026-10-18 검토: 30초 동안 남아 「받기」를 누르면 「받은 초대가 없다」)
local function partyLeave(uid: number)
	local left, _, cleared = Party.leave(book, uid)
	if World.finderLeft then
		World.finderLeft(uid, left) -- 파티 찾기(2026-11-05): 그 사람의 신청 · 방(방장이었으면 닫힌다)을 맞추고 남은 사람들에게 알린다
	end
	for _, to in cleared or {} do
		local ts = byUser[to]
		if ts then
			fire("PartyAsk", ts.player, { from = false })
		end
	end
	return left
end

local KEEP_TIME = 600 -- 캐릭터 고르기로 나갔다가 이 시간(초) 안에 같은 캐릭터로 다시 들어오면 체력 · 다시 쓰기 · 물약 대기를 이어 간다
local function leaveWorld(s)
	if s.hero and s.gbRun and World.gbossFinish then
		pcall(World.gbossFinish, s) -- 길드 보스의 방에서 캐릭터 고르기로(2026-12-12 S735): 그때까지의 기록을 적는다(게임을 끌 때 · 문으로 나갈 때와 같게 — 전에는 다음 캐릭터로 넘어가 게임을 끌 때에야 적혔다)
	end
	if s.hero and s.scene and rooms[s.scene] and rooms[s.scene].box then
		World.boxLeave(s, s.scene, true) -- 보상의 방에서 캐릭터 고르기로(2026-12-03): 그 캐릭터의 몫을 저장하기 전에 가방에
	end
	if s.hero and s.scene and rooms[s.scene] and rooms[s.scene].weekly then
		World.clearLeave(s, s.scene, true) -- 격파하고 보상의 방이 열리기 전에(2026-12-12 S735)
	end
	if s.hero then
		Analytics.finish(s) -- 모아 둔 달돈의 기록을 보낸다
		saveAccount(s)
		-- 체력 · 다시 쓰기(2~4차 · 버프) · 물약 대기는 저장하지 않는다 — 캐릭터 고르기를 오가 가득 찬 체력 · 다 돈 다시 쓰기로 돌아오지 않게 이 세션에 잠깐 둔다(2026-10-18 검토)
		if s.cid then
			s.keep = s.keep or {}
			s.keep[s.cid] = { at = World.now, hp = s.hero.hp, alive = s.hero.alive, cds = table.clone(s.hero.cds or {}), potionWait = s.hero.potionWait }
		end
	end
	local had, scene = s.hero ~= nil, s.scene
	if s.hero and scene and rooms[scene] then
		forgetIn(rooms[scene], scene, s.hero) -- (캐릭터 고르기로 — 남은 늦은 타를 버린다)
	end
	local left = partyLeave(s.player.UserId)
	s.hero, s.cid, s.skill, s.name = nil, nil, nil, ""
	s.riding = false -- (riding belongs to the character that left: the next one is not shown mounted - 2026-11-19)
	s.shop = nil -- (2026-11-19 검토: 달빛 상점 안에 있다는 표시가 남으면 다음 캐릭터는 방의 사람 목록에서 빠지고 — 이름표 없음 · 몬스터가 못 봄 — 움직임 · 스킬 요청이 모두 버려졌다)
	s.reroll, s.cineOn = nil, nil -- (2026-11-19 검토: 굴려 둔 추가 옵션 · 본 컷신의 표시는 그 캐릭터의 것 — 다음 캐릭터로 넘어가지 않는다. cineOn이 남으면 둘째 캐릭터는 같은 컷신에서 보호를 받지 못했다)
	s.scene = SCENES.start
	sendParty(left)
	if had then
		sendWho(scene)
	end
end

-- 경매장의 일(저장소를 기다리는 중)이 끝나기를 기다린다: 값을 치른 물건 · 받은 대금이 가방에 들어오기 전에 저장하고 나가지 않게(길어도 MARKET_WAIT초)
local MARKET_WAIT = 120 -- (2026-10-18 검토: 15초면 「모두 받기」 여럿 · 느린 저장소에서 경매장의 일이 끝나기 전에 저장하고 나가, 물건 · 달돈을 잃거나 서버를 옮기면 둘이 될 수 있었다)
--  2026-12-12 S734: 그 밖의 요청도 기다린다(s.holdN — World.held). 전에는 경매장 · 길드 만들기 · 이름 바꾸기만 기다려, 친구 신청을 받자마자(길드 초대를 받자마자) 캐릭터 고르기로
--   나가면 저장소의 답이 온 뒤의 일이 없는 캐릭터에 적혔다 — 신청은 지워졌는데 친구 목록에는 없고 · 길드원 명단에는 있는데 캐릭터는 길드가 없고 · 요청은 오류로 끝났다
local function marketIdle(s)
	local waited = 0
	while (s.marketBusy or s.guildBusy or (s.holdN or 0) > 0) and waited < MARKET_WAIT do -- (guildBusy = 길드 만들기 · 하우스의 값을 치르는 중 — 2026-11-24)
		waited += task.wait(0.1) or 0.1
	end
end

function World.removePlayer(player)
	local s = sessions[player]
	sessions[player] = nil
	byUser[player.UserId] = nil
	task.spawn(require(script.Parent.adminCmd).gone, player.UserId) -- 모든 서버의 접속자 목록에서 뺀다(2026-11-12)
	if s and s.macro then
		pcall(require(script.Parent.macroGuard).board, s, os.time(), true) -- 「모든 계정」(위험 순위)에 마지막 점수를 남긴다(2026-11-12 — 나간 사람도 관리 창에서 본다)
	end
	-- 파티에서는 저장을 기다리기 전에 뺀다(2026-10-18 검토: 경매장 · 저장을 기다리는 동안(길면 15초) 나간 사람이 파티장으로 남았고, 저장이 오류를 내면 영영 남았다)
	sendParty(partyLeave(player.UserId))
	pcall(require(script.Parent.friend).left, s) -- 친구(2026-11-27): 접속 표시 · 받은 · 보낸 친구 신청 · 그 사람의 귓속말 채널을 걷는다
	if World.yutDeps then
		pcall(require(script.Parent.yutGame).left, s, World.yutDeps()) -- 윷놀이(2026-12-07 S670): 기다리는 판 = 자리를 비운다 · 두는 판 = 컴퓨터가 이어서 둔다
	end
	if s and World.raceDeps then
		pcall(require(script.Parent.raceGame).left, s, World.raceDeps()) -- 루돌프 레이싱(2026-12-09 S686 혼자 달리기): 달리던 판은 버린다
	end
	leaving[player.UserId] = true -- 나가며 저장하는 중(같은 서버로 곧바로 다시 들어오면 이 저장이 끝난 뒤에 읽는다 — addPlayer)
	if s and s.hero and s.gbRun and World.gbossFinish then
		pcall(World.gbossFinish, s) -- (2026-11-24) logged out inside the guild boss room: the record so far counts
	end
	if s and s.hero and s.scene and rooms[s.scene] then
		if rooms[s.scene].box then
			pcall(World.boxLeave, s, s.scene, true) -- 보상의 방에서 게임을 껐다(2026-12-03): 그 사람의 몫을 저장하기 전에 가방에
		end
		if rooms[s.scene].weekly then
			pcall(World.clearLeave, s, s.scene, true) -- 격파하고 보상의 방이 열리기 전에 게임을 껐다(2026-12-12 S735)
		end
		forgetIn(rooms[s.scene], s.scene, s.hero) -- 나간 사람의 늦게 드는 타를 버린다(Room:forget)
	end
	if s and s.hero then
		marketIdle(s)
		pcall(Analytics.finish, s)
		saveAccount(s)
	elseif s and s.dirty and s.loaded and not s.guest then
		saveAccount(s) -- 캐릭터 고르기 화면에서 바꾼 것(소리 설정)을 남기고 나간다(2026-10-18 검토)
	end
	-- 저장을 끝낸 뒤에 계정의 잠금을 푼다(다른 서버로 옮겨 가면 그 서버가 바로 잡는다)
	if s and s.held and Store.unlock then
		Store.unlock(player.UserId)
	end
	leaving[player.UserId] = nil
	if s and s.hero then
		sendWho(s.scene)
	end
end

-- 바뀐 캐릭터를 모두 저장한다(틈틈이 · 서버가 닫힐 때)
--  저장하기 전에 계정의 잠금을 새로 고친다. 잠금을 잃었으면(이 서버가 오래 멈춰 있어 다른 서버가 넘겨받았다) 저장하지 않고 내보낸다 — 더 새로운 저장을 덮어쓰지 않게
function World.saveAll(onlyDirty: boolean?)
	for _, s in sessions do
		if s.held and not s.guest then
			if not holdAccount(s.player.UserId) then
				s.guest, s.locked, s.held = true, true, false
				warn(("[lune] %d의 계정의 잠금을 잃었다 — 저장하지 않고 내보낸다"):format(s.player.UserId))
				kick(s.player, LOCK_KICK)
			end
		end
		if (s.hero or s.dirty) and s.loaded and not s.guest and (s.dirty or not onlyDirty) then -- 캐릭터 고르기 화면에서 바꾼 것(소리 설정)도(2026-10-18 검토)
			local ok, err = pcall(saveAccount, s) -- 한 사람의 오류가 나머지의 저장을 막지 않게(2026-10-18 검토)
			if not ok then
				warn("[lune] 저장하다 오류: " .. tostring(err))
			end
		end
	end
end

function World.session(player)
	return sessions[player]
end

function World.room(key: string)
	return roomOf(key)
end
-- 그 방이 열려 있는가(만들지 않고 본다 — 빈 토벌의 방을 닫았는지 볼 때)
function World.hasRoom(key: string): boolean
	return rooms[key] ~= nil
end

-- ---------- 패킷 ----------
local function describe(s)
	local room = roomOf(s.scene):describe(s.hero.id)
	room.who = roster(s.scene)
	return { self = selfView(s), bag = Bag.view(s.hero), quests = Quests.view(s.hero.quests), bond = Bond.view(s.hero, os.time()), scene = s.scene, x = s.hero.x, y = s.hero.y, room = room, id = s.hero.id, name = s.name }
end

local function onReady(player)
	World.addPlayer(player)
	local s = sessions[player]
	-- 저장된 것을 읽는 중이면 기다린다 — 잠금을 기다리고(6번 x 1.5초) 읽기를 다시 해 보는 동안(2026-10-18 검토: 10초면 모자라 검은 화면에 멈췄다).
	--  그 사이에 내보내졌으면(다른 서버가 잡고 있다 · 읽지 못했다) 곧 끊긴다
	local waited = 0
	while s and (not s.loaded or s.preparing) and not s.locked and sessions[player] == s and waited < 40 do -- (preparing = 계정을 읽은 뒤 바로잡는 중 — 2026-11-12)
		task.wait(0.1)
		waited += 0.1
	end
	if not s or not s.loaded then
		return nil
	end
	if not s.hero then
		return if s.acct then { select = Account.view(s.acct) } else nil -- 캐릭터 고르기 화면부터
	end
	task.defer(sendWho, s.scene) -- 먼저 와 있던 사람들에게 내가 왔다고 알린다
	sendParty({ player.UserId })
	return describe(s)
end

-- 이름을 지을 수 있는가: 꼴 → 내 다른 캐릭터의 이름 → 글 거르기 → 이름 장부(남이 가진 이름). 돌려주는 것: 되는가, 안 되는 까닭
--  skip = 견주지 않을 내 캐릭터(이름이 없던 캐릭터에 이름을 지어 줄 때)
local TAKEN, LATER = Account.TEXT.taken, Account.TEXT.later
-- Roblox의 글 거르기를 거친다. 돌려주는 것: 물어봤는가(서비스가 답했는가), 걸러진 데 없이 그대로인가
--  Studio에서는 걸러 주지 않고 그대로 돌려준다 — 실제 서버에서만 걸러진다(그래서 우리 목록 Account.nameBanned가 따로 있다)
-- Roblox의 글 거르기(모두에게 보이는 글 — Broadcast). 가려진 데(#)가 있으면 두 번 더 물어 한 번이라도 깨끗하면 깨끗한 것으로 본다(2026-10-25 사용자: "Ryuville 이라는 닉네임이 왜 … 사용못하는 닉네임으로 걸리는거야?" —
--  우리 금칙어에는 걸리지 않는 이름이 들어올 때 Roblox의 거르기에 가려져 이름이 지워졌다. Roblox의 거르기는 같은 글도 때에 따라 다르게 · 잘못 가린다는 보고가 있다:
--  devforum.roblox.com/t/inconsistency-of-filtering/33736 · /t/text-being-falsely-censored-at-a-much-higher-rate/4743424). 돌려주는 것: 물어봤는가, 깨끗한가
local function filtered(name: string, userId: number): (boolean, boolean)
	local askedAny = false
	for _ = 1, 3 do -- (묻는 것 자체가 Roblox에 다녀오는 시간이 걸린다 — 따로 기다리지 않는다)
		local asked, out = pcall(function()
			return TextService:FilterStringAsync(name, userId):GetNonChatStringForBroadcastAsync()
		end)
		askedAny = askedAny or asked
		if asked and out == name then
			return true, true
		end
	end
	return askedAny, false
end

local NAME_BURST, NAME_GAP = 5, 3 -- 이름 확인(저장소에 묻는 것): 한 사람이 한 번에 5번까지 · 3초마다 한 번씩 다시 찬다
local function nameFree(s, name: any, skip: any?): (boolean, string?)
	local ok, why = Account.nameOk(name, Admin.is(s.player)) -- 관리자 계정은 운영자 이름(운영자 · GM …)을 지을 수 있다(2026-10-29)
	if not ok then
		return false, why
	end
	if Account.hasName(s.acct, name, skip) then
		return false, TAKEN
	end
	if s.guest then
		return true, nil -- 임시 계정: 장부도 글 거르기도 거치지 않는다(저장하지 않는 캐릭터다)
	end
	-- Roblox의 글 거르기: 걸러진 데가 있으면 쓸 수 없다. 물어보지 못했을 때도 짓지 못한다(거르지 않은 이름이 남에게 보이면 안 된다)
	--  (잃었다가 되찾는 이름 — World.NAME_RESTORE: 처음 지을 때 이미 거른 이름이라 다시 묻지 않는다 · 2026-11-12 LaNu)
	local asked, clean = true, true
	if not World.isRestoreName(s.player.UserId, name) then
		asked, clean = filtered(name, s.player.UserId)
	end
	if not asked then
		return false, LATER
	elseif not clean then
		return false, Account.TEXT.banned
	end
	local owner = Store.nameOwner(Account.nameKey(name))
	if owner == false then
		return false, LATER
	elseif owner ~= nil and owner ~= s.player.UserId then
		return false, TAKEN
	end
	return true, nil
end

-- 이름을 장부에 내 것으로 적는다(먼저 적은 사람이 갖는다). 돌려주는 것: 되는가, 안 되는 까닭
local function claim(s, name: string): (boolean, string?)
	if s.guest then
		return true, nil
	end
	local mine = Store.claimName(Account.nameKey(name), s.player.UserId, os.time())
	if mine == nil then
		return false, LATER
	elseif not mine then
		return false, TAKEN
	end
	return true, nil
end

-- 캐릭터 고르기 화면의 일(세계에 캐릭터가 서 있지 않을 때만 — leave만 빼고).
--  check(이름) → { ok, why }: 그 이름을 지을 수 있는가(중복 확인)
--  create(이름, 직업) → { ok, why, id, select }: Lv.1 캐릭터를 만든다
--  name(번호, 이름) → { ok, why, select }: 이름이 없는 캐릭터(계정이 생기기 전의 캐릭터)에 이름을 짓는다
--  delete(번호, 이름) → { ok, why, select }: 캐릭터를 지운다 — 그 캐릭터의 이름을 그대로 적어 보내야 한다(잘못 누른 것이 아님을 서버도 본다)
--  enter(번호) → Ready와 같은 것(self · bag · room …): 그 캐릭터로 세계에 들어간다
--  leave() → { select }: 세계에서 나와 고르기 화면으로(저장하고 나온다)
local function onCharsInner(player, action: string, a: any, b: any, burn: any) -- burn = 만들 때 「달빛 버닝 캐릭터로」(2026-11-27)
	local s = sessions[player]
	if not s or not s.loaded or not s.acct then
		return nil
	end
	local acct = s.acct
	if action == "leave" then
		if s.hero then
			-- (2026-11-19 검토: 나가는 동안 — 저장소에 쓰는 사이 — 다른 요청을 받지 않는다(World.gated). 그 전에는 캐릭터를 적은 뒤 · 저장이 끝나기 전에 온
			--  경매 등록 · 재설정 · 교환이 그대로 처리돼, 적힌 캐릭터에는 물건이 남고 판에는 올라가는 식으로 둘이 될 수 있었다)
			s.leaving = true
			local ok, err = pcall(function()
				marketIdle(s) -- 경매장의 일이 끝난 뒤에 나온다(받을 것이 그 캐릭터의 가방에 들어간 뒤에)
				local waited = 0 -- 이름 바꾸기가 저장소의 대답을 기다리는 중이면 끝난 뒤에(주문서를 먼저 썼다 — 못 바꾸면 이 캐릭터의 가방에 돌려줘야 한다 · 2026-11-19 검토 ②)
				while s.renameBusy and waited < MARKET_WAIT do -- (경매장의 일과 같은 한도 — 30초면 저장소가 느릴 때 주문서를 쓴 채 나가졌다 · 검토 ⑤)
					waited += task.wait(0.1) or 0.1
				end
				leaveWorld(s)
				markName(s)
			end)
			s.leaving = nil
			if not ok then
				warn("[lune] 캐릭터 고르기로 나가다 오류: " .. tostring(err))
			end
		end
		return { select = Account.view(acct) }
	elseif s.hero then
		return nil
	end
	if action == "check" then
		-- 저장소 · 글 거르기에 묻는 이름 확인은 한 사람이 한 번에 NAME_BURST번까지 · NAME_GAP초마다 한 번씩 다시 찬다(2026-10-18 검토: 새 이름을 1초에 두 번씩
		--  끝없이 물어 서버의 저장소 몫을 다 쓰면, 들어오는 사람의 계정을 읽지 못해 내보내졌다). 이름의 꼴만 보는 것(글자 수 · 쓸 수 없는 글자)은 그대로 곧장 답한다
		if Account.nameOk(a) then
			local nowC = os.clock()
			s.nameTokens = math.min(NAME_BURST, (s.nameTokens or NAME_BURST) + (nowC - (s.nameAt or nowC)) / NAME_GAP)
			s.nameAt = nowC
			if s.nameTokens < 1 then
				return { ok = false, why = "잠시 뒤에 다시 확인해 주세요" }
			end
			s.nameTokens -= 1
		end
		local ok, why = nameFree(s, a)
		return { ok = ok, why = why }
	elseif action == "keytype" then
		-- 조작 타입을 골랐다(2026-11-24 저녁 — 첫 캐릭터를 만든 뒤의 고르는 판): 계정에 적는다(바꿔 둔 키는 그 타입의 기본으로 — 아직 없다)
		if a ~= "arrow" and a ~= "wasd" then
			return { ok = false, why = "없는 조작 타입입니다" }
		end
		acct.keyType = a
		acct.keys = false
		saveAccount(s)
		return { ok = true, select = Account.view(acct) }
	elseif action == "create" then
		if Account.full(acct) then
			return { ok = false, why = ("캐릭터는 %d명까지 만들 수 있습니다"):format(Account.maxChars(acct)) }
		elseif typeof(b) ~= "string" or not CLASSES.classes[b] then
			return { ok = false, why = "없는 직업입니다" }
		end
		local ok, why = nameFree(s, a)
		if ok then
			ok, why = claim(s, a)
		end
		if not ok then
			return { ok = false, why = why }
		end
		local data = Hero.pack(Hero.new(player.UserId, b))
		data.bag.store = nil
		local ckHow = require(lune.sim.chick).open(acct) -- 만들기 바로 전의 계정으로: 이 새 캐릭터가 병아리가 되는가("new" · "low" · "fresh"(시작한 지 5일 안 — S651) · "again" · nil)
		local c = Account.add(acct, a, b, data, os.time())
		-- 병아리 지원(2026-12-05 S649 · S650 사용자 "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자"): 캐릭터가 없거나 모두 Lv.50 이하인 계정이 만든 새 캐릭터 = 병아리 캐릭터 ·
		--  졸업 전에 병아리를 지웠던 계정이면 이 캐릭터가 이어받는다(sim/chick.luau). 아래 달빛 버닝과 따로 정한다 — 둘 다 받을 수 있다(사용자 S650 "병아리 이벤트+달빛버닝이 가능해야해")
		if c and require(lune.sim.chick).made(acct, ckHow, c.id, os.time()) then
			Analytics.custom(s, "ChickStart", 1, ckHow)
		end
		-- 달빛 버닝(2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식"): 만들 때 「버닝으로」를 고르면(burn = true)
		--  겨울 이벤트 동안 · 이 계정에 아직 버닝 캐릭터가 없을 때만 이 새 캐릭터를 버닝 캐릭터로(계정에 하나 · 바꾸지 못한다)
		local burned = false
		if burn == true and acct.wn then
			local Winter = require(lune.sim.winter)
			burned = Winter.burnPick(acct.wn, c.id, 1, Winter.nowOf(acct.wn)) == true
			if burned then
				Analytics.custom(s, "WinterBurnPick", 1, b)
			end
		end
		saveAccount(s)
		Analytics.made(s)
		return { ok = true, id = c.id, burn = burned, select = Account.view(acct) }
	elseif action == "name" then
		local c = Account.find(acct, a)
		if not c or c.name ~= "" then
			return { ok = false, why = "이름을 지을 수 없는 캐릭터입니다" }
		end
		local ok, why = nameFree(s, b, c.id)
		if ok then
			ok, why = claim(s, b)
		end
		if not ok then
			return { ok = false, why = why }
		end
		c.name = b
		saveAccount(s)
		return { ok = true, select = Account.view(acct) }
	elseif action == "move" then
		-- 자리 옮기기(2026-12-04 사용자 "캐릭터 선택창에서 캐릭터 배치 위치 바꿀수 있게 해주고"): 고른 캐릭터를 왼쪽(-1) · 오른쪽(+1)의 캐릭터와 바꾼다.
		--  연달아 옮기는 동안은 저장하지 않고 마지막에서 SAVE_SOON초 뒤 한 번(saveSoon · 고르는 화면에서도 — World.saveDue의 orderSoon)
		if not Account.move(acct, a, b) then
			return { ok = false, why = "더 옮길 수 없습니다" }
		end
		s.orderSoon = true
		saveSoon(s)
		return { ok = true, select = Account.view(acct) }
	elseif action == "delete" then
		local c = Account.find(acct, a)
		if not c then
			return { ok = false, why = "없는 캐릭터입니다" }
		elseif c.name ~= "" and b ~= c.name then
			return { ok = false, why = "캐릭터의 이름을 똑같이 적어야 지울 수 있습니다" }
		end
		if typeof(c.hero) == "table" and c.hero.cen == 1 and Store.censusAdd then
			task.spawn(Store.censusAdd, c.hero.class, -1, os.time()) -- 직업별 인구에서도 뺀다(2026-11-21)
		end
		if typeof(c.hero) == "table" and typeof(c.hero.guild) == "string" then
			task.spawn(require(script.Parent.guild).charDeleted, player.UserId, c.id, c.hero.guild) -- 길드에서도 뺀다(2026-11-24)
		end
		-- 달빛 버닝 캐릭터를 지우면 버닝의 자리가 빈다(2026-12-01 밤 사용자 "버닝캐릭터를 지우면 다시 버닝캐릭터를 생성할수있는데 수령한 버닝보상을 또받지는못해"):
		--  새 캐릭터를 다시 「버닝으로」 만들 수 있다 · 이미 받은 레벨 달성 보상(acct.wn.burnGot)은 그대로 남아 다시 받지 못한다. 지우는 창이 그것을 알린다(client title.luau)
		if acct.wn and acct.wn.burn == c.id then
			acct.wn.burn = false
		end
		require(lune.sim.chick).deleted(acct, c.id) -- 병아리 지원(2026-12-05): 졸업 전의 병아리 캐릭터면 자리가 빈다(다음에 만드는 캐릭터가 이어받는다 · 받은 보상은 그대로)
		Account.remove(acct, c.id)
		saveAccount(s)
		-- 명예의 전당에서도 뺀다
		local rankKey = Rank.charKey(player.UserId, c.id)
		Store.rankRemove("level", rankKey)
		Store.rankRemove("power", rankKey)
		Store.rankRemove("play", rankKey)
		Store.rankInfoRemove(rankKey)
		if c.name ~= "" and not s.guest then
			Store.freeName(Account.nameKey(c.name), player.UserId) -- 지운 캐릭터의 이름은 다시 누구나 지을 수 있다(내 제안)
		end
		return { ok = true, select = Account.view(acct) }
	elseif action == "enter" then
		local c = Account.find(acct, a)
		if not c then
			return nil
		elseif c.name == "" then
			return { ok = false, why = "이름을 먼저 지어야 합니다" }
		end
		-- 이름을 다시 본다: 지은 뒤에 우리 금칙어(Account.nameBanned)가 늘었으면 이름을 비우고 다시 짓게 한다.
		--  Roblox의 글 거르기로는 이제 비우지 않는다(2026-10-26 사용자: "LaNu 라는 닉네임도 지금 똑같은 방식으로 날아갔어 … 이런일이 절대 생기면안된다").
		--  전에는 들어올 때마다 다시 물어 가려져 오면 비웠다 — 지을 때 거르기를 거친 이름(「Ryuville」 · 「LaNu」)이 Roblox의 거르기가 그때그때 달라 지워졌다(세 번 물어도 · S220).
		--  지을 때 모두에게 보이는 글(Broadcast)로 거른 이름이다. 지금 가려져 오면 서버 출력에만 남긴다(제가 정한 것 — create.roblox.com/docs/ui/text-filtering).
		if not s.guest then
			-- 운영자 사칭(2026-10-29 사용자: "이미 생성된경우 닉네임 변경할수있도록 안내해주고 사용 못하게 해야한다"): 관리자 계정이 아니면 같은 길로 이름을 비우고 까닭을 알린다
			--  → 고르기 화면에 그 캐릭터가 「이름 짓기」로 남는다(레벨 · 아이템 · 퀘스트는 그대로). 비운 이름은 장부에서 놓아 준다(그 이름은 다시 누구도 지을 수 없다 — nameOk)
			local staffOk = Admin.is(player)
			if Account.nameBanned(c.name, staffOk) then
				local staff = not staffOk and Account.nameStaff(c.name)
				Store.freeName(Account.nameKey(c.name), player.UserId)
				warn(("[이름] 들어올 때 이름을 비웠다(%s): %s"):format(if staff then "운영자 사칭" else "금칙어", c.name))
				c.name = ""
				saveAccount(s)
				return { ok = false, why = if staff then Account.TEXT.staffGone else Account.TEXT.gone, select = Account.view(acct) }
			end
			task.spawn(function()
				local asked, clean = filtered(c.name, player.UserId)
				if asked and not clean then
					warn(("[이름] Roblox 글 거르기가 지금은 가린다(이름은 그대로 둔다): %s · %d"):format(c.name, player.UserId))
				end
			end)
		end
		local hero = Hero.unpack(player.UserId, c.hero)
		if not hero then
			return { ok = false, why = "이 캐릭터를 읽을 수 없습니다" }
		end
		-- 키 설정은 계정의 것(2026-11-07 사용자: "지금 키세팅을 캐릭터별로 해줘야하는 불편함이있어"): 계정에 적힌 키가 있으면 어느 캐릭터든 그 키로 ·
		--  아직 없으면(바꾸기 전의 저장) 이 캐릭터가 바꿔 둔 키를 계정의 것으로 삼는다(먼저 들어간 캐릭터의 것 — 제가 정한 것)
		if acct.keys then
			hero.keys = table.clone(acct.keys)
		elseif next(hero.keys or {}) ~= nil then
			acct.keys = table.clone(hero.keys)
		end
		-- 창고를 늘리는 부탁(「창고 칸 +4」 — 2026-10-18): 이 캐릭터가 이미 끝낸 것은 계정에 붙인다(그 보상이 생기기 전에 끝낸 캐릭터)
		for id, st in hero.quests do
			local def = Quests.def(id)
			if st.done and def and (def.reward.store or 0) > 0 then
				acct.storeGot[id] = true
			end
		end
		hero.storeExtra = Account.storeExtra(acct)
		Bag.loadStore(hero, acct.store) -- 창고는 계정의 것: 어느 캐릭터로 들어가든 같은 창고다
		-- 칭호 창고(2026-12-05 — sim/titles.luau): 계정의 창고에 맡긴 칭호(같은 표 — 맡기고 찾으면 계정에 바로 적힌다) · 이 계정의 다른 캐릭터들이 가진 칭호(같은 칭호를 다시 주지 않게)
		acct.titleBox = acct.titleBox or {}
		hero.titleBox = acct.titleBox
		hero.titleOther = require(lune.sim.titles).others(acct, c.id)
		-- 뺀 맵에 남은 저장(반달 나루 — 2026-10-16 밤): 마지막 맵 · 마지막으로 들른 마을을 그 자리를 대신하는 곳으로(scenes의 gone)
		if hero.last and SCENES.gone[string.match(hero.last, "^(.-)#c?w?p?[nh]?%d+$") or hero.last] then
			hero.last = SCENES.gone[string.match(hero.last, "^(.-)#c?w?p?[nh]?%d+$") or hero.last]
		end
		if hero.home and SCENES.gone[hero.home] then
			hero.home = SCENES.gone[hero.home]
		end
		s.hero, s.cid, s.name = hero, c.id, c.name
		task.spawn(function() -- 영구 게임 패스(경험치 · 드롭률 1.25배 — 2026-10-22): 로블록스에 물어 이 캐릭터에 얹는다(묻는 동안 들어서는 것을 기다리지 않게)
			if CashServer.applyPasses(s) and s.hero == hero then
				sendSelf(s)
			end
		end)
		acct.last = c.id
		-- 첫 퀘스트를 아직 끝내지 않은 새 캐릭터는 사당 안(사제의 방)에서 시작한다 — 그 밖에는 마지막으로 있던 맵(없으면 마지막 마을 · 시작 마을)
		--  사용자 2026-10-16 밤: "게임을 시작하면 항상 초승달마을에서 시작합니다" → 메이플처럼 나갔던 맵의 시작 자리에서 다시 시작한다(resumeScene)
		local startKey, startX, startY = Quests.firstScene(hero.quests, hero.level), nil, nil
		if not startKey then
			startKey, startX, startY = resumeScene(hero)
		end
		if not hero.tut.done and SCENES.scenes[Tutorial.SCENE] then
			startKey, startX, startY = Tutorial.SCENE, nil, nil -- 꿈에서 깨지 않은 새 캐릭터는 꿈(튜토리얼)에서 시작한다(2026-10-14) · 자리는 꿈의 시작 자리(이어하기의 자리를 쓰지 않는다 — 2026-10-18 검토)
		end
		if not SCENES.scenes[startKey] then
			startKey, startX, startY = SCENES.start, nil, nil
		end
		-- 매크로 감옥(2026-11-11 — modules/macroGuard.luau): 이 계정이 아직 갇혀 있으면 검정 방에서 시작한다(어느 캐릭터든 — 감옥은 계정의 것)
		if require(script.Parent.macroGuard).jailedAcct(s) and rawget(SCENES.scenes, require(script.Parent.macroGuard).JAIL) then -- (지역 이름의 한도 — 여기서 부른다)
			startKey, startX, startY = require(script.Parent.macroGuard).JAIL, nil, nil
		end
		local scene = SCENES.scenes[startKey]
		place(s, startKey, startX or scene.spawn.x, startY or scene.spawn.y)
		-- 꿈의 물약 미션에서 다시 들어왔다: 체력은 저장하지 않아 가득 찬 채라 물약을 마실 수 없다 — 그 미션이면 다시 조금 다친 채로(tutChanged와 같은 셈 · 2026-10-18 검토)
		if Tutorial.isDream(s.scene) then
			local def = Tutorial.current(hero.tut)
			if def and Tutorial.kind(def) == "potion" and hero.hp > hero.maxHp * 0.6 then
				hero.hp = math.floor(hero.maxHp * 0.6)
			end
		end
		-- 캐릭터 고르기로 잠깐 나갔다 온 같은 캐릭터: 체력 · 다시 쓰기 · 물약 대기를 이어 간다(leaveWorld의 keep — 쓰러진 채 나갔으면 마을에서 가득 찬 채로)
		local kept = s.keep and s.keep[c.id]
		if kept then
			s.keep[c.id] = nil
			if World.now - kept.at <= KEEP_TIME then
				if kept.alive and kept.hp > 0 then
					hero.hp = math.clamp(math.floor(kept.hp), 1, hero.hp) -- (꿈의 물약 미션이면 위에서 덜어 둔 체력보다 많아지지 않게)
				end
				for k, v in kept.cds do
					if v > World.now then
						hero.cds[k] = v
					end
				end
				hero.potionWait = math.max(hero.potionWait or 0, (kept.potionWait or 0) - (World.now - kept.at))
			end
		end
		roomOf(s.scene)
		s.dirty = true
		s.rankSent = nil
		markName(s)
		pushRank(s) -- 들어오자마자 순위판에 올린다(명예의 전당)
		Analytics.begin(s) -- 이 캐릭터의 기록을 시작한다(레벨 · 퀘스트 · 달돈을 이 때부터 견준다)
		-- 출석: 오늘 처음이면 칸이 찬다(어느 캐릭터든 계정에 하루 한 칸) — 화면이 판을 물을 때 「오늘 처음」(fresh)이라 알려 창을 한 번 띄운다
		if Attend.checkIn(acct.att, os.time()) then
			Achieve.add(acct.ach, "attend")
			Cash.passAdd(acct, "attend", os.time()) -- 달빛 패스: 출석 = 달빛 2(2026-10-20)
			s.attFresh = true
		end
		acct.cd = acct.cd or require(lune.sim.countdown).new()
		if require(lune.sim.countdown).checkIn(acct.cd) then -- 겨울 카운트다운의 도장(2026-11-24 — 출석과 같은 때 · 계정에 하루 하나)
			s.cdFresh = true
			s.dirty = true
		end
		acct.wn = acct.wn or require(lune.sim.winter).new()
		require(lune.sim.winter).apply(acct.wn, hero, s.cid) -- 겨울 이벤트(2026-11-24): 이 캐릭터의 버닝 · 계정의 사냥 버프 · 프리미엄의 덤(이벤트 동안만)
		s.achAlive = hero.alive
		task.defer(sendWho, s.scene) -- 먼저 와 있던 사람들에게 내가 왔다고 알린다
		sendParty({ player.UserId })
		return describe(s)
	end
	return nil
end


-- 캐릭터 만들기 · 들어가기 · 지우기 · 나오기는 한 사람에 하나씩(2026-10-18 검토): 저장소를 기다리는 사이에 「지우기」가 끼어들면, 지운 캐릭터로 들어가
--  창고가 저장되지 않는 채 물건을 꺼내 경매에 올리면 물건이 둘이 됐다 · 만들기 둘을 같이 보내면 이름이 장부에만 남거나 같은 이름이 둘 생겼다. 이름 확인(check)은 읽기만 해서 막지 않는다
local function onChars(player, action: string, a: any, b: any, burn: any)
	local s = sessions[player]
	if action == "check" or not s then
		return onCharsInner(player, action, a, b, burn)
	end
	if s.charsBusy then
		return { ok = false, why = "앞의 일을 처리하고 있습니다. 잠시만 기다려 주세요" }
	end
	s.charsBusy = true
	local ok, res = pcall(onCharsInner, player, action, a, b, burn)
	s.charsBusy = false
	if not ok then
		warn("[lune] 캐릭터 일에서 오류: " .. tostring(res))
		return nil
	end
	return res
end

-- ---------- 명예의 전당 ----------
--  판 셋의 위 열 줄. 서버가 Rank.REFRESH초마다 한 번만 읽어 둔 것을 준다(물을 때마다 저장소를 읽지 않는다).

-- 접속하지 않은 사람의 레벨 줄도 다시 셈한다(2026-11-11 저녁 사용자: "그니까 랭킹 누가 접속을 안해도 갱신이 되어야하는거아니야?"):
--  전에는 줄을 그 캐릭터가 이 게임에 들어와 있을 때만 고쳐 적어(pushRank) 셈이 바뀌면(150 위가 열림 · 150끼리 찍은 차례) 들어오지 않은 사람의 줄이 옛 셈으로 남았다.
--  이제 서버가 판을 읽을 때(60초마다) 그 판의 줄 가운데 이 서버에 없는 캐릭터의 것을 그 계정의 저장본(Store.loadAccount → chars[].hero)으로 다시 셈해 다르면 고쳐 적는다.
--  한 줄은 한 서버에서 30분에 한 번만 읽는다(저장소 읽기의 몫 — 판의 스무 줄이면 30분에 많아야 스무 번 · 제가 정한 것) · 뒤에서 한다(판을 주는 일은 기다리지 않는다).
--  Lv.150인데 저장본에 찍은 때(maxAt)가 없으면(10-24 전에 오르고 그 뒤로 들어오지 않음) 그 줄은 그대로 둔다 — 지금 때로 셈하면 늦게 찍은 것으로 떨어진다. 찾아 둔 셋(Rank.MAX_FIX)은 그 때로
--  board = "power"(2026-11-29 — 사용자 "전투력 랭킹에 길드스킬쓰면 반영되서 올라가버려"): 전투력 판도 저장본의 전투력(Hero.power — 이제 버프를 뺀 값)으로 다시 셈해, 줄이 더 높으면 낮춘다.
--   (버프가 걸린 채 적힌 줄을 그 사람이 다시 들어오지 않아도 바로잡는다 · 올리는 쪽은 고치지 않는다 — 다른 서버에서 노는 사람의 줄은 그 서버가 새로 적는다)
World.rankSyncState = { at = {}, busy = false, EVERY = 1800 }
function World.rankSync(rows, board: string?)
	local st = World.rankSyncState
	if st.busy or (Store.isOffline and Store.isOffline()) then
		return
	end
	if board == "power" then
		return World.rankSyncPower(rows)
	end
	local online = {}
	for _, s in sessions do
		if s.player and s.cid then
			online[Rank.charKey(s.player.UserId, s.cid)] = true
		end
	end
	local todo = {}
	for _, row in rows do
		if not online[row.key] and World.now - (st.at[row.key] or -1e9) >= st.EVERY then
			table.insert(todo, row)
		end
	end
	if #todo == 0 then
		return
	end
	st.busy = true
	task.spawn(function()
		local changed = false
		for _, row in todo do
			st.at[row.key] = World.now
			local uid, cid = string.match(row.key, "^c(%d+)_(%d+)$")
			uid, cid = tonumber(uid), tonumber(cid)
			local ok, data, failed = false, nil, nil
			if uid and cid then
				ok, data, failed = pcall(Store.loadAccount, uid)
			end
			if ok and not failed and typeof(data) == "table" and typeof(data.chars) == "table" then
				for _, c in data.chars do
					if typeof(c) == "table" and c.id == cid and c.hero ~= nil then
						local okH, h = pcall(Hero.unpack, uid, c.hero)
						if okH and h then
							local fixAt = Rank.MAX_FIX[row.key]
							local maxAt = if fixAt and (not h.maxAt or h.maxAt > fixAt) then fixAt else h.maxAt
							if not (h.level == N.MAX_LEVEL and not maxAt) then
								local score = Rank.levelScore(h.level, h.xp, Hero.xpNeed(h), maxAt, h.capAt)
								-- 고쳐 적는 것은 셋만: 저장본의 레벨이 줄보다 높다 · Lv.150(찍은 차례로 다시 세운다) · Lv.200(오른 차례).
								--  같은 레벨(151 ~ 199)의 경험치 비율은 고치지 않는다 — 다른 서버에서 놀고 있는 사람의 줄(그 서버가 30초마다 새로 적는다)을 조금 늦은 저장본으로 덮지 않게 · 레벨이 낮아지는 쪽으로도 고치지 않는다
								local saved, onBoard = Rank.levelOf(score), Rank.levelOf(row.score)
								local fix = saved > onBoard or (saved == onBoard and (h.level == N.MAX_LEVEL or h.level >= N.LEVEL_CAP))
								if fix and score ~= row.score then
									Store.rankSet("level", row.key, score)
									changed = true
								end
							end
						end
						break
					end
				end
			end
		end
		st.busy = false
		if changed then
			st.dirty = true -- 다음에 물을 때 고친 판을 다시 읽는다(rankCache = nil로 하면 판을 짓는 도중에 끝난 셈이 그 끝에 다시 옛 판으로 덮였다)
		end
	end)
end
-- 전투력 판(위 World.rankSync의 board "power" — 2026-11-29): 이 서버에 없는 캐릭터의 줄을 저장본의 전투력으로 다시 셈해 줄이 더 높으면 낮춘다(같은 30분 · 같은 바쁨 표시)
function World.rankSyncPower(rows)
	local st = World.rankSyncState
	local online = {}
	for _, s in sessions do
		if s.player and s.cid then
			online[Rank.charKey(s.player.UserId, s.cid)] = true
		end
	end
	local todo = {}
	for _, row in rows do
		if not online[row.key] and World.now - (st.at["p:" .. row.key] or -1e9) >= st.EVERY then
			table.insert(todo, row)
		end
	end
	if #todo == 0 then
		return
	end
	st.busy = true
	task.spawn(function()
		local changed = false
		for _, row in todo do
			st.at["p:" .. row.key] = World.now
			local uid, cid = string.match(row.key, "^c(%d+)_(%d+)$")
			uid, cid = tonumber(uid), tonumber(cid)
			local ok, data, failed = false, nil, nil
			if uid and cid then
				ok, data, failed = pcall(Store.loadAccount, uid)
			end
			if ok and not failed and typeof(data) == "table" and typeof(data.chars) == "table" then
				for _, c in data.chars do
					if typeof(c) == "table" and c.id == cid and c.hero ~= nil then
						local okH, h = pcall(Hero.unpack, uid, c.hero)
						if okH and h then
							local okP, power = pcall(Hero.power, h)
							if okP and typeof(power) == "number" and typeof(row.score) == "number" and power < row.score then
								Store.rankSet("power", row.key, power)
								changed = true
							end
						end
						break
					end
				end
			end
		end
		st.busy = false
		if changed then
			st.dirty = true
		end
	end)
end

-- 마을(초승달 마을 · 은달 항구)의 랭킹 석상 1 · 2 · 3(2026-11-12 사용자: "석상은 150레벨때 찍은 순서대로 랭킹 1,2,3등이 박제되는거야 200확장으로인해서 랭킹변동된다고
--  석상사람이 바뀌면 안되지 뭐하는거야? 200으로 인한 랭킹석상은 또 다른곳에 만들거야"): 레벨 판이 아니라 Lv.150에 오른 차례의 세계 기록으로 — 레벨이 올라도 바뀌지 않는다.
--  1위 = 처음 만렙의 기록(firstMax) · 2 · 3위 = 만렙 열 사람의 기록(maxTen — titles.luau)에서 1위를 뺀 차례의 첫 둘(순위 사슴 선물 CashServer.maxGift와 같은 기록).
--  이름만 지금의 것(이름 바꾸기 주문서 — 레벨 판의 이름 기록 rankInfo · 없으면 기록의 이름) · 직업은 기록의 것. 기록이 아직 없으면 false(받침대만)
--  (11-11 S404에서 레벨 판을 레벨 차례로 바꾸면서 석상이 그 판을 따라 바뀌었다 — 제 실수)
function World.statueRows()
	local first = require(script.Parent.firstMax).get()
	local ten = require(script.Parent.titles).ten()
	local recs = {}
	if typeof(first) == "table" and typeof(first.key) == "string" then
		table.insert(recs, first)
	end
	for _, rec in (if typeof(ten) == "table" then ten else {}) do
		if #recs >= 3 then
			break
		end
		if typeof(rec) == "table" and typeof(rec.key) == "string" and not (first and rec.key == first.key) then
			table.insert(recs, rec)
		end
	end
	local out = {}
	for i = 1, 3 do
		local rec = recs[i]
		if rec and typeof(rec.class) == "string" then
			local info = Store.rankInfoGet(rec.key)
			local name = if typeof(info) == "table" and typeof(info.name) == "string" and info.name ~= "" then info.name else rec.name
			out[i] = { name = name, class = rec.class, key = rec.key }
		else
			out[i] = false
		end
	end
	return out
end

local function rankBoards()
	if rankCache and not World.rankSyncState.dirty and World.now - rankAt < Rank.REFRESH then
		return rankCache
	end
	World.rankSyncState.dirty = false
	local boards = {}
	for _, board in Rank.BOARDS do
		-- 관리자 계정의 줄은 거른다(지금 들어와 있지 않은 관리자의 캐릭터가 예전에 올라가 있어도 — 2026-10-15)
		local rows = {}
		for _, row in Store.rankTop(board, Rank.TOP + 10) do -- 이름을 모르는 줄 · 관리자의 줄이 빠질 것을 생각해 넉넉히 읽는다
			if not Admin.isId(Rank.userOf(row.key)) then
				table.insert(rows, row)
			end
		end
		if board == "level" then
			-- 찾아 둔 오른 때(강타 · 0NJ4 · 여왕)의 점수가 옛 점수로 낮으면 올린다(2026-10-29 — sim/rank.luau의 fixMax). 서버가 처음 읽을 때는 판에 안 보이는 것도
			Rank.fixMax(rows, function(key, score)
				Store.rankRaise("level", key, score)
			end, not World.maxFixed)
			World.maxFixed = true
			World.rankSync(rows) -- 접속하지 않은 사람의 줄도 저장본으로 다시 셈한다(2026-11-11 저녁)
		elseif board == "power" then
			World.rankSync(rows, "power") -- 버프가 걸린 채 적힌 전투력 줄을 저장본으로 낮춘다(2026-11-29 — 길드 스킬 「수호목의 눈」)
		end
		-- 운영자로 보일 수 있는 이름(2026-10-29 — 이미 판에 올라간 것)은 이름을 바꿀 때까지 판에서 뺀다(관리자의 줄은 위에서 이미 뺐다)
		local view, keys = Rank.view(board, rows, function(key)
			local info = Store.rankInfoGet(key)
			if info and typeof(info.name) == "string" and info.name ~= "" and Account.nameStaff(info.name) then
				return nil
			end
			return info
		end)
		-- 레벨 판 1위 고정(2026-10-24 처음 150 — 「레벨 순위 1위에 영원히 새겨집니다」) → 2026-11-11 처음 Lv.200이 나오면 그 사람으로 넘어간다(사용자 "200만렙 달성 이벤트 … 150때랑 똑같아").
		--  처음 200이 나오기 전에는 처음 150의 고정 그대로(약속한 것) — 제가 정한 것
		local capList = if board == "level" then require(script.Parent.titles).cap() else nil
		local first200 = if typeof(capList) == "table" and typeof(capList[1]) == "table" then capList[1] else nil
		--  2026-11-11 저녁(사용자: "151렙이 있는데 랭킹 1등이 안되는데? 만렙 풀리면 이제는 200기준으로 정렬되어야지 150동렙일때만 찍은순서로 되는거고"):
		--   처음 150의 1위 고정을 뺐다 — 판은 레벨 차례(Lv.150끼리는 찍은 차례 · sim/rank.luau levelScore). 고정은 처음 Lv.200만(그 사람은 차례로도 1위다)
		boards[board] = if first200 then Rank.pinFirst(view, first200, keys, N.LEVEL_CAP) else view
	end
	-- 길드의 판(2026-11-24 밤 — modules/guildWar.luau의 War.rankRows: 길드 보스의 길드 점수 · 이번 주): 못 읽으면 빈 판
	do
		local okG, rowsG = pcall(function()
			return require(script.Parent.guildWar).rankRows(Rank.TOP)
		end)
		boards.guild = if okG and typeof(rowsG) == "table" then rowsG else {}
	end
	boards.statues = World.statueRows() -- 랭킹 석상(Lv.150에 오른 차례 — 판이 아니다 · 2026-11-12)
	rankCache, rankAt = boards, World.now
	return boards
end

local function onRank(player)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	-- 내 것은 방금의 값으로(관리자는 올리지 않는다 — rankSent가 없다). 순위판에 쓰는 것은 한 사람이 30초에 한 번(2026-10-18 검토: 장비를 바꿔 끼며
	--  순위판을 거듭 열면 열 때마다 저장소에 써서 서버의 쓰기 몫을 다 쓸 수 있었다 — 저장할 때마다도 쓴다)
	if s.rankPushAt == nil or World.now - s.rankPushAt >= 30 then
		s.rankPushAt = World.now
		pushRank(s)
	end
	local sent = s.rankSent
	if sent and s.rankFresh ~= sent.level then
		s.rankFresh = sent.level
		rankCache = nil -- 내 레벨이 달라졌으면 다시 읽는다(내가 판에 있는지 바로 보이게)
	end
	return rankBoards()
end

-- 이 계정이 로벅스를 썼다: 계정에 더하고 후원 판에 올린다(이름은 지금 하는 캐릭터). 게임 안 상점(개발자 상품)이 생기면 그 영수증 처리에서 부른다 — 지금은 부르는 곳이 확인용 명령뿐이다.
function World.addSpent(player, robux: number)
	local s = sessions[player]
	if not s or not s.acct or typeof(robux) ~= "number" or robux <= 0 then
		return
	end
	s.acct.spent += math.floor(robux)
	if Admin.is(player) then
		saveAccount(s)
		return -- 관리자 계정은 후원 판에 올리지 않는다(2026-10-15)
	end
	local key = Rank.userKey(player.UserId)
	if s.name ~= "" then
		Store.rankInfoSet(key, { name = s.name, class = if s.hero then s.hero.class else false }, s.guest == true)
	end
	Store.rankSet("robux", key, s.acct.spent, s.guest == true)
	rankCache = nil
	saveAccount(s)
end

-- 달조각이 있는 맵들(자리 보고마다 볼 맵만)
local SHARD_SCENES = {}
for _, x in Bond.DATA.shards do
	SHARD_SCENES[x.scene] = true
end

local moveTo: (any, string, number, number) -> () -- 그 사람을 그 장면의 (x, y)로 옮긴다(화면에는 Revive — 아래에서 채운다)
local function onMove(player, x: number, y: number, dir: number, key: any)
	local s = sessions[player]
	if not s or not s.hero or not s.hero.alive then
		return
	end
	local scene = SCENES.scenes[s.scene]
	local hero = s.hero
	require(script.Parent.macroGuard).onMove(s, x, y) -- 매크로 확인: 들른 칸(2026-10-23)
	-- 다른 맵(방)의 자리(2026-10-21): 서버가 아는 맵의 자리로 받지 않는다 — 받으면 그 맵의 땅 속을 「서버가 아는 자리」로 적었다가 화면을 그리로 되돌려 보낼 수 있었다
	--  (사용자 2026-10-21 폰: "대쉬하다가 맵을뚫고 낑기는 현상"). 4초 넘게 계속 다른 맵이면 화면과 서버가 어긋난 것이다(문의 대답이 늦어 화면만 옛 맵에 남았다 …) — 서버의 맵으로 다시 보낸다
	if typeof(key) == "string" and key ~= s.scene then
		s.wrongSince = s.wrongSince or World.now
		if World.now - s.wrongSince >= 4 and World.now - (s.resyncAt or -99) >= 4 then
			s.wrongSince, s.resyncAt = nil, World.now
			moveTo(s, s.scene, hero.x, hero.y)
		end
		return
	end
	s.wrongSince = nil
	if x < 0 or x > scene.w * G.TILE or y < -200 or y > scene.h * G.TILE + G.FALL_OUT then
		return
	end
	-- 장면을 옮긴 직후: 옮겨 놓은 자리에서 먼 보고는 옮겨지기 전에 떠난 늦은 보고다(관리 이동처럼 서버가 먼저 옮기면, 화면이 그것을 알기 전에 보낸 옛 장면의 자리가 뒤따라 온다) — 받지 않는다.
	--  LOAD_STALE초가 지나면 예전처럼 받는다(어긋난 채 남지 않게)
	if s.stale then
		local near = math.abs(x - hero.x) <= MOVE_SLACK and math.abs(y - hero.y) <= MOVE_SLACK * 2
		if not near and World.now - s.stale < LOAD_STALE then
			return
		end
		s.stale = nil
	end
	arrived(s) -- 자리 보고가 왔다 = 화면이 열렸다
	-- 그 맵의 시작 자리로 온 것은 받는다(맵 아래로 떨어지면 화면이 시작 자리로 돌려놓는다 — 이것까지 막으면 그 뒤로 자리가 영영 어긋난다).
	--  떨어질 수 있었을 때만이다: 서버가 아는 자리 가까이에 맵의 바닥이 뚫린 곳이 있을 때(2026-10-18 검토: 아무 데서나 시작 자리로 옮겨 보스의 패턴을 피할 수 있었다)
	local atSpawn = math.abs(x - scene.spawn.x) <= MOVE_SLACK and math.abs(y - scene.spawn.y) <= MOVE_SLACK * 2 and holeNear(scene, hero.x)
	local dx, dy = math.abs(x - hero.x), math.abs(y - hero.y)
	refillMove(s)
	if hero.warpMark then -- 서버가 몸을 옮기는 스킬을 돌렸다(sim/caster.luau) — 그 뒤의 첫 보고부터 WARP_TIME초
		-- 옮긴 지 WARP_TIME초가 지난 표시는 버린다(2026-10-25 — 서버가 몸을 옮기는 돌격 · 망령 돌진 · 불꽃 돌진 뒤 몇 초 지나 온 먼 보고까지 받았다)
		if typeof(hero.warpMark) ~= "number" or roomOf(s.scene).time - hero.warpMark <= WARP_TIME then
			hero.warpAt = World.now
		end
		hero.warpMark = nil
	end
	local jumpedOk = s.jumped and dx <= JUMP_SLACK and dy <= JUMP_SLACK -- 맵을 옮긴 직후의 첫 보고(아무 데나가 아니라 넉넉한 거리 안 — 2026-10-18 검토)
	-- 자동 검사만 세우는 표시: 다음 보고 하나를 거리와 상관없이 받는다(서버의 세션에만 있다 — 화면이 보내는 어떤 것으로도 서지 않는다).
	--  검사가 졸개 곁 · 문 앞으로 사람을 바로 옮길 때 쓴다(전에는 s.jumped가 그 구실을 했다 — 2026-10-18에 그것을 좁혔다)
	local trusted = s.trust == true
	s.trust = nil
	local up = math.max(0, hero.y - y) -- 위로 간 만큼(화면의 y는 아래로 는다)
	-- 바람(2026-12-09 S698 — scene.winds의 zone): 앞 자리와 새 자리가 같은 바람의 넓이 안이면 이동 몫을 보지도 빼지도 않는다(한 번의 보고에 가는 거리의 한도는 그대로).
	--  바람 기둥은 1초에 150점을 오르고 · 날개 발판은 1초 남짓에 열 칸 넘게 날고 · 튀는 구름은 171점을 튀어 오른다 — 몫(위로 1초에 240점 · 160점까지)을 이어 쓰면 다 쓰고 되돌려졌다.
	--  넓이 = 그 바람이 몸을 옮길 수 있는 데뿐(공방 build_lune_maps.mjs가 날아갈 길을 따라가 잰다) — 그 밖으로 나가는 보고는 보통처럼 센다
	local windOk = require(lune.sim.wind).within(scene, hero.x, hero.y, x, y) -- (맨 위의 local로 두지 않는다 — 이 파일은 맨 위 이름이 200개에 닿아 있다)
	if not trusted and not jumpedOk and not atSpawn and (dx > MOVE_SLACK or dy > MOVE_SLACK * 2 or (not windOk and (dx > s.moveBudget or up > s.upBudget))) then
		-- 순간이동하는 스킬을 쓴 직후에는 받는다(그 스킬이 갈 수 있는 거리 안에서) — 한 번 쓰면 한 번만(2026-10-18 검토: 보고마다 받아 1.5초 동안 끝없이 갔다)
		local warped = hero.warpAt ~= nil and World.now - hero.warpAt <= WARP_TIME and math.abs(x - hero.x) <= WARP_SLACK and math.abs(y - hero.y) <= MOVE_SLACK * 2
		if warped then
			hero.warpAt = nil
		else
			-- 순간이동은 믿지 않는다(서버가 아는 자리를 그대로 둔다) — 그리고 화면을 그 자리로 되돌린다.
			--  되돌리지 않으면 그 뒤의 보고가 모두 멀어서, 서버가 아는 자리와 화면의 자리가 영영 어긋난다(2026-10-07의 가시 고장과 같은 일)
			if World.now - (s.warpSent or -9) > 0.5 then
				s.warpSent = World.now
				hero.x, hero.y = Room.physics.freeSpot(scene, hero.x, hero.y) -- 되돌려 보낼 자리도 땅 속이면 꺼내서(2026-10-21 — 끼임)
				fire("Warp", player, hero.x, hero.y)
			end
			return
		end
	end
	s.jumped = false
	if not windOk then
		s.moveBudget = math.max(0, s.moveBudget - dx)
		s.upBudget = math.max(0, s.upBudget - up)
	end
	hero.x, hero.y, hero.dir = x, y, dir
	if World.grounded(scene, x, y) then
		s.groundAt = World.now -- 땅을 디뎠다(World.hoverStep이 본다 — 2026-11-19)
	end
	-- 달조각(2026-10-16 — 로스트아크의 모코코 씨앗): 닿으면 줍는다
	if SHARD_SCENES[SCENES.base(s.scene)] then -- (2026-11-19 검토: 채널의 방 r2a1#c2도 그 맵 r2a1의 달조각 — 그 전에는 채널 2~5에서 달조각 · 숨은 이야기가 없었다)
		local id = Bond.touchShard(hero.bond, SCENES.base(s.scene), x, y)
		if id then
			s.dirty = true
			if s.acct then
				Achieve.add(s.acct.ach, "shard") -- 업적: 달조각(2026-10-16)
			end
			fire("BondView", player, Bond.view(hero, os.time()), { kind = "shard", id = id })
		end
	end
end

local tutChanged: (any) -> () -- 튜토리얼의 진행이 바뀌었을 때(아래 applyResult 앞에서 채운다)
local riftExitSpot: (any?) -> (number, number) -- 토벌에서 나와 서는 곳 = 토벌대장 앞 · 던전 = 그 문 앞(아래 onRift 곁에서 채운다)
-- 튜토리얼의 미션을 넘겼다(before째부터 지금 앞까지): 넘긴 미션마다 경험치(design/tutorial.js의 xp — 수련 인형 앞까지는 Lv.1 몫의 share씩, upAt 미션에서 Lv.2가 되게 채운다).
--  「경험치 · 레벨 업」이 화면에 뜨게 Gain을 보낸다. 그 뒤의 미션은 경험치가 없다
local function tutAdvanced(s, before: number)
	local h = s.hero
	local X = Tutorial.DATA.xp
	local upIndex = 0
	for i, def in Tutorial.STEPS do
		if def.id == X.upAt then
			upIndex = i
		end
	end
	local gained, ups = 0, 0
	for i = before, math.min(h.tut.step - 1, Tutorial.TOTAL) do
		if h.level == 1 and i <= upIndex then
			local left = N.xpNeed(1) - h.xp
			local amount = if i == upIndex then left else math.min(math.floor(N.xpNeed(1) * X.share), left - 1)
			if amount > 0 then
				ups += Hero.gainXp(h, amount)
				gained += amount
			end
		end
	end
	if gained > 0 then
		fire("Gain", s.player, { xp = gained, ups = ups, level = h.level })
	end
	-- 「능력치 찍기 · 스킬 찍기」의 차례인데 이미 다 찍었다(미션 전에 창을 열어 찍었다): 그 미션은 끝난 것으로 넘긴다 — 찍을 점수가 없어 막히지 않게
	while true do
		local d = Tutorial.current(h.tut)
		local k = if d then Tutorial.kind(d) else ""
		if (k == "stat" and (h.ap or 0) <= 0) or (k == "sp" and (h.sp or 0) <= 0) then
			Tutorial.onEvent(h.tut, k)
		else
			break
		end
	end
	tutChanged(s)
end
-- 서버가 아는 일(잡기 · 줍기 · 물약 · 능력치 · 스킬)이 꿈에서 일어났다
local function tutEvent(s, kind: string)
	if not Tutorial.isDream(s.scene) or s.hero.tut.done then
		return
	end
	local before = s.hero.tut.step
	if Tutorial.onEvent(s.hero.tut, kind) then
		tutAdvanced(s, before)
	elseif kind == "kill" then
		tutChanged(s) -- 셋 가운데 몇을 잡았는지(판의 셈)
	end
end
-- 튜토리얼(꿈): "done" n = 화면만 아는 n째 미션(걷기 · 뛰기 · 내려가기 · 말 걸기 · 기술 · 창)을 끝냈다 · "skip" = 꿈을 건너뛰고 사당에서 깨어난다(이 계정이 한 번 끝낸 뒤에만)
World.WAKE_STEP = 60 -- 꿈에서 깬 사람이 사당의 문에서 안쪽으로 떨어져 서는 거리(점 — 문에 닿는 거리 28보다 멀게) [제가 정한 것]
local function onTut(player, action: string, n: any)
	local s = sessions[player]
	if not s or not s.hero or not Tutorial.isDream(s.scene) or s.hero.tut.done then
		return nil
	end
	if action == "done" then
		local before = s.hero.tut.step
		if Tutorial.report(s.hero.tut, n) then
			tutAdvanced(s, before)
		end
		return { tut = Tutorial.pack(s.hero.tut) }
	elseif action == "skip" and s.acct and s.acct.tutDone and s.hero.alive then
		Tutorial.finish(s.hero.tut)
		-- (2026-11-19 새 플레이어 조사: 꿈은 늘 Lv.2로 끝나는데 건너뛰면 Lv.1 그대로였다 — 첫 퀘스트(135)를 끝내도 Lv.3에 못 미쳐 둘째 퀘스트(Lv.3부터)를 받지 못하고, 받을 것이 없는 채 사냥해야 했다)
		if s.hero.level == 1 then
			Hero.gainXp(s.hero, math.max(0, N.xpNeed(1) - s.hero.xp))
		end
		local to = Tutorial.DATA.exit
		local dest = SCENES.scenes[to]
		local from = s.scene
		place(s, to, dest.spawn.x + World.WAKE_STEP, dest.spawn.y)
		s.dirty = true
		sendSelf(s)
		local room = roomOf(to):describe(s.hero.id)
		room.who = roster(to)
		sendWho(from)
		sendWho(to)
		return { scene = to, x = s.hero.x, y = s.hero.y, room = room } -- (place가 세운 자리)
	end
	return nil
end

-- 퀘스트 연출(장면 — shared/lune/cine.luau): 장면이 도는 동안은 맞지 않는다(90초가 넘으면 저절로 풀린다 — 화면이 「끝났다」를 못 보냈을 때). 본 장면은 캐릭터에 적는다
local function onCine(player, action: string, id: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	local h = s.hero
	if action == "on" then
		-- 아직 안 본 장면 하나에 한 번만(2026-10-18 검토: 「on」을 90초마다 보내면 영원히 맞지 않았다 — 스토리 보스까지)
		--  그 장면이 나올 때(맵 · 퀘스트 — Cine.fits)일 때만 · 틀면 본 것으로 적는다(나갔다 들어와 다시 틀지 못하게 — 2026-10-18 검토)
		if not Cine.known(id) or h.cine[id] or not Cine.fits(id, s.scene, h.quests) then
			return
		end
		s.cineOn = s.cineOn or {}
		if s.cineOn[id] then
			return
		end
		s.cineOn[id] = true
		h.cine[id] = true
		s.dirty = true
		h.inCine = true
		local at = os.clock()
		s.cineAt = at
		task.delay(90, function()
			if s.cineAt == at then
				h.inCine = false
			end
		end)
	elseif action == "off" then
		h.inCine = false
		s.cineAt = nil
	elseif action == "seen" and Cine.known(id) and not h.cine[id] then
		h.cine[id] = true
		s.dirty = true
	end
end

-- 간이 포탈(2026-10-15 — 사용자: "사냥터 안에서 끝에서 끝으로 이동하는 간이 포탈 … 메이플에 있습니다"): 그 앞에 서 있으면 같은 맵의 짝 자리로 옮기고 화면에 알린다(Warp)
local function onHop(player, id: string)
	local s = sessions[player]
	if not s or not s.hero or not s.hero.alive then
		return
	end
	require(script.Parent.macroGuard).onAct(s, "hop") -- 매크로 행동 로그(2026-11-09)
	local warps = SCENES.scenes[s.scene].warps or {}
	for _, w in warps do
		if w.id == id and math.abs(w.x - s.hero.x) <= 28 and math.abs(w.y - s.hero.y) <= 28 then
			for _, t in warps do
				if t.id == w.at then
					s.hero.x, s.hero.y = t.x, t.y
					-- 옮겨 놓은 자리에서 먼 보고(화면이 Warp를 받기 전에 보낸 옛 자리)는 LOAD_STALE초 동안 버린다 — 그 전(s.jumped)에는 옛 자리 보고를 「거리와 상관없이」 받아
					--  캐릭터가 옛 포탈 자리로 돌아갔고, 그 뒤 새 자리 보고는 너무 멀다고 되돌려져 「이전 포탈 위치로 롤백」이 났다(2026-11-09 사용자 "사냥터에서 좌우 포탈 내부쿨 짧게 넣어서 왔다갔다할때 바로 또 되돌아가는 경우 없게해주고, 사냥터 위치를 바뀌는 이동포탈의 경우 이미지가 전부 리로드되지않았는데 넘어갈때 다시 그냥 이전포탈위치로 롤백되는경우가있어서 짧게 페이드아웃을 넣거나 전부로드시키는방안이필요해")
					s.stale = World.now
					fire("Warp", player, t.x, t.y, true) -- (넷째 = 간이 포탈 — 화면이 짧게 막을 친다)
					return
				end
			end
		end
	end
end

-- ---------- 채널(2026-11-12 사용자: "현재 vip 서버를 매크로로 인해서 닫았는데 그래서 사냥터에 사람이 너무 겹치는 현상이 발생한다 그래서 메이플스토리처럼 한 서버에 채널을 두어서
--  채널변경으로 사냥터를 별개로 쓸수있는개념을 도입할수있나?") — sim/channel.luau · 공방 design/world.js CHANNELS ----------
--  사냥 맵만 채널마다 따로 된 방(roomKeyFor) · 마을 · 실내 · 던전 · 보스 방은 같이. 들어올 때 사람이 가장 적은 채널(World.leastChannel) ·
--  Net "Channel": "list" → { ok, now, counts, count, wait } · "go", n → 그 채널로(사냥 맵에 서 있으면 그 자리 그대로 그 채널의 방으로 — 화면은 Revive로 막을 치고 다시 그린다)
function World.channelCounts(): { [number]: number }
	local c = {}
	for _, o in sessions do
		if not isBot(o.player) then
			local n = o.channel or 1
			c[n] = (c[n] or 0) + 1
		end
	end
	return c
end
function World.leastChannel(): number
	return require(lune.sim.channel).pick(World.channelCounts()) -- (채널 1이 fill명 찰 때까지는 1 — 2026-11-12)
end
function World.onChannel(player, action: any, n: any)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	local Channel = require(lune.sim.channel)
	local W = Channel.DATA.words
	local function reply(ok: boolean?, why: string?)
		local wait = math.max(0, math.ceil((s.channelAt or -math.huge) + Channel.DATA.gap - World.now))
		local c, list = World.channelCounts(), {}
		for i = 1, Channel.COUNT do
			list[i] = c[i] or 0 -- (빈 채널도 0으로 — 구멍 난 표는 원격 호출에서 줄이 틀어진다)
		end
		return { ok = ok == true, why = why, now = s.channel or 1, counts = list, count = Channel.COUNT, wait = wait, splits = Channel.splits(SCENES.base(s.scene) or s.scene) }
	end
	if action == "list" then
		return reply(true)
	elseif action ~= "go" or not Channel.valid(n) then
		return reply(false, W.busy)
	elseif n == (s.channel or 1) then
		return reply(true)
	elseif World.now < (s.channelAt or -math.huge) + Channel.DATA.gap then
		return reply(false, Format.fill(W.wait, { s = math.ceil((s.channelAt or 0) + Channel.DATA.gap - World.now) }))
	end
	local h = s.hero
	if not h.alive or h.inCheck or h.inCine or s.voyage or s.shop or s.loading or s.marketBusy then
		return reply(false, W.busy)
	end
	s.channel = n
	s.channelAt = World.now
	local base = SCENES.base(s.scene) or s.scene
	if Channel.splits(base) then
		s.channelForce = true -- (파티원을 따라가지 않고 고른 채널로 — roomKeyFor)
		local ok, err = pcall(moveTo, s, base, h.x, h.y) -- (그 자리 그대로 · 그 채널의 방으로)
		s.channelForce = nil
		if not ok then
			warn("[lune] 채널을 옮기지 못했다: " .. tostring(err))
		end
		Analytics.custom(s, "Channel", n, base)
	end
	sendParty(Party.members(book, player.UserId)) -- 파티원에게 내가 어느 방인지
	return reply(true)
end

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
			local broom = rooms[s.scene]
			if broom and broom.box then
				to, x, y = World.boxDoor(broom.box.boss) -- 보상의 방에서 나왔다: 그 보스의 문 앞(2026-10-28 — 방의 문은 하나라도 보스마다 다른 곳으로)
			end
			if SCENES.base(s.scene) == "in_gboss" and World.gbossOut then
				World.gbossFinish(s) -- (2026-11-24 저녁) 길드 보스의 방에서 문으로 나왔다: 그때까지의 기록을 적고 들어온 자리로
				to, x, y = World.gbossOut(s)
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
			if waking then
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
			local room = roomOf(to):describe(s.hero.id)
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
	local wroom = rooms[s.scene]
	if wroom and wroom.weekly and wroom.weekly.state == "clear" then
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
	Hero.revive(s.hero)
	local homeKey = if s.hero.home and SCENES.homes[s.hero.home] and SCENES.scenes[s.hero.home] then s.hero.home else SCENES.start
	if not s.hero.tut.done and SCENES.scenes[Tutorial.SCENE] then
		homeKey = if Tutorial.isDream(s.scene) then s.scene else Tutorial.SCENE -- 꿈(튜토리얼)에서 쓰러지면 꿈의 처음으로(마을로 나가지 않는다 · 그 꿈의 방 그대로)
	end
	local scene = SCENES.scenes[homeKey]
	local from = s.scene
	place(s, homeKey, scene.spawn.x, scene.spawn.y, true)
	local room = roomOf(s.scene):describe(s.hero.id)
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

-- 튜토리얼(꿈)의 진행이 바뀌었다: 저장할 것으로 적고 내 상태를 보낸다. 물약 미션의 차례가 되면 꿈속에서 조금 다친다(체력이 가득하면 물약을 마실 수 없다 — 체력 60%)
tutChanged = function(s)
	s.dirty = true
	local def = Tutorial.current(s.hero.tut)
	if def and Tutorial.kind(def) == "potion" and s.hero.hp > s.hero.maxHp * 0.6 then
		s.hero.hp = math.floor(s.hero.maxHp * 0.6)
	end
	sendSelf(s)
end

-- 판정의 결과를 방에 푼다: 맞은 것 · 잡은 것(경험치 · 퀘스트 · 떨어진 것) · 달 수정 · 내 상태. cur = 때린 사람의 자리 · key = 그 방
local function applyResult(cur, key: string, result)
	-- 무니의 달 수정이 생기거나 사라졌다
	if result.crystals or result.crystalGone then
		toRoom(key, "Crystal", { add = result.crystals or {}, gone = result.crystalGone or {} })
	end
	if #result.hits > 0 then
		toRoom(key, "Hits", cur.player.UserId, result.hits)
	end
	local grew = false
	-- 한 번의 판정으로 여럿을 잡으면 사람마다 퀘스트 · 일일 의뢰 · 내 상태(파티원)를 끝에 한 번만 보낸다
	--  (2026-12-08 최적화 — 사용자 "게임이점점 무거워서 플레이시 랙이걸리는데": 전에는 잡은 수만큼 보냈다 — 다섯을 잡으면 파티원마다 내 상태 다섯 번)
	local pend = {}
	local function later(gs)
		local w = pend[gs]
		if not w then
			w = {}
			pend[gs] = w
		end
		return w
	end
	local guard = if #result.kills > 0 then require(script.Parent.macroGuard) else nil -- 매크로 확인: 처치를 센다(2026-10-23)
	for _, kill in result.kills do
		-- 매크로 확인의 처치 = 그 몬스터를 실제로 때린 사람만(kill.hitters — 경험치를 나눠 받는 같은 맵의 파티원은 세지 않는다: 2026-10-26 파티를 맺고 잠수한 사람이 문제를 받았다)
		if guard then
			for _, id in kill.hitters or {} do
				local hs = byUser[id]
				if hs then
					guard.onKill(hs)
				end
			end
		end
		for _, gain in kill.gains do
			local gs = byUser[gain.hero]
			if gs then
				if gs.acct then
					Achieve.killed(gs.acct.ach, kill.kind, key, #kill.gains > 1) -- 업적: 처치 · 파티로 처치(함께 잡은 사람이 있다) · 그 지역의 몬스터 종류
					Cash.passAdd(gs.acct, "kill", os.time(), 1) -- 달빛 패스: 몬스터 100마리마다 달빛 2
					-- 겨울 이벤트의 눈 치우기 · 겨울 패스의 「내 레벨의 몬스터」(2026-11-24): 경험치를 받았고 그 몬스터가 내 레벨에 맞을 때(경험치의 % — 설계의 hunt.rate 이상)
					if gs.acct.wn and kill.lv and (gain.xp or 0) > 0 and require(lune.sim.winter).on(require(lune.sim.winter).nowOf(gs.acct.wn)) and N.xpRate(gs.hero.level, kill.lv) >= require(lune.sim.winter).DATA.hunt.rate then
						local Winter = require(lune.sim.winter)
						local before = Winter.ready(gs.acct.wn, gs.cid, gs.hero.level)
						Winter.killed(gs.acct.wn, 1)
						-- 이번 주의 눈꽃 사냥터(2026-12-01 — sim/winterMore.luau More.zoneKill): 그 주의 지역에서 내 레벨의 몬스터 → 몇 마리마다 눈꽃
						local zsc = SCENES.scenes[SCENES.base(key) or key]
						local zc = Winter.More.zoneKill(gs.acct.wn.mo, zsc and zsc.region, Winter.nowOf(gs.acct.wn) or Winter.clock())
						if zc > 0 then
							if Bag.give(gs.hero, Winter.DATA.coin.id, zc) then
								sendBag(gs)
								fire("Megaphone", gs.player, Format.fill(Winter.More.WORDS.zoneGot, { n = zc }))
							else
								gs.acct.wn.mo.zg -= zc -- 가방이 차서 못 받았다: 이번 주의 한도에서 빼지 않는다(2026-12-01 밤 최종 점검 — 그 전에는 한도만 쓰고 눈꽃은 사라졌다)
								fire("Megaphone", gs.player, Winter.DATA.words.full)
							end
						end
						gs.dirty = true
						if Winter.ready(gs.acct.wn, gs.cid, gs.hero.level) ~= before then
							sendSelf(gs) -- 받을 것이 생겼다(메뉴 · 배너의 노란 점)
						end
					end
				end
				Bond.onKill(gs.hero.bond, kill.kind) -- 모험의 서: 그곳의 몬스터 종류마다 100마리
				if kill.elite then
					Analytics.custom(gs, "FieldElite", 1, key) -- 사냥터 정예를 잡았다(2026-10-18 — 맵마다 얼마나 자주 잡히는지로 30마리 · 10배를 맞춘다)
				end
				-- 튜토리얼(꿈): 수련 인형을 센다 · 잡은 사람 앞에 물약 하나를 반드시 떨어뜨린다(줍기 미션 — design/tutorial.js의 dropItem)
				if Tutorial.isDream(key) and not gs.hero.tut.done then
					tutEvent(gs, "kill")
					local pid = Items.potionFor(1).id
					local g = Items.goods(pid)
					if g then
						local d = roomOf(key):addDrop({ kind = "goods", goods = pid, amount = 1, name = g.name, icon = g.icon }, roomOf(key):onFloor(kill.x + 10, kill.x, kill.y), kill.y, gs.hero.id)
						d.keep = true -- 꿈의 물약은 사라지지 않는다(보통은 120초 — 2026-11-19 새 플레이어 조사: 줍기 미션에서 머뭇거리면 바닥의 물약이 사라지고 판은 그대로 「주워요」였다 · 꿈의 방은 비면 닫힌다)
						fire("DropAdd", gs.player, Room.dropView(d))
					end
				end
				if gain.xp > 0 then -- 스토리 보스는 경험치를 주지 않는다(퀘스트만 센다)
					fire("Gain", gs.player, { xp = gain.xp, ups = gain.ups, level = gain.level })
				end
				if gain.ups > 0 then
					later(gs).quests = true -- 레벨이 되어 저절로 받은 퀘스트(전직 퀘스트)
				end
				if gs ~= cur then
					later(gs).self = true
				end
				grew = grew or gain.ups > 0
			end
		end
		-- 퀘스트 · 일일 의뢰 · 모으는 물건: 잡은 사람 · 같은 맵의 파티원 + 그 몬스터를 한 대라도 친 사람(kill.credit — Room:strike)
		--  사용자 2026-10-21: "몇마리 잡아라 … 내가 한대만 치면 다른사람이 잡아도 잡은걸로 판정이 들어가야해요"
		for _, id in kill.credit or {} do
			local gs = byUser[id]
			if gs then
				if #Quests.onKill(gs.hero.quests, kill.kind, key) > 0 then
					gs.dirty = true
					later(gs).quests = true
				end
				-- 일일 의뢰: 받아 둔 의뢰의 그 맵 · 그 몬스터면 센다
				if Daily.onKill(gs.hero, kill.kind, SCENES.base(key) or key, os.time()) then -- (채널의 방 r1a1#c2도 그 맵의 의뢰로 — 2026-11-12)
					gs.dirty = true
					later(gs).daily = true
				end
				-- 모으는 물건은 사람마다 따로 굴려 그 사람의 것으로 땅에 떨어진다(그 사람에게만 보인다) — 주워야 숫자가 오른다
				for n, q in Quests.drops(gs.hero.quests, kill.kind, key, questRng) do
					local d = roomOf(key):addDrop({ kind = "quest", amount = 1, quest = q.quest, step = q.step, name = q.name, icon = q.icon, goods = q.goods }, roomOf(key):onFloor(kill.x - n * 9, kill.x, kill.y), kill.y, gs.hero.id) -- (그 몬스터가 선 발판 안 — 벽 속 · 허공에 떨어지지 않게 · 2026-11-03)
					fire("DropAdd", gs.player, Room.dropView(d))
				end
			end
		end
		if kill.drop then
			toRoom(key, "DropAdd", Room.dropView(kill.drop))
		end
		for _, d in kill.loot do
			toRoom(key, "DropAdd", Room.dropView(d))
		end
	end
	for gs, w in pend do
		if w.quests then
			fire("Quests", gs.player, Quests.view(gs.hero.quests))
		end
		if w.daily then
			fire("DailyView", gs.player, (Daily.view(gs.hero, os.time())))
		end
		if w.self then
			sendSelf(gs)
		end
	end
	-- 잡았다(경험치 · 달돈 · 퀘스트 · 게이지) = 내 상태 전체. 잡지 않았으면 바뀐 것만(2026-12-08 최적화 — 사용자 "게임이점점 무거워서 플레이시 랙이걸리는데"):
	--  장치의 모습(영혼 · 열기 · 달)이면 Kit, 체력을 되찾았으면(생기 흡수) Hp — 살라맨더는 맞힐 때마다 열기가 올라 전에는 그때마다 약 2.7KB를 보냈다
	if #result.kills > 0 then
		sendSelf(cur)
	else
		if result.kit then
			World.sendKit(cur)
		end
		if result.heal then
			World.sendHp(cur)
		end
	end
	if result.buffs then
		sendBuffs(cur) -- 걸린 버프의 시간이 바뀌었다(꺼지지 않는 불: 폭주 중에 쓰러뜨렸다)
	end
	if grew then
		sendWho(key) -- 레벨이 오른 사람의 이름표
	end
end

-- 같은 맵의 파티원(레벨 차이 20 안쪽 — 나도 든다): 경험치를 나누고, 회복 · 파티 버프가 닿는다. 혼자면 nil
local function matesIn(key: string, hero)
	local here, heroOf = {}, {}
	for _, o in inRoom(key) do
		if o.hero.alive then
			here[o.hero.id], heroOf[o.hero.id] = o.hero, o.hero
		end
	end
	local mates = {}
	for _, mid in Party.mates(book, hero.id, here) do
		table.insert(mates, heroOf[mid])
	end
	return if #mates > 1 then mates else nil
end
World.matesIn = matesIn -- (방의 matesOf — roomOf가 이것보다 위에 있어 World를 거친다)
-- 같은 맵의 파티원 모두(레벨 차이를 보지 않는다 — 나도 든다): 무니의 치유 · 수호령이 닿는 사람(2026-10-24 — sim/party.luau의 Party.near). 혼자면 nil
World.alliesIn = function(key: string, hero)
	local here, heroOf = {}, {}
	for _, o in inRoom(key) do
		if o.hero.alive then
			here[o.hero.id], heroOf[o.hero.id] = o.hero, o.hero
		end
	end
	local list = {}
	for _, mid in Party.near(book, hero.id, here) do
		table.insert(list, heroOf[mid])
	end
	return if #list > 1 then list else nil
end

-- (fallenIn — 같은 맵에 쓰러져 있는 파티원들: 소생이 일으켰다 — 은 뺐다: 2026-11-23 사용자 "무니 소생 삭제하고")

-- 기술: 구간(seg)마다 한 번씩 온다. 첫 구간은 앞 기술이 끝난 뒤에만, 이어지는 구간은 앞 구간 도중이나 끝난 직후에만 받는다.
-- 한 명에게만 거는 버프(무니 「가호」의 달빛 고취 — 2026-11-20 · 공방 combat.js BUFFS의 one = 닿는 거리): 앞쪽에서 가장 가까운 파티원 한 명에게 옮겨 건다(없으면 나에게 남는다).
--  한 번에 한 명 — 앞서 걸어 준 사람의 것은 풀린다. s.oneBuff[버프] = 걸어 준 사람의 세션
-- 만월의 고취(무니 「가호」의 달무리 — 2026-11-21 · 공방 combat.js KIT1.mooni.halo): 달무리가 가득 찬 채 쓴 달빛 고취 — 나와 reach 안의 파티원 모두에게 dur초 동안 데미지 +(버프 halo.buff)
function World.haloCheer(s, n: number?)
	local hero, H = s.hero, COMBAT.kit.mooni.halo
	if not H then
		return
	end
	-- 쓴 버블의 수(n — 2026-11-23): 데미지 + = dmg[n](버프의 세기 = 3버블의 값에 대한 비율) · 지속 = dur[n]
	local k = math.clamp(n or H.need, 1, H.need)
	local pow, life = H.dmg[k] / H.dmg[H.need], H.dur[k]
	local function give(h)
		Buffs.give(h, H.buff, pow, hero.x, hero.y, hero.id) -- (by = 건 사람 — 나 자신이면 Buffs.give가 비운다 · 길드 보스의 방은 남의 것을 걷는다)
		h.buffs[H.buff].t, h.buffs[H.buff].dur = life, life
	end
	give(hero)
	local here, sessionOf = {}, {}
	for _, o in inRoom(s.scene) do
		if o.hero.alive then
			here[o.hero.id], sessionOf[o.hero.id] = o.hero, o
		end
	end
	for _, mid in Party.near(book, hero.id, here) do
		local o = sessionOf[mid]
		if o and o ~= s and math.abs(o.hero.x - hero.x) <= H.reach and math.abs(o.hero.y - hero.y) <= 120 then
			give(o.hero)
			sendSelf(o)
			sendBuffs(o)
		end
	end
end
function World.buffOne(s, id: string, pow: number, reach: number)
	local hero = s.hero
	s.oneBuff = s.oneBuff or {}
	local was = s.oneBuff[id]
	if was and was ~= s and was.hero and was.hero.buffs and was.hero.buffs[id] and sessions[was.player] == was then
		was.hero.buffs[id] = nil
		sendSelf(was)
		sendBuffs(was)
	end
	s.oneBuff[id] = nil
	local here, sessionOf = {}, {}
	for _, o in inRoom(s.scene) do
		if o.hero.alive then
			here[o.hero.id], sessionOf[o.hero.id] = o.hero, o
		end
	end
	local best, bd = nil, math.huge
	local dir = if hero.dir and hero.dir < 0 then -1 else 1
	for _, mid in Party.near(book, hero.id, here) do
		local o = sessionOf[mid]
		if o and o ~= s then
			local dx = (o.hero.x - hero.x) * dir
			if dx >= -24 and dx <= reach and math.abs(o.hero.y - hero.y) <= 60 and math.abs(dx) < bd then
				best, bd = o, math.abs(dx)
			end
		end
	end
	if best then
		hero.buffs[id] = nil -- 나에게 걸린 것을 그 사람에게 옮긴다
		Buffs.give(best.hero, id, pow, hero.x, hero.y, hero.id)
		s.oneBuff[id] = best
		sendSelf(best)
		sendBuffs(best)
	end
end

local function onSkill(player, id: string, seg: number, x: number, y: number, dir: number, hot: boolean?) -- hot = 화면이 그 판을 살라맨더의 강화판으로 그렸는가(2026-11-04 — sim/kit.luau Kit.empower)
	local s = sessions[player]
	if s and s.hero then
		-- 기술을 쓴다 = 화면이 열렸다(옮긴 뒤의 긴 보호를 끝낸다). 단 서버가 옮긴 지 LOAD_STALE초 안이고 새 맵의 자리 보고가 아직 없으면 옮겨지기 전에 떠난 기술일 수 있다 —
		--  그것으로 긴 보호(LOAD_GUARD)를 끝내지 않는다(2026-11-19 검토: 토벌의 다음 방으로 다 같이 옮겨질 때 치고 있던 사람은 막이 걷히기도 전에 보호가 2.5초로 줄어 맞았다)
		if not (s.loading and World.now - s.loading < LOAD_STALE) then
			arrived(s)
		end
		if s.riding then
			s.riding = false -- 기술을 쓰면 탈것에서 내린다(design/ride.js — 화면은 먼저 내린다)
			sendWho(s.scene)
		end
		if seg == nil or seg == 1 then
			require(script.Parent.macroGuard).onSkill(s, id) -- 매크로 확인: 같은 스킬을 다시 누른 간격(2026-10-23)
		end
		-- 매크로 확인 문제가 떠 있는 동안은 스킬을 받지 않는다(2026-10-24 사용자 "매크로 완전히 파훼할수있어야해" — 전에는 문제가 떠 있어도 매크로가 계속 쳤다)
		if s.hero.inCheck then
			return
		end
		if (s.hero.iced or 0) > 0 then
			return -- 얼음 감옥에 갇힌 동안은 기술을 받지 않는다(얼어붙은 검은 발톱 — sim/frostgim.luau · 2026-12-03 · 화면도 막는다)
		end
		s.hero.inCine = false -- 기술을 쓴다 = 장면을 보는 중이 아니다(장면 동안 맞지 않는 것을 싸움에 쓰지 못하게 — 2026-10-18 검토)
	end
	-- 온오프 사출기: 누르면 켜고 끈다(쓰는 동작이 없다 — 켜 두면 주력기가 맞을 때 저절로 나간다. sim/kit.luau)
	if s and s.hero and s.hero.alive and Kit.isToggle(s.hero, id) then
		Kit.toggle(s.hero)
		sendSelf(s)
		return
	end
	if s and s.hero and not Kit.faceOk(s.hero, id) then
		return -- 무니의 두 얼굴(2026-11-20 — sim/kit.luau): 「가호」의 얼굴(<이름표>_g)은 「가호」에서만 · 얼굴이 있는 스킬은 「검」에서만 쓴다
	end
	-- 버프(갱신 · 파티 · 생존 · 극딜 · 공용): 누르면 바로 걸린다(쓰는 동작이 없다 — 다른 동작 중에도 걸린다). 파티 버프는 가까운 파티원에게도 걸린다
	if s and s.hero and s.hero.alive and Buffs.instant(id) then
		local hero = s.hero
		local pow = Buffs.cast(hero, id, World.now)
		if pow then
			-- 버프와 함께 놓이는 것(작은 태양)
			if COMBAT.placed[id] then
				hero.dir = dir
				local result = { hits = {}, kills = {} }
				roomOf(s.scene):place(hero, id, pow, result)
				applyResult(s, s.scene, result)
			end
			skillPlace(s, x, y)
			local fxd = Buffs.data[id].fx
			local reach = fxd.party
			if fxd.graceParty and not Kit.grace(hero) then
				reach = nil -- 무니의 달의 숨결 · 달의 축복(2026-11-20): 「검」에서는 나에게만 · 「가호」에서 파티에게
			end
			if fxd.one then
				-- 「앞쪽」 = 누른 때의 방향(2026-11-29 — 그 전에는 서버가 마지막으로 안 방향이라, 돌아서자마자 누르면(시퀀스도) 앞의 파티원 대신 나 · 뒤의 사람에게 걸렸다: 시험 215 ②)
				if dir == 1 or dir == -1 then
					hero.dir = dir
				end
				World.buffOne(s, id, pow, fxd.one) -- 한 명에게만 거는 버프(달빛 고취)
			end
			local bubbles = Kit.haloSpend(hero, id) -- (쓴 버블의 수 — 2026-11-23)
			if bubbles > 0 then
				World.haloCheer(s, bubbles) -- 만월의 고취(무니의 달무리 — 2026-11-21): 가까운 파티원 모두 잠시 데미지 +
			end
			-- 달 수정(무니 — 2026-11-23): 수정에서도 나가는 버프(만월의 기도)는 수정의 둘레(같은 거리)에 있는 파티원에게도 걸린다(sim/room.luau Room:echoSpot)
			local spot = if reach and reach < 9999 then roomOf(s.scene):echoSpot(hero, id) else nil
			if reach then
				-- Party.mates는 [번호] = 캐릭터(level을 본다)를 받는다 — 세션을 넘기면 level이 없어 오류가 났다(2026-10-18 검토: 파티원에게 버프가 가지 않았다)
				local here, sessionOf = {}, {}
				for _, o in inRoom(s.scene) do
					if o.hero.alive then
						here[o.hero.id], sessionOf[o.hero.id] = o.hero, o
					end
				end
				for _, mid in Party.near(book, hero.id, here) do -- 같은 맵의 파티원 모두(레벨 차이를 보지 않는다 — 2026-10-24: 전에는 경험치 나누기의 목록이라 20레벨 넘게 차이 나면 받지 못했다)
					local o = sessionOf[mid]
					-- reach 9999 = 같은 맵의 파티원 모두(높이도 보지 않는다 — 2026-10-23: 120도트 위 · 아래 층의 파티원은 「같은 맵 모두」인데도 받지 못했다)
					if o and o ~= s and (reach >= 9999 or (math.abs(o.hero.x - hero.x) <= reach and math.abs(o.hero.y - hero.y) <= math.min(reach, 120)) or (spot and math.abs(o.hero.x - spot.x) <= reach and math.abs(o.hero.y - spot.y) <= math.min(reach, 120))) then
						Buffs.give(o.hero, id, pow, hero.x, hero.y, hero.id) -- (by = 건 사람 — 길드 보스의 방은 남이 건 버프를 걷는다 · 2026-12-08)
						sendSelf(o)
						sendBuffs(o)
					end
				end
			end
			-- 방의 다른 사람들에게: 이 사람이 버프를 건다(걸리는 순간의 이펙트)
			for _, other in inRoom(s.scene) do
				if other ~= s then
					fire("Act", other.player, hero.id, id, 1, hero.x, hero.y, dir, 0)
				end
			end
			sendSelf(s)
			sendBuffs(s)
		end
		return
	end
	-- 설치 · 소환 가운데 누르면 바로 놓이는 것(화로 · 망령 · 수호령): 쓰는 동작이 없다. 다시 쓰기 · 태우는 영혼을 본다
	local placed = COMBAT.placed[id]
	if s and s.hero and s.hero.alive and placed and placed.cast == "instant" then
		local hero = s.hero
		if placed.who ~= hero.class or (hero.skills[id] or 0) < 1 or (hero.cds[id] or 0) > World.now or (placed.cost and hero.kit.souls < placed.cost) then
			return
		end
		if placed.cost then
			hero.kit.souls -= placed.cost
		end
		if placed.cd > 0 then
			hero.cds[id] = World.now + placed.cd
		end
		skillPlace(s, x, y)
		hero.dir = dir
		local result = { hits = {}, kills = {} }
		roomOf(s.scene):place(hero, id, Hero.skillScale(hero.skills[id], placed.max), result)
		for _, other in inRoom(s.scene) do
			if other ~= s then
				fire("Act", other.player, hero.id, id, 1, hero.x, hero.y, dir, 0)
			end
		end
		applyResult(s, s.scene, result)
		sendSelf(s)
		if placed.atk then
			World.sendSums(s) -- 리퍼의 소환수(2026-12-01)
		end
		return
	end
	-- 2~4차의 쓰는 스킬(사냥기 · 보스기 · 공격기 · 큰 기술 · 바인드 · 회복): 직업 묶음의 그 스킬을 방이 돌린다(sim/caster.luau).
	--  구간마다 온다 — 누르고 있는 구간을 뗀 때 · 이어 누른 때 · 땅에 닿은 때는 화면만 안다. 방은 그 구간이 너무 이르지 않은지만 본다
	local castDef = COMBAT.cast[id]
	if s and s.hero and s.hero.alive and castDef then
		local hero = s.hero
		if castDef.who ~= hero.class or Hero.skillLevel(hero, id) < 1 or typeof(seg) ~= "number" then
			return
		end
		local now = World.now
		local cutPart = nil -- 잇기로 받은 1차 기술의 지금 구간(World.cutReady)
		if seg == 1 then
			if (hero.cds[id] or 0) > now + 0.1 then
				return -- (다시 쓰기: 0.1초 앞까지는 받는다 — 화면은 누른 때부터 세어 네트워크가 흔들리면 조금 일찍 온다 · 받으면 다음 다시 쓰기는 원래 끝난 때부터 센다(아래) — 2026-12-03 점검)
			end
			-- 각성기(2026-11-14 — sim/awaken.luau): 보스와의 싸움에서는 그 싸움에 한 번 · Lv.150부터
			if castDef.type == "awaken" and (not require(lune.sim.awaken).can(roomOf(s.scene), hero) or hero.level < require(lune.sim.awaken).LV) then
				return
			end
			-- 아직 열지 않은 각성기(2026-11-16 — 공방 jobs.js AWAKEN.open = false): 관리자만 쓴다(배운 기록이 있어도 받지 않는다)
			if castDef.type == "awaken" and not require(lune.sim.awaken).OPEN and not Admin.is(s.player) then
				return
			end
			if s.skill and now < s.skill.free - 0.1 - World.lag(s.skill, hero) and not (require(lune.kitset).skill(id) or {}).anytime then -- (World.lag: 서버의 때가 화면보다 늦은 몫 — 2026-12-03)
				-- 잇기(살라맨더의 연환 — 2026-11-30): 1차 기술의 타가 모두 나간 뒤(out)면 거두는 동작을 건너뛰고 받는다
				local ready, part = World.cutReady(s.skill, now, hero)
				if not (Kit.chainPair(hero, s.skill.id, id) and ready) then
					return -- 1차의 기술을 쓰는 중이다(다른 동작 중에도 쓰는 것 — 리븐의 섬영 — 은 받는다: 2026-10-31)
				end
				cutPart = part
			end
		end
		local was = hero.dir
		hero.dir = dir
		local key = s.scene
		-- 쓴 자리: 서버가 아는 자리와 크게 다르지 않으면 화면이 말한 자리를 받아 적는다(이동 몫 안에서) — 받아 주지 않는 기술이면 되돌린다(2026-10-18 검토)
		local ox, oy, ob = hero.x, hero.y, s.moveBudget
		skillPlace(s, x, y)
		local ok, lv, enh = roomOf(key).caster:begin(hero, id, seg, matesIn(key, hero), { hot = if typeof(hot) == "boolean" then hot else nil, claim = if typeof(hot) == "number" then hot else nil }) -- claim = 화면이 센 모은 단계(2026-11-11 밤 — Kit.chargeClaim)
		if not ok then
			hero.dir = was
			hero.x, hero.y, s.moveBudget = ox, oy, ob
			return
		end
		if seg == 1 and s.skill and s.skill.free > now then
			if cutPart then
				World.cutRest(s.skill, cutPart) -- (잇기로 받았다: 그 1차 기술의 뒤 구간 — 화면이 그리지 않는 것 — 의 타를 버린다)
			end
			s.skill.free = now -- (잇기로 받았다: 1차 기술은 여기서 끝난 것으로 적는다)
		end
		-- 이 스킬이 몸을 옮긴다(순간이동 · 돌진) — 잠깐은 멀리 간 자리 보고도 받는다(onMove). 몸을 옮기는 스킬만이다(2026-10-18 검토 — Caster.MOVERS:
		--  서버가 그 스킬을 돌리며 g.move · g.teleport를 부른 적이 있는 것. 처음 쓰는 때는 그 순간에 hero.warpMark가 선다)
		if Caster.MOVERS[id] then
			hero.warpAt = now
		end
		if seg == 1 and castDef.type == "awaken" then
			require(lune.sim.awaken).used(roomOf(key), hero, id, now) -- 각성기: 무적(guard초) · 다시 쓰기 60초 · 보스와의 싸움이면 그 싸움 동안 잠근다(2026-11-14)
			sendSelf(s)
		elseif seg == 1 and castDef.cd > 0 and not Kit.noCd(hero, castDef.type) then -- (사신 각성: 리퍼가 사신으로 변해 있는 동안 사냥기 · 공격기의 다시 쓰기가 없다 — 2026-10-31 · 어디서나 2026-11-10)
			hero.cds[id] = math.max(now, hero.cds[id] or 0) + castDef.cd -- (일찍 받았으면 원래 끝난 때부터 — 위 0.1초)
		end
		for _, other in inRoom(key) do
			if other ~= s then
				fire("Act", other.player, hero.id, id, seg, hero.x, hero.y, dir, lv or 0, enh == true, Kit.mode(hero)) -- (끝 = 사출기의 모습 — 무니의 모드, 2026-11-19) -- (enh = 강화판 — 그 사람들의 화면도 강화판을 그린다)
			end
		end
		if enh then
			sendSelf(s) -- 열기를 모두 썼다(퀵슬롯의 빛이 꺼진다)
		end
		return
	end
	local def = COMBAT.skills[id]
	if not s or not def or not s.hero or not s.hero.alive or def.who ~= s.hero.class or Hero.skillLevel(s.hero, id) < 1 then
		return
	end
	local cutKit = false -- 잇기(살라맨더의 연환 — 2026-11-30): 2~4차 기술의 타가 모두 나간 뒤면 그 거두기를 건너뛰고 이 1차 기술을 받는다(아래에서 그 기술을 닫는다)
	if roomOf(s.scene).caster:busy(s.hero) then
		cutKit = seg == 1 and roomOf(s.scene).caster:canCut(s.hero, id)
		if not cutKit then
			return -- 2~4차의 스킬을 쓰는 중이다(뒤 구간도 — 2026-10-18 검토: 전에는 첫 구간만 보아 겹쳐 쓸 수 있었다)
		end
	end
	local haste = Buffs.haste(s.hero) -- 공격 속도 버프: 동작과 타격이 그만큼 빨라진다(이동기는 그대로)
	if def.type == "move" then
		haste = 1
	end
	local segDef = def.segs[seg]
	if not segDef or seg ~= math.floor(seg) then
		return
	end
	local now = World.now
	local last = s.skill
	local prev = def.segs[seg - 1]
	local charged = nil -- 힘을 모아 쳤으면 { mul 피해의 배수, reach 더 닿는 거리, level 단계 }
	-- 이 구간이 시작한 때로 적는 시각: 조금 일찍 온 요청(네트워크의 흔들림)은 받되, 시각은 앞 동작이 끝난 때로 적는다 —
	--  일찍 받은 만큼이 쌓여 기술이 빨라지지 않게(2026-10-18 검토: 1차 연속기를 앞당겨 보내 1.7배쯤 빨랐다)
	local start = now
	if seg == 1 then
		-- 앞 기술이 아직 안 끝났다(0.35초 앞까지는 받는다 — 시각은 앞 기술이 끝난 때로 적으니 빨라지지 않는다. 2026-11-03 액시온 제보: 끝까지 모아 친 뒤 키를 누른 채 이어 쓰면
		--  다음 판의 알림이 네트워크가 흔들려 0.1초 넘게 빨리 닿을 때 그 판을 통째로 버려, 화면은 모아 친 그림을 그렸지만 피해가 없었다 — 전에는 0.1초)
		-- 잇기(살라맨더의 연환 — 2026-11-30): 앞 1차 기술의 타가 모두 나간 뒤(out)면 거두는 동작을 건너뛴다 — 시각도 지금으로 적는다
		local ready, part = false, nil
		if last ~= nil and last.free > now then
			ready, part = World.cutReady(last, now, s.hero)
		end
		local cut = last ~= nil and last.free > now and Kit.chainPair(s.hero, last.id, id) and ready
		if cut and part then
			World.cutRest(last, part) -- (그 1차 기술의 뒤 구간의 타를 버린다 — 화면은 그 구간을 그리지 않는다)
		end
		if last and now < last.free - 0.35 and not cut then
			return
		end
		if last and last.free > now and not cut then
			start = last.free
		end
		if def.cd > 0 and s.cds and s.cds[id] and now < s.cds[id] - 0.1 then
			return -- (0.1초 앞까지는 받는다 — 위 2~4차와 같이 · 2026-12-03)
		end
		if cutKit then
			roomOf(s.scene).caster:cut(s.hero) -- 쓰던 2~4차 기술을 닫는다(아직 안 터진 장은 마저 터진다)
		end
	elseif segDef.next or prev.charge then
		-- 한 번 더 눌러 잇는 구간(next) · 힘을 모으는 구간(charge)의 다음 구간: 바로 앞 구간이어야 한다.
		--  next = 앞 구간이 반쯤 지난 뒤부터 끝난 직후까지 / charge의 다음 = 앞 구간이 끝난 뒤부터, 끝까지 모으는 시간이 지난 직후까지(키를 뗄 때 온다)
		if not (last and last.id == id and last.seg == seg - 1) then
			return
		end
		local elapsed = now - last.at
		local hold = if prev.charge then Kit.chargeTime(s.hero, id) else 0
		local prevTime = prev.time / haste
		-- 화면은 앞 구간이 끝난 뒤에 다음 구간을 보낸다(boot) — 끝나기 0.15초 전부터 받는다(전에는 next를 앞 구간의 40%부터 받아 연속기를 앞당길 수 있었다)
		local from = prevTime - 0.15 - (last.lead or 0) -- (앞 구간이 줄을 서서 그 시각(last.at)이 화면보다 늦게 적혔으면 그만큼 더 — World.lag · 2026-12-03 점검: 그 전에는 모으기의 다음 구간(피해가 모두 든 구간)이 버려졌다)
		-- 끝까지 모으는 시간 뒤 1.0초까지 받는다(전에는 0.4 — 화면의 「전투 호흡」 몫이 한 박자 낡았거나 네트워크가 흔들리면 그보다 늦게 와 버려졌다 · 2026-11-03 · 모은 단계는 끝까지를 넘지 않는다)
		if elapsed < from or elapsed > prevTime + hold + 1.0 then
			return
		end
		start = math.max(now, last.at + prevTime)
		if prev.charge then
			-- 모은 단계는 서버가 흐른 시간으로 셈한다(화면이 말한 단계를 믿지 않는다). 만월 동안에는 모으지 않아도 끝까지 모은 것으로 친다
			local held = if Buffs.full(s.hero) then hold else math.min(elapsed - prevTime, hold)
			-- 넘치는 힘(액시온 4차): 끝까지 모은 강타를 맞힌 직후(3초)의 강타는 2단계에서 모으기 시작한다 — 톡 치면 2단계, 두 단계만 더 모으면 끝까지(한 번 쓰면 사라진다).
			--  2026-10-28 사용자 "넘치는힘 패시브가 적용되는게 맞아?": 전에는 「적어도 2단계」였다 — 누르고 있으면 0단계부터 다시 세어 아무 이득이 없었다(끝까지 모으면 저절로 나가는 액시온은 늘 누르고 있다)
			local surge = Passives.get(s.hero, "surge")
			local surged = surge ~= nil and hold > 0 and not Buffs.full(s.hero) and s.hero.pass.surge > roomOf(s.scene).time
			local level, mul, reach = Kit.charge(s.hero, id, held, if surged then surge.surgeFrom else nil)
			-- 화면이 센 단계(여섯째 값이 숫자 — 모으기 다음 구간)와 맞춘다: 흔들림 안이면 화면의 단계로(보이는 범위 = 맞는 범위 — sim/kit.luau Kit.chargeClaim · 2026-11-11 밤)
			if not Buffs.full(s.hero) and typeof(hot) == "number" then
				local levelsN = Kit.chargeLevels(s.hero)
				local fixed = Kit.chargeClaim(level, hot, held, if levelsN > 0 then hold / levelsN else 0, if surged then surge.surgeFrom else 0, levelsN)
				if fixed ~= level then
					level = fixed
					mul, reach = Kit.chargeAt(s.hero, level, id)
				end
			end
			if surged then
				s.hero.pass.surge = -1e9
			end
			if level > 0 then
				charged = { mul = mul, reach = reach, level = level, surged = surged } -- surged = 모으지 않고 얻은 단계(이 타로는 넘치는 힘이 다시 켜지지 않는다)
			end
		end
	else
		return -- 저절로 이어지는 구간은 서버가 잇는다(화면이 보낼 일이 없다)
	end
	local hero = s.hero
	-- 살라맨더의 강화판(2026-11-04 — 열기가 가득 찬 채 쓴 1차의 사냥기 · 보스기): 열기를 모두 쓰고 그 판의 모든 타가 그 배수만큼 세다(sim/kit.luau Kit.empower — 그 판의 타는 열기를 채우지 않는다)
	--  강화판의 범위(design/combat.js의 core.enh.first — 화염 광선: 앞으로 182 더 · 위로 3배). charged는 그 판에 하나다(살라맨더의 열기는 한 판에 한 번 오른다 — room.luau kitAfter의 cast)
	local enh = if seg == 1 then Kit.empower(hero, def.type, if typeof(hot) == "boolean" then hot else nil, id) else nil
	if enh then
		local far = COMBAT.kit.salamander.core.enh.first[id]
		charged = { mul = enh, reach = if far then far.reach else 0, tall = if far then far.up else 1, level = 0, enh = true }
		sendSelf(s)
	end
	charged = charged or { mul = 1, reach = 0, level = 0 }
	-- 깊은 호흡(액시온 — 2026-12-03): 모으는 구간이 열리면 그동안(방의 시각)을 적고, 그 다음 구간(내리치기)에서 덜 받은 피해만큼 세진다(Passives.breathTake)
	if prev and prev.charge then
		local bm = Passives.breathTake(s.hero)
		if bm > 1 then
			charged = table.clone(charged)
			charged.mul *= bm
		end
	elseif s.hero.pass then
		s.hero.pass.breathTill, s.hero.pass.breathSaved = nil, nil -- (다른 기술을 썼다 — 모으던 것은 끝났다)
	end
	-- 쓴 자리: 서버가 아는 자리와 크게 다르지 않으면 클라이언트가 말한 자리를 받아 적는다(판정은 맞는 순간의 자리로 한다 · 이동 몫 안에서)
	skillPlace(s, x, y)
	hero.dir = dir
	-- 저절로 이어지는 뒤 구간은 한꺼번에 받는다 — 한 번 더 눌러 잇는 구간(next) · 힘을 모으는 구간(charge)의 다음 구간 앞에서 끊는다(그것들은 따로 온다)
	local free = start + segDef.time / haste
	local startAt = (start - now) * haste -- 늦은 판정의 때(아래 pending — 동작의 시간으로 적고 haste로 나눈다)도 그 시각부터
	local segs = { seg }
	for i = seg + 1, #def.segs do
		if def.segs[i].next or def.segs[i - 1].charge then
			break
		end
		table.insert(segs, i)
		free += def.segs[i].time / haste
	end
	s.skill = { id = id, seg = segs[#segs], at = start, free = free, out = start, parts = {}, lead = start - now, haste = haste } -- lead · haste = World.lag(2026-12-03) -- out = 이 구간들의 마지막 타가 나가는 때(아래에서 적는다 — 살라맨더의 잇기가 본다) · parts[구간] = { from 시작 · out 그 구간의 마지막 타 }(World.cutReady)
	hero.actUntil = roomOf(s.scene).time + (free - now) -- 기술의 동작을 하는 동안(굳센 자세: 그동안은 받는 피해가 더 준다)
	if segDef.charge and hero.pass then
		hero.pass.breathTill = roomOf(s.scene).time + (free - now) + Kit.chargeTime(hero, id) + 1.0 -- 깊은 호흡: 모으는 동안(서버가 다음 구간을 받는 끝까지 — 위 charge의 다음 구간)
	end
	if def.cd > 0 then
		s.cds = s.cds or {}
		s.cds[id] = math.max(now, s.cds[id] or 0) + def.cd -- (일찍 받았으면 원래 끝난 때부터 — 위 0.1초 · 2026-12-03)
	end
	local key = s.scene
	-- 방의 다른 사람들에게: 이 사람이 이 기술의 이 구간을 쓴다(그 사람들의 화면에서 동작이 나온다)
	for _, other in inRoom(key) do
		if other ~= s then
			fire("Act", other.player, hero.id, id, seg, hero.x, hero.y, dir, if charged then charged.level else 0, enh ~= nil, Kit.mode(hero))
		end
	end
	-- 쓰는 동작이 있는 설치(연막탄 · 수정 심기 · 저승문): 그 동작의 그 장에서 놓인다(연막탄은 그 자리에 버프가 걸린다)
	if seg == 1 and placed and placed.cast == "seg" then
		table.insert(pending, {
			at = start + placed.at / haste,
			fn = function()
				local cur = sessions[player]
				if not cur or cur.scene ~= key or cur.hero ~= hero or not hero.alive then
					return -- 나갔다 · 맵을 옮겼다 · 다른 캐릭터로 다시 들어왔다(2026-10-18 검토 — 옛 캐릭터의 스킬이 새 캐릭터로 맞지 않게)
				end
				local pow = Hero.skillScale(cur.hero.skills[id] or 0, placed.max)
				local result = { hits = {}, kills = {} }
				if placed.buff and Buffs.is(id) then
					Buffs.give(cur.hero, id, pow, cur.hero.x, cur.hero.y)
					sendBuffs(cur)
				end
				roomOf(key):place(cur.hero, id, pow, result)
				applyResult(cur, key, result)
				sendSelf(cur)
			end,
		})
	end
	-- 충격파(액시온 2차 — 2026-10-28 리마스터: 한 번 더 치지 않는다 · 사용자 "딜도 단일타수로 빵 뜨고"): 끝까지 모아 친 대지 강타는 그 타가 세지고(shock),
	--  양옆의 가시가 땅을 따라 wide도트까지 닿으며, 맞은 보통 적을 stun초 넘어뜨린다(설계 PASSIVE.ax_shock)
	local hits = def.hits
	local shock, shockS = Passives.get(hero, "shock")
	if shock and id == "ax_slam" and charged and charged.level >= Kit.chargeLevels(hero) then
		hits = {}
		for i, hit in def.hits do
			local h = table.clone(hit)
			h.mul = hit.mul * (1 + shock.shock * shockS)
			h.stun = shock.stun
			if hit.except then
				h.box = { -shock.wide, shock.wide, hit.box[3], hit.box[4] }
			end
			hits[i] = h
		end
	end
	local castTok = s.skill
	for _, index in segs do
		local part = { from = now + startAt / haste, out = nil }
		part.cutAt = World.segCutAt(id, index, part.from, haste)
		castTok.parts[index] = part
		for _, hit in hits do
			if hit.seg == index then
				s.skill.out = math.max(s.skill.out, now + (startAt + hit.at) / haste)
				part.out = math.max(part.out or 0, now + (startAt + hit.at) / haste)
				table.insert(pending, {
					cast = castTok, -- (잇기로 끊기면 World.cutRest가 뒤 구간의 것을 버린다)
					seg = index,
					at = now + (startAt + hit.at) / haste,
					fn = function()
						local cur = sessions[player]
						if not cur or cur.scene ~= key or cur.hero ~= hero or not hero.alive then
							return -- 나갔다 · 맵을 옮겼다 · 다른 캐릭터로 다시 들어왔다(2026-10-18 검토)
						end
						-- 맞는 순간의 자리에서 판정한다(걸으면서 쓰는 기술이 있다). 세기는 스킬 레벨을 따른다
						-- 같은 맵의 파티원(레벨 차이 20 안쪽)과 경험치를 나눈다
						local here, heroOf = {}, {}
						for _, o in inRoom(key) do
							if o.hero.alive then
								here[o.hero.id], heroOf[o.hero.id] = o.hero, o.hero
							end
						end
						local mates = {}
						for _, mid in Party.mates(book, cur.hero.id, here) do
							table.insert(mates, heroOf[mid])
						end
						local result = roomOf(key):skillHit(cur.hero, hit, cur.hero.x, cur.hero.y, dir, Hero.scale(cur.hero, id), if #mates > 1 then mates else nil, COMBAT.skills[id].type, id, charged)
						applyResult(cur, key, result)
					end,
				})
			end
		end
		startAt += def.segs[index].time
	end
end

-- 하나를 줍는다(Z 키 · 펫이 같이 쓴다 — reach = 펫이 줍는 거리) → 주운 것 / nil · 까닭
local function pickupDrop(s, dropId: number, reach: number?)
	local player = s.player
	local drop, why = roomOf(s.scene):pickup(s.hero, dropId, reach)
	if drop then
		toRoom(s.scene, "DropGone", drop.id, player.UserId, drop.amount, drop.paid) -- paid = 함께 받은 사람들(보상의 방의 달가루 · 달돈 덩이 — 2026-10-28)
		for _, id in drop.paid or {} do
			local ps = byUser[id]
			if ps and ps ~= s then
				ps.dirty = true
				sendSelf(ps)
				sendBag(ps)
			end
		end
		-- 보상의 방의 소비 아이템 덩이(2026-10-28): 가방이 가득 차 다 받지 못한 사람에게 알린다
		for id, k in drop.short or {} do
			local ps = byUser[id]
			if ps then
				fire("WeekPay", ps.player, { short = { item = drop.goods, n = k } })
			end
		end
		tutEvent(s, "pickup") -- 튜토리얼(꿈): 주웠다
		if drop.kind == "money" then
			sendSelf(s)
		else
			sendBag(s) -- 장비 · 달가루 · 퀘스트의 물건(가방의 기타 탭에 들어갔다 — 퀘스트의 숫자는 sendBag이 맞춘다)
		end
	elseif why == Bag.FULL and not reach then
		fire("ItemDone", player, { action = "pickup", ok = false, why = why })
	end
	return drop, why
end
local function onPickup(player, dropId: number)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	require(script.Parent.macroGuard).onAct(s, "pick") -- 매크로 행동 로그(2026-11-09)
	pickupDrop(s, dropId)
end
-- 펫이 줍는다(2026-10-20 — 사용자 10-06 「자동으로 줍는 펫은 유료」 · 10-20 「줍기는 펫의 기능」 · 「좀멀리서 쫓아오는 느낌이야 아이템주우면서」):
--  화면의 펫이 떨어진 것까지 달려가 닿으면 PetPick(번호)이 온다(client/lune/rideView.luau). 받는 것: 펫을 꺼내 두었고 · 살아 있고 · 펫이 하나 주운 지 every초가 지났고 ·
--  그것이 영웅에게서 reach + slack점 안(펫이 달려가는 동안 영웅이 움직인 만큼) — 주인 · 가방은 Z 키로 줍는 것과 같다(Room:pickup)
local PETRULE = Cash.RIDE.pet
--  slot = 꺼내 둔 펫의 차례(1 ~ Cash.PET_MAX — 2026-10-30 펫 셋: 펫마다 따로 간격을 센다 · 그 펫의 종류로 빨아들이기를 정한다 · 없으면 1)
local function onPetPick(player, dropId: number, slot: any)
	local s = sessions[player]
	if not (s and s.hero and s.hero.alive and s.acct and s.acct.bm.petOut) or s.guest then
		return
	end
	local k = if typeof(slot) == "number" and slot == math.floor(slot) and slot >= 1 and slot <= Cash.PET_MAX then slot else 1
	local petId = Cash.petsOut(s.acct.bm)[k]
	if not petId then
		return
	end
	s.petT = if typeof(s.petT) == "table" then s.petT else {}
	if (s.petT[k] or 0) > World.now then
		return
	end
	local q = Cash.PET[petId]
	local suck = q and (not q.free or q.vac == true) and (q.suck or PETRULE.suck) -- (vac = 팔지 않는 펫이지만 빨아들인다: 겨울 패스 프리미엄의 펫 — 2026-11-30) -- 로벅스 펫 · 상자 펫은 빨아들인다(2026-10-22) · 드문 상자 펫은 제 것(맵 전체 — 2026-11-07 ride.js의 suck)
	local every = if suck then suck.every else PETRULE.every
	s.petT[k] = World.now + every * 0.8 -- 화면이 every초마다 보낸다(조금 일찍 와도 받는다 — 프레임의 어긋남)
	pickupDrop(s, dropId, if suck and suck.reach then suck.reach else PETRULE.reach + PETRULE.slack) -- 로벅스 펫은 더 먼 것까지(10-22 「범위 더크게」)
end

-- 그 주민 앞에 서 있는가(상점 · 강화 · 창고는 주민 앞에서만)
local NPC_REACH = 64
local function nearNpc(s, kind: string): boolean
	for _, n in SCENES.scenes[s.scene].npcs or {} do
		if Items.data.NPCDO[n.id] == kind and Bond.opened(s.hero.bond, n.id) and math.abs(n.x - s.hero.x) <= NPC_REACH and math.abs(n.y - s.hero.y) <= 40 then -- 만나면 열리는 사람은 인사를 나눈 뒤(2026-10-16)
			return true
		end
	end
	return false
end

-- 물건을 다룬다. 까닭 없이 안 되는 일은 없다 — 안 되면 까닭을 돌려보낸다
local OPEN = Items.data.OPEN
local itemRng = Random.new(seed + 77)
local function onItem(player, action: string, a: any, b: any, c: any, d: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	-- 받지 않을 때도 가방을 다시 보낸다(2026-12-03 점검: 가방 · 창고 창은 칸 옮기기를 화면에서 먼저 하고 서버를 기다리지 않는다 —
	--  쓰러진 채 정리하면 화면만 바뀌고 서버는 옛 차례라, 그 뒤의 「판매」 · 「버리기」 · 「잠금」이 칸 번호로 다른 물건에 닿았다)
	if not s.hero.alive then
		fire("ItemDone", player, { action = action, ok = false, why = "쓰러진 채로는 할 수 없다" })
		sendBag(s)
		return
	end
	if World.lunaHeld(s) then -- 보관함을 저장하는 사이(루나 구매 · 선물 · 꺼내기)에는 아이템의 일을 받지 않는다(2026-11-19 검토 ④ — 잠깐이다 · 까닭을 알린다)
		fire("ItemDone", player, { action = action, ok = false, why = "앞의 구매를 처리하는 중이다" })
		sendBag(s)
		return
	end
	local h = s.hero
	local ok, why, result = nil, nil, nil
	-- 파는 사람 앞: 잡화 상인 · 열린 기간 이벤트의 상인(할로윈의 호박 마녀 할로 — 2026-10-31 사용자 "할로의 상점 ui 에서 아이템 판매가 안되는 문제가 있어":
	--  할로 곁에서 연 상점 창도 가방에 「판매」가 뜨는데 서버는 잡화 상인 곁만 받아 「파는 사람 앞이 아니다」였다)
	local function nearSeller(): boolean
		if nearNpc(s, "shop") then
			return true
		end
		for _, e in require(lune.sim.event).active() do
			for _, n in SCENES.scenes[s.scene].npcs or {} do
				if n.id == e.npc and math.abs(n.x - h.x) <= NPC_REACH and math.abs(n.y - h.y) <= 40 then
					return true
				end
			end
		end
		return false
	end
	if action == "equip" then
		ok, why = Bag.equip(h, a)
	elseif action == "unequip" then
		ok, why = Bag.unequip(h, a)
	elseif action == "reroll" then
		-- 윤슬 조각(2026-11-07 — 장비 추가 옵션을 다시 굴린다): a = 장비 번호(가방 · 장비 칸) · 어디서나.
		--  큐브 창(2026-11-10 사용자 "윤슬조각 돌리는거 왜 비포, 에프터 선택이 없는데? 메이플 큐브 ui 처럼"): 조각 하나를 쓰고 새 옵션을 굴려 둔다(s.reroll — 아직 장비에 넣지 않는다) ·
		--   result = { id, before, after } · 고르는 것은 아래 rerollPick. 고르지 않고 나가거나 다른 장비를 굴리면 BEFORE 그대로(세션에만 있다 — 저장하지 않는다)
		local ex, why2, it = Bag.rerollTry(h, a, itemRng)
		why = why2
		ok = ex ~= nil
		if ok and it then
			s.reroll = { id = it.id, ex = ex, item = it } -- item = 그 물건 자체(번호는 가방을 다시 풀 때마다 1부터라 다른 물건과 겹칠 수 있다 — 2026-11-19 검토)
			result = { id = it.id, before = Items.viewEx(it), after = Items.viewEx({ ex = ex }) }
			Analytics.custom(s, "Reroll", 1, tostring(it.stage or 0))
			s.dirty = true
			saveSoon(s) -- (유료로도 파는 조각을 썼다 — 곧 적는다)
		end
	elseif action == "starTicket" then
		-- 「140제 17성 확정 강화권」(2026-11-24 — sim/bag.luau의 Bag.useTicket): a = 장비 번호(가방 · 장비 칸) · 어디서나(윤슬 조각과 같다). 강화권 하나를 쓰고 그 장비가 17성이 된다
		local it0 = Bag.find(h, a)
		local was = if it0 then it0.star or 0 else 0
		local used, why2, it = Bag.useTicket(h, a)
		why = why2
		ok = used ~= nil
		if ok and it then
			result = { id = it.id, star = it.star }
			Hero.recalc(h) -- (낀 장비라면 공격력 · 전투력이 바뀐다)
			Analytics.custom(s, "StarTicket", it.star, ("%d:%d"):format(it.stage or 0, was)) -- 값 = 된 별 · 단계:쓰기 전의 별(누가 어느 장비에 썼는지 남긴다)
			s.dirty = true
			saveSoon(s) -- (하나뿐인 보상을 썼다 — 곧 적는다)
		end
	elseif action == "rerollPick" then
		-- 큐브 창에서 고른다(2026-11-10): a = 장비 번호 · b = "after"(새 옵션을 넣는다) | "before"(그대로)
		local pend = s.reroll
		local it = if pend and pend.id == a then Bag.find(h, a) else nil
		if it and pend.item ~= nil and it ~= pend.item then
			it = nil -- 굴린 그 물건이 아니다
		end
		if not it then
			ok, why = false, nil
		else
			s.reroll = nil
			if b == "after" then
				it.ex = pend.ex
				Hero.recalc(h) -- (낀 장비라면 최대 체력 %가 바뀌었을 수 있다)
				s.dirty = true
				saveSoon(s)
			end
			ok, result = true, { id = it.id, pick = if b == "after" then "after" else "before" }
		end
	elseif action == "dismantle" then
		result, why = Bag.dismantle(h, a)
		if result and s.acct then
			Achieve.add(s.acct.ach, "dismantle") -- 업적: 장비를 n개 분해한다
		end
		ok = result ~= nil
	elseif action == "dismantleMany" then
		-- 여러 개 분해(2026-10-22): a = 장비 번호들 · 업적은 분해한 수만큼
		local n
		result, why, n = Bag.dismantleMany(h, a)
		if result and s.acct then
			Achieve.add(s.acct.ach, "dismantle", n)
		end
		ok = result ~= nil
	elseif action == "dismantleGoods" then
		-- 물약 · 귀환 주문서를 분해한다(2026-10-27): a = 탭 · b = 칸 · c = 수 → 달가루(장비 분해 업적에는 세지 않는다)
		result, why = Bag.dismantleGoods(h, a, b, c)
		ok = result ~= nil
	elseif action == "grow" then
		ok, why = Bag.grow(h)
	elseif action == "move" then
		ok, why = Bag.move(h, a, b, c) -- 탭 · 옮길 칸 · 놓을 칸
	elseif action == "sort" then
		ok, why = Bag.sort(h, a)
	elseif action == "lock" then
		-- 아이템 잠금 (2026-11-11 사용자: "아이템 잠금기능 만들어줘 잠근거는 판매, 분해 이런거 적용안되게 인벤토리에서 잠글수있는기능을만들어줘"): a = 탭 · b = 칸 · c = 잠근다(true) / 푼다
		ok, why = Bag.lock(h, a, b, c == true)
	elseif action == "discard" then
		ok, why = Bag.discard(h, a, b, c) -- 탭 · 칸 · 버릴 수
	elseif action == "split" then
		ok, why = Bag.split(h, a, b, c, d) -- 탭 · 칸 · 덜어 낼 수 · 놓을 칸(안 주면 첫 빈 칸)
	elseif action == "sell" then
		-- 상점에 판다: 어느 상점(잡화 상인 · 대장장이) 앞에서나. 탭 · 칸 · 팔 수
		if not nearSeller() then -- 잡화 상인만 사 준다(2026-10-15 — 대장장이는 상점이 없다: 제작 · 강화만)
			why = "파는 사람 앞이 아니다"
		else
			result, why = Bag.sell(h, a, b, c)
			ok = result ~= nil
		end
	elseif action == "sellMany" then
		-- 여러 개 판매(2026-10-23): a = 장비 번호들 · 잡화 상인 앞에서만(한 칸 팔기와 같다)
		if not nearSeller() then
			why = "파는 사람 앞이 아니다"
		else
			result, why = Bag.sellMany(h, a)
			ok = result ~= nil
		end
	elseif action == "buyback" then
		-- 되산다(2026-10-18): 잡화 상인 앞에서 · a = 되사기 목록의 차례 · b = 화면이 본 그 줄의 번호표(2026-12-11 S722 — Bag.buyBack)
		if not nearSeller() then
			why = "파는 사람 앞이 아니다"
		else
			ok, why = Bag.buyBack(h, a, b)
		end
	elseif action == "buy" then
		local stock = if typeof(a) == "string" then Items.stock(a) else nil
		if not stock then
			why = "없는 물건이다"
		elseif not nearNpc(s, if stock.npc == "merchant" then "shop" else "smith") then
			why = "파는 사람 앞이 아니다"
		else
			ok, why = Bag.buy(h, a, b)
		end
	elseif action == "craft" then
		-- 제작: 대장장이 앞에서. 재료(광석 · 가죽)와 달돈 → 그 단계의 장비 한 벌(성능은 보통 이상)
		if not nearNpc(s, "smith") then
			why = "대장장이 앞이 아니다"
		else
			local made
			made, why = Bag.craft(h, a, itemRng)
			if made and s.acct then
				Achieve.add(s.acct.ach, "craft") -- 업적: 대장간에서 장비를 처음 만든다
			end
			ok = made ~= nil
			result = if made then { slot = made.slot, stage = made.stage, q = made.q, star = made.star, who = made.who } else nil
		end
	elseif action == "coinMake" or action == "coinBuy" or action == "inherit" then
		-- 보스 주화(2026-11-05 — design/bosscoin.js · sim/bosscoin.luau): 숯돌(NPCDO coinshop) 곁에서. coinMake(세트, 수) = 보스의 핵 + 사냥의 핵 → 주화 · coinBuy(세트, 장비의 이름표) = 주화 → 그 장비
		--  inherit(세트, 옮길 장비의 번호, 받을 장비의 번호) = 계승(2026-12-11 S715 — 로스트아크처럼: 별을 옮기고 옮길 장비는 사라진다 · 값 = 달돈)
		local BossCoin = require(lune.sim.bosscoin) -- (world.luau의 지역 이름이 한도에 닿아 여기서 부른다)
		local cset = BossCoin.set(a)
		local near = false -- 그 세트의 곳 곁인가(숯돌의 화로 · 등롱 사당의 달불 — 2026-11-27: 그 전에는 아무 주화의 곳이나 보았다)
		for _, n in (cset and SCENES.scenes[s.scene].npcs) or {} do
			if n.id == cset.npc and math.abs(n.x - h.x) <= NPC_REACH and math.abs(n.y - h.y) <= 40 then
				near = true
			end
		end
		if not cset or not near then
			why = BossCoin.words(cset).far
		elseif action == "coinMake" then
			ok, why = BossCoin.make(h, a, b)
			result = if ok then { made = a, n = if typeof(b) == "number" then b else 1 } else nil
		elseif action == "inherit" then
			local src = Bag.find(h, b)
			local fromStar, fromU = if src then src.star else 0, if src then src.u else nil
			local got
			got, why = BossCoin.inherit(h, b, c)
			ok = got ~= nil
			result = if got then { slot = got.slot, stage = got.stage, q = got.q, star = got.star, who = got.who, u = got.u, inherit = true } else nil
			if got then
				Analytics.custom(s, "Inherit", got.star, ("%s*%d>%s"):format(tostring(fromU), fromStar, tostring(got.u)))
			end
		else
			local made
			made, why = BossCoin.buy(h, a, b, itemRng) -- (성능은 교환할 때 굴린다 — 사냥터 드롭과 같은 비율)
			ok = made ~= nil
			result = if made then { slot = made.slot, stage = made.stage, q = made.q, star = made.star, who = made.who, u = made.u } else nil
			if made then
				Analytics.custom(s, "CoinGear", 1, tostring(b))
			end
		end
	elseif action == "enhance" or action == "restore" then -- (별 옮기기 「transfer」는 2026-10-15에 뺐다)
		if h.level < OPEN.forge then
			why = ("Lv.%d부터 한다"):format(OPEN.forge)
		elseif not nearNpc(s, "smith") then
			why = "대장장이 앞이 아니다"
		elseif action == "enhance" then
			local it = Bag.find(h, a)
			local aim = if it then (it.star or 0) + 1 else 0
			result, why = Bag.enhance(h, a, itemRng, b == true)
			ok = result ~= nil
			if ok then
				Analytics.custom(s, "Enhance", aim, result) -- 값 = 노린 별 · 결과(ok · fail · drop · boom)
				if s.acct then
					if result == "ok" then
						Achieve.forged(s.acct.ach, aim) -- 업적: 장비 하나를 n성까지
					else
						Achieve.add(s.acct.ach, "fail") -- 업적(숨김): 강화가 처음으로 붙지 않는다
					end
				end
			end
		else
			ok, why = Bag.restore(h, a, b)
		end
	elseif action == "titleIn" or action == "titleOut" then
		-- 칭호 창고(2026-12-05 사용자 "칭호 계정내에서 창고로 교환가능하게하자"): 맡기기(가방 「칭호」 탭 → 창고) · 찾기(창고 → 가방) — a = 칭호의 이름표. 창고처럼 창고지기 앞에서만
		local Titles = require(lune.sim.titles)
		if h.level < OPEN.store then
			why = ("Lv.%d부터 쓴다"):format(OPEN.store)
		elseif not nearNpc(s, "store") then
			why = "창고지기 앞이 아니다"
		elseif action == "titleIn" then
			ok, why = Titles.boxIn(h, a)
		else
			ok, why = Titles.boxOut(h, a)
		end
		if ok then
			s.dirty = true
			sendSelf(s) -- (칭호는 「나」의 표에 — 가방 · 창고의 칭호 탭)
			sendWho(s.scene) -- (단 칭호를 맡겼으면 이름표 아래가 비었다 — 방 사람들에게도)
			saveSoon(s)
		end
	elseif action == "storeIn" or action == "storeOut" or action == "storeMove" or action == "storeSort" then
		-- 창고: 맡기기 · 찾기(탭 · 칸 · 수 · 놓을 칸) · 창고 안에서 옮기기(탭 · 옮길 칸 · 놓을 칸) · 창고의 탭 정렬
		if h.level < OPEN.store then
			why = ("Lv.%d부터 쓴다"):format(OPEN.store)
		elseif not nearNpc(s, "store") then
			why = "창고지기 앞이 아니다"
		elseif action == "storeIn" then
			ok, why = Bag.storeIn(h, a, b, c, d)
		elseif action == "storeOut" then
			ok, why = Bag.storeOut(h, a, b, c, d)
		elseif action == "storeMove" then
			ok, why = Bag.move(h, a, b, c, true)
		else
			ok, why = Bag.sort(h, a, true)
		end
	else
		why = "모르는 일이다"
	end
	if ok then
		-- 최대 체력(장비 추가 옵션의 최대 체력 % — 2026-11-07). 장착 · 해제만이 아니다(2026-12-11 S722): 낀 장비가 강화 중 부서지면 장비 칸에서 빠지는데
		--  전에는 다시 셈하지 않아, 그 장비의 「최대 체력 %」가 레벨 업 · 장착까지 서버의 체력과 장비 · 능력치 창에 그대로 남았다
		Hero.recalc(h)
	end
	fire("ItemDone", player, { action = action, ok = ok == true, why = why, result = result })
	sendBag(s) -- (받지 않았어도 — 화면이 먼저 옮긴 칸을 서버의 차례로 되돌린다: 위 · 2026-12-03)
end

-- 소비 아이템을 쓴다(퀵슬롯 · 가방의 「사용」). id = 그 아이템의 이름표(안 주면 지금 마실 수 있는 가장 좋은 물약)
local function onPotion(player, id: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	require(script.Parent.macroGuard).onAct(s, "potion") -- 매크로 행동 로그(2026-11-09)
	-- 귀환 주문서: 쓰면 그 맵에서 가장 가까운 마을(장면의 ret — 문을 가장 적게 지나 닿는 마을 · 작은 마을, export가 셈한다)로 돌아간다.
	--  사용자 2026-10-16: "마을귀환 주문서라는게 가장가까운 마을로 이동하는 귀환주문서지 초승달마을로 고정 귀환하는 주문서가 아닙니다" (전에는 늘 초승달 마을이었다)
	--  쓰러져 있을 때 · 이미 마을일 때 · 배 위 · 꿈에서는 쓰이지 않는다(주문서도 줄지 않는다)
	local goods = Items.goods(id)
	-- 유료 상품으로 받은 아이템(2026-10-20 — sim/cash.luau): 달돈 주머니 · 달가루 상자 · 가방 · 창고 확장권 · 경험치 쿠폰. 이름 바꾸기 주문서는 이름을 받아야 해서 onCash의 rename으로
	if goods and goods.paid then
		local h = s.hero
		if not h.alive then
			return
		end
		local ok, msg = nil, nil
		if World.lunaHeld(s) then
			msg = "앞의 구매를 처리하는 중이다" -- (2026-12-12 S735: 보관함을 저장하는 사이 — 저장에 실패하면 그 전의 보관함으로 되돌려, 그 사이에 연 상자 · 쓴 쿠폰의 것이 사라졌다)
		elseif goods.kind == "bmRename" then
			msg = "가방에서 쓰면 새 이름을 적는 칸이 열린다" -- 이름은 Cash "rename"이 바꾼다(그때 주문서를 쓴다)
		elseif goods.kind == "bmDyePoint" or goods.kind == "bmDyeRobe" then
			msg = "가방에서 쓰면 색을 고르는 창이 열린다" -- 색은 Cash "dye"가 바꾼다(그때 염색약을 쓴다 — 2026-10-22)
		elseif goods.kind == "bmPick" then
			msg = "가방에서 쓰면 고르는 창이 열린다" -- 고른 것은 Cash "pick"이 준다(그때 선택 상자를 쓴다 — 2026-11-10)
		elseif Bag.count(h, goods.id) <= 0 then
			msg = "가진 것이 없다"
		else
			ok, msg = Cash.use(h, s.acct, goods)
		end
		if not ok then
			fire("ItemDone", player, { action = "use", ok = false, why = msg })
			return
		end
		Bag.take(h, goods.id, 1)
		if goods.kind == "bmStore" then
			h.storeExtra = Account.storeExtra(s.acct)
			Bag.growStore(h, h.storeExtra)
		end
		s.dirty = true
		sendBag(s)
		sendSelf(s)
		if goods.kind == "bmBox" then
			-- 안 연 상자(2026-11-10): 산 것과 같은 뽑기 연출(CashGot { box, n }) · 바로 저장 · 나온 펫 · 탈것을 방 사람들에게도
			saveAccount(s) -- (saveNow는 이 아래에서 정의된다 — 같은 저장)
			local lb = s.acct.bm.lastBox
			if lb and lb.k == goods.box then
				s.acct.bm.lastBox = nil
				fire("CashGot", player, goods.box, { box = lb.got, n = lb.n })
				if lb.got and s.scene and not s.shop then
					sendWho(s.scene)
				end
			end
			fire("ItemDone", player, { action = "use", ok = true })
			return
		elseif goods.kind == "bmCos" then
			-- 상자 결과물을 계정에 넣었다(2026-11-11 — 경매장에서 산 것 · 꺼낸 것): 바로 저장(유료의 것 — 상자를 연 것과 같게) · 바로 꺼낸 펫 · 낀 탈것은 방 사람들에게도 · cos = 창이 캐시 목록을 다시 받는다
			saveAccount(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
			fire("ItemDone", player, { action = "use", ok = true, why = msg, cos = true })
			return
		end
		saveSoon(s)
		fire("ItemDone", player, { action = "use", ok = true, why = msg })
		return
	end
	if goods and goods.kind == "scroll" then
		local h = s.hero
		local here = SCENES.scenes[s.scene]
		local to = here and here.ret
		if here and here.dojo then
			-- 개인 연무장(2026-10-26): 두 마을에서 들어와 장면에 가장 가까운 마을이 없다 — 들어온 마을(마지막으로 들른 마을 · 없으면 시작 마을)로
			to = if h.home and SCENES.homes[h.home] and rawget(SCENES.scenes, h.home) then h.home else SCENES.start
		end
		-- 보상의 방(2026-11-06 사용자 "보상방에서 마을귀환주문서 쓰면 완전 이상한대로 가버리잖아 … 보스 입구 기준으로 마을찾아야지"): 보상의 방은 모든 보스가 같이 쓰는 맵이라
		--  그 맵의 「가장 가까운 마을」이 하나로 정해져 있었다 → 그 보스의 문이 있는 맵의 가장 가까운 마을로(문이 마을에 있으면 그 마을)
		local boxRoom = rooms[s.scene]
		if boxRoom and boxRoom.box then
			local door = require(lune.sim.weekly).boss(boxRoom.box.boss).door.scene
			local dsc = SCENES.scenes[door]
			to = if SCENES.homes[door] then door elseif dsc and dsc.ret then dsc.ret else to
		end
		local why = nil
		if not h.alive then
			return
		elseif Bag.count(h, goods.id) <= 0 then
			why = "가진 주문서가 없다"
		elseif SCENES.homes[s.scene] then
			why = "이미 마을이다"
		elseif here and here.jail then
			why = require(lune.data["macro.generated"]).jail.words.scroll -- 매크로 감옥(2026-11-11): 검정 방에서는 쓰이지 않는다(주문서도 줄지 않는다)
		elseif boxRoom and boxRoom.bossFight and boxRoom:bossFight() then
			-- 보스와 싸우는 중(2026-12-07 S667 사용자: "보스에서 마을귀환주문서 못쓰게하라니까 무조건실수야 보스하는중에 마을귀환주문서를 누른게 의도동작이 아니야"):
			--  주간 보스의 방(레이드 · 혼자 · 파티) · 스토리 보스가 서 있는 방(Room:bossFight — 쓰러져도 약해짐 벌칙이 없는 방과 같다)에서는 쓰이지 않는다(주문서도 줄지 않는다).
			--  보상의 방 · 스토리 보스를 쓰러뜨린 뒤의 방은 보스전이 아니라 그대로 쓰인다
			why = "보스와 싸우는 중에는 쓸 수 없다"
		elseif Voyage.onShip(s.scene) then
			why = "배 위에서는 쓸 수 없다"
		elseif not to or not SCENES.scenes[to] then
			why = "여기서는 쓸 수 없다"
		end
		if why then
			fire("ItemDone", player, { action = "use", ok = false, why = why })
			return
		end
		Bag.take(h, goods.id, 1)
		s.skill = nil
		World.jump(player, to)
		sendBag(s)
		sendParty(Party.members(book, player.UserId)) -- 파티원이 어느 맵에 있는지 바뀌었다
		return
	end
	-- 달빛 부적(쓰러진 벌칙을 푼다) · 능력치 초기화 주문서(찍은 능력치를 되돌린다) — 2026-10-18: 설계에만 있던 둘
	if goods and (goods.kind == "charm" or goods.kind == "reset") then
		local h = s.hero
		local why = nil
		if not h.alive then
			return
		elseif Bag.count(h, goods.id) <= 0 then
			why = "가진 것이 없다"
		elseif goods.kind == "charm" and (h.weak or 0) <= 0 then
			why = "약해진 상태가 아니다"
		elseif goods.kind == "reset" and (h.stats.str + h.stats.dex + h.stats.int + h.stats.luk + h.stats.hp) <= 0 then
			why = "찍은 능력치가 없다"
		end
		if why then
			fire("ItemDone", player, { action = "use", ok = false, why = why })
			return
		end
		Bag.take(h, goods.id, 1)
		if goods.kind == "charm" then
			h.weak, h.weakWas = 0, nil
		else
			Hero.resetStats(h)
		end
		s.dirty = true
		sendBag(s)
		sendSelf(s)
		fire("ItemDone", player, { action = "use", ok = true, why = if goods.kind == "charm" then "약해짐이 풀렸다" else "능력치를 모두 되돌렸다" })
		return
	end
	-- 레이드의 물약 제한(2026-11-07 사용자: "용암거인 포션 제한 걸자 한 레이드 내에서 20개 제한" — 공방 weekboss.js의 potionCap):
	--  그 보스의 레이드 안에서 사람마다 n개까지(세 방이 하나로 — toStage가 쓴 수를 옮긴다). 다 썼으면 마시지 않는다(물약은 가방에 그대로)
	local raid = rooms[s.scene]
	local RaidWeek = if raid and raid.weekly then require(lune.sim.weekly) else nil
	if RaidWeek and not RaidWeek.canDrink(raid, player.UserId) then
		fire("ItemDone", player, { action = "use", ok = false, why = (string.gsub(RaidWeek.DATA.words.potionOut, "{n}", tostring(RaidWeek.potionCap(raid)))) })
		return
	end
	-- 꿈의 물약 미션인데 체력이 가득하다(그 미션에 들어선 뒤 레벨 업 · 치유 스킬로 다시 찼다): 가득하면 물약이 마셔지지 않아 미션이 끝나지 않는다 →
	--  미션에 들어설 때처럼 60%로 깎아 마셔지게 한다(2026-11-19 새 플레이어 조사 — 추측으로 남은 것을 미리 막는다)
	if Tutorial.isDream(s.scene) and s.hero.alive and s.hero.hp >= s.hero.maxHp then
		local tdef = Tutorial.current(s.hero.tut)
		if tdef and Tutorial.kind(tdef) == "potion" then
			s.hero.hp = math.floor(s.hero.maxHp * 0.6)
		end
	end
	local healed, why = Hero.drink(s.hero, id)
	if healed then
		if RaidWeek then
			RaidWeek.drank(raid, player.UserId) -- (제한이 있는 보스만 센다 — 화면의 「물약 17/20」은 WeekView로 간다)
		end
		fire("ItemDone", player, { action = "potion", ok = true, wait = s.hero.potionWait }) -- 다시 마시기까지(화면이 물약 칸에 남은 시간을 그린다 — 2026-10-27 3초)
		sendBag(s)
		tutEvent(s, "potion") -- 튜토리얼(꿈): 물약을 마셨다
	elseif why then
		fire("ItemDone", player, { action = "use", ok = false, why = why })
	end
end

local function onStatAdd(player, stat: string, n: number)
	local s = sessions[player]
	if s and s.hero and Hero.addStat(s.hero, stat, n) then
		sendSelf(s)
		tutEvent(s, "stat") -- 튜토리얼(꿈): 능력치를 찍었다
	end
end

local function onKeys(player, map)
	local s = sessions[player]
	if s and s.hero and Hero.setKeys(s.hero, map) then
		if s.acct then
			s.acct.keys = table.clone(s.hero.keys) -- 계정의 모든 캐릭터가 같이(2026-11-07)
		end
		saveSoon(s)
	end
end

-- 소리 설정을 바꿨다(메뉴 → 「소리 설정」): 계정에 적고 곧 저장한다 — 캐릭터 고르기 화면에 있을 때도 받는다
local function onSound(player, sound)
	local s = sessions[player]
	if s and s.acct and Account.setSound(s.acct, sound) then
		saveSoon(s)
	end
end

-- 퀵슬롯을 바꿨다(칸들 전체를 보낸다 — 꼴과 놓아도 되는 스킬인지는 Hero.setSlots가 본다). 서버가 가진 칸들을 돌려준다 — 말이 안 되는 것을 보냈으면 예전 것이 돌아가 화면이 되돌아간다
local function onSlots(player, list)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	if Hero.setSlots(s.hero, list) then
		saveSoon(s)
	end
	return s.hero.slots
end

-- 스마트폰의 단추 배치를 바꿨다(PC의 퀵슬롯과 따로 — 같은 식으로 본다)
--  page = 쪽(2026-11-25 — 없으면 1쪽 · 2쪽부터는 Hero.setPage). 돌려주는 것 = 그 쪽이 화면에 보이는 칸들(1쪽 위에 그 쪽을 얹은 것 — Quick.merge)
local function onTouchSlots(player, list, page)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	local h = s.hero
	if Hero.setPage(h, page, list) then
		saveSoon(s)
	end
	local p = if typeof(page) == "number" and page >= 2 and page <= Quick.PAGES and page % 1 == 0 then page else 1
	return Quick.merge(h.tslots, if p >= 2 and h.tpages then h.tpages[p - 1] else nil)
end

local function onStatAuto(player)
	local s = sessions[player]
	if s and s.hero and Hero.autoStat(s.hero) > 0 then
		sendSelf(s)
		tutEvent(s, "stat")
	end
end

local function onSkillUp(player, id: string, n: number)
	local s = sessions[player]
	-- n = 한 번에 올릴 레벨(2026-11-10 사용자 "스킬포인트도 마찬가지 한번에 숫자입력해서 그값만큼 찍을수있게"): 그 차수의 포인트 · 그 스킬의 마스터 · 먼저 배울 스킬에서 멈춘다(한 레벨씩 Hero.skillUp)
	local want = if typeof(n) == "number" and n == n then math.clamp(math.floor(n), 1, 200) else 1
	local done = 0
	while s and s.hero and done < want and Hero.skillUp(s.hero, id) do
		done += 1
	end
	if done > 0 then
		sendSelf(s)
		tutEvent(s, "sp") -- 튜토리얼(꿈): 스킬 포인트를 찍었다
	end
end

local function onSkillAuto(player)
	local s = sessions[player]
	if s and s.hero and Hero.autoSkill(s.hero) > 0 then
		sendSelf(s)
		tutEvent(s, "sp")
	end
end

-- 전직하며 받은 공짜 초기화: 찍은 스킬을 모두 되돌린다(쓰러져 있거나 기술을 쓰는 중에는 안 된다)
local function onSkillReset(player)
	local s = sessions[player]
	-- 「쓰는 중」 = 1차 기술의 동작이 아직 끝나지 않았다 · 2~4차 스킬이 도는 중(2026-10-18 검토: s.skill은 맵을 옮길 때만 지워져, 1차 기술을 한 번 쓰면 초기화가 말없이 막혔다)
	local busy = s and s.hero and ((s.skill and World.now < s.skill.free) or roomOf(s.scene).caster:busy(s.hero))
	if s and s.hero and s.hero.alive and not busy and Hero.freeReset(s.hero) then
		s.dirty = true
		sendSelf(s)
	end
end

-- 그 주민 앞에 서 있는가(퀘스트를 받고 돌려줄 때)
local function nearNpcId(s, npcId: any): boolean
	for _, n in SCENES.scenes[s.scene].npcs or {} do
		if n.id == npcId and math.abs(n.x - s.hero.x) <= NPC_REACH and math.abs(n.y - s.hero.y) <= 40 then
			return true
		end
	end
	return false
end

-- 퀘스트: 받기 · 돌려주기 · 그만두기
local function onQuest(player, action: string, id: any)
	local s = sessions[player]
	if not s or not s.hero or not s.hero.alive then
		return
	end
	local h = s.hero
	local def = Quests.def(id)
	local ok, why, done = nil, nil, nil
	if not def then
		why = "없는 퀘스트다"
	elseif action == "accept" then
		if not nearNpcId(s, def.giver) then
			why = "퀘스트를 주는 사람 앞이 아니다"
		elseif not Quests.givesIn(def, SCENES.scenes[s.scene].region, SCENES.scenes[s.scene].also) then
			why = "여기서는 받을 수 없는 퀘스트다" -- 주민은 제가 선 지역(과 also — 은달 항구 = 수정 숲)의 퀘스트만 준다(전직 퀘스트는 사제가 어디서든 준다)
		else
			ok, why = Quests.accept(h.quests, h.level, id)
			if ok then
				for npc in h.bond.met do
					Quests.onMeet(h.quests, npc) -- 받기 전에 이미 인사를 나눈 사람(「항구의 첫날」의 만나기 — 2026-10-16)
				end
				-- 들를 맵에 선 채로 받았다: 받자마자 「들르기」가 된다(들르기는 맵에 들어설 때만 셌다).
				--  (2026-12-13 S745 디버그 AI가 찾음 — 「수문 너머」(백석 대광장에 가기)는 백석 대광장의 가람이 준다: 받은 뒤 0/1 그대로 · 길찾기 화살표도 없어 맵을 나갔다 와야 했다)
				Quests.onVisit(h.quests, s.scene)
			end
		end
	elseif action == "complete" then
		if not nearNpcId(s, def.endNpc) then
			why = "돌려줄 사람 앞이 아니다"
		else
			local reward, ups = Hero.questDone(h, id)
			if reward then
				ok, done = true, id
				if (reward.store or 0) > 0 and s.acct and not s.acct.storeGot[id] then
					s.acct.storeGot[id] = true -- 창고는 계정의 것 — 같은 부탁을 다른 캐릭터가 또 해도 한 번만 늘어난다
					Bag.growStore(h, Account.storeExtra(s.acct))
				end
				if reward.open == "tome" then
					fire("BondView", player, Bond.view(h, os.time()), { kind = "open" })
				end
				fire("Gain", player, { xp = reward.xp, ups = ups, level = h.level, quest = def.name, money = reward.money }) -- money = 보상의 달돈(획득 알림 — 2026-10-18)
				if ups > 0 then
					sendWho(s.scene)
				end
			else
				why = ups
			end
		end
	elseif action == "use" then
		-- 맵에 놓인 것 앞에서 ↑를 눌렀다(샘에서 물을 뜬다 · 깃발을 꺼낸다): 그 자리 가까이에 서 있어야 한다
		ok, why = Quests.use(h.quests, id, s.scene, h.x, h.y)
		-- 돌려주는 사람이 없는 퀘스트(endNpc false — 던전의 문 「수정 틈의 문」 2026-10-21): 다 했으면 그 자리에서 끝난다
		if ok and def.endNpc == false and Quests.isReady(h.quests, id) then
			local reward, ups = Hero.questDone(h, id)
			if reward then
				done = id
				fire("Gain", player, { xp = reward.xp, ups = ups, level = h.level, quest = def.name, money = reward.money })
				if ups > 0 then
					sendWho(s.scene)
				end
			end
		end
	elseif action == "drop" then
		ok, why = Hero.questDrop(h, id) -- 모으던 물건도 가방에서 사라진다
	else
		why = "모르는 일이다"
	end
	if ok then
		s.dirty = true
		fire("Quests", player, Quests.view(h.quests), done)
		sendBag(s) -- 돌려준 물건이 빠지고 보상의 물약이 들어왔다
	else
		fire("ItemDone", player, { action = "quest", ok = false, why = why })
	end
end

-- 일일 의뢰: 보기(어디서든 — 알리미와 게시판 위의 표시가 쓴다) · 받기 · 내기(그 게시판 앞에 서 있어야 한다).
--  사용자 2026-10-13: "게시판이랑 상호작용해서 일퀘받는거 좋습니다". 돌려주는 것 { ok, why, reward, view }
local function onDaily(player, action: string, region: any, i: any)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	local h, now = s.hero, os.time()
	local function reply(ok: boolean?, why: string?, reward: any)
		local view, fresh = Daily.view(h, now)
		if ok or fresh then
			s.dirty = true -- 받았다 · 냈다 · 날이 바뀌어 새 의뢰를 뽑았다
		end
		return { ok = ok == true, why = why, reward = reward, view = view }
	end
	if action == "view" then
		return reply(true, nil, nil)
	end
	local board = if typeof(region) == "string" then Daily.DATA.boards[region] else nil
	if not board or (action ~= "accept" and action ~= "turn") then
		return reply(nil, "모르는 일이다", nil)
	elseif not h.alive or s.scene ~= board.scene or not nearNpcId(s, board.npc) then
		return reply(nil, Daily.WORDS.far, nil)
	elseif not Bond.opened(h.bond, board.npc) then
		return reply(nil, "먼저 인사를 나눠야 한다", nil) -- 만나면 열리는 사람(의뢰 접수원 — 2026-10-16)
	elseif h.level < Daily.FROM then
		return reply(nil, Daily.WORDS.early, nil)
	end
	if action == "accept" then
		local ok, why = Daily.accept(h, region, i, now)
		return reply(ok, why, nil)
	end
	local reward, why = Daily.turnIn(h, region, i, now)
	if not reward then
		return reply(nil, why, nil)
	end
	local ups = Hero.gainXp(h, reward.xp)
	Analytics.custom(s, "DailyDone", 1, region)
	if s.acct then
		Achieve.add(s.acct.ach, "daily") -- 업적: 일일 의뢰를 n개
		Cash.passAdd(s.acct, "daily", os.time()) -- 달빛 패스: 일일 의뢰 하나 = 달빛 3
		require(lune.sim.winter).count(s.acct.wn, "daily", 1) -- 겨울 패스의 미션(2026-11-24 — 이벤트 동안만 센다)
		World.winterMark(s, "daily") -- 눈꽃 여정(2026-11-27)
	end
	fire("Gain", player, { xp = reward.xp, ups = ups, level = h.level, money = reward.money, dust = reward.dust }) -- 달돈 · 달가루도 획득 알림에(2026-10-18 검토)
	if ups > 0 then
		fire("Quests", player, Quests.view(h.quests)) -- 레벨이 되어 받을 수 있게 된 퀘스트
		sendWho(s.scene)
	end
	sendSelf(s) -- 달돈 · 레벨
	sendBag(s) -- 달가루(덤)
	return reply(true, nil, reward)
end

-- ---------- 출석 · 업적(2026-10-15) ----------
--  사용자: "출석보상, 업적 만들어야합니다". 셈은 shared/lune/sim/attend.luau · achieve.luau, 표는 계정의 것(acct.att · acct.ach — 어느 캐릭터로 들어가도 같다).
--  보상은 「받기」를 누른 캐릭터에게(물약은 그 캐릭터의 레벨의 것). 해낸 업적은 화면 위의 띠(AchDone)로 알리고, 받을 것의 수는 내 상태(attReady · achReady)로 보낸다(「메뉴」의 점).

-- 업적을 셀 때의 사정: 계정의 캐릭터들 가운데 가장 높은 레벨 · 차수, 직업마다의 레벨, 지금 캐릭터의 퀘스트, 지금 가진 장비의 가장 높은 별, 출석의 표
local function achCtx(s)
	local h = s.hero
	local ctx = { level = h.level, job = h.job, classes = { [h.class] = h.level }, quests = h.quests, star = 0, att = s.acct.att }
	for _, c in s.acct.chars do
		if c.id ~= s.cid and typeof(c.hero) == "table" then
			local lv = if typeof(c.hero.level) == "number" then c.hero.level else 1
			local job = if typeof(c.hero.job) == "number" then c.hero.job else 1
			ctx.level = math.max(ctx.level, lv)
			ctx.job = math.max(ctx.job, job)
			ctx.classes[c.class] = math.max(ctx.classes[c.class] or 0, lv)
		end
	end
	for _, it in h.equip do
		ctx.star = math.max(ctx.star, it.star or 0)
	end
	for _, it in h.gear do
		if it then
			ctx.star = math.max(ctx.star, it.star or 0)
		end
	end
	return ctx
end

-- 새로 해낸 업적을 적고 알린다(화면 위의 띠 · 메뉴의 점)
local function achCheck(s)
	if not s.hero or not s.acct then
		return
	end
	local fresh = Achieve.check(s.acct.ach, achCtx(s))
	if #fresh > 0 then
		s.dirty = true
		fire("AchDone", s.player, fresh)
		sendSelf(s)
	end
end

-- 출석: "view" = 판(오늘 처음 들어와 칸이 찼으면 fresh — 화면이 창을 한 번 띄운다) · "claim", 칸 = 그 칸 하나만 받는다
--  (2026-11-30 사용자: "출석체크나, 패스나 아이템을 한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해" — 그 전: 받지 않은 칸을 앞에서부터 모두).
--  돌려주는 것 { view, got = 받은 칸 수(0 · 1), why = 못 받은 까닭("none" = 받을 수 없는 칸 · 그 밖 = 가방이 찼다) }
local function onAttend(player, action: string, k: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local now = os.time()
	local att = s.acct.att
	if action == "claim" then
		local ok, why = Attend.claim(att, s.hero, k)
		if ok then
			s.dirty = true
			sendBag(s) -- 가방 · 달돈 · 달가루 · 메뉴의 점
		end
		return { view = Attend.view(att, now), got = if ok then 1 else 0, why = why }
	end
	local fresh = s.attFresh == true
	s.attFresh = nil
	local mail = s.attMail -- 출석의 우편으로 방금 받은 것(아래 사람마다의 일 — 화면이 알린다 · 2026-12-03)
	s.attMail = nil
	return { view = Attend.view(att, now), fresh = fresh, mail = mail }
end

-- 2편의 도시 생활(2026-10-16 — sim/bond.luau): "view" · "meet" 사람(처음 인사 — 그 사람 앞: 그 사람의 기능이 열리고 「만나기」가 찬다) ·
--  "read" 이야기(숨은 이야기 — 그 앞에서 ↑) · "tome" 곳, %(모험의 서의 보상). 돌려주는 것 { ok, why, view, note }
--  (사용자 2026-10-16 "호감도는 왜만드는거고" — 호감도의 talk · gift · claim은 뺐다)
local function onBond(player, action: string, a: any, b: any)
	local s = sessions[player]
	if not s or not s.hero then
		return nil
	end
	local h, now = s.hero, os.time()
	local ok, why, note = true, nil, nil
	if action == "meet" then
		if not nearNpcId(s, a) then
			ok, why = false, "그 사람 앞이 아니다"
		elseif not Bond.isMeet(a) then
			ok, why = false, "인사할 사람이 아니다"
		else
			local first = Bond.meet(h.bond, a)
			if first then
				s.dirty = true
				if #Quests.onMeet(h.quests, a) > 0 then
					fire("Quests", player, Quests.view(h.quests))
				end
			end
			note = { kind = "meet", npc = a, first = first, opens = Bond.DATA.meet[a].opens }
		end
	elseif action == "read" then
		local first, w = Bond.read(h.bond, a, SCENES.base(s.scene), h.x, h.y)
		if first == nil then
			ok, why = false, w
		else
			if first then
				s.dirty = true
				if s.acct then
					Achieve.add(s.acct.ach, "story") -- 업적: 숨은 이야기
				end
			end
			note = { kind = "story", id = a, first = first }
		end
	elseif action == "tome" then
		local r, w = Bond.claimTome(h, h.quests, a, b)
		if r then
			s.dirty = true
			note = { kind = "tome", area = a, pct = b, reward = r }
			sendBag(s)
		else
			ok, why = false, w
		end
	elseif action ~= "view" then
		ok, why = false, "모르는 일이다"
	end
	return { ok = ok, why = why, view = Bond.view(h, now), note = note }
end

-- 업적: "view" = 점수와 업적마다의 진행 · "claim" id = 그 업적의 보상 · "all" = 받을 것을 모두
-- ---------- 수정 틈 토벌(2026-10-16 — sim/rift.luau · 공방 design/city.js의 RIFT) ----------
--  광장의 토벌대장 앞에서 「입장」: 같은 맵에 있는 파티원(그 단계의 레벨이 되는 사람)이 함께 rf1#번호의 따로 된 방으로 간다.
--  방이 완료되면 그 방의 사람마다 보상(하루 횟수가 남았으면) · back초 뒤 광장으로. 실패하면 조금 뒤 광장으로. 빈 토벌의 방은 치운다
riftExitSpot = function(t: any?): (number, number)
	if Rift.isDungeon(t) then
		-- 던전에서 나왔다: 그 문의 왼쪽 앞 · 문이 선 땅의 높이(반달네 옛집의 높은 땅 — 2026-10-21 고침: 전에는 맵 시작 자리의 높이(한 칸 아래)라 땅 속에 섰다)
		local dsc = SCENES.scenes[t.door.scene]
		for _, p in dsc.portals do
			if p.dungeon == t.id then
				return p.x - 30, p.y
			end
		end
		return t.door.x - 30, dsc.spawn.y
	end
	local sc = SCENES.scenes[Rift.DATA.scene]
	for _, n in sc.npcs or {} do
		if n.id == Rift.DATA.npc then
			return n.x - 24, n.y
		end
	end
	return sc.spawn.x, sc.spawn.y
end
-- 그 사람을 그 장면의 (x, y)로 옮긴다(화면에는 Revive로 — World.jump와 같다). (onMove가 먼저 쓴다 — 위에서 이름만 지었다)
moveTo = function(s, key: string, x: number, y: number)
	local from = s.scene
	if not s.hero.alive then
		Hero.revive(s.hero) -- 화면은 「Revive」를 받으면 살아난 것으로 본다 — 서버도 맞춘다(2026-10-18 검토: 쓰러진 채 옮겨지면 쓰러진 상자 없이 멈췄다)
	end
	place(s, key, x, y, true)
	key = s.scene -- (파티마다 따로 들어가는 장면이면 그 파티의 방)
	local room = roomOf(key):describe(s.hero.id)
	room.who = roster(key)
	fire("Revive", s.player, { scene = key, x = s.hero.x, y = s.hero.y, room = room }) -- place가 땅 속에서 꺼낸 자리(2026-10-21)
	sendSelf(s)
	sendWho(from)
	sendWho(key)
	sendParty(Party.members(book, s.hero.id))
end
-- 여럿을 한꺼번에 옮긴다(파티의 보스 · 던전 · 토벌 입장 — 2026-11-12 사용자: "보스입장하고 파티원이 바로 안보여 너무 로드되는데 오래걸려 보스입장할때 로딩창을 넣던가 페이드아웃을 넣어서 완전하게 로드시키던가해야지"):
--  전에는 moveTo를 한 사람씩 불러 처음 들어간 사람의 방 목록(room.who)에는 저만 있었다 → 나머지는 막(페이드)이 걷힌 뒤에 「Who」로 따로 와서 그때부터 그림을 받았다(늦게 보였다).
--  이제 모두 먼저 자리에 두고(place) 그다음에 각자에게 모두가 든 방 목록을 보낸다 → 화면의 막(goScene)이 파티원의 그림까지 다 받은 뒤에 걷힌다(Curtain.load — 길어도 8초).
--  list = { { s, key, x, y } … } (쓰러진 사람은 일으켜 옮긴다 — moveTo와 같다)
function World.moveGroup(list)
	local froms, keys, moved = {}, {}, {}
	for _, m in list do
		local s = m[1]
		if s.hero then
			if s.scene then
				froms[s.scene] = true
			end
			if not s.hero.alive then
				Hero.revive(s.hero)
			end
			place(s, m[2], m[3], m[4], true)
			table.insert(moved, s)
		end
	end
	for _, s in moved do
		local key = s.scene
		keys[key] = true
		local room = roomOf(key):describe(s.hero.id)
		room.who = roster(key)
		fire("Revive", s.player, { scene = key, x = s.hero.x, y = s.hero.y, room = room })
		sendSelf(s)
	end
	for k in froms do
		if not keys[k] then
			sendWho(k)
		end
	end
	for k in keys do
		sendWho(k)
	end
	local ids, seen = {}, {}
	for _, s in moved do
		for _, id in Party.members(book, s.hero.id) do
			if not seen[id] then
				seen[id] = true
				table.insert(ids, id)
			end
		end
	end
	sendParty(ids)
end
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
World.CHECK_FIRST = "매크로 확인에 먼저 답해야 한다" -- 확인이 떠 있는 채 던전 · 균열 · 주간 보스에 들어가려 할 때의 답(2026-11-19) [글은 제가 정한 것]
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
		if party then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms and ms ~= s and ms.hero and ms.scene == s.scene and not ms.shop and not ms.leaving and not ms.hero.inCheck and #going < Rift.DUNGEON.party and not Rift.canDungeon(ms.hero, t, now) and not ms.hero.inCine then
					table.insert(going, ms)
				end
			end
			if #going < 2 then
				return riftReply(s, nil, Rift.DUNGEON.words.partyNone)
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

-- ---------- 탈것(2026-10-16 — sim/voyage.luau · 공방 design/city.js의 VOYAGE) ----------
--  그 탈것의 사람(선장 · 뱃사공 · 승강장 일꾼) 앞에서 「탑승」 → 갑판(ship_out · ship_sea_out · air_out …)으로 옮기고, time초 뒤 tick이 닿는 곳에 내려 준다.
--  npcId = 말을 건 사람(한 장면에 탈것이 여럿 — 은달 항구: 선장 · 뱃사공 · 승강장 일꾼). 돌려주는 것 { ok, why, time, dest }.
--  화면에는 Voyage 이벤트로 { left, dest }(갑판에 오름) · { arrived = 장면 }(닿음)
function voyageLanding(r): (number, number)
	local sc = SCENES.scenes[r.to]
	if r.at then
		return r.at[1] * SCENES.tile, r.at[2] * SCENES.tile
	end
	for _, n in sc.npcs or {} do
		if n.id == r.npc then
			return n.x - 32, n.y -- 그 사람의 왼쪽(닿는 곳에도 같은 사람이 서서 돌아가는 길을 태운다)
		end
	end
	return sc.spawn.x, sc.spawn.y
end
local function onSail(player, npcId: any)
	local s = sessions[player]
	if not s or not s.hero or not s.hero.alive then
		return nil
	end
	local r = Voyage.route(s.scene, if typeof(npcId) == "string" then npcId else nil)
	if not r or not nearNpcId(s, r.npc) then
		return { ok = false, why = "태워 주는 사람 앞에서 오른다" }
	elseif not Voyage.open(s.hero.quests, r, Admin.is(s.player)) then -- (아직 열지 않은 지역으로 가는 길은 관리자만 — 2026-11-10)
		return { ok = false, why = r.closed or r.locked or "아직은 탈 수 없다" }
	end
	local sc = SCENES.scenes[r.ship]
	moveTo(s, r.ship, sc.spawn.x, sc.spawn.y)
	s.voyage = { at = World.now + Voyage.DATA.time, route = r }
	fire("Voyage", player, { left = Voyage.DATA.time, dest = r.dest, to = r.to })
	Analytics.custom(s, "Sail", 1, r.to)
	return { ok = true, time = Voyage.DATA.time, dest = r.dest }
end

local function onAchieve(player, action: string, id: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local a = s.acct.ach
	achCheck(s) -- 창을 연 그때의 것으로
	local got, why = 0, nil
	if action == "claim" then
		local ok
		ok, why = Achieve.claim(a, s.hero, id)
		got = if ok then 1 else 0
	elseif action == "all" then
		got, why = Achieve.claimAll(a, s.hero)
	end
	if got > 0 then
		s.dirty = true
		sendBag(s)
	end
	return { view = Achieve.view(a, achCtx(s)), got = got, why = why }
end

-- 시계(1초마다): 업적을 보고, 쓰러졌는지 보고, 게임 중에 자정이 지났으면 출석 칸을 채운다
local function achTick(s, dt: number)
	if not s.hero or not s.acct then
		return
	end
	s.achT = (s.achT or 0) + dt
	if s.achT < 1 then
		return
	end
	s.achT = 0
	local alive = s.hero.alive
	if s.achAlive and not alive then
		Achieve.add(s.acct.ach, "death") -- 업적(숨김): 처음으로 쓰러진다
	end
	s.achAlive = alive
	if Attend.checkIn(s.acct.att, os.time()) then
		Achieve.add(s.acct.ach, "attend")
		Cash.passAdd(s.acct, "attend", os.time()) -- 달빛 패스
		s.dirty = true
		fire("AttendNew", s.player)
		sendSelf(s)
	end
	-- 출석의 우편(2026-12-03 사용자 "우편으로주고" — sim/attend.luau Attend.mailOut): 지난달의 받지 않은 칸을 이 캐릭터의 가방에. 가방이 차면 30초 뒤에 다시 본다
	if #(s.acct.att.mail or {}) > 0 and alive and os.time() >= (s.attMailAt or 0) then
		s.attMailAt = os.time() + 30
		local got, left = Attend.mailOut(s.acct.att, s.hero)
		if got > 0 then
			s.attMail = { got = got, left = left }
			s.dirty = true
			sendBag(s)
			fire("AttendNew", s.player) -- (화면이 판을 다시 묻고 mail을 받아 알린다)
		end
	end
	s.acct.cd = s.acct.cd or require(lune.sim.countdown).new()
	if require(lune.sim.countdown).checkIn(s.acct.cd) then -- 겨울 카운트다운의 도장(2026-11-24 — 출석과 같은 때 · 계정에 하루 하나)
		s.cdFresh = true
		s.dirty = true
		fire("AttendNew", s.player) -- (화면이 출석과 카운트다운의 판을 같이 다시 묻는다)
		sendSelf(s)
	end
	achCheck(s)
end

-- ---------- 경매장 ----------
--  사용자 2026-10-06: "경매장으로 전부 거래가능하게 할겁니다" · 2026-10-13: "경매장 부터 진행합시다.  알아서 조사하고 판단하고 해서  경매장 구현 해보세요"
--  **사용자 2026-10-13(처음 만든 것을 보고): "메이플 식 경매장을 말하는거긴합니다."** — 메이플 옥션 방식: 메뉴에서 어디서나 연다(주민 앞이 아니어도 된다) ·
--   소비와 기타 아이템은 개당 가격으로 올리고 낱개로 팔린다 · 올릴 때 보증금 · 산 것은 「완료」에 「낙찰」로 들어와 「수령」한다 · 대금 수령 · 반환 · 재등록 · 모두 받기.
--  셈은 sim/market.luau, 장부는 Store.marketRead / marketUpdate(분류마다 문서 하나 — UpdateAsync로만 바꾼다).
--  물건 · 달돈이 복사되거나 사라지지 않게 하는 차례(바꾸지 말 것 — tools/test/tests/41_lune_market.luau가 하나씩 일부러 고장을 내서 본다):
--   올리기   = 가방에서 뺀다 · 보증금을 낸다 → 계정의 「맡긴 것」에 적는다 → **계정을 저장한다** → 장부에 줄을 더한다
--              (저장하지 못했으면 올리지 않는다 · 장부가 찼으면 되돌린다 · 저장소가 답하지 않으면 적혔는지 모르니 맡긴 채로 둔다 — 「완료」가 장부와 견주어 알려 준다)
--   사기     = 달돈을 먼저 뺀다 → 장부의 줄에서 남은 수를 줄인다(남은 수만큼만 된다) → 산 것을 「맡긴 것」에 「낙찰」로 적는다 → 계정을 바로 저장한다. 못 샀으면 달돈을 돌려준다
--   대금 수령 = (판매 중인 채로) 팔린 만큼의 대금을 받고 「맡긴 것」의 받은 수(got)를 늘린다 — 장부는 고치지 않는다(받은 것의 기록은 판 사람의 계정이다)
--   끝내기   = (취소 · 반환 · 재등록 · 다 팔린 것) 줄을 닫는다(남은 수가 굳는다) → 남은 것을 돌려받고 대금을 받고 맡긴 것에서 지운다 → **계정을 저장한다** → 저장됐을 때에만 장부의 줄을 지운다
--  어느 차례에서 서버가 꺼져도 「맡긴 것」과 장부의 줄이 남아 다음에 같은 셈을 다시 한다(Market.resolve). 값을 치른 뒤 저장하기 전에 꺼지는 한 곳만 산 것이 사라진다(바로 저장해 그 틈을 줄였다).
--  사람마다 한 번에 하나만 처리한다(s.marketBusy) · 처리하는 동안에는 나가는 저장 · 서버의 닫힘이 기다린다(marketIdle · saving).
local MARKET = Market.DATA
local MWHY = Market.WHY
local MWORDS = Market.WORDS
local MARKET_FRESH = 2 -- 「지금의 것」을 달라고 해도 이만큼(초) 안에 읽은 것은 다시 읽지 않는다(새로 고침을 마구 눌러도 저장소를 덜 읽는다 — 사고 닫는 것은 어차피 UpdateAsync가 지금의 문서로 판단한다)
local marketCache = {} -- [장부] = { at = 읽은 때(os.clock), doc } — 구경하는 사람들이 같은 문서를 MARKET.cache초 동안 같이 본다
local function marketKeep(board: string, doc: any)
	marketCache[board] = { at = os.clock(), doc = doc }
end
-- 저장소를 다시 읽는 새로 고침(강제)은 한 사람이 10초에 한 번 — 둘러보기 · 내 목록 · 사기의 다시 읽기가 같이 쓴다(2026-10-18 검토: 서버의 읽기 몫을 다 쓸 수 있었다)
local function canForce(s): boolean
	if s.marketForceAt ~= nil and os.clock() - s.marketForceAt < 10 then
		return false
	end
	s.marketForceAt = os.clock()
	return true
end
local function marketDoc(board: string, force: boolean?): (boolean, any)
	local c = marketCache[board]
	if c and os.clock() - c.at < (if force then MARKET_FRESH else MARKET.cache) then
		return true, c.doc
	end
	local started = os.clock()
	local ok, doc = Store.marketRead(board, force == true) -- (새로 고침 · 받을 것을 견줄 때는 로블록스의 4초 캐시도 거치지 않는다)
	-- 읽는 사이에 더 새로운 장부(쓰고 받은 것)가 들어왔으면 이 읽기로 덮지 않는다 — 옛 사본이 새 것을 덮어 「돌려받기」가 잘못 나올 수 있었다(2026-10-18 검토)
	local now = marketCache[board]
	if ok and not (now and now.at > started) then
		marketKeep(board, doc)
	elseif ok and now then
		return ok, now.doc
	end
	return ok, doc
end
-- 계정을 지금 저장한다 → 됐는가(저장소를 못 쓰는 Studio에서는 메모리에 둔 것으로 친다). 안 됐으면 틈틈이 도는 저장이 다시 한다
local function saveNow(s): boolean
	if not s.acct or not s.loaded or s.guest then
		return false
	end
	commit(s)
	s.dirty, s.soon = false, nil
	saving += 1
	local ok, done = pcall(Store.saveAccount, s.player.UserId, Account.pack(s.acct))
	saving -= 1
	if (ok and done == true) or Store.isOffline() then
		return true
	end
	s.dirty = true
	return false
end
-- 그 물건(장부의 꼴)이 가방에 들어가는가 · 넣는다
local function marketRoom(h, row): boolean
	local it = Market.unpack(row)
	if not it then
		return false
	elseif it.item then
		return Bag.room(h, it.item) >= it.n
	end
	return Bag.free(h, "gear") >= 1
end
local function marketGive(h, row): boolean
	local it = Market.unpack(row)
	if not it then
		return false
	elseif it.item then
		return Bag.give(h, it.item, it.n) == true
	end
	return Bag.add(h, it) ~= nil
end
-- 「완료」에 맡아 둔다(산 것 · 그 사이에 가방이 차서 못 넣은 것) → 그 번호
local function marketHold(s, row, paid: number, now: number): string
	local book = s.acct.market
	local id = "h_" .. Market.nextToken(book, now)
	book.list[id] = { hold = true, it = row, p = paid, t = now, e = now }
	return id
end
-- 돌려받는다: 가방에 넣고, 그 사이에 가방이 찼으면 맡아 둔다 → 가방에 들어갔는가
local function marketTake(s, row, now: number): boolean
	if marketGive(s.hero, row) then
		return true
	end
	marketHold(s, row, 0, now)
	return false
end
-- 「맡긴 것」 하나를 장부와 견준다 → 읽었는가, 그 줄(없으면 nil), 견준 답
local function marketLook(s, id: string, hd, now: number, force: boolean?)
	if hd.hold then
		return true, nil, Market.resolve(hd, nil, now)
	end
	local got, doc = marketDoc(hd.b, force)
	if not got then
		return false, nil, nil
	end
	local entry = Market.entryIn(doc, id, s.player.UserId, now)
	return true, entry, Market.resolve(hd, entry, now)
end
-- 내 것의 모습(판매 탭 · 완료 탭이 나눠 쓴다): 줄마다 { id, it, p(개당 — 산 것은 치른 값), t, e, state, n, left, sold, due, pay(지금 받을 대금 — 수수료를 뗀 것), deposit(함께 돌아오는 보증금) }
--  state = hold(낙찰 — 수령할 것) · selling · ended(미판매 — 반환 / 재등록) · soldout(다 팔렸다) · back(장부에 없다 — 반환). 보관 기간이 지난 것은 여기서 지운다
local function marketMine(s, now: number, force: boolean?)
	local book, rows = s.acct.market, {}
	local ids = {}
	for id in book.list do
		table.insert(ids, id)
	end
	for _, id in ids do
		local hd = book.list[id]
		if hd.hold then
			table.insert(rows, { id = id, it = hd.it, p = hd.p, t = hd.t, e = hd.t, state = "hold", n = Market.units(hd.it), left = 0, sold = 0, due = 0, pay = 0, deposit = 0 })
		else
			local ok, _, r = marketLook(s, id, hd, now, force)
			if ok and r.state == "void" then
				book.list[id] = nil
				s.dirty = true
			else
				-- 장부를 읽지 못했으면 그대로 둔다(판매 중으로 보인다)
				local q = if ok then r else { state = "selling", n = Market.units(hd.it), left = Market.units(hd.it) - (hd.got or 0), sold = hd.got or 0, due = 0 }
				local am = Market.amount(hd, q)
				table.insert(rows, { id = id, it = hd.it, p = hd.p, t = hd.t, e = hd.e, state = q.state, n = q.n, left = q.left, sold = q.sold, due = q.due, pay = am.pay, deposit = am.deposit })
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.t ~= b.t then
			return a.t < b.t
		end
		return a.id < b.id
	end)
	return rows
end
-- 맡아 둔 것(낙찰 · 못 넣은 것)을 받는다 → 됐는가, 까닭
local function marketReceive(s, id: string, hd): (boolean, string?)
	if not marketGive(s.hero, hd.it) then
		return false, MWHY.bag
	end
	s.acct.market.list[id] = nil
	saveSoon(s)
	return true, nil
end
-- 판매 중인 채로, 팔린 만큼의 대금만 받는다(장부는 고치지 않는다 — 받은 수는 계정에 적는다) → 받은 대금, 수수료
local function marketCollect(s, hd, r): (number, number)
	local am = Market.amount(hd, r)
	s.hero.money += am.pay
	hd.got = (hd.got or 0) + r.due
	if am.pay > 0 and s.acct then
		Achieve.add(s.acct.ach, "sold") -- 업적: 경매장에서 물건이 처음 팔린다(대금을 받을 때 센다)
	end
	saveSoon(s)
	return am.pay, am.fee
end
-- 끝낸다(취소 · 반환 · 재등록 · 다 팔린 것의 마지막 대금): 줄을 닫는다 → 남은 것을 돌려받고(relist면 새로 올린다) 대금을 받고 맡긴 것에서 지운다 → 계정을 저장한다 → 저장됐을 때에만 줄을 지운다
--  돌려주는 것: 됐는가, 까닭, { left(돌려받은 수), pay, fee, deposit, inBag(가방에 들어갔는가), relisted, lost }
local function marketFinish(s, id: string, hd, now: number, relist: boolean?)
	local h, book, userId = s.hero, s.acct.market, s.player.UserId
	local ok, entry, r = marketLook(s, id, hd, now, true)
	if not ok then
		return false, MWHY.off, nil
	elseif r.state == "void" then
		book.list[id] = nil
		saveSoon(s)
		return true, nil, { lost = true, left = 0, pay = 0, fee = 0, deposit = 0, inBag = true }
	end
	local left = r.left
	if relist then
		if left <= 0 or r.state == "selling" then
			return false, MWHY.gone, nil
		elseif h.money < MARKET.deposit then
			return false, MWHY.deposit, nil
		end
	elseif left > 0 and not marketRoom(h, Market.withUnits(hd.it, left)) then
		return false, MWHY.bag, nil
	end
	if left > 0 then
		-- 닫는다: 그 사이에 더 팔렸으면 남은 수가 줄어 있다(늘지는 않는다). 둔 장부(사본)에 없어도 늘 장부에 묻는다 — 사본이 옛 것이면
		--  팔리는 중인 물건을 「돌려받기」로 처리해 물건이 둘이 될 수 있었다(2026-10-18 검토). 장부의 답(none)이 맞는 답이다
		local wrote, res, l2, after = Store.marketUpdate(hd.b, function(old)
			return Market.txClose(old, id, userId, now)
		end)
		if not wrote then
			marketCache[hd.b] = nil
			return false, MWHY.off, nil
		end
		marketKeep(hd.b, after)
		if res == "none" then
			entry = nil
			r = Market.resolve(hd, nil, now)
			left = r.left
		else
			entry = entry or true -- (장부에 있었다: 끝낸 뒤에 장부의 줄을 정리한다 — txSettle)
			left = math.min(left, if typeof(l2) == "number" then l2 else left)
			r = Market.resolve(hd, { l = left, c = 1, e = hd.e }, now)
		end
	end
	local am = Market.amount(hd, r)
	h.money += am.pay + am.deposit
	if am.pay > 0 then
		-- 업적 「첫 장사」(대금을 받을 때 센다): 다 팔린 것 · 끝난 것의 마지막 대금도(2026-10-26 사용자 — 플레이어 "물건 10개 정도 팔았는데 깨지질 않네요": 전에는 판매 중에 일부 받는 marketCollect에서만 셌다)
		Achieve.add(s.acct.ach, "sold")
	end
	book.list[id] = nil
	local out = { left = left, pay = am.pay, fee = am.fee, deposit = am.deposit, inBag = true, relisted = false, lost = false }
	local newId, newRow = nil, nil
	if left > 0 then
		local row = Market.withUnits(hd.it, left)
		if relist then
			-- 같은 값 · 같은 기간으로 다시 올린다(보증금을 다시 낸다)
			local hours = math.floor((hd.e - hd.t) / 3600 + 0.5)
			if not Market.hoursOk(hours) then
				hours = MARKET.hours[1]
			end
			h.money -= MARKET.deposit
			newId, newRow = Market.nextId(book, userId, now), row
			book.list[newId] = { b = hd.b, it = row, p = hd.p, t = now, e = now + hours * 3600, got = 0, d = MARKET.deposit }
			out.relisted = true
		else
			out.inBag = marketTake(s, row, now)
		end
	end
	local saved = saveNow(s)
	if saved and entry then
		local wrote, _, _, after = Store.marketUpdate(hd.b, function(old)
			return Market.txSettle(old, id, userId, now)
		end)
		if wrote then
			marketKeep(hd.b, after)
		else
			marketCache[hd.b] = nil
		end
	end
	if newId and saved then
		local nh = book.list[newId]
		local fresh = Market.entry(newId, userId, s.name, newRow, nh.p, (nh.e - nh.t) / 3600, now)
		local wrote, whyFull, _, after = Store.marketUpdate(hd.b, function(old)
			return Market.txList(old, fresh, now)
		end)
		if wrote and whyFull then
			-- 분류가 가득 찼다: 다시 올리지 않고 돌려받는다(보증금도)
			book.list[newId] = nil
			h.money += MARKET.deposit
			out.relisted = false
			out.inBag = marketTake(s, newRow, now)
			saveSoon(s)
		elseif wrote then
			marketKeep(hd.b, after)
		else
			marketCache[hd.b] = nil -- 적혔는지 모른다: 맡긴 채로 둔다(「완료」가 견준다)
		end
	end
	sendSelf(s)
	sendBag(s)
	return true, nil, out
end
-- 끝낸 결과의 알림 글
local function marketFinishMsg(hd, out): string
	if out.lost then
		return MWORDS.lost
	end
	local parts = {}
	if out.relisted then
		table.insert(parts, Format.fill(MWORDS.relisted, { name = Market.nameOf(Market.withUnits(hd.it, out.left)) }))
	elseif out.left > 0 then
		table.insert(parts, if out.inBag then Format.fill(MWORDS.returned, { name = Market.nameOf(Market.withUnits(hd.it, out.left)) }) else MWORDS.kept)
	end
	if out.pay > 0 or out.fee > 0 then
		local text = Format.fill(MWORDS.paid, { n = Format.comma(out.pay), fee = Format.comma(out.fee) })
		if out.deposit > 0 then
			text ..= Format.fill(MWORDS.paidDeposit, { n = Format.comma(out.deposit) })
		end
		table.insert(parts, text)
	end
	return table.concat(parts, " · ")
end
-- ---------- 경매장에서 내 물건이 팔렸다(2026-10-18) ----------
--  산 사람의 서버가 알린다: 판 사람이 이 서버에 있으면 바로(「Sold」), 아니면 다른 서버들에(MessagingService의 SOLD_TOPIC — 그 사람이 있는 서버가 받아 알린다).
--  화면은 획득 알림에 「팔림: 「이름」 xN」 한 줄 · 「경매」 단추에 점. 대금은 전처럼 「완료」에서 받는다(알림은 보이기만 — 못 받아도 잃는 것이 없다)
local SOLD_TOPIC = "LuneSold"
local function soldHere(userId: number, name: string, n: number): boolean
	for p, s in sessions do
		if p.UserId == userId and s.hero then
			fire("Sold", p, { name = name, n = n })
			return true
		end
	end
	return false
end
function World.notifySold(userId: number, name: string, n: number)
	if soldHere(userId, name, n) then
		return
	end
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(SOLD_TOPIC, { u = userId, name = name, n = n })
		end)
	end)
end
local function listenSold()
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(SOLD_TOPIC, function(msg)
				local d = msg and msg.Data
				if typeof(d) == "table" and typeof(d.u) == "number" and typeof(d.name) == "string" and typeof(d.n) == "number" then
					soldHere(d.u, d.name, d.n)
				end
			end)
		end)
	end)
end

-- 유료 상품으로 받은 아이템(GOODS의 paid)을 거래하지 못하게 해야 하는 이용자인가 — 로블록스 정책의 값(IsPaidItemTradingAllowed)이 false일 때만(읽지 못했으면 막지 않는다)
--  공식 문서는 이 규칙을 확률형 결과물에 대해 적었다. 우리 유료 아이템은 확률이 없지만, 막힌 이용자에게는 같은 대로 막아 둔다(2026-10-20 — design/bm.js)
-- 경매장의 정책 막기(로블록스 PolicyService — 2026-11-11 지역 이름 수 줄이기: 이 파일의 맨 위 이름이 200개를 넘으면 컴파일되지 않는다 → 한 표에 모은다)
--  paid: 유료 상품으로 받은 아이템(GOODS의 paid)을 거래할 수 없는 계정(IsPaidItemTradingAllowed == false)
--  random: 상자 결과물(2026-11-11 — GOODS의 random: 돈을 낸 뽑기의 결과물)을 거래하지 못하게 해야 하는 계정 — 로블록스가 뽑기 제한으로 표시한 계정(ArePaidRandomItemsRestricted)
--   공식 문서: 대상이 아닌 사용자에게는 뽑기 결과물의 거래 기능에 접근하게 하면 안 된다 → 그 사람에게는 경매장에서 보이지 않고(목록 · 시세) 올리기 · 사기도 막는다
local TradeLock = {
	PAID = "이 계정은 유료 상품으로 받은 아이템을 거래할 수 없다(로블록스 정책)",
	RANDOM = "이 계정은 뽑기 상자의 결과물을 사고팔 수 없다(로블록스 정책)",
}
function TradeLock.paid(s, row: any): boolean
	if typeof(row) ~= "table" or typeof(row.g) ~= "string" then
		return false
	end
	local def = Items.goods(row.g)
	-- (2026-11-11 사용자 결정 「모두 열기」: 설계 BM_RULES.market.paidPolicy가 true일 때만 막는다 — 지금 false)
	return Cash.RULES.market ~= nil and Cash.RULES.market.paidPolicy == true and def ~= nil and def.paid == true and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false
end
function TradeLock.restricted(s): boolean
	return typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true
end
function TradeLock.random(s, row: any): boolean
	if not TradeLock.restricted(s) or typeof(row) ~= "table" or typeof(row.g) ~= "string" then
		return false
	end
	local def = Items.goods(row.g)
	return def ~= nil and def.random == true
end

local function onMarket(player, action: string, a: any, b: any, c: any, d: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local h, now, userId, book = s.hero, os.time(), player.UserId, s.acct.market
	local function reply(ok: boolean?, why: string?, extra: any)
		local out = extra or {}
		out.ok, out.why, out.now = ok == true, why, now
		out.used, out.max = Market.count(book), MARKET.slots + Cash.marketPlus(s.acct, now) -- 달빛 패스가 있는 시즌이면 칸이 더(2026-10-20)
		out.paidLock = Cash.RULES.market ~= nil and Cash.RULES.market.paidPolicy == true and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false or nil -- 로벅스로 산 아이템을 거래할 수 없는 계정(로블록스 정책) — 창이 판매 목록에 미리 적는다(2026-10-30)
		return out
	end
	if s.guest then
		return reply(nil, MWHY.guest)
	elseif s.shop or not Town.is(s.scene) then
		return reply(nil, MWHY.town) -- 경매장은 마을에서만(2026-10-21 사용자 "경매장도 마을에서만 갈수있어야하구요") · 달빛 상점 안에서도 아니다
	elseif not h.alive then
		return reply(nil, MWHY.dead)
	elseif s.marketBusy then
		return reply(nil, MWHY.busy)
	end
	local function listing(board: string, doc: any)
		local rows, trades = Market.rows(doc, now, userId), Market.trades(doc, now)
		if TradeLock.restricted(s) then -- 뽑기 제한 계정에는 상자 결과물이 보이지 않는다(2026-11-11)
			local keepRows, keepTrades = {}, {}
			for _, r in rows do
				if not TradeLock.random(s, r.it) then
					table.insert(keepRows, r)
				end
			end
			for _, r in trades do
				if not TradeLock.random(s, r.it) then
					table.insert(keepTrades, r)
				end
			end
			rows, trades = keepRows, keepTrades
		end
		return { rows = rows, trades = trades, board = board }
	end
	local function work()
		if action == "mine" then
			return reply(true, nil, { mine = marketMine(s, now, a == true and canForce(s)) })
		elseif action == "browse" then
			-- a = 장부 · b = 지금의 것으로(새로 고침). 목록과 시세(그 분류의 최근 거래)를 함께 준다
			if not Market.isBoard(a) then
				return reply(nil, MWHY.item)
			end
			-- 새로 고침(저장소를 다시 읽는다)은 한 사람이 10초에 한 번(2026-10-18 검토: 장부를 돌아가며 새로 고쳐 서버의 저장소 몫을 다 쓸 수 있었다) — 그 사이에는 둔 것을 보여 준다
			local got, doc = marketDoc(a, b == true and canForce(s))
			if not got then
				return reply(nil, MWHY.off)
			end
			return reply(true, nil, listing(a, doc))
		elseif action == "list" then
			-- a = 가방의 탭 · b = 칸 · c = 수(묶음) · d = { 값(개당), 시간 }
			local price, hours = if typeof(d) == "table" then d[1] else nil, if typeof(d) == "table" then d[2] else nil
			if (a ~= "gear" and a ~= "use" and a ~= "etc") or typeof(b) ~= "number" or b ~= math.floor(b) or b < 1 or b > Bag.size(h) then
				return reply(nil, MWHY.item)
			end
			local held = h[a][b]
			if not held then
				return reply(nil, MWHY.item)
			elseif held.lock then
				return reply(nil, Bag.LOCKED) -- (잠긴 것 — 2026-11-11 아이템 잠금)
			elseif not Market.priceOk(price) or not Market.hoursOk(hours) then
				return reply(nil, MWHY.price)
			elseif Market.count(book) >= MARKET.slots + Cash.marketPlus(s.acct, now) then
				return reply(nil, MWHY.slots)
			end
			local row
			if a == "gear" then
				row = Market.pack(held)
			else
				if typeof(c) ~= "number" or c ~= math.floor(c) or c < 1 or c > held.n then
					return reply(nil, MWHY.item)
				end
				row = { g = held.item, n = c }
			end
			local can, whyNot = Market.sellable(Market.unpack(row))
			local board = Market.boardOf(row)
			if can and TradeLock.paid(s, row) then
				return reply(nil, TradeLock.PAID)
			elseif can and TradeLock.random(s, row) then
				return reply(nil, TradeLock.RANDOM)
			end
			if not can or not board then
				return reply(nil, whyNot or MWHY.item)
			elseif h.money < MARKET.deposit then
				return reply(nil, MWHY.deposit)
			end
			-- 가방에서 빼고 보증금을 낸 뒤 맡긴 것에 적고, 계정을 먼저 저장한다
			if a == "gear" then
				h.gear[b] = false
			else
				held.n -= row.n
				if held.n <= 0 then
					h[a][b] = false
				end
			end
			h.money -= MARKET.deposit
			local id = Market.nextId(book, userId, now)
			book.list[id] = { b = board, it = row, p = price, t = now, e = now + hours * 3600, got = 0, d = MARKET.deposit }
			local function undo() -- 올리지 않았다: 가방으로 되돌리고 보증금을 돌려준다(그 사이에 가방이 찼으면 맡아 둔다)
				book.list[id] = nil
				h.money += MARKET.deposit
				marketTake(s, row, now)
				saveSoon(s)
				sendBag(s)
				sendSelf(s)
			end
			if not saveNow(s) then
				undo()
				return reply(nil, MWHY.save)
			end
			local entry = Market.entry(id, userId, s.name, row, price, hours, now)
			local wrote, whyFull, _, doc = Store.marketUpdate(board, function(old)
				return Market.txList(old, entry, now)
			end)
			sendBag(s)
			sendSelf(s)
			if not wrote then
				-- 저장소가 답하지 않았다: 줄이 적혔는지 알 수 없다 — 되돌리면 물건이 둘이 될 수 있으니 맡긴 채로 둔다(「완료」가 장부와 견준다: 줄이 있으면 판매 중, 없으면 반환)
				marketCache[board] = nil
				return reply(nil, MWORDS.unsure, { mine = marketMine(s, now, false) })
			elseif whyFull then
				undo()
				return reply(nil, whyFull)
			end
			marketKeep(board, doc)
			return reply(true, nil, { msg = Format.fill(MWORDS.listed, { name = Market.nameOf(row) }), mine = marketMine(s, now, false) })
		elseif action == "buy" then
			-- a = 장부 · b = 줄 · c = 사는 수 · d = 본 값(개당)
			if not Market.isBoard(a) or typeof(b) ~= "string" or not Market.priceOk(d) or typeof(c) ~= "number" or c ~= math.floor(c) or c < 1 or c > 9999 then
				return reply(nil, MWHY.gone)
			end
			local got, doc = marketDoc(a, false)
			local seen = if got then Market.entryById(doc, b) else nil
			if got and not seen and canForce(s) then
				got, doc = marketDoc(a, true)
				seen = if got then Market.entryById(doc, b) else nil
			end
			if not got then
				return reply(nil, MWHY.off)
			elseif not seen or Market.stateOf(seen, now) ~= "selling" or not Market.unpack(seen.it) then
				return reply(nil, MWHY.gone, listing(a, doc))
			elseif seen.u == userId then
				return reply(nil, MWHY.mine)
			elseif c > seen.l then
				return reply(nil, MWHY.count, listing(a, doc))
			elseif TradeLock.paid(s, seen.it) then
				return reply(nil, TradeLock.PAID)
			elseif TradeLock.random(s, seen.it) then
				return reply(nil, TradeLock.RANDOM)
			end
			local cost = d * c
			if h.money < cost then
				return reply(nil, MWHY.money)
			elseif Market.holds(book) >= MARKET.holdMax then
				return reply(nil, MWHY.hold)
			end
			local token = Market.nextToken(book, now)
			h.money -= cost -- 먼저 뺀다(저장소를 기다리는 동안 같은 달돈을 다른 데 쓰지 못한다) — 못 사면 돌려준다
			local wrote, why, entry, after = Store.marketUpdate(a, function(old)
				return Market.txBuy(old, b, userId, c, d, now, token)
			end)
			if not wrote then
				-- 저장소가 답하지 않았다: 다시 읽어, 이 구매가 적혀 있으면 산 것이다 — 반드시 지금의 값으로(fresh). 캐시의 옛 값을 읽으면
				--  적힌 구매를 「못 샀다」로 보고 돈을 돌려줘, 물건은 아무에게도 가지 않고 판 사람은 대금을 받았다(2026-10-27 — 시험 101이 재현)
				local again, doc2 = Store.marketRead(a, true)
				local mineNow = if again then Market.boughtBy(doc2, b, userId, token) else nil
				if mineNow then
					wrote, why, entry, after = true, nil, mineNow, doc2
				end
			end
			if not wrote or why or not entry then
				h.money += cost
				if wrote then
					marketKeep(a, after)
				else
					marketCache[a] = nil
				end
				return reply(nil, why or MWHY.off, listing(a, if wrote then after else doc))
			end
			marketKeep(a, after)
			-- 산 것은 「완료」에 「낙찰」로 들어온다(거기서 수령한다 — 메이플 옥션)
			local row = Market.withUnits(entry.it, c)
			World.notifySold(seen.u, Market.nameOf(row), c) -- 판 사람에게 「팔림」(2026-10-18)
			marketHold(s, row, cost, now)
			saveNow(s) -- 값을 치른 물건은 바로 저장한다
			sendSelf(s)
			local extra = listing(a, after)
			extra.msg = Format.fill(MWORDS.bought, { name = Market.nameOf(row) })
			extra.mine = marketMine(s, now, false)
			return reply(true, nil, extra)
		elseif action == "settle" then
			-- a = 내 것의 번호 · b = 하려는 일: "take" 수령(낙찰) · "collect" 대금 수령 · "back" 판매 취소 / 반환 · "relist" 재등록
			local hd = if typeof(a) == "string" then book.list[a] else nil
			if not hd then
				return reply(nil, MWHY.gone, { mine = marketMine(s, now, false) })
			end
			if hd.hold then
				local ok, why = marketReceive(s, a, hd)
				if not ok then
					return reply(nil, why)
				end
				sendBag(s)
				return reply(true, nil, { msg = Format.fill(MWORDS.taken, { name = Market.nameOf(hd.it) }), mine = marketMine(s, now, false) })
			end
			if b == "collect" then
				local ok, _, r = marketLook(s, a, hd, now, true)
				if not ok then
					return reply(nil, MWHY.off)
				elseif r.state == "selling" then
					-- 아직 팔리는 중: 팔린 만큼의 대금만 받는다
					if r.due <= 0 then
						return reply(nil, MWHY.nothing, { mine = marketMine(s, now, false) })
					end
					local pay, fee = marketCollect(s, hd, r)
					sendSelf(s)
					return reply(true, nil, { msg = Format.fill(MWORDS.paid, { n = Format.comma(pay), fee = Format.comma(fee) }), mine = marketMine(s, now, false) })
				end
			elseif b ~= "back" and b ~= "relist" then
				return reply(nil, MWHY.item)
			end
			local ok, why, out = marketFinish(s, a, hd, now, b == "relist")
			if not ok then
				return reply(nil, why, { mine = marketMine(s, now, false) })
			end
			return reply(true, nil, { msg = marketFinishMsg(hd, out), mine = marketMine(s, now, false) })
		elseif action == "all" then
			-- 모두 받기: 낙찰을 수령하고, 팔린 것의 대금을 받고, 끝난 것(미판매 · 다 팔린 것)을 돌려받는다. 판매 중인 것은 그대로 둔다(대금만 받는다)
			local ids = {}
			for id in book.list do
				table.insert(ids, id)
			end
			table.sort(ids)
			local done, stuck, paid = 0, false, 0
			for _, id in ids do
				local hd = book.list[id]
				if hd and hd.hold then
					if marketReceive(s, id, hd) then
						done += 1
					else
						stuck = true
					end
				elseif hd then
					local ok, _, r = marketLook(s, id, hd, now, true)
					if not ok then
						stuck = true
					elseif r.state == "selling" then
						if r.due > 0 then
							paid += marketCollect(s, hd, r)
							done += 1
						end
					else
						local fine, _, out = marketFinish(s, id, hd, now, false)
						if fine then
							done += 1
							paid += if out then out.pay + out.deposit else 0
						else
							stuck = true
						end
					end
				end
			end
			sendSelf(s)
			sendBag(s)
			local msg = if done == 0 then (if stuck then MWHY.bag else MWORDS.allNone) else Format.fill(if stuck then MWORDS.allPart else MWORDS.allDone, { n = done })
			return reply(done > 0, if done == 0 then msg else nil, { msg = if done > 0 then msg else nil, mine = marketMine(s, now, false), paid = paid })
		end
		return reply(nil, MWHY.item)
	end
	s.marketBusy = true
	saving += 1
	local ok, out = pcall(work)
	saving -= 1
	s.marketBusy = nil
	if not ok then
		warn("[lune] 경매장을 처리하다 오류: " .. tostring(out))
		return reply(nil, MWHY.off)
	end
	return out
end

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
World.PARTY_AGAIN = 10 -- 거절한 사람을 다시 초대할 수 있을 때까지(초) [제가 정한 것]
World.PARTY_RESEND = 45 -- 답이 없던 초대를 같은 사람에게 다시 보낼 수 있을 때까지(초 — 초대가 살아 있는 30초 + 15초) [제가 정한 것]
-- 2026-11-21 플레이어의 의견(사용자 "스크린샷에 파티의견 반영해주고"): 「파티 초대를 같은 서버에 있는 사람이면 다 보낼 수 있게 … 파티원 위치도 표시해 주셨으면」
--  → 초대는 이 서버에 캐릭터로 들어와 있는 사람이면 맵이 달라도 된다(그 전: 같은 맵의 사람만). 주고받지 못하는 곳 = 튜토리얼의 꿈(처음 온 사람에게 모르는 사람의 초대가 뜨지 않게) · 매크로 감옥 [제가 정한 것]
--  멀리서도 보낼 수 있게 된 만큼, 답이 없던 초대를 같은 사람에게 곧바로 되풀이해 띄우지 못하게 PARTY_RESEND초를 둔다(받거나 거절하면 풀린다)
function World.partyShut(s): boolean
	local sc = if s.scene then SCENES.scenes[s.scene] else nil
	return s.scene == nil or Tutorial.isDream(s.scene) or (sc ~= nil and sc.jail == true)
end
-- 이 서버의 사람들(파티 창의 초대 목록 — Party "who"): { id, name, class, level, scene } — 초대를 받을 수 없는 곳의 사람은 뺀다
-- 보는 사람(viewer — 세션)에게 알려 줄 자리: 닫힌 지역의 맵 · 공개하지 않는 보스의 방(shared/lune/ui/partyPlace.luau Place.hidden)은 관리자에게만 — 아니면 false(화면은 빈 글)
function World.placeFor(scene: any, viewer: any): any
	if require(lune.ui.partyPlace).hidden(scene) and not (viewer and viewer.player and not isBot(viewer.player) and Admin.is(viewer.player)) then
		return false
	end
	return scene
end
function World.partyWho(viewer: any)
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
function World.sameParty(a: number, b: number): boolean
	return Party.same(book, a, b)
end
function World.sceneOf(userId: number): string?
	local s = byUser[userId]
	return if s and s.hero then s.scene else nil
end

-- 확인용 가짜 사람(Studio에서만): 다른 사람이 어떻게 보이는지 · 파티가 되는지를 혼자서 본다. 제자리에서 오가며 사냥기를 쓴다
local botN = 0
local onSkill2 = nil :: any
local function addBot(scene: string, x: number, y: number, class: string)
	botN += 1
	local player = { UserId = -botN, Name = "Bot" .. botN }
	bots[player] = true
	local s = { player = player, hero = Hero.new(player.UserId, class), scene = scene, skill = nil, jumped = true, loaded = true, dirty = false, name = "달그림자" .. botN, botHome = x, botDir = 1, botSkill = World.now + 2 }
	Hero.gainXp(s.hero, 20000) -- Lv.10을 넘겨 파티를 맺을 수 있게
	Hero.autoStat(s.hero)
	s.hero.x, s.hero.y = x, y
	sessions[player] = s
	byUser[player.UserId] = s
	sendWho(scene)
	return s
end
local function stepBots(dt: number)
	for player, s in sessions do
		if isBot(player) and s.hero and s.hero.alive then
			local h = s.hero
			if not s.skill or World.now >= s.skill.free then
				h.x += s.botDir * 36 * dt
				h.dir = s.botDir
				if math.abs(h.x - s.botHome) > 40 then
					s.botDir = if h.x > s.botHome then -1 else 1
				end
			end
			if World.now >= s.botSkill then
				s.botSkill = World.now + 2.5
				for id, def in COMBAT.skills do
					if def.who == h.class and def.type == "mob" then
						onSkill2(player, id, 1, h.x, h.y, h.dir)
					end
				end
			end
			if s.botAccept and World.now >= s.botAccept then
				s.botAccept = nil
				local party = Party.accept(book, player.UserId, World.now)
				if party then
					sendParty(party.members)
				end
			end
		end
	end
end

-- 그 장면의 시작 자리로 곧장 옮긴다(확인용 명령 goto · 자동 검사가 쓴다 — 서버 안에서만 부른다). 마을로 돌아갈 때와 같은 길(Revive)로 화면을 바꾼다
function World.jump(player, key: string): boolean
	local s = sessions[player]
	local scene = SCENES.scenes[key]
	if not s or not s.hero or not scene then
		return false
	end
	local from = s.scene
	if not s.hero.alive then
		Hero.revive(s.hero) -- (moveTo와 같다 — 관리 이동으로 쓰러진 사람을 옮겼다)
	end
	place(s, key, scene.spawn.x, scene.spawn.y, true)
	local room = roomOf(s.scene):describe(s.hero.id)
	room.who = roster(s.scene)
	fire("Revive", player, { scene = s.scene, x = s.hero.x, y = s.hero.y, room = room })
	sendSelf(s)
	sendWho(from)
	sendWho(s.scene)
	return true
end

-- 꿈(튜토리얼)을 마친 것으로 하고 사당에서 깨어나게 한다(자동 검사 · 관리 — 2026-10-14). 꿈 밖에 있어도 튜토리얼을 마친 것으로 고친다
function World.wake(player): boolean
	local s = sessions[player]
	if not s or not s.hero then
		return false
	end
	Tutorial.finish(s.hero.tut)
	if s.acct then
		s.acct.tutDone = true
	end
	s.dirty = true
	if Tutorial.isDream(s.scene) then
		return World.jump(player, Tutorial.DATA.exit)
	end
	sendSelf(s)
	return true
end

-- ---------- 관리자(어드민)의 시험용 명령 ----------
--  사용자 2026-10-11: "저만 쓸수있는 어드민용 탭 … 경험치 배율증가, 레벨 조정, 아이템발급 등등 … 누군가 해킹같은거해서 사용도 못해야하고 오직 어드민만 사용할수있어야합니다."
--  올 때마다 보낸 사람의 계정 번호로 관리자인지 다시 가린다(admin.luau). 관리자가 아니면 아무 일도 하지 않고 nil — 무엇이 있는지도 알려 주지 않는다.
--  값은 모두 여기서 범위와 꼴을 다시 본다(클라이언트가 보낸 값을 믿지 않는다). 돌려주는 것: { ok, msg }
local ADMIN_XP = { [1] = true, [2] = true, [5] = true, [10] = true, [50] = true, [100] = true }
local ADMIN_DMG = { [1] = true, [5] = true, [20] = true, [100] = true }
local function wholeIn(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == v and v == math.floor(v) and v >= lo and v <= hi
end
-- 관리자의 이벤트 미리 보기(2026-11-24 밤 — 사용자: "날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해").
--  이벤트 창(메뉴 → 소식 → 이벤트)의 맨 아래 — 관리자에게만 보이는 줄의 날짜 단추가 보낸다(onAdmin "evdate" 날짜 글 · 끄기 = 빈 글 / "evreset" = 이 계정의 이벤트 기록을 지운다).
--  그 관리자의 접속(s.evShift초)에만 걸린다: 계정의 기록 두 개(카운트다운 cd · 겨울 이벤트 wn)에 저장하지 않는 칸 shift를 달아, 그 계정의 셈만 그 날짜로 돈다
--  (다른 사람 · 서버의 시계는 그대로). 그 날짜에 찍은 도장 · 받은 보상 · 버닝은 진짜로 계정에 적힌다 — 본 뒤 「기록 지우기」. 다시 접속하면 꺼져 있다.
--  못 보는 것: 주간 보스의 눈꽃(보스의 보상 셈은 기록 없이 서버의 날짜로 돈다)
function World.evApply(s)
	if s.acct then
		if s.acct.cd then
			s.acct.cd.shift = s.evShift
		end
		if s.acct.wn then
			s.acct.wn.shift = s.evShift
		end
	end
end
function World.eventPreview(s, what: string, a: any)
	local Countdown, Winter = require(lune.sim.countdown), require(lune.sim.winter)
	if not s.acct or not s.hero or s.guest then
		return { ok = false, msg = "캐릭터로 들어온 뒤에 쓴다" }
	end
	local msg
	if what == "evreset" then
		s.acct.cd = Countdown.new()
		s.acct.wn = Winter.new()
		msg = "이 계정의 카운트다운 · 겨울 이벤트 기록을 지웠다"
	else
		local shift = nil
		if typeof(a) == "string" and a ~= "" then
			shift = require(lune.sim.eventTab).shiftOf(a)
			if not shift then
				return { ok = false, msg = "날짜를 읽지 못했다(예: 2026-12-03)" }
			end
		end
		s.evShift = shift
		s.acct.cd = s.acct.cd or Countdown.new()
		s.acct.wn = s.acct.wn or Winter.new()
		msg = if shift then ("이벤트 미리 보기 — %s(이 계정만 · 이 접속 동안)"):format(a) else "이벤트 미리 보기를 껐다"
	end
	World.evApply(s)
	Winter.apply(s.acct.wn, s.hero, s.cid) -- 그 날짜의 버닝 · 사냥 버프 · 프리미엄의 덤을 다시 붙인다(이벤트 밖이면 뗀다)
	s.dirty = true
	return { ok = true, msg = msg }
end

-- 관리자의 이벤트 시험(2026-11-28 사용자: "이벤트로 얻어지는 모든건 내가 어드민기능으로 그냥 획득해볼수 있어야해 그래야 테스트를하니까") — 관리 창 「이벤트」 탭의 단추:
--  wnAll = 겨울 이벤트(상점 · 패스 · 여정 · 버닝)와 크리스마스 선물의 탈것 · 펫 · 꾸밈(데미지 스킨 · 말풍선 · 이름표)을 이 계정에 · 칭호를 이 캐릭터에(가진 것은 건너뛴다)
--  wnCoin = 눈꽃 c개(가방) · wnPass = a "prem"(겨울 패스 프리미엄을 켠다 — 루나를 쓰지 않는다) · "max"(마지막 단계의 점수 — 「받기」로 모두 받아 본다).
--  호출은 onAdmin(Admin.is로 거른 뒤)만 한다. 받은 것은 진짜로 계정에 남는다(이벤트 기록 지우기로는 지워지지 않는 꾸밈 · 탈것까지)
function World.winterAdmin(s, what: string, a: any, c: any)
	local Winter = require(lune.sim.winter)
	local h = s.hero
	if not s.acct or not h or s.guest then
		return { ok = false, msg = "캐릭터로 들어온 뒤에 쓴다" }
	end
	s.acct.wn = s.acct.wn or Winter.new()
	if what == "wnAll" then
		local okX, Xmas = pcall(function()
			return require(lune.sim.xmas)
		end)
		local extra = if okX and typeof(Xmas) == "table" and Xmas.allGoods then Xmas.allGoods() else nil -- (크리스마스 선물 — sim/xmas.luau)
		extra = extra or {}
		for _, g in require(lune.sim.chick).allGoods() do -- (병아리 지원의 펫 · 이름표 · 칭호 — 2026-12-05)
			table.insert(extra, g)
		end
		local rides, looks, titles = Winter.grantAll(s.acct, h, extra)
		s.dirty = true
		saveSoon(s)
		fire("CashGot", s.player, "") -- 화면이 가진 것을 다시 읽는다(가방의 캐시 탭 · 눈꽃 상점)
		if titles > 0 then
			markName(s)
		end
		task.defer(sendWho, s.scene)
		sendSelf(s)
		return { ok = true, msg = ("이벤트 물품을 받았다 — 탈것 · 펫 %d · 꾸밈 %d · 칭호 %d(가진 것은 건너뜀)"):format(rides, looks, titles) }
	elseif what == "wnCoin" then
		if not wholeIn(c, 1, 100000) then
			return { ok = false, msg = "수는 1~100000" }
		end
		local ok, why = Bag.give(h, Winter.DATA.coin.id, c)
		if not ok then
			return { ok = false, msg = why or Bag.FULL }
		end
		s.dirty = true
		sendBag(s)
		sendSelf(s)
		return { ok = true, msg = ("눈꽃 +%d"):format(c) }
	elseif what == "wnPass" then
		local wn = s.acct.wn
		local P = Winter.DATA.pass
		if a == "prem" then
			wn.pass.prem = true
		elseif a == "max" then
			wn.pass.pts = P.steps * P.per
		else
			return { ok = false, msg = "prem · max 가운데 하나" }
		end
		Winter.apply(wn, h, s.cid)
		s.dirty = true
		saveSoon(s)
		sendSelf(s)
		return { ok = true, msg = if a == "prem" then "겨울 패스 프리미엄을 켰다(시험 — 루나를 쓰지 않았다)" else ("겨울 패스 %d단계의 점수로 — 창의 「받기」로 받아 본다"):format(P.steps) }
	end
	return { ok = false, msg = "없는 명령" }
end

-- 관리 창의 밸런스 기록(「DPS」 · 「보스 DPS」)에서 고르는 주(2026-12-04 S614 — 사용자 "보스 dps 무슨 지난주랑 이번주밖에 못봐? 이거 수집해야하는 데이터라고
--  계속 모아야 밸런스패치를하지"): 그 전에는 이번 주 · 지난주 둘만 물었다(저장소에는 모든 주가 남아 있다 — 지우는 곳이 없다).
--  a = 몇 주 전(0 이번 주 · 1 지난주 · … 기록을 모으기 시작한 주 first까지) · -1 = 모든 주(first부터 이번 주까지 합친다) → 주의 목록 · 고른 것(back) · 가장 먼 back
--  (World의 것으로 둔다 — 이 파일의 맨 바깥 local이 200개에 닿아 있다)
--  늘 지난주까지는 고를 수 있다(처음 주가 이번 주여도 — 전의 두 단추와 같게)
function World.logWeeks(a: any, now: number, first: number): ({ number }, number, number)
	local cur = require(lune.sim.weekly).weekOf(now)
	local from = math.min(first, cur - 1)
	local maxBack = cur - from
	if a == -1 or a == "all" then
		local list = {}
		for w = from, cur do
			table.insert(list, w)
		end
		return list, -1, maxBack
	end
	local back = math.clamp(math.floor(tonumber(a) or 0), 0, maxBack)
	return { cur - back }, back, maxBack
end
-- 지난 주의 기록은 더 바뀌지 않는다 → 이 서버가 한 번 읽은 것은 다시 읽지 않는다(모든 주를 합칠 때 저장소를 덜 두드린다 · 이번 주의 것은 늘 새로 읽는다)
World.pastLogs = {} :: { [string]: any }
function World.logRead(name: string, week: number, reader: () -> any): any
	local cur = require(lune.sim.weekly).weekOf(os.time())
	if week < cur and World.pastLogs[name] ~= nil then
		return World.pastLogs[name]
	end
	local doc = reader()
	if doc ~= nil and week < cur then
		World.pastLogs[name] = doc
	end
	return doc
end
-- 고른 주의 말 + 날짜(한국 시각 목요일부터 수요일까지 — 「지난주 · 11-26~12-02」 · 모든 주 = 처음 주의 목요일부터 이번 주의 수요일까지)
function World.weekWord(back: number, first: number): string
	local cur = require(lune.sim.weekly).weekOf(os.time())
	local w1, w2 = if back == -1 then math.min(first, cur - 1) else cur - back, if back == -1 then cur else cur - back
	local da, db = os.date("!*t", w1 * 7 * 86400) :: any, os.date("!*t", (w2 * 7 + 6) * 86400) :: any
	local word = if back == -1 then "모든 주" elseif back == 0 then "이번 주" elseif back == 1 then "지난주" else ("%d주 전"):format(back)
	return ("%s · %02d-%02d~%02d-%02d"):format(word, da.month, da.day, db.month, db.day)
end

local function onAdmin(player, what: string, a: any, b: any, c: any)
	if not Admin.is(player) then
		return nil
	end
	local s = sessions[player]
	if not s or not s.hero then
		return { ok = false, msg = "캐릭터로 들어온 뒤에 쓴다" }
	end
	local h = s.hero
	local function done(msg: string)
		sendSelf(s)
		return { ok = true, msg = msg }
	end
	local function no(msg: string)
		return { ok = false, msg = msg }
	end
	if what == "wnAll" or what == "wnCoin" or what == "wnPass" then
		return World.winterAdmin(s, what, a, c) -- 이벤트 시험(2026-11-28 — 관리 창 「이벤트」 탭)
	end
	if what == "ckOn" or what == "ckDay" or what == "ckOff" then
		-- 병아리 지원의 시험(2026-12-05 S649 — 관리 창 「이벤트」 탭): ckOn = 이 캐릭터를 병아리 캐릭터로(새 기록 — 받은 것도 처음부터) · ckDay = 출석 한 칸(날짜와 상관없이) · ckOff = 기록을 지운다(병아리가 없었던 계정으로 — 모든 캐릭터가 Lv.50 이하면 「새 캐릭터로 시작」 · S650)
		--  받은 펫 · 이름표 · 칭호 · 물건은 진짜로 남는다
		local Chick = require(lune.sim.chick)
		if what == "ckOn" then
			s.acct.ck = Chick.new(s.cid, os.time())
		elseif what == "ckDay" then
			if typeof(s.acct.ck) ~= "table" then
				return no("병아리 기록이 없다 — 먼저 「병아리로」")
			end
			s.acct.ck.an = math.min(Chick.DATA.attend.days, s.acct.ck.an + 1)
		else
			s.acct.ck = false
		end
		Chick.apply(s.acct, h, s.cid)
		s.dirty = true
		saveSoon(s)
		return done(if what == "ckOn" then "이 캐릭터가 병아리 캐릭터가 됐다(시험)" elseif what == "ckDay" then ("병아리 출석 %d칸"):format(s.acct.ck.an) else "병아리 기록을 지웠다")
	end
	if what == "santa" then
		return require(script.Parent.santaRaid).call(s, World.snowDeps()) -- 산타 레이드를 지금 맵에 부른다(2026-12-02 — 관리 창 「이벤트」 탭)
	end
	if what == "evdate" or what == "evreset" then
		local r = World.eventPreview(s, what, a) -- 이벤트 미리 보기(2026-11-24 밤)
		sendSelf(s)
		return r
	end
	if what == "macroList" then
		-- 매크로 확인(2026-10-23): 이 서버의 사람들(의심이 높은 차례) · 최근 일
		local guard = require(script.Parent.macroGuard)
		local rows = guard.list(sessions)
		return { ok = true, msg = ("이 서버의 사람 %d명"):format(#rows), rows = rows, log = guard.log }
	elseif what == "macroFind" or what == "macroTop" or what == "macroWarn" then
		-- 계정마다의 매크로 기록(2026-11-09 사용자: "계정마다 종속된 로그기록이랑 점수를 내가 계속 볼수있어야해 초기화되는게아니라"):
		--  macroFind = a 닉네임 → 그 계정의 기록(이 서버에 있으면 지금의 것 · 아니면 저장된 계정 자료 — sim/macro.luau Macro.recordView) · macroTop = 모든 서버의 「위험 순위」 10 ·
		--  macroWarn = a UserId → 이 서버에 있으면 그 사람에게 경고(채팅창 · 화면 위)
		local guard = require(script.Parent.macroGuard)
		if what == "macroTop" then
			-- 「모든 계정」(2026-11-12 사용자: "접속자 뿐만아니라 비접속자도 내가 지표를 볼수있어야지 … 실시간으로 있는사람만 검사할수있는거잖아"):
			--  순위판 macro(모든 서버 · 나간 사람도 마지막 점수가 남는다 · 10분마다 · 나갈 때)를 점수 높은 차례로 · 지금 접속 중인가(모든 서버의 접속자 목록) · 사람으로 봄
			--  2026-11-13 사용자 "모든계정 누르면 왜 모든계정이 안나오고 11명만나와?" — 전에는 종합 30 넘는 계정만 적고(record.board.min) 50줄만 읽었다:
			--   이제 모든 계정을 적고(min 0) · a = 쪽(1부터) · 쪽마다 page줄 — 그 쪽까지 순위판을 100줄씩 차례로 읽는다(Store.rankWalk) · 이름은 그 쪽의 줄만 읽는다
			local Store = require(script.Parent.store)
			local PER = require(lune.data["macro.generated"]).record.board.page or 12
			local page = if typeof(a) == "number" and a >= 1 then math.floor(a) else 1
			local all, done = Store.rankWalk("macro", page * PER + 1, page == 1)
			local pages = math.max(1, math.ceil(#all / PER))
			page = math.min(page, pages)
			local live = {}
			for _, o in require(script.Parent.adminCmd).list() or {} do
				if o.uid then
					live[o.uid] = true
				end
			end
			local rows = {}
			for i = (page - 1) * PER + 1, math.min(#all, page * PER) do
				local r = all[i]
				local info = Store.rankInfoGet("macro_" .. r.key) or {}
				local uid = tonumber(r.key)
				-- 2026-11-19: 순위판의 수 = 판정의 차례 x 1000 + 참고 점수 · 판정 v(규칙의 판 ver 2가 없으면 이 규칙 전에 적힌 「옛 기록」 — 그 계정이 다시 접속하면 새로 적힌다)
				local _, sc = require(lune.sim.macro).boardRead(r.score)
				table.insert(rows, { i = i, uid = uid, name = info.name or r.key, score = sc, at = info.at, v = if info.ver == 2 and typeof(info.v) == "string" then info.v else "old", on = (uid ~= nil and (live[uid] or byUser[uid] ~= nil)) or false })
			end
			return { ok = true, msg = ("모든 계정 %d명%s"):format(#all, if done then "" else " 넘게"), top = rows, page = page, pages = pages, total = #all, more = not done }
		elseif what == "macroWarn" then
			local target = byUser[a]
			if not target or not target.hero then
				return no("이 서버에 없는 사람이다")
			end
			guard.warn(target, "admin")
			return { ok = true, msg = (target.name or "") .. "에게 경고를 보냈다", record = guard.record(target) }
		end
		local Ban = require(script.Parent.ban)
		local uid, shown = Ban.find(a)
		local byRoblox = false
		if not uid then
			-- 게임 닉네임이 아니면 로블록스 아이디로(2026-12-06 — 디스코드 문의의 「로블록스 아이디」) · 기록의 이름은 그 계정의 첫 캐릭터의 닉네임(아래의 조치가 그 이름으로 찾는다)
			uid, shown = Ban.findRoblox(a)
			if not uid then
				return no(shown)
			end
			byRoblox = true
		end
		local t = byUser[uid]
		if t and t.hero and t.macro then
			return { ok = true, msg = (t.name or shown) .. "(이 서버)" .. (if byRoblox then (" · 로블록스 아이디 %s"):format(shown) else ""), record = guard.record(t) }
		end
		local raw, failed = require(script.Parent.store).loadAccount(uid)
		if failed then
			return no("계정을 읽지 못했다 — 다시 눌러 주세요")
		end
		if byRoblox then
			local first = typeof(raw) == "table" and typeof(raw.chars) == "table" and raw.chars[1]
			if not (typeof(first) == "table" and typeof(first.name) == "string") then
				return no(("로블록스 아이디 %s — 이 게임의 캐릭터가 없다"):format(shown))
			end
			shown = first.name
		end
		local Macro = require(lune.sim.macro)
		local rec = Macro.recordView(Macro.unpack(raw and raw.macro), os.time())
		rec.name, rec.uid, rec.online = shown, uid, false
		return { ok = true, msg = shown .. "(접속하지 않았다 · 저장된 기록)" .. (if byRoblox then (" · 로블록스 아이디 %s"):format(tostring(a)) else ""), record = rec }
	elseif what == "macroAll" then
		-- 모든 서버의 접속자(2026-11-12 사용자: "매크로 점수 내가 같은서버인유저밖에 못봐 모든유저를 확인하고 …") — server adminCmd.luau(MemoryStore · 30초마다 서버마다 적는다)
		--  읽지 못하면(Studio · 장애) 이 서버의 사람만(live = false)
		local AdminCmd = require(script.Parent.adminCmd)
		local rows = AdminCmd.list()
		local live = rows ~= nil
		if not rows then
			rows = {}
			local Macro = require(lune.sim.macro)
			local now0 = os.time()
			for _, o in sessions do
				if o.hero and not o.guest and not isBot(o.player) then
					local tot = o.macro and o.macro.total
					table.insert(rows, { uid = o.player.UserId, n = o.name, l = o.hero.level, s = if tot then tot.score else 0, g = if tot then tot.grade else "none", v = Macro.verdict(tot), m = SCENES.base(o.scene) or o.scene, ch = o.channel or 1,
						j = if o.macro then Macro.jailLeft(o.macro, now0) else 0, rc = require(script.Parent.runeGuard).stage(o) })
				end
			end
			table.sort(rows, function(p1, q1)
				return (p1.s or 0) > (q1.s or 0)
			end)
		end
		do -- 판정의 차례(제재 중 → 확정 1회 → 기계 의심 → 그 밖) · 같으면 참고 점수 높은 차례(2026-11-19)
			local RK = require(lune.sim.macro).VERDICT_RANK
			table.sort(rows, function(p1, q1)
				local a1, b1 = RK[p1.v] or 0, RK[q1.v] or 0
				if a1 ~= b1 then
					return a1 > b1
				end
				return (p1.s or 0) > (q1.s or 0)
			end)
		end
		for _, r in rows do
			r.here = byUser[r.uid] ~= nil -- (이 서버의 사람)
		end
		-- 판(2026-11-13 사용자 "라이브버전에서 사냥시간제한 있는버전인지 없는버전인지 어떻게알아?"): 이 서버가 돌리는 판(game.PlaceVersion — 퍼블리시마다 하나씩 오른다) · 사냥 시간 제한이 켜져 있나
		--  줄마다의 pv = 그 사람이 있는 서버의 판(World.onlinePush) — 옛 판 서버는 다시 시작하기 전까지 옛 코드를 돌린다
		return { ok = true, msg = ("접속 %d명%s"):format(#rows, if live then " · 모든 서버" else " · 이 서버만(모든 서버의 목록을 읽지 못했다)"), all = rows, live = live,
			pv = game.PlaceVersion, hc = SCENES.huntCap ~= nil and SCENES.huntCap.on ~= false }
	elseif what == "guildMaster" then
		-- 길드장 옮기기(2026-12-06 S657 사용자: "길드닉 받고 길드장이 될 캐릭터의 닉네임을 받아야지" — 관리 창 「정지」 탭의 「길드장 옮기기」):
		--  a = 길드 이름 · b = 길드장이 될 캐릭터의 닉네임(비었으면 지금 · 전 길드장만 본다) · c = "back"이면 「되돌리기」(길드 기록의 전 길드장에게) → server guild.luau Guild.adminMaster
		local ok, msg = require(script.Parent.guild).adminMaster(a, b, c == "back")
		return { ok = ok, msg = msg }
	elseif what == "macroAct" then
		-- 한 사람에게 바로(2026-11-12 사용자: "즉시 경고메시지보내고 … 경험치 쿠폰도 지급할수있어야하고 제재도 즉시할수있어야하고 깜빵에 바로 넣을수도있어야하고 날파리를 날릴수도 있어야해"
		--  · "룬의 저주 걸려있는사람 내가 풀어줄수있는기능도"): a = 닉네임 · b = 조치(warn · jail · unjail · fly · uncurse · coupon · ban) · c = 값(감옥의 분 · 쿠폰의 수)
		--  이 서버에 있으면 바로(World.adminApply) · 아니면 조치 상자에 적고 모든 서버에 알린다(adminCmd.luau — 접속하지 않았으면 다음에 들어올 때) ·
		--  쿠폰 = 선물 상자(candy와 같은 길) · 정지 = 정지 탭과 같은 길(ban.luau — Roblox BanAsync)
		local uid, shown = require(script.Parent.ban).find(a)
		if not uid and b == "pass" then
			uid, shown = require(script.Parent.ban).findRoblox(a) -- (영구 패스는 계정에 준다 — 로블록스 아이디로도 · 2026-12-06)
		end
		if not uid then
			return no(shown)
		end
		if b == "pass" then
			-- 영구 패스 주기(2026-12-06 사용자: "이 유저가 드롭률패스를 루나로 살수있는줄알고 루나를 샀는데 … 드롭률패스를 부여할수있어? 루나는 회수안하고 그냥패스지급만"):
			--  c = 패스(drop125 · xp125) · 계정에 「준 패스」로 적는다(sim/cash.luau Cash.givePass — 로블록스의 게임 패스는 남에게 줄 수 없다) · 루나는 건드리지 않는다.
			--  이 서버에 있으면 바로 · 아니면 조치 상자(다른 서버면 곧 · 접속하지 않았으면 다음에 들어올 때)
			local p = typeof(c) == "string" and Cash.product(c)
			if not p or p.kind ~= "pass" then
				return no("모르는 패스다")
			end
			local t = byUser[uid]
			if t and t.hero then
				local ok, msg = World.adminApply(t, "pass:" .. c, player.UserId)
				return { ok = ok, msg = shown .. ": " .. msg .. "(이 서버)", record = if t.macro then require(script.Parent.macroGuard).record(t) else nil }
			end
			if not require(script.Parent.adminCmd).queue(uid, "pass:" .. c, player.UserId, player.UserId) then
				return no("저장소에 적지 못했다 — 다시 눌러 주세요")
			end
			return { ok = true, msg = ("%s: %s — 그 사람의 서버로 보냈다(접속하지 않았으면 다음에 들어올 때)"):format(shown, p.name) }
		elseif b == "ban" or b == "unban" then -- (unban = 정지 풀기 — 2026-12-01: 기록의 조치 줄에서도 푼다 · 정지 탭의 「풀기」와 같은 길)
			return require(script.Parent.ban).run(player, a, b)
		elseif b == "coupon" or b == "rename" then
			-- 쿠폰 = 경험치 쿠폰 · rename = 이름 바꾸기 주문서(2026-11-14 사용자: "내가 LaNu 한테 닉네임 변경권을 보내주면되는거잖아") — 같은 선물 상자 길(그 닉네임의 캐릭터가 받는다)
			local n = if wholeIn(c, 1, 99) then c else 1
			local cid = if b == "rename" then "bm_rename" else "bm_exp"
			local cname = (Items.goods(cid) or {}).name or cid
			local t = byUser[uid]
			if t and t.hero and t.name and Account.nameKey(t.name) == Account.nameKey(shown) and Bag.give(t.hero, cid, n) then
				t.dirty = true
				sendBag(t)
				fire("Megaphone", t.player, Format.fill(require(script.Parent.gifts).WORDS.got, { what = ("%s +%d"):format(cname, n) }))
				return { ok = true, msg = ("%s에게 %s +%d — 바로 가방에(이 서버)"):format(shown, cname, n) }
			end
			local stored, told = require(script.Parent.gifts).send(uid, Account.nameKey(shown), cid, n, os.time())
			if not stored then
				return no("선물 상자에 적지 못했다 — 다시 눌러 주세요")
			end
			return { ok = true, msg = ("%s에게 %s +%d — %s"):format(shown, cname, n, if told then "접속 중이면 곧 · 아니면 다음 접속 때" else "다음 접속 때") }
		elseif b ~= "warn" and b ~= "jail" and b ~= "unjail" and b ~= "fly" and b ~= "unfly" and b ~= "uncurse" and b ~= "trust" and b ~= "untrust" then -- (coupon · rename은 위에서 · trust = 사람 확인 2026-11-19)
			return no("모르는 조치다")
		end
		local t = byUser[uid]
		if t and t.hero then
			local ok, msg = World.adminApply(t, b, c)
			return { ok = ok, msg = shown .. ": " .. msg .. "(이 서버)", record = require(script.Parent.macroGuard).record(t) }
		end
		if not require(script.Parent.adminCmd).queue(uid, b, if typeof(c) == "number" then c else nil, player.UserId) then
			return no("저장소에 적지 못했다 — 다시 눌러 주세요")
		end
		return { ok = true, msg = shown .. ": 그 사람의 서버로 보냈다(접속하지 않았으면 다음에 들어올 때)" }
	elseif what == "macroSend" or what == "macroClear" then
		-- 그 사람에게 지금 문제를 보낸다 · 보상 멈춤과 놓친 기록을 풀어 준다(a = 그 사람의 UserId)
		local target = byUser[a]
		if not target or not target.hero then
			return no("이 서버에 없는 사람이다")
		end
		local guard = require(script.Parent.macroGuard)
		if what == "macroSend" then
			guard.force(target)
			return { ok = true, msg = (target.name or "") .. "에게 매크로 확인을 보냈다" }
		end
		guard.clear(target)
		return { ok = true, msg = (target.name or "") .. "의 보상 멈춤 · 감옥을 풀었다" } -- (감옥 — 2026-11-11: 다음 1초에 잡혀 온 자리로)
	elseif what == "ban" then
		-- 정지(2026-10-26 사용자: "클라 라는 닉네임 유저 찾아서 ip 까지 딴다음에 아예 게임못하게 정지시켜"): a = 닉네임 · b = "find" · "ban" · "unban" — 로블록스의 정지(server/lune/modules/ban.luau)
		return require(script.Parent.ban).run(player, a, b)
	elseif what == "candy" or what == "candyClear" then
		-- 기간 이벤트의 사탕(2026-10-29 사용자: "나 어드민 호박사탕 지급 탭 만들어주고" — 관리 창 「이벤트」 탭): a = 이벤트의 이름표 · b = 받을 사람의 닉네임(""이면 나) · c = 수
		--  나 · 이 서버에 그 캐릭터로 있는 사람 = 바로 가방에 · 그 밖 = 선물 상자(server/lune/modules/gifts.luau — 다른 서버에 있으면 곧 · 접속하지 않았으면 다음에 그 캐릭터로 들어올 때)
		--  candyClear = 내 사탕을 모두 뺀다(모자랄 때를 시험할 때)
		local e = require(lune.sim.event).def(a)
		if not e then
			return no("없는 이벤트다")
		end
		local cid = e.candy.id
		local cname = (Items.goods(cid) or {}).name or cid
		if what == "candyClear" then
			local had = Bag.count(h, cid)
			if had > 0 then
				Bag.take(h, cid, had)
			end
			s.dirty = true
			sendBag(s)
			return done(("%s %d개를 뺐다"):format(cname, had))
		end
		local Gifts = require(script.Parent.gifts)
		if not wholeIn(c, 1, Gifts.MAX) then
			return no(("수는 1~%d"):format(Gifts.MAX))
		end
		local name = if typeof(b) == "string" then string.gsub(string.gsub(b, "^[ 	]+", ""), "[ 	]+$", "") else ""
		if name == "" or Account.nameKey(name) == Account.nameKey(s.name or "") then
			local ok, why = Bag.give(h, cid, c)
			if not ok then
				return no(why or Bag.FULL)
			end
			s.dirty = true
			sendBag(s)
			return done(("나에게 %s +%d"):format(cname, c))
		end
		local uid, shown = require(script.Parent.ban).find(name)
		if not uid then
			return no(shown)
		end
		local t = byUser[uid]
		if t and t.hero and t.name and Account.nameKey(t.name) == Account.nameKey(shown) and Bag.give(t.hero, cid, c) then
			t.dirty = true
			sendBag(t)
			fire("Megaphone", t.player, Format.fill(Gifts.WORDS.got, { what = ("%s +%d"):format(cname, c) }))
			return { ok = true, msg = ("%s에게 %s +%d — 바로 들어갔다(이 서버)"):format(t.name, cname, c) }
		end
		local stored, told = Gifts.send(uid, Account.nameKey(shown), cid, c, os.time())
		if not stored then
			return no("선물 상자에 적지 못했다 — 다시 눌러 주세요")
		end
		return { ok = true, msg = ("%s에게 %s +%d — %s"):format(shown, cname, c, if told then "접속 중이면 곧 · 아니면 다음 접속 때" else "다음 접속 때(다른 서버에 알리지 못했다)") }
	elseif what == "dupfixLook" then
		-- 상자 판매 바로잡기 조회(2026-11-10 — 관리 창 「뽑기 보상」의 「조회」): a = 닉네임(비우면 나). 그 계정의 상자마다 산 수(로블록스 판매 기록 — modules/dupfixBuys.luau) ·
		--  돌려줄 안 연 상자 · 보관함에 남은 안 연 상자 · 선택 상자 · 바로잡기를 했는가 — 보기만 한다(바로잡기는 그 사람의 계정을 읽을 때 CashServer.boxReset)
		local name = if typeof(a) == "string" then string.gsub(string.gsub(a, "^[ 	]+", ""), "[ 	]+$", "") else ""
		local uid, shown = player.UserId, s.name or ""
		if name ~= "" and Account.nameKey(name) ~= Account.nameKey(s.name or "") then
			uid, shown = require(script.Parent.ban).find(name)
			if not uid then
				return no(shown)
			end
		end
		local t = byUser[uid]
		local acct = if t and t.acct and t.loaded then t.acct else nil
		if not acct then
			local okLoad, data = pcall(Store.loadAccount, uid)
			local okUnpack, got = pcall(Account.unpack, if okLoad then data else nil)
			acct = if okLoad and okUnpack then got else nil
		end
		if not acct then
			return no("그 계정을 읽지 못했다 — 다시 눌러 주세요")
		end
		-- (2026-11-10 상자 판매 바로잡기부터: 상자마다 산 수 · 돌려줄 안 연 상자(산 수 + 3) · 선택 상자 1 · 바로잡기를 했는가 · 보관함에 남은 안 연 상자 · 선택 상자)
		local DATA = require(script.Parent.dupfixBuys)
		local buy = DATA.buys[uid]
		local lines = {}
		local ids = {}
		for bid, n in (buy or {}) do
			if typeof(n) == "number" then
				table.insert(ids, bid)
			end
		end
		table.sort(ids)
		local inBox = {}
		for _, e in acct.bm.box do
			inBox[e.id] = e.n
		end
		for _, bid in ids do
			table.insert(lines, ("%s — 산 %d · 안 연 상자 %d · 선택 상자 1 · 보관함에 남음 %d · %d"):format((Cash.product(bid) or {}).name or bid, buy[bid], buy[bid] + Cash.RESET_PLUS, inBox["bm_box_" .. bid] or 0, inBox["bm_pick_" .. bid] or 0))
		end
		local did = (acct.bm.boxReset or 0) >= (DATA.reset or 1)
		table.insert(lines, if not buy then "바로잡기: 대상 아님" elseif did then "바로잡기: 했음" else "바로잡기: 아직(다음 접속 때 저절로)")
		return { ok = true, msg = ("%s(계정 %d) — %s"):format(shown, uid, if buy then "판매 기록에 상자 있음" else "판매 기록에 상자 없음"), lines = lines }
	elseif what == "dupfix" then
		-- 겹침 보상 보내기(2026-11-10 사용자: "이미 샀는데 증발된사람들한테 소급적용 해줘야해" — 관리 창 「보상」 탭): a = 뽑기 상자 · b = 닉네임 · c = 횟수(1~Cash.DUPFIX_MAX).
		--  달빛 상점의 선물 상자(Store.bmGiftAdd)에 "dupfix:<상자>:<횟수>"를 넣는다 → 그 계정이 있는 서버가 받아 저장(이 서버면 다음 1초 · 다른 서버면 곧 · 접속하지 않았으면 다음 접속 때 — cash.luau claimGifts).
		--  나에게도 보낼 수 있다(시험해 볼 때)
		if typeof(a) ~= "string" or not Cash.dupfixOf(Cash.dupfixKey(a, 1)) then
			return no("없는 상자다")
		elseif not wholeIn(c, 1, Cash.DUPFIX_MAX) then
			return no(("횟수는 1~%d"):format(Cash.DUPFIX_MAX))
		end
		local name = if typeof(b) == "string" then string.gsub(string.gsub(b, "^[ 	]+", ""), "[ 	]+$", "") else ""
		local uid, shown = player.UserId, s.name or ""
		if name ~= "" and Account.nameKey(name) ~= Account.nameKey(s.name or "") then
			uid, shown = require(script.Parent.ban).find(name)
			if not uid then
				return no(shown)
			end
		end
		local rid = ("fix%d_%d_%d"):format(os.time(), uid, math.random(1, 999999))
		if not Store.bmGiftAdd(uid, { k = Cash.dupfixKey(a, c), rid = rid, from = "운영자", to = shown, at = os.time() }) then
			return no("선물 상자에 적지 못했다 — 다시 눌러 주세요")
		end
		CashServer.ping(uid)
		return { ok = true, msg = ("%s에게 「%s」 겹침 보상 %d번 — 접속 중이면 곧 · 아니면 다음 접속 때"):format(shown, (Cash.product(a) or {}).name or a, c) }
	elseif what == "dps" then
		-- 길드 보스 기록(2026-11-25 — 관리 창 「DPS」 탭): a = 주(0 이번 주 · 1 지난주) · b = 직업 · c = 쪽. 다섯 직업의 요약 + 그 직업의 줄들(전투력 높은 차례)
		local DpsLog = require(lune.sim.dpsLog)
		if not Store.dpsGet then
			return no("기록을 읽지 못했다")
		end
		-- (2026-12-04 S614: a = 몇 주 전 · -1 모든 주 — logWeeks)
		local weeks, back, maxBack = World.logWeeks(a, os.time(), DpsLog.FIRST)
		local class = if typeof(b) == "string" and CLASSES.classes[b] then b else CLASSES.order[1]
		local sum, rows, pages, page, total = {}, {}, 1, 1, 0
		for _, id in CLASSES.order do
			local list = {}
			for _, wk in weeks do
				local doc = World.logRead(("dps_%d_%s"):format(wk, id), wk, function()
					return Store.dpsGet(wk, id)
				end)
				if doc == nil then
					return no("기록을 읽지 못했다 — 잠시 뒤에 다시")
				end
				table.insert(list, { week = wk, doc = doc })
			end
			local doc = if #list == 1 then list[1].doc else DpsLog.merge(list)
			sum[id] = DpsLog.summary(doc)
			total += sum[id].n
			if id == class then
				rows, pages, page = DpsLog.page(doc, c)
			end
		end
		return { ok = true, msg = ("%s 길드 보스 기록 %d개"):format(World.weekWord(back, DpsLog.FIRST), total), dps = { back = back, maxBack = maxBack, class = class, sum = sum, rows = rows, pages = pages, page = page } }
	elseif what == "stat" then
		-- 밸런스 근거(2026-11-29 — 관리 창 「DPS」 탭의 「인구」 · 「레벨 시간」 · shared sim/statLog.luau): a = 주(0 이번 주 · 1 지난주) · b = "act" | "lvt"
		local Stat = require(lune.sim.statLog)
		if not Store.logGet then
			return no("기록을 읽지 못했다")
		end
		-- (2026-12-04 S614: a = 몇 주 전 · -1 모든 주 — 「인구」는 주마다 센 사람의 합 = 캐릭터 x 주)
		local weeks, back, maxBack = World.logWeeks(a, os.time(), Stat.FIRST)
		local view = if b == "lvt" then "lvt" else "act"
		local docs = {}
		for _, wk in weeks do
			local name = if view == "lvt" then Stat.lvtName(wk) else Stat.actName(wk)
			local doc = World.logRead(name, wk, function()
				return Store.logGet(name)
			end)
			if doc == nil then
				return no("기록을 읽지 못했다 — 잠시 뒤에 다시")
			end
			table.insert(docs, doc)
		end
		local doc = if #docs == 1 then docs[1] else Stat.merge(view, docs)
		local rows = if view == "lvt" then Stat.lvtView(doc, CLASSES.order) else Stat.actView(doc, CLASSES.order)
		local total = 0
		for _, id in CLASSES.order do
			total += if view == "lvt" then rows[id].total.n else rows[id].total
		end
		local msg = if view == "lvt" then ("레벨업 %d번(%s)") else ("논 캐릭터 %d명(%s)")
		return { ok = true, msg = msg:format(total, World.weekWord(back, Stat.FIRST)), stat = { back = back, maxBack = maxBack, view = view, rows = rows } }
	elseif what == "boss" then
		-- 레이드 보스 기록(2026-11-29 — 관리 창 「보스 DPS」 탭 · shared sim/bossLog.luau): a = 주(0 이번 주 · n 몇 주 전 · -1 모든 주 — S614) · b = "보스|난이도|직업"(직업이 비면 요약) · c = 쪽.
		--  판의 숫자(도전 · 격파 · 시간 · 쓰러짐 · 인원 · 직업) + 다섯 직업의 요약(가장 큰 스킬의 몫) — 직업을 고르면 그 직업의 줄들(전투력 높은 차례)과 스킬의 몫
		local BossLog = require(lune.sim.bossLog)
		local Weekly = require(lune.sim.weekly)
		local DpsLog = require(lune.sim.dpsLog)
		if not Store.logGet then
			return no("기록을 읽지 못했다")
		end
		-- (2026-12-04 S614: a = 몇 주 전 · -1 모든 주 — 판의 숫자는 더하고 · 줄은 주마다의 줄 그대로 · 스킬의 몫은 피해를 더해서)
		local weeks, back, maxBack = World.logWeeks(a, os.time(), BossLog.FIRST)
		local bs, ms, cs = string.match(if typeof(b) == "string" then b else "", "^([%w_]*)|([%w_]*)|([%w_]*)$")
		local boss = if bs and Weekly.boss(bs) then bs else Weekly.DATA.bosses[1].id
		local mode = if ms and table.find(Weekly.MODES, ms) then ms else Weekly.MODES[1]
		local class = if cs and CLASSES.classes[cs] then cs else nil
		local function readName(name: string, wk: number)
			return World.logRead(name, wk, function()
				return Store.logGet(name)
			end)
		end
		local runs = {}
		for _, wk in weeks do
			local one = readName(BossLog.runName(wk, boss, mode), wk)
			if one == nil then
				return no("기록을 읽지 못했다 — 잠시 뒤에 다시")
			end
			table.insert(runs, one)
		end
		local run = if #runs == 1 then runs[1] else BossLog.mergeRuns(runs)
		local sum, top, rows, pages, page, sk = {}, {}, {}, 1, 1, {}
		for _, id in CLASSES.order do
			local list = {}
			for _, wk in weeks do
				local one = readName(BossLog.docName(wk, boss, mode, id), wk)
				if one == nil then
					return no("기록을 읽지 못했다 — 잠시 뒤에 다시")
				end
				table.insert(list, { week = wk, doc = one })
			end
			local doc = if #list == 1 then list[1].doc else BossLog.mergeDocs(list)
			sum[id] = DpsLog.summary(doc)
			top[id] = BossLog.shares(doc, 1)[1]
			if id == class then
				rows, pages, page = DpsLog.page(doc, c, BossLog.PER)
				sk = BossLog.shares(doc, 6)
			end
		end
		local rv = BossLog.runView(run)
		local bname = (Weekly.boss(boss) :: any).name
		return { ok = true, msg = ("%s · %s · %s · 격파 %d판"):format(World.weekWord(back, BossLog.FIRST), bname, if mode == "hard" then "하드" else "노말", rv.clears), boss = { back = back, maxBack = maxBack, boss = boss, mode = mode, class = class, run = rv, sum = sum, top = top, rows = rows, pages = pages, page = page, sk = sk } }
	elseif what == "census" then
		-- 직업별 인구(2026-11-21): 이 판 이후 접속한 캐릭터의 직업마다의 수(세계 기록 census — World.censusOf)
		local rec = if Store.censusGet then Store.censusGet() else nil
		if typeof(rec) ~= "table" then
			return { ok = false, msg = "기록을 읽지 못했다 — 잠시 뒤에 다시" }
		end
		local parts, total = {}, 0
		for _, id in CLASSES.order do
			local n = (rec.n and rec.n[id]) or 0
			total += n
			table.insert(parts, ("%s %d"):format(CLASSES.classes[id].name, n))
		end
		return { ok = true, msg = ("%s · 모두 %d(%s부터 접속한 캐릭터)"):format(table.concat(parts, " · "), total, if rec.since then os.date("!%m-%d", rec.since + 9 * 3600) else "오늘"), census = rec.n or {} }
	elseif what == "megaphone" then
		-- 확성기(2026-10-21 사용자: "모든 서버에 확성기로 말할수있나? 어드민기능으로 확성기같은게 필요한데") — 글을 거른 뒤 모든 서버의 모두에게(server/lune/modules/megaphone.luau)
		local ok, msg = require(script.Parent.megaphone).send(player, a, os.time())
		return { ok = ok, msg = msg }
	elseif what == "title" then
		-- 칭호를 내 캐릭터에 넣어 보기 · 모두 빼기(2026-10-26 사용자: "나 어드민으로 껴볼수있게 해야지 난디자인을 봐야하는데"): a = 칭호의 이름표(받고 바로 단다) · ""(가진 칭호를 모두 뺀다).
		--  세계 기록(1위 · 열 사람)은 건드리지 않는다 — 이 캐릭터에만. 방 사람들의 이름표에도 바로
		local Titles = require(lune.sim.titles)
		if a == "" then
			-- 모두 뺀다 — 운영자 칭호(rule admin)는 갖고 있되 떼기만 한다(빼도 1초 뒤에 서버가 다시 넣어 달아 버린다)
			for id in h.titles do
				local t = Titles.def(id)
				if not (t and t.rule == "admin") then
					h.titles[id] = nil
				end
			end
			h.title = nil
		elseif Titles.def(a) then
			Titles.give(h, a)
			Titles.wear(h, a)
		else
			return no("없는 칭호다")
		end
		s.dirty = true
		sendWho(s.scene)
		return done(if a == "" then "칭호를 모두 뺐다" else ("「%s」를 달았다"):format(Titles.def(a).name))
	elseif what == "rankMounts" then
		-- 순위 사슴(백금 · 실버 · 동색 — free max · max2 · max3) 넣어 보기 · 빼기(2026-10-26 사용자: "그리고 나도 볼수있어야지"): 내 계정에만 · 바로 저장 · 가방 「캐시」 탭과 방 사람들의 화면을 고친다
		if a ~= "give" and a ~= "take" then
			return no("모르는 일이다")
		end
		local c = s.acct.bm
		local n = 0
		for _, id in CashServer.rankMounts() do
			if a == "give" and not c.mounts[id] then
				c.mounts[id] = true
				n += 1
			elseif a == "take" and c.mounts[id] then
				c.mounts[id] = nil
				n += 1
				if c.mount == id then
					c.mount = false -- 고른 탈것이었으면 고르지 않은 것으로(타고 있었으면 내린다 — 탄 동안인지는 bm.mount를 본다)
				end
			end
		end
		if not saveNow(s) then
			return no("저장하지 못했다 — 다시 눌러 주세요")
		end
		fire("CashGot", player, "")
		sendWho(s.scene)
		return done(if a == "give" then ("순위 사슴 %d마리를 넣었다(가방 「캐시」 탭)"):format(n) else ("순위 사슴 %d마리를 뺐다"):format(n))
	elseif what == "coupons" then
		-- 쿠폰 기록 지우기(내 계정 — 쿠폰을 처음 넣는 것부터 다시 해 볼 때 · 2026-10-21): 쓴 쿠폰 · 쿠폰 펫 · 쿠폰 탈것을 지우고 바로 저장 · 화면과 같은 맵의 사람들에게 알린다
		local codes, pets = CashServer.resetCoupons(s.acct)
		if not saveNow(s) then
			return no("저장하지 못했다 — 다시 눌러 주세요")
		end
		fire("CashGot", player, "") -- 화면이 가진 것을 다시 읽는다(가방의 캐시 탭)
		sendWho(s.scene) -- 꺼내 둔 쿠폰 펫 · 타고 있던 쿠폰 탈것이 사라진다
		return done(("쿠폰 기록 %d개 · 쿠폰 펫 · 탈것 %d개를 지웠다"):format(codes, pets))
	elseif what == "xp" then
		if not ADMIN_XP[a] then
			return no("없는 배율이다")
		end
		h.xpBoost = if a == 1 then nil else a
		return done(("경험치 x%d"):format(a))
	elseif what == "dmg" then
		if not ADMIN_DMG[a] then
			return no("없는 배율이다")
		end
		h.dmgBoost = if a == 1 then nil else a
		return done(("피해 x%d"):format(a))
	elseif what == "god" then
		h.god = a == true or nil
		return done(if h.god then "무적을 켰다" else "무적을 껐다")
	elseif what == "heal" then
		local wasDown = not h.alive
		if wasDown then
			Hero.revive(h)
		end
		h.hp = h.maxHp
		if wasDown then
			-- 쓰러져 있었다: 화면도 일으킨다(소생을 받았을 때와 같은 알림 — 이것이 없으면 화면은 쓰러진 채 남아 움직이지도 문을 지나지도 못한다)
			fire("Raise", player, { hp = h.hp })
			sendWho(s.scene)
			sendParty(Party.members(book, player.UserId))
		end
		return done(if wasDown then "일으키고 체력을 채웠다" else "체력을 채웠다")
	elseif what == "level" then
		if not wholeIn(a, 1, N.LEVEL_CAP) then
			return no(("레벨은 1~%d"):format(N.LEVEL_CAP))
		end
		Hero.setLevel(h, a)
		fire("Quests", player, Quests.view(h.quests))
		sendWho(s.scene)
		return done(("Lv.%d · %d차(능력치 · 스킬은 다시 찍는다)"):format(h.level, h.job))
	elseif what == "job" then
		if not wholeIn(a, 1, #CLASSES.jobs) then
			return no("없는 차수다")
		elseif h.level < CLASSES.jobs[a].lv then
			return no(("%d차는 Lv.%d부터 — 레벨을 먼저 올린다"):format(a, CLASSES.jobs[a].lv))
		end
		Hero.setLevel(h, h.level, a)
		fire("Quests", player, Quests.view(h.quests))
		sendWho(s.scene)
		return done(("%d차(스킬은 다시 찍는다)"):format(h.job))
	elseif what == "skills" then
		if a == "max" then
			Hero.maxSkills(h)
			return done("열린 차수의 스킬을 모두 마스터했다")
		elseif a == "reset" then
			Hero.resetSkills(h)
			return done("스킬을 되돌렸다(포인트를 다시 쓴다)")
		end
		return no("모르는 일이다")
	elseif what == "stats" then
		if a ~= "reset" then
			return no("모르는 일이다")
		end
		Hero.resetStats(h)
		return done("능력치를 되돌렸다(점수를 다시 찍는다)")
	elseif what == "money" then
		if not wholeIn(a, 1, 100000000) then
			return no("달돈은 1~1억")
		end
		h.money = math.min(h.money + a, 2000000000)
		return done(("달돈 +%d"):format(a))
	elseif what == "dust" then
		if not wholeIn(a, 1, 1000000) then
			return no("달가루는 1~100만")
		end
		h.dust = math.min(h.dust + a, 100000000)
		sendBag(s)
		return done(("달가루 +%d"):format(a))
	elseif what == "gear" then
		-- 그 단계의 장비 한 벌(무기 + 방어구 넷 — 내 직업의 것): a = 단계 · b = 성능(1 낡은 ~ 5 빼어난) · c = 별
		if typeof(a) ~= "number" or not table.find(Items.data.STAGES, a) then
			return no("없는 단계다")
		elseif not wholeIn(b, 1, #Items.data.QUALITY) then
			return no("없는 성능이다")
		elseif not wholeIn(c, 0, Items.starCap(a)) then
			return no(("그 단계의 별은 0~%d"):format(Items.starCap(a)))
		elseif Bag.free(h) < #Items.data.GEAR then
			return no(("가방의 장비 칸이 %d칸 비어 있어야 한다"):format(#Items.data.GEAR))
		end
		for _, slot in Items.data.GEAR do
			local it = Items.make(slot, a, b, h.class)
			it.star = c
			Bag.add(h, it)
		end
		sendBag(s)
		return done(("Lv.%d 장비 한 벌(%s · 별 %d)"):format(a, Items.data.QUALITY[b].name, c))
	elseif what == "goods" then
		-- 소비 · 기타 아이템: a = 그 아이템의 이름표 · b = 수
		local goods = if typeof(a) == "string" then Items.goods(a) else nil
		if not goods then
			return no("없는 아이템이다")
		elseif not wholeIn(b, 1, 999) then
			return no("수는 1~999")
		end
		local ok, why = Bag.give(h, goods.id, b)
		if not ok then
			return no(why or "가방에 넣지 못했다")
		end
		Hero.syncQuests(h)
		fire("Quests", player, Quests.view(h.quests))
		sendBag(s)
		return done(("%s +%d"):format(goods.name, b))
	elseif what == "rare" then
		-- 주간 보스의 이름 붙은 장비의 확률(%)을 시험할 때(2026-10-27 사용자 "나는 이런 희귀아이템 확률조절해서 테스트할수있게해줘"): 이 세션에만 · 저장하지 않는다.
		--  이 사람이 든 파티의 격파에만 걸린다(격파로 적힌 사람 가운데 누구라도 걸어 두었으면 그 가운데 가장 큰 값) · 0 = 설계의 값
		if typeof(a) ~= "number" or a ~= a or a < 0 or a > 100 then
			return no("0 ~ 100%")
		end
		s.rareTest = if a > 0 then a else nil
		return done(if a > 0 then ("희귀 장신구 확률 %d%%(내가 든 파티의 격파에만)"):format(a) else "희귀 장신구 확률: 설계의 값")
	elseif what == "box" then
		-- 보상의 방을 바로 열어 본다(2026-10-28): 첫 주간 보스 · 노말 · 하드 — 나 혼자 · 이번 주의 격파를 적지 않는다 · 상자의 보상은 진짜로 들어온다(관리자의 계정)
		local Weekly = require(lune.sim.weekly)
		local mode = if a == "hard" then "hard" else "normal"
		local b = Weekly.DATA.bosses[1]
		if not b or not h.alive then
			return no("쓰러져 있다")
		end
		World.openBoxFor({ s }, b.id, mode, { [h.id] = true }, Cash.dropMul(h), s.rareTest)
		return done(("보상의 방(%s)"):format(Weekly.DATA.modes[mode].name))
	elseif what == "fly" then
		-- 매크로 방지 날파리를 지금 나에게(2026-10-28 — 매크로로 보일 때를 기다리지 않고 본다): 사냥터에서만
		if not require(script.Parent.macroGuard).huntScene(s.scene) then
			return no("사냥터에서만 부를 수 있다")
		elseif not h.alive then
			return no("쓰러져 있다")
		elseif not roomOf(s.scene):sendFly(h) then
			return no("이미 날파리가 쫓고 있다")
		end
		fire("Fly", player)
		return done("날파리를 불렀다")
	elseif what == "unique" then
		-- 이름 붙은 장비를 바로 받는다(끼워 보기 · 강화해 보기 — 2026-10-27)
		local Items_ = require(lune.sim.items) -- (지역 이름의 한도 — 여기서 부른다)
		if not Items_.unique(a) then
			return no("모르는 이름표다")
		elseif Bag.free(h, "gear") < 1 then
			return no("가방의 장비 칸이 한 칸 비어 있어야 한다")
		end
		local it = Items_.makeUnique(a)
		Bag.add(h, it)
		s.dirty = true
		sendBag(s)
		return done(("「%s」를 가방에"):format(Items_.name(it)))
	elseif what == "week" then
		-- 주간 보스를 바로 해 볼 때(2026-10-27 그림자 사수 — 10-24에 「보스」 탭과 같이 뺀 것을 하나만 다시): 그 보스 퀘스트와 그 앞의 메인을 끝낸 것으로 ·
		--  레벨이 노말 입장보다 낮으면 올린다 · 이번 주 격파 기록을 지운다 · 보스의 문 앞으로 옮긴다
		local Weekly = require(lune.sim.weekly) -- (지역 이름의 한도 — 여기서 부른다)
		local b0 = Weekly.boss(a)
		if not b0 then
			return no("모르는 보스다")
		end
		local q = Quests.def(b0.quest)
		local cur = q and q.after and Quests.def(q.after)
		while cur do
			h.quests[cur.id] = { done = true, c = {} }
			cur = cur.after and Quests.def(cur.after)
		end
		h.quests[b0.quest] = { done = true, c = {} }
		if h.level < b0.normal.need then
			Hero.setLevel(h, b0.normal.need)
		end
		-- 출현을 기다리는 보스(2026-11-05 용암 거인): Studio에서는 이 서버의 출현을 지금으로 당긴다(시험 — 저장소에 적지 않는다). 라이브에서는 당기지 않는다(퍼블리시하면 모두에게 1시간 뒤)
		if b0.reveal and World.studio then
			local Reveal = require(lune.sim.reveal)
			Reveal.at[b0.id] = math.min(Reveal.at[b0.id] or math.huge, os.time())
		end
		h.rift = h.rift or {}
		if h.rift.week then
			h.rift.week[b0.id] = nil
		end
		s.dirty = true
		Hero.syncQuests(h)
		fire("Quests", player, Quests.view(h.quests))
		local dsc = SCENES.scenes[b0.door.scene]
		local dy = dsc.spawn.y
		for _, p in dsc.portals do
			if p.weekly == b0.id then
				dy = p.y
			end
		end
		moveTo(s, b0.door.scene, b0.door.x - 30, dy)
		sendSelf(s)
		return done(("「%s」의 문 앞으로 — 보스 퀘스트 끝냄 · 이번 주 기록 지움"):format(b0.name))
	elseif what == "awaken" then
		-- 각성기를 바로 써 볼 때(2026-11-15 사용자 "각성퀘스트를 어떻게 마친것으로하는데?"): 각성 퀘스트(윤슬 호수 메인 「계승의 시련」)와 그 앞의 메인을 끝낸 것으로 ·
		--  레벨이 150보다 낮으면 150 · 4차로(제가 정한 것) · 각성기를 배우고 퀵슬롯의 빈 칸(PC · 폰)에 놓는다
		local Aw = require(lune.sim.awaken)
		local q = Aw.QUEST and Quests.def(Aw.QUEST)
		if not q then
			return no("각성 퀘스트가 없다")
		end
		local cur = q.after and Quests.def(q.after)
		while cur do
			h.quests[cur.id] = { done = true, c = {} }
			cur = cur.after and Quests.def(cur.after)
		end
		h.quests[q.id] = { done = true, c = {} }
		if h.level < Aw.LV then
			Hero.setLevel(h, Aw.LV, 4)
		end
		Aw.grant(h)
		Hero.slotAwaken(h)
		s.dirty = true
		Hero.syncQuests(h)
		fire("Quests", player, Quests.view(h.quests))
		sendSelf(s)
		local aw = CLASSES.classes[h.class] and CLASSES.classes[h.class].awaken
		local name = (aw and aw.name) or "각성기"
		return done(("「%s」을 끝낸 것으로 — 각성기 「%s」를 배웠다(퀵슬롯의 빈 칸에)"):format(q.name, name))
	elseif what == "quests" then
		-- to = 그 메인 퀘스트를 받은 것으로 한다(그 앞의 메인들은 끝낸 것으로 · 레벨이 모자라면 그 레벨로) — 스토리 보스처럼 이야기의 뒤쪽을 바로 해 볼 때(예: quests to r1m7)
		if a == "to" then
			local def = Quests.def(b)
			if not def or def.kind ~= "main" then
				return no("메인 퀘스트의 이름표를 적는다(예: r1m7)")
			end
			if h.level < def.lv then
				Hero.setLevel(h, def.lv)
			end
			local cur = def
			while cur and cur.after do
				h.quests[cur.after] = { done = true, c = {} }
				cur = Quests.def(cur.after)
			end
			h.quests[def.id] = { done = false, c = {} }
			s.dirty = true
			Hero.syncQuests(h)
			fire("Quests", player, Quests.view(h.quests))
			sendWho(s.scene)
			return done(("「%s」을 받은 것으로 했다(앞의 메인은 끝낸 것으로)"):format(def.name))
		end
		-- 하는 중인 퀘스트의 할 일을 모두 채운다(잡기 · 살펴보기는 숫자를, 모으기는 그 물건을)
		if a ~= "fill" then
			return no("모르는 일이다")
		end
		local n = 0
		for _, id in Quests.active(h.quests) do
			local def, st = Quests.def(id), h.quests[id]
			for i, step in def.steps do
				if (st.c[i] or 0) < step.n then
					if step.type == "gather" and step.item then
						Bag.give(h, step.item, step.n - Bag.count(h, step.item))
					else
						st.c[i] = step.n
					end
					n += 1
				end
			end
		end
		Hero.syncQuests(h)
		fire("Quests", player, Quests.view(h.quests))
		sendBag(s)
		return done(("할 일 %d개를 채웠다 — 돌려주러 간다"):format(n))
	elseif what == "market" then
		-- 경매장을 혼자서 해 볼 때: 「시험 판매자」의 물건 셋(내 직업의 무기 · 모자 · 물약)을 올린다(fill) · 그 물건들을 모두 치운다(clear).
		--  판 사람이 없는 줄(번호 0)이라 사도 대금은 아무에게도 가지 않는다. 물건을 만들어 내는 일이니 관리자만 — 위에서 계정 번호로 가렸다
		local now = os.time()
		if a == "fill" then
			local stage = Items.stageOf(h.level)
			local weapon = Items.make("weapon", stage, 4, h.class)
			weapon.star = math.min(3, Items.starCap(stage))
			local potion = Items.potionFor(h.level)
			local rows = { { Market.pack(weapon), 1000 }, { Market.pack(Items.make("hat", stage, 3)), 300 } }
			if potion then
				table.insert(rows, { { g = potion.id, n = math.min(10, potion.stack) }, 500 })
			end
			local n = 0
			for i, r in rows do
				local board = Market.boardOf(r[1])
				if board then
					local entry = Market.entry(("0_%d_%d"):format(now, i), 0, "시험 판매자", r[1], r[2], MARKET.hours[1], now)
					local wrote, why = Store.marketUpdate(board, function(old)
						return Market.txList(old, entry, now)
					end)
					if wrote and not why then
						n += 1
					end
					marketCache[board] = nil
				end
			end
			return { ok = n > 0, msg = ("경매장에 시험 물건 %d개를 올렸다"):format(n) }
		elseif a == "clear" then
			local n = 0
			for _, board in Market.boards() do
				local wrote, removed = Store.marketUpdate(board, function(old)
					return Market.txPurge(old, 0, now)
				end)
				if wrote and typeof(removed) == "number" then
					n += removed
				end
				marketCache[board] = nil
			end
			return { ok = true, msg = ("경매장의 시험 물건 %d개를 치웠다"):format(n) }
		end
		return no("모르는 일이다")
	elseif what == "goto" then
		if typeof(a) ~= "string" or not SCENES.scenes[a] then
			return no("없는 맵이다")
		elseif not h.alive then
			return no("쓰러져 있다 — 먼저 체력을 채운다")
		end
		s.skill = nil
		World.jump(player, a)
		sendParty(Party.members(book, player.UserId))
		return { ok = true, msg = ("%s(으)로 옮겼다"):format(SCENES.scenes[a].name) }
	end
	return no("모르는 일이다")
end

-- 확인용 명령 — Studio에서만 듣는다(실제 서버에서는 아무 일도 하지 않는다)
local function inStudio(): boolean
	local ok, result = pcall(function()
		return RunService:IsStudio()
	end)
	return ok and result == true
end

local function onDebug(player, what: string, n: number)
	local s = sessions[player]
	if not inStudio() or not s or not s.hero then
		return
	end
	local hero = s.hero
	if what == "cash" then
		-- Studio에서만: n번째 상품을 산 것처럼(로블록스 결제 없이 ProcessReceipt와 같은 길) — 결제 번호는 매번 새로
		local p = Cash.PRODUCTS[math.floor(n)]
		if p then
			CashServer.processReceipt({ PlayerId = player.UserId, ProductId = 0, PurchaseId = ("debug-%d-%d"):format(os.time(), math.random(1, 1e9)), CurrencySpent = 0 }, p.id)
		end
	elseif what == "luna" then
		-- Studio에서만: 루나 n을 넣는다 · 음수면 뺀다(2026-11-11 — 루나 묶음의 상품 번호가 없어도 루나로 사 보게 · Studio도 진짜 저장에 적으니 확인 뒤 같은 수를 빼 둔다 · 결제의 기록에 「debug」)
		Cash.addLuna(s.acct, n, "debug", os.time())
		s.dirty = true
	elseif what == "wreset" then
		-- Studio에서만: 이 계정의 겨울 이벤트 기록을 지운다(2026-11-24 — 날짜를 옮겨 미리 본 뒤 · Studio도 진짜 저장에 적는다: 버닝 캐릭터 · 모은 수 · 패스 · 프리미엄까지 새 판으로)
		s.acct.wn = require(lune.sim.winter).new()
		require(lune.sim.winter).apply(s.acct.wn, hero, s.cid)
		s.dirty = true
		sendSelf(s)
	elseif what == "wkill" then
		-- Studio에서만: 눈 치우기 · 겨울 패스의 「내 레벨의 몬스터」를 n마리 잡은 것으로(2026-11-24)
		if s.acct.wn then
			require(lune.sim.winter).killed(s.acct.wn, math.max(0, math.floor(n)))
			s.dirty = true
			sendSelf(s)
		end
	elseif what == "xp" then
		local ups = Hero.gainXp(hero, math.max(0, n))
		fire("Gain", player, { xp = n, ups = ups, level = hero.level })
		if ups > 0 then
			fire("Quests", player, Quests.view(hero.quests))
		end
	elseif what == "money" then
		hero.money += math.max(0, math.floor(n))
	elseif what == "hp" then
		hero.hp = math.clamp(math.floor(n), 1, hero.maxHp)
	elseif what == "dust" then
		hero.dust += math.max(0, math.floor(n))
		fire("Bag", player, Bag.view(hero))
	elseif what == "potion" then
		-- 확인용: 물약을 단마다 n병씩 가방에 넣는다(소비 탭 · 상세 판 · 퀵슬롯을 본다)
		for _, g in Items.data.GOODS do
			if g.kind == "potion" then
				Bag.give(hero, g.id, math.clamp(math.floor(n), 1, 999))
			end
		end
		fire("Bag", player, Bag.view(hero))
	elseif what == "bot" then
		-- 확인용: 내 옆에 가짜 사람을 세운다(n = 1 리븐 · 2 리퍼 · 3 무니 · 4 살라맨더 · 그 밖 액시온)
		local class = ({ "riven", "reaper", "mooni", "salamander" })[math.floor(n)] or "axion"
		addBot(s.scene, hero.x + 50, hero.y, class)
		return
	elseif what == "botInvite" then
		-- 확인용: 가짜 사람이 나를 파티에 초대한다
		for other, os in sessions do
			if isBot(other) and os.scene == s.scene and Party.invite(book, other.UserId, player.UserId, World.now) then
				fire("PartyAsk", player, { from = other.UserId, name = os.name })
				break
			end
		end
		return
	elseif what == "drop" then
		-- 확인용: 발 앞에 그 단계의 장비 하나와 달가루를 떨어뜨린다
		local room = roomOf(s.scene)
		local stage = math.max(1, math.floor(n))
		local gear = room:addDrop({ kind = "gear", item = Items.make("weapon", stage, 5, hero.class), amount = 1 }, hero.x + 24, hero.y, hero.id)
		local dust = room:addDrop({ kind = "dust", amount = 7 }, hero.x + 40, hero.y, hero.id)
		toRoom(s.scene, "DropAdd", Room.dropView(gear))
		toRoom(s.scene, "DropAdd", Room.dropView(dust))
		local coin = room:addDrop({ kind = "money", amount = 12 }, hero.x + 58, hero.y, hero.id) -- 달돈의 그림도 본다
		toRoom(s.scene, "DropAdd", Room.dropView(coin))
	elseif what == "qdrop" then
		-- 확인용: 발 앞에 퀘스트의 물건들을 하나씩 떨어뜨린다(그림과 줍기를 본다 — 주우면 가방의 기타 탭에 들어간다. 받지 않은 퀘스트의 것은 숫자가 오르지 않는다)
		local room = roomOf(s.scene)
		local i = 0
		for _, def in Quests.list do
			for k, step in def.steps do
				if step.type == "gather" then
					i += 1
					local d = room:addDrop({ kind = "quest", amount = 1, quest = def.id, step = k, name = step.name, icon = step.icon, goods = step.item }, hero.x + 10 + i * 16, hero.y, hero.id)
					fire("DropAdd", player, Room.dropView(d))
				end
			end
		end
	elseif what == "mats" then
		-- 확인용: 재료(광석 · 가죽)를 종류마다 n개씩, 귀환 주문서를 한 장 가방에 넣는다(제작 창과 귀환을 빨리 본다)
		for _, m in Items.data.MATS do
			Bag.give(hero, m.id, math.min(math.max(1, math.floor(n)), Bag.room(hero, m.id)))
		end
		Bag.give(hero, "scroll_return", 1)
		sendBag(s)
		return
	elseif what == "awaken" then
		-- 확인용(2026-11-14): 각성 퀘스트(윤슬 호수 메인 「계승의 시련」)를 마친 것으로 적고 각성기를 배운다 — 레벨은 그대로(Lv.150 아래면 먼저 Debug("xp", n)).
		--  퀵슬롯의 빈 칸에 놓는다(2026-11-15 — 관리 창 「성장 → 각성기 → 배우기」와 같다). n은 쓰지 않는다
		local Aw = require(lune.sim.awaken)
		if Aw.QUEST then
			hero.quests[Aw.QUEST] = hero.quests[Aw.QUEST] or { done = true, c = {} }
			hero.quests[Aw.QUEST].done = true
			Aw.grant(hero)
			Hero.slotAwaken(hero)
			fire("Quests", player, Quests.view(hero.quests))
			sendSelf(s)
		end
		return
	elseif what == "qitem" then
		-- 확인용: 하는 중인 퀘스트가 모으는 물건을 n개씩 가방에 넣는다(모으는 퀘스트 · 전직 퀘스트를 돌려주는 데까지 빨리 본다)
		for id, st in hero.quests do
			local def = Quests.def(id)
			if def and not st.done then
				for _, step in def.steps do
					if step.type == "gather" and step.item then
						Bag.give(hero, step.item, math.min(math.max(1, math.floor(n)), Bag.room(hero, step.item)))
					end
				end
			end
		end
		sendBag(s)
		return
	elseif what == "gear" then
		-- 확인용: 그 단계의 장비 다섯 부위를 가방에 넣는다(성능은 차례로)
		for i, slot in Items.data.GEAR do
			Bag.add(hero, Items.make(slot, math.max(1, math.floor(n)), ((i - 1) % #Items.data.QUALITY) + 1, hero.class))
		end
		fire("Bag", player, Bag.view(hero))
	elseif what == "tough" then
		-- 확인용: 이 방의 졸개들의 체력을 n배로 늘린다(쓰러지지 않고 오래 맞는다 — 사출기 · 장치가 나가는 것을 본다. 체력 띠는 방에 다시 들어와야 맞는다)
		for _, mob in roomOf(s.scene).mobs do
			mob.maxHp = math.floor(mob.maxHp * math.clamp(n, 1, 1000))
			mob.hp = mob.maxHp
		end
		return
	elseif what == "portal" then
		-- 확인용: 이 장면의 n째 문 앞으로 옮긴다(새 맵을 걸어 들어가 볼 때 — 그 자리에서 ↑를 누르면 문을 지난다). 화면도 그 자리로 맞춘다
		local p = SCENES.scenes[s.scene].portals[math.floor(n)]
		if p then
			place(s, s.scene, p.x, p.y)
			fire("Warp", player, p.x, p.y)
		end
		return
	elseif what == "npc" then
		-- 확인용: 이 장면의 n째 주민 앞(8점 옆)으로 옮긴다 — 그 자리에서 ↑를 누르면 말을 건다. 화면도 그 자리로 맞춘다
		local npc = (SCENES.scenes[s.scene].npcs or {})[math.floor(n)]
		if npc then
			place(s, s.scene, npc.x + 8, npc.y)
			fire("Warp", player, npc.x + 8, npc.y)
		end
		return
	elseif what == "spot" then
		-- 확인용: 이 장면의 n째 퀘스트의 자리(맵에 놓인 것 앞에서 ↑를 누르는 일 — 샘 · 깃발) 앞(12점 옆)으로 옮긴다. 화면도 그 자리로 맞춘다
		local spot = Quests.spotsIn(hero.quests, s.scene)[math.floor(n)]
		if spot then
			place(s, s.scene, spot.x - 12, spot.y)
			fire("Warp", player, spot.x - 12, spot.y)
		end
		return
	elseif what == "mob" then
		-- 확인용: 이 장면의 n째 졸개 곁(같은 층 · 그 졸개의 구간 안 · 20점 옆)으로 옮긴다 — 층이 많은 맵(망루)에서 그 몬스터가 치는 것을 볼 때. 화면도 그 자리로 맞춘다
		local m = roomOf(s.scene).mobs[math.floor(n)]
		if m then
			local x = math.clamp(m.x + 20, m.a, m.b)
			place(s, s.scene, x, m.y)
			fire("Warp", player, x, m.y)
		end
		return
	elseif what == "goto" then
		-- 확인용: 그 장면의 시작 자리로 곧장 옮긴다 — 문을 하나씩 지나지 않고 먼 맵을 본다. 마을로 돌아갈 때와 같은 길(Revive)로 화면을 바꾼다.
		--  n = 장면의 이름표를 가나다(ABC) 차례로 늘어놓았을 때의 번호(확인용 명령은 숫자만 받는다)
		local keys = {}
		for k in SCENES.scenes do
			table.insert(keys, k)
		end
		table.sort(keys)
		local key = keys[math.floor(n)]
		if key then
			World.jump(player, key)
		end
		return
	elseif what == "reset" then
		-- 세계에서 나와 캐릭터 고르기 화면의 상태로 돌아간다(저장하고 나온다 — 계정도 캐릭터도 지우지 않는다. 캐릭터를 지우는 것은 고르기 화면의 삭제뿐이다)
		if not s.acct then
			return -- 확인용 임시 캐릭터에게는 고르기 화면이 없다
		end
		leaveWorld(s)
		markName(s)
		return
	end
	sendSelf(s)
end

-- ---------- 시간 ----------
-- ---------- 보상의 방(2026-10-28 — sim/weekly.luau · 공방 design/weekboss.js의 box) — World의 함수로(이 파일의 지역 이름은 한도에 닿아 있다) ----------
-- 그 보스의 문 앞(장면 · x · y): 보스의 방 · 보상의 방에서 나갈 때
function World.boxDoor(bossId: string)
	local Weekly = require(lune.sim.weekly)
	local b = Weekly.boss(bossId)
	local dsc = SCENES.scenes[b.door.scene]
	local dy = dsc.spawn.y
	for _, p in dsc.portals do
		if p.weekly == b.id then
			dy = p.y
		end
	end
	return b.door.scene, b.door.x - 30, dy
end

-- 격파한 보스의 방 → 새 보상의 방(wkbox#번호): 방의 사람 모두(쓰러진 사람은 일으켜서). 받을 사람 · 드롭률은 격파할 때 적어 둔 것(room.weekly의 who · mul · test)
World.boxSerial = 0
function World.toBox(room, here)
	local wk = room.weekly
	return World.openBoxFor(here, wk.boss, wk.mode, wk.who or {}, wk.mul, wk.test)
end
-- 방이 여럿인 보스(2026-11-04 용암 거인 — 첫 굴 r3d5 → 둘째 굴 r3d6 → 분화구 r3d7): 손이 굴 밖으로 다 빠져나가면(sim/lavagim.luau의 room.lavaNext) 방의 모두를 다음 방(같은 번호 — r3d6#wn12)으로.
--  흐른 시간 · 사람마다 남은 데스 카운트 · 거인의 체력은 그대로 이어진다(사용자 "제한시간이랑 데스카운트는 세방이 합쳐서 하나야 당연한거야").
--  쓰러져 있던 사람은 일으켜서 데려간다(moveTo — 데스 카운트는 쓰지 않는다: 제가 정한 것). 떠난 방은 끝(state "moved" — 보스가 다시 서지 않고 실패로도 세지 않는다 · 아무도 없으니 곧 닫힌다)
function World.toStage(room, here, key: string)
	local nx = room.lavaNext
	room.lavaNext = nil
	local Weekly = require(lune.sim.weekly)
	local wk = room.weekly
	local b = wk and Weekly.boss(wk.boss)
	local nextRoom = b and b.rooms and b.rooms[nx.ph]
	if not nextRoom then
		return
	end
	local nkey = Weekly.stageKey(key, nextRoom)
	local nroom = roomOf(nkey)
	local w2 = nroom.weekly
	if w2 then
		w2.t, w2.lives, w2.time, w2.changed = wk.t, table.clone(wk.lives or {}), wk.time, true
		w2.potions = table.clone(wk.potions or {}) -- 쓴 물약도 이어진다(2026-11-07 — 한 레이드에 20개)
		w2.stats = {} -- MVP의 기록도 이어진다(2026-11-07)
		for k, v in wk.stats or {} do
			local c = table.clone(v)
			if typeof(v.sk) == "table" then
				c.sk = table.clone(v.sk) -- 스킬마다의 몫(보스 기록 — 2026-11-29)
			end
			w2.stats[k] = c
		end
		w2.hit0, w2.taint = wk.hit0, wk.taint -- 보스 기록(2026-11-29 — sim/bossLog.luau): 싸움이 시작된 때 · 관리자의 배율 / 무적이 있었던 판
		w2.dp = if wk.dp then table.clone(wk.dp) else nil -- (쓰러뜨린 패턴도 이어진다)
	end
	for _, mob in nroom.bosses or {} do
		if mob.kind == wk.boss then
			mob.startHp = nx.hp -- 앞 방에서 깎은 그대로(그 부위의 위 끝 — 넘친 피해는 버렸다)
		end
	end
	-- 각성기도 세 방이 합쳐서 한 번(2026-11-19 사용자: "레이드에서 1번이라고 했는데 왜 용암거인 레이드에서 팔,팔, 몸통해서 3번쓸수있는거야?") —
	--  쓴 기록이 방마다 따로라(room.awakeUsed) 방을 옮길 때마다 다시 쓸 수 있었다. 쓴 사람의 표시를 다음 방으로 넘기고, 잠금(hero.awakeLock)도 다음 방의 것으로 바꾼다(방을 떠났다고 풀리지 않게 — sim/awaken.luau Awaken.release)
	if room.awakeUsed then
		nroom.awakeUsed = nroom.awakeUsed or {}
		for id, v in room.awakeUsed do
			nroom.awakeUsed[id] = v
		end
	end
	for _, s in here do
		if s.hero and s.hero.awakeLock == room then
			s.hero.awakeLock = nroom
		end
	end
	wk.state = "moved"
	local sc = SCENES.scenes[nkey]
	local group = {}
	for i, s in here do
		table.insert(group, { s, nkey, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
	end
	World.moveGroup(group) -- (한꺼번에 — 2026-11-12)
	if w2 then
		toRoom(nkey, "WeekView", Weekly.roomView(nroom))
	end
end
-- 보스의 출현(2026-11-05 — server modules/reveal.luau · shared sim/reveal.luau): 1초마다 — ① 떡밥 알림 · 출현을 이 서버의 모두에게(RevealNews — 모든 서버가 같은 시각 · 같은 말)
--  ② 출현 시각을 모르는 화면 · 바뀐 화면에 보낸다(Reveal — 왼쪽 아래 닉네임 위의 빨간 남은 시간). 출현하면 보스 퀘스트 · 문 · 스케줄러가 저절로 열린다(Reveal.open을 본다)
function World.revealTick(dt: number)
	World.revealT = (World.revealT or 0) + dt
	if World.revealT < 1 then
		return
	end
	World.revealT = 0
	local RS = require(script.Parent.reveal)
	local now = os.time()
	for _, news in RS.tick(now) do
		for p in sessions do
			fire("RevealNews", p, news)
		end
	end
	local view = RS.view(now)
	local sig = ""
	for id, at in view.at do
		sig ..= id .. "=" .. tostring(at) .. ";"
	end
	for p, s in sessions do
		if s.revealSig ~= sig then
			s.revealSig = sig
			fire("Reveal", p, view)
		end
	end
end
-- 보스의 최초 격파(2026-11-05 사용자: "퍼클 이벤트도 들어가야해 최초 격파 3 파티까지야 … 퍼클 칭호 깨자마자 바로 지급되어야하고, 전 서버에 메시지 송출된다"):
--  그 보스(design/weekboss.js의 first)를 격파한 방의 사람들로 세계 기록에 적어 본다(server modules/firstClear.luau). 자리를 얻으면 그 자리에서 칭호 · 모든 서버에 알림.
--  기록에 적는 사람 = 캐릭터가 있는 사람(관리자 · 시험 봇 · 확인용 임시 계정은 빼고 센다 — 만렙 최초 달성 · 명예의 전당과 같다) · 퍼블리시하지 않는 보스(dev)는 셈하지 않는다.
--  Studio = 시험(저장소에 적지 않고 이 서버의 기억에만 · 관리자 · dev 보스도 — 알림과 칭호를 Play에서 볼 수 있게)
function World.firstClear(b, here, mode: string?)
	if not b or not b.first then
		return
	end
	if b.first.mode and mode ~= b.first.mode then
		return -- 그 난이도의 격파만 센다(2026-11-27 사용자 "잔재 최초클 보상은 하드야 하드최초클임" — 검은 심장의 잔재 = 하드만 · design/weekboss.js first.mode)
	end
	local test = World.studio == true
	if (b.dev or not require(lune.sim.reveal).open(b.id)) and not test then
		return -- 퍼블리시하지 않는 보스 · 아직 출현하지 않은 보스(관리자의 시험 입장)는 셈하지 않는다
	end
	local Rank = require(lune.sim.rank)
	local members, byKey = {}, {}
	for _, s in here do
		if s.hero and s.cid and s.name ~= "" and not s.guest and not isBot(s.player) and (test or not Admin.is(s.player)) then
			local key = Rank.charKey(s.player.UserId, s.cid)
			table.insert(members, { key = key, name = s.name, class = s.hero.class })
			byKey[key] = s
		end
	end
	if #members == 0 then
		return
	end
	require(script.Parent.firstClear).claim(b, { at = os.time(), members = members }, test, function(_rank, entry)
		local Titles = require(lune.sim.titles)
		for _, m in entry.members do
			local s = byKey[m.key]
			-- (2026-12-12 S735: 기록을 적는 사이에 다른 캐릭터로 바꿔 들어왔으면 그 캐릭터에게 주지 않는다 — 그 칭호는 잡은 캐릭터가 다음에 들어올 때 받는다)
			local same = s and s.hero and Rank.charKey(s.player.UserId, s.cid) == m.key
			if same and s.hero.titles and Titles.give(s.hero, b.first.title) then
				s.dirty = true
				fire("TitleGot", s.player, { b.first.title })
			end
		end
	end)
end
-- 사람들(list)을 새 보상의 방으로(관리 「보상의 방」도 이 길로 — 격파를 적지 않고 나 혼자)
function World.openBoxFor(here, bossId: string, mode: string, who, mul: number?, test: number?)
	local Weekly = require(lune.sim.weekly)
	World.boxSerial += 1
	local bkey = Weekly.boxKey(World.boxSerial, bossId) -- (보스마다의 보상의 방 — 2026-11-06)
	local broom = roomOf(bkey)
	Weekly.startBox(broom, bossId, mode, who, mul, test)
	local sc = SCENES.scenes[bkey]
	local group = {}
	for i, s in here do
		table.insert(group, { s, bkey, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
	end
	World.moveGroup(group) -- (한꺼번에 · 쓰러진 사람은 일으켜 — 2026-11-12)
	broom.box.changed = false
	toRoom(bkey, "BoxView", Weekly.boxView(broom))
	return bkey
end

-- 보상의 방이 끝난다(머무는 시간이 다 됐다 · 다들 나갔다): 상자를 아무도 열지 않았으면 열어서, 줍지 않은 달가루 · 달돈은 받을 사람 모두에게(사람마다 같은 합) ·
--  줍지 않은 장비는 받을 사람 가운데 가방에 자리가 있는 하나(차례를 섞어)에게(제가 정한 것 — 사용자 "그냥 파티보상으로 전부 지급되는거야").
--  받을 사람 = 이 서버에 접속해 있는 받을 사람 가운데 아직 제 몫을 받지 않은 사람(bx.gone이 아닌) + opt.extra(지금 떠나는 사람 — World.boxLeave: 이미 접속 목록에서 빠졌을 수 있다).
--  opt.quiet = 떠나는 사람(extra)에게는 알리지 않는다(게임을 껐다 · 캐릭터 고르기) · opt.all = 아무에게도 알리지 않는다(서버가 닫힌다)
function World.boxSettle(room, opt: any?)
	local Weekly = require(lune.sim.weekly)
	local bx = room.box
	if not bx or bx.settled then
		return
	end
	bx.settled, bx.changed = true, true
	if not bx.opened then
		Weekly.openBox(room, room.lootRng or room.rng)
	end
	local left = Weekly.boxLeft(room)
	local extra = opt and opt.extra
	local function hush(s): boolean
		return opt ~= nil and (opt.all == true or (opt.quiet == true and s == extra))
	end
	local takers = {}
	for id in bx.who do
		local s = byUser[id]
		if s and s ~= extra and s.hero and s.hero.id == id and not (bx.gone and bx.gone[id]) then
			table.insert(takers, s)
		end
	end
	if extra and extra.hero and bx.who[extra.hero.id] and not (bx.gone and bx.gone[extra.hero.id]) then
		table.insert(takers, extra)
	end
	for _, s in takers do
		World.boxPay(s, left, hush(s))
	end
	local rng = room.lootRng or room.rng
	for _, it in left.items do
		for i = #takers, 2, -1 do
			local j = rng:NextInteger(1, i)
			takers[i], takers[j] = takers[j], takers[i]
		end
		for _, s in takers do
			if Bag.add(s.hero, it) then
				s.dirty = true
				if not hush(s) then
					sendBag(s)
					fire("WeekPay", s.player, { item = it.u, mine = true })
				end
				break
			end
		end
	end
	bx.gone = bx.gone or {}
	for _, s in takers do
		bx.gone[s.hero.id] = true -- (모두 받았다 — 화면의 남은 사람 목록에서도 빠진다)
	end
end

-- 그 사람의 몫(share = { dust, money, goods = { { id, n } … } } — Weekly.boxLeft · boxShare)을 넣는다. 가방에 들지 않는 소비 아이템은 넣지 못한다(전과 같다 — 화면에 알린다).
--  quiet = 알리지 않는다(게임을 끄며 · 캐릭터 고르기로 · 서버가 닫히며 — 넣은 것은 곧 저장된다)
function World.boxPay(s, share, quiet: boolean?)
	if share.dust <= 0 and share.money <= 0 and #share.goods == 0 then
		return
	end
	local h = s.hero
	h.dust += share.dust
	h.money += share.money
	-- 줍지 않은 소비 아이템(2026-10-28): 사람마다 가방에 들어가는 만큼 · 못 받은 것은 알린다
	local got = {}
	for _, g in share.goods do
		local n = math.min(g.n, Bag.room(h, g.id))
		if n > 0 and Bag.give(h, g.id, n) then
			table.insert(got, { id = g.id, n = n })
		else
			n = 0
		end
		if n < g.n and not quiet then
			fire("WeekPay", s.player, { short = { item = g.id, n = g.n - n } })
		end
	end
	s.dirty = true
	if not quiet then
		fire("WeekPay", s.player, { left = true, dust = share.dust, money = share.money, goods = got })
		sendSelf(s)
		sendBag(s)
	end
end

-- 받을 사람이 보상의 방을 떠난다(2026-12-03 사용자 "보스 보상방에서 상자안까고 로블록스를 종료해버리면?"):
--  전에는 방이 닫힐 때(World.boxSettle) 「그때 이 서버에 접속해 있는 받을 사람」에게만 나눠 — 게임을 끄면(혼자든 파티든) 상자의 보상을 하나도 받지 못했다
--  (그 주의 격파는 쓰러뜨릴 때 이미 적혀 다시 들어가지도 못한다) · 파티에서 먼저 문으로 나간 사람은 그 뒤에 남은 사람이 주운 덩이를 받지 못했다.
--  이제는 떠나는 그 자리에서(게임을 끈다 · 캐릭터 고르기 · 문 · 마을 귀환 주문서 · 관리 이동 — 저장하기 전에) 그 사람의 몫을 넣는다:
--   방에 남은 받을 사람이 없으면 = 방을 끝낸다(boxSettle — 상자를 열지 않았으면 열어서 줍지 않은 것 모두 · 장비까지 이 사람에게)
--   남은 사람이 있으면 = 달가루 · 달돈 · 소비 아이템의 몫만(Weekly.boxShare) — 장비는 남은 사람들의 것(줍거나 · 방이 닫힐 때 그 가운데 하나에게)
--  key = 그 방의 이름(떠나는 사람의 s.scene — 아직 바뀌기 전) · quiet = 알리지 않는다(게임을 끄며 · 캐릭터 고르기로)
function World.boxLeave(s, key: string, quiet: boolean?)
	local room = rooms[key]
	local bx = room and room.box
	local h = s.hero
	if not bx or bx.settled or not h or not bx.who[h.id] or (bx.gone and bx.gone[h.id]) then
		return
	end
	local others = false
	for _, o in sessions do
		if o ~= s and o.hero and o.scene == key and bx.who[o.hero.id] and not (bx.gone and bx.gone[o.hero.id]) then
			others = true
			break
		end
	end
	if not others then
		World.boxSettle(room, { extra = s, quiet = quiet })
		return
	end
	local share = require(lune.sim.weekly).boxShare(room, room.lootRng or room.rng)
	bx.gone = bx.gone or {}
	bx.gone[h.id] = true
	bx.changed = true -- (남은 사람들의 화면: 방에 남은 받을 사람 목록이 바뀌었다)
	World.boxPay(s, share, quiet)
end

-- 보스를 쓰러뜨린 뒤 보상의 방으로 옮겨지기 전(weekboss.js box.after초)에 떠난다(2026-12-12 S735 — 위 World.boxLeave와 같은 까닭):
--  그 주의 격파는 쓰러뜨릴 때 이미 적혔는데 상자는 아직 없어, 그 사이에 게임을 끄거나 · 캐릭터 고르기 · 주문서로 나가거나 · 서버가 닫히면 그 주의 보상이 통째로 사라졌다.
--  이제는 떠나는 그 자리에서 그 사람의 몫을 넣는다 — 값은 보상의 방과 같은 셈: 이 사람만의 상자를 그 자리에서 열어(Weekly.startBox)
--   방에 남은 받을 사람이 없으면 = 모두(장비까지) · 있으면 = 달가루 · 달돈 · 소비 아이템의 몫만(장비는 남은 사람들의 상자에서)
function World.clearLeave(s, key: string, quiet: boolean?)
	local room = rooms[key]
	local wk = room and room.weekly
	local h = s.hero
	if not wk or wk.state ~= "clear" or not wk.boxAt or not h or not wk.who or not wk.who[h.id] then
		return
	end
	local others = false
	for _, o in sessions do
		if o ~= s and o.hero and o.scene == key and wk.who[o.hero.id] then
			others = true
			break
		end
	end
	wk.who[h.id] = nil -- (한 번만 · 남은 사람들의 상자에서는 빠진다)
	local Weekly = require(lune.sim.weekly)
	World.boxSerial += 1
	local bkey = Weekly.boxKey(World.boxSerial, wk.boss)
	local broom = roomOf(bkey)
	Weekly.startBox(broom, wk.boss, wk.mode, { [h.id] = true }, wk.mul, wk.test)
	broom.heroes = { h } -- (하드의 화심 장비 = 이 사람의 직업으로 — Weekly.openBox)
	if others then
		World.boxPay(s, Weekly.boxShare(broom, broom.lootRng or broom.rng), quiet)
	else
		World.boxSettle(broom, { extra = s, quiet = quiet })
	end
	rooms[bkey] = nil -- (아무도 들어가지 않는 방이다)
end

-- 매크로로 보이는 사람에게 날파리를 보낸다(1초마다 — World.tick · 2026-10-28 사용자 "그냥 뜨는게 아니라 어느정도 매크로라고 판명되면 뜨는걸로하자"). 보냈으면 true
--  사냥터에서 · 매크로 확인을 놓친 「사냥 보상 멈춤」이거나 매크로 의심(누르는 간격이 지나치게 고르다 · 한자리에서 잡는다)일 때(modules/macroGuard.luau의 flyWanted — design/afk.js의 when).
--  문제가 떠 있는 동안 · 연출 중 · 배 위 · 시험용 손님(봇)은 빼고. 잡혀도 아직 그러면 AFK.again초 뒤에 또(World의 함수로 — 지역 이름의 한도)
function World.flyIfMacro(s): boolean
	local AFK = COMBAT.afk
	local h = s.hero
	if not h then
		return false
	end
	local Guard = require(script.Parent.macroGuard)
	-- 더 쫓을 까닭이 없으면(확인을 통과해 보상 멈춤이 풀렸다 · 문제가 떴다 · 사냥터가 아니다 · 장면을 본다) 붙어 있던 날파리도 떠난다(room.luau stepFly — 2026-10-29 사용자
	--  "날파리 작동이 메크로가 아닌 일반인에게 적용되서 괴롭히지않는지 확인하고": 전에는 통과한 뒤에도 이미 붙은 날파리가 그 사람이 쓰러지거나 맵을 떠날 때까지 찔렀다)
	local forced = s.adminFlyUntil ~= nil and World.now < s.adminFlyUntil -- 관리자가 붙였다(2026-11-12 — 관리 창 「날파리」: 5분 동안 · 사냥터에서)
	local wanted = h.alive and not h.inCheck and not h.inCine and not s.voyage and not isBot(s.player) and Guard.huntScene(s.scene) and (forced or Guard.flyWanted(s))
	h.flyAway = not wanted or nil
	if not wanted or World.now < (s.flyNext or 0) then
		return false
	end
	local room = roomOf(s.scene)
	if room:flyOf(h.id) or not room:sendFly(h) then
		return false
	end
	s.flyNext = World.now + AFK.again
	fire("Fly", s.player)
	return true
end

-- ---------- 관리자의 즉시 조치(2026-11-12 — server/lune/modules/adminCmd.luau · 관리 창 「매크로」) ----------
--  사용자: "모든유저를 확인하고 즉시 경고메시지보내고 … 경험치 쿠폰도 … 제재도 즉시 … 깜빵에 바로 … 날파리를 날릴수도" · "룬의 저주 걸려있는사람 내가 풀어줄수있는기능도"
--  World.adminApply = 그 사람이 이 서버에 있을 때 바로 한다(k = warn · jail(a = 분) · unjail · fly · uncurse) → 됐는가, 글
function World.adminApply(s, k: string, a: any): (boolean, string)
	local h = s.hero
	if not h then
		return false, "캐릭터로 들어와 있지 않다"
	end
	local Guard = require(script.Parent.macroGuard)
	if k == "warn" then
		Guard.warn(s, "admin")
		return true, "경고를 보냈다"
	elseif k == "jail" then
		local min = if typeof(a) == "number" and a >= 1 and a <= 1440 then math.floor(a) else nil
		local sec = Guard.jail(s, s.scene, if min then min * 60 else nil)
		return sec ~= nil, if sec then ("감옥 %d분"):format(math.ceil(sec / 60)) else "감옥에 넣지 못했다"
	elseif k == "unjail" then
		-- 제재 풀기(2026-12-01 사용자: "관리탭에서 매크로 사용자의 제재를 내가 풀어줄수있는 기능이필요하고" — 한 번에: 보상 멈춤 · 감옥 · 날파리 · 룬의 저주. 정지는 「정지 풀기」)
		Guard.clear(s)
		s.adminFlyUntil, h.flyAway = nil, true -- (관리자가 붙인 날파리도 거둔다 — 2026-11-12)
		require(script.Parent.runeGuard).uncurse(s)
		return true, "제재를 풀었다 — 보상 멈춤 · 감옥 · 날파리 · 룬의 저주"
	elseif k == "fly" then
		s.adminFlyUntil, s.flyNext = World.now + 300, 0
		local sent = World.flyIfMacro(s)
		return true, if sent then "날파리를 붙였다(5분)" else "날파리 — 사냥터에 들어가면 붙는다(5분 안)"
	elseif k == "unfly" then
		-- 날파리를 거둔다(2026-11-12 사용자: "관리자로 한명 지정해서 날파리 보내면 날파리 보내는거 못멈추는데?"): 관리자가 붙인 것을 끝내고 붙어 있던 날파리는 바로 떠난다(room.luau stepFly — flyAway)
		--  (매크로로 보여 붙은 날파리 — 보상 멈춤 뒤에도 잡는다 — 는 「풀기」로 보상 멈춤을 풀어야 그친다)
		s.adminFlyUntil, h.flyAway = nil, true
		return true, "날파리를 거뒀다"
	elseif k == "uncurse" then
		local had = require(script.Parent.runeGuard).uncurse(s)
		return true, if had then "룬의 저주를 풀었다" else "룬의 저주가 없었다"
	elseif string.sub(k, 1, 5) == "pass:" then
		-- 영구 패스 주기(2026-12-06 — onAdmin "macroAct" b = "pass"): a = 준 관리자의 UserId(결제의 기록에 admin:<번호>) · 효과를 바로 얹고 「구매가 적용되었다」를 보낸다 · 곧 저장
		local key = string.sub(k, 6)
		local p = Cash.product(key)
		if not s.acct or not s.loaded or s.guest then
			return false, "계정이 열려 있지 않다"
		end
		local ok, why = Cash.givePass(s.acct.bm, key, os.time(), if typeof(a) == "number" then a else 0)
		if not ok then
			return false, (if p then p.name .. " — " else "") .. tostring(why)
		end
		CashServer.recheck(s)
		s.dirty = true
		saveSoon(s)
		return true, ("%s를 줬다(루나는 그대로)"):format(p.name)
	elseif k == "trust" or k == "untrust" then
		-- 사람 확인(2026-11-19 사용자: "리퍼 이사람 계속 깜빵 정지당하는데 어떻게 정상플레이가 가능하게할수있는지" — sim/macro.luau Macro.trust):
		--  이 계정을 사람으로 지정한다 → 감옥 · 자동 경고 · 잦은 확인 · 날파리가 없다. 켤 때 보상 멈춤 · 감옥 · 날파리를 풀고 감옥 횟수를 지운다
		if not s.macro then
			return false, "매크로 기록이 없다"
		end
		if k == "trust" then
			Guard.clear(s)
			s.adminFlyUntil, h.flyAway = nil, true
		end
		Guard.trust(s, k == "trust")
		return true, if k == "trust" then "사람으로 확인했다 — 감옥 · 자동 경고 · 잦은 확인이 없다(감옥 · 보상 멈춤을 풀고 감옥 횟수를 지웠다)" else "사람 확인을 거뒀다"
	end
	return false, "모르는 조치"
end
-- 그 사람의 조치 상자를 꺼내 한다(들어온 뒤 한 번 · 다른 서버에서 「적었다」는 소식이 오면)
function World.adminDrain(s)
	if not s.hero or s.guest or isBot(s.player) then
		return
	end
	local AdminCmd = require(script.Parent.adminCmd)
	for _, e in AdminCmd.take(s.player.UserId, os.time()) do
		local ok, msg = pcall(World.adminApply, s, e.k, e.a)
		Analytics.custom(s, "AdminAct", 1, e.k)
		if not ok then
			warn("[lune] 관리자의 조치를 하지 못했다: " .. tostring(msg))
		end
	end
end
-- 모든 서버의 접속자 목록에 이 서버의 사람들을 적는다(AdminCmd.PUSH초마다 — 서버의 틱 밖에서)
function World.onlinePush()
	local AdminCmd = require(script.Parent.adminCmd)
	local Macro = require(lune.sim.macro)
	local now = os.time()
	local rows = {}
	for _, s in sessions do
		if s.hero and not s.guest and not isBot(s.player) then
			local st = s.macro
			local tot = st and st.total
			local score = if tot then tot.score else 0
			table.insert(rows, { uid = s.player.UserId, score = score, info = {
				n = s.name or s.player.Name, l = s.hero.level, s = score, g = if tot then tot.grade else "none", v = Macro.verdict(tot), -- v = 판정(2026-11-19)
				
				m = SCENES.base(s.scene) or s.scene, ch = s.channel or 1, sv = string.sub(tostring(game.JobId or ""), 1, 6),
				j = if st then Macro.jailLeft(st, now) else 0, rc = require(script.Parent.runeGuard).stage(s),
				lv = if st then Macro.level(st, now) else "low", hu = if tot then tot.human == true else false, at = now,
				pv = game.PlaceVersion } }) -- pv = 이 서버의 판(2026-11-13 — 관리 창 「접속자」가 옛 판 서버를 가린다)
		end
	end
	task.spawn(AdminCmd.publish, rows)
end

-- 하루 사냥 시간(2026-11-12 사용자: "6시간 이상 사냥하면 경험치, 달돈,달가루 이런거 사냥파밍 다 불가능하게 해줘 자원이 안뜨게 사냥가능 시간이 모두 소진되었습니다 이렇게
--  서버가 종료됬다가 꺼진다고 시간이 다시 채워진다거나 그러면 안되고 절대 시간으로 처리되어야한다") — 공방 design/world.js HUNT_CAP(scenes.generated의 huntCap):
--  계정의 「오늘(한국 시간) 사냥한 분」(매크로 기록 days[오늘].m — 계정에 저장 · 서버가 꺼지거나 다시 들어와도 줄지 않는다 · 0시에 새 날)이 minutes가 되면
--  사냥 맵에서 hero.huntCap(저장하지 않는 표시 — 1초마다 다시 정한다) → 방이 경험치 · 달돈 · 장비 · 재료 · 달가루를 주지 않는다(sim/room.luau · runeGuard의 별똥별 달가루).
--  화면에 「HuntTime」 { left = 남은 분, cap, over, hunt = 지금 사냥 맵인가 } — 남은 분이 바뀔 때 · 맵이 바뀔 때. 관리자 계정은 빼고(시험해야 한다 — 제가 정한 것)
function World.huntCapStep(s)
	local h, st = s.hero, s.macro
	if not h or not st or s.guest or isBot(s.player) then
		return
	end
	local HC = SCENES.huntCap
	if not HC or HC.on == false then
		h.huntCap = nil -- (꺼 두었다 — 2026-11-13 사용자 "사냥제한은 롤백하자": 표시도 · 화면의 알림도 없다)
		return
	end
	local Macro = require(lune.sim.macro)
	local d = st.saved.days[Macro.dayKey(os.time())]
	local used = if d then (d.m or 0) else 0
	local admin = Admin.is(s.player)
	local over = not admin and used >= HC.minutes
	local hunt = require(script.Parent.macroGuard).huntScene(s.scene)
	h.huntCap = (over and hunt) or nil
	local left = if admin then HC.minutes else math.max(0, HC.minutes - used)
	local key = tostring(left) .. (if hunt then "h" else "-")
	if s.huntSent ~= key then
		local was = s.huntLeft
		s.huntSent, s.huntLeft = key, left
		fire("HuntTime", s.player, { left = left, cap = HC.minutes, over = over, hunt = hunt, crossed = was ~= nil and was > 0 and left == 0 })
		if was ~= nil and was > 0 and left == 0 then
			saveSoon(s) -- 다 쓴 때를 곧 저장한다(서버가 꺼져도 다시 채워지지 않게)
			Analytics.custom(s, "HuntCap", HC.minutes, SCENES.base(s.scene) or s.scene)
		end
	end
end

-- 매크로 감옥(2026-11-11 사용자: "매크로 점수 너무 높으면 사냥 정지 아무것도 없는 검정방에 가둬버려 처음엔 5분가두고 그다음에 또 높으면 10분가두고"):
--  1초마다 — 갇혀 있는데 검정 방 밖이면 검정 방(그 사람 혼자의 방)으로 · 시간이 다 됐으면(관리자가 풀었으면) 잡혀 온 자리로.
--  잡혀 온 자리 = 같은 캐릭터면 그 사냥 맵의 그 자리 · 다른 캐릭터(감옥은 계정의 것)면 꿈을 마치지 않은 새 캐릭터는 꿈 · 그 밖은 마지막으로 들른 마을
--  장면을 보는 중 · 배 위 · 달빛 상점 · 앞의 장면을 아직 여는 중(10초까지)이면 다음 1초에
-- 공중에 떠 있지 못한다(2026-11-19 검토): 서버는 화면이 보낸 자리를 거리 · 오르는 몫만 보고 받는다 — 고친 화면이 발판 없는 공중의 자리를 계속 보내면(또는 한 번 보내고 멈추면)
--  몬스터가 보지 못하고(세로 SEE_Y) 근접 공격이 닿지 않는 높이에 내내 떠 있을 수 있었다. 1초마다: 발밑(near점 안)에 땅 · 발판이 없고 사다리도 아닌 채로,
--  drop점 넘게 내려가지도 않고 max초가 지나면 바로 아래의 땅에 세우고 화면도 그리로 옮긴다(Warp). 벌은 없다 — 잘못 걸려도 발밑의 땅으로 내려설 뿐이다.
--  보지 않는 때: 바닷속(천천히 가라앉는다) · 스킬을 쓰는 중(떠서 쓰는 스킬) · 보스가 쥐고 있다(hero.airFree — sim/lavagim.luau) · 컷신 · 쓰러짐 · 배 위 · 상점 · 옮긴 직후
World.HOVER = { max = 3, drop = 16, near = 3, cast = 8 } -- cast = 스킬을 쓰는 중의 한도(초 — 떠서 쓰는 스킬을 이어 써도 이만큼은 땅을 디딘다) [8은 제가 정한 것]
-- 그 자리가 땅 위(발밑 near점 안에 막힌 칸 · 발판) · 사다리인가 → 그런가 · 바로 아래의 땅의 높이(없으면 nil — 발밑이 뚫렸다)
function World.grounded(scene, x: number, y: number): (boolean, number?)
	local H = World.HOVER
	local T, half = G.TILE, G.BOX_W / 2
	local land: number? = nil
	local ty = math.floor(y / T)
	while ty < scene.h and land == nil do
		for tx = math.max(0, math.floor((x - half - 0.1) / T)), math.min(scene.w - 1, math.floor((x + half - 1) / T)) do -- (- 0.1: 발판의 오른쪽 끝에 0.05점만 걸친 자리가 0.1점 올림으로 발판 밖으로 읽히지 않게 · 검토 ⑥)
			-- -- (맵 안의 칸만 — 맵 밖은 「막힌 칸」으로 읽혀, 왼쪽 · 오른쪽 끝에 붙으면 어느 높이든 땅 위로 쳤다 · 검토 ⑤)
			local k = Room.physics.cell(scene, tx, ty)
			if k == "#" or (k == "=" and y <= ty * T + H.near) then
				land = ty * T
				break
			end
		end
		ty += 1
	end
	return (land ~= nil and land - y <= H.near) or Room.physics.ladderAt(scene, x, y) ~= nil, land
end
function World.hoverStep(s): boolean
	local H, hero = World.HOVER, s.hero
	local scene = if s.scene then SCENES.scenes[s.scene] else nil
	local room = rooms[s.scene]
	if not hero or not scene or scene.sea or not hero.alive or hero.airFree or hero.inCine or s.voyage or s.shop or (s.loading and World.now - s.loading < 10) then
		s.air, s.buried = nil, nil
		return false
	end
	-- 스킬을 쓰는 중(떠서 쓰는 스킬 · 서버가 몸을 옮기는 스킬): 안 보는 것이 아니라 한도를 늘린다(H.cast초).
	--  (2026-11-19 밤 검토: 처음에는 스킬 중이면 세던 것을 지웠다 — 고친 화면이 공중에서 스킬을 연달아 쓰면 1초마다 지워져 내내 걸리지 않았다. 사냥하는 사람은 늘 스킬을 쓴다)
	local casting = (s.skill ~= nil and World.now < (s.skill.free or 0) + 1) or (room ~= nil and room.caster:busy(hero))
	local limit = if casting then H.cast else H.max
	if require(lune.sim.wind).zoneAt(scene, hero.x, hero.y) then
		limit = math.max(limit, H.cast) -- 바람의 넓이 안(2026-12-09 S698): 바람 기둥을 타고 오르는 중 · 구름에서 튀는 중 — 땅을 디디지 않는 때가 길다(가장 긴 기둥 40줄 = 4.3초)
	end
	-- 땅속(몸 상자가 막힌 칸에 걸렸다 · 사다리는 아니다): 자리 보고는 막힌 칸을 보지 않는다 → 조금씩 내려가 땅속에 있으면 몬스터가 보지 못한다(위아래 28점 밖 — 공중에 뜨는 것의 반대편).
	--  화면은 끼면 스스로 꺼낸다(physics.unstick — 한 장면 안에) → limit초를 내내 땅속이면 서버가 가장 가까운 빈 자리로 꺼낸다(끼인 사람에게도 같은 도움)
	--  (검토 ⑥: 화면은 자리를 0.1점으로 맞춰 보낸다 — 오른쪽 벽에 붙어 선 정직한 자리가 0.05점쯤 올림되어 벽 안으로 읽힐 수 있다 → 0.1점 왼쪽 · 위에서도 걸릴 때만 땅속으로 친다)
	if Room.physics.solidBox(scene, hero.x, hero.y) and Room.physics.solidBox(scene, hero.x - 0.1, hero.y) and Room.physics.solidBox(scene, hero.x, hero.y - 0.1)
		and Room.physics.ladderAt(scene, hero.x, hero.y) == nil then
		s.air = nil
		if not s.buried then
			s.buried = World.now
			return false
		end
		if World.now - s.buried < limit then
			return false
		end
		s.buried = nil
		local fx, fy = Room.physics.freeSpot(scene, hero.x, hero.y)
		if fx == hero.x and fy == hero.y then
			return false -- (꺼낼 자리를 찾지 못했다)
		end
		hero.x, hero.y = fx, fy
		fire("Warp", s.player, hero.x, hero.y)
		return true
	end
	s.buried = nil
	local on, land = World.grounded(scene, hero.x, hero.y)
	if on then
		s.groundAt = World.now
		s.air = nil -- 서 있다 · 사다리에 있다
		return false
	end
	local a = s.air
	if not a then
		s.air = { at = World.now, y = hero.y }
		return false
	end
	if hero.y > a.y + H.drop then
		a.at, a.y = World.now, hero.y -- 내려가는 중(떨어지고 있다)
		return false
	end
	-- 마지막으로 땅을 디딘 때(s.groundAt — 자리 보고마다 onMove가 적는다): 연달아 뛰는 사람은 1초마다의 이 걸음에 우연히 계속 공중으로만 잡혀도, 그 사이에 땅을 디딘 보고가 있으므로 떠 있는 것이 아니다
	--  (검토 ② · ⑤: 땅을 디딘 보고는 0.1초에 한 번뿐이라 연달아 뛰는 사람의 착지를 놓칠 수 있었다 → 화면이 착지한 그 장에 자리를 바로 알린다(boot.luau의 state.reportMove).
	--   「세로로 움직이면 세지 않는다」는 잠깐 넣었다가 뺐다 — 고친 화면이 ±3점을 오가면 내내 버틸 수 있었다)
	if World.now - math.max(a.at, s.groundAt or -1e9) < limit then
		return false
	end
	s.air = nil
	if land == nil then
		return false -- 발밑이 뚫린 곳(떨어져 시작 자리로 돌아간다 — 화면이 한다)
	end
	hero.y = land
	fire("Warp", s.player, hero.x, hero.y)
	return true
end

function World.jailStep(s)
	local h = s.hero
	if not h or not s.scene or h.inCine or s.voyage or s.shop then
		return
	end
	if s.loading and World.now - s.loading < 10 then
		return
	end
	local Guard = require(script.Parent.macroGuard)
	local want = Guard.jailWant(s, s.scene)
	if want == "in" then
		local sc = rawget(SCENES.scenes, Guard.JAIL)
		if sc then
			moveTo(s, Guard.JAIL, sc.spawn.x, sc.spawn.y)
		end
	elseif want == "out" then
		local f = Guard.jailTakeFrom(s)
		local fsc = if f then rawget(SCENES.scenes, f.k) else nil
		local key, x, y = nil, nil, nil
		if fsc and f.cid == s.cid and not fsc.inst and not fsc.rift then -- (던전 · 균열의 장면에는 inst 표시가 없다 — 2026-11-19 검토: 그 안에서 잡혀 갔다 풀리면 번호 없는 던전 방 「dg1」이 새로 생겨 혼자 들어갔고, 그 방은 닫히지 않았다 → 마을로)
			key, x, y = f.k, f.x, f.y
		elseif not h.tut.done and rawget(SCENES.scenes, Tutorial.SCENE) then
			key = Tutorial.SCENE
		else
			key = if h.home and SCENES.homes[h.home] and rawget(SCENES.scenes, h.home) then h.home else SCENES.start
		end
		if not x then
			local sc = SCENES.scenes[key]
			x, y = sc.spawn.x, sc.spawn.y
		end
		moveTo(s, key, x, y)
		Guard.jailOut(s)
	end
end

-- 걸음의 한 묶음을 지켜서 돌린다(2026-11-19 밤): 한 사람 · 한 방에서 오류가 나도 그 걸음의 나머지(다른 사람 · 모든 방의 몬스터)는 이어 간다.
--  그 전에는 한 사람의 상태 하나가 잘못되면 World.tick이 거기서 끝나, 그 사람이 나갈 때까지 장면마다 모든 방이 멈췄다(늦은 판정은 2026-10-18부터 이렇게 지켰다 — 같은 까닭).
--  World.guard = 실제 서버만 켠다(server/lune/boot.luau). 자동 검사는 켜지 않는다 — 검사에서는 오류가 그대로 드러나야 한다.
--  오류는 삼키지 않는다: 같은 글은 60초에 한 번 오류로 알린다(Studio의 출력 · 대시보드의 오류 보고에 남는다)
World.guard = false
World.tickErr = {} :: { [string]: number }
function World.tickFail(what: string, err: any)
	local msg = "[lune] tick " .. what .. ": " .. tostring(err)
	local last = World.tickErr[msg]
	if last == nil or World.now - last >= 60 then
		World.tickErr[msg] = World.now
		task.spawn(error, msg, 0)
	end
end
function World.guarded(what: string, fn, ...)
	if not World.guard then
		fn(...)
		return
	end
	local ok, err = pcall(fn, ...)
	if not ok then
		World.tickFail(what, err)
	end
end

-- 한 사람의 걸음: 1초마다의 묶음(매크로 확인 · 감옥 · 공중 검사 · 룬 · 선물 · 칭호 …) · 버프 · 장치 · 논 시간
function World.stepSession(s, dt: number)
	-- 매크로 확인(2026-10-23): 1초마다 — 때가 되면 문제를 보낸다 · 시간이 다 된 문제는 놓침
	s.macroT = (s.macroT or 0) + dt
	if s.macroT >= 1 and s.hero and not s.leaving then -- (나가는 저장 중에는 돌지 않는다 — 2026-11-19 검토: 접속 선물 · 운영자 선물이 이미 싸 둔 캐릭터에 들어갔다)
		s.macroT = 0
		require(script.Parent.macroGuard).tick(s, s.scene)
		World.jailStep(s) -- 매크로 감옥(2026-11-11): 검정 방으로 · 잡혀 온 자리로
		World.hoverStep(s) -- 공중에 떠 있지 못한다(2026-11-19)
		World.huntCapStep(s) -- 하루 사냥 시간(2026-11-12): 다 쓰면 사냥터의 보상이 없다
		-- 각성기(2026-11-14 — sim/awaken.luau): 보스와의 싸움이 끝났거나 그 방을 떠났으면 잠금을 풀고 다시 쓰기 60초로(화면에 알린다)
		if s.hero.awakeLock and require(lune.sim.awaken).release(s.hero, roomOf(s.scene), World.now) then
			sendSelf(s)
		end
		require(script.Parent.guild).tick(s) -- 길드(2026-11-24): 캐릭터에 적힌 길드를 문서와 맞춰 본다
		if s.gbAt and World.gbossGuard then
			World.gbossGuard(s) -- 길드 보스의 방의 시간 제한(안전망 — 2026-11-24 밤)
		end
		require(script.Parent.runeGuard).tick(s, s.scene) -- 룬 · 별똥별 조각(2026-11-07 — modules/runeGuard.luau): 룬이 나옴 · 저주 · 사람의 배율 · 별똥별
		-- 매크로 방지 날파리(2026-10-28 — design/afk.js): 매크로로 보이면 날파리를 보낸다(World.flyIfMacro)
		World.flyIfMacro(s)
		-- 관리자의 조치 상자(2026-11-12 — adminCmd.luau): 그 캐릭터로 들어온 뒤 한 번 · 다른 서버에서 「적었다」는 소식이 오면 한 번
		if s.cid and not s.guest and not isBot(s.player) and s.admqKey ~= s.cid then
			s.admqKey = s.cid
			task.spawn(World.adminDrain, s)
		end
		-- 관리자의 선물(2026-10-29 — server/lune/modules/gifts.luau): 그 캐릭터로 들어온 뒤 한 번 · 다른 서버에서 「보냈다」는 소식이 오면 한 번 — 그 캐릭터의 것을 꺼내 가방에
		if s.cid and s.name and s.name ~= "" and not s.guest and not isBot(s.player) and not s.giftBusy and s.giftKey ~= tostring(s.cid) .. ":" .. s.name then
			s.giftKey, s.giftBusy = tostring(s.cid) .. ":" .. s.name, true
			local giftHero = s.hero -- (2026-11-19 검토: 꺼내 오는 것은 저장소를 기다린다 — 그 사이 캐릭터 고르기로 나가면 이미 싸 둔(저장한) 캐릭터에 넣어 선물이 사라졌고, 다른 캐릭터로 들어오면 그 캐릭터의 가방에 들어갔다)
			task.spawn(function()
				local Gifts = require(script.Parent.gifts)
				local got, kept = Gifts.take(s.player.UserId, Account.nameKey(s.name), function(id, n)
					if not s.hero or s.hero ~= giftHero or s.leaving or sessions[s.player] ~= s then
						return 0 -- (넣지 못한 것은 Gifts.take가 도로 넣어 둔다 — 다음에 그 캐릭터로 들어오면 받는다)
					end
					local put = math.min(n, Bag.room(s.hero, id))
					if put > 0 then
						Bag.give(s.hero, id, put)
					end
					return put
				end, os.time())
				s.giftBusy = false
				if s.hero ~= giftHero then
					s.giftKey = nil -- (캐릭터가 바뀌어 넣지 않았다 → 그 캐릭터로 다시 들어오면 또 꺼내 본다 · 검토 ⑥)
				end
				if #got > 0 and sessions[s.player] == s then
					local parts = {}
					for _, g in got do
						local def = Items.goods(g.id)
						table.insert(parts, ("%s +%d"):format(def and def.name or g.id, g.n))
					end
					s.dirty = true
					sendBag(s)
					fire("Megaphone", s.player, Format.fill(Gifts.WORDS.got, { what = table.concat(parts, " · ") }) .. (if kept then " · " .. Gifts.WORDS.kept else ""))
				end
			end)
		end
		if not isBot(s.player) then
			CashServer.giftTick(s) -- 달빛 상점의 선물(2026-10-31): 들어온 뒤 한 번 · 보냈다는 소식이 오면 한 번 — 계정에 넣는다
			if s.resetNote then
				s.resetNote = nil -- 상자 판매 바로잡기를 했다(계정을 읽을 때) → 세계에 들어온 뒤 알림 · 상점 상태를 다시 읽게
				fire("CashGot", s.player, "boxreset")
			end
		end
		CashServer.maxGift(s) -- 레벨 순위 1위 선물(백금 사슴 — 2026-10-25): 처음 만렙(세계 기록)의 캐릭터로 있으면 계정에 넣는다 — 한 사람만(이미 있으면 아무것도 하지 않는다)
		-- 접속 선물(2026-11-10 빼빼로 데이 — sim/event.luau Event.giveGifts · 공방 event.js EVENTS.gifts): 10초에 한 번 — 그날이면 계정마다 한 번 · 가방이 가득하면 다음에 다시(알림은 한 번)
		if s.acct and s.cid and not isBot(s.player) and (s.evGiftAt or 0) <= World.now then
			s.evGiftAt = World.now + 10
			if s.acct.wn then
				require(lune.sim.winter).apply(s.acct.wn, s.hero, s.cid) -- 겨울 이벤트의 덤(2026-11-24): 이벤트가 시작하거나 끝나는 순간을 서버가 켜진 채 넘어도 10초 안에 맞춘다
				-- 눈꽃 여정(2026-11-27): 레벨 · 차수 · 각성기(이벤트 동안 오른 것) · 친구 · 길드 · 지금 맵의 지역
				local h = s.hero
				local awakeId = require(lune.sim.awaken).idOf(h.class)
				local sc = SCENES.scenes[(string.match(s.scene or "", "^[^#]+")) or ""]
				do -- 겨울 내내(2026-12-01): 날이 바뀌었으면 달력 한 칸 · 모두 함께 눈사람의 합을 맞춘다 · 대형마을의 눈싸움 한 판
					local WinterT = require(lune.sim.winter)
					local wnow = WinterT.nowOf(s.acct.wn) or WinterT.clock()
					if WinterT.More.dayTick(s.acct.wn.mo, wnow) then
						s.dirty = true
						sendSelf(s)
					end
					require(script.Parent.snowTogether).tick()
					if World.snowDeps then
						require(script.Parent.snowFight).tick(World.snowDeps(), WinterT.clock())
					end
				end
				World.winterJourney(s, require(lune.sim.winter).journeyTick(s.acct.wn, s.cid, {
					level = h.level,
					job = h.job,
					awaken = awakeId ~= nil and (h.skills[awakeId] or 0) >= 1,
					guild = h.guild ~= nil, -- (친구 수는 2026-11-30에 뺐다 — 여정의 「친구 사귀기」 미션 삭제)
					region = sc and sc.region,
				}))
			end
			do -- 병아리 지원(2026-12-05 S649 — sim/chick.luau): 경험치 덤을 붙이고 · 오늘의 출석 칸을 세고 · 시작 · 졸업 알림을 한 번씩
				local Chick = require(lune.sim.chick)
				local ck = s.acct.ck
				if typeof(ck) == "table" then
					local CW = Chick.WORDS
					local wasXp = s.hero.ckXp
					local _, gradNow = Chick.apply(s.acct, s.hero, s.cid)
					local counted = Chick.isChick(s.acct, s.cid) and Chick.tick(s.acct, os.time()) -- (출석 = 병아리 캐릭터로 들어온 날 — 2026-12-06 S656 · 전에는 같은 계정의 어느 캐릭터로든)
					local h = s.hero
					local awake = typeof(h.tut) ~= "table" or h.tut.done == true -- (꿈 「달빛 꿈」에서 깬 뒤에 알린다 — 꿈의 미션 판과 겹치지 않게)
					if not ck.told and awake and Chick.isChick(s.acct, s.cid) then
						ck.told = true
						fire("Megaphone", s.player, Format.fill(CW.start, { n = Chick.xpPct(h.level), lv = 10, what = require(lune.sim.winter).partText({ k = "pet", id = Chick.DATA.pet }) }))
						Analytics.custom(s, "ChickTold", 1, tostring(h.level))
					end
					if gradNow or (ck.gd and not ck.gt and Chick.isChick(s.acct, s.cid)) then
						ck.gt = true
						fire("Megaphone", s.player, Format.fill(CW.gradNote, { lv = Chick.DATA.grad }))
						Analytics.custom(s, "ChickGrad", 1, tostring(h.level))
					end
					if counted or wasXp ~= s.hero.ckXp then
						s.dirty = true
						sendSelf(s)
					end
				end
			end
			local given, full = require(lune.sim.event).giveGifts(s.acct, s.hero, os.time())
			if #given > 0 then
				s.dirty = true
				sendBag(s)
				for _, g in given do
					fire("Megaphone", s.player, g.words.got)
				end
			end
			if #full > 0 and not s.evGiftFull then
				s.evGiftFull = true
				fire("Megaphone", s.player, full[1].words.full)
			end
			do -- 검은 발톱의 보상을 바뀐 보상으로(2026-12-11 S724 — sim/bcFix.luau): 돌려줄 서리 주화를 그때 하는 캐릭터의 가방(기타 탭)에 · 자리가 없으면 10초 뒤에 다시(알림은 한 번)
				local BcFix = require(lune.sim.bcFix)
				local n, short = BcFix.give(s.acct, s.hero)
				local coinName = Items.goods(BcFix.COIN).name
				if n > 0 then
					s.dirty = true
					sendBag(s)
					fire("Megaphone", s.player, Format.fill(require(script.Parent.gifts).WORDS.got, { what = ("%s +%d"):format(coinName, n) }))
				elseif short and not s.bcFixFull then
					s.bcFixFull = true
					fire("Megaphone", s.player, Format.fill(BcFix.FULL, { item = coinName, n = BcFix.left(s.acct) }))
				end
			end
		end
		-- 칭호(2026-10-26 — server/lune/modules/titles.luau): 처음 만렙 · 만렙 열 사람의 기록에 있는 캐릭터면 준다(받았으면 알림 · 이름표). 기록에 적는 것은 만렙 최초 달성과 같은 사람만
		local gotTitles, lostTitles = require(script.Parent.titles).grant(s, require(script.Parent.firstMax).get(), s.cid ~= nil and s.name ~= "" and not s.guest and not isBot(s.player) and not Admin.is(s.player) and not World.studio and not Store.isOffline(), World.now, Admin.is(s.player)) -- (운영자 칭호 = 관리자 계정만 — 2026-10-26)
		if #gotTitles > 0 then
			s.dirty = true
			fire("TitleGot", s.player, gotTitles)
			sendSelf(s)
			sendWho(s.scene)
		end
		if lostTitles and #lostTitles > 0 then -- 황금왕이 다른 계정으로 넘어갔다(2026-10-29): 알리고 이름표에서도 뗀다
			fire("TitleGot", s.player, lostTitles, true)
			sendSelf(s)
			sendWho(s.scene)
		end
		-- 만렙 최초 달성(2026-10-24): 이 접속에서 경험치로 막 만렙이 된 캐릭터(h.maxNow)이고 아직 세계 기록이 없으면 적어 본다 — 관리자 · 확인용 임시 계정 · 시험 봇 · Studio는 빼고.
		--  (2026-10-24 사용자: "만렙 달성 알림같은거 이상한사람으로 뜨면 안된다" — 전에는 만렙인 캐릭터가 들어오기만 해도 적어 봐서, 이미 만렙이던 사람 · Studio의 시험 캐릭터가 「처음」으로 적힐 수 있었다)
		if s.hero.maxNow and s.hero.level >= N.MAX_LEVEL and s.cid and s.name ~= "" and not s.guest and not isBot(s.player) and not Admin.is(s.player) and not World.studio and not Store.isOffline() then
			local FirstMax = require(script.Parent.firstMax)
			if not FirstMax.get() then
				FirstMax.try({ key = Rank.charKey(s.player.UserId, s.cid), name = s.name, class = s.hero.class }, World.now)
			end
		end
	end
	-- 버프: 시간이 다 되면 사라진다(끝났을 때 알린다)
	if s.hero then
		local ended = Buffs.tick(s.hero, dt)
		if #ended > 0 then
			-- 폭주가 끝나면 가득 고정이던 열기가 다 타 버린다(0) · 꺼지지 않는 불(살라맨더 4차)이면 50에서 시작한다(2026-11-03 리마스터 — 서버가 폭주 동안 열기를 가득으로 고정하고 열기 폭발이 그 열기를 쓴다)
			if table.find(ended, "sl_overheat") and s.hero.pass then
				s.hero.kit.heat = 0 -- (꺼지지 않는 불의 「끝나도 50」은 뺐다 — 2026-12-01 밤 S574: 화상 패시브)
				s.hero.kit.heatT = 0
			end
			sendSelf(s)
			sendBuffs(s)
		end
	end
	-- 장치: 영혼이 흩어지고 열기가 식고 체력이 찬다(바뀌었을 때만 알린다)
	if s.hero and s.hero.alive then
		local changed, healed = Kit.tick(s.hero, dt)
		healed += Buffs.regen(s.hero, dt) -- 지속 회복(무니 「가호」의 만월의 기도 · 달의 요람 — 2026-11-20)
		if changed then
			sendSelf(s)
		elseif healed > 0 then
			World.sendHp(s) -- 체력만 찼다(2026-12-08 — 전에는 내 상태 전체를 초당 20번)
		end
	end
	-- 보호막 · 받는 피해 감소가 바뀌었으면 바로(2026-12-10 — 버프를 걸거나 풀 때 · 맞아 보호막이 닳을 때 · 기술을 쓰는 동안의 굳센 자세 · 힘을 모으는 동안의 깊은 호흡)
	if s.hero and s.player then
		local shield, cut = World.guardOf(s)
		if World.guardKey(shield, cut) ~= s.guardKey then
			World.sendHp(s)
		end
	end
	if s.hero then
		Hero.tick(s.hero, dt) -- 쓰러진 사람은 저절로 일어나지 않는다(마을로 돌아갈지 묻는다 — onReturn)
		if not s.guest then
			s.hero.played = (s.hero.played or 0) + dt -- 이 캐릭터로 논 시간(저장한다)
		end
		Analytics.tick(s, dt) -- 레벨 · 퀘스트 · 쓰러짐을 1초마다 보고, 달돈을 60초마다 보낸다
		achTick(s, dt) -- 업적 · 출석(1초마다)
	end
end

-- 한 방의 걸음: 사람이 있으면 돌리고(몬스터 · 판정 · 알림), 비었으면 닫거나 쉬게 한다
function World.stepRoom(key, room, dt: number)
	local here = inRoom(key)
	if room.gb and World.gbossStep then
		World.gbossStep(key, room, here) -- 길드 보스의 방(2026-11-24 저녁): 시간이 끝났으면 기록을 적고 들어온 자리로 돌려보낸다
	end
	if #here > 0 then
		local heroes = {}
		local byId = {}
		for _, s in here do
			heroes[s.hero.id] = s.hero
			byId[s.hero.id] = s
		end
		for _, e in room:step(heroes, dt) do
			if e.type == "hurt" then
				local s = byId[e.hero]
				if s then
					if e.dead then
						-- 쓰러진 자리 = 그 아래의 땅(2026-12-13 S743): 화면의 몸은 땅으로 떨어지는데 서버는 뛰어 있던 높이를 그대로 알아, 다른 사람에게 비석이 공중에 떠 보였고
						--  소생을 받으면 그 높이로 도로 올라갔다(높은 데서 떨어졌을 때). 발밑이 뚫렸으면 그대로
						local sc = SCENES.scenes[s.scene]
						local floor = if sc then require(lune.sim.bosspat).floorBelow(sc, s.hero.x, s.hero.y) else nil
						if floor and floor < sc.h * G.TILE then
							s.hero.y = floor
						end
					end
					fire("Hurt", s.player, { dmg = e.dmg, hp = e.hp, from = e.from, dead = e.dead, x = if e.dead then s.hero.x else nil, y = if e.dead then s.hero.y else nil, soft = e.soft == true }) -- (soft = 맞은 것이 아니다: 검은 맥박이 핏줄로 마심 — 깜박임 · 맞는 동작 없이 · 2026-11-27)
					sendSelf(s)
				end
			elseif e.type == "shot" then
				toRoom(key, "Shot", { id = e.id, x = e.x, y = e.y, dir = e.dir, speed = e.speed, range = e.range, kind = e.kind })
			elseif e.type == "cast" then
				toRoom(key, "MobCast", { id = e.id, kind = e.kind, x = e.x, y = e.y, dir = e.dir })
			elseif e.type == "shotEnd" then
				toRoom(key, "ShotEnd", e.id)
			elseif e.type == "elite" then
				toRoom(key, "Elite", { room = key, mob = e.mob, kind = e.kind, x = e.x, y = e.y }) -- 사냥터 정예가 나왔다(2026-10-18)
			elseif e.type == "dropGone" then
				toRoom(key, "DropGone", e.id, nil, 0)
			elseif e.type == "crystalGone" then
				toRoom(key, "Crystal", { add = {}, gone = { e.id } })
			elseif e.type == "sums" then
				-- 리퍼의 소환수가 사라졌다(때가 됐다 · 스킬을 내렸다 — 2026-12-01): 방 사람들의 화면에서도 거둔다
				local hs = byId[e.hero]
				if hs then
					World.sendSums(hs)
					sendSelf(hs)
				end
			elseif e.type == "self" then
				-- 그 사람의 장치의 모습이 바뀌었다(화로 곁에서 오른 열기)
				local hs = byId[e.hero]
				if hs then
					sendSelf(hs)
				end
			elseif e.type == "kit" then
				-- 조금 뒤에 들어간 타(붙는 불)
				local hs = byId[e.hero]
				if hs then
					applyResult(hs, key, e.result)
				end
			elseif e.type == "healed" then
				-- 누군가의 회복 스킬로 체력이 찼다
				local hs = byId[e.hero]
				if hs then
					sendSelf(hs)
					fire("Healed", hs.player, e.amount, if typeof(e.fx) == "string" then e.fx else e.mote == true) -- (둘째 = 무니 「가호」의 달빛 방울 — 화면이 방울을 그린다 · 2026-11-19)
				end
			elseif e.type == "moonlit" then
				-- 무니의 만월의 치유(달무리 — 2026-11-21 · sim/caster.luau g.heal): 치유가 닿은 아군에게 잠시 받는 피해 −
				local hs = byId[e.hero]
				local H = COMBAT.kit.mooni.halo
				if hs and H and hs.hero.alive then
					Buffs.give(hs.hero, H.ward, 1, hs.hero.x, hs.hero.y, e.by) -- (by = 치유한 사람 — 나 자신이면 비운다)
					local life = H.cutT[math.clamp(e.n or H.need, 1, H.need)] -- (쓴 버블의 수만큼 오래 — 2026-11-23)
					hs.hero.buffs[H.ward].t, hs.hero.buffs[H.ward].dur = life, life
					sendSelf(hs)
					sendBuffs(hs)
				end
			elseif e.type == "buffs" then
				-- 스킬이 버프를 걸거나 거뒀다
				local hs = byId[e.hero]
				if hs then
					sendSelf(hs)
					sendBuffs(hs)
				end
			elseif e.type == "cool" then
				local hs = byId[e.hero]
				if hs then
					fire("Cool", hs.player, e.skill, 0)
				end
			elseif e.type == "ward" then
				-- 죽음의 가호가 쓰러질 피해를 버텼다: 그 버프가 사라졌다
				local hs = byUser[e.hero]
				if hs then
					sendSelf(hs)
					sendBuffs(hs)
				end
			elseif e.type == "rekindle" then
				-- 재점화(살라맨더)가 쓰러질 피해를 버텼다(2026-11-03): 방의 모두에게 그 자리 → 분홍 불기둥 · 내 버프 줄에는 다시 버틸 수 있을 때까지(selfView의 rekindle)
				toRoom(key, "Rekindle", e.hero, e.x, e.y)
			elseif e.type == "dodge" then
				local s = byId[e.hero]
				if s then
					fire("Dodge", s.player)
				end
			elseif e.type == "shield" then
				local s = byId[e.hero]
				if s then
					fire("Dodge", s.player, "shield") -- 수정 방벽의 보호막이 막았다(2026-12-03 — 화면이 「보호막」을 띄운다)
				end
			elseif e.type == "gim" then
				toRoom(key, "Gim", e) -- 보스의 기믹(불씨 도둑 두목 — 폭탄 · 단지 · 불씨 · 연막 · 갈고리 — sim/thiefgim.luau · 화면 thiefView.luau)
			elseif e.type == "pull" then
				local s = byId[e.hero]
				if s then
					-- 끌려오기 전에 보낸 옛 자리 보고는 버린다(간이 포탈과 같은 s.stale — 2026-12-13 S743). 전에는 「잠깐은 먼 보고도 받는다」(warpAt)여서,
					--  걷다가 끌려가면 늦게 온 옛 자리를 받아 버리고 끌려간 새 자리는 멀다고 되돌려 — 화면이 끌려갔다가 도로 튕겨 나왔다
					s.stale = World.now
					fire("Pull", s.player, e.x)
				end
			elseif e.type == "warp" then
				-- 기믹이 사람을 옮겼다(2026-11-27 — 종지기 「거꾸로 도는 바늘」: 3초 전의 자리로 · sim/clockgim.luau): 그 사람의 화면도 그 자리로
				local s = byId[e.hero]
				if s then
					s.stale = World.now -- (위 pull과 같다 — 되감기기 전에 보낸 자리를 받으면 도로 튕겨 나간다)
					fire("Warp", s.player, e.x, e.y)
				end
			end
		end
		if room.rift then
			-- 토벌: 바뀐 상태를 알리고, 완료면 보상 · 때가 되면 광장으로
			if room.rift.changed then
				room.rift.changed = false
				toRoom(key, "RiftView", Rift.view(room))
				if room.rift.state == "clear" and not room.rift.paid then
					room.rift.paid = true
					riftPay(key, room)
				end
			end
			if Rift.due(room) then
				local t = Rift.tier(room.rift.tier)
				local x, y = riftExitSpot(t)
				local back = if Rift.isDungeon(t) then t.door.scene else Rift.DATA.scene
				for _, s in here do
					if s.hero.alive then
						moveTo(s, back, x, y)
					end
				end
			end
		end
		if room.weekly then
			-- 주간 보스(2026-10-24 — sim/weekly.luau): 바뀐 상태를 알리고, 격파면 방의 사람마다 이번 주의 격파를 적는다 · 때가 되면 보스의 문 앞으로
			local Weekly = require(lune.sim.weekly) -- (world.luau의 지역 이름이 Luau의 한도에 닿아 여기서 부른다)
			local wk = room.weekly
			if wk.state == "fight" and not wk.taint then
				for _, s in here do
					if s.hero.dmgBoost or s.hero.god then
						wk.taint = true -- 보스 기록(2026-11-29): 관리자의 피해 배율 · 무적이 한 번이라도 있었던 판은 통째로 적지 않는다(World.bossLog)
					end
				end
			end
			if wk.changed then
				wk.changed = false
				toRoom(key, "WeekView", Weekly.roomView(room))
				if (wk.state == "clear" or wk.state == "fail") and not wk.logged then
					World.bossLog(room, here, wk.state) -- 레이드 보스 기록(2026-11-29 — 밸런스의 근거: 사람마다 DPS · 스킬의 몫 · 격파 / 실패 · 시간 · 쓰러짐)
				end
				if wk.state == "clear" and not wk.paid and wk.practice then
					-- 연습(2026-11-10 — sim/weekly.luau Weekly.cleared가 backAt을 적었다): 이번 주의 격파 · 칭호 · 보상의 방 · 최초 격파 없이 MVP만 — back초 뒤 문 앞으로(아래 Weekly.due)
					wk.paid = true
					local people = {}
					for _, s in here do
						table.insert(people, { id = s.hero.id, name = s.name, class = s.hero.class })
					end
					local res = Weekly.mvp(room, people)
					for _, s in here do
						fire("WeekMvp", s.player, { boss = wk.boss, mode = wk.mode, rows = res.rows, mvp = res.mvp, me = s.hero.id, practice = true })
					end
				end
				if wk.state == "clear" and not wk.paid then
					wk.paid = true
					local now = os.time()
					-- 격파(2026-10-28 — 보상은 보상의 방의 상자에서: sim/weekly.luau의 openBox · 사용자 "보스를 처치하면 자동으로 모두 보스 보상방으로 이동하고 …"):
					--  그 주의 격파로 적힌 사람 = 받을 사람(who) · 처음이면 그 난이도의 칭호. 드롭률 = 받을 사람 가운데 가장 높은 것(드롭률 쿠폰 · 패스) · 관리자가 걸어 둔 시험의 확률.
					--  box.after초 뒤 방의 사람 모두 보상의 방으로(아래 Weekly.toBox)
					local b = Weekly.boss(wk.boss)
					wk.who, wk.mul, wk.test = {}, 1, nil
					for _, s in here do
						local first = Weekly.mark(s.hero.rift, wk.boss, wk.mode, now)
						s.dirty = true
						Analytics.custom(s, "WeeklyClear", 1, wk.boss .. "_" .. wk.mode)
						if s.acct then
							require(lune.sim.winter).count(s.acct.wn, "boss", 1) -- 겨울 패스의 미션(2026-11-24 — 연습이 아닌 격파)
							World.winterMark(s, "boss", wk.boss, wk.mode) -- 눈꽃 여정(2026-11-27 — 그 보스 · 난이도)
						end
						if first then
							wk.who[s.hero.id] = true
							wk.mul = math.max(wk.mul, Cash.dropMul(s.hero))
							if s.rareTest then
								wk.test = math.max(wk.test or 0, s.rareTest)
							end
							local title = Weekly.giveTitle(s.hero, b, wk.mode)
							if title then
								fire("TitleGot", s.player, { title })
							end
						end
						fire("WeekPay", s.player, { boss = wk.boss, mode = wk.mode, first = first, view = Weekly.view(s.hero.rift, now) })
						-- 쓰러뜨리고 알리는 퀘스트(2026-11-27 — 단계 beat: 「물이 돌아온 우물」 · 「시각을 알리는 종」 · 「다시 잠든 뒷산」)
						if #Quests.onBeat(s.hero.quests, wk.boss) > 0 then
							fire("Quests", s.player, Quests.view(s.hero.quests))
						end
					end
					-- MVP(2026-11-07 — sim/weekly.luau의 Weekly.mvp · 로스트아크처럼): 피해 · 기믹 · 생존의 몫 · 두 사람 이상이면 MVP — 방의 사람 모두에게
					do
						local people = {}
						for _, s in here do
							table.insert(people, { id = s.hero.id, name = s.name, class = s.hero.class })
						end
						local res = Weekly.mvp(room, people)
						for _, s in here do
							fire("WeekMvp", s.player, { boss = wk.boss, mode = wk.mode, rows = res.rows, mvp = res.mvp, me = s.hero.id })
						end
					end
					World.firstClear(b, here, wk.mode) -- 최초 격파(2026-11-05 — 모든 서버를 통틀어 먼저 격파한 파티들 · 칭호 · 모든 서버에 알림 · first.mode가 있으면 그 난이도만 — 2026-11-27)
				end
			end
			if room.lavaNext then
				World.toStage(room, here, key) -- 방이 여럿인 보스: 다음 방으로(2026-11-04 용암 거인)
			end
			if Weekly.toBox(room) then
				wk.boxAt = nil -- 한 번만
				World.toBox(room, here)
			end
			if Weekly.due(room) then
				local b = Weekly.boss(wk.boss)
				local dsc = SCENES.scenes[b.door.scene]
				local dy = dsc.spawn.y
				for _, p in dsc.portals do
					if p.weekly == b.id then
						dy = p.y
					end
				end
				wk.backAt = nil -- 한 번만
				for _, s in here do
					moveTo(s, b.door.scene, b.door.x - 30, dy)
				end
			end
		end
		if room.box then
			-- 보상의 방(2026-10-28 — sim/weekly.luau): 상자가 열렸다 · 머무는 시간 · 다 되면 남은 것을 나누고 보스의 문 앞으로
			local Weekly = require(lune.sim.weekly) -- (지역 이름의 한도 — 여기서 부른다)
			Weekly.boxStep(room, dt)
			if room.box.changed then
				room.box.changed = false
				toRoom(key, "BoxView", Weekly.boxView(room))
			end
			if Weekly.boxDue(room) and not room.box.out then
				room.box.out = true -- (한 번만 — 받을 사람이 모두 떠나 먼저 끝난 방(World.boxLeave)이어도 남은 사람은 문 앞으로)
				World.boxSettle(room)
				local dscene, dx, dy = World.boxDoor(room.box.boss)
				for _, s in here do
					if not s.hero.alive then
						Hero.revive(s.hero)
					end
					moveTo(s, dscene, dx, dy)
				end
			end
		end
		if ticks % SNAP_EVERY == 0 and #room.mobs > 0 then
			local rows = World.snapDelta(room, room:snapshot(), World.now)
			if #rows > 0 then
				toRoom(key, "Snap", key, rows)
			end
		end
		-- 사람들의 자리: 둘 이상 있을 때만 보낸다
		if ticks % SNAP_EVERY == 0 and #here > 1 then
			local list = {}
			for i, s in here do
				list[i] = { s.hero.id, math.floor(s.hero.x + 0.5), math.floor(s.hero.y + 0.5), s.hero.dir, s.hero.alive }
			end
			toRoom(key, "Heroes", key, list)
		end
	elseif Rift.tierOfKey(key) or (SCENES.base(key) ~= key and select(2, require(lune.sim.channel).split(key)) <= 1) then
		-- (채널 2 이상의 사냥터 방(r5a1#c2)은 닫지 않는다 — 2026-11-14 사용자 "전체기로 사냥터 몹 잡은다음에 포탈 나갔다가 들어오면 몹이 바로 리젠되어버리는데 이거 악용 사냥법":
		--  전에는 파티마다 따로 된 방처럼 비면 닫아, 다시 들어가면 몹이 가득한 새 방이었다. 채널 1처럼 그대로 두면 아무도 없는 동안 방이 돌지 않아(room:step) 다시 나타나기까지 남은 시간도 멈춘다)
		if room.box then
			World.boxSettle(room) -- 보상의 방이 비었다(다들 나갔다): 줍지 않은 것을 받을 사람들에게(2026-10-28)
		end
		if room.weekly and room.weekly.state == "fight" and not room.weekly.logged then
			World.bossLog(room, {}, "quit") -- 싸우던 보스 방이 비었다(모두 나갔다 · 데스 카운트를 다 썼다) = 포기한 판(보스 기록 2026-11-29)
		end
		rooms[key] = nil -- 아무도 없는 따로 된 방(토벌 · 파티마다 따로 들어가는 장면 — r1c4#5)은 닫는다(다시 들어가면 새 방 — 스토리 보스도 체력이 가득한 채 새로 선다)
	elseif room.bosses then
		room:idle() -- 아무도 없는 방: 서 있던 스토리 보스를 치운다(다시 들어오면 체력이 가득한 채 새로 선다)
	end
end

function World.tick(dt: number)
	World.now += dt
	ticks += 1
	-- 밸런스 근거(2026-11-29 — 이번 주에 논 캐릭터 · 레벨 시간): 1분마다 저장소에 더한다
	World.statT += dt
	if World.statT >= 60 then
		World.statT = 0
		pcall(World.statFlush)
	end
	-- 때가 된 판정
	for i = #pending, 1, -1 do
		if pending[i].at <= World.now then
			local job = table.remove(pending, i)
			-- 하나가 잘못돼도(2026-10-18 검토) 나머지 판정 · 이 틱의 다른 일(버프 · 방 · 저장)은 이어 간다
			local ok, err = pcall(job.fn)
			if not ok then
				warn("[lune] 늦은 판정: " .. tostring(err))
			end
		end
	end
	World.guarded("bots", stepBots, dt)
	World.guarded("reveal", World.revealTick, dt) -- 보스의 출현(2026-11-05): 1초마다 — 떡밥 알림 · 출현 · 화면의 남은 시간
	-- 모든 서버의 접속자 목록(2026-11-12 — 관리 창 「매크로 → 모든 서버」): AdminCmd.PUSH초마다 이 서버의 사람들을 적는다
	if World.now >= (World.onlineAt or 0) then
		World.onlineAt = World.now + require(script.Parent.adminCmd).PUSH
		World.onlinePush()
	end
	-- 사람: 무적 · 벌칙 · 물약 대기 시간, 쓰러졌으면 마을에서 일어난다(World.stepSession — 한 사람의 오류가 다른 사람 · 방을 멈추지 않게 지켜서)
	for _, s in sessions do
		World.guarded("session", World.stepSession, s, dt)
	end
	-- 파티원의 체력과 자리(어느 맵)를 1초에 한 번 알린다
	if ticks % 20 == 0 then
		for _, party in book.parties do
			sendParty(party.members)
		end
	end
	-- 배: 때가 되면 닿는 곳(선장 곁)에 내려 준다
	for _, vs in sessions do
		if vs.voyage and vs.hero and World.now >= vs.voyage.at then
			local r = vs.voyage.route
			vs.voyage = nil
			local x, y = voyageLanding(r)
			moveTo(vs, r.to, x, y)
			fire("Voyage", vs.player, { arrived = r.to, dest = r.dest })
		end
	end
	-- 방: 사람이 있는 방만 돌린다(World.stepRoom — 한 방의 오류가 다른 방을 멈추지 않게 지켜서)
	for key, room in rooms do
		World.guarded("room", World.stepRoom, key, room, dt)
	end
end

-- 유료 상품의 창(2026-10-20 — 공방 js/lune/design/bm.js): a = 하는 일 · b = 그 값
--  "view" → 상품 표 · 보관함 · "buy" b = 상품 → 서버가 한도를 본 뒤 구매 창(주는 것은 ProcessReceipt) · "take" b = 보관함의 줄(없으면 모두) → 가방으로
--  "rename" b = 새 이름 → 이름 바꾸기 주문서 하나를 쓰고 이 캐릭터의 이름을 바꾼다(처음 지을 때와 같은 검사)
local function onCash(player, a: any, b: any)
	local s = sessions[player]
	if not s or not s.acct then
		return { ok = false, why = "아직 들어오지 않았다" }
	end
	local now = os.time()
	-- (2026-11-19 검토: 루나로 사는 중 · 선물하는 중 — 저장을 기다리는 사이 — 에는 보는 것만 받는다. 저장에 실패하면 그 전의 보관함으로 통째로 되돌리는데,
	--  그 사이에 「꺼내기」로 가방에 넣은 것은 가방에 남고 보관함에도 되살아나 둘이 될 수 있었다)
	--  (같은 날 검토 ②: 상점에 드나드는 것(enter · leave)은 보관함을 건드리지 않으니 받는다 — 막으면 사는 중에 「나가기」를 누른 사람이 화면은 나왔는데 서버에서는 상점 안에 남았다.
	--   사는 길이 오류로 끝나 표시가 풀리지 않은 채 남아도 60초 뒤에는 더 막지 않는다)
	if a ~= "view" and a ~= "leave" and a ~= "enter" and World.lunaHeld(s) then
		return { ok = false, why = "앞의 구매를 처리하는 중이다" }
	end
	if a == "view" then
		CashServer.recheck(s) -- 상점을 열 때 가지지 않았던 패스를 다시 묻는다(게임 밖에서 산 것 — 2026-10-24 · 30초에 한 번까지)
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = true
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil -- 로블록스 정책으로 선물을 보낼 수 없는 계정(2026-10-31 — 상점 창이 「선물하기」에 미리 적는다)
		return view
	elseif a == "enter" then
		-- 달빛 상점에 들어간다(2026-10-21): 마을에서만 · 살아 있을 때. 들어가 있는 동안 맵에서 빠진다(inRoom) — 다른 사람에게 사라졌다고 알린다
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 들어간다" }
		elseif not s.shop then
			if not Town.is(s.scene) then
				return { ok = false, why = SHOPSPACE.words.townOnly }
			elseif not s.hero.alive then
				return { ok = false, why = "쓰러져 있을 때는 들어갈 수 없다" }
			end
			s.shop = World.now
			local room = rooms[s.scene]
			if room then
				s.carrySums = room:takeRoam(s.hero) -- (리퍼의 소환수는 맡아 두었다가 나올 때 다시 놓는다 — 2026-12-01: 상점 안의 사람은 방의 사람 목록에서 빠져, 그대로 두면 방이 소환수를 거둔다)
				forgetIn(room, s.scene, s.hero) -- 남은 늦은 타를 버린다
			end
			sendWho(s.scene)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = true
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "leave" then
		-- 나온다: 들어간 자리로 다시(맵의 그림 · 몬스터 · 사람을 처음부터 받는다 — moveTo가 Revive로 그 장면을 보낸다)
		if s.shop and s.hero then
			s.shop = nil
			moveTo(s, s.scene, s.hero.x, s.hero.y)
			if s.carrySums and s.scene then
				roomOf(s.scene):bringRoam(s.hero, s.carrySums) -- 맡아 둔 소환수를 다시(남은 시간 그대로 — 방이 열릴 때 arrived가 화면에 알린다)
			end
			s.carrySums = nil
		end
		s.shop = nil
		return { ok = true }
	elseif a == "buy" then
		-- 루나로 산다(2026-11-11 — server/lune/modules/cash.luau CashServer.buy · 로블록스의 구매 창은 뜨지 않는다): 산 뒤의 상점 표(남은 루나)와 쓴 루나
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 산다" }
		end
		local pp = Cash.product(b)
		if pp and pp.kind == "pass" then
			-- 영구 게임 패스(2026-11-11 사용자 "패스는 아예 별도입니다 패스는 로벅스로 구매하게하면됩니다"): 로블록스의 게임 패스 구매 창(로벅스) — 산 순간은 PromptGamePassPurchaseFinished
			local okP, whyP = CashServer.promptPass(s, b)
			return { ok = okP, why = whyP, prompted = okP or nil }
		end
		local ok, got = CashServer.buy(s, b)
		local view = Cash.view(s.acct, os.time(), s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.spent = ok == true, if ok then nil else got, if ok then got else nil
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "charge" then
		-- 루나 충전(2026-11-11): 그 묶음의 로블록스 구매 창 → 결제가 끝나면 ProcessReceipt가 루나를 더하고 CashGot을 보낸다
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 충전한다" }
		end
		local ok, why = CashServer.charge(s, b)
		return { ok = ok, why = why }
	elseif a == "gift" then
		-- 선물하기(2026-10-31 — server/lune/modules/cash.luau CashServer.gift): { id = 상품, to = 받는 사람의 닉네임 } → 2026-11-11부터 루나로 보낸다(쓴 루나 · 산 뒤의 상점 표)
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 산다" }
		end
		local t = if typeof(b) == "table" then b else {}
		local ok, why, to, spent = CashServer.gift(s, t.id, t.to)
		local view = Cash.view(s.acct, os.time(), s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.to, view.spent = ok == true, why, to, spent
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "take" then
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 받는다" }
		end
		-- b = 줄(그 줄을 모두) · { i = 줄, n = 몇 개 }(나눠 받기 — 2026-11-06) · 없으면 모두
		--  (2026-12-12 S734: 「local moved, left = if … then 함수 else 함수」는 값을 하나만 받아 left가 늘 비었다 — 가방이 가득 찼을 때 · 받을 것이 없을 때 오류가 나 화면에 까닭이 뜨지 않았다)
		local row, part = b, nil
		if typeof(b) == "table" then
			row, part = b.i, b.n
		end
		local moved, left = Cash.take(s.hero, s.acct.bm, row, part)
		if moved > 0 then
			s.dirty = true
			sendBag(s)
			saveSoon(s)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = moved > 0
		view.moved = moved -- (옮긴 수 — 나눠 받기의 알림 · 2026-11-06)
		view.why = if moved > 0 then nil elseif left > 0 then "가방에 자리가 없다" else "받을 것이 없다"
		return view
	elseif a == "dupfix" then
		-- 겹침 보상을 그 아이템에 쓴다(2026-11-10 — sim/cash.luau의 dupfix: 운영자가 보낸 횟수 · 가방 캐시 탭의 「겹침 보상 받기」): 바로 저장(못 하면 되돌린다 — 결제와 같다)
		local before = Cash.pack(s.acct.bm)
		s.lunaBusy, s.lunaSeen = true, os.clock()
		local ok, got = Cash.dupfixUse(s.acct, b)
		if ok and not saveNow(s) then
			s.acct.bm = Cash.unpack(before, Account.MAX)
			ok, got = nil, "저장하지 못했다 — 다시 눌러 주세요"
		end
		s.lunaBusy = false
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, if ok then nil else got
		view.fixN = if ok then got else nil -- (받은 뒤의 가진 수 — 알림)
		return view
	elseif a == "giftItem" then
		-- 꺼낸 상자 결과물을 선물한다 (2026-11-11 사용자: "꺼내팔기 한다음에 경매장에 거래가능하게만들면된다 선물하기도 가능하게") — server/lune/modules/cash.luau CashServer.giftItem: { id = 가방의 물건, to = 닉네임 }
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 보낸다" }
		end
		local t = if typeof(b) == "table" then b else {}
		local ok, why, to = CashServer.giftItem(s, t.id, t.to)
		if ok then
			sendBag(s)
		end
		return { ok = ok, why = why, to = to }
	elseif a == "cosOut" then
		-- 상자 결과물 하나를 경매장에 올리는 물건으로 꺼낸다(2026-11-11 — sim/cash.luau Cash.cosOut · 가방 캐시 탭의 「물건으로 꺼내기」): 바로 저장(못 하면 계정 · 가방을 되돌린다 — 결제와 같은 조심)
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 꺼낸다" }
		end
		local before = Cash.pack(s.acct.bm)
		s.lunaBusy, s.lunaSeen = true, os.clock() -- (2026-11-19 검토 ④: 저장을 기다리는 사이 다른 캐시 · 아이템 요청을 받지 않는다 — 꺼낸 물건을 그 사이 창고로 옮겨 두면, 저장이 실패했을 때 보관함은 되살아나고 물건도 남았다)
		local ok, why = Cash.cosOut(s.acct.bm, s.hero, b)
		if ok and not saveNow(s) then
			if Bag.take(s.hero, "bm_cos_" .. tostring(b), 1) then -- 꺼낸 물건을 되찾았을 때만 보관함을 되돌린다
				s.acct.bm = Cash.unpack(before, Account.MAX)
			end
			ok, why = nil, "저장하지 못했다 — 다시 눌러 주세요"
		end
		s.lunaBusy = false
		if ok then
			sendBag(s)
			if s.scene then
				sendWho(s.scene) -- (꺼낸 것이 끼고 있던 것과 상관없어도 — 가진 수가 바뀐 펫 · 탈것을 방 사람들의 모습과 맞춘다)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "pet" or a == "petAdd" or a == "petOff" then
		-- 펫을 꺼낸다 · 넣는다(이름표 — 꺼내 둔 것이면 넣고 아니면 꺼낸다: 셋까지 · 2026-10-30) · 모두 넣는다(false) — 계정의 모든 캐릭터가 같이(2026-10-20)
		--  petAdd · petOff = 같은 펫을 하나 더 꺼낸다 · 하나 넣는다(가진 수만큼 — 2026-11-10 뽑기의 「하나 더」)
		local ok, why
		if a == "pet" then
			ok, why = Cash.setPet(s.acct, b, if typeof(b) == "string" then table.find(Cash.petsOut(s.acct.bm), b) == nil else nil)
		else
			ok, why = Cash.petOne(s.acct, b, a == "petAdd")
		end
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "wskin" then
		-- 캐시 무기를 장착한다(이름표) · 해제한다(false) — 지금 캐릭터의 무기(2026-11-03 사용자 "무기스킨 캐릭마다 낄수있게" — 전에는 계정의 모든 캐릭터) → 방 사람들의 화면에도(Who)
		local ok, why = Cash.setWskin(s.acct, b, s.hero)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "bubble" then
		-- 말풍선 꾸밈을 장착한다 · 해제한다(false) — 계정의 것(2026-11-07 — 데미지 스킨과 같다 · 같은 맵의 사람에게 이름표로 알린다)
		local ok, why = Cash.setBubble(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "ntag" then
		-- 이름표 테두리를 장착한다 · 해제한다(false) — 계정의 것(2026-11-10 이름표 테두리 상자 — 말풍선 꾸밈과 같다 · 같은 맵의 사람에게 이름표로 알린다)
		local ok, why = Cash.setNtag(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "dskin" then
		-- 데미지 스킨을 장착한다(이름표) · 해제한다(false) — 계정의 것(2026-10-29 할로윈 · 사용자 "데미지스킨은 캐시탭에서 꼈다 뺏다 할수있어야하고") → 방 사람들의 화면에도(Who)
		local ok, why = Cash.setDskin(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "ride" then
		-- 탄다(탈것의 이름표 — 고른 것도 바뀐다) · 내린다(false). 사다리 위에서 감추는 것은 화면이 한다
		local ok, why = true, nil
		if b == false then
			s.riding = false
		else
			ok, why = Cash.setMount(s.acct, b)
			if ok then
				s.riding = true
				s.dirty = true
				saveSoon(s)
			end
		end
		if s.scene then
			sendWho(s.scene)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.riding = ok == true, why, s.riding == true
		return view
	elseif a == "pass" then
		-- 달빛 패스: 고른 칸(b)의 보상 하나를 보관함에(물약은 이 캐릭터의 레벨의 것) — 2026-11-30 골라 받기(그 전: 받을 수 있는 보상을 모두)
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 받는다" }
		end
		local got = Cash.passClaim(s.acct, now, s.hero.level, s.hero.level, b)
		if got > 0 then
			s.dirty = true
			saveSoon(s)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = got > 0
		view.got = got
		view.why = if got > 0 then nil else "받을 보상이 없다"
		return view
	elseif a == "rename" then
		local h = s.hero
		local c = s.cid and Account.find(s.acct, s.cid)
		if not h or not c then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		elseif Bag.count(h, "bm_rename") <= 0 then
			return { ok = false, why = "이름 바꾸기 주문서가 없다" }
		elseif typeof(b) ~= "string" or b == c.name then
			return { ok = false, why = "새 이름을 적어 주세요" }
		elseif s.renameBusy then
			return { ok = false, why = "앞의 일을 처리하고 있습니다. 잠시만 기다려 주세요" }
		end
		-- (2026-11-19 검토: 주문서를 먼저 쓴다 — 그 전에는 「있는가」만 보고 이름을 저장소에 묻는 사이(기다림)에 주문서를 창고로 옮겨 두면, 끝에 쓰는 것이 말없이 실패해 주문서 없이 이름이 바뀌었다.
		--  이름을 못 쓰게 되면 주문서를 돌려준다 · 묻는 동안 또 누른 것은 받지 않는다)
		if not Bag.take(h, "bm_rename", 1) then
			return { ok = false, why = "이름 바꾸기 주문서가 없다" }
		end
		s.renameBusy = true
		local passed, ok, why = pcall(function()
			local ok2, why2 = nameFree(s, b, c.id)
			if ok2 then
				ok2, why2 = claim(s, b)
			end
			return ok2, why2
		end)
		s.renameBusy = nil
		if not passed or not ok or s.hero ~= h then
			-- 못 바꿨다: 주문서를 돌려준다 — 이 캐릭터의 가방에(들어가면) · 아니면 계정의 구매 보관함에
			--  (2026-12-11 S722: 전에는 돌려준 결과를 보지 않았다 — 이름을 묻는 사이 소비 탭이 차거나 캐릭터를 바꾸면(바꾸기 전 캐릭터는 이미 주문서 없이 저장됐다) 유료 주문서가 사라졌다)
			if not (s.hero == h and Bag.give(h, "bm_rename", 1)) then
				Cash.toBox(s.acct.bm, "bm_rename", 1)
			end
			s.dirty = true
			saveSoon(s)
			sendBag(s)
			return { ok = false, why = if passed and typeof(why) == "string" then why else "잠시 뒤에 다시 확인해 주세요" }
		end
		local old = c.name
		c.name, s.name = b, b
		if old ~= "" then
			pcall(Store.freeName, Account.nameKey(old), player.UserId)
		end
		markName(s)
		s.rankSent = nil
		pushRank(s)
		sendBag(s)
		sendSelf(s)
		saveNow(s)
		return { ok = true, name = b }
	elseif a == "pick" then
		-- 선택 상자(2026-11-10 상자 판매 바로잡기): b = 고른 것의 이름표 → 그 상자의 선택 상자를 하나 쓰고 그것을 준다(가진 것이면 하나 더) · 바로 저장 · 가방 · 상점 상태 · 방 사람들
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		end
		local ok, got = Cash.pickBox(s.hero, s.acct, b)
		if ok then
			s.dirty = true
			sendBag(s)
			saveNow(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, if ok then nil else got
		view.picked = if ok then b else nil
		view.pickedN = if ok then got else nil
		return view
	elseif a == "dye" then
		-- 염색약(2026-10-22 — sim/dye.luau · 사용자 "무기 색깔 바꾸는거 할수있어? 로브색깔이나"): b = { part = point · robe, id = 색 · "base"(원래) }.
		--  그 곳의 염색약을 하나 쓰고 이 캐릭터의 색을 바꾼다 → 저장 · 방 사람들의 화면(Who — 다른 사람에게도 그 색으로)
		local Dye = require(lune.sim.dye)
		local h = s.hero
		local part = if typeof(b) == "table" then b.part else nil
		local item = Dye.ITEM[part]
		if not h or not item then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		elseif Bag.count(h, item) <= 0 then
			return { ok = false, why = Dye.data.words.none }
		end
		local ok, why = Dye.apply(h, part, b.id)
		if not ok then
			return { ok = false, why = why }
		end
		Bag.take(h, item, 1)
		sendBag(s)
		sendSelf(s)
		if not s.shop then
			sendWho(s.scene)
		end
		saveNow(s)
		return { ok = true, part = part, id = b.id, name = Dye.name(part, b.id), look = h.look }
	end
	return { ok = false, why = "모르는 요청" }
end

-- 보관함(acct.bm)을 저장하는 중인가(2026-11-19 검토 ④ — s.lunaBusy: 루나 구매 · 선물 · 꺼내기 · 쿠폰이 저장을 기다리는 사이. 실패하면 그 전의 보관함으로 통째로 되돌리므로 그 사이 보관함 · 가방을 건드리는 요청을 받지 않는다).
--  표시가 60초 넘게 남아 있으면(그 길이 오류로 끝났다) 더는 막지 않는다
function World.lunaHeld(s): boolean
	if not s.lunaBusy then
		return false
	end
	s.lunaSeen = s.lunaSeen or os.clock() -- (표시를 세운 곳이 그때를 적는다 — 없으면 지금부터)
	return os.clock() - s.lunaSeen < 60
end

-- 하는 동안 그 캐릭터가 나가지 않게 세어 둔다(2026-12-12 S734): 저장소를 기다리는 일이 끝난 뒤에 캐릭터를 저장하고 내보낸다(marketIdle). 오류는 그대로 다시 던진다
function World.held(s, fn, ...)
	s.holdN = (s.holdN or 0) + 1
	local out = table.pack(pcall(fn, ...))
	s.holdN -= 1
	if not out[1] then
		error(out[2], 0)
	end
	return table.unpack(out, 2, out.n)
end
-- 요청을 받는 문(2026-11-19 검토): 캐릭터 고르기로 나가는 중(s.leaving — 저장소에 쓰는 사이)인 사람의 요청은 버린다. World.start가 이 문을 거쳐 등록한다
function World.gated(net)
	return setmetatable({
		OnServer = function(name: string, fn)
			return net.OnServer(name, function(player, ...)
				local s = sessions[player]
				if s and s.leaving then
					return nil
				end
				if not s or name == "Chars" or name == "Ready" then -- (나가는 일 자신은 세지 않는다 — 저를 기다리게 된다)
					return fn(player, ...)
				end
				return World.held(s, fn, player, ...)
			end)
		end,
	}, { __index = net })
end

function World.start()
	local Net = World.gated(Net) -- (이 함수 안의 Net.OnServer는 모두 문을 거친다)
	-- Studio에서만(2026-11-24): Workspace의 속성 LuneDate("2026-12-05")가 있으면 이벤트 창 · 겨울 카운트다운 · 겨울 이벤트의 시계를 그 날로 — 날짜가 되기 전에 미리 본다(sim/eventTab.luau)
	if inStudio() then
		pcall(function()
			require(lune.sim.eventTab).previewDate(game:GetService("Workspace"):GetAttribute("LuneDate"))
		end)
	end
	-- 플레이어 데이터 기록(server/lune/modules/analytics.luau): 관리자 · 확인용 캐릭터 · 봇은 적지 않는다. 달돈 · 진행을 바꾸는 요청은 Analytics.wrap으로 감싼다(무엇이 달돈을 바꿨는가)
	Analytics.init({
		skip = function(s)
			return s.guest == true or isBot(s.player) or Admin.isId(s.player.UserId)
		end,
	})
	listenSold() -- 다른 서버에서 내 서버의 사람의 물건이 팔렸다는 알림(2026-10-18)
	-- 룬 · 별똥별 조각(2026-11-07 — modules/runeGuard.luau): 방 · 그 방의 사람들을 넘겨 준다 · 화면이 보낸 것(↑로 해방 · 화살표 · 별똥별 줍기)
	require(script.Parent.runeGuard).bind({ roomOf = roomOf, sessionsIn = function(key: string)
		return inRoom(key)
	end })
	Net.OnServer("Rune", function(player, action, a, b)
		local s = sessions[player]
		if not s or not s.hero then
			return nil
		end
		return require(script.Parent.runeGuard).onRemote(s, action, a, b)
	end)
	-- 관리자의 확성기(2026-10-21): 다른 서버에서 보낸 것도 이 서버의 모두에게(캐릭터 고르기 화면에 있는 사람도)
	require(script.Parent.megaphone).start(function(text: string)
		for p in sessions do
			fire("Megaphone", p, text)
		end
	end)
	-- 보스의 최초 격파(2026-11-05): 어느 서버에서 자리를 얻은 파티가 나오면 이 서버의 모두에게(화면 위 큰 알림 · 채팅 — 클라이언트 boot.luau의 FirstClear)
	require(script.Parent.firstClear).start(function(news)
		local bb = require(lune.sim.weekly).boss(news.boss)
		local view = { boss = if bb then bb.name else news.boss, n = news.n, max = news.max, names = news.names, test = news.test == true, mode = if bb and bb.first then bb.first.mode else nil } -- mode = 그 난이도만 세는 보스(「하드 검은 심장의 잔재」 — 2026-11-27)
		for p in sessions do
			fire("FirstClear", p, view)
		end
	end)
	-- 만렙 최초 달성(2026-10-24): 어느 서버에서 처음 만렙이 나오면 이 서버의 모두에게 축하 알림 · 레벨 판을 바로 다시 읽는다(1위 박제)
	require(script.Parent.firstMax).start(function(rec)
		rankCache = nil
		for p in sessions do
			fire("FirstMax", p, { name = rec.name, class = rec.class, level = N.MAX_LEVEL })
		end
	end)
	-- 칭호(2026-10-26): 만렙 열 사람의 기록을 읽어 둔다(주는 것은 1초마다 — 아래 사람마다의 일)
	--  Lv.200 세 사람(2026-11-11 사용자 "200만렙 달성 이벤트랑 칭호, 3명까지 칭호주고 150때랑 똑같아"): 새로 적히면(이 서버든 다른 서버든) 이 서버의 모두에게 축하 알림 · 레벨 판을 다시 읽는다
	require(script.Parent.titles).onCap(function(d)
		rankCache = nil
		for p in sessions do
			fire("FirstMax", p, { name = d.name, class = d.class, level = N.LEVEL_CAP, rank = tonumber(d.rank) or 1 })
		end
	end)
	require(script.Parent.titles).start()
	-- 관리자의 선물(2026-10-29): 다른 서버에서 「그 계정에 보냈다」 — 이 서버에 있으면 다음 1초에 상자를 연다(사람마다의 일)
	require(script.Parent.gifts).start(function(uid: number)
		local t = byUser[uid]
		if t then
			t.giftKey = nil
			t.bmGiftDone = nil -- (달빛 상점의 선물 상자도 — 2026-10-31)
			t.bmGiftPing = (t.bmGiftPing or 0) + 1
		end
	end)
	-- 관리자의 조치(2026-11-12 — adminCmd.luau): 다른 서버에서 「그 계정의 상자에 적었다」 — 이 서버에 있으면 다음 1초에 꺼내 한다
	require(script.Parent.adminCmd).start(function(uid: number)
		local t = byUser[uid]
		if t then
			t.admqKey = nil
		end
	end)
	-- 칭호를 단다 · 뗀다(능력치 창의 「칭호」 줄 — ""이면 뗀다). 가진 것만 — 방 사람들의 이름표에도 바로
	-- 시퀀스 하나를 바꾼다(2026-10-30 — 시퀀스 창): 가지("skill" · "buff") · 번호 · 넣은 것들(Hero.setSeq가 거른다) → 내 상태(Self)로 돌려준다
	Net.OnServer("Sequence", function(player, kind, k, list)
		local s = sessions[player]
		if s and s.hero and not s.guest and Hero.setSeq(s.hero, kind, k, list) then
			s.dirty = true
			sendSelf(s)
		end
	end)
	-- 버프 줄의 칸을 오른쪽 클릭(2026-12-05 사용자 "버프나 리퍼 소환수 이런거 마우스 우클릭으로 우측상단애있는 버프아이콘누르면 해제되게해야해"):
--  리퍼의 소환수 = 방에서 거둔다(Room:dismiss) · 스킬의 버프 = 남은 시간을 0으로(다음 걸음의 Buffs.tick이 끝난 것으로 거두고 알린다 — 살라맨더 폭주의 열기도 그 길로) ·
--  보스 기믹의 버프(gim)는 풀지 않는다
	Net.OnServer("BuffOff", function(player, id)
		local s = sessions[player]
		if not s or not s.hero or typeof(id) ~= "string" then
			return
		end
		local h = s.hero
		if table.find(Kit.SUMS, id) then
			local room = s.scene and rooms[s.scene]
			if room then
				room:dismiss(h, id)
			end
			return
		end
		local b = h.buffs and h.buffs[id]
		local def = Buffs.data[id]
		if b and b.t > 0 and def and not def.gim then
			b.t = 0
		end
	end)
	Net.OnServer("Title", function(player, id)
		local s = sessions[player]
		if s and s.hero and require(lune.sim.titles).wear(s.hero, id) then
			s.dirty = true
			sendSelf(s)
			sendWho(s.scene)
		end
	end)
	-- 달빛 상점 안(s.shop)에서는 받지 않는 일 — 움직임 · 기술 · 줍기 · 물약 · 문 · 경매장 · 퀘스트 · 아이템 …(맵에서 빠져 있다 — 2026-10-21)
	World.studio = select(2, pcall(function() return RunService:IsStudio() end)) == true -- Studio에서 도는가(만렙 최초 달성을 적지 않는다 — 2026-10-24)
	require(script.Parent.reveal).start(World.studio, os.time()) -- 보스의 출현 시각(2026-11-05 — 이 판으로 처음 켜진 서버가 「지금 + 1시간」을 적는다 · Studio는 기억에만)
	local function outside(fn)
		return function(player, ...)
			local s = sessions[player]
			if s and s.shop then
				return nil
			end
			return fn(player, ...)
		end
	end
	World.outside = outside
	onMove, onTravel, onTut, onCine, onHop, onSkill, onReturn = outside(onMove), outside(onTravel), outside(onTut), outside(onCine), outside(onHop), outside(onSkill), outside(onReturn)
	onPickup, onPetPick, onPotion, onDaily, onBond, onRift, onSail = outside(onPickup), outside(onPetPick), outside(onPotion), outside(onDaily), outside(onBond), outside(onRift), outside(onSail)
	onItem, onQuest = outside(onItem), outside(onQuest)
	Net.OnServer("Ready", onReady)
	Net.OnServer("Move", onMove)
	Net.OnServer("Travel", Analytics.wrap("Travel", onTravel, World.session))
	Net.OnServer("Tut", Analytics.wrap("Tut", onTut, World.session))
	Net.OnServer("Cine", Analytics.wrap("Cine", onCine, World.session))
	Net.OnServer("Hop", Analytics.wrap("Hop", onHop, World.session))
	Net.OnServer("Skill", Analytics.wrap("Skill", onSkill, World.session))
	Net.OnServer("Return", Analytics.wrap("Return", onReturn, World.session))
	Net.OnServer("Pickup", Analytics.wrap("Pickup", onPickup, World.session))
	Net.OnServer("PetPick", Analytics.wrap("PetPick", onPetPick, World.session))
	Net.OnServer("Potion", Analytics.wrap("Potion", onPotion, World.session))
	Net.OnServer("Chars", onChars)
	Net.OnServer("Rank", onRank)
	-- 스케줄러 창(2026-11-03 — 메뉴 → 「스케줄러」 · 메이플 스케줄러처럼): 이 캐릭터의 일일 · 주간 할 일(보기만 — sim/schedule.luau가 셈한다 · 저장을 바꾸지 않는다)
	Net.OnServer("Schedule", function(player)
		local s = sessions[player]
		if not s or not s.hero then
			return nil
		end
		return require(lune.sim.schedule).view(s.hero, s.acct, os.time())
	end)
	-- 스케줄러의 바로가기(2026-11-27 사용자 "스케줄러에서 모든 컨텐츠 화살표버튼 눌러서 바로가기 기능추가해주고" — 메이플 스케줄러의 「이동」):
	--  그 줄이 열려 있는지(레벨 · 퀘스트 — 서버가 다시 셈한다) · 지금 있는 곳이 들판 · 마을인지 · 3초에 한 번인지 보고 그 컨텐츠의 자리(게시판 · 토벌대장 · 던전 · 보스의 문 앞)로 옮긴다.
	--  출석 줄 = { ok, attend }(화면이 출석 창을 연다 — 옮기지 않는다). 무료 — 제가 정한 것(sim/schedule.luau target · canLeave)
	Net.OnServer("ScheduleGo", Analytics.wrap("ScheduleGo", function(player, id)
		local s = sessions[player]
		if not s or not s.hero or typeof(id) ~= "string" then
			return nil
		end
		local Sched = require(lune.sim.schedule)
		local SW = require(lune.data["ui.generated"]).schedule
		local h = s.hero
		local t = os.clock()
		if s.goAt and t - s.goAt < Sched.GO_GAP then
			return { ok = false, msg = SW.goWait }
		end
		if not h.alive or h.inCheck or h.inCine or s.voyage or s.shop or s.loading then
			return { ok = false, msg = SW.goBusy }
		end
		local view = Sched.view(h, s.acct, os.time())
		local row = nil
		for _, list in { view.daily, view.weekly } do
			for _, r in list do
				if r.id == id then
					row = r
				end
			end
		end
		if not row or not row.go then
			return { ok = false, msg = SW.goLock } -- (잠긴 줄 · 없는 줄 — 메이플: 선행 조건을 못 채운 컨텐츠는 이동이 제한된다)
		end
		local to, x, y = Sched.targetRow(row) -- (받을 보스 퀘스트가 있는 줄 = 그 주민 앞 — 2026-12-04 S616)
		if to == "attend" then
			return { ok = true, attend = true }
		end
		if not Sched.canLeave(s.scene) then
			return { ok = false, msg = SW.goHere }
		end
		if not to or not rawget(SCENES.scenes, to) or not x or not y then
			return { ok = false, msg = SW.goBusy }
		end
		s.goAt = t
		s.skill = nil
		moveTo(s, to, x, y)
		Analytics.custom(s, "ScheduleGo", 1, id)
		return { ok = true }
	end, World.session))
	-- 탄 채 대쉬(2026-11-03 사용자 "탈것 타고 대쉬하면 탈것 내려지거든? 그게아니라 탈것대쉬가 나가야하는거야"): 기술이 아니라서 내리지 않는다. 대쉬가 있는 탈것(ride.generated의 dash)을
	--  탄 동안 · 그 다시 쓰기(조금 너그럽게) 밖이면 같은 방의 다른 사람들에게 알린다(그 화면에 탈것의 잔상). 움직임은 Move가 나른다 — 서버의 이동 몫(1초에 300점)이 그대로 막는다
	Net.OnServer("RideDash", function(player, x, y, dir)
		local s = sessions[player]
		local bm = s and s.acct and s.acct.bm
		if not s or not s.hero or not s.riding or not bm or typeof(bm.mount) ~= "string" then
			return
		end
		local d = nil
		for _, m in require(lune.data["ride.generated"]).mounts do
			if m.id == bm.mount then
				d = m.dash
			end
		end
		if not d or World.now - (s.rideDashAt or -99) < d.cd - 0.15 then
			return
		end
		s.rideDashAt = World.now
		local h = s.hero
		if x ~= x or y ~= y or math.abs(x - h.x) > 120 or math.abs(y - h.y) > 120 then
			x, y = h.x, h.y -- (화면이 말한 자리가 서버가 아는 자리에서 멀거나 수가 아니면 서버의 자리로)
		end
		for _, o in inRoom(s.scene) do
			if o ~= s then
				fire("RideDashed", o.player, h.id, x, y, if dir < 0 then -1 else 1)
			end
		end
	end)
	Net.OnServer("Debug", onDebug)
	Net.OnServer("Admin", onAdmin)
	Net.OnServer("Keys", onKeys)
	Net.OnServer("Sound", onSound)
	-- 메뉴 단추의 차례(끌어 옮겼다 — 2026-11-06): 계정에 적고 곧 저장한다(꼴은 Account.setMenu가 본다)
	Net.OnServer("MenuOrder", function(player, list)
		local s = sessions[player]
		if s and s.acct and Account.setMenu(s.acct, list) then
			saveSoon(s)
		end
	end)
	-- 마을의 축포 상자(2026-11-10 — 공방 design/ambient.js의 launch · 즐길거리): 그 앞(주민 앞과 같은 거리)에서 ↑ → 같은 맵 모두의 화면에서 불꽃이 솟아 터진다.
	--  한 사람 L.gap초에 한 번 · 한 맵 L.roomGap초에 한 번(너무 잦으면 조용히 버린다 — 클라이언트가 「채우는 중」을 띄운다). 상과 상관없는 그림일 뿐이다
	-- 마을 눈싸움(2026-11-28 — server/lune/modules/snowFight.luau · shared sim/snowball.luau): "scoop" · "throw", 보는 쪽
	Net.OnServer("Snow", function(player, what, dir)
		local s = sessions[player]
		if not s or not s.hero then
			return
		end
		require(script.Parent.snowFight).on(s, what, dir, World.snowDeps())
	end)
	-- (눈싸움의 일을 맡길 것들 — 던질 때 · 한 판의 틱(위 10초 틱)이 같이 쓴다: 2026-12-01)
	World.snowDeps = function()
		return {
			sessions = sessions,
			toRoom = toRoom,
			fire = fire,
			sendSelf = sendSelf,
			give = function(t, n: number) -- 눈싸움 한 판의 눈꽃
				if Bag.give(t.hero, require(lune.sim.winter).DATA.coin.id, n) then
					sendBag(t)
					saveSoon(t)
					return true
				end
				return false -- (가방이 찼다 — snowFight.luau가 그 판을 하루의 수에서 되돌린다)
			end,
			title = function(t, id: string)
				if require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
				end
			end,
			-- 산타 레이드의 선물(2026-12-02): 겨울 이벤트의 보상 꼴 그대로(sim/winter.luau Winter.give — 눈꽃 · 쿠폰 · 상자 · 탈것) → 다 들어갔나
			giveList = function(t, list)
				if not t.hero or not t.acct then
					return false
				end
				local ok, _, titles = require(lune.sim.winter).give(t.acct, t.hero, list, Cash.bandOf(Cash.topLevel(t.acct, t.hero.level))) -- (상자 = 계정의 가장 높은 레벨대 — 크리스마스 선물과 같은 셈)
				if not ok then
					return false
				end
				if titles and #titles > 0 then
					fire("TitleGot", t.player, titles)
					markName(t)
				end
				sendBag(t)
				sendSelf(t)
				saveSoon(t)
				return true
			end,
		}
	end
	Net.OnServer("Firework", function(player)
		local s = sessions[player]
		local sc = s and s.hero and SCENES.scenes[s.scene]
		local L = SCENES.ambLaunch
		if not sc or not L or not s.hero.alive or not nearNpcId(s, L.id) then
			return
		end
		local now = os.clock()
		local room = roomOf(s.scene)
		if (s.fireAt and now - s.fireAt < L.gap) or (room.fireAt and now - room.fireAt < L.roomGap) then
			return
		end
		s.fireAt, room.fireAt = now, now
		local npc = nil
		for _, n in sc.npcs or {} do
			if n.id == L.id then
				npc = n
			end
		end
		if npc then
			toRoom(s.scene, "Fireworks", s.scene, npc.x, npc.y, math.random(1, 2000000000))
		end
	end)
	Net.OnServer("Daily", Analytics.wrap("Daily", onDaily, World.session))
	Net.OnServer("Attend", Analytics.wrap("Attend", onAttend, World.session))
	-- 겨울 카운트다운(2026-11-24 — sim/countdown.luau): "view" = 판(오늘 처음 도장이 찍혔으면 fresh — 화면이 창을 한 번 띄운다) · "claim" = 받지 않은 칸을 앞에서부터 모두(겨울 이벤트가 시작한 뒤에만)
	--  돌려주는 것 { view, fresh?, got?, why?("early" · "late" · 가방의 까닭), title?(받은 칭호의 이름표) }. 받은 것은 그 캐릭터의 기록(Analytics)에 남는다
	Net.OnServer("Countdown", Analytics.wrap("Countdown", function(player, action: string)
		local s = sessions[player]
		if not s or not s.hero or not s.acct then
			return nil
		end
		local Countdown = require(lune.sim.countdown)
		local now = Countdown.clock() + (s.evShift or 0) -- (evShift = 관리자의 이벤트 미리 보기 — 2026-11-24 밤)
		s.acct.cd = s.acct.cd or Countdown.new()
		local cd = s.acct.cd
		if action == "claim" then
			local got, why, title = Countdown.claim(cd, s.hero, now, Cash.bandOf(Cash.topLevel(s.acct, s.hero.level))) -- (band = the account's top level band: the size of the dust box / money bag)
			if got > 0 then
				s.dirty = true
				saveSoon(s) -- (one-time rewards were taken - write the account soon)
				Analytics.custom(s, "CountdownClaim", got, tostring(cd.got)) -- (how many cells this claim took · cells taken so far)
				sendBag(s) -- 가방 · 달돈 · 달가루 · 메뉴의 점
				if title then
					fire("TitleGot", s.player, { title }) -- 「칭호 획득」 알림(이벤트 상점의 칭호와 같은 길)
					markName(s) -- 칭호가 이름표에 달렸을 수 있다
					task.defer(sendWho, s.scene)
				end
				sendSelf(s)
			end
			return { view = Countdown.view(cd, now), got = got, why = why, title = title }
		end
		local fresh = s.cdFresh == true
		s.cdFresh = nil
		return { view = Countdown.view(cd, now), fresh = fresh }
	end, World.session))
	-- 크리스마스(2026-11-28 — sim/xmas.luau · 공방 design/winter.js의 WINTER.xmas): "view" = 판 · "claim" = 열린 선물 가운데 받지 않은 것을 모두(12-24 ~ 12-26) →
	--  { ok, msg, view, cash?(꾸밈 · 펫이 들어 있으면 가진 것) }. 받은 것은 그 캐릭터의 기록(Analytics)에. 시계 = 겨울 이벤트의 시계(관리자의 미리 보기면 그 날짜)
	Net.OnServer("Xmas", Analytics.wrap("Xmas", function(player, action: string)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Winter, Xmas = require(lune.sim.winter), require(lune.sim.xmas)
		local XW = Xmas.WORDS
		local now = Winter.clock() + (s.evShift or 0)
		s.acct.wn = s.acct.wn or Winter.new()
		local wn, h = s.acct.wn, s.hero
		local ok, msg = false, nil
		if action == "claim" then
			local n, bad, titles = Xmas.claim(wn, s.acct, h, now, Cash.bandOf(Cash.topLevel(s.acct, h.level)))
			ok = n > 0
			msg = if n > 0 then XW.done elseif bad == "off" then XW.off elseif bad == "none" then XW.none else XW.full
			if n > 0 then
				s.dirty = true
				saveSoon(s)
				sendBag(s)
				if #titles > 0 then
					fire("TitleGot", s.player, titles)
					markName(s)
				end
				task.defer(sendWho, s.scene) -- (말풍선 · 이름표 · 칭호가 남에게도 보이게)
				sendSelf(s)
				Analytics.custom(s, "XmasClaim", n, "")
			end
		end
		return { ok = ok, msg = msg, view = Xmas.view(wn, now),
			cash = if ok then Cash.view(s.acct, World.now, s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 윷놀이(2026-12-07 S670 — server yutGame.luau · 규칙 sim/yut.luau): 사용자 "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로"
	World.yutDeps = function()
		return {
			session = function(uid: number)
				return byUser[uid]
			end,
			fire = fire,
			saveSoon = saveSoon,
			title = function(t, id: string) -- 이긴 판 수의 칭호(design/yut.js titles)
				if t.hero and require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
					if t.scene then
						task.defer(sendWho, t.scene)
					end
				end
			end,
		}
	end
	Net.OnServer("Yut", Analytics.wrap("Yut", function(player, action: string, a: any, b: any)
		if not require(lune.data["yut.generated"]).live then
			return nil -- (게임에 내놓기 전 — 공방 design/yut.js live: 2026-12-07 S671 「지금은 게임에 넣지마」)
		end
		local s = sessions[player]
		if not s or not s.acct or not s.hero then
			return nil
		end
		return require(script.Parent.yutGame).on(s, action, a, b, World.yutDeps())
	end, World.session))
	-- 루돌프 레이싱(2026-12-08 S680 → 2026-12-09 S686 혼자 달리는 미니게임 — server raceGame.luau · 셈 sim/race.luau · 수 공방 design/winter.js WINTER.xmas.race):
	--  사용자 S686 "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어". 여기는 이음매만(한 번 지어 두고 쓴다)
	local raceDeps = nil
	World.raceDeps = function()
		if raceDeps then
			return raceDeps
		end
		local Xmas = require(lune.sim.xmas)
		local Town = require(lune.sim.town)
		raceDeps = {
			-- 지금 달릴 수 있나: 마을(채널의 방 포함 — 몬스터가 없는 곳: 달리는 동안 캐릭터는 그 자리에 서 있다)에서 살아 있을 때 · 매크로 확인 중은 아니다
			canRun = function(s): boolean
				return s.hero ~= nil and s.hero.alive and s.scene ~= nil and not s.hero.inCheck and Town.is(SCENES.base(s.scene))
			end,
			open = function(s): boolean
				return s.acct ~= nil and s.acct.wn ~= nil and require(lune.sim.race).on(Xmas.nowOf(s.acct.wn)) -- (12월 8일 ~ 1월 27일 — 크리스마스와 따로 · 관리자의 이벤트 미리 보기면 그 날짜: Winter.nowOf)
			end,
			at = function(s): number
				return Xmas.nowOf(s.acct and s.acct.wn)
			end,
			clock = os.clock,
			give = function(t, n: number) -- 한 판의 눈꽃(눈싸움과 같다 — 가방이 차면 false: raceGame이 그 판을 하루의 수에서 되돌린다)
				if Bag.give(t.hero, require(lune.sim.winter).DATA.coin.id, n) then
					sendBag(t)
					return true
				end
				return false
			end,
			title = function(t, id: string)
				if t.hero and require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
					if t.scene then
						task.defer(sendWho, t.scene)
					end
				end
			end,
			saveSoon = saveSoon,
			name = function(t): string
				return if t.hero and typeof(t.hero.name) == "string" then t.hero.name else (t.name or "?")
			end,
		}
		-- 전체 순위(2026-12-09 S695 — 모든 서버가 같이 쓰는 순위판 · 이벤트마다 이름: LuneRace_<시작하는 날>)
		local RD = require(lune.sim.race).DATA
		local raceBoard = ("LuneRace_%04d%02d%02d"):format(RD.from[1], RD.from[2], RD.from[3])
		raceDeps.rankRaise = function(uid: number, score: number, name: string): boolean
			return Store.raceRaise(raceBoard, uid, score, name)
		end
		raceDeps.rankTop = function(n: number)
			return Store.raceTop(raceBoard, n)
		end
		raceDeps.rankName = Store.raceName
		return raceDeps
	end
	Net.OnServer("Race", Analytics.wrap("Race", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.acct or not s.hero then
			return nil
		end
		return require(script.Parent.raceGame).on(s, action, a, World.raceDeps())
	end, World.session))
	-- 병아리 지원(2026-12-05 S649 — sim/chick.luau · 공방 design/chick.js): "view" = 판 · "take" a = 레벨(성장 보상 한 칸 — 병아리 캐릭터로만) · "att" a = 칸(출석 한 칸 — 병아리 캐릭터로만 · 2026-12-06 S656)
	--  → { ok, msg, view, cash?(펫 · 이름표가 들어 있으면 가진 것) }. 받지 않는 계정이면 view = nil
	Net.OnServer("Chick", Analytics.wrap("Chick", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Chick = require(lune.sim.chick)
		local CW = Chick.WORDS
		local h = s.hero
		local ok, msg, titles = false, nil, {}
		local function why(code: string?): string
			return if code == "off" then CW.off elseif code == "not" then CW.notMine elseif code == "low" then CW.low elseif code == "wait" then CW.notYet
				elseif code == "had" then CW.had elseif code == "bad" then CW.bad else CW.full
		end
		if action == "pick" then
			-- 이미 키운 캐릭터를 병아리로 정한다(2026-12-05 S651 사용자 "레밸은 높아도 시작한지 5일 이내라면 키운캐릭터도 병아리지원받을수있고 이미완료한것도 보상받을수있게"):
			--  병아리 기록이 없고 계정이 시작한 지 5일 안일 때만(sim/chick.luau Chick.pick) · 지난 레벨의 성장 보상은 창의 칸을 눌러 받는다
			local picked = Chick.pick(s.acct, h, s.cid, os.time())
			ok = picked
			if picked then
				msg = Format.fill(CW.picked, { n = Chick.levelReady(s.acct, s.cid, h.level) })
				s.dirty = true
				saveSoon(s)
				sendSelf(s)
				Analytics.custom(s, "ChickStart", 1, "pick")
			else
				msg = CW.pickOff
			end
		elseif action == "take" or action == "att" then
			local band = Cash.bandOf(Cash.topLevel(s.acct, h.level))
			local n, bad, got = 0, "bad", {}
			if action == "take" then
				n, bad, got = Chick.takeLevel(s.acct, h, s.cid, a, band)
			else
				n, bad, got = Chick.takeAtt(s.acct, h, s.cid, a, band)
			end
			ok, titles = n > 0, got
			if ok then
				local give = if action == "take" then (Chick.LEVEL[a] or {}).give else Chick.DATA.attend.rewards[a]
				msg = Format.fill(CW.got, { what = require(lune.sim.winter).giftText(give or {}) })
				s.dirty = true
				saveSoon(s)
				sendBag(s)
				if #titles > 0 then
					fire("TitleGot", s.player, titles)
					markName(s)
				end
				task.defer(sendWho, s.scene) -- (이름표 · 칭호가 남에게도 보이게)
				sendSelf(s)
				Analytics.custom(s, if action == "take" then "ChickTake" else "ChickAtt", 1, tostring(a))
			else
				msg = why(bad)
			end
		end
		return { ok = ok, msg = msg, view = Chick.view(s.acct, s.cid, h.level, os.time()),
			cash = if ok then Cash.view(s.acct, World.now, s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — sim/winter.luau · 공방 design/winter.js의 WINTER.event): 이벤트 동안(12월 3일 ~ 1월 27일)만 — 그 밖의 때는 판만 돌려준다(on = false).
	--  (world.luau의 맨 위 지역 변수가 상한에 가까워 여기 안에 적는다 — 위의 Countdown과 같은 까닭)
	Net.OnServer("Winter", Analytics.wrap("Winter", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Winter = require(lune.sim.winter)
		local WW = Winter.WORDS
		local now = Winter.clock() + (s.evShift or 0) -- (evShift = 관리자의 이벤트 미리 보기 — 2026-11-24 밤)
		s.acct.wn = s.acct.wn or Winter.new()
		local wn, h = s.acct.wn, s.hero
		local band = Cash.bandOf(Cash.topLevel(s.acct, h.level))
		local ok, msg, big, cash = false, nil, nil, false
		local titles = {}
		local function why(code: string?): string
			return if code == "off" or code == nil then WW.off else if code == Bag.FULL or code == "full" then WW.full else code
		end
		-- (「collect」 = 눈꽃 모으기는 2026-11-30에 뺐다 — 사용자 "눈꽃 모으기는 삭제해  눈치우기랑 그 기반으로 사냥버프 충전하는것만 살려")
		-- 골라 받기(2026-11-30 사용자 "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해"): 버닝 · 여정 · 패스의 받기는 a = 받을 칸(없거나 꼴이 다르면 받지 않는다 — 모두 받는 길은 없다)
		if action == "hunt" then
			local allWas = wn.hunt.all
			local coin, bad, opened = Winter.huntClaim(wn, s.acct, h, now, band)
			if coin then
				require(script.Parent.snowTogether).add(wn.hunt.all - allWas) -- 모두 함께 눈사람(2026-12-01): 받은 「치우기」의 수를 모든 서버의 합에
				ok, msg = true, Format.fill(WW.huntGot, { n = coin })
				Analytics.custom(s, "WinterHunt", coin, tostring(wn.hunt.all))
				for _, b in opened do
					fire("Megaphone", s.player, Format.fill(WW.buffOpen, { what = Winter.buffText(b) }))
				end
			else
				msg = if bad == "week" then WW.huntWeekFull elseif bad == "none" then Format.fill(WW.huntNot, { n = Winter.DATA.hunt.perStep - wn.hunt.kills % Winter.DATA.hunt.perStep }) else why(bad)
			end
		elseif action == "buy" then
			local item = Winter.item(a)
			local done, text, jackpot, title = Winter.buy(wn, s.acct, h, a, now, band, math.random())
			ok, msg, big = done == true, text, jackpot
			if ok and item then
				cash = item.kind == "mount" or item.kind == "pet" or Winter.giveLook ~= nil and (item.kind == "dskin" or item.kind == "bubble" or item.kind == "ntag") -- (말풍선 · 이름표 — 2026-11-28)
				if title then
					table.insert(titles, title)
				end
				Analytics.custom(s, "WinterBuy", item.cost, item.id)
			end
		elseif action == "burn" then
			-- (2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식": 있는 캐릭터를 이 창에서 정하던 길을 닫았다 — 만들 때만(Chars "create"의 넷째))
			ok, msg = false, WW.burnNewOnly
		elseif action == "burnTake" then
			-- a = 받을 칸의 레벨(골라 받기 — 2026-11-30)
			local n, bad, got = 0, "pick", {}
			if typeof(a) == "number" and a == math.floor(a) and a >= 1 and a <= 1000 then
				n, bad, got = Winter.burnClaim(wn, s.acct, h, s.cid, now, band, a)
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "pick" then WW.pickBad elseif bad == "not" then WW.burnNot elseif bad == "low" then WW.burnLow else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterBurnTake", n, tostring(h.level))
			end
		elseif action == "journey" then
			-- 눈꽃 여정(2026-11-27): a = "m:<미션>" 그 미션 하나 · "c:<장>" 그 장의 보상(골라 받기 — 2026-11-30 · 그 전: 앞에서부터 모두)
			local n, bad, got = 0, "bad", {}
			if typeof(a) == "string" then
				n, bad, got = Winter.journeyClaim(wn, s.acct, h, now, band, a)
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "none" then WW.journeyNone elseif bad == "bad" then WW.pickBad else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterJourneyTake", n, "")
			end
		elseif action == "pass" then
			-- a = "free:<단계>" · "paid:<단계>" 그 칸 하나(골라 받기 — 2026-11-30 · 그 전: 두 줄을 앞에서부터 모두)
			local n, bad, got = 0, "bad", {}
			--  (2026-12-01 밤 — 패스가 두 장: "<장>:free:<단계>"로 지난 장의 닿은 칸도 받는다 · 장이 없으면 지금 장)
			if typeof(a) == "string" and #a <= 14 then
				local which, line, k = string.match(a, "^(%d?):?(%a+):(%d+)$")
				if line then
					n, bad, got = Winter.passClaim(wn, s.acct, h, now, band, { line = line, step = tonumber(k), pass = if which ~= "" then tonumber(which) else nil })
				end
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "none" then WW.passNone elseif bad == "lock" then WW.passLock elseif bad == "bad" then WW.pickBad else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterPass", n, tostring(Winter.passStep(wn)))
			end
		elseif action == "premium" then
			local done, res = CashServer.winterPremium(s)
			wn = s.acct.wn -- (저장하지 못해 되돌렸으면 새 표다)
			ok, cash = done == true, true
			msg = if ok then Format.fill(WW.premiumGot, { name = (Winter.PASSES[wn.passN or 1] or {}).name or "" }) else tostring(res)
			if ok then
				Analytics.custom(s, "WinterPremium", res, "luna")
			end
		elseif action == "premiumGift" then
			-- 프리미엄 선물(2026-12-04 S615 — 사용자 "겨울패스 프리미엄 말하는거야"): a = 받는 사람의 닉네임 → 지금 장의 프리미엄을 그 사람에게(cash.luau CashServer.winterPremiumGift)
			local done, res, to, spent = CashServer.winterPremiumGift(s, a)
			ok, cash = done == true, true
			msg = if ok then Format.fill(WW.premiumGiftSent, { to = to or "", name = Winter.giftName(Winter.phaseOf(now)), n = Format.comma(spent or 0) }) else tostring(res)
			if ok then
				Analytics.custom(s, "WinterPremiumGift", spent or 0, "luna")
			end
		end
		if action == "stamp" or action == "stamps" or action == "snowman" or action == "rank" or action == "cal" then
			-- 겨울 내내의 받기(2026-12-01 — sim/winterMore.luau): 이번 주의 도장 · 도장 보상(a = 개수) · 눈사람 단계(a) · 등급(a = id) · 달력
			local done, res = Winter.moreClaim(wn, s.acct, h, action, a, now, band)
			local MW = Winter.More.WORDS
			if done then
				ok, titles = true, res
				msg = if action == "stamp" then MW.stampGot elseif action == "cal" then MW.calGot else nil
				Analytics.custom(s, "WinterMore", 1, action)
			else
				msg = if res == "not" then (if action == "stamp" then MW.stampNot else MW.notYet) elseif res == "got" then MW.got else why(res)
			end
		end
		if ok then
			Winter.apply(wn, h, s.cid, now) -- 버닝 · 사냥 버프 · 프리미엄의 덤을 다시 붙인다
			s.dirty = true
			saveSoon(s)
			sendBag(s)
			if #titles > 0 then
				fire("TitleGot", s.player, titles)
				markName(s)
			end
			if #titles > 0 or cash then
				task.defer(sendWho, s.scene)
			end
			sendSelf(s)
		end
		return { ok = ok, msg = msg, big = big, view = Winter.view(wn, s.acct, s.cid, now),
			cash = if cash then Cash.view(s.acct, World.now, s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 조작 타입을 바꿨다(2026-11-24 저녁 — 키 설정 창): 계정에 적고 · 바꿔 둔 키를 지운다(그 타입의 기본으로 돌아간다 — 화면도 그렇게 깐다)
	Net.OnServer("KeyType", function(player, id: string)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or (id ~= "arrow" and id ~= "wasd") then
			return
		end
		s.acct.keyType = id
		s.hero.keys = {}
		s.acct.keys = {}
		s.dirty = true
		saveSoon(s)
		sendSelf(s)
	end)
	Net.OnServer("Achieve", Analytics.wrap("Achieve", onAchieve, World.session))
	Net.OnServer("Bond", Analytics.wrap("Bond", onBond, World.session))
	Net.OnServer("Rift", Analytics.wrap("Rift", onRift, World.session))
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
			local room = rooms[s.scene]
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
		if party == true then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms and ms ~= s and ms.hero and ms.scene == s.scene and not ms.shop and not ms.leaving and not ms.hero.inCheck and #going < Weekly.DATA.party and not Weekly.canEnter(ms.hero, b, mode, now, practice == true) and not ms.hero.inCine then
					table.insert(going, ms)
				end
			end
			if #going < 2 then
				return reply(nil, Weekly.DATA.words.partyNone)
			end
		end
		World.enterWeekly(going, b, mode, practice == true)
		return reply(true)
	end), World.session))
	-- 그 사람들을 그 보스의 새 방(<방>#wn번호)으로(문 앞의 「입장」 · 파티 찾기의 「출발」 — 2026-11-05 떼어 냄)
	function World.enterWeekly(going, b, mode: string, practice: boolean?): string
		local Weekly = require(lune.sim.weekly) -- (지역 이름의 한도 — 여기서 부른다)
		weekSerial += 1
		local key = Weekly.key(b, mode, weekSerial, practice) -- (연습이면 <방>#wp… — 2026-11-10)
		local room = roomOf(key)
		local sc = SCENES.scenes[key]
		local group = {}
		for i, ms in going do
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
	Net.OnServer("Sail", Analytics.wrap("Sail", onSail, World.session))
	Net.OnServer("Market", Analytics.wrap("Market", onMarket, World.session))
	Net.OnServer("Cash", Analytics.wrap("Cash", onCash, World.session))
	Net.OnServer("Macro", function(player, action, a, b) -- 매크로 확인의 대답 · 「다시 확인」(2026-10-23 — modules/macroGuard.luau)
		local s = sessions[player]
		if not s or not s.hero then
			return { result = "bad" }
		end
		return require(script.Parent.macroGuard).onRemote(s, action, a, b)
	end)
	-- 로블록스 결제: 산 것은 이 셈으로만 준다(server/lune/modules/cash.luau)
	CashServer.start({
		sessionOf = function(userId)
			return byUser[userId]
		end,
		saveNow = saveNow,
		lunaHeld = World.lunaHeld, -- 보관함을 저장하는 중인가(60초 한도 — 2026-11-19 검토 ⑤)
		afterSpent = function(s)
			if Admin.is(s.player) or s.guest then
				return -- 관리자 계정은 후원 판에 올리지 않는다(2026-10-15)
			end
			local key = Rank.userKey(s.player.UserId)
			if s.name ~= "" then
				pcall(Store.rankInfoSet, key, { name = s.name, class = if s.hero then s.hero.class else false }, false)
			end
			pcall(Store.rankSet, "robux", key, s.acct.spent, false)
			rankCache = nil
		end,
		-- 선물(2026-10-31): 보낸 사람에게 「보냈다」 · 받은 사람에게 「누가 보낸 선물」(CashGot의 셋째 값) — 산 펫 · 탈것을 바로 꺼냈으면 방 사람들의 화면에도
		giftSent = function(s, key, to)
			fire("CashGot", s.player, key, { to = to })
		end,
		giftGot = function(s, key, from, more) -- (more = { luna } — 겨울 패스 프리미엄을 이미 가져 루나로 받았다 · 2026-12-04 S615)
			fire("CashGot", s.player, key, { from = from, luna = typeof(more) == "table" and more.luna or nil })
			if (Cash.PET[key] or Cash.MOUNT[key]) and s.scene then
				sendWho(s.scene)
			end
		end,
		notify = function(s, key)
			-- 뽑기 상자(2026-11-07 — sim/cash.luau의 lastBox): 무엇이 나왔는지 함께 보낸다(CashGot의 셋째 값 { box = 이름 · false = 가진 것뿐이라 윤슬 조각으로 })
			local lb = s.acct and s.acct.bm and s.acct.bm.lastBox
			if lb and lb.k == key then
				s.acct.bm.lastBox = nil
				fire("CashGot", s.player, key, { box = lb.got, n = lb.n }) -- (n = 가진 것이 나와 하나 더 받은 뒤의 가진 수 — 2026-11-10)
				if lb.got and s.scene then
					sendWho(s.scene) -- 나온 펫을 바로 꺼냈다(꺼내 둔 것이 없었으면) — 다른 사람의 화면에도
				end
				return
			end
			if Cash.lunaPack(key) then
				fire("CashGot", s.player, key, { luna = s.acct.bm.luna or 0 }) -- 루나 충전(2026-11-11): 더한 뒤의 루나를 같이(알림의 「지금 루나 n」)
				return
			end
			fire("CashGot", s.player, key)
			if Cash.product(key) and Cash.product(key).kind == "pass" and s.hero then
				sendSelf(s) -- 산 영구 패스의 효과(버프 줄의 「영구」 — 2026-10-22)
			end
			if (Cash.PET[key] or Cash.MOUNT[key]) and s.scene then
				sendWho(s.scene) -- 산 펫을 바로 꺼냈다(꺼내 둔 것이 없었으면) — 다른 사람의 화면에도
			end
		end,
		now = os.time,
	})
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
			instSerial += 1
			key = "ct_guild#" .. instSerial
			Guild.houses[gid] = key
		end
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
		leaveHouse = function(s, gid)
			World.guildLeave(s, gid)
		end,
	})
	-- 친구 · 귓속말(2026-11-27 — modules/friend.luau · 셈 sim/friend.luau · 공방 design/ui.js FRIEND): 여기는 이음매만
	require(script.Parent.friend).start({
		held = World.held,
		sessions = function()
			return sessions
		end,
		byUser = function(userId)
			return byUser[userId]
		end,
		fire = fire,
		saveNow = saveNow,
		placeFor = World.placeFor,
		shut = World.partyShut, -- (튜토리얼의 꿈 · 매크로 감옥에서는 친구 신청을 주고받지 못한다 — 파티의 초대와 같은 곳)
		isBot = function(o)
			return isBot(o.player)
		end,
		clock = os.time,
		store = if World.noStore then false else nil, -- (자동 검사: MemoryStore를 쓰지 않는다)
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
		instSerial += 1
		moveTo(s, "in_gboss#" .. instSerial, sc.spawn.x + 30, sc.spawn.y)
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
	Net.OnServer("Friend", Analytics.wrap("Friend", function(player, action, a)
		local s = sessions[player]
		if not s or s.shop then
			return nil
		end
		return require(script.Parent.friend).onRemote(s, action, a)
	end, World.session))
	Net.OnServer("Guild", Analytics.wrap("Guild", function(player, action, a, b)
		local s = sessions[player]
		if not s or s.shop then
			return nil
		end
		return require(script.Parent.guild).onRemote(s, action, a, b)
	end, World.session))
	Net.OnServer("Item", Analytics.wrap("Item", onItem, World.session))
	Net.OnServer("Party", onParty)
	Net.OnServer("Quest", Analytics.wrap("Quest", onQuest, World.session))
	onSkill2 = onSkill
	Net.OnServer("Slots", onSlots)
	Net.OnServer("TouchSlots", onTouchSlots)
	Net.OnServer("StatAdd", onStatAdd)
	Net.OnServer("StatAuto", onStatAuto)
	Net.OnServer("SkillUp", onSkillUp)
	Net.OnServer("SkillDown", function(player, id, n) -- 스킬 레벨을 내린다(2026-10-31 — 스킬 창의 「-」 · Hero.skillDown이 거른다)
		-- n = 한 번에 내릴 레벨(2026-11-19 사용자: "스킬 한번에 찍는기능 + 는 잘 되는데 -는 적용이 안되네" — 「한 번에 [n]」이 +에만 먹었다): 처음 주는 레벨 · 먼저 배워야 하는 스킬에서 멈춘다(한 레벨씩 Hero.skillDown)
		local s = sessions[player]
		local want = if typeof(n) == "number" and n == n then math.clamp(math.floor(n), 1, 200) else 1
		local done = 0
		-- (2026-11-19 검토: 초기화와 같은 조건 — 쓰러져 있거나 기술을 쓰는 중에는 안 된다. 그 전에는 아무 조건이 없었다)
		if not (s and s.hero and s.hero.alive) or (s.skill and World.now < s.skill.free) or roomOf(s.scene).caster:busy(s.hero) then
			return
		end
		while s and s.hero and typeof(id) == "string" and done < want and Hero.skillDown(s.hero, id) do
			done += 1
		end
		if done > 0 then
			s.dirty = true
			sendSelf(s)
		end
	end)
	Net.OnServer("SkillAuto", onSkillAuto)
	Net.OnServer("SkillReset", onSkillReset)
	-- 능력치 초기화: 찍은 능력치(힘 · 민첩 · 지능 · 운 · 체력)를 모두 되돌려 받는다 — 공짜 · 몇 번이든(2026-10-21 사용자: "스텟, 스킬 초기화 완전무료로 풀겠습니다")
	--  (이 파일의 지역 이름이 Luau의 한도(200)에 닿아 여기에 바로 적는다)
	-- 역마차(2026-10-26 — sim/coach.luau): 정류장의 마부 곁에서 같은 땅의 다른 정류장으로. 마부 곁 · 갈 곳 · 삯 · 달돈 · 몸의 상태를 서버가 다시 본다
	--  (이 파일의 지역 이름이 Luau의 한도(200)에 닿아 여기에 바로 적는다)
	Net.OnServer("Channel", Analytics.wrap("Channel", function(player, action, n) -- 채널(2026-11-12 — World.onChannel)
		return World.onChannel(player, action, n)
	end, World.session))
	Net.OnServer("Coach", Analytics.wrap("Coach", function(player, to)
		local Coach = require(lune.sim.coach)
		local W = Coach.WORDS
		local s = sessions[player]
		if not s or not s.hero then
			return nil
		end
		local h = s.hero
		if not h.alive or h.inCheck or h.inCine or s.voyage or s.shop or s.loading then
			return { ok = false, msg = W.busy }
		end
		if not nearNpcId(s, "coachman") then
			return { ok = false, msg = W.notHere } -- 마부 곁에서만(2026-10-26 사용자 "npc 통해서 이동하는거야")
		end
		if typeof(to) ~= "string" then
			return nil
		end
		to = SCENES.base(to) or to -- (2026-11-19 검토: 갈 곳은 맵의 이름으로만 — 「r1bv#123」처럼 방 번호를 붙여 보내면 그 이름의 방이 따로 지어져 혼자만의 마을에 들어갈 수 있었다. 채널은 place가 정한다)
		local fare = Coach.fare(s.scene, to)
		if not fare then
			return { ok = false, msg = if Coach.isStation(s.scene) then W.far else W.notHere }
		elseif h.money < fare then
			return { ok = false, msg = W.poor }
		end
		h.money -= fare
		s.dirty = true
		local x, y = Coach.spot(to)
		moveTo(s, to, x, y)
		Analytics.custom(s, "Coach", fare, to)
		return { ok = true, msg = Format.fill(W.done, { name = SCENES.scenes[to].name }) }
	end, World.session))
	-- 순간이동의 돌(2026-12-07 S674 — sim/tele.luau): 월드맵에서 고른 맵으로. 돌의 기간 · 영구 패스 · 떠나는 곳 · 가는 곳(들른 맵) · 몸의 상태 · 다시 가기까지를 서버가 다시 본다
	--  (이 파일의 지역 이름이 Luau의 한도(200)에 닿아 여기에 바로 적는다)
	Net.OnServer("Tele", Analytics.wrap("Tele", function(player, to)
		local Tele = require(lune.sim.tele)
		local W = Tele.WORDS
		local s = sessions[player]
		if not s or not s.hero or not s.acct then
			return nil
		end
		if typeof(to) ~= "string" or #to > 40 then
			return nil
		end
		local h = s.hero
		if not Tele.live() then -- (꺼져 있다 — 2026-12-08 사용자 "일단 막아야해")
			return { ok = false, msg = W.busy }
		end
		if not h.alive or h.inCheck or h.inCine or s.voyage or s.shop or s.loading then
			return { ok = false, msg = W.busy }
		end
		if not Tele.has(s.acct.bm, h, os.time()) then
			return { ok = false, msg = W.none }
		end
		if s.teleAt and World.now - s.teleAt < Tele.RULES.gap then
			return { ok = false, msg = W.wait }
		end
		local okFrom, whyFrom = Tele.from(s.scene)
		if not okFrom then
			return { ok = false, msg = whyFrom }
		end
		local okTo, whyTo = Tele.to(s.acct.ach and s.acct.ach.seen, s.scene, to)
		if not okTo then
			return { ok = false, msg = whyTo }
		end
		s.teleAt = World.now
		local x, y = Tele.spot(to)
		moveTo(s, to, x, y)
		Analytics.custom(s, "Tele", 0, to)
		return { ok = true, msg = Format.fill(W.done, { name = SCENES.scenes[to].name }) }
	end, World.session))
	-- 기간 이벤트의 상점(2026-10-29 — sim/event.luau · 할로윈의 호박 마녀의 상점 창): 기간 · 마녀 곁 · 사탕 · 가진 것 · 한도 · 가방(받을 자리)을 서버가 다시 본다
	--  (이 파일의 지역 이름이 Luau의 한도(200)에 닿아 여기에 바로 적는다)
	Net.OnServer("EventTrade", Analytics.wrap("EventTrade", function(player, evId, itemId)
		local Event = require(lune.sim.event)
		local s = sessions[player]
		if not s or not s.hero or not s.acct then
			return nil
		end
		local h, c = s.hero, s.acct.bm
		local e = Event.def(evId)
		local W = e and e.words
		if not e then
			return { ok = false, msg = "?" }
		elseif not Event.on(e.id) then
			return { ok = false, msg = W.off }
		elseif not h.alive or h.inCheck or h.inCine or s.voyage or s.shop or s.loading or not nearNpcId(s, e.npc) then
			return { ok = false, msg = W.far }
		end
		local item = Event.item(e, itemId)
		if not item then
			return { ok = false, msg = "?" }
		end
		local band = Cash.bandOf(Cash.topLevel(s.acct, h.level))
		local what = Event.what(e, item, h.level, band)
		local have = Bag.count(h, e.candy.id)
		local owned = Event.owned(e, item, h, c)
		if owned then
			return { ok = false, msg = if item.per == "day" then W.dayFull elseif item.limit then W.soldOut else W.once } -- (하루 한도 — 2026-10-31)
		elseif have < item.cost then
			return { ok = false, msg = Format.fill(W.short, { have = have, n = item.cost }) }
		end
		-- 받을 자리를 먼저 본다(사탕을 덜기 전에)
		local giveId, giveN = nil, 0
		if item.kind == "potion" then
			local pd = Items.potionFor(h.level)
			giveId, giveN = pd and pd.id, item.n
		elseif item.kind == "goods" then
			giveId, giveN = item.goods, item.n or 1
		end
		if giveId and Bag.room(h, giveId) < giveN then
			return { ok = false, msg = Bag.FULL }
		end
		Bag.take(h, e.candy.id, item.cost)
		local who = false -- 방 사람들의 화면이 바뀌는가(칭호 · 스킨)
		if giveId then
			Bag.give(h, giveId, giveN)
		elseif item.kind == "title" then
			local Titles = require(lune.sim.titles)
			if Titles.give(h, item.title) then
				fire("TitleGot", s.player, { item.title })
				who = true
			end
		elseif item.kind == "mount" then
			c.mounts[item.ride] = true
		elseif item.kind == "pet" then
			c.pets[item.ride] = true
			Cash.petAuto(c, item.ride)
			who = true
		elseif item.kind == "dskin" then
			c.dskins[item.dskin] = true
			c.dskin = c.dskin or item.dskin -- 낀 것이 없으면 바로 낀다(캐시 무기와 같다)
			who = true
		elseif item.kind == "dust" then
			-- 달가루 랜덤 상자(이어서 사용자 "달가루 상자는 더 비싸야해 … 엄청 조금줄수도 엄청 많이줄수도있는 랜덤박스로"): 서버가 굴린다 — 그 레벨대 달가루 상자의 x배(design/event.js의 roll)
			local got, pick = Event.dustRoll(item, band, math.random())
			h.dust += got
			what = Format.fill(W[pick.say or "dustGot"] or W.dustGot, { n = Format.comma(got) })
			item = table.clone(item)
			item.big = pick.big
		end
		if item.limit then
			Event.addCount(c, e, item) -- (하루 한도면 오늘의 수 — 2026-10-31)
		end
		s.dirty = true
		saveSoon(s)
		sendBag(s)
		sendSelf(s)
		if who then
			sendWho(s.scene)
		end
		Analytics.custom(s, "EventTrade", item.cost, e.id .. ":" .. item.id)
		return { ok = true, msg = if item.kind == "dust" then what else Format.fill(W.bought, { what = what }), big = item.big, view = Cash.view(s.acct, World.now, s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) }
	end, World.session))
	Net.OnServer("Coupon", function(player, text) -- 쿠폰(2026-10-21 — 셈은 CashServer.coupon)
		return CashServer.coupon(sessions[player], text)
	end)
	Net.OnServer("StatReset", function(player)
		local s = sessions[player]
		if s and s.hero and s.hero.alive and Hero.statsSpent(s.hero) then
			Hero.resetStats(s.hero)
			s.dirty = true
			sendSelf(s)
		end
	end)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(World.addPlayer, player)
	end)
	Players.PlayerRemoving:Connect(World.removePlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(World.addPlayer, player)
	end
	local saveT = 0
	local santaT = 0 -- 산타 레이드(2026-12-02 — server santaRaid.luau): 0.2초마다 걷기 · 던지기 · 내려오고 날아가는 때
	RunService.Heartbeat:Connect(function(dt)
		santaT += dt
		if santaT >= 0.2 and World.snowDeps then
			local d = math.min(santaT, 1)
			santaT = 0
			local okS, errS = pcall(require(script.Parent.santaRaid).step, World.snowDeps(), d, require(lune.sim.winter).clock())
			if not okS then
				warn("[santa] " .. tostring(errS))
			end
			if World.yutDeps then -- 윷놀이(2026-12-07 S670): 컴퓨터의 수 · 시간이 넘은 차례 · 끝난 판 닫기(0.2초마다)
				local okY, errY = pcall(require(script.Parent.yutGame).step, World.yutDeps())
				if not okY then
					warn("[yut] " .. tostring(errY))
				end
			end
		end
		-- 저장의 때를 먼저 센다(2026-10-18 검토: 틱에서 오류가 나면 그 뒤의 저장 세기까지 건너뛰어, 오류가 이어지면 영영 저장하지 않았다)
		saveT += dt
		if saveT >= SAVE_EVERY then
			saveT = 0
			task.spawn(World.saveAll, true)
		end
		World.saveDue()
		acc = math.min(acc + dt, TICK * 5)
		while acc >= TICK do
			acc -= TICK
			World.tick(TICK)
		end
	end)
end

-- 곧 저장하기로 한 것(saveSoon — 키 설정 · 퀵슬롯)의 때가 됐으면 저장한다
function World.saveDue()
	local now = os.clock()
	for _, s in sessions do
		if s.soon and now >= s.soon then
			s.soon = nil
			if (s.hero or s.orderSoon) and s.loaded and not s.guest and s.dirty then -- (orderSoon = 고르는 화면에서 캐릭터의 자리를 옮겼다 — 2026-12-04: 캐릭터가 없어도 저장한다)
				s.orderSoon = nil
				task.spawn(saveAccount, s)
			end
		end
	end
end

function World.stop()
	-- 서버가 닫힌다(Roblox가 기다려 주는 30초 안): 사람마다 따로 · 한꺼번에 저장한다 — 잠금 새로 고침 · 순위판은 건너뛴다
	--  (2026-10-18 검토: 한 사람씩 차례로 잠금 · 계정 · 순위판을 써서, 사람이 많으면 뒤쪽 사람의 마지막 1분이 저장되지 못할 수 있었다)
	stopping = true
	-- 보상의 방이 남은 채 서버가 닫힌다(업데이트 등 — 2026-12-03): 줍지 않은 것을 받을 사람들에게 넣은 뒤 저장한다(전에는 저장만 하고 상자의 보상은 사라졌다)
	for _, room in rooms do
		if room.box and not room.box.settled then
			pcall(World.boxSettle, room, { all = true })
		end
	end
	for _, s in sessions do -- 격파하고 보상의 방이 열리기 전이던 사람들(2026-12-12 S735)
		if s.hero and s.scene and rooms[s.scene] and rooms[s.scene].weekly then
			pcall(World.clearLeave, s, s.scene, true)
		end
	end
	for _, s in sessions do
		if (s.hero or s.dirty) and s.loaded and not s.guest then
			task.spawn(function()
				local ok, err = pcall(saveAccount, s)
				if not ok then
					warn("[lune] 저장하다 오류: " .. tostring(err))
				end
			end)
		end
	end
	-- 나가는 사람의 저장(World.removePlayer — 그 사람은 이미 sessions에서 빠져 위의 saveAll이 보지 못한다)이 아직 쓰이는 중이면 끝날 때까지 기다린다(길어도 STOP_WAIT초).
	--  혼자 하다가 나가면 서버가 곧바로 닫힌다 — 기다리지 않으면 마지막에 바꾼 것(키 설정처럼 방금 바꾼 것)이 저장되지 못한 채 서버가 닫힐 수 있다
	local waited = 0
	while saving > 0 and waited < STOP_WAIT do
		waited += task.wait(0.1) or 0.1
	end
	-- 서버가 닫힌다: 저장한 뒤에 잡고 있던 계정을 모두 푼다
	for _, s in sessions do
		if s.held and Store.unlock then
			pcall(Store.unlock, s.player.UserId)
		end
	end
end

return World
