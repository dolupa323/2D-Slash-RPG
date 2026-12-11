-- 수정 틈 토벌 — 은달 항구의 반복 던전(공방 js/lune/design/city.js의 RIFT · 2026-10-16).
--  사용자 2026-10-15: 레이드 · 카오스 던전 · 반복 사냥 · 보스 난이도 같은 반복 컨텐츠는 배를 타고 대도시(은달 항구)에 간 뒤의 구간에 둔다.
--  참고: 로스트아크 카오스 던전(하루 두 번 보상 · 몰려오는 몬스터 · 끝에 정예) · 메이플스토리 몬스터파크(레벨대마다 다른 던전 · 하루 횟수 · 끝내면 큰 경험치).
--  하는 일: 광장의 토벌대장에게 「입장」 → rf1#번호처럼 따로 된 방(바탕 사냥터의 그림 · 땅) → 물결 셋 + 정예의 물결 → 다 쓰러뜨리면 완료(하루 두 번까지 보상) → 30초 뒤 광장으로.
--  제한 시간을 넘기면 실패(보상 없음 · 횟수도 쓰지 않는다). 숫자 · 이름은 모두 제 제안이다.
--  캐릭터마다의 기록 h.rift = { day = 보상을 받은 날 · used = 그날 받은 수 · clears = 모두 끝낸 수 }.
--  방의 셈(Rift.start · Rift.step)은 sim/room.luau가 부른다 — 방의 몬스터 가운데 물결(wave)이 있는 것만 움직인다.
--  구간 던전(2026-10-21 — 공방 design/dungeon.js · city.generated의 dungeon)도 같은 셈을 쓴다: 단계의 kind = "dungeon"(dg1 — 수정 거울숲).
--   다른 점: 들어가는 곳 = 그 구간 사냥터의 틈 안의 문(퀘스트를 끝내야 열린다) · 하루 한 번(완료한 날을 적는다 — r.dungeon[단계] = 날) · 몬스터는 경험치 · 물건 · 퀘스트의 숫자를 주지 않는다(sim/room.luau)
--   · 완료 = 끝낸 때 내 레벨의 한 레벨 경험치의 pay.need배를 한꺼번에(Rift.dungeonXp) · 제한 시간 · 돌아가기까지의 초가 따로다
--  몰려오기(2026-10-22 — 사용자: "일자맵에다가 가운데로 계속 몬스터 몰려오는 형식으로 해줘 쾌감 느껴지게" · 공방 design/dungeon.js의 DUNGEON.swarm):
--   일자 맵이 있는 던전(t.swarm)은 물결 대신 장면의 몬스터를 적힌 차례대로 하나씩 내보낸다 — 한꺼번에 서 있는 수(cap)가 차지 않았고 간격(every)이 지났으면 다음 것.
--   cap · every는 처치한 몫만큼 처음 → 끝(Rift.swarmPace — 잡을수록 더 많이 · 더 자주). 다 쓰러뜨리면 완료. 움직임(가장 가까운 사람에게 곧장)은 sim/room.luau
local lune = script.Parent.Parent
local CITY = require(lune.data["city.generated"])
local D = CITY.rift
local DG = CITY.dungeon
local N = require(lune.config.numbers)
local ITEMS = require(lune.data["items.generated"])
local Daily = require(script.Parent.daily)
local Items = require(script.Parent.items)
local Weekly = require(script.Parent.weekly) -- 주간 보스의 기록도 여기에 같이 저장한다(2026-10-24 — r.week)

local Rift = {}
Rift.DATA = D
Rift.DUNGEON = DG
Rift.START = 2 -- 들어가서 첫 물결이 나오기까지(초)
Rift.STAGGER = 0.2 -- 한 물결의 몬스터가 하나씩 나타나는 간격(초)
Rift.FAIL_BACK = 5 -- 실패하면 몇 초 뒤 광장으로

local tierById = {}
for i, t in D.tiers do
	tierById[t.id] = t
	t.index = i
end
for i, t in DG.tiers do
	tierById[t.id] = t -- 던전(kind = "dungeon")
	t.index = i
end
-- 던전의 단계인가
function Rift.isDungeon(t: any): boolean
	return typeof(t) == "table" and t.kind == "dungeon"
end
-- 그 단계의 제한 시간 · 끝난 뒤 돌아가기까지(초)
function Rift.timeOf(t): number
	return if Rift.isDungeon(t) then DG.time else D.time
