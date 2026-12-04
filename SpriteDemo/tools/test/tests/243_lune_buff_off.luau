-- 「달의 계승자」 — 버프 줄의 칸을 오른쪽 클릭하면 푼다(2026-12-05 S634) — 서버의 흐름 그대로.
--  사용자: "버프나 리퍼 소환수 이런거 마우스 우클릭으로 우측상단애있는 버프아이콘누르면 해제되게해야해"
--  보는 것: ① 스킬의 버프 = 다음 걸음에 끝난다(내 상태 · 방에 알림) ② 보스 기믹 · 길드의 버프(gim)는 풀리지 않는다 ③ 리퍼의 소환수 = 그것만 거둔다(Sums)
--   ④ 이상한 값은 받지 않는다 ⑤ 리모트의 꼴(packets.luau — 인자 하나)
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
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
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return disk[id] end, saveAccount = function(id, data) disk[id] = data; return true end, loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end, claimName = function(key, id) names[key] = id; return true end, freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end, marketRead = function() return true, nil end, marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
expect(handlers.BuffOff ~= nil, "서버가 BuffOff를 받는다")
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "town")
	local s = World.session(p)
	s.hero.level, s.hero.job = 150, 4
	return p, s, s.hero
end
local function run(sec)
	for _ = 1, math.floor(sec / TICK + 0.5) do
		World.tick(TICK)
	end
end
local function count(name, player)
	local n = 0
	for _, e in sent do
		if e.name == name and e.player == player then
			n += 1
		end
	end
	return n
end

-- ① 스킬의 버프
local p, s, h = join(24301, "버프풀기", "riven")
Buffs.give(h, "c_hero", 1, h.x, h.y)
expect(Buffs.has(h, "c_hero"), "공용 버프가 걸려 있다")
table.clear(sent)
handlers.BuffOff(p, "c_hero")
expect(not Buffs.has(h, "c_hero"), "오른쪽 클릭 — 바로 듣지 않는다")
run(0.1)
expect(h.buffs.c_hero == nil, "다음 걸음에 끝난 것으로 거둔다")
expect(count("Self", p) >= 1, "내 상태를 다시 보낸다(버프 줄에서 사라진다)")
-- ② 보스 기믹 · 길드의 버프(gim)는 그대로
Buffs.give(h, "g_dmg", 1, h.x, h.y)
expect(Buffs.data.g_dmg.gim == true, "길드의 버프는 gim")
handlers.BuffOff(p, "g_dmg")
run(0.1)
expect(Buffs.has(h, "g_dmg"), "길드 · 보스 기믹의 버프는 풀리지 않는다")
-- ④ 이상한 값
for _, bad in { "", "nope", "rp_form" } do
	local ok = pcall(handlers.BuffOff, p, bad)
	expect(ok, "이상한 값에도 멈추지 않는다 " .. bad)
end
handlers.BuffOff(p, "c_will") -- (걸려 있지 않은 버프)
run(0.1)
expect(Buffs.has(h, "g_dmg"), "다른 버프는 그대로")

-- ③ 리퍼의 소환수
local pr, sr, hr = join(24302, "소환풀기", "reaper")
for id, lv in { rp_soul = 10, rp_form = 10, rp_wisp2 = 10, rp_ghost = 10, rp_ghost2 = 10 } do
	hr.skills[id] = lv
end
local room = World.room(sr.scene)
for _, id in Kit.SUMS do
	expect(room:place(hr, id, 1, { hits = {}, kills = {} }) ~= nil, id .. "을 부른다")
end
run(0.1)
eq(Kit.sumN(hr), 4, "소환수 넷")
table.clear(sent)
handlers.BuffOff(pr, "rp_wisp2")
run(0.1)
expect((hr.kit.sums.rp_wisp2 or 0) == 0 and Kit.sumN(hr) == 3, "외눈 까마귀만 거둔다(나머지 셋)")
expect(count("Sums", pr) >= 1, "방 사람들(나 포함)에게 소환수 표를 다시 보낸다")
handlers.BuffOff(p, "rp_form") -- (리븐이 보낸 남의 소환수 이름표 — 자기 소환수가 없다)
run(0.1)
eq(Kit.sumN(hr), 3, "남의 소환수는 거두지 않는다")

-- ⑤ 리모트의 꼴
local Packets = req("ReplicatedStorage/shared/lune/net/packets")
local def = Packets.BuffOff or (Packets.list and Packets.list.BuffOff)
expect(def ~= nil and def.Direction == "ClientToServer" and #def.Args == 1, "packets.luau에 BuffOff(인자 하나)")
World.removePlayer(p)
World.removePlayer(pr)
