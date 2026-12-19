-- 「달빛 동행」 — 친구 초대 이벤트의 셈(2026-12-18 S800 · 공방 js/lune/design/invite.js · 조사 assetpack/lune/dev/invite_1218/research.md).
--  사용자 2026-12-18: "그리고 이 작업들 다 진행하고나서 친구초대이벤트 공부하고 기획한뒤에 만들어봐"
--  계정의 기록 acct.iv(저장한다): by = 나를 초대한 계정 번호(없으면 false) · at = 이은 때 · how = "ref"(로블록스 초대 · 추천 링크) | "code"(코드를 적음) ·
--   got = { [이정표 레벨] = true }(새 친구로 받은 칸 — 0 = 환영) · sent = 초대한 사람의 기록에 적은 가장 높은 이정표 · mine = { ["<친구 번호>:<레벨>"] = true }(초대한 사람으로 받은 칸) ·
--   cum = { [n] = true }(모은 칭호) · told = 「이어졌다」 알림을 했다
--  세계 기록 inv_<계정 번호>(서버 store.luau Store.inviteUpdate — 모든 서버가 같은 것을 본다): me = 그 계정의 캐릭터 이름(창을 열 때 적는다 — 코드는 이것이 있어야 쓸 수 있다) ·
--   by = 그 계정을 초대한 계정 번호(서로 잇기를 막는다) · f = { { u = 친구의 계정 번호, n = 이름, lv = 닿은 이정표, at = 이은 때 } … }(keep명까지)
--  셈은 여기 · 기록을 읽고 쓰는 것은 서버(modules/inviteOps.luau) · 창은 client ui/inviteWindow.luau
local Days = require(script.Parent.days)
local Winter = require(script.Parent.winter)
local D = require(script.Parent.Parent.data["invite.generated"])

local Invite = {}
Invite.DATA = D
Invite.WORDS = D.words
Invite.TZ = 9
Invite.clock = os.time -- (시험이 바꾼다)

Invite.FROM = Days.at(D.from, Invite.TZ) -- 잇기 · 함께 사냥이 열리는 때
Invite.TO = Days.at(D.to, Invite.TZ) + 86400 -- 잇기가 닫히는 때(마지막 날의 끝)
Invite.CLAIM_END = Days.at(D.claimTo, Invite.TZ) + 86400 -- 받기가 닫히는 때

local FRESH, FRIEND, CUM = {}, {}, {}
for _, r in D.fresh do
	FRESH[r.lv] = r
end
for _, r in D.friend do
	FRIEND[r.lv] = r
end
for _, r in D.cum do
	CUM[r.n] = r
end
Invite.FRESH, Invite.FRIEND, Invite.CUM = FRESH, FRIEND, CUM

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

-- ---------- 때 ----------
-- 닫힌 이벤트(D.off — 2026-12-20 S807 사용자 「그냥 친구 이벤트 닫자」): 잇기 · 받기 · 함께 사냥 · 이정표 적기를 모두 하지 않는다(날짜와 상관없이)
-- 잇기 · 함께 사냥(from 0시 ~ to 끝)
function Invite.on(at: number?): boolean
	if D.off then
		return false
	end
	local now = at or Invite.clock()
	return now >= Invite.FROM and now < Invite.TO
end
-- 받기(from 0시 ~ claimTo 끝 — 이정표도 이때까지 적는다)
function Invite.open(at: number?): boolean
	if D.off then
		return false
	end
	local now = at or Invite.clock()
	return now >= Invite.FROM and now < Invite.CLAIM_END
end
-- 남은 날(한국 시간의 날 — 잇는 기간이면 to까지 · 받기만 하는 기간이면 claimTo까지) → 날 수 · 받기만 하는 기간인가
function Invite.daysLeft(at: number?): (number, boolean)
	local now = at or Invite.clock()
	local today = Days.dayOf(now, Invite.TZ)
	if Invite.on(now) then
		return Days.civil(D.to[1], D.to[2], D.to[3]) - today, false
	end
	return Days.civil(D.claimTo[1], D.claimTo[2], D.claimTo[3]) - today, true
end

