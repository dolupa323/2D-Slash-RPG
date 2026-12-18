-- [lune] admin-only event preview (2026-11-24 night). The user: "날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해".
--  An admin picks a date in the event window; only THAT account sees and plays the countdown / winter event as if it were that date.
--  The server keeps a clock shift on the session (s.evShift) and on the account's two event records (cd.shift / wn.shift - never saved).
--   (1) sim: a record with a shift lives on that date, a record without one lives on the real date; the shift is not packed
--   (2) EventTab.shiftOf reads "2026-12-03" and refuses nonsense; keyDates = first / last day of every period, in order
--   (3) server: a non-admin cannot turn it on; the admin's countdown / winter views move to that date, the other player's do not;
--       the winter event can really be played by the admin on a preview date; "off" returns to the real date; "evreset" wipes the admin's event record
--  (the game modules run on the test clock, November 2023 - long before both events. EventTab.clock() reads that clock; a bare os.time() in a test is the real one)
local Countdown = req("ReplicatedStorage/shared/lune/sim/countdown")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local DAY = 86400

-- ---- (2) dates ----
do
	local shift = EventTab.shiftOf("2026-12-03")
	expect(typeof(shift) == "number", "a date is read")
	eq(EventTab.dayOf(EventTab.clock() + shift), EventTab.dayAt({ 2026, 12, 3 }), "now + shift = that day")
	eq((EventTab.clock() + shift + EventTab.DATA.tz * 3600) % DAY, 12 * 3600, "... at noon KST (far from both midnights)")
	for _, bad in { "", "12-03", "2026-13-01", "2026-12-40", "2026/12/03", 20261203, true } do
		eq(EventTab.shiftOf(bad), nil, "not a date: " .. tostring(bad))
	end
	local days = EventTab.keyDates()
	expect(#days >= 4, "key dates: " .. #days)
	for i = 2, #days do
		expect(EventTab.dayAt(days[i]) > EventTab.dayAt(days[i - 1]), "key dates are in order, none twice")
	end
	local cd, wn = EventTab.find("countdown"), EventTab.find("winter")
	eq(EventTab.dayAt(days[1]), EventTab.dayAt(cd.spans[1].from), "the first key date = the countdown's first day")
	-- (2026-12-18 S804: 「the winter event's last day」 → 모든 기간 가운데 가장 늦은 끝 날 — S800 친구 초대 이벤트(받기 마감 2027-02-10)가 겨울 이벤트(01-31)보다 늦게 끝나 이 줄만 낡았다)
	local lastDay = EventTab.dayAt(wn.spans[#wn.spans].to)
	for _, e in EventTab.DATA.list do
		for _, sp in e.spans do
			lastDay = math.max(lastDay, EventTab.dayAt(sp.to))
		end
	end
	eq(EventTab.dayAt(days[#days]), lastDay, "the last key date = the latest last day of all periods")
	for _, day in days do
		expect(#EventTab.list(EventTab.clock() + (EventTab.shiftOf(("%04d-%02d-%02d"):format(day[1], day[2], day[3])) :: number)) >= 1, ("on %02d-%02d at least one banner is open"):format(day[2], day[3]))
	end
	eq(#EventTab.list(), 0, "today (2023) no banner is open")
end

-- ---- (1) sim ----
do
	local a, b = Countdown.new(), Countdown.new()
	a.shift = EventTab.shiftOf("2026-11-26")
	eq(Countdown.view(a).phase, "count", "with a shift: the countdown is running")
	eq(Countdown.view(b).phase, "before", "without: not yet")
	expect(Countdown.checkIn(a) == true and a.n == 1, "the shifted record takes a stamp")
	expect(Countdown.checkIn(a) == false and a.n == 1, "one stamp a day")
	expect(Countdown.checkIn(b) == false and b.n == 0, "the unshifted record takes none")
	a.shift = EventTab.shiftOf("2026-11-27")
	expect(Countdown.checkIn(a) == true and a.n == 2, "the next preview day: another stamp")
	a.shift = EventTab.shiftOf("2026-12-03")
	eq(Countdown.ready(a), 2, "on the opening day the stamps can be claimed")
	eq(Countdown.ready(b), 0, "nothing for the other")
	eq(Countdown.pack(a).shift, nil, "the shift is never saved (countdown)")
	local back = Countdown.unpack(Countdown.pack(a))
	expect(back.n == 2 and back.shift == nil, "a saved and reloaded record has the stamps and no shift")
	-- an explicit time still wins
	eq(Countdown.view(a, EventTab.clock()).phase, "before", "an explicit time is used as given")

	local w, v = Winter.new(), Winter.new()
	w.shift = EventTab.shiftOf("2026-12-05")
	expect(Winter.on(Winter.nowOf(w)) and not Winter.on(Winter.nowOf(v)) and not Winter.on(), "the winter event is on only for the shifted record")
	expect(Winter.view(w, nil, 1).on == true and Winter.view(v, nil, 1).on == false, "the views differ")
	-- (2026-11-30: snow collecting was removed - the snow clearing check below shows the same thing)
	expect(Winter.burnPick(w, 7, 20) == true and w.burn == 7, "the shifted record picks a burning character")
	expect(not Winter.burnPick(v, 7, 20), "the other cannot")
	Winter.killed(w, 200)
	Winter.killed(v, 200)
	expect(w.hunt.kills == 200 and v.hunt.kills == 0, "kills count only during the (previewed) event")
	expect(Winter.huntReady(w) == 1 and Winter.huntReady(v) == 0, "snow clearing can be claimed only for the shifted record")
	Winter.count(w, "daily", 1)
	Winter.count(v, "daily", 1)
	expect((w.pass.c.daily or 0) == 1 and (v.pass.c.daily or 0) == 0, "pass missions count only during the (previewed) event")
	eq(Winter.pack(w).shift, nil, "the shift is never saved (winter)")
	eq(Winter.unpack(Winter.pack(w)).shift, nil, "... nor restored")
	w.shift = nil
	expect(not Winter.on(Winter.nowOf(w)) and Winter.view(w, nil, 1).on == false, "shift off: back to the real date")
end

-- ---- (3) server ----
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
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
local TICK = 1 / 20
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local OWNER = 10311679477
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	return p, World.session(p)
end
local pa, a = join(OWNER, "운영자미리", "axion")
local pb, b = join(20602, "보통사람", "mooni")
run(1)
local function selfOf(p)
	local last = nil
	for _, m in sent do
		if m.name == "Self" and m.player == p then
			last = m.args[1]
		end
	end
	return last
end
do
	expect(handlers.Admin(pb, "evdate", "2026-12-05") == nil and b.evShift == nil, "a non-admin cannot turn the preview on")
	expect(handlers.Admin(pb, "evreset") == nil, "... nor wipe anything")
	eq(handlers.Countdown(pa, "view").view.phase, "before", "the admin on the real date: before the countdown")
	eq(handlers.Winter(pa, "view", false).view.on, false, "... and before the winter event")
	local bad = handlers.Admin(pa, "evdate", "12-05")
	expect(bad ~= nil and bad.ok == false and a.evShift == nil, "a broken date is refused")
	-- the countdown
	table.clear(sent)
	local on = handlers.Admin(pa, "evdate", "2026-11-26")
	expect(on.ok and typeof(a.evShift) == "number", "the admin turns the preview on: " .. tostring(on.msg))
	local me = selfOf(pa)
	expect(me ~= nil and me.evShift == a.evShift and me.admin ~= nil, "the admin's screen is told the shift")
	eq(handlers.Countdown(pa, "view").view.phase, "count", "the admin sees the countdown running")
	eq(handlers.Countdown(pb, "view").view.phase, "before", "the other player does not")
	expect(selfOf(pb) == nil or selfOf(pb).evShift == nil, "the other player's screen has no shift")
	expect(Countdown.checkIn(a.acct.cd) == true, "the admin's account takes a stamp on the preview date")
	-- the opening day: claim
	handlers.Admin(pa, "evdate", "2026-12-03")
	local cv = handlers.Countdown(pa, "view").view
	expect(cv.phase == "claim" and cv.n == 1 and cv.got == 0, "on the opening day the stamp can be claimed")
	eq(selfOf(pa).cdReady, 1, "the yellow dot count follows the preview date")
	-- the winter event
	local wv = handlers.Winter(pa, "view", false)
	expect(wv ~= nil and wv.view.on == true, "the admin sees the winter event open")
	eq(handlers.Winter(pb, "view", false).view.on, false, "the other player does not")
	a.acct.wn.hunt.kills, a.acct.wn.hunt.wk = 200, Winter.weekOf(Winter.nowOf(a.acct.wn))
	local got = handlers.Winter(pa, "hunt", false)
	expect(got ~= nil and got.ok == true, "the admin can really clear snow on the preview date: " .. tostring(got and got.msg))
	local no = handlers.Winter(pb, "hunt", false)
	expect(no ~= nil and no.ok ~= true, "the other player cannot")
	expect(a.acct.wn.hunt.all == 1 and (b.acct.wn == nil or b.acct.wn.hunt.all == 0), "only the admin's record changed")
	-- the record keeps the shift even when it is rebuilt
	a.acct.wn = Winter.unpack(Winter.pack(a.acct.wn))
	eq(a.acct.wn.shift, nil, "a rebuilt record has no shift")
	handlers.Winter(pa, "view", false)
	run(1.2)
	handlers.Admin(pa, "evdate", "2026-12-04")
	expect(a.acct.wn.shift == a.evShift and a.acct.cd.shift == a.evShift, "the shift is put back on both records")
	-- off
	local off = handlers.Admin(pa, "evdate", "")
	expect(off.ok and a.evShift == nil and a.acct.wn.shift == nil and a.acct.cd.shift == nil, "off: no shift anywhere")
	eq(handlers.Winter(pa, "view", false).view.on, false, "back on the real date: the winter event is closed")
	eq(handlers.Countdown(pa, "view").view.phase, "before", "... and the countdown has not started")
	eq(selfOf(pa).evShift, nil, "the screen is told")
	-- wipe
	local wiped = handlers.Admin(pa, "evreset")
	expect(wiped.ok and a.acct.wn.hunt.all == 0 and a.acct.cd.n == 0, "evreset wipes the admin's event record")
	-- saved data never carries the shift
	handlers.Admin(pa, "evdate", "2026-12-05")
	World.saveAll()
	local saved = disk[OWNER]
	local function hasShift(t, depth)
		if typeof(t) ~= "table" or depth > 6 then
			return false
		end
		for k, v in t do
			if k == "shift" or hasShift(v, depth + 1) then
				return true
			end
		end
		return false
	end
	expect(saved ~= nil and not hasShift(saved, 0), "the saved account has no shift field")
	handlers.Admin(pa, "evdate", "")
end
