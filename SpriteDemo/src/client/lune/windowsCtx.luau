-- 창들이 쓰는 게임의 것(Windows.init의 ctx — 창이 부르는 함수 · 값 100가지: 내 상태 · 가방 · 퀘스트 · 상점 · 강화 · 경매 · 길드 · 파티 · 설정 …)
--  — boot.luau의 Boot.start() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  Boot.start()가 원래 자리에서 Ops.bind({ … })를 한 번 부른다(Windows.init의 차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local CHARS = require(lune.data["chars.generated"]) -- 캐릭터와 졸개의 동작(관리 창의 「보스 크기」가 고운 그림이 있는지 본다)
local COMBAT = require(lune.data["combat.generated"])
local Chat = require(script.Parent.chat)
local Daily = require(lune.sim.daily) -- 일일 의뢰(마을의 게시판)
local Effects = require(script.Parent.effects)
local ForgeWindow = require(script.Parent.ui.forgeWindow)
local Format = require(lune.ui.format)
local GainLog = require(script.Parent.gainLog) -- 얻은 것을 줄로 쌓는 획득 알림(2026-10-18)
local Guide = require(script.Parent.guide)
local NO_REPLY = "서버의 대답이 없다 — 조금 뒤 다시 눌러 주세요" -- 누른 일에 대답이 오지 않았다(2026-12-27 S868 — 전에는 아무 일도 없었다)
local Hud = require(script.Parent.hud)
local Input = require(script.Parent.input)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local Navi = require(lune.ui.navi) -- 퀘스트 길찾기(셈)
local Net = require(lune.net.net)
local QUICK = require(lune.data["ui.generated"]).quick -- 퀵슬롯(칸 수 · 칸마다의 기본 키 · 글)
local QuestHud = require(script.Parent.questHud)
local Quick = require(lune.ui.quick)
local QuickEdit = require(script.Parent.ui.quickEdit)
local SCENES = require(lune.data["scenes.generated"])
local Sprite = require(script.Parent.sprite)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)
local ViewOpts = require(script.Parent.viewOpts) -- 화면 설정: 다른 사람의 스킬 효과 · 피해 숫자를 보일지(2026-10-18)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local drawKeyHints, openService, phoneMark, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 Boot.start()가 부른다: d = boot.luau의 것들
function Ops.bind(d)
	drawKeyHints, openService, phoneMark, state = d.drawKeyHints, d.openService, d.phoneMark, d.state
	-- 겨울 이벤트 · 「설날 대축제」의 판을 서버에서 다시 받아 그린다 — 창을 열 때 · 탭을 바꿀 때 · 받을 것이 바뀌었을 때(selfLink) · 놀이 한 판이 끝났을 때.
	--  겹쳐 부르면 맨 나중 것만 받고, 바뀐 것이 없으면 창을 다시 그리지 않는다(누르던 단추가 사라지지 않게 — 2026-12-31 S922)
	local function same(a: any, b: any): boolean
		if typeof(a) ~= "table" or typeof(b) ~= "table" then
			return a == b
		end
		for k, v in a do
			if not same(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end
	local asked = 0
	state.winterFetch = function()
		asked += 1
		local mine = asked
		state.wnAskedAt = os.clock()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Winter", "view", false)
			if ok and res and res.view and mine == asked and not same(state.wn, res.view) then
				state.wn = res.view
				if state.me then
					Windows.refresh(state.me)
				end
			end
		end)
	end
	for _, name in { "drawKeyHints", "openService", "phoneMark", "state" } do
		assert(d[name] ~= nil, "windowsCtx: boot.luau가 " .. name .. "을 넘기지 않았다")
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
		-- 다른 사람의 「캐릭터 정보」(서버에 묻는다 — 2026-12-14 S755 · ui/inspectWindow.luau): { ok, name, level, class, guild, title, power, maxHp, stats, sheet, equip } · 안 되면 { ok = false, why }
		inspect = function(id: number)
			return Net.Invoke("Inspect", id)
		end,
		-- 1대1 교환(2026-12-24 S853 — tradeLink.luau · ui/tradeWindow.luau): 신청 · 부탁 · 서버가 준 창의 모습 · 바꾸지 못한 까닭(한 번 읽으면 비운다)
		tradeAsk = function(id: number)
			require(script.Parent.tradeLink).send(id)
		end,
		trade = function(action: string, a: any, b: any, c: any, after: any)
			require(script.Parent.tradeLink).call(action, a, b, c, after)
		end,
		tradeView = function()
			return state.trade
		end,
		tradeNote = function()
			local why = state.tradeWhy
			state.tradeWhy = nil
			return why
		end,
		-- 관리자의 시험용 명령(서버가 계정 번호로 가린다 — 관리자가 아니면 nil이 온다)
		admin = function(what: string, a: any, b: any, c: any)
			local ok, got = pcall(Net.Invoke, "Admin", what, a, b, c)
			if ok and typeof(got) == "table" and typeof(got.cash) == "table" then
				state.cash = got.cash -- 「캐시」 탭에서 받은 것(2027-01-01 S934): 가방의 「캐시」 탭도 바로 안다
			end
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
				state.cd, state.wn, state.fk, state.sd = nil, nil, nil, nil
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
			return (id == "countdown" and (me.cdReady or 0) > 0) or (id == "winter" and (me.wnReady or 0) > 0) or (id == "xmas" and (me.xmReady or 0) - (me.sdReady or 0) > 0) or (id == "seolday" and (me.sdReady or 0) > 0) or (id == "chick" and (me.ckReady or 0) > 0) or (id == "invite" and (me.ivReady or 0) > 0)
		end,
		-- 달빛 동행(친구 초대 — 2026-12-18 S800 · ui/inviteWindow.luau · sim/invite.luau): 서버가 준 판 · 잇기 · 받기(서버가 정한다) · 로블록스 초대 창
		invite = function()
			return state.iv
		end,
		inviteFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Invite", "view", false)
				if ok and res then
					state.iv = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		inviteDo = function(action: string, a: any)
			local ok, res = pcall(Net.Invoke, "Invite", action, a)
			if not ok or not res then
				return nil
			end
			state.iv = res.view
			return res
		end,
		-- 로블록스 초대 창(create.roblox.com/docs/production/promotion/invite-prompts): 보낼 수 있으면 연다 — LaunchData = 내 계정 번호(들어온 친구의 서버가 읽어 잇는다) → 열었나
		invitePrompt = function(message: string): boolean
			local ok, opened = pcall(function()
				local SocialService = game:GetService("SocialService")
				local me = game:GetService("Players").LocalPlayer
				if not SocialService:CanSendGameInviteAsync(me) then
					return false
				end
				local opts = Instance.new("ExperienceInviteOptions")
				opts.PromptMessage = message
				opts.LaunchData = game:GetService("HttpService"):JSONEncode({ iv = me.UserId })
				SocialService:PromptGameInvite(me, opts)
				return true
			end)
			return ok and opened == true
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
			state.winterFetch()
		end,
		winterDo = function(action: string, a: any?)
			local ok, res = pcall(Net.Invoke, "Winter", action, if a == nil then false else a)
			if not ok or not res then
				return nil
			end
			asked += 1 -- (이보다 먼저 물어 둔 판은 버린다 — 막 받은 것이 되돌아가 보이지 않게: 2026-12-31 S922)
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
		-- 「설날 대축제」(2026-12-23 S846 — sim/folk.luau · sim/seolday.luau · 서버 modules/folkGame.luau): 민속놀이의 판(고른 놀이의 전체 순위까지) · 「시작」 · 설 연휴 선물의 판 · 받기 · 윷놀이 창
		folk = function()
			return state.fk
		end,
		folkFetch = function(game: string)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Folk", "view", game)
				if ok and res and res.view then
					state.fk = res.view
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		folkStart = function(game: string)
			return require(script.Parent.folkView).begin(game) -- (열리면 화면 가득 놀이의 판 — folkView.luau · 이벤트 창은 그 뒤에 남아 「나가기」를 누르면 「놀이」 탭으로 돌아온다)
		end,
		yutOpen = function()
			if Windows.info("yut") then
				Windows.open("yut")
			end
		end,
		seolday = function()
			return state.sd
		end,
		seoldayFetch = function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Folk", "day")
				if ok and res and res.day then
					state.sd = res.day
					if state.me then
						Windows.refresh(state.me)
					end
				end
			end)
		end,
		seoldayDo = function(action: string)
			local ok, res = pcall(Net.Invoke, "Folk", action)
			if not ok or not res then
				return nil
			end
			if res.day then
				state.sd = res.day
			end
			if res.cash and res.cash.list then
				state.cash = res.cash -- 새로 받은 펫
			end
			return res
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
					Guide.toast(NO_REPLY, "bad")
					return
				end
				if res.ok and res.attend then
					pcall(Windows.open, "attend")
				elseif res.ok then
					pcall(Windows.close, "schedule")
				elseif res.msg then
					Guide.toast(res.msg, "bad") -- (창 위의 알림으로 — 2026-12-27 S868: 머리 위에 떠서 창에 가렸다)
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
		-- 하우스 꾸미기(2026-12-22 S842 — ui/decorWindow.luau): 창을 연다(길드 창은 닫는다 — 방이 보이게) · 든 의자 { id, n? }(boot가 발밑에 비쳐 보인다) · 서버에 부탁한다
		openDecor = function()
			Windows.close("guild")
			Windows.open("decor", nil, true)
		end,
		-- 길드 마크(2026-12-30 S908 — ui/markWindow.luau): 창을 연다 · 서버에 부탁하는 길은 decorDo와 같다("mark")
		myName = function() -- 내 캐릭터의 이름(「길드 마크」 창의 이름표 — S908)
			return state.myName
		end,
		openMark = function()
			Windows.open("gmark", nil, true)
		end,
		decorHold = function()
			return state.decorHold
		end,
		decorSet = function(hold: any)
			state.decorHold = if typeof(hold) == "table" and typeof(hold.id) == "string" then { id = hold.id, n = hold.n } else nil
		end,
		decorDo = function(action: string, a: any, done: any)
			state.decorDo(action, a, done)
		end,
		weekDo = function(action: string, id: any, mode: any, party: boolean?, practice: boolean?) -- practice = 연습으로 들어간다(2026-11-10)
			local ok, res = pcall(Net.Invoke, "Week", action, id, mode, party == true, practice == true)
			if not ok or not res then
				if action == "enter" then
					Guide.toast(NO_REPLY, "bad")
				end
				return nil
			end
			state.week = res
			if not res.ok and res.why then
				Guide.toast(res.why, "bad")
			end
			Windows.refresh(state.me)
			return res
		end,
		riftDo = function(action: string, id: any, party: boolean?)
			local ok, res = pcall(Net.Invoke, "Rift", action, id, party == true) -- party = 던전에 파티로 들어간다(2026-10-21)
			if not ok or not res then
				if action == "enter" then
					Guide.toast(NO_REPLY, "bad")
				end
				return nil
			end
			state.rift = res
			if not res.ok and res.why then
				Guide.toast(res.why, "bad")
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
		--  n = 몇 개(2 이상이면 "giftItem:<물건>*<수>" — 가방의 수량 창에서 고른 수 · 2026-12-14 S753)
		openGiftItem = function(id: string, n: number?)
			Windows.open("cash", "giftItem:" .. tostring(id) .. (if typeof(n) == "number" and n > 1 then "*" .. tostring(math.floor(n)) else ""), true)
		end,
		-- 가방의 안 연 상자를 여러 개 한 번에(2026-12-14 S753 — 가방 상세 판의 「여러 개 열기」 → 수량 창): 서버가 열고 저장한 뒤 뽑기 연출(CashGot { boxes }) · 못 열면 까닭을 위 가운데 알림으로
		openBoxes = function(id: string, n: number)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Cash", "open", { id = id, n = n })
				if not ok or not res or not res.ok then
					local BMW = require(lune.data["bm.generated"]).shop.words
					Guide.banner(BMW.openMany or "", (ok and res and res.why) or BMW.openSave or "", 4)
				end
			end)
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
				Guide.toast(NO_REPLY, "bad")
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
			elseif not res.ok and res.why then
				Guide.toast(res.why, "bad")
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
		openMoon = if require(lune.sim.moonMarket).DATA.on then function() -- 경매장 창의 「달돈 마켓」 단추(닫혀 있으면 nil — 단추가 없다)
			Windows.open("moonmarket")
		end else nil,
		-- 달돈 마켓(루나 ↔ 달돈 — 2026-12-23 S847): 서버에 부탁하고 답을 기다린다. 답의 루나를 달빛 상점이 보여 주는 수에도 적는다
		moonMarket = function(action: string, a: any, b: any, c: any)
			local ok, res = pcall(Net.Invoke, "MoonMarket", action, a, b, c)
			if ok and typeof(res) == "table" then
				if state.cash and typeof(res.luna) == "number" then
					state.cash.luna = res.luna
				end
				return res
			end
			return nil
		end,
		-- 소리 설정을 바꿨다: 계정에 저장한다
		saveSound = function()
			Net.FireServer("Sound", ViewOpts.into(Music.export())) -- 소리 · 화면 설정을 한 표로
		end,
	})
end

return Ops
