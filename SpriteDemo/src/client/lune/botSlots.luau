-- 퀵슬롯 손 — 디버그 AI가 사람처럼 스킬을 찍고 · 칸에 놓고 · 칸의 키로 싸운다(2026-12-14 S746).
--  사용자 2026-12-14: "기믹도하게 설계해야지 보스뿐만아니라 모든요소에서 실제 유저처럼 플레이하고 디버깅가능해야해"
--  그 전: AI는 「skill:<이름표>」 키만 눌렀다 — 그 키는 1차의 사냥기 · 보스기 · 이동기 셋뿐이라(boot.luau의 COMBAT.skills) Lv.110이어도 1차 기술로만 싸웠다
--   (늙은 모래고래 · 검은 꼬리를 거의 깎지 못했다 — 1분에 0.2%).
--  이제 사람이 하는 그대로:
--   ① 찍기 — 남은 스킬 포인트가 있으면 스킬 창(K)을 열고 그 차수 탭 → 「추천대로 찍기」. 남은 능력치 점수가 있으면 능력치 창(P) → 「자동으로 찍기」
--   ② 칸에 놓기 — 배운 쓰는 스킬(다음 차수가 잇는 앞의 것은 빼고)이 칸에 없으면 스킬 창 → 차수 탭 → 그 스킬 → 화면 아래의 빈 칸(또는 이제 안 쓰는 스킬의 칸)을 누른다
--      (ui/quickEdit.luau의 「눌러서 놓기」 — 사람이 하는 것과 같은 단추를 손가락(finger.luau)으로 누른다). 놓였는지 칸을 보고 확인한다
--   ③ 싸우기 — 칸에 놓인 것의 키(slot:<칸>)를 누른다: 버프 · 극딜 버프는 걸려 있지 않고 다시 쓸 수 있을 때 · 생존기는 체력이 낮을 때 ·
--      공격은 보스전이면 큰 기술 · 바인드 · 소환 · 보스기부터, 사냥이면 소환 · 설치 · 사냥기부터(다시 쓰기가 남은 것은 건너뛴다)
--      · 사출기(온오프)는 한 번 켜 둔다(무니는 켜면 「검」 — 혼자 싸우는 AI라 딜러로: 제가 정한 것)
--   ④ 가방 — 지금 낀 것보다 좋은 장비(칸의 초록 ▲)는 가방(I) → 「장비」 탭 → 그 칸 → 「장착」 · 장비 탭이 거의 차면(빈 칸 2 이하) 가장 낮은 것을 「분해」 → 「분해」
--   · 각성기는 보스전에서 다시 쓸 수 있으면 — 검은 심장의 잔재(봉인 기믹)에서는 심장을 깨는 데 아껴 둔다(보스 손 botBoss.luau가 부른다)
--  적는 것(이상한 것): 창의 단추를 찾지 못함 · 눌렀는데 칸에 놓이지 않음 · 찍기를 눌렀는데 포인트가 그대로 · 칸의 키를 눌렀는데 아무 일도 없음(그 기술 이름 · 횟수)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local CLASSES = require(lune.data["classes.generated"])
local UI = require(lune.data["ui.generated"])
local Quick = require(lune.ui.quick)
local KitSim = require(lune.sim.kit)
local Windows = require(script.Parent.ui.windows)
local QuickEdit = require(script.Parent.ui.quickEdit)
local SkillWindow = require(script.Parent.ui.skillWindow)
local Touch = require(script.Parent.touch)
local Finger = require(script.Parent.finger)
local BagWindow = require(script.Parent.ui.bagWindow)
local Items = require(lune.sim.items)

local WORDS = UI.skillWords
local STAT_AUTO = "자동으로 찍기" -- (ui/statWindow.luau의 단추 글)
local W = UI.words -- 장착 · 분해(가방의 상세 판)
local GEAR_TAB = Items.data.BAG.tabs[1] -- 가방의 「장비」 탭

local BotSlots = {}
BotSlots.__index = BotSlots