-- ---------- 초대 코드(글자 · 숫자 8자 — 「ABCD-EFGH」) ----------
--  계정 번호(36비트까지)를 섞고(되돌릴 수 있는 세 번의 Feistel — 앞뒤 번호가 서로 닮은 코드가 되지 않게) 확인 4비트를 붙여 40비트 = 32진 8자.
--  글자 = 헷갈리는 I · L · O · U를 뺀 서른두 자(적을 때 O → 0 · I · L → 1로 읽는다). 계정 번호가 0 이하(Studio의 시험 사람)면 코드가 없다.
local ABC = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
local VAL = {}
for i = 1, #ABC do
	VAL[string.sub(ABC, i, i)] = i - 1
end
VAL.O, VAL.I, VAL.L = 0, 1, 1
local HALF = 262144 -- 2^18
local KEYS = { 7919, 104729, 1299709 }
local function round(x: number, k: number): number
	return (x * 40503 + k) % HALF
end
local function mix(v: number): number
	local l, r = math.floor(v / HALF), v % HALF
	for _, k in KEYS do
		l, r = r, bit32.bxor(l, round(r, k))
	end
	return l * HALF + r
end
local function unmix(v: number): number
	local l, r = math.floor(v / HALF), v % HALF
	for i = #KEYS, 1, -1 do
		l, r = bit32.bxor(r, round(l, KEYS[i])), l
	end
	return l * HALF + r
end
-- 확인 4비트: 섞은 번호의 아홉 조각(4비트씩)을 모두 접는다(어느 자리를 잘못 적어도 열여섯에 열다섯은 「맞지 않는 코드」 — 시험 298)
--  (전에는 아래 · 가운데 조각만 보아 한 글자 오타의 셋에 하나만 걸렀다 — 2026-12-18 게시 전에 고침)
local function check(v: number): number
	local h, x = 0, v
	for _ = 1, 9 do
		h = (h * 31 + x % 16 + 7) % 65521
		x = math.floor(x / 16)
	end
	return h % 16
end
Invite.MAX_UID = HALF * HALF - 1
function Invite.code(uid: any): string?
	if not whole(uid, 1, Invite.MAX_UID) then
		return nil
	end
	local m = mix(uid)
	local v = m * 16 + check(m)
	local out = table.create(8, "")
	for i = 8, 1, -1 do
		local d = v % 32
		out[i] = string.sub(ABC, d + 1, d + 1)
		v = math.floor(v / 32)
	end
	return table.concat(out, "", 1, 4) .. "-" .. table.concat(out, "", 5, 8)
end
-- 적은 글 → 계정 번호(맞지 않으면 nil) · 빈칸 · 줄표 · 작은 글자는 괜찮다
function Invite.decode(text: any): number?
	if typeof(text) ~= "string" or #text > 40 then
		return nil
	end
	local s = string.upper((string.gsub(text, "[%s%-]", "")))
	if #s ~= 8 then
		return nil
	end
	local v = 0
	for i = 1, 8 do
		local d = VAL[string.sub(s, i, i)]
		if d == nil then
			return nil
		end
		v = v * 32 + d
	end
	local m, c = math.floor(v / 16), v % 16
	if check(m) ~= c then
		return nil
	end
	local uid = unmix(m)
	return if uid >= 1 then uid else nil
end

-- ---------- 계정의 기록 acct.iv ----------
function Invite.new()
	return { by = false, at = 0, how = "", got = {}, sent = 0, mine = {}, cum = {}, told = false }
end
function Invite.pack(iv: any)
	if typeof(iv) ~= "table" then
		return nil
	end
	local got, mine, cum = {}, {}, {}
	for lv in iv.got do
		table.insert(got, lv)
	end
	for k in iv.mine do
		table.insert(mine, k)
	end
	for n in iv.cum do
		table.insert(cum, n)
	end
	table.sort(got)
	table.sort(mine)
	table.sort(cum)
	return { by = iv.by or 0, at = iv.at, how = iv.how, got = got, sent = iv.sent, mine = mine, cum = cum, told = iv.told or nil }
end
-- 저장 → 기록(꼴이 맞지 않는 칸은 버린다 · 없으면 새것)
function Invite.unpack(v: any)
	local iv = Invite.new()
	if typeof(v) ~= "table" then
		return iv
	end
	iv.by = if whole(v.by, 1, Invite.MAX_UID) then v.by else false
	iv.at = if typeof(v.at) == "number" then v.at else 0
	iv.how = if v.how == "ref" or v.how == "code" then v.how else ""
	for _, lv in (if typeof(v.got) == "table" then v.got else {}) do
		if FRESH[lv] then
			iv.got[lv] = true
		end
	end
	iv.sent = if whole(v.sent, 0, 1000) then v.sent else 0
	for _, k in (if typeof(v.mine) == "table" then v.mine else {}) do
		if typeof(k) == "string" and #k <= 24 and string.match(k, "^%d+:%d+$") then
			iv.mine[k] = true
		end
	end
	for _, n in (if typeof(v.cum) == "table" then v.cum else {}) do
		if CUM[n] then
			iv.cum[n] = true
		end
	end
	iv.told = v.told == true
	if not iv.by then -- (이어지지 않은 계정은 새 친구의 칸 · 보낸 이정표가 없다)
		iv.got, iv.sent = {}, 0
	end
	return iv
