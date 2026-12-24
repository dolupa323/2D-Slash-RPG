-- 퀘스트(받기 · 돌려주기 · 쓰기 · 그만두기)와 일일 의뢰(게시판)의 요청 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 한 줄도 다르지 않다. 「그 주민 앞에 서 있는가」(nearNpcId)는 다른 곳도 쓰므로 world.luau에 두고 받아 쓴다.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onQuest(Net "Quest") · Ops.onDaily(Net "Daily") — 서버가 뜰 때 world.luau가 outside로 감싼다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Bag = require(lune.sim.bag)
local Bond = require(lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(캐릭터마다 — 2026-10-16)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local Daily = require(lune.sim.daily) -- 일일 의뢰(마을의 게시판)
local Hero = require(lune.sim.hero)
local Quests = require(lune.sim.quests)
local SCENES = require(lune.data["scenes.generated"])

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local fire, nearNpcId, sendBag, sendSelf, sendWho, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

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
				if def.flow then -- 이어 받은 다음 것: 받을 때와 같이(이미 인사한 사람 · 지금 선 맵)
					for npc in h.bond.met do
						Quests.onMeet(h.quests, npc)
					end
					Quests.onVisit(h.quests, s.scene)
				end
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

Ops.onDaily, Ops.onQuest = onDaily, onQuest

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	fire, nearNpcId, sendBag, sendSelf, sendWho, sessions = d.fire, d.nearNpcId, d.sendBag, d.sendSelf, d.sendWho, d.sessions
	for _, name in { "fire", "nearNpcId", "sendBag", "sendSelf", "sendWho", "sessions" } do
		assert(d[name] ~= nil, "questOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