-- 정한 수(제가 정한 것): 창의 단추를 누르는 간격(초) · 같은 버프를 다시 누르지 않는 시간(초) · 생존기를 쓰는 체력(몫) ·
--  눌렀는데 아무 일도 없던 기술을 건너뛰는 시간(초) · 할 일(찍기 · 놓기)을 다시 보는 간격(초) · 할 일을 하려면 몬스터가 이만큼 떨어져 있어야(점)
--  보스전에서 이만큼(초) 넘게 몸을 묶는 기술은 때릴 틈에만(잰 값 — 예고가 뜰 때 움직이지 못한다: 2026-12-14 검은 뿔 블랙박스 「암살 연계」) ·
--  자리를 지킬 때 쓰는 기술이 몸을 옮겨도 되는 거리(점) · 보스의 예고 동안 기술이 풀린 뒤 남겨 둘 초(걷거나 뛸 틈) · 아직 재지 않은 기술의 묶는 초(어림)
BotSlots.TUNE = { gap = 0.35, buffAgain = 10, guardHp = 0.4, failSkip = 1.5, look = 3, calm = 140, longLock = 0.7, still = 6, react = 0.6, lockGuess = 0.5 }

-- 갈래 → 쓰는 법: hit = 공격 · buff = 걸어 두는 것 · guard = 체력이 낮을 때 · toggle = 한 번 켠다 · awaken = 보스전 · move = 칸에만(걸음은 AI의 몫)
local USE = {
	mob = "hit",
	boss = "hit",
	attack = "hit",
	nuke = "hit",
	bind = "hit",
	install = "hit",
	summon = "hit",
	crystal = "hit",
	buff = "buff",
	party = "buff",
	burst = "buff",
	guard = "guard",
	toggle = "toggle",
	awaken = "awaken",
	move = "move",
}
-- 칸에 놓는 차례(칸이 모자라면 앞의 것부터)
local PLACE = { "toggle", "awaken", "burst", "nuke", "boss", "mob", "attack", "bind", "summon", "install", "crystal", "buff", "party", "guard", "move" }
-- 공격의 차례: 보스전 · 사냥
local HIT_BOSS = { "nuke", "bind", "summon", "install", "boss", "attack", "crystal", "mob" }
local HIT_HUNT = { "summon", "install", "mob", "attack", "crystal", "nuke", "boss", "bind" }
local RANK = {}
for i, k in PLACE do
	RANK[k] = i
end

function BotSlots.new(bot)
	local self = setmetatable({}, BotSlots)
	self.bot = bot
	self.info = nil :: any -- [스킬] = { type, job(차수 탭의 job), tab(탭의 차례), idx(탭 안의 칸), name, replaces }
	self.infoFor = nil :: string?
	self.chore = nil :: any -- 하는 중인 창 일 { kind, steps, i, at, ... }
	self.failUntil = {} :: { [string]: number }
	self.failN = {} :: { [string]: number }
	self.failBy = {} :: { [string]: number } -- 눌렀는데 아무 일도 없던 기술 → 횟수
	self.lock = {} :: { [string]: number } -- 그 기술이 몸을 묶는 시간(잰 것 — 가장 긴 것)
	self.shift = {} :: { [string]: number } -- 그 기술이 몸을 옮기는 거리(잰 것 — 가장 먼 것: 섬영 · 무영 섬처럼 순간이동하는 베기)
	self.run = nil :: any -- 지금 몸을 묶고 있는 기술 { id, skill, t0 }
	self.pressed = nil :: any -- 마지막으로 누른 칸 { id, at, cd, skill }
	self.buffAt = {} :: { [string]: number }
	self.toggleAt = -99
	self.touchSaid = false
	self.gearSkip = {} :: { [any]: boolean } -- 장착 · 분해를 못 한 장비(다시 하지 않는다)
	self.stats = { placed = 0, spAuto = 0, apAuto = 0, presses = 0, fails = 0, equipped = 0, dismantled = 0 }
	return self
end