end
local function ivOf(acct)
	if typeof(acct.iv) ~= "table" then
		acct.iv = Invite.new()
	end
	return acct.iv
end
Invite.ivOf = ivOf

-- ---------- 세계 기록 inv_<계정 번호> ----------
function Invite.clean(old: any)
	local rec = { me = nil :: string?, by = nil :: number?, f = {} }
	if typeof(old) ~= "table" then
		return rec
	end
	if typeof(old.me) == "string" and #old.me <= 40 then
		rec.me = old.me
	end
	if whole(old.by, 1, Invite.MAX_UID) then
		rec.by = old.by
	end
	local seen = {}
	for _, e in (if typeof(old.f) == "table" then old.f else {}) do
		if typeof(e) == "table" and whole(e.u, 1, Invite.MAX_UID) and not seen[e.u] and #rec.f < D.keep then
			seen[e.u] = true
			table.insert(rec.f, { u = e.u, n = if typeof(e.n) == "string" and #e.n <= 40 then e.n else "", lv = if whole(e.lv, 0, 1000) then e.lv else 0,
				at = if typeof(e.at) == "number" then e.at else 0 })
		end
	end
	return rec
end
-- 친구 하나를 적는다 → 적었나("added") · 이미 있나("had") · 자리가 없나("full")
function Invite.recAdd(rec, uid: number, name: string, now: number): string
	for _, e in rec.f do
		if e.u == uid then
			return "had"
		end
	end
	if #rec.f >= D.keep then
		return "full"
	end
	table.insert(rec.f, { u = uid, n = name, lv = 0, at = now })
	return "added"
end
-- 친구의 이정표를 올린다(내리지 않는다) → 바꿨나
function Invite.recStep(rec, uid: number, name: string?, lv: number): boolean
	for _, e in rec.f do
		if e.u == uid then
			local changed = false
			if lv > e.lv then
				e.lv = lv
				changed = true
			end
			if name and name ~= "" and e.n ~= name then
				e.n = name
				changed = true
			end
			return changed
		end
	end
	return false
end

-- ---------- 새 친구 ----------
-- 처음 시작한 때 = 지금 있는 캐릭터 가운데 가장 먼저 만든 때(병아리 지원과 같은 셈 — 계정에 따로 적힌 때가 없다)
function Invite.startedAt(acct): number?
	local first = nil
	for _, c in (acct and acct.chars) or {} do
		local m = if typeof(c.made) == "number" then c.made else 0
		if first == nil or m < first then
			first = m
		end
	end
	return first
end
-- 이을 수 있나(새 친구 쪽의 셈 — 초대한 사람의 기록은 서버가 본다) → true / false, 까닭("off" · "had" · "self" · "notNew" · "late" · "bad")
function Invite.canLink(acct, myUid: number, byUid: any, now: number?): (boolean, string?)
	local at = now or Invite.clock()
	if not Invite.on(at) then
		return false, "off"
	end
	local iv = ivOf(acct)
	if iv.by then
		return false, "had"
	end
	if not whole(byUid, 1, Invite.MAX_UID) then
		return false, "bad"
	elseif byUid == myUid then
		return false, "self"
	end
	return Invite.isFresh(acct, at)
end
-- 새 친구가 될 수 있는 계정인가(이벤트 첫날 뒤에 처음 시작 · 시작한 지 linkDays일 안) → true / false, "notNew" | "late"
function Invite.isFresh(acct, at: number?): (boolean, string?)
	local now = at or Invite.clock()
	local s = Invite.startedAt(acct)
	if s == nil or s <= 0 or s < Invite.FROM then
		return false, "notNew"
	elseif now - s > D.linkDays * 86400 then
		return false, "late"
	end
	return true, nil
end
function Invite.link(acct, byUid: number, how: string, now: number)
	local iv = ivOf(acct)
	iv.by, iv.at, iv.how = byUid, now, how
