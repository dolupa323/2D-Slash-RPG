-- 묵은 세머리의 기믹 「세 머리 꺾기」(2026-11-14 — 공방 design/weekboss.js의 gimmick.mod 'heads' · 설계 design/bossPlan.js oldwyrm · 혼테일 · 글리옥을 보고 짠 것)
--  사용자 2026-11-14: "지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고 퀄리티도 훌륭해야한다"
--  2026-11-27 다시(사용자 "쌍둥이 수문장, 종지기, 묵은 세머리도 퀘스트와 스토리와 정확하게 이어져야하고 패턴도 독창적인 기막과 파훼하는 재미가 있어야해") — 헛친 머리:
--  · 머리마다의 공격(패턴의 head — 1 앞 = 물기 · 2 가운데 = 숨 · 3 뒤 = 불덩이)이 끝났을 때(물결 · 떨어질 자리가 다 터진 뒤) 그 공격에 아무도 맞지 않았으면
--    그 머리가 헛친 채 드러난다(gape — open초 · state "gape<머리>": 물기는 바닥에 박힌 채 · 숨은 목구멍을 벌린 채 · 불덩이는 고개를 젖힌 채. 그동안 세머리는 아무것도 하지 않는다)
--  · 드러난 동안 넣은 피해만 그 머리의 게이지(최대 체력의 gauge몫)를 채운다 — 차면 그 머리가 꺾인다(그 머리의 패턴은 쓰지 않는다). 게이지는 꺾이기 전까지 남는다
--  · 첫 머리를 꺾은 뒤 window초 안에 셋을 다 꺾으면 쓰러진다(state "slump" — slump.time초 · 받는 피해 slump.mul배) → 그 뒤 세 머리가 다시 선다
--  · 못 꺾으면 꺾인 머리들이 다시 고개를 든다(게이지도 처음부터)
--  (그 전: 아무 피해나 지금 머리의 게이지를 채웠다 — 딜만 넣으면 됐다)
--  화면에 보내는 것(events type "gim"): gape(드러난 머리 · 초) · broke(꺾인 머리 · 남은 초) · all(쓰러짐) · regrow(다시 섬) · up(쓰러짐이 끝남) — client/lune/headsView.luau
--  숫자는 모두 제가 정한 것(밸런스는 사용자 몫)
local GimKit = require(script.Parent.gimKit) -- 기믹이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local Heads = {}

local G = GimKit.G

function Heads.is(mob): boolean
	local g = mob and mob.def and mob.def.story and mob.def.story.gimmick
	return g ~= nil and g.mod == "heads"
end

local function reset(h)
	h.window = nil
	h.broken = { false, false, false }
	h.gauge = { 0, 0, 0 }
end

function Heads.init(room, boss)
	room.headsBoss = true
	boss.heads = { slump = 0, gape = nil, pend = nil }
	reset(boss.heads)
end

local function brokenCount(h): number
	local n = 0
	for _, b in h.broken do
		if b then
			n += 1
		end
	end
	return n
end

-- 꺾인 머리의 패턴은 쓰지 않는다 · 쓰러져 있는 동안 · 드러난 동안은 아무것도
function Heads.can(room, mob, p): boolean
	local h = mob.heads
	if not h then
		return true
	end
	if h.slump > 0 or h.gape then
		return false
	end
	return not (p.head and h.broken[p.head])
end

-- 머리의 공격을 시작했다(Room:bossBegin이 부른다): 맞았는지 적기 시작한다
function Heads.start(room, mob, p)
	local h = mob.heads
	if h and p and p.head and not h.broken[p.head] then
		h.pend = { head = p.head, hit = false }
	elseif h then
		h.pend = nil
	end
end

-- 그 보스의 공격에 누가 맞았다(Room:hurtHero가 부른다 — 피해가 들어갔을 때만)
function Heads.hurt(mob)
	local h = mob.heads
	if h and h.pend then
		h.pend.hit = true
	end
end

