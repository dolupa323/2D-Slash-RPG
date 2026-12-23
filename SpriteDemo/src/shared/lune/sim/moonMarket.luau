-- 달돈 마켓의 셈 — 루나 ↔ 달돈(2026-12-23 S847 사용자: "메이플 메소마켓같이 루나랑 달돈 호환되게만들자" · 공방 js/lune/design/moonMarket.js)
--  플레이어끼리만 바꾼다. 장부는 하나(모든 서버가 같이 본다 — Store.marketRead / marketUpdate의 DATA.board 칸 · UpdateAsync로만 바꾼다).
--
--  주문 하나 = 장부의 줄 하나: { id, u(사람 번호), s("b" 사기 · "s" 팔기), p(묶음당 루나), n(묶음 수), l(아직 안 된 묶음), iq(넣는 순간 이루어진 묶음), is(그때 오간 루나), t(넣은 때), e(끝나는 때), c(= 1이면 닫혔다) }
--   넣는 순간에는 먼저 걸려 있던 쪽의 값으로 이루어진다(그래서 iq · is를 따로 적는다). 그 뒤에 이루어지는 것은 언제나 제 값 p다 → 이루어진 묶음 = n - l · 오간 루나 = is + (n - l - iq) x p.
--   → 줄 하나만 보면 그 사람이 무엇을 받아야 하는지 언제나 다시 셀 수 있다(M.resolve). 중간에 조금씩 받는 길은 두지 않는다 — 받는 것은 끝낼 때 한 번뿐이라, 두 번 받을 자리가 없다.
--
--  계정의 「맡긴 것」(acct.mm.ord) = { id, s, p, n, t, e }: 주문을 넣을 때 루나(사기) · 달돈(팔기)을 먼저 뺐다는 표. 차례(서버 modules/moonMarket.luau — 바꾸지 말 것):
--   넣기   = 뺀다 → 맡긴 것에 적는다 → **계정을 저장한다** → 장부에 넣는다(txPlace) → 다 이루어졌으면 바로 끝낸다
--   끝내기 = 줄을 닫는다(txClose — 더 이루어지지 않는다) → 그 줄로 셈해 받는다 · 맡긴 것을 지운다 → **계정을 저장한다** → 저장됐을 때에만 장부의 줄을 지운다(txSettle)
--  어느 차례에서 꺼져도 맡긴 것과 줄이 남아 다음에 같은 셈을 다시 한다. 계정이 모르는 번호의 닫히지 않은 내 줄이 있으면(이 기능이 없던 서버가 계정을 저장해 맡긴 것이 지워졌다) 줄에서 되살린다(M.orphan).
--  끝내려는데 장부에 줄이 없으면(넣지 못했다) 그 번호로 닫힌 줄을 남긴다 — 늦게 닿은 넣기가 그 뒤에 적혀, 돌려받은 주문이 장부에 살아나지 않게.
--
--  루나와 달돈의 합은 늘지 않는다: 사는 사람이 낸 루나 = 파는 사람이 받은 루나 + 수수료 + 돌려받은 루나 · 파는 사람이 낸 달돈 = 사는 사람이 받은 달돈 + 돌려받은 달돈(시험 307 · 308).
local lune = script.Parent.Parent
local M = {}
local D = require(lune.data["moonmarket.generated"])
local Format = require(lune.ui.format) -- 알림의 글(수의 꼴)
M.DATA = D
M.WORDS = D.words
M.WHY = D.words.why
M.UNIT = D.unit
M.BOARD = D.board
local DAY = 86400
local KST = 9 * 3600
M.KEEP = 30 * DAY -- 하나도 이루어지지 않은 끝난 줄은 이만큼 지나면 지운다(줄이 없으면 맡긴 것을 모두 돌려받는다 — 줄이 있을 때와 같은 답이라 잃는 것이 없다)

local function whole(x: any, lo: number, hi: number): boolean
	return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
end
function M.priceOk(p: any): boolean
	return whole(p, D.priceMin, D.priceMax)
end
function M.countOk(n: any): boolean
	return whole(n, 1, D.maxUnits)
end
function M.sideOk(s: any): boolean
	return s == "b" or s == "s"