end
-- 그 레벨이 닿은 가장 높은 이정표(없으면 0)
function Invite.stepOf(level: number): number
	local best = 0
	for _, lv in D.steps do
		if level >= lv and lv > best then
			best = lv
		end
	end
	return best
end
-- 새 친구 칸 하나의 상태: "got" · "take" · "wait"(top = 계정의 가장 높은 레벨)
function Invite.freshState(acct, lv: number, top: number): string
	local iv = ivOf(acct)
	if iv.got[lv] then
		return "got"
	elseif iv.by and top >= lv then
		return "take"
	end
	return "wait"
end
function Invite.freshReady(acct, top: number, at: number?): number
	if not Invite.open(at) then
		return 0
	end
	local n = 0
	for _, r in D.fresh do
		if Invite.freshState(acct, r.lv, top) == "take" then
			n += 1
		end
	end
	return n
end
-- 새 친구 칸을 받는다 → 받은 수 · 까닭("off" · "not" · "bad" · "had" · "low" · 가방) · 새 칭호들
function Invite.takeFresh(acct, h, lv: any, top: number, band: number?, at: number?): (number, string?, { string })
	local titles = {}
	if not Invite.open(at) then
		return 0, "off", titles
	end
	local iv = ivOf(acct)
	local r = FRESH[lv]
	if not r then
		return 0, "bad", titles
	elseif not iv.by then
		return 0, "not", titles
	elseif iv.got[r.lv] then
		return 0, "had", titles
	elseif top < r.lv then
		return 0, "low", titles
	end
	local ok, why, got = Winter.give(acct, h, r.give, band)
	if not ok then
		return 0, why or "full", titles
	end
	iv.got[r.lv] = true
	for _, id in got or {} do
		table.insert(titles, id)
	end
	return 1, nil, titles
end

-- ---------- 초대한 사람 ----------
local function keyOf(uid: number, lv: number): string
	return ("%d:%d"):format(uid, lv)
end
-- 보상을 받은 친구들(서로 다른 친구 번호)
function Invite.claimed(acct): { [number]: boolean }
	local out = {}
	for k in ivOf(acct).mine do
		local u = tonumber(string.match(k, "^(%d+):"))
		if u then
			out[u] = true
		end
	end
	return out
end
local function count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
-- 친구 칸 하나의 상태: "got" · "take" · "wait" · "lock"(보상을 받은 친구가 cap명이고 이 친구는 그 안에 없다)
function Invite.friendState(acct, e, lv: number, claimed: { [number]: boolean }?): string
	local iv = ivOf(acct)
	if iv.mine[keyOf(e.u, lv)] then
		return "got"
	end
	local cl = claimed or Invite.claimed(acct)
	if not cl[e.u] and count(cl) >= D.cap then
		return "lock"
	end
	return if e.lv >= lv then "take" else "wait"
end
function Invite.cumCount(rec): number
	local n = 0
	for _, e in (rec and rec.f) or {} do
		if e.lv >= D.cumLv then
			n += 1
		end
	end
	return n
end
function Invite.cumState(acct, rec, n: number): string
	if ivOf(acct).cum[n] then
		return "got"
	end
	return if Invite.cumCount(rec) >= n then "take" else "wait"
end
function Invite.friendReady(acct, rec, at: number?): number
	if not Invite.open(at) or not rec then
		return 0
	end
	local cl = Invite.claimed(acct)
	local n = 0
	for _, e in rec.f do
		for _, r in D.friend do
			if Invite.friendState(acct, e, r.lv, cl) == "take" then
				n += 1
			end
		end
	end
	for _, r in D.cum do
		if Invite.cumState(acct, rec, r.n) == "take" then
			n += 1
		end
	end
	return n
end
-- 친구의 칸을 받는다(rec = 내 세계 기록 — 서버가 방금 읽은 것) → 받은 수 · 까닭("off" · "bad" · "had" · "low" · "capped" · 가방) · 새 칭호들
function Invite.takeFriend(acct, h, rec, uid: any, lv: any, band: number?, at: number?): (number, string?, { string })
	local titles = {}
	if not Invite.open(at) then
		return 0, "off", titles
	end
	local r = FRIEND[lv]
	local e = nil
	for _, x in (rec and rec.f) or {} do
		if x.u == uid then
			e = x
		end
	end
	if not r or not e then
		return 0, "bad", titles
	end
	local st = Invite.friendState(acct, e, r.lv)
	if st == "got" then
		return 0, "had", titles
	elseif st == "lock" then
		return 0, "capped", titles
	elseif st == "wait" then
		return 0, "low", titles
	end
	local ok, why, got = Winter.give(acct, h, r.give, band)
	if not ok then
		return 0, why or "full", titles
	end
	ivOf(acct).mine[keyOf(e.u, r.lv)] = true
	for _, id in got or {} do
		table.insert(titles, id)
	end
	return 1, nil, titles
