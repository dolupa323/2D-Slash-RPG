-- 「달의 계승자」 — 직업별 인구(2026-11-21 사용자: "지금 직업별 인구수 말해줘" — 게임에 세는 것이 없어 답하지 못했다 → 게임이 스스로 센다).
--  세계 기록 census = { since, n = { [직업] = 캐릭터 수 } }: 캐릭터가 이 판 이후 처음 접속할 때 +1(캐릭터에 cen — 저장) · 다시 접속해도 다시 세지 않는다 · 지우면 −1 ·
--  관리자의 캐릭터는 세지 않는다 · 관리 창 「계정 → 직업별 인구」(Admin "census")가 직업마다의 수를 글로 돌려준다 · 관리자가 아니면 답하지 않는다.
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local TICK = 1 / 20
local census, censusWrites = {}, 0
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
local boards = { level = {}, power = {}, robux = {}, play = {}, macro = {} } -- 순위판(가짜 저장소): [판][열쇠] = 점수
local writes, removes, infos = {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function(board, key, score)
		assert(boards[board], "없는 판 " .. tostring(board))
		boards[board][key] = score
		table.insert(writes, { board = board, key = key, score = score })
	end,
	rankRaise = function() end,
	rankRemove = function(board, key)
		assert(boards[board], "없는 판 " .. tostring(board))
		boards[board][key] = nil
		table.insert(removes, { board = board, key = key })
	end,
	rankTop = function(board, n)
		assert(boards[board], "없는 판 " .. tostring(board))
		local rows = {}
		for key, score in boards[board] do
			table.insert(rows, { key = key, score = score })
		end
		table.sort(rows, function(x, y)
			if x.score ~= y.score then
				return x.score > y.score
			end
			return x.key < y.key
		end)
		while #rows > n do
			table.remove(rows)
		end
		return rows
	end,
	rankInfoSet = function(key, info) infos[key] = info end,
	rankInfoGet = function(key) return infos[key] end,
	rankInfoRemove = function(key) infos[key] = nil end,
	isOffline = function() return false end,
	censusAdd = function(class, d)
		census[class] = math.max(0, (census[class] or 0) + d)
		censusWrites += 1
		return true
	end,
	censusGet = function()
		return { since = 1795000000, n = census }
	end,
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
local function playWrites(key)
	local n, lastScore = 0, nil
	for _, w in writes do
		if w.board == "play" and (key == nil or w.key == key) then
			n += 1
			lastScore = w.score
		end
	end
	return n, lastScore
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "hunt")
	return p, World.session(p), made.id
end
local pa, a, cidA = join(18001, "세는이", "axion")
run(2)
eq(census.axion, 1, "처음 접속한 캐릭터: 그 직업에 +1")
expect(a.hero.cen == true, "캐릭터에 「세었다」 표시")
run(40)
eq(census.axion, 1, "같은 세션에서 다시 세지 않는다")
-- 저장 → 읽기: 표시가 남는다
local back = Hero.unpack(18001, Hero.pack(a.hero))
expect(back ~= nil and back.cen == true, "저장 → 읽기 뒤에도 표시가 남는다")
local fresh = Hero.pack(Hero.new(1, "riven"))
eq(fresh.cen, nil, "세지 않은 캐릭터의 저장에는 표시가 없다")
-- 나갔다 다시 들어와도 다시 세지 않는다
World.removePlayer(pa)
handlers.Ready(pa)
handlers.Chars(pa, "enter", cidA)
run(2)
eq(census.axion, 1, "다시 접속해도 다시 세지 않는다")
-- 다른 직업
local pb, b, cidB = join(18002, "무니하는이", "mooni")
local pc = join(18003, "무니둘", "mooni")
run(2)
eq(census.mooni, 2, "무니 둘")
-- 관리자의 캐릭터는 세지 않는다
local ADMIN = 10311679477
local pz = join(ADMIN, "운영자", "reaper")
run(2)
eq(census.reaper, nil, "관리자의 캐릭터는 세지 않는다")
-- 관리 창의 답
local got = handlers.Admin(pz, "census")
expect(typeof(got) == "table" and got.ok == true, "관리자: 직업별 인구를 받는다")
expect(typeof(got.msg) == "string" and string.find(got.msg, "액시온 1", 1, true) ~= nil and string.find(got.msg, "무니 2", 1, true) ~= nil and string.find(got.msg, "모두 3", 1, true) ~= nil, "글에 직업마다의 수와 합: " .. tostring(got and got.msg))
eq(handlers.Admin(pa, "census"), nil, "관리자가 아니면 답하지 않는다")
-- 캐릭터를 지우면 −1(마을로 나가 캐릭터 고르기에서 지운다)
World.removePlayer(pb)
handlers.Ready(pb)
local del = handlers.Chars(pb, "delete", cidB, "무니하는이")
run(1)
expect(typeof(del) == "table" and del.ok == true, "캐릭터를 지운다")
eq(census.mooni, 1, "지운 캐릭터는 인구에서 빠진다")
