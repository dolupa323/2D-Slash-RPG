-- 월드맵 창(M) — 그림으로 된 지역 지도 위에 장소의 표시를 얹는다(메이플스토리의 월드맵처럼).
--  사용자 2026-10-11: "월드맵 똑바로 그리세요 다른 게임 월드맵 참고라도 하던가 퀄리티가 이게 뭡니까 없는게 나은수준인데" — 전의 것은 네모를 선으로 이은 도표였다(없앴다).
--  사용자 같은 날(이 창을 보고): "바위틈 같은 사냥터 표시안되고, 은달항구의 경우 지금 수비대 야영지에서 포탈로 갈수있는데 맵에서는 그냥 좌측 은달항구라고 나와버리면 어떻게 하라는건지?"
--   → 곁맵(굽잇길의 문 「바위 틈으로」 = 옛 은신처 · 멧돼지 굴)도 싣고, 모든 장소에 이름표를 달고, 은달 항구는 수비대 야영지에서 점줄로 이어진 표시로 그린다.
--  왼쪽: 지역의 그림(384x256 · Codex로 그려 옮긴 것 — 공방 assetpack/lune/worldmap) 위에
--   ① 장소마다 동그란 표시(갈래의 색: 마을 민트 · 쉼터 노랑 · 사냥터 흰색 · 던전 분홍 · 곁맵 회색 · 보스 빨강)와 이름표(서로 겹치지 않게 아래 · 위 · 옆에 놓는다 — WM.placeLabels)
--   ② 내가 있는 곳: 민트 고리와 그 위의 화살표, 민트 이름표 ③ 퀘스트를 받을 곳 「!」 · 돌려줄 곳 「?」 ④ 내 레벨에 맞는 사냥터: 풀빛 고리와 풀빛 이름표
--   ⑤ 지금 가야 할 곳까지의 길: 표시 사이를 잇는 금빛 점줄 ⑥ 다른 지역(은달 항구): 그 도시가 그려진 자리의 민트 표시 — 그리로 가는 포탈이 있는 장소(수비대 야영지)에서 민트 점줄로 잇는다
--  오른쪽: 고른 장소의 이름 · 갈래 · 레벨 · 다른 지역으로 가는 포탈 · 몬스터 · 주민, 내 레벨의 사냥터, 가는 길(글).
--  그림이 있는 지역만 보여 준다(그림이 없는 지역은 탭도 없다 — 도표로 때우지 않는다). 이동하는 기능은 없다(보기만 한다 — 마을 사이는 정류장의 역마차 마부에게서: 2026-10-26).
--  셈은 shared/lune/ui/worldmap.luau, 자리는 data/worldmap.generated.luau의 art(공방 js/lune/design/journey.js의 WORLDART).
--  2026-11-19(사용자: "월드맵에대한 개선이 필요한데 대륙단위로 가시성이 좋게 보여야하고 현재 내가 어디에있는지, 현재 월드맵은 다른 상용게임 월드맵에 비해 기능적으로 너무 아쉽기때문에 공부하고 개선해야한다"):
--   ① 「세계」 탭(맨 앞): 열린 지역을 모두 한 화면에 — 지역의 그림을 줄인 칸 · 이름 · 레벨대(내 레벨에 견준 색: 맞음 풀빛 · 아직 이름 빨강 · 지나옴 흐림) · 「지금 여기」(민트 테 · 화살표) · 가야 할 지역(금빛 테 · 퀘스트 표시)
--     · 파티원(금빛 점) · 지역 사이의 길(점줄). 칸을 누르면 그 지역의 지도가 열린다(그림이 없는 지역은 오른쪽 글 칸에 그 지역만 보여 준다)
--   ② 찾기(탭 줄의 오른쪽): 맵 · 몬스터 · 주민의 이름을 적으면 오른쪽에 일곱까지 — 누르면 그 지역 · 그 장소로
--   ③ 지역 보기: 내가 있는 곳의 고리를 두 겹으로 · 역마차 정류장에 작은 금빛 점(오른쪽 글 칸의 갈래 줄에 「역마차 정류장」)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local WM = require(lune.ui.worldmap)
local ASSETS = require(lune.data["assets.generated"])
local Lang = require(lune.lang) -- 화면의 말(이름표를 칸에 맞춰 줄일 때 먼저 바꾼다 — 2026-11-19)
local UI = require(lune.data["ui.generated"])
local Ui = require(script.Parent.ui)
local Stage = require(script.Parent.Parent.stage) -- (손가락인가 — 눌리는 영역)
local pixelText = require(script.Parent.Parent.Parent.modules.ui.pixelText) -- 가는 길의 글이 몇 줄인지 잰다(2026-11-24)
local Kit = require(script.Parent.kit)
local Navi = require(lune.ui.navi) -- (내 레벨의 사냥터까지 갈 수 있는가 — 2026-12-27 S868)
local SCENES = require(lune.data["scenes.generated"])
local Tele = require(lune.sim.tele) -- 순간이동의 돌(2026-12-07 S674)

local C = Ui.COLOR

local MapWindow = { wide = true }
MapWindow.ART_W, MapWindow.ART_H = WM.ART_W, WM.ART_H -- 그림의 크기(화면 틀의 점 — 그림의 한 점이 화면 틀의 한 점)
MapWindow.FIND_W, MapWindow.TAB_GAP = 96, 12 -- 찾기 칸의 폭 · 탭 사이
MapWindow.TAB_GAP_TIGHT = 6 -- 탭이 다 들어가지 않을 때 먼저 좁혀 보는 탭 사이(2026-12-01 밤 — 지역 아홉)
MapWindow.NAVI_ON, MapWindow.NAVI_OFF, MapWindow.NAVI_W = "길찾기", "길찾기 끄기", 66 -- 오른쪽 글 칸의 길찾기 단추(2026-11-19)
MapWindow.TELE_W = 58 -- 「순간이동」 단추의 폭(길찾기 단추의 왼쪽 · 4점 사이 — 2026-12-07 S674)
MapWindow.SIDE_W, MapWindow.GAP = WM.SIDE_W, 12 -- 오른쪽 글 칸의 폭 · 그림과의 사이
MapWindow.TAB_H = 22 -- 탭 줄(그림이 있는 지역이 둘 넘을 때만)
MapWindow.PIN = WM.PIN -- 표시의 반지름

-- 장소의 갈래마다의 색
local KIND = { town = C.accent, village = C.accent, rest = C.gold, hunt = C.text, road = C.dim, climb = C.pink, dead = C.dim, boss = C.red }

function MapWindow.size(): (number, number)
	local tabs = MapWindow.TAB_H -- (「세계」 탭이 늘 있다 — 2026-11-19)
	return MapWindow.ART_W + MapWindow.GAP + MapWindow.SIDE_W, tabs + MapWindow.ART_H
end

