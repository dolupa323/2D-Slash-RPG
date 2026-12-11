-- 「달의 계승자」 — 화면과 서버가 어긋나던 곳들을 서버 그대로 돌려 본다(2026-12-11 S722 — 사용자 "더확인해봐 화면과 서버가 일치하는지 화면에 보이는오류도 확인해야해").
--  ① 이름 바꾸기 주문서(유료): 이름을 저장소에 묻는 사이 소비 탭이 차면 돌려줄 자리가 없다 → 계정의 구매 보관함으로(전에는 돌려준 결과를 보지 않아 사라졌다)
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")

local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, book = {}, {}
local duringAsk = nil -- 이름을 묻는 동안 일어나는 일(줍기 · 보상으로 소비 탭이 찬다)
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data)
		disk[id] = data
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key)
		if duringAsk then
			duringAsk()
		end
		return book[key]
	end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end,
	rankRemove = function() end,
	rankTop = function() return {} end,
	rankInfoSet = function() end,
	rankInfoGet = function() return nil end,
	rankInfoRemove = function() end,
	isOffline = function() return false end,
	bmGiftAdd = function() return true end,
	bmGiftList = function() return true, {} end,
	bmGiftRemove = function() return true end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()

local p = { UserId = 7220001, Name = "ScreenServer", attrs = {} }
p.SetAttribute = function(self, key, value) self.attrs[key] = value end
handlers.Ready(p)
local made = handlers.Chars(p, "create", "화면서버", "axion")
handlers.Chars(p, "enter", made.id)
local s = World.session(p)
local h = s.hero
local function boxN(id)
	local n = 0
	for _, e in s.acct.bm.box do
		if e.id == id then
			n += e.n
		end
	end
	return n
end
local function fillUse()
	local stack = Items.goods("potion1").stack
	for i = 1, Bag.size(h) do
		if not h.use[i] then
			h.use[i] = { item = "potion1", n = stack }
		end
	end
end

-- ① 이름이 이미 쓰이는 중 + 묻는 사이 소비 탭이 가득 찼다 → 주문서는 보관함으로
book["남의이름"] = 99999 -- (다른 사람의 이름)
Bag.give(h, "bm_rename", 1)
fillUse()
eq(Bag.count(h, "bm_rename"), 1, "주문서 한 장(소비 탭은 가득)")
duringAsk = fillUse
local box0 = boxN("bm_rename")
local res = handlers.Cash(p, "rename", "남의이름")
duringAsk = nil
expect(res and res.ok == false, "남의 이름은 못 바꾼다")
eq(Bag.count(h, "bm_rename"), 0, "가방에는 돌아갈 자리가 없었다")
eq(boxN("bm_rename"), box0 + 1, "주문서가 구매 보관함으로 돌아왔다(사라지지 않는다)")
expect(s.dirty == true, "돌려준 것을 저장한다")

-- ② 자리가 있으면 전처럼 가방으로
for i = 1, Bag.size(h) do
	if h.use[i] and h.use[i].item == "potion1" then
		h.use[i] = nil
		break
	end
end
Bag.give(h, "bm_rename", 1)
local box1 = boxN("bm_rename")
local res2 = handlers.Cash(p, "rename", "남의이름")
expect(res2 and res2.ok == false, "또 못 바꾼다")
eq(Bag.count(h, "bm_rename"), 1, "자리가 있으면 주문서는 가방으로 돌아온다")
eq(boxN("bm_rename"), box1, "보관함은 그대로")

-- ③ 1차 기술의 다시 쓰기(리퍼 「저승문」 60초 — 서버는 이 접속의 s.cds에 적는다): 캐릭터 고르기를 오가도 남은 시간이 화면(내 상태)에 간다
--  (전에는 보내지 않아, 다시 들어오면 화면은 「쓸 수 있음」인데 서버는 남은 동안 말없이 버렸다)
s.cds = { rp_gate = World.now + 30 }
handlers.Chars(p, "leave")
local back = handlers.Chars(p, "enter", made.id)
local left = back and back.self and back.self.buffs and back.self.buffs.cds and back.self.buffs.cds.rp_gate
expect(left ~= nil and left > 29 and left <= 30, "다시 들어온 캐릭터의 내 상태에 저승문의 남은 시간(약 30초)")
s.cds = { rp_gate = World.now - 1 }
handlers.Chars(p, "leave")
local back2 = handlers.Chars(p, "enter", made.id)
expect(back2 and back2.self and back2.self.buffs.cds.rp_gate == nil, "다 돈 것은 보내지 않는다")

-- ④ 되살리기의 재료가 잠겨 있으면 거절(2026-12-11 S722 — 재료는 사라진다: 잠금은 분해 · 팔기처럼 막는다. 전에는 잠근 장비도 재료로 사라졌다)
do
	local hr = s.hero
	local broken = Items.make("hat", 10, 3)
	broken.broken = true
	local spare = Items.make("hat", 10, 3)
	Bag.add(hr, broken)
	Bag.add(hr, spare)
	local at
	for i, g in hr.gear do
		if g == spare then
			at = i
		end
	end
	Bag.lock(hr, "gear", at, true)
	local ok, why = Bag.restore(hr, broken.id, spare.id)
	expect(ok == nil and why == Bag.LOCKED and broken.broken == true and hr.gear[at] == spare, "잠근 재료로는 되살리지 않는다 — 「" .. Bag.LOCKED .. "」 · 재료는 그대로")
	Bag.lock(hr, "gear", at, false)
	expect(Bag.restore(hr, broken.id, spare.id) == true and broken.broken == false and not hr.gear[at], "풀면 되살린다(재료는 사라진다)")
end
