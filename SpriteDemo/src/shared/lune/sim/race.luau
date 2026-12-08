-- 루돌프 레이싱(2026-12-08 S680 사용자: "루돌프레이싱 개발들어가고 다른 래이싱게임들 참고해서만들면된다 크레이지아케이드 레이싱맵같은거").
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/raceGame.luau · 화면 client/lune/raceView.luau · 시험 252가 같이 쓴다).
--  수 · 자리 = 공방 design/winter.js의 WINTER.xmas.race(winter.generated의 xmas.race). 코스 = maps.js의 xm_race(옆에서 본 고리 — 언덕 → 구덩이 → 얼음 굴 → 계단).
--  크레이지아케이드 카트 맵의 규칙: Start를 먼저 밟고 1 · 2 · 3 · 4를 차례로 → 다시 Start = 한 바퀴. laps바퀴를 돌면 Start가 Final(밟으면 골인).
--   k = 지나간 체크포인트의 수(처음 Start = 1 · 한 바퀴마다 다섯) → 골인 = k가 laps x 5 + 1에 닿을 때.
--  한 판 st = { id, key(방), phase("load" · "count" · "run" · "end"), made, goAt, firstAt, places(골인한 수), racers = { [uid] = r }, list = { uid … }(들어온 차례),
--    boxes = { [번호] = 다시 나오는 때(0 = 있다) }, traps = { { id, x, y, owner, at, till } }, trapN, n(시작한 사람 수) }
--  달리는 사람 r = { uid, name, cls, k, x, y, item, boostTill, padTill, stunAt, stunTill, bellTill, fin(골인한 초), place, left(나갔다), bud, budAt, gx(출발 자리) }
local WN = require(script.Parent.Parent.data["winter.generated"])
local G = require(script.Parent.Parent.config.game)

local Race = {}
local D = WN.xmas.race
Race.DATA = D
Race.WORDS = D.words
local CPN = #D.cps
Race.CPN = CPN
local P = D.path
local HALF = G.BOX_W / 2

-- ---------- 길 ----------
-- 발밑 y가 어느 길인가("top" = 언덕 위 · "cave" = 얼음 굴 · nil = 그 사이 — 구덩이 · 계단에서 떨어지거나 오르는 중)
function Race.lane(y: number): string?
	if y >= D.lanes.top[1] and y <= D.lanes.top[2] then
		return "top"
	end
	if y >= D.lanes.cave[1] and y <= D.lanes.cave[2] then
		return "cave"
	end
	return nil
end

-- 체크포인트 cp를 지나갔나: (x0, y0) → (x1, y1)의 걸음이 cp.x를 cp.dir 쪽으로 넘었고 새 자리가 그 길 위
function Race.crossed(cp, x0: number, y0: number, x1: number, y1: number): boolean
	if Race.lane(y1) ~= cp.lane then
		return false
	end
	if cp.dir > 0 then
		return x0 < cp.x and x1 >= cp.x
	end
	return x0 > cp.x and x1 <= cp.x
end

-- 고리 한 바퀴에서 Start부터 얼마나 갔나(점): 언덕(Start → 구덩이) · 구덩이에서 떨어짐 · 굴(오른쪽 → 왼쪽) · 계단 오름 · 언덕(왼쪽 → Start)
local SA = P.holeX - P.start
local SB = P.holeBottom - P.holeTop
local SC = P.caveR - P.caveL
local SD = P.upBottom - P.upTop
local SE = P.start - P.topL
local LAP = SA + SB + SC + SD + SE
Race.LAP = LAP
function Race.along(x: number, y: number): number
	if y <= D.lanes.top[2] then
		if x >= P.start then
			return math.min(x, P.holeX) - P.start
		end
		return LAP - (P.start - math.max(x, P.topL)) -- Start 앞의 언덕(계단을 올라온 뒤 — 바퀴의 끝)
	end
	if x >= P.holeX - 16 and y < P.holeBottom - 4 then
		return SA + math.clamp(y - P.holeTop, 0, SB) -- 오른쪽 구덩이에서 떨어지는 중
	end
	if x <= P.stairX and y < P.upBottom - 4 then
		return SA + SB + SC + math.clamp(P.upBottom - y, 0, SD) -- 왼쪽 계단을 오르는 중
	end
	return SA + SB + math.clamp(P.caveR - x, 0, SC)
