-- 길드 보스 · 길드 랭킹 · 길드 스킬 · 길드 직급의 셈(공방 js/lune/design/guildwar.js — 2026-11-24 저녁).
--  사용자: "길드보스가 있고 그 길드보스는 구조가 허수아비형태야 … 길드원들이 각각 한번씩 들어가서 최고기록 dps 를 갱신할수 있고, 그 종합점수가 길드랭킹으로 들어가서 …
--   매주 목요일마다 메이플의 노블레스 스킬같은 길드스킬이 생기고, 그 길드스킬을 길드원들은 버프스킬로 사용할수있어 … 길드 마스터는 길드 ui 에서 여러가지 직급을 만들수 있어야해 …
--   랭킹 1위 길드에게는 길드스킬포인트가 40 … 2위는 38 , 3위는 36 … 매주 목요일에 초기화되고 그 이전주의 성적을 기반으로 길드 스킬 포인트를 지급하는거지"
--  길드의 곁 문서(x_<길드 번호> — 길드의 문서 g_<번호>와 따로: 옛 서버가 길드 문서를 고쳐 써도 지워지지 않는다):
--   { v = 1,
--     boss = { wk = 주, s = { [길드원의 열쇠] = { d = 기록(초당 피해 — 들어가기만 했으면 0), n = 이름, at = 때 } } },   이번 주의 보스 기록(주가 바뀌면 비운다 — 지난 것은 last로)
--     last = { wk, total, n = 참여한 수 } · sp = { wk = 포인트를 받은 주, pts, rank(없으면 0) } · sk = { dmg = 찍은 수, crit = 찍은 수 } ·
--     grades = { { id, name, base = "officer" | "member", skill, manage } … } · mg = { [길드원의 열쇠] = 직급의 번호 }(member 자리의 길드원만) · gid = 직급 번호의 다음 값 }
--  주 = 목요일 0시(한국 시간)부터(주간 보스 · 겨울 이벤트와 같다). 화면을 모르는 셈 — 서버(modules/guildWar.luau) · 창 · 시험이 같이 쓴다.
local D = require(script.Parent.Parent.data["guildwar.generated"])
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local GW = {}
GW.DATA = D
GW.WORDS = D.words
GW.KST = 9 * 3600

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

function GW.weekOf(now: number): number
	return Days.weekOf(now, GW.KST / 3600)
end
-- 다음 주가 시작하는 때(세계 표준시의 초)
function GW.nextWeek(now: number): number
	return (GW.weekOf(now) + 1) * 7 * 86400 - GW.KST
end

-- 그 순위의 길드 스킬 포인트(1위 40 · 2위 38 … — 순위가 없으면 0)
function GW.points(rank: any): number
	if not whole(rank, 1, 1e6) then
		return 0
	end
	return math.max(0, D.rank.first - D.rank.step * (rank - 1))
end
-- 스킬을 모두 찍는 데 드는 포인트(40)
local MAX_POINTS = 0
local SKILL = {}
for _, q in D.skills do
	MAX_POINTS += q.max
	SKILL[q.id] = q
end
GW.MAX_POINTS = MAX_POINTS

-- ---------- 문서 ----------
local function startGrades()
	local out = {}
	for _, g in D.grades.start do
		table.insert(out, { id = g.id, name = g.name, base = g.base, skill = g.skill == true, manage = g.manage == true })
	end
	return out
end

function GW.new()
	local gid = 0
	for _, g in D.grades.start do
		gid = math.max(gid, g.id)
	end
	return { v = 1, boss = { wk = -1, s = {} }, last = { wk = -1, total = 0, n = 0 }, sp = { wk = -1, pts = 0, rank = 0 }, sk = { dmg = 0, crit = 0 }, grades = startGrades(), mg = {}, gid = gid + 1 }
end

local function cleanName(v: any): string?
	if typeof(v) ~= "string" then
		return nil
	end
	local n = utf8.len(v)
	if not n or n < 1 or n > D.grades.nameMax or string.find(v, "[%c]") then
		return nil
	end
	return v
end
GW.cleanName = cleanName

