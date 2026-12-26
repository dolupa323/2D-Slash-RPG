-- 「달의 계승자」 — 서버가 받는 모든 요청에 정상 값 · 엉터리 값을 섞어 마구 넣어 본다(2026-12-12 S734 — 사용자 "계속버그찾아서 디보깅해 버그많네").
--  다섯 사람(직업마다 하나 · 레벨이 다르다)이 한 서버에서 요청 60여 가지를 되는대로 보낸다. 값 = 서버가 화면에 보낸 것(아이템 · 기술 · 맵 · 사람의 이름표와 수)을 모은 것 +
--  엉터리(음수 · 소수 · 무한 · 글자가 깨진 글 · 표 · 빈 값). 실제 게임처럼 net/packets.luau의 꼴 검사를 지난 것만 서버가 받는다.
--  보는 것:
--   ① 서버 코드에서 오류가 나지 않는다(요청 · 한 걸음 · 저장)
--   ② 사람의 달돈 · 경험치 · 남은 점수 · 체력 · 가방의 수가 늘 말이 되는 수다(음수 · 소수 · 무한이 없다) · 같은 장비가 두 번 있지 않다
--   ③ 저장하는 값이 저장소가 받는 꼴이다(섞인 표 · 구멍 난 표 · 무한 · 깨진 글자가 없다 — 하나라도 있으면 그 계정의 저장이 통째로 실패한다)
--   ⑤ 물건이 복사되지도 사라지지도 않는다: 저장소가 늦게 답하고 가끔 실패하는 가운데 가방 · 창고 · 경매장 · 캐릭터 바꾸기 · 나갔다 들어오기를 섞은 뒤, 표시해 둔 재료의 총수가 처음과 같다
--   ④ 화면으로 보내는 값이 로블록스 통신이 온전히 나르는 꼴이다(섞인 표는 이름표 쪽이 · 구멍 난 배열은 뒤쪽이 사라진다)
--  LUNE_FUZZ=<횟수>[:<씨앗>] 이면 그만큼 길게(보통은 짧게 · 늘 같은 씨앗 — 서버 안의 주사위는 씨앗이 없어 다시 돌리면 거의 같은 결과).
local CALLS = FUZZ_N or 2500
local SEED = FUZZ_SEED or 734

local PACKETS = req("ReplicatedStorage/shared/lune/net/packets")

-- ---------- 난수(씨앗이 같으면 늘 같다) ----------
local rs = SEED % 2147483647
local function rnd(): number
	rs = (rs * 48271) % 2147483647
	return rs / 2147483647
end
local function int(a: number, b: number): number
	return a + math.floor(rnd() * (b - a + 1))
