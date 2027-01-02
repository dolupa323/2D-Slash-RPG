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
	-- (2026-12-30 S918 번체 중국어) 중국어 화면은 한자를 대만의 모양으로 · 줄은 한자 사이에서 바꾼다
	pixelText.HantWhen = function(): boolean
		return Lang.code == "zh"
	end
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
require(script.Parent.uiSound).sfx = function(key) return Music.sfx(key) end -- 창 · 단추 · 물건 · 알림의 소리(2026-12-28 S879 — client/lune/uiSound.luau)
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
	require(lune.sim.invite).clock = serverNow -- (달빛 동행 — 2026-12-18 S800)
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
-- also = 더 받을 그림 번호들(이름이 아니라 — 처음 화면에 선 영웅의 판)
local function preload(only: { string }?, notify: ((number, number) -> ())?, also: { string }?)
	local list = table.clone(also or {})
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
	-- 경험치 · 드롭률 쿠폰은 누르면 바로 쓴다(2026-12-28 S882 사용자 "경험치쿠폰,드랍률쿠폰 그 사용할때 의사묻는거 없애고" — 12-26 S861의 물음 상자를 뺐다).
	--  같은 쿠폰을 1초 안에 거듭 누른 것은 한 번으로 친다(키를 두 번 친 것에 두 장이 나가지 않게 — 제가 정한 것)
	local goods = if what then Items.goods(what) else nil
	if goods and (goods.kind == "bmExp" or goods.kind == "bmDrop") then
		if state.couponKind == goods.kind and os.clock() - (state.couponAt or -9) < 1 then
			return
		end
		state.couponKind, state.couponAt = goods.kind, os.clock()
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
	if ok and res and res.why then
		-- 창 위의 알림으로(2026-12-27 S868): 전에는 내 머리 위에 민트로 떠, 가방의 「캐시」 탭에서 꺼내기 · 장착이 안 된 까닭이 창에 가려 보이지 않았다
		Guide.toast(res.why, if res.ok == false then "bad" else nil)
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
-- 내 몸 그림의 이름(2026-12-26 S864 — 아르테): 「마지막 싸움」에서는 옛 나무 활을 멘 몸 · 하얀 화살을 받기 전에는 화살 없는 몸 · 그 밖은 직업의 것
state.bodyWho = function(key: any): string
	local who = Tutorial.lookOf(state.who, key)
	return if who ~= state.who then who elseif state.who == "bow" and state.quests then Quests.bodyOf(state.quests, state.who) else who
end
state.lookOf = function(look: any)
	look = require(lune.sim.dye).shown(look, state.who, if state.me then state.me.job else 1) -- (1차 아르테의 등에 멘 하얀 화살 — 2026-12-26 S864)
	return { point = if typeof(look) == "table" then look.point else nil, robe = if typeof(look) == "table" then look.robe else nil, skin = state.mySkin, horn = state.myHorn }
end
-- 캐시 무기: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-10-23)
state.toggleWskin = function(id: string)
	once(function()
		cashInvoke("wskin", if state.mySkin == id then false else id)
	end)
