-- 검은 발톱의 보상을 바뀐 보상으로(2026-12-11 S724 — shared sim/bcFix.luau · account.luau Account.unpack · server world.luau)
--  사용자: "발톱은 바뀐보상으로 지급을해야지" — 라이브(버전 3400까지)의 서리 주화는 화심 장비(150제)와 바꿨다 · S715부터 흑빙 장비(170제).
--  보는 것: ① 한 번 깰 때의 조각 = 보스 자료(노말 1 · 하드 2) ② 첫 주의 격파는 12-10 0시의 저장본에서(읽지 못하면 하드로 친다)
--   ③ 돌려줄 서리 주화 = 받은 조각 - 남은 조각 - 남은 서리 주화(모든 캐릭터 · 창고) · 위 끝 = 가진 화심 장비의 주화 값(무기 5 · 방어구 2)
--   ④ 계정마다 한 번(표시) · 들어올 때가 아닌 읽기(hist 없음)는 아무것도 하지 않는다 · 깬 캐릭터가 없는 계정도 「셌다」를 적는다
--   ⑤ 그때 하는 캐릭터의 가방에 넣는다 — 자리가 없으면 넣지 않고 남겨 둔다 · 저장하고 다시 읽어도 남은 수가 그대로
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local BcFix = req("ReplicatedStorage/shared/lune/sim/bcFix")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")

local W1, W2 = BcFix.WEEK1, BcFix.WEEK1 + 1

-- 캐릭터 하나: rec = { w, m } · shard · coin = 가방의 수 · gear = 가방의 화심 장비 이름표들 · wear = 낀 화심 장비 이름표
local function hero(class, o)
	local h = Hero.new(1, class)
	h.level = 175
	if o.rec then
		h.rift.week = h.rift.week or {}
		h.rift.week.blackclaw = { w = o.rec[1], m = o.rec[2] }
	end
	if (o.shard or 0) > 0 then
		assert(Bag.give(h, BcFix.SHARD, o.shard))
	end
	if (o.coin or 0) > 0 then
		assert(Bag.give(h, BcFix.COIN, o.coin))
	end
	for _, u in o.gear or {} do
		assert(Bag.add(h, Items.makeUnique(u)))
	end
	if o.wear then
		local at = assert(Bag.add(h, Items.makeUnique(o.wear)))
		local ok, why = Bag.equip(h, h.gear[at].id)
		assert(ok, "끼지 못했다: " .. tostring(why))
	end
	return h
end
local function account(list)
	local acct = Account.new()
	acct.bm.slots = 6
	for i, c in list do
		Account.add(acct, "bcx" .. i, c.class or "axion", Hero.pack(hero(c.class or "axion", c)), 0)
	end
	local data = Account.pack(acct)
	data.evGift = {}
	return data
end

runTest("한 번 깰 때의 조각 = 보스 자료", function()
	eq(BcFix.shardsOf("normal"), 1, "노말 1")
	eq(BcFix.shardsOf("hard"), 2, "하드 2")
	eq(BcFix.shardsOf("easy"), 0, "없는 난이도 0")
	eq(Weekly.weekOf(1796828400 - 1), W1, "12-09 23:59:59 = 첫 주")
	eq(Weekly.weekOf(BcFix.READ_AT), W2, "12-10 0시 = 둘째 주(읽는 때)")
	eq(Weekly.weekOf(1796302980), W1, "12-03 22:03(공개) = 첫 주")
	local u = Items.unique("fireheart_hat_axion")
	eq(u.cost, 2, "화심 방어구 = 주화 2")
	eq(Items.unique("fireheart_weapon_axion").cost, 5, "화심 무기 = 주화 5")
	eq(Items.goods(BcFix.COIN).name, "서리 주화", "서리 주화")
	eq(BcFix.FULL, "가방이 가득 차 「{item}」 {n}개를 받지 못했다", "가방이 가득할 때의 글(번역된 것)")
end)

