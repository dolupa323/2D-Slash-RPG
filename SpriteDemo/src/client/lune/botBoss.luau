-- 보스 손 — 디버그 AI가 보스 · 기믹을 사람처럼 한다(2026-12-14 S746).
--  사용자 2026-12-14: "기믹도하게 설계해야지 보스뿐만아니라 모든요소에서 실제 유저처럼 플레이하고 디버깅가능해야해"
--  보는 것은 화면에 그려진 것뿐이다:
--   · 예고 장판 · 날아가는 물결 = 그리는 코드가 적어 준 것(shared/lune/bossfx.luau BossFx.watch — 칠해진 사각형 · 터지기까지 남은 초)
--   · 기믹 = 그 보스의 화면(state.sand · root · whale · wing · cartView · clockView … — 바닥의 돌 · 뿌리 · 폭풍의 눈 · 시곗바늘)
--   · 몬스터 = 화면에 선 것(state.mobs — 이름이 같은 가짜(연막의 허수아비)는 가리지 않는다: 사람도 모른다)
--  하는 것: ① 칠해진 장판 안이면 터지기 전에 밖으로 걷는다 — 못 나가면 때맞춰 뛰어 넘는다(그 장판의 높이 위로) ② 기믹이 시키는 자리에 선다 · 그것을 친다
--   ③ 그 밖에는 보스를 친다(숨은 · 울부짖는 동안처럼 맞지 않을 때는 치지 않는다)
--  적는 것: 칠해진 장판 밖에 섰는데 맞은 것(장판과 판정이 어긋난 것일 수 있다 — 횟수) · 기믹을 해냈나 · 못 했나(결과 줄)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local SCENES = require(lune.data["scenes.generated"])
local BossFx = require(lune.bossfx)
local P = require(lune.sim.physics)
local Mesh = require(lune.ui.naviMesh)
local Navi = require(lune.ui.navi)
local Awaken = require(lune.sim.awaken)
local COMBAT = require(lune.data["combat.generated"])
local MobsView = require(script.Parent.mobsView)

local H = BossFx.HERO_H
local FRAME = 1 / 60

local BotBoss = {}
BotBoss.__index = BotBoss

-- 정한 수(제가 정한 것): 장판을 걸어 나갈 여유(초) · 피해 설 자리의 장판 곁 여백(점) · 기믹 자리에 섰다고 볼 거리(점) · 뛰어 넘는 높이 여유(점) ·
--  장판 끝에서 이만큼(점) 안쪽이면 아직 장판에 든 것으로 본다(2026-12-14 검은 뿔 블랙박스: 끝에서 1점 밖에 서서 치다가 기술의 한 걸음에 다시 들어가 맞았다 — 8 → 12 · edge 6)
--  보스와 벽 사이가 이만큼(점)보다 좁은 쪽에는 서지 않는다(건너편으로 — 보스의 앞 장판 들이받기 200 · 올려치기 130)
BotBoss.TUNE = { spare = 0.15, margin = 12, near = 10, over = 2, edge = 6, cramped = 110 }

function BotBoss.new(bot)
	local self = setmetatable({}, BotBoss)
	self.bot = bot
	self.air = {} -- [scene] = { single = { 높이… }, double = { … }, apex = 초 }
	self.stats = { dodges = 0, jumps = 0, hitsIn = 0, hitsOut = 0, gim = {}, hitBy = {} }
	self.box = {} -- 블랙박스: 보스전의 0.1초마다 한 줄(쓰러지면 그 직전 몇 초를 적는다 — 왜 맞았는지 보이게)
	self.recAt = -1
	BossFx.watch = { areas = {}, waves = {} }
	return self
end

function BotBoss:stop()
	BossFx.watch = nil
end

local function baseOf(key: string): string
	return SCENES.base(key) or key
end

-- 지금 보스전인가: 앞장선 보스(화면의 보스 막대) · 그 보스의 기믹 이름
function BotBoss:boss()
	local st = self.bot.state
	local bv = st.boss
	local lead = bv and bv.list and bv.list[1]
	if not lead then
		return nil, nil, nil
	end
	local story = lead.m.def and lead.m.def.story
	local G = story and story.gimmick
	return bv, lead.m, G and G.mod
end

-- ---------- 눈: 칠해진 장판 · 물결 ----------
-- 지금 보이는 것(0.12초 안에 그린 장판 · 아직 날아가는 물결)
function BotBoss:seen()
	local w = BossFx.watch
	if not w then
		return {}, {}
	end
	local now = os.clock()
	local areas = {}
	local keep = {}
	for _, a in w.areas do
		if now - a.at <= 0.12 then
			table.insert(keep, a)
			table.insert(areas, a)
		end
	end
	w.areas = keep
	local waves, wkeep = {}, {}
	for _, v in w.waves do
		local t = now - v.t0
		if t <= v.range / v.speed + 0.05 then
			table.insert(wkeep, v)
			if t >= 0 then
				local x = v.x0 + v.dir * v.speed * t
				if not ((v.lo and x < v.lo) or (v.hi and x > v.hi)) then
					table.insert(waves, { x = x, dir = v.dir, speed = v.speed, w = v.w, up = v.up, lift = v.lift, y = v.y })
				end
			end
		end
	end
	w.waves = wkeep
	return areas, waves
