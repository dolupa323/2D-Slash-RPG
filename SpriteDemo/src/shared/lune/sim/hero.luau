-- 캐릭터 한 명의 상태와 성장 셈 — 체력 · 경험치와 레벨업 · 능력치 · 스킬 레벨 · 물약 · 쓰러짐 · 저장 꼴. 화면 · 네트워크와 상관없는 셈만 한다(서버가 쓴다).
--  수치는 config/numbers.luau(숫자 뼈대), data/combat.generated.luau(싸움의 기본 수치), data/classes.generated.luau(직업과 스킬 목록)에서 온다.
local N = require(script.Parent.Parent.config.numbers)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local CLASSES = require(script.Parent.Parent.data["classes.generated"])
local Items = require(script.Parent.items)
local Bag = require(script.Parent.bag)
local Gem = require(script.Parent.gem) -- 룬(2026-12-16 S792 — 낀 룬 h.gems · 효과 h.gemFx · 전투력)
local Quests = require(script.Parent.quests)
local Daily = require(script.Parent.daily)
local Bond = require(script.Parent.bond)
local Rift = require(script.Parent.rift)
local Tutorial = require(script.Parent.tutorial)
local Cash = require(script.Parent.cash) -- 유료 상품(경험치 쿠폰의 배율 · 2026-10-20)
local Dye = require(script.Parent.dye) -- 무기 · 로브 색(염색 — 2026-10-22)
local Titles = require(script.Parent.titles) -- 칭호(2026-10-26)
local GuildMark = require(script.Parent.guildMark) -- 길드 마크(저장된 글을 거른다 — 2026-12-30 S908)
local Kit = require(script.Parent.kit) -- 1차의 온오프 사출기 · 핵심 장치 · 패시브
local Buffs = require(script.Parent.buffs) -- 2~4차의 버프
local Passives = require(script.Parent.passives) -- 2~4차의 패시브
local Quick = require(script.Parent.Parent.ui.quick)
local Awaken = require(script.Parent.awaken) -- 각성기(2026-11-14 — 퀘스트로 배운다 · 무적 · 보스에서 한 번)
local Seq = require(script.Parent.sequence) -- 시퀀스(2026-10-30 — 스킬 창의 「시퀀스」 단추로 여는 창 · 퀵슬롯의 seq_<번호> · bseq_<번호>)
local RIDEIDS = {} -- 펫 · 탈것의 이름표(퀵슬롯에 놓을 수 있다 — 2026-10-21)
do
	local RIDE = require(script.Parent.Parent.data["ride.generated"])
	for _, p in RIDE.pets do
		RIDEIDS[p.id] = true
	end
	for _, m in RIDE.mounts do
		RIDEIDS[m.id] = true
	end
end
local RULES = COMBAT.rules
-- 무니의 「가호」의 얼굴(<이름표>_g — sim/kit.luau의 머리말 · 2026-11-20): 스킬 표에서 얼굴의 이름표를 읽으면 그 스킬(base)의 레벨이 나온다(배웠는가 · 세기는 그 스킬의 것 — 포인트는 하나다).
--  표에는 그 스킬만 적혀 있다(저장 · 화면에 보내는 것도 그대로) — 읽을 때만 이어 준다
local FACE_BASE = COMBAT.faceBase or {}
local FACE_MT = {
	__index = function(t, k)
		local base = FACE_BASE[k]
		if base then
			return rawget(t, base)
		end
		return nil
	end,
}
local STATS = N.data.STATS
local STAT_IDS = { "str", "dex", "int", "luk", "hp" }
local SAVE_VERSION = 1

local Hero = {}
Hero.STAT_IDS = STAT_IDS

-- 직업의 스킬 정의(이름 · 갈래 · 마스터 레벨). 지금은 1차만 있다.
-- 직업의 모든 차수의 스킬(1~4차 + 공용): [직업][스킬] = { def, job }
local ALL = {}
for class, c in CLASSES.classes do
	local map = {}
	for _, t in c.tiers do
		for _, s in t.skills do
			map[s.id] = { def = s, job = t.job }
		end
	end
	if c.awaken then
		map[c.awaken.id] = { def = c.awaken, job = 5 } -- 각성기(2026-11-14 — 차수 탭 밖 · 스킬 포인트로 찍지 않는다)
	end
	ALL[class] = map
end

local function skillDef(class: string, id: string)
	local e = ALL[class] and ALL[class][id]
	return if e then e.def else nil
end
Hero.skillDef = skillDef

-- 그 스킬의 차수(없는 스킬이면 nil)
function Hero.skillJob(class: string, id: string): number?
	local e = ALL[class] and ALL[class][id]
	return if e then e.job else nil
end

-- 그 스킬이 게임에 들어와 있는가(효과가 있는가 — COMBAT.ready: 기술 · 1차의 사출기 · 장치 · 패시브 · 수치가 있는 버프 · 사출기 강화 · 설치 · 소환).
--  아직 없는 스킬에는 포인트가 찍히지 않고, 처음부터 주는 기술로도 주지 않는다 — 찍히는데 효과가 없는 일이 없게(사용자 2026-10-08: 1차의 사출기 · 장치가 그랬다)
local READY = COMBAT.ready
function Hero.ready(id: any): boolean
	return READY[id] == true
end

-- 그 레벨에 닿을 수 있는 차수(레벨만 본 것). 실제 차수는 캐릭터가 갖고 있다(h.job) — 전직 퀘스트를 돌려줘야 오른다(2026-10-10).
--  전직 퀘스트가 아직 없는 차수(지금은 3 · 4차 — 그 지역을 다듬을 때 만든다)는 레벨만 되면 저절로 오른다
function Hero.jobAt(level: number): number
	local job = 1
	for _, j in CLASSES.jobs do
		if j.lv <= level then
			job = math.max(job, j.job)
		end
	end
	return job
end

