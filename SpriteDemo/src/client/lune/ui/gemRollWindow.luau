-- 「룬 옵션 변경」 창(2026-12-21 S822 — 사용자에게 「룬 옵션 변경을 마을 NPC에게서만 하게 옮길지, 가방에서 어디서나 하게 둘지」를 물었고 답 "둘다 가능하게해").
--  로스트아크(공식 가이드 「보석」 · FAQ): 대도시의 [보석 전문가] NPC에게서 「보석 효과 변환」 — 보석을 고르면 바뀔 수 있는 효과의 목록이 뜨고 변환 단추(내 직업의 스킬 가운데 무작위 · 은화).
--  우리 것: 큰 마을의 「룬 세공사」에게 말을 걸면 이 창(arg = 처음 고를 룬의 번호 — 없으면 고르지 않은 채). 가방 룬 상세의 「옵션 변경」 단추는 그대로 있다(어디서나 — 묻고 바꾼다).
--   위: 고른 룬의 칸 + 글 세 줄(레벨 · 스킬 · 피해 % / 비용 / 가진 달돈 — 모자라면 비용이 빨강)
--   그 아래: 「바뀔 수 있는 스킬 n가지」 + 그 스킬의 이름들(두 줄로 나눈 목록 — 길면 굴린다) / 안내 두 줄(안내 · 방금 바뀐 옵션)
--   가운데: 가방의 룬 목록(레벨 높은 것부터) — 누르면 고른다 · 잠근 룬은 어둡다(바꿀 수 없다)
--   아래: 「옵션 변경」 — 묻지 않고 바로 바꾼다(윤슬 조각의 「옵션 재설정」 창처럼 — 여러 번 돌리기 쉽게. 비용은 단추 바로 위에 늘 보인다)
--  서버: Item gemReroll(a = 룬의 번호 — sim/bag.luau Bag.gemReroll · 어디서나 된다). 치수 = 공방 design/ui.js UILAYOUT.gemRoll · 글 = design/gem.js words
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local Gem = require(lune.sim.gem)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local GemFuseWindow = require(script.Parent.gemFuseWindow)

local C = Ui.COLOR
local S = UI.layout.gemRoll or { w = 330, gap = 6, infoH = 13, poolH = 52, noteH = 28, rows = 2, btnW = 96, btnH = 22, pad = 8 }
local GW = Gem.W

local GemRollWindow = {}

-- 세로 자리(칸의 한 변 cs에 따라): 바뀔 수 있는 스킬의 머리 · 목록 · 안내 · 룬 목록 · 단추 · 전체 높이
function GemRollWindow.rows(cs: number)
	local head = cs + 4
	local pool = head + S.infoH
	local note = pool + S.poolH + 3
	local list = note + S.noteH + 2
	local btn = list + S.rows * cs + S.pad
	return { head = head, pool = pool, note = note, list = list, btn = btn, total = btn + S.btnH }
end

function GemRollWindow.size(): (number, number)
	return S.w, GemRollWindow.rows(ItemCell.size()).total
end

function GemRollWindow.title(_arg: any): string?
	return GW.rollTitle
end

-- 옵션을 바꿀 수 있는가(잠그지 않은 가방의 룬 — 낀 룬은 가방에 없다)
function GemRollWindow.usable(it): boolean
	return it ~= nil and it.lock ~= true
end

-- 그 룬이 바뀔 수 있는 스킬들(서버 Gem.rollSkill과 같은 셈): 내 직업의 스킬 가운데 지금 스킬을 뺀 것 — 다른 직업의 룬이면 내 직업의 스킬 모두
function GemRollWindow.pool(it, class: any): { string }
	local list = Gem.skills(class)
	if not it or it.who ~= class or #list <= 1 then
		return list
	end
	local out = {}
	for _, id in list do
		if id ~= it.g then
			table.insert(out, id)
		end
	end
	return out
end

