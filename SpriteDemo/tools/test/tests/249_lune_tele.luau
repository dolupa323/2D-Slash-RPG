-- 「달의 계승자」 — 순간이동의 돌(2026-12-07 S674 — 사용자 "텔레포트 구현하고 판매하고"): 월드맵에서 들렀던 맵으로 바로(sim/tele.luau · 서버 world.luau의 Tele · 월드맵 단추는 시험 28).
--  보는 것: ① 갈 수 있는 곳 · 떠날 수 있는 곳의 갈래 ② 날수를 더하고 · 쌓는 끝(365일) · 저장에 남는다 ③ 상점의 7일 · 30일 → 보관함 → 가방에서 쓴다
--   ④ 서버: 돌이 없으면 · 들른 적 없으면 · 다시 가기까지 · 쓰러져 있으면 못 간다 · 가면 그 맵의 시작 자리 · 영구 패스면 돌 없이
local Tele = req("ReplicatedStorage/shared/lune/sim/tele")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local BM = req("ReplicatedStorage/shared/lune/data/bm.generated")
local W = Tele.WORDS
local DAY = Tele.DAY

-- ① 갈래
expect(Tele.place("town"), "마을로 간다")
expect(Tele.place("hunt"), "사냥터로 간다")
expect(Tele.place("r1bv"), "쉼터로 간다")
expect(not Tele.place("r1c1"), "오르는 맵(망루)으로는 못 간다")
expect(not Tele.place("r1c4"), "보스 방으로는 못 간다")
expect(not Tele.place("in_cellar"), "이야기 방(지하실)으로는 못 간다")
expect(not Tele.place("dream"), "꿈(튜토리얼)으로는 못 간다")
expect(not Tele.place("jail"), "감옥으로는 못 간다")
expect(not Tele.place("no_such_map"), "없는 맵")
expect(not Tele.place("hunt#3"), "다른 맵의 방 이름으로는 못 간다")
local n = 0
for key, sc in SCENES.scenes do
	if Tele.place(key) then
		n += 1
		expect(sc.spawn ~= nil and not sc.inst and not sc.indoor and not sc.story, "갈 수 있는 곳은 시작 자리가 있는 바깥 맵이다 " .. key)
	end
end
expect(n >= 100, ("순간이동으로 갈 수 있는 맵 %d곳(100곳 넘게)"):format(n))
expect(Tele.from("town") and Tele.from("hunt") and Tele.from("r1c1"), "마을 · 사냥터 · 오르는 맵에서는 떠난다")
expect(not Tele.from("dream"), "꿈(튜토리얼)에서는 못 쓴다")
expect(not Tele.from("jail"), "감옥에서는 못 쓴다")
expect(not Tele.from("in_cellar"), "이야기 방에서는 못 쓴다")
expect(not Tele.from("r1c4"), "보스 방에서는 못 쓴다")
expect(not Tele.from("hunt#3"), "파티마다 드는 방에서는 못 쓴다")
eq(Tele.nodeScene("r1", "town"), "town", "월드맵 장소 → 그 맵")
eq(Tele.nodeScene("r1", "r1c"), nil, "오르는 맵의 장소 → 없음")
local seen = { town = true }
eq(select(2, Tele.to(seen, "hunt", "r1bv")), W.unseen, "들른 적 없는 맵")
eq(select(2, Tele.to(seen, "town", "town")), W.same, "이미 그 맵")
expect(Tele.to(seen, "hunt", "town"), "들른 맵으로는 간다")

-- ② 날수
local NOW = 1_800_000_000
local c = Cash.new()
eq(c.tele, 0, "새 계정은 돌이 없다")
expect(not Tele.has(c, {}, NOW), "돌이 없으면 못 쓴다")
expect(Tele.add(c, 7, NOW), "7일을 더한다")
eq(Tele.left(c, NOW), 7 * DAY, "7일 남음")
expect(Tele.has(c, {}, NOW + 7 * DAY - 1) and not Tele.has(c, {}, NOW + 7 * DAY), "7일이 지나면 끝")
Tele.add(c, 30, NOW + DAY)
eq(Tele.daysLeft(c, NOW + DAY), 36, "남은 6일 뒤에 30일을 더한다")
Tele.add(c, 30, NOW + 100 * DAY)
eq(Tele.left(c, NOW + 100 * DAY), 30 * DAY, "끝난 뒤에 쓰면 그날부터 30일")
local cap = Tele.RULES.cap
local c2 = Cash.new()
for _ = 1, 12 do
	Tele.add(c2, 30, NOW)
end
local ok, why = Tele.add(c2, 7, NOW)
expect(not ok and why == W.full:gsub("{n}", tostring(cap)), ("%d일을 넘게는 쌓지 못한다"):format(cap))
eq(Tele.daysLeft(c2, NOW), 360, "못 쌓으면 그대로")
expect(Tele.has(Cash.new(), { passOwn = { tele = true } }, NOW), "영구 패스면 돌 없이 쓴다")
eq(Cash.unpack(Cash.pack(c)).tele, c.tele, "끝나는 때가 저장에 남는다")
eq(Cash.unpack({ tele = "x" }).tele, 0, "이상한 저장은 버린다")

