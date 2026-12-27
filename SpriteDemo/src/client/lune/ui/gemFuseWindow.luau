-- 룬 합성 창(2026-12-21 S820 사용자 "합성도 로스트아크 보석합성방식 어떤건지 확인하고 그렇게 만들어야해").
--  로스트아크(공식 가이드 「보석」 · maxroll gem-system-guide): 소지품 창의 「보석 합성」 → 빈 칸 셋에 같은 레벨의 보석 셋을 올리고 합성(100% · 비용 없음 ·
--  스킬은 합성한 캐릭터의 직업에서 무작위 · 낀 보석은 재료가 못 된다) · 「합성 목표 레벨」 단추(2 ~ 9레벨)를 누르면 소지품의 보석을 그 레벨까지 한꺼번에 합친다.
--  우리 것: 가방 장비 탭에서 룬을 고르고 「합성」 → 이 창(arg = 그 룬의 번호 — 첫 재료 칸에 놓고, 같은 레벨의 잠그지 않은 룬 둘을 알아서 채운다).
--   위: 재료 칸 셋 → 결과 칸(만들어질 레벨 · 스킬은 「?」) / 재료 글 세 줄(레벨 · 스킬 · 피해 %) / 안내 두 줄(안내 · 방금 만든 룬 · 일괄 합성을 묻는 글)
--   가운데: 가방의 룬 목록(레벨 높은 것부터) — 누르면 빈 재료 칸에 · 다시 누르면 뺀다 · 다른 레벨을 누르면 재료를 비우고 그 룬부터 · 잠근 룬은 어둡다
--   아래: 「일괄 합성」 Lv.2 ~ Lv.9 단추(누르면 묻는다 — 합성 몇 번에 그 레벨의 룬이 몇 개가 되는지) / 「합성」(묻는 동안은 「일괄 합성」 · 「취소」)
--  서버: Item gemFuse(a, b, c = 재료 셋의 번호 — sim/bag.luau Bag.gemFusePick) · Item gemFuseAll(a = 목표 레벨 — Bag.gemFuseAll). 치수 = 공방 design/ui.js UILAYOUT.gemFuse · 글 = design/gem.js words
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local Items = require(lune.sim.items)
local Gem = require(lune.sim.gem)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)

local C = Ui.COLOR
local S = UI.layout.gemFuse or { w = 330, gap = 6, arrowW = 24, matH = 13, noteH = 28, rows = 2, labelW = 72, lvW = 28, lvGap = 3, lvFrom = 2, lvTo = 9, btnW = 96, btnH = 22, pad = 8 }
local GW = Gem.W
local NEED = Gem.D.fuse

local GemFuseWindow = {}

-- 세로 자리(칸의 한 변 cs에 따라): 재료 글 · 안내 · 목록 · 일괄 합성 줄 · 단추 줄 · 전체 높이
function GemFuseWindow.rows(cs: number)
	local mat = cs + 4
	local note = mat + NEED * S.matH + 3
	local list = note + S.noteH + 2
	local all = list + S.rows * cs + S.pad
	local btn = all + S.btnH + S.pad
	return { mat = mat, note = note, list = list, all = all, btn = btn, total = btn + S.btnH }
end

function GemFuseWindow.size(): (number, number)
	return S.w, GemFuseWindow.rows(ItemCell.size()).total
end

function GemFuseWindow.title(_arg: any): string?
	return GW.fuseTitle
end

-- 가방의 룬(레벨 높은 것부터 · 같은 레벨은 가방의 차례)
function GemFuseWindow.runes(bag): { any }
	local list = {}
	for i, it in (bag and bag.gear) or {} do
		if it and Items.isGem(it) then
			table.insert(list, { it = it, at = i })
		end
	end
	table.sort(list, function(a, b)
		if a.it.lv ~= b.it.lv then
			return a.it.lv > b.it.lv
		end
		return a.at < b.at
	end)
	local out = {}
	for i, e in list do
		out[i] = e.it
	end
	return out
end

-- 재료로 쓸 수 있는가(잠그지 않았고 가장 높은 레벨이 아니다)
function GemFuseWindow.usable(it): boolean
	return it ~= nil and it.lock ~= true and it.lv < Gem.MAX
end

-- 일괄 합성의 셈(서버 Bag.gemFuseAll과 같은 셈 — 화면이 묻는 글에 쓴다): 잠그지 않은 룬을 낮은 레벨부터 셋씩 → target까지. 합성 횟수 · target 레벨이 되는 수
function GemFuseWindow.plan(runes: { any }, target: number): (number, number)
	local count = {}
	for _, it in runes do
		if not it.lock and it.lv < target then
			count[it.lv] = (count[it.lv] or 0) + 1
		end
	end
	local n, made = 0, 0
	for lv = 1, target - 1 do
		made = math.floor((count[lv] or 0) / NEED)
		n += made
		count[lv + 1] = (count[lv + 1] or 0) + made
	end
	return n, made