-- ---------- 내 직업의 스킬 ----------
function BotSlots:skills()
	local st = self.bot.state
	if self.infoFor ~= st.who then
		local cls = CLASSES.classes[st.who]
		local info = {}
		if cls then
			for t, tier in cls.tiers do
				for i, sk in tier.skills do
					info[sk.id] = { type = sk.type, job = tier.job, tab = t, idx = i, name = sk.name, replaces = sk.replaces }
				end
			end
			local aw = cls.awaken
			if aw then
				info[aw.id] = { type = "awaken", job = 5, tab = #cls.tiers + 1, idx = 1, name = aw.name }
			end
		end
		self.info, self.infoFor = info, st.who
	end
	return self.info
end

local function slotList(st)
	return if Touch.on then st.touchSlots else st.slots
end
local function keyOf(i: number): string
	return (if Touch.on then "tslot:" else "slot:") .. i
end

-- 칸에 놓인 스킬인가(물약 · 펫 · 탈것 · 시퀀스 · 점프가 아닌 것)
local function isSkill(what: any): boolean
	return typeof(what) == "string" and not Quick.item(what) and not Quick.ride(what) and not Quick.act(what) and not string.match(what, "seq_")
end

-- 그 스킬이 놓인 칸(없으면 nil)
function BotSlots:slotOf(id: string): number?
	local list = slotList(self.bot.state)
	return list and Quick.find(list, id)
end

-- 그 기술을 누르는 키: 칸의 키(없으면 1차 기술의 키 — 사냥기 · 보스기 · 이동기는 칸 없이도 키가 있다) · 없으면 nil
function BotSlots:actionOf(id: string): string?
	local i = self:slotOf(id)
	if i then
		return keyOf(i)
	end
	local COMBAT = require(lune.data["combat.generated"])
	if COMBAT.skills[id] then
		return "skill:" .. id
	end
	return nil
end

-- 칸에 있었으면 하는 것: 배운 쓰는 스킬 — 배운 다음 차수의 스킬이 그 자리를 잇는 것은 뺀다. 놓는 차례대로
function BotSlots:want(): { string }
	local st = self.bot.state
	local me = st.me
	local info = self:skills()
	local learned = function(id)
		return (me.skills[id] or 0) > 0
	end
	local replaced = {}
	for id, s in info do
		if s.replaces and learned(id) then
			replaced[s.replaces] = true
		end
	end
	local list = {}
	for id, s in info do
		if USE[s.type] and learned(id) and not replaced[id] and QuickEdit.info(id, s.type).state == "ok" then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = RANK[info[a].type] or 99, RANK[info[b].type] or 99
		if ra ~= rb then
			return ra < rb
		end
		if info[a].job ~= info[b].job then
			return info[a].job > info[b].job
		end
		return a < b
	end)
	return list
end

-- 칸에 놓을 것 하나와 그 칸: 아직 칸에 없는 것 → 빈 칸 · 그것도 없으면 이제 안 쓰는 스킬의 칸(물약 · 펫 · 탈것은 건드리지 않는다)
function BotSlots:nextPlace(): (string?, number?)
	local st = self.bot.state
	local slots = slotList(st)
	if not slots then
		return nil, nil
	end
	local want = self:want()
	local wanted = {}
	for _, id in want do
		wanted[id] = true
	end
	for _, id in want do
		if not Quick.find(slots, id) and (self.failN["place:" .. id] or 0) < 2 then
			for j = 1, Quick.N do
				if not slots[j] then
					return id, j
				end
			end
			for j = 1, Quick.N do
				if isSkill(slots[j]) and not wanted[slots[j]] then
					return id, j
				end
			end
			return nil, nil -- 칸이 모두 쓰는 것으로 찼다
		end
	end
	return nil, nil
end

-- 찍을 스킬 포인트가 남은 차수(탭의 차례)
function BotSlots:spTab(): number?
	local me = self.bot.state.me
	local cls = CLASSES.classes[self.bot.state.who]
	if not me or not cls or (self.failN.sp or 0) >= 3 then
		return nil
	end
	local job = SkillWindow.jobOf(me)
	for t, tier in cls.tiers do
		if tier.job <= job then
			local pool = if me.sps then me.sps[tier.job] or 0 else (if t == 1 then me.sp or 0 else 0)
			if pool > 0 then
				return t
			end
		end
	end
	return nil
end

