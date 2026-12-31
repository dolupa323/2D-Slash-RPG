-- 겨울 이벤트 「눈꽃 달밤」의 창(이벤트 창의 배너 → 이 창 — 2026-11-24 · 공방 js/lune/design/winter.js의 WINTER.event).
--  사용자: "카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  2026-11-28 사용자 "이벤트 ui 너무 구려 지금 이벤트같지가 않아" → 다시 그림(겉모습 = winter.js의 look):
--   위 = 그림 띠(밤하늘 · 달 · 내리는 눈 · 눈 덮인 땅 위의 이벤트 펫 · 큰 제목 · 끝나는 날과 D-n · 가진 눈꽃) / 탭 다섯 / 탭마다 보상의 그림이 있는 칸:
--   여정 = 왼쪽 장 다섯 · 오른쪽 고른 장의 보상 그림(움직이는 펫 · 탈것)과 미션 / 버닝 = Lv.10 ~ 150의 길 위에 보상 마디 / 모으기 = 눈꽃 마흔 칸 · 눈 치우기 칸 · 버프 넷 /
--   상점 = 그림 칸 넷씩 / 패스 = 옆으로 미는 서른 단계(무료 · 프리미엄 두 줄)와 이번 주 미션.
--  셈과 받기는 서버가 한다(sim/winter.luau — 화면은 서버가 준 판 ctx.winter()를 그린다).
--  2026-11-30 사용자 "눈꽃 모으기는 삭제해  눈치우기랑 그 기반으로 사냥버프 충전하는것만 살려" · "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해":
--   「모으기」 탭 → 「치우기」(눈 치우기 칸 하나 + 사냥 버프) · 여정 · 버닝 · 패스의 큰 「받기」 단추를 없애고 받을 수 있는 칸(미션 줄 · 버닝의 마디 · 패스의 칸)을 눌러 그것 하나만 받는다
--   (누르는 칸의 이름: 미션 줄 Mission_<id>의 Take · 장 보상 단추 ChapterTake · 버닝 BurnCell_<레벨> · 패스 PassCell_<줄>_<단계> — 시험 202)
--  펫 · 탈것의 그림은 Sprite로 장을 넘긴다(BindToRenderStep — 창이 닫히면 view.destroy가 푼다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Winter = require(lune.sim.winter)
local Bag = require(lune.sim.bag)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local Sprite = require(script.Parent.Parent.sprite)
local FolkTab = require(script.Parent.folkTab) -- 「놀이」 탭(민속놀이 — 「설날 대축제」 동안만 · 2026-12-23 S846)
local Titles = require(lune.sim.titles)
local Kit = require(script.Parent.kit)
local WinterScene = require(script.Parent.winterScene) -- (그림 띠 · 펫을 세우는 틀 — 이벤트 창 · 카운트다운 창과 같은 판, 2026-11-28)

local WinterWindow = {}
local C = Ui.COLOR
local D = Winter.DATA
local W = Winter.WORDS
local S = D.layout
local L = D.look
local TABS = { "journey", "burn", "snow", "shop", "pass", "more" } -- (2026-12-01 「매주」 = 겨울 내내 — 맨 끝에) -- (2026-11-27 「여정」을 맨 앞에 — 처음 여는 사람이 할 일부터 본다)
WinterWindow.TABS = TABS
-- 그 축제의 탭 줄(2026-12-23 S846): 둘째 축제 「설날 대축제」는 「놀이」가 맨 앞
function WinterWindow.tabsOf(phase: number): { string }
	if phase < 2 then
		return TABS
	end
	local out = { "folk" }
	for _, id in TABS do
		table.insert(out, id)
	end
	return out
end
WinterWindow.tab = nil :: string? -- 고른 탭(창을 닫았다 열어도 남는다 · 아직 고르지 않았으면 그 축제의 맨 앞 탭)
WinterWindow.shopSec = nil :: string? -- 상점에서 고른 칸("seol" 설날 장터 · "snow" 눈꽃 상점 — 둘째 축제부터 둘로 나뉜다)
WinterWindow.phase = nil :: number? -- 「패스」 · 「매주」 탭에서 보는 차수(nil = 지금 차수 · 지난 차수의 남은 보상을 볼 때만 그 수 — 2026-12-01 밤: 1차 · 2차)
WinterWindow.chapter = nil -- 여정에서 고른 장(없으면 아직 다 받지 않은 첫 장)
WinterWindow.oldJourney = false -- 「설날 대축제」 동안 눈꽃 여정(지난 여정)을 보고 있나(2026-12-30 S916 — 처음에는 새로 시작한 설날 여정)
WinterWindow.burnSel = nil -- 버닝에서 눌러 본 마디의 레벨(아래 칸에 그 보상의 글 — 없으면 다음 보상)
local BIND = "LuneWinterWindow"

-- 눈꽃 여정의 목록 치수(시험 202): 미션 한 줄
WinterWindow.JOURNEY_ROWS = { head = 0, row = L.journey.row, gap = 0 }

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 여정의 미션 하나의 상태(v = 서버의 판) → "got" · "done" · "wait"
function WinterWindow.missionState(v, id: string): string
	local jr = v and v.jr
	if jr and table.find(jr.got, id) then
		return "got"
	elseif jr and table.find(jr.done, id) then
		return "done"
	end
	return "wait"
end

-- 창의 제목(windows.luau가 묻는다): 둘째 축제 동안은 그 축제의 이름 「설날 대축제」(2026-12-23 S846 — 그 전에는 「눈꽃 달밤」)
function WinterWindow.title(): string?
	local n = Winter.phaseOf(Winter.clock())
	local PD = D.pass.phases and D.pass.phases[n]
	return if n >= 2 and PD then PD.fest else nil
end

function WinterWindow.size()
	return L.w, L.head.h + L.tabH + 8 + L.bodyH + L.noteH
end
-- 탭 속의 윗줄(창의 속에서)
function WinterWindow.top(): number
	return L.head.h + L.tabH + 8
end

-- 그 단계의 보상의 글(줄 = "free" · "paid")
function WinterWindow.stepText(line: string, step: number): string
	return Winter.giftText(D.pass[line][step])
end

-- 눈꽃 상점: 이 계정 · 캐릭터가 그것을 가졌나(화면의 것으로 — 서버가 다시 본다) → 가졌다(또는 한도를 채웠다) · 산 수 · 한도
function WinterWindow.owned(item, me, cash, v): (boolean, number, number?)
	local function has(listOf, id)
		return listOf ~= nil and table.find(listOf, id) ~= nil
	end
	if item.kind == "mount" then
		return cash ~= nil and has(cash.mounts, item.ride), 0, nil
	elseif item.kind == "pet" then
		return cash ~= nil and has(cash.pets, item.ride), 0, nil
	elseif item.kind == "dskin" then
		return cash ~= nil and has(cash.dskins, item.dskin), 0, nil
	elseif item.kind == "bubble" then -- (말풍선 · 이름표 테두리 — 2026-11-28)
		return cash ~= nil and has(cash.bubbles, item.bubble), 0, nil
	elseif item.kind == "ntag" then
		return cash ~= nil and has(cash.ntags, item.ntag), 0, nil
	elseif item.kind == "title" then
		return require(lune.sim.titles).hasInView(me, item.title), 0, nil -- (이 계정의 어디에든 — 창고 · 다른 캐릭터: 2026-12-05)
	elseif item.limit then
		local n = (v and v.shop and v.shop[item.id]) or 0
		return n >= item.limit, n, item.limit
	end
	return false, 0, nil
end

-- 데미지 스킨의 숫자판(UI 키트의 부품 이름 — 없으면 nil)
local function skinPart(id: any): string?
	local q = require(lune.sim.event).dskin(id)
	return q and q.part
end
-- 보상 하나의 그림(펫 · 탈것 · 물건 — 칭호 · 장비는 없다) · 수(없으면 nil)
local function partOf(r, level: number?): (string?, number?)
	local icon = Winter.partIcon(r, level)
	if r.k == "gear" then
		icon = "a_suit2"
	end
	local n = if (r.k == "coin" or r.k == "dust" or r.k == "potion" or r.k == "item" or r.k == "box") then (r.n or 1) else nil
	return icon, n
end
-- 보상들 가운데 가장 앞에 내세울 것(펫 · 탈것 > 물건 > 달가루 > 눈꽃)
local function leadPart(list)
	local rank = { pet = 1, mount = 1, chair = 1, wskin = 1, horn = 1, dskin = 1, bubble = 1, ntag = 1, gear = 2, item = 3, box = 3, dust = 4, potion = 5, coin = 6, title = 7 } -- (장비가 물건보다 앞 — 2026-11-30 사용자 "장비도 주고": 버닝의 마디에 장비 그림이 보인다)
	local best, br = nil, 99
	for _, r in list do
		local k = rank[r.k] or 9
		if k < br then
			best, br = r, k
		end
	end
	return best
end
WinterWindow.leadPart = leadPart

function WinterWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local holder: Frame? = nil
	local note, noteTone = nil, nil
	local asking: string? = nil -- "burn" · "premium" — 한 번 묻는 중 · "gift" = 프리미엄 선물의 닉네임 칸(2026-12-04 S615)
	local giftTo = "" -- 선물 받을 사람의 닉네임(창을 다시 그려도 적은 것이 남게)
	local busy = false
	local drawn = {} -- 지금 그려 둔 것의 바탕(같으면 다시 그리지 않는다 — 내 상태가 올 때마다 지우고 그리면 밀어 둔 목록이 맨 위로 돌아간다)
	local scroller: ScrollingFrame? = nil -- 지금 탭의 밀어 보는 목록(다시 그릴 때 밀어 둔 자리를 지킨다)
	local pageSprites = {}
	local folkPage = nil -- 「놀이」 탭의 그림(장마다 folkPage.step)
	local t0 = os.clock()
	local K = L.head
	local TOP = WinterWindow.top()
	local BH = L.bodyH

	-- 움직이는 그림을 담는 틀(한 점 = 창 dot점) · 서기 첫 장의 보이는 폭 · 높이 — 그림 판과 같은 셈(ui/winterScene.luau)
	local world = WinterScene.world
	local sizeOf = WinterScene.sizeOf
	-- 펫 · 탈것 하나를 세운다(발 = 틀의 (fx, fy) 점) — list에 넣으면 장을 넘긴다
	local function stand(list, parent: Frame, id: string, fx: number, fy: number, z: number?)
		if not Sprite.has(id) then
			return nil
		end
		local sp = Sprite.new(parent, id, z or 3)
		local item = { sp = sp, x = fx, y = fy, phase = #list * 0.37, scale = 1 / Sprite.sizeOn(sp.char.size or 1) }
		table.insert(list, item)
		sp:set("idle", 1, fx, fy, 1, item.scale)
		return item
	end

	-- ---------- 그림 띠(밤하늘 · 달 · 내리는 눈 · 눈 덮인 땅 — 이벤트 창의 배너 · 카운트다운 창과 같은 판 ui/winterScene.luau) ----------
	-- (2026-12-01 밤 2 — 사용자 "아예이름이달라서 다른이벤트처럼 느껴져야하는거야": 띠의 제목 · 끝나는 날 · 하늘 · 펫이 지금의 축제(첫눈 축제 · 오로라 새해)를 따른다.
	--  축제가 바뀌면(창을 연 채 날이 넘어가도) 띠를 다시 그린다 — headPart)
	local headRoot = Ui.group(body, 0, 0, w, K.h, "Head")
	headRoot.ClipsDescendants = true
	local head: Frame = nil :: any -- (축제가 바뀌면 이 속 틀을 지우고 새로)
	local scene, subText, purseBack, purse, endText
	local purse2Back, purse2 -- 둘째 재화(엽전 — 2026-12-23 S846)의 판
	local headPart = 0
	local function drawHead(n: number)
		headPart = n
		if head then
			head:Destroy()
		end
		head = Ui.group(headRoot, 0, 0, w, K.h, "Part" .. n)
		local PD = (D.pass.phases and D.pass.phases[n]) or {}
		local PL = PD.look or {}
		scene = WinterScene.new(head, 0, 0, w, K.h, { ground = K.ground, dot = K.dot, sky = PL.sky, aurora = PL.aurora })
		-- 제목(그 축제의 이름) · 그 축제가 끝나는 날 · 가진 눈꽃
		local title = PD.fest or W.title
		Ui.text(head, title, 15, K.titleY + 1, 170, { font = "title", color = hex(L.titleShade) })
		Ui.text(head, title, 14, K.titleY, 170, { font = "title", color = hex(L.title) })
		WinterWindow.headTitle = title -- (시험 202가 읽는다)
		local to = PD.to or D.to
		endText = Format.fill(W.till, { m = to[2], d = to[3] })
		subText = Ui.text(head, endText, 14, K.subY, 170, { color = hex(PL.sub or L.sub) })
		purseBack = Ui.box(head, 12, K.purseY - 2, 96, 18, hex(L.titleShade))
		purseBack.BackgroundTransparency = 0.35
		Ui.smallIcon(head, D.coin.id, 13, K.purseY - 2)
		purse = Ui.text(head, "", 33, K.purseY + 2, 72, { color = hex(L.purse) })
		purse2Back, purse2 = nil, nil
		if D.coin2 and n >= D.coin2.phase then -- 「설날 대축제」: 엽전도 곁에(자리는 눈꽃의 글 뒤 — refresh)
			purse2Back = Ui.box(head, 96, K.purseY - 2, 60, 18, hex(L.titleShade))
			purse2Back.BackgroundTransparency = 0.35
			Ui.smallIcon(purse2Back, D.coin2.id, 1, 0)
			purse2 = Ui.text(purse2Back, "", 21, 4, 72, { color = hex(PL.purse or L.purse) })
		end
		scene.row(PL.parade or L.parade, L.paradeX, L.paradeGap * scene.ratio) -- 띠에 서는 펫(그 축제의 것 — 사이는 펫의 점으로 paradeGap)
	end
	WinterWindow.headPart = function()
		return headPart
	end
	drawHead(Winter.phaseOf(Winter.clock()))

	-- ---------- 탭 줄 · 결과 줄 ----------
	local tabs = {}
	local tabY = K.h + 4
	local tabsFor = 0 -- 지금 그려 둔 탭 줄의 축제
	local function tabNow(): string
		local list = WinterWindow.tabsOf(headPart)
		return if WinterWindow.tab and table.find(list, WinterWindow.tab) then WinterWindow.tab else list[1]
	end
	local function drawTabs()
		tabsFor = headPart
		for _, t in tabs do
			t.frame:Destroy()
		end
		table.clear(tabs)
		local list = WinterWindow.tabsOf(headPart)
		local total = 0
		for _, id in list do
			total += Ui.measure(W.tabs[id])
		end
		local gap = math.clamp(math.floor((w - 4 - total) / math.max(1, #list - 1)), 6, 16) -- (탭이 일곱인 축제의 긴 말 — 사이를 좁힌다)
		local tx = 2
		for _, id in list do
			local item = Ui.tab(body, W.tabs[id], tx, tabY, function()
				if tabNow() ~= id then
					WinterWindow.tab = id
					note, asking = nil, nil
					view.refresh()
					if ctx.winterFetch and id ~= "folk" then
						ctx.winterFetch() -- (창을 연 채 사냥 · 놀이를 했으면 수가 옛것이다 — 2026-12-31 S922)
					end
				end
			end)
			item.frame.Name = "Tab_" .. id
			tabs[id] = item
			tx += item.width + gap
		end
	end
	drawTabs()
	Ui.line(body, 0, TOP - 4, w)
	local noteText = Ui.text(body, "", 0, TOP + BH + 2, w, { color = C.dim })

	-- 서버에 보낸다(action · a) → 답대로 결과 줄
	local function act(action: string, a: any?)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local res = ctx.winterDo(action, a)
			busy = false
			if res then
				if res.msg then
					note, noteTone = res.msg, if res.ok then C.green else C.red
				elseif res.ok then
					note, noteTone = Winter.More.WORDS.got, C.green -- 「받음」(2026-12-11 S722 — 전에는 단추의 글 「받기」를 적어 받았다는 말이 아니었다)
				end
			end
			asking = nil
			view.refresh()
		end)
	end

	-- 칸(카드): 바탕 + 윗줄의 밝은 선 · hot = 고른 것
	local function card(parent: Instance, x: number, y: number, cw: number, ch: number, hot: boolean?): Frame
		local f = Ui.box(parent, x, y, cw, ch, hex(if hot then L.chipHot else L.chip))
		Ui.box(f, 0, 0, cw, 1, if hot then C.accent else C.line)
		return f
	end
	-- 보상들(그림 + 수)을 (x, y)부터 오른쪽으로 → 쓴 폭. right = true면 x가 오른쪽 끝
	local function rewards(parent: Instance, list, x: number, y: number, right: boolean?, dim: boolean?, level: number?): number
		local items = {}
		local total = 0
		for _, r in list do
			local icon, n = partOf(r, level)
			if icon and Ui.hasPic(icon) then
				local txt = if n then Format.short(n) else ""
				local tw = if txt ~= "" then Ui.measure(txt) + 2 else 0
				table.insert(items, { icon = icon, txt = txt, w = 18 + tw })
				total += 18 + tw + 4
			end
		end
		local cx = if right then x - total + 4 else x
		for _, it in items do
			local ic = Ui.smallIcon(parent, it.icon, cx, y)
			if dim then
				ic.ImageTransparency = 0.55
			end
			if it.txt ~= "" then
				Ui.text(parent, it.txt, cx + 19, y + 5, it.w - 18, { color = if dim then C.off else C.text })
			end
			cx += it.w + 4
		end
		return total
	end

	-- 묻는 줄(글 + [예] [아니오]) — (x, y)부터 폭 width
	local function askRow(parent: Frame, text: string, yes: string, no: string, y: number, onYes: () -> ())
		Ui.text(parent, text, 0, y + 1, w - 122, { color = C.gold, lines = 2, line = 12 })
		local a = Ui.button(parent, yes, w - 116, y, 56, onYes, { h = 22, main = true })
		a.frame.Name = "AskYes"
		local b = Ui.button(parent, no, w - 56, y, 56, function()
			asking = nil
			view.refresh()
		end, { h = 22 })
		b.frame.Name = "AskNo"
	end

	-- ---------- 눈꽃 여정 ----------
	--  왼쪽 = 장 다섯(고르면 오른쪽이 그 장) · 아래 「받기」 / 오른쪽 위 = 고른 장의 보상 그림(펫 · 탈것이 움직인다)과 이름 / 아래 = 미션(상태 · 이름 · 보상 그림)
	local function buildJourney(f: Frame, v)
		local J = Winter.JOURNEY
		local G = L.journey
		local jr = v.jr or { got = {}, done = {}, gift = {}, ready = 0 }
		-- 둘째 축제부터는 「설날 여정」 다섯 장으로 새로 시작한다(눈꽃 여정은 「지난 여정」 단추로 — 2026-12-30 S916)
		local two = (v.phase or 1) >= 2
		local jphase = if two and not WinterWindow.oldJourney then 2 else 1
		local chapters = {}
		for _, ch in J.chapters do
			if (ch.phase or 1) == jphase then
				table.insert(chapters, ch)
			end
		end
		local many = #chapters > 5 -- (장이 여섯이면 칸을 조금 낮춘다 — 아래의 안내 줄까지 한 화면에)
		local chip, chipH, row1, row2 = G.chip, G.chipH, 3, 17
		if many then
			chip, chipH, row1, row2 = 30, 28, 2, 15
		end
		local sel = WinterWindow.chapter
		if not sel or not chapters[sel] then
			sel = #chapters
			for i, ch in chapters do
				if not table.find(jr.gift, ch.id) then
					sel = i
					break
				end
			end
		end
		-- 왼쪽: 장 다섯
		for i, ch in chapters do
			local y = (i - 1) * chip
			local gifted = table.find(jr.gift, ch.id) ~= nil
			local got, ready = 0, 0
			for _, m in ch.missions do
				local st = WinterWindow.missionState(v, m.id)
				if st == "got" then
					got += 1
				elseif st == "done" then
					ready += 1
				end
			end
			local c = card(f, 0, y, G.listW, chipH, i == sel)
			c.Name = "Chapter_" .. ch.id
			if i == sel then
				Ui.box(c, 0, 0, 2, chipH, C.accent)
			end
			-- (장의 번호는 숫자만 — 이름에 폭을 준다: 영문 「Snowfield Adventurer」가 「Ch.2」 곁에서 넘쳤다)
			Ui.text(c, tostring(i), 6, row1, 8, { color = if gifted then C.green else hex(L.gold) })
			Ui.text(c, ch.name, 16, row1, G.listW - 20, { color = if gifted then C.dim else C.text })
			Ui.text(c, if ch.lv == "" then W.anyLv else "Lv." .. ch.lv, 6, row2, 70, { color = C.off })
			local right = if gifted then W.missionGot elseif ready > 0 then Format.fill(W.readyN, { n = ready }) else Format.fill(W.count, { n = got, max = #ch.missions })
			Ui.text(c, right, G.listW - 56, row2, 52, { align = "right", color = if gifted then C.green elseif ready > 0 then C.accent else C.dim })
			local hit = Ui.hit(c)
			hit.Activated:Connect(function()
				if WinterWindow.chapter ~= i then
					WinterWindow.chapter = i
					drawn.chapter = nil
					view.refresh()
				end
			end)
		end
		-- (2026-11-30: 모두 받는 「받기」 단추를 없앴다 — 다 한 미션의 줄을 눌러 그것 하나만 · 그 장의 미션을 모두 받았으면 여기에 「장 보상 받기」)
		local by = #chapters * chip + 4
		do
			local chS = chapters[sel]
			local allGot = true -- 그 장의 미션을 모두 받았나(서버 sim/winter.luau chapterAll과 같은 셈)
			for _, m in chS.missions do
				if WinterWindow.missionState(v, m.id) ~= "got" then
					allGot = false
				end
			end
			if allGot and not table.find(jr.gift, chS.id) then
				local gift = Ui.button(f, W.chapterTake, 0, by, G.listW, function()
					act("journey", "c:" .. chS.id)
				end, { main = true })
				gift.frame.Name = "ChapterTake"
			else
				local ready = if jphase == 2 then jr.ready2 else jr.ready1
				Ui.text(f, W.pickHint, 0, by + (if two then -2 else 2), G.listW, { color = if (ready or 0) > 0 then C.accent else C.off, lines = 2, line = 11 })
			end
			if two then
				local other = if jphase == 2 then jr.ready1 else jr.ready2 -- (저쪽 여정에 받을 것이 있으면 수를 적는다)
				local sw = Ui.button(f, (if jphase == 2 then W.journeyOld else W.journeyBack) .. (if (other or 0) > 0 then " " .. other else ""), 0, BH - 17, G.listW, function()
					WinterWindow.oldJourney = jphase == 2
					WinterWindow.chapter = nil
						view.refresh()
				end, { h = 16, font = "small" })
				sw.frame.Name = "JourneyOld"
			end
		end
		-- 오른쪽 위: 고른 장의 보상 그림
		local ch = chapters[sel]
		local rx = G.listW + 8
		local rw = w - rx
		local gifted = table.find(jr.gift, ch.id) ~= nil
		local show = Ui.box(f, rx, 0, rw, G.show, hex(L.night))
		show.Name = "Show"
		show.ClipsDescendants = true
		Ui.box(show, 0, G.show - 10, rw, 10, hex(L.snow.mid))
		Ui.box(show, 0, G.show - 10, rw, 1, hex(L.snow.top))
		local lead = leadPart(ch.give)
		local tx0 = 14
		if lead and (lead.k == "pet" or lead.k == "mount" or lead.k == "chair") and Sprite.has(lead.id) then
			local sw, sh = sizeOf(lead.id)
			local dot = if sw * K.dot <= G.rewardW and sh * K.dot <= G.show - 14 then K.dot else 1
			local pw = math.min(G.rewardW, math.ceil(sw * dot) + 12)
			local wf, ratio = world(show, 0, 0, pw, G.show, dot)
			stand(pageSprites, wf, lead.id, (pw / 2) / ratio, (G.show - 9) / ratio, 3)
			tx0 = pw + 8 -- (글은 그림의 실제 폭 뒤에서 — 큰 탈것이면 글 칸이 좁아 제목이 잘렸다, 크게 보고)
		elseif lead then -- 꾸밈(말풍선 · 염색 …)은 그 그림(2026-12-30 S916)
			local icon = Winter.partIcon(lead)
			if icon and Ui.hasPic(icon) then
				Ui.pic(show, icon, 16, 22)
				tx0 = 56
			end
		end
		Ui.text(show, Format.fill(W.chapterShort, { n = sel, name = ch.name }), tx0, 6, rw - tx0 - 6, { font = "body", color = hex(L.gold) })
		Ui.text(show, if gifted then W.chapterGot else W.chapterGift, tx0, 22, rw - tx0 - 6, { color = if gifted then C.green else hex(L.sub) })
		local ly = 36
		for _, r in ch.give do
			local what = Winter.partText(r)
			local two = Ui.measure(what) > rw - tx0 - 6 -- (긴 이름은 두 줄로 — 2026-12-30 S916)
			Ui.text(show, what, tx0, ly, rw - tx0 - 6, { color = if gifted then C.dim else C.text, lines = if two then 2 else 1, line = 11 })
			ly += if two then 23 else 13
		end
		-- 오른쪽 아래: 미션
		local listY = G.show + 6
		local list = Ui.scroll(f, rx, listY, rw, BH - listY, #ch.missions * G.row, S.scrollW)
		list.Name = "Journey"
		scroller = list
		local cw = rw - 6
		for i, m in ch.missions do
			local y = (i - 1) * G.row
			local st = WinterWindow.missionState(v, m.id)
			local row = Ui.box(list, 0, y, cw, G.row - 2, hex(L.chip))
			row.Name = "Mission_" .. m.id
			if st == "done" then
				Ui.box(row, 0, 0, 2, G.row - 2, C.accent)
			end
			local mark = Ui.box(row, 6, 7, 7, 7, if st == "done" then C.accent elseif st == "got" then C.off else C.line)
			if st == "wait" then
				Ui.box(mark, 1, 1, 5, 5, hex(L.chip))
			end
			-- 다 한 미션: 줄을 누르면 그것 하나만 받는다(오른쪽 끝에 「받기」)
			local takeW = if st == "done" then 34 else 0
			local rwid = rewards(row, m.give, cw - 4 - takeW, 1, true, st == "got")
			local room = cw - 18 - rwid - 8 - takeW
			Ui.text(row, m.name, 18, 5, room, { color = if st == "got" then C.off elseif st == "done" then C.accent else C.text })
			-- 설날 여정의 합 · 점수: 지금까지의 수와 아래의 가는 줄(2026-12-30 S916)
			local have = st == "wait" and jr.have and jr.have[m.id]
			if have and m.n then
				local bw = math.floor((cw - 2) * math.clamp(have / m.n, 0, 1))
				if bw > 0 then
					Ui.box(row, 0, G.row - 4, bw, 2, C.accent)
				end
				local cnt = Format.fill(W.missionCount, { n = have, max = m.n })
				if Ui.measure(m.name) + Ui.measure(cnt) + 10 <= room then
					Ui.text(row, cnt, 18 + room - Ui.measure(cnt) - 4, 5, Ui.measure(cnt) + 4, { color = C.dim })
				end
			end
			if st == "done" then
				Ui.text(row, W.take, cw - takeW - 2, 5, takeW, { align = "right", color = C.accent })
				local hit = Ui.hit(row)
				hit.Name = "Take"
				hit.Activated:Connect(function()
					act("journey", "m:" .. m.id)
				end)
			end
		end
	end

	-- ---------- 달빛 버닝 ----------
	--  위 = 지금의 상태(내 버닝 캐릭터 · 아니면 새 캐릭터를 만들 때 정한다) / 가운데 = Lv.10 ~ 150의 길(지금 레벨까지 불빛) · 보상 마디 열다섯(그림 · 레벨 — 누르면 아래에 그 보상의 글 · 받을 수 있는 마디면 그것 하나를 받는다: 2026-11-30) / 아래 = 눌러 본(없으면 다음) 보상의 글
	local function buildBurn(f: Frame, v, me)
		local B = D.burn
		local level = (me and me.level) or 1
		local mine = v.burnMine
		local ready = 0
		for _, r in B.rewards do
			if mine and level >= r.lv and not table.find(v.burnGot, r.lv) then
				ready += 1
			end
		end
		-- (위 칸 = 제목 · 지금의 상태(넓은 줄 — 「새 캐릭터를 만들 때 정한다」 · 남의 긴 이름이 든다) · 규칙 / 오른쪽 「받기」 — 2026-11-28 크게 보고: 제목 곁의 좁은 칸에서 상태 글이 넘쳤다)
		local top = card(f, 0, 0, w, 54)
		Ui.text(top, W.burnName, 8, 5, w - 24 - S.btnW - 90, { font = "body", color = hex(L.burn) })
		if asking == "burn" then
			askRow(f, Format.fill(W.burnAsk, { name = v.name or "", lv = level }), W.burnYes, W.burnNo, 58, function()
				act("burn")
			end)
		end
		local status = if not v.burn then W.burnNewOnly elseif mine then Format.fill(W.burnMine, { name = v.burnName or v.name or "", lv = level }) else Format.fill(W.burnOther, { name = v.burnName or "" })
		Ui.text(top, status, 8, 22, w - 16 - S.btnW - 8, { color = if mine then hex(L.burn) else C.text })
		Ui.text(top, Format.fill(W.burnHead, { to = B.to }), 8, 37, w - 16 - S.btnW - 8, { color = C.dim })
		Ui.text(top, Format.fill(W.burnUntil, { m = D.to[2], d = D.to[3] }), (if mine and ready > 0 then w - S.btnW - 12 else w - 6) - 90, 7, 90, { align = "right", color = hex(L.gold) }) -- (2026-12-29 S903 — 버닝이 끝나는 날)
		-- (2026-11-30: 모두 받는 「받기」 단추를 없앴다 — 길 위의 받을 수 있는 마디를 눌러 그것 하나만)
		if mine and ready > 0 then
			Ui.text(top, Format.fill(W.readyN, { n = ready }), w - S.btnW - 6, 5, S.btnW, { align = "right", color = C.accent })
		end
		-- 길
		local x0, x1, ly = 22, w - 22, 108
		local function px(lv: number): number
			return math.floor(x0 + (x1 - x0) * (math.clamp(lv, B.from, B.to) - B.from) / (B.to - B.from) + 0.5)
		end
		Ui.box(f, x0, ly, x1 - x0, 4, C.line)
		if mine then
			Ui.box(f, x0, ly, px(level) - x0, 4, hex(L.burn))
		end
		local nextR, selR = nil, nil
		for i, r in B.rewards do
			local got = table.find(v.burnGot, r.lv) ~= nil
			local can = mine and level >= r.lv and not got
			if not got and not nextR then
				nextR = r
			end
			local nx = px(r.lv)
			if WinterWindow.burnSel == r.lv then
				selR = r
			end
			-- 마디 하나의 누르는 칸(그림 + 마디 + 레벨): 받을 수 있으면 금빛 바탕 · 누르면 그것 하나를 받는다 / 아니면 아래 칸에 그 보상의 글
			local cellF = Ui.box(f, nx - 13, ly - 28, 26, 50, hex(if can then L.chipHot elseif WinterWindow.burnSel == r.lv then L.chip else L.night))
			cellF.Name = "BurnCell_" .. r.lv
			cellF.BackgroundTransparency = if can or WinterWindow.burnSel == r.lv then 0 else 1
			if can then
				Ui.box(cellF, 0, 0, 26, 1, hex(L.gold))
				Ui.box(cellF, 0, 49, 26, 1, hex(L.gold))
			end
			local hit = Ui.hit(cellF)
			hit.Activated:Connect(function()
				WinterWindow.burnSel = r.lv
				if can then
					act("burnTake", r.lv)
				else
					view.refresh()
				end
			end)
			local node = Ui.box(f, nx - 5, ly - 3, 10, 10, if got then C.green elseif can then hex(L.burn) else C.line)
			node.Name = "Burn_" .. r.lv
			Ui.box(node, 2, 2, 6, 6, if got then C.green elseif can then hex(L.gold) else hex(L.chip))
			-- 보상 그림(18점 — 마디가 가까운 140 · 150도 겹치지 않는다)은 길 위 한 줄 · 레벨은 길 아래 한 줄(크게 보고 — 위아래로 엇갈리면 어수선했다)
			local lead = leadPart(r.give)
			local icon = lead and partOf(lead)
			if icon and Ui.hasPic(icon) then
				local ic = Ui.smallIcon(f, icon, nx - 9, ly - 26)
				if got then
					ic.ImageTransparency = 0.55
				end
			end
			Ui.text(f, tostring(r.lv), nx - 15, ly + 10, 30, { align = "center", color = if got then C.green elseif can then hex(L.burn) else C.dim })
		end
		if mine and ready > 0 then
			Ui.text(f, W.pickHint, 0, ly + 28, w, { align = "center", color = C.accent })
		end
		local nr = selR or nextR or B.rewards[#B.rewards]
		local nb = card(f, 0, BH - 46, w, 46)
		Ui.text(nb, if selR then Format.fill(W.burnLv, { n = nr.lv }) else Format.fill(W.burnNext, { n = nr.lv }), 8, 5, 140, { color = hex(L.gold) })
		Ui.text(nb, Winter.giftText(nr.give), 8, 19, w - 16, { color = C.text, lines = 2, line = 12 })
	end

	-- ---------- 눈 치우기 · 사냥 버프(눈꽃 모으기의 칸은 2026-11-30에 뺐다 — 눈 치우기가 창의 폭을 다 쓴다) ----------
	local function buildSnow(f: Frame, v)
		local H = D.hunt
		local cw = w
		local ch = 104
		-- 치우기
		local stepIn = v.hunt.kills - math.min(H.steps - 1, math.floor(v.hunt.kills / H.perStep)) * H.perStep -- 지금 단계 안에서 잡은 수(다 채우면 그 단계의 끝)
		local b = card(f, 0, 0, cw, ch)
		Ui.text(b, W.huntHead, 8, 5, 200, { font = "body", color = hex(L.gold) })
		Ui.text(b, Format.fill(W.huntStep, { n = v.hunt.got, max = H.steps }), cw - 128, 8, 120, { align = "right", color = C.dim })
		local snowX = Winter.More.snowMul(Winter.clock()) -- 끝 주 = 눈꽃 2배(받을 때의 셈 sim/winter.luau와 같이 — 2026-12-03 점검: 그 전에는 이 줄과 아래 보스 줄이 늘 기본값이었다)
		local two = H.p2 ~= nil and (v.phase or 1) >= 2 -- 「설날 대축제」: 엽전도 · 버프 진행이 새로(2026-12-30 S916)
		local line = if two then Format.fill(W.huntLine2, { n = H.perStep, coin = H.coin * snowX, yeop = H.p2.coin2 * Winter.More.yeopMul(Winter.clock()) }) else Format.fill(W.huntLine, { n = H.perStep, coin = H.coin * snowX })
		Ui.text(b, line, 8, 26, cw - 16, { color = C.text, lines = 2, line = 12 })
		local bar = Ui.bar(b, 8, 56, cw - 16, 8, if v.hunt.ready > 0 then C.green else C.accent, C.panel2)
		bar:set(math.clamp(stepIn / H.perStep, 0, 1))
		Ui.text(b, Format.fill(W.huntCount, { n = stepIn, max = H.perStep }), 8, 68, cw - 16, { align = "right", color = C.dim })
		local hunt = Ui.button(b, W.hunt, cw - S.btnW - 8, ch - 24, S.btnW, function()
			act("hunt")
		end, { main = true, h = 20 })
		hunt.frame.Name = "Hunt"
		hunt:setEnabled(v.hunt.ready > 0)
		-- 사냥 버프(첫눈 축제 넷 · 설날 다섯 — 그 축제의 누적으로 열린다)
		local by = ch + 8
		local buffs, total = Winter.buffLine(v.hunt, v.phase or 1)
		local cellY, cellH = by + 14, 30
		if two then
			Ui.text(f, Format.fill(W.buffHead2, { name = H.p2.name, n = total }), 0, by, w - 130, { color = hex(L.gold) })
			local nextAt = nil
			for _, bf in buffs do
				if total < bf.at and not nextAt then
					nextAt = bf.at
				end
			end
			Ui.text(f, if nextAt then Format.fill(W.buffNext, { n = nextAt - total }) else W.buffAll, w - 130, by, 130, { align = "right", color = if nextAt then C.dim else C.green })
			local last = buffs[#buffs].at
			local road = Ui.bar(f, 0, by + 13, w, 4, C.accent, C.panel2)
			road:set(math.clamp(total / last, 0, 1))
			cellY, cellH = by + 20, 40
		else
			Ui.text(f, Format.fill(W.buffHead, { n = total }), 0, by, w, { color = hex(L.gold) })
		end
		local bw = math.floor((w - (#buffs - 1) * 6) / #buffs)
		for i, bf in buffs do
			local on = total >= bf.at
			local c = card(f, (i - 1) * (bw + 6), cellY, bw, cellH, on)
			c.Name = "Buff_" .. bf.at
			Ui.text(c, Format.fill(W.buffAt, { n = bf.at }), 6, 3, bw - 12, { color = if on then C.accent else C.off })
			Ui.text(c, Winter.buffText(bf), 6, 16, bw - 10, { color = if on then C.text else C.dim, lines = if two then 2 else 1, line = 11 })
		end
		if two then -- 첫눈 축제에서 연 버프도 그대로 함께 붙는다
			local old = {}
			for _, k in { "xp", "dust", "boss" } do
				local top = nil
				for _, bf in H.buffs do
					if bf[k] and v.hunt.all >= bf.at then
						top = bf
					end
				end
				if top then
					table.insert(old, Winter.buffText(top))
				end
			end
			if #old > 0 then
				Ui.text(f, Format.fill(W.buffOld, { what = table.concat(old, " · ") }), 0, cellY + cellH + 5, w, { color = C.dim })
			end
		end
		Ui.text(f, Format.fill(W.bossLine, { a = D.boss.normal * snowX, b = D.boss.hard * snowX }), 0, BH - 12, w, { color = C.dim })
	end

	-- ---------- 매주(2026-12-01 사용자 "가~바 전부 만들어" — 겨울 내내: sim/winterMore.luau · 설계 design/winter.js more) ----------
	--  밀어 보는 칸 다섯: ① 이번 주의 테마(덤 · 미션 셋 · 눈꽃 사냥터 · 「도장 받기」) ② 도장 보상 셋 ③ 모두 함께 눈사람(모든 서버의 합 · 단계 다섯) ④ 겨울 등급(점수 · 등급 다섯) ⑤ 눈꽃 달력
	--  (누르는 칸의 이름: MoreStamp · MoreStamps_<개수> · MoreSnow_<단계> · MoreRank_<id> · MoreCal — 시험 219)
	local function buildMore(f: Frame, v)
		local More = Winter.More
		local MD, MW = More.DATA, More.WORDS
		local mv = v.more
		if not mv then
			return
		end
		local function has(list, k): boolean
			return table.find(list or {}, k) ~= nil
		end
		local th = MD.themes[math.clamp(mv.n, 1, #MD.themes)]
		-- 차수(2026-12-01 밤 사용자 "겨울등급도 마찬가지,출석체크도 마찬가지 안내들도 다추가해야하고"): 모은 도장의 보상 · 등급 · 달력은 차수마다 따로 —
		--  지금 차수의 것을 보이고, 2차에서는 「1차 보기」로 1차에서 닿은 것을 받는다(서버가 이벤트 끝까지 받아 준다 — act의 값 { p = 차수, v = 값 })
		local cur = mv.phase or 1
		local ph = math.clamp(WinterWindow.phase or cur, 1, cur)
		local pv = (mv.phases and mv.phases[ph]) or mv
		local old = ph < cur
		local function arg(val: any): any
			return if old then { p = ph, v = val } else val
		end
		local HEAD = 42
		local H1, H2, H3, H4, H5, GAP = 146, 46, 72, 62, 50, 6
		local list = Ui.scroll(f, 0, 0, w, BH, HEAD + H1 + H2 + H3 + H4 + H5 + GAP * 5, S.scrollW)
		scroller = list
		local cw = w - S.scrollW - 3
		local small = { color = C.dim, font = "small" }
		-- 맨 위: 차수 · 그 기간 · 지난 차수 보기 · 안내
		do
			local hd = card(list, 0, 0, cw, HEAD)
			local def = D.pass.phases and D.pass.phases[ph]
			local span = if def then ("%d/%d ~ %d/%d"):format(def.from[2], def.from[3], def.to[2], def.to[3]) else ""
			Ui.text(hd, Format.fill(MW.phase, { name = (def and def.fest) or "", a = span }), 8, 5, cw - 100, { font = "body", color = hex(L.gold) })
			if cur > 1 then
				local sw = Ui.button(hd, if old then MW.phaseBack else MW.phaseOld, cw - 88, 4, 80, function()
					WinterWindow.phase = if old then nil else cur - 1
					view.refresh()
				end, { h = 18, font = "small" })
				sw.frame.Name = "MorePhase"
			end
			local nextDef = D.pass.phases and D.pass.phases[ph + 1]
			Ui.text(hd, if old then Format.fill(MW.phaseOldLine, { name = (def and def.fest) or "", m = D.to[2], d = D.to[3] }) elseif nextDef then Format.fill(MW.endNote, { next = nextDef.fest, m = D.to[2], d = D.to[3] }) else Format.fill(MW.endLast, { m = D.to[2], d = D.to[3] }), 8, 24, cw - 16, small)
		end
		-- ① 이번 주의 테마
		local a = card(list, 0, HEAD + GAP, cw, H1, mv.ready > 0)
		Ui.text(a, Format.fill(MW.head, { n = mv.n, name = th.name }), 8, 5, 190, { font = "body", color = hex(L.gold) })
		Ui.text(a, Format.fill(MW.stamps, { n = (mv.phases and mv.phases[cur] and mv.phases[cur].stamps) or mv.stamps, max = More.weeksOf(cur) }), cw - 128, 8, 120, { align = "right", color = C.dim })
		Ui.text(a, Format.fill(MW.bonus, { what = if th.bonus.yeop then Format.fill(MW.bonusYeop, { n = th.bonus.yeop }) elseif th.bonus.snow then Format.fill(MW.bonusSnow, { n = th.bonus.snow }) else Winter.buffText(th.bonus) }), 8, 24, cw - 16, { color = C.accent })
		local allDone = true
		for i, m in th.missions do
			local have = math.min(m.n, mv.c[m.what] or 0)
			local done = have >= m.n
			allDone = allDone and done
			local y = 26 + i * 14
			Ui.text(a, Format.fill(MW.mission[m.what], { n = m.n }), 8, y, cw - 100, { color = if done then C.green else C.text })
			Ui.text(a, ("%d / %d"):format(have, m.n), cw - 92, y, 84, { align = "right", color = if done then C.green else C.dim })
		end
		local zone = MD.zone
		local names = {}
		for _, r in zone.weeks[math.clamp(mv.n, 1, #zone.weeks)] or {} do
			table.insert(names, zone.names[r] or r)
		end
		local yeop = zone.coin2From ~= nil and mv.n >= zone.coin2From -- 「설날 대축제」의 사냥터는 엽전을 준다(2026-12-23 S846)
		Ui.text(a, Format.fill(if yeop then MW.zone2 else MW.zone, { where = if #names > 0 then table.concat(names, " · ") else MW.zoneAll, per = zone.per, coin = zone.coin * ((if yeop then th.bonus.yeop else th.bonus.snow) or 1), n = mv.zg, cap = zone.cap }), 8, 84, cw - 16, { color = C.dim, lines = 2, line = 12 })
		Ui.text(a, MW.stampNote, 8, 110, cw - 124, { color = C.dim, font = "small", lines = 2, line = 12 }) -- 안내: 도장은 그 주 안에
		local stamp = Ui.button(a, if mv.stamped then MW.stampDone else MW.stampTake, cw - 108, H1 - 24, 100, function()
			act("stamp")
		end, { main = true, h = 20 })
		stamp.frame.Name = "MoreStamp"
		stamp:setEnabled(allDone and not mv.stamped)
		-- ② 도장 보상(그 차수에 모은 도장의 수)
		local y = HEAD + GAP + H1 + GAP
		local b = card(list, 0, y, cw, H2)
		local stampList = More.stampsOf(ph)
		local bw = math.floor((cw - 16 - 2 * 6) / #stampList)
		for i, g in stampList do
			local x = 8 + (i - 1) * (bw + 6)
			local got = has(pv.sg, g.at)
			Ui.text(b, Format.fill(MW.stampsAt, { n = g.at }), x, 5, bw, { color = if pv.stamps >= g.at then C.text else C.dim })
			rewards(b, g.give, x + 44, 0, false, got)
			local bt = Ui.button(b, if got then MW.got else MW.take, x, H2 - 22, bw, function()
				act("stamps", arg(g.at))
			end, { h = 18, font = "small", main = not got and pv.stamps >= g.at })
			bt.frame.Name = "MoreStamps_" .. g.at
			bt:setEnabled(not got and pv.stamps >= g.at)
		end
		-- ③ 모두 함께 눈사람 · (둘째 축제) 달집 — 그 축제의 합과 받은 단계(pv.total · pv.sm)
		y += H2 + GAP
		local c = card(list, 0, y, cw, H3)
		local dal = ph >= 2 and MD.daljip ~= nil
		local goals = More.together(ph).goals
		local total = pv.total or mv.total
		local stage = More.snowStage(total, ph)
		local nextGoal = goals[math.min(#goals, stage + 1)]
		Ui.text(c, Format.fill(if dal then MW.daljip else MW.snowman, { n = total, max = nextGoal }), 8, 5, cw - 16, { font = "body", color = hex(L.gold) })
		Ui.text(c, if dal then MW.daljipLine else MW.snowmanLine, 8, 22, cw - 16, small)
		local bar = Ui.bar(c, 8, 36, cw - 16, 6, C.accent, C.panel2)
		bar:set(math.clamp(total / nextGoal, 0, 1))
		local sw = math.floor((cw - 16 - 4 * 4) / #goals)
		for i = 1, #goals do
			local got = has(pv.sm or mv.sm, i)
			local can = not got and total >= goals[i]
			local bt = Ui.button(c, if got then MW.got else Format.fill(MW.snowmanStage, { n = i }), 8 + (i - 1) * (sw + 4), H3 - 24, sw, function()
				act("snowman", arg(i))
			end, { h = 18, font = "small", main = can })
			bt.frame.Name = "MoreSnow_" .. i
			bt:setEnabled(can)
		end
		-- ④ 겨울 등급
		y += H3 + GAP
		local d = card(list, 0, y, cw, H4)
		local rank = More.rankOf(pv.pts, ph)
		local phDef = D.pass.phases and D.pass.phases[ph] or {}
		Ui.text(d, if rank then Format.fill(MW.rank, { part = phDef.rank or "", name = rank.name, n = pv.pts }) else Format.fill(MW.rankNone, { part = phDef.rank or "", n = pv.pts }), 8, 5, cw - 16, { font = "body", color = hex(L.gold) })
		Ui.text(d, Format.fill(MW.rankLine, { a = MD.rank.stamp, b = MD.rank.journey }), 8, 22, cw - 16, small)
		local tiers = More.tiersOf(ph)
		local tw = math.floor((cw - 16 - 4 * 4) / #tiers)
		for i, r in tiers do
			local got = has(pv.rk, r.id)
			local can = not got and pv.pts >= r.at
			local bt = Ui.button(d, if got then MW.got else r.name, 8 + (i - 1) * (tw + 4), H4 - 24, tw, function()
				act("rank", r.id)
			end, { h = 18, font = "small", main = can })
			bt.frame.Name = "MoreRank_" .. r.id
			bt:setEnabled(can)
		end
		-- ⑤ 눈꽃 달력
		y += H4 + GAP
		local e = card(list, 0, y, cw, H5)
		Ui.text(e, Format.fill(MW.cal, { part = phDef.cal or "", n = pv.cal, max = More.calN(ph) }), 8, 5, cw - 130, { font = "body", color = hex(L.gold) })
		Ui.text(e, MW.calLine, 8, 22, cw - 130, small)
		local cb = Ui.bar(e, 8, 38, cw - 130, 6, C.accent, C.panel2)
		cb:set(math.clamp(pv.cal / More.calN(ph), 0, 1))
		local left = pv.cal - pv.cg
		local cal = Ui.button(e, Format.fill(MW.calTake, { n = left }), cw - 112, H5 - 26, 104, function()
			act("cal", arg(nil))
		end, { main = left > 0, h = 20 })
		cal.frame.Name = "MoreCal"
		cal:setEnabled(left > 0)
	end

	-- ---------- 눈꽃 상점 ----------
	--  칸 넷씩: 그림(펫 · 탈것은 움직이는 그림) · 이름 · 값(눈꽃) · 한도 · 「구매」
	--  2026-12-23 S846: 둘째 축제부터 칸 둘 — 「설날 장터」(엽전 · 설날의 펫 · 탈것 · 꾸밈) · 「눈꽃 상점」(눈꽃 — 그 전의 것 + 둘째 축제의 꾸밈 셋). 위의 두 단추로 바꾼다
	local function buildShop(f: Frame, v, me, have: number, have2: number)
		local phase = v.phase or 1
		local two = D.coin2 ~= nil and phase >= D.coin2.phase
		local sec = if two then WinterWindow.shopSec or "seol" else "snow"
		local items = {}
		for _, item in D.shop do
			if (item.phase == nil or phase >= item.phase) and (item.cur == "coin2") == (sec == "seol") then
				table.insert(items, item)
			end
		end
		local topH = 0
		if two then
			topH = 26
			local bw = 104
			for i, e in { { "seol", W.shopSeol }, { "snow", W.shopSnow } } do
				local b = Ui.button(f, e[2], (i - 1) * (bw + 6), 0, bw, function()
					if (WinterWindow.shopSec or "seol") ~= e[1] then
						WinterWindow.shopSec = e[1]
						view.refresh()
					end
				end, { h = 20, font = "small", main = sec == e[1] })
				b.frame.Name = "Shop_" .. e[1]
			end
		end
		local cash = ctx.cash and ctx.cash()
		local cols, gap = 4, 6
		local cw = math.floor((w - S.scrollW - 4 - gap * (cols - 1)) / cols)
		local chh = 128 -- (그림 · 이름 두 줄 · 값 · 한도 · 「구매」 — 106이면 한도 글이 단추에 겹쳤고, 영문 이름은 한 줄에 들지 않았다, 크게 보고)
		local rows = math.ceil(#items / cols)
		local list = Ui.scroll(f, 0, topH, w, BH - topH, rows * (chh + gap), S.scrollW)
		list.Name = "Shop"
		scroller = list
		local level = (me and me.level) or 1
		for i, item in items do
			local cx, cy = ((i - 1) % cols) * (cw + gap), math.floor((i - 1) / cols) * (chh + gap)
			local owned, n, lim = WinterWindow.owned(item, me, cash, v)
			local c = card(list, cx, cy, cw, chh)
			c.Name = "Item_" .. item.id
			local pic = Ui.box(c, 4, 3, cw - 8, 49, hex(L.night)) -- (2026-12-31 S924: 46 → 49 — 키 큰 펫도 위가 잘리지 않고 크게)
			pic.ClipsDescendants = true
			local rideId = (item.kind == "pet" or item.kind == "mount") and item.ride
			if rideId and Sprite.has(rideId) then
				Ui.box(pic, 0, 44, cw - 8, 5, hex(L.snow.mid))
				local sw, sh = sizeOf(rideId)
				local dot = math.max(0.5, math.min(K.dot, (cw - 14) / math.max(1, sw), 44 / math.max(1, sh))) -- (44 = 칸의 위 끝에서 발까지 — 38로 재고 반올림하던 것: 2026-12-31 S924)
				local wf, ratio = world(pic, 0, 0, cw - 8, 49, dot, true)
				stand(pageSprites, wf, rideId, ((cw - 8) / 2) / ratio, 45 / ratio, 3)
			elseif item.kind == "bubble" then
				-- 말풍선 꾸밈(2026-11-28): 그 모습 그대로의 말풍선 하나(머리 위의 것 · 뽑기 연출과 같은 그림 — client chatBubbles.luau Bubbles.sample)
				require(script.Parent.Parent.chatBubbles).sample(pic, item.bubble, W.bubbleSample, math.floor((cw - 8) / 2), 46) -- (꼬리 끝 46 — 38이면 왼쪽 위 무늬가 칸 위로 잘렸다)
			elseif item.kind == "ntag" then
				-- 이름표 테두리(2026-11-28): 내 이름을 그 테두리로(뽑기 연출과 같은 셈 — Ui.tag + Ui.tagSkin)
				local label = Ui.tag(pic, (me and me.name) or W.ntagSample, Color3.new(1, 1, 1), cw - 34, true)
				Ui.tagSkin(label, item.ntag)
				label.Frame.Position = UDim2.fromOffset(math.floor((cw - 8 - (label.Width or 0)) / 2), 19)
			elseif item.kind == "dskin" and skinPart(item.dskin) then
				-- 데미지 스킨: 싸울 때 뜨는 숫자 그대로 두 줄 — 위 = 보통 · 아래 = 크리티컬(2026-12-31 S924 — 전에는 작은 아이콘이라 알아보기 어려웠다)
				local wf, ratio = world(pic, 0, 0, cw - 8, 49, 1.8, true)
				for k, t in { "1234", "5678" } do
					local d = Kit.dmg(wf, t, Color3.new(1, 1, 1), skinPart(item.dskin), k == 2)
					d.frame.Position = UDim2.fromOffset(math.floor(((cw - 8) / ratio - d.width) / 2), math.floor(24 / ratio) + (if k == 1 then -(d.frame.Size.Y.Offset + 1) else 1))
				end
			elseif item.kind == "title" and Titles.def(item.title) then
				-- 칭호: 이름표 밑에 뜨는 모습 그대로(2026-12-31 S924 — 전에는 칭호마다 똑같은 엽전 · 눈꽃 그림이었다)
				local q = Titles.def(item.title)
				local long = Ui.measure(q.name, "body") > cw - 12 -- (다른 나라 말의 긴 이름은 두 줄로)
				Ui.text(pic, q.name, 2, if long then 11 else 19, cw - 12, { font = "body", align = "center", color = hex(q.color), outline = true, lines = if long then 2 else 1, line = 14 })
			else
				local icon = Winter.icon(item, level)
				if icon and Ui.hasPic(icon) then
					Ui.pic(pic, icon, math.floor((cw - 8) / 2) - 12, 12)
				end
			end
			Ui.text(c, Winter.what(item, level), 4, 54, cw - 8, { align = "center", color = if owned then C.dim else C.text, lines = 2, line = 11 })
			local under = if owned then (if item.per == "day" then W.dayOut elseif item.per == "week" then W.weekOut elseif lim then W.soldOut else W.own)
				elseif lim then Format.fill(if item.per == "day" then W.dayCount elseif item.per == "week" then W.weekCount else W.count, { n = n, max = lim })
				else ""
			local price = Format.comma(item.cost) -- (줄이지 않고 — 2026-12-31 S926: 「1.8만」은 다른 물건의 「2500」과 견주기 어렵다)
			local pw = 18 + Ui.measure(price) + 2
			Ui.smallIcon(c, Winter.coinOf(item), math.floor((cw - pw) / 2), 76)
			Ui.text(c, price, math.floor((cw - pw) / 2) + 19, 81, pw, { color = hex(L.gold) })
			if owned then
				Ui.text(c, under, 4, chh - 17, cw - 8, { align = "center", color = C.green })
			else
				if under ~= "" then
					Ui.text(c, under, 4, 96, cw - 8, { align = "center", color = C.dim })
				end
				local buy = Ui.button(c, W.buy, 6, chh - 20, cw - 12, function()
					act("buy", item.id)
				end, { h = 16 })
				buy.frame.Name = "Buy_" .. item.id
				buy:setEnabled((if item.cur == "coin2" then have2 else have) >= item.cost)
			end
		end
	end

	-- ---------- 겨울 패스 ----------
	--  위 = 단계 · 점수 막대 · 이번 주 점수 · 프리미엄 · 「받기」 / 가운데 = 옆으로 미는 서른 단계(무료 · 프리미엄 두 줄 — 받은 것은 흐리게 · 닿은 단계는 민트 테두리) / 아래 = 이번 주 미션
	local function buildPass(f: Frame, v)
		local P = D.pass
		-- 장(2026-12-01 밤 사용자 "1차 패스, 2차패스 나눠서 진행하고 판매해야지 물품도나누고"): 지금 장을 보이고, 2차에서는 「1차 보기」로 1차의 닿은 칸을 받는다(프리미엄은 그 장의 기간에만 판다)
		local curN = v.passNow or 1
		local pn = math.clamp(WinterWindow.phase or curN, 1, curN)
		local p = (v.passes and v.passes[pn]) or v.pass
		local PH = (P.phases and P.phases[pn]) or P -- 그 장의 보상 · 큰 칸 · 프리미엄
		local oldPass = pn < curN
		local step = p.step
		local inStep = if step >= P.steps then P.per else p.pts - step * P.per
		local HD = 16
		-- 「선물하기」(2026-12-04 S615 — 사용자 "지금 패스 선물하기 안된다는데?" → "겨울패스 프리미엄 말하는거야"): 지금 장을 볼 때 윗줄 오른쪽(장이 둘이면 「지난 축제」의 왼쪽) →
		--  위 칸이 「{장} 프리미엄 선물 — 값 (가진 루나)」 · 닉네임 칸 · 「보내기」 · 「취소」로 바뀐다 → 서버 "premiumGift"(server cash.luau CashServer.winterPremiumGift)
		local giftW = 56
		local giftX = if curN > 1 then w - 84 - 4 - giftW else w - giftW
		do
			local span = if PH.from then ("%d/%d ~ %d/%d"):format(PH.from[2], PH.from[3], PH.to[2], PH.to[3]) else ""
			Ui.text(f, Format.fill(W.passPhase, { name = PH.name or P.name, a = span }), 2, 0, if oldPass then w - 96 else giftX - 8, { color = hex(L.gold) })
			if curN > 1 then
				local sw = Ui.button(f, if oldPass then W.passBack else W.passOld, w - 84, -2, 84, function()
					WinterWindow.phase = if oldPass then nil else curN - 1
					if asking == "gift" then
						asking = nil
					end
					view.refresh()
				end, { h = 16, font = "small" })
				sw.frame.Name = "PassPhase"
			end
			if not oldPass then
				local gb = Ui.button(f, W.premiumGift, giftX, -2, giftW, function()
					asking = if asking == "gift" then nil else "gift"
					view.refresh()
				end, { h = 16, font = "small", main = asking == "gift" })
				gb.frame.Name = "PremiumGift"
			end
		end
		local top = card(f, 0, HD, w, 40)
		local function sendGift()
			if busy then
				return
			end
			if giftTo == "" then
				note, noteTone = W.premiumGiftNeed, C.red
				view.refresh()
				return
			end
			busy = true
			task.spawn(function()
				local res = ctx.winterDo("premiumGift", giftTo)
				busy = false
				if res and res.msg then
					note, noteTone = res.msg, if res.ok then C.green else C.red
				end
				if res and res.ok then
					asking, giftTo = nil, ""
				end
				view.refresh()
			end)
		end
		if asking == "gift" and not oldPass then
			local cash = ctx.cash and ctx.cash()
			Ui.text(top, Format.fill(W.premiumGiftHead, { name = PH.name or "", n = PH.premium.luna, have = Format.short((cash and cash.luna) or 0) }), 8, 4, w - 16, { color = C.gold })
			local field = Ui.field(top, 8, 17, w - 8 - 126, 20, W.premiumGiftPh)
			field.Name = "GiftTo"
			field.Text = giftTo
			pcall(function()
				field:GetPropertyChangedSignal("Text"):Connect(function()
					giftTo = field.Text
				end)
			end)
			local go = Ui.button(top, W.premiumGiftGo, w - 116, 17, 54, sendGift, { h = 20, main = true })
			go.frame.Name = "GiftGo"
			local no = Ui.button(top, W.premiumNo, w - 58, 17, 52, function()
				asking = nil
				view.refresh()
			end, { h = 20 })
			no.frame.Name = "GiftNo"
		else
			Ui.text(top, if step >= P.steps then W.passMax else Format.fill(W.passStep, { n = step }), 8, 5, if step >= P.steps then 186 else 110, { font = "body", color = hex(L.gold) }) -- (다 오르면 막대가 없으니 넓게)
			if step < P.steps then
				local bar = Ui.bar(top, 8, 24, 120, 6, C.accent, C.panel2)
				bar:set(math.clamp(inStep / P.per, 0, 1))
				Ui.text(top, Format.fill(W.passPts, { n = inStep, max = P.per }), 134, 21, 70, { color = C.dim })
			end
			Ui.text(top, Format.fill(W.passWeek, { n = p.wp, max = P.weekCap }), 200, 7, 110, { color = C.dim })
		end
		-- 그 줄의 그 단계를 받았나(앞에서부터 이어 받은 수 + 띄엄띄엄 받은 단계 — 서버 sim/winter.luau Winter.passGot과 같은 셈)
		local function gotOf(line: string, k: number): boolean
			return k <= p[line] or table.find(p[line .. "X"] or {}, k) ~= nil
		end
		-- (2026-11-30: 모두 받는 「받기」 단추를 없앴다 — 닿은 단계의 칸을 눌러 그것 하나만)
		if asking == "gift" and not oldPass then
			-- (선물의 닉네임 칸이 위 칸을 쓴다 — 보유 · 구매 단추는 그리지 않는다)
		elseif asking == "premium" then
			local cash = ctx.cash and ctx.cash()
			askRow(f, Format.fill(W.premiumAsk, { name = PH.name or "", n = PH.premium.luna, have = Format.short((cash and cash.luna) or 0) }), W.premiumYes, W.premiumNo, 44 + HD, function()
				act("premium")
			end)
		elseif p.prem then
			Ui.text(top, W.premiumOwn, 200, 22, 110, { color = C.green })
		elseif oldPass then
			Ui.text(top, W.passOver, 200, 22, 110, { color = C.dim }) -- 끝난 장: 프리미엄은 더 팔지 않는다(닿은 칸만 받는다)
		else
			local buy = Ui.button(top, Format.fill(W.premiumBuy, { n = PH.premium.luna }), w - S.btnW - 6, 9, S.btnW, function()
				asking = "premium"
				view.refresh()
			end, { h = 22 })
			buy.frame.Name = "Premium"
		end
		-- 스무 단계
		local ty, rowH, colW, labW = 50 + HD, 30, 34, 52
		Ui.text(f, W.free, 0, ty + 14 + 9, labW - 4, { color = hex(L.gold) })
		Ui.text(f, W.paid, 0, ty + 14 + rowH + 13, labW - 4, { color = if p.prem then hex(L.gold) else C.dim })
		local track = Instance.new("ScrollingFrame")
		track.Name = "Pass"
		track.Position = UDim2.fromOffset(labW, ty)
		track.Size = UDim2.fromOffset(w - labW, 14 + rowH * 2 + 14)
		track.CanvasSize = UDim2.fromOffset(P.steps * colW, 0)
		track.ScrollingDirection = Enum.ScrollingDirection.X
		track.ScrollBarThickness = S.scrollW
		track.ScrollBarImageColor3 = C.accent
		track.HorizontalScrollBarInset = Enum.ScrollBarInset.None
		track.ElasticBehavior = Enum.ElasticBehavior.Never
		track.BackgroundTransparency = 1
		track.BorderSizePixel = 0
		track.Parent = f
		scroller = track
		for k = 1, P.steps do
			local x = (k - 1) * colW
			local reached = k <= step
			Ui.text(track, tostring(k), x, 0, colW - 4, { align = "center", color = if reached then C.accent else C.dim })
			for li, line in { "free", "paid" } do
				local y = 14 + (li - 1) * rowH
				local gotIt = gotOf(line, k)
				local lock = line == "paid" and not p.prem
				local big = table.find(PH.big, k) ~= nil
				local cell = Ui.box(track, x, y, colW - 4, rowH - 4, if reached and not gotIt and not lock then C.accent elseif big then hex(L.gold) else C.line)
				cell.Name = "PassCell_" .. line .. "_" .. k
				if reached and not gotIt and not lock then -- 받을 수 있는 칸(민트 테두리): 누르면 그것 하나만 받는다
					local hit = Ui.hit(cell)
					hit.Activated:Connect(function()
						act("pass", (if oldPass then pn .. ":" else "") .. line .. ":" .. k)
					end)
				else -- (2026-12-30 S916: 아직 받을 수 없는 칸 · 받은 칸을 누르면 창 아래 줄에 그 보상이 무엇인지 적는다 — 전에는 그림만 보여 무엇인지 알 수 없었다)
					local hit = Ui.hit(cell)
					hit.Name = "Look"
					hit.Activated:Connect(function()
						note, noteTone = Format.fill(W.passCell, { n = k, line = if line == "free" then W.free else W.paid, what = Winter.giftText(PH[line][k]) }), hex(L.gold)
						noteText:set(note)
						noteText:color(noteTone)
					end)
				end
				local inner = Ui.box(cell, 1, 1, colW - 6, rowH - 6, hex(if big then L.chipHot else L.chip))
				local lead = leadPart(PH[line][k])
				local icon = lead and partOf(lead)
				if icon and Ui.hasPic(icon) then
					local ic = Ui.pic(inner, icon, math.floor((colW - 6 - 24) / 2), -1)
					if gotIt or lock then
						ic.ImageTransparency = if gotIt then 0.7 else 0.45
					end
				end
			end
		end
		-- 처음 펼치는 자리: 지금 단계의 두 칸 앞 · 그보다 앞에 아직 받지 않은 칸이 있으면 그 칸부터(2026-12-31 S926 — 전에는 앞의 받을 칸이 왼쪽에 숨어 있었다)
		local first = step
		for k = 1, step do
			if not gotOf("free", k) or (p.prem and not gotOf("paid", k)) then
				first = k
				break
			end
		end
		local mark = math.max(0, math.min(P.steps * colW - (w - labW), math.min(step - 3, first - 1) * colW))
		-- (CanvasPosition은 화면 점이다 — 창의 UIScale이 2면 34를 줘도 반 칸만 밀린다: 11-28 Studio에서 재 보니 34 → 17칸. 틀의 화면 너비 ÷ 창 너비를 곱한다)
		local okS, absW = pcall(function()
			return track.AbsoluteSize.X
		end)
		local s = if okS and typeof(absW) == "number" and absW > 0 then absW / (w - labW) else 1
		track.CanvasPosition = Vector2.new(math.floor(mark * s + 0.5), 0)
		-- 이번 주 미션(두 줄로)
		local missions = {} -- 그 축제의 미션(「민속놀이 5판」은 둘째 축제만 — 2026-12-23 S846)
		for _, m in P.missions do
			if m.phase == nil or m.phase == pn then
				table.insert(missions, m)
			end
		end
		local tight = #missions > 6 -- (네 줄이면 사이를 좁힌다 — 아래의 결과 줄에 닿지 않게)
		local my = ty + 14 + rowH * 2 + (if tight then 14 else 20)
		Ui.text(f, W.missions, 0, my, w, { color = hex(L.gold) })
		local half = math.floor(w / 2)
		local colW = half - 14 -- (두 줄 사이 14점 — 붙여 두니 오른쪽 줄의 이름이 왼쪽 점수 뒤에 이어 보였다, 크게 보고)
		for i, m in missions do
			local x, y = ((i - 1) % 2) * (half + 7), my + (if tight then 13 else 14) + math.floor((i - 1) / 2) * (if tight then 12 else 13)
			local hv = math.min(m.n, p.c[m.what] or 0)
			local done = hv >= m.n
			Ui.text(f, Format.fill(m.name, { n = m.n }), x, y, colW - 62, { color = if done then C.green else C.text }) -- (이름 144점 — 영문 「Monsters of my level ×2000」이 든다)
			Ui.text(f, if done then W.missionDone else Format.fill(W.count, { n = hv, max = m.n }), x + colW - 60, y, 36, { align = "right", color = if done then C.green else C.dim })
			Ui.text(f, "+" .. m.pts, x + colW - 20, y, 24, { align = "right", color = C.dim }) -- (4점 오른쪽으로 — 「0/500」과 「+100」이 붙어 보였다: 2026-12-27 S868)
		end
	end

	-- ---------- 장마다 움직이는 것: 내리는 눈 · 펫 · 탈것 ----------
	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		local t = os.clock() - t0
		scene.step(t) -- 띠의 눈 · 펫
		if folkPage then
			folkPage.step(t) -- 「놀이」 탭의 그림
		end
		for _, it in pageSprites do
			if it.sp.label.Parent then
				it.sp:set("idle", Sprite.frameAt(it.sp.char, "idle", t + it.phase, false), it.x, it.y, 1, it.scale)
			end
		end
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	function view.refresh()
		local v = ctx.winter()
		local me = ctx.me and ctx.me()
		local bag = ctx.bag and ctx.bag()
		local have = if bag then Bag.countIn(bag, D.coin.id) else 0
		local have2 = if bag and D.coin2 then Bag.countIn(bag, D.coin2.id) else 0
		if v and v.passNow and v.passNow ~= headPart then
			drawHead(v.passNow) -- 축제가 바뀌었다(관리자의 미리 보기 날짜 · 창을 연 채 날이 넘어감)
		end
		if tabsFor ~= headPart then
			drawTabs()
		end
		local tab = tabNow()
		for id, t in tabs do
			t:setOn(id == tab)
		end
		purse:set(Format.comma(have)) -- (줄이지 않고 — 2026-12-31 S926: 17,950개가 「1.8만」으로 보이면 18,000개짜리를 살 수 있는지 알 수 없다)
		purseBack.Size = UDim2.fromOffset(28 + (purse:size()), 18) -- (가진 눈꽃의 판 = 그림 + 글의 폭)
		if purse2 then
			purse2:set(Format.comma(have2))
			purse2Back.Position = UDim2.fromOffset(12 + 28 + (purse:size()) + 6, K.purseY - 2)
			purse2Back.Size = UDim2.fromOffset(28 + (purse2:size()), 18)
		end
		if v and v.left then
			-- D-n = 그 축제가 끝나는 날까지(2026-12-01 밤 2 — 그 전: 이벤트 전체의 끝)
			local left = v.left
			local PD = D.pass.phases and D.pass.phases[headPart]
			if PD then
				local _, b = Winter.phaseSpan(headPart)
				left = math.max(0, v.left - (Winter.END - b)) -- (v.left = 이벤트의 끝까지 — 그 축제의 끝까지로)
			end
			-- (D-n = 끝나는 날까지 남은 날 — 이벤트 창(EventTab.state의 left = 끝나는 날 − 오늘 · 마지막 날 = 0)과 같게 내린다: 끝 = 그 나라 시각의 자정(Winter.at).
			--  끝난 뒤 상점만 여는 날에는 적지 않는다. 2026-12-11 S722 — 전에는 올려서 이벤트 창보다 하루 많았고(12-29에 「D-2」 · 「1일 남음」), 끝난 뒤에는 「D-0」에 머물렀다)
			subText:set(if v.left > 0 then endText .. " · " .. Format.fill(W.dLeft, { n = math.floor(left / 86400) }) else endText)
		end
		noteText:set(note or "")
		noteText:color(noteTone or C.dim)
		local cash = ctx.cash and ctx.cash()
		local folk = if tab == "folk" and ctx.folk then ctx.folk() else nil
		local level = me and me.level
		local titles = me and me.titles and #me.titles
		if holder and drawn.v == v and drawn.tab == tab and drawn.folk == folk and drawn.folkSel == FolkTab.sel and drawn.sec == WinterWindow.shopSec and drawn.have2 == have2 and drawn.ask == asking and drawn.have == have and drawn.level == level and drawn.cash == cash and drawn.titles == titles and drawn.phase == WinterWindow.phase and drawn.chapter == WinterWindow.chapter and drawn.oldJ == WinterWindow.oldJourney and drawn.sel == WinterWindow.burnSel then
			return -- 바뀐 것이 없다
		end
		local keep = if scroller and drawn.tab == tab and drawn.sec == WinterWindow.shopSec then scroller.CanvasPosition else nil
		drawn = { v = v, tab = tab, folk = folk, folkSel = FolkTab.sel, sec = WinterWindow.shopSec, have2 = have2, ask = asking, have = have, level = level, cash = cash, titles = titles, chapter = WinterWindow.chapter, oldJ = WinterWindow.oldJourney, sel = WinterWindow.burnSel, phase = WinterWindow.phase }
		scroller = nil
		folkPage = nil
		for _, it in pageSprites do
			it.sp:destroy()
		end
		table.clear(pageSprites)
		if holder then
			holder:Destroy()
			holder = nil
		end
		local f = Ui.group(body, 0, TOP, w, BH, "Page_" .. tab)
		holder = f
		if not v then
			return
		elseif not v.on then
			-- 끝난 뒤 며칠은 눈꽃 상점만 연다(2026-12-01 마무리 — sim/winterMore.luau More.shopOpen): 상점 탭은 그대로 · 그 밖의 탭에는 그 날짜를 알린다
			if v.more and v.more.shop and tab == "shop" then
				buildShop(f, v, me, have, have2)
				return
			end
			local sd = if v.more and v.more.shop then os.date("!*t", v.more.shopEnd - 1 + D.tz * 3600) else nil
			Ui.text(f, if sd then Format.fill(Winter.More.WORDS.shopOnly, { m = sd.month, d = sd.day }) else W.off, 0, 40, w, { align = "center", color = C.dim })
			return
		end
		if tab == "folk" then
			folkPage = FolkTab.build(f, ctx, w, BH, function(text: string, tone: Color3?)
				note, noteTone = text, tone
			end, function()
				view.refresh()
			end)
			folkPage.step(os.clock() - t0)
		elseif tab == "journey" then
			buildJourney(f, v)
		elseif tab == "more" then
			buildMore(f, v)
		elseif tab == "burn" then
			buildBurn(f, v, me)
		elseif tab == "snow" then
			buildSnow(f, v)
		elseif tab == "shop" then
			buildShop(f, v, me, have, have2)
		else
			buildPass(f, v)
		end
		if keep and scroller and tab ~= "pass" then
			scroller.CanvasPosition = keep
		end
	end
	if ctx.winterFetch then
		ctx.winterFetch() -- 열 때 서버의 지금 판을 받아 온다(받으면 다시 그린다)
	end
	if ctx.folkFetch and headPart >= 2 then
		ctx.folkFetch(FolkTab.sel) -- 민속놀이의 판(오늘 · 내 최고 · 전체 순위 — 2026-12-23 S846)
	end
	if ctx.cashFetch then
		ctx.cashFetch() -- 가진 탈것 · 펫 · 스킨 · 루나(계정의 것)
	end
	view.refresh()
	return view
end

return WinterWindow
