-- 「달의 계승자」 — 보상: 화면이 적는 것 = 서버가 실제로 주는 것(2026-11-21 사용자: "퀘스트 보상과 실제 표시 글씨가 다른게 없는지").
--  보는 것:
--   ① 받을 수 있는 퀘스트 모두 x 다섯 직업: 퀘스트 창의 보상 조각(client/lune/ui/questWindow.luau QuestWindow.rewardParts)과 Hero.questDone이 실제로 넣어 준 것(경험치 · 달돈 · 물약 · 귀환 주문서 · 장비 · 전직)이 같다 —
--      적힌 것은 다 들어오고, 적히지 않은 것은 들어오지 않는다. 창고 칸은 계정에 한 번이라는 말까지 적혀 있다(둘째 캐릭터에게는 늘지 않는다 — 시험 57 ⑥이 계정의 셈을 본다).
--   ② 대사 속의 약속: 「창고를 열어 준다」처럼 일어나지 않는 일을 말하지 않는다(창고는 처음부터 열려 있다 — 공방 design/items.js OPEN.store = 1) · reward.open은 실제로 하는 일이 있는 것(모험의 서)뿐이다.
--   ③ 업적: 창의 보상 그림(AchieveWindow.rewards — 둘까지)이 보상의 가짓수를 다 담고, Gift.give가 그 수 그대로 준다.
--   ④ 출석: 칸마다 Gift.text(창의 「받을 것」 줄)의 수 = Gift.give가 준 것.
--   ⑤ 모험의 서: 보상 칸은 그림 하나뿐이라 두 가지를 주는 단계는 아래 줄(TomeWindow.nextText)에 모두 적힌다 = Bond.claimTome이 준 것.
--   ⑥ 일일 의뢰: 창이 받는 보상(Daily.view의 pay) = Daily.turnIn이 준 것(게시판마다 · 레벨 넷).
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Gift = req("ReplicatedStorage/shared/lune/sim/gift")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
do -- 출현을 기다리는 보스(용암 거인)는 출현한 것으로 본다(그 보스 퀘스트도 본다 — 출현 전의 닫힘은 시험 125)
	local Reveal = req("ReplicatedStorage/shared/lune/sim/reveal")
	for id in Reveal.at do
		Reveal.at[id] = Reveal.clock() - 1
	end
	Reveal.at.lavagiant = Reveal.clock() - 1
	Reveal.at.firstdragon = Reveal.clock() - 1 -- (2026-11-27 — 6지역을 열며 「해가 지지 않는 도성」 뒤의 잔재 보스 퀘스트 「달이 다시 찰 때」가 받을 수 있는 것이 되었다: 출현 11-27 23:00 전에 돌려도)
end
-- (screen modules are loaded without a screen: the Ui toolkit is a light stand-in -- only the pure reward functions are called)
do
	local pixelText = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.Register("body", KIT.font.body, {})
	MOCK("Client/lune/ui/ui", {
		COLOR = setmetatable({}, { __index = function(_, k) return k end }),
		M = { small = 10, body = 12, button = 26, smallLine = 13, bodyLine = 16 },
		measure = function(text) return (pixelText.Measure(text, "small")) end,
	})
	MOCK("Client/lune/stage", { REF_W = 960, ratio = 1, touchLike = function() return false end })
end
local QuestWindow = req("Client/lune/ui/questWindow")

local CLASSES = { "axion", "riven", "reaper", "mooni", "salamander" }
local function totalXp(h): number
	local sum = h.xp
	for L = 1, h.level - 1 do
		sum += N.xpNeed(L)
	end
	return sum
end
local function gearCount(h): number
	local n = 0
	for i = 1, Bag.size(h) do
		if h.gear[i] then
			n += 1
		end
	end
	return n
end