runTest("셀 것이 있는가 · 첫 주의 저장본", function()
	local data = account({ { rec = { W2, "normal" } } })
	expect(BcFix.needed(data), "깬 캐릭터가 있고 아직 세지 않았다 → 읽는다")
	data.evGift[BcFix.ID] = 2026
	expect(not BcFix.needed(data), "이미 셌다 → 읽지 않는다")
	expect(not BcFix.needed(account({ {} })), "깬 캐릭터가 없다 → 읽지 않는다")
	expect(not BcFix.needed(nil), "저장 없음")
	-- 저장본: 첫 주에 깬 캐릭터만
	local old = account({ { rec = { W1, "hard" } }, { rec = { W1 - 30, "normal" } }, {} })
	local h = BcFix.hist(function(at)
		eq(at, BcFix.READ_AT, "12-10 0시의 저장본을 읽는다")
		return true, old
	end)
	eq(h.w1[1], "hard", "첫 캐릭터 = 첫 주 하드")
	eq(h.w1[2], nil, "다른 주의 기록은 세지 않는다")
	eq(h.w1[3], nil, "깨지 않은 캐릭터")
	local none = BcFix.hist(function()
		return true, nil
	end)
	expect(none.w1 ~= nil and next(none.w1) == nil and not none.fallback, "그때 계정이 없었다 = 첫 주에 깬 것 없음")
	local bad = BcFix.hist(function()
		return false, nil
	end)
	expect(bad.fallback == true, "읽지 못했다 → fallback")
end)

runTest("돌려줄 서리 주화 = 받은 조각 - 남은 조각 - 남은 주화 (위 끝 = 화심 장비의 값)", function()
	-- 첫 주 하드(2) + 둘째 주 노말(1) = 3 · 남은 주화 1 · 화심 투구 하나(2) → 쓴 주화 2 → 2
	local d1 = account({ { rec = { W2, "normal" }, coin = 1, gear = { "fireheart_hat_axion" } } })
	local r1 = BcFix.count(d1, { w1 = { [1] = "hard" } })
	eq(r1.got, 3, "받은 조각 3")
	eq(r1.coin, 1, "남은 주화 1")
	eq(r1.gear, 2, "화심 장비의 값 2")
	eq(r1.give, 2, "돌려줄 서리 주화 2")
	-- 쓰지 않았다: 첫 주 하드만 · 남은 주화 2 → 0
	eq(BcFix.count(account({ { rec = { W1, "hard" }, coin = 2, gear = { "fireheart_hat_axion" } } }), { w1 = {} }).give, 0, "쓰지 않았으면 0")
	-- 조각을 아직 주화로 바꾸지 않았다 → 0
	eq(BcFix.count(account({ { rec = { W2, "hard" }, shard = 2, gear = { "fireheart_hat_axion" } } }), { w1 = {} }).give, 0, "조각이 남았으면 0")
	-- 화심 장비가 없다(조각을 상점에 팔았다) → 0
	eq(BcFix.count(account({ { rec = { W2, "hard" } } }), { w1 = {} }).give, 0, "화심 장비가 없으면 0")
	-- 위 끝: 받은 조각 4 · 남은 것 0 · 화심 투구 하나(2) → 2
	eq(BcFix.count(account({ { rec = { W2, "hard" }, gear = { "fireheart_hat_axion" } } }), { w1 = { [1] = "hard" } }).give, 2, "화심 장비의 값을 넘지 않는다")
	-- 둘째 주의 기록인데 저장본을 읽지 못했다 → 첫 주를 하드로 친다
	local fb = BcFix.count(account({ { rec = { W2, "normal" }, gear = { "fireheart_suit_axion", "fireheart_hat_axion" } } }), { fallback = true })
	eq(fb.got, 3, "읽지 못하면 첫 주 하드 + 둘째 주 노말 = 3")
	eq(fb.give, 3, "3")
	expect(fb.fb == true, "fallback을 적는다")
	-- 첫 주의 기록이면 저장본은 보지 않는다(같은 격파를 두 번 세지 않는다)
	eq(BcFix.count(account({ { rec = { W1, "hard" }, gear = { "fireheart_hat_axion" } } }), { w1 = { [1] = "hard" } }).got, 2, "첫 주 기록 = 한 번만")
end)

