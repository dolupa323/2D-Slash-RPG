-- 산타 레이드(2026-12-02 사용자 "크리스마스 만들던거 마저만들자" — 12-01에 드린 안 ①: 마을에 산타가 정해진 시각에 내려오고, 맵의 모두가 함께 맞혀 쓰러뜨리면 선물).
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/santaRaid.luau · 화면 client/lune/santaView.luau · 시험 224가 같이 쓴다).
--  수 = 공방 design/winter.js의 WINTER.xmas.raid(winter.generated의 xmas.raid). 때 = 크리스마스(sim/xmas.luau Xmas.on) 동안 every초마다 off초에 시작해 len초.
--  때리는 것 = 마을 눈싸움의 눈덩이(sim/snowball.luau — 레벨 · 장비와 상관없이 한 번에 1). 체력 = 「맞혀야 하는 수」(처음 맞힌 사람마다 늘어난다).
--  산타 하나의 판 st = { id, key(장면), spot, ph("land" · "walk" · "down" · "flee" · "over"), t(그 단계에서 흐른 초), x, dir, hp, max, hits = { [사람] = 수 }, n(맞힌 사람 수), throwT, forced }
local WN = require(script.Parent.Parent.data["winter.generated"])
local SCENES = require(script.Parent.Parent.data["scenes.generated"])
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Santa = {}
local D = WN.xmas.raid
Santa.DATA = D
Santa.WORDS = D.words

-- ---------- 때 ----------
-- 그때의 판 번호와 그 판에서 흐른 초(판 동안이 아니면 nil) — 모든 서버 · 모든 맵이 같은 번호
function Santa.slot(at: number): (number?, number?)
	local u = at - D.off
	local age = u % D.every
	if age < D.len then
		return math.floor(u / D.every), age
	end
	return nil, nil
end
-- 다음 판이 시작하는 때(초 — 화면의 「다음 산타」)
function Santa.nextAt(at: number): number
	local u = at - D.off
	return D.off + (math.floor(u / D.every) + 1) * D.every
end

