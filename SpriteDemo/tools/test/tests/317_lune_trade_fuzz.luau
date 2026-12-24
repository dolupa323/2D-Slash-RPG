-- 1대1 교환을 여럿이 · 서버 둘에서 · 아무렇게나 한다(2026-12-24 S853 — 308_lune_moon_fuzz와 같은 까닭 · 서버의 차례는 modules/tradeOps.luau의 머리글).
--  저장소가 느리고 가끔 고장 나고(못 쓴다 · 써 놓고 답이 없다 · 계정을 저장하지 못한다), 바꾸는 도중에 서버가 갑자기 꺼지거나 사람이 나간다.
--  끝에 모두가 다시 들어오면:
--   · 물건의 수가 처음과 같다(장비 하나하나 · 묶음의 합 — 둘이 되거나 사라지지 않는다. 가방이 차서 경매장 「완료」에 간 것까지)
--   · 달돈의 합 = 처음 − 수수료 · 교환 하나는 두 사람의 기록에 모두 있거나 모두 없다 · 끝나지 않은 채 남은 교환이 없다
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
local GOODS = "bm_exp" -- (상점 경험치 쿠폰 — 경매장에 올릴 수 있는 묶음)
local disk, boards, names = {}, {}, {}
local fail = { save = false :: any, update = false :: any, read = false }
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
			elseif fail.save == true or fail.save == id then
				return false
			elseif fail.save == -id then -- (적었는데 답이 없다)
				disk[id] = text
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
		marketRead = function(key)
			task.wait(SLOW)
			if me.dead then
				halt()
			elseif fail.read then
				return false, nil
			end
			return true, json(boards[key])
		end,
		marketUpdate = function(key, fn)
			task.wait(SLOW)
			if me.dead and not me.last then
				halt()
			elseif fail.update == "before" then
				return false, nil, nil, nil
			end
			if me.dead then
				task.wait(me.late) -- (꺼지는 순간에 보낸 것이 한참 뒤에야 저장소에 닿는다 — 그 사이에 한 사람이 먼저 들어와 매듭지었을 수 있다)
			end
			local new, a, b = fn(json(boards[key]))
			if new ~= nil then
				boards[key] = json(new)
			end
			if me.dead then
				halt() -- (적은 순간에 꺼졌다 — 기록에는 남았다)
			elseif fail.update == "after" then
				return false, nil, nil, nil
			end
			return true, a, b, json(boards[key])
		end,
	})
	local sv = { World = req("ServerScriptService/server/lune/modules/world"), h = handlers, me = me }
	sv.ops = req("ServerScriptService/server/lune/modules/tradeOps")
	sv.Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	sv.Items = req("ReplicatedStorage/shared/lune/sim/items")
	local D = req("ReplicatedStorage/shared/lune/data/trade.generated")
	D.on, D.logMax, D.resend, D.again = true, 1000000, 0, 0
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
	local spare = {}
	for i = 1, 16 do
		spare[i] = server()
	end
	local USERS = 6
	local users = {}
	local st = { ask = 0, run = 0, done = 0, crash = 0, leave = 0 }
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
		s.scene, s.loading = "town", nil -- (맵을 다 읽었다)
		u.p, u.sv, u.s = p, sv, s
	end
	local function leave(u)
		local sv, p = u.sv, u.p
		u.p, u.sv, u.s, u.leaving = nil, nil, nil, sv
		st.leave += 1
		task.spawn(function()
			sv.World.removePlayer(p)
			if u.leaving == sv then
				u.leaving = nil
			end
		end)
	end
	local function ask(u, ...)
		local sv, p = u.sv, u.p
		if not sv then
			return
		end
		task.spawn(function(...)
			local ok, res = pcall(sv.h.Trade, p, ...)
			if not ok then
				expect(false, "교환의 처리가 오류 없이 끝난다 — " .. tostring(res))
			end
		end, ...)
	end
	-- 온 세상의 것을 센다(가방 + 끝나지 않은 교환 + 경매장에 맡긴 것)
	local function census()
		local money, goods, gear = 0, 0, {}
		for _, u in users do
			local h, a = u.s.hero, u.s.acct
			money += h.money
			goods += u.sv.Bag.count(h, GOODS)
			for i = 1, u.sv.Bag.size(h) do
				local it = h.gear[i]
				if it and it.stage == 100 then -- (시험이 넣은 장비 — 별과 성능으로 구별한다)
					local key = it.star * 10 + it.q
					gear[key] = (gear[key] or 0) + 1
				end
			end
			for _, hd in a.market.list do
				if hd.it.g == GOODS then
					goods += hd.it.n
				elseif hd.it[2] == 100 then
					local key = hd.it[4] * 10 + hd.it[3]
					gear[key] = (gear[key] or 0) + 1
				end
			end
		end
		return money, goods, gear
	end
	for i = 1, USERS do
		local u = { id = 7700 + seed * 10 + i, name = "교환" .. ({ "가", "나", "다", "라", "마", "바" })[i] }
		users[i] = u
		join(u, i % 2 + 1)
		local h = u.s.hero
		h.level, h.money = 100, 1000003 * i
		for k = 1, 3 do -- (사람마다 장비 셋 — 온 세상에 하나씩뿐인 별 · 성능)
			local it = u.sv.Items.make("hat", 100, k, nil)
			it.star = i
			expect(u.sv.Bag.add(h, it) ~= nil, "장비를 넣는다")
		end
		expect(u.sv.Bag.give(h, GOODS, 7 * i), "묶음을 넣는다")
		if i == 1 then -- (한 사람은 장비 탭이 거의 찼다 — 자리가 모자란 교환 · 경매장 「완료」)
			while u.sv.Bag.free(h, "gear") > 1 do
				u.sv.Bag.add(h, u.sv.Items.make("shoes", 1, 1, nil))
			end
		end
		u.sv.World.removePlayer(u.p)
		join(u, i % 2 + 1)
	end
	local money0, goods0, gear0 = census()
	for _, sv in servers do
		sv.me.slow = true
	end
	local function step(dt: number)
		advance(dt)
		for _, sv in servers do
			sv.World.now += dt
			for _, u in users do
				if u.sv == sv and u.s and u.s.hero then
					sv.ops.tick(u.s)
				end
			end
		end
	end
	for _ = 1, steps do
		-- 같은 서버의 두 사람이 교환 하나를 처음부터 끝까지
		local k = rng:NextInteger(1, 2)
		local here = {}
		for _, u in users do
			if not u.p and not u.leaving and rng:NextNumber() < 0.5 then -- (두 사람이 같은 때에 돌아오지 않는다)
				join(u, rng:NextInteger(1, 2))
			end
			if u.p and u.sv == servers[k] and not u.s.trade then
				table.insert(here, u)
			end
		end
		if #here >= 2 then
			local a = table.remove(here, rng:NextInteger(1, #here))
			local b = table.remove(here, rng:NextInteger(1, #here))
			ask(a, "ask", b.id)
			ask(b, "answer", if rng:NextNumber() < 0.95 then "accept" else "decline")
			st.ask += 1
			for _, u in { a, b } do
				for _ = 1, rng:NextInteger(0, 4) do
					local r = rng:NextNumber()
					if r < 0.4 then
						ask(u, "put", "gear", rng:NextInteger(1, 12), 1)
					elseif r < 0.7 then
						ask(u, "put", "use", rng:NextInteger(1, 4), rng:NextInteger(1, 5))
					elseif r < 0.9 then
						ask(u, "money", rng:NextInteger(0, 400000))
					else
						ask(u, "pull", rng:NextInteger(1, 3))
					end
				end
			end
			step(2.5) -- (확정할 수 있을 때까지)
			local t = a.s and a.s.trade
			if t then
				-- 고장을 고른다
				local roll = rng:NextNumber()
				fail.update = if roll < 0.1 then "before" elseif roll < 0.2 then "after" else false
				fail.save = if roll >= 0.2 and roll < 0.26 then a.id elseif roll >= 0.26 and roll < 0.32 then b.id elseif roll >= 0.32 and roll < 0.38 then -b.id elseif roll >= 0.38 and roll < 0.42 then -a.id else false
				ask(a, "ok", t.rev)
				ask(b, "ok", t.rev)
				st.run += if t.run then 1 else 0
				if rng:NextNumber() < 0.35 then -- 바꾸는 도중 아무 때나 서버가 꺼진다
					step(if rng:NextNumber() < 0.6 then rng:NextNumber(0.42, 0.78) else rng:NextNumber(0.02, 2.2)) -- (0.4초 = 두 계정을 저장한 때 · 0.8초 = 「이루어졌다」가 적히는 때)
					if #spare > 0 then
						local sv = servers[k]
						sv.me.dead, sv.me.last, sv.me.late = true, rng:NextNumber() < 0.6, rng:NextNumber(0, 9)
						st.crash += 1
						for _, u in users do
							if u.sv == sv or u.leaving == sv then
								u.p, u.sv, u.s, u.leaving = nil, nil, nil, nil
							end
						end
						advance(1)
						servers[k] = table.remove(spare)
						servers[k].me.slow = true
					end
				elseif rng:NextNumber() < 0.2 then -- 도중에 나간다
					step(rng:NextNumber(0.02, 1.2))
					if a.p then
						leave(a)
					end
				end
				if rng:NextNumber() < 0.5 then -- (고장이 바꾸는 내내 이어지지는 않는다)
					step(rng:NextNumber(0.1, 1.5))
					fail.update, fail.save = false, false
				end
			end
		end
		step(rng:NextNumber(0.5, 4))
		fail.save, fail.update, fail.read = false, false, false
	end
	-- 끝: 고장 없이 모두 들어와 매듭짓는다
	step(10)
	for _, u in users do
		if not u.p then
			join(u, 1)
		end
	end
	for _ = 1, 8 do
		step(10)
	end
	-- 모두 나갔다 다시 들어온다(저장된 것으로 본다)
	for _, u in users do
		task.spawn(u.sv.World.removePlayer, u.p)
	end
	advance(10)
	for _, u in users do
		join(u, 1)
	end
	local money, goods, gear = census()
	local give, get, seen = 0, 0, {}
	for _, u in users do
		local tr = u.s.acct.tr
		expect(tr.out == nil and tr.raw == nil, ("씨앗 %d: 끝나지 않은 채 남은 교환이 없다"):format(seed))
		for _, r in tr.log do
			give += r.give.m
			get += r.get.m
			seen[r.id] = (seen[r.id] or 0) + 1
		end
		expect(u.s.hero.money >= 0, "달돈이 0 아래로 내려가지 않는다")
	end
	for id, n in seen do
		st.done += 1
		expect(n == 2, ("씨앗 %d: 교환 %s은 두 사람의 기록에 모두 있다(%d)"):format(seed, id, n))
		expect(boards["x_" .. id] ~= nil and boards["x_" .. id].st == "done", "저장소의 기록도 「이루어졌다」")
	end
	expect(money == money0 - give + get, ("씨앗 %d: 달돈의 합 = 처음 − 수수료(%+d)"):format(seed, money - (money0 - give + get)))
	expect(goods == goods0, ("씨앗 %d: 묶음의 합이 그대로다(%d → %d)"):format(seed, goods0, goods))
	for key, n in gear0 do
		expect(gear[key] == n, ("씨앗 %d: 장비 %d이 하나 그대로다(%s)"):format(seed, key, tostring(gear[key])))
	end
	for key in gear do
		expect(gear0[key] ~= nil, "없던 장비가 생기지 않는다")
	end
	return st
end
local total = { ask = 0, run = 0, done = 0, crash = 0, leave = 0 }
for seed = 1, 10 do
	for k, v in runSeed(seed, 90) do
		total[k] += v
	end
end
print(("1대1 교환 마구 하기: 신청 %d · 바꾸기 시작 %d · 이루어짐 %d · 서버가 꺼짐 %d · 도중에 나감 %d"):format(total.ask, total.run, total.done, total.crash, total.leave))
expect(total.run > 100 and total.done > 60 and total.crash > 30, "넉넉히 섞였다")
