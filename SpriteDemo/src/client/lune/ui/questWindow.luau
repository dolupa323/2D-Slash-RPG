-- 퀘스트 창(J) — 메이플스토리의 퀘스트 창처럼 탭 셋: 「진행 중」 · 「시작 가능」 · 「완료」(2026-10-11 — 전에는 하는 중인 것 넷만 보였다).
--  위에 그 탭의 목록(메인 · 전직은 노랑), 고르면 아래에 줄거리와 그 탭에 맞는 것:
--   진행 중 = 할 일(다 됐으면 풀빛) · 무엇을 어디서 잡는지 · 보상 · 주민의 부탁은 「포기」(2026-10-18: 그만두기 → 메이플의 낱말)
--   시작 가능 = 누구에게 · 어디서 받는지(「샛별 · 초승달 마을」) · 보상. 레벨이 모자란 다음 메인도 맨 끝에 흐리게 뜬다(「Lv.4가 되면 받는다」)
--    ─ 레벨이 모자란 퀘스트를 골랐거나 목록이 비었으면 왼쪽 아래에 「지금 레벨의 사냥터」 — 그 이름 · 레벨 · 「길찾기」(2026-12-27 S868)
--   완료 = 줄거리와 받은 보상
--  받는 것과 돌려주는 것은 주민 앞에서 한다(머리 위의 ! · ?). 목록이 다섯 줄보다 길면 스크롤한다(2026-11-19 — 그 전: ▲ ▼로 한 줄씩).
--  보상은 한 줄에 조각들로: 「경험치 441」 · [달돈 그림] 73 · [물약 그림] x10 · [무기 그림] Lv.30 창 — 아이템은 그 그림과 함께
--   (사용자 2026-10-13: "강화창이랑 퀘스트 보상에 아이템그림 들어가야합니다." — 그 앞에는 「경험치 441 · 달돈 73 · 물약 10」처럼 글뿐이었다)
--  화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Quests = require(lune.sim.quests)
local Lang = require(lune.lang) -- 받을 때 들은 말을 한 줄씩 화면의 말로(이어 붙인 글은 사전에 없다 — 2026-12-16)
local Navi = require(lune.ui.navi) -- (길찾기 단추: 그 퀘스트에 갈 곳이 있는가 — 2026-11-28)
local WM = require(lune.ui.worldmap) -- (지금 레벨의 사냥터 — 2026-12-27 S868)
local SCENES = require(lune.data["scenes.generated"])
local Items = require(lune.sim.items)
local N = require(lune.config.numbers) -- 레벨 상한(Lv.200이면 경험치를 받지 않는다 — 2026-12-11 S721)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local Stage = require(script.Parent.Parent.stage)
local ItemCell = require(script.Parent.itemCell)

local C = Ui.COLOR
local ROWS = 5
local ROW = 26 -- 목록의 한 줄
local W = 300
local TAB_H = 22
local TABS = { "진행 중", "시작 가능", "완료" }

local QuestWindow = {}
QuestWindow.BAR = 4 -- 목록 오른쪽의 스크롤 막대 자리(점 — 2026-11-19)
QuestWindow.ROWS = ROWS
QuestWindow.TABS = TABS
QuestWindow.TEXT_LINES = 5 -- 줄거리가 쓰는 줄 수
QuestWindow.W = W

QuestWindow.DROP, QuestWindow.DROP_SURE, QuestWindow.DROP_WAIT = "포기", "정말 포기", 3 -- 포기 단추 · 한 번 누른 뒤의 글 · 다시 누를 수 있는 초

