-- 「달의 계승자」 — 새 캐릭터를 「달빛 버닝」으로 만들어 Lv.150까지 해 보는 가상의 플레이(2026-12-01).
--  사용자 2026-12-01: "유저입장에서 새캐릭터를 생성해서 버닝으로만들어서 모든컨텐츠를 소모하고 150까지 잘되는지 버그없는지 정확히작동하는지 꼼꼼하게 체크해야해"
--  시험 29(1지역 · 2차 전직까지)의 가상 플레이어를 모든 지역으로 넓힌 것 — 진짜 서버의 셈(world.luau) 위에서 화면이 알려 주는 것만 따른다:
--   ① 겨울 이벤트 기간에 「버닝으로」 캐릭터를 만든다(레벨업 1 + 1 · Lv.10부터 150까지) ② 튜토리얼 「달빛 꿈」
--   ③ 돌려줄 퀘스트 → 전직 → 메인 → 부탁(모든 지역 · 크고 주황색인 던전의 문 퀘스트도)을 그 주민에게 걸어가 받고 돌려준다
--   ④ 퀘스트의 맵에서 그 몬스터를 잡는다 · 자리에서 ↑ ⑤ 할 퀘스트가 없으면 내 레벨에 맞는 사냥터에서 ⑥ 배 · 비행선 · 별고래는 그 사람 앞에서 탄다(퀘스트로 잠긴 길은 못 탄다)
--   ⑦ 던전의 문 퀘스트를 끝내면 그 던전에 들어가 진짜 기술로 다 쓰러뜨려 본다 ⑧ 열 레벨마다 버닝의 보상을 받고 · 대장장이에게 들러 그 레벨대의 장비를 만들고 강화한다 ⑨ 물약 · 죽으면 마을로.
--  이 검사가 보는 것 = 「길이 끝까지 이어지는가」: 받지 못하는 퀘스트 · 끝낼 수 없는 일 · 못 가는 맵 · 못 타는 배 · 깨지 못하는 던전 · 오르지 않는 직업을 [P150] 줄로 찍는다.
--  보지 못하는 것: 걸리는 시간과 어려움(경험치를 PLAY150_XP배로 받아 사냥을 줄였다 — 그래서 늘 레벨이 넉넉하다) · 지형(층은 지름길로 옮긴다 — 시험 25가 본다) · 화면.
--  돌리기: LUNE_PLAY150=axion python tools/test/run.py 221_lune_play150 (여러 직업은 쉼표로 · LUNE_PLAY150_TO=150 · LUNE_PLAY150_XP=10 · LUNE_PLAY150_SECS=420). 그냥 돌리면 준비만 본다.
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local G = req("ReplicatedStorage/shared/lune/config/game")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
local QD = req("ReplicatedStorage/shared/lune/data/quests.generated")
local TICK = 1 / 20
local SPEED = G.RUN

if typeof(PLAY150) ~= "string" or PLAY150 == "" then
	-- 늘 도는 짧은 검사: 자료만(던전이 30 ~ 160을 덮고 · 배의 길에 타는 사람이 서 있다)
	for _, r in CITY.voyage.routes do
		local found = false
		for _, n in (SCENES.scenes[r.from] and SCENES.scenes[r.from].npcs) or {} do
			found = found or n.id == r.npc
		end
		expect(found, ("길 %s: 태워 주는 사람 %s이 %s에 서 있다"):format(r.id, tostring(r.npc), tostring(r.from)))
		expect(SCENES.scenes[r.to] ~= nil, ("길 %s: 가는 곳 %s가 있다"):format(r.id, tostring(r.to)))
	end
	return
end