end

-- 그 자리(x, 발 높이 fy — 화면 좌표: 아래가 +)의 몸이 장판에 드는가(몸 = 발에서 위로 H — 그림의 장판과 같은 셈 · bossfx.luau liftDrawn)
local function inArea(a, x: number, fy: number, pad: number): boolean
	if x < a.lo - 5 - pad or x > a.hi + 5 + pad then
		return false
	end
	local feet = a.y - fy -- 장판 바닥에서 발이 뜬 높이
	return feet + H > a.lift and feet < a.up
end

-- 이 자리에서 가장 먼저 터지는 장판(남은 초 · 그 장판) — 없으면 nil
function BotBoss:dangerAt(areas, x: number, fy: number, pad: number?)
	local best, bl = nil, math.huge
	for _, a in areas do
		if inArea(a, x, fy, pad or 0) then
			local left = a.left or 0.3
			if left < bl then
				best, bl = a, left
			end
		end
	end
	return best, (if best then bl else nil)
end

-- 뛰면 몇 초 뒤 몇 점 위인가(이 맵 · 이 몸으로 한 번 셈해 둔다 — 진짜 물리 sim/physics.luau): 한 번 · 꼭대기에서 한 번 더(2단)
function BotBoss:airOf()
	local st = self.bot.state
	local key = baseOf(st.sceneKey)
	local got = self.air[key]
	if got then
		return got
	end
	local scene = SCENES.scenes[key]
	local out = { single = {}, double = {}, apex = 0.3 }
	if scene and st.body then
		for _, two in { false, true } do
			local probe = table.clone(st.body)
			probe.vx, probe.vy, probe.ground = 0, 0, true
			local y0 = probe.y
			local list = if two then out.double else out.single
			local doubled = false
			for i = 1, 90 do
				local jump = i == 1
				if two and not doubled and i > 2 and (probe.vy or 0) >= 0 then
					jump, doubled = true, true
				end
				P.step(scene, probe, { mx = 0, jump = jump, down = false }, FRAME)
				list[i] = y0 - probe.y
				if not two and i > 2 and (probe.vy or 0) >= 0 and out.apex == 0.3 then
					out.apex = i * FRAME
				end
				if i > 3 and probe.ground then
					break
				end
			end
		end
	end
	self.air[key] = out
	return out
end
local function heightAt(list, t: number): number
	local i = math.floor(t / FRAME + 0.5)
	if i < 1 then
		return 0
	end
	return list[i] or 0
end

-- ---------- 손: 가기 · 피하기 ----------
-- 그 자리로(같은 발판이면 걸어서 · 다른 발판이면 발판 길로 — 화살표와 같은 셈). 닿았으면 { dir = "none", here = true }
function BotBoss:go(x: number, y: number?, tol: number?)
	local st = self.bot.state
	local b = st.body
	tol = tol or BotBoss.TUNE.near
	local sameLevel = y == nil or math.abs(b.y - y) < 6
	if sameLevel and math.abs(b.x - x) <= tol then
		return { dir = "none", here = true }
	end
	if y and not sameLevel and b.ground and Mesh.ready(st.sceneKey) then
		local edge = Mesh.route(st.sceneKey, b.x, b.y, x, y)
		if edge and edge ~= "same" then
			local dir = Mesh.arrowDir(st.sceneKey, b.x, b.y, edge, Navi.TAKE_NEAR)
			return { dir = dir, edge = edge }
		end
	end
	return { dir = if x < b.x then "left" else "right" }
end

