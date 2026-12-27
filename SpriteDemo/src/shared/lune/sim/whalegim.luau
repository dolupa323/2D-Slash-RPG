-- 늙은 모래고래의 기믹(2026-12-04 S625 — 공방 design/weekboss.js의 gimmick.mod 'whale' · 설계 design/desertPlan.js DESERT_BOSSES · 9지역 은모래 사막 · 하드는 2026-12-27 S866)
--  사용자 2026-12-04: "160레벨에도 컨텐츠좀 더 쌓자 스토리에 어울리는 보스 만들고 160대에 보스 2마리정도 만들고 노말만 만들고 …" → "진행해"
--  · 막히는 숨구멍(choke — 공통 기믹 · 못 풀면 거의 전멸): first초 뒤 · 그 뒤 every초마다(하던 패턴이 끝나 서 있을 때) 고래가 떠올라 숨이 막힌다(state "choke" — 패턴을 쓰지 않는다 ·
--    그림 = 물줄기의 뿜는 장). 그동안 time초:
--      - 막힌 숨구멍의 게이지 = 고래 최대 체력의 gauge몫 — 그동안 고래에게 넣은 피해가 그것을 깎는다(맞는 것은 그대로 · 체력도 준다)
--      - 바닥에 검은 모래가 차오른다: 발이 바닥에서 floor.up점 안인 사람은 floor.tick초마다 최대 체력의 floor.pct%(트루 데미지 — 기믹) → 양쪽의 모래배 잔해(발판)에 올라서서 친다
--    게이지를 다 깎으면 숨을 토한다 → 휘청(stagger.time초 — 받는 피해 stagger.mul배 · 그림 = 쓰러짐의 첫 장) ·
--    time초 안에 못 깎으면 「검은 물보라」 — 살아 있는 사람마다 최대 체력의 fail몫(트루 데미지) + 고래가 최대 체력의 regain몫을 되찾는다
--  · 고래의 노래(체력 절반)는 기믹이 아니라 phase(rage — 쉬는 틈이 짧아진다 · sim/room.luau)
--  화면에 보내는 것(events type "gim"): choke(막힘 · 초 · 게이지) · gauge(남은 몫 · 남은 초) · clear(숨을 토함 — 휘청) · burst(실패 — 검은 물보라) · back(휘청이 끝남) — client/lune/whaleView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local Hero = require(script.Parent.hero)
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local Whale = {}
local SAY = 0.25 -- 남은 몫을 화면에 알리는 틈(초)

local G = GimKit.G

local alive = GimKit.alive

function Whale.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "whale"
end

function Whale.init(room, boss)
	room.whaleBoss = true
	local C = GimKit.part(room, boss, "choke") -- (하드의 수는 gimmick.hard.choke가 덮는다 — 2026-12-27 S866)
	boss.whale = { C = C, chokeT = C.first, choke = nil, stagger = 0 }
end

local trueHit = GimKit.trueHit

-- 바닥(고래가 선 높이)에서 발이 up점 안인가 — 발판 위의 사람은 아니다
function Whale.onFloor(mob, h, up: number): boolean
	return h.y >= mob.y - up
end

local function startChoke(room, mob, events)
	local C = mob.whale.C
	room:bossSpotsOff(mob)
	mob.state, mob.t, mob.pat = "choke", 0, 0
	mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
	local need = math.max(1, math.floor(mob.maxHp * C.gauge + 0.5))
	mob.whale.choke = { t = C.time, left = need, need = need, tick = C.floor.tick, sayT = 0 }
	table.insert(events, { type = "gim", k = "choke", mob = mob.id, t = C.time, need = need, up = C.floor.up })
end

