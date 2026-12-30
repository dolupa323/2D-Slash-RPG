-- 경매장(메이플 옥션 식) — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 같다. 원래 줄과 다른 곳: World.notifySold의 정의 줄(install이 World에 단다) · 처리하는 동안 저장 수를 늘리던 세 줄 → heldSave 한 줄.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onMarket(Net "Market") · Ops.listenSold(서버가 뜰 때) · Ops.cache(관리자의 시험 물건이 비운다).
--  계정을 지금 저장하는 saveNow는 다른 곳도 써서 world.luau에 남았다(넘겨 받는다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Bag = require(lune.sim.bag)
local Items = require(lune.sim.items)
local Market = require(lune.sim.market) -- 경매장의 셈(장부를 바꾸는 법 · 맡긴 것과 견주는 법)
local Format = require(lune.ui.format) -- 글 속의 {이름}을 채운다(경매장의 알림)
local Store = require(script.Parent.store)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)

local Ops = { world = {} } -- world = World에 달 함수들
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local fire, heldSave, saveNow, saveSoon, sendBag, sendSelf, sessions -- (world.luau의 같은 이름 · heldSave(fn) = 저장 수를 하나 늘린 채 pcall(fn))

-- ---------- 경매장 ----------
--  사용자 2026-10-06: "경매장으로 전부 거래가능하게 할겁니다" · 2026-10-13: "경매장 부터 진행합시다.  알아서 조사하고 판단하고 해서  경매장 구현 해보세요"
--  **사용자 2026-10-13(처음 만든 것을 보고): "메이플 식 경매장을 말하는거긴합니다."** — 메이플 옥션 방식: 메뉴에서 어디서나 연다(주민 앞이 아니어도 된다) ·
--   소비와 기타 아이템은 개당 가격으로 올리고 낱개로 팔린다 · 올릴 때 보증금 · 산 것은 「완료」에 「낙찰」로 들어와 「수령」한다 · 대금 수령 · 반환 · 재등록 · 모두 받기.
--  셈은 sim/market.luau, 장부는 Store.marketRead / marketUpdate(분류마다 문서 하나 — UpdateAsync로만 바꾼다).
--  물건 · 달돈이 복사되거나 사라지지 않게 하는 차례(바꾸지 말 것 — tools/test/tests/41_lune_market.luau가 하나씩 일부러 고장을 내서 본다):
--   올리기   = 가방에서 뺀다 · 보증금을 낸다 → 계정의 「맡긴 것」에 적는다 → **계정을 저장한다** → 장부에 줄을 더한다
--              (저장하지 못했으면 올리지 않는다 · 장부가 찼으면 되돌린다 · 저장소가 답하지 않으면 적혔는지 모르니 맡긴 채로 둔다 — 「완료」가 장부와 견주어 알려 준다)
--   사기     = 달돈을 먼저 뺀다 → 장부의 줄에서 남은 수를 줄인다(남은 수만큼만 된다) → 산 것을 「맡긴 것」에 「낙찰」로 적는다 → 계정을 바로 저장한다. 못 샀으면 달돈을 돌려준다
--   대금 수령 = (판매 중인 채로) 팔린 만큼의 대금을 받고 「맡긴 것」의 받은 수(got)를 늘린다 — 장부는 고치지 않는다(받은 것의 기록은 판 사람의 계정이다)
--   끝내기   = (취소 · 반환 · 재등록 · 다 팔린 것) 줄을 닫는다(남은 수가 굳는다) → 남은 것을 돌려받고 대금을 받고 맡긴 것에서 지운다 → **계정을 저장한다** → 저장됐을 때에만 장부의 줄을 지운다
--  어느 차례에서 서버가 꺼져도 「맡긴 것」과 장부의 줄이 남아 다음에 같은 셈을 다시 한다(Market.resolve). 값을 치른 뒤 저장하기 전에 꺼지는 한 곳만 산 것이 사라진다(바로 저장해 그 틈을 줄였다).
--  사람마다 한 번에 하나만 처리한다(s.marketBusy) · 처리하는 동안에는 나가는 저장 · 서버의 닫힘이 기다린다(marketIdle · saving).
local MARKET = Market.DATA
local MWHY = Market.WHY
local MWORDS = Market.WORDS
local MARKET_FRESH = 2 -- 「지금의 것」을 달라고 해도 이만큼(초) 안에 읽은 것은 다시 읽지 않는다(새로 고침을 마구 눌러도 저장소를 덜 읽는다 — 사고 닫는 것은 어차피 UpdateAsync가 지금의 문서로 판단한다)
local marketCache = {} -- [장부] = { at = 읽은 때(os.clock), doc } — 구경하는 사람들이 같은 문서를 MARKET.cache초 동안 같이 본다
local function marketKeep(board: string, doc: any)
	marketCache[board] = { at = os.clock(), doc = doc }
end
-- 저장소를 다시 읽는 새로 고침(강제)은 한 사람이 10초에 한 번 — 둘러보기 · 내 목록 · 사기의 다시 읽기가 같이 쓴다(2026-10-18 검토: 서버의 읽기 몫을 다 쓸 수 있었다)
local function canForce(s): boolean
	if s.marketForceAt ~= nil and os.clock() - s.marketForceAt < 10 then
		return false
	end
	s.marketForceAt = os.clock()
	return true
