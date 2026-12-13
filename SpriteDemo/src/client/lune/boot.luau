-- 「달의 계승자」(횡스크롤 MMORPG) 클라이언트의 시작점. shared/config/features.luau의 GAME이 "lune"일 때 client/init.client.luau가 부른다.
--  지금 단계(L2): 처음 오면 직업을 고르고(다섯), 마을과 사냥터를 오가고, 졸개를 기술로 잡아 경험치를 얻고, 떨어진 달돈을 Z로 줍고, 맞으면 체력이 줄고 물약(Ctrl)을 마신다.
--  내 캐릭터의 움직임은 여기서 셈한다(shared/lune/sim/physics.luau를 1/60초 걸음으로). 졸개 · 체력 · 경험치 · 돈의 진실은 서버가 갖는다 —
--  여기는 "하고 싶다"를 보내고, 서버가 알려 준 것을 그린다.
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local lune = ReplicatedStorage.shared.lune
require(lune.sim.tune).client() -- 실시간 숫자(2026-12-13 S744 — 서버가 Configs의 「lune_tune」으로 덮은 표를 화면도 같게 · 다른 모듈이 표를 읽기 전에)
local P = require(lune.sim.physics)
local Wind = require(lune.sim.wind) -- 바람 기둥 · 튀는 구름 · 날개 발판(2026-12-09 S698 — 날개 발판 위의 ↑ · 폰의 상호작용 단추 = 난다)
local Net = require(lune.net.net)
-- 언어(2026-10-27 사용자 "한국어유저가 아닌 유저들이 들어왔을때 모든게 영문번역 되어야해"): 로블록스의 언어 설정이 한국어가 아니면 영문 — 화면의 모든 글이 그리기 전에 바뀐다(shared/lune/lang.luau).
--  설정 창에서 고른 것(계정의 sound.lang — "auto" · "ko" · "en")이 오면 그것으로 다시 정한다(아래 applyLang)
do
	local Lang = require(lune.lang)
	local ok, locale = pcall(function()
		return game:GetService("LocalizationService").RobloxLocaleId
	end)
	Lang.set(Lang.pick(if ok then locale else nil, nil))
	local pixelText = require(script.Parent.Parent.modules.ui.pixelText)
	pixelText.SetTranslator(Lang.t)
	-- (2026-11-24 영문) 본문 글씨의 한 줄 글이 칸을 넘으면 작은 글씨로 — 화면의 말이 한국어가 아닐 때만(한국어 화면은 그대로)
	pixelText.ShrinkWhen = function(): boolean
		return Lang.code ~= "ko"
	end
	-- (2026-12-06 S663 태국어) 줄과 줄 사이를 2점 더 — 태국어의 위아래 부호가 윗줄 · 아랫줄 글자에 묻히지 않게(한 줄 글의 높이는 그대로)
	pixelText.LineExtra = function(): number
		return if Lang.code == "th" then 2 else 0
	end
end
local Format = require(lune.ui.format)
local Tags = require(lune.ui.tags)
local SCENES = require(lune.data["scenes.generated"])
local ASSETS = require(lune.data["assets.generated"])
local COMBAT = require(lune.data["combat.generated"])
local CHARS = require(lune.data["chars.generated"]) -- 캐릭터와 졸개의 동작(관리 창의 「보스 크기」가 고운 그림이 있는지 본다)
local RIDE_DATA = require(lune.data["ride.generated"]) -- 탈것 · 펫(탄 동안의 빠르기 mountSpeed)
local CLASSES = require(lune.data["classes.generated"])
local Stage = require(script.Parent.stage)
local SceneView = require(script.Parent.sceneView)
local Sprite = require(script.Parent.sprite)
local WeaponFx = require(script.Parent.weaponFx) -- 캐시 무기의 피어오르는 점(2026-10-23)
local Input = require(script.Parent.input)
local MobsView = require(script.Parent.mobsView)
local Overlay = require(script.Parent.overlay)
local Effects = require(script.Parent.effects)
local Cast = require(script.Parent.cast) -- 기술의 이펙트(시험 탭의 것을 옮긴 것)
local Hud = require(script.Parent.hud)
local Title = require(script.Parent.title) -- 처음 화면: 로딩 → START → 캐릭터 고르기(만들기 · 삭제 · 들어가기)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local MUSIC = require(lune.data["music.generated"])
local Windows = require(script.Parent.ui.windows)
local StatWindow = require(script.Parent.ui.statWindow)
local SkillWindow = require(script.Parent.ui.skillWindow)
local KeysWindow = require(script.Parent.ui.keysWindow)
local WinterScene = require(script.Parent.ui.winterScene) -- (그림 띠의 "me@run" = 내 직업 — 아래 state.who · 2026-12-09 S687)
local SoundWindow = require(script.Parent.ui.soundWindow) -- 설정(메뉴 → 「설정」 — 소리 · 화면)
local ViewOpts = require(script.Parent.viewOpts) -- 화면 설정: 다른 사람의 스킬 효과 · 피해 숫자를 보일지(2026-10-18)
local DailyWindow = require(script.Parent.ui.dailyWindow) -- 일일 의뢰(마을의 의뢰 게시판 앞에서 ↑)
local AttendWindow = require(script.Parent.ui.attendWindow) -- 출석(메뉴 → 「출석」 · 그날 처음 들어오면 한 번 — 2026-10-15)
local AchieveWindow = require(script.Parent.ui.achieveWindow) -- 업적(메뉴 → 「업적」 — 2026-10-15)
local CashWindow = require(script.Parent.ui.cashWindow) -- 달빛 상점(메뉴 → 「달빛 상점」 — 로벅스 상점 2026-10-20)
local CouponWindow = require(script.Parent.ui.couponWindow) -- 쿠폰(메뉴 → 「쿠폰」 — 쿠폰 번호를 적으면 그 펫을 준다 · 2026-10-21)
local CashShop = require(script.Parent.cashShop) -- 달빛 상점의 공간(2026-10-21 — 메이플 캐시샵처럼 들어가는 곳 · 마을에서만)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)
local RideView = require(script.Parent.rideView) -- 펫 · 탈것(2026-10-20)
local VoyageView = require(script.Parent.voyageView) -- 배의 갑판에서 「○○까지 n초」(2026-10-16)
local VistaView = require(script.Parent.vistaView) -- 성의 테라스에 들어서면 화면 가득 잠깐 보이는 경관(2026-10-16 밤)
local TomeWindow = require(script.Parent.ui.tomeWindow) -- 모험의 서(메뉴 → 「모험의 서」 — 2026-10-16)
local RiftWindow = require(script.Parent.ui.riftWindow) -- 수정 틈 토벌(광장의 토벌대장 앞에서 ↑ — 2026-10-16)
local Voyage = require(lune.sim.voyage) -- 배(2026-10-16)
local RiftView = require(script.Parent.riftView) -- 토벌 중의 판(물결 · 남은 몬스터 · 시간) · 끝의 판(보상)
local Bond = require(ReplicatedStorage.shared.lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(셈 — 화면은 서버가 준 view를 그린다)
local AchieveSim = require(ReplicatedStorage.shared.lune.sim.achieve) -- 업적 달성의 띠(이름 · 할 일)
local AuctionWindow = require(script.Parent.ui.auctionWindow) -- 경매장(메뉴 · Y — 은달 항구의 경매사 앞에서 ↑로도)
local TALK_HOLD = { first = 0.35, next = 0.16 } -- 말하는 중에 뛰기 키를 누르고 있으면: 처음 넘어가기까지 · 그 뒤 한 마디씩 넘어가는 사이(초)
local Talk = require(script.Parent.ui.talk)
local CineView = require(script.Parent.cineView) -- 퀘스트 연출(장면 — 2026-10-15)
local HallStones = require(script.Parent.hallStones) -- 명예의 전당: 비석에 새긴 순위(2026-10-15)
local Cine = require(lune.cine)
local Ui = require(script.Parent.ui.ui)
local RING_SWORD = Color3.fromHex("cfdde6") -- 무니 「가호」에서 칸 둘레에 도는 검 얼굴의 다시 쓰기 띠의 색(2026-11-25 — 제가 정한 것: 민트 = 가호)
local TutView = require(script.Parent.tutorial) -- 튜토리얼 「달빛 꿈」의 미션 판(2026-10-14)
local Tutorial = require(lune.sim.tutorial)
local Kit = require(script.Parent.ui.kit) -- 부품 그림(퀘스트의 자리 위에 뜨는 「!」)
local Touch = require(script.Parent.touch)
local Items = require(lune.sim.items)
local Bag = require(lune.sim.bag)
local Market = require(lune.sim.market) -- 경매장의 글(「팔림」 알림 — 2026-10-18)
local Buffs = require(lune.sim.buffs) -- 2~4차의 버프(걸 수 있는지 · 다시 쓰기)
local Kitset = require(lune.kitset) -- 직업 묶음(2~4차의 쓰는 스킬의 구간 — 동작과 이펙트)
local Caster = require(lune.sim.caster) -- 2~4차의 쓰는 스킬의 셈(구간의 시간 · 모으는 단계 — 서버와 같은 것)
local KitSim = require(lune.sim.kit) -- 1차의 온오프 사출기 · 핵심 장치 · 패시브의 셈(서버와 같은 것 — 켤 수 있는지 · 얼마나 모이는지를 화면도 안다)
local BagWindow = require(script.Parent.ui.bagWindow)
local EquipWindow = require(script.Parent.ui.equipWindow)
local ShopWindow = require(script.Parent.ui.shopWindow)
local ForgeWindow = require(script.Parent.ui.forgeWindow)
local ItemCell = require(script.Parent.ui.itemCell)
local Others = require(script.Parent.othersView)
local PartyHud = require(script.Parent.partyHud)
local PartyWindow = require(script.Parent.ui.partyWindow)
local Chat = require(script.Parent.chat)
local ChatBubbles = require(script.Parent.chatBubbles)
local DpsMeter = require(script.Parent.dpsMeter) -- 개인 연무장의 피해 측정 판(2026-10-26)
local Quests = require(lune.sim.quests)
local Daily = require(lune.sim.daily) -- 일일 의뢰(마을의 게시판)
local Navi = require(lune.ui.navi) -- 퀘스트 길찾기(셈)
local NaviArrow = require(script.Parent.naviArrow) -- 길찾기의 화살표(캐릭터 머리 위)
local QuestHud = require(script.Parent.questHud)
local Guide = require(script.Parent.guide)
local MapName = require(script.Parent.mapName) -- 맵에 들어서면 위 가운데에 지역 · 맵 이름이 잠깐(2026-10-18)
local GainLog = require(script.Parent.gainLog) -- 얻은 것을 줄로 쌓는 획득 알림(2026-10-18)
local QuestWindow = require(script.Parent.ui.questWindow)
local Grave = require(script.Parent.grave) -- 쓰러진 자리의 비석
local DeathBox = require(script.Parent.ui.deathBox) -- 쓰러졌을 때 묻는 상자(마을로 돌아갈까요?)
local DebugBot = require(script.Parent.debugBot) -- 디버그 AI(Studio에서만 — Workspace의 LuneBot · 2026-12-13 S744): 사람이 누르는 키를 그대로 눌러 게임을 해 보며 이상한 것을 적는다
local HallWindow = require(script.Parent.ui.hallWindow) -- 명예의 전당(순위판 셋)
local MapWindow = require(script.Parent.ui.mapWindow) -- 월드맵(지역의 맵들)
local BossView = require(script.Parent.bossView) -- 스토리 보스: 예고 · 이펙트 · 화면 위의 체력 바
local Curtain = require(script.Parent.curtain) -- 막: 장면이 바뀔 때 화면을 덮고 그 사이에 새 장면의 그림을 다 불러온다
local Preload = require(script.Parent.preload) -- 미리 받기: 지금 · 이웃 장면 · 내 직업의 스킬 이펙트 · UI의 그림(2026-12-05)
local AdminWindow = require(script.Parent.ui.adminWindow) -- 관리 창(관리자에게만 메뉴에 보인다 — 명령은 서버가 계정 번호로 다시 가린다)

local STEP = 1 / 60
local CHILL_WALK = 0.6 -- 얼어붙음(얼어붙은 검은 발톱의 서리 숨)의 걸음 빠르기(2026-12-03 — 제가 정한 것 · 걸음은 화면만 센다)
local MAX_STEPS = 5 -- 한 화면에 따라잡는 걸음 수(멈칫했다가 순간이동하지 않게)
local REPORT = 0.1 -- 내 자리를 서버에 알리는 간격(초)
local RULES = COMBAT.rules
-- 겨울 이벤트의 시계 = 서버의 시각(2026-12-03 점검: 기기의 시계(os.time)를 써서, 시계가 틀린 폰이나 이벤트가 열리고 닫히는 때에는 화면이 눈싸움을 열린 것으로 보고
--  눈을 뭉치고 공격 키를 던지기로 바꿨는데 서버는 닫힌 것으로 보고 아무 답도 하지 않았다)
require(lune.sim.winter).clock = function(): number
	return math.floor(workspace:GetServerTimeNow())
end
-- 카운트다운 · 이벤트 창 · 이벤트 상점 · 병아리 지원의 시계도 서버의 시각(2026-12-11 S722 — 겨울만 바꿨었다: 카운트다운 메뉴가 기기의 시계로 보일지 정해,
--  시계가 틀린 폰에서는 서버가 아직 받게 하는 메뉴가 사라지거나 열리기 전에 보였다). 관리자의 날짜 미리 보기(EventTab.shiftClock)도 이 시각에서 옮긴다
do
	local function serverNow(): number
		return math.floor(workspace:GetServerTimeNow())
	end
	local EventTabSim = require(lune.sim.eventTab)
	EventTabSim.baseClock = serverNow
	EventTabSim.clock = serverNow
	require(lune.sim.countdown).clock = serverNow
	require(lune.sim.event).clock = serverNow
	require(lune.sim.chick).clock = serverNow
end
local LINES = RULES.lines -- 타수 나누기: 줄이 뜨는 사이(stagger초) · 줄 사이의 높이(rise점) — 공방 design/combat.js의 COMBAT.lines
local UI_HUD = require(lune.data["ui.generated"]).hud
local UI_DATA = require(lune.data["ui.generated"]) -- 창의 목록(키 없이 「메뉴」 안에 두는 창 — menu · need)
local QUICK = require(lune.data["ui.generated"]).quick -- 퀵슬롯(칸 수 · 칸마다의 기본 키 · 글)
local Quick = require(lune.ui.quick)
local Layout = require(lune.ui.layout)
local QuickEdit = require(script.Parent.ui.quickEdit)

local Boot = {}
local mySkills = {} -- 내 직업의 기술(사냥기 · 보스기 · 이동기 차례로) { id, name, type, order, cd }

local state = {
	bond = nil :: any, -- 2편의 도시 생활(서버의 Bond.view — 2026-10-16)
	rift = nil :: any, -- 수정 틈 토벌의 내 기록(서버의 onRift — { left, clears, why })
	shards = {} :: { any }, -- 이 장면의 아직 못 주운 달조각 { id, x, y, frame }
	who = "axion",
	sceneKey = SCENES.start,
	view = nil :: any,
	over = nil :: any, -- 이 장면의 이름표 · 체력 띠 · 알림 글이 놓이는 층(화면 틀 — overlay)
	mobs = nil :: any,
	fx = nil :: any,
	body = nil :: any,
	sprite = nil :: any,
	me = nil :: any, -- 서버가 알려 준 내 상태
	myId = nil :: any, -- 내 번호와 이름표에 적는 이름
	sums = nil :: any, -- 내 소환수의 남은 초(리퍼 — 서버의 Sums { [스킬] = 초 } · sumsAt = 받은 때 — 버프 줄 · 2026-12-01 밤)
	sumsAt = 0,
	myName = "",
	others = nil :: any, -- 같은 맵의 다른 사람들(othersView)
	party = nil :: any, -- 서버가 알려 준 내 파티 { leader, members }
	partySet = {} :: { [any]: boolean }, -- 파티원의 번호들
	tag = nil :: any, -- 내 이름표
	quests = {} :: any, -- 서버가 알려 준 내 퀘스트의 상태(sim/quests.luau의 book)
	npcNames = {} :: { [string]: string }, -- 주민 id → 이름(알리미의 「샛별에게 간다」)
	drawQuests = nil :: any, -- 퀘스트가 바뀌었을 때 화면(표시 · 알리미 · 창)을 고치는 함수
	daily = nil :: any, -- 일일 의뢰의 상태(서버가 준 것 — sim/daily.luau의 view)
	navi = nil :: string?, -- 길찾기를 켠 퀘스트(알리미의 화살표 단추 — 이름표)
	naviDir = nil :: string?, -- 지금 화살표의 방향(공중에 뜬 동안에는 땅에 있을 때의 것을 그대로 둔다)
	naviScene = nil :: string?, -- 그 방향을 셈한 맵
	naviArrow = nil :: any, -- 머리 위의 화살표
	fetchDaily = nil :: any, -- 일일 의뢰의 상태를 서버에 다시 묻는 함수(들어왔을 때 · 레벨이 올랐을 때)
	jobSeen = {} :: { [string]: boolean }, -- 받았다고 알린 전직 퀘스트(「달이 부른다」는 받는 순간 한 번만 뜬다)
	spots = {} :: { any }, -- 이 장면에서 ↑를 누를 수 있는 퀘스트의 자리들 { quest, x, y, place, act, mark(! 그림), tag(「↑ 물을 뜬다」) }
	onJob = nil :: any, -- 전직했을 때(칸을 서버의 것으로 맞춘다)
	guide = nil :: any, -- 지금 띄울 조작 안내를 고르는 함수(client/lune/guide.luau)
	bag = nil :: any, -- 서버가 알려 준 가방 · 장비 · 창고(sim/bag.luau의 view)
	-- 창들이 같이 보는 것. detail = 아이템 상세 판을 띄운 창("bag" · "equip" · "shop" — 판은 하나뿐이라 한 창에서 고르면 다른 창이 고른 것은 풀린다)
	--  service = 가방 옆에 열린 것("forge" 강화 창 · "store" 창고 · "shop" 상점 — 가방의 상세 판에 강화 · 맡기기 · 팔기 단추가 생긴다).
	--  bagDrop · bagHover · storeDrop · storeHover · shopDrop = 끌던 것을 놓는 자리를 창끼리 묻는 길(가방 ↔ 창고 · 가방 → 상점 — 그 창이 열려 있는 동안만 있다)
	ui = {
		service = nil :: string?,
		npc = nil :: any,
		forgeTarget = nil :: number?,
		forgeMat = nil :: number?,
		forgeResult = nil :: string?,
		forgeSeq = 0, -- 강화의 결과가 온 횟수(대장장이 창의 연출이 결과를 기다린다 — 2026-10-15)
		forgeWhy = nil :: string?, -- 강화가 안 된 까닭
		forgeTab = nil :: string?, -- 대장장이 창을 그 탭으로(다른 창에서 장비를 올렸을 때)
		forgeDrop = nil :: any, -- 가방의 장비를 끌어다 대장장이 창에 놓는 자리
		craftResult = nil :: any,
		detail = nil :: string?,
		bagDrop = nil :: any,
		bagHover = nil :: any,
		bagShow = nil :: any,
		storeDrop = nil :: any,
		storeHover = nil :: any,
		storeShow = nil :: any,
		shopDrop = nil :: any,
	},
	openNpc = nil :: any, -- 주민이 해 주는 일(상점 · 강화 · 창고)을 여는 함수 — 열었으면 true
	dir = 1,
	clip = "idle",
	clipT = 0,
	clock = 0, -- 걸음으로 센 시간
	now = 0, -- 화면으로 센 시간(그리기 · 이어 그리기에 쓴다)
	acc = 0,
	skill = nil :: any, -- 쓰는 중인 기술 { id, def, seg, t, queued }
	cds = {} :: { [string]: number },
	haste = 1, -- 공격 속도의 배수(버프)
	full = false, -- 만월: 강타를 모으지 않아도 끝까지 모은 것으로 나간다
	buffs = {} :: { any }, -- 걸린 버프(서버가 준 것 — 남은 시간은 받은 때부터 센다)
	buffAt = 0,
	busy = false, -- 문을 지나는 중
	dead = false,
	blink = 0,
	hurtT = 0, -- 맞는 동작이 남은 시간
	holdT = 0, -- 멈칫(타격감): 내가 때린 순간 내 캐릭터와 몬스터의 그림이 멈춰 있는 남은 시간(초 — 그림만. 움직임과 서버의 셈은 그대로 흐른다)
	holdAt = -9, -- 마지막으로 멈칫한 때
	holdNow = 0, -- 멈칫하는 동안 몬스터를 그리는 시계(멈춘 순간의 것)
	deadT = 0, -- 쓰러진 뒤 흐른 시간
	reportT = 0,
	pickT = 0,
	sentX = -1,
	sentY = -1,
	sentDir = 0,
}
state.Seq = require(lune.sim.sequence) -- 시퀀스(2026-10-30 — 메이플 「시퀀스」: 스킬 창의 「시퀀스」 단추로 여는 창 · 퀵슬롯의 seq_ · bseq_)
Boot.state = state

-- 그림을 불러온다. only = 이름이 이 글들 가운데 하나로 시작하는 것만(없으면 모두) · notify(끝난 수, 모두) = 한 장이 끝날 때마다(로딩 화면의 띠)
local function preload(only: { string }?, notify: ((number, number) -> ())?)
	local list = {}
	for name, id in ASSETS do
		local want = only == nil
		for _, head in only or {} do
			if string.sub(name, 1, #head) == head then
				want = true
			end
		end
		if id ~= "" and want then
			table.insert(list, id)
		end
	end
	local total, done = #list, 0
	if total > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(list, function()
				done += 1
				if notify then
					notify(done, total)
				end
			end)
		end)
	end
	if notify then
		notify(total, total)
	end
end

-- 장면을 바꿔 그린다. room = 서버가 준 그 방의 모습(졸개 · 떨어진 것)
-- 직업 묶음(shared/lune/kits)이 그리는 내 장치의 값: 영혼(리퍼 — 몸 둘레의 구슬) · 열기(살라맨더 — 발밑의 막대). 서버가 준 값을 그대로 넘긴다
local function syncKit()
	local kit = state.me and state.me.kit
	local a = state.actor
	if not kit or not a then
		return
	end
	local s = a.g.s
	if s.gauge ~= nil then
		s.gauge = kit.gauge or 0 -- 리퍼의 사신 게이지(2026-10-31 — 그 전 영혼)
		s.gaugeMax = kit.gaugeMax or s.gaugeMax -- 가득(차수마다 — 2026-11-09 sim/kit.luau Kit.view)
	end
	-- (살라맨더: 강화판을 쓴 직후 0.5초 동안은 그 전에 떠난 「가득」을 받지 않는다 — 퀵슬롯의 빛 · 휘날리는 불이 다시 켜졌다 꺼지지 않게 · 2026-11-04)
	if s.heat ~= nil and not (s.enhAt and a.g.clock - s.enhAt < 0.5 and kit.heat >= 100) then
		s.heat = kit.heat
	end
	if s.heat ~= nil then
		s.hotOn = kit.hot == true -- 서버의 달아오름(강화판으로 열기를 써도 꺼지지 않는다 — 2026-11-07 sim/kit.luau Kit.hot)
	end
	-- 무니의 달의 위상 · 가호의 버블(2026-12-12 S735): 맵을 옮기면 몸을 새로 만들어 0에서 시작한다 — 서버의 값은 그대로라 화면에만 빈 채로 남았고,
	--  그 동안 세 번째 대검 기술을 화면이 월광 일격으로 쓰지 않아(g.s.enh) 서버도 올려 주지 않았다(다음에 칸이 바뀔 때까지)
	if s.orbs ~= nil and kit.phase ~= nil then
		s.orbs = kit.phase
	end
	if s.halo ~= nil and kit.halo ~= nil then
		s.halo = kit.halo
	end
end
-- 살라맨더의 강화판(2026-11-04 사용자 "게이지를 가득채우면 … 사냥기, 보스기 가 강화되고 … 그 스킬을 사용하면 열기가 모두 소모되면서 원래스킬이아니라 더 강력한 스킬이 나가는거라고"):
--  이 판을 강화판으로 쓰는가 — 첫 구간 · 사냥기 · 보스기 · 묶음의 ready(열기가 가득 · 폭주). 서버에 함께 보낸다(sim/kit.luau Kit.empower: 화면이 강화판으로 그리지 않은 판은 강화하지 않는다)
state.enhOf = function(id: string, seg: number): boolean?
	local a = state.actor
	local def = COMBAT.skills[id] or COMBAT.cast[id]
	if seg ~= 1 or not a or not a.kit or not a.kit.ready or not def or (def.type ~= "mob" and def.type ~= "boss") then
		return nil
	end
	return a.kit.ready(a.g) == true
end
-- 내가 사신으로 변해 있는가(리퍼의 사신화 — 2026-10-31: 사신 각성이 있으면 그동안 사냥기 · 공격기의 다시 쓰기가 없다 · sim/kit.luau Kit.noCd와 같은 셈)
state.formOn = function(): boolean
	local passed = state.now - (state.buffAt or state.now)
	for _, b in state.buffs or {} do
		if b.id == KitSim.FORM and b.t - passed > 0 then
			return true
		end
	end
	return false
end
-- 지금 이 갈래(typ)의 기술에 다시 쓰기가 없는가(사신 각성 — 사신화 동안 사냥기 · 공격기). 1차(startSeg)와 2~4차(CAST)가 함께 쓴다 —
--  2026-11-01 사용자 "사신화하면 광역기 쿨타임 준다면서 안주는데?": 2~4차의 길은 이 셈 없이 다시 쓰기를 걸어, 서버는 풀어 줘도 화면이 백귀야행을 막았다
--  어디서나(2026-11-10 — 11-09의 「사냥터에서만」을 거뒀다: 서버 sim/kit.luau Kit.noCd와 같은 조건)
state.noCd = function(typ: any): boolean
	return state.who == "reaper" and state.me ~= nil and (state.me.skills.rp_awaken or 0) > 0 and (typ == "mob" or typ == "attack") and state.formOn()
end

-- 달 수정(무니)이 섰다 · 사라졌다: 그 수정의 주인(무니)의 묶음이 그린다. c = { id, owner, x, y, life }
local function crystalAdd(c)
	local cast = state.cast
	local a = cast.actors[c.owner]
	if not a then
		local o = state.others and state.others.list[c.owner]
		a = if o then cast:actor(c.owner, o.class, false) else nil
	end
	local add = a and a.kit and a.kit.procs and a.kit.procs.crystalAdd
	if add then
		add(a.g, c)
	end
end
local function crystalGone(id: number)
	for _, a in state.cast.actors do
		local gone = a.kit and a.kit.procs and a.kit.procs.crystalGone
		if gone then
			gone(a.g, id)
		end
	end
end

-- 내 펫이 떨어진 것에 닿았다(2026-10-20 — rideView.luau): 서버가 펫을 꺼내 두었는지 · 영웅에게서 가까운지 · 주인을 확인하고 줍는다(world.luau의 onPetPick)
local function petPick(id: number, x: number?, y: number?, slot: number?)
	if x and y and state.fx then
		state.fx:pull(id, x, y) -- 펫 쪽으로 빨려 든다(자석 — 2026-10-21)
	end
	Net.FireServer("PetPick", id, slot or 1) -- slot = 꺼내 둔 펫의 차례(펫 셋 — 2026-10-30: 서버가 펫마다 간격을 센다)
end

-- 펫 꺼내기 · 넣기와 탈것 타기 · 내리기(2026-10-21 사용자: "펫을 넣고 빼는거, 라이딩을 타는거 이런게 달빛상점에 들어가서 하는게 아닙니다" —
--  가방의 캐시 탭 · 퀵슬롯 · N 키가 같이 쓴다). 서버가 정하고 이름표(Who)로 알린다 — 화면의 펫 · 탈것은 그것을 따른다
-- 소비 아이템(물약 · 주문서)을 쓴다 — 서버의 빈도 제한(초당 3번) 안으로: 0.34초 안에 거듭 누른 것은 보내지 않는다
--  (2026-10-21 퍼블리시한 게임의 오류 보고: 'Potion' 요청이 빈도 제한을 넘어 버려졌다 — 버려진 누름은 아무 일도 하지 않았다). what = 그 아이템(nil = 지금 마실 수 있는 가장 좋은 물약)
local potionSent = -9
state.sendPotion = function(what: string?)
	if os.clock() - potionSent < 0.34 then
		return
	end
	potionSent = os.clock()
	Net.FireServer("Potion", what)
end
local function cashInvoke(action: string, a: any)
	local ok, res = pcall(Net.Invoke, "Cash", action, a)
	if ok and res and res.list then
		state.cash = res
		Windows.refresh(state.me)
	end
	if ok and res and res.why and state.fx and state.body then
		state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
	end
	return if ok then res else nil
end
-- 앞의 꺼내기 · 타기 요청이 끝나기 전에 누른 것은 보내지 않는다(2026-10-21 — 연달아 누르면 서버가 Cash 요청의 빈도 제한(초당 3 · 한꺼번에 6)을 넘긴 것을 버리고
--  「'Cash' 요청이 빈도 제한을 넘어 버려졌다」를 남겼다 · 버려진 누름은 아무 일도 하지 않았다)
local toggling = false
local function once(fn)
	if toggling then
		return
	end
	toggling = true
	task.spawn(function()
		pcall(fn)
		toggling = false
	end)
end
-- 가진 펫 · 탈것을 서버에 묻는다(폰의 단추 배치 목록이 쓴다 — 받으면 그 목록을 다시 그린다 · 묻는 중에는 다시 묻지 않는다)
local cashFetching = false
state.cashFetchNow = function()
	if cashFetching then
		return
	end
	cashFetching = true
	task.spawn(function()
		local ok, res = pcall(Net.Invoke, "Cash", "view")
		cashFetching = false
		if ok and res and res.list then
			state.cash = res
			Touch.rechoose()
		end
	end)
end
-- id = 그 펫(꺼내 둔 것이면 넣는다)
-- 내 그림의 모습(2026-10-23): 염색(캐릭터의 것 — Self의 look) + 장착한 캐시 무기(계정의 것 — Who의 wskin)
state.lookOf = function(look: any)
	return { point = if typeof(look) == "table" then look.point else nil, robe = if typeof(look) == "table" then look.robe else nil, skin = state.mySkin }
end
-- 캐시 무기: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-10-23)
state.toggleWskin = function(id: string)
	once(function()
		cashInvoke("wskin", if state.mySkin == id then false else id)
	end)
end
-- 데미지 스킨: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-10-29 — 사용자 "데미지스킨은 캐시탭에서 꼈다 뺏다 할수있어야하고")
state.toggleDskin = function(id: string)
	once(function()
		cashInvoke("dskin", if state.myDskin == id then false else id)
	end)
end
-- 말풍선 꾸밈: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-11-07)
state.toggleBubble = function(id: string)
	once(function()
		cashInvoke("bubble", if state.myBubble == id then false else id)
	end)
end
-- 이름표 테두리: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-11-10)
state.toggleNtag = function(id: string)
	once(function()
		cashInvoke("ntag", if state.myNtag == id then false else id)
	end)
end
state.togglePet = function(id: string)
	once(function()
		cashInvoke("pet", id) -- 꺼내 둔 펫이면 넣고 아니면 꺼낸다(셋까지 — 서버가 정한다 · 2026-10-30)
	end)
end
-- 겹침 보상을 그 아이템에 쓴다(2026-11-10 — 가방 캐시 탭의 「겹침 보상 받기」) → 받으면 위 가운데 알림
state.dupfixUse = function(id: string)
	once(function()
		local res = cashInvoke("dupfix", id)
		if typeof(res) == "table" and res.ok and res.fixN then
			local W = CashWindow.WORDS
			Guide.banner(W.dupfixHead or "", Format.fill(W.dupfixDone or "", { n = res.fixN }), 3)
		end
	end)
end
-- 상자 결과물 하나를 경매장에 올리는 물건으로 꺼낸다(2026-11-11 — 가방 캐시 탭의 「꺼내 팔기」): 서버가 가방 소비 탭에 넣고 바로 저장 · 결과 글은 cashInvoke가 띄운다
state.cosOut = function(id: string)
	once(function()
		cashInvoke("cosOut", id)
	end)
end
-- 같은 펫을 하나 더 꺼낸다(add) · 하나 넣는다 — 같은 펫을 둘 이상 가졌을 때 가방 캐시 탭의 단추(2026-11-10)
state.petOne = function(id: string, add: boolean)
	once(function()
		cashInvoke(if add then "petAdd" else "petOff", id)
	end)
end
-- 탄 채 대쉬(2026-11-03 사용자 "다른 로벅스 라이딩과 랭킹보상으로 지급된 라이딩에 대쉬 기능을 추가해 할로윈늑대는 대쉬 없고 … 지금은 탈것 타고 대쉬하면 탈것 내려지거든?
--  그게아니라 탈것대쉬가 나가야하는거야"): 대쉬가 있는 탈것(ride.generated의 dash — 공방 design/ride.js)을 탄 채 직업의 대쉬 키(1차 대쉬)를 누르면 기술을 보내지 않고
--  (서버가 내리지 않는다) 탈것이 보는 쪽으로 내달린다 — 지나간 자리에 탈것 · 탄 영웅의 잔상이 연달아(사용자 "샤샤샥처럼 그 탈것의 그림자가 연속적으로" — 처음의 줄무늬는 뺐다) ·
--  같은 방 사람에게도(RideDash → RideDashed). 탄 채 대쉬로 받았으면 true(다시 쓰기 동안도 —
--  그때 내리지 않는다) · 대쉬가 없는 탈것(할로윈 늑대 · 쿠폰의 떠도는 책)이면 false → 전처럼 내리고 그 직업의 대쉬
state.rideDashTry = function(): boolean
	local body = state.body
	if not (state.ride and state.ride:riding()) or not body or body.climb ~= nil or state.skill or state.dead or state.busy or require(script.Parent.raceView).active() then -- (루돌프 레이싱 동안은 탄 채 대쉬도 없다 — 2026-12-08 S680)
		return false
	end
	local m = RideView.MOUNT[state.ride.rideId]
	local d = m and m.dash
	if not d then
		return false
	end
	if (state.cds.rideDash or 0) > state.clock then
		return true
	end
	state.cds.rideDash = state.clock + d.cd
	state.rideDash = { v = state.dir * d.speed, t = d.dist / d.speed } -- (내달리는 동안 탈것의 잔상 — 아래 그리는 곳의 rideTrail)
	Net.FireServer("RideDash", body.x, body.y, state.dir)
	return true
end
-- id = 그 탈것(타고 있는 것이면 내린다) · nil = 고른 탈것으로 타거나 내린다(N 키)
state.toggleRide = function(id: string?)
	once(function()
		if state.myRide and (id == nil or state.myRide == id) then
			cashInvoke("ride", false)
			return
		end
		local want = id or (state.cash and state.cash.mount) or nil
		if want == nil then
			local ok, res = pcall(Net.Invoke, "Cash", "view")
			if ok and res and res.list then
				state.cash = res
				want = res.mount or nil
			end
		end
		if want == nil then
			if state.fx and state.body then
				state.fx:float(CashWindow.WORDS.noMount, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
			end
			return
		end
		cashInvoke("ride", want)
	end)
end

-- 막이 걷힌 뒤(2026-10-18): 경관이 있는 곳이면 경관(제 이름을 띄운다 — 맵 이름은 겹치므로 띄우지 않는다), 아니면 맵 이름
local function afterLift()
	local v = state.vistaPending
	state.vistaPending = nil
	if v then
		VistaView.show(v)
	else
		MapName.show(state.sceneKey)
	end
end
local function enterScene(key: string, x: number, y: number, room)
	local scene = SCENES.scenes[key]
	assert(scene, "없는 장면 " .. tostring(key))
	-- 퀘스트 연출: 도는 장면은 끝낸다(장면이 세운 것은 이전 맵의 층에 있다) · 줄도 비운다(그 주민 앞에서 틀려던 것 — 새 맵의 장면은 들어선 뒤에 다시 줄 세운다)
	if CineView.active() then
		CineView.stop()
	end
	state.cineQueue = {}
	if Windows.isOpen("auction") and not Town.is(key) then
		Windows.close("auction") -- 경매장은 마을에서만(2026-10-21) — 마을 밖으로 나가면 닫는다
	end
	Talk.hush() -- 주민의 혼잣말 말풍선(화면 틀의 층에 있어 맵을 지워도 남는다)
	ChatBubbles.hush() -- 사람들의 채팅 말풍선도
	if scene.gboss then
		-- 길드 보스의 방에 들어섰다(2026-11-24 밤): 시간 제한을 화면 위의 큰 알림으로 먼저 말한다
		local GB = require(lune.data["guildwar.generated"])
		pcall(Guide.banner, GB.words.runHead, Format.fill(GB.words.runIn, { n = GB.boss.time }), 7)
	end
	DpsMeter.show(scene.dojo == true, scene.gboss == true) -- 개인 연무장이면 피해 측정 판(나가면 지운다)
	HallStones.leave()
	require(script.Parent.rankStatues).leave() -- 마을의 랭킹 석상(2026-11-03)
	require(script.Parent.guildHouse).leave() -- 길드 하우스의 길드 이름 · 들인 가구(2026-11-24 2차)
	-- 이전 장면의 것을 치운다. 하나를 치우다 오류가 나도 나머지를 마저 치우고 새 장면을 그린다 — 치우기는 이 함수의 맨 앞이라, 여기서 멈추면 새 장면이 통째로 안 그려진다
	--  (2026-10-13: 이펙트를 치우다 난 오류 하나로 문을 지난 뒤의 화면이 깨졌다 — 캐릭터와 몬스터가 없고 이전 맵이 남았다). 오류는 출력 창에 알린다
	local function clear(what: string, thing: any, method: string)
		if thing then
			local ok, err = pcall(thing[method], thing)
			if not ok then
				warn(("[lune] 이전 장면의 %s을(를) 치우다 오류: %s"):format(what, tostring(err)))
			end
		end
	end
	clear("내 캐릭터", state.sprite, "destroy")
	clear("펫 · 탈것", state.ride, "destroy")
	clear("몬스터", state.mobs, "destroy")
	clear("보스", state.boss, "destroy")
	clear("이펙트", state.fx, "destroy")
	clear("다른 사람들", state.others, "destroy")
	clear("맵", state.view, "destroy")
	clear("이름표의 층", state.over, "Destroy") -- 이름표(내 것 포함) · 체력 띠 · 알림 글은 이 층과 함께 사라진다
	table.clear(state.spots) -- 퀘스트의 자리 표시도 위의 두 층과 함께 사라졌다(새 장면의 것은 아래 drawQuests가 만든다)
	table.clear(state.shards) -- 달조각도(새 장면의 것은 drawQuests가 만든다)
	if MUSIC.hidden[key] and state.sceneKey ~= key then
		Music.sfx("secret3") -- 숨은 방에 들어섰다(징글이 아니라 효과음 — 사용자 2026-10-14: 숨은 방 진입 징글은 없다)
	end
	if state.sceneKey ~= key then
		require(script.Parent.snowFight).leave() -- 마을 눈싸움: 든 눈덩이는 맵을 옮기면 없다(서버와 같이 — 2026-11-28)
	end
	state.sceneKey = key
	if state.navi == "map:" .. tostring(SCENES.base(key)) then
		state.navi = nil -- 지도에서 고른 장소에 닿았다: 길찾기를 끈다(2026-11-19)
	end
	Music.scene(key) -- 그 장면의 배경 음악(같은 곡이면 이어 튼다)
	state.over = Overlay.layer("Scene", 10)
	state.view = SceneView.new(Stage.view, key, scene, state.over)
	HallStones.enter(scene, state.view.root) -- 명예의 전당이면 비석 면에 순위를 새긴다(맵의 층 — 캐릭터 뒤: 2026-10-29 제보)
	require(script.Parent.rankStatues).enter(state.view) -- 마을의 랭킹 석상(2026-11-03 — 레벨 순위 1 · 2 · 3위를 받침대 위에 돌빛으로)
	if scene.guild then -- 길드 하우스(2026-11-24 2차): 벽의 길드 이름 · 그 길드가 들인 가구를 그린다(지금 아는 것으로 먼저 · 서버에 다시 물어 맞춘다)
		require(script.Parent.guildHouse).enter(state.view, scene, state.guild)
		if state.guildFetch then
			state.guildFetch()
		end
	end
	state.body = P.newBody(scene)
	state.windSeen = nil -- (새 몸은 튄 수 · 난 수를 0부터 센다 — 2026-12-13 S741: 전에는 구름에서 튄 뒤 다른 맵에 들어서면 구름 소리가 한 번 났다)
	state.body.x, state.body.y = x, y
	P.unstick(scene, state.body) -- 들어선 자리가 땅 속이면 꺼낸다(2026-10-21)
	if state.me then
		state.body.run, state.body.jump = state.me.run or 1, state.me.jump or 1 -- 걸음 · 뛰는 힘의 배수(패시브)는 장면이 바뀌어도 그대로
	end
	state.sprite = Sprite.new(state.view.heroLayer, state.who, RideView.Z.me) -- (my band: pets / summons 1 - mount 2 - hero 3 - mount-back 4 · the dash afterimages are 0 = under my band - 2026-11-24 night · 2026-12-04 S613 four levels)
	pcall(Preload.kit, state.who) -- 내 직업의 스킬 이펙트 판을 모두 미리 받는다(처음 쓰는 스킬이 비어 보이지 않게 — 2026-12-05)
	-- 기간 이벤트의 날아다니는 장식(2026-10-29 — 사냥터에서만 · 그 기간에만: eventFly.luau)
	state.eventFly = state.eventFly or require(script.Parent.eventFly)
	state.eventFly.enter(state.view, scene)
	-- 맵의 움직이는 장식(2026-11-10 — 반딧불 · 풍등 · 별똥별 · 굴뚝 연기 · 마을 축제의 불꽃놀이: ambient.luau · 공방 design/ambient.js). 축제가 시작되면 그 마을에 있는 사람의 대화창에 한 줄
	state.ambient = state.ambient or require(script.Parent.ambient)
	state.ambient.onShow = state.ambient.onShow or function(text)
		Chat.note(text)
	end
	state.ambient.enter(state.view, scene)
	require(script.Parent.windView).enter(state.view, scene) -- 바람 기둥 · 날개 발판의 모습(2026-12-09 S698 — 바람이 없는 장면이면 아무것도 짓지 않는다)
	state.windSeen = nil
	require(script.Parent.santaView).enter(state.view, key) -- 산타 레이드(2026-12-02 — 산타가 내려오는 마을이면 그릴 층을 둔다 · 판은 서버의 Santa 패킷)
	-- 지난 보스 방의 장치 화면(그 방의 보스 · 몬스터 · 장면을 붙들고 있다 — 쓸 때 그 방의 것으로 다시 짓는다 · 2026-11-19)
	state.lava, state.twin, state.clockView, state.heads, state.seal, state.thief = nil, nil, nil, nil, nil, nil
	if state.frost then
		require(script.Parent.frostView).stop(state.frost) -- (얼음 감옥의 묶임 · 얼어붙음의 느린 걸음을 거둔다 — 2026-12-03)
	end
	state.frost = nil
	state.sand = nil -- (모래에 묻힌 검은 꼬리의 장치 화면 — 2026-12-03)
	state.root = nil -- (깨어난 검은 뿔의 장치 화면 — 2026-12-10 S710)
	state.wing = nil -- (풀려난 검은 날개의 장치 화면 — 2026-12-11 S719)
	state.whale, state.cartView = nil, nil -- (늙은 모래고래 · 발굴단의 모래 거상의 장치 화면 — 2026-12-04 S625)
	if state.attendLater and not Tutorial.isDream(key) then -- 미뤄 둔 첫날의 출석 창(2026-11-19): 장면이 열리고 3초 뒤 — 그때도 장면 연출 중이면 다음 장면에서
		task.delay(3, function()
			if state.attendLater and not Tutorial.isDream(state.sceneKey) and not CineView.active() and not state.dead and not Windows.anyOpen() then -- (다른 창을 쓰는 중이면 다음 장면에서 — 카운트다운 창과 같은 까닭 · 2026-12-14 S746)
				state.attendLater = nil
				if not Windows.isOpen("attend") then
					pcall(Windows.open, "attend")
				end
			end
		end)
	end
	if state.eventTell and not Tutorial.isDream(key) then
		task.delay(2, function()
			if state.eventTell and state.eventTell() then
				state.eventTell = nil -- 꿈을 나와 처음 들어선 장면에서 기간 이벤트를 알린다(2026-10-29)
			end
		end)
	end
	state.wfx = state.wfx or WeaponFx.new() -- 캐시 무기의 점(장면이 바뀌어도 하나 — 없어진 그림의 점은 스스로 거둔다)
	-- 내 펫 · 탈것: 들어선 방의 이름표(room.who)에서 읽는다(2026-10-21 사용자 "펫은 게임 종료할때 소환되어있는게 게임 종료하고 재접속하면 그대로 소환 되어야하고" —
	--  서버는 꺼내 둔 펫을 저장하고 이름표에 실어 보냈지만, 화면은 따로 오는 Who에서만 읽어 접속한 뒤 누가 드나들기 전까지 펫이 없었다)
	for _, w in (room and room.who) or {} do
		if state.myId ~= nil and w.id == state.myId then
			state.myPet, state.myRide = w.pet or nil, w.ride or nil
			state.myPets = if typeof(w.pets) == "table" then w.pets elseif w.pet then { w.pet } else {} -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
			state.mySkin = w.wskin or nil -- 장착한 캐시 무기(계정의 것 — 2026-10-23)
			state.myDskin = w.dskin or nil -- 장착한 데미지 스킨(2026-10-29)
			state.myBubble = w.bubble or nil -- 장착한 말풍선 꾸밈(2026-11-07)
			state.myNtag = w.ntag or nil -- 장착한 이름표 테두리(2026-11-10)
		end
	end
	state.sprite:setLook(state.lookOf(state.me and state.me.look)) -- 무기 · 로브 색(염색 — 2026-10-22) · 캐시 무기(2026-10-23)
	state.ride = RideView.new(state.view.heroLayer, RideView.Z.me, scene) -- 내 펫 · 탈것(영웅의 ZIndex = RideView.Z.me — 탈것 · 펫은 그 뒤, 탈것의 등은 그 앞 · 펫은 이 맵의 땅 위를 걷는다)
	state.ride:setPets(state.myPets or {})
	state.ride:setRide(state.myRide)
	-- 펫이 주우러 갈 것 = 내가 주울 수 있고(남이 떨군 것 · 남의 퀘스트 물건이 아니고) 가방에 들어가는 것(2026-12-13 S743 — 전에는 가리지 않아, 주울 수 없는 것 앞에서 3초마다 다시 뛰었다)
	state.ride.can = function(d): boolean
		return Effects.mine(d, state.myId, state.now) and Effects.fits(d, state.bag)
	end
	state.mobs = MobsView.new(state.view.mobLayer, room, state.over)
	RiftView.enter(room.rift) -- 토벌의 방이면 위 가운데의 판(아니면 숨긴다)
	BossView.setWeekly(room.weekly) -- 주간 보스의 방이면 보스 체력 바 위에 난이도 · 남은 시간(아니면 숨긴다 — 2026-10-24)
	if room.weekly then
		Windows.close("finder") -- 파티장이 시작을 눌러 보스의 방으로 들어왔다: 파티 찾기 창을 닫는다(2026-12-12 S735 — 전투가 시작됐는데 창이 화면을 덮은 채였다)
	end
	state.bossRoom = room.weekly ~= nil -- 보스 전투에서는 버프 시퀀스를 쓸 수 없다(메이플 — 2026-10-30)
	if not Voyage.onShip(key) then
		VoyageView.stop() -- 배에서 내렸다
	end
	VistaView.stop()
	state.vistaPending = scene.vista -- 경관(성의 테라스): 들어설 때마다 한 번 — 막이 걷힌 뒤에 띄운다(afterLift — 2026-10-18 검토: 막 뒤에서 밝아지기가 먼저 지나갔다)
	table.clear(state.npcNames)
	for _, sc in SCENES.scenes do
		for _, n in sc.npcs or {} do
			state.npcNames[n.id] = n.name
		end
	end
	if state.drawQuests then
		state.drawQuests()
	end
	state.others = Others.new(state.view.heroLayer, state.over, state.myId, scene.ladders, scene) -- 사다리 위의 다른 사람은 오르기 동작으로(2026-10-16 밤) · 그 사람의 펫도 이 맵의 땅 위를 걷는다
	state.others.graveLayer = state.view.graveLayer
	state.others:setWho(if state.whoNext and state.whoNext.key == key then state.whoNext.roster else room.who or {}) -- (막이 닫히는 사이에 온 명단이 있으면 그것이 더 새 것 — 2026-12-12 S735)
	state.whoNext = nil
	state.grave = Grave.new(state.view.graveLayer) -- 내 비석(쓰러졌을 때만 보인다)
	state.tag = Ui.tag(state.over, Others.tagText(if state.me then state.me.level else 1, state.myName), Ui.COLOR.text, 220, true, Others.levelText(if state.me then state.me.level else 1)) -- 판 바깥 왼쪽에 레벨(2026-10-21)
	Ui.tagSkin(state.tag, state.myNtag) -- 내 이름표 테두리(2026-11-10)
	state.tagLevel = if state.me then state.me.level else 1
	state.tagTitle = if state.me then state.me.title or false else false
	Others.setTitle(state.tag, state.tagTitle) -- 내 이름표 아래의 칭호(2026-10-26)
	state.tagGuild = if state.me then state.me.gname or false else false
	Others.setGuild(state.tag, state.tagGuild) -- 내 이름표 아래의 길드 이름(2026-11-24)
	Chat.setGuild(state.tagGuild ~= false) -- 채팅 창의 「길드」 탭 · 보낼 곳(길드가 있을 때만 — 2026-11-24)
	ViewOpts.onTags = function() -- 설정의 「이름표 — 칭호 · 길드」를 바꾸면: 내 이름표 · 다른 사람들의 이름표를 다시(2026-11-25)
		if state.tag then
			Others.setTitle(state.tag, state.tagTitle)
			Others.setGuild(state.tag, state.tagGuild)
		end
		state.others:retag()
	end
	PartyHud.set(state.party, state.myId, key)
	state.fx = Effects.new(state.view.topLayer, state.over, state.view.heroLayer)
	state.others.fx = state.fx -- 다른 사람의 대쉬도 같은 효과를 낸다
	for _, d in room.drops do
		state.fx:addDrop(d)
	end
	-- 기술의 이펙트: 나와 방의 사람들이 쓰는 기술을 시험 탭과 같은 그림으로 돌린다
	state.cast = Cast.new(state.view, scene, state.fx, state.mobs)
	state.cast.onBanner = function(name: string, tone) -- 각성기의 이름(2026-11-14 — client/lune/originBanner.luau)
		local c = tone and tone.l or 0xffffff
		require(script.Parent.originBanner).show(name, Color3.fromRGB(bit32.rshift(c, 16) % 256, bit32.rshift(c, 8) % 256, c % 256))
	end
	require(script.Parent.runeView).attach(state.cast.fx) -- 룬 · 별똥별 조각을 그 장면의 점 그림판에(2026-11-07)
	-- 보상의 방이면 보상 상자(2026-10-28 — client/lune/boxView.luau) · 들어서면 위 가운데에 「상자 앞에서 ↑」
	require(script.Parent.boxView).enter(state.view.mobLayer, state.over, room.box, state.cast)
	if room.box and not room.box.opened then
		local WW = require(lune.sim.weekly).DATA.words
		Guide.banner(WW.boxHint, WW.boxShare, 4)
	end
	state.push = nil
	state.boss = BossView.new(state.mobs, state.cast, state.fx, scene, {
		-- 보스가 포효한다: 가까이(150점 안) 땅을 딛고 있으면 0.25초 동안 dist만큼 밀려난다(피해는 없다 — 시험 탭과 같다)
		push = function(x: number, dist: number)
			local b = state.body
			if b and b.ground and math.abs(b.x - x) < 150 then
				state.push = { v = (if b.x >= x then 1 else -1) * dist / 0.25, t = 0.25 }
			end
		end,
		-- 보스가 나타나 있는 동안은 보스의 곡, 쓰러지거나 사라지면 이 맵의 곡으로(같은 곡이면 이어 튼다)
		music = function(track: string?)
			if track then
				Music.play(track)
			else
				Music.scene(key)
			end
		end,
		-- 보스의 소리(2026-10-28 — 사용자: "모든 보스가 소리가없어서 심심해"): 치는 순간 · 터짐 · 포효 · 쓰러짐 · 기믹 — 이름은 공방 music.js의 boss_*(번호가 없으면 조용히 건너뛴다)
		sfx = function(k: string)
			Music.sfx(k)
		end,
	}) -- 스토리 보스가 서는 방이면 그 예고와 이펙트 · 잔상 · 화면 흔들림(없는 방에서는 아무것도 하지 않는다)
	state.actor = state.cast:actor(state.myId or 0, state.who, true)
	state.actor.x, state.actor.y = x, y
	-- 걸려 있는 버프의 모습(거신의 큰 몸 등) · 공격 속도를 새 장면의 몸에도(2026-10-18 검토: 문을 지나면 내 상태가 다시 오지 않아 사라졌다)
	if state.buffs then
		state.cast:setBuffs(state.actor, state.buffs)
	end
	state.actor.haste = state.haste or 1
	-- 직업 묶음의 스킬이 내 몸을 옮긴다(밀고 나가기 · 뛰기 · 돌아보기 · 순간이동). 자리는 여기(화면)가 정하고 서버에 알린다
	--  쓰러지면 옮기지 않는다(2026-12-13 S743): 여러 번에 나눠 옮기는 스킬(리븐 무영 섬 — 50점씩 여섯 번)은 시작할 때 뒤의 것까지 걸어 두어, 도중에 쓰러지면 쓰러진 몸이 화면에서만
	--   200점쯤 더 날아갔다(서버는 쓰러진 자리를 안다 → 제자리 소생을 받으면 도로 튕겨 갔다)
	state.cast.control = {
		move = function(v: number, t: number)
			local sk = state.skill
			if sk and sk.kit then
				sk.imp = { v = v * state.dir, t = t }
			end
		end,
		hop = function(v: number)
			if not state.dead then
				state.body.vy, state.body.ground = -v, false
			end
		end,
		face = function(d: number)
			if not state.dead then
				state.dir = d
			end
		end,
		teleport = function(tx: number, ty: number?): number? -- ty = 그 높이로(높은 땅 위에 내린다 — 2026-10-31 리븐 무영 섬)
			if state.dead then
				return nil
			end
			local sceneNow = SCENES.scenes[state.sceneKey]
			tx = math.clamp(tx, 8, sceneNow.w * 16 - 8)
			if P.solidBox(sceneNow, tx, ty or state.body.y) then
				return nil
			end
			state.body.x = tx
			if ty then
				state.body.y, state.body.vy = ty, 0
			end
			state.reportT = REPORT -- 옮긴 자리를 바로 알린다
			return tx
		end,
	}
	syncKit()
	-- 방에 서 있는 달 수정(무니)
	for _, c in room.crystals or {} do
		crystalAdd(c)
	end
	state.clip, state.clipT, state.skill = "idle", 0, nil
	state.sentX = -1
	Talk.close()
end

-- ---------- 장면 바꾸기(문 · 마을로 돌아가기 · 관리 이동) ----------
--  막을 치고(페이드 아웃) → 막 뒤에서 새 장면을 그리고 → 그 장면에 쓰인 그림이 다 불러와지면 → 막을 걷는다(페이드 인). 그동안 캐릭터는 멈춰 있다(state.busy — 자리 보고도 하지 않는다).
--   사용자 2026-10-11: "게임 시작시, 포탈 이용시 페이드 아웃 로딩 걸고 그 사이에 이미지 정확히 다 로드 해야합니다. 지금 그냥 포탈로 넘어간다음에 이미지들 로드 안되서 바로 안뜹니다."
--  한 번에 하나씩 돈다: 도는 중에 또 옮겨지면(서버가 잇달아 옮겼다) 막을 걷지 않고 이어서 그린다. 장면을 그리다 오류가 나도 막은 걷히고 캐릭터는 다시 움직인다
--   (전에는 문을 지나다 오류가 나면 state.busy가 켜진 채 남아 그 뒤로 아무것도 할 수 없었다).
--  want = 서버가 준 것 { scene, x, y, room } 또는 그것을 돌려주는 함수(문: 서버에 묻는다 — nil을 돌려주면 옮기지 않는다)
local sceneNext: any = nil
local sceneRunning = false
local function showLoaded()
	Curtain.load({ Stage.gui })
	-- 2026-12-05(사용자 "맵도, 스킬도 모든것들이 이런식으로 최적화하자"): 막이 기다린 그림을 그대로 쥐고(오래 있어도 내려지지 않게) · 문으로 이어진 장면의 그림을 뒤에서 미리 받는다(preload.luau)
	pcall(function()
		-- (2026-12-08 누수 고침: Warm의 조각(미리 받아 쥔 판 — 이웃 장면 · 캐릭터 · 남은 20초의 것)은 빼고 센다. 전에는 그것까지 「지금 장면」으로 다시 쥐어,
		--  맵을 옮길 때마다 쥔 판이 쌓이기만 하고 하나도 놓이지 않았다 — 판 한 장 = 1024x1024 약 4MB)
		Preload.scene(state.sceneKey, Curtain.images({ Stage.gui }, require(script.Parent.warm).rootFrame()))
	end)
end
-- 새 맵의 소식이 그 맵을 그리기 전(막을 치는 사이)에 왔으면 쥐어 두었다가 그린 다음에 듣는다(2026-12-12 S735). 전에는 앞 맵에 적고 버려서,
--  그 사이에 누가 주운 달돈이 새 맵의 바닥에 남거나(아무도 주울 수 없다 — 그 맵을 나갈 때까지) · 그 사이에 떨어진 것이 보이지 않았다. 한 번만 오는 소식(떨어진 것 · 수정 · 방의 상태)에 쓴다
--  state.roomWait = 접속 · 캐릭터 고르기 화면에 있는 동안(그 뒤 첫 맵을 그릴 때까지)
state.roomHeld, state.roomWait = {}, true
state.roomFlush = function()
	local held = state.roomHeld
	state.roomHeld, state.roomWait = {}, false
	for _, e in held do
		local ok, err = pcall(e[1], table.unpack(e, 2, e.n))
		if not ok then
			warn("[lune] 맵의 소식: " .. tostring(err))
		end
	end
end
state.onRoom = function(name: string, fn: (...any) -> ())
	Net.OnClient(name, function(...)
		if state.roomWait or typeof(sceneNext) == "table" then
			table.insert(state.roomHeld, table.pack(fn, ...))
		else
			fn(...)
		end
	end)
end
local function goScene(want: any)
	sceneNext = want
	table.clear(state.roomHeld) -- (앞서 쥔 것은 들르지 않고 지나친 맵의 것)
	state.busy = true
	if sceneRunning then
		return -- 돌고 있는 것이 이어서 처리한다
	end
	sceneRunning = true
	task.spawn(function()
		-- (2026-12-12 S735) 막을 걷는 사이(Curtain.IN초)에 또 옮겨진 것도 이어서 그린다: 전에는 그때 온 것은 sceneNext에 남기만 하고 아무도 그리지 않아,
		--  화면은 앞의 맵 · 서버는 새 맵인 채로 남았다(몬스터가 맞지 않고 걸어도 자리가 안 바뀐다 — 다음에 맵을 옮길 때까지). 문을 지나자마자 파티장이 보스의 방으로 데려갈 때 같은 때다
		repeat
			Curtain.cover()
			while sceneNext ~= nil do
				local job = sceneNext
				sceneNext = nil
				if typeof(job) == "function" then
					local ok, got = pcall(job)
					job = if ok then got else nil
				end
				if typeof(job) == "table" and job.scene then
					if CashShop.isOpen() then -- (2026-12-12 S735) 달빛 상점 안에 있는데 서버가 옮겼다: 공간을 치우고 새 맵을 그린다
						pcall(CashShop.moved, state.shopCtx)
						state.busy = true -- (치우면서 풀린 조작을 막을 걷을 때까지 다시 멈춘다)
					end
					local ok, err = pcall(enterScene, job.scene, job.x, job.y, job.room)
					if not ok then
						warn("[lune] 장면을 그리지 못했다 " .. tostring(job.scene) .. ": " .. tostring(err))
					end
					state.roomFlush()
					showLoaded()
				end
			end
			Curtain.lift()
		until sceneNext == nil
		state.portalCalm = os.clock() + 1 -- 막 지나온 문으로 바로 되돌아가지 않게(2026-11-09 — 위 「문 앞에서 ↑」)
		sceneRunning = false -- (afterLift보다 먼저 — 그 안에서 쉬더라도 그 사이에 온 이동은 새로 시작한다)
		task.spawn(pcall, afterLift) -- 막이 걷히면 맵 이름(2026-10-18) · 경관이 있는 곳이면 경관
		Input.flush() -- 까만 동안 누른 것은 버린다
		state.busy = false
	end)
end
-- 들어온 첫 장면(접속 · 캐릭터 고르기 뒤): 그림이 다 불러와지면 막을 걷는다 — 그때까지 캐릭터는 멈춰 있다.
--  (2026-12-12 S735) 그 사이에 서버가 또 옮겼으면 막 · 조작은 goScene이 맡는다(전에는 여기서 막을 걷고 움직이게 해, 새 맵이 그려지기 전에 드러났다)
state.firstLift = function()
	task.spawn(function()
		showLoaded()
		if not sceneRunning then
			Curtain.lift()
		end
		if sceneRunning then
			return
		end
		pcall(afterLift)
		Input.flush()
		state.busy = false
	end)
end

-- ---------- 기술 ----------
-- 기술을 서버에 보낸다. 탄 채면 화면도 바로 내린다(서버는 Skill을 받으면 내린다 — world.luau · 2026-12-03 사용자 "화면에서도 바로내려야해":
--  그 전에는 버프 · 온오프 · 놓는 기술을 쓰면 서버만 내려, 화면은 탄 채로 있다가 서버의 Who가 오면 툭 내려졌다 · 공격은 쓰는 동안만 탈것을 숨겼다). 탄 채 대쉬(RideDash)는 Skill이 아니라 내리지 않는다
local function sendSkill(...)
	if state.myRide then
		state.myRide = nil
		if state.ride then
			state.ride:setRide(nil)
		end
	end
	state.castAt = state.clock -- (아래 reportMove — 기술을 쓴 뒤에는 자리가 그대로여도 다시 알린다)
	Net.FireServer("Skill", ...)
end
-- 스킬을 쓰는 소리(2026-12-04 사용자 "스킬효과음같은거 넣고" — Aether로 만든 기술마다의 소리 · 공방 js/lune/design/skillSfx.js의 sk_<기술>):
--  내 캐릭터가 그 기술을 쓰기 시작할 때 한 번(이어지는 구간 · 남의 기술에는 나지 않는다 — 제가 정한 것). 맞을 때의 소리는 그대로 데미지 소리뿐(10-14)
--  제 소리가 없는 이동기는 그 직업의 대쉬 소리로(2026-12-07 S665 — 사용자 "엑시온 스킬사운드 나오는지확인하고": 3차 「돌격」(ax_leap)은 sk_ax_leap가 없어 아무 소리도 나지 않았다 →
--  1차 대쉬와 같은 act_dash_axion. 리븐 rv_chain · 리퍼 rp_drag · 살라맨더 sl_rush도 제 소리가 없지만 말씀이 액시온뿐이라 그대로 둠)
local MOVE_DASH_SOUND = { ax_leap = "act_dash_axion" }
local function skillSound(id: string)
	Music.sfx(MOVE_DASH_SOUND[id] or ("sk_" .. id))
end
-- 모으는 구간이 있는 기술인가(액시온 — 2026-12-05 사용자 "엑시온 차징하는 소리가없고 너무 날렵한소리가 나는데 대형도끼를들고 차징하는직업의 묵직한소리가나야해"):
--  그런 기술의 소리(sk_<기술> — 휘두름 · 부딪침)는 쓰기 시작할 때(도끼를 드는 때)가 아니라 모은 뒤 내려찍는 구간이 시작할 때 난다
local function hasCharge(segs): boolean
	for _, sg in segs or {} do
		if sg.charge then
			return true
		end
	end
	return false
end
-- 모으는 동안의 소리(2026-12-05): 키를 누르고 모으는 동안 「ax_charge」(묵직하게 차오르는 소리) — 떼거나 · 끝까지 모이거나 · 기술이 끊기면 끊는다(step이 장마다 본다).
--  끝까지 모아 친 한 방에는 「ax_charged」를 더한다(chargedSound)
local function chargeTick(on: boolean)
	if on then
		state.chargeSeen = state.clock
		if state.chargeSnd == nil then
			local _, snd = Music.sfx("ax_charge", true)
			state.chargeSnd = snd or false -- (false = 내지 못했다 — 번호가 없거나 꺼 두었다: 이 모으기 동안 다시 묻지 않는다)
		end
	elseif state.chargeSnd ~= nil then
		Music.stopSfx(state.chargeSnd or nil)
		state.chargeSnd = nil
	end
end
local function chargedSound()
	Music.sfx("ax_charged")
end
local function startSeg(id: string, seg: number, lv: number?)
	local def = COMBAT.skills[id]
	if seg > 1 and def and def.segs[seg - 1] and def.segs[seg - 1].charge then
		chargeTick(false)
		skillSound(id) -- 모은 뒤 내려찍는 구간(2026-12-05 — 위 hasCharge)
	end
	local sk = { id = id, def = def, seg = seg, t = 0, queued = false, vx = nil :: number?, move = 0, shown = {}, air = false, avx = 0 }
	-- 살라맨더의 1차 기술을 공중에서: 땅에 닿을 때까지 뛰던 기세를 잇는다(2~4차 기술의 avx와 같다 — 평소 달리기 빠르기까지 · 2026-12-02 사용자 "점프후 공격이 매끄럽지못허거나": 그 전에는 공중에서 옆으로 멈춰 곧장 떨어졌다)
	if state.who == "salamander" and def.type ~= "move" and not state.body.ground then
		local runCap = require(lune.config.game).RUN * (state.body.run or 1)
		sk.air, sk.avx = true, math.clamp(state.body.vx or 0, -runCap, runCap)
	end
	local hot: any = state.enhOf(id, seg) -- (살라맨더의 강화판 — 서버에 함께 보내고 그 판을 강화판으로 그린다)
	if seg > 1 and def.segs[seg - 1].charge then
		hot = lv or 0 -- 모으기 다음 구간: 화면이 센 모은 단계를 보낸다 — 서버가 흐른 시간으로 검사해 흔들림 안이면 이 단계로 판정(보이는 범위 = 맞는 범위 · sim/kit.luau Kit.chargeClaim · 2026-11-11 밤)
	end
	-- (사신 각성 — 리퍼가 사신으로 변해 있는 동안 사냥기 · 공격기의 다시 쓰기가 없다 · 서버 world.luau와 같다 · 2026-10-31)
	if seg == 1 and def.cd > 0 and not state.noCd(def.type) then
		state.cds[id] = state.clock + def.cd
	end
	-- 첫 구간과, 한 번 더 눌러 잇는 구간 · 힘을 모으는 구간의 다음 구간만 서버에 알린다(저절로 이어지는 구간은 서버가 알아서 잇는다).
	--  힘을 모으는 구간의 다음 = 키를 뗀 때(또는 끝까지 모인 때) 나간다 — 서버가 그 사이의 시간으로 모은 단계를 셈한다
	if seg == 1 or def.segs[seg].next or def.segs[seg - 1].charge then
		sendSkill(id, seg, state.body.x, state.body.y, state.dir, hot)
	end
	if def.type == "move" then
		sk.vx = state.dir * def.speed
		sk.move = def.dist / def.speed
		Music.sfx("act_dash_" .. tostring(state.who)) -- 직업마다의 대쉬 소리(2026-11-24 — 사용자가 가져온 소리 · 10-14에 빼신 대쉬 소리가 새 소리로)
		-- 대쉬의 효과(시험 탭과 같다): 시작할 때 속도선, 가는 동안 잔상(stepSkill)
		state.fx:streaks(state.body.x, state.body.y, def.speed, state.dir, CLASSES.classes[state.who].tone)
	else
		-- 그 구간의 이펙트(휘두른 자국 · 고리 · 파편 …). lv = 모은 단계
		local a = state.actor
		a.x, a.y, a.dir = state.body.x, state.body.y, state.dir
		state.cast:start(a, id, seg, lv or 0, hot)
	end
	state.skill = sk
end

-- 장치의 셈(sim/kit.luau)에 넘길 내 모습: 직업과 배운 스킬
local function kitHero()
	return { class = state.who, skills = if state.me then state.me.skills else {}, kit = if state.me and state.me.kit then state.me.kit else { on = false }, chargeCut = if state.me then state.me.chargeCut else 0 } -- chargeCut = 서버가 준 모으는 시간의 몫(전투 호흡)
end

-- ---------- 2~4차의 쓰는 스킬(직업 묶음의 그 스킬) ----------
--  구간은 여기(화면)가 잇는다 — 시험 탭의 step()과 같은 법: 보통 구간은 끝 장을 넘기면 · loop는 dur 뒤에 · hold는 키를 떼면(min ~ max) · charge는 키를 떼거나 끝까지 모이면 · till은 조건이 되면.
--  구간이 시작될 때마다 서버에 알리고(Skill), 판정과 피해는 서버가 같은 스킬을 돌려 정한다(sim/caster.luau). 이펙트는 cast.luau가 그 구간을 돌린다.
--  땅에서 쓰는 기술(ground)을 공중에서 쓰면 내리꽂는 것은 아직 없다 — 땅에서만 써진다.
local function kitLast(s): number
	return Caster.lastFrame(state.who, s)
end
-- 그 구간의 지금 장(0부터): 되풀이 구간은 끝 장을 넘으면 loopFrom으로 돌아간다
local function kitFrame(sk): number
	local s = sk.s
	local from, to = s.from or 0, sk.last
	local f = from + math.floor(sk.t * (s.fps or 14))
	if not (s.loop or s.hold or s.charge or s.till) then
		return math.min(to, f)
	end
	local lf = s.loopFrom or from
	return if f <= to then f else lf + ((f - to - 1) % (to - lf + 1))
end

local function startKit(id: string, seg: number, lv: number?)
	local kdef = Kitset.skill(id)
	local body = state.body
	local prev = state.skill
	-- avx = 공중에서 쓴 것이 땅에 닿을 때까지 잇는 「뛰던 기세」 — 평소 달리기 빠르기까지만(2026-11-09 사용자 "살라 해일이나 광선쓰면서 대쉬->해일 -> 대쉬 하면 모션 스킵하면서 슈퍼대쉬처럼되는데" ·
	--  "리븐도 순보랑 질풍일섬을 거의 동시에 쓰면 슈퍼점프가 될때가있어": 대쉬가 끝난 순간의 대쉬 빠르기(순보 520 · 살라맨더 대쉬)가 그대로 들어가, 떨어지지 않는(float) 해일 · 질풍 일섬 내내 대쉬처럼 미끄러졌다)
	local runCap = require(lune.config.game).RUN * (body.run or 1)
	local sk = if prev and prev.kit and prev.id == id then prev else { kit = true, id = id, kdef = kdef, lv = 0, air = not body.ground, avx = math.clamp(body.vx or 0, -runCap, runCap), action = nil :: any }
	if seg > 1 and kdef.segs[seg - 1] and kdef.segs[seg - 1].charge then
		chargeTick(false)
		skillSound(id) -- 모은 뒤 내려찍는 구간(2026-12-05 — 위 hasCharge)
	end
	sk.seg, sk.s, sk.t, sk.pressed, sk.imp = seg, kdef.segs[seg], 0, false, nil
	sk.lv = lv or sk.lv
	sk.last = kitLast(sk.s)
	state.skill = sk
	local hot: any = state.enhOf(id, seg) -- (살라맨더의 강화판 — 서버에 함께 보내고 그 판을 강화판으로 그린다)
	if seg > 1 and kdef.segs[seg - 1] and kdef.segs[seg - 1].charge then
		hot = sk.lv or 0 -- 모으기 다음 구간: 화면이 센 모은 단계(서버 caster가 info.claim으로 검사 — sim/kit.luau Kit.chargeClaim · 2026-11-11 밤)
	end
	sendSkill(id, seg, body.x, body.y, state.dir, hot)
	local a = state.actor
	a.x, a.y, a.dir, a.ground, a.vx, a.vy = body.x, body.y, state.dir, body.ground, body.vx or 0, body.vy or 0
	state.cast:start(a, id, seg, sk.lv, hot)
end

local function stepKit()
	local sk = state.skill
	local s, body, a = sk.s, state.body, state.actor
	sk.t += STEP * (if s.charge or s.fixed then 1 else state.haste) -- (fixed = 그림의 때에 맞춘 구간 — 살라맨더 화산권 2026-11-30) 공격 속도 버프: 동작이 그만큼 빨라진다(힘 모으기 구간은 그대로)
	a.x, a.y, a.dir, a.ground, a.vx, a.vy = body.x, body.y, state.dir, body.ground, body.vx or 0, body.vy or 0
	local down = sk.action ~= nil and Input.held(sk.action)
	local done
	if s.loop then
		done = sk.t >= s.dur
	elseif s.hold then
		done = (not down and sk.t >= (s.min or 0.15)) or sk.t >= (s.max or 3)
	elseif s.charge then
		-- 힘 모으기: 이 구간의 동작이 끝난 뒤에도 키를 누르고 있으면 단계가 오른다(서버가 같은 시간으로 센다). 만월이면 모으지 않아도 가득
		local per, levels = Caster.chargeOf(kitHero(), s)
		local base = Caster.segTime(state.who, s)
		-- 넘치는 힘(액시온 4차): 서버가 알려 준 시간 안이면 2단계에서 모으기 시작한다(서버 sim/caster.luau의 begin과 같은 셈 — 2026-10-28)
		local sf = COMBAT.passive.ax_charge3
		local from = if levels > 0 and sf and not state.full and (state.surgeAt or 0) > state.clock then math.min(sf.fx.surgeFrom, levels) else 0
		local lv = if levels > 0 and state.full then levels else math.clamp(math.floor(math.max(0, sk.t - base) / per + 1e-6) + from, 0, levels)
		if lv > sk.lv then
			sk.lv = lv
			state.cast:chargeUp(a, lv, lv >= levels and not state.full) -- 끝까지 모였다(만월로 바로 찬 것은 아니다): 살짝 흔들린다
			if lv >= levels and levels > 0 and not state.full then
				chargedSound() -- 끝까지 모였다: 묵직한 울림(2026-12-05)
			end
		end
		-- 머리 위의 게이지(2026-10-28): 이 구간의 동작이 끝난 뒤 키를 누르고 있는 동안 모은 만큼 차오른다(만월이면 띄우지 않는다 · 넘치는 힘이면 2단계만큼 찬 채로 시작)
		a.chargeP = if levels > 0 and not state.full and down and sk.t > base then math.min(1, (sk.t - base + from * per) / (per * levels)) else nil
		done = sk.t >= base and (not down or sk.lv >= levels)
		chargeTick(levels > 0 and not state.full and down and not done) -- 모으는 동안의 소리(2026-12-05)
		if done and from > 0 then
			state.surgeAt = 0 -- 이 한 방에 썼다(서버도 지운다)
		end
	elseif s.till then
		done = s.till(a.g) == true or sk.t >= (s.max or 1.5)
	else
		done = (s.from or 0) + math.floor(sk.t * (s.fps or 14)) > sk.last
	end
	if done then
		local nextS = sk.kdef.segs[sk.seg + 1]
		if nextS and (not nextS.needPress or sk.pressed) then
			startKit(sk.id, sk.seg + 1, sk.lv)
		else
			state.skill = nil
			a.charge = 0 -- 머리 위의 모은 단계를 지운다
		end
	end
end

-- 머리 위의 힘 모으기 게이지 · 커진 몸을 지운다
local function clearPips()
	if state.actor then
		state.actor.charge = 0
		state.actor.chargeP = nil
	end
end

-- action = 그 기술을 쓴 키(Input의 이름 — "slot:3" · "tslot:2" …). 힘을 모을 때 그 키를 누르고 있는지 본다
-- 퀘스트의 자리(맵에 놓인 것 앞에서 ↑를 누르는 일): 그 위에 주민 머리 위의 것과 같은 「!」를 띄운다. 자리는 이 장면의 것만 — 퀘스트가 바뀌거나 장면이 바뀌면 다시 만든다
local function clearSpots()
	for _, sp in state.spots do
		sp.mark:Destroy()
		sp.tag.Frame:Destroy()
	end
	table.clear(state.spots)
end
local function drawSpots()
	clearSpots()
	if not state.view or not state.over then
		return
	end
	local spots = Quests.spotsIn(state.quests or {}, state.sceneKey)
	-- 숨은 이야기(2026-10-16 — 그 앞에서 ↑로 읽는다): 아직 안 읽은 것만 「!」가 뜬다(읽은 것도 다시 읽을 수 있다 — 표시 없이)
	for _, st in Bond.DATA.stories do
		if st.scene == SCENES.base(state.sceneKey) then -- (채널의 방 r2a1#c2도 그 맵의 것 — 2026-11-19)
			local read = state.bond ~= nil and state.bond.story[st.id] == true
			table.insert(spots, { story = st.id, x = st.x, y = st.y, up = 30, act = st.act, place = st.name, quiet = read })
		end
	end
	for _, sp in spots do
		sp.mark = Kit.part(state.view.topLayer, SceneView.MARK["!"], 0, 0)
		sp.mark.Visible = not sp.quiet
		sp.mark.Name = "SpotMark"
		sp.mark.ZIndex = 6
		sp.tag = Ui.tag(state.over, ("%s %s"):format(Input.upText(), sp.act), Ui.COLOR.accent, 220) -- (「위」 글쇠 — WASD 타입이면 W · 2026-11-24 저녁)
		sp.tag.Frame.Visible = false
		table.insert(state.spots, sp)
	end
end
-- 달조각(2026-10-16 — 로스트아크의 모코코 씨앗): 이 장면의 아직 못 주운 것을 땅 위에 띄운다(닿으면 서버가 줍는다 — BondView)
local function clearShards()
	for _, sh in state.shards do
		sh.frame:Destroy()
	end
	table.clear(state.shards)
end
-- 「위」 글쇠가 바뀌면(키 설정의 조작 타입 · 위 키 — 2026-12-03 점검): 문 · 간이 포탈의 이름표와 퀘스트 자리의 「↑ 살펴보기」를 지금의 키로 다시 적는다
state.relabelUp = function()
	if state.view then
		state.view:relabelUp()
	end
	drawSpots()
end
local function drawShards()
	clearShards()
	if not state.view then
		return
	end
	for _, x in Bond.DATA.shards do
		if x.scene == SCENES.base(state.sceneKey) and not (state.bond and state.bond.shard[x.id]) then -- (채널의 방도 — 2026-11-19)
			local frame = Kit.group(state.view.topLayer, 0, 0, Kit.ICON, Kit.ICON)
			Kit.icon(frame, "shard_moon", 0, 0)
			local scale = Instance.new("UIScale")
			scale.Scale = 0.75
			scale.Parent = frame
			frame.Name = "Shard_" .. x.id
			frame.ZIndex = 6
			table.insert(state.shards, { id = x.id, x = x.x, y = x.y, frame = frame })
		end
	end
end
state.drawShards = drawShards

-- 가까이에 있는 자리(없으면 nil)
local Pick = require(lune.ui.pick) -- ↑가 닿는 거리 · 겹칠 때 가장 가까운 것(2026-12-01)
local function nearSpot(x: number, y: number)
	return Pick.near("spot", state.spots, x, y) -- (닿는 거리 = Quests.USE_REACH와 같은 수 — 가까운 쪽)
end
-- ↑가 잡을 것(2026-12-01 사용자 "비율 잘수정해야지" — shared ui/pick.luau): 닿는 간이 포탈 · 문 · 퀘스트의 자리(숨은 이야기) · 주민 가운데 가장 가까운 것의 가지.
--  그 전: 그 차례로 먼저 닿는 것 — 문 곁 27점의 순위 석상은 석상만 잡히는 폭이 16 ~ 21점이었고, 간이 포탈 곁 13점의 「물가의 별꽃」은 꽃 앞에서 ↑를 누르면 맵 건너편으로 옮겨졌다.
--  calm = 문 · 간이 포탈을 막 지나온 동안(그동안은 간이 포탈과 여느 문을 세지 않는다 — 던전 · 보스의 문은 센다: 아래 ↑의 셈과 같다)
local function upNearest(x: number, y: number, calm: boolean): (string?, any)
	if not state.view then
		return nil, nil
	end
	local gate = state.view:portalNear(x, y)
	if gate and calm and not gate.dungeon and not gate.weekly then
		gate = nil
	end
	local found = { warp = if calm then nil else state.view:warpNear(x, y), gate = gate, spot = nearSpot(x, y), npc = state.view:npcNear(x, y) }
	local kind = Pick.first(x, found)
	return kind, if kind then found[kind] else nil -- (둘째 = 잡을 그것 — 문 · 간이 포탈 · 자리의 「↑ …」 이름표는 이것일 때만 뜬다: 2026-12-03)
end
-- 폰의 상호작용 단추가 지금 할 일(2026-12-03 사용자 "배경에 상호작용하는 퀘스트들있는데 눈덩이때문에 눈덩이우선으로되잖아 … 모바일 생각을해야지"):
--  단추의 글씨(Touch.setAct)와 누를 때 하는 일(onAct)을 이 하나로 셈한다. 그 전: 글씨는 퀘스트의 자리 · 상자 · 경관 · 룬 곁을 먼저 골랐는데
--  누르면 「곁에 주민 · 문만 없으면 눈 줍기」라 샘 · 깃발 같은 배경의 퀘스트 자리 앞에서 눈만 뭉쳐졌다. 눈 줍기는 곁에 아무것도 없을 때만
local function actKind(x: number, y: number): string?
	if state.dead then
		return nil
	elseif require(script.Parent.raceView).active() then
		return nil -- 루돌프 레이싱(2026-12-09 S686 혼자 달리기): 달리는 판이 화면을 덮은 동안은 할 일이 없다
	elseif require(script.Parent.runeView).ready(x, y) then
		return "rune"
	end
	local dropId, fits = nil, false
	if state.fx then
		dropId, fits = state.fx:dropNear(x, y, RULES.pickup, state.myId, state.bag)
	end
	if dropId and fits then
		return "pickup"
	elseif require(script.Parent.boxView).near(x, y) then
		return "chest"
	elseif state.body and SCENES.scenes[state.sceneKey] and Wind.padAt(SCENES.scenes[state.sceneKey], state.body) then
		return "wind" -- 날개 발판 위(2026-12-09 S698): 단추 = 「날아가기」(↑와 같은 길 — 위 wantUp)
	end
	local upKind = upNearest(x, y, false) -- (↑가 잡을 것과 같은 셈 — 가장 가까운 것: 2026-12-01)
	local vista = SCENES.scenes[state.sceneKey] and SCENES.scenes[state.sceneKey].vista
	if upKind == "gate" or upKind == "warp" then
		return "portal"
	elseif upKind == "spot" or require(script.Parent.runeView).near(x, y) then
		return "spot"
	elseif upKind == "npc" then
		return "npc"
	elseif vista and vista.x and math.abs(x - vista.x) <= 40 then
		return "vista"
	elseif dropId then
		return "pickup" -- 가방이 가득 차 넣지 못하는 것: 곁의 문 · 주민 · 상자보다 뒤(2026-12-13 S743 — 전에는 그것이 떠 있는 동안 문 · 주민을 누를 수 없었다). 누르면 「가득 찼다」고 알린다
	elseif require(script.Parent.snowFight).can(state.sceneKey) then
		return "snow" -- 마을 눈싸움의 「눈 줍기」(2026-11-28 — 곁에 아무것도 없을 때)
	end
	return nil
end

-- 새 캐릭터는 첫 퀘스트 「첫 기술」을 끝내야(사제에게 말을 걸어야) 기술을 쓴다 — 그때 스킬 칸이 생긴다
--  hudOnly = 스킬 칸(화면 아래 줄)을 숨기는가 · 「기술을 배웠다」를 알리는가만 볼 때: 매크로 확인은 빼고 새 캐릭터의 잠금만(2026-11-07 — 매크로 확인이 떠 있는 동안 스킬 칸이 사라졌다가
--   확인을 끝내도 다음 내 상태가 올 때까지 돌아오지 않았다: 사용자 "매크로 확인 떠서 하고나서 스킬버튼 누르면 스킬창 안뜨는 버그")
local function skillsLocked(hudOnly: boolean?): boolean
	if not hudOnly and require(script.Parent.raceView).active() then
		-- 눈길 질주(2026-12-09 S686 혼자 달리기): 달리는 판이 화면을 덮은 동안은 기술을 쓰지 않는다.
		--  스킬 칸 · 폰의 기술 단추는 숨기지 않는다(hudOnly 제외 — 2026-12-09 S696 사용자 "질주 플레이하고나서 아예 스킬아이콘이 날아가거나 버튼이 날아가는경우가잇어":
		--  달리는 동안 내 상태가 오면(판 끝의 눈꽃 등) 스킬 칸이 숨었고 판을 닫아도 다음 내 상태가 올 때까지 돌아오지 않았다 · 달리는 판(RaceView.Z 40)이 화면 틀(10)을 덮으니 숨길 까닭이 없다)
		return true
	end
	if not hudOnly and require(script.Parent.ui.macroWindow).isOpen() then
		return true -- 매크로 확인 문제가 떠 있는 동안은 스킬을 쓰지 못한다(서버도 받지 않는다 — 2026-10-24)
	end
	if not hudOnly and state.icedTill and os.clock() < state.icedTill then
		-- 얼음 감옥에 갇힌 동안(얼어붙은 검은 발톱 — frostView · 2026-12-03 · 서버도 받지 않는다): 기술만 막는다.
		--  스킬 칸 · 폰의 기술 단추는 숨기지 않는다(hudOnly 제외 — 2026-12-11 사용자 "모바일에서 눈길질주 말고도 스킬아이콘이 사라지는문제가 있는지 확인해봐":
		--  갇힌 동안 내 상태가 오면 칸이 숨었고, 풀려나도 다음 내 상태가 올 때까지 돌아오지 않았다 — 눈길 질주(S696)와 같은 꼴)
		return true
	end
	if Tutorial.isDream(state.sceneKey) then
		return false -- 꿈(튜토리얼)에서는 첫 사냥기를 써 본다(사제에게 배우기 전이어도)
	end
	return state.me ~= nil and Quests.isNew(state.quests or {}, state.me.level)
end

-- 전직할 레벨이 됐다: 화면 가운데에 「달이 부른다」 — 그믐 사제에게 가서 전직 퀘스트를 받으라고 알린다(받을 수 있게 된 때 한 번).
--  퀘스트는 저절로 받지 않는다(사용자 2026-10-11) — 전에는 이때 퀘스트가 저절로 들어왔다
local function jobCall()
	if not state.me then
		return
	end
	for _, def in Quests.openJobs(state.quests or {}, state.me.level) do
		if not state.jobSeen[def.id] then
			state.jobSeen[def.id] = true
			Guide.banner("달이 부른다", ("%s에게 가서 「%s」 퀘스트를 받는다"):format(state.npcNames[def.giver] or "그믐 사제", def.name), 6)
		end
	end
end

-- 잇기(살라맨더의 연환 — 2026-11-30 · 공방 luneTab.js tryStart의 kit.cancel · 서버 sim/caster.luau Caster:canCut · world.luau의 out과 같은 셈):
--  쓰는 중인 기술의 이 구간의 타가 모두 나갔고 누른 것이 그 기술과 다른 연환 기술인가 — 그러면 거두는 동작을 건너뛰고 바로 넘어간다
local function chainCut(id: string): boolean
	local cur, a = state.skill, state.actor
	local run = a and a.skill
	if not cur or not run or run.def.id ~= cur.id or not KitSim.chainPair(kitHero(), cur.id, id) then
		return false
	end
	return Caster.cutOpen(run.s, run.i, run.t) -- (연타형 구간은 첫 타 뒤부터 — 난타 · 불주먹 연타: 2026-12-04)
end
-- 잇는다: 그 순간의 몸을 잔상으로 남기고(손에서 불티 — 묶음의 onCancel) 쓰던 기술을 치운다. 새 기술은 부른 쪽이 바로 시작한다
local function doCut()
	local a = state.actor
	a.x, a.y, a.dir = state.body.x, state.body.y, state.dir
	a.g.ghost()
	if a.kit and a.kit.onCancel then
		a.kit.onCancel(a.g)
	end
	state.skill = nil
	clearPips()
end

local function trySkill(id: string, action: string?)
	if skillsLocked() then
		return
	end
	-- 마을 눈싸움(2026-11-28 — client/lune/snowFight.luau): 눈덩이를 든 채 공격 스킬을 누르면 그 기술 대신 던진다(이동기 · 버프는 그대로)
	do
		local SF = require(script.Parent.snowFight)
		-- (무니 「가호」면 같은 키의 얼굴(_g — 버프)로 본다: 2026-12-03 점검 — 그 전에는 칸에 버프 그림이 보이는데 눈덩이가 나가고 버프는 걸리지 않았다)
		if SF.have > 0 and not state.dead and not state.busy and SF.isAttack(KitSim.face(kitHero(), id)) and SF.throw(state, Net, state.clock) then
			return
		end
	end
	-- 온오프 사출기: 누르면 켜고 끈다(쓰는 동작이 없다 — 서버가 바꾸고 내 상태로 돌려준다)
	if KitSim.isToggle(kitHero(), id) then
		if not state.dead and not state.busy and state.clock - (state.toggleAt or -9) > 0.3 then
			state.toggleAt = state.clock
			sendSkill(id, 1, state.body.x, state.body.y, state.dir)
			skillSound(id)
			-- 화면은 누르는 순간 바꾼다(2026-11-25 사용자 "검, 가호 전환이 너무 딜레이가 심해 바로바로 전환이되어야해 … 가호상태에서 버프쓰고 전환하고 검공격하면 가호공격이 나가버려" —
			--  그 전: 서버가 돌려준 내 상태(Self)가 올 때까지 옛 모드라 그 사이에 누른 스킬이 옛 얼굴(가호 → 가호 공격)로 나가고 서버는 그것을 버렸다).
			--  같은 Skill 리모트로 보내므로 서버는 전환을 먼저 받고 다음 스킬을 받는다. 서버의 답이 1.2초 안에 같은 모드로 오지 않으면 서버의 값으로 돌아간다(Self 받는 곳)
			if state.me and state.me.kit and state.applyKit then
				local want = not state.me.kit.on
				state.me.kit.on = want
				state.togglePend = { on = want, at = state.clock }
				state.applyKit(state.me)
			end
		end
		return
	end
	-- 버프(갱신 · 파티 · 생존 · 극딜 · 공용): 누르면 바로 걸린다 — 쓰는 동작이 없고, 다른 동작 중에도 걸린다. 걸리는 순간의 이펙트는 바로 내고, 버프는 서버가 건다
	-- 설치 · 소환 가운데 누르면 바로 놓이는 것(화로 · 망령 · 수호령)도 같다 — 태우는 영혼이 모자라면 놓이지 않는다
	id = KitSim.face(kitHero(), id) -- 무니의 두 얼굴(2026-11-20): 「가호」면 같은 키의 스킬이 그 얼굴(<이름표>_g — 따로 된 스킬 · 따로 도는 다시 쓰기)로 나간다
	local placed = COMBAT.placed[id]
	if placed and placed.cast == "instant" and not Buffs.is(id) then
		local me = state.me
		if state.dead or state.busy or not me or placed.who ~= state.who or (me.skills[id] or 0) < 1 or (state.cds[id] or 0) > state.clock then
			return
		end
		if placed.cost and (not me.kit or me.kit.souls < placed.cost) then
			return
		end
		state.cds[id] = state.clock + math.max(placed.cd, 0.5)
		local a = state.actor
		a.x, a.y, a.dir = state.body.x, state.body.y, state.dir
		state.cast:instant(a, id)
		sendSkill(id, 1, state.body.x, state.body.y, state.dir)
		skillSound(id)
		return
	end
	if Buffs.instant(id) then
		if state.dead or state.busy or not state.me or not Buffs.learned(kitHero(), id) or (state.cds[id] or 0) > state.clock then
			return
		end
		-- 사신화(리퍼 — 2026-10-31 게이지 직업): 사신 게이지가 가득할 때만(서버의 Buffs.hooks와 같다) · 변해 있는 동안은 다시 걸지 않는다
		if id == KitSim.FORM and ((state.me.kit and state.me.kit.gauge or 0) < (state.me.kit and state.me.kit.gaugeMax or KitSim.gaugeMax(state.me)) or state.formOn()) then
			if state.fx and not state.formOn() then
				state.fx:float(UI_DATA.buffTip.gaugeNeed, state.body.x, state.body.y - 46, Effects.MINT, 1.4)
			end
			return
		end
		state.cds[id] = state.clock + math.max(Buffs.cdOf(kitHero(), id), 0.5) -- (레벨에 따라 줄어드는 다시 쓰기 — 용사의 의지 · 서버 Buffs.cast와 같은 셈: 2026-12-01)
		local a = state.actor
		a.x, a.y, a.dir = state.body.x, state.body.y, state.dir
		state.cast:instant(a, id)
		sendSkill(id, 1, state.body.x, state.body.y, state.dir)
		skillSound(id)
		return
	end
	-- 2~4차의 쓰는 스킬(사냥기 · 보스기 · 공격기 · 큰 기술 · 바인드 · 회복)
	local castDef = COMBAT.cast[id]
	if castDef then
		local me = state.me
		if castDef.who ~= state.who or state.dead or state.busy or not me or (me.skills[id] or 0) < 1 then
			return
		end
		local kdef = Kitset.skill(id)
		local cur = state.skill
		local cut = cur ~= nil and not kdef.instant and chainCut(id) -- (살라맨더의 잇기 — 위 chainCut)
		if cur and not kdef.instant and not cut then
			-- 같은 키를 한 번 더: 이어 누르는 구간이 나간다(암살의 마무리 · 염왕권 …)
			local more = false
			if cur.kit and cur.id == id then
				cur.pressed = true
				cur.action = action or cur.action
				for i = (cur.seg or 1) + 1, #(cur.kdef.segs or {}) do
					more = more or cur.kdef.segs[i].needPress == true
				end
			end
			state.lastTry = if more then nil else "busy" -- (아래 skillBuf: 이어 누르는 구간이 없으면 기억해 두었다가 쓸 수 있게 되는 장에 나간다)
			return
		end
		if (state.cds[id] or 0) > state.clock then
			return
		end
		local a = state.actor
		a.x, a.y, a.dir = state.body.x, state.body.y, state.dir
		-- 쓸 수 있는 때(묶음의 can — 리븐의 처형 같은 것): 동작이 없는 것도 여기서 본다 · cantTip = 그때 머리 위에 띄울 글(buffTip의 이름 — 2026-11-03 살라맨더의 큰 한 방이 처음 썼고 11-04 그 스킬을 뺐다)
		if kdef.can and not kdef.can(a.g) then
			if kdef.cantTip and state.fx and UI_DATA.buffTip[kdef.cantTip] then
				state.fx:float(UI_DATA.buffTip[kdef.cantTip], state.body.x, state.body.y - 46, Effects.PINK, 1.2)
			end
			return
		end
		if kdef.instant then
			-- 쓰는 동작이 없는 것(버프 · 리퍼의 사신화 같은 것): 다른 동작 중에도 바로 나간다
			state.cds[id] = state.clock + math.max(castDef.cd, 0.5)
			state.cast:instant(a, id)
			sendSkill(id, 1, state.body.x, state.body.y, state.dir)
			skillSound(id)
			return
		end
		-- 뛰는 중에도 쓰는 것: 사냥기 · 보스기(묶음이 따로 정한 것은 그대로). 땅에서 쓰는 기술은 땅에서만
		local airOk = if kdef.air ~= nil then kdef.air else (castDef.type == "mob" or castDef.type == "boss")
		if not state.body.ground and not state.held and (not airOk or kdef.ground) then -- (용암 거인에게 잡혀 공중에 묶인 동안은 땅에서 쓰는 것도 — 2026-11-10)
			return
		end
		if castDef.cd > 0 and not state.noCd(castDef.type) then -- (사신 각성 — 서버 world.luau Kit.noCd와 같다)
			state.cds[id] = state.clock + castDef.cd
		end
		if cut then
			doCut()
		end
		startKit(id, 1, 0)
		state.skill.action = action
		if not hasCharge(kdef.segs) then
			skillSound(id) -- (모으는 기술은 내려찍을 때 — startKit)
		end
		return
	end
	local def = COMBAT.skills[id]
	if not def or def.who ~= state.who or state.dead or state.busy then
		return
	end
	if def.type == "move" and state.rideDashTry() then
		return -- 탄 채 대쉬(내리지 않는다 — 위 state.rideDashTry)
	end
	local sk = state.skill
	local cut = sk ~= nil and def.type ~= "move" and chainCut(id) -- (살라맨더의 잇기 — 위 chainCut)
	if sk and not cut then
		if sk.kit then
			-- 자유 구간(몰아치기 — 2026-10-25)에서 대쉬: 돌던 채로 대쉬만큼 미끄러진다(대쉬의 빠르기 · 거리 · 다시 쓰기 그대로 — 서버의 이동 몫 초당 300점 안)
			if sk.s and sk.s.free and def.type == "move" and not sk.imp and (state.cds[id] or 0) <= state.clock then
				state.cds[id] = state.clock + def.cd
				sk.imp = { v = state.dir * def.speed, t = def.dist / def.speed }
				state.fx:streaks(state.body.x, state.body.y, def.speed, state.dir, CLASSES.classes[state.who].tone)
			end
			-- 2~4차의 스킬을 쓰는 중이다. 공격 기술이면 기억해 둔다(아래 skillBuf — 살라맨더: 잇기가 열리는 장에 나간다).
			--  2026-12-08 제보 "불주먹연타로 난타 캔슬 안됨"(영상: 난타를 누르고 0.07초 뒤 불주먹 연타 — 난타의 잇기는 첫 발톱 0.16초 뒤부터):
			--  그 전에는 이 길만 「busy」를 적지 않아 1차 기술(불주먹 연타 · 불덩이 던지기)의 키가 버려졌다 — 2~4차 기술끼리(위 castDef의 길)는 기억해 두어 이어졌다
			state.lastTry = if def.type == "move" then nil else "busy"
			return
		end
		-- 같은 키를 한 번 더: 이어지는 구간이 있으면 예약한다
		local nextSeg = def.segs[sk.seg + 1]
		if sk.id == id and nextSeg and nextSeg.next then
			sk.queued = true
			sk.action = action or sk.action
			return
		end
		state.lastTry = if def.type == "move" then nil else "busy" -- (아래 skillBuf)
		return
	end
	if (state.cds[id] or 0) > state.clock then
		return
	end
	if cut then
		doCut()
	end
	startSeg(id, 1)
	state.skill.action = action
	if def.type ~= "move" and not hasCharge(def.segs) then
		skillSound(id) -- (대쉬는 직업마다의 대쉬 소리 — startSeg · 모으는 기술은 내려찍을 때 — startSeg)
	end
end

-- 쓰는 중인 기술을 한 걸음 진행한다. 끝났으면 nil이 된다.
local function stepSkill()
	local sk = state.skill
	if not sk then
		return
	end
	if sk.kit then
		stepKit()
		return
	end
	sk.t += STEP * (if sk.vx ~= nil then 1 else state.haste) -- 공격 속도 버프: 동작이 그만큼 빨라진다(이동기는 그대로)
	local segDef = sk.def.segs[sk.seg]
	-- 대쉬로 가는 동안: 그 순간의 몸을 직업 색 실루엣으로 남긴다(잔상)
	if sk.vx ~= nil and sk.t < sk.move then
		local frame = segDef.from + math.min(segDef.to - segDef.from, math.floor(sk.t * segDef.fps)) + 1
		state.fx:trail(sk, STEP, state.who, segDef.clip, frame, state.body.x, state.body.y, state.dir, CLASSES.classes[state.who].tone)
	end
	-- 기술에 딸린 날아가는 그림(화염 광선 등)
	for i, shot in sk.def.shots do
		if shot.seg == sk.seg and not sk.shown[i] and sk.t >= shot.at then
			sk.shown[i] = true
			state.fx:addSprite(state.who, shot.clip, state.body.x + state.dir * shot.dx, state.body.y + shot.dy, state.dir, shot.life, shot.fps)
		end
	end
	if sk.t >= segDef.time then
		local nextSeg = sk.def.segs[sk.seg + 1]
		local go = nextSeg ~= nil and (not nextSeg.next or sk.queued)
		-- 힘 모으기(액시온): 이 구간이 끝났을 때 그 키를 누르고 있으면 모은다(동작은 끝 장에서 멈춰 있다) — 떼거나 끝까지 모이면 다음 구간이 나간다.
		--  머리 위에 모인 단계가 뜬다. 톡 누르면(누르고 있지 않으면) 예전처럼 바로 나간다
		if go and segDef.charge then
			local me = kitHero()
			local max = KitSim.chargeTime(me, sk.id)
			local levels = KitSim.chargeLevels(me)
			-- 넘치는 힘(액시온 4차): 서버가 알려 준 시간 안이면 2단계에서 모으기 시작한다 — 남은 단계만 모으면 끝까지(서버 world.luau와 같은 셈 — 2026-10-28)
			local sf = COMBAT.passive.ax_charge3
			local from = if max > 0 and sf and not state.full and (state.surgeAt or 0) > state.clock then math.min(sf.fx.surgeFrom, levels) else 0
			local need = if levels > 0 then max * (levels - from) / levels else max
			-- 만월: 모으지 않아도 끝까지 모은 것으로 나간다
			if max > 0 and state.full and (sk.level or 0) < levels then
				sk.level = levels
				state.cast:chargeUp(state.actor, sk.level)
			elseif max > 0 and sk.action ~= nil and Input.held(sk.action) and (sk.hold or 0) < need then
				sk.hold = (sk.hold or 0) + STEP
				-- 단계가 오를 때마다 고리가 오므라들고, 머리 위의 게이지가 모은 만큼 차오른다(시험 탭과 같다 — 2026-10-28: 단계만큼 뜨던 점 대신). 끝까지 모이면 살짝 흔들린다
				local a = state.actor
				a.x, a.y, a.dir = state.body.x, state.body.y, state.dir -- 모으는 동안 천천히 걷고 돌아본다(게이지 · 고리가 따라온다)
				a.chargeP = math.min(1, (sk.hold + max - need) / max)
				local level = KitSim.charge(me, sk.id, sk.hold, from)
				if level > (sk.level or 0) then
					sk.level = level
					state.cast:chargeUp(a, level, level >= levels)
					if level >= levels and levels > 0 then
						chargedSound() -- 끝까지 모였다(2026-12-05)
					end
				end
				chargeTick(true) -- 모으는 동안의 소리(2026-12-05)
				return
			end
			if from > 0 then
				-- 톡 쳤어도 2단계의 한 방(커진 몸) — 이 한 방에 썼다(서버도 지운다)
				if (sk.level or 0) < from then
					sk.level = from
					state.cast:chargeUp(state.actor, from)
				end
				state.surgeAt = 0
			end
		end
		if not (go and segDef.charge) then
			clearPips() -- 모아 친 한 방이 끝날 때까지는 모은 단계(머리 위의 점 · 커진 몸)를 둔다(2026-10-28 액시온 리마스터)
		end
		if go then
			local action = sk.action
			startSeg(sk.id, sk.seg + 1, sk.level)
			state.skill.action = action
		else
			state.skill = nil
		end
	end
end

-- ---------- 한 걸음 ----------
-- 내 자리를 서버에 알린다(바뀌었을 때만 · REPORT초마다). now = 사이를 두지 않고 바로(착지한 장 — 연달아 뛰는 사람은 땅에 한두 장만 머문다).
--  걸음 함수가 일찍 끝나는 때(대화창 · 장면)에도 부른다(2026-11-19 검토 ⑤ — 뛰어오른 채 대화가 열리면 내려선 자리를 알리지 않아, 서버가 아는 자리가 공중에 남았다)
--  기술을 쓰는 동안과 쓴 뒤 AGAIN초까지는 자리가 그대로여도 AGAIN / 2초마다 다시 알린다(2026-12-12 S736 — 제보 「영자님」의 손놀림을 다시 해 보다 찾았다):
--   몸을 옮기는 기술(무영 섬 · 순간이동)은 서버도 따로 돌려 자리를 적는다. 공중에서 쓰고 바로 내려서면 서버의 마지막 칸이 「내려섰다」는 보고보다 늦게 돌아 옛 높이로 덮어썼고,
--   화면은 자리가 바뀌지 않아 다시 알리지 않았다 → 걸을 때까지 서버가 아는 자리가 20~50도트 공중(그동안 남의 화면에 떠 있고 · 몬스터와 말 걸기가 그 자리로 셈했다)
local AGAIN = 0.8
state.reportMove = function(body, now: boolean?)
	state.reportT += STEP
	if state.skill then
		state.castAt = state.clock
	end
	-- (실제 시간으로도 0.08초 사이를 둔다 — 화면이 멈췄다가 밀린 걸음을 한꺼번에 따라잡을 때 한 장면에 여러 번 보내 서버의 빈도 제한(초당 20)을 넘지 않게)
	if now or (state.reportT >= REPORT and os.clock() - (state.reportClock or -9) >= 0.08) then
		state.reportClock = os.clock()
		state.reportT = 0
		local x, y = math.floor(body.x * 10 + 0.5) / 10, math.floor(body.y * 10 + 0.5) / 10
		local again = state.clock - (state.castAt or -9) <= AGAIN and state.clock - (state.sentAt or -9) >= AGAIN / 2
		if again or x ~= state.sentX or y ~= state.sentY or state.dir ~= state.sentDir then
			state.sentX, state.sentY, state.sentDir, state.sentAt = x, y, state.dir, state.clock
			Net.FireServer("Move", x, y, state.dir, state.sceneKey) -- 어느 맵의 자리인가(2026-10-21 — 서버는 다른 맵의 늦은 보고를 받지 않는다)
		end
	end
end

local function step()
	if state.flushNext then -- 대화창이 방금 닫혔다: 그 사이에 적힌 키를 버린다(2026-11-19 검토 ⑤)
		state.flushNext = nil
		Input.flush()
	end
	if state.bot then
		state.bot:step(STEP) -- 디버그 AI(Studio에서만): 이 걸음이 키를 읽기 전에 누른다(사람의 키와 같은 길 — debugBot.luau)
	end
	local scene = SCENES.scenes[state.sceneKey]
	local body = state.body
	state.clock += STEP
	-- 모으는 소리가 남았는데 모으기가 끝났다(기술이 끊겼다 · 쓰러졌다 · 맵을 옮겼다): 끊는다(2026-12-05)
	if state.chargeSnd ~= nil and state.clock - (state.chargeSeen or -9) > 0.1 then
		chargeTick(false)
	end
	state.blink = math.max(0, state.blink - STEP)
	state.hurtT = math.max(0, state.hurtT - STEP)
	if state.dead then
		state.deadT += STEP
		-- 쓰러지고 조금 뒤: 마을로 돌아갈지 묻는다(저절로 가지 않는다 — 단추를 누르거나, 파티원이 소생으로 일으켜 줄 때까지 비석으로 남는다)
		if state.deadT >= RULES.reviveWait and not DeathBox.shown() then
			DeathBox.show(Hud.root, function()
				Net.FireServer("Return")
			end, math.ceil(((state.me and state.me.weak) or 0) / 60), BossView.livesLeft(), -- 주간 보스의 방이면 데스 카운트(2026-10-27)
				(BossView.weekly ~= nil and BossView.weekly.state == "clear") or Tutorial.isDream(state.sceneKey)) -- 마을로 가지 않고 그 방의 처음 자리에서 일어난다(서버 onReturn — 2026-12-11 S722: 「일어나기」)
		end
	end
	if state.dead or state.busy then
		P.step(scene, body, { mx = 0, calm = true }, STEP)
		return
	end
	-- 루돌프 레이싱(2026-12-09 S686 혼자 달리기 — raceView.luau): 달리는 판이 화면을 덮은 동안 캐릭터는 그 자리에 서 있고 게임의 키는 모두 버린다(기술 · 물약 · 창 · 줍기 · 문 — 키는 달리는 판만 받는다)
	if require(script.Parent.raceView).active() then
		Input.flush()
		P.step(scene, body, { mx = 0, calm = true }, STEP)
		return
	end
	-- 퀘스트 연출(장면)이 도는 동안: 걷지 않고 스킬도 쓰지 않는다. ↑ · 스페이스 = 넘기기(스페이스를 누르고 있으면 쭉) · Esc = 건너뛰기(cineView.luau)
	if CineView.active() then
		local go = Input.take("up")
		if Input.take("jump") then
			go, state.talkHold = true, os.clock() + TALK_HOLD.first
		elseif Input.held("jump") and state.talkHold and os.clock() >= state.talkHold then
			go, state.talkHold = true, os.clock() + TALK_HOLD.next
		end
		if go then
			CineView.input("next")
		end
		P.step(scene, body, { mx = 0, calm = true }, STEP)
		state.reportMove(body, false)
		return
	end

	-- 말하는 중에는 뛰기 키(Space)로도 다음 말로 넘긴다 — 누르고 있으면 쭉 넘어간다(마지막 말에서는 그 일을 한다: 수락 · 완료)
	--  사용자 2026-10-13: "스페이스로 쭉 스킵  퀘스트 받고 … 다시 돌아와서 완료하고 스페이스꾹 누르면 다음 퀘스트 하나 받아지고 이렇게 퀘스트 루프가 자연스럽게"
	if Talk.npc then
		local skip = false
		if Input.take("jump") then
			skip, state.talkHold = true, os.clock() + TALK_HOLD.first
		elseif Input.held("jump") and state.talkHold and os.clock() >= state.talkHold then
			skip, state.talkHold = true, os.clock() + TALK_HOLD.next
		end
		if skip then
			Talk.next(Talk.npc)
		end
	else
		state.talkHold = nil
	end
	-- 대화창이 떠 있는 동안에는 걷지 않고 스킬도 쓰지 않는다 — ↑로도 넘긴다(2026-10-14: 일반 도트 게임의 대화창처럼)
	if Talk.npc then
		if Talk.inMenu() and Input.take("down") then
			Talk.menuMove(1) -- 고르는 말: ↓ = 다음 줄(2026-10-18)
		end
		if Input.take("up") then
			Talk.next(Talk.npc)
		end
		P.step(scene, body, { mx = 0, calm = true }, STEP)
		state.reportMove(body, false)
		return
	end
	-- 퀘스트를 돌려준 자리에서 그 주민이 줄 것이 또 있으면 말을 잇는다(서버가 끝냈다고 알려 온 뒤에) — 끝내고 그대로 다음 것을 받는다
	local chain = state.chain
	if chain then
		if CineView.active() or #state.cineQueue > 0 then
			chain.till = os.clock() + 3 -- 돌려준 뒤의 장면이 끝날 때까지 다음 퀘스트의 말을 기다린다
		elseif os.clock() > chain.till or state.sceneKey ~= chain.scene or math.abs(chain.npc.x - body.x) > 44 then
			state.chain = nil
		elseif not Talk.npc and state.quests and state.quests[chain.done] and state.quests[chain.done].done then
			state.chain = nil
			state.questTalk(chain.npc)
		end
	end
	-- 문 앞에서 ↑: 서버에 묻고, 허락하면 그 장면으로
	local wantUp = Input.take("up") and body.ground and not state.skill
	-- 룬이 1순위(2026-11-12 사용자 "룬 떠있을때 전리품 주워진다고 룬 바로 못하는거 문제있어 무조건 룬이 1순위로 판정들어가야해"): 룬 곁의 ↑는 간이 포탈 · 상자 · 문 · 주민보다 먼저 해방
	if wantUp and require(script.Parent.runeView).tryStart(body.x, body.y) then
		wantUp = false
	end
	-- 날개 발판(2026-12-09 S698 — 바람): 그 위에서 ↑(폰 = 상호작용 단추)를 누르면 정해진 곳까지 난다. 발판은 문 · 주민 곁에 두지 않는다(공방 maps.js)
	if wantUp and Wind.launch(scene, body) then
		wantUp = false
		Music.sfx("wind_pad")
	end
	-- 문 · 간이 포탈을 막 지나왔으면 portalCalm까지 다시 지나지 않는다(넘어오자마자 되돌아가지 않게 — 2026-11-09 · 1초는 제가 정한 것 · goScene · Warp가 세운다)
	local calm = os.clock() < (state.portalCalm or 0)
	local first = if wantUp then upNearest(body.x, body.y, calm) else nil -- 닿는 것들 가운데 가장 가까운 것의 가지(2026-12-01 — 위 upNearest)
	local hop = wantUp and not calm and first == "warp" and state.view:warpNear(body.x, body.y)
	if hop then
		-- 간이 포탈: 서버가 같은 맵의 짝 자리로 옮기고 Warp로 알린다(막 없이 바로). 옮겨지기 전에 ↑를 거듭 누른 것은 보내지 않는다(0.6초 —
		--  2026-10-21 퍼블리시한 게임의 오류 보고: 'Hop' 요청이 빈도 제한(초당 2번)을 넘어 버려졌다)
		if os.clock() - (state.hopSent or -9) >= 0.6 then
			state.hopSent = os.clock()
			Net.FireServer("Hop", hop.id)
		end
		wantUp = false
	end
	if wantUp then
		-- 보상의 방의 상자(2026-10-28): 곁에서 ↑ = 연다(서버가 받을 사람 · 거리를 본다 — 안 되면 까닭을 띄운다)
		local BoxView = require(script.Parent.boxView)
		if BoxView.near(body.x, body.y) then
			BoxView.open(function(a)
				return Net.Invoke("Week", a)
			end, function(text)
				if state.fx and state.body then
					state.fx:float(text, state.body.x, state.body.y - 34, Effects.MINT, 1.4)
				end
			end)
			return
		end
		local portal = if first == "gate" then state.view:portalNear(body.x, body.y) else nil -- (더 가까운 자리 · 주민이 있으면 문은 잡지 않는다 — 2026-12-01)
		if portal and calm and not portal.dungeon and not portal.weekly then
			portal = nil -- (막 지나온 문 — 위 portalCalm)
		end
		if portal and portal.dungeon then
			-- 던전의 문(2026-10-21 — 수정 거울숲): 맵을 옮기지 않고 던전 창을 연다(문에서 멀어지면 닫힌다 — 아래 state.ui.npc). 오늘 끝냈는가는 서버에 묻는다
			state.ui.npc, state.ui.scene = { x = portal.x, y = portal.y }, state.sceneKey
			Windows.open("dungeon", portal.dungeon)
			task.spawn(function()
				local wc = Windows.context()
				if wc and wc.riftDo then
					wc.riftDo("view")
				end
			end)
			Music.sfx("secret4")
			return
		end
		if portal and portal.weekly then
			-- 보스의 문(2026-10-24 — 주간 보스): 맵을 옮기지 않고 보스 창을 연다(문에서 멀어지면 닫힌다). 이번 주에 격파했는가는 서버에 묻는다
			state.ui.npc, state.ui.scene = { x = portal.x, y = portal.y }, state.sceneKey
			Windows.open("weekly", portal.weekly)
			task.spawn(function()
				local wc = Windows.context()
				if wc and wc.weekDo then
					wc.weekDo("view")
				end
			end)
			Music.sfx("secret4")
			return
		end
		if portal and Tutorial.isDream(state.sceneKey) and state.me and state.me.tut and not Tutorial.canExit(state.me.tut) then
			-- (2026-11-19 새 플레이어 조사: 샛별 · 수련 인형을 지나쳐 오른쪽 끝의 문에서 ↑를 누르면 서버가 받아 주지 않아 화면이 까맣게 닫혔다 열리기만 했다 — 까닭이 없었다)
			Guide.toast("꿈의 미션을 모두 마치면 문이 열린다", "bad")
			return
		end
		if portal and BoxView.active() then
			-- 보상의 방(2026-12-03 사용자 "보스전 보상 안 받고 나가면 경고 띄워"): 상자를 열지 않았거나 내 보상이 바닥에 남았으면 첫 ↑는 경고만 —
			--  같은 문에서 3초 안에 한 번 더 누르면 나간다(폰에서도 같은 단추 하나로 · 창을 따로 띄우지 않는다: 제가 정한 것).
			--  나가면 내 몫(달가루 · 달돈 · 소비 아이템)은 서버가 그 자리에서 가방에 넣는다(World.boxLeave — 같은 날 뒤에 고침). 잃는 것은
			--  방에 다른 받을 사람이 남아 있을 때의 장비뿐 → 그때만 boxLeaveMates · 아니면 「가방으로 바로 들어간다」는 안내
			local WW = require(lune.sim.weekly).DATA.words
			local mates = BoxView.mates(state.myId, state.others and state.others.list)
			local why = nil
			if not BoxView.opened() then
				why = if mates then WW.boxLeaveMates else WW.boxLeaveShut
			elseif state.fx and state.fx:dropsLeft(state.myId) > 0 then
				why = if mates and state.fx:dropsLeft(state.myId, "gear") > 0 then WW.boxLeaveMates else WW.boxLeaveLoot
			end
			if why and not (state.boxLeaveAsk and os.clock() - state.boxLeaveAsk < 3) then
				state.boxLeaveAsk = os.clock()
				Guide.toast(why, "bad")
				return
			end
			state.boxLeaveAsk = nil
		end
		if portal then
			-- 서버에 묻는 것과 막을 치는 것을 같이 시작한다(막이 다 덮일 즈음 대답이 와 있다). 서버가 받아 주지 않으면 그 자리에서 막만 다시 걷힌다
			state.reportMove(body, true) -- (지금 자리를 먼저 — 걷다가 누르면 서버가 옛 자리로 셈해 막만 쳤다 걷혔다: 2026-12-03 점검)
			local from = state.sceneKey
			local reply, answered = nil, false
			task.spawn(function()
				local ok, result = pcall(Net.Invoke, "Travel", portal.to)
				reply, answered = if ok then result else nil, true
			end)
			goScene(function()
				local t0 = os.clock()
				while not answered and os.clock() - t0 < 10 do
					task.wait()
				end
				-- 서버가 받지 않았는데 나는 아직 그 문 앞이다: 자리를 다시 알리고 한 번 더 묻는다(2026-12-12 S732 — 디스코드 🐛버그・제보 「업뎃내용」(12-04) "아딕도 가끔 화면만 깜빡거려요":
				--  인터넷이 잠깐 끊겼다 이어지면 밀린 자리 보고가 한꺼번에 닿아 빈도 제한(초당 20)에 버려진다 → 서버는 옛 자리로 셈해 거절하고 막만 쳤다 걷혔다.
				--  화면은 보낸 줄 알고 같은 자리를 다시 보내지 않으므로 sentX를 지우고 보낸다)
				if answered and not reply and state.sceneKey == from and state.body and state.view and state.view:portalNear(state.body.x, state.body.y) == portal then
					state.sentX = nil
					state.reportMove(state.body, true)
					task.wait(0.25) -- (버려지던 빈도의 통이 다시 차게)
					local ok, result = pcall(Net.Invoke, "Travel", portal.to)
					reply = if ok then result else nil
					if not reply then
						warn(("[lune] 문이 열리지 않았다 %s → %s"):format(tostring(from), tostring(portal.to))) -- (오류 보고에 남긴다 — 어느 문인지)
					end
				end
				return if reply and state.sceneKey == from then reply else nil
			end)
			return
		end
		-- 룬(2026-11-07 — runeView.luau): 곁에 서서 ↑ = 해방(화살표 판)
		if require(script.Parent.runeView).tryStart(body.x, body.y) then
			return
		end
		-- 경관의 자리(성의 테라스 가운데)에서 ↑: 경관을 다시 본다(2026-10-16 밤)
		if scene.vista and scene.vista.x and math.abs(body.x - scene.vista.x) <= 40 and not VistaView.showing() then
			VistaView.show(scene.vista)
			return
		end
		-- 퀘스트의 자리 앞이면(샘 · 깃발): 서버에 알린다 — 숫자가 오르면 그 자리의 표시가 사라진다
		local spot = if first == "npc" then nil else nearSpot(body.x, body.y) -- (주민이 더 가까우면 그 주민에게 — 2026-12-01)
		if spot and spot.story then
			-- 숨은 이야기: 서버가 그 앞인지 보고 적어 둔다 → 대화창에 글을 띄운다(2026-10-16)
			local st = Bond.story(spot.story)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Bond", "read", spot.story)
				if ok and res and res.ok and st then
					state.setBond(res.view)
					Talk.start({ id = "__story", name = st.name, x = st.x, y = st.y }, st.text, Bond.DATA.tome.words.part.story)
					if res.note and res.note.first and state.fx then
						Music.sfx("secret4")
						state.fx:float(Format.fill(Bond.DATA.tome.words.read, { name = st.name }), st.x, st.y - 40, Effects.MINT, 1.6)
					end
				end
			end)
			return
		elseif spot then
			state.reportMove(body, true) -- 지금 자리를 먼저 알린다(2026-12-03 점검: 걷다가 누르면 서버는 0.1초 전의 자리로 셈해 소리 · 글은 나는데 「그 자리 앞이 아니다」가 떴다)
			Net.FireServer("Quest", "use", spot.quest)
			Music.sfx("secret4") -- 살펴보기(샘에서 물 뜨기 · 깃발 꺼내기 …)
			if state.fx then
				state.fx:float(spot.act, spot.x, spot.y - 34, Effects.MINT, 1.2)
			end
			return
		end
		-- 닫힌 던전의 문 앞(그 퀘스트를 끝내기 전 — 2026-10-21): 「수정 문이 굳게 닫혀 있다」와 누구에게 들으면 되는지
		for _, p in if first == "npc" then {} else scene.portals do -- (닫힌 문의 알림보다 닿는 주민이 먼저 — 2026-12-01: 그 전에는 닫힌 던전 · 보스의 문 40점 안의 주민에게 말을 걸 수 없었다)
			if p.weekly and math.abs(p.x - body.x) <= 40 and math.abs(p.y - body.y) <= 40 and not Quests.portalOpen(state.quests, p) then
				-- 공개하지 않는 보스의 문(2026-11-19 사용자: "용암거인 이후로 개발한 수문,종지기, 묵은용, 첫용 등은 공개되어서는 안되고" — 보스의 dev): 관리자가 아니면 아무 말도 띄우지 않는다(문이 있다는 것도 알리지 않는다)
				local wb = require(lune.sim.weekly).boss(p.weekly)
				if wb and wb.dev and not (state.me and state.me.admin ~= nil) then
					return
				end
				-- 닫힌 보스의 문(그 보스 퀘스트를 끝내기 전 — 2026-10-24)
				if state.fx then
					local WW = require(lune.sim.weekly).DATA.words
					state.fx:float(WW.closed, p.x, p.y - 70, Effects.MINT, 1.6)
					state.fx:float(WW.closedHint, p.x, p.y - 56, Effects.MINT, 2.2)
				end
				return
			end
			if p.dungeon and math.abs(p.x - body.x) <= 40 and math.abs(p.y - body.y) <= 40 and not Quests.portalOpen(state.quests, p) then
				if state.fx then
					local DW = require(lune.sim.rift).DUNGEON.words
					local cap = nil
					for _, t in require(lune.sim.rift).DUNGEON.tiers do
						if t.id == p.dungeon then
							cap = t.lvMax
						end
					end
					state.fx:float(DW.closed, p.x, p.y - 70, Effects.MINT, 1.6)
					-- 그 던전의 레벨을 넘었으면 「!!」 퀘스트를 찾으라 하지 않고 「Lv.n까지 들어갈 수 있다」(퀘스트는 더 뜨지 않는다 — sim/quests Q.dungeonCap · 2026-12-03 점검)
					local over = cap ~= nil and state.me ~= nil and state.me.level > cap
					state.fx:float(if over then Format.fill(DW.high, { b = cap }) else DW.closedHint, p.x, p.y - 56, Effects.MINT, 2.2)
				end
				return
			end
		end
		-- 주민 앞이면: 해 주는 일(상점 · 강화 · 창고)이 있으면 그 창을 열고, 없으면 말을 건다(한 번 더 누르면 다음 말)
		local npc = state.view:npcNear(body.x, body.y)
		if npc then
			local at = Quests.atNpc(state.quests, if state.me then state.me.level else 1, npc.id, scene.region, scene.also)
			if Talk.with(npc) then
				Talk.next(npc) -- 말하는 중이면 다음 말로
			elseif npc.fire then
				-- 마을의 축포 상자(2026-11-10 — ambient.luau · 공방 design/ambient.js의 launch): ↑ = 불꽃 쏘기 → 서버가 같은 맵 모두에게. 한 사람 gap초에 한 번(이르면 「채우는 중」)
				local L = SCENES.ambLaunch
				local shot = state.fireRoom -- (2026-12-12 S735: 바로 앞에 다른 사람이 쏘았다 — 서버가 맵마다 roomGap초에 한 번만 받는다. 전에는 아무 일도 없고 gap초를 기다려야 했다)
				if (state.fireAt and os.clock() - state.fireAt < L.gap) or (shot and shot.key == state.sceneKey and os.clock() - shot.at < L.roomGap) then
					if state.fx then
						state.fx:float(L.wait, npc.x, npc.y - 30, Effects.MINT, 1.2)
					end
				else
					state.fireAt = os.clock()
					Net.FireServer("Firework")
				end
			elseif state.questTalk(npc) then
				-- 퀘스트의 말을 시작했다(돌려줄 것부터, 없으면 받을 것 하나)
			elseif state.sailTalk(npc) then
				-- 선장: 배에 오를까 묻는다(2026-10-16)
			elseif state.coachTalk(npc) then
				-- 역마차 마부: 갈 정류장을 고르고 「가겠나?」(2026-10-26)
			elseif state.eventTalk(npc) then
				-- 기간 이벤트의 주민(할로윈의 호박 마녀): 바꿀 선물을 고르고 「바꿀까?」(2026-10-29)
			elseif state.openNpc and state.openNpc(npc) then
				-- 상점 · 강화 · 창고가 열렸다
			elseif #at.wait > 0 then
				local def = Quests.def(at.wait[1])
				Talk.start(npc, def.wait, def.name)
			else
				Talk.next(npc)
			end
		end
	end
	-- 일을 봐 주던 주민에게서 멀어지면 그 창이 닫힌다
	if state.ui.npc and (state.sceneKey ~= state.ui.scene or math.abs(state.ui.npc.x - body.x) > 60 or math.abs(state.ui.npc.y - body.y) > 40) then -- 서버의 nearNpc(가로 64 · 세로 40)보다 조금 안쪽에서 닫는다(2026-10-18 검토: 창은 열려 있는데 서버가 「앞이 아니다」라고 했다)
		state.ui.npc = nil
		Windows.close("shop")
		Windows.close("forge")
		Windows.close("daily")
		Windows.close("rift") -- 토벌 창도(2026-10-18 검토: 「입장」 뒤 토벌의 방 안에서도 열려 있었다)
		Windows.close("dungeon") -- 던전 창도(2026-10-21 — 문에서 멀어지면 · 들어가면)
		Windows.close("weekly") -- 보스 창도(2026-10-24)
		Windows.close("coinshop") -- 숯돌의 화로 · 명예의 전당의 순위판도(2026-11-19 검토 ③ — 걸어 나가거나 문을 지나도 창이 남았다)
		Windows.close("hall")
	end
	-- 말하던 주민에게서 멀어지면 대화가 닫힌다
	if Talk.npc and math.abs(Talk.npc.x - body.x) > 44 then
		Talk.close()
	end

	-- 살라맨더의 미리 누르기(2026-12-02 사용자 "살라 사용감이 안좋은 부분들이 있어 캔슬이 깔끔하게 안된다거나 점프후 공격이 매끄럽지못허거나 땅에 발을 붙여야만 쓸수있거나"):
	--  그 전: 쓰는 중인 기술의 타가 다 나가기 전(잇기가 되기 전)에 누른 키는 그냥 버려져 — 때를 맞춰 다시 눌러야 했다.
	--  이제: 막힌 키를 기억해 두었다가(BUF초) 쓸 수 있게 되는 첫 장에 나간다.
	--  (공중의 땅 기술: 처음에는 빠르게 내려와 땅에 닿는 장에 냈다 → 같은 날 사용자 "그냥 공중에서 써지게하면되는거아니야? 왜 떨어뜨려서 실행되게하는거야?" —
	--   이제 공중에서 그대로 쓴다: 화염 강타 · 화산권은 발밑의 땅을 친다(g.floorY) · 파공권 · 천붕권은 맵 전체라 자리와 상관없다 — kits/salamander.luau)
	local BUF = 0.35
	local function pressSkill(id: string, action: string?)
		state.lastTry = nil
		trySkill(id, action)
		if state.who == "salamander" and state.lastTry == "busy" then
			state.skillBuf = { id = id, action = action, t = state.clock + BUF }
		end
		state.lastTry = nil
	end
	local buf = state.skillBuf
	if buf then
		state.skillBuf = nil
		if state.who == "salamander" and not state.dead and state.clock <= buf.t then
			state.lastTry = nil
			trySkill(buf.id, buf.action)
			if state.lastTry == "busy" then
				state.skillBuf = buf -- 아직 잇지 못한다: 남은 시간 동안 다시
			end
			state.lastTry = nil
		end
	end
	for id, def in COMBAT.skills do
		if def.who == state.who and Input.take("skill:" .. id) then
			pressSkill(id)
		end
	end
	-- 퀵슬롯: 그 칸의 키를 누르면 칸에 놓인 것(물약 · 스킬)을 쓴다. 스마트폰의 칸 단추("tslot:")도 같은 길 — 놓인 것만 따로다(state.touchSlots)
	for i = 1, Quick.N do
		for _, from in { { "slot:", state.slots }, { "tslot:", state.touchSlots } } do
			if Input.take(from[1] .. i) then
				local what = from[2][i]
				local goods = what and Quick.item(what) and Items.goods(what)
				if goods and goods.kind == "bmRename" then
					Windows.open("cash", "rename", true) -- 이름 바꾸기 주문서: 새 이름을 적는 칸(이름이 바뀔 때 서버가 주문서를 쓴다)
				elseif goods and (goods.kind == "bmDyePoint" or goods.kind == "bmDyeRobe") then
					Windows.open("cash", if goods.kind == "bmDyePoint" then "dye:point" else "dye:robe", true) -- 염색약: 색을 고르는 창(바꿀 때 서버가 염색약을 쓴다 — 2026-10-22)
				elseif goods and goods.kind == "bmPick" then
					Windows.open("cash", "pick:" .. tostring(goods.box), true) -- 선택 상자: 고르는 창(고르면 서버가 선택 상자를 쓴다 — 2026-11-10)
				elseif what and Quick.item(what) then
					state.sendPotion(what) -- 소비 아이템: 그 칸에 놓인 바로 그 아이템을 쓴다
				elseif what and Quick.ride(what) == "pet" then
					state.togglePet(what) -- 펫: 꺼낸다 · 넣는다(2026-10-21 — 가방의 캐시 탭에서 퀵슬롯에)
				elseif what and Quick.ride(what) == "mount" then
					state.toggleRide(what) -- 탈것: 탄다 · 내린다
				elseif what and Quick.act(what) then
					-- 점프 · 상호작용(폰의 칸 단추 — touch.luau가 바로 뛰기 · 상호작용을 누른다 · 2026-10-21): 여기서는 할 일이 없다
				elseif what and state.Seq.of(what) then
					state.runSeq(what) -- 시퀀스(2026-10-30): 넣어 둔 것을 앞 칸부터 차례대로(아래 「시퀀스를 쓰는 중」)
				elseif what then
					pressSkill(what, from[1] .. i) -- 그 칸의 키(힘을 모을 때 누르고 있는지 본다)
				end
			end
		end
	end
	-- 시퀀스를 쓰는 중(2026-10-30 — sim/sequence.luau · 메이플): 앞 칸부터 하나씩 그 스킬의 키를 누른 것처럼 — 걸렸으면 ok초(0.12) · 안 걸렸으면(대기 중 · 못 쓰는 것) fail초(0.03) 뒤 다음.
	--  버프 아이템(쿠폰)은 가방에 있고 그 효과가 아직 걸려 있지 않을 때만 쓴다(덮어쓰지 않는다 — 메이플) · item초 뒤 다음. 쓰러지면 멈춘다(메이플)
	local sr = state.seqRun
	if sr and state.dead then
		state.seqRun = nil
	elseif sr and state.clock >= sr.t then
		local SD = state.Seq.DATA
		local id = sr.list[sr.i]
		local wait = SD.fail
		if id and state.Seq.ITEM[id] then
			local goods = Items.goods(id)
			local left = if goods and goods.kind == "bmExp" then (state.expLeft or 0) - (state.now - (state.expAt or state.now))
				elseif goods and goods.kind == "bmDrop" then (state.dropLeft or 0) - (state.now - (state.dropAt or state.now))
				else 0
			if goods and left <= 0 and Bag.countIn(state.bag, id) > 0 then
				state.sendPotion(id)
				wait = SD.itemGap
			end
		elseif id then
			-- (2026-11-25 mooni's two faces: the face of the current mode goes out - an entry this mode cannot cast as a buff (its Blade face is an attack) is skipped, never swung)
			local kh = kitHero()
			local use = state.Seq.useNow(kh, state.Seq.base(id), KitSim.grace(kh))
			if use then
				local before = state.cds[use]
				trySkill(state.Seq.base(id))
				if state.cds[use] ~= before then
					wait = SD.ok
				end
			end
		end
		sr.i += 1
		sr.t = state.clock + wait
		if sr.i > #sr.list then
			state.seqRun = nil
		end
	end
	if Input.take("potion") then
		state.sendPotion(nil)
	end
	-- 탈것 타기 · 내리기(N — 제가 정한 키 · 2026-10-20): 고른 탈것으로(없으면 알린다 — 상점에서 산다)
	if Input.take("ride") and not state.dead then
		state.toggleRide(nil)
	end
	-- 창을 여는 키(아직 열리지 않은 창은 Windows가 열어 주지 않는다 — 누른 키는 여기서 받아 버린다)
	for _, w in Windows.all() do
		if Input.take("win:" .. w.id) then
			state.openWin(w.id)
		end
	end
	-- 줍기: 누르고 있으면 가까운 것부터 차례로
	state.pickT -= STEP
	if Input.held("pickup") and state.pickT <= 0 then
		local id = state.fx:dropNear(body.x, body.y, RULES.pickup, state.myId, state.bag)
		if id then
			Net.FireServer("Pickup", id)
			state.pickT = 0.15
		elseif not (Touch.on and actKind(body.x, body.y) ~= "snow") and require(script.Parent.snowFight).scoop(state, Net, state.clock) then -- (폰: 단추를 누른 채 떨어진 것을 다 주운 뒤에도 퀘스트의 자리 · 주민 곁이면 뭉치지 않는다 — 2026-12-03)
			state.pickT = 0.1 -- 마을 눈싸움(2026-11-28): 떨어진 것이 없으면 눈을 뭉친다(겨울 이벤트 동안의 마을 · 누르고 있으면 차례로)
		end
	end

	local mx = Input.axis()
	local sk = state.skill
	local input
	if sk and sk.kit then
		-- 2~4차의 스킬 중(시험 탭과 같은 법): 걸으며 쓰는 구간은 그 빠르기로 걷고(돌아볼 수 있는 구간은 돌아본다), 밀고 나가는 것(g.move)은 그 빠르기로,
		--  뛰다가 쓴 것은 땅에 닿을 때까지 뛰던 기세를 잇고, float 구간은 떨어지지 않는다
		local s = sk.s
		body.climb = nil -- 기술을 쓰면 사다리를 놓는다(2026-10-18 검토 — 걸으며 쓰는 기술은 사다리에 붙은 채였다)
		if mx ~= 0 and s.turn then
			state.dir = mx
		end
		if sk.air and body.ground then
			sk.air = false
		end
		local vx: number? = nil
		local pushed = sk.imp ~= nil -- 기술이 몸을 밀고 나간다(아래 cast — 2026-12-13 S741)
		if sk.imp then
			local use = math.min(STEP * state.haste, sk.imp.t) -- 공격 속도를 탄다: 더 빨리 가고 그만큼 일찍 끝난다(거리는 같다)
			vx = sk.imp.v * use / STEP
			sk.imp.t -= use
			if sk.imp.t <= 1e-9 then
				sk.imp = nil
			end
		elseif s.still then
			vx = 0 -- still 구간: 걷기 · 뛰던 기세로 옆으로 가지 않는다(움직임은 기술의 순간이동만 — 리븐 무영 섬 · 2026-10-31 사용자 "점프하고 쓰면 훨씬 멀리간다던지")
		elseif sk.air and not s.walk then
			vx = sk.avx
		end
		if vx ~= nil then
			input = { mx = 0, vx = vx, float = s.float == true, down = false }
		elseif s.free then
			-- 자유 구간(몰아치기 — 2026-10-25 사용자 "몰아치기 는 범위늘리고 키다운하는동안 점프 대쉬 할수있게해 이속도 원래이속으로 다닐수있고"): 누르고 있는 동안 제 빠르기로 걷고 · 뛰고(2단 점프까지) · 대쉬한다(대쉬는 trySkill이 sk.imp로 얹는다 — 위)
			input = { mx = mx, jump = Input.take("jump"), down = Input.held("down") }
		elseif (s.walk or 0) > 0 then
			input = { mx = mx, speed = s.walk, float = s.float == true, down = false }
		else
			input = { mx = 0, vx = 0, float = s.float == true, down = false }
		end
		input.cast = not pushed -- 제자리에서 쓰는 기술: 날개 발판으로 날던 길을 잇는다(sim/wind.luau)
		Input.take("jump")
	elseif sk then
		-- 기술 중: 걷지 않는다(걸으며 쓰는 기술은 느리게 걷는다). 이동기(대쉬)는 보는 쪽으로 밀고 나가며 떨어지지 않는다
		body.climb = nil -- 기술을 쓰면 사다리를 놓는다(2026-10-18 검토)
		local moving = sk.vx ~= nil and sk.t < sk.move
		local walk = sk.def.segs[sk.seg].walk or 0
		if mx ~= 0 and sk.def.segs[sk.seg].turn then
			state.dir = mx -- 돌아볼 수 있는 구간(액시온의 힘 모으기 — 2026-10-28 사용자 "차징중에 느리게 이동 및 방향전환이 가능해야하고")
		end
		if sk.air and body.ground then
			sk.air = false
		end
		if moving then
			input = { mx = 0, vx = sk.vx, float = true, down = false }
		elseif walk > 0 then
			input = { mx = mx, speed = walk, down = false }
		elseif sk.air then
			input = { mx = 0, vx = sk.avx, down = false } -- (살라맨더 — 위 startSeg)
		else
			input = { mx = 0, vx = 0, down = false }
		end
		input.cast = not moving
		Input.take("jump")
	else
		if mx ~= 0 then
			state.dir = mx
		end
		input = { mx = mx, jump = Input.take("jump"), down = Input.held("down"), up = Input.held("up") or Input.held("climb"), hold = Input.held("jump") } -- up = 사다리를 오른다(2026-10-16 밤 · climb = 폰의 조이스틱을 위로 — 2026-10-17) · hold = 튀는 구름을 더 높이(2026-12-09 S698)
		-- 탄 동안은 더 빨리(2026-10-21 사용자 "속도도 더 빨라야함" — ride.generated의 mountSpeed · 사다리 위에서는 탈것을 감추고 제 빠르기)
		--  탈것에 speed가 있으면 그것(쿠폰 탈것 「떠도는 책」 = 1 — 사용자 "이동속도는 유료보다 느리게 그냥 플레이어 이동속도로")
		if state.ride and state.ride:riding() and body.climb == nil then
			local m = RideView.MOUNT[state.ride.rideId]
			input.speed = (m and m.speed) or RIDE_DATA.mountSpeed or 1
			-- 탄 채 대쉬(2026-11-03 — state.rideDashTry): 보는 쪽으로 내달린다 · 그동안 떨어지지 않는다(직업 대쉬와 같다)
			local rd = state.rideDash
			if rd then
				local use = math.min(STEP, rd.t)
				input = { mx = 0, vx = rd.v * use / STEP, float = true, down = false }
				rd.t -= use
				if rd.t <= 1e-9 then
					state.rideDash = nil
				end
			end
		else
			state.rideDash = nil -- (내렸다 · 사다리)
		end
		if input.jump and input.down and body.ground and P.onPlatform(scene, body) then
			TutView.dropped = true -- 튜토리얼: 얇은 발판을 내려왔다(↓ + 뛰기)
		end
	end
	if state.push then
		-- 보스의 포효에 밀려나는 중(기술을 쓰는 중이 아니면)
		if not state.skill then
			input = { mx = 0, vx = state.push.v, down = false }
		end
		state.push.t -= STEP
		if state.push.t <= 0 then
			state.push = nil
		end
	end
	if state.chillTill and input.vx == nil then
		if os.clock() < state.chillTill then
			input.speed = (input.speed or 1) * CHILL_WALK -- 얼어붙음: 걸음이 느려진다(얼어붙은 검은 발톱의 서리 숨 — frostView · 2026-12-03)
		else
			state.chillTill = nil
		end
	end
	if input.hold == nil then
		input.hold = Input.held("jump") -- 기술을 쓰는 동안에도 뛰기를 누르고 있으면 구름에서 높이 튄다(2026-12-13 S741)
	end
	local airWas = body.air or 0
	-- 뛰고 내려서는 소리(2026-11-24 — Music.moveSound): 이 걸음의 앞뒤를 견준다
	local moveWas = { ground = body.ground == true, y = body.y, air = airWas }
	local jumpAsk = input.jump == true
	local dropAsk = jumpAsk and input.down == true and body.ground == true and P.onPlatform(scene, body) == true
	P.step(scene, body, input, STEP)
	local bounced = false -- 이 걸음에 구름을 밟고 튀었다
	-- 바람의 소리 · 자국(2026-12-09 S698): 튀는 구름에서 튕겼다 · 날개 발판에서 날았다 · 바람 기둥에 올라탔다(바뀐 것을 본다 — wind.luau의 셈)
	do
		local seen = state.windSeen or {}
		state.windSeen = seen
		if (body.bounced or 0) ~= (seen.bounce or 0) then
			seen.bounce, bounced = body.bounced, true
			Music.sfx("wind_bounce")
			require(script.Parent.windView).puff(body.x, body.y)
		end
		if (body.launched or 0) ~= (seen.launch or 0) then
			seen.launch = body.launched
			require(script.Parent.windView).puff(body.x, body.y)
		end
		if body.lift and not seen.lift then
			Music.sfx("wind_lift")
		end
		seen.lift = body.lift
		if body.through and not seen.through then
			Music.sfx("act_downjump") -- 튀는 구름을 지나 내려간다(↓ + 뛰기 — 발판의 하단 점프와 같은 소리 · 2026-12-13 S741)
		end
		seen.through = body.through
	end
	do
		local key, takeoff = Music.moveSound(moveWas, { ground = body.ground == true, y = body.y, air = body.air or 0 }, jumpAsk, dropAsk, state.takeoffY)
		state.takeoffY = takeoff
		if key and body.climb == nil then
			Music.sfx(key)
		end
	end
	if state.held then -- 용암 거인에게 잡혔다(2026-11-04 — lavaView의 hold): 쥔 주먹의 자리에 묶인다(놓이거나 시간이 다 되면 풀린다)
		--  2026-11-10 사용자 "노말 붙잡는 패턴에서 붙잡히고나서 평타기 빼고 다른스킬이 안나가": 전에는 쓰던 기술을 매 장 끊어 2~4차 스킬이 나가지 못했다(평타만 — 누르는 순간 서버가 친다).
		--   이제 묶인 자리에서 모든 스킬을 쓴다(오른팔을 쳐서 스스로 빠져나오는 데도 보탠다 — 서버는 잡힌 동안에도 스킬을 받는다 · 몸은 주먹의 자리 그대로)
		if os.clock() < state.held.till then
			body.x, body.y, body.vx, body.vy = state.held.x, state.held.y, 0, 0
		else
			state.held = nil
		end
	end
	-- 막힌 칸 안에 끼었으면 바로 가장 가까운 빈 자리로 꺼낸다(위가 먼저 — sim/physics.luau의 freeSpot). 사다리를 탄 동안은 보지 않는다
	--  사용자 2026-10-21(폰): "대쉬하다가 맵을뚫고 낑기는 현상" — 끼면 걷기 · 뛰기 · 대쉬가 다 막혔다
	if body.climb == nil and P.unstick(scene, body) then
		state.reportT = REPORT -- 꺼낸 자리를 바로 알린다
	end
	if (body.air or 0) > airWas and state.fx then
		state.fx:hop(body.x, body.y) -- 2단 점프: 공중에서 발을 구른 자리에 점이 흩어진다
	end
	stepSkill()

	local clip = if state.skill then "skill" else P.clipOf(body, mx)
	if clip ~= state.clip then
		state.clip, state.clipT = clip, 0
	elseif clip ~= "climb" or input.up or input.down then
		state.clipT += STEP -- 사다리 위에서 멈춰 있으면 오르기 동작도 그 장에서 멈춘다
	end

	-- 내 자리를 서버에 알린다(바뀌었을 때만 — state.reportMove) · 착지한 그 장에는 사이를 두지 않고 바로(서버의 공중 검사 World.hoverStep이 「땅을 디딘 보고」를 본다 — 2026-11-19 검토 ⑤)
	local landed = body.ground == true and state.wasGround == false
	state.wasGround = body.ground == true
	--  튀는 구름은 밟는 그 걸음에 다시 뜨므로 「땅에 섰다」가 되지 않는다 — 밟은 자리를 바로 알린다(2026-12-13 S741: 전에는 8초 넘게 튀면 서버가 「공중에 떠 있다」로 읽어 몸을 끌어내릴 수 있었다)
	state.reportMove(body, landed or bounced)
end

local paintBuffs: () -> () -- 버프 자리를 그린다(아래에서 짓는다)
-- 안 읽은 공지가 있는가(2026-11-14 — 메뉴 → 「공지」 · ui/noticeWindow.luau): 「메뉴」 · 「전체」 · 묶음 판의 「공지」 칸에 노란 점
local function noticeUnread(): boolean
	return require(script.Parent.ui.noticeWindow).unread(ViewOpts.notice)
end
-- 폰의 「메뉴」 단추의 점(2026-10-18): 받을 출석 · 업적 · 모험의 서(state.moreMark)에 더해 — 폰에서는 가방 · 경매 단추가 「메뉴」 안에 있어 그 점(가방이 가득 참 · 팔림)도 여기에 모은다
local function phoneMark()
	Touch.markMenu(state.moreMark == true or Hud.marks.bag == true or Hud.marks.auction == true)
	-- 바로가기 판의 점(2026-11-13): 판에 있는 칸은 그 칸에 · 판에 없는 것(능력치 · 경매 · 출석 · 업적 · 모험의 서)은 「전체」에
	local TouchBar = require(script.Parent.touchBar)
	TouchBar.mark("bag", Hud.marks.bag == true)
	TouchBar.mark("skill", Hud.marks.skill == true)
	TouchBar.mark("@all", state.moreMark == true or Hud.marks.stat == true or Hud.marks.auction == true)
end
Hud.onMark = phoneMark -- (가방이 가득 · 찍을 점수 · 팔림이 바뀔 때마다 — 2026-11-13)
Hud.onOpenSet = function(set)
	require(script.Parent.touchBar).setOpen(set)
end

-- ---------- 퀘스트 연출(장면 — 2026-10-15) ----------
--  사용자: "현재 메인 퀘스트 라인 너무스토리 몰입이 안됩니다 … 몰입되는 중간에 연출이 있는것도아니고 다른게임들 어떻게 스토리 진행하는지 좀 파악하고 만들어야합니다."
--  때(공방 js/lune/design/cine.js): 퀘스트를 받은 뒤(accept — 장의 첫 퀘스트면 장의 이름) · 할 일을 다 한 순간(goal) · 돌려준 뒤(complete) · 그 퀘스트를 하는 중에 맵에 들어섰을 때(enter) · 받기 전에 그 맵에 들어섰을 때(before)
--  한 캐릭터에 한 번만(서버가 캐릭터에 적는다 — me.cine). 줄을 서서 하나씩 튼다(막이 덮였거나 · 쓰러졌거나 · 주민과 말하는 중에는 기다린다)
state.cineQueue = {}
state.cineSeen = {}
local function cineSeen()
	local seen = table.clone(state.cineSeen)
	if state.me and state.me.cine then
		for _, id in state.me.cine do
			seen[id] = true
		end
	end
	for _, c in state.cineQueue do
		seen[c.id] = true
	end
	return seen
end
local function queueCine(list)
	for _, c in list do
		table.insert(state.cineQueue, c)
	end
end
local function cineWorld()
	return {
		hero = function()
			return { x = state.body.x, y = state.body.y, dir = state.dir }
		end,
		npc = function(id: string)
			if not state.view then
				return nil
			end
			for _, npc in state.view.npcs do
				if npc.def.id == id then
					return { x = npc.def.x, y = npc.def.y, dir = npc.def.dir, name = npc.def.name }
				end
			end
			return nil
		end,
		npcName = function(id: string)
			local a = CineView.npcArt(id)
			return a and a.name
		end,
		boss = function()
			if not state.mobs then
				return nil
			end
			for _, m in state.mobs.mobs do
				if m.def.story and m.state ~= "dead" then
					return { x = m.x, y = m.info.y } -- 높이는 info에(2026-10-18 검토: m.y는 없어 nil이었다)
				end
			end
			return nil
		end,
		cls = state.who,
		heroName = state.myName,
	}
end
-- 줄의 맨 앞 장면을 튼다(틀 수 있을 때)
-- 「메뉴」 판(PC · 폰) · 폰의 단추 배치를 닫는다: 장면 · 대화가 시작될 때(2026-10-18 검토: 그 판들이 대화창 · 장면 위에 떠서 누를 수 있었고,
--  폰에서는 판을 닫는 「메뉴」 단추가 숨어 고를 수밖에 없었다)
local function closeMenus()
	if state.closeMore then
		state.closeMore()
	end
	if state.closeTouchMenu then
		state.closeTouchMenu()
	end
	if Touch.arranging then
		Touch.arrange(false)
	end
	do -- 「화면 배치」 중이면 저장하고 끝낸다(2026-11-19 검토 ③ — 민트 덮개와 위의 띠가 대화창 · 장면 위에 남아 건너뛰기 단추를 가렸다)
		local Arrange = require(script.Parent.ui.arrange)
		if Arrange.active then
			Arrange.close(true)
		end
	end
end

local function playCine()
	if CineView.active() or #state.cineQueue == 0 or state.busy or state.dead or Curtain.covered() or not state.view then
		return
	end
	if Talk.npc and Talk.npc ~= Talk.CINE then
		return
	end
	local def = table.remove(state.cineQueue, 1)
	if state.cineSeen[def.id] or (state.me and state.me.cine and table.find(state.me.cine, def.id)) then
		return
	end
	-- 기술을 쓰는 중이면 그 기술을 멈춘다(2026-10-18 검토: 마지막 한 마리를 잡은 「목표 달성」 장면이 기술 도중에 오면 캐릭터가 휘두르는 자세로 굳었고, 장면 뒤에 남은 동작 · 대쉬가 나갔다)
	state.skill, state.push = nil, nil
	clearPips()
	Net.FireServer("Cine", "on", def.id) -- 그동안 맞지 않는다(어느 장면인지 알린다 — 서버는 아직 안 본 장면만 받는다)
	closeMenus()
	for _ = 1, 20 do -- 열린 창도 닫는다(장면의 위에 그려지고 단추가 눌렸다)
		if not Windows.closeTop() then
			break
		end
	end
	Hud.root.Visible = false
	if Touch.root then
		Touch.root.Visible = false
	end
	Talk.hush() -- 떠 있던 혼잣말 말풍선도 거둔다(대화창의 층 60 — 장면이 세계를 덮는 층 55보다 위라 덮개 위로 비쳤다)
	CineView.play(def, cineWorld(), state.view.mobLayer)
end

local function draw(dt: number)
	local body = state.body
	local char = state.sprite.char
	local sk = state.skill
	local poseClip: string, poseFrame: number -- 지금의 동작과 장(1부터)
	if sk and sk.kit then
		poseClip, poseFrame = sk.s.clip, kitFrame(sk) + 1
	elseif sk then
		local segDef = sk.def.segs[sk.seg]
		poseClip, poseFrame = segDef.clip, segDef.from + math.min(segDef.to - segDef.from, math.floor(sk.t * segDef.fps)) + 1
	elseif state.dead then
		-- 쓰러지는 동작을 한 번 틀고 마지막 장에서 멈춘다
		local n = #char.clips.death.frames
		poseClip, poseFrame = "death", math.min(n, math.floor(state.deadT * char.clips.death.fps) + 1)
	elseif state.hurtT > 0 then
		local n = #char.clips.hurt.frames
		poseClip, poseFrame = "hurt", math.min(n, math.floor((0.25 - state.hurtT) * 12) + 1)
	else
		poseClip = if state.clip == "skill" then "idle" else state.clip
		poseFrame = Sprite.frameAt(char, poseClip, state.clipT, poseClip == "jump")
	end
	-- 멈칫(타격감): 그동안은 방금의 동작과 장을 그대로 그린다
	local held = state.holdT > 0
	if held then
		state.holdT -= dt
		if state.heldClip then
			poseClip, poseFrame = state.heldClip, state.heldFrame
		end
	else
		state.heldClip, state.heldFrame = poseClip, poseFrame
	end
	-- 맞은 직후에는 깜빡인다
	local alpha = 0
	if not state.dead and state.blink > 0 and math.floor(state.now * 12) % 2 == 0 then
		alpha = 0.55
	end
	-- 이펙트를 돌리는 쪽에 내 모습을 알린다(자리 · 보는 쪽 · 지금의 동작과 장 · 배운 스킬 · 켜 둔 사출기)
	local cast, me = state.cast, state.actor
	-- 몸을 그린다 — 버프가 입히는 모습까지(거신의 두 배 · 비치는 몸 · 실루엣 · 윤곽을 따라 도는 빛 · 얹는 색): cast.luau의 look
	-- 탈것: 탄 동안 영웅은 서기 모습으로 앉는 자리에(사다리 위 · 기술 중 · 쓰러짐에는 탈것을 감추고 제 동작 그대로 — rideView.luau)
	local hx, hy = body.x, body.y
	if state.ride then
		-- (맞음은 뺐다 — 2026-12-03 플레이어 제보 「쿠폰으로 받은 펫이 공격받으면 사라졌다 생겼다 해요」: 맞을 때마다 0.25초 탈것을 감추고 영웅을 땅에 세워 깜빡여 보였다. 이제 탄 채 맞은 깜빡임만)
		local hide = body.climb ~= nil or sk ~= nil or state.dead
		-- 내 펫은 떨어진 것에 닿으면 서버에 알린다(PetPick — 서버가 거리 · 주인을 확인하고 줍는다)
		local rx, ry, rs = state.ride:update(state.now, dt, body.x, body.y, state.dir, math.abs(body.vx or 0) > 1, not body.ground, hide, state.fx and state.fx.drops, petPick)
		state.actor.rideSize = rs -- 탄 동안 영웅을 작게(cast.luau의 look이 곱한다 · 내리면 nil)
		if rx then
			hx, hy = rx, ry
			if not held then
				poseClip, poseFrame = "idle", Sprite.frameAt(char, "idle", state.now, false)
			end
			-- 탄 채 대쉬(state.rideDashTry)로 내달리는 동안: 탈것 + 탄 영웅의 잔상이 연달아(직업 대쉬의 잔상과 같은 때 · 색)
			local rdm = state.rideDash and RideView.MOUNT[state.ride.rideId]
			if rdm and rdm.dash and state.fx and state.ride.shownClip then
				state.fx:rideTrail(state.rideDash, dt, rdm.dash, state.ride.rideId, state.ride.shownClip, state.ride.shownF, body.x, body.y, state.who, Sprite.frameAt(char, "idle", state.now, false), rx, ry, rs, state.dir, CLASSES.classes[state.who].tone)
			end
		end
	end
	cast:look(me, state.sprite, poseClip, poseFrame, hx, hy, state.dir, alpha)
	state.drawX, state.drawY = hx, hy -- 몸을 그린 자리(탄 동안은 안장 위 — 채팅 말풍선이 이 머리 위에 뜬다: 2026-12-05)
	-- 쓰러지는 동작이 끝나면 몸 대신 비석이 선다
	local downFor = if state.dead then state.deadT - #char.clips.death.frames / char.clips.death.fps else -1
	if downFor >= 0 then
		Grave.put(state.grave, body.x, body.y, downFor)
		state.sprite.label.Visible = false
	else
		state.grave.Visible = false
	end
	me.x, me.y, me.dir, me.ground, me.vx, me.vy = body.x, body.y, state.dir, body.ground, body.vx or 0, body.vy or 0
	if state.me then
		me.skills = state.me.skills
		me.toggle = state.me.kit ~= nil and state.me.kit.on == true
	end
	-- 지금의 동작과 장(0부터 — 시험 탭의 것과 같다): 분신 · 윤곽 · 잔상이 이 모습을 따라 그린다
	if sk and sk.kit then
		me.pose = { clip = sk.s.clip, f = kitFrame(sk) }
	elseif sk then
		local segDef = sk.def.segs[sk.seg]
		me.pose = { clip = segDef.clip, f = segDef.from + math.min(segDef.to - segDef.from, math.floor(sk.t * segDef.fps)) }
	elseif state.dead or state.hurtT > 0 then
		me.pose = nil
	else
		local clip = if state.clip == "skill" then "idle" else state.clip
		me.pose = { clip = clip, f = Sprite.frameAt(char, clip, state.clipT, clip == "jump") - 1 }
	end
	me.wskin = state.mySkin -- 장착한 캐시 무기(살라맨더의 불꽃 갓 색 — 2026-11-04)
	state.view.shakeX, state.view.shakeY = cast.sx, cast.sy
	-- 퀘스트 연출(장면): 맵에 들어섰을 때의 장면을 줄 세우고, 줄의 맨 앞을 튼다. 도는 동안은 카메라 · 주민의 자리 · 내 캐릭터가 보는 쪽이 장면의 것
	if state.cineScene ~= state.sceneKey and not state.busy and not Curtain.covered() and state.quests then
		state.cineScene = state.sceneKey
		local seen = cineSeen()
		queueCine(Cine.before(state.sceneKey, state.quests, seen))
		for id, st in state.quests do
			if not st.done then
				queueCine(Cine.findAll("enter", id, state.sceneKey, seen))
			end
		end
	end
	playCine()
	CineView.update(dt)
	local cst = CineView.state()
	state.view.camOverride = if cst then cst.cam else nil
	state.view.npcOver = if cst then cst.over else nil
	if cst then
		if cst.over.hero and cst.over.hero.dir then
			state.dir = cst.over.hero.dir
		end
		if cst.shakeT > 0 then
			state.view.shakeX += math.random(-cst.shakeA, cst.shakeA)
			state.view.shakeY += math.random(-cst.shakeA, cst.shakeA)
		end
	end
	-- 퀘스트 동안의 맵 모습(불타는 마을의 붉은 하늘 — 장면 밖에서도)
	do
		local active = {}
		for id, st in state.quests or {} do
			active[id] = not st.done
		end
		local hex, a = Cine.lookAt(state.sceneKey, active)
		CineView.setLook(if hex then Color3.fromHex(hex) else nil, a)
	end
	state.view:update(body.x, body.y, state.now, body.ground, body.lift ~= nil) -- (바람 기둥을 타는 동안은 위를 넓게 — 2026-12-09 S698)
	HallStones.update()
	require(script.Parent.rankStatues).update()
	-- 스마트폰의 상호작용 단추가 지금 할 일: 떨어진 물건 → 문 → 주민의 차례로 가까운 것
	if Touch.on then
		Touch.setAct(actKind(body.x, body.y)) -- (누를 때 하는 일과 같은 셈 — 위 actKind · 2026-12-03)
	end
	state.mobs:update(if held then state.holdNow else state.now) -- 멈칫하는 동안은 몬스터의 그림도 멈춘 순간 그대로(하얗게 번쩍인 채)
	require(script.Parent.boxView).update(state.now, dt, body) -- 보상의 방의 상자(2026-10-28)
	state.boss:update(dt)
	RiftView.update(dt)
	VoyageView.update(dt)
	VistaView.update(dt)
	state.others:update(state.now, state.partySet)
	-- 다른 사람들: 그 사람의 자리에서 그 사람의 기술의 이펙트가 돈다
	-- 몸에 붙여 그리는 게이지(살라맨더의 열기 …)는 칭호를 단 사람이면 이름표 아래의 칭호 줄 밑으로(2026-10-28 사용자 "칭호에 게이지 겹치는문제"):
	--  칭호 줄의 아래 끝 = 발밑에서 이름표를 띄운 만큼 + 이름표의 글 · 판 · 칭호와의 틈 + 칭호의 글(화면 틀의 점) → 지금의 배율(Stage.ratio)로 게임의 도트에
	do
		local KC = require(lune.kits.common)
		local TG = Layout.TAG
		KC.GAUGE_TITLED = math.ceil((TG.down + Ui.M.small + TG.plate.padY + Ui.TAG_TITLE_GAP + Ui.M.small + 3) / math.max(0.1, Stage.ratio)) + 1
		KC.GAUGE_LINE = math.ceil((Ui.M.small + Ui.TAG_GUILD_GAP) / math.max(0.1, Stage.ratio)) -- 이름표 아래의 줄 하나(길드 이름 — 2026-11-24)
		if state.actor then
			local t, gd = state.tagTitle ~= nil and state.tagTitle ~= false, state.tagGuild ~= nil and state.tagGuild ~= false
			local tt, gg = t and ViewOpts.tagTitle, gd and ViewOpts.tagGuild -- (설정에서 끈 줄은 없다 — 2026-11-25)
			state.actor.g.titled = tt or gg
			state.actor.g.tagLines = (if tt then 1 else 0) + (if gg then 1 else 0)
		end
	end
	for id, o in state.others.list do
		if o.placed then
			local a = cast:actor(id, o.class, false)
			a.x, a.y, a.dir = o.x, o.y, o.dir
			local tt = ViewOpts.tagTitle and o.title ~= nil and o.title ~= false -- (그 사람이 단 칭호 · 길드 이름 — 게이지를 그 줄들 밑으로 · 설정에서 끈 줄은 없다 2026-11-25)
			local gg = ViewOpts.tagGuild and o.guild ~= nil and o.guild ~= false
			a.g.titled = tt or gg
			a.g.tagLines = (if tt then 1 else 0) + (if gg then 1 else 0)
			-- 그 사람의 몸에도 버프가 입히는 모습을 그린다(분신 · 윤곽은 그 사람의 지금 동작을 따라 그린다). 비석이 선 사람은 몸을 그리지 않는다
			if o.clip and not o.fallen then
				a.pose = { clip = o.clip, f = o.frame - 1 }
				a.wskin = o.wskin -- (그 사람의 캐시 무기 — 불꽃 갓의 색)
				a.rideSize = o.rideSize -- 탄 사람은 안장 위에 작게(othersView가 그린 자리 · 크기 그대로 — 전에는 o.x · o.y로 다시 그려 탄 사람이 땅으로 내려갔다)
				cast:look(a, o.sprite, o.clip, o.frame, o.hx or o.x, o.hy or o.y, o.dir, 0)
			end
		end
	end
	Cast.speed = tonumber(Stage.gui:GetAttribute("FxSpeed")) or 1 -- 확인용: PlayerGui.LuneStage의 속성 FxSpeed(예: 0.05)로 이펙트를 느리게 돌려 본다
	cast:update(dt)
	cast:draw()
	-- 캐시 무기의 피어오르는 점(2026-10-23): 내 영웅 · 다른 사람들의 그림(그린 뒤)
	if state.wfx then
		local list = { state.sprite }
		for _, o in state.others.list do
			table.insert(list, o.sprite)
		end
		state.wfx:step(list, dt)
	end
	-- 이름표(발밑): 모두 제 주인의 발밑 그 자리에 둔다 — 옮기지 않는다(사용자 2026-10-07: 내 이름이 주민 이름 아래로 밀려 내려가던 것).
	--  겹치면 앞선 것만 보인다: 내 것 → 다른 사람들 → 주민 · 문 → 다친 졸개
	local tags = { { x = Overlay.x(body.x) - math.floor(state.tag.Width / 2), y = Overlay.y(body.y) + Others.TAG_DOWN, w = state.tag.Width, frame = state.tag.Frame, move = true } }
	for _, t in state.others:tags() do
		t.move = true
		table.insert(tags, t)
	end
	-- 「↑ 어디로」 · 「↑ 살펴보기」 이름표는 ↑가 지금 잡을 그것에만(2026-12-03 점검: 그 전에는 문 앞 30 · 40점 · 자리 곁이면 떴는데 ↑는 26 · 4점(문) · 16 · 24점(간이 포탈) 안의
	--  가장 가까운 것만 잡아, 이름표가 떠 있는데 ↑가 아무 일도 안 하거나 곁의 주민 · 다른 것을 잡았다 — 연못의 간이 포탈과 「물가의 별꽃」)
	local _, upItem = upNearest(body.x, body.y, false)
	state.view.upPick = upItem
	for _, t in state.view:tagList() do
		table.insert(tags, t)
	end
	-- 달조각: 땅 위에서 천천히 오르내린다
	for i, sh in state.shards do
		local bob = math.floor(math.sin(state.clock * 2.4 + i) * 2 + 0.5)
		sh.frame.Position = UDim2.fromOffset(math.floor(sh.x - Kit.ICON * 0.375 + 0.5), sh.y - Kit.ICON * 0.75 - 6 + bob)
	end
	-- 퀘스트의 자리: 「!」는 늘 그 위에서 까딱이고, 「↑ 물을 뜬다」는 가까이 섰을 때만 뜬다
	for i, sp in state.spots do
		local mw, mh = sp.mark.Size.X.Offset, sp.mark.Size.Y.Offset
		sp.mark.Position = UDim2.fromOffset(math.floor(sp.x - mw / 2 + 0.5), sp.y - sp.up - mh + (if math.floor(state.clock * 2 + i) % 2 == 0 then 0 else 1)) -- up = 그 자리에 놓인 것의 키보다 조금 높게(자료)
		local near = upItem == sp -- (↑가 지금 잡을 자리일 때만 — 위 upItem · 2026-12-03)
		if near then
			table.insert(tags, { x = Overlay.x(sp.x) - math.floor(sp.tag.Width / 2), y = Overlay.y(sp.y - sp.up - mh) - Ui.TAG_H - 2, w = sp.tag.Width, frame = sp.tag.Frame, move = true })
		else
			sp.tag.Frame.Visible = false
		end
	end
	for _, t in state.mobs:tags() do
		t.move = true
		table.insert(tags, t)
	end
	local cineHide = CineView.hideTags() -- 장면의 암전 · 큰 그림 위로 이름표가 비치지 않게
	for i, on in Tags.visible(tags, Ui.TAG_H) do
		local t = tags[i]
		t.frame.Visible = on and not cineHide
		if t.move then
			t.frame.Position = UDim2.fromOffset(t.x, t.y)
		end
	end
	-- 스킬 칸: 다시 쓰기까지 남은 시간
	--  무니(2026-11-25 — 2026-11-25 사용자 "검상태이면 검스킬들은 원래대로 쿨타임표기가되고, 그 검스킬에 해당되는 가호스킬의 쿨타임은 주변테두리에 민트색 쿨타임이 돌게 … pc, 모바일 전부"): 칸에는 지금 모드의 얼굴 · 둘레의 띠(PC) · 점 고리(폰)에는 다른 모드의 얼굴.
	--  「가호」면 얼굴이 있는 스킬은 아래 무니 칸에서만 적는다(그 전: 한 장에 검 · 가호의 값을 차례로 적어 「다 됐다」의 하얀 번쩍임이 매 장 다시 켜졌다)
	local mooni = state.who == "mooni" and state.me ~= nil and COMBAT.faceBase ~= nil
	local graceNow = mooni and KitSim.grace(kitHero())
	local faced = if graceNow then (COMBAT.faceOf or {}) else {}
	local skCd = {}
	for _, sk in mySkills do
		skCd[sk.id] = sk.cd
		if not faced[sk.id] then
			Hud.setCooldown(sk.id, (state.cds[sk.id] or 0) - state.clock, sk.cd)
			Touch.setCooldown(sk.id, (state.cds[sk.id] or 0) - state.clock, sk.cd)
		end
	end
	for id, def in COMBAT.placed do
		if def.cd > 0 and def.cast == "instant" and def.who == state.who and not Buffs.is(id) and not faced[id] then
			Hud.setCooldown(id, (state.cds[id] or 0) - state.clock, def.cd)
			Touch.setCooldown(id, (state.cds[id] or 0) - state.clock, def.cd)
		end
	end
	for id, def in Buffs.data do
		if def.cd > 0 and def.cast ~= "seg" and (def.who == "all" or def.who == state.who) and not faced[id] then
			local total = Buffs.cdOf(kitHero(), id)
			Hud.setCooldown(id, (state.cds[id] or 0) - state.clock, total)
			Touch.setCooldown(id, (state.cds[id] or 0) - state.clock, total)
		end
	end
	for id, def in COMBAT.cast do
		if def.cd >= 1 and def.who == state.who and not faced[id] then
			Hud.setCooldown(id, (state.cds[id] or 0) - state.clock, def.cd)
			Touch.setCooldown(id, (state.cds[id] or 0) - state.clock, def.cd)
		end
	end
	-- 무니: 「가호」면 칸에 가호 얼굴의 다시 쓰기 + 띠에 검 얼굴(옅은 쇳빛) · 「검」이면 칸은 위에서 적은 검 얼굴 + 띠에 가호 얼굴(민트)
	--  (띠의 색: 가호 = 민트(사용자가 말한 색) · 검 = 옅은 쇳빛 #cfdde6 — 제가 정한 것)
	if mooni then
		local defOf = function(id)
			return COMBAT.cast[id] or Buffs.data[id] or COMBAT.placed[id]
		end
		for face, base in COMBAT.faceBase do
			local fdef, bdef = defOf(face), defOf(base)
			local ftotal = math.max(fdef and fdef.cd or 0, 0.5)
			local btotal = math.max((bdef and bdef.cd) or skCd[base] or 0, 0.5)
			local fr, br = (state.cds[face] or 0) - state.clock, (state.cds[base] or 0) - state.clock
			if graceNow then
				Hud.setCooldown(base, fr, ftotal)
				Touch.setCooldown(base, fr, ftotal)
				Hud.setRing(base, br, btotal, RING_SWORD)
				Touch.setRing(base, br, btotal, RING_SWORD)
			else
				Hud.setRing(base, fr, ftotal, Ui.COLOR.accent)
				Touch.setRing(base, fr, ftotal, Ui.COLOR.accent)
			end
		end
	end
	-- 스킬 시퀀스의 칸(2026-10-30 — 메이플): 넣은 스킬 가운데 다시 쓰기까지 가장 오래 남은 것(버프 시퀀스의 칸에는 보이지 않는다)
	for k, list in (state.me and state.me.seqs and state.me.seqs.skill) or {} do
		local remain, total = 0, 0
		for _, id in list do
			local r = (state.cds[id] or 0) - state.clock
			if r > remain then
				local def = Buffs.data[id] or COMBAT.placed[id]
				remain, total = r, math.max(def and def.cd or 0, r)
			end
		end
		Hud.setCooldown(state.Seq.id("skill", k), remain, total)
		Touch.setCooldown(state.Seq.id("skill", k), remain, total)
	end
	-- 물약 칸: 다시 마시기까지(물약은 모두 같은 시계 — 서버가 마셨다고 알린 때부터)
	for _, g in Items.data.GOODS do
		if g.kind == "potion" then
			Hud.setCooldown(g.id, (state.potionUntil or 0) - state.clock, state.potionCd or 0)
			Touch.setCooldown(g.id, (state.potionUntil or 0) - state.clock, state.potionCd or 0)
		end
	end
	-- 강화된 스킬이 빛난다(2026-11-04 사용자 "강화된 스킬들은 퀵슬롯에서 빛나는거야" — 살라맨더: 열기가 가득하면 사냥기 · 보스기의 칸 · 묶음의 ready · 폰은 칸 단추의 테두리)
	--  리퍼(2026-11-09 사용자 "사신화를 쓸 수 있을 풀게이지가 되었을때 시각적으로 보여야하고"): 사신 게이지가 가득하면 사신화의 칸(묶음의 formReady · glowOf)
	Hud.setGlow(state.actor ~= nil and state.actor.kit ~= nil and ((state.actor.kit.ready ~= nil and state.actor.kit.ready(state.actor.g) == true) or (state.actor.kit.formReady ~= nil and state.actor.kit.formReady(state.actor.g) == true) or (state.actor.kit.haloReady ~= nil and state.actor.kit.haloReady(state.actor.g) == true)), Cast.tone(CLASSES.classes[state.who].tone).n)
	Touch.setGlow(Hud.glowOn, Hud.glowColor, Hud.glowK)
	-- 버프 줄의 글은 초 단위다 — 0.1초마다만 다시 센다(2026-12-08 최적화: 전에는 장면마다 버프마다 글 · 설명의 표를 새로 지었다)
	local clockNow = os.clock()
	if clockNow - (state.buffPaintAt or -1) >= 0.1 then
		state.buffPaintAt = clockNow
		paintBuffs()
	end
	if not state.skill or state.dead then
		clearPips()
	end
	state.fx:update(state.now, dt)
	if state.eventFly then
		state.eventFly.update(dt) -- 기간 이벤트의 날아다니는 장식(2026-10-29)
	end
	if state.ambient then
		state.ambient.update(dt) -- 맵의 움직이는 장식(2026-11-10)
	end
	require(script.Parent.santaView).update(dt) -- 산타 레이드(2026-12-02)
	require(script.Parent.windView).update(dt, state.body) -- 바람(2026-12-09 S698)
	require(script.Parent.raceView).update(dt) -- 루돌프 레이싱(2026-12-09 S686 혼자 달리기): 달리는 판(셈 · 그림 · 화면 틀)
	-- 주민의 혼잣말(2026-10-14 — 머리 위 말풍선은 이것만): 가까이(IDLE.near) 있는 주민이 IDLE.gap초마다 한 줄. 한 번에 한 명 · 대화창이 떠 있으면 쉰다
	--  장면(퀘스트 연출)이 도는 동안도 쉰다(2026-10-29 제보 — 장의 제목 「제3장 · … / 제4편 · …」 띠 위에 주민의 말풍선이 먼저 보였다)
	if state.view and not Talk.npc and not Talk.saying() and not CineView.active() then
		state.idleT = state.idleT or setmetatable({}, { __mode = "k" })
		local I = Format.IDLE
		for _, npc in state.view.npcs do
			local d = npc.def
			local said = d.idle or d.lines
			if said and #said > 0 and not d.stone then -- 게시판 · 비석(stone)은 혼잣말을 하지 않는다
				local t = (state.idleT[d] or (I.gap[1] + math.random() * (I.gap[2] - I.gap[1]))) - dt
				state.idleT[d] = t
				if t <= 0 then
					state.idleT[d] = I.gap[1] + math.random() * (I.gap[2] - I.gap[1])
					if math.abs(d.x - body.x) < I.near and math.abs(d.y - body.y) < 80 then
						Talk.say(d, said[math.random(#said)])
						break
					end
				end
			end
		end
	end
	Talk.place() -- 대화창의 글자가 한 글자씩 나오고, 혼잣말 말풍선은 그 주민을 따라간다
	ChatBubbles.place() -- 채팅 말풍선은 그 사람을 따라간다
	DpsMeter.paint(os.clock()) -- 피해 측정 판(연무장에서만 — 멈춤 · 숫자)
end

-- 장치의 모습을 화면에 옮긴다(내 상태가 올 때마다): 걸음 · 뛰는 힘의 배수 · 켜 둔 사출기의 칸 · 버프 자리(켜 둔 사출기) · 영혼과 열기(직업 묶음이 그린다)
--  applyKitLook = 장치의 모습만 · applyKit = 그것과 버프 · 다시 쓰기의 시간(내 상태 전체가 왔을 때).
--  light = 장치만 바뀌었다(서버의 Kit — 2026-12-08 최적화: 살라맨더의 열기처럼 칠 때마다 바뀌는 것): 켜 둔 사출기가 그대로면 퀵슬롯 · 손가락 단추를 다시 칠하지 않는다
local function applyKitLook(me, light: boolean?): boolean
	local kit = me.kit
	if not kit or not state.who then
		return false -- 아직 직업을 고르기 전
	end
	if state.body then
		state.body.run, state.body.jump = me.run or 1, me.jump or 1
	end
	local k = KitSim.data[state.who]
	local active = {}
	if kit.on then
		active[k.toggle.id] = true
	end
	if kit.on and not state.kitOn and state.cast then
		state.cast:toggled(state.actor) -- 사출기를 켜는 순간: 발밑의 작은 기운(시험 탭과 같다)
	end
	-- 리퍼의 「지목」을 켜고 껐다(2026-12-01 — 공방 ui.js BUFFTIP.focus): 머리 위에 「지목 — 집중」 · 「지목 — 산개」
	if state.who == "reaper" and state.kitOn ~= nil and state.kitOn ~= kit.on and state.fx and state.body and UI_DATA.buffTip.focus and me.skills and (me.skills[k.toggle.id] or 0) > 0 then
		state.fx:float(if kit.on then UI_DATA.buffTip.focus.on else UI_DATA.buffTip.focus.off, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
	end
	-- 무니의 모드가 바뀌었다(2026-11-19 리마스터 — 공방 ui.js BUFFTIP.mode): 머리 위에 「검 — 딜러」 · 「가호 — 힐러」(어느 모드인지 헷갈리지 않게 — 메이플 비숍의 불만: 힐을 누른다는 것이 공격이 나간다)
	if state.who == "mooni" and state.kitOn ~= nil and state.kitOn ~= kit.on and state.fx and state.body and me.skills and (me.skills[k.toggle.id] or 0) > 0 then
		state.fx:float(if kit.on then UI_DATA.buffTip.mode.toSword else UI_DATA.buffTip.mode.toGrace, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
		if not kit.on and state.cast then
			state.cast:toggled(state.actor) -- (가호로 바꿀 때도 발밑의 기운)
		end
	end
	if state.who == "mooni" then
		-- 달의 위상(「검」의 찬 칸 — 묶음이 몸 둘레의 수정으로 그린다) · 모드가 바뀌면 스킬 칸의 그림과 설명도 바뀐다
		if state.actor and state.actor.g then
			state.actor.g.s.orbs = kit.phase or 0
			-- 달무리(「가호」 — 2026-11-21): 머리 위의 찬 칸 · 찰 때의 작은 빛 · 터뜨릴 때 치솟는 기운
			local was, now = state.actor.g.s.halo or 0, kit.halo or 0
			state.actor.g.s.halo = now
			if now ~= was and state.body and ViewOpts.fx and not kit.on then
				pcall(function()
					local g = state.actor.g
					-- (2026-11-23 버블: 값 = 게이지의 점수 — 버블이 하나 생길 때 빛이 오르고(셋째는 크게) · 쓰면 기운이 치솟는다. 게이지가 조금 찰 때는 그림 없음)
					local cell = COMBAT.kit.mooni.halo.cell
					local bw, bn = math.floor(was / cell), math.floor(now / cell)
					if now < was then
						g.play("mg_flare", "play", state.body.x, state.body.y, 1, {})
					elseif bn > bw then
						g.fx.rise(state.body.x, state.body.y, if bn >= 3 then 8 else 4, g.tone, { w = 16, life = 0.6 })
						g.fx.ring(state.body.x, state.body.y - 40, 3, 14, g.tone, { squash = 0.5, back = false, life = 0.25 })
					end
				end)
			end
		end
		if state.kitOn ~= nil and state.kitOn ~= kit.on then
			if state.actor and state.body and ViewOpts.fx then
				pcall(function()
					state.actor.g.play("mg_flare", "play", state.body.x, state.body.y, 1, {}) -- 모드를 바꾸는 순간: 발밑에서 머리 위까지 치솟는 기운
				end)
			end
			if state.drawKeyHints then
				task.defer(state.drawKeyHints)
			end
		end
	end
	local same = state.kitOn == kit.on
	state.kitOn = kit.on
	if not (light and same) then
		Hud.setActive(active)
		Touch.refresh()
	end
	return true
end
local function applyKit(me)
	state.applyKit = applyKit -- (trySkill의 온오프가 누르는 순간 부른다 — 2026-11-25)
	if not applyKitLook(me) then
		return -- 아직 직업을 고르기 전
	end
	-- 버프: 걸린 것(남은 시간은 화면이 센다) · 공격 속도 · 다시 쓰기까지 남은 시간
	local view = me.buffs or { list = {}, cds = {} }
	state.buffs, state.buffAt = view.list, state.now
	state.haste = me.haste or 1
	state.full = false
	for _, b in view.list do
		if Buffs.data[b.id] and Buffs.data[b.id].fx.full then
			state.full = true
		end
	end
	for id, left in view.cds do
		state.cds[id] = state.clock + left
	end
	if state.cast then
		state.cast:setBuffs(state.actor, view.list)
		state.actor.haste = state.haste
	end
	syncKit()
end

-- 버프 그림의 설명(2026-10-18 — 공방 ui.js BUFFTIP · 시험 탭의 buffTipOf와 같은 글): 칸마다 { kind, title, tag, lines } — Hud가 마우스를 올리면 띄운다
local BUFFTIP = UI_DATA.buffTip
local SkillDamage = require(lune.ui.skillDamage)
local skillInfo = {} -- [스킬] = 설계의 한 줄(이름 · 최고 레벨 · 설명) — 다섯 직업의 1차 스킬과 차수마다의 스킬
for _, c in CLASSES.classes do
	for _, sk in c.skills or {} do
		skillInfo[sk.id] = sk
	end
	for _, tier in c.tiers or {} do
		for _, sk in tier.skills or {} do
			skillInfo[sk.id] = sk
		end
	end
end
-- 무니의 「가호」의 얼굴(2026-11-20 — 공방 design/jobs.js의 faces): 따로 된 이름표의 이름 · 갈래 · 글 · 스킬 칸에 지금 보일 이름표(「가호」면 그 얼굴)
for _, c in CLASSES.classes do
	for _, face in c.faces or {} do
		skillInfo[face.id] = face
	end
end
Quick.show = function(what: string): string
	return if state.who == "mooni" and state.me then KitSim.face(kitHero(), what) else what
end
local function leftText(s: number): string
	local t = if s >= 60 then Format.fill(BUFFTIP.min, { m = math.ceil(s / 60) }) else Format.fill(BUFFTIP.sec, { s = math.ceil(s) })
	return Format.fill(BUFFTIP.left, { t = t })
end
-- 그 스킬의 효과 한 줄: 내가 배운 스킬이면 그 레벨의 「지금」 글(스킬 창과 같다), 아니면(파티원이 건 버프) 스킬의 설명
-- 그 레벨의 효과 글은 스킬과 레벨로만 정해진다 — 기억해 두고 다시 쓴다(버프 줄이 매 장면 부른다 · 2026-10-18 검토)
local effectMemo: { [string]: string } = {}
local function effectOf(id: string, b: any?): string
	-- (남이 걸어 준 버프 — b.other: 건 사람의 레벨(b.lv — 서버가 세기에서 되짚는다)로 적는다 · 모르면 스킬의 설명. 2026-12-11 S722: 전에는 늘 내 레벨의 수치였다)
	local lv = if b and b.other then (b.lv or 0) else (state.me and state.me.skills and state.me.skills[id] or 0)
	local key = id .. ":" .. lv
	local memo = effectMemo[key]
	if memo then
		return memo
	end
	local text = if lv > 0 then SkillDamage.text(id, lv) else nil
	local out = text or (skillInfo[id] and skillInfo[id].text) or ""
	effectMemo[key] = out
	return out
end
local function nameOf(id: string): string
	return skillInfo[id] and skillInfo[id].name or id
end

-- 퀵슬롯 칸의 설명(2026-10-18 — PC에서 칸에 마우스를 올리면): 스킬 = 이름 · 갈래 · Lv · 설명 · 그 레벨의 효과 / 소비 아이템 = 이름 · 가진 수 · 설명
Hud.slotTipOf = function(what: string)
	if Windows.isOpen("skill") then
		return nil -- 스킬 창이 열려 있으면(칸을 고치는 중) 설명을 띄우지 않는다(시험 탭과 같다 — 2026-10-18 검토)
	end
	local goods = Items.goods(what)
	if goods then
		return { kind = "main", title = goods.name, tag = ("x%d"):format(Bag.countIn(state.bag, what)), lines = { goods.text or "" } }
	end
	if Quick.ride(what) then
		local prod = CashWindow.product(what)
		local on = if Quick.ride(what) == "pet" then table.find(state.myPets or {}, what) ~= nil else state.myRide == what
		local W = CashWindow.WORDS
		return { kind = "main", title = if prod then prod.name else what, tag = if on then (if Quick.ride(what) == "pet" then W.petOutTag else W.rideTag) else "", lines = { if prod then prod.line or "" else "" } }
	end
	local seqKind, seqK = state.Seq.of(what)
	if seqKind and seqK then
		-- 시퀀스의 칸(2026-10-30): 「스킬 시퀀스 1」 + 넣어 둔 차례대로 이름(비었으면 넣는 곳 안내)
		local names = {}
		for _, id in (state.me and state.me.seqs and state.me.seqs[seqKind][seqK]) or {} do
			local g = Items.goods(id)
			table.insert(names, if g then g.name elseif skillInfo[id] then skillInfo[id].name else id)
		end
		return { kind = "sub", title = state.Seq.name(seqKind, seqK), tag = "", lines = { if #names > 0 then table.concat(names, " → ") else state.Seq.DATA.empty } }
	end
	local shown = Quick.show(what) -- (무니의 「가호」: 그 칸의 스킬의 얼굴)
	local sk = skillInfo[shown] or skillInfo[what]
	if not sk then
		return nil
	end
	what = if skillInfo[shown] then shown else what
	local lv = state.me and state.me.skills and state.me.skills[what] or 0
	local typeName = CLASSES.types and CLASSES.types[sk.type] or ""
	-- 효과 줄은 그 레벨의 효과가 있을 때만(배우지 않았으면 effectOf가 설명을 돌려줘 같은 글이 두 줄 나왔다 — 2026-10-18 검토)
	local effect = if lv > 0 then SkillDamage.text(what, lv) else nil
	return { kind = "sub", title = sk.name, tag = if lv > 0 then ("%s · Lv.%d"):format(typeName, lv) else typeName, lines = if effect and effect ~= "" and effect ~= sk.text then { sk.text or "", effect } else { sk.text or "" } }
end

-- 버프 자리(오른쪽 위): 켜 둔 사출기(시간 없이 맨 오른쪽) → 걸린 버프(건 차례로 — 그림 아래에 남은 초) → 열기(살라맨더).
--  장마다 부르지만 글이 바뀔 때(1초에 한 번)만 다시 그린다(Hud.setBuffs)
-- 버프 칸 아래의 남은 시간(2026-12-02 유저 의견: "분 단위의 효과는 n분으로 표시되지만, 초 단위에서는 그렇지 않습니다 … 단위가 존재하지 않는 스택과 헷갈릴수 있습니다"):
--  1분이 넘으면 「n분」 · 그 아래는 「n초」(전에는 숫자만 — 살라맨더 연환 「3/5」 · 리퍼의 게이지처럼 수를 세는 칸과 같아 보였다). minute = false면 1분이 넘어도 초(리퍼의 소환수)
local function buffTime(left: number, minute: boolean?): string
	if left >= 60 and minute ~= false then
		return Format.fill(BUFFTIP.min, { m = math.ceil(left / 60) })
	end
	return Format.fill(BUFFTIP.sec, { s = math.ceil(left) })
end
paintBuffs = function()
	local me = state.me
	if not me or not me.kit or not state.who then
		return
	end
	local k = KitSim.data[state.who]
	local list = {}
	if state.who == "mooni" and (me.skills[k.toggle.id] or 0) > 0 then
		-- 무니의 모드(2026-11-19 리마스터): 사출기를 배웠으면 버프 줄의 맨 앞 칸에 늘 — 칸 아래에 「검」 · 「가호」
		local M = BUFFTIP.mode
		table.insert(list, { pic = "skill_" .. k.toggle.id, text = if me.kit.on then M.sword else M.grace, tip = { kind = "sub", title = nameOf(k.toggle.id), tag = if me.kit.on then M.swordTag else M.graceTag,
			lines = if me.kit.on then { effectOf(k.toggle.id), M.swordLine } else { M.graceFx, M.graceLine } } })
	elseif me.kit.on then
		table.insert(list, { pic = "skill_" .. k.toggle.id, text = "", tip = { kind = "sub", title = nameOf(k.toggle.id), tag = BUFFTIP.on, lines = { effectOf(k.toggle.id), BUFFTIP.onLine } }, off = function()
			trySkill(k.toggle.id) -- 켜 둔 사출기: 그 키를 누른 것과 같다(끈다)
		end })
	end
	-- 오른쪽 클릭으로 푸는 칸(2026-12-05 사용자 "버프나 리퍼 소환수 이런거 마우스 우클릭으로 우측상단애있는 버프아이콘누르면 해제되게해야해"):
	--  스킬의 버프 · 리퍼의 소환수 · 켜 둔 사출기(위) — 서버 BuffOff가 푼다. 보스 기믹 · 쿠폰 · 약해짐 · 무니의 모드는 off가 없다
	local function offBy(id: string)
		return function()
			Net.FireServer("BuffOff", id)
		end
	end
	local passed = state.now - (state.buffAt or state.now)
	for _, b in state.buffs or {} do
		local left = b.t - passed
		local gb = Buffs.data[b.id]
		if left > 0 and gb and gb.gim then
			-- 보스 기믹이 건 버프(2026-10-28 불씨 도둑 두목의 「화롯골의 불씨」 — 스킬이 아니다): 그 그림 · 이름 · 겹친 수
			local pow = b.pow or 1
			local pv: any = math.floor((gb.fx.dmg or gb.fx.cut or 0) * pow * 100 + 0.5)
			if gb.fx.crit or (gb.fx.dmg and gb.dur >= 600) then
				-- (2026-11-24) guild skills: the value has decimals (0.75% / 0.5% per point) - two places, trailing zeros cut
				local raw = if gb.fx.crit then gb.fx.crit * pow else gb.fx.dmg * pow * 100
				pv = (string.gsub(string.gsub(("%.2f"):format(raw), "0+$", ""), "%.$", ""))
			end
			local eff = Format.fill(gb.text, { p = pv, n = pow }) -- (cut = 받는 피해 − — 2026-11-21 무니의 만월의 보호)
			table.insert(list, { pic = gb.icon, text = buffTime(left), hot = left < 5, tip = { kind = "sub", title = gb.name, tag = "", lines = { eff, leftText(left) } } })
		elseif left > 0 then
			table.insert(list, { pic = Quick.skillPic(b.id), text = buffTime(left), hot = left < 5, tip = { kind = "sub", title = nameOf(b.id), tag = "", lines = { effectOf(b.id, b), leftText(left) } }, off = offBy(b.id) })
		end
	end
	-- 리퍼의 소환수(2026-12-01 밤 S570 — 사용자 "소환수 지속시간이 … 버프창에 보여야해 그래야 언제다시 소환해야하는지알지"): 나와 있는 소환수마다 그 스킬 그림 · 남은 초(1분이 넘어도 초 · 5초 아래면 노랑) ·
	--  차례 = 1차 눈 → 2차 까마귀 → 3차 기사 → 4차 군주(sim/kit.luau Kit.SUMS) · 남은 초 = 서버가 알린 표(Sums — 부를 때 · 사라질 때 · 맵에 들어올 때)에서 지난 시간을 뺀 것
	if state.who == "reaper" and state.sums then
		local gone = state.now - (state.sumsAt or state.now)
		for _, id in KitSim.SUMS do
			local left = (state.sums[id] or 0) - gone
			if left > 0 then
				table.insert(list, { pic = Quick.skillPic(id), text = buffTime(left, false), hot = left < 5, --[[ (1분이 넘어도 초로 — 다시 부를 때를 정확히: 제가 정한 것) ]] tip = { kind = "sub", title = nameOf(id), tag = "", lines = { effectOf(id), leftText(left) } }, off = offBy(id) })
			end
		end
	end
	-- 열기(살라맨더): 발밑의 막대(직업 묶음이 그린다)는 이름표에 가려 잘 보이지 않는다 — 버프 자리에 값을 같이 적는다(달아오르면 노랑)
	if state.who == "salamander" and me.kit.heat > 0 then
		local steps = math.floor(math.min(100, me.kit.heat) / 20) -- 연환의 단(열기 20 = 한 단 — 2026-12-01 밤 S574: 버프 줄에 열기 숫자 대신 「n단」)
		table.insert(list, { pic = "skill_" .. k.core.id, text = steps .. "/5", hot = me.kit.hot, tip = { kind = "sub", title = nameOf(k.core.id), tag = "", lines = { Format.fill(BUFFTIP.heat, { n = steps }), effectOf(k.core.id) } } })
	end
	-- 재점화(살라맨더 — 2026-11-03 사용자 "재점화가 써지고 나서 재사용 쿨 알수가 없어서 버프처럼 위에 보여야하고"): 버틴 뒤 다시 버틸 수 있을 때까지 그 스킬 그림 · 남은 시간
	local rk = (me.rekindle or 0) - (state.now - (state.buffAt or state.now))
	if rk > 0 and BUFFTIP.rekindle then
		table.insert(list, { pic = "skill_sl_rekindle", text = buffTime(rk), tip = { kind = "sub", title = nameOf("sl_rekindle"), tag = "", lines = { BUFFTIP.rekindle, leftText(rk) } } })
	end
	-- 사신 게이지(리퍼 — 2026-10-31 게이지 직업): 버프 자리에 값(가득하면 노랑 — 사신화를 쓸 수 있다)
	if state.who == "reaper" and me.kit and (me.kit.gauge or 0) > 0 and not state.formOn() then
		local gmax = me.kit.gaugeMax or KitSim.gaugeMax(me) -- (가득은 차수마다 — 2026-11-09)
		local full = me.kit.gauge >= gmax
		table.insert(list, { pic = "skill_" .. k.core.id, text = tostring(me.kit.gauge), hot = full, tip = { kind = "sub", title = nameOf(k.core.id), tag = "", lines = { Format.fill(BUFFTIP.gauge, { n = me.kit.gauge, max = gmax }), if full then BUFFTIP.gaugeFull else effectOf(k.core.id) } } })
	end
	-- 약해짐(쓰러진 벌칙 — 경험치 · 물건을 덜 얻는다): 해골 그림 · 1분이 넘으면 「N분」, 그 아래는 초(2026-10-18 — 전에는 보이지 않아 왜 덜 얻는지 알 수 없었다)
	local weak = (state.weakLeft or 0) - (state.now - (state.weakAt or state.now))
	if weak > 0 and not state.dead then
		table.insert(list, { pic = "buff_death", text = buffTime(weak), tip = { kind = "none", title = BUFFTIP.weak.title, tag = "", lines = { BUFFTIP.weak.text, leftText(weak), BUFFTIP.weak.hint } } })
	end
	-- 경험치 쿠폰(유료 — 2026-10-20): 쿠폰 그림 · 남은 시간(게임 안에 있는 동안만 준다 — 서버의 Hero.tick)
	local expLeft = (state.expLeft or 0) - (state.now - (state.expAt or state.now))
	if expLeft > 0 and BUFFTIP.exp then
		table.insert(list, { pic = "buff_exp", text = buffTime(expLeft), tip = { kind = "none", title = BUFFTIP.exp.title, tag = "", lines = { BUFFTIP.exp.text, leftText(expLeft), BUFFTIP.exp.hint } } })
	end
	-- 룬의 힘(2026-11-07 — runeView.luau): 해방한 뒤 경험치 +100% 3분 (가호는 없어졌다 — 2026-11-16: 룬이 사람마다 자기 룬이라 남의 룬의 저주가 없다)
	do
		local RV = require(script.Parent.runeView)
		local RW = require(lune.data["rune.generated"]).rune
		local power = RV.buffLeft()
		if power > 0 then
			table.insert(list, { pic = "buff_exp", text = buffTime(power), tip = { kind = "main", title = RW.words.buffTitle, tag = "", lines = { Format.fill(RW.words.buffTip, { p = math.floor(RW.buff.xp * 100 + 0.5) }), leftText(power) } } })
		end
		-- 룬의 저주(2026-11-10 — 내게 붙어 다닌다: 맵을 옮겨도 · 다시 접속해도 남는다 · 내 룬을 해방하면 풀린다): 해골 그림 · 단계 · 빨갛게
		local cs = RV.curse()
		if cs > 0 and RW.words.curseTitle then
			local pct = math.floor((RW.curse.cut[cs] or 0) * 100 + 0.5)
			table.insert(list, { pic = "buff_death", text = tostring(cs), hot = true, tip = { kind = "none", title = Format.fill(RW.words.curseTitle, { n = cs }), tag = "", lines = { Format.fill(RW.words.curseTip, { p = pct }), RW.words.curseCarry } } })
		end
	end
	-- 드롭률 쿠폰(유료 — 2026-10-27): 쿠폰 그림 · 남은 시간(경험치 쿠폰과 같다)
	local dropLeft = (state.dropLeft or 0) - (state.now - (state.dropAt or state.now))
	if dropLeft > 0 and BUFFTIP.drop then
		table.insert(list, { pic = "bm_drop", text = buffTime(dropLeft), tip = { kind = "none", title = BUFFTIP.drop.title, tag = "", lines = { BUFFTIP.drop.text, leftText(dropLeft), BUFFTIP.drop.hint } } })
	end
	-- 영구 게임 패스(2026-10-22 — 경험치 · 드롭률 1.25배 패스): 버프 줄 끝에 그 상품의 그림 · 시간 대신 「영구」 · 설명 = 더하는 몫(%)
	if me.passes and BUFFTIP.pass then
		for _, id in { "xp125", "drop125" } do
			local p = if me.passes[id] then CashWindow.product(id) else nil
			if p and typeof(p.effect) == "table" then
				local lines = {}
				if (p.effect.xp or 0) > 0 then
					table.insert(lines, Format.fill(BUFFTIP.pass.xp, { n = math.floor(p.effect.xp * 100 + 0.5) }))
				end
				if (p.effect.drop or 0) > 0 then
					table.insert(lines, Format.fill(BUFFTIP.pass.drop, { n = math.floor(p.effect.drop * 100 + 0.5) }))
				end
				table.insert(lines, BUFFTIP.pass.hint)
				table.insert(list, { pic = p.icon, text = BUFFTIP.forever, tip = { kind = "none", title = p.name, tag = "", lines = lines } })
			end
		end
	end
	-- 푸는 칸의 설명 끝에 「오른쪽 클릭 — 해제」(마우스일 때만 — 손가락 화면에는 오른쪽 클릭이 없다)
	if BUFFTIP.offHint and not Stage.touchLike() then
		for _, e in list do
			if e.off and e.tip and e.tip.lines then
				table.insert(e.tip.lines, BUFFTIP.offHint)
			end
		end
	end
	Hud.setBuffs(list)
	QuestHud.setBuffs(#list > 0) -- 퀘스트 알리미는 버프가 없을 때만 그 자리로 올라붙는다
end

-- ---------- 서버가 알려 주는 것 ----------
local function listen()
	local myId = Players.LocalPlayer.UserId
	-- 누르는 순간 바꾼 모드(trySkill의 온오프)를 서버가 아직 반영하기 전에 보낸 내 상태가 되돌리지 않게: 1.2초 안에는 화면의 모드를 지킨다(2026-11-25 사용자 "검, 가호 전환이 너무 딜레이가 심해 바로바로 전환이되어야해 … 가호상태에서 버프쓰고 전환하고 검공격하면 가호공격이 나가버려")
	--  (내 상태 전체(Self)와 장치만(Kit)이 같이 쓴다)
	local function keepToggle(kit)
		local pend = state.togglePend
		if pend and kit then
			if kit.on == pend.on then
				state.togglePend = nil
			elseif state.clock - pend.at < 1.2 then
				kit.on = pend.on
			else
				state.togglePend = nil -- (서버가 받지 않았다 — 서버의 값으로)
			end
		end
	end
	Net.OnClient("Self", function(me)
		local jobWas = state.me and state.me.job
		keepToggle(me.kit)
		state.me = me
		KitSim.faceSkills(me.skills) -- 무니의 「가호」의 얼굴(<이름표>_g)을 그 스킬의 레벨로 읽는다(2026-11-20)
		if state.sprite then
			state.sprite:setLook(state.lookOf(me.look)) -- 무기 · 로브 색(염색약을 쓰면 서버가 다시 보낸다) · 캐시 무기
		end
		state.weakLeft, state.weakAt = me.weak or 0, state.now -- 쓰러진 벌칙(약해짐)의 남은 초 — 받은 때부터 화면이 센다(paintBuffs)
		state.surgeAt = if (me.surge or 0) > 0 then state.clock + me.surge else 0 -- 넘치는 힘(액시온 4차)이 끝나는 때 — 그때까지 다음 강타는 2단계에서 모은다
		state.expLeft, state.expAt = me.expLeft or 0, state.now -- 경험치 쿠폰(유료)의 남은 초
		state.dropLeft, state.dropAt = me.dropLeft or 0, state.now -- 드롭률 쿠폰(유료 — 2026-10-27)
		-- 각성기(2026-11-14 — sim/awaken.luau): 보스와의 싸움에서 썼으면 그 싸움이 끝날 때까지 칸을 잠근다(어두운 칸) · 풀리면 다시 쓰기 60초까지로
		do
			local aw = CLASSES.classes[me.class] and CLASSES.classes[me.class].awaken
			if aw then
				-- 방금 배웠다(각성 퀘스트를 마쳤다 · 관리 창): 서버가 빈 칸에 놓은 각성기를 화면의 칸에도(2026-11-15 — 전에는 다시 들어올 때까지 칸이 비어 보였다)
				local has = (me.skills and (me.skills[aw.id] or 0) > 0) == true
				if has and state.awakeHad == false and state.onJob and me.slots then
					state.onJob(me)
				end
				state.awakeHad = has
				if me.awakeLock then
					state.cds[aw.id] = state.clock + 99999
				elseif (state.cds[aw.id] or 0) > state.clock + aw.cd then
					state.cds[aw.id] = state.clock + aw.cd
				end
			end
		end
		if jobWas and me.job and me.job > jobWas and state.onJob then
			state.onJob(me) -- 전직했다: 윗차수의 사냥기 · 보스기가 놓인 칸을 서버의 것으로 맞춘다
		elseif state.onJob and me.slots and me.skills then
			-- 스킬을 되돌렸다(초기화): 서버가 칸에서 배우지 않은 스킬을 뺐다 — 화면의 칸도 서버의 것으로(2026-10-18 검토: 사라진 스킬이 칸에 남아 다음 고치기가 한 번 튕겼다)
			for _, what in state.slots or {} do
				if what and not Quick.item(what) and not Quick.ride(what) and not state.Seq.of(what) and (me.skills[what] or 0) <= 0 then -- (펫 · 탈것 · 시퀀스는 스킬이 아니다 — 2026-10-21 · 10-30)
					state.onJob(me)
					break
				end
			end
		end
		-- 시퀀스가 바뀌었다(2026-10-30): 시퀀스가 놓인 칸의 그림(첫 칸)을 다시 그린다
		local seqKey = ""
		for _, kind in state.Seq.KINDS do
			for k, list in (me.seqs and me.seqs[kind]) or {} do
				seqKey ..= kind .. k .. ":" .. table.concat(list, ",") .. ";"
			end
		end
		if seqKey ~= state.seqKey then
			state.seqKey = seqKey
			if state.onJob and me.slots then
				state.onJob(me)
			end
		end
		Hud.setLocked(skillsLocked(true)) -- 스킬 칸의 잠금은 내 상태가 올 때마다 맞춘다(레벨이 먼저 오르는 경우에도 풀린다)
		applyKit(me)
		Hud.setSelf(me)
		local mark = (me.attReady or 0) + (me.achReady or 0) + (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0 or (state.bond ~= nil and Bond.ready(state.bond)) or noticeUnread() -- 받을 출석 칸 · 업적 보상(2026-10-15) · 호감도 · 모험의 서의 보상(2026-10-16) · 안 읽은 공지(2026-11-14) · 병아리 지원(2026-12-05)
		Hud.markMenu("more", mark)
		state.moreMark = mark
		phoneMark()
		-- 병아리 지원(2026-12-05 S649 — sim/chick.luau): 그 계정의 배너(이벤트 창 · 왼쪽 위 이벤트 아이콘) — 받는 계정이고 아직 받을 것이 남았을 때만(서버의 me.ck)
		do
			local EventTab = require(lune.sim.eventTab)
			local ck = me.ck
			if typeof(ck) == "table" and ck.open and ck.pick then
				-- 시작한 지 5일 안의 계정(S651): 「이 캐릭터로 시작」 · 이 캐릭터가 받을 덤 · 지난 레벨 보상 칸 수
				local Chick = require(lune.sim.chick)
				local CW, CD = Chick.WORDS, Chick.DATA
				local lv = me.level or 1
				local can = 0
				for _, r in CD.levels do
					if lv >= r.lv then
						can += 1
					end
				end
				local lines = {}
				if Chick.xpPct(lv) > 0 then
					table.insert(lines, Format.fill(CW.pickXp, { n = Chick.xpPct(lv) }))
				end
				if can > 0 then
					table.insert(lines, Format.fill(CW.pickGifts, { n = can }))
				end
				EventTab.mine.chick = { text = CW.pickState, lines = lines }
			elseif typeof(ck) == "table" and ck.open then
				-- 아직 시작하지 않았지만 받을 수 있는 계정(모든 캐릭터가 Lv.50 이하 — S650): 「새 캐릭터로 시작」 · 새 캐릭터의 덤 · 규칙
				local Chick = require(lune.sim.chick)
				local CW, CD = Chick.WORDS, Chick.DATA
				EventTab.mine.chick = { text = CW.openState, lines = { Format.fill(CW.openXp, { n = Chick.xpPct(1) }), Format.fill(CW.openRule, { lv = CD.openMax }) } }
			elseif typeof(ck) == "table" then
				local Chick = require(lune.sim.chick)
				local CW, CD = Chick.WORDS, Chick.DATA
				local lines = {}
				if ck.mine and (ck.pct or 0) > 0 then
					local to = Chick.xpTo(me.level or 1)
					table.insert(lines, if to then Format.fill(CW.xpLine, { n = ck.pct, lv = to }) else Format.fill(CW.xpNow, { n = ck.pct }))
				end
				if ck.mine and (me.level or 1) < 10 then
					table.insert(lines, Format.fill(CW.lvGift, { lv = 10, what = require(lune.sim.winter).partText({ k = "pet", id = CD.pet }) })) -- (가장 큰 구멍 Lv.5 → 10 — 다음 목표를 늘 보이게)
				end
				table.insert(lines, Format.fill(CW.attCount, { n = ck.an or 0, max = CD.attend.days }))
				local text = if ck.gd then Format.fill(CW.bannerDone, { n = me.ckReady or 0 }) elseif ck.mine then Format.fill(CW.bannerState, { lv = me.level or 1, max = CD.grad }) else ""
				EventTab.mine.chick = { text = text, lines = lines }
			else
				EventTab.mine.chick = nil
			end
		end
		-- 메인 화면의 「이벤트」 단추(2026-11-26 — hud.luau Hud.setEvent): 열린 이벤트가 있을 때만 · 받을 것(카운트다운 출석 · 겨울 이벤트)이 있으면 노란 점
		Hud.setEvent(#require(lune.sim.eventTab).list() > 0, (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0)
		-- 크리스마스(2026-11-28): 받을 선물이 생기면(그날 처음) 화면 위의 큰 알림 한 번 — 「메리 크리스마스!」 · 「산타의 선물이 도착했다 — 메뉴 「이벤트」 → 「크리스마스」」
		if (me.xmReady or 0) > 0 and state.xmTold ~= me.xmReady then
			state.xmTold = me.xmReady
			local XW = require(lune.sim.xmas).WORDS
			pcall(Guide.banner, XW.banner, XW.bannerSub, 6)
		elseif (me.xmReady or 0) == 0 then
			state.xmTold = nil
		end
		-- 왼쪽 아이콘 줄의 노란 점(2026-11-27): 출석(받을 칸) · 업적(받을 보상) — 퀘스트 · 스케줄러는 늘 보이고 점은 없다
		Hud.setSide("attend", true, (me.attReady or 0) > 0)
		Hud.setSide("achieve", true, (me.achReady or 0) > 0)
		-- 관리자의 이벤트 미리 보기(2026-11-24 밤 — 서버 world.luau의 World.eventPreview): 서버가 이 계정에 건 날짜(evShift초)가 바뀌었으면 화면의 이벤트 시계도 그 날짜로 —
		--  이벤트 창을 새 크기로 다시 열고(배너의 수가 달라진다) 카운트다운 · 겨울 이벤트의 판을 다시 받는다. 관리자가 아니면 evShift는 늘 없다
		do
			local EW = require(script.Parent.ui.eventWindow)
			local adminNow = me.admin ~= nil
			local turned = EW.admin ~= adminNow
			EW.admin = adminNow
			if me.evShift ~= state.evShift then
				state.evShift = me.evShift
				require(lune.sim.eventTab).shiftClock(me.evShift)
				state.cd, state.wn = nil, nil
				turned = true
				task.defer(function()
					if state.fetchCountdown then
						state.fetchCountdown()
					end
					pcall(function()
						local ok, res = pcall(Net.Invoke, "Winter", "view", false)
						if ok and res and res.view then
							state.wn = res.view
							Windows.refresh(state.me)
						end
					end)
				end)
			end
			if turned and Windows.isOpen("event") then
				Windows.close("event")
				Windows.open("event")
			end
		end
		Windows.refresh(me)
		if state.tag and state.tagLevel ~= me.level then
			state.tagLevel = me.level
			state.tag:SetText(Others.tagText(me.level, state.myName))
			Ui.tagLead(state.tag, Others.levelText(me.level))
			if state.drawQuests then
				state.drawQuests() -- 레벨이 올라 새로 받을 수 있는 퀘스트의 표시
			end
		end
		if state.tag and state.tagTitle ~= (me.title or false) then
			state.tagTitle = me.title or false
			Others.setTitle(state.tag, state.tagTitle) -- 내 이름표 아래의 칭호(2026-10-26)
		end
		if state.tag and state.tagGuild ~= (me.gname or false) then
			state.tagGuild = me.gname or false
			Others.setGuild(state.tag, state.tagGuild) -- 내 이름표 아래의 길드 이름(2026-11-24)
			Chat.setGuild(state.tagGuild ~= false)
		end
		if state.afterSelf then
			state.afterSelf(me)
		end
	end)
	-- 체력만 찼다(2026-12-08 최적화 — 서버 World.sendHp): 지속 회복은 틱마다 오므로 내 상태 전체(위 Self — 열린 창까지 다시 그린다) 대신 체력의 글 · 띠만 고친다.
	--  체력을 보는 다른 곳(낮은 체력의 심장 소리 · 안내 · 시험의 속성)은 state.me를 읽는다. 최대 체력이 바뀌는 일(능력치 · 장비 · 레벨)은 Self로 온다
	Net.OnClient("Hp", function(hp, maxHp, shield, cut)
		if state.me and typeof(hp) == "number" and typeof(maxHp) == "number" then
			state.me.hp, state.me.maxHp = hp, maxHp
			state.me.shield = if typeof(shield) == "number" then shield else 0 -- 보호막 · 받는 피해 감소(2026-12-10 — 체력 바에 그 수치만큼)
			state.me.cut = if typeof(cut) == "number" then cut else 0
			Hud.setHp(hp, maxHp, state.me.shield, state.me.cut)
		end
	end)
	-- 장치만 바뀌었다(2026-12-08 최적화 — 서버 World.sendKit): 살라맨더의 열기 · 리퍼의 게이지 · 무니의 달 · 넘치는 힘은 칠 때마다 바뀐다.
	--  전에는 그때마다 내 상태 전체(약 2.7KB — 스킬 · 칸 · 능력치 표)가 와서 열린 창까지 다시 그렸다. 이제 장치의 모습(Kit.view)과 넘치는 힘의 남은 초만
	Net.OnClient("Kit", function(kit, surge)
		local me = state.me
		if not me or typeof(kit) ~= "table" then
			return
		end
		keepToggle(kit)
		me.kit = kit
		me.surge = if typeof(surge) == "number" then surge else 0
		state.surgeAt = if me.surge > 0 then state.clock + me.surge else 0
		if applyKitLook(me, true) then
			syncKit()
		end
	end)
	Net.OnClient("Snap", function(key, list)
		if key == state.sceneKey and state.mobs then
			state.mobs:apply(list, state.now)
		end
	end)
	-- 때린 사람의 직업 색(민트 · 분홍) — 센 타격의 숫자에 쓴다
	local function toneOf(id: any): string
		local class = state.who
		if id ~= myId and state.others and state.others.list[id] then
			class = state.others.list[id].class
		end
		local def = class and CLASSES.classes[class]
		return if def then def.tone else "mint"
	end
	-- 그 번호의 사람(나 · 방의 다른 사람)의 이펙트 쪽 모습 — 없으면 nil
	local function actorOf(id: any)
		if id == state.myId then
			return state.actor
		end
		local o = state.others and state.others.list[id]
		return if o then state.cast:actor(id, o.class, false) else nil
	end
	Net.OnClient("Hits", function(by, list)
		local tone = toneOf(by)
		-- 때린 사람의 데미지 스킨(2026-10-29 — 계정의 것: 나 = 내 이름표(Who)의 dskin · 다른 사람 = 그 사람의 이름표) → UI 키트의 숫자판 이름
		local dsk = if by == state.myId then state.myDskin elseif state.others and state.others.list[by] then state.others.list[by].dskin else nil
		local dpart = nil
		if dsk then
			local q = require(lune.sim.event).dskin(dsk)
			dpart = q and q.part
		end
		for _, h in list do
			local m = state.mobs and state.mobs:get(h.mob)
			if m then
				m.hp = h.hp
				if by == state.myId then
					DpsMeter.add(h.dmg, os.clock()) -- 개인 연무장: 내 타의 피해를 잰다(연무장이 아니면 아무것도 하지 않는다)
				end
				-- 시험 탭과 같은 자리 · 같은 색: 발밑에서 16도트 위(우두머리는 30)에서 뜬다. 치명타는 때린 사람 직업의 밝은 색(보통의 타는 희다).
				--  맞는 순간 파편이 튀고, 쓰러지면 세모 파편이 터진다(시험 탭의 hurt)
				--  타수 나누기(sim/lines.luau): 한 타가 여러 줄(h.lines — 줄마다의 피해, 합 = h.dmg)로 오면 메이플처럼 한 줄씩 stagger초 사이로 rise점씩 위에 쌓여 뜬다(다다다다).
				--   번쩍임 · 파편 · 멈칫은 첫 줄에, 쓰러지는 파편은 마지막 줄에. 데미지 소리는 줄마다
				local lines = h.lines or { h.dmg }
				local function land(line: number)
					local first, last = line == 1, line == #lines
					-- 색: 보통의 타는 흰 숫자, 크리티컬만 때린 사람 직업의 밝은 색 숫자(사용자 2026-10-14: "크리티컬이 아닌 일반공격이 하얀색, 크리티컬이 뜨는게 색깔들어간 데미지 폰트") — 센 타도 크리티컬이 아니면 희다.
					--  크리티컬은 줄마다 따로 굴린다(h.crits[몇째 줄] — 서버의 Room:strike). crits가 없으면 그 타 전체가 크리티컬인가(h.crit — 흘리기 · 쪼개지 않은 타)
					local crit = if h.crits then h.crits[line] == true else h.crit == true
					local mine = by == state.myId
					if (mine and ViewOpts.myNums) or (not mine and ViewOpts.nums and state.fx:crowded() == false) then -- (남의 숫자는 떠 있는 것이 Effects.OTHERS_CAP을 넘으면 건너뛴다 — 2026-11-19) -- 다른 사람의 피해 숫자(2026-10-18) · 내 피해 숫자(2026-10-30)는 설정의 「화면」에서 끌 수 있다
						-- (부위가 있는 보스 — 용암 거인의 팔: 손 위에 뜬다 · 2026-11-10 사용자 "손에있어야해 거기에 데미지가떠야하는거고" — 전에는 보스의 자리(벽 = 겨드랑이) 위)
						-- (그림자 분신의 숫자 — 2026-12-12 S733 사용자 "데미지표기도되어야하고": 내 숫자를 가리지 않게 적의 뒤쪽(분신이 온 쪽의 반대) 옆줄에 · 둘째 분신(h.i = 1)은 첫 분신의 바로 아래)
						local clone = h.proc == "clone"
						local under = if clone and h.i == 1 then LINES.rise + 1 else 0
						local side = if clone then (if m.x >= (h.sx or m.x) then 1 else -1) else nil
						state.fx:number(lines[line], m.aimX or m.x, m.info.y - (m.aimTop or MobsView.topOf(m)) - LINES.rise * (line - 1) + under, if crit then Effects.BIG[tone] else Effects.DEAL, crit, dpart, side)
					end
					-- 타격감(공방 combat.js의 hit): 몬스터가 하얗게 번쩍이며 때린 쪽의 반대로 조금 밀리고, 맞은 자리에 불꽃과 파편이 튄다.
					--  내가 직접 때린 타(따로 나가는 사출기 · 장치의 타는 빼고)에는 그림이 잠깐 멈칫한다 — gap초에 한 번만(연타가 굼떠지지 않게)
					local a = actorOf(by)
					local dir = if (m.aimX or m.x) >= (if a then a.x else state.body.x) then 1 else -1
					if first then
						MobsView.hit(m, state.now, dir)
					end
					if (first or (last and h.dead)) and (mine or ViewOpts.fx) then -- 맞은 자리의 불꽃 · 파편(다른 사람의 것은 「스킬 효과」를 끄면 없다 — 몬스터의 번쩍임은 그대로)
						state.cast:hurt(m, Cast.tone(tone), h.big, h.dead and last, dir)
					end
					local H = RULES.hit
					if first and by == state.myId and not h.proc and state.now - state.holdAt >= H.gap then
						state.holdAt, state.holdNow = state.now, state.now
						state.holdT = if h.big or h.dead then H.holdBig else H.hold
					end
					-- 데미지 소리: 내 타의 숫자가 뜰 때마다 한 번(사용자 2026-10-14: "출력되는 데미지는 이소리를 아주 짧게 재생합니다. 한 틱당 한번재생" —
					--  3타 기술이 한 마리에 맞으면 타타타 세 번, 세 마리에 같이 맞으면 마리마다 — 그래서 이 소리는 틈(gap)이 0이다). 다른 사람의 타는 소리 없이 숫자만(내 판단)
					--  줄마다는 짧게(다다다다) 내다가 그 타의 마지막 줄은 끝까지 낸다(사용자 2026-10-14: "데미지 출력음 다다다다 하다가 마지막 출력음은 끝까지 출력")
					if by == state.myId then
						Music.sfx("damage", last and h.proc ~= "clone") -- (분신의 타는 짧게만 — 숫자가 둘 더 떠도 소리의 꼬리가 겹쳐 커지지 않게: 2026-12-12 S733)
					end
				end
				-- 따로 나가는 타(사출기 · 장치): 그 직업의 이펙트가 날아가 닿는 순간에 숫자가 뜬다(달빛 도끼 · 표창 · 도깨비불 · 수정 조각 · 불티 · 불꽃).
				--  그 사람이 아직 화면에 없으면(방금 들어왔다) 숫자만 바로 띄운다
				if not (h.proc and (by == state.myId or ViewOpts.fx) and state.cast:proc(actorOf(by), h.proc, m, h.sx, h.sy, function()
					land(1)
				end, h)) then
					land(1)
				end
				-- 쓰러뜨린 사람의 직업 그림(리퍼: 넋 · 피가 빨려 든다 — 2026-10-31 · 되찾는 체력은 서버가 처치 때 준다)
				if h.dead and (by == state.myId or ViewOpts.fx) then
					state.cast:killed(actorOf(by), m)
				end
				-- 둘째 줄부터: stagger초 사이로 하나씩(그 사이에 장면이 바뀌었으면 띄우지 않는다)
				if #lines > 1 then
					local mobsNow = state.mobs
					for line = 2, #lines do
						task.delay((line - 1) * LINES.stagger, function()
							if state.mobs == mobsNow then
								land(line)
							end
						end)
					end
				end
				-- 표식(리븐): 졸개 머리 위에 남는다
				if h.dead then
					m.mark = 0
				elseif h.mark then
					m.mark, m.markT = h.markN or 1, h.mark -- 깊은 표식을 배운 리븐의 것은 셋까지 겹친다
				end
			end
		end
	end)
	-- 무니의 달 수정이 서고 사라진다
	state.onRoom("Crystal", function(e)
		if not state.fx then
			return
		end
		for _, id in e.gone do
			crystalGone(id)
		end
		for _, c in e.add do
			crystalAdd(c)
		end
	end)
	-- 재점화(살라맨더 4차 — 2026-11-03 사용자 "체력만 차니까 써졌는지도 구분할수가 없어서 사용되었을때 극적인 이펙트가 있어야해"): 그 자리에 분홍 불기둥(pixelfx로 만든 그림 —
	--  공방 vendor/pixelfx/src/fx/lune/sl-rekindle.js · 캐릭터 그림판 pfx_sl_rekindle) — 방의 모두가 본다. 나면 화면이 크게 흔들리고 잠깐 반전 · 머리 위에 「재점화」
	Net.OnClient("Rekindle", function(id, x, y)
		if not state.fx or typeof(x) ~= "number" or typeof(y) ~= "number" then
			return
		end
		state.fx:play("pfx_sl_rekindle", "play", x, y, 1, {})
		if state.myId ~= nil and id == state.myId and state.cast then
			state.cast.shakeA, state.cast.shakeT = math.max(state.cast.shakeA or 0, 3), math.max(state.cast.shakeT or 0, 0.45)
			state.cast.invertT = 0.08
			state.fx:float(BUFFTIP.rekindleFloat, x, y - 34, Effects.PINK, 1.2)
		end
	end)
	-- 같은 방의 누가 탄 채 대쉬를 썼다(2026-11-03): 그 사람이 내달리는 동안(그 탈것의 거리 ÷ 빠르기) 탈것 · 탄 영웅의 잔상(othersView가 그린다 — 내 것과 같은 그림)
	Net.OnClient("RideDashed", function(id, _x, _y, _dir)
		local o = state.others and state.others.list[id]
		local m = o and o.rv and o.rv.rideId and RideView.MOUNT[o.rv.rideId] -- (그 사람이 탄 탈것 — othersView의 rv)
		local d = (m and m.dash) or RIDE_DATA.mountDash
		if o then
			o.rideDashTo = state.now + d.dist / d.speed + 0.1 -- (자리가 조금 늦게 따라오는 만큼 0.1초 더)
		end
	end)
	-- 피했다(리븐의 날랜 몸)
	Net.OnClient("Dodge", function(what)
		if state.fx then
			if what == "shield" then
				state.fx:float("보호막", state.body.x, state.body.y - 30, Effects.MINT, 0.9) -- 수정 방벽의 보호막이 막았다(2026-12-03)
				return
			end
			state.fx:float("회피", state.body.x, state.body.y - 30, Effects.MINT, 0.9)
			state.blink = RULES.invuln
		end
	end)
	-- 보스의 기믹(2026-10-28 셋째 보스전 「불씨 도둑 두목」 — 서버 sim/thiefgim.luau): 폭탄 · 단지 · 되찾은 불씨 · 연막 · 갈고리를 그린다(thiefView.luau — 한도라 여기서 부른다)
	Net.OnClient("Gim", function(e)
		if not state.boss or not state.cast or typeof(e) ~= "table" then
			return
		end
		-- 넷째 보스전 「용암 거인」(2026-11-04 — sim/lavagim.luau): 혹 · 끓는 바닥 · 움켜쥐기 · 사람마다의 자리 · 심장(lavaView.luau)
		local lead = state.boss.list[1]
		local LG = lead and lead.m.def.story and lead.m.def.story.gimmick
		if LG and LG.mod == "lava" then
			local LV = require(script.Parent.lavaView)
			if not state.lava or state.lava.bv ~= state.boss then
				state.lava = LV.new(state.boss, {
					me = state.myId,
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.PINK, 1.4)
						end
					end,
					dim = function(a: number, t: number)
						local c = state.cast
						c.dimA, c.dimT, c.dimLife = a, t, t
					end,
					heroPos = function(id)
						if id == state.myId and state.body then
							return state.body.x, state.body.y
						end
						local o = state.others and state.others.list[id]
						if o then
							return o.x, o.y
						end
						return nil, nil
					end,
					hold = function(x: number?, y: number?, t: number?) -- 쥔 주먹의 자리에 묶인다(아래 걸음에서 — 놓이면 nil)
						state.held = if x then { x = x, y = y, till = os.clock() + (t or 4) } else nil
					end,
				})
			end
			LV.event(state.lava, e)
			return
		end
		-- 서버가 고른 자리(사람마다 · 가장 먼 사람 · 방 곳곳 — 2026-12-02: 용암 거인 밖의 보스도 · 종지기 자명종 · 묵은 세머리 · 잠든 첫 용): 그 자리에 장판을 그린다
		if e.k == "spots" then
			state.boss:ownSpots(e)
			return
		end
		-- 쌍둥이 보스(2026-11-14 「쌍둥이 수문장」 — sim/twingim.luau): 홀로 남은 쪽의 시계 · 일으켜 세우기(twinView.luau)
		if LG and LG.mod == "twin" then
			local TW = require(script.Parent.twinView)
			if not state.twin or state.twin.bv ~= state.boss then
				state.twin = TW.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.MINT, 1.6)
						end
					end,
				})
			end
			TW.event(state.twin, e)
			return
		end
		-- 종지기(2026-11-14 — sim/clockgim.luau): 시계 속에 숨음 · 태엽 상자 · 떨어짐 · 되찾음(clockView.luau)
		if LG and LG.mod == "clock" then
			local CV = require(script.Parent.clockView)
			-- (2026-11-19 검토 ③: state.clock은 화면의 걸음 시계(수)다 — 같은 이름에 종지기의 화면을 담아 「수에서 bv를 읽는다」 오류로 이 보스의 기믹 그림이 하나도 뜨지 않았다. 따로 clockView에)
			if not state.clockView or state.clockView.bv ~= state.boss then
				state.clockView = CV.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					-- 잔상을 그릴 사람들(2026-11-27 「거꾸로 도는 바늘」 — 나와 같은 방의 다른 사람)
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			CV.event(state.clockView, e)
			return
		end
		-- 묵은 용(2026-11-14 — sim/headsgim.luau): 세 머리 꺾기 · 쓰러짐 · 다시 섬(headsView.luau)
		if LG and LG.mod == "heads" then
			local HV = require(script.Parent.headsView)
			if not state.heads or state.heads.bv ~= state.boss then
				state.heads = HV.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.MINT, 1.6)
						end
					end,
				})
			end
			HV.event(state.heads, e)
			return
		end
		-- 얼어붙은 검은 발톱(2026-12-03 — sim/frostgim.luau): 화톳불 추위 · 얼음 감옥 · 얼어붙음(frostView.luau)
		if LG and LG.mod == "frost" then
			local FV = require(script.Parent.frostView)
			if not state.frost or state.frost.bv ~= state.boss then
				state.frost = FV.new(state.boss, {
					words = LG.words,
					fires = LG.cold and LG.cold.fires,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.MINT, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
					-- 내가 얼음 감옥에 갇혔다: 그 자리에 묶이고(용암 거인의 움켜쥐기와 같은 held) 기술을 쓰지 못한다(skillsLocked — 서버도 받지 않는다)
					iced = function(t: number, x: number?, y: number?)
						if t > 0 and state.body then
							state.held = { x = x or state.body.x, y = y or state.body.y, till = os.clock() + t }
							state.icedTill = os.clock() + t
						else
							if state.icedTill then
								state.held = nil
							end
							state.icedTill = nil
						end
					end,
					-- 내가 얼어붙었다: 걸음이 느려진다(아래 걸음의 input.speed)
					chill = function(t: number)
						state.chillTill = if t > 0 then os.clock() + t else nil
					end,
				})
			end
			FV.event(state.frost, e)
			return
		end
		-- 모래에 묻힌 검은 꼬리(2026-12-03 — sim/sandgim.luau): 마르는 샘 · 검은 모래 표식(sandView.luau)
		if LG and LG.mod == "sand" then
			local SDV = require(script.Parent.sandView)
			if not state.sand or state.sand.bv ~= state.boss then
				state.sand = SDV.new(state.boss, {
					words = LG.words,
					stones = LG.spring and LG.spring.stones,
					r = LG.spring and LG.spring.r,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			SDV.event(state.sand, e)
			return
		end
		-- 깨어난 검은 뿔(2026-12-10 S710 — sim/rootgim.luau): 뿌리 다시 감기 · 붉은 낙인(rootView.luau)
		if LG and LG.mod == "root" then
			local RTV = require(script.Parent.rootView)
			if not state.root or state.root.bv ~= state.boss then
				state.root = RTV.new(state.boss, {
					words = LG.words,
					sprouts = LG.bind and LG.bind.sprouts,
					r = LG.bind and LG.bind.r,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.PINK, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			RTV.event(state.root, e)
			return
		end
		-- 풀려난 검은 날개(2026-12-11 S719 — sim/winggim.luau): 폭풍의 눈 · 검은 깃 바람길(wingView.luau)
		if LG and LG.mod == "wing" then
			local WGV = require(script.Parent.wingView)
			if not state.wing or state.wing.bv ~= state.boss then
				state.wing = WGV.new(state.boss, {
					words = LG.words,
					me = state.myId,
					span = function(): (number, number)
						local sc = SCENES.scenes[state.sceneKey]
						return 32, ((sc and sc.w) or 56) * 16 - 32 -- (방의 안쪽 — sim/bosspat.luau BossPat.bounds와 같다)
					end,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.PINK, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			WGV.event(state.wing, e)
			return
		end
		-- 늙은 모래고래 · 발굴단의 모래 거상(2026-12-04 S625 — sim/whalegim.luau · sim/cartgim.luau): 막히는 숨구멍 · 모래 수레꾼(whaleView.luau · cartView.luau)
		if LG and (LG.mod == "whale" or LG.mod == "cart") then
			local whale = LG.mod == "whale"
			local V = require(if whale then script.Parent.whaleView else script.Parent.cartView)
			local cur = if whale then state.whale else state.cartView
			if not cur or cur.bv ~= state.boss then
				cur = V.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
					add = function(id)
						local m = state.mobs and state.mobs.mobs[id]
						if not m then
							return nil
						end
						return { x = m.x or 0, y = (m.info and m.info.y) or 0, dir = m.dir or 1, alive = m.state ~= "dead" and m.state ~= "gone" }
					end,
				})
				if whale then
					state.whale = cur
				else
					state.cartView = cur
				end
			end
			V.event(cur, e)
			return
		end
		-- 잠든 첫 용(2026-11-14 — sim/sealgim.luau): 만월의 숨 · 열린 심장 · 봉인(sealView.luau)
		if LG and LG.mod == "seal" then
			local SV = require(script.Parent.sealView)
			if not state.seal or state.seal.bv ~= state.boss then
				state.seal = SV.new(state.boss, {
					words = LG.words,
					every = LG.moon and LG.moon.every,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							state.fx:float(text, x, y, Effects.MINT, 1.6)
						end
					end,
					-- 검은 핏줄을 그릴 사람들(2026-11-27 「검은 맥박」 — 나와 같은 방의 다른 사람)
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			SV.event(state.seal, e)
			return
		end
		local TV = require(script.Parent.thiefView)
		if not state.thief or state.thief.bv ~= state.boss then
			local first = state.boss.list[1]
			local G = first and first.m.def.story and first.m.def.story.gimmick
			state.thief = TV.new(state.boss, {
				me = state.myId,
				words = G and G.words,
				float = function(text: string, x: number, y: number)
					if text ~= "" then
						state.fx:float(text, x, y, Effects.PINK, 1.2)
					end
				end,
				dim = function(a: number, t: number)
					local c = state.cast
					c.dimA, c.dimT, c.dimLife = a, t, t
				end,
				body = function()
					return state.body
				end,
			})
		end
		TV.event(state.thief, e)
	end)
	-- 갈고리에 끌려왔다(불씨 도둑 두목의 낚아채기): 서버가 정한 자리로 — 쓰던 기술은 끊긴다
	Net.OnClient("Pull", function(x)
		if state.body and typeof(x) == "number" then
			state.body.x = x
			state.body.vx = 0
			state.skill = nil
		end
	end)
	-- 서버가 내 자리를 바로잡는다(너무 멀리 간 자리 보고를 받지 않았다)
	Net.OnClient("Warp", function(x, y, hop)
		if state.body and typeof(x) == "number" and typeof(y) == "number" then
			-- 간이 포탈(hop — 2026-11-09 사용자 "이미지가 전부 리로드되지않았는데 넘어갈때 … 짧게 페이드아웃을 넣거나 전부로드시키는방안이필요해"):
			--  짧게 막을 치고(0.1초) 그 뒤에서 옮긴 다음, 화면의 그림이 다 불러와질 때까지(길어야 1.5초) 기다렸다 걷는다(0.15초). 맵을 옮기는 중이면 막 없이 옮기기만
			if hop == true and not sceneRunning then
				state.portalCalm = os.clock() + 1.6
				task.spawn(function()
					state.busy = true
					Curtain.cover(0.1)
					if sceneRunning then
						return -- (2026-12-12 S735) 막을 치는 사이에 다른 맵으로 옮겨지기 시작했다: 자리 · 막 · 조작은 맵을 옮기는 쪽이 맡는다
					end
					if state.body then
						state.body.x, state.body.y, state.body.vx, state.body.vy = x, y, 0, 0
						P.unstick(SCENES.scenes[state.sceneKey], state.body)
						state.body.climb, state.push = nil, nil
						state.sentX = -1
					end
					RunService.Heartbeat:Wait() -- (카메라가 새 자리로 간 뒤에 그림을 센다)
					pcall(Curtain.load, { Stage.gui }, 1.5)
					if sceneRunning then
						return -- (그림을 기다리는 사이에 — 전에는 여기서 막을 걷어, 맵이 그려지기도 전에 화면이 드러나고 움직일 수 있었다)
					end
					Curtain.lift(0.15)
					state.portalCalm = os.clock() + 1
					Input.flush()
					state.busy = false
				end)
				return
			end
			state.body.x, state.body.y, state.body.vx, state.body.vy = x, y, 0, 0
			P.unstick(SCENES.scenes[state.sceneKey], state.body) -- 되돌려 준 자리가 땅 속이면 꺼낸다(2026-10-21 — 폰에서 끼임)
			state.body.climb = nil -- 사다리를 잡고 있었으면 놓는다(그대로면 다음 장에 사다리로 끌려가 서버와 엇갈렸다 — 2026-10-18 검토)
			state.body.lift, state.body.fly, state.body.cloud, state.body.through, state.body.early = nil, nil, nil, nil, nil -- 바람도 놓는다(그대로면 옮겨진 자리에서 날던 쪽으로 더 밀려갔다 — 2026-12-13 S741)
			state.push = nil -- 밀려나는 중 · 스킬이 몸을 밀고 나가는 중이면 멈춘다(그대로면 다시 멀어져 한 번 더 되돌려졌다 — 2026-10-18 검토)
			if state.skill then
				state.skill.imp = nil
			end
			state.sentX = -1
		end
	end)
	-- 누군가의 회복 스킬로 체력이 찼다(달빛 치유): 머리 위에 민트색 숫자
	Net.OnClient("Healed", function(amount, mote)
		if state.fx and typeof(amount) == "number" then
			state.fx:number(amount, state.body.x, state.body.y - 22, Effects.MINT)
		end
		-- 무니 「가호」의 달빛 방울(2026-11-19 검토 ②): 치유받은 내 몸에서 방울이 떠오른다 — 킷의 onHit에 적어 둔 그림은 부르는 곳이 없어 보이지 않았다
		if typeof(mote) == "string" and state.actor and state.body and ViewOpts.fx then
			pcall(function()
				state.actor.g.play(mote, "play", state.body.x, state.body.y, 1, {}) -- mooni grace heals (2026-11-20): the healed ally sees the heal's own sprite on itself (moonflower / rising rings)
			end)
		end
		if mote == true and state.actor and state.body and ViewOpts.fx then
			pcall(function()
				local fx, tone = state.actor.g.fx, Cast.tone("mint")
				fx.rise(state.body.x, state.body.y, 5, tone, { w = 14, life = 0.8 })
				fx.ring(state.body.x, state.body.y, 2, 16, tone, { life = 0.3 })
			end)
		end
	end)
	-- 스킬의 다시 쓰기가 바뀌었다(종결이 적을 쓰러뜨리면 바로 다시 쓴다)
	Net.OnClient("Cool", function(skillId, left)
		if typeof(skillId) == "string" then
			state.cds[skillId] = state.clock + (tonumber(left) or 0)
		end
	end)
	Net.OnClient("Hurt", function(e)
		state.fx:number(e.dmg, state.body.x, state.body.y - 22, Effects.HURT) -- 머리 바로 위에서 뜬다(졸개의 숫자가 발밑에서 16 위인 것과 같은 느낌) · 맞는 소리는 없다(사용자 2026-10-14)
		if not e.soft then -- (soft = 검은 맥박이 핏줄로 마셨다 — 맞은 것이 아니라 무적 틈이 없다: 깜박이지 않는다 · 2026-11-27)
			state.blink = RULES.invuln
			if not state.skill then
				state.hurtT = 0.25 -- 기술을 쓰는 중이 아니면 맞는 동작을 잠깐 보인다
			end
		end
		if e.dead then
			state.dead = true
			state.deadT = 0
			state.seqRun, state.skillBuf = nil, nil -- 쓰던 시퀀스 · 미리 눌러 둔 기술은 여기서 끝난다(2026-12-12 S735: 쓰러진 동안은 아래의 「쓰러지면 멈춘다」까지 가지 않아, 일어나자마자 남은 버프가 이어서 나갔다)
			-- (2026-11-19 검토 ③: 열린 창 · 룬 해방 판도 닫는다 — 지도 · 스킬 창처럼 넓은 창(층 150)이 「마을로 돌아가기」 상자(HUD의 층 100)를 가렸고, 쓰러진 동안은 창의 키도 듣지 않아 × 를 눌러야 했다)
			for _ = 1, 12 do
				if not Windows.closeTop() then
					break
				end
			end
			pcall(function()
				require(script.Parent.runeView).closePrompt()
			end)
			pcall(function()
				require(script.Parent.ui.countBox).hide() -- 상점의 개수 상자(어두운 막이 「마을로 돌아가기」 상자 위에 남았다 — 검토 ⑤)
			end)
			if Talk.npc and Talk.npc ~= Talk.CINE then
				Talk.close() -- 대화창이 떠 있으면 닫는다(대화창이 늘 보이는 화면을 가려 쓰러진 상자가 보이지 않았다 — 2026-10-18 검토)
			end
			state.skill = nil
			-- 서버가 아는 쓰러진 자리(x, y)와 멀면 그리로(2026-12-13 S743): 순간이동하며 베는 스킬 도중이면 화면이 앞서 가 있을 수 있다 — 그대로 두면 다른 사람에게는 비석이 딴 데 서고,
			--  제자리 소생을 받은 뒤 첫 자리 보고에서 도로 튕겼다
			if typeof(e.x) == "number" and typeof(e.y) == "number" and math.abs(state.body.x - e.x) > 40 and not P.solidBox(SCENES.scenes[state.sceneKey], e.x, e.y) then
				state.body.x, state.body.y, state.body.vx, state.body.vy = e.x, e.y, 0, 0
			end
			state.body.climb, state.push = nil, nil -- 사다리 위에서 쓰러지면 비석이 공중에 남지 않게(2026-10-18 검토)
			state.fx:float("쓰러졌다", state.body.x, state.body.y - 46, Effects.PINK, 2.2)
			Music.sfx("gameover") -- 효과음(배경 음악은 줄이지 않는다 — 사용자 2026-10-14: 사망 징글은 없다)
		end
	end)
	Net.OnClient("Gain", function(e)
		-- 이미 Lv.200이었다(이번에 오른 레벨이 없고 지금 상한): 경험치는 들어오지 않았다(Hero.gainXp) — 「+숫자」 · 획득 기록의 경험치를 띄우지 않는다(2026-12-11 S721 — 그 전에는 잡을 때마다 떴다)
		local capped = e.ups == 0 and typeof(e.level) == "number" and e.level >= require(lune.config.numbers).LEVEL_CAP
		if not capped and e.xp > 0 then
			state.fx:float("+" .. e.xp, state.body.x, state.body.y - 34, Effects.MINT)
		end
		GainLog.xp(if capped then 0 else e.xp)
		if typeof(e.money) == "number" and e.money > 0 then
			GainLog.money(e.money) -- 퀘스트 · 일일 의뢰 · 토벌 보상의 달돈(2026-10-18)
		end
		if typeof(e.dust) == "number" and e.dust > 0 then
			GainLog.dust(e.dust)
		end
		if e.ups > 0 then
			GainLog.level(e.level)
			-- 레벨 업 연출(2026-10-18): 화면 위쪽 가운데의 큰 알림 + 캐릭터 둘레의 빛(전에는 머리 위 글씨와 소리뿐이었다)
			Guide.banner(("레벨 업! Lv.%d"):format(e.level), nil, 2.5)
			if state.cast and state.actor then
				state.cast:levelUp(state.actor)
			end
			-- (머리 위의 「레벨 업! Lv.N」 글은 뺐다 — 2026-12-10 S703: 새 효과의 「LEVEL UP!」 글자와 같은 높이에 겹쳤다 · 레벨은 위쪽 가운데의 알림이 보인다 · 시험 탭에도 없다)
			if state.me and state.me.burnOn and (e.ups or 0) >= 2 then
				state.fx:float(require(lune.sim.winter).WORDS.burnUp, state.body.x, state.body.y - 100, Effects.MINT, 1.8) -- 달빛 버닝의 덤 레벨(2026-11-24 겨울 이벤트) · 2026-12-10: 「LEVEL UP!」 글자 위로(전에는 62 — 글자에 겹쳤다)
			end
			Music.jingle("victory")
			-- 레벨이 올라 가방의 장비를 낄 수 있게 되었으면 가방 단추의 노란 점(2026-12-02 전면 점검 — 그 전: 다음에 무언가 주워 Bag이 와야 켜졌다) · 새 레벨(Self)이 온 뒤에 센다
			task.delay(0.5, function()
				if state.bag and state.betterNew and not Windows.isOpen("bag") then
					Hud.markMenu("bag", #Bag.fullTabs(state.bag) > 0 or state.betterNew(state.bag))
					phoneMark()
				end
			end)
			if e.level >= Daily.FROM then
				if e.level - e.ups < Daily.FROM then
					Guide.banner(Daily.WORDS.open, Daily.WORDS.openHint, 6) -- Lv.10: 「일일 의뢰가 열렸다」
				end
				if state.fetchDaily then
					state.fetchDaily()
				end
			end
		end
	end)
	state.onRoom("DropAdd", function(d)
		if state.fx then
			state.fx:addDrop(d)
		end
	end)
	state.onRoom("DropGone", function(id, taker, amount, paid)
		local d = state.fx and state.fx:removeDrop(id)
		-- paid = 함께 받은 사람들(보상의 방의 달가루 · 달돈 덩이는 누가 주워도 받을 사람 모두에게 — 2026-10-28): 나도 받았으면 내가 주운 것처럼 알린다
		if d and taker ~= myId and typeof(paid) == "table" and table.find(paid, myId) then
			taker = myId
		end
		if d and taker == state.myId then
			Music.sfx(if d.kind == "gear" or d.kind == "quest" or d.kind == "goods" then "pick" else "coin") -- 내가 주웠다
		end
		if d and taker == myId then
			if d.kind == "gear" then
				state.fx:float(ItemCell.label(d.item), d.x, d.y - 18, ItemCell.color(d.item), 1.6)
				GainLog.item(ItemCell.label(d.item), ItemCell.color(d.item))
			elseif d.kind == "quest" or d.kind == "goods" then
				state.fx:float("+" .. tostring(if typeof(amount) == "number" and amount > 1 then amount else 1) .. " " .. tostring(d.name), d.x, d.y - 18, if d.kind == "quest" then Effects.GOLD else Effects.MINT, 1.2) -- 퀘스트의 물건은 노랑 · 재료와 물약은 민트(보상의 방의 덩이는 그 수 — 2026-10-28)
				GainLog.item(tostring(d.name), if d.kind == "quest" then Ui.COLOR.gold else nil)
			elseif d.kind == "dust" then
				state.fx:float("+" .. Format.short(amount) .. " 달가루", d.x, d.y - 18, Effects.MINT)
				GainLog.dust(amount or 0)
			else
				state.fx:float("+" .. Format.short(amount) .. " 달돈", d.x, d.y - 18, Effects.GOLD)
				GainLog.money(amount or 0)
			end
		end
	end)
	-- 같은 맵의 다른 사람들: 이름표 · 자리 · 기술
	Net.OnClient("Who", function(key, roster)
		-- 내 펫 · 탈것(서버가 정한 것 — 펫을 꺼냈다 · 탔다 · 기술을 써서 내렸다)
		for _, w in roster do
			if w.id == state.myId then
				local pets = if typeof(w.pets) == "table" then w.pets elseif w.pet then { w.pet } else {} -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
				local changed = table.concat(state.myPets or {}, ",") ~= table.concat(pets, ",") or state.myRide ~= (w.ride or nil) or state.mySkin ~= (w.wskin or nil)
				state.myPet, state.myRide = w.pet or nil, w.ride or nil
				state.myPets = pets
				state.mySkin = w.wskin or nil -- 장착한 캐시 무기(2026-10-23)
				state.myDskin = w.dskin or nil -- 장착한 데미지 스킨(2026-10-29)
				state.myBubble = w.bubble or nil -- 장착한 말풍선 꾸밈(2026-11-07)
				state.myNtag = w.ntag or nil -- 장착한 이름표 테두리(2026-11-10)
				if state.tag then
					Ui.tagSkin(state.tag, state.myNtag)
				end
				if state.sprite then
					state.sprite:setLook(state.lookOf(state.me and state.me.look))
				end
				if state.ride then
					state.ride:setPets(state.myPets)
					state.ride:setRide(state.myRide)
				end
				if changed and state.me then
					Windows.refresh(state.me) -- 가방의 캐시 탭(꺼내 둔 펫 · 타는 탈것의 점)
				end
			end
		end
		if key == state.sceneKey and state.others then
			local before = {}
			for id in state.others.list do
				before[id] = true
			end
			state.others:setWho(roster)
			-- 맵을 떠난 사람의 효과(영혼 · 수정 · 열기 · 버프의 모습)를 걷는다(2026-10-18 검토: 남아서 그 자리에 계속 그려졌다)
			if state.cast then
				for id in before do
					if not state.others.list[id] and id ~= state.myId then
						state.cast:drop(id)
					end
				end
			end
			Windows.refresh(state.me)
		elseif key ~= state.sceneKey then
			state.whoNext = { key = key, roster = roster } -- (2026-12-12 S735) 옮겨 가는 맵의 명단이 막이 닫히는 사이에 먼저 왔다: 그 맵을 그릴 때 쓴다 — 전에는 버려서, 그 사이에 들어온 사람이 다음 명단까지 보이지 않았다
		end
	end)
	-- 마을의 축포 상자에서 누군가 불꽃을 쏘았다(2026-11-10 — 같은 맵 모두 · 같은 씨앗)
	Net.OnClient("Fireworks", function(key, x, y, seed)
		state.fireRoom = { key = key, at = os.clock() }
		if key == state.sceneKey and state.ambient then
			state.ambient.burst(x, y, seed)
		end
	end)
	-- 마을 눈싸움(2026-11-28 — client/lune/snowFight.luau): 든 수 · 남이 던진 눈덩이 · 맞은 자리
	require(script.Parent.snowFight).init(Net, function()
		return state
	end, Effects)
	-- 산타 레이드(2026-12-02 — client/lune/santaView.luau): 산타의 판 · 산타가 던진 눈덩이(던진 사람 -1)면 던지는 자세
	Net.OnClient("Santa", function(key, snap)
		require(script.Parent.santaView).snap(key, snap)
	end)
	require(script.Parent.snowFight).onSantaThrow = function()
		require(script.Parent.santaView).threw()
	end
	Net.OnClient("Heroes", function(key, list)
		if key == state.sceneKey and state.others then
			state.others:apply(list, state.now)
		end
	end)
	-- 리퍼의 소환수(2026-12-01 — 서버 world.luau sendSums): 그 사람(나도)의 소환수를 이 표에 맞춘다(없는 것은 세우고 · 표에 없는 것은 거둔다 — kits/reaper.luau syncSums)
	Net.OnClient("Sums", function(id, view)
		if not state.cast or typeof(view) ~= "table" then
			return
		end
		local a = nil
		if state.myId ~= nil and id == state.myId then
			a = state.actor
			state.sums, state.sumsAt = view, state.now -- 버프 줄에 남은 초(paintBuffs — 2026-12-01 밤 S570)
		else
			local o = state.others and state.others.list[id]
			a = if o then state.cast:actor(id, o.class, false) else nil
		end
		if a and a.kit and a.kit.syncSums then
			a.kit.syncSums(a.g, view)
		end
	end)
	-- 방의 누군가에게 걸린 버프가 바뀌었다: 그 사람의 몸에 버프의 모습이 보인다
	Net.OnClient("Buffs", function(id, list)
		local o = state.others and state.others.list[id]
		if o and state.cast then
			state.cast:setBuffs(state.cast:actor(id, o.class, false), list)
		end
	end)
	Net.OnClient("Act", function(id, skillId, seg, x, y, dir, lv, hot, mode) -- hot = 살라맨더의 강화판으로 쓴 판(2026-11-04) · mode = 사출기의 모습(0 · 1 켬 · 2 끔 — 2026-11-19)
		-- 그 사람의 사출기(무니의 모드): 킷이 g.toggle · g.sk(사출기)로 갈라 그린다 — 「달빛 세례」(가호)와 레이저(검)가 다른 사람의 화면에서도 맞게
		if typeof(mode) == "number" and state.cast and ViewOpts.fx then
			local o = state.others and state.others.list[id]
			local a = if o then state.cast:actor(id, o.class, false) else nil
			if a then
				a.toggle = mode == 1
				if a.kit and typeof(a.kit.toggle) == "string" then
					a.skills[a.kit.toggle] = if mode > 0 then math.max(1, a.skills[a.kit.toggle] or 0) else nil
				end
			end
		end
		-- 다른 사람이 버프를 건다 · 설치 · 소환을 놓는다(바로 놓이는 것): 그 순간의 이펙트
		if Buffs.instant(skillId) or (COMBAT.placed[skillId] and COMBAT.placed[skillId].cast == "instant") then
			local o = state.others and state.others.list[id]
			if o and state.cast and ViewOpts.fx then -- 다른 사람의 스킬 효과(설정의 「화면」에서 끌 수 있다 — 2026-10-18)
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:instant(a, skillId)
			end
			return
		end
		-- 2~4차의 스킬 가운데 쓰는 동작이 없는 것(열 방출)
		if COMBAT.cast[skillId] and Kitset.skill(skillId) and Kitset.skill(skillId).instant then
			local o = state.others and state.others.list[id]
			if o and state.cast and ViewOpts.fx then -- 다른 사람의 스킬 효과(설정의 「화면」에서 끌 수 있다 — 2026-10-18)
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:instant(a, skillId)
			end
			return
		end
		if state.others then
			state.others:act(id, skillId, seg, x, y, dir, state.now)
			-- 그 사람의 기술의 이펙트(이동기는 othersView가 잔상 · 속도선을 낸다)
			local o = state.others.list[id]
			local def = COMBAT.skills[skillId] or COMBAT.cast[skillId]
			if o and def and def.type ~= "move" and state.cast and ViewOpts.fx then
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:start(a, skillId, seg, lv or 0, hot == true)
			end
		end
	end)
	-- 파티
	Net.OnClient("PartyInfo", function(info)
		state.party = info
		table.clear(state.partySet)
		for _, m in info.members do
			state.partySet[m.id] = true
		end
		PartyHud.set(info, state.myId, state.sceneKey)
		Windows.refresh(state.me)
	end)
	-- 길드(2026-11-24): 화면을 다시 읽는다 · 일을 부탁한다 · 초대를 묻는 상자 · 내 길드가 바뀌었다는 소식
	state.guildFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Guild", "view", nil, nil)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if state.guild then state.guild.why else nil -- (물어본 대답은 까닭이 없다 — 앞의 까닭을 남긴다)
				state.guild = res.view
				require(script.Parent.guildHouse).set(state.guild)
				Windows.refresh(state.me)
			end
		end)
	end
	-- 기다리는 동안(2026-11-24 밤 — 사용자: "누르고 한번더 뜨고 아무 피드백이 없으니까 한번더만 계속누르고 문제만 생기잖아 로딩창을 넣던가 해야될거아니야 아예 말자체가 안되는 ux 잖아"):
	--  서버의 일(길드 문서를 읽고 쓴다 — 몇 초 걸릴 수 있다)을 기다리는 동안 state.guildBusy = 길드 창을 덮는 글(「길드 하우스를 여는 중…」) — 그동안의 누름은 받지 않는다.
	--  대답이 오면 걷고, 안 됐으면 까닭을 화면 아래의 알림으로도 띄운다(전에는 창 맨 아래의 붉은 줄뿐이라 놓치기 쉬웠다). BUSY_MAX초가 지나도 대답이 없으면 걷고 알린다
	local GWW = require(lune.data["guildwar.generated"]).words
	local BUSY_MAX = 12
	local function guildBusy(text: string)
		local mine = { text = text, at = os.clock() }
		state.guildBusy = mine
		Windows.refresh(state.me)
		task.delay(BUSY_MAX, function()
			if state.guildBusy == mine then
				state.guildBusy = nil
				Guide.toast(GWW.slow, "bad")
				Windows.refresh(state.me)
			end
		end)
		return mine
	end
	local GUILD_BUSY = { house = GWW.busyHouse, enter = GWW.busyGoHouse, create = GWW.busyCreate }
	state.guildDo = function(action: string, a: any, b: any)
		if state.guildBusy then
			return false -- 앞의 일을 기다리는 중
		end
		if state.dead then
			Guide.toast("쓰러져 있다", "bad") -- 서버는 쓰러진 사람의 길드 일에 대답하지 않는다(guild.luau onRemote의 alive) — 그 전에는 「처리하지 못했다」만 떠 까닭을 알 수 없었다(S722)
			return false
		end
		local mine = guildBusy(GUILD_BUSY[action] or GWW.busyOther)
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Guild", action, a, b)
			if state.guildBusy == mine then
				state.guildBusy = nil
			end
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if res.ok then nil else res.why
				state.guild = res.view
				require(script.Parent.guildHouse).set(state.guild)
				if res.why then
					Guide.toast(res.why, if res.ok then nil else "bad")
				end
			else
				Guide.toast(GWW.fail, "bad")
			end
			Windows.refresh(state.me)
		end)
	end
	-- 길드 보스 · 랭킹 · 스킬 · 직급(2026-11-24 저녁 — 패킷 GuildWar · ui/guildWarTabs.luau): 판을 읽는다 · 일을 부탁한다(랭킹의 판도 같은 길 — "rank")
	state.warFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "GuildWar", "view", nil, nil)
			if ok and typeof(res) == "table" then
				state.war = if typeof(res.war) == "table" then res.war else nil
				Windows.refresh(state.me)
			end
		end)
	end
	state.warDo = function(action: string, a: any, b: any)
		local mine = nil
		if action ~= "rank" then -- (랭킹의 판을 읽는 것은 덮지 않는다 — 판 자리에 「…」가 뜬다)
			if state.guildBusy then
				return -- 앞의 일을 기다리는 중
			end
			if state.dead then
				Guide.toast("쓰러져 있다", "bad") -- (길드 일과 같다 — 서버 guildWar.luau onRemote의 alive · S722)
				return
			end
			mine = guildBusy(if action == "enter" then GWW.busyEnter else GWW.busyOther)
		end
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "GuildWar", action, a, b)
			if mine and state.guildBusy == mine then
				state.guildBusy = nil
			end
			if mine and not (ok and typeof(res) == "table") then
				Guide.toast(GWW.fail, "bad")
				Windows.refresh(state.me)
			end
			if ok and typeof(res) == "table" then
				state.war = if typeof(res.war) == "table" then res.war else nil
				if typeof(res.board) == "table" then
					state.warBoard = res.board
				end
				if action ~= "rank" then
					state.warWhy = if res.ok then nil else res.why
					if res.why then
						Guide.toast(res.why, if res.ok then nil else "bad") -- (안 된 까닭도 알림으로 — 2026-11-24 밤)
					end
					if res.ok and action == "enter" then
						Windows.close("guild") -- 수호목의 빈터로 들어갔다
					end
				end
				Windows.refresh(state.me)
			end
		end)
		return true -- 서버에 보냈다
	end
	Net.OnClient("GuildAsk", function(ask)
		require(script.Parent.guildAsk).show(Hud.root, ask, function(answer: string)
			return state.guildDo(answer)
		end)
	end)
	-- 친구 · 귓속말(2026-11-27 — ui/friendWindow.luau · 서버 modules/friend.luau): 화면을 다시 읽는다 · 일을 부탁한다 · 받은 친구 신청 · 내 목록이 바뀌었다는 소식 · 귓속말 채널
	state.friendFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Friend", "view", nil)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if state.friend then state.friend.why else nil
				state.friend = res.view
				Windows.refresh(state.me)
			end
		end)
	end
	state.friendDo = function(action: string, a: any, done: any)
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Friend", action, a)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				-- 친구 신청 상자(2026-11-28): 안 된 까닭은 상자 안에 보인다 — 창 아래의 빨간 줄 · 알림은 띄우지 않는다
				local inBox = action == "send" and typeof(done) == "function"
				res.view.why = if res.ok or inBox then nil else res.why
				state.friend = res.view
				if res.why and (res.ok or not inBox) then
					Guide.toast(res.why, if res.ok then nil else "bad")
				end
				Windows.refresh(state.me)
			end
			if typeof(done) == "function" then
				local good = ok and typeof(res) == "table" and res.ok == true
				pcall(done, good, if ok and typeof(res) == "table" and typeof(res.why) == "string" then res.why else nil)
			end
		end)
	end
	-- 받은 친구 신청(2026-11-28 — 어느 서버에서 보냈든 · 접속하지 않은 동안 온 것은 들어온 뒤에): 화면 위의 「수락 · 거절」 상자(friendAsk.luau) + 채팅 알림
	Net.OnClient("FriendAsk", function(a)
		if typeof(a) ~= "table" or typeof(a.name) ~= "string" then
			return
		end
		local FW = require(script.Parent.ui.friendWindow)
		local FWORDS = require(lune.data["ui.generated"]).friend.words
		Chat.note(FW.fill(FWORDS.askNote, a.name))
		require(script.Parent.friendAsk).show(Hud.root, a, function(answer: string, key: string)
			state.friendDo(answer, key)
		end)
		state.friendFetch() -- (창이 열려 있으면 받은 신청이 바로 뜬다 · 닫혀 있어도 다음에 열 때를 위해)
	end)
	Net.OnClient("FriendPing", function()
		state.friendFetch() -- (받은 신청 · 보낸 신청 · 목록이 바뀌었다 — 창을 아직 열지 않았어도 읽어 둔다: 메뉴의 점 · 다음에 열 때)
	end)
	Chat.openWhisper = function(name: string)
		local ok, res = pcall(Net.Invoke, "Friend", "whisper", name)
		if ok and typeof(res) == "table" and res.ok and typeof(res.channel) == "string" then
			return res.channel, (if typeof(res.to) == "string" then res.to else name), nil
		end
		return nil, nil, if ok and typeof(res) == "table" and typeof(res.why) == "string" then res.why else nil
	end
	Net.OnClient("GuildPing", function()
		if state.guild then
			state.guildFetch() -- (길드 창을 한 번이라도 열었으면 — 열려 있는 창이 다시 그려진다)
			if Windows.isOpen("guild") then
				state.warFetch() -- 보스 · 스킬 · 직급의 판도(2026-11-24 저녁)
			end
		end
	end)
	Net.OnClient("PartyAsk", function(ask)
		PartyHud.ask(ask)
	end)
	-- 이 서버의 사람들(2026-11-21 — 파티 창이 열려 있는 동안 5초마다 묻는다: 아래 LuneFrame)
	Net.OnClient("PartyWho", function(list)
		if typeof(list) == "table" then
			state.serverWho = list
			if Windows.isOpen("party") then
				Windows.refresh(state.me)
			end
		end
	end)
	-- 파티 찾기(2026-11-05): 내 방이 바뀌었다(신청 · 수락 · 거절 · 닫힘 · 입장 — 서버가 먼저 보낸다)
	Net.OnClient("FinderView", function(v)
		if typeof(v) == "table" then
			v.why = nil
			state.finder = v
			Windows.refresh(state.me)
		end
	end)
	-- 퀘스트: 바뀐 상태. doneId = 방금 끝낸 퀘스트
	Net.OnClient("Quests", function(book, doneId)
		local lockedWas = skillsLocked(true)
		-- 방금 받은 퀘스트: 머리 위에 「○○ 수락」
		for id, st in book do
			local q = Quests.def(id)
			if q and not st.done and not (state.quests or {})[id] then
				if state.fx then
					state.fx:float(("「%s」 수락"):format(q.name), state.body.x, state.body.y - 84, Effects.MINT, 2)
				end
				-- 메인 · 전직 퀘스트는 받으면 길찾기가 켜진다(사용자 2026-10-13: "메인 퀘스트는 수락하면  길찾기가 활성화가 되는게 디폴트입니다") — 알리미의 화살표 단추로 끈다
				if q.kind == "main" or q.kind == "job" then
					state.navi = id
				end
			end
		end
		-- 퀘스트 연출: 받은 퀘스트(장의 이름 · 받은 뒤의 장면) · 할 일을 다 한 퀘스트 · 돌려준 퀘스트의 장면을 줄 세운다(들어올 때의 첫 상태는 거른다)
		if state.quests then
			local old, seen = state.quests, cineSeen()
			for id, st in book do
				if not st.done and not old[id] then
					queueCine(Cine.findAll("accept", id, nil, seen))
				end
				if old[id] and Quests.isReady(book, id) and not Quests.isReady(old, id) then
					queueCine(Cine.findAll("goal", id, state.sceneKey, seen))
				end
			end
			if doneId then
				queueCine(Cine.findAll("complete", doneId, nil, seen))
			end
		end
		state.quests = book
		if state.drawQuests then
			state.drawQuests()
		end
		local def = doneId and Quests.def(doneId)
		if def and state.fx and def.kind ~= "job" then -- 전직은 화면 가운데의 큰 알림이 알린다
			state.fx:float(("「%s」 완료"):format(def.name), state.body.x, state.body.y - 84, Effects.GOLD, 2.2) -- 쌓인 이름표 · 레벨 업 글씨보다 위에
			GainLog.quest(def.name)
			Music.sfx("success") -- 효과음(사용자 2026-10-14: 퀘스트 완료 징글은 없다)
		end
		-- 사제에게 첫 기술을 배웠다: 스킬 칸이 생긴다
		if lockedWas and not skillsLocked(true) then
			Hud.setLocked(false)
			Guide.banner("기술을 배웠다", "화면 아래에 스킬 칸이 생겼다", 4)
		end
		-- 그 퀘스트를 끝내야 열리는 문이 열렸다(초승달 마을의 작은 나루 — 「불타는 마을」): 어디에 무엇이 열렸는지 알린다
		if def then
			for _, o in Quests.opens(def.id) do
				Guide.banner(Quests.OPENED.head, Quests.OPENED.line:format(o.place, o.label), 7)
			end
		end
		-- 전직 퀘스트: 받을 수 있게 됐다("달이 부른다") · 돌려줘서 전직했다
		jobCall()
		if def and def.kind == "job" and def.reward.job then
			Guide.banner(("%d차 전직"):format(def.reward.job), "스킬 창에 새 스킬이 열렸다 — 사냥기와 보스기가 새것으로 바뀌었다", 6)
			Music.jingle("jobup")
		end
	end)
	-- 새로 들어온 더 좋은 장비(2026-12-02 유저 의견: "기존 장착하고 있던 장비보다 더 좋은 장비가 가방에 들어올경우 닷 뱃지(알림 점)을 표시합니다"):
	--  가방의 장비 가운데 지금 낀 것보다 좋은 것(칸의 초록 ▲ — BagWindow.better)이 아직 가방 창에서 보지 않은 것이면 가방 단추에 노란 점(가득 찬 탭의 점과 같은 점).
	--  가방 창을 열면 그때의 것을 모두 본 것으로 적고 점을 끈다(BagWindow.onOpen) · 들어올 때 이미 있던 것도 한 번은 알린다 [제가 정한 것]
	state.betterSeen = {}
	state.betterNew = function(bag): boolean
		local list = bag and bag.gear
		if not state.me or not list then
			return false
		end
		for i = 1, bag.size or #list do
			local it = list[i]
			if it and it.id ~= nil and not state.betterSeen[it.id] and BagWindow.better(state.me, bag, it) then
				return true
			end
		end
		return false
	end
	BagWindow.onOpen = function()
		local bag = state.bag
		local list = bag and bag.gear
		if list and state.me then
			for i = 1, bag.size or #list do
				local it = list[i]
				if it and it.id ~= nil and BagWindow.better(state.me, bag, it) then
					state.betterSeen[it.id] = true
				end
			end
		end
		Hud.markMenu("bag", #Bag.fullTabs(bag) > 0)
		phoneMark()
	end
	Net.OnClient("Bag", function(bag)
		state.bag = bag
		-- 가방이 가득 찼다(2026-10-18): 가방 단추에 점 · 새로 가득 찬 탭은 획득 알림에 한 줄(들어올 때의 첫 상태는 알리지 않는다)
		local full, now = Bag.fullTabs(bag), {}
		if Windows.isOpen("bag") then
			BagWindow.onOpen() -- (창이 열려 있으면 들어온 것을 바로 본 것으로)
		else
			Hud.markMenu("bag", #full > 0 or state.betterNew(bag))
		end
		phoneMark()
		for _, tab in full do
			now[tab] = true
			if state.bagFull and not state.bagFull[tab] then
				local i = table.find(Bag.TABS, tab) or 1
				GainLog.add("note", Format.fill(UI_DATA.words.bagFull, { tab = Items.data.BAG.tabs[i] }), Ui.COLOR.red)
			end
		end
		state.bagFull = now
		Hud.setCounts() -- 퀵슬롯에 놓인 소비 아이템의 수
		Touch.setCounts()
		Windows.refresh(state.me)
	end)
	-- 물건을 다룬 결과: 안 됐으면 까닭을 머리 위에, 강화의 결과는 강화 창에
	Net.OnClient("ItemDone", function(e)
		if e.action == "gboss" then
			-- 길드 보스의 측정이 끝났다(2026-11-24 밤): 화면 위의 큰 알림 「측정 끝 — 이번 주 기록 …」
			local GB = require(lune.data["guildwar.generated"])
			pcall(Guide.banner, GB.words.runEnd, e.why, 7)
			if state.warFetch then
				state.warFetch()
			end
			return
		end
		if e.action == "potion" then
			-- 물약을 마셨다: 다시 마시기까지(2026-10-27 사용자 "포션 너프하고 3초 쿨타임") — 물약 칸에 스킬처럼 남은 시간을 그린다(아래 그리는 줄)
			state.potionUntil, state.potionCd = state.clock + (tonumber(e.wait) or 0), tonumber(e.wait) or 0
			return
		elseif e.action == "enhance" then
			-- 대장장이 창의 연출이 이 결과를 기다린다(번호가 오르면 보인다) — 안 됐으면 까닭을 창의 결과 줄에
			state.ui.forgeResult = if e.ok then e.result else nil
			state.ui.forgeWhy = if e.ok then nil else e.why
			state.ui.forgeSeq = (state.ui.forgeSeq or 0) + 1
		elseif e.action == "restore" and not e.ok then
			state.ui.forgeWhy = e.why -- 되살리기가 안 됐다: 대장장이 창의 결과 줄에(머리 위에만 떴다 — 2026-10-18 검토)
		elseif e.action == "restore" and e.ok then
			state.ui.forgeResult, state.ui.forgeWhy, state.ui.forgeMat = "restore", nil, nil -- 「되살렸다 — 12성」(대장장이 창의 RESULT — 붉은 「안 된 까닭」 줄이 아니다)
		elseif (e.action == "dismantle" or e.action == "dismantleMany" or e.action == "dismantleGoods") and e.ok and state.fx then -- (여러 개 분해도 — 2026-10-22 · 물약 · 귀환 주문서도 — 2026-10-27)
			state.fx:float("+" .. Format.short(e.result) .. " 달가루", state.body.x, state.body.y - 34, Effects.MINT)
		elseif (e.action == "sell" or e.action == "sellMany") and e.ok and state.fx then -- (여러 개 판매도 — 2026-10-23)
			state.fx:float("+" .. Format.short(e.result) .. " 달돈", state.body.x, state.body.y - 34, Effects.GOLD) -- 상점에 팔았다
		elseif e.action == "use" and e.ok and e.why and state.fx then
			if e.cos then
				task.spawn(cashInvoke, "view") -- 상자 결과물을 계정에 넣었다(2026-11-11): 가방 캐시 탭의 가진 수를 다시 받는다
			end
			state.fx:float(e.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6) -- 달빛 부적 · 능력치 초기화 주문서를 썼다(「약해짐이 풀렸다」 · 「능력치를 모두 되돌렸다」 — 2026-10-18 검토: 전에는 실패만 띄웠다)
		elseif e.action == "inherit" then
			-- 계승(2026-12-11 S715 — 보스 주화 창의 「계승」 탭): 됐으면 「계승했다 — 흑빙 투구 ★15」(창의 결과 줄 · 머리 위) · 옮길 장비는 사라졌다 · 안 됐으면 까닭(빨강)
			local BC = require(lune.sim.bosscoin)
			if e.ok and e.result then
				local label = Format.fill(BC.IWORDS.done or "{name} ★{n}", { name = ItemCell.label(e.result), n = e.result.star })
				state.ui.coinResult, state.ui.inheritWhy, state.ui.inheritFrom = label, nil, nil
				if state.fx then
					state.fx:float(label, state.body.x, state.body.y - 34, Effects.GOLD, 1.8)
				end
			else
				state.ui.coinResult, state.ui.inheritWhy = nil, e.why
			end
		elseif (e.action == "coinMake" or e.action == "coinBuy") and e.ok and e.result then
			-- 숯돌의 화로(2026-11-05): 벼린 것 — 창의 아래 줄 · 머리 위
			local label = if e.result.made then nil else ItemCell.label(e.result)
			if e.result.made then
				local st = require(lune.sim.bosscoin).set(e.result.made)
				local g = st and Items.goods(st.coin.id)
				label = if g then g.name else ""
			end
			state.ui.coinResult = label
			if state.fx and label then
				state.fx:float(label, state.body.x, state.body.y - 34, if e.result.made then Effects.GOLD else ItemCell.color(e.result), 1.8)
			end
		elseif e.action == "reroll" and e.ok then
			-- 윤슬 조각(2026-11-07) → 큐브 창(2026-11-10): 굴린 새 옵션은 AFTER — 고르기 전에는 장비가 그대로다(창이 BEFORE · AFTER를 나란히)
			state.reroll = if typeof(e.result) == "table" then e.result else nil
			if state.reroll then
				Windows.open("cube", state.reroll.id)
			end
			if state.fx then
				state.fx:float(Items.EXTRA.words.done, state.body.x, state.body.y - 46, Ui.COLOR.extra or Effects.MINT, 1.6) -- 「추가 옵션이 새로 일렁였다」
			end
		elseif e.action == "starTicket" then
			-- 17성 강화권(2026-11-24): 됐으면 「17성이 되었다」(금빛) · 안 됐으면 까닭
			if state.fx then
				if e.ok and typeof(e.result) == "table" then
					state.fx:float(Format.fill(Items.TICKETS.words.done, { n = e.result.star }), state.body.x, state.body.y - 46, Effects.GOLD, 2)
				elseif e.why then
					state.fx:float(e.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end
		elseif e.action == "rerollPick" and e.ok then
			state.reroll = nil
			if state.fx and typeof(e.result) == "table" then
				local W = Items.EXTRA.words
				state.fx:float(if e.result.pick == "after" then W.pickedAfter else W.pickedBefore, state.body.x, state.body.y - 46, Ui.COLOR.extra or Effects.MINT, 1.4)
			end
		elseif e.action == "guild" and e.ok and e.why then
			Guide.toast(e.why) -- 길드의 알림(내보내졌다 · 해체됐다 …) — 2026-11-24
		elseif e.action == "friend" and e.ok and e.why then
			Guide.toast(e.why) -- 친구의 알림(상대가 수락했다 — 2026-11-27)
			Chat.note(e.why)
		elseif e.action == "craft" and e.ok and e.result then
			state.ui.craftResult = e.result -- 대장장이가 만들어 준 장비(제작 창이 이름을 적는다)
			if state.fx then
				state.fx:float(ItemCell.label(e.result), state.body.x, state.body.y - 34, ItemCell.color(e.result), 1.8)
			end
		end
		if not e.ok and e.why then
			Guide.toast(e.why, "bad") -- 안 된 까닭: 창 위에(2026-11-19 — 그 전에는 머리 위에 떠 창에 가렸다)
		end
		Windows.refresh(state.me)
	end)
	Net.OnClient("Shot", function(s)
		if state.fx then
			state.fx:addShot(s, state.now)
		end
	end)
	Net.OnClient("MobCast", function(e)
		if state.fx then
			state.fx:addMobCast(e.kind, e.x, e.y, e.dir)
		end
	end)
	Net.OnClient("ShotEnd", function(id)
		if state.fx then
			state.fx:endShot(id)
		end
	end)
	-- 경매장에 올린 것이 팔렸다(2026-10-18 — 다른 서버의 구매도 서버가 옮겨 준다): 획득 알림 한 줄 · 「경매」 단추의 점(경매장을 열면 꺼진다)
	-- 관리자의 확성기(2026-10-21 — 모든 서버의 모두에게): 화면 위 큰 알림 「공지」(8초 · 두 줄까지) + 채팅 알림 글(다 보인다)
	Net.OnClient("Megaphone", function(text)
		if typeof(text) ~= "string" then
			return
		end
		pcall(Guide.banner, "공지", text, 8)
		Chat.note(require(lune.lang).t("[공지] ") .. text) -- (꼬리표만 영문 — 글은 관리자가 쓴 그대로: 2026-10-27)
	end)
	-- 만렙 최초 달성(2026-10-24 사용자 "150만렙 맨 처음 찍는 유저 나타나면 바로 전서버에 축하알림뜨면서 레벨 랭킹 1위 실시간 박제되게"):
	--  모든 서버의 모두에게 화면 위 큰 알림 「축하」(10초) + 채팅 알림 글 · 명예의 전당 비석을 바로 다시 받는다(레벨 판 1위에 고정 — 서버의 rankBoards)
	-- 매크로 운영 경고(2026-11-09 사용자 "심각한 유저의 경우 채팅창에 경고 주고"): 화면 위 알림 「운영 경고」(10초) + 채팅 알림 글 「[운영 경고] …」 — server macroGuard.luau Guard.warn
	Net.OnClient("MacroWarn", function(text)
		if typeof(text) ~= "string" then
			return
		end
		local head = require(lune.data["macro.generated"]).record.words.warnHead
		pcall(Guide.banner, head, text, 10)
		Chat.note(("[%s] %s"):format(require(lune.lang).t(head), require(lune.lang).t(text)))
	end)
	-- 칭호를 받았다(2026-10-26): 화면 위 알림 「칭호 획득 · 「이름」 칭호를 받았습니다」 + 채팅 알림 글
	Net.OnClient("TitleGot", function(ids, lost)
		if typeof(ids) ~= "table" then
			return
		end
		local Titles = require(lune.sim.titles)
		local W = Titles.WORDS
		for _, id in ids do
			local t = Titles.def(id)
			if t then
				-- lost = 잃었다(황금왕이 다른 계정으로 넘어갔다 — 2026-10-29)
				local head = if lost == true then W.lostBanner else W.banner
				local text = Format.fill(if lost == true then W.lost else W.got, { name = t.name })
				pcall(Guide.banner, head, text, 6)
				Chat.note(("[%s] %s"):format(head, text))
			end
		end
	end)
	Net.OnClient("FirstMax", function(e)
		if typeof(e) ~= "table" or typeof(e.name) ~= "string" then
			return
		end
		local Rank = require(lune.sim.rank)
		local rank = tonumber(e.rank) or 1 -- Lv.200에 오른 차례(2026-11-11 — 둘째 · 셋째는 「n번째로」)
		local text = Format.fill(if rank > 1 then Rank.CAP_TEXT else Rank.FIRST_TEXT, { name = e.name, level = tonumber(e.level) or 150, rank = rank })
		pcall(Guide.banner, Rank.FIRST_TITLE, text, 10)
		Chat.note(("[%s] %s"):format(Rank.FIRST_TITLE, text))
		HallStones.soon()
		require(script.Parent.rankStatues).soon()
	end)
	-- 보스의 출현(2026-11-05 — server modules/reveal.luau · sim/reveal.luau): 출현 시각을 받아 적는다(왼쪽 아래의 빨간 남은 시간은 Hud.step이 그린다 · 보스 퀘스트의 「!!」를 다시 그린다)
	--  시계가 서버와 어긋나도 남은 시간이 맞게 서버의 지금(now)으로 맞춘다
	Net.OnClient("Reveal", function(v)
		if typeof(v) ~= "table" or typeof(v.at) ~= "table" then
			return
		end
		local Reveal = require(lune.sim.reveal)
		local off = (tonumber(v.now) or os.time()) - os.time()
		Reveal.clock = function()
			return os.time() + off
		end
		for id, at in v.at do
			if typeof(id) == "string" and typeof(at) == "number" then
				Reveal.at[id] = at
			end
		end
		if state.drawQuests then
			state.drawQuests()
		end
	end)
	-- 떡밥 알림 · 출현(모든 서버가 같은 때 — 화면 위 큰 알림 + 채팅): tease = 「용암 거인 출현까지 30:00」 + 말 한 줄 · open = 「용암 거인 출현!」 + 「… 아궁 할멈을 찾아가자(Lv.120부터)」
	Net.OnClient("RevealNews", function(e)
		if typeof(e) ~= "table" or typeof(e.name) ~= "string" then
			return
		end
		local Reveal = require(lune.sim.reveal)
		local WW = require(lune.sim.weekly).DATA.words
		local head, sub
		if e.kind == "open" then
			head = Format.fill(WW.openHead, { name = e.name })
			local def = Reveal.def(e.boss) -- (2026-11-26 보스마다의 안내 글 — 없으면 용암 거인의 것)
			sub = Format.fill((def and def.open) or WW.openSub, { lv = tonumber(e.lv) or 1 })
			Music.sfx("success")
		else
			head = Format.fill(WW.revealHead, { name = e.name, t = Reveal.clockText(tonumber(e.left) or 0) })
			sub = tostring(e.line or "")
		end
		pcall(Guide.banner, head, sub, if e.kind == "open" then 12 else 9)
		Chat.note(("[%s] %s"):format(head, sub))
		if e.kind == "open" and state.drawQuests then
			state.drawQuests() -- 보스 퀘스트의 「!!」가 생긴다
		end
	end)
	-- 보스의 최초 격파(2026-11-05 — server modules/firstClear.luau): 어느 서버에서든 자리를 얻은 파티가 나오면 화면 위 큰 알림 「최초 격파 1/3 — 용암 거인」 + 이름들 · 채팅 알림 글
	Net.OnClient("FirstClear", function(e)
		if typeof(e) ~= "table" or typeof(e.boss) ~= "string" or typeof(e.names) ~= "string" then
			return
		end
		local WW = require(lune.sim.weekly).DATA.words
		local boss = if e.mode == "hard" and WW.firstHard then Format.fill(WW.firstHard, { boss = e.boss }) else e.boss -- (하드만 세는 보스 — 「하드 검은 심장의 잔재」 · 2026-11-27)
		local head = Format.fill(WW.firstHead, { n = tonumber(e.n) or 1, max = tonumber(e.max) or 3, boss = boss })
		pcall(Guide.banner, head, e.names, 10)
		Chat.note(("[%s] %s"):format(head, e.names))
	end)
	Net.OnClient("Sold", function(e)
		if typeof(e) ~= "table" then
			return
		end
		GainLog.add("note", Format.fill(Market.WORDS.soldNote, { name = tostring(e.name), n = tonumber(e.n) or 1 }), Ui.COLOR.gold)
		state.auctionSold = true -- 경매장 창의 「완료」 탭에 노란 점(그 탭을 열 때까지 — 2026-10-31)
		if not Windows.isOpen("auction") then
			Hud.markMenu("auction", true)
			phoneMark()
		end
	end)
	-- 사냥터 정예가 나왔다(2026-10-18 — 공방 combat.js FIELD_ELITE): 나온 자리의 높이로 옮겨 그리고(다른 층의 자리일 수 있다) 화면 위 가운데에 알림
	-- 잠수 방지 날파리가 나에게 날아온다(2026-10-28 — design/afk.js): 화면 위 가운데에 알림(날파리는 졸개처럼 그려진다 — mobsView)
	Net.OnClient("Fly", function()
		local words = COMBAT.afk.words
		Guide.banner(words.head, words.sub, 6) -- (둘째 줄 = 왜 왔는지 · 어떻게 하면 떠나는지 — 읽을 시간 3 → 6초: 2026-10-29)
	end)
	Net.OnClient("Elite", function(e)
		if e.room ~= state.sceneKey then
			return -- 그새 맵을 옮겼다
		end
		local m = state.mobs and state.mobs.mobs[e.mob]
		if m then
			m.info.y = e.y
		end
		if state.cast and e.x then
			state.cast:eliteRise(e.x, e.y) -- 그 자리에서 분홍 기운이 솟는다
		end
		local def = COMBAT.mobs[e.kind]
		local words = COMBAT.fieldElite.words
		Guide.banner(Format.fill(words.head, { name = if def then def.name else "" }), words.sub, 3)
	end)
	-- 서버가 나를 다른 장면으로 옮겼다(마을로 돌아가기 · 관리 이동): 문을 지날 때와 같은 길로(막 → 그리기 → 그림 불러오기 → 막 걷기)
	Net.OnClient("Revive", function(e)
		state.dead = false
		Input.flush() -- 쓰러져 있는 동안 누른 것은 버린다
		DeathBox.hide()
		Music.sfx("act_revive") -- 되살아나는 소리(2026-11-24 — 사용자가 가져온 소리)
		goScene(e)
	end)
	-- 소생을 받아 그 자리에서 일어났다(관리의 「체력 채우기」로 일어났을 때도)
	Net.OnClient("Raise", function(_e)
		state.dead = false
		Input.flush()
		state.blink = 2
		DeathBox.hide()
		Music.sfx("act_revive") -- (그 자리에서 일으켜졌을 때도 — 2026-11-24)
		if state.fx then
			state.fx:float("일어났다", state.body.x, state.body.y - 46, Effects.MINT, 1.6)
		end
	end)
end

-- 확인용: 지금 상태를 화면 틀의 속성으로 적어 둔다(Studio에서 읽어 본다)
local function debugMarks()
	local gui = Stage.gui
	gui:SetAttribute("Scene", state.sceneKey)
	gui:SetAttribute("HeroX", math.floor(state.body.x + 0.5))
	gui:SetAttribute("HeroY", math.floor(state.body.y + 0.5))
	gui:SetAttribute("Dead", state.dead)
	gui:SetAttribute("Class", state.who)
	if state.me then
		gui:SetAttribute("Power", state.me.power)
		gui:SetAttribute("Level", state.me.level)
		gui:SetAttribute("Hp", state.me.hp)
		gui:SetAttribute("Xp", state.me.xp)
		gui:SetAttribute("Money", state.me.money)
		gui:SetAttribute("Potions", state.me.potions)
	end
end

function Boot.start()
	Stage.init()
	pcall(Preload.ui) -- 글씨 · UI 판 · 보스 체력바 · 월드맵 · 상점 배경 · 컷신의 그림을 시작할 때 받아 늘 쥔다(창을 처음 열 때 비어 보이지 않게 — 2026-12-05)
	Overlay.init()
	Input.init()
	-- 퀵슬롯 · 스마트폰 단추에 놓인 소비 아이템의 숫자 = 가방에 든 그 아이템의 수
	Hud.countOf = function(id: string): number
		return Bag.countIn(state.bag, id)
	end
	-- 퀵슬롯에서 빛날 수 있는 칸(강화판이 있는 사냥기 · 보스기 — 2026-11-04)
	Hud.glowable = function(id: string): boolean
		local a = state.actor
		if a and a.kit and a.kit.glowOf then -- (리퍼: 사신화의 칸 — 2026-11-09)
			return a.kit.glowOf(id, a.g) -- (무니: 지금의 모드에 따라 — 2026-11-21 달무리)
		end
		local def = COMBAT.skills[id] or COMBAT.cast[id]
		return def ~= nil and (def.type == "mob" or def.type == "boss")
	end
	Hud.init()
	listen()

	-- 처음 화면에 쓰는 그림(제목 · 캐릭터 · 화면 부품 · 글자판)만 먼저 불러온다 — 나머지는 로딩 화면이 뜬 채로 불러온다
	Hud.root.Visible = false
	preload({ "title_", "chars_", "ui_kit", "font_", "shop_" }, nil) -- shop_ = 달빛 상점의 배경(2026-10-21 — 처음에 받아 두어 상점에 들어갈 때 기다림이 거의 없게)
	local first = Net.Invoke("Ready")
	for _ = 1, 30 do -- 서버가 아직 계정을 읽는 중이었다(답이 비었다): 조금 뒤 다시 묻는다(2026-10-18 검토 — 전에는 검은 화면에 멈췄다 · 서버는 잠긴 계정을 40초까지 기다린다)
		if first then
			break
		end
		task.wait(2)
		first = Net.Invoke("Ready")
	end
	if first and first.select then
		Music.import(first.select.sound) -- 계정에 저장된 소리 설정(처음 화면부터 그 크기로)
		state.menuOrder = first.select.menu -- 메뉴 단추의 차례(끌어 옮긴 것 — 2026-11-06)
		ViewOpts.import(first.select.sound) -- 같은 표의 화면 설정(다른 사람의 스킬 효과 · 피해 숫자)
		Music.play(MUSIC.title)
		-- 로딩 화면 → START → 캐릭터 고르기. 캐릭터로 들어가면 서버가 준 내 상태와 방을 받아 이어 간다(그동안 늘 보이는 화면은 숨긴다)
		first = Title.run(first.select, {
			invoke = function(action: string, a: any, b: any, c: any) -- c = 만들 때 「달빛 버닝 캐릭터로」(2026-11-27)
				return Net.Invoke("Chars", action, a, b, c)
			end,
			preload = function(notify)
				preload(nil, notify)
			end,
		})
	else
		preload(nil, nil) -- 확인용 임시 캐릭터(LuneGuest = 직업): 처음 화면 없이 바로 들어간다
	end
	if not (first and first.self) then
		-- 끝내 받지 못했다: 검은 화면에 멈추지 않고 알린다(2026-10-18 검토 — 전에는 assert로 화면 코드가 멈춰 빈 화면만 남았다)
		local why = Ui.text(Stage.ui, "서버에 연결하지 못했습니다. 다시 들어와 주세요.", 0, math.floor(Stage.uiH / 2) - 8, Stage.uiW, { font = "body", align = "center", outline = true })
		why.label.Frame.ZIndex = 500
		warn("[lune] 서버에서 캐릭터를 받지 못했다")
		return
	end
	Hud.root.Visible = true
	-- 서버가 준 캐릭터를 화면의 상태에 얹는다(처음 들어올 때 · 캐릭터 고르기 화면에서 다른 캐릭터로 들어올 때)
	local function adopt(got)
		state.me = got.self
		KitSim.faceSkills(state.me.skills)
		state.navi = nil -- 길찾기는 캐릭터마다 다시 켠다
		Hud.resetHp() -- 들어온 캐릭터의 체력에서 다시 시작한다(앞 캐릭터와 견준 효과가 뜨지 않게)
		state.myId, state.myName = got.id, got.name
		state.quests = got.quests or {}
		for qid, st in state.quests do -- (2026-11-19 새 플레이어 조사: 다시 들어오면 하던 메인 퀘스트의 머리 위 화살표가 꺼져 있었다 — 받을 때처럼 켠 채로 시작한다 · 알리미의 화살표 단추로 끈다)
			local qd = Quests.def(qid)
			if qd and not st.done and (qd.kind == "main" or qd.kind == "job") then
				state.navi = qid
				break
			end
		end
		state.bond = got.bond
		state.bag = got.bag
		-- 가방이 가득 찼는가: 들어올 때의 것은 알리지 않고 가방 단추의 점만(캐릭터를 바꿔도 앞 캐릭터의 것이 남지 않게 — 2026-10-18)
		state.bagFull = {}
		local fullNow = Bag.fullTabs(got.bag)
		for _, tab in fullNow do
			state.bagFull[tab] = true
		end
		state.betterSeen = {} -- (캐릭터가 바뀌었다 — 새로 본다)
		Hud.markMenu("bag", #fullNow > 0 or state.betterNew(got.bag))
		phoneMark()
		state.who = got.self.class
		WinterScene.me = state.who
		state.dead, state.skill, state.party = false, nil, nil
		table.clear(state.partySet) -- (앞 캐릭터의 파티원이 민트 이름으로 남지 않게 — 2026-11-19 검토 ③)
		state.held = nil
		state.bossSeen = nil -- (2026-12-12 S735: 「새 보스 퀘스트」를 알린 것도 그 캐릭터의 것 — 남아 있으면 바꿔 들어온 캐릭터가 같은 퀘스트를 받을 수 있게 되어도 알리지 않았다)
		state.seqRun, state.skillBuf = nil, nil -- (앞 캐릭터가 쓰던 시퀀스 · 미리 눌러 둔 기술)
		state.reroll = nil -- (2026-12-11 S722: 굴려 둔 추가 옵션은 그 캐릭터의 것 — 서버는 캐릭터에서 나갈 때 지운다. 전에는 화면에 남아, 다음 캐릭터의 같은 번호 장비에서 큐브 창이
		--  앞 캐릭터의 BEFORE · AFTER를 띄우고 「AFTER 적용」이 아무 말 없이 되지 않았다 — 장비 번호는 캐릭터마다 1부터다)
		table.clear(state.cds)
		-- 캐릭터마다 다른 것(2026-10-18 검토): 본 장면(새 캐릭터가 첫 장면을 못 보던 것) · 약해짐의 남은 시간 · 꿈의 미션 판 · 메뉴의 점
		table.clear(state.cineSeen)
		table.clear(state.cineQueue)
		state.cineScene = nil
		state.weakLeft, state.weakAt = got.self.weak or 0, state.now
		state.expLeft, state.expAt = got.self.expLeft or 0, state.now
		state.dropLeft, state.dropAt = got.self.dropLeft or 0, state.now
		TutView.reset()
		do
			local me = got.self
			local mark = (me.attReady or 0) + (me.achReady or 0) + (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0 or (got.bond ~= nil and Bond.ready(got.bond)) or noticeUnread()
			Hud.markMenu("more", mark)
			state.moreMark = mark
			phoneMark()
		end
		-- 「달이 부른다」는 캐릭터마다 다시 센다(받을 수 있는 전직 퀘스트가 있으면 들어온 뒤 한 번 알린다)
		table.clear(state.jobSeen)
		Hud.setLocked(skillsLocked(true))
		Hud.setSelf(got.self)
		applyKit(got.self)
		Hud.setName(state.myName)
		-- 내 직업의 기술(사냥기 · 보스기 · 이동기 차례로)과 그 기본 키
		local order = { mob = 1, boss = 2, move = 3 }
		table.clear(mySkills)
		for id, def in COMBAT.skills do
			if def.who == state.who then
				table.insert(mySkills, { id = id, name = def.name, type = def.type, order = order[def.type] or 9, cd = def.cd })
			end
		end
		table.sort(mySkills, function(a, b)
			return a.order < b.order
		end)
		-- 칸에 놓인 것은 서버가 저장해 둔 것(없으면 처음 차림)
		state.slots = got.self.slots or Quick.start(CLASSES.classes[state.who].skills)
		state.touchSlots = got.self.tslots or Quick.touchStart(CLASSES.classes[state.who].skills) -- 스마트폰의 단추 배치(PC의 퀵슬롯과 따로 저장한다 · 단추가 없는 칸 1은 비운다)
		-- 폰 단추의 쪽(2026-11-25 사용자 "메이플 스토리 m 처럼 페이지 넘겨서"): touchBase = 1쪽(tslots) · touchPages = 2쪽부터 · touchPage = 지금 보는 쪽 ·
		--  touchSlots = 지금 화면에 보이는 칸들(1쪽 위에 그 쪽을 얹은 것 — Quick.merge: 칸 단추 · "tslot:<칸>" 키 · 배치가 모두 이것을 본다)
		state.touchBase = state.touchSlots
		state.touchPages = got.self.tpages or Quick.blankPages()
		state.touchPage = 1
		Touch.setPage(1, Quick.PAGES) -- (다른 캐릭터로 들어오면 1쪽부터)
	end
	adopt(first)
	-- 퀵슬롯: 키는 스킬이 아니라 칸에 붙는다(칸마다 하나 — 공방의 QUICK.keys)
	for i, name in QUICK.keys do
		Input.bind("slot:" .. i, (Enum.KeyCode :: any)[name])
	end

	-- 창: 능력치 · 스킬 · 키 설정. 여는 키는 공방에서 정한 것(P · K — 키 설정은 메뉴에서)
	local function keyName(action: string): string
		local key = Input.BIND[action]
		return Format.key(if key then key.Name else "-")
	end
	-- 메뉴 단추: 앞의 여섯(가방 · 장비 · 능력치 · 스킬 · 퀘스트 · 월드맵 — 열린 것만)은 그림 단추로, 나머지 창과 키 설정은 「메뉴」 단추 안에
	--  월드맵은 2026-10-11에 꺼냈다(사용자: "이 기본 버튼에 월드맵도 있어야합니다. 메뉴를 누르고 월드맵누르는게 아니라")
	-- 화면 아래의 그림 단추(나머지 창은 「메뉴」 안에): 무엇을 어느 차례로 놓는가는 설계에 있다(공방 design/ui.js의 menu.row).
	--  경매장은 2026-10-13에 꺼냈다(사용자: "경매장도 아이콘써서 버튼으로 해주세요")
	local MAIN = {}
	for _, id in Layout.MENU.row do
		MAIN[id] = true
	end
	-- 관리자인가(서버가 내 상태에 admin 칸을 넣어 줬는가) — 「메뉴」 안에 「관리」가 보인다. 관리자가 아닌 사람이 창을 억지로 띄워도 서버는 명령을 듣지 않는다
	local function isAdmin(): boolean
		return state.me ~= nil and state.me.admin ~= nil
	end
	local morePanel: Frame? = nil
	local function closeMore()
		if morePanel then
			morePanel:Destroy()
			morePanel = nil
		end
	end
	state.closeMore = closeMore -- (장면 · 대화가 시작되면 닫는다 — closeMenus)
	local function toggleMore()
		if morePanel then
			closeMore()
			return
		end
		local items = {}
		for _, w in Windows.list() do
			if not MAIN[w.id] then
				table.insert(items, { id = w.id, name = w.name })
			end
		end
		-- 키 없이 「메뉴」 안에 두는 창(공방 basics.js의 via '메뉴에서' — 출석 · 업적 · 호감도 · 모험의 서). need = 'tome'이면 모험의 서를 받은 뒤(「항구의 첫날」 — 2026-10-16)
		for _, w in UI_DATA.windows do
			if w.menu and Windows.info(w.id) and (not w.need or (w.need == "countdown" and require(lune.sim.countdown).shown()) or (w.need ~= "countdown" and state.bond and state.bond.open)) then
				table.insert(items, { id = w.id, name = w.name })
			end
		end
		-- (키 설정 · 게임 설정은 위의 「메뉴에서」 창들에 든다 — 전에는 여기서 한 번 더 넣어 둘씩 보였다: 2026-10-18 검토)
		if isAdmin() then
			table.insert(items, { id = "admin", name = "관리" })
		end
		table.insert(items, { id = "@layout", name = UI_DATA.layout.arrange.name }) -- 화면 배치(2026-11-12 — 판을 끌어 옮긴다: ui/arrange.luau)
		table.insert(items, { id = "@chars", name = "캐릭터 선택" }) -- 저장하고 캐릭터 고르기 화면으로 돌아간다
		-- 묶음 메뉴(2026-11-13 — 폰의 「바로가기」 배치와 같은 판: ui/menuGrid.luau): 묶음마다 그림 칸 · 칸의 왼쪽 위에 그 창의 키(M · O · H …) · 받을 것이 있으면 노란 점.
		--  전에는 창 이름만 적힌 단추를 세로 한 줄로 — 어떤 키로 여는지 · 무슨 창인지 그림이 없었다. 아래 줄의 단추(가방 · 장비 …)도 넣는다(전체를 한눈에)
		do
			local MenuGrid = require(script.Parent.ui.menuGrid)
			local all = {}
			for _, w0 in Windows.list() do
				if MAIN[w0.id] then
					table.insert(all, { id = w0.id, name = w0.name })
				end
			end
			for _, it in items do
				table.insert(all, it)
			end
			local keys = {}
			for _, it in all do
				if string.sub(it.id, 1, 1) ~= "@" then
					keys[it.id] = keyName("win:" .. it.id)
				end
			end
			local me = state.me
			local marks = {
				attend = me ~= nil and (me.attReady or 0) > 0, event = me ~= nil and (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0, achieve = me ~= nil and (me.achReady or 0) > 0, tome = state.bond ~= nil and Bond.ready(state.bond),
				notice = noticeUnread(), -- (안 읽은 공지 — 2026-11-14)
				bag = Hud.marks.bag == true, auction = Hud.marks.auction == true, stat = Hud.marks.stat == true, skill = Hud.marks.skill == true,
			}
			local r = UI_HUD.menu
			local gw = math.min(MenuGrid.K.maxW, Stage.uiW - 40)
			local room = Stage.uiH - (Stage.REF_H - r.y) - 16 -- 아래 단추 줄 위로 들어가는 높이(격자가 작아도)
			local gh = math.max(160, math.min(room, MenuGrid.need(all, gw)))
			local holder = Stage.place(Stage.ui, "More", r.at, r.x + r.w - gw, r.y - gh - 6, gw, gh)
			holder.ZIndex = 160
			-- 판 밖을 누르면 닫힌다(2026-11-13): 비치는 막(어둡게 하지 않는다 — PC는 게임 화면을 그대로 본다) · 판이 닫히면 같이 사라진다
			local back = Instance.new("TextButton")
			back.Name = "MoreBack"
			back.Text = ""
			back.AutoButtonColor = false
			back.BackgroundTransparency = 1
			back.Size = UDim2.fromScale(1, 1)
			back.ZIndex = 159
			back.Parent = Stage.ui
			back.Activated:Connect(closeMore)
			holder.Destroying:Connect(function()
				if back.Parent then
					back:Destroy()
				end
			end)
			MenuGrid.build(holder, gw, gh, all, marks, function(id)
				closeMore()
				if id == "@chars" then
					state.toSelect()
				elseif id == "@layout" then
					require(script.Parent.ui.arrange).open()
				else
					state.openWin(id) -- (아래 단추 줄 · 키와 같은 길 — 상점 · 경매장은 마을에서만)
				end
			end, closeMore, keys)
			morePanel = holder
			return
		end
		local w, rowH = 132, 28
		local h = #items * rowH + 14
		local r = UI_HUD.menu
		local holder = Stage.place(Stage.ui, "More", r.at, r.x + r.w - w, r.y - h - 6, w, h)
		holder.ZIndex = 160
		local panel = Ui.panel(holder, 0, 0, w, h)
		-- 노란 점(2026-10-31 사용자 "메뉴에 노란점 떠있어서 눌러서 들어가면 세부ui에서는 노란점 표시가 없어서 가시성이 안좋아"): 받을 · 찍을 것이 있는 줄의 오른쪽 위
		--  (메뉴 단추의 점이 켜지는 까닭과 같다 — 출석 · 업적 받을 것 · 모험의 서 · 가방이 가득 참 · 경매장에서 팔림 · 찍을 능력치 · 스킬 포인트)
		local me = state.me
		local dotOn = {
			attend = me ~= nil and (me.attReady or 0) > 0, event = me ~= nil and (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0,
			achieve = me ~= nil and (me.achReady or 0) > 0,
			tome = state.bond ~= nil and Bond.ready(state.bond),
			bag = Hud.marks.bag == true,
			auction = Hud.marks.auction == true,
			stat = Hud.marks.stat == true,
			skill = Hud.marks.skill == true,
		}
		for i, item in items do
			local btn = Ui.button(panel, item.name, 8, 8 + (i - 1) * rowH, w - 16, function()
				closeMore()
				if item.id == "@chars" then
					state.toSelect()
				elseif item.id == "@layout" then
					require(script.Parent.ui.arrange).open()
				else
					Windows.toggle(item.id)
				end
			end, { h = 24 })
			btn.frame.Name = "More_" .. item.id
			if dotOn[item.id] then
				local dot = Ui.box(btn.frame, w - 16 - 7, 1, 6, 6, Ui.COLOR.ink)
				Ui.box(dot, 1, 1, 4, 4, Ui.COLOR.gold)
				dot.ZIndex = (btn.frame.ZIndex or 1) + 3
			end
		end
		morePanel = holder
	end
	local function onMenu(id: string)
		if id == "more" then
			toggleMore()
		else
			closeMore()
			state.openWin(id)
		end
	end
	Hud.onEvent = function() -- 메인 화면의 「이벤트」 단추(2026-11-26): 이벤트 창(메뉴 → 소식 → 이벤트와 같은 창)
		onMenu("event")
	end
	-- 왼쪽 아이콘 줄(2026-11-27 — hud.luau Hud.side · 공방 basics.js SIDE): 그 창(메뉴로 여는 것과 같은 창 — 이벤트 · 출석 · 퀘스트 · 스케줄러 · 업적)
	Hud.onSide = function(id: string)
		onMenu(id)
	end
	-- 키가 적힌 자리(스킬 칸 · 메뉴 단추 · 물약 칸)를 지금의 키로 다시 적는다
	local function drawKeyHints()
		local list = {}
		for i = 1, Quick.N do
			list[i] = { what = state.slots[i] or false, key = keyName("slot:" .. i) }
		end
		Hud.setSlots(list)
		Touch.setSlots(state.touchSlots) -- 스마트폰의 칸 단추(놓인 것은 PC와 따로다)
		local menu, open = {}, {}
		for _, w in Windows.list() do
			open[w.id] = w
		end
		for _, id in Layout.MENU.row do
			local w = open[id]
			if w then
				table.insert(menu, { id = w.id, name = w.name, key = keyName("win:" .. w.id) })
			end
		end
		table.insert(menu, { id = "more", name = "메뉴", key = "" })
		-- 끌어 옮긴 차례(2026-11-06 — 계정에 저장: Account.setMenu): 적힌 것을 그 차례로 앞에 · 적히지 않은 단추(새로 생긴 창)는 처음 차례대로 뒤에
		menu = Layout.menuOrder(menu, state.menuOrder)
		closeMore()
		Hud.setMenu(menu, onMenu, function(order)
			state.menuOrder = order
			Net.FireServer("MenuOrder", order)
			drawKeyHints()
		end)
		if state.me then
			Hud.setSelf(state.me)
		end
	end
	-- 주민이 해 주는 일의 창을 연다(가방이 옆에 같이 뜬다). kind = merchant · store · forge(대장장이 — arg = 처음 탭 "craft" · "enhance")
	--  2026-10-15: 대장장이의 상점을 없앴다(사용자: "상점 없어야함 제작, 강화만 하는곳임") — 대장장이 창 하나에 제작 · 강화 탭
	local function openService(kind: string, arg: any)
		if kind == "forge" then
			Windows.close("shop")
			Windows.open("forge", arg)
		else
			Windows.open("shop", kind)
		end
		Windows.open("bag", nil, true) -- 가방 창이 아직 열리지 않은 레벨(Lv.1)이어도 같이 띄운다 — 창고 · 상점은 가방과 짝이다
	end
	-- 그 주민과 퀘스트의 말을 시작한다: 돌려줄 것이 있으면 그것부터, 없으면 받을 것 하나(한 번에 하나만 — 퀘스트는 한 줄이다). 시작했으면 true
	--  돌려주면 state.chain에 적어 둔다 — 서버가 끝냈다고 알려 오면 그 주민이 줄 다음 것으로 말이 이어진다(그리는 고리가 잇는다)
	state.questTalk = function(npc): boolean
		if Tutorial.isDream(state.sceneKey) then
			return false -- 꿈(튜토리얼)의 샛별은 퀘스트를 주지 않는다
		end
		local level = if state.me then state.me.level else 1
		local here = SCENES.scenes[state.sceneKey]
		local at = Quests.atNpc(state.quests or {}, level, npc.id, here.region, here.also)
		-- 보낸 퀘스트(수락 · 완료)는 서버의 답이 올 때까지(늦어도 2초) 다시 권하지도 돌려주지도 않는다(2026-12-13 S744 디버그 AI가 찾음 —
		--  마지막 장에서 ↑를 한 번 더 누르면 답이 오기 전이라 같은 퀘스트의 말이 다시 열렸고, 그것도 넘기면 서버가 「이미 받은 퀘스트다」로 빨갛게 거절했다)
		local sent = state.questSent or {}
		state.questSent = sent
		for _, list in { at.ready, at.offer } do
			for i = #list, 1, -1 do
				if (sent[list[i]] or 0) > os.clock() then
					table.remove(list, i)
				end
			end
		end
		local function ready(id)
			local def = Quests.def(id)
			Talk.start(npc, def.done, def.name, function()
				state.chain = { npc = npc, scene = state.sceneKey, done = def.id, till = os.clock() + 3 }
				sent[def.id] = os.clock() + 2
				Net.FireServer("Quest", "complete", def.id)
			end, "완료")
		end
		local function offer(id)
			local def = Quests.def(id)
			if Quests.activeCount(state.quests or {}) >= Quests.MAX_ACTIVE then
				-- 받아 둔 퀘스트가 가득(10개 — 서버 Q.accept는 받지 않는다): 대화를 열지 않고 그 까닭을 먼저 알린다(2026-12-11 S722 —
				--  전에는 대화를 끝까지 넘기고 「수락」을 누른 뒤에야 빨간 알림이 떴다 · 제가 정한 것: 대화 대신 알림)
				Guide.toast(Quests.FULL, "bad")
				return
			end
			Talk.start(npc, def.offer, def.name, function()
				sent[def.id] = os.clock() + 2
				Net.FireServer("Quest", "accept", def.id)
				Music.sfx("secret2") -- 퀘스트 수락
			end, "수락")
		end
		-- 할 일이 둘 넘으면(돌려줄 · 받을 · 하는 중인 퀘스트) 고르는 말(2026-10-18 — 메이플스토리의 NPC 대화처럼. 전에는 정해진 차례로 하나씩만 나왔다)
		local menu = Quests.talkMenu(at, Talk.LINES)
		if menu then
			local items = {}
			for _, m in menu do
				table.insert(items, { text = m.text, color = if m.kind == "ready" then Ui.COLOR.gold elseif m.kind == "offer" then Ui.COLOR.accent elseif m.kind == "wait" then Ui.COLOR.dim else Ui.COLOR.text })
			end
			Input.take("down") -- 앞서 눌러 둔 ↓(아래 발판 · 사다리 · 폰의 막대)가 남아 첫 장에 줄을 옮기지 않게(2026-10-18 검토)
			Talk.menu(npc, items, function(i)
				local m = menu[i]
				if m.kind == "ready" then
					ready(m.id)
				elseif m.kind == "offer" then
					offer(m.id)
				elseif m.kind == "wait" then
					local def = Quests.def(m.id)
					Talk.start(npc, def.wait, def.name)
				else
					Talk.start(npc, if npc.pickLines then npc.pickLines() else npc.lines) -- (랭킹 석상에 선 사람의 말 — 2026-11-05)
				end
			end)
			return true
		end
		if #at.ready > 0 then
			ready(at.ready[1])
			return true
		elseif #at.offer > 0 then
			offer(at.offer[1])
			return true
		end
		return false
	end
	-- 탈것(2026-10-16): 떠나는 탈것의 사람(마을의 선장 · 부두의 선장과 뱃사공 · 꼭대기의 승강장 일꾼)에게 말을 걸면 「○○로 가는 배」 → 「탑승」 → 서버가 갑판으로 옮긴다
	--  2026-10-23 사용자: "갈건지 말건지 안물어보고 그냥 바로 배태워버리는데 이러면안된다 물어봐야해" → 마지막 장 = 묻는 말(r.ask) + 「탑승」 · 「거절」 단추(그 장은 단추로만 — Talk.start의 ask)
	state.sailTalk = function(npc): boolean
		local r = Voyage.route(state.sceneKey, npc.id)
		if not r then
			return false -- 갑판 위의 사람 · 탈것이 없는 사람은 그냥 말만 한다
		end
		local W = Voyage.DATA.words
		if not Voyage.open(state.quests or {}, r, state.me ~= nil and state.me.admin ~= nil) then -- (아직 열지 않은 지역으로 가는 길: 관리자만 — 2026-11-10)
			Talk.start(npc, { r.closed or r.locked or "아직은 탈 수 없다." }, npc.role)
			return true
		end
		local said = table.clone(r.lines)
		if r.ask then
			table.insert(said, r.ask)
		end
		Talk.start(npc, said, npc.role, function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Sail", npc.id)
				if ok and res and not res.ok and res.why and state.fx and state.body then
					state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end)
		end, W.board, { ask = true })
		return true
	end
	-- 역마차(2026-10-26 사용자 "npc 통해서 이동하는거야" — 메이플의 택시처럼): 정류장의 마부에게 말을 걸면 같은 땅의 다른 정류장 목록(「○○ · 달돈 n」 — 대화창 한 번에 세 줄,
	--  넘치면 두 줄 + 「다른 정류장 보기」) → 고르면 「○○까지 달돈 n이네. 가겠나?」 + 「탄다」 · 「거절」 → 서버가 마부 곁 · 삯 · 달돈을 다시 보고 그 정류장으로 옮긴다(sim/coach.luau)
	state.coachTalk = function(npc): boolean
		if npc.id ~= "coachman" then
			return false
		end
		local Coach = require(lune.sim.coach)
		local W = Coach.WORDS
		local list = Coach.from(state.sceneKey)
		if #list == 0 then
			Talk.start(npc, { W.none }, npc.role)
			return true
		end
		local fits = #list <= Talk.LINES
		local per = if fits then Talk.LINES else Talk.LINES - 1
		local pages = math.ceil(#list / per)
		local page = 1
		local function ask(st)
			Talk.start(npc, { Format.fill(W.ask, { name = st.name, n = Format.comma(st.fare) }) }, npc.role, function()
				task.spawn(function()
					local ok, res = pcall(Net.Invoke, "Coach", st.scene)
					if ok and res and not res.ok and res.msg and state.fx and state.body then
						state.fx:float(res.msg, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
					end
				end)
			end, W.board, { ask = true })
		end
		local function show()
			local items, picks = {}, {}
			local first = (page - 1) * per + 1
			for i = first, math.min(#list, first + per - 1) do
				local st = list[i]
				local poor = state.me ~= nil and (state.me.money or 0) < st.fare
				table.insert(items, { text = Format.fill(W.menu, { name = st.name, n = Format.comma(st.fare) }), color = if poor then Ui.COLOR.dim else Ui.COLOR.text })
				table.insert(picks, st)
			end
			if not fits then
				table.insert(items, { text = W.more, color = Ui.COLOR.accent })
			end
			Input.take("down") -- (앞서 눌러 둔 ↓가 첫 장에 줄을 옮기지 않게 — 퀘스트의 고르는 말과 같다)
			Talk.menu(npc, items, function(i)
				local st = picks[i]
				if st then
					ask(st)
				else
					page = page % pages + 1
					show()
				end
			end)
		end
		show()
		return true
	end
	-- 기간 이벤트의 주민(2026-10-29 — sim/event.luau · 할로윈의 호박 마녀 할로): 말을 걸면 그 이벤트의 상점 창(ui/shopWindow.luau의 event:<이름표> — 잡화 상인의 창과 같은 짜임)과 가방
	--  (사용자 2026-10-29: "할로윈 이벤트 상점 ui 처럼해 지금 할로한테 말걸어서 뭐사는거 엄청나게 불편하게되있잖아" — 전에는 대화창의 고르는 말로 하나씩 골라 「바꿀까?」를 거쳤다)
	state.eventTalk = function(npc): boolean
		if not npc.event or not require(lune.sim.event).def(npc.event) then
			return false
		end
		Windows.open("shop", "event:" .. npc.event, true)
		Windows.open("bag", nil, true)
		state.ui.npc, state.ui.scene = npc, state.sceneKey -- 멀어지면 닫힌다(2026-11-19 검토 ③ — 이벤트 상점만 이것이 없어 사냥터까지 따라왔다)
		return true
	end
	state.openNpc = function(npc): boolean
		-- 만나면 열림(2026-10-16 — 호감도 대신): 그 사람에게 처음 말을 걸면 인사(누구이고 무엇을 하는지)를 나누고, 끝나면 그 기능이 열려 바로 그 창이 뜬다
		if Bond.isMeet(npc.id) and state.bond and not (state.bond.met or {})[npc.id] then
			local m = Bond.DATA.meet[npc.id]
			Talk.start(npc, m.lines, npc.role, function()
				task.spawn(function()
					local ok, res = pcall(Net.Invoke, "Bond", "meet", npc.id)
					if ok and res and res.view then
						state.setBond(res.view, res.note)
						if res.ok and state.view and state.view:npcNear(state.body.x, state.body.y) == npc then
							state.openNpc(npc) -- 열린 그 창을 바로
						end
					end
				end)
			end, "인사")
			return true
		end
		local kind = Items.data.NPCDO[npc.id]
		local who = if npc.role and npc.name then npc.role .. " " .. npc.name else nil -- 창의 제목(대장장이 · 창고지기가 마을 · 도시에 따로 있다 — 2026-10-16)
		ForgeWindow.opener = who -- (창고는 계정의 것이라 제목이 늘 「창고」다)
		local level = state.me.level
		if kind == "daily" then
			-- 의뢰 게시판: 일일 의뢰 창(Lv.10부터 — 그 앞에는 「Lv.10부터 의뢰를 받을 수 있다」는 말만 뜬다)
			local dregion = Daily.regionAt(state.sceneKey, npc.id)
			local dboard = dregion and Daily.DATA.boards[dregion]
			if not dboard or level < math.max(Daily.FROM, dboard.from or 0) then
				return false -- 아직 열리지 않았다(은달 항구의 의뢰소는 Lv.30부터 — 그 앞에는 그냥 말을 건다)
			end
			if state.fetchDaily then
				state.fetchDaily() -- 날이 바뀌었으면 새 의뢰가 온다
			end
			Windows.open("daily", Daily.regionAt(state.sceneKey, npc.id), true) -- 그 게시판의 지역(초승달 마을 · 은달 항구 — 2026-10-16)
		elseif kind == "rift" then
			-- 토벌대장: 토벌 창(단계 · 남은 보상 — 들어가는 레벨은 단계마다 창이 가른다)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Rift", "view")
				if ok and res then
					state.rift = res
					Windows.refresh(state.me)
				end
			end)
			Windows.open("rift", nil, true)
		elseif kind == "guild" then
			-- 회관 접수원 다솜(2026-11-24): 길드 창을 「다솜 앞」으로 연다(길드 만들기 · 길드 하우스 열기 · 들어가기)
			Windows.open("guild", "clerk", true)
		elseif kind == "auction" then
			-- 경매사: 경매장 창(넓은 창 — 다른 창을 닫고 혼자 뜬다). 메뉴의 「경매장」(Y)으로 여는 것과 같은 창이다(메이플 옥션 방식 — 주민에게서 멀어져도 닫히지 않는다)
			Windows.open("auction", nil, true)
		elseif kind == "hall" then
			-- 명예의 전당의 비석: 그 비석의 순위판을 연다(hall_level → "level")
			Windows.open("hall", string.match(npc.id, "^hall_(%a+)$") or "level", true)
		elseif kind == "coinshop" then
			-- 보스 주화(2026-11-05 — design/bosscoin.js): 화롯골의 대장장이 숯돌 = 「숯돌의 화로」 창(그 사람이 맡은 세트 — 화심 세트)과 가방
			local setId = nil
			for _, st in require(lune.sim.bosscoin).DATA.sets do
				if st.npc == npc.id then
					setId = st.id
				end
			end
			Windows.close("shop")
			Windows.open("coinshop", setId)
			Windows.open("bag", nil, true)
		elseif kind == "shop" then
			openService("merchant")
		elseif kind == "smith" then
			-- 대장장이: 강화가 열린 뒤(Lv.8)에는 강화 창부터, 그 전에는 상점부터(상점에서 「제작하러 가기」로 재료 제작을 한다 — 제작은 Lv.1부터)
			openService("forge", if level >= Items.data.OPEN.forge then "enhance" else "craft") -- 강화가 열리기 전(Lv.8)에는 제작 탭부터
		elseif kind == "store" and level >= Items.data.OPEN.store then
			openService("store")
		else
			return false
		end
		Talk.close()
		state.ui.npc, state.ui.scene = npc, state.sceneKey
		return true
	end
	Windows.init({
		me = function()
			return state.me
		end,
		bag = function()
			return state.bag
		end,
		reroll = function() -- 윤슬 조각으로 굴려 둔 것 { id, before, after }(큐브 창 — 2026-11-10 · 서버가 쥐고 있다)
			return state.reroll
		end,
		party = function()
			return state.party
		end,
		myId = function() -- 내 번호(월드맵이 파티원 가운데 나를 뺀다 — 2026-10-18)
			return state.myId
		end,
		quests = function()
			return state.quests
		end,
		-- 길찾기를 켠 퀘스트 · 일일 의뢰의 모습(월드맵의 「가는 길」이 그 퀘스트를 따른다)
		navi = function()
			return state.navi
		end,
		setNavi = function(key: string) -- 지도 창의 「길찾기」(2026-11-19 — 같은 것을 다시 누르면 끈다 · 알리미의 단추와 같은 길)
			if QuestHud.onNavi then
				QuestHud.onNavi(key)
			end
		end,
		-- 월드맵의 「순간이동」(2026-12-07 S674 — sim/tele.luau): 서버가 돌 · 떠나는 곳 · 가는 곳을 다시 본다 → 갔으면 지도 창을 닫는다 · 못 가면 까닭을 머리 위에
		teleport = function(key: string)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Tele", key)
				if ok and res and res.ok then
					Windows.close("map")
				elseif ok and res and res.msg and state.fx and state.body then
					state.fx:float(res.msg, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end)
		end,
		-- 명예의 전당의 순위(서버에 묻는다)
		rank = function()
			return Net.Invoke("Rank")
		end,
		-- 관리자의 시험용 명령(서버가 계정 번호로 가린다 — 관리자가 아니면 nil이 온다)
		admin = function(what: string, a: any, b: any, c: any)
			local ok, got = pcall(Net.Invoke, "Admin", what, a, b, c)
			return if ok then got else nil
		end,
		-- 관리 창의 「보스 크기」: 보스의 그림만 그 크기(제가 드린 서 있는 그림의 몇 %)로 바꿔 그려 본다 — 싸움의 자리는 설계값(combat의 story.show) 그대로다. 값 없이 부르면 지금 크기(%)만 돌려준다
		bossShow = function(percent: number?): number?
			local base = 1
			for _, def in COMBAT.mobs do
				if def.story and def.story.show then
					base = def.story.show
					break
				end
			end
			-- 고운 그림(동작에 k가 적힌 것)이 하나도 없으면 바꿔 볼 것이 없다 → nil(관리 창이 그 줄을 그리지 않는다). 2026-10-12부터 보스의 동작은 도트 그림이라 지금은 없다
			local fine = false
			for _, char in CHARS.chars do
				for _, clip in char.clips do
					if clip.k then
						fine = true
					end
				end
			end
			if not fine then
				return nil
			end
			if percent then
				Sprite.preview = percent / 100 / base
			end
			return math.floor(Sprite.preview * base * 100 + 0.5)
		end,
		npcNames = function()
			return state.npcNames
		end,
		-- 내가 있는 장면(월드맵이 내 자리를 찍는다)
		scene = function()
			return state.sceneKey
		end,
		-- 같은 맵에 있는 다른 사람들(파티 창의 초대 목록 — 서버의 목록을 받기 전에 대신 쓴다)
		others = function()
			return if state.others then state.others:roster() else {}
		end,
		-- 이 서버의 사람들(2026-11-21 — 초대는 이 서버의 누구에게나: 서버가 Party "who"에 답한 것 · 아직이면 nil) { { id, name, class, level, scene } … }
		who = function()
			return state.serverWho
		end,
		-- 문을 따라 그 맵까지 가는 길이 있는가(파티 창이 다른 맵의 파티원에게 「길찾기」 단추를 보일지 — 지도 창의 길찾기와 같은 길)
		pathTo = function(from: string, to: string): boolean
			return Navi.path(from, to, state.quests) ~= nil
		end,
		ui = state.ui,
		openService = openService,
		-- 강화 창에 장비를 올린다(가방 · 장비 창의 「올리기」)
		toForge = function(id: number)
			ForgeWindow.put(state.ui, id, state.bag)
			Windows.refresh(state.me)
		end,
		-- 열린 창이 바뀌었다: 가방 옆에 무엇이 열려 있는지 적어 두고 모두 다시 그린다
		changed = function()
			state.ui.service = if Windows.isOpen("forge") then "forge" elseif not Windows.isOpen("shop") then nil elseif Windows.argOf("shop") == "store" then "store" else "shop"
			if not Windows.isOpen("forge") then
				state.ui.forgeTarget, state.ui.forgeMat, state.ui.forgeResult = nil, nil, nil
			end
			local openSet = {}
			for _, w in Windows.all() do
				openSet[w.id] = Windows.isOpen(w.id)
			end
			Hud.setOpen(openSet)
			if openSet.auction then
				Hud.markMenu("auction", false) -- 경매장을 열었다: 「팔림」의 점을 끈다
				phoneMark()
			end
			GainLog.setCovered(Windows.sideOpen("right"))
			QuestHud.setCovered(Windows.sideOpen("right")) -- 오른쪽 창이 퀘스트 알리미의 자리를 덮는다 — 그동안은 알리미를 감춘다(글이 겹쳐 비친다)
			QuickEdit.setOpen(Windows.isOpen("skill") or Windows.isOpen("bag")) -- 스킬 · 소비 아이템을 골라 놓는 것은 그 창이 열려 있을 때(칸끼리 끄는 것은 늘 된다)
			Windows.refresh(state.me)
		end,
		-- 퀵슬롯에 스킬을 놓는 일(스킬 창이 스킬을 고르거나 끌 때 부른다 — ui/quickEdit.luau)
		quick = QuickEdit,
		send = function(name: string, ...)
			-- 쓰러져 있으면 서버가 말없이 거절하는 것(S722): 스킬 창의 「-」 · 스킬 초기화 · 능력치 초기화 — 눌러도 아무 일이 없던 까닭을 알린다(서버 SkillDown · onSkillReset · StatReset의 alive)
			if state.dead and (name == "SkillDown" or name == "SkillReset" or name == "StatReset") then
				Guide.toast("쓰러져 있다", "bad")
				return
			end
			Net.FireServer(name, ...)
		end,
		-- 기간 이벤트의 상점에서 하나를 산다(2026-10-29 — 서버 EventTrade): 알림을 머리 위에 · 계정의 상점 상태(가진 탈것 · 펫 · 스킨 · 산 수)를 새로
		-- 경매장의 「완료」 탭 노란 점(2026-10-31 사용자 "세부ui에서는 노란점 표시가 없어서"): 팔린 것이 생겼다 · 그 탭을 열었다
		auctionSold = function(): boolean
			return state.auctionSold == true
		end,
		auctionSeen = function()
			state.auctionSold = false
		end,
		eventBuy = function(evId: string, itemId: string)
			local ok, res = pcall(Net.Invoke, "EventTrade", evId, itemId)
			if ok and res then
				if res.view and res.view.list then
					state.cash = res.view
				end
				if res.msg and state.fx and state.body then
					state.fx:float(res.msg, state.body.x, state.body.y - 46, if res.ok then Effects.MINT else Effects.HURT, 1.6)
				end
				if res.ok and res.big and res.msg then
					pcall(Guide.banner, res.msg, nil, 4) -- 달가루 랜덤 상자의 대박(2026-10-29): 화면 위 큰 알림
				end
				if state.me then
					Windows.refresh(state.me)
				end
			end
			return if ok then res else nil
		end,
		-- 키 설정 창에 늘어놓는 "하는 일"
		actions = function()
			local out = {
				{ action = "left", name = "왼쪽으로" },
				{ action = "right", name = "오른쪽으로" },
				{ action = "up", name = "문 · 주민" },
				{ action = "down", name = "아래 발판" },
				{ action = "jump", name = "뛰기" },
				{ action = "pickup", name = "줍기" },
				{ action = "ride", name = "탈것 타기 · 내리기" },
			}
			for _, w in Windows.list() do
				table.insert(out, { action = "win:" .. w.id, name = w.name })
			end
			-- 스킬의 키는 여기서 바꾸지 않는다 — 스킬은 스킬 창에서 퀵슬롯에 놓고, 여기서는 칸의 키만 바꾼다
			for i = 1, Quick.N do
				table.insert(out, { action = "slot:" .. i, name = Format.fill(QUICK.words.slot, { n = i }) })
			end
			return out
		end,
		-- 조작 타입(2026-11-24 저녁 — 키 설정 창의 맨 아래 줄): 지금 타입 · 바꾸기
		keyType = function()
			return state.keyType or "arrow"
		end,
		setKeyType = function(id: string)
			if state.setKeyType then
				state.setKeyType(id)
			end
		end,
		saveKeys = function()
			Net.FireServer("Keys", Input.export())
			drawKeyHints()
			state.relabelUp()
		end,
		resetKeys = function()
			Input.reset()
		end,
		-- 출석 · 업적(2026-10-15): 서버가 준 판 · 받기(서버가 정한다). 창을 열 때 지금의 것을 받아 온다
		attend = function()
			return state.attend
		end,
		attendFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Attend", "view")
				if ok and res and res.view then
					state.attend = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		attendDo = function(action: string, k: number?) -- k = 받을 칸(claim — 2026-11-30 골라 받기)
			local ok, res = pcall(Net.Invoke, "Attend", action, k)
			if not ok or not res then
				return nil
			end
			state.attend = res.view
			return res
		end,
		-- 이벤트 창(2026-11-24 — ui/eventWindow.luau): 배너를 누르면 그 이벤트의 창 · 받을 것이 있는가(배너의 노란 점)
		eventOpen = function(e)
			if e and e.win and Windows.info(e.win) then
				Windows.open(e.win)
			end
		end,
		-- 관리자 미리 보기(2026-11-24 밤): 지금 건 날짜(초 — 없으면 nil) · 날짜를 건다("2026-12-03" · 끄기 = "") · 이 계정의 이벤트 기록을 지운다. 서버가 관리자인지 다시 본다
		eventShift = function()
			return state.evShift
		end,
		eventPreview = function(date: string)
			task.spawn(function()
				local ok, got = pcall(Net.Invoke, "Admin", "evdate", date, nil, nil)
				if ok and typeof(got) == "table" and typeof(got.msg) == "string" then
					Guide.toast(got.msg)
				end
			end)
		end,
		eventReset = function()
			task.spawn(function()
				local ok, got = pcall(Net.Invoke, "Admin", "evreset", nil, nil, nil)
				if ok and typeof(got) == "table" and typeof(got.msg) == "string" then
					Guide.toast(got.msg)
				end
				state.cd, state.wn = nil, nil
				if state.fetchCountdown then
					state.fetchCountdown()
				end
			end)
		end,
		eventReady = function(id: string): boolean
			local me = state.me
			if not me then
				return false
			end
			return (id == "countdown" and (me.cdReady or 0) > 0) or (id == "winter" and (me.wnReady or 0) > 0) or (id == "xmas" and (me.xmReady or 0) > 0) or (id == "chick" and (me.ckReady or 0) > 0)
		end,
		-- 병아리 지원(2026-12-05 S649 — ui/chickWindow.luau · sim/chick.luau): 서버가 준 판 · 받기(서버가 정한다)
		chick = function()
			return state.ck
		end,
		chickFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Chick", "view", false)
				if ok and res then
					state.ck = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		chickDo = function(action: string, a: any)
			local ok, res = pcall(Net.Invoke, "Chick", action, a)
			if not ok or not res then
				return nil
			end
			state.ck = res.view
			if res.cash and res.cash.list then
				state.cash = res.cash -- 새로 받은 펫 · 이름표
			end
			return res
		end,
		-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — ui/winterWindow.luau): 서버가 준 판 · 하는 일(모으기 · 치우기 · 사기 · 버닝 · 패스 — 서버가 정한다)
		winter = function()
			return state.wn
		end,
		winterFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Winter", "view", false)
				if ok and res and res.view then
					state.wn = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		winterDo = function(action: string, a: any?)
			local ok, res = pcall(Net.Invoke, "Winter", action, if a == nil then false else a)
			if not ok or not res then
				return nil
			end
			state.wn = res.view
			if res.cash and res.cash.list then
				state.cash = res.cash -- 새로 받은 탈것 · 펫 · 스킨 · 남은 루나
			end
			if res.ok and res.big and res.msg then
				pcall(Guide.banner, res.msg, nil, 4) -- 달가루 랜덤 상자의 대박
			end
			return res
		end,
		-- 겨울 카운트다운(2026-11-24 — ui/countdownWindow.luau): 서버가 준 판 · 받기(서버가 정한다)
		countdown = function()
			return state.cd
		end,
		countdownFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Countdown", "view")
				if ok and res and res.view then
					state.cd = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		countdownDo = function(action: string)
			local ok, res = pcall(Net.Invoke, "Countdown", action)
			if not ok or not res then
				return nil
			end
			state.cd = res.view
			return res
		end,
		-- 크리스마스(2026-11-28 — ui/xmasWindow.luau · sim/xmas.luau): 서버가 준 판 · 받기(서버가 정한다)
		xmas = function()
			return state.xm
		end,
		-- 루돌프 레이싱(2026-12-08 S680 → 2026-12-09 S686 혼자 달리기 — ui/raceWindow.luau: 이벤트 창의 배너로 여는 창): 서버가 준 판 · 「달리기」(서버가 마을인지 · 열렸는지 본다)
		race = function()
			return state.race
		end,
		raceFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Race", "view")
				if ok and res and res.view then
					state.race = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		raceDo = function(action: string)
			if action == "start" then
				return require(script.Parent.raceView).begin() -- (열리면 창을 모두 닫고 화면 가득 달리는 판 — raceView.luau)
			end
			local ok, res = pcall(Net.Invoke, "Race", action)
			if not ok or not res then
				return nil
			end
			if res.view then
				state.race = res.view
			end
			return res
		end,
		xmasFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Xmas", "view")
				if ok and res and res.view then
					state.xm = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		xmasDo = function(action: string)
			local ok, res = pcall(Net.Invoke, "Xmas", action)
			if not ok or not res then
				return nil
			end
			state.xm = res.view
			if res.cash and res.cash.list then
				state.cash = res.cash -- 새로 받은 꾸밈 · 펫
			end
			return res
		end,
		ach = function()
			return state.ach
		end,
		achFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Achieve", "view")
				if ok and res and res.view then
					state.ach = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		-- 2편의 도시 생활(2026-10-16): 서버가 준 상태 · 받기 · 선물(서버가 정한다 — 선물은 그 사람 앞이어야 한다)
		bond = function()
			return state.bond
		end,
		bondFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Bond", "view")
				if ok and res and res.view then
					state.setBond(res.view)
				end
			end)
		end,
		bondDo = function(action: string, a: any, b: any)
			local ok, res = pcall(Net.Invoke, "Bond", action, a, b)
			if not ok or not res then
				return nil
			end
			if res.view then
				state.setBond(res.view, res.note)
			end
			return res
		end,
		nearNpc = function(id: string): boolean
			local body = state.body
			for _, n in SCENES.scenes[state.sceneKey].npcs or {} do
				if n.id == id and body and math.abs(n.x - body.x) <= 60 and math.abs(n.y - body.y) <= 40 then
					return true
				end
			end
			return false
		end,
		-- 수정 틈 토벌: 내 기록(남은 보상) · 들어가기(서버가 정한다 — 토벌대장 앞이어야 한다. 들어가면 서버가 옮긴다)
		rift = function()
			return state.rift
		end,
		-- 같은 맵에 파티원이 있는가(던전 창의 「파티 입장」 — 2026-10-21)
		partyHere = function(): boolean
			for _, m in (state.party and state.party.members) or {} do
				if m.id ~= state.myId and m.scene == state.sceneKey then
					return true
				end
			end
			return false
		end,
		-- 주간 보스(2026-10-24): 서버의 마지막 대답 { ok, why, view = { done, reset } } · 묻기 / 들어가기
		week = function()
			return state.week
		end,
		-- 스케줄러(2026-11-03 — 메뉴 → 「스케줄러」): 서버의 마지막 대답 { daily, weekly, dayLeft, weekLeft }(sim/schedule.luau) · 묻기(창을 열 때 · 탭을 바꿀 때 — 대답이 오면 창을 다시 그린다)
		schedule = function()
			return state.schedule
		end,
		scheduleFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Schedule")
				if ok and typeof(res) == "table" then
					res.at = os.clock() -- (받은 때 — 창이 「다음 초기화까지」를 1초마다 줄여 적는다 · 2026-12-11 S722)
					state.schedule = res
					Windows.refresh(state.me)
				end
			end)
		end,
		-- 스케줄러의 바로가기(2026-11-27 — 줄의 「→」): 서버가 그 자리로 옮긴다(옮겨지면 창을 닫는다) · 출석 줄 = 출석 창 · 못 가면 머리 위에 까닭
		scheduleGo = function(id: string)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "ScheduleGo", id)
				if not ok or typeof(res) ~= "table" then
					return
				end
				if res.ok and res.attend then
					pcall(Windows.open, "attend")
				elseif res.ok then
					pcall(Windows.close, "schedule")
				elseif res.msg and state.fx and state.body then
					state.fx:float(res.msg, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end)
		end,
		-- 파티 찾기(2026-11-05 — 그 보스의 문 → 보스 창의 [파티 찾기]): 서버의 마지막 대답 { ok, why, boss, rooms, mine, here, max, steps, titleMax }(world.luau의 "Finder" · sim/finder.luau) · 묻기(그 보스) · 하기
		finder = function()
			return state.finder
		end,
		finderFetch = function(boss: any)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Finder", "view", boss, nil, nil)
				if ok and typeof(res) == "table" then
					-- (물어본 대답은 까닭이 없다 — 앞의 까닭을 잠깐(4초) 남긴다. 2026-12-11 S722: 전에는 3초마다 오는 새 판에 앞의 까닭을 끝없이 다시 붙여,
					--  거절의 빨간 줄이 다른 방을 골라도 다음 성공까지 남았다)
					res.why = if state.finder and state.finderWhyAt and os.clock() - state.finderWhyAt < 4 then state.finder.why else nil
					state.finder = res
					Windows.refresh(state.me)
				end
			end)
		end,
		finderDo = function(action: string, a: any, b: any, c: any)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Finder", action, a, b, c)
				if ok and typeof(res) == "table" then
					state.finder = res
					state.finderWhyAt = if res.why then os.clock() else nil
					Windows.refresh(state.me)
				end
			end)
		end,
		-- 길드(2026-11-24 — ui/guildWindow.luau): 서버의 마지막 대답의 화면({ guild, rule, ask, who, why }) · 다시 읽기 · 일(만들기 · 초대 · 나가기 …)
		-- 친구 · 귓속말(2026-11-27 — ui/friendWindow.luau): 서버의 마지막 대답의 화면({ rows, count, max, ins, outs, why }) · 다시 읽기 · 일(done = 끝났을 때 (ok, 까닭) — 친구 신청 상자) ·
		--  귓속말(2026-11-28: 채팅의 보낼 곳이 그 사람에게로 바뀐다 — 전에는 채팅 칸을 「/w 이름 」으로 열었다)
		friend = function()
			return state.friend
		end,
		friendFetch = function()
			state.friendFetch()
		end,
		friendDo = function(action: string, a: any, done: any)
			state.friendDo(action, a, done)
		end,
		friendWhisper = function(name: string)
			Chat.whisper(tostring(name))
		end,
		guild = function()
			return state.guild
		end,
		guildFetch = function()
			state.guildFetch()
		end,
		guildDo = function(action: string, a: any, b: any)
			state.guildDo(action, a, b)
		end,
		-- 길드 보스 · 랭킹 · 스킬 · 직급(2026-11-24 저녁): 판 · 랭킹의 판 · 까닭 · 다시 읽기 · 일
		war = function()
			return state.war
		end,
		warBoard = function()
			return state.warBoard
		end,
		warWhy = function()
			return state.warWhy
		end,
		guildBusy = function() -- 서버의 대답을 기다리는 중이면 창을 덮는 글(2026-11-24 밤)
			return state.guildBusy and state.guildBusy.text or nil
		end,
		warFetch = function()
			state.warFetch()
		end,
		warDo = function(action: string, a: any, b: any)
			state.warDo(action, a, b)
		end,
		inTown = function() -- 마을인가(길드 창의 「길드 하우스로」 — 2026-11-24 2차)
			return Town.is(state.sceneKey)
		end,
		inGuildHouse = function()
			return typeof(state.sceneKey) == "string" and SCENES.base(state.sceneKey) == "ct_guild"
		end,
		weekDo = function(action: string, id: any, mode: any, party: boolean?, practice: boolean?) -- practice = 연습으로 들어간다(2026-11-10)
			local ok, res = pcall(Net.Invoke, "Week", action, id, mode, party == true, practice == true)
			if not ok or not res then
				return nil
			end
			state.week = res
			if not res.ok and res.why and state.fx and state.body then
				state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
			end
			Windows.refresh(state.me)
			return res
		end,
		riftDo = function(action: string, id: any, party: boolean?)
			local ok, res = pcall(Net.Invoke, "Rift", action, id, party == true) -- party = 던전에 파티로 들어간다(2026-10-21)
			if not ok or not res then
				return nil
			end
			state.rift = res
			if not res.ok and res.why and state.fx and state.body then
				state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
			end
			Windows.refresh(state.me)
			return res
		end,
		achDo = function(action: string, id: string?)
			local ok, res = pcall(Net.Invoke, "Achieve", action, id)
			if not ok or not res then
				return nil
			end
			state.ach = res.view
			return res
		end,
		-- 달빛 상점(2026-10-20): 서버의 상점 상태(Cash.view — 상품마다 살 수 있나 · 산 수 · 보관함) · 구매(서버가 한도를 보고 로블록스의 구매 창을 띄운다) · 받기 · 이름 바꾸기
		cash = function()
			return state.cash
		end,
		cashFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Cash", "view")
				if ok and res and res.list then
					state.cash = res
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		cashDo = function(action: string, a: any)
			local ok, res = pcall(Net.Invoke, "Cash", action, a)
			if not ok or not res then
				return nil
			end
			if res.list then
				state.cash = res -- 받기는 새 상태를 같이 준다
			end
			return res
		end,
		openRename = function()
			Windows.open("cash", "rename", true) -- 가방에서 이름 바꾸기 주문서를 썼다 → 이름을 적는 칸
		end,
		-- 꺼낸 상자 결과물의 선물(2026-11-11): 가방의 「선물하기」 → 닉네임을 적는 칸
		openGiftItem = function(id: string)
			Windows.open("cash", "giftItem:" .. tostring(id), true)
		end,
		-- 염색약(2026-10-22): 가방 · 퀵슬롯에서 쓰면 색을 고르는 창(part = point · robe) · 내 직업 · 지금 색(창의 미리보기)
		openDye = function(part: string)
			Windows.open("cash", "dye:" .. part, true)
		end,
		-- 선택 상자(2026-11-10 상자 판매 바로잡기): 가방 · 퀵슬롯에서 쓰면 그 상자의 것을 고르는 창
		openPick = function(box: string)
			Windows.open("cash", "pick:" .. tostring(box), true)
		end,
		myClass = function()
			return state.who
		end,
		myLook = function()
			return state.me and state.me.look
		end,
		-- 일일 의뢰: 서버가 준 상태 · 받기와 내기(서버가 정한다 — 게시판 앞이어야 한다)
		daily = function()
			return state.daily
		end,
		dailyDo = function(action: string, region: string, i: number)
			local ok, res = pcall(Net.Invoke, "Daily", action, region, i)
			if not ok or not res then
				return
			end
			state.daily = res.view
			if res.reward then
				Music.sfx("success")
				if state.fx then
					state.fx:float(Format.fill(Daily.WORDS.got, { name = res.reward.name }), state.body.x, state.body.y - 84, Effects.GOLD, 2.2)
					if res.reward.dust > 0 then
						state.fx:float(Format.fill(Daily.WORDS.bonus, { n = res.reward.dust }), state.body.x, state.body.y - 98, Effects.MINT, 2.6)
					end
				end
			elseif not res.ok and res.why and state.fx then
				state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
			end
			if state.drawQuests then
				state.drawQuests()
			end
		end,
		-- 경매장: 서버에 부탁하고 답을 기다린다(창이 그 답으로 다시 그린다 — ui/auctionWindow.luau). 답이 없으면 nil
		market = function(action: string, a: any, b: any, c: any, d: any)
			local ok, res = pcall(Net.Invoke, "Market", action, a, b, c, d)
			if ok and typeof(res) == "table" then
				return res
			end
			return nil
		end,
		-- 소리 설정을 바꿨다: 계정에 저장한다
		saveSound = function()
			Net.FireServer("Sound", ViewOpts.into(Music.export())) -- 소리 · 화면 설정을 한 표로
		end,
	})
	-- 폰 단추의 지금 쪽이 화면에 보이는 칸들(2026-11-25): 1쪽(touchBase) 위에 그 쪽(touchPages[쪽 - 1])을 얹은 것
	state.touchShown = function()
		local base = state.touchBase or state.touchSlots or {}
		local p = state.touchPage or 1
		return Quick.merge(base, if p >= 2 and state.touchPages then state.touchPages[p - 1] else nil)
	end
	-- 「페이지」 단추(2026-11-25): 다음 쪽으로(끝 쪽 다음은 1쪽) — 칸 단추에 그 쪽의 것이 뜬다. 「단추 배치」 중이면 그 쪽을 배치한다
	state.touchFlip = function()
		state.touchPage = (state.touchPage or 1) % Quick.PAGES + 1
		state.touchSlots = state.touchShown()
		Touch.setPage(state.touchPage, Quick.PAGES)
		drawKeyHints()
	end
	-- 지금 쓰는 배치: 스마트폰 단추가 켜져 있으면 단추 배치(touchSlots), 아니면 PC의 퀵슬롯(slots). 스킬 창 · 가방에서 놓는 것도 지금 쓰는 쪽에 놓인다
	local quickHooks = {
		slots = function()
			return if Touch.on then state.touchSlots else state.slots
		end,
		-- 칸들을 바꿨다: 화면은 바로 고치고 서버에 알린다. 서버가 가진 칸들이 돌아오면 그것으로 맞춘다(받아들이지 않았으면 되돌아간다)
		apply = function(next)
			local touch = Touch.on
			local page = if touch then (state.touchPage or 1) else 1
			-- 2쪽부터(2026-11-25): 점프 · 상호작용은 1쪽에서만 옮긴다 — 그 쪽에서 옮기려 했으면(끌기 · 목록에서 고르기) 받지 않는다
			if touch and page >= 2 and state.touchBase then
				for k = 1, Quick.N do
					if (Quick.act(next[k]) ~= nil or Quick.act(state.touchBase[k]) ~= nil) and next[k] ~= state.touchBase[k] then
						if state.fx and state.body then
							state.fx:float("점프 · 상호작용은 1쪽에서 옮깁니다", state.body.x, state.body.y - 46, Effects.MINT, 1.6)
						end
						return
					end
				end
			end
			local function put(value)
				if touch then
					state.touchSlots = value
					if page >= 2 then
						state.touchPages = state.touchPages or Quick.blankPages()
						state.touchPages[page - 1] = Quick.pageFix(value, state.touchBase)
					else
						state.touchBase = value
					end
				else
					state.slots = value
				end
			end
			put(next)
			state.slotSeq = (state.slotSeq or 0) + 1
			local seq = state.slotSeq
			drawKeyHints()
			task.spawn(function()
				local ok, result
				if touch then
					ok, result = pcall(Net.Invoke, "TouchSlots", if page >= 2 then Quick.pageFix(next, state.touchBase) else next, page)
				else
					ok, result = pcall(Net.Invoke, "Slots", next)
				end
				if ok and typeof(result) == "table" and seq == state.slotSeq and (not touch or page == (state.touchPage or 1)) then
					put(result)
					drawKeyHints()
					Windows.refresh(state.me)
				end
			end)
		end,
		-- 그 스킬을 퀵슬롯에 놓을 수 있는가: ok · passive(늘 켜져 있는 것) · unlearned(아직 안 배웠다) · later(게임에 아직 없다). kind = 스킬의 갈래
		state = function(id: string, kind: string?): string
			if state.Seq.of(id) then
				return "ok" -- 시퀀스(2026-10-30): 비어 있어도 칸에 놓는다
			end
			local def = COMBAT.skills[id]
			if def and def.who == state.who then
				return if state.me and (state.me.skills[id] or 0) > 0 then "ok" else "unlearned"
			end
			-- 버프 · 설치 · 소환: 배웠으면 칸에 놓는다(누르면 걸린다 · 놓인다)
			if Buffs.is(id) then
				return if state.me and Buffs.learned(kitHero(), id) then "ok" else "unlearned"
			end
			local placedDef = COMBAT.placed[id]
			if placedDef and placedDef.who == state.who then
				return if state.me and (state.me.skills[id] or 0) > 0 then "ok" else "unlearned"
			end
			-- 2~4차의 쓰는 스킬
			local castDef = COMBAT.cast[id]
			if castDef and castDef.who == state.who then
				return if state.me and (state.me.skills[id] or 0) > 0 then "ok" else "unlearned"
			end
			-- 1차의 온오프 사출기: 배웠으면 칸에 놓는다(누르면 켜고 끈다). 핵심 장치 · 패시브는 늘 켜져 있다
			local kitSkill = KitSim.skill(id)
			if kitSkill and kitSkill.who == state.who and kitSkill.role == "toggle" then
				return if state.me and (state.me.skills[id] or 0) > 0 then "ok" else "unlearned"
			end
			return if kind == "passive" or kind == "core" then "passive" else "later"
		end,
		changed = function()
			if state.me then
				Windows.refresh(state.me)
			end
		end,
	}
	QuickEdit.init(quickHooks)
	Windows.register("stat", StatWindow)
	Windows.register("skill", SkillWindow)
	Windows.register("seq", require(script.Parent.ui.seqWindow)) -- 시퀀스(스킬 창의 「시퀀스」 단추 — 2026-10-30 · 메이플)
	Windows.register("keys", KeysWindow)
	Windows.register("sound", SoundWindow)
	Windows.register("channel", require(script.Parent.ui.channelWindow)) -- 채널(2026-11-12 — 메뉴에서 · 서버 World.onChannel)
	Windows.register("daily", DailyWindow) -- 일일 의뢰(마을의 의뢰 게시판 앞에서 ↑)
	Windows.register("attend", AttendWindow) -- 출석(메뉴 → 「출석」 · 그날 처음 들어오면 한 번)
	Windows.register("achieve", AchieveWindow) -- 업적(메뉴 → 「업적」)
	Windows.register("coupon", CouponWindow) -- 쿠폰(메뉴 → 「쿠폰」 — 2026-10-21)
	Windows.register("countdown", require(script.Parent.ui.countdownWindow)) -- 겨울 카운트다운(메뉴 「소식」 — 2026-11-24 · 카운트다운이 시작한 날부터 받는 기간의 끝까지만 메뉴에 보인다)
	-- Studio에서만(2026-11-24): Workspace의 속성 LuneDate("2026-12-05")가 있으면 이벤트 창 · 겨울 카운트다운 · 겨울 이벤트의 시계를 그 날로 — 서버(world.luau)와 같은 값으로 미리 본다
	pcall(function()
		if game:GetService("RunService"):IsStudio() then
			require(lune.sim.eventTab).previewDate(workspace:GetAttribute("LuneDate"))
		end
	end)
	Windows.register("winter", require(script.Parent.ui.winterWindow)) -- 겨울 이벤트 「눈꽃 달밤」(이벤트 창의 배너로 연다 — 2026-11-24 · 12월 3일부터)
	Windows.register("xmas", require(script.Parent.ui.xmasWindow)) -- 크리스마스의 선물(이벤트 창의 배너로 연다 — 2026-11-28 · 12월 24일 ~ 26일)
	Windows.register("race", require(script.Parent.ui.raceWindow)) -- 루돌프 레이싱(이벤트 창의 배너로 연다 — 2026-12-08 S680 · 12월 8일 ~ 1월 27일)
	Windows.register("chick", require(script.Parent.ui.chickWindow)) -- 병아리 지원(이벤트 창의 배너로 연다 — 2026-12-05 · 병아리 지원을 받는 계정에게만 배너가 있다)
	if require(lune.data["yut.generated"]).live then -- (2026-12-07 S671 사용자 「지금은 게임에 넣지마」 — 공방 design/yut.js live = false면 창을 등록하지 않는다 = 메뉴에 없다)
		Windows.register("yut", require(script.Parent.ui.yutWindow)) -- 윷놀이(2026-12-07 S670 — 메뉴 「함께」에서 · 서버 yutGame.luau)
		require(script.Parent.ui.yutWindow).init(Net, Windows) -- (내 판이 시작되면 창이 저절로 열린다 · 판이 바뀌면 YutState)
	end
	Windows.register("event", require(script.Parent.ui.eventWindow)) -- 이벤트(메뉴 「소식」 — 2026-11-24 · 열린 이벤트마다 배너 하나 → 누르면 그 이벤트의 창)
	Windows.register("notice", require(script.Parent.ui.noticeWindow)) -- 공지(메뉴 → 「공지」 — 2026-11-14: 디스코드 📢공지 채널의 글 그대로)
	Windows.register("coinshop", require(script.Parent.ui.coinWindow)) -- 숯돌의 화로(2026-11-05 — 보스 주화: 심장핵 + 불씨핵 → 화심 주화 → 화심 세트)
	Windows.register("finder", require(script.Parent.ui.finderWindow)) -- 파티 찾기(그 보스의 문 → 보스 창의 [파티 찾기] — 2026-11-05 · 같은 서버 · 로스트아크의 레이드 파티 찾기 꼴)
	Windows.register("cube", require(script.Parent.ui.cubeWindow)) -- 윤슬 조각의 큐브 창(2026-11-10 — 메이플 큐브처럼 BEFORE · AFTER를 고른다 · 장비 상세의 「옵션 재설정」)
	Windows.register("odds", require(script.Parent.ui.oddsWindow)) -- 확률 창(2026-11-07 — 「확률 보기」: 윤슬 조각 · 펫 상자 · 탈것 상자 · 로블록스 확률형 아이템 규정)
	Windows.register("schedule", require(script.Parent.ui.scheduleWindow)) -- 스케줄러(메뉴 → 「스케줄러」 — 2026-11-03 · 메이플 스케줄러처럼 일일 · 주간 할 일)
	Windows.register("cash", CashWindow) -- 달빛 상점의 판(창으로는 이름 바꾸기 칸 · 염색만 — 가방에서 주문서 · 염색약을 쓰면. 상점은 들어가는 공간: cashShop.luau)
	CashWindow.ctx = Windows.context() -- (염색 창의 제목이 내 직업을 본다 — 살라맨더는 「머리 색」)
	-- 가방의 캐시 탭(2026-10-21): 펫 꺼내기 · 넣기 · 탈것 타기 · 내리기 · 지금 꺼낸 것 · 상품의 이름(창 ctx에 더한다)
	do
		local wctx = Windows.context()
		wctx.togglePet = state.togglePet
		wctx.petOne = state.petOne
		wctx.cosOut = state.cosOut -- 상자 결과물 꺼내 팔기(2026-11-11)
		wctx.dupfixUse = state.dupfixUse
		wctx.toggleRide = state.toggleRide
		wctx.toggleWskin = state.toggleWskin -- 캐시 무기(2026-10-23)
		wctx.toggleDskin = state.toggleDskin -- 데미지 스킨(2026-10-29)
		wctx.toggleBubble = state.toggleBubble -- 말풍선 꾸밈(2026-11-07)
		wctx.myBubble = function()
			return state.myBubble
		end
		wctx.toggleNtag = state.toggleNtag -- 이름표 테두리(2026-11-10)
		wctx.myNtag = function()
			return state.myNtag
		end
		wctx.myDskin = function()
			return state.myDskin
		end
		wctx.mySkin = function()
			return state.mySkin
		end
		wctx.myPet = function()
			return state.myPet
		end
		wctx.myPets = function() -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
			return state.myPets or {}
		end
		wctx.myRide = function()
			return state.myRide
		end
		wctx.cashProduct = CashWindow.product
		-- 쿠폰(2026-10-21): 서버에 번호를 보낸다 → (보냈는가, { ok, why?, pet? }) · 받으면 가진 펫 · 탈것을 다시 읽는다
		-- 공지 창을 열었다: 가장 새 공지까지 읽은 것으로 적고(계정 — 소리 · 화면 설정과 같은 표) 노란 점을 다시 맞춘다(2026-11-14)
		wctx.noticeSeen = function(id: number)
			if typeof(id) ~= "number" or id <= (ViewOpts.notice or 0) then
				return
			end
			ViewOpts.notice = id
			Net.FireServer("Sound", ViewOpts.into(Music.export()))
			local me = state.me
			local mark = (me ~= nil and ((me.attReady or 0) + (me.achReady or 0) + (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0)) or (state.bond ~= nil and Bond.ready(state.bond)) or noticeUnread()
			Hud.markMenu("more", mark)
			state.moreMark = mark
			phoneMark()
		end
		wctx.coupon = function(text: string)
			return pcall(Net.Invoke, "Coupon", text)
		end
		wctx.couponGot = function()
			state.cash = nil
			if state.cashFetchNow then
				state.cashFetchNow()
			end
			Windows.refresh(state.me)
		end
	end
	-- 달빛 상점의 공간(2026-10-21 사용자 "메이플스토리 캐시샵처럼 아예 무적공간으로 들어가버리는 형태 … 캐시샵은 마을에서만"): 창 ctx에 더한 것
	local function notice(text: string?)
		if text then
			Guide.toast(text) -- 달빛 상점 안의 알림: 상점(화면 전체) 위에(2026-11-19 — 그 전에는 머리 위 · 상점에 가렸다)
		end
	end
	local touchWas = true
	state.shopCtx = setmetatable({
		who = function()
			return state.who
		end,
		myPet = function()
			return state.myPet
		end,
		myPets = function()
			return state.myPets or {}
		end,
		myRide = function()
			return state.myRide
		end,
		invoke = function(action: string)
			local ok, res = pcall(Net.Invoke, "Cash", action)
			return if ok then res else nil
		end,
		notice = notice,
		townOk = function()
			return Town.is(state.sceneKey) and not state.dead and not state.busy and not CineView.active()
		end,
		setCash = function(res)
			state.cash = res
		end,
		moving = function(): boolean -- 맵을 옮기는 중인가(막을 치고 새 맵을 그리는 사이 — 2026-12-12 S735)
			return sceneRunning
		end,
		hold = function(on: boolean) -- 달빛 상점에 들어가는 중(막을 치고 서버에 묻는 사이): 조작을 멈춘다 · 거절되면 푼다(2026-11-19 검토 ③)
			state.busy = on
		end,
		onOpen = function()
			-- 들어간다: 열린 창 · 메뉴를 닫고 · 움직이지 않게 · 게임 화면과 HUD를 숨긴다(공간이 화면을 다 덮는다 — 그 뒤의 것을 그리지 않게)
			if state.closeMore then
				state.closeMore()
			end
			for _, w in Windows.all() do
				if Windows.isOpen(w.id) then
					Windows.close(w.id)
				end
			end
			state.busy = true
			Hud.root.Visible = false
			local touch = Stage.ui:FindFirstChild("Touch")
			if touch then
				touchWas = touch.Visible
				touch.Visible = false
			end
			Stage.view.Visible = false
		end,
		onClose = function()
			Hud.root.Visible = true
			local touch = Stage.ui:FindFirstChild("Touch")
			if touch then
				touch.Visible = touchWas
			end
			Stage.view.Visible = true
			Input.flush() -- 달빛 상점 안에서 누른 키도 버린다(2026-11-19 검토 ③)
			state.busy = false
		end,
		afterLeave = function()
			-- 서버가 들어간 자리로 다시 보낸다(Revive → goScene). 끝내 오지 않으면 3초 뒤에 막을 걷는다
			task.delay(3, function()
				if Curtain.covered() and not sceneRunning then
					Curtain.lift()
				end
			end)
		end,
	}, { __index = Windows.context() })
	-- 창 · 공간을 연다(단추 줄 · 메뉴 · 키): 달빛 상점 = 들어가는 공간 · 경매장 = 마을에서만(2026-10-21 사용자 "경매장도 마을에서만 갈수있어야하구요")
	state.openWin = function(id: string)
		if id == "cash" then
			CashShop.enter(state.shopCtx)
		elseif id == "auction" and not Windows.isOpen("auction") and not Town.is(state.sceneKey) then
			notice(Market.WHY.town)
		else
			Windows.toggle(id)
		end
	end
	Windows.register("tome", TomeWindow) -- 모험의 서(메뉴 → 「모험의 서」 — 2026-10-16)
	Windows.register("rift", RiftWindow) -- 수정 틈 토벌(토벌대장 앞에서 ↑ — 2026-10-16)
	Windows.register("dungeon", require(script.Parent.ui.dungeonWindow)) -- 던전(그 문 앞에서 ↑ — 2026-10-21 · 수정 거울숲)
	Windows.register("weekly", require(script.Parent.ui.weeklyWindow)) -- 주간 보스(그 보스의 문 앞에서 ↑ — 2026-10-24)
	Windows.register("auction", AuctionWindow) -- 경매장(메뉴 · Y — 메이플 옥션 방식. 은달 항구의 경매사 앞에서 ↑로도)
	Windows.register("bag", BagWindow)
	Windows.register("equip", EquipWindow)
	Windows.register("shop", ShopWindow)
	Windows.register("forge", ForgeWindow)
	Windows.register("party", PartyWindow)
	Windows.register("friend", require(script.Parent.ui.friendWindow)) -- 친구 · 귓속말(메뉴 「함께」 — 2026-11-27)
	Windows.register("guild", require(script.Parent.ui.guildWindow)) -- 길드(L · Lv.30부터 — 2026-11-24 · 다솜 앞에서 ↑로 열면 만들기 · 길드 하우스)
	Windows.register("quest", QuestWindow)
	Windows.register("hall", HallWindow)
	Windows.register("admin", AdminWindow) -- 관리(메뉴 → 관리 — 관리자에게만 보인다)
	Windows.register("map", MapWindow) -- 월드맵(M): 그 지역의 맵들 · 내가 있는 곳 · 퀘스트를 받고 돌려줄 곳 · 내 레벨에 맞는 사냥터
	for _, w in Windows.all() do
		Input.bind("win:" .. w.id, Enum.KeyCode[w.key])
	end
	Windows.setLevel(first.self.level)
	-- 여기까지가 기본 키다. 저장해 둔 것이 있으면 그 위에 입힌다(사용자 결정: 기본 키를 주되 자유롭게 바꾼다)
	Input.markDefaults()
	-- 조작 타입(2026-11-24 저녁 — 공방 design/ui.js의 KEYTYPE · 사용자 "wasd 가 익숙한 키타입, 방향키가 익숙한 키타입 나누어서"): 계정이 고른 타입의 기본 키를 깐 뒤 바꿔 둔 키를 입힌다.
	--  고르지 않은 계정 = 방향키 타입(지금까지의 것). 바꾸기 = 키 설정 창의 맨 아래 줄(state.setKeyType)
	state.keyType = if first.self.keyType == "wasd" then "wasd" else "arrow"
	state.applyKeyType = function(id: string)
		for _, q in UI_DATA.keyType.list do
			if q.id == id then
				Input.applyType(q)
			end
		end
	end
	if state.keyType == "wasd" then
		state.applyKeyType("wasd")
	end
	state.setKeyType = function(id: string)
		if (id ~= "arrow" and id ~= "wasd") or id == state.keyType then
			return
		end
		state.keyType = id
		state.applyKeyType(id) -- (바꿔 둔 키는 그 타입의 기본으로 돌아간다 — 서버도 지운다)
		Net.FireServer("KeyType", id)
		if state.drawKeyHints then
			state.drawKeyHints()
		end
		state.relabelUp()
	end
	Input.import(first.self.keys)
	state.drawKeyHints = drawKeyHints -- 튜토리얼(꿈)에서 가방 단추를 넣고 뺄 때 다시 그린다
	drawKeyHints()

	Talk.init()
	CineView.init(Overlay.root) -- 퀘스트 연출(장면): 세계를 덮는 것(대화창 아래) · 글 · 단추(대화창 위)
	CineView.onEnd = function(def)
		Input.flush() -- 장면 동안 누른 것은 버린다(넘기기 · 건너뛰기로 누른 ↑ · 스페이스가 남지 않게)
		state.cineSeen[def.id] = true
		Net.FireServer("Cine", "seen", def.id)
		Net.FireServer("Cine", "off", nil)
		Hud.root.Visible = Talk.npc == nil
		if Touch.root then
			Touch.root.Visible = Talk.npc == nil and Touch.on
		end
	end
	-- 여러 사람이 말하는 대화의 이름표(「@id 」): hero = 내 캐릭터의 이름 · 주민 = 그 주민의 이름
	Talk.nameOf = function(id: string)
		if id == "hero" then
			return state.myName
		end
		local a = CineView.npcArt(id)
		return a and a.name
	end
	TutView.init(Stage.ui)
	Talk.onFinish = function(npc)
		if Tutorial.isDream(state.sceneKey) then
			TutView.talked = npc.id -- 튜토리얼: 그 주민과 말을 끝냈다
		end
	end
	TutView.onSkip = function()
		goScene(function()
			local ok, res = pcall(Net.Invoke, "Tut", "skip", nil)
			return if ok then res else nil
		end)
	end
	PartyHud.init(Hud.root, function(name: string, ...)
		Net.FireServer(name, ...)
	end)
	-- 채팅 = 우리 게임의 채팅 창(2026-11-06 — chat.luau: PC는 왼쪽 아래의 판 · 폰은 「채팅」 단추로 여닫는다. 글이 오가는 길은 Roblox의 채팅 그대로). 글을 치는 동안에는 게임의 키를 받지 않는다
	Chat.hasParty = function()
		return PartyHud.inParty == true
	end
	Chat.onUnread = function(on)
		Touch.markChat(on)
	end
	Chat.onOpen = function(on)
		Touch.showChat(not on)
		if on then
			require(script.Parent.chatPeek).hide() -- (판을 열면 한 줄 미리 보기를 숨긴다 — 2026-11-13)
		end
	end
	-- 바로가기 배치의 채팅 한 줄 미리 보기(2026-11-13 — chatPeek.luau: 판이 닫혀 있는 동안 남의 글을 「채팅」 단추 아래에 6초)
	Chat.onPeek = function(kind, name, text)
		require(script.Parent.chatPeek).show(kind, name, text) -- (사람의 글 — 옮기지 않는다)
	end
	Chat.init(Hud.root)
	Chat.hold = require(script.Parent.ui.countBox).shown -- (2026-11-19: Enter belongs to the count box while it is up)
	-- 채팅 창을 옮겼다(2026-11-09 — PC 손잡이 · chat.luau Chat.pos): 계정의 화면 설정에 저장(소리 설정과 한 표 — sim/account.luau sound.chat)
	Chat.onMoved = function(_pos)
		ViewOpts.captureUi() -- (PC = sound.chat · 폰 = sound.ui.touch.Chat — 2026-11-12)
		Net.FireServer("Sound", ViewOpts.into(Music.export()))
	end
	-- 화면 배치(2026-11-12 사용자: "지금 채팅창처럼 모든 ui 가 끌어서 자리를 옮길수 있어야해 지금 모바일에서 잘려보이는경우 엄청많아"):
	--  판을 옮기는 모드(ui/arrange.luau — 설정 창의 「화면 배치 — 바꾸기」) · 창의 제목 줄 끌기(ui/windows.luau) → 계정의 화면 설정에 기기 종류마다 저장
	do
		local Arrange = require(script.Parent.ui.arrange)
		local function saveUi()
			ViewOpts.captureUi()
			Net.FireServer("Sound", ViewOpts.into(Music.export()))
		end
		Arrange.chat = Chat
		Arrange.onSave = saveUi
		Arrange.onReset = function()
			Windows.relayout()
		end
		Windows.onMoved = saveUi
	end
	-- 채팅 말풍선(2026-10-26): 받은 글을 보낸 사람의 머리 위에(chatBubbles.luau). 자리 = 나는 내 몸 · 다른 사람은 이 맵의 그 사람(없으면 숨긴다)
	-- 말풍선의 자리 = 몸을 그린 자리(2026-12-05 사용자 "라이딩들 타면 탄 캐릭터위치 머리위에 말풍선이떠야지 원래위치에나오는개아니라" — 그 전: 발 자리라 탈것을 타면
	--  탈것의 배 · 몸통에 떴다(비룡은 안장이 67점 위). 이제 탄 동안은 안장 위의 영웅 · 셋째 = 탄 동안 영웅을 그리는 크기(머리 높이에 곱한다)
	ChatBubbles.where = function(id)
		if id == state.myId then
			if state.body and state.view then
				return state.drawX or state.body.x, state.drawY or state.body.y, state.actor and state.actor.rideSize
			end
			return nil, nil
		end
		local o = state.others and state.others.list[id]
		if o and o.placed then
			return o.hx or o.x, o.hy or o.y, o.rideSize
		end
		return nil, nil
	end
	-- 그 사람의 말풍선 꾸밈(2026-11-07 — 나 = state.myBubble · 다른 사람 = 이름표의 bubble)
	ChatBubbles.skinOf = function(id)
		if id == state.myId then
			return state.myBubble
		end
		local o = state.others and state.others.list[id]
		return o and o.bubble or nil
	end
	ChatBubbles.init()
	DpsMeter.init(Hud.root) -- 개인 연무장의 피해 측정 판(화면 위 가운데 — 대화 · 장면 동안은 화면 아래쪽과 같이 숨는다)
	Stage.onResize(DpsMeter.place)
	-- 글을 치는 중 = 채팅의 입력줄 · 수량 창이 떠 있는 동안(2026-10-21 — 수량 칸 밖을 눌러도 Q · W …가 스킬로 나가지 않게)
	local CountBoxMod = require(script.Parent.ui.countBox)
	Input.typing = function(): boolean
		return Chat.focused() or CountBoxMod.shown()
	end
	-- 한글 입력 상태로 보이는 글쇠가 이어지면(input.luau의 Input.poll — 2026-10-21 사용자 "로블록스에서 한글쓴다음에 키가 안먹히는 버그"): 화면 위 큰 알림으로 한/영 키를 알린다(1분에 한 번)
	Input.onIme = function()
		pcall(Guide.banner, Input.IME_WORDS.head, Input.IME_WORDS.line, 6)
	end
	local function placeParty()
		PartyHud.setTop(0) -- 늘 제자리(왼쪽 위 — 2026-11-06: 채팅이 왼쪽 아래의 우리 창이 되어 Roblox 채팅 창 아래로 내리지 않는다)
	end
	Stage.onResize(placeParty) -- Roblox 단추의 띠(왼쪽 위)가 바뀌면 다시
	state.placeParty = placeParty
	QuestHud.init(Hud.root)
	BossView.init(Hud.root)
	RiftView.init(Hud.root)
	require(script.Parent.raceView).init(Hud.root, { -- 루돌프 레이싱(2026-12-09 S686 혼자 달리기)
		invoke = function(action: string, a: any)
			local ok, res = pcall(Net.Invoke, "Race", action, a)
			if ok and res and res.view then
				state.race = res.view
			end
			return if ok then res else nil
		end,
		hero = function()
			return { who = state.who, look = state.lookOf(state.me and state.me.look) }
		end,
		keys = function(): { Enum.KeyCode }
			return { Input.BIND.jump, Input.BIND.up }
		end,
		keyName = function(): string
			local k = Input.BIND.jump
			return if k then k.Name else "Space"
		end,
		touch = function(): boolean
			return Touch.on == true
		end,
		closeWins = function()
			for _, w in Windows.all() do
				if Windows.isOpen(w.id) then
					Windows.close(w.id)
				end
			end
		end,
		sfx = function(key: string)
			Music.sfx(key)
		end,
		closed = function()
			Input.flush() -- (판을 닫은 단추의 누름이 게임으로 새지 않게)
			Hud.setLocked(skillsLocked(true)) -- (S696: 판을 닫으면 스킬 칸 · 폰의 기술 단추를 바로 맞춘다 — 다음 내 상태를 기다리지 않는다)
		end,
	})
	VoyageView.init(Hud.root)
	VistaView.init(Hud.root)
	Guide.init(Hud.root)
	MapName.init(Hud.root)
	require(script.Parent.originBanner).init(Hud.root) -- 각성기의 이름(2026-11-14)
	GainLog.init(Hud.root)
	-- 전직해서 칸이 바뀌었다(서버가 윗차수의 사냥기 · 보스기를 앞 차수의 자리에 넣었다)
	-- 시퀀스(2026-10-30 — 스킬 창의 「시퀀스」 단추로 여는 창 · sim/sequence.luau): 칸의 그림 = 넣어 둔 첫 칸 · 누르면 넣어 둔 것을 차례대로(위 「시퀀스를 쓰는 중」)
	Quick.seqFirst = function(kind: string, k: number): string?
		local list = state.me and state.me.seqs and state.me.seqs[kind] and state.me.seqs[kind][k]
		local first = list and list[1]
		if first and kind == "skill" then
			local kh = kitHero()
			return state.Seq.shown(kh, state.Seq.base(first), KitSim.grace(kh)) -- (mooni's two faces - the face that is the buff: 2026-11-25)
		end
		return first
	end
	state.runSeq = function(what: string)
		local kind, k = state.Seq.of(what)
		local list = kind and k and state.me and state.me.seqs and state.me.seqs[kind][k]
		local say = if not list or #list == 0 then state.Seq.DATA.empty elseif kind == "buff" and state.bossRoom then state.Seq.DATA.boss else nil
		if say then
			if state.fx and state.body then
				state.fx:float(say, state.body.x, state.body.y - 46, Effects.MINT, 1.6) -- (빈 시퀀스 — 시퀀스 창에서 넣는다 · 보스 전투의 버프 시퀀스)
			end
			return
		end
		if not state.seqRun and list then
			state.seqRun = { list = table.clone(list), i = 1, t = state.clock }
		end
	end
	state.onJob = function(me)
		state.slots = me.slots or state.slots
		state.touchBase = me.tslots or state.touchBase
		state.touchPages = me.tpages or state.touchPages
		state.touchSlots = state.touchShown()
		drawKeyHints()
	end
	-- 조작 안내에 적는 것: 그 갈래의 것이 놓인 칸의 키와 이름("mob" 사냥기 · "boss" 보스기 · "move" 이동기 · "potion" 물약). 칸에 없으면 nil
	local function slotOf(kind: string): (string?, string?)
		for i = 1, Quick.N do
			local what = state.slots[i]
			if what then
				if kind == "potion" then
					if Quick.item(what) then
						return keyName("slot:" .. i), "물약"
					end
				else
					local def = COMBAT.skills[what]
					if def and def.type == kind then
						return keyName("slot:" .. i), def.name
					end
				end
			end
		end
		return nil, nil
	end
	state.slotOf, state.keyName = slotOf, keyName -- 튜토리얼의 미션 판이 쓴다
	-- 튜토리얼(꿈)에서 반짝일 단추를 이름으로 찾는다(2026-10-14): pc:skill · pc:potion = 아래의 칸 · menu:<창> = 아래의 그림 단추 · inside:stat|skill = 창 안의 자동 단추 ·
	--  touch:pad|jump|interact|menu = 스마트폰 단추 · touch:skill|potion = 그것이 놓인 스마트폰 칸 · touchmenu:<창> = 열린 스마트폰 메뉴의 그 줄
	local function slotWith(list, want: string): number?
		for i = 1, Quick.N do
			local what = list[i]
			if what then
				if want == "potion" and Quick.item(what) then
					return i
				elseif want ~= "potion" and COMBAT.skills[what] and COMBAT.skills[what].type == "mob" then
					return i
				end
			end
		end
		return nil
	end
	state.tutFind = function(name: string): GuiObject?
		local kind, arg = string.match(name, "^([%w]+):(.+)$")
		if kind == "pc" then
			local i = slotWith(state.slots, arg)
			return if i and Hud.slots[i] then Hud.slots[i].frame else nil
		elseif kind == "menu" then
			local m = Hud.menu and Hud.menu[arg]
			return if m then m.frame else nil
		elseif kind == "inside" then
			return if arg == "stat" then StatWindow.autoFrame elseif arg == "skill" then SkillWindow.autoFrame else nil
		elseif kind == "touch" then
			if arg == "skill" or arg == "potion" then
				local i = slotWith(state.touchSlots or {}, arg)
				return if i then Touch.frameOf("slot", i) else nil
			end
			return Touch.frameOf(arg)
		elseif kind == "touchmenu" then
			-- 바로가기 줄(2026-11-13 · 2026-11-14 세 배치 모두): 가방 · 장비 · 스킬 · 퀘스트 · 상점은 오른쪽 위 줄에 바로 있다 — 그 칸(메뉴를 열 것 없이)
			do
				local tile = require(script.Parent.touchBar).frame(arg)
				if tile then
					return tile
				end
			end
			return state.touchMenuItems and state.touchMenuItems[arg] or nil
		end
		return nil
	end
	state.guide = function()
		local me = state.me
		if not me or state.dead or not state.view or not state.body or Tutorial.isDream(state.sceneKey) then
			return nil -- 꿈(튜토리얼)에서는 미션 판이 가르친다
		end
		local npc = state.view:npcNear(state.body.x, state.body.y)
		return Guide.pick({
			level = me.level,
			quests = state.quests,
			scene = SCENES.base(state.sceneKey), -- (채널의 방 r1a1#c2도 그 맵 — 2026-11-19 새 플레이어 조사: 채널 1은 여덟 사람까지라, 아홉째부터는 첫 사냥의 키 안내가 뜨지 않았다)
			touch = Touch.on,
			nearNpc = if npc then npc.id else nil,
			drop = state.fx ~= nil and state.fx:dropNear(state.body.x, state.body.y, RULES.pickup, state.myId) ~= nil,
			hpShare = me.hp / math.max(1, me.maxHp),
			potions = me.potions or 0,
			ap = me.ap or 0,
			sp = me.sp or 0,
			key = keyName,
			slotOf = slotOf,
		})
	end
	-- 대화창이 떠 있는 동안: 그 주민의 머리 위 표시 · 아래쪽 화면(체력 · 스킬 칸 · 단추) · 스마트폰의 터치 단추를 숨긴다(대화창은 판 · 단추를 눌러 넘긴다 — 2026-10-14)
	Talk.onToggle = function(npc)
		if state.view then
			state.view:setTalking(if npc then npc.id else nil)
		end
		if npc then
			closeMenus()
		else
			state.flushNext = true -- (닫는 키가 이 뒤에 적힐 수도 있다 — 다음 걸음의 맨 앞에서 한 번 더 버린다 · 검토 ⑤)
			Input.flush() -- (2026-11-19 검토 ③: 대화창이 떠 있는 동안 누른 키 — 가방 I · 스킬 칸 · 탈것 — 는 받아 두기만 해, 닫히는 순간 한꺼번에 실행됐다: 창이 저절로 열리고 물약이 쓰였다. 닫을 때의 X는 스킬 칸 13의 키이기도 하다)
		end
		Hud.root.Visible = npc == nil and not CineView.active() -- 장면이 도는 동안은 말이 끝나도 숨긴 채
		if Touch.root then
			Touch.root.Visible = npc == nil and Touch.on and not CineView.active()
		end
	end
	-- 퀘스트가 바뀌면: 주민 머리 위의 표시 · 알리미 · 열려 있는 창
	state.fetchDaily = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Daily", "view")
			if ok and res and res.view then
				state.daily = res.view
				if state.drawQuests then
					state.drawQuests()
				end
			end
		end)
	end
	Net.OnClient("DailyView", function(view)
		state.daily = view
		if state.drawQuests then
			state.drawQuests()
		end
	end)
	state.fetchDaily() -- 들어온 캐릭터의 일일 의뢰(알리미 · 게시판 위의 표시)
	-- 출석(2026-10-15): 그날 처음 들어왔으면(서버가 fresh로 알린다) 출석 창을 한 번 띄운다 — 꿈(튜토리얼) · 장면 연출 중에는 띄우지 않는다
	state.fetchAttend = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Attend", "view")
			if not ok or not res or not res.view then
				return
			end
			state.attend = res.view
			-- 출석의 우편(2026-12-03 — 지난달 받지 않은 칸을 서버가 가방에 넣었다): 화면 위 알림 · 받은 것 기록
			local mail = res.mail
			if typeof(mail) == "table" and typeof(mail.got) == "number" and mail.got > 0 then
				local AW = require(lune.sim.attend).WORDS
				local text = Format.fill(AW.mailGot, { n = mail.got })
				if typeof(mail.left) == "number" and mail.left > 0 then
					text ..= " · " .. Format.fill(AW.mailLeft, { n = mail.left })
				end
				pcall(Guide.banner, AW.title, text, 6)
			end
			if res.fresh and (Tutorial.isDream(state.sceneKey) or CineView.active()) then
				state.attendLater = true -- (서버는 「오늘 처음」을 한 번만 알린다 — 2026-11-19 새 플레이어 조사: 새 캐릭터는 꿈에서 시작해 첫날의 출석 창을 영영 보지 못했다 → 꿈을 나온 뒤 처음 들어선 장면에서 띄운다 · enterScene)
			end
			if res.fresh and not Tutorial.isDream(state.sceneKey) and not CineView.active() and not Windows.isOpen("attend") then
				Windows.open("attend")
			elseif state.me then
				Windows.refresh(state.me)
			end
		end)
	end
	state.fetchAttend()
	-- 겨울 카운트다운(2026-11-24 — sim/countdown.luau): 판을 받아 온다. 오늘 처음 도장이 찍혔거나(서버의 fresh) 받는 기간에 받을 칸이 있으면
	--  화면 위의 알림 한 번 + 카운트다운 창을 한 번 띄운다 — 꿈(튜토리얼) · 장면 연출 · 쓰러진 동안 · 출석 창이 떠 있는 동안은 미뤘다가(1초마다 본다)
	state.fetchCountdown = function()
		local Countdown = require(lune.sim.countdown)
		if not Countdown.shown() then
			return
		end
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Countdown", "view")
			if not ok or not res or not res.view then
				return
			end
			local v = res.view
			state.cd = v
			if state.me then
				Windows.refresh(state.me)
			end
			local claimable = v.phase == "claim" and v.n > v.got
			if not (res.fresh or (claimable and not state.cdTold)) or state.cdWait then
				return
			end
			state.cdTold = true
			state.cdWait = true
			task.wait(2) -- (the attendance window of the same first entry opens first)
			for _ = 1, 600 do -- (열 분까지 기다린다 — 그동안 못 띄웠으면 메뉴의 칸으로 남는다)
				task.wait(1)
				-- (다른 창을 쓰는 동안은 기다린다 — 2026-12-14 S746 디버그 AI가 찾음: 들어오고 몇 초 뒤 이 창이 스스로 뜨면서 그때 열어 둔 스킬 창(넓은 창)을 닫았다.
				--  스킬을 칸에 끌어 놓던 사람의 창이 갑자기 사라진다)
				if not Tutorial.isDream(state.sceneKey) and not CineView.active() and not state.dead and not state.attendLater and not Windows.anyOpen() then
					local W, D = Countdown.WORDS, Countdown.DATA
					local now = state.cd or v
					local date = Format.fill(W.date, { m = D.open[2], d = D.open[3] })
					if now.phase == "count" then
						pcall(Guide.banner, Format.fill(W.banner, { n = now.d }), Format.fill(W.bannerSub, { n = now.n, days = now.days, date = date }), 6)
					elseif now.phase == "claim" then
						pcall(Guide.banner, W.bannerOpen, Format.fill(W.bannerOpenSub, { n = now.n - now.got }), 8)
					end
					if not Windows.isOpen("countdown") then
						pcall(Windows.open, "countdown")
					end
					break
				end
			end
			state.cdWait = nil
		end)
	end
	state.fetchCountdown()
	-- 기간 이벤트(2026-10-29 — sim/event.luau · 할로윈): 들어오고 조금 뒤 화면 위 가운데에 한 번 — 이름 · 기간 · 할 일(꿈(튜토리얼)에서는 꿈을 나온 뒤 처음 들어선 장면에서)
	task.delay(4, function()
		local Event = require(lune.sim.event)
		local function tell()
			if state.eventTold or Tutorial.isDream(state.sceneKey) then
				return false
			end
			local list = Event.active() -- (서버가 알려 준 시각으로 — 2026-12-12 S735: 컴퓨터의 시계가 틀린 사람에게는 끝난 이벤트가 떴다)
			for _, e in list do
				local a, b = Event.span(e)
				pcall(Guide.banner, e.name, Format.fill(e.words.bannerSub, { from = a, to = b }), 8)
				Chat.note(("[%s] %s"):format(e.name, Format.fill(e.words.bannerSub, { from = a, to = b })))
			end
			-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — sim/winter.luau): 이벤트 동안 들어올 때 한 번
			local Winter = require(lune.sim.winter)
			if Winter.on() then
				local WW, WD = Winter.WORDS, Winter.DATA
				-- (2026-12-01 밤 2: 지금 축제 — 「첫눈 축제」 12/3 ~ 12/30 · 「오로라 새해」 12/31 ~ 1/27 — 의 이름 · 기간 · 패스)
				local PD = WD.pass.phases and WD.pass.phases[Winter.phaseOf(Winter.clock())] or { fest = WW.banner, from = WD.from, to = WD.to, name = "" }
				local sub = Format.fill(WW.bannerSub, { from = Format.fill(WW.date, { m = PD.from[2], d = PD.from[3] }), to = Format.fill(WW.date, { m = PD.to[2], d = PD.to[3] }), pass = PD.name })
				pcall(Guide.banner, PD.fest, sub, 8)
				Chat.note(("[%s] %s"):format(PD.fest, sub))
			end
			state.eventTold = true
			return true
		end
		if not tell() then
			state.eventTell = tell -- (꿈에서 들어왔다: 다음 장면에서 — enterScene이 부른다)
		end
	end)
	Net.OnClient("AttendNew", function()
		if state.fetchDaily then
			state.fetchDaily() -- 자정이 지났다: 일일 의뢰도 새로(2026-10-18 검토: 접속한 채 자정을 넘기면 어제의 의뢰가 남고 잡아도 세지 않았다)
		end
		state.fetchAttend() -- 게임 중에 자정이 지나 칸이 찼다
		state.fetchCountdown() -- 겨울 카운트다운의 도장도(2026-11-24)
	end)
	-- 업적 달성: 화면 위 가운데의 띠(길잡이의 큰 알림 — 노란 제목 「업적 달성 · 이름」 + 할 일 한 줄) · 소리는 없다(퀘스트 완료와 같다). 열린 업적 창은 다시 받아 온다
	-- 2편의 도시 생활(2026-10-16): 서버가 준 상태를 얹는다 — 「우호」부터 열리는 퀘스트 · 달조각 · 숨은 이야기의 표시 · 창 · 메뉴의 점. note = 무슨 일이 있었나(알림 글)
	state.setBond = function(view, note)
		if typeof(view) ~= "table" then
			return
		end
		local wasOpen = state.bond and state.bond.open
		state.bond = view
		if state.drawQuests then
			state.drawQuests() -- 자리 · 달조각을 다시
		end
		local mark = Bond.ready(view) or (state.me ~= nil and ((state.me.attReady or 0) + (state.me.achReady or 0) + (state.me.cdReady or 0) + (state.me.wnReady or 0) + (state.me.xmReady or 0) + (state.me.ckReady or 0) > 0)) or noticeUnread()
		Hud.markMenu("more", mark)
		state.moreMark = mark
		phoneMark()
		local body = state.body
		if note and state.fx and body then
			if note.kind == "shard" then
				local have, total = 0, 0
				for _, a in view.tome do
					have += a.parts.shard[1]
					total += a.parts.shard[2]
				end
				Music.sfx("secret3")
				state.fx:float(Format.fill(Bond.DATA.tome.words.found, { a = have, b = total }), body.x, body.y - 60, Effects.MINT, 1.8)
			elseif note.kind == "meet" and note.first then
				Music.sfx("secret2")
				Guide.banner(note.opens, "인사를 나눴다 — 이제 맡길 수 있다", 2.5) -- 만나면 열림(2026-10-16)
			elseif note.kind == "open" then
				Guide.banner(Bond.DATA.tome.words.title, "메뉴 → 「모험의 서」", 2.5)
			end
		end
		if state.me then
			Windows.refresh(state.me)
		end
	end
	-- 매크로 확인(2026-10-23 — ui/macroWindow.luau · 서버 modules/macroGuard.luau): 문제가 왔다 · 보상 멈춤 · 결과
	do
		local MacroWindow = require(script.Parent.ui.macroWindow)
		MacroWindow.say = function(text: string, good: boolean)
			if state.fx and state.body then
				state.fx:float(text, state.body.x, state.body.y - 46, if good then Effects.MINT else Effects.PINK, 1.8)
			end
		end
		-- 하루 사냥 시간(2026-11-12 — huntCapView.luau · 서버 World.huntCapStep): 남은 분 알림 · 다 썼을 때 큰 알림 + 채팅 · 사냥터에서 「소진」 띠
		do
			local HuntCapView = require(script.Parent.huntCapView)
			HuntCapView.banner = function(head: string, line: string, seconds: number)
				pcall(Guide.banner, head, line, seconds)
			end
			HuntCapView.note = function(text: string)
				Chat.note(require(lune.lang).t(text))
			end
			Net.OnClient("HuntTime", function(v)
				HuntCapView.update(v)
			end)
		end
		-- 매크로 감옥에 들어갔다(2026-11-11): 화면 위 알림 「사냥 정지 — 매크로 의심」(10초) + 채팅 알림 글 — MacroWarn과 같은 꼴
		MacroWindow.notice = function(head: string, line: string)
			pcall(Guide.banner, head, line, 10)
			Chat.note(("[%s] %s"):format(require(lune.lang).t(head), require(lune.lang).t(line)))
		end
		Net.OnClient("MacroView", function(v)
			MacroWindow.update(v)
		end)
		-- 룬 · 별똥별 조각(2026-11-07 — runeView.luau · 서버 modules/runeGuard.luau)
		local RuneView = require(script.Parent.runeView)
		RuneView.init({
			float = function(text: string, x: number, y: number, color: Color3)
				if state.fx then
					state.fx:float(text, x, y, color, 1.8)
				end
			end,
			banner = function(head: string, line: string?)
				Guide.banner(head, line, 5)
			end,
			body = function()
				return state.body
			end,
		})
		Net.OnClient("RuneMap", function(v)
			RuneView.setMap(v)
		end)
		Net.OnClient("Bait", function(v)
			RuneView.setBait(v)
		end)
		-- 새 문제가 떴다: 열려 있는 창 · 달빛 상점 · 대화를 모두 닫는다(2026-10-24 사용자 "매크로 뭐 다른 ui 열면 안열린다고")
		MacroWindow.onOpen = function()
			while Windows.closeTop() do
			end
			if CashShop.isOpen() then
				CashShop.leave(state.shopCtx)
			end
			Talk.close()
		end
		-- ESC(2026-11-12 사용자: "esc로 동작을 아무것도 할수없어 로블록스 앱이 뺏어버려서 우리 ui를 닫거나 하게해줘"):
		--  Roblox는 ESC로 제 메뉴를 연다 — 게임이 막거나 대신할 수 없다(DevForum: ContextActionService로도 못 막는다 · 처리된 입력으로 온다).
		--  그래서 ESC가 눌리거나(처리된 입력이어도 본다) Roblox 메뉴가 열리면(GuiService.MenuOpened) 우리 것을 한 번에 다 닫는다: 대화창(거절) · 메뉴 · 열린 창 모두 · 달빛 상점.
		--  한 번에 다 닫는 까닭: ESC를 한 번 더 누르는 것은 Roblox 메뉴를 닫으려는 것이라, 창을 하나씩 닫으면 원치 않는 창까지 닫힌다. 매크로 확인 창 · 장면(컷신 — 제 Esc가 있다)은 닫지 않는다
		do
			local escAt = -math.huge
			local function escAll()
				if os.clock() - escAt < 0.3 or MacroWindow.isOpen() or CineView.active() then
					return
				end
				escAt = os.clock()
				local Arrange = require(script.Parent.ui.arrange)
				if Arrange.active then
					Arrange.close(true) -- (화면 배치 중이면 저장하고 끝낸다)
				end
				if Talk.npc and Talk.npc ~= Talk.CINE then
					Talk.decline()
				end
				closeMenus()
				for _ = 1, 20 do
					if not Windows.closeTop() then
						break
					end
				end
				if CashShop.isOpen() then
					CashShop.leave(state.shopCtx)
				end
			end
			game:GetService("UserInputService").InputBegan:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.Escape then
					escAll()
				end
			end)
			game:GetService("GuiService").MenuOpened:Connect(escAll)
		end
		-- 게임 창이 앞에 있는가를 서버에 알린다(창이 앞에 없는데 스킬이 들어오면 매크로로 본다 — 서버 modules/macroGuard.luau · 2026-10-24)
		local UIS = game:GetService("UserInputService")
		local function focus(on: boolean)
			task.spawn(pcall, Net.Invoke, "Macro", "focus", on)
		end
		UIS.WindowFocused:Connect(function()
			focus(true)
		end)
		UIS.WindowFocusReleased:Connect(function()
			focus(false)
		end)
		-- 손의 기록(2026-11-13 — inputStat.luau · 서버 macroGuard.luau "input"): 1분마다 누른 수 · 한 프레임도 안 된 수 · 터치 수 · 같은 점의 수만(어떤 키인지는 보내지 않는다)
		require(script.Parent.inputStat).start(function(v)
			task.spawn(pcall, Net.Invoke, "Macro", "input", v)
		end, {
			-- 확정(2026-11-16 — inputStat.luau InputStat.checkBegin · 서버 macroGuard.luau "during"): 「매크로 확인」 문제가 떠 있는 동안의 손을 문제마다 따로
			checkToken = function()
				return require(script.Parent.ui.macroWindow).token()
			end,
			sendCheck = function(v)
				task.spawn(pcall, Net.Invoke, "Macro", "during", v)
			end,
		})
	end
	-- 배(2026-10-16 — sim/voyage.luau): 갑판에 올랐다 · 닿았다
	Net.OnClient("Voyage", function(v)
		if typeof(v) ~= "table" then
			return
		end
		if v.arrived then
			VoyageView.stop()
			Guide.banner(Format.fill(Voyage.DATA.words.arrive, { dest = v.dest or "" }), "", 2.2)
		elseif v.left then
			VoyageView.start(v.left, v.dest or "")
		end
	end)
	-- 수정 틈 토벌(2026-10-16): 방의 상태가 바뀌었다 · 완료의 보상
	state.onRoom("RiftView", function(view)
		RiftView.set(view)
		if view and view.state == "clear" then
			Music.sfx("success")
		end
	end)
	-- 주간 보스(2026-10-24): 방의 상태(싸움 · 격파 · 시간 끝) · 격파했다(보상은 아래 WeekPay — 2026-10-27)
	state.onRoom("WeekView", function(view)
		BossView.setWeekly(view)
		if view and view.state == "clear" then
			Music.sfx("success")
			local b = require(lune.sim.weekly).boss(view.boss)
			local WW = require(lune.sim.weekly).DATA.words
			Guide.banner(Format.fill(WW.clear, { name = if b then b.name else "" }), Format.fill(if view.box then WW.boxIn else WW.back, { s = math.ceil(view.box or view.back or 0) }), 3) -- 격파 → 보상의 방으로(2026-10-28)
		elseif view and view.state == "fail" then
			local WW = require(lune.sim.weekly).DATA.words
			Guide.banner(WW.fail, Format.fill(WW.back, { s = math.ceil(view.back or 0) }), 3)
		end
	end)
	Net.OnClient("WeekMvp", function(v) -- 주간 보스 격파의 MVP 판(2026-11-07 — ui/mvpPanel.luau · 서버 sim/weekly.luau의 Weekly.mvp)
		require(script.Parent.ui.mvpPanel).show(v)
	end)
	Net.OnClient("WeekPay", function(p)
		if p and p.view then
			state.week = { ok = true, view = p.view }
		end
		-- 보상의 방이 끝날 때 줍지 않은 것(2026-10-28 — 서버 World.boxSettle): 달가루 · 달돈은 받을 사람 모두에게 · 장비는 그 가운데 하나의 가방에
		local WW = require(lune.sim.weekly).DATA.words
		if p and p.left and typeof(p.dust) == "number" and typeof(p.money) == "number" then
			-- 줍지 않은 소비 아이템(2026-10-28 — p.goods = { { id, n } … }): 가방에 들어간 것을 둘째 줄에
			local goodsLine = if typeof(p.goods) == "table" and #p.goods > 0 then require(lune.sim.weekly).goodsText(p.goods) else ""
			for _, g in (if typeof(p.goods) == "table" then p.goods else {}) do
				local def = require(lune.sim.items).goods(g.id)
				if def then
					GainLog.item(def.name)
				end
			end
			if p.dust > 0 or p.money > 0 then
				GainLog.dust(p.dust)
				GainLog.money(p.money)
				Guide.banner(Format.fill(WW.boxGot, { n = Format.comma(p.dust), m = Format.comma(p.money) }), goodsLine, 3)
			elseif goodsLine ~= "" then
				Guide.banner(Format.fill(WW.boxGotGoods, { list = goodsLine }), "", 3)
			end
		end
		-- 가방이 가득 차 소비 아이템을 다 받지 못했다(2026-10-28)
		if p and typeof(p.short) == "table" then
			local def = require(lune.sim.items).goods(p.short.item)
			if def and typeof(p.short.n) == "number" then
				Guide.banner(Format.fill(WW.boxShort, { item = def.name, n = Format.comma(p.short.n) }), "", 3)
			end
		end
		local u = if p and p.item then require(lune.sim.items).unique(p.item) else nil
		if u and p.mine then
			GainLog.item(u.name) -- 「획득: 흑수정 마안」
			Guide.banner(Format.fill(WW.gotItem, { item = u.name }), "", 4)
		end
	end)
	-- 보상의 방의 상자(2026-10-28 — sim/weekly.luau의 boxView): 열렸다 · 남은 시간
	state.onRoom("BoxView", function(view)
		local BoxView = require(script.Parent.boxView)
		local was = BoxView.active() and BoxView.opened()
		BoxView.set(view, state.now)
		if view and view.opened and BoxView.active() and not was then
			local WW = require(lune.sim.weekly).DATA.words
			Music.sfx("success")
			Guide.banner(WW.boxOpened, WW.boxShare, 3)
		end
	end)
	Net.OnClient("RiftPay", function(p)
		RiftView.pay(p)
		if state.rift and p then
			state.rift.left = p.left or state.rift.left
		end
	end)
	Net.OnClient("BondView", function(view, note)
		state.setBond(view, note)
	end)
	-- 로벅스로 산 것이 보관함에 들어왔다(서버의 ProcessReceipt가 저장까지 마친 뒤 — 2026-10-20): 가운데 위 알림 · 상점 창을 고쳐 그린다
	Net.OnClient("CashGot", function(key, gift)
		local p = CashWindow.product(key) -- 상점에서 팔지 않는 펫 · 탈것(쿠폰 · 만렙 축하 선물)도 이름이 있다(2026-10-25 — 전에는 상품 목록에서만 찾아 알림이 뜨지 않았다)
		local lunaPack = require(lune.sim.cash).lunaPack(key)
		if lunaPack then
			-- 루나 충전이 끝났다(2026-11-11 — 서버 ProcessReceipt): 「루나 충전」 — 더한 수 · 지금 루나
			local W = CashWindow.WORDS
			local have = if typeof(gift) == "table" and typeof(gift.luna) == "number" then gift.luna else 0
			Guide.banner(W.chargedHead or "", Format.fill(W.charged or "", { n = Format.comma(lunaPack.n), have = Format.comma(have) }), 5)
		elseif p and typeof(gift) == "table" and gift.box ~= nil then
			-- 뽑기 상자(2026-11-07 → 2026-11-10 연출): 사자마자 화면 가득 뽑기 연출(ui/gachaView.luau — 상자가 떨어져 떨리다 번쩍 · 나온 것 · 드문 것이면 금빛) →
			--  닫으면 달빛 상점의 미리보기에 나온 펫 · 탈것을. 연출을 못 띄우면 예전처럼 위 가운데 알림(「「윤슬 여우」이(가) 나왔다!」 · 가진 것뿐이면 윤슬 조각)
			local GachaView = require(script.Parent.ui.gachaView)
			local spec = GachaView.specOf(key, gift.box, gift.n) -- (n = 가진 것이 나와 하나 더 받은 뒤의 가진 수 — 2026-11-10)
			local shown = false
			if spec then
				spec.who = state.myName -- (이름표 테두리는 내 이름으로 보인다 — 2026-11-10)
				local gotId = spec.got
				spec.onClose = function()
					if gotId and (spec.kind == "pet" or spec.kind == "mount") and CashShop.isOpen() then
						CashShop.preview(gotId)
					end
				end
				local ok, err = pcall(GachaView.open, spec)
				shown = ok
				if not ok then
					warn("[lune] 뽑기 연출을 띄우지 못했다: " .. tostring(err))
					GachaView.close()
				end
			end
			if not shown then
				local W = CashWindow.WORDS
				local gotName = if spec and spec.got then spec.name else nil -- (말풍선 꾸밈의 이름도 — 전에는 상품 목록에만 찾아 말풍선이 나와도 「윤슬 조각으로」라고 적혔다)
				Guide.banner(p.name, if gotName then Format.fill(W.boxGot or "", { name = gotName }) else Format.fill(W.boxSpare or "", { box = p.name, n = 3 }), 5)
			end
		elseif key == "boxreset" then
			-- 상자 판매 바로잡기(2026-11-10 — 계정을 읽을 때 서버가 했다): 받은 것을 거두고 안 연 상자 · 선택 상자를 보관함에
			local W = CashWindow.WORDS
			Guide.banner(W.resetHead or "", W.resetGot or "", 8)
		elseif require(lune.sim.cash).fixItemOf(key) then
			-- 겹침 보상 — 원래 상품으로 받았다(2026-11-10 — 그 상자의 것을 한 종류만 가져 겹친 것이 확실한 것): 무엇을 몇 개 · 이제 가진 수
			local CashSim = require(lune.sim.cash)
			local id, n = CashSim.fixItemOf(key)
			local W = CashWindow.WORDS
			Guide.banner(W.dupfixHead or "", Format.fill(W.fixItemGot or "", { name = CashSim.itemName(id), n = n }), 6)
		elseif require(lune.sim.cash).dupfixOf(key) then
			-- 겹침 보상이 왔다(2026-11-10 — 운영자가 관리 창 「보상」에서 보낸 것): 어느 상자 · 몇 번 · 가방 「캐시」 탭에서 받는다
			local box, n = require(lune.sim.cash).dupfixOf(key)
			local bp = CashWindow.product(box)
			local W = CashWindow.WORDS
			Guide.banner(W.dupfixHead or "", Format.fill(W.dupfixGot or "", { box = (bp and bp.name) or box, n = n }), 6)
		elseif (require(lune.sim.cash).cosGiftOf(key) or require(lune.sim.cash).boxGiftOf(key)) and typeof(gift) == "table" then
			-- 상자 결과물 · 뽑기 상자의 선물(2026-11-11): 보낸 사람 = 「선물을 보냈다」 · 받은 사람 = 「선물이 왔다」(보관함에 — 상자는 안 연 채로)
			local CashSim = require(lune.sim.cash)
			local W = CashWindow.WORDS
			local bid = CashSim.boxGiftOf(key)
			local nm = if bid then ((CashWindow.product(bid) or {}).name or bid) else CashSim.itemName(CashSim.cosGiftOf(key))
			if typeof(gift.to) == "string" then
				Guide.banner(W.giftSentHead, Format.fill(W.giftSent, { name = nm, to = gift.to }), 4)
			elseif typeof(gift.from) == "string" then
				Guide.banner(W.giftGotHead, Format.fill(W.giftGot, { name = nm, from = gift.from }), 5)
			end
		elseif require(lune.sim.winter).giftOf(key) and typeof(gift) == "table" then
			-- 겨울 패스 프리미엄의 선물(2026-12-04 S615 — 겨울 창 「겨울 패스」의 「선물하기」): 보낸 사람 = 「선물을 보냈다」 ·
			--  받은 사람 = 「선물이 왔다」(그 장의 프리미엄이 켜졌다 — 이미 있었거나 이벤트가 끝났으면 그 값의 루나로) → 겨울 창의 판도 새로 받는다(프리미엄 줄이 열린다)
			local WinterSim = require(lune.sim.winter)
			local W = CashWindow.WORDS
			local nm = WinterSim.giftName(WinterSim.giftOf(key) or 1)
			if typeof(gift.to) == "string" then
				Guide.banner(W.giftSentHead, Format.fill(W.giftSent, { name = nm, to = gift.to }), 4)
			elseif typeof(gift.from) == "string" then
				if typeof(gift.luna) == "number" and gift.luna > 0 then
					Guide.banner(W.giftGotHead, Format.fill(WinterSim.WORDS.premiumGiftLuna or W.giftGot, { name = nm, from = gift.from, n = Format.comma(gift.luna) }), 6)
				else
					Guide.banner(W.giftGotHead, Format.fill(W.giftGot, { name = nm, from = gift.from }), 5)
				end
				task.spawn(function()
					local ok, res = pcall(Net.Invoke, "Winter", "view", false)
					if ok and res and res.view then
						state.wn = res.view
						if state.me then
							Windows.refresh(state.me)
						end
					end
				end)
			end
		elseif p and typeof(gift) == "table" and (typeof(gift.to) == "string" or typeof(gift.from) == "string") then
			-- 선물(2026-10-31 — 달빛 상점의 「선물하기」): 보낸 사람 = 「선물을 보냈다」 · 받은 사람 = 「선물이 왔다 — 누가 보낸 무엇」
			local W = CashWindow.WORDS
			if typeof(gift.to) == "string" then
				Guide.banner(W.giftSentHead, Format.fill(W.giftSent, { name = p.name, to = gift.to }), 4)
			else
				Guide.banner(W.giftGotHead, Format.fill(W.giftGot, { name = p.name, from = gift.from }), 5)
			end
		elseif p and (p.free == "max" or p.free == "max2" or p.free == "max3") then
			local W = CashWindow.WORDS
			local head = if p.free == "max2" then W.giftMax2 elseif p.free == "max3" then W.giftMax3 else W.giftMax
			Guide.banner(head or CashWindow.TITLE, Format.fill(W.gotOwn, { name = p.name }), 4) -- 레벨 순위 1 · 2 · 3위 선물(백금 · 실버 · 동색 사슴 — 2026-10-26)
		elseif p and not p.free then -- (쿠폰 펫 · 탈것은 쿠폰 창이 알린다 — 예전처럼 띠를 띄우지 않는다)
			local W = CashWindow.WORDS
			Guide.banner(CashWindow.TITLE, if key == "charx" then W.gotSlot elseif key == "pass" then W.gotPass elseif string.sub(key, 1, 4) == "pet_" or string.sub(key, 1, 6) == "mount_" then Format.fill(W.gotOwn, { name = p.name }) else Format.fill(W.got, { name = p.name }), 3)
		end
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Cash", "view")
			if ok and res and res.list then
				state.cash = res
				CashShop.refresh(state.me) -- 달빛 상점 안이면 그 판도
				if state.me and Windows.isOpen("cash") then
					Windows.refresh(state.me)
				end
			end
		end)
	end)
	Net.OnClient("AchDone", function(ids)
		if typeof(ids) ~= "table" then
			return
		end
		for _, id in ids do
			local def = AchieveSim.BY[id]
			if def then
				Guide.banner(("%s · %s"):format(AchieveSim.WORDS.banner, def.name), def.text, 2.5)
			end
		end
		if Windows.isOpen("achieve") then
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Achieve", "view")
				if ok and res and res.view then
					state.ach = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end
	end)
	-- 길찾기(알리미의 화살표 단추): 누른 퀘스트를 켜고(같은 것을 다시 누르면 끈다) 알리미를 다시 그린다. 화살표는 그리는 고리가 장마다 놓는다
	state.naviArrow = NaviArrow.new()
	QuestHud.onNavi = function(key: string)
		state.navi = if state.navi == key then nil else key
		if state.drawQuests then
			state.drawQuests()
		end
	end
	-- 다시 그려 달라는 청은 적어만 둔다 — 그리는 것은 한 장면에 한 번(LuneFrame · 2026-11-19 오래 켜 둘 때의 조사:
	--  퀘스트에 드는 몬스터를 잡을 때마다 서버가 퀘스트 · 일일 의뢰를 따로 알려, 광역기로 여섯을 잡으면 한 장면에 알리미 전체(판 · 글 · 단추)를 열두 번 부수고 다시 지었다)
	state.drawQuests = function()
		state.questsDirty = true
	end
	state.drawQuestsNow = function()
		local level = if state.me then state.me.level else 1
		if state.view then
			state.view:setMarks(function(npcId: string)
				if Tutorial.isDream(state.sceneKey) then
					return nil -- 꿈(튜토리얼)에는 퀘스트 표시가 없다
				end
				-- 의뢰 게시판: 낼 의뢰가 있으면 「?」 · 안 받은 의뢰가 있으면 「!」
				for region, board in Daily.DATA.boards do
					if board.npc == npcId and board.scene == state.sceneKey then
						local mk = if level >= math.max(Daily.FROM, board.from or 0) and state.daily then Daily.mark(state.daily.boards[region]) else nil
						return if mk and board.green then "D" .. mk else mk -- 기도 탑은 초록 「!」 · 「?」(2026-10-25)
					end
				end
				local here = SCENES.scenes[state.sceneKey]
				return Quests.markFull(state.quests, level, npcId, here.region, here.also) -- 메인은 금빛 초승달의 「!」 · 「?」(2026-10-24)
			end)
			-- 그 퀘스트를 받아야 열리는 문(달의 사당 안의 「사당 지하」 — 메인 「불타는 마을」): 받기 전에는 보이지 않는다
			state.view:setPortals(function(p)
				return Quests.portalOpen(state.quests, p)
			end)
		end
		-- 길찾기: 켜 둔 퀘스트에 더 안내할 것이 없으면(끝냈다 · 의뢰가 바뀌었다) 끈다
		if state.navi and not Navi.target(state.navi, state.quests, level, state.daily) then
			state.navi = nil
		end
		QuestHud.navi = state.navi
		QuestHud.set(state.quests, state.npcNames, level, Daily.tracked(state.daily))
		-- 받을 수 있게 된 보스 퀘스트(2026-12-04 S616 — 사용자 "신규보스 메인퀘 말고 다른퀘스트 깨야하는거 인식이 너무 어려운데? 표시를하던가"):
		--  화면 위의 큰 알림 「새 보스 퀘스트」 — 「「얼어붙은 산맥」 — 백운에게 받는다 · 눈마루 마을」. 접속한 뒤 처음 그릴 때는 받을 수 있는 것 가운데 가장 높은 하나만(여럿이면 알림이 줄줄이 뜨지 않게) ·
		--  그 뒤로는 새로 받을 수 있게 된 것마다 한 번(레벨이 오르거나 앞의 퀘스트를 끝낸 그 자리에서). 알리미에는 넣지 않는다(2026-10-13 사용자 "퀘스트 ui에 받을수있는 퀘스트 띄우지마세요")
		if state.quests and state.me and state.npcNames and not Tutorial.isDream(state.sceneKey) then
			local open = Quests.openBoss(state.quests, level)
			local first = state.bossSeen == nil
			state.bossSeen = state.bossSeen or {}
			local show = {}
			for _, def in open do
				if not state.bossSeen[def.id] then
					state.bossSeen[def.id] = true
					table.insert(show, def)
				end
			end
			if first and #show > 1 then
				table.sort(show, function(a, b)
					return a.lv > b.lv
				end)
				show = { show[1] }
			end
			for _, def in show do
				pcall(Guide.banner, Quests.BOSS_HEAD, ("「%s」 — %s"):format(def.name, Quests.giverLine(def, state.npcNames[def.giver] or "주민")), 6)
			end
		end
		drawSpots() -- 맵에 놓인 것 앞에서 ↑를 누르는 퀘스트의 자리
		drawShards() -- 달조각(2026-10-16)
		Windows.refresh(state.me)
	end

	-- 스마트폰 단추(터치 화면이면 저절로 켜진다)
	local touchMenu: Frame? = nil
	-- 폰 메뉴에 놓을 것(창 · 하는 일) — 「메뉴」의 단추 목록과 바로가기 배치의 묶음 메뉴가 같이 쓴다(2026-11-13)
	state.touchMenuList = function()
		local items = Windows.list() -- 키 설정은 넣지 않는다(손가락 단추에는 바꿀 키가 없다)
		-- 키 없이 「메뉴」 안에 두는 창(출석 · 업적 · 모험의 서 · 게임 설정 — PC의 「메뉴」와 같다). 전에는 빠져 폰에서는 출석 · 업적을 열 수 없었다(2026-10-18 검토)
		for _, w in UI_DATA.windows do
			if w.menu and w.id ~= "keys" and Windows.info(w.id) and (not w.need or (w.need == "countdown" and require(lune.sim.countdown).shown()) or (w.need ~= "countdown" and state.bond and state.bond.open)) then
				table.insert(items, { id = w.id, name = w.name })
			end
		end
		if state.me ~= nil and state.me.admin ~= nil then
			table.insert(items, { id = "admin", name = "관리" }) -- 관리자에게만
		end
		table.insert(items, { id = "@arrange", name = "단추 배치" }) -- 스킬 · 물약을 단추에 놓는다
		table.insert(items, { id = "@layout", name = UI_DATA.layout.arrange.name }) -- 화면 배치(2026-11-12 — 판 · 채팅 창을 끌어 옮긴다: ui/arrange.luau)
		table.insert(items, { id = "@chars", name = "캐릭터 선택" }) -- 저장하고 캐릭터 고르기 화면으로 돌아간다
		return items
	end
	-- 메뉴의 한 줄을 골랐다(목록 · 묶음 메뉴 같이)
	state.touchMenuPick = function(id: string)
		if id == "@arrange" then
			Touch.arrange(true)
		elseif id == "@layout" then
			require(script.Parent.ui.arrange).open()
		elseif id == "@chars" then
			state.toSelect()
		else
			-- PC의 단추 줄 · 키와 같은 길(2026-10-21 점검): 「달빛 상점」 = 들어가는 공간(마을에서만) · 경매장 = 마을에서만
			state.openWin(id)
		end
	end
	-- 메뉴 칸의 노란 점(2026-11-13 — 묶음 메뉴 · 바로가기 판): 찍을 점수 · 가방이 가득 · 경매장에서 팔림 · 받을 출석 · 업적 · 모험의 서
	state.menuMarks = function()
		local me = state.me
		return {
			stat = Hud.marks.stat == true, skill = Hud.marks.skill == true, bag = Hud.marks.bag == true, auction = Hud.marks.auction == true,
			attend = me ~= nil and (me.attReady or 0) > 0, event = me ~= nil and (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0, achieve = me ~= nil and (me.achReady or 0) > 0, tome = state.bond ~= nil and Bond.ready(state.bond),
			notice = noticeUnread(), -- (안 읽은 공지 — 2026-11-14)
		}
	end
	-- 바로가기 배치의 「전체」: 묶음 메뉴(ui/menuGrid.luau) — 한 번 더 누르면 닫힌다
	state.openMenuGrid = function()
		if touchMenu then
			touchMenu:Destroy()
			touchMenu = nil
			return
		end
		local MenuGrid = require(script.Parent.ui.menuGrid)
		-- 오른쪽 옆 판(2026-11-14 사용자: "메뉴누르면 전 화면 가리는게 아니라 사이드바 형식으로 해" — 몇 분 전의 「화면 가득」 · 그 전의 가운데 판을 바꿨다):
		--  바로가기 줄 바로 아래부터 화면 아래까지 · 폭 = 칸 셋 줄(MenuGrid.sideW) · 오른쪽에서 미끄러져 나온다 · 게임 화면은 덮지 않는다(밖을 누르면 닫힘)
		local TB = UI_DATA.touchBar
		local w = MenuGrid.sideW()
		local top = TB.y + TB.tile + 6
		local h = Stage.uiH - top - 8
		local holder = Stage.place(Stage.ui, "TouchMenu", "tr", UI_DATA.grid.w - 8 - w, top, w, h)
		do -- 미끄러져 나오기(0.16초)
			local final = holder.Position
			holder.Position = final + UDim2.fromOffset(w + 16, 0)
			game:GetService("TweenService"):Create(holder, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = final }):Play()
		end
		holder.ZIndex = 160
		-- 판 밖을 누르면 닫힌다(2026-11-13 — 모바일 메뉴의 흔한 법): 판 뒤에 화면 전체를 덮는 옅은 막
		local back = Instance.new("TextButton")
		back.Name = "TouchMenuBack"
		back.Text = ""
		back.AutoButtonColor = false
		back.BackgroundColor3 = Color3.new(0, 0, 0)
		back.BackgroundTransparency = 1 -- (옆 판 — 게임 화면을 어둡게 덮지 않는다 · 밖을 누르면 닫히는 것만)
		back.BorderSizePixel = 0
		back.Size = UDim2.fromScale(1, 1)
		back.ZIndex = 159
		back.Parent = Stage.ui
		local function close()
			if touchMenu == holder then
				touchMenu = nil
			end
			back:Destroy()
			holder:Destroy()
		end
		back.Activated:Connect(close)
		holder.Destroying:Connect(function()
			if back.Parent then
				back:Destroy() -- (장면이 바뀌어 다른 길로 닫혀도 막이 남지 않게)
			end
		end)
		-- 「바로가기 고치기」(2026-11-13 — 메이플스토리M의 퀵 메뉴처럼): 고치는 동안 칸을 누르면 바로가기 줄에 놓거나 뺀다(다섯까지) · 계정에 저장(sound.bar)
		local TouchBar = require(script.Parent.touchBar)
		local editing = state.barEditing == true
		local cur = {}
		for _, id in TouchBar.list(TouchBar.picked) do
			if id ~= "@all" then
				table.insert(cur, id)
			end
		end
		local function reopen()
			close()
			state.openMenuGrid()
		end
		local edit = { on = editing, list = cur, toggle = function() -- (바로가기 줄은 세 배치 모두에 — 2026-11-14)
			state.barEditing = not editing
			reopen()
		end }
		local built = MenuGrid.build(holder, w, h, state.touchMenuList(), state.menuMarks(), function(id)
			if edit and editing then
				if not MenuGrid.canPin(id) then
					return
				end
				local i = table.find(cur, id)
				if i then
					table.remove(cur, i)
				elseif #cur < UI_DATA.touchBar.cols - 1 then
					table.insert(cur, id)
				else
					return -- (다섯이 찼다 — 하나를 빼고 놓는다)
				end
				ViewOpts.bar = cur
				TouchBar.setItems(cur)
				Net.FireServer("Sound", ViewOpts.into(Music.export()))
				reopen()
				return
			end
			close()
			state.touchMenuPick(id)
		end, function()
			state.barEditing = false
			close()
		end, nil, edit, true)
		state.touchMenuItems = built.frames -- 튜토리얼(꿈)이 그 칸을 반짝이게 한다
		touchMenu = holder
	end
	state.closeTouchMenu = function() -- (장면 · 대화가 시작되면 닫는다 — closeMenus)
		if touchMenu then
			touchMenu:Destroy()
			touchMenu = nil
		end
	end
	Touch.init({
		-- 칸 단추에 놓을 수 있는 것: 물약과 배운(쓸 수 있는) 스킬 — 놓을 것의 목록에 뜬다
		choices = function()
			-- 소비 아이템: 가방에 있는 것과 이미 단추에 놓아 둔 것(다 써서 0개여도 놓아 둔 것은 남는다)
			local list = {}
			-- 점프 · 상호작용(2026-10-21 사용자: "상호작용, 점프키 같은거 위치 다 바꿀수있어야해요 드래그앤 드랍으로 다른 버튼들처럼"): 고르면 고른 단추와 자리를 바꾼다
			--  (1쪽에서만 — 2쪽부터는 1쪽의 그 단추가 그대로 보인다: 2026-11-25)
			for _, id in { "act_jump", "act_interact" } do
				if Quick.ACTS[id] and (state.touchPage or 1) == 1 then
					table.insert(list, { what = id, name = Quick.ACTS[id].name })
				end
			end
			for _, g in Items.data.GOODS do
				if g.tab == "use" and (Bag.countIn(state.bag, g.id) > 0 or Quick.find(state.touchSlots, g.id)) then
					table.insert(list, { what = g.id, name = g.short })
				end
			end
			for _, sk in mySkills do
				if quickHooks.state(sk.id) == "ok" then
					table.insert(list, { what = sk.id, name = sk.name })
				end
			end
			-- 배운 버프 · 설치 · 소환(쓰는 동작이 있는 것은 위의 기술 목록에 있다)
			for _, t in CLASSES.classes[state.who].tiers do
				for _, sk in t.skills do
					local placedDef = COMBAT.placed[sk.id]
					if not COMBAT.skills[sk.id] and ((Buffs.is(sk.id) and Buffs.learned(kitHero(), sk.id)) or ((placedDef ~= nil or COMBAT.cast[sk.id] ~= nil) and (state.me.skills[sk.id] or 0) > 0)) then
						table.insert(list, { what = sk.id, name = sk.name })
					end
				end
			end
			-- 시퀀스(2026-10-30 — 시퀀스 창에서 짠 것: 넣어 둔 것이 있는 시퀀스만)
			for _, kind in state.Seq.KINDS do
				for k, slist in (state.me and state.me.seqs and state.me.seqs[kind]) or {} do
					if #slist > 0 then
						table.insert(list, { what = state.Seq.id(kind, k), name = state.Seq.name(kind, k) })
					end
				end
			end
			-- 가진 펫 · 탈것(2026-10-21 점검 — PC는 가방의 캐시 탭에서 퀵슬롯으로 끌어 놓는다 · 폰은 여기서 단추에 놓는다. 누르면 꺼내기 · 넣기 / 타기 · 내리기)
			local cash = state.cash
			if not cash and state.cashFetchNow then
				state.cashFetchNow() -- 아직 모르면 묻는다(받으면 목록이 다시 그려진다)
			end
			for _, kind in { "pets", "mounts" } do
				for _, id in (cash and cash[kind]) or {} do
					local prod = CashWindow.product(id)
					table.insert(list, { what = id, name = if prod then prod.name else id })
				end
			end
			for _, id in state.touchSlots do
				if id and Quick.ride(id) and not (cash and (table.find(cash.pets or {}, id) or table.find(cash.mounts or {}, id))) then
					local prod = CashWindow.product(id)
					table.insert(list, { what = id, name = if prod then prod.name else id }) -- 놓아 둔 것은 목록에 남긴다
				end
			end
			-- 배운 온오프 사출기
			local toggle = KitSim.data[state.who].toggle.id
			if KitSim.isToggle(kitHero(), toggle) then
				for _, sk in CLASSES.classes[state.who].skills do
					if sk.id == toggle then
						table.insert(list, { what = toggle, name = sk.name })
					end
				end
			end
			return list
		end,
		apply = quickHooks.apply,
		-- 누르고 있으면 이어서 쓰는 스킬: 공격 스킬(사냥기 · 보스기)
		--  힘을 모을 수 있는 기술(힘 모으기를 배운 액시온의 강타 기술)은 이어 쓰지 않는다 — 누르고 있으면 모인다
			repeats = function(id: string): boolean
			-- 2~4차의 사냥기 · 보스기도 이어 쓴다 — 누르고 있는 것(몰아치기 · 난도질 · 난타) · 모으는 것(초승달 가르기) · 이어 누르는 것은 빼고
			id = KitSim.face(kitHero(), id) -- (무니 「가호」면 실제로 나가는 얼굴로 — 2026-12-03 점검: 그 전에는 누르고 있으면 「가호」의 파티 버프를 0.5초마다 다시 걸었다)
			local castDef = COMBAT.cast[id]
			if castDef then
				if castDef.type ~= "mob" and castDef.type ~= "boss" then
					return false
				end
				for _, s in Kitset.skill(id).segs or {} do
					if s.hold or s.charge or s.needPress then
						return false
					end
				end
				return true
			end
			local def = COMBAT.skills[id]
			return def ~= nil and (def.type == "mob" or def.type == "boss") and KitSim.chargeTime(kitHero(), id) == 0
		end,
		-- 상황 단추: 떨어진 것이 가까우면 줍고, 아니면 ↑(문 · 주민)
		onAct = function(down: boolean)
			if not down then
				Input.release("pickup")
				Input.release("up")
			else
				-- 단추의 글씨와 같은 셈(위 actKind — 2026-12-03): 룬이 1순위(2026-11-12 사용자 "무조건 룬이 1순위로") → 떨어진 것 → 상자 · 문 · 퀘스트의 자리 · 주민 · 경관 →
				--  곁에 아무것도 없을 때만 마을 눈싸움의 「눈 줍기」(줍기 키와 같은 길). 그 전에는 주민 · 문만 피해 퀘스트의 자리 앞에서도 눈을 뭉쳤다
				local kind = if state.body then actKind(state.body.x, state.body.y) else nil
				Input.press(if kind == "pickup" or kind == "snow" or kind == "race" then "pickup" else "up")
			end
		end,
		onChat = function()
			Chat.toggle() -- 「채팅」 단추(2026-11-06)
		end,
		onPage = function()
			state.touchFlip() -- 「페이지」 단추(2026-11-25)
		end,
		onToggle = function(on: boolean)
			ViewOpts.applyUi() -- 그 기기 종류(PC · 폰)의 화면 배치를 다시 건다(2026-11-25 사용자 "ui위치 이것저것 건드려서 편집하고 게임을 나갔다가 들어오거나 ui 조정한게 다 원상복구되어버려")
			require(script.Parent.touchBar).setTouch(on) -- 바로가기 판(2026-11-13)
			Hud.setTouch(on)
			QuestHud.setTouch(on)
			GainLog.setTouch(on)
			Chat.setTouch(on) -- 폰: 채팅 판은 「채팅」 단추로 여닫는다(2026-11-06)
			if state.placeParty then
				state.placeParty()
			end
		end,
		-- 메뉴: 창 이름이 적힌 큰 단추들(새 배치 · 예전 배치) · 바로가기 배치는 묶음 메뉴(2026-11-13 — ui/menuGrid.luau: state.openMenuGrid)
		onMenu = function()
			if touchMenu then
				touchMenu:Destroy()
				touchMenu = nil
				return
			end
			if state.openMenuGrid then
				state.openMenuGrid() -- (세 배치 모두 묶음 메뉴 — 2026-11-14 · 「메뉴」 단추는 이제 없고 바로가기 줄의 「전체」가 연다)
				return
			end
			local items = state.touchMenuList() -- (창 · 출석 · 업적 · 관리 · 단추 배치 · 화면 배치 · 캐릭터 선택 — 2026-11-13 묶음 메뉴와 같이 쓰게 위로 뺐다)
			state.touchMenuItems = {}
			-- 단추가 화면보다 길면(폰의 화면 틀은 768x432 — 단추 열셋이면 520) 판은 화면에 들어가는 만큼만 서고, 그 안에서 위아래로 민다
			--  사용자 2026-10-13(폰에서 해 보고): "메뉴탭 열었을때 스크롤이 되어야해 모든메뉴를 접근할수가 없다" — 치수는 Layout.touchMenu(공방 ui.js의 UILAYOUT.touchMenu)
			local m = Layout.touchMenu(#items, Stage.uiH)
			local K = Layout.TOUCHMENU
			local holder = Stage.place(Stage.ui, "TouchMenu", "tc", 480 - m.w / 2, m.top, m.w, m.h)
			holder.ZIndex = 160
			local panel = Ui.panel(holder, 0, 0, m.w, m.h)
			local list = Ui.scroll(panel, K.pad, K.pad, m.w - K.pad * 2, m.viewH, m.contentH, K.bar)
			list.Name = "List"
			list.ZIndex = 2
			for i, win in items do
				local itemBtn = Ui.button(list, win.name, 0, (i - 1) * K.row, m.btnW, function()
					holder:Destroy()
					touchMenu = nil
					state.touchMenuPick(win.id) -- (전에는 여기서 창을 바로 열어 폰에서는 상점이 창으로 열리고 마을 밖에서도 열렸다 — 2026-10-21 점검)
				end, { h = K.btnH, font = "body", main = win.id == "@arrange" })
				state.touchMenuItems[win.id] = itemBtn.frame -- 튜토리얼(꿈)이 그 줄을 반짝이게 한다
			end
			touchMenu = holder
		end,
	})

	Touch.setCounts()
	-- 바로가기 판(폰 단추 배치 「바로가기」 — 2026-11-13 touchBar.luau): 칸 = 창(PC의 단추 줄과 같은 길) · 「전체」 = 묶음 메뉴
	do
		local TouchBar = require(script.Parent.touchBar)
		TouchBar.init({
			open = function(id: string)
				if touchMenu then
					touchMenu:Destroy()
					touchMenu = nil
				end
				state.openWin(id)
			end,
			all = function()
				state.openMenuGrid()
			end,
			name = function(id: string): string
				local L = UI_DATA.layout.menu.labels
				local info = Windows.info(id)
				return (L and L[id]) or (info and info.name) or id
			end,
		})
		Touch.barFrame = TouchBar.frame
		-- (손가락 단추가 켜졌는가 = Touch.on — 전에는 그 순간 단추 판이 보이는가(Touch.root.Visible)를 넘겨, 들어올 때 대화 · 장면 · 캐릭터 선택으로 판이 잠깐 숨어 있으면
		--  바로가기 줄이 꺼진 채로 남아 「바로가기」 배치에서 메뉴가 통째로 사라졌다 — 2026-11-14 사용자 "다른 버전ui 에서 메뉴탭이 아예 사라저버리는데?")
		TouchBar.setTouch(Touch.on == true)
		ViewOpts.applyTouch()
	end

	-- 내 상태가 올 때마다: 레벨이 올라 새 창이 열리면 메뉴 칸이 생기고 한 번 반짝인다 · 스마트폰 물약 단추의 남은 수
	state.afterSelf = function(me)
		jobCall() -- 전직할 레벨이 됐으면 「달이 부른다」
		local fresh = Windows.setLevel(me.level)
		if #fresh > 0 then
			drawKeyHints()
			for _, id in fresh do
				Hud.flashMenu(id)
			end
		end
	end

	-- 게임에 들어온다: 처음 화면(캐릭터 고르기) 위로 막을 치고 → 그 뒤에서 게임 화면을 그리고 → 그림이 다 불러와지면 막을 걷는다(아래 — 화면이 돌기 시작한 뒤)
	Curtain.cover()
	enterScene(first.scene, first.x, first.y, first.room)
	state.roomFlush()
	Title.close() -- 게임 화면이 그려졌다: 처음 화면을 걷는다
	state.busy = true

	-- 캐릭터 고르기 화면으로 돌아간다(메뉴 → 캐릭터 선택): 서버가 저장하고 세계에서 빼 준 뒤, 고르기 화면에서 고른 캐릭터로 다시 들어온다.
	--  그동안 게임 화면은 멈춰 있다(자리 보고 · 기술 · 창을 여는 키를 받지 않는다). 확인용 임시 캐릭터(LuneGuest = 직업)에게는 고르기 화면이 없다.
	state.toSelect = function()
		if state.paused then
			return
		end
		state.paused = true
		Input.paused = true
		while Windows.closeTop() do
		end
		Talk.close()
		local left = Net.Invoke("Chars", "leave", nil, nil)
		if not (left and left.select) then
			state.paused, Input.paused = false, false
			if state.fx then
				state.fx:float("이 캐릭터로는 캐릭터 선택으로 갈 수 없다", state.body.x, state.body.y - 46, Effects.MINT, 1.6)
			end
			return
		end
		-- 게임 화면의 것(이름표 · 문 위의 글 · 손가락 단추)은 고르기 화면 위에 비치지 않게 숨긴다
		local touchWas = Touch.root ~= nil and Touch.root.Visible
		Hud.root.Visible = false
		Overlay.root.Visible = false
		if Touch.root then
			Touch.root.Visible = false
		end
		DeathBox.hide()
		Guide.clear()
		state.guild = nil -- (앞 캐릭터의 길드 화면 — 2026-11-24)
		state.war, state.warBoard, state.warWhy = nil, nil, nil
		pcall(function()
			require(script.Parent.guildAsk).show(Hud.root, nil, function() end)
		end)
		PartyHud.ask(nil) -- 앞 캐릭터가 받은 파티 초대는 지운다(서버는 이미 지웠다 — 2026-10-18 검토)
		closeMenus()
		Music.play(MUSIC.title)
		table.clear(state.roomHeld)
		state.roomWait = true -- (앞 캐릭터의 맵을 떠났다 — 이제부터 오는 방의 소식은 다음 캐릭터의 첫 맵의 것)
		local got = Title.run(left.select, {
			skipLoading = true,
			invoke = function(action: string, a: any, b: any, c: any) -- c = 만들 때 「달빛 버닝 캐릭터로」(2026-11-27)
				return Net.Invoke("Chars", action, a, b, c)
			end,
		})
		adopt(got)
		state.daily = nil
		state.fetchDaily() -- 바꿔 들어온 캐릭터의 일일 의뢰
		state.attend, state.ach = nil, nil
		state.fetchAttend() -- 출석 칸(오늘 처음이면 창이 뜬다 — 계정에 하루 한 번이라 대개는 이미 찼다)
		if state.fetchCountdown then
			state.fetchCountdown() -- 겨울 카운트다운의 판(2026-11-24)
		end
		Windows.resetLevel(got.self.level)
		local keyType = if got.self.keyType == "wasd" then "wasd" else "arrow"
		if keyType ~= state.keyType then -- (2026-12-12 S735: 고르기 화면에서 조작 타입을 골랐다 — 전에는 다시 접속할 때까지 앞의 타입 그대로였다)
			state.keyType = keyType
			state.applyKeyType(keyType)
		end
		Input.reset()
		Input.import(got.self.keys)
		drawKeyHints()
		Touch.setCounts()
		Curtain.cover() -- 고르기 화면 위로 막을 치고, 그 뒤에서 게임 화면을 그린다
		enterScene(got.scene, got.x, got.y, got.room)
		state.roomFlush()
		Hud.root.Visible = true
		Overlay.root.Visible = true
		if Touch.root then
			Touch.root.Visible = touchWas
		end
		Title.close()
		state.acc = 0
		state.busy = true
		state.paused, Input.paused = false, false
		state.firstLift() -- 그 장면의 그림이 다 불러와진 뒤에 막을 걷는다
	end

	local markT = 0
	RunService:BindToRenderStep("LuneFrame", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if state.paused then
			return -- 캐릭터 고르기 화면에 가 있다
		end
		state.now += dt
		-- 소리(2026-11-24 — 사용자가 가져온 것): 체력이 25% 아래인 동안 심장 소리 · 달빛 상점에 들어가 있는 동안 상점의 곡(나오면 그 장면의 곡으로)
		if state.me then
			Music.lowHp(state.me.hp, state.me.maxHp, state.dead)
		end
		if CashShop.isOpen() ~= (state.shopMusic == true) then
			state.shopMusic = CashShop.isOpen()
			if state.shopMusic then
				Music.play("bgm_shop")
			elseif state.sceneKey then
				Music.scene(state.sceneKey)
			end
		end
		-- 눈길 질주(2026-12-09 S693 Aether로 만든 곡): 판이 열린 동안은 질주의 곡 · 닫으면 그 장면의 곡으로
		local racing = require(script.Parent.raceView).active()
		if racing ~= (state.raceMusic == true) then
			state.raceMusic = racing
			if racing then
				Music.play("bgm_snowdash")
			elseif state.shopMusic then
				Music.play("bgm_shop")
			elseif state.sceneKey then
				Music.scene(state.sceneKey)
			end
		end
		state.acc = math.min(state.acc + dt, STEP * MAX_STEPS)
		while state.acc >= STEP do
			state.acc -= STEP
			step()
		end
		if state.questsDirty and state.drawQuestsNow then -- 청해 둔 퀘스트 알리미 · 표시 다시 그리기(한 장면에 한 번)
			state.questsDirty = nil
			local okQ, errQ = pcall(state.drawQuestsNow) -- (an error here must not skip this frame's draw)
			if not okQ then
				task.spawn(error, errQ, 0)
			end
		end
		draw(dt)
		if CashShop.isOpen() then
			CashShop.step(state.now, dt) -- 달빛 상점의 미리보기(내 캐릭터 · 펫 · 탈것)
			if Input.take("win:cash") then
				CashShop.leave(state.shopCtx) -- ` 키를 한 번 더: 나온다
			end
		end
		Hud.step(dt) -- 체력 바의 효과
		QuestHud.step(state.now) -- 켠 길찾기 단추의 빛
		-- 파티 창이 열려 있는 동안: 이 서버의 사람 목록을 WHO_EVERY초마다 묻는다(2026-11-21 — 맵을 옮긴 사람 · 새로 들어온 사람이 목록에 따라온다 · 닫혀 있으면 묻지 않는다)
		if Windows.isOpen("party") and state.now - (state.whoAt or -99) >= 5 then
			state.whoAt = state.now
			Net.FireServer("Party", "who")
		end
		-- 길찾기의 화살표: 켜 둔 퀘스트의 지금 진행에 맞는 쪽을 머리 위에(쓰러졌거나 장면을 바꾸는 중에는 숨긴다)
		if state.naviArrow then
			local dirNow = nil
			if state.navi and not state.dead and not state.busy and state.me and not CineView.active() then -- 장면이 도는 동안은 화살표를 숨긴다
				Navi.prepare(state.sceneKey) -- 이 맵의 발판과 길을 조금씩 잰다(다 재면 화살표가 발판을 따라 가리킨다)
				-- 땅에 서 있는 동안 1초에 10번만 다시 셈한다(맵이 바뀌었거나 방향이 없으면 바로 — 2026-10-18 검토: 매 장면 맵 사이의 길 · 발판 길을 다시 셈했다)
				--  바람(2026-12-13 S740): 바람 기둥에 실려 가는 동안 · 튀는 구름에서 튕기는 동안에도 셈한다(Navi.footing — 올라타거나 튕긴 때는 바로) · 날개 발판으로 나는 동안은 감춘다
				local footX, footY, footOn = Navi.footing(state.sceneKey, state.body)
				if footOn == "fly" then
					state.naviDir, state.naviScene, state.naviOn = "none", state.sceneKey, footOn
				elseif footOn == nil and state.naviDir ~= nil and state.naviScene == state.sceneKey then
					state.naviOn = nil -- 여느 뜀 · 떨어지는 중: 그대로 두고, 내려서는 때 바로 다시 셈한다(아래 footOn ~= naviOn)
				elseif state.naviDir == nil or state.naviScene ~= state.sceneKey or (footX and (footOn ~= state.naviOn or state.now - (state.naviAt or -9) >= 0.1)) then
					state.naviAt, state.naviOn = state.now, footOn
					local mobs = {}
					if state.mobs then
						for id, m in state.mobs.mobs do
							if m.state ~= "gone" and m.state ~= "dead" then
								-- 길찾기는 { id, kind, x, y }를 본다 — 화면의 몬스터는 종류 · 높이를 info에 둔다(2026-10-18 검토: 그대로 넘겨 종류가 맞지 않아 사냥터에서 화살표가 몬스터를 가리키지 않고 사라졌다)
								table.insert(mobs, { id = id, kind = m.info.kind, x = m.x, y = m.info.y })
							end
						end
					end
					local arrow = Navi.arrow(state.navi, state.sceneKey, footX or state.body.x, footY or state.body.y, state.quests, state.me.level, state.daily, mobs, footOn)
					state.naviDir, state.naviScene = if arrow then arrow.dir else "none", state.sceneKey
				end
				-- 뛰어오른 동안에는 땅에 있을 때의 방향을 그대로 둔다(공중에서는 선 발판이 없어 길을 셈하지 못한다 — 화살표가 깜빡이지 않게)
				dirNow = state.naviDir
			else
				state.naviDir = nil
			end
			state.naviArrow:set(dirNow, state.body.x, state.body.y, state.now)
		end
		if state.me and state.body then
			if state.skill then
				TutView.cast = true -- 튜토리얼: 기술을 썼다
			end
			-- 꿈(튜토리얼)에서는 Lv.1이어도 가방이 열린다(「가방 열기」 미션) — 꿈을 나서면 거둔다. 바뀌면 화면 아래의 단추 줄을 다시 그린다
			local dreaming = Tutorial.isDream(state.sceneKey)
			if (Windows.extra.bag == true) ~= dreaming then
				Windows.extra.bag = if dreaming then true else nil
				if not dreaming then
					Windows.close("bag")
				end
				if state.drawKeyHints then
					state.drawKeyHints()
				end
			end
			local skillKey, skillName = state.slotOf("mob")
			TutView.update({
				tut = state.me.tut, skip = state.me.tutSkip, scene = state.sceneKey, zones = SCENES.scenes[state.sceneKey] and SCENES.scenes[state.sceneKey].tut,
				body = state.body, touch = Touch.on, key = state.keyName, dt = dt,
				skill = if skillKey then ("%s 키 「%s」"):format(skillKey, skillName or "") else nil, potion = (state.slotOf("potion")),
				windows = { bag = Windows.isOpen("bag"), stat = Windows.isOpen("stat"), skill = Windows.isOpen("skill") }, find = state.tutFind,
			})
		end
		do -- 위 가운데에 떠 있는 판(보스 체력 · 토벌 · 배) 가운데 가장 낮은 아래 끝 — 안내 글 · 큰 알림을 그 아래로(검토 ⑥: 폰에서 토벌 판이 y 58로 내려와 안내 글 50 · 큰 알림 86과 겹쳤다 — 전에는 보스 줄만 봤다)
			local below: number? = if BossView.box ~= nil and BossView.box.Visible then (BossView.top or Layout.BOSS.y) + BossView.box.Size.Y.Offset else nil
			local rb, vb = RiftView.bottom(), VoyageView.bottom() -- (no table per frame)
			if rb and (below == nil or rb > below) then
				below = rb
			end
			if vb and (below == nil or vb > below) then
				below = vb
			end
			Guide.setBelow(below)
		end
		require(script.Parent.runeView).step(dt) -- 룬의 해방 판 · 별똥별에 닿았나(2026-11-07)
		Guide.step(dt)
		require(script.Parent.originBanner).step(dt) -- 각성기의 이름(2026-11-14)
		MapName.step(dt, (BossView.box ~= nil and BossView.box.Visible) or (RiftView.box ~= nil and RiftView.box.Visible) or CineView.active() or Windows.anyOpen()) -- 보스 체력 · 토벌 · 던전의 판(같은 위 가운데 — 2026-10-21) · 퀘스트 연출이 그 자리를 쓰거나 창이 열리면(창의 윗부분과 겹친다 — 2026-10-18) 바로 사라진다. 보스 체력은 칸이 보일 때만(전에는 한 번 보인 보스의 이름이 남아, 첫 보스 뒤로 맵 이름이 영영 안 떴다 — 2026-10-18 검토)
		GainLog.step(dt)
		markT += dt
		if markT >= 0.25 then
			markT = 0
			debugMarks()
			Guide.setHint(if Talk.npc then nil elseif state.body and require(script.Parent.runeView).near(state.body.x, state.body.y) then Input.upFix(require(lune.data["rune.generated"]).rune.words.hint) else state.guide()) -- 말풍선이 떠 있는 동안은 안내를 걷는다 · 룬 곁이면 「↑ 룬 해방」(2026-11-07)
		end
	end)
	-- 처음 장면의 그림이 다 불러와지면 막을 걷는다(그때까지 캐릭터는 멈춰 있다)
	state.firstLift()
	DebugBot.auto(state) -- Studio + Workspace의 LuneBot이면 디버그 AI를 켠다(실제 서버 · 속성이 없으면 아무 일도 하지 않는다)
	print(("[lune] 시작 — 장면 %s · 캐릭터 %s · 배율 x%s"):format(state.sceneKey, state.who, tostring(math.floor(Stage.scale * 100 + 0.5) / 100)))
end

return Boot