-- 칠해진 장판 · 다가오는 물결을 피한다: 걸어 나갈 수 있으면 걷고 · 아니면 때맞춰 뛴다 → intent 또는 nil
function BotBoss:dodge(areas, waves, lo: number, hi: number)
	local bot = self.bot
	local st = bot.state
	local b = st.body
	local T = BotBoss.TUNE
	local a, left = self:dangerAt(areas, b.x, b.y)
	-- 물결: 다가오는 것은 닿기까지 남은 초로 친다(지나간 것은 빼고)
	for _, v in waves do
		local feet = v.y - b.y
		if feet + H > v.lift and feet < v.up then
			local gap = (b.x - v.x) * v.dir - (v.w + 5)
			if gap > -2 * (v.w + 5) then
				local l = math.max(0, gap) / v.speed
				if l < 1.2 and (left == nil or l < left) then
					a, left = { up = v.up, lift = v.lift, y = v.y, wave = true, lo = v.x - v.w, hi = v.x + v.w }, l
				end
			end
		end
	end
	if not a and b.ground then
		-- 장판 바로 곁(edge점 안): 조금 더 비켜선다 — 갈 데가 없으면 치지 않고 그 자리에 선다
		local near = self:dangerAt(areas, b.x, b.y, BotBoss.TUNE.edge)
		if near then
			self.inDanger = os.clock()
			for _, side in { -1, 1 } do
				local x = b.x
				for _ = 1, 6 do
					x += side * 4
					if x < lo + 8 or x > hi - 8 then
						break
					end
					if not self:dangerAt(areas, x, b.y, BotBoss.TUNE.margin) then
						self.bot.doing = ("장판 곁 — 조금 더 비켜섬 → %d"):format(x)
						return { dir = if side < 0 then "left" else "right", dodge = true }
					end
				end
			end
			self.bot.doing = "장판 곁 — 기다림"
			return { dir = "none" }
		end
	end
	if not a then
		self.escaping = nil
		return nil
	end
	self.inDanger = os.clock()
	-- ⓪ 경고 동안 한 번 뛰면 안 맞는 패턴(jumpDodge — 2026-12-10 S699 사용자 "근거리 패턴 경고장판보고 점프하면 피해져야지": 잔재의 뼈 날개 · 수정 가시).
	--  사람은 그 말대로 경고를 보면 뛴다(제가 정한 것: AI도 그 경고 안이면 곧바로 한 번 뛰고 · 뛴 뒤로는 그 경고를 피하지 않고 친다)
	if not a.wave then
		local _, lead = self:boss()
		local S = lead and lead.def and lead.def.story
		local p = S and S.patterns and S.patterns[lead.pat or 0]
		if p and p.jumpDodge and lead.state == "tell" then
			local key = tostring(lead.info.id) .. ":" .. tostring(self.stateAt)
			if not b.ground then
				self.hopped = key
			end
			if self.hopped == key then
				bot.doing = ("「%s」 경고 동안 뛰었음 — 맞지 않는다"):format(p.name or p.id)
				return nil
			end
			self.stats.hops = (self.stats.hops or 0) + 1
			bot.doing = ("「%s」 경고 — 한 번 뛴다"):format(p.name or p.id)
			return { dir = "jump" }
		end
	end
	local speed = 92 * (b.run or 1)
	-- ① 걸어 나간다(물결이 아닌 것): 가장 가까운 장판 밖 자리(방 안 · 다른 장판에 들지 않는 곳)
	if not a.wave and b.ground then
		local best, bd = nil, math.huge
		for _, side in { -1, 1 } do
			local x = b.x
			for _ = 1, 60 do
				x += side * 6
				if x < lo + 8 or x > hi - 8 then
					break
				end
				if not self:dangerAt(areas, x, b.y, T.margin) then
					local d = math.abs(x - b.x)
					if d < bd then
						best, bd = x, d
					end
					break
				end
			end
		end
		if best and bd / speed + T.spare < (left :: number) then
			if not self.escaping then
				self.escaping = true
				self.stats.dodges += 1
			end
			bot.doing = ("장판 피하기 → %d (%.1f초 남음)"):format(best, left :: number)
			return { dir = if best < b.x then "left" else "right", dodge = true }
		end
		-- 걸어서는 늦다: 이동기(순보 · 그림자 걸음 · 구르기 …)로 빠진다 — 그쪽으로 돌아서서 누른다(사람도 그렇게 한다)
		local move = self:moveSkill()
		if move and (st.cds[move.id] or 0) <= st.clock then
			local mt = move.dist / move.speed
			for _, side in { -1, 1 } do
				local x = b.x
				for _ = 1, 80 do
					x += side * 6
					if x < lo + 8 or x > hi - 8 then
						break
					end
					if not self:dangerAt(areas, x, b.y, T.margin) then
						local d = math.abs(x - b.x)
						if mt + math.max(0, d - move.dist) / speed + T.spare < (left :: number) then
							bot.doing = ("장판 — 이동기로 빠짐 → %d (%.1f초 남음)"):format(x, left :: number)
							return { dir = "dash", side = side, skill = move.id }
						end
						break
					end
				end
			end
		end
	end
	-- ② 뛰어 넘는다: 터지는 순간 발이 장판 위(up)로 — 너무 일찍 뛰면 내려와 맞으니, 터지는 때가 꼭대기 언저리일 때 뛴다
	if b.ground then
		local air = self:airOf()
		local need = (a.up - (a.y - b.y)) + T.over
		for _, kind in { "single", "double" } do
			local list = air[kind]
			local top = 0
			for _, h in list do
				top = math.max(top, h)
			end
			if top >= need then
				local h = heightAt(list, left :: number)
				local latest = (if kind == "single" then air.apex else air.apex * 2) + 0.12
				if h >= need and (left :: number) <= latest then
					self.stats.jumps += 1
					bot.doing = ("장판 뛰어 넘기(%s · 높이 %d)"):format(if kind == "single" then "한 번" else "두 번", need)
					return { dir = "jump", double = kind == "double" }
				end
				bot.doing = ("장판 — 뛸 때를 기다림(%.2f초)"):format(left :: number)
				return { dir = "none" }
			end
		end
		-- 걸어도 · 뛰어도 안 된다: 그래도 가까운 끝으로 걷는다
		local mid = (a.lo + a.hi) / 2
		bot.doing = "장판 — 피할 수 없어 끝으로"
		return { dir = if b.x < mid then "left" else "right", dodge = true }
	end
	return { dir = "keep" }
end

-- 내 직업의 1차 이동기(키가 늘 있다 — Shift): { id, dist, speed }
function BotBoss:moveSkill()
	local who = self.bot.state.who
	if self.moveFor ~= who then
		self.moveFor, self.move = who, nil
		for id, def in COMBAT.skills do
			if def.who == who and def.type == "move" and def.dist and def.speed then
				self.move = { id = id, dist = def.dist, speed = def.speed }
			end
		end
	end
	return self.move
