-- 진짜 화면 코드 + 진짜 서버 코드를 켠 게임 한 판(2026-12-12 S735) — tools/test/screen_rig.luau 위에 서비스의 흉내 · 다섯 직업의 계정 · 들어가기까지.
--  SCREEN_GAME({ seed, who, admin }) → g: rig · state(화면의 상태) · World · session() · enterAs(직업) · findButton(이름의 토막) · rnd · int · pick · stores · others(화면 없는 사람들) …
--  쓰는 시험: 275(아무거나 하는 손) · 276(고친 것마다의 상황).
SCREEN_GAME = function(opt)
local rig = SCREEN_RIG()
local SEED, WHO, LONG = opt.seed or 735, opt.who or "riven", opt.long == true
local rs = SEED % 2147483647
local function rnd(): number
	rs = (rs * 48271) % 2147483647
	return rs / 2147483647
end
for _ = 1, 5 do
	rnd()
end
local function int(a: number, b: number): number
	return a + math.floor(rnd() * (b - a + 1))
end
local function pick(list)
	return list[int(1, #list)]
end

-- ---------- 서버의 저장소 · 서비스 ----------
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
local dsList = {}
local function storeOf(name: string)
	if dsList[name] then
		return dsList[name]
	end
	local data = {}
	local ds = { data = data }
	function ds.GetAsync(_, key)
		rig.stask.wait(0.05)
		return copy(data[key])
	end
	function ds.SetAsync(_, key, value)
		rig.stask.wait(0.05)
		data[key] = copy(value)
	end
	function ds.UpdateAsync(_, key, fn)
		rig.stask.wait(0.05)
		local value = fn(copy(data[key]), {})
		if value ~= nil then
			data[key] = copy(value)
		end
		return copy(data[key])
	end
	function ds.RemoveAsync(_, key)
		data[key] = nil
	end
	function ds.GetVersionAtTimeAsync()
		return nil
	end
	function ds.GetSortedAsync(_, _asc, size)
		local rows = {}
		for k, v in data do
			table.insert(rows, { key = k, value = v })
		end
		table.sort(rows, function(a, b)
			return a.value > b.value
		end)
		local page = {}
		for i = 1, math.min(size, #rows) do
			page[i] = rows[i]
		end
		return { IsFinished = true, GetCurrentPage = function() return page end, AdvanceToNextPageAsync = function() end }
	end
	function ds.GetRangeAsync()
		local rows = {}
		for k, v in data do
			table.insert(rows, { key = k, value = copy(v) })
		end
		return rows
	end
	dsList[name] = ds
	return ds
end
local SV = rig.serverServices
SV.DataStoreService = { GetDataStore = function(_, name) return storeOf(name) end, GetOrderedDataStore = function(_, name) return storeOf(name) end }
SV.MemoryStoreService = { GetHashMap = function(_, name) return storeOf("mem_" .. name) end, GetSortedMap = function(_, name) return storeOf("mem_" .. name) end }
SV.MessagingService = { PublishAsync = function() end, SubscribeAsync = function() return { Disconnect = function() end } end }
local market = { PromptProductPurchase = function() end, PromptGamePassPurchase = function() end, UserOwnsGamePassAsync = function() return false end, PromptGamePassPurchaseFinished = rig.Signal("gp"), PromptProductPurchaseFinished = rig.Signal("pp") }
function market.GetProductInfoAsync() return { PriceInRobux = 100, Name = "x" } end
market.GetProductInfo = market.GetProductInfoAsync
SV.MarketplaceService = market
SV.TextService = { FilterStringAsync = function(_, text)
	return { GetNonChatStringForBroadcastAsync = function() return text end, GetChatForUserAsync = function() return text end }
end }
SV.AnalyticsService = setmetatable({}, { __index = function() return function() end end })
SV.PolicyService = { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = true, AllowedExternalLinkReferences = {} } end }
SV.HttpService = { JSONEncode = function() return "{}" end, JSONDecode = function() return {} end, GenerateGUID = function() return "guid-" .. tostring(int(1, 1e9)) end }
SV.TeleportService = { TeleportAsync = function() error("시험: 다른 서버로 옮기지 않는다") end, ReserveServerAsync = function() return "code", "srv" end, TeleportInitFailed = rig.Signal("tf"), LocalPlayerArrivedFromTeleport = rig.Signal("ta") }
SV.StarterPlayer = { EnableMouseLockOption = true }
SV.BadgeService = { AwardBadge = function() end, UserHasBadgeAsync = function() return false end }
SV.GroupService = { GetGroupsAsync = function() return {} end }

local sreq, creq = rig.server.require, rig.client.require
local UID = 900101
rig.raw(rig.player, "UserId", UID)
rig.player.Name = "fuzz1"
rig.raw(rig.player, "DisplayName", "fuzz1")
rig.server.loaded["ServerScriptService/server/lune/modules/admin"] = { is = function(p) return opt.admin == true and (p == rig.player or p == UID) end, isId = function(id) return opt.admin == true and id == UID end, IDS = {} }

-- 겨울 이벤트 기간의 어느 낮
local oldBase = clock.base
local Winter = sreq("ReplicatedStorage/shared/lune/sim/winter")
clock.base = Winter.FROM + 3 * 86400 + 12 * 3600 - 1000
local function today(): number
	return clock.base + math.floor(clock.now)
end
Winter.clock = today
sreq("ReplicatedStorage/shared/lune/sim/reveal").clock = today

-- ---------- 계정: 다섯 직업의 캐릭터를 가진 사람 ----------
local Account = sreq("ReplicatedStorage/shared/lune/sim/account")
local Hero = sreq("ReplicatedStorage/shared/lune/sim/hero")
local Bag = sreq("ReplicatedStorage/shared/lune/sim/bag")
local Items = sreq("ReplicatedStorage/shared/lune/sim/items")
local QUEST = sreq("ReplicatedStorage/shared/lune/data/quests.generated")
local LEVELS = { axion = 45, riven = 155, reaper = 118, salamander = 200, mooni = 88 }
local ORDER = opt.order or { "axion", "riven", "reaper", "salamander", "mooni" } -- (opt.order — 그 직업들만: 아르테의 시험 321 · 2026-12-25)
local function makeAccount(uid: number, classes, prefix: string)
	local acct = Account.new()
	for k, class in classes do
		local h = Hero.new(uid, class)
		if opt.fresh then -- 막 만든 캐릭터 그대로(짐 · 끝낸 퀘스트를 넣지 않는다) — opt.fresh(h, sreq)가 손본다
			opt.fresh(h, sreq)
			local name = prefix .. k
			Account.add(acct, name, class, Hero.pack(h), clock.base)
			storeOf("LuneNames_v1").data[Account.nameKey(name)] = { u = uid, at = 0 }
			continue
		end
		local level = (opt.levels or LEVELS)[class] or LEVELS[class]
		Hero.setLevel(h, level, Hero.jobAt(level))
		Hero.autoSkill(h)
		h.ap += 30
		h.money, h.dust = 5000000, 5000
		h.tut = sreq("ReplicatedStorage/shared/lune/sim/tutorial").finished()
		for _ = 1, 4 do -- (가방 확장권 네 번 — 여러 가지를 넣어 둔다)
			Bag.growPaid(h)
		end
		local KINDS = { bmRename = true, bmDyePoint = true, bmDyeRobe = true, bmBox = true, bmPick = true, bmTele = true, bmExp = true, bmDrop = true, bmStore = true, bmBag = true }
		for _, g in Items.data.GOODS do
			if KINDS[g.kind] or rnd() < 0.15 then
				Bag.give(h, g.id, int(1, if KINDS[g.kind] then 3 else 20))
			end
		end
		-- 장비: 입은 것 + 가방의 것(제 레벨까지의 단계 · 아무 성능 · 별 몇 개) · 창고에도 몇 개
		for k2, sl in Items.data.SLOTS do
			local stage = 1
			for _, st in Items.data.STAGES do
				if st <= level then
					stage = st
				end
			end
			local it = Items.make(sl.id, stage, int(1, 5), class)
			it.star = int(0, 8)
			Bag.add(h, it)
			Bag.equip(h, it.id)
			local low = Items.data.STAGES[int(1, math.max(1, table.find(Items.data.STAGES, stage) or 1))]
			local spare = Items.make(sl.id, low, int(1, 5), if rnd() < 0.7 then class else pick(ORDER))
			spare.star, spare.broken = int(0, 14), rnd() < 0.15
			Bag.add(h, spare)
			if k2 % 4 == 0 then
				for slot, g2 in h.gear do
					if type(g2) == "table" and g2.id == spare.id then
						Bag.storeIn(h, "gear", slot)
						break
					end
				end
			end
		end
		-- 주민과는 거의 다 인사했다(처음 만난 사람만 인사부터 — 나머지는 바로 그 창이 열린다)
		h.bond = h.bond or {}
		h.bond.met = h.bond.met or {}
		for npc in Items.data.NPCDO do
			if rnd() < 0.85 then
				h.bond.met[npc] = true
			end
		end
		for _, q in QUEST.list do
			if q.playable and q.lv <= h.level - 4 then
				h.quests[q.id] = { done = true, c = {} }
			end
		end
		if k == 1 then
			for tabN, tab in { "use", "etc" } do -- 창고(계정의 것)에도 몇 가지
				for slot = 1, 6 do
					if h[tab][slot] then
						Bag.storeIn(h, tab, slot, 1)
					end
				end
				local _ = tabN
			end
			acct.store = Bag.packStore(h)
		end
		local name = prefix .. k
		Account.add(acct, name, class, Hero.pack(h), clock.base)
		storeOf("LuneNames_v1").data[Account.nameKey(name)] = { u = uid, at = 0 }
	end
	acct.bm.luna = 200000
	-- 캐시의 것: 펫 · 탈것 · 캐시 무기 · 데미지 스킨 · 말풍선 · 이름표 몇 개씩
	local Cash = sreq("ReplicatedStorage/shared/lune/sim/cash")
	for set, all in { pets = Cash.PET, mounts = Cash.MOUNT, wskins = Cash.WSKIN, dskins = Cash.DSKIN } do
		local ids = {}
		for id in all do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _ = 1, math.min(4, #ids) do
			acct.bm[set][pick(ids)] = true
		end
	end
	storeOf("LuneAccount_v1").data["acct_" .. uid] = copy(Account.pack(acct))
end
makeAccount(UID, ORDER, "화면")

-- ---------- 켠다 ----------
rig.raw(rig.clientServices.LocalizationService, "RobloxLocaleId", opt.locale or "ko-kr") -- 로블록스의 언어 설정
local began = os.clock()
rig.last = "서버 시작"
rig.stask.spawn(function()
	sreq("ServerScriptService/server/lune/boot").start()
end)
rig.run(0.5)
if opt.before then
	opt.before(rig) -- (화면이 켜지기 전 — 기기 · 화면의 크기를 정한다: 시험 303)
end
rig.last = "화면 시작"
local Boot
rig.ctask.spawn(function()
	Boot = creq("Client/lune/boot")
	Boot.start()
end)
rig.run(3)
local function dump(label: string, n: number?)
	print("[screen] " .. label, "오류", #rig.order, "인스턴스", rig.alive, "연결", rig.conns, ("게임 %.0f초 · 실제 %.1f초"):format(clock.now - 1000, os.clock() - began))
	if n then
		local list = rig.buttons()
		for k = 1, math.min(n, #list) do
			local b = list[k]
			print("   ", rig.fullName(b.t), math.floor(b.x), math.floor(b.y), math.floor(b.w) .. "x" .. math.floor(b.h))
		end
	end
end
local function findButton(part: string)
	for _, b in rig.buttons() do
		if string.find(rig.fullName(b.t), part, 1, true) then
			return b
		end
	end
	return nil
end
rig.run(2)
dump("처음 화면", 10)
if opt.started then
	opt.started(rig, creq("Client/lune/stage")) -- (첫 화면이 뜬 뒤)
end
rig.press(rig.view.X / 2, rig.view.Y / 2)
rig.run(2)

local state = Boot.state
local World = sreq("ServerScriptService/server/lune/modules/world")
local SCENES = sreq("ReplicatedStorage/shared/lune/data/scenes.generated")
local Weekly = sreq("ReplicatedStorage/shared/lune/sim/weekly")
local Input = creq("Client/lune/input")
local Windows = creq("Client/lune/ui/windows")
local Stage = creq("Client/lune/stage")
local function session()
	return World.session(rig.player)
end
local function ui()
	return rig.playerGui.LuneStage.Holder.Ui
end
local function atTitle(): boolean
	return ui():FindFirstChild("Title") ~= nil
end
-- 캐릭터 고르기 화면에서 그 직업으로 들어간다
local function enterAs(class: string?): boolean
	local b = nil
	for _ = 1, 5 do
		b = findButton("Pick" .. (if class then table.find(ORDER, class) else int(1, 5)))
		if b then
			break
		end
		rig.run(0.5)
	end
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.3)
	if atTitle() then
		local e = findButton("Bottom.Enter")
		if e then
			rig.press(e.x, e.y)
		end
	end
	rig.run(0.5)
	local k = findButton("KeyType_" .. (if rnd() < 0.5 then "arrow" else "wasd")) -- (처음 온 계정: 키 배치를 묻는다)
	if k then
		rig.press(k.x, k.y)
	end
	rig.run(5)
	return not atTitle() and session() ~= nil and session().hero ~= nil
end

local report0 = rig.report
function rig.report(kind: string, text: string)
	if string.find(text, "문이 열리지 않았다", 1, true) and state.body then
		local s = session()
		local h = s and s.hero
		text ..= ("  (화면 %.0f,%.0f · 서버 %s %.0f,%.0f · 살아 %s · 보낸 %s,%s · 상점 %s · 잠긴 %s · 장면 %s)"):format(state.body.x, state.body.y, tostring(s and s.scene), h and h.x or 0, h and h.y or 0, tostring(h and h.alive), tostring(state.sentX), tostring(state.sentY), tostring(s and s.shop), tostring(s and s.loading), tostring(h and (h.inCheck or h.inCine)))
	end
	return report0(kind, text)
end
rig.last = "들어가기"
expect(enterAs(WHO), "들어갔다 " .. WHO)
-- 화면 없는 사람: 제 계정으로 세계에 들어와 있는 또 하나의 사람(파티 · 길드 · 친구 · 같은 맵의 사람)
local others = {}
local function addOther(uid: number, class: string, prefix: string)
	makeAccount(uid, { class }, prefix)
	local p = rig.other(uid, "fuzz" .. uid)
	rig.run(0.5)
	rig.from(p, "Ready")
	rig.run(0.5)
	rig.from(p, "Chars", "enter", 1)
	rig.run(0.5)
	expect(World.session(p) ~= nil and World.session(p).hero ~= nil, "다른 사람이 들어왔다 " .. prefix)
	local o = { p = p, uid = uid, name = prefix .. 1 }
	table.insert(others, o)
	return o
end
dump("게임")
-- 길드를 만든다(다솜 앞 · 「중복 확인」 → 「만들기」 — 화면의 사람)
local function makeGuild(name: string): boolean
	for key, sc in SCENES.scenes do
		for _, n in sc.npcs or {} do
			if n.id == "guildclerk" and not string.find(key, "#", 1, true) and key ~= "ct_guild" then
				World.jump(rig.player, key)
				rig.run(2)
				session().hero.x, session().hero.y = n.x, n.y
				sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", rig.player, n.x, n.y)
				rig.from(rig.player, "Guild", "check", name)
				rig.run(1)
				rig.from(rig.player, "Guild", "create", name)
				rig.run(2)
				return session().hero.guild ~= nil and session().hero.guild ~= false
			end
		end
	end
	return false
end

-- 만들어 두고 아직 내놓지 않은 상품(공방 bm.js BM_HOLD)을 이 시험에서만 연다(2026-12-31 S923) — 서버 · 화면의 자료 둘 다
local function openHeld()
	for _, req in { sreq, creq } do
		local BM = req("ReplicatedStorage/shared/lune/data/bm.generated")
		for _, p in BM.products do
			if table.find(BM.shop.hold.ids, p.id) then
				p.built = true
			end
		end
		local look = BM.shop.rows.look
		table.clear(look)
		for _, id in BM.shop.hold.full do
			table.insert(look, id)
		end
	end
end

return {
	openHeld = openHeld,
	makeGuild = makeGuild,
	rig = rig, state = state, World = World, SCENES = SCENES, Weekly = Weekly, Input = Input, Windows = Windows, Stage = Stage, Boot = Boot,
	session = session, ui = ui, atTitle = atTitle, enterAs = enterAs, findButton = findButton, dump = dump,
	rnd = rnd, int = int, pick = pick, storeOf = storeOf, copy = copy, sreq = sreq, creq = creq, UID = UID, ORDER = ORDER,
	addOther = addOther, others = others, makeAccount = makeAccount, began = began,
	close = function()
		clock.base = oldBase
	end,
}
end
