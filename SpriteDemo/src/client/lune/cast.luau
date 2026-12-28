-- 기술의 이펙트를 돌린다 — 공방 시험 탭(dino-workshop/js/lune/luneTab.js)에서 화면에 보이는 쪽만 옮긴 것:
--  "스킬이 쓰는 손잡이 g" · 스킬 진행(구간의 장 번호에 맞춰 일을 터뜨린다) · 날아가는 것 · 늦게 터지는 것 · 화면 효과(흔들림 · 어두워짐 · 번쩍 · 멈칫) · 그리는 차례.
--  사용자 2026-10-08: "시험탭의 이펙트를 게임으로 옮기세요". 직업 묶음(shared/lune/kits)은 시험 탭의 것을 줄마다 옮긴 것이고, 여기서는 그것을 "보이기만" 돌린다:
--    g.hit · g.hitAt = 그 범위에 있는 졸개를 돌려줄 뿐 피해를 주지 않는다(피해 · 숫자는 서버가 정해 보낸다) · g.hurt · g.buff · g.call … = 아무 일도 하지 않는다.
--  그리는 차례(시험 탭의 draw와 같다): [뒤 그림판] 어두워짐 → 뒤의 날아가는 것 → 뒤의 이펙트 → 직업의 drawBack → 졸개에 남은 표시의 뒤쪽 반
--                                    [앞 그림판] 모은 단계 → 앞의 날아가는 것 → 직업의 draw → 앞의 이펙트 → 졸개에 남은 표시의 앞쪽 반 · 표식
--  사람 = actor(나 · 다른 사람). 나: boot.luau가 자리와 상태를 장마다 넣어 준다. 다른 사람: 서버가 알린 기술(Act)을 그 사람의 자리에서 돌린다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local G = require(lune.config.game)
local P = require(lune.sim.physics)
local Fx = require(lune.fx)
local Kitset = require(lune.kitset)
local CHARS = require(lune.data["chars.generated"])
local COMBAT = require(lune.data["combat.generated"])
local LavaGim = require(lune.sim.lavagim) -- 부위가 있는 보스의 겨눌 자리(Gim.aimAt — 2026-11-10)
local BossPat = require(lune.sim.bosspat) -- 발밑의 땅(floorBelow — g.floorY)
local FxArt = require(script.Parent.fxart)
local Sprite = require(script.Parent.sprite)

local floor, max, min, abs, random, sin, cos, sqrt = math.floor, math.max, math.min, math.abs, math.random, math.sin, math.cos, math.sqrt
local function R(v: number): number
	return floor(v + 0.5)
end

local Cast = {}
Cast.__index = Cast
Cast.speed = 1 -- 이펙트의 빠르기(확인용 — 느리게 돌려 화면을 찍는다)

-- 직업 색의 이름("mint" · "pink") → 색 한 벌
function Cast.tone(name: string)
	return Fx.TONE[name] or Fx.TONE.mint
end

-- view = 장면(SceneView — fxBack · fxFront · camX · camY · root) · scene = 장면의 자료(벽을 본다) · effects = 잔상을 남기는 것 · mobs = 졸개들(MobsView)
function Cast.new(view, scene, effects, mobs)
	local self = setmetatable({}, Cast)
	self.view, self.scene, self.effects, self.mobView = view, scene, effects, mobs
	self.fx = Fx.new()
	self.timers, self.shots, self.actors = {}, {}, {}
	self.clock = 0
	self.shakeA, self.shakeT, self.stopT, self.invertT, self.dimA, self.dimT, self.dimLife = 0, 0, 0, 0, 0, 0, 1
	self.sx, self.sy = 0, 0 -- 이번 장의 흔들림(장면이 맵 틀을 이만큼 민다)
	self.own = nil -- 나
	self.sprites, self.spriteN = {}, 0 -- 몸의 실루엣을 덧그리는 그림들(장마다 쓴 만큼만 보인다)
	self.pics, self.picN = {}, 0 -- 아무 그림판의 그림을 색 그대로 덧그리는 그림들(g.spriteOf — 장마다 쓴 만큼만 보인다 · 2026-11-30)
	-- 화면 반전(시험 탭은 한두 장 색을 뒤집는다 — 게임은 뒤집지 못해 흰빛으로 번쩍인다)
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.45
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 90
	flash.Visible = false
	flash.Parent = view.root
	self.flash = flash
	return self
end

-- ---------- 졸개 ----------
local function aliveMob(m): boolean
	return m.state ~= "dead" and m.state ~= "gone" and m.state ~= "spawn"
end

-- 직업 묶음이 읽는 값을 졸개에 얹는다(시험 탭의 졸개와 같은 이름): y 발밑 · h 뜬 높이(게임에는 없다 — 0) · boss · dead(쓰러졌으면 0 이상) · 표시들
local function syncMob(m, dt: number)
	do
		m.id = m.info.id
		m.y = m.info.y
		m.h = m.alt or 0 -- 나는 몬스터는 떠 있는 높이(mobsView가 셈한다)
		m.boss = m.def.boss == true
		m.dead = if aliveMob(m) then -1 else 0
		m.max = m.info.maxHp
		-- 겨눌 자리(용암 거인의 팔 — 손 · 2026-11-10 · 서버 sim/caster.luau의 dress와 같다): 대상을 고르는 거리 · 그림 · 피해 숫자의 자리
		local part = LavaGim.partAt(m.def, m.hp or m.info.hp or m.info.maxHp, m.info.maxHp)
		local aim = part and part.aim
		m.aimX = if aim then m.x + aim[1] else nil
		m.aimTop = if aim then aim[2] else nil
		-- 맞는 상자(서버 mob.hitBox — 지금 부위: 팔 전체 · 2026-12-15 S775 사용자 "용암거인 손이 있는부분이 히트박스라고 제발"): 아래 Cast:box · 날아가는 것이 그 상자로 본다
		--  그 전: 화면은 몸(def.body 116점)을 보스의 자리(벽)에 두고 재서 맞은 그림 · 멈칫이 벽 끝 58점 안에서만 났다
		m.partBox = part and part.box or nil
		m.mark = m.mark or 0
		m.markT = m.markT or 0
		m.bind = max(0, (m.bind or 0) - dt)
		m.bindImm = max(0, (m.bindImm or 0) - dt)
		m.stun = max(0, (m.stun or 0) - dt)
		m.burn = max(0, (m.burn or 0) - dt)
		m.psnT = max(0, (m.psnT or 0) - dt) -- 내 독의 남은 초(리븐 스미는 독 — hitLink.luau · 2026-12-15 S774)
		m.psn = m.psnT > 0 and m.dead < 0
		m.rend = max(0, (m.rend or 0) - dt)
		m.cracks = m.cracks or 0
		if m.mark > 0 then
			m.markT -= dt
			if m.markT <= 0 or m.dead >= 0 then
				m.mark = 0
			end
		end
		if m.dead >= 0 then
			m.cracks, m.bind, m.rend, m.stun, m.burn, m.psnT, m.moons = 0, 0, 0, 0, 0, 0, nil
		end
	end
end
function Cast:syncMobs(dt: number)
	for _, m in self.mobView.mobs do
		syncMob(m, dt)
	end
end
-- 방금 나타나 아직 한 장면도 지나지 않은 적(자리 m.y · 키 m.h가 없다)을 그 자리에서 채운다(2026-12-21 S832 — 게시된 게임의 오류 보고:
--  kits/reaper harvestFx 「attempt to perform arithmetic (sub) on nil」 — 나타난 소식과 쓰러진 소식이 한 장면 안에 같이 오면 syncMobs보다 먼저 이펙트가 그 적을 읽었다).
--  hitLink.luau의 Hits가 적을 찾은 바로 뒤에 부른다
function Cast:ready(m)
	if m.y == nil or m.h == nil then
		syncMob(m, 0)
	end
end

-- 화상(살라맨더 꺼지지 않는 불 — 2026-12-01 밤 S574 · 사용자가 고른 후보 2 「피어오르는 불티」 = 공방 VFX 모음 sb_burn_embers와 같은 점 · 색 · 1초에 12장):
--  몸 둘레에서 불티 열둘이 차례로 솟아 흰 → 노랑 → 주황 → 빨강으로 식으며 흩어진다 · 발밑의 짧은 그을음. (x, y) = 발밑 · sc = 보스면 2
local BURN_AT = { { -13, -4 }, { 12, -10 }, { -6, -18 }, { 9, -24 }, { -11, -28 }, { 3, -6 }, { 0, -32 }, { -3, -12 }, { 14, -20 }, { -14, -16 }, { 6, -14 }, { -8, -8 } }
local BURN_COL = { 0xffffff, 0xffc23d, 0xffc23d, 0xf2561d, 0xf2561d, 0xc9281f } -- (불색 — 공방 fx.js TONE.fire)
local function drawBurn(c, x: number, y: number, sc: number, clock: number)
	local f = floor(clock * 12) % 8
	c:style(0x232931)
	c:rect(x - 11 * sc, y - sc, 23 * sc, sc)
	for i, p in BURN_AT do
		local g = (f + (i - 1) * 3) % 8
		if g <= 5 then
			local xx, yy = p[1] + R(sin((g + i - 1) * 1.3) * 1.5), p[2] - g * 2
			local s = if g < 3 then 1 else 0
			c:style(BURN_COL[g + 1])
			c:rect(x + (xx - s) * sc, y + (yy - s) * sc, (2 * s + 1) * sc, (2 * s + 1) * sc)
			if g < 4 then
				c:style(if g < 2 then 0xf2561d else 0xc9281f)
				c:rect(x + xx * sc, y + (yy + 2) * sc, sc, (if g < 2 then 3 else 2) * sc)
			end
		end
	end