-- ③ 상점 → 보관함 → 가방에서 쓴다
local p7, p30, pp = Cash.product("tele7"), Cash.product("tele30"), Cash.product("tele")
expect(p7 and p30 and pp, "상품 셋(7일 · 30일 · 영구)")
-- (2026-12-08 사용자 "순간이동의돌은 일단 게임에 들어가면안된다 달빛상점에서 살수없게 일단 막아야해" — 설계 rules.tele.live = false)
eq(Tele.live(), false, "순간이동은 꺼져 있다(12-08)")
expect(not Cash.ready(p7) and not Cash.ready(p30) and not Cash.ready(pp), "꺼져 있으면 7일 · 30일 · 영구 모두 살 수 없다")
for _, row in BM.shop.rows do
	for _, id in row do
		expect(id ~= "tele7" and id ~= "tele30" and id ~= "tele", "꺼져 있으면 달빛 상점의 어느 탭에도 없다 " .. id)
	end
end
eq(pp.kind, "pass", "영구는 게임 패스")
expect(pp.effect and pp.effect.tele == true, "영구 패스의 효과 = 순간이동")
eq(#Cash.check(), 0, "상품 표가 아이템 표와 맞는다")
for _, d in { 7, 30 } do
	local g = Items.goods("bm_tele" .. d)
	expect(g and g.kind == "bmTele" and g.amount == d and g.paid, ("가방의 순간이동의 돌(%d일)"):format(d))
end
local acct = { bm = Cash.new(), chars = {} }
local okBuy = Cash.grant(acct, "tele7", "rcpt-tele-1", NOW, 6, 1)
expect(okBuy, "7일을 샀다")
local inBox = 0
for _, e in acct.bm.box do
	if e.id == "bm_tele7" then
		inBox += e.n
	end
end
eq(inBox, 1, "보관함에 순간이동의 돌(7일) 하나")
local offUse, offMsg = Cash.use({}, acct, Items.goods("bm_tele7"))
expect(not offUse and offMsg == W.busy and acct.bm.tele == 0, "꺼져 있으면 가방의 돌이 쓰이지 않는다(날이 붙지 않는다) — " .. tostring(offMsg))
Tele.RULES.live = true -- (아래는 켰을 때 — 다시 켜는 날을 위해 그대로 본다)
local okUse, msg = Cash.use({}, acct, Items.goods("bm_tele7"))
expect(okUse and string.find(msg, "7일 남음", 1, true) ~= nil, "쓰면 7일 — " .. tostring(msg))
expect(acct.bm.tele > 0 and Tele.left(acct.bm, acct.bm.tele - 7 * DAY) == 7 * DAY, "쓰면 계정에 7일(모듈의 시계 — 시험 틀은 모듈마다 시계를 고정한다)")

-- ④ 서버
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
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local p = { UserId = 9802, Name = "돌손님", DisplayName = "돌손님", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local made = handlers.Chars(p, "create", "돌손님", "riven")
handlers.Chars(p, "enter", made.id)
local s = World.session(p)
local h = s.hero
expect(handlers.Tele ~= nil, "서버가 순간이동을 받는다")
Tele.RULES.live = false
local off = handlers.Tele(p, "hunt")
expect(off and off.ok == false and off.msg == W.busy, "꺼져 있으면(12-08) 서버가 받지 않는다")
Tele.RULES.live = true
local function at(key)
	World.jump(p, key)
	s.loading = nil
end
at("hunt")
at("town")
local got = handlers.Tele(p, "hunt")
expect(got and not got.ok and got.msg == W.none, "돌이 없으면 못 간다 — " .. tostring(got and got.msg))
s.acct.bm.tele = os.time() + 7 * DAY
got = handlers.Tele(p, "r1bv")
expect(got and not got.ok and got.msg == W.unseen and SCENES.base(s.scene) == "town", "들른 적 없는 맵(고갯마루 주막)으로는 못 간다")
got = handlers.Tele(p, "hunt")
expect(got and got.ok, "들렀던 사냥터로 간다 — " .. tostring(got and got.msg))
eq(SCENES.base(s.scene), "hunt", "사냥터에 닿았다")
local sx, sy = Tele.spot("hunt")
expect(math.abs(h.x - sx) <= 16 and math.abs(h.y - sy) <= 32, "그 맵의 시작 자리에 내린다")
s.loading = nil
got = handlers.Tele(p, "town")
expect(got and not got.ok and got.msg == W.wait, "바로 다시는 못 간다(다시 가기까지 " .. Tele.RULES.gap .. "초)")
s.teleAt = -100
h.alive = false
got = handlers.Tele(p, "town")
expect(got and not got.ok and got.msg == W.busy and SCENES.base(s.scene) == "hunt", "쓰러져 있으면 못 간다")
h.alive = true
got = handlers.Tele(p, "r1c4")
expect(got and not got.ok and got.msg == W.there, "보스 방으로는 못 간다")
eq(handlers.Tele(p, 12), nil, "이상한 값은 버린다")
s.acct.bm.tele = 0
h.passOwn = { tele = true }
got = handlers.Tele(p, "town")
expect(got and got.ok and SCENES.base(s.scene) == "town", "영구 패스면 돌 없이 간다")
h.passOwn = nil