-- 처음부터 주는 기술(사냥기 · 보스기 · 이동기)을 레벨 1로 — 그 차수까지의 것 모두(게임에 들어와 있는 것만)
local function grants(class: string, job: number?)
	local out = {}
	job = job or 1
	for _, t in CLASSES.classes[class].tiers do
		if t.job <= job then
			for _, s in t.skills do
				if READY[s.id] and (table.find(CLASSES.skillRule.start, s.type) or s.start) then -- (s.start = that skill is given from the start whatever its type: the Reaper's first summon, 2026-12-01)
					out[s.id] = 1
				end
			end
		end
	end
	return setmetatable(out, FACE_MT)
end

-- 그 직업이 그 차수의 스킬을 모두 마스터하는 데 드는 스킬 포인트(처음부터 주는 레벨 1은 뺀다. 아직 게임에 없는 스킬의 것도 센다 — 그 스킬이 열리면 거기에 쓴다)
--  그 차수 동안 받는 포인트는 이것을 넘지 않는다: 스킬을 다 찍으면 남는 포인트가 없다.
--  사용자 2026-10-11: "스킬 전부 마스터했는데 왜 1차에 남는 스킬포인트가 12 가있는건지?" — 레벨업마다 3점씩 1차 동안 84점을 받는데 다 찍는 데는 72점이 들었다(2차 +2 · 3차 +22~27 · 4차 +4~14점씩 남았다)
local needOf: { [string]: number } = {}
local function spNeed(class: string, job: number): number
	local key = class .. ":" .. job
	local n = needOf[key]
	if n == nil then
		n = 0
		for _, t in CLASSES.classes[class].tiers do
			if t.job == job then
				for _, s in t.skills do
					n += s.max - (if READY[s.id] and (table.find(CLASSES.skillRule.start, s.type) or s.start) then 1 else 0)
				end
			end
		end
		needOf[key] = n
	end
	return n
end
Hero.spNeed = spNeed

-- 그 차수 동안 받은 스킬 포인트. 받은 SP는 그때의 차수 스킬에만 쓴다(설계 basics.js의 SPRULE) — 2차로 전직하면 그 뒤로 받는 SP는 2차 스킬에 쓰고, 1차에서 남긴 SP는 1차 스킬에 계속 쓴다.
--  class를 주면 그 직업이 그 차수에 드는 만큼까지만 센다(다 받았으면 그 차수의 남은 레벨에서는 더 받지 않는다). 안 주면 레벨업마다 받는 양을 그대로 더한다
local function spEarnedIn(level: number, job: number, class: string?): number
	local j = CLASSES.jobs[job]
	local n = 0
	if j then
		for L = math.max(2, j.lv), math.min(level, j["until"]) do
			n += N.spAt(L)
		end
	end
	return if class then math.min(n, spNeed(class, job)) else n
end
Hero.spEarnedIn = spEarnedIn

-- 그 레벨까지 받은 스킬 포인트(class를 주면 차수마다 그 직업이 드는 만큼까지)
local function spEarned(level: number, class: string?): number
	local n = 0
	if class then
		for _, j in CLASSES.jobs do
			n += spEarnedIn(level, j.job, class)
		end
	else
		for L = 2, level do
			n += N.spAt(L)
		end
	end
	return n
end
Hero.spEarned = spEarned

-- 그 레벨이 될 때 그 직업이 받는 스킬 포인트: 보통은 N.spAt(L) — 그 차수에 드는 만큼을 다 받았으면 0(마지막에는 모자란 만큼만)
function Hero.spGain(class: string, level: number): number
	return spEarned(level, class) - spEarned(level - 1, class)
end

-- 그 차수의 스킬에 쓴 포인트 · 남은 포인트
local function spSpentIn(class: string, mine: number, skills, job: number): number
	local base = grants(class, mine) -- mine = 그 캐릭터의 차수
	local n = 0
	for id, lv in skills do
		local e = ALL[class][id]
		if e and e.job == job then
			n += lv - (base[id] or 0)
		end
	end
	return n
end
function Hero.spLeft(h, job: number): number
	return spEarnedIn(h.level, job, h.class) - spSpentIn(h.class, h.job, h.skills, job)
end

-- ---------- 스펙(2026-10-15 — 공방 numbers.js 2-1: 메이플의 스탯 공격력 방식) ----------
--  사용자 2026-10-15: "어디는 전투력 어디는 공격력 강화하면 뭐가오르는건지 하나도 직관적이지가 않아요 … 데미지가 어떤 계산식으로 적용되는지 … 싹다 다시"
--  스탯 공격력 = (주스탯 x 4 + 부스탯) x 공격력 x (1 + 공격력%) / 100 x (1 + 데미지%) x (1 + 최종 데미지%)
--   · 주스탯 · 부스탯(그리고 화면의 힘 · 민첩 · 지능 · 운) = 처음 4 + 찍은 점수 + 장비의 올스탯 · 공격력 = 무기의 공격력(별까지) · 방어력 = 방어구의 합
--   · 공격력% = 패시브(Passives.atkPct) x 리퍼의 영혼(Kit.attack) · 데미지% = 버프(Buffs.dmg) · 최종 데미지 = 패시브(Passives.finalMul)
--  피해 = 스탯 공격력 x 스킬 % x (0.9 ~ 1.1) x (맞는 상대면 1.5) x (크리티컬이면 크리티컬 데미지) — 셈은 sim/room.luau · caster.luau(Hero.powerRaw x 영혼 x 버프 x 패시브)
function Hero.spec(h)
	local pair = STATS.classes[h.class]
	local gear = Items.sum(Bag.worn(h))
	local stats = {}
	for id, pts in h.stats do
		stats[id] = STATS.base + pts + (if id == "hp" then 0 else gear.stat + (gear.ex[id] or 0)) -- (추가 옵션의 힘 · 민첩 · 지능 · 운 — 2026-11-07 · 올스탯은 gear.stat에 들었다)
	end
	return { main = stats[pair[1]], sub = stats[pair[2]], atk = gear.atk, def = gear.def, stats = stats, gearStat = gear.stat }
end
-- 곱하기 전의 스탯 공격력 = (주스탯 x 4 + 부스탯) x 공격력 / 100
function Hero.attackBase(h): number
	local sp = Hero.spec(h)
	return N.statAtk(sp.main, sp.sub, sp.atk)
end
-- 크리티컬의 기댓값(1 + 확률 x (데미지 배수 - 1)) — 전투력에 넣는다
--  확률은 100%까지만 센다(2026-12-10 S708 — 실제 타는 100%를 넘어도 늘 치명타일 뿐이다: 그 전에는 넘는 몫만큼 전투력이 더 올랐다)
local function critExp(h): number
	local chance, mul = Passives.crit(h, false, nil, true) -- (버프의 크리티컬은 넣지 않는다 — 전투력은 버프를 뺀 힘: 2026-11-29 길드 스킬 「수호목의 눈」이 랭킹을 올리던 것)
	return 1 + math.clamp(chance, 0, 100) / 100 * (mul - 1)
end
-- 전투력 = 버프를 뺀 스탯 공격력 x 크리티컬의 기댓값 — 한 숫자로 견주는 힘(명예의 전당 · 「장착하면 전투력 +n」). 영혼 · 피의 계약처럼 싸우는 동안 변하는 것은 넣지 않는다
--  sp = 이미 셈한 Hero.spec(내 상태를 보낼 때 한 번만 셈한다)
function Hero.power(h, sp: any?): number
	local s = sp or Hero.spec(h)
	return math.floor(N.statAtk(s.main, s.sub, s.atk) * (1 + Passives.atkPct(h)) * (1 + Passives.sumOf(h, "final")) * (1 + (Items.exOf(h, "dmg") + Items.exOf(h, "boss")) / 100) * critExp(h) * Gem.powerK(h) + 0.5) -- (Gem.powerK = 룬: 스킬 점유율로 가중한 피해 +% — 2026-12-16 S792) -- (장비 추가 옵션의 데미지 % — 2026-11-07: 버프가 아니라 늘 붙는 것이라 넣는다 · 무기의 보스 데미지 % — 2026-12-16 S784: 메이플 전투력처럼 보스 데미지도 넣는다 · S787: 메이플처럼 데미지 %와 한 칸에 더한다 · 실제 피해 = Room:bossMul)
end
-- 피해의 셈이 쓰는 값(= 곱하기 전의 스탯 공격력). 그 위에 영혼(Kit.attack) · 버프(Buffs.dmg) · 패시브(Passives.atk)를 곱한다
--  관리자의 시험용 피해 배율(h.dmgBoost — 저장하지 않는다)은 여기에만 곱한다: 보이는 전투력과 순위(Hero.power)는 그대로다
function Hero.powerRaw(h): number
	return Hero.attackBase(h) * (h.dmgBoost or 1)
end
-- 아이템 상세의 「장착하면 전투력 +n」을 셈하는 재료(화면에 보낸다 — shared/lune/ui/itemInfo.luau): 주스탯 · 부스탯 · 공격력 · k(전투력 = statAtk x k)
--  2026-12-10 S708(사용자 "적용되지 않는 스펙도있고"): k를 이루는 낱낱도 보낸다 — pct 공격력% · fin 최종 데미지(배수 - 1) · dmg 데미지 % · cc 크리티컬 확률 % · cm 크리티컬 데미지 배수.
--   상세가 추가 옵션의 크리티컬 확률 · 크리티컬 데미지까지, 데미지 % · 최종 데미지 %는 이미 가진 것에 더해 셈한다(그 전: 크리티컬 줄은 +0 · 데미지 %는 곱해 많게 보였다)
function Hero.specView(h, spec: any?)
	local sp = spec or Hero.spec(h)
	local cc, cm = Passives.crit(h, false, nil, true)
	local pct, fin, dmg, boss = Passives.atkPct(h), Passives.sumOf(h, "final"), Items.exOf(h, "dmg"), Items.exOf(h, "boss") -- (boss = 무기의 보스 데미지 % — S784 · 데미지 %와 한 칸에 더한다 — S787)
	return { main = sp.main, sub = sp.sub, atk = sp.atk, k = (1 + pct) * (1 + fin) * (1 + (dmg + boss) / 100) * critExp(h) * Gem.powerK(h), gemK = Gem.powerK(h), pct = pct, fin = fin, dmg = dmg, boss = boss, cc = cc, cm = cm, hpK = Kit.maxHp(h) }
end

-- 끼고 있는 방어구가 줄여 주는 피해 %(그 레벨의 몬스터에게 맞을 때)
function Hero.cut(h, mobLv: number): number
	return Items.cut(Bag.worn(h), mobLv)
end

-- 체력 상한을 다시 셈한다(레벨 · 체력에 찍은 점수)
-- 최대 체력: 직업 · 레벨 · 찍은 체력에 패시브(액시온의 묵직한 몸)를 곱한다
local function maxHpOf(h): number
	return math.floor(N.hpOf(h.class, h.level, h.stats.hp) * Kit.maxHp(h) + 0.5)
end
Hero.maxHpOf = maxHpOf

function Hero.recalc(h)
	h.maxHp = maxHpOf(h)
	h.hp = math.min(h.hp, h.maxHp)
end

-- 새 캐릭터(Lv.1)
function Hero.new(id: any, class: string)
	assert(CLASSES.classes[class], "없는 직업 " .. tostring(class))
	local h = {
		id = id,
		class = class,
		level = 1,
		job = 1, -- 차수(1~4). 전직 퀘스트를 돌려주면 오른다(Hero.advance)
		xp = 0,
		ap = 0, -- 아직 찍지 않은 능력치 점수
		stats = { str = 0, dex = 0, int = 0, luk = 0, hp = 0 }, -- 찍은 점수(처음 값 4는 빼고)
		sp = 0, -- 아직 쓰지 않은 스킬 포인트
		skills = grants(class), -- [스킬 id] = 레벨
		auto = false, -- true면 레벨업 때 능력치 · 스킬을 저절로 찍는다. 기본은 직접 찍는다(사용자 결정) — 창의 「자동으로 찍기」 · 「추천대로 찍기」는 한 번씩 누르는 단추다
		keys = {}, -- 바꾼 키 { [하는 일] = 키 이름 } — 기본과 다른 것만(클라이언트가 보낸 것을 꼴만 보고 담아 둔다)
		slots = Quick.start(CLASSES.classes[class].skills), -- 퀵슬롯: 칸마다 스킬 · 소비 아이템의 이름표 · false(빈 칸) — shared/lune/ui/quick.luau
		-- 스마트폰의 단추 배치: 같은 열두 칸이지만 PC의 것과 따로 둔다 — PC에서는 손에 익은 키(E · D …)에, 폰에서는 큰 단추에 놓고 싶은 것이 서로 다르다(2026-10-08).
		--  한쪽에서 바꿔도 다른 쪽은 그대로다. 처음 차림은 같다(물약 · 사냥기 · 보스기 · 이동기)
		seqs = Seq.new(), -- 시퀀스 { skill = { { 스킬, … } × 10 }, buff = { … × 5 } }(2026-10-30 — sim/sequence.luau)
		tslots = Quick.touchStart(CLASSES.classes[class].skills), -- 스마트폰의 단추 배치: 단추가 없는 칸 1의 물약은 칸 5로(ui/quick.luau의 touchFix)
		tpages = Quick.blankPages(), -- 폰 단추의 2쪽부터(2026-11-25 — ui/quick.luau Q.PAGES · 1쪽 = tslots)
		money = 0,
		forged = false, -- 강화를 해 본 적이 있는가(첫 강화는 달가루 없이 반드시 붙는다 — sim/bag.luau의 Bag.enhance)
		resets = 0, -- 공짜로 스킬을 되돌릴 수 있는 횟수(전직할 때마다 한 번 — 쌓이지 않는다. Hero.freeReset)
		last = nil :: string?, -- 마지막으로 있던 장면(다시 들어오면 거기서 시작한다 — 2026-10-16 밤, 사용자: "게임을 시작하면 항상 초승달마을에서 시작합니다". world.luau의 resumeScene)
		home = nil :: string?, -- 마지막으로 들른 마을 · 작은 마을(쓰러졌을 때 돌아가는 곳 — 없으면 시작 마을. 어느 장면이 마을인가는 scenes.generated의 homes · 서버가 본다)
		hp = 0,
		maxHp = 0,
		alive = true,
		x = 0,
		y = 0,
		dir = 1,
		invuln = 0, -- 맞은 뒤 무적이 남은 시간(초)
		weak = 0, -- 쓰러진 뒤 벌칙이 남은 시간(초)
		expLeft = 0, -- 경험치 쿠폰(유료)이 남은 시간(초) — 게임 안에 있는 동안만 준다(Hero.tick)
		dropLeft = 0, -- 드롭률 쿠폰(유료 — 2026-10-27)이 남은 시간(초) — 경험치 쿠폰과 같다
		potionWait = 0,
		revive = 0, -- 쓰러진 뒤 일어나기까지 남은 시간(초)
	}
	Kit.init(h) -- 사출기 · 장치의 그때그때의 상태(h.kit)
	Buffs.init(h) -- 걸린 버프 · 다시 쓰기(h.buffs · h.cds — 저장하지 않는다)
	Passives.init(h) -- 패시브의 그때그때의 상태(h.pass — 저장하지 않는다)
	Bag.init(h) -- 처음 받는 차림(무기와 방어구 네 부위)을 입고 있다
	h.gems = Gem.unpack(nil) -- 낀 룬(2026-12-16 S792 — 모두 빈 칸)
	Bag.give(h, Items.potionFor(1).id, RULES.startPotions) -- 처음 받는 물약(가방의 소비 탭 첫 칸)
	h.quests = Quests.bind({}, h.class) -- 퀘스트의 상태(sim/quests.luau의 book)
	h.daily = {} -- 일일 의뢰의 상태(sim/daily.luau — 지역마다 그날의 의뢰들)
	h.rift = Rift.new() -- 수정 틈 토벌의 하루 보상 횟수(sim/rift.luau — 2026-10-16)
	h.bond = Bond.new() -- 2편의 만나면 열림 · 모험의 서 · 달조각 · 숨은 이야기(sim/bond.luau — 2026-10-16)
	h.tut = Tutorial.new(class) -- 튜토리얼 「달빛 꿈」(sim/tutorial.luau): 새 캐릭터는 꿈에서 시작한다(2026-10-14). 되살린 · 자란 캐릭터는 마친 것으로 고쳐 둔다
	h.cine = {} -- 본 퀘스트 연출(장면) { [id] = true } — 한 캐릭터에 한 번만 튼다(2026-10-15 — shared/lune/cine.luau)
	h.inCine = false -- 장면이 도는 중(맞지 않는다 — 저장하지 않는다. 서버가 90초 뒤에 저절로 푼다)
	h.played = 0 -- 이 캐릭터로 논 시간(초 · 저장한다 — 서버가 센다. 로블록스 분석의 LevelUp 값 · 2026-10-15)
	h.maxAt = nil -- 만렙에 오른 때(os.time — 저장한다). 레벨 순위에서 만렙끼리는 먼저 오른 사람이 위(2026-10-24 사용자: "만렙이면 찍은 순서대로 제일먼저찍은사람이 1위 여야하는데" — sim/rank.luau)
	h.capAt = nil -- Lv.200(TOP_LEVEL — 2026-12-18 S804 전에는 LEVEL_CAP: 상한이 오르면 뜻이 바뀌었다)에 오른 때(os.time — 저장한다 · 2026-11-11 사용자 "200만렙 달성 이벤트랑 칭호, 3명까지 칭호주고 150때랑 똑같아"): 레벨 순위에서 200끼리는 먼저 오른 사람이 위 · 먼저 오른 셋의 기록(server modules/titles.luau)
	h.look = {} -- 무기 · 로브 색(염색약 — sim/dye.luau · 2026-10-22): { point = 색?, robe = 색? } · 없으면 원래 색
	h.wskin = false -- 낀 캐시 무기(캐릭터마다 · 저장한다 — 2026-11-03 사용자 "무기스킨 캐릭마다 낄수있게": 전에는 계정에 하나라 모든 캐릭터에 같이 적용됐다 · 가진 것은 계정의 것 — sim/cash.luau)
	h.horn = false -- 낀 뿔 염색(캐릭터마다 · 저장한다 — 2026-12-30 S914 염색 뽑기 상자 · sim/cash.luau Cash.setHorn · heroHorn)
	h.titles = {} -- 가진 칭호 { [id] = true }(sim/titles.luau — 2026-10-26 · 저장한다)
	h.title = nil -- 이름표 아래에 단 칭호(없으면 nil)
	Quests.start(h.quests, h.level) -- (저절로 받는 퀘스트는 이제 없다 — 첫 퀘스트도 사제에게 말을 걸어 받는다)
	h.maxHp = maxHpOf(h)
	h.hp = h.maxHp
	return h
end

function Hero.xpNeed(h): number
	return N.xpNeed(h.level)
end

-- ---------- 능력치 ----------
-- 능력치에 n점을 찍는다. 찍었으면 true.
function Hero.addStat(h, stat: string, n: number): boolean
	if not table.find(STAT_IDS, stat) or n ~= math.floor(n) or n < 1 or n > h.ap then
		return false
	end
	h.stats[stat] += n
	h.ap -= n
	Hero.recalc(h)
	return true
end

-- 남은 점수를 모두 주 능력치에(「자동으로 찍기」)
function Hero.autoStat(h): number
	local n = h.ap
	if n > 0 then
		Hero.addStat(h, STATS.classes[h.class][1], n)
	end
	return n
end

-- ---------- 스킬 ----------
function Hero.skillLevel(h, id: string): number
	return h.skills[id] or 0
end

-- 스킬 표가 「가호」의 얼굴의 이름표를 그 스킬로 읽게 한다(표를 통째로 갈아 끼운 뒤에 — 위 FACE_MT)
function Hero.faceSkills(h)
	if h.skills and getmetatable(h.skills) ~= FACE_MT then
		setmetatable(h.skills, FACE_MT)
	end
	return h
end

-- 스킬 레벨에 따른 세기(레벨 1에서 floor, 마스터에서 1). 배우지 않았으면 0.
function Hero.skillScale(lv: number, max: number): number
	if lv <= 0 then
		return 0
	end
	local floor = CLASSES.skillRule.floor
	return floor + (1 - floor) * (if max > 1 then (lv - 1) / (max - 1) else 1)
end
function Hero.scale(h, id: string): number
	local def = skillDef(h.class, id)
	return if def then Hero.skillScale(Hero.skillLevel(h, id), def.max) else 0
end

-- 스킬 포인트 1점으로 스킬을 한 레벨 올린다. 올렸으면 true.
--  게임에 들어와 있는 스킬만 · 열린 차수의 스킬만 · 그 차수의 포인트로 · 먼저 배워야 하는 스킬(needs — 사출기 강화 → 사출기)을 1이라도 찍었을 때
--  (먼저 배워야 하는 스킬이 게임에 아직 없으면 그 조건은 보지 않는다 — 만월은 깊은 호흡이 들어오기 전에도 배운다)
function Hero.skillUp(h, id: string): boolean
	local e = ALL[h.class][id]
	if not e or not READY[id] then
		return false
	end
	local def = e.def
	if e.job > h.job or Hero.spLeft(h, e.job) < 1 or Hero.skillLevel(h, id) >= def.max then
		return false
	end
	if def.needs and READY[def.needs] and Hero.skillLevel(h, def.needs) < 1 then
		return false
	end
	h.skills[id] = Hero.skillLevel(h, id) + 1
	h.sp -= 1
	-- 무니의 「달빛 전환」을 처음 배운 순간에는 켜 둔다 = 「검」(딜러)으로 시작한다(2026-12-01 밤 점검 — 제가 정한 것):
	--  그 전: 배우면 꺼진 채라 그 순간 「가호」(힐러)가 되었다 — 「추천대로 찍기」만 한 새 무니는 Lv.22쯤에 대검 사냥기가 60% 세기의 빛의 공격으로, 보스기가 치유로 바뀌어 사냥이 느려졌다.
	--  한 번 눌러 끄면 그대로 「가호」(저장된다) — 전환 자체는 그대로다
	if h.class == "mooni" and h.skills[id] == 1 and Kit.isToggle(h, id) then
		h.kit.on = true
	end
	if Kit.skill(id) then
		Hero.recalc(h) -- 패시브가 최대 체력을 바꾼다(묵직한 몸)
	end
	if h.skills[id] == 1 then
		Hero.slotBack(h, id)
	end
	return true
end

-- 초기화 · 「−」로 0이 되어 칸에서 빠진 스킬을 다시 배우면 있던 칸으로 돌려놓는다(2026-12-27 S868): 전에는 무료 초기화 → 「추천대로 찍기」만 해도
--  PC의 칸과 폰의 두 쪽이 모두 비어, 스킬 열 몇 개를 손으로 다시 놓아야 했다. 그 칸에 그사이 다른 것을 놓았으면 그대로 둔다.
--  기억은 접속해 있는 동안만(h.slotMem — 저장하지 않는다): { [칸 목록의 차례(Hero.slotLists)] = { [스킬] = 칸 } }
function Hero.slotForget(h, gone: (string) -> boolean)
	h.slotMem = h.slotMem or {}
	for k, slots in Hero.slotLists(h) do
		local mem = h.slotMem[k] or {}
		h.slotMem[k] = mem
		for i, id in slots do
			if typeof(id) == "string" and gone(id) then
				mem[id] = i
				slots[i] = false
			end
		end
	end
end
function Hero.slotBack(h, id: string)
	for k, slots in if h.slotMem then Hero.slotLists(h) else {} do
		local mem = h.slotMem[k]
		local i = mem and mem[id]
		if i then
			mem[id] = nil
			if not slots[i] and not Quick.find(slots, id) then
				slots[i] = id
			end
		end
	end
end

-- 스킬 레벨을 하나 내린다(2026-10-31 사용자 "스킬포인트 초기화 했을때 + 옆에 - 버튼도 만들어서 좀 편의있게 스킬 찍을수있게 해줘") — 포인트는 그 차수로 돌아온다.
--  처음부터 주는 레벨(grants) 아래로는 못 내린다 · 다른 배운 스킬이 먼저 배워야 하는 스킬(needs)이면 1 아래로 못 내린다 · 0이 되면 퀵슬롯에서 뺀다(초기화와 같다)
--  canSkillDown은 화면도 쓴다(내 상태의 class · job · skills로 — 「−」 단추를 켜고 끈다)
function Hero.canSkillDown(class: string, job: number, skills, id: string): boolean
	local all = ALL[class]
	local e = all and all[id]
	local lv = (skills and skills[id]) or 0
	if not e or lv < 1 or lv <= (grants(class, job)[id] or 0) then
		return false
	end
	if lv == 1 then
		for other, oe in all do
			if oe.def.needs == id and ((skills and skills[other]) or 0) > 0 then
				return false
			end
		end
	end
	return true
end
function Hero.skillDown(h, id: string): boolean
	if not Hero.canSkillDown(h.class, h.job, h.skills, id) then
		return false
	end
	local lv = Hero.skillLevel(h, id) - 1
	h.skills[id] = if lv > 0 then lv else nil
	h.sp += 1
	-- (2026-11-19 검토: 내린 스킬의 버프는 바로 끝난다 — 버프의 세기는 걸 때의 레벨로 적혀 있어, 걸고 → 내리고 → 그 포인트를 공격 스킬에 찍으면 둘 다 누렸다.
	--  소환물은 방이 본다: sim/room.luau stepPlaced가 놓을 때의 레벨보다 낮아졌으면 거둔다)
	if h.buffs and h.buffs[id] then
		h.buffs[id] = nil
	end
	if h.kit and h.kit.on and Kit.level(h, "toggle") < 1 then
		h.kit.on = false -- 사출기를 0으로 내렸다: 켜진 채 남지 않는다(화면은 켜짐으로 그리는데 서버는 꺼짐으로 셈했다)
	end
	if lv < 1 then
		Hero.slotForget(h, function(sid: string): boolean
			return sid == id
		end)
	end
	Hero.recalc(h) -- 패시브가 최대 체력 · 공격력을 바꾼다
	return true
end

-- 남은 스킬 포인트를 추천 순서로 모두 쓴다(「추천대로 찍기」): 사냥기 → 보스기 → 핵심 장치 → 버프 → 나머지
--  차수마다 그 차수의 포인트를 쓴다. 먼저 배워야 하는 스킬 때문에 건너뛴 것은 한 바퀴 더 돌아 찍는다
local PRIORITY = { mob = 1, boss = 2, core = 3, buff = 4 }
function Hero.autoSkill(h): number
	local spent = 0
	for _, t in CLASSES.classes[h.class].tiers do
		if t.job > h.job then
			continue
		end
		local list = table.clone(t.skills)
		local index = {}
		for i, s in list do
			index[s.id] = i
		end
		table.sort(list, function(a, b)
			local pa, pb = PRIORITY[a.type] or 9, PRIORITY[b.type] or 9
			if pa ~= pb then
				return pa < pb
			end
			return index[a.id] < index[b.id]
		end)
		-- first(공방 jobs.js) = 그 레벨까지는 그 차수에서 가장 먼저: 리븐의 쌍영 1(2026-12-12 S733 — 분신이 2~4차 스킬도 따라 치게 되어, 레벨 1의 둘째 분신(35%)이 4차 첫 포인트의 값이 가장 크다)
		for _, s in list do
			while s.first and Hero.skillLevel(h, s.id) < s.first and Hero.skillUp(h, s.id) do
				spent += 1
			end
		end
		for _ = 1, 2 do
			for _, s in list do
				while Hero.skillUp(h, s.id) do
					spent += 1
				end
			end
		end
	end
	return spent
end

-- 새 차수가 열렸으면 그 차수의 처음부터 주는 기술(사냥기 · 보스기)을 레벨 1로 준다
function Hero.grantJob(h)
	for id in grants(h.class, h.job) do
		if (h.skills[id] or 0) < 1 then
			h.skills[id] = 1
		end
	end
end

-- 전직 퀘스트가 없는 차수는 레벨만 되면 오른다(앞 차수를 건너뛰지는 않는다). 올랐으면 true
local function autoJobs(h): boolean
	local rose = false
	while true do
		local nextJob = CLASSES.jobs[h.job + 1]
		if not nextJob or h.level < nextJob.lv or Quests.jobQuest(nextJob.job, h.quests) then
			break
		end
		h.job = nextJob.job
		rose = true
	end
	return rose
end

-- 새 차수의 사냥기 · 보스기를 앞 차수의 것이 놓여 있던 칸에 넣는다(설계 basics.js의 JOBFLOW: "사냥기와 보스기가 윗차수의 것으로 바뀌어 스킬 칸에 들어온다")
local function slotJob(h, job: number)
	for _, t in CLASSES.classes[h.class].tiers do
		if t.job == job then
			for _, s in t.skills do
				if s.replaces and (h.skills[s.id] or 0) > 0 then
					for _, slots in Hero.slotLists(h) do
						local i = Quick.find(slots, s.replaces)
						if i and not Quick.find(slots, s.id) then
							slots[i] = s.id
						end
					end
				end
			end
		end
	end
end

-- 그 레벨이 닿을 수 있는 차수까지 전직한 것으로 친다 — 전직 퀘스트도 끝낸 것으로 적는다(확인용 캐릭터 LuneGuest = "직업:레벨" · 자동 검사가 쓴다. 진짜 캐릭터는 퀘스트로만 오른다)
function Hero.advanceAll(h)
	while h.job < Hero.jobAt(h.level) and Hero.advance(h, h.job + 1) do
	end
	Quests.jobsDone(h.quests, h.job)
end

-- 전직한다: 바로 다음 차수로, 그 차수의 레벨이 됐을 때만. 했으면 true
function Hero.advance(h, job: any): boolean
	local j = if typeof(job) == "number" then CLASSES.jobs[job] else nil
	if not j or job ~= h.job + 1 or h.level < j.lv then
		return false
	end
	local from = h.job
	h.job = job
	h.resets = 1 -- 전직하면 스킬 포인트 초기화 한 번이 공짜(설계 basics.js의 SPRULE: "전직할 때마다 한 번은 공짜로 되돌릴 수 있다" — 안 쓰고 다음 전직을 해도 한 번이다)
	autoJobs(h)
	Hero.grantJob(h)
	for at = from + 1, h.job do
		slotJob(h, at)
	end
	if h.auto then
		Hero.autoSkill(h)
	end
	return true
end

-- ---------- 관리자(어드민)의 시험용 — 서버의 관리자 명령(server/lune/modules/world.luau의 onAdmin)만 부른다 ----------
-- 레벨을 그 값으로 맞춘다(올리기도 내리기도): 능력치 · 스킬을 처음으로 되돌리고 그 레벨까지의 점수를 새로 준다(찍지 않은 채로). 가방 · 장비 · 달돈 · 퀘스트 · 키는 그대로.
--  차수: job을 주면 그 차수로(그 레벨이 닿을 수 있는 데까지), 안 주면 지금의 차수를 지킨다(레벨이 모자라면 낮아진다)
function Hero.setLevel(h, level: number, job: number?)
	level = math.clamp(math.floor(level), 1, N.LEVEL_CAP)
	local want = math.clamp(math.floor(job or h.job), 1, Hero.jobAt(level))
	h.level, h.xp = level, 0
	h.stats = { str = 0, dex = 0, int = 0, luk = 0, hp = 0 }
	h.ap = N.apAt(level)
	h.job = 1
	h.skills = grants(h.class)
	Awaken.grant(h) -- (각성기는 퀘스트로 배운 것 — 남는다)
	h.sp = spEarned(level, h.class)
	while h.job < want and Hero.advance(h, h.job + 1) do
	end
	Quests.jobsDone(h.quests, h.job)
	-- 지금의 차수보다 위의 전직 퀘스트는 받기 전으로 되돌린다(차수를 내렸을 때 — 그 레벨이 되면 다시 「달이 부른다」로 받는다)
	for j = h.job + 1, #CLASSES.jobs do
		local def = Quests.jobQuest(j, h.quests)
		if def then
			h.quests[def.id] = nil
		end
	end
	Quests.start(h.quests, h.level)
	-- 칸에 놓인 것 가운데 이제 배우지 않은 스킬은 뺀다
	for _, slots in Hero.slotLists(h) do
		for i, id in slots do
			if typeof(id) == "string" and not Quick.item(id) and not Quick.act(id) and not Quick.ride(id) and (h.skills[id] or 0) < 1 then -- (점프 · 상호작용 · 펫 · 탈것은 스킬이 아니다 — 2026-10-21)
				slots[i] = false
			end
		end
	end
	h.maxHp = maxHpOf(h)
	h.hp = h.maxHp
end

-- 열린 차수의 스킬(게임에 들어와 있는 것)을 모두 마스터한다 · 스킬을 처음(차수가 주는 레벨 1)으로 되돌린다 · 찍은 능력치를 모두 되돌려 받는다
function Hero.maxSkills(h)
	for _, tier in CLASSES.classes[h.class].tiers do
		if tier.job <= h.job then
			for _, sk in tier.skills do
				if Hero.ready(sk.id) then
					h.skills[sk.id] = sk.max
				end
			end
		end
	end
	h.maxHp = maxHpOf(h)
end
-- 스킬 초기화(공짜 · 몇 번이든 — 2026-10-21 사용자: "스텟, 스킬 초기화 완전무료로 풀겠습니다"): 찍은 스킬을 모두 되돌려(처음부터 주는 레벨 1만 남는다) 포인트를 다시 쓴다.
--  찍은 것이 없으면(처음부터 주는 것뿐) false. 전에는 전직할 때마다 한 번(h.resets) — 그 수는 저장의 꼴을 지키려고 남겨 두었고 쓰지 않는다
function Hero.freeReset(h): boolean
	local base = grants(h.class, h.job)
	local spent = false
	for id, lv in h.skills do
		if lv ~= (base[id] or 0) and not Awaken.is(id) then -- (각성기는 찍은 것이 아니다)
			spent = true
		end
	end
	if not spent then
		return false
	end
	Hero.resetSkills(h)
	return true
end

-- 찍은 능력치가 있는가(능력치 초기화 — 공짜 · 몇 번이든, 2026-10-21)
function Hero.statsSpent(h): boolean
	for _, n in h.stats do
		if n > 0 then
			return true
		end
	end
	return false
end

function Hero.resetSkills(h)
	h.skills = grants(h.class, h.job)
	Awaken.grant(h) -- (각성기는 퀘스트로 배운 것 — 초기화해도 남는다)
	-- (2026-11-19 검토: 초기화하면 걸려 있던 스킬 버프는 끝나고 · 사출기는 꺼진다 — skillDown과 같은 까닭)
	if h.buffs then
		local all = ALL[h.class]
		for id in h.buffs do
			if all and all[id] then
				h.buffs[id] = nil
			end
		end
	end
	if h.kit and h.kit.on and Kit.level(h, "toggle") < 1 then
		h.kit.on = false
	end
	h.sp = spEarned(h.level, h.class) -- 찍은 것이 없다: 받은 포인트가 그대로 남는다
	Hero.slotForget(h, function(id: string): boolean
		return not Quick.item(id) and not Quick.act(id) and not Quick.ride(id) and not Seq.of(id) and (h.skills[id] or 0) < 1 -- (점프 · 상호작용 · 펫 · 탈것은 스킬이 아니다 — 2026-10-21 · 시퀀스도 — 2026-12-27 S868: 초기화하면 시퀀스 칸까지 비었다)
	end)
	h.maxHp = maxHpOf(h)
	h.hp = math.min(h.hp, h.maxHp)
end
function Hero.resetStats(h)
	for stat, n in h.stats do
		h.ap += n
		h.stats[stat] = 0
	end
	Hero.recalc(h)
end

-- ---------- 경험치 ----------
-- 경험치를 얻는다. 오른 레벨 수를 돌려준다.
function Hero.gainXp(h, amount: number): number
	local ups = 0
	if h.level >= N.LEVEL_CAP then
		return 0
	end
	h.xp += amount * (h.xpBoost or 1) -- 관리자의 시험용 경험치 배율(저장하지 않는다 — 서버의 관리자 명령만 정한다)
	-- (상한 200 · Lv.150부터는 N.xpNeed의 곡선 XP_TOP — 2026-11-11: 150 → 200 약 90일(최대 효율) · 그 전 11-06 ~ 11-10: 한 레벨 720억 = 한 달의 벽 · 11-05: 닿지 않는 벽 · 그 전: 150에서 멈추고 경험치 0)
	while h.level < N.LEVEL_CAP and h.xp >= N.xpNeed(h.level) do
		h.xp -= N.xpNeed(h.level)
		h.level += 1
		h.ap += STATS.perLevel
		h.sp += Hero.spGain(h.class, h.level) -- 그 차수의 스킬을 다 찍을 만큼 받았으면 더 받지 않는다
		ups += 1
		-- 달빛 버닝(2026-11-24 겨울 이벤트 — sim/winter.luau · 사용자 "버닝은 계정당 하나 레벨업은1+1 레벨150까지"): h.burn = { from, to, plus }은 서버가 버닝 캐릭터에게만 붙인다(저장하지 않는다).
		--  레벨이 오를 때마다 plus레벨을 더(오른 레벨이 from 이상일 때 · to에서 멈춘다 — 넘겨 주지 않는다). 덤 레벨의 능력치 · 스킬 포인트는 그대로 받는다
		local burn = h.burn
		if burn and h.level >= burn.from then
			for _ = 1, burn.plus do
				if h.level >= burn.to or h.level >= N.LEVEL_CAP then
					break
				end
				h.level += 1
				h.ap += STATS.perLevel
				h.sp += Hero.spGain(h.class, h.level)
				ups += 1
			end
		end
	end
	if h.level >= N.LEVEL_CAP then
		h.xp = 0
	end
	if h.level >= N.MAX_LEVEL then
		if not h.maxAt then
			h.maxAt = os.time() -- 만렙에 오른 때(레벨 순위에서 만렙끼리의 차례)
			h.maxNow = true -- 이 접속에서 경험치로 막 만렙이 됐다(저장하지 않는다 — 만렙 최초 달성 알림은 이것일 때만: world.luau)
		end
	end
	if h.level >= N.TOP_LEVEL and not h.capAt then
		h.capAt = os.time() -- Lv.200에 오른 때(2026-11-11 — 200끼리의 순위 · 먼저 오른 셋의 기록)
		h.capNow = true -- 이 접속에서 경험치로 막 200이 됐다(저장하지 않는다)
	end
	if ups > 0 then
		local from = h.job
		autoJobs(h)
		Hero.grantJob(h)
		for at = from + 1, h.job do
			slotJob(h, at)
		end
		Quests.start(h.quests, h.level) -- (저절로 받는 퀘스트는 이제 없다 — 전직 퀘스트는 레벨이 되면 사제에게 가서 받는다. 화면이 "달이 부른다"로 알린다)
		if h.auto then
			Hero.autoStat(h)
			Hero.autoSkill(h)
		end
		h.maxHp = maxHpOf(h)
		if h.alive ~= false then
			h.hp = h.maxHp -- 레벨이 오르면 체력이 다 찬다(쓰러져 있으면 그대로 — 파티원이 잡은 몫으로 오를 때 · 2026-10-18 검토)
		end
	end
	return ups
end

-- 몬스터를 잡았을 때의 경험치(레벨 차이 · 쓰러진 뒤의 벌칙을 넣은 값)
function Hero.killXp(h, mobLevel: number, mobHpMul: number): number
	local xp = N.mobXp(mobLevel) * mobHpMul * N.xpRate(h.level, mobLevel) / 100
	if h.weak > 0 then
		xp *= 1 - N.data.BODY.death.cut / 100
	end
	xp *= Cash.expMul(h) -- 경험치 쿠폰(사냥 경험치만 — 2026-10-20 사용자 「경험치 쿠폰 판매해도 됩니다」)
	xp *= (h.runeXp or 1) * (1 - (h.curse or 0)) -- 룬의 힘(해방한 뒤 +100%) · 룬의 저주(그 맵의 룬을 두면 50 ~ 100% 덜 — 2026-11-07 · 서버 modules/runeGuard.luau가 1초마다 단다)
	return math.max(1, math.floor(xp + 0.5))
end

-- ---------- 맞기 · 물약 · 쓰러짐 ----------
-- 맞는다. 실제로 들어간 피해를 돌려준다(무적 중이거나 쓰러져 있으면 0).
--  free = 쓰러져도 약해짐 벌칙이 없다(보스전 — 2026-10-27 사용자 "보스에서 죽는건 그 죽음패널티 들어가면안된다잉" · 방이 Room:bossFight로 정한다)
--  gim = 보스의 기믹(트루 데미지 · 즉사): 각성기의 무적을 지나 들어간다(2026-12-27 S872 사용자 "각성기 무적으로 대분화나 기믹 사망을 막는경우가 있다는데?" —
--   2026-11-05 사용자 "유틸들로 보스 기믹을 씹는경우는 없어야한다". 11-14에 「각성기는 기믹까지 막는다」로 둔 것은 제가 정한 것이었다 → 되돌렸다). 보통 공격은 그대로 막는다
function Hero.hurt(h, amount: number, free: boolean?, gim: boolean?): number
	if not h.alive or h.invuln > 0 or h.god or h.inCine or h.inCheck or (Awaken.guarding(h) and not gim) then -- (각성기를 쓰는 동안 — 2026-11-14) · god = 관리자의 시험용 무적(저장하지 않는다) · inCine = 퀘스트 연출이 도는 중 · inCheck = 매크로 확인 문제가 떠 있다(2026-10-23)
		return 0
	end
	local dmg = math.max(1, math.floor(amount + 0.5))
	h.hp = math.max(0, h.hp - dmg)
	h.invuln = RULES.invuln
	if h.hp <= 0 then
		h.alive = false
		h.revive = RULES.reviveWait -- 이 시간이 지나야 마을로 돌아갈 수 있다(쓰러지는 동작 · 비석이 서는 동안)
		h.weakWas = h.weak -- 소생으로 그 자리에서 일어나면 이번 벌칙은 없던 일이 된다
		-- 벌칙은 숫자 뼈대대로 정해 둔 레벨부터(그 전에는 벌칙이 없다)
		if h.level >= N.data.BODY.death.free and not free then
			h.weak = N.deathMinutes(h.level) * 60
		end
	end
	return dmg
end

-- 맞은 직후의 짧은 무적(RULES.invuln초)만 걷는다 — 한 번에 터지는 기믹(만월 · 샘 · 뿌리 · 폭풍 · 즉사 …)이 부르고 나서 때린다(S872): 전에는 약한 공격에 맞은 직후면
--  만월(최대 체력의 85%)이 그냥 지나갔다. 막 들어선 · 되살아난 사람의 보호와 버틴 뒤의 무적은 그보다 길어 그대로 남는다
function Hero.noGrace(h)
	if h.invuln <= RULES.invuln then
		h.invuln = 0
	end
end

-- 가방에 든 물약의 수(모든 단의 합)
function Hero.potions(h): number
	local n = 0
	for _, g in Items.data.GOODS do
		if g.kind == "potion" then
			n += Bag.count(h, g.id)
		end
	end
	return n
end

-- 지금 마실 수 있는 가장 좋은 물약(가방에 있고 내 레벨에 쓸 수 있는 것 — 없으면 nil)
function Hero.bestPotion(h)
	local best = nil
	for _, g in Items.data.GOODS do
		if g.kind == "potion" and g.lv <= h.level and Bag.count(h, g.id) > 0 and (not best or g.heal > best.heal) then
			best = g
		end
	end
	return best
end

-- 회복을 받을 수 있나(2026-11-27 — 검은 심장의 잔재 「검은 맥박」의 핏줄이 붙은 동안은 아무 회복도 받지 못한다: sim/sealgim.luau가 h.healBan을 건다 · 저장하지 않는다).
--  물약 · 치유 기술 · 치유의 샘 · 수정 수호령 · 달빛 방울 · 지속 회복(버프 · 살라맨더의 뜨거운 피) · 리퍼의 흡혈이 모두 이것을 본다(소생은 회복이 아니다 — 그대로)
function Hero.canHeal(h): boolean
	return (h.healBan or 0) <= 0
end

-- 소비 아이템을 쓴다(지금은 물약뿐): id = 그 아이템의 이름표(안 주면 지금 마실 수 있는 가장 좋은 물약). 회복한 양을 돌려준다(못 썼으면 nil과 까닭).
function Hero.drink(h, id: any): (number?, string?)
	local def = if id == nil then Hero.bestPotion(h) else Items.goods(id)
	if not def or def.kind ~= "potion" or Bag.count(h, def.id) <= 0 then
		return nil, "가진 물약이 없다"
	elseif h.level < def.lv then
		return nil, ("Lv.%d부터 쓸 수 있다"):format(def.lv)
	elseif h.alive and not Hero.canHeal(h) then
		return nil, h.healBanWhy or COMBAT.afk.words.potion -- 검은 맥박의 핏줄(물약은 가방에 그대로 · 2026-11-27)
	elseif h.alive and (h.flyLock or 0) > 0 then
		return nil, COMBAT.afk.words.potion -- 잠수 방지 날파리가 쫓는 동안(2026-10-28 사용자 "잠수하고있는 유저를 포션 제한 걸면서 툭툭 쳐서 죽이는거야" — sim/room.luau의 stepFly가 건다)
	elseif not h.alive or h.potionWait > 0 or h.hp >= h.maxHp then
		return nil -- 쓰러졌다 · 아직 다시 쓸 수 없다 · 체력이 가득하다(까닭을 띄우지 않는다 — 키를 누르고 있을 때마다 뜨면 시끄럽다)
	end
	local heal = math.floor(h.maxHp * def.heal / 100 + 0.5)
	local before = h.hp
	h.hp = math.min(h.maxHp, h.hp + heal)
	Bag.take(h, def.id, 1)
	h.potionWait = N.data.BODY.cooldown.field
	return h.hp - before
end

-- 시간이 흐른다. 쓰러져 있다가 일어날 때가 되면 true를 돌려준다(일으키는 것은 부른 쪽이 한다).
function Hero.tick(h, dt: number): boolean
	h.invuln = math.max(0, h.invuln - dt)
	Awaken.tick(h, dt) -- 각성기의 무적(2026-11-14)
	h.weak = math.max(0, h.weak - dt)
	h.expLeft = math.max(0, (h.expLeft or 0) - dt)
	h.dropLeft = math.max(0, (h.dropLeft or 0) - dt)
	h.potionWait = math.max(0, h.potionWait - dt)
	h.flyLock = math.max(0, (h.flyLock or 0) - dt) -- 날파리가 쫓는 동안의 물약 막힘(방이 매 순간 다시 건다 — 저장하지 않는다)
	if (h.healBan or 0) > 0 then
		h.healBan = math.max(0, h.healBan - dt / (1 - Buffs.resist(h))) -- (달의 축복: 상태 이상의 시간 −resist — 그만큼 빨리 풀린다 · 2026-12-03) -- 검은 맥박의 회복 금지(방이 맥박 동안 다시 건다 — 방을 떠나면 스스로 풀린다 · 2026-11-27)
	end
	if (h.frost or 0) > 0 then
		h.frost = math.max(0, h.frost - dt / (1 - Buffs.resist(h))) -- 얼어붙음(얼어붙은 검은 발톱의 서리 숨 — sim/frostgim.luau · 2026-12-03 · 달의 축복이 줄인다)
	end
	if (h.iced or 0) > 0 then
		h.iced = math.max(0, h.iced - dt) -- 얼음 감옥(방이 갇힌 동안 다시 건다 — 방을 떠나면 스스로 풀린다 · 2026-12-03)
	end
	-- 쓰러져 있는 동안: 저절로 일어나지 않는다 — 그 자리에 비석이 서고, 마을로 돌아갈지는 그 사람이 정한다(사용자 2026-10-08:
	--  "죽으면 비석 세우고, 모달띄워서 마을로 갈거냐고 물어보는 딜레이를 넣읍시다"). 그 사이에 파티원이 소생으로 일으켜 줄 수 있다
	if not h.alive then
		h.revive = math.max(0, h.revive - dt)
	end
	return false
end

-- 쓰러진 사람이 마을로 돌아갈 수 있는가(쓰러지고 조금 지난 뒤부터)
function Hero.canReturn(h): boolean
	return not h.alive and h.revive <= 0
end

-- 맵에 들어섰다: 잠깐(RULES.arrive초) 피해를 받지 않는다 — 들어서자마자 맞지 않게(문 곁에도 몬스터가 있다. 공방 combat.js의 arrive)
-- 방(맵)마다 시계가 따로다(방의 time은 0에서 시작해 사람이 있을 때만 흐르고, 토벌 방은 들 때마다 새로 짓는다).
--  캐릭터에 적힌 방의 시각들을 새 방의 시계로 옮긴다 — delta = 새 방의 시각 − 옛 방의 시각(서버 world.luau의 place가 부른다 · 2026-10-18 검토:
--  옛 방의 시계가 앞서 있으면 리퍼의 도깨비불 · 무니의 수정 조각 · 리븐의 독이 새 방의 시계가 따라잡을 때까지 멈췄고, 거꾸로면 살라맨더의 연속이 끝나지 않았다)
local CLOCK_PASS = { "streakAt", "pressAt", "surge", "rekindle", "venom", "link", "burnAt", "breathTill" } -- breathTill = 액시온 깊은 호흡의 모으는 동안(2026-12-03) -- link = 리븐의 연계(그림자 일격 — 2026-10-30) · burnAt = 살라맨더 화상의 다음 타(2026-12-02 — 12-01 S574에 새로 적으며 여기에 넣지 않아 방을 옮기면 화상이 멈췄다: 사용자 "지금 살라 화상대미지안들어간다는데")
-- 규칙: h.pass · h에 방의 시계(room.time)로 시각을 적는 것을 새로 만들면 여기(또는 아래)에 넣는다 — 시험 231이 이 목록을 실제 맵 이동으로 확인한다
Hero.CLOCK_PASS = CLOCK_PASS
function Hero.shiftClock(h, delta: number)
	if delta == 0 or delta ~= delta then
		return
	end
	if h.kit and typeof(h.kit.at) == "number" then
		h.kit.at += delta
	end
	if typeof(h.actUntil) == "number" then
		h.actUntil += delta
	end
	if typeof(h.shieldTold) == "number" then -- 무니 「보호막」의 글을 띄운 때(2026-12-31 S922 — 옮기지 않아 새 방에서 글이 뜨지 않았다)
		h.shieldTold += delta
	end
	if typeof(h.warpMark) == "number" then -- 몸을 옮기는 스킬을 쓴 때(sim/caster.luau — 2026-12-02 점검에서 넣음)
		h.warpMark += delta
	end
	if typeof(h.bossDrainAt) == "number" then -- 리퍼 「생기 흡수」의 보스 몫(2026-11-19 검토: 옮기지 않아 토벌의 둘째 방부터 멈췄다 — 새 방의 시계는 0부터라 옛 시각을 따라잡을 때까지)
		h.bossDrainAt += delta
	end
	local p = h.pass
	if p then
		for _, k in CLOCK_PASS do
			if typeof(p[k]) == "number" then
				p[k] += delta
			end
		end
	end
end

function Hero.arrive(h)
	h.invuln = math.max(h.invuln, RULES.arrive)
end

-- 마을에서 일어난다(체력이 가득)
function Hero.revive(h)
	h.alive = true
	h.hp = h.maxHp
	h.invuln = 2
	h.revive = 0
	h.weakWas = nil
end

-- (Hero.raise — 소생을 받아 그 자리에서 일어난다 — 는 뺐다: 2026-11-23 사용자 "무니 소생 삭제하고")

-- ---------- 퀘스트 ----------
-- 모으는 일의 숫자를 가방에 맞춘다(가방에 든 수가 곧 숫자다). 바뀌었으면 true
function Hero.syncQuests(h): boolean
	return Quests.sync(h.quests, function(item)
		return Bag.count(h, item)
	end)
end

-- 배운 각성기를 퀵슬롯의 빈 칸(PC · 폰)에 놓아 둔다(이미 놓였으면 그대로 — 각성 퀘스트를 마칠 때 · 관리 창 「각성기 배우기」 2026-11-15)
function Hero.slotAwaken(h)
	local id = Awaken.idOf(h.class)
	if not id or (h.skills[id] or 0) < 1 then
		return
	end
	if h.slots and not Quick.find(h.slots, id) then
		for i = 1, #h.slots do
			if h.slots[i] == false or h.slots[i] == nil then
				h.slots[i] = id
				break
			end
		end
	end
	-- 폰: 단추가 있는 빈 칸에(1쪽부터 — 2026-12-27 S868: 전에는 첫 빈 칸을 골라 단추가 없는 칸 1에 놓였고, 다시 들어올 때까지 화면 어디에도 없었다)
	local placed = h.tslots == nil or Quick.find(h.tslots, id) ~= nil
	for _, page in h.tpages or {} do
		placed = placed or Quick.find(page, id) ~= nil
	end
	for p, list in if placed then {} else { h.tslots, table.unpack(h.tpages or {}) } do
		for _, j in Quick.TOUCH do
			if not list[j] and (p == 1 or Quick.act(h.tslots[j]) == nil) then
				list[j] = id
				return
			end
		end
	end
	if not placed then
		Hero.foldSlot(h, id) -- (아직 쓰지 않은 쪽에)
	end
end

-- 퀘스트를 돌려주고 보상을 받는다. 돌려주는 것: 보상, 오른 레벨 수(안 됐으면 nil과 까닭)
--  모은 물건은 가방에서 빠진다. 보상의 물약(내 레벨에 쓸 수 있는 가장 좋은 물약)이 들어갈 칸이 없으면 돌려주지 못한다
Hero.SCROLL = "scroll_return" -- 귀환 주문서(퀘스트의 보상으로 주는 것)
function Hero.questDone(h, id: any)
	local def = Quests.def(id)
	local potion = Items.potionFor(h.level)
	if def and def.reward.potions > 0 and Quests.isReady(h.quests, id) and Bag.room(h, potion.id) < def.reward.potions then
		return nil, "가방의 소비 칸이 모자란다"
	end
	-- 보상의 귀환 주문서(첫머리의 퀘스트 — 사용자 2026-10-13: "완전 초반부 퀘스트에서 마을귀환주문서를 뿌려야합니다")가 들어갈 칸이 없으면 돌려주지 못한다
	if def and (def.reward.scrolls or 0) > 0 and Quests.isReady(h.quests, id) and Bag.room(h, Hero.SCROLL) < def.reward.scrolls then
		return nil, "가방의 소비 칸이 모자란다"
	end
	-- 전직 퀘스트는 바로 다음 차수일 때만 돌려준다(2026-10-18 검토 — 끝냈는데 전직이 되지 않는 일이 없게)
	if def and def.reward.job and Quests.isReady(h.quests, id) and def.reward.job ~= h.job + 1 then
		return nil, "앞의 전직을 먼저 마쳐야 한다"
	end
	-- 보상의 장비(전직할 때 받는 무기)가 들어갈 칸이 없으면 돌려주지 못한다
	if def and def.reward.gear and Quests.isReady(h.quests, id) and Bag.free(h) <= 0 then
		return nil, Bag.FULL
	end
	local reward, why = Quests.complete(h.quests, id)
	if not reward then
		return nil, why
	end
	for _, t in Quests.takes(id) do
		Bag.take(h, t.item, math.min(t.n, Bag.count(h, t.item)))
	end
	h.money += reward.money
	if reward.potions > 0 then
		Bag.give(h, potion.id, reward.potions)
	end
	if (reward.scrolls or 0) > 0 then
		Bag.give(h, Hero.SCROLL, reward.scrolls)
	end
	if reward.gear then
		Bag.add(h, Items.make(reward.gear.slot, reward.gear.stage, Items.NORMAL, h.class)) -- 보상의 장비는 내 직업의 것 · 성능은 보통
	end
	if reward.open == "tome" then
		h.bond.open = true -- 모험의 서가 열린다(「항구의 첫날」)
	end
	Hero.syncQuests(h) -- 같은 물건을 모으는 다른 퀘스트의 숫자
	-- 이어 받는 퀘스트(2026-11-27 — 자료의 chain): 보스 퀘스트가 문 앞에서 끝나면 「쓰러뜨리고 알리기」를 바로 받는다(받을 수 없으면 — 칸이 찼다 — 그 주민에게서 받는다)
	if def and def.chain then
		Quests.accept(h.quests, h.level, def.chain)
	end
	if reward.job then
		Hero.advance(h, reward.job) -- 전직 퀘스트: 다음 차수가 열린다
	end
	-- 각성 퀘스트(2026-11-14 — 윤슬 호수 메인 「계승의 시련」): 각성기를 배운다 · 퀵슬롯의 빈 칸(PC · 폰)에 놓아 둔다
	if Awaken.grant(h) then
		reward.awaken = Awaken.idOf(h.class)
		Hero.slotAwaken(h)
	end
	local ups = Hero.gainXp(h, reward.xp)
	Quests.start(h.quests, h.level) -- 이어 받는 줄(flow — 아르테의 숲 · 2026-12-25 S855): 다음 것을 그 자리에서. 보상의 경험치로 오른 레벨로 본다
	return reward, ups
end

-- 퀘스트를 그만둔다. 모으던 물건도 사라진다(다른 퀘스트가 같은 것을 모으고 있으면 남는다) — 다시 받으면 처음부터다
function Hero.questDrop(h, id: any): (boolean?, string?)
	local ok, why = Quests.drop(h.quests, id)
	if not ok then
		return nil, why
	end
	for _, t in Quests.takes(id) do
		local have = Bag.count(h, t.item)
		if have > 0 and not Quests.wants(h.quests, t.item) then
			Bag.take(h, t.item, have)
		end
	end
	Hero.syncQuests(h)
	return true
end

-- ---------- 키 설정 ----------
-- 바꾼 키의 표를 받아 둔다. 꼴이 맞는 것만 담는다(하는 일 이름 · 키 이름은 글자와 숫자, 마흔여덟 개까지). 담았으면 true.
-- lenient = 저장된 것을 읽을 때: 맞지 않는 짝만 버리고 나머지는 지킨다(2026-10-18 검토 — 전에는 짝 하나 때문에 키 설정 전체가 처음으로 돌아갔다)
local function cleanKeys(map: any, lenient: boolean?)
	if typeof(map) ~= "table" then
		return nil
	end
	local out, n = {}, 0
	for action, key in map do
		if typeof(action) ~= "string" or typeof(key) ~= "string" or #action > 40 or #key > 24 or not string.match(action, "^[%w:_]+$") or not string.match(key, "^%w+$") then
			if lenient then
				continue
			end
			return nil
		end
		n += 1
		if n > 48 then
			return nil
		end
		out[action] = key
	end
	return out
end

-- 퀵슬롯에 놓아도 되는 스킬인가: 이 직업이 키로 쓰는 기술(싸움 수치가 있는 것)이고 배운 것
function Hero.canSlot(h, id: string): boolean
	if Seq.of(id) then
		return true -- 시퀀스(2026-10-30 — 비어 있어도 놓아 둘 수 있다: 누르면 넣어 둔 것을 차례대로)
	end
	if RIDEIDS[id] then
		return true -- 펫 · 탈것(2026-10-21 — 칸의 키로 꺼내고 타기. 가진 것인지는 쓸 때 서버가 본다: Cash.setPet · setMount)
	end
	local goods = Items.goods(id)
	if goods then
		return goods.tab == "use" and goods.kind ~= "reroll" -- 소비 아이템은 가진 것이 없어도 놓아 둘 수 있다(다 써도 칸에 남는다 — 숫자가 0) · 윤슬 조각은 빼낸다(들고 장비를 눌러야 쓰인다 — 2026-12-16 S787 소비 탭으로 옮김)
	end
	if Kit.isToggle(h, id) then
		return true -- 배운 온오프 사출기(칸의 키로 켜고 끈다)
	end
	if Buffs.learned(h, id) then
		return true -- 배운 버프(칸의 키로 건다)
	end
	local placed = COMBAT.placed[id]
	if placed and placed.who == h.class and (h.skills[id] or 0) > 0 then
		return true -- 배운 설치 · 소환
	end
	local cast = COMBAT.cast[id]
	if cast and cast.who == h.class and (h.skills[id] or 0) > 0 then
		return true -- 배운 2~4차의 쓰는 스킬
	end
	local def = COMBAT.skills[id]
	return def ~= nil and def.who == h.class and (h.skills[id] or 0) > 0
end

-- 칸들의 목록 모두(PC의 퀵슬롯 · 폰의 1쪽 · 폰의 2쪽부터 — 2026-11-25): 스킬을 잊으면 빠지고 · 윗차수의 것으로 바뀌는 셈이 모두에 걸린다
function Hero.slotLists(h): { any }
	local out = { h.slots, h.tslots }
	for _, page in h.tpages or {} do
		table.insert(out, page)
	end
	return out
end

-- 폰 단추의 빈 자리에 하나를 놓는다(2026-12-01 — 쪽 수가 줄어 없어진 쪽의 것을 옮길 때): 이미 어느 쪽에 있으면 그대로 · 마지막 쪽부터 1쪽까지 첫 빈 단추에 → 놓였는가
function Hero.foldSlot(h, what: string): boolean
	if Quick.act(what) ~= nil then
		return false
	end
	if Quick.find(h.tslots or {}, what) then
		return true
	end
	for _, page in h.tpages or {} do
		if Quick.find(page, what) then
			return true
		end
	end
	for p = Quick.PAGES, 1, -1 do
		local list = table.clone(if p == 1 then h.tslots else (h.tpages and h.tpages[p - 1]) or table.create(Quick.N, false))
		for _, j in Quick.TOUCH do
			if not list[j] and Quick.act(h.tslots[j]) == nil then
				list[j] = what
				if Hero.setPage(h, p, list) then
					return true
				end
				break
			end
		end
	end
	return false
end
-- 폰 단추의 쪽 하나를 바꾼다(2026-11-25): page 1 = tslots(Hero.setSlots와 같다) · 2부터 = tpages[page - 1](점프 · 상호작용은 놓지 못한다 — 1쪽의 것이 그대로 보인다)
function Hero.setPage(h, page: any, list: any): boolean
	if page == nil or page == 1 then
		return Hero.setSlots(h, list, true)
	end
	if typeof(page) ~= "number" or page % 1 ~= 0 or page < 2 or page > Quick.PAGES then
		return false
	end
	local slots = Quick.clean(list, function(id)
		return Quick.act(id) == nil and Hero.canSlot(h, id)
	end)
	if not slots then
		return false
	end
	h.tpages = h.tpages or Quick.blankPages()
	h.tpages[page - 1] = Quick.pageFix(slots, h.tslots)
	return true
end

-- 퀵슬롯을 바꾼다(클라이언트가 보낸 칸들 — 꼴과 놓아도 되는 것인지를 본다). touch = 스마트폰의 단추 배치(tslots)를 바꾼다
function Hero.setSlots(h, list: any, touch: boolean?): boolean
	local slots = Quick.clean(list, function(id)
		return (touch == true and Quick.act(id) ~= nil) or Hero.canSlot(h, id) -- 점프 · 상호작용은 폰의 배치에만(2026-10-21)
	end)
	if not slots then
		return false
	end
	if touch then
		h.tslots = Quick.touchFix(slots) -- 단추가 없는 칸(칸 1)에 놓인 것은 단추가 있는 빈 칸으로 — 전에 저장해 둔 배치도 들어올 때 이 길로 옮겨진다
		-- 1쪽에서 점프 · 상호작용을 옮겼으면 그 단추는 어느 쪽에서나 그것 — 2쪽부터 그 칸에 있던 것은 빈 칸으로(2026-11-25)
		for i, page in h.tpages or {} do
			h.tpages[i] = Quick.pageFix(page, h.tslots)
		end
	else
		h.slots = slots
	end
	return true
end

-- 시퀀스 하나를 바꾼다(kind = "skill" · "buff" · k = 번호 · list = 넣은 것들 — 넣을 수 없는 것 · 겹친 것은 빠지고 SIZE까지) — 서버 "Sequence"(2026-10-30)
function Hero.setSeq(h, kind: any, k: any, list: any): boolean
	if typeof(kind) ~= "string" or not Seq.N[kind] or typeof(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > Seq.N[kind] then
		return false
	end
	local one = Seq.cleanOne(h, kind, list)
	if not one then
		return false
	end
	h.seqs = h.seqs or Seq.new()
	h.seqs[kind][k] = one
	return true
end

function Hero.setKeys(h, map: any): boolean
	local keys = cleanKeys(map)
	if not keys then
		return false
	end
	h.keys = keys
	return true
end

-- ---------- 저장 ----------
-- 저장할 꼴(숫자와 글만). 자리 · 체력 · 무적 같은 그때그때의 것은 넣지 않는다.
function Hero.pack(h)
	return {
		v = SAVE_VERSION,
		class = h.class,
		level = h.level,
		job = h.job,
		xp = h.xp,
		ap = h.ap,
		stats = table.clone(h.stats),
		sp = h.sp,
		skills = table.clone(h.skills),
		auto = h.auto,
		keys = table.clone(h.keys),
		slots = table.clone(h.slots),
		tslots = table.clone(h.tslots),
		tpages = (function() -- 폰 단추의 2쪽부터(2026-11-25)
			local out = {}
			for i, page in h.tpages or {} do
				out[i] = table.clone(page)
			end
			return out
		end)(),
		seqs = Seq.copy(h.seqs), -- 시퀀스(2026-10-30)
		kitOn = h.kit.on, -- 온오프 사출기를 켜 두었는가(다시 들어와도 그대로다)
		money = h.money,
		forged = h.forged == true,
		home = h.home or false,
		last = (if h.alive == false then h.home else h.last) or false, -- 쓰러진 채 나가면 다시 들어올 때 마을에서(그 자리에서 가득 찬 채로 살아나지 않게 — 2026-10-18 검토)
		resets = h.resets or 0,
		weak = math.floor(h.weak),
		expLeft = math.floor(h.expLeft or 0),
		dropLeft = math.floor(h.dropLeft or 0),
		runeCurse = false, -- 룬의 저주는 계정의 시계로 센다(2026-11-16 — server modules/runeGuard.luau · 계정의 매크로 기록 rn.h): 캐릭터에는 적지 않는다(옛 서버가 읽을 칸만 남긴다)
		bag = Bag.pack(h),
		gems = Gem.pack(h), -- 낀 룬(2026-12-16 S792 — 칸의 차례 · 없으면 nil)
		quests = Quests.pack(h.quests),
		daily = Daily.pack(h.daily),
		bond = Bond.pack(h.bond),
		rift = Rift.pack(h.rift),
		tut = Tutorial.pack(h.tut),
		cine = Hero.cineList(h),
		played = math.floor(h.played or 0),
		cen = if h.cen then 1 else nil, -- 직업별 인구에 세었다(2026-11-21 — server world.luau World.censusOf)
		actWk = h.actWk, -- 이번 주에 논 캐릭터로 센 주(2026-11-29 — sim/statLog.luau · server World.activeOf)
		curWk = h.curWk, -- 「지금 레벨」로 센 주 · 그 구간(2026-12-14 S760 — sim/statLog.luau cur · server World.curOf)
		curB = h.curB,
		lvL = h.lvL, -- 레벨 시간의 시계(2026-11-29): 그 레벨에 오른 때의 논 시간(lvAt) · 그 레벨(lvL)
		lvAt = h.lvAt,
		maxAt = h.maxAt, -- 만렙에 오른 때(2026-10-24)
		capAt = h.capAt, -- Lv.200에 오른 때(2026-11-11)
		look = Dye.clean(h.look), -- 무기 · 로브 색(2026-10-22)
		wskin = h.wskin, -- 낀 캐시 무기(2026-11-03 — 아직 정하지 않았으면 nil: 서버가 계정에 껴 두었던 것으로 한 번 채운다 · Cash.heroWskin)
		horn = h.horn or nil, -- 낀 뿔 염색(2026-12-30 S914)
		titles = Titles.save(h), -- 가진 칭호(2026-10-26)
		title = h.title or false, -- 단 칭호
		guild = h.guild or false, -- 든 길드의 번호 · 이름(2026-11-24 — 기준은 길드의 문서: server/lune/modules/guild.luau가 들어올 때 맞춰 본다)
		gname = h.gname or false,
		gmark = h.gmark, -- 그 길드의 마크(2026-12-30 S908 — sim/guildMark.luau의 글 · 이름표에 그린다)
		gout = h.gout, -- 길드를 나오거나 내보내진 때(2026-11-24 밤 — 그 뒤 하루는 다시 가입하지 못한다: server/lune/modules/guild.luau)
		gbw = h.gbw, -- 길드 보스에 들어간 주(2026-11-24 저녁 — 길드를 옮겨도 한 주에 한 번: server/lune/modules/guildWar.luau)
		gbg = h.gbg, -- 그 주에 기록을 낸 길드(2026-12-04 S614 — 같은 길드로는 몇 번이든 · 다른 길드로는 그 주에 못 든다: guildWar.luau War.otherGuild)
		gapply = h.gapply, -- 가입 신청을 넣은 길드 { g = 번호, n = 이름, at }(2026-11-25 — 길드장이 받으면 들어간다: server/lune/modules/guild.luau)
		friends = if h.friends and next(h.friends) ~= nil then h.friends else nil, -- 친구 목록(2026-11-27 — sim/friend.luau · server/lune/modules/friend.luau)
	}
end

-- 본 장면의 목록(저장 · 화면에 보내는 꼴 — 글의 배열)
function Hero.cineList(h): { string }
	local list = {}
	for id in h.cine do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

local function whole(v: any, min: number, max: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= min and v <= max
end

-- 저장된 것에서 캐릭터를 되살린다. 꼴이 이상하면 nil(새로 골라야 한다).
--  점수가 받은 것보다 많이 찍혀 있으면(식이 바뀌었거나 자료가 깨졌을 때) 찍은 것을 모두 되돌려 준다 — 레벨과 돈은 지킨다.
function Hero.unpack(id: any, data: any)
	if typeof(data) ~= "table" or not CLASSES.classes[data.class] or not whole(data.level, 1, 1e6) then
		return nil
	end
	local h = Hero.new(id, data.class)
	h.level = math.min(data.level, N.LEVEL_CAP) -- (최고 레벨이 줄었으면 그 레벨로 — 캐릭터를 못 쓰게 되지 않게 · 2026-10-18 검토)
	-- 차수: 저장된 것(그 레벨에 닿을 수 있는 데까지). 전직 퀘스트가 생기기 전에 저장된 캐릭터(2026-10-10 이전)는 레벨만 되면 전직했으므로 그 레벨의 차수 그대로다
	h.job = if whole(data.job, 1, #CLASSES.jobs) then math.min(data.job, Hero.jobAt(h.level)) else Hero.jobAt(h.level)
	-- (2026-11-06: 필요한 경험치가 줄어 저장된 경험치가 그 레벨의 필요치를 넘을 수 있다 — 버리지 않고 아래 끝에서 레벨을 올린다 · 말이 안 되는 수만 0)
	h.xp = if typeof(data.xp) == "number" and data.xp >= 0 and data.xp < 1e13 then math.floor(data.xp) else 0 -- (1e13 = Lv.150 → 200의 합(약 2,580억)보다 넉넉히 — 2026-11-11 벽을 풀며: Lv.150에서 쌓아 둔 경험치는 아래 끝에서 새 곡선대로 레벨이 된다)
	h.money = if whole(data.money, 0, 9e15) then data.money else 0
	h.weak = if whole(data.weak, 0, 3600) then data.weak else 0
	h.expLeft = if whole(data.expLeft, 0, Cash.RULES.exp.cap) then data.expLeft else 0 -- 경험치 쿠폰 — 생기기 전의 저장 = 0
	h.dropLeft = if whole(data.dropLeft, 0, Cash.RULES.drop.cap) then data.dropLeft else 0 -- 드롭률 쿠폰(2026-10-27) — 생기기 전의 저장 = 0
	h.runeCurse = nil -- 전의 캐릭터마다의 저주 초(2026-11-10 ~ 11-16)는 읽지 않는다: 남의 룬 곁에서 쌓인 것이 섞여 있었다 — 이제 계정의 시계(rn.h)로만 센다(server modules/runeGuard.luau)
	-- 공짜 초기화: 이것이 생기기 전에 전직한 캐릭터(2026-10-11 이전 — 저장에 없다)는 한 번 받는다
	h.resets = if whole(data.resets, 0, 1) then data.resets elseif data.resets == nil and h.job >= 2 then 1 else 0
	h.last = if typeof(data.last) == "string" and #data.last <= 40 then data.last else nil -- 없는 장면이면 서버가 마지막 마을 · 시작 마을로(world.luau의 resumeScene)
	h.home = if typeof(data.home) == "string" then data.home else nil -- 없는 장면 · 마을이 아닌 장면이면 서버가 시작 마을로 돌려보낸다(world.luau의 onReturn). 옛 저장의 towns(걷어낸 빠른 이동)는 읽지 않는다
	h.forged = data.forged == true -- 이것이 생기기 전에 저장된 캐릭터(2026-10-11 이전)는 한 번 더 받는다(첫 강화가 공짜로 반드시 붙는다)
	h.auto = data.auto == true
	h.keys = cleanKeys(data.keys, true) or {}
	local oldBag = Bag.unpack(h, data.bag) -- 장비가 생기기 전에 저장된 캐릭터는 처음 차림을 받는다
	h.gems = Gem.unpack(data.gems) -- 낀 룬(2026-12-16 S792 — 생기기 전의 저장 = 모두 빈 칸)
	for _, it in h.gems do
		if it then
			it.id = h.nextItem -- (가방의 장비와 겹치지 않는 번호 — Bag.unpack이 nextItem을 이어 둔다)
			h.nextItem += 1
		end
	end
	Gem.refresh(h)
	h.quests = Quests.bind(Quests.unpack(data.quests), h.class)
	Quests.dropForeign(h.quests)
	h.daily = Daily.unpack(data.daily) -- 일일 의뢰가 생기기 전의 저장 = 빈 것(게시판에 가면 오늘의 의뢰를 받는다)
	h.rift = Rift.unpack(data.rift) -- 토벌의 하루 보상 횟수(그 전의 저장 = 오늘 아직 안 함)
	h.bond = Bond.unpack(data.bond) -- 2편의 만나면 열림 · 모험의 서(2026-10-16 — 그 전의 저장 = 빈 것 · 예전 호감도의 점수는 버린다)
	h.tut = Tutorial.unpack(data.tut) -- 튜토리얼이 생기기 전의 캐릭터(2026-10-14 이전) = 마친 것
	h.cine = {} -- 본 장면(퀘스트 연출이 생기기 전의 저장 = 아무것도 안 봤다 — 장면은 퀘스트를 받고 · 다 하고 · 돌려줄 때 트므로 지난 퀘스트의 장면은 다시 나오지 않는다)
	if typeof(data.cine) == "table" then
		for i, id in data.cine do
			if typeof(id) == "string" and #id <= 40 and typeof(i) == "number" and i <= 400 then
				h.cine[id] = true
			end
		end
	end
	-- 길드(2026-11-24): 저장된 번호 · 이름이 글일 때만(이것이 생기기 전의 저장 = 없음)
	if typeof(data.guild) == "string" and #data.guild <= 40 and typeof(data.gname) == "string" and #data.gname <= 40 then
		h.guild, h.gname = data.guild, data.gname
		h.gmark = GuildMark.clean(data.gmark) -- (길드 마크 — S908)
	end
	if typeof(data.gapply) == "table" and typeof(data.gapply.g) == "string" and #data.gapply.g <= 40 and typeof(data.gapply.n) == "string" and #data.gapply.n <= 40 and typeof(data.gapply.at) == "number" then
		h.gapply = { g = data.gapply.g, n = data.gapply.n, at = data.gapply.at } -- (가입 신청 — 2026-11-25)
	end
	if whole(data.gbw, 0, 1e7) then
		h.gbw = data.gbw
	end
	if typeof(data.gbg) == "string" and #data.gbg <= 40 then
		h.gbg = data.gbg -- (2026-12-04 S614 — 이것이 생기기 전의 저장 = 없음: 지금의 길드로 본다)
	end
	h.friends = require(script.Parent.friend).clean(data.friends) -- 친구 목록(2026-11-27 — 이것이 생기기 전의 저장 = 빈 목록)
	if typeof(data.gout) == "number" and data.gout > 0 and data.gout < 1e11 then
		h.gout = math.floor(data.gout)
	end
	h.played = if whole(data.played, 0, 1e10) then data.played else 0 -- (이것이 생기기 전의 저장 = 0부터 센다)
	h.cen = data.cen == 1 -- 직업별 인구에 세었는가(2026-11-21)
	h.actWk = if whole(data.actWk, 0, 1e7) then data.actWk else nil -- (2026-11-29 — 이것이 생기기 전의 저장 = 이번 주에 처음 보면 센다)
	h.curWk = if whole(data.curWk, 0, 1e7) then data.curWk else nil -- (2026-12-14 S760 — 없으면 이번 주에 처음 보면 지금 구간에 센다)
	h.curB = if whole(data.curB, 1, 99) then data.curB else nil
	if not h.curB then
		h.curWk = nil
	end
	h.lvL = if whole(data.lvL, 1, 1000) then data.lvL else nil -- (2026-11-29 — 없으면 다음 레벨업이 시계를 건다)
	h.lvAt = if whole(data.lvAt, 0, 1e10) then data.lvAt else nil
	h.maxAt = if whole(data.maxAt, 1, 1e11) and h.level >= N.MAX_LEVEL then data.maxAt else nil -- 만렙에 오른 때(이것이 생기기 전에 만렙이 된 캐릭터 = 없음 — 서버가 처음 본 때로 채운다: world.luau pushRank)
	h.capAt = if whole(data.capAt, 1, 1e11) and h.level >= N.TOP_LEVEL then data.capAt else nil -- Lv.200에 오른 때(2026-11-11 — 이것이 생기기 전의 저장 = 없음)
	h.look = Dye.clean(data.look) -- 무기 · 로브 색(이것이 생기기 전의 저장 · 모르는 색 = 원래 색)
	h.wskin = if typeof(data.wskin) == "string" or data.wskin == false then data.wskin else nil -- 낀 캐시 무기(이것이 생기기 전의 저장 = nil — 서버가 계정에 껴 두었던 것으로 한 번 채운다)
	h.horn = if typeof(data.horn) == "string" and #data.horn <= 40 then data.horn else false -- 낀 뿔 염색(가진 것인지는 서버가 본다 — Cash.heroHorn)
	Titles.unpack(h, data.titles, data.title) -- 칭호(이것이 생기기 전의 저장 = 없음 — 서버가 세계 기록을 보고 준다)
	Quests.jobsDone(h.quests, h.job) -- 이미 닿은 차수의 전직 퀘스트는 끝낸 것으로(다시 받지 않게)
	autoJobs(h)
	Quests.start(h.quests, h.level) -- 퀘스트가 생기기 전에 저장된 캐릭터도 첫 메인을 받는다
	-- 소비 · 기타 칸이 생기기 전에 저장된 캐릭터(2026-10-08 이전): 숫자로만 갖고 있던 것을 가방의 아이템으로 옮긴다 — 잃는 것이 없게.
	--  물약 = 그때 마시던 물약(내 레벨의 것)으로 그 수만큼 · 퀘스트의 물건 = 하는 중인 퀘스트가 세어 둔 수만큼
	local myPotion = Items.potionFor(h.level).id
	if oldBag then
		Bag.take(h, Items.potionFor(1).id, Bag.count(h, Items.potionFor(1).id)) -- Hero.new가 넣어 둔 처음 물약 대신 저장된 수를 넣는다
		local n = if whole(data.potions, 0, 9999) then data.potions else RULES.startPotions
		if n > 0 then
			Bag.give(h, myPotion, math.min(n, Bag.room(h, myPotion)))
		end
		for id, st in h.quests do
			local def = Quests.def(id)
			if def and not st.done then
				for i, step in def.steps do
					local have = st.c[i] or 0
					if step.type == "gather" and step.item and have > 0 then
						Bag.give(h, step.item, math.min(have, Bag.room(h, step.item)))
					end
				end
			end
		end
	end
	Hero.syncQuests(h) -- 가방에 든 수가 곧 퀘스트의 숫자다

	-- 능력치: 찍은 것 + 남은 것 = 그 레벨까지 받은 것
	local earned = N.apAt(h.level)
	local used, ok = 0, typeof(data.stats) == "table"
	if ok then
		for _, s in STAT_IDS do
			if whole(data.stats[s], 0, earned) then
				h.stats[s] = data.stats[s]
				used += data.stats[s]
			else
				ok = false
			end
		end
	end
	if ok and used <= earned then
		h.ap = earned - used
	else
		h.stats = { str = 0, dex = 0, int = 0, luk = 0, hp = 0 }
		h.ap = earned
	end

	-- 스킬: 처음부터 주는 것은 늘 1 이상, 쓴 포인트는 받은 것을 넘지 않는다
	local base = grants(h.class, h.job)
	local spent, good = 0, typeof(data.skills) == "table"
	local skills = table.clone(base)
	if good then
		for sid, lv in data.skills do
			local def = skillDef(h.class, sid)
			if def and whole(lv, 0, 1e6) and not Awaken.is(sid) then -- (각성기는 아래 Awaken.grant — 퀘스트를 마쳤는지로)
				-- 게임에 아직 없는 스킬에 찍혀 있던 것(그 스킬을 막기 전의 저장)은 포인트로 돌려준다 · 최고 레벨이 줄었으면 그 레벨까지(넘친 것은 포인트로)
				if READY[sid] then
					skills[sid] = math.max(math.min(lv, def.max), base[sid] or 0)
					spent += skills[sid] - (base[sid] or 0)
				end
			end
			-- 없어진 스킬은 그것만 빼고 포인트로 돌려준다(2026-10-18 검토 — 전에는 스킬 하나 때문에 찍은 것을 모두 되돌렸다)
		end
	end
	-- 차수마다: 열리지 않은 차수의 스킬은 없고, 그 차수에 쓴 포인트는 그 차수 동안 받은 것을 넘지 않는다
	if good then
		for _, j in CLASSES.jobs do
			local used = spSpentIn(h.class, h.job, skills, j.job)
			if used > spEarnedIn(h.level, j.job, h.class) or (j.job > h.job and used > 0) then
				good = false
			end
		end
	end
	if good and spent <= spEarned(h.level, h.class) then
		h.skills = setmetatable(skills, FACE_MT)
		h.sp = spEarned(h.level, h.class) - spent
	else
		h.skills = base
		h.sp = spEarned(h.level, h.class)
	end
	Awaken.grant(h) -- 각성기(2026-11-14): 각성 퀘스트를 마쳤으면
	-- 퀵슬롯: 저장된 것이 말이 되면 그대로, 아니면(퀵슬롯이 생기기 전에 저장된 캐릭터 포함) 처음 차림(Hero.new가 놓아 둔 것)
	--  예전 저장의 물약 칸("potion" — 물약이 한 가지였을 때)은 그때 마시던 물약의 칸으로 바꾼다(놓아 둔 자리가 그대로 남는다)
	--  칸 하나가 맞지 않으면(그 스킬의 포인트를 돌려받았다 · 아이템의 이름표가 바뀌었다) 그 칸만 비운다(2026-10-18 검토 — 전에는 배치 전체가 처음 차림으로 돌아갔다)
	local function salvage(list, touch: boolean?)
		if typeof(list) ~= "table" then
			return list
		end
		local out, seen = table.create(Quick.N, false), {}
		for i = 1, Quick.N do
			local v = list[i]
			if typeof(v) == "string" and #v <= 40 and not seen[v] and ((touch == true and Quick.act(v) ~= nil) or Hero.canSlot(h, v)) then -- 폰의 점프 · 상호작용은 옮겨 둔 자리 그대로(2026-10-21)
				seen[v] = true
				out[i] = v
			end
		end
		return out
	end
	h.seqs = Seq.clean(h, data.seqs) -- 시퀀스(2026-10-30 — 배운 스킬을 읽은 뒤: 배우지 않은 것은 빠진다 · 그 전의 저장 = 빈 것)
	if data.slots ~= nil then
		Hero.setSlots(h, salvage(Quick.renew(data.slots, myPotion)))
	end
	-- 스마트폰의 단추 배치: 저장된 것이 말이 되면 그대로, 없으면(이것이 생기기 전에 저장된 캐릭터) 처음 차림
	if data.tslots ~= nil then
		Hero.setSlots(h, salvage(Quick.renew(data.tslots, myPotion), true), true)
	end
	-- 폰 단추의 2쪽부터(2026-11-25): 저장된 쪽마다(없으면 빈 쪽 — 이것이 생기기 전의 캐릭터)
	h.tpages = Quick.blankPages()
	if typeof(data.tpages) == "table" then
		for p = 2, Quick.PAGES do
			local got = data.tpages[p - 1]
			if got ~= nil then
				Hero.setPage(h, p, salvage(Quick.renew(got, myPotion)))
			end
		end
		-- 쪽 수가 줄어 없어진 쪽(2026-12-01 사용자 "3칸까지있는데 그정도는 필요없고 2칸이면충분해" — 3 → 2쪽)에 놓여 있던 것: 남은 쪽의 빈 단추로 옮긴다
		--  (이미 어느 쪽에 있으면 그대로 · 마지막 쪽부터 채운다 · 빈 단추가 없으면 뺀다 — 스킬 · 아이템은 그대로고 단추의 배치만 빠진다)
		for p = Quick.PAGES + 1, Quick.PAGES + 4 do
			local got = salvage(Quick.renew(data.tpages[p - 1], myPotion))
			if typeof(got) == "table" then
				for k = 1, Quick.N do
					if got[k] then
						Hero.foldSlot(h, got[k])
					end
				end
			end
		end
	end
	-- 새로 생긴 「처음부터 주는 스킬」(이 저장에 없던 것 — 무니의 달 수정 2026-11-23): 퀵슬롯(PC · 폰)의 빈 칸에 한 번 놓아 둔다. 그 뒤의 저장에는 그 스킬이 들어 있어 다시 놓지 않는다(뺀 것은 그대로)
	if typeof(data.skills) == "table" then
		for sid in base do
			local def = skillDef(h.class, sid)
			if data.skills[sid] == nil and def and def.type == "crystal" then
				for _, slots in { h.slots, h.tslots } do
					if slots and not Quick.find(slots, sid) then
						for i = 2, Quick.N do -- (칸 1은 폰에 단추가 없다)
							if slots[i] == false or slots[i] == nil then
								slots[i] = sid
								break
							end
						end
					end
				end
			end
		end
	end

	h.kit.on = data.kitOn == true and Kit.level(h, "toggle") > 0
	if h.xp >= N.xpNeed(h.level) and h.level < N.LEVEL_CAP then
		Hero.gainXp(h, 0) -- 필요한 경험치가 줄어 넘친 몫으로 레벨을 올린다(2026-11-06 — 능력치 · 스킬 점수도 그 레벨만큼)
	end
	h.maxHp = maxHpOf(h)
	h.hp = h.maxHp
	return h
end

-- 클라이언트에 보내는 내 상태
-- 장비 창의 능력치 표(2026-10-14 — 사용자: "장비 탭에 … 현재 스텟, 공격력 등 여러 수치가 다 출력되어야하고 크리티컬 확률, 크리티컬 데미지 이런것도 다 나와야합니다").
--  서버가 피해 · 맞는 피해를 셈하는 바로 그 값들이다(지금 걸린 버프 · 패시브 · 리퍼의 영혼까지):
--  (2026-10-14의 꼴 — 아래 2026-10-15 줄이 지금의 것) atk = 100% 한 타의 피해 { 작게, 크게 }(전투력 x 영혼 x 버프 x 패시브 x 피해 숫자의 배율 · 흩어짐 ±spread% — 메이플의 스탯 공격력. 사냥기 · 보스기가 맞는 상대에게는 +targetBonus%, 치명타는 그 위에 곱한다)
--  crit = 치명타 확률(%) · critDmg = 치명타 피해(%) · dmg = 주는 피해(버프 · 영혼 +%) · final = 최종 피해(패시브 +%) · haste = 공격 속도(+%)
--  cut = 받는 피해가 줄어드는 몫(버프 · 패시브 %) · guard = 방어구가 줄여 주는 피해(%, 내 레벨의 몬스터에게) · run · jump = 이동 속도 · 점프력(%)
--  2026-10-15 스펙을 다시 짜며: atk = 스탯 공격력 { 작게, 크게 }(지금 걸린 버프 · 영혼까지 — 흩어짐 ±spread%) · attack = 공격력(무기 x 공격력%) · def = 방어력 ·
--   stats = 힘 · 민첩 · 지능 · 운 · 체력(처음 4 + 찍은 점수 + 장비의 올스탯) · gearStat = 장비의 올스탯 · dmg = 데미지 % · final = 최종 데미지 % ·
--   cut = 받는 피해 감소 %(방어력 · 버프 · 패시브 · 무니의 지키는 마음 — 내 레벨의 몬스터에게 맞을 때. 피하기는 넣지 않는다)
function Hero.sheet(h, spec: any?)
	local sp = spec or Hero.spec(h)
	local attack = sp.atk * (1 + Passives.atkPct(h)) * Kit.attack(h)
	local dmg = Buffs.dmg(h)
	local final = Passives.finalMul(h)
	local base = N.statAtk(sp.main, sp.sub, attack) * dmg * final * (h.dmgBoost or 1) * RULES.dmgScale
	local chance, mul = Passives.crit(h, false)
	local run, jump = Kit.move(h)
	local guard = Items.cut(Bag.worn(h), h.level)
	return {
		atk = { math.floor(base * (1 - RULES.spread / 100) + 0.5), math.floor(base * (1 + RULES.spread / 100) + 0.5) },
		attack = math.floor(attack + 0.5),
		def = sp.def,
		stats = sp.stats,
		gearStat = sp.gearStat,
		crit = chance,
		critDmg = mul * 100,
		dmg = (dmg - 1) * 100,
		final = (final - 1) * 100,
		haste = (Buffs.haste(h) - 1) * 100,
		cut = (1 - (1 - guard / 100) * Buffs.cut(h) * Passives.cut(h, false) * Kit.cut(h, false)) * 100,
		guard = guard,
		run = run * 100,
		jump = jump * 100,
	}
end

function Hero.view(h)
	local sp = Hero.spec(h) -- 스펙은 한 번만 셈한다(전투력 · 상세의 재료 · 능력치 표가 같이 쓴다)
	return {
		cine = Hero.cineList(h), -- 본 퀘스트 연출(화면이 다시 틀지 않게)
		class = h.class,
		look = Dye.clean(h.look), -- 무기 · 로브 색(내 캐릭터의 그림 · 염색 창)
		level = h.level,
		xp = h.xp,
		need = N.xpNeed(h.level),
		hp = h.hp,
		maxHp = h.maxHp,
		money = h.money,
		potions = Hero.potions(h), -- 가방에 든 물약의 수(모든 단의 합 — 확인용. 화면의 숫자는 가방에서 아이템마다 센다)
		ap = h.ap,
		stats = h.stats,
		sp = h.sp,
		job = h.job, -- 지금의 차수(스킬 창의 탭이 열린다)
		resets = h.resets or 0, -- 공짜로 스킬을 되돌릴 수 있는 횟수(스킬 창의 「초기화」 단추)
		forged = h.forged == true, -- 강화를 해 본 적이 있는가(아니면 강화 창이 「첫 강화」를 알린다)
		sps = { math.max(0, Hero.spLeft(h, 1)), math.max(0, Hero.spLeft(h, 2)), math.max(0, Hero.spLeft(h, 3)), math.max(0, Hero.spLeft(h, 4)) }, -- 차수마다 남은 스킬 포인트
		skills = h.skills,
		power = Hero.power(h, sp),
		spec = Hero.specView(h, sp), -- 아이템 상세의 「장착하면 전투력 +n」을 셈하는 재료(2026-10-15)
		sheet = Hero.sheet(h, sp), -- 장비 창의 능력치 표(위의 Hero.sheet)
		keys = h.keys,
		slots = h.slots,
		tslots = h.tslots,
		tpages = h.tpages, -- 폰 단추의 2쪽부터(2026-11-25 — 화면이 Quick.merge로 1쪽 위에 얹어 그린다)
		seqs = h.seqs, -- 시퀀스(2026-10-30 — 시퀀스 창 · 퀵슬롯에서 쓴다)
		kit = Kit.view(h), -- 사출기를 켰는가 · 영혼 · 열기(화면의 버프 자리 · 칸의 켜진 표시)
		run = (Kit.move(h)), -- 걸음의 배수(날랜 몸 · 뜨거운 피) — 화면이 그 빠르기로 걷는다
		jump = select(2, Kit.move(h)), -- 뛰는 힘의 배수
		alive = h.alive,
		weak = math.ceil(h.weak),
		expLeft = math.ceil(h.expLeft or 0), -- 경험치 쿠폰의 남은 시간(오른쪽 위 버프 줄)
		dropLeft = math.ceil(h.dropLeft or 0), -- 드롭률 쿠폰의 남은 시간(2026-10-27)
		awakeLock = h.awakeLock ~= nil, -- 보스와의 싸움에서 각성기를 썼다(그 싸움이 끝날 때까지 칸이 잠긴다 — 2026-11-14 sim/awaken.luau)
		passes = h.passOwn or {}, -- 가진 영구 게임 패스 { [상품] = true }(버프 줄 끝의 「영구」 — 2026-10-22 · 서버가 계정의 것을 물어 얹는다: CashServer.applyPasses)
	}
end

return Hero