end
function Rift.backOf(t): number
	return if Rift.isDungeon(t) then DG.back else D.back
end
function Rift.tier(id: any)
	return if typeof(id) == "string" then tierById[id] else nil
end
-- 그 장면 이름(rf1#3)이 토벌의 방이면 그 단계, 아니면 nil
function Rift.tierOfKey(key: any)
	if typeof(key) ~= "string" then
		return nil
	end
	local base = string.match(key, "^(%a+%d+)#%d+$")
	return if base then tierById[base] else nil
end

-- ---------- 캐릭터마다의 기록 ----------
function Rift.new()
	return { day = 0, used = 0, clears = 0, dungeon = {}, week = {} } -- dungeon = 던전마다 완료한 날(Daily.dayOf — 하루 한 번 · 한국 시간 자정에 다시) · week = 주간 보스마다 격파한 주(sim/weekly.luau — 2026-10-24)
end
-- 오늘 남은 보상 횟수
function Rift.left(r, now: number): number
	if r.day ~= Daily.dayOf(now) then
		return D.perDay
	end
	return math.max(0, D.perDay - r.used)
end
-- 보상 한 번을 쓴다(남았으면 true)
function Rift.use(r, now: number): boolean
	local day = Daily.dayOf(now)
	if r.day ~= day then
		r.day, r.used = day, 0
	end
	if r.used >= D.perDay then
		return false
	end
	r.used += 1
	return true
end
function Rift.pack(r)
	return { day = r.day, used = r.used, clears = r.clears, dungeon = table.clone(r.dungeon or {}), week = Weekly.clean(r.week), prac = Weekly.cleanPractice(r.prac) } -- prac = 오늘 쓴 보스 연습(2026-11-10)
end
function Rift.unpack(data: any)
	local r = Rift.new()
	if typeof(data) == "table" then
		r.day = math.floor(tonumber(data.day) or 0)
		r.used = math.clamp(math.floor(tonumber(data.used) or 0), 0, D.perDay)
		r.clears = math.max(0, math.floor(tonumber(data.clears) or 0))
		if typeof(data.dungeon) == "table" then
			for id, day in data.dungeon do
				if typeof(id) == "string" and tierById[id] and typeof(day) == "number" then
					r.dungeon[id] = math.floor(day)
				end
			end
		end
		r.week = Weekly.clean(data.week) -- 주간 보스(2026-10-24 — 그 전의 저장 = 이번 주 아직 안 함)
		r.prac = Weekly.cleanPractice(data.prac) -- 보스 연습(2026-11-10 — 그 전의 저장 = 오늘 아직 안 함)
	end
	return r
end

-- ---------- 던전(2026-10-21) ----------
-- 오늘 그 던전을 끝냈는가(한국 시간 자정에 다시 — 일일 의뢰와 같은 날)
function Rift.dungeonDone(r, id: string, now: number): boolean
	return (r.dungeon or {})[id] == Daily.dayOf(now)
end
-- 끝냈다고 적는다(오늘 이미 끝냈으면 false)
function Rift.dungeonMark(r, id: string, now: number): boolean
	r.dungeon = r.dungeon or {}
	if r.dungeon[id] == Daily.dayOf(now) then
		return false
	end
	r.dungeon[id] = Daily.dayOf(now)
	return true
end
-- 완료 보상의 경험치: 그 레벨의 한 레벨 경험치의 pay.need배
--  Lv.200(N.LEVEL_CAP)이면 0: 경험치가 들어오지 않는다(Hero.gainXp) — 창 · 완료 판에 받지 못하는 수를 적지 않게(2026-12-11 S721 — 그 전에는 「거울 호수」(Lv.150~200)에 「경험치 N」이 적혔다)
function Rift.dungeonXp(level: number): number
	if level >= N.LEVEL_CAP then
		return 0
	end
	return math.max(1, math.floor(N.xpNeed(math.min(level, N.MAX_LEVEL - 1)) * DG.pay.need + 0.5)) -- (Lv.150부터의 한 레벨은 XP_WALL — 기준은 Lv.149까지: 2026-11-05)
end
-- 토벌 완료의 경험치: 그 단계의 pay.xp · Lv.200(N.LEVEL_CAP)이면 0(위와 같은 까닭 — 2026-12-11 S721)
function Rift.riftXp(t, level: number): number
	return if level >= N.LEVEL_CAP then 0 else t.pay.xp
end
-- 그 던전에 들어갈 수 있는가. 맞으면 nil, 아니면 까닭(문이 열렸는가 = 그 퀘스트를 끝냈는가 · 레벨 · 오늘)
function Rift.canDungeon(h, t, now: number): string?
	local W = DG.words
	local st = h.quests and h.quests[t.quest]
	if not h.alive then
		return "쓰러진 채로는 들어갈 수 없다"
	elseif not (st and st.done) then
		return W.closed
	elseif h.level < t.lv then
		return (string.gsub(W.low, "{a}", tostring(t.lv)))
	elseif h.level > t.lvMax then
		return (string.gsub(W.high, "{b}", tostring(t.lvMax)))
	elseif Rift.dungeonDone(h.rift, t.id, now) then
		return W.done
	end
	return nil
end

-- 들어갈 수 있는가(레벨). 맞으면 nil, 아니면 까닭
function Rift.canEnter(h, t): string?
	if not h.alive then
		return "쓰러진 채로는 들어갈 수 없다"
	elseif h.level < t.lv then
		return string.gsub(D.words.need, "{lv}", tostring(t.lv)) .. " 들어갈 수 있다"
	end
	return nil
end

-- 완료 보상의 장비(그 단계의 확률로 — 무기는 내 직업의 것, 방어구는 부위 가운데 하나). 없으면 nil
function Rift.rollGear(t, rng, who: string)
	if rng:NextNumber() >= t.pay.gear then
		return nil
	end
	local slots = { "weapon" }
	for _, id in ITEMS.ARMOR do
		table.insert(slots, id)
	end
	local slot = slots[rng:NextInteger(1, #slots)]
	return Items.make(slot, Items.stageOf(t.mobLv), Items.rollQuality(rng), if slot == "weapon" then who else nil)
end

-- 몰려오기: 처치한 수 · 모두의 수에서 한꺼번에 서 있는 수(cap)와 나오는 간격(every — 초). 공방 dungeon.js의 swarmPace와 같은 셈
function Rift.swarmPace(killed: number, total: number): (number, number)
	local S = DG.swarm
	local k = if total > 0 then math.min(1, killed / total) else 0
	return math.floor(S.cap[1] + (S.cap[2] - S.cap[1]) * k + 0.5), S.every[1] + (S.every[2] - S.every[1]) * k
end

-- ---------- 방의 셈 ----------
--  room.rift = { tier, state("wait" 들어가 기다림 · "run" 싸우는 중 · "clear" 완료 · "fail" 실패), wave(지금 물결), waves(물결 수), t(싸운 시간), after(끝난 뒤 지난 시간), left(지금 물결의 남은 몬스터) }
function Rift.start(room, t)
	local waves = 0
	for _, mob in room.mobs do
		if mob.wave then
			waves = math.max(waves, mob.wave)
			mob.away, mob.state, mob.respawn = true, "gone", math.huge -- 물결이 올 때까지 없다
		end
	end
	room.rift = { tier = t.id, state = "wait", wave = 0, waves = waves, t = 0, after = 0, left = 0, changed = true, time = Rift.timeOf(t), back = Rift.backOf(t), dungeon = Rift.isDungeon(t) }
	if t.swarm then
		-- 몰려오기: 나오는 차례 = 장면에 적힌 차례(몬스터의 번호 차례)
		local queue = {}
		for _, mob in room.mobs do
			if mob.wave then
				table.insert(queue, mob)
			end
		end
		local R = room.rift
		R.swarm, R.queue, R.total, R.next, R.spawnT, R.left = true, queue, #queue, 1, 0, #queue
	end
end

local function startWave(room, w: number)
	local R = room.rift
	R.wave = w
	local n = 0
	for _, mob in room.mobs do
		if mob.wave == w then
			n += 1
			mob.away = false
			mob.state, mob.t, mob.respawn, mob.x, mob.hp, mob.target = "gone", 0, Rift.STAGGER * n, mob.homeX, mob.maxHp, nil
			mob.bind, mob.bindImm, mob.stun, mob.rend, mob.cracks, mob.marks = 0, 0, 0, 0, 0, nil
		end
	end
	R.left = n
	R.changed = true
end

-- 지금 물결에서 아직 남은 몬스터(나타나기 전 · 살아 있는 것)
local function leftOf(room): number
	local n = 0
	for _, mob in room.mobs do
		if mob.wave == room.rift.wave and not mob.away then
			n += 1
		end
	end
	return n
end

local function clearAll(room)
	for _, mob in room.mobs do
		if mob.wave and not mob.away then
			mob.away, mob.state, mob.target = true, "gone", nil
		end
	end
end

-- 몰려오기: 하나를 내보낸다(그 몬스터의 나오는 자리 = 양 끝의 수정 문)
local function swarmSpawn(room, mob)
	local S = DG.swarm
	mob.away = false
	mob.state, mob.t, mob.respawn, mob.x, mob.hp, mob.target = "gone", 0, 0, mob.homeX, mob.maxHp, nil
	mob.bind, mob.bindImm, mob.stun, mob.rend, mob.cracks, mob.marks = 0, 0, 0, 0, 0, nil
	mob.dir = if mob.homeX < (mob.a + mob.b) / 2 then 1 else -1
	mob.pace = room.rng:NextNumber(S.pace[1], S.pace[2]) -- 몬스터마다 다른 걸음(한 덩어리로 겹쳐 오지 않게)
end
-- 몰려오기: 나와 있고 아직 쓰러지지 않은 것
local function swarmAlive(room): number
	local n = 0
	for _, mob in room.rift.queue do
		if not mob.away and mob.state ~= "dead" then
			n += 1
		end
	end
	return n
end
-- 몰려오기의 한 걸음
local function stepSwarm(room, dt: number)
	local R = room.rift
	R.t += dt
	R.spawnT -= dt
	local alive = swarmAlive(room)
	local killed = (R.next - 1) - alive
	local cap, every = Rift.swarmPace(killed, R.total)
	while R.spawnT <= 0 and R.next <= R.total and alive < cap do
		swarmSpawn(room, R.queue[R.next])
		R.next += 1
		alive += 1
		R.spawnT += every
	end
	if R.spawnT < 0 then
		R.spawnT = 0 -- (꽉 차서 못 내보낸 동안은 쌓아 두지 않는다 — 자리가 나면 바로 하나)
	end
	local left = R.total - ((R.next - 1) - alive)
	if left ~= R.left then
		R.left = left
		R.changed = true
	end
	if left == 0 then
		R.state, R.after = "clear", 0
		R.changed = true
	elseif R.t >= (R.time or D.time) then
		R.state, R.after = "fail", 0
		clearAll(room)
		R.changed = true
	end
end

-- 한 걸음: 상태가 바뀌었으면 R.changed = true(서버가 방에 알린다)
function Rift.step(room, heroes, dt: number)
	local R = room.rift
	if not R or next(heroes) == nil then
		return
	end
	if R.state == "wait" then
		R.after += dt
		if R.after >= Rift.START then
			R.state, R.after = "run", 0
			if R.swarm then
				R.wave = 1 -- (몰려오기는 물결이 없다 — 화면은 처치한 수를 본다)
				R.changed = true
			else
				startWave(room, 1)
			end
		end
	elseif R.state == "run" and R.swarm then
		stepSwarm(room, dt)
	elseif R.state == "run" then
		R.t += dt
		local n = leftOf(room)
		if n ~= R.left then
			R.left = n
			R.changed = true
		end
		if n == 0 then
			if R.wave < R.waves then
				startWave(room, R.wave + 1)
			else
				R.state, R.after = "clear", 0
				R.changed = true
			end
		elseif R.t >= (R.time or D.time) then
			R.state, R.after = "fail", 0
			clearAll(room)
			R.changed = true
		end
	else
		R.after += dt
	end
end

-- 화면에 보내는 것
function Rift.view(room)
	local R = room.rift
	if not R then
		return nil
	end
	return { tier = R.tier, state = R.state, wave = R.wave, waves = R.waves, left = R.left, t = math.floor(R.t * 10) / 10, time = R.time or D.time, back = R.back or D.back, after = math.floor(R.after * 10) / 10, dungeon = R.dungeon == true,
		swarm = R.swarm == true, total = R.total } -- 몰려오기(2026-10-22): 처치한 수 = total - left
end

-- 광장으로 돌려보낼 때가 되었는가(완료 back초 · 실패 FAIL_BACK초 뒤)
function Rift.due(room): boolean
	local R = room.rift
	return R ~= nil and ((R.state == "clear" and R.after >= (R.back or D.back)) or (R.state == "fail" and R.after >= Rift.FAIL_BACK))
end

return Rift