end

-- ---------- 기믹(보스마다) ----------
local GIM = {}

-- 바닥의 자리 여럿 가운데 가까운 것(같은 사람이 두 번 고르지 않게 — 혼자면 가까운 것)
local function nearestX(list, x: number): number?
	local best, bd = nil, math.huge
	for _, sx in list or {} do
		local d = math.abs(sx - x)
		if d < bd then
			best, bd = sx, d
		end
	end
	return best
end

-- 모래에 묻힌 검은 꼬리: 샘이 마르면(dry) 돌 위에 선다(뛰지 않는다 — 발이 떠 있으면 세지 않는다)
GIM.sand = function(self, bv, lead, view)
	local b = self.bot.state.body
	if view and view.dry and os.clock() < view.dry.till then
		local sx = nearestX(view.ctx.stones, b.x)
		if sx then
			local i = self:go(sx, nil, 8)
			self.bot.doing = ("기믹: 돌 위에 서기(%d) · %d/%d"):format(sx, view.count or 0, view.need or 1)
			self:note("sand", "돌 위에 서기")
			return if i.here then { dir = "none", still = true } else i
		end
	end
	return nil
end

-- 깨어난 검은 뿔: 울부짖으면(bind) 뿌리 자리를 밟는다(혼자면 하나 — 가까운 것부터 · 다 찬 것은 건너뛴다)
GIM.root = function(self, bv, lead, view)
	local b = self.bot.state.body
	if view and view.bind and os.clock() < view.bind.till then
		local best, bd = nil, math.huge
		for i, sx in view.ctx.sprouts or {} do
			-- 다 감긴 뿌리(찬 몫 1 — 화면의 붉게 켜진 뿌리)만 건너뛴다. on[i]는 「누가 서 있다」(내가 서도 켜진다) — 그것을 「다 찼다」로 읽어
			--  올라서자마자 다른 뿌리로 떠나기를 되풀이했다(2026-12-14 S746 디버그 AI가 적은 오락가락: 잘린 뿌리 밑 768 ↔ 707)
			local full = view.n and (view.n[i] or 0) >= 1
			if not full then
				local d = math.abs(sx - b.x)
				if d < bd then
					best, bd = sx, d
				end
			end
		end
		if best then
			local i = self:go(best, nil, 8)
			self.bot.doing = ("기믹: 뿌리 자리 밟기(%d) · %d/%d"):format(best, view.done or 0, view.need or 1)
			self:note("root", "뿌리 자리 밟기")
			return if i.here then { dir = "none", still = true } else i
		end
	end
	return nil
end

-- 늙은 모래고래: 숨이 막히면(choke) 바닥이 검은 모래 — 가까운 발판 위로 올라가 고래를 친다
GIM.whale = function(self, bv, lead, view)
	local st = self.bot.state
	local b = st.body
	if view and view.choke and os.clock() < view.choke.till then
		self:note("whale", "발판에 올라 치기")
		local floorY = view.floorY or 176
		if b.ground and b.y >= floorY - 4 and Mesh.ready(st.sceneKey) then
			-- 가까운 발판(이 맵의 발판 — 고래에 가까운 쪽)
			local best, bd = nil, math.huge
			for _, s in Mesh.of(st.sceneKey).surfaces do
				if s.y < floorY - 20 then
					local cx = (s.x0 + s.x1) / 2
					local d = math.abs(cx - lead.x) + math.abs(cx - b.x) * 0.5
					if d < bd then
						best, bd = s, d
					end
				end
			end
			if best then
				self.bot.doing = "기믹: 검은 모래 — 발판으로"
				local i = self:go(math.clamp(lead.x, best.x0 + 6, best.x1 - 6), best.y, 6)
				if not i.here then
					return i
				end
			end
		end
		return { dir = "fight", mob = self:mobOf(lead), stay = true }
	end
	return nil
end

-- 풀려난 검은 날개: 폭풍의 눈 안에 선다(눈이 움직이면 따라간다) — 그동안 보스는 날아올라 맞지 않는다
GIM.wing = function(self, bv, lead, view)
	if view and view.eye and os.clock() < view.eye.till then
		local e = view.eye
		self:note("wing", "폭풍의 눈 안에 서기")
		local i = self:go(e.x, nil, math.max(4, (e.r or 40) - 14))
		self.bot.doing = ("기믹: 폭풍의 눈 안(%d)"):format(e.x)
		return if i.here then { dir = "none" } else i
	end
	return nil
end

-- 발굴단의 모래 거상: 수레(모래 인형)가 오면 거상에 닿기 전에 부순다(가까운 것부터)
GIM.cart = function(self, bv, lead, view)
	if view and view.adds and #view.adds > 0 then
		local b = self.bot.state.body
		local best, bd = nil, math.huge
		for _, m in self.bot:mobList() do
			for _, id in view.adds do
				if m.id == id then
					local d = math.abs(m.x - b.x)
					if d < bd then
						best, bd = m, d
					end
				end
			end
		end
		if best then
			self:note("cart", "수레 부수기")
			self.bot.doing = ("기믹: 수레 부수기(%d)"):format(best.x)
			return { dir = "fight", mob = best }
		end
	end
	return nil
end