-- 동그란 표시(네모를 겹쳐 모서리를 깎는다): 어두운 테두리 + 속
local function dot(parent: Instance, x: number, y: number, r: number, color: Color3, name: string)
	local holder = Ui.group(parent, x - r - 1, y - r - 1, r * 2 + 3, r * 2 + 3, name)
	local c = r + 1
	Ui.box(holder, c - r - 1, c - r + 1, r * 2 + 3, r * 2 - 1, C.ink)
	Ui.box(holder, c - r + 1, c - r - 1, r * 2 - 1, r * 2 + 3, C.ink)
	Ui.box(holder, c - r, c - r, r * 2 + 1, r * 2 + 1, C.ink)
	Ui.box(holder, c - r, c - r + 2, r * 2 + 1, r * 2 - 3, color).Name = "Fill"
	Ui.box(holder, c - r + 2, c - r, r * 2 - 3, r * 2 + 1, color).Name = "Fill"
	Ui.box(holder, c - r + 1, c - r + 1, r * 2 - 1, r * 2 - 1, color).Name = "Fill"
	return holder
end

-- 고리(표시 둘레의 한 점 굵기의 네모 테두리 — 내가 있는 곳 · 내 레벨의 사냥터)
local function ring(parent: Instance, x: number, y: number, r: number, color: Color3, name: string)
	local s = r * 2 + 1
	for _, b in { { x - r, y - r, s, 1 }, { x - r, y + r, s, 1 }, { x - r, y - r, 1, s }, { x + r, y - r, 1, s } } do
		Ui.box(parent, b[1], b[2], b[3], b[4], color).Name = name
	end
end

-- 점줄: 표시에서 표시로 곧게, 다섯 점마다 한 점
local function dots(parent: Instance, a, b, color: Color3, name: string)
	for _, d in WM.linkDots(a[1], a[2], b[1], b[2]) do
		Ui.box(parent, d[1], d[2], 2, 2, color).Name = name
	end
end