-- ---------- 창 일(찍기 · 놓기) ----------
-- 이 장에 창 일을 하는가(그러면 AI는 서서 기다린다). 보스전 · 몬스터 곁 · 공중 · 기술 중이면 하지 않는다(사람도 한가할 때 고친다)
function BotSlots:busy(boss: boolean): boolean
	local bot = self.bot
	local st = bot.state
	if self.chore then
		return self:runChore()
	end
	if boss or not st.body.ground or st.skill or not bot:every("slotLook", BotSlots.TUNE.look) then
		return false
	end
	if bot.job and bot.job.errand then
		return false -- (마을 일 — 상점 · 대장장이 창과 가방이 열려 있다: 그 일이 끝난 뒤에. 2026-12-14 상점 창이 열린 채 가방의 탭을 찾다 「없음」을 적었다)
	end
	if Touch.on then
		if not self.touchSaid then
			self.touchSaid = true
			bot:line("폰 화면: 칸 놓기 · 찍기는 하지 않음(PC 화면만)")
		end
		return false
	end
	for _, m in bot:mobList() do
		if math.abs(m.x - st.body.x) < BotSlots.TUNE.calm and math.abs(m.y - st.body.y) < 60 then
			return false
		end
	end
	local tab = self:spTab()
	if tab then
		self:start({ kind = "sp", tab = tab, before = self:spLeft() })
		return true
	end
	if (st.me.ap or 0) > 0 and (self.failN.ap or 0) < 3 then
		self:start({ kind = "ap", before = st.me.ap })
		return true
	end
	local id, j = self:nextPlace()
	if id then
		self:start({ kind = "place", id = id, slot = j })
		return true
	end
	local what, i = self:gearWork()
	if what then
		local it = st.bag.gear[i]
		self:start({ kind = what, cell = i, id = it.id, slot = it.slot, name = Items.name and Items.name(it) or tostring(it.slot) })
		return true
	end
	return false
end

-- 가방의 장비로 할 일: 지금 낀 것보다 좋은 것(칸의 초록 ▲ — BagWindow.better) = 「장착」 · 장비 탭이 거의 찼으면(빈 칸 2 이하) 가장 낮은 것 하나 = 「분해」
--  (사람처럼 — 그 전에는 가방이 차면 퀘스트 보상을 받지 못하고 미뤘다: S745 「가방이 가득 차 돌려주지 못하고 미룬 퀘스트」)
function BotSlots:gearWork(): (string?, number?)
	local st = self.bot.state
	local bag, me = st.bag, st.me
	if not bag or not bag.gear or not bag.size or not me then
		return nil, nil
	end
	for i = 1, bag.size do
		local it = bag.gear[i]
		if it and not self.gearSkip[it.id] and BagWindow.better(me, bag, it) then
			return "equip", i
		end
	end
	local used = 0
	for i = 1, bag.size do
		if bag.gear[i] then
			used += 1
		end
	end
	if bag.size - used > 2 then
		return nil, nil
	end
	local worst, wi = nil, nil
	for i = 1, bag.size do
		local it = bag.gear[i]
		if it and not it.lock and not self.gearSkip[it.id] and it.slot ~= "gem" and not BagWindow.better(me, bag, it) then -- (룬은 분해하지 않는다 — S792)
			local a, b = (it.stage or 0) * 10 + (it.q or 0), if worst then (worst.stage or 0) * 10 + (worst.q or 0) else math.huge
			if a < b then
				worst, wi = it, i
			end
		end
	end
	if wi then
		return "dismantle", wi
	end
	return nil, nil
end

function BotSlots:spLeft(): number
	local me = self.bot.state.me
	local n = me.sp or 0
	if me.sps then
		n = 0
		for _, v in me.sps do
			n += v
		end
	end
	return n
end

function BotSlots:start(c)
	c.i, c.at = 1, self.bot.t
	self.chore = c
	self.bot:releaseAll()
	self.bot.doing = if c.kind == "sp" then "스킬 찍기" elseif c.kind == "ap" then "능력치 찍기" elseif c.kind == "equip" then "장비 바꾸기" elseif c.kind == "dismantle" then "장비 분해" else "퀵슬롯에 놓기"
end

-- 창 일을 그만둔다(까닭이 있으면 이상한 것으로)
function BotSlots:finish(why: string?, detail: string?)
	local c = self.chore
	self.chore = nil
	if why then
		local key = if c.kind == "place" then "place:" .. c.id else c.kind
		self.failN[key] = (self.failN[key] or 0) + 1
		if c.kind == "equip" or c.kind == "dismantle" then
			self.gearSkip[c.id] = true
		end
		self.bot:issue(why, detail or "")
	end
	QuickEdit.pick(nil)
	for _, w in { "skill", "stat", "bag" } do
		if Windows.isOpen(w) then
			Windows.close(w)
		end
	end
end

-- 창의 단추 하나: 찾았으면 누르고 true · 못 찾으면 까닭
local function tapButton(e): (boolean, string?)
	return Finger.tap(e)
