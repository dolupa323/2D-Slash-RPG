-- 산타 레이드의 서버(2026-12-02 사용자 "크리스마스 만들던거 마저만들자" — 12-01에 드린 안 ①).
--  셈 = shared/lune/sim/santa.luau · 수 = 공방 design/winter.js WINTER.xmas.raid · 화면 = client/lune/santaView.luau.
--  world.luau의 Heartbeat가 0.2초마다 SantaRaid.step(deps, dt, 겨울의 시계)를 부른다(deps = World.snowDeps — 눈싸움과 같은 것 + giveList).
--  크리스마스 동안 판(Santa.slot)이 열리면 산타가 내려오는 마을(spots)마다 산타 하나. 그 맵에 있는 사람에게 판을 보낸다(Santa 패킷 — 처음 · 바뀔 때 · 2초마다).
--  눈덩이(server snowFight.luau)의 표적에 산타가 들고, 맞으면 SantaRaid.land. 쓰러지면 minHits번 넘게 맞힌 사람에게 선물(sim/santa.luau Santa.take · gifts).
--  산타가 던지는 눈덩이 = 마을 눈싸움과 같은 것(체력 1 · 쓰러지지 않는다 — 던진 사람의 번호 -1 = 산타).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Santa = require(lune.sim.santa)
local Snow = require(lune.sim.snowball)
local Xmas = require(lune.sim.xmas)
local Winter = require(lune.sim.winter)
local Format = require(lune.ui.format)

local SantaRaid = {}
local D = Santa.DATA
local W = D.words
SantaRaid.rooms = {} -- [장면] = 산타의 판(sim/santa.luau)
SantaRaid.done = {} -- [장면] = 이미 끝난 판의 번호(같은 판에 다시 내려오지 않게)
SantaRaid.told = nil -- 모두에게 「산타가 내려왔다」를 알린 판의 번호
SantaRaid.rng = Random.new()
SantaRaid.SLACK = 10 -- 눈덩이가 닿을 때 그 자리가 산타의 지금 몸(가로 hitW)에서 이만큼(도트)까지 벗어나 있어도 맞는다
--  (2026-12-02 전면 점검 — 그 전: 「던질 때의 산타 자리에서 10점」을 쟀다. 산타는 초당 26점을 걸어서 0.39초 넘게 날아간 눈덩이(멀리서 던진 것)는 몸에 닿아도 늘 버려졌다)
SantaRaid.SNAP = 2 -- 이 초마다 판을 다시 보낸다(화면의 걷기가 어긋나지 않게)
local calls = 0

local function send(deps, st, player)
	local snap = Santa.snap(st)
	if player then
		deps.fire("Santa", player, st.key, snap)
	else
		deps.toRoom(st.key, "Santa", st.key, snap)
	end
end

local function spawnAt(key: string, id: any, spot, forced: boolean?)
	local st = Santa.new(id, key, spot, forced)
	st.life, st.snapT, st.seen = 0, 0, {}
	SantaRaid.rooms[key] = st
	return st
end

-- 산타가 던진다: 보는 쪽 · 그 맵의 사람들 가운데 처음 닿는 사람(눈싸움의 Snow.hit 그대로) → 그 사람이 아직 그 자리면 체력 -1(1 아래로는 안 내려간다)
local function throw(deps, st)
	local hx, hy = Santa.hand(st)
	local targets, byId = {}, {}
	for _, t in deps.sessions do
		if t.scene == st.key and t.hero and t.hero.alive and t.player and not t.shop then -- (상점 안의 사람은 그 맵에 보이지 않는다 — 맞지 않는다)
			local id = t.player.UserId
			table.insert(targets, { id = id, x = t.hero.x, y = t.hero.y })
			byId[id] = { s = t, x = t.hero.x, y = t.hero.y }
		end
	end
	deps.toRoom(st.key, "SnowFly", st.key, -1, hx, hy, st.dir)
	local id, tt, bx, by = Snow.hit(hx, hy, st.dir, targets)
	if not id then
		return
	end
	local function land()
		local e = byId[id]
		local t = e and e.s
		if not t or t.scene ~= st.key or not t.hero or not t.hero.alive then
			return
		end
		if math.abs(t.hero.x - e.x) > 16 or math.abs(t.hero.y - e.y) > 32 then
			return -- 그새 비켰다
		end
		local dmg = Snow.DATA.dmg
		t.hero.hp = math.max(1, (t.hero.hp or 1) - dmg)
		t.dirty = true
		deps.fire("Hurt", t.player, { dmg = dmg, hp = t.hero.hp, from = "snow", dead = false })
		if deps.sendSelf then
			deps.sendSelf(t)
		end
		deps.toRoom(st.key, "SnowHit", st.key, id, bx, by, dmg, -1)
	end
	if deps.now then
		land()
	else
		task.delay(tt, land)
	end
