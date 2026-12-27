-- 2~4차의 쓰는 스킬(사냥기 · 보스기 · 따로 쓰는 공격기 · 큰 기술 · 바인드 · 회복)을 서버에서 돌린다.
--  사용자 2026-10-08: "2~4차 사출기, 설치기, 버프 다 옮겨야합니다" → "작업 이어서 하세요"(남은 2~4차).
--  동작과 판정은 직업 묶음(shared/lune/kits — 공방 시험 탭의 kits/*.js를 줄마다 옮긴 것)의 그 스킬이다. 화면(client/lune/cast.luau)은 같은 묶음을 "보이기만" 돌리고,
--  여기서는 "진짜로" 돌린다: g.hit · g.hitAt · g.hurt가 피해를 주고, g.bind가 묶고, g.teleport가 자리를 옮기고, g.s의 영혼 · 열기 · 수정은 캐릭터 · 방의 것이다.
--  구간은 화면이 잇는다(Skill 패킷 — 누르고 있는 구간을 뗀 때 · 이어 누른 때 · 땅에 닿은 때는 화면만 안다). 여기서는 그 구간이 너무 이르지 않은지만 보고,
--  구간 안의 일(장 번호에 걸린 타 · 되풀이 타 · 늦게 터지는 것 · 날아가는 것)은 서버의 시간으로 터뜨린다.
--  피해: 묶음에 적힌 값(3 · 6 · 12 …)은 "몫"이다. 스킬마다 빈 방에서 열 번 써 보고(profile) "붙어 있는 적 한 마리가 다 맞았을 때의 몫의 합 W"와 "한 번 쓰는 시간 T"를 재서,
--   몫 w인 타의 피해 = 스탯 공격력(2026-10-15 — 예전의 전투력) x rate x (T + cdTime) x 스킬 레벨의 세기 x w / W — 그 합이 설계의 피해(공방 design/combat.js의 CASTRULE)가 된다.
--  사출기 · 표식 · 영혼 · 열기 · 수정처럼 "맞힌 뒤에 따라붙는 것"은 묶음의 onHit이 아니라 1차와 같은 길(Room:kitAfter — 수치는 KIT1 · KITUP)로 붙는다.
local root = script.Parent.Parent
local COMBAT = require(root.data["combat.generated"])
local CHARS = require(root.data["chars.generated"])
local G = require(root.config.game)
local Kitset = require(root.kitset)
local Hero = require(script.Parent.hero)
local Kit = require(script.Parent.kit)
local Buffs = require(script.Parent.buffs)
local Passives = require(script.Parent.passives)
local Physics = require(script.Parent.physics)
local Lines = require(script.Parent.lines) -- 타수 나누기(한 타를 여러 줄로)
local Seal = require(script.Parent.sealgim) -- 잠든 첫 용(2026-11-14): 열린 심장에는 각성기만 닿는다 — 맞힌 사람마다 봉인 한 칸
local LavaGim = require(script.Parent.lavagim) -- 부위가 있는 보스의 겨눌 자리(Gim.aimAt — 2026-11-10)
local BossPat = require(script.Parent.bosspat) -- 발밑의 땅(floorBelow — g.floorY)

local CAST = COMBAT.cast
local RULE = COMBAT.castRule
local RULES = COMBAT.rules
local KIT = COMBAT.kit

local floor, max, min, abs, sqrt, sin = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin
local SUB = 1 / 60 -- 한 걸음을 이보다 잘게 나눠 돌린다(빠르게 날아가는 것이 적을 건너뛰지 않게)
local GRACE = 0.3 -- 구간이 제 시간을 다 쓴 뒤 다음 구간의 알림을 기다리는 시간(초)
local EARLY = 0.15 -- 화면의 시계가 이만큼 앞서 있어도 받는다(초)
-- 모으는 구간의 「뗐다」를 서버가 그 구간을 닫은 뒤에도 기다리는 시간(초 — 보통 구간은 0.2). 끝까지 모으면 서버는 GRACE 뒤에 구간을 닫는데,
--  화면이 멈칫하면(한 화면에 STEP 5걸음까지만 따라잡는다 — boot.luau) · 네트워크가 흔들리면 화면의 「뗐다」가 그보다 늦게 온다(2026-10-29 제보 — 아래 begin)
local LATE_CHARGE = 30 -- 2026-11-05 사용자 제보("엑시온 4차 사냥스킬을 날렸을때 이펙트는 무조건 맞는 위치에있는데 데미지가 안들어가는 문제"): 끝까지 모은 뒤 1초 넘게 누르고 있다가 떼면
--  서버가 「뗐다」를 버려 화면의 초승달만 날아갔다(시험: 3초 모으면 피해 0 · 1.6초까지는 들었다). 다른 기술을 쓰기 전까지는 늦게 떼어도 받는다(단계는 끝까지 모은 것 — 그 구간에서 흐른 시간) · 1.0 → 30초
-- 모아 친 한 방(모으는 구간 바로 다음의 마지막 구간) 뒤의 다음 스킬은 이만큼 일찍 와도 받는다(초 — 남은 타는 그 자리에서 터뜨린다 · 보통은 EARLY).
--  2026-11-03 사용자 제보(액시온: 전투 호흡을 건 채 초승달 가르기 · 다른 기술을 끝까지 모아 쓰면 이펙트는 나가는데 피해가 없다): 키를 누른 채 이어 쓰면 화면은 한 방이 끝나자마자
--  다음 판을 시작하는데, 「뗐다」가 늦게 닿았거나 다음 판의 알림이 빨리 닿아 서버의 한 방이 0.15초 넘게 남아 있으면 다음 판의 첫 구간을 버렸다 — 그 판의 「뗐다」도 버려져
--  화면은 끝까지 모아 친 그림을 그렸지만 피해가 없었다(조사: 여섯 기술 모두 0.2초 일찍이면 0마리 · 0.12초면 그대로). 모아 친 한 방에만 넓힌다(다른 기술은 앞당겨 빨라지지 않게 그대로)
local CHAIN_CHARGED = 0.35
local BIG_W = 12 -- 센 타격으로 치는 몫(시험 탭: 12 넘는 피해는 직업의 밝은 색으로 뜬다)
local PULL = 1 / 3.9 -- 시험 탭의 끌어당기는 빠르기(도트/초 — 0.02^t로 줄어든다)를 옮겨지는 거리로 바꾼다(1 / ln 50)
local TRIALS = 10 -- 재 볼 때 쓰는 횟수(다섯 번째마다 터지는 것 같은 것까지 고르게 든다)
local EMPTY = {}
local NOOP = function() end
local FX = setmetatable({}, {
	__index = function()
		return NOOP
	end,
})
local TONE = { n = 0, l = 0, w = 0, d = 0 }

local Caster = {}
Caster.__index = Caster
Caster.data = CAST
Caster.makeDry = nil :: any -- 재 볼 때 쓰는 빈 방을 짓는 함수(sim/room.luau가 넣어 준다 — 여기서 방을 부르면 서로 물린다)

local function aliveMob(m): boolean
	return m.state ~= "dead" and m.state ~= "gone" and m.state ~= "spawn"
end

-- 몸을 옮기는 스킬(g.move · g.teleport를 부른 적이 있는 것 — 2026-10-18 검토): 서버의 onMove가 이 스킬을 쓴 직후에만 먼 자리 보고를 받는다.
--  전에는 아무 스킬이나 쓰면 1.5초 동안 보고마다 멀리 가는 것을 받아, 쉬운 공격을 이어 쓰며 맵을 순간이동하듯 건넜다
Caster.MOVERS = {} :: { [string]: boolean }
-- 다시 쓰기가 없는 순간 기술(리븐 섬영 — 2026-12-19 S804q 사용자 「섬영은 쿨이 없어야하고 그래야 캔슬로쓰지」)을 잇따라 받는 가장 짧은 간격(초):
--  다시 쓰기가 아니라 매크로 막기 — 빠른 손이 키를 누를 수 있는 빠르기(서버 skillOps · 화면 boot가 같이 쓴다) [0.15는 제가 정한 것 — S802 섬영 연타의 「빠른 손」]
Caster.INSTANT_GAP = 0.15
function Caster.is(id: any): boolean
	return typeof(id) == "string" and CAST[id] ~= nil
end

-- ---------- 구간의 시간 ----------
local function lastFrame(who: string, s): number
	if s.to then
		return s.to
	end
	local clip = CHARS.chars[who].clips[s.clip]
	return if clip then #clip.frames - 1 else 0
end
-- 그 구간의 동작을 한 번 트는 시간(초 — 공격 속도를 곱하기 전)
local function segTime(who: string, s): number
	return (lastFrame(who, s) - (s.from or 0) + 1) / (s.fps or 14)
end
Caster.segTime = segTime
Caster.lastFrame = lastFrame

-- 힘을 모으는 구간: 한 단계가 모이는 시간 · 모을 수 있는 단계(배우지 않았으면 0)
local function chargeOf(hero, s): (number, number)
	local core = KIT[hero.class].core
	if not core.bonus or (hero.skills[core.id] or 0) < 1 then
		return s.per or RULE.charge, 0
	end
	return (s.per or RULE.charge) * (1 - Kit.chargeCut(hero)), Kit.chargeLevels(hero) -- 깊은 호흡(3차)을 배우면 3단계 · 만근(4차) 4단계 · 전투 호흡이면 빨리 모인다(2026-10-28)
end
Caster.chargeOf = chargeOf

-- 그 구간이 스스로 끝나는 때 · 다음 구간으로 넘어갈 수 있는 가장 이른 때(구간의 시간으로 — 공격 속도를 곱한 뒤의 흐름)
local function segLimit(hero, s): number
	if s.loop then
		return s.dur
	elseif s.hold then
		return s.max or 3
	elseif s.charge then
		local per, levels = chargeOf(hero, s)
		return segTime(hero.class, s) + per * levels
	elseif s.till then
		return s.max or 1.5
	end
	return segTime(hero.class, s)
end
local function segNeed(hero, s): number
	if s.loop then
		return s.dur
	elseif s.hold then
		return s.min or 0.15
	elseif s.till then
		return 0
	end
	return segTime(hero.class, s)
end

-- 「때까지」 구간(till)이 있는 스킬인가(도약) — begin이 다시 시작하는 간격을 본다
local TILL_GAP = 0.6
local function hasTill(skill): boolean
	for _, s in skill.segs or {} do
		if s.till then
			return true
		end
	end
	return false
end

-- ---------- 방마다 하나 ----------
function Caster.new(room)
	local self = setmetatable({}, Caster)
	self.room = room
	self.actors = {} -- [캐릭터] = 그 사람의 손잡이와 쓰는 중인 스킬
	self.timers = {}
	self.shots = {}
	self.events = {} -- 방의 한 걸음에 실어 보낼 일(체력이 찬 사람 …)
	self.errors = {} -- 묶음의 코드가 낸 오류(테스트가 본다)
	self.probe = nil :: any -- 재는 중(빈 방): 피해를 주지 않고 몫만 받아 적는다 fn(mob, w, o)
	self.dry = false -- 재는 중: 몸의 움직임(뛰기 · 밀고 나가기)을 여기서 흉내 낸다
	return self
end

local function newOut()
	return { hits = {}, kills = {} }
end

-- 직업 묶음이 읽는 값을 졸개에 얹는다(시험 탭의 졸개와 같은 이름): h 뜬 높이(게임에는 없다 — 0) · boss · dead(쓰러졌으면 0 이상) · max · 걸린 것들
local function dress(m)
	m.h = m.alt or 0 -- 나는 몬스터는 떠 있는 높이(방이 셈한다 — room.luau)
	m.boss = m.def.boss == true
	m.dead = if aliveMob(m) then -1 else 0
	m.max = m.maxHp
	m.mark = m.mark or 0
	m.markT = m.markT or 0
	m.bind = m.bind or 0
	m.bindImm = m.bindImm or 0
	m.stun = m.stun or 0
	m.rend = m.rend or 0
	m.cracks = m.cracks or 0
	-- 겨눌 자리(용암 거인의 팔 — 손 · 2026-11-10): aimX = 대상을 고르는 거리 · 그림의 가로 · aimTop = 땅 위 높이(없으면 몸의 자리 그대로)
	local aim = LavaGim.aimAt(m.def, m.hp, m.maxHp)
	m.aimX = if aim then m.x + aim[1] else nil
	m.aimTop = if aim then aim[2] else nil
end

function Caster:syncMobs()
	for _, m in self.room.mobs do
		dress(m)
	end
end

-- 묶음의 코드에 들어가기 전 · 나온 뒤: 리븐의 표식은 사람마다 따로라(mob.marks[그 사람]) 그 사람의 것을 졸개의 mark에 비춰 주고, 묶음이 지운 것(터뜨렸다)을 받아 적는다.
--  무니의 수정은 묶음이 dead로 적은 것(금 간 수정이 한 번 더 터졌다)을 방에서 치운다
function Caster:enter(a)
	if a.hero.class == "riven" then
		local now, id = self.room.time, a.hero.id
		for _, m in self.room.mobs do
			local till = m.marks and m.marks[id] or 0
			m.mark = if aliveMob(m) then self.room:marksOf(a.hero, m) else 0 -- 깊은 표식을 배웠으면 셋까지 겹친다
			m.markT = max(0, till - now)
			m.markWas = m.mark
			m.markSeen = m.markAt and m.markAt[id] or 0 -- 묶음에 비춰 준 표식의 차례(Room:mark)
			m.psn = aliveMob(m) and self.room:poisoned(a.hero, m) -- 그 사람의 독에 중독되었는가(스미는 독 — 섬영 · 섬광 연참 · 종결이 찾는다: 2026-12-15 S774)
			m.markGain = 0 -- 이 구간 안에서 새로 붙은 표식의 수(0부터 · 상한까지 — Room:mark가 센다 · 아래 leave)
		end
	end
end

function Caster:leave(a)
	local hero, room = a.hero, self.room
	if hero.class == "riven" then
		for _, m in room.mobs do
			-- 묶음이 표식을 태웠다(터뜨렸다). 다만 묶음이 본 뒤에 새로 남은 표식(터뜨린 타에 붙은 그림자 표창 — room.luau kitAfter)은 지우지 않는다:
			--  2026-10-29 사용자 제보 "연막순보를 썼을때 표식을 모두 터트리지만 표식이 남아있다고 표시되는 경우 … 다시 연막순보를 쓰면 표식이 터지는 이펙트는 있지만 데미지는 안들어갑니다" —
			--  전에는 새 표식도 함께 지웠다(화면은 그 표창의 맞은 기록으로 표식을 받아 띄웠고, 다음 순보는 화면에서만 터졌다)
			if (m.markWas or 0) > 0 and m.mark <= 0 and m.marks then
				if (m.markAt and m.markAt[hero.id] or 0) == (m.markSeen or 0) then
					m.marks[hero.id] = nil
					if m.markN then
						m.markN[hero.id] = nil
					end
				elseif (m.markGain or 0) > 0 and m.markN then
					-- 터뜨린 뒤 새로 남은 표식은 이 구간에서 새로 붙은 수만(2026-12-15 S772 — 그 전에는 아직 지우지 않은 옛 표식 위에 더해 셈해서,
					--  섬영 · 암살 연계로 셋을 터뜨린 타의 잔영 베기 하나가 표식 셋을 되살렸다: 화면에는 터져도 셋이 그대로 보였다). 그 타의 맞은 기록도 고쳐 화면에 알린다
					local n = m.markGain
					m.markN[hero.id] = n
					for i = #a.out.hits, 1, -1 do
						if a.out.hits[i].mob == m.id and a.out.hits[i].markN then
							a.out.hits[i].markN = n
						end
					end
				end
			end
			m.mark, m.markWas, m.markSeen, m.markGain, m.psn = 0, nil, nil, nil, nil
		end
	elseif hero.class == "mooni" then
		for i = #room.crystals, 1, -1 do
			local c = room.crystals[i]
			if c.dead and c.owner == hero.id then
				table.remove(room.crystals, i)
				table.insert(self.events, { type = "crystalGone", id = c.id })
			end
		end
	end
end

-- 묶음의 함수 하나를 그 스킬의 것으로 부른다(ctx = 그 타가 어느 스킬의 것인가 — 늦게 터지는 것 · 날아가는 것은 스킬이 끝난 뒤에도 제 스킬의 세기로 친다)
function Caster:run(a, ctx, fn, ...)
	local prev = a.ctx
	a.ctx = ctx
	self:enter(a)
	local ok, err = pcall(fn, ...)
	if not ok then
		table.insert(self.errors, tostring(err))
		warn("[lune] 스킬 " .. tostring(ctx and ctx.id) .. ": " .. tostring(err))
	end
	self:leave(a)
	a.ctx = prev
end

-- 달 수정(무니 — 2026-11-23 사용자 "가호모드이면 내가쓰는 스킬이 수정에서 똑같이 나가는거지 검모드이면 그 수정에서 공격스킬이 똑같이 나가고 , 각성기, 전체기는 예외이고"):
--  스킬의 일(fn — 구간의 시작 · 장마다의 일 · 되풀이)을 한 번 돌린 뒤, 묶음이 수정을 내주면(kit.echo — 수정이 서 있고 · 무니가 가까이 있고 · 그 모드에서 나가는 스킬일 때) 같은 일을 수정의 자리에서 한 번 더 돌린다.
--  그 판(ctx)의 사본에 echo = 수정의 자리를 적어 돌린다: 손잡이의 g.x · g.y · g.fwd · g.hit · g.nearest · g.heal이 그 자리를 기준으로 한다 · 타의 세기(unit) = 내 것 x Kit.echoShare(차수마다).
--  늦게 터지는 것(g.after) · 날아가는 것(g.shot)은 그 사본을 들고 가므로 저절로 수정의 것으로 이어진다. 수정에서 나간 타는 따라붙는 것(사출기 · 달의 위상 · 달무리 · 달빛 칼날)을 부르지 않는다(Caster:follow · strike).
--  빈 방에서 재는 몫(Caster.profile)에는 들지 않는다(재는 방에는 수정이 없다) — 수정에서 나간 것은 설계 몫 위의 덤이다(공방 design/combat.js KIT1.mooni.crystal). 화면 = client/lune/cast.luau · 공방 luneTab.js runKit
local ECHO = KIT.mooni and KIT.mooni.crystal
function Caster:runKit(a, ctx, fn)
	self:run(a, ctx, fn, a.g)
	if not ECHO or self.probe or self.dry or not ctx or ctx.echo or not a.kit or not a.kit.echo or not a.hero.alive then
		return
	end
	local share = Kit.echoShare(a.hero) -- 수정에서 나가는 공격의 세기(차수마다 — sim/kit.luau)
	local c = if share > 0 then a.kit.echo(a.g, ctx.id) else nil
	if c then
		local e = table.clone(ctx)
		e.echo, e.root, e.unit = { x = c.x, y = c.y }, ctx, ctx.unit * share
		self:run(a, e, fn, a.g)
	end
end

-- ---------- 피해 ----------
-- 2~4차의 쓰는 스킬의 레벨에 따른 세기: 레벨 1에서 RULE.floor(78.6%) → 마스터에서 1(배우지 않았으면 0).
--  사용자 2026-10-08: "당연히 1차 마스터보다 2차 1레벨 스킬이 강해야합니다. 이건 기본이에요" — 새 차수의 스킬은 레벨 1에서 앞 차수의 같은 갈래 스킬을 마스터한 것의 1.1배,
--  마스터하면 1.4배다(공방 design/combat.js의 CASTRULE: 차수의 배수 = 1.4^(차수 − 1) · floor = 1.1 ÷ 1.4). 1차의 스킬 · 버프 · 패시브는 그대로 40% → 100%(Hero.skillScale)
local function castScale(lv: number, max: number): number
	if lv <= 0 then
		return 0
	end
	return RULE.floor + (1 - RULE.floor) * (if max > 1 then (lv - 1) / (max - 1) else 1)
end
Caster.scale = castScale

-- 그 스킬의 힘을 모으는 구간의 한 단계 시간(전투 호흡을 빼기 전 — 모으는 구간이 없으면 0)
local PER = {}
local function perOf(id: string): number
	if PER[id] == nil then
		local per = 0
		local sk = Kitset.skill(id)
		for _, s in if sk then sk.segs or {} else {} do
			if s.charge then
				per = s.per or RULE.charge
				break
			end
		end
		PER[id] = per
	end
	return PER[id]
end

-- 그 스킬의 몫 1의 세기(전투력에 곱한다). lv = 모은 단계 — 모은 한 방은 모은 시간만큼 커지고 단계마다 초당 피해 +(Kit.chargeMul · 2026-10-28)
local function unitOf(hero, id: string, lv: number): number
	local def = CAST[id]
	local base = Caster.profile(id, 0)
	local p = if lv > 0 then Caster.profile(id, lv) else base
	local scale = castScale(hero.skills[id] or 0, def.max)
	local charge = if lv > 0 then Kit.chargeMul(hero, lv, base.time, perOf(id)) else 1
	local rate = if def.altRate and Kit.firing(hero) then def.altRate else def.rate -- altRate = 사출기를 켰을 때의 세기(무니의 달빛 치유 → 달빛 응징 · 2026-11-19 리마스터 — 공방 combat.js CAST의 alt)
	return rate * (base.time + def.cdTime) * scale * charge * (def.real or 1) / p.w -- real = 실제 피해에만 곱하는 몫(2026-11-06 — 공방 combat.js CAST · 스킬 창의 %는 rate 그대로)
end

-- 그 스킬의 한 타를 몇 줄로 적는가(타수 나누기 — sim/lines.luau): 빈 방에서 잰 「붙어 있는 적 한 마리가 한 번 쓸 때 맞는 타의 수」로. 극딜기(큰 기술 — nuke)는 더 많이
function Caster.lines(id: string): number
	local def = CAST[id]
	if not def then
		return 1
	end
	return Lines.count(Caster.profile(id, 0).hits, def.type == "nuke" or def.type == "awaken", def.job) -- 차수마다 줄의 수가 다르다 · 각성기는 큰 기술처럼(2026-11-14)
end

function Caster:context(a, id: string, lv: number, mates)
	local def = CAST[id]
	-- 모아 친 한 방(모은 단계 1 이상 — 액시온)은 피해 숫자 한 줄(2026-10-28 사용자: "딜도 단일타수로 빵 뜨고" → 고르심 「모은 한 방만 한 숫자」)
	-- mob = 보스가 아닌 적에게 곱하는 수(백귀야행 — 공방 combat.js CAST의 mob · 아래 Caster:strike).
	--  2026-11-09 사용자 "백귀야행의 깡데미지를 한참더 줄이고 그비율만큼 일반몹데미지로 보정해 사신화 백귀야행 초기화의 매커니즘이 사냥에서만 쓰이게": 쓰임 1/4 · 일반 몬스터에게 4배(그대로) ·
	--  다시 쓰기 없음은 어디서나(2026-11-10 — 11-09의 「사냥터에서만」을 거뒀다). 보스에게는 백귀야행이 1/4이라(위 mob · CAST의 share) 따로 막지 않는다
	-- firing = 이 판을 시작한 순간의 사출기(무니의 모드 — 2026-11-19 검토): 세기(unit)를 시작할 때의 모드로 셈하므로 킷이 읽는 g.toggle도 그 판 동안은 같은 값이어야 한다 —
	--  그 전에는 달빛 치유를 「가호」로 시작하고 0.17초 안에 「검」으로 바꾸면 치유의 세기(0)로 응징을 쳐 피해가 1이었다
	-- hits = 한 번 쓸 때 붙어 있는 적 한 마리가 맞는 타의 수(빈 방에서 잰 것 — 아래 overkill이 쓰러뜨린 타에 남은 타의 숫자를 잇는다 · 2026-12-15 S775)
	return { id = id, lv = lv, firing = Kit.firing(a.hero), kind = if def.type == "mob" or def.type == "boss" then def.type else nil, mob = def.mob, unit = if self.probe then 1 else unitOf(a.hero, id, lv), lines = if self.probe or lv > 0 then 1 else Caster.lines(id), hits = if self.probe or lv > 0 then nil else floor(Caster.profile(id, 0).hits + 0.5), mates = mates }
end

-- 쓰러뜨린 타에 그 판의 남은 타의 숫자를 잇는다(메이플처럼 — 2026-12-15 S775 사용자 "계속 사냥터 몹을 잡으면 무영섬 3번의 데미지 출력만 나온다고"):
--  한 번 쓸 때 한 적에게 N타인 스킬(ctx.hits — 무영 섬 3타 x 3줄 = 스킬 창 「9번에 나눠」)이 앞의 타에 적을 쓰러뜨리면 뒤의 타는 칠 적이 없어
--  그 타의 줄만 떴다(사냥터의 몬스터는 거의 첫 타에 쓰러진다 — 무영 섬은 9개가 아니라 3개).
--  → 쓰러뜨린 타의 칸(out.hits)에 남은 타의 줄을 more · moreCrits로 붙인다 — 보이기만 한다(쓰러진 적에게 피해를 더 넣지 않는다 · 경험치 · 처치 · 표식 · 분신은 그대로).
--  줄의 값은 그 타와 같은 셈(그 타의 크리티컬 전 피해를 줄마다 흔들어 나누고 · 크리티컬은 줄마다 그 확률로 따로) — 굴림은 방의 lineRng(피해를 굴리는 차례는 그대로)
local function overkill(room, a, ctx, m, dmg: number, dead: boolean, critChance: number, critMul: number)
	ctx.hitOn = ctx.hitOn or setmetatable({}, { __mode = "k" })
	local n = (ctx.hitOn[m] or 0) + 1
	ctx.hitOn[m] = n
	if not dead or n >= ctx.hits or not a.out then
		return
	end
	local e = nil
	for i = #a.out.hits, 1, -1 do
		if a.out.hits[i].mob == m.id then
			e = a.out.hits[i]
			break
		end
	end
	if not e then
		return
	end
	room.lineRng = room.lineRng or Random.new()
	local more, crits = {}, {}
	for _ = n + 1, ctx.hits do
		for _, d in Lines.split(dmg, max(1, ctx.lines or 1), room.lineRng) do
			local c = critChance > 0 and room.lineRng:NextNumber(0, 100) < critChance
			more[#more + 1] = if c then max(1, floor(d * critMul + 0.5)) else d
			crits[#crits + 1] = c -- (크리티컬이 아닌 줄도 false로 채운다 — 통신이 빈 번호를 글자로 바꾸지 않게: S734)
		end
	end
	e.more, e.moreCrits = more, crits
end

-- 졸개 하나에게 몫 w의 타. 맞았으면 true(landed에 적는다)
function Caster:strike(a, m, w: number, o, landed): boolean
	if not aliveMob(m) or not a.hero.alive then
		return false -- 쓰러진 사람의 늦은 타 · 날아가는 것 · 그림자는 더 치지 않는다(2026-10-18 검토 — 놓인 것은 Room:stepPlaced가 이미 걷는다)
	end
	local hero, room, ctx = a.hero, self.room, a.ctx
	-- 끌어당기기 · 넘어뜨리기: 보통 적만(묶인 적은 빼고 · 연무장의 인형은 보스처럼 — 2026-11-25)
	local dojo = room.scene ~= nil and room.scene.dojo == true
	if not m.def.boss and not dojo and (m.bind or 0) <= 0 then
		if o.gather and not m.afk and not m.gim and not m.gimAdd and not (room.scene and room.scene.dojo) then
			-- 끌어 모으기(그림자 흡혈): 리퍼의 코앞 쪽으로(온 쪽에 8 ~ 16점 — 겹쳐 서지 않게) — 제 발판 안에서만(room.luau Room:pullMob: 높이 · 발판은 그대로 · 다시 나타나면 처음 자리).
			--  2026-11-05 사용자 "리퍼 3차스킬 끌고오는 스킬 만든이후로 몬스터가 원래 잘 정해져있던 자리에 몬스터가 스폰되는게아니라 이상하게 스폰된다 … 리퍼3차스킬이 끝까지 안끌어와도 되니까
			--  몬스터가 스폰은 정상적으로되고, 이동도 정상적으로 되어야해" — 그 전(11-03): 지형과 상관없이 리퍼의 발밑으로 옮겨(Room:gatherMob) 다른 발판 · 높이에 살아남은 졸개가 그 자리에 머물고 화면과 어긋났다
			local side = if m.x > hero.x then 1 else -1
			room:pullMob(m, hero.x + side * (8 + (m.id % 5) * 2)) -- (수정에서 나간 타는 끌어 모으지 않는다 — 무니의 스킬에는 gather가 없다)
		elseif o.pull then
			local toward = if m.x > hero.x then -1 else 1
			room:pullMob(m, m.x + toward * min(o.pull * PULL, max(0, abs(m.x - hero.x) - 10))) -- (제 발판 끝까지 — 활동 구간 밖이면 구간을 넓힌다 · room.luau Room:pullMob)
		end
		if o.stun then
			m.stun = max(m.stun or 0, o.stun)
		end
	end
	if w <= 0 then
		return true
	end
	if self.probe then
		self.probe(m, w, o)
		return true
	end
	if not ctx then
		return false
	end
	local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero) * Kit.fuseAwaken(hero, ctx.id)
	local roll = 1 + room.rng:NextNumber(-RULES.spread, RULES.spread) / 100
-- 개인 연무장 · 길드 보스의 방(scene.dojo — 수련 인형 · 수호목)은 보스처럼 맞는다(2026-11-25 사용자 "훈련장에서 dps 를 똑바로 측정할수가없는데? 보스추가 데미지나 이런게 의미가 없잖아 … 밸런스가 그걸로 맞춰져있는게 맞는건지?"):
--  보스기 +targetBonus% · 사냥기는 보정 없음 · 넘어뜨리지 못한다 · 적의 체력에 따른 패시브는 체력 51%로 본다(밸런스의 잣대 = 시험 104가 보스의 체력을 51%에 붙잡아 잰다).
--  그 전: 인형은 보통 적이라 보스기가 약하게 · 사냥기가 세게 · 액시온의 「넘어진 적 +20%」「체력 70% 이상 +15%」가 늘 붙고 리퍼의 「체력 30% 아래 +20%」는 붙지 않았다.
	local bossLike = m.def.boss or dojo -- (길드 보스의 방의 수호목도 — 2026-11-24 저녁 · 연무장의 인형 — 2026-11-25)
	local fit = (if (ctx.kind == "mob" and bossLike) or (ctx.kind == "boss" and not bossLike) then 1 else 1 + RULES.targetBonus / 100) * (if ctx.mob and not bossLike then ctx.mob else 1) -- (ctx.mob = 보스가 아닌 적에게 — 백귀야행 · Caster:context)
	-- 패시브가 그 적에게 붙이는 것(넘어진 적 · 체력 · 거리 · 이어 맞히기 · 모은 단계 · 옛 사냥기)
	local mul, crit = Passives.vs(hero, m, { skill = ctx.id, charge = ctx.lv, now = room.time, hpAs = if dojo then 0.51 else nil }), false
	-- 치명타: 모든 직업의 기술 타가 확률로(1차와 같은 셈 — sim/room.luau의 skillHit). 흘리기 = 피한 뒤의 첫 베기는 반드시
	-- 여러 줄로 쪼개지는 타는 줄마다 따로 굴린다(sim/room.luau의 Room:strike의 crit — 흘리기의 반드시 크리티컬은 그 베기의 줄 모두)
	local critChance, critMul, sure = Passives.crit(hero, room:poisoned(hero, m), room.time)
	local perLine = not o.proc and (ctx.lines or 1) > 1 and not sure
	if sure or (not perLine and critChance > 0 and room.rng:NextNumber(0, 100) < critChance) then
		crit = true
		mul *= critMul
		if sure then
			hero.pass.sure = false
		end
	end
	local dmg = max(1, floor(power * ctx.unit * w * roll * RULES.dmgScale * fit * mul * (ctx.enh or 1) + 0.5)) -- (ctx.enh = 살라맨더의 강화판의 배수 — begin)
	local extra = {}
	if w >= BIG_W or crit then
		extra.big = true
	end
	if crit then
		extra.crit = true
	end
	-- 밀리는 것: 미는 타(kb)만 조금 민다 — 빠르게 여러 번 치는 기술(난도질 · 난타 · 놓인 불길)이 적을 범위 밖으로 밀어내지 않게(시험 탭도 미는 타만 민다)
	-- 잠든 첫 용의 「마지막 한 수」(2026-11-14 — sim/sealgim.luau): 열린 심장에 각성기가 닿으면 봉인 한 칸 · 다 차면 첫 용이 묶여 쓰러진다(그 뒤의 타는 넣지 않는다)
	if m.seal and Seal.awaken(room, m, hero, ctx.id) then
		m.dead = 0
		return true
	end
	local noteWas = room.noteSkill -- 보스 기록의 스킬 몫(2026-11-29 — sim/bossLog.luau · sim/weekly.luau Weekly.note가 읽는다)
	room.noteSkill = ctx.id or noteWas
	local gm = room:gemMul(hero) -- (그 스킬의 룬 — 아래 landed에서 나눈다: room.luau Room:gemMul · 2026-12-16 S792)
	local dead, dealt = room:strike(hero, m, dmg, if o.kb then hero.x else m.x, ctx.mates, a.out, extra, if o.proc then nil else ctx.lines, if perLine then { chance = critChance, mul = critMul } else nil) -- 타수 나누기: 사출기처럼 따라 나가는 타는 한 줄
	room.noteSkill = noteWas
	m.dead = if dead then 0 else -1
	if not o.proc and not ctx.echo and (ctx.hits or 0) > 1 then
		overkill(room, a, ctx, m, dmg, dead, if perLine then critChance else 0, critMul) -- 쓰러뜨렸으면 남은 타의 숫자를 잇는다(위 overkill — 2026-12-15 S775)
	end
	if dead then
		m.cracks, m.bind, m.rend, m.stun, m.mark = 0, 0, 0, 0, 0
	end
	if not o.proc and not ctx.echo then -- (ctx.echo = 달 수정에서 나간 타 — 2026-11-23: 내 타가 아니다)
		Passives.onHit(hero, m, room.time) -- 이어 맞힌 수 · 이어 때린 수(살라맨더)
		-- 넘치는 힘(액시온 4차): 끝까지 모은 강타를 맞히면 잠깐 동안 다음 강타가 높은 단계에서 시작한다
		if (ctx.lv or 0) > 0 and not ctx.surged and ctx.lv >= Kit.chargeLevels(hero) then
			local surge = Passives.get(hero, "surge")
			if surge then
				hero.pass.surge = room.time + surge.surge
				a.out.kit = true -- 내 상태를 다시 보낸다(화면이 넘치는 힘의 남은 시간을 안다)
			end
		end
	end
	table.insert(landed, { mob = m, dmg = dealt / (room:bossMul(hero, m) * gm), dead = dead }) -- (보스 보정 · 룬을 나눈 피해 — 덧타가 두 번 곱하지 않게: room.luau Room:bossMul · Room:gemMul)
	return true
end

-- 맞힌 뒤에 따라붙는 것(사출기 · 표식 · 영혼 · 열기 · 수정): 1차와 같은 길로. o.mark = 표식을 남기는 타 · o.proc = 따라붙지 않는 타
function Caster:follow(a, landed, o)
	if self.probe or o.proc or #landed == 0 or not a.ctx or a.ctx.echo then -- (달 수정에서 나간 타는 따라붙는 것을 부르지 않는다 — 2026-11-23)
		return
	end
	local hero, room = a.hero, self.room
	local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero)
	local id, cloneKill = a.ctx.id, a.kit and a.kit.cloneKill
	local killed = if cloneKill then function() cloneKill(a.g, id) end else nil -- 분신 · 늦게 터지는 표식이 마무리했을 때(종결의 쿨타임 — S733 · S774)
	local noteWas = room.noteSkill -- (따라붙는 타도 그 기술의 몫 — 보스 기록 2026-11-29)
	room.noteSkill = a.ctx.id or noteWas
	room:kitAfter(hero, landed, hero.x, hero.y, nil, power, a.ctx.mates, a.out, { mark = o.mark == true, charge = a.ctx.lv or 0, id = a.ctx.id, enh = a.ctx.enh ~= nil, cast = a.ctx, killed = killed }) -- killed = 표식이 터져 쓰러뜨렸을 때(S774) · id = 그 기술(리퍼의 영혼 수확) · enh = 살라맨더의 강화판(열기를 채우지 않는다 — 2026-11-04) · cast = 그 판(열기는 한 판에 한 번) · charge = 모은 단계(액시온의 메아리 도끼는 끝까지 모은 타에만 — 2026-10-28)
	room.noteSkill = noteWas
	for _, l in landed do
		if not l.dead and not aliveMob(l.mob) then
			l.mob.dead = 0 -- 따라붙은 타(잔영 베기 …)가 마무리했다: 묶음이 「쓰러졌나」를 바로 안다(2026-12-12 S732 — 종결의 다시 쓰기가 돌아오지 않았다)
		end
	end
	-- 그림자 분신이 조금 뒤에 따라 친다(2026-12-12 S733 — 그 전에는 1차의 베기만: sim/room.luau Room:cloneAfter). 분신이 마무리해도 그 스킬의 일(종결의 다시 쓰기 — 묶음의 cloneKill)이 된다
	room:cloneAfter(hero, landed, {
		x = hero.x, y = hero.y, dir = hero.dir, mark = o.mark == true, mates = a.ctx.mates,
		killed = killed, src = id, -- (src = 룬이 따를 스킬 — room.luau Room:gemMul · 2026-12-16 S792)
	})
	if hero.class == "riven" then -- 방금 묻힌 독(묶음이 이어서 읽는다 — 섬영이 같은 판에 다시 고를 때)
		for _, l in landed do
			l.mob.psn = room:poisoned(hero, l.mob)
		end
	end
	if o.mark and hero.class == "riven" then
		for _, l in landed do
			local m = l.mob
			local n = room:marksOf(hero, m)
			if n > 0 then
				m.mark, m.markWas = n, n -- 방금 남긴 표식(묶음이 이어서 읽는다)
				m.markSeen = m.markAt and m.markAt[hero.id] or 0
			end
		end
	end
end

function Caster:box(a, x0: number, x1: number, y0: number, y1: number, cx: number, w: number, o)
	local list = self.room:mobsInBox(x0, x1, y0, y1, cx, o.targets) -- (o.targets = 그 타가 맞히는 수 — 없으면 한 타에 8마리)
	local landed = {}
	for _, m in list do
		self:strike(a, m, w, o, landed)
	end
	self:follow(a, landed, o)
	return list
end

-- ---------- 손잡이 ----------
local function makeG(self, a)
	local hero, room = a.hero, self.room
	local g = { fx = FX, s = {}, PW = if room.scene then room.scene.w * G.TILE else 4096, art = {}, authority = true }
	-- 기준 자리: 여느 때는 몸의 자리 · 달 수정에서 나가는 중(a.ctx.echo — 위 Caster:runKit)에는 수정의 자리
	local function ox(): number
		local c = a.ctx
		return if c and c.echo then c.echo.x else hero.x
	end
	local function oy(): number
		local c = a.ctx
		return if c and c.echo then c.echo.y else hero.y
	end
	local function echoing(): boolean
		return a.ctx ~= nil and a.ctx.echo ~= nil
	end
	local GET = {
		x = ox,
		y = oy,
		echo = function() -- 달 수정에서 나가는 중이면 그 자리 { x, y }(묶음이 본다)
			return if a.ctx then a.ctx.echo else nil
		end,
		dir = function()
			return hero.dir
		end,
		tone = function()
			return TONE
		end,
		ground = function()
			return if self.dry then a.ground else true
		end,
		-- 발밑의 땅(몸 아래에서 처음 만나는 땅 · 발판의 윗면): 땅을 치는 기술을 공중에서 써도 그 땅을 친다(2026-12-02 살라맨더 화염 강타 · 화산권 — 화면 cast.luau와 같은 셈)
		floorY = function()
			local y = oy()
			if room.scene then
				return BossPat.floorBelow(room.scene, ox(), y)
			end
			return if self.dry and a.floor then max(y, a.floor) else y
		end,
		big = function()
			return Buffs.big(hero)
		end,
		lv = function() -- 모은 단계: 그 타가 딸린 스킬의 것(늦게 터지는 것은 다른 스킬을 쓰는 중에도 제 스킬의 단계로 친다)
			return if a.ctx then a.ctx.lv elseif a.skill then a.skill.lv else 0
		end,
		held = function()
			return if a.skill then a.skill.t else 0
		end,
		clock = function()
			return room.time
		end,
		toggle = function()
			if a.ctx and a.ctx.firing ~= nil then
				return a.ctx.firing
			end
			return Kit.firing(hero)
		end,
		hero = function()
			return a.body
		end,
		cam = function()
			return { x = 0, y = 0 }
		end,
	}
	setmetatable(g, {
		__index = function(_, key)
			local get = GET[key]
			return if get then get() else nil
		end,
	})
	function g.rnd(): number
		return room.rng:NextNumber()
	end
	function g.settleY(x: number, y: number): number -- (화면 cast.luau와 같은 셈)
		return BossPat.settleY(room.scene, x, y)
	end
	function g.fwd(d: number): number
		return ox() + hero.dir * d
	end
	function g.hit(from: number, to: number, up: number, down: number, w: number, o)
		local k = Buffs.big(hero) * Passives.reach(hero) -- 거신 · 낫 숙련 · 영혼 주머니: 닿는 거리(앞 · 위)가 그만큼 는다
		local bx, by = ox(), oy()
		local x0, x1 = bx + hero.dir * from * k, bx + hero.dir * to * k
		return self:box(a, min(x0, x1), max(x0, x1), by - up * k, by + down, bx, w or 0, o or EMPTY)
	end
	function g.hitAt(x: number, y: number, hw: number, h: number, w: number, o)
		return self:box(a, x - hw, x + hw, y - h, y + 6, x, w or 0, o or EMPTY)
	end
	function g.hurt(m, w: number, o): boolean
		local landed = {}
		local ok = self:strike(a, m, w or 0, o or EMPTY, landed)
		self:follow(a, landed, o or EMPTY)
		return ok
	end
	function g.mobs()
		local out = {}
		for _, m in room.mobs do
			if aliveMob(m) then
				out[#out + 1] = m
			end
		end
		return out
	end
	function g.nearest(range: number, o)
		local bx, by = ox(), oy()
		local from, not_, front = (o and o.from) or bx, o and o["not"], o and o.front
		local best, bd = nil, range
		for _, m in room.mobs do
			local mx = m.aimX or m.x -- (부위가 있는 보스는 겨눌 자리 — 2026-11-10)
			if not aliveMob(m) or m == not_ or abs(m.y - by) > 60 or (front and (mx - bx) * hero.dir < -8) then
				continue
			end
			local d = abs(mx - from)
			if d <= bd then
				bd, best = d, m
			end
		end
		return best
	end
	-- 그 몬스터의 맞는 몸의 반폭(sim/room.luau bodyOf와 같은 셈 — 몸이 없으면 병사 6): 「이미 닿는 거리인가」를 묶음이 본다(리븐 암살 연계 — 2026-12-04)
	function g.bodyHalf(m): number
		local b = m.def and m.def.body
		return if b then b[1] / 2 else 6
	end
	function g.boss()
		local best = nil
		for _, m in room.mobs do
			if aliveMob(m) and abs((m.aimX or m.x) - ox()) < 280 and (not best or m.maxHp > best.maxHp) then
				best = m
			end
		end
		return best
	end
	-- 그 몬스터를 겨눌 자리: 가로 · 머리(땅 위) — 부위가 있는 보스(용암 거인의 팔)는 손(Gim.aimAt) · 아니면 몸의 자리와 머리 위(top — 없으면 0)
	function g.spot(m, top: number?): (number, number)
		if m.aimX then
			return m.aimX, m.y - (m.aimTop or 0)
		end
		return m.x, m.y - (m.h or 0) - (top or 0) -- (뜬 높이가 아직 없는 몬스터 — 재 보기의 빈 방: 0)
	end
	g.shake, g.stop, g.invert, g.dim, g.ghost, g.sprite, g.call, g.split = NOOP, NOOP, NOOP, NOOP, NOOP, NOOP, NOOP, NOOP -- split = 화면 가르기(화면만 — 2026-10-24)
	g.play, g.breakScreen = NOOP, NOOP -- 각성기의 큰 그림 · 화면 깨기(화면만 — 2026-11-15)
	g.spriteOf = NOOP -- 아무 그림판의 그림을 덧그린다(화면만 — 2026-11-30 살라맨더 불띠의 용 머리)
	-- (g.revive — 무니의 소생 — 은 뺐다: 2026-11-23 사용자 "무니 소생 삭제하고")
	function g.after(d: number, fn)
		table.insert(self.timers, { t = d, fn = fn, a = a, ctx = a.ctx })
	end
	function g.shot(o)
		local p = { t = 0, acc = 0, hitSet = {}, dir = hero.dir, who = hero.class, w = 0, h = 0, dmg = 0, life = 1, a = a, ctx = a.ctx }
		for k, v in o do
			p[k] = v
		end
		table.insert(self.shots, p)
		return p
	end
	-- 몸을 옮기는 것: 걷기 · 뛰기는 화면이 하고 제 자리를 알려 온다(여기서는 재 볼 때만 흉내 낸다). 순간이동은 서버도 그 자리로 옮겨 적는다 —
	--  화면이 알려 오는 자리가 멀어도 그 스킬을 쓴 직후에는 받는다(server world.luau의 onMove — 몸을 옮기는 스킬일 때만: Caster.MOVERS · hero.warpMark)
	--  그 스킬을 처음 쓸 때 서버가 빈 방에서 한 번 재 보므로(Caster.profile — context가 부른다) 처음부터 MOVERS에 든다
	local function moved()
		local id = a.ctx and a.ctx.id or (a.skill and a.skill.id)
		if id then
			Caster.MOVERS[id] = true
		end
		if not self.dry and not self.probe then
			hero.warpShort = nil
			hero.warpMark = self.room.time -- 옮긴 때(방의 시계) — 서버는 이때부터 WARP_TIME초 안의 첫 보고에만 먼 자리를 받는다(2026-10-25: 전에는 true라 몇 초 뒤의 보고도 받았다)
		end
	end
	function g.move(v: number, t: number)
		if echoing() then
			return
		end
		if self.dry then
			a.imp = { v = v * hero.dir, t = t }
		end
		moved()
	end
	function g.hop(v: number)
		if self.dry then
			a.body.vy, a.ground = -v, false
		end
	end
	function g.face(d: number)
		if not echoing() then
			hero.dir = d
		end
	end
	-- y = 그 높이로(높은 땅 위에 내린다 — 리븐 무영 섬 · 2026-10-31) · 없으면 지금 높이
	--  쓰러졌으면 옮기지 않는다(2026-12-13 S743): 나눠 옮기는 스킬(리븐 천지 가르기 — 좌우로 여섯 번)은 걸어 둔 뒤의 것이 쓰러진 뒤에도 몸을 160점까지 옮겼다
	function g.teleport(x: number, y: number?): boolean
		if echoing() or not (hero.alive or self.dry) then
			return false
		end
		local scene = room.scene
		if scene then
			x = math.clamp(x, 8, scene.w * G.TILE - 8)
			if Physics.solidBox(scene, x, y or hero.y) then
				return false
			end
		end
		moved()
		hero.x = x
		if y then
			hero.y = y
		end
		-- 그림자 일격(리븐 2차 패시브 — 2026-10-30 리마스터): 순간이동한 뒤 linkTime초 = 연계(크리티컬 데미지 + · 표식 + — Passives.crit · Room:kitAfter)
		if hero.class == "riven" and hero.pass then
			local lk = Passives.get(hero, "linkTime")
			if lk then
				hero.pass.link = room.time + lk.linkTime
			end
		end
		return true
	end
	-- 텔레포트(3차 이동기 — 2026-12-27 S869): 보는 쪽으로 d점을 한 번에 옮긴다(셈 = Physics.blink — 벽 앞에 선다) → 떠난 자리, 닿은 자리.
	--  서버의 몸은 이 순간 도착한 자리에 있다: 사이의 가시 · 장판 · 탄 · 패턴에 맞지 않는다. 화면은 every초마다 steps번에 나눠 미끄러지는 모습을 그린다(cast.luau의 g.blink — 그 전에는 서버도 그렇게 나눠 옮겨 사이의 것에 맞았다)
	function g.blink(d: number, steps: number, every: number): (number, number)
		local x0 = hero.x
		if echoing() then
			return x0, x0
		end
		local x1 = if room.scene then Physics.blink(room.scene, x0, hero.y, hero.dir * d) else x0 + hero.dir * d
		if not g.teleport(x1) then
			return x0, x0
		end
		if not self.dry and not self.probe then
			hero.warpShort = true -- (서버가 이미 도착한 자리를 안다 — 뒤따르는 먼 보고는 보통의 한도(MOVE_SLACK)까지만 받는다: world.luau onMove)
		end
		if hero.pass and hero.pass.link then
			hero.pass.link += (steps - 1) * every -- (리븐 그림자 일격의 연계 시간: 그 전처럼 마지막 순간이동부터 센다)
		end
		return x0, x1
	end
	function g.shade(_clip, _f, _x, _y, _dir, _color) end -- 잔상(화면만)
	function g.drag(m, x: number)
		if not m.def.boss and aliveMob(m) then
			m.x = math.clamp(x, m.a, m.b)
		end
	end
	function g.buff(id: string)
		local def = Buffs.data[id]
		if def and (hero.skills[id] or 0) > 0 and not echoing() then
			Buffs.give(hero, id, Hero.skillScale(hero.skills[id], def.max), hero.x, hero.y)
			table.insert(self.events, { type = "buffs", hero = hero.id })
		end
	end
	function g.has(id: string): boolean
		return Buffs.has(hero, id)
	end
	function g.left(id: string): number
		local b = hero.buffs[id]
		return if b then b.t else 0
	end
	function g.endBuff(id: string)
		if hero.buffs[id] and not echoing() then
			hero.buffs[id] = nil
			table.insert(self.events, { type = "buffs", hero = hero.id })
		end
	end
	function g.resetCd(id: string)
		if hero.cds[id] and not echoing() then
			hero.cds[id] = nil
			table.insert(self.events, { type = "cool", hero = hero.id, skill = id })
		end
	end
	function g.sk(id: string): number
		return hero.skills[id] or 0
	end
	-- 바인드: 풀린 뒤 한동안은 다시 묶이지 않는다. 묶인 적은 그동안 움직이지도 치지도 못한다(sim/room.luau의 stepMob)
	function g.bind(m, t: number, kind: string?): boolean
		if not aliveMob(m) or (m.bindImm or 0) > 0 then
			return false
		end
		m.bind, m.bindKind, m.bindImm = t, kind, t + RULE.bindImm
		return true
	end
	-- 회복(무니의 달빛 치유): 나와 가까운 파티원의 체력을 되돌린다 — 세기는 설계(CASTRULE.heal)의 것
	function g.heal(k: number?)
		local ctx = a.ctx
		local def = ctx and CAST[ctx.id]
		local h = def and def.heal
		if not h or self.probe then
			return
		end
		local s = Hero.skillScale(hero.skills[ctx.id] or 0, def.max) * (k or 1)
		local HALO = require(script.Parent.Parent.data["combat.generated"]).kit.mooni.halo
		if ctx.moon and HALO then
			s *= 1 + (HALO.heal[ctx.moon] or 0) -- 만월의 치유(달무리 — ctx.moon = 쓴 버블의 수 · 2026-11-23)
		end
		local allies = if room.alliesOf then room.alliesOf(hero) else ctx.mates -- 같은 맵의 파티원 모두(레벨 차이를 보지 않는다 — 2026-10-24: 전에는 경험치 나누기의 목록이라 20레벨 넘게 차이 나는 파티원은 치유받지 못했다)
		-- 수정 둘레에서도(설명 "수정이 있으면 수정 둘레에서도 치유가 인다" — 2026-10-24: 전에는 무니 곁만 보아 수정 곁의 파티원은 치유받지 못했다). 수정 곁 = 공명 거리(core.near)
		-- (수정 둘레의 치유는 없앴다 — 2026-11-20: 땅의 수정이 없다. 「검」과 「가호」는 서로 기대지 않는다)
		-- h = { hp, reach, up(위아래 — 없으면 80), front(앞쪽만 — 줄기), one(가장 다친 한 명 — 없으면 나) } · reach 4000 이상 = 같은 맵 모두(높이를 보지 않는다 — 달빛 세례)
		local dir = if hero.dir and hero.dir < 0 then -1 else 1
		-- 달 수정에서 나간 치유(ctx.echo — 2026-11-23): 수정의 자리를 기준으로 · 이 스킬로 이미 찬 사람(root.healed — 나도 든다)은 또 차지 않는다
		local echo = ctx.echo
		local root = ctx.root or ctx
		root.healed = root.healed or {}
		local bx, by = if echo then echo.x else hero.x, if echo then echo.y else hero.y
		local function inReach(mate): boolean
			if root.healed[mate] then
				return false
			end
			if mate == hero then
				return not echo
			end
			local dx = mate.x - bx
			if h.front or h.one then
				dx *= dir
				if dx < -24 or dx > h.reach then
					return false
				end
			elseif abs(dx) > h.reach then
				return false
			end
			return h.reach >= 4000 or abs(mate.y - by) <= (h.up or 80)
		end
		local function give(mate)
			root.healed[mate] = true
			if (mate.healBan or 0) > 0 then
				return -- 검은 맥박의 핏줄 = 회복 금지(Hero.canHeal — 2026-11-27)
			end
			local amount = min(mate.maxHp - mate.hp, floor(mate.maxHp * h.hp * s + 0.5))
			if amount > 0 then
				mate.hp += amount
				table.insert(self.events, { type = "healed", hero = mate.id, amount = amount, by = hero.id, fx = if mate ~= hero then h.fx else nil }) -- fx = the sprite the healed ally sees on itself (mooni grace heals - 2026-11-20)
			end
		end
		local list = if room.liveMates then room:liveMates(hero, allies) else allies or { hero } -- 지금 이 방에 살아 있는 파티원만
		if h.one then
			local best, low = if echo then nil else hero, if not echo and hero.hp < hero.maxHp and (hero.healBan or 0) <= 0 then hero.hp / max(1, hero.maxHp) else 2 -- (다친 사람이 없으면 나 · 수정에서는 수정 앞의 다친 한 명 — 없으면 나가지 않는다)
			for _, mate in list do
				local share = mate.hp / max(1, mate.maxHp)
				if mate.alive and share < 1 and share < low and inReach(mate) and (mate.healBan or 0) <= 0 then -- (회복 금지인 사람은 고르지 않는다 — 다른 다친 사람에게: 2026-11-27)
					best, low = mate, share
				end
			end
			if best then
				give(best)
			end
			return best
		end
		for _, mate in list do
			if mate.alive and inReach(mate) then
				give(mate)
				if ctx.moon then
					table.insert(self.events, { type = "moonlit", hero = mate.id, by = hero.id, n = ctx.moon }) -- 만월의 치유: 닿는 아군 모두 잠시 받는 피해 −(서버 world.luau가 버프를 건다)
				end
			end
		end
		return nil
	end
	function g.chargeMax(): number
		local _, levels = chargeOf(hero, EMPTY)
		return levels
	end
	return g
end

-- 묶음의 g.s 가운데 캐릭터 · 방의 것: 사신 게이지(리퍼 — 2026-10-31 그 전 영혼) · 열기(sim/kit.luau의 h.kit) · 달 수정(방의 crystals)
local function bridge(self, a)
	local hero, room, s = a.hero, self.room, a.g.s
	rawset(s, "gauge", nil)
	rawset(s, "heat", nil)
	rawset(s, "cr", nil)
	setmetatable(s, {
		__index = function(_, key)
			if key == "gauge" then
				return hero.kit.gauge
			elseif key == "sumN" then
				return Kit.sumN(hero) -- 나와 있는 소환수의 수(리퍼 — 2026-12-01: 사신 강림이 읽는다)
			elseif key == "heat" then
				return hero.kit.heat
			elseif key == "cr" then
				local list = {}
				for _, c in room.crystals do
					if c.owner == hero.id then
						c.t, c.life = 0, 1 -- 방에 있는 동안은 살아 있다(시간은 방이 센다)
						list[#list + 1] = c
					end
				end
				return list
			end
			return nil
		end,
		__newindex = function(t, key, value)
			if key == "gauge" then
				if hero.kit.gauge ~= value then
					hero.kit.gauge = value
					a.out.kit = true
				end
			elseif key == "heat" then
				if hero.kit.heat ~= value then
					hero.kit.heat, hero.kit.heatT = value, 0
					a.out.kit = true
				end
			elseif key ~= "cr" then
				rawset(t, key, value)
			end
		end,
	})
end

function Caster:actor(hero)
	local a = self.actors[hero]
	if a then
		return a
	end
	local kit = Kitset.of(hero.class)
	a = { hero = hero, kit = kit, skill = nil, ctx = nil, out = newOut(), body = { vx = 0, vy = 0, scale = 1, alpha = 1 }, ground = true, imp = nil, last = nil }
	a.g = makeG(self, a)
	if kit and kit.init then
		kit.init(a.g)
	end
	bridge(self, a)
	self.actors[hero] = a
	return a
end

-- 그 사람이 스킬을 쓰는 중인가(다른 기술을 시작하지 못한다)
function Caster:busy(hero): boolean
	local a = self.actors[hero]
	local sk = a and a.skill
	return sk ~= nil and not sk.done and sk.t < sk.need - EARLY
end

-- 잇기(살라맨더의 연환 — 2026-11-30 · 공방 kits/salamander.js의 cancel): 그 구간(s · i번째 · 그 구간에서 t초 흐름)의 타가 모두 나갔는가.
--  타가 있는 구간 = 마지막 타의 장을 지났다 · 누르고 있는 구간 = 가장 짧은 시간 뒤 · 타가 없는 구간 = 첫 구간이 아니면(거두는 동작). early = 화면의 시계가 앞선 몫(서버만 준다)
function Caster.hitsOut(s, i: number, t: number, early: number?): boolean
	local last = -1
	for _, e in s.evs or {} do
		if e[1] > last then
			last = e[1]
		end
	end
	t += early or 0
	if last >= 0 then
		return (s.from or 0) + floor(t * (s.fps or 14)) >= last
	elseif s.hold then
		return t >= (s.min or 0.15)
	end
	return i > 1
end
-- 잇기가 열렸는가(플레이어의 잇기 — 화면 boot.luau chainCut · 서버 canCut · world.luau World.segCutAt이 같이 쓴다):
--  보통은 위 hitsOut(그 구간의 타가 모두 나갔다)과 같다. 연타형 구간은 첫 타 뒤부터(2026-12-04 사용자 "지금 살라 난타가 1타에서 캔슬이 안되는데? …
--  연타형식 스킬들이나 몇몇 스킬들이 계속 캔슬에서 문제가 생겨"): cutEv = 이 장을 지나면 · cut = 누르고 있는 구간에서 이 초를 지나면(난타의 첫 발톱).
--  그때 끊으면 그 구간의 남은 타는 나가지 않는다(화면 · 서버 모두 — 1차 기술은 World.cutRest가 버린다).
--  DPS 시험(104 · 131)은 hitsOut(타를 다 친 뒤에 잇기 — 가장 센 쓰는 법)을 그대로 쓴다
function Caster.cutOpen(s, i: number, t: number, early: number?): boolean
	if s.cutEv then
		return (s.from or 0) + floor((t + (early or 0)) * (s.fps or 14)) >= s.cutEv
	elseif s.hold and s.cut then
		return t + (early or 0) >= s.cut
	end
	return Caster.hitsOut(s, i, t, early)
end
-- 그 사람이 쓰는 중인 기술을 id로 이을 수 있는가(연환의 짝이고 이 구간의 잇기가 열렸다 — 위 cutOpen)
function Caster:canCut(hero, id: string): boolean
	local a = self.actors[hero]
	local sk = a and a.skill
	return sk ~= nil and not sk.done and Kit.chainPair(hero, sk.id, id) and Caster.cutOpen(sk.s, sk.i, sk.t, EARLY)
end

-- 그 사람이 스킬의 동작을 하는 중인가(굳센 자세 — 그동안은 받는 피해가 더 준다)
function Caster:acting(hero): boolean
	local a = self.actors[hero]
	return a ~= nil and a.skill ~= nil and not a.skill.done
end

-- 그 사람의 것을 모두 거둔다(방을 나갔다 · 쓰러졌다)
function Caster:drop(hero)
	local a = self.actors[hero]
	if not a then
		return
	end
	self.actors[hero] = nil
	for i = #self.timers, 1, -1 do
		if self.timers[i].a == a then
			table.remove(self.timers, i)
		end
	end
	for i = #self.shots, 1, -1 do
		if self.shots[i].a == a then
			table.remove(self.shots, i)
		end
	end
end

-- 구간을 닫는다: 다 틀고 넘어가는 구간이면 아직 안 터진 장의 일을 마저 터뜨리고(화면의 시계가 조금 앞섰을 때), 끝날 때의 일을 부른다
local function closeSeg(self, a)
	local sk = a.skill
	if not sk or sk.done then
		return
	end
	sk.done = true
	local s = sk.s
	if not (s.hold or s.charge or s.till) then
		for _, e in s.evs do
			if not sk.fired[e[1]] then
				sk.fired[e[1]] = true
				self:runKit(a, sk.ctx, e[2])
			end
		end
	end
	if s.finish then
		self:runKit(a, sk.ctx, s.finish)
	end
end

local function endSkill(self, a)
	local sk = a.skill
	if sk then
		closeSeg(self, a)
		a.last = { id = sk.id, i = sk.i, at = self.room.time, ctx = sk.ctx, t = sk.t } -- t = 그 구간에서 흐른 시간(모으는 구간이면 모은 단계를 이것으로 센다)
		if a.skill == sk then
			a.skill = nil
		end
	end
end

-- 잇기로 끊기 전에(2026-12-04 — Caster.cutOpen의 연타형 구간): 화면이 그린 만큼만 남긴다
--  cutEv가 있는 구간: 그 장 뒤의 장은 터뜨리지 않는다(closeSeg가 안 터진 장을 마저 터뜨리므로 — 화면은 그 뒤를 그리지 않았다)
--  누르고 있는 구간(cut — 난타): 서버의 시계가 아직 첫 타 전이면(화면보다 늦은 몫 · EARLY) 화면이 그린 첫 타를 한 번 친다
local function cutTrim(self, a)
	local sk = a.skill
	if not sk or sk.done then
		return
	end
	local s = sk.s
	if s.cutEv then
		for _, e in s.evs do
			if e[1] > s.cutEv then
				sk.fired[e[1]] = true
			end
		end
	elseif s.hold and s.cut and s.every and sk.t < s.cut then
		sk.t = s.cut
		self:runKit(a, sk.ctx, s.every[2])
	end
end
-- 쓰던 기술을 닫는다(살라맨더의 잇기 — 1차 기술로 넘어갈 때 server world.luau가 부른다 · 아직 안 터진 장은 마저 터진다 — 연타형 구간은 위 cutTrim)
function Caster:cut(hero)
	local a = self.actors[hero]
	if a and a.skill then
		cutTrim(self, a)
		endSkill(self, a)
	end
end

-- 그 스킬의 그 구간이 시작됐다(화면이 알렸다). 받았으면 true와 모은 단계.
--  첫 구간: 앞 스킬이 (거의) 끝났을 때만. 이어지는 구간: 바로 앞 구간이 제 시간을 (거의) 다 썼을 때만 — 누르고 있는 구간은 가장 짧은 시간, 조건을 기다리는 구간은 언제든.
--  info = 그 밖에 넘기는 것 { fallen = 쓰러져 있는 파티원들(소생이 일으킨다) }
function Caster:begin(hero, id: string, seg: number, mates, info): (boolean, number?)
	local def = CAST[id]
	local skill, kit = Kitset.skill(id)
	if not def or not skill or not kit or kit.who ~= hero.class or not hero.alive or seg ~= floor(seg) then
		return false, nil
	end
	local a = self:actor(hero)
	local cur = a.skill
	if skill.instant then
		-- anytime = 다른 스킬을 쓰는 중에도 쓴다(리븐의 섬영 — 2026-10-31 사용자 "섬영 거의 그냥 쉽게 쓸수있어야해": 하던 동작은 새 자리에서 이어 간다)
		if seg ~= 1 or (cur and self:busy(hero) and not skill.anytime) then
			return false, nil
		end
		-- 끊는 순간 기술(2026-12-18 S803 — 리븐 섬영이 암살 연계 1타의 거두는 동작을 끊는다 · 공방 luneTab.js cutOpenBy): 지금 구간의 cutBy가 이 기술이고 그 구간의 타가 모두 나갔으면
		--  그 구간을 닫는다(a.last — 이어지는 구간은 그 구간의 wait초 안에 받는다 · 아래) · 아직 안 터진 장은 closeSeg가 마저 터뜨린다
		local cutIt = cur ~= nil and not cur.done and cur.s.cutBy == id and Caster.hitsOut(cur.s, cur.i, cur.t, EARLY)
		-- 겹쳐 쓰지 않는다(2026-12-19 S804q — 다시 쓰기가 없어진 섬영을 다른 스킬의 타 위에 겹쳐 연타하면 리븐 DPS가 두 배(시험 104 혼자 Lv.150: 초당 5,202,427 → 10,501,296) · 사용자 「그래야 캔슬로쓰지」 · 메이플 섀도어의 메소 익스플로전 캔슬처럼):
		--  다시 쓰기가 없는 anytime 기술은 다른 스킬을 쓰는 중이면 그 구간을 끊는 자리(cutBy · 타가 모두 나간 뒤)에서만 받는다 · 다시 쓰기가 있으면 그 전처럼 언제든
		if skill.anytime and (def.cd or 0) <= 0 and cur and self:busy(hero) and not cutIt then
			return false, nil
		end
		if skill.lock and a.lockTill and self.room.time < a.lockTill - EARLY then
			return false, nil -- (아래 lock — 섬영을 다시 쓰는 것도 그동안 받지 않는다)
		end
		self:runKit(a, self:context(a, id, 0, mates), skill.cast)
		if cutIt and a.skill == cur then
			endSkill(self, a)
			a.last.cut = true -- (아래 「이어지는 구간을 기다리는 동안」은 끊긴 때부터 센다)
		end
		-- lock(2026-12-19 S804q — 섬영으로 암살 연계의 거두는 동작을 바로 끊으면 한 번이 1.08초 → 약 0.5초라 DPS가 두 배(시험 104 혼자 Lv.150 섬영 0.15초 연타: 초당 21,012,789 · 끊지 않는 손 5,202,427) — 메이플 섀도어의 메소 익스플로전처럼 캔슬하는 기술도 제 동작 시간을 쓴다): 쓴 뒤 그만큼 다른 기술의 구간을 받지 않는다(아래 · 화면은 state.skillHold)
		if skill.lock then
			a.lockTill = self.room.time + skill.lock
		end
		return true, 0
	end
	local s = skill.segs and skill.segs[seg]
	if not s then
		return false, nil
	end
	if a.lockTill and self.room.time < a.lockTill - EARLY then
		return false, nil -- (섬영의 lock — 위 순간 기술)
	end
	local lv, ctx = 0, nil
	local surged = false -- 모으지 않고 얻은 단계(넘치는 힘) — 이 타로는 넘치는 힘이 다시 켜지지 않는다
	if seg == 1 then
		-- 이어지는 구간을 기다리는 동안(그 구간의 wait — 리븐 암살 연계 2타 · S803): 같은 기술의 첫 구간을 다시 받지 않는다 — 화면은 그동안 같은 키를 그 구간으로 보낸다
		--  (그 전에 보아 둔 것: 1타 → 섬영(끊기) → 1타 → 섬영 …으로 2타 없이 1타만 이어 쓰면 암살 연계가 240초에 813번 · 리븐 DPS +74%)
		--  마지막 구간 = 아직 남아 있는 구간(끝난 뒤 GRACE초 동안 남는다 — sk.wait = 끝난 뒤 흐른 시간) · 없으면 a.last
		local lastI, ago = nil, 0
		if cur then
			if cur.id == id then
				lastI, ago = cur.i, if cur.done then cur.wait else 0
			end
		elseif a.last and a.last.id == id then
			lastI, ago = a.last.i, self.room.time - a.last.at + (if a.last.cut then 0 else GRACE) -- (끝난 때부터 — 제 시간을 다 쓴 구간은 GRACE 뒤에 닫힌다 · 끊긴 구간은 그 자리에서)
		end
		local waitSeg = lastI and skill.segs[lastI + 1]
		-- 막는 때 = 화면이 그 구간을 기다리는 때(boot.luau setPend — 끝나거나 끊긴 때부터 wait초)보다 0.2초 짧게(2026-12-19 S804q 점검: 그 전에는 GRACE를 두 번 더해 1.8초를 막아
		--  화면이 기다림을 끝내고 새로 보낸 1타를 0.8초 동안 버렸다 — 화면에는 1타가 나가는데 서버는 치지 않는다)
		if waitSeg and waitSeg.wait and ago <= waitSeg.wait - 0.2 then
			return false, nil
		end
		if cur then
			local charged = cur.i > 1 and cur.def.segs[cur.i - 1].charge and cur.def.segs[cur.i + 1] == nil and not cur.done -- 모아 친 한 방(마지막 구간)
			local busy, chargedEnd = self:busy(hero), charged and cur.t >= cur.need - CHAIN_CHARGED
			if busy and not chargedEnd and not self:canCut(hero, id) then -- (canCut = 살라맨더의 잇기: 타가 다 나간 뒤의 거두기를 건너뛴다 — 아직 안 터진 장은 아래 endSkill이 마저 터뜨린다)
				return false, nil
			end
			if busy and not chargedEnd then
				cutTrim(self, a) -- (잇기: 연타형 구간은 화면이 그린 만큼만 — 2026-12-04)
			end
			endSkill(self, a)
		end
		-- 「때까지」 구간(뛰어올라 떨어질 때까지 — 도약)은 서버가 끝을 알 수 없어 다음 구간을 바로 받는다: 그래서 같은 기술을 다시 시작하는 데
		--  빈 방에서 잰 한 번의 시간(Caster.profile)의 TILL_GAP배는 걸리게 한다(2026-10-18 검토 — 구간을 잇달아 보내 하늘에 있는 시간을 건너뛰면 보스에게 두세 배였다).
		--  공중에서 쓰면 짧게 끝나는 것은 그대로 둔다(다시 쓰는 데만 조금 기다린다)
		if not self.dry and hasTill(skill) then
			a.began = a.began or {}
			local at = a.began[id]
			if at and self.room.time - at < Caster.profile(id, 0).time * TILL_GAP / Buffs.haste(hero) then
				return false, nil
			end
			a.began[id] = self.room.time
		end
		ctx = self:context(a, id, 0, mates)
		ctx.fallen = info and info.fallen
		-- 살라맨더의 강화판(2026-11-04 — 열기가 가득 찬 채 쓴 사냥기 · 보스기): 열기를 모두 쓰고 그 판의 모든 타가 ctx.enh배(Kit.empower · info.hot = 화면이 강화판으로 그렸는가).
		--  묶음(kits/salamander.luau)은 g.s.enh를 보고 그 기술의 더 큰 모습으로(범위도) 친다
		ctx.enh = Kit.empower(hero, ctx.kind, info and info.hot, id)
		rawset(a.g.s, "enh", ctx.enh ~= nil)
		-- 무니의 달무리(2026-11-21 — sim/kit.luau Kit.haloSpend): 달무리가 가득 찬 채 쓴 달빛 치유 = 만월의 치유(아래 g.heal — 치유량 + · 닿는 아군에게 받는 피해 −)
		local bubbles = if self.probe then 0 else Kit.haloSpend(hero, id) -- (쓴 버블의 수 — 2026-11-23: 하나라도 있으면 모두 쓴다)
		if bubbles > 0 then
			ctx.moon = bubbles
			a.out.kit = true
		end
		if ctx.enh then
			a.out.kit = true
		end
	else
		local prev = skill.segs[seg - 1]
		local held = nil -- 앞 구간(모으는 구간)에서 흐른 시간 — 서버의 시계
		if cur and cur.id == id and cur.i == seg - 1 then
			if cur.t < cur.need - EARLY then
				return false, nil -- 앞 구간이 아직 한창이다
			end
			held = cur.t
			ctx = cur.ctx
			closeSeg(self, a)
		elseif not cur and a.last and a.last.id == id and a.last.i == seg - 1 and self.room.time - a.last.at <= GRACE + (if prev.charge then LATE_CHARGE else 0.2) + (s.wait or 0) then -- (wait = 이어 누르기를 기다리는 초 — 리븐 암살 연계 2타 · S803)
			ctx = a.last.ctx -- 앞 구간이 막 끝났다(알림이 조금 늦었다)
			held = a.last.t
		else
			return false, nil
		end
		if prev.charge and held then
			-- 모은 단계는 서버가 흐른 시간으로 셈한다(화면이 말한 단계를 믿지 않는다). 만월 동안에는 모으지 않아도 끝까지 모은 것으로 친다
			--  2026-10-29 사용자 제보(초승달 가르기를 전투 호흡을 건 채 끝까지 모아 쓰면 이펙트는 나가는데 피해가 없다 — 곡괭이 코볼트 맵 왼쪽 끝의 벽에 붙어서):
			--  전에는 끝까지 모아 서버가 구간을 닫은 뒤(GRACE) 「뗐다」가 오면 위의 둘째 길로 가서 단계를 0으로 셌다 — 0단계 초승달은 낮게(발 위 11도트) 날아가
			--  바로 앞의 한 칸 높이 바위에 부딪혀 사라졌고, 화면은 4단계(높이 떠서 바위를 넘는 것)를 그렸다. 이제 닫힌 구간도 그 구간에서 흐른 시간(끝까지 = 다 모은 단계)으로 센다
			local per, levels = chargeOf(hero, prev)
			-- 넘치는 힘(액시온 4차): 끝까지 모은 강타를 맞힌 직후(3초)의 강타는 2단계에서 모으기 시작한다(한 번 쓰면 사라진다 — world.luau의 1차와 같다 · 2026-10-28: 전에는 「적어도 2단계」라 누르고 있으면 이득이 없었다)
			local surge = Passives.get(hero, "surge")
			local from = 0
			if surge and levels > 0 and not Buffs.full(hero) and hero.pass.surge > self.room.time then
				from = surge.surgeFrom
				hero.pass.surge = -1e9
				surged = true
			end
			lv = if Buffs.full(hero) then levels else math.clamp(floor(max(0, held - segTime(hero.class, prev)) / per + 0.08) + from, 0, levels)
			-- 화면이 센 단계와 맞춘다(info.claim — 흔들림 안이면 화면의 단계 · 보이는 범위 = 맞는 범위 · sim/kit.luau Kit.chargeClaim · 2026-11-11 밤)
			if not Buffs.full(hero) and info and info.claim ~= nil then
				lv = Kit.chargeClaim(lv, info.claim, max(0, held - segTime(hero.class, prev)), per, from, levels)
			end
		end
		if lv > 0 or not ctx then
			ctx = self:context(a, id, lv, mates)
			ctx.surged = surged
		end
	end
	local sk = { id = id, def = skill, i = seg, s = s, t = 0, lv = lv, fired = {}, acc = 0, ctx = ctx, limit = segLimit(hero, s), need = segNeed(hero, s), done = false, wait = 0 }
	a.skill = sk
	if s.start then
		self:runKit(a, ctx, s.start)
	end
	return true, lv, if seg == 1 then ctx.enh ~= nil else nil -- (셋째 = 강화판으로 시작했는가 — 방의 다른 사람들에게 알린다)
end

-- ---------- 한 걸음 ----------
function Caster:sub(h: number)
	local room = self.room
	self:syncMobs()
	-- 늦게 터지는 것
	local timers = self.timers
	for i = #timers, 1, -1 do
		local t = timers[i]
		t.t -= h
		if t.t <= 0 then
			table.remove(timers, i)
			self:run(t.a, t.ctx, t.fn)
		end
	end
	-- 쓰는 중인 스킬: 구간의 장 번호에 맞춰 일을 터뜨린다
	for hero, a in self.actors do
		local sk = a.skill
		if self.dry then
			-- 재는 중: 몸의 움직임을 흉내 낸다(밀고 나가기 · 뛰었다 떨어지기)
			if a.imp then
				hero.x += a.imp.v * h
				a.imp.t -= h
				if a.imp.t <= 0 then
					a.imp = nil
				end
			end
			if not a.ground then
				a.body.vy = min(a.body.vy + G.GRAVITY * h, G.MAX_FALL)
				hero.y += a.body.vy * h
				if a.body.vy >= 0 and hero.y >= a.floor then
					hero.y, a.body.vy, a.ground = a.floor, 0, true
				end
			end
		end
		if not sk then
			continue
		end
		if not hero.alive then
			a.skill = nil
			continue
		end
		local s = sk.s
		if sk.done then
			sk.wait += h
			if sk.wait >= GRACE then
				endSkill(self, a)
			end
			continue
		end
		local haste = if s.charge or s.fixed then 1 else Buffs.haste(hero) -- (fixed = 그림의 때에 맞춘 구간 — 살라맨더 화산권 2026-11-30) 공격 속도 버프: 동작 · 타격 시점 · 되풀이 타격 간격이 빨라진다(힘 모으기 구간은 그대로)
		sk.t += h * haste
		local f = (s.from or 0) + floor(sk.t * (s.fps or 14))
		for _, e in s.evs do
			if f >= e[1] and not sk.fired[e[1]] then
				sk.fired[e[1]] = true
				self:runKit(a, sk.ctx, e[2])
			end
		end
		if s.every and a.skill == sk then
			sk.acc += h * haste
			while sk.acc >= s.every[1] and a.skill == sk do
				sk.acc -= s.every[1]
				self:runKit(a, sk.ctx, s.every[2])
			end
		end
		if a.skill == sk and sk.t >= sk.limit then
			closeSeg(self, a) -- 제 시간을 다 썼다: 다음 구간의 알림을 조금 기다린다
		end
	end
	-- 날아가는 것 · 놓인 것(시험 탭의 그 줄들)
	local shots = self.shots
	for i = #shots, 1, -1 do
		local p = shots[i]
		local a = p.a
		p.t += h
		if p.target then -- 쫓아가는 것: 닿으면 onReach
			local tm = p.target
			local tx, ty = tm.aimX or tm.x, tm.y - (tm.aimTop or (if tm.def.boss then 14 else 7)) -- (부위가 있는 보스 — 용암 거인의 팔: 손으로 날아간다 · 2026-12-15 S775 · 그 전: 벽)
			local d = sqrt((tx - p.x) ^ 2 + (ty - p.y) ^ 2)
			if not aliveMob(tm) then
				table.remove(shots, i)
				continue
			end
			if d < 6 then
				if p.onReach then
					self:run(a, p.ctx, p.onReach, p)
				end
				table.remove(shots, i)
				continue
			end
			local sp = (p.speed or 200) * h
			p.x += ((tx - p.x) / d) * sp
			p.y += ((ty - p.y) / d) * sp + (p.curl or 0) * sin(p.t * 12) * h
		else
			if p.g then
				p.vy = (p.vy or 0) + p.g * h
			end
			p.x += (p.vx or 0) * h
			p.y += (p.vy or 0) * h
		end
		if p.update then
			self:run(a, p.ctx, p.update, p, h)
		end
		if p.every then
			p.acc += h
			while p.acc >= p.every[1] do
				p.acc -= p.every[1]
				self:run(a, p.ctx, p.every[2], p)
			end
		end
		if p.dmg ~= 0 then
			-- (날아가는 것의 맞는 높이: up이 있으면 그 자리에서 위로 up · 아래로 down — 땅에 붙은 것(달빛 파도 · 저승문) · 없으면 가운데에서 위아래로 h의 반씩 · 2026-12-12 S732)
			local boxUp, boxDown = p.up or p.h / 2, if p.up then p.down or 6 else p.h / 2
			for _, m in room.mobs do
				-- 몸의 크기: 병사는 반폭 7 · 높이 12. 새 몬스터는 종류마다 다르다(def.body · lift) · 나는 몬스터는 뜬 높이만큼 위에 있다
				local hh, hw, up = if m.def.boss then 26 else 12, 7, 0
				if m.def.body then
					hw, up, hh = m.def.body[1] / 2 + 1, (m.def.lift or 0) + (m.alt or 0), m.def.body[2]
				end
				local hb = m.hitBox
				if hb ~= nil then
					-- 맞는 곳이 따로 정해진 보스(용암 거인 — 지금 페이즈의 부위: 팔 전체 · sim/room.luau Room:mobsInBox와 같은 상자): 2026-12-15 S775 사용자 "용암거인 손이 있는부분이 히트박스라고 제발"
					--  그 전: 날아가는 것만 몸(def.body 116점)을 보스의 자리(벽)에 두고 재서, 회전 낫 · 화염 해일 같은 것은 벽 끝 58점 안에 닿아야 맞았다
					if not aliveMob(m) or hb == false or m.x + hb[1] > p.x + p.w / 2 or m.x + hb[2] < p.x - p.w / 2 or m.y - hb[3] < p.y - boxUp - 2 or m.y - hb[4] > p.y + boxDown then
						continue
					end
				elseif not aliveMob(m) or abs(m.x - p.x) > p.w / 2 + hw or m.y - up < p.y - boxUp - 2 or m.y - up - hh > p.y + boxDown then
					continue
				end
				local was = p.hitSet[m]
				if was ~= nil and not (p.tick and p.t - was >= p.tick) then
					continue
				end
				p.hitSet[m] = p.t
				self:run(a, p.ctx, function()
					local o = p.o or EMPTY
					local landed = {}
					self:strike(a, m, p.dmg, o, landed)
					self:follow(a, landed, o)
					if p.onHit then
						p.onHit(p, m)
					end
				end)
			end
		end
		-- 벽 · 땅에 닿으면 끝난다(재는 빈 방에는 칸이 없다 — 발밑 높이를 땅으로 친다)
		local wall = ((p.vx or 0) ~= 0 or (p.vy or 0) ~= 0) and not p.ghost
		if wall then
			if room.scene then
				local cx, cy = floor(p.x / G.TILE), floor(p.y / G.TILE)
				wall = Physics.cell(room.scene, cx, cy) == "#"
				if wall and p.step then -- 낮은 단은 넘어간다(궁수의 화살 — 2026-12-24 S851): step = 넘어가는 높이를 칸 수로 돌려주는 함수(앞에 맞을 적이 있나에 따라 — 2026-12-25 S860)
					for k = 1, p.step() do
						if Physics.cell(room.scene, cx, cy - k) ~= "#" then
							wall = false
							break
						end
					end
				end
			else
				wall = self.dry and a.floor ~= nil and p.y >= a.floor
			end
		end
		if p.dead or p.t >= p.life or wall then
			if p.finish then
				self:run(a, p.ctx, p.finish, p, wall)
			end
			table.remove(shots, i)
		end
	end
end

-- 방의 한 걸음(heroes = 지금 방에 있는 사람들 { [번호] = 캐릭터 }). 일어난 일을 events에 적는다: "kit"(맞은 것 · 잡은 것 — 그 사람의 일) · "healed" · "buffs" · "crystalGone"
function Caster:step(heroes, dt: number, events)
	local here = {}
	for _, h in heroes do
		here[h] = true
	end
	for hero in self.actors do
		if not here[hero] then
			self:drop(hero)
		end
	end
	if next(self.actors) == nil then
		-- (2026-11-19 검토: 스킬을 쓰는 사람이 없어도 모인 일은 내보낸다 — 1차 대검으로 일어난 무니 「가호」의 치유가 여기 쌓였다가
		--  누가 2차 스킬을 쓸 때 한꺼번에 터졌다. 그동안 치유받은 사람의 화면에는 체력도 숫자도 오지 않았다)
		if #self.events > 0 then
			self:flush(events)
		end
		return
	end
	local n = max(1, math.ceil(dt / SUB - 1e-6))
	for _ = 1, n do
		self:sub(dt / n)
	end
	self:flush(events)
end

-- 모인 결과를 일로 내보낸다(구간이 시작될 때 바로 터진 것도 여기서 나간다)
function Caster:flush(events)
	for hero, a in self.actors do
		local out = a.out
		if #out.hits > 0 or #out.kills > 0 or out.kit or out.heal or out.crystals or out.crystalGone then
			table.insert(events, { type = "kit", hero = hero.id, result = out })
			a.out = newOut()
		end
	end
	for _, e in self.events do
		table.insert(events, e)
	end
	table.clear(self.events)
end

-- ---------- 재 보기 ----------
-- 그 스킬을 빈 방에서 열 번 써 보고 잰다: time = 한 번 쓰는 데 걸리는 시간(초) · w = 붙어 있는 적 한 마리가 다 맞았을 때의 몫의 합 · hits = 맞는 횟수.
--  화면이 하는 일(구간 잇기)을 흉내 낸다: 이어 누르는 구간은 바로 누르고, 누르고 있는 구간은 가장 짧게, 모으는 구간은 lv단계까지만 모은다.
--  캐릭터는 그 스킬만 배운 모습이다(영혼 · 열기 · 표식 · 수정 없음) — 장치가 얹는 것은 여기에 들지 않는다. 설계가 따로 정한 값(CAST의 w · time)이 있으면 그것을 쓴다
local PROFILE = {}
local X0, Y0 = 2000, 176

-- 화면이 하는 일(구간 잇기)을 흉내 내어 그 스킬을 한 번 쓴다 — 재 볼 때와 테스트가 쓴다(self.dry = true인 방에서). 걸린 시간(초)을 돌려준다.
--  이어 누르는 구간은 바로 누르고, 누르고 있는 구간은 hold초(없으면 가장 짧게), 모으는 구간은 lv단계까지만 모은다. tick() = 방의 시간을 SUB만큼 흘리고 self:sub(SUB)를 부르는 함수
function Caster:dryCast(hero, id: string, lv: number, tick, hold: number?): number
	local skill = Kitset.skill(id)
	local a = self:actor(hero)
	a.floor = a.floor or hero.y
	a.ground, a.body.vy, a.imp = true, 0, nil
	if skill.instant then
		self:run(a, self:context(a, id, 0, nil), skill.cast, a.g)
		return 0
	end
	assert(self:begin(hero, id, 1, nil), "시작하지 못했다 " .. id)
	local t, st = 0, 0 -- st = 이 구간에 들어선 뒤 흐른 시간
	a.skill.limit = math.huge -- 구간을 끝내는 것은 이쪽이다
	while a.skill and t < 12 do
		tick()
		t += SUB
		st += SUB
		local sk = a.skill
		if not sk then
			break
		end
		local s = sk.s
		local over
		if s.loop then
			over = st >= s.dur
		elseif s.hold then
			over = st >= math.max(s.min or 0.15, math.min(hold or 0, s.max or 3))
		elseif s.charge then
			over = st >= segTime(hero.class, s) + (s.per or RULE.charge) * lv + (if lv > 0 then 0.02 else 0)
			if hero.pass and not self.probe then
				hero.pass.breathTill = self.room.time + 0.3 -- 깊은 호흡(액시온 — 2026-12-03): 모으는 구간 동안(아래 다음 구간에서 Passives.breathTake)
			end
		elseif s.till then
			over = s.till(a.g) or st >= (s.max or 1.5)
		else
			over = st >= segTime(hero.class, s)
		end
		if over then
			local nextS = skill.segs[sk.i + 1]
			if nextS then
				-- 다음 구간: 모은 단계는 이쪽이 정한다(시간으로 세는 것은 begin의 일이다 — 따로 테스트한다)
				closeSeg(self, a)
				local ctx = sk.ctx
				if s.charge then
					local bm = if self.probe then 1 else Passives.breathTake(hero) -- 깊은 호흡: 모으는 동안 덜 받은 피해만큼 세진다(2026-12-03)
					if lv > 0 or bm > 1 then
						ctx = self:context(a, id, lv, ctx.mates)
						if bm > 1 and typeof(ctx.unit) == "number" then
							ctx.unit *= bm
						end
					end
				end
				a.skill = { id = id, def = skill, i = sk.i + 1, s = nextS, t = 0, lv = ctx.lv, fired = {}, acc = 0, ctx = ctx, limit = math.huge, need = segNeed(hero, nextS), done = false, wait = 0 }
				st = 0
				if nextS.start then
					self:run(a, ctx, nextS.start, a.g)
				end
			else
				endSkill(self, a)
			end
		end
	end
	return t
end

local function measure(id: string, lv: number)
	local def = CAST[id]
	assert(Caster.makeDry, "재 볼 방을 짓는 함수가 없다(sim/room.luau가 넣는다)")
	local at = X0 + (def.at or 14) -- 적이 서 있는 자리: 붙어 있다(몸이 나아가거나 멀리 던지는 기술은 설계가 정한 자리 — 그 타가 떨어지는 곳)
	local room, dummy = Caster.makeDry(at, Y0)
	local self = Caster.new(room)
	self.dry = true
	local total, hits = 0, 0
	self.probe = function(m, w)
		if m == dummy then
			total += w
			hits += 1
		end
	end
	local hero = Hero.new(0, def.who)
	hero.skills = { [id] = 1 }
	local time = 0
	local function tick()
		room.time += SUB
		self:sub(SUB)
	end
	for _ = 1, TRIALS do
		hero.x, hero.y, hero.dir = X0, Y0, 1
		dummy.x, dummy.stun, dummy.bind, dummy.bindImm = at, 0, 0, 0
		time += self:dryCast(hero, id, lv, tick)
	end
	-- 남은 것(늦게 터지는 것 · 놓인 불길)이 다 끝날 때까지 돌린다
	local guard = 0
	while (#self.timers > 0 or #self.shots > 0) and guard < 20 do
		tick()
		guard += SUB
	end
	return { time = time / TRIALS, w = total / TRIALS, hits = hits / TRIALS, errors = self.errors }
end

function Caster.profile(id: string, lv: number?)
	local key = id .. ":" .. tostring(lv or 0)
	local p = PROFILE[key]
	if not p then
		local def = CAST[id]
		p = measure(id, lv or 0)
		p.measured = p.w
		if def.w then
			p.w = def.w
		end
		if def.time then
			p.time = def.time
		end
		if p.w <= 0 then
			p.w = 1 -- 빈 방에서는 맞는 것이 없는 스킬(묶기만 하는 것 · 회복)
		end
		PROFILE[key] = p
	end
	return p
end

return Caster
