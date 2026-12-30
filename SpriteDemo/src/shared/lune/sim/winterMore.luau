-- 겨울 이벤트 「눈꽃 달밤」의 「겨울 내내」(공방 js/lune/design/winter.js의 WINTER.event.more — 2026-12-01).
--  사용자: "겨울이벤트가 기간이 엄청긴데 그거에 비해 불륨이 좀 작은느낌이야 좀 더 겨울내내 플레이에대한 이벤트설계를 고민해보자" → "가~바 전부 만들어"
--  여섯: ㉮ 주간 테마(주마다 미션 셋 · 덤 · 도장) ㉯ 모두 함께 눈사람(모든 서버의 눈 치우기의 합 — 단계마다 모두에게 선물) ㉰ 겨울 등급(점수의 문턱마다 보상)
--        ㉱ 눈꽃 달력(접속한 날마다 한 칸) ㉲ 이번 주의 눈꽃 사냥터(그 주의 지역에서 눈꽃 덤) ㉳ 마무리(끝 주 눈꽃 2배 · 끝난 뒤 며칠 상점만)
--  계정의 표 acct.wn.mo = {
--    wk = 주 · c = 그 주의 미션 수 { kill · daily · dungeon · rift · boss · snow · day } · st = 도장을 받은 주 { [n째 주] = true } · sg = 받은 도장 보상 { [개수] = true },
--    zk = 눈꽃 사냥터에서 그 주에 잡은 수(per마리마다 0으로) · zg = 그 주에 사냥터에서 받은 눈꽃 · sm = 받은 눈사람 단계 { [단계] = true } · rk = 받은 등급 { [id] = true },
--    cal = 달력의 칸(접속한 날) · cg = 받은 칸 · day = 마지막으로 센 날
--  }
--  차수(2026-12-01 밤 사용자 "1차 패스, 2차패스 나눠서 … 겨울등급도 마찬가지,출석체크도 마찬가지"): 1차 = 1 ~ phaseWeeks주차 · 2차 = 그 뒤. 차수마다 따로인 것 =
--    모은 도장의 보상(sg의 이름표 = 차수 x 100 + 개수) · 겨울 등급(rk — 등급의 id가 차수마다 다르다) · 눈꽃 달력(cal · cg = { [차수] = 수 }).
--    지난 차수에서 닿은 것은 이벤트가 끝날 때까지 받는다(claim의 a = { p = 차수, v = 값 } — 없으면 지금 차수). 주간 도장은 그 주 안에만.
--  sim/winter.luau가 부른다(이 파일은 winter.luau를 부르지 않는다 — 기간 · 주의 셈은 More.setup으로 받는다). 보상은 표로 돌려주고 winter.luau의 Winter.give가 준다.
local D = require(script.Parent.Parent.data["winter.generated"]).event
local M = D.more

local More = {}
More.DATA = M
More.WORDS = M.words
More.total = 0 -- 모두 함께 눈사람: 모든 서버의 눈 치우기의 합(서버 modules/snowTogether.luau가 채운다 — 화면은 서버가 보낸 것을 쓴다)
More.total2 = 0 -- 모두 함께 달집(둘째 축제 — 2026-12-23 S846): 모든 서버의 민속놀이 판의 합

local FROM, END = 0, 0
local weekOf: (number) -> number = function(_n)
	return 0
end
local dayOf: (number) -> number = function(_n)
	return 0
end
function More.setup(from: number, to: number, wk, day)
	FROM, END, weekOf, dayOf = from, to, wk, day
