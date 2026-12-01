-- 겨울 이벤트 「눈꽃 달밤」의 「겨울 내내」(공방 js/lune/design/winter.js의 WINTER.event.more — 2026-12-01).
--  사용자: "겨울이벤트가 기간이 엄청긴데 그거에 비해 불륨이 좀 작은느낌이야 좀 더 겨울내내 플레이에대한 이벤트설계를 고민해보자" → "가~바 전부 만들어"
--  여섯: ㉮ 주간 테마(주마다 미션 셋 · 덤 · 도장) ㉯ 모두 함께 눈사람(모든 서버의 눈 치우기의 합 — 단계마다 모두에게 선물) ㉰ 겨울 등급(점수의 문턱마다 보상)
--        ㉱ 눈꽃 달력(접속한 날마다 한 칸) ㉲ 이번 주의 눈꽃 사냥터(그 주의 지역에서 눈꽃 덤) ㉳ 마무리(끝 주 눈꽃 2배 · 끝난 뒤 며칠 상점만)
--  계정의 표 acct.wn.mo = {
--    wk = 주 · c = 그 주의 미션 수 { kill · daily · dungeon · rift · boss · snow · day } · st = 도장을 받은 주 { [n째 주] = true } · sg = 받은 도장 보상 { [개수] = true },
--    zk = 눈꽃 사냥터에서 그 주에 잡은 수(per마리마다 0으로) · zg = 그 주에 사냥터에서 받은 눈꽃 · sm = 받은 눈사람 단계 { [단계] = true } · rk = 받은 등급 { [id] = true },
--    cal = 달력의 칸(접속한 날) · cg = 받은 칸 · day = 마지막으로 센 날
--  }
--  sim/winter.luau가 부른다(이 파일은 winter.luau를 부르지 않는다 — 기간 · 주의 셈은 More.setup으로 받는다). 보상은 표로 돌려주고 winter.luau의 Winter.give가 준다.
local D = require(script.Parent.Parent.data["winter.generated"]).event
local M = D.more

local More = {}
More.DATA = M
More.WORDS = M.words
More.total = 0 -- 모두 함께 눈사람: 모든 서버의 눈 치우기의 합(서버 modules/snowTogether.luau가 채운다 — 화면은 서버가 보낸 것을 쓴다)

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

local KINDS = { "kill", "daily", "dungeon", "rift", "boss", "snow", "day" }
More.KINDS = KINDS
function More.new()
	return { wk = -1, c = {}, st = {}, sg = {}, zk = 0, zg = 0, sm = {}, rk = {}, cal = 0, cg = 0, day = -1, sd = -1, sn = 0 } -- sd · sn = 눈싸움 한 판의 보상을 받은 날 · 그날의 수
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
	return { wk = t.wk, c = c, st = keys(t.st), sg = keys(t.sg), zk = t.zk, zg = t.zg, sm = keys(t.sm), rk = keys(t.rk), cal = t.cal, cg = t.cg, day = t.day, sd = t.sd, sn = t.sn }
