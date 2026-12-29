-- 로블록스 결제(로벅스) — 서버만. 셈은 shared/lune/sim/cash.luau, 설계는 공방 js/lune/design/bm.js(2026-10-20).
--  로블록스 공식 문서(developer-products · game-passes · subscriptions)에서 읽은 것:
--   · ProcessReceipt는 서버의 한 곳에서만 정한다 · 준 것이 확실할 때만 PurchaseGranted · 아니면 NotProcessedYet(그 사람이 다음에 들어올 때 다시 보낸다)
--   · PromptProductPurchaseFinished는 「샀다」가 아니다 — 주는 것은 ProcessReceipt에서만
--   · 게임 패스는 로블록스가 산 기록을 남기지 않는다(UserOwnsGamePassAsync로 본다) · 구독은 GetUserSubscriptionStatusAsync · Players.UserSubscriptionStatusChanged
--  같은 결제를 두 번 주지 않는다: 처리한 결제 번호를 계정 저장(acct.bm.rec)에 남기고, 준 것과 번호를 한 번의 저장으로 함께 적는다(계정 잠금 — 한 계정은 한 서버만 쓴다).
--  저장에 실패하면 준 것을 되돌리고 NotProcessedYet — 돈을 받고 주지 않는 일 · 두 번 주는 일 둘 다 없게.
--  루나(2026-11-11 — 공방 bm.js LUNA): 로블록스의 구매 창은 루나 충전(luna_<수>)에서만 뜬다 → ProcessReceipt가 계정에 루나를 더한다.
--   상점의 개발자 상품은 CashServer.buy가 루나로 판다 · 선물은 CashServer.gift가 루나로 보낸다 · 영구 게임 패스는 따로 로벅스로(CashServer.promptPass — 로블록스의 게임 패스 구매 창 (2026-11-11 사용자: "패스는 아예 별도입니다 패스는 로벅스로 구매하게하면됩니다")). 예전 로벅스 상품의 결제가 다시 와도 지금처럼 준다(같은 셈 — sim/cash.luau giveProduct).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local lune = game:GetService("ReplicatedStorage").shared.lune
local Cash = require(lune.sim.cash)
local Account = require(lune.sim.account)
local Items = require(lune.sim.items)
local Bag = require(lune.sim.bag)

local Coupons = require(script.Parent.coupons)
local Titles = require(lune.sim.titles) -- 쿠폰의 칭호(2026-12-16 — 누적 접속 10만 기념)
local Store = require(script.Parent.store)
local ChairData = require(lune.data["chair.generated"]) -- 의자(Lv.200 랭킹 보상의 free — 2026-12-18 S804)

local CashServer = {}
local W -- World가 넘겨주는 것: sessionOf(userId) · saveNow(s) · afterSpent(s) · notify(s, key) · now()
-- 보관함(acct.bm)을 바로 저장한다 — 그동안 표시(s.lunaBusy)를 세워 다른 캐시 · 아이템 요청이 보관함을 건드리지 않게(2026-11-19 검토 ⑤ · world.luau World.lunaHeld).
--  저장이 실패하면 부른 쪽이 그 전의 보관함으로 통째로 되돌린다: 그 사이에 다른 길이 넣은 것(결제 · 선물)이 같이 지워지지 않게 하는 문이다. 저장했으면 true
-- the 60 s rule lives in World.lunaHeld; a host without that hook (the unit tests of this module) falls back to the bare flag
local function lunaHeld(s): boolean
	if W and W.lunaHeld then
		return W.lunaHeld(s)
	end
	return s.lunaBusy == true
end
local function saveHeld(s): boolean
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local ok, saved = pcall(W.saveNow, s)
	s.lunaBusy = false
	return ok and saved == true
end
local pending = {} -- [userId] = { [상품] = 띄워 둔 구매 창 수 }

function CashServer.pending(userId: number, key: string): number
	return (pending[userId] and pending[userId][key]) or 0
end
local function addPending(userId: number, key: string, d: number)
	pending[userId] = pending[userId] or {}
	pending[userId][key] = math.max(0, (pending[userId][key] or 0) + d)
end
function CashServer.forget(userId: number)
	pending[userId] = nil
end

-- ---------- 한정 판매(2026-10-29 사용자: "거인 라이딩 황금으로 해서 한정 20개 판매로 해서 판매하고 다팔리면 안파는식으로") ----------
--  상품의 stock = 모든 서버를 합쳐 팔 수 있는 수(store.luau의 세계 기록 stock_<상품>). 구매 창을 띄우기 전에 한 개를 잡아 두고(HOLD초) · 결제가 오면 판 것으로 ·
--  사지 않고 창을 닫으면 놓는다. 남은 수는 STOCK_KEEP초마다 다시 읽어 상점 줄에 보낸다(「남은 n개」 · 다 팔리면 「품절」 — 구매 창을 띄우지 않는다)
CashServer.HOLD = 600 -- 잡아 두는 시간(초 — 로블록스의 구매 창이 떠 있을 만한 시간 · 제가 정한 것)
CashServer.STOCK_KEEP = 30
CashServer.clock = os.time
local stockLeft = {} -- [상품] = 남은 수(판 수만 뺀다 — 남이 잡아 둔 것은 빼지 않는다)
local function noteStock(key: string, rec)
	local p = Cash.product(key)
	if p and p.stock and typeof(rec) == "table" and typeof(rec.sold) == "number" then
		stockLeft[key] = math.max(0, p.stock - rec.sold)
	end
end
function CashServer.stocks(): { [string]: number }
	return stockLeft
end
-- 한정 판매하는 상품의 남은 수를 새로 읽는다
function CashServer.readStocks()
	for _, p in Cash.PRODUCTS do
		if p.stock then
			local ok, read, rec = pcall(Store.stockGet, p.id, CashServer.clock())
			if ok and read then
				noteStock(p.id, rec)
			end
		end
	end
end

-- 결제 하나를 처리한다(로블록스가 부른다 · 테스트와 Studio의 Debug도 같은 길로).
--  info = { PlayerId, ProductId, PurchaseId, CurrencySpent } · key = 상품(없으면 ProductId로 찾는다)
function CashServer.processReceipt(info, key: string?)
	local Decision = Enum.ProductPurchaseDecision
	local k = key or Cash.byRid(info.ProductId)
	if not k then
		warn("[Cash] 모르는 상품 번호", info.ProductId)
		return Decision.NotProcessedYet
	end
	local s = W.sessionOf(info.PlayerId)
	if not s or not s.acct or not s.loaded or s.guest then
		return Decision.NotProcessedYet -- 이 서버에 없거나 계정을 다 읽지 못했다 — 들어올 때 다시
	end
	if s.lunaBusy and lunaHeld(s) then
		return Decision.NotProcessedYet -- (2026-11-19 검토 ⑤: 보관함을 저장하는 중(루나 구매 · 선물) — 로블록스가 다시 보낸다. 그 저장이 실패해 보관함을 통째로 되돌리면 방금 더한 결제까지 지워질 수 있었다)
	end
	local acct = s.acct
	-- 루나 충전(2026-11-11): 묶음의 루나를 계정에 더하고 바로 저장(못 하면 되돌리고 NotProcessedYet — 로블록스가 다시 보낸다)
	if Cash.lunaPack(k) then
		local before, spentBefore = Cash.pack(acct.bm), acct.spent
		local ok, why = Cash.chargeLuna(acct, k, tostring(info.PurchaseId), W.now())
		if not ok then
			if why == "dup" then
				return Decision.PurchaseGranted -- 이미 더한 결제(로블록스가 다시 보냈다)
			end
			warn("[Cash] 루나를 더하지 못했다", k, why)
			return Decision.NotProcessedYet
		end
		acct.spent += math.max(0, math.floor(tonumber(info.CurrencySpent) or 0))
		if saveHeld(s) then
			addPending(info.PlayerId, k, -1)
			task.spawn(W.afterSpent, s)
			W.notify(s, k)
			return Decision.PurchaseGranted
		end
		acct.bm = Cash.unpack(before, Account.MAX)
		acct.spent = spentBefore
		return Decision.NotProcessedYet
	end
	local p = Cash.product(k)
	-- 한정 판매: 잡아 둔 것을 판 것으로 적는다(이미 준 결제 — 로블록스가 다시 보낸 것 — 은 다시 세지 않는다)
	local took = false
	if p and p.stock and not Cash.granted(acct.bm, tostring(info.PurchaseId)) then
		local done, rec = Store.stockTake(k, info.PlayerId, p.stock, CashServer.clock())
		if not done then
			return Decision.NotProcessedYet -- 기록에 닿지 못했다 — 로블록스가 다시 보낸다
		end
		took = true
		noteStock(k, rec)
	end
	local function untake()
		if took then
			local _, rec = Store.stockUntake(k, info.PlayerId, CashServer.clock(), CashServer.HOLD)
			noteStock(k, rec)
		end
	end
	-- 선물로 띄운 구매 창의 결제(2026-10-31): 받는 계정의 선물 상자에 넣고 산 사람의 계정에는 결제 번호만 남긴다
	local gift = acct.bm.gift
	if gift and gift.k == k then
		local pid = tostring(info.PurchaseId)
		if Cash.granted(acct.bm, pid) then
			return Decision.PurchaseGranted -- 이미 보낸 결제(로블록스가 다시 보냈다)
		end
		if not Store.bmGiftAdd(gift.uid, { k = k, rid = pid, from = s.name or "", to = gift.to, at = W.now() }) then
			untake()
			return Decision.NotProcessedYet -- 선물 상자에 닿지 못했다 — 로블록스가 다시 보낸다(같은 결제 번호는 상자에 한 번만 든다)
		end
		local spentBefore = acct.spent
		Cash.note(acct.bm, pid)
		acct.spent += math.max(0, math.floor(tonumber(info.CurrencySpent) or 0))
		acct.bm.gift = false
		if W.saveNow(s) then
			addPending(info.PlayerId, k, -1)
			task.spawn(W.afterSpent, s)
			CashServer.ping(gift.uid)
			W.giftSent(s, k, gift.to)
			return Decision.PurchaseGranted
		end
		local at = table.find(acct.bm.rec, pid)
		if at then
			table.remove(acct.bm.rec, at)
		end
		acct.spent, acct.bm.gift = spentBefore, gift
		untake()
		return Decision.NotProcessedYet
	end
	local before, spentBefore = Cash.pack(acct.bm), acct.spent
	local ok, why = Cash.grant(acct, k, tostring(info.PurchaseId), W.now(), Account.MAX, s.hero and s.hero.level)
	if not ok then
		if why == "dup" then
			return Decision.PurchaseGranted -- 이미 준 결제(로블록스가 다시 보냈다)
		end
		acct.bm = Cash.unpack(before, Account.MAX)
		warn("[Cash] 줄 수 없는 상품", k, why)
		untake()
		return Decision.NotProcessedYet
	end
	acct.spent += math.max(0, math.floor(tonumber(info.CurrencySpent) or 0))
	if s.hero and string.sub(k, 1, 6) == "wskin_" then
		s.hero.wskin = k -- 산 캐시 무기는 산 캐릭터가 바로 낀다(캐릭터마다 — 2026-11-03 · 계정의 것도 그대로: 아직 정하지 않은 캐릭터가 이어받는다)
	end
	if saveHeld(s) then
		addPending(info.PlayerId, k, -1)
		task.spawn(W.afterSpent, s)
		W.notify(s, k)
		return Decision.PurchaseGranted
	end
	acct.bm = Cash.unpack(before, Account.MAX)
	acct.spent = spentBefore
	untake()
	return Decision.NotProcessedYet
