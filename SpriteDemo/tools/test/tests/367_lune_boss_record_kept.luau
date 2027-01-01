-- 2026-12-31 S931 — 사용자 "지금 보스초기화 / 밤 12시 되자마자 보스를 돌았는데 / 퍼블리시 한 뒤로 보스안돌았다고 / 한번더 돌수있는경우가 있는데  / 왜 이 버그가 생기는지 확인해봐"
--  ① 목요일 0시 5분에 모든 보스를 깨고 어떻게 끝나든(서버가 갑자기 꺼짐 · 껐다 켬 · 나가는 순간 서버가 닫힘 — 저장소가 느려도) 이번 주의 격파가 남는다
--  ② 지난주(수요일 밤)의 격파는 목요일 0시에 풀리고, 그날 다시 깨면 그 주의 것으로 적힌다
--  ③ 보스 창: 지난주에 고른 [연습]은 새 주에 풀려 있다 · 창을 열어 둔 채 0시를 넘기면 이번 주의 것을 다시 묻는다 · [연습]의 보상 줄에 젬이 남지 않는다(탈것이 나오는 보스)
local Days = req("ReplicatedStorage/shared/lune/sim/days")
local TICK = 1 / 20
local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", { FireClient = function() end, OnServer = function(name, fn) handlers[name] = fn end })
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
local slowLock, slowSave = 0, 0 -- 저장소가 느리다(초)
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	relock = function()
		if slowLock > 0 then
			task.wait(slowLock)
		end
		return true
	end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data)
		if slowSave > 0 then
			task.wait(slowSave)
		end
		disk[id] = data
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local clockOf = req("ReplicatedStorage/shared/lune/sim/reveal").clock
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local THU = Days.at({ 2026, 12, 31 }, 9) -- 목요일 0시(한국 시간)
local function to(t: number)
	leap(t - clockOf())
end
local WEEK = Weekly.weekOf(THU + 60)
eq(Weekly.weekOf(THU - 1), WEEK - 1, "수요일 23:59:59는 지난주")
eq(Weekly.weekOf(THU), WEEK, "목요일 0시부터 새 주")

