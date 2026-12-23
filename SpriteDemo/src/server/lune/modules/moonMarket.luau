-- 달돈 마켓의 서버 — 루나 ↔ 달돈(2026-12-23 S847 사용자: "메이플 메소마켓같이 루나랑 달돈 호환되게만들자").
--  셈 = shared/lune/sim/moonMarket.luau(주문 · 맞춤 · 받을 것) · 장부 = Store.marketRead / marketUpdate("moon1") · 창 = client/lune/ui/moonMarketWindow.luau · 값과 글 = 공방 js/lune/design/moonMarket.js
--  world.luau가 처음 읽힐 때 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onMoon(Net "MoonMarket") · Ops.listen(서버가 뜰 때) · World.moonJoin(s)(캐릭터로 들어왔을 때).
--
--  루나 · 달돈이 사라지거나 늘지 않게 하는 차례(바꾸지 말 것 — 시험 308이 하나씩 일부러 고장을 내서 본다):
--   넣기   = 루나(사기) · 달돈(팔기)을 뺀다 → 맡긴 것(acct.mm.ord)에 적는다 → **계정을 저장한다**(못 하면 되돌린다) → 장부에 넣는다 → 다 이루어졌으면 바로 끝낸다.
--            저장소가 답하지 않으면 적혔는지 모르니 맡긴 채로 둔다 — 「받기」가 장부와 견준다.
--   끝내기 = 장부의 줄을 닫는다(없으면 닫힌 줄을 남긴다) → 그 줄로 셈해 받는다 · 맡긴 것을 지운다 → **계정을 저장한다** → 저장됐을 때에만 줄을 지운다.
--  처리하는 동안 s.marketBusy(나가는 저장이 기다린다) · s.lunaBusy(다른 캐시 요청이 루나를 건드리지 않는다)를 세운다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local M = require(lune.sim.moonMarket)
local Cash = require(lune.sim.cash)
local Town = require(lune.sim.town)
local Format = require(lune.ui.format)
local Store = require(script.Parent.store)

local Ops = { world = {} }
local World: any
local fire, heldSave, saveNow, saveSoon, sendSelf, sessions
local WHY, D = M.WHY, M.DATA
local BOARD = M.BOARD
local FRESH = 2 -- 「지금의 것」을 달라고 해도 이만큼(초) 안에 읽은 것은 다시 읽지 않는다
local FORCE = 10 -- 새로 고침(저장소를 다시 읽는다)은 한 사람이 이만큼(초)에 한 번
local JOIN = 10 -- 들어온 뒤 받을 것을 알리기까지(초)
local TOPIC = "LuneMoon"

local cache = nil :: any -- { at = 읽은 때(os.clock), doc }
function Ops.reset() -- (시험)
	cache = nil
end
local function keep(doc: any)
	cache = { at = os.clock(), doc = doc }
end
local function read(force: boolean?): (boolean, any)
	local c = cache
	if c and os.clock() - c.at < (if force then FRESH else D.cache) then
		return true, c.doc
	end
	local started = os.clock()
	local ok, doc = Store.marketRead(BOARD, force == true)
	if ok then
		if cache and cache.at > started then -- (읽는 사이에 더 새로운 것 — 우리가 쓰고 받은 것 — 이 들어왔으면 그것)
			return true, cache.doc
		end
		keep(doc)
	end
	return ok, doc
end

-- 산 루나로 하는 거래를 막아야 하는 계정인가(로블록스 PolicyService IsPaidItemTradingAllowed) — 경매장 · 선물과 같은 스위치(설계 BM_RULES.market.paidPolicy: 2026-11-11 사용자 결정 「모두 열기」라 지금은 막지 않는다)
local function locked(s): boolean
	local r = Cash.RULES.market
	return r ~= nil and r.paidPolicy == true and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false
end

-- 내 주문의 모습: { id, s, p, n, done(이루어진 묶음), left(남은 초), state, luna · money(지금 끝내면 받는 것), fee }
local function ordView(s, doc: any, now: number)
	local h = s.acct.mm.ord
	if not h then
		return nil
	end
	local row = M.rowOf(doc, h.id, s.player.UserId)
	local r = M.resolve(h, row)
	return { id = h.id, s = h.s, p = h.p, n = h.n, done = r.filled, left = math.max(0, h.e - now), state = M.stateOf(row, now), luna = r.luna, money = r.money, fee = r.fee, traded = r.traded }