-- ---------- 곳 ----------
-- 그 장면(파티마다의 방 town#3도 그 장면으로)에서 산타가 내려오는 자리 — 없으면 nil
function Santa.spot(sceneKey: any)
	if typeof(sceneKey) ~= "string" then
		return nil
	end
	local base = SCENES.base(sceneKey) or sceneKey
	return D.spots[base]
end
-- 그 장면의 이름(알림의 {place})
function Santa.place(sceneKey: string): string
	local base = SCENES.base(sceneKey) or sceneKey
	local sc = SCENES.scenes[base]
	return (sc and sc.name) or base
end

-- ---------- 한 판 ----------
function Santa.new(id: any, key: string, spot, forced: boolean?)
	return {
		id = id,
		key = key,
		spot = spot,
		ph = "land",
		t = 0,
		x = spot.x,
		dir = 1,
		hp = D.hp.base,
		max = D.hp.base,
		hits = {},
		n = 0,
		throwT = D.throwEvery,
		forced = forced == true,
	}
end

-- 맞을 수 있는가(내려와 걷는 동안 — 내려오는 중 · 쓰러진 뒤 · 날아가는 중은 아니다)
function Santa.open(st): boolean
	return st ~= nil and st.ph == "walk"
end

-- dt초 흐른다 → 이번에 일어난 일들 { "walk"(내려앉았다) · "throw"(던질 때) · "over"(끝났다) }
--  left = 그 판의 남은 초(len까지 — 다 되면 날아간다: nil이면 세지 않는다 · 관리자가 부른 산타는 forced라 판의 때와 상관없이 len초)
function Santa.step(st, dt: number, left: number?): { string }
	local ev = {}
	st.t += dt
	if st.ph == "land" then
		if st.t >= D.land then
			st.ph, st.t = "walk", 0
			table.insert(ev, "walk")
		end
	elseif st.ph == "walk" then
		if left ~= nil and left <= 0 then
			st.ph, st.t = "flee", 0
			table.insert(ev, "flee")
			return ev
		end
		local sp = st.spot
		st.x += st.dir * D.speed * dt
		-- 끝에서 돌아선다(넘친 만큼 되돌아온다 — 화면의 Santa.walkAt과 같은 자리)
		if st.x >= sp.to then
			st.x, st.dir = math.max(sp.from, sp.to - (st.x - sp.to)), -1
		elseif st.x <= sp.from then
			st.x, st.dir = math.min(sp.to, sp.from + (sp.from - st.x)), 1
		end
		st.throwT -= dt
		if st.throwT <= 0 then
			st.throwT += D.throwEvery
			table.insert(ev, "throw")
		end
	elseif st.ph == "down" then
		if st.t >= D.down then
			st.ph, st.t = "over", 0
			table.insert(ev, "over")
		end
	elseif st.ph == "flee" then
		if st.t >= D.flee then
			st.ph, st.t = "over", 0
			table.insert(ev, "over")
		end
	end
	return ev
end

-- 맞는 자리(눈덩이의 표적 — sim/snowball.luau Snow.hit의 targets 한 줄 · w / h = 산타의 몸이 커서 넓게)
function Santa.target(st)
	return { id = "santa", x = st.x, y = st.spot.y, w = D.hitW, h = D.hitH }
end
-- 산타의 손(던지는 눈덩이가 나가는 자리)
function Santa.hand(st): (number, number)
	return st.x + st.dir * D.hand[1], st.spot.y + D.hand[2]
end

-- 사람 uid의 눈덩이가 맞았다 → 쓰러졌는가(이번 한 방으로)
--  처음 맞힌 사람이면 맞혀야 하는 수가 hp.per만큼 는다(hp.max까지 — 사람이 많아도 한 사람이 맞힐 수가 비슷하게)
--  n = 이번에 닳는 수(없으면 1 — 눈덩이는 D.snow · 스킬은 1: 2026-12-21 S829)
function Santa.hit(st, uid: any, n: number?): boolean
	if not Santa.open(st) then
		return false
	end
	local by = math.max(1, math.floor(n or 1))
	if not st.hits[uid] then
		st.hits[uid] = 0
		st.n += 1
		if st.n > 1 then
			local add = math.max(0, math.min(D.hp.per, D.hp.max - st.max))
			st.max += add
			st.hp += add
		end
	end
	st.hits[uid] += by
	st.hp -= by
	if st.hp <= 0 then
		st.hp = 0
		st.ph, st.t = "down", 0
		return true
	end
	return false
end

-- ---------- 스킬로 때리기(2026-12-21 S829 — 사용자 「진짜 보스 레이드처럼 … 일반파티로 잡는 보스레이드처럼」 · 「간단하고 쉬운 장난식 레이드」) ----------
-- 스킬의 범위(가로 x0 ~ x1 · 세로 y0 ~ y1 — 화면의 아래가 +)가 산타의 몸(발 st.spot.y에서 위로 hitH · 가로 ±hitW)에 닿는가
function Santa.touches(st, x0: number, x1: number, y0: number, y1: number): boolean
	if not Santa.open(st) then
		return false
	end
	local foot = st.spot.y
	return x1 >= st.x - D.hitW and x0 <= st.x + D.hitW and y1 >= foot - D.hitH and y0 <= foot
end
-- 사람 uid의 스킬 타를 지금(at초) 셀 수 있는가 — 한 사람은 skill.every초에 한 번까지(여러 줄 스킬이 한꺼번에 깎지 않게 · 레벨 · 장비와 상관없이 한 번에 1). 세면 그때를 적는다
function Santa.skillOk(st, uid: any, at: number): boolean
	st.last = st.last or {}
	local was = st.last[uid]
	if was ~= nil and at - was < D.skill.every and at >= was then
		return false
	end
	st.last[uid] = at
	return true
end

-- 화면에 보낼 판(지금의 것 — 화면은 다음 알림까지 걷는 것을 스스로 잇는다)
function Santa.snap(st)
	return { id = tostring(st.id), ph = st.ph, t = st.t, x = st.x, dir = st.dir, y = st.spot.y, from = st.spot.from, to = st.spot.to, hp = st.hp, max = st.max }
end
-- 화면: 받은 판에서 dt초 뒤의 자리(걷는 동안만 움직인다 — 끝에서 돌아선다)
function Santa.walkAt(x: number, dir: number, from: number, to: number, dt: number): (number, number)
	if dt <= 0 then
		return x, dir
	end
	local span = to - from
	if span <= 0 then
		return x, dir
	end
	-- 가는 길을 펼친 셈(앞으로 갔다 돌아오는 한 바퀴 = span x 2)
	local u = (if dir > 0 then x - from else (to - x) + span) + D.speed * dt
	u %= span * 2
	if u <= span then
		return from + u, 1
	end
	return to - (u - span), -1
end

-- ---------- 보상 ----------
-- 계정의 기록(겨울 기록 t = acct.wn 안의 sr = { d = 한국 시간의 날 번호, n = 그날 받은 수, k = 쓰러뜨린 수(크리스마스 동안 · 선물을 받은 판), sl = 썰매를 받았나 })
function Santa.rec(t)
	local r = if typeof(t.sr) == "table" then t.sr else {}
	r.d = if typeof(r.d) == "number" then r.d else -1
	r.n = if typeof(r.n) == "number" then r.n else 0
	r.k = if typeof(r.k) == "number" then r.k else 0
	r.sl = r.sl == true
	t.sr = r
	return r
end
function Santa.pack(r)
	if typeof(r) ~= "table" then
		return nil
	end
	return { d = r.d, n = r.n, k = r.k, sl = r.sl == true }
end
function Santa.unpack(v: any)
	local r = { d = -1, n = 0, k = 0, sl = false }
	if typeof(v) == "table" then
		local function whole(x, lo, hi)
			return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
		end
		r.d = if whole(v.d, -1, 1e7) then v.d else -1
		r.n = if whole(v.n, 0, 1000) then v.n else 0
		r.k = if whole(v.k, 0, 1e6) then v.k else 0
		r.sl = v.sl == true
	end
	return r
end
-- 한국 시간의 날 번호
function Santa.day(at: number): number
	return Days.dayOf(at, WN.xmas.tz)
end
-- 그 판의 선물을 받을 수 있는가 — 받을 수 있으면 하루의 수를 하나 센다(가방이 차서 못 주면 Santa.undo) → (true) / (false, "few" · "capped")
function Santa.take(t, hits: number, at: number): (boolean, string?)
	if hits < D.minHits then
		return false, "few"
	end
	local r = Santa.rec(t)
	local d = Santa.day(at)
	if r.d ~= d then
		r.d, r.n = d, 0
	end
	if r.n >= D.daily then
		return false, "capped"
	end
	r.n += 1
	r.k += 1
	return true, nil
end
function Santa.undo(t)
	local r = Santa.rec(t)
	r.n = math.max(0, r.n - 1)
	r.k = math.max(0, r.k - 1)
end
-- 이번에 썰매를 받을 차례인가(쓰러뜨린 수가 sleighAt에 닿았고 아직 받지 않았다) — 받으면 적는다
function Santa.sleighNow(t): boolean
	local r = Santa.rec(t)
	if r.sl or r.k < D.sleighAt then
		return false
	end
	r.sl = true
	return true
end
-- 굴림 하나(rng = Random) → 보상 { k, id, n }
function Santa.roll(rng): any
	local sum = 0
	for _, e in D.roll do
		sum += e.w
	end
	local v = rng:NextNumber() * sum
	for _, e in D.roll do
		v -= e.w
		if v < 0 then
			return e.give
		end
	end
	return D.roll[#D.roll].give
end
-- 한 판의 보상 목록(눈꽃 coin + 굴림 하나)
function Santa.gifts(rng): { any }
	return { { k = "coin", n = D.coin }, Santa.roll(rng) }
end

return Santa
