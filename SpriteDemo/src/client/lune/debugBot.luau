-- 디버그 AI — 스스로 게임을 해 보며 이상한 것을 적는다(Studio에서만 · 2026-12-13 S744).
--  사용자 2026-12-13: "에이전트로 게임 플레이 해보는걸 만들어봐 그걸 내가 스튜디오에서도 볼수있게 … 어떤 디버깅용 … ai 를 설계하는거지"
--  켜기: Studio에서 Workspace에 속성 LuneBot(글)을 만들어 "quest" · "hunt" · "tour"를 적고 Play — 뒤에 ":직업:레벨"을 붙일 수 있다(예 "quest:reaper:60").
--   저장하지 않는 임시 캐릭터로 들어온다(LuneGuest와 같은 길 · sim/botSpec.luau). 내 캐릭터의 저장은 읽지도 쓰지도 않는다. 실제 서버에서는 아무 일도 하지 않는다.
--   화면 왼쪽의 판에서 할 일을 바꾸거나 멈춘다(판도 Studio에서만 · 한국어만 — 플레이어가 보는 글이 아니다: 제가 정한 것).
--  어떻게 하는가: 사람이 누르는 키를 그대로 누른다(Input.press — 폰 단추와 같은 길). 그래서 걷기 · 뛰기 · 문 · 대화 · 기술 · 줍기가 모두 게임의 진짜 코드를 지난다.
--   길 = 화면의 길찾기 화살표와 같은 셈(ui/navi.luau Navi.arrow — 머리 위 화살표도 켠다: AI가 어디로 가는지 화면에서 보인다) ·
--   뜀 = 그 길의 움직임(ui/naviMesh.luau의 길 — 뛰는 쪽 · 누르는 시간 · 2단) · 대화 = ↑(고르는 말이면 돌려줄 것 → 받을 것) · 싸움 = 그 직업의 사냥기 · 보스기 키 ·
--   줍기 = Z · 물약 = 체력 35% 아래 · 쓰러지면 「마을로」 · 창이 열리면 닫는다.
--  할 일: quest = 퀘스트를 차례로(돌려줄 것 → 하는 것 → 받을 것 — 없으면 사냥) · hunt = 이 맵에서 사냥 · tour = 갈 수 있는 맵을 모두 문으로 걸어 돌며 맵마다 잠깐 싸운다.
--  적는 것(이상한 것): 오류(화면 · 서버) · 같은 자리에서 못 움직임 · 화살표가 좌우로 오락가락 · 몸이 벽 속 · 맵 밖 · 한 장에 멀리 옮겨짐 · 서버가 자리를 되돌림 ·
--   퀘스트가 오래 진행되지 않음 · 갈 길이 없음 → 화면 왼쪽의 판 · Studio의 출력 창([디버그 AI] 줄 — 이상한 것은 노란 줄).
--  하지 않는 것: 스킬 · 능력치 찍기 · 장비 바꾸기 · 상점 · 던전의 문(창이 열리면 닫는다) · 캐릭터 만들기(LuneGuest = "new"면 그 화면은 사람이 넘긴다).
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
}
Bot.active = nil :: any -- 지금 도는 AI(하나뿐)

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
	self.stats = { kills = 0, quests = 0, maps = 0, deaths = 0, levels = 0, warps = 0, errors = 0, bagFull = 0 }
	self.anchorX, self.anchorY, self.stillT = nil :: number?, nil :: number?, 0
	self.flipsAt = {} :: { number }
	self.lastSide = nil :: string?
	self.skillI = 0
	self.skillAt = -9
	self.conns = {}
	self.wallT = 0
	self.doneSet = {} :: { [string]: boolean }
	self.dropSkip = {} :: { [any]: boolean }
	self.mobSkip = {} :: { [any]: number }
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
	if s.bagFull > 0 then
		-- 게임은 맞게 막았다(보상이 가방에 들어가지 않는다 — 사람이면 가방을 비운다). AI는 가방을 비우지 않아 그 퀘스트를 미뤘다
		table.insert(out, 2, ("가방이 가득 차 돌려주지 못하고 미룬 퀘스트 %d번(게임은 맞게 막음 — AI는 가방을 비우지 않는다)"):format(s.bagFull))
	end
	for _, key in self.order do
		local r = self.issues[key]
		table.insert(out, ("  · %s ×%d — %s · %s"):format(r.kind, r.n, sceneName(r.scene), r.first))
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
				table.insert(out, { id = id, kind = m.info.kind, x = m.x, y = m.info.y, hp = m.hp })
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