-- 받은 피해: 쓰러져 있으면 더 · 드러난 머리의 게이지를 채운다
function Heads.dmgIn(room, mob, dmg: number): number
	local h, g = mob.heads, G(mob)
	if not h then
		return dmg
	end
	if h.slump > 0 then
		return math.max(1, math.floor(dmg * g.slump.mul + 0.5))
	end
	local k = h.gape and h.gape.head
	if not k or h.broken[k] then
		return dmg -- 드러나지 않은 머리는 꺾이지 않는다
	end
	h.gauge[k] += dmg
	if h.gauge[k] >= mob.maxHp * g.gauge then
		h.broken[k] = true
		h.gauge[k] = 0
		h.gape = nil
		mob.state, mob.t, mob.rest = "idle", 0, 0.5
		if not h.window then
			h.window = g.window
		end
		room.gimQ = room.gimQ or {}
		if brokenCount(h) >= 3 then
			-- 셋을 다 꺾었다: 쓰러진다
			h.slump = g.slump.time
			h.window = nil
			room:bossSpotsOff(mob)
			mob.state, mob.t, mob.pat = "slump", 0, 0
			mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
			table.insert(room.gimQ, { type = "gim", k = "all", mob = mob.id, t = g.slump.time })
		else
			table.insert(room.gimQ, { type = "gim", k = "broke", mob = mob.id, head = k, t = h.window })
		end
	end
	return dmg
end

-- 지금 드러난 머리의 게이지의 몫(0~1 — 화면) · 꺾인 수
function Heads.view(mob): (number, number)
	local h = mob.heads
	if not h then
		return 0, 0
	end
	local k = h.gape and h.gape.head
	local f = if k then math.clamp(h.gauge[k] / math.max(1, mob.maxHp * G(mob).gauge), 0, 1) else 0
	return f, brokenCount(h)
end

-- 지금 모습(그 방에서 쓰러졌다가 다시 일어나 화면을 새로 그린 사람에게 — world.luau World.sendGim · 2026-12-26 S863). again = 소리 · 큰 말 없이 모습만
function Heads.now(mob): { any }
	local h, g, out = mob.heads, G(mob), {}
	if not h then
		return out
	elseif h.slump > 0 then
		return { { type = "gim", k = "all", mob = mob.id, t = h.slump, again = true } }
	end
	for i = 1, 3 do
		if h.broken[i] and h.window then
			table.insert(out, { type = "gim", k = "broke", mob = mob.id, head = i, t = h.window, again = true })
		end
	end
	if h.gape then
		table.insert(out, { type = "gim", k = "gape", mob = mob.id, head = h.gape.head, t = h.gape.t, f = math.clamp(h.gauge[h.gape.head] / math.max(1, mob.maxHp * g.gauge), 0, 1), again = true })
	end
	return out
end

-- 그 보스의 물결 · 떨어질 자리가 아직 남았나
local function pending(room, mob): boolean
	for _, w in room.waves or {} do
		if w.mob == mob then
			return true
		end
	end
	for _, b in room.blasts or {} do
		if b.mob == mob then
			return true
		end
	end
	return false
end

-- 보스의 걸음 앞에서(Room:stepBoss): 쓰러져 있는 동안 · 드러난 동안이 이끌면 true · 머리의 시계 · 헛친 머리를 본다
function Heads.boss(room, mob, heroes, dt: number, events): boolean
	local h, g = mob.heads, G(mob)
	if h.slump > 0 then
		h.slump -= dt
		mob.state = "slump"
		if h.slump <= 0 then
			h.slump = 0
			reset(h)
			mob.state, mob.t, mob.rest = "idle", 0, 0.8
			table.insert(events, { type = "gim", k = "up", mob = mob.id })
		end
		return true
	end
	if h.window then
		h.window -= dt
		if h.window <= 0 then
			reset(h)
			h.gape = nil
			table.insert(events, { type = "gim", k = "regrow", mob = mob.id })
		end
	end
	if h.gape then
		h.gape.t -= dt
		mob.state = "gape" .. h.gape.head
		if h.gape.t <= 0 then
			h.gape = nil
			mob.state, mob.t, mob.rest = "idle", 0, 0.6
			table.insert(events, { type = "gim", k = "shut", mob = mob.id })
		end
		return true
	end
	-- 머리의 공격이 다 끝났다(패턴 · 물결 · 떨어질 자리): 아무도 맞지 않았으면 그 머리가 드러난다
	local p = h.pend
	if p and (mob.state == "idle" or mob.state == "run") and not pending(room, mob) then
		h.pend = nil
		if not p.hit and not h.broken[p.head] then
			h.gape = { head = p.head, t = g.open or 4 }
			room:bossSpotsOff(mob)
			mob.state, mob.t, mob.pat = "gape" .. p.head, 0, 0
			mob.chain, mob.chainPat, mob.quick, mob.alt = nil, 0, 1, 0
			table.insert(events, { type = "gim", k = "gape", mob = mob.id, head = p.head, t = g.open or 4, f = math.clamp(h.gauge[p.head] / math.max(1, mob.maxHp * g.gauge), 0, 1) })
			return true
		end
	end
	return false
end

return Heads
