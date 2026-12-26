-- 룬 · 별똥별 조각의 셈(공방 js/lune/design/rune.js · 2026-11-07 사용자: "메이플 룬을 답습해서 만들자 미끼두는 방식도 채용하자 누가봐도 먹어야되게 보이는 별똥별 조각이 떨어지고
--  그걸 안먹는 걸 로그나 정보로 수집해서 매크로 위험수치를 판단할수있게"). 화면도 서버도 모르는 순수한 셈 — server/lune/modules/runeGuard.luau가 부르고 시험(136)이 직접 돌린다.
--
--  2026-11-16 — 룬은 「사람마다 자기 룬」(사용자: "룬을 쓰고 다시 게임을 껐다 키거나, 채널을 변경하거나 이러면 15분 제한을 회피하면서 룬을 연속적으로 사용한다거나 패널티를 회피한다거나
--   패널티가 없는사람이 패널티가 옮아버린다거나 룬 관련 모든 문제를 확인하고 정상화 시켜야해"):
--   전에는 룬이 맵(채널의 방)마다 하나였고 저주의 초는 캐릭터에, 쿨 · 가호는 계정에 따로 있었다 → 남의 룬 곁에서 사냥한 초가 내게 쌓이고(옮는다) ·
--   그 초를 지닌 사람이 가는 맵마다 룬이 놓여 번지고 · 캐릭터를 바꾸면 저주가 없고 · 곁의 사람이 룬을 풀어 주면 매크로의 저주도 풀렸다.
--   이제 맵의 것은 하나도 없다 — 계정마다 시계 하나(h)뿐이다:
--    h = 룬을 푼 뒤 사냥터에서 사냥한 초(계정에 남는다 — 다시 접속 · 채널 · 서버 · 캐릭터를 바꿔도 그대로)
--    h ≥ own → 내 룬이 내가 선 사냥 맵에 나온다(나에게만 보이고 나만 푼다 · 맵을 옮기면 그 맵에 다시 놓인다)
--    저주의 단계 = Rune.stageOf(h - own): 내 룬을 두고 after초 더 사냥하면 1단계 · every초마다 하나씩
--    해방 → h = 0(저주도 풀린다) · 경험치 +buff.xp buff.time초 · cooldown초 동안은 다시 풀 수 없다(h가 own이 되려면 어차피 그만큼 걸린다 — 겹 자물쇠)
--   남의 룬은 보이지도 않고 내 시계에 아무 일도 하지 않는다.
--
--  사람(p) = { h · cdUntil 다시 풀 수 있는 때 · buffUntil 경험치가 오르는 때 · mine { key 맵(방), x, y, id } | nil 나와 있는 내 룬 · nextId · try { arrows, deadline, rune } | nil · retryAt
--             · bait { nextAt, cur { id, x, y, untilAt } | nil, nextId } }
--  별똥별의 기록(stat — 매크로 확인의 st.bait) = { shown = { 때 … }, got = { 때 … }, missed = { 때 … } }
--  시각 now = os.time()(초)
local D = require(script.Parent.Parent.data["rune.generated"])

local Rune = {}
Rune.DATA = D
local R, B = D.rune, D.bait

-- ---------- 룬(사람마다 — 계정의 시계 하나) ----------
-- h의 한도: 가장 높은 단계가 된 뒤로는 더 쌓지 않는다(저장하는 수가 끝없이 커지지 않게)
Rune.H_MAX = R.own + R.curse.after + R.curse.every * #R.curse.cut

function Rune.newPlayer()
	return { h = 0, cdUntil = 0, buffUntil = 0, mine = nil, nextId = 1, try = nil, retryAt = 0, bait = { nextAt = nil :: number?, cur = nil, nextId = 1 } }
end

-- 사냥터에서 dt초 사냥했다(server runeGuard.luau가 1초마다 — 그 사람이 직접 잡고 있을 때만)
function Rune.hunted(p, dt: number)
	p.h = math.min(Rune.H_MAX, (p.h or 0) + dt)
end
-- 내 룬이 나올 때인가(룬을 푼 뒤 own초 사냥했다)
function Rune.due(p): boolean
	return (p.h or 0) >= R.own
end
-- 내 룬이 나올 때까지 더 사냥할 초(2026-12-26 S865 사용자: "사냥터 룬 언제뜨는지좀 알수있개해줘")
function Rune.needOf(p): number
	return math.max(0, math.ceil(R.own - (p.h or 0)))
end
-- 저주의 단계(0 = 없다): n = 내 룬을 두고 사냥한 초 → after초부터 1단계 · every초마다 하나씩 · 가장 높은 단계까지
function Rune.stageOf(n: number): number
	local over = n - R.curse.after
	if over < 0 then
		return 0
	end
	return math.min(#R.curse.cut, 1 + math.floor(over / R.curse.every))
end
-- 그 사람의 저주 단계 · 덜 받는 몫(0 ~ 1)
function Rune.stageFor(p): number
	return Rune.stageOf((p.h or 0) - R.own)
end
function Rune.cutFor(p): number
	local s = Rune.stageFor(p)
	return if s > 0 then R.curse.cut[s] else 0
end
-- 경험치에 곱하는 배율(룬의 힘 — 해방한 뒤 buff.time초)
function Rune.xpMul(p, now: number): number
	return if p and p.buffUntil > now then 1 + R.buff.xp else 1
end

-- 내 룬을 그 맵(방)의 그 자리에 놓는다(맵을 옮기면 새 맵에 다시 — 풀던 것은 버린다)
function Rune.place(p, key: string, x: number, y: number)
	p.mine = { key = key, x = x, y = y, id = p.nextId }
	p.nextId += 1
	p.try = nil
end
-- 내 룬을 걷는다(사냥 맵을 떠났다 — 시계 h는 그대로라 다음 사냥 맵에 다시 놓인다)
function Rune.lift(p)
	p.mine = nil
	p.try = nil
end

-- 해방을 시작한다(↑ — 내 룬 곁에서). 돌려주는 것: 화살표들(서버가 고른다) | nil, 까닭("none" · "far" · "cool" · "wait")
function Rune.start(p, now: number, key: string, x: number, y: number, rnd: (number) -> number)
	local r = p.mine
	if not r or r.key ~= key then
		return nil, "none"
	end
	if math.abs(x - r.x) > R.reach.x or math.abs(y - r.y) > R.reach.y then
		return nil, "far"
	end
	if p.cdUntil > now then
		return nil, "cool"
	end
	if p.retryAt > now then
		return nil, "wait"
	end
	local arrows = {}
	for i = 1, R.keys do
		arrows[i] = R.arrows[rnd(#R.arrows)]
	end
	p.try = { arrows = arrows, deadline = now + R.time, rune = r.id }
	return arrows, nil
end

-- 누른 화살표들의 대답. 돌려주는 것: "done"(해방) · "wrong" · "late" · "none"(풀 것이 없다 — 그 사이 맵을 옮겼다)
function Rune.answer(p, keys: any, now: number): string
	local t = p.try
	p.try = nil
	if not t then
		return "none"
	end
	if not p.mine or p.mine.id ~= t.rune then
		return "none"
	end
	if now > t.deadline + 1 then -- (1초의 여유: 서버의 시각은 초 단위(os.time)라 화면의 막대가 아직 남았는데 「늦었다」가 될 수 있었다 — 2026-12-03 점검)
		p.retryAt = now + R.retry
		return "late"
	end
	if typeof(keys) ~= "table" or #keys ~= #t.arrows then
		p.retryAt = now + R.retry
		return "wrong"
	end
	for i, a in t.arrows do
		if keys[i] ~= a then
			p.retryAt = now + R.retry
			return "wrong"
		end
	end
	p.mine = nil
	p.h = 0 -- 다음 룬은 다시 own초 사냥한 뒤 · 저주도 풀린다(단계는 h로 센다)
	p.buffUntil = now + R.buff.time
	p.cdUntil = now + R.cooldown
	return "done"
end

-- 화면에 보낼 내 룬의 모습: 지금 선 맵(key)에 나와 있는 내 룬 · 내 저주의 단계(stage = curse — 룬의 그림이 검붉어진다) · 남은 초들
function Rune.view(p, key: string?, now: number)
	local r = p.mine
	local st = Rune.stageFor(p)
	return {
		rune = if r and key and r.key == key then { x = r.x, y = r.y, id = r.id } else nil,
		stage = st,
		curse = st,
		buffLeft = math.max(0, p.buffUntil - now),
		cdLeft = math.max(0, p.cdUntil - now),
		need = Rune.needOf(p), -- 내 룬이 나올 때까지 더 사냥할 초(0 = 나왔다 · 나올 때다) · run = 지금 시계가 가는 중(2026-12-26 S865: 버프 줄의 룬 칸)
		run = p.run == true,
	}
end

-- ---------- 별똥별 조각(사람마다) ----------
local function pushTime(list: { number }, now: number)
	table.insert(list, now)
	while list[1] and now - list[1] > B.window do
		table.remove(list, 1)
	end
end
function Rune.newStat()
	return { shown = {}, got = {}, missed = {} }
end

-- 1초마다: 떨어뜨릴 때인가 · 떠 있던 것이 사라졌나. hunting = 지금 사냥 중(지난 B.hunt.window초 안에 B.hunt.kills마리 넘게). 돌려주는 것: "drop" · "miss" · nil
function Rune.baitTick(p, stat, now: number, hunting: boolean, rnd: (number, number) -> number): string?
	local b = p.bait
	if b.cur then
		if now > b.cur.untilAt then
			b.cur = nil
			pushTime(stat.missed, now)
			return "miss"
		end
		return nil
	end
	if not hunting then
		return nil
	end
	if not b.nextAt then
		b.nextAt = now + rnd(B.every[1], B.every[2])
		return nil
	end
	if now >= b.nextAt then
		b.nextAt = now + rnd(B.every[1], B.every[2])
		return "drop"
	end
	return nil
end
-- 떨어뜨린다(서버가 자리를 정한 뒤). route = 그 사람이 다니던 길 위(주워도 사람의 증거로 치지 않는다 — 2026-11-13)
function Rune.baitDrop(p, stat, now: number, x: number, y: number, route: boolean?)
	local b = p.bait
	b.cur = { id = b.nextId, x = x, y = y, untilAt = now + B.life, route = route == true }
	b.nextId += 1
	pushTime(stat.shown, now)
	return b.cur
end
-- 몸이 닿았다(서버의 내 자리로 잰다): 주웠나
function Rune.baitPick(p, stat, now: number, id: any, x: number, y: number): boolean
	local c = p.bait.cur
	if not c or c.id ~= id or now > c.untilAt then
		return false
	end
	if math.abs(x - c.x) > 16 or math.abs(y - c.y) > 28 then
		return false
	end
	p.bait.cur = nil
	pushTime(stat.got, now)
	return true
end
-- 매크로 의심(매크로 확인의 Macro.level이 쓴다): 지난 window초 동안 하나도 줍지 않고 놓친 수가 high · mid 넘으면
function Rune.baitLevel(stat, now: number): string?
	if not stat then
		return nil
	end
	local function count(list)
		local n = 0
		for _, t in list do
			if now - t <= B.window then
				n += 1
			end
		end
		return n
	end
	if count(stat.got) > 0 then
		return nil
	end
	local miss = count(stat.missed)
	if miss >= B.high then
		return "high"
	elseif miss >= B.mid then
		return "mid"
	end
	return nil
end
-- 관리 창의 「매크로」 탭에 적는 것(지난 window초): 주운 수 · 떨어진 수
function Rune.baitCounts(stat, now: number): (number, number)
	if not stat then
		return 0, 0
	end
	local got, shown = 0, 0
	for _, t in stat.got do
		if now - t <= B.window then
			got += 1
		end
	end
	for _, t in stat.shown do
		if now - t <= B.window then
			shown += 1
		end
	end
	return got, shown
end

return Rune
