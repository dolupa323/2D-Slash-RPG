-- [lune] guild (2026-11-24): sim/guild.luau transforms + the whole server flow through the Guild remote (create at the clerk, invite / accept / decline, roles, notice, guild house buy / enter / leave by the door, kick, save / load, verify against the document, hand over, disband, character delete). Setup = test 182's two players.
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local TICK = 1 / 20

local handlers, sent = {}, {}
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
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "hunt")
	local s = World.session(p)
	s.hero.level, s.hero.job = 120, 4
	s.hero.maxHp = math.max(s.hero.maxHp, 5000)
	s.hero.hp = s.hero.maxHp
	return p, s
end
local pa, a = join(18401, "파티도끼", "axion")
local pb, b = join(18402, "파티무니", "mooni")
run(1)

-- 둘을 졸개 옆에 세운다
local room = World.room("hunt")
local foe = nil
for _, mob in room.mobs do
	if mob.state ~= "gone" and mob.state ~= "dead" then
		foe = mob
		break
	end
end
expect(foe ~= nil, "사냥터에 졸개가 있다")
local function stand(p, s, x, y)
	s.trust, s.stale = true, nil
	handlers.Move(p, x, y, 1)
	s.hero.x, s.hero.y = x, y
end
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Sim = req("ReplicatedStorage/shared/lune/sim/guild")
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local GuildServer = req("ServerScriptService/server/lune/modules/guild")
local RULE, WHY = Sim.RULE, Sim.DATA.why
local function got(name, player)
	local out = {}
	for _, m in sent do
		if m.name == name and m.player == player then
			table.insert(out, m)
		end
	end
	return out
end