-- 저장된 것을 맞는 꼴로(없거나 꼴이 이상한 칸은 새 판의 값)
function GW.clean(v: any)
	local x = GW.new()
	if typeof(v) ~= "table" then
		return x
	end
	if typeof(v.boss) == "table" and whole(v.boss.wk, -1, 1e7) and typeof(v.boss.s) == "table" then
		x.boss.wk = v.boss.wk
		local n = 0
		for key, e in v.boss.s do
			if n < 200 and typeof(key) == "string" and #key <= 40 and typeof(e) == "table" and typeof(e.d) == "number" and e.d >= 0 and e.d < 1e15 then
				x.boss.s[key] = { d = math.floor(e.d), n = if typeof(e.n) == "string" and #e.n <= 60 then e.n else "", at = if typeof(e.at) == "number" then e.at else 0 }
				n += 1
			end
		end
	end
	if typeof(v.last) == "table" and whole(v.last.wk, -1, 1e7) and typeof(v.last.total) == "number" then
		x.last = { wk = v.last.wk, total = math.max(0, math.floor(v.last.total)), n = if whole(v.last.n, 0, 1e4) then v.last.n else 0 }
	end
	if typeof(v.sp) == "table" and whole(v.sp.wk, -1, 1e7) then
		x.sp = { wk = v.sp.wk, pts = if whole(v.sp.pts, 0, MAX_POINTS) then v.sp.pts else 0, rank = if whole(v.sp.rank, 0, 1e6) then v.sp.rank else 0 }
	end
	if typeof(v.sk) == "table" then
		for _, q in D.skills do
			x.sk[q.id] = if whole(v.sk[q.id], 0, q.max) then v.sk[q.id] else 0
		end
	end
	if typeof(v.grades) == "table" and #v.grades >= 2 then
		local list, seen, officer, member = {}, {}, 0, 0
		for _, g in v.grades do
			if typeof(g) == "table" and whole(g.id, 1, 1e6) and not seen[g.id] and cleanName(g.name) and (g.base == "officer" or g.base == "member") and #list < D.grades.max then
				seen[g.id] = true
				table.insert(list, { id = g.id, name = g.name, base = g.base, skill = g.skill == true, manage = g.manage == true })
				if g.base == "officer" then
					officer += 1
				else
					member += 1
				end
			end
		end
		if officer == 1 and member >= 1 then
			x.grades = list
		end
	end
	local top = 0
	for _, g in x.grades do
		top = math.max(top, g.id)
	end
	x.gid = if whole(v.gid, top + 1, 1e6) then v.gid else top + 1
	if typeof(v.mg) == "table" then
		local n = 0
		for key, id in v.mg do
			if n < 200 and typeof(key) == "string" and #key <= 40 and whole(id, 1, 1e6) then
				x.mg[key] = id
				n += 1
			end
		end
	end
	return x
end

-- ---------- 한 주 ----------
-- 주가 바뀌었으면 이번 주의 보스 기록을 비운다(지난 것은 last로). 바뀌었으면 true
function GW.roll(x, week: number): boolean
	if x.boss.wk == week then
		return false
	end
	local total, n = 0, 0
	for _, e in x.boss.s do
		total += e.d
		n += 1
	end
	if x.boss.wk >= 0 then
		x.last = { wk = x.boss.wk, total = total, n = n }
	end
	x.boss = { wk = week, s = {} }
	return true
end

-- 이번 주 길드의 점수(길드원들의 기록의 합) · 참여한 수
function GW.total(x, week: number): (number, number)
	if x.boss.wk ~= week then
		return 0, 0
	end
	local total, n = 0, 0
	for _, e in x.boss.s do
		total += e.d
		n += 1
	end
	return total, n
end

-- 그 캐릭터가 이번 주에 들어갔는가 · 그 기록
function GW.mine(x, key: string, week: number): (boolean, number)
	local e = if x.boss.wk == week then x.boss.s[key] else nil
	return e ~= nil, (e and e.d) or 0
end

-- 들어간다 → 새 문서(nil = 쓸 것이 없다), 됐는가, 까닭
--  (2026-12-04 S614 — 사용자 "길드 수호목 입장 계속 들어갈수있어야한다고 점수갱신하는거라고 몇번을말했는데": 처음 말(2026-11-24)도 "각각 한번씩 들어가서 최고기록 dps 를 갱신할수 있고".
--   전에는 이번 주에 줄이 있으면 "done"으로 막았다 → 이제는 몇 번이든 들어간다 · 이번 주의 가장 높은 기록이 그대로 남고(GW.txScore가 더 높을 때만 바꾼다) · 이름만 새로)
function GW.txEnter(v: any, key: string, name: string, week: number, now: number)
	local x = GW.clean(v)
	GW.roll(x, week)
	local had = x.boss.s[key]
	if had then
		if had.n == name then
			return nil, true, nil
		end
		had.n = name
		return x, true, nil
	end
	x.boss.s[key] = { d = 0, n = name, at = now }
	return x, true, nil
end

-- 기록을 적는다(들어간 사람만 · 더 높을 때만) → 새 문서, 됐는가, 이번 주의 합
function GW.txScore(v: any, key: string, dps: number, week: number, now: number)
	local x = GW.clean(v)
	if x.boss.wk ~= week or not x.boss.s[key] then
		return nil, false, 0
	end
	local e = x.boss.s[key]
	local d = math.max(0, math.floor(dps))
	if d > e.d then
		e.d = d
		e.at = now
	end
	local total = GW.total(x, week)
	return x, true, total
end

-- 길드를 나갔다 · 쫓겨났다: 직급의 표에서 지운다(이번 주의 기록은 남는다 — 길드의 점수에서 빠지지 않는다)
function GW.txGone(v: any, key: string)
	local x = GW.clean(v)
	if x.mg[key] == nil then
		return nil, false
	end
	x.mg[key] = nil
	return x, true
end

-- ---------- 스킬 포인트 ----------
-- 이번 주의 포인트를 정한다(지난주의 순위 rank — 없으면 0): 찍어 둔 것이 포인트를 넘으면 뒤의 스킬부터 깎는다
--  again = 이번 주에 순위 0으로 정해진 것을 다시 정한다(2026-12-31 S922 — server guildWar.luau settle). 깎였던 길드 스킬은 돌아온 포인트로 다시 찍는다
function GW.txSettle(v: any, week: number, rank: number, again: boolean?)
	local x = GW.clean(v)
	if x.sp.wk == week and not (again and x.sp.rank == 0) then
		return nil, false
	end
	x.sp = { wk = week, pts = GW.points(rank), rank = if whole(rank, 1, 1e6) then rank else 0 }
	local used = 0
	for _, q in D.skills do
		used += x.sk[q.id]
	end
	for i = #D.skills, 1, -1 do
		local q = D.skills[i]
		local over = used - x.sp.pts
		if over <= 0 then
			break
		end
		local cut = math.min(over, x.sk[q.id])
		x.sk[q.id] -= cut
		used -= cut
	end
	return x, true
end

function GW.used(x): number
	local n = 0
	for _, q in D.skills do
		n += x.sk[q.id]
	end
	return n
end

-- 스킬을 한 포인트 찍는다(delta = 1) · 뺀다(-1) → 새 문서, 됐는가, 까닭
function GW.txSkill(v: any, id: any, delta: any, week: number)
	local x = GW.clean(v)
	local q = if typeof(id) == "string" then SKILL[id] else nil
	if not q or (delta ~= 1 and delta ~= -1) then
		return nil, false, "fail"
	end
	local pts = if x.sp.wk == week then x.sp.pts else 0
	if delta == 1 then
		if x.sk[id] >= q.max then
			return nil, false, "maxed"
		elseif GW.used(x) >= pts then
			return nil, false, "noPoint"
		end
		x.sk[id] += 1
	else
		if x.sk[id] <= 0 then
			return nil, false, "fail"
		end
		x.sk[id] -= 1
	end
	return x, true, nil
end

-- 지금 찍힌 스킬의 세기 { [스킬] = { lv, p = % } } — 이번 주의 포인트 안에서만(포인트를 받은 주가 지났으면 0)
function GW.power(x, week: number)
	local out = {}
	local pts = if x.sp.wk == week then x.sp.pts else 0
	local left = pts
	for _, q in D.skills do
		local lv = math.min(x.sk[q.id], left)
		left -= lv
		out[q.id] = { lv = lv, p = lv * q.per }
	end
	return out
end

-- ---------- 직급 ----------
local function gradeById(x, id: any)
	for _, g in x.grades do
		if g.id == id then
			return g
		end
	end
	return nil
end
GW.gradeById = gradeById

-- 그 길드원의 직급(role = 길드 문서의 구실 "master" · "officer" · "member"): 길드장 = 모든 권한 · 부길드장 = officer 자리의 직급 · 길드원 = 받은 직급(없으면 member 자리의 첫 직급)
function GW.gradeOf(x, role: string, key: string)
	if role == "master" then
		return { id = 0, name = D.grades.master, base = "master", skill = true, manage = true }
	end
	if role == "officer" then
		for _, g in x.grades do
			if g.base == "officer" then
				return g
			end
		end
	end
	local g = gradeById(x, x.mg[key])
	if g and g.base == "member" then
		return g
	end
	for _, q in x.grades do
		if q.base == "member" then
			return q
		end
	end
	return { id = -1, name = "", base = "member", skill = false, manage = false }
end
function GW.canSkill(x, role: string, key: string): boolean
	return GW.gradeOf(x, role, key).skill == true
end
function GW.canManage(x, role: string, key: string): boolean
	return GW.gradeOf(x, role, key).manage == true
end

-- 직급을 만든다(길드원의 자리 — member) → 새 문서, 됐는가, 까닭
function GW.txGradeAdd(v: any, name: any)
	local x = GW.clean(v)
	local n = cleanName(name)
	if not n then
		return nil, false, "gradeBad"
	elseif #x.grades >= D.grades.max then
		return nil, false, "gradeFull"
	end
	table.insert(x.grades, { id = x.gid, name = n, base = "member", skill = false, manage = false })
	x.gid += 1
	return x, true, nil
end
-- 직급의 이름을 고친다
function GW.txGradeName(v: any, id: any, name: any)
	local x = GW.clean(v)
	local g, n = gradeById(x, id), cleanName(name)
	if not g or not n then
		return nil, false, "gradeBad"
	end
	g.name = n
	return x, true, nil
end
-- 직급의 권한을 켜고 끈다(perm = "skill" · "manage")
function GW.txGradePerm(v: any, id: any, perm: any)
	local x = GW.clean(v)
	local g = gradeById(x, id)
	if not g or (perm ~= "skill" and perm ~= "manage") then
		return nil, false, "fail"
	end
	g[perm] = not g[perm]
	return x, true, nil
end
-- 직급을 지운다(member 자리의 것만 · 그 직급의 길드원이 없어야 · 하나는 남아야) — keys = 지금 길드원의 열쇠들(나간 사람의 표는 세지 않는다)
function GW.txGradeDel(v: any, id: any, keys: { [string]: boolean })
	local x = GW.clean(v)
	local g = gradeById(x, id)
	if not g or g.base ~= "member" then
		return nil, false, "fail"
	end
	local members = 0
	for _, q in x.grades do
		if q.base == "member" then
			members += 1
		end
	end
	if members <= 1 then
		return nil, false, "gradeKeep"
	end
	for key, gid in x.mg do
		if gid == id and keys[key] then
			return nil, false, "gradeUsed"
		end
	end
	for i, q in x.grades do
		if q.id == id then
			table.remove(x.grades, i)
			break
		end
	end
	for key, gid in x.mg do
		if gid == id then
			x.mg[key] = nil
		end
	end
	return x, true, nil
end
-- 길드원에게 직급을 준다(member 자리의 직급만)
function GW.txAssign(v: any, key: any, id: any, keys: { [string]: boolean }?)
	local x = GW.clean(v)
	local g = gradeById(x, id)
	if typeof(key) ~= "string" or not g or g.base ~= "member" then
		return nil, false, "assignNo"
	end
	x.mg[key] = id
	if keys then -- (나간 사람의 표는 지운다 — 표가 쌓이지 않게)
		for k in x.mg do
			if not keys[k] then
				x.mg[k] = nil
			end
		end
	end
	return x, true, nil
end

-- ---------- 화면에 보내는 것 ----------
-- doc = 길드의 문서(sim/guild.luau — members[key] = { n, c, l, r, j }) · key = 보는 사람
function GW.view(x, doc, key: string, week: number, now: number)
	local total, joined = GW.total(x, week)
	local entered, mine = GW.mine(x, key, week)
	local role = (doc.members[key] and doc.members[key].r) or "member"
	local rows = {}
	local count = 0
	for mkey, m in doc.members do
		count += 1
		local e = if x.boss.wk == week then x.boss.s[mkey] else nil
		local g = GW.gradeOf(x, m.r, mkey)
		table.insert(rows, { key = mkey, name = m.n, role = m.r, grade = g.id, gname = g.name, done = e ~= nil, d = (e and e.d) or 0 })
	end
	table.sort(rows, function(a, b)
		if a.d ~= b.d then
			return a.d > b.d
		elseif a.done ~= b.done then
			return a.done
		end
		return a.name < b.name
	end)
	local grades = {}
	for _, g in x.grades do
		table.insert(grades, { id = g.id, name = g.name, base = g.base, skill = g.skill, manage = g.manage })
	end
	local power = GW.power(x, week)
	local sk = {}
	for _, q in D.skills do
		sk[q.id] = x.sk[q.id]
	end
	local pts = if x.sp.wk == week then x.sp.pts else 0
	return {
		week = week,
		next = GW.nextWeek(now),
		total = total,
		joined = joined,
		count = count,
		entered = entered,
		mine = mine,
		rows = rows,
		pts = pts,
		rank = if x.sp.wk == week then x.sp.rank else 0,
		used = GW.used(x),
		sk = sk,
		power = power,
		grades = grades,
		role = role,
		canSkill = GW.canSkill(x, role, key),
		canManage = GW.canManage(x, role, key),
		isMaster = role == "master",
	}
end

return GW