end

-- 보관함에 그 물건을 더 넣을 수 있나: 같은 물건의 줄이 있으면 거기에 더한다 · 없으면 새 줄(줄 수 Cash.BOX_MAX까지 — 넘는 줄은 저장을 읽을 때 버려진다)
local function boxFits(c, id: string): boolean
	for _, e in c.box do
		if e.id == id then
			return true
		end
	end
	return Cash.boxCount(c) < Cash.BOX_MAX
end

-- 쿠폰을 쓴다(2026-10-21 — 메뉴의 「쿠폰」 창): text = 적은 글 → { ok, why?, pet?, mount? }
--  틀린 번호는 1분에 다섯 번까지(번호를 마구 넣어 맞히지 못하게) · 준 것과 쓴 쿠폰을 한 번의 저장으로 함께 적는다(저장에 실패하면 되돌린다 — 결제와 같다)
Coupons.TRIES, Coupons.WINDOW = 5, 60
function CashServer.coupon(s, text: any)
	if not s or not s.acct or not s.loaded or s.guest then
		return { ok = false, why = "지금은 쓸 수 없다" }
	end
	local now = W.now()
	local tries = {}
	for _, t in s.couponTries or {} do
		if now - t < Coupons.WINDOW then
			table.insert(tries, t)
		end
	end
	s.couponTries = tries
	if #tries >= Coupons.TRIES then
		return { ok = false, why = "잠시 뒤에 다시 적어 주세요" }
	end
	local code = Cash.couponCode(text)
	local def = Coupons.find(code)
	-- 계정 확인 번호(ID-XXXXXX — 2026-12-29 S899 · Cash.linkCode): 처음 적으면 무엇인지 알려 주고(ask), 1분 안에 같은 번호로 한 번 더 누르면 적는다 —
	--  남이 준 번호를 쿠폰인 줄 알고 적어 제 계정이 남에게 이어지지 않게. 적은 수는 틀린 쿠폰과 같이 센다(1분에 다섯 번)
	local link = if def then nil else Cash.linkCode(code)
	if link then
		table.insert(tries, now)
		local ask = s.linkAsk
		if not (ask and ask.code == link and now - ask.at < Coupons.WINDOW) then
			s.linkAsk = { code = link, at = now }
			return { ok = false, ask = true, why = "내 계정을 확인하는 번호입니다. 내가 직접 받은 번호가 맞으면 「사용」을 한 번 더 누르세요." }
		end
		s.linkAsk = nil
		local got = Store.linkPut(s.player.UserId, link, now)
		if got == "ok" then
			return { ok = true, link = true }
		end
		return { ok = false, why = if got == "used" then "이미 쓰인 번호입니다. 새 번호를 받아 주세요." else "저장하지 못했다 — 잠시 뒤에 다시 적어 주세요" }
	end
	if not def then
		table.insert(tries, now)
		return { ok = false, why = "없는 쿠폰 번호다" }
	end
	if lunaHeld(s) then
		return { ok = false, why = "앞의 구매를 처리하는 중이다" } -- (2026-11-19 검토 ④: 보관함을 저장하는 사이에는 쿠폰도 받지 않는다 — 서로의 되돌리기가 상대의 것을 지우지 않게)
	end
	-- 물건(goods — 2026-12-16 S785): 가방의 그 탭에 자리가 없으면 보관함에 넣는다 — 보관함도 가득 찼으면(그 물건의 줄도 없고 줄 수가 BOX_MAX) 쿠폰을 쓰지 않는다(잃지 않게)
	local h = s.hero
	if def.goods and not s.acct.bm.coupons[def.code] then -- (이미 쓴 쿠폰이면 아래 Cash.redeem이 「이미 쓴 쿠폰이다」)
		for _, g in def.goods do
			if Items.goods(g.id) and not (h and Bag.room(h, g.id) >= g.n) and not boxFits(s.acct.bm, g.id) then
				return { ok = false, why = "가방과 보관함이 가득 찼다 — 자리를 비우고 다시 적어 주세요" }
			end
		end
	end
	local before = Cash.pack(s.acct.bm)
	local ok, got = Cash.redeem(s.acct, def, now)
	if not ok then
		return { ok = false, why = got }
	end
	-- 물건: 쓴 캐릭터의 가방에(그 탭에 다 들어가면) · 아니면 그 물건 모두 계정의 「보관함」에(상점 「보관함」 → 「받기」 — 어느 캐릭터든).
	--  받은 표시(Coupons.goodsKey)를 같은 저장에 적는다 — 이 표시가 없는 쓴 쿠폰은 로그인할 때 보관함에 넣어 준다(syncCoupons). 저장하지 못하면 가방에서 다시 뺀다(보관함 · 표시는 아래 unpack이 되돌린다)
	local goods, inBag = {}, {}
	for _, g in def.goods or {} do
		if Items.goods(g.id) then
			if h and Bag.room(h, g.id) >= g.n and Bag.give(h, g.id, g.n) then
				table.insert(inBag, g)
				table.insert(goods, { id = g.id, n = g.n })
			else
				Cash.toBox(s.acct.bm, g.id, g.n)
				table.insert(goods, { id = g.id, n = g.n, box = true })
			end
		end
	end
	if def.goods then
		s.acct.bm.coupons[Coupons.goodsKey(def.code)] = now
	end
	-- 칭호(2026-12-16 누적 접속 10만 기념 쿠폰): 지금 캐릭터에 — 이 계정에 이미 있으면(이 캐릭터 · 창고 · 다른 캐릭터) 주지 않는다(Titles.give).
	--  가방 「칭호」 탭이 찼으면(Titles.MAX) 계정의 칭호 창고에(창고지기에게서 꺼낸다). 같은 저장(saveNow = 계정 + 이 캐릭터)에 들어간다 — 저장하지 못하면 되돌린다
	local title, titleWas, boxed = nil, nil, false
	if def.title and h and h.titles and Titles.def(def.title) and not Titles.has(h, def.title) then
		titleWas = h.title
		if Titles.give(h, def.title) then
			title = def.title
		elseif h.titleBox then
			h.titleBox[def.title], title, boxed = true, def.title, true
		end
	end
	local saved = saveHeld(s)
	if not saved then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		if title and h then
			if boxed then
				h.titleBox[title] = nil
			else
				h.titles[title] = nil
				h.title = titleWas
			end
		end
		for _, g in inBag do
			Bag.take(h, g.id, g.n)
		end
		return { ok = false, why = "저장하지 못했다 — 잠시 뒤에 다시 적어 주세요" }
	end
	if got.pet or got.mount then
		W.notify(s, got.pet or got.mount) -- 화면이 가진 것을 다시 읽고 · 꺼낸 펫을 같은 맵의 사람들에게도
	end
	if (title or got.ntag or got.bubble or #goods > 0) and W.couponGot then
		W.couponGot(s, title, #inBag > 0) -- 칭호 알림 · 이름표(칭호 · 테두리)를 같은 맵의 사람들에게도 · 내 상태 · 가방(물건이 들어갔으면)
	end
	-- (title = 이번에 받은 칭호 — 이미 가졌으면 nil · goods = 받은 물건 { { id, n, box = 보관함에 넣었다 } … })
	return { ok = true, pet = got.pet, mount = got.mount, ntag = got.ntag, bubble = got.bubble, title = title, goods = if #goods > 0 then goods else nil }
end

-- 쓴 쿠폰의 보상을 지금의 목록에 맞춘다(계정을 읽었을 때 — 2026-10-21 사용자: "지금 내 테스트 계정에서 다시 쿠폰을 입력할수없어서 동글이는 사라지고, 재까마귀를 테스트할수도없어").
--  쿠폰 펫을 까망 동글이 → 아기 재까마귀로 바꾸며, 이미 쓴 계정에는 쓴 기록만 남고 펫이 없었다 → 쓴 쿠폰이 지금 주는 펫이 없으면 넣어 준다(꺼내 둔 펫이 없으면 꺼낸다). 바뀌었으면 true
function CashServer.syncCoupons(acct): boolean
	local c, changed = acct.bm, false
	local owed = {} -- 물건을 아직 받지 않은 쓴 쿠폰(아래 — 기록을 도는 동안 기록에 더하지 않게 따로 모은다)
	for code in c.coupons do
		local def = Coupons.find(code)
		if def and def.pet and Cash.PET[def.pet] and not c.pets[def.pet] then
			c.pets[def.pet] = true
			Cash.petAuto(c, def.pet)
			changed = true
		end
		if def and def.mount and Cash.MOUNT[def.mount] and not c.mounts[def.mount] then -- 쿠폰 탈것도 같이(2026-10-21)
			c.mounts[def.mount] = true
			c.mount = c.mount or def.mount
			changed = true
		end
		if def and def.ntag and Cash.NTAG[def.ntag] and not c.ntags[def.ntag] then -- 쿠폰 이름표 · 말풍선도(2026-12-16 10만 기념)
			c.ntags[def.ntag] = true
			changed = true
		end
		if def and def.bubble and Cash.BUBBLE[def.bubble] and not c.bubbles[def.bubble] then
			c.bubbles[def.bubble] = true
			changed = true
		end
		if def and def.goods and not c.coupons[Coupons.goodsKey(code)] then
			table.insert(owed, def)
		end
	end
	-- 쿠폰의 물건(2026-12-16 S785 — 10만 기념 쿠폰에 윤슬 조각 10개를 더하기 전에 쓴 계정): 계정의 「보관함」에 한 번(받은 표시를 적는다).
	--  보관함이 가득 차 넣을 수 없는 물건이 있으면 그 쿠폰은 표시하지 않고 다음 로그인에 다시
	for _, def in owed do
		local fits = true
		for _, g in def.goods do
			fits = fits and (not Items.goods(g.id) or boxFits(c, g.id))
		end
		if fits then
			for _, g in def.goods do
				if Items.goods(g.id) then
					Cash.toBox(c, g.id, g.n)
				end
			end
			c.coupons[Coupons.goodsKey(def.code)] = if W then W.now() else os.time()
			changed = true
		end
	end
	return changed
end

-- 탭이 바뀐 아이템(2026-12-16 S787 — 윤슬 조각 기타 → 소비): 캐릭터를 읽을 때 맞는 탭으로 옮기고(sim/bag.luau relocate), 맞는 탭이 가득해 남은 묶음은
--  계정의 「보관함」에 넣는다(상점의 보관함에서 꺼낸다 — 쿠폰의 물건과 같은 곳). 보관함도 가득하면 · 앞의 구매를 저장하는 중이면 그 칸에 그대로 두고 다음에 들어올 때 다시.
--  넣은 묶음 수(부른 쪽이 저장한다)
function CashServer.unstick(s, hero): number
	if not s.acct or lunaHeld(s) then
		return 0
	end
	local c = s.acct.bm
	return Bag.unstick(hero, function(id: string, n: number): boolean
		if not boxFits(c, id) then
			return false
		end
		Cash.toBox(c, id, n)
		return true
	end)
end

-- 레벨 순위 1위 선물(2026-10-25 사용자: "사슴 라이딩인데 하얀색+황금색으로 된 사슴라이딩하나 만들자 만렙 축하선물로줄거야" → 바로 "랭킹 1등으로 한사람만주는거야 백금사슴"):
--  탈것 가운데 free = "max"인 것(백금 사슴)을 레벨 순위 1위 한 사람에게만 — 처음으로 Lv.150에 오른 캐릭터(세계 기록 firstMax — 순위판 1위에 고정된 그 캐릭터)로 게임에 있는 계정.
--  (2026-10-24 기록 = 강타) · 기록이 아직 없는 서버에서는 처음 만렙이 적히는 순간 그 사람이 받는다. world.luau가 1초마다 부른다.
--  넣었으면 곧바로 저장하고 화면에 알린다(CashGot — 「레벨 순위 1위 선물」). 고른 탈것이 없으면 그것을 고른다. 넣었으면 그 탈것의 이름표, 아니면 nil
local Rank = require(lune.sim.rank)
-- 2위 · 3위(2026-10-26 사용자: "만렙 두번째, 세번째로 찍은 사람들한테 보상으로 줄거야 1등 황금사슴 들어간거처럼 2등 실버사슴 3등 동색사슴이야"):
--  free = "max2" · "max3" — 만렙에 오른 차례의 세계 기록(maxTen — server titles.luau)의 둘째 · 셋째 캐릭터. 1위는 그대로 처음 만렙의 기록(firstMax)
--  받는 것(같은 날 사용자: "1위는 금은동 다주고 2위는 은 동 주고 3위는 동 주고"): 1위 = 금 · 은 · 동 · 2위 = 은 · 동 · 3위 = 동
CashServer.RANK_GIFTS = { { "max", "max2", "max3" }, { "max2", "max3" }, { "max3" } }
-- Lv.200 랭킹 보상(2026-12-18 S804 사용자: "라이딩,의자 보상은 1,2,3등 줄거고 멋진라이딩,의자 설계해서 위엄있어야해 1,2,3,4,5 등 200렙 찍히자마자 정확하게
--  지급되어야하고 누락있으면안된다"): [순위] = 받는 것의 free(탈것 Cash.MOUNT · 의자 data/chair.generated의 free가 그 이름인 것 — 모두). 순위 = Lv.200에 오른 차례의 세계 기록(titles.luau cap)
--  금 · 은 · 동(2026-12-19 S804e 사용자: "라이딩, 의자 지금 금색인부분이 금, 은 , 동 으로 만들면된다"): top200 = 금(황금 달빛 그리폰 · 황금 만월 왕좌) ·
--  top200_2 = 은(실버 …) · top200_3 = 동(동색 …). 받는 것은 Lv.150 사슴(RANK_GIFTS)과 같은 길 — 1등 = 금 · 은 · 동 · 2등 = 은 · 동 · 3등 = 동
--  (제가 정한 것 — 사슴 때 사용자의 "1위는 금은동 다주고 2위는 은 동 주고 3위는 동 주고"를 그대로). 고른 탈것이 없으면 앞의 것(1등 = 금)을 고른다
--  4등 = 루비 달빛 그리폰(top200_4) · 5등 = 사파이어 달빛 그리폰(top200_5)(2026-12-29 S883 사용자: "그냥 그리핀 루비,사파이어 느낌으로 4,5등 만들자").
--  윗등수는 아래 것까지 모두 받는다(같은 날 사용자: "그럼 루비,사파이어 추가된것도 다 윗랭킹라인도 그 지급 되는거지?"): 1등 = 금 · 은 · 동 · 루비 · 사파이어 … 5등 = 사파이어. 왕좌(의자)는 1 ~ 3등만
CashServer.CAP_GIFTS = { { "top200", "top200_2", "top200_3", "top200_4", "top200_5" }, { "top200_2", "top200_3", "top200_4", "top200_5" }, { "top200_3", "top200_4", "top200_5" }, { "top200_4", "top200_5" }, { "top200_5" } }
-- 1 ~ 10등에게 하나 더(2026-12-24 S854 사용자: "랭킹 200찍는 1~10등까지 별개로 / 보상하나더주려고 그리핀 미니미 버전으로 / 펫만들어서줄거야"): free = top200_pet인 펫(design/ride.js).
--  위의 라이딩 · 의자와 따로 — 열 사람 모두 같은 펫 하나. 펫이 생기기 전에 기록된 사람도 다음에 들어올 때 받는다(기록을 보고 준다)
for rank = 1, Titles.CAPREC do
	CashServer.CAP_GIFTS[rank] = CashServer.CAP_GIFTS[rank] or {}
	table.insert(CashServer.CAP_GIFTS[rank], "top200_pet")
end
-- 순위 사슴(free = max · max2 · max3)의 이름표들(관리 창 「순위 사슴」 — 관리자가 모습을 본다)
function CashServer.rankMounts(): { string }
	local list = {}
	for id, def in Cash.MOUNT do
		if def.free == "max" or def.free == "max2" or def.free == "max3" then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end
-- 관리 창 「순위 선물」이 넣어 보는 것(2026-12-19 S804g — 사용자 "지금 그리폰이랑 의자랑 내가 확인해볼수가 없어 나도 받아서 확인을 해봐야 될거아니야"):
--  순위 사슴(free max · max2 · max3) + Lv.200 금 · 은 · 동 그리폰(free top200 · top200_2 · top200_3)의 탈것 이름표 · 같은 free의 의자(만월 왕좌 셋)
local PREVIEW_FREE = { max = true, max2 = true, max3 = true, top200 = true, top200_2 = true, top200_3 = true, top200_4 = true, top200_5 = true } -- (top200_4 · 5 = 루비 · 사파이어 그리폰 — 2026-12-29 S883)
function CashServer.rankGifts(): ({ string }, { string }, { string })
	local mounts, chairs, pets = {}, {}, {}
	for id, def in Cash.PET do
		if def.free == "top200_pet" then
			table.insert(pets, id)
		end
	end
	table.sort(pets)
	for id, def in Cash.MOUNT do
		if PREVIEW_FREE[def.free or ""] then
			table.insert(mounts, id)
		end
	end
	for _, def in ChairData.list do
		if PREVIEW_FREE[def.free or ""] then
			table.insert(chairs, def.id)
		end
	end
	table.sort(mounts)
	table.sort(chairs)
	return mounts, chairs, pets
end
function CashServer.maxGift(s): string?
	if not s.hero or not s.cid or not s.acct or not s.loaded or s.guest then
		return nil
	end
	local key = Rank.charKey(s.player.UserId, s.cid)
	local rank = nil
	local rec = require(script.Parent.firstMax).get()
	if rec and rec.key == key then
		rank = 1
	else
		local ten = require(script.Parent.titles).ten()
		if ten and ten[2] and ten[2].key == key then
			rank = 2
		elseif ten and ten[3] and ten[3].key == key then
			rank = 3
		end
	end
	if not rank then
		return nil -- 1 · 2 · 3위(만렙에 오른 차례)의 캐릭터가 아니다
	end
	local c = s.acct.bm
	local given = {}
	for _, want in CashServer.RANK_GIFTS[rank] do
		for id, def in Cash.MOUNT do
			if def.free == want and not c.mounts[id] then
				c.mounts[id] = true
				c.mount = c.mount or id -- (고른 탈것이 없으면 가장 높은 것 — 금 → 은 → 동의 차례로 넣는다)
				s.dirty = true
				table.insert(given, id)
			end
		end
	end
	if #given > 0 and W then
		-- (2026-11-19 review: this runs inside World.tick's loop over sessions - saving here suspended the whole tick mid-loop until the store answered. Save and notify in their own thread.)
		task.spawn(function()
			W.saveNow(s)
			for _, id in given do
				W.notify(s, id)
			end
		end)
	end
	return given[1]
end

-- Lv.200 1 ~ 3번째의 라이딩 · 의자(2026-12-18 S804 — 1초마다 그 사람마다: world.luau). 기록(titles.luau cap)의 1 ~ 3번째에 이 계정의 캐릭터가 있으면
--  CAP_GIFTS의 것을 계정에 넣는다(탈것 · 의자는 계정의 것 — 기록의 캐릭터가 아닌 다른 캐릭터로 들어와도 받는다 · 그 캐릭터가 지워져도 계정에 남는다).
--  가진 것은 다시 넣지 않는다 · 넣으면 곧바로 저장하고 알린다. 접속해 있지 않을 때 기록되었으면 다음에 들어올 때 받는다(누락 없음). 돌려주는 것: 넣은 것들
function CashServer.capGift(s): { string }
	if not s.hero or not s.acct or not s.loaded or s.guest or not s.player then
		return {}
	end
	local list = require(script.Parent.titles).cap()
	if typeof(list) ~= "table" then
		return {}
	end
	local uid = s.player.UserId
	local c = s.acct.bm
	local given = {}
	for rank, wants in CashServer.CAP_GIFTS do
		local rec = list[rank]
		if typeof(rec) == "table" and typeof(rec.key) == "string" and Rank.userOf(rec.key) == uid then
			for _, want in wants do
				for id, def in Cash.MOUNT do
					if def.free == want and not c.mounts[id] then
						c.mounts[id] = true
						c.mount = c.mount or id
						s.dirty = true
						table.insert(given, id)
					end
				end
				for id, def in Cash.PET do
					if def.free == want and not c.pets[id] then
						c.pets[id] = true
						Cash.petAuto(c, id) -- (꺼내 둔 펫이 없으면 바로 꺼낸다 — 산 펫 · 쿠폰 펫과 같다)
						s.dirty = true
						table.insert(given, id)
					end
				end
				for _, def in ChairData.list do
					if def.free == want then
						c.chairs = c.chairs or {}
						if not c.chairs[def.id] then
							c.chairs[def.id] = true
							s.dirty = true
							table.insert(given, def.id)
						end
					end
				end
			end
		end
	end
	if #given > 0 and W then
		task.spawn(function()
			W.saveNow(s)
			for _, id in given do
				W.notify(s, id)
			end
		end)
	end
	return given
end

-- 쿠폰 기록을 지운다(관리자 — 2026-10-21 사용자: "쿠폰 기록을 초기화해줘 쿠폰등록하는것부터 영상을찍어야해"): 쓴 쿠폰을 모두 잊고 쿠폰으로만 받는 펫 · 탈것(free)을 뺀다
--  (꺼내 둔 펫이면 넣고 · 고른 탈것이면 고르지 않은 것으로 — 타고 있었으면 내린다: 탄 동안인지는 서버의 s.riding이 bm.mount를 본다).
--  쿠폰을 처음 넣기 전의 계정으로 — 돌려주는 것: 지운 쿠폰의 수 · 뺀 펫 · 탈것의 수
function CashServer.resetCoupons(acct): (number, number)
	local c = acct.bm
	local codes, pets = 0, 0
	for code in c.coupons do
		c.coupons[code] = nil
		codes += 1
	end
	for id in c.pets do
		local def = Cash.PET[id]
		if def and def.free then
			c.pets[id] = nil
			pets += 1
			Cash.petRemove(c, id) -- (꺼내 둔 펫들에서도 — 2026-10-30)
		end
	end
	for id in c.mounts do
		local def = Cash.MOUNT[id]
		if def and def.free then
			c.mounts[id] = nil
			pets += 1
			if c.mount == id then
				c.mount = false
			end
		end
	end
	return codes, pets
end

-- 루나로 산다(2026-11-11 사용자: "지금 로벅스 물품들 모두 루나로 구매하는식으로" — 상점의 「구매」 · 로블록스의 구매 창은 뜨지 않는다).
--  서버가 본다: 계정 · 확률형의 로블록스 정책(ArePaidRandomItemsRestricted — 루나로도 막는다) · 로블록스에서 산 영구 패스 · 한도와 루나(sim Cash.buyLuna) ·
--  한정 판매(하나를 잡아 둔 뒤 판 것으로 적는다). 준 것 · 쓴 루나를 한 번의 저장으로 적고, 저장에 실패하면 모두 되돌린다(루나도 그대로). → true · 쓴 루나 / false · 까닭
--  qty = 몇 개(없으면 1 · 2026-12-14 S753 — sim Cash.buyLuna의 qty): n개도 루나 한 번 · 저장 한 번 · 실패하면 n개 모두 그대로
function CashServer.buy(s, key: any, qty: any?): (boolean, any)
	local p = Cash.product(key)
	if not p then
		return false, "없는 상품이다"
	elseif not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif not Cash.ready(p) then
		return false, "판매 준비 중" -- (게임에 아직 만들지 않은 것 — 루나가 모자란다는 말보다 먼저)
	elseif lunaHeld(s) then
		return false, "앞의 구매를 처리하는 중이다"
	end
	local RND = Cash.RULES.random
	if p.random and RND and RND.policy and typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true then
		return false, Cash.WORDS.randomBlocked or "로블록스 정책으로 이 계정은 확률형 상품을 살 수 없다"
	end
	if p.kind ~= "product" then
		return false, Cash.WORDS.passRobux or "영구 패스는 로벅스로 산다" -- (루나와 따로 — CashServer.promptPass)
	end
	local n = Cash.qtyArg(qty, Cash.qtyCap(key))
	if not n then
		return false, Cash.qtyOverWord(Cash.qtyCap(key))
	end
	local uid = s.player.UserId
	local now = W.now()
	-- 미리 본다(한정 판매의 하나를 잡기 전에 — 루나가 모자라거나 한도가 찼으면 잡지 않는다)
	local ok0, why0 = Cash.canBuy(s.acct, key, now, n - 1, Account.MAX)
	if not ok0 then
		return false, why0
	elseif (s.acct.bm.luna or 0) < (Cash.lunaPrice(key) or 0) * n then
		return false, Cash.WORDS.lunaShort
	end
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local held = false
	if p.stock then
		local got, rec = Store.stockHold(key, uid, p.stock, CashServer.clock(), CashServer.HOLD)
		noteStock(key, rec)
		if got == nil then
			s.lunaBusy = false
			return false, "지금은 남은 수를 확인할 수 없다 — 잠시 뒤에 다시"
		elseif not got then
			s.lunaBusy = false
			if typeof(rec) == "table" and rec.sold >= p.stock then
				return false, Cash.WORDS.soldOut
			end
			return false, "남은 것을 다른 분이 사는 중이다 — 잠시 뒤에 다시"
		end
		held = true
	end
	local function release()
		if held then
			local _, rec = Store.stockRelease(key, uid, CashServer.clock())
			noteStock(key, rec)
		end
	end
	local before = Cash.pack(s.acct.bm)
	local wskinBefore = s.hero and s.hero.wskin
	local ok, got = Cash.buyLuna(s.acct, key, now, Cash.lunaRid(now, uid), Account.MAX, s.hero and s.hero.level, n)
	if not ok then
		release()
		s.lunaBusy = false
		return false, got
	end
	local took = false
	if held then
		local done, rec = Store.stockTake(key, uid, p.stock, CashServer.clock())
		noteStock(key, rec)
		if not done then
			s.acct.bm = Cash.unpack(before, Account.MAX)
			release()
			s.lunaBusy = false
			return false, "지금은 남은 수를 확인할 수 없다 — 잠시 뒤에 다시"
		end
		took = true
	end
	if s.hero and string.sub(key, 1, 6) == "wskin_" then
		s.hero.wskin = key -- 산 캐시 무기는 산 캐릭터가 바로 낀다(로벅스로 산 때와 같다)
	end
	if W.saveNow(s) then
		s.lunaBusy = false
		W.notify(s, key)
		return true, got
	end
	s.acct.bm = Cash.unpack(before, Account.MAX)
	if s.hero then
		s.hero.wskin = wskinBefore
	end
	if took then
		local _, rec = Store.stockUntake(key, uid, CashServer.clock(), CashServer.HOLD)
		noteStock(key, rec)
		release()
	end
	s.lunaBusy = false
	return false, "저장하지 못했다 — 루나는 그대로다(잠시 뒤에 다시)"
end

-- 겨울 패스 프리미엄을 루나로 산다(2026-11-24 겨울 이벤트 — sim/winter.luau): 계정에 한 번 · 이벤트 동안만. 위의 CashServer.buy와 같은 차례 —
--  루나를 빼고(구매 기록에 k = "winterpass" · 뺀 수 · 남은 루나: Cash.addLuna) 프리미엄을 켠 뒤 바로 저장한다 · 저장하지 못하면 둘 다 되돌린다(루나는 그대로).
--  → true, 쓴 루나 / false, 까닭
function CashServer.winterPremium(s): (boolean, any)
	local Winter = require(lune.sim.winter)
	local WW = Winter.WORDS
	if not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif lunaHeld(s) then
		return false, "앞의 구매를 처리하는 중이다"
	end
	local now = W.now()
	s.acct.wn = s.acct.wn or Winter.new()
	local ok, why = Winter.canPremium(s.acct.wn) -- (이벤트의 기간은 Winter.clock으로 — 시험이 바꾼다 · now는 구매 기록의 때)
	if not ok then
		return false, if why == "have" then WW.premiumOwn else WW.off
	end
	local prem = Winter.premiumOf(s.acct.wn) -- 지금 장(1차 · 2차)의 프리미엄(2026-12-01 밤 — 장마다 따로 판다)
	local price = prem.luna
	if (s.acct.bm.luna or 0) < price then
		return false, WW.lunaShort
	end
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local before = Cash.pack(s.acct.bm)
	local wnBefore = Winter.pack(s.acct.wn)
	Cash.addLuna(s.acct, -price, prem.id, now)
	s.acct.wn.pass.prem = true
	if W.saveNow(s) then
		s.lunaBusy = false
		return true, price
	end
	s.acct.bm = Cash.unpack(before, Account.MAX)
	s.acct.wn = Winter.unpack(wnBefore)
	s.lunaBusy = false
	return false, "저장하지 못했다 — 루나는 그대로다(잠시 뒤에 다시)"
end

-- 영구 게임 패스의 구매 창을 띄운다(로벅스 — 루나와 따로 (2026-11-11 사용자: "패스는 아예 별도입니다 패스는 로벅스로 구매하게하면됩니다")): 게임에 만들어 둔 패스 · 로블록스 번호 · 아직 가지지 않은 것.
--  산 순간은 PromptGamePassPurchaseFinished가 효과를 얹고 알린다(아래 start) → true / false · 까닭
function CashServer.promptPass(s, key: any): (boolean, string?)
	local p = Cash.product(key)
	if not p or p.kind ~= "pass" then
		return false, "없는 패스다"
	elseif not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif not Cash.ready(p) then
		return false, "판매 준비 중"
	elseif CashServer.owns(s, key) then
		return false, "이미 가진 패스다"
	end
	local done, err = pcall(function()
		MarketplaceService:PromptGamePassPurchase(s.player, p.rid)
	end)
	if not done then
		warn("[Cash] 패스의 구매 창을 띄우지 못했다", key, err)
		return false, "구매 창을 띄우지 못했다"
	end
	return true
end

-- 루나 충전의 구매 창을 띄운다(2026-11-11 — 상점의 「루나 충전」 탭): 묶음에 로블록스 상품 번호가 있어야 한다. 더하는 것은 ProcessReceipt에서만 → true / false · 까닭
function CashServer.charge(s, key: any): (boolean, string?)
	local q = Cash.lunaPack(key)
	if not q then
		return false, "없는 루나 묶음이다"
	elseif not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif not Cash.packReady(q) then
		return false, "판매 준비 중"
	end
	local uid = s.player.UserId
	addPending(uid, key, 1)
	local done, err = pcall(function()
		MarketplaceService:PromptProductPurchase(s.player, q.rid)
	end)
	if not done then
		addPending(uid, key, -1)
		warn("[Cash] 충전의 구매 창을 띄우지 못했다", key, err)
		return false, "구매 창을 띄우지 못했다"
	end
	return true
end

-- ---------- 선물하기(2026-10-31 사용자: "달빛상점에 모든 품목을 아이템 선물을 할수있게 해줘 다른사람에게 선물을 보낼수있게") ----------
--  2026-11-11 루나부터: 보내는 사람의 루나로 산다(구매 창이 없다) — 값을 빼고 「보낼 선물」(giftOut)을 적어 저장한 뒤 받는 계정의 선물 상자에 넣는다(못 넣으면 giftTick이 다시).
--   영구 게임 패스는 선물하지 않는다(로벅스로 따로 — 로블록스가 남에게 사 주지 못하게 한다). 아래의 「구매 창」 이야기는 루나 전의 것(예전 결제가 다시 오면 processReceipt가 그대로 처리한다)
--  보내는 쪽: 상점 창의 「선물」 → 받는 사람의 닉네임 → CashServer.gift가 본다(선물할 수 있는 상품 · 로블록스 정책 · 나 아님 · 받는 계정의 한도 — 아직 받지 않은 선물까지 센다) →
--   띄운 선물을 계정에 적고(acct.bm.gift) 구매 창을 띄운다 → 결제가 오면(processReceipt) 받는 계정의 선물 상자(store.luau bmgift_)에 넣고 산 사람의 계정에는 결제 번호만 → 모든 서버에 알린다.
--  받는 쪽: 그 계정이 있는 서버가 들어온 뒤 한 번 · 소식이 오면 한 번(CashServer.giftTick) 상자를 읽어 계정에 넣고(Cash.grant — 결제 번호 "g" .. 번호) 저장한 뒤에 상자에서 지운다.
--  게임 패스(영구 패스 셋)는 로블록스가 남에게 사 주지 못하게 해 빠진다(Cash.giftable).
--  로블록스 정책(rules.gift.policy — 제가 정한 것): 유료 아이템을 거래할 수 없는 계정(IsPaidItemTradingAllowed = false)은 보내지도 받지도 못한다(경매장의 막기와 같은 대로)
local Format = require(lune.ui.format)
local GIFT = Cash.RULES.gift or { policy = true, max = 100 }
local GW = Cash.WORDS

-- 이 사람은 로블록스가 뽑기를 막은 계정인가(ArePaidRandomItemsRestricted — 뽑기 상자 · 윤슬 조각 · 상자 결과물을 보내지도 받지도 못한다 (2026-11-11 사용자: "선물이 가능하고 영국 18세이하라던가 그러면 선물이 안된다고떠야지"))
function CashServer.randomLocked(s): boolean
	return typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true
end
-- 이 사람은 로블록스 정책으로 선물을 보낼 수 없는가
function CashServer.giftLocked(s): boolean
	return GIFT.policy == true and typeof(s.policy) == "table" and s.policy.IsPaidItemTradingAllowed == false
end

-- 그 계정이 있는 서버에 「선물 상자를 열어 보라」고 알린다(관리자의 선물과 같은 소식 — gifts.luau)
function CashServer.ping(uid: number)
	local t = W.sessionOf(uid)
	if t then
		t.bmGiftDone = nil -- (이 서버에 있다 — 다음 1초에)
		t.bmGiftPing = (t.bmGiftPing or 0) + 1
	end
	task.spawn(function()
		require(script.Parent.gifts).ping(uid)
	end)
end

-- 받는 계정: 이 서버에 있으면 그 계정 · 아니면 저장된 것을 읽는다 → 계정(없으면 nil) · 읽지 못했는가
local function giftAccount(uid: number): (any, boolean)
	local t = W.sessionOf(uid)
	if t and t.acct and t.loaded and not t.guest then
		return t.acct, false
	end
	local data, failed = Store.loadAccount(uid)
	if failed then
		return nil, true
	end
	local ok, acct = pcall(Account.unpack, data)
	return if ok then acct else nil, false
end

-- 루나를 낸 선물을 받는 계정의 선물 상자에 넣는다(넣었으면 「보낼 선물」을 지우고 알린다 · 못 넣으면 giftTick이 다시) → 넣었는가
function CashServer.deliverGift(s): boolean
	local go = s and s.acct and s.acct.bm.giftOut
	if not go then
		return true
	end
	if not Store.bmGiftAdd(go.uid, { k = go.k, rid = go.rid, from = s.name or "", to = go.to, at = go.at }) then
		s.giftOutNext = os.clock() + 15
		return false
	end
	-- (같은 번호는 상자에 한 번만 든다 · 받는 쪽은 번호로 한 번만 받는다 — 지운 것이 저장되기 전에 서버가 꺼져 다시 넣어도 두 번 받지 않는다)
	if s.acct.bm.giftOut ~= go then
		return true -- (넣는 사이에 다른 길 — giftTick · 방금 보낸 길 — 이 먼저 넣고 지웠다 · 그 뒤에 새 선물을 보냈을 수도 있다: 남의 것을 지우지 않는다 — 2026-12-12 S735)
	end
	s.acct.bm.giftOut = false
	s.dirty = true
	CashServer.ping(go.uid)
	W.giftSent(s, go.k, go.to)
	return true
end

-- 루나로 선물한다 → 보냈는가 · 까닭 · 받는 사람의 닉네임 · 쓴 루나
--  qty = 몇 개(없으면 1 · 2026-12-14 S753): 받는 사람의 한도를 그 수로 본다(아직 받지 않은 같은 선물의 수도 더해) · 값 x qty · 받는 상자에 하나("x<n>:<열쇠>")
function CashServer.gift(s, key: any, to: any, qty: any?): (boolean, string?, string?, number?)
	local p = Cash.product(key)
	local n = Cash.qtyArg(qty, Cash.qtyCap(key))
	if not p or not Cash.giftable(key) then
		return false, GW.giftCant
	elseif not n then
		return false, Cash.qtyOverWord(Cash.qtyCap(key))
	elseif not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif CashServer.giftLocked(s) then
		return false, GW.giftPolicy
	elseif p.random and CashServer.randomLocked(s) then
		return false, GW.giftRandomBox -- (뽑기 제한 계정 — 2026-11-11)
	elseif s.acct.bm.giftOut or lunaHeld(s) then
		return false, GW.giftSending or GW.giftBusy
	end
	local name = if typeof(to) == "string" then string.gsub(string.gsub(to, "^[ \t]+", ""), "[ \t]+$", "") else ""
	if name == "" or #name > 60 then
		return false, GW.giftNeedName
	end
	local uid = Store.nameOwner(Account.nameKey(name))
	if uid == false then
		return false, GW.giftRead
	elseif typeof(uid) ~= "number" then
		return false, Format.fill(GW.giftNoName, { name = name })
	end
	local buyer = s.player.UserId
	if uid == buyer then
		return false, GW.giftSelf
	elseif (s.acct.bm.luna or 0) < (Cash.lunaPrice(key) or 0) * n then
		return false, GW.lunaShort
	end
	local acct, failed = giftAccount(uid)
	if failed then
		return false, GW.giftRead
	elseif not acct then
		return false, Format.fill(GW.giftNoName, { name = name })
	elseif GIFT.policy == true and acct.bm.lock == true then
		return false, GW.giftPolicyTo
	elseif p.random and acct.bm.rlock == true then
		return false, GW.giftRandomBoxTo -- (받는 사람이 뽑기 제한 계정 — 들어올 때 giftTick이 적어 둔 값)
	end
	local okList, list = Store.bmGiftList(uid)
	if not okList then
		return false, GW.giftRead
	elseif #list >= (GIFT.max or 100) then
		return false, GW.giftBox
	end
	local wait = 0
	for _, g in list do
		local gq, gk = Cash.qtyOf(g.k)
		if gk == key then
			wait += gq -- (아직 받지 않은 같은 선물도 한도에 센다 — 수를 적은 선물은 그 수만큼 · 2026-12-14 S753)
		end
	end
	local ok, why = Cash.canBuy(acct, key, W.now(), wait + n - 1, Account.MAX)
	if not ok then
		return false, Format.fill(GW.giftTo, { why = why or "" })
	end
	-- (2026-11-19 검토 ⑤: 위의 검사 뒤로 저장소에 세 번 묻는다(기다림) — 그 사이 다른 선물 요청이 먼저 들어와 저장 중일 수 있다. 여기서 다시 보고, 남의 표시는 내리지 않는다:
	--  그 전에는 둘째 요청이 payGift에서 떨어지며 첫째 요청의 표시를 내려, 첫째의 저장이 끝나기 전에 보관함의 문이 열렸다)
	if s.lunaBusy or s.acct.bm.giftOut then
		return false, GW.giftSending or GW.giftBusy
	end
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local before = Cash.pack(s.acct.bm)
	local now = W.now()
	local paid, spent = Cash.payGift(s.acct, key, uid, name, Cash.lunaRid(now, buyer), now, n)
	if not paid then
		s.lunaBusy = false
		return false, spent
	end
	if not W.saveNow(s) then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		s.lunaBusy = false
		return false, "저장하지 못했다 — 루나는 그대로다(잠시 뒤에 다시)"
	end
	s.lunaBusy = false
	CashServer.deliverGift(s) -- (못 넣었으면 giftTick이 15초 뒤에 다시 — 루나는 이미 냈고 선물은 반드시 간다)
	return true, nil, name, spent
end

-- 가방의 안 연 상자를 여러 개 한 번에 연다(2026-12-14 S753 — 사용자 "여러개한번에깔수있고" · 가방 상세 판의 「여러 개 열기」 → 수량 창 → Cash "open" { id, n }):
--  sim Cash.openBoxes(하나씩 여는 것과 같은 셈) → 바로 저장(그동안 표시 — 다른 캐시 · 아이템 요청이 보관함을 건드리지 않게) → 뽑기 연출(CashGot <상자> { boxes = 나온 것들 }).
--  저장하지 못하면 계정의 것을 그 전으로 되돌리고 상자를 가방에 돌려준다(그 사이 가방이 찼으면 구매 보관함에 — 잃지 않는다). → true · 나온 것들 / false · 까닭
function CashServer.openBag(s, itemId: any, qty: any): (boolean, any)
	if not s.hero or not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif not s.hero.alive then
		return false, "쓰러져 있을 때는 열 수 없다"
	elseif lunaHeld(s) then
		return false, "앞의 구매를 처리하는 중이다"
	end
	local def = if typeof(itemId) == "string" then Items.goods(itemId) else nil
	local before = Cash.pack(s.acct.bm)
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local ok, list = Cash.openBoxes(s.hero, s.acct, itemId, qty)
	if not ok then
		s.lunaBusy = false
		return false, list
	end
	s.dirty = true
	local saved = W.saveNow(s)
	if not saved then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		if not Bag.give(s.hero, itemId, #list) then
			Cash.toBox(s.acct.bm, itemId, #list)
		end
		s.lunaBusy = false
		return false, Cash.WORDS.openSave or "저장하지 못했다 — 상자는 그대로다(잠시 뒤에 다시)"
	end
	s.lunaBusy = false
	if W.boxesOpened then
		W.boxesOpened(s, def.box, list)
	end
	return true, list
end

-- 꺼낸 상자 결과물을 선물한다 (2026-11-11 사용자: "꺼내팔기 한다음에 경매장에 거래가능하게만들면된다 선물하기도 가능하게"):
--  가방의 bm_cos_<이름> 하나 → 받는 사람의 선물 상자("cos:<이름>") → 받으면 보관함에 그 물건(쓰면 계정 · 경매장).
--  막는 것: 로블록스 정책 — 보내는 쪽 · 받는 쪽 모두 유료 아이템 거래 제한(lock) · 뽑기 제한(rlock) · 나에게 · 없는 닉네임 · 받는 상자가 가득 · 앞의 선물을 넣는 중.
--  가방에서 빼고 「보낼 선물」을 적어 저장한 뒤 넣는다(저장에 실패하면 가방 · 계정을 되돌린다 · 못 넣으면 giftTick이 다시) → 보냈는가 · 까닭 · 받는 사람의 닉네임
--  qty = 몇 개(없으면 1 · 2026-12-14 S753): 가방에서 n개 · 받는 상자에 하나("x<n>:cos:<이름>") · 받으면 보관함에 n개
function CashServer.giftItem(s, itemId: any, to: any, qty: any?): (boolean, string?, string?)
	local g = if typeof(itemId) == "string" then Items.goods(itemId) else nil
	local n = Cash.qtyArg(qty, Cash.QTY_MAX)
	if not g or g.kind ~= "bmCos" then
		return false, GW.giftCant
	elseif not n then
		return false, Cash.qtyOverWord(Cash.QTY_MAX)
	elseif not s.hero or not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif CashServer.giftLocked(s) then
		return false, GW.giftPolicy
	elseif typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true then
		return false, GW.giftRandom
	elseif s.acct.bm.giftOut or lunaHeld(s) then
		return false, GW.giftSending or GW.giftBusy
	elseif Bag.count(s.hero, itemId) < n then
		return false, GW.giftNoItem
	elseif Bag.countFree(s.hero, itemId) < n then
		return false, Bag.LOCKED -- (잠긴 것뿐이다 — 2026-11-11)
	end
	local name = if typeof(to) == "string" then string.gsub(string.gsub(to, "^[ \t]+", ""), "[ \t]+$", "") else ""
	if name == "" or #name > 60 then
		return false, GW.giftNeedName
	end
	local uid = Store.nameOwner(Account.nameKey(name))
	if uid == false then
		return false, GW.giftRead
	elseif typeof(uid) ~= "number" then
		return false, Format.fill(GW.giftNoName, { name = name })
	end
	local sender = s.player.UserId
	if uid == sender then
		return false, GW.giftSelf
	end
	local acct, failed = giftAccount(uid)
	if failed then
		return false, GW.giftRead
	elseif not acct then
		return false, Format.fill(GW.giftNoName, { name = name })
	elseif GIFT.policy == true and acct.bm.lock == true then
		return false, GW.giftPolicyTo
	elseif acct.bm.rlock == true then
		return false, GW.giftRandomTo
	end
	local okList, list = Store.bmGiftList(uid)
	if not okList then
		return false, GW.giftRead
	elseif #list >= (GIFT.max or 100) then
		return false, GW.giftBox
	end
	if s.lunaBusy or s.acct.bm.giftOut then -- (same re-check as CashServer.gift: the lookups above yield)
		return false, GW.giftSending or GW.giftBusy
	end
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local before = Cash.pack(s.acct.bm)
	local now = W.now()
	local ok, why = Cash.giftItemOut(s.acct, s.hero, itemId, uid, name, Cash.lunaRid(now, sender), now, n)
	if not ok then
		s.lunaBusy = false
		return false, why
	end
	if not W.saveNow(s) then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		if not Bag.give(s.hero, itemId, n) then
			Cash.toBox(s.acct.bm, itemId, n) -- (그 사이 가방이 찼으면 구매 보관함으로 — 잃지 않는다)
		end
		s.lunaBusy = false
		return false, "저장하지 못했다 — 물건은 그대로다(잠시 뒤에 다시)"
	end
	s.lunaBusy = false
	CashServer.deliverGift(s) -- (못 넣었으면 giftTick이 15초 뒤에 다시 — 가방에서는 이미 뺐고 선물은 반드시 간다)
	return true, nil, name
end

-- 겨울 패스 프리미엄을 선물한다(2026-12-04 S615 — 사용자: "지금 패스 선물하기 안된다는데?" → "겨울패스 프리미엄 말하는거야"):
--  겨울 창 「겨울 패스」의 「선물하기」 → 닉네임 → 지금 장의 프리미엄 값(루나)을 보내는 사람이 내고 받는 사람의 선물 상자에 "wnprem:<장>"(위 CashServer.gift와 같은 길 —
--  「보낼 선물」을 적어 저장한 뒤 넣는다 · 못 넣으면 giftTick이 다시). 받는 쪽은 claimGifts가 그 장의 프리미엄을 켠다(sim/winter.luau Winter.giftPremium).
--  막는 것: 이벤트 밖 · 로블록스 정책(보내는 쪽 · 받는 쪽 — 유료 아이템 거래 제한) · 나에게 · 없는 닉네임 · 루나가 모자람 · 받는 사람이 그 장의 프리미엄을 이미 가짐 ·
--   같은 선물이 받는 상자에 이미 기다림 · 받는 상자가 가득 · 앞의 선물을 넣는 중 → 보냈는가 · 까닭 · 받는 사람의 닉네임 · 쓴 루나
function CashServer.winterPremiumGift(s, to: any): (boolean, string?, string?, number?)
	local Winter = require(lune.sim.winter)
	local WW = Winter.WORDS
	if not s.acct or not s.loaded or s.guest then
		return false, "계정을 읽지 못했다"
	elseif CashServer.giftLocked(s) then
		return false, GW.giftPolicy
	elseif s.acct.bm.giftOut or lunaHeld(s) then
		return false, GW.giftSending or GW.giftBusy
	end
	s.acct.wn = s.acct.wn or Winter.new()
	local at = Winter.nowOf(s.acct.wn) -- (관리자의 미리 보기 날짜 — 보내는 사람의 것)
	if not Winter.on(at) then
		return false, WW.off
	end
	local n = Winter.phaseOf(at)
	local key = Winter.giftKey(n)
	local price = Winter.PASSES[n].premium.luna
	local name = if typeof(to) == "string" then string.gsub(string.gsub(to, "^[ \t]+", ""), "[ \t]+$", "") else ""
	if name == "" or #name > 60 then
		return false, GW.giftNeedName
	end
	local uid = Store.nameOwner(Account.nameKey(name))
	if uid == false then
		return false, GW.giftRead
	elseif typeof(uid) ~= "number" then
		return false, Format.fill(GW.giftNoName, { name = name })
	end
	if uid == s.player.UserId then
		return false, WW.premiumGiftSelf or GW.giftSelf
	elseif (s.acct.bm.luna or 0) < price then
		return false, WW.lunaShort
	end
	local acct, failed = giftAccount(uid)
	if failed then
		return false, GW.giftRead
	elseif not acct then
		return false, Format.fill(GW.giftNoName, { name = name })
	elseif GIFT.policy == true and acct.bm.lock == true then
		return false, GW.giftPolicyTo
	elseif Winter.hasPremium(acct.wn, n) then
		return false, Format.fill(WW.premiumGiftHave, { to = name, name = Winter.giftName(n) })
	end
	local okList, list = Store.bmGiftList(uid)
	if not okList then
		return false, GW.giftRead
	elseif #list >= (GIFT.max or 100) then
		return false, GW.giftBox
	end
	for _, g in list do
		if g.k == key then
			return false, Format.fill(WW.premiumGiftWait, { to = name, name = Winter.giftName(n) }) -- (누가 먼저 보낸 같은 프리미엄이 아직 받기를 기다린다 — 두 번 사지 않게)
		end
	end
	if s.lunaBusy or s.acct.bm.giftOut then -- (위의 물음들이 기다리는 사이 — CashServer.gift와 같은 다시 보기)
		return false, GW.giftSending or GW.giftBusy
	end
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local before = Cash.pack(s.acct.bm)
	local now = W.now()
	local paid, spent = Cash.payGiftAs(s.acct, key, price, uid, name, Cash.lunaRid(now, s.player.UserId), now)
	if not paid then
		s.lunaBusy = false
		return false, spent
	end
	if not W.saveNow(s) then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		s.lunaBusy = false
		return false, "저장하지 못했다 — 루나는 그대로다(잠시 뒤에 다시)"
	end
	s.lunaBusy = false
	CashServer.deliverGift(s) -- (못 넣었으면 giftTick이 15초 뒤에 다시 — 루나는 이미 냈고 선물은 반드시 간다)
	return true, nil, name, spent
end

-- 받은 프리미엄 선물(위): 같은 선물 번호는 한 번 · 그 장의 프리미엄을 켜고, 못 켜면(이미 있다 · 이벤트가 끝났다) 그 값의 루나로 → 넣었는가 · 까닭 · 루나로 받은 수
local function claimPremium(acct, g, n: number): (boolean, string?, number)
	local Winter = require(lune.sim.winter)
	local rid = "g" .. tostring(g.rid)
	if Cash.granted(acct.bm, rid) then
		return false, "dup", 0
	end
	acct.wn = acct.wn or Winter.new()
	local res = Winter.giftPremium(acct.wn, n)
	local luna = if res == "prem" then 0 else (Winter.PASSES[n].premium.luna or 0)
	Cash.gotGiftAs(acct, g.k, rid, W.now(), luna)
	return true, nil, luna
end

-- 받은 선물을 계정에 넣는다(그 계정이 있는 서버 — giftTick이 부른다)
local function claimGifts(s)
	local uid = s.player.UserId
	local ping = s.bmGiftPing or 0 -- (2026-12-12 S735: 상자를 여는 사이에 온 소식 — 끝나고 한 번 더 연다. 전에는 「다 열었다」로 덮여 둘째 선물이 다음 접속까지 오지 않았다)
	local ok, list = Store.bmGiftList(uid)
	if not ok then
		s.bmGiftNext = os.clock() + 30
		return
	end
	if #list == 0 or W.sessionOf(uid) ~= s then
		s.bmGiftDone = (#list == 0 and (s.bmGiftPing or 0) == ping) or nil
		return
	end
	if s.lunaBusy and lunaHeld(s) then
		s.bmGiftNext = os.clock() + 5 -- 보관함을 저장하는 중이면 조금 뒤에(2026-11-19 검토 ⑤)
		return
	end
	local acct = s.acct
	local Winter = require(lune.sim.winter)
	local before, done, got = Cash.pack(acct.bm), {}, {}
	local wnBefore = if acct.wn then Winter.pack(acct.wn) else nil -- (겨울 패스 프리미엄의 선물이 켠 것도 저장하지 못하면 되돌린다 — 2026-12-04 S615)
	local wnGot = false
	local rlocked = typeof(s.policy) == "table" and s.policy.ArePaidRandomItemsRestricted == true
	for _, g in list do
		local put, why = nil, "hold" -- (뽑기 제한 계정은 상자 결과물을 받지 않는다 — 상자에 남는다 · 2026-11-11)
		local _, gk = Cash.qtyOf(g.k) -- (수를 적은 선물 "x<n>:<열쇠>"는 안의 열쇠로 본다 — 2026-12-14 S753)
		local pg = Cash.product(gk)
		local wnN = Winter.giftOf(g.k)
		if wnN then
			local luna
			put, why, luna = claimPremium(acct, g, wnN) -- (겨울 패스 프리미엄 — 위)
			g.luna = luna
			wnGot = wnGot or (put == true and luna == 0)
		elseif not (rlocked and (Cash.cosGiftOf(gk) or Cash.boxGiftOf(gk) or (pg and pg.random))) then -- (뽑기 상자 · 윤슬 조각 · 상자 결과물)
			put, why = Cash.grant(acct, g.k, "g" .. g.rid, W.now(), Account.MAX, s.hero and s.hero.level)
		end
		if put then
			done[g.rid] = true
			table.insert(got, g)
		elseif why == "dup" then
			done[g.rid] = true -- (넣고 저장까지 했는데 상자에서 지우지 못했던 것)
		elseif why ~= "hold" then
			warn("[Cash] 선물을 넣지 못했다", g.k, why)
		end
	end
	if #got > 0 and not saveHeld(s) then
		acct.bm = Cash.unpack(before, Account.MAX)
		acct.wn = if wnBefore then Winter.unpack(wnBefore) else nil
		s.bmGiftNext = os.clock() + 30
		return
	end
	if next(done) then
		Store.bmGiftRemove(uid, done)
	end
	s.bmGiftDone = (s.bmGiftPing or 0) == ping or nil
	if wnGot and s.hero and acct.wn then
		Winter.apply(acct.wn, s.hero, s.cid) -- 프리미엄의 덤(사냥 경험치)을 바로 붙인다
	end
	for _, g in got do
		W.giftGot(s, g.k, g.from, if g.luna and g.luna > 0 then { luna = g.luna } else nil)
	end
end

-- 뽑기 겹침의 자동 보상(2026-11-10 사용자: "그사람이 가지고있는 캐시템이랑 산 상자를 비교하면 얼마나 사라졌는지 알수있는거아니야? 정확히 파악해야 내가 보상을하지 이거 엄청 큰문제야"):
--  세계에 들어온 뒤 한 번(world.luau의 1초 셈) — modules/dupfixBuys.luau(로블록스 판매 기록의 산 수)와 이 계정의 가진 것으로 sim/cash.luau Cash.dupfixAuto →
--  넣은 것이 있으면 바로 저장(못 하면 되돌리고 30초 뒤 다시) · 상자마다 화면 위 알림 「겹침 보상」(CashGot "dupfix:<상자>:<수>" — 선물로 받은 겹침 보상과 같은 알림)
function CashServer.dupfixAuto(s)
	if not s or s.fixDone or not s.acct or not s.loaded or s.guest or os.clock() < (s.fixNext or 0) then
		return
	end
	if s.lunaBusy and lunaHeld(s) then
		s.fixNext = os.clock() + 5 -- 보관함을 저장하는 중이면 조금 뒤에(2026-11-19 검토 ⑤)
		return
	end
	local DATA = require(script.Parent.dupfixBuys)
	local buy = DATA.buys[s.player.UserId]
	if not buy then
		s.fixDone = true
		return
	end
	local before = Cash.pack(s.acct.bm)
	local added = {}
	for _, r in Cash.dupfixAuto(s.acct.bm, buy, DATA.upTo, W.now()) do
		if r.add > 0 then
			table.insert(added, r)
		end
	end
	if #added > 0 and not saveHeld(s) then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		s.fixNext = os.clock() + 30
		return
	end
	s.fixDone = true
	for _, r in added do
		-- 원래 상품으로 준 것 = "fixitem:<아이템>:<수>"(그 아이템 · 이제 가진 수를 알린다) · 선택상자 = "dupfix:<상자>:<수>"
		W.giftGot(s, if r.sure then Cash.fixItemKey(r.sure, r.add) else Cash.dupfixKey(r.box, math.min(r.add, Cash.DUPFIX_MAX)), "운영자")
	end
end

-- 상자 판매 바로잡기(2026-11-10 사용자: "다시 다뺏고 안연상자를 산것보다 카테고리별로 +3인거야 그리고 상자별로 선택상자를 주는걸로"):
--  계정을 읽은 직후 한 번(world.luau — 결제를 받기 전) · modules/dupfixBuys.luau에 있는 사람만 · sim/cash.luau Cash.boxReset → 바로 저장(못 하면 되돌리고 다음 접속 때 다시).
--  했으면 true(세계에 들어오면 알림 — s.resetNote)
function CashServer.boxReset(s): boolean
	if not s or not s.acct or not s.loaded or s.guest then
		return false
	end
	local DATA = require(script.Parent.dupfixBuys)
	local buy = DATA.buys[s.player.UserId]
	if not buy then
		return false
	end
	local before = Cash.pack(s.acct.bm)
	local done = Cash.boxReset(s.acct.bm, buy, W.now(), DATA.reset or 1)
	if not done then
		return false
	end
	if not W.saveNow(s) then
		s.acct.bm = Cash.unpack(before, Account.MAX)
		return false
	end
	s.resetNote = true
	return true
end

-- 사람마다 1초에 한 번(world.luau): 이 계정의 로블록스 정책을 계정에 적고(남이 선물할 때 본다) · 들어온 뒤 한 번 · 소식이 오면 한 번 선물 상자를 연다
function CashServer.giftTick(s)
	if not s or not s.acct or not s.loaded or s.guest then
		return
	end
	if typeof(s.policy) == "table" then
		local lock = s.policy.IsPaidItemTradingAllowed == false
		if s.acct.bm.lock ~= lock then
			s.acct.bm.lock = lock
			s.dirty = true
		end
		local rlock = s.policy.ArePaidRandomItemsRestricted == true -- (뽑기 제한 — 남이 상자 결과물을 선물할 때 본다 · 2026-11-11)
		if s.acct.bm.rlock ~= rlock then
			s.acct.bm.rlock = rlock
			s.dirty = true
		end
	end
	-- 루나를 낸 선물을 아직 넣지 못했으면 다시 넣어 본다(2026-11-11 — 15초마다)
	--  (2026-12-12 S735: 값을 치른 것을 저장하는 중 — lunaHeld — 이면 기다린다. 전에는 저장이 끝나기 전에 넣을 수 있어, 저장에 실패해 루나를 되돌려 준 선물도 받는 사람에게 갔다)
	if s.acct.bm.giftOut and not s.giftOutBusy and not lunaHeld(s) and os.clock() >= (s.giftOutNext or 0) then
		s.giftOutBusy = true
		task.spawn(function()
			local ok, err = pcall(CashServer.deliverGift, s)
			s.giftOutBusy = false
			if not ok then
				warn("[Cash] 선물 보내기: " .. tostring(err))
				s.giftOutNext = os.clock() + 15
			end
		end)
	end
	if s.bmGiftDone or s.bmGiftBusy or os.clock() < (s.bmGiftNext or 0) then
		return
	end
	s.bmGiftBusy = true
	task.spawn(function()
		local ok, err = pcall(claimGifts, s)
		s.bmGiftBusy = false
		if not ok then
			warn("[Cash] 선물 상자: " .. tostring(err))
			s.bmGiftNext = os.clock() + 30
		end
	end)
end

-- 상품의 실제 값(로블록스 — 대시보드에서 바꾼 값 · 가격 실험이 있으면 그 값). 못 읽은 상품은 화면이 설계의 값을 쓴다
--  로블록스 문서: MarketplaceService:GetProductInfoAsync(번호, Enum.InfoType.Product).PriceInRobux(GetProductInfo는 낡은 이름)
--  2026-10-21 사용자 "달빛상점 로딩 너무길다": 전에는 상점에 들어갈 때(prices()) 상품 열일곱을 하나씩 차례로 물어 그 답을 다 받을 때까지 상점이 열리지 않았다
--   (10분마다 한 번 · 하나도 못 읽으면 들어갈 때마다) → 이제는 서버가 켜질 때 뒤에서 한꺼번에(상품마다 따로) 묻고 10분마다 뒤에서 새로 받는다. prices()는 기다리지 않고 받아 둔 것을 준다
local PRICE_KEEP, PRICE_RETRY = 600, 30 -- 새로 받는 사이(초) · 하나도 못 읽었을 때 다시 묻는 사이(초)
local priceOf = {}
local priceBusy = false
local function fetchPrices()
	if priceBusy then
		return 0
	end
	priceBusy = true
	local left, got = 0, 0
	for _, p in Cash.PRODUCTS do
		if typeof(p.rid) == "number" and p.rid > 0 then
			left += 1
			task.spawn(function()
				local ok, info = pcall(function()
					-- 게임 패스는 InfoType.GamePass로 읽는다(로블록스 문서 「game passes」 — 2026-10-22: 전에는 모두 Product로 읽어 패스의 값을 못 읽었다)
					return MarketplaceService:GetProductInfoAsync(p.rid, if p.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
					priceOf[p.id] = info.PriceInRobux
					got += 1
				end
				left -= 1
			end)
		end
	end
	for _, q in Cash.LUNA.packs do -- 루나 묶음(2026-11-11 — 개발자 상품)
		if Cash.packReady(q) then
			left += 1
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(q.rid, Enum.InfoType.Product)
				end)
				if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
					priceOf[q.id] = info.PriceInRobux
					got += 1
				end
				left -= 1
			end)
		end
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	priceBusy = false
	return got
end
CashServer.fetchPrices = fetchPrices
function CashServer.prices(): { [string]: number }
	return priceOf
end
-- 뒤에서 값을 받아 두기 시작한다(CashServer.start가 부른다 — 서버가 켜질 때)
local function keepPrices()
	task.spawn(function()
		while true do
			local got = fetchPrices()
			task.wait(if got > 0 then PRICE_KEEP else PRICE_RETRY)
		end
	end)
end

-- 게임 패스를 가졌는가(들어올 때 · 산 순간 — 로블록스가 산 기록을 주지 않으니 물어서 기억한다)
--  「가졌다」는 그 접속 내내 기억한다. 「안 가졌다」는 RECHECK초가 지나면 다시 묻는다(2026-10-24 사용자: "게임 밖에서 로블록스 측에서 패스결제하면 게임에서 패스 구매한걸로 적용이 안된다" —
--  전에는 들어올 때 한 번 물은 「안 가졌다」를 접속이 끝날 때까지 기억해, 게임 안에 있는 동안 로블록스 웹의 게임 페이지에서 산 패스는 다시 들어오기 전까지 적용되지 않았다.
--  로블록스의 그 함수도 「안 가졌다」는 잠깐만 기억한다고 한다 — DevForum의 보고, 공식 문서에는 적혀 있지 않다)
CashServer.RECHECK = 30
function CashServer.owns(s, key: string): boolean
	local p = Cash.product(key)
	if not p or p.kind ~= "pass" then
		return false
	end
	if not (typeof(p.rid) == "number" and p.rid > 0) then
		return s ~= nil and s.acct ~= nil and Cash.passGiven(s.acct.bm, key) -- (관리자가 준 패스 — 2026-12-06)
	end
	s.passes = s.passes or {}
	s.passAsked = s.passAsked or {}
	if s.passes[key] == true then
		return true
	end
	-- 관리자가 준 패스(2026-12-06 — sim/cash.luau Cash.givePass): 로블록스에 묻지 않고 가진 것으로 친다
	if s.acct and Cash.passGiven(s.acct.bm, key) then
		s.passes[key] = true
		return true
	end
	local now = os.clock()
	if s.passes[key] == false and now - (s.passAsked[key] or -math.huge) < CashServer.RECHECK then
		return false
	end
	s.passAsked[key] = now
	local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, s.player.UserId, p.rid)
	if not ok then
		return s.passes[key] == true -- 물어보지 못했다 — 다음에 다시
	end
	s.passes[key] = has == true
	return s.passes[key]
end

-- 가지지 않았던 패스를 다시 물어, 새로 가진 것이 있으면 효과를 얹고 알린다(「구매가 적용되었다」 · 버프 줄의 「영구」). 새로 가진 패스의 목록
function CashServer.recheck(s): { string }
	if not s or not s.hero or s.guest then
		return {}
	end
	local before = table.clone(s.passes or {})
	CashServer.applyPasses(s)
	local got = {}
	for k, v in s.passes or {} do
		if v == true and before[k] ~= true then
			table.insert(got, k)
			if W then
				W.notify(s, k)
			end
		end
	end
	return got
end

-- 영구 게임 패스의 효과를 그 사람의 캐릭터에 얹는다(2026-10-22 — 경험치 1.25배 · 드롭률 1.25배 패스: 들어설 때 · 산 순간). 바뀌었으면 true
--  가졌는지는 로블록스에 묻는다(CashServer.owns — 처음 한 번만 · 그 뒤로는 기억한 것). 효과의 셈 = Cash.passEffect(공방 bm.js의 effect)
function CashServer.applyPasses(s): boolean
	local h = s and s.hero
	if not h or s.guest then
		return false
	end
	local own = {}
	for _, p in Cash.PRODUCTS do
		if p.kind == "pass" and typeof(p.effect) == "table" and Cash.ready(p) and CashServer.owns(s, p.id) then
			own[p.id] = true
		end
	end
	local xp, drop = Cash.passEffect(own)
	local changed = (h.passXp or 0) ~= xp or (h.passDrop or 0) ~= drop
	h.passXp, h.passDrop, h.passOwn = xp, drop, own
	return changed
end

-- 이벤트를 잇는다 — 진짜 로블록스의 이벤트일 때만(검사 틀 — 가짜 로블록스 — 에는 결제 서비스가 없다: 조용히 넘어간다)
local function on(get, fn)
	local ok, sig = pcall(get)
	if ok and typeof(sig) == "RBXScriptSignal" then
		sig:Connect(fn)
	end
end

function CashServer.start(hooks)
	W = hooks
	keepPrices() -- 상품의 값을 뒤에서 받아 둔다(상점에 들어갈 때 기다리지 않게 — 2026-10-21)
	task.spawn(function() -- 한정 판매의 남은 수(2026-10-29)
		while true do
			pcall(CashServer.readStocks)
			task.wait(CashServer.STOCK_KEEP)
		end
	end)
	-- 게임 밖(로블록스 웹)에서 산 게임 패스(2026-10-24): RECHECK초마다 게임에 있는 사람의 가지지 않은 패스를 다시 묻는다
	task.spawn(function()
		while true do
			task.wait(CashServer.RECHECK)
			local ok, list = pcall(function()
				return Players:GetPlayers()
			end)
			for _, pl in (if ok and typeof(list) == "table" then list else {}) do
				local s = W.sessionOf(pl.UserId)
				if s then
					pcall(CashServer.recheck, s)
				end
			end
		end
	end)
	pcall(function()
		MarketplaceService.ProcessReceipt = CashServer.processReceipt
	end)
	-- 구매 창이 닫혔다(샀든 안 샀든) — 띄워 둔 수만 줄인다(산 것은 ProcessReceipt가 준다)
	on(function()
		return MarketplaceService.PromptProductPurchaseFinished
	end, function(userId, productId, isPurchased)
		local k = Cash.byRid(productId)
		if k and not isPurchased then
			addPending(userId, k, -1)
			local s = W.sessionOf(userId)
			if s and s.acct and s.acct.bm.gift and s.acct.bm.gift.k == k and CashServer.pending(userId, k) <= 0 then
				s.acct.bm.gift = false -- 선물의 구매 창을 사지 않고 닫았다(2026-10-31)
			end
			local p = Cash.product(k)
			if p and p.stock then
				task.spawn(function() -- 한정 판매: 잡아 둔 것을 놓는다(사지 않았다)
					local _, rec = Store.stockRelease(k, userId, CashServer.clock())
					noteStock(k, rec)
				end)
			end
		end
	end)
	on(function()
		return MarketplaceService.PromptGamePassPurchaseFinished
	end, function(player, passId, purchased)
		local s = W.sessionOf(player.UserId)
		local k = Cash.byRid(passId)
		if s and k and purchased then
			s.passes = s.passes or {}
			s.passes[k] = true
			CashServer.applyPasses(s) -- 영구 패스의 효과를 바로(2026-10-22)
			W.notify(s, k)
		end
	end)
	on(function()
		return Players.PlayerRemoving
	end, function(player)
		CashServer.forget(player.UserId)
	end)
end

return CashServer