end
local function marketDoc(board: string, force: boolean?): (boolean, any)
	local c = marketCache[board]
	if c and os.clock() - c.at < (if force then MARKET_FRESH else MARKET.cache) then
		return true, c.doc
	end
	local started = os.clock()
	local ok, doc = Store.marketRead(board, force == true) -- (새로 고침 · 받을 것을 견줄 때는 로블록스의 4초 캐시도 거치지 않는다)
	-- 읽는 사이에 더 새로운 장부(쓰고 받은 것)가 들어왔으면 이 읽기로 덮지 않는다 — 옛 사본이 새 것을 덮어 「돌려받기」가 잘못 나올 수 있었다(2026-10-18 검토)
	local now = marketCache[board]
	if ok and not (now and now.at > started) then
		marketKeep(board, doc)
	elseif ok and now then
		return ok, now.doc
	end
	return ok, doc
end
-- 여러 장부를 함께(2026-12-26 S862 — 전체 보기: 분류마다 장부가 따로라 스물 몇 개를 읽는다). age초 안에 읽은 것은 그대로 쓴다 · 같은 장부를 두 사람이 한꺼번에 읽지 않는다
--  저장소의 읽기 몫(서버마다 1분에 60 + 사람 x 10): 전체는 find.keep초(60)에 한 번 → 1분에 스물 몇 번. 사기 · 찜은 그 장부에 직접 물으니 조금 옛 목록이어도 잘못 사지 않는다
local marketLoading: { [string]: boolean } = {}
local function marketWithin(board: string, age: number): (boolean, any)
	for _ = 1, 200 do
		local c = marketCache[board]
		if c and os.clock() - c.at < age then
			return true, c.doc
		elseif not marketLoading[board] then
			break
		end
		task.wait(0.05)
	end
	marketLoading[board] = true
	local fine, got, doc = pcall(marketDoc, board, false)
	marketLoading[board] = nil
	return fine and got == true, doc
end
local function marketMany(boards: { string }, age: number): (any, number) -- → { [장부] = 문서(빈 장부면 false) }, 읽지 못한 수
	local docs, left, bad = {}, #boards, 0
	for _, board in boards do
		task.spawn(function()
			local ok, doc = marketWithin(board, age)
			if ok then
				docs[board] = doc or false
			else
				bad += 1
			end
			left -= 1
		end)
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 15 do
		task.wait(0.05)
	end
	return docs, bad + left
end
-- 그 물건(장부의 꼴)이 가방에 들어가는가 · 넣는다
local function marketRoom(h, row): boolean
	local it = Market.unpack(row)
	if not it then
		return false
	elseif it.item then
		return Bag.room(h, it.item) >= it.n
	end
	return Bag.free(h, "gear") >= 1
end
local function marketGive(h, row): boolean
	local it = Market.unpack(row)
	if not it then
		return false
	elseif it.item then
		return Bag.give(h, it.item, it.n) == true
	end
	return Bag.add(h, it) ~= nil
end
-- 「완료」에 맡아 둔다(산 것 · 그 사이에 가방이 차서 못 넣은 것) → 그 번호
local function marketHold(s, row, paid: number, now: number): string
	local book = s.acct.market
	local id = "h_" .. Market.nextToken(book, now)
	book.list[id] = { hold = true, it = row, p = paid, t = now, e = now }
	return id
end
-- 돌려받는다: 가방에 넣고, 그 사이에 가방이 찼으면 맡아 둔다 → 가방에 들어갔는가
local function marketTake(s, row, now: number): boolean
	if marketGive(s.hero, row) then
		return true
	end
	marketHold(s, row, 0, now)
	return false
end
-- 「맡긴 것」 하나를 장부와 견준다 → 읽었는가, 그 줄(없으면 nil), 견준 답
local function marketLook(s, id: string, hd, now: number, force: boolean?)
	if hd.hold then
		return true, nil, Market.resolve(hd, nil, now)
	end
	local got, doc = marketDoc(hd.b, force)
	if not got then
		return false, nil, nil
	end
	local entry = Market.entryIn(doc, id, s.player.UserId, now)
	return true, entry, Market.resolve(hd, entry, now)
end
-- 내 것의 모습(판매 탭 · 완료 탭이 나눠 쓴다): 줄마다 { id, it, p(개당 — 산 것은 치른 값), t, e, state, n, left, sold, due, pay(지금 받을 대금 — 수수료를 뗀 것), deposit(함께 돌아오는 보증금) }
--  state = hold(낙찰 — 수령할 것) · selling · ended(미판매 — 반환 / 재등록) · soldout(다 팔렸다) · back(장부에 없다 — 반환). 보관 기간이 지난 것은 여기서 지운다
-- 장신구 장부에 남았는데 계정의 「맡긴 것」에서 버려진 내 줄을 되찾는다(S750 — 고치기 전에는 판 사람이 다시 들어오면 장신구의 줄이 버려졌다 · Market.orphans).
--  접속마다 한 번(장부 여덟을 다 읽었을 때). 기간이 끝난 줄(아무도 볼 수 없어 안 팔렸다)의 보증금은 그 자리에서 돌려준다(제가 정한 것 — 우리 잘못으로 못 판 것)
--  2026-12-14 S757 사용자 "경매장에 이미 올렸던 장신구들 사라졌는데": 처음에는 판매 · 완료 탭(mine)에서만 돌아, 구매 탭만 본 사람은 되찾지 못했다 → 구매 탭(browse)에서도 돈다 · 되찾은 수를 돌려준다(알림)
local function marketOrphans(s, now: number): number
	if s.marketOrphansDone then
		return 0
	end
	local book, userId, all, found, refund = s.acct.market, s.player.UserId, true, 0, 0
	for _, board in Market.accBoards() do
		local got, doc = marketDoc(board, false)
		if not got then
			all = false
			continue
		end
		for _, o in Market.orphans(doc, board, userId, book, now) do
			if o.ended then
				refund += o.handle.d
				o.handle.d = 0
			end
			book.list[o.id] = o.handle
			found += 1
		end
	end
	if found > 0 then
		s.hero.money += refund
		if not saveNow(s) then -- (바로 저장한다 — 못 했으면 곧 다시: 저장 전에 꺼져도 다음 접속이 같은 셈을 다시 한다)
			saveSoon(s)
		end
		if refund > 0 then
			sendSelf(s)
		end
		print(("[lune] 경매장: 버려졌던 장신구 판매 %d건을 되찾았다(보증금 %d 돌려줌)"):format(found, refund))
	end
	s.marketOrphansDone = all
	return found