-- 창 아래 칸에 쓰는 글(2026-12-16 검은 용 사가 점검): 메인의 줄거리(def.text)는 그 퀘스트에서 밝혀지는 것까지 적은 글이라,
--  「진행 중」 · 「시작 가능」(레벨이 모자란 다음 메인까지)에 띄우면 연출보다 먼저 반전을 말했다(예: Lv.146부터 「봉인의 문 — 대신이 용이 된다」).
--  → 끝내기 전의 메인은 받을 때 주는 사람이 하는 말(def.offer — 주인공의 말 「@hero …」 같은 「@id」 줄은 뺀다), 끝낸 뒤에는 줄거리. 부탁 · 전직은 전과 같다
function QuestWindow.storyText(def, done: boolean?): string
	if done or def.kind ~= "main" or type(def.offer) ~= "table" then
		return def.text
	end
	local out = {}
	for _, line in def.offer do
		if not string.match(line, "^@%w+ ") then
			table.insert(out, Lang.t(line))
		end
	end
	return if #out > 0 then table.concat(out, " ") else def.text
end

function QuestWindow.size(): (number, number)
	return W, TAB_H + ROWS * ROW + 12 + QuestWindow.TEXT_LINES * 16 + 8 + 16 + 16 + 20 + Ui.M.button + 4
end

-- 보상의 조각들(왼쪽부터 놓는다) { icon 그림 이름(없으면 글만), text }: 「2차 전직」 · 「경험치 441」 · [달돈] 73 · [물약] x10 · [무기] Lv.30 창
--  물약은 내 레벨에 쓸 수 있는 가장 좋은 것, 장비는 내 직업의 것 · 성능은 보통(sim/hero.luau의 questDone이 주는 그대로)
QuestWindow.REWARD_MAX = 5 -- 조각의 수(전직 · 경험치 · 달돈 · 물약 · 장비)
QuestWindow.REWARD_GAP = 12 -- 조각 사이
QuestWindow.REWARD_ICON = 21 -- 그림(18)과 그 뒤의 글 사이까지
function QuestWindow.rewardParts(reward, level: number, class: string)
	local parts = {}
	if reward.job then
		table.insert(parts, { text = ("%d차 전직"):format(reward.job) })
	end
	if reward.xp > 0 and level < N.LEVEL_CAP then -- (2026-12-11 S721: Lv.200이면 경험치는 들어오지 않는다(Hero.gainXp) — 그 전에는 11지역 「검은 잎」 · 「천년 단풍 아래」(Lv.200)에 「경험치 4897만」이 적혀 있었다)
		table.insert(parts, { text = ("경험치 %s"):format(Format.short(reward.xp)) })
	end
	if reward.money > 0 then
		table.insert(parts, { icon = "coin", text = Format.short(reward.money) })
	end
	if reward.potions > 0 then
		table.insert(parts, { icon = Items.potionFor(level).icon, text = ("x%d"):format(reward.potions) })
	end
	if (reward.scrolls or 0) > 0 then
		local scroll = Items.goods("scroll_return")
		table.insert(parts, { icon = if scroll then scroll.icon else "scroll", text = ("x%d"):format(reward.scrolls) })
	end
	if (reward.store or 0) > 0 then
		table.insert(parts, { text = ("창고 칸 +%d(계정에 한 번)"):format(reward.store) }) -- 2026-10-18: 창고는 계정의 것(한 번만 늘어난다) · 2026-11-21: 그것을 글에도 적는다 — 둘째 캐릭터가 같은 부탁을 끝내면 「창고 칸 +4」라고 적혀 있는데 아무것도 늘지 않았다
	end
	if reward.gear then
		local it = Items.make(reward.gear.slot, reward.gear.stage, Items.data.NORMAL, class)
		table.insert(parts, { icon = ItemCell.icon(it), text = Items.name(it) })
	end
	return parts
