-- 1대1 교환의 서버(2026-12-24 S853 사용자: "1대1 거래 교환도 만들어야하는데") — 신청 · 수락 · 올리기 · 확정 · 바꾸기.
--  셈 = shared/lune/sim/trade.luau · 값과 글 = 공방 js/lune/design/trade.js · 창 = client/lune/ui/tradeWindow.luau · 통로 = Net "Trade"(부탁) · "TradeAsk"(신청) · "TradeView"(두 사람의 창)
--  world.luau가 처음 읽힐 때 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onTrade · Ops.tick(1초마다 — World.stepSession).
--
--  계정은 저장소의 칸이 저마다 달라 둘을 한 번에 적을 수 없다. 물건 · 달돈이 둘이 되거나 사라지지 않게 하는 차례(바꾸지 말 것 — 시험 317이 하나씩 일부러 고장을 내서 본다):
--   ① 두 가방에서 올린 것을 뺀다 → 저마다 계정의 「끝나지 않은 교환」(acct.tr.out = 준 것 · 받을 것)에 적는다
--   ② 두 계정을 저장한다(하나라도 못 하면 둘 다 제 것을 돌려받는다)
--   ③ 저장소의 작은 기록 하나에 「이루어졌다」를 적는다(Trade.txDone) — 이 한 번이 교환이 이루어지는 순간이다
--   ④ 두 사람에게 받을 것을 넣고 out을 지운다 → 두 계정을 저장한다
--  어디서 서버가 꺼져도 out이 남아 있으면 다음에 들어올 때(tick → settle) 그 기록을 보고 매듭짓는다: 「이루어졌다」면 받을 것을 · 비어 있으면 「없던 일」을 적고(그 뒤로는 이루어질 수 없다) 준 것을 돌려받는다.
--   두 사람이 언제 따로 들어와도 같은 기록을 보므로 답이 갈리지 않는다. 기록은 지우지 않는다(작다 — 계정을 옛 저장으로 되돌려도 같은 답이 나온다).
--  처리하는 동안 두 사람의 s.marketBusy를 세운다(나가는 저장이 기다린다 · 경매장과 겹치지 않는다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Trade = require(lune.sim.trade)
local Market = require(lune.sim.market)
local Items = require(lune.sim.items)
local Cash = require(lune.sim.cash) -- (유료 아이템 거래의 스위치 — 경매장과 같은 BM_RULES.market.paidPolicy)
local Town = require(lune.sim.town)
local Format = require(lune.ui.format)
local Admin = require(script.Parent.admin)
local Store = require(script.Parent.store)

local Ops = {}
local World: any
local byUser, fire, heldSave, isBot, moneyMoved, saveNow, saveSoon, sendBag, sessions
local D, W, WHY = Trade.DATA, Trade.WORDS, Trade.WHY

local asks = {} -- [신청을 받은 사람의 번호] = { from = 신청한 세션, at = World.now }

-- 지금 교환할 수 있는 상태인가 → 안 되는 까닭(되면 nil)
local function shut(s): string?
	local h = s.hero
	if s.guest then
		return WHY.guest
	elseif not h or not s.acct or not s.acct.tr or s.leaving or s.loading or sessions[s.player] ~= s then
		return WHY.gone
	elseif s.shop or s.voyage or not Town.is(s.scene) then
		return WHY.town
	elseif not h.alive or h.inCheck or h.inCine then
		return WHY.state
	elseif s.acct.tr.out or s.acct.tr.raw ~= nil then
		return WHY.pending
	end
	return nil
end

-- 로블록스 정책(PolicyService — 경매장의 TradeLock과 같은 규칙): 뽑기 제한 계정은 상자 결과물을 주지도 받지도 못한다 · 유료 아이템은 스위치(지금 꺼짐 — 2026-11-11 사용자 결정 「모두 열기」)
local function banned(s, g: string): boolean
	local def = Items.goods(g)
	if not def or typeof(s.policy) ~= "table" then
		return false
	elseif def.random == true and s.policy.ArePaidRandomItemsRestricted == true then
		return true
	end
	local r = Cash.RULES.market
	return r ~= nil and r.paidPolicy == true and (def.paid == true or def.kind == "reroll") and s.policy.IsPaidItemTradingAllowed == false
end

local function otherOf(t, s)
	return if t.a == s then t.b else t.a
end

-- ---------- 두 사람의 창 ----------
local function side(t, s, own: boolean)
	local o = t.offer[s]
	local items = {}
	for i, e in o.items do
		items[i] = { row = e.row, id = if own then e.id else nil }
	end
	return { items = items, m = o.m, ok = t.ok[s] == true }
end
local function show(t)
	for _, s in { t.a, t.b } do
		local o = otherOf(t, s)
		if s.hero and o.hero then
			fire("TradeView", s.player, {
				rev = t.rev, lock = math.max(0, t.lockAt - World.now), run = t.run == true,
				with = { id = o.player.UserId, name = o.name, level = o.hero.level },
				me = side(t, s, true), you = side(t, o, false),
			})
		end
	end
end
-- 무엇이든 바뀌었다: 두 사람의 확정이 풀리고 lock초 동안 다시 확정할 수 없다
local function bump(t)
	t.rev += 1
	t.ok = {}
	t.lockAt = World.now + D.lock
	show(t)
end
-- 끝낸다. note = 두 사람에게 보일 글(표 { [세션] = 글 }면 저마다) · done = 이루어졌다
local function close(t, note: any, done: boolean?)
	for _, s in { t.a, t.b } do
		if s.trade == t then
			s.trade = nil
		end
		if sessions[s.player] == s then
			fire("TradeView", s.player, { closed = true, done = done == true or nil, why = if typeof(note) == "table" then note[s] else note })
		end
	end
end

local function start(a, b)
	asks[a.player.UserId], asks[b.player.UserId] = nil, nil
	for _, q in { { a, b }, { b, a } } do -- (받았다: 끝난 뒤 다시 신청할 때 기다리지 않는다)
		if q[1].tradeSent then
			q[1].tradeSent[q[2].player.UserId] = nil
		end
	end
	fire("TradeAsk", a.player, { from = false })
	fire("TradeAsk", b.player, { from = false })
	local t = { a = a, b = b, offer = { [a] = Trade.newOffer(), [b] = Trade.newOffer() }, ok = {}, rev = 1, lockAt = World.now }
	a.trade, b.trade = t, t
	show(t)
end

-- ---------- 넣기 ----------
-- 줄들과 달돈을 가방에 넣는다. 그 사이에 가방이 찼으면 경매장 「완료」에 맡긴다(거기서 「수령」) → 맡긴 것이 있는가
local function put(s, pack, now: number): boolean
	local held = false
	for _, row in pack.it do
		if not Trade.give(s.hero, row) then
			local book = s.acct.market
			book.list["h_" .. Market.nextToken(book, now)] = { hold = true, it = row, p = 0, t = now, e = now }
			held = true
		end
	end
	s.hero.money += pack.m
	return held
end
-- 끝나지 않은 교환을 매듭짓는다: done = 받을 것을 · 아니면 준 것을 넣는다 → 경매장에 맡긴 것이 있는가
local function finish(s, done: boolean, now: number): boolean
	local book = s.acct.tr
	local p = book.out
	local before = s.hero.money
	local held = put(s, if done then p.get else p.give, now)
	book.out = nil
	if done then
		Trade.note(book, p)
	end
	moneyMoved(s, "Trade", if done then "get" else "back", s.hero.money - before)
	return held
end

-- 저장소의 기록을 본다(비어 있으면 「없던 일」을 적는다) → "done" · "void" · nil(저장소가 답하지 않는다)
local function decide(id: string, now: number): string?
	local wrote, st = Store.marketUpdate(Trade.key(id), function(old)
		return Trade.txVoid(old, now)
	end)
	return if wrote then st else nil
end

-- 바꾼다(둘 다 확정했다)
local function run(t)
	local a, b = t.a, t.b
	local now = os.time()
	-- 마지막으로 본다: 두 사람의 상태 · 올린 것이 가방에 그대로인가 · 받을 자리
	for _, s in { a, b } do
		if shut(s) then
			return close(t, WHY.other)
		end
	end
	if a.scene ~= b.scene then
		return close(t, WHY.gone)
	elseif a.marketBusy or b.marketBusy or World.lunaHeld(a) or World.lunaHeld(b) then
		t.ok = {}
		show(t)
		return WHY.busy
	end
	local fineA, fineB = Trade.check(a.hero, t.offer[a]), Trade.check(b.hero, t.offer[b])
	if not fineA or not fineB then
		bump(t)
		return WHY.moved
	end
	local oa, ob = t.offer[a], t.offer[b]
	local took, full = Trade.takeBoth(a.hero, oa, b.hero, ob)
	if not took then
		bump(t)
		return if full == "a" then { [a] = WHY.bagMine, [b] = WHY.bagOther } elseif full == "b" then { [a] = WHY.bagOther, [b] = WHY.bagMine } else WHY.moved
	end
	-- ① 계정에 적는다
	local id = Trade.nextId(a.acct.tr, a.player.UserId, now)
	a.acct.tr.out = Trade.pending(id, b.player.UserId, b.name, now, oa, ob)
	b.acct.tr.out = Trade.pending(id, a.player.UserId, a.name, now, ob, oa)
	moneyMoved(a, "Trade", "give", -oa.m)
	moneyMoved(b, "Trade", "give", -ob.m)
	t.run = true
	a.marketBusy, b.marketBusy = true, true
	show(t)
	local note, done: any = nil, false
	local fine, err = heldSave(function()
		-- ② 두 계정을 저장한다
		if not saveNow(a) or not saveNow(b) then
			finish(a, false, now)
			finish(b, false, now)
			saveSoon(a)
			saveSoon(b)
			note = WHY.save
			return
		end
		-- ③ 이루어졌다고 적는다
		local ua, ub = a.player.UserId, b.player.UserId
		local wrote, st = Store.marketUpdate(Trade.key(id), function(old)
			return Trade.txDone(old, ua, ub, now)
		end)
		if not wrote then
			st = decide(id, now) -- 답이 없었다: 적혔으면 「이루어졌다」 · 안 적혔으면 「없던 일」이 된다
		end
		if not st then
			note = W.later -- 그래도 답이 없다: 맡긴 채로 둔다(tick이 retry초마다 다시 본다 — 어느 쪽인지 모르는 채 돌려주면 물건이 둘이 될 수 있다)
			a.tradeNext, b.tradeNext = World.now + D.retry, World.now + D.retry
			return
		end
		-- ④ 넣고 저장한다
		done = st == "done"
		local heldA, heldB = finish(a, done, now), finish(b, done, now)
		note = if done then { [a] = if heldA then W.doneHeld else W.done, [b] = if heldB then W.doneHeld else W.done } else WHY.save
		for _, s in { a, b } do
			if not saveNow(s) then
				saveSoon(s) -- (저장 전에 꺼지면 다음에 들어올 때 같은 기록을 보고 같은 셈을 다시 한다)
			end
		end
		if done then
			print(("[lune] 교환 %s: %d → %d 물건 %d · 달돈 %d / %d → %d 물건 %d · 달돈 %d"):format(id, ua, ub, #oa.items, oa.m, ub, ua, #ob.items, ob.m))
		end
	end)
	a.marketBusy, b.marketBusy = nil, nil
	t.run = nil
	if not fine then
		warn("[lune] 교환을 처리하다 오류: " .. tostring(err))
		note = W.later
		a.tradeNext, b.tradeNext = World.now + D.retry, World.now + D.retry
	end
	for _, s in { a, b } do
		if s.hero and sessions[s.player] == s then
			sendBag(s)
		end
	end
	close(t, note, done)
	return nil
end

-- 끝나지 않은 교환이 계정에 남아 있다(서버가 꺼졌다 · 저장소가 답하지 않았다): 기록을 보고 매듭짓는다
local function settle(s)
	local p = s.acct.tr.out
	local now = os.time()
	s.marketBusy = true
	local note = nil
	local fine, err = heldSave(function()
		local st = decide(p.id, now)
		if not st or not s.hero or s.acct.tr.out ~= p then
			return
		end
		local held = finish(s, st == "done", now)
		note = if st ~= "done" then W.back elseif held then W.doneHeld else W.done
		if not saveNow(s) then
			saveSoon(s)
		end
	end)
	s.marketBusy = nil
	if not fine then
		warn("[lune] 남은 교환을 매듭짓다 오류: " .. tostring(err))
	end
	if note and s.hero and sessions[s.player] == s then
		sendBag(s)
		fire("TradeView", s.player, { closed = true, done = note ~= W.back or nil, why = note })
	end
end

-- 1초마다(사람마다)
function Ops.tick(s)
	if not s.acct or not s.acct.tr then
		return
	end
	local uid = s.player.UserId
	local q = asks[uid]
	if q and (World.now - q.at > D.askLife or sessions[q.from.player] ~= q.from) then
		asks[uid] = nil
		fire("TradeAsk", s.player, { from = false })
	end
	local t = s.trade
	if t then
		if not t.run then
			local o = otherOf(t, s)
			if shut(s) or shut(o) or s.scene ~= o.scene or o.trade ~= t then
				close(t, W.stopped)
			end
		end
	elseif s.acct.tr.out and not s.marketBusy and (s.tradeNext or 0) <= World.now then
		s.tradeNext = World.now + D.retry
		task.spawn(settle, s)
	end
end

-- Net "Trade" → { ok, why, msg }
function Ops.onTrade(player, action: string, a: any, b: any, c: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local uid = player.UserId
	local function reply(ok: boolean, why: string?, msg: string?)
		return { ok = ok, why = why, msg = msg }
	end
	if action == "ask" then
		-- 신청(a = 그 사람의 번호)
		local o = if typeof(a) == "number" then byUser[a] else nil
		local no = shut(s)
		if not D.on and not Admin.is(player) then
			return reply(false, WHY.off)
		elseif no then
			return reply(false, no)
		elseif s.trade then
			return reply(false, WHY.trading)
		elseif not o or o == s or not o.hero or o.scene ~= s.scene then
			return reply(false, WHY.gone)
		elseif isBot(o.player) or shut(o) then
			return reply(false, WHY.other)
		elseif o.trade then
			return reply(false, WHY.otherBusy)
		end
		local back = asks[uid]
		if back and back.from == o then -- 서로 신청했다: 바로 시작한다
			start(o, s)
			return reply(true)
		end
		s.tradeSent = s.tradeSent or {}
		if (s.tradeSent[a] or 0) > World.now then
			return reply(false, WHY.soon)
		elseif asks[a] and World.now - asks[a].at <= D.askLife then
			return reply(false, WHY.otherBusy)
		end
		s.tradeSent[a] = World.now + D.resend
		asks[a] = { from = s, at = World.now }
		fire("TradeAsk", o.player, { from = uid, name = s.name, level = s.hero.level })
		return reply(true, nil, Format.fill(W.sent, { name = o.name }))
	elseif action == "answer" then
		-- 수락 · 거절
		local q = asks[uid]
		asks[uid] = nil
		fire("TradeAsk", player, { from = false })
		local o = q and q.from
		if not o or sessions[o.player] ~= o or World.now - q.at > D.askLife then
			return reply(false, WHY.noAsk)
		end
		if a ~= "accept" then
			o.tradeSent = o.tradeSent or {}
			o.tradeSent[uid] = World.now + D.again
			fire("TradeView", o.player, { closed = true, why = Format.fill(W.declined, { name = s.name }) })
			return reply(true)
		end
		local no = shut(s)
		if no then
			return reply(false, no)
		elseif s.trade then
			return reply(false, WHY.trading)
		elseif o.trade then
			return reply(false, WHY.otherBusy)
		elseif shut(o) then
			return reply(false, WHY.other)
		elseif o.scene ~= s.scene then
			return reply(false, WHY.gone)
		end
		start(o, s)
		return reply(true)
	end

	local t = s.trade
	if not t then
		return reply(false, W.stopped)
	elseif t.run then
		return reply(false, WHY.busy)
	end
	local offer = t.offer[s]
	if action == "close" then
		close(t, W.stopped)
		return reply(true)
	elseif action == "put" then
		local held = (a == "use" or a == "etc") and typeof(b) == "number" and s.hero[a][b]
		if held and (banned(s, held.item) or banned(otherOf(t, s), held.item)) then
			return reply(false, WHY.policy)
		end
		local ok, why = Trade.put(s.hero, offer, a, b, c)
		if ok then
			bump(t)
		end
		return reply(ok, why)
	elseif action == "pull" then
		if not Trade.whole(a, 1, #offer.items) then
			return reply(false, WHY.item)
		end
		table.remove(offer.items, a)
		bump(t)
		return reply(true)
	elseif action == "money" then
		if not Trade.whole(a, 0, math.max(0, s.hero.money)) then
			return reply(false, WHY.money)
		elseif a ~= offer.m then
			offer.m = a
			bump(t)
		end
		return reply(true)
	elseif action == "unok" then
		if t.ok[s] then
			t.ok[s] = nil
			show(t)
		end
		return reply(true)
	elseif action == "ok" then
		-- 확정(a = 본 창의 차례 — 그 사이에 바뀌었으면 받지 않는다)
		if a ~= t.rev or World.now < t.lockAt then
			return reply(false, WHY.wait)
		elseif Trade.isEmpty(t.offer[t.a]) and Trade.isEmpty(t.offer[t.b]) then
			return reply(false, WHY.empty)
		elseif not Trade.check(s.hero, offer) then
			bump(t)
			return reply(false, WHY.moved)
		end
		t.ok[s] = true
		if not t.ok[otherOf(t, s)] then
			show(t)
			return reply(true)
		end
		local why = run(t)
		local o = otherOf(t, s)
		if why and s.trade == t and o.hero then -- 바꾸지 못했고 창은 그대로다: 상대에게도 까닭을 알린다
			fire("TradeView", o.player, { note = if typeof(why) == "table" then why[o] else why })
		end
		return reply(why == nil, if typeof(why) == "table" then why[s] else why)
	end
	return reply(false, WHY.off)
end

function Ops.reset() -- (시험)
	table.clear(asks)
end

function Ops.install(w, d)
	World = w
	byUser, fire, heldSave, isBot, moneyMoved, saveNow, saveSoon, sendBag, sessions = d.byUser, d.fire, d.heldSave, d.isBot, d.moneyMoved, d.saveNow, d.saveSoon, d.sendBag, d.sessions
	for _, name in { "byUser", "fire", "heldSave", "isBot", "moneyMoved", "saveNow", "saveSoon", "sendBag", "sessions" } do
		assert(d[name] ~= nil, "tradeOps: world.luau did not pass " .. name)
	end
	return Ops
end

return Ops
