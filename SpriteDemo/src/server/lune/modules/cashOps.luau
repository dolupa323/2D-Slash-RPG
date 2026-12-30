-- 유료 상품의 창(달빛 상점 · 보관함 · 이름 바꾸기 · 꾸밈)의 요청 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 한 줄도 다르지 않다. 주는 것(ProcessReceipt)은 그대로 server/lune/modules/cash.luau.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다 → Ops.onCash(Net "Cash").
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Bag = require(lune.sim.bag)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local SHOPSPACE = require(lune.data["bm.generated"]).shop.space -- 달빛 상점의 공간(글 · 키)
local Store = require(script.Parent.store)
local Town = require(lune.sim.town) -- 마을인가(달빛 상점 · 경매장은 마을에서만 — 2026-10-21)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local claim, forgetIn, markName, moveTo, nameFree, pushRank, roomOf, rooms, saveNow, saveSoon, sendBag, sendSelf, sendWho, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 유료 상품의 창(2026-10-20 — 공방 js/lune/design/bm.js): a = 하는 일 · b = 그 값
--  "view" → 상품 표 · 보관함 · "buy" b = 상품 → 서버가 한도를 본 뒤 구매 창(주는 것은 ProcessReceipt) · "take" b = 보관함의 줄(없으면 모두) → 가방으로
--  "rename" b = 새 이름 → 이름 바꾸기 주문서 하나를 쓰고 이 캐릭터의 이름을 바꾼다(처음 지을 때와 같은 검사)
local function onCash(player, a: any, b: any)
	local s = sessions[player]
	if not s or not s.acct then
		return { ok = false, why = "아직 들어오지 않았다" }
	end
	local now = os.time()
	if a == "chair" then
		return require(script.Parent.chairOps).onCash(s, b) -- 의자(2026-12-18 S799): 펴기 · 같이 앉기 · 일어나기 · 내려 주기 — 보관함을 건드리지 않는다
	end
	-- (2026-11-19 검토: 루나로 사는 중 · 선물하는 중 — 저장을 기다리는 사이 — 에는 보는 것만 받는다. 저장에 실패하면 그 전의 보관함으로 통째로 되돌리는데,
	--  그 사이에 「꺼내기」로 가방에 넣은 것은 가방에 남고 보관함에도 되살아나 둘이 될 수 있었다)
	--  (같은 날 검토 ②: 상점에 드나드는 것(enter · leave)은 보관함을 건드리지 않으니 받는다 — 막으면 사는 중에 「나가기」를 누른 사람이 화면은 나왔는데 서버에서는 상점 안에 남았다.
	--   사는 길이 오류로 끝나 표시가 풀리지 않은 채 남아도 60초 뒤에는 더 막지 않는다)
	if a ~= "view" and a ~= "leave" and a ~= "enter" and World.lunaHeld(s) then
		return { ok = false, why = "앞의 구매를 처리하는 중이다" }
	end
	if a == "view" then
		CashServer.recheck(s) -- 상점을 열 때 가지지 않았던 패스를 다시 묻는다(게임 밖에서 산 것 — 2026-10-24 · 30초에 한 번까지)
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = true
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil -- 로블록스 정책으로 선물을 보낼 수 없는 계정(2026-10-31 — 상점 창이 「선물하기」에 미리 적는다)
		return view
	elseif a == "enter" then
		-- 달빛 상점에 들어간다(2026-10-21): 마을에서만 · 살아 있을 때. 들어가 있는 동안 맵에서 빠진다(inRoom) — 다른 사람에게 사라졌다고 알린다
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 들어간다" }
		elseif not s.shop then
			if not Town.is(s.scene) then
				return { ok = false, why = SHOPSPACE.words.townOnly }
			elseif not s.hero.alive then
				return { ok = false, why = "쓰러져 있을 때는 들어갈 수 없다" }
			end
			require(script.Parent.chairOps).stand(s) -- 달빛 상점에 들어가면 의자에서 일어난다(2026-12-18 S799)
			s.shop = World.now
			local room = rooms[s.field]
			if room then
				s.carrySums = room:takeRoam(s.hero) -- (리퍼의 소환수는 맡아 두었다가 나올 때 다시 놓는다 — 2026-12-01: 상점 안의 사람은 방의 사람 목록에서 빠져, 그대로 두면 방이 소환수를 거둔다)
				forgetIn(room, s.field, s.hero) -- 남은 늦은 타를 버린다
			end
			sendWho(s.scene)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = true
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "leave" then
		-- 나온다: 들어간 자리로 다시(맵의 그림 · 몬스터 · 사람을 처음부터 받는다 — moveTo가 Revive로 그 장면을 보낸다)
		if s.shop and s.hero then
			s.shop = nil
			moveTo(s, s.scene, s.hero.x, s.hero.y)
			if s.carrySums and s.scene then
				roomOf(s.field):bringRoam(s.hero, s.carrySums) -- 맡아 둔 소환수를 다시(남은 시간 그대로 — 방이 열릴 때 arrived가 화면에 알린다)
			end
			s.carrySums = nil
		end
		s.shop = nil
		return { ok = true }
	elseif a == "buy" then
		-- 루나로 산다(2026-11-11 — server/lune/modules/cash.luau CashServer.buy · 로블록스의 구매 창은 뜨지 않는다): 산 뒤의 상점 표(남은 루나)와 쓴 루나
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 산다" }
		end
		-- b = 상품 · { id = 상품, n = 몇 개 }(수를 적어 사기 — 2026-12-14 S753)
		local qty = nil
		if typeof(b) == "table" then
			b, qty = b.id, b.n
		end
		local pp = Cash.product(b)
		if pp and pp.kind == "pass" then
			-- 영구 게임 패스(2026-11-11 사용자 "패스는 아예 별도입니다 패스는 로벅스로 구매하게하면됩니다"): 로블록스의 게임 패스 구매 창(로벅스) — 산 순간은 PromptGamePassPurchaseFinished
			local okP, whyP = CashServer.promptPass(s, b)
			return { ok = okP, why = whyP, prompted = okP or nil }
		end
		local ok, got = CashServer.buy(s, b, qty)
		local view = Cash.view(s.acct, os.time(), s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.spent = ok == true, if ok then nil else got, if ok then got else nil
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "charge" then
		-- 루나 충전(2026-11-11): 그 묶음의 로블록스 구매 창 → 결제가 끝나면 ProcessReceipt가 루나를 더하고 CashGot을 보낸다
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 충전한다" }
		end
		local ok, why = CashServer.charge(s, b)
		return { ok = ok, why = why }
	elseif a == "gift" then
		-- 선물하기(2026-10-31 — server/lune/modules/cash.luau CashServer.gift): { id = 상품, to = 받는 사람의 닉네임 } → 2026-11-11부터 루나로 보낸다(쓴 루나 · 산 뒤의 상점 표)
		if not s.shop then
			return { ok = false, why = "달빛 상점 안에서 산다" }
		end
		local t = if typeof(b) == "table" then b else {}
		local ok, why, to, spent = CashServer.gift(s, t.id, t.to, t.n) -- (n = 몇 개 — 2026-12-14 S753)
		local view = Cash.view(s.acct, os.time(), s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.to, view.spent = ok == true, why, to, spent
		view.riding = s.riding == true
		view.giftLock, view.randomLock = CashServer.giftLocked(s) or nil, CashServer.randomLocked(s) or nil
		return view
	elseif a == "take" then
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 받는다" }
		end
		-- b = 줄(그 줄을 모두) · { i = 줄, n = 몇 개 }(나눠 받기 — 2026-11-06) · 없으면 모두
		--  (2026-12-12 S734: 「local moved, left = if … then 함수 else 함수」는 값을 하나만 받아 left가 늘 비었다 — 가방이 가득 찼을 때 · 받을 것이 없을 때 오류가 나 화면에 까닭이 뜨지 않았다)
		local row, part = b, nil
		if typeof(b) == "table" then
			row, part = b.i, b.n
		end
		local moved, left = Cash.take(s.hero, s.acct.bm, row, part)
		if moved > 0 then
			s.dirty = true
			sendBag(s)
			saveSoon(s)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = moved > 0
		view.moved = moved -- (옮긴 수 — 나눠 받기의 알림 · 2026-11-06)
		view.why = if moved > 0 then nil elseif left > 0 then "가방에 자리가 없다" else "받을 것이 없다"
		return view
	elseif a == "dupfix" then
		-- 겹침 보상을 그 아이템에 쓴다(2026-11-10 — sim/cash.luau의 dupfix: 운영자가 보낸 횟수 · 가방 캐시 탭의 「겹침 보상 받기」): 바로 저장(못 하면 되돌린다 — 결제와 같다)
		local before = Cash.pack(s.acct.bm)
		s.lunaBusy, s.lunaSeen = true, os.clock()
		local ok, got = Cash.dupfixUse(s.acct, b)
		if ok and not saveNow(s) then
			s.acct.bm = Cash.unpack(before, Account.MAX)
			ok, got = nil, "저장하지 못했다 — 다시 눌러 주세요"
		end
		s.lunaBusy = false
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, if ok then nil else got
		view.fixN = if ok then got else nil -- (받은 뒤의 가진 수 — 알림)
		return view
	elseif a == "giftItem" then
		-- 꺼낸 상자 결과물을 선물한다 (2026-11-11 사용자: "꺼내팔기 한다음에 경매장에 거래가능하게만들면된다 선물하기도 가능하게") — server/lune/modules/cash.luau CashServer.giftItem: { id = 가방의 물건, to = 닉네임 }
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 보낸다" }
		end
		local t = if typeof(b) == "table" then b else {}
		local ok, why, to = CashServer.giftItem(s, t.id, t.to, t.n) -- (n = 몇 개 — 2026-12-14 S753)
		if ok then
			sendBag(s)
		end
		return { ok = ok, why = why, to = to }
	elseif a == "open" then
		-- 가방의 안 연 상자를 여러 개 한 번에(2026-12-14 S753 — server/lune/modules/cash.luau CashServer.openBag): { id = bm_box_<상자>, n = 몇 개 } → 저장 · 뽑기 연출(CashGot) · 가방
		local t = if typeof(b) == "table" then b else {}
		local ok, got = CashServer.openBag(s, t.id, t.n)
		if ok then
			sendBag(s)
			sendSelf(s)
		end
		return { ok = ok == true, why = if ok then nil else got, n = if ok then #got else nil }
	elseif a == "cosOut" then
		-- 상자 결과물 하나를 경매장에 올리는 물건으로 꺼낸다(2026-11-11 — sim/cash.luau Cash.cosOut · 가방 캐시 탭의 「물건으로 꺼내기」): 바로 저장(못 하면 계정 · 가방을 되돌린다 — 결제와 같은 조심)
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 꺼낸다" }
		end
		local before = Cash.pack(s.acct.bm)
		s.lunaBusy, s.lunaSeen = true, os.clock() -- (2026-11-19 검토 ④: 저장을 기다리는 사이 다른 캐시 · 아이템 요청을 받지 않는다 — 꺼낸 물건을 그 사이 창고로 옮겨 두면, 저장이 실패했을 때 보관함은 되살아나고 물건도 남았다)
		local ok, why = Cash.cosOut(s.acct.bm, s.hero, b)
		if ok and not saveNow(s) then
			if Bag.take(s.hero, "bm_cos_" .. tostring(b), 1) then -- 꺼낸 물건을 되찾았을 때만 보관함을 되돌린다
				s.acct.bm = Cash.unpack(before, Account.MAX)
			end
			ok, why = nil, "저장하지 못했다 — 다시 눌러 주세요"
		end
		s.lunaBusy = false
		if ok then
			sendBag(s)
			require(script.Parent.chairOps).recheck(s) -- 펴 둔 의자의 마지막 하나를 꺼냈으면 접는다(2026-12-18 S799)
			require(script.Parent.guild).chairRecheck(s) -- 길드 하우스에 놓아 둔 것도 곧 확인한다(S832)
			if s.scene then
				sendWho(s.scene) -- (꺼낸 것이 끼고 있던 것과 상관없어도 — 가진 수가 바뀐 펫 · 탈것을 방 사람들의 모습과 맞춘다)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "pet" or a == "petAdd" or a == "petOff" then
		-- 펫을 꺼낸다 · 넣는다(이름표 — 꺼내 둔 것이면 넣고 아니면 꺼낸다: 셋까지 · 2026-10-30) · 모두 넣는다(false) — 계정의 모든 캐릭터가 같이(2026-10-20)
		--  petAdd · petOff = 같은 펫을 하나 더 꺼낸다 · 하나 넣는다(가진 수만큼 — 2026-11-10 뽑기의 「하나 더」)
		local ok, why
		if a == "pet" then
			ok, why = Cash.setPet(s.acct, b, if typeof(b) == "string" then table.find(Cash.petsOut(s.acct.bm), b) == nil else nil)
		else
			ok, why = Cash.petOne(s.acct, b, a == "petAdd")
		end
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "wskin" then
		-- 캐시 무기를 장착한다(이름표) · 해제한다(false) — 지금 캐릭터의 무기(2026-11-03 사용자 "무기스킨 캐릭마다 낄수있게" — 전에는 계정의 모든 캐릭터) → 방 사람들의 화면에도(Who)
		local ok, why = Cash.setWskin(s.acct, b, s.hero)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "horn" then
		-- 뿔 염색을 장착한다(이름표) · 해제한다(false) — 지금 캐릭터의 뿔(살라맨더는 머리카락 · 2026-12-30 S914 염색 뽑기 상자) → 방 사람들의 화면에도(Who)
		local ok, why = Cash.setHorn(s.acct, b, s.hero)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "bubble" then
		-- 말풍선 꾸밈을 장착한다 · 해제한다(false) — 계정의 것(2026-11-07 — 데미지 스킨과 같다 · 같은 맵의 사람에게 이름표로 알린다)
		local ok, why = Cash.setBubble(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "ntag" then
		-- 이름표 테두리를 장착한다 · 해제한다(false) — 계정의 것(2026-11-10 이름표 테두리 상자 — 말풍선 꾸밈과 같다 · 같은 맵의 사람에게 이름표로 알린다)
		local ok, why = Cash.setNtag(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "dskin" then
		-- 데미지 스킨을 장착한다(이름표) · 해제한다(false) — 계정의 것(2026-10-29 할로윈 · 사용자 "데미지스킨은 캐시탭에서 꼈다 뺏다 할수있어야하고") → 방 사람들의 화면에도(Who)
		local ok, why = Cash.setDskin(s.acct, b)
		if ok then
			s.dirty = true
			saveSoon(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, why
		return view
	elseif a == "ride" then
		-- 탄다(탈것의 이름표 — 고른 것도 바뀐다) · 내린다(false). 사다리 위에서 감추는 것은 화면이 한다
		local ok, why = true, nil
		if b == false then
			s.riding = false
		elseif World.noRide(s) then
			ok, why = false, Cash.WORDS.rideBoss -- 보스전에서는 타지 못한다(2026-12-26 S861 — world.luau World.noRide)
		else
			ok, why = Cash.setMount(s.acct, b)
			if ok then
				require(script.Parent.chairOps).stand(s) -- 탈것을 타면 의자에서 일어난다(2026-12-18 S799)
				s.riding = true
				s.dirty = true
				saveSoon(s)
			end
		end
		if s.scene then
			sendWho(s.scene)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why, view.riding = ok == true, why, s.riding == true
		return view
	elseif a == "pass" then
		-- 달빛 패스: 고른 칸(b)의 보상 하나를 보관함에(물약은 이 캐릭터의 레벨의 것) — 2026-11-30 골라 받기(그 전: 받을 수 있는 보상을 모두)
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 받는다" }
		end
		local got = Cash.passClaim(s.acct, now, s.hero.level, s.hero.level, b)
		if got > 0 then
			s.dirty = true
			saveSoon(s)
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok = got > 0
		view.got = got
		view.why = if got > 0 then nil else "받을 보상이 없다"
		return view
	elseif a == "rename" then
		local h = s.hero
		local c = s.cid and Account.find(s.acct, s.cid)
		if not h or not c then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		elseif Bag.count(h, "bm_rename") <= 0 then
			return { ok = false, why = "이름 바꾸기 주문서가 없다" }
		elseif typeof(b) ~= "string" or b == c.name then
			return { ok = false, why = "새 이름을 적어 주세요" }
		elseif s.renameBusy then
			return { ok = false, why = "앞의 일을 처리하고 있습니다. 잠시만 기다려 주세요" }
		end
		-- (2026-11-19 검토: 주문서를 먼저 쓴다 — 그 전에는 「있는가」만 보고 이름을 저장소에 묻는 사이(기다림)에 주문서를 창고로 옮겨 두면, 끝에 쓰는 것이 말없이 실패해 주문서 없이 이름이 바뀌었다.
		--  이름을 못 쓰게 되면 주문서를 돌려준다 · 묻는 동안 또 누른 것은 받지 않는다)
		if not Bag.take(h, "bm_rename", 1) then
			return { ok = false, why = "이름 바꾸기 주문서가 없다" }
		end
		s.renameBusy = true
		local passed, ok, why = pcall(function()
			local ok2, why2 = nameFree(s, b, c.id)
			if ok2 then
				ok2, why2 = claim(s, b)
			end
			return ok2, why2
		end)
		s.renameBusy = nil
		if not passed or not ok or s.hero ~= h then
			-- 못 바꿨다: 주문서를 돌려준다 — 이 캐릭터의 가방에(들어가면) · 아니면 계정의 구매 보관함에
			--  (2026-12-11 S722: 전에는 돌려준 결과를 보지 않았다 — 이름을 묻는 사이 소비 탭이 차거나 캐릭터를 바꾸면(바꾸기 전 캐릭터는 이미 주문서 없이 저장됐다) 유료 주문서가 사라졌다)
			if not (s.hero == h and Bag.give(h, "bm_rename", 1)) then
				Cash.toBox(s.acct.bm, "bm_rename", 1)
			end
			s.dirty = true
			saveSoon(s)
			sendBag(s)
			return { ok = false, why = if passed and typeof(why) == "string" then why else "잠시 뒤에 다시 확인해 주세요" }
		end
		local old = c.name
		c.name, s.name = b, b
		--  (2026-12-31 S922: 장부는 소문자로 적는다 — 「moon」 → 「Moon」은 같은 칸이라, 방금 적은 이름을 도로 놓아 주면 주인 없는 이름이 됐다)
		if old ~= "" and Account.nameKey(old) ~= Account.nameKey(b) then
			pcall(Store.freeName, Account.nameKey(old), player.UserId)
			task.spawn(pcall, Store.giftRename, player.UserId, Account.nameKey(old), Account.nameKey(b)) -- 아직 받지 않은 관리자의 선물 · 인사의 남은 것도 새 이름으로
		end
		markName(s)
		s.rankSent = nil
		pushRank(s)
		sendBag(s)
		sendSelf(s)
		saveNow(s)
		return { ok = true, name = b }
	elseif a == "pick" then
		-- 선택 상자(2026-11-10 상자 판매 바로잡기): b = 고른 것의 이름표 → 그 상자의 선택 상자를 하나 쓰고 그것을 준다(가진 것이면 하나 더) · 바로 저장 · 가방 · 상점 상태 · 방 사람들
		if not s.hero then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		end
		local ok, got = Cash.pickBox(s.hero, s.acct, b)
		if ok then
			s.dirty = true
			sendBag(s)
			saveNow(s)
			if s.scene and not s.shop then
				sendWho(s.scene)
			end
		end
		local view = Cash.view(s.acct, now, s.passes, s.hero and s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
		view.ok, view.why = ok == true, if ok then nil else got
		view.picked = if ok then b else nil
		view.pickedN = if ok then got else nil
		return view
	elseif a == "dye" then
		-- 염색약(2026-10-22 — sim/dye.luau · 사용자 "무기 색깔 바꾸는거 할수있어? 로브색깔이나"): b = { part = point · robe, id = 색 · "base"(원래) }.
		--  그 곳의 염색약을 하나 쓰고 이 캐릭터의 색을 바꾼다 → 저장 · 방 사람들의 화면(Who — 다른 사람에게도 그 색으로)
		local Dye = require(lune.sim.dye)
		local h = s.hero
		local part = if typeof(b) == "table" then b.part else nil
		local item = Dye.ITEM[part]
		if not h or not item then
			return { ok = false, why = "캐릭터로 들어간 뒤에 쓴다" }
		elseif Bag.count(h, item) <= 0 then
			return { ok = false, why = Dye.data.words.none }
		end
		local ok, why = Dye.apply(h, part, b.id)
		if not ok then
			return { ok = false, why = why }
		end
		Bag.take(h, item, 1)
		sendBag(s)
		sendSelf(s)
		if not s.shop then
			sendWho(s.scene)
		end
		saveNow(s)
		return { ok = true, part = part, id = b.id, name = Dye.name(part, b.id), look = h.look }
	end
	return { ok = false, why = "모르는 요청" }
end

Ops.onCash = onCash

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	claim, forgetIn, markName, moveTo, nameFree, pushRank, roomOf, rooms, saveNow, saveSoon, sendBag, sendSelf, sendWho, sessions = d.claim, d.forgetIn, d.markName, d.moveTo, d.nameFree, d.pushRank, d.roomOf, d.rooms, d.saveNow, d.saveSoon, d.sendBag, d.sendSelf, d.sendWho, d.sessions
	for _, name in { "claim", "forgetIn", "markName", "moveTo", "nameFree", "pushRank", "roomOf", "rooms", "saveNow", "saveSoon", "sendBag", "sendSelf", "sendWho", "sessions" } do
		assert(d[name] ~= nil, "cashOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