end
local function marketMine(s, now: number, force: boolean?)
	marketOrphans(s, now)
	local book, rows = s.acct.market, {}
	local ids = {}
	for id in book.list do
		table.insert(ids, id)
	end
	for _, id in ids do
		local hd = book.list[id]
		if hd.hold then
			table.insert(rows, { id = id, it = hd.it, p = hd.p, t = hd.t, e = hd.t, state = "hold", n = Market.units(hd.it), left = 0, sold = 0, due = 0, pay = 0, deposit = 0 })
		else
			local ok, entry, r = marketLook(s, id, hd, now, force)
			if ok and r.state == "void" then
				book.list[id] = nil
				s.dirty = true
			else
				-- 장부를 읽지 못했으면 그대로 둔다(판매 중으로 보인다)
				local q = if ok then r else { state = "selling", n = Market.units(hd.it), left = Market.units(hd.it) - (hd.got or 0), sold = hd.got or 0, due = 0 }
				local am = Market.amount(hd, q)
				-- by = 사 간 사람들(대금을 아직 받지 않은 만큼 — sim/market.luau Market.buyers · 2026-12-21 S831)
				local by = if ok and q.due > 0 then Market.buyers(entry, q.due) else nil
				table.insert(rows, { id = id, it = hd.it, p = hd.p, t = hd.t, e = hd.e, state = q.state, n = q.n, left = q.left, sold = q.sold, due = q.due, pay = am.pay, deposit = am.deposit, by = if by and #by > 0 then by else nil })
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.t ~= b.t then
			return a.t < b.t
		end
		return a.id < b.id
	end)
	return rows
end
-- 맡아 둔 것(낙찰 · 못 넣은 것)을 받는다 → 됐는가, 까닭
local function marketReceive(s, id: string, hd): (boolean, string?)
	if not marketGive(s.hero, hd.it) then
		return false, MWHY.bag
	end
	s.acct.market.list[id] = nil
	saveSoon(s)
	return true, nil
end
-- 판매 중인 채로, 팔린 만큼의 대금만 받는다(장부는 고치지 않는다 — 받은 수는 계정에 적는다) → 받은 대금, 수수료
local function marketCollect(s, hd, r): (number, number)
	local am = Market.amount(hd, r)
	s.hero.money += am.pay
	hd.got = (hd.got or 0) + r.due
	if am.pay > 0 and s.acct then
		Achieve.add(s.acct.ach, "sold") -- 업적: 경매장에서 물건이 처음 팔린다(대금을 받을 때 센다)
	end
	saveSoon(s)
	return am.pay, am.fee
end
-- 끝낸다(취소 · 반환 · 재등록 · 다 팔린 것의 마지막 대금): 줄을 닫는다 → 남은 것을 돌려받고(relist면 새로 올린다) 대금을 받고 맡긴 것에서 지운다 → 계정을 저장한다 → 저장됐을 때에만 줄을 지운다
--  돌려주는 것: 됐는가, 까닭, { left(돌려받은 수), pay, fee, deposit, inBag(가방에 들어갔는가), relisted, lost }
local function marketFinish(s, id: string, hd, now: number, relist: boolean?)
	local h, book, userId = s.hero, s.acct.market, s.player.UserId
	local ok, entry, r = marketLook(s, id, hd, now, true)
	if not ok then
		return false, MWHY.off, nil
	elseif r.state == "void" then
		book.list[id] = nil
		saveSoon(s)
		return true, nil, { lost = true, left = 0, pay = 0, fee = 0, deposit = 0, inBag = true }
	end
	local left = r.left
	if relist then
		if left <= 0 or r.state == "selling" then
			return false, MWHY.gone, nil
		elseif h.money < MARKET.deposit then
			return false, MWHY.deposit, nil
		end
	elseif left > 0 and not marketRoom(h, Market.withUnits(hd.it, left)) then
		return false, MWHY.bag, nil
	end
	if left > 0 then
		-- 닫는다: 그 사이에 더 팔렸으면 남은 수가 줄어 있다(늘지는 않는다). 둔 장부(사본)에 없어도 늘 장부에 묻는다 — 사본이 옛 것이면
		--  팔리는 중인 물건을 「돌려받기」로 처리해 물건이 둘이 될 수 있었다(2026-10-18 검토). 장부의 답(none)이 맞는 답이다
		local wrote, res, l2, after = Store.marketUpdate(hd.b, function(old)
			return Market.txClose(old, id, userId, now)
		end)
		if not wrote then
			marketCache[hd.b] = nil
			return false, MWHY.off, nil
		end
		marketKeep(hd.b, after)
		if res == "none" then
			entry = nil
			r = Market.resolve(hd, nil, now)
			left = r.left
		else
			entry = entry or true -- (장부에 있었다: 끝낸 뒤에 장부의 줄을 정리한다 — txSettle)
			left = math.min(left, if typeof(l2) == "number" then l2 else left)
			r = Market.resolve(hd, { l = left, c = 1, e = hd.e }, now)
		end
	end
	local am = Market.amount(hd, r)
	h.money += am.pay + am.deposit
	if am.pay > 0 then
		-- 업적 「첫 장사」(대금을 받을 때 센다): 다 팔린 것 · 끝난 것의 마지막 대금도(2026-10-26 사용자 — 플레이어 "물건 10개 정도 팔았는데 깨지질 않네요": 전에는 판매 중에 일부 받는 marketCollect에서만 셌다)
		Achieve.add(s.acct.ach, "sold")
	end
	book.list[id] = nil
	local out = { left = left, pay = am.pay, fee = am.fee, deposit = am.deposit, inBag = true, relisted = false, lost = false }
	local newId, newRow = nil, nil
	if left > 0 then
		local row = Market.withUnits(hd.it, left)
		if relist then
			-- 같은 값 · 같은 기간으로 다시 올린다(보증금을 다시 낸다)
			local hours = math.floor((hd.e - hd.t) / 3600 + 0.5)
			if not Market.hoursOk(hours) then
				hours = MARKET.hours[1]
			end
			h.money -= MARKET.deposit
			newId, newRow = Market.nextId(book, userId, now), row
			book.list[newId] = { b = hd.b, it = row, p = hd.p, t = now, e = now + hours * 3600, got = 0, d = MARKET.deposit }
			out.relisted = true
		else
			out.inBag = marketTake(s, row, now)
		end
	end
	local saved = saveNow(s)
	if saved and entry then
		local wrote, _, _, after = Store.marketUpdate(hd.b, function(old)
			return Market.txSettle(old, id, userId, now)
		end)
		if wrote then
			marketKeep(hd.b, after)
		else
			marketCache[hd.b] = nil
		end
	end
	if newId and saved then
		local nh = book.list[newId]
		local fresh = Market.entry(newId, userId, s.name, newRow, nh.p, (nh.e - nh.t) / 3600, now)
		local wrote, whyFull, _, after = Store.marketUpdate(hd.b, function(old)
			return Market.txList(old, fresh, now)
		end)
		if wrote and whyFull then
			-- 분류가 가득 찼다: 다시 올리지 않고 돌려받는다(보증금도)
			book.list[newId] = nil
			h.money += MARKET.deposit
			out.relisted = false
			out.inBag = marketTake(s, newRow, now)
			saveSoon(s)
		elseif wrote then
			marketKeep(hd.b, after)
		else
			marketCache[hd.b] = nil -- 적혔는지 모른다: 맡긴 채로 둔다(「완료」가 견준다)
		end
	end
	sendSelf(s)
	sendBag(s)
	return true, nil, out
end
-- 끝낸 결과의 알림 글
local function marketFinishMsg(hd, out): string
	if out.lost then
		return MWORDS.lost
	end
	local parts = {}
	if out.relisted then
		table.insert(parts, Format.fill(MWORDS.relisted, { name = Market.nameOf(Market.withUnits(hd.it, out.left)) }))
	elseif out.left > 0 then
		table.insert(parts, if out.inBag then Format.fill(MWORDS.returned, { name = Market.nameOf(Market.withUnits(hd.it, out.left)) }) else MWORDS.kept)
	end
	if out.pay > 0 or out.fee > 0 then
		local text = Format.fill(MWORDS.paid, { n = Format.comma(out.pay), fee = Format.comma(out.fee) })
		if out.deposit > 0 then
			text ..= Format.fill(MWORDS.paidDeposit, { n = Format.comma(out.deposit) })
		end
		table.insert(parts, text)
	end
	return table.concat(parts, " · ")
end
-- ---------- 경매장에서 내 물건이 팔렸다(2026-10-18) ----------
--  산 사람의 서버가 알린다: 판 사람이 이 서버에 있으면 바로(「Sold」), 아니면 다른 서버들에(MessagingService의 SOLD_TOPIC — 그 사람이 있는 서버가 받아 알린다).
--  화면은 획득 알림에 「팔림: 「이름」 xN」 한 줄 · 「경매」 단추에 점. 대금은 전처럼 「완료」에서 받는다(알림은 보이기만 — 못 받아도 잃는 것이 없다)
local SOLD_TOPIC = "LuneSold"
local function soldHere(userId: number, name: string, n: number, by: string?): boolean -- (by = 산 사람의 닉네임 — S831)
	for p, s in sessions do
		if p.UserId == userId and s.hero then
			fire("Sold", p, { name = name, n = n, by = by })
			return true
		end
	end
	return false
end
function Ops.world.notifySold(userId: number, name: string, n: number, by: string?)
	if soldHere(userId, name, n, by) then
		return
	end
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(SOLD_TOPIC, { u = userId, name = name, n = n, by = by })
		end)
	end)