end
local function pick(list)
	return list[int(1, #list)]
end

-- ---------- 꼴 검사 ----------
local function badUtf8(s: string): boolean
	return utf8.len(s) == nil
end
local shapeSeen = {}
-- 표 하나를 훑는다. mode = "save"(저장소) · "net"(통신)
local function shape(v, mode: string, where: string, path: string, depth: number, out)
	local ty = typeof(v)
	if ty == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			out[where .. " " .. path .. " = " .. tostring(v)] = true
		end
	elseif ty == "string" then
		if mode == "save" and badUtf8(v) then -- (저장소는 깨진 글자를 받지 않는다 · 통신은 그대로 나른다)
			out[where .. " " .. path .. " = 깨진 글자"] = true
		end
	elseif ty == "table" then
		if depth > 12 then
			out[where .. " " .. path .. " = 너무 깊다(되도는 표?)"] = true
			return
		end
		local nums, others, top = 0, 0, 0
		for k in v do
			if typeof(k) == "number" then
				nums += 1
				top = math.max(top, k)
				if k ~= math.floor(k) or k < 1 then
					out[where .. " " .. path .. " = 이상한 번호 열쇠 " .. tostring(k)] = true
				end
			elseif typeof(k) == "string" then
				others += 1
			else
				out[where .. " " .. path .. " = 열쇠가 " .. typeof(k)] = true
			end
		end
		if nums > 0 and others > 0 then
			out[where .. " " .. path .. " = 섞인 표(번호 " .. nums .. " · 이름 " .. others .. ")"] = true
		elseif nums > 0 and top ~= nums then
			out[where .. " " .. path .. " = 구멍 난 표(" .. nums .. "개 · 끝 번호 " .. top .. ")"] = true
		end
		for k, x in v do
			shape(x, mode, where, path .. "." .. (if typeof(k) == "number" then "#" else tostring(k)), depth + 1, out)
		end
	elseif ty ~= "nil" and ty ~= "boolean" and not (mode == "net" and ty ~= "function" and ty ~= "thread") then
		out[where .. " " .. path .. " = " .. ty] = true
	end
end
local problems = {} -- [글] = 처음 본 호출
local order = {}
local last = ""
local function report(kind: string, text: string)
	local key = kind .. " | " .. text
	if not problems[key] then
		problems[key] = last
		table.insert(order, key)
	end
end
local function checkShape(v, mode: string, where: string)
	local out = {}
	shape(v, mode, where, "", 0, out)
	for text in out do
		report(if mode == "save" then "저장" else "통신", text)
	end
end

-- ---------- 화면이 받은 값에서 이름표 · 수를 모은다(엉터리 말고 「있는 것」도 넣어야 깊은 곳까지 간다) ----------
local words, wordSet, nums, numSet = {}, {}, {}, {}
local function learn(v, depth: number)
	if typeof(v) == "string" then
		if #v > 0 and #v <= 40 and not wordSet[v] and #words < 6000 then
			wordSet[v] = true
			table.insert(words, v)
		end
	elseif typeof(v) == "number" then
		if v == math.floor(v) and v >= 0 and v < 1e12 and not numSet[v] and #nums < 4000 then
			numSet[v] = true
			table.insert(nums, v)
		end
	elseif typeof(v) == "table" and depth < 7 then
		for k, x in v do
			if typeof(k) == "string" then
				learn(k, depth + 1)
			end
			learn(x, depth + 1)
		end
	end
end

-- ---------- 저장소 · 서비스의 흉내 ----------
local function copy(v) -- 저장소처럼: 넣을 때 · 꺼낼 때 새 표
	if typeof(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
local lag, fail = 0, 0
local slowBy = nil :: number? -- 정해진 장면에서: 저장소가 늘 이만큼 늦게 답한다
local function newStore(name: string, ordered: boolean)
	local data = {}
	local ds = {}
	local function slow() -- 실제 저장소: 답이 늦다 · 가끔 실패한다
		if slowBy then
			task.wait(slowBy)
		elseif lag > 0 then
			task.wait(rnd() * lag)
		end
		if rnd() < fail then
			error("502: 저장소가 답하지 않는다(시험)")
		end
	end
	function ds.GetAsync(_, key)
		slow()
		return copy(data[key])
	end
	local function put(key, value)
		expect(typeof(key) == "string" and #key >= 1 and #key <= 50, "저장소의 열쇠 " .. name .. " " .. tostring(key))
		if ordered then
			if typeof(value) ~= "number" or value ~= math.floor(value) or value < 0 or value > 2 ^ 63 then
				report("저장", name .. " = 순위판에 넣을 수 없는 값 " .. tostring(value))
			end
		else
			checkShape(value, "save", name)
		end
		data[key] = copy(value)
	end
	function ds.SetAsync(_, key, value)
		local kept = copy(value) -- (부른 때의 값이 적힌다)
		slow()
		put(key, kept)
	end
	function ds.UpdateAsync(_, key, fn)
		slow()
		local value = fn(copy(data[key]), {})
		if value ~= nil then
			put(key, value)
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
	ds.data = data
	return ds
end
local dsList = {}
local function storeOf(name: string, ordered: boolean)
	dsList[name] = dsList[name] or newStore(name, ordered)
	return dsList[name]
end
SERVICE("DataStoreService", {
	GetDataStore = function(_, name) return storeOf(name, false) end,
	GetOrderedDataStore = function(_, name) return storeOf(name, true) end,
})
SERVICE("MemoryStoreService", {
	GetHashMap = function(_, name) return storeOf("mem_" .. name, false) end,
	GetSortedMap = function(_, name)
		local ds = storeOf("mem_" .. name, false)
		ds.GetRangeAsync = function()
			local rows = {}
			for k, v in ds.data do
				table.insert(rows, { key = k, value = copy(v) })
			end
			return rows
		end
		return ds
	end,
})
SERVICE("MessagingService", {
	PublishAsync = function(_, topic, msg) checkShape(msg, "save", "서버끼리의 알림 " .. tostring(topic)) end,
	SubscribeAsync = function() return { Disconnect = function() end } end,
})
local market = { prompts = 0 }
market.PromptProductPurchase = function() market.prompts += 1 end
market.PromptGamePassPurchase = function() market.prompts += 1 end
market.UserOwnsGamePassAsync = function() return false end
market.PromptGamePassPurchaseFinished = { Connect = function() end }
market.PromptProductPurchaseFinished = { Connect = function() end }
SERVICE("MarketplaceService", market)
local filterBad = 0
SERVICE("TextService", { FilterStringAsync = function(_, text)
	if badUtf8(text) then
		filterBad += 1
		error("깨진 글자") -- 실제 거르기도 오류를 낸다
	end
	return { GetNonChatStringForBroadcastAsync = function() return text end, GetChatForUserAsync = function() return text end }
end })
local beat = nil
SERVICE("Players", { PlayerAdded = { Connect = function() end }, PlayerRemoving = { Connect = function() end }, GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = { Connect = function(_, fn) beat = fn end }, IsStudio = function() return false end, IsServer = function() return true end })

-- ---------- 통신 ----------
local handlers = {}
local function sent(name: string, ...)
	if not PACKETS[name] or PACKETS[name].Direction ~= "ServerToClient" then
		report("통신", "없는 패킷 " .. tostring(name))
	end
	for i = 1, select("#", ...) do
		local v = (select(i, ...))
		checkShape(v, "net", name .. "(" .. i .. ")")
		if name ~= "Snap" and name ~= "Heroes" then
			learn(v, 0)
		end
	end
end
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, _player, ...) sent(name, ...) end,
	FireAllClients = function(name, ...) sent(name, ...) end,
	OnServer = function(name, fn) handlers[name] = fn end,
})
local ADMIN = 900005
MOCK("ServerScriptService/server/lune/modules/admin", { is = function(p) return typeof(p) == "table" and p.UserId == ADMIN end, isId = function(id) return id == ADMIN end, IDS = {} })

local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local WM = req("ReplicatedStorage/shared/lune/data/worldmap.generated")
local QUEST = req("ReplicatedStorage/shared/lune/data/quests.generated")
local World = req("ServerScriptService/server/lune/modules/world")

-- ---------- 돌리기: 요청은 저마다의 실(코루틴)에서 — 저장을 기다리는 동안 다른 요청이 끼어든다(실제 서버와 같다) ----------
local open = 0 -- 아직 끝나지 않은 요청
local onDone = nil :: any -- 요청이 끝난 때(답을 본다)
local function run(what: string, fn, ...)
	local args = table.pack(...)
	local result = nil
	local done = onDone
	onDone = nil
	open += 1
	local co = coroutine.create(function()
		local ok, err = xpcall(function()
			result = table.pack(fn(table.unpack(args, 1, args.n)))
			if done then
				done(result)
			end
		end, function(e)
			return tostring(e) .. "\n" .. debug.traceback(nil, 2)
		end)
		if not ok then
			local first = string.match(err, "^[^\n]*") or err
			local at = {}
			for file, line in string.gmatch(err, "([%w_/%.]+):(%d+)") do
				if #at < 6 then
					table.insert(at, file .. ":" .. line)
				end
			end
			report("오류", what .. " — " .. first .. "  [" .. table.concat(at, " < ") .. "]")
		end
		open -= 1
	end)
	coroutine.resume(co)
	return result
end
local function flow(seconds: number)
	local ok, err = pcall(advance, seconds)
	if not ok then
		report("오류", "기다리던 일 — " .. tostring(err))
	end
end
-- 화면은 1초에 여러 번 자기 자리를 보낸다: 맵을 옮긴 뒤 그 첫 보고가 와야 서버가 「화면이 열렸다」고 본다(그 전에는 거의 모든 일이 「잠시 뒤에」로 막힌다 — 처음에는 이것을 빠뜨려 요청의 96%가 막혀 있었다)
local players = {}
local function here(p)
	local s = World.session(p)
	if s and s.hero and not s.leaving and not p.kicked then
		run("자리 보고", handlers.Move, p, s.hero.x, s.hero.y, if s.hero.face == -1 then -1 else 1)
	end
end
local function step(seconds: number)
	local t = 0
	while t < seconds do
		for _, p in players do
			if rnd() < 0.8 then
				here(p)
			end
		end
		run("서버의 한 걸음", beat, 0.1)
		flow(0.1)
		t += 0.1
	end
end

-- 겨울 이벤트 기간의 어느 날(씨앗마다 다르다 — 크리스마스도 낀다)
local Winter0 = req("ReplicatedStorage/shared/lune/sim/winter")
local dayShift = int(0, 45) * 86400 + 12 * 3600
local oldBase, oldWinterClock, oldRevealClock = clock.base, Winter0.clock, nil
clock.base = Winter0.FROM + dayShift -- 서버의 날짜도 같은 날(2023년이면 12월에 나온 보스들이 「아직 깨어나지 않았다」로 막힌다) — 끝에 되돌린다
local function today(): number
	return clock.base + math.floor(clock.now)
end
Winter0.clock = today
local Reveal0 = req("ReplicatedStorage/shared/lune/sim/reveal")
oldRevealClock = Reveal0.clock
Reveal0.clock = today
run("서버 시작", World.start)

-- 꾸미기의 이름표들(가질 수 있는 모든 것)
local COSMETIC = { pets = {}, mounts = {}, wskins = {}, dskins = {}, bubbles = {}, ntags = {}, chairs = {} } -- (chairs — 의자 2026-12-18 S799)
do
	local Cash0 = req("ReplicatedStorage/shared/lune/sim/cash")
	local all = setmetatable({}, { __index = function() return true end })
	COSMETIC.dskins = Cash0.dskinList(all)
	COSMETIC.wskins = Cash0.skinList(all)
	COSMETIC.bubbles = Cash0.bubbleList(all)
	COSMETIC.ntags = Cash0.ntagList(all)
	COSMETIC.chairs = Cash0.chairList(all)
	local Ride0 = req("ReplicatedStorage/shared/lune/data/ride.generated")
	for key, want in { pets = "pets", mounts = "mounts" } do
		for id in Ride0[want] or {} do
			if typeof(id) == "string" then
				table.insert(COSMETIC[key], id)
			end
		end
		table.sort(COSMETIC[key])
	end
end

-- ---------- 다섯 사람 ----------
local LEVELS = { axion = 12, riven = 64, reaper = 118, salamander = 155, mooni = 200 }
local i = 0
for _, class in { "axion", "riven", "reaper", "salamander", "mooni" } do
	i += 1
	local uid = 900000 + i
	local acct = Account.new()
	for k = 1, 2 do
		local h = Hero.new(uid, class)
		local level = if k == 1 then LEVELS[class] else math.max(30, LEVELS[class] - 25)
		Hero.setLevel(h, level, Hero.jobAt(level))
		Hero.autoSkill(h)
		h.ap, h.sp = h.ap + 30, h.sp
		h.money = 5000000
		h.dust = 5000
		h.tut = req("ReplicatedStorage/shared/lune/sim/tutorial").finished()
		Bag.give(h, "etc_bh_sap", 40)
		Bag.give(h, "etc_bc_ice", 25)
		for _, g in Items.data.GOODS do
			if rnd() < 0.2 and g.id ~= "etc_bh_sap" and g.id ~= "etc_bc_ice" then
				Bag.give(h, g.id, int(1, 20))
			end
		end
		-- 자기 레벨의 퀘스트는 거의 끝낸 사람(보스 · 던전의 문이 열린다) — 가장 높은 것 몇 개는 남겨 둔다
		if h.level >= 30 then
			for _, q in QUEST.list do
				if q.playable and q.lv <= h.level - 4 and rnd() < 0.97 then
					h.quests[q.id] = { done = true, c = {} }
				end
			end
		end
		Account.add(acct, ("마구%d%d"):format(i, k), class, Hero.pack(h), clock.base)
		storeOf("LuneNames_v1", false).data[Account.nameKey(("마구%d%d"):format(i, k))] = { u = uid, at = 0 } -- 이름 장부
	end
	acct.bm.luna = 200000
	acct.bm.chairs = acct.bm.chairs or {}
	acct.bm.chairs.chair_carousel = true -- (의자 2026-12-18 S799: 자리 넷 — 같이 앉기 · 내려 주기)
	for _, key in { "pets", "mounts", "wskins", "dskins", "bubbles", "ntags", "chairs" } do -- 꾸미기: 있는 것 가운데 몇 가지씩
		for _, id in COSMETIC[key] do
			if rnd() < 0.3 then
				acct.bm[key][id] = true
			end
		end
	end
	storeOf("LuneAccount_v1", false).data["acct_" .. uid] = copy(Account.pack(acct))
	local p = { UserId = uid, Name = "fuzz" .. i, DisplayName = "fuzz" .. i, attrs = {}, Parent = true }
	function p:SetAttribute(k, v) self.attrs[k] = v end
	function p:GetAttribute(k) return self.attrs[k] end
	function p:Kick() self.kicked = true end
	function p:IsInGroup() return false end
	table.insert(players, p)
end
local function enter(p)
	p.kicked = nil
	local r = run("Ready", handlers.Ready, p)
	for _ = 1, 40 do
		if World.session(p) and World.session(p).loaded then
			break
		end
		step(0.5)
	end
	r = run("Ready", handlers.Ready, p)
	if r then
		learn(r[1], 0)
		checkShape(r[1], "net", "Ready의 답")
	end
	local s = World.session(p)
	if s and s.acct and not s.hero and s.acct.chars[1] then
		local e = run("Chars", handlers.Chars, p, "enter", pick(s.acct.chars).id)
		if e then
			learn(e[1], 0)
			checkShape(e[1], "net", "Chars의 답")
		end
	end
end
for _, p in players do
	enter(p)
end
for _, p in players do
	local s = World.session(p)
	expect(s ~= nil and s.hero ~= nil, "들어왔다 " .. p.Name)
end

-- ---------- 넣을 값 ----------
for _, c in { CLASSES.classes, CLASSES.skills or {}, Items.data.GOODS } do
	learn(c, 4)
end
local scenes = {}
for key in SCENES.scenes do
	table.insert(scenes, key)
end
table.sort(scenes)
local regions = {}
for id in WM.regions do
	table.insert(regions, id)
end
table.sort(regions)
local quests = {}
for _, q in QUEST.list do
	if typeof(q) == "table" and q.id then
		table.insert(quests, q.id)
	end
end
local skills = {}
for _, c in CLASSES.classes do
	for _, sk in c.skills do
		table.insert(skills, sk.id)
	end
end
table.sort(skills)
local WEIRD = { -1, 0, 1.5, -0.5, 1e9, 1e15, 2 ^ 53, -2 ^ 31, 1 / 0, -1 / 0, 0 / 0, "", " ", "x", "가나다", "\255\254", "@home", string.rep("가", 21), string.rep("a", 64), true, false, {}, { 1, 2, 3 }, { a = 1 }, { { } }, { 0 / 0 }, { [3] = 1 } }
local ACT = {
	Rune = { "answer", "bait", "done", "drop", "miss", "start", "view" }, Tut = { "done", "skip" }, Cine = { "off", "on", "seen" },
	Chars = { "create", "delete", "enter", "leave", "move", "name", "check", "keytype" }, Snow = { "scoop", "throw", "santa" },
	Daily = { "accept", "turn", "view" }, Attend = { "claim", "view" }, Countdown = { "claim", "view" }, Xmas = { "claim", "view" },
	Yut = { "bot", "botOut", "join", "leave", "list", "make", "move", "play", "start", "throw" }, Race = { "start", "end", "view" },
	Chick = { "view", "take", "pick", "att" }, Winter = { "view", "burn", "burnTake", "buy", "cal", "hunt", "journey", "lock", "pass", "pick", "premium", "premiumGift", "rank", "snowman", "stamp", "stamps", "week" },
	KeyType = { "arrow", "wasd" }, Achieve = { "all", "claim", "view" }, Bond = { "meet", "read", "tome", "view" }, Rift = { "enter", "view" }, Week = { "enter", "open", "view" },
	Finder = { "accept", "apply", "deny", "leave", "make", "pass", "start", "view", "withdraw" }, Market = { "browse", "search", "quote", "wish", "wishes", "buy", "collect", "list", "mine", "relist", "back", "settle", "all", "selling" },
	Cash = { "buy", "charge", "cosOut", "dye", "enter", "gift", "giftItem", "leave", "pass", "pick", "petAdd", "petOff", "rename", "ride", "take", "view", "wskin", "luna", "owns", "box", "open", "chair" },
	Macro = { "again", "answer", "focus", "input", "appeal" }, GuildWar = { "enter", "skill", "use", "gradeAdd", "gradeName", "gradePerm", "gradeDel", "assign", "view", "rank" },
	Friend = { "accept", "cancel", "decline", "remove", "send", "view", "whisper" },
	Guild = { "create", "invite", "kick", "role", "master", "notice", "check", "find", "apply", "approve", "reject", "view", "leave", "accept", "decline", "disband", "cancel" },
	Item = { "buy", "buyback", "coinBuy", "coinMake", "craft", "discard", "dismantle", "dismantleGoods", "dismantleMany", "enhance", "equip", "grow", "inherit", "lock", "move", "reroll", "rerollPick", "restore", "sell", "sellMany", "sort", "split", "starTicket", "storeIn", "storeMove", "storeOut", "storeSort", "titleIn", "titleOut", "unequip" },
	Party = { "accept", "decline", "invite", "leave", "who", "kick", "leader" }, Quest = { "accept", "complete", "drop", "tome", "use" }, Channel = { "list", "go" }, Sequence = { "skill", "buff" },
	Admin = { "awaken", "boss", "box", "candy", "dmg", "dust", "gear", "god", "goods", "goto", "heal", "job", "level", "money", "quests", "reset", "santa", "skills", "stat", "stats", "title", "unique", "week", "wnAll", "wnCoin", "wnPass", "xp", "luna", "mats", "potion", "census", "dps", "market", "macroTop", "macroList" },
	Debug = { "gear", "gather", "goto", "hp", "money", "npc", "portal", "potion", "qdrop", "xp", "bot", "botInvite" },
	StatAdd = { "str", "dex", "int", "luk", "hp" },
}
local TABS = { "gear", "use", "etc", "equip" }
-- 그 사람이 정말로 가진 것 · 할 수 있는 것
local function own(s): any
	local h = s.hero
	local k = int(1, 14)
	if not h or k == 1 then
		return pick(players).UserId
	elseif k == 2 then
		local list = {}
		for _, it in h.gear do
			if it then
				table.insert(list, it.id)
			end
		end
		for _, it in h.equip do
			table.insert(list, it.id)
		end
		return if #list > 0 then pick(list) else 1
	elseif k == 3 then
		return pick(TABS)
	elseif k == 4 then
		return int(1, 24)
	elseif k == 5 then
		return pick(scenes)
	elseif k == 6 then
		return pick(regions)
	elseif k == 7 and #quests > 0 then
		return pick(quests)
	elseif k == 8 then
		return pick(skills)
	elseif k == 9 then
		local tab = pick({ h.use, h.etc })
		local st = tab[int(1, math.max(1, #tab))]
		return if st then st.item else pick(Items.data.GOODS).id
	elseif k == 10 then
		return pick(Items.data.GOODS).id
	elseif k == 11 then
		return int(0, 3)
	elseif k == 12 then
		local mates = pick(players)
		local ms = World.session(mates)
		return if ms and ms.name then ms.name else "마구11"
	elseif k == 13 then
		return pick({ "normal", "hard", "easy", true, false })
	end
	return pick(players).UserId
end
local function value(s): any
	local r = rnd()
	if r < 0.5 then
		return own(s)
	elseif r < 0.68 and #words > 0 then
		return pick(words)
	elseif r < 0.8 and #nums > 0 then
		return pick(nums)
	elseif r < 0.86 then
		local t = {}
		for _ = 1, int(1, 5) do
			table.insert(t, own(s))
		end
		return t
	elseif r < 0.9 then
		return { boss = pick(words), mode = pick({ "normal", "hard" }), min = int(1, 200), memo = pick(WEIRD), size = int(0, 8), tab = pick(TABS), n = int(1, 5), slot = int(1, 30), item = pick(words) }
	end
	return WEIRD[int(1, #WEIRD)]
end
local names = {}
for name, def in PACKETS do
	if def.Direction == "ClientToServer" and handlers[name] then
		table.insert(names, name)
	end
end
table.sort(names)
expect(#names >= 55, "서버가 받는 요청 " .. #names .. "가지")
-- 자주 부를 것(깊은 흐름) · 드물게 부를 것
local HEAVY = { "Item", "Item", "Item", "Market", "Market", "Cash", "Cash", "Guild", "Guild", "GuildWar", "Finder", "Party", "Party", "Quest", "Winter", "Skill", "Skill", "Chars", "Week", "Rift", "Daily", "Travel", "Friend" }

local function place(s) -- 사람을 그 장면의 어느 자리로(문 · 주민 · 몬스터 곁 — 가까이 있어야 되는 일들)
	local scene = SCENES.scenes[(string.gsub(s.scene, "#.*$", ""))]
	if not scene or not s.hero then
		return
	end
	local spots = {}
	for _, list in { scene.npcs or {}, scene.portals or {}, scene.spawns or {} } do
		for _, e in list do
			if typeof(e) == "table" and typeof(e.x) == "number" then
				table.insert(spots, e)
			end
		end
	end
	if #spots > 0 then
		local e = pick(spots)
		s.hero.x = e.x
		if typeof(e.y) == "number" then
			s.hero.y = e.y
		end
	end
end

local function whole(v): boolean
	return typeof(v) == "number" and v == v and v >= 0 and v < 1e15 and v == math.floor(v)
end
local function checkHero(s, after: string)
	local h = s.hero
	if not h then
		return
	end
	local function bad(text: string)
		report("상태", after .. " 뒤 — " .. text)
	end
	for _, k in { "money", "xp", "level", "ap", "sp", "dust" } do
		if not whole(h[k]) then
			bad(k .. " = " .. tostring(h[k]))
		end
	end
	if not (h.hp == h.hp and h.hp >= 0 and h.hp <= h.maxHp + 1e-6) then
		bad(("체력 %s / %s"):format(tostring(h.hp), tostring(h.maxHp)))
	end
	if not (h.x == h.x and math.abs(h.x) < 1e6 and h.y == h.y and math.abs(h.y) < 1e6) then
		bad("자리 " .. tostring(h.x) .. ", " .. tostring(h.y))
	end
	for st, n in h.stats do
		if not whole(n) then
			bad("능력치 " .. st .. " = " .. tostring(n))
		end
	end
	for id, lv in h.skills do
		if not whole(lv) then
			bad("스킬 " .. id .. " = " .. tostring(lv))
		end
	end
	local seen = {}
	local function gear(it, where: string)
		if not it.id then
			bad("번호 없는 장비 " .. where)
		elseif seen[it.id] then
			bad("같은 장비가 두 곳에 " .. where .. " · " .. seen[it.id])
		else
			seen[it.id] = where
		end
		if not whole(it.star) then
			bad("별 " .. tostring(it.star))
		end
	end
	for slot, it in h.equip do
		gear(it, "입은 것 " .. slot)
	end
	for _, where in { "gear", "use", "etc" } do
		for n = 1, #h[where] do
			local it = h[where][n]
			if it then
				if it.item then
					local def = Items.goods(it.item)
					if not def then
						bad("없는 물건 " .. tostring(it.item))
					elseif not whole(it.n) or it.n < 1 or it.n > def.stack then
						bad(("묶음 %s = %s(한 칸 %s까지)"):format(it.item, tostring(it.n), tostring(def.stack)))
					end
				else
					gear(it, "가방 " .. n)
				end
			end
		end
	end
	local bm = s.acct and s.acct.bm
	if bm and not whole(bm.luna) then
		bad("루나 = " .. tostring(bm.luna))
	end
end

-- ---------- 사람이 실제로 하는 차례(그 자리에 서서 · 그 값으로) — 되는대로만 보내면 거의 모두 문 앞에서 막힌다 ----------
local Town = req("ReplicatedStorage/shared/lune/sim/town")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Rift = req("ReplicatedStorage/shared/lune/sim/rift")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Daily = req("ReplicatedStorage/shared/lune/sim/daily")
local Market = req("ReplicatedStorage/shared/lune/sim/market")
local CashSim = req("ReplicatedStorage/shared/lune/sim/cash")
local BossCoin = req("ReplicatedStorage/shared/lune/sim/bosscoin")
local towns = {}
for _, key in scenes do
	if Town.is(key) then
		table.insert(towns, key)
	end
end
local npcAt = {} -- [주민 이름표] = { { 장면, x, y } … }
local byDo = {} -- [하는 일(shop · smith · store …)] = 주민 이름표들
for _, key in scenes do
	for _, n in SCENES.scenes[key].npcs or {} do
		npcAt[n.id] = npcAt[n.id] or {}
		table.insert(npcAt[n.id], { key, n.x, n.y })
		local job = Items.data.NPCDO[n.id]
		if job then
			byDo[job] = byDo[job] or {}
			if not table.find(byDo[job], n.id) then
				table.insert(byDo[job], n.id)
			end
		end
	end
end
local productIds, bossIds, dungeonIds, recipeIds, stockIds, goodsIds = {}, {}, {}, {}, {}, {}
for _, q in CashSim.PRODUCTS do
	table.insert(productIds, q.id)
end
for _, b in Weekly.DATA.bosses do
	table.insert(bossIds, b.id)
end
for _, t in Rift.DUNGEON.tiers or Rift.DUNGEON.list or {} do
	table.insert(dungeonIds, t.id)
end
for _, r in Items.data.RECIPES do
	table.insert(recipeIds, r.id)
end
for _, r in Items.data.STOCK do
	table.insert(stockIds, r.id)
end
for _, g in Items.data.GOODS do
	table.insert(goodsIds, g.id)
end
local shopIds = {}
for _, r in Winter.DATA.shop do
	table.insert(shopIds, r.id)
end
local function go(p, key: string, x: number?, y: number?) -- 그 자리에 선다(문을 걸어 지나는 대신)
	local s = World.session(p)
	if not s or not s.hero or s.leaving or s.shop then
		return false
	end
	if s.scene ~= key then
		World.jump(p, key)
	end
	if s.loading and rnd() < 0.92 then
		here(p)
	end
	if x then
		s.hero.x, s.hero.y = x, y or s.hero.y
	end
	return s.scene == key
end
local function toNpc(p, s, id: string): boolean
	local spots = npcAt[id]
	if not spots then
		return false
	end
	local at = pick(spots)
	s.hero.bond.met[id] = true
	return go(p, at[1], at[2], at[3])
end
local function toJob(p, s, job: string): boolean
	return byDo[job] ~= nil and toNpc(p, s, pick(byDo[job]))
end
local function toTown(p, s): boolean
	return Town.is(s.scene) or go(p, pick(towns))
end
-- 의자(2026-12-18 S799): 요청의 값 — 가진 의자로 펴기 · 같은 방 남의 의자에 같이 앉기(있는 자리 · 없는 자리) · 일어나기 · 내려 주기(같이 앉은 사람 · 아무나) · 엉터리
local ChairOps = req("ServerScriptService/server/lune/modules/chairOps")
local ChairSim = req("ReplicatedStorage/shared/lune/sim/chair")
local function chairArg(p, s, h): any
	local book = ChairOps.book
	local k = int(1, 12)
	if k == 1 then
		return pick(WEIRD)
	elseif k <= 5 then
		local mine = {}
		for id in s.acct.bm.chairs or {} do
			table.insert(mine, id)
		end
		table.sort(mine)
		local id = if #mine > 0 and rnd() < 0.85 then pick(mine) else pick(COSMETIC.chairs)
		return { a = "open", id = if rnd() < 0.05 then pick(WEIRD) else id, d = pick({ 1, -1, 1, 0, pick(WEIRD) }), say = if rnd() < 0.5 then pick({ "반가워요", "hi", "", string.rep("가", 30), pick(WEIRD) }) else nil }
	elseif k <= 8 then
		local owners = {}
		for owner in book.chairs do
			if owner ~= h.id then
				table.insert(owners, owner)
			end
		end
		table.sort(owners, function(a, b) return tostring(a) < tostring(b) end)
		local owner = if #owners > 0 and rnd() < 0.85 then pick(owners) else pick({ h.id, 0, -1, pick(WEIRD) })
		local rec = book.chairs[owner]
		if rec and rnd() < 0.7 then -- 그 의자가 펴진 맵의 의자 곁에 선다(같이 앉기는 의자 곁에서만 된다 — 아니면 거절만 본다)
			go(p, rec.scene, rec.x + int(-20, 20), rec.y)
		end
		return { a = "join", owner = owner, seat = pick({ 2, 3, 4, 2, 1, 5, 0, pick(WEIRD) }) }
	elseif k <= 10 then
		return { a = "stand" }
	end
	local mineRec = book.chairs[h.id]
	local sitters = {}
	if mineRec then
		for seat, who in mineRec.seats do
			if seat > 1 then
				table.insert(sitters, who)
			end
		end
	end
	table.sort(sitters, function(a, b) return tostring(a) < tostring(b) end)
	return { a = "kick", who = if #sitters > 0 and rnd() < 0.85 then pick(sitters) else pick({ h.id, 0, pick(WEIRD) }) }
end
-- 의자 표의 불변식: 한 사람 한 자리 · 주인 없는 의자 없음 · 방에 없는 사람이 앉아 있지 않다(서버에 있는 사람만 — 나간 사람은 표에서 빠져야 한다)
local chairSeen = { open = 0, join = 0 } -- (의자가 펴져 있던 · 누가 같이 앉아 있던 요청의 수 — 퍼즈가 의자를 정말 건드렸나)
local function checkChairs(after: string)
	local where = {}
	for _, q in players do
		local qs = World.session(q)
		if qs and qs.hero then
			where[qs.hero.id] = qs.scene
		end
	end
	for _, text in ChairSim.check(ChairOps.book, where) do
		report("의자", after .. " 뒤 — " .. text)
	end
	if next(ChairOps.book.chairs) ~= nil then
		chairSeen.open += 1
	end
	if next(ChairOps.book.at) ~= nil then
		for who, a in ChairOps.book.at do
			if a.seat > 1 then
				chairSeen.join += 1
				break
			end
			local _ = who
		end
	end
end
local function slotOf(h, tab: string): number -- 찬 칸 하나
	local list = {}
	for n = 1, #h[tab] do
		if h[tab][n] then
			table.insert(list, n)
		end
	end
	return if #list > 0 then pick(list) else 1
end
local function gearId(h): any
	local list = {}
	for _, it in h.gear do
		if it then
			table.insert(list, it.id)
		end
	end
	if #list == 0 or rnd() < 0.15 then
		for _, it in h.equip do
			table.insert(list, it.id)
		end
	end
	return if #list > 0 then pick(list) else 1
end
local TRACK = { etc_bh_sap = 40, etc_bc_ice = 25 } -- 표시해 둔 재료: 보스만 주는 것(그 보스에는 가지 않는다) · 올리고 사고 옮길 수 있다
local function tracked(h, tab: any, slot: any): boolean -- 버리거나 파는 요청에서 뺀다(그러면 총수가 줄어드는 것이 맞으니까)
	local it = if (tab == "use" or tab == "etc") and typeof(slot) == "number" then h[tab][slot] else nil
	return typeof(it) == "table" and TRACK[it.item] ~= nil
end
local function n5(h, tab: string, slot: number): number
	local it = h[tab][slot]
	return if typeof(it) == "table" and it.n and rnd() < 0.7 then int(1, it.n) else int(1, 5)
end
local function cidKey(q): string
	local qs = World.session(q)
	return ("c%d_%d"):format(q.UserId, if qs and qs.cid then qs.cid else 1)
end
local guildNo = 0
local RECIPE = {
	Item = { 10, function(p, s, h)
		local tab, stab = pick({ "gear", "use", "etc" }), pick({ "use", "etc" })
		local k = int(1, 24)
		if k == 1 then
			return "equip", gearId(h)
		elseif k == 2 then
			local list = {}
			for slot in h.equip do
				table.insert(list, slot)
			end
			table.sort(list)
			return "unequip", if #list > 0 then pick(list) else "weapon"
		elseif k == 3 then
			return "move", tab, slotOf(h, tab), int(1, 30)
		elseif k == 4 then
			return "sort", tab
		elseif k == 5 then
			return "split", stab, slotOf(h, stab), int(1, 8), if rnd() < 0.5 then int(1, 30) else nil
		elseif k == 6 then
			return "lock", tab, slotOf(h, tab), rnd() < 0.3
		elseif k == 7 then
			return pick({ "dismantle", "reroll", "starTicket" }), gearId(h)
		elseif k == 8 then
			return "rerollPick", if s.reroll then s.reroll.id else 1, pick({ "after", "before" })
		elseif k == 9 then
			return "dismantleMany", { gearId(h), gearId(h) }
		elseif k == 10 then
			return pick({ "dismantleGoods", "discard" }), stab, slotOf(h, stab), int(1, 3)
		elseif k <= 13 and toJob(p, s, "shop") then
			local what = pick({ "sell", "sell", "sellMany", "buyback", "buy", "buy" })
			if what == "sell" then
				return what, tab, slotOf(h, tab), int(1, 3)
			elseif what == "sellMany" then
				return what, { gearId(h), gearId(h), gearId(h) }
			elseif what == "buyback" then
				local i = int(1, 3)
				return what, i, if h.buyback and h.buyback[i] then h.buyback[i].key else nil
			end
			return what, pick(stockIds), int(1, 5)
		elseif k <= 16 and toJob(p, s, "smith") then
			local what = pick({ "enhance", "enhance", "restore", "craft", "buy" })
			if what == "enhance" then
				return what, gearId(h), rnd() < 0.3
			elseif what == "restore" then
				return what, gearId(h), gearId(h)
			end
			return what, pick(if what == "craft" then recipeIds else stockIds), 1
		elseif k <= 22 and toJob(p, s, "store") then
			local what = pick({ "storeIn", "storeIn", "storeOut", "storeOut", "storeMove", "storeSort" })
			if what == "storeIn" then
				local slot = slotOf(h, tab)
				return what, tab, slot, if tab == "gear" then nil else n5(h, tab, slot), if rnd() < 0.3 then int(1, 30) else nil
			elseif what == "storeOut" then
				local st = h.store[tab]
				local list = {}
				for n = 1, #st do
					if st[n] then
						table.insert(list, n)
					end
				end
				local slot = if #list > 0 then pick(list) else 1
				return what, tab, slot, if tab == "gear" or not st[slot] then nil else int(1, st[slot].n), if rnd() < 0.3 then int(1, 30) else nil
			elseif what == "storeMove" then
				return what, tab, int(1, 12), int(1, 12)
			end
			return what, tab
		elseif toJob(p, s, "coinshop") then
			local set = pick({ "lavagiant", "firstdragon", "blackwing", "blacktail" })
			return pick({ "coinMake", "coinBuy", "inherit" }), set, if rnd() < 0.5 then 1 else gearId(h), gearId(h)
		end
		return "grow"
	end },
	Market = { 8, function(p, s, h)
		if not toTown(p, s) then
			return nil
		end
		local k = int(1, 10)
		if k <= 4 then
			local tab = pick({ "gear", "use", "etc", "etc" })
			local slot = slotOf(h, tab)
			return "list", tab, slot, if tab == "gear" then 1 else n5(h, tab, slot), { int(1, 500), pick({ 24, 48 }) }
		elseif k <= 7 then
			local boards = Market.boards()
			local key = pick(boards)
			for _ = 1, 6 do
				local doc = storeOf("LuneMarket_v2", false).data["b_" .. key]
				if doc and doc.list and #doc.list > 0 then
					local e = pick(doc.list)
					return "buy", key, e.id, int(1, math.max(1, e.l or 1)), e.p
				end
				key = pick(boards)
			end
			return "browse", key, rnd() < 0.5
		elseif k <= 9 then
			local ids = {}
			for id in s.acct.market.list do
				table.insert(ids, id)
			end
			table.sort(ids)
			return "settle", if #ids > 0 then pick(ids) else "x", pick({ "collect", "back", "relist" })
		end
		return pick({ "all", "mine" }), rnd() < 0.5
	end },
	Cash = { 6, function(p, s, h)
		if not s.shop then
			if rnd() < 0.5 and toTown(p, s) then
				return "enter"
			end
			if rnd() < 0.3 then -- 의자(2026-12-18 S799): 펴기 · 같이 앉기 · 일어나기 · 내려 주기 — 가진 것 · 남의 의자 · 엉터리
				return "chair", chairArg(p, s, h)
			end
			local what = pick({ "take", "view", "rename", "pick", "cosOut", "petAdd", "petAdd", "petOff", "ride", "ride", "dskin", "bubble", "ntag", "wskin" })
			local from = if what == "petAdd" or what == "petOff" then "pets" elseif what == "ride" then "mounts" else what .. "s"
			local list = {}
			for id in s.acct.bm[from] or {} do
				table.insert(list, id)
			end
			table.sort(list)
			if what == "cosOut" then -- 꾸미기를 가방으로 꺼낸다
				list = COSMETIC[pick({ "pets", "mounts", "wskins", "dskins", "bubbles", "ntags", "chairs" })]
			end
			return what, if #list > 0 and rnd() < 0.85 then pick(list) elseif rnd() < 0.3 then false else pick(if rnd() < 0.5 and #words > 0 then words else productIds)
		end
		local k = int(1, 10)
		if k <= 4 then
			return "buy", pick(productIds)
		elseif k <= 6 then
			local other = World.session(pick(players))
			return "gift", { id = pick(productIds), to = if other then other.name else "마구11" }
		elseif k == 7 then
			return "take"
		end
		return "leave"
	end },
	Potion = { 4, function(_p, _s, h)
		local st = h.use[slotOf(h, "use")]
		return if st then st.item else "potion1"
	end },
	Guild = { 7, function(p, s, h)
		local k = int(1, 16)
		if not h.guild then
			if k <= 3 and toJob(p, s, "guild") then
				if s.gchecked and rnd() < 0.8 then
					return "create", s.gchecked
				end
				guildNo += 1
				return "check", "마구길드" .. guildNo
			elseif k <= 8 then
				return pick({ "accept", "decline", "unapply" })
			end
			for _, q in players do
				local qs = World.session(q)
				if qs and qs.hero and qs.hero.guild and rnd() < 0.5 then
					return "apply", qs.hero.guild
				end
			end
			return "find", "마구길드" .. int(1, 5)
		end
		if k <= 5 then
			return "invite", pick(players).UserId
		elseif k <= 7 then
			return pick({ "approve", "reject" }), cidKey(pick(players))
		elseif k == 8 then
			return "kick", cidKey(pick(players))
		elseif k <= 10 then
			return "role", cidKey(pick(players)), pick({ "officer", "member" })
		elseif k == 11 then
			return "master", cidKey(pick(players))
		elseif k == 12 then
			return "notice", pick({ "공지입니다", "", "가나다 #{n}" })
		elseif k == 13 then
			return "leave"
		end
		return pick({ "house", "enter", "view" })
	end },
	GuildWar = { 4, function(p, s)
		local k = int(1, 8)
		if k <= 2 then
			if toTown(p, s) then
				return "enter"
			end
		elseif k == 3 then
			return "skill", pick({ "atk", "crit", "boss", "hp" }), pick({ 1, -1 })
		elseif k == 4 then
			return "gradeAdd", "등급" .. int(1, 5)
		elseif k == 5 then
			return "gradePerm", pick({ "g1", "g2", 1, 2 }), pick({ "invite", "kick", "notice", "skill" })
		elseif k == 6 then
			return "gradeDel", pick({ "g1", "g2", 1, 2 })
		elseif k == 7 then
			return "assign", cidKey(pick(players)), pick({ "g1", "g2", 1, 2 })
		end
		return pick({ "use", "view", "rank" })
	end },
	Party = { 6, function(_p)
		local k = int(1, 10)
		if k <= 4 then
			return "invite", pick(players).UserId
		elseif k <= 8 then
			return "accept"
		end
		return pick({ "leave", "decline", "who" })
	end },
	Week = { 4, function(p, s)
		if rnd() < 0.3 then
			return "open"
		end
		local b = Weekly.boss(pick(bossIds))
		if b.id == "blackhorn" or b.id == "blackclaw" or not go(p, b.door.scene, b.door.x) then
			return "view"
		end
		return "enter", b.id, pick({ "normal", "hard" }), rnd() < 0.5, rnd() < 0.3
	end },
	Finder = { 4, function(p, s)
		local r = rnd()
		if r < 0.45 then
			local b = Weekly.boss(pick({ "shadowarcher", "shadowarcher", "thiefboss", "lavagiant" }))
			if go(p, b.door.scene, b.door.x) then
				if r < 0.2 then
					return "make", b.id, pick({ "normal", "hard" }), { step = int(1, 3), title = pick({ "같이 가요", "", "#{n} %d" }) }
				end
				local leaders = {}
				for uid in World.finderBook and World.finderBook.rooms or {} do
					table.insert(leaders, uid)
				end
				table.sort(leaders)
				return "apply", if #leaders > 0 and rnd() < 0.9 then pick(leaders) else pick(players).UserId
			end
		end
		local book = World.finderBook
		local mine = book and book.rooms[p.UserId]
		if mine and rnd() < 0.8 then
			local list = {}
			for _, uid in mine.apps or {} do
				table.insert(list, uid)
			end
			table.sort(list)
			if #list > 0 and rnd() < 0.7 then
				return pick({ "accept", "accept", "deny" }), pick(list)
			end
			local b = Weekly.boss(mine.boss)
			if b then
				go(p, b.door.scene, b.door.x)
			end
			return pick({ "start", "start", "start", "pass", "leave" }), pick(players).UserId
		end
		return pick({ "accept", "deny", "start", "leave", "withdraw", "pass" }), pick(players).UserId
	end },
	Rift = { 3, function(p, s)
		if #dungeonIds > 0 then
			local t = Rift.tier(pick(dungeonIds))
			if t and t.door and go(p, t.door.scene, t.door.x) then
				return "enter", t.id, rnd() < 0.5
			end
		end
		return "view"
	end },
	Daily = { 4, function(p, s, h)
		local ids = {}
		for id in Daily.DATA.boards do
			table.insert(ids, id)
		end
		table.sort(ids)
		local id = pick(ids)
		local board = Daily.DATA.boards[id]
		s.hero.bond.met[board.npc] = true
		for _, at in npcAt[board.npc] or {} do
			if at[1] == board.scene then
				go(p, at[1], at[2], at[3])
			end
		end
		local st = h.daily[id]
		for _, t in st and st.tasks or {} do
			if t.st == Daily.ON and rnd() < 0.6 then -- 다 잡은 것으로(몬스터를 잡는 시간은 뺀다)
				t.have = t.n
			end
		end
		return pick({ "accept", "turn" }), id, int(1, 3)
	end },
	Winter = { 5, function(_p, s)
		local k = int(1, 12)
		if k == 1 then
			if s.acct.wn and s.acct.wn.hunt and rnd() < 0.5 then
				s.acct.wn.hunt.kills = 200 * int(1, 5)
			end
			return "hunt"
		elseif k <= 4 then
			s.acct.wn = s.acct.wn or Winter.new()
			if rnd() < 0.5 then
				s.acct.wn.coin = (s.acct.wn.coin or 0) + 500
			end
			return "buy", pick(shopIds)
		elseif k == 5 then
			return "burnTake", pick({ 10, 20, 30, 50, 100, 150 })
		elseif k <= 7 then
			return "pass", ("%s%s:%d"):format(pick({ "", "1:", "2:" }), pick({ "free", "prem" }), int(1, 12))
		elseif k == 8 then
			return "premium"
		elseif k == 9 then
			local other = World.session(pick(players))
			return "premiumGift", if other then other.name else "x"
		end
		return pick({ "stamp", "stamps", "snowman", "rank", "cal", "view" }), int(1, 12)
	end },
	Quest = { 6, function(p, s, h)
		local active = {}
		for id, q in h.quests do
			if typeof(q) == "table" and not q.done then
				table.insert(active, id)
			end
		end
		table.sort(active)
		if #active > 0 and rnd() < 0.6 then
			local id = pick(active)
			local def = nil
			for _, q in QUEST.list do
				if q.id == id then
					def = q
				end
			end
			local q = h.quests[id]
			if def and typeof(q.c) == "table" and rnd() < 0.8 then -- 할 일을 다 한 것으로(몬스터를 잡는 시간은 뺀다)
				for n, g in def.goals or {} do
					if typeof(g) == "table" and g.n and q.c[n] then
						q.c[n] = g.n
					end
				end
			end
			if def and def.endNpc then
				toNpc(p, s, def.endNpc)
			end
			return pick({ "complete", "complete", "complete", "use", "drop" }), id
		end
		local def = pick(QUEST.list)
		if def.giver then
			toNpc(p, s, def.giver)
		end
		return "accept", def.id
	end },
	Bond = { 2, function(p, s)
		local ids = {}
		for id in npcAt do
			table.insert(ids, id)
		end
		table.sort(ids)
		local id = pick(ids)
		toNpc(p, s, id)
		return "meet", id
	end },
	Friend = { 4, function(p)
		local other = World.session(pick(players))
		local key = ("c%d_%d"):format(pick(players).UserId, int(1, 2))
		if rnd() < 0.5 then
			return pick({ "send", "send", "whisper" }), if other then other.name else "마구11"
		end
		return pick({ "accept", "accept", "decline", "remove", "cancel", "view" }), key
	end },
	Chars = { 2, function(_p, s)
		return "leave"
	end },
	Travel = { 5, function(_p, s, h)
		local list = {}
		for _, q in (SCENES.scenes[s.scene] or {}).portals or {} do
			table.insert(list, q)
		end
		if #list == 0 then
			return nil
		end
		local q = pick(list)
		h.x, h.y = q.x, q.y
		return q.to
	end },
	Coach = { 1, function(p, s)
		if not toJob(p, s, "coach") then
			toNpc(p, s, "coachman")
		end
		local to = {}
		for _, at in npcAt.coachman or {} do
			table.insert(to, at[1])
		end
		return pick(if #to > 0 then to else towns)
	end },
	Sail = { 1, function(p, s)
		toNpc(p, s, "captain")
		return "captain"
	end },
	Channel = { 2, function()
		return "go", int(1, 3)
	end },
	Return = { 1, function() end },
	EventTrade = { 1, function()
		return pick({ "halloween", "pepero" }), pick(#words > 0 and words or { "x" })
	end },
	Attend = { 1, function()
		return "claim", int(1, 28)
	end },
	Chick = { 2, function()
		return pick({ "pick", "take", "att" }), int(1, 10) * pick({ 1, 5, 10 })
	end },
	Countdown = { 1, function()
		return "claim"
	end },
	Xmas = { 1, function()
		return "claim"
	end },
	Skill = { 14, function(_p, s, h)
		local room = World.room(s.scene)
		if rnd() < 0.5 then -- 때리면 곧 쓰러지게 · 몬스터 앞에
			local alive = {}
			for _, m in room.mobs or {} do
				if m.hp and m.hp > 1 then
					m.hp = math.max(1, math.floor(m.hp * 0.01))
				end
				if m.state ~= "dead" and m.state ~= "gone" then
					table.insert(alive, m)
				end
			end
			if #alive > 0 then
				local m = pick(alive)
				h.x, h.y = m.x - 14, m.y
			end
		end
		if h.hp < h.maxHp * 0.5 and h.alive then
			h.hp = h.maxHp
		end
		local list = {}
		for id, lv in h.skills do
			if lv > 0 then
				table.insert(list, id)
			end
		end
		table.sort(list)
		return if #list > 0 then pick(list) else "ax_slash", int(1, 3), h.x, h.y, 1
	end },
}
local recipeNames = {}
for name, r in RECIPE do
	for _ = 1, r[1] do
		table.insert(recipeNames, name)
	end
end
table.sort(recipeNames)
local DESTROY = { discard = true, sell = true, dismantleGoods = true }
-- 표시해 둔 재료를 줄이는 일인가(총수를 세는 검사에서 뺀다)
local function loses(s, name: string, args): boolean
	local h = s.hero
	if not h then
		return name == "Chars" and (args[1] == "delete") -- 캐릭터를 지우면 그 가방도 사라진다
	elseif name == "Item" and DESTROY[args[1]] then
		return tracked(h, args[2], args[3])
	elseif name == "Item" and args[1] == "coinMake" then
		return args[2] == "blackhorn" or args[2] == "blackclaw"
	elseif name == "Admin" then
		return args[1] == "box" or args[1] == "reset" or args[1] == "mats"
	end
	return false
end
-- 저장된 계정 · 장부에서 그 물건의 수를 센다
local function census(): { [string]: number }
	local out = {}
	for id in TRACK do
		out[id] = 0
	end
	local function scan(v, depth: number)
		if typeof(v) ~= "table" or depth > 14 then
			return
		end
		if typeof(v[1]) == "string" and TRACK[v[1]] and typeof(v[2]) == "number" then
			out[v[1]] += v[2]
		end
		for _, x in v do
			scan(x, depth + 1)
		end
	end
	for _, p in players do
		local data = storeOf("LuneAccount_v1", false).data["acct_" .. p.UserId]
		local market = data.market
		data = table.clone(data)
		data.market = nil
		scan(data, 0)
		for _, r in market and market.list or {} do
			if typeof(r.it) == "table" and TRACK[r.it.g] then
				if r.hold then
					out[r.it.g] += r.it.n
				else -- 올려 둔 것: 장부에 남은 수(팔린 것은 산 사람이 갖고 있다)
					local doc = storeOf("LuneMarket_v2", false).data["b_" .. r.b]
					local left = r.it.n
					for _, e in doc and doc.list or {} do
						if e.id == r.id then
							left = e.l
						end
					end
					out[r.it.g] += left
				end
			end
		end
	end
	return out
end

-- ---------- 정해진 장면(2026-12-12 S734에 고친 것들 — 다시 생기면 여기서 잡힌다) ----------
local function switch(p, cid: number) -- 그 캐릭터로 들어간다
	local s = World.session(p)
	if s.hero and s.cid == cid then
		return s
	end
	if s.hero then
		run("Chars.leave", handlers.Chars, p, "leave")
		step(6)
	end
	run("Chars.enter", handlers.Chars, p, "enter", cid)
	step(1)
	s = World.session(p)
	here(p)
	expect(s.hero ~= nil and s.cid == cid, "그 캐릭터로 들어갔다 " .. p.Name .. " " .. cid)
	return s
end
local function ask(name: string, p, ...) -- 답이 올 때까지 기다려 받는다
	local got = nil
	onDone = function(r)
		got = r
	end
	run(name, handlers[name], p, ...)
	step(6)
	return if got then got[1] else nil
end
do
	-- ① 구매 보관함 「받기」: 가방이 가득 찼으면 · 받을 것이 없으면 그 까닭을 보여 준다(전에는 서버 오류로 아무 답이 없었다)
	local p = players[3]
	local s = switch(p, 1)
	local bm, use = s.acct.bm, s.hero.use
	local box, kept = bm.box, {}
	bm.box = {}
	local r = ask("Cash", p, "take")
	eq(r and r.why, "받을 것이 없다", "빈 보관함에서 받기")
	for n = 1, #use do
		kept[n] = use[n]
		use[n] = { item = "potion1", n = Items.goods("potion1").stack }
	end
	CashSim.toBox(bm, "scroll_return", 1)
	r = ask("Cash", p, "take")
	eq(r and r.why, "가방에 자리가 없다", "가방이 가득 찼을 때 받기")
	eq(#bm.box, 1, "받지 못한 것은 보관함에 그대로 있다")
	for n = 1, #use do
		use[n] = kept[n]
	end
	use[#use] = false
	r = ask("Cash", p, "take", { i = 1, n = 1 })
	eq(r and r.ok, true, "자리가 나면 받는다")
	bm.box = box

	-- ② 저장소가 느린 사이에 「캐릭터 바꾸기」를 눌러도 친구 수락이 끝까지 된다(전에는 신청만 사라지고 목록에는 없었다)
	local a, b = players[4], players[5]
	local sa, sb = switch(a, 1), switch(b, 1)
	local nameB = sb.name
	r = ask("Friend", a, "send", nameB)
	eq(r and r.ok, true, "친구 신청을 보냈다 " .. tostring(r and r.why))
	step(12)
	slowBy = 1.5
	run("Friend.accept", handlers.Friend, b, "accept", ("c%d_1"):format(a.UserId))
	run("Chars.leave", handlers.Chars, b, "leave") -- 답이 오기 전에 나간다
	step(30)
	slowBy = nil
	sb = switch(b, 1)
	step(12)
	local has = false
	for _, v in sb.hero.friends or {} do
		has = has or v.n == sa.name
	end
	expect(has, "수락하고 곧바로 나갔다 와도 친구 목록에 있다")

	-- ③ 길드 초대는 초대받은 그 캐릭터의 것: 다른 캐릭터로 바꾸면 수락할 수 없다
	expect(toJob(b, sb, "guild"), "길드 주민 앞")
	ask("Guild", b, "check", "정해진길드")
	expect(toJob(b, sb, "guild"), "길드 주민 앞")
	r = ask("Guild", b, "create", "정해진길드")
	expect(sb.hero.guild ~= nil, "길드를 만들었다 " .. tostring(r and (r.why or r.msg)))
	sa = switch(a, 1)
	ask("Guild", b, "invite", a.UserId)
	sa = switch(a, 2)
	r = ask("Guild", a, "accept")
	expect(sa.hero.guild == nil, "다른 캐릭터로는 그 초대를 받을 수 없다")
	sa = switch(a, 1)
	ask("Guild", b, "invite", a.UserId)
	r = ask("Guild", a, "accept")
	eq(sa.hero.guild, sb.hero.guild, "초대받은 캐릭터는 들어간다 " .. tostring(r and (r.why or r.msg)))

	-- ④ 의자(2026-12-18 S799): 마을에서 회전목마를 펴고 · 다른 사람이 같이 앉고 · 앉은 채 캐릭터를 나가면 표에서 빠진다(그 뒤의 마구 넣기는 무작위 — 펴는 판이 없을 수도 있어 여기서 한 번은 꼭)
	go(a, "town", 400, nil)
	step(2)
	r = ask("Cash", a, "chair", { a = "open", id = "chair_carousel", d = 1 })
	expect(r and r.ok, "의자를 폈다 " .. tostring(r and (r.why or r.msg)))
	local rec = ChairOps.book.chairs[sa.hero.id]
	expect(rec ~= nil, "서버의 의자 표에 있다")
	if rec then
		go(b, rec.scene, rec.x + 4, rec.y)
		step(2)
		r = ask("Cash", b, "chair", { a = "join", owner = sa.hero.id, seat = 2 })
		expect(r and r.ok, "같이 앉았다 " .. tostring(r and (r.why or r.msg)))
		checkChairs("④ 같이 앉기")
		local bid = sb.hero.id
		run("Chars.leave", handlers.Chars, b, "leave")
		step(6)
		expect(ChairOps.book.at[bid] == nil and rec.seats[2] == nil, "같이 앉은 사람이 캐릭터를 나가면 자리가 빈다")
		sb = switch(b, 1)
		run("Cash.chair", handlers.Cash, a, "chair", { a = "stand" })
		step(2)
		expect(ChairOps.book.chairs[sa.hero.id] == nil, "일어나면 의자가 접힌다")
	end
end

-- 처음의 총수(다섯 사람 × 캐릭터 둘)
run("모두 저장", World.saveAll, true)
flow(10)
local first = census()
for id, n in TRACK do
	eq(first[id], n * #players * 2, "표시해 둔 재료의 처음 총수 " .. id)
end
lag, fail = 0.4, 0.01 -- 여기부터 저장소가 늦게 답하고 가끔 실패한다

-- ---------- 마구 보낸다 ----------
local counts = {}
local calls, taken = 0, 0
local states = {} -- (길게 돌릴 때만) 요청을 보낸 때의 처지
local deep = {} -- (길게 돌릴 때만) [요청] = { 된 것, 안 된 것, { [까닭] = 수 } }
while calls < CALLS do
	local p = pick(players)
	local s = World.session(p)
	if not s or p.kicked then
		run("나감", World.removePlayer, p)
		flow(3)
		enter(p)
		s = World.session(p)
		if not s then
			step(5)
			calls += 1
			continue
		end
	end
	if not s.hero and rnd() < 0.5 then
		enter(p)
	end
	if s.hero and rnd() < 0.3 then
		place(s)
	end
	if s.hero and s.loading and rnd() < 0.8 then
		here(p)
	end
	if s.hero and rnd() < 0.04 then -- 다른 맵으로(검사의 손 — 문을 걸어 지나는 대신)
		local to = pick(scenes)
		if World.session(p) and not string.find(to, "gboss", 1, true) then
			run("Admin goto", function()
				local id = p.UserId
				p.UserId = ADMIN
				handlers.Admin(p, "goto", to)
				p.UserId = id
			end)
		end
	end
	local name = if rnd() < 0.5 then pick(HEAVY) else pick(names)
	local made = nil
	if s.hero and not s.leaving and rnd() < 0.75 then
		local which = pick(recipeNames)
		local r = nil
		run("자리로 " .. which, function()
			r = table.pack(RECIPE[which][2](p, s, s.hero))
		end)
		if r and r.n > 0 and r[1] ~= nil then
			name, made = which, r
		end
	elseif not s.hero and rnd() < 0.7 then -- 캐릭터 고르기 화면
		name = "Chars"
		local c = pick(if #s.acct.chars > 0 then s.acct.chars else { { id = 1, name = "x" } })
		made = pick({ { "enter", c.id }, { "enter", c.id }, { "enter", c.id }, if rnd() < 0.15 then { "create", "새사람" .. int(1, 999), pick({ "axion", "riven", "reaper", "salamander", "mooni" }), rnd() < 0.5 } else { "enter", c.id }, { "check", "새사람" .. int(1, 999) }, { "move", c.id, pick({ 1, -1 }) }, { "keytype", pick({ "arrow", "wasd" }) } })
		made = table.pack(table.unpack(made))
	end
	if FUZZ_DEEP then
		local k = if not s.hero then (if s.leaving then "나가는 중" else "고르기 화면") elseif s.loading then "불러오는 중" elseif s.shop then "달빛 상점" elseif s.voyage then "배" elseif not s.hero.alive then "쓰러짐" elseif s.hero.inCheck then "확인" elseif s.hero.inCine then "장면" else "맵"
		states[k] = (states[k] or 0) + 1
	end
	local def = PACKETS[name]
	if name == "Admin" and p.UserId ~= ADMIN and rnd() < 0.8 then
		continue
	end
	local args = { n = int(math.max(0, #def.Args - 2), #def.Args) }
	if made then
		args = made
		args.n = math.min(made.n, #def.Args)
	end
	for k = 1, if made then 0 else args.n do
		if k == 1 and ACT[name] and rnd() < 0.93 then
			args[1] = pick(ACT[name])
		elseif name == "Skill" and k == 1 and rnd() < 0.9 and s.hero then
			local list = {}
			for id, lv in s.hero.skills do
				if lv > 0 then
					table.insert(list, id)
				end
			end
			table.sort(list)
			args[1] = if #list > 0 then pick(list) else pick(skills)
		elseif name == "Skill" and k == 2 then
			args[2] = int(1, 4)
		elseif s.hero and ((name == "Skill" and (k == 3 or k == 4)) or (name == "Move" and k <= 2)) then
			local isX = (name == "Skill" and k == 3) or (name == "Move" and k == 1)
			args[k] = (if isX then s.hero.x else s.hero.y) + int(-40, 40)
		elseif (name == "Skill" and k == 5) or (name == "Move" and k == 3) or (name == "Snow" and k == 2) then
			args[k] = pick({ 1, -1 })
		elseif name == "StatAdd" and k == 2 then
			args[k] = pick({ 1, 2, 5, 0, -3, 1.5, 1e9 })
		else
			for _ = 1, if rnd() < 0.95 then 12 else 1 do -- (꼴이 맞는 값이 나올 때까지 — 가끔은 틀린 채로)
				args[k] = value(s)
				if def.Args[k](args[k]) then
					break
				end
			end
		end
	end
	calls += 1
	-- 실제 net.luau의 검사: 꼴이 틀린 것은 서버 코드에 닿지 않는다
	local ok = true
	for k, check in def.Args do
		if not check(args[k]) then
			ok = false
			break
		end
	end
	if ok and loses(s, name, args) then
		continue
	end
	if ok then
		taken += 1
		counts[name] = (counts[name] or 0) + 1
		local shown = {}
		for k = 1, args.n do
			table.insert(shown, if typeof(args[k]) == "table" then "{표}" elseif typeof(args[k]) == "string" and badUtf8(args[k]) then "깨진 글" else string.sub(tostring(args[k]), 1, 24))
		end
		last = ("#%d %s(%s)"):format(calls, name, table.concat(shown, ", "))
		local what = name .. (if typeof(args[1]) == "string" and ACT[name] and table.find(ACT[name], args[1]) then "." .. args[1] else "")
		onDone = if def.Kind ~= "Function" then nil else function(res)
			checkShape(res[1], "net", what .. "의 답")
			learn(res[1], 0)
			if FUZZ_N then
				local r = res[1]
				local good = r ~= nil and r ~= false and not (typeof(r) == "table" and (r.ok == false or r.why ~= nil))
				deep[what] = deep[what] or { 0, 0, {} }
				deep[what][if good then 1 else 2] += 1
				local why = if typeof(r) == "table" then tostring(r.why or r.msg or "") else tostring(r)
				deep[what][3][why] = (deep[what][3][why] or 0) + 1
			end
		end
		run(what, handlers[name], p, table.unpack(args, 1, args.n))
		local now = World.session(p)
		if now then
			checkHero(now, what)
		end
		checkChairs(what)
	end
	if rnd() < 0.25 then
		step(pick({ 0.1, 0.1, 0.2, 0.5 }))
	elseif rnd() < 0.01 then
		step(8)
	end
	if calls % 250 == 0 then
		last = "#" .. calls .. " 저장"
		run("모두 저장", World.saveAll, true)
		flow(2)
		for _, q in players do
			local qs = World.session(q)
			if qs then
				checkHero(qs, "시간이 흐른")
			end
		end
	elseif rnd() < 0.004 then
		last = "#" .. calls .. " 나갔다 들어옴"
		run("나감", World.removePlayer, p)
		flow(3)
		enter(p)
	end
end
-- 조용해질 때까지 기다린 뒤(실패 없이) 다시 들어와 저장하고 총수를 센다
lag, fail = 0, 0
last = "끝 — 총수 세기"
step(30)
for _, p in players do
	run("나감", World.removePlayer, p)
	flow(20)
	enter(p)
end
step(5)
run("모두 저장", World.saveAll, true)
flow(10)
local final = census()
for id in TRACK do
	if final[id] ~= first[id] then
		report("물건", ("%s의 총수가 %d → %d"):format(id, first[id], final[id]))
	end
end
if open ~= 0 then
	report("상태", "끝나지 않은 요청 " .. open .. "개")
end
run("서버 닫기", World.stop)
flow(30)
clock.base, Winter0.clock, Reveal0.clock = oldBase, oldWinterClock, oldRevealClock

local oft = {}
for _, w in warnings do
	if string.find(w, "오류", 1, true) or string.find(w, "attempt", 1, true) then
		local short = string.sub(w, 1, 220)
		oft[short] = (oft[short] or 0) + 1
	end
end
for w, n in oft do
	report("알림", w .. " x" .. n)
end
if FUZZ_N then
	print(("마구 넣기: 보낸 것 %d · 서버가 받은 것 %d · 모은 이름표 %d · 수 %d · 씨앗 %d"):format(calls, taken, #words, #nums, SEED))
	local list = {}
	for _, n in names do
		table.insert(list, n .. " " .. (counts[n] or 0))
	end
	print(table.concat(list, " · "))
	if FUZZ_DEEP then
		local rows = {}
		for what, d in deep do
			local whys = {}
			for w, n in d[3] do
				table.insert(whys, { w, n })
			end
			table.sort(whys, function(a, b)
				return a[2] > b[2]
			end)
			local text = {}
			for n = 1, math.min(5, #whys) do
				table.insert(text, whys[n][2] .. " " .. string.sub(whys[n][1], 1, 60))
			end
			table.insert(rows, ("%s  됨 %d · 안 됨 %d  | %s"):format(what, d[1], d[2], table.concat(text, " / ")))
		end
		table.sort(rows)
		print(table.concat(rows, "\n"))
		for k, n in states do
			print("처지 " .. k .. " " .. n)
		end
	end
end
expect(taken > CALLS * 0.5, "서버가 받은 요청이 절반을 넘는다(" .. taken .. ")")
print(("의자: 펴져 있던 요청 %d · 같이 앉아 있던 요청 %d"):format(chairSeen.open, chairSeen.join))
expect(chairSeen.open > 0, "퍼즈가 의자를 편 적이 있다(" .. chairSeen.open .. ")")
expect(chairSeen.join > 0, "퍼즈에서 누가 남의 의자에 같이 앉은 적이 있다(" .. chairSeen.join .. ")")
for _, key in order do
	expect(false, key .. "  ← " .. problems[key])
end