-- 종지기: 시계 속에 숨으면 바늘이 가리키는 상자만 친다 · 되감기(alarm)면 두 자리 사이(맞지 않는 곳)에 서서 기다린다
GIM.clock = function(self, bv, lead, view)
	if not view then
		return nil
	end
	local b = self.bot.state.body
	if view.rw and os.clock() < view.rw.till then
		-- 표시된 자리들(spots) 밖 — 자리마다 ±(r + 5) 밖에서 가장 가까운 곳에 서서 움직이지 않는다(되감기는 3초 전 자리로 돌린다)
		self:note("clock", "되감기 피하기")
		if not self.rwX or self.rwFor ~= view.rw then
			local best, bd = nil, math.huge
			for x = b.x - 200, b.x + 200, 4 do
				local ok = x > 100 and x < 660
				for _, sx in view.rw.spots or {} do
					if math.abs(x - sx) <= (view.rw.r or 22) + 10 then
						ok = false
					end
				end
				if ok and math.abs(x - b.x) < bd then
					best, bd = x, math.abs(x - b.x)
				end
			end
			self.rwX, self.rwFor = best, view.rw
		end
		if self.rwX then
			local i = self:go(self.rwX, nil, 3)
			self.bot.doing = ("기믹: 되감기 — 맞지 않는 자리(%d)에 서기"):format(self.rwX)
			return if i.here then { dir = "none", still = true } else i
		end
	end
	if view.hand and (view.left or 0) > 0 then
		local hx = view.hand.x
		local best, bd = nil, math.huge
		for _, m in self.bot:mobList() do
			if not m.boss and math.abs(m.x - hx) < bd then
				best, bd = m, math.abs(m.x - hx)
			end
		end
		if best and bd < 24 then
			self:note("clock", "바늘이 가리키는 상자 치기")
			self.bot.doing = ("기믹: 바늘이 가리키는 상자(%d)"):format(best.x)
			return { dir = "fight", mob = best }
		end
		return { dir = "none" } -- (바늘을 기다린다 — 다른 상자는 맞지 않는다)
	end
	return nil
end

-- 바닥보다 높은 발판 가운데 x에 가까운 것(그 위로 오르면 바닥을 치는 것을 피한다 — 검은 모래 · 끓는 바닥 · 쌍둥이의 돌진)
function BotBoss:platformNear(x: number, floorY: number)
	local st = self.bot.state
	if not Mesh.ready(st.sceneKey) then
		return nil
	end
	local best, bd = nil, math.huge
	for _, s in Mesh.of(st.sceneKey).surfaces do
		if s.y < floorY - 20 and s.y > floorY - 120 then
			local cx = math.clamp(x, s.x0 + 6, s.x1 - 6)
			local d = math.abs(cx - x) + (floorY - s.y) * 0.5
			if d < bd then
				best, bd = s, d
			end
		end
	end
	return best
end
-- 발판 위로(이미 위면 here)
function BotBoss:toPlatform(x: number, floorY: number)
	local b = self.bot.state.body
	if b.ground and b.y < floorY - 20 then
		return { dir = "none", here = true }
	end
	local s = self:platformNear(b.x, floorY)
	if not s then
		return nil
	end
	return self:go(math.clamp(x, s.x0 + 6, s.x1 - 6), s.y, 6)
end

-- 이름이 그것인 몬스터 가운데 가까운 것(내려앉은 것만 — 나타나는 중(spawn)은 맞지 않는다)
function BotBoss:nearestKind(kind: string)
	local b = self.bot.state.body
	local best, bd = nil, math.huge
	for _, m in self.bot:mobList() do
		if m.kind == kind and m.state ~= "spawn" then
			local d = math.abs(m.x - b.x) + math.abs(m.y - b.y)
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end
-- 보스가 아닌 것(졸개 · 혹 · 심장 · 수레) 가운데 가까운 것
function BotBoss:nearestAdd()
	local b = self.bot.state.body
	local best, bd = nil, math.huge
	for _, m in self.bot:mobList() do
		if not m.boss and m.state ~= "spawn" then
			local d = math.abs(m.x - b.x) + math.abs(m.y - b.y)
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

-- 얼어붙은 검은 발톱: 추위가 셋 쌓이면 켜진 불 곁(±40)으로 가서 녹인다(다 녹으면 보스에게) — 얼음 감옥(둘 이상)은 혼자면 없다
GIM.frost = function(self, bv, lead, view)
	if not view or not view.ctx then
		return nil
	end
	local st = self.bot.state
	local my = (view.cold and view.cold[tostring(st.myId)]) or 0
	local fires = view.ctx.fires
	if not fires then
		return nil
	end
	if my >= 3 or (self.warming and my > 0) then
		self.warming = true
		local fx = fires[view.lit or 1] or fires[1]
		self:note("frost", "켜진 불 곁에서 녹이기")
		self.bot.doing = ("기믹: 추위 %d — 켜진 불(%d)로"):format(my, fx)
		local i = self:go(fx, nil, 28)
		if i.here then
			local m = self:mobOf(lead)
			return if m then { dir = "fight", mob = m, stay = true, still = true } else { dir = "none", still = true }
		end
		return i
	end
	self.warming = false
	return nil
end