end
-- 조각들의 자리: { { icon = 그림의 x(그림이 없으면 nil), text = 글의 x } … } 와 전체 폭(창의 폭 안이어야 한다 — 자동 검사가 모든 퀘스트 x 직업으로 본다)
function QuestWindow.rewardLayout(parts)
	local at, x = {}, 0
	for i, p in parts do
		local iconX = nil
		if p.icon then
			iconX = x
			x += QuestWindow.REWARD_ICON
		end
		at[i] = { icon = iconX, text = x }
		x += Ui.measure(p.text) + (if i < #parts then QuestWindow.REWARD_GAP else 0)
	end
	return at, x
end

-- 그 탭의 목록(퀘스트의 이름표들). tab = 1 진행 중 · 2 시작 가능 · 3 완료
function QuestWindow.listOf(tab: number, book, level: number): { string }
	if tab == 2 then
		return Quests.listOpen(book, level)
	elseif tab == 3 then
		return Quests.listDone(book)
	end
	return Quests.active(book)
end

-- 「시작 가능」에서 고른 퀘스트의 받는 곳: 「샛별 · 초승달 마을」 · 집 안이면 「갈매 · 은달 항구 「갈매의 집」」
--  (2026-11-28 플레이어 글 「길치를 위한 개선책」 — 전에는 집의 이름만 적어 어느 마을의 집인지 몰라 다른 맵까지 헤맸다)
function QuestWindow.giverText(def, names): string
	local who = (names and names[def.giver]) or "주민"
	local place, house = Quests.giverPlace(def)
	if house then
		return ("받는 곳: %s · %s 「%s」"):format(who, place, house)
	end
	return if place then ("받는 곳: %s · %s"):format(who, place) else ("받는 곳: %s"):format(who)
end
-- 「진행 중」에서 할 일을 다 한 퀘스트의 돌려줄 곳: 「돌려줄 곳: 은달 항구 「갈매의 집」」 · 집 밖이면 「돌려줄 곳: 수비대 야영지」
function QuestWindow.backText(def): string
	local place, house = Quests.placeParts(Quests.endScene(def))
	if house then
		return ("돌려줄 곳: %s 「%s」"):format(place, house)
	end
	return if place then ("돌려줄 곳: %s"):format(place) else ""
end
-- 지금 레벨에 맞는 사냥터: { text(「분화구 Lv.91~96」), key(길찾기의 이름표 — 이미 그 맵에 있으면 nil) } — 갈 수 있는 곳에서 고른다(worldmap.luau WM.best). 없으면 nil
QuestWindow.HUNT = "지금 레벨의 사냥터"
function QuestWindow.huntSpot(book, level: number, scene: string?)
	local from = if scene then SCENES.base(scene) else nil
	local rid, id = WM.best(level, if from then function(key: string): boolean
		return Navi.path(from, key, book) ~= nil
	end else nil)
	local n = if rid and id then WM.node(rid, id) else nil
	if not n then
		return nil
	end
	local mineR, mineN = WM.nodeOf(scene)
	return { text = ("%s %s"):format(n.label, WM.levelText(n)), key = if mineR == rid and mineN == id then nil else WM.naviKey(rid :: string, id :: string) }
end
-- 길찾기 단추(2026-11-28): 월드맵의 것과 같은 말
QuestWindow.NAVI_ON, QuestWindow.NAVI_OFF, QuestWindow.NAVI_W = "길찾기", "길찾기 끄기", 100

function QuestWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local tab = 1
	local selected: { string? } = { nil, nil, nil } -- 탭마다 고른 퀘스트
	local scrollTop = false -- 탭을 바꿨다: 목록을 맨 위로
	local tabs = {}
	local tx = 0
	for i, name in TABS do
		tabs[i] = Ui.tab(body, name, tx, 0, function()
			if tab ~= i then
				tab = i
				scrollTop = true
				view.refresh()
			end
		end)
		tx += tabs[i].width + 16
	end
	-- 목록(2026-11-19 검토 — 가방 · 상점처럼 스크롤): 그 전에는 다섯 줄 + 17x17의 ▲ ▼로 한 번에 한 줄씩 넘겨, 퀘스트가 스무 개면 열다섯 번을 눌러야 했다.
	--  이제 다섯 줄 높이의 스크롤 틀 안에 모든 줄(휠 · 끌기 · 오른쪽의 막대). 고른 줄은 왼쪽에 민트 줄, 이름은 본문 글씨(메인 · 전직은 노랑 · 아직 못 받는 것은 흐리게)
	local rows = {}
	local scroll = Ui.scroll(body, 0, TAB_H, w, ROWS * ROW, ROWS * ROW)
	local rw = w - QuestWindow.BAR -- (오른쪽의 스크롤 막대 자리)
	local function rowAt(i: number)
		local row = rows[i]
		if row then
			return row
		end
		local frame = Ui.group(scroll, 0, (i - 1) * ROW, rw, ROW - 2, "Row" .. i)
		local back = Ui.box(frame, 0, 0, rw, ROW - 2, C.panel2, 1)
		local mark = Ui.box(frame, 0, 0, 2, ROW - 2, C.accent)
		local name = Ui.text(frame, "", 10, 6, rw - 70, { font = "body" })
		local lv = Ui.text(frame, "", rw - 56, 7, 50, { align = "right", color = C.dim })
		row = { id = nil :: string?, frame = frame, back = back, mark = mark, name = name, lv = lv }
		Ui.hit(frame).Activated:Connect(function()
			selected[tab] = row.id
			view.refresh()
		end)
		rows[i] = row
		return row
	end
	for i = 1, ROWS do
		rowAt(i)
	end
	local y = TAB_H + ROWS * ROW + 4
	Ui.line(body, 0, y, w)
	local text = Ui.text(body, "", 0, y + 8, w, { lines = QuestWindow.TEXT_LINES, line = 16, color = C.dim })
	y += 8 + QuestWindow.TEXT_LINES * 16 + 8
	local todo = Ui.text(body, "", 0, y, w)
	-- 할 일 아래에: 무엇을 어디서 잡아야 하는지(사용자 2026-10-07: "뭘잡아야 갑옷조각이 나오는지를 자연스럽게 적어둬야")
	local where = Ui.text(body, "", 0, y + 16, w, { color = C.accent })
	-- 보상: 조각들을 왼쪽부터 — 아이템은 그 그림(18x18)과 글, 경험치 · 전직은 글만
	local ry = y + 33
	local rewards = {}
	for i = 1, QuestWindow.REWARD_MAX do
		rewards[i] = { icon = Ui.smallIcon(body, "coin", 0, ry), text = Ui.text(body, "", 0, ry + 4, w, { color = C.gold }) }
	end
	local function showReward(reward, level: number, class: string)
		local parts = if reward then QuestWindow.rewardParts(reward, level, class) else {}
		local at = QuestWindow.rewardLayout(parts)
		for i, slot in rewards do
			local p = parts[i]
			Ui.setWorldIcon(slot.icon, if p then p.icon else nil)
			slot.text:set(if p then p.text else "")
			if p then
				if at[i].icon then
					slot.icon.Position = UDim2.fromOffset(at[i].icon, ry)
				end
				slot.text:move(at[i].text, ry + 4)
			end
		end
	end
	-- 포기: 모은 것이 사라지므로 한 번 더 묻는다 — 누르면 「정말 포기」로 바뀌고, 3초 안에 다시 누르면 포기한다(2026-10-18 — 전에는 한 번에 사라졌다)
	local armed: { id: string, at: number }? = nil
	local drop
	drop = Ui.button(body, QuestWindow.DROP, w - 100, y + 54, 100, function()
		if tab == 1 and selected[1] then
			if armed and armed.id == selected[1] and os.clock() - armed.at <= QuestWindow.DROP_WAIT then
				armed = nil
				drop:setText(QuestWindow.DROP)
				ctx.send("Quest", "drop", selected[1])
				selected[1] = nil
			else
				local mine = { id = selected[1], at = os.clock() }
				armed = mine
				drop:setText(QuestWindow.DROP_SURE)
				task.delay(QuestWindow.DROP_WAIT, function()
					if armed == mine then
						armed = nil
						drop:setText(QuestWindow.DROP)
					end
				end)
			end
		end
	end)
	-- 길찾기(2026-11-28 — 플레이어 글 「길치를 위한 개선책」: "가능한 퀘스트 리스트에서 퀘스트 발견하면 마을에 있는 집인데 다른데까지 막 가는 일이 좀 많이 허다합니다"):
	--  전에는 이 창에 길찾기가 없어, 알리미에 뜨지 않는 퀘스트(부탁은 둘까지만 뜬다)는 「받는 곳」의 글만 보고 찾아가야 했다.
	--  이제 고른 퀘스트로 머리 위 화살표를 켠다 — 알리미의 화살표 단추 · 월드맵의 「길찾기」와 같은 것(하나만 켜진다 · 다시 누르면 끈다).
	--  시작 가능 = 주는 주민까지(집 안이면 그 집의 문을 지나) · 진행 중 = 지금 진행에 맞는 곳(사냥터 · 돌려줄 주민). 갈 곳이 없으면(잠긴 퀘스트 · 끝낸 퀘스트) 보이지 않는다
	local btnY = y + 54
	-- 지금 레벨의 사냥터(2026-12-27 S868 — 디스코드 질문 「92렙인데 98퀘 받으려고 사냥으로 레벨업 하긴 좀 빡센데」 · 「사냥효율은 어디가 젤 좋나요」):
	--  전에는 「Lv.98가 되면 받는다」만 적혀 있어 그때까지 어디서 무엇을 할지 다른 사람에게 물어야 했다 → 그 자리에서 사냥터의 이름과 길찾기를 준다
	local huntHead = Ui.text(body, QuestWindow.HUNT, 0, btnY + 1, w - QuestWindow.NAVI_W - 8, { color = C.dim })
	local huntAt = Ui.text(body, "", 0, btnY + 14, w - QuestWindow.NAVI_W - 8, { color = C.green })
	local naviKey: string? = nil -- 단추가 켤 길찾기(퀘스트의 이름표 · 사냥터면 "map:장면")
	local naviBtn = Ui.button(body, QuestWindow.NAVI_ON, w - QuestWindow.NAVI_W, btnY, QuestWindow.NAVI_W, function()
		if naviKey and ctx.setNavi then
			ctx.setNavi(naviKey)
			view.refresh()
		end
	end)
	naviBtn.frame.Name = "Navi"
	naviBtn.frame.Visible = false
	local function showNavi(id: string?, book, level: number)
		local can = id ~= nil and tab ~= 3 and ctx.setNavi ~= nil and Navi.target(id, book, level, if ctx.daily then ctx.daily() else nil) ~= nil
		naviKey = if can then id else nil
		local locked = id ~= nil and tab == 2 and not can and Quests.state(book, level, id) == "locked"
		local hunt = if tab ~= 3 and (id == nil or locked) then QuestWindow.huntSpot(book, level, if ctx.scene then ctx.scene() else nil) else nil
		huntHead:show(hunt ~= nil)
		huntAt:show(hunt ~= nil)
		if hunt then
			huntAt:set(hunt.text)
			naviKey = if ctx.setNavi then hunt.key else nil
			can = naviKey ~= nil
		end
		naviBtn.frame.Visible = can
		if can then
			local on = ctx.navi ~= nil and ctx.navi() == naviKey
			naviBtn:setText(if on then QuestWindow.NAVI_OFF else QuestWindow.NAVI_ON)
			naviBtn:setMain(on)
			-- (「포기」가 보이면 그 왼쪽에)
			naviBtn.frame.Position = UDim2.fromOffset(if drop.frame.Visible then w - 100 - 6 - QuestWindow.NAVI_W else w - QuestWindow.NAVI_W, btnY)
		end
	end
	function view.refresh()
		if armed and (tab ~= 1 or armed.id ~= selected[1]) then
			armed = nil -- 다른 퀘스트를 골랐다: 「정말 포기」를 되돌린다
			drop:setText(QuestWindow.DROP)
		end
		local book = ctx.quests() or {}
		local me = ctx.me()
		local level = if me then me.level else 1
		local class = if me then me.class else "axion"
		local list = QuestWindow.listOf(tab, book, level)
		for i, t in tabs do
			t:setOn(i == tab)
		end
		-- 고른 것이 목록에서 빠졌으면(돌려줬다 · 받았다) 첫 줄을 고른다
		if selected[tab] and not table.find(list, selected[tab] :: string) then
			selected[tab] = nil
		end
		selected[tab] = selected[tab] or list[1]
		-- 스크롤: 줄 수만큼의 길이 · 다섯 줄을 넘을 때만 막대와 끌기 · 탭을 바꾸면 맨 위로(같은 탭에서 다시 그릴 때는 보던 자리 그대로)
		local long = #list > ROWS
		scroll.CanvasSize = UDim2.fromOffset(0, math.max(ROWS, #list) * ROW)
		scroll.ScrollingEnabled = long
		scroll.ScrollBarThickness = if long then QuestWindow.BAR - 1 else 0
		if scrollTop or not long then
			scrollTop = false
			scroll.CanvasPosition = Vector2.new(0, 0)
		end
		for i = 1, math.max(#rows, #list) do
			local row = rowAt(i)
			local id = list[i]
			row.id = id
			row.frame.Visible = id ~= nil
			if id then
				local def = Quests.def(id)
				local on = id == selected[tab]
				local locked = tab == 2 and Quests.state(book, level, id) == "locked"
				local boss = Quests.isBoss(id) -- 보스 퀘스트(2026-12-04 S616): 「보스 · 이름」 · 붉은 글(부탁과 가른다)
				row.name:set(if boss then ("%s · %s"):format(Quests.BOSS_TAG, def.name) else def.name)
				row.name:color(if locked then C.off elseif boss then C.red elseif def.kind == "side" then C.text else C.gold)
				row.lv:set("Lv." .. def.lv)
				row.lv:color(if locked then C.red else C.dim)
				row.back.BackgroundTransparency = if on then 0 else 1
				row.mark.Visible = on
			end
		end
		local id = selected[tab]
		local def = id and Quests.def(id)
		drop.frame.Visible = false
		if def and tab == 1 then
			text:set(QuestWindow.storyText(def))
			todo:set(table.concat(Quests.todo(book, id, ctx.npcNames()), " · "))
			todo:color(if Quests.isReady(book, id) then C.green else C.text)
			where:set(if Quests.isReady(book, id) then QuestWindow.backText(def) else require(script.Parent.Parent.input).upShow(table.concat(Quests.hints(book, id), " · "))) -- (다 했으면 돌려줄 곳 — 집 안이면 그 마을과 집: 2026-11-28)
			where:color(C.accent)
			showReward(def.reward, level, class)
			drop.frame.Visible = def.kind == "side"
		elseif def and tab == 2 then
			local locked = Quests.state(book, level, id) == "locked"
			text:set(QuestWindow.storyText(def))
			todo:set(QuestWindow.giverText(def, ctx.npcNames()))
			todo:color(C.text)
			where:set(if locked then ("Lv.%d가 되면 받는다"):format(def.lv) elseif Stage.touchLike() then "그 주민 앞에서 「말 걸기」를 눌러 받는다" elseif require(script.Parent.Parent.input).upText() == "↑" then "그 주민 앞에서 ↑ 를 눌러 받는다" else "그 주민 앞에서 W 를 눌러 받는다") -- (폰에는 ↑ 키가 없다 — 상호작용 단추가 주민 앞에서 「말 걸기」로 바뀐다 · 2026-11-19)
			where:color(if locked then C.red else C.accent)
			showReward(def.reward, level, class)
		elseif def then
			text:set(def.text)
			todo:set("끝낸 퀘스트")
			todo:color(C.dim)
			where:set("")
			showReward(def.reward, level, class)
		else
			text:set(if tab == 1
				then "하는 중인 퀘스트가 없다. 머리 위에 ! 가 뜬 주민에게 말을 건다."
				elseif tab == 2 then "지금 받을 수 있는 퀘스트가 없다."
				else "아직 끝낸 퀘스트가 없다.")
			todo:set("")
			where:set("")
			showReward(nil, level, class)
		end
		showNavi(if def then id else nil, book, level)
	end
	return view
end

return QuestWindow