end

-- 창 일의 한 걸음(간격마다)
function BotSlots:runChore(): boolean
	local bot = self.bot
	local st = bot.state
	local c = self.chore
	if bot.t - c.at < BotSlots.TUNE.gap then
		return true
	end
	c.at = bot.t
	if st.dead or bot.bossHand and bot.bossHand:boss() then
		self:finish()
		return false
	end
	local info = self:skills()
	if c.kind == "equip" or c.kind == "dismantle" then
		return self:gearStep(c)
	end
	if c.kind == "ap" then
		if c.i == 1 then
			if not Windows.isOpen("stat") then
				bot:tap("win:stat")
			end
			c.i = 2
		elseif c.i == 2 then
			if not Windows.isOpen("stat") then
				c.tries = (c.tries or 0) + 1
				if c.tries <= 2 then
					bot:tap("win:stat")
					return true
				end
				return self:finish("창이 열리지 않음", "능력치 창(P)") or false
			end
			local ok, why = Finger.press(STAT_AUTO)
			if not ok then
				return self:finish("창의 단추를 누를 수 없음", ("능력치 창 「%s」 — %s"):format(STAT_AUTO, tostring(why))) or false
			end
			c.i = 3
		elseif c.i <= 6 then
			if (st.me.ap or 0) < c.before then
				self.stats.apAuto += 1
				bot:line(("능력치 찍기: 점수 %d → %d"):format(c.before, st.me.ap or 0))
				self:finish()
				return false
			end
			c.i += 1 -- (서버의 답을 조금 기다린다)
		else
			return self:finish("찍기를 눌렀는데 점수가 그대로", ("능력치 점수 %d"):format(c.before)) or false
		end
		return true
	end
	-- 스킬 창: 열고 → 그 차수 탭
	local tab = if c.kind == "sp" then c.tab else info[c.id].tab
	local job = if c.kind == "sp" then CLASSES.classes[st.who].tiers[tab].job else info[c.id].job
	if c.i == 1 then
		if not Windows.isOpen("skill") then
			bot:tap("win:skill")
		end
		c.i = 2
		return true
	elseif c.i == 2 then
		if not Windows.isOpen("skill") then
			-- (누른 키를 게임이 그 장에 읽지 않았을 수 있다 — 두 번 더 누른다)
			c.tries = (c.tries or 0) + 1
			if c.tries <= 2 then
				bot:tap("win:skill")
				return true
			end
			return self:finish("창이 열리지 않음", "스킬 창(K)") or false
		end
		local e = Finger.find(nil, { name = "Hit", parent = "Tier" .. job })
		local ok, why = tapButton(e)
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("스킬 창의 탭 %s — %s"):format(tostring(WORDS.tabs[job] or job), tostring(why))) or false
		end
		c.i = 3
		return true
	end
	if c.kind == "sp" then
		if c.i == 3 then
			local ok, why = Finger.press(WORDS.auto)
			if not ok then
				return self:finish("창의 단추를 누를 수 없음", ("스킬 창 「%s」(탭 %s) — %s"):format(WORDS.auto, tostring(WORDS.tabs[job] or job), tostring(why))) or false
			end
			c.i = 4
		elseif c.i <= 7 then
			if self:spLeft() < c.before then
				self.stats.spAuto += 1
				bot:line(("스킬 찍기(탭 %s): 포인트 %d → %d"):format(tostring(WORDS.tabs[job] or job), c.before, self:spLeft()))
				self:finish()
				return false
			end
			c.i += 1
		else
			return self:finish("찍기를 눌렀는데 포인트가 그대로", ("탭 %s · 포인트 %d"):format(tostring(WORDS.tabs[job] or job), c.before)) or false
		end
		return true
	end
	-- 놓기: 그 스킬 → 칸
	local s = info[c.id]
	if c.i == 3 then
		local e = Finger.find(nil, { name = "Pick", parent = "Skill" .. s.idx })
		if e and not string.find(e.text, s.name, 1, true) then
			return self:finish("스킬 창의 칸 글이 다름", ("%s 자리에 「%s」"):format(s.name, e.text)) or false
		end
		local ok, why = tapButton(e)
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("스킬 창의 「%s」 — %s"):format(s.name, tostring(why))) or false
		end
		c.i = 4
	elseif c.i == 4 then
		if QuickEdit.picked() ~= c.id then
			return self:finish("스킬을 골랐는데 칸이 반짝이지 않음", ("%s · 스킬 창 %s · 놓을 수 있나 %s · 고른 것 %s"):format(
				s.name, if Windows.isOpen("skill") then "열림" else "닫힘", tostring(QuickEdit.info(c.id).state), tostring(QuickEdit.picked()))) or false
		end
		local e = Finger.find(nil, { name = "Hit", parent = "Slot" .. c.slot })
		local ok, why = tapButton(e)
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("퀵슬롯 %d칸 — %s"):format(c.slot, tostring(why))) or false
		end
		c.i = 5
	else
		local slots = slotList(st)
		if slots and slots[c.slot] == c.id then
			self.stats.placed += 1
			bot:line(("퀵슬롯 %d칸에 「%s」"):format(c.slot, s.name))
			self:finish()
			return false
		end
		return self:finish("눌렀는데 칸에 놓이지 않음", ("「%s」 → %d칸"):format(s.name, c.slot)) or false
	end
	return true