end
function M.dayOf(now: number): number -- 한국 시각의 날 번호
	return math.floor((now + KST) / DAY)
end
-- 파는 사람이 받는 루나에서 떼는 수수료
function M.fee(luna: number): number
	return math.floor(luna * D.fee / 100)
end

-- ---------- 장부 ----------
local function rowOk(r: any): boolean
	return typeof(r) == "table" and typeof(r.id) == "string" and #r.id <= 60 and typeof(r.u) == "number" and M.sideOk(r.s) and whole(r.p, 1, 1e9) and whole(r.n, 1, 1e6)
		and whole(r.l, 0, r.n) and whole(r.iq, 0, r.n) and whole(r.is, 0, 1e15) and whole(r.t, 0, 9e12) and whole(r.e, 0, 9e12)
end
-- 읽을 꼴로(받은 문서는 건드리지 않는다 — 저장소가 같은 함수를 여러 번 부른다). 꼴이 깨진 줄도 버리지 않고 bad에 그대로 남긴다(돈이다 — 관리자가 볼 수 있게)
local function fresh(doc: any, now: number)
	local list, bad, log, days = {}, {}, {}, {}
	if typeof(doc) == "table" then
		for _, r in if typeof(doc.list) == "table" then doc.list else {} do
			if rowOk(r) then
				if r.l < r.n or now < r.e + M.KEEP then
					table.insert(list, table.clone(r))
				end
			else
				table.insert(bad, r)
			end
		end
		for _, r in if typeof(doc.bad) == "table" then doc.bad else {} do
			table.insert(bad, r)
		end
		for _, r in if typeof(doc.log) == "table" then doc.log else {} do
			if typeof(r) == "table" and typeof(r.p) == "number" and typeof(r.q) == "number" and typeof(r.t) == "number" then
				table.insert(log, r)
			end
		end
		local today = M.dayOf(now)
		for _, r in if typeof(doc.days) == "table" then doc.days else {} do
			if typeof(r) == "table" and typeof(r.d) == "number" and typeof(r.q) == "number" and typeof(r.s) == "number" and r.d > today - D.chart then
				table.insert(days, table.clone(r)) -- { d(날), q(묶음), s(루나의 합) }
			end
		end
	end
	return { v = 1, list = list, bad = bad, log = log, days = days }
end
M.fresh = fresh
-- 지금 이루어질 수 있는 줄인가
local function open(r, now: number): boolean
	return r.l > 0 and r.c ~= 1 and now < r.e
end
M.isOpen = open
local function find(list, id: any)
	for i, r in list do
		if r.id == id then
			return r, i
		end
	end
	return nil, nil
end
function M.newRow(id: string, uid: number, side: string, price: number, units: number, now: number)
	return { id = id, u = uid, s = side, p = price, n = units, l = units, iq = 0, is = 0, t = now, e = now + D.days * DAY }
end
-- 그 주문과 만날 줄들(좋은 값부터 · 값이 같으면 먼저 넣은 것부터)
local function matches(list, side: string, price: number, uid: number, now: number)
	local out = {}
	for _, r in list do
		if r.s ~= side and r.u ~= uid and open(r, now) and (if side == "b" then r.p <= price else r.p >= price) then
			table.insert(out, r)
		end
	end
	table.sort(out, function(a, b)
		if a.p ~= b.p then
			return if side == "b" then a.p < b.p else a.p > b.p
		elseif a.t ~= b.t then
			return a.t < b.t
		end
		return a.id < b.id
	end)
	return out