end

-- ctx: bag() · send(…) · ui(화면의 상태 — gemNote = { text, good }: 방금 합성한 결과 · 안 된 까닭 — bagLink가 적는다)
function GemFuseWindow.build(body: Frame, ctx, w: number, h: number, arg: any)
	local view = {}
	local holder: Frame? = nil
	local picks: { any } = {} -- 재료 칸에 올린 룬의 번호(차례대로)
	local ask: number? = nil -- 일괄 합성을 묻는 중인 목표 레벨
	local first = true
	local refill: number? = nil -- 방금 합성한 레벨(재료 칸을 다시 채운다)
	local refilledAt = -9
	view.buttons, view.cells, view.slots = {}, {}, {} -- (자동 검사가 본다)
	local ui = ctx.ui or {}
	ui.gemNote = nil

	local function find(runes, id)
		for _, it in runes do
			if it.id == id then
				return it
			end
		end
		return nil
	end
	-- 재료 칸에 올린 것 가운데 사라졌거나(합성 · 판매 · 장착) 못 쓰게 된 것을 뺀다
	local function clean(runes)
		local kept = {}
		for _, id in picks do
			local it = find(runes, id)
			if it and GemFuseWindow.usable(it) and (#kept == 0 or (find(runes, kept[1]) :: any).lv == it.lv) then
				table.insert(kept, id)
			end
		end
		picks = kept
	end
	-- 그 룬과 같은 레벨의 잠그지 않은 룬으로 남은 칸을 채운다(가방의 뒤쪽 것부터 — 전의 「합성」 단추가 고르던 차례)
	local function fill(runes)
		local lead = picks[1] and find(runes, picks[1])
		if not lead then
			return
		end
		for i = #runes, 1, -1 do
			local it = runes[i]
			if #picks >= NEED then
				break
			end
			if it.lv == lead.lv and GemFuseWindow.usable(it) and not table.find(picks, it.id) then
				table.insert(picks, it.id)
			end
		end
	end
	local function tap(it)
		if not it or not GemFuseWindow.usable(it) then
			return
		end
		ask, ui.gemNote, refill = nil, nil, nil
		local i = table.find(picks, it.id)
		if i then
			table.remove(picks, i)
		else
			local runes = GemFuseWindow.runes(ctx.bag and ctx.bag())
			local lead = picks[1] and find(runes, picks[1])
			if lead and lead.lv ~= it.lv then
				picks = {} -- (다른 레벨 — 재료를 비우고 그 룬부터)
			end
			if #picks < NEED then
				table.insert(picks, it.id)
			end
		end
		view.refresh()
	end

	function view.refresh()
		local keepY = 0 -- (다시 그려도 보던 줄 그대로 — 2026-12-27 S868: 전에는 젬을 하나 고를 때마다 목록이 맨 위로 돌아갔다)
		if holder then
			pcall(function()
				keepY = view.list.CanvasPosition.Y
			end)
			holder:Destroy()
		end
		holder = Ui.group(body, 0, 0, w, h, "GemFuse")
		local root = holder :: Frame
		view.buttons, view.cells, view.slots = {}, {}, {}
		local bag = ctx.bag and ctx.bag()
		local runes = GemFuseWindow.runes(bag)
		if first then
			first = false
			local it = find(runes, arg)
			if it and GemFuseWindow.usable(it) then
				picks = { it.id }
				fill(runes)
			end
		end
		clean(runes)
		if refill then
			-- 방금 합성했다: 같은 레벨의 젬이 셋 이상 남았으면 재료 칸을 다시 채운다(2026-12-27 S868 — 전에는 합성할 때마다 셋을 다시 골라야 했다)
			local lv = refill
			if #picks == 0 then
				local n, lead = 0, nil
				for _, it in runes do
					if it.lv == lv and GemFuseWindow.usable(it) then
						n += 1
						lead = lead or it
					end
				end
				if n >= NEED and lead then
					picks = { lead.id }
					fill(runes)
					refilledAt = os.clock()
				end
				refill = nil
			end
		end
		local cs = ItemCell.size()
		local R = GemFuseWindow.rows(cs)
		-- 위: 재료 칸 셋 → 결과 칸
		local rowW = (NEED + 1) * cs + NEED * S.gap + S.arrowW
		local x0 = math.floor((w - rowW) / 2)
		local lead = picks[1] and find(runes, picks[1])
		for i = 1, NEED do
			local it = picks[i] and find(runes, picks[i])
			local cell = ItemCell.new(root, x0 + (i - 1) * (cs + S.gap), 0, function(got)
				tap(got)
			end, cs)
			cell:set(it, {})
			cell.frame.Name = "Mat" .. i
			view.slots[i] = cell
		end
		local ax = x0 + NEED * (cs + S.gap)
		Ui.text(root, "→", ax, math.floor((cs - 12) / 2), S.arrowW - S.gap, { font = "body", align = "center", color = if #picks == NEED then C.accent else C.dim })
		local outCell = ItemCell.new(root, ax + S.arrowW, 0, function() end, cs)
		outCell:set(if lead and #picks == NEED then { slot = "gem", stage = 1, q = 1, star = 0, who = lead.who, g = lead.g, lv = lead.lv + 1 } else nil, {})
		outCell.frame.Name = "Out"
		view.out = outCell
		-- 재료 글 세 줄
		for i = 1, NEED do
			local it = picks[i] and find(runes, picks[i])
			if it then -- (빈 칸은 글이 없다)
				Ui.text(root, Format.fill(GW.fuseMat or "", { lv = it.lv, skill = Gem.skillName(it.g), p = Gem.pct(it.lv) }), 0, R.mat + (i - 1) * S.matH, w, { align = "center", color = ItemCell.color(it) })
			end
		end
		-- 안내 두 줄: 일괄 합성을 묻는 글 · 방금의 결과(안 된 까닭) · 안내
		local note, noteColor = Format.fill(GW.fuseHint or "", { n = NEED }), C.dim
		if #runes == 0 then
			note = GW.fuseEmpty or ""
		elseif ask then
			local n, k = GemFuseWindow.plan(runes, ask)
			note, noteColor = Format.fill(GW.fuseAllAsk or "", { lv = ask, n = n, k = k }), C.text
		elseif ui.gemNote then
			note, noteColor = ui.gemNote.text, if ui.gemNote.good then C.gold else C.red
		elseif #picks < NEED then
			note = GW.fusePick or ""
		end
		Ui.text(root, note, 0, R.note, w, { lines = 2, align = "center", color = noteColor })
		-- 가운데: 가방의 룬 목록
		Ui.line(root, 0, R.list - 3, w)
		local cols = math.max(1, math.floor((w - 6) / cs))
		local listX = math.floor((w - cols * cs) / 2) -- (목록은 가운데로 — PC 다섯 칸 · 폰 일곱 칸)
		local listH = S.rows * cs
		local lines = math.max(1, math.ceil(#runes / cols))
		local list = Ui.scroll(root, 0, R.list, w, listH, lines * cs, 3)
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
		for i, it in runes do
			local cell = ItemCell.new(list, listX + ((i - 1) % cols) * cs, math.floor((i - 1) / cols) * cs, function(got)
				tap(got)
			end, cs)
			local picked = table.find(picks, it.id) ~= nil
			cell:set(it, { selected = picked, locked = not GemFuseWindow.usable(it) }) -- (잠근 룬 · Lv.10은 어둡다 — 재료가 못 된다)
			view.cells[i] = cell
		end
		-- 아래: 일괄 합성의 레벨 단추
		Ui.text(root, GW.fuseAll or "", 0, R.all + 5, S.labelW, { color = C.text })
		local function button(text: string, x: number, y: number, bw: number, fn, on: boolean, opts)
			opts = opts or {}
			opts.h = S.btnH
			local b = Ui.button(root, text, x, y, bw, fn, opts)
			b:setEnabled(on)
			table.insert(view.buttons, { text = text, b = b, fn = fn, on = on })
			return b
		end
		for lv = S.lvFrom, math.min(S.lvTo, Gem.MAX) do
			local n = GemFuseWindow.plan(runes, lv)
			local b = button((string.gsub(GW.lvTag, "{lv}", tostring(lv))), S.labelW + (lv - S.lvFrom) * (S.lvW + S.lvGap), R.all, S.lvW, function()
				ask, ui.gemNote = lv, nil
				view.refresh()
			end, n > 0, { font = "small", main = ask == lv })
			b.frame.Name = "All" .. lv
		end
		-- 단추 줄
		if ask then
			local target = ask
			local bw = math.floor((w - S.gap) / 2)
			button(GW.fuseAll or "", 0, R.btn, bw, function()
				ask = nil
				ctx.send("Item", "gemFuseAll", target)
				view.refresh()
			end, GemFuseWindow.plan(runes, target) > 0, { main = true }).frame.Name = "DoAll"
			button(UI.words.askNo or "", bw + S.gap, R.btn, bw, function()
				ask = nil
				view.refresh()
			end, true).frame.Name = "No"
		else
			button(GW.fuse or "", math.floor((w - S.btnW) / 2), R.btn, S.btnW, function()
				if #picks == NEED and os.clock() - refilledAt > 0.5 then -- (막 다시 채워진 때의 누름은 받지 않는다 — 두 번 누른 손이 이어서 합성하지 않게)
					local lead = find(GemFuseWindow.runes(ctx.bag and ctx.bag()), picks[1])
					refill = if lead then lead.lv else nil
					ctx.send("Item", "gemFuse", picks[1], picks[2], picks[3])
				end
			end, #picks == NEED, { main = true }).frame.Name = "Do"
		end
	end
	view.refresh()
	return view
end

return GemFuseWindow
