-- 1대1 교환의 셈(2026-12-24 S853 사용자: "1대1 거래 교환도 만들어야하는데") — 무엇을 올릴 수 있나 · 가방에서 빼고 넣는 법 · 계정에 맡겨 두는 꼴. 저장소는 모른다.
--  규칙 · 숫자 · 글 = 공방 js/lune/design/trade.js(→ data/trade.generated.luau) · 흐름 = server/lune/modules/tradeOps.luau · 창 = client/lune/ui/tradeWindow.luau
--
--  한 사람이 올린 것(offer) = { items = { 줄 … slots개까지 }, m = 달돈 }
--   줄 = 장비 · 젬 { id = 가방의 번호, ref = 가방의 그 물건, row = 저장 줄 } · 묶음 { g = 이름표, n = 수, row = { g, n } }. row는 경매장의 줄과 같은 꼴이다(sim/market.luau Market.pack).
--   올린 것은 바뀌는 순간까지 가방에 그대로 있다 — 그 사이에 팔거나 강화하거나 잠그면 check가 안다.
--  계정에 남는 것(acct.tr) = { seq, out = 끝나지 않은 교환(없으면 nil), log = 끝난 교환들, raw = 모르는 꼴의 out(버리지 않고 그대로 다시 적는다) }
--   out = { id, u · n = 상대의 번호 · 이름, t, give = { it = { 줄 … }, m }, get = { it, m(수수료를 뗀 것) } }
--    — give는 이미 가방에서 빠진 것 · get은 받기로 한 것. 교환이 이루어졌으면 get을, 아니면 give를 가방에 넣고 out을 지운다(tradeOps.luau).
local lune = game:GetService("ReplicatedStorage").shared.lune
local Bag = require(script.Parent.bag)
local Items = require(script.Parent.items)
local Market = require(script.Parent.market)

local Trade = {}
local D = require(lune.data["trade.generated"])
Trade.DATA = D
Trade.WORDS = D.words
Trade.WHY = D.words.why
local WHY = Trade.WHY

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end
Trade.whole = whole

-- 달돈의 수수료 · 받는 달돈
function Trade.fee(n: number): number
	return math.floor(n * D.fee / 100)
end
function Trade.net(n: number): number
	return n - Trade.fee(n)
end

-- 올릴 수 있는 물건인가(경매장과 같은 규칙 + 잠금). it = 가방의 장비 · 젬 · 묶음 { item, n, lock }
function Trade.can(it: any): (boolean, string?)
	if typeof(it) ~= "table" then
		return false, WHY.item
	elseif it.lock then
		return false, WHY.lock
	elseif not Market.sellable(it) or not Market.boardOf(Market.pack(it)) then -- (boardOf가 없는 것 = 숨김 직업의 무기 · 젬)
		return false, WHY.item
	end
	return true, nil
end

-- 두 줄이 같은가(속의 표까지)
local function same(a: any, b: any): boolean
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
Trade.same = same

function Trade.newOffer()
	return { items = {}, m = 0 }
end
function Trade.isEmpty(offer): boolean
	return #offer.items == 0 and offer.m == 0
end
-- 올려 둔 그 묶음의 수
function Trade.offered(offer, g: string): number
	local n = 0
	for _, e in offer.items do
		if e.g == g then
			n += e.n
		end
	end
	return n
end

