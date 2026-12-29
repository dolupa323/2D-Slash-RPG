-- 의자(2026-12-18 S799 — 공방 js/lune/design/chair.js · 자리 표 shared/lune/sim/chair.luau)의 화면: 이 맵에 펴 둔 의자들을 그리고
--  (그림 · 앞판 · 전광판 · 만화 액자의 글) 앉은 사람의 자리를 알려 준다(내 몸 = boot.luau · 다른 사람 = othersView.luau가 그 자리에 서기 모습으로 그린다).
--  서버의 자리 표를 사람 목록(Who)의 chair로 받아 그대로 그린다: 주인 = { id, x, y, d, s = { 자리마다 사람 · 빈 자리 0 }, t, info } · 같이 앉은 사람 = { on, k }.
--  화면은 「앉고 싶다 · 일어난다」만 보낸다(Net Cash "chair" — boot.luau).
--  영웅의 기준점 = 의자 그림의 (x + dx + heroX[직업], y + 1 + dy) — 사용자가 본 GIF와 점 하나까지 같다(공방 chair_game_check.py · 20개 모든 장).
--  겹침(rideView.luau RideView.Z — 한 사람 = 펫 · 탈것 · 영웅 · 탈것의 등): 의자 그림 = 앉은 사람들 가운데 가장 낮은 영웅 층 - 1(그 사람의 탈것 층 —
--   앉으면 서버가 탈것에서 내린다) · 앞판 = 가장 높은 영웅 층 + 1(그 사람의 탈것의 등 층) — 앉은 사람 모두가 의자 앞 · 앞판 뒤에 선다(제가 정한 것)
--  내가 일어나면(움직이기 · 뛰기 · 기술) 서버의 답을 기다리지 않고 바로 내려선다(gone — 다음 사람 목록이 다른 자리를 알리면 푼다. 주인이면 의자도 바로 접는다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local CH = require(lune.data["chair.generated"])
local F = require(lune.ui.format)
local Overlay = require(script.Parent.overlay)
local Sprite = require(script.Parent.sprite)
local Ui = require(script.Parent.ui.ui)
local ChairSand = require(script.Parent.chairSand) -- 모래시계 의자(2026-12-26 S861)

local BY: { [string]: any } = {}
for _, q in CH.list do
	BY[q.id] = q
end
local W = CH.words
local R = CH.rules

local ChairView = {}
ChairView.__index = ChairView
ChairView.BY = BY
ChairView.DATA = CH

local BOARD_INK = Color3.fromRGB(62, 255, 215) -- 전광판의 글(게임의 민트 — 검은 판 위 · 제가 정한 것)
local COMIC_INK = Color3.fromRGB(40, 34, 48) -- 만화 액자의 말풍선 글(흰 말풍선 위)
local HINT_UP = 30 -- 「↑ 같이 앉기」를 빈 자리의 발에서 띄우는 높이(게임의 점 — 영웅의 머리 위쯤)

-- 열기구의 오르내림(2026-12-29 S888 사용자 "열기구 좀 위아래 고저차 좀더 높게 왔다갔다하는 재미있는느낌으로" — 자료 design/chair.js의 lift): 앉은 지 t초 → 옆으로 · 위로 옮긴 점(정수) · 따라다니는 그림
--  구름 위에서 움츠렸다 → 치솟아 → 꼭대기에서 둥실 → 흔들흔들 내려와 → 구름 위에서 두 번 튄다. high = 이 자리에서 오를 수 있는 높이(천장이 낮으면 줄어든다)
local LAND_U = 0.84 -- 한 바퀴에서 내려앉는 때(구름이 튄다)
local function liftAt(L: any, t: number, high: number): (number, number, string)
	local u = (t % L.period) / L.period
	local x, y, mode = 0, 0, "ride"
	if u < 0.07 then
		y, mode = -2.5 * math.sin(math.pi * u / 0.07), "boost"
	elseif u < 0.34 then
		local k = (u - 0.07) / 0.27
		x, y, mode = 2 * math.sin(k * 9), high * (k * k * (3 - 2 * k) * 0.35 + (1 - (1 - k) ^ 3) * 0.65), "boost"
	elseif u < 0.46 then
		local k = (u - 0.34) / 0.12
		x, y = 2 * math.sin(math.pi * k), high + 3 * math.sin(math.pi * 2 * k)
	elseif u < LAND_U then
		local k = (u - 0.46) / (LAND_U - 0.46)
		x = L.sway * math.sin(k * math.pi * 4) * (1 - k * 0.45)
		y = high * (1 - (k * 0.55 + k * k * (3 - 2 * k) * 0.45)) + 3 * math.sin(k * math.pi * 8) * (1 - k)
	elseif u < 0.93 then
		local k = (u - LAND_U) / (0.93 - LAND_U)
		y = math.min(L.hop[1], high) * 4 * k * (1 - k) -- (천장이 낮으면 튀는 높이도 그만큼)
	else
		local k = (u - 0.93) / 0.07
		y = math.min(L.hop[2], high) * 4 * k * (1 - k)
	end
	return math.floor(x + 0.5), math.floor(y + L.base + 0.5), mode
end
ChairView.liftAt = liftAt -- (시험이 본다)

local function keyOf(owner: any, c: any, k: number): string
	return tostring(owner) .. ":" .. tostring(c.t) .. ":" .. tostring(k)
end

-- 지금의 장(1부터 — 모든 의자가 같은 시계로 돈다)
local function frameOf(q: any, now: number): number
	return math.floor(now * (q.fps or 10)) % math.max(1, q.frames or 1) + 1
end

-- 그림의 점 x(왼쪽 끝 · 오른쪽 끝 · 포함) → 세계의 점(왼쪽 · 오른쪽): 왼쪽을 보면 그림이 기준점에서 뒤집힌다(sprite.luau Sprite:set과 같은 셈)
local function spanX(c: any, q: any, x0: number, x1: number): (number, number)
	if c.d == -1 then
		return c.x - (x1 - q.foot[1]) - 1, c.x - (x0 - q.foot[1])
	end
	return c.x + (x0 - q.foot[1]), c.x + (x1 - q.foot[1]) + 1
end

function ChairView.new(layer: Instance, over: Instance, myId: any, under: Instance?, sky: Instance?)
	local self = setmetatable({}, ChairView)
	self.under = under or layer -- 이펙트의 뒤 겹이 놓이는 층(sceneView의 ChairBack — 발판 앞 · 주민 뒤: 2026-12-29 S903)
	self.sky = sky or self.under -- 하늘이 열리는 의자(자료의 sky — 천문대)의 뒤 겹: 건물과 발판보다도 뒤
	self.layer = layer -- 영웅의 층(scene의 heroLayer — 사람 · 탈것과 같은 층에서 ZIndex로 겹친다)
	self.over = over -- 화면 글의 층(이름표와 같은 층 — 전광판 · 만화 액자의 글 · 「↑ 같이 앉기」)
	self.myId = myId
	self.recs = {} -- [주인] = 사람 목록의 chair(주인의 것)
	self.seatOf = {} -- [사람] = { owner, k, rec }
	self.views = {} -- [주인] = { id, t, sprite, front?, lines? }
	self.gone = nil -- 내가 화면에서 먼저 일어난 자리의 열쇠(keyOf)
	self.hint = nil -- 「↑ 같이 앉기」 글
	self.placed = {} -- [열쇠] = 놓아 둔 의자(길드 하우스 — 아래 setPlaced · 2026-12-21 S831)
	self.roster = {} -- 마지막으로 받은 사람 목록(놓아 둔 의자가 바뀌면 자리를 다시 읽는다)
	self.lifts = {} -- 떠오르는 의자 [주인] = { t = 편 때(서버의 것), t0 = 화면에서 앉은 때, high }(아래 lift — 2026-12-29 S888)
	self.headroom = nil -- (x, y) → 그 땅 위로 막힌 칸까지의 점(boot가 단다 — 낮은 천장에서는 덜 오른다)
	self.sands = {} -- 모래시계에 앉은 사람 [사람] = { key = 자리의 열쇠, t0 = 앉은 때, sand? }(아래 melt · stepSands — 2026-12-26 S861)
	self.puffs = {} -- 일어난 뒤 몸으로 모이는 알갱이(잠깐)
	self.ghost = nil -- 하우스 꾸미기에서 든 의자의 비친 모습 { id, sprite }(아래 preview · 2026-12-22 S842)
	return self
end

-- 하우스 꾸미기(2026-12-22 S842 — ui/decorWindow.luau): 든 의자를 놓일 자리에 비쳐 보인다(반쯤 투명 · 못 놓는 자리면 붉게). id = nil이면 걷는다
--  (x, y) = 놓일 자리(맵의 점 — 내 발) · d = 보는 쪽 · ok = 놓을 수 있는 자리인가. 층 = 다른 사람의 첫 띠 아래(내 캐릭터가 그 앞에 선다)
ChairView.GHOST_ALPHA = 0.45 -- [제가 정한 것]
ChairView.GHOST_BAD = Color3.fromRGB(255, 110, 110)
function ChairView:preview(id: string?, x: number?, y: number?, d: number?, ok: boolean?, now: number?)
	local g = self.ghost
	if g and (id == nil or g.id ~= id) then
		g.sprite:destroy()
		self.ghost, g = nil, nil
	end
	if id == nil or not BY[id] or x == nil or y == nil then
		return
	end
	if not g then
		g = { id = id, sprite = Sprite.new(self.layer, id, 5) }
		g.sprite.label.ImageTransparency = ChairView.GHOST_ALPHA
		self.ghost = g
	end
	g.x, g.y, g.d, g.ok = x, y, if d == -1 then -1 else 1, ok == true
	g.sprite.label.ImageColor3 = if ok then Color3.new(1, 1, 1) else ChairView.GHOST_BAD
	g.sprite:set("idle", frameOf(BY[id], now or 0), x, y, g.d)
end

-- 놓아 둔 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘"): 길드 화면(sim/guild.luau Guild.view의 chairs)의 목록 { { key, id, x, y, d, t, info } … }
--  주인이 앉아 있지 않아도 그 자리에 그린다 · 앉은 사람은 사람 목록의 chair = { on = 열쇠, k = 자리 }로 안다 · 자리 1부터 아무나 앉는다(서버 Chair.join)
function ChairView:setPlaced(list: any)
	local placed = {}
	for _, c in if typeof(list) == "table" then list else {} do
		if typeof(c) == "table" and typeof(c.key) == "string" and typeof(c.id) == "string" and BY[c.id] and typeof(c.x) == "number" and typeof(c.y) == "number" then
			placed[c.key] = { id = c.id, x = c.x, y = c.y, d = if c.d == -1 then -1 else 1, t = tonumber(c.t) or 0, info = if typeof(c.info) == "table" then c.info else nil, placed = true, s = {} }
		end
	end
	self.placed = placed
	self:setWho(self.roster)
end

-- 모래시계 의자(2026-12-26 S861 — chairSand.luau): 그 사람의 몸이 모래가 된 몫(0 ~ 1) — 모래시계에 앉지 않았으면 nil(boot · othersView가 몸을 그리기 앞에서 묻고 sprite.melt에 적는다)
--  이 맵에 막 들어왔을 때 이미 앉아 있던 사람은 부서지는 모습 없이 유리 안에 있다
ChairView.SETTLED = 30 -- (그때 앉은 지 이만큼 지난 것으로 — 초)
function ChairView:melt(uid: any, now: number): number?
	local a = self.seatOf[uid]
	if not a or not BY[a.rec.id].sand or self:folded(a.owner) or (uid == self.myId and self.gone ~= nil) then
		return nil
	end
	local key = keyOf(a.owner, a.rec, a.k)
	local s = self.sands[uid]
	if not s or s.key ~= key then
		if s and s.sand then
			s.sand:destroy()
		end
		s = { key = key, t0 = if self.born == nil or now - self.born < 1 then now - ChairView.SETTLED else now, owner = a.owner }
		self.sands[uid] = s
	end
	return ChairSand.meltAt(now - s.t0)
end

-- 매 장면: 앉은 사람마다 유리 안의 모래 · 일어난 사람은 알갱이가 몸으로. zOf = update의 것(층 · 그림)
function ChairView:stepSands(now: number, zOf: (any) -> (number?, any?))
	for uid, s in self.sands do
		local a = self.seatOf[uid]
		local live = a ~= nil and keyOf(a.owner, a.rec, a.k) == s.key and not self:folded(a.owner) and not (uid == self.myId and self.gone ~= nil)
		local z, sprite = zOf(uid)
		if live and a then
			local c = a.rec
			local q = BY[c.id]
			if not s.sand and sprite then
				s.sand = ChairSand.new(self.layer, q, sprite.who, sprite.look, tonumber(uid) or 1)
				local f = sprite.char.clips.idle.frames[1]
				s.h = math.floor((if f then f[5] else 20) * (sprite.char.size or 1) + 0.5) -- 몸의 키(점)
			end
			if s.sand then
				s.sand:update(now - s.t0, now, c.x, c.y, c.d, z or 1, q.seats[a.k], s.h)
			end
		else
			self.sands[uid] = nil
			if s.sand then
				s.sand:burst(now, s.sand.q.foot[1], s.sand.q.foot[2])
				table.insert(self.puffs, s.sand)
			end
		end
	end
	for i = #self.puffs, 1, -1 do
		local p = self.puffs[i]
		p:stepGrains(now)
		if now >= p.dieAt then
			p:destroy()
			table.remove(self.puffs, i)
		end
	end
end

-- 그 의자가 지금 얼마나 떠 있는가(옆 · 위 — 세계의 점 · 의자가 보는 쪽까지 셈한 것) · 따라다니는 그림 · 앉은 지 몇 초. 아무도 앉지 않았거나 떠오르지 않는 의자면 0, 0
function ChairView:lift(owner: any, now: number): (number, number, string?, number)
	local c = self.recs[owner]
	local L = c and BY[c.id].lift
	if not L then
		return 0, 0, nil, 0
	end
	local sat = false
	for _, uid in c.s do
		sat = sat or (uid ~= 0 and uid ~= nil and uid ~= false)
	end
	if not sat then
		self.lifts[owner] = nil
		return 0, 0, nil, 0
	end
	local s = self.lifts[owner]
	if not s or s.t ~= c.t then
		local room = if self.headroom then self.headroom(c.x, c.y) else math.huge
		s = { t = c.t, t0 = now, high = math.clamp(room - L.top - L.base, 0, L.high) }
		self.lifts[owner] = s
	end
	local x, y, mode = liftAt(L, math.max(0, now - s.t0), s.high)
	return if c.d == -1 then -x else x, y, mode, math.max(0, now - s.t0)
end

-- 레전드리 · 유니크 의자의 이펙트(2026-12-29 S888 · S903 — 자료의 fx = chars의 그림 이름): 뒤 겹은 의자 그림보다 먼저 만든다(같은 층에서 뒤에 놓인다)
local FX_FRONT = { "front", "ride", "land" }
local function hideFx(v)
	if v.fxBack then
		v.fxBack.label.Visible = false
	end
	if v.fxBare then
		v.fxBare.label.Visible = false
	end
	for _, sp in v.fx or {} do
		sp.label.Visible = false
	end
end

local function dropView(v)
	v.sprite:destroy()
	if v.fxBack then
		v.fxBack:destroy()
	end
	if v.fxBare then
		v.fxBare:destroy()
	end
	for _, sp in v.fx or {} do
		sp:destroy()
	end
	if v.front then
		v.front:destroy()
	end
	for _, line in v.lines or {} do
		line.label.label.Frame:Destroy() -- (Ui.text의 묶음 — 그 글의 틀)
	end
end

-- 사람 목록(Who)을 받았다: 의자 · 자리를 다시 읽는다(목록은 그 방 사람 모두 — 없는 의자는 접힌 것)
function ChairView:setWho(roster: any)
	local recs = {}
	self.roster = roster or {}
	for _, w in roster or {} do
		local c = w.chair
		if typeof(c) == "table" and typeof(c.id) == "string" and BY[c.id] and typeof(c.s) == "table" and typeof(c.x) == "number" and typeof(c.y) == "number" then
			recs[w.id] = c
		end
	end
	-- 놓아 둔 의자(S831): 자리마다 앉은 사람을 사람 목록에서 읽는다(chair = { on = 그 의자의 열쇠, k = 자리 })
	for key, p in self.placed do
		local s = {}
		local live = BY[p.id].board == true or BY[p.id].comic == true
		if live then
			p.info = nil -- 전광판 · 만화 액자는 앉은 사람의 것(2026-12-23 S848 · 액자의 대사는 2026-12-24 S855) — 아무도 없으면 비어 있다
		end
		for k = 1, #BY[p.id].seats do
			s[k] = 0
		end
		for _, w in roster or {} do
			local c = w.chair
			if typeof(c) == "table" and c.on == key and typeof(c.k) == "number" and s[c.k] == 0 then
				s[c.k] = w.id
				if live and typeof(c.info) == "table" then
					p.info = { lv = c.info.lv, cp = c.info.cp, say = c.info.say, name = w.name } -- (name = 앉은 사람 — 전광판의 첫 줄: S855)
				end
			end
		end
		p.s = s
		recs[key] = p
	end
	self.recs = recs
	table.clear(self.seatOf)
	for owner, c in recs do
		for k, uid in c.s do
			if uid ~= 0 and uid ~= nil and uid ~= false then
				self.seatOf[uid] = { owner = owner, k = k, rec = c }
			end
		end
	end
	if self.gone then
		local a = self.seatOf[self.myId]
		if not a or keyOf(a.owner, a.rec, a.k) ~= self.gone then
			self.gone = nil -- 서버도 일어났다(또는 다른 자리에 앉았다)
		end
	end
	for owner, v in self.views do
		local c = recs[owner]
		if not c or c.id ~= v.id or c.t ~= v.t then
			dropView(v) -- 접혔다 · 다른 의자를 폈다(글 · 그림을 새로)
			self.views[owner] = nil
		end
	end
end

-- 내가 화면에서 먼저 접은 의자인가(내 의자에서 일어났다)
function ChairView:folded(owner: any): boolean
	return self.gone ~= nil and owner == self.myId
end

-- 내가 앉아 있는가(화면이 아는 것 — 먼저 일어난 것까지)
function ChairView:sitting(): boolean
	local a = self.seatOf[self.myId]
	return a ~= nil and self.gone == nil
end

-- 화면에서 먼저 일어난다(서버에는 부르는 쪽이 보낸다)
function ChairView:leave()
	local a = self.seatOf[self.myId]
	if a and self.gone == nil then
		self.gone = keyOf(a.owner, a.rec, a.k)
	end
end

-- (넷째 = 떠오르는 의자에서 옆으로 흔들리기 전의 가로 — 이름표는 흔들리지 않는다: 2026-12-29 S888)
-- 그 사람이 앉은 자리의 영웅 기준점(세계의 점)과 보는 쪽 — 앉지 않았으면 nil. class = 직업(heroX — 다섯 직업의 발 가운데가 다르다)
function ChairView:seat(uid: any, class: string?, now: number): (number?, number?, number?, number?)
	local a = self.seatOf[uid]
	if not a or self:folded(a.owner) or (uid == self.myId and self.gone ~= nil) then
		return nil, nil, nil
	end
	local c = a.rec
	local q = BY[c.id]
	local st = q and q.seats[a.k]
	if not st then
		return nil, nil, nil
	end
	local off = st.off[frameOf(q, now)]
	local dx, dy = (off and off[1]) or 0, (off and off[2]) or 0
	local d = if c.d == -1 then -1 else 1
	-- 보는 쪽(2026-12-22 S838 사용자 "그랜드 피아노 의자 앉으면 플레이어 반대로 앉아있다 방향이 피아노를 치는 방향으로 앉아야지"): 의자의 자료에 face = -1이면 의자가 보는 쪽의 반대를 본다
	--  (자리는 그대로 — 직업의 가로 고침 heroX만 사람이 보는 쪽을 따라 뒤집힌다: 그 값은 「오른쪽을 볼 때 발 가운데가 벗어난 만큼」이다)
	local fd = if q.face == -1 then -d else d
	local lx, ly = self:lift(a.owner, now)
	local x0 = c.x + (st.x + dx - q.foot[1]) * d + (CH.heroX[class or ""] or 0) * fd
	return x0 + lx, c.y + (st.y + 1 + dy - q.foot[2]) - ly, fd, x0
end

-- 그 사람이 앉은 의자의 땅(이름표를 그 자리 아래에 — 세계의 점): 자리의 가로 · 의자의 발 줄
function ChairView:tagAt(uid: any, class: string?, now: number): (number?, number?)
	local _, _, _, hx = self:seat(uid, class, now)
	local a = self.seatOf[uid]
	if not hx or not a then
		return nil, nil
	end
	return hx, a.rec.y
end

-- 같이 앉을 수 있는 빈 자리 가운데 가장 가까운 것(서버 Chair.join과 같은 거리 — 첫 장의 자리 · 가로 R.reach · 세로 R.reachY, 가장자리는 2점 안쪽):
--  → 주인, 자리 번호, 가로 거리 / 없으면 nil
function ChairView:freeSeatNear(x: number, y: number): (any, number?, number?)
	if self.seatOf[self.myId] and self.gone == nil then
		return nil, nil, nil -- (앉아 있는 동안은 — 일어난 뒤에)
	end
	local best, bestK, bestD = nil, nil, math.huge
	for owner, c in self.recs do
		local q = BY[c.id]
		if owner ~= self.myId and q and (#q.seats > 1 or c.placed) and math.abs(y - c.y) <= R.reachY - 2 then
			local d = if c.d == -1 then -1 else 1
			for k = if c.placed then 1 else 2, #q.seats do -- (놓아 둔 의자는 주인 자리가 없다 — 자리 1부터: S831)
				local who = c.s[k]
				if who == 0 or who == nil then
					local st = q.seats[k]
					local off = st.off[1]
					local sx = c.x + (st.x + ((off and off[1]) or 0) - q.foot[1]) * d
					local dist = math.abs(x - sx)
					if dist <= R.reach - 2 and dist < bestD then
						best, bestK, bestD = owner, k, dist
					end
				end
			end
		end
	end
	if best == nil then
		return nil, nil, nil
	end
	return best, bestK, bestD
end

-- 전광판 · 만화 액자의 글 줄(없으면 짓는다)
local function linesOf(self, v, q, c)
	if v.lines then
		return v.lines
	end
	local box = if q.board then CH.textBox.board elseif q.comic then CH.textBox.comic else nil
	if not box then
		v.lines = {}
		return v.lines
	end
	local w = math.max(8, Overlay.len(box[3] - box[1] + 1))
	v.lines = {}
	if q.board and c.placed then
		-- 길드 하우스에 놓아 둔 전광판(2026-12-24 S855 사용자 "전투력,이름표기 의자 길드하우스에 배치하면 앉은사람의 전투력이랑 이름이 나와야한다"): 이름 · 레벨 · 전투력 세 줄
		for i = 1, 3 do
			v.lines[i] = { label = Ui.text(self.over, "", 0, 0, w, { align = "center", color = BOARD_INK, raw = i == 1 }) } -- (raw: 이름은 옮기지 않는다)
		end
	elseif q.board then
		v.lines[1] = { label = Ui.text(self.over, "", 0, 0, w, { align = "center", color = BOARD_INK }), dy = 0 }
		v.lines[2] = { label = Ui.text(self.over, "", 0, 0, w, { align = "center", color = BOARD_INK }), dy = 1 }
	else
		v.lines[1] = { label = Ui.text(self.over, "", 0, 0, w, { align = "center", color = COMIC_INK, lines = 2, raw = true }), dy = 0 } -- raw: 사람이 친 대사는 영문으로 바꾸지 않는다
	end
	v.box = box
	return v.lines
end

-- 전광판 · 만화 액자의 글을 그 자리에(글은 뒤집지 않는다 — 판의 자리만 보는 쪽을 따른다)
local function placeText(self, v, q, c, show: boolean)
	local lines = linesOf(self, v, q, c)
	if #lines == 0 then
		return
	end
	local info = if typeof(c.info) == "table" then c.info else {}
	local texts
	if q.board and c.placed and not c.info then
		texts = { "", "", "" } -- (놓아 둔 전광판에 아무도 앉지 않았다)
	elseif q.board and c.placed then
		texts = {
			if typeof(info.name) == "string" then info.name else "",
			F.fill(W.board, { lv = tostring(tonumber(info.lv) or 1) }),
			F.fill(W.boardCp, { cp = F.comma(tonumber(info.cp) or 0) }),
		}
	elseif q.board then
		texts = {
			F.fill(W.board, { lv = tostring(tonumber(info.lv) or 1) }),
			F.fill(W.boardCp, { cp = F.comma(tonumber(info.cp) or 0) }),
		}
	else
		texts = { if typeof(info.say) == "string" then info.say else "" }
	end
	local box = v.box
	local left = spanX(c, q, box[1], box[3])
	local top = c.y + (box[2] - q.foot[2])
	local h = Overlay.len(box[4] - box[2] + 1)
	local lineH = if q.board then Ui.M.smallLine else Ui.M.smallLine * 2
	local used = lineH * #lines
	local x = Overlay.x(left)
	local y0 = Overlay.y(top) + math.floor((h - used) / 2)
	for i, line in lines do
		if line.text ~= texts[i] then
			line.text = texts[i]
			line.label:set(texts[i])
		end
		line.label:move(x, y0 + (i - 1) * Ui.M.smallLine)
		line.label:show(show and texts[i] ~= "")
	end
end

-- 매 장면: 의자 그림 · 앞판 · 글. zOf(사람) = 그 사람의 영웅 층(그려지지 않은 사람은 nil) · hideText = 장면의 암전 · 큰 그림 동안 글을 숨긴다
-- veil = 다른 사람을 얼마나 진하게(1 = 그대로): 남이 앉은 의자도 그만큼 비친다 · 내가 같이 앉은 의자 · 빈 의자 · 모래시계(모래는 따로 그린다)는 그대로(2026-12-29 S885)
-- showFx = 남이 앉은 의자의 이펙트도 그리는가(설정의 「다른 사람의 스킬 효과」 — 끄면 내가 앉은 의자의 것만: 2026-12-29 S888)
function ChairView:update(now: number, zOf: (any) -> number?, hideText: boolean?, veil: number?, showFx: boolean?)
	self.born = self.born or now -- (이 맵의 첫 장면 — 아래 melt)
	for owner, c in self.recs do
		local q = BY[c.id]
		local v = self.views[owner]
		if not v then
			local fxBack = if q.fx and Sprite.has(q.fx) then Sprite.new(if q.sky then self.sky else self.under, q.fx, 1) else nil -- (의자 그림보다 먼저)
			v = { id = c.id, t = c.t, sprite = Sprite.new(self.layer, c.id, 1), front = nil, lines = nil, fxBack = fxBack, fx = nil }
			if q.front then
				v.front = Sprite.new(self.layer, c.id, 1)
			end
			if fxBack then
				v.fx = {}
				for _, name in FX_FRONT do
					if fxBack.char.clips[name] then
						v.fx[name] = Sprite.new(self.layer, q.fx, 1)
					end
				end
				if fxBack.char.clips.bare then -- 천문대(2026-12-29 S903): 그림에 그려진 별 점 · 분홍 별똥별을 뺀 건물 — 진짜 밤하늘이 열린 동안 의자 그림 대신
					v.fxBare = Sprite.new(self.layer, q.fx, 1)
				end
			end
			self.views[owner] = v
		end
		if self:folded(owner) then
			v.sprite.label.Visible = false
			if v.front then
				v.front.label.Visible = false
			end
			hideFx(v)
			for _, line in v.lines or {} do
				line.label:show(false)
			end
			continue
		end
		local lo, hi, mine = math.huge, -math.huge, false
		local sat = false
		for _, uid in c.s do
			local z = if uid ~= 0 and uid ~= nil then zOf(uid) else nil
			if z then
				sat = true
				lo, hi = math.min(lo, z), math.max(hi, z)
				mine = mine or uid == self.myId
			end
		end
		-- 2026-12-24 S855(디스코드 「만화 액자 버그」 "본인 화면 기준 캐릭터가 안보여요"): 전에는 빈 의자 · 남의 의자를 「다른 사람의 층」에 그려 내 캐릭터(3)보다 앞에 왔다 →
		--  판이 큰 만화 액자 곁에 서면 내 캐릭터가 통째로 가려졌다. 이제 내가 앉은 의자가 아니면 모든 사람의 뒤(0)에 그린다 · 빈 의자는 앞판도 뒤에
		if lo == math.huge then
			hi = -1
		end
		local back = if mine then lo - 1 else 0
		if v.sprite.label.ZIndex ~= back then
			v.sprite.label.ZIndex = back
		end
		local t = if sat and not mine and not q.sand then 1 - (veil or 1) else 0
		if v.veilT ~= t then
			v.veilT = t
			v.sprite.label.ImageTransparency = t
			if v.front then
				v.front.label.ImageTransparency = t
			end
			if v.fxBack then
				v.fxBack.label.ImageTransparency = t
			end
			if v.fxBare then
				v.fxBare.label.ImageTransparency = t
			end
			for _, sp in v.fx or {} do
				sp.label.ImageTransparency = t
			end
		end
		local lx, ly, ride, since = self:lift(owner, now) -- (떠오르는 의자 — 앉은 사람의 자리도 같은 만큼: seat)
		local f = frameOf(q, now)
		local d = if c.d == -1 then -1 else 1
		if q.sand and sat then
			v.sprite:set("empty", 1, c.x, c.y, d) -- 모래시계에 사람이 있다: 빈 유리(모래는 stepSands — 2026-12-26 S861)
		else
			v.sprite:set("idle", f, c.x + lx, c.y - ly, d)
		end
		if v.front then
			if v.front.label.ZIndex ~= hi + 1 then
				v.front.label.ZIndex = hi + 1
			end
			v.front:set("front", f, c.x + lx, c.y - ly, d)
		end
		if v.fxBack then
			if sat and (mine or showFx ~= false) then
				local char = v.fxBack.char
				if v.fxBack.label.ZIndex ~= back then
					v.fxBack.label.ZIndex = back
				end
				v.fxBack:set("back", Sprite.frameAt(char, "back", now, false), c.x, c.y, d)
				if v.fxBare then
					if v.fxBare.label.ZIndex ~= back then
						v.fxBare.label.ZIndex = back
					end
					v.fxBare:set("bare", f, c.x, c.y, d)
					v.sprite.label.Visible = false
				end
				for name, sp in v.fx do
					if sp.label.ZIndex ~= hi + 1 then
						sp.label.ZIndex = hi + 1
					end
					if name == "front" then
						sp:set("front", Sprite.frameAt(char, "front", now, false), c.x, c.y, d)
					elseif name == "ride" and ride then
						sp.cutY = c.y -- (땅속으로는 떨어지지 않는다)
						sp:set(ride, Sprite.frameAt(char, ride, now, false), c.x + lx, c.y - ly, d)
					elseif name == "land" and ride then
						-- 앉는 순간과 내려앉을 때마다 구름이 한 번 튄다
						local clip = char.clips.land
						local n = math.floor(math.min(since, (since - LAND_U * q.lift.period) % q.lift.period) * clip.fps) + 1
						if n <= #clip.frames then
							sp:set("land", n, c.x, c.y, d)
						else
							sp.label.Visible = false
						end
					end
				end
			else
				hideFx(v)
			end
		end
		if q.board or q.comic then
			placeText(self, v, q, c, not hideText)
		end
	end
	for owner in self.lifts do
		if not self.recs[owner] then
			self.lifts[owner] = nil
		end
	end
	for owner, v in self.views do
		if not self.recs[owner] then
			dropView(v)
			self.views[owner] = nil
		end
	end
	self:stepSands(now, zOf :: any)
end

-- 「↑ 같이 앉기」(PC — 폰은 상호작용 단추의 글): 곁의 빈 자리 위에. owner = nil이면 숨긴다
function ChairView:showHint(owner: any, k: number?, hide: boolean?)
	if not self.hint then
		self.hint = Ui.text(self.over, require(script.Parent.input).upLead(W.join), 0, 0, 120, { align = "center", outline = true })
	end
	local c = owner and self.recs[owner]
	local q = c and BY[c.id]
	local st = q and k and q.seats[k]
	if hide or not st then
		self.hint:show(false)
		return
	end
	local d = if c.d == -1 then -1 else 1
	local off = st.off[1]
	local sx = c.x + (st.x + ((off and off[1]) or 0) - q.foot[1]) * d
	local sy = c.y + (st.y + 1 - q.foot[2]) - HINT_UP
	self.hint:move(Overlay.x(sx) - 60, Overlay.y(sy))
	self.hint:show(true)
end

return ChairView
