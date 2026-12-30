-- 가방 · 아이템(상점 · 강화 · 분해 · 창고 · 큐브 …)과 물약의 요청 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 한 줄도 다르지 않다. NPC_REACH는 world.luau에서 넘겨 받고, seed는 world.luau와 같은 처음 값을 여기에도 적었다(이 파일이 읽힐 때의 값 — 방을 만들며 늘리는 것은 그 뒤다).
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onItem(Net "Item") · Ops.onPotion(Net "Potion") — 서버가 뜰 때 world.luau가 outside로 감싼다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Bag = require(lune.sim.bag)
local Bond = require(lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(캐릭터마다 — 2026-10-16)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local Hero = require(lune.sim.hero)
local Items = require(lune.sim.items)
local Party = require(lune.sim.party)
local SCENES = require(lune.data["scenes.generated"])
local Tutorial = require(lune.sim.tutorial) -- 튜토리얼 「달빛 꿈」(2026-10-14)
local Voyage = require(lune.sim.voyage) -- 배(초승달 마을 ↔ 은달 항구 — 선장에게 말을 건다 · 2026-10-16)
local seed = 20261006

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local NPC_REACH, book, fire, rooms, saveAccount, saveSoon, sendBag, sendParty, sendSelf, sendWho, sessions, tutEvent -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

local function nearNpc(s, kind: string): boolean
	for _, n in SCENES.scenes[s.scene].npcs or {} do
		if Items.data.NPCDO[n.id] == kind and Bond.opened(s.hero.bond, n.id) and math.abs(n.x - s.hero.x) <= NPC_REACH and math.abs(n.y - s.hero.y) <= 40 then -- 만나면 열리는 사람은 인사를 나눈 뒤(2026-10-16)
			return true
		end
	end
	return false
end

-- 물건을 다룬다. 까닭 없이 안 되는 일은 없다 — 안 되면 까닭을 돌려보낸다
local OPEN = Items.data.OPEN
local itemRng = Random.new(seed + 77)
local function onItem(player, action: string, a: any, b: any, c: any, d: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	-- 받지 않을 때도 가방을 다시 보낸다(2026-12-03 점검: 가방 · 창고 창은 칸 옮기기를 화면에서 먼저 하고 서버를 기다리지 않는다 —
	--  쓰러진 채 정리하면 화면만 바뀌고 서버는 옛 차례라, 그 뒤의 「판매」 · 「버리기」 · 「잠금」이 칸 번호로 다른 물건에 닿았다)
	if not s.hero.alive then
		fire("ItemDone", player, { action = action, ok = false, why = "쓰러진 채로는 할 수 없다" })
		sendBag(s)
		return
	end
	if World.lunaHeld(s) then -- 보관함을 저장하는 사이(루나 구매 · 선물 · 꺼내기)에는 아이템의 일을 받지 않는다(2026-11-19 검토 ④ — 잠깐이다 · 까닭을 알린다)
		fire("ItemDone", player, { action = action, ok = false, why = "앞의 구매를 처리하는 중이다" })
		sendBag(s)
		return
	end
	local h = s.hero
	local ok, why, result = nil, nil, nil
	-- 파는 사람 앞: 잡화 상인 · 열린 기간 이벤트의 상인(할로윈의 호박 마녀 할로 — 2026-10-31 사용자 "할로의 상점 ui 에서 아이템 판매가 안되는 문제가 있어":
	--  할로 곁에서 연 상점 창도 가방에 「판매」가 뜨는데 서버는 잡화 상인 곁만 받아 「파는 사람 앞이 아니다」였다)
	local function nearSeller(): boolean
		if nearNpc(s, "shop") then
			return true
		end
		for _, e in require(lune.sim.event).active() do
			for _, n in SCENES.scenes[s.scene].npcs or {} do
				if n.id == e.npc and math.abs(n.x - h.x) <= NPC_REACH and math.abs(n.y - h.y) <= 40 then
					return true
				end
			end
		end
		return false
	end
	if action == "equip" then
		ok, why = Bag.equip(h, a)
	elseif action == "unequip" then
		ok, why = Bag.unequip(h, a)
	elseif action == "reroll" then
		-- 윤슬 조각(2026-11-07 — 장비 추가 옵션을 다시 굴린다): a = 장비 번호(가방 · 장비 칸) · 어디서나.
		--  큐브 창(2026-11-10 사용자 "윤슬조각 돌리는거 왜 비포, 에프터 선택이 없는데? 메이플 큐브 ui 처럼"): 조각 하나를 쓰고 새 옵션을 굴려 둔다(s.reroll — 아직 장비에 넣지 않는다) ·
		--   result = { id, before, after } · 고르는 것은 아래 rerollPick. 고르지 않고 나가거나 다른 장비를 굴리면 BEFORE 그대로(세션에만 있다 — 저장하지 않는다)
		local ex, why2, it = Bag.rerollTry(h, a, itemRng)
		why = why2
		ok = ex ~= nil
		if ok and it then
			s.reroll = { id = it.id, ex = ex, item = it } -- item = 그 물건 자체(번호는 가방을 다시 풀 때마다 1부터라 다른 물건과 겹칠 수 있다 — 2026-11-19 검토)
			result = { id = it.id, before = Items.viewEx(it), after = Items.viewEx({ ex = ex }) }
			Analytics.custom(s, "Reroll", 1, tostring(it.stage or 0))
			s.dirty = true
			saveSoon(s) -- (유료로도 파는 조각을 썼다 — 곧 적는다)
		end
	elseif action == "starTicket" then
		-- 「140제 17성 확정 강화권」(2026-11-24 — sim/bag.luau의 Bag.useTicket): a = 장비 번호(가방 · 장비 칸) · 어디서나(윤슬 조각과 같다). 강화권 하나를 쓰고 그 장비가 17성이 된다
		local it0 = Bag.find(h, a)
		local was = if it0 then it0.star or 0 else 0
		local used, why2, it = Bag.useTicket(h, a)
		why = why2
		ok = used ~= nil
		if ok and it then
			result = { id = it.id, star = it.star }
			Hero.recalc(h) -- (낀 장비라면 공격력 · 전투력이 바뀐다)
			Analytics.custom(s, "StarTicket", it.star, ("%d:%d"):format(it.stage or 0, was)) -- 값 = 된 별 · 단계:쓰기 전의 별(누가 어느 장비에 썼는지 남긴다)
			s.dirty = true
			saveSoon(s) -- (하나뿐인 보상을 썼다 — 곧 적는다)
		end
	elseif action == "rerollPick" then
		-- 큐브 창에서 고른다(2026-11-10): a = 장비 번호 · b = "after"(새 옵션을 넣는다) | "before"(그대로)
		local pend = s.reroll
		local it = if pend and pend.id == a then Bag.find(h, a) else nil
		if it and pend.item ~= nil and it ~= pend.item then
			it = nil -- 굴린 그 물건이 아니다
		end
		if not it then
			ok, why = false, nil
		else
			s.reroll = nil
			if b == "after" then
				it.ex = pend.ex
				Hero.recalc(h) -- (낀 장비라면 최대 체력 %가 바뀌었을 수 있다)
				s.dirty = true
				saveSoon(s)
			end
			ok, result = true, { id = it.id, pick = if b == "after" then "after" else "before" }
		end
	elseif action == "dismantle" then
		result, why = Bag.dismantle(h, a)
		if result and s.acct then
			Achieve.add(s.acct.ach, "dismantle") -- 업적: 장비를 n개 분해한다
		end
		ok = result ~= nil
	elseif action == "dismantleMany" then
		-- 여러 개 분해(2026-10-22): a = 장비 번호들 · 업적은 분해한 수만큼
		local n
		result, why, n = Bag.dismantleMany(h, a)
		if result and s.acct then
			Achieve.add(s.acct.ach, "dismantle", n)
		end
		ok = result ~= nil
	elseif action == "dismantleGoods" then
		-- 물약 · 귀환 주문서를 분해한다(2026-10-27): a = 탭 · b = 칸 · c = 수 → 달가루(장비 분해 업적에는 세지 않는다)
		result, why = Bag.dismantleGoods(h, a, b, c)
		ok = result ~= nil
	elseif action == "useMany" then
		-- 달돈 주머니 · 달가루 상자를 여러 개 한 번에 쓴다(2026-12-27 S868): a = 아이템의 이름표 · b = 수(100까지 · 가진 만큼) — 하나씩 쓰는 것(onPotion)과 같은 셈(Cash.use)을 그 수만큼
		local goods = Items.goods(a)
		local n = if typeof(b) == "number" and b == math.floor(b) and b >= 1 then math.min(b, 100, Bag.count(h, a)) else 0
		if not goods or (goods.kind ~= "bmMoney" and goods.kind ~= "bmDust") then
			why = "없는 물건이다"
		elseif n < 1 then
			why = "가진 것이 없다"
		elseif not h.alive then
			why = nil
		elseif World.lunaHeld(s) then
			why = "앞의 구매를 처리하는 중이다"
		else
			ok, why = Bag.take(h, goods.id, n)
			if ok then
				for _ = 1, n do
					Cash.use(h, s.acct, goods)
				end
				why = (if goods.kind == "bmMoney" then "달돈 %s을 얻었다" else "달가루 %s을 얻었다"):format(tostring(goods.amount * n))
				s.dirty = true
				sendSelf(s)
				saveSoon(s)
			end
		end
	elseif action == "gemFuseAll" then
		-- 룬 일괄 합성(2026-12-21 S820 — 로스트아크의 「합성 목표 레벨」 · sim/bag.luau Bag.gemFuseAll): a = 목표 레벨. 돌려주는 것 { n = 합성한 횟수, to, made = { 새 룬 … } }
		local Gem = require(lune.sim.gem)
		local out
		out, why = Bag.gemFuseAll(h, a, itemRng)
		if out then
			local views = {}
			for _, it in out.made do
				table.insert(views, Gem.view(it))
			end
			result = { n = out.n, to = out.to, made = views }
			Analytics.custom(s, "GemFuseAll", out.n, tostring(out.to)) -- 값 = 합성한 횟수 · 목표 레벨
			s.dirty = true
			sendSelf(s)
			saveSoon(s)
		end
		ok = result ~= nil
	elseif action == "gemOn" or action == "gemOff" or action == "gemFuse" or action == "gemReroll" then
		-- 룬(2026-12-16 S792 — sim/bag.luau Bag.gem* · sim/gem.luau): 어디서나.
		--  gemOn(a = 룬의 번호, b = 룬 칸 — 안 주면 빈 칸) · gemOff(a = 룬 칸) · gemFuse(a = 룬의 번호 — 같은 레벨 셋 → 다음 레벨) · gemReroll(a = 룬의 번호 — 달돈으로 스킬을 다시)
		local Gem = require(lune.sim.gem)
		if action == "gemOn" then
			result, why = Bag.gemOn(h, a, b)
		elseif action == "gemOff" then
			result, why = Bag.gemOff(h, a)
		elseif action == "gemFuse" then
			local made
			if b ~= nil or c ~= nil then
				made, why = Bag.gemFusePick(h, { a, b, c }, itemRng) -- (합성 창 — 재료 셋을 고른다 · 2026-12-21 S820)
			else
				made, why = Bag.gemFuse(h, a, itemRng) -- (옛 화면 — 룬 하나를 누르면 같은 레벨 둘을 알아서 고른다)
			end
			result = if made then Gem.view(made) else nil
			if made then
				Analytics.custom(s, "GemFuse", made.lv, made.g) -- 값 = 만든 룬의 레벨 · 스킬
			end
		else
			local it, why2, cost = Bag.gemReroll(h, a, itemRng)
			why = why2
			result = if it then Gem.view(it) else nil
			if it then
				Analytics.custom(s, "GemReroll", cost or 0, ("%d:%s"):format(it.lv, it.g)) -- 값 = 쓴 달돈 · 레벨:새 스킬(달돈이 어디로 갔는지 남긴다)
			end
		end
		ok = result ~= nil
		if ok then
			s.dirty = true
			sendSelf(s) -- (전투력 · 달돈 · 낀 룬이 바뀌었다)
			saveSoon(s)
		end
	elseif action == "grow" then
		ok, why = Bag.grow(h)
	elseif action == "move" then
		ok, why = Bag.move(h, a, b, c) -- 탭 · 옮길 칸 · 놓을 칸
	elseif action == "sort" then
		ok, why = Bag.sort(h, a)
	elseif action == "lock" then
		-- 아이템 잠금 (2026-11-11 사용자: "아이템 잠금기능 만들어줘 잠근거는 판매, 분해 이런거 적용안되게 인벤토리에서 잠글수있는기능을만들어줘"): a = 탭 · b = 칸 · c = 잠근다(true) / 푼다
		ok, why = Bag.lock(h, a, b, c == true)
	elseif action == "discard" then
		ok, why = Bag.discard(h, a, b, c) -- 탭 · 칸 · 버릴 수
	elseif action == "split" then
		ok, why = Bag.split(h, a, b, c, d) -- 탭 · 칸 · 덜어 낼 수 · 놓을 칸(안 주면 첫 빈 칸)
	elseif action == "sell" then
		-- 상점에 판다: 어느 상점(잡화 상인 · 대장장이) 앞에서나. 탭 · 칸 · 팔 수
		if not nearSeller() then -- 잡화 상인만 사 준다(2026-10-15 — 대장장이는 상점이 없다: 제작 · 강화만)
			why = "파는 사람 앞이 아니다"
		else
			result, why = Bag.sell(h, a, b, c)
			ok = result ~= nil
		end
	elseif action == "sellMany" then
		-- 여러 개 판매(2026-10-23): a = 장비 번호들 · 잡화 상인 앞에서만(한 칸 팔기와 같다)
		if not nearSeller() then
			why = "파는 사람 앞이 아니다"
		else
			result, why = Bag.sellMany(h, a)
			ok = result ~= nil
		end
	elseif action == "buyback" then
		-- 되산다(2026-10-18): 잡화 상인 앞에서 · a = 되사기 목록의 차례 · b = 화면이 본 그 줄의 번호표(2026-12-11 S722 — Bag.buyBack)
		if not nearSeller() then
			why = "파는 사람 앞이 아니다"
		else
			ok, why = Bag.buyBack(h, a, b)
		end
	elseif action == "buy" then
		local stock = if typeof(a) == "string" then Items.stock(a) else nil
		if not stock then
			why = "없는 물건이다"
		elseif not nearNpc(s, if stock.npc == "merchant" then "shop" else "smith") then
			why = "파는 사람 앞이 아니다"
		else
			ok, why = Bag.buy(h, a, b)
		end
	elseif action == "craft" then
		-- 제작: 대장장이 앞에서. 재료(광석 · 가죽)와 달돈 → 그 단계의 장비 한 벌(성능은 보통 이상)
		if not nearNpc(s, "smith") then
			why = "대장장이 앞이 아니다"
		else
			local made
			made, why = Bag.craft(h, a, itemRng)
			if made and s.acct then
				Achieve.add(s.acct.ach, "craft") -- 업적: 대장간에서 장비를 처음 만든다
			end
			ok = made ~= nil
			result = if made then { slot = made.slot, stage = made.stage, q = made.q, star = made.star, who = made.who } else nil
		end
	elseif action == "coinMake" or action == "coinBuy" or action == "inherit" then
		-- 보스 주화(2026-11-05 — design/bosscoin.js · sim/bosscoin.luau): 숯돌(NPCDO coinshop) 곁에서. coinMake(세트, 수) = 보스의 핵 + 사냥의 핵 → 주화 · coinBuy(세트, 장비의 이름표) = 주화 → 그 장비
		--  inherit(세트, 옮길 장비의 번호, 받을 장비의 번호) = 계승(2026-12-11 S715 — 로스트아크처럼: 별을 옮기고 옮길 장비는 사라진다 · 값 = 달돈)
		local BossCoin = require(lune.sim.bosscoin) -- (world.luau의 지역 이름이 한도에 닿아 여기서 부른다)
		local cset = BossCoin.set(a)
		local near = false -- 그 세트의 곳 곁인가(숯돌의 화로 · 등롱 사당의 달불 — 2026-11-27: 그 전에는 아무 주화의 곳이나 보았다)
		for _, n in (cset and SCENES.scenes[s.scene].npcs) or {} do
			if n.id == cset.npc and math.abs(n.x - h.x) <= NPC_REACH and math.abs(n.y - h.y) <= 40 then
				near = true
			end
		end
		if not cset or not near then
			why = BossCoin.words(cset).far
		elseif action == "coinMake" then
			ok, why = BossCoin.make(h, a, b)
			result = if ok then { made = a, n = if typeof(b) == "number" then b else 1 } else nil
		elseif action == "inherit" then
			local src = Bag.find(h, b)
			local fromStar, fromU = if src then src.star else 0, if src then src.u else nil
			local got
			got, why = BossCoin.inherit(h, b, c)
			ok = got ~= nil
			result = if got then { slot = got.slot, stage = got.stage, q = got.q, star = got.star, who = got.who, u = got.u, inherit = true } else nil
			if got then
				Analytics.custom(s, "Inherit", got.star, ("%s*%d>%s"):format(tostring(fromU), fromStar, tostring(got.u)))
			end
		else
			local made
			made, why = BossCoin.buy(h, a, b, itemRng) -- (성능은 교환할 때 굴린다 — 사냥터 드롭과 같은 비율)
			ok = made ~= nil
			result = if made then { slot = made.slot, stage = made.stage, q = made.q, star = made.star, who = made.who, u = made.u } else nil
			if made then
				Analytics.custom(s, "CoinGear", 1, tostring(b))
			end
		end
	elseif action == "enhance" or action == "restore" then -- (별 옮기기 「transfer」는 2026-10-15에 뺐다)
		if h.level < OPEN.forge then
			why = ("Lv.%d부터 한다"):format(OPEN.forge)
		elseif not nearNpc(s, "smith") then
			why = "대장장이 앞이 아니다"
		elseif action == "enhance" then
			local it = Bag.find(h, a)
			local aim = if it then (it.star or 0) + 1 else 0
			result, why = Bag.enhance(h, a, itemRng, b == true)
			ok = result ~= nil
			if ok then
				Analytics.custom(s, "Enhance", aim, result) -- 값 = 노린 별 · 결과(ok · fail · drop · boom)
				if s.acct then
					if result == "ok" then
						Achieve.forged(s.acct.ach, aim) -- 업적: 장비 하나를 n성까지
					else
						Achieve.add(s.acct.ach, "fail") -- 업적(숨김): 강화가 처음으로 붙지 않는다
					end
				end
			end
		else
			ok, why = Bag.restore(h, a, b)
		end
	elseif action == "titleIn" or action == "titleOut" then
		-- 칭호 창고(2026-12-05 사용자 "칭호 계정내에서 창고로 교환가능하게하자"): 맡기기(가방 「칭호」 탭 → 창고) · 찾기(창고 → 가방) — a = 칭호의 이름표. 창고처럼 창고지기 앞에서만
		local Titles = require(lune.sim.titles)
		if h.level < OPEN.store then
			why = ("Lv.%d부터 쓴다"):format(OPEN.store)
		elseif not nearNpc(s, "store") then
			why = "창고지기 앞이 아니다"
		elseif action == "titleIn" then
			ok, why = Titles.boxIn(h, a)
		else
			ok, why = Titles.boxOut(h, a)
		end
		if ok then
			s.dirty = true
			sendSelf(s) -- (칭호는 「나」의 표에 — 가방 · 창고의 칭호 탭)
			sendWho(s.scene) -- (단 칭호를 맡겼으면 이름표 아래가 비었다 — 방 사람들에게도)
			saveSoon(s)
		end
	elseif action == "storeIn" or action == "storeOut" or action == "storeMove" or action == "storeSort" then
		-- 창고: 맡기기 · 찾기(탭 · 칸 · 수 · 놓을 칸) · 창고 안에서 옮기기(탭 · 옮길 칸 · 놓을 칸) · 창고의 탭 정렬
		if h.level < OPEN.store then
			why = ("Lv.%d부터 쓴다"):format(OPEN.store)
		elseif not nearNpc(s, "store") then
			why = "창고지기 앞이 아니다"
		elseif action == "storeIn" then
			ok, why = Bag.storeIn(h, a, b, c, d)
		elseif action == "storeOut" then
			ok, why = Bag.storeOut(h, a, b, c, d)
		elseif action == "storeMove" then
			ok, why = Bag.move(h, a, b, c, true)
		else
			ok, why = Bag.sort(h, a, true)
		end
	else
		why = "모르는 일이다"
	end
	if ok then
		-- 최대 체력(장비 추가 옵션의 최대 체력 % — 2026-11-07). 장착 · 해제만이 아니다(2026-12-11 S722): 낀 장비가 강화 중 부서지면 장비 칸에서 빠지는데
		--  전에는 다시 셈하지 않아, 그 장비의 「최대 체력 %」가 레벨 업 · 장착까지 서버의 체력과 장비 · 능력치 창에 그대로 남았다
		Hero.recalc(h)
	end
	fire("ItemDone", player, { action = action, ok = ok == true, why = why, result = result })
	sendBag(s) -- (받지 않았어도 — 화면이 먼저 옮긴 칸을 서버의 차례로 되돌린다: 위 · 2026-12-03)
end

-- 소비 아이템을 쓴다(퀵슬롯 · 가방의 「사용」). id = 그 아이템의 이름표(안 주면 지금 마실 수 있는 가장 좋은 물약)
local function onPotion(player, id: any)
	local s = sessions[player]
	if not s or not s.hero then
		return
	end
	require(script.Parent.macroGuard).onAct(s, "potion") -- 매크로 행동 로그(2026-11-09)
	-- 귀환 주문서: 쓰면 그 맵에서 가장 가까운 마을(장면의 ret — 문을 가장 적게 지나 닿는 마을 · 작은 마을, export가 셈한다)로 돌아간다.
	--  사용자 2026-10-16: "마을귀환 주문서라는게 가장가까운 마을로 이동하는 귀환주문서지 초승달마을로 고정 귀환하는 주문서가 아닙니다" (전에는 늘 초승달 마을이었다)
	--  쓰러져 있을 때 · 이미 마을일 때 · 배 위 · 꿈에서는 쓰이지 않는다(주문서도 줄지 않는다)
	local goods = Items.goods(id)
	-- 유료 상품으로 받은 아이템(2026-10-20 — sim/cash.luau): 달돈 주머니 · 달가루 상자 · 가방 · 창고 확장권 · 경험치 쿠폰. 이름 바꾸기 주문서는 이름을 받아야 해서 onCash의 rename으로
	if goods and goods.paid then
		local h = s.hero
		if not h.alive then
			return
		end
		-- 같은 효과면 교환 불가 쪽을 먼저(2026-12-20 S809 — 이벤트의 경험치 쿠폰 bm_exp_nt · Items.useOrder): 퀵슬롯 · 시퀀스에 놓인 것이 상점 쿠폰이어도
		for _, k in Items.useOrder(goods.id) do
			if Bag.count(h, k) > 0 then
				goods = Items.goods(k)
				break
			end
		end
		local ok, msg = nil, nil
		if World.lunaHeld(s) then
			msg = "앞의 구매를 처리하는 중이다" -- (2026-12-12 S735: 보관함을 저장하는 사이 — 저장에 실패하면 그 전의 보관함으로 되돌려, 그 사이에 연 상자 · 쓴 쿠폰의 것이 사라졌다)
		elseif goods.kind == "bmRename" then
			msg = "가방에서 쓰면 새 이름을 적는 칸이 열린다" -- 이름은 Cash "rename"이 바꾼다(그때 주문서를 쓴다)
		elseif goods.kind == "bmDyePoint" or goods.kind == "bmDyeRobe" then
			msg = "가방에서 쓰면 색을 고르는 창이 열린다" -- 색은 Cash "dye"가 바꾼다(그때 염색약을 쓴다 — 2026-10-22)
		elseif goods.kind == "bmPick" then
			msg = "가방에서 쓰면 고르는 창이 열린다" -- 고른 것은 Cash "pick"이 준다(그때 선택 상자를 쓴다 — 2026-11-10)
		elseif Bag.count(h, goods.id) <= 0 then
			msg = "가진 것이 없다"
		else
			ok, msg = Cash.use(h, s.acct, goods)
		end
		if not ok then
			fire("ItemDone", player, { action = "use", ok = false, why = msg })
			return
		end
		Bag.take(h, goods.id, 1)
		if goods.kind == "bmStore" then
			h.storeExtra = Account.storeExtra(s.acct)
			Bag.growStore(h, h.storeExtra)
		end
		s.dirty = true
		sendBag(s)
		sendSelf(s)
		if goods.kind == "bmBox" then
			-- 안 연 상자(2026-11-10): 산 것과 같은 뽑기 연출(CashGot { box, n }) · 바로 저장 · 나온 펫 · 탈것을 방 사람들에게도
			saveAccount(s) -- (saveNow는 이 아래에서 정의된다 — 같은 저장)
			local lb = s.acct.bm.lastBox
			if lb and lb.k == goods.box then
				s.acct.bm.lastBox = nil
				require(lune.sim.cash).wearGot(s.acct, s.hero, goods.box, lb.got) -- 무기 스킨 · 염색: 낀 것이 없으면 바로(2026-12-30 S914)
				fire("CashGot", player, goods.box, { box = lb.got, n = lb.n })
				if lb.got and s.scene and not s.shop then
					sendWho(s.scene)
				end
			end
			fire("ItemDone", player, { action = "use", ok = true })
			return
		elseif goods.kind == "bmCos" then
			require(lune.sim.cash).wearGot(s.acct, s.hero, goods.box, goods.cos) -- 무기 스킨 · 염색: 낀 것이 없으면 바로(2026-12-30 S914)
			-- 상자 결과물을 계정에 넣었다(2026-11-11 — 경매장에서 산 것 · 꺼낸 것): 바로 저장(유료의 것 — 상자를 연 것과 같게) · 바로 꺼낸 펫 · 낀 탈것은 방 사람들에게도 · cos = 창이 캐시 목록을 다시 받는다
			saveAccount(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
			fire("ItemDone", player, { action = "use", ok = true, why = msg, cos = true })
			return
		end
		saveSoon(s)
		fire("ItemDone", player, { action = "use", ok = true, why = msg })
		return
	end
	if goods and goods.kind == "scroll" then
		local h = s.hero
		local here = SCENES.scenes[s.scene]
		local to = here and here.ret
		if here and here.dojo then
			-- 개인 연무장(2026-10-26): 두 마을에서 들어와 장면에 가장 가까운 마을이 없다 — 들어온 마을(마지막으로 들른 마을 · 없으면 시작 마을)로
			to = if h.home and SCENES.homes[h.home] and rawget(SCENES.scenes, h.home) then h.home else SCENES.start
		end
		-- 보상의 방(2026-11-06 사용자 "보상방에서 마을귀환주문서 쓰면 완전 이상한대로 가버리잖아 … 보스 입구 기준으로 마을찾아야지"): 보상의 방은 모든 보스가 같이 쓰는 맵이라
		--  그 맵의 「가장 가까운 마을」이 하나로 정해져 있었다 → 그 보스의 문이 있는 맵의 가장 가까운 마을로(문이 마을에 있으면 그 마을)
		local boxRoom = rooms[s.field]
		if boxRoom and boxRoom.box then
			local door = require(lune.sim.weekly).boss(boxRoom.box.boss).door.scene
			local dsc = SCENES.scenes[door]
			to = if SCENES.homes[door] then door elseif dsc and dsc.ret then dsc.ret else to
		end
		local why = nil
		if not h.alive then
			return
		elseif Bag.count(h, goods.id) <= 0 then
			why = "가진 주문서가 없다"
		elseif SCENES.homes[s.scene] then
			why = "이미 마을이다"
		elseif here and here.jail then
			why = require(lune.data["macro.generated"]).jail.words.scroll -- 매크로 감옥(2026-11-11): 검정 방에서는 쓰이지 않는다(주문서도 줄지 않는다)
		elseif boxRoom and boxRoom.bossFight and boxRoom:bossFight() then
			-- 보스와 싸우는 중(2026-12-07 S667 사용자: "보스에서 마을귀환주문서 못쓰게하라니까 무조건실수야 보스하는중에 마을귀환주문서를 누른게 의도동작이 아니야"):
			--  주간 보스의 방(레이드 · 혼자 · 파티) · 스토리 보스가 서 있는 방(Room:bossFight — 쓰러져도 약해짐 벌칙이 없는 방과 같다)에서는 쓰이지 않는다(주문서도 줄지 않는다).
			--  보상의 방 · 스토리 보스를 쓰러뜨린 뒤의 방은 보스전이 아니라 그대로 쓰인다
			why = "보스와 싸우는 중에는 쓸 수 없다"
		elseif Voyage.onShip(s.scene) then
			why = "배 위에서는 쓸 수 없다"
		elseif not to or not SCENES.scenes[to] then
			why = "여기서는 쓸 수 없다"
		end
		if why then
			fire("ItemDone", player, { action = "use", ok = false, why = why })
			return
		end
		Bag.take(h, goods.id, 1)
		s.skill = nil
		World.jump(player, to)
		sendBag(s)
		sendParty(Party.members(book, player.UserId)) -- 파티원이 어느 맵에 있는지 바뀌었다
		return
	end
	-- 달빛 부적(쓰러진 벌칙을 푼다) · 능력치 초기화 주문서(찍은 능력치를 되돌린다) — 2026-10-18: 설계에만 있던 둘
	if goods and (goods.kind == "charm" or goods.kind == "reset") then
		local h = s.hero
		local why = nil
		if not h.alive then
			return
		elseif Bag.count(h, goods.id) <= 0 then
			why = "가진 것이 없다"
		elseif goods.kind == "charm" and (h.weak or 0) <= 0 then
			why = "약해진 상태가 아니다"
		elseif goods.kind == "reset" and (h.stats.str + h.stats.dex + h.stats.int + h.stats.luk + h.stats.hp) <= 0 then
			why = "찍은 능력치가 없다"
		end
		if why then
			fire("ItemDone", player, { action = "use", ok = false, why = why })
			return
		end
		Bag.take(h, goods.id, 1)
		if goods.kind == "charm" then
			h.weak, h.weakWas = 0, nil
		else
			Hero.resetStats(h)
		end
		s.dirty = true
		sendBag(s)
		sendSelf(s)
		fire("ItemDone", player, { action = "use", ok = true, why = if goods.kind == "charm" then "약해짐이 풀렸다" else "능력치를 모두 되돌렸다" })
		return
	end
	-- 레이드의 물약 제한(2026-11-07 사용자: "용암거인 포션 제한 걸자 한 레이드 내에서 20개 제한" — 공방 weekboss.js의 potionCap):
	--  그 보스의 레이드 안에서 사람마다 n개까지(세 방이 하나로 — toStage가 쓴 수를 옮긴다). 다 썼으면 마시지 않는다(물약은 가방에 그대로)
	local raid = rooms[s.field]
	local RaidWeek = if raid and raid.weekly then require(lune.sim.weekly) else nil
	if RaidWeek and not RaidWeek.canDrink(raid, player.UserId) then
		fire("ItemDone", player, { action = "use", ok = false, why = (string.gsub(RaidWeek.DATA.words.potionOut, "{n}", tostring(RaidWeek.potionCap(raid)))) })
		return
	end
	-- 꿈의 물약 미션인데 체력이 가득하다(그 미션에 들어선 뒤 레벨 업 · 치유 스킬로 다시 찼다): 가득하면 물약이 마셔지지 않아 미션이 끝나지 않는다 →
	--  미션에 들어설 때처럼 60%로 깎아 마셔지게 한다(2026-11-19 새 플레이어 조사 — 추측으로 남은 것을 미리 막는다)
	if Tutorial.isDream(s.scene) and s.hero.alive and s.hero.hp >= s.hero.maxHp then
		local tdef = Tutorial.current(s.hero.tut)
		if tdef and Tutorial.kind(tdef) == "potion" then
			s.hero.hp = math.floor(s.hero.maxHp * 0.6)
		end
	end
	local healed, why = Hero.drink(s.hero, id)
	if healed then
		if RaidWeek then
			RaidWeek.drank(raid, player.UserId) -- (제한이 있는 보스만 센다 — 화면의 「물약 17/20」은 WeekView로 간다)
		end
		fire("ItemDone", player, { action = "potion", ok = true, wait = s.hero.potionWait }) -- 다시 마시기까지(화면이 물약 칸에 남은 시간을 그린다 — 2026-10-27 3초)
		sendBag(s)
		tutEvent(s, "potion") -- 튜토리얼(꿈): 물약을 마셨다
	elseif why then
		fire("ItemDone", player, { action = "use", ok = false, why = why })
	end
end

Ops.onItem, Ops.onPotion = onItem, onPotion

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	NPC_REACH, book, fire, rooms, saveAccount, saveSoon, sendBag, sendParty, sendSelf, sendWho, sessions, tutEvent = d.NPC_REACH, d.book, d.fire, d.rooms, d.saveAccount, d.saveSoon, d.sendBag, d.sendParty, d.sendSelf, d.sendWho, d.sessions, d.tutEvent
	for _, name in { "NPC_REACH", "book", "fire", "rooms", "saveAccount", "saveSoon", "sendBag", "sendParty", "sendSelf", "sendWho", "sessions", "tutEvent" } do
		assert(d[name] ~= nil, "itemOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