-- ---- ① 셈(sim/guild.luau): 문서를 고치는 것은 받은 표를 건드리지 않고 새 표를 돌려준다 ----
do
	local A, B, C = "c1_1", "c2_1", "c3_1"
	local doc, ok = Sim.txCreate(nil, "g1", "달빛단", A, Sim.card("가", "axion", 40), 100)
	expect(ok and doc.master == A and doc.members[A].r == "master" and Sim.count(doc) == 1, "만들면 만든 사람이 길드장")
	local _, ok2, why2 = Sim.txCreate(doc, "g1", "달빛단", B, Sim.card("나", "riven", 40), 101)
	expect(not ok2 and why2 == WHY.taken, "이미 있는 문서에는 만들지 못한다")
	local d2, okJ = Sim.txJoin(doc, B, Sim.card("나", "riven", 35), A, 110)
	expect(okJ and d2.members[B].r == "member" and doc.members[B] == nil, "들어오면 길드원 · 받은 문서는 그대로")
	local again, okA = Sim.txJoin(d2, B, Sim.card("나", "riven", 35), A, 111)
	expect(again == nil and okA, "두 번 불려도 그대로(이미 들어와 있다)")
	local _, okN, whyN = Sim.txJoin(d2, C, Sim.card("다", "mooni", 35), B, 112)
	expect(not okN and whyN == WHY.noRight, "길드원은 초대하지 못한다")
	local d3 = Sim.txRole(d2, A, B, "officer", 120)
	expect(d3.members[B].r == "officer" and Sim.can(d3, B, "invite") and Sim.can(d3, B, "notice") and not Sim.can(d3, B, "house"), "부길드장: 초대 · 공지")
	local d4 = Sim.txJoin(d3, C, Sim.card("다", "mooni", 35), B, 130)
	expect(d4.members[C] ~= nil, "부길드장이 초대한 사람이 들어왔다")
	expect(Sim.can(d4, B, "kick", C) and not Sim.can(d4, B, "kick", A) and Sim.can(d4, A, "kick", B) and not Sim.can(d4, C, "kick", B), "내보내기: 길드장은 누구나 · 부길드장은 길드원만")
	local _, okL, whyL = Sim.txLeave(d4, A, 140)
	expect(not okL and whyL == WHY.masterStay, "길드장은 길드원이 남아 있으면 나가지 못한다")
	local d5 = Sim.txMaster(d4, A, C, 150)
	expect(d5.master == C and d5.members[C].r == "master" and d5.members[A].r == "officer", "길드장을 넘기면 넘긴 사람은 부길드장")
	-- 관리자가 길드장을 옮긴다(2026-12-06 S656 사용자 "길드 마스터가 실수로 길드 모르는사람한테 넘겼는데 내가 어드민권한으로 길드마스터 옮겨줄수있게해줘")
	local dA, okA = Sim.txAdminMaster(d5, A, 155)
	expect(okA and dA.master == A and dA.members[A].r == "master" and dA.members[C].r == "member", "관리자: A가 길드장 · 넘겨받았던 C는 길드원")
	expect(d5.master == C, "관리자: 받은 문서는 그대로(새 표)")
	local _, okA2, whyA2 = Sim.txAdminMaster(dA, A, 156)
	expect(not okA2 and whyA2 == "already", "관리자: 이미 길드장이면 그대로")
	local _, okA3, whyA3 = Sim.txAdminMaster(dA, "c9_9", 157)
	expect(not okA3 and whyA3 == "notMember", "관리자: 길드원이 아니면 하지 않는다")
	-- 길드 기록으로 본 전 길드장 · 지금 길드장의 전 직위(S657 「되돌리기」 — 사용자 "리틀단을 원래 주인한테 돌려줘야하는거고")
	--  d4: 가(A) 만듦 · 나(B) 들어옴 → 부길드장 · 다(C) 들어옴 / 관리자가 실수로 다(길드원)를 길드장으로 → 되돌리기 = 가에게 · 다는 길드원으로
	local wrong = Sim.txAdminMaster(d4, C, 200)
	local pv, was = Sim.masterHistory(wrong)
	expect(pv == "가" and was == "member", "기록: 전 길드장 = 가 · 다는 길드원이었다 — " .. tostring(pv) .. " " .. tostring(was))
	local fixed = Sim.txAdminMaster(wrong, A, 201, was)
	expect(fixed.master == A and fixed.members[C].r == "member" and fixed.members[B].r == "officer", "되돌리기: 가 = 길드장 · 다 = 길드원 · 나는 그대로 부길드장")
	--  실수로 부길드장(나)을 길드장으로 → 되돌리면 나는 다시 부길드장
	local wrong2 = Sim.txAdminMaster(d4, B, 202)
	local pv2, was2 = Sim.masterHistory(wrong2)
	expect(pv2 == "가" and was2 == "officer", "기록: 나는 부길드장이었다")
	local fixed2 = Sim.txAdminMaster(wrong2, A, 203, was2)
	expect(fixed2.master == A and fixed2.members[B].r == "officer", "되돌리기: 나 = 다시 부길드장")
	--  스스로 넘긴 다음(가 → 다)이면 전 길드장 = 가 · 넘긴 가는 부길드장이었다가 다시 길드장이 되었을 때의 전 직위 = 부길드장
	local passed = Sim.txMaster(d4, A, C, 204)
	local back3 = Sim.txAdminMaster(passed, A, 205)
	local pv3, was3 = Sim.masterHistory(back3)
	expect(pv3 == "다" and was3 == "officer", "기록: 가 ← 다 · 가는 부길드장이었다 — " .. tostring(pv3) .. " " .. tostring(was3))
	--  기록이 잘렸으면(50줄) 만든 사람(들어온 때 = 길드를 만든 때)
	local cut = table.clone(wrong)
	cut.log = {}
	local pv4, was4 = Sim.masterHistory(cut)
	expect(pv4 == "가" and was4 == "member", "기록이 없으면 만든 사람")
	--  만든 사람이 지금 길드장이고 넘긴 적이 없으면 전 길드장은 없다
	expect(Sim.masterHistory(d4) == nil, "전 길드장이 없다")
	local d6 = Sim.txLeave(d5, A, 160)
	expect(d6.members[A] == nil and Sim.count(d6) == 2, "나가면 빠진다")
	local d7 = Sim.txKick(d6, C, B, 170)
	expect(d7.members[B] == nil, "내보냈다")
	local gone, okG, whyG = Sim.txLeave(d7, C, 180)
	expect(okG and whyG == "gone" and gone.gone == true and Sim.clean(gone) == nil, "혼자 남은 길드장이 나가면 해체")
	local remade, okR = Sim.txCreate(gone, "g1", "달빛단", A, Sim.card("가", "axion", 40), 200)
	expect(okR and Sim.count(remade) == 1, "해체된 자리에는 다시 만들 수 있다")
	local h1 = Sim.txHouse(d4, A, 300)
	expect(h1.house == 300, "길드장이 하우스를 연다")
	local _, okH, whyH = Sim.txHouse(h1, A, 301)
	expect(not okH and whyH == WHY.houseHave, "하우스는 한 번")
	local _, okH2 = Sim.txHouse(d4, B, 301)
	expect(not okH2, "부길드장은 하우스를 열지 못한다")
	-- 길드 하우스의 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘"): 길드원 한 사람에 하나 · 하우스에 RULE.chairMax개 · 빠진 사람의 것은 같이 빠진다
	do
		local c = { id = "chair_a", x = 100, y = 176, d = 1 }
		local _, okNo, whyNo = Sim.txChair(d4, B, c, 400)
		expect(not okNo and whyNo == WHY.noHouse, "하우스가 없으면 놓지 못한다")
		local p1, okP = Sim.txChair(h1, B, c, 400)
		expect(okP and #Sim.chairs(p1) == 1 and Sim.chairs(p1)[1].k == B and Sim.chairs(p1)[1].t == 400 and h1.chairs == nil, "길드원이 의자를 놓는다(받은 문서는 그대로)")
		local p2 = Sim.txChair(p1, B, { id = "chair_b", x = 50, y = 176, d = -1, lv = 30, cp = 1234 }, 401)
		expect(#Sim.chairs(p2) == 1 and Sim.chairs(p2)[1].id == "chair_b" and Sim.chairs(p2)[1].d == -1 and #Sim.chairs(p1) == 1 and Sim.chairs(p1)[1].id == "chair_a", "다시 놓으면 앞의 것을 갈음한다(한 사람에 하나)")
		local p3 = Sim.txChair(p2, A, c, 402)
		eq(#Sim.chairs(p3), 2, "다른 길드원의 의자와 함께")
		local pv = Sim.view(p3, C, {})
		expect(#pv.chairs == 2 and pv.chairMax == RULE.chairMax and pv.chairs[1].key == Sim.chairKey("g1", B) and pv.chairs[1].by == B and pv.chairs[1].name == "나" and pv.chairs[1].info.lv == 30 and pv.chairs[1].info.cp == 1234 and pv.chairs[2].info == false, "화면에 보내는 꼴: 열쇠 · 놓은 사람 · 전광판의 값")
		for _, bad in { { id = 5, x = 1, y = 1, d = 1 }, { id = "chair_a", x = 0 / 0, y = 1, d = 1 }, { id = "chair_a", x = 1, y = 1, d = 0 }, { id = "chair_a", x = "1", y = 1, d = 1 }, { id = string.rep("a", 41), x = 1, y = 1, d = 1 } } do
			local _, okBad, whyBad = Sim.txChair(h1, B, bad, 403)
			expect(not okBad and whyBad == WHY.chairSit, "꼴이 틀린 의자는 놓지 못한다")
		end
		-- 더는 갖고 있지 않은 의자(2026-12-21 S832): 같은 계정(사람 번호)의 캐릭터들이 놓은 것만 · 번호가 앞부분만 같은 다른 사람(c1 ↔ c12)은 아니다
		do
			local two = table.clone(p3)
			two.members = table.clone(two.members)
			two.members["c1_2"] = { n = "가둘", c = "riven", l = 20, r = "member", j = 300 }
			two.members["c12_1"] = { n = "남", c = "riven", l = 20, r = "member", j = 301 }
			two = Sim.txChair(two, "c1_2", { id = "chair_c", x = 30, y = 176, d = 1 }, 405)
			two = Sim.txChair(two, "c12_1", { id = "chair_a", x = 60, y = 176, d = 1 }, 406)
			eq(#Sim.chairs(two), 4, "(준비) 의자 넷: c2_1 · c1_1 · c1_2 · c12_1")
			local lost = Sim.chairsLost(two, 1, function(id)
				return id == "chair_c"
			end)
			expect(#lost == 1 and lost[1] == A, "사람 1의 것 가운데 갖고 있지 않은 것만(chair_a를 놓은 c1_1): " .. table.concat(lost, ","))
			lost = Sim.chairsLost(two, 1, function()
				return false
			end)
			table.sort(lost)
			expect(#lost == 2 and lost[1] == "c1_1" and lost[2] == "c1_2", "의자를 하나도 갖고 있지 않으면 그 계정의 두 캐릭터의 것 모두(남의 c12_1 · c2_1은 아니다): " .. table.concat(lost, ","))
			eq(#Sim.chairsLost(two, 1, function()
				return true
			end), 0, "다 갖고 있으면 없다")
			eq(#Sim.chairsLost({ members = {} }, 1, function()
				return false
			end), 0, "의자가 없는 문서(옛 문서)")
			local cleared = Sim.txChairOff(two, "c1_2", nil, 407)
			eq(#Sim.chairs(cleared), 3, "그 열쇠로 치운다(서버 Guild.tick이 하는 일)")
		end
		local _, okOut, whyOut = Sim.txChair(h1, "c9_9", c, 404)
		expect(not okOut and whyOut == WHY.gone, "길드원이 아니면 놓지 못한다")
		-- 하우스에 chairMax개까지(내 것을 갈음하는 것은 가득 차 있어도 된다)
		local full = h1
		for i = 1, RULE.chairMax do
			local key = "c5" .. i .. "_1"
			full = table.clone(full)
			full.members = table.clone(full.members)
			full.members[key] = { n = "원" .. i, c = "axion", l = 40, r = "member", j = 100 + i }
			full = Sim.txChair(full, key, { id = "chair_a", x = i * 10, y = 176, d = 1 }, 410 + i)
		end
		eq(#Sim.chairs(full), RULE.chairMax, "(준비) 가득 찬 하우스")
		local _, okFull, whyFull = Sim.txChair(full, B, c, 430)
		expect(not okFull and whyFull == WHY.chairFull, "가득 차면 더 놓지 못한다")
		local swap, okSwap = Sim.txChair(full, "c51_1", { id = "chair_b", x = 5, y = 176, d = 1 }, 431)
		expect(okSwap and #Sim.chairs(swap) == RULE.chairMax, "가득 차 있어도 내 것을 갈음할 수는 있다")
		-- 치우기: 내 것 · 남의 것은 내보낼 수 있는 직위만
		local o1, okO = Sim.txChairOff(p3, B, nil, 440)
		expect(okO and #Sim.chairs(o1) == 1 and Sim.chairs(o1)[1].k == A, "내 의자를 치운다")
		local _, okO2, whyO2 = Sim.txChairOff(o1, B, nil, 441)
		expect(not okO2 and whyO2 == WHY.chairNone, "놓아 둔 것이 없으면 치울 것이 없다")
		local _, okO3, whyO3 = Sim.txChairOff(p3, B, A, 442)
		expect(not okO3 and whyO3 == WHY.noRight, "부길드장은 길드장의 의자를 치우지 못한다")
		local _, okO4, whyO4 = Sim.txChairOff(p3, C, B, 443)
		expect(not okO4 and whyO4 == WHY.noRight, "길드원은 남의 의자를 치우지 못한다")
		local o5, okO5 = Sim.txChairOff(p3, A, B, 444)
		expect(okO5 and #Sim.chairs(o5) == 1 and Sim.chairs(o5)[1].k == A, "길드장은 남의 의자를 치운다")
		-- 길드에서 빠지면 그 사람의 의자도 빠진다
		local l1 = Sim.txLeave(p3, B, 450)
		expect(l1.members[B] == nil and #Sim.chairs(l1) == 1 and #l1.chairs == 1 and l1.chairs[1].k == A, "나간 사람의 의자는 같이 빠진다")
		local k1 = Sim.txKick(p3, A, B, 451)
		expect(k1.members[B] == nil and #k1.chairs == 1 and k1.chairs[1].k == A, "내보낸 사람의 의자도 같이 빠진다")
		eq(#Sim.chairs({ members = {}, chairs = "x" }), 0, "깨진 목록은 빈 것으로")
	end
	local n1 = Sim.txNotice(d4, B, "오늘 밤 보스", 310)
	expect(n1.notice == "오늘 밤 보스", "공지")
	local view = Sim.view(d4, C, { [A] = true })
	expect(view.members[1].key == A and view.members[2].key == B and view.members[3].key == C, "사람들은 직위 → 들어온 차례")
	expect(view.members[1].here and not view.members[2].here and view.role == "member" and not view.can.invite and view.count == 3 and view.max == RULE.max, "화면의 꼴")
	-- 가득
	local full = doc
	for i = 1, RULE.max - 1 do
		full = Sim.txJoin(full, "c9_" .. i, Sim.card("사람" .. i, "axion", 30), A, 400 + i)
	end
	eq(Sim.count(full), RULE.max, "가득 찼다")
	local _, okF, whyF = Sim.txJoin(full, "c9_999", Sim.card("끝", "axion", 30), A, 500)
	expect(not okF and whyF == WHY.full, "가득 찬 길드에는 들어오지 못한다")
	expect(#full.log <= Sim.LOG_KEEP, "기록은 정해 둔 줄 수까지만")
	expect(Sim.clean({ id = "x", name = "y", members = {} }) == nil and Sim.clean(nil) == nil, "깨진 문서는 쓰지 않는다")
end

-- ---- ② 서버의 흐름: 둘이 은달 항구의 다솜 앞에 선다 ----
local clerk = nil
for _, n in SCENES.scenes.ct.npcs do
	if n.id == "guildclerk" then
		clerk = n
	end
end
expect(clerk ~= nil, "은달 항구에 다솜이 있다")
local function atClerk(p, s)
	if s.scene ~= "ct" then
		World.jump(p, "ct")
	end
	stand(p, s, clerk.x - 20, clerk.y)
end
Hero.setLevel(a.hero, 150, Hero.jobAt(150))
Hero.setLevel(b.hero, 150, Hero.jobAt(150))
a.hero.money, b.hero.money = 5000000, 5000000
local function G(p, ...)
	-- 2026-11-25: 길드를 만들기 전에 「중복 확인」(그것을 통과한 이름만 만든다) — 확인이 막으면 그 대답을 돌려준다(이미 있는 이름 · 쓸 수 없는 이름)
	local action, name = ...
	if action == "create" and typeof(name) == "string" and name ~= "" then
		req("ServerScriptService/server/lune/modules/guild").noGap = true
		local ck = handlers.Guild(p, "check", name)
		if ck and not ck.ok then
			return ck
		end
	end
	return handlers.Guild(p, ...)
end
expect(handlers.Guild ~= nil, "길드의 요청을 받는다")
do
	local v = G(pa, "view")
	expect(v.ok and v.view.guild == false and v.view.rule.cost == RULE.cost, "길드가 없는 사람의 화면")
	-- 다솜 앞이 아니면 만들지 못한다
	local far = G(pa, "create", "달빛단")
	expect(not far.ok and far.why == WHY.far and a.hero.money == 5000000, "다솜 앞이 아니면 만들지 못한다(돈 그대로)")
	atClerk(pa, a)
	atClerk(pb, b)
	-- 레벨 · 돈
	a.hero.level = RULE.from - 1
	expect(not G(pa, "create", "달빛단").ok, "레벨이 모자라면 만들지 못한다")
	a.hero.level = 150
	a.hero.money = RULE.cost - 1
	local poor = G(pa, "create", "달빛단")
	expect(not poor.ok and poor.why == WHY.money and a.hero.money == RULE.cost - 1, "돈이 모자라면 만들지 못한다")
	a.hero.money = 5000000
	expect(not G(pa, "create", "").ok and not G(pa, "create", 12).ok and a.hero.guild == nil, "이름이 말이 안 되면 만들지 못한다")
	-- 만든다
	table.clear(sent)
	local made = G(pa, "create", "달빛단")
	expect(made.ok, "길드를 만들었다: " .. tostring(made.why))
	eq(a.hero.money, 5000000 - RULE.cost, "만드는 값을 냈다")
	expect(a.hero.guild ~= nil and a.hero.gname == "달빛단", "캐릭터에 길드가 적혔다")
	expect(made.view.guild and made.view.guild.name == "달빛단" and made.view.guild.role == "master" and made.view.guild.count == 1, "만든 사람이 길드장")
	expect(#got("Who", pb) >= 1, "방 사람들의 이름표가 다시 간다")
	local card = nil
	for _, w in got("Who", pb)[#got("Who", pb)].args[2] do
		if w.id == a.hero.id then
			card = w
		end
	end
	expect(card ~= nil and card.guild == "달빛단", "다른 사람이 보는 이름표에 길드 이름")
	expect(not G(pa, "create", "또하나").ok, "길드가 있으면 또 만들지 못한다")
	-- 같은 이름은 다른 사람이 쓰지 못한다(돈도 돌려받는다)
	local dup = G(pb, "create", "달빛단")
	expect(not dup.ok and dup.why == WHY.taken and b.hero.money == 5000000 and b.hero.guild == nil, "같은 이름의 길드는 만들지 못한다(돈 그대로)")
end

-- 초대 → 받기
do
	table.clear(sent)
	local inv = G(pa, "invite", pb.UserId)
	expect(inv.ok, "초대했다: " .. tostring(inv.why))
	local ask = got("GuildAsk", pb)[1]
	expect(ask ~= nil and ask.args[1].guild == "달빛단" and ask.args[1].name == a.name, "받는 사람에게 묻는 상자")
	expect(not G(pa, "invite", pb.UserId).ok, "이미 초대를 받고 있는 사람은 또 초대하지 못한다")
	expect(G(pb, "view").view.ask ~= false, "받은 초대가 화면에 보인다")
	-- 거절 → 조금 뒤에 다시
	expect(G(pb, "decline").ok and b.hero.guild == nil, "거절했다")
	local soon = G(pa, "invite", pb.UserId)
	expect(not soon.ok and soon.why == WHY.wait, "거절당한 뒤 바로는 다시 초대하지 못한다")
	a.guildWait = nil
	expect(G(pa, "invite", pb.UserId).ok, "조금 뒤에 다시 초대")
	local acc = G(pb, "accept")
	expect(acc.ok and b.hero.guild == a.hero.guild and b.hero.gname == "달빛단", "받으면 같은 길드")
	expect(acc.view.guild.count == 2 and acc.view.guild.role == "member", "길드원으로 들어왔다")
	expect(GuildServer.sameGuild(pa.UserId, pb.UserId), "같은 길드인지 안다")
	local va = G(pa, "view").view.guild
	expect(va.members[1].here and va.members[2].here and va.members[2].name == b.name, "이 서버에 있는 길드원은 「접속」")
	expect(not G(pb, "accept").ok, "받은 초대가 없으면 받지 못한다")
end

-- 직위 · 공지 · 권한
do
	local keyB = Rank.charKey(pb.UserId, b.cid)
	local keyA = Rank.charKey(pa.UserId, a.cid)
	expect(not G(pb, "notice", "길드원의 공지").ok, "길드원은 공지를 쓰지 못한다")
	expect(not G(pb, "kick", keyA).ok and a.hero.guild ~= nil, "길드원은 내보내지 못한다")
	expect(G(pa, "role", keyB, "officer").ok, "부길드장으로")
	local n = G(pb, "notice", "오늘 밤 아홉 시 보스")
	expect(n.ok and n.view.guild.notice == "오늘 밤 아홉 시 보스", "부길드장은 공지를 쓴다")
	expect(not G(pb, "notice", string.rep("가", RULE.notice + 1)).ok, "공지는 정해 둔 글자 수까지")
	expect(not G(pb, "house").ok, "부길드장은 하우스를 열지 못한다")
	expect(not G(pa, "leave").ok and a.hero.guild ~= nil, "길드장은 길드원이 남아 있으면 나가지 못한다")
end

-- 길드 하우스: 길드장이 값을 내고 연다 → 길드원이 다솜에게서 들어간다 → 문으로 나오면 다솜 곁
do
	expect(not G(pb, "enter").ok and b.scene == "ct", "하우스가 없으면 들어가지 못한다")
	a.hero.money = RULE.house - 1
	local poor = G(pa, "house")
	expect(not poor.ok and poor.why == WHY.money and a.hero.money == RULE.house - 1, "돈이 모자라면 열지 못한다")
	a.hero.money = RULE.house + 7
	local buy = G(pa, "house")
	expect(buy.ok and a.hero.money == 7 and buy.view.guild.house == true, "길드 하우스를 열었다(값을 냈다)")
	expect(not G(pa, "house").ok and a.hero.money == 7, "하우스는 한 번")
	-- 2차(2026-11-24 사용자: "마을이라면 어디서든길드 탭을 통해서 길드하우스에 들어갈수 있어야해"): 마을이면 어디서든 들어간다 · 사냥터에서는 못 들어간다 · 나오면 들어온 자리로
	World.jump(pb, "r1a1")
	local away = G(pb, "enter")
	expect(not away.ok and away.why == WHY.town and b.scene == "r1a1", "사냥터에서는 길드 하우스에 들어가지 못한다 — " .. tostring(away.why))
	World.jump(pb, "town")
	stand(pb, b, b.hero.x + 60, b.hero.y)
	local fromX, fromY = b.hero.x, b.hero.y
	expect(G(pb, "enter").ok, "초승달 마을에서(다솜 앞이 아니어도) 길드 하우스로")
	local again = G(pb, "enter")
	expect(not again.ok and again.why == WHY.inHouse, "하우스 안에서는 다시 들어가지 않는다")
	expect(string.match(b.scene, "^ct_guild#%d+$") ~= nil, "길드만의 방(ct_guild#번호): " .. tostring(b.scene))
	expect(G(pa, "enter").ok and a.scene == b.scene, "같은 길드는 같은 방")
	eq(SCENES.base(b.scene), "ct_guild", "그 방의 장면 = ct_guild")
	local sc = SCENES.scenes.ct_guild
	expect(sc.guild == true and sc.inst == "solo" and sc.rest == true and sc.ret == "ct", "길드 하우스: 쉬는 곳 · 돌아가는 곳 = 은달 항구")
	-- 전용 방(2026-11-24): 몬스터가 없다(사용자: "허수아비 인형도 있으면 안되는거야") · 깃발 둘 + 가구는 처음부터 놓인 장식 — 사는 것이 아니다("가구 구매 이런거 없애고")
	local HALL = Sim.DATA.hall
	expect(#sc.mobs == 0 and sc.dojo ~= true, "길드 하우스에 몬스터 · 수련 인형이 없다")
	expect(Sim.DATA.deco == nil and Sim.txDeco == nil and HALL.dummies == nil, "가구 사기 · 인형의 설계가 없다")
	expect(sc.props ~= false and #sc.back == #HALL.banners + #HALL.furniture and sc.rects.gbanner ~= nil, "놓인 것 = 깃발 둘 + 가구")
	for _, d in HALL.furniture do
		local r = sc.rects[d.id]
		expect(r ~= nil, "가구 " .. d.id .. "의 그림")
		if r then
			expect(d.x - r.w / 2 >= sc.portals[1].x + 10 and d.x + r.w / 2 <= sc.w * 16 and d.y <= sc.spawn.y and d.y - r.h >= 26, ("가구 %s가 방 안 · 문을 가리지 않는다"):format(d.id))
			for _, bx in HALL.banners do
				local bw = sc.rects.gbanner.w
				expect(d.x + r.w / 2 <= bx - bw / 2 or d.x - r.w / 2 >= bx + bw / 2 or d.y - r.h >= HALL.bannerY, ("가구 %s가 깃발과 겹치지 않는다"):format(d.id))
			end
			local clear = d.y - r.h >= HALL.name.y + 9 or d.y <= HALL.name.y or d.x - r.w / 2 >= HALL.name.x + 40 or d.x + r.w / 2 <= HALL.name.x - 40
			expect(clear, ("가구 %s가 길드 이름(가운데 80점)과 겹치지 않는다"):format(d.id))
		end
	end
	expect(World.room(b.scene) ~= nil and #(World.room(b.scene).mobs or {}) == 0, "방에 아무 몬스터도 서 있지 않다")
	-- 2층 건물(2026-12-22 S838 사용자 "길드하우스 공간이 더 넓어야해 / 포탈타면서 약간 건물구조처럼 1,2층있고 막 계단으로 올라가고, 방있고 이런느낌으로" — 공방 tools/build_lune_guild.mjs 4차):
	--  맵 48x24칸(768x384점 · 세로로도 카메라가 따라간다) · 1층 바닥 336 · 2층 바닥 176 · 오른쪽 끝의 계단(아홉 단 — 뛰어서 오르고 걸어서 내려온다) · 간이 포탈 한 쌍(1층 ↔ 2층)
	do
		local P = req("ReplicatedStorage/shared/lune/sim/physics")
		local T, F1, F2 = 16, 336, 176
		expect(sc.w == 48 and sc.h == 24 and sc.tall == true and sc.indoor == true, ("길드 하우스 = 48x24칸의 2층 건물(%dx%d)"):format(sc.w, sc.h))
		expect(#sc.layers == 1 and sc.layers[1].f == 2 and sc.layers[1].w == sc.w * T and sc.layers[1].h == sc.h * T, "건물 그림 = 맵과 같은 크기 · 맵과 같이 움직인다(f 2)")
		local function floorAt(x, y)
			return P.cell(sc, math.floor(x / T), y / T) == "#" and P.cell(sc, math.floor(x / T), y / T - 1) == "."
		end
		expect(sc.spawn.y == F1 and floorAt(sc.spawn.x, F1) and sc.portals[1].y == F1, "들어서는 자리 · 나가는 문 = 1층 바닥")
		local upper, ground = true, true
		for x = 20, 588, 4 do
			upper = upper and floorAt(x, F2)
		end
		for x = 20, 748, 4 do
			ground = ground and (floorAt(x, F1) or x >= 592) -- (계단의 아래는 막혔다)
		end
		expect(upper, "2층 바닥이 왼쪽 벽에서 계단 위(x 592)까지 이어진다 — 전의 한 화면 방에 놓여 있던 의자(x ≤ 384 · y 176)는 그대로 2층 바닥 위")
		expect(ground and floorAt(740, F1), "1층 바닥이 왼쪽 벽에서 계단의 발치까지 이어진다")
		expect(not floorAt(600, F2) and P.cell(sc, 40, 11) == "." and P.cell(sc, 0, 15) == "#" and P.cell(sc, 47, 15) == "#" and P.cell(sc, 20, 1) == "#", "계단 위는 뚫렸다 · 양 끝은 바깥벽 · 맨 위는 천장")
		for i = 1, 9 do
			expect(floorAt(592 + (i - 1) * T + 8, F2 + i * T), ("계단 %d째 단 = 한 칸(윗면 y %d)"):format(i, F2 + i * T))
		end
		-- 걸어서 내려온다(2층 바닥의 끝에서 오른쪽으로 걷기만) · 뛰어서 오른다(1층 계단의 발치에서 왼쪽으로 가며 땅에 닿을 때마다 뛴다) · 한 번에 뛰어서는 못 오른다(층 높이 160 > 두 번 뛰기 98)
		local DT = 1 / 60
		local body = { x = 580, y = F2, vx = 0, vy = 0, ground = true, air = 0 }
		for _ = 1, 5 * 60 do
			P.step(sc, body, { mx = 1, jump = false }, DT)
		end
		expect(body.y == F1 and body.ground == true and body.x >= 736, ("2층에서 계단을 걸어 내려오면 1층 바닥(%d, %d)"):format(body.x, body.y))
		local climb = { x = 744, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		local took = nil
		for i = 1, 20 * 60 do
			P.step(sc, climb, { mx = -1, jump = climb.ground == true }, DT)
			if climb.ground and climb.y == F2 and climb.x < 592 then
				took = i * DT
				break
			end
		end
		expect(took ~= nil and took <= 8, ("1층에서 계단을 뛰어 오르면 2층 바닥(%.1f초 · 지금 %d, %d)"):format(took or -1, climb.x, climb.y))
		local hop = { x = 300, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		local top = F1
		for i = 1, 3 * 60 do
			P.step(sc, hop, { mx = 0, jump = i == 1 or (hop.vy or 0) >= 0 and not hop.ground and (hop.air or 0) < 1 }, DT)
			top = math.min(top, hop.y)
		end
		expect(top > F2 + 20 and hop.y == F1, ("1층에서 뛰어서는 2층에 못 오른다(가장 높이 y %d)"):format(top))
		-- 간이 포탈 한 쌍: 1층 대회당 ↔ 2층 회의실(계단의 반대쪽 끝) · 나가는 문과 떨어져 있다 · 서버가 짝 자리로 옮긴다
		eq(#sc.warps, #HALL.warps, "간이 포탈 = 설계의 한 쌍")
		local up, down = sc.warps[1], sc.warps[2]
		expect(up and down and up.at == down.id and down.at == up.id and up.y == F1 and down.y == F2 and floorAt(up.x, F1) and floorAt(down.x, F2), "간이 포탈: 1층 바닥 ↔ 2층 바닥의 짝")
		expect(math.abs(up.x - sc.portals[1].x) >= 60 and up.x < 592 - 200, "간이 포탈이 나가는 문과 겹치지 않고 계단의 반대쪽에 있다")
		local x0, y0 = b.hero.x, b.hero.y
		stand(pb, b, up.x + 6, up.y)
		handlers.Hop(pb, up.id)
		expect(b.hero.x == down.x and b.hero.y == down.y, ("1층의 간이 포탈 → 2층(%d, %d)"):format(b.hero.x, b.hero.y))
		b.stale = nil
		handlers.Hop(pb, down.id)
		expect(b.hero.x == up.x and b.hero.y == up.y, ("2층의 간이 포탈 → 1층(%d, %d)"):format(b.hero.x, b.hero.y))
		stand(pb, b, x0, y0)
		-- 가구 · 깃발 · 길드 이름이 맵 안 · 벽에 거는 것이 아니면 바닥 위
		for _, d in HALL.furniture do
			expect(d.wall == true or floorAt(d.x, d.y), ("가구 %s가 바닥 위(%d, %d)"):format(d.id, d.x, d.y))
		end
		expect(HALL.name.x - HALL.name.w / 2 >= 16 and HALL.name.x + HALL.name.w / 2 <= 592 and HALL.name.y > F2 + 16 and HALL.name.y < F1 - 22, "길드 이름 = 1층 대회당의 벽(캐릭터의 머리 위)")
	end
	-- 하우스에 내 의자를 놓는다(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘"): 내 의자에 앉은 채 「내 의자 놓기」 → 길드의 문서에 남고, 길드원 누구나 앉는다
	do
		local Chair = req("ReplicatedStorage/shared/lune/sim/chair")
		local ChairOps = req("ServerScriptService/server/lune/modules/chairOps")
		local keyA, keyB = Rank.charKey(pa.UserId, a.cid), Rank.charKey(pb.UserId, b.cid)
		local ONE, BOARD = nil, nil
		for _, q in Chair.DATA.list do
			if #q.seats == 1 and not q.board and not q.comic and not ONE then
				ONE = q.id
			elseif q.board and not BOARD then
				BOARD = q.id
			end
		end
		expect(ONE ~= nil and BOARD ~= nil, "(준비) 자리가 하나인 의자 · 전광판 의자")
		local function fine(what)
			local where = {}
			for _, x in { a, b } do
				where[x.hero.id] = x.scene
			end
			local bad = Chair.check(ChairOps.book, where)
			expect(#bad == 0, what .. ": 의자 자리 표가 맞다 — " .. table.concat(bad, " / "))
		end
		local no = G(pa, "chair")
		expect(not no.ok and no.why == WHY.chairSit and #no.view.guild.chairs == 0, "앉아 있지 않으면 놓지 못한다 — 「길드 하우스에서 먼저 내 의자에 앉는다」")
		a.acct.bm.chairs[ONE], a.acct.bm.chairs[BOARD] = true, true
		stand(pa, a, sc.spawn.x + 40, sc.spawn.y)
		local open = handlers.Cash(pa, "chair", { a = "open", id = ONE, d = -1 })
		expect(open and open.ok, "(준비) 하우스에서 내 의자에 앉는다: " .. tostring(open and open.why))
		local ax0, ay0 = a.hero.x, a.hero.y
		local put = G(pa, "chair")
		expect(put.ok and put.why == Sim.DATA.words.chairPutNote, "「내 의자 놓기」: " .. tostring(put.why))
		local cs = put.view.guild.chairs
		local K = Sim.chairKey(a.hero.guild, keyA)
		expect(#cs == 1 and cs[1].key == K and cs[1].by == keyA and cs[1].id == ONE and cs[1].x == ax0 and cs[1].y == ay0 and cs[1].d == -1 and cs[1].name == a.name, "길드 화면에 놓인 의자(자리 · 보는 쪽 · 놓은 사람)")
		expect(ChairOps.book.chairs[a.hero.id] == nil and ChairOps.whoOf(a) == false, "앉아 있던 내 의자는 접힌다")
		local rec = ChairOps.book.chairs[K]
		expect(rec ~= nil and rec.placed == true and rec.scene == a.scene and rec.x == ax0 and next(rec.seats) == nil, "그 자리에 놓인 의자가 방에 남는다(빈 채)")
		expect(a.acct.bm.chairs[ONE] == true, "의자는 가방에 그대로 있다")
		expect(#G(pb, "view").view.guild.chairs == 1, "다른 길드원의 화면에도 놓인 의자")
		fine("놓은 뒤")
		-- 길드원이 그 의자에 앉는다(주인 자리가 없다 — 첫 자리)
		stand(pb, b, math.floor(Chair.seatPos(rec, 1) + 0.5), ay0)
		local sit = handlers.Cash(pb, "chair", { a = "join", owner = K, seat = 1 })
		expect(sit and sit.ok, "길드원이 놓인 의자에 앉는다: " .. tostring(sit and sit.why))
		local wb = ChairOps.whoOf(b)
		expect(typeof(wb) == "table" and wb.on == K and wb.k == 1, "사람 목록에 「그 의자의 첫 자리」")
		fine("앉은 뒤")
		-- 다른 자리에 다른 의자로 다시 놓으면 갈음한다 · 앉아 있던 사람은 내려온다
		stand(pa, a, sc.spawn.x + 90, sc.spawn.y)
		expect(handlers.Cash(pa, "chair", { a = "open", id = BOARD, d = 1 }).ok, "(준비) 전광판 의자에 앉는다")
		local put2 = G(pa, "chair")
		local cs2 = put2.view.guild.chairs
		expect(put2.ok and #cs2 == 1 and cs2[1].id == BOARD and cs2[1].x == a.hero.x and typeof(cs2[1].info) == "table" and cs2[1].info.lv == a.hero.level, "다시 놓으면 앞의 것을 갈음한다(전광판 = 놓을 때의 레벨)")
		expect(ChairOps.whoOf(b) == false and ChairOps.book.chairs[K].id == BOARD, "앉아 있던 사람은 내려오고 새 의자가 놓인다")
		fine("갈음한 뒤")
		-- 치우기: 놓아 둔 것이 없는 사람 · 남의 것(직위)
		local none = G(pb, "chairOff")
		expect(not none.ok and none.why == WHY.chairNone, "놓아 둔 것이 없으면 치울 것이 없다")
		local deny = G(pb, "chairOff", keyA)
		expect(not deny.ok and deny.why == WHY.noRight and #deny.view.guild.chairs == 1, "부길드장은 길드장의 의자를 치우지 못한다")
		local off = G(pa, "chairOff")
		expect(off.ok and off.why == Sim.DATA.words.chairOffNote and #off.view.guild.chairs == 0 and ChairOps.book.chairs[K] == nil, "「내 의자 치우기」: 문서 · 방에서 사라진다")
		fine("치운 뒤")
		-- 방이 닫혔다 다시 열려도(모두 나갔다 들어온다) 놓인 의자는 남는다
		stand(pa, a, sc.spawn.x + 40, sc.spawn.y)
		expect(handlers.Cash(pa, "chair", { a = "open", id = ONE, d = 1 }).ok and G(pa, "chair").ok, "(준비) 다시 놓는다")
		local roomWas = a.scene
		for _, x in { { pa, a }, { pb, b } } do
			stand(x[1], x[2], sc.portals[1].x, sc.portals[1].y)
			handlers.Travel(x[1], "ct")
		end
		run(1.5)
		World.jump(pb, "town")
		expect(G(pb, "enter").ok, "다시 하우스로")
		local rec2 = ChairOps.book.chairs[K]
		expect(rec2 ~= nil and rec2.scene == b.scene and rec2.id == ONE, "다시 들어온 방에도 놓인 의자가 있다(방 " .. tostring(roomWas) .. " → " .. tostring(b.scene) .. ")")
		fine("다시 들어온 뒤")
		-- 그 의자를 더는 갖고 있지 않으면(경매장에 팔았다) 다음 확인 때 치운다
		a.acct.bm.chairs[ONE] = nil
		a.guildSeen = nil
		GuildServer.tick(a)
		run(0.5)
		expect(#G(pb, "view").view.guild.chairs == 0 and ChairOps.book.chairs[K] == nil, "가지지 않은 의자는 다음 확인 때 치워진다")
		-- 하우스 밖에서는 놓지 못한다
		a.acct.bm.chairs[ONE] = true
		World.jump(pa, "town")
		stand(pa, a, a.hero.x + 30, a.hero.y)
		if handlers.Cash(pa, "chair", { a = "open", id = ONE, d = 1 }).ok then
			local out = G(pa, "chair")
			expect(not out.ok and out.why == WHY.chairSit, "하우스 밖에서 편 의자는 놓지 못한다")
			handlers.Cash(pa, "chair", { a = "stand" })
		end
		-- (아래 구간이 기대하는 자리로: 둘 다 하우스 안 — a는 은달 항구의 다솜 곁에서 들어온다)
		World.jump(pa, "ct")
		stand(pa, a, clerk.x - 20, clerk.y)
		expect(G(pa, "enter").ok and a.scene == b.scene, "(되돌림) 둘 다 하우스 안")
		World.jump(pb, "town")
		stand(pb, b, fromX, fromY)
		expect(G(pb, "enter").ok and a.scene == b.scene, "(되돌림) 초승달 마을에서 들어온 사람")
	end
	do
		local no = G(pa, "deco", "planter")
		expect(no == nil or no.ok ~= true, "가구를 사는 요청은 없다")
	end
	-- 문으로 나온다: 들어온 자리로(초승달 마을의 그 자리) · 은달 항구에서 들어온 사람은 은달 항구의 그 자리로
	stand(pb, b, sc.portals[1].x, sc.portals[1].y)
	handlers.Travel(pb, "ct")
	eq(b.scene, "town", "문으로 나오면 들어온 마을")
	expect(math.abs(b.hero.x - fromX) <= 1 and math.abs(b.hero.y - fromY) <= 1, "들어온 자리에 선다")
	local ax = clerk.x - 20
	stand(pa, a, sc.portals[1].x, sc.portals[1].y)
	handlers.Travel(pa, "ct")
	eq(a.scene, "ct", "은달 항구에서 들어온 사람은 은달 항구로")
	expect(math.abs(a.hero.x - ax) <= 1, "다솜 앞 그 자리")
end

-- 내보내기: 하우스 안에 있던 사람은 밖으로 · 이름표가 지워진다
do
	local keyB = Rank.charKey(pb.UserId, b.cid)
	atClerk(pb, b)
	expect(G(pb, "enter").ok, "다시 하우스로")
	-- (S831) 내보내면 그 사람이 놓아 둔 의자도 같이 빠진다
	do
		local Chair = req("ReplicatedStorage/shared/lune/sim/chair")
		local ONE = nil
		for _, q in Chair.DATA.list do
			if #q.seats == 1 and not q.board and not q.comic and not ONE then
				ONE = q.id
			end
		end
		b.acct.bm.chairs[ONE] = true
		local hsc = SCENES.scenes.ct_guild
		stand(pb, b, hsc.spawn.x + 60, hsc.spawn.y)
		expect(handlers.Cash(pb, "chair", { a = "open", id = ONE, d = 1 }).ok and G(pb, "chair").ok, "(준비) 부길드장이 의자를 놓는다")
		eq(#G(pa, "view").view.guild.chairs, 1, "(준비) 놓인 의자 하나")
	end
	table.clear(sent)
	expect(G(pa, "kick", keyB).ok, "길드장이 부길드장을 내보냈다")
	eq(#G(pa, "view").view.guild.chairs, 0, "내보낸 사람이 놓아 둔 의자도 같이 빠진다")
	expect(req("ServerScriptService/server/lune/modules/chairOps").book.chairs[Sim.chairKey(a.hero.guild, keyB)] == nil, "방에서도 사라진다")
	expect(b.hero.guild == nil and b.hero.gname == nil, "내보내진 사람의 길드가 지워졌다")
	eq(b.scene, "ct", "하우스 안에 있었으면 밖으로")
	expect(#got("ItemDone", pb) >= 1, "내보내졌다는 알림")
	expect(not GuildServer.sameGuild(pa.UserId, pb.UserId), "이제 같은 길드가 아니다")
	expect(not G(pb, "enter").ok, "길드가 없으면 하우스에 들어가지 못한다")
end

-- 저장했다가 되살려도 길드가 남는다 · 문서에 없는 길드는 맞춰 볼 때 지워진다
do
	local back = Hero.unpack(a.hero.id, Hero.pack(a.hero))
	expect(back.guild == a.hero.guild and back.gname == "달빛단", "저장한 길드가 되살아난다")
	local old = Hero.pack(a.hero)
	old.guild, old.gname = nil, nil
	expect(Hero.unpack(a.hero.id, old).guild == nil, "길드가 생기기 전의 저장 = 길드 없음")
	b.hero.guild, b.hero.gname = "없는길드", "유령"
	b.guildSeen = nil
	run(2.5)
	expect(b.hero.guild == nil, "문서에 없는 길드는 맞춰 볼 때 지워진다")
end

-- 길드장 넘기기 → 나가기 → 혼자 남은 길드장이 나가면 해체 · 이름을 다시 쓸 수 있다
do
	a.guildWait = nil
	b.hero.gout = nil -- (길드를 나온 뒤 24시간은 다시 가입하지 못한다 — 2026-11-24 밤 · 그것은 시험 207이 본다. 여기서는 그 기다림을 지우고 넘기기 · 해체를 본다)
	expect(G(pa, "invite", pb.UserId).ok and G(pb, "accept").ok, "다시 들어왔다")
	local keyB = Rank.charKey(pb.UserId, b.cid)
	expect(G(pa, "master", keyB).ok, "길드장을 넘겼다")
	expect(G(pb, "view").view.guild.role == "master" and G(pa, "view").view.guild.role == "officer", "넘긴 사람은 부길드장")
	-- 관리자가 길드장을 옮긴다(S657 사용자 "길드닉 받고 길드장이 될 캐릭터의 닉네임을 받아야지" — 관리 창 「정지」 탭 「길드장 옮기기」 → World onAdmin guildMaster → Guild.adminMaster(길드 이름, 닉네임, 되돌리기))
	local okQ, msgQ = GuildServer.adminMaster("달빛단", "", false)
	expect(okQ and msgQ == ("「달빛단」 지금 길드장 %s · 전 길드장(기록) %s"):format(b.name, a.name), "관리자: 닉네임을 비우면 지금 · 전 길드장만 — " .. tostring(msgQ))
	expect(G(pb, "view").view.guild.role == "master", "관리자: 비운 닉네임은 바꾸지 않는다")
	local okM, msgM = GuildServer.adminMaster("달빛단", a.name, false)
	expect(okM and msgM == ("「달빛단」 길드장 %s → %s(%s: 길드원)"):format(b.name, a.name, b.name), "관리자: 길드장을 옮겼다 — " .. tostring(msgM))
	expect(G(pa, "view").view.guild.role == "master" and G(pb, "view").view.guild.role == "member", "관리자: a = 길드장 · b = 길드원")
	local okM2, msgM2 = GuildServer.adminMaster("달빛단", a.name, false)
	expect(not okM2 and msgM2 == "이미 「달빛단」의 길드장이다", "관리자: 이미 길드장 — " .. tostring(msgM2))
	local okM3, msgM3 = GuildServer.adminMaster("없는길드", a.name, false)
	expect(not okM3 and msgM3 == "「없는길드」 길드가 없다", "관리자: 없는 길드 — " .. tostring(msgM3))
	local okM4, msgM4 = GuildServer.adminMaster("달빛단", "아무도아님", false)
	expect(not okM4 and msgM4 == "「달빛단」에 「아무도아님」 길드원이 없다", "관리자: 그 길드의 길드원이 아니면 하지 않는다 — " .. tostring(msgM4))
	local okM5, msgM5 = GuildServer.adminMaster("", a.name, false)
	expect(not okM5 and msgM5 == "길드 이름을 적어 주세요", "관리자: 길드 이름이 비었다")
	--  되돌리기: 기록의 전 길드장(b)에게 · 지금 길드장(a)은 길드장이 되기 전의 직위(부길드장)로
	local okB, msgB = GuildServer.adminMaster("달빛단", nil, true)
	expect(okB and msgB == ("「달빛단」 길드장 %s → %s(%s: 부길드장)"):format(a.name, b.name, a.name), "관리자: 되돌렸다 — " .. tostring(msgB))
	expect(G(pb, "view").view.guild.role == "master" and G(pa, "view").view.guild.role == "officer", "관리자: b = 길드장 · a = 다시 부길드장(아래의 넘기기 · 해체를 그대로 본다)")
	expect(G(pa, "leave").ok and a.hero.guild == nil, "부길드장이 나갔다")
	local last = G(pb, "leave")
	expect(last.ok and b.hero.guild == nil, "혼자 남은 길드장이 나갔다(해체)")
	atClerk(pa, a)
	a.hero.money = 5000000
	expect(G(pa, "create", "달빛단").ok, "해체된 길드의 이름을 다시 쓸 수 있다")
	-- 캐릭터를 지우면 길드에서도 빠진다(길드장이 혼자였으면 해체)
	local id = a.hero.guild
	GuildServer.charDeleted(pa.UserId, a.cid, id)
	a.hero.guild, a.hero.gname = nil, nil
	atClerk(pb, b)
	b.hero.money = 5000000
	expect(G(pb, "create", "달빛단").ok, "지운 캐릭터가 혼자 있던 길드는 해체된다(이름이 풀린다)")
end

-- guild names are unique (2026-11-24 user: the same guild name must not exist twice): the name ledger key is the lower-cased name, so letter case does not make a new name
do
	expect(G(pb, "leave").ok and b.hero.guild == nil, "names: b left (alone master = disbanded)")
	atClerk(pa, a)
	atClerk(pb, b)
	a.hero.guild, a.hero.gname = nil, nil
	a.hero.money, b.hero.money = 5000000, 5000000
	local first = G(pa, "create", "Halo")
	expect(first.ok and a.hero.gname == "Halo", "names: first guild takes the name - " .. tostring(first.why))
	for _, same in { "Halo", "halo", "HALO", "hALo" } do
		local dup = G(pb, "create", same)
		expect(not dup.ok and dup.why == WHY.taken and b.hero.guild == nil and b.hero.money == 5000000, "names: " .. same .. " is taken (money untouched)")
	end
	local other = G(pb, "create", "Halo2")
	expect(other.ok and b.hero.gname == "Halo2", "names: a different name is fine - " .. tostring(other.why))
	expect(G(pa, "leave").ok and a.hero.guild == nil, "names: a left again (the checks below expect only b in a guild)")
	local back = G(pa, "create", "halo")
	expect(back.ok, "names: a disbanded guild frees its name - " .. tostring(back.why))
	expect(G(pa, "leave").ok and a.hero.guild == nil, "names: and left")
end

-- 묻는 상자의 글 · 까닭의 글이 설계에 있다
for _, k in { "taken", "gone", "noRight", "full", "masterStay", "houseHave", "level", "money", "have", "none", "far", "busy", "fail", "here", "inGuild", "asked", "lowLv", "noAsk", "noHouse", "long", "name", "wait", "town", "inHouse" } do
	expect(typeof(WHY[k]) == "string" and WHY[k] ~= "", "까닭의 글 " .. k)
end

-- ---- chat: guild channel (2026-11-24) — server/lune/modules/chat.luau ----
--  everyone is in the channel, but a message is delivered only to people of the same guild on this server (and always to the sender)
do
	local made = {}
	local general = { Name = "RBXGeneral" }
	local folder = {
		WaitForChild = function(_, name)
			return if name == "RBXGeneral" then general else nil
		end,
	}
	SERVICE("TextChatService", {
		WaitForChild = function(_, name)
			return if name == "TextChannels" then folder else nil
		end,
	})
	local before = #CREATED
	local ChatServer = req("ServerScriptService/server/lune/modules/chat")
	ChatServer.start({
		sceneOf = function() return "ct" end,
		sameParty = function() return false end,
	})
	for i = before + 1, #CREATED do
		if CREATED[i].ClassName == "TextChannel" then
			made[CREATED[i].Name] = CREATED[i]
		end
	end
	local CU = req("ReplicatedStorage/shared/lune/data/ui.generated").chatUi
	local gch, pch = made[CU.guild.channel], made[CU.party.channel]
	expect(gch ~= nil and pch ~= nil and gch ~= pch, "chat: the server makes the party channel and the guild channel")
	expect(gch ~= nil and gch.Parent == folder and typeof(gch.ShouldDeliverCallback) == "function", "chat: the guild channel sits in TextChannels with a delivery rule")
	expect(typeof(general.ShouldDeliverCallback) == "function", "chat: the general channel keeps its rule")
	if gch then
		local deliver = gch.ShouldDeliverCallback
		local function msg(uid)
			return { TextSource = { UserId = uid } }
		end
		-- b has a guild (made above) · a has none
		expect(b.hero.guild ~= nil and a.hero.guild == nil, "chat: b is in a guild, a is not")
		expect(deliver(msg(pb.UserId), { UserId = pb.UserId }) == true, "chat: my own guild message always reaches me")
		expect(deliver(msg(pa.UserId), { UserId = pa.UserId }) == true, "chat: without a guild my message reaches only me")
		expect(deliver(msg(pb.UserId), { UserId = pa.UserId }) == false, "chat: a guild message does not reach a person without a guild")
		expect(deliver(msg(pa.UserId), { UserId = pb.UserId }) == false, "chat: a person without a guild cannot write into a guild")
		a.hero.guild = b.hero.guild
		expect(deliver(msg(pb.UserId), { UserId = pa.UserId }) == true and deliver(msg(pa.UserId), { UserId = pb.UserId }) == true, "chat: same guild = delivered both ways")
		a.hero.guild = "g_other"
		expect(deliver(msg(pb.UserId), { UserId = pa.UserId }) == false, "chat: another guild = not delivered")
		a.hero.guild = nil
		expect(deliver({ TextSource = nil }, { UserId = pa.UserId }) == false, "chat: a message without a sender is not delivered")
		expect(deliver(msg(999999), { UserId = pa.UserId }) == false, "chat: an unknown sender is not delivered")
		-- the party channel is untouched by guilds
		a.hero.guild = b.hero.guild
		expect(pch.ShouldDeliverCallback(msg(pb.UserId), { UserId = pa.UserId }) == false, "chat: same guild does not open the party channel")
		a.hero.guild = nil
	end
end

-- 이름 중복 확인 · 길드 찾기 · 가입 신청(2026-11-25 사용자: "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게" · "메이플처럼 … 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입이 되는 형식")
do
	local Guild = req("ServerScriptService/server/lune/modules/guild")
	Guild.noGap = true
	local pc, c = join(18403, "신청하는이", "riven")
	local pd, d = join(18404, "길드장둘", "axion")
	c.hero.level, d.hero.level = 40, 40
	d.hero.money = 5000000
	atClerk(pd, d)
	-- 확인하지 않은 이름으로는 만들지 못한다 · 확인을 통과한 이름만
	local raw = handlers.Guild(pd, "create", "신청길드")
	expect(not raw.ok and raw.why == WHY.needCheck and d.hero.money == 5000000, "apply: no create without the name check - " .. tostring(raw.why))
	local ck = handlers.Guild(pd, "check", "신청길드")
	expect(ck.ok and ck.view.checked == "신청길드", "apply: the checked name comes back to the window")
	local other = handlers.Guild(pd, "create", "다른길드")
	expect(not other.ok and other.why == WHY.needCheck, "apply: a different name than the checked one is refused")
	handlers.Guild(pd, "check", "신청길드")
	expect(handlers.Guild(pd, "create", "신청길드").ok and d.hero.gname == "신청길드", "apply: the checked name makes the guild")
	expect(not handlers.Guild(pc, "check", "신청길드").ok, "apply: a taken name does not pass the check")
	-- 운영자 사칭(닉네임과 같은 셈 — Account.nameOk)
	local Account = req("ReplicatedStorage/shared/lune/sim/account")
	for _, bad in { "운영자", "GM길드", "관리자단" } do
		if not Account.nameOk(bad) then
			expect(not handlers.Guild(pc, "check", bad).ok, "apply: staff-like name refused like nicknames - " .. bad)
		end
	end
	-- 찾기
	local nf = handlers.Guild(pc, "find", "없는길드이름")
	expect(not nf.ok and nf.why == WHY.notFound, "apply: unknown guild")
	local f = handlers.Guild(pc, "find", "신청길드")
	local card = f.view.found
	expect(f.ok and card and card.name == "신청길드" and card.n == 1 and card.master == d.name, "apply: found guild card")
	-- 신청 → 길드장의 화면 → 거절 → 신청한 쪽이 안다
	-- (2026-12-11 S722) 레벨이 모자란 가입 신청: 만들기의 글(「Lv.30부터 길드를 만든다」)이 아니라 신청의 글
	local keepLv = c.hero.level
	c.hero.level = RULE.from - 1
	local low = handlers.Guild(pc, "apply", card.gid)
	eq(low.why, ("Lv.%d부터 신청한다"):format(RULE.from), "apply: low level reason")
	c.hero.level = keepLv
	local ap = handlers.Guild(pc, "apply", card.gid)
	expect(ap.ok and c.hero.gapply ~= nil and ap.view.apply and ap.view.apply.name == "신청길드", "apply: sent - " .. tostring(ap.why))
	expect(not handlers.Guild(pc, "apply", card.gid).ok, "apply: not twice to the same guild")
	local apps = handlers.Guild(pd, "view").view.apps
	expect(apps and #apps == 1 and apps[1].name == c.name, "apply: the master sees it")
	expect(handlers.Guild(pd, "reject", apps[1].key).ok, "apply: rejected")
	handlers.Guild(pc, "view")
	expect(c.hero.gapply == nil and c.hero.guild == nil, "apply: the applicant learns it was rejected")
	-- 다시 신청 → 받기 → 신청한 사람이 길드에(그 사람의 서버가 확인할 때)
	expect(handlers.Guild(pc, "apply", card.gid).ok, "apply: again")
	apps = handlers.Guild(pd, "view").view.apps
	local okj = handlers.Guild(pd, "approve", apps[1].key)
	expect(okj.ok and okj.view.guild.count == 2, "apply: approved - " .. tostring(okj.why))
	expect(#handlers.Guild(pd, "view").view.apps == 0, "apply: the list is empty after approving")
	handlers.Guild(pc, "view")
	expect(c.hero.guild == d.hero.guild and c.hero.gname == "신청길드" and c.hero.gapply == nil, "apply: the applicant is in the guild")
	-- 신청은 거둘 수 있다 · 다른 길드에 신청하면 앞의 것이 지워진다
	local pe, e = join(18405, "또신청이", "reaper")
	e.hero.level = 40
	expect(handlers.Guild(pe, "apply", card.gid).ok and #handlers.Guild(pd, "view").view.apps == 1, "apply: e applies")
	expect(handlers.Guild(pe, "unapply").ok and e.hero.gapply == nil and #handlers.Guild(pd, "view").view.apps == 0, "apply: withdrawn")
	-- 받을 수 있는 직위가 아니면 받지 못한다
	expect(handlers.Guild(pe, "apply", card.gid).ok, "apply: e applies again")
	local key = handlers.Guild(pd, "view").view.apps[1].key
	expect(not handlers.Guild(pc, "approve", key).ok, "apply: a plain member cannot approve")
	-- 저장된 캐릭터에 신청이 남는다
	local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
	local back = Hero.unpack(e.hero.id, Hero.pack(e.hero))
	expect(back.gapply and back.gapply.g == card.gid and back.gapply.n == "신청길드", "apply: the application is saved with the character")
	Guild.noGap = false
end

-- 길드 찾기의 목록 「추천 길드」 · 이름의 토막으로 찾기 · 길드 보스 순위 · 신청자 프로필(2026-11-30 — 디스코드 「길드 추천」의 의견 → 사용자 "이 스크린샷 의견 반영해주고")
do
	local Guild = req("ServerScriptService/server/lune/modules/guild")
	local War = req("ServerScriptService/server/lune/modules/guildWar")
	local GW = req("ReplicatedStorage/shared/lune/sim/guildWar")
	Guild.noGap = true
	local DIR = RULE.dir
	expect(typeof(DIR) == "table" and DIR.show >= 5 and DIR.live > DIR.keep, "list: the rule numbers are exported")
	local pf, f = join(18406, "구경하는이", "salamander")
	f.hero.level = 40
	-- ① 길드가 없는 사람의 창에 지금 있는 길드들이 줄로 온다(이름 · 길드원 수 · 정원 · 보스 순위)
	local v = handlers.Guild(pf, "view").view
	expect(v.list and typeof(v.list.rows) == "table" and v.list.found == false, "list: a player without a guild gets the list")
	local row = nil
	for _, r in (v.list and v.list.rows) or {} do
		if r.name == "신청길드" then
			row = r
		end
	end
	expect(row ~= nil and row.n == 2 and row.max == RULE.max and row.rank == false, "list: the guild made above is listed with its member count - " .. tostring(row and row.n))
	local stored = Guild.memory[Guild.raw.dirKey]
	expect(stored and stored.list and row and stored.list[row.gid] and stored.list[row.gid].n == "신청길드" and stored.list[row.gid].c == 2, "list: one document holds a line per guild")
	-- 같은 사람 · 같은 때에는 차례가 같다(볼 때마다 줄이 뛰지 않는다)
	local v2 = handlers.Guild(pf, "view").view
	local same = #v2.list.rows == #v.list.rows
	for i, r in v.list.rows do
		same = same and v2.list.rows[i] and v2.list.rows[i].gid == r.gid
	end
	expect(same, "list: the order is stable between two views")
	-- ② 이름의 토막으로 찾기 · 딱 맞는 이름이면 카드도 · 빈 글이면 추천으로 돌아간다
	local part = handlers.Guild(pf, "find", "신청")
	expect(part.ok and part.view.list.found == true and part.view.found == false, "find: a part of the name filters the list (no exact card) - " .. tostring(part.why))
	local all = #part.view.list.rows >= 1
	for _, r in part.view.list.rows do
		all = all and string.find(r.name, "신청", 1, true) ~= nil
	end
	expect(all, "find: every listed guild contains the part")
	local exact = handlers.Guild(pf, "find", "신청길드")
	expect(exact.ok and exact.view.found and exact.view.found.name == "신청길드" and exact.view.found.rank == false and exact.view.list.found == true, "find: the exact name also gives the card")
	local cleared = handlers.Guild(pf, "find", "")
	expect(cleared.ok and cleared.view.found == false and cleared.view.list.found == false, "find: an empty text goes back to the recommended list")
	local nf = handlers.Guild(pf, "find", "없는토막zz")
	expect(not nf.ok and nf.why == WHY.notFound and nf.view.list.found == false, "find: nothing contains it")
	-- ③ 길드 보스 순위: 이번 주의 판에 든 길드의 줄 · 카드에 순위
	War.reset()
	local week = GW.weekOf(War.clock())
	War.memRank[week] = { other_1 = 900, [row.gid] = 500 }
	local ranked = handlers.Guild(pf, "view").view
	local rr = nil
	for _, r in ranked.list.rows do
		if r.gid == row.gid then
			rr = r
		end
	end
	expect(rr ~= nil and rr.rank == 2, "rank: the list row shows the guild boss rank - " .. tostring(rr and rr.rank))
	expect(handlers.Guild(pf, "find", "신청길드").view.found.rank == 2, "rank: the found card shows it too")
	handlers.Guild(pf, "find", "")
	War.reset()
	-- ④ 신청자 프로필: 줄에서 바로 신청 → 받는 쪽이 직업 · 레벨 · 전투력을 본다 · 전투력이 없는 옛 신청도 깨지지 않는다
	local pm, m = join(18411, "프로필길드장", "mooni")
	m.hero.level, m.hero.money = 40, 5000000
	atClerk(pm, m)
	handlers.Guild(pm, "check", "프로필길드")
	expect(handlers.Guild(pm, "create", "프로필길드").ok, "profile: a guild to apply to")
	expect(handlers.Guild(pm, "view").view.list == nil, "list: a player in a guild does not get the list")
	local pgid = m.hero.guild
	local ap = handlers.Guild(pf, "apply", pgid)
	expect(ap.ok and f.hero.gapply and f.hero.gapply.g == pgid, "profile: applied from the list - " .. tostring(ap.why))
	local mem = Guild.memory["a_" .. pgid]
	local mine = nil
	for _, e in mem.list do
		if e.n == f.name then
			mine = e
		end
	end
	expect(mine ~= nil and mine.c == "salamander" and mine.l == 40 and typeof(mine.p) == "number" and mine.p > 0, "profile: class, level and power are stored with the application")
	mem.list["old_1"] = { u = 1, n = "옛신청", c = "riven", l = 33, at = mine.at } -- (전투력이 없던 때의 신청)
	local seen = handlers.Guild(pm, "view").view
	local got1, got2 = nil, nil
	for _, e in seen.apps or {} do
		if e.name == f.name then
			got1 = e
		elseif e.name == "옛신청" then
			got2 = e
		end
	end
	expect(got1 ~= nil and got1.class == "salamander" and got1.level == 40 and typeof(got1.power) == "number" and got1.power > 0, "profile: the master sees class, level and power")
	expect(got2 ~= nil and got2.class == "riven" and got2.level == 33 and got2.power == false, "profile: an old application without power still shows (power = false)")
	local applied = handlers.Guild(pf, "view").view
	expect(applied.apply and applied.apply.gid == pgid, "profile: the applicant's view names the guild applied to (the list marks that row)")
	expect(handlers.Guild(pf, "unapply").ok, "profile: withdrawn")
	-- ⑤ 차례 · 쉬는 길드 · 줄 수: 자리가 남은 길드가 먼저 · live초 동안 아무도 보지 않은 길드는 뺀다 · show줄까지
	stored = Guild.memory[Guild.raw.dirKey] -- (줄을 적을 때마다 문서가 새 표로 바뀐다 — 지금의 것을 다시 잡는다)
	local base = stored.list[row.gid].at
	stored.list.full_1 = { n = "가득찬길드", c = RULE.max, m = "길드장", at = base }
	stored.list.dead_1 = { n = "쉬는길드", c = 3, m = "길드장", at = base - DIR.live - 100 }
	for i = 1, DIR.show + 6 do
		stored.list["open_" .. i] = { n = "열린길드" .. i, c = 1 + i % 5, m = "길드장", at = base }
	end
	Guild.raw.dirDrop()
	local big = handlers.Guild(pf, "view").view.list.rows
	eq(#big, DIR.show, "order: at most show rows")
	local fullSeen, deadSeen = false, false
	for _, r in big do
		fullSeen = fullSeen or r.n >= r.max
		deadSeen = deadSeen or r.gid == "dead_1"
	end
	expect(not fullSeen, "order: open guilds fill the list before a full one")
	expect(not deadSeen, "order: a guild nobody has seen for live seconds is not listed")
	local partRows = handlers.Guild(pf, "find", "가득").view.list.rows
	expect(#partRows == 1 and partRows[1].gid == "full_1" and partRows[1].n == RULE.max, "order: a full guild can still be found by name")
	handlers.Guild(pf, "find", "")
	-- 다른 사람은 다른 차례(섞는 수가 사람마다 다르다) — 줄의 모음은 같아도 차례가 달라질 수 있다: 적어도 한 사람은 첫 줄이 다르다
	local firsts = {}
	for _, uid in { 18406, 18407, 18408, 18409 } do
		local px = if uid == 18406 then pf else (join(uid, "구경" .. uid, "axion"))
		World.session(px).hero.level = 40
		firsts[handlers.Guild(px, "view").view.list.rows[1].gid] = true
	end
	local kinds = 0
	for _ in firsts do
		kinds += 1
	end
	expect(kinds >= 2, "order: different players see a different first row")
	for i = 1, DIR.show + 6 do
		stored.list["open_" .. i] = nil
	end
	stored.list.full_1, stored.list.dead_1 = nil, nil
	Guild.raw.dirDrop()
	-- ⑥ 해체하면 줄이 지워진다
	local pg, g = join(18410, "혼자길드장", "reaper")
	g.hero.level, g.hero.money = 40, 5000000
	atClerk(pg, g)
	handlers.Guild(pg, "check", "잠깐길드")
	expect(handlers.Guild(pg, "create", "잠깐길드").ok, "disband: made")
	local gid = g.hero.guild
	expect(Guild.memory[Guild.raw.dirKey].list[gid] ~= nil and Guild.memory[Guild.raw.dirKey].list[gid].c == 1, "disband: listed after making")
	expect(handlers.Guild(pg, "leave").ok and g.hero.guild == nil, "disband: the lone master leaves")
	expect(Guild.memory[Guild.raw.dirKey].list[gid] == nil, "disband: the line is removed")
	Guild.noGap = false
end
