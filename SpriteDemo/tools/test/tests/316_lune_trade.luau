-- 1대1 교환의 규칙(2026-12-24 S853 사용자: "1대1 거래 교환도 만들어야하는데" — sim/trade.luau · server modules/tradeOps.luau · 마구 하기는 317)
--  ① 신청: 마을 · 같은 맵 · 열려 있을 때(닫혀 있으면 관리자만) · 되풀이 · 거절 · 서로 신청하면 바로 시작
--  ② 올리기: 경매장에 올릴 수 있는 것만(교환 불가 · 잠근 것 · 부서진 것 · 퀘스트 물건 · 숨김 직업의 무기는 안 된다) · 수 · 아홉 칸 · 달돈
--  ③ 확정: 본 것에만 · 바뀌면 둘 다 풀리고 2초 · 둘 다 확정하면 바뀐다 · 수수료 5% · 두 사람의 기록
--  ④ 올린 물건을 그 사이에 강화 · 잠금 · 판매하면 바뀌지 않는다 · 가방이 모자라면 바뀌지 않는다(두 가방 그대로)
--  ⑤ 마을을 나가거나 나가 버리면 취소 — 물건은 처음부터 가방에 있다
--  ⑥ 꺼진 서버의 「이루어졌다」가 뒤늦게 닿아도, 먼저 들어온 사람이 돌려받았으면 상대도 돌려받는다
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...) table.insert(sent, { name = name, player = player, args = { ... } }) end,
	OnServer = function(name, fn) handlers[name] = fn end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local function json(v)
	if typeof(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = json(x)
	end
	return out
end
local disk, names, boards = {}, {}, {}
local hold = nil :: any -- (⑥: 이 함수가 있으면 「이루어졌다」를 적지 않고 여기 넘긴다)
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return json(disk[id]) end,
	saveAccount = function(id, data) disk[id] = json(data) return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function(key) return true, json(boards[key]) end,
	marketUpdate = function(key, fn)
		if hold then
			return hold(key, fn)
		end
		local new, a, b = fn(json(boards[key]))
		if new ~= nil then
			boards[key] = json(new)
		end
		return true, a, b, json(boards[key])
	end,
	friendRead = function() return true, nil end,
	friendUpdate = function(_, fn) local new = fn(nil) return true, nil, nil, new end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Ops = req("ServerScriptService/server/lune/modules/tradeOps")
local Trade = req("ReplicatedStorage/shared/lune/sim/trade")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local PACKETS = req("ReplicatedStorage/shared/lune/net/packets")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local D, W, WHY = Trade.DATA, Trade.WORDS, Trade.WHY
local TOWN = SCENES.start
World.start()
expect(D.on == false, "아직 모두에게 열지 않았다(사용자가 확인한 뒤 연다 — design/trade.js의 on)")
expect(PACKETS.Trade ~= nil and PACKETS.TradeAsk ~= nil and PACKETS.TradeView ~= nil, "통로 셋")

local function player(uid)
	return { UserId = uid, Name = "u" .. uid, DisplayName = "u" .. uid, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
end
local function join(uid, name, cls)
	local p = player(uid)
	local r = handlers.Ready(p)
	local have = r and r.select and r.select.chars[1]
	local cid = if have then have.id else handlers.Chars(p, "create", name, cls).id
	handlers.Chars(p, "enter", cid)
	World.jump(p, TOWN)
	local s = World.session(p)
	s.loading = nil
	return p, s
end
local function last(name, p)
	for i = #sent, 1, -1 do
		if sent[i].name == name and sent[i].player == p then
			return sent[i].args[1]
		end
	end
	return nil
end
local function trade(p, ...)
	return handlers.Trade(p, ...)
end
local function wait(sec: number)
	World.now += sec
end
local pa, a = join(31601, "하나", "axion")
local pb, b = join(31602, "두울", "riven")
local pc, c = join(31603, "세엣", "mooni")
for _, s in { a, b, c } do
	s.hero.level, s.hero.money = 100, 1000000
	for i = 1, Bag.size(s.hero) do
		s.hero.gear[i], s.hero.use[i], s.hero.etc[i] = false, false, false
	end
end
local function gear(s, slot, stage, q, who)
	local it = Items.make(slot, stage, q, who)
	expect(Bag.add(s.hero, it) ~= nil, "장비를 넣는다")
	local _, _, at = Bag.find(s.hero, it.id)
	return it, at
end

-- ① 신청
expect(trade(pa, "ask", pb.UserId).why == WHY.off, "닫혀 있으면 신청할 수 없다")
D.on = true
World.jump(pc, "hunt")
c.loading = nil
expect(trade(pc, "ask", pa.UserId).why == WHY.town, "마을 밖에서는 안 된다")
expect(trade(pa, "ask", pc.UserId).why == WHY.gone, "다른 맵의 사람에게는 안 된다")
expect(trade(pa, "ask", pa.UserId).why == WHY.gone and trade(pa, "ask", 5).why == WHY.gone and trade(pa, "ask", "x").why == WHY.gone, "나 · 없는 사람 · 번호가 아닌 것")
World.jump(pc, TOWN)
c.loading = nil
local r = trade(pa, "ask", pb.UserId)
expect(r.ok and string.find(r.msg, "두울", 1, true) ~= nil, "신청했다는 글 — " .. tostring(r.msg))
local q = last("TradeAsk", pb)
expect(q and q.from == pa.UserId and q.name == "하나" and q.level == 100, "받은 사람에게 묻는다(이름 · 레벨)")
expect(trade(pa, "ask", pb.UserId).why == WHY.soon, "곧바로 되풀이하지 못한다")
expect(trade(pc, "ask", pb.UserId).why == WHY.otherBusy, "신청 하나에 답하는 동안 다른 신청은 뜨지 않는다")
expect(trade(pb, "answer", "decline").ok, "거절")
expect(last("TradeView", pa).closed and string.find(last("TradeView", pa).why, "두울", 1, true) ~= nil, "신청한 사람에게 거절을 알린다")
expect(trade(pa, "ask", pb.UserId).why == WHY.soon, "거절한 사람에게 바로 다시 보내지 못한다")
wait(D.again + 1)
expect(trade(pa, "ask", pb.UserId).ok, "10초 뒤에는 다시 보낸다")
wait(D.askLife + 1)
Ops.tick(b)
expect(last("TradeAsk", pb).from == false, "30초가 지나면 상자가 사라진다")
expect(trade(pb, "answer", "accept").why == WHY.noAsk and not a.trade, "사라진 신청은 받을 수 없다")
wait(D.resend)
expect(trade(pa, "ask", pb.UserId).ok and trade(pb, "ask", pa.UserId).ok and a.trade ~= nil and a.trade == b.trade, "서로 신청하면 바로 시작한다")
expect(trade(pc, "ask", pa.UserId).why == WHY.otherBusy, "교환하는 사람에게는 신청할 수 없다")

-- ② 올리기
local hat, hatAt = gear(a, "hat", 100, 3)
local broken, brokenAt = gear(a, "shoes", 100, 3)
broken.broken = true
local nt, ntAt = gear(a, "glove", 100, 3)
nt.nt = true
local bow, bowAt = gear(a, "weapon", 100, 3, "bow")
local axe, axeAt = gear(a, "weapon", 100, 3, "axion")
expect(trade(pa, "put", "gear", brokenAt, 1).why == WHY.item, "부서진 장비")
expect(trade(pa, "put", "gear", ntAt, 1).why == WHY.item, "교환 불가 장비")
expect(trade(pa, "put", "gear", bowAt, 1).why == WHY.item, "숨김 직업의 무기")
hat.lock = true
expect(trade(pa, "put", "gear", hatAt, 1).why == WHY.lock, "잠근 장비")
hat.lock = nil
Bag.give(a.hero, "bm_exp", 50)
Bag.give(a.hero, "bm_exp_nt", 50)
Bag.give(a.hero, "etc_plate", 8)
expect(trade(pa, "put", "use", 2, 1).why == WHY.item, "교환 불가 쿠폰")
expect(trade(pa, "put", "etc", 1, 1).why == WHY.item, "퀘스트 물건")
for _, bad in { 0, -1, 1.5, 51, "3", false } do
	expect(trade(pa, "put", "use", 1, bad).why == WHY.count, "틀린 수 — " .. tostring(bad))
end
expect(trade(pa, "put", "gear", 99, 1).ok == false and trade(pa, "put", "store", 1, 1).ok == false and trade(pa, "put", "use", 9, 1).ok == false, "없는 칸 · 없는 탭 · 빈 칸")
expect(#a.trade.offer[a].items == 0 and a.trade.rev == 1, "안 된 것은 아무것도 바꾸지 않는다")
expect(trade(pa, "put", "gear", hatAt, 1).ok and trade(pa, "put", "gear", hatAt, 1).why == WHY.item, "모자를 올린다(두 번은 안 된다)")
expect(trade(pa, "put", "use", 1, 20).ok and trade(pa, "put", "use", 1, 20).ok, "쿠폰을 스물씩 두 번")
expect(#a.trade.offer[a].items == 2 and a.trade.offer[a].items[2].n == 40, "같은 아이템은 한 칸에 모인다")
expect(trade(pa, "put", "use", 1, 11).why == WHY.count, "가진 것보다 많이는 못 올린다(40 + 11 > 50)")
expect(Bag.count(a.hero, "bm_exp") == 50 and a.hero.gear[hatAt] == hat, "올린 것은 아직 가방에 있다")
for _, bad in { -1, 1000001, 0.5, "5", 0 / 0 } do
	expect(trade(pa, "money", bad).why == WHY.money, "틀린 달돈 — " .. tostring(bad))
end
expect(trade(pa, "money", 100001).ok and a.trade.offer[a].m == 100001, "달돈")
local v = last("TradeView", pb)
expect(#v.you.items == 2 and v.you.items[1].id == nil and v.you.m == 100001 and #v.me.items == 0 and v.with.name == "하나", "상대에게 그대로 보인다(가방의 번호는 보내지 않는다)")
expect(last("TradeView", pa).me.items[1].id == hat.id, "내 것에는 번호가 있다(가방의 칸을 흐리게)")

-- 로블록스 정책: 뽑기 제한 계정이 끼면 상자 결과물은 오가지 못한다(경매장과 같다)
do
	local box = nil
	for _, q in req("ReplicatedStorage/shared/lune/data/items.generated").GOODS do
		if q.random and not q.bound and not q.quest then
			box = q.id
			break
		end
	end
	expect(box ~= nil, "상자 결과물이 있다")
	Bag.give(a.hero, box, 1)
	local at = nil
	for i = 1, Bag.size(a.hero) do
		local st = a.hero.use[i]
		if st and st.item == box then
			at = i
		end
	end
	expect(at ~= nil, "소비 탭에 있다")
	local rev = a.trade.rev
	b.policy = { ArePaidRandomItemsRestricted = true }
	expect(trade(pa, "put", "use", at, 1).why == WHY.policy, "받는 계정이 제한되어 있다")
	a.policy, b.policy = b.policy, { ArePaidRandomItemsRestricted = false }
	expect(trade(pa, "put", "use", at, 1).why == WHY.policy, "주는 계정이 제한되어 있다")
	expect(trade(pa, "put", "use", 1, 1).ok and trade(pa, "pull", 2).ok and trade(pa, "put", "use", 1, 40).ok, "다른 물건은 된다")
	a.policy = nil
	expect(trade(pa, "put", "use", at, 1).ok and trade(pa, "pull", 3).ok and a.trade.rev > rev, "제한이 없으면 오간다")
	Bag.take(a.hero, box, 1)
	v = last("TradeView", pb)
end

-- 아홉 칸
for i = 1, 9 do
	gear(b, "suit", 100, 1 + i % 4)
end
for i = 1, 9 do
	expect(trade(pb, "put", "gear", i, 1).ok, "아홉 칸까지 " .. i)
end
gear(b, "suit", 100, 3)
expect(trade(pb, "put", "gear", 10, 1).why == WHY.slots, "열째는 못 올린다")
for _ = 1, 8 do
	expect(trade(pb, "pull", 1).ok, "내린다")
end
expect(trade(pb, "pull", 5).ok == false and #b.trade.offer[b].items == 1, "없는 칸은 못 내린다")

-- ③ 확정
local t = a.trade
expect(trade(pa, "ok", t.rev).why == WHY.wait, "바뀐 뒤 2초 동안은 확정할 수 없다")
wait(D.lock + 0.1)
expect(trade(pa, "ok", t.rev - 1).why == WHY.wait, "옛 모습에는 확정할 수 없다")
expect(trade(pa, "ok", t.rev).ok and t.ok[a] == true and a.trade == t, "한 사람이 확정했다 — 아직 바뀌지 않는다")
expect(last("TradeView", pb).you.ok == true and last("TradeView", pb).me.ok == false, "상대에게 보인다")
expect(trade(pa, "unok").ok and not t.ok[a], "확정을 푼다")
trade(pa, "ok", t.rev)
expect(trade(pb, "money", 5).ok and not t.ok[a], "상대가 바꾸면 내 확정이 풀린다")
expect(trade(pb, "ok", t.rev).why == WHY.wait, "바꾸자마자 확정할 수 없다(바꿔치기)")
expect(trade(pb, "money", 200000).ok, "상대의 달돈")
wait(D.lock + 0.1)
local mine = t.offer[b].items[1].ref
local tail = #sent
expect(trade(pa, "ok", t.rev).ok and trade(pb, "ok", t.rev).ok, "둘 다 확정했다")
expect(a.trade == nil and b.trade == nil, "끝났다")
expect(a.hero.money == 1000000 - 100001 + 190000 and b.hero.money == 1000000 - 200000 + (100001 - 5000), ("달돈: 수수료 5%%(소수점 아래는 버린다) — %d · %d"):format(a.hero.money, b.hero.money))
expect(Bag.count(a.hero, "bm_exp") == 10 and Bag.count(b.hero, "bm_exp") == 40, "쿠폰 마흔이 갔다")
local function has(s, want): number
	local n = 0
	for i = 1, Bag.size(s.hero) do
		local it = s.hero.gear[i]
		if it and it.slot == want.slot and it.stage == want.stage and it.q == want.q and it.who == want.who then
			n += 1
		end
	end
	return n
end
expect(has(a, hat) == 0 and has(b, hat) == 1 and a.hero.gear[axeAt] == axe, "모자가 갔다 · 올리지 않은 것은 그대로")
expect(has(a, mine) == 1, "상대의 옷이 왔다")
expect(last("TradeView", pa).done and last("TradeView", pa).why == W.done and last("TradeView", pb).done, "두 사람에게 알린다")
local la, lb = a.acct.tr.log[1], b.acct.tr.log[1]
expect(la.id == lb.id and la.u == pb.UserId and la.n == "두울" and lb.u == pa.UserId and #la.give.it == 2 and la.give.m == 100001 and la.get.m == 190000 and lb.get.m == 95001, "두 사람의 기록에 남는다(누구와 · 무엇을 · 얼마)")
expect(disk[pa.UserId].tr.log[1].id == la.id and disk[pa.UserId].tr.out == nil and disk[pb.UserId].tr.out == nil and boards["x_" .. la.id].st == "done", "저장도 끝났다")
expect(a.marketBusy == nil and b.marketBusy == nil, "다른 일을 다시 할 수 있다")

local function begin(p1, p2, s1)
	expect(trade(p1, "ask", p2.UserId).ok, "다시 신청한다")
	expect(trade(p2, "answer", "accept").ok, "수락")
	return s1.trade
end
local function both(tt)
	wait(D.lock + 0.1)
	local r1 = trade(pa, "ok", tt.rev)
	local r2 = trade(pb, "ok", tt.rev)
	return r1, r2
end
-- 빈 교환
t = begin(pa, pb, a)
wait(3)
expect(trade(pa, "ok", t.rev).why == WHY.empty, "둘 다 아무것도 올리지 않았으면 확정할 수 없다")

-- ④ 그 사이에 바뀐 물건
expect(trade(pa, "put", "gear", axeAt, 1).ok, "도끼를 올린다")
axe.star = 5
local r1 = both(t)
expect(r1.why == WHY.moved and #t.offer[a].items == 0 and a.hero.gear[axeAt] == axe, "올린 뒤 강화한 장비는 내려온다")
trade(pa, "put", "gear", axeAt, 1)
wait(3)
trade(pb, "ok", t.rev)
axe.lock = true
r1 = trade(pa, "ok", t.rev)
expect(r1.why == WHY.moved and has(b, axe) == 0, "잠근 것도")
axe.lock = nil
trade(pa, "put", "gear", axeAt, 1)
wait(3)
expect(trade(pa, "ok", t.rev).ok, "내가 확정한 뒤에")
a.hero.gear[axeAt] = false -- (팔았다)
local r2 = trade(pb, "ok", t.rev)
expect(r2.why == WHY.moved and a.trade == t and last("TradeView", pa).note == WHY.moved, "그 물건이 가방에 없으면 바뀌지 않는다 — 두 사람에게 알린다")
a.hero.gear[axeAt] = axe
trade(pa, "money", 777)
a.hero.money = 500
r1 = both(t)
expect(r1.why == WHY.moved and t.offer[a].m == 0, "그 사이에 써 버린 달돈은 내려온다")
a.hero.money = 1000000
-- 가방이 모자란다
trade(pa, "put", "gear", axeAt, 1)
for i = 1, Bag.size(b.hero) do
	if not b.hero.gear[i] then
		b.hero.gear[i] = Items.make("shoes", 1, 1, nil)
		b.hero.gear[i].id = 90000 + i
	end
end
local ma, mb = a.hero.money, b.hero.money
local _, r3 = both(t)
expect(r3.why == WHY.bagMine and last("TradeView", pa).note == WHY.bagOther, "받을 자리가 없으면 바뀌지 않는다 — 누구의 가방인지 저마다 알린다")
expect(a.hero.gear[axeAt] == axe and a.hero.money == ma and b.hero.money == mb and a.trade == t, "두 가방은 그대로다")
-- 하나를 내주면 그 자리에 들어간다
expect(trade(pb, "put", "gear", 1, 1).ok, "나도 하나 올린다")
local g1 = b.hero.gear[1]
r1, r2 = both(t)
expect(r1.ok and r2.ok and has(b, axe) >= 1 and has(a, g1) >= 1, "내준 자리에 들어간다")

-- ⑤ 취소
t = begin(pa, pc, a)
trade(pa, "money", 1000)
World.jump(pc, "hunt")
Ops.tick(a)
expect(a.trade == nil and c.trade == nil and last("TradeView", pa).closed and a.hero.money > 1000, "상대가 마을을 나가면 취소된다")
World.jump(pc, TOWN)
c.loading = nil
wait(60)
t = begin(pc, pa, c)
expect(trade(pa, "close").ok and c.trade == nil and last("TradeView", pc).why == W.stopped, "창을 닫으면 취소된다")
wait(60)
t = begin(pa, pc, a)
World.removePlayer(pc)
Ops.tick(a)
expect(a.trade == nil, "상대가 나가면 취소된다")

-- ⑥ 꺼진 서버의 「이루어졌다」가 뒤늦게 닿는다
for i = 2, Bag.size(b.hero) do
	b.hero.gear[i] = false
end
wait(60)
t = begin(pa, pb, a)
expect(trade(pa, "money", 30000).ok and trade(pb, "money", 4000).ok, "달돈을 올린다")
local a0, b0 = a.hero.money, b.hero.money
local late = nil :: any
hold = function(key, fn)
	late = late or { key = key, fn = fn }
	coroutine.yield() -- (여기서 서버가 꺼졌다)
	error("꺼진 서버가 다시 돌았다")
end
wait(3)
trade(pa, "ok", t.rev)
task.spawn(function()
	trade(pb, "ok", t.rev)
end)
expect(late ~= nil and disk[pa.UserId].tr.out ~= nil and disk[pb.UserId].tr.out ~= nil, "두 계정에 끝나지 않은 교환이 저장된 채 꺼졌다")
hold = nil
local id = disk[pa.UserId].tr.out.id
local function reboot(uid, name, cls) -- (다른 서버에서 다시 들어온다: 저장된 것으로)
	return join(uid, name, cls)
end
local pa2, a2 = reboot(31601, "하나", "axion")
expect(a2 ~= a and a2.acct.tr.out ~= nil and a2.acct.tr.out.id == id and a2.hero.money == a0 - 30000, "다시 들어왔다 — 낸 달돈은 아직 맡겨져 있다")
expect(trade(pa2, "ask", 31602).why == WHY.pending, "정리하기 전에는 다른 교환을 할 수 없다")
Ops.tick(a2)
expect(a2.acct.tr.out == nil and a2.hero.money == a0, "돌려받았다")
expect(last("TradeView", pa2).why == W.back and #a2.acct.tr.log == 2, "알린다 · 이루어진 교환으로 적지 않는다")
expect(boards["x_" .. id].st == "void", "「없던 일」이라고 적었다")
local new, st = late.fn(json(boards[late.key])) -- (이제야 닿는다)
expect(new == nil and st == "void", "뒤늦은 「이루어졌다」는 적히지 않는다")
local pb2, b2 = reboot(31602, "두울", "riven")
Ops.tick(b2)
expect(b2.acct.tr.out == nil and b2.hero.money == b0, "상대도 돌려받는다(둘 다 그대로)")
expect(last("TradeView", pb2).why == W.back, "알린다")
-- 이루어진 뒤 받기 전에 꺼졌다
disk[31601].tr.out = { id = "z1", u = 31602, n = "두울", t = 1, give = { it = {}, m = 10 }, get = { it = { { g = "bm_exp", n = 3 } }, m = 95 } }
boards["x_z1"] = { v = 1, st = "done", t = 1 }
local before = 0
do
	local _, s = reboot(31601, "하나", "axion")
	before = s.hero.money
	local n0 = Bag.count(s.hero, "bm_exp")
	Ops.tick(s)
	expect(s.hero.money == before + 95 and Bag.count(s.hero, "bm_exp") == n0 + 3 and s.acct.tr.out == nil, "이루어진 교환은 받을 것을 받는다")
	Ops.tick(s)
	expect(s.hero.money == before + 95, "두 번 받지 않는다")
end
-- 저장소가 답하지 않는다: 맡긴 채로 두고 나중에 다시
disk[31601].tr.out = { id = "z2", u = 31602, n = "두울", t = 1, give = { it = {}, m = 10 }, get = { it = {}, m = 0 } }
do
	local _, s = reboot(31601, "하나", "axion")
	local m = s.hero.money
	hold = function() return false, nil, nil, nil end
	Ops.tick(s)
	expect(s.acct.tr.out ~= nil and s.hero.money == m, "모르면 건드리지 않는다")
	hold = nil
	Ops.tick(s)
	expect(s.acct.tr.out ~= nil, "바로 되풀이하지 않는다")
	wait(D.retry + 1)
	Ops.tick(s)
	expect(s.acct.tr.out == nil and s.hero.money == m + 10, "20초 뒤에 다시 물어 돌려받는다")
end
-- 모르는 꼴의 것은 버리지 않는다
do
	local odd = { id = "z3", u = 1, n = "x", t = 1, give = { it = { { g = "아직없는것", n = 1 } }, m = 0 }, get = { it = {}, m = 0 } }
	local book = Trade.unpack({ seq = 3, out = odd, log = {} })
	expect(book.out == nil and book.raw == odd and Trade.pack(book).raw == odd and Trade.unpack(Trade.pack(book)).raw == odd, "이 판이 모르는 물건이 든 교환은 그대로 다시 저장한다")
	odd.give.it[1].g = "bm_exp"
	expect(Trade.unpack(Trade.pack(book)).out == odd, "아는 판이 되면 매듭짓는다")
end