end

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end
-- 이벤트의 몇째 주인가(1부터 — 이벤트 동안이 아니면 nil)
function More.weekNo(now: number): number?
	if now < FROM or now >= END then
		return nil
	end
	return math.clamp(weekOf(now) - weekOf(FROM) + 1, 1, #M.themes)
end
function More.theme(now: number)
	local n = More.weekNo(now)
	return if n then M.themes[n] else nil, n
end
-- 그 주의 덤(없으면 빈 표) · 눈꽃의 배수(끝 주 2배 — 그 밖에는 1)
function More.bonus(now: number)
	local th = More.theme(now)
	return if th then th.bonus else {}
end
function More.snowMul(now: number): number
	return More.bonus(now).snow or 1
end
-- 이벤트가 끝난 뒤 눈꽃 상점만 여는 때인가
function More.shopOpen(now: number): boolean
	return now >= END and now < END + M.finale.shopDays * 86400
end
function More.shopEnd(): number
	return END + M.finale.shopDays * 86400
end

local KINDS = { "kill", "daily", "dungeon", "rift", "boss", "snow", "day", "folk", "yut" } -- (folk · yut = 「설날 대축제」의 민속놀이 · 윷놀이 — 2026-12-23 S846)
More.KINDS = KINDS
-- 차수의 자료(옛 자료 — 차수가 없던 꼴 — 도 한 차수로 읽는다)
--  (2026-12-23 S846: 둘째 축제가 여섯 주가 되어 주마다 몇째 축제인지를 표(phaseOf)로 적는다 — 그 전: 네 주씩 자름 phaseWeeks)
local PW = M.phaseWeeks or #M.themes
local PHASE_OF = M.phaseOf
local PHASES = if PHASE_OF then PHASE_OF[#PHASE_OF] else math.max(1, math.ceil(#M.themes / PW))
local STAMPS = if M.stamps[1] and M.stamps[1].at ~= nil then { M.stamps } else M.stamps
local TIERS = if M.rank.tiers[1] and M.rank.tiers[1].id ~= nil then { M.rank.tiers } else M.rank.tiers
local CALBIG = if M.cal.big[1] == nil then { M.cal.big } else M.cal.big
More.PHASES = PHASES
function More.phaseOfWeek(n: number): number
	if PHASE_OF then
		return PHASE_OF[math.clamp(n, 1, #PHASE_OF)]
	end
	return math.clamp(math.ceil(n / PW), 1, PHASES)
end
-- 그 축제의 주의 수(도장 「n / max」의 max)
function More.weeksOf(p: number): number
	local n = 0
	for wk = 1, #M.themes do
		if More.phaseOfWeek(wk) == p then
			n += 1
		end
	end
	return n
end
-- 그 축제의 달력의 칸 수
function More.calN(p: number?): number
	return (M.cal.ns and M.cal.ns[p or 1]) or M.cal.n
end
-- 그 축제의 「모두 함께」(1 = 눈사람 · 2 = 달집) · 지금까지의 합
function More.together(p: number?)
	return if (p or 1) >= 2 and M.daljip then M.daljip else M.snowman
end
function More.totalOf(p: number?): number
	return if (p or 1) >= 2 and M.daljip then More.total2 else More.total
end
-- 받은 단계의 이름표(눈사람 = 1 ~ 5 그대로 · 달집 = 101 ~ 105)
local function smKey(p: number, i: number): number
	return if p >= 2 then p * 100 - 100 + i else i
end
More.smKey = smKey
function More.stampsOf(p: number)
	return STAMPS[math.min(p, #STAMPS)]
end
function More.tiersOf(p: number)
	return TIERS[math.min(p, #TIERS)]
end
function More.new()
	local cal, cg = {}, {}
	for i = 1, PHASES do
		cal[i], cg[i] = 0, 0
	end
	return { wk = -1, c = {}, st = {}, sg = {}, zk = 0, zg = 0, sm = {}, rk = {}, cal = cal, cg = cg, day = -1, sd = -1, sn = 0 } -- sd · sn = 눈싸움 한 판의 보상을 받은 날 · 그날의 수
end
local function keys(set): { any }
	local out = {}
	for k in set do
		table.insert(out, k)
	end
	table.sort(out, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return out
end
function More.pack(t)
	local c = {}
	for _, k in KINDS do
		if (t.c[k] or 0) > 0 then
			c[k] = t.c[k]
		end
	end
	return { wk = t.wk, c = c, st = keys(t.st), sg = keys(t.sg), zk = t.zk, zg = t.zg, sm = keys(t.sm), rk = keys(t.rk), cal = table.clone(t.cal), cg = table.clone(t.cg), day = t.day, sd = t.sd, sn = t.sn }
end
local RANK, RANK_PHASE = {}, {}
for p, list in TIERS do
	for _, r in list do
		RANK[r.id], RANK_PHASE[r.id] = r, p
	end
end
-- 모은 도장 보상의 이름표(차수 x 100 + 개수) → 그 보상
local STAMP_GIFT = {}
for p, list in STAMPS do
	for _, g in list do
		STAMP_GIFT[p * 100 + g.at] = g
	end
end
function More.unpack(v: any)
	local t = More.new()
	if typeof(v) ~= "table" then
		return t
	end
	t.wk = if whole(v.wk, -1, 1e7) then v.wk else -1
	if typeof(v.c) == "table" then
		for _, k in KINDS do
			if whole(v.c[k], 1, 1e7) then
				t.c[k] = v.c[k]
			end
		end
	end
	local function set(list, ok)
		local out = {}
		if typeof(list) == "table" then
			for _, k in list do
				if ok(k) then
					out[k] = true
				end
			end
		end
		return out
	end
	t.st = set(v.st, function(k)
		return whole(k, 1, #M.themes)
	end)
	t.sg = set(v.sg, function(k)
		return STAMP_GIFT[k] ~= nil
	end)
	t.sm = set(v.sm, function(k)
		return whole(k, 1, #M.snowman.goals) or (M.daljip ~= nil and whole(k, 101, 100 + #M.daljip.goals))
	end)
	t.rk = set(v.rk, function(k)
		return typeof(k) == "string" and RANK[k] ~= nil
	end)
	t.zk = if whole(v.zk, 0, 1e6) then v.zk else 0
	t.zg = if whole(v.zg, 0, 1e6) then v.zg else 0
	for i = 1, PHASES do -- (차수마다 — 차수가 없던 때의 저장(수 하나)은 1차의 것으로 읽는다)
		local c0 = if typeof(v.cal) == "table" then v.cal[i] elseif i == 1 then v.cal else nil
		local g0 = if typeof(v.cg) == "table" then v.cg[i] elseif i == 1 then v.cg else nil
		t.cal[i] = if whole(c0, 0, More.calN(i)) then c0 else 0
		t.cg[i] = if whole(g0, 0, t.cal[i]) then g0 else 0
	end
	t.day = if whole(v.day, -1, 1e7) then v.day else -1
	t.sd = if whole(v.sd, -1, 1e7) then v.sd else -1
	t.sn = if whole(v.sn, 0, 1000) then v.sn else 0
	return t
end

-- 주가 바뀌었으면 그 주의 수들을 새로
local function roll(t, now: number)
	local wk = weekOf(now)
	if t.wk ~= wk then
		t.wk, t.c, t.zk, t.zg = wk, {}, 0, 0
	end
end
More.roll = roll
local function count(set): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end
-- 지금의 차수(이벤트 동안이 아니면 nil)
function More.phaseNo(now: number): number?
	local n = More.weekNo(now)
	return if n then More.phaseOfWeek(n) else nil
end
-- 모은 도장의 수(p = 그 차수의 것만 — 없으면 모두)
function More.stampCount(t, p: number?): number
	if not p then
		return count(t.st)
	end
	local n = 0
	for wk in t.st do
		if More.phaseOfWeek(wk) == p then
			n += 1
		end
	end
	return n
end
-- 그 주의 미션을 다 했는가
local function themeDone(t, th): boolean
	for _, m in th.missions do
		if (t.c[m.what] or 0) < m.n then
			return false
		end
	end
	return true
end
function More.stampReady(t, now: number): boolean
	local th, n = More.theme(now)
	if not th or not n then
		return false
	end
	roll(t, now)
	return not t.st[n] and themeDone(t, th)
end
-- 미션의 수를 더한다 → 이번에 그 주의 미션 셋이 다 찼는가(알림)
function More.count(t, what: string, n: number, now: number): boolean
	local th = More.theme(now)
	if not t or not th then
		return false
	end
	roll(t, now)
	local was = themeDone(t, th)
	t.c[what] = math.min(1e7, (t.c[what] or 0) + n)
	return not was and themeDone(t, th)
end
-- 접속해 있는 날이 바뀌었다(이벤트 동안 · 10초마다 서버가 부른다): 달력 한 칸 · 그 주의 「접속한 날」 → 바뀌었는가
function More.dayTick(t, now: number): boolean
	if not t or not More.weekNo(now) then
		return false
	end
	roll(t, now)
	local d = dayOf(now)
	if t.day == d then
		return false
	end
	t.day = d
	t.c.day = (t.c.day or 0) + 1
	local p = More.phaseNo(now) or 1
	t.cal[p] = math.min(More.calN(p), t.cal[p] + 1) -- 그 차수의 달력
	return true
end
-- 이번 주의 눈꽃 사냥터: 그 지역에서 내 레벨의 몬스터를 하나 잡았다 → 지금 줄 눈꽃(없으면 0)
function More.zoneIn(region: any, now: number): boolean
	local n = More.weekNo(now)
	if not n then
		return false
	end
	local list = M.zone.weeks[n] or {}
	return #list == 0 or table.find(list, region) ~= nil
end
function More.zoneKill(t, region: any, now: number): number
	if not t or not More.zoneIn(region, now) then
		return 0
	end
	roll(t, now)
	local Z = M.zone
	if t.zg >= Z.cap then
		return 0
	end
	t.zk += 1
	if t.zk < Z.per then
		return 0
	end
	t.zk = 0
	local c = math.min(Z.coin * (if More.zoneCoin2(now) then More.yeopMul(now) else More.snowMul(now)), Z.cap - t.zg)
	t.zg += c
	return c
end
-- 이번 주의 사냥터가 주는 재화가 엽전인가(「설날 대축제」 — 2026-12-23 S846)
function More.zoneCoin2(now: number): boolean
	local n = More.weekNo(now)
	return n ~= nil and M.zone.coin2From ~= nil and n >= M.zone.coin2From
end
-- 이번 주의 엽전의 배수(설날 주간 2배 — 민속놀이 · 엽전 사냥터)
function More.yeopMul(now: number): number
	return More.bonus(now).yeop or 1
end
-- 눈싸움 한 판의 보상을 받을 수 있나(하루 cap번 — 받을 수 있으면 센다)
function More.matchTake(t, now: number, cap: number): boolean
	local d = dayOf(now)
	if t.sd ~= d then
		t.sd, t.sn = d, 0
	end
	if t.sn >= cap then
		return false
	end
	t.sn += 1
	return true
end
local MISSION_PHASE = {} -- 여정의 미션 → 그 축제(1 = 눈꽃 여정 · 2 = 설날 여정)
for _, ch in (D.journey and D.journey.chapters) or {} do
	for _, m in ch.missions do
		MISSION_PHASE[m.id] = ch.phase or 1
	end
end
-- 겨울 등급의 점수(차수마다): 그 차수의 패스 점수 + 그 차수의 주간 도장 · 받은 여정 미션(wn = 계정의 겨울 표 — wn.p = 장마다의 패스 기록: sim/winter.luau)
function More.points(wn, p: number?): number
	p = p or 1
	local jr = 0
	for id in (wn.jr and wn.jr.got) or {} do -- (그 축제의 여정에서 받은 미션만 — 2026-12-30 S916: 전에는 눈꽃 여정에서 받은 것까지 세어 둘째 축제의 등급이 중간부터 시작했다)
		if (MISSION_PHASE[id] or 1) == p then
			jr += 1
		end
	end
	local rec = (wn.p and wn.p[p]) or (if p == 1 then wn.pass else nil)
	return ((rec and rec.pts) or 0) + M.rank.stamp * More.stampCount(wn.mo, p) + M.rank.journey * jr
end
-- 그 점수의 등급(그 차수의 것 — 없으면 nil)
function More.rankOf(pts: number, p: number?)
	local best = nil
	for _, r in More.tiersOf(p or 1) do
		if pts >= r.at then
			best = r
		end
	end
	return best
end
-- 모두 함께 눈사람의 단계(0부터)
function More.snowStage(total: number, p: number?): number
	local n = 0
	for i, g in More.together(p).goals do
		if total >= g then
			n = i
		end
	end
	return n
end
-- 달력의 그 칸의 보상(p = 차수)
function More.calGift(k: number, p: number?)
	local big = CALBIG[math.min(p or 1, #CALBIG)]
	return big[k] or big[tostring(k)] or (if (p or 1) >= 2 and M.cal.each2 then M.cal.each2 else M.cal.each) -- (자료의 열쇠는 글 "7" · "14" — 2026-12-01 밤 최종 점검: 수로만 찾아 7 · 14일째에도 늘 달돈 30이었다)
end
local function merge(into, list)
	for _, r in list do
		local same = nil
		for _, e in into do
			if e.k == r.k and e.id == r.id and r.n ~= nil then
				same = e
			end
		end
		if same then
			same.n += r.n
		else
			table.insert(into, table.clone(r))
		end
	end
end
-- 받기: action = "stamp"(이번 주의 도장) · "stamps"(a = 도장의 수) · "snowman"(a = 단계) · "rank"(a = 등급의 id) · "cal"(받지 않은 달력 칸 모두)
--  → 줄 것들 · 주고 난 뒤에 부를 것(적는다) / (nil, nil, 까닭 "off" · "not" · "got")
function More.claim(t, wn, action: string, a: any, now: number, total: number?)
	local on = More.weekNo(now) ~= nil
	if not on then
		return nil, nil, "off"
	end
	roll(t, now)
	-- 차수: a = { p = 차수, v = 값 }이면 그 차수의 것(지난 차수에서 닿은 것 — 지금 차수까지만) · 아니면 지금 차수
	local cur = More.phaseNo(now) or 1
	local p = cur
	if typeof(a) == "table" then
		p, a = a.p, a.v
		if not whole(p, 1, cur) then
			return nil, nil, "not"
		end
	end
	if action == "stamp" then
		local _, n = More.theme(now)
		if not n or t.st[n] then
			return nil, nil, "got"
		elseif not More.stampReady(t, now) then
			return nil, nil, "not"
		end
		return table.clone(if cur >= 2 and M.stamp2 then M.stamp2 else M.stamp), function()
			t.st[n] = true
		end, nil
	elseif action == "stamps" then
		for _, g in More.stampsOf(p) do
			if g.at == a then
				local key = p * 100 + g.at
				if t.sg[key] then
					return nil, nil, "got"
				elseif More.stampCount(t, p) < g.at then
					return nil, nil, "not"
				end
				return table.clone(g.give), function()
					t.sg[key] = true
				end, nil
			end
		end
		return nil, nil, "not"
	elseif action == "snowman" then
		-- (축제마다의 「모두 함께」 — 1 = 눈사람 · 2 = 달집: 지난 축제에서 닿은 단계도 이벤트가 끝날 때까지 받는다)
		local T = More.together(p)
		if not whole(a, 1, #T.goals) then
			return nil, nil, "not"
		elseif t.sm[smKey(p, a)] then
			return nil, nil, "got"
		elseif More.totalOf(p) < T.goals[a] then
			return nil, nil, "not"
		end
		return table.clone(T.gifts[a]), function()
			t.sm[smKey(p, a)] = true
		end, nil
	elseif action == "rank" then
		local r = if typeof(a) == "string" then RANK[a] else nil
		if not r or RANK_PHASE[r.id] > cur then
			return nil, nil, "not"
		elseif t.rk[r.id] then
			return nil, nil, "got"
		elseif More.points(wn, RANK_PHASE[r.id]) < r.at then
			return nil, nil, "not"
		end
		return table.clone(r.give), function()
			t.rk[r.id] = true
		end, nil
	elseif action == "cal" then
		if t.cg[p] >= t.cal[p] then
			return nil, nil, "not"
		end
		local list = {}
		for k = t.cg[p] + 1, t.cal[p] do
			merge(list, More.calGift(k, p))
		end
		local upTo = t.cal[p]
		return list, function()
			t.cg[p] = upTo
		end, nil
	end
	return nil, nil, "not"
end
-- 받을 수 있는 것의 수(메뉴 · 탭의 노란 점)
function More.ready(t, wn, now: number): number
	if not t or not More.weekNo(now) then
		return 0
	end
	local n = if More.stampReady(t, now) then 1 else 0
	for p = 1, More.phaseNo(now) or 1 do -- 지금 차수 + 지난 차수의 아직 받지 않은 것
		n += More.phaseReady(t, wn, p)
	end
	return n
end
-- 그 차수에서 받을 수 있는 것의 수(모은 도장의 보상 · 등급 · 달력)
function More.phaseReady(t, wn, p: number): number
	local n = 0
	local total = More.totalOf(p)
	for i, g in More.together(p).goals do -- 모두 함께 눈사람 · 달집
		if total >= g and not t.sm[smKey(p, i)] then
			n += 1
		end
	end
	local have = More.stampCount(t, p)
	for _, g in More.stampsOf(p) do
		if have >= g.at and not t.sg[p * 100 + g.at] then
			n += 1
		end
	end
	local pts = More.points(wn, p)
	for _, r in More.tiersOf(p) do
		if pts >= r.at and not t.rk[r.id] then
			n += 1
		end
	end
	if t.cal[p] > t.cg[p] then
		n += 1
	end
	return n
end
-- 화면에 보낼 것
function More.view(t, wn, now: number)
	local n = More.weekNo(now)
	if n then
		roll(t, now)
	end
	local c = {}
	for _, k in KINDS do
		c[k] = t.c[k] or 0
	end
	-- 차수마다의 것(phases[차수] = { stamps = 그 차수의 도장 수 · sg = 받은 도장 보상의 개수들 · rk = 받은 등급의 id들 · pts = 점수 · cal · cg = 달력의 칸 · 받은 칸 · ready })
	local cur = if n then More.phaseOfWeek(n) else PHASES
	local phases = {}
	for p = 1, PHASES do
		local sg, rk = {}, {}
		for _, g in More.stampsOf(p) do
			if t.sg[p * 100 + g.at] then
				table.insert(sg, g.at)
			end
		end
		for _, r in More.tiersOf(p) do
			if t.rk[r.id] then
				table.insert(rk, r.id)
			end
		end
		local sm = {} -- 받은 「모두 함께」의 단계(그 축제의 것 — 1부터)
		for i = 1, #More.together(p).goals do
			if t.sm[smKey(p, i)] then
				table.insert(sm, i)
			end
		end
		phases[p] = { sm = sm, total = More.totalOf(p), stamps = More.stampCount(t, p), sg = sg, rk = rk, pts = More.points(wn, p), cal = t.cal[p], cg = t.cg[p], ready = if p <= cur then More.phaseReady(t, wn, p) else 0 }
	end
	local now_ = phases[cur]
	return {
		n = n or 0, c = c, stamped = n ~= nil and t.st[n] == true, zg = t.zg, sm = now_.sm, total = now_.total,
		phase = cur, phases = phases, -- 지금의 차수 · 차수마다의 것(2026-12-01 밤)
		stamps = now_.stamps, sg = now_.sg, rk = now_.rk, pts = now_.pts, cal = now_.cal, cg = now_.cg, -- (지금 차수의 것 — 그 전의 이름 그대로)
		ready = More.ready(t, wn, now), shop = More.shopOpen(now), shopEnd = More.shopEnd(), stop = END,
	}
end

return More