-- 가방의 칸(tab · slot)에서 n개를 올린다 → 됐는가, 까닭
function Trade.put(h, offer, tab: any, slot: any, n: any): (boolean, string?)
	if (tab ~= "gear" and tab ~= "use" and tab ~= "etc") or not whole(slot, 1, Bag.size(h)) then
		return false, WHY.item
	end
	local it = h[tab][slot]
	if not it then
		return false, WHY.item
	end
	local ok, why = Trade.can(it)
	if not ok then
		return false, why
	end
	if not it.item then
		for _, e in offer.items do
			if e.ref == it then
				return false, WHY.item -- (이미 올렸다)
			end
		end
		if #offer.items >= D.slots then
			return false, WHY.slots
		end
		table.insert(offer.items, { id = it.id, ref = it, row = Market.pack(it) })
		return true, nil
	end
	local g, most = it.item, Items.goods(it.item).stack
	if not whole(n, 1, most) or Trade.offered(offer, g) + n > Bag.countFree(h, g) then
		return false, WHY.count
	end
	-- 같은 아이템은 한 칸에 모은다(한 묶음의 수까지 — 넘치면 새 칸)
	local left = n
	local plan = {}
	for _, e in offer.items do
		if e.g == g and e.n < most and left > 0 then
			local add = math.min(left, most - e.n)
			table.insert(plan, { e = e, add = add })
			left -= add
		end
	end
	if left > 0 and #offer.items >= D.slots then
		return false, WHY.slots
	end
	for _, p in plan do
		p.e.n += p.add
		p.e.row = { g = g, n = p.e.n }
	end
	if left > 0 then
		table.insert(offer.items, { g = g, n = left, row = { g = g, n = left } })
	end
	return true, nil
end

-- 올린 것이 아직 가방에 그대로인가. 달라진 줄은 내린다 → 모두 그대로인가
function Trade.check(h, offer): boolean
	local fine = true
	local sum = {}
	for i = #offer.items, 1, -1 do
		local e = offer.items[i]
		local good
		if e.g then
			sum[e.g] = (sum[e.g] or 0) + e.n
			good = sum[e.g] <= Bag.countFree(h, e.g) and Trade.can({ item = e.g, n = e.n })
		else
			local it, where = Bag.find(h, e.id)
			good = it == e.ref and where == "gear" and Trade.can(it) and same(Market.pack(it), e.row)
		end
		if not good then
			if e.g then
				sum[e.g] -= e.n
			end
			table.remove(offer.items, i)
			fine = false
		end
	end
	if not whole(offer.m, 0, math.max(0, h.money)) then
		offer.m = 0
		fine = false
	end
	return fine
end

-- 저장할 꼴로: { it = { 줄 … }, m }
function Trade.rows(offer): { any }
	local out = {}
	for _, e in offer.items do
		table.insert(out, e.row)
	end
	return out
end

-- 가방의 세 탭을 그대로 떠 둔다 · 되돌린다(기다리는 일 없이 한 번에 하는 셈에서만 쓴다)
local function shot(h)
	local s = { gear = table.clone(h.gear), use = {}, etc = {} }
	for _, tab in { "use", "etc" } do
		for i, v in h[tab] do
			s[tab][i] = if typeof(v) == "table" then table.clone(v) else v
		end
	end
	return s
end
local function restore(h, s)
	h.gear, h.use, h.etc = s.gear, s.use, s.etc
end

-- 올린 것을 가방에서 뺀다(먼저 check로 본 것만). 도중에 어긋나면 하나도 빼지 않는다 → 됐는가
local function take(h, offer): boolean
	local before = shot(h)
	for _, e in offer.items do
		if e.g then
			if not Bag.takeFree(h, e.g, e.n) then
				restore(h, before)
				return false
			end
		else
			local it, where, at = Bag.find(h, e.id)
			if it ~= e.ref or where ~= "gear" then
				restore(h, before)
				return false
			end
			h.gear[at] = false
		end
	end
	h.money -= offer.m
	return true
end

-- 줄 하나를 가방에 넣는다 → 들어갔는가
function Trade.give(h, row: any): boolean
	local it = Market.unpack(row)
	if not it then
		return false
	elseif it.item then
		return Bag.give(h, it.item, it.n) == true
	end
	return Bag.add(h, it) ~= nil
end

