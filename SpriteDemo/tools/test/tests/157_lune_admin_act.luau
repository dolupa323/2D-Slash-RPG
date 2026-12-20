-- 「달의 계승자」 — 관리자의 즉시 조치 · 모든 서버의 접속자(2026-11-12 사용자: "매크로 점수 내가 같은서버인유저밖에 못봐 모든유저를 확인하고 즉시 경고메시지보내고 이렇게 할수있어야해
--  경험치 쿠폰도 지급할수있어야하고 제재도 즉시할수있어야하고 깜빵에 바로 넣을수도있어야하고 날파리를 날릴수도 있어야해" · "룬의 저주 걸려있는사람 내가 풀어줄수있는기능도 있어야하고").
--  server adminCmd.luau(MemoryStore 접속자 목록 · 조치 상자 · MessagingService) · world.luau onAdmin "macroAll" · "macroAct" · World.adminApply · adminDrain
--  보는 것: ① 서버가 제 사람들을 접속자 목록에 적는다 · 「모든 서버」가 점수 높은 차례로 ② 이 서버의 사람: 경고 · 감옥 10분 · 풀기 · 룬의 저주 풀기 · 날파리 · 경험치 쿠폰 — 바로
--   ③ 접속하지 않은 사람: 조치 상자에 적고 모든 서버에 알린다 → 들어오면 바로(경고 · 감옥) · 오래된 날파리는 버린다 ④ 관리자가 아니면 듣지 않는다
local handlers = {}
local fired = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(fired, { name = name, player = player, args = { ... } })
	end,
	FireAllClients = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
local published, subs = {}, {}
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end,
	GetUserIdFromNameAsync = function(_, name) -- (로블록스 아이디 → UserId — 2026-12-06 영구 패스 주기)
		if name == "robloxname01" then
			return 8574
		end
		error("없는 아이디")
	end,
	GetNameFromUserIdAsync = function(_, uid) return "rb" .. tostring(uid) end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
SERVICE("MessagingService", {
	PublishAsync = function(_, topic, data) table.insert(published, { topic = topic, data = data }) end,
	SubscribeAsync = function(_, topic, fn) subs[topic] = fn end,
})
local online = {} -- 가짜 정렬 지도(열쇠 → { value, sort })
SERVICE("MemoryStoreService", {
	GetSortedMap = function(_, _name)
		return {
			SetAsync = function(_, key, value, _exp, sort) online[key] = { value = value, sort = sort or 0 } end,
			RemoveAsync = function(_, key) online[key] = nil end,
			GetRangeAsync = function(_, _dir, n)
				local list = {}
				for k, v in online do
					table.insert(list, { key = k, value = v.value, sortKey = v.sort })
				end
				table.sort(list, function(a, b) return a.sortKey > b.sortKey end)
				while #list > n do
					table.remove(list)
				end
				return list
			end,
		}
	end,
})
local disk, book, gifts, admq = {}, {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	giftAdd = function(uid, g) gifts[uid] = gifts[uid] or {}; table.insert(gifts[uid], g); return true end,
	giftTake = function(uid, name) local mine, keep = {}, {}; for _, g in gifts[uid] or {} do if g.name == name then table.insert(mine, g) else table.insert(keep, g) end end; gifts[uid] = keep; return true, mine end,
	adminQAdd = function(uid, e) admq[uid] = admq[uid] or {}; table.insert(admq[uid], e); return true end,
	adminQTake = function(uid) local all = admq[uid] or {}; admq[uid] = {}; return true, all end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local AdminCmd = req("ServerScriptService/server/lune/modules/adminCmd")
World.start()
local OWNER = 10311679477 -- 게임의 주인(관리자 — server admin.luau)
local function person(uid, name)
	return { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
end
local function enter(uid, name)
	local p = person(uid, name)
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, "axion")
	handlers.Chars(p, "enter", made.id)
	local s = World.session(p)
	s.hero.tut.done = true
	return p, s, made.id
end
local pA, sA = enter(OWNER, "관리해본다")
local pT, sT = enter(8571, "조치받는이")
World.jump(pT, "hunt")
for _ = 1, 3 do
	World.tick(1.1)
end
local function act(name, kind, arg)
	return handlers.Admin(pA, "macroAct", name, kind, arg)
end

-- ① 접속자 목록
expect(online[tostring(8571)] ~= nil, "서버가 제 사람을 모든 서버의 접속자 목록에 적었다")
local all = handlers.Admin(pA, "macroAll")
expect(all and all.ok and all.live == true, "「모든 서버」를 읽었다 — " .. tostring(all and all.msg))
local found = nil
for _, r in (all and all.all) or {} do
	if r.uid == 8571 then
		found = r
	end
end
expect(found and found.n == "조치받는이" and found.here == true and found.m == "hunt", "접속자 줄: 이름 · 맵 · 이 서버")
expect(handlers.Admin(pT, "macroAll") == nil or not handlers.Admin(pT, "macroAll").ok, "관리자가 아니면 듣지 않는다")

-- ② 이 서버의 사람: 바로
local w0 = #sT.macro.saved.warns
local r = act("조치받는이", "warn")
expect(r and r.ok, "경고 — " .. tostring(r and r.msg))
eq(#sT.macro.saved.warns, w0 + 1, "경고가 계정에 남았다")
local warned = false
for _, f in fired do
	if f.name == "MacroWarn" and f.player == pT then
		warned = true
	end
end
expect(warned, "그 사람의 화면에 「운영 경고」")
r = act("조치받는이", "jail", 10)
expect(r and r.ok, "감옥 10분 — " .. tostring(r and r.msg))
local left = Macro.jailLeft(sT.macro, 1700000000 + math.floor(clock.now))
expect(left >= 590 and left <= 600, "10분 동안 갇힌다(" .. left .. "초)")
sT.loading = nil
World.tick(1.1)
eq(req("ReplicatedStorage/shared/lune/data/scenes.generated").base(sT.scene), "jail", "검정 방으로 옮겨졌다")
r = act("조치받는이", "unjail")
expect(r and r.ok, "풀기")
sT.loading = nil
World.tick(1.1)
eq(sT.scene, "hunt", "잡혀 온 사냥터로 돌아왔다")
do -- 사람 확인(2026-11-19 사용자: "리퍼 이사람 계속 깜빵 정지당하는데 어떻게 정상플레이가 가능하게할수있는지"): 갇혀 있던 사람을 지정하면 바로 풀리고 · 감옥 횟수가 지워지고 · 그 뒤로는 확정이 둘이어도 가두지 않는다
	local nowS = function() return 1700000000 + math.floor(clock.now) end
	r = act("조치받는이", "jail", 10)
	expect(r and r.ok and Macro.jailed(sT.macro, nowS()) and sT.macro.saved.jail.n >= 1, "다시 감옥(횟수가 남아 있다)")
	sT.macro.saved.sure = { { t = nowS() - 120, k = "miss", n = 1281, span = 20, why = "fast" }, { t = nowS() - 60, k = "miss", n = 1281, span = 20, why = "fast" } }
	r = act("조치받는이", "trust")
	expect(r and r.ok and r.record and r.record.trust == true, "사람 확인 — " .. tostring(r and r.msg))
	expect(not Macro.jailed(sT.macro, nowS()) and sT.macro.saved.jail.n == 0, "바로 풀리고 감옥 횟수가 지워진다")
	expect(sT.macro.total and sT.macro.total.trust == true and sT.macro.total.human == true and sT.macro.total.proof == false, "점수를 바로 다시 낸다 — 사람 · 증거 없음")
	sT.macro.jailHunt = 999
	expect(not Macro.jailDue(sT.macro, nowS()), "확정이 둘이어도 가두지 않는다")
	sT.loading = nil
	World.tick(1.1)
	eq(sT.scene, "hunt", "사냥터로 돌아왔다")
	r = act("조치받는이", "untrust")
	expect(r and r.ok and r.record and r.record.trust == false and sT.macro.total.proof == true, "거두면 전과 같다")
	sT.macro.saved.sure = {}
	sT.macro.total = Macro.total(sT.macro.saved, nowS())
	sT.macro.jailHunt = 0
end
do -- 룬의 저주는 계정의 시계로 센다(2026-11-16 — server runeGuard.luau): 2단계가 되게 시계를 올리고 → 풀면 시계 0
	local RuneSim = req("ReplicatedStorage/shared/lune/sim/rune")
	local RGm = req("ServerScriptService/server/lune/modules/runeGuard")
	local RD = RuneSim.DATA.rune
	RGm.stage(sT) -- (그 사람의 룬 상태를 연다)
	sT.rune.h = RD.own + RD.curse.after + RD.curse.every
	eq(RGm.stage(sT), 0, "룬을 오래 둔 사람도 저주가 없다(2026-12-21 S813)")
	r = act("조치받는이", "uncurse")
	expect(r and r.ok and RGm.stage(sT) == 0 and sT.rune.h == 0 and sT.hero.curse == nil, "룬의 저주를 풀었다 — " .. tostring(r and r.msg))
end
r = act("조치받는이", "fly")
expect(r and r.ok and sT.adminFlyUntil ~= nil, "날파리 — " .. tostring(r and r.msg))
expect(World.room(sT.scene):flyOf(sT.hero.id) ~= nil, "사냥터의 그 사람에게 날파리가 붙었다")
-- 날파리 거두기(2026-11-12 사용자: "관리자로 한명 지정해서 날파리 보내면 날파리 보내는거 못멈추는데?")
r = act("조치받는이", "unfly")
expect(r and r.ok and sT.adminFlyUntil == nil, "날파리를 거뒀다 — " .. tostring(r and r.msg))
for _ = 1, 40 do
	World.tick(0.1)
end
local fly = World.room(sT.scene):flyOf(sT.hero.id)
expect(fly == nil or fly.state == "dead", "붙어 있던 날파리가 떠났다(" .. tostring(fly and fly.state) .. ")")
for _ = 1, 20 do
	World.tick(1)
end
fly = World.room(sT.scene):flyOf(sT.hero.id)
expect(fly == nil or fly.state == "dead", "다시 오지 않는다")
act("조치받는이", "fly")
r = act("조치받는이", "unjail")
expect(r and r.ok and sT.adminFlyUntil == nil, "「풀기」도 날파리를 거둔다")
-- 제재 풀기(2026-12-01 사용자: "관리탭에서 매크로 사용자의 제재를 내가 풀어줄수있는 기능이필요하고"): 한 번에 — 보상 멈춤 · 감옥 · 날파리 · 룬의 저주
do
	local RuneSim = req("ReplicatedStorage/shared/lune/sim/rune")
	local RGm = req("ServerScriptService/server/lune/modules/runeGuard")
	local RD = RuneSim.DATA.rune
	RGm.stage(sT)
	sT.rune.h = RD.own + RD.curse.after + RD.curse.every
	local nowT = 1700000000 + math.floor(clock.now)
	sT.macro.saved.stopped, sT.macro.saved.stopUntil = true, nowT + 21600
	r = act("조치받는이", "unjail")
	expect(r and r.ok and RGm.stage(sT) == 0 and not Macro.stopped(sT.macro) and not Macro.jailed(sT.macro, nowT), "제재 풀기: 보상 멈춤 · 감옥 · 룬의 저주가 한 번에 풀린다 — " .. tostring(r and r.msg))
end
local c0 = Bag.count(sT.hero, "bm_exp")
r = act("조치받는이", "coupon", 3)
expect(r and r.ok, "경험치 쿠폰 — " .. tostring(r and r.msg))
eq(Bag.count(sT.hero, "bm_exp"), c0 + 3, "바로 가방에 경험치 쿠폰 3장")
expect(not act("없는사람이름", "warn").ok, "없는 닉네임은 안 된다")
expect(not act("조치받는이", "nuke").ok, "모르는 조치는 안 된다")

-- ③ 접속하지 않은 사람: 조치 상자 → 들어오면 바로
local pO, sO, oCid = enter(8572, "나가있는이")
World.removePlayer(pO)
table.clear(published)
r = act("나가있는이", "warn")
expect(r and r.ok and #(admq[8572] or {}) == 1, "접속하지 않은 사람: 조치 상자에 적었다 — " .. tostring(r and r.msg))
expect(#published >= 1 and published[1].topic == AdminCmd.TOPIC and published[1].data.uid == 8572, "모든 서버에 알렸다")
act("나가있는이", "jail", 60)
act("나가있는이", "fly")
admq[8572][3].t -= 1000 -- (날파리는 오래돼서 버린다)
eq(#admq[8572], 3, "조치 셋이 상자에")
handlers.Ready(pO)
handlers.Chars(pO, "enter", oCid)
local sO2 = World.session(pO)
World.tick(1.1)
World.tick(1.1)
eq(#(admq[8572] or {}), 0, "들어오자 상자를 꺼냈다")
eq(#sO2.macro.saved.warns, 1, "들어오자 경고")
expect(Macro.jailed(sO2.macro, 1700000000 + math.floor(clock.now)), "들어오자 감옥(60분)")
expect(sO2.adminFlyUntil == nil, "오래된 날파리는 버렸다")
-- 다른 서버에서 「적었다」는 소식이 오면 바로 꺼낸다
act("나가있는이", "unjail") -- (이 서버에 있다 — 바로)
expect(not Macro.jailed(sO2.macro, 1700000000 + math.floor(clock.now)), "이 서버에 있으면 바로 풀린다")
-- ⑤ 영구 패스 주기(2026-12-06 사용자: "이 유저가 드롭률패스를 루나로 살수있는줄알고 루나를 샀는데 저 로블록스아이디로 드롭률패스를 부여할수있어? 루나는 회수안하고 그냥패스지급만"):
--  로블록스의 게임 패스는 남에게 줄 수 없다 → 계정에 「준 패스」(sim/cash.luau Cash.givePass) — 서버는 산 패스와 똑같이 친다(CashServer.owns) · 루나는 그대로 · 결제의 기록에 admin:<관리자>
do
	local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
	local luna0 = sT.acct.bm.luna or 0
	table.clear(fired)
	r = act("조치받는이", "pass", "drop125")
	expect(r and r.ok, "드롭률 패스 주기(이 서버) — " .. tostring(r and r.msg))
	expect(Cash.passGiven(sT.acct.bm, "drop125"), "계정에 「준 패스」가 적혔다")
	eq(sT.hero.passDrop, 0.25, "드롭률 1.25배가 바로 붙었다(산 패스와 같다)")
	eq(sT.acct.bm.luna or 0, luna0, "루나는 그대로")
	local got = false
	for _, f in fired do
		if f.name == "CashGot" and f.player == pT and f.args[1] == "drop125" then
			got = true
		end
	end
	expect(got, "그 사람의 화면에 「구매가 적용되었다」")
	local row = sT.acct.bm.log[#sT.acct.bm.log]
	expect(row and row.k == "drop125" and row.r == "admin:" .. OWNER and row.d == nil, "결제의 기록에 관리자의 지급 한 줄(루나 변화 없음)")
	expect(not act("조치받는이", "pass", "drop125").ok, "같은 패스는 두 번 주지 않는다")
	expect(not act("조치받는이", "pass", "exp").ok and not act("조치받는이", "pass", "zzz").ok, "영구 패스가 아니면 안 된다(쿠폰 · 없는 것)")
	expect(handlers.Admin(pT, "macroAct", "조치받는이", "pass", "xp125") == nil or not handlers.Admin(pT, "macroAct", "조치받는이", "pass", "xp125").ok, "관리자가 아니면 듣지 않는다")
	expect(not Cash.passGiven(sT.acct.bm, "xp125"), "(관리자가 아닌 사람이 보낸 것은 적히지 않았다)")
	-- 저장 · 다시 읽기: 준 패스가 남는다 · 패스가 아닌 열쇠는 버린다
	local back = Cash.unpack(Cash.pack(sT.acct.bm))
	expect(Cash.passGiven(back, "drop125"), "저장했다 다시 읽어도 남는다")
	local bad = Cash.pack(sT.acct.bm)
	bad.given = { exp = 1, drop125 = "x", xp125 = 5 }
	local b2 = Cash.unpack(bad)
	expect(not Cash.passGiven(b2, "exp") and not Cash.passGiven(b2, "drop125") and Cash.passGiven(b2, "xp125"), "다시 읽을 때 패스가 아닌 것 · 때가 숫자가 아닌 것은 버린다")
	-- 접속하지 않은 계정: 로블록스 아이디로 찾아 조치 상자에 → 들어오면 바로
	local pR, _, rCid = enter(8574, "루나산이")
	World.removePlayer(pR)
	local f1 = handlers.Admin(pA, "macroFind", "robloxname01")
	expect(f1 and f1.ok and f1.record and f1.record.name == "루나산이", "「기록」에 로블록스 아이디를 적으면 그 계정의 캐릭터 닉네임으로 찾는다 — " .. tostring(f1 and f1.msg))
	expect(not handlers.Admin(pA, "macroFind", "nobody_here").ok, "닉네임도 로블록스 아이디도 아니면 안 된다")
	r = act("robloxname01", "pass", "drop125")
	expect(r and r.ok and #(admq[8574] or {}) == 1 and admq[8574][1].k == "pass:drop125" and admq[8574][1].a == OWNER, "접속하지 않은 사람: 로블록스 아이디로 조치 상자에 — " .. tostring(r and r.msg))
	handlers.Ready(pR)
	handlers.Chars(pR, "enter", rCid)
	local sR = World.session(pR)
	World.tick(1.1)
	World.tick(1.1)
	expect(Cash.passGiven(sR.acct.bm, "drop125") and sR.hero.passDrop == 0.25, "들어오자 드롭률 패스가 붙었다")
	World.removePlayer(pR)
end
-- 길드장 옮기기(2026-12-06 S657 사용자: "길드닉 받고 길드장이 될 캐릭터의 닉네임을 받아야지"):
--  관리 창 「정지」 탭 = World onAdmin "guildMaster" · a = 길드 이름 · b = 길드장이 될 캐릭터의 닉네임 · c = "back"이면 되돌리기
--  그 길드의 문서에서 그 닉네임을 찾는다(접속 · 그 캐릭터가 든 다른 길드와 상관없다 — S656은 그 캐릭터의 길드를 바꿔 다른 길드의 길드장이 바뀌었다)
do
	local GSim = req("ReplicatedStorage/shared/lune/sim/guild")
	local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
	local GuildServer = req("ServerScriptService/server/lune/modules/guild")
	local STRANGER, OTHER = "c999_1", "c998_1"
	local TK = Rank.charKey(pT.UserId, sT.cid)
	local function gm(gname, nick, back)
		return handlers.Admin(pA, "guildMaster", gname, nick, back)
	end
	-- 「시험단」: 모르는이(길드장) · 조치받는이(길드원) / 「옆길드」: 옆사람(길드장) · 조치받는이는 없다
	local d0 = GSim.txCreate(nil, "gt1", "시험단", STRANGER, GSim.card("모르는이", "riven", 60), 1)
	GuildServer.memory["g_gt1"] = GSim.txJoin(d0, TK, GSim.card("조치받는이", "axion", 1), STRANGER, 2)
	GuildServer.memory["n_시험단"] = { g = "gt1" }
	GuildServer.memory["g_gt2"] = GSim.txCreate(nil, "gt2", "옆길드", OTHER, GSim.card("옆사람", "mooni", 60), 1)
	GuildServer.memory["n_옆길드"] = { g = "gt2" }
	sT.hero.guild, sT.hero.gname = "gt1", "시험단"
	local r = gm("옆길드", "조치받는이")
	expect(r and not r.ok and r.msg == "「옆길드」에 「조치받는이」 길드원이 없다" and GuildServer.memory["g_gt2"].master == OTHER, "다른 길드의 길드원은 그 길드의 길드장이 되지 않는다(옆길드 그대로) — " .. tostring(r and r.msg))
	r = gm("시험단", "조치받는이")
	local doc = GuildServer.memory["g_gt1"]
	expect(r and r.ok and doc.master == TK and doc.members[TK].r == "master" and doc.members[STRANGER].r == "member", "길드장 옮기기: 조치받는이가 길드장 · 모르는이는 길드원 — " .. tostring(r and r.msg))
	expect(GuildServer.memory["g_gt2"].master == OTHER, "옆길드는 그대로")
	expect(not gm("시험단", "조치받는이").ok, "이미 길드장이면 그대로")
	expect(not gm("시험단", "없는닉네임").ok, "그 길드에 없는 닉네임")
	expect(not gm("없는길드", "조치받는이").ok, "없는 길드")
	local q = gm("시험단", "")
	expect(q and q.ok and q.msg == "「시험단」 지금 길드장 조치받는이 · 전 길드장(기록) 모르는이" and GuildServer.memory["g_gt1"].master == TK, "닉네임을 비우면 보기만 — " .. tostring(q and q.msg))
	local notAdmin = handlers.Admin(pT, "guildMaster", "시험단", "모르는이")
	expect((notAdmin == nil or not notAdmin.ok) and GuildServer.memory["g_gt1"].master == TK, "관리자가 아니면 듣지 않는다")
	-- 되돌리기: 기록의 전 길드장(모르는이)에게 · 조치받는이는 길드장이 되기 전의 직위(길드원)로
	r = gm("시험단", nil, "back")
	doc = GuildServer.memory["g_gt1"]
	expect(r and r.ok and doc.master == STRANGER and doc.members[STRANGER].r == "master" and doc.members[TK].r == "member", "되돌리기: 모르는이가 다시 길드장 · 조치받는이는 길드원 — " .. tostring(r and r.msg))
	-- 접속하지 않은 캐릭터도(문서에서 찾는다)
	local pG, sG = enter(8576, "길드원나감")
	local GK = Rank.charKey(pG.UserId, sG.cid)
	GuildServer.memory["g_gt1"] = GSim.txJoin(GuildServer.memory["g_gt1"], GK, GSim.card("길드원나감", "axion", 1), STRANGER, 3)
	sG.hero.guild, sG.hero.gname = "gt1", "시험단"
	World.removePlayer(pG)
	r = gm("시험단", "길드원나감")
	doc = GuildServer.memory["g_gt1"]
	expect(r and r.ok and doc.master == GK and doc.members[STRANGER].r == "member", "접속하지 않은 캐릭터도 — " .. tostring(r and r.msg))
	sT.hero.guild, sT.hero.gname = nil, nil
end
local _ = sA
World.removePlayer(pT)
World.removePlayer(pO)
World.removePlayer(pA)
