-- 「달의 계승자」 — 주간 보스(레이드)의 설계 DPS: 4인 파티가 딜 손실 없이 낼 수 있는 초당 피해를 진짜 서버의 셈으로 잰다(2026-10-27).
--  사용자: "설계를 4인 레이드로 잡았으면 그 레이드 시간이 15분이면 그 레벨에 맞는 전직 차수 스킬 dps 랑 평균 장비 수준 계산하고 4인파티 버프 중첩같은거 계산해서
--   4인이 낼수있는 dps 를 뽑아두고 15분 레이드라면 최대 출력 dps 일때 즉, 딜로스 없이 뽑을수 있는 dps 일때 12분정도 여유클이 나오고 15분이면 3분 여유가 있으면
--   조금 딜로스있는 파티도 클리어가 되는구조로 짜야하는거야"
--  재는 법(설계의 셈은 공방 js/lune/design/weekboss.js의 RAIDDPS — 기준을 바꾸면 거기와 여기를 같이 고친다):
--   · 캐릭터 = 그 난이도의 입장 레벨(노말 Lv.50 = 2차 · 하드 Lv.70 = 3차) · 능력치와 스킬 포인트는 게임의 「추천대로 찍기」(Hero.autoStat · autoSkill)
--   · 장비 = 그 레벨의 사냥 장비(무기 + 방어구 넷) · 성능 「보통」 · 별은 RAIDDPS.gear의 것(설계 numbers.js LOADOUTS의 본보기 차림)
--   · 돌리기 = 딜 손실이 없는 손: 사출기 켜기 · 버프는 끊기지 않게 다시 걸기 · 설치 · 소환 · 따로 쓰는 공격기는 다시 쓰기가 돌면 바로 · 남는 시간은 가장 센 보스기.
--     기술의 구간은 화면이 하듯 보낸다(서버가 빈 방에서 재 보는 Caster:dryCast의 법 그대로 — 모으는 기술은 끝까지 모으고, 누르고 있는 기술은 짧게 · 길게 둘 다 재서 센 쪽).
--     보스는 사람을 치지 못하게 막고(맞아서 끊기는 손실이 없다) 사람은 기술마다 보스에게 붙어 선다(움직이는 손실이 없다).
--     보스의 체력은 재는 동안 51%로 붙잡아 둔다(싸움 내내의 평균 50% 근처 · 절반의 변신이 일어나지 않게)
--   · 파티 = 서로 다른 직업 넷(다섯 직업이라 다섯 벌) — 파티 버프(무니의 달의 숨결 = 같은 맵 모두의 공격 속도 · 액시온의 달의 함성 …)가 겹친다
--  늘 보는 것: 기록해 둔 측정값(weekboss.js RAIDDPS.measured)으로 지금의 체력이면 몇 초에 깨는가(첫 보스의 체력은 사용자의 수 — 2026-10-27). 진짜로 재는 것은 LUNE_RAID=1일 때만(2분쯤):
--   LUNE_RAID=1 python tools/test/run.py 104_lune_raid_dps → [RAID] 줄 · 맨 아래의 검사: 가장 약한 직업 조합도 최대 출력이면 제한 시간 안에 깬다.
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
if RAID_ENH then -- (LUNE_RAID_ENH — 살라맨더 강화판의 x에 곱한다: 그 몫을 따로 잴 때 · 0이면 패시브의 enh도 0 · 2026-11-04)
	local x = COMBAT.kit.salamander.core.enh.x
	for i, v in x do
		x[i] = v * RAID_ENH
	end
	for _, id in { "sl_vent", "sl_furnace", "sl_sun" } do
		local fx = COMBAT.passive[id].fx
		fx.enh = (fx.enh or 0) * RAID_ENH
	end
end
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local TICK = 1 / 60

local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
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
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
World.start()
-- (S803 재기: LUNE_RAID_RATE="rv_kill=0.6,rv_step=0.6" = 그 스킬의 설계 rate에 곱한다 · LUNE_RAID_NOKILLCUT=1 = 섬영이 1타를 끊지 않는 판)
if RAID_RATE then
	for id, k in string.gmatch(RAID_RATE, "([%w_]+)=([%d%.]+)") do
		COMBAT.cast[id].rate *= tonumber(k)
	end
end
if RAID_NOKILLCUT then
	Kitset.skill("rv_kill").segs[1].cutBy = nil
end

-- 잘하는 손의 몫 세기(2026-11-07): 보스에게 들어간 피해를 그 피해를 낸 서버의 기술 판(Caster의 ctx)에 붙인다 — 늦게 터지는 타 · 날아가는 것 · 덧불도 제 판으로.
--  판이 처음 맞힌 때 열려 있던 기록(손이 누른 기술 · 그때의 상태)이 그 판의 주인이다 · 판이 없는 것(설치 · 소환 · 사출기 · 1차)은 「other」(고르는 데 쓰지 않는다)
local ATTR = { hand = nil :: any, ctx = nil :: any }
local NOTE = setmetatable({}, { __mode = "k" }) -- (LUNE_RAID_STEP) 사람마다 · 이름표마다 { 월식 동안, 밖 } — 아래 Room.strike
do
	local cStrike, rStrike = Caster.strike, Room.strike
	Caster.strike = function(self, a, ...)
		local prev = ATTR.ctx
		ATTR.ctx = a and a.ctx
		local r = cStrike(self, a, ...)
		ATTR.ctx = prev
		return r
	end
	Room.strike = function(self, hero, mob, dmg, ...)
		local dead, dealt = rStrike(self, hero, mob, dmg, ...)
		if RAID_STEP and mob.def and mob.def.boss and (dealt or 0) > 0 then
			-- (섬영 연타를 잴 때 — 2026-12-18 S802b) 게임의 보스 기록과 같은 이름표(room.noteSkill)로 따로 센다: 표식이 터진 것은 그 표식을 남긴 스킬(gemKey)에 · 월식 동안 / 밖을 나눠
			local nk = self.noteSkill or "?"
			if nk == "rv_mark" then
				nk = "표식<" .. tostring(self.gemKey) .. ">"
			end
			local note = NOTE[hero] or {}
			NOTE[hero] = note
			local row = note[nk] or { 0, 0 }
			row[if hero.buffs.rv_eclipse then 1 else 2] += dealt
			note[nk] = row
		end
		local hd = ATTR.hand
		if hd and hero == hd.h and mob.def and mob.def.boss and (dealt or 0) > 0 then
			local ctx = ATTR.ctx
			local key = "other"
			if ctx then
				if ctx.__rec == nil then
					ctx.__rec = if hd.rec then hd.rec.id .. "|" .. hd.rec.st else "other"
					if ctx.enh and ctx.enh > 1 then
						hd.enhN += 1
						hd.enhSum += ctx.enh
					end
				end
				key = ctx.__rec
			end
			hd.by[key] = (hd.by[key] or 0) + dealt
			local stNow = hd:state()
			hd.bySt[stNow] = (hd.bySt[stNow] or 0) + dealt
			if key == "other" then
				hd.otherSt[stNow] = (hd.otherSt[stNow] or 0) + dealt
			end
		end
		return dead, dealt
	end
end