end
local RANK = {}
for _, r in M.rank.tiers do
	RANK[r.id] = r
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
		return whole(k, 1, #M.themes)
	end)
	t.sm = set(v.sm, function(k)
		return whole(k, 1, #M.snowman.goals)
	end)
	t.rk = set(v.rk, function(k)
		return typeof(k) == "string" and RANK[k] ~= nil
	end)
	t.zk = if whole(v.zk, 0, 1e6) then v.zk else 0
	t.zg = if whole(v.zg, 0, 1e6) then v.zg else 0
	t.cal = if whole(v.cal, 0, M.cal.n) then v.cal else 0
	t.cg = if whole(v.cg, 0, t.cal) then v.cg else 0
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
function More.stampCount(t): number
	return count(t.st)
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
	t.cal = math.min(M.cal.n, t.cal + 1)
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
	local c = math.min(Z.coin * More.snowMul(now), Z.cap - t.zg)
	t.zg += c
	return c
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
-- 겨울 등급의 점수: 겨울 패스의 점수 + 주간 도장 · 받은 여정 미션(wn = 계정의 겨울 표)
function More.points(wn): number
	local jr = 0
	for _ in (wn.jr and wn.jr.got) or {} do
		jr += 1
	end
	return ((wn.pass and wn.pass.pts) or 0) + M.rank.stamp * count(wn.mo.st) + M.rank.journey * jr
end
-- 지금의 등급(없으면 nil)
function More.rankOf(pts: number)
	local best = nil
	for _, r in M.rank.tiers do
		if pts >= r.at then
			best = r
		end
	end
	return best
end
-- 모두 함께 눈사람의 단계(0부터)
function More.snowStage(total: number): number
	local n = 0
	for i, g in M.snowman.goals do
		if total >= g then
			n = i
		end
	end
	return n
end
-- 달력의 그 칸의 보상
function More.calGift(k: number)
	return M.cal.big[k] or M.cal.each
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
function More.claim(t, wn, action: string, a: any, now: number, total: number)
	local on = More.weekNo(now) ~= nil
	if not on then
		return nil, nil, "off"
	end
	roll(t, now)
	if action == "stamp" then
		local _, n = More.theme(now)
		if not n or t.st[n] then
			return nil, nil, "got"
		elseif not More.stampReady(t, now) then
			return nil, nil, "not"
		end
		return table.clone(M.stamp), function()
			t.st[n] = true
		end, nil
	elseif action == "stamps" then
		for _, g in M.stamps do
			if g.at == a then
				if t.sg[g.at] then
					return nil, nil, "got"
				elseif count(t.st) < g.at then
					return nil, nil, "not"
				end
				return table.clone(g.give), function()
					t.sg[g.at] = true
				end, nil
			end
		end
		return nil, nil, "not"
	elseif action == "snowman" then
		if not whole(a, 1, #M.snowman.goals) then
			return nil, nil, "not"
		elseif t.sm[a] then
			return nil, nil, "got"
		elseif total < M.snowman.goals[a] then
			return nil, nil, "not"
		end
		return table.clone(M.snowman.gifts[a]), function()
			t.sm[a] = true
		end, nil
	elseif action == "rank" then
		local r = if typeof(a) == "string" then RANK[a] else nil
		if not r then
			return nil, nil, "not"
		elseif t.rk[r.id] then
			return nil, nil, "got"
		elseif More.points(wn) < r.at then
			return nil, nil, "not"
		end
		return table.clone(r.give), function()
			t.rk[r.id] = true
		end, nil
	elseif action == "cal" then
		if t.cg >= t.cal then
			return nil, nil, "not"
		end
		local list = {}
		for k = t.cg + 1, t.cal do
			merge(list, More.calGift(k))
		end
		local upTo = t.cal
		return list, function()
			t.cg = upTo
		end, nil
	end
	return nil, nil, "not"
end
-- 받을 수 있는 것의 수(메뉴 · 탭의 노란 점)
function More.ready(t, wn, now: number, total: number): number
	if not t or not More.weekNo(now) then
		return 0
	end
	local n = if More.stampReady(t, now) then 1 else 0
	local have = count(t.st)
	for _, g in M.stamps do
		if have >= g.at and not t.sg[g.at] then
			n += 1
		end
	end
	for i, g in M.snowman.goals do
		if total >= g and not t.sm[i] then
			n += 1
		end
	end
	local pts = More.points(wn)
	for _, r in M.rank.tiers do
		if pts >= r.at and not t.rk[r.id] then
			n += 1
		end
	end
	if t.cal > t.cg then
		n += 1
	end
	return n
end
-- 화면에 보낼 것
function More.view(t, wn, now: number, total: number)
	local n = More.weekNo(now)
	if n then
		roll(t, now)
	end
	local c = {}
	for _, k in KINDS do
		c[k] = t.c[k] or 0
	end
	return {
		n = n or 0, c = c, stamped = n ~= nil and t.st[n] == true, stamps = count(t.st), sg = keys(t.sg), zg = t.zg, sm = keys(t.sm), total = total,
		rk = keys(t.rk), pts = More.points(wn), cal = t.cal, cg = t.cg, ready = More.ready(t, wn, now, total), shop = More.shopOpen(now), shopEnd = More.shopEnd(),
	}
end

return More
