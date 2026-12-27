-- 「달의 계승자」 — 스케줄러의 바로가기(2026-11-27 사용자 "스케줄러에서 모든 컨텐츠 화살표버튼 눌러서 바로가기 기능추가해주고" — 메이플 스케줄러의 「이동」).
--  보는 것: ① 줄마다 갈 곳(sim/schedule.luau target) — 출석 = 창 · 게시판 앞 · 토벌대장 앞 · 던전의 문 앞 · 보스의 문 앞 / 잠긴 줄은 go 없음 / 갈 수 없는 곳(canLeave)
--   ② 서버 "ScheduleGo": 열린 줄이면 그 자리로 옮긴다 · 잠긴 줄 · 따로 된 방 · 3초 안에 다시 누르면 안 된다 · 이미 잡은 보스의 문 앞으로도 간다
local Schedule = req("ReplicatedStorage/shared/lune/sim/schedule")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
local UIG = req("ReplicatedStorage/shared/lune/data/ui.generated")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Daily = req("ReplicatedStorage/shared/lune/sim/daily")
local SW = UIG.schedule

-- ① 갈 곳
eq(Schedule.target("attend"), "attend", "출석 = 출석 창(옮기지 않는다)")
for region, b in Daily.DATA.boards do
	local sc, x, y = Schedule.target("daily:" .. region)
	eq(sc, b.scene, "일일 의뢰 " .. region .. " = 그 게시판의 맵")
	expect(x ~= nil and y ~= nil, "게시판 앞의 자리 " .. region)
end
do
	local sc, x = Schedule.target("rift")
	eq(sc, CITY.rift.scene, "토벌 = 토벌대장의 맵")
	expect(x ~= nil, "토벌대장 앞의 자리")
end
for _, t in CITY.dungeon.tiers do
	local sc, x = Schedule.target("dungeon:" .. t.id)
	eq(sc, t.door.scene, "던전 " .. t.id .. " = 그 문의 맵")
	expect(x ~= nil and math.abs(x - (t.door.x - 30)) <= 40, "던전의 문 앞 " .. t.id)
end
for _, b in Weekly.DATA.bosses do
	local sc, x, y = Schedule.target("boss:" .. b.id)
	eq(sc, b.door.scene, "보스 " .. b.name .. " = 그 문의 맵")
	local found = nil
	for _, p in SCENES.scenes[b.door.scene].portals do
		if p.weekly == b.id then
			found = p
		end
	end
	expect(found ~= nil and x == found.x - 30 and y == found.y, "보스의 문 앞(문의 왼쪽 30점 · 문의 높이) " .. b.id)
end
eq(Schedule.target("boss:없는보스"), nil, "없는 줄은 갈 곳이 없다")
expect(Schedule.canLeave("town") and Schedule.canLeave("r1a1") and Schedule.canLeave("r1a1#c2"), "마을 · 사냥터 · 채널의 방에서는 쓴다")
expect(not Schedule.canLeave("r4bm#wn3") and not Schedule.canLeave("rf1#4") and not Schedule.canLeave(CITY.rift.tiers[1].id), "보스의 방 · 토벌의 방에서는 쓰지 않는다")
expect(not Schedule.canLeave("dg1") and not Schedule.canLeave("dream#2"), "던전 · 꿈에서는 쓰지 않는다")