-- 지금 모습(그 방에서 쓰러졌다가 다시 일어나 화면을 새로 그린 사람에게 — world.luau World.sendGim · 2026-12-26 S863). again = 소리 · 큰 말 없이 모습만
function Whale.now(mob): { any }
	local ch = mob.whale and mob.whale.choke
	if not ch then
		return {}
	end
	return {
		{ type = "gim", k = "choke", mob = mob.id, t = math.max(0, ch.t), need = ch.need, up = mob.whale.C.floor.up, again = true },
		{ type = "gim", k = "gauge", mob = mob.id, n = math.max(0, ch.left / ch.need), t = math.max(0, ch.t), again = true },
	}
end

-- 보스의 걸음 앞에서(Room:stepBoss): 숨이 막혀 있거나 휘청이면 true(패턴을 고르지 않는다)
function Whale.boss(room, mob, heroes, dt: number, events): boolean
	local w = mob.whale
	local C = w.C
	-- ① 휘청(숨을 토했다)
	if w.stagger > 0 then
		w.stagger -= dt
		if w.stagger <= 0 then
			w.stagger = 0
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "back", mob = mob.id })
		end
		return true
	end
	-- ② 막힌 숨구멍
	local ch = w.choke
	if ch then
		ch.t -= dt
		-- 바닥에 차오른 검은 모래: tick초마다 바닥의 사람
		ch.tick -= dt
		if ch.tick <= 0 then
			ch.tick += C.floor.tick
			for _, h in heroes do
				if alive(h) and Whale.onFloor(mob, h, C.floor.up) then
					trueHit(events, h, mob, C.floor.pct / 100, true)
				end
			end
		end
		ch.sayT -= dt
		if ch.sayT <= 0 then
			ch.sayT = SAY
			table.insert(events, { type = "gim", k = "gauge", mob = mob.id, n = math.max(0, ch.left / ch.need), t = math.max(0, ch.t) })
		end
		if ch.left <= 0 then
			w.choke, w.chokeT = nil, C.every
			w.stagger = C.stagger.time
			mob.state, mob.t = "stagger", 0
			table.insert(events, { type = "gim", k = "clear", mob = mob.id, t = C.stagger.time })
		elseif ch.t <= 0 then
			w.choke, w.chokeT = nil, C.every
			for _, h in heroes do
				if alive(h) and not h.god then
					h.invuln = 0 -- (못 풀면 반드시 맞는다 — 바닥 틱의 무적에 막히지 않게: 용암 거인의 대분화와 같은 법 · 관리자의 시험용 무적만 빼고)
					trueHit(events, h, mob, C.fail)
				end
			end
			mob.hp = math.min(mob.maxHp, mob.hp + math.floor(mob.maxHp * C.regain + 0.5))
			mob.state, mob.t, mob.rest = "idle", 0, 1.0
			table.insert(events, { type = "gim", k = "burst", mob = mob.id, hp = mob.hp })
		end
		return true
	end
	-- ③ 숨이 막힐 때가 됐다: 하던 패턴이 끝나 서 있을 때(뛰어오른 중이 아닐 때)
	w.chokeT -= dt
	if w.chokeT <= 0 and mob.state == "idle" and (mob.alt or 0) <= 0 then
		startChoke(room, mob, events)
		return true
	end
	return false
end

-- 받는 피해: 숨이 막힌 동안 넣은 피해가 게이지를 깎는다 · 숨을 토해 휘청이면 더 받는다
function Whale.dmgIn(room, mob, dmg: number): number
	local w = mob.whale
	if not w then
		return dmg
	end
	if w.stagger > 0 then
		return math.max(1, math.floor(dmg * w.C.stagger.mul + 0.5))
	end
	local ch = w.choke
	if ch and dmg > 0 then
		ch.left = math.max(0, ch.left - dmg)
	end
	return dmg
end

-- 방을 떠나거나 싸움이 끝났다
function Whale.stop(room, mob, events)
	local w = mob and mob.whale
	if not w then
		return
	end
	if w.choke then
		table.insert(events, { type = "gim", k = "back", mob = mob.id })
	end
	w.choke = nil
	w.stagger = 0
end

return Whale
