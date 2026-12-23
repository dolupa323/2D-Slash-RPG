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
	-- 벽지(2026-12-23 S848 디스코드 제안): 길드장 · 부길드장만 · 있는 것만 · 하우스가 있을 때만
	do
		eq(Sim.wallOf(h1), "stone", "처음은 돌벽(원래 그림)")
		eq(Sim.wallOf({ wall = "없는것" }), "stone", "모르는 벽지는 돌벽")
		local w1, okW = Sim.txWall(h1, A, "night")
		expect(okW and Sim.wallOf(w1) == "night" and h1.wall == nil, "길드장이 바꾼다(받은 문서는 그대로)")
		local w2, okO = Sim.txWall(w1, B, "rose")
		expect(okO and Sim.wallOf(w2) == "rose", "부길드장이 바꾼다")
		local w3, okM, whyM = Sim.txWall(w1, C, "rose")
		expect(w3 == nil and not okM and whyM == Sim.DATA.words.wallWho, "길드원은 바꾸지 못한다 — " .. tostring(whyM))
		expect(select(2, Sim.txWall(w1, A, "gold")) == false and select(2, Sim.txWall(w1, A, 5)) == false and select(2, Sim.txWall(w1, A, nil)) == false, "없는 벽지는 받지 않는다")
		expect(Sim.txWall(w1, A, "night") == nil and select(2, Sim.txWall(w1, A, "night")) == true, "같은 벽지면 쓰지 않는다")
		expect(select(2, Sim.txWall(d4, A, "night")) == false, "하우스가 없으면 바꾸지 못한다")
		expect(Sim.view(w1, C, {}).wall == "night" and Sim.view(w1, C, {}).wallCan == false and Sim.view(w1, B, {}).wallCan == true, "화면에 보내는 꼴")
		local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
		for _, w in Sim.WALLS do
			expect((ASSETS["wall_ct_" .. w.id .. ".png"] ~= nil) == (w.id ~= "stone"), "벽지마다 그림이 있다(돌벽 = 원래 그림) " .. w.id)
		end
	end
	-- 길드 하우스의 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘") · 하우스 꾸미기(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게"):
	--  한 사람이 RULE.chairPer개 · 하우스에 RULE.chairMax개 · 같은 의자는 가진 수만큼 · 놓은 것은 옮기고(번호) 치운다 · 빠진 사람의 것은 같이 빠진다
	do
		local c = { id = "chair_a", x = 100, y = 176, d = 1 }
		eq(RULE.chairPer, 10, "한 사람이 놓는 의자 = 10개(공방 GUILD.rule.chairPer — 3 → 10 · 2026-12-23 S848)")
		eq(RULE.chairMax, 30, "하우스 전체는 그대로 30개")
		RULE.chairPer = 3 -- (아래의 셈은 셋일 때로 본다 — 끝에서 되돌린다)
		local _, okNo, whyNo = Sim.txChair(d4, B, c, 400)
		expect(not okNo and whyNo == WHY.noHouse, "하우스가 없으면 놓지 못한다")
		local p1, okP, whyP = Sim.txChair(h1, B, c, 400)
		expect(okP and whyP == nil and #Sim.chairs(p1) == 1 and Sim.chairs(p1)[1].k == B and Sim.chairs(p1)[1].n == 1 and Sim.chairs(p1)[1].t == 400 and p1.chairSeq == 1 and h1.chairs == nil, "길드원이 의자를 놓는다(번호 1 · 받은 문서는 그대로)")
		local p2, okP2 = Sim.txChair(p1, B, { id = "chair_b", x = 50, y = 176, d = -1, lv = 30, cp = 1234 }, 401)
		expect(okP2 and #Sim.chairs(p2) == 2 and Sim.chairs(p2)[2].id == "chair_b" and Sim.chairs(p2)[2].n == 2 and Sim.chairs(p2)[1].id == "chair_a" and #Sim.chairs(p1) == 1, "다른 의자를 하나 더 놓는다(앞의 것은 그대로 — 갈음하지 않는다)")
		local _, okSame, whySame = Sim.txChair(p2, B, { id = "chair_a", x = 70, y = 176, d = 1 }, 402)
		expect(not okSame and whySame == WHY.chairSame, "같은 의자는 가진 수(하나)만큼만")
		-- 의자는 계정의 것: 같은 계정의 다른 캐릭터(c2_2)가 그 의자를 또 놓지 못한다 · 번호가 비슷한 다른 계정(c22_1)은 놓는다 · 제 다른 의자는 놓는다
		do
			local alt = table.clone(p2)
			alt.members = table.clone(p2.members)
			alt.members["c2_2"] = table.clone(p2.members[B])
			alt.members["c22_1"] = table.clone(p2.members[B])
			local _, okAlt, whyAlt = Sim.txChair(alt, "c2_2", { id = "chair_a", x = 70, y = 176, d = 1 }, 402)
			expect(not okAlt and whyAlt == WHY.chairSame, "같은 계정의 다른 캐릭터가 같은 의자를 또 놓지 못한다 — " .. tostring(whyAlt))
			local alt2, okAlt2 = Sim.txChair(alt, "c2_2", { id = "chair_a", x = 70, y = 176, d = 1 }, 402, 2)
			expect(okAlt2 and #Sim.chairs(alt2) == 3 and Sim.chairs(alt2)[3].k == "c2_2", "둘 가졌으면 다른 캐릭터가 둘째를 놓는다")
			local alt3, okAlt3 = Sim.txChair(alt, "c2_2", { id = "chair_c", x = 70, y = 176, d = 1 }, 402)
			expect(okAlt3 and #Sim.chairs(alt3) == 3, "다른 캐릭터는 제 몫(chairPer)으로 다른 의자를 놓는다")
			local other, okOther = Sim.txChair(alt, "c22_1", { id = "chair_a", x = 70, y = 176, d = 1 }, 402)
			expect(okOther and #Sim.chairs(other) == 3, "다른 계정(c22 — 앞머리가 비슷할 뿐)은 제 의자를 놓는다")
		end
		local twice, okTwice = Sim.txChair(p2, B, { id = "chair_a", x = 70, y = 176, d = 1 }, 402, 2)
		expect(okTwice and #Sim.chairs(twice) == 3 and Sim.chairs(twice)[3].n == 3, "같은 의자를 둘 가졌으면 둘 놓는다")
		local _, okPer, whyPer = Sim.txChair(twice, B, { id = "chair_c", x = 90, y = 176, d = 1 }, 403)
		expect(not okPer and whyPer == WHY.chairPer, "한 사람이 chairPer개를 넘겨 놓지 못한다")
		-- 옮기기: 내 의자의 번호 → 자리 · 보는 쪽만 바뀐다(의자 · 번호 · 놓은 때는 그대로)
		local mv, okMv, whyMv = Sim.txChair(p2, B, { n = 1, x = 300, y = 336, d = -1 }, 404)
		local m1 = okMv and Sim.chairs(mv)[1]
		expect(okMv and whyMv == "moved" and #Sim.chairs(mv) == 2 and m1.n == 1 and m1.id == "chair_a" and m1.x == 300 and m1.y == 336 and m1.d == -1 and m1.t == 400 and Sim.chairs(p2)[1].x == 100, "옮기기: 자리 · 보는 쪽만 바뀐다(받은 문서는 그대로)")
		local mvB = Sim.txChair(p2, B, { n = 2, x = 310, y = 336, d = 1 }, 404)
		expect(Sim.chairs(mvB)[2].lv == 30 and Sim.chairs(mvB)[2].cp == 1234, "옮겨도 전광판의 값은 남는다")
		local _, okMv2, whyMv2 = Sim.txChair(p2, A, { n = 1, x = 300, y = 336, d = 1 }, 404)
		expect(not okMv2 and whyMv2 == WHY.chairNone, "남의 의자는 옮기지 못한다(내 것 가운데 그 번호가 없다)")
		local _, okMv3, whyMv3 = Sim.txChair(p2, B, { n = 1, x = 0 / 0, y = 336, d = 1 }, 404)
		expect(not okMv3 and whyMv3 == WHY.chairSpot, "꼴이 틀린 자리로는 옮기지 못한다")
		local p3 = Sim.txChair(p2, A, c, 402)
		eq(#Sim.chairs(p3), 3, "다른 길드원의 의자와 함께")
		eq(Sim.chairCount(p3, B), 2, "그 길드원이 놓은 수")
		local pv = Sim.view(p3, C, {})
		expect(#pv.chairs == 3 and pv.chairMax == RULE.chairMax and pv.chairPer == RULE.chairPer and pv.chairs[1].key == Sim.chairKey("g1", B, 1) and pv.chairs[1].key == "g:g1:" .. B .. ":1" and pv.chairs[1].by == B and pv.chairs[1].n == 1
			and pv.chairs[1].name == "나" and pv.chairs[2].info.lv == 30 and pv.chairs[2].info.cp == 1234 and pv.chairs[1].info == false, "화면에 보내는 꼴: 열쇠 · 놓은 사람 · 번호 · 전광판의 값")
		expect(pv.chairs[1].off == false and pv.chairs[3].off == false, "길드원: 남의 의자는 치울 수 없다(off)")
		local pvB, pvA = Sim.view(p3, B, {}), Sim.view(p3, A, {})
		expect(pvB.chairs[1].off == true and pvB.chairs[2].off == true and pvB.chairs[3].off == false, "부길드장: 제 것은 치운다 · 길드장의 것은 아니다")
		expect(pvA.chairs[1].off == true and pvA.chairs[2].off == true and pvA.chairs[3].off == true, "길드장: 모두 치울 수 있다")
		for _, bad in { { id = 5, x = 1, y = 1, d = 1 }, { id = "chair_a", x = 0 / 0, y = 1, d = 1 }, { id = "chair_a", x = 1, y = 1, d = 0 }, { id = "chair_a", x = "1", y = 1, d = 1 }, { id = string.rep("a", 41), x = 1, y = 1, d = 1 } } do
			local _, okBad, whyBad = Sim.txChair(h1, B, bad, 403)
			expect(not okBad and whyBad == WHY.chairSpot, "꼴이 틀린 의자는 놓지 못한다")
		end
		-- S842 전에 놓은 의자(번호가 없다): 번호 0 · 그때의 열쇠 그대로 · 새로 놓는 것은 1부터 · 번호 0으로 옮기고 치운다
		do
			local old = table.clone(h1)
			old.chairs = { { k = B, id = "chair_a", x = 100, y = 176, d = 1, t = 390 } }
			expect(#Sim.chairs(old) == 1 and Sim.chairs(old)[1].n == 0 and Sim.chairKey("g1", B, 0) == Sim.chairKey("g1", B) and Sim.chairKey("g1", B) == "g:g1:" .. B, "전에 놓은 의자 = 번호 0 · 전의 열쇠")
			local add = Sim.txChair(old, B, { id = "chair_b", x = 50, y = 176, d = 1 }, 391)
			expect(#Sim.chairs(add) == 2 and Sim.chairs(add)[1].n == 0 and Sim.chairs(add)[2].n == 1, "전의 것은 남고 새 것은 번호 1")
			local mv0, okMv0 = Sim.txChair(add, B, { n = 0, x = 200, y = 336, d = 1 }, 392)
			expect(okMv0 and Sim.chairs(mv0)[1].x == 200 and Sim.chairs(mv0)[1].n == 0, "전의 것도 옮긴다")
			local off0, okOff0 = Sim.txChairOff(add, B, nil, 393, 0)
			expect(okOff0 and #Sim.chairs(off0) == 1 and Sim.chairs(off0)[1].n == 1, "전의 것만 치운다")
			old.chairs = { { k = B, id = "chair_a", x = 100, y = 176, d = 1, t = 390 }, { k = B, id = "chair_b", x = 1, y = 176, d = 1, t = 391 } }
			eq(#Sim.chairs(old), 1, "번호가 겹치는 줄(깨진 문서)은 하나만 읽는다")
		end
		-- 더는 갖고 있지 않은 의자(2026-12-21 S832): 같은 계정(사람 번호)의 캐릭터들이 놓은 것만 · 번호가 앞부분만 같은 다른 사람(c1 ↔ c12)은 아니다 · 가진 수보다 많이 놓인 것만(S842)
		do
			local two = table.clone(p3)
			two.members = table.clone(two.members)
			two.members["c1_2"] = { n = "가둘", c = "riven", l = 20, r = "member", j = 300 }
			two.members["c12_1"] = { n = "남", c = "riven", l = 20, r = "member", j = 301 }
			two = Sim.txChair(two, "c1_2", { id = "chair_c", x = 30, y = 176, d = 1 }, 405)
			two = Sim.txChair(two, "c12_1", { id = "chair_a", x = 60, y = 176, d = 1 }, 406)
			eq(#Sim.chairs(two), 5, "(준비) 의자 다섯: c2_1 둘 · c1_1 · c1_2 · c12_1")
			local function names(list)
				local out = {}
				for _, r in list do
					table.insert(out, r.k .. "#" .. r.n)
				end
				table.sort(out)
				return table.concat(out, ",")
			end
			local lost = Sim.chairsLost(two, 1, function(id)
				return if id == "chair_c" then 1 else 0
			end)
			expect(#lost == 1 and lost[1].k == A and lost[1].n == 3, "사람 1의 것 가운데 갖고 있지 않은 것만(chair_a를 놓은 c1_1): " .. names(lost))
			lost = Sim.chairsLost(two, 1, function()
				return 0
			end)
			eq(names(lost), "c1_1#3,c1_2#4", "의자를 하나도 갖고 있지 않으면 그 계정의 두 캐릭터의 것 모두(남의 c12_1 · c2_1은 아니다)")
			eq(#Sim.chairsLost(two, 1, function()
				return 1
			end), 0, "다 갖고 있으면 없다")
			eq(#Sim.chairsLost({ members = {} }, 1, function()
				return 0
			end), 0, "의자가 없는 문서(옛 문서)")
			-- 같은 계정의 두 캐릭터가 같은 의자를 하나씩 놓았는데 하나만 남았다(하나를 팔았다): 나중에 놓은 것만
			local both = Sim.txChair(two, "c1_2", { id = "chair_a", x = 80, y = 176, d = 1 }, 408, 2)
			eq(#Sim.chairs(both), 6, "(준비) 두 캐릭터가 chair_a를 하나씩")
			lost = Sim.chairsLost(both, 1, function(id)
				return 1
			end)
			expect(#lost == 1 and lost[1].k == "c1_2" and lost[1].n == 6, "가진 수(1)보다 많이 놓인 것만 — 나중에 놓은 것: " .. names(lost))
			local cleared = Sim.txChairOff(both, lost[1].k, nil, 409, lost[1].n)
			expect(#Sim.chairs(cleared) == 5 and Sim.chairCount(cleared, "c1_2") == 1, "그 열쇠 · 번호로 치운다(서버 Guild.tick이 하는 일 — 그 사람의 다른 의자는 남는다)")
		end
		local _, okOut, whyOut = Sim.txChair(h1, "c9_9", c, 404)
		expect(not okOut and whyOut == WHY.gone, "길드원이 아니면 놓지 못한다")
		-- 하우스에 chairMax개까지(가득 차 있어도 내 것을 옮길 수는 있다)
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
		local swap, okSwap = Sim.txChair(full, "c51_1", { n = 1, x = 5, y = 176, d = 1 }, 431)
		expect(okSwap and #Sim.chairs(swap) == RULE.chairMax and Sim.chairs(swap)[1].x == 5, "가득 차 있어도 내 것을 옮길 수는 있다")
		-- 치우기: 내 것(번호 하나 · 모두) · 남의 것은 내보낼 수 있는 직위만
		local o0, okO0 = Sim.txChairOff(p3, B, nil, 440, 2)
		expect(okO0 and #Sim.chairs(o0) == 2 and Sim.chairCount(o0, B) == 1 and Sim.chairs(o0)[1].n == 1, "내 의자 하나를 치운다(번호)")
		local o1, okO = Sim.txChairOff(p3, B, nil, 440)
		expect(okO and #Sim.chairs(o1) == 1 and Sim.chairs(o1)[1].k == A, "번호 없이 = 내 의자 모두")
		local _, okO2, whyO2 = Sim.txChairOff(o1, B, nil, 441)
		expect(not okO2 and whyO2 == WHY.chairNone, "놓아 둔 것이 없으면 치울 것이 없다")
		local _, okO2b, whyO2b = Sim.txChairOff(p3, B, nil, 441, 9)
		expect(not okO2b and whyO2b == WHY.chairNone, "없는 번호는 치울 것이 없다")
		local _, okO3, whyO3 = Sim.txChairOff(p3, B, A, 442, 3)
		expect(not okO3 and whyO3 == WHY.noRight, "부길드장은 길드장의 의자를 치우지 못한다")
		local _, okO4, whyO4 = Sim.txChairOff(p3, C, B, 443, 1)
		expect(not okO4 and whyO4 == WHY.noRight, "길드원은 남의 의자를 치우지 못한다")
		local o5, okO5 = Sim.txChairOff(p3, A, B, 444, 1)
		expect(okO5 and #Sim.chairs(o5) == 2 and Sim.chairCount(o5, B) == 1 and Sim.chairCount(o5, A) == 1, "길드장은 남의 의자를 치운다(그 하나만)")
		-- 길드에서 빠지면 그 사람의 의자도 빠진다
		local l1 = Sim.txLeave(p3, B, 450)
		expect(l1.members[B] == nil and #Sim.chairs(l1) == 1 and #l1.chairs == 1 and l1.chairs[1].k == A, "나간 사람의 의자는 같이 빠진다")
		local k1 = Sim.txKick(p3, A, B, 451)
		expect(k1.members[B] == nil and #k1.chairs == 1 and k1.chairs[1].k == A, "내보낸 사람의 의자도 같이 빠진다")
		eq(#Sim.chairs({ members = {}, chairs = "x" }), 0, "깨진 목록은 빈 것으로")
		RULE.chairPer = 10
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
	--  맵 48x24칸(768x384점 · 세로로도 카메라가 따라간다) · 1층 바닥 336 · 2층 바닥 176 · 오른쪽 끝의 계단(아홉 단 — S842: 걸어서 오르내린다) · 간이 포탈 한 쌍(1층 ↔ 2층)
	do
		local P = req("ReplicatedStorage/shared/lune/sim/physics")
		local T, F1, F2 = 16, 336, 176
		expect(sc.w == 48 and sc.h == 24 and sc.tall == true and sc.indoor == true, ("길드 하우스 = 48x24칸의 2층 건물(%dx%d)"):format(sc.w, sc.h))
		expect(#sc.layers == 1 and sc.layers[1].f == 2 and sc.layers[1].w == sc.w * T and sc.layers[1].h == sc.h * T, "건물 그림 = 맵과 같은 크기 · 맵과 같이 움직인다(f 2)")
		local function floorAt(x, y)
			local k = P.cell(sc, math.floor(x / T), y / T)
			return (k == "#" or k == "=") and P.cell(sc, math.floor(x / T), y / T - 1) == "."
		end
		expect(sc.spawn.y == F1 and floorAt(sc.spawn.x, F1) and sc.portals[1].y == F1, "들어서는 자리 · 나가는 문 = 1층 바닥")
		local upper, ground = true, true
		for x = 20, 588, 4 do
			upper = upper and floorAt(x, F2)
		end
		for x = 20, 748, 4 do
			ground = ground and floorAt(x, F1)
		end
		expect(upper, "2층 바닥이 왼쪽 벽에서 계단 위(x 592)까지 이어진다 — 전의 한 화면 방에 놓여 있던 의자(x ≤ 384 · y 176)는 그대로 2층 바닥 위")
		expect(ground, "1층 바닥이 왼쪽 벽에서 오른쪽 벽까지 이어진다(계단 그림의 앞을 지나 발치까지 걷는다)")
		expect(not floorAt(600, F2) and P.cell(sc, 40, 11) == "." and P.cell(sc, 0, 15) == "#" and P.cell(sc, 47, 15) == "#" and P.cell(sc, 20, 1) == "#", "계단 위는 뚫렸다 · 양 끝은 바깥벽 · 맨 위는 천장")
		-- 계단(2026-12-22 S842 사용자 "지금 길드하우스 계단도 못올라가고 막혀있고 … 제발 꼼꼼히하자"): S838은 계단을 꽉 찬 막힌 칸으로 넣어 1층 방에서 계단의 발치로 가는 길이 없었고,
		--  그때의 시험은 발치에서 시작해 그 길을 걷지 않았다. 이제: 계단 = 비탈진 얇은 발판(장면의 stairs — sim/physics.luau P.stairY) · 아래의 검사는 모두 들어서는 자리에서 ←→만 눌러 실제로 걷는다
		local solid = false
		for r = 12, 20 do
			for c = 1, 46 do
				solid = solid or P.cell(sc, c, r) ~= "."
			end
		end
		expect(not solid, "1층 방 안(12 ~ 20째 줄 · 1 ~ 46째 칸)에 막힌 칸이 없다 — 방과 계단 사이를 막는 벽이 없다")
		-- 2층 바닥 = 얇은 발판(2026-12-22 S843 사용자 "2층에서 왜 하단점프안되는거야" — 전에는 막힌 칸이라 ↓ + 뛰기가 안 됐다): 왼쪽 벽 곁(1째 칸)부터 계단 위(36째 칸)까지 모두
		local thin = true
		for c = 1, 36 do
			thin = thin and P.cell(sc, c, 11) == "="
		end
		expect(thin and P.cell(sc, 0, 11) == "#" and P.cell(sc, 37, 11) == ".", "2층 바닥(1 ~ 36째 칸)은 모두 얇은 발판 · 바깥벽은 막힌 칸 · 계단 위는 뚫렸다")
		eq(#(sc.stairs or {}), 1, "계단 하나")
		local st = sc.stairs[1]
		expect(st.x0 == 584 and st.y0 == F2 and st.x1 == 744 and st.y1 == F1, ("계단의 줄 = 2층 바닥 (584, 176) ~ 1층 바닥 (744, 336): (%d, %d) ~ (%d, %d)"):format(st.x0, st.y0, st.x1, st.y1))
		for i = 1, 9 do
			eq(P.stairY(st, 592 + (i - 1) * T + 8), F2 + i * T, ("계단의 줄이 그림의 %d째 단의 가운데(윗면 y %d)를 지난다"):format(i, F2 + i * T))
		end
		expect(P.stairY(st, 583) == nil and P.stairY(st, 745) == nil and st.x1 <= sc.w * T - T - 5, "계단의 줄은 두 끝 밖에 없다 · 아래 끝은 오른쪽 벽 앞에 몸이 설 수 있는 자리")
		local DT = 1 / 60
		local function walk(body, input, secs, each)
			for i = 1, math.floor(secs * 60) do
				local j = if typeof(input) == "function" then input(body, i) else input
				P.step(sc, body, j, DT)
				if each and each(body, i) == false then
					return i * DT
				end
			end
			return nil
		end
		-- ① 들어서는 자리에서 →만: 1층 방 · 휴게실 · 계단 밑을 지나 오른쪽 벽까지(내내 1층 바닥 위 — 계단에 올라서지 않는다)
		local me = { x = sc.spawn.x, y = sc.spawn.y, vx = 0, vy = 0, ground = true, air = 0 }
		local flat, stuck = true, nil
		walk(me, { mx = 1 }, 9, function(b2, i)
			flat = flat and b2.y == F1 and b2.ground == true
			return nil
		end)
		expect(flat and me.x >= 744 and me.x <= 748, ("들어서는 자리에서 →만 누르면 계단 밑을 지나 오른쪽 벽 앞(%.1f, %.1f) — 내내 1층 바닥"):format(me.x, me.y))
		-- ② 거기서 ←만: 발치에서 계단에 올라서서 걸어 2층 바닥에 닿는다(한 번도 뜨지 않는다 · 내려가는 걸음이 없다 · 2초 남짓)
		local air, down, lastY, t2 = false, false, me.y, nil
		t2 = walk(me, { mx = -1 }, 6, function(b2)
			air = air or b2.ground ~= true
			down = down or b2.y > lastY + 0.001
			lastY = b2.y
			return not (b2.y == F2 and b2.x < 584)
		end)
		expect(t2 ~= nil and t2 <= 2.5 and not air and not down, ("발치에서 ←만 누르면 계단을 걸어 2층 바닥(%s초 · %.1f, %.1f · 뜸 %s · 내려감 %s)"):format(tostring(t2), me.x, me.y, tostring(air), tostring(down)))
		walk(me, { mx = -1 }, 1)
		expect(me.y == F2 and me.ground == true and me.x < 520, ("이어서 걸으면 2층 서재 쪽으로(%.1f, %.1f)"):format(me.x, me.y))
		-- ③ 2층에서 →만: 계단을 걸어 내려와 1층 바닥(한 번도 뜨지 않는다 · 올라가는 걸음이 없다)
		air, lastY = false, me.y
		local upStep = false
		local t3 = walk(me, { mx = 1 }, 8, function(b2)
			air = air or b2.ground ~= true
			upStep = upStep or b2.y < lastY - 0.001
			lastY = b2.y
			return not (b2.y == F1 and b2.x >= 744)
		end)
		expect(t3 ~= nil and not air and not upStep, ("2층에서 →만 누르면 계단을 걸어 내려와 1층 바닥(%s초 · %.1f, %.1f · 뜸 %s)"):format(tostring(t3), me.x, me.y, tostring(air)))
		-- ④ (2026-12-22 S843 사용자 "계단 한번올라타면 계단밖에 못타 왼쪽으로 걸어갈수가 없잖아"): 계단을 걸어 내려온 뒤 ←만 누르면 1층 바닥을 걸어 방으로 돌아간다
		--   전에는 발치에서 곧바로 다시 계단에 올라섰다(1층을 걸으려면 ↓를 눌러야 했다 — S842의 시험 ④가 ↓를 누르고 걸어서 이것을 보지 못했다)
		expect(me.stairOff == 1, "걸어 내려와 아래 끝으로 나선 뒤에는 그 계단을 기억한다(다시 올라서지 않는다)")
		flat = true
		walk(me, { mx = -1 }, 3, function(b2)
			flat = flat and b2.y == F1 and b2.ground == true
			return nil
		end)
		expect(flat and me.x < 520 and me.stairOff == nil, ("계단을 내려온 뒤 ←만 누르면 1층 바닥을 걸어 휴게실로(%.1f, %.1f)"):format(me.x, me.y))
		-- ④-2 그 뒤 다시 →로 벽 앞까지 가서 ←: 전처럼 계단을 오른다(발치를 벗어났다 돌아오면 잊는다)
		walk(me, { mx = 1 }, 4)
		local t4 = walk(me, { mx = -1 }, 6, function(b2)
			return not (b2.y == F2 and b2.x < 584)
		end)
		expect(t4 ~= nil and t4 <= 2.5, ("방으로 갔다가 다시 벽 앞에서 돌아서면 계단을 오른다(%s초)"):format(tostring(t4)))
		-- ④-3 내려와서 벽 쪽으로 더 밀다가(→) ←: 그래도 1층 바닥(벽에 닿는다고 잊지 않는다) · 발치 안에서 좌우로 조금 오가도 같다
		walk(me, { mx = 1 }, 8, function(b2)
			return not (b2.y == F1 and b2.x >= 744)
		end)
		walk(me, { mx = 1 }, 0.5)
		walk(me, { mx = -1 }, 0.05)
		walk(me, { mx = 1 }, 0.3)
		flat = true
		walk(me, { mx = -1 }, 3, function(b2)
			flat = flat and b2.y == F1
			return nil
		end)
		expect(flat and me.x < 520, ("내려와서 벽을 밀다가 돌아서도 1층 바닥을 걷는다(%.1f, %.1f)"):format(me.x, me.y))
		-- ④-4 내려온 바로 그 자리에서 다시 오르려면: ↑를 누른 채 ← · 또는 뛰면서 ←(계단 위에 내려선다)
		for _, how in { "up", "jump" } do
			local b = { x = 560, y = F2, vx = 0, vy = 0, ground = true, air = 0 }
			walk(b, { mx = 1 }, 8, function(b2)
				return not (b2.y == F1 and b2.x >= 744)
			end)
			expect(b.stairOff == 1 and b.y == F1, "(준비) 걸어 내려왔다 — " .. how)
			local tb = walk(b, function(_, k)
				return if how == "up" then { mx = -1, up = true } else { mx = -1, jump = k == 1 }
			end, 6, function(b2)
				return not (b2.y == F2 and b2.x < 584)
			end)
			expect(tb ~= nil and tb <= 3, ("내려온 자리에서 %s + ←로 다시 계단을 오른다(%s초)"):format(if how == "up" then "↑" else "뛰기", tostring(tb)))
		end
		-- ④-5 잘못 올라섰을 때: 벽 앞에서 ←로 조금 오르다(0.15초) →로 도로 내려오면, 그다음 ←는 1층 바닥을 걷는다
		do
			local b = { x = 700, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
			walk(b, { mx = 1 }, 1)
			walk(b, { mx = -1 }, 0.15)
			expect(b.y < F1 - 4, ("(준비) 발치에서 ←로 계단에 올라섰다(y %.1f)"):format(b.y))
			walk(b, { mx = 1 }, 1)
			expect(b.y == F1 and b.stairOff == 1, "도로 내려왔다")
			flat = true
			walk(b, { mx = -1 }, 2, function(b2)
				flat = flat and b2.y == F1
				return nil
			end)
			expect(flat and b.x < 600, ("잘못 올라섰다가 도로 내려오면 ←는 1층 바닥(%.1f, %.1f)"):format(b.x, b.y))
		end
		-- ④-6 방에서 걸어와 아래 끝을 스치기만 한 것은 「내려온 것」이 아니다: 어느 걸음 자리(0.1점씩 어긋나게 서른 가지)에서 와도 벽 앞에서 ←는 계단을 오른다
		do
			local bad = {}
			for k = 0, 30 do
				local b = { x = 690 + k * 0.1, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
				local onFloor = true
				walk(b, { mx = 1 }, 1.2, function(b2)
					onFloor = onFloor and b2.y == F1
					return nil
				end)
				walk(b, { mx = -1 }, 0.6)
				if not onFloor or b.stairOff ~= nil or b.y > F1 - 30 then
					table.insert(bad, ("%.1f → (%.1f, %.1f)"):format(690 + k * 0.1, b.x, b.y))
				end
			end
			eq(#bad, 0, "방에서 걸어와 벽 앞에서 돌아서면 늘 계단을 오른다 — " .. table.concat(bad, " · "))
		end
		-- ④-7 발치에서 ↓를 누른 채 ←: 오르지 않고 계단 밑을 지나 휴게실로(전 그대로 — 방에서 걸어온 몸)
		do
			local b = { x = 700, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
			walk(b, { mx = 1 }, 1)
			flat = true
			walk(b, { mx = -1, down = true }, 3, function(b2)
				flat = flat and b2.y == F1
				return nil
			end)
			expect(flat and b.x < 520, ("발치에서 ↓ + ←는 오르지 않고 1층을 걷는다(%.1f, %.1f)"):format(b.x, b.y))
		end
		-- ④-8 2층의 하단 점프(S843 사용자 "2층에서 왜 하단점프안되는거야"): 2층 바닥 어디서든 ↓ + 뛰기 = 1층 바닥에 내려선다 · ↓만 · 뛰기만으로는 내려가지 않는다
		for _, x in { 22, 140, 300, 480, 570 } do
			local b = { x = x, y = F2, vx = 0, vy = 0, ground = true, air = 0 }
			expect(P.onPlatform(sc, b) == true, ("2층 바닥(x %d) = 하단 점프를 할 수 있는 자리"):format(x))
			walk(b, { mx = 0, down = true }, 0.5)
			expect(b.y == F2 and b.ground == true, ("2층(x %d)에서 ↓만으로는 내려가지 않는다"):format(x))
			walk(b, function(_, k)
				return { mx = 0, jump = k == 1 }
			end, 1.5)
			expect(b.y == F2 and b.ground == true, ("2층(x %d)에서 뛰기만 하면 제자리에 내려선다(y %.1f)"):format(x, b.y))
			walk(b, function(_, k)
				return { mx = 0, jump = k == 1, down = true }
			end, 2)
			expect(b.y == F1 and b.ground == true and b.x == x, ("2층(x %d)에서 ↓ + 뛰기 = 1층 바닥(%.1f, %.1f)"):format(x, b.x, b.y))
		end
		-- 1층에서 뛰어서는(2단 점프까지) 2층 바닥에 닿지 않는다 — 얇은 발판이어도 층 사이 160점이 뛰는 높이보다 높다(오르는 길 = 계단 · 간이 포탈)
		do
			local b = { x = 300, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
			local top, was = F1, 0
			walk(b, function(b2, k)
				local again = k > 1 and b2.vy >= 0 and was < 0 -- 꼭대기에서 한 번 더
				was = b2.vy
				return { mx = 0, jump = k == 1 or again }
			end, 3, function(b2)
				top = math.min(top, b2.y)
				return nil
			end)
			expect(b.y == F1 and top > F2 + 20, ("1층에서 2단 점프로도 2층에 닿지 않는다(가장 높이 y %.1f — 2층 바닥 %d)"):format(top, F2))
		end
		-- 서버: 2층의 얇은 발판 위 = 땅 위(의자를 놓는 자리 · 공중으로 치지 않는다) · 2층 바닥 바로 밑의 허공은 아니다
		expect(World.grounded(sc, 300, F2) == true and select(2, World.grounded(sc, 300, F2)) == F2 and World.grounded(sc, 300, F2 + 40) == false, "서버: 2층 바닥 위 = 땅 위 · 그 밑 40점의 허공은 아니다")
		-- ⑤ 계단 밑의 가운데(발치에서 먼 자리)에서 돌아서도 올라서지 않는다 — 올라서는 자리는 발치(윗면이 발에서 12점 안)뿐
		local mid = { x = 700, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		walk(mid, { mx = -1 }, 1)
		expect(mid.y == F1 and mid.x < 620, ("계단 밑 가운데에서 ←는 1층을 걷는다(%.1f, %.1f)"):format(mid.x, mid.y))
		expect(P.stairY(st, 732) == F1 - P.STAIR_UP, "올라서는 턱 = 12점(x 732부터 발치)")
		-- ⑥ 계단 밑에서 뛰면 계단 위에 올라선다(얇은 발판처럼) → 거기서 ←만으로 2층 · ↓ + 뛰기 = 계단을 지나 1층으로
		local hopper = { x = 716, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		walk(hopper, function(_, i)
			return { mx = 0, jump = i == 1 }
		end, 1.5)
		expect(hopper.ground == true and math.abs(hopper.y - P.stairY(st, 716)) < 0.01, ("계단 밑(x 716)에서 뛰면 계단 위(y %.1f — 윗면 %d)"):format(hopper.y, P.stairY(st, 716)))
		expect(P.onPlatform(sc, hopper) == true, "계단 위 = 하단 점프를 할 수 있는 자리")
		local low = table.clone(hopper)
		walk(low, function(_, i)
			return { mx = 0, jump = i == 1, down = true }
		end, 1)
		expect(low.y == F1 and low.ground == true, ("계단 위에서 ↓ + 뛰기 = 계단을 지나 1층 바닥(y %.1f)"):format(low.y))
		walk(hopper, { mx = -1 }, 3)
		expect(hopper.y == F2 and hopper.x < 584, ("뛰어 올라선 뒤 ←만으로 2층(%.1f, %.1f)"):format(hopper.x, hopper.y))
		-- ⑦ 계단을 오르며 땅에 닿을 때마다 뛰어도(오르는 쪽으로 가며 내려선다) 비탈을 뚫고 떨어지지 않는다 · 빠른 걸음(탈것 — 3배)으로도 붙어 오르내린다
		local jumper = { x = 744, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		walk(jumper, { mx = -1 }, 0.4)
		local fell = false
		local t7 = walk(jumper, function(b2)
			return { mx = -1, jump = b2.ground == true }
		end, 8, function(b2)
			fell = fell or (b2.ground == true and b2.y == F1)
			return not (b2.ground == true and b2.y == F2 and b2.x < 584)
		end)
		expect(t7 ~= nil and not fell, ("계단에서 계속 뛰며 올라도 2층에 닿는다(%s초 · 1층으로 떨어짐 %s)"):format(tostring(t7), tostring(fell)))
		local fast = { x = 744, y = F1, vx = 0, vy = 0, ground = true, air = 0 }
		air = false
		local t7b = walk(fast, { mx = -1, speed = 3 }, 3, function(b2)
			air = air or b2.ground ~= true
			return not (b2.y == F2 and b2.x < 584)
		end)
		expect(t7b ~= nil and not air, ("3배 빠르기로도 계단에 붙어 오른다(%s초)"):format(tostring(t7b)))
		air = false
		local t7c = walk(fast, { mx = 1, speed = 3 }, 3, function(b2)
			air = air or b2.ground ~= true
			return not (b2.y == F1 and b2.x >= 744)
		end)
		expect(t7c ~= nil and not air, ("3배 빠르기로도 계단에 붙어 내려온다(%s초)"):format(tostring(t7c)))
		-- ⑧ 서버: 계단 위에 선 자리는 땅 위다(공중에 떠 있다고 치지 않는다 — World.grounded) · 계단 위의 허공은 아니다
		expect(World.grounded(sc, 664, P.stairY(st, 664)) == true, "서버: 계단 위(x 664)에 선 자리 = 땅 위")
		expect(World.grounded(sc, 664, P.stairY(st, 664) - 30) == false, "서버: 계단에서 30점 위의 허공은 땅 위가 아니다")
		expect(World.grounded(sc, 664, F1) == true and World.grounded(sc, 300, F2) == true, "서버: 계단 밑의 1층 바닥 · 2층 바닥 = 땅 위")
		-- 한 번에 뛰어서는 못 오른다(층 높이 160 > 두 번 뛰기 98)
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
	-- 하우스 꾸미기(2026-12-22 S842 사용자 "의자배치도 똑바로 안되고 / 내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야"):
	--  가진 의자를 골라(앉지 않아도) 지금 선 자리에 놓는다 · 옮긴다 · 치운다 — 길드의 문서에 남고, 길드원 누구나 앉는다(S831)
	do
		local Chair = req("ReplicatedStorage/shared/lune/sim/chair")
		local ChairOps = req("ServerScriptService/server/lune/modules/chairOps")
		local P = req("ReplicatedStorage/shared/lune/sim/physics")
		local keyA, keyB = Rank.charKey(pa.UserId, a.cid), Rank.charKey(pb.UserId, b.cid)
		local ONE, BOARD, MORE = nil, nil, {}
		for _, q in Chair.DATA.list do
			if q.board and not BOARD then
				BOARD = q.id
			elseif #q.seats == 1 and not q.board and not q.comic and not ONE then
				ONE = q.id
			elseif not q.board and not q.comic then
				table.insert(MORE, q.id)
			end
		end
		expect(ONE ~= nil and BOARD ~= nil and #MORE >= 2, "(준비) 자리가 하나인 의자 · 전광판 의자 · 다른 의자 둘")
		local function fine(what)
			local where = {}
			for _, x in { a, b } do
				where[x.hero.id] = x.scene
			end
			local bad = Chair.check(ChairOps.book, where)
			expect(#bad == 0, what .. ": 의자 자리 표가 맞다 — " .. table.concat(bad, " / "))
		end
		local F1, F2 = 336, 176
		local SPOT = sc.spawn.x + 60 -- (문 x 48 · 간이 포탈 x 140에서 28점 넘게 떨어진 1층 바닥)
		stand(pa, a, SPOT, F1)
		local no = G(pa, "chair", { id = ONE })
		expect(not no.ok and no.why == WHY.chairHave and #no.view.guild.chairs == 0, "가지지 않은 의자는 놓지 못한다 — 「가진 의자가 아니다」")
		expect(not G(pa, "chair", nil).ok and not G(pa, "chair", { id = 5 }).ok and not G(pa, "chair", { id = "없는의자" }).ok, "의자를 고르지 않은 요청 · 없는 의자는 받지 않는다")
		a.acct.bm.chairs[ONE], a.acct.bm.chairs[BOARD], a.acct.bm.chairs[MORE[1]], a.acct.bm.chairs[MORE[2]] = true, true, true, true
		-- 놓을 수 없는 자리: 문 앞 · 간이 포탈 앞 · 공중 · 계단의 비탈
		stand(pa, a, sc.portals[1].x + 12, F1)
		local door = G(pa, "chair", { id = ONE })
		expect(not door.ok and door.why == WHY.chairDoor, "나가는 문 앞에는 놓지 못한다: " .. tostring(door.why))
		stand(pa, a, sc.warps[2].x - 20, F2)
		expect(G(pa, "chair", { id = ONE }).why == WHY.chairDoor, "2층의 간이 포탈 앞에도 놓지 못한다")
		stand(pa, a, SPOT, F1 - 40)
		local airWhy = G(pa, "chair", { id = ONE })
		expect(not airWhy.ok and airWhy.why == WHY.chairSpot, "공중에서는 놓지 못한다 — 「평평한 바닥 위에 서서 놓는다」: " .. tostring(airWhy.why))
		stand(pa, a, 664, P.stairY(sc.stairs[1], 664))
		expect(G(pa, "chair", { id = ONE }).why == WHY.chairSpot, "계단의 비탈 위에는 놓지 못한다")
		eq(#G(pa, "view").view.guild.chairs, 0, "못 놓은 것은 하나도 남지 않았다")
		-- 놓기: 앉지 않고, 고른 의자를 지금 선 자리 · 보는 쪽 그대로
		stand(pa, a, SPOT + 0.4, F1)
		a.hero.dir = -1
		expect(ChairOps.whoOf(a) == false, "(준비) 앉아 있지 않다")
		local put = G(pa, "chair", { id = ONE })
		expect(put.ok and put.why == Sim.DATA.words.chairPutNote, "「놓기」: " .. tostring(put.why))
		local cs = put.view.guild.chairs
		local n1 = cs[1] and cs[1].n
		local K = Sim.chairKey(a.hero.guild, keyA, n1)
		expect(#cs == 1 and cs[1].key == K and cs[1].by == keyA and cs[1].id == ONE and cs[1].x == SPOT and cs[1].y == F1 and cs[1].d == -1 and cs[1].name == a.name and cs[1].off == true, "길드 화면에 놓인 의자(자리는 점으로 맞춘다 · 보는 쪽 · 놓은 사람)")
		local rec = ChairOps.book.chairs[K]
		expect(rec ~= nil and rec.placed == true and rec.scene == a.scene and rec.x == SPOT and next(rec.seats) == nil, "그 자리에 놓인 의자가 방에 남는다(빈 채)")
		expect(a.acct.bm.chairs[ONE] == true, "의자는 가방에 그대로 있다")
		local seenB = G(pb, "view").view.guild.chairs
		expect(#seenB == 1 and seenB[1].off == false, "다른 길드원의 화면에도 놓인 의자(부길드장은 길드장의 것을 치울 수 없다)")
		fine("놓은 뒤")
		local again = G(pa, "chair", { id = ONE })
		expect(not again.ok and again.why == WHY.chairSame and #again.view.guild.chairs == 1, "같은 의자를 또 놓지는 못한다 — 「그 의자는 이미 놓았다」")
		-- 길드원이 그 의자에 앉는다(주인 자리가 없다 — 첫 자리)
		stand(pb, b, math.floor(Chair.seatPos(rec, 1) + 0.5), F1)
		local sit = handlers.Cash(pb, "chair", { a = "join", owner = K, seat = 1 })
		expect(sit and sit.ok, "길드원이 놓인 의자에 앉는다: " .. tostring(sit and sit.why))
		local wb = ChairOps.whoOf(b)
		expect(typeof(wb) == "table" and wb.on == K and wb.k == 1, "사람 목록에 「그 의자의 첫 자리」")
		fine("앉은 뒤")
		-- 둘째(전광판 — 2층) · 셋째를 놓는다 · 넷째는 안 된다(한 사람 3개일 때로 본다)
		Sim.RULE.chairPer = 3
		RULE.chairPer = 3
		stand(pa, a, 300, F2)
		a.hero.dir = 1
		local put2 = G(pa, "chair", { id = BOARD })
		local cs2 = put2.view.guild.chairs
		expect(put2.ok and #cs2 == 2 and cs2[1].id == ONE and cs2[2].id == BOARD and cs2[2].x == 300 and cs2[2].y == F2 and typeof(cs2[2].info) == "table" and cs2[2].info.lv == a.hero.level, "다른 의자를 2층에 하나 더(앞의 것은 그대로 · 전광판 = 놓을 때의 레벨)")
		expect(typeof(ChairOps.whoOf(b)) == "table", "다른 의자를 놓아도 앉아 있던 사람은 그대로 앉아 있다")
		stand(pa, a, 420, F1)
		expect(G(pa, "chair", { id = MORE[1] }).ok, "셋째 의자")
		local over = G(pa, "chair", { id = MORE[2] })
		expect(not over.ok and over.why == (string.gsub(WHY.chairPer, "{n}", tostring(RULE.chairPer))) and #over.view.guild.chairs == 3, "넷째는 놓지 못한다 — 「한 사람이 놓을 수 있는 의자는 3개까지다」: " .. tostring(over.why))
		fine("셋을 놓은 뒤")
		Sim.RULE.chairPer = 10
		RULE.chairPer = 10
		-- 전광판(2026-12-23 S848): 앉은 사람의 지금 레벨 · 전투력 — 놓은 사람의 것이 아니다
		do
			local bk = nil
			for key, q in ChairOps.book.chairs do
				if q.placed and q.id == BOARD then
					bk = key
				end
			end
			local brec = ChairOps.book.chairs[bk]
			stand(pb, b, math.floor(Chair.seatPos(brec, 1) + 0.5), F2)
			local on = handlers.Cash(pb, "chair", { a = "join", owner = bk, seat = 1 })
			expect(on and on.ok, "놓아 둔 전광판에 앉는다: " .. tostring(on and on.why))
			local w1 = ChairOps.whoOf(b)
			expect(w1.on == bk and w1.info and w1.info.lv == b.hero.level and w1.info.cp > 0, "전광판 = 앉은 사람의 레벨 · 전투력")
			local was = b.hero.level
			b.hero.level = was + 5
			expect(ChairOps.whoOf(b).info.lv == was + 5, "앉은 채 바뀌면 바뀐 값으로")
			b.hero.level = was
			-- 앞의 의자로 돌아간다(아래 시험이 이어진다)
			stand(pb, b, math.floor(Chair.seatPos(ChairOps.book.chairs[K], 1) + 0.5), F1)
			expect(handlers.Cash(pb, "chair", { a = "join", owner = K, seat = 1 }).ok and ChairOps.whoOf(b).info == nil, "보통 의자에는 값이 없다")
		end
		-- 옮기기: 첫 의자를 다른 자리로(번호) → 자리만 바뀐다 · 앉아 있던 사람은 내려온다
		stand(pa, a, 500, F1)
		a.hero.dir = 1
		local mv = G(pa, "chair", { n = n1 })
		local mrow = nil
		for _, c in mv.view.guild.chairs do
			if c.n == n1 then
				mrow = c
			end
		end
		expect(mv.ok and mv.why == Sim.DATA.words.chairMovedNote and #mv.view.guild.chairs == 3 and mrow ~= nil and mrow.id == ONE and mrow.x == 500 and mrow.y == F1 and mrow.d == 1 and mrow.key == K, "「옮기기」: 같은 의자 · 같은 번호 · 새 자리: " .. tostring(mv.why))
		expect(ChairOps.whoOf(b) == false and ChairOps.book.chairs[K] ~= nil and ChairOps.book.chairs[K].x == 500, "옮기면 앉아 있던 사람은 내려오고 새 자리에 놓인다")
		expect(not G(pa, "chair", { n = 999 }).ok and G(pb, "chair", { n = n1 }).why == WHY.chairNone, "없는 번호 · 남의 의자는 옮기지 못한다")
		fine("옮긴 뒤")
		-- 치우기: 놓아 둔 것이 없는 사람 · 남의 것(직위) · 내 것 하나
		-- 벽지(S848): 하우스 안의 길드장이 바꾸면 길드원의 화면에도
		do
			local ww = G(pa, "wall", "forest")
			expect(ww.ok and ww.view.guild.wall == "forest" and ww.why == (string.gsub(Sim.DATA.words.wallNote, "{name}", "숲속")), "벽지를 바꿨다: " .. tostring(ww.why))
			expect(G(pb, "view", true).view.guild.wall == "forest", "다른 길드원에게도 같은 벽지")
			local no = G(pb, "wall", "rose")
			expect(no.ok == no.view.guild.wallCan and no.view.guild.wall == (if no.ok then "rose" else "forest"), "바꿀 수 있는 직위(부길드장)만 바뀐다: " .. tostring(no.why))
			expect(not G(pa, "wall", { "rose" }).ok and not G(pa, "wall", "../x").ok, "이상한 값은 받지 않는다")
		end
		local none = G(pb, "chairOff", { n = 1 })
		expect(not none.ok and none.why == WHY.chairNone, "놓아 둔 것이 없으면 치울 것이 없다")
		local deny = G(pb, "chairOff", { n = n1, who = keyA })
		expect(not deny.ok and deny.why == WHY.noRight and #deny.view.guild.chairs == 3, "부길드장은 길드장의 의자를 치우지 못한다")
		local off = G(pa, "chairOff", { n = n1 })
		expect(off.ok and off.why == Sim.DATA.words.chairOffNote and #off.view.guild.chairs == 2 and ChairOps.book.chairs[K] == nil, "「치우기」: 그 하나만 문서 · 방에서 사라진다")
		for _, c in off.view.guild.chairs do
			expect(G(pa, "chairOff", { n = c.n }).ok, "(정리) 남은 의자를 치운다")
		end
		eq(#G(pa, "view").view.guild.chairs, 0, "모두 치웠다")
		fine("치운 뒤")
		-- 방이 닫혔다 다시 열려도(모두 나갔다 들어온다) 놓인 의자는 남는다
		stand(pa, a, SPOT, F1)
		local re = G(pa, "chair", { id = ONE })
		expect(re.ok, "(준비) 다시 놓는다")
		local K2 = re.view.guild.chairs[1].key
		local roomWas = a.scene
		for _, x in { { pa, a }, { pb, b } } do
			stand(x[1], x[2], sc.portals[1].x, sc.portals[1].y)
			handlers.Travel(x[1], "ct")
		end
		run(1.5)
		World.jump(pb, "town")
		expect(G(pb, "enter").ok, "다시 하우스로")
		local rec2 = ChairOps.book.chairs[K2]
		expect(rec2 ~= nil and rec2.scene == b.scene and rec2.id == ONE, "다시 들어온 방에도 놓인 의자가 있다(방 " .. tostring(roomWas) .. " → " .. tostring(b.scene) .. ")")
		fine("다시 들어온 뒤")
		-- 하우스 밖에서는 놓지 못한다
		World.jump(pa, "town")
		local out = G(pa, "chair", { id = ONE })
		expect(not out.ok and out.why == WHY.chairHouse, "하우스 밖에서는 놓지 못한다 — 「길드 하우스 안에서만 놓을 수 있다」: " .. tostring(out.why))
		-- 그 의자를 더는 갖고 있지 않으면(경매장에 팔았다) 다음 확인 때 치운다
		a.acct.bm.chairs[ONE] = nil
		a.guildSeen = nil
		GuildServer.tick(a)
		run(0.5)
		expect(#G(pb, "view").view.guild.chairs == 0 and ChairOps.book.chairs[K2] == nil, "가지지 않은 의자는 다음 확인 때 치워진다")
		a.acct.bm.chairs[ONE] = true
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
	local kickedKey = nil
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
		local putB = G(pb, "chair", { id = ONE })
		expect(putB.ok, "(준비) 부길드장이 의자를 놓는다: " .. tostring(putB.why))
		eq(#G(pa, "view").view.guild.chairs, 1, "(준비) 놓인 의자 하나")
		kickedKey = putB.view.guild.chairs[1] and putB.view.guild.chairs[1].key
		expect(kickedKey ~= nil and req("ServerScriptService/server/lune/modules/chairOps").book.chairs[kickedKey] ~= nil, "(준비) 방에 놓였다")
	end
	table.clear(sent)
	expect(G(pa, "kick", keyB).ok, "길드장이 부길드장을 내보냈다")
	eq(#G(pa, "view").view.guild.chairs, 0, "내보낸 사람이 놓아 둔 의자도 같이 빠진다")
	expect(kickedKey ~= nil and req("ServerScriptService/server/lune/modules/chairOps").book.chairs[kickedKey] == nil, "방에서도 사라진다")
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