-- ② 서버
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
local p = { UserId = 9810, Name = "바로가기", DisplayName = "바로가기", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local made = handlers.Chars(p, "create", "바로가기손님", "riven")
handlers.Chars(p, "enter", made.id)
local s = World.session(p)
local h = s.hero
expect(handlers.ScheduleGo ~= nil, "서버가 바로가기를 받는다")
local function at(key)
	World.jump(p, key)
	s.loading = nil
	s.goAt = nil
end
-- 보스: 퀘스트 전에는 잠김 → 못 간다
local boss = Weekly.boss("sluicekeeper")
h.level = boss.normal.need
at("town")
local got = handlers.ScheduleGo(p, "boss:" .. boss.id)
expect(got and not got.ok and got.msg == SW.goLock, "보스 퀘스트를 끝내기 전(잠긴 줄)에는 못 간다")
eq(SCENES.base(s.scene), "town", "(그대로 마을)")
-- 보스 퀘스트를 받아 두었다(아직 끝내지 않음) → 그 문 앞으로 간다(퀘스트는 문 앞에서 끝낸다 — 2026-12-03 사용자 "던전들 스케줄러이동되야하고")
h.quests[boss.quest] = { done = false, c = {} }
got = handlers.ScheduleGo(p, "boss:" .. boss.id)
expect(got and got.ok and SCENES.base(s.scene) == boss.door.scene, "보스 퀘스트를 받아 두었으면 「닫힘」이어도 그 문 앞으로 " .. tostring(got and got.msg))
at("town")
-- 던전도 같다: 문 퀘스트를 받았으면 그 문 앞 · 받지 않았으면 잠김
do
	local CITYD = req("ReplicatedStorage/shared/lune/data/city.generated").dungeon
	local tier = CITYD.tiers[2]
	h.level = tier.lv
	h.quests[tier.quest] = nil
	local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
	local qdef = Quests.def(tier.quest)
	-- 문 퀘스트를 지금 받을 수 있으면 그 퀘스트를 주는 주민 앞으로(보스 줄과 같다 — 2026-12-27 S868) · 받을 수 없으면 잠김
	local open = Quests.state(h.quests, h.level, tier.quest) == "open"
	got = handlers.ScheduleGo(p, "dungeon:" .. tier.id)
	expect(got and (got.ok == true) == open and (open or got.msg == SW.goLock), "던전: 문 퀘스트를 받지 않았으면 — 받을 수 있으면 그 주민 앞 · 아니면 잠김 " .. tier.id)
	if open then
		eq(SCENES.base(s.scene), Quests.giverScene(qdef), "그 퀘스트를 주는 주민이 있는 맵")
	end
	at("town")
	h.quests[tier.quest] = { done = false, c = {} }
	s.goAt = nil
	got = handlers.ScheduleGo(p, "dungeon:" .. tier.id)
	expect(got and got.ok and SCENES.base(s.scene) == tier.door.scene, "던전: 문 퀘스트를 받아 두었으면 그 문 앞으로 " .. tostring(got and got.msg))
	h.quests[tier.quest] = nil
	h.level = boss.normal.need
	at("town")
end
-- 퀘스트를 끝냈다 → 그 문 앞으로
h.quests[boss.quest] = { done = true, c = {} }
got = handlers.ScheduleGo(p, "boss:" .. boss.id)
expect(got and got.ok, "열린 보스 줄 → 간다 " .. tostring(got and got.msg))
eq(SCENES.base(s.scene), boss.door.scene, "그 보스의 문이 있는 맵에 닿았다")
local _, tx = Schedule.target("boss:" .. boss.id)
expect(math.abs(h.x - tx) <= 16, "문 앞에 선다")
-- 3초 안에 다시
got = handlers.ScheduleGo(p, "rift")
expect(got and not got.ok and got.msg == SW.goWait, "3초 안에 다시 누르면 기다리라고 한다")
-- 이번 주에 잡은 보스도 문 앞으로(메이플 2026-03-19 「이미 완료한 보스 입장 대기 맵으로도 이동」)
Weekly.mark(h.rift, boss.id, "normal", os.time())
at("town")
got = handlers.ScheduleGo(p, "boss:" .. boss.id)
expect(got and got.ok and SCENES.base(s.scene) == boss.door.scene, "이번 주에 잡은 보스의 문 앞으로도 간다")
-- 출석 = 창
at("town")
got = handlers.ScheduleGo(p, "attend")
expect(got and got.ok and got.attend == true and SCENES.base(s.scene) == "town", "출석 = 출석 창(옮기지 않는다)")
-- 따로 된 방(던전)에서는 못 간다
h.level = math.max(h.level, CITY.rift.tiers[1].lv)
at(CITY.dungeon.tiers[1].id)
got = handlers.ScheduleGo(p, "rift")
expect(got and not got.ok and got.msg == SW.goHere, "던전 안에서는 못 간다")
-- 토벌대장 앞으로
at("r1a1")
got = handlers.ScheduleGo(p, "rift")
expect(got and got.ok and SCENES.base(s.scene) == CITY.rift.scene, "사냥터 → 토벌대장 앞 " .. tostring(got and got.msg))
-- 쓰러져 있으면 못 간다
at("r1a1")
h.alive = false
got = handlers.ScheduleGo(p, "rift")
expect(got and not got.ok and got.msg == SW.goBusy, "쓰러져 있으면 못 간다")
h.alive = true
-- 이상한 값
eq(handlers.ScheduleGo(p, 12), nil, "글이 아닌 값은 받지 않는다")
got = handlers.ScheduleGo(p, "boss:없는보스")
expect(got and not got.ok, "없는 줄은 못 간다")

-- ③ 받을 보스 퀘스트(2026-12-04 S616 — 사용자 "신규보스 메인퀘 말고 다른퀘스트 깨야하는거 인식이 너무 어려운데? 표시를하던가"):
--  스케줄러 주간 탭의 그 보스 줄 = 레벨이 모자라면 「Lv.170부터」 · 받을 수 있으면 「퀘스트를 받는다」 + 「→」 = 주는 주민 앞 · 받았으면 예전처럼 문 앞
--  퀘스트 창 「시작 가능」 = 메인 다음 · 부탁 앞에 보스 퀘스트(sim/quests.luau Q.listOpen · Q.isBoss)
do
	local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
	local claw = Weekly.boss("blackclaw")
	local q = Quests.def(claw.quest)
	expect(Quests.isBoss(claw.quest) and Quests.bossOf(claw.quest) == "blackclaw", "얼어붙은 산맥 = 보스 퀘스트")
	expect(Quests.isBoss("wq08b") and not Quests.isBoss("r8m1") and not Quests.isBoss(nil), "이음 퀘스트(wq08b)도 · 메인은 아니다")
	local function row(hh)
		for _, r in Schedule.view(hh, nil, os.time()).weekly do
			if r.id == "boss:blackclaw" then
				return r
			end
		end
		return nil
	end
	local saveQ, saveLv = h.quests, h.level
	h.quests = { [q.after] = { done = true, c = {} } }
	h.level = q.lv - 1
	local r = row(h)
	expect(r ~= nil and r.locked and not r.take and not r.go and r.text == ("Lv.%d부터"):format(q.lv), "레벨이 모자라면 「Lv.170부터」(그 퀘스트의 레벨) — " .. tostring(r and r.text))
	h.level = q.lv
	r = row(h)
	expect(r ~= nil and r.take == true and r.text == SW.takeQuest and r.go == true, "받을 수 있으면 「퀘스트를 받는다」 + 「→」 — " .. tostring(r and r.text))
	local sc, x = Schedule.targetRow(r)
	eq(sc, Quests.giverScene(q), "「→」 = 그 퀘스트를 주는 주민의 맵")
	local npcX = nil
	for _, n in SCENES.scenes[sc].npcs do
		if n.id == q.giver then
			npcX = n.x
		end
	end
	expect(npcX ~= nil and x == npcX - 24, "… 그 주민 앞(왼쪽 24점)")
	at("town")
	local got = handlers.ScheduleGo(p, "boss:blackclaw")
	expect(got and got.ok and SCENES.base(s.scene) == sc and math.abs(s.hero.x - x) < 2, "서버가 그 주민 앞으로 옮긴다 — " .. tostring(got and got.msg))
	local open = Quests.listOpen(h.quests, h.level)
	local iBoss, iSide = table.find(open, claw.quest), nil
	for i, id in open do
		if Quests.def(id).kind == "side" and not Quests.isBoss(id) then
			iSide = iSide or i
		end
	end
	expect(iBoss ~= nil and (iSide == nil or iBoss < iSide), "퀘스트 창 「시작 가능」: 보스 퀘스트가 부탁보다 앞")
	h.quests[claw.quest] = { done = false, c = {} }
	r = row(h)
	expect(r ~= nil and not r.take and r.text == SW.closed and r.doorQuest == true and r.go == true and Schedule.targetRow(r) == claw.door.scene, "받았으면 예전처럼 「퀘스트를 끝내면 열린다」 + 문 앞으로")
	h.quests, h.level = saveQ, saveLv
end