local handlers = {}
local gains = 0
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, _player, data)
		if name == "Gain" and typeof(data) == "table" and data.quest == nil then
			gains += 1
		end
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
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, book = {}, {}
local rankDisk, rankInfo, logs = {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function(board, key, score) rankDisk[board] = rankDisk[board] or {}; rankDisk[board][key] = score end,
	rankRaise = function(board, key, score) local d = rankDisk[board]; if d and d[key] and d[key] < score then d[key] = score end end,
	rankRemove = function(board, key) if rankDisk[board] then rankDisk[board][key] = nil end end,
	rankTop = function() return {} end,
	rankInfoSet = function(key, info) rankInfo[key] = info end,
	rankInfoGet = function(key) return rankInfo[key] end,
	rankInfoRemove = function(key) rankInfo[key] = nil end,
	logAdd = function(key, n) logs[key] = (logs[key] or 0) + (n or 0); return logs[key] end,
	logGet = function(key) return logs[key] or 0 end,
	isOffline = function() return false end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.hoverStep = function() -- (가상의 플레이어는 층을 지름길로 옮긴다 — 시험 29와 같은 까닭)
	return false
end
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local ItemInfo = req("ReplicatedStorage/shared/lune/ui/itemInfo")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Rift = req("ReplicatedStorage/shared/lune/sim/rift")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
-- 겨울 이벤트의 둘째 날 낮(한국 시간 2026-12-04 12:00 = UTC 03:00)부터 — 게임 안의 시간만큼 흐른다
local T0 = os.time({ year = 2026, month = 12, day = 4, hour = 3, min = 0, sec = 0 })
Winter.clock = function()
	return T0 + math.floor(World.now)
end
World.start()

local function person(t)
	t.attrs = {}
	t.SetAttribute = function(self, key, value) self.attrs[key] = value end
	return t
end
local function clock(t: number): string
	return ("%d:%02d"):format(math.floor(t / 3600), math.floor(t % 3600 / 60))
end
local function nameOf(key: string): string
	local sc = SCENES.scenes[SCENES.base(key) or key]
	return (sc and sc.name) or key
end

-- 사냥터(몬스터가 있는 보통 맵 — 던전 · 토벌 · 보스 방 · 보물 방은 뺀다)와 그 몬스터의 가장 낮은 레벨
local GROUNDS = {}
for key, sc in SCENES.scenes do
	if typeof(sc) == "table" and not string.find(key, "#") and #(sc.mobs or {}) > 0 and not sc.dungeon and not sc.rift and not sc.swarm and not sc.vault and sc.region then
		local lo, boss = math.huge, false
		for _, m in sc.mobs do
			lo = math.min(lo, m.lv or math.huge)
			boss = boss or (COMBAT.mobs[m.kind] and COMBAT.mobs[m.kind].boss == true)
		end
		if lo < math.huge and not boss then
			table.insert(GROUNDS, { key = key, lo = lo })
		end
	end
end
table.sort(GROUNDS, function(a, b)
	if a.lo ~= b.lo then
		return a.lo < b.lo
	end
	return a.key < b.key
end)

-- 경험치를 PLAY150_XP배로(사냥을 줄인다 — 길이 이어지는가만 본다)
do
	local real = Hero.gainXp
	Hero.gainXp = function(hero, amount: number)
		return real(hero, amount * PLAY150_XP)
	end
end

local uid = 22100
local function play(class: string, goalLevel: number, budget: number)
	uid += 1
	local wall0 = os.clock()
	local p = person({ UserId = uid, Name = "p150_" .. uid })
	if CLASSES.classes[class] and CLASSES.classes[class].hidden then -- 숨김 직업(궁수 — 가제: 2026-12-23 S845)은 관리자만 만든다 → 이 가상의 사람을 관리자로(만드는 것 말고는 보통 사람과 같은 길)
		req("ServerScriptService/server/lune/modules/admin").IDS[uid] = "test"
	end
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", "버닝" .. uid, class, true)
	local stat = { class = class, burned = made and made.burn == true, kills = 0, deaths = 0, potions = 0, quests = 0, stuck = 0, levels = {}, log = {}, blocks = {}, done = {}, jobs = {}, dungeons = {}, sails = {}, burnGot = 0, crafted = 0, stars = 0 }
	handlers.Chars(p, "enter", made.id)
	local s = World.session(p)
	local h = s.hero
	local t0 = World.now
	-- 막힌 것(받지 못한 퀘스트 · 열리지 않는 문)은 「그때의 판」에만 적는다: 퀘스트를 하나 끝내거나 전직하면 판이 바뀌어 다시 해 본다(메인을 끝내야 열리는 배 · 문이 있다)
	local epoch = 0
	local function board()
		return setmetatable({}, { __index = function() return nil end })
	end
	local skipAt, hopAt = {}, {}
	local skip = setmetatable({}, { __index = function(_, k) return skipAt[k] == epoch end, __newindex = function(_, k, v) skipAt[k] = if v then epoch else nil end })
	local blockedHop = setmetatable({}, { __index = function(_, k) return hopAt[k] == epoch end, __newindex = function(_, k, v) hopAt[k] = if v then epoch else nil end })
	local _ = board
	gains = 0
	local function now(): number
		return World.now - t0
	end
	local function note(text: string)
		table.insert(stat.log, ("%s Lv.%d %s"):format(clock(now()), h.level, text))
	end
	local blockSeen = {}
	local function block(text: string)
		if not blockSeen[text] then
			blockSeen[text] = true
			table.insert(stat.blocks, ("%s Lv.%d %s"):format(clock(now()), h.level, text))
			stat.blockEpoch = stat.blockEpoch or {}
			stat.blockEpoch[#stat.blocks] = epoch
		end
	end

	-- 쓸 기술: 배운 것 가운데 가장 높은 차수의 사냥기 · 보스기(못 쓰는 것으로 드러나면 그 아래 것으로)
	local badSkill = {}
	local function pick(kind: string)
		local best, bestJob = nil, -1
		for id, sk in COMBAT.skills do
			if sk.who == class and sk.type == kind and (h.skills[id] or 0) > 0 and not badSkill[id] and sk.hits and #sk.hits > 0 and (sk.job or 1) > bestJob then
				best, bestJob = id, sk.job or 1
			end
		end
		return best
	end
	-- 사냥기 · 보스기가 따로 없는 직업의 평타(궁수 「마법 화살」 — 1차부터 직업 묶음(kits)이 도는 공격 스킬: COMBAT.cast에만 있고 판정 상자(COMBAT.skills)는 없다 · 2026-12-23 S845)
	local function pickBasic(): string?
		for id, c in COMBAT.cast do
			if c.who == class and c.type == "attack" and (c.job or 1) == 1 and (c.cd or 0) == 0 and (h.skills[id] or 0) > 0 and not badSkill[id] and not COMBAT.skills[id] then
				return id
			end
		end
		return nil
	end
	local function reachOf(id: string): number
		if not COMBAT.skills[id] then
			return 30 -- (묶음이 도는 원거리 평타: 다른 직업의 가장 먼 자리와 같게 선다)
		end
		local reach = 0
		for _, hit in COMBAT.skills[id].hits do
			reach = math.max(reach, hit.box[2])
		end
		return math.min(reach - 10, 30)
	end

	local function potionCount(): number
		local n = 0
		for _, g in Items.data.GOODS do
			if g.kind == "potion" then
				n += Bag.count(h, g.id)
			end
		end
		return n
	end
	local lastLevel, lastJob = h.level, h.job
	local function tickOne()
		do
			local room = World.room(s.scene)
			local danger = room and room.waves ~= nil and #room.waves > 0
			for _, b in (room and room.bosses) or {} do
				danger = danger or b.state == "tell" or b.state == "dash"
			end
			if danger then
				h.invuln = math.max(h.invuln, 0.3)
			end
		end
		World.tick(TICK)
		if h.alive and h.hp < h.maxHp * 0.5 and potionCount() > 0 then
			local c0 = potionCount()
			handlers.Potion(p)
			if potionCount() < c0 then
				stat.potions += 1
			end
		end
		if h.level ~= lastLevel then
			if h.burn == nil and h.level < 150 and h.level >= 10 then
				block(("버닝이 붙어 있지 않다(Lv.%d)"):format(h.level))
			end
			lastLevel = h.level
			handlers.StatAuto(p)
			handlers.SkillAuto(p)
			-- 온오프 사출기를 배웠으면 켠다(딜러로 사냥한다). 무니는 「달빛 전환」을 배운 순간 꺼짐 = 「가호」(힐러)가 되어 대검 기술이 「가호」의 얼굴로 바뀐다 — 그때를 적는다
			if not h.kit.on then
				for id in h.skills do
					if Kit.isToggle(h, id) then
						if class == "mooni" and Kit.grace(h) and not stat.graceAt then
							stat.graceAt = h.level
							note(("「달빛 전환」을 배웠다 — 그 순간 「가호」(힐러) 모드가 되었다(대검 사냥기는 60%% 세기의 빛의 공격으로 바뀐다). 눌러서 「검」으로 켰다"):format())
						end
						handlers.Skill(p, id, 1, h.x, h.y, h.dir or 1)
						break
					end
				end
			end
			table.insert(stat.levels, { level = h.level, t = now(), kills = gains, scene = s.scene, power = Hero.power(h), job = h.job, sp = h.sp, ap = h.ap })
		end
		if h.job ~= lastJob then
			lastJob = h.job
			epoch += 1
			table.insert(stat.jobs, ("%d차 = Lv.%d(%s)"):format(h.job, h.level, clock(now())))
		end
	end
	local function wait(seconds: number)
		for _ = 1, math.ceil(seconds / TICK) do
			tickOne()
		end
	end
	local function walkTo(x: number, y: number): boolean
		if not h.alive then
			return false
		end
		if math.abs(h.y - y) > 2 then
			wait(math.abs(h.y - y) / 48 * 0.9)
			if not h.alive then
				return false
			end
			h.y = y
			s.jumped, s.stale, s.moveAt = false, nil, nil
		end
		local guard = 0
		while math.abs(h.x - x) > 1 do
			if not h.alive then
				return false
			end
			local d = math.clamp(x - h.x, -SPEED * TICK, SPEED * TICK)
			s.jumped, s.stale = true, nil
			handlers.Move(p, h.x + d, h.y, if d >= 0 then 1 else -1)
			tickOne()
			guard += 1
			if guard > 6000 then
				return false
			end
		end
		return h.alive
	end
	local function npcAt(key: string, npcId: string)
		for _, n in (SCENES.scenes[key] and SCENES.scenes[key].npcs) or {} do
			if n.id == npcId then
				return n
			end
		end
		return nil
	end
	-- 길: 문 + 배 · 비행선 · 별고래(태워 주는 사람 앞에서). 막힌 것으로 드러난 길은 빼고 다시 찾는다
	local function edges(from: string)
		local out = {}
		for _, portal in (SCENES.scenes[from] and SCENES.scenes[from].portals) or {} do
			if SCENES.scenes[portal.to] and not SCENES.scenes[portal.to].dungeon and not blockedHop[from .. ">" .. portal.to] then
				table.insert(out, { to = portal.to, portal = portal })
			end
		end
		for _, r in CITY.voyage.routes do
			if r.from == from and not blockedHop[from .. ">" .. r.to] then
				table.insert(out, { to = r.to, sail = r })
			end
		end
		return out
	end
	local function routeNext(from: string, target: string)
		local prev, via, queue = { [from] = from }, {}, { from }
		while #queue > 0 do
			local cur = table.remove(queue, 1)
			if cur == target then
				while prev[cur] ~= from do
					cur = prev[cur]
				end
				return via[cur]
			end
			for _, e in edges(cur) do
				if not prev[e.to] then
					prev[e.to] = cur
					via[e.to] = e
					table.insert(queue, e.to)
				end
			end
		end
		return nil
	end
	local function travel(target: string): boolean
		for _ = 1, 80 do
			local here = SCENES.base(s.scene) or s.scene
			if here == target then
				return true
			end
			if not h.alive then
				return false
			end
			local e = routeNext(here, target)
			if not e then
				block(("길이 없다: %s → %s"):format(nameOf(here), nameOf(target)))
				return false
			end
			if e.portal then
				if not walkTo(e.portal.x, e.portal.y) then
					return false
				end
				local res = handlers.Travel(p, e.to)
				if (SCENES.base(s.scene) or s.scene) ~= e.to then
					blockedHop[here .. ">" .. e.to] = true
					block(("문이 열리지 않는다: %s → %s%s"):format(nameOf(here), nameOf(e.to), if typeof(res) == "table" and (res.msg or res.why) then " — " .. tostring(res.msg or res.why) else if e.portal.done then " (퀘스트 " .. tostring(e.portal.done) .. " 뒤)" else ""))
				end
			else
				local r = e.sail
				local n = npcAt(here, r.npc)
				if not n or not walkTo(n.x + 8, n.y) then
					blockedHop[here .. ">" .. e.to] = true
					block(("태워 주는 사람에게 못 갔다: %s의 %s"):format(nameOf(here), tostring(r.npc)))
				else
					local res = handlers.Sail(p, r.npc)
					if typeof(res) == "table" and res.ok then
						for _ = 1, math.ceil((CITY.voyage.time + 3) / TICK) do
							tickOne()
							if (SCENES.base(s.scene) or s.scene) == r.to then
								break
							end
						end
					end
					if (SCENES.base(s.scene) or s.scene) == r.to then
						if not stat.sails[r.id] then
							stat.sails[r.id] = true
							note(("탔다: %s → %s"):format(nameOf(here), nameOf(r.to)))
						end
					else
						blockedHop[here .. ">" .. e.to] = true
						block(("탈 수 없다: %s → %s — %s"):format(nameOf(here), nameOf(r.to), tostring(typeof(res) == "table" and (res.why or res.msg) or res)))
					end
				end
			end
		end
		return (SCENES.base(s.scene) or s.scene) == target
	end
	local function goNpc(def, npcId: string): boolean
		local key = Quests.npcScene(def, npcId)
		if not key then
			block(("「%s」: 주민 %s이 설 곳이 없다"):format(def.name, tostring(npcId)))
			return false
		end
		if not travel(key) then
			return false
		end
		local n = npcAt(key, npcId)
		if not n then
			block(("「%s」: %s에 주민 %s이 없다"):format(def.name, nameOf(key), tostring(npcId)))
			return false
		end
		return walkTo(n.x + 8, n.y)
	end
	local function tidy()
		for i = 1, Bag.size(h) do
			local it = h.gear[i]
			if it and Bag.canWear(h, it) then
				local cur = h.equip[it.slot]
				if not cur or ItemInfo.wearDiff(it, cur, Hero.specView(h)) > 0 then
					handlers.Item(p, "equip", it.id)
				end
			end
		end
		if Bag.free(h) <= 3 then
			for i = 1, Bag.size(h) do
				local it = h.gear[i]
				if it then
					handlers.Item(p, "dismantle", it.id)
				end
			end
		end
	end
	local function loot(room)
		for _ = 1, 6 do
			local best, bd = nil, 140
			for _, d in room.drops do
				if d.owner == h.id and math.abs(d.y - h.y) <= 24 then
					local dist = math.abs(d.x - h.x)
					if dist < bd then
						best, bd = d, dist
					end
				end
			end
			if not best or not walkTo(best.x, h.y) then
				break
			end
			handlers.Pickup(p, best.id)
			if room.drops[best.id] then
				break
			end
		end
		tidy()
	end
	-- 한 마리와 싸운다(배운 가장 높은 사냥기 · 보스에게는 보스기). 60초(보스 600초) 안에 못 잡으면 그만둔다 — 한 대도 못 깎은 기술은 못 쓰는 것으로 적고 아래 것을 쓴다
	local function fight(mob, limit: number?): boolean
		local began = World.now
		while mob.hp > 0 and h.alive and not mob.away do
			local useId = pick(if mob.boss then "boss" else "mob") or pick("mob") or pick("boss")
				-- (사냥기 · 보스기가 따로 없는 직업 — 궁수: 평타 「마법 화살」 하나를 사냥 · 보스 모두에 쓴다 · 2026-12-23 S845. 그 전에는 「쓸 기술이 없다」로 제자리에서 맴돌아 시험이 끝나지 않았다)
				or pickBasic()
			if not useId then
				block("쓸 기술이 없다")
				return false
			end
			local use, far = COMBAT.skills[useId], reachOf(useId)
			local dir = if mob.x >= h.x then 1 else -1
			local tx = math.clamp(mob.x - far * dir, 8, SCENES.scenes[SCENES.base(s.scene) or s.scene].w * G.TILE - 8)
			if not use and mob.a and mob.b then
				-- 화살은 벽에 막힌다(다른 직업의 투사체와 같다 — 근접 판정은 벽을 보지 않는다): 몬스터가 다니는 발판(a ~ b) 위에 서서 쏜다.
				--  그 전에는 발판 밖(벽 속일 수 있는 자리)에 서서 고갯길 초입의 궁병 하나를 60초 동안 한 대도 못 맞혔다(2026-12-23 S845)
				if tx < mob.a or tx > mob.b then
					local other = mob.x + far * dir
					if other >= mob.a and other <= mob.b then
						tx = other
					else
						tx = math.clamp(tx, mob.a, mob.b)
					end
				end
			end
			if math.abs(h.x - tx) > 6 or math.abs(h.y - mob.y) > 2 then
				if not walkTo(tx, mob.y) then
					return false
				end
				dir = if mob.x >= h.x then 1 else -1
			end
			local hp0 = mob.hp
			if use then
				for i, seg in use.segs do
					handlers.Skill(p, useId, i, h.x, h.y, dir)
					wait(seg.time)
				end
			else -- (묶음이 도는 평타: 첫 구간만 보내면 서버의 묶음이 끝까지 돈다 — 화면이 보내는 것과 같다)
				handlers.Skill(p, useId, 1, h.x, h.y, dir)
				wait(0.6)
			end
			if mob.hp >= hp0 and mob.hp > 0 then
				stat.miss = stat.miss or {}
				stat.miss[useId] = (stat.miss[useId] or 0) + 1
				if stat.miss[useId] >= 12 and (stat.hit and stat.hit[useId] or 0) == 0 then
					badSkill[useId] = true
					block(("기술 %s(%s)이 열두 번 써도 몬스터를 깎지 못했다 — 아래 차수의 기술로 바꾼다"):format(tostring(use and use.name), useId))
				end
			else
				stat.hit = stat.hit or {}
				stat.hit[useId] = (stat.hit[useId] or 0) + 1
			end
			if World.now - began > (limit or (if mob.boss then 600 else 60)) then
				-- 싸움을 시간 안에 못 끝낸 까닭을 적는다(같은 글은 한 번만 — 2026-12-23 S845: 궁수가 2차 뒤로 하나도 못 잡은 까닭을 찾으며)
				local key = ("%s|%s"):format(tostring(mob.kind), useId)
				stat.slow = stat.slow or {}
				if not stat.slow[key] then
					stat.slow[key] = true
					block(("싸움을 %d초 안에 못 끝냈다: %s Lv.%s · 기술 %s · 남은 체력 %d/%d · 나 (%d, %d) · 몬스터 (%d, %d) · 맞힌 판 %d · 헛친 판 %d"):format(
						World.now - began, tostring(mob.kind), tostring(mob.lv), useId, mob.hp, mob.maxHp or -1, h.x, h.y, mob.x, mob.y, stat.hit and stat.hit[useId] or 0, stat.miss and stat.miss[useId] or 0))
				end
				return false
			end
		end
		return mob.hp <= 0
	end
	local function hunt(sceneKey: string, want: string?, seconds: number, done: () -> boolean)
		if not travel(sceneKey) then
			return
		end
		local room = World.room(s.scene)
		local tEnd = World.now + seconds
		while World.now < tEnd and h.alive and not done() do
			local best, bd = nil, math.huge
			for _, mob in room.mobs do
				if mob.hp > 0 and not mob.away and (want == nil or mob.kind == want) then
					local d = math.abs(mob.x - h.x) + math.abs(mob.y - h.y) * 2
					if d < bd then
						best, bd = mob, d
					end
				end
			end
			if best then
				fight(best)
				if h.alive then
					loot(room)
				end
			else
				wait(0.5)
			end
		end
	end
	-- 가까운 그 일을 하는 주민(상점 · 대장장이)에게 — 막히지 않은 길로
	local function goTo(kind: string): boolean
		local start = SCENES.base(s.scene) or s.scene
		local seen, queue, at = { [start] = true }, { start }, 1
		local where, who = nil, nil
		while queue[at] and not where do
			local key = queue[at]
			at += 1
			for _, n in (SCENES.scenes[key] and SCENES.scenes[key].npcs) or {} do
				if Items.data.NPCDO[n.id] == kind then
					where, who = key, n
					break
				end
			end
			for _, e in edges(key) do
				if not seen[e.to] then
					seen[e.to] = true
					table.insert(queue, e.to)
				end
			end
		end
		return where ~= nil and travel(where) and walkTo(who.x + 8, who.y)
	end
	local function shopping()
		local full = Bag.free(h, "etc") <= 4
		if not full and (potionCount() >= 5 or h.money < 60) then
			return
		end
		if not goTo("shop") then
			return
		end
		-- 기타 탭이 차 가면 잡화 상인에게 판다(하는 중인 퀘스트가 모으는 것은 남긴다) — 가방이 가득 차면 퀘스트의 물건을 줍지 못한다
		if full then
			local keep = {}
			for _, id in Quests.active(h.quests) do
				for _, step in Quests.def(id).steps do
					if step.item then
						keep[step.item] = true
					end
				end
			end
			local sold = 0
			for i = 1, Bag.size(h) do
				local it = h.etc[i]
				if it and not keep[it.id] and not keep[it.name] then
					local res = handlers.Item(p, "sell", "etc", i, it.n or 1)
					sold += 1
					local _ = res
				end
			end
			stat.sold = (stat.sold or 0) + sold
			if Bag.free(h, "etc") <= 4 then
				block(("기타 탭이 가득 찼는데 상점에 팔리지 않는다(빈칸 %d)"):format(Bag.free(h, "etc")))
			end
		end
		if potionCount() >= 5 or h.money < 60 then
			return
		end
		local stock = Items.stock("potion1")
		local n = math.min(60, math.floor(h.money * 0.5 / Items.stockPrice(stock, h.level)))
		if n >= 1 then
			handlers.Item(p, "buy", "potion1", n)
		end
	end
	-- 열 레벨마다: 버닝의 보상을 받고(장비 · 물약 · 달가루) · 대장장이에게 들러 그 레벨대의 장비를 만들고 강화한다
	local gearAt = 8
	local function gearUp()
		if h.level < gearAt then
			return
		end
		gearAt = math.floor(h.level / 10) * 10 + 10
		-- 버닝의 레벨 달성 보상(이벤트 창 「버닝」의 받기 — a = 그 칸의 레벨)
		local wv = handlers.Winter(p, "view")
		tidy()
		for i = 1, Bag.size(h) do
			local it = h.gear[i]
			if it and Bag.free(h) < 8 then
				handlers.Item(p, "dismantle", it.id)
			end
		end
		for _, r in Winter.DATA.burn.rewards do
			if h.level >= r.lv then
				local before = Winter.burnReady(s.acct.wn, s.cid, h.level, Winter.clock())
				if before > 0 then
					local res = handlers.Winter(p, "burnTake", r.lv)
					local after = Winter.burnReady(s.acct.wn, s.cid, h.level, Winter.clock())
					if after < before then
						stat.burnGot += 1
					elseif not (s.acct.wn.burnGot and s.acct.wn.burnGot[r.lv]) then
						block(("버닝 보상 Lv.%d을 받지 못했다 — %s"):format(r.lv, tostring(typeof(res) == "table" and (res.msg or res.why) or res)))
					end
				end
			end
		end
		local _ = wv
		tidy()
		if not goTo("smith") then
			block("대장장이에게 가지 못했다")
			return
		end
		local stage = math.max(1, math.floor(h.level / 10) * 10)
		for _, slot in { "weapon", "hat", "suit", "glove", "shoes" } do
			local cur = h.equip[slot]
			if not cur or cur.stage < stage then
				local used = Bag.used(h, "gear")
				handlers.Item(p, "craft", ("c%d_%s"):format(stage, slot))
				if Bag.used(h, "gear") > used then
					stat.crafted += 1
				end
			end
		end
		tidy()
		for _, slot in { "weapon", "suit", "hat", "glove", "shoes" } do
			for _ = 1, 8 do
				local it = h.equip[slot]
				if not it then
					break
				end
				local info = Items.enhanceInfo(it, false, h.forged ~= true and it.star == 0)
				if not info.can or h.dust < info.dust or it.star >= 7 then
					break
				end
				local star = it.star
				handlers.Item(p, "enhance", it.id, false)
				local after = h.equip[slot]
				if not after then
					tidy()
					break
				elseif after.star > star then
					stat.stars += 1
				end
			end
		end
		-- 장비의 레벨대가 내 레벨보다 스무 레벨 넘게 처지면 적는다(그 레벨대의 장비를 얻는 길이 끊겼다는 신호)
		for _, slot in { "weapon", "suit" } do
			local it = h.equip[slot]
			if not it or it.stage < stage - 20 then
				block(("Lv.%d인데 %s의 레벨대가 %s — 그 레벨대의 장비를 얻지 못했다"):format(h.level, slot, tostring(it and it.stage)))
			end
		end
	end
	-- 던전: 문 퀘스트를 끝낸 던전에 들어가 진짜 기술로 다 쓰러뜨린다(하루 한 번 — 처음 한 번만 본다)
	local function dungeons()
		for _, t in Rift.DUNGEON.tiers do
			local q = h.quests[t.quest]
			if q and q.done and not stat.dungeons[t.id] and h.level >= t.lv and h.level <= t.lvMax then
				stat.dungeons[t.id] = "못 들어감"
				if travel(t.door.scene) and walkTo(t.door.x - 30, SCENES.scenes[t.door.scene].spawn.y) then
					-- (문의 높이: 문이 선 줄로 — 문 앞의 손 대는 자리와 같은 높이)
					local qd = Quests.def(t.quest)
					if qd and qd.steps[1] and qd.steps[1].y then
						walkTo(t.door.x - 30, qd.steps[1].y)
					end
					local xp0, lv0 = h.xp, h.level
					local res = handlers.Rift(p, "enter", t.id, false)
					if (SCENES.base(s.scene) or s.scene) == t.id then
						local room = World.room(s.scene)
						local began = World.now
						local R = room.rift
						while h.alive and R.state ~= "clear" and R.state ~= "fail" and World.now - began < Rift.DUNGEON.time + 30 do
							local best, bd = nil, math.huge
							for _, mob in room.mobs do
								if mob.wave and mob.hp > 0 and not mob.away then
									local d = math.abs(mob.x - h.x)
									if d < bd then
										best, bd = mob, d
									end
								end
							end
							if best then
								fight(best, 40)
							else
								wait(0.3)
							end
						end
						local took = World.now - began
						stat.dungeons[t.id] = ("%s · %d초 · 남은 %d/%d · 경험치 %s"):format(R.state, math.floor(took), R.left or -1, R.total or -1, if h.level > lv0 or h.xp > xp0 then "받음" else "없음")
						if R.state ~= "clear" then
							block(("던전 「%s」을 끝내지 못했다(%s · %d초 · 남은 %d)"):format(t.name, tostring(R.state), math.floor(took), R.left or -1))
						elseif not (h.level > lv0 or h.xp > xp0) then
							block(("던전 「%s」을 끝냈는데 경험치가 오르지 않았다"):format(t.name))
						end
						-- 문 앞으로 돌아온다(back초 뒤)
						for _ = 1, math.ceil((Rift.DUNGEON.back + 6) / TICK) do
							tickOne()
							if (SCENES.base(s.scene) or s.scene) ~= t.id then
								break
							end
						end
						if (SCENES.base(s.scene) or s.scene) == t.id then
							block(("던전 「%s」에서 나오지 못했다"):format(t.name))
							handlers.Return(p)
						end
						if not h.alive then
							block(("던전 「%s」에서 쓰러졌다"):format(t.name))
						end
					else
						block(("던전 「%s」에 들어가지 못했다 — %s"):format(t.name, tostring(typeof(res) == "table" and (res.msg or res.why or res.err) or res)))
					end
				end
				return true
			end
		end
		return false
	end
	local function accept(def, giver, label: string): boolean
		if goNpc(def, giver) then
			-- 받아 둔 퀘스트가 가득(Quests.MAX_ACTIVE)이면 이 검사가 끝낼 수 없어 미뤄 둔 것(파티 보스 · 막힌 일)을 그만둔다 — 사람도 그렇게 자리를 비운다
			--  (2026-12-01 밤 최종 점검: 그 전에는 그런 퀘스트가 열 칸을 차지해 Lv.59부터 새 퀘스트를 하나도 받지 못했다 — 게임이 아니라 이 검사의 가상 플레이어의 일)
			if #Quests.active(h.quests) >= Quests.MAX_ACTIVE then
				for _, id in Quests.active(h.quests) do
					if skip[id] and #Quests.active(h.quests) >= Quests.MAX_ACTIVE then
						handlers.Quest(p, "drop", id)
						stat.dropped = (stat.dropped or 0) + 1
					end
				end
			end
			local res = handlers.Quest(p, "accept", def.id)
			if h.quests[def.id] then
				note(("%s「%s」 받음"):format(label, def.name))
			else
				skip[def.id] = true
				local n = npcAt(SCENES.base(s.scene) or s.scene, giver)
				local sc = SCENES.scenes[SCENES.base(s.scene) or s.scene]
				block(("%s「%s」(Lv.%d)을 받지 못했다 — 대답 %s · 상태 %s · 주는 사람 %s까지 %s점 · 지금 %s · 받아 둔 퀘스트 %d/%d · 이 지역에서 주나 %s"):format(label, def.name, def.lv or 0, tostring(typeof(res) == "table" and (res.msg or res.why) or res),
					tostring(Quests.state(h.quests, h.level, def.id)), tostring(giver), tostring(n and math.floor(math.abs(n.x - h.x) + math.abs(n.y - h.y))), nameOf(s.scene),
					#Quests.active(h.quests), Quests.MAX_ACTIVE, tostring(sc ~= nil and Quests.givesIn(def, sc.region, sc.also))) .. (if #Quests.active(h.quests) >= Quests.MAX_ACTIVE then " · 받아 둔 것 " .. table.concat(Quests.active(h.quests), ",") else "")) -- (받아 둔 수 · 지역 — 2026-12-01 밤 최종 점검: 서버는 까닭을 돌려주지 않는다)
			end
		else
			skip[def.id] = true
			block(("%s「%s」(Lv.%d)을 주는 %s에게 가지 못했다"):format(label, def.name, def.lv or 0, tostring(giver)))
		end
		return true
	end
	local function questRound(): boolean
		for _, id in Quests.active(h.quests) do
			if Quests.state(h.quests, h.level, id) == "ready" and not skip[id] then
				local def = Quests.def(id)
				if goNpc(def, def.endNpc) then
					local res = handlers.Quest(p, "complete", id)
					if h.quests[id] and h.quests[id].done then
						stat.quests += 1
						stat.done[id] = true
						epoch += 1
						note(("「%s」 끝"):format(def.name))
					else
						skip[id] = true
						block(("「%s」을 돌려주지 못했다 — %s"):format(def.name, tostring(typeof(res) == "table" and (res.msg or res.why) or res)))
					end
				else
					skip[id] = true
					block(("「%s」을 돌려줄 %s에게 가지 못했다"):format(def.name, tostring(def.endNpc)))
				end
				return true
			end
		end
		for _, job in Quests.openJobs(h.quests, h.level) do
			if not skip[job.id] then
				return accept(job, job.giver, "전직 ")
			end
		end
		local def, why = Quests.nextMain(h.quests, h.level)
		if def and why == "open" and not def.auto and not skip[def.id] then
			return accept(def, def.giver, "메인 ")
		end
		for _, side in Quests.openSides(h.quests, h.level) do
			if not skip[side.id] then
				return accept(side, side.giver, "부탁 ")
			end
		end
		return false
	end
	local function todo()
		for _, id in Quests.active(h.quests) do
			local def, st = Quests.def(id), h.quests[id]
			if not skip[id] then
				for i, step in def.steps do
					if (st.c[i] or 0) < step.n then
						return def, step, i
					end
				end
			end
		end
		return nil
	end
	local function ground(): string
		local pickKey = GROUNDS[1].key
		for _, g in GROUNDS do
			if g.lo <= h.level and not skip["ground:" .. g.key] then
				pickKey = g.key
			end
		end
		return pickKey
	end

	-- 튜토리얼 「달빛 꿈」
	do
		local Tut = req("ReplicatedStorage/shared/lune/sim/tutorial")
		if Tut.isDream(s.scene) then
			local C = Tut.dataOf(h.tut) -- (아르테는 「마지막 싸움」 — 2026-12-26 S864)
			local sc = SCENES.scenes[C.scene]
			local guard = 0
			while not h.tut.done and guard < 80 and h.alive do
				guard += 1
				local def = Tut.current(h.tut)
				local kind, step = Tut.kind(def), h.tut.step
				if kind == "zone" then
					for _, z in sc.tut do
						if z.id == def.check.zone then
							walkTo((z.a + z.b) / 2, z.y)
						end
					end
					handlers.Tut(p, "done", step)
				elseif kind == "talk" then
					local n = npcAt(C.scene, def.check.talk)
					if n then
						walkTo(n.x + 8, n.y)
					end
					handlers.Tut(p, "done", step)
				elseif Tut.CLIENT[kind] then
					if kind == "walk" then
						walkTo(h.x + def.check.walk + 8, h.y)
					end
					handlers.Tut(p, "done", step)
				elseif kind == "kill" or kind == "pickup" then
					hunt(C.scene, nil, 120, function()
						return h.tut.step ~= step
					end)
				elseif kind == "potion" then
					handlers.Potion(p)
				elseif kind == "stat" then
					handlers.StatAuto(p)
				elseif kind == "sp" then
					handlers.SkillAuto(p)
				elseif kind == "exit" then
					travel(C.exit)
				end
				if h.tut.step == step and not h.tut.done then
					wait(0.2)
				end
			end
			if not h.tut.done then
				block("튜토리얼 「달빛 꿈」에서 깨지 못했다")
			end
		end
	end
	note("시작" .. (if stat.burned then " — 버닝 캐릭터" else " — 버닝이 아니다"))
	local idle = 0
	while now() < 3000 * 3600 and os.clock() - wall0 < budget do
		if h.level >= goalLevel and not stat.reachedAt then
			stat.reachedAt = now()
			stat.reachedKills = gains
			note(("Lv.%d에 닿았다 — 남은 퀘스트를 마저 한다"):format(h.level))
		end
		if h.level >= goalLevel + 12 then
			break
		end
		if not h.alive then
			stat.deaths += 1
			note(("쓰러짐 — %s"):format(nameOf(s.scene)))
			local guard = 0
			while not Hero.canReturn(h) and guard < 400 do
				World.tick(TICK)
				guard += 1
			end
			handlers.Return(p)
			if not h.alive then
				block("쓰러진 뒤 마을로 돌아오지 못했다")
				break
			end
			continue
		end
		shopping()
		gearUp()
		if not h.alive then
			continue
		end
		if dungeons() then
			continue
		end
		if questRound() then
			continue
		end
		local def, step, index = todo()
		if def and step.type == "use" then
			if travel(def.scene) and walkTo(step.x - 10, step.y) then
				handlers.Quest(p, "use", def.id)
				if h.quests[def.id] and h.quests[def.id].done and not stat.done[def.id] then
					stat.quests += 1
					stat.done[def.id] = true
					epoch += 1
					note(("「%s」 끝(그 자리에서)"):format(def.name))
				end
				if not h.quests[def.id].done and (h.quests[def.id].c[index] or 0) < step.n then
					skip[def.id] = true
					stat.stuck += 1
					block(("「%s」: %s의 자리(%d, %d)에서 ↑가 듣지 않았다"):format(def.name, nameOf(def.scene), step.x, step.y))
				end
			else
				skip[def.id] = true
				stat.stuck += 1
				block(("「%s」: 자리가 있는 %s에 가지 못했다"):format(def.name, nameOf(def.scene)))
			end
		elseif def and step.type == "meet" then
			-- 처음 인사(은달 항구의 사람들 — 그 사람 앞에서): 그 사람이 선 맵을 찾아간다
			local where = nil
			for key, sc in SCENES.scenes do
				if typeof(sc) == "table" and not string.find(key, "#") and npcAt(key, step.npc) then
					where = key
					break
				end
			end
			local n = where and npcAt(where, step.npc)
			if n and travel(where) and walkTo(n.x + 8, n.y) then
				local res = handlers.Bond(p, "meet", step.npc)
				if (h.quests[def.id].c[index] or 0) < step.n then
					skip[def.id] = true
					stat.stuck += 1
					block(("「%s」: %s 만나기가 세어지지 않았다 — %s"):format(def.name, tostring(step.name), tostring(typeof(res) == "table" and (res.why or res.msg) or res)))
				end
			else
				skip[def.id] = true
				stat.stuck += 1
				block(("「%s」: %s(%s)을 만나러 가지 못했다(%s)"):format(def.name, tostring(step.name), tostring(step.npc), tostring(where and nameOf(where))))
			end
		elseif def and step.type == "visit" then
			if not travel(step.at) or (h.quests[def.id].c[index] or 0) < step.n then
				skip[def.id] = true
				stat.stuck += 1
				block(("「%s」: %s 들르기가 되지 않았다"):format(def.name, nameOf(step.at)))
			end
		elseif def and step.type == "beat" then
			skip[def.id] = true
			stat.party = stat.party or {}
			table.insert(stat.party, def.name)
		elseif def then
			local st = h.quests[def.id]
			local c0 = st.c[index] or 0
			local mobDef = step.mob and COMBAT.mobs[step.mob]
			if not mobDef then
				skip[def.id] = true
				stat.stuck += 1
				block(("「%s」: 일 %d(%s)을 이 검사가 할 줄 모른다(type %s)"):format(def.name, index, tostring(step.name), tostring(step.type)))
			else
				hunt(step.at or def.scene, step.mob, if mobDef.boss then 900 else 240, function()
					return (st.c[index] or 0) >= step.n
				end)
				if h.alive and (st.c[index] or 0) == c0 then
					if PLAY150_DEBUG then
						local room = World.room(s.scene)
						local nd, mine, far = 0, 0, 0
						for _, d in room.drops do
							nd += 1
							if d.owner == h.id then
								mine += 1
								if math.abs(d.x - h.x) > 140 or math.abs(d.y - h.y) > 24 then
									far += 1
								end
							end
						end
						local alive = 0
						for _, m in room.mobs do
							if m.hp > 0 and not m.away and m.kind == step.mob then
								alive += 1
							end
						end
						print(("[DBG] %s 「%s」 step %s type %s mob %s item %s pct %s n %d · 방의 떨어진 것 %d(내 것 %d · 멀리 %d) · 살아 있는 그 몬스터 %d · 가방 빈칸 %d · 쓴 기술 %s · 장면 %s lv %d"):format(class, def.name, tostring(step.name), tostring(step.type), tostring(step.mob), tostring(step.item), tostring(step.pct), step.n, nd, mine, far, alive, Bag.free(h), tostring(pick("mob")), s.scene, h.level))
					end
					stat.stuck += 1
					skip[def.id] = true
					block(("「%s」: %s에서 %s(%s)을 4분 동안 하나도 못 했다"):format(def.name, nameOf(step.at or def.scene), tostring(step.name), tostring(step.mob)))
				end
			end
		else
			-- 할 퀘스트가 없다: 내 레벨에 맞는 사냥터에서 레벨이 오를 때까지(목표에 닿은 뒤면 여기서 끝)
			if stat.reachedAt then
				break
			end
			local lv, g = h.level, ground()
			local k0 = gains
			hunt(g, nil, 240, function()
				return h.level ~= lv
			end)
			if h.alive and gains == k0 and h.level == lv then
				idle += 1
				skip["ground:" .. g] = true
				block(("사냥터 %s(Lv.%d에 고른 곳)에서 4분 동안 하나도 못 잡았다"):format(nameOf(g), lv))
				if idle > 12 then
					break
				end
			end
		end
	end
	stat.kills, stat.time, stat.level, stat.job, stat.money, stat.power = gains, now(), h.level, h.job, h.money, Hero.power(h)
	stat.wall = os.clock() - wall0
	stat.scene = s.scene
	stat.sp, stat.ap = h.sp, h.ap
	stat.epoch = epoch
	-- 끝내지 못한 퀘스트(내 레벨 아래의 메인 · 부탁 · 전직 — 이 직업의 것)
	stat.left = {}
	for _, d in QD.list do
		if (d.lv or 0) <= h.level and not stat.done[d.id] and not (h.quests[d.id] and h.quests[d.id].done) and d.playable ~= false and (d.kind ~= "job" or d.class == nil or d.class == class) then
			table.insert(stat.left, ("%s「%s」Lv.%d(%s)%s"):format(d.id, d.name, d.lv or 0, tostring(d.kind), if h.quests[d.id] then " 하는 중" else ""))
		end
	end
	World.removePlayer(p)
	World.removePlayer(p)
	return stat
end

for _, class in string.split(PLAY150, ",") do
	if CLASSES.classes[class] then
		local stat = play(class, PLAY150_TO, PLAY150_SECS)
		print(("[P150] ===== %s — 게임 시간 %s에 Lv.%d(%d차) · 버닝 %s · 잡은 수 %d · 쓰러짐 %d · 물약 %d · 끝낸 퀘스트 %d · 막힌 일 %d · 버닝 보상 %d칸 · 제작 %d · 붙인 별 %d · 전투력 %d · 지금 %s · 실제 %.0f초(경험치 x%g) ====="):format(
			class, clock(stat.reachedAt or stat.time), stat.level, stat.job, tostring(stat.burned), stat.kills, stat.deaths, stat.potions, stat.quests, #stat.blocks, stat.burnGot, stat.crafted, stat.stars, stat.power, nameOf(stat.scene), stat.wall, PLAY150_XP))
		print("[P150] " .. class .. " 전직: " .. table.concat(stat.jobs, " · "))
		local dl = {}
		for _, t in Rift.DUNGEON.tiers do
			table.insert(dl, ("%s=%s"):format(t.name, tostring(stat.dungeons[t.id] or "안 감")))
		end
		print("[P150] " .. class .. " 던전: " .. table.concat(dl, " / "))
		local prev = nil
		for _, r in stat.levels do
			if r.level % 10 == 0 or (prev and math.floor(prev.level / 10) ~= math.floor(r.level / 10)) then
				print(("[P150] %s Lv.%-3d %s · %d마리 · %d차 · 전투력 %d · 남은 스킬 포인트 %d · 능력치 %d · %s"):format(class, r.level, clock(r.t), r.kills, r.job, r.power, r.sp, r.ap, nameOf(r.scene)))
			end
			prev = r
		end
		for i, line in stat.blocks do
			print("[P150] " .. class .. " 막힘: " .. line)
		end
		print(("[P150] %s 끝내지 못한 퀘스트 %d개: %s"):format(class, #stat.left, table.concat(stat.left, " | ")))
		print(("[P150] %s 파티 보스를 잡아야 끝나는 퀘스트(이 검사 밖): %s"):format(class, table.concat(stat.party or {}, " · ")))
		if PLAY150_LOG then
			for _, line in stat.log do
				print("[P150] " .. class .. " · " .. line)
			end
		end
		expect(stat.burned, class .. ": 버닝 캐릭터로 만들어졌다")
		if stat.graceAt then
			print(("[P150] %s 「달빛 전환」을 배운 Lv.%d에 저절로 「가호」(힐러) 모드가 되었다 — 이 검사는 눌러서 「검」으로 켜고 계속했다"):format(class, stat.graceAt))
		end
		print(("[P150] %s Lv.%d에 닿은 때: 게임 시간 %s · 그때까지 잡은 수 %s · 끝까지 %s"):format(class, PLAY150_TO, if stat.reachedAt then clock(stat.reachedAt) else "못 닿음", tostring(stat.reachedKills), clock(stat.time)))
		print(("[P150] %s 끝낼 수 없어 그만둔 퀘스트(받아 둔 칸이 가득 찼을 때): %d개"):format(class, stat.dropped or 0))
		expect(stat.level >= PLAY150_TO, ("%s: Lv.%d까지 간다(지금 Lv.%d · 게임 시간 %s · 실제 %.0f초)"):format(class, PLAY150_TO, stat.level, clock(stat.time), stat.wall))
	end
end