-- ---- ① 퀘스트 ----
local done, withPotion, withScroll, withGear, withStore = 0, 0, 0, 0, 0
for qi, def in Quests.list do
	if not def.playable then
		continue
	end
	for ci, class in if def.cls then { def.cls } else CLASSES do -- (직업마다 다른 줄은 그 직업으로 — 아르테: 2026-12-24)
		local h = Hero.new(175000 + qi * 10 + ci, class)
		h.level = math.max(def.lv, 1)
		local a, guard = def.after, 0
		while a and guard < 60 do
			h.quests[a] = { done = true, c = {} }
			local prev = Quests.def(a)
			a = prev and prev.after
			guard += 1
		end
		if def.kind == "job" or (def.cls and def.reward.job) then
			h.job = def.reward.job - 1
			Quests.jobsDone(h.quests, h.job)
		elseif def.lv >= 100 then
			h.job = 4
		elseif def.lv >= 60 then
			h.job = 3
		elseif def.lv >= 30 then
			h.job = 2
		end
		local ok, why = Quests.accept(h.quests, h.level, def.id)
		if not ok then
			expect(false, ("%s 「%s」(%s): 받는다 — %s"):format(def.id, def.name, class, tostring(why)))
			continue
		end
		for _, step in def.steps do
			if step.type == "kill" then
				for _ = 1, step.n do
					Quests.onKill(h.quests, step.mob, def.scene)
				end
			elseif step.type == "gather" then
				if step.item and Items.goods(step.item) then
					Bag.give(h, step.item, step.n)
					Quests.sync(h.quests, function(item)
						return Bag.count(h, item)
					end)
				end
			elseif step.type == "visit" then
				Quests.onVisit(h.quests, step.at)
			elseif step.type == "meet" then
				Quests.onMeet(h.quests, step.npc)
			elseif step.type == "use" then
				for _ = 1, step.n do
					Quests.use(h.quests, def.id, def.scene, step.x, step.y)
				end
			elseif step.type == "beat" then -- (2026-11-27 — 쓰러뜨리고 알리는 보스 퀘스트 wq08b · 09b · 10b: 그 보스를 격파했다 · S533에 더하고 이 시험에 넣지 않았던 것)
				for _ = 1, step.n do
					Quests.onBeat(h.quests, step.mob)
				end
			end
		end
		if not Quests.isReady(h.quests, def.id) then
			expect(false, ("%s 「%s」: 할 일을 다 하면 돌려줄 수 있다"):format(def.id, def.name))
			continue
		end
		-- 화면이 적는 것(끝내기 바로 전의 레벨 · 직업으로)
		local parts = QuestWindow.rewardParts(def.reward, h.level, class)
		local potion = Items.potionFor(h.level)
		local before = { xp = totalXp(h), money = h.money, potion = Bag.count(h, potion.id), scroll = Bag.count(h, Hero.SCROLL), gear = gearCount(h), job = h.job }
		local got, why2 = Hero.questDone(h, def.id)
		if not got then
			expect(false, ("%s 「%s」(%s): 보상을 받는다 — %s"):format(def.id, def.name, class, tostring(why2)))
			continue
		end
		done += 1
		local gain = { xp = totalXp(h) - before.xp, money = h.money - before.money, potion = Bag.count(h, potion.id) - before.potion, scroll = Bag.count(h, Hero.SCROLL) - before.scroll, gear = gearCount(h) - before.gear }
		-- 적힌 조각마다 실제로 들어왔는가 · 조각의 수 = 들어온 것의 가짓수
		local want = {}
		if def.reward.job then
			table.insert(want, ("%d차 전직"):format(def.reward.job))
			eq(h.job, def.reward.job, ("%s(%s): 전직이 된다"):format(def.id, class))
		end
		if gain.xp > 0 then
			table.insert(want, ("경험치 %s"):format(Format.short(gain.xp)))
		end
		if gain.money > 0 then
			table.insert(want, Format.short(gain.money))
		end
		if gain.potion > 0 then
			table.insert(want, ("x%d"):format(gain.potion))
			withPotion += 1
		end
		if gain.scroll > 0 then
			table.insert(want, ("x%d"):format(gain.scroll))
			withScroll += 1
		end
		if (def.reward.store or 0) > 0 then
			table.insert(want, ("창고 칸 +%d(계정에 한 번)"):format(def.reward.store))
			withStore += 1
		end
		if gain.gear > 0 then
			eq(gain.gear, 1, ("%s(%s): 장비는 하나"):format(def.id, class))
			local it = Items.make(def.reward.gear.slot, def.reward.gear.stage, Items.NORMAL, class)
			table.insert(want, Items.name(it))
			withGear += 1
		end
		local shown = {}
		for _, p in parts do
			table.insert(shown, p.text)
		end
		eq(table.concat(shown, " | "), table.concat(want, " | "), ("%s 「%s」(%s Lv.%d): 창에 적힌 보상 = 실제로 받은 것"):format(def.id, def.name, class, def.lv))
		-- 물약의 그림 = 실제로 들어온 물약의 그림
		for _, p in parts do
			if gain.potion > 0 and p.text == ("x%d"):format(gain.potion) and p.icon ~= nil and gain.scroll ~= gain.potion then
				eq(p.icon, potion.icon, ("%s(%s): 적힌 물약 = 받은 물약"):format(def.id, class))
			end
		end
		-- 설계의 수와도 같다(레벨 상한에 걸리지 않는 한)
		if h.level < N.LEVEL_CAP then
			eq(gain.xp, def.reward.xp, ("%s(%s): 경험치 = 설계의 수"):format(def.id, class))
		end
		eq(gain.money, def.reward.money, ("%s(%s): 달돈 = 설계의 수"):format(def.id, class))
		eq(gain.potion, def.reward.potions, ("%s(%s): 물약 = 설계의 수"):format(def.id, class))
		eq(gain.scroll, def.reward.scrolls or 0, ("%s(%s): 귀환 주문서 = 설계의 수"):format(def.id, class))
	end