end
-- 체크포인트마다의 자리(얼마나 갔나 — Start = 0)
local CPS = {}
for i, cp in D.cps do
	local y = if cp.lane == "top" then P.upTop else P.upBottom
	CPS[i] = if i == 1 then 0 else Race.along(cp.x, y)
end
Race.CPS = CPS

-- 지금 도는 바퀴(1 ~ laps) · 다음 체크포인트(1 = Start · 2 ~ 5 = 1 ~ 4) · 다음이 Final인가
function Race.lapOf(k: number): number
	if k <= 0 then
		return 1
	end
	return math.min(D.laps, math.floor((k - 1) / CPN) + 1)
end
function Race.nextOf(k: number): number
	return (k % CPN) + 1
end
function Race.finalNext(k: number): boolean
	return k > 0 and Race.nextOf(k) == 1 and Race.lapOf(k) == D.laps and k >= D.laps * CPN
end
function Race.lastLap(k: number): boolean
	return k >= (D.laps - 1) * CPN + 1
end
Race.GOAL = D.laps * CPN + 1 -- 골인한 k

-- 등수를 가리는 수(클수록 앞): 골인한 사람 → 골인 차례 · 아직 Start 전 → x(음수) · 그 밖 → 다 돈 바퀴 x 한 바퀴 + 지금 바퀴에서 간 만큼(지나간 체크포인트와 다음 체크포인트 사이로 묶는다)
-- 체크포인트 k를 지난 뒤의 구간(그 체크포인트의 자리 ~ 다음 체크포인트의 자리)
local function segOf(k: number): (number, number)
	local last = (k - 1) % CPN + 1
	local nxt = last % CPN + 1
	return CPS[last], if nxt == 1 then LAP else CPS[nxt]
end
--  같은 구간 안에서는 가장 멀리 간 곳(r.hi — Race.step이 적는다)을 쓴다: 계단에서 뛰었다 내려앉을 때마다 등수가 깜빡이지 않게(시험 252 — 35점씩 오르내렸다)
function Race.progress(r): number
	if r.fin then
		return 1e9 - (r.place or 0)
	end
	if (r.k or 0) <= 0 then
		return (r.x or 0) - P.start
	end
	local lap = math.floor((r.k - 1) / CPN)
	local s0, s1 = segOf(r.k)
	local a = math.clamp(Race.along(r.x or 0, r.y or 0), s0, s1)
	if r.hk == r.k and r.hi and r.hi > a then
		a = r.hi
	end
	return lap * LAP + a
end
local function mark(r)
	if r.k > 0 and not r.fin then
		local s0, s1 = segOf(r.k)
		local a = math.clamp(Race.along(r.x, r.y), s0, s1)
		if r.hk ~= r.k then
			r.hk, r.hi = r.k, a
		else
			r.hi = math.max(r.hi or a, a)
		end
	end
end

-- ---------- 한 판 ----------
-- 출발 자리(들어온 차례 i — 1부터): 첫 사람이 Start에 가장 가깝다
function Race.grid(i: number): (number, number)
	return D.grid.x - (i - 1) * D.grid.step, D.grid.y