end
-- 주문을 넣는다(걸려 있던 것과 만나면 그 자리에서 이루어지고, 남은 것은 걸린다) → 새 문서(없으면 nil), 까닭, { row(내 줄 — 넣은 뒤의 모습), fills = { { u, q, p, s } … }(걸려 있던 사람들 — 알림) }
--  같은 번호가 이미 있으면 넣은 것으로 친다(저장소가 다시 불렀다 · 답이 늦어 다시 해 봤다)
function M.txPlace(doc: any, row, now: number)
	local out = fresh(doc, now)
	local have = find(out.list, row.id)
	if have then
		return nil, nil, { row = have, fills = {} }
	end
	local side = 0
	for _, r in out.list do
		if r.s == row.s and open(r, now) then
			side += 1
		end
	end
	if side >= D.cap then
		return nil, M.WHY.full, nil
	end
	local mine = table.clone(row)
	local fills = {}
	for _, r in matches(out.list, mine.s, mine.p, mine.u, now) do
		if mine.l <= 0 then
			break
		end
		local q = math.min(mine.l, r.l)
		r.l -= q
		mine.l -= q
		mine.iq += q
		mine.is += q * r.p
		table.insert(fills, { u = r.u, q = q, p = r.p, s = r.s })
		table.insert(out.log, { p = r.p, q = q, t = now })
		local d, day = M.dayOf(now), nil
		for _, x in out.days do
			if x.d == d then
				day = x
			end
		end
		if not day then
			day = { d = d, q = 0, s = 0 }
			table.insert(out.days, day)
		end
		day.q += q
		day.s += q * r.p
	end
	while #out.log > D.logMax do
		table.remove(out.log, 1)
	end
	table.insert(out.list, mine)
	return out, nil, { row = mine, fills = fills }
end
-- 닫는다(더 이루어지지 않는다 — 끝내기의 첫걸음). h = 맡긴 것 → 새 문서(바뀐 것이 없으면 nil), "closed" · "none"(그 줄이 없었다 — 닫힌 줄을 남긴다), 줄
function M.txClose(doc: any, h, uid: number, now: number)
	local out = fresh(doc, now)
	local r = find(out.list, h.id)
	if not r then
		table.insert(out.list, { id = h.id, u = uid, s = h.s, p = h.p, n = h.n, l = h.n, iq = 0, is = 0, t = h.t, e = h.e, c = 1 })
		return out, "none", nil
	elseif r.u ~= uid then
		return nil, "none", nil
	elseif r.c == 1 then
		return nil, "closed", r
	end
	r.c = 1
	return out, "closed", r
end
-- 지운다(그 사람의 계정이 저장된 뒤 — 닫힌 줄만). id = 번호 하나 · 여럿의 목록
function M.txSettle(doc: any, id: any, uid: number, now: number)
	local out, cut = fresh(doc, now), 0
	for _, one in if typeof(id) == "table" then id else { id } do
		local r, i = find(out.list, one)
		if r and r.u == uid and r.c == 1 then
			table.remove(out.list, i)
			cut += 1
		end
	end
	if cut == 0 then
		return nil, "none"
	end
	return out, "ok"
end
function M.rowOf(doc: any, id: any, uid: number)
	if typeof(doc) ~= "table" or typeof(doc.list) ~= "table" then
		return nil
	end
	for _, r in doc.list do
		if rowOk(r) and r.id == id and r.u == uid then
			return r
		end
	end
	return nil
end
-- 주문 번호의 차례(nextId가 지은 끝의 수)
local function seqOf(id: string): number
	return tonumber(string.match(id, "_(%d+)$")) or 0
end
-- 계정이 모르는 번호의 내 줄(닫힌 것은 끝내기가 시작된 것 — 이미 받았을 수 있어 되살리지 않는다) → 맡긴 것의 꼴, 없으면 nil
function M.orphan(doc: any, uid: number, book)
	if typeof(doc) ~= "table" or typeof(doc.list) ~= "table" or book.ord then
		return nil
	end
	for _, r in doc.list do
		if rowOk(r) and r.u == uid and r.c ~= 1 and seqOf(r.id) > book.seq then
			return { id = r.id, s = r.s, p = r.p, n = r.n, t = r.t, e = r.e }
		end
	end
	return nil
end
-- 되살린다: 맡긴 것에 적고, 다음 번호가 겹치지 않게 차례를 올린다
function M.adopt(book, h)
	book.ord = h
	book.seq = math.max(book.seq, seqOf(h.id))