end

-- 쓰러뜨렸다: 맞힌 사람마다 선물(하루 daily번 · minHits번 넘게) · 쓰러뜨린 수가 sleighAt이면 썰매
local function reward(deps, st)
	for _, p in deps.sessions do
		local uid = p.player and p.player.UserId
		local n = uid and st.hits[uid]
		if n and p.hero and p.acct then
			local at = Winter.clock() + (p.evShift or 0) -- (그 사람의 날짜 — 그 전: 마지막 한 방을 친 사람의 미리 보기 시계로 모두의 하루 횟수를 적었다: 2026-12-02 전면 점검)
			p.acct.wn = p.acct.wn or Winter.new()
			local ok, why = Santa.take(p.acct.wn, n, at)
			local text
			if not ok then
				text = if why == "few" then Format.fill(W.few, { n = D.minHits }) else Format.fill(W.capped, { n = D.daily })
			else
				local list = Santa.gifts(SantaRaid.rng)
				local sleigh = Santa.sleighNow(p.acct.wn)
				if sleigh then
					table.insert(list, { k = "mount", id = D.sleigh })
				end
				if deps.giveList and deps.giveList(p, list) then
					text = Format.fill(W.got, { what = Winter.giftText(list) })
					if sleigh then
						local q = { k = "mount", id = D.sleigh }
						deps.fire("Megaphone", p.player, Format.fill(W.sleigh, { n = D.sleighAt, name = (string.match(Winter.partText(q), "「(.-)」")) or D.sleigh }))
					end
				else
					Santa.undo(p.acct.wn)
					if sleigh then
						p.acct.wn.sr.sl = false
					end
					text = W.full
				end
			end
			p.dirty = true
			deps.fire("Megaphone", p.player, text)
		end
	end
end

-- 0.2초마다(world.luau의 Heartbeat): 판이 열렸으면 산타를 내려보내고 · 걷고 던지고 · 끝난 것을 치운다
function SantaRaid.step(deps, dt: number, at: number)
	local id, age = Santa.slot(at)
	local on = Xmas.on(at) and id ~= nil
	if on and age < D.len - 60 then
		local names = {}
		for key, spot in D.spots do
			if not SantaRaid.rooms[key] and SantaRaid.done[key] ~= id then
				spawnAt(key, id, spot)
				table.insert(names, Santa.place(key))
			end
		end
		if #names > 0 and SantaRaid.told ~= id then
			SantaRaid.told = id
			table.sort(names)
			local text = Format.fill(W.come, { place = table.concat(names, " · ") })
			for _, s in deps.sessions do
				if s.hero and s.player then
					deps.fire("Megaphone", s.player, text)
				end
			end
		end
	end
	for key, st in SantaRaid.rooms do
		st.life += dt
		local left
		if st.forced then
			left = D.len - st.life
		else
			left = if id == st.id then D.len - (age or D.len) else 0
		end
		local was = st.ph
		local ev = Santa.step(st, dt, left)
		for _, e in ev do
			if e == "throw" then
				throw(deps, st)
			elseif e == "flee" then
				deps.toRoom(key, "Megaphone", W.gone)
			end
		end
		-- 그 맵에 새로 들어온 사람에게 한 번 · 바뀌었거나 SNAP초가 지나면 모두에게
		local here = {}
		for _, s in deps.sessions do
			if s.player and s.scene == key then
				here[s.player.UserId] = true
				if not st.seen[s.player.UserId] then
					st.seen[s.player.UserId] = true
					send(deps, st, s.player)
				end
			end
		end
		for uid in st.seen do
			if not here[uid] then
				st.seen[uid] = nil
			end
		end
		st.snapT += dt
		if st.ph ~= was or st.snapT >= SantaRaid.SNAP then
			st.snapT = 0
			send(deps, st)
		end
		if st.ph == "over" then
			SantaRaid.rooms[key] = nil
			if not st.forced then -- (관리자가 부른 산타는 판의 번호를 덮어쓰지 않는다 — 덮어쓰면 끝난 판의 산타가 다시 내려왔다: 2026-12-02 전면 점검)
				SantaRaid.done[key] = st.id
			end
		end
	end
