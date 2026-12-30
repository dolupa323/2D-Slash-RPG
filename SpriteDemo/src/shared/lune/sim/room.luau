-- 맵 한 곳의 싸움 — 졸개의 움직임과 공격, 기술의 판정, 잡았을 때의 보상, 떨어진 것. 화면 · 네트워크와 상관없는 셈만 한다(서버가 쓴다).
--  수치는 data/combat.generated.luau(공방 js/lune/design/combat.js)와 config/numbers.luau에서 온다.
--  졸개는 제 발판의 범위(range) 안에서만 움직인다(뛰어내리지 않는다). 좌표는 도트, (x, y)는 발밑 가운데.
--  heroes = { [id] = sim/hero.luau의 캐릭터 } — 이 방에 있는 사람들.
local N = require(script.Parent.Parent.config.numbers)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local Hero = require(script.Parent.hero)
local Items = require(script.Parent.items)
local Bag = require(script.Parent.bag)
local Party = require(script.Parent.party)
local Physics = require(script.Parent.physics)
local TILE = require(script.Parent.Parent.config.game).TILE -- 장면 칸 한 변(16점 — 끌어당길 때 발판의 끝을 찾는다)
local Kit = require(script.Parent.kit)
local Buffs = require(script.Parent.buffs)
local Caster = require(script.Parent.caster) -- 2~4차의 쓰는 스킬(직업 묶음의 그 스킬을 방이 돌린다)
local Passives = require(script.Parent.passives) -- 2~4차의 패시브
local Lines = require(script.Parent.lines) -- 타수 나누기(한 타를 여러 줄로)
local Quests = require(script.Parent.quests) -- 스토리 보스: 그 퀘스트를 하는 사람이 있을 때만 선다
local BossPat = require(script.Parent.bosspat) -- 스토리 보스: 표시된 자리 · 도약 · 물결의 자리와 시간(화면과 같은 셈)
local Rift = require(script.Parent.rift) -- 수정 틈 토벌(물결로 몰려오는 반복 던전 — 2026-10-16)
local Weekly = require(script.Parent.weekly) -- 주간 보스(노말 · 하드 — 2026-10-24): 방 이름 <방>#wn번호 · #wh번호
local Cash = require(script.Parent.cash) -- 드롭률 1.25배 패스(영구 게임 패스 — 2026-10-22)
local Gim = require(script.Parent.thiefgim) -- 보스의 기믹(셋째 보스전 「불씨 도둑 두목」 — 2026-10-28: 되받아치기 · 단지 · 연막 분신 · 갈고리 · 큰 불단지)
local LavaGim = require(script.Parent.lavagim) -- 넷째 보스전 「용암 거인」(2026-11-04: 부위 · 마그마 혹 · 끓어오르는 분화구 · 움켜쥐기 · 심장)
local Twin = require(script.Parent.twingim) -- 쌍둥이 보스(2026-11-14 「쌍둥이 수문장」: 둘을 함께 쓰러뜨린다 · 못 하면 일으켜 세운다)
local Clock = require(script.Parent.clockgim) -- 종지기(2026-11-14): 시계 속에 숨으면 태엽 상자를 부순다
local Heads = require(script.Parent.headsgim) -- 묵은 용(2026-11-14): 세 머리를 차례로 꺾는다
local Seal = require(script.Parent.sealgim) -- 잠든 첫 용(2026-11-14): 만월의 숨 · 열린 심장에 각성기로 봉인
local Frost = require(script.Parent.frostgim) -- 얼어붙은 검은 발톱(2026-12-03): 화톳불 추위 · 얼음 감옥 · 얼어붙음
local Sand = require(script.Parent.sandgim) -- 모래에 묻힌 검은 꼬리(2026-12-03): 마르는 샘 · 검은 모래 표식
local Whale = require(script.Parent.whalegim) -- 늙은 모래고래(2026-12-04 S625): 막히는 숨구멍
local Cart = require(script.Parent.cartgim) -- 발굴단의 모래 거상(2026-12-04 S625): 모래 수레꾼 · 모래 갑옷 · 금
local Root = require(script.Parent.rootgim) -- 깨어난 검은 뿔(2026-12-10 S710): 뿌리 다시 감기 · 붉은 낙인
local Wing = require(script.Parent.winggim) -- 풀려난 검은 날개(2026-12-11 S719): 폭풍의 눈 · 검은 깃 바람길
-- 그 보스(또는 그 보스의 졸개)의 기믹 모듈: gimmick.mod로 고른다(없으면 불씨 도둑 두목의 것)
local function gimOf(mob)
	return if mob.gimMod == "lava" then LavaGim else Gim
end
local Event = require(script.Parent.event) -- 기간 이벤트(2026-10-29 — 할로윈의 호박 사탕)
local RULES = COMBAT.rules
local FE = COMBAT.fieldElite -- 사냥터 정예(2026-10-18 — 공방 combat.js FIELD_ELITE)
local AFK = COMBAT.afk -- 잠수 방지 날파리(2026-10-28 — 공방 design/afk.js)
local CASTRULE = COMBAT.castRule
local KIT = COMBAT.kit
local UP = COMBAT.kitUp -- 사출기 강화(2~4차 패시브)
local PLACED = COMBAT.placed -- 설치 · 소환 -- 1차의 온오프 사출기 · 핵심 장치 · 패시브(직업마다 — sim/kit.luau)

local SEE_Y = 28 -- 이만큼 높이가 다르면 알아채지 못한다(다른 층)
local BODY_W, BODY_H = 6, 14 -- 졸개의 몸(반폭, 높이) — 병사
-- 새 몬스터는 종류마다 몸이 다르다(def.body = { 폭, 높이 } · def.lift = 그림이 땅에서 뜬 높이). 나는 몬스터는 지금 높이(mob.alt)만큼 더 떠 있다.
-- 돌려주는 것: 반폭, 몸의 아래 끝이 발밑(y)에서 위로 얼마, 몸의 높이
local function bodyOf(mob): (number, number, number)
	local b = mob.def.body
	if b then
		return b[1] / 2, (mob.def.lift or 0) + (mob.alt or 0), b[2]
	end
	return BODY_W, 0, BODY_H
end
local HERO_W, HERO_H = 5, 17
local SPAWN_TIME, DEAD_TIME = 0.8, 0.9
-- 사냥터 몬스터가 나타나는 동안의 상태 = "rise"(2026-12-21 S821 사용자 "몬스터들 스폰되고나서 전체기를 써도 몬스터가 안죽을때가있어 소환되고나서 약간 무적시간처럼 있는느낌인데 이러면 사냥이 안된다"):
--  전에는 "spawn" — SPAWN_TIME(0.8초) 동안 맞지 않았다(화면은 0.45초면 다 나타난다 → 보이는데 안 맞는 구간). 이제 "rise" — 나타나는 순간부터 맞는다(맞으면 "hit").
--  그 0.8초 동안 걷지도 치지도 않는 것은 그대로. 보스 · 보스가 부르는 졸개 · 기믹의 것 · 잠수 방지 날파리는 "spawn" 그대로(등장 동작 · 기믹의 시간이 그 상태에 물려 있다).
--  「맞을 수 있는가」는 곳곳에서 state ~= "spawn"으로 본다 — "rise"는 그 검사를 그대로 지나간다
local RISE = "rise"
local STEP_TIME = 0.25 -- 스토리 보스가 치면서 내딛는 걸음에 걸리는 시간(초)
local BIG_HIT = 1.4 -- 센 타격: 세기 배수가 이만큼 넘는 타(대지 강타의 내려찍기 1.43 · 삼단 베기의 셋째 타 2.05 같은 것). 그 숫자는 직업의 밝은 색으로 뜬다(공방 시험 탭의 "12 넘는 피해"에 해당)

local Room = {}
Room.__index = Room
Room.bodyOf = bodyOf
Room.physics = Physics -- 서버가 사람을 세우는 자리 · 받은 자리가 땅 속인지 본다(world.luau — 지역 이름의 한도 때문에 따로 부르지 않는다 · 2026-10-21)

