-- 달돈 마켓(루나 ↔ 달돈 — 2026-12-23 S847 사용자: "메이플 메소마켓같이 루나랑 달돈 호환되게만들자"): 셈과 서버의 길을 하나씩(고장도 하나씩 일부러 낸다). 여럿이 섞어 쓰는 것은 308.
local M = req("ReplicatedStorage/shared/lune/sim/moonMarket")
local D, UNIT = M.DATA, M.UNIT
local DAY = 86400
local T0 = 1800000000

-- ---------- 셈 ----------
local function row(id, u, s, p, n, t)
	return M.newRow(id, u, s, p, n, t or T0)
end
local function put(doc, r, now)
	local new, why, res = M.txPlace(doc, r, now or r.t)
	return new or doc, why, res
end
do
	expect(D.unit == 10000000 and D.fee == 1 and D.days == 7, "달돈 마켓: 묶음 1,000만 · 수수료 1% · 이레")
	expect(M.fee(99) == 0 and M.fee(100) == 1 and M.fee(12345) == 123, "수수료는 소수점 아래를 버린다")
	for _, bad in { 0, -1, 1.5, "10", 0 / 0, 1 / 0, D.priceMax + 1 } do
		expect(not M.priceOk(bad), ("값 %s은 받지 않는다"):format(tostring(bad)))
	end
	for _, bad in { 0, -3, 2.5, "1", 0 / 0, 1 / 0, D.maxUnits + 1 } do
		expect(not M.countOk(bad), ("수량 %s은 받지 않는다"):format(tostring(bad)))
	end
	-- 파는 셋(값 100 셋 · 90 둘 · 100 하나(나중)) → 100에 넷을 산다: 싼 90 둘, 100은 먼저 건 사람의 둘
	local doc = put(nil, row("1_1_1", 1, "s", 100, 3))
	doc = put(doc, row("2_1_1", 2, "s", 90, 2, T0 + 1))
	doc = put(doc, row("3_1_1", 3, "s", 100, 1, T0 + 2))
	local buy = row("4_1_1", 4, "b", 100, 4, T0 + 3)
	local after, why, res = M.txPlace(doc, buy, T0 + 3)
	expect(after and why == nil and res.row.l == 0 and res.row.iq == 4 and res.row.is == 380, "사는 주문은 싼 것부터 · 걸려 있던 값으로(90x2 + 100x2 = 380)")
	expect(#res.fills == 2 and res.fills[1].u == 2 and res.fills[1].q == 2 and res.fills[2].u == 1 and res.fills[2].q == 2, "값이 같으면 먼저 건 사람부터")
	expect(M.rowOf(doc, "1_1_1", 1).l == 3, "받은 장부는 건드리지 않는다(저장소가 다시 부를 수 있다)")
	local again, _, res2 = M.txPlace(after, buy, T0 + 4)
	expect(again == nil and res2.row.l == 0 and #res2.fills == 0, "같은 주문을 다시 넣어도 한 번만 들어간다")
	local r = M.resolve({ s = "b", p = 100, n = 4 }, M.rowOf(after, "4_1_1", 4))
	expect(r.money == 4 * UNIT and r.luna == 20 and r.traded == 380 and r.fee == 0, "산 사람: 달돈 네 묶음 + 싸게 산 만큼 20루나를 돌려받는다")
	r = M.resolve({ s = "s", p = 100, n = 3 }, M.rowOf(after, "1_1_1", 1))
	expect(r.filled == 2 and r.luna == 198 and r.fee == 2 and r.money == UNIT, "판 사람: 200루나에서 2를 떼고 198 · 안 팔린 한 묶음을 돌려받는다")
	r = M.resolve({ s = "s", p = 90, n = 2 }, M.rowOf(after, "2_1_1", 2))
	expect(r.luna == 179 and r.fee == 1 and r.money == 0, "판 사람 둘: 180에서 1을 떼고 179")
	expect(M.stateOf(M.rowOf(after, "2_1_1", 2), T0) == "done" and M.stateOf(M.rowOf(after, "1_1_1", 1), T0) == "open" and M.stateOf(nil, T0) == "back", "주문의 상태")
	-- 파는 주문이 들어오면 비싸게 사려는 것부터, 그 값으로
	doc = put(nil, row("1_1_1", 1, "b", 80, 2))
	doc = put(doc, row("2_1_1", 2, "b", 95, 1, T0 + 1))
	doc = put(doc, row("3_1_1", 3, "b", 70, 5, T0 + 1))
	local _, _, sold = put(doc, row("5_1_1", 5, "s", 75, 5, T0 + 2))
	expect(sold.row.iq == 3 and sold.row.is == 95 + 160 and sold.row.l == 2, "파는 주문은 비싼 것부터(95 · 80 · 80) · 75보다 싼 70에는 팔지 않는다")
	doc = put(doc, row("5_1_1", 5, "s", 75, 5, T0 + 2))
	-- 걸린 뒤에 이루어진 것은 제 값으로
	doc = put(doc, row("6_1_1", 6, "b", 99, 2, T0 + 3))
	r = M.resolve({ s = "s", p = 75, n = 5 }, M.rowOf(doc, "5_1_1", 5))
	expect(r.traded == 255 + 150 and r.filled == 5 and r.luna == 405 - 4, "걸어 둔 뒤에 팔린 둘은 제 값 75로")
	r = M.resolve({ s = "b", p = 99, n = 2 }, M.rowOf(doc, "6_1_1", 6))
	expect(r.traded == 150 and r.luna == 48 and r.money == 2 * UNIT, "99에 사려던 사람은 75에 사고 48을 돌려받는다")
	-- 내 것과는 만나지 않는다 · 기간이 끝난 것 · 닫힌 것과도
	doc = put(nil, row("1_1_1", 1, "s", 50, 1))
	local _, _, own = put(doc, row("1_1_2", 1, "b", 60, 1, T0 + 1))
	expect(own.row.l == 1, "내 주문과는 거래하지 않는다")
	local _, _, late = put(doc, row("2_1_1", 2, "b", 60, 1, T0 + 8 * DAY))
	expect(late.row.l == 1, "기간이 끝난 주문과는 거래하지 않는다")
	local closed = M.txClose(doc, { id = "1_1_1", s = "s", p = 50, n = 1, t = T0, e = T0 + 7 * DAY }, 1, T0 + 5)
	local _, _, shut = put(closed, row("2_1_1", 2, "b", 60, 1, T0 + 6))
	expect(shut.row.l == 1, "닫힌 주문과는 거래하지 않는다")
	-- 닫기: 없으면 닫힌 줄을 남겨 늦게 닿은 넣기를 막는다
	local h = { id = "9_1_1", s = "s", p = 50, n = 3, t = T0, e = T0 + 7 * DAY }
	local tomb, kind, none = M.txClose(nil, h, 9, T0 + 5)
	expect(kind == "none" and none == nil and tomb, "넣지 못한 주문을 끝내면 「없다」")
	local lateDoc, _, lateRes = M.txPlace(tomb, row("9_1_1", 9, "s", 50, 3), T0 + 6)
	expect(lateDoc == nil and lateRes.row.c == 1, "그 뒤에 늦게 닿은 넣기는 들어가지 않는다")
	expect(#M.view(tomb, T0 + 6).asks == 0, "닫힌 줄은 호가에 보이지 않는다")
	expect(M.txSettle(doc, "1_1_1", 1, T0) == nil, "닫히지 않은 줄은 지우지 않는다")
	expect(M.txSettle(closed, "1_1_1", 2, T0) == nil, "남의 줄은 지우지 않는다")
	expect(#(M.txSettle(closed, "1_1_1", 1, T0) :: any).list == 0, "닫힌 제 줄을 지운다")
	-- 오래된 줄: 하나도 이루어지지 않은 것만 지운다
	local old = put(put(nil, row("1_1_1", 1, "s", 50, 2)), row("2_1_1", 2, "b", 50, 1, T0 + 1))
	old = put(old, row("3_1_1", 3, "s", 60, 2, T0 + 2))
	local f = M.fresh(old, T0 + 60 * DAY)
	local left = {}
	for _, x in f.list do
		left[x.id] = true
	end
	expect(left["1_1_1"] and left["2_1_1"] and not left["3_1_1"], "두 달이 지나도 거래된 줄은 남는다(받을 것이 있다)")
	-- 가득 찼다
	local cap = D.cap
	D.cap = 2
	local fullDoc = put(put(nil, row("1_1_1", 1, "s", 50, 1)), row("2_1_1", 2, "s", 50, 1))
	local n3, whyFull = M.txPlace(fullDoc, row("3_1_1", 3, "s", 50, 1), T0)
	expect(n3 == nil and whyFull == M.WHY.full, "한쪽이 가득 차면 넣지 않는다")
	expect(M.txPlace(fullDoc, row("3_1_1", 3, "b", 40, 1), T0) ~= nil, "반대쪽은 넣는다")
	D.cap = cap
	-- 보기: 값마다 모은다 · 최근 값 · 평균 · 날마다
	doc = put(put(put(nil, row("1_1_1", 1, "s", 50, 2)), row("2_1_1", 2, "s", 50, 3)), row("3_1_1", 3, "s", 60, 1))
	doc = put(doc, row("4_1_1", 4, "b", 50, 1, T0 + 1))
	doc = put(doc, row("5_1_1", 5, "b", 40, 7, T0 + 2))
	local v = M.view(doc, T0 + 3, 2)
	expect(#v.asks == 2 and v.asks[1].p == 50 and v.asks[1].q == 4 and v.asks[1].mine and v.asks[2].p == 60 and not v.asks[2].mine, "팔려는 달돈: 싼 값부터 · 같은 값은 한 줄 · 내 것 표시")
	expect(#v.bids == 1 and v.bids[1].p == 40 and v.bids[1].q == 7 and v.last == 50 and v.avg == 50 and #v.days == 1 and v.days[1].d == 0 and v.days[1].q == 1, "사려는 달돈 · 최근 값 · 평균 · 오늘의 막대")
	expect(M.gap(65, v) == 30 and M.gap(35, v) == -30 and M.gap(50, nil) == nil, "최근 값에서 벗어난 정도")
	v = M.view(doc, T0 + 10 * DAY, 2)
	expect(v.avg == nil and v.last == 50 and #v.asks == 0, "이레가 지나면 7일 평균에서 빠지고 주문도 내려간다")
	-- 계정의 것
	local b = M.newBook()
	expect(M.nextId(b, 7, T0) == ("7_%d_1"):format(T0) and M.nextId(b, 7, T0) == ("7_%d_2"):format(T0), "주문 번호는 겹치지 않는다")
	M.countDay(b, T0)
	M.countDay(b, T0)
	expect(M.todayCount(b, T0) == 2 and M.todayCount(b, T0 + DAY) == 0, "하루의 수는 날마다 새로")
	b.ord = { id = "x_1", s = "b", p = 5, n = 2, t = T0, e = T0 + 9 }
	for i = 1, D.mineLog + 5 do
		M.note(b, T0 + i, "b", 1, i, 0)
	end
	local back = M.unpack(M.pack(b))
	expect(back.seq == 2 and back.ord.p == 5 and #back.log == D.mineLog and back.log[#back.log].l == D.mineLog + 5, "저장했다 읽어도 그대로 · 내 거래는 정한 수까지")
	local odd = M.unpack({ seq = 3, ord = { id = 5 } })
	expect(odd.ord == nil and M.pack(odd).raw.id == 5 and M.unpack(M.pack(odd)).raw.id == 5, "모르는 꼴의 맡긴 것은 버리지 않는다")
	expect(M.unpack(nil).seq == 0 and M.unpack("x").ord == nil, "없던 저장은 새것")
end

-- ---------- 서버 ----------
local function json(v)
	if typeof(v) ~= "table" then
		return v
	end
	local n = 0
	for _ in v do
		n += 1
	end
	local array = n > 0 and #v == n
	local out = {}
	for k, x in v do
		out[if array then k else tostring(k)] = json(x)
	end
	return out
end
local disk, boards, names, fired, published = {}, {}, {}, {}, {}
local fail = { save = false, update = false :: any, read = false }
local saves = 0
RESET()
local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, p, ...)
		table.insert(fired, { name, p, ... })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
SERVICE("MessagingService", { PublishAsync = function(_, topic, data) table.insert(published, { topic, data }) end, SubscribeAsync = function() end })
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return json(disk[id]) end,
	saveAccount = function(id, value)
		saves += 1
		if fail.save then
			return false
		end
		disk[id] = json(value)
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function(key)
		if fail.read then
			return false, nil
		end
		return true, json(boards[key])
	end,
	marketUpdate = function(key, fn)
		if fail.update == "before" then
			return false, nil, nil, nil
		end
		local new, a, b = fn(json(boards[key]))
		if fail.update == "settle" and a == "ok" then -- (줄을 지우는 것만 못 한다)
			return false, nil, nil, nil
		end
		if new ~= nil then
			boards[key] = json(new)
		end
		if fail.update == "after" then
			return false, nil, nil, nil
		end
		return true, a, b, json(boards[key])
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local MM = req("ServerScriptService/server/lune/modules/moonMarket")
local M2 = req("ReplicatedStorage/shared/lune/sim/moonMarket")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
World.start()
local call = handlers.MoonMarket
expect(call ~= nil, "서버가 달돈 마켓의 요청을 받는다")

local function join(id: number, name: string)
	local p = { UserId = id, Name = name, DisplayName = name, attrs = {} }
	p.SetAttribute = function(self, key, v) self.attrs[key] = v end
	p.Kick = function() end
	local r = handlers.Ready(p)
	local cid = r and r.select and r.select.chars[1] and r.select.chars[1].id
	if not cid then
		cid = handlers.Chars(p, "create", name, "riven").id
	end
	handlers.Chars(p, "enter", cid)
	local s = World.session(p)
	s.scene = "town"
	return p, s
end
M2.DATA.on = true -- (아래는 연 뒤의 시험 — 여는 스위치는 끝에서 따로 본다)
local function set(s, luna: number, money: number)
	s.acct.bm.luna, s.hero.money = luna, money
end
local function L(s) return s.acct.bm.luna end
local function rejoin(p, name, crash: boolean?)
	if crash then
		fail.save = true
	end
	World.removePlayer(p)
	fail.save = false
	MM.reset()
	return join(p.UserId, name)
end
local a, sa = join(8801, "달가람")
local b, sb = join(8802, "달나래")
set(sa, 5000, 0)
set(sb, 0, 100 * UNIT)

do -- 막는 것들
	sa.scene = "f1"
	expect(call(a, "view").why == M2.WHY.town and call(a, "place", "b", 10, 1).why == M2.WHY.town, "마을 밖에서는 열 수 없다")
	sa.scene = "town"
	sa.hero.alive = false
	expect(call(a, "place", "b", 10, 1).why == M2.WHY.dead, "쓰러져 있으면 쓸 수 없다")
	sa.hero.alive = true
	sa.lunaBusy, sa.lunaSeen = true, os.clock()
	expect(call(a, "place", "b", 10, 1).why == M2.WHY.busy and call(a, "view").ok, "루나를 저장하는 사이에는 주문을 받지 않는다(보는 것은 된다)")
	sa.lunaBusy = false
	expect(call(a, "place", "b", 501, 10).why == M2.WHY.luna, "루나가 모자라면 넣지 않는다")
	expect(call(a, "place", "s", 10, 1).why == M2.WHY.money, "달돈이 모자라면 넣지 않는다")
	for _, bad in { { "x", 10, 1 }, { "b", 0, 1 }, { "b", 1.5, 1 }, { "b", "10", 1 }, { "b", 10, 0 }, { "b", 10, 0.5 }, { "b", 10, D.maxUnits + 1 }, { nil, nil, nil }, { "b", 0 / 0, 1 }, { "b", 10, 0 / 0 } } do
		local r = call(a, "place", bad[1], bad[2], bad[3])
		expect(r and not r.ok and r.why ~= nil and L(sa) == 5000 and sa.acct.mm.ord == nil, "잘못된 값은 받지 않는다")
	end
	expect(call(a, "nope").ok == false, "모르는 일은 받지 않는다")
	expect(call(a, "take").why == M2.WHY.none, "주문이 없으면 받을 것도 없다")
	-- 정책 스위치
	local was = Cash.RULES.market.paidPolicy
	sa.policy = { IsPaidItemTradingAllowed = false }
	expect(was == false and call(a, "view").ok, "지금은 유료 거래가 막힌 계정에도 연다(2026-11-11 사용자 결정 · 경매장 · 선물과 같다)")
	Cash.RULES.market.paidPolicy = true
	expect(call(a, "view").why == M2.WHY.policy and call(a, "place", "b", 10, 1).why == M2.WHY.policy, "스위치를 켜면 그 계정은 막힌다")
	Cash.RULES.market.paidPolicy = was
	sa.policy = nil
end

do -- 걸고 · 일부 거래되고 · 그만두고 받는다
	local r = call(a, "place", "b", 100, 10)
	expect(r.ok and r.say.k == "placed" and L(sa) == 4000 and r.ord.state == "open" and r.ord.n == 10 and disk[8801].mm.ord.n == 10 and disk[8801].bm.luna == 4000, "사기 주문: 1,000루나를 맡기고 저장한 뒤 건다")
	expect(call(a, "place", "b", 100, 1).why == M2.WHY.have, "한 번에 주문 하나")
	table.clear(fired)
	r = call(b, "place", "s", 90, 4)
	expect(r.ok and L(sb) == 396 and sb.hero.money == 96 * UNIT and sb.acct.mm.ord == nil and r.ord == nil, "파는 사람은 걸려 있던 100에 넷을 팔고 400 - 4 = 396루나를 바로 받는다")
	expect(#boards.moon1.list == 1, "끝난 줄은 장부에서 지운다")
	local told = nil
	for _, f in fired do
		if f[1] == "MoonFill" then
			told = f
		end
	end
	expect(told and told[2] == a and told[3].s == "b" and told[3].q == 4, "걸어 둔 사람에게 바로 알린다")
	r = call(a, "view", true)
	expect(r.ord.done == 4 and r.ord.money == 4 * UNIT and r.ord.luna == 600, "주문의 모습: 10 중 4")
	r = call(a, "take", "남의번호")
	expect(r.why == M2.WHY.none and sa.acct.mm.ord ~= nil, "다른 번호로는 끝나지 않는다")
	r = call(a, "take", sa.acct.mm.ord.id)
	expect(M2.say(r.say) == "달돈 4000만을 샀다(낸 루나 400) · 남은 것을 돌려받았다", "받은 것의 글 — " .. M2.say(r.say))
	expect(r.ok and L(sa) == 4600 and sa.hero.money == 4 * UNIT and sa.acct.mm.ord == nil and #boards.moon1.list == 0, "그만두고 받기: 달돈 넷 + 남은 600루나")
	expect(r.log[#r.log].q == 4 and r.log[#r.log].l == 400 and sb.acct.mm.log[1].f == 4, "내 거래에 남는다")
	expect(disk[8801].bm.luna == 4600 and disk[8801].mm.ord == nil, "바로 저장한다")
	local keys = {}
	for _, e in sa.acct.bm.log do
		table.insert(keys, ("%s%+d=%d"):format(e.k, e.d, e.l))
	end
	expect(table.concat(keys, " ") == "mm_buy-1000=4000 mm_back+600=4600", "루나의 흐름이 결제의 기록에 남는다 — " .. table.concat(keys, " "))
end

do -- 저장하지 못하면 주문하지 않는다
	fail.save = true
	local r = call(a, "place", "b", 100, 5)
	fail.save = false
	expect(r.why == M2.WHY.save and L(sa) == 4600 and sa.acct.mm.ord == nil and #boards.moon1.list == 0, "저장하지 못했으면 루나를 그대로 두고 장부에 넣지 않는다")
	-- 저장소가 답하지 않는다: 적히지 않았다
	fail.update = "before"
	r = call(a, "place", "b", 100, 5)
	fail.update = false
	expect(r.why == M2.WHY.unsure and L(sa) == 4100 and sa.acct.mm.ord ~= nil, "적혔는지 모르면 맡긴 채로 둔다")
	r = call(a, "view", true)
	expect(r.ord.state == "back", "장부에 없다 → 돌려받는다")
	r = call(a, "take")
	expect(r.ok and L(sa) == 4600 and sa.acct.mm.ord == nil and #boards.moon1.list == 1 and boards.moon1.list[1].c == 1, "모두 돌려받고, 늦게 닿을 넣기를 막는 닫힌 줄을 남긴다")
	-- 써 놓고 답하지 않는다
	fail.update = "after"
	r = call(a, "place", "b", 100, 5)
	fail.update = false
	expect(r.ok and L(sa) == 4100 and r.ord.state == "open", "써 놓고 답이 없으면 다시 읽어 확인한다")
	-- 끝내다가 저장하지 못한다: 닫힌 채로 남고 한 번만 받는다
	call(b, "place", "s", 100, 2)
	fail.save = true
	r = call(a, "take")
	fail.save = false
	expect(r.ok and L(sa) == 4400 and sa.hero.money == 6 * UNIT and #boards.moon1.list > 0, "저장하지 못했으면 장부의 줄을 지우지 않는다")
	a, sa = rejoin(a, "달가람", true) -- 저장하기 전에 꺼졌다: 맡긴 것이 되살아난다
	expect(L(sa) == 4100 and sa.hero.money == 4 * UNIT and sa.acct.mm.ord ~= nil, "꺼지기 전의 저장으로 돌아간다")
	r = call(a, "view", true)
	expect(r.ord.state == "ended" and r.ord.done == 2, "닫힌 주문으로 보인다")
	r = call(a, "take")
	expect(L(sa) == 4400 and sa.hero.money == 6 * UNIT and sa.acct.mm.ord == nil, "다음 접속에서 같은 셈으로 한 번만 받는다")
	-- 줄을 지우는 것만 실패했다: 다음 접속이 치운다
	call(a, "place", "b", 50, 1)
	fail.update = "settle"
	call(a, "take")
	fail.update = false
	expect(L(sa) == 4400 and #boards.moon1.list == 1, "받았는데 줄이 남았다")
	a, sa = rejoin(a, "달가람")
	call(a, "view", true)
	expect(#boards.moon1.list == 0 and L(sa) == 4400 and sa.acct.mm.ord == nil, "다음 접속에서 남은 줄을 치운다(다시 주지 않는다)")
end

do -- 이 기능이 없던 서버가 계정을 저장해 맡긴 것이 지워졌다 → 되찾는다
	call(a, "place", "b", 100, 5)
	expect(L(sa) == 3900, "500루나를 맡겼다")
	World.removePlayer(a)
	disk[8801].mm = nil
	MM.reset()
	a, sa = join(8801, "달가람")
	expect(sa.acct.mm.ord == nil, "계정에는 맡긴 것이 없다")
	local r = call(a, "place", "b", 10, 1)
	expect(r.why == M2.WHY.have and L(sa) == 3900 and sa.acct.mm.ord.n == 5, "주문하려 해도 먼저 되찾는다")
	r = call(a, "take")
	expect(r.ok and L(sa) == 4400, "되찾아 모두 돌려받는다")
	r = call(a, "place", "b", 10, 1)
	expect(r.ok and string.match(sa.acct.mm.ord.id, "_(%d+)$") ~= "1", "번호의 차례가 되찾은 것 뒤로 이어진다")
	call(a, "take")
end

do -- 기간이 끝났다 · 하루의 수 · 루나의 끝 · 접속의 알림
	call(b, "place", "s", 200, 3)
	expect(sb.hero.money == (100 - 4 - 2 - 3) * UNIT, "세 묶음을 맡겼다")
	clock.now += 8 * DAY
	MM.reset()
	local r = call(a, "place", "b", 300, 1)
	expect(r.ok and r.ord.state == "open", "기간이 끝난 주문과는 거래되지 않는다")
	call(a, "take")
	table.clear(fired)
	b, sb = rejoin(b, "달나래")
	advance(12)
	local told = false
	for _, f in fired do
		told = told or (f[1] == "MoonFill" and f[2] == b and f[3].ready == true)
	end
	expect(told, "들어온 뒤 받을 것이 있으면 알린다")
	r = call(b, "view", true)
	expect(r.ord.state == "ended" and r.ord.money == 3 * UNIT, "기간이 끝났다 — 돌려받을 것 3묶음")
	r = call(b, "take")
	expect(r.ok and r.say.k == "back" and sb.hero.money == 94 * UNIT, "모두 돌려받는다")
	expect(sa.acct.mm.dn == 1, "오늘 넣은 수를 센다")
	sa.acct.mm.dn = D.perDay
	r = call(a, "place", "b", 10, 1)
	expect(not r.ok and L(sa) == 4400, ("하루의 수를 넘으면 받지 않는다 — %s · %d · %s"):format(tostring(r.why), L(sa), tostring(sa.acct.mm.dn)))
	sa.acct.mm.dn = 0
	-- 루나가 끝까지 찼다: 받지 못하고 그대로 남는다
	call(a, "place", "b", 100, 2)
	sb.acct.bm.luna = 0
	call(b, "place", "s", 300, 1)
	sb.acct.bm.luna = Cash.LUNA_MAX
	set(sa, L(sa) + 1000, sa.hero.money)
	call(a, "take")
	call(a, "place", "b", 300, 1)
	r = call(b, "take")
	expect(r.why == M2.WHY.lunaMax and sb.acct.mm.ord ~= nil and L(sb) == Cash.LUNA_MAX, "루나를 더 받을 수 없으면 그대로 둔다")
	sb.acct.bm.luna = 0
	r = call(b, "take")
	expect(r.ok and L(sb) == 297, "루나를 쓴 뒤에 받는다")
end

do -- 다른 서버의 사람에게는 메시지로
	table.clear(published)
	boards.moon1 = nil
	MM.reset()
	local list = {}
	for i = 1, 20 do
		local r = M2.newRow(("%d_1_1"):format(9000 + i), 9000 + i, "s", 10, 1, os.time())
		table.insert(list, r)
	end
	boards.moon1 = json({ v = 1, list = list, log = {}, days = {}, bad = {} })
	set(sa, 1000, 0)
	sa.acct.mm.ord = nil
	local r = call(a, "place", "b", 10, 20)
	advance(1)
	expect(r.ok and L(sa) == 800 and sa.hero.money == 20 * UNIT, "스무 사람의 것을 한꺼번에 산다")
	local n = 0
	for _, m in published do
		if m[1] == "LuneMoon" then
			n += #m[2]
		end
	end
	expect(n == 20 and #published == 2, "다른 서버의 스무 사람에게 메시지 둘로 알린다")
end

do -- 닫아 두었을 때(2026-12-24 사용자: "비활성화해 접근불가능하게"): 요청을 직접 보내도 아무 일도 없다
	M2.DATA.on = false
	set(sa, 5000, 50 * UNIT)
	local before, row0 = saves, json(boards.moon1)
	for _, q in { { "view", true }, { "place", "b", 100, 5 }, { "place", "s", 100, 5 }, { "take" } } do
		local r = call(a, q[1], q[2], q[3], q[4])
		expect(r and r.ok == false and r.why == M2.WHY.off and r.view == nil and r.ord == nil, "닫혀 있으면 거절한다: " .. q[1])
	end
	expect(L(sa) == 5000 and sa.hero.money == 50 * UNIT and sa.acct.mm.ord == nil and saves == before and #boards.moon1.list == #row0.list, "루나 · 달돈 · 장부가 그대로다")
	M2.DATA.on = true
	expect(call(a, "view", true).ok, "스위치를 켜면 바로 열린다")
end