-- 두 사람의 가방에서 올린 것을 함께 뺀다. 상대의 것이 들어갈 자리가 있는지도 본다 → 됐는가, 자리가 모자란 쪽("a" · "b" · 그 밖의 어긋남이면 nil). 안 되면 두 가방은 처음 그대로다
function Trade.takeBoth(ha, oa, hb, ob): (boolean, string?)
	local a0, b0, ma, mb = shot(ha), shot(hb), ha.money, hb.money
	local function undo()
		restore(ha, a0)
		restore(hb, b0)
		ha.money, hb.money = ma, mb
	end
	if not take(ha, oa) or not take(hb, ob) then
		undo()
		return false, nil
	end
	for _, q in { { "a", ha, ob }, { "b", hb, oa } } do
		local h, back = q[2], shot(q[2])
		local fits = true
		for _, e in q[3].items do
			fits = fits and Trade.give(h, e.row)
		end
		restore(h, back) -- (넣어 보기만 했다)
		if not fits then
			undo()
			return false, q[1]
		end
	end
	return true, nil
end

-- ---------- 계정에 남는 것 ----------
function Trade.newBook()
	return { seq = 0, log = {} }
end
function Trade.nextId(book, userId: number, now: number): string
	book.seq += 1
	return ("%d_%d_%d"):format(userId, now, book.seq)
end
function Trade.pending(id: string, other: number, name: string, now: number, mine, theirs)
	return { id = id, u = other, n = name, t = now, give = { it = Trade.rows(mine), m = mine.m }, get = { it = Trade.rows(theirs), m = Trade.net(theirs.m) } }
end
-- 끝난 교환을 적는다(오래된 것부터 버린다)
function Trade.note(book, p)
	table.insert(book.log, { id = p.id, u = p.u, n = p.n, t = p.t, give = p.give, get = p.get })
	while #book.log > D.logMax do
		table.remove(book.log, 1)
	end
end

local function sideOk(v: any): boolean
	if typeof(v) ~= "table" or typeof(v.it) ~= "table" or not whole(v.m, 0, 9e15) or #v.it > 50 then
		return false
	end
	for _, row in v.it do
		if not Market.unpack(row) then
			return false
		end
	end
	return true
end
local function outOk(p: any): boolean
	return typeof(p) == "table" and typeof(p.id) == "string" and #p.id <= 60 and whole(p.u, -9e15, 9e15) and typeof(p.n) == "string" and whole(p.t, 0, 9e12) and sideOk(p.give) and sideOk(p.get)
end
function Trade.pack(book: any)
	if typeof(book) ~= "table" then
		return nil
	end
	return { seq = book.seq, out = book.out, log = book.log, raw = book.raw }
end
function Trade.unpack(v: any)
	local b = Trade.newBook() :: any
	if typeof(v) ~= "table" then
		return b
	end
	b.seq = if whole(v.seq, 0, 9e9) then v.seq else 0
	if outOk(v.out) then
		b.out = v.out
	elseif v.out ~= nil then
		b.raw = v.out -- (이 판이 모르는 물건이 들어 있다 — 버리지 않는다)
	elseif outOk(v.raw) then
		b.out = v.raw -- (이제 아는 꼴이 됐다)
	elseif v.raw ~= nil then
		b.raw = v.raw
	end
	if typeof(v.log) == "table" then
		for _, r in v.log do
			if typeof(r) == "table" and typeof(r.t) == "number" and typeof(r.give) == "table" and typeof(r.get) == "table" then
				table.insert(b.log, r)
			end
		end
	end
	return b
end

-- ---------- 이루어졌는가(저장소의 작은 기록 하나 — 두 계정이 같은 답을 본다) ----------
--  교환 하나 = 열쇠 하나("x_" .. id). 먼저 적힌 말이 답이다: "done" 이루어졌다 · "void" 없던 일. 한 번 적히면 바뀌지 않는다
function Trade.key(id: string): string
	return "x_" .. id
end
local function say(old: any, st: string, now: number, a: number?, b: number?)
	if typeof(old) == "table" and (old.st == "done" or old.st == "void") then
		return nil, old.st
	end
	return { v = 1, st = st, t = now, a = a, b = b }, st
end
function Trade.txDone(old: any, a: number, b: number, now: number)
	return say(old, "done", now, a, b)
end
function Trade.txVoid(old: any, now: number)
	return say(old, "void", now)
end

return Trade