end

-- 눈덩이의 표적: 그 맵에 맞을 수 있는 산타가 있으면 그 한 줄(server snowFight.luau가 사람들과 함께 Snow.hit에 넣는다)
function SantaRaid.target(key: any)
	local st = SantaRaid.rooms[key]
	if Santa.open(st) then
		return Santa.target(st)
	end
	return nil
end

-- s의 눈덩이가 산타에게 닿았다(맞은 자리 bx, by — 던질 때의 산타 자리 x0)
function SantaRaid.land(s, key: string, x0: number, bx: number, by: number, deps)
	local st = SantaRaid.rooms[key]
	if not Santa.open(st) or not s.player then
		return
	end
	if math.abs(st.x - bx) > D.hitW + SantaRaid.SLACK then
		return -- 그새 비켰다(눈덩이가 닿은 자리가 산타의 지금 몸 밖)
	end
	local downed = Santa.hit(st, s.player.UserId, D.snow)
	deps.toRoom(key, "SnowHit", key, 0, bx, by, D.snow or 1, s.player.UserId)
	send(deps, st)
	st.snapT = 0
	if downed then
		deps.toRoom(key, "Megaphone", W.down)
		reward(deps, st)
	end
end

-- s의 스킬 타 하나(hit.box = { 앞1, 앞2, 위, 아래 } — 맞는 순간의 자리 x, y · 보는 쪽 dir)가 산타에게 닿았는가 → 닿았으면 1을 센다(2026-12-21 S829).
--  skillOps.luau가 스킬의 타마다 부른다(그 맵에 산타가 있을 때만). 한 사람은 skill.every초에 한 번까지(Santa.skillOk). 눈덩이와 같은 알림(SnowHit — 산타의 가슴 높이에 눈가루)
function SantaRaid.skill(s, key: string, hit, x: number, y: number, dir: number, deps, at: number)
	local st = SantaRaid.rooms[key]
	local box = hit and hit.box
	if not Santa.open(st) or not s.player or typeof(box) ~= "table" then
		return
	end
	local xa, xb = x + dir * box[1], x + dir * box[2]
	if not Santa.touches(st, math.min(xa, xb), math.max(xa, xb), y - box[3], y + box[4]) then
		return
	end
	if not Santa.skillOk(st, s.player.UserId, at) then
		return
	end
	local downed = Santa.hit(st, s.player.UserId, 1)
	deps.toRoom(key, "SnowHit", key, 0, st.x, st.spot.y - D.hitH / 2, 1, s.player.UserId)
	send(deps, st)
	st.snapT = 0
	if downed then
		deps.toRoom(key, "Megaphone", W.down)
		reward(deps, st)
	end
end

-- 관리자: 지금 맵에 산타를 바로 부른다(날짜와 상관없이 — 확인용 · 보상은 진짜)
function SantaRaid.call(s, deps)
	local key = s.scene
	local spot = Santa.spot(key)
	if not spot or key ~= (string.match(key, "^[^#]+")) then
		return { ok = false, msg = "산타는 초승달 마을 · 은달 항구 · 백석 대광장에만 내려온다" }
	end
	if SantaRaid.rooms[key] then
		return { ok = false, msg = "이 맵에 이미 산타가 있다" }
	end
	calls += 1
	local st = spawnAt(key, "admin" .. calls, spot, true)
	send(deps, st)
	deps.toRoom(key, "Megaphone", W.comeHere)
	return { ok = true, msg = "산타를 불렀다 — " .. Santa.place(key) }
end

return SantaRaid
