-- 달돈 마켓을 여럿이 · 서버 둘에서 · 같은 때에 · 아무렇게나 쓴다(2026-12-23 S847 — 101_lune_market_fuzz와 같은 까닭).
--  저장소가 느리고 가끔 고장 나고(못 쓴다 · 써 놓고 답이 없다 · 못 읽는다 · 계정을 저장하지 못한다), 서버가 갑자기 꺼지기도 한다(그 순간의 일은 끝나지 않는다 — 저장한 것만 남는다).
--  끝에 모두가 받을 것을 받으면: 달돈의 합은 처음과 같고 · 루나의 합은 처음에서 수수료만큼만 준다(늘지도 사라지지도 않는다) · 맡긴 채 남은 것이 없다.
local function json(v)
	if typeof(v) ~= "table" then
		return v
	end
	local n = 0
	for _ in v do
		n += 1
	end
	local array = n > 0 and #v == n
	local out = {}
	for k, x in v do
		out[if array then k else tostring(k)] = json(x)
	end
	return out
end
local disk, boards, names = {}, {}, {}
local fail = { save = false, update = false :: any, read = false }
local SLOW = 0.4
local function halt() -- 꺼진 서버의 일은 여기서 멈춘 채 끝난다
	coroutine.yield()
	error("꺼진 서버가 다시 돌았다")
end
local function server()
	local keep = clock.now
	RESET()
	clock.now = keep
	local handlers, me = {}, { dead = false }
	MOCK("ReplicatedStorage/shared/lune/net/net", { FireClient = function() end, OnServer = function(name, fn) handlers[name] = fn end })
	SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local cache = {}
	MOCK("ServerScriptService/server/lune/modules/store", {
		lock = function() return true end, unlock = function() end,
		loadAccount = function(id) return json(disk[id]) end,
		saveAccount = function(id, value)
			local text = json(value)
			if me.slow then
				task.wait(SLOW / 2)
			end
			if me.dead then
				halt()
			elseif fail.save then
				return false
			end
			disk[id] = text
			return true
		end,
		loadOld = function() return nil end,
		nameOwner = function(key) return names[key] end,
		claimName = function(key, id) names[key] = id return true end,
		freeName = function(key) names[key] = nil end,
		rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
		marketRead = function(key, fresh)
			task.wait(SLOW)
			if me.dead then
				halt()
			elseif fail.read then
				return false, nil
			end
			local c = cache[key]
			if not fresh and c and clock.now - c.at < 4 then
				return true, json(c.v)
			end
			cache[key] = { at = clock.now, v = json(boards[key]) }
			return true, json(boards[key])
		end,
		marketUpdate = function(key, fn)
			task.wait(SLOW)
			if me.dead and not me.last then
				halt()
			elseif fail.update == "before" then
				return false, nil, nil, nil
			end
			local new, a, b = fn(json(boards[key]))
			if new ~= nil then
				boards[key] = json(new)
			end
			if me.dead then
				halt() -- (적은 순간에 꺼졌다 — 장부에는 남았다)
			elseif fail.update == "after" then
				return false, nil, nil, nil
			end
			return true, a, b, json(boards[key])
		end,
	})
	local sv = { World = req("ServerScriptService/server/lune/modules/world"), h = handlers, me = me }
	req("ReplicatedStorage/shared/lune/data/moonmarket.generated").mineLog = 1000000 -- (수수료를 모두 세려고)
	req("ReplicatedStorage/shared/lune/data/moonmarket.generated").on = true -- (연 뒤의 시험)
	req("ReplicatedStorage/shared/lune/data/moonmarket.generated").perDay = 1000000
	sv.World.start()
	return sv
end