runTest("계정 전체를 센다 — 다른 캐릭터 · 낀 것 · 창고", function()
	-- 리븐이 깼고 조각을 창고로 · 액시온이 주화를 만들어 화심 장비를 샀다(낀 것 하나 · 창고에 하나)
	local data = account({
		{ class = "riven", rec = { W2, "hard" } },
		{ class = "axion", wear = "fireheart_shoes_axion" },
		{ class = "mooni", rec = { W2, "normal" }, coin = 1 },
	})
	data.store = { gear = { Items.packRow(Items.makeUnique("fireheart_glove_axion")) }, use = {}, etc = { { BcFix.SHARD, 1 }, { BcFix.COIN, 1 } } }
	local r = BcFix.count(data, { w1 = { [1] = "hard", [3] = "normal" } })
	eq(r.got, 2 + 2 + 1 + 1, "받은 조각 6(리븐 하드 둘 · 무니 노말 둘)")
	eq(r.shard, 1, "창고의 조각 1")
	eq(r.coin, 2, "무니의 가방 1 + 창고 1")
	eq(r.gear, 4, "낀 화심 장화 2 + 창고의 화심 건틀릿 2")
	eq(r.give, 3, "6 - 1 - 2 = 3")
	eq(#r.c, 2, "깬 캐릭터 둘을 적는다")
end)

runTest("계정마다 한 번 — 들어올 때만 · 깨지 않은 계정도 「셌다」", function()
	local data = account({ { rec = { W2, "normal" }, gear = { "fireheart_hat_axion", "fireheart_suit_axion" } } })
	-- 들어올 때가 아닌 읽기(선물 · 관리 창): 아무것도 하지 않는다
	local plain = Account.unpack(data)
	eq(plain.evGift[BcFix.ID], nil, "hist 없음 → 표시도 없다")
	eq(BcFix.left(plain), 0, "돌려줄 것 없음")
	expect(plain.bcFixRow == nil, "센 것 없음")
	-- 들어올 때
	local acct = Account.unpack(data, nil, { w1 = { [1] = "hard" } })
	eq(acct.evGift[BcFix.ID], 2026, "셌다")
	eq(BcFix.left(acct), 3, "돌려줄 서리 주화 3")
	eq(acct.bcFixRow.give, 3, "세계 기록에 적을 것")
	-- 저장하고 다시 들어와도 다시 세지 않는다 · 남은 수는 그대로
	local again = Account.unpack(Account.pack(acct), nil, { w1 = { [1] = "hard" } })
	eq(BcFix.left(again), 3, "저장해도 남은 수 그대로")
	expect(again.bcFixRow == nil, "다시 세지 않는다")
	-- 깬 캐릭터가 없는 계정: 「셌다」만(서버가 { w1 = {} }를 넘긴다) → 뒤에 새 보상으로 깬 것을 다시 세지 않는다
	local fresh = Account.unpack(account({ { gear = { "fireheart_hat_axion" } } }), nil, { w1 = {} })
	eq(fresh.evGift[BcFix.ID], 2026, "깬 캐릭터가 없어도 셌다")
	eq(BcFix.left(fresh), 0, "돌려줄 것 없음")
	local later = Account.pack(fresh)
	later.chars[1].hero.rift.week = { blackclaw = { w = W2 + 1, m = "hard" } } -- 새 버전에서 깼다
	expect(not BcFix.needed(later), "새 버전에서 깬 것은 세지 않는다")
	-- 업데이트 뒤에 새로 만든 계정: 처음부터 「셌다」(새 버전에서 깬 것만 있다 — 다음 접속 때 세지 않는다)
	local brand = Account.pack(Account.new())
	eq(brand.evGift[BcFix.ID], 2026, "새 계정은 처음부터 셌다")
	expect(not BcFix.needed(brand), "새 계정은 읽지 않는다")
	-- 경험치 보정 등 다른 표시는 그대로
	eq(acct.evGift[Account.XPFIX_ID], nil, "(시험의 저장에는 경험치 표시가 없다 — 건드리지 않는다)")
end)

runTest("그때 하는 캐릭터의 가방에 넣는다 · 자리가 없으면 남겨 둔다", function()
	local acct = Account.unpack(account({ { rec = { W2, "normal" }, gear = { "fireheart_hat_axion" } } }), nil, { w1 = { [1] = "hard" } })
	local n0 = BcFix.left(acct)
	eq(n0, 2, "돌려줄 것 2(받은 조각 3 · 위 끝 2)")
	-- 가방(기타 탭)이 가득
	local h = Hero.new(1, "axion")
	for i = 1, Bag.size(h) do
		h.etc[i] = { item = BcFix.SHARD, n = Items.goods(BcFix.SHARD).stack }
	end
	local n, short = BcFix.give(acct, h)
	eq(n, 0, "넣지 못했다")
	expect(short, "자리가 없었다")
	eq(BcFix.left(acct), n0, "남겨 둔다")
	-- 한 칸 비우면 들어간다
	h.etc[1] = false
	n, short = BcFix.give(acct, h)
	eq(n, n0, "넣었다")
	expect(not short, "자리가 있었다")
	eq(Bag.count(h, BcFix.COIN), n0, "가방의 서리 주화")
	eq(BcFix.left(acct), 0, "더 줄 것 없음")
	eq(acct.evGift[BcFix.LEFT], nil, "남은 수의 표시를 지웠다")
	n = BcFix.give(acct, h)
	eq(n, 0, "두 번 주지 않는다")
	expect(acct.evGift[BcFix.ID] == 2026, "셌다는 표시는 남는다")
end)

-- 서버(world.luau): 들어오면 12-10 저장본을 한 번 읽고 · 10초 안에 그 캐릭터의 가방에 서리 주화 · 「운영자의 선물 — 서리 주화 +n」 · 세계 기록 bcfix_1211
runTest("서버: 들어오면 가방에 서리 주화 · 알림 · 세계 기록 — 다시 들어와도 한 번", function()
	local sent, handlers = {}, {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function(name, player, ...)
			table.insert(sent, { name = name, player = player, args = { ... } })
		end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	local old = account({ { rec = { W1, "hard" } } })
	local disk, reads, logs = {}, {}, {}
	local store = {
		loadAccount = function(uid) return disk[uid] end,
		saveAccount = function(uid, data)
			disk[uid] = data
			return true
		end,
		accountAt = function(_, at)
			table.insert(reads, at)
			return true, old
		end,
		logAdd = function(name, put)
			logs[name] = put(logs[name])
			return true
		end,
		isOffline = function() return false end,
		loadOld = function() return nil end,
		nameOwner = function() return nil end,
		claimName = function() return true end,
		freeName = function() end,
		rankSet = function() end,
		rankRaise = function() end,
		rankRemove = function() end,
		rankTop = function() return {} end,
		rankInfoSet = function() end,
		rankInfoGet = function() return nil end,
		rankInfoRemove = function() end,
	}
	MOCK("ServerScriptService/server/lune/modules/store", store) -- (잠금 · 순위판 같은 것은 없다 — 시험 13과 같이)
	local World = req("ServerScriptService/server/lune/modules/world")
	World.start()
	local data = account({ { rec = { W2, "normal" }, gear = { "fireheart_hat_axion", "fireheart_suit_axion" } } })
	data.evGift = { [Account.XPFIX_ID] = 2026 } -- (경험치 보정은 이미 한 계정)
	disk[9101] = data
	local p = setmetatable({ UserId = 9101, Name = "bcx", DisplayName = "bcx", SetAttribute = function() end }, { __index = function() return nil end })
	local function enter()
		local r = handlers.Ready(p)
		expect(r and r.select ~= nil, "고르기 화면")
		handlers.Chars(p, "enter", r.select.last or r.select.chars[1].id)
		for _ = 1, 12 * 20 do
			World.tick(1 / 20)
		end
	end
	enter()
	eq(#reads, 1, "12-10 저장본을 한 번 읽었다")
	eq(reads[1], BcFix.READ_AT, "읽은 때 = 12-10 0시")
	local s = World.session(p)
	eq(Bag.count(s.hero, BcFix.COIN), 3, "가방의 서리 주화 3(첫 주 하드 2 + 둘째 주 노말 1 · 남은 것 0 · 화심 장비 값 4)")
	local words = {}
	for _, e in sent do
		if e.name == "Megaphone" and e.player == p then
			table.insert(words, e.args[1])
		end
	end
	eq(words[#words], "운영자의 선물 — 서리 주화 +3", "알림")
	local rows = logs["bcfix_1211"]
	expect(rows and #rows == 1 and rows[1].give == 3 and rows[1].u == 9101 and #rows[1].c == 1, "세계 기록 bcfix_1211")
	-- 나갔다 다시 들어와도 다시 세지 않는다
	World.saveAll()
	expect(disk[9101].evGift[BcFix.ID] == 2026, "저장에 「셌다」")
	expect(disk[9101].evGift[BcFix.LEFT] == nil, "남은 것 없음")
	sent = {}
	World.removePlayer(p)
	enter()
	eq(#reads, 1, "다시 읽지 않는다")
	eq(Bag.count(World.session(p).hero, BcFix.COIN), 3, "더 주지 않는다")
	eq(#logs["bcfix_1211"], 1, "세계 기록도 한 줄")
end)

finish()