end
-- people = { { uid, name, cls } … } — 들어온 차례대로 출발 자리
function Race.new(id: any, key: string, people, now: number)
	local st = { id = id, key = key, phase = "load", made = now, goAt = nil, firstAt = nil, places = 0, racers = {}, list = {}, boxes = {}, traps = {}, trapN = 0, n = #people }
	for i, p in people do
		local gx, gy = Race.grid(i)
		st.racers[p.uid] = { uid = p.uid, name = p.name, cls = p.cls, k = 0, x = gx, y = gy, gx = gx, item = nil, boostTill = 0, padTill = 0, stunAt = 0, stunTill = 0, bellTill = 0, bud = 0, budAt = now }
		table.insert(st.list, p.uid)
	end
	for i = 1, #D.boxes do
		st.boxes[i] = 0
	end
	return st
end
-- 출발: count초 뒤에 달린다
function Race.count(st, now: number)
	st.phase = "count"
	st.goAt = now + D.count
end
-- 지금 달리는 중인가(출발 신호 뒤 · 끝나기 전)
function Race.running(st, now: number): boolean
	return (st.phase == "count" or st.phase == "run") and st.goAt ~= nil and now >= st.goAt
end

-- 달리고 있는 사람(나가지 않았고 골인하지 않았다)
local function active(st)
	local out = {}
	for _, uid in st.list do
		local r = st.racers[uid]
		if r and not r.left and not r.fin then
			table.insert(out, r)
		end
	end
	return out
end
Race.active = active

-- 등수의 차례(골인한 사람 → 골인 차례 · 그다음 얼마나 갔나 · 나간 사람은 맨 뒤)
function Race.standings(st)
	local list = {}
	for _, uid in st.list do
		table.insert(list, st.racers[uid])
	end
	table.sort(list, function(a, b)
		if (a.left == true) ~= (b.left == true) then
			return not a.left
		end
		local pa, pb = Race.progress(a), Race.progress(b)
		if pa ~= pb then
			return pa > pb
		end
		return a.uid < b.uid
	end)
	return list
end
-- 그 사람의 지금 등수(1부터)
function Race.rankOf(st, r): number
	for i, q in Race.standings(st) do
		if q == r then
			return i
		end
	end
	return #st.list
end

-- ---------- 한 걸음 ----------
-- 그 걸음(서버가 받은 자리 보고)을 받아도 되는가: 출발 전에는 출발 자리에서 8점 안 · 멈칫한 동안(맞은 뒤 0.35초부터)은 옆으로 6점 안 ·
--  옆으로 가는 몫 = 지금의 빠르기 x 1.3 (몫은 70점까지 모인다 — 보고 사이의 늦음을 받는다). 몸을 옮기는 기술 · 탄 채 대쉬는 레이스에서 쓰지 않는다
Race.BUD_CAP = 70
function Race.allow(st, r, x0: number, x1: number, now: number): boolean
	local dx = math.abs(x1 - x0)
	if not st.goAt or now < st.goAt then
		return math.abs(x1 - r.gx) <= 8
	end
	if now < r.stunTill and now - r.stunAt > 0.35 and dx > 6 then
		return false
	end
	local dt = math.clamp(now - (r.budAt or now), 0, 1)
	r.budAt = now
	r.bud = math.min(Race.BUD_CAP, (r.bud or 0) + dt * G.RUN * Race.speedMul(r, now) * 1.3)
	if dx > r.bud + 4 then
		return false
	end
	r.bud = math.max(0, r.bud - dx)
	return true
end

-- 빠르기(달리기 92의 배수): 레이스의 빠르기 x (당근 · 얼음길 가운데 큰 것)
function Race.speedMul(r, now: number): number
	local m = 1
	if (r.boostTill or 0) > now then
		m = math.max(m, D.items.carrot.mul)
	end
	if (r.padTill or 0) > now then
		m = math.max(m, D.pad.mul)
	end
	return D.speed * m
end

-- 걸음 하나를 셈한다(받은 뒤): 체크포인트 · 골인 · 상자 · 빙판 · 얼음길 → 일어난 일 { { k = "cp", n } · { k = "lap", n } · { k = "final" } · { k = "fin", place, time } ·
--  { k = "box", i, item } · { k = "trap", id, res("hit" · "blocked") } · { k = "pad" } }. 상자의 아이템은 roll(u)로 굴린다(u = 0 ~ 1)
function Race.step(st, r, x1: number, y1: number, now: number, u: number?)
	local ev = {}
	local x0, y0 = r.x, r.y
	r.x, r.y = x1, y1
	if r.fin or r.left or not Race.running(st, now) then
		return ev
	end
	-- 체크포인트(차례대로 — 다음 것만)
	local nxt = Race.nextOf(r.k)
	if Race.crossed(D.cps[nxt], x0, y0, x1, y1) then
		r.k += 1
		if r.k >= Race.GOAL then
			st.places += 1
			r.place = st.places
			r.fin = math.floor((now - st.goAt) * 100 + 0.5) / 100
			r.item = nil
			if r.place == 1 then
				st.firstAt = now
			end
			table.insert(ev, { k = "fin", place = r.place, time = r.fin })
			return ev
		end
		table.insert(ev, { k = "cp", n = nxt })
		if nxt == 1 then
			table.insert(ev, { k = "lap", n = Race.lapOf(r.k) })
			if Race.lapOf(r.k) == D.laps then
				table.insert(ev, { k = "final" })
			end
		end
	end
	-- 선물 상자(한 번에 하나만 든다)
	if r.item == nil then
		local i = Race.boxTouch(st, x0, y0, x1, y1, now)
		if i then
			st.boxes[i] = now + D.boxBack
			r.item = Race.roll(st, r, u or 0.5)
			table.insert(ev, { k = "box", i = i, item = r.item })
		end
	end
	-- 빙판
	for idx = #st.traps, 1, -1 do
		local tr = st.traps[idx]
		if tr.till <= now then
			table.remove(st.traps, idx)
		elseif not (tr.owner == r.uid and now - tr.at < D.items.ice.guard) and math.abs(x1 - tr.x) <= D.items.ice.w / 2 + HALF and math.abs(y1 - tr.y) <= 6 then
			table.remove(st.traps, idx)
			table.insert(ev, { k = "trap", id = tr.id, res = Race.hit(r, now, D.items.ice.slip) })
		end
	end
	-- 얼음길(발이 그 줄 위)
	for _, p in D.pads do
		if x1 >= p[1] and x1 <= p[2] and math.abs(y1 - p[3]) <= 1 then
			if r.padTill <= now then
				table.insert(ev, { k = "pad" })
			end
			r.padTill = now + D.pad.t
		end
	end
	mark(r)
	return ev
end

-- 걸음 (x0, y0) → (x1, y1)이 닿은, 지금 있는 선물 상자의 번호(몸 상자 10 x 17 · 상자 boxW x boxH — 걸음 사이를 6점마다 본다)
function Race.boxTouch(st, x0: number, y0: number, x1: number, y1: number, now: number): number?
	local n = math.max(1, math.ceil(math.max(math.abs(x1 - x0), math.abs(y1 - y0)) / 6))
	for i, b in D.boxes do
		if (st.boxes[i] or 0) <= now then
			for j = 0, n do
				local x = x0 + (x1 - x0) * j / n
				local y = y0 + (y1 - y0) * j / n
				if math.abs(x - b[1]) <= D.boxW / 2 + HALF and y > b[2] - D.boxH - 2 and y - G.BOX_H < b[2] + 2 then
					return i
				end
			end
		end
	end
	return nil
end

-- 상자의 아이템: 등수의 자리(1등 0 ~ 꼴찌 1)로 first와 last의 무게를 섞는다 · 달리는 사람이 혼자면 solo
function Race.weights(st, r)
	local act = active(st)
	local w = {}
	if #act <= 1 then
		for _, k in D.order do
			w[k] = D.odds.solo[k] or 0
		end
		return w
	end
	local rank, n = 1, #act
	local me = Race.progress(r)
	for _, q in act do
		if q ~= r and Race.progress(q) > me then
			rank += 1
		end
	end
	local f = (rank - 1) / (n - 1)
	for _, k in D.order do
		w[k] = (D.odds.first[k] or 0) * (1 - f) + (D.odds.last[k] or 0) * f
	end
	return w
end
function Race.roll(st, r, u: number): string
	local w = Race.weights(st, r)
	local sum = 0
	for _, k in D.order do
		sum += w[k]
	end
	local v = u * sum
	for _, k in D.order do
		v -= w[k]
		if v < 0 then
			return k
		end
	end
	for i = #D.order, 1, -1 do
		if w[D.order[i]] > 0 then
			return D.order[i]
		end
	end
	return D.order[1]
end

-- 맞았다(눈덩이 · 빙판): 방울 방패가 있으면 그것이 막고 사라진다 → "blocked" · 아니면 secs초 멈칫 → "hit"
function Race.hit(r, now: number, secs: number): string
	if (r.bellTill or 0) > now then
		r.bellTill = 0
		return "blocked"
	end
	r.stunAt = now
	r.stunTill = math.max(r.stunTill or 0, now + secs)
	r.boostTill = 0
	return "hit"
end

-- 눈덩이의 과녁: 앞(얼마나 갔나로 range 안)에서 가장 가까운, 달리고 있는 사람
function Race.ahead(st, r)
	local me = Race.progress(r)
	local best, bp = nil, math.huge
	for _, q in active(st) do
		if q ~= r then
			local p = Race.progress(q)
			if p > me and p - me <= D.items.snowball.range and p < bp then
				best, bp = q, p
			end
		end
	end
	return best
end

-- 든 아이템을 쓴다 → 일어난 일 { k = 아이템, … }: carrot = { till } · bell = { till } · ice = { trap } · snowball = { to = 맞은 사람(없으면 nil), res, fly = 날아가는 초 }
--  dir = 보는 쪽(빙판은 그 뒤에 깐다)
function Race.use(st, r, dir: number, now: number)
	local it = r.item
	if not it or r.fin or r.left or not Race.running(st, now) then
		return nil
	end
	r.item = nil
	local I = D.items
	if it == "carrot" then
		r.boostTill = now + I.carrot.t
		return { k = it, till = r.boostTill }
	elseif it == "bell" then
		r.bellTill = now + I.bell.t
		return { k = it, till = r.bellTill }
	elseif it == "ice" then
		st.trapN += 1
		local tr = { id = st.trapN, x = r.x - (if dir < 0 then -1 else 1) * I.ice.back, y = r.y, owner = r.uid, at = now, till = now + I.ice.life }
		table.insert(st.traps, tr)
		return { k = it, trap = tr }
	elseif it == "snowball" then
		local q = Race.ahead(st, r)
		if not q then
			return { k = it, to = nil }
		end
		local dist = math.sqrt((q.x - r.x) ^ 2 + (q.y - r.y) ^ 2)
		local fly = math.clamp(dist / I.snowball.fly, 0.15, 1.2)
		return { k = it, to = q, res = Race.hit(q, now + fly, I.snowball.stun), fly = fly } -- (멈칫은 눈덩이가 닿는 때부터 — 화면의 날아가는 눈덩이와 같이)
	end
	return nil
end

-- 나갔다(그만 · 맵을 옮김 · 접속을 끊음)
function Race.leave(st, uid)
	local r = st.racers[uid]
	if r then
		r.left = true
		r.item = nil
	end
end

-- 끝났는가: 달리는 사람이 없다 · 1등이 들어온 뒤 after초 · 출발에서 limit초
function Race.over(st, now: number): boolean
	if st.phase ~= "run" and st.phase ~= "count" then
		return st.phase == "end"
	end
	if not st.goAt or now < st.goAt then
		return #active(st) == 0 and #st.list > 0 and (function()
			for _, uid in st.list do
				if not st.racers[uid].left then
					return false
				end
			end
			return true
		end)()
	end
	if #active(st) == 0 then
		return true
	end
	if st.firstAt and now >= st.firstAt + D.after then
		return true
	end
	return now >= st.goAt + D.limit