end
expect(done >= 110 * #CLASSES, ("받을 수 있는 퀘스트를 직업마다 모두 끝내 봤다(%d)"):format(done))
expect(withPotion > 0 and withScroll > 0 and withGear > 0 and withStore > 0, "물약 · 주문서 · 장비 · 창고 칸을 주는 퀘스트가 섞여 있다")

-- ---- ② 대사 속의 약속 ----
do
	for _, def in Quests.list do
		if def.playable then
			-- reward.open: 실제로 하는 일이 있는 것만(모험의 서) — 창고는 처음부터 열려 있어 「창고를 열어 준다」는 일어나지 않는 일이다
			for _, line in def.done do
				expect(string.find(line, "창고를 열어", 1, true) == nil, ("%s 「%s」: 일어나지 않는 일(창고가 열린다)을 말하지 않는다 — %s"):format(def.id, def.name, line))
			end
			expect(string.find(def.text, "창고를 열어", 1, true) == nil, ("%s 「%s」의 글: 일어나지 않는 일(창고가 열린다)을 말하지 않는다"):format(def.id, def.name))
			-- 창고를 넓혀 준다고 말하는 퀘스트는 창고 칸을 준다 · 창고 칸을 주는 퀘스트는 넷
			if string.find(def.text, "창고를 넓혀", 1, true) then
				expect((def.reward.store or 0) > 0, ("%s 「%s」: 창고를 넓혀 준다고 적었으면 창고 칸을 준다"):format(def.id, def.name))
			end
		end
	end
end

-- ---- ③ 업적 ----
do
	local ACH = req("ReplicatedStorage/shared/lune/data/achieve.generated")
	local AchieveWindow = req("Client/lune/ui/achieveWindow")
	local n = 0
	for i, def in ACH.list do
		local kinds = 0
		for _, k in { "dust", "money", "scroll", "potion" } do
			if (def.reward[k] or 0) > 0 then
				kinds += 1
			end
		end
		for k in def.reward do
			expect(k == "dust" or k == "money" or k == "scroll" or k == "potion", ("업적 「%s」: 보상의 종류 %s를 창이 그릴 줄 안다"):format(def.name, tostring(k)))
		end
		local shown = AchieveWindow.rewards(def.reward, 50)
		eq(#shown, kinds, ("업적 「%s」: 보상의 가짓수(%d)가 창에 모두 보인다"):format(def.name, kinds))
		local h = Hero.new(175900 + i, "axion")
		h.level = 50
		local potion = Items.potionFor(h.level)
		local b = { money = h.money, dust = h.dust, potion = Bag.count(h, potion.id), scroll = Bag.count(h, Gift.SCROLL) }
		expect(Gift.give(h, def.reward), ("업적 「%s」: 보상을 준다"):format(def.name))
		local want = {}
		for _, k in { "dust", "money", "scroll", "potion" } do
			local gain = if k == "dust" then h.dust - b.dust elseif k == "money" then h.money - b.money elseif k == "scroll" then Bag.count(h, Gift.SCROLL) - b.scroll else Bag.count(h, potion.id) - b.potion
			eq(gain, def.reward[k] or 0, ("업적 「%s」: %s는 적힌 수만큼"):format(def.name, k))
			if gain > 0 then
				table.insert(want, Format.short(gain))
			end
		end
		local nums = {}
		for _, s in shown do
			table.insert(nums, s.num)
		end
		eq(table.concat(nums, " "), table.concat(want, " "), ("업적 「%s」: 창의 수 = 받은 수"):format(def.name))
		n += 1
	end
	expect(n >= 30, ("업적을 모두 봤다(%d)"):format(n))
end

-- ---- ④ 출석 ----
do
	local AT = req("ReplicatedStorage/shared/lune/data/attend.generated")
	local GW = { money = "달돈 {n}", dust = "달가루 {n}", potion = "물약 {n}병", scroll = "귀환 주문서 {n}장" }
	local n = 0
	for day, r in AT.rewards do
		local h = Hero.new(176000 + day, "riven")
		h.level = 40
		local potion = Items.potionFor(h.level)
		local b = { money = h.money, dust = h.dust, potion = Bag.count(h, potion.id), scroll = Bag.count(h, Gift.SCROLL) }
		expect(Gift.give(h, r), ("출석 %d일: 보상을 준다"):format(day))
		local real = { money = h.money - b.money, dust = h.dust - b.dust, potion = Bag.count(h, potion.id) - b.potion, scroll = Bag.count(h, Gift.SCROLL) - b.scroll }
		eq(Gift.text(real, GW), Gift.text(r, GW), ("출석 %d일: 「받을 것」 줄 = 받은 것"):format(day))
		expect(Gift.text(r, GW) ~= "", ("출석 %d일: 빈 칸이 없다"):format(day))
		n += 1
	end
	expect(n >= 28, ("출석의 칸을 모두 봤다(%d)"):format(n))
end

-- ---- ⑤ 모험의 서 ----
do
	local Bond = req("ReplicatedStorage/shared/lune/sim/bond")
	local TomeWindow = req("Client/lune/ui/tomeWindow")
	local GW = { money = "달돈 {n}", dust = "달가루 {n}", potion = "물약 {n}병", scroll = "귀환 주문서 {n}장" }
	local got = {}
	for _, r in Bond.DATA.tome.rewards do
		-- 아래 줄의 글: 아직 받지 않은 첫 단계의 보상 모두
		local text = TomeWindow.nextText({ got = got })
		local full = Gift.text(r.give, GW)
		expect(string.find(text, tostring(r.pct) .. "%", 1, true) ~= nil and string.find(text, full, 1, true) ~= nil, ("모험의 서 %d%%: 아래 줄에 그 단계의 보상이 모두 적힌다 — 「%s」"):format(r.pct, text))
		local h = Hero.new(177000 + r.pct, "reaper")
		h.level = 45
		local potion = Items.potionFor(h.level)
		local b = { money = h.money, dust = h.dust, potion = Bag.count(h, potion.id), scroll = Bag.count(h, Gift.SCROLL) }
		expect(Gift.give(h, r.give), ("모험의 서 %d%%: 보상을 준다"):format(r.pct))
		local real = { money = h.money - b.money, dust = h.dust - b.dust, potion = Bag.count(h, potion.id) - b.potion, scroll = Bag.count(h, Gift.SCROLL) - b.scroll }
		eq(Gift.text(real, GW), full, ("모험의 서 %d%%: 적힌 것 = 받은 것"):format(r.pct))
		got[tostring(r.pct)] = true
	end
	do -- the line fits the window (Korean and English)
		local pixelText = req("Client/ui/pixelText")
		local Lang = req("ReplicatedStorage/shared/lune/lang")
		local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
		local g2 = {}
		for _, r in Bond.DATA.tome.rewards do
			local text = TomeWindow.nextText({ got = g2 })
			expect((pixelText.Measure(text, "small")) <= Layout.TOME.w, ("tome note fits (ko): %s"):format(text))
			Lang.set("en")
			local en = Lang.t(text)
			Lang.set("ko")
			expect(not Lang.hasHangul(en), ("tome note is fully translated: %s"):format(en))
			expect((pixelText.Measure(en, "small")) <= Layout.TOME.w, ("tome note fits (en): %s"):format(en))
			g2[tostring(r.pct)] = true
		end
	end
	eq(TomeWindow.nextText({ got = got }), "", "다 받았으면 아래 줄이 비어 있다")
	expect(TomeWindow.nextText(nil) ~= "", "아직 아무것도 받지 않았으면 첫 단계의 보상")
end

-- ---- ⑥ 일일 의뢰 ----
do
	local Daily = req("ReplicatedStorage/shared/lune/sim/daily")
	local NOW = 1795000000
	local turned = 0
	for region, board in Daily.DATA.boards do
		for _, level in { math.max(board.from or Daily.DATA.from, Daily.DATA.from), 60, 120, 170, N.LEVEL_CAP } do -- (Lv.200 — 2026-12-11 S721: 경험치를 받지 않으니 창도 0)
			local h = Hero.new(178000 + level, "salamander")
			h.level = level
			h.quests = h.quests or {}
			local view = Daily.view(h, NOW)
			local bv = view.boards[region]
			if bv and #bv.tasks > 0 then
				local t = h.daily and h.daily[region] and h.daily[region].tasks and h.daily[region].tasks[1]
				local st = Daily.sync(h, region, NOW)
				local task = st and st.tasks[1]
				if task then
					task.st = Daily.ON
					task.have = task.n
					if Daily.isReady(task) then
						local money0, dust0 = h.money, h.dust
						local r = Daily.turnIn(h, region, 1, NOW)
						expect(r ~= nil, ("일일 의뢰 %s Lv.%d: 낸다"):format(region, level))
						if r then
							turned += 1
							eq(r.xp, bv.pay.xp, ("일일 의뢰 %s Lv.%d: 창의 경험치 = 받는 경험치"):format(region, level))
							if level >= N.LEVEL_CAP then -- (2026-12-11 S721)
								local xp0 = h.xp
								Hero.gainXp(h, r.xp)
								eq(bv.pay.xp, 0, ("일일 의뢰 %s Lv.%d: 상한이라 창의 경험치 0(적지 않는다)"):format(region, level))
								eq(h.xp - xp0, 0, ("일일 의뢰 %s Lv.%d: 실제로도 경험치 0"):format(region, level))
							end
							eq(h.money - money0, bv.pay.money, ("일일 의뢰 %s Lv.%d: 창의 달돈 = 받은 달돈"):format(region, level))
							if bv.pay.each then
								eq(h.dust - dust0, bv.pay.dust, ("일일 의뢰 %s Lv.%d: 의뢰마다의 달가루 = 받은 달가루"):format(region, level))
							end
						end
					end
				end
				local _ = t
			end
		end
	end
	expect(turned >= 4, ("daily boards turned in (%d)"):format(turned))
end
