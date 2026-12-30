-- 디버그 AI — 스스로 게임을 해 보며 이상한 것을 적는다(Studio에서만 · 2026-12-13 S744).
--  사용자 2026-12-13: "에이전트로 게임 플레이 해보는걸 만들어봐 그걸 내가 스튜디오에서도 볼수있게 … 어떤 디버깅용 … ai 를 설계하는거지"
--  켜기: Studio에서 Workspace에 속성 LuneBot(글)을 만들어 "quest" · "hunt" · "tour"를 적고 Play — 뒤에 ":직업:레벨"을 붙일 수 있다(예 "quest:reaper:60").
--   저장하지 않는 임시 캐릭터로 들어온다(LuneGuest와 같은 길 · sim/botSpec.luau). 내 캐릭터의 저장은 읽지도 쓰지도 않는다. 실제 서버에서는 아무 일도 하지 않는다.
--   화면 왼쪽의 판에서 할 일을 바꾸거나 멈춘다(판도 Studio에서만 · 한국어만 — 플레이어가 보는 글이 아니다: 제가 정한 것).
--  어떻게 하는가: 사람이 누르는 키를 그대로 누른다(Input.press — 폰 단추와 같은 길). 그래서 걷기 · 뛰기 · 문 · 대화 · 기술 · 줍기가 모두 게임의 진짜 코드를 지난다.
--   길 = 화면의 길찾기 화살표와 같은 셈(ui/navi.luau Navi.arrow — 머리 위 화살표도 켠다: AI가 어디로 가는지 화면에서 보인다) ·
--   뜀 = 그 길의 움직임(ui/naviMesh.luau의 길 — 뛰는 쪽 · 누르는 시간 · 2단) · 대화 = ↑(고르는 말이면 돌려줄 것 → 받을 것) ·
--   싸움 = 퀵슬롯의 키(botSlots.luau — 한가할 때 스킬 창 · 능력치 창의 「추천대로 찍기」 · 「자동으로 찍기」를 누르고, 배운 2~4차 · 각성 스킬을 창에서 골라 칸에 놓는다 · 2026-12-14 S746) ·
--   보스 = 칠해진 장판을 보고 피하고 기믹 자리에 선다(botBoss.luau) · 콘텐츠 입장 = 창의 단추를 손가락으로(finger.luau) ·
--   줍기 = Z · 물약 = 체력 35% 아래 · 쓰러지면 「마을로」 · 창이 열리면 닫는다.
--  할 일: quest = 퀘스트를 차례로(돌려줄 것 → 하는 것 → 받을 것 — 없으면 사냥) · hunt = 이 맵에서 사냥 · tour = 갈 수 있는 맵을 모두 문으로 걸어 돌며 맵마다 잠깐 싸운다.
--   content = 마을 일(잡화 상인에게서 물약 사기 · 대장장이에게서 강화 — botTown.luau) → 일일 의뢰 → 들어갈 수 있는 던전 · 토벌 · 주간 보스(보통 · 하드)를 차례로 —
--    문 · 토벌대장 앞에서 ↑ → 창의 「입장」 → 안에서 싸운다 → 돌아오면 다음 것(결과 = 보상 · 쓰러짐 · 거절의 까닭).
--  적는 것(이상한 것): 오류(화면 · 서버) · 같은 자리에서 못 움직임 · 화살표가 좌우로 오락가락 · 몸이 벽 속 · 맵 밖 · 한 장에 멀리 옮겨짐 · 서버가 자리를 되돌림 ·
--   퀘스트가 오래 진행되지 않음 · 갈 길이 없음 · 창의 단추를 누를 수 없음 → 화면 왼쪽의 판 · Studio의 출력 창([디버그 AI] 줄 — 이상한 것은 노란 줄).
--   보스전은 블랙박스(0.1초마다 나 | 보스의 상태 · 패턴 | 내 자리의 장판 | 하려는 것 — 쓰러지면 그 직전 몇 초를 출력 창에 · 판에는 마지막 줄) ·
--   오락가락은 바뀐 걸음마다 그때의 자리 · 하던 일을 함께 적는다.
--   장비 = 가방(I)에서 더 좋은 것(초록 ▲)을 「장착」 · 장비 탭이 거의 차면 가장 낮은 것을 「분해」(botSlots.luau).
--  하지 않는 것: 상점에 팔기 · 창고 · 경매장 · 큐브 · 파티 · 콘텐츠 밖에서 뜬 창(닫는다) · 캐릭터 만들기(LuneGuest = "new"면 그 화면은 사람이 넘긴다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local lune = ReplicatedStorage.shared.lune
local SCENES = require(lune.data["scenes.generated"])
local COMBAT = require(lune.data["combat.generated"])
local CLASSES = require(lune.data["classes.generated"])
local Quests = require(lune.sim.quests)
local KitSim = require(lune.sim.kit)
local BotSpec = require(lune.sim.botSpec)
local P = require(lune.sim.physics)
local Navi = require(lune.ui.navi)
local Mesh = require(lune.ui.naviMesh)
local Net = require(lune.net.net)
local Input = require(script.Parent.input)
local Talk = require(script.Parent.ui.talk)
local Windows = require(script.Parent.ui.windows)
local CineView = require(script.Parent.cineView)
local DeathBox = require(script.Parent.ui.deathBox)
local Effects = require(script.Parent.effects)
local Rift = require(lune.sim.rift)
local Weekly = require(lune.sim.weekly)
local Daily = require(lune.sim.daily)
local Finger = require(script.Parent.finger) -- 화면의 단추를 글로 찾아 누른다(2026-12-14 S746)
local BotBoss = require(script.Parent.botBoss) -- 보스 · 기믹을 사람처럼(칠해진 장판을 보고 피한다 · 기믹 자리에 선다 — 2026-12-14 S746)
local BotSlots = require(script.Parent.botSlots) -- 스킬 찍기 · 퀵슬롯에 놓기 · 칸의 키로 싸우기(2026-12-14 S746)
local Race = require(lune.sim.race) -- 눈길 질주(2026-12-18 S799 — 잘 뛰는 사람의 손 Race.pilot)
local Town = require(lune.sim.town)
local CHAIR = require(lune.data["chair.generated"]) -- 의자(2026-12-18 S799)
local BMW = require(lune.data["bm.generated"]).shop.words -- (가방의 「캐시」 탭 이름)
local BotTown = require(script.Parent.botTown) -- 마을 일: 잡화 상인에게서 물약 사기 · 대장장이에게서 강화(2026-12-14 S746)

local T = 16
local RULES = COMBAT.rules

local Bot = {}
Bot.__index = Bot
-- 정한 수(제가 정한 것): 싸우는 거리 · 막힘(초) · 포기(초) · 퀘스트가 그대로인 시간(초) · 좌우 바뀜(번 · 초 안) · 기술 · 대화 · 물약의 간격 · 맵에 머무는 초 · 한 장에 옮겨진 거리 ·
--  한 맵에서 싸우지 않고 길만 찾는 시간(초 — 넘으면 「맴돎」: 문과 간이 포탈 사이를 도는 것처럼 움직이기는 하는데 닿지 못한다) ·
--  주우러 가는 거리(가로 점 · 같은 높이) · 하나를 쫓는 시간(초 — 넘으면 그것은 버린다: 닿지 않는 자리) ·
--  몬스터가 이만큼 넘게 높거나 낮으면 발판 길로 간다(점) · 때리는데 체력이 그대로인 시간(초) · 그 몬스터를 건너뛰는 시간(초)
Bot.TUNE = {
	reach = 56,
	stuck = 6,
	giveUp = 25,
	questStall = 180,
	flips = 6,
	flipWin = 4,
	skillGap = 0.12,
	talkGap = 0.12,
	potion = 0.35,
	tourStay = 6,
	jumpBig = 64,
	wander = 75,
	dropReach = 160,
	dropChase = 5,
	level = 28,
	mobStall = 12,
	mobSkip = 20,
	lines = 8,
	contentMax = 900, -- 던전 · 토벌 · 주간 보스 안에서 이만큼(초) 넘게 끝나지 않으면 적는다(보상의 방 · 쓰러진 것은 빼고 — AI가 가장 느렸던 것: 액시온 Lv.200 모래 거상 611초 · 2026-12-13 S745)
}
Bot.active = nil :: any -- 지금 도는 AI(하나뿐)
Bot.say = print -- 출력 창에 적는 손(시험 틀은 화면 코드의 print를 받지 않아 제 print를 단다 — 시험 286)

local function baseOf(key: string): string
	return SCENES.base(key) or key
end
local function sceneName(key: string): string
	local sc = SCENES.scenes[baseOf(key)]
	return if sc and sc.name then ("%s(%s)"):format(sc.name, baseOf(key)) else tostring(key)
end
local function questName(id: any): string
	if typeof(id) == "string" and string.sub(id, 1, 4) == "map:" then
		return sceneName(string.sub(id, 5)) .. "에 가기"
	elseif typeof(id) == "string" and string.sub(id, 1, 8) == "content:" then
		return "콘텐츠 " .. string.sub(id, 9)
	end
	local def = Quests.def(id)
	return if def then ("「%s」"):format(def.name) else tostring(id)
end

function Bot.new(state, mode: string)
	local self = setmetatable({}, Bot)
	self.state = state
	self.mode = mode
	self.on = true
	self.held = {} :: { [string]: boolean }
	self.taps = {} :: { [string]: boolean }
	self.issues = {} :: { [string]: any }
	self.order = {} :: { string }
	self.lines = {} :: { string }
	self.doing = "준비"
	self.t = 0
	self.every_ = {} :: { [string]: number }
	self.plan = nil :: any
	self.skip = {} :: { [string]: boolean }
	self.visited = {} :: { [string]: number }
	self.stats = { kills = 0, quests = 0, maps = 0, deaths = 0, levels = 0, warps = 0, errors = 0, bagFull = 0, lost = 0 }
	self.lostList = {} :: { [string]: boolean } -- 세 번 쓰러져 미룬 퀘스트
	self.anchorX, self.anchorY, self.stillT = nil :: number?, nil :: number?, 0
	self.flipsAt = {} :: { number }
	self.flipLog = {} :: { string } -- 바뀐 걸음의 자리 · 하던 일(오락가락을 적을 때 함께 — 왜 바뀌었는지)
	self.lastSide = nil :: string?
	self.skillI = 0
	self.skillAt = -9
	self.conns = {}
	self.wallT = 0
	self.doneSet = {} :: { [string]: boolean }
	self.dropSkip = {} :: { [any]: boolean }
	self.mobSkip = {} :: { [any]: number }
	self.results = {} :: { any } -- 콘텐츠의 결과(차례대로)
	self.answers = {} :: { [string]: any } -- 창의 단추가 서버에 물은 답(엿들은 것 — Bot:spy)
	self.spied = {} :: { [string]: any } -- 엿듣는 창의 일(멈출 때 돌려 놓는다)
	for id, st in state.quests or {} do
		if st.done then
			self.doneSet[id] = true
		end
	end
	return self
end

-- ---------- 손(키) ----------
function Bot:hold(action: string, on: boolean)
	if on and not self.held[action] then
		self.held[action] = true
		Input.press(action)
	elseif not on and self.held[action] then
		self.held[action] = nil
		Input.release(action)
	end
end
-- 한 장만 누른다(다음 장에 떼고, 게임이 읽지 않았으면 버린다 — 남은 「누른 순간」이 나중에 엉뚱한 문을 지나지 않게)
function Bot:tap(action: string)
	Input.release(action)
	Input.press(action)
	self.taps[action] = true
end
function Bot:releaseAll()
	for a in self.held do
		Input.release(a)
	end
	table.clear(self.held)
end
function Bot:every(name: string, gap: number): boolean
	if self.t - (self.every_[name] or -999) >= gap then
		self.every_[name] = self.t
		return true
	end
	return false
end

-- ---------- 적기 ----------
function Bot:line(text: string)
	table.insert(self.lines, ("%d:%02d %s"):format(math.floor(self.t / 60), math.floor(self.t % 60), text))
	while #self.lines > Bot.TUNE.lines do
		table.remove(self.lines, 1)
	end
	print("[디버그 AI] " .. text)
end
-- 이상한 것: 같은 갈래 · 같은 맵은 한 줄(센다). 처음 나온 것만 출력 창에 노란 줄
function Bot:issue(kind: string, detail: string)
	local key = kind .. " @" .. baseOf(self.state.sceneKey or "?")
	local rec = self.issues[key]
	if not rec then
		rec = { n = 0, kind = kind, scene = baseOf(self.state.sceneKey or "?"), first = detail, at = self.t, doing = self.doing }
		self.issues[key] = rec
		table.insert(self.order, key)
		warn(("[디버그 AI] 이상한 것: %s — %s · %s · 하던 일: %s"):format(kind, sceneName(self.state.sceneKey or "?"), detail, self.doing))
	end
	rec.n += 1
	rec.last = detail
end
function Bot:issueCount(): number
	return #self.order
end
-- 한눈에(판 · 시험 · 멈출 때 출력 창)
function Bot:report(): string
	local s = self.stats
	local out = {
		("디버그 AI %s · %d분 %d초 · 처치 %d · 퀘스트 완료 %d · 레벨업 %d · 들른 맵 %d · 쓰러짐 %d"):format(BotSpec.MODES[self.mode] or self.mode, math.floor(self.t / 60), math.floor(self.t % 60), s.kills, s.quests, s.levels, s.maps, s.deaths),
		("이상한 것 %d가지"):format(#self.order),
	}
	if s.lost > 0 then
		local names = {}
		for key in self.lostList do
			table.insert(names, questName(key))
		end
		table.sort(names)
		table.insert(out, 2, ("세 번 쓰러져 미룬 퀘스트 %d개(AI가 이기지 못함 — 피하기가 서툴다): %s"):format(s.lost, table.concat(names, " · ")))
	end
	if s.bagFull > 0 then
		-- 게임은 맞게 막았다(보상이 가방에 들어가지 않는다 — 사람이면 가방을 비운다). AI는 가방을 비우지 않아 그 퀘스트를 미뤘다
		table.insert(out, 2, ("가방이 가득 차 돌려주지 못하고 미룬 퀘스트 %d번(게임은 맞게 막음 — AI는 가방을 비우지 않는다)"):format(s.bagFull))
	end
	for _, key in self.order do
		local r = self.issues[key]
		table.insert(out, ("  · %s ×%d — %s · %s"):format(r.kind, r.n, sceneName(r.scene), r.first))
	end
	local ss = self.slotHand and self.slotHand.stats
	if ss and (ss.placed + ss.spAuto + ss.apAuto + ss.presses) > 0 then
		table.insert(out, ("퀵슬롯: 놓음 %d · 스킬 찍기 %d · 능력치 찍기 %d · 칸의 키 %d번(아무 일 없던 것 %d%s)"):format(ss.placed, ss.spAuto, ss.apAuto, ss.presses, ss.fails, if ss.fails > 0 then " — " .. self.slotHand:failText() else ""))
		table.insert(out, "  칸: " .. self.slotHand:slotText())
		if ss.equipped + ss.dismantled > 0 then
			table.insert(out, ("장비: 장착 %d · 분해 %d(가방의 단추로)"):format(ss.equipped, ss.dismantled))
		end
	end
	local ts = self.townHand and self.townHand.stats
	if ts and (ts.bought + ts.tries) > 0 then
		table.insert(out, ("마을: 물약 %d개 삼 · 강화 %d번 누름(성공 %d)"):format(ts.bought, ts.tries, ts.enhanced))
	end
	local bs = self.bossHand and self.bossHand.stats
	if bs and (bs.dodges + bs.jumps + bs.hitsIn + bs.hitsOut) > 0 then
		table.insert(out, ("보스: 장판 걸어 피함 %d · 이동기로 빠짐 %d · 뛰어 넘음 %d · 경고 보고 뜀 %d · 맞음(장판 안 %d · 장판 밖 %d)"):format(bs.dodges, bs.dashes or 0, bs.jumps, bs.hops or 0, bs.hitsIn, bs.hitsOut))
		if next(bs.hitBy) then
			table.insert(out, "  맞은 때 보스의 패턴: " .. self.bossHand:hitText())
		end
		for mod, what in bs.gim do
			local list = {}
			for w in what do
				table.insert(list, w)
			end
			table.sort(list)
			table.insert(out, ("  기믹 %s: %s"):format(mod, table.concat(list, " · ")))
		end
	end
	if #self.results > 0 then
		table.insert(out, ("콘텐츠 %d가지:"):format(#self.results))
		for _, j in self.results do
			table.insert(out, ("  - %s(%s) — %s · %d초"):format(j.name, j.id, j.result, j.secs))
		end
	end
	return table.concat(out, "\n")
end

-- ---------- 보는 것 ----------
function Bot:mobList()
	local out = {}
	local mv = self.state.mobs
	if mv and mv.mobs then
		for id, m in mv.mobs do
			if m.state ~= "gone" and m.state ~= "dead" and m.info and (self.mobSkip[id] or 0) <= self.t then
				local def = COMBAT.mobs[m.info.kind]
				table.insert(out, { id = id, kind = m.info.kind, x = m.x, y = m.info.y, hp = m.hp, state = m.state, boss = def ~= nil and def.story ~= nil })
			end
		end
	end
	return out
end
local function nearest(list, x: number, y: number, kind: string?)
	local best, bd = nil, math.huge
	for _, m in list do
		if kind == nil or m.kind == kind then
			local d = math.abs(m.x - x) + math.abs(m.y - y) * 2
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

-- 들어온 곳으로만 나가는 방(개인 연무장 — 문의 행선지가 "@home")인가
local function homeExit(scene): boolean
	for _, p in scene.portals or {} do
		if p.to == "@home" then
			return true
		end
	end
	return false
end

-- 이상한 것을 잰다(장마다)
function Bot:watch(dt: number)
	local st = self.state
	local b = st.body
	local key = st.sceneKey
	local scene = SCENES.scenes[baseOf(key)]
	if key ~= self.scene then
		self.scene, self.sceneAt = key, self.t
		if scene and not homeExit(scene) then
			self.outside = baseOf(key) -- 마지막으로 선 「보통 맵」(들어온 곳으로만 나가는 방에서는 여기서부터 길을 셈한다)
		end
		self.anchorX, self.lastX = nil, nil
		self.stillT, self.wallT = 0, 0
		table.clear(self.flipsAt)
		self.plan = nil
		self:line("맵: " .. sceneName(key))
	end
	-- 레벨 · 퀘스트
	local me = st.me
	if me and self.level and me.level > self.level then
		self.stats.levels += me.level - self.level
		self:line(("레벨 %d"):format(me.level))
	end
	self.level = me and me.level or self.level
	for id, q in st.quests or {} do
		if q.done and not self.doneSet[id] then
			self.doneSet[id] = true
			self.stats.quests += 1
			self:line("퀘스트 완료 " .. questName(id))
		end
	end
	if not scene or st.busy or st.dead then
		self.lastX = nil
		return
	end
	-- 한 장에 멀리(문 · 기술 · 서버가 되돌린 것이 아닌데): 맵을 막 바꾼 1초 · 기술을 누른 1초는 빼고(순보 · 섬영처럼 몸을 옮기는 기술 — 2026-12-14 S746: 2~4차 기술을 쓰게 되어 불씨 길에서 65점)
	if self.lastX and not st.skill and self.t - self.skillAt > 1 and self.t - (self.sceneAt or 0) > 1 and self.t - (self.movedAt or -10) > 1 and math.abs(b.x - self.lastX) + math.abs(b.y - self.lastY) > Bot.TUNE.jumpBig then
		self:issue("한 장에 멀리 옮겨짐", ("(%d, %d) → (%d, %d)"):format(self.lastX, self.lastY, b.x, b.y))
	end
	self.lastX, self.lastY = b.x, b.y
	-- 벽 속(0.5초 넘게)
	if P.solidBox(scene, b.x, b.y) then
		self.wallT += dt
		if self.wallT > 0.5 then
			self:issue("몸이 벽 속", ("(%d, %d)"):format(b.x, b.y))
			self.wallT = -5
		end
	elseif self.wallT > 0 then
		self.wallT = 0
	end
	-- 맵 밖
	if b.x < -T or b.x > scene.w * T + T or b.y > scene.h * T + 2 * T then
		if self:every("out", 3) then
			self:issue("맵 밖", ("(%d, %d) · 맵 %d×%d점"):format(b.x, b.y, scene.w * T, scene.h * T))
		end
	end
	-- 움직이려는데 못 움직인다(가로로 16점 · 세로로 40점 안 — 제자리에서 뛰기만 하는 것도 센다)
	local trying = self.wantsMove or self.plan ~= nil
	if not trying or not self.anchorX or math.abs(b.x - self.anchorX) > 16 or math.abs(b.y - (self.anchorY or b.y)) > 40 then
		self.anchorX, self.anchorY, self.stillT = b.x, b.y, 0
		self.stuckSaid = nil
	else
		self.stillT += dt
		if self.stillT > Bot.TUNE.stuck and not self.stuckSaid then
			self.stuckSaid = true
			self:issue("같은 자리에서 못 움직임", ("(%d, %d) %d초 · %s"):format(b.x, b.y, Bot.TUNE.stuck, self.doing))
		end
	end
	-- 싸우지 않고 길만 찾는 시간(맵 · 목표가 그대로인 동안 — 문과 간이 포탈 사이를 도는 것처럼 움직이기는 하는데 닿지 못한다)
	if not trying or self.wanderScene ~= key or self.wanderGoal ~= self.goalKey then
		self.wanderScene, self.wanderGoal, self.wanderSince = key, self.goalKey, self.t
	elseif self.goalKey and self.t - self.wanderSince > Bot.TUNE.wander then
		self:issue("한 맵에서 길을 못 찾고 맴돎", ("%s · %d초 · 지금 (%d, %d) · %s"):format(questName(self.goalKey), Bot.TUNE.wander, b.x, b.y, self.doing))
		self:giveUp(self.goalKey)
		self.wanderSince = self.t
	end
end

-- ---------- 고르기 ----------
-- 지금 할 퀘스트(돌려줄 것 → 하는 것 → 받을 것): 길찾기가 가리킬 수 있는 것만 · 포기한 것은 빼고
function Bot:questKey(): string?
	local st = self.state
	local book, level = st.quests or {}, st.me.level
	local active = Quests.active(book)
	for pass = 1, 2 do
		for _, id in active do
			if not self.skip[id] and (pass == 2 or Quests.state(book, level, id) == "ready") and Navi.target(id, book, level, st.daily) then
				return id
			end
		end
	end
	for _, id in Quests.listOpen(book, level) do
		if not self.skip[id] and Quests.state(book, level, id) == "open" and Navi.target(id, book, level, st.daily) then
			return id
		end
	end
	return nil
end

local function signature(book, id: string): string
	local q = book[id]
	if not q then
		return "-"
	end
	local parts = { tostring(q.done) }
	for i = 1, 12 do
		parts[#parts + 1] = tostring(q.c and q.c[i] or 0)
	end
	return table.concat(parts, ",")
end

-- 길찾기 화살표를 따라 그 줄(퀘스트 · "map:<장면>")로
function Bot:toKey(key: string, label: string)
	local st = self.state
	st.navi = key -- 머리 위 화살표도 같은 것을 가리킨다(사람이 알리미의 화살표 단추를 누른 것처럼)
	local fx, fy, on = Navi.footing(st.sceneKey, st.body)
	if fx == nil then
		return { dir = "keep" }
	end
	Navi.prepare(st.sceneKey, 12)
	local mobs = self:mobList()
	local arrow = Navi.arrow(key, st.sceneKey, fx, fy :: number, st.quests, st.me.level, st.daily, mobs, on)
	if not arrow then
		return { dir = "lost" }
	end
	self.doing = ("%s → %s"):format(label, arrow.dir)
	if arrow.what == "here" then
		return { dir = "none", here = true } -- (배 · 비행선의 갑판: 닿기를 기다린다)
	end
	if arrow.what == "mob" and arrow.dir == "none" then
		return { dir = "fight", mob = nearest(mobs, arrow.x, arrow.y, nil) }
	end
	return { dir = arrow.dir, edge = arrow.edge }
end

-- 이 맵에서 가장 가까운 몬스터를 잡는다
function Bot:hunt(label: string)
	local st = self.state
	local mobs = self:mobList()
	local b = st.body
	local m = nearest(mobs, b.x, b.y, nil)
	if not m then
		self.doing = label .. " — 몬스터를 기다림"
		return { dir = "none" }
	end
	local fx, fy, on = Navi.footing(st.sceneKey, b)
	if fx == nil then
		return { dir = "keep" }
	end
	Navi.prepare(st.sceneKey, 12)
	local target = { scene = baseOf(st.sceneKey), kind = "hunt", mob = m.kind, only = true }
	local arrow = Navi.arrowTo(target, st.sceneKey, fx, fy :: number, st.quests, mobs, on)
	if not arrow then
		return { dir = "fight", mob = m }
	end
	self.doing = ("%s → %s"):format(label, arrow.dir)
	if arrow.dir == "none" then
		return { dir = "fight", mob = nearest(mobs, arrow.x, arrow.y, nil) or m }
	end
	return { dir = arrow.dir, edge = arrow.edge }
end

-- 할 것이 없을 때: 내 레벨에 맞는 사냥터로 가서 잡는다(퀘스트가 없을 때 · 콘텐츠를 다 돌았을 때 — 한 곳)
function Bot:goHunt(why: string)
	local place = self:huntPlace()
	if place and baseOf(self.state.sceneKey) ~= place then
		self.goalKey = "map:" .. place
		return self:toKey(self.goalKey, why .. " — 사냥터로 " .. sceneName(place))
	end
	return self:hunt(why .. " — 사냥")
end

-- 내 레벨에 맞는 사냥터: 몬스터 레벨이 내 레벨 + 2를 넘지 않는 가장 높은 맵(같으면 가까운 것) — 레벨이 바뀔 때만 다시 고른다
function Bot:huntPlace(): string?
	local st = self.state
	local level = st.me.level
	if self.placeLv == level and self.place and not self.skip["map:" .. self.place] then
		return self.place
	end
	local cur = baseOf(st.sceneKey)
	local here = SCENES.scenes[cur]
	if here and homeExit(here) and self.outside then
		cur = self.outside
	end
	local best, bestLv, bestLen = nil, -1, math.huge
	for key, sc in SCENES.scenes do
		if typeof(key) == "string" and not string.find(key, "#", 1, true) and sc.mobs and #sc.mobs > 0 and not (sc.rift or sc.dungeon or sc.jail or sc.tut or sc.race or sc.vista or sc.story or sc.rest or sc.dojo) and not (sc.bosses and #sc.bosses > 0) and not self.skip["map:" .. key] then
			local lv = 0
			for _, m in sc.mobs do
				lv = math.max(lv, m.lv or 0)
			end
			if lv <= level + 2 and lv >= bestLv - 2 then
				local path = Navi.path(cur, key, st.quests)
				if path and (lv > bestLv + 2 or #path < bestLen) then
					best, bestLv, bestLen = key, lv, #path
				end
			end
		end
	end
	self.place, self.placeLv = best, level
	if best then
		self:line(("사냥터: %s(몬스터 Lv.%d)"):format(sceneName(best), bestLv))
	end
	return best
end

-- 갈 수 있는 맵을 모두(가까운 것부터) — 맵마다 잠깐 싸우고 다음 맵으로
function Bot:tour()
	local st = self.state
	local cur = baseOf(st.sceneKey)
	if not self.visited[cur] then
		self.visited[cur] = self.t
		self.stats.maps += 1
		self.tourGoal = nil
	end
	if self.t - self.visited[cur] < Bot.TUNE.tourStay then
		return self:hunt("맵 돌기(잠깐 사냥)")
	end
	if not self.tourGoal or self.visited[self.tourGoal] or self.skip["map:" .. self.tourGoal] then
		local best, bl = nil, math.huge
		local here = SCENES.scenes[cur]
		local from = if here and homeExit(here) and self.outside then self.outside else cur -- (연무장 안: 들어온 맵에서부터 — 길찾기는 「밖으로」 문을 가리킨다)
		for key, sc in SCENES.scenes do
			-- (던전 · 토벌의 방은 문 앞의 창으로 들어간다 — 「콘텐츠」가 한다. 감옥 · 꿈 · 달리기 판 · 풍경도 걸어 들어가는 맵이 아니다)
			local walkIn = not (sc.rift or sc.dungeon or sc.jail or sc.tut or sc.race or sc.vista)
			if typeof(key) == "string" and walkIn and not string.find(key, "#", 1, true) and not self.visited[key] and not self.skip["map:" .. key] then
				local path = Navi.path(from, key, st.quests)
				if path and #path < bl then
					best, bl = key, #path
				end
			end
		end
		self.tourGoal = best
		if best then
			self:line("다음 맵: " .. sceneName(best))
		end
	end
	if not self.tourGoal then
		if self:every("tourDone", 60) then
			self:line(("갈 수 있는 맵을 모두 돌았다(%d곳)"):format(self.stats.maps))
		end
		return self:hunt("맵 돌기 끝 — 사냥")
	end
	self.goalKey = "map:" .. self.tourGoal
	return self:toKey(self.goalKey, "맵 돌기 " .. sceneName(self.tourGoal))
end

-- ---------- 콘텐츠(던전 · 토벌 · 주간 보스 — 2026-12-13 S745) ----------
--  사용자 2026-12-13: "디버그 ai로 전지역 전컨탠츠 탐색하고 문제찾아서고쳐"
--  사람이 하는 그대로: 그 문(던전 · 보스) · 토벌대장 앞까지 길찾기로 걸어가 ↑ → 뜬 창의 「입장」과 같은 일(창의 ctx.riftDo · ctx.weekDo) → 안에서 싸운다 → 끝나 돌아오면 다음 것.
--  들어갈 수 있는 것만 고른다(퀘스트 · 레벨 — 오늘 · 이번 주에 이미 했는가 · 아직 출현하지 않았는가는 서버의 거절로 안다). 결과 = 보상(서버의 RiftPay · WeekPay) · 쓰러짐 · 거절의 까닭
local function doorAt(scene: string, field: string, id: string, x: number?, y: number?): (number?, number?)
	local sc = SCENES.scenes[scene]
	if not sc then
		return nil, nil
	end
	for _, p in sc.portals or {} do
		if p[field] == id then
			return p.x, p.y
		end
	end
	if x then
		return x, y or sc.spawn.y
	end
	return nil, nil
end
function Bot:contentJobs()
	local st = self.state
	local book, level = st.quests or {}, st.me.level
	local jobs = {}
	-- 마을 일(물약 사기 · 강화 — 사람은 사냥 · 보스 전에 한다: botTown.luau)
	if self.townHand then
		for _, j in self.townHand:jobs() do
			table.insert(jobs, j)
		end
	end
	-- 의자 · 눈길 질주(2026-12-18 S799): 마을에서(잡화 상인의 마을까지 걸어간다) — 의자는 가진 것이 있을 때 · 눈길 질주는 창이 「기간」을 알려 준다
	local hereSc = SCENES.scenes[baseOf(st.sceneKey or "")]
	local shopScene, shopNpc = BotTown.npcScene("shop", hereSc and hereSc.region)
	if shopScene then
		local cv = st.cash
		if cv == nil or (cv.chairs and #cv.chairs > 0) then
			table.insert(jobs, { kind = "chair", id = "chair", name = "의자에 앉기", scene = shopScene, npc = shopNpc, win = "bag" })
		end
		table.insert(jobs, { kind = "race", id = "race", name = "눈길 질주", scene = shopScene, npc = shopNpc, win = "race" })
	end
	-- 일일 의뢰(게시판마다 — 열리는 레벨부터)
	local boards = {}
	for region, board in Daily.DATA.boards do
		if level >= math.max(Daily.FROM, board.from or 0) then
			table.insert(boards, { region = region, board = board })
		end
	end
	table.sort(boards, function(a, b)
		return (a.board.from or 0) < (b.board.from or 0)
	end)
	for _, e in boards do
		table.insert(jobs, { kind = "daily", id = "daily_" .. e.region, region = e.region, name = "일일 의뢰 " .. tostring(e.board.name) .. "(" .. e.region .. ")", scene = e.board.scene, npc = e.board.npc, win = "daily" })
	end
	for _, t in Rift.DUNGEON.tiers do
		local q = book[t.quest]
		if q and q.done and level >= t.lv and level <= t.lvMax and t.door then
			local x, y = doorAt(t.door.scene, "dungeon", t.id, t.door.x, t.door.y)
			if x then
				table.insert(jobs, { kind = "dungeon", id = t.id, name = t.name, scene = t.door.scene, x = x, y = y, win = "dungeon" })
			end
		end
	end
	local top = nil
	for _, t in Rift.DATA.tiers do
		if level >= t.lv then
			top = t
		end
	end
	if top then
		table.insert(jobs, { kind = "rift", id = top.id, name = top.name, scene = Rift.DATA.scene, npc = Rift.DATA.npc, win = "rift" })
	end
	for _, b in Weekly.DATA.bosses do
		local q = book[b.quest]
		if q and q.done and b.door then
			-- 보스 하나는 한 주에 한 번(보통 · 하드 어느 것이든): 하드가 있고 self.weekMode == "hard"면 하드, 아니면 보통
			local want = if self.weekMode == "hard" and b.hard and level >= b.hard.need then "hard" else "normal"
			for _, mode in { want } do
				local m = b[mode]
				if m and level >= m.need then
					local x, y = doorAt(b.door.scene, "weekly", b.id, b.door.x, nil)
					if x then
						table.insert(jobs, { kind = "week", id = b.id, mode = mode, name = tostring(b.name) .. (if mode == "hard" then " 하드" else ""), scene = b.door.scene, x = x, y = y, win = "weekly" })
					end
				end
			end
		end
	end
	-- 하나만(시험 · 판에서 고른 것 — 콘텐츠의 id: 보스 id · 던전 · 토벌 · daily_지역): 그것만 한다(기믹을 하나씩 볼 때 — 2026-12-14 S746)
	if self.only then
		local picked = {}
		for _, j in jobs do
			if j.id == self.only then
				table.insert(picked, j)
			end
		end
		jobs = picked
	end
	return jobs
end

-- 콘텐츠 하나를 끝낸다(결과를 적는다)
function Bot:endJob(result: string)
	local job = self.job
	if not job then
		return
	end
	job.result = result
	job.secs = if job.inAt then math.floor(self.t - job.inAt) else 0
	if Windows.isOpen(job.win) then
		Windows.close(job.win) -- (거절된 창이 남으면 다음 것을 그 창으로 묻게 된다 — 문 앞이 아니라고 거절)
	end
	table.insert(self.results, job)
	self:line(("콘텐츠 %s — %s(%d초)"):format(job.name, result, job.secs))
	self.job = nil
	self.goalKey = nil
end

-- 일일 의뢰 하나의 게시판: 게시판 앞에서 ↑ → 창에서 받을 것은 받고 · 다 한 것은 돌려준다 → 하는 중인 의뢰는 길찾기(daily:지역:번호)로 가서 잡는다 → 다 하면 게시판으로
function Bot:dailyJob(job)
	local st = self.state
	local view = st.daily and st.daily.boards and st.daily.boards[job.region]
	local tasks = view and view.tasks
	if job.pressed and Windows.isOpen("daily") then
		self.doing = "일일 의뢰 — 게시판"
		if not tasks or job.busy or (job.waitTill or 0) > self.t then
			return { dir = "none" } -- (서버의 의뢰 · 답을 기다린다)
		end
		local todo = {}
		for i, t in tasks do
			if t.st == Daily.OPEN then
				table.insert(todo, { "accept", i })
			elseif t.st == Daily.ON and Daily.isReady(t) then
				table.insert(todo, { "turn", i })
			end
		end
		if #todo == 0 then
			Windows.close("daily")
			job.pressed = false
			return { dir = "none" }
		end
		-- 창의 단추를 사람처럼 하나씩(0.35초 간격 — 「받기」 · 「보상」 · 위의 줄부터). 그 전(S745)에는 창 뒤의 일(ctx.dailyDo)을 바로 불렀다 — 단추가 가려지거나 꺼져도 몰랐다
		if not self:every("dailyBtn", 0.35) then
			return { dir = "none" }
		end
		local W = Daily.WORDS
		local want = if todo[1][1] == "accept" then W.accept else W.turn
		local ok, why = Finger.press(want)
		if not ok then
			ok, why = Finger.press(if want == W.accept then W.turn else W.accept)
		end
		if ok then
			if todo[1][1] == "turn" then
				job.turned = (job.turned or 0) + 1
			else
				job.taken = (job.taken or 0) + 1
			end
			job.waitTill = self.t + 0.3 -- (서버의 답 · 창이 다시 그려지기를 잠깐 기다린다)
		else
			job.btnFail = (job.btnFail or 0) + 1
			if job.btnFail >= 3 then
				self:issue("창의 단추를 누를 수 없음", ("일일 의뢰 「%s」 — %s"):format(want, tostring(why)))
				Windows.close("daily")
				self:endJob("단추를 누르지 못함")
			end
		end
		return { dir = "none" }
	end
	if job.busy then
		return { dir = "none" }
	end
	if tasks then
		local open, on = 0, 0
		-- 아직 잡는 중인 것부터(다 잡은 것은 마지막에 한꺼번에 돌려준다 — 사람처럼)
		local order = {}
		for i, t in tasks do
			table.insert(order, i)
		end
		table.sort(order, function(a, b)
			local ra, rb = Daily.isReady(tasks[a]), Daily.isReady(tasks[b])
			if ra ~= rb then
				return rb
			end
			return a < b
		end)
		for _, i in order do
			local t = tasks[i]
			if t.st == Daily.OPEN then
				open += 1
			elseif t.st == Daily.ON then
				on += 1
				local key = Navi.dailyKey(job.region, i)
				if not self.skip[key] then
					self.goalKey = key
					local intent = self:toKey(key, ("일일 의뢰 %s %d/%d"):format(tostring(t.mob), t.have or 0, t.n or 0))
					if intent.here then
						return intent
					elseif intent.dir == "enter" or intent.dir == "none" then
						job.pressed = baseOf(st.sceneKey) == job.scene
						intent = { dir = "enter" }
					end
					return intent
				end
			end
		end
		if on == 0 and (open == 0 or (job.taken or 0) > 0) then
			self:endJob(if (job.turned or 0) > 0 then ("의뢰 %d개 돌려줌"):format(job.turned) else (if open == 0 then "오늘 할 의뢰 없음" else "받지 못함"))
			return { dir = "none" }
		end
	end
	-- 게시판으로(받으러)
	local fx, fy, on = Navi.footing(st.sceneKey, st.body)
	if fx == nil then
		return { dir = "keep" }
	end
	Navi.prepare(st.sceneKey, 12)
	local arrow = Navi.arrowTo({ scene = job.scene, kind = "npc", npc = job.npc }, st.sceneKey, fx, fy :: number, st.quests, self:mobList(), on)
	if not arrow then
		return { dir = "lost" }
	end
	self.doing = ("%s → %s"):format(job.name, arrow.dir)
	if arrow.what == "here" then
		return { dir = "none" }
	end
	if arrow.dir == "none" or arrow.dir == "enter" then
		job.pressed = baseOf(st.sceneKey) == job.scene
		return { dir = "enter" }
	end
	return { dir = arrow.dir, edge = arrow.edge }
end

-- 그 콘텐츠의 창에서 들어가는 단추들(차례로 — 사람이 누르는 그대로). 한 장에 하나씩 · 0.35초 간격
function Bot:entrySteps(job)
	if job.kind == "week" then
		local WD = Weekly.DATA
		return { { text = WD.modes[job.mode].name }, { text = WD.words.kindClear }, { text = WD.words.solo, final = true } }
	elseif job.kind == "dungeon" then
		return { { text = Rift.DUNGEON.words.solo, final = true } }
	end
	-- 토벌: 단계마다 한 줄 — 그 단계의 줄(위에서 몇째)의 [입장]
	local row = 1
	for i, t in Rift.DATA.tiers do
		if t.id == job.id then
			row = i
		end
	end
	return { { text = Rift.DATA.words.enter, row = row, final = true } }
end
function Bot:enterByButtons(job)
	if not self:every("entry", 0.35) then
		return
	end
	job.stepI = (job.stepI or 0) + 1
	local stepDef = self:entrySteps(job)[job.stepI]
	if not stepDef then
		return
	end
	local e = nil
	if stepDef.row then
		local all = {}
		for _, b in Finger.buttons() do
			if b.text == stepDef.text then
				table.insert(all, b)
			end
		end
		table.sort(all, function(a, b)
			return a.y < b.y
		end)
		e = all[stepDef.row]
	else
		e = Finger.find(stepDef.text)
	end
	local ok, why = Finger.tap(e)
	if not ok then
		-- 창은 열렸는데 그 단추를 누를 수 없다(없음 · 흐림 · 덮임): 사람도 못 누른다 — 적고 그 콘텐츠는 그만둔다
		self:issue("창의 단추를 누를 수 없음", ("%s 「%s」 — %s"):format(job.name, stepDef.text, tostring(why)))
		job.asked, job.askedAt = true, self.t
		job.res = { ok = false, why = "단추 「" .. stepDef.text .. "」 " .. tostring(why) }
		return
	end
	self:line(("누름: 「%s」 (%s)"):format(stepDef.text, job.name))
	if stepDef.final then
		job.asked, job.askedAt = true, self.t
		self.answers.enter = nil
		job.waitAnswer = true
	end
end

-- ---------- 마을에서 하는 일(2026-12-18 S799): 눈길 질주 · 의자 ----------
-- 마을까지 걷는다(잡화 상인 곁 — 길찾기 화살표) → 닿으면 그 일. 문 · 주민 앞의 ↑는 누르지 않는다(상점 창이 열린다)
function Bot:townJob(job)
	local st = self.state
	local RaceView = require(script.Parent.raceView)
	if job.started or RaceView.active() or Town.is(baseOf(st.sceneKey or "")) then
		job.started = true
		if job.kind == "race" then
			return self:raceJob(job, RaceView)
		end
		return self:chairJob(job)
	end
	local fx, fy, on = Navi.footing(st.sceneKey, st.body)
	if fx == nil then
		return { dir = "keep" }
	end
	Navi.prepare(st.sceneKey, 12)
	local arrow = Navi.arrowTo({ scene = job.scene, kind = "npc", npc = job.npc }, st.sceneKey, fx, fy :: number, st.quests, self:mobList(), on)
	if not arrow then
		return { dir = "lost" }
	end
	self.doing = ("%s → 마을 %s"):format(job.name, arrow.dir)
	if arrow.what == "here" or arrow.dir == "none" then
		return { dir = "none" }
	end
	return { dir = arrow.dir, edge = arrow.edge }
end

-- 눈길 질주: 창 「race」(이벤트 창의 배너가 여는 창 — 사람처럼 연다) → 「달리기」 → 화면 가득 판 → 잘 뛰는 사람의 손(Race.pilot · 기록은 사람의 누름과 같은 줄) → 결과판.
--  적는 것: 제대로 달린 판을 서버가 받지 않음(까닭) · 화면의 점수 ≠ 서버의 점수(서버는 누른 기록으로 다시 달려 본다 — 둘의 셈이 갈라지면 점수가 다르다) · 판이 끝나지 않음
function Bot:raceJob(job, RaceView)
	local st = self.state
	local W = Race.WORDS
	if RaceView.active() then
		local R = RaceView.state()
		if not R then
			return { dir = "none" }
		end
		if not job.mem then
			job.mem, job.runAt = {}, self.t
			RaceView.pilot = function(rs)
				return Race.pilot(rs, job.mem)
			end
			self:line("눈길 질주 — 달린다(잘 뛰는 사람의 손)")
		end
		self.doing = ("눈길 질주 — %s · %dm · 점수 %d"):format(tostring(R.phase), Race.meters(R.st), Race.score(R.st))
		if R.phase == "result" then
			RaceView.pilot = nil
			local mine = Race.score(R.st)
			local result
			if R.err then
				self:issue("눈길 질주 기록을 서버가 받지 않음", ("%s — 화면 %dm · 점수 %d"):format(tostring(R.err), Race.meters(R.st), mine))
				result = "서버가 받지 않음: " .. tostring(R.err)
			elseif R.res then
				if R.res.score ~= mine or R.res.m ~= Race.meters(R.st) then
					self:issue("눈길 질주 점수가 화면과 서버가 다름", ("화면 %dm · %d점 / 서버 %sm · %s점"):format(Race.meters(R.st), mine, tostring(R.res.m), tostring(R.res.score)))
				end
				result = ("%sm · %s점 · 눈꽃 %s%s · 끝 %s"):format(tostring(R.res.m), tostring(R.res.score), tostring(R.res.coin), if R.res.cut then " (" .. tostring(R.res.cut) .. ")" else "", tostring(R.st.over))
			else
				result = "결과 없음"
			end
			RaceView.close()
			self:endJob(result)
			return { dir = "none" }
		end
		if self.t - job.runAt > (Race.DATA.limit or 180) + 30 then
			self:issue("눈길 질주가 끝나지 않음", ("%d초 · %s"):format(math.floor(self.t - job.runAt), tostring(R.phase)))
			RaceView.pilot = nil
			RaceView.close()
			self:endJob("끝나지 않음")
		end
		return { dir = "none" }
	end
	if job.mem then -- (달리던 판이 결과 전에 닫혔다)
		RaceView.pilot = nil
		self:issue("눈길 질주 판이 결과 전에 닫힘", tostring(job.name))
		self:endJob("판이 닫힘")
		return { dir = "none" }
	end
	if not Windows.isOpen("race") then
		job.opens = (job.opens or 0) + 1
		if job.opens > 3 then
			self:issue("창이 열리지 않음", "눈길 질주(race)")
			self:endJob("창이 열리지 않음")
			return { dir = "none" }
		end
		Windows.open("race")
		job.openAt = self.t
		return { dir = "none" }
	end
	local v = st.race
	if not v then
		if self.t - (job.openAt or self.t) > 6 then
			self:issue("창의 판이 오지 않음", "눈길 질주 — 서버의 Race view")
			Windows.close("race")
			self:endJob("판이 오지 않음")
		end
		return { dir = "none" }
	end
	if not v.on then
		Windows.close("race")
		self:endJob("이벤트 기간이 아님")
		return { dir = "none" }
	end
	if not self:every("raceBtn", 0.5) then
		return { dir = "none" }
	end
	local ok, why = Finger.press(W.run, { win = "race" })
	if not ok then
		job.btnFail = (job.btnFail or 0) + 1
		if job.btnFail >= 3 then
			self:issue("창의 단추를 누를 수 없음", ("눈길 질주 「%s」 — %s"):format(tostring(W.run), tostring(why)))
			Windows.close("race")
			self:endJob("단추를 누르지 못함")
		end
	end
	return { dir = "none" }
end

-- 의자: 가방(I) → 「캐시」 탭 → 의자 칸 → 「의자에 앉기」 → 화면에 의자가 펴지고 영웅이 그 위에 선다 · 서버의 사람 목록에도 → 걸으면 일어난다.
--  적는 것: 단추를 누를 수 없음 · 앉았는데 화면에 의자 · 앉은 자리가 없음 · 서버가 의자를 모름 · 걸었는데 일어나지 않음
function Bot:chairJob(job)
	local st = self.state
	local W = CHAIR.words
	local v = st.cash
	job.i = job.i or 1
	local function fail(kind: string, text: string, result: string)
		self:issue(kind, "의자 — " .. text)
		Windows.close("bag")
		self:endJob(result)
		return { dir = "none" }
	end
	if job.i == 1 then -- 가방을 연다
		if not Windows.isOpen("bag") then
			if (job.tries or 0) >= 3 then
				return fail("창이 열리지 않음", "가방(I)", "가방이 열리지 않음")
			end
			job.tries = (job.tries or 0) + 1
			self:tap("win:bag")
			return { dir = "none" }
		end
		job.i, job.tries = 2, 0
		return { dir = "none" }
	elseif job.i == 2 then -- 「캐시」 탭
		if not self:every("chairBtn", 0.35) then
			return { dir = "none" }
		end
		local ok, why = Finger.press(BMW.bagTab, { win = "bag" })
		if not ok then
			return fail("창의 단추를 누를 수 없음", ("가방 「%s」 탭 — %s"):format(tostring(BMW.bagTab), tostring(why)), "탭을 누르지 못함")
		end
		job.i, job.at = 3, self.t
		return { dir = "none" }
	elseif job.i == 3 then -- 가진 의자(만화 액자 · 전광판이 아닌 것부터 — 대사 칸을 거치지 않게) · 그 칸의 차례 = 가방 캐시 탭의 줄(펫 · 탈것 · 무기 · 데미지 스킨 · 말풍선 · 이름표 · 의자)
		if not v then
			if self.t - job.at > 6 then
				return fail("창의 판이 오지 않음", "가방 캐시 탭의 꾸밈(Cash view)", "꾸밈이 오지 않음")
			end
			return { dir = "none" }
		end
		local chairs = v.chairs or {}
		if #chairs == 0 then
			Windows.close("bag")
			self:endJob("가진 의자가 없음")
			return { dir = "none" }
		end
		local pickK = 1
		for k, id in chairs do
			local plain = true
			for _, c in CHAIR.list do
				if c.id == id and (c.comic or c.board) then
					plain = false
				end
			end
			if plain then
				pickK = k
				break
			end
		end
		local before = 0
		for _, key in { "pets", "mounts", "wskins", "horns", "dskins", "bubbles", "ntags" } do
			before += #(v[key] or {})
		end
		job.cell, job.id = before + pickK, chairs[pickK]
		job.i = 4
		return { dir = "none" }
	elseif job.i == 4 then -- 그 칸을 누른다(아래 줄이면 굴려서)
		if not self:every("chairBtn", 0.35) then
			return { dir = "none" }
		end
		local e = Finger.find(nil, { name = "Hit", attr = { "bagSlot", job.cell }, win = "bag" })
		if not e and not job.rolled then
			job.rolled = true
			Finger.reveal(function(d)
				return d:GetAttribute("bagSlot") == job.cell
			end)
			return { dir = "none" }
		end
		local ok, why = Finger.tap(e)
		if not ok then
			return fail("창의 단추를 누를 수 없음", ("가방 캐시 탭의 %d째 칸(%s) — %s"):format(job.cell, tostring(job.id), tostring(why)), "칸을 누르지 못함")
		end
		job.i = 5
		return { dir = "none" }
	elseif job.i == 5 then -- 상세 판의 「의자에 앉기」
		if not self:every("chairBtn", 0.35) then
			return { dir = "none" }
		end
		local ok, why = Finger.press(W.sit)
		if not ok then
			return fail("창의 단추를 누를 수 없음", ("「%s」(%s) — %s"):format(W.sit, tostring(job.id), tostring(why)), "단추를 누르지 못함")
		end
		job.i, job.at = 6, self.t
		return { dir = "none" }
	elseif job.i == 6 then -- 앉았나: 화면(내 의자 · 의자 그림 · 앉은 자리) · 서버(사람 목록의 의자)
		local mine = st.myChair and st.myChair()
		local cv = st.chairs
		local view = cv and cv.views and cv.views[st.myId]
		local rec = cv and cv.recs and cv.recs[st.myId]
		if mine == job.id and view and rec and st.seatX ~= nil then
			if not (view.sprite and view.sprite.label and view.sprite.label.Visible) then
				return fail("앉았는데 화면에 의자가 없음", tostring(job.id), "의자 그림이 안 보임")
			end
			Windows.close("bag")
			self:line(("의자에 앉음: %s · 자리 %d,%d"):format(tostring(job.id), math.floor(st.seatX), math.floor(st.seatY or 0)))
			job.i, job.at = 7, self.t
			return { dir = "none" }
		end
		if self.t - job.at > 4 then
			return fail("의자에 앉지 못함", ("%s · 화면 %s · 그림 %s · 서버 %s · 자리 %s"):format(tostring(job.id), tostring(mine), tostring(view ~= nil), tostring(rec ~= nil), tostring(st.seatX)), "앉지 못함")
		end
		return { dir = "none" }
	elseif job.i == 7 then -- 2초 앉아 있다가 걷는다
		if self.t - job.at < 2 then
			return { dir = "none" }
		end
		job.i, job.at = 8, self.t
		return { dir = "right" }
	elseif job.i == 8 then -- 걸었다 → 화면은 곧바로 · 서버(사람 목록)는 곧 일어난 것으로
		local mine = st.myChair and st.myChair()
		local rec = st.chairs and st.chairs.recs and st.chairs.recs[st.myId]
		if mine == nil and rec == nil and st.seatX == nil then
			self:endJob("앉음 · 걸어서 일어남(" .. tostring(job.id) .. ")")
			return { dir = "none" }
		end
		if self.t - job.at > 4 then
			return fail("걸었는데 의자에서 일어나지 않음", ("화면 %s · 서버 %s · 자리 %s"):format(tostring(mine), tostring(rec ~= nil), tostring(st.seatX)), "일어나지 않음")
		end
		return { dir = if self.t - job.at < 0.5 then "right" else "none" }
	end
	return { dir = "none" }
end

function Bot:content()
	local st = self.state
	-- 「입장」의 서버 답(창의 그 일을 엿들은 것)
	if self.job and self.job.waitAnswer and self.answers.enter then
		self.job.res = self.answers.enter
		self.job.waitAnswer = nil
		self.answers.enter = nil
	end
	if not self.jobs then
		self.jobs, self.jobI = self:contentJobs(), 0
		self:line(("콘텐츠 %d가지: Lv.%d"):format(#self.jobs, st.me.level))
	end
	local key = st.sceneKey or ""
	local inside = string.find(key, "#", 1, true) ~= nil
	local job = self.job
	if job and inside and job.asked then
		if not job.inAt then
			job.inAt, job.deaths0 = self.t, self.stats.deaths
			self:line("들어감: " .. job.name .. " — " .. sceneName(key))
		end
		self.goalKey = "content:" .. job.id
		-- (보상을 받은 뒤의 보상의 방 · 쓰러졌다 다시 선 것은 빼고 — AI가 이기지 못한 것은 결과에 「쓰러져 나옴」으로 적는다: 2026-12-13 S745)
		if self.t - job.inAt > Bot.TUNE.contentMax and not job.long and not job.paid and self.stats.deaths == job.deaths0 then
			job.long = true
			self:issue("콘텐츠가 끝나지 않음", ("%s %d초 · 맵 %s"):format(job.name, Bot.TUNE.contentMax, key))
		end
		return self:hunt(job.name)
	end
	if job and job.inAt then -- 안에 있다가 나왔다
		self:endJob(if job.paid then "보상 받음" elseif self.stats.deaths > job.deaths0 then "쓰러져 나옴" else "보상 없이 나옴")
		job = nil
	end
	if job and self.skip["content:" .. job.id] then
		self:endJob("포기(길)")
		job = nil
	end
	if job and job.res and not job.res.ok then
		-- 아직 깨어나지 않은 보스(용암 거인 — 「출현까지 02:13」): 사람처럼 문 앞에서 기다렸다가 다시 누른다(10분 안이면 · 한 번)
		local mm, ss = string.match(tostring(job.res.why), "(%d+):(%d%d)")
		local wait = if mm then tonumber(mm) * 60 + tonumber(ss) else nil
		if wait and wait <= 600 and not job.waited then
			job.waited = true
			job.retryAt = self.t + wait + 2
			job.res, job.asked, job.askedAt, job.waitAnswer, job.stepI, job.pressed = nil, nil, nil, nil, nil, false
			Windows.close(job.win)
			self:line(("%s — 깨어나기를 기다림 %d초"):format(job.name, wait))
		else
			self:endJob("들어가지 못함: " .. tostring(job.res.why))
			job = nil
		end
	end
	if job and job.res and job.res.ok and self.t - job.askedAt > 15 then
		self:issue("들어간다더니 들어가지 않음", ("%s · 지금 %s"):format(job.name, key))
		self:endJob("들어가지 않음")
		job = nil
	end
	if not job then
		self.jobI += 1
		job = self.jobs[self.jobI]
		self.job = job
		if not job then
			if self:every("contentDone", 60) then
				self:line(("콘텐츠를 모두 돌았다(%d가지)"):format(#self.results))
			end
			return self:goHunt("콘텐츠 끝")
		end
		job.since = self.t
		self:line("다음 콘텐츠: " .. job.name)
	end
	self.goalKey = "content:" .. job.id
	if job.kind == "daily" then
		return self:dailyJob(job)
	elseif job.kind == "race" or job.kind == "chair" then
		return self:townJob(job)
	end
	if job.retryAt and self.t < job.retryAt then
		self.doing = ("콘텐츠 %s — 깨어나기를 기다림 %d초"):format(job.name, math.ceil(job.retryAt - self.t))
		return { dir = "none" }
	end
	-- 그 문 · 토벌대장 앞에서 ↑로 연 창이 떴다: 「입장」(창의 단추와 같은 일 — 서버에 묻는 동안 기다린다)
	if not job.pressed and Windows.isOpen(job.win) then
		Windows.close(job.win) -- (앞의 것이 남긴 창)
	end
	-- 마을 일: 주민 앞에서 ↑로 연 창(상점 · 대장장이)의 단추를 마을 손이 누른다(botTown.luau)
	if job.errand and job.pressed and Windows.isOpen(job.win) then
		self.doing = job.name .. " — 창의 단추"
		local done, problem = self.townHand:work(job)
		if done then
			if problem then
				self:issue(done, problem)
			end
			Windows.close(job.win)
			Windows.close("bag")
			self:endJob(done)
		end
		return { dir = "none" }
	end
	if job.errand and job.pressed and not Windows.isOpen(job.win) then
		-- ↑를 눌렀는데 창이 열리지 않는다(말이 먼저 열린 것은 talk가 넘긴다): 몇 번 해 보고 적는다
		job.ups = (job.ups or 0) + 1
		if job.ups > 240 then
			self:issue("주민 앞에서 ↑를 눌러도 창이 열리지 않음", ("%s — %s의 %s"):format(job.name, sceneName(job.scene), tostring(job.npc)))
			self:endJob("창이 열리지 않음")
			return { dir = "none" }
		end
	end
	-- (사람처럼 창의 단추를 차례로 누른다 — 주간 보스: [노말 · 하드] → [격파] → [혼자 입장] · 던전: [혼자 입장] · 토벌: 그 줄의 [입장].
	--  누른 단추가 서버에 물은 답은 창의 그 일(ctx.weekDo · riftDo)을 엿들어 안다 — Bot:spy · 2026-12-14 S746. 전에는 그 일을 바로 불렀다)
	if job.pressed and Windows.isOpen(job.win) then
		if not job.asked then
			self:enterByButtons(job)
		end
		self.doing = "콘텐츠 " .. job.name .. " — 입장"
		return { dir = "none" }
	end
	if job.asked and not job.res then
		return { dir = "none" } -- (서버의 답을 기다린다)
	end
	local fx, fy, on = Navi.footing(st.sceneKey, st.body)
	if fx == nil then
		return { dir = "keep" }
	end
	Navi.prepare(st.sceneKey, 12)
	local target = if job.npc then { scene = job.scene, kind = "npc", npc = job.npc } else { scene = job.scene, kind = "spot", x = job.x, y = job.y }
	local arrow = Navi.arrowTo(target, st.sceneKey, fx, fy :: number, st.quests, self:mobList(), on)
	if not arrow then
		return { dir = "lost" }
	end
	self.doing = ("콘텐츠 %s → %s"):format(job.name, arrow.dir)
	if arrow.what == "here" then
		return { dir = "none" } -- (배 · 비행선 위: 닿기를 기다린다)
	end
	if arrow.dir == "none" or arrow.dir == "enter" then
		job.pressed = baseOf(st.sceneKey) == job.scene
		return { dir = "enter" }
	end
	return { dir = arrow.dir, edge = arrow.edge }
end

function Bot:decide()
	local st = self.state
	self.goalKey = nil
	if self.mode == "quest" then
		local key = self:questKey()
		if key then
			self.goalKey = key
			local sig = signature(st.quests or {}, key)
			if key ~= self.questId or sig ~= self.questSig then
				if key ~= self.questId then
					self:line("퀘스트 " .. questName(key) .. " — " .. Quests.state(st.quests or {}, st.me.level, key))
				end
				self.questId, self.questSig, self.questAt = key, sig, self.t
				if key ~= self.lostKey then
					self.lostKey, self.lostDeaths = key, self.stats.deaths
				end
			elseif self.stats.deaths > (self.questDeaths or 0) and key == self.lostKey then
				-- 쓰러졌다(이야기 보스 · 센 몬스터 — AI는 잘 피하지 못한다): 진행이 멈춘 것으로 치지 않는다. 같은 퀘스트에서 세 번 쓰러지면 미룬다(게임 결함이 아니라 AI가 이기지 못한 것 — 보고에 따로)
				self.questDeaths, self.questAt = self.stats.deaths, self.t
				if self.stats.deaths - (self.lostDeaths or 0) >= 3 then
					self.stats.lost += 1
					self.lostList[key] = true
					self:line("이기지 못해 미룸: " .. questName(key))
					self:giveUp(key)
					return { dir = "none" }
				end
			elseif self.t - self.questAt > Bot.TUNE.questStall then
				self:issue("퀘스트가 오래 진행되지 않음", ("%s %d초 · %s"):format(questName(key), Bot.TUNE.questStall, sig))
				self:giveUp(key)
				return { dir = "none" }
			end
			return self:toKey(key, "퀘스트 " .. questName(key))
		end
		-- 받을 퀘스트가 없다(다음 퀘스트는 레벨이 더 있어야 — 사냥으로 올리는 구간): 사람처럼 내 레벨에 맞는 사냥터로 가서 잡는다.
		--  전에는 그 자리(마을 · 포구 — 몬스터가 없다)에서 「몬스터를 기다림」으로 서 있었다(2026-12-13 S745 — 3지역 Lv.65 · 4지역 Lv.105에서 50분 넘게)
		return self:goHunt("할 퀘스트가 없다")
	elseif self.mode == "tour" then
		return self:tour()
	elseif self.mode == "content" then
		return self:content()
	end
	return self:hunt("사냥")
end

-- 그 목표를 그만둔다(퀘스트 · 맵)
function Bot:giveUp(key: string?)
	if key then
		self.skip[key] = true
		self:line("포기: " .. questName(key))
		if self.state.navi == key then
			self.state.navi = nil
		end
	end
	self.questId, self.tourGoal = nil, nil
	self.anchorX, self.stillT, self.wantsMove = nil, 0, false
end

-- ---------- 움직이기 ----------
function Bot:startPlan(move)
	self.plan = { kind = move.kind, jump = move.jump == true, down = move.down == true, double = move.double == true, dir = move.dir or 0, hold = move.hold or 0, tall = move.tall == true, t = 0, started = false }
end
function Bot:endPlan()
	self.plan = nil
	self:hold("down", false)
	self:hold("jump", false)
	self:hold("left", false)
	self:hold("right", false)
end
function Bot:runPlan(dt: number)
	local p = self.plan
	local b = self.state.body
	if not p.started then
		p.started = true
		if p.down then
			self:hold("down", true)
		end
		if p.jump or p.down then
			self:tap("jump")
		end
		if p.tall then
			self:hold("jump", true)
		end
		self:hold("left", p.dir < 0 and p.hold > 0)
		self:hold("right", p.dir > 0 and p.hold > 0)
		return
	end
	p.t += dt
	local want = if p.t < p.hold then p.dir else 0
	self:hold("left", want < 0)
	self:hold("right", want > 0)
	if not b.ground then
		p.left = true
	end
	if p.double and p.left and not p.doubled and not b.ground and (b.vy or 0) >= 0 then
		p.doubled = true
		self:tap("jump")
	end
	if p.down and p.t > 0.25 then
		self:hold("down", false)
	end
	if (p.left and b.ground) or p.t > 3.5 or (not p.left and p.t > 0.4 and (p.jump or p.down)) then
		self:endPlan()
	end
end

function Bot:walk(side: string, edge: any?)
	self.entering = false
	self:hold("left", side == "left")
	self:hold("right", side == "right")
	-- 옆 화살표인데 그 길이 건너뛰는 길이면(naviMesh.luau sideAt — 「그쪽으로 걸어가 벽 · 발판 끝에서 뛰면 닿는다」): 다음 한 장에 발판을 벗어나거나 벽에 막히는 자리에서
	--  그 길의 발판에 닿는 뜀으로 뛴다(사람이 하는 그대로 — 시험 39의 「화살표만 보고 가는 사람」과 같은 셈). 전에는 끝에서 그냥 떨어져
	--  은달 항구(ct) (1100, 304) ↔ (1147, 352)를 맴돌았다(2026-12-13 S744 — 리븐 씨앗 41 「금서고의 검은 문」)
	local b0 = self.state.body
	if edge and edge.kind == "jump" and b0.ground and edge.to then
		local st = self.state
		local scene = SCENES.scenes[baseOf(st.sceneKey)]
		local mx = if side == "left" then -1 else 1
		if scene then
			local probe = table.clone(b0)
			P.step(scene, probe, { mx = mx, jump = false, down = false }, 1 / 60)
			local here = Mesh.standing(st.sceneKey, b0.x, b0.y)
			if not probe.ground or probe.x == b0.x or Mesh.standing(st.sceneKey, probe.x, probe.y) ~= here then
				local to = Mesh.of(st.sceneKey).surfaces[edge.to]
				for _, mv in Mesh.takeoffs(edge, mx) do
					local lx, ly = Mesh.try(scene, b0.x, b0.y, mv)
					if lx and Mesh.standing(st.sceneKey, lx, ly) == to then
						self:startPlan(mv)
						self:runPlan(0) -- 이 장에 바로 뛴다(다음 장이면 이미 발판을 벗어나 공중에서 뛰게 된다 — 2단 점프를 거기서 써 버린다)
						return
					end
				end
			end
		end
	end
	-- 좌우가 자주 바뀐다(길찾기가 오락가락) — 바뀐 때마다 그때의 자리 · 하던 일을 적어 둔다(왜 바뀌었는지 보이게 · 2026-12-14 S746)
	if self.lastSide and self.lastSide ~= side then
		table.insert(self.flipsAt, self.t)
		table.insert(self.flipLog, ("%.1f초 %d,%d %s(%s)"):format(self.t, self.state.body.x, self.state.body.y, if side == "left" then "←" else "→", self.doing))
		while self.flipsAt[1] and self.t - self.flipsAt[1] > Bot.TUNE.flipWin do
			table.remove(self.flipsAt, 1)
		end
		while #self.flipLog > #self.flipsAt do
			table.remove(self.flipLog, 1)
		end
		if #self.flipsAt >= Bot.TUNE.flips then
			self:issue("화살표가 좌우로 오락가락", ("(%d, %d) %d초에 %d번 · %s"):format(self.state.body.x, self.state.body.y, Bot.TUNE.flipWin, #self.flipsAt, self.doing))
			Bot.say("[디버그 AI] 오락가락한 걸음: " .. table.concat(self.flipLog, " / "))
			table.clear(self.flipsAt)
			table.clear(self.flipLog)
		end
	end
	self.lastSide = side
	-- 땅에서 그쪽으로 누르는데 그대로다(벽 · 턱): 그쪽으로 뛰어 본다(2단을 번갈아)
	local b = self.state.body
	if b.ground then
		if self.walkX and math.abs(b.x - self.walkX) < 0.2 then
			self.walkStill = (self.walkStill or 0) + 1
		else
			self.walkStill = 0
		end
		self.walkX = b.x
		if self.walkStill > 15 then
			self.walkStill = 0
			self.hops = (self.hops or 0) + 1
			self:startPlan({ kind = "jump", jump = true, double = self.hops % 2 == 0, dir = if side == "left" then -1 else 1, hold = 0.46 })
		end
	end
end

function Bot:act(intent, dt: number)
	local st = self.state
	local d = intent.dir
	local b = st.body
	local scene = SCENES.scenes[baseOf(st.sceneKey)]
	if d ~= "enter" then
		self.entering = false
	end
	if d == "fight" and intent.mob then
		self:fight(intent.mob, dt, intent.stay)
	elseif d == "cast" and intent.skill then
		-- 그 기술 하나(보스 손 — 각성기처럼 아껴 둔 것): 그쪽을 보고 누른다
		self:hold("left", false)
		self:hold("right", false)
		local face = if intent.mob and intent.mob.x < b.x then -1 else 1
		if intent.mob and st.dir ~= face then
			self:tap(if face < 0 then "left" else "right")
		end
		local key = self.slotHand and self.slotHand:actionOf(intent.skill)
		if key then
			self:tap(key)
			self:line("기술: " .. tostring(intent.skill))
		elseif self:every("castMissing", 5) then
			self:issue("그 기술이 퀵슬롯에 없어 쓰지 못함", tostring(intent.skill))
		end
	elseif d == "dash" then
		-- 이동기로 장판에서 빠진다(보스 손): 그쪽으로 돌아서 있으면 누르고, 아니면 이 장은 돌아서기만
		local side = if intent.side < 0 then "left" else "right"
		self:hold("left", side == "left")
		self:hold("right", side == "right")
		if st.dir == intent.side and (st.cds[intent.skill] or 0) <= st.clock then
			self:tap("skill:" .. intent.skill)
			if self.bossHand then
				self.bossHand.stats.dashes = (self.bossHand.stats.dashes or 0) + 1
			end
		end
	elseif d == "jump" then
		-- 장판 · 물결을 뛰어 넘는다(보스 손이 때를 잰다 — double = 꼭대기에서 한 번 더)
		self:hold("left", false)
		self:hold("right", false)
		if b.ground then
			self:startPlan({ kind = "jump", jump = true, double = intent.double == true, dir = 0, hold = 0 })
			self:runPlan(0)
		end
	elseif (d == "left" or d == "right") and intent.dodge then
		-- 장판에서 걸어 나간다(보스 손 — 길찾기 화살표가 아니므로 좌우 바뀜을 세지 않는다)
		self:hold("left", d == "left")
		self:hold("right", d == "right")
	elseif d == "left" or d == "right" then
		self:walk(d, intent.edge)
	elseif d == "up" then
		self:hold("left", false)
		self:hold("right", false)
		local edge = intent.edge
		if scene and P.ladderAt(scene, b.x, b.y) then
			self:hold("up", true) -- 사다리: ↑를 누르고 있으면 오른다
		elseif edge and edge.lift then
			-- 바람 기둥: 땅에 선 채로는 실리지 않는다 — 뛰어 들어가면 실어 올린다(시험 279의 「화살표만 보고 가는 사람」과 같은 손. 전에는 서서 기다려
			--  바람개비 마을 · 구름 징검다리 · 떠도는 바위섬에서 「위」 앞에 멈춰 있었다 — 2026-12-13 S745 10지역 퀘스트 60분)
			if b.ground and not b.lift and self:every("lift", 0.5) then
				self:tap("jump")
			end
		elseif edge and (edge.kind == "jump" or edge.kind == "hop") then
			self:startPlan(Mesh.moveOf(edge))
		elseif b.ground then
			self.hops = (self.hops or 0) + 1
			self:startPlan({ kind = "jump", jump = true, double = self.hops % 2 == 0, dir = 0, hold = 0 })
		end
	elseif d == "down" then
		self:hold("left", false)
		self:hold("right", false)
		if b.ground then
			-- 그 길의 움직임 그대로(하단 점프 + 그쪽을 누른 채 — 화살표 「↓」가 약속한 것: naviMesh.luau Mesh.arrowDir가 그것으로 닿는지 보고 띄운다)
			self:startPlan(if intent.edge and intent.edge.kind == "drop" then Mesh.moveOf(intent.edge) else { kind = "drop", down = true, dir = 0, hold = 0 })
		end
	elseif d == "enter" then
		self:hold("left", false)
		self:hold("right", false)
		self.entering = true
		if b.ground and self:every("enter", 0.6) then
			self:tap("up")
		end
	elseif d == "lost" then
		self:hold("left", false)
		self:hold("right", false)
		local key = self.goalKey
		self:issue("갈 길이 없음", ("%s · (%d, %d)"):format(questName(key), b.x, b.y))
		self:giveUp(key)
	elseif d ~= "keep" then
		self:hold("left", false)
		self:hold("right", false)
	end
	if d ~= "up" and d ~= "keep" then
		self:hold("up", false) -- (keep = 공중 · 사다리 위: 길을 다시 셈하지 않는 동안은 누르던 것 그대로 — 사다리에서 ↑를 놓으면 그 자리에 멈춘다)
	end
end

-- 그 직업의 사냥기 · 보스기 가운데 배웠고 다시 쓸 수 있는 것(돌아가며)
function Bot:nextSkill(): string?
	local st = self.state
	if self.skillsFor ~= st.who then
		local list = {}
		for id, def in COMBAT.skills do
			if def.who == st.who and (def.type == "mob" or def.type == "boss") then
				table.insert(list, { id = id, mob = def.type == "mob" })
			end
		end
		if #list == 0 then -- (사냥기 · 보스기가 따로 없는 직업 — 궁수: 1차의 평타 하나로 싸운다 · 2026-12-23 S845. 그 평타는 판정 상자 목록 COMBAT.skills가 아니라 묶음 목록 COMBAT.cast에 있다)
			for id, def in COMBAT.cast do
				if def.who == st.who and def.type == "attack" and (def.job or 1) == 1 and (def.cd or 0) == 0 then
					table.insert(list, { id = id, mob = true })
				end
			end
		end
		table.sort(list, function(a, b)
			if a.mob ~= b.mob then
				return a.mob
			end
			return a.id < b.id
		end)
		self.skills, self.skillsFor = list, st.who
	end
	local list, me = self.skills, st.me
	if #list == 0 or not me or not me.skills then
		return nil
	end
	for _ = 1, #list do
		self.skillI = self.skillI % #list + 1
		local s = list[self.skillI]
		local toggled = false
		pcall(function()
			toggled = KitSim.isToggle({ class = st.who, skills = me.skills }, s.id)
		end)
		if (me.skills[s.id] or 0) > 0 and (st.cds[s.id] or 0) <= st.clock and not toggled then
			return s.id
		end
	end
	return nil
end

function Bot:fight(mob, dt: number, stay: boolean?)
	local st = self.state
	local b = st.body
	local dx = mob.x - b.x
	self.entering = false
	if stay then
		-- 이 자리에서 친다(기믹 자리 · 발판 위 — 다가가지 않는다): 그쪽을 보고 기술만
		self:hold("left", false)
		self:hold("right", false)
		local face = if dx < 0 then -1 else 1
		if math.abs(dx) > 6 and st.dir ~= face and not st.skill then
			self:tap(if face < 0 then "left" else "right")
			return
		end
		self:useSkill(true)
		return
	end
	-- 때리는데 체력이 그대로다(닿지 않는다): 그 몬스터는 잠깐 건너뛴다
	if mob.id ~= self.fightId or mob.hp ~= self.fightHp then
		self.fightId, self.fightHp, self.fightSince = mob.id, mob.hp, self.t
	elseif self.t - self.fightSince > Bot.TUNE.mobStall then
		self.mobSkip[mob.id] = self.t + Bot.TUNE.mobSkip
		self.fightId = nil
		self:line(("닿지 않는 몬스터를 건너뜀(%s · %d, %d)"):format(tostring(mob.kind), mob.x, mob.y))
		return
	end
	-- 멀거나 다른 높이(위 · 아래 발판 · 사이에 턱): 발판 길로 간다(화살표와 같은 셈 — 그 몬스터의 발판까지 가는 첫 걸음)
	if (math.abs(mob.y - b.y) > Bot.TUNE.level or math.abs(dx) > Bot.TUNE.reach) and b.ground and Mesh.ready(st.sceneKey) then
		local edge = Mesh.route(st.sceneKey, b.x, b.y, mob.x, mob.y)
		if edge and edge ~= "same" then
			local dir = Mesh.arrowDir(st.sceneKey, b.x, b.y, edge, Navi.TAKE_NEAR)
			self.doing = ("몬스터의 발판으로 → %s"):format(dir)
			self.wantsMove = true
			self:act({ dir = dir, edge = edge }, dt)
			return
		end
	end
	if math.abs(dx) > Bot.TUNE.reach then
		self:hold("left", dx < 0)
		self:hold("right", dx > 0)
		return
	end
	-- (보스의 예고는 보스 손(botBoss.luau)이 칠해진 장판을 보고 먼저 피한다 — 여기 오면 지금 선 자리는 안전하다 · 2026-12-14 S746.
	--  그 전 S745: 체력이 절반 아래면 예고마다 0.9초 물러서기만 했다 — 장판의 자리를 보지 않았다)
	self:hold("left", false)
	self:hold("right", false)
	local face = if dx < 0 then -1 else 1
	if math.abs(dx) > 6 and st.dir ~= face and not st.skill then
		self:tap(if face < 0 then "left" else "right")
		return
	end
	self:useSkill()
end

-- 기술 하나를 쓴다: 퀵슬롯의 키(botSlots.luau — 버프 · 공격의 차례) · 칸에 쓸 것이 없으면 1차 기술의 키
function Bot:useSkill(stay: boolean?)
	local st = self.state
	if st.skill or self.t - self.skillAt < Bot.TUNE.skillGap then
		return
	end
	local hand = self.slotHand
	if hand then
		local _, lead, mod = nil, nil, nil
		if self.bossHand then
			_, lead, mod = self.bossHand:boss()
		end
		local id = hand:pick(lead ~= nil, mod, stay)
		if id and hand:press(id) then
			self.skillAt = self.t
			return
		end
	end
	if stay and hand then
		return -- (자리를 지키는 동안은 잰 기술만 — 1차 기술의 키도 아직 몸을 옮기는지 모른다)
	end
	if hand and self.bossHand and self.bossHand:strikeIn() then
		return -- (보스가 예고하는 동안은 퀵슬롯 손이 고른 것만 — 1차 기술의 키로 메우면 묶여 피하지 못한다)
	end
	local id = self:nextSkill()
	if id then
		self.skillAt = self.t
		self:tap("skill:" .. id)
	end
end

-- 주우러 갈 것: 내가 주울 수 있고(내 것 · 가방에 들어간다 — 화면의 Z와 같은 셈) 같은 높이에서 가까운 것
function Bot:dropToWalk()
	local st = self.state
	local fx = st.fx
	if not fx or not fx.drops then
		return nil, nil
	end
	local b = st.body
	-- 쫓던 것은 발판 길에서 잠깐 높이가 벌어져도(내려갔다 다시 오르는 길) 그대로 쫓는다 — 사람도 그렇다(2026-12-14 S746 디버그 AI가 찾음:
	--  빛나는 연못(r2a3) (269, 160)에서 그 발판으로 가는 길이 → 아래(308, 192)로 내려서자 높이가 24점을 넘어 줍기를 놓고 퀘스트 화살표 ←로 돌아오기를 되풀이했다)
	local chase = self.dropId and fx.drops[self.dropId]
	if chase and not self.dropSkip[self.dropId] and math.abs(chase.x - b.x) < Bot.TUNE.dropReach and Effects.mine(chase, st.myId, fx.now or 0) and Effects.fits(chase, st.bag) then
		return chase, self.dropId
	end
	local best, bestId, bd = nil, nil, Bot.TUNE.dropReach
	for id, d in fx.drops do
		local dx = math.abs(d.x - b.x)
		if dx < bd and math.abs(d.y - b.y) <= 24 and not self.dropSkip[id] and Effects.mine(d, st.myId, fx.now or 0) and Effects.fits(d, st.bag) then
			best, bestId, bd = d, id, dx
		end
	end
	return best, bestId
end

-- ---------- 대화 · 장면 · 쓰러짐 · 창 ----------
function Bot:talk()
	local st = self.state
	local npc = Talk.npc
	self.doing = "대화 " .. tostring(npc.name or npc.id)
	if not self:every("talk", Bot.TUNE.talkGap) then
		return
	end
	if Talk.inMenu() then
		local here = SCENES.scenes[st.sceneKey]
		local at = Quests.atNpc(st.quests or {}, st.me.level, npc.id, here and here.region, here and here.also)
		local menu = Quests.talkMenu(at, Talk.LINES) or {}
		local want = nil
		for i, m in menu do
			if m.kind == "ready" and not self.skip[m.id] then
				want = i
				break
			end
		end
		if not want then
			for i, m in menu do
				if m.kind == "offer" and not self.skip[m.id] then
					want = i
					break
				end
			end
		end
		if not want then
			Talk.close()
		elseif Talk.menuSelected() ~= want then
			self:tap("down")
		else
			self:tap("up")
		end
		return
	end
	-- 같은 장이 오래 그대로면(묻는 장 — 「탑승」 단추로만 넘어간다): 그 단추
	local sig = tostring(npc.id) .. ":" .. tostring(Talk.index)
	if sig ~= self.talkSig then
		self.talkSig, self.talkSince = sig, self.t
	end
	if self.t - (self.talkSince or self.t) > 1.2 then
		self.talkSince = self.t
		Talk.accept()
		return
	end
	self:tap("up")
end

function Bot:closeWindows()
	if self.slotHand and self.slotHand.chore then
		return -- (퀵슬롯 손이 스킬 · 능력치 · 가방 창으로 일하는 중 — 뛰는 중이라 그 일이 잠깐 멈춘 장에 닫으면 「골랐는데 반짝이지 않음」이 된다: 2026-12-14)
	end
	local keep = self.job and not self.job.asked and self.job.win -- (콘텐츠의 「입장」을 누를 창은 닫지 않는다)
	local keepBag = self.job and self.job.errand -- (마을 일: 상점 · 대장장이 창은 가방과 짝이다)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) and w.id ~= keep and not (keepBag and w.id == "bag") then
			self:line("창 닫기: " .. tostring(w.id))
			Windows.close(w.id)
		end
	end
end

-- ---------- 한 장 ----------
-- 화면 코드의 걸음(boot.luau step)이 키를 읽기 전에 부른다
function Bot:step(dt: number)
	if not self.on then
		return
	end
	self.t += dt
	for a in self.taps do
		Input.take(a)
		if not self.held[a] then
			Input.release(a)
		end
	end
	table.clear(self.taps)
	local st = self.state
	if not st.me or not st.body then
		return
	end
	self:watch(dt)
	if self.slotHand then
		self.slotHand:observe()
	end
	-- 블랙박스는 한 장의 맨 앞에서 적는다(앞 장에 한 것 — 보스 손까지 가지 않고 끝난 장(줍기 · 뛰는 중 · 바쁨 …)도 「하던 일」로 보이게)
	if self.bossHand then
		self.bossHand:record(self.bossIntent)
		self.bossIntent = nil
	end
	if st.dead or st.busy or CineView.active() or Talk.npc then
		self.anchorX, self.stillT, self.entering, self.wantsMove = nil, 0, false, false -- 움직이지 않는 게 맞는 동안은 「막힘」 · 「맴돎」을 세지 않는다
	end
	if st.dead then
		self:releaseAll()
		self.plan = nil
		self.doing = "쓰러짐"
		if not self.deadSeen then
			self.deadSeen = true
			self.stats.deaths += 1
			self:line("쓰러짐 — " .. sceneName(st.sceneKey))
			-- 보스전이면 블랙박스(쓰러지기 전 몇 초 — 0.1초마다 나 · 보스 · 장판 · 하려던 것)를 출력 창에
			local box = self.bossHand and self.bossHand:dump()
			if box and #box > 0 then
				Bot.say("[디버그 AI] 쓰러지기 직전(0.1초마다 — 나 | 보스 | 내 자리의 장판 | 하려던 것):")
				for _, l in box do
					Bot.say("    " .. l)
				end
			end
		end
		if DeathBox.shown() and self:every("revive", 2) then
			Net.FireServer("Return") -- 「마을로 돌아갈까요?」 상자의 단추와 같은 것
		end
		return
	end
	self.deadSeen = false
	if st.busy then
		self:releaseAll()
		self.plan = nil
		self.doing = "바쁨(서버의 일)"
		return
	end
	if CineView.active() then
		self:releaseAll()
		self.doing = "장면 넘기기"
		if self:every("cine", 0.3) then
			self:tap("up")
		end
		return
	end
	if Talk.npc then
		self:releaseAll()
		self.plan = nil
		self:talk()
		return
	end
	-- 창 일(스킬 · 능력치 찍기 · 퀵슬롯에 놓기 — botSlots.luau): 한가할 때 사람처럼 창을 열어 고친다. 하는 동안은 서서 기다린다
	if self.slotHand and not self.plan then
		local boss = self.bossHand and self.bossHand:boss() ~= nil
		if self.slotHand:busy(boss == true) then
			self:hold("left", false)
			self:hold("right", false)
			return
		end
	end
	if Windows.anyOpen() and self:every("windows", 1) then
		self:closeWindows()
	end
	local me, b = st.me, st.body
	-- 물약: 체력이 35% 아래 — 보스전에서는 그 보스의 가장 큰 한 방 + 10%보다 낮으면(한 방에 60%를 깎는 보스에게 40%로 버티다 쓰러졌다 — 2026-12-14 검은 뿔 블랙박스)
	local potionAt = Bot.TUNE.potion
	local big = self.bossHand and self.bossHand.bigHit
	if big and self.bossHand:boss() then
		potionAt = math.clamp(big + 0.1, Bot.TUNE.potion, 0.85)
	end
	if me.hp and me.maxHp and me.hp < me.maxHp * potionAt and self:every("potion", 1) then
		self:tap("potion")
	end
	if st.fx and self:every("pick", 0.2) then
		local id, fits = st.fx:dropNear(b.x, b.y, RULES.pickup, st.myId, st.bag)
		if id and fits then
			self:tap("pickup")
		end
	end
	if self.plan then
		self.doing = ("뛰는 중(%s)"):format(tostring(self.plan.kind))
		self:runPlan(dt)
		return
	end
	-- 떨어진 것: 주우러 간다(모으기 퀘스트의 것도 — 펫이 없어도). 하나를 dropChase초 넘게 쫓으면 그것은 버린다
	if b.ground then
		local d, id = self:dropToWalk()
		if d then
			if id ~= self.dropId then
				self.dropId, self.dropSince = id, self.t
			elseif self.t - self.dropSince > Bot.TUNE.dropChase then
				self.dropSkip[id] = true
			end
			self.doing = "줍기"
			self.wantsMove, self.entering = false, false
			local far = math.abs(d.x - b.x) > RULES.pickup * 0.6
			-- 다른 발판(한 칸 높은 턱 위 · 아래)에 떨어졌으면 발판 길로(몬스터에게 가는 것과 같은 셈). 전에는 그쪽으로 누르기만 해서 턱 앞에 서 있었다
			--  (2026-12-13 S744 — 무니 씨앗 56 · 성당 앞뜰(r2c1) (59, 176): 장부의 낱장이 (80~98, 160)에 쌓이는데 「삼백 년 치 장부」가 3분 동안 0장)
			if far and Mesh.ready(st.sceneKey) then
				local edge = Mesh.route(st.sceneKey, b.x, b.y, d.x, d.y)
				if edge and edge ~= "same" then
					local dir = Mesh.arrowDir(st.sceneKey, b.x, b.y, edge, Navi.TAKE_NEAR)
					self.doing = ("줍기 — 그 발판으로 → %s"):format(dir)
					self:act({ dir = dir, edge = edge }, dt)
					return
				end
			end
			self:hold("left", far and d.x < b.x)
			self:hold("right", far and d.x > b.x)
			if not far then
				self:tap("pickup")
			end
			return
		end
	end
	-- 오래 막혔다: 목표를 그만둔다(퀘스트 · 맵) — 그 전에는 반대로 뛰어 본다
	if self.stillT > Bot.TUNE.giveUp then
		self:issue("오래 막혀 목표를 포기", ("%s · (%d, %d)"):format(questName(self.goalKey), b.x, b.y))
		self:giveUp(self.goalKey)
		return
	elseif self.stillT > Bot.TUNE.stuck and self:every("unstick", 2) then
		local side = if (self.hops or 0) % 2 == 0 then -1 else 1
		self.hops = (self.hops or 0) + 1
		self:startPlan({ kind = "jump", jump = true, double = true, dir = side, hold = 0.32 })
		return
	end
	local intent = self:decide()
	-- 보스전: 보스 손이 할 것이 있으면 그것(장판 피하기 · 기믹 — 콘텐츠 · 퀘스트의 셈은 위 decide가 그대로 한다)
	if self.bossHand then
		local bi = self.bossHand:step()
		self.bossIntent = bi
		if bi then
			intent = bi
			self.goalKey = self.goalKey -- (그대로)
		end
	end
	self.intent = intent
	local d = intent.dir
	self.wantsMove = d == "left" or d == "right" or d == "up" or d == "down" or d == "enter" or (d == "keep" and self.wantsMove == true)
	self:act(intent, dt)
end

-- ---------- 판(Studio에서만) ----------
local function label(parent: Instance, name: string, x: number, y: number, w: number, h: number, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.Font = Enum.Font.SourceSans
	t.TextSize = size
	t.TextColor3 = Color3.fromRGB(235, 240, 255)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.TextWrapped = true
	t.Text = ""
	t.Parent = parent
	return t
end
local function button(parent: Instance, name: string, text: string, x: number, w: number, fn: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Position = UDim2.fromOffset(x, 4)
	b.Size = UDim2.fromOffset(w, 22)
	b.BackgroundColor3 = Color3.fromRGB(52, 60, 92)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 15
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = text
	b.Parent = parent
	b.Activated:Connect(fn)
	return b
end

function Bot:makePanel()
	local player = Players.LocalPlayer
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "LuneBotPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Parent = pg
	local frame = Instance.new("Frame")
	frame.Name = "Panel"
	frame.Position = UDim2.fromOffset(8, 150)
	frame.Size = UDim2.fromOffset(440, 236)
	frame.BackgroundColor3 = Color3.fromRGB(12, 14, 26)
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.Parent = gui
	local x = 6
	for _, mode in BotSpec.ORDER do
		button(frame, "Mode_" .. mode, BotSpec.MODES[mode], x, 70, function()
			self:setMode(mode)
		end)
		x += 74
	end
	self.pauseBtn = button(frame, "Pause", "멈춤", x, 56, function()
		self:setOn(not self.on)
	end)
	x += 60
	button(frame, "Fold", "접기", x, 50, function()
		self.folded = not self.folded
		frame.Size = UDim2.fromOffset(440, if self.folded then 30 else 236)
		self.body.Visible = not self.folded
	end)
	self.body = label(frame, "Text", 8, 32, 426, 200, 15)
	self.gui = gui
end

function Bot:drawPanel()
	if not self.body then
		return
	end
	local st = self.state
	local me = st.me
	local rows = {
		("디버그 AI · %s%s · %d분 %d초"):format(BotSpec.MODES[self.mode] or self.mode, if self.on then "" else " (멈춤)", math.floor(self.t / 60), math.floor(self.t % 60)),
		("지금: %s"):format(self.doing),
		("%s · Lv.%s · 처치 %d · 퀘스트 %d · 맵 %d · 쓰러짐 %d"):format(sceneName(st.sceneKey or "?"), tostring(me and me.level or "?"), self.stats.kills, self.stats.quests, self.stats.maps, self.stats.deaths),
		("이상한 것 %d가지"):format(#self.order),
	}
	-- 보스전: 블랙박스의 마지막 줄(나 | 보스의 상태 · 패턴 | 내 자리의 장판 | 하려는 것 — 2026-12-14 S746)
	local box = self.bossHand and self.bossHand:boss() and self.bossHand.box
	if box and #box > 0 then
		table.insert(rows, 3, "보스: " .. box[#box])
	end
	for i = math.max(1, #self.order - 3), #self.order do
		local r = self.issues[self.order[i]]
		table.insert(rows, ("  · %s ×%d — %s %s"):format(r.kind, r.n, r.scene, r.first))
	end
	table.insert(rows, "지난 일:")
	for i = math.max(1, #self.lines - 3), #self.lines do
		table.insert(rows, "  " .. self.lines[i])
	end
	self.body.Text = table.concat(rows, "\n")
	if self.pauseBtn then
		self.pauseBtn.Text = if self.on then "멈춤" else "다시"
	end
end

function Bot:setMode(mode: string)
	if BotSpec.MODES[mode] and mode ~= self.mode then
		self.mode = mode
		self.questId, self.tourGoal, self.plan = nil, nil, nil
		self:line("할 일: " .. BotSpec.MODES[mode])
	end
	self:setOn(true)
end
function Bot:setOn(on: boolean)
	if on == self.on then
		return
	end
	self.on = on
	if not on then
		self:releaseAll()
		self.plan = nil
		self.state.navi = nil
		self:line("멈춤")
		print(self:report())
	else
		self:line("다시")
	end
end

function Bot:listen()
	-- 화면 코드의 오류(이 사람의 화면) · 서버의 오류와 되돌림(server/lune/modules/botWatch.luau가 보낸다) · 얻은 경험치(처치)
	pcall(function()
		table.insert(self.conns, game:GetService("ScriptContext").Error:Connect(function(message, trace)
			self.stats.errors += 1
			self:issue("화면 오류", ("%s  [%s]"):format(tostring(message), string.match(tostring(trace or ""), "^[^\n]*") or ""))
		end))
	end)
	pcall(function()
		table.insert(self.conns, Net.OnClient("BotLog", function(kind, text)
			if kind == "error" then
				self.stats.errors += 1
				self:issue("서버 오류", tostring(text))
			elseif kind == "warp" then
				self.stats.warps += 1
				self:issue("서버가 자리를 되돌림", tostring(text))
			end
		end))
	end)
	-- 서버가 퀘스트를 받지 않았다(돌려주기 · 받기): 까닭을 적는다. 가방이 모자라 보상이 들어가지 않으면(게임은 맞다 — 사람이면 가방을 비운다)
	--  AI는 가방을 비우지 않으니 그 퀘스트는 미루고 다음 것으로(2026-12-13 S744 — 살라맨더 씨앗 62: 「그루터기 수프」를 여관에서 3분 넘게 되풀이해 돌려주려 했다)
	pcall(function()
		table.insert(self.conns, Net.OnClient("ItemDone", function(r)
			if typeof(r) ~= "table" or r.action ~= "quest" or r.ok ~= false then
				return
			end
			local why = tostring(r.why)
			local chain = self.state.chain
			local id = if chain and chain.done then chain.done else self.questId
			self:line(("서버가 퀘스트를 받지 않음(%s): %s"):format(questName(id), why))
			if id and string.find(why, "가방", 1, true) then
				self.stats.bagFull += 1
				if id == self.questId then
					self:giveUp(id)
				else
					self.skip[id] = true
				end
			end
		end))
	end)
	-- 서버가 옮긴 것(보스의 갈고리 · 기믹의 되감기 · 간이 포탈 — Pull · Warp): 그 한 장의 먼 움직임은 이상한 것이 아니다
	--  (2026-12-13 S745 — 불씨 도둑 두목의 갈고리에 끌려간 것을 「한 장에 멀리 옮겨짐」으로 적었다)
	for _, ev in { "Pull", "Warp" } do
		pcall(function()
			table.insert(self.conns, Net.OnClient(ev, function()
				self.movedAt = self.t
			end))
		end)
	end
	-- 창의 단추가 서버에 묻는 일을 엿듣는다(단추는 사람처럼 누르고 · 답은 여기서 안다 — 창에는 빨간 글로만 뜬다)
	self:spy("weekDo", function(res, what)
		if what == "enter" then
			self.answers.enter = res
		end
	end)
	self:spy("riftDo", function(res, what)
		if what == "enter" then
			self.answers.enter = res
		end
	end)
	-- 콘텐츠의 보상(던전 · 토벌 완료 = RiftPay · 주간 보스 = WeekPay)
	for _, ev in { "RiftPay", "WeekPay" } do
		pcall(function()
			table.insert(self.conns, Net.OnClient(ev, function()
				if self.job then
					self.job.paid = true
				end
			end))
		end)
	end
	-- 맞았다: 그때 칠해진 장판 안이었나(보스 손이 센다 — 밖이면 장판과 판정이 어긋났을 수 있다)
	pcall(function()
		table.insert(self.conns, Net.OnClient("Hurt", function(e)
			if self.bossHand and typeof(e) == "table" and not e.soft then
				self.bossHand:hurt()
			end
		end))
	end)
	pcall(function()
		table.insert(self.conns, Net.OnClient("Gain", function(data)
			if typeof(data) == "table" and data.quest == nil and (data.xp or 0) > 0 then
				self.stats.kills += 1
			end
		end))
	end)
end

-- 창의 일(Windows.context()의 그 이름)을 감싸 답을 듣는다(단추가 부르는 그 일 그대로 — 답만 함께 받는다)
function Bot:spy(name: string, onAnswer: (any, any) -> ())
	local ok, wc = pcall(Windows.context)
	if not ok or typeof(wc) ~= "table" or typeof(wc[name]) ~= "function" or self.spied[name] then
		return
	end
	local real = wc[name]
	self.spied[name] = real
	wc[name] = function(what, ...)
		local res = real(what, ...)
		pcall(onAnswer, if typeof(res) == "table" then res else { ok = false, why = "답 없음" }, what)
		return res
	end
end

function Bot:stop()
	self.on = false
	local ok, wc = pcall(Windows.context)
	if ok and typeof(wc) == "table" then
		for name, real in self.spied do
			wc[name] = real
		end
	end
	table.clear(self.spied)
	if self.bossHand then
		self.bossHand:stop()
	end
	self:releaseAll()
	for _, c in self.conns do
		c:Disconnect()
	end
	table.clear(self.conns)
	if self.gui then
		self.gui:Destroy()
		self.gui = nil
	end
	if Bot.active == self then
		Bot.active = nil
	end
end

-- 켠다(화면 코드 · 자동 검사가 부른다): opts.panel = false면 판 없이
function Bot.start(state, mode: string, opts: any?)
	if Bot.active then
		Bot.active:stop()
	end
	local bot = Bot.new(state, mode)
	Bot.active = bot
	state.bot = bot
	bot.bossHand = BotBoss.new(bot)
	bot.slotHand = BotSlots.new(bot)
	bot.townHand = BotTown.new(bot)
	bot:listen()
	if not (opts and opts.panel == false) then
		bot:makePanel()
	end
	bot:line(("켬 — %s · %s"):format(BotSpec.MODES[mode] or mode, tostring(state.who)))
	return bot
end

-- Studio에서 Workspace의 LuneBot이 있으면 들어온 뒤에 켠다(화면 코드의 시작에서 한 번). 실제 서버 · 속성이 없으면 아무 일도 하지 않는다
function Bot.auto(state)
	local ok, value = pcall(function()
		return RunService:IsStudio() and workspace:GetAttribute("LuneBot")
	end)
	local mode = if ok then BotSpec.bot(value, CLASSES.classes) else nil
	if not mode then
		return false
	end
	task.spawn(function()
		while not (state.me and state.body) do
			task.wait(0.5)
		end
		task.wait(2)
		Bot.start(state, mode :: string)
		-- 판은 0.25초마다 다시 적는다
		while Bot.active and Bot.active.state == state do
			Bot.active:drawPanel()
			task.wait(0.25)
		end
	end)
	return true
end

return Bot