end
local function listenSold()
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(SOLD_TOPIC, function(msg)
				local d = msg and msg.Data
				if typeof(d) == "table" and typeof(d.u) == "number" and typeof(d.name) == "string" and typeof(d.n) == "number" then
					soldHere(d.u, d.name, d.n, if typeof(d.by) == "string" then d.by else nil)
				end
			end)
		end)
	end)
end

-- 유료 상품으로 받은 아이템(GOODS의 paid)을 거래하지 못하게 해야 하는 이용자인가 — 로블록스 정책의 값(IsPaidItemTradingAllowed)이 false일 때만(읽지 못했으면 막지 않는다)
--  공식 문서는 이 규칙을 확률형 결과물에 대해 적었다. 우리 유료 아이템은 확률이 없지만, 막힌 이용자에게는 같은 대로 막아 둔다(2026-10-20 — design/bm.js)
-- 경매장의 정책 막기(로블록스 PolicyService — 2026-11-11 지역 이름 수 줄이기: 이 파일의 맨 위 이름이 200개를 넘으면 컴파일되지 않는다 → 한 표에 모은다)
--  paid: 유료 상품으로 받은 아이템(GOODS의 paid)을 거래할 수 없는 계정(IsPaidItemTradingAllowed == false)
--  random: 상자 결과물(2026-11-11 — GOODS의 random: 돈을 낸 뽑기의 결과물)을 거래하지 못하게 해야 하는 계정 — 로블록스가 뽑기 제한으로 표시한 계정(ArePaidRandomItemsRestricted)
--   공식 문서: 대상이 아닌 사용자에게는 뽑기 결과물의 거래 기능에 접근하게 하면 안 된다 → 그 사람에게는 경매장에서 보이지 않고(목록 · 시세) 올리기 · 사기도 막는다
local TradeLock = {
	PAID = "이 계정은 유료 상품으로 받은 아이템을 거래할 수 없다(로블록스 정책)",
	RANDOM = "이 계정은 뽑기 상자의 결과물을 사고팔 수 없다(로블록스 정책)",
}
function TradeLock.paid(s, row: any): boolean
	if typeof(row) ~= "table" or typeof(row.g) ~= "string" then
		return false
	end
	local def = Items.goods(row.g)
	-- (2026-11-11 사용자 결정 「모두 열기」: 설계 BM_RULES.market.paidPolicy가 true일 때만 막는다 — 지금 false)
	return Cash.RULES.market ~= nil and Cash.RULES.market.paidPolicy == true and def ~= nil and (def.paid == true or def.kind == "reroll") and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false