-- 쌍둥이 수문장: 마주 달려오기(clash) 동안은 발판 위로 — 하나가 쓰러지면 그 자리에 서서 잠근다(되살아나지 않게)
GIM.twin = function(self, bv, lead, view)
	if not view then
		return nil
	end
	local st = self.bot.state
	local b = st.body
	local floorY = lead.info.y or 176
	if view.lock and view.alone then
		local dm = st.mobs and st.mobs.mobs and st.mobs.mobs[view.lock.mob]
		if dm then
			self:note("twin", "쓰러진 쪽 잠그기")
			self.bot.doing = ("기믹: 쓰러진 수문장(%d) 곁에 서서 잠그기"):format(dm.x)
			local i = self:go(dm.x, floorY, 16)
			return if i.here then { dir = "none", still = true } else i
		end
	end
	if view.clash and os.clock() < view.clash.till then
		self:note("twin", "마주 달려오기 — 발판 위로")
		local i = self:toPlatform(b.x, floorY)
		if i then
			self.bot.doing = "기믹: 마주 달려오기 — 발판 위로"
			return if i.here then { dir = "none", still = true } else i
		end
	end
	return nil
end

-- 불씨 도둑 두목: 내려앉은 폭탄은 쳐서 되돌려 보낸다 · 깨진 단지에서 떨어진 불씨는 밟는다
GIM.thief = function(self, bv, lead, view)
	local bomb = self:nearestKind("thiefbomb")
	if bomb then
		self:note("thief", "폭탄 되받아치기")
		self.bot.doing = ("기믹: 폭탄 되받아치기(%d)"):format(bomb.x)
		return { dir = "fight", mob = bomb }
	end
	if view and view.embers then
		local b = self.bot.state.body
		local best, bd = nil, math.huge
		for _, em in view.embers do
			if em.live ~= false and em.x then
				local d = math.abs(em.x - b.x)
				if d < bd then
					best, bd = em, d
				end
			end
		end
		if best and bd < 300 then
			self:note("thief", "불씨 밟기")
			self.bot.doing = ("기믹: 불씨 밟기(%d)"):format(best.x)
			local i = self:go(best.x, best.y, 6)
			if not i.here then
				return i
			end
		end
	end
	return nil
end

-- 검은 심장의 잔재: 만월의 숨이면 안전한 자리(밝은 기둥) · 검은 맥박이면 켜진 빛줄기 안 · 마지막 수(심장)면 각성기
GIM.seal = function(self, bv, lead, view)
	if not view then
		return nil
	end
	local st = self.bot.state
	local b = st.body
	local now = os.clock()
	if view.safe and view.moonAt and now < view.moonAt + (view.moonT or 4) + 0.3 then
		local sx = nearestX(view.safe, b.x)
		if sx then
			self:note("seal", "만월 — 안전한 자리")
			self.bot.doing = ("기믹: 만월 — 안전한 자리(%d)"):format(sx)
			local i = self:go(sx, nil, math.max(4, (view.w or 40) / 2 - 8))
			if i.here then
				local m = self:mobOf(lead)
				return if m then { dir = "fight", mob = m, stay = true, still = true } else { dir = "none", still = true }
			end
			return i
		end
	end
	local who = view.pulse and now < view.pulse.till and view.pulse.who
	if who and (who[st.myId] or who[tostring(st.myId)]) then
		-- 켜진(또는 곧 켜질) 빛줄기 가운데 가장 먼저 꺼지지 않는 것
		local best, bt = nil, math.huge
		for _, bm in view.beams or {} do
			local on, off = bm.at + bm.warn, bm.at + bm.warn + bm.lit
			if now < off - 0.3 then
				local walk = math.abs(bm.x - b.x) / 92
				if now + walk < off - 0.3 and on < bt then
					best, bt = bm, on
				end
			end
		end
		if best then
			self:note("seal", "빛줄기로 핏줄 태우기")
			self.bot.doing = ("기믹: 핏줄 — 빛줄기(%d)로"):format(best.x)
			local i = self:go(best.x, nil, math.max(3, best.w / 2 - 6))
			return if i.here then { dir = "none", still = true } else i
		end
	end
	if view.heartTill and now < view.heartTill then
		local id = Awaken.idOf(st.who)
		local m = self:mobOf(lead)
		if id and m and not self.awakeUsed then
			self:note("seal", "마지막 수 — 각성기")
			if math.abs(m.x - b.x) <= 56 then
				self.awakeUsed = true
				self.bot.doing = "기믹: 마지막 수 — 각성기"
				return { dir = "cast", skill = id, mob = m }
			end
			return { dir = "fight", mob = m }
		end
	end
	return nil
end

