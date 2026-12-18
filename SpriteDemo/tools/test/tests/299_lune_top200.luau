-- 「달의 계승자」 — Lv.200 랭킹 보상(2026-12-18 S804) — 서버의 흐름 그대로.
--  사용자: "만랩 랭킹보상 준비해야해 석상은 1~5등까지 1등부터 크기 제일크게해서 … 나중에 만렙풀린다고 동상 박제가 변동되면안되는거고,
--   라이딩,의자 보상은 1,2,3등 줄거고 … 1,2,3,4,5 등 200렙 찍히자마자 정확하게 지급되어야하고 누락있으면안된다. 칭호도 1~5등 각자 다른문구로 …
--   이 랭킹보상은 절대 버그가 있으면안된다 중요한거야"
--  보는 것(다섯 사람 · 순위마다의 칭호 · 알림 한 번씩은 시험 90 ⑨):
--   ① 기록은 뒤에 붙이기만 — 다른 서버가 먼저 적은 사람이 있으면 그 뒤(더 일찍 닿았어도 끼워 넣지 않는다 · 이미 받은 순위가 밀리지 않는다)
--   ② 후보가 된 뒤 나가도 적힌다(이 서버에 다른 사람이 있는 동안) · 다시 들어오면 그 순위의 칭호
--   ③ 저장소가 실패하면 CAP_RETRY초 뒤에 다시 적는다 · 알림은 한 번
--   ④ 다른 서버의 소식을 놓쳐도 CAP_REREAD초마다 다시 읽는다(석상 · 칭호 · 보상이 맞게)
--   ⑤ 1 ~ 3번째의 계정에 라이딩 · 의자(free = top200) — 기록의 캐릭터가 아닌 다른 캐릭터로 들어와도 · 이미 가진 것은 다시 넣지 않는다 · 4 · 5번째와 기록 밖은 없다
--   ⑥ 상한이 올라도(LEVEL_CAP 250) Lv.200에 오른 때(capAt)는 지워지지 않고 · 200인 캐릭터가 기록에 적히고 · 기록 · 석상은 그대로
--   ⑦ 석상 다섯 줄(World.statue200Rows — 기록의 차례 · 지금 이름 · 빈 자리는 false) · 레벨 판의 「Rank」 응답에 statues200
local TICK = 1 / 20
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local ChairData = req("ReplicatedStorage/shared/lune/data/chair.generated")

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
SERVICE("RunService", { Heartbeat = signal(), IsStudio = function() return false end })
local published = {}
SERVICE("MessagingService", { PublishAsync = function(_, topic, data) table.insert(published, { topic = topic, data = data }) end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
local capDisk = {} -- 세계 기록 capThree(모든 서버가 함께 보는 것)
local capFail = 0 -- 이만큼 적기가 실패한다(저장소 탈)
local capWrites = 0
local infoNames = {} -- 레벨 판의 이름 기록(rankInfo — 이름 바꾸기)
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
	rankRaise = function() end, rankRemove = function() end,
	rankTop = function() return {} end,
	goldKingGet = function() return true, nil end,
	goldKingSettle = function(_, rec) return rec end,
	rankInfoSet = function() end,
	rankInfoGet = function(key) return if infoNames[key] then { name = infoNames[key] } else nil end,
	rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	firstMaxGet = function() return nil end,
	firstMaxClaim = function(rec) return true, rec end,
	classFirstGet = function() return true, nil end,
	classFirstClaim = function(_, rec) return rec end,
	maxTenGet = function() return {} end,
	maxTenAdd = function() return {} end,
	capThreeGet = function() return table.clone(capDisk) end,
	capThreeAdd = function(rec, cap) -- (저장소 store.luau rankedAdd append와 같다)
		capWrites += 1
		if capFail > 0 then
			capFail -= 1
			error("저장소가 바쁘다(시험)")
		end
		for _, r in capDisk do
			if r.key == rec.key then return table.clone(capDisk), false end
		end
		if #capDisk < cap then
			table.insert(capDisk, rec)
			return table.clone(capDisk), true
		end
		return table.clone(capDisk), false
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local TitleServer = req("ServerScriptService/server/lune/modules/titles")
local CashServer = req("ServerScriptService/server/lune/modules/cash")
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
-- 들어온다(uid의 계정에 새 캐릭터를 만들어 들어간다) — level · capAt을 그 자리에서 정한다
local function join(uid, name, cls, level, capAt)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	assert(typeof(made) == "table" and made.id, "캐릭터를 만들지 못했다: " .. name .. " " .. tostring(made and (made.err or made.why or made.msg)))
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "town")
	local s = World.session(p)
	s.hero.level = level
	s.hero.maxAt = 100
	s.hero.capAt = capAt
	return p, s, made.id
end
local function keyOf(s)
	return ("c%d_%d"):format(s.player.UserId, s.cid)
end
local function namesOf(list)
	local out = {}
	for _, r in list or {} do table.insert(out, r.name) end
	return table.concat(out, ",")
end
local function newsOf(rankName)
	local n = 0
	for _, m in published do
		if m.topic == "LuneCapNews" and m.data.name == rankName then n += 1 end
	end
	return n
end
local function capTitles(h)
	local out = {}
	for k = 1, 5 do
		if h.titles["cap" .. k] then table.insert(out, k) end
	end
	return table.concat(out, ",")
end

-- 시험용 보상(그림이 아직 없을 때 — 진짜 것(free = top200)이 들어오면 그것을 본다)
local mountId, chairId = nil, nil
for id, def in Cash.MOUNT do
	if def.free == "top200" then mountId = id end
end
for _, def in ChairData.list do
	if def.free == "top200" then chairId = def.id end
end
if not mountId then
	mountId = "mount_test_top200"
	local d = table.clone(Cash.MOUNT.mount_deer_gold)
	d.id, d.free = mountId, "top200"
	Cash.MOUNT[mountId] = d
end
if not chairId then
	chairId = "chair_test_top200"
	local d = table.clone(ChairData.list[1])
	d.id, d.free = chairId, "top200"
	table.insert(ChairData.list, d)
end
eq(#CashServer.CAP_GIFTS, 3, "보상(라이딩 · 의자)은 1 ~ 3번째")

-- 다른 사람이 늘 한 명 있다(이 서버가 빈 적이 없다 — 나간 후보를 적는 1초의 일은 누가 있든 돈다)
local pLow = join(9300, "지나가는이", "axion", 30, nil)

-- ① 뒤에 붙이기만: 다른 서버가 먼저 적은 첫째(더 늦게 닿았다 at 99999)가 있으면, 이 서버의 사람(더 일찍 닿았다 at 100)은 둘째
capDisk = { { key = "c7001_9", name = "다른서버첫째", class = "axion", at = 99999 } }
TitleServer.reset({}, {}, nil, {}) -- (이 서버는 아직 다른 서버의 기록을 모른다)
local p1, s1 = join(9301, "일찍닿음", "riven", N.TOP_LEVEL, 100)
run(3.5)
eq(namesOf(capDisk), "다른서버첫째,일찍닿음", "먼저 적힌 첫째 뒤에 붙는다(끼워 넣지 않는다)")
eq(capTitles(s1.hero), "2", "그래서 둘째의 칭호(cap2) 하나")
eq(newsOf("일찍닿음"), 1, "알림 한 번(둘째)")
local news1 = published[#published]
eq(news1 and news1.data.rank, 2, "알림의 차례 = 2")
eq(news1 and news1.data.level, 200, "알림의 레벨 = 200")
eq(namesOf(TitleServer.cap()), "다른서버첫째,일찍닿음", "이 서버의 기록도 저장소의 것으로")

-- ② 후보가 된 뒤 나가도 적힌다 · 다시 들어오면 그 순위의 칭호
local p2, s2 = join(9302, "바로나감", "mooni", N.TOP_LEVEL, 200)
run(1.2) -- (1초의 일이 한 번 돌아 후보가 된다)
local k2 = keyOf(s2)
World.removePlayer(p2)
run(4)
eq(namesOf(capDisk), "다른서버첫째,일찍닿음,바로나감", "나간 후보도 적힌다(셋째)")
eq(newsOf("바로나감"), 1, "알림 한 번")
local p2b = { UserId = 9302, Name = "바로나감", DisplayName = "바로나감", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p2b)
handlers.Chars(p2b, "enter", s2.cid)
World.jump(p2b, "town")
local s2b = World.session(p2b)
eq(keyOf(s2b), k2, "같은 캐릭터로 다시 들어왔다")
run(2.5)
eq(capTitles(s2b.hero), "3", "다시 들어오자 셋째의 칭호(cap3)")
expect(s2b.acct.bm.mounts[mountId] == true and s2b.acct.bm.chairs and s2b.acct.bm.chairs[chairId] == true, "셋째의 계정에 라이딩 · 의자")

-- ③ 저장소가 실패하면 CAP_RETRY초 뒤에 다시 · 알림은 한 번
capFail = 1
local w0 = capWrites
local p3, s3 = join(9303, "저장실패", "salamander", N.TOP_LEVEL, 300)
run(3.5)
eq(capWrites - w0, 1, "한 번 해 보고 실패했다")
eq(#capDisk, 3, "아직 적히지 않았다")
expect(TitleServer.CAP_RETRY <= 5, "다시 해 보기까지 5초 안")
run(TitleServer.CAP_RETRY + 1.5)
eq(namesOf(capDisk), "다른서버첫째,일찍닿음,바로나감,저장실패", "다시 해서 넷째로 적혔다")
run(2)
eq(capTitles(s3.hero), "4", "넷째의 칭호(cap4)")
eq(newsOf("저장실패"), 1, "알림은 한 번")
expect(not s3.acct.bm.mounts[mountId] and not (s3.acct.bm.chairs and s3.acct.bm.chairs[chairId]), "넷째는 라이딩 · 의자가 없다")

-- ④ 다른 서버의 소식을 놓쳤다(저장소에만 다섯째가 있다): CAP_REREAD초 안에 이 서버도 안다
table.insert(capDisk, { key = "c7005_9", name = "다른서버다섯째", class = "reaper", at = 500 })
eq(#TitleServer.cap(), 4, "아직 모른다")
run(TitleServer.CAP_REREAD + 2)
eq(namesOf(TitleServer.cap()), "다른서버첫째,일찍닿음,바로나감,저장실패,다른서버다섯째", "다시 읽어 다섯 모두 안다")
-- 다 찼다: 그 뒤에 닿은 사람은 적히지 않는다
local p6, s6 = join(9306, "여섯째", "axion", N.TOP_LEVEL, 600)
run(4)
eq(#capDisk, 5, "다섯이 차면 더 적지 않는다")
eq(capTitles(s6.hero), "", "여섯째는 칭호가 없다")
expect(not s6.acct.bm.mounts[mountId], "여섯째는 라이딩이 없다")

-- ⑤ 1 ~ 3번째의 계정에 라이딩 · 의자: 둘째(9301 · 접속 중)는 받았다 · 다시 부르면 아무것도 넣지 않는다
expect(s1.acct.bm.mounts[mountId] == true, "둘째의 계정에 라이딩")
expect(s1.acct.bm.chairs and s1.acct.bm.chairs[chairId] == true, "둘째의 계정에 의자")
local again = CashServer.capGift(s1)
eq(#again, 0, "이미 가진 것은 다시 넣지 않는다")
local got = 0
for _, m in sent do
	if m.name == "CashGot" and m.player == p1 and (m.args[1] == mountId or m.args[1] == chairId) then got += 1 end
end
eq(got, 2, "받은 것을 한 번씩 알린다(라이딩 · 의자)")
-- 첫째(다른 서버에서 적혔고 그 서버에서 받기 전에 나갔다): 그 계정의 다른 캐릭터로 들어와도 받는다
local p7, s7 = join(7001, "첫째부캐", "reaper", 50, nil)
run(1.5)
expect(s7.acct.bm.mounts[mountId] == true and s7.acct.bm.chairs and s7.acct.bm.chairs[chairId] == true, "첫째의 계정 — 다른 캐릭터로 들어와도 라이딩 · 의자")
eq(capTitles(s7.hero), "", "칭호는 기록의 캐릭터의 것(다른 캐릭터는 받지 않는다)")
-- 기록 밖의 사람 · 다섯째(4 · 5번째)는 없다
expect(not CashServer.capGift(World.session(pLow))[1], "기록 밖은 없다")
local p8, s8 = join(7005, "다섯째부캐", "riven", 50, nil)
run(1.5)
expect(not s8.acct.bm.mounts[mountId] and not (s8.acct.bm.chairs and s8.acct.bm.chairs[chairId]), "다섯째의 계정은 라이딩 · 의자가 없다")
-- 관리자가 쿠폰 기록을 지워 free 탈것이 빠져도 다음 1초에 다시 들어온다
CashServer.resetCoupons(s1.acct)
expect(not s1.acct.bm.mounts[mountId], "(쿠폰 지우기가 free 탈것을 뺐다)")
run(1.5)
expect(s1.acct.bm.mounts[mountId] == true, "다시 들어온다(누락 없음)")

-- ⑦ 석상 다섯 줄: 기록의 차례 · 지금 이름(이름 바꾸기) · 직업
infoNames["c7001_9"] = "새이름첫째"
local rows = World.statue200Rows()
eq(#rows, 5, "다섯 줄")
eq(rows[1].name, "새이름첫째", "이름은 지금의 것")
eq(rows[1].class, "axion", "직업은 기록의 것")
eq(rows[2].name, "일찍닿음", "둘째")
eq(rows[5].name, "다른서버다섯째", "다섯째")
local boards = handlers.Rank(p1)
expect(typeof(boards) == "table" and typeof(boards.statues200) == "table" and #boards.statues200 == 5 and boards.statues200[2].name == "일찍닿음", "레벨 판의 응답(Net Rank)에 statues200 다섯")

-- ⑥ 상한이 올라도(LEVEL_CAP 200 → 250) Lv.200의 것은 그대로
local cap0 = N.LEVEL_CAP
N.LEVEL_CAP = 250
local h = Hero.unpack(1, { class = "riven", level = 200, xp = 0, capAt = 4321 })
eq(h and h.capAt, 4321, "Lv.200 캐릭터의 「200에 오른 때」가 남는다(상한 250)")
local h2 = Hero.new(2, "axion")
h2.level = 199
h2.xp = Hero.xpNeed(h2) - 1
Hero.gainXp(h2, 10)
expect(h2.level == 200 and typeof(h2.capAt) == "number", "199 → 200에 오르면 그때를 적는다(상한 250)")
local rows2 = World.statue200Rows()
eq(rows2[1].name .. "," .. rows2[5].name, "새이름첫째,다른서버다섯째", "석상은 그대로")
eq(#capDisk, 5, "기록도 그대로")
N.LEVEL_CAP = cap0

for _, p in { pLow, p1, p2b, p3, p6, p7, p8 } do
	World.removePlayer(p)
end