end

-- 그 사람이 겨눌 수 있는 졸개들(2026-12-28 S877 — 사냥터 개인화): 다른 사냥터의 사람(파티가 아닌 사람)의 기술은 내 화면의 몬스터와 상관이 없다 —
--  그 사람은 자기 몬스터를 치고 있다. 그대로 두면 남의 화살이 내 몬스터에 가 박히고, 남의 바인드가 내 몬스터를 묶은 것처럼 보였다.
--  self.apart = othersView의 표({ [번호] = true } — 이름표 「Who」의 field가 나와 다른 사람)
local NONE = {}
function Cast:pack(a: any)
	return if a and self.apart and self.apart[a.id] then NONE else self.mobView.mobs
end

function Cast:alive(a: any)
	local out = {}
	for _, m in self:pack(a) do
		if aliveMob(m) then
			out[#out + 1] = m
		end
	end
	return out
end

-- 그 네모 안의 졸개들(시험 탭의 hitBox와 같은 몸 크기). 피해는 주지 않는다
function Cast:box(xa: number, xb: number, ya: number, yb: number, a: any)
	local out = {}
	for _, m in self:pack(a) do
		if aliveMob(m) then
			local hh, hw = if m.boss then 26 else 12, if m.boss then 12 else 7
			local y = m.info.y
			if m.def.body then -- 새 몬스터: 종류마다의 몸(서버의 room.luau bodyOf와 같다)
				hw, hh = m.def.body[1] / 2 + 1, m.def.body[2]
				y -= (m.def.lift or 0) + (m.alt or 0)
			end
			local pb = m.partBox
			if pb then -- 부위가 있는 보스(용암 거인의 팔): 서버 Room:mobsInBox의 hitBox와 같은 상자(위 syncMobs — 2026-12-15 S775)
				if m.x + pb[1] <= xb and m.x + pb[2] >= xa and m.info.y - pb[3] >= ya and m.info.y - pb[4] <= yb then
					out[#out + 1] = m
				end
			elseif m.x + hw > xa and m.x - hw < xb and y > ya and y - hh < yb then
				out[#out + 1] = m
			end
		end
	end
	return out
end

-- 달 수정(무니 — 2026-11-23 · 서버 sim/caster.luau Caster:runKit과 같은 방식): 묶음의 스킬이 하는 일(fn)을 한 번 돌린 뒤, 묶음이 수정을 내주면(kit.echo) 그 자리를 기준으로 한 번 더 돌린다.
--  그동안(a.echo = 수정의 자리) 손잡이의 g.x · g.y · g.fwd · g.hit · g.nearest가 그 자리를 기준으로 한다 · 화면 흔들림 · 멈칫 · 몸을 옮기는 것은 없다.
--  늦게 터지는 것(g.after) · 날아가는 것(g.shot)은 시작된 때의 자리를 기억한다(아래 Cast:update가 되돌려 준다). id = 그 스킬의 이름표(「가호」의 얼굴은 <이름표>_g)
local function runKit(a, fn, id: string?): any
	local r = fn(a.g) -- (돌려준 것 — 되풀이 타(every)가 true면 그 타가 나갔다: 아래 Cast:update의 용권)
	local c = if id and a.kit and a.kit.echo and not a.echo then a.kit.echo(a.g, id) else nil
	if c then
		a.echo = { x = c.x, y = c.y }
		local ok, err = pcall(fn, a.g)
		a.echo = nil
		if not ok then
			warn("[lune] " .. tostring(id) .. " (crystal): " .. tostring(err))
		end
	end
	return r
end

-- 용권(살라맨더의 강화판 — 2026-11-30 연환): 그 판의 첫 타의 장에서 한 번, 묶음의 enhStrike(주먹에서 뛰쳐나가는 불의 용)를 낸다.
--  공방은 첫 타가 「맞는」 순간이지만 화면은 맞았는지를 모른다 — 첫 타의 장에서 낸다(제가 정한 것)
local function enhStrike(a)
	if a.g.s.enh and not a.enhStruck and a.kit and a.kit.enhStrike then
		a.enhStruck = true
		a.kit.enhStrike(a.g)
	end
end

-- ---------- 사람 ----------
local function makeG(self, a)
	-- art = Aseprite로 그린 그림(점 자료) · authority = 판정을 정하는 쪽인가(화면은 아니다 — 서버가 정한 값을 받아 그린다)
	local g = { fx = self.fx, rnd = random, s = {}, PW = self.view.width, art = FxArt, authority = false }
	-- 기준 자리: 여느 때는 몸의 자리 · 달 수정에서 나가는 중(a.echo)에는 수정의 자리
	local function ox(): number
		return if a.echo then a.echo.x else a.x
	end
	local function oy(): number
		return if a.echo then a.echo.y else a.y
	end
	local GET = {
		x = ox,
		y = oy,
		echo = function()
			return a.echo
		end,
		dir = function()
			return a.dir
		end,
		tone = function()
			return a.tone
		end,
		dashTone = function() -- 대쉬의 잔상 · 속도선만의 색(아르테 — 2026-12-25 S855 · 없는 직업은 nil → 직업 색)
			return a.kit and a.kit.dashTone and Fx.TONE[a.kit.dashTone] or nil
		end,
		ground = function()
			return a.ground
		end,
		-- 발밑의 땅(서버 sim/caster.luau와 같은 셈): 땅에 서 있으면 몸의 자리 그대로
		floorY = function()
			local y = oy()
			return if self.scene then BossPat.floorBelow(self.scene, ox(), y) else y
		end,
		big = function()
			return if a.scale > 1 then 1.5 else 1
		end,
		lv = function()
			return if a.skill then a.skill.lv else 0
		end,
		held = function()
			return if a.skill then a.skill.t else 0
		end,
		clock = function()
			return self.clock
		end,
		toggle = function()
			return a.toggle
		end,
		hero = function()
			return a
		end,
		wskin = function() -- 장착한 캐시 무기(살라맨더의 가득 찬 열기 불꽃 갓이 그 재질의 색 — 2026-11-04)
			return a.wskin
		end,
		riding = function() -- 탈것을 탄 동안(boot · othersView가 안장 위에 작게 그리는 배를 넣는다 — 리븐의 그림자 분신이 따로 걷는다: 2026-10-26)
			return a.rideSize ~= nil
		end,
		sitting = function() -- 의자에 앉은 동안(2026-12-22 S839 사용자 "게이지직업들 의자앉을때 게이지안보이개해라" — boot가 내 캐릭터 · 다른 사람의 a.seated를 장마다 넣는다. 몸은 의자의 자리에 그리는데 게이지는 선 자리에 남았다)
			return a.seated == true
		end,
		cam = function()
			return { x = self.view.camX, y = self.view.camY }
		end,
		-- 내가 쓴 기술인가(2026-12-08 — 화면 전체를 덮는 그림은 내 것에만: 남의 파공권이 내 화면을 깨던 것)
		own = function()
			return a.own == true
		end,
		pose = function() -- 지금 그 사람의 동작 · 장(0부터) — 각성기의 옛 용사가 같은 동작을 크게 따라 한다(2026-11-14 kits/origin.luau)
			return a.pose
		end,
	}
	setmetatable(g, {
		__index = function(_, key)
			local get = GET[key]
			return if get then get() else nil
		end,
	})
	function g.settleY(x: number, y: number): number -- 땅에 놓는 것이 설 높이(2026-12-13 S743 — 서버 sim/room.luau place와 같은 셈)
		return BossPat.settleY(self.scene, x, y)
	end
	function g.fwd(d: number): number
		return ox() + a.dir * d
	end
	function g.hit(from: number, to: number, up: number, down: number, _dmg: number, o)
		local k = if a.scale > 1 then 1.5 else 1
		local bx, by = ox(), oy()
		local x0, x1 = bx + a.dir * from * k, bx + a.dir * to * k
		local out = self:box(min(x0, x1), max(x0, x1), by - up * k, by + down, a)
		if #out > 0 and o and o.stop and a.own and not a.echo then
			self.stopT = max(self.stopT, o.stop) -- 멈칫: 내 타가 닿은 순간 잠깐 선다
		end
		return out
	end
	function g.hitAt(x: number, y: number, hw: number, h: number, _dmg: number, o)
		local out = self:box(x - hw, x + hw, y - h, y + 6, a)
		if #out > 0 and o and o.stop and a.own and not a.echo then
			self.stopT = max(self.stopT, o.stop)
		end
		return out
	end
	function g.hurt(_m, _dmg, _o)
		return true -- 피해는 서버가 준다
	end
	function g.mobs()
		return self:alive(a)
	end
	function g.nearest(range: number, o)
		local bx, by = ox(), oy()
		local from, not_, front = (o and o.from) or bx, o and o["not"], o and o.front
		local best, bd = nil, range
		for _, m in self:alive(a) do
			local mx = m.aimX or m.x -- (부위가 있는 보스는 겨눌 자리 — 2026-11-10)
			if m == not_ or abs(m.y - by) > 60 or (front and (mx - bx) * a.dir < -8) then
				continue
			end
			local d = abs(mx - from)
			if d <= bd then
				bd, best = d, m
			end
		end
		return best
	end
	-- 그 몬스터의 맞는 몸의 반폭(서버 sim/caster.luau의 g.bodyHalf와 같은 셈 — 몸이 없으면 병사 6 · 리븐 암살 연계 2026-12-04)
	function g.bodyHalf(m): number
		local b = m.def and m.def.body
		return if b then b[1] / 2 else 6
	end
	function g.boss()
		local best = nil
		for _, m in self:alive(a) do
			if abs((m.aimX or m.x) - ox()) < 280 and (not best or m.max > best.max) then
				best = m
			end
		end
		return best
	end
	-- 그 몬스터를 겨눌 자리(서버 sim/caster.luau의 g.spot과 같다): 가로 · 머리(땅 위)
	function g.spot(m, top: number?): (number, number)
		if m.aimX then
			return m.aimX, m.y - (m.aimTop or 0)
		end
		return m.x, m.y - (m.h or 0) - (top or 0) -- (뜬 높이가 아직 없는 몬스터 — 재 보기의 빈 방: 0)
	end
	-- 화면 효과는 내가 쓴 기술에만 붙는다(남의 기술이 내 화면을 흔들지 않는다)
	function g.shake(amount: number, t: number)
		if a.own and not a.echo then
			self.shakeA, self.shakeT = max(self.shakeA, amount), max(self.shakeT, t)
		end
	end
	function g.stop(t: number)
		if a.own and not a.echo then
			self.stopT = max(self.stopT, t)
		end
	end
	function g.invert(t: number)
		if a.own and not a.echo then
			self.invertT = t
		end
	end
	-- 화면 가르기(위 Cast:split — 내 기술만): y = 자르는 높이(게임 세계의 점) · dir = 아래 조각이 어긋나는 쪽
	function g.split(y: number, dir: number)
		if a.own then
			self:split(y, dir, a.tone)
		end
	end
	-- 각성기의 화면 깨기(아래 Cast:breakScreen — 내 기술만 · 2026-11-15): kind = 꼴(kits/origin.luau breakSpec) · x, y = 게임 세계의 자리
	function g.breakScreen(kind: string, x: number, y: number)
		if a.own then
			self:breakScreen(kind, x, y, a.tone)
		end
	end
	-- 캐릭터 그림판의 이펙트 그림을 튼다(각성기의 큰 그림 — 공방 fx/origin/originchars.json · 공방 luneTab의 g.play = fx.sprite · effects.luau Effects:play)
	function g.play(who: string, clip: string, x: number, y: number, dir: number, o)
		self.effects:play(who, clip, x, y, dir or a.dir, o)
	end
	function g.dim(amount: number, t: number)
		if a.own then
			self.dimA, self.dimT, self.dimLife = amount, t, t
		end
	end
	function g.after(d: number, fn)
		self.timers[#self.timers + 1] = { t = d, fn = fn, a = a, echo = a.echo } -- (echo = 달 수정에서 나가는 중에 건 것 — 터질 때 그 자리를 되돌린다)
	end
	-- 각성기의 이름(2026-11-14 — kits/origin.luau의 open): 내 것만 화면 위 가운데에 띄운다(client/lune/originBanner.luau)
	function g.banner(name: string)
		if a.own and self.onBanner then
			self.onBanner(name, a.tone)
		end
	end
	function g.shot(o)
		-- 그림만 띄우는 것(sprite = 캐릭터 판의 동작 — 화염 광선의 광선 · 2026-11-04 4차로 옮기며): 판정 없이 그 자리에 그 그림을 튼다(1차의 기술 자료 shots와 같은 길 — effects.luau)
		if o.sprite then
			self.effects:addSprite(a.who, o.sprite, o.x, o.y, o.dir or a.dir, o.life or 0.4, o.fps or 14)
			return o
		end
		local p = { t = 0, acc = 0, hitSet = {}, dir = a.dir, who = a.who, w = 0, h = 0, dmg = 0, life = 1, owner = a, echo = a.echo } -- owner = 쏜 사람(맵을 떠나면 함께 걷는다 — Cast:drop)
		for k, v in o do
			p[k] = v
		end
		self.shots[#self.shots + 1] = p
		return p
	end
	-- 몸을 옮기는 것(내 캐릭터만 — 다른 사람의 자리는 서버가 알려 준다). boot.luau가 control을 넣어 준다
	function g.move(v: number, t: number)
		if a.own and self.control and not a.echo then
			self.control.move(v, t)
		end
	end
	function g.hop(v: number)
		if a.own and self.control and not a.echo then
			self.control.hop(v)
		end
	end
	function g.face(d: number)
		if a.echo then
			return
		end
		a.dir = d
		if a.own and self.control then
			self.control.face(d)
		end
	end
	-- 순간이동: 내 몸은 바로 옮긴다(서버도 같은 스킬을 돌려 그 자리로 옮겨 적는다 — 어긋나면 서버가 Warp로 바로잡는다). 옮긴 자리를 이어지는 이펙트가 바로 읽는다
	function g.teleport(x: number, y: number?): boolean -- y = 그 높이로(없으면 지금 높이 — 2026-10-31 무영 섬)
		if a.echo then
			return false
		end
		if a.own and self.control then
			local nx = self.control.teleport(x, y)
			if nx then
				a.x = nx
				if y then
					a.y = y
				end
				return true
			end
			return false
		end
		return true
	end
	-- 텔레포트(3차 이동기 — 2026-12-27 S869): 몸은 이 순간 도착한 자리로 옮긴다(서버도 같은 셈 — Physics.blink) → 떠난 자리, 닿은 자리.
	--  그리는 자리만 every초마다 steps번에 나눠 간다(아래 Cast.glideX — 그 전과 같은 모습). 남의 몸은 서버가 알려 주는 자리를 이어 그린다(othersView)
	function g.blink(d: number, steps: number, every: number): (number, number)
		local x0 = a.x
		if a.echo then
			return x0, x0
		end
		if a.own and self.control then
			local from, to = self.control.blink(a.dir * d)
			if not from then
				return x0, x0
			end
			a.glide = { x0 = from, x1 = to, t = 0, steps = steps, every = every }
			return from, to
		end
		return x0, if self.scene then P.blink(self.scene, x0, a.y, a.dir * d) else x0 + a.dir * d
	end
	-- 버프 · 스킬 레벨 · 졸개의 표시: 서버가 정한 것을 읽기만 한다
	function g.buff(_id, _dur) end
	function g.has(id: string): boolean
		local b = a.buffs[id]
		return b ~= nil and b.t > 0
	end
	function g.left(id: string): number
		local b = a.buffs[id]
		return if b then b.t else 0
	end
	function g.endBuff(_id) end
	function g.resetCd(_key) end
	function g.sk(id: string): number
		return a.skills[id] or 0
	end
	-- 바인드: 화면의 어림(묶는 것은 서버다 — 졸개의 묶인 시간이 Snap으로 와서 이것을 덮는다. mobsView.luau의 apply)
	function g.bind(m, t: number, kind: string?): boolean
		if (m.bindImm or 0) > 0 then
			return false
		end
		m.bind, m.bindKind, m.bindImm, m.bindAt = t, kind, t + 90, os.clock()
		return true
	end
	function g.call(_name, ...) end -- 서버가 정해 알린다(Cast:call로 온다)
	function g.drag(_m, _x) end -- 졸개를 끌어 옮기는 것은 서버가 한다
	function g.heal(_k) end
	function g.chargeMax(): number
		return if a.kit and a.kit.chargeMax then a.kit.chargeMax(g) else 2
	end
	function g.ghost(color, x: number?) -- x = 그 자리에(없으면 지금 몸의 자리 — 이동기가 지나는 자리마다 남긴다: 2026-12-27 S869)
		local p = a.pose
		if p and self.effects then
			self.effects.ghostK = a.veil
			self.effects:ghost(a.who, p.clip, p.f + 1, x or a.x, a.y, a.dir, Color3.fromRGB(bit32.rshift(color or a.tone.n, 16), bit32.band(bit32.rshift(color or a.tone.n, 8), 255), bit32.band(color or a.tone.n, 255)), a.kit and a.kit.size) -- (size = 줄여 그리는 직업 — 잔상도 그 크기)
			self.effects.ghostK = nil
		end
	end
	-- 잔상을 아무 자리에(리븐의 잔영 베기 — 2026-10-30): 그 동작의 f째 장(0부터)을 (x, y)에 한 색으로 남긴다(잔상처럼 옅어진다)
	function g.shade(clip: string, f: number, x: number, y: number, dir: number, color: number?)
		if self.effects then
			local c = color or a.tone.n
			self.effects.ghostK = a.veil
			self.effects:ghost(a.who, clip, f + 1, x, y, dir, Color3.fromRGB(bit32.rshift(c, 16), bit32.band(bit32.rshift(c, 8), 255), bit32.band(c, 255)))
			self.effects.ghostK = nil
		end
	end
	-- 몸의 한 색 실루엣을 덧그린다(분신 · 굳은 몸의 윤곽 · 사신의 그림자 · 망령): 그 동작의 f째 장(0부터)을 (x, y)에. o = { color, alpha } — 그리는 동안(draw)에만 부른다.
	--  캐릭터들의 층 맨 뒤에 놓인다(몸 뒤). o.scale = 크기(거신)
	-- 그 동작의 장 수(내 캐릭터 그림의 — 없으면 1)
	function g.frames(clip: string): number
		local char = CHARS.chars[a.who]
		local c = char and char.clips[clip]
		return if c then math.max(1, #c.frames) else 1
	end
	function g.sprite(clip: string, f: number, x: number, y: number, dir: number, o)
		self.spriteN += 1
		local sp = self.sprites[self.spriteN]
		if not sp or sp.who ~= a.who then
			if sp then
				sp:destroy()
			end
			sp = Sprite.new(self.view.heroLayer, a.who, 0, true)
			sp.label.Name = "Shade"
			self.sprites[self.spriteN] = sp
		end
		local c = (o and o.color) or a.tone.n
		sp.label.ImageColor3 = Color3.fromRGB(bit32.rshift(c, 16), bit32.band(bit32.rshift(c, 8), 255), bit32.band(c, 255))
		sp.label.ImageTransparency = 1 - ((o and o.alpha) or 1) * (a.veil or 1)
		sp:set(clip, f + 1, x, y, dir, o and o.scale)
	end
	-- 아무 그림판(who)의 그 동작의 f째 장(0부터)을 색 그대로 (x, y)에 그린다 — 그리는 동안(draw · drawBack)에만 부른다: 그 장면에 부르지 않으면 보이지 않는다.
	--  (2026-11-30 살라맨더의 연환: 몸을 감는 불띠 끝의 작은 용 머리 pfx_sl_minihead — 공방 luneTab.js의 g.spriteOf) o = { z(층 — 없으면 그 사람 몸의 바로 앞) · alpha · scale }
	function g.spriteOf(who: string, clip: string, f: number, x: number, y: number, dir: number, o)
		if not Sprite.has(who) then
			return -- 그 그림판이 없다(아직 싣지 않은 그림)
		end
		self.picN += 1
		local sp = self.pics[self.picN]
		if not sp or sp.who ~= who then
			if sp then
				sp:destroy()
			end
			sp = Sprite.new(self.view.heroLayer, who, 1)
			sp.label.Name = "Pic"
			self.pics[self.picN] = sp
		end
		-- o.back = that person's band bottom, under the mount (2026-12-04 S613 - the Reaper's summons: before, hero + 1 = in front of the whole mount except the
		--  mount-back strip, so the mount looked cut into a rectangle around the rider - rideView.luau RideView.BACK)
		sp.label.ZIndex = (o and o.z) or (if o and o.back then (a.bodyZ or 3) - 2 else (a.bodyZ or 2) + 1)
		sp.label.ImageTransparency = 1 - ((o and o.alpha) or 1) * (a.veil or 1) * (if o and o.summon then self.summonVeil or 1 else 1)
		sp:set(clip, f + 1, x, y, dir, o and o.scale)
	end
	return g
end

-- 장면(퀘스트 연출)의 화살 한 대: 내 직업 묶음의 sceneArrow로 그림만 낸다 → 꽂힐 때까지의 초(묶음에 없으면 nil — 2026-12-24 S851 아르테)
function Cast:sceneArrow(from, toX: number, o): number?
	local a = self.own
	if a and a.kit and a.kit.sceneArrow then
		return a.kit.sceneArrow(a.g, from, toX, o)
	end
	return nil
end

-- 사람을 올린다(이미 있으면 그대로). own = 나
function Cast:actor(id: any, who: string, own: boolean?)
	local a = self.actors[id]
	if a and a.who == who then
		return a
	end
	local kit = Kitset.of(who)
	a = { id = id, who = who, kit = kit, tone = Fx.TONE[(kit and kit.tone) or "mint"], x = 0, y = 0, dir = 1, ground = true, vx = 0, vy = 0, scale = 1, alpha = 1, sil = nil, skill = nil, buffs = {}, toggle = false, own = own == true, skills = {}, pose = nil, charge = 0 }
	a.g = makeG(self, a)
	if kit and kit.init then
		kit.init(a.g)
	end
	self.actors[id] = a
	if own then
		self.own = a
	end
	return a
end

function Cast:drop(id: any)
	local a = self.actors[id]
	if a and a.shades then
		for _, sp in a.shades do
			sp:destroy()
		end
	end
	-- 그 사람이 남긴 날아가는 것 · 놓인 것(무니의 수정 수호령 · 리븐의 월영 비수 …)도 걷는다(2026-10-31 사용자 "무니 포탈타고 맵 이동할때 수정 수호령 잔상이남아":
	--  전에는 사람만 걷어 수호령(60초)이 떠난 자리에 남아 계속 그려졌다)
	if a then
		for i = #self.shots, 1, -1 do
			if self.shots[i].owner == a then
				table.remove(self.shots, i)
			end
		end
	end
	self.actors[id] = nil
end

-- 그 사람이 부른 것(g.shot의 summon = 그 스킬 — 무니의 수정 수호령)을 거둔다 · 남은 초(여럿이면 가장 오래 남은 것 · 없으면 0 — 버프 줄이 적는다: 2026-12-23 S849)
function Cast:endSummon(a: any, id: string)
	for _, p in self.shots do
		if p.owner == a and p.summon == id then
			p.dead = true
		end
	end
end
function Cast:summonLeft(a: any, id: string): number
	local left = 0
	for _, p in self.shots do
		if p.owner == a and p.summon == id and not p.dead then
			left = max(left, p.life - p.t)
		end
	end
	return left
end

-- 텔레포트한 몸(g.blink)을 그리는 가로 자리: 몸(x)은 이미 도착해 있고, 그림만 every초마다 한 걸음씩 steps번에 나눠 따라간다. 다 갔거나 몸이 그 자리를 떠났으면(끌려감 · 되돌림 · 맵을 옮김) 몸의 자리
function Cast.glideX(a, x: number, dt: number): number
	local gl = a.glide
	if not gl then
		return x
	end
	gl.t += dt
	local i = floor(gl.t / gl.every + 1e-6) + 1
	if i >= gl.steps or abs(x - gl.x1) > 8 then
		a.glide = nil
		return x
	end
	return gl.x0 + (gl.x1 - gl.x0) * i / gl.steps
end

-- 그 사람의 몸을 그린다 — 버프가 입히는 모습까지(시험 탭이 몸을 그리는 그 줄들):
--   크기(거신의 두 배) · 비치는 몸(그림자 숨기 · 연막 · 저승 걸음) · 한 색 실루엣(sil) · 윤곽을 따라 도는 빛(직업 묶음의 heroGlow — 네 쪽으로 한 점씩 민 실루엣) · 몸에 얹는 색(heroTint)
--  body = 그 사람의 몸 그림(Sprite) · (clip, frame) = 지금의 동작과 장(1부터) · fade = 그 밖의 비침(맞은 직후의 깜빡임 — 0이면 또렷하다)
local GLOW = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local function rgb(c: number): Color3
	return Color3.fromRGB(bit32.rshift(c, 16), bit32.band(bit32.rshift(c, 8), 255), bit32.band(c, 255))
end
function Cast:look(a, body, clip: string, frame: number, x: number, y: number, dir: number, fade: number?)
	local kit, g = a.kit, a.g
	-- rideSize = 탄 동안 줄여 그리는 배(boot — rideView가 돌려준 것) · grow = 힘을 모은 단계마다 커지는 몫(액시온 — 2026-10-28 리마스터 · 그리기만)
	-- size = 그 직업을 그리는 크기(살라맨더 0.9 — 2026-11-30 사용자 "샐래맨더 캐릭터크기가 좀 커 좀줄이자" · "같은디자인, 같은비율로 줄여야지": 그림은 그대로 두고 작게 그린다 · 그리기만)
	local sc = (a.scale or 1) * (a.rideSize or 1) * (1 + (if kit and kit.grow then kit.grow * (a.charge or 0) else 0)) * ((kit and kit.size) or 1)
	a.bodyZ = body.label.ZIndex -- (g.spriteOf가 몸의 바로 앞에 놓는다)
	a.drawX, a.drawY = x, y -- 이번 장에 몸을 그린 자리(순간이동으로 앞서 간 자리가 아니라 — 몸에 붙는 이펙트가 읽는다: 궁수 「바람 타기」 · 2026-12-25 S859)
	local veil = a.veil or 1 -- (흐리게 보기로 한 다른 사람 — viewOpts.luau ViewOpts.veil · 2026-12-29 S885)
	local alpha = 1 - (1 - max(fade or 0, 1 - (a.alpha or 1))) * veil
	body:set(clip, frame, x, y, dir, sc)
	body.label.ImageTransparency = alpha
	local glow = if kit and kit.heroGlow then kit.heroGlow(g) else nil
	local tint = if kit and kit.heroTint then kit.heroTint(g) else nil
	local sil = a.sil
	if veil < 1 then
		glow, tint = nil, nil -- 비치는 몸 뒤로 윤곽 빛의 실루엣이 통째로 드러난다
	end
	if body.melt then
		glow, tint, sil = nil, nil, nil -- 모래시계 의자에서 모래가 된 동안(2026-12-26 S861): 몸의 윤곽 빛 · 실루엣도 없다
	end
	local sh = a.shades
	if not sh then
		if not (glow or tint or sil) then
			return
		end
		-- 덧그리는 실루엣들: 윤곽 빛 넷(몸 뒤) · 실루엣 하나(몸의 자리) · 얹는 색 하나(몸 앞)
		sh = {}
		local z = body.label.ZIndex
		for i = 1, 6 do
			sh[i] = Sprite.new(self.view.heroLayer, a.who, if i <= 4 then max(0, z - 1) elseif i == 5 then z else z + 1, true)
			sh[i].label.Name = "Look"
		end
		a.shades, a.shadeZ = sh, z
	elseif a.shadeZ ~= a.bodyZ then -- 몸의 층이 바뀌었다(내 캐릭터를 맨 앞으로 — 2026-12-29 S885)
		local z = a.bodyZ
		a.shadeZ = z
		for i = 1, 6 do
			sh[i].label.ZIndex = if i <= 4 then max(0, z - 1) elseif i == 5 then z else z + 1
		end
	end
	for i = 1, 4 do
		if glow then
			sh[i]:set(clip, frame, x + GLOW[i][1], y + GLOW[i][2], dir, sc)
			sh[i].label.ImageColor3 = rgb(glow)
		else
			sh[i].label.Visible = false
		end
	end
	if sil then
		sh[5]:set(clip, frame, x, y, dir, sc)
		sh[5].label.ImageColor3 = rgb(sil)
		sh[5].label.ImageTransparency = alpha
		body.label.Visible = false
	else
		sh[5].label.Visible = false
	end
	if tint then
		sh[6]:set(clip, frame, x, y, dir, sc)
		sh[6].label.ImageColor3 = rgb(tint[1])
		sh[6].label.ImageTransparency = 1 - tint[2]
	else
		sh[6].label.Visible = false
	end
end

-- 그 기술의 그 구간이 시작됐다. lv = 모은 단계 · hot = 살라맨더의 강화판으로 쓴 판인가(첫 구간에서만 — 내 것은 boot의 enhOf · 남의 것은 서버의 Act가 알린다)
function Cast:start(a, id: string, seg: number, lv: number?, hot: boolean?)
	local def = a.kit and a.kit.byId[id]
	local s = def and def.segs and def.segs[seg]
	if not s then
		a.skill = nil
		return
	end
	-- 앞 구간에서 이어지는 것이면 그 구간을 닫는다: 다 틀고 넘어가는 구간은 아직 안 터진 장의 이펙트를 마저 내고, 끝날 때의 일을 부른다(몰아치기의 휘두른 시간 …)
	local prev = a.skill
	if prev and prev.def == def and prev.i == seg - 1 then
		local ps = prev.s
		if not (ps.hold or ps.charge or ps.till) then
			for _, e in ps.evs do
				if not prev.fired[e[1]] then
					prev.fired[e[1]] = true
					runKit(a, e[2], def.id)
					enhStrike(a)
				end
			end
		end
		if ps.finish then
			runKit(a, ps.finish, def.id)
		end
	end
	local clip = CHARS.chars[a.who].clips[s.clip]
	a.skill = { def = def, i = seg, s = s, t = 0, lv = lv or 0, fired = {}, acc = 0, last = s.to or (if clip then #clip.frames - 1 else 0) }
	a.charge = lv or 0 -- 모은 단계: 모아 친 구간 동안 커진 몸(액시온 — 다른 사람의 것은 서버가 Act로 알려 준 단계 · 2026-10-28)
	a.chargeP = nil -- 모으는 게이지(내 캐릭터만 — 모으는 구간 동안 boot가 채운다)
	-- 살라맨더의 강화판(2026-11-04): 그 판의 첫 구간에서 정한다 — 묶음은 g.s.enh를 보고 그 기술의 더 큰 모습으로 그리고 · empower = 열기를 모두 쓰는 그림
	if seg == 1 and a.kit and a.kit.empower then
		a.g.s.enh = hot == true
		a.enhStruck = false -- (용권의 용 — 그 판의 첫 타의 장에서 한 번: 아래 enhStrike)
		if hot then
			a.kit.empower(a.g)
		end
	end
	if s.start then
		runKit(a, s.start, def.id)
	end
end

-- 바로 걸리는 것(버프 · 생존기 · 극딜 — 쓰는 동작이 없다): 걸리는 순간의 이펙트
function Cast:instant(a, id: string)
	local def = a.kit and a.kit.byId[id]
	if def and def.cast then
		runKit(a, def.cast, id)
	end
end

-- 그 사람에게 걸린 버프(서버가 알려 준 것)를 받아 적는다. list = { { id, t, dur, x, y } … }
-- 버프를 건 직업의 색(공용은 받은 사람의 색)
local function buffTone(a, id: string)
	local def = COMBAT.buffs[id]
	local kit = def and def.who ~= "all" and Kitset.of(def.who)
	return if kit and kit.tone then Cast.tone(kit.tone) else a.tone
end
function Cast:setBuffs(a, list)
	local old = a.buffs
	a.buffs = {}
	for _, b in list do
		a.buffs[b.id] = { t = b.t, dur = b.dur, x = b.x, y = b.y }
		-- 파티원이 걸어 준 버프가 막 걸렸다: 받은 사람의 몸에도 그 직업 색의 기운이 솟는다(2026-10-24 사용자 "파티케어 스킬 … 적용안되는 버그" —
		--  전에는 건 사람의 몸에만 기운이 보여, 받은 사람은 오른쪽 위 칸 말고는 걸린 줄 몰랐다). 건 자리가 내 자리와 멀거나 다른 직업의 버프면 남이 건 것
		local def = COMBAT.buffs[b.id]
		if def and not old[b.id] and b.dur - b.t < 1.5 and b.x and b.y then
			local byOther = (def.who ~= "all" and def.who ~= a.who) or abs(b.x - a.x) > 24 or abs(b.y - a.y) > 24
			if byOther then
				local tone = buffTone(a, b.id)
				self.fx.aura(a.x, a.y, tone, { r = 12, h = 30, life = 0.6 })
				self.fx.ring(a.x, a.y - 2, 4, 22, tone, { squash = 0.35, back = true, life = 0.5 })
			end
		end
	end
	for id, was in old do
		if not a.buffs[id] then
			-- 죽음의 가호가 쓰러질 피해를 버텨 주고 사라졌다(시간이 남아 있었다): 몸에서 그 색의 빛이 터진다 — 버텨 준 것이 보인다(2026-10-24)
			local def = COMBAT.buffs[id]
			if def and def.fx.ward and was.t > 0.5 then
				local tone = buffTone(a, id)
				self.fx.aura(a.x, a.y, tone, { r = 18, h = 40, life = 0.8 })
				self.fx.ring(a.x, a.y - 14, 6, 34, tone, { squash = 1, back = false, life = 0.45 })
				self.fx.shards(a.x, a.y - 14, 12, tone, { speed = 60, up = 70, kind = "dot", grav = -40, life = 0.7 })
			end
			-- 사라진 것: 끝났을 때의 이펙트(굳었던 빛이 깨져 흩어진다 · 돔이 깨진다)
			if a.kit and a.kit.onBuffEnd then
				a.kit.onBuffEnd(a.g, id)
			end
		end
	end
end

-- 힘이 한 단계 모였다(시험 탭: 단계가 오를 때마다 고리가 오므라든다). full = 키를 누르고 있어 끝까지 모였다(만월로 바로 찬 것은 아니다):
--  화면이 살짝 흔들리고 게이지가 잠깐 흰색으로 깜빡인 채 남는다(2026-10-28 사용자 "차징 풀차징시 살짝 흔들림이 있게" — 1점 · 0.15초 · 0.3초, 제가 정한 값)
function Cast:chargeUp(a, lv: number, full: boolean?)
	a.charge = lv
	self.fx.ring(a.x, a.y - 8, 26 + lv * 8, 4, a.tone, { squash = 1, back = false, life = 0.25 })
	self.fx.shards(a.x, a.y - 8, 4 + lv * 2, a.tone, { speed = 40, up = 60, kind = "dot", grav = -60, life = 0.4 })
	if full then
		a.g.shake(1, 0.15)
		a.gaugeFull = 0.3
	end
end

-- 레벨이 올랐다(2026-12-25 S856 — 사용자 "레벨업 떠오르는 달로 하고" · 시안 셋 가운데 1번): 몸 뒤의 땅에서 초승달이 떠올라 보름달로 차오르고, 희어졌다가 금이 가 조각나 흩어진다(1.2초).
--  스킬 이펙트처럼 굵고 평평한 면(연민트 · 흰 · 금). 그 전 = 금색 빛기둥 · 「LEVEL UP!」 글자(S703 "우리게임이랑 전혀어울리지않아") → 빛의 뿔(S855).
--  그림 = 공방 concept/levelup(raw_lv1 · 1b · 1c → moon_fit.py → take_moon.py). 몸들의 층 맨 아래에 놓여 영웅을 따라간다(몬스터 · 사람을 가리지 않는다). 레벨의 숫자는 위쪽 가운데의 알림이 보인다
function Cast:levelUp(a)
	self.effects:play("pfx_levelmoon", "play", a.x, a.y, 1, { back = true, follow = a })
end

-- 사냥터 정예가 나왔다(2026-10-18 — 시험 탭의 spawnElite와 같다): 그 자리에서 분홍 기운이 솟고 고리가 퍼지며 불티가 오른다
function Cast:eliteRise(x: number, y: number)
	local tone = Cast.tone("pink")
	self.fx.aura(x, y, tone, { r = 16, h = 40, life = 1.1 })
	self.fx.ring(x, y - 2, 4, 30, tone, { squash = 0.35, back = true, life = 0.8 })
	self.fx.shards(x, y - 8, 12, tone, { speed = 26, up = 80, kind = "dot", grav = -60, life = 1 })
end

-- 사출기를 켰다(시험 탭: 켜는 순간 작은 기운)
function Cast:toggled(a)
	self.fx.aura(a.x, a.y, a.tone, { r = 10, h = 16, life = 0.35 })
end

-- 졸개가 맞았다(시험 탭의 hurt): 파편이 튄다. 쓰러졌으면 세모 파편이 터진다. by = 때린 사람의 직업 색
--  dir = 때린 쪽의 반대(몬스터가 밀리는 쪽 — 1 · -1): 불꽃은 때린 쪽으로 조금 치우친 자리에서 퍼지고, 파편은 반대쪽으로 튄다(공방 combat.js의 hit)
--  a = 때린 사람(그 직업의 묶음에 hurtFx가 있으면 색 · 파편의 수 · 튀기 시작하는 거리를 그것으로 — 궁수: 제 터짐 그림이 따로 있어 파편이 겹치면 얼룩으로 보였다 · 1차의 흰 화살에는 흰 파편 · 2026-12-25 S859)
function Cast:hurt(m, tone, big: boolean?, dead: boolean?, dir: number?, a: any?)
	-- 맞은 자리: 부위가 있는 보스(용암 거인의 팔)는 손(겨눌 자리의 가운데 높이 — 2026-11-10) · 아니면 발밑 조금 위
	local x = m.aimX or m.x
	local y = if m.aimTop then m.info.y - math.floor(m.aimTop / 2) else m.info.y
	local H = COMBAT.rules.hit
	local own = a and a.kit and a.kit.hurtFx and a.kit.hurtFx(a.g)
	tone = own and own.tone or tone
	self.fx.pop(x - (dir or 0) * 3, y - 8, tone, { r = if big then H.sparkBig else H.spark, life = 0.14 })
	self.fx.shards(x, y - 7, if own then own.n elseif big then H.shardsBig else H.shards, tone, { speed = 70, up = 40, kind = "mix", life = 0.4, dir = dir or 0, spread = 1.2, r = own and own.r })
	if dead then
		self.fx.shards(x, y - 6, 8, tone, { kind = "tri" })
	end
end

-- 서버가 알린 따로 나가는 타(지금의 1차 — 메아리 도끼 · 표창 · 도깨비불 …). 그 직업 묶음에 이펙트가 있으면 돌리고 true(land = 닿은 순간에 부를 것)
--  e = 그 타의 기록(i 몇째 것 · n 한 번에 나간 수 · hop 튕긴 것 · up 그 사람이 배운 사출기 강화 — 1 하나 더 · 2 셋째 갈래 · 4 넷째 갈래)
function Cast:proc(a, kind: string, m, sx: number, sy: number, land: () -> (), e): boolean
	local fn = a and a.kit and a.kit.procs and a.kit.procs[kind]
	if not fn then
		return false
	end
	-- 남의 것: 그 사람이 배운 강화를 받아 적어 그 모습(큰 도끼 · 불새 …)으로 그린다(내 것은 내 스킬 레벨을 그대로 읽는다)
	local ups = COMBAT.kitUp[a.who]
	if e and e.up and not a.own and ups then
		for role, def in ups do
			local bit = if role == "two" then 1 elseif role == "fast" then 4 else 2
			a.skills[def.id] = if bit32.band(e.up, bit) ~= 0 then 1 else 0
		end
	end
	fn(a.g, m, { sx = sx, sy = sy, land = land, i = e and e.i, n = e and e.n, hop = e and e.hop, sum = e and e.sum, main = e and e.main, face = e and e.face }) -- (sum · main · face = 리퍼의 소환수 — 2026-12-01)
	return true
end

-- 그 사람이 적을 쓰러뜨렸다(서버의 Hits — 2026-10-31 리퍼 리마스터: kits/reaper.luau의 onKillFx = 넋 · 피가 빨려 든다). 그 직업의 그림이 없으면 아무것도 하지 않는다
function Cast:killed(a, m)
	local fn = a and a.kit and a.kit.onKillFx
	if fn then
		fn(a.g, m)
	end
end

-- 화면 가르기(리븐 4차 천지 가르기 — 2026-10-24 사용자 "모니터 잘린다음에잘려야지 선만긋고 흔들리면어떡해"):
--  그 순간의 장면(view.root)을 통째로 둘 복사해 위 · 아래 두 조각(화면 틀의 잘린 틀)에 담고, 위는 등 뒤 · 위로 · 아래는 앞 · 아래로 어긋났다가 다시 붙는다.
--  그동안 진짜 장면은 숨긴다(복사한 조각은 그 순간에 멈춘 모습). 벌어진 틈은 검고 가운데에 빛나는 칼자국 줄. 시험 탭(luneTab.js의 split)과 같은 때 · 같은 폭
--  자르는 줄은 수평이다(Roblox의 화면 틀은 기울인 채로 잘라 내지 못한다 — 시험 탭도 같게 수평)
local SPLIT = { life = 0.45, open = 0.15, hold = 0.7, dx = 16, gap = 5 } -- 초 · 벌어지는 몫 · 붙기 시작하는 몫 · 앞뒤로 어긋나는 점 · 위아래로 벌어지는 점
function Cast:split(wy: number, dir: number, tone)
	local view = self.view
	local root = view.root
	local parent = root and root.Parent
	if self.splitFx or not parent then
		return
	end
	local W, H = G.VIEW_W, G.VIEW_H
	local cut = math.clamp(R(wy - view.camY), 40, H - 40)
	local box = Instance.new("Frame") -- 조각들을 담는 틀(장면이 바뀌면 SceneView:destroy가 같이 지운다)
	box.Name = "Split"
	box.BackgroundColor3 = Color3.fromRGB(5, 7, 10) -- 벌어진 틈의 빛깔
	box.BorderSizePixel = 0
	box.Size = UDim2.fromScale(1, 1)
	box.ZIndex = root.ZIndex + 1
	box.Parent = parent
	view.splitBox = box
	local pieces = {}
	for i, part in { { 0, cut }, { cut, H - cut } } do
		local clip = Instance.new("Frame")
		clip.Name = "Piece" .. i
		clip.BackgroundTransparency = 1
		clip.BorderSizePixel = 0
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromOffset(0, part[1])
		clip.Size = UDim2.fromOffset(W, part[2])
		clip.ZIndex = 2
		clip.Parent = box
		local copy = root:Clone()
		copy.Position = UDim2.fromOffset(0, -part[1])
		copy.Visible = true
		copy.Parent = clip
		pieces[i] = clip
	end
	local function bar(h: number, color: Color3, z: number): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Size = UDim2.new(1, 0, 0, h)
		f.Position = UDim2.fromOffset(0, cut - h // 2)
		f.ZIndex = z
		f.Parent = box
		return f
	end
	local function rgb(c): Color3
		return Color3.fromRGB(bit32.rshift(c, 16) % 256, bit32.rshift(c, 8) % 256, c % 256)
	end
	local glow = bar(6, rgb(tone and tone.n or 0x3effd7), 1)
	local line = bar(2, Color3.new(1, 1, 1), 3)
	root.Visible = false
	self.splitFx = { t = 0, cut = cut, dir = if dir < 0 then -1 else 1, pieces = pieces, box = box, glow = glow, line = line, root = root }
end
local function endSplit(self)
	local s = self.splitFx
	self.splitFx = nil
	if s.box.Parent then
		s.box:Destroy()
	end
	if self.view.splitBox == s.box then
		self.view.splitBox = nil
	end
	if s.root.Parent then
		s.root.Visible = true
	end
end
function Cast:stepSplit(dt: number)
	local s = self.splitFx
	if not s then
		return
	end
	s.t += dt
	local k = s.t / SPLIT.life
	if k >= 1 or not s.root.Parent then
		endSplit(self)
		return
	end
	local open = if k < SPLIT.open then k / SPLIT.open elseif k < SPLIT.hold then 1 else max(0, 1 - (k - SPLIT.hold) / (1 - SPLIT.hold))
	local dx, gap = R(SPLIT.dx * open) * s.dir, R(SPLIT.gap * open)
	s.pieces[1].Position = UDim2.fromOffset(-dx, -gap)
	s.pieces[2].Position = UDim2.fromOffset(dx, s.cut + gap)
	s.line.BackgroundTransparency = 1 - open
	s.glow.BackgroundTransparency = 1 - 0.5 * open
end

-- 각성기의 화면 깨기(2026-11-15 — 사용자 "왜 다 같은 형식으로 이상한 장면식으로 만들었는지?" → 직업마다 다른 꼴 · 공방 luneTab.js의 breakFx와 같은 때 · 같은 꼴):
--  그 순간의 장면(view.root)을 조각(kits/origin.luau breakSpec의 pieces — 화면 틀의 네모)마다 하나씩 복사해 담고, 조각마다 그 꼴대로 움직인다.
--  mode "shift" = 진짜 장면을 감추고 조각만(벌어진 틈은 gap 색) · "fall" = 진짜 장면은 그대로 두고 그 위의 조각이 떨어지며 드러난다. 조각의 가장자리(edges)는 조각과 같이 움직이는 빛 줄
local Origin = require(ReplicatedStorage.shared.lune.kits.origin)
function Cast:breakScreen(kind: string, wx: number, wy: number, tone)
	local view = self.view
	local root = view.root
	local parent = root and root.Parent
	if self.breakFx or self.splitFx or not parent then
		return
	end
	local spec = Origin.breakSpec(kind, wx - view.camX, wy - view.camY, tone or Fx.TONE.mint)
	if not spec then
		return
	end
	local box = Instance.new("Frame") -- 조각들을 담는 틀(장면이 바뀌면 SceneView:destroy가 같이 지운다 — view.splitBox)
	box.Name = "Break"
	box.BorderSizePixel = 0
	box.Size = UDim2.fromScale(1, 1)
	box.ZIndex = root.ZIndex + 1
	if spec.mode == "shift" then
		box.BackgroundColor3 = Color3.fromRGB(bit32.rshift(spec.gap, 16) % 256, bit32.rshift(spec.gap, 8) % 256, spec.gap % 256)
		box.BackgroundTransparency = 0
	else
		box.BackgroundTransparency = 1
	end
	box.Parent = parent
	view.splitBox = view.splitBox or box
	local parts = {}
	for i, p in spec.pieces do
		local clip = Instance.new("Frame")
		clip.Name = "Piece" .. i
		clip.BackgroundTransparency = 1
		clip.BorderSizePixel = 0
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromOffset(p.x, p.y)
		clip.Size = UDim2.fromOffset(p.w, p.h)
		clip.ZIndex = 2
		clip.Parent = box
		local copy = root:Clone()
		copy.Position = UDim2.fromOffset(-p.x, -p.y)
		copy.Visible = true
		copy.Parent = clip
		local edges = {}
		for j, e in p.edges do
			local f = Instance.new("Frame")
			f.Name = "Edge" .. j
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.fromRGB(bit32.rshift(e.c, 16) % 256, bit32.rshift(e.c, 8) % 256, e.c % 256)
			f.Position = UDim2.fromOffset(e.x, e.y)
			f.Size = UDim2.fromOffset(e.w, e.h)
			f.BackgroundTransparency = 1
			f.ZIndex = root.ZIndex + 5
			f.Parent = clip
			edges[j] = f
		end
		parts[i] = { clip = clip, edges = edges, p = p }
	end
	if spec.mode == "shift" then
		root.Visible = false
	end
	self.breakFx = { t = 0, spec = spec, box = box, parts = parts, root = root }
	self:stepBreak(0)
end
local function endBreak(self)
	local b = self.breakFx
	self.breakFx = nil
	if b.box.Parent then
		b.box:Destroy()
	end
	if self.view.splitBox == b.box then
		self.view.splitBox = nil
	end
	if b.root.Parent then
		b.root.Visible = true
	end
end
function Cast:stepBreak(dt: number)
	local b = self.breakFx
	if not b then
		return
	end
	b.t += dt
	if b.t >= b.spec.life or not b.root.Parent then
		endBreak(self)
		return
	end
	for _, part in b.parts do
		local p = part.p
		local dx, dy = p.at(b.t)
		part.clip.Position = UDim2.fromOffset(p.x + dx, p.y + dy)
		for j, e in p.edges do
			part.edges[j].BackgroundTransparency = 1 - math.clamp(e.a(b.t), 0, 1)
		end
	end
end

function Cast:update(dt: number)
	self:stepSplit(dt) -- (멈칫과 상관없이 진짜 시간으로)
	self:stepBreak(dt)
	dt *= Cast.speed
	self.shakeT = max(0, self.shakeT - dt)
	if self.shakeT == 0 then
		self.shakeA = 0
	end
	self.invertT = max(0, self.invertT - dt)
	self.dimT = max(0, self.dimT - dt)
	local sh = if self.shakeT > 0 then self.shakeA else 0
	self.sx, self.sy = R((random() * 2 - 1) * sh), R((random() * 2 - 1) * sh * 0.6)
	self:syncMobs(dt)
	if self.stopT > 0 then
		self.stopT -= dt -- 멈칫: 맞는 순간 이펙트가 잠깐 선다
		return
	end
	self.clock += dt
	local timers = self.timers
	for i = #timers, 1, -1 do
		local t = timers[i]
		t.t -= dt
		if t.t <= 0 then
			table.remove(timers, i)
			if t.a then
				t.a.echo = t.echo
			end
			t.fn()
			if t.a then
				t.a.echo = nil
			end
		end
	end
	for _, a in self.actors do
		local g = a.g
		if a.gaugeFull then
			a.gaugeFull = if a.gaugeFull > dt then a.gaugeFull - dt else nil
		end
		for _, b in a.buffs do
			b.t = max(0.01, b.t - dt) -- 끝나는 것은 서버가 알린다(그때까지는 걸려 있는 모습이다)
		end
		if a.kit and a.kit.tick then
			a.kit.tick(g, dt)
		end
		-- 스킬 진행: 구간의 장 번호에 맞춰 일을 터뜨린다
		local sk = a.skill
		if sk then
			local s = sk.s
			local haste = if s.charge or s.fixed then 1 else (a.haste or 1) -- (fixed = 그림의 때에 맞춘 구간 — 살라맨더 화산권 2026-11-30) 공격 속도 버프: 동작 · 타격 시점 · 되풀이 타격 간격이 빨라진다(힘 모으기 구간은 그대로)
			sk.t += dt * haste
			local f = (s.from or 0) + floor(sk.t * (s.fps or 14))
			for _, e in s.evs do
				if f >= e[1] and not sk.fired[e[1]] then
					sk.fired[e[1]] = true
					runKit(a, e[2], sk.def.id)
					enhStrike(a)
				end
			end
			if s.every then
				sk.acc += dt * haste
				while sk.acc >= s.every[1] do
					sk.acc -= s.every[1]
					-- 되풀이 타가 나갔다(묶음이 true를 돌려준다)면 그것도 「첫 타」다(2026-12-08 제보 "폭주 후 난타 1타, 해일로 캔슬하면 용권 안나가용 … 폭주 불덩이는 1타에도 용권이 잘 나간다":
					--  그 전에는 장(ev)의 타에서만 용을 내어, 발톱이 되풀이 타인 난타는 마무리에서야 용이 나왔다 — 첫 발톱에서 끊으면 용권의 용이 한 번도 나오지 않았다)
					if runKit(a, s.every[2], sk.def.id) == true then
						enhStrike(a)
					end
				end
			end
			-- 끝: 보통 구간은 마지막 장을 넘기면. 누르고 있는 구간 · 모으는 구간 · 조건을 기다리는 구간은 다음 구간이 시작되면 바뀐다(안 오면 max에서 끝난다)
			local done
			if s.loop then
				done = sk.t >= s.dur
			elseif s.hold or s.charge or s.till then
				done = sk.t >= (s.max or 3)
			else
				done = f > sk.last
			end
			if done then
				if s.finish then
					s.finish(g)
				end
				if a.skill == sk then
					a.skill = nil
					a.charge = 0
					a.chargeP = nil
				end
			end
		end
	end
	-- 날아가는 것 · 놓인 것 · 따라다니는 것
	local shots = self.shots
	for i = #shots, 1, -1 do
		local p = shots[i]
		p.t += dt
		if p.owner then
			p.owner.echo = p.echo -- (달 수정에서 나간 것은 그 자리를 기억한다 — 이 것의 일이 끝나면 아래에서 되돌린다)
		end
		local gone = false
		if p.target then -- 쫓아가는 것: 닿으면 onReach
			local tm = p.target
			local tx, ty = tm.aimX or tm.x, tm.y - (tm.aimTop or (tm.h + (if tm.boss then 14 else 7))) -- (용암 거인의 팔: 손으로 — 서버 sim/caster.luau와 같다 · 2026-12-15 S775)
			local d = sqrt((tx - p.x) ^ 2 + (ty - p.y) ^ 2)
			if tm.dead >= 0 then
				table.remove(shots, i)
				continue
			end
			if d < 6 then
				if p.onReach then
					p.onReach(p)
				end
				table.remove(shots, i)
				continue
			end
			local sp = (p.speed or 200) * dt
			p.x += ((tx - p.x) / d) * sp
			p.y += ((ty - p.y) / d) * sp + (p.curl or 0) * sin(p.t * 12) * dt
		else
			if p.g then
				p.vy = (p.vy or 0) + p.g * dt
			end
			p.x += (p.vx or 0) * dt
			p.y += (p.vy or 0) * dt
		end
		if p.update then
			p.update(p, dt)
		end
		if p.every then
			p.acc += dt
			while p.acc >= p.every[1] do
				p.acc -= p.every[1]
				p.every[2](p)
			end
		end
		if p.dmg ~= 0 then
			local boxUp, boxDown = p.up or p.h / 2, if p.up then p.down or 6 else p.h / 2 -- (서버 sim/caster.luau와 같은 셈 — S732)
			for _, m in self:pack(p.owner) do
				-- 몸의 크기: 서버와 같은 셈(2026-12-25 S860 — 그 전에는 종류와 상관없이 반폭 7 · 높이 12(보스 26)로 보아, 키가 크거나 떠 있는 적은 서버에서는 맞는데 화면의 맞은 그림이 안 났다)
				local hh, hw, lift = if m.boss then 26 else 12, 7, m.h
				if m.def.body then
					hw, hh, lift = m.def.body[1] / 2 + 1, m.def.body[2], (m.def.lift or 0) + (m.alt or 0)
				end
				local pb = m.partBox
				if pb then -- 용암 거인의 팔: 서버와 같은 부위 상자(2026-12-15 S775)
					if m.dead >= 0 or m.x + pb[1] > p.x + p.w / 2 or m.x + pb[2] < p.x - p.w / 2 or m.y - pb[3] < p.y - boxUp - 2 or m.y - pb[4] > p.y + boxDown then
						continue
					end
				elseif m.dead >= 0 or abs(m.x - p.x) > p.w / 2 + hw or m.y - lift < p.y - boxUp - 2 or m.y - lift - hh > p.y + boxDown then
					continue
				end
				local was = p.hitSet[m]
				if was ~= nil and not (p.tick and p.t - was >= p.tick) then
					continue
				end
				p.hitSet[m] = p.t
				if p.onHit then
					p.onHit(p, m)
				end
			end
		end
		local wall = ((p.vx or 0) ~= 0 or (p.vy or 0) ~= 0) and not p.ghost and P.cell(self.scene, floor(p.x / G.TILE), floor(p.y / G.TILE)) == "#"
		if wall and p.step then -- (낮은 단은 넘어간다 — 서버 sim/caster.luau와 같은 셈)
			for k = 1, p.step() do
				if P.cell(self.scene, floor(p.x / G.TILE), floor(p.y / G.TILE) - k) ~= "#" then
					wall = false
					break
				end
			end
		end
		if p.dead or p.t >= p.life or wall or gone then
			if p.finish then
				p.finish(p, wall)
			end
			table.remove(shots, i)
		end
	end
	for _, a in self.actors do
		a.echo = nil -- (달 수정에서 나간 것의 자리 — 위에서 것마다 얹었다)
	end
	self.fx.update(dt)
end


function Cast:draw()
	local view = self.view
	local back, front = view.fxBack, view.fxFront
	local top = view.fxTop -- (맨 위 — p.top인 것만: 무니의 달 수정 · 2026-12-07 S665. 없으면 앞의 것 맨 끝에)
	local cx, cy = view.camX, view.camY
	back:begin(cx, cy)
	front:begin(cx, cy)
	if top then
		top:begin(cx, cy)
	end
	self.spriteN = 0
	self.picN = 0
	self.flash.Visible = self.invertT > 0
	local own = self.own
	-- 큰 기술 · 극딜: 배경을 어둡게 눌러 네온이 도드라지게
	local dim = if self.dimT > 0 then self.dimA * min(1, self.dimT / (self.dimLife * 0.25), (self.dimLife - self.dimT) / 0.12) else 0
	if own and own.kit and own.kit.dim then
		dim = max(dim, own.kit.dim(own.g) or 0)
	end
	if dim > 0 then
		back:alpha(dim)
		back:style(0x12161c)
		back:rect(cx - 8, cy - 8, G.VIEW_W + 16, G.VIEW_H + 16)
		back:alpha(1)
	end
	-- 다른 사람을 흐리게(2026-12-29 S885): 몸에 붙은 것(drawBack · draw) · 따라다니는 것(p.near)만 — 날아가는 기술 · 세워 둔 것은 그대로
	for _, p in self.shots do
		if p.back and p.draw then
			p.draw(back, p)
		end
	end
	self.fx.draw(back, true)
	for _, a in self.actors do
		if a.kit and a.kit.drawBack then
			back:setVeil(a.veil or 1)
			a.kit.drawBack(back, a.g)
			back:setVeil(1)
		end
	end
	local kit = own and own.kit
	if kit then
		for _, m in self.mobView.mobs do
			if m.dead and m.dead < 0 then
				local sc = if m.boss then 2 else 1
				if kit.drawMarks then
					kit.drawMarks(back, own.g, m, sc, false)
				end
				if m.bind > 0 and kit.drawBind then
					kit.drawBind(back, own.g, m, sc, false) -- 바인드: 휘감는 기운의 뒤쪽 반
				end
			end
		end
	end
	-- 모으는 게이지(내 캐릭터 — 2026-10-28 사용자 "점으로 1,2,3 단계로 하는게아니라 게이지로 차오르는게 보이게"): 머리 위에 20 x 4점 —
	--  어두운 테두리 안에 모은 만큼 밝은 색이 차오른다(단계로 칸을 나누지 않는다). 끝까지 차면 흰색으로 깜빡이며 잠깐 남는다(gaugeFull — 위 chargeUp)
	for _, a in self.actors do
		local p = if a.gaugeFull then 1 else a.chargeP
		if p then
			local sc = (a.scale or 1) * (1 + (if a.kit and a.kit.grow then a.kit.grow * a.charge else 0)) -- 커진 몸의 머리 위
			local x, y = R(a.x) - 10, R(a.y) - R(20 * sc) - 4 -- 머리(몸 키 17점쯤) 위로 7 ~ 9점(공방 시험 탭의 그림으로 맞춘 자리)
			front:alpha(1)
			front:style(a.tone.d)
			front:rect(x, y, 20, 4)
			local w = floor(18 * math.clamp(p, 0, 1) + 0.5)
			if w > 0 then
				front:style(if p >= 1 and floor(self.clock * 12) % 2 == 0 then a.tone.w else a.tone.l)
				front:rect(x + 1, y + 1, w, 2)
			end
		end
	end
	for _, p in self.shots do
		if not p.back and not p.top and p.draw then
			local v = if p.near and p.owner then (p.owner.veil or 1) * (self.summonVeil or 1) else 1 -- (near = 따라다니는 소환수)
			if v < 1 then
				front:setVeil(v)
			end
			p.draw(front, p)
			if v < 1 then
				front:setVeil(1)
			end
		end
	end
	for _, a in self.actors do
		if a.kit and a.kit.draw then
			front:setVeil(a.veil or 1)
			a.kit.draw(front, a.g)
			front:setVeil(1)
		end
	end
	self.fx.draw(front, false)
	for _, m in self.mobView.mobs do
		if not (m.dead and m.dead < 0) then
			continue
		end
		local sc = if m.boss then 2 else 1
		local top, mx = R(m.y - m.h) - 13 * sc, R(m.aimX or m.x) -- (용암 거인의 팔: 손 위 — 2026-12-15 S775)
		if kit then
			if kit.drawMarks then
				kit.drawMarks(front, own.g, m, sc, true) -- (리븐: 뒤 차례에 새 표식을 받아 적고 · 여기 앞에 중독 · 머리 위 초승달 — 2026-12-15 S774)
			end
			if m.bind > 0 and kit.drawBind then
				kit.drawBind(front, own.g, m, sc, true) -- 앞쪽 반
			end
		end
		if (m.burn or 0) > 0 then
			drawBurn(front, mx, R(m.y - m.h), sc, self.clock)
		end
		if m.stun > 0 then
			front:style(0xeef6f6)
			for i = 0, 2 do
				local a = self.clock * 6 + i * 2.1
				front:rect(R(mx + cos(a) * 6), R(top - 3 + sin(a) * 2), 1, 1)
			end
		end
		-- (표식은 리븐 묶음의 drawMarks가 그린다 — 몸에 박힌 칼날 조각 · 2026-12-15 S772. 그 전: 머리 위 민트 초승달 2026-10-30 · 그보다 전: 여기서 작은 + 셋)
	end
	-- 맨 위(p.top — 무니의 달 수정): 캐릭터 · 졸개 · 다른 이펙트 · 맵의 앞 소품 · 이름표에도 가려지지 않게 마지막에(2026-12-07 S665)
	for _, p in self.shots do
		if p.top and not p.back and p.draw then
			p.draw(top or front, p)
		end
	end
	for i = self.spriteN + 1, #self.sprites do
		self.sprites[i].label.Visible = false
	end
	for i = self.picN + 1, #self.pics do
		self.pics[i].label.Visible = false
	end
	back:present()
	front:present()
	if top then
		top:present()
	end
end

return Cast