end

-- 가방 일의 한 걸음: 가방(I) → 「장비」 탭 → 그 칸 → 「장착」 · 「분해」(분해는 한 번 더 묻는다 — 「분해」) → 됐는지 본다
function BotSlots:gearStep(c): boolean
	local bot = self.bot
	local st = bot.state
	local bag = st.bag
	local label = if c.kind == "equip" then W.equip else W.dismantle
	if c.i == 1 then
		if not Windows.isOpen("bag") then
			bot:tap("win:bag")
		end
		c.i = 2
	elseif c.i == 2 then
		if not Windows.isOpen("bag") then
			c.tries = (c.tries or 0) + 1
			if c.tries <= 2 then
				bot:tap("win:bag")
				return true
			end
			return self:finish("창이 열리지 않음", "가방(I)") or false
		end
		local ok, why = Finger.press(GEAR_TAB, { win = "bag" })
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("가방의 「%s」 탭 — %s"):format(GEAR_TAB, tostring(why))) or false
		end
		c.i = 3
	elseif c.i == 3 then
		local it = bag and bag.gear and bag.gear[c.cell]
		if not it or it.id ~= c.id then
			self:finish() -- (그 사이 칸이 바뀌었다 — 다음에 다시 본다)
			return false
		end
		local e = Finger.find(nil, { name = "Hit", attr = { "bagSlot", c.cell }, win = "bag" })
		if not e and not c.rolled then
			-- 아래 줄에 있어 가려졌다: 사람처럼 굴려서 보이게
			c.rolled = true
			Finger.reveal(function(d)
				return d:GetAttribute("bagSlot") == c.cell
			end)
			return true
		end
		local ok, why = Finger.tap(e)
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("가방의 %d째 칸 — %s"):format(c.cell, tostring(why))) or false
		end
		c.i = 4
	elseif c.i == 4 then
		local ok, why = Finger.press(label, { notParent = "Bulk" })
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("가방 「%s」(%s) — %s"):format(label, tostring(c.name), tostring(why))) or false
		end
		c.i = if c.kind == "dismantle" then 5 else 6
	elseif c.i == 5 then
		-- 분해는 한 번 더 묻는다(「이 장비를 분해할까요?」 · 분해 · 취소)
		local ok, why = Finger.press(label, { notParent = "Bulk" })
		if not ok then
			return self:finish("창의 단추를 누를 수 없음", ("분해를 묻는 「%s」 — %s"):format(label, tostring(why))) or false
		end
		c.i = 6
	elseif c.i <= 10 then
		local done = false
		if c.kind == "equip" then
			local worn = bag and bag.equip and bag.equip[c.slot]
			done = worn ~= nil and worn.id == c.id
		else
			done = true
			for _, it in (bag and bag.gear) or {} do
				if it and it.id == c.id then
					done = false
				end
			end
		end
		if done then
			if c.kind == "equip" then
				self.stats.equipped += 1
			else
				self.stats.dismantled += 1
			end
			bot:line(("%s: %s"):format(if c.kind == "equip" then "장착" else "분해", tostring(c.name)))
			self:finish()
			return false
		end
		c.i += 1 -- (서버의 답을 조금 기다린다)
	else
		return self:finish(if c.kind == "equip" then "눌렀는데 장착되지 않음" else "눌렀는데 분해되지 않음", tostring(c.name)) or false
	end
	return true