end

-- 결과의 줄들(등수 차례): { uid, name, cls, place, time(골인한 초 · 못 들어오면 nil), fin, left }
function Race.results(st)
	local rows = {}
	for i, r in Race.standings(st) do
		table.insert(rows, { uid = r.uid, name = r.name, cls = r.cls, place = i, time = r.fin, fin = r.fin ~= nil, left = r.left == true })
	end
	return rows
end
-- 골인한 사람의 수
function Race.finishers(st): number
	local n = 0
	for _, uid in st.list do
		if st.racers[uid].fin then
			n += 1
		end
	end
	return n
end

-- 시간의 글(1:05.32)
function Race.clock(t: number?): string
	if not t then
		return "-"
	end
	local m = math.floor(t / 60)
	local s = t - m * 60
	return string.format("%d:%05.2f", m, s)
end

-- ---------- 기록 · 보상 ----------
-- 계정의 기록(겨울 기록 t = acct.wn 안의 rc = { d = 한국 시간의 날 번호, n = 그날 보상을 받은 판, f = 완주한 판, w = 셋 이상 들어온 판의 1등, b = 가장 빠른 기록(0.01초 — 0 = 없음) })
function Race.rec(t)
	local r = if typeof(t.rc) == "table" then t.rc else {}
	r.d = if typeof(r.d) == "number" then r.d else -1
	r.n = if typeof(r.n) == "number" then r.n else 0
	r.f = if typeof(r.f) == "number" then r.f else 0
	r.w = if typeof(r.w) == "number" then r.w else 0
	r.b = if typeof(r.b) == "number" then r.b else 0
	t.rc = r
	return r