end

-- 접속해서 처음 볼 때 한 번: 이미 받은 닫힌 줄을 치우고, 계정에서 지워진 주문을 되살린다(M.stale · M.orphan). 장부를 읽지 못했으면 다음에 다시
local function settleOld(s, now: number): boolean
	if s.moonSeen then
		return true
	end
	local ok, doc = read(true)
	if not ok then
		return false
	end
	local book, uid = s.acct.mm, s.player.UserId
	local cut = M.stale(doc, uid, book)
	if #cut > 0 then
		local wrote, _, _, after = Store.marketUpdate(BOARD, function(old)
			return M.txSettle(old, cut, uid, now)
		end)
		if wrote then
			keep(after)
			doc = after
		end
	end
	local lost = M.orphan(doc, uid, book)
	if lost then
		M.adopt(book, lost)
		print(("[lune] 달돈 마켓: 계정에서 지워진 주문을 되찾았다(%s %d루나 x %d)"):format(lost.s, lost.p, lost.n))
		if not saveNow(s) then
			saveSoon(s)
		end
	end
	s.moonSeen = true
	return true
end

-- 걸려 있던 사람들에게 알린다(이 서버에 있으면 바로 · 아니면 다른 서버들에). 알림은 보이기만 — 못 받아도 잃는 것이 없다
local function tell(userId: number, side: string, units: number): boolean
	for p, s in sessions do
		if p.UserId == userId and s.hero then
			fire("MoonFill", p, { s = side, q = units })
			return true
		end
	end
	return false
end
local function tellAll(fills)
	local far = {}
	for _, f in fills do
		if not tell(f.u, f.s, f.q) then
			table.insert(far, { u = f.u, s = f.s, q = f.q })
		end
	end
	if #far == 0 then
		return
	end
	task.spawn(function()
		for i = 1, #far, 15 do -- (메시지 하나는 1KB까지)
			local part = {}
			for j = i, math.min(#far, i + 14) do
				table.insert(part, far[j])
			end
			pcall(function()
				game:GetService("MessagingService"):PublishAsync(TOPIC, part)
			end)
		end
	end)
end
function Ops.listen()
	if not D.on then
		return
	end
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(msg)
				local list = msg and msg.Data
				if typeof(list) ~= "table" then
					return
				end
				for _, f in list do
					if typeof(f) == "table" and typeof(f.u) == "number" and M.sideOk(f.s) and typeof(f.q) == "number" then
						tell(f.u, f.s, f.q)
					end
				end
			end)
		end)
	end)
end

-- 끝낸다(그만두고 받기 · 받기 · 넣자마자 다 이루어졌다) → 됐는가, 까닭, 받은 것(M.resolve의 답)
local function finish(s, now: number): (boolean, string?, any)
	local acct, uid = s.acct, s.player.UserId
	local book = acct.mm
	local h = book.ord
	s.lunaSeen = os.clock() -- (저장소를 오래 기다려도 루나의 잠금이 풀리지 않게)
	local wrote, _, row, doc = Store.marketUpdate(BOARD, function(old)
		return M.txClose(old, h, uid, now)
	end)
	if not wrote then
		cache = nil
		return false, WHY.off, nil
	end
	keep(doc)
	local r = M.resolve(h, row)
	if (acct.bm.luna or 0) + r.luna > Cash.LUNA_MAX then
		return false, WHY.lunaMax, nil -- (줄은 닫혔다 — 루나를 쓰고 다시 「받기」)
	end
	if r.luna > 0 then
		Cash.addLuna(acct, r.luna, if h.s == "s" then "mm_sell" else "mm_back", now)
	end
	s.hero.money += r.money
	book.ord = nil
	if r.filled > 0 then
		M.note(book, now, h.s, r.filled, if h.s == "s" then r.luna else r.traded, r.fee)
	end
	s.lunaSeen = os.clock()
	local saved = saveNow(s) -- (못 했으면 틈틈이 저장이 다시 한다 — 줄은 닫힌 채로 남아, 저장 전에 꺼지면 다음 접속이 같은 셈을 다시 한다)
	if saved and row then
		local cut, _, _, after = Store.marketUpdate(BOARD, function(old)
			return M.txSettle(old, h.id, uid, now)
		end)
		if cut then
			keep(after)
		else
			cache = nil
		end
	end
	sendSelf(s)
	return true, nil, r