end

-- ---------- 싸우기: 칸의 키 ----------
-- 그 버프가 걸려 있는 남은 초(없으면 0)
function BotSlots:buffLeft(id: string): number
	local st = self.bot.state
	local passed = (st.now or 0) - (st.buffAt or st.now or 0)
	for _, b in st.buffs or {} do
		if b.id == id then
			return math.max(0, (b.t or 0) - passed)
		end
	end
	return 0
end

-- 누른 칸의 키가 무슨 일을 했나(장마다 — debugBot.luau Bot:step): 기술이 시작됐다 · 다시 쓰기가 걸렸다 · 버프가 걸렸다 · 사출기가 바뀌었다.
--  0.4초 안에 아무 일도 없으면 그 기술은 잠깐 건너뛴다 — 못 쓰는 것을 계속 누르느라 다른 것을 못 쓰지 않게(그 기술의 이름으로 센다 — 결과 줄)
function BotSlots:observe()
	local st = self.bot.state
	-- 몸을 묶는 시간을 잰다(기술이 끝나거나 다른 것으로 바뀔 때)
	local r = self.run
	if r and st.skill ~= r.skill then
		self.lock[r.id] = math.max(self.lock[r.id] or 0, self.bot.t - r.t0)
		self.shift[r.id] = math.max(self.shift[r.id] or 0, math.abs(st.body.x - r.x0))
		self.run = nil
	end
	local p = self.pressed
	if not p then
		return
	end
	if st.skill ~= nil and st.skill ~= p.skill and not self.run then
		self.run = { id = p.id, skill = st.skill, t0 = self.bot.t, x0 = p.x }
	end
	local kitOn = st.me and st.me.kit and st.me.kit.on
	if (st.cds[p.id] or 0) ~= p.cd or (st.skill ~= nil and st.skill ~= p.skill) or self:buffLeft(p.id) > p.buff + 0.5 or kitOn ~= p.on then
		self.pressed = nil
		return
	end
	if self.bot.t - p.at > 0.4 then
		self.pressed = nil
		self.failUntil[p.id] = self.bot.t + BotSlots.TUNE.failSkip
		self.stats.fails += 1
		self.failBy[p.id] = (self.failBy[p.id] or 0) + 1
	end
end

-- 지금의 칸들: 「칸 이름」(결과 줄 — 무엇으로 싸웠는지)
function BotSlots:slotText(): string
	local st = self.bot.state
	local slots = slotList(st) or {}
	local info = self:skills()
	local out = {}
	for i = 1, Quick.N do
		local what = slots[i]
		if what then
			local g = Quick.item(what)
			table.insert(out, ("%d %s"):format(i, if info[what] then info[what].name elseif g then tostring(g.name) else tostring(what)))
		end
	end
	return table.concat(out, " · ")
end