local uid = 93100
local function person(id: number)
	return { UserId = id, Name = "p" .. id, DisplayName = "p", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
end
local function saved(id: number, boss: string): string
	local acct = disk[id]
	local c = acct and acct.chars[1]
	local e = c and c.hero.rift and c.hero.rift.week and c.hero.rift.week[boss]
	return if e then e.w .. e.m else "없음"
end
local function join()
	uid += 1
	local p = person(uid)
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", "기록" .. uid, "riven")
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	Hero.setLevel(s.hero, 199, Hero.jobAt(199))
	for _, x in Weekly.DATA.bosses do
		s.hero.quests[x.quest] = { done = true, c = {} }
	end
	return p, s, made.id
end
local function clear(p, s, b, mode: string)
	s.hero.hp = s.hero.maxHp
	World.jump(p, b.door.scene)
	s.trust, s.stale = true, nil
	s.hero.x = b.door.x
	local r = handlers.Week(p, "enter", b.id, mode, false)
	expect(r and r.ok, b.name .. "에 들어간다 — " .. tostring(r and r.why))
	run(1)
	Weekly.cleared(World.room(s.scene))
	run(0.2)
end
local function back(p, id)
	local p2 = person(p.UserId)
	handlers.Ready(p2)
	handlers.Chars(p2, "enter", id)
	return p2, World.session(p2)
end
local BOSSES = {}
for _, b in Weekly.DATA.bosses do
	if not b.dev and req("ReplicatedStorage/shared/lune/sim/reveal").open(b.id, THU + 300) then
		table.insert(BOSSES, b)
	end
end
expect(#BOSSES >= 13, "보스 " .. #BOSSES .. "곳을 모두 본다")

-- ---------- ① ----------
to(THU + 300)
-- 서버가 갑자기 꺼진다(나감도 닫힘도 부르지 않는다 — 저장소에 적힌 것만 남는다). 기록과 보상은 함께 남거나 함께 없다(2027-01-02 S946):
--  S931에는 기록만 깬 지 4초 만에 저장해, 보상을 받기 전에 꺼지면 보상 없이 그 주가 끝났다
local function wealth(h): string
	return ("%d %d"):format(h.money or 0, h.dust or (h.bag and h.bag.dust) or 0) -- (저장본의 달가루 = bag.dust)
end
for _, b in BOSSES do
	local p, s = join()
	World.saveAll(true)
	local mode = if b.hard then "hard" else "normal"
	local start = wealth(disk[p.UserId].chars[1].hero)
	clear(p, s, b, mode)
	advance(5)
	World.saveDue()
	expect(saved(p.UserId, b.id) == "없음" and wealth(disk[p.UserId].chars[1].hero) == start, b.name .. ": 보상을 받기 전에 꺼지면 기록도 없다 — 다시 잡을 수 있다(" .. saved(p.UserId, b.id) .. ")")
	run(20)
	expect(World.room(s.field).box ~= nil, b.name .. ": 보상의 방에 있다 " .. tostring(s.scene))
	World.jump(p, b.door.scene) -- 상자를 열지 않고 떠난다 = 제 몫을 받는다
	run(0.5)
	expect(wealth(s.hero) ~= start, b.name .. ": 보상을 받았다 " .. start .. " → " .. wealth(s.hero))
	advance(5)
	World.saveDue()
	eq(saved(p.UserId, b.id), WEEK .. mode, b.name .. ": 보상을 받은 지 5초 만에 서버가 꺼져도 격파가 저장돼 있다")
	eq(wealth(disk[p.UserId].chars[1].hero), wealth(s.hero), b.name .. ": 보상도 저장돼 있다")
	World.removePlayer(p)
end
for _, b in BOSSES do -- 깨자마자 나가는데 그 순간 서버가 닫힌다 · 저장소가 느리다(잠금 확인 3초 · 저장 2초)
	local p, s, id = join()
	clear(p, s, b, if b.hard then "hard" else "normal")
	slowLock, slowSave = 3, 2
	local stopped = false
	task.spawn(World.removePlayer, p)
	task.spawn(function()
		World.stop()
		stopped = true
	end)
	expect(not stopped, b.name .. ": 나가는 사람의 잠금을 확인하는 동안에도 서버가 닫히기를 기다린다")
	advance(15)
	expect(stopped, "저장이 끝나면 닫힌다")
	slowLock, slowSave = 0, 0
	eq(saved(p.UserId, b.id), WEEK .. (if b.hard then "hard" else "normal"), b.name .. ": 나가는 순간 서버가 닫혀도 격파가 저장돼 있다")
	to(THU + 17 * 3600) -- 저녁에 다시 들어온다
	local p2, s2 = back(p, id)
	eq(Weekly.done(s2.hero.rift, b.id, clockOf()), if b.hard then "hard" else "normal", b.name .. ": 다시 들어와도 이번 주는 끝")
	World.removePlayer(p2)
	to(THU + 300)
end

-- ---------- ② ----------
do
	local b = Weekly.boss("firstdragon")
	to(THU - 300)
	local p, s, id = join()
	clear(p, s, b, "hard")
	run(100)
	eq(s.hero.rift.week[b.id].w, WEEK - 1, "수요일 23:55에 깬 것은 지난주의 것")
	expect(Weekly.canEnter(s.hero, b, "hard", clockOf()) ~= nil, "그 밤에는 다시 못 들어간다")
	to(THU + 1)
	eq(Weekly.done(s.hero.rift, b.id, clockOf()), nil, "0시가 되면 풀린다")
	clear(p, s, b, "hard")
	run(100)
	eq(Weekly.done(s.hero.rift, b.id, clockOf()), "hard", "0시에 깬 것은 이번 주의 것")
	World.removePlayer(p)
	to(THU + 6 * 86400)
	local p2, s2 = back(p, id)
	eq(Weekly.done(s2.hero.rift, b.id, clockOf()), "hard", "수요일까지 그대로")
	World.removePlayer(p2)
end

-- ---------- ③ 보스 창 ----------
do
	local texts, buttons = {}, {}
	local function strict(t, what)
		return setmetatable(t, { __index = function(_, k) error(what .. "에 없는 것: " .. tostring(k), 2) end })
	end
	local function frame()
		return { Name = "", Parent = true }
	end
	MOCK("Client/lune/ui/windows", { open = function() end, refresh = function() end, close = function() end })
	MOCK("Client/lune/ui/ui", {
		COLOR = setmetatable({}, { __index = function() return 0 end }),
		text = function(_, t)
			local o = { text = t, frame = frame() }
			function o.set(_, v) o.text = v end
			function o.color() end
			table.insert(texts, o)
			return strict(o, "글(Ui.text)")
		end,
		line = function() return frame() end,
		button = function(_, text, _, _, _, onClick)
			local b = { frame = frame(), click = onClick, text = text, enabled = true, main = false }
			function b.setText(_, v) b.text = v end
			function b.setEnabled(_, on) b.enabled = on end
			function b.setMain(_, on) b.main = on end
			buttons[text] = b
			return strict(b, "단추(Ui.button)")
		end,
		measure = function(t) return #t end,
	})
	local WeeklyWindow = req("Client/lune/ui/weeklyWindow")
	local W = Weekly.DATA.words
	local b = Weekly.boss("firstdragon")
	local rift = { week = {} }
	local asked, sent = 0, nil
	local LAG = 5 -- 서버의 시계가 이 기기보다 5초 늦다(2027-01-02 S946 — 전에는 기기의 0시에 물어 지난주의 답을 받고 다시 묻지 않았다)
	local function view()
		return { ok = true, view = Weekly.view(rift, clockOf() - LAG) }
	end
	local ctx
	local got = nil
	local open = nil
	ctx = { me = function() return { level = 199 } end, partyHere = function() return false end,
		week = function() return got end,
		weekDo = function(action, _, _, _, prac)
			asked += 1
			if action == "enter" then
				sent = prac
			end
			got = view()
			if open then
				open.refresh()
			end
		end }
	local function build()
		table.clear(texts)
		local w, h = WeeklyWindow.size(b.id)
		open = nil
		ctx.weekDo("view")
		open = WeeklyWindow.build(frame(), ctx, w, h, b.id)
		return open
	end
	local function shows(s: string): boolean
		for _, t in texts do
			if string.find(t.text, s, 1, true) then
				return true
			end
		end
		return false
	end
	to(THU - 60)
	rift.week[b.id] = { w = WEEK - 1, m = "hard" }
	WeeklyWindow.mode = "hard"
	local v = build()
	expect(shows("이번 주 1/1") and not buttons[W.solo].enabled, "수요일 밤: 이번 주 1/1 — 격파로는 못 들어간다")
	expect(shows("젬"), "격파의 보상 줄에는 젬이 있다")
	buttons[W.kindPractice].click()
	expect(shows(W.practicePay) and buttons[W.solo].enabled, "[연습]을 고르면 들어갈 수 있다")
	expect(not shows("젬"), "[연습]의 보상 줄에 젬이 남지 않는다")
	-- 창을 열어 둔 채 0시를 넘긴다
	local before = asked
	advance(70)
	expect(asked > before and shows("이번 주 0/1"), "창을 열어 둔 채 0시를 넘기면 다시 물어 「이번 주 0/1」")
	expect(buttons[W.kindClear].main and not buttons[W.kindPractice].main and buttons[W.solo].enabled, "[연습]이 풀리고 [격파]가 골라져 있다")
	buttons[W.solo].click()
	eq(sent, false, "그대로 들어가면 격파(기록 · 보상이 있는 싸움)")
	-- 같은 주에 스스로 고른 [연습]은 창을 닫았다 열어도 그대로
	buttons[W.kindPractice].click()
	v.destroy()
	v = build()
	expect(buttons[W.kindPractice].main, "같은 주에 고른 [연습]은 남는다")
	-- 창을 닫은 채 주가 바뀐다
	v.destroy()
	to(THU + 7 * 86400 + 5)
	v = build()
	expect(buttons[W.kindClear].main and not buttons[W.kindPractice].main, "다음 주에 열면 [격파]부터")
	v.destroy()
	WeeklyWindow.mode, WeeklyWindow.practice = "normal", false
end
clock.base = 1700000000 -- 시계를 되돌린다