local function runSeed(seed: number, steps: number)
	table.clear(disk)
	table.clear(boards)
	table.clear(names)
	fail.save, fail.update, fail.read = false, false, false
	local rng = Random.new(seed)
	local servers = { server(), server() }
	local spare = {} -- (꺼진 서버를 갈아 끼울 것 — 미리 띄운다: RESET은 다른 서버가 기다리던 일까지 지운다)
	for i = 1, 8 do
		spare[i] = server()
	end
	local UNIT = req("ReplicatedStorage/shared/lune/sim/moonMarket").UNIT
	local USERS = 5
	local users = {}
	local st = { place = 0, fill = 0, take = 0, crash = 0, calls = 0 }
	local function join(u, k: number)
		local sv = servers[k]
		local p = { UserId = u.id, Name = "user" .. u.id, DisplayName = "user" .. u.id, attrs = {} }
		p.SetAttribute = function(self, key, v) self.attrs[key] = v end
		p.Kick = function() end
		local r = sv.h.Ready(p)
		local cid = r and r.select and r.select.chars[1] and r.select.chars[1].id
		if not cid then
			cid = sv.h.Chars(p, "create", u.name, "riven").id
		end
		sv.h.Chars(p, "enter", cid)
		local s = sv.World.session(p)
		s.scene = "town"
		u.p, u.sv, u.s = p, sv, s
	end
	local function leave(u)
		local sv, p = u.sv, u.p
		u.p, u.sv, u.s, u.leaving = nil, nil, nil, sv
		task.spawn(function()
			sv.World.removePlayer(p)
			if u.leaving == sv then
				u.leaving = nil
			end
		end)
	end
	local function ask(u, action: string, a: any, b: any, c: any)
		local sv, p = u.sv, u.p
		if not sv then
			return
		end
		st.calls += 1
		task.spawn(function()
			local ok, res = pcall(sv.h.MoonMarket, p, action, a, b, c)
			if not ok then
				expect(false, "달돈 마켓의 처리가 오류 없이 끝난다 — " .. tostring(res))
			elseif res and res.ok and st[action] then
				st[action] += 1
			end
		end)
	end
	local luna0, money0 = 0, 0
	for i = 1, USERS do
		local u = { id = 9900 + seed * 10 + i, name = "달" .. ({ "가람", "나래", "다솜", "라온", "마루" })[i] }
		users[i] = u
		join(u, i % 2 + 1)
		u.s.acct.bm.luna, u.s.hero.money = 3000 * i, 40 * UNIT + i
		luna0 += u.s.acct.bm.luna
		money0 += u.s.hero.money
		u.sv.World.removePlayer(u.p) -- (처음의 것을 저장한다)
		join(u, i % 2 + 1)
	end
	for _, sv in servers do
		sv.me.slow = true
	end
	for _ = 1, steps do
		local roll = rng:NextNumber()
		local anyLeaving = false
		for _, u in users do
			anyLeaving = anyLeaving or u.leaving ~= nil
		end
		fail.update = if roll < 0.06 then "before" elseif roll < 0.12 then "after" else false
		fail.read = (roll >= 0.12 and roll < 0.16) or (fail.update == "after" and rng:NextNumber() < 0.5) -- (써 놓고 답이 없는데 다시 읽지도 못한다)
		fail.save = roll >= 0.16 and roll < 0.22 and not anyLeaving
		if roll > 0.95 and #spare > 0 then -- 서버 하나가 갑자기 꺼진다
			local k = rng:NextInteger(1, 2)
			local sv = servers[k]
			sv.me.dead, sv.me.last = true, rng:NextNumber() < 0.5
			st.crash += 1
			for _, u in users do
				if u.sv == sv or u.leaving == sv then
					u.p, u.sv, u.s, u.leaving = nil, nil, nil, nil
				end
			end
			advance(1) -- (멈춘 일들이 멈춘다)
			servers[k] = table.remove(spare)
			servers[k].me.slow = true
		end
		for _ = 1, rng:NextInteger(1, 3) do
			local u = users[rng:NextInteger(1, USERS)]
			if not u.p then
				if not u.leaving and not fail.save then
					join(u, rng:NextInteger(1, 2))
				end
				continue
			end
			local r = rng:NextNumber()
			if r < 0.5 then
				ask(u, "place", if rng:NextNumber() < 0.5 then "b" else "s", rng:NextInteger(80, 120), rng:NextInteger(1, 12))
			elseif r < 0.8 then
				ask(u, "take")
			elseif r < 0.9 then
				ask(u, "view", rng:NextNumber() < 0.5)
			elseif r < 0.95 then
				if not fail.save then
					leave(u)
				end
			elseif r < 0.96 then
				advance(rng:NextInteger(1, 60) * 3600)
			end
		end
		advance(rng:NextNumber(0.1, 1.5))
		fail.save, fail.update, fail.read = false, false, false
	end
	-- 끝: 고장 없이 모두 받는다
	advance(10)
	for _, u in users do
		if not u.p then
			join(u, 1)
		end
	end
	for _ = 1, 3 do
		for _, u in users do
			ask(u, "take")
		end
		advance(6)
	end
	for _, u in users do
		task.spawn(u.sv.World.removePlayer, u.p)
	end
	advance(6)
	local luna, money, fees, filled = 0, 0, 0, { b = 0, s = 0 }
	for _, u in users do
		local d = disk[u.id]
		luna += d.bm.luna
		money += d.chars[1].hero.money
		expect(d.mm.ord == nil, ("씨앗 %d: 맡긴 채 남은 것이 없다"):format(seed))
		for _, e in d.mm.log do
			fees += e.f
			filled[e.s] += e.q
		end
		for _, e in d.bm.log do
			expect(e.l >= 0, "루나는 0 아래로 내려가지 않는다")
		end
	end
	local open = 0
	for _, r in boards.moon1.list do
		open += if r.c ~= 1 then 1 else 0
	end
	expect(open == 0, ("씨앗 %d: 장부에 열린 주문이 남지 않는다(%d)"):format(seed, open))
	expect(money == money0, ("씨앗 %d: 달돈의 합이 그대로다(%+d묶음)"):format(seed, (money - money0) / UNIT))
	expect(luna + fees == luna0, ("씨앗 %d: 루나의 합 + 수수료가 그대로다(%+d)"):format(seed, luna + fees - luna0))
	expect(filled.b == filled.s, ("씨앗 %d: 산 묶음 = 판 묶음(%d · %d)"):format(seed, filled.b, filled.s))
	st.fill = filled.b
	return st
end
local total = { place = 0, fill = 0, take = 0, crash = 0, calls = 0 }
for seed = 1, 6 do
	for k, v in runSeed(seed, 220) do
		total[k] += v
	end
end
print(("달돈 마켓 마구 쓰기: 요청 %d · 주문 %d · 끝내기 %d · 거래된 묶음 %d · 서버가 꺼짐 %d"):format(total.calls, total.place, total.take, total.fill, total.crash))
expect(total.place > 200 and total.fill > 300 and total.crash > 20, "넉넉히 섞였다")