function Room.new(key: string, scene, rng)
	local self = setmetatable({}, Room)
	self.key = key
	self.scene = scene
	self.rng = rng
	-- 재료 · 귀한 드롭을 굴리는 난수(졸개의 움직임을 굴리는 난수와 따로 — 드롭을 더해도 싸움의 흐름이 달라지지 않는다).
	--  씨앗 = 장면 이름의 글자 전부로(2026-10-18 검토: 전에는 이름의 길이만 써서 토벌의 방 rf1#1 ~ #9가 모두 같은 드롭 · 같은 완료 장비를 굴렸다).
	--  토벌의 방(이름에 「#」)은 열 때마다 새로 짓는 방이라 그때의 시각도 섞는다 — 같은 방 번호여도 판마다 다르다
	local seed = 0
	for i = 1, #key do
		seed = (seed * 31 + string.byte(key, i)) % 2147483629
	end
	if string.find(key, "#", 1, true) then
		seed = (seed + os.time() * 1000 + math.floor(os.clock() * 1000)) % 2147483629
	end
	self.lootRng = Random.new(seed + 101)
	self.keySeed = seed -- (사냥터 정예가 나오는 자리를 굴리는 씨앗에도 — eliteRng)
	self.time = 0
	self.mobs = {}
	self.shots = {}
	self.casts = {} -- 몬스터의 마법(몸 동작과 따로 뜨는 것): { id, x, y, t, mob, def = atk.cast, done }
	self.drops = {}
	self.crystals = {} -- 무니의 달 수정 { id, owner, x, y, till } — 세운 차례대로
	self.nextId = 1
	self.caster = Caster.new(self) -- 2~4차의 쓰는 스킬을 돌리는 것(sim/caster.luau)
	for _, def in scene.mobs do
		local kind = COMBAT.mobs[def.kind]
		-- 피해 숫자의 배율(dmgScale)과 쓰임의 보정(targetBonus — 맞는 갈래의 기술은 피해가 그만큼 더 뜬다)만큼 체력도 크다: 맞는 기술로 잡는 타수는 그대로다
		local maxHp = math.max(1, math.floor(N.mobHp(def.lv) * kind.hp * RULES.dmgScale * (1 + RULES.targetBonus / 100) + 0.5))
		if scene.dungeon then
			-- 던전(2026-10-21 — 수정 거울숲): 많이 몰려나오니 하나하나는 무르게 · 마지막 물결의 정예는 던전의 배
			maxHp = math.max(1, math.floor(maxHp * Rift.DUNGEON.mob.hp + 0.5))
			if def.elite then
				maxHp *= Rift.DUNGEON.elite.hp
			end
		elseif def.elite then
			maxHp *= Rift.DATA.elite.hp -- 토벌의 정예: 체력이 몇 배
		end
		local mob = {
			id = #self.mobs + 1,
			kind = def.kind,
			def = kind,
			lv = def.lv,
			homeX = def.x,
			y = def.y,
			a = def.range[1],
			b = def.range[2],
			x = def.x,
			dir = if #self.mobs % 2 == 0 then 1 else -1,
			state = if kind.boss or kind.story then "spawn" else RISE, -- (S821 — 사냥터 몬스터는 방이 열릴 때부터 맞는다)
			t = 0,
			hp = maxHp,
			maxHp = maxHp,
			cd = 0,
			wait = rng:NextNumber(0, 1.5),
			goal = def.x,
			target = nil :: any,
			aggro = 0,
			struck = false,
			respawn = 0,
			alt = if kind.fly then kind.fly.alt else nil, -- 나는 몬스터: 지금 땅에서 뜬 높이(덮칠 때 내려왔다 올라간다)
			wave = def.wave, -- 토벌의 물결(그 물결이 올 때 나온다 — 쓰러지면 다시 나오지 않는다)
			elite = def.elite, -- 토벌의 정예
		}
		if scene.story then
			mob.state, mob.away = "gone", true -- 이야기의 방(사당 지하): 그 퀘스트를 하는 사람이 올 때까지 없다(Room:stepStory)
		end
		table.insert(self.mobs, mob)
	end
	-- 사냥터 정예(2026-10-18 — 메이플의 엘리트 몬스터 · combat.js FIELD_ELITE): 2지역부터의 사냥터(scene.elite)는 졸개 목록 끝에 정예의 자리를 하나 잡아 둔다(번호가 바뀌지 않게).
	--  처음에는 없다(state "gone" · away). 방에서 every마리를 잡으면 맵의 아무 몬스터 자리에서 나온다(Room:eliteCount) — 종류는 그 맵에 가장 많은 몬스터
	if scene.elite and #self.mobs > 0 then
		local count, kindOf = {}, nil
		for _, m in self.mobs do
			count[m.kind] = (count[m.kind] or 0) + 1
			if not kindOf or count[m.kind] > count[kindOf] then
				kindOf = m.kind
			end
		end
		local like = nil
		for _, m in self.mobs do
			if m.kind == kindOf then
				like = m
				break
			end
		end
		local maxHp = like.maxHp * FE.hp
		local slot = {
			id = #self.mobs + 1, kind = like.kind, def = like.def, lv = like.lv, homeX = like.homeX, y = like.y, a = like.a, b = like.b, x = like.homeX, dir = -1,
			state = "gone", t = 0, hp = maxHp, maxHp = maxHp, cd = 0, wait = 0, goal = like.homeX, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
			away = true, elite = true, fieldElite = true,
		}
		table.insert(self.mobs, slot)
		self.eliteSlot, self.eliteKills = slot, 0
	end
	-- 스토리 보스(장면의 bosses — 공방 design/bosses.js의 STORYBOSS): 졸개의 목록 끝에 자리를 잡아 둔다(번호가 바뀌지 않게). 처음에는 없다(state "gone" · away) —
	--  그 퀘스트를 하는 사람이 방에 있을 때만 나타난다(Room:stepPresence). 부르는 졸개(호령)의 자리도 미리 잡아 둔다(away — 불릴 때 나온다)
	local function hpOf(lv: number, kind, mul: number?): number
		return math.max(1, math.floor(N.mobHp(lv) * (mul or kind.hp) * RULES.dmgScale * (1 + RULES.targetBonus / 100) + 0.5))
	end
	-- 주간 보스의 방(2026-10-24 — sim/weekly.luau): 이름이 <방>#wn번호 · #wh번호면 그 난이도의 레벨 · 체력(그 레벨 몬스터 체력의 배) · 세기로 세운다. 그 보스 하나만 선다(퀘스트와 상관없이)
	local wMode, wBoss, wPractice = Weekly.ofKey(key) -- wPractice = 연습의 방(2026-11-10 — #wp)
	for _, def in scene.bosses or {} do
		local kind = COMBAT.mobs[def.kind]
		local wk = if wMode and wBoss and def.kind == wBoss.id and kind.story.week then kind.story.week[wMode] else nil
		local lv = if wk then wk.lv else def.lv
		local maxHp = hpOf(lv, kind, if wk then wk.hp else nil)
		if wk then
			self.weeklyHit = wk.hit -- 보스와 그 졸개가 치는 세기의 배(Room:hurtHero)
			-- 난이도(2026-11-09 사용자 "용암거인 패턴이 노말이랑 똑같아 데미지도 더들어와야지"): 패턴의 mode(그 난이도에서만 — Room:bossCan) · tempo(쉬는 틈 · 다시 쓰기의 배 — 하드는 더 몰아친다)
			self.weeklyMode, self.weeklyTempo = wMode, wk.tempo
		end
		local boss = {
			id = #self.mobs + 1, kind = def.kind, def = kind, lv = lv, homeX = def.x, y = def.y, a = def.range[1], b = def.range[2], x = def.x, dir = -1,
			state = "gone", t = 0, hp = maxHp, maxHp = maxHp, cd = 0, wait = 0, goal = def.x, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
			boss = true, away = true, pat = 0, rest = 0, used = {}, adds = {},
			stage = def.stage, -- 방이 여럿인 보스의 몇째 방(2026-11-04 용암 거인 — 그 부위부터 선다: sim/lavagim.luau)
		}
		table.insert(self.mobs, boss)
		self.bosses = self.bosses or {}
		table.insert(self.bosses, boss)
		for _, p in kind.story.patterns do
			if p.summon then
				local ak = COMBAT.mobs[p.summon.kind]
				local alv = if wk then math.max(1, wk.lv - 2) else p.summon.lv -- 주간의 방: 보스의 레벨에 맞춘다
				local hp = hpOf(alv, ak)
				for i = 1, p.summon.max do
					local x = math.clamp(p.summon.at[(i - 1) % #p.summon.at + 1], def.range[1], def.range[2]) -- 보스의 구간 안에서 나온다(밖에서 나와 첫걸음에 28점 끌려 들어왔다 — 2026-10-18 검토)
					local add = {
						id = #self.mobs + 1, kind = p.summon.kind, def = ak, lv = alv, homeX = x, y = def.y, a = def.range[1], b = def.range[2], x = x, dir = 1,
						state = "gone", t = 0, hp = hp, maxHp = hp, cd = 0, wait = 0, goal = x, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
						add = true, away = true,
					}
					table.insert(self.mobs, add)
					table.insert(boss.adds, add)
				end
			end
		end
		if kind.story.gimmick then
			(if kind.story.gimmick.mod == "lava" then LavaGim elseif kind.story.gimmick.mod == "twin" then Twin elseif kind.story.gimmick.mod == "clock" then Clock elseif kind.story.gimmick.mod == "heads" then Heads elseif kind.story.gimmick.mod == "seal" then Seal elseif kind.story.gimmick.mod == "frost" then Frost elseif kind.story.gimmick.mod == "sand" then Sand elseif kind.story.gimmick.mod == "whale" then Whale elseif kind.story.gimmick.mod == "cart" then Cart elseif kind.story.gimmick.mod == "root" then Root elseif kind.story.gimmick.mod == "wing" then Wing else Gim).init(self, boss) -- 기믹의 자리(폭탄 · 가짜 두목 · 마그마 혹 · 심장 — 처음에는 없다 · 쌍둥이 = 표시만)
		end
	end
	-- 잠수 방지 날파리(2026-10-28 사용자: "사냥터에서 잠수방지 몬스터 나오게해 몬스터는 hp1인데 날아다니면서 날파리로 유저를 쫓아와서 계속 툭툭쳐"):
	--  사냥터의 방은 날파리의 자리를 AFK.slots개 목록 끝에 잡아 둔다(번호가 바뀌지 않게 · 처음에는 없다 — away). 서버가 잠수한 사람에게 보낸다(Room:sendFly)
	if Room.huntRoom(scene) then
		local fdef = COMBAT.mobs[AFK.kind]
		local lv = if scene.mobs[1] then scene.mobs[1].lv else 1
		for _ = 1, AFK.slots do
			table.insert(self.mobs, {
				id = #self.mobs + 1, kind = AFK.kind, def = fdef, lv = lv, homeX = 0, y = 0, a = 0, b = scene.w * 16, x = 0, dir = 1,
				state = "gone", t = 0, hp = 1, maxHp = 1, cd = 0, wait = 0, goal = 0, target = nil :: any, aggro = 0, struck = false, respawn = math.huge,
				away = true, afk = true, prey = nil :: any,
			})
		end
	end
	if scene.rift then
		Rift.start(self, Rift.tier(scene.rift)) -- 토벌의 방: 물결이 올 때까지 몬스터가 없다
	end
	if wMode and wBoss and self.weeklyHit then
		Weekly.start(self, wMode, wBoss, wPractice) -- 주간 보스의 방: 제한 시간 · 격파 · 돌아가기(sim/weekly.luau) · 연습이면 보상 없이
	end
	return self
end

local function sign(v: number): number
	return if v > 0 then 1 elseif v < 0 then -1 else 0
end

-- 매크로 확인 문제를 푸는 사람(h.inCheck)은 알아채지 못한다 — 노리지도 치지도 않는다(2026-10-28 사용자 "방지문제를 푸는동안은 무적이여야해")
local function canSee(mob, h, range: number): boolean
	return h.alive and not h.inCheck and math.abs(h.y - mob.y) <= SEE_Y and math.abs(h.x - mob.x) <= range
end

-- 가장 가까운, 알아챌 수 있는 사람. 비선공(def.passive — 첫 사냥터의 수습 검병 · 2026-10-18)은 맞은 뒤(aggro가 남은 동안)에만 알아챈다
function Room:findTarget(mob, heroes)
	if mob.def.passive then
		-- 비선공은 때린 사람만 쫓는다(2026-10-18 검토: 가까운 다른 사람을 치는 일이 있었다) — 그 사람을 놓치면 아무도 치지 않는다
		local h = if (mob.aggro or 0) > 0 and mob.target ~= nil then heroes[mob.target] else nil
		if h and canSee(mob, h, mob.def.see * 1.6) and not Buffs.stealth(h) then
			return mob.target
		end
		return nil
	end
	local best, bestD = nil, math.huge
	for id, h in heroes do
		local range = if mob.target == id then mob.def.see * 1.6 else mob.def.see
		if canSee(mob, h, range) and not Buffs.stealth(h) then -- 연막 안의 사람은 놓친다
			local d = math.abs(h.x - mob.x)
			if d < bestD then
				best, bestD = id, d
			end
		end
	end
	return best
end

-- 졸개가 사람을 친다. 들어간 피해가 있으면 일(hurt)을 적는다.
-- 보스전 중인가(2026-10-27 사용자 "보스에서 죽는건 그 죽음패널티 들어가면안된다잉"): 주간 보스의 방 · 스토리 보스가 서 있는 방(쓰러지는 중까지).
--  여기서 쓰러지면 약해짐 벌칙(경험치 · 물건 덜 얻음)이 붙지 않는다(Hero.hurt의 free)
function Room:bossFight(): boolean
	if self.weekly then
		return true
	end
	for _, b in self.bosses or {} do
		if not b.away then
			return true
		end
	end
	return false
end

--  kill = 즉사(2026-10-27 그림자 사수 「검은 가시밭」 — 사용자 "그 안쪽라인을 때리는 즉사패턴도 있어야해"): 남은 체력만큼을 넘게 친다(방어로 줄지 않는다 · 회피로 못 피한다).
--  pierce = 기믹의 트루 데미지(2026-11-05 사용자: "살라나, 무니 피해감소, 리퍼 피흡 이런 유틸들로 보스 기믹을 씹는경우는 없어야한다 트루데미지로 들어와야해"):
--   방어구 · 피해 감소(무니의 지키는 마음 · 달의 축복 · 수정 방벽 · 달의 성역 · 살라맨더의 달궈진 몸 · 굳센 자세 …) · 회피 · 생존기(무적) · 죽음의 가호 · 재점화를 모두 무시한다.
--   즉사(kill)도 기믹이라 트루 데미지다(그 전: 생존기 · 죽음의 가호 · 재점화는 들었다 — 10-27 제가 정한 것을 사용자 말대로 바꿨다). 맞은 뒤 잠깐의 무적(0.6초)만은 그대로 — 모든 피해에 같은 숨
-- 쓰러뜨린 것의 이름(보스 기록 2026-11-29 — sim/weekly.luau Weekly.noteDeath): pat = 남아서 맞힌 것(파동 · 폭발 · 남는 불길)이 가진 패턴 · 보스 몸이면 지금의 패턴 · 기믹 · 부른 졸개
function Room.causeOf(mob, pat: string?): string -- (지역 이름을 늘리지 않으려고 Room의 것으로)
	if typeof(pat) == "string" then
		return pat
	end
	if mob.boss then
		local S = mob.def and mob.def.story
		local p = S and S.patterns and S.patterns[mob.pat or 0]
		return if p and p.id then p.id else "boss"
	end
	if mob.gim or mob.gimAdd then
		return "gim:" .. tostring(mob.gimAdd or mob.kind)
	end
	return "add:" .. tostring(mob.kind)
end
function Room:hurtHero(events, h, mob, mul: number, kill: boolean?, pierce: boolean?, pat: string?)
	if mob.frost and (h.iced or 0) > 0 then
		-- 얼음 감옥에 갇힌 사람은 보스의 패턴에 맞지 않는다(2026-12-11 S712 사용자 "발톱패턴은 개선하고" — 그 전: 움직이지도 뛰지도 못하는 채 패턴을 그대로 맞아 피할 길이 없었다).
		--  벌은 기믹의 몫 그대로 — 동료가 곁에 서 주지 못하면 깨지며 최대 체력의 80%(frostgim의 트루 데미지는 이 길을 지나지 않는다)
		return
	end
	if self.weekly and h.alive then
		-- (보스 기록 — 이 타에 쓰러지면 무엇이 쓰러뜨렸는지 적는다: 아래 끝에서 본다)
		local wasAlive = true
		local hp0 = h.hp
		self:hurtHeroRaw(events, h, mob, mul, kill, pierce)
		if wasAlive and not h.alive then
			Weekly.noteDeath(self, Room.causeOf(mob, pat))
		end
		if mob.frost then
			Frost.chill(self, mob, h, pat, events) -- 그 패턴에 chill이 적혀 있으면 얼어붙음(서리 숨 — 2026-12-03)
			Frost.brandHit(self, mob, h, h.hp < hp0, events) -- 서리 낙인이 붙은 동안 맞으면 낙인이 길어진다(하드 — 2026-12-04 S619)
		end
		return
	end
	return self:hurtHeroRaw(events, h, mob, mul, kill, pierce)
end
function Room:hurtHeroRaw(events, h, mob, mul: number, kill: boolean?, pierce: boolean?)
	if h.inCine or ((h.awakeT or 0) > 0 and not (pierce or kill)) then -- 퀘스트 연출이 도는 동안 · 각성기를 쓰는 동안은 맞지 않는다(피하기 · 버티기도 굴리지 않는다). 기믹(트루 데미지 · 즉사)은 각성기를 지나 들어온다(S872)
		return
	end
	-- 잠수 방지 날파리(2026-10-28): 최대 체력의 AFK.hit%를 그대로 — 방어 · 회피 · 버프와 상관없이(잠수한 사람을 쓰러뜨린다). 사냥터라 쓰러지면 약해짐이 붙는다
	if mob.afk then
		local dmg = Hero.hurt(h, math.ceil(h.maxHp * AFK.hit / 100)) -- (올림 — 25%면 네 번에 반드시 쓰러진다)
		if dmg > 0 then
			table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
		end
		return
	end
	if mob.gim or mob.lava then
		mul *= gimOf(mob).hitMul(self, mob) -- 갈고리로 털어 간 버프의 힘(불씨 도둑 두목)
	end
	local true_ = pierce == true or kill == true -- 기믹(트루 데미지 — 2026-11-05)
	-- (리븐의 회피 — 확률로 피하고 다음 베기가 반드시 크리티컬 — 는 없앴다: 2026-12-29 S901 사용자 "회피를 삭제해야해" · 그 자리에 다른 효과는 없다)
	-- 생존기(버티기 · 그림자 숨기 · 저승 걸음 · 맞불): 그동안은 피해를 받지 않는다 — 기믹(트루 데미지)은 그래도 들어온다
	if Buffs.guard(h) and not true_ then
		local c = Buffs.counter(h) -- 맞불: 친 적에게 되받아친다(2026-12-03 — 아래 Room:crossCounter)
		if c > 0 then
			self:crossCounter(h, mob, c, events)
		end
		return
	end
	-- 끼고 있는 방어구만큼 덜 아프다. 무니의 지키는 마음은 거기에 더 줄인다(제 수정 곁에서는 두 배). 버프(달의 축복 · 수정 방벽 · 달의 성역)도 줄인다
	-- 패시브(굳센 자세 — 기술을 쓰는 동안에는 더 · 달궈진 몸 — 달아오름 동안)도 줄인다 — 방어구 말고는 모두 Room:cutMul(체력 바도 같은 셈 — Room:guardOf)
	if mob.fieldElite then
		mul *= FE.hit -- 사냥터 정예
	elseif self.scene and self.scene.dungeon then
		mul *= Rift.DUNGEON.mob.hit * (if mob.elite then Rift.DUNGEON.elite.hit else 1) -- 던전의 몬스터(2026-10-21)
	elseif mob.elite then
		mul *= Rift.DATA.elite.hit -- 토벌의 정예는 더 세게 친다
	end
	if self.weeklyHit and (mob.boss or mob.add) then
		mul *= self.weeklyHit -- 주간 보스의 난이도(하드는 더 세게 — 2026-10-24)
	end
	local raw = if true_
		then N.rawHit("mob", mob.lv) * mul -- 트루 데미지: 방어구 · 피해 감소를 거치지 않는다
		else N.rawHit("mob", mob.lv) * (1 - Hero.cut(h, mob.lv) / 100) * mul * self:cutMul(h)
	if kill then
		raw = h.hp + h.maxHp -- 즉사: 남은 체력을 넘게
		Hero.noGrace(h) -- (맞은 직후의 무적으로 즉사를 넘기지 못하게 — S872)
	end
	if not true_ and not kill then
		-- 깊은 호흡(액시온 — 2026-12-03): 힘을 모으는 동안 덜 받고, 덜 받은 만큼 그 강타가 세진다(Passives.breathTake)
		local bc = Passives.breathCut(h, self.time)
		if bc > 0 then
			Passives.breathSave(h, raw * bc)
			raw *= 1 - bc
		end
		-- 수정 방벽(무니 — 2026-12-03 사용자 "피해 실제로 넣어야"): 원 안의 사람이 방벽으로 덜 받은 피해만큼 방벽을 건 무니에게 보호막(최대 체력의 shield까지 · 방벽이 끝나면 사라진다 — Room:step)
		--  무니 제 몸이 덜 받은 것도(2026-12-10 — 설명 「나와 원 안의 파티원이 받는 피해 -. 줄인 피해는 내 보호막이 된다」대로: 전에는 파티원의 것만이라 혼자서는 보호막이 생기지 않았다).
		--  제 몸의 것은 이 한 대를 보호막이 막은 뒤에 쌓는다(이 한 대가 제가 만든 보호막을 먹지 않게)
		local wc, cap = Buffs.wall(h)
		local giver = if wc > 0 and wc < 1 then self:wallOwner(h) else nil
		local saved = if giver then raw * wc / (1 - wc) else 0
		local function fillWall()
			if giver and saved > 0 then
				giver.shield = math.min(giver.maxHp * cap, (giver.shield or 0) + saved)
			end
		end
		if giver ~= h then
			fillWall()
		end
		-- 보호막이 먼저 막는다
		local blocked = false
		if (h.shield or 0) > 0 and raw > 0 then
			local take = math.min(h.shield, raw)
			h.shield -= take
			raw -= take
			blocked = raw <= 0
			if (h.shieldTold or -1) < self.time then
				h.shieldTold = self.time + 0.6
				table.insert(events, { type = "shield", hero = h.id })
			end
		end
		if giver == h then
			fillWall()
		end
		if blocked then
			return
		end
	end
	-- 죽음의 가호: 쓰러질 피해를 한 번 버틴다(체력 1로 남는다) — 기믹은 버티지 못한다
	if not true_ and h.alive and h.invuln <= 0 and raw >= h.hp and Buffs.ward(h) then
		local lost = h.hp - 1
		h.hp, h.invuln = 1, RULES.invuln
		table.insert(events, { type = "ward", hero = h.id })
		if lost > 0 then
			table.insert(events, { type = "hurt", hero = h.id, dmg = lost, hp = 1, from = mob.x, dead = false })
		end
		return
	end
	-- 재점화(살라맨더 4차): 쓰러질 피해를 받으면 열기를 모두 태워 버틴다(오래에 한 번) — 기믹은 버티지 못한다
	if not true_ and h.alive and h.invuln <= 0 and raw >= h.hp then
		local left, guard = Passives.rekindle(h, self.time)
		if left then
			local lost = math.max(0, h.hp - left)
			h.hp, h.invuln = left, math.max(RULES.invuln, guard or 0) -- 버틴 뒤 무적(passive의 guard — 2026-11-10 1.5초 · 기믹의 즉사(대분화 · 짓눌림)는 무적을 지우고 들어온다)
			table.insert(events, { type = "self", hero = h.id })
			table.insert(events, { type = "rekindle", hero = h.id, x = h.x, y = h.y }) -- 방의 모두가 그 자리의 불기둥을 본다(2026-11-03 사용자 "써졌는지도 구분할수가 없어서 사용되었을때 극적인 이펙트가 있어야해")
			table.insert(events, { type = "hurt", hero = h.id, dmg = lost, hp = h.hp, from = mob.x, dead = false })
			return
		end
	end
	local dmg = Hero.hurt(h, raw, self:bossFight(), true_)
	if dmg > 0 then
		table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
		if mob.heads then
			Heads.hurt(mob) -- 그 머리의 공격이 맞았다(드러나지 않는다 — 묵은 세머리 2026-11-27)
		end
	end
end

-- 맞불의 되받아치기(2026-12-03): 친 적에게 초당 피해 x c(한 적에게 0.3초에 한 번 — 여럿에게 둘러싸이면 그 수만큼) · 보스 기록의 몫 = 맞불
function Room:crossCounter(h, mob, c: number, events)
	if typeof(mob) ~= "table" or mob.afk or mob.hp == nil or mob.state == "dead" or mob.state == "gone" or mob.state == "spawn" then
		return
	end
	mob.crossAt = mob.crossAt or {}
	if (mob.crossAt[h.id] or -1) > self.time then
		return
	end
	mob.crossAt[h.id] = self.time + 0.3
	local power = Hero.powerRaw(h) * Kit.attack(h) * Buffs.dmg(h) * Passives.atk(h)
	local result = { hits = {}, kills = {} }
	local noteWas = self.noteSkill
	self.noteSkill = "sl_cross"
	self:proc(h, mob, power * N.data.POWER.dps * c * RULES.dmgScale * (1 + RULES.targetBonus / 100), "flame", mob.x, mob.y - 12, self.matesOf and self.matesOf(h), result)
	self.noteSkill = noteWas
	table.insert(events, { type = "kit", hero = h.id, result = result })
end
-- 받는 피해 감소의 곱(방어구 말고 모두 — 무니의 지키는 마음(제 수정 곁에서는 두 배) · 버프(달의 축복 · 수정 방벽 · 달의 성역 …) ·
--  패시브(굳센 자세 — 기술을 쓰는 동안에는 더 · 달궈진 몸 — 달아오름 동안) · 장비 추가 옵션): Room:hurtHero와 체력 바(Room:guardOf)가 같이 쓴다
function Room:cutMul(h): number
	local casting = (h.actUntil or 0) > self.time or (self.caster ~= nil and self.caster:acting(h))
	return Kit.cut(h, self:nearCrystal(h)) * Buffs.cut(h) * Passives.cut(h, casting)
end
-- 체력 바에 보일 것(2026-12-10 사용자 "모든 보호막, 피해감소 기능은 그 수치만큼 체력바에 즉각적으로 보여지게하기"):
--  보호막(수정 방벽 — 체력보다 먼저 닳는 수)과 받는 피해 감소(0 ~ 1 — 위 cutMul에 깊은 호흡(액시온 · 힘을 모으는 동안)을 더한 것 · 방어구는 뺀다 — 치는 몬스터의 레벨에 따라 달라 하나로 못 적는다)
function Room:guardOf(h): (number, number)
	if not h or not h.alive then
		return 0, 0
	end
	local mul = self:cutMul(h) * (1 - Passives.breathCut(h, self.time))
	return math.max(0, h.shield or 0), math.clamp(1 - mul, 0, 0.95)
end
-- 그 사람에게 수정 방벽을 걸어 준 무니(같은 방 · 방벽이 걸린 무니 가운데 가장 가까운 — 없으면 nil)
function Room:wallOwner(h)
	local best, bestD = nil, math.huge
	for _, o in self.heroes or {} do
		if o.class == "mooni" and o.alive and Buffs.wall(o) > 0 then
			local d = math.abs(o.x - h.x) + math.abs(o.y - h.y)
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best
end

function Room:stepMob(mob, heroes, dt: number, events)
	if mob.afk then
		return self:stepFly(mob, heroes, dt, events)
	end
	if mob.boss then
		return self:stepBoss(mob, heroes, dt, events)
	end
	if mob.gimAdd then
		mob.t += dt -- 기믹의 졸개(불씨 폭탄 · 가짜 두목): 스스로 움직이거나 치지 않는다 — sim/thiefgim.luau가 이끈다
		return
	end
	local def, atk = mob.def, mob.def.atk
	mob.t += dt
	mob.cd = math.max(0, mob.cd - dt)
	-- 개인 연무장의 수련 인형(2026-10-26): 제자리에 서 있기만 한다(움직이지도 치지도 않는다) — 나오는 동작 · 맞고 멈칫하는 동작만 마저 한다
	if self.scene and self.scene.dojo then
		if mob.state == "gone" or mob.state == "dead" then
			mob.state, mob.t, mob.hp = "spawn", 0, mob.maxHp
		elseif (mob.state == "spawn" and mob.t >= SPAWN_TIME) or (mob.state == "hit" and mob.t >= RULES.stagger) or (mob.state ~= "spawn" and mob.state ~= "hit" and mob.state ~= "idle") then
			mob.state, mob.t = "idle", 0
		end
		mob.x, mob.target, mob.aggro = mob.homeX, nil, 0
		return
	end
	-- 묶였거나(바인드 — 저승 사슬 · 수정 감옥) 넘어져 있으면(지진) 움직이지도 치지도 못한다 — 맞고 멈칫하는 동작만 마저 한다
	if ((mob.bind or 0) > 0 or (mob.stun or 0) > 0) and mob.state ~= "gone" and mob.state ~= "dead" and mob.state ~= "spawn" then
		if mob.state ~= "hit" or mob.t >= RULES.stagger then
			mob.state, mob.struck = "idle", false
		end
		return
	end

	if mob.state == "gone" then
		if mob.away then
			return -- 보스가 부르는 졸개: 불릴 때까지 없다
		end
		mob.respawn -= dt
		if mob.respawn <= 0 then
			mob.state, mob.t, mob.x, mob.hp, mob.target, mob.cd = RISE, 0, mob.homeX, mob.maxHp, nil, 0 -- (S821 — 다시 나타나는 순간부터 맞는다 · 저절로 다시 나오는 것은 사냥터 몬스터뿐이다: 불려 나온 것은 위 away)
			self:unpull(mob) -- 끌려가 넓어진 활동 구간 · 옮겨진 높이는 다시 나타나면 처음대로(Room:pullMob · Room:gatherMob)
			mob.marks, mob.poison = nil, nil
			mob.bind, mob.bindImm, mob.stun, mob.rend, mob.cracks = 0, 0, 0, 0, 0
		end
		return
	elseif mob.state == "dead" then
		if mob.t >= (def.deadTime or DEAD_TIME) then -- (deadTime = 쓰러진 그림으로 더 오래 남는 몬스터 — 산타: 2026-12-21 S829b)
			mob.state, mob.respawn = "gone", RULES.respawn
			if mob.add or mob.wave or mob.fieldElite then -- 토벌의 물결의 몬스터 · 사냥터 정예도 다시 나오지 않는다(정예는 다시 every마리를 잡아야 나온다)
				mob.away = true -- 불려 나온 졸개는 저절로 다시 나오지 않는다
			end
		end
		return
	elseif mob.state == "spawn" or mob.state == RISE then
		if mob.t >= SPAWN_TIME then
			mob.state, mob.t = "idle", 0
		end
		return
	elseif mob.state == "hit" then
		if mob.t >= RULES.stagger then
			mob.state, mob.t = "idle", 0
		end
		return
	elseif mob.state == "atk" then
		local target = mob.target and heroes[mob.target]
		if def.fly then
			-- 나는 몬스터의 덮치기: 내려오는 동안(windup) 덮칠 자리로 다가가며 낮아지고, 그 뒤 time까지 다시 올라간다. 높이는 상태와 시간에서만 나온다(화면도 같은 식으로 셈한다 — mobsView)
			local k = if mob.t < atk.windup then mob.t / atk.windup else math.max(0, 1 - (mob.t - atk.windup) / (atk.time - atk.windup))
			mob.alt = def.fly.alt - (def.fly.alt - def.fly.low) * (k * k * (3 - 2 * k))
			if mob.t < atk.windup then
				mob.x += ((mob.diveX or mob.x) - mob.x) * math.min(1, dt * 7)
			end
		end
		if not mob.struck and mob.t >= atk.windup then
			mob.struck = true
			if atk.shot then
				-- 화살: 보는 쪽으로 곧게 날아간다. 새 몬스터는 나오는 자리(dx · dy)와 크기(w · h)가 따로 있다(빈 투구의 덩어리)
				local shot = { id = self.nextId, x = mob.x + mob.dir * (atk.shot.dx or 8), y = mob.y - (atk.shot.dy or 9), dir = mob.dir, speed = atk.shot.speed, left = atk.shot.range, mob = mob }
				-- 나오는 자리가 몸에서 먼 것(빈 투구의 덩어리는 27점 앞에서 생긴다): 몸과 그 자리 사이에 바짝 붙어 선 사람은 쏘는 순간 맞는다 — 붙어 서면 안 맞는 빈 곳이 없게(2026-10-09 Play에서 찾음). 맞혔으면 덩어리는 날아가지 않는다
				local point = false
				if atk.shot.dx then
					local hh = (atk.shot.h or 0) / 2
					for _, h in heroes do
						local dx = (h.x - mob.x) * mob.dir
						if h.alive and dx >= -HERO_W and dx < atk.shot.dx and shot.y - hh <= h.y and shot.y + hh >= h.y - HERO_H then
							self:hurtHero(events, h, mob, atk.mul)
							point = true
						end
					end
				end
				if not point then
					self.nextId += 1
					table.insert(self.shots, shot)
					table.insert(events, { type = "shot", id = shot.id, x = shot.x, y = shot.y, dir = shot.dir, speed = shot.speed, range = shot.left, kind = mob.kind })
				end
			elseif atk.cast then
				-- 마법: 몸 동작과 따로, 그때 겨눈 사람의 자리에 뜬다(발밑 = 몬스터와 같은 층의 땅 · 몸 = 그 사람의 몸 가운데). 예고(wait) 뒤에 그 안에 있는 사람이 맞는다 — 비키면 맞지 않는다(아래 Room:step)
				if target and target.alive then
					-- 앞(front) = 몬스터의 앞에 붙는다(등불 해파리의 번개 줄기): 앞에 있으면 맞고 뒤로 돌아가면 안 맞는다
					local front = atk.cast.place == "front"
					local cast = {
						id = self.nextId,
						x = if front then mob.x + mob.dir * atk.cast.from[1] else target.x,
						y = if front then mob.y - atk.cast.from[2] elseif atk.cast.place == "feet" then mob.y else target.y - 10,
						t = 0,
						mob = mob,
						def = atk.cast,
						done = false,
						dir = mob.dir,
					}
					self.nextId += 1
					table.insert(self.casts, cast)
					table.insert(events, { type = "cast", id = cast.id, kind = mob.kind, x = cast.x, y = cast.y, dir = cast.dir })
				end
			elseif atk.burst then
				-- 터뜨린다(폭탄병 · 포자 주머니): 둘레의 사람이 모두 맞는다. 터뜨려도 사라지지 않는다 — 동작이 끝나면 cd를 기다렸다가 또 터뜨리고, 잡히면 경험치와 물건을 준다
				--  (사용자 2026-10-11: "폭탄병 지혼자 터져서 없어지는거 없어야합니다. 공격하고 사냥당하는 일반 몬스터여야하는거에요")
				for _, h in heroes do
					if h.alive and math.abs(h.x - mob.x) <= atk.burst and math.abs(h.y - mob.y) <= atk.burst then
						self:hurtHero(events, h, mob, atk.mul)
					end
				end
			elseif target and target.alive then
				-- both = 앞뒤 모두 닿는다(바위 게의 집게 · 굴 두더지 · 덮치는 박쥐)
				local dx = (target.x - mob.x) * mob.dir
				if (if atk.both or def.fly then math.abs(dx) <= atk.reach + 6 else dx >= -6 and dx <= atk.reach + 6) and math.abs(target.y - mob.y) <= atk.up then
					self:hurtHero(events, target, mob, atk.mul)
				end
			end
		end
		if mob.t >= atk.time then
			mob.state, mob.t, mob.cd = "idle", 0, atk.cd
		end
		return
	end

	-- 던전의 몰려오기(2026-10-22 — 사용자: "일자맵에다가 가운데로 계속 몬스터 몰려오는 형식으로 해줘 쾌감 느껴지게" · 공방 design/dungeon.js의 DUNGEON.swarm):
	--  보는 거리와 상관없이 가장 가까운 사람에게 곧장 · 빠르기 = swarm.speed x 제 걸음(pace — 그 몬스터의 쫓는 빠르기가 더 빠르면 그것: 느린 달팽이도 같이 몰려온다)
	--  멀리서 쏘는 것(두꺼비)도 near점 안으로 다가와서 쏜다 · 나는 것은 덮칠 거리(fly.see)에 들면 덮친다
	if self.rift and self.rift.swarm and mob.wave then
		if def.fly then
			mob.alt = def.fly.alt
		end
		local best, bestD = nil, math.huge
		for id, h in heroes do
			if h.alive and not Buffs.stealth(h) then
				local d = math.abs(h.x - mob.x)
				if d < bestD then
					best, bestD = id, d
				end
			end
		end
		mob.target = best
		local target = best and heroes[best]
		if not target then
			mob.state = "idle"
			return
		end
		local dx = target.x - mob.x
		if dx ~= 0 then
			mob.dir = sign(dx)
		end
		local SW = Rift.DUNGEON.swarm
		if def.fly then
			if mob.cd <= 0 and math.abs(dx) <= def.fly.see then
				mob.state, mob.t, mob.struck, mob.diveX = "atk", 0, false, math.clamp(target.x, mob.a, mob.b)
				return
			end
		else
			local reach = math.min(atk.reach, SW.near)
			if mob.cd <= 0 and math.abs(target.y - mob.y) <= atk.up and math.abs(dx) <= reach * 0.9 then
				mob.state, mob.t, mob.struck = "atk", 0, false
				return
			end
			if math.abs(dx) <= reach * 0.6 then
				mob.state = "idle"
				return
			end
		end
		mob.x = math.clamp(mob.x + mob.dir * math.max(def.chase, SW.speed * (mob.pace or 1)) * dt, mob.a, mob.b)
		mob.state = "run"
		return
	end
	-- 서 있기 · 어슬렁 · 쫓기
	if def.fly then
		mob.alt = def.fly.alt -- 덮치는 동안이 아니면 제 높이에 떠 있다
	end
	mob.aggro = math.max(0, mob.aggro - dt)
	local targetId = self:findTarget(mob, heroes)
	if not targetId and mob.aggro > 0 and mob.target and heroes[mob.target] and heroes[mob.target].alive and not heroes[mob.target].inCheck and not Buffs.stealth(heroes[mob.target]) then
		targetId = mob.target -- 맞았으면 멀리 있어도 한동안 쫓는다(연막 속에 숨었으면 놓친다 — 2026-10-18 검토: 맞은 몬스터는 연막 속에서도 계속 쳤다)
	end
	mob.target = targetId
	local target = targetId and heroes[targetId]
	if target then
		local dx = target.x - mob.x
		if dx ~= 0 then
			mob.dir = sign(dx)
		end
		if def.fly then
			-- 나는 몬스터: 사람이 좌우 fly.see 안(같은 층)에 들면 그 자리로 덮친다. 쫓지는 않는다 — 덮치지 않을 때는 아래의 어슬렁대로 오간다
			if mob.cd <= 0 and math.abs(dx) <= def.fly.see and math.abs(target.y - mob.y) <= SEE_Y then
				mob.state, mob.t, mob.struck, mob.diveX = "atk", 0, false, math.clamp(target.x, mob.a, mob.b)
				return
			end
		else
			local sameFloor = math.abs(target.y - mob.y) <= atk.up
			if mob.cd <= 0 and sameFloor and math.abs(dx) <= atk.reach * 0.9 then
				mob.state, mob.t, mob.struck = "atk", 0, false
				return
			end
			if def.chase > 0 and math.abs(dx) > atk.reach * 0.6 then
				mob.x = math.clamp(mob.x + mob.dir * def.chase * dt, mob.a, mob.b)
				mob.state = "run"
			else
				mob.state = "idle"
			end
			return
		end
	end
	-- 제자리 몬스터(굴 두더지): 오가지 않는다
	if def.speed <= 0 then
		mob.state = "idle"
		return
	end
	-- 어슬렁: 잠깐 서 있다가 범위 안의 다른 자리로 걷는다
	if mob.wait > 0 then
		mob.wait -= dt
		mob.state = "idle"
		if mob.wait <= 0 then
			mob.goal = self.rng:NextNumber(mob.a, mob.b)
		end
		return
	end
	local dx = mob.goal - mob.x
	if math.abs(dx) < 1 then
		mob.wait = self.rng:NextNumber(0.6, 2.2)
		mob.state = "idle"
	else
		mob.dir = sign(dx)
		mob.x += mob.dir * math.min(def.speed * dt, math.abs(dx))
		mob.state = "run"
	end
end

-- ---------- 스토리 보스(공방 design/bosses.js의 STORYBOSS → COMBAT.mobs[보스].story) ----------
--  사용자 2026-10-11: "리워드 없는 스토리보스로 … 그냥 이야기에서 지나치는 스토리보스로" · "패턴, 스킬 이펙트는 따로 만드셔야해요"
--  상태: gone(없다) → spawn(나타남) → idle · run(쉬며 다가옴) → tell(예고 — 맞을 자리가 바닥에 그려진다) → act(친다) / dash(내달린다) → idle(굳어 있다 = rest) … → dead → gone
--  pat = 지금 하는 패턴의 차례(없으면 0 — 화면에 같이 보낸다: snapshot의 아홉째). 맞아도 멈칫하지 않고 밀리지 않는다. 묶이거나(바인드) 넘어지면 하던 것을 그만둔다.
--  2026-10-12 밤(사용자: "패턴이 너무적습니다. 뻔하고 … 패턴좀 멋있게 만드세요" → 시험 탭에서 먼저 만든 뒤 "추가 패턴 적용하고 …"): 패턴을 다시 짰다 — 시험 탭 luneTab.js의 stepStory를 옮긴 것.
--   · 고르기: 겨눈 사람과의 거리(reach 안 · far 밖)와 체력(from) · 쉬는 시간(every)으로 쓸 수 있는 것을 추리고, 그 가운데 몫(w)대로 뽑는다. 방금 쓴 것은 다른 것이 있으면 뽑지 않는다.
--   · 연속기(chain): 적힌 패턴들을 쉬지 않고 잇는다(첫 번째는 제 예고대로 · 둘째부터 예고 · 굳는 시간이 quick배 · 칠 때마다 chainStep만큼 다가선다). only = 연속기 안에서만 쓰는 패턴.
--   · 표시된 자리(spots): 예고가 시작될 때 바닥의 자리들이 정해지고(self.blasts), 예고가 끝나면(자리마다 더 기다린 뒤) 터진다 — 그 위에 선 사람이 맞는다.
--   · 도약(leap): 예고가 끝나면 뛰어올라 time초 뒤 겨눈 자리(mob.aim — 뛰기 0.25초 전까지 겨눈 사람을 따라간다)에 내려앉으며 친다.
--   · 물결(wave): dir = "front"면 보는 쪽으로만 · n개를 gap초 간격으로(검기 · 연속 검기).
--   · 체력 구간(story.phase): 체력이 at 아래로 내려가면 한 번 포효한다(roar — time초 동안 치지 않는다). 그 뒤로 쉬는 시간이 rage배 · 걸음이 1.15배.
--  화면에 더 보내는 것(snapshot의 열째 ~ 열두째): 겨눈 자리(aim) · 연속기의 차례(chainPat — 0이면 연속기가 아니다) · 지금 패턴이 빠른가(quick).

-- 보스를 치운다(그 퀘스트를 하는 사람이 없어졌다 · 쓰러진 뒤). 부른 졸개와 물결도 같이 사라진다
function Room:bossAway(mob)
	mob.state, mob.t, mob.away, mob.pat, mob.target = "gone", 0, true, 0, nil
	mob.bind, mob.bindImm, mob.stun, mob.rend, mob.cracks, mob.marks = 0, 0, 0, 0, 0, nil
	for _, add in mob.adds do
		add.state, add.t, add.away, add.target = "gone", 0, true, nil
		add.bind, add.bindImm, add.stun, add.rend, add.cracks, add.marks = 0, 0, 0, 0, 0, nil
	end
	if self.waves then
		for i = #self.waves, 1, -1 do
			if self.waves[i].mob == mob then
				table.remove(self.waves, i)
			end
		end
	end
	self:bossSpotsOff(mob)
	mob.chain, mob.chainPat, mob.quick, mob.aim, mob.alt = nil, 0, 1, 0, 0
	-- 시간이 다 돼 사라질 때도 쓰러졌을 때처럼 사람에게 남은 것을 거둔다: 폭풍 · 검은 깃(2026-12-11 S719 점검) · 얼음 감옥 · 서리 낙인 · 붉은 낙인 · 검은 맥박의 핏줄 · 검은 모래(2026-12-31 S922 — 문 앞에 나와서도 7 ~ 16초 회복하지 못했다)
	self.gimQ = self.gimQ or {}
	if mob.wing then
		Wing.stop(self, mob, self.gimQ)
	end
	if mob.seal then
		Seal.pulseStop(self, mob, self.gimQ)
	end
	if mob.frost then
		Frost.stop(self, mob, self.gimQ)
	end
	if mob.sand then
		Sand.stop(self, mob, self.gimQ)
	end
	if mob.root then
		Root.stop(self, mob, self.gimQ)
	end
	if mob.whale then
		Whale.stop(self, mob, self.gimQ)
	elseif mob.cart then
		Cart.stop(self, mob, self.gimQ)
	end
	for _, h in self.heroes or {} do
		if (h.healBan or 0) > 0 then
			h.healBan, h.healBanWhy = 0, nil
		end
	end
end

-- 그 보스가 표시해 둔 자리들을 거둔다(묶여서 예고가 끊겼다 · 쓰러졌다 · 사라졌다)
function Room:bossSpotsOff(mob)
	if self.blasts then
		for i = #self.blasts, 1, -1 do
			if self.blasts[i].mob == mob then
				table.remove(self.blasts, i)
			end
		end
	end
end

-- ---------- 잠수 방지 날파리(2026-10-28 — 공방 design/afk.js · 시험 탭 luneTab.js의 stepFly와 같은 셈) ----------
--  사냥터인가(몬스터가 있고 · 쉬는 곳 · 토벌 · 던전 · 보스 방 · 연무장 · 이야기의 방 · 튜토리얼의 꿈이 아니다): 날파리의 자리를 잡아 두는 방. 배 위는 서버가 보내지 않는다(macroGuard.huntScene)
function Room.huntRoom(scene): boolean
	return scene ~= nil and scene.mobs ~= nil and #scene.mobs > 0 and not scene.rest and not scene.rift and not scene.dungeon and not scene.dojo and not scene.story and not scene.tut and not (scene.bosses and #scene.bosses > 0)
end

-- 그 사람을 쫓는 날파리(없으면 nil)
function Room:flyOf(heroId: any)
	for _, m in self.mobs do
		if m.afk and m.prey == heroId and m.state ~= "gone" and m.state ~= "dead" then
			return m
		end
	end
	return nil
end

-- 잠수한 사람 h에게 날파리를 보낸다: 그 사람의 옆 AFK.from점 · 위 AFK.up점(맵 안)에서 나타나 날아든다. 빈 자리가 없거나 이미 쫓는 날파리가 있으면 false
function Room:sendFly(h): boolean
	if self:flyOf(h.id) then
		return false
	end
	local free = nil
	for _, m in self.mobs do
		if m.afk and m.away and m.state == "gone" then
			free = m
			break
		end
	end
	if not free then
		return false
	end
	self.flyRng = self.flyRng or Random.new() -- 나오는 쪽은 따로 굴린다(졸개의 움직임 · 드롭의 난수 차례를 바꾸지 않게)
	local side = if self.flyRng:NextNumber() < 0.5 then -1 else 1
	local w = if self.scene and self.scene.w then self.scene.w * 16 else h.x + AFK.from + 16
	free.x = math.clamp(h.x + side * AFK.from, 8, math.max(8, w - 8))
	free.y = h.y - AFK.up
	free.dir = if h.x >= free.x then 1 else -1
	free.state, free.t, free.away, free.prey, free.hp, free.cd, free.struck, free.target = "spawn", 0, false, h.id, 1, 0, false, nil
	free.marks, free.bind, free.bindImm, free.stun, free.rend, free.cracks = nil, 0, 0, 0, 0, 0
	return true
end

-- 날파리 하나: 쫓는 사람(prey)의 곁 — 발밑에서 hover 위, 좌우로 orbit.r만큼 오가는 자리 — 로 곧장 날아가(벽 · 땅을 지나간다) 맴돌며 every초마다 찌른다.
--  그 사람이 쓰러지거나 맵을 떠나면 사라진다. 쫓는 동안 그 사람은 물약을 마실 수 없다(h.flyLock — Hero.drink). 체력 1(아무 타에나 쓰러진다 — 보상 없음)
function Room:stepFly(mob, heroes, dt: number, events)
	mob.t += dt
	mob.cd = math.max(0, mob.cd - dt)
	if mob.state == "gone" then
		return
	elseif mob.state == "dead" then
		if mob.t >= DEAD_TIME then
			mob.state, mob.t, mob.away, mob.prey = "gone", 0, true, nil
		end
		return
	end
	local h = if mob.prey ~= nil then heroes[mob.prey] else nil
	if not h or not h.alive or h.flyAway then
		mob.state, mob.t, mob.prey = "dead", 0, nil -- 쓰러뜨렸다 · 떠났다 · 더 쫓을 까닭이 없다(flyAway — 확인을 통과했다 · 2026-10-29): 서서히 사라진다
		return
	end
	h.flyLock = AFK.lock
	local gx = h.x + AFK.orbit.r * math.sin(self.time * AFK.orbit.w + mob.id)
	local gy = h.y - AFK.hover + AFK.bob * math.sin(self.time * 7 + mob.id)
	local dx, dy = gx - mob.x, gy - mob.y
	local d = math.sqrt(dx * dx + dy * dy)
	local step = AFK.speed * dt
	if d <= step then
		mob.x, mob.y = gx, gy
	else
		mob.x += dx / d * step
		mob.y += dy / d * step
	end
	if math.abs(h.x - mob.x) > 1 then
		mob.dir = sign(h.x - mob.x)
	end
	if mob.state == "spawn" then
		if mob.t >= SPAWN_TIME then
			mob.state, mob.t = "run", 0
		end
		return
	end
	local function near(): boolean
		return math.abs(h.x - mob.x) <= AFK.near and math.abs((h.y - HERO_H / 2) - (mob.y - AFK.body[2] / 2)) <= AFK.near
	end
	if mob.state == "atk" then
		if not mob.struck and mob.t >= AFK.windup then
			mob.struck = true
			if near() then
				self:hurtHero(events, h, mob, 1)
			end
		end
		if mob.t >= AFK.time then
			mob.state, mob.t = "run", 0
		end
		return
	end
	mob.state = "run"
	if mob.cd <= 0 and near() and not h.inCheck then -- (매크로 확인 문제를 푸는 동안은 맴돌기만 한다)
		mob.state, mob.t, mob.struck, mob.cd = "atk", 0, false, AFK.every
	end
end

-- 방에 아무도 없다(서버가 알린다): 서 있던 보스를 치운다 — 다시 들어오면 체력이 가득한 채 새로 선다
function Room:idle()
	for _, mob in self.bosses or {} do
		if not mob.away then
			self:bossAway(mob)
		end
	end
end

-- 이야기의 방(scene.story — 사당 지하 · 메인 「불타는 마을」): 졸개는 그 졸개를 잡는 퀘스트를 하는 중인 사람이 방에 있을 때만 나온다.
--  그런 사람이 오면 하나씩 차례로 나타나고(쓰러뜨리면 여느 졸개처럼 다시 나온다 — 밀려드는 병사), 다 잡았거나 그런 사람이 없으면 모두 사라진다.
--  사용자 2026-10-13: "사당지하 개발 해야합니다." — 퀘스트를 끝낸 뒤의 지하는 병사가 없는 조용한 방이다(비석을 읽을 수 있다)
Room.STORY_STAGGER = 0.5 -- 졸개가 하나씩 나타나는 간격(초)
-- 졸개는 종류마다 따로 본다: 정예 검병은 「불타는 마을」을 하는 사람이, 낡은 수련 인형은 2차 전직을 하는 사람이 있을 때만(2026-10-13)
function Room:stepStory(heroes)
	local want = {}
	for _, mob in self.mobs do
		if not mob.def.story and not mob.add and want[mob.kind] == nil then
			want[mob.kind] = false
			for _, h in heroes do
				if Quests.wantsMob(h.quests, mob.kind, self.key) then
					want[mob.kind] = true
					break
				end
			end
		end
	end
	local n = {}
	for _, mob in self.mobs do
		if not mob.def.story and not mob.add then
			n[mob.kind] = (n[mob.kind] or 0) + 1
			if want[mob.kind] and mob.away then
				mob.away = false
				mob.state, mob.t, mob.respawn = "gone", 0, Room.STORY_STAGGER * n[mob.kind]
			elseif not want[mob.kind] and not mob.away then
				mob.away = true
				mob.state, mob.t, mob.target = "gone", 0, nil
				mob.bind, mob.bindImm, mob.stun, mob.rend, mob.cracks, mob.marks = 0, 0, 0, 0, 0, nil
			end
		end
	end
end

-- 누가 서야 하는가: 이미 서 있는 보스(싸우는 중 — 그것을 잡을 사람이 방에 있다 · 쓰러지는 중)는 그대로 둔다. 없으면 이야기의 차례로,
--  그 보스를 잡는 퀘스트를 하는 중인 사람이 방에 있는 첫 보스 하나. 나머지는 없다
--  (2026-10-18 검토: 늘 이야기의 차례로 골라, 앞 퀘스트의 사람이 들어오면 다른 사람이 20%까지 깎은 보스가 사라지고 앞 보스가 섰다 · 쓰러지는 보스 위에 다음 보스가 섰다)
function Room:stepPresence(heroes)
	if self.weekly then
		-- 주간 보스의 방: 사람이 들어오면 그 보스가 한 번 선다(쓰러뜨리거나 시간이 다 되면 다시 서지 않는다). 다른 보스는 서지 않는다
		local wk = self.weekly
		for _, mob in self.bosses do
			if mob.kind == wk.boss and wk.state == "fight" and not mob.fought and next(heroes) ~= nil then
				mob.fought = true
				mob.away = false
				mob.state, mob.t, mob.x, mob.hp, mob.dir, mob.target = "spawn", 0, mob.homeX, mob.startHp or mob.maxHp, -1, nil -- startHp = 앞 방에서 넘어온 체력(용암 거인의 둘째 · 마지막 방)
				mob.pat, mob.rest, mob.used = 0, 0, {}
				mob.raged, mob.lastPat, mob.chain, mob.chainPat, mob.quick, mob.aim, mob.alt = false, 0, nil, 0, 1, 0, 0
			elseif (mob.kind ~= wk.boss or wk.state == "fail") and not mob.away and mob.state ~= "dead" then
				self:bossAway(mob)
			end
		end
		return
	end
	local function needed(mob): boolean
		for _, h in heroes do
			if Quests.wantsKill(h.quests, mob.kind, self.key) then
				return true
			end
		end
		return false
	end
	local want = nil
	for _, mob in self.bosses do
		if not mob.away and (mob.state == "dead" or needed(mob)) then
			want = mob
			break
		end
	end
	if not want then
		for _, mob in self.bosses do
			if needed(mob) then
				want = mob
				break
			end
		end
	end
	for _, mob in self.bosses do
		if mob == want then
			if mob.away then
				mob.away = false
				mob.state, mob.t, mob.x, mob.hp, mob.dir, mob.target = "spawn", 0, mob.homeX, mob.maxHp, -1, nil
				mob.pat, mob.rest, mob.used = 0, 0, {}
				mob.raged, mob.lastPat, mob.chain, mob.chainPat, mob.quick, mob.aim, mob.alt = false, 0, nil, 0, 1, 0, 0
			end
		elseif not mob.away and mob.state ~= "dead" then
			self:bossAway(mob)
		end
	end
end

-- 경고를 보고 뛰면 피하는 패턴(jumpDodge)에서 「뛰었다」로 치는 높이(바닥에서 몇 점 — 2026-12-10 S699 · 제가 정한 것: 한 번 뛰면 0.03초 만에 넘는다)
local HOP_UP = 8

-- 그 자리(바닥 mob.y · 가로 lo~hi · 바닥에서 위로 up)에 그 사람의 발이 걸리는가 — 발이 up보다 높이 떠 있으면 걸리지 않는다(낮은 것은 뛰어서 넘는다)
local OPEN_WAIT = 6 -- 보스가 첫 공격을 미루고 들어온 사람의 보호가 끝나기를 기다리는 가장 긴 시간(초 — 제가 정한 것 · 2026-12-28 S881)
local function inZone(mob, h, lo: number, hi: number, up: number): boolean
	return h.alive and h.x >= lo - HERO_W and h.x <= hi + HERO_W and mob.y - h.y < up and h.y <= mob.y + 4
end

-- 예고가 끝났다(도약은 내려앉았다): 친다
function Room:bossStrike(mob, p, heroes, events)
	if p.zone then
		local x0, x1 = mob.x + mob.dir * p.zone.from, mob.x + mob.dir * p.zone.to
		local lo, hi = math.min(x0, x1), math.max(x0, x1)
		for _, h in heroes do
			if inZone(mob, h, lo, hi, p.zone.up) and not (p.jumpDodge and mob.hopped and mob.hopped[h.id]) then
				self:hurtHero(events, h, mob, p.mul, p.kill)
			end
		end
	end
	if p.wave then
		-- 물결이 바닥을 따라 간다(Room:step이 옮기고 맞힌다 — 한 사람은 한 물결에 한 번): 내려찍은 자리에서 양쪽으로(땅 울림) · 보는 쪽으로만(검기) · 여럿이 잇달아(연속 검기 — wait초 뒤에 떠난다)
		self.waves = self.waves or {}
		for _, w in BossPat.waves(p, mob.dir) do
			table.insert(self.waves, { mob = mob, x = mob.x + mob.dir * p.wave.at, y = mob.y, dir = w[1], wait = w[2], left = p.wave.range, def = p.wave, mul = p.mul, hit = {}, pat = p.id }) -- (pat = 쓰러뜨린 패턴 — 보스 기록 2026-11-29)
		end
	end
	if p.summon then
		-- 호령: 서 있지 않은 자리의 졸개를 n까지 방의 양 끝에서 내보낸다
		local out = 0
		for _, add in mob.adds do
			if out < p.summon.n and add.away then
				out += 1
				add.away = false
				add.state, add.t, add.x, add.hp, add.target, add.cd, add.aggro = "spawn", 0, add.homeX, add.maxHp, nil, 0, 0
				self:unpull(add) -- (그림자 흡혈에 끌려갔던 졸개 — 처음 높이로)
				add.dir = if add.homeX < mob.x then 1 else -1
				add.goal, add.wait = mob.x, 0
				add.bind, add.bindImm, add.stun, add.rend, add.cracks, add.marks = 0, 0, 0, 0, 0, nil
			end
		end
	end
	if mob.gim then
		Gim.strike(self, mob, p, heroes, events) -- 폭탄 던지기 · 갈고리 · 연막 · 큰 불단지
	elseif mob.lava then
		LavaGim.strike(self, mob, p, heroes, events) -- 움켜쥐기 · 그러쥐기 · 끓는 숨 · 구르는 바위(용암 거인)
	end
end

-- 그 패턴을 지금 쓸 수 있는가(겨눈 사람과의 거리 dist)
function Room:bossCan(mob, p, dist: number): boolean
	local tempo = self.weeklyTempo or 1 -- (주간 보스의 난이도 — 하드는 다시 쓰기가 짧다)
	local ok = not p.only and (not p.mode or p.mode == (self.weeklyMode or "normal")) -- mode = 그 난이도에서만 쓰는 패턴(2026-11-09 용암 거인 하드)
		and (not p.from or mob.hp <= mob.maxHp * p.from) and (not p.every or self.time - (mob.used[p.id] or -math.huge) >= p.every * tempo)
		and (not p.reach or dist <= p.reach) and (not p.far or dist >= p.far)
		and (not p.high or (mob.tgtUp or 0) >= p.high) -- high = 겨눈 사람이 발판 위에(바닥에서 high점 넘게) 서 있을 때만(2026-12-02 성벽 거인 「성벽 돌 던지기」)
	if ok and mob.lava then
		ok = LavaGim.can(self, mob, p) -- 페이즈 · 부위 체력의 몫 · 끓는 동안 · 그쪽 팔에 사람이 있는가(용암 거인)
	end
	if ok and mob.heads then
		ok = Heads.can(self, mob, p) -- 꺾인 머리의 패턴은 쓰지 않는다(묵은 용 — 2026-11-14)
	end
	if ok and mob.seal then
		ok = Seal.can(self, mob, p) -- 만월을 부르는 동안 · 심장이 열린 동안은 다른 패턴을 쓰지 않는다(잠든 첫 용 — 2026-11-14)
	end
	if ok and p.summon then
		ok = false
		for _, add in mob.adds do
			if add.away then
				ok = true -- 부를 자리가 남아 있다
				break
			end
		end
	end
	return ok
end

-- 다음에 쓸 패턴: 쓸 수 있는 것 가운데 몫(w — 없으면 1)대로 하나. 방금 쓴 것은 다른 것이 있으면 뽑지 않는다. 없으면 nil(더 다가간다)
function Room:bossPick(mob, dist: number)
	local P = mob.def.story.patterns
	local pool, fresh = {}, {}
	for i, p in P do
		if self:bossCan(mob, p, dist) then
			table.insert(pool, i)
			if i ~= mob.lastPat then
				table.insert(fresh, i)
			end
		end
	end
	if #fresh > 0 then
		pool = fresh
	end
	if #pool == 0 then
		return nil, 0
	end
	local total = 0
	for _, i in pool do
		total += P[i].w or 1
	end
	local r = self.rng:NextNumber(0, total)
	local pick = pool[#pool]
	for _, i in pool do
		r -= P[i].w or 1
		if r <= 0 then
			pick = i
			break
		end
	end
	return P[pick], pick
end

local function patIndex(S, id: string): number
	for i, p in S.patterns do
		if p.id == id then
			return i
		end
	end
	error("스토리 보스: 없는 패턴 " .. id)
end

-- 그 패턴을 예고부터 시작한다. quick = 연속기 안에서 예고 · 굳는 시간을 줄이는 비율(없으면 1) · target = 겨눈 사람(없어도 된다 — 그러면 보는 쪽 앞을 겨눈다)
function Room:bossBegin(mob, i: number, quick: number?, target)
	local S = mob.def.story
	local p = S.patterns[i]
	if mob.heads then
		Heads.start(self, mob, p) -- 머리의 공격: 맞았는지 적기 시작한다(헛치면 그 머리가 드러난다 — 묵은 세머리 2026-11-27)
	end
	mob.state, mob.t, mob.pat, mob.quick = "tell", 0, i, quick or 1
	mob.landed, mob.alt = false, 0
	mob.hopped = nil -- 경고가 뜬 동안 뛰어오른 사람(jumpDodge — 2026-12-10 S699)
	mob.slide = if quick then mob.chainStep or 0 else 0
	if S.fixed then
		mob.dir = p.side or mob.dir -- 걷지도 돌아보지도 않는 보스(용암 거인): 패턴이 쪽을 정한다(왼팔 · 오른팔)
	elseif target and not p.still then -- (still = 돌아보지 않는 패턴 — 깨어난 검은 뿔의 「박힌 뿔」: 내달린 쪽을 본 채 뿔을 뽑는다 · 2026-12-11 S718)
		local dx = target.x - mob.x
		if dx ~= 0 then
			mob.dir = sign(dx)
		end
	end
	mob.aim = if target then target.x else mob.x + mob.dir * ((p.leap and p.leap.aim or 0) + 30)
	if p.spots then
		-- 표시되는 자리들이 지금 정해진다 — 예고가 끝나면(자리마다 더 기다린 뒤) 터진다
		self.blasts = self.blasts or {}
		local lo, hi = BossPat.bounds(self.scene)
		local tell = BossPat.tell(p, mob.quick)
		local own = if mob.lava then LavaGim.spots(self, mob, p, lo, hi) else BossPat.pick(p, mob, self.heroes, self.rng, lo, hi) -- 사람마다 · 가장 먼 사람 · 방 곳곳(화면에도 그 자리를 보낸다 — 용암 거인 밖의 보스도: 2026-12-02)
		-- perch(2026-12-02 — 유저 의견 「성벽 거인을 공중 발판에 서서 잡는다」): 겨눈 사람이 선 발판(공중이면 그 아래의 발판 · 바닥)의 높이에서 터진다 · follow = 터지기 follow초 전까지 그 사람을 따라간다(쇠사슬 간수의 등롱 불꽃)
		local perchY = if p.spots.aim == "perch" then (if target then BossPat.floorBelow(self.scene, target.x, target.y) else mob.y) else nil
		mob.aimY = perchY
		for _, sp in own or BossPat.spots(p, mob.aim, lo, hi, mob.x, mob.dir) do
			-- 사람마다의 자리(용암 거인)는 그 사람의 발판 높이에서 터진다(바닥에서 하늘까지 솟는 기둥 — up 150 넘게 — 은 바닥에서)
			local y = if perchY then perchY elseif sp[3] and p.spots.up < 150 then sp[3] else mob.y
			table.insert(self.blasts, { mob = mob, x = sp[1], y = y, t = tell + sp[2], def = p.spots, mul = p.mul, pat = p.id, off = sp[1] - math.clamp(mob.aim, lo + p.spots.r, hi - p.spots.r) }) -- (off = 겨눈 곳에서 떨어진 만큼 — 벽에 밀린 만큼은 빼서 따라갈 때 머리 위에서 비켜나지 않게: 2026-12-02 전면 점검)
		end
		if own then
			self.gimQ = self.gimQ or {}
			table.insert(self.gimQ, { type = "gim", k = "spots", mob = mob.id, pat = i, list = own })
		end
	end
	return p
end

-- 쉬는 틈의 배율: 포효한 뒤에는 짧아진다
local function rageOf(mob, S): number
	return (if mob.raged and S.phase then S.phase.rage or 1 else 1) * (if mob.alone then Twin.haste(mob) else 1) * (if mob.seal then Seal.haste(mob) else 1) -- (쌍둥이: 홀로 남은 동안 더 몰아친다 — 2026-11-14 · 잠든 첫 용: 봉인이 풀린 뒤)
end

-- 고른 패턴(i째)을 쓴다: 연속기면 그 첫 패턴부터(첫 번째는 제 예고대로 — 둘째부터 quick배: bossDone), 아니면 그 패턴을. 쓴 때와 차례를 적는다(every · 방금 쓴 것 피하기)
function Room:bossStart(mob, i: number, target)
	local S = mob.def.story
	local pick = S.patterns[i]
	mob.used[pick.id] = self.time
	mob.lastPat = i
	if pick.chain then
		mob.chain = table.clone(pick.chain)
		mob.chainQuick, mob.chainStep, mob.chainPat = pick.quick, pick.chainStep or 0, i
		mob.chainRest = 1.8 * rageOf(mob, S) * (self.weeklyTempo or 1) -- 다 끝나면 길게 쉰다(때릴 틈 · 하드는 tempo배)
		return self:bossBegin(mob, patIndex(S, table.remove(mob.chain, 1)), nil, target)
	end
	mob.chain, mob.chainRest, mob.chainPat = nil, nil, 0
	return self:bossBegin(mob, i, nil, target)
end
-- 그 패턴이 끝났다: 연속기면 쉬지 않고 다음 것으로, 아니면 쉰다
function Room:bossDone(mob, p, heroes)
	local S = mob.def.story
	if mob.chain and #mob.chain > 0 then
		local id = table.remove(mob.chain, 1)
		self:bossBegin(mob, patIndex(S, id), mob.chainQuick, if mob.target then heroes[mob.target] else nil)
		return
	end
	mob.state, mob.t, mob.pat, mob.rest = "idle", 0, 0, mob.chainRest or p.rest * rageOf(mob, S) * (self.weeklyTempo or 1)
	mob.chain, mob.chainRest, mob.chainPat, mob.quick, mob.alt = nil, nil, 0, 1, 0
end

function Room:stepBoss(mob, heroes, dt: number, events)
	local S = mob.def.story
	mob.t += dt
	if mob.state == "gone" then
		return
	elseif mob.state == "dead" then
		-- 쓰러지는 동작 그림이 있는 보스(S.fall초 — 그 동작 + 누워 있는 시간 + 사라지는 시간)는 그 그림이 다 보일 때까지 치우지 않는다
		if mob.t >= (S.fall or DEAD_TIME) then
			self:bossAway(mob)
		end
		return
	elseif mob.state == "spawn" then
		if mob.t >= (if mob.lava then LavaGim.spawnTime(mob) else SPAWN_TIME) then -- (용암 거인: 손이 굴 끝에서 밀고 들어오는 · 몸통이 솟는 시간 — 그동안 맞지 않는다)
			mob.state, mob.t, mob.rest = "idle", 0, S.pause
			mob.opened, mob.holdT = nil, 0
		end
		return
	end
	-- 첫 공격은 들어온 사람의 보호가 끝난 뒤에(2026-12-28 S881 — 디스코드 제보 「검은뿔 피격」(베어): "검은뿔 레이드 들어간직후나오는 들이받기의 피해가 들어오지않습니다").
	--  들어선 뒤 RULES.arrive(2.5초) 동안은 맞지 않는데, 보스는 화면이 열리기 전부터 움직여 첫 공격이 그 안에 닿았다(모든 보스가 같다) — 맞았는데 아무 일도 없는 것으로 보였다.
	--  → 보호가 첫 쉬는 틈(rest)보다 길게 남은 사람이 있으면 서서 기다린다(길어도 OPEN_WAIT초 — 늦게 불러오는 사람을 끝없이 기다리지 않는다)
	if not mob.opened then
		mob.holdT = (mob.holdT or 0) + dt
		local left = 0
		for _, h in heroes do
			if h.alive and not h.god then
				left = math.max(left, h.invuln)
			end
		end
		if mob.state == "idle" and left > mob.rest and mob.holdT < OPEN_WAIT then -- (벌써 무엇을 하고 있는 보스는 붙잡지 않는다)
			return
		end
		mob.opened = true
	end
	-- 기믹(휘청 · 다시 채우기 · 연막 분신): 그것이 이끄는 걸음은 여기서 끝(바인드는 기믹 동작 중에도 걸린다 — sim/thiefgim.luau)
	if mob.gim and Gim.boss(self, mob, heroes, dt, events) then
		return
	end
	if mob.lava and LavaGim.boss(self, mob, heroes, dt, events) then
		return -- 용암 거인: 페이즈 · 혹 · 분화구 · 움켜쥐기 · 심장 · 걷지 않고 고르기(sim/lavagim.luau)
	end
	if mob.clock and Clock.boss(self, mob, heroes, dt, events) then
		return -- 종지기: 시계 속에 숨음 · 태엽 상자 · 떨어져 휘청(sim/clockgim.luau — 2026-11-14)
	end
	if mob.heads and Heads.boss(self, mob, heroes, dt, events) then
		return -- 묵은 용: 세 머리를 다 꺾여 쓰러져 있다 · 머리의 시계(sim/headsgim.luau — 2026-11-14)
	end
	if mob.seal and Seal.boss(self, mob, heroes, dt, events) then
		return -- 잠든 첫 용: 만월의 숨 · 열린 심장(sim/sealgim.luau — 2026-11-14)
	end
	if mob.frost then
		Frost.boss(self, mob, heroes, dt, events) -- 얼어붙은 검은 발톱: 화톳불 추위 · 얼음 감옥 · 얼어붙음이 풀림(sim/frostgim.luau — 2026-12-03 · 패턴은 그대로 돈다)
	end
	if mob.sand and Sand.boss(self, mob, heroes, dt, events) then
		return -- 모래에 묻힌 검은 꼬리: 마르는 샘(숨음 · 휘청) · 검은 모래 표식(sim/sandgim.luau — 2026-12-03)
	end
	if mob.whale and Whale.boss(self, mob, heroes, dt, events) then
		return -- 늙은 모래고래: 막히는 숨구멍(숨이 막힘 · 휘청 — sim/whalegim.luau · 2026-12-04 S625)
	end
	if mob.root and Root.boss(self, mob, heroes, dt, events) then
		return -- 깨어난 검은 뿔: 뿌리 다시 감기(울부짖음 · 휘청) · 붉은 낙인(sim/rootgim.luau — 2026-12-10 S710)
	end
	if mob.wing and Wing.boss(self, mob, heroes, dt, events) then
		return -- 풀려난 검은 날개: 폭풍의 눈(솟음 · 떨어져 휘청) · 검은 깃 바람길(sim/winggim.luau — 2026-12-11 S719)
	end
	if mob.cart then
		Cart.boss(self, mob, heroes, dt, events) -- 발굴단의 모래 거상: 모래 수레꾼 · 모래 갑옷 · 금(sim/cartgim.luau · 2026-12-04 S625 — 패턴은 그대로 돈다)
	end
	if mob.twin and Twin.boss(self, mob, heroes, dt, events) then
		return -- 쌍둥이 수문장: 맞부딪히는 물막이 · 한 무릎(sim/twingim.luau — 2026-11-27)
	end
	-- 묶였거나 넘어져 있다: 하던 것을 그만두고 선다(풀리면 잠깐 뒤에 다시 고른다). 예고하던 중이면 표시해 둔 자리도 거둔다. 뛰어오른 중이면 그 자리에 내려선다
	if (mob.bind or 0) > 0 or (mob.stun or 0) > 0 then
		if mob.state ~= "idle" then
			if mob.state == "tell" then
				self:bossSpotsOff(mob)
			end
			mob.state, mob.t, mob.pat = "idle", 0, 0
			mob.chain, mob.chainRest, mob.chainPat, mob.quick, mob.alt = nil, nil, 0, 1, 0
		end
		mob.rest = math.max(mob.rest, 0.4)
		return
	end
	if mob.state == "roar" then
		-- 체력 구간의 포효: 그동안은 치지 않는다(때릴 틈)
		if mob.t >= S.phase.time then
			mob.state, mob.t, mob.rest = "idle", 0, 0.5
		end
		return
	end
	local p = S.patterns[mob.pat]
	local quick = mob.quick or 1
	if mob.state == "tell" then
		local tell = BossPat.tell(p, quick)
		local target = if mob.target then heroes[mob.target] else nil
		if (mob.slide or 0) > 0 then
			-- 연속기: 예고하면서 한 걸음 다가선다(서는 거리 keep 안으로는 들어가지 않는다)
			if target and target.alive then
				local dx = target.x - mob.x
				local mv = math.min(mob.slide, 130 * dt, math.max(0, math.abs(dx) - S.keep))
				mob.x = math.clamp(mob.x + sign(dx) * mv, mob.a, mob.b)
			end
			mob.slide -= 130 * dt
		end
		if p.leap and mob.t < tell - 0.25 and target and target.alive then
			mob.aim = target.x -- 도약: 뛰기 0.25초 전까지 겨눈 사람을 따라간다
		end
		if p.jumpDodge then
			-- 경고를 보고 뛰면 피한다(2026-12-10 S699 사용자 "근거리 패턴 경고장판보고 점프하면 피해져야지" — 잔재의 뼈 날개 · 수정 가시):
			--  경고가 뜬 동안 한 번이라도 보스의 바닥에서 HOP_UP점 넘게 떠올랐으면 그 패턴에 맞지 않는다(bossStrike)
			for _, h in heroes do
				if h.alive and mob.y - h.y > HOP_UP then
					mob.hopped = mob.hopped or {}
					mob.hopped[h.id] = true
				end
			end
		end
		if p.spots and p.spots.follow and mob.t < tell - p.spots.follow and target and target.alive and self.blasts then
			-- 따라가는 자리(쇠사슬 간수의 등롱 불꽃 — 2026-12-02): 터지기 follow초 전까지 겨눈 사람의 자리 · 발판 높이로 옮긴다(그 뒤로는 멈춘다 — 그때 비켜서면 피한다)
			local lo, hi = BossPat.bounds(self.scene)
			mob.aim, mob.aimY = target.x, BossPat.floorBelow(self.scene, target.x, target.y)
			for _, b in self.blasts do
				if b.mob == mob and b.pat == p.id then
					b.x, b.y = math.clamp(target.x + (b.off or 0), lo + p.spots.r, hi - p.spots.r), mob.aimY
				end
			end
		end
		if mob.t >= tell then
			mob.t = 0
			if p.leap then
				-- 뛰어오른다 — 내려앉을 때 친다
				mob.leapFrom = mob.x
				mob.leapTo, mob.dir = BossPat.leapTo(p, mob.x, mob.dir, mob.aim, mob.a, mob.b)
				mob.landed = false
			else
				self:bossStrike(mob, p, heroes, events)
			end
			if p.dash then
				mob.state, mob.dashHit = "dash", {}
			else
				mob.state = "act"
			end
		end
		return
	elseif mob.state == "act" then
		if p.leap and not mob.landed then
			local k = math.min(1, mob.t / p.leap.time)
			mob.x = mob.leapFrom + (mob.leapTo - mob.leapFrom) * k
			mob.alt = BossPat.leapAlt(p, mob.t)
			if k >= 1 then
				mob.landed, mob.alt = true, 0
				self:bossStrike(mob, p, heroes, events)
			end
		end
		-- 치면서 한 걸음 내디딘다: 처음 STEP_TIME초 안에 다 간다(act = 친 뒤에 굳어 있는 시간 — 받은 공격 그림의 길이에 맞춰 길다. 그동안 걷지도 돌아서지도 않는다)
		local act = BossPat.act(p, quick)
		local stepT = math.min(act, STEP_TIME)
		if p.step and stepT > 0 then
			local part = math.min(mob.t, stepT) - math.min(mob.t - dt, stepT)
			if part > 0 then
				mob.x = math.clamp(mob.x + mob.dir * p.step * part / stepT, mob.a, mob.b)
			end
		end
		if mob.t >= act then
			self:bossDone(mob, p, heroes)
		end
		return
	elseif mob.state == "dash" then
		-- 내달리기: 보는 쪽의 끝까지. 달리는 몸에 닿은 사람은 한 번 맞는다(발이 up보다 높이 떠 있으면 넘어간다)
		local hw = bodyOf(mob)
		mob.x = math.clamp(mob.x + mob.dir * p.dash.speed * dt, mob.a, mob.b)
		for id, h in heroes do
			if not mob.dashHit[id] and inZone(mob, h, mob.x - hw, mob.x + hw, p.dash.up) then
				mob.dashHit[id] = true
				self:hurtHero(events, h, mob, p.mul)
			end
		end
		if mob.x <= mob.a or mob.x >= mob.b then
			mob.dashHit = nil
			self:bossDone(mob, p, heroes)
		end
		return
	end
	-- 쉬며 다가온다: 가장 가까운 살아 있는 사람을 본다(연막 안의 사람은 놓친다)
	mob.rest = math.max(0, mob.rest - dt)
	local target, bestD = nil, math.huge
	for id, h in heroes do
		if h.alive and not Buffs.stealth(h) then
			local d = math.abs(h.x - mob.x)
			if d < bestD then
				target, bestD = h, d
				mob.target = id
			end
		end
	end
	if not target then
		mob.state, mob.target = "idle", nil
		return
	end
	local dx = target.x - mob.x
	if dx ~= 0 and not S.fixed then -- (걷지도 돌아보지도 않는 보스 — 묵은 용 2026-11-14 — 는 보는 쪽 그대로: 등 뒤는 꼬리)
		mob.dir = sign(dx)
	end
	-- 체력 구간: 한 번 포효한다 — 그 뒤로 새 패턴이 열리고(from) 쉬는 틈이 짧아진다
	if S.phase and not mob.raged and mob.hp <= mob.maxHp * S.phase.at then
		mob.raged = true
		mob.state, mob.t, mob.pat = "roar", 0, 0
		mob.chain, mob.chainPat = nil, 0
		return
	end
	if mob.rest <= 0 then
		mob.tgtUp = mob.y - target.y -- 겨눈 사람의 발이 보스의 바닥에서 얼마나 높은가(발판 위 — 패턴의 high · 2026-12-02 유저 의견 「공중 발판에서 서서 잡는다」)
		local pick, i = self:bossPick(mob, math.abs(dx))
		if pick then
			self:bossStart(mob, i, target)
			return
		end
	end
	-- 쌍둥이(2026-11-14): 짝이 서 있으면 저마다 제 쪽에서 다가간다(겹치지 않게 · 협공 — sim/twingim.luau의 goal)
	local tg = if mob.twin then Twin.goal(self, mob, target) else nil
	if tg then
		local gx = tg - mob.x
		if math.abs(gx) > 6 then
			mob.dir = sign(gx)
			mob.x = math.clamp(mob.x + mob.dir * mob.def.speed * (if mob.raged then 1.15 else 1) * dt, mob.a, mob.b)
			mob.state = "run"
		else
			mob.state = "idle"
		end
		return
	end
	if math.abs(dx) > S.keep then
		mob.x = math.clamp(mob.x + mob.dir * mob.def.speed * (if mob.raged then 1.15 else 1) * dt, mob.a, mob.b)
		mob.state = "run"
	else
		mob.state = "idle"
	end
end

-- 한 걸음. 일어난 일의 목록을 돌려준다: hurt(사람이 맞음) · shot(화살이 생김) · shotEnd
-- 경험치 · 떨어진 것을 나눌 사람들: 넘겨받은 파티원 가운데 지금 이 방에 살아 있는 사람만(쓴 사람은 늘 — 2026-10-18 검토: 2~4차 스킬 · 분신은
--  쓰기 시작할 때의 파티원 목록을 끝까지 써서, 그사이 쓰러지거나 · 맵을 옮기거나 · 파티를 나간 사람도 경험치 · 퀘스트의 숫자를 받았다)
function Room:liveMates(hero, mates)
	if not mates then
		return { hero }
	end
	if not self.here then
		return mates -- (방을 아직 한 번도 돌리지 않았다 — 검사가 바로 친 때)
	end
	local out = {}
	for _, m in mates do
		if m == hero or (m.alive and self.here[m]) then
			table.insert(out, m)
		end
	end
	return out
end

-- 그 사람이 이 방을 떠났다(맵을 옮겼다 · 나갔다 · 캐릭터 고르기로 — 서버 world.luau가 부른다): 그 사람의 늦게 드는 타(붙는 불 · 분신)를 버린다.
--  2026-10-18 검토: 떠난 리퍼의 붙는 불이 보스를 쓰러뜨려, 방의 아무도 그 몫을 받지 못했다(놓인 것은 stepPlaced가 이미 걷는다)
function Room:forget(hero)
	if self.laters then
		for i = #self.laters, 1, -1 do
			if self.laters[i].hero == hero then
				table.remove(self.laters, i)
			end
		end
	end
	-- 그 사람이 놓은 설치 · 소환(리퍼의 저승문 · 망령 · 분신 …)과 날아가는 것 · 남은 타이머도 버린다(2026-11-05 사용자 "리퍼 분신, 리퍼 저승문을 설치하고 맵을 이동하면 안보여
	--  보이지 않는데 데미지는 들어가 이런 버그가 존재해서는안된다"): 서버는 사람이 있는 방만 돌려(world.luau), 떠난 방이 비면 놓인 것이 그대로 남았다가 주인이 돌아오면 다시 쳤다 — 화면은 떠날 때 지웠다
	if self.placed then
		for i = #self.placed, 1, -1 do
			if self.placed[i].owner == hero then
				table.remove(self.placed, i)
			end
		end
	end
	local goneCrystals = self:dropCrystals(hero) -- 달 수정(무니 — 2026-11-23): 세운 사람이 떠나면 사라진다(방에 남은 사람들에게는 서버 world.luau가 알린다)
	if self.caster then
		self.caster:drop(hero)
	end
	return goneCrystals -- (걷힌 달 수정의 번호들 — 없으면 nil)
end

-- 길드 보스의 방(scene.gboss)의 재는 시계(없으면 만든다 — 방이 처음 돌기 전에 든 타도 센다)
function Room:gbClock()
	local g = self.gb
	if not g then
		local B = require(script.Parent.Parent.data["guildwar.generated"]).boss
		g = { t = 0, sum = 0, on = false, idle = 0, time = B.time, wait = B.wait }
		self.gb = g
	end
	return g
end

function Room:step(heroes, dt: number)
	local events = {}
	self.time += dt
	-- 길드 보스의 방(scene.gboss): 재는 시계 — 첫 타격부터(또는 들어와 wait초가 지나면) 흐른다 · 끝났는지는 서버(world.luau의 World.gbossStep)가 본다
	if self.scene and self.scene.gboss then
		local g = self:gbClock()
		if g.on then
			g.t += dt
		else
			g.idle += dt
			if g.idle >= g.wait then
				g.on = true
			end
		end
	end
	self.heroes = heroes -- 지금 방에 있는 사람들(스토리 보스를 쓰러뜨리면 모두에게 잡은 것으로 친다 — Room:strike)
	self.here = {} -- 그 사람들(값으로 찾는다 — Room:liveMates)
	for _, h in heroes do
		self.here[h] = true
	end
	if self.bosses then
		self:stepPresence(heroes)
	end
	if self.scene and self.scene.story then
		self:stepStory(heroes)
	end
	if self.rift then
		Rift.step(self, heroes, dt) -- 토벌: 물결 · 제한 시간
	end
	if self.weekly then
		Weekly.step(self, dt) -- 주간 보스: 제한 시간(2026-10-24)
	end
	if self.eliteNews then
		-- 사냥터 정예가 나왔다: 방 사람들에게(화면이 알림을 띄우고 그 자리의 높이로 그린다)
		local e = self.eliteNews
		self.eliteNews = nil
		table.insert(events, { type = "elite", mob = e.id, kind = e.kind, x = e.x, y = e.y })
	end
	for _, mob in self.mobs do
		-- 졸개에 걸린 것이 풀려 간다: bind 묶임 · bindImm 다시 묶이지 않는 시간 · stun 넘어짐 · rend 갈라짐(받는 피해 +)
		if (mob.bind or 0) > 0 then
			mob.bind = math.max(0, mob.bind - dt)
		end
		if (mob.bindImm or 0) > 0 then
			mob.bindImm = math.max(0, mob.bindImm - dt)
		end
		if (mob.stun or 0) > 0 then
			mob.stun = math.max(0, mob.stun - dt)
		end
		if (mob.rend or 0) > 0 then
			mob.rend = math.max(0, mob.rend - dt)
		end
		self:stepMob(mob, heroes, dt, events)
	end
	-- 화살
	for i = #self.shots, 1, -1 do
		local s = self.shots[i]
		local move = s.speed * dt
		s.x += s.dir * move
		s.left -= move
		local done = s.left <= 0 or Physics.cell(self.scene, math.floor(s.x / 16), math.floor(s.y / 16)) == "#"
		if not done then
			for _, h in heroes do
				local sd = s.mob.def.atk.shot
				local hw, hh = (sd.w or 4) / 2, (sd.h or 0) / 2 -- 날아가는 것의 반폭 · 반높이(화살은 점이다)
				if h.alive and math.abs(h.x - s.x) <= HERO_W + hw and s.y - hh <= h.y and s.y + hh >= h.y - HERO_H then
					self:hurtHero(events, h, s.mob, s.mob.def.atk.mul)
					done = true
					break
				end
			end
		end
		if done then
			table.insert(events, { type = "shotEnd", id = s.id })
			table.remove(self.shots, i)
		end
	end
	-- 몬스터의 마법: 뜬 자리에 고정되어 예고(wait)가 지나면 그 안의 사람이 모두 맞는다. 끝(life)까지 남았다가 사라진다
	for i = #self.casts, 1, -1 do
		local c = self.casts[i]
		c.t += dt
		local front = c.def.place == "front"
		if front then
			-- 몬스터를 따라 붙는다. 쓴 몬스터가 쓰러졌으면 사라진다
			if c.mob.state == "dead" then
				table.remove(self.casts, i)
				continue
			end
			c.x, c.y = c.mob.x + c.dir * c.def.from[1], c.mob.y - c.def.from[2]
		end
		if not c.done and c.t >= c.def.wait then
			c.done = true
			for _, h in heroes do
				if not h.alive then
					continue
				end
				local inside = false
				if front then
					local dx = (h.x - c.x) * c.dir
					inside = dx >= -HERO_W and dx <= c.def.w + HERO_W and math.abs(h.y - 10 - c.y) <= c.def.h + 10
				elseif math.abs(h.x - c.x) <= c.def.w + HERO_W + 1 then
					inside = if c.def.place == "feet" then h.y > c.y - c.def.h and h.y - HERO_H < c.y + 2 else math.abs(h.y - 10 - c.y) <= c.def.h + 10
				end
				if inside then
					self:hurtHero(events, h, c.mob, c.mob.def.atk.mul)
				end
			end
		end
		if c.t >= c.def.life then
			table.remove(self.casts, i)
		end
	end
	-- 스토리 보스의 물결(땅 울림): 바닥을 따라 가며, 닿은 사람은 한 번 맞는다(발이 up보다 높이 떠 있으면 넘어간다)
	if self.waves then
		for i = #self.waves, 1, -1 do
			local w = self.waves[i]
			if w.mob and (w.mob.state == "dead" or w.mob.state == "gone") then
				table.remove(self.waves, i) -- 보스가 쓰러지면 물결도 사라진다(터지는 자리처럼 — 2026-10-18 검토: 쓰러뜨린 뒤에 물결에 맞아 쓰러질 수 있었다)
				continue
			end
			if (w.wait or 0) > 0 then
				w.wait -= dt -- 연속 검기: 차례를 기다린다
				continue
			end
			local move = w.def.speed * dt
			w.x += w.dir * move
			w.left -= move
			for id, h in heroes do
				-- cx = 맞는 자리의 가운데가 그림의 발(w.x)에서 가는 쪽으로 비켜 있는 만큼(2026-12-02 사용자 "맞춰" — w · cx · up · lift = 그림의 또렷한 몸: 시험 230)
				if not w.hit[id] and h.alive and math.abs(h.x - (w.x + w.dir * (w.def.cx or 0))) <= w.def.w + HERO_W and w.y - h.y < w.def.up and w.y - h.y >= (w.def.lift or 0) and h.y <= w.y + 4 then -- lift = 발이 이만큼 떠 있어야 맞는다(높은 화살: 서 있으면 머리 위로 지나간다 — 2026-10-27)
					w.hit[id] = true
					self:hurtHero(events, h, w.mob, w.mul, nil, nil, w.pat)
				end
			end
			if w.left <= 0 or Physics.cell(self.scene, math.floor(w.x / 16), math.floor((w.y - 1) / 16)) == "#" then
				table.remove(self.waves, i)
			end
		end
	end
	-- 스토리 보스가 표시한 자리(불씨 뿌리기 · 봉화 불기둥): 때가 되면 터진다 — 그 위에 선 사람이 맞는다(발이 up보다 높이 떠 있으면 안 맞는다). 보스가 쓰러지면 사라진다
	if self.blasts then
		for i = #self.blasts, 1, -1 do
			local b = self.blasts[i]
			if b.mob.state == "dead" or b.mob.state == "gone" then
				table.remove(self.blasts, i)
				continue
			end
			b.t -= dt
			if b.t <= 0 then
				for _, h in heroes do
					if h.alive and math.abs(h.x - b.x) <= b.def.r + HERO_W and b.y - h.y < b.def.up and h.y <= b.y + 4 then
						self:hurtHero(events, h, b.mob, b.mul, nil, nil, b.pat)
					end
				end
				if b.def.stay then
					-- 박힌 채 남는 것(잠든 첫 용의 수정 비 — 2026-11-14): stay초 동안 그 자리(stayR)에 닿으면 stayMul배로 아프다(한 사람에 1초에 한 번)
					self.stays = self.stays or {}
					table.insert(self.stays, { mob = b.mob, x = b.x, y = b.y, t = b.def.stay, def = b.def, mul = (b.mul or 1) * (b.def.stayMul or 0.5), hit = {}, pat = b.pat })
				end
				table.remove(self.blasts, i)
			end
		end
	end
	if self.stays then
		for i = #self.stays, 1, -1 do
			local st = self.stays[i]
			st.t -= dt
			if st.t <= 0 or st.mob.state == "dead" or st.mob.state == "gone" then
				table.remove(self.stays, i)
				continue
			end
			for _, h in heroes do
				if h.alive and math.abs(h.x - st.x) <= (st.def.stayR or st.def.r) + HERO_W and st.y - h.y < (st.def.stayUp or 40) and h.y <= st.y + 4 and (st.hit[h.id] or -math.huge) <= self.time then
					st.hit[h.id] = self.time + 1
					self:hurtHero(events, h, st.mob, st.mul, nil, nil, st.pat)
				end
			end
		end
	end
	-- 보스의 기믹(폭탄의 도화선 · 되날아가는 폭탄 · 갈고리 · 되찾은 불씨 · 가짜의 걸음) + 맞는 셈에서 쌓인 알림(연막이 걷힘)
	if self.embers then
		Gim.tick(self, heroes, dt, events)
	end
	if self.lavaBoss then
		LavaGim.tick(self, heroes, dt, events) -- 마그마 혹 · 심장(용암 거인)
	end
	if self.twinBoss then
		Twin.tick(self, heroes, dt, events) -- 쌍둥이: 맞부딪히는 물막이 · 홀로 남은 쪽의 시계 · 수문 잠그기 · 일으켜 세우기(2026-11-14 · 11-27)
	end
	if self.gimQ and #self.gimQ > 0 then
		for _, e in self.gimQ do
			table.insert(events, e)
		end
		table.clear(self.gimQ)
	end
	-- 설치 · 소환
	if self.placed and #self.placed > 0 then
		self:stepPlaced(heroes, dt, events)
	end
	-- 조금 뒤에 넣기로 한 타(붙는 불): 때가 된 것을 풀어 그 사람의 일로 알린다
	if self.laters then
		for i = #self.laters, 1, -1 do
			local job = self.laters[i]
			if self.time >= job.at then
				table.remove(self.laters, i)
				local result = { hits = {}, kills = {} }
				job.fn(result)
				if #result.hits > 0 then
					table.insert(events, { type = "kit", hero = job.hero.id, result = result })
				end
			end
		end
	end
	-- 가시: 닿아 있으면 약한 피해 — 최대 체력의 spike%. 맞은 뒤 잠깐(invuln)은 다시 맞지 않아, 닿아 있는 동안 그 간격으로 한 번씩 든다.
	--  사용자 2026-10-08: "맵에 가시 있잖아요 그거 닿으면 데미지 입게 약한데미지 입게하세요". 피해를 받지 않는 버프(버티기 …) 동안에는 들지 않는다
	if self.scene then
		for _, h in heroes do
			if h.alive and h.invuln <= 0 and Physics.onSpike(self.scene, h.x, h.y) and not Buffs.guard(h) then
				local dmg = Hero.hurt(h, math.max(1, h.maxHp * RULES.spike / 100), self:bossFight())
				if dmg > 0 then
					table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = h.x, dead = not h.alive })
				end
			end
		end
	end
	-- 쉬는 곳(쉼터 · 작은 마을 · 마을 — 장면의 rest): 그 자리에 wait초 가만히 서 있으면 every초마다 최대 체력의 heal%가 찬다. 움직이거나 맞으면 처음부터 다시 센다.
	--  승인받은 맵 배치 계획의 "쉼터 · 작은 마을에서 쉬면 체력이 찬다"(숫자는 [제안] — combat.js의 COMBAT.rest). h.rest = { t = 가만히 선 시간, x, y = 그 자리, hp = 그때의 체력 }
	if self.scene and self.scene.rest then
		local R = RULES.rest
		for _, h in heroes do
			local r = h.rest
			if not r or not h.alive or not Hero.canHeal(h) or math.abs(h.x - r.x) > 0.5 or math.abs(h.y - r.y) > 0.5 or h.hp < r.hp then
				h.rest = { t = 0, x = h.x, y = h.y, hp = h.hp }
			elseif h.hp >= h.maxHp then
				r.t, r.hp = 0, h.hp
			else
				local before = r.t
				r.t += dt
				if r.t >= R.wait + R.every and math.floor((r.t - R.wait) / R.every) > math.floor((before - R.wait) / R.every) then
					local gain = math.min(h.maxHp - h.hp, math.max(1, math.floor(h.maxHp * R.heal / 100 + 0.5)))
					h.hp += gain
					table.insert(events, { type = "healed", hero = h.id, amount = gain })
				end
				r.hp = h.hp
			end
		end
	end
	-- 2~4차의 쓰는 스킬: 구간의 타 · 늦게 터지는 것 · 날아가는 것
	self.caster:step(heroes, dt, events)
	-- 스미는 독(리븐 1차 패시브 — 2026-12-15 S774 사용자 "베놈 이런거 넣고 거의 상시지속되는 도트지속형 스킬넣고 패시브자동발동되는걸로"): 1초마다 그 사람에게 중독된 적에게
	--  power x POWER.dps x poison x 세기(살라맨더 화상과 같은 셈). 그 전(2026-10-30 ~ S772): 「venom」 — 표식 하나마다(이제 그 이름의 패시브는 없다)
	for _, hero in heroes do
		if hero.class == "riven" and hero.alive and hero.pass then
			local fx, s = Passives.get(hero, "poison")
			if fx and self.time >= (hero.pass.venom or 0) then
				hero.pass.venom = self.time + 1
				local result = nil
				local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero)
				for _, mob in self.mobs do
					if self:poisoned(hero, mob) then
						result = result or { hits = {}, kills = {} }
						local noteWas = self.noteSkill -- 보스 기록의 스킬 몫 = 스미는 독
						self.noteSkill = "rv_poison"
						self:proc(hero, mob, power * N.data.POWER.dps * fx.poison * s * RULES.dmgScale * (1 + RULES.targetBonus / 100), "venom", mob.x, mob.y - 12, self.matesOf and self.matesOf(hero), result)
						self.noteSkill = noteWas
					end
				end
				if result then
					table.insert(events, { type = "kit", hero = hero.id, result = result })
				end
			end
		end
	end
	-- 수정 방벽의 보호막(2026-12-03): 방벽이 끝나면 사라진다
	for _, hero in heroes do
		if (hero.shield or 0) > 0 and Buffs.wall(hero) <= 0 then
			hero.shield = 0
		end
	end
	-- 화상(살라맨더 꺼지지 않는 불 — 2026-12-01 밤 S574): 1초마다 그 사람이 묻힌 화상이 남은 적에게 — 초당 power x POWER.dps x burn x 세기(스미는 독과 같은 셈)
	for _, hero in heroes do
		if hero.class == "salamander" and hero.alive and hero.pass then
			local fx, s = Passives.get(hero, "burn")
			if fx and self.time >= (hero.pass.burnAt or 0) then
				hero.pass.burnAt = self.time + 1
				local result = nil
				local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero)
				for _, mob in self.mobs do
					local until0 = mob.burn and mob.burn[hero.id]
					if until0 and until0 >= self.time and mob.state ~= "dead" and mob.state ~= "gone" and mob.state ~= "spawn" then
						result = result or { hits = {}, kills = {} }
						local noteWas = self.noteSkill -- 보스 기록의 스킬 몫 = 꺼지지 않는 불(2026-12-02 — 그 전에는 「그 밖」)
						self.noteSkill = "sl_embers"
						self:proc(hero, mob, power * N.data.POWER.dps * fx.burn * s * RULES.dmgScale * (1 + RULES.targetBonus / 100), "burn", mob.x, mob.y - 12, self.matesOf and self.matesOf(hero), result)
						self.noteSkill = noteWas
					elseif until0 and until0 < self.time then
						mob.burn[hero.id] = nil
					end
				end
				if result then
					table.insert(events, { type = "kit", hero = hero.id, result = result })
				end
			end
		end
	end
	-- 달 수정: 때가 되면 사라진다
	for i = #self.crystals, 1, -1 do
		local c = self.crystals[i]
		if self.time >= c.till then
			table.remove(self.crystals, i)
			table.insert(events, { type = "crystalGone", id = c.id })
		end
	end
	-- 떨어진 것: 오래되면 사라진다
	for id, d in self.drops do
		if not d.keep and self.time - d.born >= RULES.dropLife then -- keep = 보상의 방의 보상(방이 닫힐 때까지 남는다 — sim/weekly.luau)
			self.drops[id] = nil
			table.insert(events, { type = "dropGone", id = id })
		end
	end
	return events
end

-- 상자(x0~x1, y0~y1)에 걸리는 살아 있는 졸개들(가까운 것부터, RULES.maxTargets마리까지)
-- cap = 몇 마리까지(없으면 RULES.maxTargets — 한 타에 8마리). 기술이 따로 정한 수가 있으면 그 수(묶음의 g.hit 옵션 targets — 2026-11-01 리퍼 그림자 흡혈 12)
function Room:mobsInBox(x0: number, x1: number, y0: number, y1: number, cx: number, cap: number?)
	local list = {}
	for _, mob in self.mobs do
		if mob.state ~= "dead" and mob.state ~= "gone" and mob.state ~= "spawn" then
			local hb = mob.hitBox
			if hb then
				-- 맞는 곳이 따로 정해진 보스(용암 거인 — 지금 페이즈의 부위): 발밑에서 [왼 · 오른 x, 아래 · 위 높이]
				if mob.x + hb[1] <= x1 and mob.x + hb[2] >= x0 and mob.y - hb[3] >= y0 and mob.y - hb[4] <= y1 then
					table.insert(list, mob)
				end
			elseif hb ~= false then -- (false = 지금은 맞지 않는다 — 부위가 바뀌는 중 · 못 속)
				local hw, up, hh = bodyOf(mob)
				if mob.x + hw >= x0 and mob.x - hw <= x1 and mob.y - up >= y0 and mob.y - up - hh <= y1 then
					table.insert(list, mob)
				end
			end
		end
	end
	table.sort(list, function(p, q)
		return math.abs(p.x - cx) < math.abs(q.x - cx)
	end)
	for i = #list, (cap or RULES.maxTargets) + 1, -1 do
		list[i] = nil
	end
	return list
end

-- 끌어당기기(2026-11-03 사용자 "몬스터가 안끌려오는데? 플레이어 코앞까지 끌려와야하는거야"): 졸개를 x로 옮긴다 — 활동 구간(a ~ b) 안에서만이 아니라 그 졸개가 선 발판의 끝까지
--  (벽 · 낭떠러지 앞 — 그 전에는 활동 구간 안에서만 움직여, 구간이 좁은 졸개(22점)는 거의 끌려오지 않았다). 구간 밖으로 끌려가면 구간을 그 자리까지 넓힌다
--  (넓히지 않으면 다음 걸음에 구간 끝으로 되돌아간다 · 다시 나타나면 처음 구간으로 — 위 respawn).
-- 높이 y(발밑)에서 x가 선 발판의 양 끝(도트 — 끝에서 6점 안쪽). 그 자리가 발판 위가 아니면 nil
local function floorSpan(scene, x: number, y: number): (number?, number?)
	local ty = math.floor(y / TILE + 0.5) -- 발밑의 칸(그 위에 선다)
	local function walk(tx: number): boolean
		local under, at = Physics.cell(scene, tx, ty), Physics.cell(scene, tx, ty - 1)
		return (under == "#" or under == "=") and at ~= "#"
	end
	local tx = math.floor(x / TILE)
	if not walk(tx) then
		return nil, nil
	end
	local l, r = tx, tx
	while l > 0 and walk(l - 1) do
		l -= 1
	end
	while r < scene.w - 1 and walk(r + 1) do
		r += 1
	end
	return l * TILE + 6, (r + 1) * TILE - 6
end
function Room:footSpan(mob): (number, number)
	if mob.span then
		return mob.span[1], mob.span[2]
	end
	local scene = self.scene
	local lo, hi = mob.a, mob.b
	if scene and scene.rows and not mob.def.fly then
		local l, r = floorSpan(scene, mob.homeX, mob.y)
		if l and r then
			lo, hi = math.min(lo, l), math.max(hi, r)
		end
	end
	mob.span = { lo, hi }
	return lo, hi
end
-- 끌어 모으기(2026-11-03 사용자 "아직도 플레이어 위치까지 몬스터가 안끌려와 보스는 끌려오면 안되는거고 일반몬스터는 지형상관없이 쫙 끌려와야하는건데"): 그림자 흡혈은
--  졸개를 지형과 상관없이 리퍼의 발밑 (x, y)로 옮긴다 — 다른 높이의 발판 · 벽 · 턱 · 낭떠러지 너머에서도(그 전에는 제 발판의 끝까지만 움직여, 진짜 사냥터 69곳에서
--  리퍼가 졸개 곁에 서서 쓰면 범위 안의 513마리 가운데 162마리가 오지 못했다). 높이도 옮긴다(화면에 높이를 보낸다 — snapshot의 열셋째) ·
--  옮긴 자리의 발판 끝까지가 새 활동 구간(그 발판에서 벗어나 허공을 걷지 않게) · 다시 나타나면 처음 자리 · 높이 · 구간으로(Room:unpull)
--  from = 리퍼가 선 가로 자리: 발판은 리퍼의 발밑에서 찾는다(2026-11-03 사용자 "3차스킬로 당겨서 처치했을 때 지형 안쪽으로 아이템이 떨어져서 못주워" — 그 전에는 옮길 자리
--  (리퍼 곁 8 ~ 16점)에서 찾아, 리퍼가 발판 끝 · 벽 곁에 서면 그 자리가 벽 속 · 허공이라 발판을 못 찾고 그대로 두었다: 진짜 사냥터 57곳 조사 2,799마리 가운데 232마리가 벽 속 · 허공에 섰다)
function Room:gatherMob(mob, x: number, y: number, from: number?)
	mob.a0, mob.b0, mob.y0 = mob.a0 or mob.a, mob.b0 or mob.b, mob.y0 or mob.y
	local lo, hi = x - 80, x + 80
	local scene = self.scene
	if scene and scene.rows and not mob.def.fly then
		local l, r = floorSpan(scene, from or x, y)
		if not l and from then
			l, r = floorSpan(scene, x, y)
		end
		if l and r then
			lo, hi = l, r
		elseif from then
			lo, hi = from, from -- (리퍼의 발밑에도 옮길 자리에도 발판이 없으면 리퍼의 자리 그대로)
		end
	end
	x = math.clamp(x, lo, hi)
	mob.x, mob.y, mob.goal = x, y, x
	mob.a, mob.b, mob.span = lo, hi, { lo, hi }
end
-- 끌려간 졸개를 처음 자리의 높이 · 활동 구간으로(다시 나타날 때)
function Room:unpull(mob)
	if mob.a0 then
		mob.a, mob.b, mob.a0, mob.b0 = mob.a0, mob.b0, nil, nil
	end
	if mob.y0 then
		mob.y, mob.y0, mob.span = mob.y0, nil, nil
	end
end
-- (x, y)의 발밑 높이: 그 자리부터 아래로 처음 디딜 발판의 윗면(공중에 떠 있으면 그 아래의 발판) · 없으면 y 그대로
function Room:groundUnder(x: number, y: number): number
	local scene = self.scene
	if not (scene and scene.rows) then
		return y
	end
	local tx = math.floor(x / TILE)
	for ty = math.max(0, math.ceil(y / TILE - 0.01)), scene.h - 1 do
		local under = Physics.cell(scene, tx, ty)
		if (under == "#" or under == "=") and Physics.cell(scene, tx, ty - 1) ~= "#" then
			return ty * TILE
		end
	end
	return y
end
-- 사람의 몸((x, y)가 발밑 가운데)이 서 있는 · 떨어지면 서게 될 땅: 그 땅 위의 가로 자리와 높이 · 발밑이 뚫렸으면(떨어져 나간다) nil
--  몸의 가운데와 양 발 끝을 다 본다(발판 끝에 발 하나만 걸치고 선 사람도 그 발판 — 셋 가운데 가장 높은 땅)
function Room:standUnder(x: number, y: number): (number?, number?)
	local scene = self.scene
	if not (scene and scene.rows) then
		return nil, nil
	end
	local bx, by = nil, nil
	for _, dx in { 0, -5, 4 } do
		local fy = self:groundUnder(x + dx, y)
		local l, r = floorSpan(scene, x + dx, fy)
		if l and r and (by == nil or fy < by) then
			bx, by = math.clamp(x, l, r), fy
		end
	end
	return bx, by
end
function Room:pullMob(mob, x: number)
	local lo, hi = self:footSpan(mob)
	x = math.clamp(x, lo, hi)
	if x < mob.a or x > mob.b then
		mob.a0, mob.b0 = mob.a0 or mob.a, mob.b0 or mob.b
		mob.a, mob.b = math.min(mob.a, x), math.max(mob.b, x)
	end
	mob.x = x
end

-- 졸개가 맞는다. 쓰러졌으면 true.
--  hitBy = 이번 삶에서 친 사람마다 깎은 체력([번호] = 점 — 쓰러지면 Room:strike가 거둔다: 퀘스트 · 일일 의뢰의 숫자 · 경험치를 때린 만큼 나눈다 — 2026-10-22)
--   남은 체력보다 큰 타는 남은 만큼만 센다(막타가 몫을 부풀리지 않게)
function Room:damageMob(mob, dmg: number, fromX: number, byId: any): boolean
	-- 개인 연무장(scene.dojo — 2026-10-26)의 수련 인형: 맞아도 쓰러지지 않는다(체력이 늘 가득 · 친 사람의 몫도 적지 않는다 — 보상이 없다). 맞으면 멈칫하는 동작만
	if self.scene and self.scene.dojo then
		-- 길드 보스의 방(scene.gboss — 2026-11-24 저녁 · 공방 design/guildwar.js): 준 피해를 잰다 — 첫 타격부터 time초 동안의 합(self.gb.sum). 시간이 끝난 뒤의 타격은 세지 않는다
		local g = if self.scene.gboss then self:gbClock() else nil
		if g and g.t < g.time then
			g.on = true
			g.sum += dmg
		end
		mob.hp = mob.maxHp
		mob.state, mob.t = "hit", 0
		return false
	end
	if mob.gim then
		self.gimQ = self.gimQ or {}
		dmg = Gim.dmgIn(self, mob, dmg, self.gimQ) -- 남은 불씨 단지마다 덜 받고 · 휘청이면 더 받는다 · 연막 동안 진짜를 맞힌 수
	elseif mob.lava then
		self.gimQ = self.gimQ or {}
		dmg = LavaGim.dmgIn(self, mob, dmg, self.gimQ) -- 지금 부위의 아래 끝까지만 · 휘청 · 심장을 깬 뒤 더 · 맞지 않는 때 0(용암 거인)
	elseif mob.clock then
		dmg = Clock.dmgIn(self, mob, dmg) -- 시계에서 떨어져 휘청이면 더 받는다(종지기 — 2026-11-14)
	elseif mob.heads then
		dmg = Heads.dmgIn(self, mob, dmg) -- 지금 빛나는 머리의 게이지 · 쓰러져 있으면 더 받는다(묵은 용 — 2026-11-14)
	elseif mob.seal then
		dmg = Seal.dmgIn(self, mob, dmg) -- 심장이 열리기 전에는 25% 아래로 내려가지 않는다 · 열린 동안 0(잠든 첫 용 — 2026-11-14)
	elseif mob.twin then
		dmg = Twin.dmgIn(self, mob, dmg) -- 맞부딪혀 한 무릎 꿇은 동안 더 받는다(쌍둥이 수문장 — 2026-11-27)
	elseif mob.sand then
		dmg = Sand.dmgIn(self, mob, dmg) -- 물이 돌아와 휘청이면 더 받는다 · 숨은 동안 0(모래에 묻힌 검은 꼬리 — 2026-12-03)
	elseif mob.whale then
		dmg = Whale.dmgIn(self, mob, dmg) -- 숨이 막힌 동안 넣은 피해가 게이지를 깎는다 · 숨을 토해 휘청이면 더 받는다(늙은 모래고래 — 2026-12-04 S625)
	elseif mob.cart then
		dmg = Cart.dmgIn(self, mob, dmg) -- 모래 갑옷이면 덜 · 금이 갔으면 더 받는다(발굴단의 모래 거상 — 2026-12-04 S625)
	elseif mob.root then
		dmg = Root.dmgIn(self, mob, dmg) -- 뿌리가 다시 감아 휘청이면 더 받는다 · 울부짖는 동안 0(깨어난 검은 뿔 — 2026-12-10 S710)
	elseif mob.wing then
		dmg = Wing.dmgIn(self, mob, dmg) -- 떨어져 휘청이면 더 받는다 · 솟은 동안 0(풀려난 검은 날개 — 2026-12-11 S719)
	end
	if mob.def.count then
		dmg = if dmg > 0 then 1 else 0 -- 체력이 「맞은 횟수」인 몬스터(산타 레이드의 산타 — 2026-12-21 S829b · 공방 combat.js MOBS의 count): 어떤 타든 1(레벨 · 장비와 상관없다 — 화면의 피해 숫자는 그대로)
	end
	local took = math.min(dmg, mob.hp)
	mob.hp = math.max(0, mob.hp - dmg)
	mob.target, mob.aggro = byId, 5
	if byId ~= nil and took > 0 then
		mob.hitBy = mob.hitBy or {}
		mob.hitBy[byId] = (mob.hitBy[byId] or 0) + took
		if self.weekly then
			Weekly.note(self, byId, mob, took) -- MVP(2026-11-07): 보스에게 · 보스 곁의 것에 넣은 피해
		end
	end
	if mob.hp <= 0 then
		mob.state, mob.t, mob.target = "dead", 0, nil
		mob.bind, mob.stun, mob.rend, mob.cracks = 0, 0, 0, 0
		if mob.gimAdd == "clockbox" then
			Clock.boxDown(self, mob) -- 태엽 상자가 부서졌다(종지기 — 남은 상자 수를 알린다)
		end
		if mob.seal then
			self.gimQ = self.gimQ or {}
			Seal.pulseStop(self, mob, self.gimQ) -- (검은 맥박의 핏줄이 남지 않게 — 2026-11-27)
		end
		if mob.frost then
			self.gimQ = self.gimQ or {}
			Frost.stop(self, mob, self.gimQ) -- (갇힌 사람을 풀고 얼어붙음을 거둔다 — 2026-12-03)
		end
		if mob.sand then
			self.gimQ = self.gimQ or {}
			Sand.stop(self, mob, self.gimQ) -- (검은 모래 표식을 거둔다 — 2026-12-03)
		end
		if mob.whale or mob.cart then
			self.gimQ = self.gimQ or {}
			;(if mob.whale then Whale else Cart).stop(self, mob, self.gimQ) -- (숨이 막힌 채 · 걸어가던 꼭두각시가 남지 않게 — 2026-12-04 S625)
		end
		if mob.root then
			self.gimQ = self.gimQ or {}
			Root.stop(self, mob, self.gimQ) -- (붉은 낙인을 거둔다 — 2026-12-10 S710)
		end
		if mob.wing then
			self.gimQ = self.gimQ or {}
			Wing.stop(self, mob, self.gimQ) -- (검은 깃을 거둔다 — 2026-12-11 S719)
		end
		if mob.boss and self.weekly and mob.kind == self.weekly.boss then
			-- 쌍둥이(2026-11-14): 짝이 살아 있으면 아직 격파가 아니다 — 짝에게 시계가 걸린다(sim/twingim.luau)
			if not (mob.twin and Twin.down(self, mob)) then
				Weekly.cleared(self) -- 주간 보스를 격파했다(서버가 방의 사람마다 이번 주의 격파를 적는다 — 2026-10-24)
				if mob.clock or mob.heads then
					-- 쓰러지며 남기는 말(2026-11-27 — 종지기 「…시각을… 알린다.」 · 세머리 「세 머리가 성 쪽을 보며 고개를 떨군다」: 설계의 gimmick.words.last)
					self.gimQ = self.gimQ or {}
					table.insert(self.gimQ, { type = "gim", k = "last", mob = mob.id })
				end
			end
		end
		return true
	end
	if mob.boss or mob.def.firm then
		return false -- 스토리 보스는 맞아도 하던 동작을 멈추지 않고 밀리지 않는다(firm = 산타 레이드의 산타도 — 2026-12-21 S829b)
	end
	-- 멈칫한다 · 조금 밀린다(폭탄병도 다른 몬스터처럼 맞으면 터뜨리던 것을 멈춘다)
	mob.state, mob.t = "hit", 0
	if mob.def.speed > 0 then -- 제자리 몬스터(굴 두더지)는 밀리지 않는다
		mob.x = math.clamp(mob.x + sign(mob.x - fromX) * 3, mob.a, mob.b)
	end
	return false
end

-- 그 졸개가 살아서 맞을 수 있는가
local function alive(mob): boolean
	return mob.state ~= "dead" and mob.state ~= "gone" and mob.state ~= "spawn"
end
-- 그 졸개를 겨눌 가로 자리: 부위가 있는 보스(용암 거인의 팔)는 손(mob.aimX — sim/caster.luau dress) · 아니면 몸의 자리(2026-12-15 S775 사용자 "용암거인 손이 있는부분이 히트박스라고 제발":
--  소환수 · 사출기가 고르는 거리 · 날아가는 곳이 벽(보스의 자리)이라 소환수가 벽 끝까지 가서야 쳤다)
local function aimOf(mob): number
	if mob.aimX then
		return mob.aimX
	end
	if mob.hitBox ~= nil then -- (아무도 2차 이상의 스킬을 쓰지 않아 caster가 아직 얹지 않았을 때 — 소환수만 싸우는 동안)
		local aim = LavaGim.aimAt(mob.def, mob.hp, mob.maxHp)
		if aim then
			return mob.x + aim[1]
		end
	end
	return mob.x
end

-- (x, y)에서 가장 가까운, 살아 있는 졸개(range 안 — except는 빼고). 사출기가 날아갈 곳을 찾는다
function Room:nearestMob(x: number, y: number, range: number, except: any)
	local best, bestD = nil, math.huge
	for _, mob in self.mobs do
		if mob ~= except and alive(mob) and math.abs(mob.y - y) <= 60 then
			local d = math.abs(aimOf(mob) - x)
			if d <= range and d < bestD then
				best, bestD = mob, d
			end
		end
	end
	return best
end

-- 졸개 하나에게 피해를 넣고 일을 적는다(out.hits — 쓰러지면 out.kills에 경험치 · 떨어지는 것까지). 쓰러졌으면 true.
--  extra = 그 타에 붙는 표시: proc(사출기 · 장치의 이름 — "echo" · "star" · "wisp" · "shard" · "ember" · "flame" · "reson") · sx · sy(그것이 날아오는 자리) · crit(치명타) · big(센 타)
--  lines = 그 타를 몇 줄로 적는가(타수 나누기 — sim/lines.luau. 없으면 1): 피해는 한 번에 넣고(타 하나 = out.hits의 한 칸, dmg = 합), 줄로 쪼갠 숫자는
--   그 칸의 lines = { 줄마다의 피해 … }(합 = dmg)로 붙인다 — 화면이 줄을 하나씩 위로 쌓아 띄운다(client/lune/boot.luau의 Hits)
--  crit = { chance(%), mul } — 줄마다 크리티컬을 따로 굴린다(사용자 2026-10-14: "한스킬의 스킬이여도 모든타수가 별개로 크리티컬 확률이 적용되는겁니다").
--   그때 dmg는 크리티컬 전의 피해다. 크리티컬이 터진 줄만 mul배 · 칸의 crits = { [몇째 줄] = true } · 하나라도 터지면 칸의 crit · big. 합(dmg)은 크리티컬까지 든 것
--  돌려주는 것: 쓰러졌는가 · 실제로 넣은 피해
-- 직업 · 차수마다의 보스 보정(공방 combat.js RULES.bossClass — 아래 Room:strike) — 보스가 아니면 1.
--  맞힌 목록(landed)에는 이것을 나눈 피해를 적는다: 그 피해의 몇 %로 한 번 더 나가는 덧타(불꽃 · 메아리 도끼 · 표창 · 불티 · 분신 · 그림자 · 칼날)가 Room:strike를 또 지나며 두 번 곱해지지 않게(2026-11-08)
--  보스 피해(모두 같은 것 — 2026-12-16 S787 사용자: "메이플식으로바꾸고 … 데미지=보스 공격시 데미지 … 데미지는 사냥에서도 적용이되는거고 보스 공격시 데미지는 보스에서만" ·
--   "보스피해는 다 동일개념인거야")도 여기서 — 모든 타(기술 · 덧타 · 독 · 화상 · 소환수)가 Room:strike를 지나서:
--   무기의 추가 옵션 「보스 데미지」(S784 — 공방 items.js EXTRA.pool의 boss) + 폭주의 「보스 피해」(버프 fx.boss — Buffs.bossAdd · 전에는 Passives.vs가 따로 곱했다)
--   + 겨울 이벤트의 사냥 버프 「보스 피해 +%」(hero.wnBoss — sim/winter.luau Winter.apply · 보스 · 수호목에게만, 연무장의 인형에는 전처럼 없다).
--   셈은 메이플식: 데미지 %와 한 칸에 더한다. 주는 피해에는 이미 데미지 %의 칸(Buffs.dmgBase — 장비의 데미지 % + 폭주의 추가 데미지)이 곱해져 있어,
--   (칸 + 보스 피해 합) / 칸을 곱하면 「1 + 데미지% + 보스 피해%」가 된다(S784 ~ S786은 셋을 저마다 따로 곱했다).
--   연무장의 인형 · 수호목에도(보스처럼) 무기 옵션 · 폭주의 보스 피해. 직업 · 차수마다의 보스 보정(RULES.bossClass)은 능력치가 아니라 직업의 숫자라 그대로 따로 곱한다(보스 · 수호목에게만)
function Room:bossMul(hero, mob): number
	if not (hero and mob and mob.def) then
		return 1
	end
	local isBoss = mob.def.boss or (self.scene and self.scene.gboss) -- (길드 보스의 방의 수호목은 보스로 친다 — 2026-11-24 저녁)
	if not isBoss and not (self.scene and self.scene.dojo == true) then
		return hero.wnMob or 1 -- (「설날 사냥 버프」의 「일반 몬스터 피해 +%」 — sim/winter.luau Winter.apply · 2026-12-30 S916: 보스 · 연무장에는 없다)
	end
	local add = Items.exOf(hero, "boss") / 100 + Buffs.bossAdd(hero)
	if isBoss and hero.wnBoss then
		add += hero.wnBoss - 1
	end
	local dmgBase = Buffs.dmgBase(hero)
	local buff = (dmgBase + add) / dmgBase
	if not isBoss or not RULES.bossClass then
		return buff
	end
	local bm = RULES.bossClass[hero.class]
	if typeof(bm) == "table" then
		bm = bm[math.clamp(hero.job or 1, 1, #bm)]
	end
	return (if typeof(bm) == "number" and bm > 0 then bm else 1) * buff
end
-- 룬의 배수(2026-12-16 S792 — sim/gem.luau): 그 타를 낸 스킬(key · 없으면 self.gemKey · self.noteSkill)에 낀 룬의 「피해 +%」 → 1 + p/100. 룬이 없으면 1.
--  모든 타가 Room:strike를 지나며 한 번 곱한다(사냥 · 보스 모두). 맞힌 목록(landed)에는 보스 보정처럼 이것도 나눈 피해를 적는다 — 그 피해에서 나가는 덧타가 두 번 곱하지 않게.
--  표식 · 그림자 분신은 그것을 남긴 스킬의 룬을 따른다(self.gemKey — Room:popMark · Room:cloneAfter가 적는다: 보스 기록의 몫 noteSkill은 그대로 「표식」 · 「그림자 분신」)
function Room:gemMul(hero, key: any?): number
	local fx = hero and hero.gemFx
	if not fx then
		return 1
	end
	local k = key or self.gemKey or self.noteSkill
	local p = if typeof(k) == "string" then fx[Kit.base(k)] else nil
	return if p then 1 + p / 100 else 1
end
function Room:strike(hero, mob, dmg: number, fromX: number, mates, out, extra, lines: number?, crit): (boolean, number)
	-- 기믹의 졸개(불씨 폭탄 · 가짜 두목 — 체력 1): 맞으면 되날아가거나 그을음으로 터진다 · 경험치 · 물건 · 숫자 없음(sim/thiefgim.luau)
	if mob.gimAdd and not mob.hpAdd then
		if not mob.away then
			self.gimQ = self.gimQ or {}
			Gim.addHit(self, hero, mob, self.gimQ)
		end
		return true, 0
	end
	-- 체력이 있는 기믹의 졸개(마그마 혹 · 용암 심장 — 용암 거인)는 보통의 졸개처럼 맞는다(부른 졸개라 경험치 · 물건이 없다) · 맞지 않는 때의 거인은 직접 맞히는 것도 막는다
	if mob.gimAdd and mob.away then
		return false, 0
	end
	if mob.gimAdd == "clockbox" and Clock.boxImmune(self, mob) then
		return false, 0 -- 큰 시계의 바늘이 가리키지 않는 태엽 상자(종지기 — 2026-11-27)
	end
	if mob.lava and LavaGim.immune(self, mob) then
		return false, 0
	end
	if mob.clock and Clock.immune(self, mob) then
		return false, 0 -- 시계 속에 숨은 종지기(2026-11-14)
	end
	if mob.seal and Seal.immune(self, mob) then
		return false, 0 -- 열린 심장에는 각성기만 닿는다(잠든 첫 용 — 2026-11-14 · 각성기는 Caster:strike가 봉인으로 센다)
	end
	if mob.sand and Sand.immune(self, mob) then
		return false, 0 -- 모래 속에 숨은 검은 꼬리(마르는 샘 — 2026-12-03)
	end
	if mob.root and Root.immune(self, mob) then
		return false, 0 -- 울부짖는 검은 뿔(뿌리 다시 감기 — 2026-12-10 S710)
	end
	if mob.wing and Wing.immune(self, mob) then
		return false, 0 -- 하늘로 솟은 검은 날개(폭풍의 눈 — 2026-12-11 S719)
	end
	-- 갈라짐(액시온의 쪼개기)이 걸린 적은 누구에게 맞든 더 아프다
	if (mob.rend or 0) > 0 then
		dmg = math.max(1, math.floor(dmg * (1 + CASTRULE.rend) + 0.5))
	end
	-- 직업마다의 보스 보정(2026-11-07 사용자 "보스 dps 밸런스가 안맞는데 … 밸런스를 똑바로 잡아야해" — 공방 combat.js의 RULES.bossClass):
	--  잘하는 사람의 손(리퍼의 사신화 가동 · 살라맨더의 강화판까지 — 시험 104 LUNE_RAID_EXPERT)으로 잰 보스 딜을 고르게 하는 배수. 보스에게만(사냥 · 기믹의 졸개는 그대로) ·
	--  차수마다 다르다(배열의 hero.job째 — 4차에만 있는 것(사신 각성 · 백열 …)이 있어 2차 · 3차 레이드의 차이가 Lv.150과 다르다)
	local bm = self:bossMul(hero, mob) * self:gemMul(hero) -- (룬 — 위 Room:gemMul · 2026-12-16 S792)
	if bm ~= 1 then
		dmg = math.max(1, math.floor(dmg * bm + 0.5))
	end
	local parts, crits = nil, nil
	if (lines or 1) > 1 then
		self.lineRng = self.lineRng or Random.new() -- 줄마다의 흔들림은 따로 굴린다(피해를 굴리는 self.rng의 차례를 바꾸지 않게)
		parts = Lines.split(dmg, lines :: number, self.lineRng)
		if #parts <= 1 then
			parts = nil
		elseif crit and crit.chance > 0 then
			local total = 0
			for i, d in parts do
				if self.rng:NextNumber(0, 100) < crit.chance then
					parts[i] = math.max(1, math.floor(d * crit.mul + 0.5))
					-- 크리티컬이 아닌 줄은 false로 채운다(2026-12-12 S734): 로블록스의 통신은 1부터 이어지지 않는 번호를 글자로 바꾸거나 버린다 — { [2] = true } → { ["2"] = true }.
					--  그래서 첫 줄이 크리티컬이 아니면 뒷줄의 크리티컬이 화면에서 보통 숫자(흰색)로 떴다
					crits = crits or table.create(#parts, false)
					crits[i] = true
				end
				total += parts[i]
			end
			dmg = total
		end
	end
	local dead = self:damageMob(mob, dmg, fromX, hero.id)
	-- 꺼지지 않는 불(살라맨더 4차 — 2026-12-01 밤 S574 사용자 "때릴때 몬스터, 보스몬스터한테 화상효과 뭍히는 패시브로"): 맞은 적에게 화상 burnT초(다시 맞히면 새로 · 사람마다 하나 · 겹치지 않는다)
	if not dead and hero.class == "salamander" and not (extra and extra.proc == "burn") then
		local bf = Passives.get(hero, "burn")
		if bf then
			mob.burn = mob.burn or {}
			mob.burn[hero.id] = self.time + bf.burnT
		end
	end
	local entry = { mob = mob.id, dmg = dmg, hp = mob.hp, dead = dead }
	if extra then
		for k, v in extra do
			entry[k] = v
		end
	end
	if parts then
		entry.lines = parts
	end
	if crits then
		entry.crits, entry.crit, entry.big = crits, true, true
	end
	table.insert(out.hits, entry)
	if dead then
		mob.marks = nil
		mob.burn = nil -- (화상도 — 다시 나오면 없다)
		mob.poison = nil -- (중독도 — 리븐 S774 · 표식이 터지는 차례 popAt은 S789에 없앴다)
		local hitBy = mob.hitBy or {}
		mob.hitBy = nil -- 다시 나오면 새로 센다
		-- 잠수 방지 날파리(2026-10-28): 아무것도 주지 않는다(경험치 · 물건 · 퀘스트와 일일 의뢰의 숫자 · 업적 · 영혼 · 매크로 확인의 처치 수)
		if mob.afk or mob.def.noLoot then -- (noLoot = 산타 레이드의 산타 — 2026-12-21 S829b: 몇 번이든 들어가 잡을 수 있어 선물은 서버 santaRaid.luau가 하루 횟수로 준다)
			table.insert(out.kills, { mob = mob.id, kind = mob.kind, x = mob.x, y = mob.y, xp = 0, ups = 0, gains = {}, credit = {}, loot = {} })
			return dead, dmg
		end
		-- 리퍼: 생기 흡수 · 사신 게이지(Room:reaperKill — 2026-10-31 게이지 직업)
		self:reaperKill(hero, mob, dmg, mates, out, extra)
		-- (꺼지지 않는 불의 「폭주 중 처치로 폭주 연장」은 뺐다 — 2026-12-01 밤 S574: 화상 패시브가 되었다)
		-- 저승문 곁에서 쓰러진 적은 사신 게이지를 더 채운다(그 수만큼의 처치 — 2026-10-31: 그 전 영혼)
		for _, p in self.placed or {} do
			if p.owner == hero and p.def.souls and math.abs(p.x - mob.x) <= p.def.near then
				if Kit.gainGauge(hero, "kill", p.def.souls - 1) then
					out.kit = true
				end
			end
		end
		-- 스토리 보스와 그가 부른 졸개: 경험치도 물건도 주지 않는다(보상은 그 메인 퀘스트의 것뿐). 보스는 방에 있는 모두에게 잡은 것으로 친다 — 서버가 gains의 사람마다 퀘스트를 센다
		if mob.boss or mob.add then
			local gains, credit = {}, {}
			if mob.boss and not (self.weekly and self.weekly.practice) then -- (연습의 방: 보스를 잡은 것으로 퀘스트 · 업적에 세지 않는다 — 2026-11-10)
				for _, h in self.heroes or { hero } do
					table.insert(gains, { hero = h.id, xp = 0, ups = 0, level = h.level })
					table.insert(credit, h.id)
				end
			end
			table.insert(out.kills, { mob = mob.id, kind = mob.kind, x = mob.x, y = mob.y, xp = 0, ups = 0, gains = gains, credit = credit, loot = {} })
			return dead, dmg
		end
		-- 던전의 몬스터(2026-10-21 사용자: "그 몬스터들은 아이템이나 경험치를 주는게 아니라 다잡고나서 던전 다깼다고 나오면서 일괄 경험치를 지급"):
		--  경험치 · 물건 · 퀘스트와 일일 의뢰의 숫자를 주지 않는다(보상은 다 쓰러뜨렸을 때 한꺼번에 — 서버의 riftPay)
		if self.scene and self.scene.quiet then -- 이야기 속의 싸움(2026-12-26 S864 아르테의 「마지막 싸움」): 미션의 셈만 하고 경험치 · 물건 · 퀘스트의 숫자를 주지 않는다
			table.insert(out.kills, { mob = mob.id, kind = mob.kind, x = mob.x, y = mob.y, xp = 0, ups = 0, gains = { { hero = hero.id, xp = 0, ups = 0, level = hero.level } }, credit = {}, loot = {} })
			return dead, dmg
		end
		if self.scene and self.scene.dungeon then
			table.insert(out.kills, { mob = mob.id, kind = mob.kind, x = mob.x, y = mob.y, xp = 0, ups = 0, gains = {}, credit = {}, loot = {} })
			return dead, dmg
		end
		-- 사냥터 정예: 보통의 것을 잡으면 센다(정예 자신 · 토벌의 물결은 세지 않는다)
		if self.eliteSlot and not mob.fieldElite and not mob.wave then
			self:eliteCount()
		end
		-- 경험치 = 때린 만큼 나눈다(2026-10-22 사용자: "지금 필드에서 막타 뺏기면 경험치도 못먹나?" → "때린만큼 나눠받기로 하자" — 전에는 막타를 친 사람 · 그 파티만 받았다).
		--  몫 = 이번 삶에서 그 사람이 깎은 체력 / 지금 이 방에 살아 있는 친 사람들이 깎은 체력의 합 — 떠났거나 쓰러진 사람의 몫은 남은 사람들의 비율로 나눈다(제가 정한 것).
		--  막타를 친 사람(hero)은 늘 든다(방이 스스로 친 타 — 독 · 소환 — 처럼 센 것이 없으면 그 사람이 다 받는다).
		--  그 사람의 몫은 같은 맵의 파티원과 지금처럼 나눈다(Party.share — 레벨 차이 · 벌칙은 받는 사람마다). 떨어지는 것 = 가장 많이 깎은 사람(과 그 파티)의 것
		local here = function(h)
			return h == hero or (h.alive and (not self.here or self.here[h]))
		end
		local who, total = {}, 0
		for _, h in self.heroes or { hero } do
			local d = hitBy[h.id] or 0
			if d > 0 and here(h) then
				table.insert(who, { hero = h, dmg = d })
				total += d
			end
		end
		if total <= 0 then
			who, total = { { hero = hero, dmg = 1 } }, 1
		elseif not hitBy[hero.id] then
			table.insert(who, { hero = hero, dmg = 0 }) -- (막타가 센 타가 아닌 때 — 몫 0이어도 떨어지는 것의 주인 후보로)
		end
		table.sort(who, function(p, q)
			return p.dmg > q.dmg or (p.dmg == q.dmg and p.hero == hero)
		end)
		local xpMul = if mob.fieldElite then FE.xp else 1 -- 사냥터 정예는 경험치가 xp배
		local sum, order = {}, {}
		local function matesOf(h)
			return self:liveMates(h, if h == hero then mates elseif self.matesOf then self.matesOf(h) else nil)
		end
		for _, w in who do
			-- (2026-11-19 검토: 보상이 멈춘 사람 · 하루 사냥 시간이 다 된 사람이 깎은 몫은 아무에게도 가지 않고, 룬의 저주를 받은 사람이 깎은 몫은 그만큼 줄어 간다 —
			--  그 전에는 그 사람 자신만 0이었고 같은 맵의 파티원은 그 사람이 깎은 몫을 다 받아, 멈춘 캐릭터로 때리고 곁에 세워 둔 캐릭터가 받을 수 있었다)
			local pay = if w.hero.rewardStop or w.hero.huntCap then 0 else 1 - (w.hero.curse or 0) -- 파티원에게 가는 몫에 곱한다(친 사람 자신의 벌칙은 Hero.killXp와 아래의 noReward가 본다)
			if w.dmg > 0 then
				local list = matesOf(w.hero)
				local part = (w.dmg / total) * Party.share(#list)
				for _, mate in list do
					if not sum[mate] then
						sum[mate] = 0
						table.insert(order, mate)
					end
					-- 사람마다 제 레벨 차이 · 벌칙을 넣은 경험치에 나눈 몫을 곱한다
					sum[mate] += Hero.killXp(mate, mob.lv, mob.def.hp) * xpMul * part * (if mate == w.hero then 1 else pay)
				end
			end
		end
		local gains, myXp, myUps = {}, 0, 0
		for _, mate in order do
			local xp = if sum[mate] > 0 then math.max(1, math.floor(sum[mate] + 0.5)) else 0 -- (0 = 보상이 멈춘 파티원이 깎은 몫뿐이었다)
			if mate.noReward or mate.huntCap then
				xp = 0 -- 매크로 확인: 사냥 보상이 멈췄다 · 문제가 떠 있다(2026-10-23 — server macroGuard.luau가 단다 · 저장하지 않는다) · 하루 사냥 시간이 다 됐다(huntCap — 2026-11-12 · server world.luau World.huntCapStep)
			end
			local ups = if xp > 0 then Hero.gainXp(mate, xp) else 0
			table.insert(gains, { hero = mate.id, xp = xp, ups = ups, level = mate.level })
			if mate == hero then
				myXp, myUps = xp, ups
			end
		end
		-- 퀘스트 · 일일 의뢰의 숫자를 받는 사람(credit): 경험치를 받는 사람(친 사람들 · 그 같은 맵의 파티원) + 이 몬스터를 한 대라도 친, 지금 이 방에 살아 있는 사람
		--  사용자 2026-10-21: "몇마리 잡아라 … 내가 한대만 치면 다른사람이 잡아도 잡은걸로 판정이 들어가야해요"
		local credit, counted = {}, {}
		for _, mate in order do
			if not mate.noReward then -- (보상이 멈춘 사람은 퀘스트 · 일일 의뢰의 숫자도 오르지 않는다)
				table.insert(credit, mate.id)
			end
			counted[mate.id] = true
		end
		for _, h in self.heroes or {} do
			if hitBy[h.id] and not counted[h.id] and h.alive and not h.noReward then
				table.insert(credit, h.id)
				counted[h.id] = true
			end
		end
		-- 떨어지는 것: 가장 많이 깎은 사람(같으면 막타)의 것 · 그 사람의 같은 맵 파티원도 줍는다
		local owner = nil
		for _, w in who do
			if not w.hero.noReward then
				owner = w.hero -- 보상이 멈춘 사람은 떨어지는 것의 주인이 되지 않는다(다음으로 많이 깎은 사람 — 아무도 없으면 떨어지지 않는다)
				break
			end
		end
		local list = if owner then matesOf(owner) else {}
		local drop, loot = nil, {}
		if owner then
			drop, loot = self:dropFor(owner, mob), self:lootFor(owner, mob)
		end
		if #list > 1 then
			local friends = {}
			for _, mate in list do
				friends[mate.id] = true
			end
			if drop then
				drop.friends = friends
			end
			for _, d in loot do
				d.friends = friends
			end
		end
		-- 실제로 때린 사람(이 몬스터의 체력을 깎은 사람 · 막타를 친 사람 — 소환수 · 설치물은 그 주인): 매크로 확인이 「사냥 중」을 셀 때 이 사람들만(server macroGuard)
		--  (2026-10-26 사용자: "사냥터에서 그냥 아무것도 안하고 잠수하고있었는데 매크로 정지당했다고억울하다고하면" — 전에는 경험치를 나눠 받는 같은 맵의 파티원도 처치로 세어,
		--   파티를 맺고 잠수한 사람이 파티원의 사냥으로 「사냥 중」이 되어 문제를 받고 · 잠수 중이라 놓쳤다)
		local hitters = { hero.id }
		for _, w in who do
			if w.dmg > 0 and w.hero ~= hero then
				table.insert(hitters, w.hero.id)
			end
		end
		table.insert(out.kills, { mob = mob.id, kind = mob.kind, x = mob.x, y = mob.y, xp = myXp, ups = myUps, gains = gains, credit = credit, hitters = hitters, drop = drop, loot = loot, elite = mob.fieldElite or nil, lv = mob.lv }) -- elite = 사냥터 정예(분석이 센다)
	end
	return dead, dmg
end

-- 사출기 · 장치가 따로 넣는 한 타(그 졸개 하나에게). (sx, sy) = 그것이 날아오는 자리(화면이 그린다)
--  tag = 그 타에 더 붙는 표시(i 몇째 발 · n 한 번에 나간 수 · hop 튕긴 것 · up 배운 강화(화면이 그 모습으로 그린다))
-- lines = 그 타를 몇 줄로 띄우는가(없으면 한 줄 — 소환 리퍼의 소환수: 공방 combat.js PLACED의 lines · 2026-12-02 사용자 "리퍼 순수 소환수딜을 타수분할하고")
function Room:proc(hero, mob, dmg: number, kind: string, sx: number, sy: number, mates, out, tag, lines: number?)
	local extra = { proc = kind, sx = math.floor(sx + 0.5), sy = math.floor(sy + 0.5) }
	if tag then
		for k, v in tag do
			extra[k] = v
		end
	end
	self:strike(hero, mob, math.max(1, math.floor(dmg + 0.5)), hero.x, mates, out, extra, lines)
end

-- 리퍼가 적을 쓰러뜨렸다(2026-10-31 리퍼 리마스터 — 공방 design/combat.js KIT1.reaper):
--  ① 생기 흡수(사용자: "피흡도 처치시 흡혈로 해서 보스전에서는 흡혈효율이 좋지않은데 사냥에서는 흡혈 잘되게"): 쓰러뜨릴 때마다 최대 체력의 passive.kill% —
--   맞히기만 해서는 되찾지 않는다(그 전: 한 타가 맞을 때마다 0.5%). 2026-11-01 사용자 "처치시로 바꿔서 피흡량 좀 올려도된다" → 2% → 4% · 깊은 흡수(3차)는 딜 패시브(넋 베기)가 되어 뺐다
--  ② 사신 게이지(2026-10-31 게이지 직업): 쓰러뜨릴 때마다 차오른다(Kit.gainGauge "kill" — 사신화 동안에는 차지 않는다). (낮의 「사신의 일격」은 뺐다)
function Room:reaperKill(hero, mob, dmg: number, mates, out, extra)
	if hero.class ~= "reaper" then
		return
	end
	local kit = KIT.reaper
	local s = Kit.scale(hero, "passive")
	if s > 0 and hero.alive and hero.hp < hero.maxHp and not mob.gimAdd and Hero.canHeal(hero) then -- (보스 기믹의 졸개 — 마그마 혹 · 심장 · 불씨 폭탄 · 가짜 두목 — 를 잡아서는 되찾지 않는다: 2026-11-05 "리퍼 피흡 … 보스 기믹을 씹는경우는 없어야한다")
		local heal = math.min(hero.maxHp - hero.hp, math.max(1, math.floor(hero.maxHp * kit.passive.kill / 100 * s + 0.5)))
		hero.hp += heal
		out.heal = (out.heal or 0) + heal
	end
	if Kit.gainGauge(hero, "kill") then
		out.kit = true
	end
end

-- 설치 · 소환(COMBAT.placed — 공방 design/combat.js의 PLACED)을 놓는다. pow = 세기(그 스킬 레벨의 배수). 달 수정을 심는 것은 out에 적힌다(Crystal로 알린다).
--  놓인 것 = { skill, def, owner(그 사람), x, y, till(사라지는 때), next(다음에 치는 때), pow } — 따라다니는 것은 같은 것을 하나만 둔다(다시 쓰면 새것으로 바뀐다)
function Room:place(hero, id: string, pow: number, out)
	local def = PLACED[id]
	local x, y = hero.x + hero.dir * (def.ahead or 0), hero.y
	if def.kind == "roam" then -- 떠도는 것(리퍼의 망령 — 2026-11-01)은 주인 등 뒤에서 나온다
		x = hero.x - hero.dir * (def.back or 0)
	end
	if def.kind == "crystal" or def.kind == "spring" then
		y = BossPat.settleY(self.scene, x, y) -- 뛰는 동안 놓아도 발밑의 땅에 선다(2026-12-13 S743 · 화면 kits/mooni.luau와 같은 셈)
	end
	if def.kind == "crystal" then
		self:addCrystal(hero, x, y, out, def.life)
		return nil
	end
	if not (def.tick or def.every or def.pull or def.heat) then
		return nil -- 버프만 거는 것(연막탄)
	end
	self.placed = self.placed or {}
	if def.kind == "follow" or def.kind == "roam" then
		-- 따라다니는 것 · 떠도는 것은 같은 것을 하나만 둔다 — 망령 군단 · 수호령 각성(4차)을 배웠으면 그 수까지(넘치면 먼저 부른 것이 사라진다)
		local keep = if id == "rp_ghost" then Passives.count(hero, "ghosts", 1) elseif id == "mn_guard" then Passives.count(hero, "guards", 1) else 1
		local have = 0
		for i = #self.placed, 1, -1 do
			local q = self.placed[i]
			if q.owner == hero and q.skill == id then
				have += 1
				if have >= keep then
					table.remove(self.placed, i)
				end
			end
		end
	end
	local life = def.life
	if def.atk then -- 소환 리퍼의 소환수(2026-12-01): 지속에 넋의 그릇 · 남은 시간을 캐릭터에 적는다(화면에 알린다 — Sums)
		life *= Kit.sumLife(hero)
		hero.kit.sums = hero.kit.sums or {}
		hero.kit.sums[id] = life
		if out then
			out.kit = true
		end
	end
	local p = { skill = id, def = def, owner = hero, x = x, y = y, till = self.time + life, next = self.time + (def.tick or def.every or 0), pow = pow, lv = Hero.skillLevel(hero, id) } -- lv = 놓을 때의 스킬 레벨(내리면 거둔다 — 2026-11-19)
	table.insert(self.placed, p)
	return p
end

-- 그 사람의 소환수(소환 리퍼 — def.atk)를 거둔다(2026-12-05 사용자 "버프나 리퍼 소환수 이런거 마우스 우클릭으로 … 해제되게"): 끝날 때를 지금으로 당긴다 —
--  다음 걸음(stepPlaced)이 시간이 다 된 것처럼 거두고 방 사람들에게 알린다(sums). 같은 스킬로 여럿이면(망령 군단) 모두. 거둔 것이 있으면 true
function Room:dismiss(hero, id: string): boolean
	local any = false
	for _, p in self.placed or {} do
		if p.owner == hero and p.skill == id and p.def and (p.def.atk or p.def.kind == "follow") and p.till > self.time then -- (follow = 무니의 수정 수호령 — 2026-12-23 S849)
			p.till = self.time
			any = true
		end
	end
	return any
end

-- 놓인 것들의 한 걸음: 태우고(field의 tick) · 치고(follow의 every) · 끌어당기고 · 열기를 올린다. 때가 됐거나 주인이 방에 없으면 사라진다
function Room:stepPlaced(heroes, dt: number, events)
	local here = {}
	for _, h in heroes do
		here[h] = true
	end
	local fit = RULES.dmgScale * (1 + RULES.targetBonus / 100)
	-- 소환수 합체(리퍼의 「사신의 시간」 — 2026-12-21 S833 사용자 "소환되어있던 모든 소환수가 합체해서 가장강한 소환수를 극딜시간동안 소환해서 딜하는걸로" · sim/kit.luau Kit.fused):
	--  그 버프가 걸려 있는 동안 그 리퍼의 소환수는 한 몸이다 — 하나(lead)만 움직이고 나머지는 그 자리에 붙는다 · 저마다 제 공격을 제 사이대로 그 자리에서 친다(데미지 x Kit.fuseMul) ·
	--   까마귀는 꿰뚫고 지나가지 않는다. 몸이 다가서는 거리 = 합쳐진 소환수 가운데 가장 짧은 range(모두의 공격이 닿게) · 빠르기 = 설계 BUFFS.rp_hour.body.speed.
	--  lead는 한 번 정하면 그 소환수가 사라질 때까지 그대로(중간에 부른 소환수가 lead가 되어 몸이 리퍼 곁으로 튀지 않게). 맵을 옮기면 새 방에서 다시 정한다(소환수는 Room:bringRoam이 데려온다)
	local fuse, fuseWas = nil, self.fuse
	for _, p in self.placed do
		local hero = p.owner
		if p.def.atk and here[hero] and p.till > self.time and Kit.fused(hero) then
			fuse = fuse or {}
			local f = fuse[hero]
			if not f then
				f = { lead = nil, first = p, reach = p.def.range, speed = COMBAT.buffs.rp_hour.fx.body.speed, was = fuseWas and fuseWas[hero] and fuseWas[hero].lead }
				fuse[hero] = f
			end
			if p.def.range < f.reach then
				f.reach, f.first = p.def.range, p
			end
			if p == f.was then
				f.lead = p
			end
		end
	end
	self.fuse = fuse
	if fuse then
		for hero, f in fuse do
			f.lead = f.lead or f.first -- (처음 합쳐질 때: 가장 가까이 붙어 싸우는 소환수의 자리에서)
			f.was, f.first = nil, nil
			if hero.alive then
				self:roam(f.lead, hero, dt, f)
			end
		end
	end
	for i = #self.placed, 1, -1 do
		local p = self.placed[i]
		local def, hero = p.def, p.owner
		if self.time >= p.till or not here[hero] or (not hero.alive and not def.atk) or (p.lv and p.lv > 0 and Hero.skillLevel(hero, p.skill) < p.lv) then -- (소환 리퍼의 소환수 def.atk는 주인이 쓰러져도 남는다 — 2026-12-01 사용자 "리퍼가 쓰러져도 남아있어야지")
			if def.atk and hero.kit and hero.kit.sums then
				hero.kit.sums[p.skill] = nil
				table.insert(events, { type = "sums", hero = hero.id }) -- (방 사람들의 화면에서도 거둔다)
			end -- (끝 = 그 스킬을 내렸다 — 놓을 때의 세기로 남지 않게, 2026-11-19 검토)
			table.remove(self.placed, i)
			continue
		end
		if def.atk then
			hero.kit.sums = hero.kit.sums or {}
			hero.kit.sums[p.skill] = p.till - self.time
			if not hero.alive then
				continue -- 주인이 쓰러져 있는 동안은 그 자리에 떠 있기만 한다(치지 않는다)
			end
		end
		if def.kind == "follow" then
			p.x, p.y = hero.x - hero.dir * def.back, hero.y
		elseif def.kind == "roam" then
			local f = if fuse and def.atk then fuse[hero] else nil
			if not f then
				self:roam(p, hero, dt)
			elseif f.lead ~= p then
				p.x, p.y, p.tg, p.dashT = f.lead.x, f.lead.y, f.lead.tg, 0 -- (lead = the one body: it already took its step above)
			end
		end
		if def.kind == "spring" then
			-- 치유의 샘(무니 「가호」의 수정 심기 — 2026-11-20 · 공방 combat.js PLACED.mn_plant_g): 곁의 아군 모두가 every초마다 최대 체력의 heal만큼(놓은 뒤 모드를 바꿔도 남은 시간 동안 그대로)
			if self.time >= p.next then
				p.next = self.time + def.every
				for _, m in self:liveMates(hero, if self.alliesOf then self.alliesOf(hero) elseif self.matesOf then self.matesOf(hero) else nil) do
					if m.alive and m.hp < m.maxHp and math.abs(m.x - p.x) <= def.range and math.abs(m.y - p.y) <= 80 and Hero.canHeal(m) then -- (검은 맥박의 핏줄 = 회복 금지 — 2026-11-27)
						local amount = math.min(m.maxHp - m.hp, math.max(1, math.floor(m.maxHp * def.heal * p.pow + 0.5)))
						m.hp += amount
						table.insert(events, { type = "healed", hero = m.id, amount = amount, by = hero.id })
					end
				end
			end
			continue
		end
		local result = nil
		local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero)
		-- 치유하는 것(수정 수호령 — design/combat.js PLACED의 heal · hurt, 2026-10-23 · 10-24 hurt 1 = 조금이라도 다치면): 칠 때가 되면 range 안의 나와 파티원 가운데 체력이 hurt 아래인 사람이 있으면
		--  치는 대신 가장 다친 사람을 최대 체력의 heal(마스터 — 스킬 레벨의 세기 p.pow)만큼 치유한다(사용자: "아군 회복에 본인도 포함 되어야해")
		-- 무니의 모드(2026-11-19 리마스터 — sim/kit.luau Kit.grace): 「검」 = 쏘기만 · 「가호」 = 치유만(다친 사람이 없으면 쉰다) · 사출기를 배우기 전 = 그 전처럼(다친 사람이 있으면 치유, 없으면 쏜다)
		local mode = if def.heal and hero.class == "mooni" and Kit.level(hero, "toggle") > 0 then (if Kit.grace(hero) then "grace" else "sword") else nil
		local healed = false
		if def.heal and mode ~= "sword" and self.time >= p.next and def.every then
			local best, low = nil, def.hurt or 1
			for _, m in self:liveMates(hero, if self.alliesOf then self.alliesOf(hero) elseif self.matesOf then self.matesOf(hero) else nil) do -- (치유 = 같은 맵의 파티원 모두 — 레벨 차이를 보지 않는다, 2026-10-24)
				local share = m.hp / math.max(1, m.maxHp)
				if m.alive and share < low and math.abs(m.x - p.x) <= def.range and math.abs(m.y - p.y) <= 80 and Hero.canHeal(m) then -- (회복 금지인 사람은 고르지 않는다 — 2026-11-27)
					best, low = m, share
				end
			end
			if best then
				p.next = self.time + def.every -- (쉬다가 치유할 때 밀린 때를 한꺼번에 따라잡지 않게 — 지금부터 센다)
				local amount = math.min(best.maxHp - best.hp, math.max(1, math.floor(best.maxHp * def.heal * p.pow + 0.5)))
				best.hp += amount
				table.insert(events, { type = "healed", hero = best.id, amount = amount, by = hero.id })
				healed = true
			end
		end
		if mode == "grace" and not healed and self.time > p.next then
			p.next = self.time -- (2026-11-19 검토: 「가호」에서 다친 사람이 없어 쉬는 동안 때를 쌓아 두지 않는다 — 50초 쉬고 「검」으로 바꾸면 밀린 25발이 한꺼번에 나갔다)
		end
		if def.atk then
			-- 소환 리퍼의 소환수(2026-12-01 — 공방 combat.js PLACED의 atk): 맡은 적이 range 안이면 제 공격을 친다. 초당 피해 = power x mul(= rate x POWER.dps) x 스킬 레벨 x 망령 지배 · 망령 숙련 —
			--  한 번의 피해는 every초어치 · 치는 사이는 every ÷ (버프의 공격 속도 x 군주의 호령)이라 빨라진 만큼 초당 피해가 는다
			local m = p.tg
			if self.time >= p.next and (p.dashT or 0) <= 0 and m and alive(m) and math.abs(aimOf(m) - p.x) <= def.range and math.abs(m.y - p.y) <= 30 then
				p.next = self.time + def.every / (Buffs.haste(hero) * Kit.sumHaste(hero, p.skill))
				local face = if aimOf(m) >= p.x then 1 else -1
				-- 판정 = 그 공격의 그림이 화면에 놓이는 네모 그대로(2026-12-01 사용자 "크기랑 보이는 이펙트범위랑 똑같아야해" — 공방 combat.js PLACED의 fxW · fxH · fxOx · fxOy · fxScale):
				--  그림을 놓는 자리 = shot 그 적의 가슴 · dive 소환수의 자리(그 적의 가슴 높이) · slash 소환수의 2도트 앞(그 적의 가슴 높이) · pillar 그 적의 발밑. 적은 가슴(발 위 12도트)이 그 네모 안이면 맞는다
				local sc = def.fxScale or 1
				local ax = if def.atk == "shot" or def.atk == "pillar" then aimOf(m) else p.x + (if def.atk == "slash" then face * 2 else 0)
				local ay = if def.atk == "pillar" then m.y else m.y - 12
				local xa, xb = ax - face * def.fxOx * sc, ax + face * (def.fxW - def.fxOx) * sc
				local lo, hi = math.min(xa, xb) - 6, math.max(xa, xb) + 6
				local top, bottom = ay - def.fxOy * sc - 6, ay + (def.fxH - def.fxOy) * sc + 6
				local targets = { m }
				for _, mob in self.mobs do
					if mob ~= m and alive(mob) and aimOf(mob) >= lo and aimOf(mob) <= hi and mob.y - 12 >= top and mob.y - 12 <= bottom then
						table.insert(targets, mob)
					end
				end
				local fused = fuse ~= nil and fuse[hero] ~= nil
				if def.atk == "dive" and not fused then
					p.dashV, p.dashT = face * def.line / def.dash, def.dash -- 그 줄을 따라 꿰뚫고 지나간다
				end
				local base = power * def.mul * def.every * p.pow * fit * Kit.sumDmg(hero) * (if fused then Kit.fuseMul(hero) else 1)
				local focus = if Kit.firing(hero) then Kit.focus(hero) else 1
				local sx, sy = p.x, p.y - 12
				local noteWas = self.noteSkill -- 보스 기록의 스킬 몫 = 그 소환수의 스킬(2026-12-02 사용자 "소환수 딜비중도 낮은거같고" → 점검: 그 전에는 「그 밖」(etc)으로 셌다 — sim/weekly.luau Weekly.note)
				self.noteSkill = p.skill
				for _, mob in targets do
					result = result or { hits = {}, kills = {} }
					local roll = 1 + self.rng:NextNumber(-RULES.spread, RULES.spread) / 100
					self:proc(hero, mob, base * roll * (if mob == hero.kit.mark then focus else 1), "summon", sx, sy, self.matesOf and self.matesOf(hero), result, { sum = p.skill, face = face, main = if mob == m then true else nil }, def.lines) -- (def.lines = 한 번의 공격을 몇 줄로 — 피해의 합은 그대로)
				end
				self.noteSkill = noteWas
			end
		end
		local roamAt = if def.kind == "roam" and not def.atk and self.time >= p.next then self:nearestMob(p.x, p.y, def.range, nil) else nil
		if not def.atk and not healed and mode ~= "grace" and self.time >= p.next and (def.tick or def.every) and (def.kind ~= "roam" or roamAt ~= nil) then
			local gap = def.tick or def.every
			p.next = if def.kind == "roam" then self.time + gap else p.next + gap -- (떠도는 것은 닿는 적이 있을 때만 친다 — 닿자마자 치고 그때부터 다시 센다)
			local targets = if def.tick then self:mobsInBox(p.x - def.w / 2, p.x + def.w / 2, p.y - def.h, p.y + 6, p.x) elseif roamAt then { roamAt } else { self:nearestMob(p.x, p.y, def.range, nil) }
			local noteWas = self.noteSkill -- (설치 · 소환 · 장판도 제 스킬의 몫으로 — 2026-12-02 · 위 소환수와 같다)
			self.noteSkill = p.skill
			for _, mob in targets do
				result = result or { hits = {}, kills = {} }
				local roll = 1 + self.rng:NextNumber(-RULES.spread, RULES.spread) / 100
				self:proc(hero, mob, power * def.mul * gap * p.pow * fit * roll, if def.tick then "field" else "summon", p.x, p.y - 12, self.matesOf and self.matesOf(hero), result)
			end
			self.noteSkill = noteWas
		end
		if def.pull then
			for _, mob in self.mobs do
				local dx = p.x - mob.x
				if alive(mob) and not mob.def.boss and math.abs(dx) < def.reach and math.abs(dx) > 4 and math.abs(mob.y - p.y) <= 60 then
					self:pullMob(mob, mob.x + sign(dx) * def.pull * dt)
				end
			end
		end
		if def.heat and hero.class == "salamander" and Kit.level(hero, "core") > 0 and math.abs(hero.x - p.x) <= def.near then
			local kit, max = hero.kit, KIT.salamander.core.max
			local before = kit.heat
			kit.heat, kit.heatT = math.min(max, kit.heat + def.heat * dt), 0 -- 곁에 있으면 식지 않고 오른다
			if math.floor(before / 5) ~= math.floor(kit.heat / 5) then
				table.insert(events, { type = "self", hero = hero.id })
			end
		end
		if result then
			table.insert(events, { type = "kit", hero = hero.id, result = result })
		end
	end
end

-- 떠도는 것의 한 걸음(리퍼의 망령 — 2026-11-01 사용자 "망령소환하면 망령이 캐릭터를 쫓아다니는게 아니라 자율적으로 돌아다니면서 공격해야지" · 공방 design/combat.js PLACED.rp_ghost):
--  주인에게서 leash보다 멀어졌으면 주인 등 뒤로 돌아온다 · 아니면 sight 안의 가장 가까운 적에게 날아간다(그 적 앞 range의 0.6 — 높이도 따라간다) ·
--  적이 없으면 주인 둘레 ±wander의 한 곳(roamEvery초마다 고른다)으로 떠돈다. 빠르기 = 초당 speed도트. 화면(kits/reaper.luau의 roamGhost)이 같은 셈으로 그린다
-- 소환 리퍼의 소환수가 맡을 적(2026-12-01 사용자 "얘네가 플레이어 주변을떠도는게 아니라 훨씬 넓은영역을 커버하는거야 메이플스토리에 레테라는 직업과 같아"):
--  「지목」(사출기)을 켜 두었으면 리퍼가 마지막으로 친 적을 모두가 먼저 · 아니면 맡은 적을 쓰러질 때까지 · 새로 고를 때는 sight 안의 가까운 적(높이의 차이는 반만 센다 — 발판의 층을 가리지 않는다) ·
--  같은 주인의 다른 소환수가 맡은 적은 뒤로 미룬다(한 적에 몰리지 않고 흩어진다)
--  찾는 거리 420 ~ 520점 · 돌아오는 거리 520 ~ 620점(넓은 사냥터 마스터면 둘 다 +30%) — 화면(384점) 밖까지 넷이 나눠 잡는다.
--   (12-14 S752에 리퍼 둘레 240점으로 줄였던 것을 2026-12-29 S905에 되돌림 — 사용자 "이제 랭킹권 확정됬으니까 리퍼 소환수범위너프했던것도 롤백해버려")
function Room:roamPick(p, hero, sight: number, fuse: any?)
	local def = p.def
	local mark = hero.kit and hero.kit.mark
	if mark and Kit.firing(hero) and alive(mark) and math.abs(aimOf(mark) - hero.x) <= def.leash * 1.3 then
		return mark
	end
	local tg = p.tg
	if tg and alive(tg) and math.abs(aimOf(tg) - p.x) <= sight * 1.2 then
		return tg
	end
	local taken = {}
	for _, q in self.placed do
		if q ~= p and q.owner == hero and q.tg and not fuse then -- (fused = one body: the others carry this one's target)
			taken[q.tg] = true
		end
	end
	local best, bestD = nil, sight * 2.5
	for _, mob in self.mobs do
		if alive(mob) then
			local d0 = math.abs(aimOf(mob) - p.x) + math.abs(mob.y - p.y) * 0.5
			if d0 <= sight then
				local d = d0 + (if taken[mob] then sight else 0) -- (sight 안의 빈 적이 있으면 늘 그쪽으로)
				if d < bestD then
					best, bestD = mob, d
				end
			end
		end
	end
	return best
end
function Room:roam(p, hero, dt: number, fuse: any?)
	local def = p.def
	local tx, ty
	if def.atk then -- 소환 리퍼의 소환수(위 roamPick) — 화면(kits/reaper.luau의 roamSummon)이 같은 셈으로 그린다
		if fuse then
			p.dashT = 0
		elseif (p.dashT or 0) > 0 then
			p.x += p.dashV * dt
			p.dashT -= dt
			return
		end
		local speed, reach = def.speed, def.range
		if fuse then
			speed, reach = fuse.speed, fuse.reach
		end
		local k = Kit.sumRoam(hero) -- (넓은 사냥터: 빠르기 · 찾는 거리 · 돌아오는 거리)
		if math.abs(p.x - hero.x) > def.leash * k or math.abs(p.y - hero.y) > def.leash then
			tx, ty, p.tg = hero.x - hero.dir * def.back, hero.y, nil
		else
			local m = self:roamPick(p, hero, def.sight * k, fuse)
			p.tg = m
			if m then
				tx, ty = aimOf(m) - (if aimOf(m) >= p.x then 1 else -1) * reach * 0.7, m.y
			else
				if not p.wx or self.time >= (p.wanderAt or 0) then
					p.wx, p.wanderAt = hero.x + self.rng:NextNumber(-def.wander, def.wander), self.time + def.roamEvery
				end
				tx, ty = p.wx, hero.y
			end
		end
		local dx, dy = tx - p.x, ty - p.y
		local d = math.sqrt(dx * dx + dy * dy)
		if d > 1 then
			local step = math.min(1, speed * k * dt / d)
			p.x += dx * step
			p.y += dy * step
		end
		return
	end
	if math.abs(p.x - hero.x) > def.leash or math.abs(p.y - hero.y) > def.leash then
		tx, ty = hero.x - hero.dir * def.back, hero.y
	else
		local m = self:nearestMob(p.x, p.y, def.sight, nil)
		if m then
			tx, ty = aimOf(m) - (if aimOf(m) >= p.x then 1 else -1) * def.range * 0.6, m.y
		else
			if not p.wx or self.time >= (p.wanderAt or 0) then
				p.wx, p.wanderAt = hero.x + self.rng:NextNumber(-def.wander, def.wander), self.time + def.roamEvery
			end
			tx, ty = p.wx, hero.y
		end
	end
	local dx, dy = tx - p.x, ty - p.y
	local d = math.sqrt(dx * dx + dy * dy)
	if d > 1 then
		local k = math.min(1, def.speed * dt / d)
		p.x += dx * k
		p.y += dy * k
	end
end

-- 소환수를 데리고 간다(리퍼 — 2026-12-01 사용자 "맵을 옮겨도 따라와야지"): 떠나는 방에서 그 사람의 소환수를 거둬 남은 시간과 함께 돌려준다(→ 새 방의 Room:bringRoam — 서버 world.luau)
function Room:takeRoam(hero)
	local out = {}
	if self.placed then
		for i = #self.placed, 1, -1 do
			local p = self.placed[i]
			if p.owner == hero and p.def.atk then
				if p.till - self.time > 0.5 then
					table.insert(out, { skill = p.skill, left = p.till - self.time, pow = p.pow, lv = p.lv })
				end
				table.remove(self.placed, i)
			end
		end
	end
	if hero.kit then
		hero.kit.mark = nil
	end
	return out
end
function Room:bringRoam(hero, list)
	hero.kit.sums = {}
	for _, c in list do
		local def = PLACED[c.skill]
		if def and def.atk then
			self.placed = self.placed or {}
			table.insert(self.placed, { skill = c.skill, def = def, owner = hero, x = hero.x - hero.dir * def.back, y = hero.y, till = self.time + c.left, next = self.time + def.every, pow = c.pow, lv = c.lv })
			hero.kit.sums[c.skill] = c.left
		end
	end
end

-- 조금 뒤에 넣을 타(붙는 불 — 도깨비불이 붙어서 초마다 태운다): after초 뒤에 fn(out)을 부른다. 방의 한 걸음(step)이 때가 된 것을 풀어 "kit" 일로 알린다
function Room:later(hero, after: number, fn)
	self.laters = self.laters or {}
	table.insert(self.laters, { at = self.time + after, hero = hero, fn = fn })
end

-- 표식(리븐 — 2026-12-15 S774 사용자 "표식을 달모양으로 다시 바꾸고 그냥 터트리는 무언가가 없어도 그냥 각개로 생기자마자 터지는방식으로하자" → "1개로 픽스하고 게임에 넣자그럼"):
--  표식은 겹치지 않는다 — 남을 때마다 그 표식이 POP_AT초 뒤 터진다(줄을 서지 않는다 — 같은 적에 여럿이어도 각자 · 월식 동안에도 하나).
--  (2026-12-16 S789 사용자 "다": 전에는 같은 적에 0.06초씩 차례로 세웠다 — 적 하나 · 리븐 하나에 초당 16.7개가 한도라 보스전에서 줄이 밀려
--   시험 104 기준(Lv.150 · 240초)에서 평균 28초 · 길게 55초 늦게 터졌고 18%는 끝까지 안 터졌다. 줄을 없애 리븐 보스 DPS +7 ~ 11% — 그대로 둔다)
--  터질 때의 피해 = 그 표식을 남긴 타의 피해(dmg — 보스 보정을 나눈 것) x core.pop x 표식의 스킬 레벨(Kit.scale — 70 ~ 100%) → Room:popMark.
--  그 졸개가 이번에 맞은 기록에 mark(초) · markN(이 기록에 남은 표식의 수)을 적는다 — client/lune/hitLink.luau가 머리 위에 초승달을 띄운다(kits/riven.luau drawMarks).
--  세기는 시험 104로 라이브의 리븐(ce005b2)과 같게 맞춘 것(13가지 -3.4 ~ +1.2% — LUNE_PLAN S774 · 그 뒤 S788 표식 90% · S789 줄 없앰으로 올라감).
--  그 전(2026-11-26 ~ S772): 깊은 표식으로 marks까지 겹치고 월식 동안 eclipse.add씩 · 순간이동 기술이 터뜨렸다(mob.marks · markN — 이제 아무도 적지 않는다 · 아래 marksOf는 0)
--  killed = 그 표식이 터져 그 적이 쓰러졌을 때 부를 것(종결의 쿨타임 — 맞힌 뒤 POP_AT초라 묶음이 그 자리에서 보지 못한다: Caster:follow · cloneAfter의 killed)
local POP_AT = 0.14
function Room:mark(hero, mob, out, dmg: number?, killed: ((any) -> ())?)
	local core = KIT.riven.core
	local base = (dmg or 0) * (core.pop or 0) * Kit.scale(hero, "core")
	if base > 0 then
		local src = self.gemKey or self.noteSkill -- 표식을 남긴 스킬(룬 — Room:gemMul · 2026-12-16 S792)
		self:later(hero, POP_AT, function(res)
			self:popMark(hero, mob, base, res, killed, src)
		end)
	end
	for i = #out.hits, 1, -1 do
		if out.hits[i].mob == mob.id then
			out.hits[i].mark = core.time
			out.hits[i].markN = (out.hits[i].markN or 0) + 1
			break
		end
	end
end

-- 그 사람의 독에 중독되었는가(스미는 독 — 2026-12-15 S774)
function Room:poisoned(hero, mob): boolean
	return mob.poison ~= nil and (mob.poison[hero.id] or 0) > self.time and alive(mob)
end

-- 표식 하나가 터진다: 중독된 적이면 깊은 표식(3차)만큼 세다 · 표식 공명(3차) = 둘레 reson도트의 중독된 다른 적도 그 세기의 resonShare
--  src = 그 표식을 남긴 스킬(룬은 그 스킬의 것을 곱한다 — Room:gemMul · 보스 기록의 몫은 「표식」 그대로)
function Room:popMark(hero, mob, base: number, res, killed: ((any) -> ())?, src: any?)
	if not hero.alive or not alive(mob) then
		return
	end
	local noteWas, gemWas = self.noteSkill, self.gemKey -- 보스 기록의 스킬 몫 = 표식
	self.noteSkill, self.gemKey = "rv_mark", src
	local mates = self.matesOf and self.matesOf(hero)
	local deep, ds = Passives.get(hero, "deep")
	local dmg = base * (if deep and self:poisoned(hero, mob) then 1 + deep.deep * ds else 1)
	self:proc(hero, mob, dmg, "pop", mob.x, mob.y - 20, mates, res)
	if killed and not alive(mob) then
		killed(mob) -- 표식이 마무리했다(종결의 쿨타임이 돌아온다 — S774)
	end
	local rf, rs = Passives.get(hero, "reson")
	if rf then
		for _, o in self.mobs do
			if o ~= mob and self:poisoned(hero, o) and math.abs(o.x - mob.x) <= rf.reson and math.abs(o.y - mob.y) <= 60 then
				self:proc(hero, o, dmg * rf.resonShare * rs, "reson", mob.x, mob.y - 20, mates, res)
			end
		end
	end
	self.noteSkill, self.gemKey = noteWas, gemWas
end

-- 그 사람이 그 졸개에 남긴 표식의 수(없으면 0)
function Room:marksOf(hero, mob): number
	if mob.marks and (mob.marks[hero.id] or 0) > self.time then
		return (mob.markN and mob.markN[hero.id]) or 1
	end
	return 0
end

-- 달 수정을 세운다(무니 — 2026-11-23 사용자 "직업 개념을 수정을 셀프로 설치해서 … 내가쓰는 스킬이 수정에서 똑같이 나가는거지"): 내가 누른 자리에 하나만 — 앞의 것은 사라지고 새로 선다(옮긴다).
--  life = 지속(초 — 설계 jobs.js mn_crystal의 dur). 생긴 것 · 사라진 것을 out.crystals · out.crystalGone에 적는다(서버 world.luau가 Crystal로 방에 알린다)
--  (그 전 2026-11-20까지의 「수정 공명」 — 대검이 맞으면 저절로 맺히던 수정 · apart · max — 은 없다)
function Room:addCrystal(hero, x: number, y: number, out, life: number?)
	for i = #self.crystals, 1, -1 do
		local c = self.crystals[i]
		if c.owner == hero.id then
			table.remove(self.crystals, i)
			out.crystalGone = out.crystalGone or {}
			table.insert(out.crystalGone, c.id)
		end
	end
	local c = { id = self.nextId, owner = hero.id, x = math.floor(x + 0.5), y = y, till = self.time + (life or 60) }
	self.nextId += 1
	table.insert(self.crystals, c)
	out.crystals = out.crystals or {}
	table.insert(out.crystals, Room.crystalView(c, self.time))
end

-- 그 사람의 달 수정을 걷는다(방을 떠났다). 걷힌 수정의 번호들(없으면 nil) — 서버가 Crystal로 방에 알린다
function Room:dropCrystals(hero)
	local gone = nil
	for i = #self.crystals, 1, -1 do
		local c = self.crystals[i]
		if c.owner == hero.id then
			table.remove(self.crystals, i)
			gone = gone or {}
			table.insert(gone, c.id)
		end
	end
	return gone
end

-- 그 스킬이 달 수정에서도 나가는가: 무니의 수정이 서 있고 · 무니가 가까이 있고(가로 reach · 세로 up) · 그 모드에서 나가는 스킬(공방 design/combat.js KIT1.mooni.crystal의 sword · grace — 「가호」의 얼굴은 <이름표>_g)일 때 그 수정.
--  1차의 사냥기 · 보스기(아래 Room:skillHit) · 버프의 닿는 거리(서버 world.luau)가 쓴다. 2~4차의 쓰는 스킬은 묶음이 같은 셈을 한다(kits/mooni.luau의 echo — sim/caster.luau Caster:runKit)
local ECHO = KIT.mooni and KIT.mooni.crystal
local ECHO_SWORD, ECHO_GRACE = {}, {}
for _, sid in if ECHO then ECHO.sword else {} do
	ECHO_SWORD[sid] = true
end
for _, sid in if ECHO then ECHO.grace else {} do
	ECHO_GRACE[sid] = true
end
function Room:echoSpot(hero, id: string)
	if not ECHO or hero.class ~= "mooni" or #self.crystals == 0 then
		return nil
	end
	local base, grace = id, false
	if string.sub(id, -2) == "_g" then
		base, grace = string.sub(id, 1, -3), true
	end
	if not (if grace then ECHO_GRACE else ECHO_SWORD)[base] then
		return nil
	end
	for _, c in self.crystals do
		if c.owner == hero.id then
			return if math.abs(c.x - hero.x) <= ECHO.reach and math.abs(c.y - hero.y) <= ECHO.up then c else nil
		end
	end
	return nil
end
Room.ECHO = ECHO

function Room.crystalView(c, now: number)
	return { id = c.id, owner = c.owner, x = c.x, y = c.y, life = math.max(0, c.till - now) }
end

-- 그 사람이 제 수정 곁에 있는가(무니의 지키는 마음)
function Room:nearCrystal(_h): boolean
	return false -- (2026-11-20: 땅의 수정이 없다 — 지키는 마음은 늘 같은 값)
end

-- 기술의 한 타. hero가 (x, y)에서 dir 쪽을 보고 쓴 기술의 hit(판정 하나)를 푼다. scale = 스킬 레벨에 따른 세기(없으면 1).
--  mates = 경험치를 함께 나눌 사람들(hero도 든다 — 같은 맵의 파티원. 없으면 혼자). 떨어진 것은 그 사람들도 바로 주울 수 있다.
--  돌려주는 것: { hits = { { mob, dmg, hp, dead, big, crit, proc, sx, sy, mark } … }, kills = { { mob, xp, ups, gains = { { hero, xp, ups, level } … }, credit = { 퀘스트 · 일일 의뢰를 세는 사람 … }, drop, loot } … },
--				 kit(장치의 모습이 바뀌었다) · heal(되찾은 체력) · crystals · crystalGone(생긴 · 사라진 수정) }
--  kind = 그 기술의 갈래: 사냥기("mob")는 일반 몬스터에게, 보스기("boss")는 보스에게 피해가 targetBonus% 더 뜬다 — 맞지 않는 상대에게는 그 보정이 없다(체력은 보정만큼 크다)
--   (사용자 2026-10-07: "보스기는 보스 공격시 추가데미지, 사냥기는 일반 몹 공격시 추가 데미지 … 지금 그냥 보스기로 사냥하는게 더빠른현상이 생깁니다")
--  skillId = 그 기술(1차의 사출기 · 장치가 따라붙는 기술이면 맞힌 뒤에 그것들이 나간다 — sim/kit.luau) · opts = { mul 피해의 배수, reach 더 닿는 거리 }(힘 모으기) · opts.enh = 살라맨더의 강화판(열기를 채우지 않는다) ·
--   opts.tall = 위로 몇 배 닿는가 · opts는 그 판에 하나(살라맨더의 열기는 한 판에 한 번 오른다)
function Room:skillHit(hero, hit, x: number, y: number, dir: number, scale: number?, mates, kind: string?, skillId: string?, opts)
	-- 보스 기록의 스킬 몫(2026-11-29 — sim/bossLog.luau): 이 기술의 타와 따라붙는 타(사출기 · 공명)를 그 기술의 것으로 센다(sim/weekly.luau Weekly.note가 읽는다 · 끝에서 되돌린다)
	local noteWas = self.noteSkill
	self.noteSkill = skillId or noteWas
	local box = hit.box
	local reach = if opts then opts.reach or 0 else 0
	local boost = if opts then opts.mul or 1 else 1
	local tall = if opts then opts.tall or 1 else 1 -- 위로 몇 배 닿는가(살라맨더의 1차 강화판 — 2026-11-04)
	-- 반올림하지 않은 전투력으로 셈한다(능력치 1점도 피해에 들어간다). 리퍼의 영혼은 공격력에 곱한다
	local power = Hero.powerRaw(hero) * Kit.attack(hero) * Buffs.dmg(hero) * Passives.atk(hero) -- 버프(달의 함성 · 만월 · 월식 …) · 패시브(숙련 · 달인 · 최종 피해)는 주는 피해에 곱한다
	local dojo = self.scene ~= nil and self.scene.dojo == true -- (연무장의 인형 = 보스처럼 — 2026-11-25 · caster.luau의 말)
	local info = { skill = skillId, charge = if opts then opts.level or 0 else 0, now = self.time, hpAs = if dojo then 0.51 else nil }
	local out = { hits = {}, kills = {} }
	local follows = skillId ~= nil and Kit.follows(skillId) and COMBAT.skills[skillId].who == hero.class
	local lines = if opts and (opts.level or 0) > 0 then 1 else Lines.first(skillId) -- 1차의 사냥기 · 보스기: 한 타를 몇 줄로(sim/lines.luau) — 모아 친 한 방은 한 줄(2026-10-28 액시온)
	local landed = {} -- 이 타(제 범위)에 맞은 것들 { mob, dmg, dead }
	local big = Buffs.big(hero) * Passives.reach(hero) -- 거신 · 낫 숙련 · 영혼 주머니: 기술이 닿는 거리(앞 · 위)가 그만큼 는다
	-- 상자 하나를 (cx, cy)에서 푼다. share = 피해의 몫(수정의 공명은 그 일부) · tag = 그 타에 붙는 표시(없으면 기술의 제 타)
	local function sweep(cx: number, cy: number, share: number, tag)
		local xa, xb = cx + dir * box[1] * big, cx + dir * (box[2] + reach) * big
		local x0, x1 = math.min(xa, xb), math.max(xa, xb)
		for _, mob in self:mobsInBox(x0, x1, cy - box[3] * big * tall, cy + box[4], cx) do
			local roll = 1 + self.rng:NextNumber(-RULES.spread, RULES.spread) / 100
			-- 가운데 타에 이미 맞은 적은 빼는 타(hit.except = 그 범위): 한 적이 같은 것을 두 번 맞지 않는다
			if hit.except then
				local e = hit.except
				local ea, eb = cx + dir * e[1] * big, cx + dir * (e[2] + reach) * big
				local hw, up, hh = bodyOf(mob)
				if mob.x + hw >= math.min(ea, eb) and mob.x - hw <= math.max(ea, eb) and mob.y - up >= cy - e[3] * big and mob.y - up - hh <= cy + e[4] then
					continue
				end
			end
			-- 쓰임의 보정: 사냥기는 일반 몬스터에게, 보스기는 보스에게 피해가 targetBonus% 더 뜬다(다른 갈래의 기술은 누구에게나 뜬다). 맞지 않는 상대에게는 보정이 없다
			local bossLike = mob.def.boss or dojo -- (길드 보스의 방의 수호목 — 2026-11-24 저녁 · 연무장의 인형 — 2026-11-25)
			local fit = if (kind == "mob" and bossLike) or (kind == "boss" and not bossLike) then 1 else 1 + RULES.targetBonus / 100
			local mul = hit.mul * (scale or 1) * boost * share * Passives.vs(hero, mob, info)
			-- 치명타: 모든 직업의 기술 타가 확률로(기본 + 패시브 + 리븐의 표식이 있는 적)
			-- 여러 줄로 쪼개지는 기술의 제 타는 줄마다 따로 굴린다(아래 strike의 crit)
			local critChance, critMul = Passives.crit(hero, self:poisoned(hero, mob), self.time)
			local perLine = not tag and lines > 1
			local crit = not perLine and critChance > 0 and self.rng:NextNumber(0, 100) < critChance
			if crit then
				mul *= critMul
			end
			local dmg = math.max(1, math.floor(power * mul * roll * RULES.dmgScale * fit + 0.5)) -- dmgScale = 피해 숫자의 배율(올린 만큼 숫자로 보이게 — 공방 combat.js)
			local extra = if tag then table.clone(tag) else {}
			if hit.mul * boost * share >= BIG_HIT or crit then
				extra.big = true
			end
			if crit then
				extra.crit = true
			end
			local dead, dealt = self:strike(hero, mob, dmg, cx, mates, out, extra, if tag then nil else lines, if perLine then { chance = critChance, mul = critMul } else nil) -- 타수 나누기: 기술의 제 타만(사출기 · 공명은 한 줄)
			if not tag then
				Passives.onHit(hero, mob, self.time) -- 이어 맞힌 수 · 이어 때린 수(살라맨더의 주먹 숙련 · 몰아붙이기)
				if not dead and (hit.pull or 0) > 0 then
					-- 끌어온다: 쓴 사람 쪽으로(제 발판 끝까지 — Room:pullMob)
					local toward = if mob.x > x then -1 else 1
					self:pullMob(mob, mob.x + toward * math.min(hit.pull, math.max(0, math.abs(mob.x - x) - 10)))
				end
				if not dead and (hit.stun or 0) > 0 and not mob.def.boss and not dojo and (mob.bind or 0) <= 0 then
					mob.stun = math.max(mob.stun or 0, hit.stun) -- 넘어뜨린다: 보통 적만(충격파 — 끝까지 모아 친 대지 강타 · 2026-10-28)
				end
				table.insert(landed, { mob = mob, dmg = dealt / (self:bossMul(hero, mob) * self:gemMul(hero)), dead = dead }) -- (보스 보정 · 룬을 나눈 피해 — 덧타가 두 번 곱하지 않게: Room:bossMul · Room:gemMul)
			end
		end
	end
	sweep(x, y, 1, nil)
	-- 달 수정(무니 — 2026-11-23): 1차의 사냥기 · 보스기도 수정의 자리에서 같은 범위로 한 번 더(그 세기 = Kit.echoShare · 따라붙는 것 · 줄 나누기 없이 한 줄 — 화면에는 kits/mooni.luau의 procs.reson)
	local spot = if skillId then self:echoSpot(hero, skillId) else nil
	local echoShare = if spot then Kit.echoShare(hero) else 0 -- (차수마다 — sim/kit.luau)
	if spot and echoShare > 0 then
		sweep(spot.x, spot.y, echoShare, { proc = "reson" })
	end
	-- 넘치는 힘(액시온 4차): 끝까지 모은 강타를 맞히면 잠깐 동안 다음 강타가 높은 단계에서 시작한다
	if opts and not opts.surged and (opts.level or 0) > 0 and opts.level >= Kit.chargeLevels(hero) and #landed > 0 and hero.pass then
		local surge = Passives.get(hero, "surge")
		if surge then
			hero.pass.surge = self.time + surge.surge
			out.kit = true -- 내 상태를 다시 보낸다(화면이 넘치는 힘의 남은 시간을 안다)
		end
	end
	if follows then
		self:kitAfter(hero, landed, x, y, sweep, power, mates, out, { mark = true, charge = if opts then opts.level or 0 else 0, id = skillId, enh = opts ~= nil and opts.enh == true, cast = opts }) -- (mark = true: 그 전처럼 opts 없이 부른 것과 같다 — 리븐의 표식 · id = 그 기술 — 리퍼의 영혼 수확 · enh = 살라맨더의 강화판 · cast = 그 판(열기는 한 판에 한 번))
		self:cloneAfter(hero, landed, { x = x, y = y, dir = dir, mark = true, mates = mates }) -- 그림자 분신(리븐의 버프)
	end
	self.noteSkill = noteWas
	return out
end

-- 그림자 분신(리븐 3차 버프 · 4차 쌍영이면 둘): 분신이 내 공격을 조금 뒤에 따라 친다 — 맞은 적마다 그 타 피해의 일부. 표식을 남기는 타였으면 (첫) 분신의 것도 남긴다.
--  2026-12-12 S733 사용자 "A로해야지 데미지표기도되어야하고": 그 전에는 1차의 베기(Room:skillHit)에만 있어 2~4차 스킬 · 각성기는 분신이 따라 치지 않았다 →
--   이제 2~4차 · 각성기(sim/caster.luau Caster:follow)도 이 한 곳을 부른다. 분신마다 제 피해 숫자가 하나씩(i = 0 첫째 · 1 둘째) · 보스 기록의 스킬 몫도 「그림자 분신」의 줄(그 전: 그 밖)
--  o = { x · y · dir = 친 자리 · 쪽, mark = 표식을 남기는 타인가, mates, killed = 분신이 쓰러뜨렸을 때 부를 것(종결의 다시 쓰기) }
function Room:cloneAfter(hero, landed, o)
	local share, after, twin = Buffs.echo(hero)
	if share <= 0 or #landed == 0 then
		return
	end
	local marks = o.mark and hero.class == "riven" and Kit.level(hero, "core") > 0
	local fromX, fromY = o.x - o.dir * 13, o.y - 12
	local src = o.src or self.gemKey or self.noteSkill -- 분신이 따라 친 스킬(룬은 그 스킬의 것 — Room:gemMul · 2026-12-16 S792)
	self:later(hero, after, function(res)
		if not hero.alive then
			return -- 쓰러진 사람의 늦은 타는 치지 않는다(Caster:strike와 같다)
		end
		local noteWas, gemWas = self.noteSkill, self.gemKey
		self.noteSkill, self.gemKey = "rv_clone", src
		for _, l in landed do
			if alive(l.mob) then
				self:proc(hero, l.mob, l.dmg * (share - twin), "clone", fromX, fromY, o.mates, res, { i = 0 })
				if marks and alive(l.mob) then
					self:mark(hero, l.mob, res, l.dmg * (share - twin), o.killed)
				end
				if twin > 0 and alive(l.mob) then
					self:proc(hero, l.mob, l.dmg * twin, "clone", fromX - o.dir * 11, fromY, o.mates, res, { i = 1 })
				end
				if o.killed and not alive(l.mob) then
					o.killed(l.mob)
				end
			end
		end
		self.noteSkill, self.gemKey = noteWas, gemWas
	end)
end

-- 1차의 사출기 · 장치 · 패시브가 따라 나간다(그 직업의 도끼질 · 베기 · 낫질 · 대검 · 주먹의 한 타 뒤에). landed = 그 타에 맞은 것들 · sweep = 같은 상자를 다른 자리에서 푸는 함수(수정의 공명)
--  opts = 2~4차의 스킬(sim/caster.luau)이 부를 때: sweep이 없다(수정에서 한 번 더 나가는 것은 그 스킬의 묶음이 제 손으로 한다) · mark = 표식을 남기는 타인가(묶음이 타마다 정한다)
function Room:kitAfter(hero, landed, x: number, y: number, sweep, power: number, mates, out, opts)
	local class, st, kit = hero.class, hero.kit, KIT[hero.class]
	local now = self.time
	-- 무니 · 수정 공명: 수정 곁에서 쓴 대검은 수정에서도 같은 범위로 한 번 더 나간다(제 타가 맞든 안 맞든)
	-- (무니의 수정 공명 — 수정 곁에서 쓴 대검 기술이 수정에서도 한 번 더 — 은 없앴다: 2026-11-20 사용자 "원래 무니가 수정심고 거기에 공격맞혀서 막 또나가고 이런 이상한 구조가 있었잖아 좀더 단순하게 딜러, 힐러여야해")
	if #landed == 0 then
		return
	end
	local first = landed[1].mob
	if class == "reaper" then
		-- (생기 흡수는 맞힐 때가 아니라 쓰러뜨릴 때 — Room:reaperKill · 2026-10-31 사용자 "피흡도 처치시 흡혈로 해서 보스전에서는 흡혈효율이 좋지않은데 사냥에서는 흡혈 잘되게")
		-- 사신 게이지(2026-10-31 게이지 직업): 낫 기술이 맞으면(한 번 쓸 때 한 번) · 영혼 수확은 크게
		hero.kit.mark = first -- 지목(2026-12-01 소환 리퍼 — 그 전 이 자리: 사신 게이지): 리퍼가 마지막으로 친 적 — 「지목」을 켜 두면 소환수 모두가 이 적을 먼저 노린다(Room:roamPick)
		-- 보스전의 작은 흡혈(2026-11-10 사용자 "리퍼 피흡 보스전에서도 피흡살짝되게 작은수치로 추가로줘" — 공방 combat.js KIT1.reaper.passive의 boss · bossGap): 보스에게 맞으면 한 번 쓸 때 한 번 · bossGap초에 한 번까지
		local P = KIT.reaper.passive
		if P.boss and hero.alive and hero.hp < hero.maxHp and Hero.canHeal(hero) and (hero.bossDrainAt == nil or self.time - hero.bossDrainAt >= (P.bossGap or 0.5)) then
			local onBoss = false
			for _, l in landed do
				if l.mob.def.boss and not l.mob.gimAdd then
					onBoss = true
				end
			end
			local sc = Kit.scale(hero, "passive")
			if onBoss and sc > 0 then
				hero.bossDrainAt = self.time
				local heal = math.min(hero.maxHp - hero.hp, math.max(1, math.floor(hero.maxHp * P.boss / 100 * sc + 0.5)))
				hero.hp += heal
				out.heal = (out.heal or 0) + heal
			end
		end
		-- 사신화: 맞을 때마다 그림자 낫이 따라 벤다 — 그 타 피해의 form.shade(화면은 kits/reaper.luau의 procs.shade)
		if Kit.formed(hero) then
			local share = kit.core.form.shade
			for _, l in landed do
				if not l.dead and alive(l.mob) then
					self:proc(hero, l.mob, l.dmg * share, "shade", l.mob.x, l.mob.y - 16, mates, out)
				end
			end
		end
	elseif class == "riven" then
		-- 스미는 독(1차 패시브 — 2026-12-15 S774): 리븐이 직접 맞힌 타마다 중독(poisonT초 · 다시 맞히면 새로). 맞은 기록에 psn(초)을 적어 화면에 알린다(client/lune/hitLink.luau)
		local pfx = Passives.get(hero, "poison")
		if pfx then
			for _, l in landed do
				if not l.dead and alive(l.mob) then
					l.mob.poison = l.mob.poison or {}
					l.mob.poison[hero.id] = now + pfx.poisonT
					for i = #out.hits, 1, -1 do
						if out.hits[i].mob == l.mob.id then
							out.hits[i].psn = pfx.poisonT
							break
						end
					end
				end
			end
		end
		-- 표식: 베기에 맞은 적에게 — 그 타의 피해로 곧 터진다(Room:mark). 연계(그림자 일격 — 순간이동한 뒤 그 시간 안: caster g.teleport)면 하나 더(2026-10-30)
		if Kit.level(hero, "core") > 0 and (not opts or opts.mark) then
			local link = hero.pass ~= nil and (hero.pass.link or -1) > self.time and Passives.get(hero, "linkMark") ~= nil
			for _, l in landed do
				if not l.dead then
					self:mark(hero, l.mob, out, l.dmg, opts and opts.killed)
					if link then
						self:mark(hero, l.mob, out, l.dmg, opts and opts.killed)
					end
				end
			end
		end
	elseif class == "mooni" then
		-- 수정이 맺힌다: 맞은 적의 발밑에
		-- 달의 위상(sim/kit.luau Kit.phaseHit — 2026-11-20): 대검 기술(사냥기 · 보스기)이 맞으면 달이 한 칸 · 월광 일격이었으면 비운다
		local pdef = if opts and opts.id then (COMBAT.cast[opts.id] or COMBAT.skills[opts.id]) else nil
		if Kit.phaseHit(hero, opts and opts.cast, opts ~= nil and opts.enh == true, pdef and pdef.type) then
			out.kit = true
		end
		-- 달무리(sim/kit.luau Kit.haloHit — 2026-11-21): 「가호」의 공격이 맞으면 한 칸(기술 하나에 한 번)
		if opts and opts.id and Kit.haloHit(hero, opts.cast, opts.id) then
			out.kit = true
		end
		-- 달빛 칼날(3차): 대검이 맞은 횟수가 every번째일 때마다 그 타 피해의 일부가 둘레로 번진다
		local edge, edgeS = Passives.get(hero, "edge")
		if edge and hero.pass then
			for _, l in landed do
				hero.pass.edge += 1
				if hero.pass.edge % edge.every == 0 then
					for _, o in self.mobs do
						if alive(o) and math.abs(aimOf(o) - aimOf(l.mob)) <= edge.range + BODY_W and math.abs(o.y - l.mob.y) <= 20 then
							self:proc(hero, o, l.dmg * edge.edge * edgeS, "edge", aimOf(l.mob), l.mob.y - 8, mates, out)
						end
					end
				end
			end
		end
	elseif class == "salamander" and Kit.level(hero, "core") > 0 then
		-- 열기가 오르고, 달아올라 있으면 맞은 적마다 불꽃이 한 번 더.
		--  강화판(2026-11-04 — 열기가 가득 찬 채 쓴 사냥기 · 보스기: 그 판을 시작할 때 열기를 모두 썼다 · sim/kit.luau Kit.empower · opts.enh)의 타는 열기를 채우지 않는다
		out.kit = true
		local hot = Kit.gainHeat(hero, opts and opts.cast, opts and opts.id, opts ~= nil and opts.enh == true) -- (cast = 그 판 — 한 판에 한 번 · id = 그 기술: 직전에 센 기술과 다를 때만 한 단 · enh = 용권의 타는 이음만 잇는다 — 2026-11-30 연환)
		if hot then
			local share = kit.core.share * Kit.scale(hero, "core")
			for _, l in landed do
				if alive(l.mob) then
					self:proc(hero, l.mob, l.dmg * share, "flame", l.mob.x, l.mob.y, mates, out)
				end
			end
		end
	end
	-- 무니 「가호」(힐러 모드 — 2026-11-19 리마스터 · 공방 design/combat.js KIT1.mooni.toggle의 heal · healRange): 사출기를 꺼 두었으면 조각 대신 달빛 방울 —
	--  대검이 맞았을 때 cd초에 한 번, healRange 안에서 가장 다친 아군(나도)의 체력을 최대 체력의 heal(스킬 레벨의 세기)만큼 되돌린다. 아무도 다치지 않았으면 때를 쓰지 않는다
	if class == "mooni" and Kit.grace(hero) then
		-- 달빛 방울(「가호」의 사출기 — 공방 combat.js KIT1.mooni.toggle의 heal · healCd · healRange): 빛이 맞으면 가장 다친 아군(쌍조각을 배웠으면 둘)에게 — 꿰뚫는 조각 = 치유량 + · 수정 검 = 간격 −
		local tg, ups = kit.toggle, UP.mooni
		local function upOf(def)
			return if def then Hero.skillScale(hero.skills[def.id] or 0, def.max) else 0
		end
		local base = tg.healCd or tg.cd
		local gap = base - (if upOf(ups.fast) > 0 then (base - ups.fast.cd) * upOf(ups.fast) else 0)
		if #landed > 0 and tg.heal and now - st.at >= gap then
			local hurt = {}
			for _, m in self:liveMates(hero, if self.alliesOf then self.alliesOf(hero) elseif self.matesOf then self.matesOf(hero) else nil) do
				if m.alive and m.hp < m.maxHp and math.abs(m.x - hero.x) <= tg.healRange and math.abs(m.y - hero.y) <= 120 and Hero.canHeal(m) then -- (회복 금지 — 2026-11-27)
					table.insert(hurt, m)
				end
			end
			table.sort(hurt, function(p, q)
				return p.hp / math.max(1, p.maxHp) < q.hp / math.max(1, q.maxHp)
			end)
			local n = if upOf(ups.two) > 0 then (ups.two.motes or 1) else 1
			local more = 1 + (ups.pierce.heal or 0) * upOf(ups.pierce)
			for i = 1, math.min(n, #hurt) do
				local m = hurt[i]
				st.at = now
				local amount = math.min(m.maxHp - m.hp, math.max(1, math.floor(m.maxHp * tg.heal * Kit.scale(hero, "toggle") * more + 0.5)))
				m.hp += amount
				table.insert(self.caster.events, { type = "healed", hero = m.id, amount = amount, by = hero.id, mote = true })
			end
		end
		return
	end
	if not Kit.firing(hero) then
		return
	end
	if class == "reaper" then
		return -- 소환 리퍼(2026-12-01): 사출기는 「지목」(소환수에게 내리는 명령)이다 — 맞힌 뒤에 따라 나가는 것(혼불)이 없다
	end
	local tg, s = kit.toggle, Kit.scale(hero, "toggle")
	local fit = RULES.dmgScale * (1 + RULES.targetBonus / 100) -- 사냥기도 보스기도 아닌 것은 누구에게나 보정이 붙은 숫자로 뜬다(skillHit과 같은 법)
	local ups = UP[class]
	-- 그 강화의 자료와 세기(배우지 않았으면 0)
	local function up(role: string)
		local def = ups[role]
		return def, if def then Hero.skillScale(hero.skills[def.id] or 0, def.max) else 0
	end
	local two, twoS = up("two")
	local fast, fastS = up("fast")
	-- 화면에 알리는 것: 배운 강화(1 = 하나 더 · 2 = 셋째 갈래 · 4 = 넷째 갈래) — 남의 화면도 그 모습으로 그린다
	local third = ups.splash or ups.hop or ups.burn or ups.pierce
	local thirdS = Hero.skillScale(hero.skills[third.id] or 0, third.max)
	local bits = (if twoS > 0 then 1 else 0) + (if thirdS > 0 then 2 else 0) + (if fastS > 0 then 4 else 0)
	local more = 1 + (fast.more or 0) * fastS
	if class == "axion" then
		-- 메아리 도끼(2026-10-28 리마스터 — 사용자 "많은 타수로 패시브를 터트려 딜을 넣는형식이 이상해" → 고르심 「다 모은 한 방에만」): 끝까지 모아 친 타(만월이면 늘)가 맞은 적마다 그 머리 위에서
		--  거대한 달빛 도끼 하나 — 그 타 피해의 share배(전에는 맞은 횟수가 every번째일 때마다 0.6배). 무거운 메아리(옛 겹 메아리) = 도끼의 피해 +two.share · 울리는 메아리 = 떨어진 자리 둘레로 번진다 · 만근(옛 달 그림자 도끼) = 더 크고 세다(more)
		local lv = if opts then opts.charge or 0 else 0
		if lv > 0 and lv >= Kit.chargeLevels(hero) then
			for _, l in landed do
				if alive(l.mob) then
					local base = l.dmg * tg.share * s * more * (1 + (if twoS > 0 then two.share * twoS else 0))
					self:proc(hero, l.mob, base, "echo", aimOf(l.mob), l.mob.y - 60, mates, out, { i = 0, up = bits })
					if thirdS > 0 then
						for _, o in self.mobs do
							if o ~= l.mob and alive(o) and math.abs(aimOf(o) - aimOf(l.mob)) <= third.range + BODY_W and math.abs(o.y - l.mob.y) <= 20 then
								self:proc(hero, o, base * third.share * thirdS, "splash", aimOf(l.mob), l.mob.y, mates, out)
							end
						end
					end
				end
			end
		end
	elseif class == "riven" then
		-- 그림자 표창: 확률로, 가까운 다른 적(없으면 그 적)에게 — 표식을 남긴다. 쌍표창 = 맞은 적에게도 하나 · 되돌아오는 표창 = 한 번 튕긴다 · 피의 표창 = 확률이 오르고 표식이 있는 적에게 더 세다
		local chance = tg.chance + (if fastS > 0 then (fast.chance - tg.chance) * fastS else 0)
		local function throw(target, dmg: number, i: number, fromX: number, fromY: number)
			local marked = self:poisoned(hero, target) -- 잔영 폭발: 중독된 적에게 +(2026-12-15 S774 — 그 전: 표식이 있는 적에게)
			local hit = dmg * (if marked then 1 + fast.marked * fastS else 1)
			-- killed = 잔영 · 그 표식이 마무리했을 때(종결의 쿨타임이 돌아온다 — 2026-12-19 S804q 점검: 디스코드 버그・제보 「리븐종결스킬」 12-10 "가끔 한방컷 내도 쿨이 돌아요" ·
			--  그 전에는 베기 · 분신의 표식만 넘기고 잔영의 것은 넘기지 않아, 종결 뒤 잔영이나 잔영의 표식이 쓰러뜨리면 쿨타임이 그대로 돌았다)
			local killed = opts and opts.killed
			self:proc(hero, target, hit, "star", fromX, fromY, mates, out, { i = i, up = bits })
			if killed and not alive(target) then
				killed(target)
			end
			if alive(target) and Kit.level(hero, "core") > 0 then
				self:mark(hero, target, out, hit, killed)
			end
			if thirdS > 0 then
				local nextOne = self:nearestMob(target.x, target.y, third.range, target)
				if nextOne then
					self:proc(hero, nextOne, hit * third.share * thirdS, "star", target.x, target.y - 10, mates, out, { i = i, hop = true, up = bits })
					if killed and not alive(nextOne) then
						killed(nextOne)
					end
					if alive(nextOne) and Kit.level(hero, "core") > 0 then
						self:mark(hero, nextOne, out, hit * third.share * thirdS, killed)
					end
				end
			end
		end
		for _, l in landed do
			if self.rng:NextNumber(0, 100) < chance then
				local base = l.dmg * tg.share * s
				local target = self:nearestMob(l.mob.x, l.mob.y, tg.range, l.mob) or (if alive(l.mob) then l.mob else nil)
				if target then
					throw(target, base, 0, hero.x, hero.y - 12)
				end
				if twoS > 0 and alive(l.mob) then
					throw(l.mob, base * two.share * twoS, 1, hero.x, hero.y - 6)
				end
			end
		end
	elseif class == "bow" then
		-- 가시 화살(궁수 — 2026-12-23 S845 · 사용자 "자동으로 적을 탐지해서 날아가는 유도미사일같은 느낌으로" · 공방 design/combat.js KIT1.bow.toggle · KITUP.bow):
		--  화살이 맞을 때마다 확률로, 내 둘레(range)에서 가장 가까운 적(없으면 맞은 적)에게 가시 하나 — 그 타 피해의 share.
		--  겹 화살(two) = 다른 적(없으면 같은 적)에게 하나 더 · 끈질긴 화살(hop) = 확률이 오른다 · 별빛 화살(fast) = 확률이 더 오르고 데미지 +(more — 위에서 곱했다) · 집중(극딜 버프)이 걸린 동안에는 반드시 나간다.
		local hop, hopS = up("hop")
		local chance = tg.chance + (if hopS > 0 then (hop.chance - tg.chance) * hopS else 0)
		if fastS > 0 then
			chance += (fast.chance - hop.chance) * fastS
		end
		if Buffs.has(hero, "bw_focus") then
			chance = 100
		end
		for _, l in landed do
			if self.rng:NextNumber(0, 100) < chance then
				local base = l.dmg * tg.share * s * more
				local target = self:nearestMob(hero.x, hero.y, tg.range, nil) or (if alive(l.mob) then l.mob else nil)
				if target then
					self:proc(hero, target, base, "thorn", hero.x - hero.dir * 9, hero.y - 24, mates, out, { i = 0, up = bits })
					if twoS > 0 then
						local other = self:nearestMob(hero.x, hero.y, tg.range, target) or (if alive(target) then target else nil)
						if other then
							self:proc(hero, other, base * two.share * twoS, "thorn", hero.x - hero.dir * 15, hero.y - 29, mates, out, { i = 1, up = bits })
						end
					end
				end
			end
		end
	elseif class == "salamander" then
		-- 불티: 맞을 때마다, 가까운 다른 적(없으면 그 적)에게. 겹불티 = 달아오름 동안 하나 더 · 옮겨붙는 불티 = 옆의 적으로 한 번 · 불새 = 더 세게
		local function throw(target, dmg: number, i: number, fromX: number, fromY: number)
			self:proc(hero, target, dmg, "ember", fromX, fromY, mates, out, { i = i, up = bits })
			if thirdS > 0 then
				local nextOne = self:nearestMob(target.x, target.y, third.range, target)
				if nextOne then
					self:proc(hero, nextOne, dmg * third.share * thirdS, "ember", target.x, target.y - 10, mates, out, { i = i, hop = true, up = bits })
				end
			end
		end
		for _, l in landed do
			local target = self:nearestMob(l.mob.x, l.mob.y, tg.range, l.mob) or (if alive(l.mob) then l.mob else nil)
			if target then
				local base = l.dmg * tg.share * s * more
				throw(target, base, 0, l.mob.x, l.mob.y - 10)
				if twoS > 0 and Kit.hot(hero) and alive(target) then
					throw(target, base * two.share * twoS, 1, l.mob.x, l.mob.y - 10)
				end
			end
		end
	elseif class == "mooni" then
		-- 수정 조각: cd초에 한 번, 내 수정마다 하나(수정이 없으면 대검에서 하나) — 가까운 적에게. 쌍조각 = 하나 더 · 꿰뚫는 조각 = 뒤의 적까지 · 수정 검 = 더 자주(초당 피해는 그대로) · 더 세게
		local cd = tg.cd - (if fastS > 0 then (tg.cd - fast.cd) * fastS else 0)
		if now - st.at >= cd then
			local sources = { { hero.x, hero.y - 14, hero.y } } -- 대검에서(2026-11-20: 땅의 수정이 없다 — 그 전에는 수정마다)
			for _, src in sources do
				local target = self:nearestMob(src[1], src[3], tg.range, nil)
				if target then
					st.at = now
					for i = 0, if twoS > 0 then 1 else 0 do
						if not alive(target) then
							break
						end
						local roll = 1 + self.rng:NextNumber(-RULES.spread, RULES.spread) / 100
						local dmg = power * tg.mul * (cd / tg.cd) * s * more * fit * roll * (if i == 0 then 1 else two.share * twoS)
						local dirTo = if aimOf(target) >= src[1] then 1 else -1
						local tx, ty = aimOf(target), target.y
						self:proc(hero, target, dmg, "shard", src[1], src[2], mates, out, { i = i, up = bits })
						if thirdS > 0 then
							-- 꿰뚫는다: 그 적 뒤(날아가는 쪽)의 적들
							local behind = {}
							for _, mob in self.mobs do
								if mob ~= target and alive(mob) and (aimOf(mob) - tx) * dirTo > 0 and math.abs(aimOf(mob) - tx) <= third.range and math.abs(mob.y - ty) <= 30 then
									table.insert(behind, mob)
								end
							end
							table.sort(behind, function(p, q)
								return math.abs(p.x - tx) < math.abs(q.x - tx)
							end)
							for k = 1, math.min(third.n, #behind) do
								self:proc(hero, behind[k], dmg * third.share * thirdS, "pierce", tx, ty - 10, mates, out)
							end
						end
					end
				end
			end
		end
	end
end

-- 떨어지는 것의 가로 자리: n째(0 = 졸개 자리)는 졸개 자리에서 좌우로 번갈아 9점씩(+9 · -9 · +18 · -18 …) · 졸개가 선 발판을 넘지 않게
--  (2026-11-03 사용자 "3차스킬로 당겨서 처치했을 때 지형 안쪽으로 아이템이 떨어져서 못주워" — 그 전에는 오른쪽으로만 9 · 18 · 27 …점: 발판 끝 너머의 벽 속 · 허공에 떨어져
--   줍지 못했다 — 진짜 사냥터 57곳 조사: 모으지 않은 졸개도 떨어지는 자리 2,715곳 가운데 566곳 · 그림자 흡혈로 모은 졸개는 13,995곳 가운데 3,289곳)
function Room:dropX(mob, n: number): number
	return self:onFloor(mob.x + (if n == 0 then 0 elseif n % 2 == 1 then (n + 1) / 2 * 9 else -n / 2 * 9), mob.x, mob.y)
end
-- x를 (fromX, y)에 선 것의 발판 안으로(발판이 없으면 — 나는 졸개 · 허공 — x 그대로). 떨어지는 것이 벽 속 · 허공에 놓이지 않게(server world.luau의 퀘스트 물건도)
function Room:onFloor(x: number, fromX: number, y: number): number
	local scene = self.scene
	if scene and scene.rows then
		local l, r = floorSpan(scene, fromX, y)
		if l and r then
			return math.clamp(x, l, r)
		end
	end
	return x
end

-- 잡은 졸개가 떨어뜨리는 달돈(열에 여섯). 장비와 달가루는 lootFor.
function Room:dropFor(hero, mob)
	if hero.huntCap then
		return nil -- 하루 사냥 시간이 다 됐다(2026-11-12 사용자 "6시간 이상 사냥하면 경험치, 달돈,달가루 이런거 사냥파밍 다 불가능하게 해줘 자원이 안뜨게")
	end
	local base
	if mob.fieldElite then
		base = N.killMoney(mob.lv) * mob.def.hp * FE.money -- 사냥터 정예: 반드시 떨어지고 money배(보통 한 마리가 주는 달돈의 기댓값에)
	else
		if self.rng:NextNumber(0, 100) >= N.data.COIN.chance then
			return nil
		end
		base = N.killMoney(mob.lv) * mob.def.hp / (N.data.COIN.chance / 100)
	end
	local amount = base * (1 + self.rng:NextNumber(-RULES.moneySpread, RULES.moneySpread) / 100)
	if hero.weak > 0 then
		amount *= 1 - N.data.BODY.death.cut / 100
	end
	amount *= 1 - (hero.curse or 0) -- 룬의 저주(2026-11-07)
	amount *= hero.wnMoney or 1 -- 「설날 사냥 버프」의 「달돈 +%」(2026-12-30 S916)
	if amount < 0.5 then
		return nil
	end
	local drop = { id = self.nextId, kind = "money", amount = math.max(1, math.floor(amount + 0.5)), x = self:dropX(mob, 0), y = mob.y, owner = hero.id, born = self.time }
	self.nextId += 1
	self.drops[drop.id] = drop
	return drop
end

-- 잡은 졸개가 떨어뜨리는 장비와 달가루(없으면 빈 표). 쓰러진 뒤의 벌칙 동안에는 덜 나온다.
function Room:lootFor(hero, mob)
	local out = {}
	if hero.huntCap then
		return out -- 하루 사냥 시간이 다 됐다: 장비 · 재료 · 달가루 모두 없다(2026-11-12)
	end
	local mul = if hero.weak > 0 then 1 - N.data.BODY.death.cut / 100 else 1
	mul *= 1 - (hero.curse or 0) -- 룬의 저주(2026-11-07 — 그 맵의 룬을 두면 떨어지는 것도 덜)
	if mob.fieldElite then
		mul *= FE.loot -- 사냥터 정예: 나올 확률이 loot배
	end
	-- 떨어지는 것은 모두 방의 드롭 난수로 굴린다(졸개의 움직임을 굴리는 난수와 따로 — 드롭의 확률을 고쳐도 싸움의 흐름이 달라지지 않는다)
	local lootRng = self.lootRng or self.rng
	local dropMul = mul * Cash.dropMul(hero) -- 드롭률 1.25배 패스(2026-10-22): 장비 · 재료 · 귀한 물건만 — 달가루(강화 재료)는 그대로(mul)
	local item = Items.rollDrop(lootRng, mob.lv, hero.class, dropMul)
	if item then
		table.insert(out, self:addDrop({ kind = "gear", item = item, amount = 1 }, self:dropX(mob, #out + 1), mob.y, hero.id))
	end
	local dust = Items.rollDust(lootRng, mob.lv, mul)
	if dust and hero.wnDust then
		dust = math.max(dust, math.floor(dust * hero.wnDust + 0.5)) -- 겨울 이벤트의 사냥 버프 「달가루 +%」(2026-11-24 — 떨어지는 양에)
	end
	if dust then
		table.insert(out, self:addDrop({ kind = "dust", amount = dust }, self:dropX(mob, #out + 1), mob.y, hero.id))
	end
	-- 재료(그 레벨대의 광석 · 가죽)와 낮은 확률의 귀한 것(물약 · 귀환 주문서): 가방에 들어가는 아이템이 제 그림 그대로 떨어진다(kind = "goods")
	local function goods(id: string)
		local g = Items.goods(id)
		if g then
			table.insert(out, self:addDrop({ kind = "goods", goods = id, amount = 1, name = g.name, icon = g.icon }, self:dropX(mob, #out + 1), mob.y, hero.id))
		end
	end
	for _, id in Items.rollMats(lootRng, mob.lv, dropMul) do
		goods(id)
	end
	for _, id in Items.rollRare(lootRng, mob.lv, dropMul) do
		goods(id)
	end
	-- 기간 이벤트의 물건(2026-10-29 — sim/event.luau · 할로윈의 호박 사탕): 켜져 있는 동안 사냥터의 보통 몬스터만(보스 · 날파리 · 던전 · 토벌 · 꿈은 아니다 — huntRoom).
	--  따로 굴린다(다른 떨어지는 것의 난수 차례를 바꾸지 않게 — 이벤트가 켜져도 장비 · 재료의 흐름은 그대로)
	if Room.huntRoom(self.scene) and not mob.boss and not mob.afk then
		for _, e in Event.active() do
			self.eventRng = self.eventRng or Random.new(((self.keySeed or 0) + os.time() + 31) % 2147483629)
			if self.eventRng:NextNumber(0, 100) < e.candy.chance then
				goods(e.candy.id)
			end
		end
		-- 보스 주화의 사냥의 핵(2026-11-05 — design/bosscoin.js · 용암 거인 둘레의 사냥터 셋이 「거인의 불씨핵」): 그 맵의 보통 몬스터가 pct% · 드롭률 패스 · 쿠폰 · 쓰러진 뒤의 벌칙을 받는다(재료와 같다 — dropMul).
		--  따로 굴린다(장비 · 재료의 난수 차례를 바꾸지 않게 — 이벤트 사탕과 같은 난수) · (room.luau의 지역 이름이 한도에 가까워 여기서 부른다)
		local subs = require(script.Parent.bosscoin).subsAt(string.match(self.key or "", "^([^#]+)"))
		if #subs > 0 then
			self.eventRng = self.eventRng or Random.new(((self.keySeed or 0) + os.time() + 31) % 2147483629)
			for _, sub in subs do
				if self.eventRng:NextNumber(0, 100) < sub.pct * dropMul then
					goods(sub.id)
				end
			end
		end
	end
	-- 룬(2026-12-16 S792 — sim/gem.luau · 공방 design/gem.js drop): 사냥터의 보통 몬스터(mob) · 스토리 보스(boss — 주간 보스는 상자가 따로 준다: Weekly.openBox).
	--  그 사람의 직업의 스킬로 · 드롭률 패스 · 쿠폰 · 쓰러진 벌칙 · 룬의 저주가 곱해진다(dropMul). 이벤트 사탕과 같은 난수(장비 · 재료의 난수 차례를 바꾸지 않게)
	if not mob.afk and not mob.gimAdd and not mob.add and not mob.wave then
		local kind = nil
		if mob.boss then
			if not self.weeklyMode and not self.scene.gboss and not self.scene.dojo then
				kind = "boss"
			end
		elseif Room.huntRoom(self.scene) then
			kind = "mob"
		end
		if kind then
			self.eventRng = self.eventRng or Random.new(((self.keySeed or 0) + os.time() + 31) % 2147483629)
			local gem = require(script.Parent.gem).rollDrop(self.eventRng, hero.class, kind, dropMul) -- (room.luau의 지역 이름이 한도에 가까워 여기서 부른다)
			if gem then
				table.insert(out, self:addDrop({ kind = "gear", item = gem, amount = 1 }, self:dropX(mob, #out + 1), mob.y, hero.id))
			end
		end
	end
	return out
end

-- 사냥터 정예를 센다(보통의 졸개 하나를 잡을 때마다). 정예가 나와 있는 동안은 세지 않는다. every에 이르면 맵의 아무 몬스터 자리(그 종류의 자리)에서 나오고,
--  다음 Room:step이 방 사람들에게 알린다(events "elite" — 화면이 알림을 띄우고 그 자리의 높이로 그린다)
function Room:eliteCount()
	local slot = self.eliteSlot
	if not slot.away or slot.state ~= "gone" then
		return
	end
	self.eliteKills += 1
	if self.eliteKills < FE.every then
		return
	end
	self.eliteKills = 0
	local spots = {}
	for _, m in self.mobs do
		if m.kind == slot.kind and not m.fieldElite and not m.boss and not m.add and not m.wave and not m.afk then
			table.insert(spots, m)
		end
	end
	-- 나오는 자리는 따로 굴린다(졸개의 움직임 · 드롭의 난수 차례를 바꾸지 않게). 씨앗 = 장면 이름 전부 + 그때의 시각(2026-10-18 검토: 이름의 길이만 써서 서버가 뜰 때마다 같은 차례였다)
	self.eliteRng = self.eliteRng or Random.new(((self.keySeed or 0) + os.time() + 7) % 2147483629)
	local at = spots[self.eliteRng:NextInteger(1, #spots)]
	slot.homeX, slot.y, slot.a, slot.b, slot.x, slot.goal, slot.dir = at.homeX, at.y0 or at.y, at.a0 or at.a, at.b0 or at.b, at.homeX, at.homeX, at.dir -- (그 졸개가 끌려가 있으면 처음 자리의 것)
	slot.a0, slot.b0, slot.y0, slot.span = nil, nil, nil, nil
	slot.away, slot.state, slot.t, slot.hp, slot.target, slot.cd, slot.aggro, slot.struck = false, RISE, 0, slot.maxHp, nil, 0, 0, false
	slot.marks = nil
	slot.bind, slot.bindImm, slot.stun, slot.rend, slot.cracks = 0, 0, 0, 0, 0
	self.eliteNews = slot
end

-- 물건 하나를 (x, y)에 떨어뜨린다. owner = 얼마 동안 혼자 주울 수 있는 사람
function Room:addDrop(drop, x: number, y: number, owner: any)
	drop.id, drop.x, drop.y, drop.owner, drop.born = self.nextId, x, y, owner, self.time
	self.nextId += 1
	self.drops[drop.id] = drop
	return drop
end

-- 방 사람들에게 알릴 때의 꼴(떨어진 것 하나)
--  fromX · fromY · delay = 그 자리에서 튀어나와 떨어진다(보상의 방의 상자 — 2026-10-28: 화면이 delay초 뒤 from에서 (x, y)로 포물선을 그린다)
function Room.dropView(d, now: number?)
	-- 주인(2026-11-19 — 화면이 「내가 주울 수 있는 것」만 고르게: client/lune/effects.luau Effects.mine · 아래 Room:pickup과 같은 셈): now = 방의 시계(들어온 사람에게 지금 있는 것을 알릴 때 — 주인의 남은 시간)
	local who = nil
	local set = d.party or d.friends
	if set then
		who = {}
		for id in set do
			table.insert(who, id)
		end
	end
	local view = Room.dropBase(d)
	view.owner, view.who, view.lock = d.owner, who, if d.party then "party" elseif d.only then "only" else nil
	if d.only and d.owner ~= nil then
		-- 그 사람만의 것(보상의 방의 룬 — sim/weekly.luau의 owner · only · 2026-12-21 S816): 파티의 방이어도 주인만 줍는다(아래 Room:pickup) → 화면에도 주인에게만 「주울 수 있다」
		--  (전에는 파티 모두에게 「주울 수 있다」고 보내 남의 룬으로 펫이 달려가고 Z 키가 걸렸다 — 아래 퀘스트의 물건과 같은 까닭)
		view.who, view.lock = nil, "only"
	end
	if d.kind == "quest" then
		-- 퀘스트의 물건은 주인만 줍는다(아래 Room:pickup — 파티원도 · 시간이 지나도). 2026-12-13 S743: 전에는 파티원 · 30초 뒤의 남에게 「주울 수 있다」고 보내, 그 사람의 펫이 달려가 헛되이 뛰고
		--  Z 키 · 폰의 「줍기」가 그것에 걸려 곁의 달돈 · 문 · 주민에 닿지 못했다
		view.who, view.lock = nil, "only"
	end
	view.ownLeft = math.max(0, RULES.dropOwn - (if now and d.born then now - d.born else 0))
	return view
end
function Room.dropBase(d)
	return { id = d.id, kind = d.kind, ride = d.ride, goods = d.goods, amount = d.amount, x = d.x, y = d.y, name = d.name, icon = d.icon, item = if d.item then { slot = d.item.slot, stage = d.item.stage, q = d.item.q, star = d.item.star, who = d.item.who, u = d.item.u, g = d.item.g, lv = d.item.lv } else nil, -- (g · lv = 룬의 스킬 · 레벨 — 2026-12-16 S792)
		fromX = d.fromX, fromY = d.fromY, delay = d.delay, popT = d.popT, share = d.share, nopet = d.nopet, rare = d.rare } -- (rare = 드문 것 — 화면이 금빛 기둥을 세운다 · sim/weekly.luau Weekly.isRare · 2026-12-04)
end

-- 줍는다. 주웠으면 그 물건을, 아니면 nil과 까닭을 돌려준다.
function Room:pickup(hero, dropId: number, reach: number?)
	local d = self.drops[dropId]
	if not d then
		return nil, "없음"
	end
	if not hero.alive then
		return nil, "쓰러짐"
	end
	local r = reach or RULES.pickup -- reach = 펫이 줍는 거리(영웅에게서 — design/ride.js의 pet.reach · 2026-10-20)
	if math.abs(d.x - hero.x) > r or math.abs(d.y - hero.y) > r + 12 then
		return nil, "멀다"
	end
	if not d.party and d.owner ~= hero.id and not (d.friends and d.friends[hero.id]) and self.time - d.born < RULES.dropOwn then -- (보상의 방의 것은 아래 party가 본다 — 주인이 따로 없다)
		return nil, "남의 것"
	end
	if d.only and d.owner ~= hero.id then
		return nil, "남의 것" -- 그 사람만 줍는다(주간 보스의 이름 붙은 장비 — 뽑힌 사람의 가방이 가득 찼을 때 · 2026-10-27)
	end
	if d.party and not d.party[hero.id] then
		return nil, "남의 것" -- 보상의 방의 보상: 받을 사람(격파한 파티)만 줍는다(2026-10-28)
	end
	if d.nopet and reach then
		return nil, "펫은 줍지 못한다" -- 보상의 방(파티로 격파): 직접 주워야 한다 — reach = 펫이 줍는 것(2026-10-28 사용자 "펫이먹지못하고, 다 직접 주워야해 혼자 솔로로 격파할경우에만 펫이먹을수잇어")
	end
	-- 퀘스트의 물건은 그 퀘스트를 하는 사람의 것이다(시간이 지나도 남이 줍지 못한다). 주우면 가방의 기타 탭에 들어간다 — 퀘스트의 숫자는 부른 쪽이 가방에 맞춘다(Hero.syncQuests)
	if d.kind == "quest" and d.owner ~= hero.id then
		return nil, "남의 것"
	end
	if d.share and d.kind == "goods" then
		-- 보상의 방의 소비 아이템 덩이(2026-10-28 — design/weekboss.js의 pay.goods): 달가루 · 달돈처럼 누가 주워도 받을 사람 가운데 이 방에 있는 모두에게.
		--  가방에 다 들어가지 않는 사람은 들어가는 만큼만 받는다 — d.short = { [캐릭터 번호] = 못 받은 수 }(서버가 그 사람에게 알린다) · d.paid = 받은 사람들
		d.paid, d.short = {}, {}
		local gone = self.box and self.box.gone or {} -- 방을 떠나며 제 몫을 이미 받은 사람(2026-12-03 — server World.boxLeave: 이 방의 사람 목록이 다음 고리까지 남아 있어도 두 번 받지 않게)
		for _, h in self.heroes or { [hero.id] = hero } do
			if d.party and d.party[h.id] and not gone[h.id] then
				local n = math.min(d.amount, Bag.room(h, d.goods))
				if n > 0 and Bag.give(h, d.goods, n) then
					table.insert(d.paid, h.id)
				else
					n = 0
				end
				if n < d.amount then
					d.short[h.id] = d.amount - n
				end
			end
		end
	elseif d.kind == "quest" or d.kind == "goods" then
		local ok, why = Bag.give(hero, d.goods, d.amount)
		if not ok then
			return nil, why
		end
	elseif d.kind == "gear" then
		local ok, why = Bag.add(hero, d.item)
		if not ok then
			return nil, why
		end
	elseif d.share and (d.kind == "dust" or d.kind == "money") then
		-- 보상의 방의 달가루 · 달돈 덩이(2026-10-28 사용자 "그냥 파티보상으로 전부 지급되는거야"): 누가 주워도 받을 사람 가운데 이 방에 있는 모두에게 그 몫이 들어간다(줍는 사람 포함 · 쓰러져 있어도).
		--  d.paid = 받은 사람들의 번호(서버가 그 사람들의 화면에 알린다)
		d.paid = {}
		local gone = self.box and self.box.gone or {} -- (떠나며 제 몫을 받은 사람 — 위와 같다)
		for _, h in self.heroes or { [hero.id] = hero } do
			if d.party and d.party[h.id] and not gone[h.id] then
				if d.kind == "dust" then
					h.dust += d.amount
				else
					h.money += d.amount
				end
				table.insert(d.paid, h.id)
			end
		end
	elseif d.kind == "dust" then
		hero.dust += d.amount
	elseif d.kind == "money" then
		hero.money += d.amount
	end
	self.drops[dropId] = nil
	return d
end

-- 지금 졸개들의 모습(화면에 그릴 것만)
function Room:snapshot()
	local list = {}
	for i, mob in self.mobs do
		-- 일곱째 · 여덟째 = 묶인 시간 · 넘어진 시간(초 — 없으면 0): 화면이 휘감는 기운 · 수정 감옥을 그린다
		-- 아홉째 = 스토리 보스가 지금 하는 패턴의 차례(없으면 0): 화면이 예고와 이펙트를 그린다
		-- 열째 = 겨눈 자리(도약이 내려앉을 데 · 불씨가 떨어질 데 — 없으면 0) · 열한째 = 연속기의 차례(0이면 연속기가 아니다) · 열두째 = 지금 패턴이 그 연속기의 quick배로 빠른가(1 — 연속기의 둘째부터)
		list[i] = { mob.id, math.floor(mob.x * 10 + 0.5) / 10, mob.dir, mob.state, math.floor(mob.t * 100 + 0.5) / 100, mob.hp, math.floor((mob.bind or 0) * 10 + 0.5) / 10, math.floor((mob.stun or 0) * 10 + 0.5) / 10, mob.pat or 0, math.floor((mob.aim or 0) + 0.5), mob.chainPat or 0, if (mob.quick or 1) ~= 1 then 1 else 0 }
		if mob.burn then -- 열넷째 = 화상의 남은 초(살라맨더 꺼지지 않는 불 — 2026-12-01 밤 S574 · 없으면 비운다)
			local left = 0
			for _, u in mob.burn do
				left = math.max(left, u - self.time)
			end
			if left > 0 then
				list[i][13] = list[i][13] or false
				list[i][14] = math.floor(left * 10 + 0.5) / 10
			end
		end
		local cur = if (mob.pat or 0) > 0 and mob.def.story then mob.def.story.patterns[mob.pat] else nil
		if cur and cur.spots and cur.spots.aim == "perch" and mob.aimY then -- 열다섯째 = 겨눈 발판의 높이(발판 위의 사람을 겨누는 자리 — 2026-12-02 · 그 앞의 칸은 false로 채운다)
			list[i][13] = list[i][13] or false
			list[i][14] = list[i][14] or false
			list[i][15] = math.floor(mob.aimY + 0.5)
		end
		if mob.def.boss and (mob.bindImm or 0) > 0 then -- 열여섯째 = 보스가 다시 묶이지 않는 남은 초(2026-12-10 S699 — 보스 체력 바 밑의 「바인드 면역 1:23」 · 그 앞의 칸은 false로 채운다)
			list[i][13] = list[i][13] or false
			list[i][14] = list[i][14] or false
			list[i][15] = list[i][15] or false
			list[i][16] = math.ceil(mob.bindImm)
		end
		if mob.afk or mob.y0 then
			list[i][13] = math.floor(mob.y * 10 + 0.5) / 10 -- 열셋째 = 높이(잠수 방지 날파리는 하늘을 난다 · 그림자 흡혈에 다른 높이로 끌려간 졸개 — 다른 몬스터는 제 발판의 높이 그대로라 보내지 않는다)
		end
	end
	return list
end

-- 2~4차의 스킬을 재 볼 때 쓰는 빈 방: 졸개 하나가 (x, y)에 서 있다(쓰러지지 않는다). 방과 그 졸개를 돌려준다(sim/caster.luau의 profile)
Caster.makeDry = function(x: number, y: number)
	local dry = setmetatable({ key = "dry", scene = nil, rng = Random.new(7), time = 0, mobs = {}, shots = {}, drops = {}, crystals = {}, nextId = 1 }, Room)
	local mob = { id = 1, kind = "trainee", def = COMBAT.mobs.trainee, lv = 1, homeX = x, y = y, a = x - 2000, b = x + 2000, x = x, dir = -1, state = "idle", t = 0, hp = 1e12, maxHp = 1e12, cd = 0, wait = 0, goal = x, aggro = 0, struck = false, respawn = 0 }
	dry.mobs[1] = mob
	return dry, mob
end

-- 방에 들어온 사람에게 한 번 주는 것(졸개의 종류 · 레벨 · 체력, 떨어져 있는 것). heroId = 그 사람 — 남의 퀘스트 물건은 보여 주지 않는다
function Room:describe(heroId: any?)
	local mobs, drops = {}, {}
	for i, mob in self.mobs do
		mobs[i] = { id = mob.id, kind = mob.kind, lv = mob.lv, y = mob.y, maxHp = mob.maxHp, name = mob.def.name, boss = mob.boss or nil, elite = mob.elite or nil }
	end
	for _, d in self.drops do
		if d.kind == "quest" and d.owner ~= heroId then
			continue
		end
		table.insert(drops, Room.dropView(d, self.time))
	end
	local crystals = {}
	for i, c in self.crystals do
		crystals[i] = Room.crystalView(c, self.time)
	end
	return { key = self.key, mobs = mobs, drops = drops, crystals = crystals, snap = self:snapshot(), rift = Rift.view(self), weekly = Weekly.roomView(self), box = Weekly.boxView(self) } -- weekly = 주간 보스의 방이면 그 상태(2026-10-24) · box = 보상의 방이면 상자(2026-10-28)
end

return Room