-- 이상한 것을 잰다(장마다)
function Bot:watch(dt: number)
	local st = self.state
	local b = st.body
	local key = st.sceneKey
	local scene = SCENES.scenes[baseOf(key)]
	if key ~= self.scene then
		self.scene, self.sceneAt = key, self.t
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
	-- 한 장에 멀리(문 · 기술 · 서버가 되돌린 것이 아닌데): 맵을 막 바꾼 1초는 빼고
	if self.lastX and not st.skill and self.t - (self.sceneAt or 0) > 1 and math.abs(b.x - self.lastX) + math.abs(b.y - self.lastY) > Bot.TUNE.jumpBig then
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
		for key in SCENES.scenes do
			if typeof(key) == "string" and not string.find(key, "#", 1, true) and not self.visited[key] and not self.skip["map:" .. key] then
				local path = Navi.path(cur, key, st.quests)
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
			elseif self.t - self.questAt > Bot.TUNE.questStall then
				self:issue("퀘스트가 오래 진행되지 않음", ("%s %d초 · %s"):format(questName(key), Bot.TUNE.questStall, sig))
				self:giveUp(key)
				return { dir = "none" }
			end
			return self:toKey(key, "퀘스트 " .. questName(key))
		end
		return self:hunt("할 퀘스트가 없다 — 사냥")
	elseif self.mode == "tour" then
		return self:tour()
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
	-- 좌우가 자주 바뀐다(길찾기가 오락가락)
	if self.lastSide and self.lastSide ~= side then
		table.insert(self.flipsAt, self.t)
		while self.flipsAt[1] and self.t - self.flipsAt[1] > Bot.TUNE.flipWin do
			table.remove(self.flipsAt, 1)
		end
		if #self.flipsAt >= Bot.TUNE.flips then
			self:issue("화살표가 좌우로 오락가락", ("(%d, %d) %d초에 %d번 · %s"):format(self.state.body.x, self.state.body.y, Bot.TUNE.flipWin, #self.flipsAt, self.doing))
			table.clear(self.flipsAt)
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
		self:fight(intent.mob, dt)
	elseif d == "left" or d == "right" then
		self:walk(d, intent.edge)
	elseif d == "up" then
		self:hold("left", false)
		self:hold("right", false)
		local edge = intent.edge
		if scene and P.ladderAt(scene, b.x, b.y) then
			self:hold("up", true) -- 사다리: ↑를 누르고 있으면 오른다
		elseif edge and edge.lift then
			-- 바람 기둥: 서 있으면 실어 올린다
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

function Bot:fight(mob, dt: number)
	local st = self.state
	local b = st.body
	local dx = mob.x - b.x
	self.entering = false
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
	self:hold("left", false)
	self:hold("right", false)
	local face = if dx < 0 then -1 else 1
	if math.abs(dx) > 6 and st.dir ~= face and not st.skill then
		self:tap(if face < 0 then "left" else "right")
		return
	end
	if not st.skill and self.t - self.skillAt >= Bot.TUNE.skillGap then
		local id = self:nextSkill()
		if id then
			self.skillAt = self.t
			self:tap("skill:" .. id)
		end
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
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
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
	if Windows.anyOpen() and self:every("windows", 1) then
		self:closeWindows()
	end
	local me, b = st.me, st.body
	if me.hp and me.maxHp and me.hp < me.maxHp * Bot.TUNE.potion and self:every("potion", 1) then
		self:tap("potion")
	end
	if st.fx and self:every("pick", 0.2) then
		local id, fits = st.fx:dropNear(b.x, b.y, RULES.pickup, st.myId, st.bag)
		if id and fits then
			self:tap("pickup")
		end
	end
	if self.plan then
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
	pcall(function()
		table.insert(self.conns, Net.OnClient("Gain", function(data)
			if typeof(data) == "table" and data.quest == nil and (data.xp or 0) > 0 then
				self.stats.kills += 1
			end
		end))
	end)
end

function Bot:stop()
	self.on = false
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