end
-- 끝낸 결과의 알림(수만 보낸다 — 글은 화면이 제 언어의 단위로 짓는다: M.say)
local function finishSay(side: string, r)
	if r.filled <= 0 then
		return { k = "back" }
	end
	return { k = "got", s = side, q = r.filled, l = if side == "b" then r.traded else r.luna, f = r.fee, back = r.left > 0 or nil }
end

-- 주문을 넣는다 → 됐는가, 까닭, 알림(M.say의 꼴)
local function place(s, side: any, price: any, units: any, now: number): (boolean, string?, any)
	local h, acct, uid = s.hero, s.acct, s.player.UserId
	local book = acct.mm
	if not M.sideOk(side) or not M.priceOk(price) then
		return false, WHY.price, nil
	elseif not M.countOk(units) then
		return false, WHY.count, nil
	elseif book.ord then
		return false, WHY.have, nil
	elseif book.raw ~= nil then
		return false, WHY.off, nil -- (모르는 꼴의 맡긴 것이 남아 있다 — 덮어쓰지 않는다)
	elseif M.todayCount(book, now) >= D.perDay then
		return false, Format.fill(WHY.daily, { n = D.perDay }), nil
	end
	local luna, money = M.escrow(side, price, units)
	if (acct.bm.luna or 0) < luna then
		return false, WHY.luna, nil
	elseif h.money < money then
		return false, WHY.money, nil
	end
	local id = M.nextId(book, uid, now)
	local row = M.newRow(id, uid, side, price, units, now)
	if luna > 0 then
		Cash.addLuna(acct, -luna, "mm_buy", now)
	end
	h.money -= money
	book.ord = { id = id, s = side, p = price, n = units, t = row.t, e = row.e }
	M.countDay(book, now)
	local function undo() -- 장부에 넣지 않았다: 낸 것을 그대로 돌려준다
		if luna > 0 then
			Cash.addLuna(acct, luna, "mm_undo", now)
		end
		s.hero.money += money
		book.ord = nil
		book.dn = math.max(0, book.dn - 1)
		saveSoon(s)
		sendSelf(s)
	end
	s.lunaSeen = os.clock()
	if not saveNow(s) then
		undo()
		return false, WHY.save, nil
	end
	s.lunaSeen = os.clock()
	local wrote, full, res, doc = Store.marketUpdate(BOARD, function(old)
		return M.txPlace(old, row, now)
	end)
	sendSelf(s)
	if not wrote then
		-- 저장소가 답하지 않았다: 다시 읽어 적혀 있으면 넣은 것이다. 없거나 못 읽었으면 맡긴 채로 둔다(「받기」가 장부와 견준다 — 되돌리면 늦게 적힌 주문과 돌려받은 것이 둘이 될 수 있다)
		cache = nil
		local again, doc2 = Store.marketRead(BOARD, true)
		local mine = if again then M.rowOf(doc2, id, uid) else nil
		if not mine then
			return false, WHY.unsure, nil
		end
		keep(doc2)
		res = { row = mine, fills = {} }
	elseif full then
		undo()
		return false, full, nil
	else
		keep(doc)
	end
	tellAll(res.fills)
	if res.row.l <= 0 then
		local ok, _, r = finish(s, now)
		if ok then
			return true, nil, finishSay(side, r)
		end
		return true, nil, { k = "done" } -- (이루어졌다 — 받는 것만 남았다: 「받기」)
	end
	local filled = res.row.n - res.row.l
	return true, nil, if filled > 0 then { k = "part", q = filled } else { k = "placed" }
end