end
function Invite.takeCum(acct, h, rec, n: any, band: number?, at: number?): (number, string?, { string })
	local titles = {}
	if not Invite.open(at) then
		return 0, "off", titles
	end
	local r = CUM[n]
	if not r then
		return 0, "bad", titles
	end
	local st = Invite.cumState(acct, rec, r.n)
	if st == "got" then
		return 0, "had", titles
	elseif st == "wait" then
		return 0, "low", titles
	end
	local ok, why, got = Winter.give(acct, h, r.give, band)
	if not ok then
		return 0, why or "full", titles
	end
	ivOf(acct).cum[r.n] = true
	for _, id in got or {} do
		table.insert(titles, id)
	end
	return 1, nil, titles
end

-- ---------- 함께 사냥 ----------
-- 두 계정이 이어졌나(어느 쪽이 초대했든)
function Invite.paired(acctA, uidA: number, acctB, uidB: number): boolean
	local a = typeof(acctA) == "table" and typeof(acctA.iv) == "table" and acctA.iv.by or nil
	local b = typeof(acctB) == "table" and typeof(acctB.iv) == "table" and acctB.iv.by or nil
	return (a ~= nil and a == uidB) or (b ~= nil and b == uidA)
end
-- 함께 사냥의 덤(1.0 = +100%) — 이어진 친구가 같은 파티 · 같은 방에 있을 때(서버가 고른다) · 잇는 기간에만
function Invite.togetherOf(with: boolean, at: number?): number?
	return if with and Invite.on(at) then D.together / 100 else nil
end

-- ---------- 화면의 판 ----------
-- extra = 서버가 아는 것: { rec = 내 세계 기록(없으면 nil) · byName = 나를 초대한 사람의 이름 · together = 지금 함께 사냥 중인가 · uid = 내 계정 번호 }
function Invite.view(acct, top: number, extra, at: number?)
	local now = at or Invite.clock()
	local iv = ivOf(acct)
	local rec = extra.rec
	local left, claimOnly = Invite.daysLeft(now)
	local fresh = {}
	for _, r in D.fresh do
		table.insert(fresh, { lv = r.lv, st = Invite.freshState(acct, r.lv, top) })
	end
	local cl = Invite.claimed(acct)
	local friends = {}
	for _, e in (rec and rec.f) or {} do
		local cells = {}
		for _, r in D.friend do
			table.insert(cells, { lv = r.lv, st = Invite.friendState(acct, e, r.lv, cl) })
		end
		table.insert(friends, { u = e.u, n = e.n, lv = e.lv, cells = cells })
	end
	local cum = {}
	for _, r in D.cum do
		table.insert(cum, { n = r.n, st = Invite.cumState(acct, rec, r.n) })
	end
	local linkOk, linkWhy = false, nil -- (코드를 적기 전에 — 이 계정이 새 친구로 이어질 수 있나)
	if not Invite.on(now) then
		linkWhy = "off"
	elseif iv.by then
		linkWhy = "had"
	else
		linkOk, linkWhy = Invite.isFresh(acct, now)
	end
	return {
		on = Invite.on(now), open = Invite.open(now), left = left, claimOnly = claimOnly,
		code = Invite.code(extra.uid), linked = iv.by ~= false, byName = extra.byName, how = iv.how,
		canLink = linkOk, why = linkWhy, top = top, fresh = fresh,
		friends = friends, claimedN = count(cl), cap = D.cap, cum = cum, cumN = Invite.cumCount(rec),
		together = extra.together == true,
		ready = Invite.freshReady(acct, top, now) + Invite.friendReady(acct, rec, now),
	}
end

-- 받을 수 있는 모든 것(시험 · 관리자)
function Invite.allGoods()
	local out = {}
	for _, list in { D.fresh, D.friend, D.cum } do
		for _, r in list do
			for _, g in r.give do
				table.insert(out, g)
			end
		end
	end
	return out
end

return Invite
