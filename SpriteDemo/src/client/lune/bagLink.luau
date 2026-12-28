-- 가방 · 물건을 다룬 결과의 화면 이음매: 새로 들어온 더 좋은 장비의 점(state.betterSeen · state.betterNew · BagWindow.onOpen) · 가방이 바뀌었다(Net "Bag") ·
--  물건을 다룬 결과("ItemDone" — 강화 · 되살리기 · 분해 · 판매 · 사용 · 계승 · 숯돌의 화로 · 큐브 · 17성 강화권 · 제작 · 길드 · 친구 · 물약) — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Bag = require(lune.sim.bag)
local BagWindow = require(script.Parent.ui.bagWindow)
local Chat = require(script.Parent.chat)
local Effects = require(script.Parent.effects)
local UiSound = require(script.Parent.uiSound) -- 물건 일의 소리(2026-12-28 S879)
local Format = require(lune.ui.format)
local GainLog = require(script.Parent.gainLog) -- 얻은 것을 줄로 쌓는 획득 알림(2026-10-18)
local Guide = require(script.Parent.guide)
local Hud = require(script.Parent.hud)
local ItemCell = require(script.Parent.ui.itemCell)
local Items = require(lune.sim.items)
local Touch = require(script.Parent.touch)
local UI_DATA = require(lune.data["ui.generated"]) -- 창의 목록(키 없이 「메뉴」 안에 두는 창 — menu · need)
local Ui = require(script.Parent.ui.ui)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local cashInvoke, phoneMark, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	cashInvoke, phoneMark, state = d.cashInvoke, d.phoneMark, d.state
	for _, name in { "cashInvoke", "phoneMark", "state" } do
		assert(d[name] ~= nil, "bagLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 새로 들어온 더 좋은 장비(2026-12-02 유저 의견: "기존 장착하고 있던 장비보다 더 좋은 장비가 가방에 들어올경우 닷 뱃지(알림 점)을 표시합니다"):
	--  가방의 장비 가운데 지금 낀 것보다 좋은 것(칸의 초록 ▲ — BagWindow.better)이 아직 가방 창에서 보지 않은 것이면 가방 단추에 노란 점(가득 찬 탭의 점과 같은 점).
	--  가방 창을 열면 그때의 것을 모두 본 것으로 적고 점을 끈다(BagWindow.onOpen) · 들어올 때 이미 있던 것도 한 번은 알린다 [제가 정한 것]
	state.betterSeen = {}
	state.betterNew = function(bag): boolean
		local list = bag and bag.gear
		if not state.me or not list then
			return false
		end
		for i = 1, bag.size or #list do
			local it = list[i]
			if it and it.id ~= nil and not state.betterSeen[it.id] and BagWindow.better(state.me, bag, it) then
				return true
			end
		end
		return false
	end
	BagWindow.onOpen = function()
		local bag = state.bag
		local list = bag and bag.gear
		if list and state.me then
			for i = 1, bag.size or #list do
				local it = list[i]
				if it and it.id ~= nil and BagWindow.better(state.me, bag, it) then
					state.betterSeen[it.id] = true
				end
			end
		end
		Hud.markMenu("bag", #Bag.fullTabs(bag) > 0)
		phoneMark()
	end
	Net.OnClient("Bag", function(bag)
		state.bag = bag
		-- 가방이 가득 찼다(2026-10-18): 가방 단추에 점 · 새로 가득 찬 탭은 획득 알림에 한 줄(들어올 때의 첫 상태는 알리지 않는다)
		local full, now = Bag.fullTabs(bag), {}
		if Windows.isOpen("bag") then
			BagWindow.onOpen() -- (창이 열려 있으면 들어온 것을 바로 본 것으로)
		else
			Hud.markMenu("bag", #full > 0 or state.betterNew(bag))
		end
		phoneMark()
		for _, tab in full do
			now[tab] = true
			if state.bagFull and not state.bagFull[tab] then
				local i = table.find(Bag.TABS, tab) or 1
				GainLog.add("note", Format.fill(UI_DATA.words.bagFull, { tab = Items.data.BAG.tabs[i] }), Ui.COLOR.red)
			end
		end
		state.bagFull = now
		Hud.setCounts() -- 퀵슬롯에 놓인 소비 아이템의 수
		Touch.setCounts()
		Windows.refresh(state.me)
	end)
	-- 물건을 다룬 결과: 안 됐으면 까닭을 머리 위에, 강화의 결과는 강화 창에
	Net.OnClient("ItemDone", function(e)
		if e.action == "gboss" then
			-- 길드 보스의 측정이 끝났다(2026-11-24 밤): 화면 위의 큰 알림 「측정 끝 — 이번 주 기록 …」
			local GB = require(lune.data["guildwar.generated"])
			pcall(Guide.banner, GB.words.runEnd, e.why, 7)
			if state.warFetch then
				state.warFetch()
			end
			return
		end
		if e.action == "potion" then
			-- 물약을 마셨다: 다시 마시기까지(2026-10-27 사용자 "포션 너프하고 3초 쿨타임") — 물약 칸에 스킬처럼 남은 시간을 그린다(아래 그리는 줄)
			state.potionUntil, state.potionCd = state.clock + (tonumber(e.wait) or 0), tonumber(e.wait) or 0
			UiSound.play("act_potion_hp")
			return
		end
		if e.ok and UiSound.DONE[e.action] then
			UiSound.play(UiSound.DONE[e.action])
		end
		if e.action == "enhance" then
			-- 대장장이 창의 연출이 이 결과를 기다린다(번호가 오르면 보인다) — 안 됐으면 까닭을 창의 결과 줄에
			state.ui.forgeResult = if e.ok then e.result else nil
			state.ui.forgeWhy = if e.ok then nil else e.why
			state.ui.forgeSeq = (state.ui.forgeSeq or 0) + 1
		elseif e.action == "restore" and not e.ok then
			state.ui.forgeWhy = e.why -- 되살리기가 안 됐다: 대장장이 창의 결과 줄에(머리 위에만 떴다 — 2026-10-18 검토)
		elseif e.action == "restore" and e.ok then
			state.ui.forgeResult, state.ui.forgeWhy, state.ui.forgeMat = "restore", nil, nil -- 「되살렸다 — 12성」(대장장이 창의 RESULT — 붉은 「안 된 까닭」 줄이 아니다)
		elseif (e.action == "dismantle" or e.action == "dismantleMany" or e.action == "dismantleGoods") and e.ok and state.fx then -- (여러 개 분해도 — 2026-10-22 · 물약 · 귀환 주문서도 — 2026-10-27)
			state.fx:float("+" .. Format.short(e.result) .. " 달가루", state.body.x, state.body.y - 34, Effects.MINT)
		elseif (e.action == "sell" or e.action == "sellMany") and e.ok and state.fx then -- (여러 개 판매도 — 2026-10-23)
			state.fx:float("+" .. Format.short(e.result) .. " 달돈", state.body.x, state.body.y - 34, Effects.GOLD) -- 상점에 팔았다
		elseif e.action == "party" and e.ok and e.why and state.fx then
			state.fx:float(e.why, state.body.x, state.body.y - 46, Effects.MINT, 2.2) -- 파티를 맺어 · 나와 사냥터가 바뀌었다(2026-12-28 S877 — 서버 world.luau fieldTick)
		elseif e.action == "use" and e.ok and e.why and state.fx then
			if e.cos then
				task.spawn(cashInvoke, "view") -- 상자 결과물을 계정에 넣었다(2026-11-11): 가방 캐시 탭의 가진 수를 다시 받는다
			end
			state.fx:float(e.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6) -- 달빛 부적 · 능력치 초기화 주문서를 썼다(「약해짐이 풀렸다」 · 「능력치를 모두 되돌렸다」 — 2026-10-18 검토: 전에는 실패만 띄웠다)
		elseif e.action == "inherit" then
			-- 계승(2026-12-11 S715 — 보스 주화 창의 「계승」 탭): 됐으면 「계승했다 — 흑빙 투구 ★15」(창의 결과 줄 · 머리 위) · 옮길 장비는 사라졌다 · 안 됐으면 까닭(빨강)
			local BC = require(lune.sim.bosscoin)
			if e.ok and e.result then
				local label = Format.fill(BC.IWORDS.done or "{name} ★{n}", { name = ItemCell.label(e.result), n = e.result.star })
				state.ui.coinResult, state.ui.inheritWhy, state.ui.inheritFrom = label, nil, nil
				if state.fx then
					state.fx:float(label, state.body.x, state.body.y - 34, Effects.GOLD, 1.8)
				end
			else
				state.ui.coinResult, state.ui.inheritWhy = nil, e.why
			end
		elseif (e.action == "coinMake" or e.action == "coinBuy") and e.ok and e.result then
			-- 숯돌의 화로(2026-11-05): 벼린 것 — 창의 아래 줄 · 머리 위
			local label = if e.result.made then nil else ItemCell.label(e.result)
			if e.result.made then
				local st = require(lune.sim.bosscoin).set(e.result.made)
				local g = st and Items.goods(st.coin.id)
				label = if g then g.name else ""
			end
			state.ui.coinResult = label
			if state.fx and label then
				state.fx:float(label, state.body.x, state.body.y - 34, if e.result.made then Effects.GOLD else ItemCell.color(e.result), 1.8)
			end
		elseif e.action == "reroll" and e.ok then
			-- 윤슬 조각(2026-11-07) → 큐브 창(2026-11-10): 굴린 새 옵션은 AFTER — 고르기 전에는 장비가 그대로다(창이 BEFORE · AFTER를 나란히)
			state.reroll = if typeof(e.result) == "table" then e.result else nil
			if state.reroll then
				Windows.open("cube", state.reroll.id)
			end
			if state.fx then
				state.fx:float(Items.EXTRA.words.done, state.body.x, state.body.y - 46, Ui.COLOR.extra or Effects.MINT, 1.6) -- 「추가 옵션이 새로 일렁였다」
			end
		elseif e.action == "starTicket" then
			-- 17성 강화권(2026-11-24): 됐으면 「17성이 되었다」(금빛) · 안 됐으면 까닭
			if state.fx then
				if e.ok and typeof(e.result) == "table" then
					state.fx:float(Format.fill(Items.TICKETS.words.done, { n = e.result.star }), state.body.x, state.body.y - 46, Effects.GOLD, 2)
				elseif e.why then
					state.fx:float(e.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end
		elseif e.action == "rerollPick" and e.ok then
			state.reroll = nil
			if state.fx and typeof(e.result) == "table" then
				local W = Items.EXTRA.words
				state.fx:float(if e.result.pick == "after" then W.pickedAfter else W.pickedBefore, state.body.x, state.body.y - 46, Ui.COLOR.extra or Effects.MINT, 1.4)
			end
		elseif e.action == "gemFuseAll" and e.ok and typeof(e.result) == "table" then
			-- 룬 일괄 합성(2026-12-21 S820): 「룬을 12번 합성했다 — Lv.4까지」 — 머리 위 · 룬 합성 창의 안내 줄
			local Gem = require(lune.sim.gem)
			local text = Format.fill(Gem.W.fuseAllDone or "", { n = e.result.n, lv = e.result.to })
			state.ui.gemNote = { text = text, good = true }
			if state.fx then
				state.fx:float(text, state.body.x, state.body.y - 46, Effects.GOLD, 1.6)
			end
		elseif (e.action == "gemOn" or e.action == "gemOff" or e.action == "gemFuse" or e.action == "gemReroll") and e.ok and state.fx then
			-- 룬(2026-12-16 S792): 머리 위에 「룬을 꼈다」 · 「룬을 뺐다」 · 「Lv.6 룬을 만들었다 — 무영섬 피해 +18%」 · 「옵션이 바뀌었다 — …」
			local Gem = require(lune.sim.gem)
			local text = if e.action == "gemOn" then Gem.W.on elseif e.action == "gemOff" then Gem.W.offDone else nil
			if typeof(e.result) == "table" and Gem.is(e.result) then
				text = Gem.sayText(if e.action == "gemFuse" then "fused" else "rolled", e.result)
				if e.action == "gemFuse" then
					state.ui.gemNote = { text = text, good = true } -- (룬 합성 창의 안내 줄에도 — 2026-12-21 S820)
				elseif e.action == "gemReroll" then
					state.ui.gemRollNote = { text = text, good = true } -- (「룬 옵션 변경」 창의 안내 줄에도 — 2026-12-21 S822)
				end
			end
			if text then
				state.fx:float(text, state.body.x, state.body.y - 46, if e.action == "gemFuse" or e.action == "gemReroll" then Effects.GOLD else Effects.MINT, 1.6)
			end
		elseif e.action == "guild" and e.ok and e.why then
			Guide.toast(e.why) -- 길드의 알림(내보내졌다 · 해체됐다 …) — 2026-11-24
			if e.result == "apply" and state.guildFetch then
				Chat.note(e.why)
				state.guildFetch() -- (새 가입 신청 — 메뉴의 「길드」에 노란 점: 2026-12-27 S868)
			end
		elseif e.action == "friend" and e.ok and e.why then
			Guide.toast(e.why) -- 친구의 알림(상대가 수락했다 — 2026-11-27)
			Chat.note(e.why)
		elseif e.action == "craft" and e.ok and e.result then
			state.ui.craftResult = e.result -- 대장장이가 만들어 준 장비(제작 창이 이름을 적는다)
			if state.fx then
				state.fx:float(ItemCell.label(e.result), state.body.x, state.body.y - 34, ItemCell.color(e.result), 1.8)
			end
		end
		if not e.ok and e.why then
			-- 「가방이 가득 찼다」에는 어느 탭인지와 할 일을 같이 적는다(2026-12-27 S868): 「가방의 소비 칸이 가득 찼다 — 정리하거나 창고에 맡긴다」
			local tabs = if e.why == Bag.FULL and state.bag then Bag.fullTabs(state.bag) else {}
			if #tabs > 0 then
				local names = {}
				for _, k in tabs do
					table.insert(names, Items.data.BAG.tabs[table.find(Items.data.BAG.keys, k) or 1])
				end
				Guide.toast(Format.fill(UI_DATA.words.bagFullDo, { tab = table.concat(names, " · ") }), "bad")
			else
				Guide.toast(e.why, "bad") -- 안 된 까닭: 창 위에(2026-11-19 — 그 전에는 머리 위에 떠 창에 가렸다)
			end
		end
		Windows.refresh(state.me)
	end)
end

return Ops