function Ops.onMoon(player, action: string, a: any, b: any, c: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local now = os.time()
	local function reply(ok: boolean?, why: string?, say: any)
		local out = { ok = ok == true, why = why, say = say, now = now, luna = s.acct.bm.luna or 0, money = s.hero and s.hero.money or 0 } :: any
		if cache then
			out.view = M.view(cache.doc, now, player.UserId)
			out.ord = ordView(s, cache.doc, now)
		elseif s.acct.mm.ord then
			local h = s.acct.mm.ord -- (장부를 못 읽었다: 맡긴 것만 보여 준다)
			out.ord = { id = h.id, s = h.s, p = h.p, n = h.n, left = math.max(0, h.e - now), state = "unknown" }
		end
		out.log = s.acct.mm.log
		out.today = M.todayCount(s.acct.mm, now)
		return out
	end
	if not D.on then -- 아직 열지 않았다(공방 design/moonMarket.js의 on — 2026-12-23): 화면에 길이 없지만 요청을 직접 보내도 거절한다
		return { ok = false, why = WHY.off }
	elseif s.guest then
		return { ok = false, why = WHY.guest }
	elseif s.shop or not Town.is(s.scene) then
		return { ok = false, why = WHY.town }
	elseif not s.hero.alive then
		return { ok = false, why = WHY.dead }
	elseif locked(s) then
		return { ok = false, why = WHY.policy }
	elseif s.marketBusy then
		return { ok = false, why = WHY.busy }
	elseif action ~= "view" and World.lunaHeld(s) then
		return { ok = false, why = WHY.busy }
	end
	local function work()
		if not settleOld(s, now) then
			return reply(nil, WHY.off)
		end
		if action == "view" then
			local force = a == true and (s.moonForceAt == nil or os.clock() - s.moonForceAt >= FORCE)
			if force then
				s.moonForceAt = os.clock()
			end
			if not read(force) then
				return reply(nil, WHY.off)
			end
			return reply(true)
		elseif action == "place" then
			return reply(place(s, a, b, c, now))
		elseif action == "take" then
			local h = s.acct.mm.ord
			if not h or (a ~= nil and a ~= h.id) then
				return reply(nil, WHY.none)
			end
			local ok, why, r = finish(s, now)
			return reply(ok, why, if ok then finishSay(h.s, r) else nil)
		end
		return reply(nil, WHY.off)
	end
	s.marketBusy = true
	local hold = action ~= "view"
	if hold then
		s.lunaBusy, s.lunaSeen = true, os.clock()
	end
	local ok, out = heldSave(work)
	if hold then
		s.lunaBusy = false
	end
	s.marketBusy = nil
	if not ok then
		warn("[lune] 달돈 마켓을 처리하다 오류: " .. tostring(out))
		return { ok = false, why = WHY.off }
	end
	return out
end

-- 캐릭터로 들어왔다: 조금 뒤에 받을 것이 있으면(이루어졌다 · 기간이 끝났다) 알린다. 맡긴 것이 없으면 아무것도 읽지 않는다
function Ops.world.moonJoin(s)
	if not D.on or s.guest or not s.acct or not s.acct.mm or not s.acct.mm.ord or s.moonTold then
		return
	end
	s.moonTold = true
	task.spawn(function()
		task.wait(JOIN)
		if sessions[s.player] ~= s or not s.hero or not s.acct.mm.ord then
			return
		end
		local ok, doc = read(false)
		if not ok or sessions[s.player] ~= s or not s.hero or not s.acct.mm.ord then
			return
		end
		local h = s.acct.mm.ord
		local row = M.rowOf(doc, h.id, s.player.UserId)
		if M.stateOf(row, os.time()) ~= "open" or row.l < row.n then
			fire("MoonFill", s.player, { ready = true })
		end
	end)
end

function Ops.install(w, d)
	World = w
	fire, heldSave, saveNow, saveSoon, sendSelf, sessions = d.fire, d.heldSave, d.saveNow, d.saveSoon, d.sendSelf, d.sessions
	for _, name in { "fire", "heldSave", "saveNow", "saveSoon", "sendSelf", "sessions" } do
		assert(d[name] ~= nil, "moonMarket: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