end
-- 이미 받은 내 닫힌 줄(저장은 됐는데 줄을 지우지 못한 것) — **방금 저장소에서 읽은 계정**일 때만 묻는다(접속해서 처음 볼 때): 맡긴 것이 없으면 받은 것까지 저장된 것이다 → 지울 번호들
function M.stale(doc: any, uid: number, book): { string }
	local out = {}
	if typeof(doc) == "table" and typeof(doc.list) == "table" then
		for _, r in doc.list do
			if rowOk(r) and r.u == uid and r.c == 1 and seqOf(r.id) <= book.seq and not (book.ord and book.ord.id == r.id) then
				table.insert(out, r.id)
			end
		end
	end
	return out
end

-- ---------- 무엇을 받는가 ----------
-- 주문을 넣을 때 맡기는 것 → 루나, 달돈
function M.escrow(side: string, price: number, units: number): (number, number)
	if side == "b" then
		return price * units, 0
	end
	return 0, units * M.UNIT
end
-- 맡긴 것(h)과 장부의 줄(row — 없으면 nil: 장부에 적히지 못했다)로 지금 끝내면 받는 것 →
--  { filled(이루어진 묶음), left, luna(받는 루나 — 수수료를 뗀 것 · 돌려받는 것까지), money(받는 달돈 — 돌려받는 것까지), traded(오간 루나 — 수수료 떼기 전), fee, backLuna, backMoney }
function M.resolve(h, row: any)
	if not row then
		local l, m = M.escrow(h.s, h.p, h.n)
		return { filled = 0, left = h.n, luna = l, money = m, traded = 0, fee = 0, backLuna = l, backMoney = m }
	end
	local filled = row.n - row.l
	local traded = row.is + (filled - row.iq) * row.p
	if row.s == "b" then
		local back = row.p * row.n - traded -- (더 싸게 산 만큼 + 안 된 만큼)
		return { filled = filled, left = row.l, luna = back, money = filled * M.UNIT, traded = traded, fee = 0, backLuna = back, backMoney = 0 }
	end
	local fee = M.fee(traded)
	local back = row.l * M.UNIT
	return { filled = filled, left = row.l, luna = traded - fee, money = back, traded = traded, fee = fee, backLuna = 0, backMoney = back }
end
-- 주문의 상태: "open" · "done"(다 이루어졌다) · "ended"(기간이 끝났거나 닫혔다) · "back"(장부에 없다 — 모두 돌려받는다)
function M.stateOf(row: any, now: number): string
	if not row then
		return "back"
	elseif row.l <= 0 then
		return "done"
	elseif row.c == 1 or now >= row.e then
		return "ended"
	end
	return "open"
end