-- ctx: bag() · me()(직업 · 달돈) · send(…) · ui(화면의 상태 — gemRollNote = { text, good }: 방금 바뀐 옵션 — bagLink가 적는다)
function GemRollWindow.build(body: Frame, ctx, w: number, h: number, arg: any)
	local view = {}
	local holder: Frame? = nil
	local pick: any = arg -- 고른 룬의 번호
	view.buttons, view.cells = {}, {} -- (자동 검사가 본다)
	local ui = ctx.ui or {}
	ui.gemRollNote = nil

	local function find(runes, id)
		for _, it in runes do
			if it.id == id then
				return it
			end
		end
		return nil
	end

	function view.refresh()
		local keepY = 0 -- (다시 그려도 보던 줄 그대로 — 2026-12-27 S868: 전에는 젬을 하나 고를 때마다 목록이 맨 위로 돌아갔다)
		if holder then
			pcall(function()
				keepY = view.list.CanvasPosition.Y
			end)
			holder:Destroy()
		end
		holder = Ui.group(body, 0, 0, w, h, "GemRoll")
		local root = holder :: Frame
		view.buttons, view.cells = {}, {}
		local bag = ctx.bag and ctx.bag()
		local me = (ctx.me and ctx.me()) or {}
		local runes = GemFuseWindow.runes(bag)
		local it = find(runes, pick)
		if it and not GemRollWindow.usable(it) then
			it = nil
		end
		if not it then
			pick = nil
		end
		view.pick = pick
		local cs = ItemCell.size()
		local R = GemRollWindow.rows(cs)
		-- 위: 고른 룬의 칸 + 글 세 줄
		local top = ItemCell.new(root, 0, 0, function() end, cs)
		top:set(it, {})
		top.frame.Name = "Picked"
		view.top = top
		local tx, tw = cs + S.pad, w - cs - S.pad
		local cost = if it then Gem.rerollCost(it.lv) else 0
		local money = me.money or 0
		local enough = it ~= nil and money >= cost
		if it then
			Ui.text(root, Format.fill(GW.fuseMat or "", { lv = it.lv, skill = Gem.skillName(it.g), p = Gem.pct(it.lv) }), tx, 2, tw, { color = ItemCell.color(it) })
			Ui.text(root, Format.fill(GW.rollCost or "", { money = Format.comma(cost) }), tx, 2 + S.infoH, tw, { color = if enough then C.text else C.red })
		end
		Ui.text(root, Format.fill(GW.rollHave or "", { money = Format.comma(money) }), tx, 2 + 2 * S.infoH, tw, { color = C.dim })
		-- 바뀔 수 있는 스킬: 머리 한 줄 + 이름들(두 줄로 나눈 목록 — 길면 굴린다)
		local pool = if it then GemRollWindow.pool(it, me.class) else {}
		view.pool = pool
		if it then
			Ui.text(root, Format.fill(GW.rollPool or "", { n = #pool }), 0, R.head, w, { color = C.dim })
			local colW = math.floor((w - 6) / 2)
			local lines = math.ceil(#pool / 2)
			local box = Ui.scroll(root, 0, R.pool, w, S.poolH, lines * S.infoH, 3)
			box.Name = "Pool"
			for i, id in pool do
				Ui.text(box, Gem.skillName(id), ((i - 1) % 2) * colW, math.floor((i - 1) / 2) * S.infoH, colW - 4, { color = C.text })
			end
		end
		-- 안내 두 줄: 방금의 결과 · 달돈이 모자람 · 안내
		local note, noteColor = GW.rollPick or "", C.dim
		if #runes == 0 then
			note = GW.fuseEmpty or ""
		elseif ui.gemRollNote then
			note, noteColor = ui.gemRollNote.text, if ui.gemRollNote.good then C.gold else C.red
		elseif it and not enough then
			note, noteColor = GW.noMoney or "", C.red
		elseif it then
			note = Format.fill(GW.rerollTip or "", { money = Format.comma(cost) })
		end
		Ui.text(root, note, 0, R.note, w, { lines = 2, align = "center", color = noteColor })
		-- 가운데: 가방의 룬 목록
		Ui.line(root, 0, R.list - 3, w)
		local cols = math.max(1, math.floor((w - 6) / cs))
		local listX = math.floor((w - cols * cs) / 2)
		local listH = S.rows * cs
		local list = Ui.scroll(root, 0, R.list, w, listH, math.max(1, math.ceil(#runes / cols)) * cs, 3)
		list.Name = "Runes"
		view.list = list
		if keepY > 0 then
			list.CanvasPosition = Vector2.new(0, keepY)
			task.defer(function() -- (틀의 크기가 셈해진 뒤에 한 번 더 — auctionWindow.luau keepScroll과 같은 까닭)
				if list.Parent then
					list.CanvasPosition = Vector2.new(0, keepY)
				end
			end)
		end
		for i, r in runes do
			local cell = ItemCell.new(list, listX + ((i - 1) % cols) * cs, math.floor((i - 1) / cols) * cs, function(got)
				if got and GemRollWindow.usable(got) then
					pick = if pick == got.id then nil else got.id -- (다시 누르면 내려놓는다)
					ui.gemRollNote = nil
					view.refresh()
				end
			end, cs)
			cell:set(r, { selected = r.id == pick, locked = not GemRollWindow.usable(r) }) -- (잠근 룬은 어둡다 — 바꿀 수 없다)
			view.cells[i] = cell
		end
		-- 단추
		local target = pick
		local function go()
			if target ~= nil and enough then -- (고른 룬이 있고 달돈이 된다)
				ctx.send("Item", "gemReroll", target)
			end
		end
		local b = Ui.button(root, GW.reroll or "", math.floor((w - S.btnW) / 2), R.btn, S.btnW, go, { main = true, h = S.btnH })
		b:setEnabled(enough)
		b.frame.Name = "Do"
		table.insert(view.buttons, { text = GW.reroll, b = b, fn = go, on = enough })
	end
	view.refresh()
	return view
end

return GemRollWindow
