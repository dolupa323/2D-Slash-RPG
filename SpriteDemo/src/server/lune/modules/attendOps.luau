-- 출석(판 · 받기 · 지난달의 우편)과 업적(창 · 받기 · 1초마다 보기)의 요청 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 한 줄도 다르지 않다(world.luau에서 수정 틈 · 배 사이에 떨어져 있던 업적 창 · 1초 시계도 여기에 같이 — 업적 창의 설명 줄도 제자리로).
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onAttend(Net "Attend") · Ops.onAchieve(Net "Achieve") · Ops.achTick(World.stepSession이 1초마다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Attend = require(lune.sim.attend) -- 출석(계정에 하루 한 칸 — 2026-10-15)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local fire, sendBag, sendSelf, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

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

-- 업적: "view" = 점수와 업적마다의 진행 · "claim" id = 그 업적의 보상 · "all" = 받을 것을 모두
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

Ops.achTick, Ops.onAchieve, Ops.onAttend = achTick, onAchieve, onAttend

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	fire, sendBag, sendSelf, sessions = d.fire, d.sendBag, d.sendSelf, d.sessions
	for _, name in { "fire", "sendBag", "sendSelf", "sessions" } do
		assert(d[name] ~= nil, "attendOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