-- 아무 일 없던 것: 「이름 횟수」 많은 것부터
function BotSlots:failText(): string
	local info = self:skills()
	local list = {}
	for id, n in self.failBy do
		table.insert(list, { name = if info[id] then info[id].name else id, n = n })
	end
	table.sort(list, function(a, b)
		return a.n > b.n
	end)
	local out = {}
	for i = 1, math.min(5, #list) do
		table.insert(out, ("%s %d"):format(list[i].name, list[i].n))
	end
	return table.concat(out, " · ")
end

local function ready(self, id: string): boolean
	local st = self.bot.state
	return (st.me.skills[id] or 0) > 0 and (st.cds[id] or 0) <= st.clock and (self.failUntil[id] or 0) <= self.bot.t
end

-- 지금 누를 칸의 키 하나(없으면 nil). boss = 보스전 · mod = 그 보스의 기믹 ·
--  stay = 이 자리를 지킨다(기믹 자리 · 장판 곁): 몸을 옮기는 기술은 쓰지 않는다 — 잰 것만(아직 안 잰 것은 이 자리 밖에서 쓰며 잰다).
--  (2026-12-14 검은 심장의 잔재 블랙박스: 「만월」의 무덤돌 그림자(272 ± 20) 안에서 치다가 순간이동하는 베기로 235까지 옮겨져 두 번 쓰러졌다)
function BotSlots:pick(boss: boolean, mod: string?, stay: boolean?): (string?, string?)
	local bot = self.bot
	local st = bot.state
	local me = st.me
	if not me or not me.skills then
		return nil, nil
	end
	local info = self:skills()
	local slots = slotList(st) or {}
	local have = {} -- [갈래] = { 이름표 … }
	for i = 1, Quick.N do
		local id = slots[i]
		if isSkill(id) and info[id] then
			local t = info[id].type
			have[t] = have[t] or {}
			table.insert(have[t], id)
		end
	end
	-- 보스가 예고하는 동안: 치기 전에 몸이 풀리는 기술만(풀린 뒤 TUNE.react초는 걷거나 뛸 수 있게 — 사람도 경고를 보면 손을 멈춘다).
	--  (2026-12-14 검은 날개 블랙박스: 쉬지 않고 누른 「잔영 베기」에 묶여 「날개 바람」(물결 높이 38 — 뛰면 넘는다)이 떠날 때 뛰지 못하고 쓰러졌다)
	local strike = if boss and bot.bossHand then bot.bossHand:strikeIn() else nil
	local function fits(id: string): boolean
		return strike == nil or (self.lock[id] or BotSlots.TUNE.lockGuess) + BotSlots.TUNE.react <= strike
	end
	-- 사출기: 한 번 켠다
	local kit = me.kit
	for _, id in have.toggle or {} do
		if kit and not kit.on and bot.t - self.toggleAt > 3 and ready(self, id) and fits(id) then
			self.toggleAt = bot.t
			return id, "toggle"
		end
	end
	-- 버프 · 극딜 버프 · 파티 버프: 걸려 있지 않으면
	for _, t in { "burst", "buff", "party" } do
		for _, id in have[t] or {} do
			if ready(self, id) and fits(id) and self:buffLeft(id) <= 1 and bot.t - (self.buffAt[id] or -99) >= BotSlots.TUNE.buffAgain and (t ~= "burst" or boss) then
				self.buffAt[id] = bot.t
				return id, t
			end
		end
	end
	-- 생존기: 체력이 낮을 때
	if me.hp and me.maxHp and me.hp < me.maxHp * BotSlots.TUNE.guardHp then
		for _, id in have.guard or {} do
			if ready(self, id) then
				return id, "guard"
			end
		end
	end
	-- 각성기: 보스전(봉인 기믹의 보스는 심장에 아껴 둔다)
	if boss and mod ~= "seal" then
		for _, id in have.awaken or {} do
			if ready(self, id) and fits(id) then
				return id, "awaken"
			end
		end
	end
	-- 보스전: 몸을 오래 묶는 기술은 때릴 틈에만(보스가 휘청 · 포효 · 묶임 · 박힌 뿔처럼 움직이지 않는 패턴).
	--  (2026-12-14 블랙박스: 처음에는 「치는 중 · 막 쉬기 시작했을 때」도 썼다 — 풀려난 검은 날개는 쉬지 않고 다음 「날개 베기」(높이 36 — 뛰면 피한다)를 예고해,
	--   그 앞에 누른 「암살 연계」에 묶여 뛸 때를 놓치고 다섯 번 쓰러졌다)
	local longOk = true
	if boss and bot.bossHand then
		local _, _, open = bot.bossHand:bossNow()
		longOk = open
	end
	local face = { class = st.who, skills = me.skills, kit = me.kit or { on = false } }
	for _, t in (if boss then HIT_BOSS else HIT_HUNT) do
		for _, id in have[t] or {} do
			local still = not stay or (self.shift[id] ~= nil and self.shift[id] <= BotSlots.TUNE.still)
			if ready(self, id) and KitSim.faceOk(face, id) and still and fits(id) and (longOk or (self.lock[id] or 0) <= BotSlots.TUNE.longLock) then
				return id, t
			end
		end
	end
	return nil, nil
end

-- 칸의 키를 누른다(누른 것을 기억해 두었다가 다음에 아무 일도 없었는지 본다)
function BotSlots:press(id: string): boolean
	local action = self:actionOf(id)
	if not action then
		return false
	end
	local st = self.bot.state
	self.pressed = { id = id, at = self.bot.t, cd = st.cds[id] or 0, skill = st.skill, buff = self:buffLeft(id), on = st.me and st.me.kit and st.me.kit.on, x = st.body.x }
	self.stats.presses += 1
	self.bot:tap(action)
	return true
end

return BotSlots