if RAID_ECRIT then
	-- (LUNE_RAID_ECRIT — 2026-12-12: every hit takes the crit EXPECTATION (1 + chance x (mul - 1)) instead of a roll, so short windows (the first 10-30 s,
	--  where a few awakening hits decide the number) do not swing with luck. A sure crit (riven's 흘리기) keeps its full multiplier. Hero.power reads the same expectation)
	local rawCrit = Passives.crit
	Passives.crit = function(h, marked, now, noBuff)
		local chance, mul, sure = rawCrit(h, marked, now, noBuff)
		if sure then
			return chance, mul, sure
		end
		local p = math.clamp(chance, 0, 100) / 100
		return 100, 1 + p * (mul - 1), sure
	end
end

local B = Weekly.boss("shadowarcher")
if RAID_LV then
	-- (LUNE_RAID_LV — 새 보스의 체력을 볼 때: 그 입장 레벨 + 2의 보스로 · 재는 동안 쓰러지지 않게 체력을 아주 크게 — 2026-10-29 용암 거인)
	for _, mode in { "normal", "hard" } do
		local m = table.clone(B[mode])
		m.lv, m.hp = RAID_BOSSLV or (RAID_LV[mode] + 2), 1e6 -- (LUNE_RAID_BOSSLV — 그 레벨의 보스로: 2026-11-03 Lv.150 용암 거인)
		if RAID_SHARE and RAID_LV[mode] < m.need then
			m.need = RAID_LV[mode] -- (LUNE_RAID_SHARE로 1차(Lv.1 ~ 29)의 스킬 몫을 잴 때만 — 들어가는 레벨을 그 레벨로 낮춘다 · 2026-12-16 S792 룬)
		end
		B[mode] = m
		local wk = COMBAT.mobs[B.id].story.week -- (방의 보스는 이 표에서 레벨 · 체력을 읽는다 — sim/room.luau)
		local w2 = table.clone(wk[mode])
		w2.lv, w2.hp = m.lv, m.hp
		wk[mode] = w2
	end
end
local RAID = Weekly.DATA.raid -- 설계의 기준(weekboss.js RAIDDPS)
expect(RAID ~= nil, "설계의 기준(RAIDDPS)이 게임에 들어와 있다")

-- 기록해 둔 측정값(RAIDDPS.measured의 평균)으로 지금의 체력이면 최대 출력 4인 파티가 몇 초에 깨는가를 적는다 — 늘 본다.
--  2026-10-27 사용자: "625118에다가 하드는 더높게 해서 만들어 이거 첫보스니까 패턴은 악랄하게 피는 적게" — 첫 보스의 체력은 사용자의 수라 12분에 맞추지 않는다(견주는 값만 적는다).
--  진짜로 재는 것은 LUNE_RAID=1일 때만(2분쯤 걸린다)
local FIT = COMBAT.rules.dmgScale * (1 + COMBAT.rules.targetBonus / 100)
for _, mode in { "normal", "hard" } do
	local m0 = B[mode]
	expect((RAID.avg[mode] or 0) > 0, mode .. ": 4인 최대 출력이 기록돼 있다")
	local hp = N.mobHp(m0.lv) * m0.hp * FIT
	print(("[RAID] %s 체력 %d(%s배) — 기록한 4인 최대 출력(초당 %d)이면 %.0f초 · %d분이 되는 배수 = %.0f"):format(
		mode, math.floor(hp + 0.5), tostring(m0.hp), RAID.avg[mode], hp / RAID.avg[mode], RAID.target / 60, RAID.avg[mode] * RAID.target / (N.mobHp(m0.lv) * FIT)))
end
expect(RAID_LV ~= nil or B.hard.hp * N.mobHp(B.hard.lv) > B.normal.hp * N.mobHp(B.normal.lv), "하드의 체력이 노말보다 많다(LUNE_RAID_LV로 잴 때는 둘 다 같은 체력이라 보지 않는다)")
if not RAID_FULL then
	print("[RAID] 재는 것은 건너뜀(LUNE_RAID=1이면 4인 최대 출력을 진짜로 잰다 — 2분쯤)")
	return
end

-- ---------- 캐릭터 ----------
local uid = 10400
local function make(class: string, level: number, star)
	uid += 1
	local name = "레이드" .. uid
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	if CLASSES.classes[class].hidden then -- 숨김 직업(궁수 — 가제: S845)은 관리자만 만든다 → 이 시험의 사람을 관리자로
		req("ServerScriptService/server/lune/modules/admin").IDS[uid] = "test"
	end
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, class)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	local h = s.hero
	Hero.setLevel(h, level, Hero.jobAt(level))
	Hero.autoStat(h)
	Hero.autoSkill(h)
	if RAID_MAXSKILL then
		-- (LUNE_RAID_MAXSKILL — 「스킬 전부 찍었다」: 그 차수까지의 모든 스킬을 마스터로 · 2026-11-03 사용자 "스킬 전부 찍었다는 가정하에")
		for _, t in CLASSES.classes[h.class].tiers do
			if t.job <= h.job then
				for _, sk in t.skills do
					h.skills[sk.id] = sk.max
				end
			end
		end
	end
	if RAID_GEM then
		-- (LUNE_RAID_GEM - 2026-12-22 S833: 그 차수의 점유율이 높은 스킬부터 칸 수만큼 그 레벨의 룬을 낀다 · skip의 스킬은 뺀다)
		local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
		local per = Gem.D.share[h.class]
		local share = per and per[math.clamp(h.job, 1, #per)] or {}
		local ids = {}
		for id in share do
			if not RAID_GEM.skip[id] then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(a, b)
			return if share[a] ~= share[b] then share[a] > share[b] else a < b
		end)
		local aw = CLASSES.classes[h.class].awaken
		if RAID_AWAKEN and aw and Gem.fits(h.class, aw.id) and not RAID_GEM.skip[aw.id] then
			table.insert(ids, 1, aw.id) -- (the awakening's own rune first: it is used in every measured fight)
		end
		for i = 1, math.min(#ids, Gem.SLOTS) do
			h.gems[i] = Gem.make(h.class, ids[i], RAID_GEM.lv)
		end
		Gem.refresh(h)
	end
	if RAID_AWAKEN then
		-- (LUNE_RAID_AWAKEN - 2026-11-20: the awakening is learned; the hand uses it once inside the measured window, under a burst buff)
		local aw = CLASSES.classes[h.class].awaken
		if aw then
			h.skills[aw.id] = 1
		end
	end
	h.quests[B.quest] = { done = true, c = {} }
	local stage = Items.stageOf(level)
	for _, slot in Items.data.GEAR do
		local it = Items.make(slot, stage, Items.data.NORMAL, class)
		it.star = if slot == "weapon" then star.weapon else star.armor
		h.equip[slot] = it
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	return p, s
end

-- ---------- 스킬의 갈래 ----------
--  instant = 누르면 바로(사출기 · 버프 · 바로 놓이는 설치/소환) · cast = 2~4차의 쓰는 스킬 · first = 1차의 길로 쓰는 것(동작이 있는 설치)
local function kindOf(h, id: string): string?
	if Kit.isToggle(h, id) then
		return "toggle"
	elseif Buffs.instant(id) then
		return "buff"
	elseif COMBAT.placed[id] and COMBAT.placed[id].cast == "instant" then
		return "place"
	elseif COMBAT.cast[id] then
		return "cast"
	elseif COMBAT.skills[id] then
		return "first"
	end
	return nil
end

-- 그 캐릭터가 보스에게 쓰는 것들: 버프 · 사출기 · 설치 · 소환 · 다시 쓰기가 있는 공격기 + 남는 시간을 채우는 보스기 하나
local function kitOf(h)
	local plan = { buffs = {}, places = {}, firsts = {}, attacks = {}, filler = nil, toggle = nil }
	local bestJob = -1
	for id, lv in h.skills do
		if lv < 1 or (RAID_SKIP and RAID_SKIP[id]) then
			continue -- (LUNE_RAID_SKIP — the default hand never uses these either: compare a cycle without a skill, 2026-12-01)
		end
		local k = kindOf(h, id)
		if k == "toggle" then
			plan.toggle = id
		elseif k == "buff" then
			table.insert(plan.buffs, id)
		elseif k == "place" then
			table.insert(plan.places, id)
		elseif k == "first" then
			local def = COMBAT.skills[id]
			if def.type == "install" then
				table.insert(plan.firsts, id)
			elseif def.type == "boss" and def.job > bestJob then
				bestJob, plan.filler = def.job, id
			end
		elseif k == "cast" then
			local def = COMBAT.cast[id]
			if def.type == "boss" and def.job > bestJob then
				bestJob, plan.filler = def.job, id
			elseif (def.type == "attack" or def.type == "nuke" or (RAID_BIND and def.type == "bind")) and def.cd > 0 then -- (LUNE_RAID_BIND=1 — 묶기 스킬도 쿨타임마다: S837부터 한 타를 친다 · 기본 손(딜 기준)은 쓰지 않는다)
				table.insert(plan.attacks, id)
			elseif def.type == "awaken" then
				plan.awaken = id
			end
		end
	end
	-- 보스기가 따로 없는 직업(궁수 — 숨김 · 가제: 2026-12-23 S845 사용자 "한스킬만 계속쓰는데 … 점점 강화"): 남는 시간은 처음부터 받는 평타(다시 쓰기가 없는 1차의 공격기)로 채운다
	if not plan.filler then
		for id, lv in h.skills do
			local def = COMBAT.cast[id]
			if lv >= 1 and def and def.type == "attack" and def.job == 1 and def.cd == 0 then
				plan.filler = id
			end
		end
	end
	for _, list in { plan.buffs, plan.places, plan.firsts, plan.attacks } do
		table.sort(list)
	end
	-- 살라맨더의 연환(2026-11-30 — 「직전에 센 기술과 다른」 기술을 맞혀야 단이 오른다): 보스기와 번갈아 쓸 짝 기술 하나 —
	--  연환의 기술 가운데 배웠고 다시 쓰기가 없는 2~4차의 것 · 잇기로 줄어든 시간(마지막 구간의 타가 나간 때까지)으로 쳐서 초당 몫(rate x 쓰는 시간 x real / 줄어든 시간)이 가장 큰 것
	if h.class == "salamander" and plan.filler then
		local best = -1
		for _, id in COMBAT.kit.salamander.core.chain.ids do
			local def = COMBAT.cast[id]
			if def and id ~= plan.filler and (h.skills[id] or 0) >= 1 and def.cd == 0 then
				local prof, segs = Caster.profile(id, 0), Kitset.skill(id).segs
				local lastS, lastEv = segs[#segs], -1
				for _, e in lastS.evs or {} do
					lastEv = math.max(lastEv, e[1])
				end
				local tail = if lastEv >= 0 then math.max(0, Caster.segTime(h.class, lastS) - (lastEv - (lastS.from or 0)) / (lastS.fps or 14)) else 0
				local score = def.rate * prof.time * (def.real or 1) / math.max(0.1, prof.time - tail)
				if score > best then
					best, plan.partner = score, id
				end
			end
		end
	end
	return plan
end

-- ---------- 방 ----------
local function bossIn(key: string)
	local room = World.room(key)
	for _, m in room.bosses do
		if m.kind == B.id then
			return m, room
		end
	end
	return nil, room
end

-- ---------- 한 사람의 손(딜 손실이 없는) ----------
--  hold = 누르고 있는 구간을 얼마나: "min"(가장 짧게) · "max"(가장 길게)
local Hand = {}
Hand.__index = Hand
function Hand.new(p, s, hold: string)
	local self = setmetatable({ p = p, s = s, h = s.hero, plan = kitOf(s.hero), hold = hold, act = nil, last = {}, uses = {}, stats = {}, rec = nil, total = 0, by = {}, enhN = 0, enhSum = 0, stT = {}, bySt = {}, otherSt = {}, gs = {}, after = { s = 0, n = 0 }, g0 = { s = 0, n = 0 }, fPhases = 0 }, Hand)
	return self
end

-- ---------- 잘하는 사람의 손(LUNE_RAID_EXPERT=1 — 2026-11-07 사용자: "사신화 가동률이랑 사냥 3차기로 하면 게이지 제일많이 차는거랑 백귀야행광클하면서 dps 뽑아내는거 생각해야해
--   그리고 살라맨더 열기 최대충전일때만 효과들어가는 패시브도 생각해야하고 … 무슨 이상한 시험 돌려가지고 정확하지도 않은 수치 받는게 아니고") ----------
--  기술마다 · 상태마다(리퍼: 사신화 중 F · 살라맨더: 강화판 E) 실제로 들어간 피해 ÷ 그 기술을 쓴 시간(다음 기술을 누를 때까지)을 재어 두고, 쓸 수 있는 것 가운데 가장 센 것을 고른다(처음 보는 것은 한 번씩 써 본다).
--  리퍼: 사신화가 아니고 게이지가 덜 찼으면 게이지가 가장 빨리 차는 것(맞힌 판마다 — 영혼 수확은 더 · 빨리 끝나는 기술일수록 초당 더) → 가득 차면 사신화(버프처럼 바로) → 사신화 동안은 다시 쓰기가 없는 기술(백귀야행 …)을 쉬지 않고.
--  살라맨더: 열기가 가득하면(또는 폭주) 강화판으로 가장 센 것 · 아니면 (그 기술의 피해 + 강화판 한 번의 덤 ÷ 3) ÷ 시간이 가장 큰 것(열기는 맞힌 판마다 34 — 세 판이면 가득).
function Hand:castable(now: number)
	local h, out = self.h, {}
	for id, lv in h.skills do
		if lv < 1 or (RAID_SKIP and RAID_SKIP[id]) then
			continue -- (LUNE_RAID_SKIP — 쓰지 않는 손과 견준다)
		end
		local def = COMBAT.cast[id] or COMBAT.skills[id]
		local k = kindOf(h, id)
		if not def or (k ~= "cast" and k ~= "first") then
			continue
		end
		if def.type ~= "mob" and def.type ~= "boss" and def.type ~= "attack" and def.type ~= "nuke" and not (RAID_BIND and def.type == "bind") then
			continue
		end
		local ready = if k == "first" then not (self.s.cds and self.s.cds[id] and now < self.s.cds[id]) else (h.cds[id] or 0) <= now or Kit.noCd(h, def.type) -- (잘하는 손 — 사신 각성: 어디서나 2026-11-10)
		if ready then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end
function Hand:state(): string
	local h = self.h
	if h.class == "reaper" then
		return if Kit.formed(h) then "F" else "N"
	elseif h.class == "salamander" then
		local full = h.kit.heat >= COMBAT.kit.salamander.core.max or (h.buffs and h.buffs.sl_overheat ~= nil)
		return if full then "E" else "N"
	end
	return "N"
end
function Hand:dmgOf(key: string): number
	return self.by[key] or 0
end
function Hand:rate(id: string, st: string): number?
	local r = self.stats[id .. "|" .. st]
	return if r and r.t > 0 then self:dmgOf(id .. "|" .. st) / r.t else nil
end
function Hand:timeOf(id: string, st: string): number
	local r = self.stats[id .. "|" .. st] or self.stats[id .. "|N"]
	if r and r.n > 0 then
		return r.t / r.n
	end
	local ok, pr = pcall(Caster.profile, id, 0)
	return if ok and pr then math.max(0.2, pr.time / Buffs.haste(self.h)) else 0.6
end
-- 기술 하나를 시작했다: 앞의 것을 닫고(들어간 피해 · 걸린 시간) 이것을 연다
function Hand:mark(id: string?, now: number)
	local r = self.rec
	if r then
		local key = r.id .. "|" .. r.st
		local x = self.stats[key] or { d = 0, t = 0, n = 0 }
		x.t += math.max(1e-3, now - r.t0)
		x.n += 1
		self.stats[key] = x
		self.stT[r.st] = (self.stT[r.st] or 0) + math.max(1e-3, now - r.t0)
		-- 게이지(리퍼) · 열기(살라맨더)의 표본: 그 판이 채운 만큼(가득 차기 전의 것만) · 사신화가 끝난 뒤의 게이지 · 강화판을 쓴 뒤의 열기
		local st, kv = self:state(), self:kitVal()
		if r.st == "N" and st == "N" and kv < self:kitMax() and kv >= r.k0 then
			local q = self.gs[r.id] or { s = 0, n = 0 }
			q.s += kv - r.k0
			q.n += 1
			self.gs[r.id] = q
		elseif r.st == "N" and st == "F" then
			self.fPhases += 1
		elseif r.st == "F" and st == "N" then
			self.g0.s += kv
			self.g0.n += 1
		elseif r.st == "E" and st == "N" then
			self.after.s += kv
			self.after.n += 1
		end
	end
	self.rec = if id then { id = id, st = self:state(), d0 = self.total, t0 = now, k0 = self:kitVal() } else nil
end
function Hand:kitVal(): number
	local h = self.h
	return if h.class == "reaper" then (h.kit.gauge or 0) elseif h.class == "salamander" then (h.kit.heat or 0) else 0
end
function Hand:kitMax(): number
	local h = self.h
	return if h.class == "reaper" then Kit.gaugeMax(h) elseif h.class == "salamander" then COMBAT.kit.salamander.core.max else math.huge
end
-- 한 바퀴의 초당 피해(다시 쓰기가 없는 기술 id로 게이지 · 열기를 채울 때 — 잰 것으로):
--  리퍼 = (사신화 동안의 초당 피해 x 사신화 한 번의 길이 + 채우는 동안(판 수 = 채울 몫 ÷ 그 판의 게이지) x (그 판의 피해 + 판이 없는 피해)) ÷ (사신화 + 채우는 시간)
--  살라맨더 = (강화판 한 번(가장 센 것) + 채우는 판 수(= (가득 - 강화판 뒤의 열기) ÷ 그 판의 열기를 올림) x 그 판) ÷ 그 시간 — 판이 없는 피해는 상태마다 초당으로 더한다
function Hand:cycleR(id: string): number?
	local h = self.h
	local n, q = self.stats[id .. "|N"], self.gs[id]
	if not n or n.n == 0 or not q or q.n == 0 or q.s <= 0 then
		return nil
	end
	local d, t, g = self:dmgOf(id .. "|N") / n.n, n.t / n.n, q.s / q.n
	local tN = self.stT.N or 0
	local oN = if tN > 0 then (self.otherSt.N or 0) / tN else 0
	if h.class == "reaper" then
		local tF = self.stT.F or 0
		if self.fPhases < 1 or tF <= 0 then
			return nil
		end
		local TF, rF = tF / self.fPhases, (self.bySt.F or 0) / tF
		local need = math.max(1, self:kitMax() - (if self.g0.n > 0 then self.g0.s / self.g0.n else 0))
		local m = need / g
		return (rF * TF + m * (d + oN * t)) / (TF + m * t)
	elseif h.class == "salamander" then
		local tE = self.stT.E or 0
		local oE = if tE > 0 then (self.otherSt.E or 0) / tE else 0
		local dE, eT = nil, nil
		for key, x in self.stats do
			local eid, st = string.match(key, "^(.-)|(%a)$")
			local def = eid and COMBAT.cast[eid]
			if st == "E" and def and (def.type == "mob" or def.type == "boss") and (def.cd or 0) == 0 and x.n > 0 then
				local de, te = self:dmgOf(key) / x.n, x.t / x.n
				if not dE or de / te > dE / eT then
					dE, eT = de, te
				end
			end
		end
		if not dE or self.after.n == 0 then
			return nil
		end
		local k = math.max(1, math.ceil((self:kitMax() - self.after.s / self.after.n) / g - 1e-6))
		return (dE + oE * eT + k * (d + oN * t)) / (eT + k * t)
	end
	return nil
end
function Hand:bestCycle(list): (string?, number)
	local cyc, cv = nil, -1
	for _, id in list do
		local def = COMBAT.cast[id]
		local R = if def and (def.cd or 0) == 0 then self:cycleR(id) else nil
		if R and R > cv then
			cyc, cv = id, R
		end
	end
	if RAID_FILL and table.find(list, RAID_FILL) then
		local x = self.stats[RAID_FILL .. "|N"]
		if x and x.n >= 3 then
			cyc, cv = RAID_FILL, self:cycleR(RAID_FILL) or cv
		end
	end
	return cyc, cv
end
function Hand:expertPick(now: number): string?
	local h = self.h
	local list = self:castable(now)
	if #list == 0 then
		return nil
	end
	local st = self:state()
	-- (LUNE_RAID_FSPAM: 사신화 동안 이것만 난사 — 큰 기술(nuke · 사신 강림)은 돌면 먼저 · 2026-11-09 사용자 "그림자흡혈로 사신화 가동률을 높이고 사신화에서 백귀야행 난사하는게 가장 높은 dps")
	if RAID_FSPAM and st == "F" and table.find(list, RAID_FSPAM) then
		for _, id in list do
			local def = COMBAT.cast[id]
			if def and def.type == "nuke" then
				return id
			end
		end
		return RAID_FSPAM
	end
	-- 처음 보는 것(이 상태에서)은 한 번씩 · 다시 쓰기가 없는 것은 세 번(한 번은 치명타 하나로 흔들린다 — 채우는 기술을 고르는 데 쓴다)
	for _, id in list do
		local x = self.stats[id .. "|" .. st]
		local def = COMBAT.cast[id]
		if not x or (x.n < 3 and def and (def.cd or 0) == 0) then
			return id
		end
	end
	if h.class == "reaper" and st == "N" and Kit.level(h, "core") > 0 and (h.kit.gauge or 0) < Kit.gaugeMax(h) then
		local G = COMBAT.kit.reaper.core.gauge
		local cyc, cv = self:bestCycle(list)
		if cyc then
			-- 다시 쓰기가 있는 것: 사신화에서 더 세면 아껴 둔다 · 아니면 한 바퀴보다 세면 쓴다
			for _, id in list do
				local def = COMBAT.cast[id]
				if def and (def.cd or 0) > 0 then
					local xn, xf = self.stats[id .. "|N"], self.stats[id .. "|F"]
					local dn = if xn and xn.n > 0 then self:dmgOf(id .. "|N") / xn.n else 0
					local df = if xf and xf.n > 0 then self:dmgOf(id .. "|F") / xf.n else 0
					if xn and xn.n > 0 and df <= dn and dn / (xn.t / xn.n) > cv then
						return id
					end
				end
			end
			return cyc
		end
		local best, bv = nil, -1
		for _, id in list do
			local v = (if id == "rp_reap" then G.reap else G.hit) / self:timeOf(id, st) + (self:rate(id, st) or 0) * 1e-9
			if v > bv then
				best, bv = id, v
			end
		end
		return best
	end
	if h.class == "salamander" and st == "N" then
		local cyc, cv = self:bestCycle(list)
		if cyc then
			-- 다시 쓰기가 있는 것(화룡 승천 · 화산권 …)은 강화판이 없으니 한 바퀴보다 세면 바로
			for _, id in list do
				local def = COMBAT.cast[id]
				if def and (def.cd or 0) > 0 then
					local x = self.stats[id .. "|N"]
					if x and x.n > 0 and self:dmgOf(id .. "|N") / x.t > cv then
						return id
					end
				end
			end
			return cyc
		end
		-- 강화판 한 번의 덤: 강화판으로 가장 센 것의 (강화 피해 - 보통 피해)
		local bonus = 0
		for _, id in list do
			local e, n = self.stats[id .. "|E"], self.stats[id .. "|N"]
			if e and n and e.n > 0 and n.n > 0 then
				bonus = math.max(bonus, self:dmgOf(id .. "|E") / e.n - self:dmgOf(id .. "|N") / n.n)
			end
		end
		local best, bv = nil, -1
		for _, id in list do
			local n = self.stats[id .. "|N"]
			local v = if n and n.n > 0 then (self:dmgOf(id .. "|N") / n.n + bonus / 3) / (n.t / n.n) else 0
			if v > bv then
				best, bv = id, v
			end
		end
		return best
	end
	local best, bv = nil, -1
	for _, id in list do
		local v = self:rate(id, st) or 0
		if v > bv then
			best, bv = id, v
		end
	end
	return best
end
function Hand:stand(m, at: number)
	local s, h = self.s, self.h
	s.trust, s.stale = true, nil
	h.x, h.y, h.dir = m.x - at, m.y, 1
end
function Hand:send(id: string, seg: number)
	-- the facing the screen would send: the hero's own facing at that moment (stand() turns it to the boss before a skill starts; a later segment keeps what the skill itself
	--  turned it to). 2026-12-01: this sent a constant 1, so after riven's rv_kill blinked behind the boss the finisher segment was aimed away and always missed
	--  (the real client sends state.dir - client/lune/boot.luau). LUNE_RAID_DIR1=1 = the old constant, to compare
	handlers.Skill(self.p, id, seg, self.h.x, self.h.y, if RAID_DIR1 then 1 else (self.h.dir or 1))
end
function Hand:count(id: string)
	self.uses[id] = (self.uses[id] or 0) + 1
	if RAID_STEP then
		local k = id .. (if self.h.buffs.rv_eclipse then "@월식" else "@월식밖")
		self.uses[k] = (self.uses[k] or 0) + 1
	end
end
-- 섬영 연타(LUNE_RAID_STEP)가 지금 섬영을 맡는가 — 맡지 않는 때는 표준 손(제 쿨타임마다 한 번)이 쓴다
function Hand:stepMode(): boolean
	local ecl = self.h.buffs.rv_eclipse ~= nil
	return if RAID_STEPMODE == "ecl" then ecl elseif RAID_STEPMODE == "out" then not ecl elseif RAID_STEPMODE == "none" then false else true
end
function Hand:stepSpam(now: number): boolean
	if not self:stepMode() then
		return false
	end
	return RAID_STEPMODE == "all" or not (self.act and self.act.id == self.plan.awaken)
end
-- 바로 쓰는 것들(시간을 쓰지 않는다): 사출기 · 버프 · 바로 놓이는 설치/소환
function Hand:instants(m, now: number)
	local h, plan = self.h, self.plan
	-- (LUNE_RAID_STEP — 2026-12-18 사용자 「섬영난타」): 리븐의 섬영을 서버가 쓸 수 있다고 하는 때마다(쿨타임이 돌아온 때 · 월식) RAID_STEP초에 한 번까지 — 다른 스킬 중에도(anytime).
	--  화면(client boot.luau)은 누르면 쿨타임을 0.5초 이상으로 잡고, 서버가 쿨타임을 되돌리면 「Cool」로 바로 푼다 — 그 사이 = 누르는 손 + 서버를 오가는 시간
	--  RAID_STEPMODE: any = 각성기가 도는 동안만 빼고 · all = 각성기 중에도 · ecl = 월식 동안만(밖에서는 표준 손) · out = 월식 밖에서만(월식 동안은 표준 손)
	if RAID_STEP and self:stepSpam(now) and h.class == "riven" and (h.skills.rv_step or 0) >= 1 and (h.cds.rv_step or 0) <= now and now - (self.stepAt or -math.huge) >= RAID_STEP then
		local before = h.cds.rv_step
		self:send("rv_step", 1)
		if h.cds.rv_step ~= before then
			self.stepAt = now
			self:count("rv_step")
		end
	end
	if plan.toggle and not h.kit.on and not self.swapAt then
		self:stand(m, 14)
		self:send(plan.toggle, 1)
	end
	for _, id in plan.buffs do
		local b = h.buffs[id]
		-- 끝나기 2초 전에 다시 건다(파티원이 걸어 준 같은 버프가 있어도 내 것으로 — 지속은 같다)
		if (not b or b.t < 2) and (h.cds[id] or 0) <= now then
			self:stand(m, 14)
			self:send(id, 1)
			self:count(id)
		end
	end
	for _, id in plan.places do
		local def = COMBAT.placed[id]
		local dur = def.dur or def.life or 0 -- (2026-11-21: summons carry `life`, not `dur` -- with 0 the hand re-summoned every second, and a new summon starts its shot clock again: the guardian / ghosts hardly fired)
		-- 따라다니는 것(하나만 — 다시 쓰면 새것)은 지속이 다 됐을 때 · 놓는 것은 다시 쓰기가 돌면 바로
		-- (2026-11-21) summons that follow / roam: keep as many out as the hero may have (guardian awakening = 2, ghost legion = n) -- one cast each, again when one runs out
		local again = true
		if def.kind == "follow" or def.kind == "roam" then
			local PassivesH = req("ReplicatedStorage/shared/lune/sim/passives")
			local keep = if id == "rp_ghost" then PassivesH.count(h, "ghosts", 1) elseif id == "mn_guard" then PassivesH.count(h, "guards", 1) else 1
			self.out = self.out or {}
			local list = self.out[id] or {}
			self.out[id] = list
			while #list > 0 and list[1] <= now do
				table.remove(list, 1)
			end
			again = #list < keep
		end
		if again and (h.cds[id] or 0) <= now and (not def.cost or h.kit.souls >= def.cost) then
			self:stand(m, 14)
			local before = h.cds[id]
			self:send(id, 1)
			if h.cds[id] ~= before or def.cd == 0 then
				self.last[id] = now
				self:count(id)
				if self.out and self.out[id] then
					table.insert(self.out[id], now + dur)
				end
			end
		end
	end
end
-- (LUNE_RAID_SWAP - 2026-11-24, the user: "가호상태에서 공격버프 다쓰고 검으로 전환해서 극딜기 털고 이런식으로 최선을다하는 플레이로 dps 를 잰거지?")
--  mooni between two actions (the game lets the mode change only then - client boot.luau trySkill `not state.busy`): switch to the healer mode, cast the crit buff
--  (mn_smash_g - it stays on in the sword mode), wait RAID_SWAP seconds (the client lets the mode change again after 0.3 s), switch back. Again 2 s before the buff ends.
--  true = the hand is in the healer mode and starts nothing this step
function Hand:swap(now: number): boolean
	local h, plan = self.h, self.plan
	if not RAID_SWAP or h.class ~= "mooni" or not plan.toggle or (h.skills.mn_smash or 0) < 1 then
		return false
	end
	if self.swapAt then
		if now - self.swapAt >= RAID_SWAP then
			self:send(plan.toggle, 1)
			self.swapAt = nil
			self.swapT = (self.swapT or 0) + RAID_SWAP
		end
		return true
	end
	local face = Kit.faceOf("mn_smash")
	local b = h.buffs[face]
	if h.kit.on and (not b or b.t < 2) then
		self:send(plan.toggle, 1)
		self:send(face, 1)
		if h.buffs[face] and h.buffs[face].t > 2 then
			self:count(face)
		end
		self.swapAt = now
		return true
	end
	return false
end
-- 시간을 쓰는 다음 일을 고른다: 동작이 있는 설치 → 다시 쓰기가 돈 공격기 → 보스기
function Hand:pick(now: number): string?
	local h, s = self.h, self.s
	if RAID_EXPERT then
		for _, id in self.plan.firsts do -- (동작이 있는 설치는 다시 쓰기가 돌면 먼저)
			if not (s.cds and s.cds[id] and now < s.cds[id]) then
				return id
			end
		end
		return self:expertPick(now)
	end
	for _, id in self.plan.firsts do
		if not (s.cds and s.cds[id] and now < s.cds[id]) then
			return id
		end
	end
	if RAID_AWAKEN and self.plan.awaken and not self.awUsed and self.measuring then
		-- awakening: once per boss fight -- used inside the measured window as soon as a burst buff (or the reaper form) is on, or 130 s in at the latest
		local burst = false
		for id in h.buffs do
			local b = COMBAT.buffs[id]
			if b and (b.type == "burst" or b.type == "form") then
				burst = true
			end
		end
		if RAID_AWAKEN_PLAIN then
			burst = not burst and (self.tNow or 0) > 5 -- (plain: the first moment after 5 s with no burst buff on)
		end
		if RAID_TL then
			burst = true -- (LUNE_RAID_TL: every class opens with it at the first free moment — the burst packed at the start · the same moment with or without mooni's buffs, 2026-12-12)
		end
		if burst or (self.tNow or 0) > 130 then
			self.awUsed = true
			self.awAt = self.tNow
			local on = {}
			for id in h.buffs do
				table.insert(on, id)
			end
			table.sort(on)
			self.awBuffs = table.concat(on, " ")
			return self.plan.awaken
		end
	end
	for _, id in self.plan.attacks do
		if id == "rv_step" and ((RAID_STEP and self:stepMode()) or RAID_KILLSTEP) then
			continue -- (위 Hand:instants가 쓴다)
		end
		-- 제 다시 쓰기마다 한 번(2026-11-10 — 사신 각성이 보스 방에서도 다시 쓰기를 없애 기본 손이 백귀야행을 난사하지 않게: 사용자의 잣대 「극딜기가 돌때마다 쓰고 나머지 보스평타」)
		self.atkAt = self.atkAt or {}
		if (h.cds[id] or 0) <= now and now >= (self.atkAt[id] or -math.huge) then
			self.atkAt[id] = now + (COMBAT.cast[id].cd or 0)
			return id
		end
	end
	if h.class == "salamander" and self.plan.partner then
		-- 연환: 가득(폭주)하면 보스기를 용권으로 · 아니면 직전에 센 기술이 보스기일 때만 짝 기술(보스기 → 짝 → 보스기 → …)
		local full = h.kit.heat >= COMBAT.kit.salamander.core.max or (h.buffs and h.buffs.sl_overheat ~= nil)
		if not full and h.kit.chainLast == self.plan.filler then
			return self.plan.partner
		end
	end
	if RAID_MOONQ and h.class == "mooni" and (h.skills[RAID_MOONQ] or 0) >= 1 and (h.kit.phase or 0) < COMBAT.kit.mooni.core.need - 1 then
		return RAID_MOONQ -- (LUNE_RAID_MOONQ - 2026-12-01: fill the moon with a quick skill, spend the full moon (the every-third bonus) on the boss skill only)
	end
	return self.plan.filler
end
-- 다음에 쓸 것을 미리 본다(살라맨더의 잇기 — 고른 것은 그 기술이 끝나거나 이을 때 그대로 쓴다: pick은 다시 쓰기의 때를 적으므로 한 번만 부른다)
function Hand:peek(now: number): string?
	if self.peeked == nil then
		self.peeked = self:pick(now)
	end
	return self.peeked
end
-- 한 걸음: 하던 것을 잇거나, 끝났으면 다음 것을 시작한다
function Hand:step(m, room, now: number)
	local h = self.h
	h.hp, h.alive, h.invuln, h.inCheck = h.maxHp, true, 1, nil
	self:instants(m, now)
	local act = self.act
	if act and act.kind == "first" then
		if now >= self.s.skill.free then
			self.act = nil
		end
	elseif act and act.kind == "cast" then
		local a = room.caster.actors[h]
		local sk = a and a.skill
		if act.wait then
			-- 「때까지」 구간이 있는 스킬(뛰어올라 떨어질 때까지): 서버는 끝을 모른다 — 빈 방에서 잰 한 번의 시간만큼은 쓴다(정직한 화면)
			if now - act.t0 >= act.wait then
				self.act = nil
			end
		elseif not sk or sk.id ~= act.id then
			-- 모으는 구간을 서버가 끝까지 모아 먼저 닫았다(전투 호흡 등으로 빨리 모인다): 화면이 하듯 「뗐다」 = 다음 구간을 보낸다 — 서버는 닫힌 구간의 시간으로 단계를 센다
			--  (2026-11-03: 전에는 여기서 기술을 버려 액시온의 모으는 보스기 「월광 처단」이 한 번도 내리치지 못하고 피해 0으로 잡혔다 — 10-29 용암 거인 때의 「액시온은 실제보다 낮다」의 까닭)
			if act.charge and a and a.last and a.last.id == act.id and a.last.i == act.charge then
				local nextSeg = act.charge + 1
				act.charge = nil
				self:send(act.id, nextSeg)
			else
				self.act = nil
			end
		elseif RAID_KILLSTEP and act.id == "rv_kill" and h.class == "riven" and not (act.stepped or {})[sk.i] and Caster.hitsOut(sk.s, sk.i, sk.t) then -- (S804q: 2타 뒤에도 늘)
			-- 「암살 섬영 암살」(S803): 1타의 마지막 찌르기가 나간 걸음에 섬영(1타의 거두는 동작이 끊긴다) → 바로 2타 · 월식 동안은 2타의 타 뒤에도 섬영
			act.stepped = act.stepped or {}
			act.stepped[sk.i] = true
			if (h.cds.rv_step or 0) > now then
				self:count("ks:섬영이 아직")
			else
				local before = h.cds.rv_step
				self:send("rv_step", 1)
				if h.cds.rv_step ~= before then
					self:count("rv_step")
					self.ksN = (self.ksN or 0) + 1
				end
				local a2 = room.caster.actors[h]
				if sk.i == 1 and not (a2 and a2.skill) then
					self:send("rv_kill", 2) -- (끊겼다: 2타를 바로 누른다 — 서버는 1타의 a.last를 wait초 안에 받는다)
					local a3 = room.caster.actors[h]
					self:count(if a3 and a3.skill and a3.skill.i == 2 then "ks:끊고 2타" else "ks:끊었는데 2타 안 됨")
				elseif sk.i == 1 then
					self:count("ks:안 끊김")
				end
			end
		elseif not RAID_NOCUT and h.class == "salamander" and not Kitset.skill(act.id).segs[sk.i + 1] and Caster.hitsOut(sk.s, sk.i, sk.t) and Kit.chainPair(h, act.id, self:peek(now)) then
			-- 살라맨더의 잇기(2026-11-30 — 화면 boot.luau chainCut과 같은 셈 · 서버가 받아 주는 EARLY는 쓰지 않는다): 마지막 구간의 타가 모두 나갔고 다음에 쓸 것이 다른 연환 기술이면
			--  거두는 동작을 건너뛰고 바로 넘어간다(LUNE_RAID_NOCUT=1이면 잇지 않는다 — 잇기의 몫을 따로 잴 때)
			self.act = nil
			self.cuts = (self.cuts or 0) + 1
		else
			local seg = sk.s
			act.charge = if seg.charge then sk.i else nil
			local over
			if seg.loop then
				over = sk.t >= seg.dur
			elseif seg.hold then
				local want = if self.hold == "max" then (seg.max or 3) else math.max(seg.min or 0.15, 0)
				over = sk.t >= want - 1e-6
			elseif seg.charge then
				local per, levels = Caster.chargeOf(h, seg) -- (서버와 같은 셈 — 전투 호흡이면 한 단계가 빨리 모인다 · 2026-11-03)
				-- 화면(client boot.luau stepKit)과 같이 뗀다(2026-12-04 — 전에는 늘 0단계부터 끝까지 기다려 액시온을 낮게 쟀다):
				--  만월(Buffs.full)이면 모으지 않고 이 구간의 동작이 끝나자마자 · 넘치는 힘(서버 sim/caster.luau의 surge)이면 2단계부터 모은다. LUNE_RAID_FULLWAIT=1 = 옛 손
				local from = 0
				local surge = Passives.get(h, "surge")
				if surge and levels > 0 and not Buffs.full(h) and (h.pass and h.pass.surge or -1e9) > room.time then
					from = math.min(surge.surgeFrom, levels)
				end
				local wait = if RAID_FULLWAIT then per * levels elseif Buffs.full(h) then 0 else per * math.max(0, levels - from)
				over = sk.t >= Caster.segTime(h.class, seg) + wait + 0.02
			elseif seg.till then
				over = true
			else
				-- 광클 = 동작이 끝나는 그 걸음(1/60초)에 다음 것: 화면은 동작이 끝나야 다음 기술을 받는다(client boot.luau 「2~4차의 스킬을 쓰는 중이다」) —
				--  서버가 받아 주는 EARLY 0.15초(sim/caster.luau Caster:busy)는 화면 · 네트워크 시계의 어긋남 몫이라 정상 손은 얻지 못한다(2026-11-07 잠깐 넣었다가 뺐다)
				over = sk.t >= sk.need
			end
			if over then
				local def = Kitset.skill(act.id)
				if def.segs[sk.i + 1] then
					self:send(act.id, sk.i + 1)
				elseif act.till then
					act.wait = Caster.profile(act.id, 0).time / Buffs.haste(h)
				else
					self.act = nil
				end
			end
		end
	end
	if self.act then
		return
	end
	local aL = room.caster.actors[h]
	if aL and aL.lockTill and room.time < aL.lockTill then
		return -- (S804q: the Flash Shadow lock - the screen (state.skillHold) holds the next skill for the whole lock; the server allows EARLY s of clock lead)
	end
	if self:swap(now) then
		return
	end
	local id = self.peeked or self:pick(now)
	self.peeked = nil
	if not id then
		return
	end
	local k = kindOf(h, id)
	if RAID_EXPERT then
		self:mark(id, now) -- (잘하는 손: 기술마다 · 상태마다 들어간 피해와 시간)
	end
	if k == "first" then
		self:stand(m, 14)
		local before = self.s.skill
		self:send(id, 1)
		if self.s.skill ~= before then
			self.act = { kind = "first", id = id }
			self:count(id)
		end
	else
		local def = COMBAT.cast[id]
		self:stand(m, def.at or 14)
		local a0 = room.caster.actors[h]
		local last = a0 and not a0.skill and a0.last
		local wseg = last and last.id == id and Kitset.skill(id).segs[last.i + 1]
		if wseg and wseg.wait and room.time - last.at <= wseg.wait then
			self:send(id, last.i + 1) -- (S803: 이어지는 구간을 기다리는 중 — 화면은 같은 키를 그 구간으로 보낸다)
			local a1 = room.caster.actors[h]
			if a1 and a1.skill and a1.skill.id == id then
				self.act = { kind = "cast", id = id, t0 = now, till = false }
				self:count("ks:기다린 2타")
				return
			end
		end
		self:send(id, 1)
		local a = room.caster.actors[h]
		if a and a.skill and a.skill.id == id and a.skill.i == 1 then
			local till = false
			for _, sg in Kitset.skill(id).segs or {} do
				if sg.till then
					till = true
				end
			end
			self.act = { kind = "cast", id = id, t0 = now, till = till }
			self:count(id)
		elseif Kitset.skill(id).instant then
			self:count(id)
		end
	end
end

-- ---------- 무니가 파티에 있다(LUNE_RAID_MOON — 2026-12-12 사용자: "지금 솔플밸런스만 맞춰놨어 이게임은 파티게임이야 무니버프를 넣었을때를 계산을 해야해
--   그래서 극딜압축이나 극딜시간에따라 유저랑 우리랑 밸런스인식 차이가나는거야") ----------
--  잰 캐릭터(무니가 아닌 직업)에게 마스터 무니의 파티 버프를 서버가 파티원에게 거는 그대로 건다(Buffs.give — server world.luau 버프의 갈래 · World.haloCheer):
--   tide  = 달의 숨결(공격 속도 +25% · 「가호」에서 건 것만 파티에게) — 늘(60초마다 다시)
--   crit  = 달빛 고취(크리티컬 확률 +10%p · 60초) — 늘
--   sanct = 성역(데미지 +30% · 건 자리에서 96 안 · 20초 · 다시 쓰기 120초) — 싸움을 시작할 때(딜러의 극딜 버프와 같은 때) · 그 뒤 120초마다. 딜러는 그 안에 있다(건 자리를 딜러에게 붙인다)
--   halo  = 만월의 고취(3버블: 데미지 +15% · 16초) — 시작할 때 · 그 뒤 24초마다(설계 combat.js KIT1.mooni.halo의 셈: 공격만 하며 버블 셋에 약 24초 → 가동률 약 2/3)
--  때를 맞추는 법(시작할 때 · 120초 · 24초)은 제가 정한 것 — 무니가 버프만 맡아 끊기지 않게 돌린다고 친 것(가장 잘 맞춘 파티)
local MOON_BY = -404 -- (건 사람 = 이 시험의 무니 — 남이 건 버프로 적힌다)
local function moonBuffs(hand, tt: number)
	local h = hand.h
	if not RAID_MOON or h.class == "mooni" then
		return
	end
	local function keep(id: string)
		local b = h.buffs[id]
		if not b or b.t < 2 then
			Buffs.give(h, id, 1, h.x, h.y, MOON_BY)
		end
	end
	if RAID_MOON.tide then
		keep("mn_tide")
	end
	if RAID_MOON.crit then
		keep("mn_smash_g")
	end
	if RAID_MOON.sanct then
		local k = math.floor(tt / 120)
		if (hand.sanctK or -1) < k then
			hand.sanctK = k
			Buffs.give(h, "mn_sanct", 1, h.x, h.y, MOON_BY)
			hand.moonN = (hand.moonN or 0) + 1
		end
		local b = h.buffs.mn_sanct
		if b then
			b.x, b.y = h.x, h.y -- (딜러가 성역 안에 있다)
		end
	end
	if RAID_MOON.halo then
		local j = math.floor(tt / 24)
		if (hand.haloK or -1) < j then
			hand.haloK = j
			Buffs.give(h, "mn_halo", 1, h.x, h.y, MOON_BY)
		end
	end
end

-- ---------- 한 판: 들어가서 warm초 뒤부터 secs초 동안 보스에게 들어간 피해 ----------
--  LUNE_RAID_TL: 몸 풀기 없이 보스를 칠 수 있게 된 첫 걸음부터 secs초 — 초마다 들어간 피해(tl)도 적는다(극딜 구간 · 2026-12-12)
local function fight(classes: { string }, mode: string, holds: { [string]: string }?, secs: number, warm: number)
	local m0 = B[mode]
	local level = (RAID_LV and RAID_LV[mode]) or m0.need -- (LUNE_RAID_LV — 새 보스의 체력을 볼 때 그 입장 레벨로: 2026-10-29)
	local star = RAID_STAR or RAID.gear[mode] -- (LUNE_RAID_STAR — 무기 · 방어구의 별: 2026-11-03)
	local ps, hands = {}, {}
	for i, class in classes do
		local p, s = make(class, level, star)
		World.jump(p, B.door.scene)
		s.hero.x, s.hero.y = B.door.x, s.hero.y
		ps[i] = { p = p, s = s }
	end
	if #ps > 1 then
		for i = 2, #ps do
			handlers.Party(ps[1].p, "invite", ps[i].p.UserId)
			handlers.Party(ps[i].p, "accept")
		end
	end
	local lead = ps[1]
	lead.s.trust, lead.s.stale = true, nil
	lead.s.hero.x = B.door.x
	local r = handlers.Week(lead.p, "enter", B.id, mode, #ps > 1)
	assert(r and r.ok, "들어가지 못했다: " .. tostring(r and r.why))
	local key = lead.s.scene
	for _, e in ps do
		assert(e.s.scene == key, "파티원이 같은 방에 들지 못했다")
		table.insert(hands, Hand.new(e.p, e.s, (holds and holds[e.s.hero.class]) or "min"))
	end
	ATTR.hand = if RAID_EXPERT and #hands == 1 then hands[1] else nil
	local dealt, t = 0, 0
	local by = {} -- 혼자일 때: 그 걸음에 쓰고 있던 기술마다 들어간 피해(늦게 터지는 것 · 사출기도 그때의 기술에 붙는다 — 대강의 몫)
	local total = warm + secs
	local t0, tl = nil, {} -- (LUNE_RAID_TL: 보스를 칠 수 있게 된 첫 때 · 그때부터 초마다 들어간 피해)
	local m, room = bossIn(key)
	assert(m, "보스가 없다")
	-- (LUNE_RAID_SHARE: 그 타를 낸 스킬마다 보스에게 들어간 피해 — room.noteSkill = 보스 기록의 스킬 몫과 같은 이름 · 룬의 전투력 몫을 재는 표 · 2026-12-16 S792)
	local share = if RAID_SHARE and #hands == 1 then {} else nil
	if share then
		local dm0 = room.damageMob
		room.damageMob = function(self, mob, dmg, ...)
			if mob.def and mob.def.boss and t > warm and dmg > 0 then
				local k = self.gemKey or self.noteSkill -- (표식 · 그림자 분신은 그것을 남긴 스킬의 몫 — 룬이 곱하는 것과 같다: sim/room.luau Room:gemMul)
				local sid = if typeof(k) == "string" then k else "etc"
				share[sid] = (share[sid] or 0) + math.min(dmg, math.max(0, mob.hp))
			end
			return dm0(self, mob, dmg, ...)
		end
	end
	while if RAID_TL then (t0 == nil or t - t0 < secs - 1e-9) else t < total do
		m, room = bossIn(key)
		local now = World.now
		-- (LUNE_RAID_TL: 들어간 첫 걸음의 보스는 아직 「gone」 — 그다음 0.8초가 등장(spawn)이다. 그 걸음을 시작으로 치면 손이 각성기를 쓰고 등장 동안 멈춰,
		--  짧은 구간의 살라맨더 천붕권이 둘째 구간을 받지 못해 피해 0 · 리븐 만영일섬의 앞 세 타가 빗나갔다 — 2026-12-12 S729: 칠 수 있게 된 걸음부터)
		if m and m.state ~= "spawn" and not (RAID_TL and t0 == nil and m.state == "gone") then
			if t0 == nil then
				t0 = t
			end
			for _, hand in hands do
				if RAID_TL then
					hand.measuring, hand.tNow = true, t - t0
				else
					hand.measuring, hand.tNow = t > warm, t - warm
				end
				moonBuffs(hand, t - t0)
				hand:step(m, room, now)
			end
		end
		for _, hand in hands do
			hand.h.inCine = true -- 보스가 사람을 치지 못한다(맞아서 끊기는 손실 없음 — 기술을 쓸 때 서버가 false로 돌린다)
		end
		World.tick(TICK)
		t += TICK
		m = bossIn(key)
		if m then
			local hold = math.floor(m.maxHp * 0.51)
			if #hands == 1 then
				hands[1].total += math.max(0, hold - m.hp) -- (잘하는 손이 기술마다의 피해를 잰다 — 몸 풀기 동안에도)
			end
			if (if RAID_TL then t0 ~= nil else t > warm) then
				local d = math.max(0, hold - m.hp)
				dealt += d
				if RAID_TL then
					local i = math.floor(t - TICK - t0 + 1e-9) + 1
					tl[i] = (tl[i] or 0) + d
				end
				if #hands == 1 then
					local id = hands[1].act and hands[1].act.id or "-"
					by[id] = (by[id] or 0) + d
				end
			end
			m.hp = hold
		end
	end
	local out = { dps = dealt / secs, maxHp = m and m.maxHp or 0, heroes = {}, by = by, total = dealt, hand = hands[1], tl = tl, share = share }
	if share then
		room.damageMob = nil -- (방의 것으로 돌린다)
	end
	for i, e in ps do
		local h = e.s.hero
		out.heroes[i] = { class = h.class, power = Hero.power(h), uses = hands[i].uses, filler = hands[i].plan.filler, attacks = hands[i].plan.attacks }
		out.job = h.job
		out.skills = table.clone(h.skills)
	end
	for _, e in ps do
		World.removePlayer(e.p)
	end
	return out
end

local function usesText(u)
	local list = {}
	for id, n in u do
		table.insert(list, ("%s %d"):format(id, n))
	end
	table.sort(list)
	return table.concat(list, " · ")
end

-- ---------- 재기 ----------
local SECS, WARM = RAID_SECS or RAID.secs, if RAID_EXPERT then math.max(RAID.warm, 40) else RAID.warm -- (잘하는 손은 처음 40초 동안 기술마다 써 보며 잰다 · LUNE_RAID_SECS)
local result = {}
for _, mode in (if RAID_MODE then { RAID_MODE } elseif RAID_EXPERT and RAID_ONLY then { "normal" } else { "normal", "hard" }) do -- (잘하는 손 · 한 직업만이면 한 번 — 난이도는 보스의 레벨만 다르다 · LUNE_RAID_MODE=hard면 그것만)
	local m0 = B[mode]
	result[mode] = { solo = {}, party = {} }
	-- 혼자(제 버프만): 누르고 있는 기술은 짧게 · 길게 둘 다 재서 센 쪽을 파티에서 쓴다
	local holds = {}
	local soloList = table.clone(CLASSES.order)
	if RAID_ONLY and CLASSES.classes[RAID_ONLY] and not table.find(soloList, RAID_ONLY) then
		table.insert(soloList, RAID_ONLY) -- (LUNE_RAID_ONLY=bow — 숨김 직업도 혼자만은 잰다: 2026-12-23 S845)
	end
	for _, class in soloList do
		if RAID_ONLY and class ~= RAID_ONLY then
			continue -- (LUNE_RAID_ONLY — 그 직업 혼자만: 2026-11-04)
		end
		local best = nil
		for _, hold in { "min", "max" } do
			local r = fight({ class }, mode, { [class] = hold }, SECS, WARM)
			if not best or r.dps > best.dps then
				best = r
				best.hold = hold
			end
			if hold == "min" then
				-- 누르고 있는 구간이 없는 직업은 한 번만 잰다
				local has = false
				-- (보스기 + 숨김 직업의 따로 쓰는 공격기 — 궁수의 극딜기 「폭풍 속사」는 누르고 있는 스킬이다: S845 · 다섯 직업은 전과 같이 보스기만 본다)
				local look = { r.heroes[1].filler }
				if CLASSES.classes[class].hidden then
					for _, id in r.heroes[1].attacks or {} do
						table.insert(look, id)
					end
				end
				for _, id in look do
					for _, sg in (Kitset.skill(id) or {}).segs or {} do
						if sg.hold then
							has = true
						end
					end
				end
				if not has then
					break
				end
			end
		end
		holds[class] = best.hold
		result[mode].solo[class] = best
		local h = best.heroes[1]
		if RAID_EXPERT then
			local hd = best.hand
			local list = {}
			local all = 0
			for _, d in hd and hd.by or {} do
				all += d
			end
			for key, x in hd and hd.stats or {} do
				table.insert(list, { key = key, x = x, d = hd.by[key] or 0 })
			end
			table.sort(list, function(a, b)
				return a.d > b.d
			end)
			local parts = {}
			for i, e in list do
				if i <= 10 then
					table.insert(parts, ("%s x%d 한 번 %.0f · %.2fs · 초당 %.0f · 몫 %.0f%%"):format(e.key, e.x.n, e.d / math.max(1, e.x.n), e.x.t / math.max(1, e.x.n), e.d / math.max(1e-3, e.x.t), e.d / math.max(1, all) * 100))
				end
			end
			print(("[EXPERT] %s %-10s | %s"):format(mode, class, table.concat(parts, " · ")))
			local stParts = {}
			local stAll = 0
			for _, tt in hd.stT do
				stAll += tt
			end
			for st, tt in hd.stT do
				table.insert(stParts, ("%s %.0f%%"):format(st, tt / math.max(1e-3, stAll) * 100))
			end
			table.sort(stParts)
			if class == "reaper" or class == "salamander" then
				local rows = {}
				for key, x in hd.stats do
					local id, st = string.match(key, "^(.-)|(%a)$")
					local def = id and COMBAT.cast[id]
					if st == "N" and def and (def.cd or 0) == 0 then
						local R = hd:cycleR(id)
						local q = hd.gs[id]
						if R then
							table.insert(rows, { id = id, R = R, g = q.s / q.n, t = x.t / x.n, d = hd:dmgOf(key) / x.n })
						end
					end
				end
				table.sort(rows, function(a, b)
					return a.R > b.R
				end)
				local parts = {}
				for _, e in rows do
					table.insert(parts, ("%s 한 바퀴 초당 %.0f(판 %.2fs · 게이지/열기 %.1f · 한 번 %.0f)"):format(e.id, e.R, e.t, e.g, e.d))
				end
				print(("[EXPERT]   채우는 기술마다: %s · 사신화 %d번 · 사신화 뒤 게이지 %.1f · 강화판 뒤 열기 %.1f"):format(table.concat(parts, " · "), hd.fPhases, hd.g0.s / math.max(1, hd.g0.n), hd.after.s / math.max(1, hd.after.n)))
			end
			print(("[EXPERT]   상태의 시간 %s · 판이 없는 피해(설치 · 소환 · 사출기 · 덧) %.0f%% · 강화판 %d번(평균 x%.3f) · 판마다 센 합 / 체력으로 잰 합 %.3f"):format(table.concat(stParts, " · "), (hd.by.other or 0) / math.max(1, all) * 100, hd.enhN, hd.enhSum / math.max(1, hd.enhN), all / math.max(1, hd.total)))
		end
		print(("[RAID] %s Lv.%d 혼자 %-10s | 초당 %7.0f | 전투력 %d | 보스기 %s(누르기 %s) | %s"):format(mode, (RAID_LV and RAID_LV[mode]) or m0.need, class, best.dps, h.power, tostring(h.filler), best.hold, usesText(h.uses)))
		if RAID_TL then
			-- 싸움을 시작하고 첫 n초의 초당 피해(극딜 구간) · 10초마다의 초당 피해
			local function upTo(n: number): number
				local s = 0
				for i = 1, math.min(n, SECS) do
					s += best.tl[i] or 0
				end
				return s / math.min(n, SECS)
			end
			local wins = {}
			for i, n in { 10, 20, 30, 60, 120, SECS } do
				if n <= SECS and (i < 6 or n > 120) then
					table.insert(wins, ("%ds %.0f"):format(n, upTo(n)))
				end
			end
			local per10 = {}
			for b = 0, math.ceil(SECS / 10) - 1 do
				local s = 0
				for i = b * 10 + 1, math.min(SECS, b * 10 + 10) do
					s += best.tl[i] or 0
				end
				table.insert(per10, ("%.0f"):format(s / 10))
			end
			local moon = "-"
			if RAID_MOON then
				local on = {}
				for k in RAID_MOON do
					table.insert(on, k)
				end
				table.sort(on)
				moon = table.concat(on, ",")
			end
			print(("[TL] %s %-10s moon=%s | %s | aw@%.1f"):format(mode, class, moon, table.concat(wins, " · "), (best.hand and best.hand.awAt) or -1))
			print(("[TL10] %s %-10s moon=%s | %s"):format(mode, class, moon, table.concat(per10, ",")))
		end
		if RAID_STEP and best.hand and NOTE[best.hand.h] then
			-- [NOTE] 스킬마다(게임의 보스 기록 이름표) 월식 동안 · 밖에 들어간 피해 · 쓴 횟수 · 한 번의 피해
			local rows = {}
			for k, row in NOTE[best.hand.h] do
				table.insert(rows, { k = k, e = row[1], o = row[2] })
			end
			table.sort(rows, function(a, b)
				return a.e + a.o > b.e + b.o
			end)
			local u = best.hand.uses
			for _, r in rows do
				local ue, uo = u[r.k .. "@월식"] or 0, u[r.k .. "@월식밖"] or 0
				print(("[NOTE] %-22s | 월식 동안 %14.0f (%4d번 · 한 번 %11.0f) | 월식 밖 %14.0f (%4d번 · 한 번 %11.0f) | 몫 %.1f%%"):format(
					r.k, r.e, ue, r.e / math.max(1, ue), r.o, uo, r.o / math.max(1, uo), 100 * (r.e + r.o) / math.max(1, best.total)))
			end
		end
		-- 보스기 한 번에 들어간 피해 ÷ 설계의 한 번(전투력 x rate x (쓰는 시간 + 다시 쓰기 몫) x 스킬 레벨의 세기 x 보스기 1.5) — 1을 크게 넘으면 설계보다 세다
		if RAID_AWAKEN then
			-- awakening: damage dealt while it was the running skill (one use) -- and how many seconds of this class's own dps that is
			local aw = CLASSES.classes[class].awaken
			local got = aw and best.by[aw.id] or 0
			local rest = (best.total - got) / SECS
			print(("[RAID]    AWAKEN %s | one use %.0f | dps without it %.0f | = %.1f s of own dps | used at %.1fs | share of total %.1f%%"):format(aw and aw.id or "-", got, rest, got / math.max(1, rest), (best.hand and best.hand.awAt) or -1, 100 * got / math.max(1, best.total)))
			if aw and COMBAT.cast[aw.id] then
				-- design of one use = stat attack x rate x (cast time + cooldown share) -- and how many times that the real use was (buffs · crit · class mechanics)
				local adef = COMBAT.cast[aw.id]
				local t = Caster.profile(aw.id, 0).time
				local one = h.power * adef.rate * (t + adef.cdTime) * (adef.real or 1)
				print(("[RAID]    AWAKEN design: time %.2fs · tune %s · one use by design %.0f · real = %.2fx design | buffs on: %s"):format(t, tostring(adef.real or adef.tune or 1), one, got / math.max(1, one), tostring(best.hand and best.hand.awBuffs)))
			end
		end
		local f = h.filler
		local def = f and COMBAT.cast[f]
		if def then
			local lv = best.skills[f] or 0
			local scale = COMBAT.castRule.floor + (1 - COMBAT.castRule.floor) * (if def.max > 1 then (lv - 1) / (def.max - 1) else 1)
			local one = h.power * def.rate * (Caster.profile(f, 0).time + def.cdTime) * scale * (1 + COMBAT.rules.targetBonus / 100)
			local per = (best.by[f] or 0) / math.max(1, h.uses[f] or 0)
			local parts = {}
			for id, d in best.by do
				table.insert(parts, ("%s %.0f%%"):format(id, d / math.max(1, best.total) * 100))
			end
			table.sort(parts)
			print(("[RAID]    %s Lv.%d/%d · 한 번 %.2f초(빈 방) · 한 번의 피해 %.0f = 설계의 %.2f배 | 몫: %s"):format(f, lv, def.max, Caster.profile(f, 0).time, per, per / one, table.concat(parts, " · ")))
		end
	end
	if RAID_ONLY and RAID_SHARE then
		-- [SHARE] 직업 차수 | 스킬 몫%(높은 차례 · 0.1% 아래는 뺀다) — 룬의 전투력 몫(design/gem.js의 SHARE에 옮긴다)
		local best = result[mode].solo[RAID_ONLY]
		local sh, all = best and best.share or {}, 0
		for _, d in sh do
			all += d
		end
		local rows = {}
		for id, d in sh do
			if d / math.max(1, all) >= 0.001 then
				table.insert(rows, { id = id, p = d / math.max(1, all) * 100 })
			end
		end
		table.sort(rows, function(a, b)
			return a.p > b.p
		end)
		local parts = {}
		for _, e in rows do
			table.insert(parts, ("%s=%.1f"):format(e.id, e.p))
		end
		print(("[SHARE] %s job=%d lv=%d | %s"):format(RAID_ONLY, best and best.job or 0, (RAID_LV and RAID_LV[mode]) or m0.need, table.concat(parts, " ")))
	end
	if RAID_ONLY then
		continue -- (그 직업 혼자만 — 파티 · 검사는 건너뛴다)
	end
	-- 파티: 서로 다른 직업 넷(다섯 벌)
	for skip = 1, #CLASSES.order do
		local four = {}
		for i, class in CLASSES.order do
			if i ~= skip then
				table.insert(four, class)
			end
		end
		local r = fight(four, mode, holds, SECS, WARM)
		local solo = 0
		for _, class in four do
			solo += result[mode].solo[class].dps
		end
		r.buffGain = r.dps / solo
		r.without = CLASSES.order[skip]
		table.insert(result[mode].party, r)
		print(("[RAID] %s Lv.%d 파티(%s 빼고) | 초당 %7.0f | 혼자 넷의 합 %7.0f | 파티 버프로 x%.3f | 보스 체력 %d → %.1f분"):format(
			mode, (RAID_LV and RAID_LV[mode]) or m0.need, CLASSES.order[skip], r.dps, solo, r.buffGain, r.maxHp, r.maxHp / r.dps / 60))
	end
	local sum, lo, hi = 0, math.huge, 0
	for _, r in result[mode].party do
		sum += r.dps
		lo, hi = math.min(lo, r.dps), math.max(hi, r.dps)
	end
	local avg = sum / #result[mode].party
	result[mode].avg, result[mode].lo, result[mode].hi = avg, lo, hi
	local hp = result[mode].party[1].maxHp
	local mul = avg * RAID.target / (N.mobHp(m0.lv) * COMBAT.rules.dmgScale * (1 + COMBAT.rules.targetBonus / 100))
	print(("[RAID] %s 파티 평균 초당 %.0f(가장 약한 파티 %.0f · 가장 센 파티 %.0f) | 지금 체력 %d → 평균 %.1f분 · 약한 파티 %.1f분 | %d초에 맞추는 체력 배수 hp = %.2f"):format(
		mode, avg, lo, hi, hp, hp / avg / 60, hp / lo / 60, RAID.target, mul))
end

-- ---------- 검사: 가장 약한 직업 조합도 최대 출력이면 제한 시간 안에 깬다 ----------
for _, mode in { "normal", "hard" } do
	if RAID_ONLY then
		break
	end
	local r = result[mode]
	if not r then
		continue -- (LUNE_RAID_MODE — 재지 않은 난이도)
	end
	local hp = r.party[1].maxHp
	local loMin = hp / r.lo / 60
	expect(RAID_LV ~= nil or loMin * 60 <= Weekly.DATA.time, ("%s: 가장 약한 직업 조합도 최대 출력이면 제한 시간 안에 깬다(%.1f분 ≤ %d분)"):format(mode, loMin, Weekly.DATA.time / 60))
end