-- 이름표: 어두운 판 위의 작은 글(자리는 WM.placeLabels가 정한 것)
-- 지도의 이름표에 적는 이름(2026-11-24 — 영문: 장소 이름 42개가 칸 88점을 넘어 끝이 「…」로 잘렸다):
--  화면의 말로 바꾼 이름이 칸을 넘으면 사전의 「[지도] 이름」(지도 이름표에만 쓰는 짧은 이름 — 공방 lang/parts/en_manual.json)을 쓴다. 그것도 없으면 끝을 「…」로.
--  한국어의 이름은 모두 칸에 든다 — 달라지는 것이 없다(짧은 이름을 찾지도 않는다)
MapWindow.LABEL_KEY = "@map "
function MapWindow.label(name: string): string
	local shown = Lang.t(name)
	if Ui.measure(shown) > WM.LABEL_MAX then
		local short = Lang.t(MapWindow.LABEL_KEY .. name)
		if not Lang.hasHangul(short) and string.sub(short, 1, #MapWindow.LABEL_KEY) ~= MapWindow.LABEL_KEY then -- (a name with no short key must not come back as "@map ...")
			shown = short
		end
	end
	return WM.fitLabel(shown, WM.LABEL_MAX, Ui.measure)
end

local function plate(parent: Instance, text: string, rect, color: Color3, name: string)
	local holder = Ui.group(parent, rect.x, rect.y, rect.w, rect.h, name)
	Ui.box(holder, 0, 0, rect.w, rect.h, C.ink, 0.15)
	Ui.box(holder, 0, rect.h - 1, rect.w, 1, color, 0.4)
	Ui.text(holder, text, WM.PLATE.padX, 2, rect.w - WM.PLATE.padX * 2, { color = color })
	return holder
end

-- 파티원(나를 뺀 것): ctx.party가 주는 파티(PartyInfo — members = { { id, name, scene } … })에서. 파티가 없으면 빈 표(2026-10-18)
function MapWindow.partyOf(ctx): { any }
	local info = if ctx.party then ctx.party() else nil
	local me = if ctx.myId then ctx.myId() else nil
	local out = {}
	for _, m in (if typeof(info) == "table" then info.members else nil) or {} do
		if m.id ~= me and typeof(m.scene) == "string" then
			table.insert(out, m)
		end
	end
	return out
end

-- 「지금 여기」 딱지의 높이 자리(칸의 위 끝에서 — 자동 검사 28이 본다): 걸친 자리 HERE_OUT이 다른 지역의 이름표(plates · 가로 자리 plateX)와 겹치면 안쪽 HERE_IN.
--  x · y = 딱지의 왼쪽 · 그 칸의 위 끝(그림의 점) · w = 딱지의 폭 · id = 내 지역
MapWindow.HERE_OUT, MapWindow.HERE_IN, MapWindow.HERE_H = -7, 1, 14
function MapWindow.hereY(x: number, y: number, w: number, id: string, plates, plateX): number
	local top = y + MapWindow.HERE_OUT
	for _, p in plates do
		local px = plateX[p.id]
		if p.id ~= id and px and x < px + p.w and px < x + w and top < p.top + p.h and p.top < top + MapWindow.HERE_H then
			return MapWindow.HERE_IN
		end
	end
	return MapWindow.HERE_OUT
end

function MapWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local regions = WM.arted()
	local myRegion = WM.nodeOf(ctx.scene())
	local rid = if myRegion and WM.region(myRegion).art then myRegion else regions[1]
	local worldOn = not (myRegion and WM.region(myRegion).art) -- 세계 보기인가(2026-11-19 — 내가 있는 지역에 그림이 없으면 세계 보기로 연다)
	local pickedRegion: string? = nil -- 세계 보기에서 누른 지역(그림이 없는 지역 — 오른쪽 글 칸에만)
	local picked: string? = nil -- 누른 장소(없으면 내가 있는 곳). 다른 지역의 표시는 "out:지역"
	local hoverId: string? = nil -- 마우스를 올린 장소(2026-11-13 — 오른쪽 글 칸에 잠깐)
	local layer: Frame? = nil
	local top = MapWindow.TAB_H

	local tabs = {}
	local worldTab = Ui.tab(body, WM.WORLD.words.title, 0, 0, function()
		if not worldOn then
			worldOn = true
			picked = nil
			pickedRegion = nil -- 「세계」를 누르면 내가 있는 지역의 글부터
			view.refresh()
		end
	end)
	if worldTab.frame then
		worldTab.frame.Name = "Tab_world"
	end
	-- 탭 줄(2026-11-19): 「세계」 + 지역마다 하나. 찾기 칸(오른쪽 FIND_W) 앞까지 다 들어가지 않으면(영문 — 이름이 길어 여덟 탭이 700점쯤) 「세계」와 지금 보는 지역 하나만 보인다
	--  (compact — 다른 지역은 「세계」에서 누른다 · 지금 보는 지역의 탭은 view.draw가 갈아 끼운다). 그 전에는 지역이 여섯이고 찾기 칸이 없어 영문도 들어갔다
	--  (2026-12-01 밤 S573 — 7지역을 열어 지역이 아홉: 한국어 탭 줄이 532점 > 478점이 되었다 → 다 들어가지 않으면 먼저 탭 사이를 12 → TAB_GAP_TIGHT(6)로 좁혀 보고, 그래도 넘으면 compact · 제가 정한 것)
	local function needAt(gap: number): number
		local n = worldTab.width + gap
		for _, id in regions do
			n += Ui.measure(WM.region(id).name) + gap
		end
		return n
	end
	local room = w - MapWindow.FIND_W - MapWindow.TAB_GAP
	local gap = if needAt(MapWindow.TAB_GAP) <= room then MapWindow.TAB_GAP else MapWindow.TAB_GAP_TIGHT
	local compact = needAt(gap) > room
	local curTab = nil -- compact: 지금 보는 지역의 탭
	MapWindow.tabsEnd = worldTab.width + MapWindow.TAB_GAP
	if not compact then
		local tx = worldTab.width + gap
		for i, id in regions do
			tabs[i] = Ui.tab(body, WM.region(id).name, tx, 0, function()
				if rid ~= id or worldOn then
					rid = id
					worldOn = false
					picked = nil
					view.refresh()
				end
			end)
			tabs[i].region = id
			tx += tabs[i].width + gap
		end
		MapWindow.tabsEnd = tx -- (시험이 본다: 탭 줄이 찾기 칸과 겹치지 않는다)
	end

	-- 그림(지역을 바꿀 때 갈아 끼운다)
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundColor3 = C.ink
	art.BorderSizePixel = 0
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.Position = UDim2.fromOffset(0, top)
	art.Size = UDim2.fromOffset(MapWindow.ART_W, MapWindow.ART_H)
	art.Parent = body
	-- 그림의 테두리(한 점)
	for _, b in { { 0, 0, MapWindow.ART_W, 1 }, { 0, MapWindow.ART_H - 1, MapWindow.ART_W, 1 }, { 0, 0, 1, MapWindow.ART_H }, { MapWindow.ART_W - 1, 0, 1, MapWindow.ART_H } } do
		local edge = Ui.box(art, b[1], b[2], b[3], b[4], C.lineHot)
		edge.Name = "Edge"
		edge.ZIndex = 8
	end

	-- 오른쪽 글 칸
	local sx, sw = MapWindow.ART_W + MapWindow.GAP, MapWindow.SIDE_W
	local side = Ui.group(body, sx, top, sw, MapWindow.ART_H, "Side")
	local head = Ui.text(side, "", 0, 0, sw, { font = "body", color = C.gold })
	local headLv = Ui.text(side, "", 0, 3, sw, { align = "right", color = C.dim })
	Ui.box(side, 0, 20, sw, 1, C.lineHot)
	local name = Ui.text(side, "", 0, 26, sw, { font = "body" })
	local sub = Ui.text(side, "", 0, 43, sw, { color = C.dim })
	local link = Ui.text(side, "", 0, 57, sw, { color = C.accent })
	local mobHead = Ui.text(side, "몬스터", 0, 73, sw, { color = C.off })
	local mobs = Ui.text(side, "", 0, 86, sw, { lines = WM.SIDE.mobLines, color = C.text })
	local npcHead = Ui.text(side, "주민", 0, 116, sw, { color = C.off })
	local npcs = Ui.text(side, "", 0, 129, sw, { lines = WM.SIDE.npcLines, color = C.text })
	Ui.box(side, 0, 162, sw, 1, C.line)
	Ui.text(side, "내 레벨의 사냥터", 0, 166, sw - MapWindow.NAVI_W - 6, { color = C.off })
	local best = Ui.text(side, "", 0, 179, sw, { color = C.green })
	-- 그 사냥터로 바로 길찾기(2026-12-27 S868): 보고 있는 지역이 내 레벨에 맞지 않으면(지나온 지역 · 아직 이른 지역 · 도시) 온 세계에서 내 레벨에 맞는 곳을 적는다
	--  (그 전에는 Lv.200이 초승달 마을에서 지도를 열면 「내 레벨의 사냥터 — 옛 망루 Lv.21~25」라고 나왔다)
	local bestKey: string? = nil
	local bestBtn = Ui.button(side, MapWindow.NAVI_ON, sw - MapWindow.NAVI_W, 162, MapWindow.NAVI_W, function()
		if bestKey and ctx.setNavi then
			ctx.setNavi(bestKey)
			view.refresh()
		end
	end, { h = 16, font = "small", pad = { 4, 4, 6, 3 } })
	bestBtn.frame.Name = "BestNavi"
	bestBtn.frame.Visible = false
	-- rid = 보고 있는 지역(세계 보기면 내가 있는 지역 — 없으면 nil). 돌려주는 것: 그 지역에서 풀빛 고리를 두를 마디(없으면 nil)
	local function showBest(rid: string?, level: number): string?
		local br, bn = rid, nil :: string?
		if rid and WM.regionFit(rid, level) == "fit" then
			bn = select(2, WM.recommendShort(rid, level))
		end
		if not bn then
			local book, from = ctx.quests() or {}, SCENES.base(ctx.scene())
			br, bn = WM.best(level, function(key: string): boolean
				return Navi.path(from, key, book) ~= nil
			end)
		end
		local n = if br and bn then WM.node(br, bn) else nil
		best:set(if n then ("%s %s"):format(n.label, WM.levelText(n)) else "")
		local mineR, mineN = WM.nodeOf(ctx.scene())
		bestKey = if n and not (mineR == br and mineN == bn) then WM.naviKey(br :: string, bn :: string) else nil
		bestBtn.frame.Visible = bestKey ~= nil and ctx.setNavi ~= nil
		if bestKey then
			bestBtn:setText(if ctx.navi and ctx.navi() == bestKey then MapWindow.NAVI_OFF else MapWindow.NAVI_ON)
		end
		return if br == rid then bn else nil
	end
	Ui.text(side, "가는 길", 0, 195, sw, { color = C.off })
	-- 길찾기(2026-11-19 — 상용 게임 지도의 「여기로 안내」): 고른 장소로 머리 위 화살표를 켠다(퀘스트 알리미의 길찾기와 같은 화살표 · 하나만 켜진다). 켜져 있으면 「길찾기 끄기」.
	--  내가 있는 장소 · 다른 지역으로 나가는 표시 · 세계 보기에서는 보이지 않는다. 그 맵에 닿으면 저절로 꺼진다(boot.luau)
	local naviKey: string? = nil -- 오른쪽 글 칸에 떠 있는 장소의 길찾기 이름표
	local naviBtn = Ui.button(side, MapWindow.NAVI_ON, sw - MapWindow.NAVI_W, 191, MapWindow.NAVI_W, function()
		if naviKey and ctx.setNavi then
			ctx.setNavi(naviKey)
			view.refresh()
		end
	end, { h = 16, font = "small", pad = { 4, 4, 8, 8 } }) -- (높이 16점 — 눌리는 영역은 위아래 8점씩 넓게 · 2026-11-19 폰 검토)
	naviBtn.frame.Name = "Navi"
	naviBtn.frame.Visible = false
	local function showNavi(key: string?)
		naviKey = key
		naviBtn.frame.Visible = key ~= nil and ctx.setNavi ~= nil
		if key then
			naviBtn:setText(if ctx.navi and ctx.navi() == key then MapWindow.NAVI_OFF else MapWindow.NAVI_ON)
		end
	end
	-- 순간이동(2026-12-07 S674 — 사용자 "텔레포트 구현하고 판매하고" · 메이플의 하이퍼 텔레포트 록처럼 월드맵에서): 고른 장소가 순간이동으로 갈 수 있는 갈래(sim/tele.luau Tele.place)이고
	--  내가 있는 곳이 아니면 길찾기 단추의 왼쪽에. 돌이 없거나 들른 적 없는 맵이면 서버가 까닭을 돌려준다(그 글이 내 머리 위에 뜬다 — 상점의 「편의」 탭을 알려 준다 · 제가 정한 것)
	local teleKey: string? = nil
	local teleBtn = Ui.button(side, Tele.WORDS.button, sw - MapWindow.NAVI_W - 4 - MapWindow.TELE_W, 191, MapWindow.TELE_W, function()
		if teleKey and ctx.teleport then
			ctx.teleport(teleKey)
		end
	end, { h = 16, font = "small", pad = { 4, 4, 8, 8 } })
	teleBtn.frame.Name = "Tele"
	teleBtn.frame.Visible = false
	local function showTele(key: string?)
		teleKey = key
		teleBtn.frame.Visible = key ~= nil and ctx.teleport ~= nil and Tele.live() -- (꺼져 있으면 없다 — 2026-12-08)
	end
	local goalTitle = Ui.text(side, "", 0, 208, sw, { color = C.gold })
	local route = Ui.text(side, "", 0, 221, sw, { lines = WM.SIDE.routeLines, color = C.text })
	-- 가는 길의 글(2026-11-24 — 영문): 화면의 말로 바꾼 글이 두 줄(routeLines)을 넘으면 가운데 장소를 「…」로 줄인다 — 도착지는 늘 보인다(셈 worldmap.luau WM.routeFit).
	--  제목(「퀘스트 이름」 받으러)이 칸을 넘으면 끝을 「…」로
	local function routeShown(card): string
		if not card then
			return ""
		elseif #card.route <= 1 then
			return card.text
		end
		return WM.routeFit(card.route, function(t: string): boolean
			return #string.split(pixelText.Wrap(t, sw, "small"), "\n") <= WM.SIDE.routeLines
		end, card.house) -- (집 안이면 길의 끝에 그 집 — 2026-11-28)
	end
	-- names joined with " · " that do not fit the box (English: long resident names ran past two lines and the end was cut with …):
	--  drop names from the end and say how many are left out, the same way worldmap.luau does for big towns (" 외 n명").
	local function fitNames(text: string, lines: number, more: string?): string -- more = 「외 n명」의 틀(장소의 이름이면 WM.PLACES_MORE 「외 n곳」 — 2026-11-27)
		local MORE = more or WM.PEOPLE_MORE
		local function fits(t: string): boolean
			return #string.split(pixelText.Wrap(t, sw, "small"), "\n") <= lines
		end
		if text == "" or fits(text) then
			return text
		end
		local base, n0 = string.match(text, "^(.-)" .. string.gsub(MORE, "%%d", "(%%d+)") .. "$") -- (the tail " 외 n명" that worldmap.luau may have added already)
		local names = string.split(base or text, " · ")
		local extra = tonumber(n0) or 0
		local out = text
		while #names > 1 do
			table.remove(names)
			extra += 1
			out = table.concat(names, " · ") .. MORE:format(extra)
			if fits(out) then
				break
			end
		end
		return out
	end
	local function titleShown(card): string
		return WM.fitLabel(Lang.t(card.title), sw, Ui.measure)
	end
	-- 이름 아래의 청록색 한 줄(2026-11-24 — 영문: 세계 보기의 가는 길 「Moondial Tower: Middle → … → Silvermoon Harbor → Crescent Village」가 한 줄(190점)을 넘어 끝이 「Silve…」로 잘렸다):
	--  길(info.linkRoute)이 있으면 가운데 장소를 줄여 한 줄에 맞춘다 — 도착지는 늘 보인다(WM.routeFit). 그 밖의 글(「…로 가는 포탈이 있다」)이 넘으면 끝을 「…」로
	local function linkShown(info): string
		if info.linkRoute then
			return WM.routeFit(info.linkRoute, function(t: string): boolean
				return Ui.measure(Lang.t(t)) <= sw
			end)
		end
		return WM.fitLabel(Lang.t(info.link), sw, Ui.measure)
	end

	-- 찾기(2026-11-19 — 메이플 월드맵의 찾기처럼): 탭 줄의 오른쪽 칸에 맵 · 몬스터 · 주민의 이름을 적으면 오른쪽 글 칸 위에 일곱까지 — 누르면 그 지역 · 그 장소로
	local FIND_W = MapWindow.FIND_W
	local find = Ui.field(body, w - FIND_W, 0, FIND_W, 18, WM.WORLD.words.search)
	find.Name = "MapFind"
	local found: Frame? = nil
	local function fit(text: string, max: number): string -- 칸을 넘는 글은 끝을 줄인다
		if Ui.measure(text) <= max then
			return text
		end
		local cut = text
		while #cut > 3 and Ui.measure(cut .. "…") > max do
			cut = string.sub(cut, 1, utf8.offset(cut, -1) - 1) -- 한 글자씩(한글은 세 바이트)
		end
		return cut .. "…"
	end
	local function showFound()
		if found then
			found:Destroy()
			found = nil
		end
		if string.gsub(find.Text, "%s", "") == "" then
			return
		end
		local list = WM.search(find.Text)
		local holder = Ui.group(body, sx, top, sw, MapWindow.ART_H, "Found")
		holder.ZIndex = 20
		Ui.box(holder, -4, 0, sw + 8, MapWindow.ART_H, C.ink)
		local shield = Ui.hit(holder) -- 판의 빈 곳을 누른 것이 밑의 「길찾기」 단추로 새지 않게(줄의 누르는 칸은 이 위 — 2026-11-19 검토 ②)
		shield.ZIndex = 0
		if #list == 0 then
			Ui.text(holder, WM.WORLD.words.noResult, 0, 4, sw, { color = C.off })
		end
		for i, e in list do
			local row = Ui.group(holder, 0, (i - 1) * 24, sw, 22, "Found" .. i)
			Ui.box(row, 0, 21, sw, 1, C.line)
			Ui.text(row, WM.fitLabel(Lang.t(e.text), sw - 8, Ui.measure), 4, 5, sw - 8, -- (화면의 말로 바꾼 뒤에 줄인다 — 검토 ⑤)
				 { color = if e.kind == "map" then C.text elseif e.kind == "mob" then C.gold else C.accent })
			Ui.hit(row).Activated:Connect(function()
				pickedRegion = e.region
				if WM.region(e.region).art then
					rid, worldOn, picked = e.region, false, e.node
				else
					worldOn = true
				end
				find.Text = ""
				view.refresh()
			end)
		end
		found = holder
	end
	find:GetPropertyChangedSignal("Text"):Connect(showFound)
	function view.find(text: string) -- (시험용) 적은 것처럼
		find.Text = text
		showFound()
		return found
	end

	-- 세계 보기의 오른쪽 글 칸: 그 지역의 이름 · 레벨대와 내 레벨에 견준 말 · 가는 길 · 사냥터와 마을의 수 · 마을의 이름
	local function showWorldSide(id: string)
		local me = ctx.me()
		local info = WM.worldCard(id, if me then me.level else 1, ctx.scene())
		head:set(WM.WORLD.words.title)
		headLv:set("")
		name:set(info.name)
		sub:set(if info.subShort and Ui.measure(Lang.t(info.sub)) > sw then info.subShort else info.sub) -- (칸을 넘으면 짧은 줄 — 2026-12-11 S720)
		link:set(linkShown(info))
		mobHead:set("이 지역")
		mobHead:show(info.mobs ~= "")
		mobs:set(info.mobs)
		npcHead:set("마을 · 쉼터")
		npcHead:show(info.npcs ~= "")
		npcs:set(fitNames(info.npcs, WM.SIDE.npcLines, WM.PLACES_MORE)) -- (2026-11-27 — 6지역을 열자 영문 「White Stone Plaza · Under the Arch · …」 넷이 칸을 넘었다: 뒤에서 빼고 「외 n곳」)
		showNavi(nil)
		showTele(nil)
	end
	local function showSide(id: string)
		local region = WM.region(rid)
		mobHead:set("몬스터")
		npcHead:set("주민")
		local to = string.match(id, "^out:(.+)$")
		local info = if to then WM.outCard(rid, to) else WM.card(rid, id)
		head:set(region.name)
		headLv:set(WM.regionLevels(rid))
		name:set(WM.fitLabel(Lang.t(info.name), sw, function(t: string) return Ui.measure(t, "body") end)) -- (영문의 긴 이름 — 「Crystal Cathedral — Forecourt · Cloister · Belfry」 350점 — 은 칸 190점에서 줄인다 · 2026-11-19)
		sub:set(info.sub)
		link:set(linkShown(info))
		mobHead:show(info.mobs ~= "")
		mobs:set(info.mobs)
		npcHead:show(info.npcs ~= "")
		npcs:set(fitNames(info.npcs, WM.SIDE.npcLines))
		-- 길찾기 단추: 그 장소가 내가 있는 곳이 아닐 때만
		local mineR, mineN = WM.nodeOf(ctx.scene())
		showNavi(if to or (mineR == rid and mineN == id) then nil else WM.naviKey(rid, id))
		showTele(if to or (mineR == rid and mineN == id) then nil else Tele.nodeScene(rid, id))
	end

	-- 그림 위의 표시들을 다시 그린다(지역을 바꿨다 · 퀘스트나 내 자리가 바뀌었다 · 다른 장소를 골랐다)
	-- 세계 보기(2026-11-19): 열린 지역을 모두 한 화면에
	local function drawWorld()
		local keepY = nil -- (세계 보기를 그대로 다시 그릴 때 — 파티원이 옮겼다 · 퀘스트가 바뀌었다 — 사람이 스크롤해 둔 자리를 지킨다. 새로 열 때만 내 지역으로)
		if layer then
			if layer.Name == "WorldScroll" then
				keepY = (layer :: any).CanvasPosition.Y
			end
			layer:Destroy()
		end
		local group: Frame -- (아래에서 그림의 높이를 안 뒤에 짓는다 — 그림이 틀보다 크면 세로로 스크롤하는 칸 안에)
		local scroll: ScrollingFrame? = nil
		worldTab:setOn(true)
		if curTab then
			if curTab.frame then
				curTab.frame:Destroy()
			end
			curTab = nil
		end
		for _, t in tabs do
			t:setOn(false)
		end
		local me = ctx.me()
		local level = if me then me.level else 1
		local card = WM.goalCard(ctx.quests() or {}, level, ctx.scene(), if ctx.navi then ctx.navi() else nil, if ctx.daily then ctx.daily() else nil)
		local goalRegion = if card and card.route and #card.route > 0 then card.route[#card.route].region else nil
		local scenes = {}
		for _, m in MapWindow.partyOf(ctx) do
			table.insert(scenes, m.scene)
		end
		local tiles = WM.worldTiles(level, ctx.scene(), goalRegion, scenes)
		-- 대륙의 그림이 있으면(2026-11-19 — WM.worldArt · 올린 그림의 번호가 있을 때) 그 그림 위에: 지역마다 그 풍경의 자리에 누르는 칸과 이름표 · 길(2026-12-17 S795부터 — 탈것마다의 점줄 · 그 전에는 그림에 그려져 있었다).
		--  없으면 지역 지도의 축소 그림을 칸으로 늘어놓는다(그 전의 모습)
		local WA = WM.worldArt()
		local artImg = if WA then ASSETS[WA.img] else nil
		local T, Wd = if artImg then { w = WA.zone[1], h = WA.zone[2] } else WM.WORLD.tile, WM.WORLD.words
		-- 세계 보기의 속 높이(2026-12-11 S720 — 대륙 그림이 4 x 3 칸으로 차서 아래로 한 줄 넓혔다 · 사용자 "이제 지역 다열릴거야"):
		--  그림이 틀(ART_H)보다 크면(WA.size) · 그림이 없을 때 칸의 줄이 틀을 넘으면 세로로 스크롤한다(마우스 휠 · 손가락으로 끌기 — Ui.scroll). 아니면 그 전과 같다
		local contentH = MapWindow.ART_H
		if artImg then
			contentH = math.max(contentH, if WA.size then WA.size.h else 0)
		else
			for _, t in tiles do
				contentH = math.max(contentH, t.y + T.h + WM.WORLD.plateH + 6)
			end
		end
		if contentH > MapWindow.ART_H then
			art.Image = ""
			local sc = Ui.scroll(art, 0, 0, MapWindow.ART_W, MapWindow.ART_H, contentH, 3)
			sc.Name = "WorldScroll"
			sc.ZIndex = 2
			if artImg then
				local pic = Instance.new("ImageLabel")
				pic.Name = "WorldArt"
				pic.BackgroundTransparency = 1
				pic.BorderSizePixel = 0
				pic.ResampleMode = Enum.ResamplerMode.Pixelated
				pic.Size = UDim2.fromOffset(MapWindow.ART_W, contentH)
				pic.Image = artImg
				pic.Parent = sc
			end
			group = Ui.group(sc, 0, 0, MapWindow.ART_W, contentH, "World")
			scroll = sc
			layer = sc
		else
			art.Image = artImg or ""
			group = Ui.group(art, 0, 0, MapWindow.ART_W, MapWindow.ART_H, "World")
			layer = group
		end
		group.ZIndex = 2
		local byId = {}
		for _, t in tiles do
			byId[t.id] = t
		end
		-- 지역 사이의 길(문 하나로 이어진 지역끼리 — 칸의 가운데에서 가운데로 · 칸의 아래에 깔린다)
		for _, l in WM.worldLinks() do
			local a, b = byId[l[1]], byId[l[2]]
			if a and b and not artImg then
				dots(group, { a.x + T.w / 2, a.y + T.h / 2 }, { b.x + T.w / 2, b.y + T.h / 2 }, C.accent, "WLink")
			end
		end
		-- 그림 위의 이름표의 가로 자리(그림 밖으로 나가지 않게 · 서로 겹치지 않게 — WM.worldPlates)
		local plateX = {}
		local plateList = {} -- 이름표들 { id, cx, top, w, h } (「지금 여기」 딱지가 이것들과 겹치는지 본다)
		if artImg then
			local list = plateList
			for _, t in tiles do
				local s = WA.spots[t.id]
				if s then
					table.insert(list, { id = t.id, cx = s[1], top = math.floor(s[2] - T.h / 2) + T.h + 1, w = math.max(Ui.measure(t.name), Ui.measure(t.levels)) + 10, h = WM.WORLD.plateH - 2 })
				end
			end
			plateX = WM.worldPlates(list, MapWindow.ART_W)
			-- 지역 사이의 길(2026-12-17 S795 — 실제 지도로 다시 그린 대륙 그림 · WM.worldRoutes): 탈것마다 다른 색 · 다른 사이의 점줄.
			--  그림의 강 · 그려 둔 배 · 비행선 · 별고래를 지나게 꺾는다(자료의 via) · 지역의 칸과 이름표 위에는 긋지 않는다(풍경과 글을 가리지 않게)
			local skip = {}
			for _, p in list do
				local s = WA.spots[p.id]
				table.insert(skip, { math.floor(s[1] - T.w / 2), math.floor(s[2] - T.h / 2), T.w, T.h })
				table.insert(skip, { plateX[p.id], p.top, p.w, p.h })
			end
			for _, r in WM.worldRoutes() do
				local st = WM.ROUTE_STYLE[r.kind] or WM.ROUTE_STYLE.walk
				for _, d in WM.routeDots(r.pts, st.step, skip) do
					Ui.box(group, d[1], d[2], 2, 2, C[st.color] or C.text).Name = "WRoute_" .. r.kind
				end
			end
		end
		local mineId = nil
		local focusY = nil -- (스크롤할 때 처음 보여 줄 칸의 위 끝 — 내가 있는 지역 · 없으면 가야 할 지역)
		for _, t in tiles do
			local tx, ty = t.x, t.y
			if artImg then
				local s = WA.spots[t.id]
				if not s then
					continue -- 그림에 자리가 없는 지역
				end
				tx, ty = math.floor(s[1] - T.w / 2), math.floor(s[2] - T.h / 2)
			end
			local cell = Ui.group(group, tx, ty, T.w, T.h + WM.WORLD.plateH, "Region_" .. t.id)
			cell.ZIndex = 3
			if t.here or (t.goal and focusY == nil) then
				focusY = ty
			end
			local edge = if t.here then C.accent elseif t.goal then C.gold else C.lineHot
			local pad = if t.here or t.goal then 2 else 1
			local nameX, nameW = 0, T.w -- name / level text box (art mode: the plate width)
			if artImg then
				-- 그림 위: 내가 있는 지역 · 가야 할 지역만 테두리(한 점 줄 넷 — 풍경을 가리지 않는다) · 이름표는 어두운 판 위에
				if t.here or t.goal then
					for _, b in { { -pad, -pad, T.w + pad * 2, 1 }, { -pad, T.h + pad - 1, T.w + pad * 2, 1 }, { -pad, -pad, 1, T.h + pad * 2 }, { T.w + pad - 1, -pad, 1, T.h + pad * 2 } } do
						Ui.box(cell, b[1], b[2], b[3], b[4], edge).Name = "Edge"
					end
				end
				local pw = math.max(Ui.measure(t.name), Ui.measure(t.levels)) + 10
				nameX, nameW = (plateX[t.id] or (tx + math.floor((T.w - pw) / 2))) - tx, pw
				local plateBack = Ui.box(cell, nameX, T.h + 1, pw, WM.WORLD.plateH - 2, C.ink)
				plateBack.Name = "Plate"
				plateBack.BackgroundTransparency = 0.2
			else
				Ui.box(cell, -pad, -pad, T.w + pad * 2, T.h + pad * 2, edge).Name = "Edge"
				local pic = Instance.new("ImageLabel")
				pic.Name = "Thumb"
				pic.BackgroundColor3 = C.ink
				pic.BorderSizePixel = 0
				pic.ResampleMode = Enum.ResamplerMode.Pixelated
				pic.Size = UDim2.fromOffset(T.w, T.h)
				pic.Image = if t.img then ASSETS[t.img] or "" else ""
				pic.Parent = cell
				if not t.img then
					Ui.text(cell, Wd.noArt, 0, T.h / 2 - 6, T.w, { align = "center", color = C.off })
				end
			end
			Ui.text(cell, t.name, nameX, T.h + 3, nameW, { align = "center", color = if t.here then C.accent elseif t.goal then C.gold else C.text })
			Ui.text(cell, t.levels, nameX, T.h + 15, nameW, { align = "center", color = if t.fit == "fit" then C.green elseif t.fit == "high" then C.red elseif t.fit == "low" then C.dim else C.off })
			if t.here then -- 「지금 여기」: 칸의 위에 걸친 민트 이름표와 아래로 뾰족한 화살표
				mineId = t.id
				local tw = Ui.measure(Wd.here) + 8
				-- 딱지의 높이 자리: 보통은 칸의 위 끝에 걸친다(-7). 그 자리가 다른 지역의 이름표와 겹치면 칸 안쪽 위(+1)로 내린다
				--  (2026-11-19 밤 — Studio의 엔진으로 그려 보고 찾음: 수정 숲에 있으면 바로 위 「땅속 화롯골 Lv.61~96」의 이름표와 겹쳐 둘 다 읽히지 않았다)
				local tagY = MapWindow.hereY(tx + math.floor((T.w - tw) / 2), ty, tw, t.id, plateList, plateX)
				local tag = Ui.group(cell, math.floor((T.w - tw) / 2), tagY, tw, 14, "Here")
				tag.ZIndex = 5
				Ui.box(tag, 0, 0, tw, 14, C.ink)
				Ui.box(tag, 0, 13, tw, 1, C.accent)
				Ui.text(tag, Wd.here, 4, 2, tw - 8, { color = C.accent })
				for i, wdt in { 5, 3, 1 } do
					Ui.box(cell, math.floor(T.w / 2) - math.floor(wdt / 2), tagY + 14 + i, wdt, 1, C.accent).ZIndex = 5
				end
			end
			if t.goal then -- 가야 할 곳이 있는 지역: 오른쪽 위에 퀘스트 표시
				local part = Kit.part(cell, UI.questMark.new, 0, 0)
				part.Position = UDim2.fromOffset(T.w - part.Size.X.Offset - 2, 2)
				part.Name = "Quest"
				part.ZIndex = 5
			end
			for i = 1, t.party do -- 그 지역의 파티원: 오른쪽 아래의 금빛 점
				dot(cell, T.w - 5 - (i - 1) * 6, T.h - 5, 2, C.gold, "Party").ZIndex = 5
			end
			local zone = Ui.group(cell, 0, 0, T.w, T.h + WM.WORLD.plateH, "Hit_" .. t.id)
			zone.ZIndex = 6
			local zh = Ui.hit(zone)
			zh.Activated:Connect(function()
				pickedRegion = t.id
				if WM.region(t.id).art then -- 그림이 있는 지역이면 그 지역의 지도로
					rid, worldOn, picked = t.id, false, nil
				end
				view.refresh()
			end)
			local enter, leave = (zh :: any).MouseEnter, (zh :: any).MouseLeave
			if enter and leave then
				enter:Connect(function()
					if game:GetService("UserInputService"):GetLastInputType() ~= Enum.UserInputType.Touch then
						hoverId = t.id
						showWorldSide(t.id)
					end
				end)
				leave:Connect(function()
					if hoverId == t.id then
						hoverId = nil
						showWorldSide(pickedRegion or mineId or tiles[1].id)
					end
				end)
			end
		end
		showWorldSide(pickedRegion or mineId or tiles[1].id)
		if scroll and keepY then
			scroll.CanvasPosition = Vector2.new(0, math.clamp(keepY, 0, contentH - MapWindow.ART_H))
		elseif scroll and focusY then
			-- 처음 보여 줄 자리: 내가 있는 지역(없으면 가야 할 지역)의 칸과 이름표가 틀의 가운데쯤에 오게
			local want = focusY + math.floor((T.h + WM.WORLD.plateH) / 2) - math.floor(MapWindow.ART_H / 2)
			scroll.CanvasPosition = Vector2.new(0, math.clamp(want, 0, contentH - MapWindow.ART_H))
		end
		showBest(mineId, level)
		goalTitle:set(if card then titleShown(card) else "지금 가야 할 곳이 없다")
		goalTitle:color(if card then C.gold else C.off)
		route:set(routeShown(card))
	end

	function view.draw()
		if worldOn then
			drawWorld()
			return
		end
		if layer then
			layer:Destroy()
		end
		worldTab:setOn(false)
		local region = WM.region(rid)
		local A = region.art
		art.Image = ASSETS[A.img] or ""
		local group = Ui.group(art, 0, 0, MapWindow.ART_W, MapWindow.ART_H, "Marks")
		group.ZIndex = 2
		layer = group
		local me = ctx.me()
		local level = if me then me.level else 1
		local sceneRegion, sceneNode = WM.nodeOf(ctx.scene())
		local mine = if sceneRegion == rid then sceneNode else nil
		local marks = WM.marks(rid, ctx.quests() or {}, level)
		local bestNode = showBest(rid, level)
		local card = WM.goalCard(ctx.quests() or {}, level, ctx.scene(), if ctx.navi then ctx.navi() else nil, if ctx.daily then ctx.daily() else nil)
		local path, goal = if card then card.route else nil, if card then card.goal else nil
		for _, t in tabs do
			t:setOn(t.region == rid)
		end
		if compact and (curTab == nil or curTab.region ~= rid) then -- 지금 보는 지역의 탭(다 들어가지 않는 탭 줄)
			if curTab and curTab.frame then
				curTab.frame:Destroy()
			end
			curTab = Ui.tab(body, WM.region(rid).name, worldTab.width + MapWindow.TAB_GAP, 0, function() end)
			curTab.region = rid
			curTab:setOn(true)
			MapWindow.tabsEnd = worldTab.width + MapWindow.TAB_GAP + curTab.width
		end
		-- ⑥ 다른 지역으로 가는 길: 포탈이 있는 장소에서 그 지역의 표시까지 민트 점줄(늘 보인다)
		for _, ex in WM.exits(rid) do
			local from, to = A.at[ex.node], A.out[ex.to]
			if from and to then
				dots(group, from, to, C.accent, "OutLink")
			end
		end
		-- 이어진 곳끼리의 줄(문 하나로 오가는 두 곳 — 사용자 2026-10-13: "월드맵이랑 실제 포탈이랑 안맞잖아요 … 한참 헤멘다구요"): 흐린 점줄로 늘 보인다.
		--  그림에 그려진 길만으로는 어느 곳이 어느 곳과 이어지는지 알 수 없었다(가지로 돌린 맵이 줄기의 길 위에 있는 것처럼 보였다)
		for _, link in region.links do
			local a, b = A.at[link[1]], A.at[link[2]]
			if a and b then
				dots(group, a, b, C.dim, "Link")
			end
		end
		-- ⑤ 가는 길: 이 지역을 지나는 구간마다 금빛 점줄(다른 지역으로 넘어가는 구간은 그 지역의 표시까지)
		local goalNode = nil
		if path then
			for i = 2, #path do
				local a, b = path[i - 1], path[i]
				local pa = if a.region == rid then A.at[a.node] else A.out[a.region]
				local pb = if b.region == rid then A.at[b.node] else A.out[b.region]
				if pa and pb and (a.region == rid or b.region == rid) then
					dots(group, pa, pb, C.gold, "Route")
				end
			end
			local last = path[#path]
			if goal then
				goalNode = if last.region == rid then last.node else "out:" .. last.region
			end
		end
		-- 그릴 것들: 장소들과 다른 지역들. 이름표는 내가 있는 곳 → 가야 할 곳 → 내 레벨의 사냥터 → 고른 곳 → 마을 · 쉼터 → 나머지의 차례로 자리를 잡는다
		local pins = {}
		for _, n in region.nodes do
			local at = A.at[n.id]
			if at then
				table.insert(pins, { id = n.id, x = at[1], y = at[2], r = MapWindow.PIN[n.kind] or 4, text = n.label, node = n, color = KIND[n.kind] or C.text })
			end
		end
		for to, at in A.out or {} do
			local other = WM.region(to)
			if other then
				table.insert(pins, { id = "out:" .. to, x = at[1], y = at[2], r = MapWindow.PIN.out, text = other.name, color = C.accent, out = to })
			end
		end
		local function rank(p): number
			if p.id == mine then
				return 1
			elseif p.id == goalNode then
				return 2
			elseif p.id == bestNode then
				return 3
			elseif p.id == picked then
				return 4
			elseif p.out or (p.node and (p.node.kind == "town" or p.node.kind == "village" or p.node.kind == "rest")) then
				return 5
			end
			return 6
		end
		local order = table.clone(pins)
		for i, p in order do
			p.text = MapWindow.label(p.text) -- 화면의 말로 바꾼 뒤 칸(88점)을 넘으면 지도 이름표의 짧은 이름(영문 — 2026-11-24) · 그것도 없으면 「…」(11-19 · 온 이름은 오른쪽 글 칸에)
			p.w = Ui.measure(p.text)
			p.rank, p.at = rank(p), i
		end
		table.sort(order, function(a, b)
			if a.rank ~= b.rank then
				return a.rank < b.rank
			end
			return a.at < b.at
		end)
		local places = WM.placeLabels(order, WM.lines(rid)) -- 이어진 줄을 가리지 않는 자리에
		for _, p in pins do
			local x, y, r = p.x, p.y, p.r
			if p.id == bestNode then
				ring(group, x, y, r + 3, C.green, "Best")
			end
			if p.id == mine then
				ring(group, x, y, r + 3, C.accent, "Here")
				ring(group, x, y, r + 5, C.accent, "Here") -- (두 겹 — 한눈에: 2026-11-19)
			end
			if p.node and WM.isStation(rid, p.id) then -- 역마차 정류장: 표시의 오른쪽 아래에 작은 금빛 점(2026-11-19)
				-- (dot()은 반지름 2부터 — 1이면 높이가 0보다 작은 네모가 생긴다. 여기는 먹 5x5 위에 금빛 3x3)
				Ui.box(group, x + r, y + r, 5, 5, C.ink).Name = "Station"
				Ui.box(group, x + r + 1, y + r + 1, 3, 3, C.gold).Name = "Station"
			end
			dot(group, x, y, r, p.color, "Pin_" .. p.id)
			-- ③ 퀘스트의 표시: 표시의 오른쪽 위에
			local mark = if p.node then marks[p.id] else nil
			if mark then
				local part = Kit.part(group, if mark == "?" then UI.questMark.done elseif mark == "!!" then UI.questMark.big else UI.questMark.new, 0, 0) -- !! = 큰 「!」(2026-10-21)
				part.Position = UDim2.fromOffset(x + r, y - r - part.Size.Y.Offset + 2)
				part.Name = "Quest"
				part.ZIndex = 5
			end
			-- 이름표
			local rect = places[p.id]
			if rect then
				local color = if p.id == mine then C.accent elseif p.id == goalNode then C.gold elseif p.id == bestNode then C.green elseif p.id == picked then C.text elseif p.out then C.accent else C.dim
				plate(group, p.text, rect, color, "Name_" .. p.id)
			end
			-- ② 내가 있는 곳의 화살표(아래로 뾰족한 세 줄) — 이름표가 위에 놓였으면 그 위에
			if p.id == mine then
				local topY = y - r - 4
				if rect and rect.y + rect.h <= y and rect.x < x + 4 and rect.x + rect.w > x - 4 then
					topY = math.min(topY, rect.y - 1)
				end
				for i, wdt in { 5, 3, 1 } do
					Ui.box(group, x - math.floor(wdt / 2) - 1, topY - 8 + i * 2 - 1, wdt + 2, 3, C.ink).Name = "Arrow"
				end
				for i, wdt in { 5, 3, 1 } do
					Ui.box(group, x - math.floor(wdt / 2), topY - 8 + i * 2, wdt, 1, C.accent).Name = "Arrow"
				end
			end
			-- 누르면 고른다(표시와 이름표 어느 쪽을 눌러도) · 마우스를 올리면 오른쪽 글 칸에 그곳을 잠깐 보여 준다(2026-11-13 — PC · 메이플 월드맵처럼: 누르지 않아도 레벨 · 몬스터 ·
			--  벗어나면 고른 곳 · 내가 있는 곳으로 돌아온다 · 손가락은 아니다)
			local function hover(h: TextButton)
				local enter, leave = (h :: any).MouseEnter, (h :: any).MouseLeave
				if not (enter and leave) then
					return -- (시험의 가짜 화면)
				end
				enter:Connect(function()
					if game:GetService("UserInputService"):GetLastInputType() ~= Enum.UserInputType.Touch then
						hoverId = p.id
						showSide(p.id)
					end
				end)
				leave:Connect(function()
					if hoverId == p.id then -- (맞닿은 옆 장소에 먼저 들어갔으면 그대로 — 2026-11-14)
						hoverId = nil
						showSide(picked or mine or region.nodes[1].id)
					end
				end)
			end
			-- 표시의 눌리는 영역: 손가락이면 가장 가까운 이웃 표시와의 사이 절반까지 넓힌다(9 ~ 15점 — 서로 겹치지 않는다 · 2026-12-27 S868: 폰에서 19점 = 3.5mm쯤이라 옆 장소가 눌렸다)
			local reach = 9
			if Stage.touchLike() then
				local near = math.huge
				for _, q in pins do
					if q ~= p then
						near = math.min(near, math.max(math.abs(q.x - x), math.abs(q.y - y)))
					end
				end
				reach = math.clamp(math.floor((near - 1) / 2), 9, 15)
			end
			local zone = Ui.group(group, x - reach, y - reach, reach * 2 + 1, reach * 2 + 1, "Hit_" .. p.id)
			zone.ZIndex = 7
			local zh = Ui.hit(zone)
			zh.Activated:Connect(function()
				picked = p.id
				view.refresh()
			end)
			hover(zh)
			if rect then
				local more = if Stage.touchLike() then 3 else 0 -- (이름표 14점 — 손가락이면 위아래 3점씩 넓게)
				local zone2 = Ui.group(group, rect.x, rect.y - more, rect.w, rect.h + more * 2, "HitName_" .. p.id)
				zone2.ZIndex = 6
				local zh2 = Ui.hit(zone2)
				zh2.Activated:Connect(function()
					picked = p.id
					view.refresh()
				end)
				hover(zh2)
			end
		end
		-- 파티원(2026-10-18 — 메이플처럼): 이 지역에 있는 파티원마다 그 장소의 표시 왼쪽 아래에 작은 금빛 점(나란히 — 파티는 넷까지)
		local count = {}
		for _, m in MapWindow.partyOf(ctx) do
			local pr, pn = WM.nodeOf(m.scene)
			local at = if pr == rid and pn then A.at[pn] else nil
			if at then
				count[pn] = (count[pn] or 0) + 1
				dot(group, at[1] - 7 - (count[pn] - 1) * 5, at[2] + 7, 2, C.gold, "Party")
			end
		end
		-- 오른쪽 글 칸: 고른 곳(없으면 내가 있는 곳 — 다른 지역을 보는 중이면 그 지역의 첫 장소)
		showSide(picked or mine or region.nodes[1].id)
		goalTitle:set(if card then titleShown(card) else "지금 가야 할 곳이 없다")
		goalTitle:color(if card then C.gold else C.off)
		route:set(routeShown(card))
	end

	-- 내 상태가 올 때마다 불린다(사냥 중에는 자주) — 그림에 드러나는 것이 바뀌었을 때만 다시 그린다
	local last = ""
	function view.refresh()
		local me = ctx.me()
		local level = if me then me.level else 1
		local parts = { rid, tostring(picked), tostring(ctx.scene()), tostring(level), tostring(worldOn), tostring(pickedRegion) }
		local marks = WM.marks(rid, ctx.quests() or {}, level)
		for _, n in WM.region(rid).nodes do
			table.insert(parts, marks[n.id] or "-")
		end
		local card = WM.goalCard(ctx.quests() or {}, level, ctx.scene(), if ctx.navi then ctx.navi() else nil, if ctx.daily then ctx.daily() else nil)
		table.insert(parts, if card then card.title .. card.text else "")
		table.insert(parts, tostring(if ctx.navi then ctx.navi() else nil)) -- navi on/off redraws (2026-11-19)
		for _, m in MapWindow.partyOf(ctx) do
			table.insert(parts, tostring(m.scene)) -- 파티원이 옮기면 다시 그린다
		end
		local sig = table.concat(parts, "|")
		if sig ~= last then
			last = sig
			view.draw()
		end
	end

	function view.destroy()
		if layer then
			layer:Destroy()
			layer = nil
		end
	end
	return view
end

return MapWindow
