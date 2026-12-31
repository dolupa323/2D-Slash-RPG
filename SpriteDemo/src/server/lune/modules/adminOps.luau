-- 관리자(어드민)의 명령 · 이벤트 미리 보기 · 기록 읽기 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 한 줄도 다르지 않다. 서버의 큰 파일(world.luau)이 맨 위 이름의 한도(Luau 200개)에 닿아 있어 기능마다 떼어 낸다.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → World.evApply · eventPreview · winterAdmin · logWeeks · logRead · weekWord를 달고,
--  관리 창의 명령을 받는 onAdmin(Net "Admin")을 돌려준다. 관리자인지는 onAdmin이 올 때마다 Admin.is로 다시 가린다(아래 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local N = require(lune.config.numbers)
local SCENES = require(lune.data["scenes.generated"])
local Hero = require(lune.sim.hero)
local Account = require(lune.sim.account)
local Bag = require(lune.sim.bag)
local Items = require(lune.sim.items)
local Party = require(lune.sim.party)
local Quests = require(lune.sim.quests)
local Market = require(lune.sim.market) -- 경매장의 셈(장부를 바꾸는 법 · 맡긴 것과 견주는 법)
local Format = require(lune.ui.format) -- 글 속의 {이름}을 채운다(경매장의 알림)
local CLASSES = require(lune.data["classes.generated"])
local Store = require(script.Parent.store)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local MARKET = Market.DATA

local Ops = { world = {} } -- world = World에 달 함수들
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local book, byUser, fire, isBot, markName, marketCache, moveTo, roomOf, saveNow, saveSoon, sendBag, sendParty, sendSelf, sendWho, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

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
function Ops.world.evApply(s)
	if s.acct then
		if s.acct.cd then
			s.acct.cd.shift = s.evShift
		end
		if s.acct.wn then
			s.acct.wn.shift = s.evShift
		end
	end
end
function Ops.world.eventPreview(s, what: string, a: any)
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
function Ops.world.winterAdmin(s, what: string, a: any, c: any)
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
		for _, g in require(lune.sim.seolday).allGoods() do -- (설 연휴의 펫 · 칭호 — 2026-12-23 S846)
			table.insert(extra, g)
		end
		for _, list in { require(lune.sim.folk).DATA.titles, require(lune.data["yut.generated"]).titles or {} } do -- (민속놀이의 칭호 넷 · 윷놀이의 둘 — 2026-12-23 S846)
			for _, t in list do
				table.insert(extra, { k = "title", id = t.id })
			end
		end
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
		if Winter.COIN2 and Winter.phaseOf(Winter.nowOf(s.acct.wn)) >= 2 then -- 「설날 대축제」 동안에는 엽전도 같이(2026-12-23 S846)
			Bag.give(h, Winter.COIN2, c)
			sendBag(s)
			return { ok = true, msg = ("눈꽃 +%d · 엽전 +%d"):format(c, c) }
		end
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
function Ops.world.logWeeks(a: any, now: number, first: number): ({ number }, number, number)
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
Ops.world.pastLogs = {} :: { [string]: any } -- (install이 World.pastLogs로 단다)
function Ops.world.logRead(name: string, week: number, reader: () -> any): any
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
function Ops.world.weekWord(back: number, first: number): string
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
		-- 산타 레이드에 지금 들어간다(날짜와 상관없이 · 혼자 · 마을에서 — 확인용: 보상은 진짜 · 2026-12-21 S829b. 그 전: 지금 마을에 산타를 불렀다)
		local okS, whyS = World.santaEnter(s, false, true)
		return { ok = okS, msg = if okS then "산타 레이드에 들어갔다" else (whyS or "들어가지 못했다") }
	end
	if what == "greet" then
		-- 0시 인사(2026-12-24 S852 크리스마스 · 2026-12-30 S916 새해 — greet.luau Greet.pick: 아직 끝나지 않은 첫 인사): a = "me" 저에게만(받은 표시를 남기지 않는다 — 0시에 또 받는다) · "all" 지금 모든 서버의 모두에게(계정마다 한 번)
		local Greet = require(script.Parent.greet)
		local g = Greet.pick(os.time())
		if not g then
			return no("보낼 인사가 없다")
		end
		if a == "me" then
			Greet.give(s, g, { fire = fire, sendBag = sendBag, saveSoon = saveSoon }, true)
			return { ok = true, msg = "나에게만 보냈다 — 0시에는 모두와 함께 다시 받는다" }
		elseif a ~= "all" then
			return no("모르는 명령이다")
		end
		local told = Greet.open(g, os.time())
		return { ok = told, msg = if told then ("모든 서버에 보냈다 — %d분 동안 접속한 계정마다 한 번"):format(g.hand // 60) else "이 서버에만 보냈다(다른 서버에 알리지 못했다) — 다시 눌러 주세요" }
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
	elseif what == "remnant" then
		-- 하드 잔재의 라이딩 「되살아난 잔재」를 내 계정에 넣는다 · 뺀다(2026-12-30 S914 사용자 "잔재 라이딩 어드민기능으로 받을수있게해야해"): 바로 저장 · 가방 「캐시」 탭에서 탄다. 드롭의 기록 · 모든 서버 알림은 없다
		local c, id = s.acct.bm, "mount_remnant"
		local def = Cash.MOUNT[id]
		if not def then
			return no("없는 라이딩이다")
		elseif a ~= "give" and a ~= "take" then
			return no("모르는 일이다")
		elseif a == "give" and c.mounts[id] then
			return done(("「%s」 — 이미 있다(가방 「캐시」 탭)"):format(def.name))
		elseif a == "take" and not c.mounts[id] then
			return done(("「%s」 — 가지고 있지 않다"):format(def.name))
		end
		c.mounts[id] = if a == "give" then true else nil
		if a == "take" then
			if typeof(c.extra) == "table" then
				c.extra[id] = nil
			end
			if c.mount == id then
				c.mount = false -- (타고 있었으면 내린다)
			end
		end
		if not saveNow(s) then
			return no("저장하지 못했다 — 다시 눌러 주세요")
		end
		fire("CashGot", player, "")
		sendWho(s.scene)
		return done(if a == "give" then ("「%s」를 넣었다(가방 「캐시」 탭)"):format(def.name) else ("「%s」를 뺐다"):format(def.name))
	elseif what == "cos" then
		-- 「캐시」 탭(2027-01-01 S934): 탈것 · 펫 · 의자 · 무기 스킨 · 염색 · 데미지 스킨 · 말풍선 · 이름표 · 상자를 하나씩 바로 받아 쓴다 — server/lune/modules/adminCash.luau
		return require(script.Parent.adminCash).run(World, { saveSoon = saveSoon, sendBag = sendBag, sendWho = sendWho }, player, s, a, b, c)
	elseif what == "rankMounts" then
		-- 순위 사슴(백금 · 실버 · 동색 — free max · max2 · max3) 넣어 보기 · 빼기(2026-10-26 사용자: "그리고 나도 볼수있어야지"): 내 계정에만 · 바로 저장 · 가방 「캐시」 탭과 방 사람들의 화면을 고친다
		--  2026-12-19 S804g(사용자 "지금 그리폰이랑 의자랑 내가 확인해볼수가 없어 나도 받아서 확인을 해봐야 될거아니야"): 「순위 선물」 — Lv.200 금 · 은 · 동 그리폰과 만월 왕좌 셋도(CashServer.rankGifts) ·
		--  빼면 펴 둔 왕좌는 접는다(chairOps.recheck)
		if a ~= "give" and a ~= "take" then
			return no("모르는 일이다")
		end
		local c = s.acct.bm
		local n = 0
		local mounts, chairs, pets = CashServer.rankGifts()
		c.chairs = c.chairs or {}
		for _, id in pets do -- Lv.200 1 ~ 10등의 펫(2026-12-24 S854)
			if a == "give" and not c.pets[id] then
				c.pets[id] = true
				n += 1
			elseif a == "take" and c.pets[id] then
				c.pets[id] = nil
				Cash.petRemove(c, id) -- (꺼내 두었으면 넣는다)
				n += 1
			end
		end
		for _, id in chairs do
			if a == "give" and not c.chairs[id] then
				c.chairs[id] = true
				n += 1
			elseif a == "take" and c.chairs[id] then
				c.chairs[id] = nil
				n += 1
			end
		end
		for _, id in mounts do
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
		if a == "take" then
			require(script.Parent.chairOps).recheck(s) -- (펴 둔 의자가 뺀 왕좌면 접는다)
			require(script.Parent.guild).chairRecheck(s) -- (길드 하우스에 놓아 둔 것도 곧 확인한다 — S832)
		end
		if not saveNow(s) then
			return no("저장하지 못했다 — 다시 눌러 주세요")
		end
		fire("CashGot", player, "")
		sendWho(s.scene)
		return done(if a == "give" then ("순위 선물 %d개를 넣었다(가방 「캐시」 탭)"):format(n) else ("순위 선물 %d개를 뺐다"):format(n))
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
	elseif what == "setGear" then
		-- 보스 세트 장비(2026-12-14 S754 「장비」 탭 — 사용자 "그리고 관리자탭에 왜 신장비들지급탭없냐"): a = "<세트>|<부위 또는 all>" · b = 성능 · c = 별 — 내 직업의 것
		--  세트 = 이름 붙은 장비(UNIQUES)의 set(화심 · 흑빙 · 흑풍 · 홍엽 …) · 무기 · 방어구 부위만(장신구는 "unique" · "accAll")
		local setId, slot = nil, nil
		if typeof(a) == "string" and #a <= 64 then
			setId, slot = string.match(a, "^([%w_]+)|([%w_]+)$")
		end
		local list = {}
		if setId then
			for _, u in Items.data.UNIQUES or {} do
				if u.set == setId and table.find(Items.data.GEAR, u.slot) and (u.who == nil or u.who == h.class) and (slot == "all" or u.slot == slot) then
					table.insert(list, u)
				end
			end
		end
		if #list == 0 then
			return no("모르는 장비다")
		elseif not wholeIn(b, 1, #Items.data.QUALITY) then
			return no("없는 성능이다")
		elseif not wholeIn(c, 0, Items.starCap(list[1].stage)) then
			return no(("그 단계의 별은 0~%d"):format(Items.starCap(list[1].stage)))
		elseif Bag.free(h, "gear") < #list then
			return no(("가방의 장비 칸이 %d칸 비어 있어야 한다"):format(#list))
		end
		local last
		for _, u in list do
			last = Items.makeUnique(u.id, b)
			last.star = c
			Bag.add(h, last)
		end
		s.dirty = true
		sendBag(s)
		local qname = Items.data.QUALITY[b].name
		if slot == "all" then
			local setName = setId
			for _, gs in Items.data.GEARSETS or {} do
				if gs.id == setId then
					setName = gs.name
				end
			end
			return done(("%s 한 벌(%s · 별 %d)"):format(setName, qname, c))
		end
		return done(("「%s」(%s · 별 %d)"):format(Items.name(last), qname, c))
	elseif what == "accAll" then
		-- 보스 장신구를 하나씩 모두(2026-12-14 S754 「장비」 탭): 무기 · 방어구가 아닌 이름 붙은 장비 — 성능은 보스가 주는 그대로(Items.makeUnique) ·
		--  a = 별(없으면 0 — 사용자 "장신구들은 22성으로 못받네?": 모든 장비가 22성까지 붙는다)
		local list = {}
		for _, u in Items.data.UNIQUES or {} do
			if not table.find(Items.data.GEAR, u.slot) then
				table.insert(list, u)
			end
		end
		local st = if a == nil then 0 else a
		if #list == 0 then
			return no("모르는 장비다")
		end
		for _, u in list do
			if not wholeIn(st, 0, Items.starCap(u.stage)) then
				return no(("그 단계의 별은 0~%d"):format(Items.starCap(u.stage)))
			end
		end
		if Bag.free(h, "gear") < #list then
			return no(("가방의 장비 칸이 %d칸 비어 있어야 한다"):format(#list))
		end
		for _, u in list do
			local it = Items.makeUnique(u.id)
			it.star = st
			Bag.add(h, it)
		end
		s.dirty = true
		sendBag(s)
		return done(("보스 장신구 %d개(별 %d)를 가방에"):format(#list, st))
	elseif what == "gem" then
		-- 룬 지급(2026-12-21 S813 — 사용자 "운영자한테 룬 지급기능 있어야해" · 관리 창 「룬」 탭): a = 스킬의 이름표("" = 내 직업의 스킬 가운데 무작위) · b = 레벨(1 ~ Gem.MAX)
		--  내 직업의 룬 하나를 가방 「장비」 탭에 넣는다(떨어진 룬과 같은 물건 — 끼기 · 합성 · 옵션 변경 · 경매장 모두 된다)
		local Gem = require(lune.sim.gem)
		if not wholeIn(b, 1, Gem.MAX) then
			return no(("젬 레벨은 1~%d"):format(Gem.MAX))
		end
		local skill = a
		if a == "" then
			skill = Gem.rollSkill(Random.new(), h.class)
		end
		if typeof(skill) ~= "string" or not Gem.fits(h.class, skill) then
			return no("내 직업의 젬이 될 수 없는 스킬이다")
		end
		local it = Gem.make(h.class, skill, b)
		local at, why = Bag.add(h, it)
		if not at then
			return no(why or "가방에 넣지 못했다")
		end
		s.dirty = true
		sendBag(s)
		return done(("젬 Lv.%d — %s"):format(b, Gem.effectText(it)))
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
		elseif not roomOf(s.field):sendFly(h) then
			return no("이미 날파리가 쫓고 있다")
		end
		fire("Fly", player)
		return done("날파리를 불렀다")
	elseif what == "unique" then
		-- 이름 붙은 장비를 바로 받는다(끼워 보기 · 강화해 보기 — 2026-10-27)
		local Items_ = require(lune.sim.items) -- (지역 이름의 한도 — 여기서 부른다)
		local u = Items_.unique(a)
		if not u then
			return no("모르는 이름표다")
		elseif b ~= nil and not wholeIn(b, 0, Items_.starCap(u.stage)) then
			-- b = 별(2026-12-14 S754 「장비」 탭 — 사용자 "장신구들은 22성으로 못받네?"). 없으면 별 0(「전투」 탭의 단추 셋은 전처럼)
			return no(("그 단계의 별은 0~%d"):format(Items_.starCap(u.stage)))
		elseif Bag.free(h, "gear") < 1 then
			return no("가방의 장비 칸이 한 칸 비어 있어야 한다")
		end
		local it = Items_.makeUnique(a)
		if b ~= nil then
			it.star = b
		end
		Bag.add(h, it)
		s.dirty = true
		sendBag(s)
		if b ~= nil then
			return done(("「%s」(%s · 별 %d)"):format(Items_.name(it), Items_.data.QUALITY[it.q].name, b))
		end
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
		local q = Aw.QUEST and Quests.def(Quests.mine(h.quests, Aw.QUEST)) -- (아르테는 제 메인 「빈손」 — 2026-12-26 S864)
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

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수를 단다 → onAdmin
function Ops.install(w, d)
	World = w
	book, byUser, fire, isBot, markName, marketCache, moveTo, roomOf, saveNow, saveSoon, sendBag, sendParty, sendSelf, sendWho, sessions = d.book, d.byUser, d.fire, d.isBot, d.markName, d.marketCache, d.moveTo, d.roomOf, d.saveNow, d.saveSoon, d.sendBag, d.sendParty, d.sendSelf, d.sendWho, d.sessions
	for _, name in { "book", "byUser", "fire", "isBot", "markName", "marketCache", "moveTo", "roomOf", "saveNow", "saveSoon", "sendBag", "sendParty", "sendSelf", "sendWho", "sessions" } do
		assert(d[name] ~= nil, "adminOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return onAdmin
end

return Ops