-- ---------- 화면에 보낼 것 ----------
-- 값마다 모은 줄(좋은 값부터 show개): asks = 팔려는 달돈(싼 값부터) · bids = 사려는 달돈(비싼 값부터) · last(최근 거래의 값) · avg(7일 평균 — 없으면 nil) · days = 날마다 { d, p(평균), q }
function M.view(doc: any, now: number, uid: number?)
	local f = fresh(doc, now)
	local function side(s: string)
		local at, out = {}, {}
		for _, r in f.list do
			if r.s == s and open(r, now) then
				local x = at[r.p]
				if not x then
					x = { p = r.p, q = 0, mine = false }
					at[r.p] = x
					table.insert(out, x)
				end
				x.q += r.l
				x.mine = x.mine or r.u == uid
			end
		end
		table.sort(out, function(a, b)
			return if s == "s" then a.p < b.p else a.p > b.p
		end)
		while #out > D.show do
			table.remove(out)
		end
		return out
	end
	local today = M.dayOf(now)
	local q, s, days = 0, 0, {}
	for _, r in f.days do
		if r.d > today - 7 then
			q += r.q
			s += r.s
		end
		table.insert(days, { d = r.d - today, p = math.floor(r.s / math.max(1, r.q) + 0.5), q = r.q })
	end
	table.sort(days, function(a, b)
		return a.d < b.d
	end)
	local last = f.log[#f.log]
	return { asks = side("s"), bids = side("b"), last = if last then last.p else nil, avg = if q > 0 then math.floor(s / q + 0.5) else nil, days = days }
end
-- 물어볼 때의 값: 7일 평균 · 없으면 최근 거래
function M.reference(v): number?
	return v and (v.avg or v.last) or nil
end
-- 그 값이 최근 값에서 몇 % 벗어났나(+ 비싸다 · - 싸다). 견줄 값이 없으면 nil
function M.gap(price: number, v): number?
	local ref = M.reference(v)
	if not ref or ref <= 0 then
		return nil
	end
	local g = (price - ref) / ref * 100
	return if g >= 0 then math.floor(g + 0.5) else -math.floor(-g + 0.5)
end

-- 서버가 보낸 알림 → 글(화면이 부른다 — 달돈의 단위가 그 화면의 언어로 적힌다): { k = "placed" | "part"(q 묶음) | "done" | "back" | "got"(s · q · l 루나 · f 수수료 · back 남은 것도 돌려받았다) }
function M.say(e: any): string
	if typeof(e) ~= "table" then
		return ""
	end
	local w = D.words
	local money = Format.short((tonumber(e.q) or 0) * M.UNIT)
	if e.k == "part" then
		return Format.fill(w.part, { money = money })
	elseif e.k == "got" then
		local out = if e.s == "b" then Format.fill(w.gotBuy, { money = money, luna = Format.comma(e.l or 0) }) else Format.fill(w.gotSell, { money = money, luna = Format.comma(e.l or 0), fee = Format.comma(e.f or 0) })
		return if e.back then out .. " · " .. w.back else out
	end
	return if e.k == "placed" then w.placed elseif e.k == "done" then w.done elseif e.k == "back" then w.back else ""
end

-- ---------- 계정의 것 ----------
--  { seq(주문 번호의 차례), ord(맡긴 것 — 없으면 nil), day(날 번호), dn(그날 넣은 주문), log = { { t, s, q(묶음), l(루나 — 낸 것 · 받은 것), f(수수료) } … } }
function M.newBook()
	return { seq = 0, day = 0, dn = 0, log = {} }
end
function M.nextId(book, uid: number, now: number): string
	book.seq += 1
	return ("%d_%d_%d"):format(uid, now, book.seq)
end
function M.todayCount(book, now: number): number
	return if book.day == M.dayOf(now) then book.dn else 0
end
function M.countDay(book, now: number)
	local d = M.dayOf(now)
	if book.day ~= d then
		book.day, book.dn = d, 0
	end
	book.dn += 1
end
function M.note(book, now: number, side: string, units: number, luna: number, fee: number)
	table.insert(book.log, { t = now, s = side, q = units, l = luna, f = fee })
	while #book.log > D.mineLog do
		table.remove(book.log, 1)
	end
end
local function ordOk(o: any): boolean
	return typeof(o) == "table" and typeof(o.id) == "string" and #o.id <= 60 and M.sideOk(o.s) and whole(o.p, 1, 1e9) and whole(o.n, 1, 1e6) and whole(o.t, 0, 9e12) and whole(o.e, 0, 9e12)
end
function M.pack(book)
	if typeof(book) ~= "table" then
		return nil
	end
	return { seq = book.seq, day = book.day, dn = book.dn, ord = book.ord, log = book.log, raw = book.raw }
end
function M.unpack(v: any)
	local b = M.newBook()
	if typeof(v) ~= "table" then
		return b
	end
	b.seq = if whole(v.seq, 0, 9e9) then v.seq else 0
	b.day = if whole(v.day, 0, 1e7) then v.day else 0
	b.dn = if whole(v.dn, 0, 1e6) then v.dn else 0
	if ordOk(v.ord) then
		b.ord = { id = v.ord.id, s = v.ord.s, p = v.ord.p, n = v.ord.n, t = v.ord.t, e = v.ord.e }
	elseif v.ord ~= nil then
		b.raw = v.ord -- (모르는 꼴의 맡긴 것 — 버리지 않고 그대로 다시 적는다)
	end
	if b.raw == nil and v.raw ~= nil then
		b.raw = v.raw
	end
	if typeof(v.log) == "table" then
		for _, r in v.log do
			if typeof(r) == "table" and typeof(r.t) == "number" and M.sideOk(r.s) and typeof(r.q) == "number" and typeof(r.l) == "number" then
				table.insert(b.log, { t = r.t, s = r.s, q = r.q, l = r.l, f = if typeof(r.f) == "number" then r.f else 0 })
			end
		end
	end
	return b
end

return M