end
function Race.pack(r)
	if typeof(r) ~= "table" then
		return nil
	end
	return { d = r.d, n = r.n, f = r.f, w = r.w, b = r.b }
end
function Race.unpack(v: any)
	local r = { d = -1, n = 0, f = 0, w = 0, b = 0 }
	if typeof(v) == "table" then
		local function whole(x, lo, hi)
			return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
		end
		r.d = if whole(v.d, -1, 1e7) then v.d else -1
		r.n = if whole(v.n, 0, 1000) then v.n else 0
		r.f = if whole(v.f, 0, 1e6) then v.f else 0
		r.w = if whole(v.w, 0, 1e6) then v.w else 0
		r.b = if whole(v.b, 0, 1e7) then v.b else 0
	end
	return r
end
-- 한국 시간의 날 번호
function Race.day(at: number): number
	return math.floor((at + WN.xmas.tz * 3600) / 86400)
end
-- [연, 월, 일]의 날 번호(한국 시간 — Race.day와 같은 셈)
function Race.dayAt(ymd): number
	local y, m, d = ymd[1], ymd[2], ymd[3]
	if m <= 2 then
		y -= 1
	end
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local doy = math.floor((153 * (m + (if m > 2 then -3 else 9)) + 2) / 5) + d - 1
	return era * 146097 + yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy - 719468
