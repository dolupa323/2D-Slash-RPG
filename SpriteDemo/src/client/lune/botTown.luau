-- 마을 손 — 디버그 AI가 마을 일을 사람처럼 한다(2026-12-14 S746).
--  사용자 2026-12-14: "기믹도하게 설계해야지 보스뿐만아니라 모든요소에서 실제 유저처럼 플레이하고 디버깅가능해야해"
--  하는 것(콘텐츠 모드의 앞 — 사람은 사냥 · 보스 전에 물약을 채우고 장비를 강화한다):
--   · 물약 사기: 그 지역의 잡화 상인 앞에서 ↑ → 상점 창의 그 물약 줄 「사기」 → 수량 창의 「최대」 → 「사기」 → 가방의 물약이 늘었나
--   · 강화: 그 지역의 대장장이 앞에서 ↑ → 강화 탭의 고를 장비에서 장착한 무기 칸 → 「강화」(몇 번) → 결과가 왔나
--  길(주민에게 가기 · ↑)은 debugBot.luau의 콘텐츠 길이 한다. 여기는 창이 열린 뒤 단추를 누르는 손.
--  적는 것: 단추를 못 찾음 · 흐림 · 눌렀는데 아무 일도 없음(물약이 늘지 않음 · 강화의 답이 오지 않음) — 달돈 · 달가루가 모자란 것은 이상한 것이 아니다(결과에만 적는다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local SCENES = require(lune.data["scenes.generated"])
local Items = require(lune.sim.items)
local Bag = require(lune.sim.bag)
local Finger = require(script.Parent.finger)
local CountBox = require(script.Parent.ui.countBox)
local ForgeWindow = require(script.Parent.ui.forgeWindow)

local D = Items.data

local BotTown = {}
BotTown.__index = BotTown

-- 정한 수(제가 정한 것): 단추 사이(초) · 답을 기다리는 초 · 한 번에 강화를 누르는 횟수 · 물약이 이만큼보다 적으면 산다
BotTown.TUNE = { gap = 0.35, wait = 4, enhance = 3, potionLow = 50 }

function BotTown.new(bot)
	local self = setmetatable({}, BotTown)
	self.bot = bot
	self.stats = { bought = 0, enhanced = 0, tries = 0 }
	return self
end

local function baseOf(key: string): string
	return SCENES.base(key) or key
end

-- 그 일을 하는 주민이 있는 맵(지금 지역의 것 — 없으면 첫 마을의 것): 주민 이름표 → 맵
local function npcScene(kind: string, region: string?): (string?, string?)
	local first, firstNpc = nil, nil
	local keys = {}
	for key in SCENES.scenes do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local sc = SCENES.scenes[key]
		for _, n in sc.npcs or {} do
			if D.NPCDO[n.id] == kind then
				if sc.region == region then
					return key, n.id
				end
				if not first or (sc.region == "r1" and SCENES.scenes[first].region ~= "r1") then
					first, firstNpc = key, n.id
				end
			end
		end
	end
	return first, firstNpc
end
BotTown.npcScene = npcScene -- (디버그 AI의 마을 일 — 눈길 질주 · 의자가 걸어갈 마을: 2026-12-18 S799)

-- 내 레벨에 맞는 물약(상점에서 살 수 있는 가장 좋은 것)
function BotTown:potionStock()
	local level = self.bot.state.me.level
	local best = nil
	for _, s in D.STOCK do
		if s.npc == "merchant" and s.goods and string.match(tostring(s.goods), "^potion%d") and level >= (s.from or 1) then
			if not best or (s.from or 1) > (best.from or 1) then
				best = s
			end
		end
	end
	return best
end

-- 콘텐츠 모드의 마을 일들(이 레벨 · 이 지역에서)
function BotTown:jobs()
	local st = self.bot.state
	local here = SCENES.scenes[baseOf(st.sceneKey or "")]
	local region = here and here.region
	local out = {}
	local stock = self:potionStock()
	if stock then
		local scene, npc = npcScene("shop", region)
		if scene then
			table.insert(out, { kind = "shop", errand = true, id = "shop", name = "물약 사기(" .. tostring(stock.name) .. ")", scene = scene, npc = npc, win = "shop", stock = stock })
		end
	end
	if st.me.level >= D.OPEN.forge then
		local scene, npc = npcScene("smith", region)
		if scene then
			table.insert(out, { kind = "forge", errand = true, id = "forge", name = "강화(대장장이)", scene = scene, npc = npc, win = "forge" })
		end
	end
	return out
end

-- 창이 열린 뒤 한 장: 아직 하는 중이면 nil · 끝났으면 결과 글, 이상한 것이면 둘째로 그 까닭
function BotTown:work(job): (string?, string?)
	local bot = self.bot
	if (job.nextAt or 0) > bot.t then
		return nil
	end
	job.nextAt = bot.t + BotTown.TUNE.gap
	if job.kind == "shop" then
		return self:shopStep(job)
	elseif job.kind == "forge" then
		return self:forgeStep(job)
	end
	return "할 일 없음"
end

-- 물약 사기: 줄의 「사기」 → 수량 창 「최대」 → 「사기」 → 가방의 수가 늘었나
function BotTown:shopStep(job): (string?, string?)
	local st = self.bot.state
	local stock = job.stock
	local have = Bag.countIn(st.bag, stock.goods)
	job.step = job.step or "row"
	if job.step == "row" then
		local price = Items.stockPrice(stock, st.me.level)
		if (st.me.money or 0) < price then
			return ("달돈이 모자라 사지 않음(가진 것 %d · 값 %d)"):format(st.me.money or 0, price)
		end
		job.have0 = have
		local e = Finger.find(nil, { name = "Hit", attr = { "stock", stock.id }, win = "shop" })
		if not e and not job.revealed then
			job.revealed = true
			Finger.reveal(function(d)
				return d.Name == "Buy" and d:GetAttribute("stock") == stock.id
			end)
			return nil
		end
		local ok, why = Finger.tap(e)
		if not ok then
			return "단추를 누르지 못함", ("상점 「%s」 줄의 「사기」 — %s"):format(stock.name, tostring(why))
		end
		self.bot:line(("누름: 상점 「%s」 줄의 「사기」(%d, %d)"):format(stock.name, e.x, e.y))
		job.step, job.at = "count", self.bot.t
		return nil
	elseif job.step == "count" then
		if not CountBox.shown() then
			if have > (job.have0 or 0) then
				job.step = "check" -- (수량 창 없이 바로 산 것 — 한 개씩 파는 물건 · 살 수 있는 것이 하나뿐)
				return nil
			end
			if self.bot.t - job.at > BotTown.TUNE.wait then
				return "수량 창이 뜨지 않음", ("상점 「%s」의 「사기」를 눌렀는데 수량 창이 뜨지 않음(달돈 %d · 가방의 소비 칸 %s)"):format(
					stock.name, st.me.money or 0, tostring(Bag.roomInView(st.bag, stock.goods)))
			end
			return nil
		end
		local ok, why = Finger.press(nil, { name = "Hit", parent = "Max" })
		if not ok then
			return "단추를 누르지 못함", ("수량 창의 「최대」 — %s"):format(tostring(why))
		end
		job.step = "yes"
		return nil
	elseif job.step == "yes" then
		local ok, why = Finger.press(nil, { name = "Hit", parent = "Yes" })
		if not ok then
			return "단추를 누르지 못함", ("수량 창의 「사기」 — %s"):format(tostring(why))
		end
		job.step, job.at = "check", self.bot.t
		return nil
	elseif job.step == "check" then
		if have > (job.have0 or 0) then
			self.stats.bought += have - job.have0
			return ("%s %d개 삼(%d → %d)"):format(stock.name, have - job.have0, job.have0, have)
		end
		if self.bot.t - job.at > BotTown.TUNE.wait then
			return "사지 못함", ("상점 「%s」 — 수량 창의 「사기」를 눌렀는데 가방의 수가 그대로 %d"):format(stock.name, have)
		end
	end
	return nil
end

-- 장착한 무기(없으면 장착한 첫 장비) — 강화 탭의 고를 장비에서 몇째 칸인가
local function weaponPick(bag)
	local list = ForgeWindow.choices(bag)
	local pick = nil
	for i, c in list do
		if c.worn and c.it.slot == "weapon" then
			return i, c.it
		end
		if c.worn and not pick then
			pick = i
		end
	end
	if pick then
		return pick, list[pick].it
	end
	return nil, nil
end

-- 강화: 무기 칸 → 「강화」 → 답(성공 · 실패 · 떨어짐 · 까닭)
function BotTown:forgeStep(job): (string?, string?)
	local st = self.bot.state
	local bag = st.bag
	local ui = st.ui
	job.step = job.step or "pick"
	job.n = job.n or 0
	if job.step == "pick" then
		local i, it = weaponPick(bag)
		if not i then
			return "장착한 장비가 없어 강화하지 않음"
		end
		job.item = it.id
		if ui.forgeTarget == it.id then
			job.step = "go"
			return nil
		end
		local e = Finger.find(nil, { name = "Hit", attr = { "forgePick", i }, win = "forge" })
		if not e and not job.revealed then
			job.revealed = true
			Finger.reveal(function(d)
				return d:GetAttribute("forgePick") == i
			end)
			return nil
		end
		local ok, why = Finger.tap(e)
		if not ok then
			return "단추를 누르지 못함", ("대장장이 창 강화 탭의 장비 칸 %d — %s"):format(i, tostring(why))
		end
		job.step, job.at = "picked", self.bot.t
		return nil
	elseif job.step == "picked" then
		if ui.forgeTarget == job.item then
			job.step = "go"
		elseif self.bot.t - job.at > BotTown.TUNE.wait then
			return "장비가 올라가지 않음", "대장장이 창 강화 탭 — 장비 칸을 눌렀는데 위의 칸에 올라가지 않음"
		end
		return nil
	elseif job.step == "go" then
		if job.n >= BotTown.TUNE.enhance then
			return ("강화 %d번 눌러 봄"):format(job.n)
		end
		local e = Finger.find(nil, { name = "Hit", parent = "Go", win = "forge" })
		if e and e.t:GetAttribute("off") then
			-- 흐린 「강화」: 달가루가 모자라거나 상한 — 사람도 누르지 못한다(이상한 것이 아니다)
			return if job.n > 0 then ("강화 %d번 — 더는 할 수 없음(흐린 단추)"):format(job.n) else "강화할 수 없음(흐린 단추 — 달가루 · 상한)"
		end
		local ok, why = Finger.tap(e)
		if not ok then
			return "단추를 누르지 못함", ("대장장이 창의 「강화」 — %s"):format(tostring(why))
		end
		job.n += 1
		self.stats.tries += 1
		job.step, job.at = "wait", self.bot.t
		return nil
	elseif job.step == "wait" then
		if ui.forgeResult or ui.forgeWhy then
			if ui.forgeResult then
				self.stats.enhanced += 1
			end
			local it = nil
			for _, e in ForgeWindow.choices(bag) do
				if e.it.id == job.item then
					it = e.it
				end
			end
			self.bot:line(("강화: %s%s"):format(tostring(ui.forgeResult or ui.forgeWhy), if it and it.star then (" → ★" .. it.star) else ""))
			-- 연출(망치 세 번)이 끝나고 단추가 다시 켜질 때까지
			job.step, job.at = "after", self.bot.t
			return nil
		end
		if self.bot.t - job.at > BotTown.TUNE.wait then
			return "강화의 답이 오지 않음", ("대장장이 창의 「강화」를 눌렀는데 %d초 동안 결과가 없음"):format(BotTown.TUNE.wait)
		end
		return nil
	elseif job.step == "after" then
		local e = Finger.find(nil, { name = "Hit", parent = "Go", win = "forge" })
		if self.bot.t - job.at > 2.5 or (e and not e.t:GetAttribute("off") and self.bot.t - job.at > 1.5) then
			job.step = "go"
		end
		return nil
	end
	return nil
end

return BotTown