end
-- 뿔 염색: id = 그것(장착한 것이면 해제한다) — 가방의 캐시 탭(2026-12-30 S914 염색 뽑기 상자)
state.toggleHorn = function(id: string)
	once(function()
		cashInvoke("horn", if state.myHorn == id then false else id)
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
-- 의자(2026-12-18 S799 — client/lune/chairView.luau · 서버 chairOps.luau): 앉기 · 일어나기 · 같이 앉기 · 내려 주기. 서버가 정하고 사람 목록(Who)으로 알린다
--  내가 펴 둔 의자(화면이 아는 것 — 먼저 일어난 것까지 · 없으면 nil)
state.myChair = function(): string?
	local a = state.chairs and state.chairs.seatOf[state.myId]
	if a and a.owner == state.myId and state.chairs.gone == nil then
		return a.rec.id
	end
	return nil
end
-- 일어난다: 화면에서 먼저 내려서고(서버의 답을 기다리지 않는다) 서버에 알린다 — 움직이기 · 뛰기 · 기술 · 가방의 「일어나기」
state.chairStand = function()
	if state.chairs then
		state.chairs:leave()
	end
	task.spawn(function()
		pcall(Net.Invoke, "Cash", "chair", { a = "stand" })
	end)
end
-- id = 그 의자(펴 둔 것이면 접는다) · say = 만화 액자의 대사(없으면 적는 칸을 연다 — 서버가 10자로 다듬고 로블록스 글 거르기를 거친다)
state.toggleChair = function(id: string, say: string?)
	-- 놓아 둔 만화 액자에 앉으려고 대사를 적었다(아래 chairJoin이 적는 칸을 열었다 — 2026-12-24 S855)
	local seat = state.comicSeat
	state.comicSeat = nil
	if seat and say ~= nil and seat.id == id then
		state.chairJoin(seat.owner, seat.k, say)
		return
	end
	if state.myChair() == id then
		state.chairStand()
		return
	end
	local q = require(script.Parent.chairView).BY[id]
	if q and q.comic and say == nil then
		Windows.open("cash", "comic:" .. id, true)
		return
	end
	once(function()
		cashInvoke("chair", { a = "open", id = id, d = if state.dir == -1 then -1 else 1, say = say })
	end)
end
-- 남의 의자의 빈 자리에 같이 앉는다(↑ · 폰의 상호작용 단추)
--  say = 만화 액자의 대사: 길드 하우스에 놓아 둔 액자면 앉기 전에 적는 칸을 연다(2026-12-24 S855 디스코드 "길드 하우스에 배치하면 말풍선에 말을 쓸 수 없고" — 비워 두고 앉아도 된다)
state.chairJoin = function(owner: any, k: number, say: string?)
	local rec = state.chairs and state.chairs.recs[owner]
	local q = rec and rec.placed and require(script.Parent.chairView).BY[rec.id]
	if q and q.comic and say == nil then
		state.comicSeat = { owner = owner, k = k, id = rec.id }
		Windows.open("cash", "comic:" .. rec.id, true)
		return
	end
	once(function()
		cashInvoke("chair", { a = "join", owner = owner, seat = k, say = say })
	end)
end
-- 내 의자에 같이 앉은 사람을 내려 준다(그 사람의 「캐릭터 정보」 창 — 그 사람은 1분 동안 내 의자에 다시 못 앉는다)
state.chairKick = function(who: any)
	once(function()
		cashInvoke("chair", { a = "kick", who = who })
	end)
end
-- 탄 채 대쉬(2026-11-03 사용자 "다른 로벅스 라이딩과 랭킹보상으로 지급된 라이딩에 대쉬 기능을 추가해 할로윈늑대는 대쉬 없고 … 지금은 탈것 타고 대쉬하면 탈것 내려지거든?
--  그게아니라 탈것대쉬가 나가야하는거야"): 대쉬가 있는 탈것(ride.generated의 dash — 공방 design/ride.js)을 탄 채 직업의 대쉬 키(1차 대쉬)를 누르면 기술을 보내지 않고
--  (서버가 내리지 않는다) 탈것이 보는 쪽으로 내달린다 — 지나간 자리에 탈것 · 탄 영웅의 잔상이 연달아(사용자 "샤샤샥처럼 그 탈것의 그림자가 연속적으로" — 처음의 줄무늬는 뺐다) ·
--  같은 방 사람에게도(RideDash → RideDashed). 탄 채 대쉬로 받았으면 true(다시 쓰기 동안도 —
--  그때 내리지 않는다) · 대쉬가 없는 탈것(할로윈 늑대 · 쿠폰의 떠도는 책)이면 false → 전처럼 내리고 그 직업의 대쉬
state.rideDashTry = function(): boolean
	local body = state.body
	if not (state.ride and state.ride:riding()) or not body or body.climb ~= nil or state.skill or state.dead or state.busy or require(script.Parent.raceView).covering() then -- (루돌프 레이싱 동안은 탄 채 대쉬도 없다 — 2026-12-08 S680)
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
	-- 나는 탈것으로 날고 있으면(physics P.flyStep — 2026-12-19 S804p 사용자 「공중에서 대시도되고」) 누른 쪽 여덟 방향으로(아무 쪽도 누르지 않으면 보는 쪽) · 땅에서는 전처럼 보는 쪽 가로로
	local dx, dy = state.dir, 0
	if body.flying then
		local ax = Input.axis()
		local ay = (if Input.held("down") then 1 else 0) - (if Input.held("up") or Input.held("climb") then 1 else 0)
		if ax ~= 0 or ay ~= 0 then
			local len = math.sqrt(ax * ax + ay * ay)
			dx, dy = ax / len, ay / len
		end
	end
	state.rideDash = { v = dx * d.speed, vy = if body.flying then dy * d.speed else nil, t = d.dist / d.speed } -- (내달리는 동안 탈것의 잔상 — 아래 그리는 곳의 rideTrail)
	state.ride.dashAt, state.ride.dashTo = state.now, state.now + d.dist / d.speed -- (그동안 탈것의 대시 동작 — rideView · 그 동작이 있는 탈것만)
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
	if Windows.isOpen("moonmarket") and not Town.is(key) then
		Windows.close("moonmarket") -- 달돈 마켓도(2026-12-23 S847)
	end
	if Windows.isOpen("trade") then
		Windows.close("trade") -- 1대1 교환은 같은 맵에서만(2026-12-24 S853) — 맵을 떠나면 취소된다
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
	state.decorHold = nil -- 하우스 꾸미기에서 든 의자(장면을 떠나면 내려놓는다 — 2026-12-22 S842)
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
	state.sprite = Sprite.new(state.view.heroLayer, state.bodyWho(key), RideView.Z.me) -- (my band: pets / summons 1 - mount 2 - hero 3 - mount-back 4 · the dash afterimages are 0 = under my band - 2026-11-24 night · 2026-12-04 S613 four levels)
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
	local function readMine(list)
		for _, w in list or {} do
			if state.myId ~= nil and w.id == state.myId then
				state.myPet, state.myRide = w.pet or nil, w.ride or nil
				state.myPets = if typeof(w.pets) == "table" then w.pets elseif w.pet then { w.pet } else {} -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
				state.mySkin = w.wskin or nil -- 장착한 캐시 무기(계정의 것 — 2026-10-23)
				state.myHorn = w.horn or nil -- 장착한 뿔 염색(2026-12-30 S914)
				state.myDskin = w.dskin or nil -- 장착한 데미지 스킨(2026-10-29)
				state.myBubble = w.bubble or nil -- 장착한 말풍선 꾸밈(2026-11-07)
				state.myNtag = w.ntag or nil -- 장착한 이름표 테두리(2026-11-10)
			end
		end
	end
	readMine(room and room.who)
	-- 막이 닫히는 사이에 그 맵의 명단(Who)이 먼저 왔으면 그것이 더 새 것(아래 다른 사람의 명단과 같다 — 2026-12-14 S749, 길게 마구 누르는 시험 275가 찾음):
	--  전에는 옮겨 질 때 실려 온 옛 이름표로 덮어, 막이 닫히는 사이에 탄 탈것이 화면에서만 내려졌다(서버는 탄 채 — 다음 Who가 올 때까지 둘이 달랐다)
	if state.whoNext and state.whoNext.key == key then
		readMine(state.whoNext.roster)
	end
	state.sprite:setLook(state.lookOf(state.me and state.me.look)) -- 무기 · 로브 색(염색 — 2026-10-22) · 캐시 무기(2026-10-23)
	state.ride = RideView.new(state.view.heroLayer, RideView.Z.me, scene) -- 내 펫 · 탈것(영웅의 ZIndex = RideView.Z.me — 탈것 · 펫은 그 뒤, 탈것의 등은 그 앞 · 펫은 이 맵의 땅 위를 걷는다)
	state.ride:setPets(state.myPets or {})
	state.rideHeard = state.myRide
	state.ride:setRide(state.myRide)
	-- 펫이 주우러 갈 것 = 내가 주울 수 있고(남이 떨군 것 · 남의 퀘스트 물건이 아니고) 가방에 들어가는 것(2026-12-13 S743 — 전에는 가리지 않아, 주울 수 없는 것 앞에서 3초마다 다시 뛰었다)
	state.ride.can = function(d): boolean
		return Effects.mine(d, state.myId, state.now) and Effects.fits(d, state.bag)
	end
	state.mobs = MobsView.new(state.view.mobLayer, room, state.over)
	RiftView.enter(room.rift) -- 토벌의 방이면 위 가운데의 판(아니면 숨긴다)
	BossView.setWeekly(room.weekly) -- 주간 보스의 방이면 보스 체력 바 위에 난이도 · 남은 시간(아니면 숨긴다 — 2026-10-24)
	if scene.santa then
		Windows.close("xmas") -- 산타 레이드의 방에 들어왔다(2026-12-21 S829b): 입장을 누른 크리스마스 창 · 그 뒤의 이벤트 창을 닫는다(파티원의 창도)
		Windows.close("event")
	end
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
	state.others:setWho(if state.whoNext and state.whoNext.key == key then state.whoNext.roster else room.who or {})
	-- 의자(2026-12-18 S799 — chairView.luau): 이 맵에 펴 둔 의자들 · 앉은 사람의 자리(다른 사람은 othersView가 그 자리에 그린다)
	state.chairs = require(script.Parent.chairView).new(state.view.heroLayer, state.over, state.myId, state.view.chairLayer, state.view.skyLayer)
	state.chairs:setWho(if state.whoNext and state.whoNext.key == key then state.whoNext.roster else room.who or {})
	state.chairs.headroom = function(x: number, y: number): number -- 그 땅 위로 막힌 칸까지의 점(열기구가 천장을 뚫지 않게 — 2026-12-29 S888)
		local tx = math.floor(x / 16)
		for ty = math.floor(y / 16) - 4, 0, -1 do
			for k = tx - 1, tx + 1 do
				if P.cell(scene, k, ty) == "#" then
					return y - (ty + 1) * 16
				end
			end
		end
		return math.huge
	end
	require(script.Parent.guildHouse).attachChairs(state.chairs) -- 길드 하우스에 놓아 둔 의자(2026-12-21 S831 — 하우스가 아니면 아무것도 달지 않는다)
	state.others.chairSeat = function(id, class, now)
		return state.chairs:seat(id, class, now)
	end -- (막이 닫히는 사이에 온 명단이 있으면 그것이 더 새 것 — 2026-12-12 S735)
	state.others.chairMelt = function(id, now)
		return state.chairs:melt(id, now) -- 모래시계 의자(2026-12-26 S861)
	end
	state.whoNext = nil
	require(script.Parent.lightView).enter(state.view, key) -- 빛 효과(2026-12-29 S890 — 설정의 「빛 효과」를 켠 때만 놓는다)
	state.grave = Grave.new(state.view.graveLayer) -- 내 비석(쓰러졌을 때만 보인다)
	state.tag = Ui.tag(state.over, Others.tagText(if state.me then state.me.level else 1, state.myName), Ui.COLOR.text, 220, true, Others.levelText(if state.me then state.me.level else 1)) -- 판 바깥 왼쪽에 레벨(2026-10-21)
	Ui.tagSkin(state.tag, state.myNtag) -- 내 이름표 테두리(2026-11-10)
	state.tagLevel = if state.me then state.me.level else 1
	state.tagTitle = if state.me then state.me.title or false else false
	Others.setTitle(state.tag, state.tagTitle) -- 내 이름표 아래의 칭호(2026-10-26)
	state.tagGuild = if state.me then state.me.gname or false else false
	state.tagMark = if state.me then state.me.gmark or false else false -- (길드 마크 — S908)
	Others.setGuild(state.tag, state.tagGuild, state.tagMark) -- 내 이름표 아래의 길드 이름(2026-11-24)
	Chat.setGuild(state.tagGuild ~= false) -- 채팅 창의 「길드」 탭 · 보낼 곳(길드가 있을 때만 — 2026-11-24)
	ViewOpts.onLang = function() -- 언어를 바꾸면(2027-01-02 S949): 「↑ …」 이름표를 그 말로 · 떠 있는 주민의 말풍선을 그 글의 크기로
		state.relabelUp()
		Talk.resay()
	end
	ViewOpts.onTags = function() -- 설정의 「이름표 — 칭호 · 길드」를 바꾸면: 내 이름표 · 다른 사람들의 이름표를 다시(2026-11-25)
		if state.tag then
			Others.setTitle(state.tag, state.tagTitle)
			Others.setGuild(state.tag, state.tagGuild, state.tagMark)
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
	state.cast.apart = state.others.apart -- 몬스터를 따로 잡는 사람들(2026-12-28 S877 — othersView.setWho가 채운다)
	state.fx.dots = state.cast.fx -- 떨어진 룬의 표시(effects.luau Effects.RUNE — 2026-12-21 S831)가 그리는 점 그림판
	state.cast.onBanner = function(name: string, tone) -- 각성기의 이름(2026-11-14 — client/lune/originBanner.luau)
		local c = tone and tone.l or 0xffffff
		require(script.Parent.originBanner).show(name, Color3.fromRGB(bit32.rshift(c, 16) % 256, bit32.rshift(c, 8) % 256, c % 256))
	end
	require(script.Parent.runeView).attach(state.cast.fx) -- 룬 · 별똥별 조각을 그 장면의 점 그림판에(2026-11-07)
	-- 보상의 방이면 보상 상자(2026-10-28 — client/lune/boxView.luau) · 들어서면 위 가운데에 「상자 앞에서 ↑」
	require(script.Parent.boxView).enter(state.view.mobLayer, state.over, room.box, state.cast)
	if room.box and not room.box.opened then
		local WW = require(lune.sim.weekly).DATA.words
		-- (격파의 MVP 판이 떠 있으면 그 판이 닫힌 뒤에 — 2026-12-27 S868: 판이 10초 동안 이 알림을 덮어, 상자를 여는 법을 읽지 못했다)
		local MP = require(script.Parent.ui.mvpPanel)
		local key = state.sceneKey
		task.spawn(function()
			local t0 = os.clock()
			while MP.shown() and os.clock() - t0 < 15 do
				task.wait(0.25)
			end
			if state.sceneKey == key and not require(script.Parent.boxView).opened() then
				Guide.banner(Input.upShow(WW.boxHint), WW.boxShare, 4)
			end
		end)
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
	state.actor.oldBow = Tutorial.lookOf(state.who, state.sceneKey) ~= state.who -- 옛 나무 활로 쏜다(「마지막 싸움」 — kits/bow.luau)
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
		-- 텔레포트(3차 이동기 — 2026-12-27 S869): 지금 자리에서 가로로 dx만큼 한 번에(벽 앞에 선다 — 서버 caster.luau와 같은 셈) → 떠난 자리, 닿은 자리
		blink = function(dx: number): (number?, number?)
			if state.dead then
				return nil, nil
			end
			local from = state.body.x
			state.body.x = P.blink(SCENES.scenes[state.sceneKey], from, state.body.y, dx)
			state.reportT = REPORT -- 옮긴 자리를 바로 알린다
			return from, state.body.x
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
-- 닫힌 문의 안내(2026-12-27 S868): 문을 여는 퀘스트를 지금의 내 형편에 맞게 — 전에는 늘 「「!!」 보스 퀘스트를 먼저 끝내자」라, 레벨이나 앞 퀘스트가 모자라 「!!」가 아직 안 뜬 사람은 없는 표시를 찾아다녔다.
--  받을 수 있다 → 「이름」 — 누구에게 받는다 · 레벨이 모자라다 → 「이름」 — Lv.n부터 받는다 · 하는 중 → 「이름」을 끝내면 열린다 · 앞 퀘스트가 남았다 → 먼저 「앞 퀘스트」을(를) 끝낸다
state.doorHint = function(p): string?
	local id = p.done or p.need
	local def = id and Quests.def(id)
	if not def then
		return nil
	end
	local book, level = state.quests or {}, if state.me then state.me.level else 1
	local st = Quests.state(book, level, id)
	if st == "active" or st == "ready" then
		return ("「%s」 퀘스트를 끝내면 열린다"):format(def.name)
	elseif st == "open" then
		return ("「%s」 — %s"):format(def.name, Quests.giverLine(def, state.npcNames and state.npcNames[def.giver] or "주민"))
	end
	-- 앞에 남은 것 가운데 지금 손댈 수 있는 것까지 거슬러 올라간다
	local cur, guard = def, 0
	while cur.after and guard < 40 do
		local prev = Quests.def(cur.after)
		if not prev or (book[prev.id] and book[prev.id].done) then
			break
		end
		cur = prev
		guard += 1
	end
	if cur ~= def then
		return ("먼저 「%s」 퀘스트를 끝낸다"):format(cur.name)
	elseif level < def.lv then
		return ("「%s」 — Lv.%d부터 받는다"):format(def.name, def.lv)
	end
	return nil
end
-- 탈것에 타고 내리는 소리(2026-12-28 S879): 탄 것이 바뀐 때만 한 번
state.mountSound = function(ride)
	if (ride ~= nil) ~= (state.rideHeard ~= nil) then
		Music.sfx(if ride ~= nil then "act_mount_on" else "act_mount_off")
	end
	state.rideHeard = ride
end
-- 문으로 나간다(↑ · 직업의 첫 싸움을 마치는 장면 뒤 — 2026-12-26 S864: ↑의 안에 있던 것을 그대로 옮겼다)
state.enterPortal = function(portal)
	-- 서버에 묻는 것과 막을 치는 것을 같이 시작한다(막이 다 덮일 즈음 대답이 와 있다). 서버가 받아 주지 않으면 그 자리에서 막만 다시 걷힌다
	state.reportMove(state.body, true) -- (지금 자리를 먼저 — 걷다가 누르면 서버가 옛 자리로 셈해 막만 쳤다 걷혔다: 2026-12-03 점검)
	local from = state.sceneKey
	do -- 건물의 문은 나무 문 소리 · 그 밖의 문(포탈)은 빨려 드는 소리(2026-12-28 S879)
		local a, b = SCENES.scenes[from], SCENES.scenes[portal.to]
		Music.sfx(if (a and a.indoor) or (b and b.indoor) then "w_door" else "act_portal")
	end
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
				Guide.toast("문이 열리지 않았다 — 조금 뒤 다시 눌러 주세요", "bad") -- (2026-12-27 S868 — 전에는 화면만 까맣게 됐다 돌아왔다)
			end
		end
		return if reply and state.sceneKey == from then reply else nil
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
		state.rideHeard = nil -- (기술 소리에 묻히게 — 내리는 소리는 내지 않는다)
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
		state.fx:streaks(state.body.x, state.body.y, def.speed, state.dir, Effects.dashTone(state.who))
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
-- 거두는 동작을 움직여 끊을 수 있는가(2026-12-16 S791 — 무니의 보스기 셋: kits/mooni.luau의 moveOut · 디스코드 제보 "월광대참이후 이동가능까지의 딜레이만 줄여주실수있나요").
--  그 구간의 마지막 타의 장을 지났고(그 다음 장부터 — 서버의 타가 먼저 나가게) · 이어지는 구간이 없거나 이어 누르지 않았으면 → 원래 동작이 끝나기까지 남은 진짜 초. 아니면 nil
--  (그 전에는 마지막 타 뒤에도 내려찍기 0.33초 · 월광선 0.57초 · 월광 대참 0.33초 / 휩쓸기 0.47초 동안 제자리에 서 있었다)
local function kitMoveOut(sk): number?
	local s = sk.s
	if not s.moveOut or s.loop or s.hold or s.charge or s.till then
		return nil
	end
	local nextS = sk.kdef.segs[sk.seg + 1]
	if nextS and (not nextS.needPress or sk.pressed) then
		return nil
	end
	local evs = s.evs or {}
	local hit = if #evs > 0 then evs[#evs][1] else -1
	if (s.from or 0) + math.floor(sk.t * (s.fps or 14)) <= hit then
		return nil
	end
	local haste = if s.fixed then 1 else math.max(state.haste, 0.01) -- (stepKit과 같은 빠르기 — 공격 속도 버프면 남은 동작도 그만큼 짧다)
	return math.max(0, Caster.segTime(state.who, s) - sk.t) / haste
end

-- 이어지는 구간을 기다린다(2026-12-19 S804q — 리븐 암살 연계 2타 · 사용자 「1,2타가 아예 나뉘어야해 / 메이플 섀도어 암살스킬처럼」 · 공방 luneTab.js의 pend와 같다):
--  앞 구간이 끝났거나 섬영으로 끊긴 뒤 그 다음 구간의 wait초 안에 같은 키를 누르면 그 구간부터 나간다(서버 sim/caster.luau도 그 안에서는 첫 구간을 받지 않는다).
--  기다리는 동안은 그 스킬 칸에 테두리를 켠다(Hud.setActive — 사출기를 켜 둔 칸과 같은 테두리 · 공방의 「2타」 글 대신)
local function clearPend()
	local p = state.pend
	if not p then
		return
	end
	state.pend = nil
	local set = table.clone(Hud.active or {})
	set[p.id] = p.was
	Hud.setActive(set)
	Touch.refresh()
end
local function setPend(id: string, seg: number, lv: number?, wait: number)
	clearPend()
	local set = table.clone(Hud.active or {})
	state.pend = { id = id, seg = seg, lv = lv, till = state.clock + wait, was = set[id] }
	set[id] = true
	Hud.setActive(set)
	Touch.refresh()
end
-- 그 구간의 타가 모두 나갔는가(마지막 타의 장을 지났다 — 위 kitMoveOut과 같은 셈 · 서버 Caster.hitsOut보다 늦거나 같다)
local function kitHitsOut(sk): boolean
	local s = sk.s
	local evs = s.evs or {}
	local hit = if #evs > 0 then evs[#evs][1] else -1
	return (s.from or 0) + math.floor(sk.t * (s.fps or 14)) > hit
end
local function startKit(id: string, seg: number, lv: number?)
	clearPend() -- (어떤 2~4차 기술이든 시작하면 기다리던 구간은 사라진다 — 기다리던 그 구간을 시작할 때도)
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
			if nextS and nextS.wait then
				setPend(sk.id, sk.seg + 1, sk.lv, nextS.wait) -- (리븐 암살 연계: 1초 안에 다시 누르면 2타 — 위 setPend)
			end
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
		sp.tag = Ui.tag(state.over, Input.upLead(sp.act), Ui.COLOR.accent, 220) -- (「위」 글쇠 — WASD 타입이면 W · 2026-11-24 저녁)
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
	elseif require(script.Parent.raceView).covering() then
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
	local upKind, upAt = upNearest(x, y, false) -- (↑가 잡을 것과 같은 셈 — 가장 가까운 것: 2026-12-01)
	if state.chairs and state.body and state.body.ground then
		local owner, _, dist = state.chairs:freeSeatNear(x, y)
		if owner and dist and (upAt == nil or dist < math.abs(upAt.x - x)) then
			return "chair" -- 의자의 빈 자리 곁(2026-12-18 S799): 단추 = 「같이 앉기」(↑와 같은 길)
		end
	end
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
	if not hudOnly and require(script.Parent.raceView).covering() then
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
--  캐릭터 고르기 화면에 있는 동안(state.roomWait)은 셈하지 않는다(2026-12-23 S849 — 디스코드 「전직 알림」: 바꿔 들어온 캐릭터의 레벨이 먼저 오고 퀘스트는 아직 앞 캐릭터의 것이라,
--   2차까지 한 부캐로 놀다 Lv.161 본캐로 들어오면 「3차 전직」을 받으라고 떴다). 들어온 뒤에는 퀘스트를 처음 그릴 때 한 번 셈한다(drawQuestsNow)
local function jobCall()
	if not state.me or state.roomWait then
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
		local pend = state.pend
		if pend and pend.id == id and not cur and state.clock <= pend.till and (state.skillHold or 0) > state.clock then
			state.lastTry = "busy" -- (섬영의 lock 동안: 기억해 두었다가 풀리는 장에 — 아래 pressSkill)
			return
		end
		if pend and pend.id == id and not cur and state.clock <= pend.till and (state.skillHold or 0) <= state.clock then
			startKit(id, pend.seg, pend.lv) -- 기다리던 구간(리븐 암살 연계 2타 — 위 setPend)
			state.skill.action = action
			return
		end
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
		if not kdef.instant and (state.skillHold or 0) > state.clock then
			state.lastTry = "busy" -- 거두는 동작을 움직여 끊었다: 원래 동작이 끝나는 때까지(위 kitMoveOut — 2026-12-16 S791)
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
			-- 다시 쓰기가 없는 anytime(리븐 섬영 — 2026-12-19 S804q — 다시 쓰기가 없어진 섬영을 다른 스킬의 타 위에 겹쳐 연타하면 리븐 DPS가 두 배(시험 104 혼자 Lv.150: 초당 5,202,427 → 10,501,296) · 사용자 「그래야 캔슬로쓰지」 · 메이플 섀도어의 메소 익스플로전 캔슬처럼): 다른 스킬 중에는 끊는 자리(cutBy · 그 구간의 타가 모두 나간 뒤)에서만 · 서버 Caster:begin과 같다
			--  막히면 기억해 둔다(아래 pressSkill의 skillBuf — 끊는 자리가 열리는 장에 나간다)
			local sk0 = state.skill
			if kdef.anytime and castDef.cd <= 0 and sk0 and not (sk0.kit and sk0.s and sk0.s.cutBy == id and kitHitsOut(sk0)) then
				state.lastTry = "busy"
				return
			end
			state.cds[id] = state.clock + math.max(castDef.cd, if castDef.cd <= 0 then math.max(Caster.INSTANT_GAP, kdef.lock or 0) else 0.5) -- (다시 쓰기가 없는 것 — 리븐 섬영: 매크로 막기 간격만 · 서버와 같다 · 2026-12-19 S804q)
			state.cast:instant(a, id)
			sendSkill(id, 1, state.body.x, state.body.y, state.dir)
			skillSound(id)
			-- 끊기(2026-12-18 S803 · 2026-12-19 S804q — 리븐 섬영이 암살 연계 1타의 남은 거두는 동작을 끊는다 · 서버 sim/caster.luau Caster:begin의 cutBy와 같다):
			--  지금 구간이 이 기술로 끊기는 구간이고 그 구간의 타가 모두 나갔으면 — 이어 눌러 두었으면 다음 구간을 바로 · 아니면 그 구간의 wait초 기다린다
			local sk = state.skill
			if sk and sk.kit and sk.s and sk.s.cutBy == id and kitHitsOut(sk) then
				local nextS = sk.kdef.segs[sk.seg + 1]
				if nextS and sk.pressed and not kdef.lock then
					startKit(sk.id, sk.seg + 1, sk.lv)
				else
					state.skill = nil
					a.charge = 0
					if nextS and nextS.wait then
						setPend(sk.id, sk.seg + 1, sk.lv, nextS.wait)
						if sk.pressed then
							state.skillBuf = { id = sk.id, action = sk.action, t = state.clock + (kdef.lock or 0) + 0.35 } -- (미리 눌러 둔 2타: 아래 lock이 풀리는 장에 나간다 — pressSkill의 skillBuf)
						end
					end
				end
			end
			-- lock(2026-12-19 S804q — 섬영으로 암살 연계의 거두는 동작을 바로 끊으면 한 번이 1.08초 → 약 0.5초라 DPS가 두 배(시험 104 혼자 Lv.150 섬영 0.15초 연타: 초당 21,012,789 · 끊지 않는 손 5,202,427) — 메이플 섀도어의 메소 익스플로전처럼 캔슬하는 기술도 제 동작 시간을 쓴다): 쓴 뒤 그만큼 다른 기술을 시작하지 않는다 · 걷기 · 뛰기는 그대로(서버 Caster:begin의 a.lockTill과 같다)
			if kdef.lock then
				state.skillHold = math.max(state.skillHold or 0, state.clock + kdef.lock)
			end
			return
		end
		-- 뛰는 중에도 쓰는 것: 사냥기 · 보스기(묶음이 따로 정한 것은 그대로). 땅에서 쓰는 기술은 땅에서만
		local airOk = if kdef.air ~= nil then kdef.air else (castDef.type == "mob" or castDef.type == "boss")
		if not state.body.ground and not state.held and (not airOk or kdef.ground) then -- (용암 거인에게 잡혀 공중에 묶인 동안은 땅에서 쓰는 것도 — 2026-11-10)
			state.lastTry = "air" -- (내려서기 직전에 누른 것이면 땅에 닿는 장에 나간다 — pressSkill · 2026-12-27 S868)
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
				state.fx:streaks(state.body.x, state.body.y, def.speed, state.dir, Effects.dashTone(state.who))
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
	if (state.skillHold or 0) > state.clock then
		state.lastTry = if def.type == "move" then nil else "busy" -- 거두는 동작을 움직여 끊었다: 대쉬도 원래 동작이 끝나는 때까지(서버가 그때까지 받지 않는다 — 위 kitMoveOut · 2026-12-16 S791)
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
		state.fx:trail(sk, STEP, state.who, segDef.clip, frame, state.body.x, state.body.y, state.dir, Effects.dashTone(state.who))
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

-- 기다리는 친구 신청 · 길드 가입 신청이 있는가(메뉴 칸의 노란 점 — 2026-12-27 S868: 상자가 사라지면 창을 열어 봐야만 알았다)
state.friendWait = function(): boolean
	return state.friend ~= nil and typeof(state.friend.ins) == "table" and #state.friend.ins > 0
end
state.guildWait = function(): boolean
	return state.guild ~= nil and typeof(state.guild.apps) == "table" and #state.guild.apps > 0
end
-- 누르고 있으면 이어서 쓰는 스킬인가: 폰의 단추(touch.luau opts.repeats) · PC의 키(step — 2026-12-27 S868)가 같이 쓴다
state.repeats = function(id: string): boolean
	-- 2~4차의 사냥기 · 보스기도 이어 쓴다 — 누르고 있는 것(몰아치기 · 난도질 · 난타) · 모으는 것(초승달 가르기) · 이어 누르는 것은 빼고
	id = KitSim.face(kitHero(), id) -- (무니 「가호」면 실제로 나가는 얼굴로 — 2026-12-03 점검: 그 전에는 누르고 있으면 「가호」의 파티 버프를 0.5초마다 다시 걸었다)
	local castDef = COMBAT.cast[id]
	if castDef then
		if castDef.type ~= "mob" and castDef.type ~= "boss" and not (castDef.job == 1 and castDef.type == "attack") then -- (궁수의 평타 「마법 화살」도 이어 쓴다 — S845)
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
end
-- 싸우는 중인가: 보스의 방 · 스킬을 쓰는 중 · 쓴 지 3초 안(2026-12-27 S868 — 잘못 스친 누름으로 배치 · 다른 사람의 창이 열리지 않게)
state.fighting = function(): boolean
	return state.bossRoom == true or state.skill ~= nil or state.clock - (state.skillAt or -99) < 3
end
-- 쓰러졌을 때 묻는 상자의 안내 한 줄(2026-12-27 S868 — 없으면 nil): 던전 · 토벌 = 문 앞으로 나간다 · 오늘 횟수는 줄지 않는다 / 보스에서 데스 카운트를 다 썼고 파티원이 남아 싸운다 = 기다리면 함께 받는다
state.deathHint = function(): string?
	local rv = RiftView.view
	if rv ~= nil and rv.state == "run" then
		return "rift"
	end
	local wv = BossView.weekly
	if wv ~= nil and wv.state == "fight" and not wv.practice and (BossView.livesLeft() or 9) <= 1 then
		for _, m in (state.party and state.party.members) or {} do
			if m.id ~= state.myId and m.scene == state.sceneKey then
				return "wait"
			end
		end
	end
	return nil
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
				(BossView.weekly ~= nil and BossView.weekly.state == "clear") or Tutorial.isDream(state.sceneKey), state.deathHint()) -- 마을로 가지 않고 그 방의 처음 자리에서 일어난다(서버 onReturn — 2026-12-11 S722: 「일어나기」)
		end
	end
	if state.dead or state.busy then
		P.step(scene, body, { mx = 0, calm = true }, STEP)
		return
	end
	-- 루돌프 레이싱(2026-12-09 S686 혼자 달리기 — raceView.luau): 달리는 판이 화면을 덮은 동안 캐릭터는 그 자리에 서 있고 게임의 키는 모두 버린다(기술 · 물약 · 창 · 줍기 · 문 — 키는 달리는 판만 받는다)
	if require(script.Parent.raceView).covering() then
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
	-- 이어 받은 퀘스트의 말(2026-12-25 S855 — questLink.luau의 flowTalk): 장면이 끝나면 주는 사람이 찾아온 것으로 그 자리에서 말한다(받는 말의 첫 줄 = 「(누가 왔다.)」)
	local flow = state.flowTalk
	if flow then
		local def = Quests.def(flow.id)
		local st = state.quests and state.quests[flow.id]
		if not def or not st or st.done then
			state.flowTalk = nil
		elseif CineView.active() or #state.cineQueue > 0 or Talk.npc then
			flow.at = os.clock() + 0.3
		elseif def.region == "arte" and #(scene.mobs or {}) > 0 then
			flow.at = os.clock() + 1 -- 꿈의 말(아르테의 「멀리서」 · 「숲의 활」)은 몬스터가 없는 맵에 왔을 때(싸우는 중에 대화창이 덮지 않게 — 2026-12-26 S864)
		elseif os.clock() >= flow.at and body.ground and not state.skill then
			state.flowTalk = nil
			Talk.start({ id = def.giver, name = CineView.npcName(def.giver), x = body.x, y = body.y, lines = def.offer }, def.offer, def.name)
			return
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
	local first, firstAt = nil, nil
	if wantUp then
		first, firstAt = upNearest(body.x, body.y, calm) -- 닿는 것들 가운데 가장 가까운 것의 가지(2026-12-01 — 위 upNearest)
	end
	-- 의자(2026-12-18 S799): 남의 의자의 빈 자리 곁에서 ↑ = 같이 앉기(문 · 간이 포탈 · 퀘스트의 자리 · 주민이 그 자리보다 가까우면 그것)
	if wantUp and state.chairs and body.ground then
		local owner, k, dist = state.chairs:freeSeatNear(body.x, body.y)
		if owner and k and dist and (firstAt == nil or dist < math.abs(firstAt.x - body.x)) then
			state.chairJoin(owner, k)
			wantUp = false
		end
	end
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
			Guide.toast(Tutorial.dataOf(state.me.tut).shut or "꿈의 미션을 모두 마치면 문이 열린다", "bad")
			return
		end
		-- 직업의 첫 싸움을 마치는 문(2026-12-26 S864 — 아르테 「마지막 싸움」): 장면(outro)을 먼저 튼다 → 장면이 끝나면 아래 outroGo가 저절로 나간다
		if portal and Tutorial.isDream(state.sceneKey) and state.me and state.me.tut and not state.outroGo then
			local outro = Tutorial.dataOf(state.me.tut).outro
			if outro and Cine.byId(outro) then
				state.outroGo = { portal = portal, id = outro, on = false }
				return
			end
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
			-- 싸우는 중인 보스 · 던전 · 토벌의 방에서 나가는 문: 한 번 더 묻는다(2026-12-27 S868): 나가면 그 방으로 돌아올 수 없고 혼자였으면 보스의 체력도 사라지는데,
			--  문 곁에서 ↑(폰은 「들어가기」)를 한 번 스치기만 해도 바로 나가졌다. 3초 안에 다시 누르면 나간다(보상의 방의 boxLeaveAsk와 같은 꼴)
			local fighting = (BossView.weekly ~= nil and BossView.weekly.state == "fight") or (RiftView.view ~= nil and RiftView.view.state == "run")
			if fighting and not (state.fightLeaveAsk and os.clock() - state.fightLeaveAsk < 3) then
				state.fightLeaveAsk = os.clock()
				Guide.toast("나가면 이 싸움으로 돌아올 수 없다 — 한 번 더 누르면 나간다", "bad")
				return
			end
			state.fightLeaveAsk = nil
			state.enterPortal(portal)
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
					state.fx:float(state.doorHint(p) or WW.closedHint, p.x, p.y - 56, Effects.MINT, 3)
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
					state.fx:float(if over then Format.fill(DW.high, { b = cap }) else state.doorHint(p) or DW.closedHint, p.x, p.y - 56, Effects.MINT, 3)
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
		state.skillAt = state.clock -- (방금 스킬을 썼다 — 폰의 빈 단추 · 사람 누르기가 싸우는 중인지 본다: state.fighting)
		trySkill(id, action)
		if state.lastTry == "air" then
			-- 뛰는 중에 누른 땅 기술(2026-12-27 S868 — 살라맨더 밖의 네 직업): 전에는 말없이 버려져, 내려서기 조금 전에 누르면 다시 눌러야 했다. BUF초 안에 내려서면 그 장에 나간다
			state.skillBuf = { id = id, action = action, t = state.clock + BUF, air = true }
		elseif (state.who == "salamander" or (Kitset.skill(id) or {}).anytime or (state.pend and state.pend.id == id)) and state.lastTry == "busy" then -- (리븐 섬영: 끊는 자리에서 · 기다리는 2타: 섬영의 lock이 풀리는 장에 — 2026-12-19 S804q)
			state.skillBuf = { id = id, action = action, t = state.clock + BUF }
		end
		state.lastTry = nil
	end
	local buf = state.skillBuf
	if buf then
		state.skillBuf = nil
		if (buf.air or state.who == "salamander" or (Kitset.skill(buf.id) or {}).anytime or (state.pend and state.pend.id == buf.id)) and not state.dead and state.clock <= buf.t then
			state.lastTry = nil
			trySkill(buf.id, buf.action)
			if state.lastTry == "busy" or (buf.air and state.lastTry == "air") then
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
	-- PC: 공격 스킬의 키를 누르고 있으면 이어서 쓴다(2026-12-27 S868 — 폰의 단추는 처음부터 그랬다: touch.luau의 HOLD_FIRST · HOLD_NEXT와 같은 0.3초 뒤 0.12초마다 · 같은 스킬만 state.repeats).
	--  전에는 PC만 한 번 칠 때마다 키를 다시 눌러야 했다. 나가는 빠르기는 스킬의 동작이 정하므로 연타보다 빨라지지 않는다
	state.holdKeys = state.holdKeys or {}
	for i = 1, Quick.N do
		local what = state.slots[i]
		local h = state.holdKeys[i]
		if what and Input.held("slot:" .. i) and state.repeats and not Quick.item(what) and not Quick.ride(what) and not state.Seq.of(what) and state.repeats(what) then
			if not h or h.what ~= what then
				state.holdKeys[i] = { what = what, next = state.clock + 0.3 }
			elseif state.clock >= h.next then
				h.next = state.clock + 0.12
				if not state.skillBuf then
					pressSkill(what, "slot:" .. i)
				end
			end
		elseif h then
			state.holdKeys[i] = nil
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
			if goods and left <= 0 and Bag.countUse(state.bag, id) > 0 then -- (이벤트의 교환 불가 쿠폰도 — 2026-12-20 S809)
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
	-- 의자(2026-12-18 S799): 앉아 있는 동안 ←→ · 뛰기를 누르거나 기술을 쓰면 일어난다 — 화면에서 먼저 내려서고 서버에 알린다(서버도 자리 보고 · 기술 · 맞음에서 일으킨다)
	if state.chairs and state.chairs:sitting() and (mx ~= 0 or Input.peek("jump") or state.skill ~= nil or state.dead or body.climb ~= nil) then
		state.chairStand()
	end
	-- 거두는 동작을 움직여 끊는다(위 kitMoveOut — 2026-12-16 S791): ←→를 누르고 있거나 뛰기를 누르면 이 걸음부터 걷고 뛴다(아래 「기술 중이 아닐 때」의 길 — 그 뛰기도 그대로).
	--  다음 기술(뛰기 · 걷기가 아닌 것)은 원래 동작이 끝나는 때(state.skillHold)까지 기다린다 — 서버도 그때까지 다음 기술을 받지 않는다(sim/caster.luau Caster:busy)
	if state.skill and state.skill.kit and (mx ~= 0 or Input.peek("jump")) and not state.dead then
		local left = kitMoveOut(state.skill)
		if left then
			state.skillHold = state.clock + left
			state.skill = nil
			clearPips()
		end
	end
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
			input.flyMount = m and m.fly -- 나는 탈것(2026-12-19 S804p — 달빛 그리폰: 공중에서 뛰기 = 날기 · physics P.flyStep)
			-- 탄 채 대쉬(2026-11-03 — state.rideDashTry): 보는 쪽으로 내달린다 · 그동안 떨어지지 않는다(직업 대쉬와 같다) · 날고 있으면 누른 쪽 여덟 방향(vy)
			local rd = state.rideDash
			if rd then
				local use = math.min(STEP, rd.t)
				input = { mx = 0, vx = rd.v * use / STEP, vy = if rd.vy then rd.vy * use / STEP else nil, float = true, down = false, flyMount = input.flyMount, speed = input.speed }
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
	-- 바로가기 판의 점(2026-11-13): 판에 있는 칸은 그 칸에 · 판에 없는 것은 「전체」에.
	--  2026-12-22 S836 버그 제보 "능력치 올릴수있을때 위쪽 핫바엔 노란색점안뜨는": 전에는 가방 · 스킬 칸에만 점을 켜고 나머지(능력치 · 경매 · 출석 · 이벤트 · 업적 · 모험의 서 · 공지)는
	--  늘 「전체」에만 켰다 — 「바로가기 고치기」로 능력치를 줄에 올려 둔 사람은 그 칸에 점이 없었다. 이제 줄에 있는 칸마다 그 칸의 점을 켜고(묶음 메뉴의 점과 같은 표 state.menuMarks), 「전체」는 줄에 없는 것만 모은다
	local TouchBar = require(script.Parent.touchBar)
	--  (state.menuMarks는 아래에서 만든다 — 그 전에 불리면 Hud의 네 점 + 받을 것(state.moreMark)으로)
	if state.menuMarks then
		TouchBar.syncMarks(state.menuMarks())
	else
		TouchBar.syncMarks({ bag = Hud.marks.bag == true, skill = Hud.marks.skill == true, stat = Hud.marks.stat == true, auction = Hud.marks.auction == true }, state.moreMark == true)
	end
end
state.socialMark = function() -- (친구 · 길드의 화면을 새로 받았다 — 「메뉴」의 점을 다시 맞춘다)
	local me = state.me
	local mark = (me ~= nil and ((me.attReady or 0) + (me.achReady or 0) + (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0)) or (state.bond ~= nil and Bond.ready(state.bond)) or noticeUnread() or state.friendWait() or state.guildWait()
	Hud.markMenu("more", mark)
	state.moreMark = mark
	phoneMark()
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
		-- 장면의 화살 한 대(2026-12-24 S851 — 아르테: shared/lune/cine.luau의 arrow): 그림만 — 꽂힐 때까지의 초
		arrow = function(from, toX: number, s, toY: number?): number?
			return state.cast and state.cast:sceneArrow(from, toX, { black = s.black == true, hand = s.hand == true, toY = toY })
		end,
		-- 층진 땅에서 그 자리의 땅(장면이 세운 것의 foot) — 막힌 칸의 윗면 가운데 y에 가장 가까운 것
		ground = function(x: number, y: number): number
			local sc = state.view and state.view.scene
			local rows = sc and sc.rows
			if not rows then
				return y
			end
			local T = 16
			local tx, y0 = math.floor(x / T), math.floor(y / T + 0.5)
			local best: number? = nil
			for ty = math.max(1, y0 - 4), math.min(#rows - 1, y0 + 6) do -- (ty = 0부터 센 줄)
				if string.sub(rows[ty + 1], tx + 1, tx + 1) == "#" and string.sub(rows[ty], tx + 1, tx + 1) ~= "#" and (best == nil or math.abs(ty - y0) < math.abs(best - y0)) then
					best = ty
				end
			end
			return if best then best * T else y
		end,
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
	-- 장면의 동작(2026-12-24 — cine.luau의 act · arrow): 그 동작을 한 번
	local cst = CineView.state()
	local act = cst and cst.over.hero and cst.over.hero.act
	local actClip = act and char.clips[act.clip]
	local actF = if actClip then math.floor(act.t * (if act.clip == "shoot" then 20 else actClip.fps)) + 1 else 0
	if actClip and actF <= #actClip.frames then
		poseClip, poseFrame = act.clip, actF
	elseif sk and sk.kit then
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
	local hx, hy = Cast.glideX(me, body.x, dt), body.y -- (텔레포트한 몸은 이미 도착해 있고 그림만 나눠 따라간다 — 2026-12-27 S869)
	local glideX = hx
	-- 의자(2026-12-18 S799 — chairView.luau): 앉아 있으면 그 자리에 서기 모습으로 · 의자가 보는 쪽으로(앉은 동안 탈것은 감춘다 — 서버가 내린다)
	local seatX, seatY, seatD, seatX0 = nil, nil, nil, nil
	if state.chairs and not state.dead and not sk then
		seatX, seatY, seatD, seatX0 = state.chairs:seat(state.myId, state.who, state.now)
	end
	state.seatX = seatX0 or seatX -- (내 이름표를 그 자리 아래로)
	state.actor.seated = seatX ~= nil -- (앉은 동안 직업 게이지를 그리지 않는다 — 킷의 g.sitting · 2026-12-22 S839)
	local rideSunk = nil -- 탄 영웅이 탈것의 그림자에 잠긴 몫(그림자 대시 — rideView의 shade · 2027-01-01 S942)
	if state.ride then
		-- (맞음은 뺐다 — 2026-12-03 플레이어 제보 「쿠폰으로 받은 펫이 공격받으면 사라졌다 생겼다 해요」: 맞을 때마다 0.25초 탈것을 감추고 영웅을 땅에 세워 깜빡여 보였다. 이제 탄 채 맞은 깜빡임만)
		local hide = body.climb ~= nil or sk ~= nil or state.dead or seatX ~= nil
		-- 내 펫은 떨어진 것에 닿으면 서버에 알린다(PetPick — 서버가 거리 · 주인을 확인하고 줍는다)
		local rx, ry, rs, sunk = state.ride:update(state.now, dt, glideX, body.y, state.dir, math.abs(body.vx or 0) > 1, not body.ground, hide, state.fx and state.fx.drops, petPick)
		rideSunk = sunk
		state.actor.rideSize = rs -- 탄 동안 영웅을 작게(cast.luau의 look이 곱한다 · 내리면 nil)
		if rx then
			hx, hy = rx, ry
			if not held then
				poseClip, poseFrame = "idle", Sprite.frameAt(char, "idle", state.now, false)
			end
			-- 탄 채 대쉬(state.rideDashTry)로 내달리는 동안: 탈것 + 탄 영웅의 잔상이 연달아(직업 대쉬의 잔상과 같은 때 · 색)
			local rdm = state.rideDash and RideView.MOUNT[state.ride.rideId]
			if rdm and rdm.shade and state.fx and state.ride.shownClip == "dash" then
				state.fx:rideShade(state.ride, state.ride.dashAt, state.ride.rideId, body.x, body.y, state.who, Sprite.frameAt(char, "idle", state.now, false), rx, ry, rs, state.dir) -- (그림자 대시 — S942)
			elseif rdm and rdm.dash and state.fx and state.ride.shownClip then
				state.fx:rideTrail(state.rideDash, dt, rdm.dash, state.ride.rideId, state.ride.shownClip, state.ride.shownF, body.x, body.y, state.who, Sprite.frameAt(char, "idle", state.now, false), rx, ry, rs, state.dir, Effects.dashTone(state.who))
			end
		end
	end
	if seatX then
		hx, hy = seatX, seatY
		if not held then
			poseClip, poseFrame = "idle", Sprite.frameAt(char, "idle", state.now, false)
		end
	end
	state.sprite.melt = if seatX and state.chairs then state.chairs:melt(state.myId, state.now) else rideSunk -- 모래시계 의자: 발부터 모래로(2026-12-26 S861)
	cast:look(me, state.sprite, poseClip, poseFrame, hx, hy, seatD or state.dir, alpha)
	state.drawX, state.drawY = hx, hy -- 몸을 그린 자리(탄 동안은 안장 위 — 채팅 말풍선이 이 머리 위에 뜬다: 2026-12-05)
	-- 쓰러지는 동작이 끝나면 몸 대신 비석이 선다
	local downFor = if state.dead then state.deadT - #char.clips.death.frames / char.clips.death.fps else -1
	if downFor >= 0 then
		Grave.put(state.grave, body.x, body.y, downFor)
		state.sprite.label.Visible = false
	else
		state.grave.Visible = false
	end
	me.x, me.y, me.dir, me.ground, me.vx, me.vy = glideX, body.y, state.dir, body.ground, body.vx or 0, body.vy or 0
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
	do -- 직업의 첫 싸움을 마치는 장면(「마지막 싸움」 → 「문을 잠그다」 — S864): 튼다 → 까매지면 막을 이어 쳐 둔다 → 끝나면 문으로 나간다
		local go = state.outroGo
		if go and not go.on then
			go.on = true
			queueCine({ Cine.byId(go.id) })
		elseif go and CineView.active() then
			local st = CineView.state()
			if st and st.def.id == go.id and st.fade >= 1 and st.i >= #st.def.steps then
				Curtain.cover(0)
			end
		elseif go and #state.cineQueue == 0 and not state.busy then
			state.outroGo = nil
			state.enterPortal(go.portal)
		end
	end
	CineView.update(dt)
	local cst = CineView.state()
	if state.who == "bow" then -- (장면이 몸을 갈아입히면 그것 · 아니면 지금의 몸 — 2026-12-26 S864)
		state.sprite:swap(if cst and cst.wear then cst.wear else state.bodyWho(state.sceneKey))
	end
	state.view.camOverride = if cst then cst.cam else nil
	state.view.npcOver = if cst then cst.over else nil
	state.view.portalLayer.Visible = not (cst and cst.noGates)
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
	-- 나는 탈것을 탄 동안(2026-12-20 S810): 탄 영웅이 높이 앉은 만큼 카메라의 위 여유를 늘리고 · 날고 있으면 늘 부드럽게 따라간다(sceneView SceneView:update)
	local seatUp = 0
	if state.ride and state.ride:riding() and body.climb == nil then
		local m = RideView.MOUNT[state.ride.rideId]
		if m and m.fly and m.seat then
			seatUp = math.max(0, -(m.seat.dy or 0))
		end
	end
	state.view:update(glideX, body.y, state.now, body.ground, body.lift ~= nil, body.flying == true, seatUp) -- (바람 기둥을 타는 동안은 위를 넓게 — 2026-12-09 S698)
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
	do -- 다른 사람을 흐리게 보는 동안은 내 캐릭터 · 탈것 · 펫을 맨 앞에(2026-12-29 S885 — 그대로 볼 때는 전과 같은 차례)
		local z = if ViewOpts.others > 0 then RideView.Z.top else RideView.Z.me
		if state.sprite.zNow ~= z then
			state.sprite.zNow = z
			state.sprite.label.ZIndex = z
		end
		if state.ride then
			state.ride:setZ(z)
			state.ride:setVeil(1, ViewOpts.petVeil()) -- (설정의 「펫」 — 2026-12-29 S888)
		end
	end
	if state.chairs then
		state.chairs:update(state.now, function(uid)
			if uid == state.myId then
				return state.sprite.label.ZIndex, state.sprite
			end
			local o = state.others.list[uid]
			if o then
				return o.sprite.label.ZIndex, o.sprite
			end
			return nil, nil
		end, CineView.hideTags(), ViewOpts.veil(), ViewOpts.fx)
		-- PC: 같이 앉을 수 있는 빈 자리 곁이면 그 자리 위에 「↑ 같이 앉기」(폰은 상호작용 단추의 글 — actKind)
		local owner, k = nil, nil
		if not Touch.on and body.ground and not state.dead then
			owner, k = state.chairs:freeSeatNear(body.x, body.y)
		end
		state.chairs:showHint(owner, k, CineView.hideTags())
		-- 하우스 꾸미기(2026-12-22 S842 — ui/decorWindow.luau): 든 의자를 내 발밑에 비쳐 보인다 — 놓을 수 있는 자리(평평한 바닥 위 · 문과 포탈 앞이 아니다: 서버 guildOps의 chairSpot과 같은 셈)가 아니면 붉게
		local hold = state.decorHold
		local scene = if hold then SCENES.scenes[state.sceneKey] else nil
		if hold and scene and scene.guild and not state.dead then
			local gx = math.floor(body.x + 0.5)
			-- 발밑 1점 안에 막힌 칸 · 얇은 발판이 있는가(서버 World.grounded의 land와 같은 칸들 — 계단의 비탈 위는 칸이 없어 아니다 · 16 = 칸 한 변 · 5 = 몸 상자의 반)
			local okSpot = false
			local ty = math.floor(body.y / 16 + 0.5)
			if body.ground == true and body.climb == nil and math.abs(body.y - ty * 16) <= 1 and P.ladderAt(scene, body.x, body.y) == nil then
				for tx = math.max(0, math.floor((body.x - 5 - 0.1) / 16)), math.min(scene.w - 1, math.floor((body.x + 5 - 1) / 16)) do
					local k = P.cell(scene, tx, ty)
					if k == "#" or k == "=" then
						okSpot = true
					end
				end
			end
			if okSpot then
				local gap = require(lune.data["ui.generated"]).guild.rule.chairDoor or 28
				for _, doors in { scene.portals or {}, scene.warps or {} } do
					for _, d in doors do
						if math.abs(d.y - body.y) <= 8 and math.abs(d.x - gx) < gap then
							okSpot = false
						end
					end
				end
			end
			state.chairs:preview(hold.id, gx, body.y, state.dir, okSpot, state.now)
		else
			state.chairs:preview(nil)
		end
	end
	require(script.Parent.lightView).update(dt, state.sprite, state.who, state.dir, state.skill ~= nil, state.mobs, state.others, state.busy) -- 빛 효과(S890): 모두 그린 뒤 · 꺼 두었으면 바로 돌아온다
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
			a.veil = ViewOpts.veil() -- (설정의 「다른 사람의 캐릭터」 — 2026-12-29 S885)
			local tt = ViewOpts.tagTitle and o.title ~= nil and o.title ~= false -- (그 사람이 단 칭호 · 길드 이름 — 게이지를 그 줄들 밑으로 · 설정에서 끈 줄은 없다 2026-11-25)
			local gg = ViewOpts.tagGuild and o.guild ~= nil and o.guild ~= false
			a.g.titled = tt or gg
			a.g.tagLines = (if tt then 1 else 0) + (if gg then 1 else 0)
			a.seated = o.seatX ~= nil -- (의자에 앉은 사람의 직업 게이지도 그리지 않는다 — 2026-12-22 S839)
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
	cast.summonVeil = ViewOpts.summonVeil() -- (설정의 「소환수」 — 2026-12-29 S888)
	cast:update(dt)
	cast:draw()
	-- 캐시 무기의 피어오르는 점(2026-10-23): 내 영웅 · 다른 사람들의 그림(그린 뒤)
	if state.wfx then
		local list = { state.sprite }
		if ViewOpts.veil() >= 1 then -- (흐리게 보는 사람의 무기에서는 점이 피어오르지 않는다)
			for _, o in state.others.list do
				table.insert(list, o.sprite)
			end
		end
		state.wfx:step(list, dt)
	end
	-- 이름표(발밑): 모두 제 주인의 발밑 그 자리에 둔다 — 옮기지 않는다(사용자 2026-10-07: 내 이름이 주민 이름 아래로 밀려 내려가던 것).
	--  겹치면 앞선 것만 보인다: 내 것 → 다른 사람들 → 주민 · 문 → 다친 졸개
	local tags = { { x = Overlay.x(state.seatX or glideX) - math.floor(state.tag.Width / 2), y = Overlay.y(body.y) + Others.TAG_DOWN, w = state.tag.Width, frame = state.tag.Frame, move = true } }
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
	if state.pend and state.clock > state.pend.till then
		clearPend() -- (리븐 암살 연계 2타를 기다리던 1초가 지났다 — 위 setPend)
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
	--  무니의 두 모드(2026-12-21 S832 — 디스코드 제보 「가호 모드 … 쿨타임 타이머(30초 쿨타임)가 정상 작동하지 않고 다시 재사용이 가능한 아이콘으로 표기」):
	--   넣어 둔 것은 검 모드의 스킬 번호라, 가호 모드에서 실제로 나가는 스킬(치유의 샘 · 만월의 기도 …)의 다시 쓰기를 보지 않아 칸이 늘 비어 보였다 →
	--   지금 모드에서 나가는 스킬의 것을 본다(sim/sequence.luau Seq.cool — 위 「시퀀스를 쓰는 중」의 Seq.useNow와 같다) · 이 모드가 건너뛰는 칸은 세지 않는다
	local seqHero = kitHero()
	local seqGrace = KitSim.grace(seqHero)
	for k, list in (state.me and state.me.seqs and state.me.seqs.skill) or {} do
		local remain, id = state.Seq.cool(seqHero, list, seqGrace, function(tag)
			return (state.cds[tag] or 0) - state.clock
		end)
		local def = id and (Buffs.data[id] or COMBAT.placed[id])
		local total = math.max(def and def.cd or 0, remain)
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
	require(script.Parent.windView).update(dt, state.body) -- 바람(2026-12-09 S698)
	require(script.Parent.raceView).update(dt) -- 루돌프 레이싱(2026-12-09 S686 혼자 달리기): 달리는 판(셈 · 그림 · 화면 틀)
	require(script.Parent.folkView).update(dt) -- 민속놀이의 판(2026-12-23 S846 「설날 대축제」)
	-- 주민의 혼잣말(2026-10-14 — 머리 위 말풍선은 이것만): 가까이(IDLE.near) 있는 주민이 IDLE.gap초마다 한 줄. 한 번에 한 명 · 대화창이 떠 있으면 쉰다
	--  장면(퀘스트 연출)이 도는 동안도 쉰다(2026-10-29 제보 — 장의 제목 「제3장 · … / 제4편 · …」 띠 위에 주민의 말풍선이 먼저 보였다)
	if state.view and not Talk.npc and not Talk.saying() and not CineView.active() then
		state.idleT = state.idleT or setmetatable({}, { __mode = "k" })
		local I = Format.IDLE
		for _, npc in state.view.npcs do
			local d = npc.def
			local said = Quests.saidOf(state.quests or {}, d.id) or d.idle or d.lines -- (숲을 떠난 아르테를 잊은 사람들 — 2026-12-26 S864)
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
		return { kind = "main", title = goods.name, tag = ("x%d"):format(Bag.countUse(state.bag, what)), lines = { goods.text or "" } }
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
		--  무니의 두 모드(2026-12-21 S832 — 디스코드 제보 「표기되는 텍스트는 검 모드의 수정가시와 월광대참이지만 보이는 이미지는 가호모드의 치유의 샘과 만월의 기도」):
		--   스킬 시퀀스의 이름은 칸의 그림과 같은 얼굴의 것(Seq.shown — Quick.seqFirst와 같다). 그 전: 넣어 둔 번호(검 모드)의 이름
		local names = {}
		local kh = kitHero()
		local grace = KitSim.grace(kh)
		for _, stored in (state.me and state.me.seqs and state.me.seqs[seqKind][seqK]) or {} do
			local g = Items.goods(stored)
			local id = if seqKind == "skill" and not g then state.Seq.shown(kh, state.Seq.base(stored), grace) else stored
			local info = skillInfo[id] or skillInfo[stored]
			table.insert(names, if g then g.name elseif info then info.name else stored)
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
state.standing = { mooni = { "mn_crystal", "mn_plant_g" }, reaper = { "rp_gate" } } -- 땅에 세우는 것(버프 줄에 남은 초 — 2026-12-29 S884)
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
	-- 무니의 수정 수호령(2026-12-23 S849): 나와 있는 동안 그 스킬 그림 · 남은 초 · 오른쪽 클릭(폰은 「해제하기」)으로 거둔다
	if state.who == "mooni" and state.cast and state.actor then
		local left = state.cast:summonLeft(state.actor, "mn_guard")
		if left > 0 then
			table.insert(list, { pic = Quick.skillPic("mn_guard"), text = buffTime(left, false), hot = left < 5, tip = { kind = "sub", title = nameOf("mn_guard"), tag = "", lines = { effectOf("mn_guard"), leftText(left) } }, off = function()
				state.cast:endSummon(state.actor, "mn_guard")
				Net.FireServer("BuffOff", "mn_guard")
			end })
		end
	end
	-- 달 수정(60초) · 치유의 샘(20초) · 저승문(10초): 서 있는 동안 그 스킬 그림 · 남은 초(2026-12-29 S884 사용자 "무니 버프 지금 아이콘 안뜨는건 뭐야"
	--  — 리퍼의 소환수 · 무니의 수호령은 뜨는데 땅에 세우는 이 셋만 칸이 없었다). 거두는 길은 없다(off 없음)
	if state.cast and state.actor and state.standing[state.who] then
		for _, id in state.standing[state.who] do
			local left = state.cast:summonLeft(state.actor, id)
			if left > 0 then
				table.insert(list, { pic = Quick.skillPic(id), text = buffTime(left, false), hot = left < 5, tip = { kind = "sub", title = nameOf(id), tag = "", lines = { effectOf(id), leftText(left) } } })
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
	--  그림(2026-12-28 S882 사용자 "버프아이콘 지금 룬 해제 버프아이콘이랑 경험치아이콘이랑 다똑같아 / 경쿠랑,드쿠 그림다시그리고 그림기반으로 버프에 들어가야하는거야 / 기본은 지키자"):
	--   경험치 쿠폰 · 룬의 힘이 같은 노란 별(buff_exp), 약해짐 · 룬의 저주가 같은 해골이었다 → 쿠폰 둘은 가방의 쿠폰 그림 그대로(새로 그림 — 초록 표의 별 · 붉은 표의 보물 상자),
	--   룬의 힘 = 금빛 날개의 수정(buff_runepower) · 룬의 저주 = 갈라진 검은 수정(buff_runecurse). 한 줄에 같은 그림이 둘 뜨지 않는다(시험 343)
	local expLeft = (state.expLeft or 0) - (state.now - (state.expAt or state.now))
	if expLeft > 0 and BUFFTIP.exp then
		table.insert(list, { pic = "bm_exp", text = buffTime(expLeft), tip = { kind = "none", title = BUFFTIP.exp.title, tag = "", lines = { BUFFTIP.exp.text, leftText(expLeft), BUFFTIP.exp.hint } } })
	end
	-- 룬의 힘(2026-11-07 — runeView.luau): 해방한 뒤 경험치 +100% 3분 (가호는 없어졌다 — 2026-11-16: 룬이 사람마다 자기 룬이라 남의 룬의 저주가 없다)
	do
		local RV = require(script.Parent.runeView)
		local RW = require(lune.data["rune.generated"]).rune
		local power = RV.buffLeft()
		if power > 0 then
			table.insert(list, { pic = "buff_runepower", text = buffTime(power), tip = { kind = "main", title = RW.words.buffTitle, tag = "", lines = { Format.fill(RW.words.buffTip, { p = math.floor(RW.buff.xp * 100 + 0.5) }), leftText(power) } } })
		end
		-- 다음 룬(2026-12-26 S865 — 사용자 "사냥터 룬 언제뜨는지좀 알수있개해줘"): 사냥 맵에 있는 동안 늘 — 칸 아래 = 남은 사냥 시간 · 나와 있으면 「나옴」(금빛). 시계는 사냥하는 동안만 간다
		local clock = RV.clock()
		if clock then
			local RT = RW.words
			local due = clock.need <= 0 -- (균열의 방에서 때가 됐다: 룬은 사냥 맵에만 놓인다)
			table.insert(list, { pic = "buff_rune", text = if clock.out then RT.nextOut elseif due then RT.nextReady else buffTime(clock.need), hot = clock.out or due, tip = { kind = "main", title = RT.nextTitle, tag = RT.nextTag,
				lines = if clock.out then { RT.nextOutLine } elseif due then { RT.nextReadyLine } else { leftText(clock.need), if clock.run then RT.nextLine else RT.nextStop } } })
		end
		-- 룬의 저주(2026-11-10 — 내게 붙어 다닌다: 맵을 옮겨도 · 다시 접속해도 남는다 · 내 룬을 해방하면 풀린다): 해골 그림 · 단계 · 빨갛게
		local cs = RV.curse()
		if cs > 0 and RW.words.curseTitle then
			local pct = math.floor((RW.curse.cut[cs] or 0) * 100 + 0.5)
			table.insert(list, { pic = "buff_runecurse", text = tostring(cs), hot = true, tip = { kind = "none", title = Format.fill(RW.words.curseTitle, { n = cs }), tag = "", lines = { Format.fill(RW.words.curseTip, { p = pct }), RW.words.curseCarry } } })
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
	-- 내 상태(Net "Self" · "Hp" · "Kit") → client/lune/selfLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.selfLink).bind(Net, {
		applyKit = applyKit, applyKitLook = applyKitLook, noticeUnread = noticeUnread, phoneMark = phoneMark, skillsLocked = skillsLocked, state = state,
		syncKit = syncKit,
	})
	Net.OnClient("Snap", function(key, list)
		if key == state.sceneKey and state.mobs then
			state.mobs:apply(list, state.now)
		end
	end)
	-- 방의 전투 소식(맞힌 것 · 달 수정 · 재점화 · 탄 채 대쉬 · 회피) → client/lune/hitLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.hitLink).bind(Net, {
		BUFFTIP = BUFFTIP, LINES = LINES, RULES = RULES, crystalAdd = crystalAdd, crystalGone = crystalGone, myId = myId, state = state,
	})
	-- 보스의 기믹(Net "Gim") → client/lune/bossGim.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.bossGim).bind(Net, {
		state = state,
	})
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
				Music.sfx("act_warp")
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
			pcall(function()
				require(script.Parent.leaveAsk).clear() -- (「캐릭터 선택」의 상자도 — 2026-12-31 S922)
			end)
			pcall(closeMenus) -- (펼쳐 둔 「전체 메뉴」도 — 2026-12-31 S922: 「마을로 돌아가기」 상자를 덮었다)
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
		if not capped and e.xp > 0 and state.fx and state.body then -- (첫 장면에 들어서기 전에 온 소식이면 몸이 없다 — 머리 위 글만 건너뛴다: 게시된 게임의 오류 보고 「attempt to index nil with 'x'」 · 2026-12-21 S832)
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
	state.onRoom("DropGone", function(id, taker, amount, paid, byPet)
		local d = state.fx and state.fx:removeDrop(id)
		-- paid = 함께 받은 사람들(보상의 방의 달가루 · 달돈 덩이는 누가 주워도 받을 사람 모두에게 — 2026-10-28): 나도 받았으면 내가 주운 것처럼 알린다
		if d and taker ~= myId and typeof(paid) == "table" and table.find(paid, myId) then
			taker = myId
		end
		if d and taker == state.myId then
			Music.sfx(if byPet then "act_pet_pick" elseif d.kind == "gear" or d.kind == "quest" or d.kind == "goods" or d.kind == "ride" then "pick" else "coin") -- 내가 주웠다(펫이 물어 온 것은 펫의 소리 — 2026-12-28 S879)
		end
		if d and taker == myId then
			if d.kind == "gear" then
				state.fx:float(ItemCell.label(d.item), d.x, d.y - 18, ItemCell.color(d.item), 1.6)
				GainLog.item(ItemCell.label(d.item), ItemCell.color(d.item))
			elseif d.kind == "quest" or d.kind == "goods" then
				state.fx:float("+" .. tostring(if typeof(amount) == "number" and amount > 1 then amount else 1) .. " " .. tostring(d.name), d.x, d.y - 18, if d.kind == "quest" then Effects.GOLD else Effects.MINT, 1.2) -- 퀘스트의 물건은 노랑 · 재료와 물약은 민트(보상의 방의 덩이는 그 수 — 2026-10-28)
				GainLog.item(tostring(d.name), if d.kind == "quest" then Ui.COLOR.gold else nil)
			elseif d.kind == "ride" then -- 보스의 탈것(S910): 큰 알림은 CashGot · RideDrop
				state.fx:float("+ " .. tostring(d.name), d.x, d.y - 18, Effects.GOLD, 2.4)
				GainLog.item(tostring(d.name), Ui.COLOR.gold)
			elseif d.kind == "dust" then
				state.fx:float("+" .. Format.short(amount) .. " 달가루", d.x, d.y - 18, Effects.MINT)
				GainLog.dust(amount or 0)
			else
				state.fx:float("+" .. Format.short(amount) .. " 달돈", d.x, d.y - 18, Effects.GOLD)
				GainLog.money(amount or 0)
			end
		end
	end)
	-- 같은 맵의 사람들(명단 · 자리 · 소환수 · 버프 · 기술)과 같은 맵의 일(축포 · 눈싸움 · 산타) → client/lune/roomLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.roomLink).bind(Net, {
		state = state,
	})
	-- 길드 · 길드 보스 · 친구 · 귓속말의 화면 이음매 → client/lune/socialLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.socialLink).bind(Net, {
		state = state,
	})
	-- 1대1 교환(신청을 묻는 상자 · 두 사람의 창 — 2026-12-24 S853) → client/lune/tradeLink.luau
	require(script.Parent.tradeLink).bind(Net, {
		state = state,
	})
	-- 파티(내 파티 · 초대 · 이 서버의 사람들 · 파티 찾기의 내 방) → client/lune/partyLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.partyLink).bind(Net, {
		state = state,
	})
	-- 퀘스트의 상태(Net "Quests") → client/lune/questLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.questLink).bind(Net, {
		cineSeen = cineSeen, jobCall = jobCall, queueCine = queueCine, skillsLocked = skillsLocked, state = state,
	})
	-- 가방 · 새로 들어온 더 좋은 장비의 점 · 물건을 다룬 결과(ItemDone) → client/lune/bagLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.bagLink).bind(Net, {
		cashInvoke = cashInvoke, phoneMark = phoneMark, state = state,
	})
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
	-- 모든 서버의 알림(공지 · 운영 경고 · 칭호 · 만렙 · 보스 출현 · 최초 격파 · 경매 판매) → client/lune/noticeLink.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.noticeLink).bind(Net, {
		phoneMark = phoneMark, state = state,
	})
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
	Music.fetch(MUSIC.title) -- 처음 화면의 곡을 무엇보다 먼저 받는다(2026-12-29 S906 사용자 "게임 시작하면 왜 바로 로그인창 브금 안나오냐")
	Stage.init()
	pcall(Preload.ui) -- 글씨 · UI 판 · 보스 체력바 · 월드맵 · 상점 배경 · 컷신의 그림을 시작할 때 받아 늘 쥔다(창을 처음 열 때 비어 보이지 않게 — 2026-12-05)
	Overlay.init()
	Input.init()
	-- 퀵슬롯 · 스마트폰 단추에 놓인 소비 아이템의 숫자 = 가방에 든 그 아이템의 수
	Hud.countOf = function(id: string): number
		return Bag.countUse(state.bag, id) -- (같은 효과의 교환 불가 쌍둥이까지 — 2026-12-20 S809)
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

	-- 처음 화면에 쓰는 그림(제목 · 다섯 영웅의 실루엣 · 화면 부품 · 글자판)만 먼저 불러온다 — 나머지는 로딩 화면이 뜬 채로 불러온다
	--  (2026-12-29 S906: 전에는 캐릭터 · 몬스터 · 펫의 그림판(chars_ — 이제 314장 · 23MB)과 상점 배경까지 다 기다린 뒤에야 처음 화면도 브금도 나왔다. 그것들은 로딩 화면이 받는다)
	Hud.root.Visible = false
	local first, asked = nil, false
	task.spawn(function() -- 서버에는 그림을 받는 동안 물어 둔다(소리 크기 · 캐릭터 목록)
		first = Net.Invoke("Ready")
		asked = true
	end)
	preload({ "title_", "ui_kit", "font_" }, nil, Title.firstPages())
	while not asked do
		task.wait()
	end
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
		Music.play(MUSIC.title, true) -- (바로 제 크기로)
		-- 로딩 화면 → START → 캐릭터 고르기. 캐릭터로 들어가면 서버가 준 내 상태와 방을 받아 이어 간다(그동안 늘 보이는 화면은 숨긴다)
		first = Title.run(first.select, {
			invoke = function(action: string, a: any, b: any, c: any) -- c = 만들 때 「달빛 버닝 캐릭터로」(2026-11-27)
				return Net.Invoke("Chars", action, a, b, c)
			end,
			preload = function(notify)
				Music.fetched(MUSIC.title, 4) -- (곡이 그림 천여 장과 같은 줄에 서지 않게 먼저 — 길어도 4초)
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
		state.quests = Quests.bind(got.quests or {}, got.self.class) -- (누구의 퀘스트인지 — 직업마다 다른 줄: sim/quests.luau Q.bind)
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
		state.mainKnown, state.mainWait = nil, nil -- (다음 메인 퀘스트를 알린 것도 그 캐릭터의 것 — 2026-12-27 S868)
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
				friend = state.friendWait(), guild = state.guildWait(),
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
					state.askSelect()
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
					state.askSelect()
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
	-- 주민과 말하기(state.questTalk · sailTalk · coachTalk · eventTalk · openNpc) → client/lune/npcTalk.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.npcTalk).bind({
		openService = openService, state = state,
	})
	-- 창들이 쓰는 게임의 것(Windows.init의 ctx) → client/lune/windowsCtx.luau(2026-12-14 S748 — 큰 파일을 기능별로)
	require(script.Parent.windowsCtx).bind({
		drawKeyHints = drawKeyHints, openService = openService, phoneMark = phoneMark, state = state,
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
	Windows.register("seolday", require(script.Parent.ui.seolWindow)) -- 설 연휴의 선물(이벤트 창의 배너로 연다 — 2026-12-23 S846 · 2월 6일 ~ 9일)
	Windows.register("race", require(script.Parent.ui.raceWindow)) -- 루돌프 레이싱(이벤트 창의 배너로 연다 — 2026-12-08 S680 · 12월 8일 ~ 1월 27일)
	Windows.register("chick", require(script.Parent.ui.chickWindow)) -- 병아리 지원(이벤트 창의 배너로 연다 — 2026-12-05 · 병아리 지원을 받는 계정에게만 배너가 있다)
	Windows.register("invite", require(script.Parent.ui.inviteWindow)) -- 달빛 동행(친구 초대 — 2026-12-18 S800 · 이벤트 창의 배너로 연다)
	if require(lune.data["yut.generated"]).live then -- (2026-12-07 S671 사용자 「지금은 게임에 넣지마」 — 공방 design/yut.js live = false면 창을 등록하지 않는다 = 메뉴에 없다)
		Windows.register("yut", require(script.Parent.ui.yutWindow)) -- 윷놀이(2026-12-07 S670 — 메뉴 「함께」에서 · 서버 yutGame.luau)
		require(script.Parent.ui.yutWindow).init(Net, { -- (내 판이 시작되면 창이 저절로 열린다 · 판이 바뀌면 YutState)
			open = function(id)
				if state.fighting() then -- (싸우는 중에는 창이 화면을 덮지 않게 알림만 — 2026-12-30 S921)
					Guide.toast(require(lune.data["yut.generated"]).words.began)
				else
					Windows.open(id)
				end
			end,
			toast = function(text: string) -- (창을 닫아 둔 동안 내 차례가 왔다 — 2026-12-31 S927)
				Guide.toast(text)
			end,
		})
	end
	Windows.register("event", require(script.Parent.ui.eventWindow)) -- 이벤트(메뉴 「소식」 — 2026-11-24 · 열린 이벤트마다 배너 하나 → 누르면 그 이벤트의 창)
	Windows.register("notice", require(script.Parent.ui.noticeWindow)) -- 공지(메뉴 → 「공지」 — 2026-11-14: 디스코드 📢공지 채널의 글 그대로)
	Windows.register("coinshop", require(script.Parent.ui.coinWindow)) -- 숯돌의 화로(2026-11-05 — 보스 주화: 심장핵 + 불씨핵 → 화심 주화 → 화심 세트)
	Windows.register("finder", require(script.Parent.ui.finderWindow)) -- 파티 찾기(그 보스의 문 → 보스 창의 [파티 찾기] — 2026-11-05 · 같은 서버 · 로스트아크의 레이드 파티 찾기 꼴)
	Windows.register("cube", require(script.Parent.ui.cubeWindow)) -- 윤슬 조각의 큐브 창(2026-11-10 — 메이플 큐브처럼 BEFORE · AFTER를 고른다 · 장비 상세의 「옵션 재설정」)
	Windows.register("gemfuse", require(script.Parent.ui.gemFuseWindow))
	Windows.register("gemroll", require(script.Parent.ui.gemRollWindow)) -- 「룬 옵션 변경」(룬 세공사 — 2026-12-21 S822) -- 룬 합성 창(2026-12-21 S820 — 재료 칸 셋에 같은 레벨의 룬 셋 · 일괄 합성 · 가방의 룬 상세 「합성」에서)
	Windows.register("odds", require(script.Parent.ui.oddsWindow)) -- 확률 창(2026-11-07 — 「확률 보기」: 윤슬 조각 · 펫 상자 · 탈것 상자 · 로블록스 확률형 아이템 규정)
	Windows.register("schedule", require(script.Parent.ui.scheduleWindow)) -- 스케줄러(메뉴 → 「스케줄러」 — 2026-11-03 · 메이플 스케줄러처럼 일일 · 주간 할 일)
	Windows.register("cash", CashWindow) -- 달빛 상점의 판(창으로는 이름 바꾸기 칸 · 염색만 — 가방에서 주문서 · 염색약을 쓰면. 상점은 들어가는 공간: cashShop.luau)
	CashWindow.ctx = Windows.context() -- (염색 창의 제목이 내 직업을 본다 — 살라맨더는 「머리 색」)
	-- 가방의 캐시 탭(2026-10-21): 펫 꺼내기 · 넣기 · 탈것 타기 · 내리기 · 지금 꺼낸 것 · 상품의 이름(창 ctx에 더한다)
	do
		local wctx = Windows.context()
		wctx.togglePet = state.togglePet
		wctx.petOne = state.petOne
		wctx.sendPotion = state.sendPotion -- (쿠폰 — 2026-12-28 S882)
		wctx.cosOut = state.cosOut -- 상자 결과물 꺼내 팔기(2026-11-11)
		wctx.dupfixUse = state.dupfixUse
		wctx.toggleRide = state.toggleRide
		wctx.toggleWskin = state.toggleWskin -- 캐시 무기(2026-10-23)
		wctx.toggleHorn = state.toggleHorn -- 뿔 염색(2026-12-30 S914)
		wctx.myHorn = function()
			return state.myHorn
		end
		wctx.toggleDskin = state.toggleDskin -- 데미지 스킨(2026-10-29)
		wctx.toggleBubble = state.toggleBubble -- 말풍선 꾸밈(2026-11-07)
		wctx.myBubble = function()
			return state.myBubble
		end
		wctx.toggleNtag = state.toggleNtag -- 이름표 테두리(2026-11-10)
		wctx.toggleChair = state.toggleChair -- 의자(2026-12-18 S799): 앉기 · 일어나기 · 만화 액자의 대사
		wctx.myChair = state.myChair
		wctx.chairKick = state.chairKick
		-- 그 사람이 내 의자에 같이 앉아 있는가(「캐릭터 정보」 창의 「내려 주기」)
		wctx.onMyChair = function(id: any): boolean
			local a = state.chairs and state.chairs.seatOf[id]
			return a ~= nil and a.owner == state.myId and id ~= state.myId and state.chairs.gone == nil
		end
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
			-- (2026-12-31 S922: Windows.all()은 여는 키가 있는 창만 준다 — 출석 · 이벤트 · 공지 · 설정 창이 상점 위에 남아 카드를 덮었다)
			for _ = 1, 12 do
				if not Windows.closeTop() then
					break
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
		elseif id == "moonmarket" and not require(lune.sim.moonMarket).DATA.on then
			return -- (아직 열지 않았다 — 창도 등록하지 않았다)
		elseif id == "moonmarket" and not Windows.isOpen("moonmarket") and not Town.is(state.sceneKey) then
			notice(require(lune.sim.moonMarket).WHY.town) -- 달돈 마켓도 마을에서만(2026-12-23 S847)
		else
			Windows.toggle(id)
		end
	end
	Windows.register("tome", TomeWindow) -- 모험의 서(메뉴 → 「모험의 서」 — 2026-10-16)
	Windows.register("rift", RiftWindow) -- 수정 틈 토벌(토벌대장 앞에서 ↑ — 2026-10-16)
	Windows.register("dungeon", require(script.Parent.ui.dungeonWindow)) -- 던전(그 문 앞에서 ↑ — 2026-10-21 · 수정 거울숲)
	Windows.register("weekly", require(script.Parent.ui.weeklyWindow)) -- 주간 보스(그 보스의 문 앞에서 ↑ — 2026-10-24)
	Windows.register("auction", AuctionWindow) -- 경매장(메뉴 · Y — 메이플 옥션 방식. 은달 항구의 경매사 앞에서 ↑로도)
	if require(lune.sim.moonMarket).DATA.on then -- (닫혀 있으면 등록하지 않는다: 메뉴의 칸 · 폰의 메뉴 · 키 설정의 목록은 등록된 창만 보인다 — 2026-12-23)
		Windows.register("moonmarket", require(script.Parent.ui.moonMarketWindow))
	end -- 달돈 마켓(메뉴 「거래」 · 경매장 창의 단추 — 루나 ↔ 달돈: 2026-12-23 S847)
	Windows.register("bag", BagWindow)
	Windows.register("equip", EquipWindow)
	Windows.register("shop", ShopWindow)
	Windows.register("forge", ForgeWindow)
	Windows.register("party", PartyWindow)
	Windows.register("friend", require(script.Parent.ui.friendWindow)) -- 친구 · 귓속말(메뉴 「함께」 — 2026-11-27)
	Windows.register("gmark", require(script.Parent.ui.markWindow)) -- 길드 마크(2026-12-30 S908 — 길드 창의 「마크」)
	Windows.register("decor", require(script.Parent.ui.decorWindow)) -- 하우스 꾸미기(2026-12-22 S842 — 길드 하우스 안에서 길드 창의 「하우스 꾸미기」)
	Windows.register("guild", require(script.Parent.ui.guildWindow)) -- 길드(L · Lv.30부터 — 2026-11-24 · 다솜 앞에서 ↑로 열면 만들기 · 길드 하우스)
	Windows.register("quest", QuestWindow)
	Windows.register("hall", HallWindow)
	Windows.register("admin", AdminWindow) -- 관리(메뉴 → 관리 — 관리자에게만 보인다)
	Windows.register("map", MapWindow) -- 월드맵(M): 그 지역의 맵들 · 내가 있는 곳 · 퀘스트를 받고 돌려줄 곳 · 내 레벨에 맞는 사냥터
	Windows.register("trade", require(script.Parent.ui.tradeWindow)) -- 1대1 교환(2026-12-24 S853 — 「캐릭터 정보」의 「교환 신청」을 상대가 수락하면 두 사람에게 뜬다)
	require(script.Parent.ui.inspectWindow).trade = require(script.Parent.tradeLink).open -- (그 단추를 보일까)
	Windows.register("inspect", require(script.Parent.ui.inspectWindow)) -- 다른 사람의 「캐릭터 정보」(2026-12-14 S755 — 같은 맵의 사람을 누르면: 장비 · 전투력 · 능력치 표)
	-- 같은 맵의 다른 사람의 몸 · 이름표를 한 번 누르면(PC 클릭 · 폰 톡) 그 사람의 「캐릭터 정보」 창(inspectTap.luau — 장면의 암전 · 큰 그림 동안은 받지 않는다)
	require(script.Parent.inspectTap).init({
		others = function()
			return state.others
		end,
		blocked = function()
			-- 싸우는 중의 손가락은 넘긴다(2026-12-27 S868): 공격 단추를 빗나간 손가락이 곁의 파티원을 눌러, 그 사람의 창이 단추들을 덮었다. 마우스는 전처럼
			return CineView.hideTags() or (Stage.touchLike() and state.fighting())
		end,
		open = function(id)
			Windows.open("inspect", id)
		end,
	})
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
	-- 채팅 창의 크기 · 최소화 · 퀘스트 알리미의 크기가 바뀌었다: 저장한다(2026-12-27 S868 — 이어서 누르는 것을 모아 1초 뒤 한 번)
	do
		local waiting = false
		local function saveMode()
			if waiting then
				return
			end
			waiting = true
			task.delay(1, function()
				waiting = false
				Net.FireServer("Sound", ViewOpts.into(Music.export()))
			end)
		end
		Chat.onMode = saveMode
		QuestHud.onSize = saveMode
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
	DpsMeter.onCd = function() -- 「다시 쓰기 초기화」(2026-12-23 S849): 화면의 다시 쓰기를 비우고 서버도 비운다(서버는 연무장에서만 받는다)
		if state.clock - (state.dojoCdAt or -9) < 0.6 then
			return -- (서버의 빈도 제한보다 드물게 — 화면만 비지 않게)
		end
		state.dojoCdAt = state.clock
		table.clear(state.cds)
		Net.FireServer("DojoCd")
	end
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
	require(script.Parent.folkView).init({ -- 민속놀이(제기차기 · 연날리기 · 투호 — 2026-12-23 S846 「설날 대축제」)
		invoke = function(action: string, a: any)
			local ok, res = pcall(Net.Invoke, "Folk", action, a)
			if ok and res and res.view then
				state.fk = res.view
			end
			if ok and res and action == "end" and Windows.isOpen("winter") then
				if state.me then
					Windows.refresh(state.me) -- (「놀이」 탭의 「오늘 n/2판」 · 내 최고 · 전체 순위)
				end
				state.winterFetch() -- (「여정」 · 「패스」의 수도 바뀌었다 — 창은 놀이 판 뒤에 열려 있다: 2026-12-31 S922)
			end
			return if ok then res else nil
		end,
		hero = function()
			return { who = state.who, look = state.lookOf(state.me and state.me.look) }
		end,
		keys = function()
			return { side = { Input.BIND.left, Input.BIND.right }, mid = { Input.BIND.jump, Input.BIND.up } }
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
			Hud.setLocked(skillsLocked(true))
		end,
	})
	VoyageView.init(Hud.root)
	-- 버프 줄의 왼쪽을 막는 것(그 앞에서 아랫줄로 넘어간다)과, 두 줄이 되면 내려가는 판들(2026-12-29 S884)
	Hud.blocks = {
		function()
			return Touch.chatRect() -- 폰의 「채팅」 단추
		end,
		function()
			if BossView.layoutTouch then
				return nil -- (폰에서는 체력 줄이 버프 줄의 아래로 비킨다 — BossView.replace: 버프가 줄을 바꾸지 않는다 · 2027-01-02 S945)
			end
			local x, y, w, h = BossView.homeRect() -- 보스 체력 줄(보스가 없을 때도 비워 둔다 — 싸움이 시작될 때 칸이 자리를 바꾸지 않게) · 틀의 장식이 양옆으로 50점쯤 나온다
			if x and w then
				return x - BossView.PAD, y, w + BossView.PAD * 2, h
			end
			return nil
		end,
		function()
			if Hud.sideRoot then
				return Stage.rect(Hud.sideRoot) -- 왼손 배치: 아이콘 줄이 버프 줄의 왼쪽에 가로로 놓인다
			end
			return nil
		end,
	}
	Hud.onDrop = function()
		QuestHud.place()
		BossView.replace()
		RiftView.place()
		pcall(VoyageView.place)
	end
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
	-- 사냥기 · 보스기가 따로 없는 직업의 평타(궁수 「마법 화살」 — 2026-12-23 S845: 1차부터 직업 묶음이 도는 공격 스킬)인가 — 그렇다면 그 이름. 조작 안내 · 튜토리얼에서 「첫 사냥기」 자리에 선다
	local function basicName(what: any): string?
		local c = typeof(what) == "string" and COMBAT.cast[what]
		if c and c.job == 1 and c.type == "attack" and CLASSES.classes[c.who] then
			for _, sdef in CLASSES.classes[c.who].skills do
				if sdef.id == what then
					return sdef.name
				end
			end
		end
		return nil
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
					elseif kind == "mob" and basicName(what) then
						return keyName("slot:" .. i), basicName(what)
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
				elseif want ~= "potion" and ((COMBAT.skills[what] and COMBAT.skills[what].type == "mob") or basicName(what)) then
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
				if not Tutorial.isDream(state.sceneKey) and not CineView.active() and not state.dead and not state.attendLater and not Windows.anyOpen() and not state.paused and not CashShop.isOpen() and not state.fighting() then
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
				local sub = Format.fill(WW.bannerSub, { from = Format.fill(WW.date, { m = PD.from[2], d = PD.from[3] }), to = Format.fill(WW.date, { m = PD.to[2], d = PD.to[3] }), pass = PD.name, ["until"] = Format.fill(WW.date, { m = WD.to[2], d = WD.to[3] }) })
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
				local GearPick = require(script.Parent.ui.gearPick)
				if GearPick.active() then
					GearPick.stop() -- 윤슬 조각을 들고 있었다(2026-12-16 S786): Esc는 그것만 그만둔다(창은 닫지 않는다)
					return
				end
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
			task.delay(0.6, function() -- 떠나는 소리(2026-12-28 S879): 갑판의 장면이 선 뒤 — 배 = 뱃고동 · 비행선 = 프로펠러
				local key = tostring(state.sceneKey)
				if string.sub(key, 1, 5) == "ship_" then
					Music.sfx("w_ship_horn")
				elseif string.sub(key, 1, 4) == "air_" then
					Music.sfx("w_airship")
				end
			end)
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
		-- 그 사람의 룬(2026-12-16 S792 — 서버 World.gemPay: 줍지 않은 제 룬이 방이 닫힐 때 · 먼저 떠날 때 가방으로) · 가방이 가득 차 받지 못했다
		if p and typeof(p.gem) == "table" then
			local Gem = require(lune.sim.gem)
			GainLog.item(Gem.name(p.gem))
			Guide.banner(Gem.gotText(p.gem), "", 4)
		end
		-- 장비 칸이 가득 차 창고(at "store") · 경매장 「완료」 탭("hold")에 넣어 둔 것(2026-12-31 S922 — 서버 World.stash)
		if p and typeof(p.kept) == "table" then
			local ku = if p.kept.item then require(lune.sim.items).unique(p.kept.item) else nil
			local name = if ku then ku.name elseif typeof(p.kept.gem) == "table" then require(lune.sim.gem).name(p.kept.gem) else ""
			Guide.banner(if p.kept.at == "store" then WW.boxStore else WW.boxHold, name, 6)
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
		elseif p and typeof(gift) == "table" and typeof(gift.boxes) == "table" and #gift.boxes > 0 then
			-- 뽑기 상자를 여러 개 한 번에(2026-12-14 S753 — 수를 적어 산 것 · 가방의 「여러 개 열기」): 같은 떨어짐 · 떨림 · 번쩍(하나라도 유니크면 금빛) → 나온 것을 칸으로 모아(ui/gachaView.luau GachaView.specMany)
			--  연출을 못 띄우면 위 가운데 알림 「「상자」 n개를 열었다」
			local GachaView = require(script.Parent.ui.gachaView)
			local spec = GachaView.specMany(key, gift.boxes)
			local shown = false
			if spec then
				local ok, err = pcall(GachaView.open, spec)
				shown = ok
				if not ok then
					warn("[lune] 뽑기 연출(여러 개)을 띄우지 못했다: " .. tostring(err))
					GachaView.close()
				end
			end
			if not shown then
				Guide.banner(p.name, Format.fill(GachaView.WORDS.manyName or "", { box = p.name, n = #gift.boxes }), 5)
			end
		elseif p and typeof(gift) == "table" and gift.box ~= nil then
			-- 뽑기 상자(2026-11-07 → 2026-11-10 연출): 사자마자 화면 가득 뽑기 연출(ui/gachaView.luau — 상자가 떨어져 떨리다 번쩍 · 나온 것 · 드문 것이면 금빛) →
			--  닫으면 달빛 상점의 미리보기에 나온 펫 · 탈것을. 연출을 못 띄우면 예전처럼 위 가운데 알림(「「윤슬 여우」이(가) 나왔다!」 · 가진 것뿐이면 윤슬 조각)
			local GachaView = require(script.Parent.ui.gachaView)
			local spec = GachaView.specOf(key, gift.box, gift.n) -- (n = 가진 것이 나와 하나 더 받은 뒤의 가진 수 — 2026-11-10)
			local shown = false
			if spec then
				spec.who = state.myName -- (이름표 테두리는 내 이름으로 보인다 — 2026-11-10)
				if spec.kind == "wskin" or spec.kind == "horn" then -- 무기 스킨 · 염색: 내 캐릭터가 그것을 걸친 모습으로 보인다(2026-12-30 S914)
					local look = state.lookOf(state.me and state.me.look)
					look[if spec.kind == "wskin" then "skin" else "horn"] = spec.got
					spec.hero, spec.look = state.bodyWho(state.sceneKey), look
				end
				local gotId = spec.got
				spec.onClose = function()
					if gotId and (spec.kind == "pet" or spec.kind == "mount" or spec.kind == "wskin" or spec.kind == "horn") and CashShop.isOpen() then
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
			if typeof(gift.qty) == "number" and gift.qty > 1 then
				nm = Format.fill(W.qtyName or "{name} x{n}", { name = nm, n = gift.qty }) -- (수를 적은 선물 — 2026-12-14 S753)
			end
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
			-- 선물(2026-10-31 — 달빛 상점의 「선물하기」): 보낸 사람 = 「선물을 보냈다」 · 받은 사람 = 「선물이 왔다 — 누가 보낸 무엇」(n개면 「이름 xn」 — 2026-12-14 S753)
			local W = CashWindow.WORDS
			local nm = if typeof(gift.qty) == "number" and gift.qty > 1 then CashWindow.qtyName(key, gift.qty) else p.name
			if typeof(gift.to) == "string" then
				Guide.banner(W.giftSentHead, Format.fill(W.giftSent, { name = nm, to = gift.to }), 4)
			else
				Guide.banner(W.giftGotHead, Format.fill(W.giftGot, { name = nm, from = gift.from }), 5)
			end
		elseif p and (p.free == "max" or p.free == "max2" or p.free == "max3") then
			local W = CashWindow.WORDS
			local head = if p.free == "max2" then W.giftMax2 elseif p.free == "max3" then W.giftMax3 else W.giftMax
			Guide.banner(head or CashWindow.TITLE, Format.fill(W.gotOwn, { name = p.name }), 4) -- 레벨 순위 1 · 2 · 3위 선물(백금 · 실버 · 동색 사슴 — 2026-10-26)
		elseif p and typeof(p.free) == "string" and string.sub(p.free, 1, 6) == "top200" then
			-- Lv.200 순위 보상(그리폰 · 만월 왕좌 · 1 ~ 10등의 펫 — 2026-12-24 S854: 전에는 받아도 아무 글이 뜨지 않았다)
			local W = CashWindow.WORDS
			Guide.banner(W.giftTop or CashWindow.TITLE, Format.fill(W.gotOwn, { name = p.name }), 5)
		elseif p and typeof(p.free) == "string" and string.sub(p.free, 1, 5) == "boss_" then
			-- 보스의 탈것(2026-12-30 S910): 「탈것 획득」 — 가방의 캐시 탭에 들어 있다
			local W = CashWindow.WORDS
			Guide.banner(p.name, Format.fill(W.gotOwn, { name = p.name }), 6)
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
			-- 다음 메인 퀘스트(2026-12-27 S868): 레벨을 기다리던 메인이 열린 때 한 번 「새 메인 퀘스트」 · 메인을 끝냈는데 다음 것이 레벨을 기다리면 한 번 「Lv.n부터」.
			--  전에는 전직 · 보스 퀘스트만 알려, Lv.122에서 134까지 사냥한 뒤에도 이야기가 이어지는 것을 창을 열어 봐야 알았다. 알리미에는 넣지 않는다(2026-10-13)
			local main, why = Quests.nextMain(state.quests, level)
			local wait = if main and why == "level" then main.id else nil
			if state.mainKnown then
				if main and why == "open" and state.mainWait == main.id then
					pcall(Guide.banner, "새 메인 퀘스트", ("「%s」 — %s"):format(main.name, Quests.giverLine(main, state.npcNames[main.giver] or "주민")), 6)
				elseif main and wait and state.mainWait ~= wait then
					pcall(Guide.toast, ("다음 메인 퀘스트 「%s」 — Lv.%d부터 받는다"):format(main.name, main.lv))
				end
			end
			state.mainKnown, state.mainWait = true, wait
			for _, def in show do
				pcall(Guide.banner, Quests.BOSS_HEAD, ("「%s」 — %s"):format(def.name, Quests.giverLine(def, state.npcNames[def.giver] or "주민")), 6)
			end
		end
		drawSpots() -- 맵에 놓인 것 앞에서 ↑를 누르는 퀘스트의 자리
		drawShards() -- 달조각(2026-10-16)
		Windows.refresh(state.me)
		pcall(jobCall) -- 전직할 수 있는 채로 들어왔으면 「달이 부른다」(2026-12-23 S849 — 위 jobCall의 말)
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
			state.askSelect()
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
			friend = state.friendWait(), guild = state.guildWait(),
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
				if g.tab == "use" and g.kind ~= "reroll" and (Bag.countIn(state.bag, g.id) > 0 or Quick.find(state.touchSlots, g.id)) then -- (윤슬 조각은 칸 단추에 놓지 않는다 — S787)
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
			return state.repeats(id)
		end,
		-- 싸우는 중인가(빈 단추를 스쳐도 「단추 배치」로 들어가지 않는다 — 2026-12-27 S868)
		fighting = function(): boolean
			return state.fighting()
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
		onRegrid = function() -- 터치 ↔ 마우스로 격자가 바뀐 뒤: 화면 배치를 새 격자에서 다시 건다(touch.luau — S832)
			ViewOpts.applyUi()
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
	-- 「캐릭터 선택」은 한 번 더 묻는다(2026-12-27 S868): 메뉴에서 「화면 배치」 바로 곁이라 잘못 누르면 보스 · 던전 · 파티에서 바로 나가졌다
	--  2026-12-28 S881(제보 — 첫 누름에 메뉴가 닫혀 메뉴를 다시 열어야 했다): 메뉴에서 두 번 → 화면 가운데의 상자 「나가기 · 취소」(leaveAsk.luau)
	state.askSelect = function()
		require(script.Parent.leaveAsk).show(function()
			state.toSelect()
		end)
	end
	state.toSelect = function()
		require(script.Parent.leaveAsk).clear()
		-- 앞 캐릭터에게 온 초대 · 신청 상자를 걷는다
		PartyHud.ask(nil)
		require(script.Parent.friendAsk).clear()
		require(script.Parent.guildAsk).show(Guide.askLayer(), nil, function() end)
		state.skillsHad = nil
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
		local racing = require(script.Parent.raceView).covering()
		if racing ~= (state.raceMusic == true) then
			state.raceMusic = racing
			if racing then
				Music.play(if require(script.Parent.folkView).active() then require(lune.sim.folk).DATA.music else "bgm_snowdash") -- (민속놀이의 곡 — 2026-12-23 S846)
			elseif state.shopMusic then
				Music.play("bgm_shop")
			elseif state.sceneKey then
				Music.scene(state.sceneKey)
			end
		end
		-- 따라잡지 못한 시간(느린 화면 · 창을 최소화했다 돌아왔다)만큼 다시 쓰기 · 물약의 끝을 당긴다(2026-12-31 S922): state.clock은 걸음으로 세는 시계라 그동안 멈춰,
		--  서버에서는 끝난 쿨타임이 화면에만 남아 눌러도 나가지 않았다
		do
			local wall = os.clock()
			local slept = wall - (state.frameWall or wall) - dt
			state.frameWall = wall
			local lost = math.max(0, state.acc + dt - STEP * MAX_STEPS) + (if slept > 0.25 then slept else 0)
			if lost > 0 then
				for id, at in state.cds do
					state.cds[id] = at - lost
				end
				if state.potionUntil then
					state.potionUntil -= lost
				end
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
			skillName = Tutorial.dataOf(state.me.tut).skill or skillName -- (「마지막 싸움」의 옛 활 = 「활 쏘기」)
			TutView.update({
				tut = state.me.tut, skip = state.me.tutSkip, scene = state.sceneKey, zones = SCENES.scenes[state.sceneKey] and SCENES.scenes[state.sceneKey].tut,
				body = state.body, touch = Touch.on, key = state.keyName, dt = dt, cine = CineView.active(),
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