end
-- 레이스가 열렸나(2026-12-08 사용자 "그냥 바로열리는 추가이벤트개념으로" — 크리스마스 사흘이 아니라 D.from 0시 ~ D.to 끝 · 한국 시간)
--  at = 그 계정의 지금(관리자의 이벤트 미리 보기면 옮긴 시계 — 서버 world.luau가 준다)
function Race.on(at: number): boolean
	local day = Race.day(at)
	return day >= Race.dayAt(D.from) and day <= Race.dayAt(D.to)
end
-- 오늘 보상을 받은 판 수(날이 바뀌었으면 0)
function Race.today(t, at: number): number
	local rc = Race.rec(t)
	return if rc.d == Race.day(at) then rc.n else 0
end

-- 한 판의 보상: row = 결과의 한 줄 · fins = 골인한 사람 수 → (눈꽃, 새로 받을 칭호들, 까닭 "capped" | nil)
--  완주 · 1등의 수 · 가장 빠른 기록은 보상의 수와 상관없이 늘 센다(칭호). 눈꽃은 하루 daily판까지. 나간 사람은 아무것도 받지 않는다
--  등수의 덤 = 골인한 사람이 minRacers 이상인 판만(시작한 사람 수가 아니라 — 다른 계정을 데리고 들어가 바로 나가게 하고 1등의 덤을 받지 못하게: 제가 정한 것)
function Race.reward(t, row, fins: number, at: number): (number, { string }, string?)
	if row.left then
		return 0, {}, nil
	end
	local R = D.reward
	local rc = Race.rec(t)
	local titles = {}
	if row.fin then
		rc.f += 1
		local b = math.floor((row.time or 0) * 100 + 0.5)
		if b > 0 and (rc.b == 0 or b < rc.b) then
			rc.b = b
		end
		if row.place == 1 and fins >= D.titles.win.minFinish then
			rc.w += 1
		end
		if rc.f == D.titles.finish.n then
			table.insert(titles, D.titles.finish.id)
		end
		if row.place == 1 and fins >= D.titles.win.minFinish and rc.w == D.titles.win.n then
			table.insert(titles, D.titles.win.id)
		end
	end
	local d = Race.day(at)
	if rc.d ~= d then
		rc.d, rc.n = d, 0
	end
	if rc.n >= R.daily then
		return 0, titles, "capped"
	end
	rc.n += 1
	local coin = if row.fin then R.finish else R.dnf
	if row.fin and fins >= R.minRacers and R.rank[row.place] then
		coin += R.rank[row.place]
	end
	return coin, titles, nil
end
-- 눈꽃을 주지 못했다(가방이 찼다): 그날의 판 수만 되돌린다(완주 · 기록은 그대로)
function Race.undo(t)
	local rc = Race.rec(t)
	rc.n = math.max(0, rc.n - 1)
end

-- 서버의 오늘 기록(빠른 차례 board개): list = { { name, time, day } } · 새 기록을 넣고 오늘 것만 남긴다 → 들어갔으면 그 자리(1부터)
function Race.boardAdd(list, name: string, time: number, at: number): number?
	local d = Race.day(at)
	for i = #list, 1, -1 do
		if list[i].day ~= d then
			table.remove(list, i)
		end
	end
	table.insert(list, { name = name, time = time, day = d })
	table.sort(list, function(a, b)
		return a.time < b.time
	end)
	local at2 = nil
	for i, e in list do
		if e.name == name and e.time == time then
			at2 = i
			break
		end
	end
	while #list > D.board do
		table.remove(list)
	end
	if at2 and at2 > D.board then
		return nil
	end
	return at2
end

return Race