-- 용암 거인: 끓는 바닥(예고 · 넘침)이면 발판 위로 · 혹(대분화) · 심장이 서면 그것부터 친다(보스가 아닌 것)
GIM.lava = function(self, bv, lead, view)
	if not view then
		return nil
	end
	local st = self.bot.state
	local b = st.body
	local now = os.clock()
	local floorY = lead.info.y or 176
	if (view.boilAt and now < view.boilAt + (view.boilT or 3)) or (view.floodTill and now < view.floodTill) then
		self:note("lava", "끓는 바닥 — 발판 위로")
		local i = self:toPlatform(b.x, floorY)
		if i then
			self.bot.doing = "기믹: 끓는 바닥 — 발판 위로"
			if i.here then
				local m = self:nearestAdd() or self:mobOf(lead)
				return if m then { dir = "fight", mob = m, stay = true, still = true } else { dir = "none", still = true }
			end
			return i
		end
	end
	if view.vents or view.heart then
		local add = self:nearestAdd()
		if add then
			self:note("lava", if view.heart then "심장 치기" else "마그마 혹 깨기")
			self.bot.doing = ("기믹: %s(%d, %d)"):format(if view.heart then "심장" else "혹", add.x, add.y)
			return { dir = "fight", mob = add }
		end
	end
	return nil
end

-- ---------- 한 장 ----------
-- 기믹을 해 본 것(보고에 — 보스마다 한 번 적는다)
function BotBoss:note(mod: string, what: string)
	local g = self.stats.gim
	g[mod] = g[mod] or {}
	if not g[mod][what] then
		g[mod][what] = true
		self.bot:line(("기믹: %s"):format(what))
	end
end

-- 화면의 그 몬스터(AI의 몬스터 목록 모양)
function BotBoss:mobOf(m)
	for _, e in self.bot:mobList() do
		if e.id == m.info.id then
			return e
		end
	end
	return nil
end

-- 맞았다(화면의 Hurt): 그때 칠해진 장판 안이었나(밖이면 장판과 판정이 어긋났을 수 있다 — 세어 보고에)
function BotBoss:hurt()
	local st = self.bot.state
	local _, lead = self:boss()
	if not lead or not st.body then
		return -- (보스전에서만 센다 — 사냥터의 몬스터에게 맞은 것은 장판과 상관없다)
	end
	if self.inDanger and os.clock() - self.inDanger < 0.6 then
		self.stats.hitsIn += 1
	else
		self.stats.hitsOut += 1
	end
	-- 그때 보스가 하던 패턴(졸개 · 기믹에 맞은 것도 그때의 패턴으로 센다)
	local name = self:patName(lead)
	self.stats.hitBy[name] = (self.stats.hitBy[name] or 0) + 1
end

-- 보스가 지금 하는 패턴의 이름(예고 · 치기 · 돌진 중이 아니면 「그 밖」)
function BotBoss:patName(m): string
	local S = m.def and m.def.story
	local p = S and S.patterns and S.patterns[m.pat or 0]
	if p and (m.state == "tell" or m.state == "act" or m.state == "dash") then
		return p.name or p.id
	end
	return "그 밖(" .. tostring(m.state) .. ")"
end

-- 블랙박스에 한 줄(0.1초마다): 나(자리 · 땅 · 체력 · 기술 중) | 보스(자리 · 보는 쪽 · 상태 · 패턴) | 내 자리의 장판 | 하려는 것
function BotBoss:record(intent)
	local bot = self.bot
	local _, lead = self:boss()
	if not lead or bot.t - self.recAt < 0.1 then
		return
	end
	self.recAt = bot.t
	local st = bot.state
	local b, me = st.body, st.me
	-- 이 보스의 한 방이 체력의 몇 몫인가(가장 큰 것 — 물약을 그만큼 일찍 마신다: debugBot.luau)
	if self.fightId ~= lead.info.id then
		self.fightId, self.bigHit, self.lastHp = lead.info.id, nil, nil
	end
	if me and me.maxHp and me.maxHp > 0 and me.hp then
		if self.lastHp and me.hp < self.lastHp and not st.dead then
			local f = (self.lastHp - me.hp) / me.maxHp
			if f > (self.bigHit or 0) then
				self.bigHit = f
			end
		end
		self.lastHp = me.hp
	end
	local area = "장판 없음"
	local a, left = self:dangerAt(self.lastAreas or {}, b.x, b.y)
	if a then
		area = ("장판 안 %d~%d 높이 %s 남은 %.2f초"):format(a.lo, a.hi, tostring(a.up), left or 0)
	elseif self.lastAreas and #self.lastAreas > 0 then
		local n = self.lastAreas[1]
		area = ("장판 밖(%d~%d)"):format(n.lo, n.hi)
	end
	local line = ("%d:%04.1f 나 %d,%d%s 체력 %d%%%s | 보스 %d %s %s %s | %s | %s"):format(
		bot.t // 60,
		bot.t % 60,
		b.x,
		b.y,
		if b.ground then "" else " 공중",
		if me and me.maxHp and me.maxHp > 0 then math.floor(100 * (me.hp or 0) / me.maxHp) else 0,
		if st.skill then " 기술 중(" .. tostring(st.skill.id) .. ")" else "",
		lead.x,
		if (lead.dir or 1) < 0 then "←" else "→",
		tostring(lead.state),
		self:patName(lead),
		area,
		if intent then tostring(intent.dir) .. (if intent.dodge then " 피함" else "") else bot.doing
	)
	table.insert(self.box, line)
	while #self.box > 45 do
		table.remove(self.box, 1)
	end
end

-- 보스의 상태가 바뀐 때를 적는다(장마다 — step)
function BotBoss:track(lead)
	if self.seenState ~= lead.state or self.seenPat ~= lead.pat then
		self.seenState, self.seenPat, self.stateAt = lead.state, lead.pat, self.bot.t
	end