end
function TradeLock.restricted(s): boolean
	return typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true
end
function TradeLock.random(s, row: any): boolean
	if not TradeLock.restricted(s) or typeof(row) ~= "table" or typeof(row.g) ~= "string" then
		return false
	end
	local def = Items.goods(row.g)
	return def ~= nil and def.random == true
end

local function onMarket(player, action: string, a: any, b: any, c: any, d: any)
	local s = sessions[player]
	if not s or not s.hero or not s.acct then
		return nil
	end
	local h, now, userId, book = s.hero, os.time(), player.UserId, s.acct.market
	local function reply(ok: boolean?, why: string?, extra: any)
		local out = extra or {}
		out.ok, out.why, out.now = ok == true, why, now
		out.used, out.max = Market.count(book), MARKET.slots + Cash.marketPlus(s.acct, now) -- 달빛 패스가 있는 시즌이면 칸이 더(2026-10-20)
		out.paidLock = Cash.RULES.market ~= nil and Cash.RULES.market.paidPolicy == true and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false or nil -- 로벅스로 산 아이템을 거래할 수 없는 계정(로블록스 정책) — 창이 판매 목록에 미리 적는다(2026-10-30)
		return out
	end
	if s.guest then
		return reply(nil, MWHY.guest)
	elseif s.shop or not Town.is(s.scene) then
		return reply(nil, MWHY.town) -- 경매장은 마을에서만(2026-10-21 사용자 "경매장도 마을에서만 갈수있어야하구요") · 달빛 상점 안에서도 아니다
	elseif not h.alive then
		return reply(nil, MWHY.dead)
	elseif s.marketBusy then
		return reply(nil, MWHY.busy)
	end
	local function listing(board: string, doc: any)
		local rows, trades = Market.rows(doc, now, userId), Market.trades(doc, now)
		if TradeLock.restricted(s) then -- 뽑기 제한 계정에는 상자 결과물이 보이지 않는다(2026-11-11)
			local keepRows, keepTrades = {}, {}
			for _, r in rows do
				if not TradeLock.random(s, r.it) then
					table.insert(keepRows, r)
				end
			end
			for _, r in trades do
				if not TradeLock.random(s, r.it) then
					table.insert(keepTrades, r)
				end
			end
			rows, trades = keepRows, keepTrades
		end
		return { rows = rows, trades = trades, board = board }
	end
	local function work()
		if action == "mine" then
			local found = marketOrphans(s, now) -- (S757 — 되찾았으면 알린다)
			return reply(true, nil, { mine = marketMine(s, now, a == true and canForce(s)), msg = if found > 0 then Format.fill(MWORDS.restored, { n = found }) else nil })
		elseif action == "browse" then
			-- a = 장부 · b = 지금의 것으로(새로 고침). 목록과 시세(그 분류의 최근 거래)를 함께 준다
			if not Market.isBoard(a) then
				return reply(nil, MWHY.item)
			end
			-- 새로 고침(저장소를 다시 읽는다)은 한 사람이 10초에 한 번(2026-10-18 검토: 장부를 돌아가며 새로 고쳐 서버의 저장소 몫을 다 쓸 수 있었다) — 그 사이에는 둔 것을 보여 준다
			local got, doc = marketDoc(a, b == true and canForce(s))
			if not got then
				return reply(nil, MWHY.off)
			end
			local out = listing(a, doc)
			local found = marketOrphans(s, now) -- (S757 — 구매 탭만 열어도 버려졌던 장신구 판매를 되찾는다 · 접속마다 한 번)
			if found > 0 then
				out.msg = Format.fill(MWORDS.restored, { n = found })
				out.mine = marketMine(s, now, false) -- (판매 · 완료 탭의 목록과 「판매 n / 10」을 바로 맞춘다)
			end
			return reply(true, nil, out)
		elseif action == "search" then
			-- 찾기(2026-12-26 S862 — 메이플 옥션의 검색 필터 · 전체 보기): a = "buy" 매물 · "log" 시세 · b = 찾는 것(Market.cleanQuery) · c = 새로 고침
			--  → rows(그 쪽의 줄 — 장부의 이름 b가 붙는다) · total · page · pages · kind · wished(찜한 줄의 번호들)
			local q = Market.cleanQuery(b)
			local boards = Market.queryBoards(q)
			local again = c == true and canForce(s)
			local docs, bad
			if #boards == 1 then
				local got, doc = marketDoc(boards[1], again)
				docs, bad = if got then { [boards[1]] = doc or false } else {}, if got then 0 else 1
			else
				docs, bad = marketMany(boards, if again then MARKET.find.again else MARKET.find.keep)
			end
			if bad >= #boards then
				return reply(nil, MWHY.off)
			end
			local skip = if TradeLock.restricted(s) then function(row)
				return TradeLock.random(s, row)
			end else nil
			local out = {}
			if a == "log" then
				out.rows, out.total, out.page, out.pages = Market.findTrades(docs, q, now, skip)
			else
				out.rows, out.total, out.page, out.pages = Market.findRows(docs, q, now, userId, skip)
			end
			out.kind = if a == "log" then "log" else "buy"
			out.wished = {}
			for _, w in Market.wishes(book, now) do
				table.insert(out.wished, w.id)
			end
			local found = marketOrphans(s, now) -- (S757 — 구매 탭만 열어도 버려졌던 장신구 판매를 되찾는다 · 접속마다 한 번)
			if found > 0 then
				out.msg = Format.fill(MWORDS.restored, { n = found })
				out.mine = marketMine(s, now, false)
			end
			return reply(true, nil, out)
		elseif action == "quote" then
			-- 시세 요약(구매하기 창 · 등록 화면): a = 장부 · b = 줄의 번호 · 또는 a = "bag" · b = { 가방의 탭, 칸 } → quote { low, avg, n }
			local row, board = nil, nil
			if a == "bag" then
				local tab, slot = if typeof(b) == "table" then b[1] else nil, if typeof(b) == "table" then b[2] else nil
				if (tab == "gear" or tab == "use" or tab == "etc") and typeof(slot) == "number" and slot == math.floor(slot) and slot >= 1 and slot <= Bag.size(h) and h[tab][slot] then
					row = Market.pack(h[tab][slot])
					board = Market.boardOf(row)
				end
			elseif Market.isBoard(a) then
				local got, doc = marketWithin(a, MARKET.find.keep)
				local entry = if got then Market.entryById(doc, b) else nil
				row, board = if entry then entry.it else nil, a
			end
			if not row or not board then
				return reply(nil, MWHY.gone)
			end
			local got, doc = marketWithin(board, MARKET.find.keep)
			if not got then
				return reply(nil, MWHY.off)
			end
			return reply(true, nil, { quote = Market.quote(doc, row, now) })
		elseif action == "wish" then
			-- 찜: a = 장부 · b = 줄의 번호 · c = true 찜한다 / false 뺀다 → wished(번호들) · wish(목록 — d가 true일 때)
			local why = nil
			if c == true then
				if not Market.isBoard(a) or typeof(b) ~= "string" then
					return reply(nil, MWHY.item)
				end
				local got, doc = marketWithin(a, MARKET.find.keep)
				local entry = if got then Market.entryById(doc, b) else nil
				if not entry or Market.stateOf(entry, now) ~= "selling" or not Market.unpack(entry.it) then
					return reply(nil, MWHY.gone)
				end
				local ok
				ok, why = Market.addWish(book, a, entry, now)
				if not ok then
					return reply(nil, why)
				end
			else
				Market.dropWish(book, b)
			end
			s.dirty = true
			saveSoon(s)
			local out = { wished = {} }
			for _, w in Market.wishes(book, now) do
				table.insert(out.wished, w.id)
			end
			return reply(true, nil, out)
		elseif action == "wishes" then
			-- 찜 목록: 그 줄들이 지금 팔리는 중인가(장부마다 한 번씩)
			local seen, boards = {}, {}
			for _, w in Market.wishes(book, now) do
				if not seen[w.b] then
					seen[w.b] = true
					table.insert(boards, w.b)
				end
			end
			local docs = marketMany(boards, MARKET.cache)
			return reply(true, nil, { wish = Market.wishRows(book, docs, now) })
		elseif action == "list" then
			-- a = 가방의 탭 · b = 칸 · c = 수(묶음) · d = { 값(개당), 시간 }
			local price, hours = if typeof(d) == "table" then d[1] else nil, if typeof(d) == "table" then d[2] else nil
			if (a ~= "gear" and a ~= "use" and a ~= "etc") or typeof(b) ~= "number" or b ~= math.floor(b) or b < 1 or b > Bag.size(h) then
				return reply(nil, MWHY.item)
			end
			local held = h[a][b]
			if not held then
				return reply(nil, MWHY.item)
			elseif held.lock then
				return reply(nil, Bag.LOCKED) -- (잠긴 것 — 2026-11-11 아이템 잠금)
			elseif not Market.priceOk(price) or not Market.hoursOk(hours) then
				return reply(nil, MWHY.price)
			elseif Market.count(book) >= MARKET.slots + Cash.marketPlus(s.acct, now) then
				return reply(nil, MWHY.slots)
			end
			local row
			if a == "gear" then
				row = Market.pack(held)
			else
				if typeof(c) ~= "number" or c ~= math.floor(c) or c < 1 or c > held.n then
					return reply(nil, MWHY.item)
				end
				row = { g = held.item, n = c }
			end
			local can, whyNot = Market.sellable(Market.unpack(row))
			local board = Market.boardOf(row)
			if can and TradeLock.paid(s, row) then
				return reply(nil, TradeLock.PAID)
			elseif can and TradeLock.random(s, row) then
				return reply(nil, TradeLock.RANDOM)
			end
			if not can or not board then
				return reply(nil, whyNot or MWHY.item)
			elseif h.money < MARKET.deposit then
				return reply(nil, MWHY.deposit)
			end
			-- 가방에서 빼고 보증금을 낸 뒤 맡긴 것에 적고, 계정을 먼저 저장한다
			if a == "gear" then
				h.gear[b] = false
			else
				held.n -= row.n
				if held.n <= 0 then
					h[a][b] = false
				end
			end
			h.money -= MARKET.deposit
			local id = Market.nextId(book, userId, now)
			book.list[id] = { b = board, it = row, p = price, t = now, e = now + hours * 3600, got = 0, d = MARKET.deposit }
			local function undo() -- 올리지 않았다: 가방으로 되돌리고 보증금을 돌려준다(그 사이에 가방이 찼으면 맡아 둔다)
				book.list[id] = nil
				h.money += MARKET.deposit
				marketTake(s, row, now)
				saveSoon(s)
				sendBag(s)
				sendSelf(s)
			end
			if not saveNow(s) then
				undo()
				return reply(nil, MWHY.save)
			end
			local entry = Market.entry(id, userId, s.name, row, price, hours, now)
			local wrote, whyFull, _, doc = Store.marketUpdate(board, function(old)
				return Market.txList(old, entry, now)
			end)
			sendBag(s)
			sendSelf(s)
			if not wrote then
				-- 저장소가 답하지 않았다: 줄이 적혔는지 알 수 없다 — 되돌리면 물건이 둘이 될 수 있으니 맡긴 채로 둔다(「완료」가 장부와 견준다: 줄이 있으면 판매 중, 없으면 반환)
				marketCache[board] = nil
				return reply(nil, MWORDS.unsure, { mine = marketMine(s, now, false) })
			elseif whyFull then
				undo()
				return reply(nil, whyFull)
			end
			marketKeep(board, doc)
			return reply(true, nil, { msg = Format.fill(MWORDS.listed, { name = Market.nameOf(row) }), mine = marketMine(s, now, false) })
		elseif action == "buy" then
			-- a = 장부 · b = 줄 · c = 사는 수 · d = 본 값(개당)
			if not Market.isBoard(a) or typeof(b) ~= "string" or not Market.priceOk(d) or typeof(c) ~= "number" or c ~= math.floor(c) or c < 1 or c > 9999 then
				return reply(nil, MWHY.gone)
			end
			local got, doc = marketDoc(a, false)
			local seen = if got then Market.entryById(doc, b) else nil
			if got and not seen and canForce(s) then
				got, doc = marketDoc(a, true)
				seen = if got then Market.entryById(doc, b) else nil
			end
			if not got then
				return reply(nil, MWHY.off)
			elseif not seen or Market.stateOf(seen, now) ~= "selling" or not Market.unpack(seen.it) then
				return reply(nil, MWHY.gone, listing(a, doc))
			elseif seen.u == userId then
				return reply(nil, MWHY.mine)
			elseif c > seen.l then
				return reply(nil, MWHY.count, listing(a, doc))
			elseif TradeLock.paid(s, seen.it) then
				return reply(nil, TradeLock.PAID)
			elseif TradeLock.random(s, seen.it) then
				return reply(nil, TradeLock.RANDOM)
			end
			local cost = d * c
			if h.money < cost then
				return reply(nil, MWHY.money)
			elseif Market.holds(book) >= MARKET.holdMax then
				return reply(nil, MWHY.hold)
			end
			local token = Market.nextToken(book, now)
			h.money -= cost -- 먼저 뺀다(저장소를 기다리는 동안 같은 달돈을 다른 데 쓰지 못한다) — 못 사면 돌려준다
			local wrote, why, entry, after = Store.marketUpdate(a, function(old)
				return Market.txBuy(old, b, userId, c, d, now, token, s.name)
			end)
			if not wrote then
				-- 저장소가 답하지 않았다: 다시 읽어, 이 구매가 적혀 있으면 산 것이다 — 반드시 지금의 값으로(fresh). 캐시의 옛 값을 읽으면
				--  적힌 구매를 「못 샀다」로 보고 돈을 돌려줘, 물건은 아무에게도 가지 않고 판 사람은 대금을 받았다(2026-10-27 — 시험 101이 재현)
				local again, doc2 = Store.marketRead(a, true)
				for _ = 1, 4 do -- (다시 읽기까지 실패하면 돈을 돌려주기 전에 더 물어본다 — 2026-12-31 S922: 적힌 구매를 못 샀다고 보면 물건이 사라진다)
					if again then
						break
					end
					task.wait(2)
					again, doc2 = Store.marketRead(a, true)
				end
				local mineNow = if again then Market.boughtBy(doc2, b, userId, token) else nil
				if mineNow then
					wrote, why, entry, after = true, nil, mineNow, doc2
				end
			end
			if not wrote or why or not entry then
				h.money += cost
				if wrote then
					marketKeep(a, after)
				else
					marketCache[a] = nil
				end
				return reply(nil, why or MWHY.off, listing(a, if wrote then after else doc))
			end
			marketKeep(a, after)
			-- 산 것은 「완료」에 「낙찰」로 들어온다(거기서 수령한다 — 메이플 옥션)
			local row = Market.withUnits(entry.it, c)
			World.notifySold(seen.u, Market.nameOf(row), c, s.name) -- 판 사람에게 「팔림」(2026-10-18) · 누가 샀는가(S831)
			marketHold(s, row, cost, now)
			saveNow(s) -- 값을 치른 물건은 바로 저장한다
			sendSelf(s)
			local extra = listing(a, after)
			extra.msg = Format.fill(MWORDS.bought, { name = Market.nameOf(row) })
			extra.mine = marketMine(s, now, false)
			return reply(true, nil, extra)
		elseif action == "settle" then
			-- a = 내 것의 번호 · b = 하려는 일: "take" 수령(낙찰) · "collect" 대금 수령 · "back" 판매 취소 / 반환 · "relist" 재등록
			local hd = if typeof(a) == "string" then book.list[a] else nil
			if not hd then
				return reply(nil, MWHY.gone, { mine = marketMine(s, now, false) })
			end
			if hd.hold then
				local ok, why = marketReceive(s, a, hd)
				if not ok then
					return reply(nil, why)
				end
				sendBag(s)
				return reply(true, nil, { msg = Format.fill(MWORDS.taken, { name = Market.nameOf(hd.it) }), mine = marketMine(s, now, false) })
			end
			if b == "collect" then
				local ok, _, r = marketLook(s, a, hd, now, true)
				if not ok then
					return reply(nil, MWHY.off)
				elseif r.state == "selling" then
					-- 아직 팔리는 중: 팔린 만큼의 대금만 받는다
					if r.due <= 0 then
						return reply(nil, MWHY.nothing, { mine = marketMine(s, now, false) })
					end
					local pay, fee = marketCollect(s, hd, r)
					sendSelf(s)
					return reply(true, nil, { msg = Format.fill(MWORDS.paid, { n = Format.comma(pay), fee = Format.comma(fee) }), mine = marketMine(s, now, false) })
				end
			elseif b ~= "back" and b ~= "relist" then
				return reply(nil, MWHY.item)
			end
			local ok, why, out = marketFinish(s, a, hd, now, b == "relist")
			if not ok then
				return reply(nil, why, { mine = marketMine(s, now, false) })
			end
			return reply(true, nil, { msg = marketFinishMsg(hd, out), mine = marketMine(s, now, false) })
		elseif action == "all" then
			-- 모두 받기: 낙찰을 수령하고, 팔린 것의 대금을 받고, 끝난 것(미판매 · 다 팔린 것)을 돌려받는다. 판매 중인 것은 그대로 둔다(대금만 받는다)
			local ids = {}
			for id in book.list do
				table.insert(ids, id)
			end
			table.sort(ids)
			local done, stuck, paid = 0, false, 0
			for _, id in ids do
				local hd = book.list[id]
				if hd and hd.hold then
					if marketReceive(s, id, hd) then
						done += 1
					else
						stuck = true
					end
				elseif hd then
					local ok, _, r = marketLook(s, id, hd, now, true)
					if not ok then
						stuck = true
					elseif r.state == "selling" then
						if r.due > 0 then
							paid += marketCollect(s, hd, r)
							done += 1
						end
					else
						local fine, _, out = marketFinish(s, id, hd, now, false)
						if fine then
							done += 1
							paid += if out then out.pay + out.deposit else 0
						else
							stuck = true
						end
					end
				end
			end
			sendSelf(s)
			sendBag(s)
			local msg = if done == 0 then (if stuck then MWHY.bag else MWORDS.allNone) else Format.fill(if stuck then MWORDS.allPart else MWORDS.allDone, { n = done })
			return reply(done > 0, if done == 0 then msg else nil, { msg = if done > 0 then msg else nil, mine = marketMine(s, now, false), paid = paid })
		end
		return reply(nil, MWHY.item)
	end
	s.marketBusy = true
	local ok, out = heldSave(work) -- (처리하는 동안 나가는 저장 · 서버의 닫힘이 기다린다 — world.luau의 saving을 그동안 하나 늘린다)
	s.marketBusy = nil
	if not ok then
		warn("[lune] 경매장을 처리하다 오류: " .. tostring(out))
		return reply(nil, MWHY.off)
	end
	return out
end

Ops.onMarket, Ops.listenSold, Ops.cache = onMarket, listenSold, marketCache

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수를 단다
function Ops.install(w, d)
	World = w
	fire, heldSave, saveNow, saveSoon, sendBag, sendSelf, sessions = d.fire, d.heldSave, d.saveNow, d.saveSoon, d.sendBag, d.sendSelf, d.sessions
	for _, name in { "fire", "heldSave", "saveNow", "saveSoon", "sendBag", "sendSelf", "sessions" } do
		assert(d[name] ~= nil, "auction: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
