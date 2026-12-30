-- 내 상태의 화면 이음매: 내 상태 전체(Net "Self" — 레벨 · 능력치 · 스킬 · 칸 · 장치 · 모습 · 창) · 체력만("Hp") · 장치만("Kit" — 열기 · 넋 · 모드)과
--  누르는 순간 바꾼 모드를 지키는 keepToggle — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Bond = require(ReplicatedStorage.shared.lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(셈 — 화면은 서버가 준 view를 그린다)
local CLASSES = require(lune.data["classes.generated"])
local Chat = require(script.Parent.chat)
local Format = require(lune.ui.format)
local Guide = require(script.Parent.guide)
local Hud = require(script.Parent.hud)
local KitSim = require(lune.sim.kit) -- 1차의 온오프 사출기 · 핵심 장치 · 패시브의 셈(서버와 같은 것 — 켤 수 있는지 · 얼마나 모이는지를 화면도 안다)
local Others = require(script.Parent.othersView)
local Quick = require(lune.ui.quick)
local Ui = require(script.Parent.ui.ui)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local applyKit, applyKitLook, noticeUnread, phoneMark, skillsLocked, state, syncKit -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	applyKit, applyKitLook, noticeUnread, phoneMark, skillsLocked, state, syncKit = d.applyKit, d.applyKitLook, d.noticeUnread, d.phoneMark, d.skillsLocked, d.state, d.syncKit
	for _, name in { "applyKit", "applyKitLook", "noticeUnread", "phoneMark", "skillsLocked", "state", "syncKit" } do
		assert(d[name] ~= nil, "selfLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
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
		-- 다시 배운 스킬이 서버에서 있던 칸으로 돌아왔다(초기화 → 다시 찍기 — sim/hero.luau Hero.slotBack · 2026-12-27 S868): 화면의 칸도 서버의 것으로
		do
			local had, now, back = state.skillsHad, {}, false
			for id, lv in me.skills or {} do
				if lv > 0 then
					now[id] = true
				end
			end
			if had and state.onJob and me.slots then
				local lists = { me.slots, me.tslots or {} }
				for _, page in me.tpages or {} do
					table.insert(lists, page)
				end
				for id in now do
					if not had[id] then
						for _, list in lists do
							back = back or Quick.find(list, id) ~= nil
						end
					end
				end
				if back then
					state.onJob(me)
				end
			end
			state.skillsHad = now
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
		local mark = (me.attReady or 0) + (me.achReady or 0) + (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0 or (state.bond ~= nil and Bond.ready(state.bond)) or noticeUnread() or state.friendWait() or state.guildWait() -- 받을 출석 칸 · 업적 보상(2026-10-15) · 호감도 · 모험의 서의 보상(2026-10-16) · 안 읽은 공지(2026-11-14) · 병아리 지원(2026-12-05)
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
		-- 겨울 이벤트 · 「설날 대축제」의 받을 것이 바뀌었는데 그 창이 열려 있다(놀이 판 뒤에 열려 있는 것도): 새 판을 받아 온다
		--  (2026-12-31 — 디스코드 제보 「대축제 여정이 안깨져요 / 윷놀이빼고 다했은데 여정이 안깨져있음」: 서버에는 끝낸 것으로 적혔는데 창은 열 때 받은 옛 판을 그대로 그렸다)
		--  창을 연 채 사냥하면 「몇 마리」의 수도 10초마다 새로 받는다
		if state.winterFetch and Windows.isOpen("winter") and (state.wnReadyWas ~= (me.wnReady or 0) or os.clock() - (state.wnAskedAt or 0) > 10) then
			state.winterFetch()
		end
		state.wnReadyWas = me.wnReady or 0
		-- 메인 화면의 「이벤트」 단추(2026-11-26 — hud.luau Hud.setEvent): 열린 이벤트가 있을 때만 · 받을 것(카운트다운 출석 · 겨울 이벤트)이 있으면 노란 점
		Hud.setEvent(#require(lune.sim.eventTab).list() > 0, (me.cdReady or 0) + (me.wnReady or 0) + (me.xmReady or 0) + (me.ckReady or 0) > 0)
		-- 크리스마스(2026-11-28): 받을 선물이 생기면(그날 처음) 화면 위의 큰 알림 한 번 — 「메리 크리스마스!」 · 「산타의 선물이 도착했다 — 메뉴 「이벤트」 → 「크리스마스」」
		if (me.xmReady or 0) > 0 and state.xmTold ~= me.xmReady then
			state.xmTold = me.xmReady
			local XW = if (me.sdReady or 0) > 0 then require(lune.sim.seolday).WORDS else require(lune.sim.xmas).WORDS -- (설 연휴 2-6 ~ 2-9: 「새해 복 많이 받으세요!」 — 2026-12-23 S846)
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
		if state.tag and (state.tagGuild ~= (me.gname or false) or state.tagMark ~= (me.gmark or false)) then
			state.tagGuild, state.tagMark = me.gname or false, me.gmark or false
			Others.setGuild(state.tag, state.tagGuild, state.tagMark) -- 내 이름표 아래의 길드 이름(2026-11-24)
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
end

return Ops