end

-- 지금 보스: 상태 · 그 상태가 된 지 몇 초 · 때릴 틈인가(휘청 · 포효 · 묶임 · 박힌 뿔처럼 움직이지 않는 패턴)
function BotBoss:bossNow(): (string?, number, boolean)
	local _, lead = self:boss()
	if not lead then
		return nil, 0, false
	end
	local t = self.bot.t
	self:track(lead)
	local S = lead.def and lead.def.story
	local p = S and S.patterns and S.patterns[lead.pat or 0]
	local open = lead.state == "stagger" or lead.state == "roar" or lead.state == "cry" or (lead.bind or 0) > 0 or (lead.stun or 0) > 0
		or (p ~= nil and p.still == true and lead.state == "act")
	return lead.state, t - (self.stateAt or t), open
end

-- 보스의 지금 패턴이 치기까지 남은 초(예고 중일 때만 — 도약은 내려앉을 때까지 · 물결은 치는 순간 떠나므로 그보다 늦게 닿는다) · 아니면 nil
--  (그리는 코드와 같은 셈: bossView.luau BossFx.left — 연속기 안에서는 줄어든 예고)
function BotBoss:strikeIn(): number?
	local _, lead = self:boss()
	if not lead or lead.state ~= "tell" then
		return nil
	end
	local p = MobsView.patOf(lead)
	if not p or not p.tell then
		return nil
	end
	return p.tell - (lead.tNow or 0) + (if p.leap then p.leap.time else 0)
end

-- 블랙박스의 마지막 줄들(쓰러졌을 때)
function BotBoss:dump(): { string }
	local out = table.clone(self.box)
	table.clear(self.box)
	return out
end

-- 맞은 패턴: 「이름 횟수」 많은 것부터
function BotBoss:hitText(): string
	local list = {}
	for name, n in self.stats.hitBy do
		table.insert(list, { name = name, n = n })
	end
	table.sort(list, function(a, b)
		return a.n > b.n
	end)
	local out = {}
	for _, e in list do
		table.insert(out, ("%s %d"):format(e.name, e.n))
	end
	return table.concat(out, " · ")
end

-- 이번 장에 할 것(보스전이 아니면 nil — 그때는 AI의 보통 사냥)
function BotBoss:step()
	local _, lead = self:boss()
	if lead then
		self:track(lead)
	end
	return self:decide() -- (블랙박스는 debugBot.luau의 한 장 맨 앞에서 — 이 장에 보스 손까지 오지 않아도 적힌다)
end

function BotBoss:decide()
	local bv, lead, mod = self:boss()
	if not bv then
		return nil
	end
	local st = self.bot.state
	local areas, waves = self:seen()
	self.lastAreas = areas
	local lo, hi = bv.lo or 0, bv.hi or 900
	-- ② 기믹이 「여기 서 있어라」인 동안은 피하기보다 기믹(돌 · 뿌리 · 눈 — 그동안 보스는 치지 않는다)
	local view = mod and ({
		sand = st.sand,
		root = st.root,
		whale = st.whale,
		wing = st.wing,
		cart = st.cartView,
		clock = st.clockView,
		frost = st.frost,
		twin = st.twin,
		thief = st.thief,
		seal = st.seal,
		lava = st.lava,
	})[mod]
	local g = mod and GIM[mod]
	local gi = if g then g(self, bv, lead, view) else nil
	if gi and gi.still then
		return gi
	end
	local di = self:dodge(areas, waves, lo, hi)
	if di then
		return di
	end
	if gi then
		return gi
	end
	-- 장판이 칠해져 있는 동안(지금 선 자리는 안전하다): 보스 쪽으로 걸어 장판에 들지 않는다 — 여기서 친다(닿으면 맞고 · 아니면 기다린다).
	--  (사람처럼: 장판이 사라지면 다시 다가간다. 그 전에는 피하자마자 보스에게 걸어가 다시 장판에 들기를 되풀이했다 — 검은 꼬리 6분에 792번)
	for _, a in areas do
		if (a.left or 0) > 0 then
			local m = self:mobOf(lead)
			if m then
				self.bot.doing = "장판이 사라지기를 기다리며 여기서 치기"
				return { dir = "fight", mob = m, stay = true }
			end
		end
	end
	-- 벽에 몰리지 않는다: 보스와 벽 사이가 좁은 쪽에 서 있으면 넓은 쪽으로 건너간다(보스의 앞 장판이 벽까지 닿으면 빠질 데가 없다 —
	--  2026-12-14 검은 뿔 블랙박스: 벽(32)과 보스(99) 사이 38에서 「뿔 올려치기」 32~129에 갇혀 쓰러졌다)
	if #areas == 0 and lead.x and st.body.ground then
		local b = st.body
		local roomL, roomR = lead.x - lo, hi - lead.x
		local side = if b.x < lead.x then -1 else 1
		local mine = if side < 0 then roomL else roomR
		local other = if side < 0 then roomR else roomL
		if mine < BotBoss.TUNE.cramped and other > mine + 60 then
			self.bot.doing = "벽에 몰림 — 보스 건너편으로"
			return { dir = if side < 0 then "right" else "left", dodge = true }
		end
	end
	return nil
end

return BotBoss
