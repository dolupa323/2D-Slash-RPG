-- 장면 한 개를 그린다 — 하늘색, 멀리서 덜 따라오는 배경 층, 뒤에 놓인 것, 바닥, 주민, (졸개 · 주인공 자리).
--  맵에 놓는 물건은 모두 캐릭터 뒤다(앞에 놓는 것은 캐릭터를 가린다 — 사용자 2026-10-08. 장면 자료의 front는 늘 비어 있다).
--  장면의 갈래: 보통 맵(땅의 윗면이 늘 화면의 같은 높이) · tall(층이 있는 마을 — 카메라가 선 층을 따라 위아래로도 움직인다) · indoor(건물의 실내 — 한 화면, 방 그림 한 장).
--  자료는 shared/lune/data/scenes.generated.luau(공방에서 내보낸 그대로). 좌표는 도트. 놓인 것과 주민은 발밑 가운데가 (x, y)다.
--  이름표는 메이플처럼 발밑에 단다(주민 · 사람 · 몬스터). 그 자리를 내려고 땅의 윗면이 화면의 Kit.GROUND(150) 높이에 오게 장면을 올려 그린다.
--  이름표 · 문 위의 글은 글씨의 층(화면 틀의 고운 격자 — overlay.luau)에 그리고, 화면마다 제 자리(게임 세계의 도트)를 따라가게 한다. 머리 위의 퀘스트 표시(! · ?)는 게임 세계의 그림이다.
--  이름표 · 문 위의 글은 글씨의 층(화면 틀의 고운 격자 — overlay.luau)에 그리고, 화면마다 제 자리(게임 세계의 도트)를 따라가게 한다. 머리 위의 퀘스트 표시(! · ?)는 게임 세계의 그림이다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local G = require(lune.config.game)
local ASSETS = require(lune.data["assets.generated"])
local UI = require(lune.data["ui.generated"])
local SCENES = require(lune.data["scenes.generated"])
local PORTAL = require(lune.data["portal.generated"]) -- 간이 포탈(사냥터의 끝에서 끝)의 그림 · near
local BEAM = PORTAL.beam -- 다른 맵 · 건물로 가는 문의 그림(솟아오르는 옅은 빛 — 2026-12-29 S895)
local Pick = require(lune.ui.pick) -- ↑가 닿는 거리 · 겹칠 때 가장 가까운 것(2026-12-01)
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite) -- (한 점 = 정수 화소로 맞추는 배율 sizeOn — 주민: 2026-12-25 S855)
local Canvas = require(script.Parent.canvas)
local Kit = require(script.Parent.ui.kit)
local Event = require(ReplicatedStorage.shared.lune.sim.event) -- 기간 이벤트의 주민(2026-10-29)
local Ui = require(script.Parent.ui.ui)
local Overlay = require(script.Parent.overlay)
local Layout = require(lune.ui.layout) -- 이름표 한 줄의 높이(랭킹 석상의 tagRow — 2026-11-03)
local SKY_TOP = require(script.Parent.skyTop) -- 배경 겹 그림의 맨 윗줄 색(tools/make_sky_top.py — 층이 없는 맵에서 카메라가 위로 따라갈 때 · 2026-12-14 S747)

local C = Ui.COLOR

local SceneView = {}
SceneView.__index = SceneView
SceneView.TAG_DOWN = 4 -- 이름표: 발밑에서 이만큼 아래(화면 틀의 점)
-- 주민 머리 위의 퀘스트 표시: "!" 받을 수 있는 퀘스트가 있다 · "?" 다 해서 돌려줄 퀘스트가 있다 — 글자 그대로의 작은 표시(게임 세계의 굵은 도트).
--  사용자 2026-10-07: "퀘스트가 있는건 표시가 받을수있는퀘스트는 ! , 완료된퀘스트는 ? 표시였는데 왜 갑자기 전구모양이 생긴건지" → 전구 · 책 그림을 걷어 내고 되돌렸다.
--  부품 이름과 띄우는 높이는 공방에서 온다(data/ui.generated.luau의 questMark — 공방 시험 탭에서 먼저 보고 정한 것. "크기 너무 큽니다" → 피해 숫자만 한 점 글자).
SceneView.MARK = { ["!"] = UI.questMark.new, ["?"] = UI.questMark.done, ["!!"] = UI.questMark.big, ["M!"] = UI.questMark.main, ["M?"] = UI.questMark.mainDone, ["D!"] = UI.questMark.daily, ["D?"] = UI.questMark.dailyDone } -- D! · D? = 기도 탑의 초록 표시(2026-10-25) -- !! = 크고 주황색인 「!」(중요한 퀘스트 — 던전의 문 2026-10-21) · M! · M? = 메인 퀘스트(금빛 초승달 — 2026-10-24)
local MARK_RANK = { ["M?"] = 5, ["?"] = 4, ["D?"] = 4, ["!!"] = 3, ["M!"] = 2, ["!"] = 1, ["D!"] = 1 } -- 문 위에는 그 안의 주민들 가운데 앞서는 것 하나
SceneView.MARK_UP = UI.questMark.up
-- 주민 그림 한 장(2026-12-25 S855 — 사용자 "npc들  게임에있는 전부다 왜 외곽선 다찌그러지냐? 모자이크된거처럼 … 선이 명확해야지"):
--  그림판의 한 칸(48 x 42)을 npcDraw(39 x 34 = 한 점이 세계의 0.81점)로 줄여 그렸더니 한 점이 720p 창에서 2.4화소 · 1080p에서 4.06화소라, 2 · 3화소(4 · 5화소)짜리 줄이 섞여 외곽선 · 눈이 찌그러졌다.
--  이제 펫처럼 한 점을 정수 화소로 맞춘다(Sprite.sizeOn: 720p 2화소 · 1080p 4화소 · 1440p 5화소). 소수 크기는 UDim2가 버리므로(38.4 → 38 — 스튜디오에서 잼) 크기는 칸 그대로 두고 UIScale로 줄인다.
--  기준점 = 발밑 가운데(자리는 세계의 점 그대로라 늘 정수 화소). npc = { label, nw, nh, dw, dh(지금 그려지는 크기 — 세계의 점), draw }
function SceneView.npcFit(npc)
	if npc.fitAt == Stage.scale then
		return
	end
	npc.fitAt = Stage.scale
	local k = Sprite.sizeOn(npc.draw / npc.nw)
	npc.dw, npc.dh = npc.nw * k, npc.nh * k
	npc.fit.Scale = k
end
function SceneView.npcImage(parent: Instance, name: string, image: string, nw: number, nh: number, drawW: number)
	local label = Stage.image(parent, name, image, nw, nh)
	label.AnchorPoint = Vector2.new(0.5, 1)
	local fit = Instance.new("UIScale")
	fit.Name = "Fit"
	fit.Parent = label
	local npc = { label = label, fit = fit, nw = nw, nh = nh, dw = drawW, dh = nh, draw = drawW }
	SceneView.npcFit(npc)
	return npc
end
SceneView.DOOR_MARK_UP = 9 -- 문 위의 퀘스트 표시: 문의 이름표(글씨 한 줄) 위로 이만큼(게임의 도트)
-- 주민의 눈 깜박임(2026-11-21): 서 있는 주민은 every초마다 len초 눈을 감는다 · 사람마다 step초씩 어긋난다(i = 그 장면에서 몇 번째 주민인가, 0부터) — 공방 시험 탭(luneTab.js)과 같은 셈
SceneView.BLINK = { every = 4.3, len = 0.13, step = 1.7 }
function SceneView.npcBlinkAt(clock: number, i: number): boolean
	return (clock + i * SceneView.BLINK.step) % SceneView.BLINK.every < SceneView.BLINK.len
end

local function round(v: number): number
	return math.floor(v + 0.5)
end

local function hexColor(hex: string): Color3
	return Color3.fromRGB(tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16))
end

-- view = 게임 세계의 층 · tagLayer = 이름표의 층(화면 틀 — overlay)
function SceneView.new(view: Frame, key: string, scene, tagLayer: Frame)
	local self = setmetatable({}, SceneView)
	self.key = key
	self.scene = scene
	self.width = scene.w * G.TILE
	self.height = scene.h * G.TILE
	view.BackgroundColor3 = hexColor(scene.sky)

	local root = Stage.group(view, "Scene_" .. key, 1)
	self.root = root

	-- 배경 층: 그림을 가로로 이어 붙여 화면을 채운다(멀수록 덜 따라온다)
	self.layers = {}
	for i, l in scene.layers do
		local holder = Stage.group(root, "Layer" .. i, i)
		local copies = math.ceil(G.VIEW_W / l.w) + 1
		local labels = {}
		for c = 1, copies do
			labels[c] = Stage.image(holder, "Tile" .. c, ASSETS[l.img] or "", l.w, l.h)
		end
		self.layers[i] = { def = l, labels = labels }
	end
	-- 층이 없는 맵에서 카메라가 위로 따라가면(update의 lift — 2026-12-14 S747) 가장 위 배경 겹의 윗변 위가 드러난다: 그 자리를 그 그림 맨 윗줄의 색으로 채운다
	--  (맵의 하늘 색 scene.sky는 대부분 기본값이라 그림과 다르다). 같은 높이의 겹이 여럿이면 앞의 것부터 — 윗줄이 비어 있는 그림은 색이 없다(뒤의 것 · 없으면 하늘 색).
	--  올라가지 않은 때는 숨긴다 — 평소 화면은 전과 같다
	if not scene.tall and #scene.layers > 0 then
		local topY = math.huge
		for _, l in scene.layers do
			topY = math.min(topY, l.y)
		end
		local color = scene.sky
		for i = #scene.layers, 1, -1 do
			local l = scene.layers[i]
			if l.y == topY and SKY_TOP[l.img] then
				color = SKY_TOP[l.img]
				break
			end
		end
		self.topFill = Kit.box(root, 0, 0, G.VIEW_W, G.VIEW_H, hexColor(color))
		self.topFill.Name = "TopFill"
		self.topFill.ZIndex = 0
		self.topFill.Visible = false
	end

	-- 맵 틀: 카메라만큼 통째로 민다
	local world = Stage.group(root, "World", 10)
	world.Size = UDim2.fromOffset(self.width, self.height)
	self.world = world
	local back = Stage.group(world, "Back", 10)
	-- 의자 이펙트의 뒤 겹(2026-12-29 S903): 발판 · 포탈 앞, 주민 · 몬스터 뒤(스킬의 뒤 이펙트와 같은 자리) — 전에는 캐릭터의 층에 있어 곁의 주민을 덮었다
	self.chairLayer = Stage.group(world, "ChairBack", 24)
	--  천문대의 밤하늘(ChairSky 9): 먼 배경 바로 앞 · 건물과 발판의 뒤. 마을의 큰 나무처럼 배경 노릇을 하는 아주 넓은 소품(목록의 맨 앞에 이어진 것만 — 그리는 차례는 그대로)은 그보다도 뒤(Far 8)
	local far = Stage.group(world, "Far", 8)
	self.skyLayer = Stage.group(world, "ChairSky", 9)
	local ground = Stage.group(world, "Ground", 20)
	self.portalLayer = Stage.group(world, "Portals", 22) -- 포탈의 그림(땅 위 · 주민과 캐릭터 뒤)
	self.npcLayer = Stage.group(world, "Npcs", 30)
	self.graveLayer = Stage.group(world, "Graves", 35) -- 쓰러진 사람의 비석(졸개 · 캐릭터보다 뒤 — 놓인 것이 캐릭터를 가리지 않는다)
	self.mobLayer = Stage.group(world, "Mobs", 40)
	self.heroLayer = Stage.group(world, "Heroes", 50)
	self.fxLayer = Stage.group(world, "Fx", 55)
	-- 이펙트의 점 그림판(client/lune/canvas.luau): 뒤의 것은 땅과 주민 사이 · 앞의 것은 캐릭터 위 — 시험 탭이 그리는 차례와 같다
	--  맨 위의 것(fxTop · 75)은 아래 Top(이름표 · 피해 숫자 · 70)보다도 위 — 무니의 달 수정(2026-12-07 S665 사용자 "무니 수정이 제일 먼저보여야해")
	self.fxBack, self.fxFront, self.fxTop = Canvas.attach(world, 25, 56, 75)
	self.shakeX, self.shakeY = 0, 0 -- 화면 흔들림(cast.luau가 장마다 넣는다)
	local front = Stage.group(world, "Front", 60)
	self.topLayer = Stage.group(world, "Top", 70) -- 이름표 · 피해 숫자처럼 모든 것 위에 뜨는 것

	local FAR_W = 200 -- 이보다 넓은 소품 = 배경(점)
	local function put(holder: Frame, list)
		local sheet = ASSETS[scene.props] or ""
		local lead = holder == back
		for i, p in list do
			local r = scene.rects[p.id]
			lead = lead and r ~= nil and r.w > FAR_W
			if r then
				local label = Stage.image(if lead then far else holder, p.id .. i, sheet, r.w, r.h)
				label.ImageRectOffset = Vector2.new(r.x, r.y)
				label.ImageRectSize = Vector2.new(r.w, r.h)
				label.Position = UDim2.fromOffset(round(p.x - r.w / 2), p.y - r.h)
			end
		end
	end
	put(back, scene.back)
	put(front, scene.front)
	-- 사다리(2026-10-16 밤 — scene.ladders: x · top · bottom 도트): 16점 한 칸을 세로로 쌓는다(땅 앞 · 문 · 주민 · 캐릭터 뒤). 꼭대기는 발판 위로 반 칸 솟는다
	local ladderLayer = Stage.group(world, "Ladders", 21)
	for i, l in scene.ladders or {} do
		local top = l.top - 8
		for k = 0, math.ceil((l.bottom - top) / 16) - 1 do
			local h = math.min(16, l.bottom - top - k * 16)
			local piece = Stage.image(ladderLayer, ("Ladder%d_%d"):format(i, k), ASSETS[scene.ladderImg] or "", 16, h)
			piece.ImageRectSize = Vector2.new(16, h)
			piece.Position = UDim2.fromOffset(round(l.x - 8), top + k * 16)
		end
	end

	for i, g in scene.ground do
		local label = Stage.image(ground, "Ground" .. i, ASSETS[g.img] or "", g.w, g.h)
		label.Position = UDim2.fromOffset(g.x, 0)
	end
	-- 장면을 올려 그려서 화면 아래에 남는 데는 땅속 색으로 메운다
	local deep = Kit.box(ground, 0, self.height, self.width, G.VIEW_H, hexColor(scene.deep or scene.sky))
	deep.Name = "Deep"

	-- 주민: 그림판의 가로 칸 = 누구, 세로 칸 = 서 있는 동작 두 장
	self.npcs = {}
	if scene.npcs then
		local nw, nh = scene.npcCell[1], scene.npcCell[2]
		-- 2026-11-23: the villagers are drawn smaller than their sheet cell (scene.npcDraw = cell x 2/3 - same art at hero size); the sheet rect stays nw x nh
		local dw, dh = nw, nh
		if scene.npcDraw then
			dw, dh = scene.npcDraw[1], scene.npcDraw[2]
		end
		for _, n in scene.npcs do
			-- 기간 이벤트의 주민(n.event — 할로윈의 호박 마녀 · 2026-10-29)은 그 기간에만 세운다(sim/event.luau). 장면에 들어설 때 본다
			if Event.npcOn(n) then
				local npc = SceneView.npcImage(self.npcLayer, n.id, ASSETS[n.sheet or scene.npcSheet] or "", nw, nh, dw) -- (n.sheet = 둘째 장의 주민 — 그림판이 1024를 넘어 두 장으로: 2026-12-24)
				npc.label.Position = UDim2.fromOffset(round(n.x), n.y)
				npc.label.Visible = not n.stone -- 비석(명예의 전당): 방 그림에 그려져 있다 — 이름표와 말만 있다
				npc.def, npc.shown, npc.drawH = n, "", dh
				table.insert(self.npcs, npc)
			end
		end
	end

	-- 이름표: 주민의 발밑에 구실과 이름(노랑), 문 위에 어디로 가는지(민트). 자리는 update가 화면마다 잡는다
	self.tags = {} -- { label, wx, wy(게임 세계의 자리), dy(거기서 화면 틀의 점으로 얼마나 아래), portal(문의 이름표면 그 문) }
	self.tagOut = {} -- tagList가 돌려주는 표(장마다 다시 채운다)
	self.tagRects = {} -- 주민 · 문의 이름표들의 자리 { x, y, w }(화면 틀의 점)
	local function tag(text: string, wx: number, wy: number, dy: number, color: Color3, portal: any?)
		local up = if not portal and string.sub(text, 1, #"↑") == "↑" then text else nil -- (고치기 전의 글 — relabelUp: 2027-01-02 S949)
		if string.sub(text, 1, #"↑") == "↑" then
			text = require(script.Parent.input).upFix(text) -- (「↑ 불꽃 쏘기」 축포 상자: WASD 타입이면 W — 2026-12-03 점검)
		end
		local label = Ui.tag(tagLayer, text, color, 260)
		table.insert(self.tags, { label = label, wx = wx, wy = wy, dy = dy, portal = portal, up = up })
		return label
	end
	for _, npc in self.npcs do
		local n = npc.def
		-- tagRow = 이름표를 몇 줄 아래로(마을의 랭킹 석상 2위 — 곁의 1위와 30점 떨어져 이름표가 겹치면 하나가 숨는다 · 2026-11-03)
		-- 구실(role)이 비면 이름만(석상이 될 뻔한 돌 「찌그러진 돌」 — 2026-11-07)
		npc.tag = tag(if typeof(n.role) == "string" and n.role ~= "" then ("%s %s"):format(n.role, n.name) else n.name, n.x, n.y, SceneView.TAG_DOWN + (if typeof(n.tagRow) == "number" then n.tagRow * Layout.TAG.h else 0), C.gold)
		npc.tagRec = self.tags[#self.tags] -- (오가는 주민의 이름표는 update가 따라 옮긴다 — 2026-11-10)
		-- 퀘스트 표시: 머리 위의 ! (받을 수 있다) · ? (돌려줄 수 있다) — 게임 세계의 그림(굵은 도트)
		npc.mark = Kit.part(self.topLayer, SceneView.MARK["!"], 0, 0) -- 자리는 update가 잡는다(! 와 ? 의 폭이 다르다)
		npc.mark.Visible = false
		npc.mark.Name = "Mark_" .. n.id
		npc.mark.ZIndex = 6
	end
	-- 문 위의 퀘스트 표시: 그 문 안(건물의 실내)에 있는 주민에게 받을 · 돌려줄 퀘스트가 있으면 문 위에 ! · ? 를 띄운다 — 주민이 건물 안에 있어 밖에서는 머리 위의 표시가 보이지 않는다
	--  포탈: 모든 문 · 건물 입구에 같은 그림(바닥에서 솟아오르는 옅은 빛 — 2026-12-29 S895. 그 전에는 빛의 타원 안에서 소용돌이가 돌았다)이 놓인다 — 글씨가 아니라 이 그림이 포탈임을 알려 준다(사용자 2026-10-10).
	--   어디로 가는지의 글(↑ 마을 어귀로)은 그 앞에 섰을 때만 보인다(tagList)
	self.doorMarks = {}
	self.portals = {}
	for i, p in scene.portals do
		local sc = p.scale or 1 -- 큰 문(던전의 문 — 2026-10-21)은 빛을 크게 · 계단 위로(lift점)
		local gw, gh = round(BEAM.w * sc), round(BEAM.h * sc)
		local glow = Stage.image(self.portalLayer, "Portal_" .. tostring(p.id or p.to), ASSETS[BEAM.img] or "", gw, gh) -- 이름표(id)가 없는 문도 있다(새로 지은 맵의 문 — 가는 곳으로 부른다)
		glow.ImageRectSize = Vector2.new(BEAM.w, BEAM.h)
		glow.Position = UDim2.fromOffset(round(p.x - gw / 2), p.y - round(BEAM.foot * sc) - (p.lift or 0)) -- 땅 줄이 문의 발밑에(그 아래 몇 점은 땅에 번진 빛)
		self.portals[i] = { label = glow, art = BEAM, phase = i * 0.37, frame = -1, def = p, open = true } -- open = 지나갈 수 있는가(그 퀘스트를 받아야 열리는 문 — setPortals)
		tag(require(script.Parent.input).upLead(p.label), p.x, p.y - math.max(p.h or 60, PORTAL.h), -(Ui.TAG_H + 2), C.accent, p) -- (「위」 글쇠 — 방향키 타입 ↑ · WASD 타입 W: 2026-11-24 저녁)
		local dest = SCENES.scenes[p.to]
		if dest and dest.indoor and dest.npcs then
			local ids = {}
			for _, n in dest.npcs do
				table.insert(ids, n.id)
			end
			local mark = Kit.part(self.topLayer, SceneView.MARK["!"], 0, 0)
			mark.Visible = false
			mark.Name = "DoorMark_" .. p.to
			mark.ZIndex = 6
			table.insert(self.doorMarks, { portal = p, ids = ids, mark = mark })
		end
	end

	-- 간이 포탈(2026-10-15 — 사용자: "사냥터 안에서 끝에서 끝으로 이동하는 간이 포탈 거의 투명하게"): 빛의 타원을 거의 투명하게 · 앞에 서면 「↑ 오른쪽 끝으로」.
	--  다른 맵으로 가는 문(scene.portals)과 따로다(scene.warps — 공방 maps.js의 warpsFor). 그림은 문과 함께 돌린다(self.portals에 warp = true로 넣는다)
	for i, w in scene.warps or {} do
		local glow = Stage.image(self.portalLayer, "Warp_" .. w.id, ASSETS[PORTAL.img] or "", PORTAL.w, PORTAL.h)
		glow.ImageRectSize = Vector2.new(PORTAL.w, PORTAL.h)
		glow.ImageTransparency = 1 - (scene.warpAlpha or 0.28)
		glow.Position = UDim2.fromOffset(round(w.x - PORTAL.w / 2), w.y - PORTAL.h)
		table.insert(self.portals, { label = glow, art = PORTAL, phase = i * 0.5, frame = -1, def = w, open = true, warp = true })
		tag(require(script.Parent.input).upLead(w.label), w.x, w.y - PORTAL.h, -(Ui.TAG_H + 2), C.accent, w)
	end

	self.camX, self.camY = 0, 0
	self.camYf = nil -- 세로 카메라(소수까지) — 첫 update에서 주인공 자리로 잡는다
	self.lastClock = nil
	return self
end

-- 주인공 자리로 카메라를 맞추고(맵 끝에서 멈춘다), 배경 층과 주민을 고친다.
--  보통 맵: 세로는 따라가지 않는다 — 땅의 윗면이 늘 화면의 같은 높이(Kit.GROUND)에 온다. 뛸 때마다 화면이 출렁이지 않는다.
--  층이 있는 맵(scene.tall): 선 층의 발밑이 화면의 Kit.GROUND에 오게 부드럽게 따라간다 — 땅을 딛고 있을 때의 높이만 따르고(뛸 때마다 출렁이지 않게),
--   화면 밖으로 나가려 하면 바로 따라간다. 공방 시험 탭(luneTab.js의 followCam)과 같은 식이다.
-- camOverride = 장면(퀘스트 연출 — cineView.luau)이 카메라를 옮겨 둔 가로 자리(없으면 캐릭터) · npcOver = 장면이 옮긴 주민 { [id] = { x, dir, hidden, walk } }
-- 가로: 늘 캐릭터를 그대로 따라가되, 한 번에 크게 옮겨지면(순간이동 — 리븐의 섬영 · 무영 섬 …) 그 사이만 부드럽게 따라붙는다
--  (2026-10-31 사용자 "캐릭터가 순간적으로 이동할때도 이동하는건 보여주되, 카메라가 동일속도로 정확하게 따라갈 필요는없어" — 전에는 순간이동마다 화면이 툭툭 끊겨 흔들리는 것처럼 보였다).
--  CAM_JUMP도트보다 벌어지면 따라붙기 시작해 초당 CAM_RATE의 빠르기로 좁힌다 · 캐릭터는 화면 끝에서 CAM_EDGE도트 안으로는 늘 들어온다 · 400도트 넘게(장면 · 문)는 곧바로. 숫자는 제가 정한 것
local CAM_JUMP, CAM_RATE, CAM_EDGE = 24, 12, 28
-- 층이 없는 맵의 세로(2026-12-14 S747 — 사용자 "따라가는게맞아"): 평소에는 따라가지 않는다. 영웅의 발밑이 화면 위끝에서 CAM_TOP점 안으로 들어오면
--  (높은 발판에서 2단 점프 — 전에는 맵 60곳 넘게에서 0.2 ~ 1.2초 화면 위로 나가 보이지 않았다) 그만큼만 위로 따라가고, 내려오면 제자리로 돌아온다.
--  CAM_TOP = 층이 있는 맵의 공중 여유와 같은 48점 · 따라가는 빠르기도 같다(오를 때 14 · 돌아올 때 7) · 늦어도 발밑은 CAM_TOP_HARD점 아래(머리가 화면 안 — 머리 위 글이 46점).
--  장면(camOverride — 퀘스트 연출)에서는 따라가지 않는다. 숫자는 제가 정한 것
local CAM_TOP, CAM_TOP_HARD = 48, 40
-- 나는 탈것(2026-12-20 S810 — 사용자 「날때 카메라 이동 이상하고」):
--  seatUp = 탄 영웅이 몸의 기준점보다 높이 앉은 점(달빛 그리폰 34 — ride.generated seat.dy) → 위의 여유(CAM_TOP · CAM_TOP_HARD · 층이 있는 맵의 48)에 더한다.
--   전에는 걷는 영웅의 여유만 봐서, 그리폰을 타고 오르면 탄 사람의 머리(발 위 약 80점)가 화면 위로 26점쯤 잘린 채 따라갔다.
--  flying = 날고 있는 동안(physics body.flying): 층이 있는 맵에서는 땅을 걸을 때처럼 발을 화면의 같은 줄(Kit.GROUND)에 두고 늘 부드럽게(7) 따라간다.
--   전에는 위 48 · 아래 36점 안에서는 카메라가 서 있다가, 넘으면 14로 몰아 따라갔다(오르내릴 때마다 멈췄다 밀렸다). 숫자는 제가 정한 것
function SceneView:update(heroX: number, heroY: number, clock: number, grounded: boolean?, lookUp: boolean?, flying: boolean?, seatUp: number?)
	local up = math.max(0, seatUp or 0)
	local want = self.camOverride or (heroX + (self.camLead or 0)) -- camLead = 달리는 쪽으로 앞당김(루돌프 레이싱 — raceView.luau가 부드럽게 바꾼다 · 2026-12-08 S680)
	local cdt = if self.camClock then math.clamp(clock - self.camClock, 0, 0.1) else 0
	self.camClock = clock
	if not self.camXf or math.abs(want - self.camXf) > 400 or self.camOverride then
		self.camXf, self.camLag = want, false
	elseif self.camLag or math.abs(want - self.camXf) > CAM_JUMP then
		self.camLag = true
		self.camXf += (want - self.camXf) * math.min(1, cdt * CAM_RATE)
		local lim = G.VIEW_W / 2 - CAM_EDGE
		self.camXf = math.clamp(self.camXf, want - lim, want + lim)
		if math.abs(want - self.camXf) < 1.5 then
			self.camXf, self.camLag = want, false
		end
	else
		self.camXf = want
	end
	local cx = round(math.clamp(self.camXf - G.VIEW_W / 2, 0, math.max(0, self.width - G.VIEW_W)))
	local cy = G.GROUND_Y - Kit.GROUND - (self.scene.camUp or 0) -- camUp = 그 맵의 카메라를 아래로(2026-11-06 끓는 분화구 속 — 커진 용암 거인이 머리까지 보이게 · 공방 maps.js)
	local cy0, lift = cy, 0 -- 층이 없는 맵: cy0 = 늘 그 자리 · lift = 위로 따라간 점(위의 CAM_TOP)
	if not self.scene.tall then
		local want = if self.camOverride then 0 else math.max(0, cy0 + CAM_TOP + up - heroY)
		local f = self.liftF or 0
		f += (want - f) * math.min(1, cdt * (if want > f then 14 else 7))
		if not self.camOverride then
			f = math.max(f, cy0 + CAM_TOP_HARD + up - heroY)
		end
		if want == 0 and f < 0.5 then
			f = 0
		end
		self.liftF = f
		lift = round(f)
		cy = cy0 - lift
	end
	if self.scene.tall then
		local top = math.max(0, self.height - Kit.GROUND - (G.GROUND_Y - Kit.GROUND)) -- 카메라가 내려갈 수 있는 끝
		local dt = if self.lastClock then math.clamp(clock - self.lastClock, 0, 0.1) else 0
		self.lastClock = clock
		if not self.camYf then
			self.camYf = math.clamp(heroY - Kit.GROUND, 0, top)
		end
		local want = self.camYf
		if grounded or flying then
			want = heroY - Kit.GROUND -- (날고 있어도 — S810)
		elseif lookUp then
			want = heroY - (G.VIEW_H - 64) -- 바람 기둥을 타고 오르는 중(2026-12-09 S698): 발밑을 화면 아래 64점에 — 오를 데(위)를 넓게 본다
		elseif heroY - self.camYf > G.VIEW_H - 36 then
			want = heroY - (G.VIEW_H - 36)
		elseif heroY - self.camYf < 48 + up then
			want = heroY - 48 - up
		end
		want = math.clamp(want, 0, top)
		self.camYf += (want - self.camYf) * math.min(1, dt * (if grounded or flying then 7 else 14))
		cy = round(self.camYf)
	end
	self.camX, self.camY = cx, cy
	self.heroX, self.heroY = heroX, heroY
	-- 포탈의 그림을 돌린다
	for _, pt in self.portals do
		local art = pt.art
		local frame = math.floor((clock + pt.phase) * art.fps) % art.frames
		if frame ~= pt.frame then
			pt.frame = frame
			pt.label.ImageRectOffset = Vector2.new(frame * art.w, 0)
		end
	end
	self.world.Position = UDim2.fromOffset(-cx + self.shakeX, -cy + self.shakeY)
	Overlay.setCamera(cx, cy)
	for i, t in self.tags do
		local left, top = Overlay.x(t.wx) - math.floor(t.label.Width / 2), Overlay.y(t.wy) + t.dy
		t.label.Frame.Position = UDim2.fromOffset(left, top)
		local r = self.tagRects[i]
		if not r then
			r = {}
			self.tagRects[i] = r
		end
		r.x, r.y, r.w = left, top, t.label.Width
	end

	local minTop = math.huge
	for _, layer in self.layers do
		local l = layer.def
		-- f 2 = 맵과 똑같이 움직이는 벽(망루 · 종탑의 안 — 세로로 쌓인 벽 / 회랑 — 가로로 이어 붙는 벽): 카메라와 1:1로 민다
		local lock = l.f >= 2
		local ox = if lock then -(cx % l.w) else -(round(cx * l.f) % l.w)
		if l.d then
			ox = -((round(cx * l.f) - math.floor(clock * l.d)) % l.w) -- 흘러가는 겹(배의 갑판 뒤의 바다 — d = 1초에 미는 점, 음수면 왼쪽으로 · 2026-10-16)
		end
		-- 층이 있는 맵 · 실내는 공방 시험 탭의 식 그대로(멀수록 세로로도 덜 따라온다 — 실내의 방 그림은 f = 0이라 화면에 붙어 있다)
		--  층이 없는 맵이 위로 따라간 동안(lift)은 배경도 맵과 함께 그만큼 내린다(땅과 배경 사이가 벌어지지 않게 — 실내도)
		local oy = if lock then l.y - cy elseif self.scene.tall or self.scene.indoor then round(l.y - (if self.scene.tall then cy else cy0) * l.f * 0.5) + lift else l.y - cy
		minTop = math.min(minTop, oy)
		for c, label in layer.labels do
			label.Position = UDim2.fromOffset(ox + (c - 1) * l.w, oy)
		end
	end
	local fill = self.topFill
	if fill then
		fill.Visible = lift > 0 and minTop > 0
		if fill.Visible then
			fill.Position = UDim2.fromOffset(0, minTop - G.VIEW_H)
		end
	end

	-- 주민: 가까이 오면 주인공 쪽을 본다(그림은 오른쪽을 본다)
	for i, npc in self.npcs do
		local n = npc.def
		local o = self.npcOver and self.npcOver[n.id]
		local dir = n.dir
		-- 방 안을 오가는 주민(roam = { a, b, speed } — 2026-11-10 사용자 "뛰어노는아이 지윤 … 집안에서 계속돌아다니게해주고"): a ~ b점을 speed점/초로 쉬지 않고 오간다 · 가는 쪽을 본다 · 두 장을 빨리 돌린다(뛰는 모습)
		--  자리(n.x)를 그대로 옮겨 둔다 — 말 걸기(npcNear) · 혼잣말 말풍선 · 이름표 · 퀘스트 표시가 그 자리를 따른다(서버는 이 주민의 자리를 쓰지 않는다: 말만 하는 주민)
		local roaming = n.roam ~= nil and not (o and o.x)
		if roaming then
			local R = n.roam
			local L = math.max(1, R.b - R.a)
			local s = (clock * R.speed) % (2 * L)
			n.x = R.a + (if s < L then s else 2 * L - s)
			dir = if s < L then 1 else -1
			if npc.tagRec then
				npc.tagRec.wx = n.x
			end
		elseif o and o.dir then
			dir = o.dir
		elseif math.abs(n.x - heroX) < 70 and heroX ~= n.x then
			dir = if heroX > n.x then 1 else -1
		end
		-- 장면이 옮긴 주민: 그 자리에(걷는 동안은 두 장을 빨리 돌린다) · 숨긴 주민은 보이지 않는다. 장면이 끝나면 제자리로
		local nx = if o and o.x then o.x else n.x
		if npc.atX ~= nx then
			npc.atX = nx
			npc.label.Position = UDim2.fromOffset(round(nx), n.y)
		end
		SceneView.npcFit(npc) -- (창 크기가 바뀌었으면 다시 맞춘다)
		npc.label.Visible = not n.stone and not (o and o.hidden)
		local frame = math.floor(clock * (if (o and o.walk) or roaming then 8 else 1.6) + (i - 1) * 0.4) % 2
		-- 눈 깜박임(2026-11-21): 감은 장은 그림판의 아래 절반(장면 자료의 npcBlink = 그 y) · 걷는 동안은 깜박이지 않는다
		local blinkY = self.scene.npcBlink
		local blink = blinkY ~= nil and not ((o and o.walk) or roaming) and SceneView.npcBlinkAt(clock, i - 1)
		local key = dir .. ":" .. frame .. (if blink then "b" else "")
		if npc.shown ~= key then
			npc.shown = key
			local cols = self.scene.npcCols or 999 -- 그림판을 cols칸마다 접었다(2026-10-16) — 줄마다 서 있는 동작 2장
			local x, y = (n.cell % cols) * npc.nw, (n.cell // cols * 2 + frame) * npc.nh + (if blink then blinkY else 0)
			if dir >= 0 then
				npc.label.ImageRectOffset = Vector2.new(x, y)
				npc.label.ImageRectSize = Vector2.new(npc.nw, npc.nh)
			else
				npc.label.ImageRectOffset = Vector2.new(x + npc.nw, y)
				npc.label.ImageRectSize = Vector2.new(-npc.nw, npc.nh)
			end
		end
		-- 퀘스트 표시는 천천히 위아래로 떠 있다
		if o and o.hidden then
			npc.mark.Visible = false -- 장면이 숨긴 주민: 표시만 허공에 남지 않게(2026-12-26 S864)
		elseif npc.markText and not npc.mark.Visible and n.id ~= self.talking then
			npc.mark.Visible = true
		end
		if npc.mark.Visible then
			local mw, mh = npc.mark.Size.X.Offset, npc.mark.Size.Y.Offset
			npc.mark.Position = UDim2.fromOffset(round(nx - mw / 2), n.y - round(n.h * npc.dh / npc.drawH) - mh - SceneView.MARK_UP + (if math.floor(clock * 2 + i) % 2 == 0 then 0 else 1))
		end
	end
	-- 문 위의 퀘스트 표시: 문의 이름표 바로 위에서 같은 식으로 떠 있다
	for i, d in self.doorMarks do
		if d.mark.Visible then
			local p = d.portal
			local mw, mh = d.mark.Size.X.Offset, d.mark.Size.Y.Offset
			d.mark.Position = UDim2.fromOffset(round(p.x - mw / 2), p.y - (p.h or 60) - mh - SceneView.DOOR_MARK_UP + (if math.floor(clock * 2 + i) % 2 == 0 then 0 else 1))
		end
	end
end

-- 주민 · 문의 이름표들: { x(왼쪽), y(위), w, frame }(화면 틀의 점) — 자리는 update가 이미 잡았다. 겹칠 때 보일지는 boot가 정한다
--  문의 이름표(어디로 가는지)는 캐릭터가 그 문 앞에 섰을 때만 넣는다 — 멀리 있는 문의 글은 숨긴다
function SceneView:tagList()
	local out = self.tagOut
	table.clear(out)
	for i, r in self.tagRects do
		local t = self.tags[i]
		r.frame = t.label.Frame
		local p = t.portal
		if t.off or (p and (not self.portalLayer.Visible or not self:portalOpen(p) or self.upPick ~= p)) then -- (off = 아무도 서지 않은 랭킹 석상 자리의 이름표 — rankStatues.luau · 2026-12-19 S804j · ↑가 지금 잡을 문 · 간이 포탈일 때만 — boot가 upPick을 넣는다 · 2026-12-03 점검: 그 전에는 PORTAL.near 30 · 40점 안이면 떴다)
			r.frame.Visible = false
		else
			table.insert(out, r)
		end
	end
	return out
end

-- 그 퀘스트를 받아야 열리는 문(문의 need — 달의 사당 안의 「사당 지하」)을 열고 닫는다. openOf(문) → 지나갈 수 있는가.
--  닫힌 문은 포탈의 그림도 「↑ 어디로」도 없고, 앞에서 ↑를 눌러도 지나가지 못한다(서버도 같은 것을 본다 — world.luau의 onTravel)
function SceneView:setPortals(openOf: (any) -> boolean)
	for _, pt in self.portals do
		pt.open = pt.warp == true or openOf(pt.def) == true -- 간이 포탈은 늘 열려 있다
		pt.label.Visible = pt.open
	end
end
function SceneView:portalOpen(p: any): boolean
	for _, pt in self.portals do
		if pt.def == p then
			return pt.open
		end
	end
	return true
end

-- 주민 머리 위의 퀘스트 표시를 고친다. markOf(주민 id) → "!" · "?" · nil
function SceneView:setMarks(markOf: (string) -> string?)
	for _, npc in self.npcs do
		local mark = markOf(npc.def.id)
		npc.markText = mark
		Kit.setPart(npc.mark, if mark then SceneView.MARK[mark] else nil)
		if npc.def.id == self.talking then
			npc.mark.Visible = false
		end
	end
	-- 문 위: 그 안의 주민들 가운데 돌려줄 것("?")이 있으면 그것을, 아니면 받을 것("!")을 보인다
	for _, d in self.doorMarks do
		local best: string? = nil
		for _, id in d.ids do
			local mark = markOf(id)
			if mark and MARK_RANK[mark] and (best == nil or MARK_RANK[mark] > MARK_RANK[best]) then
				best = mark
			end
		end
		Kit.setPart(d.mark, if best then SceneView.MARK[best] else nil)
	end
end

-- 말풍선이 떠 있는 주민의 표시는 그동안 숨긴다(말풍선이 그 자리에 뜬다). npcId = nil이면 다시 보인다
function SceneView:setTalking(npcId: string?)
	self.talking = npcId
	for _, npc in self.npcs do
		Kit.setPart(npc.mark, if npc.markText and npc.def.id ~= npcId then SceneView.MARK[npc.markText] else nil)
	end
end

-- 주인공 가까이에 있는 주민(없으면 nil)
function SceneView:npcNear(x: number, y: number)
	local R = Pick.REACH.npc
	local best, bestD = nil, R.x
	for _, npc in self.npcs do
		local d = math.abs(npc.def.x - x)
		-- 명예의 전당의 비석(순위가 새겨진 면 face가 있는 것)만 말을 걸지 않는다(순위는 비석에 새겨져 있다 — hallStones.luau).
		--  2026-10-25 사용자 "일일기도탑 상호작용안되는데?": 전에는 그림 없는 자리(stone)를 모두 빼서 기도 탑 · 초승달 마을의 의뢰 게시판 · 사당 지하의 낡은 비석도 ↑가 듣지 않았다
		local carved = npc.def.stone and typeof(npc.def.face) == "table"
		-- 아무도 서지 않은 랭킹 석상 자리(vacant — rankStatues.luau · 2026-12-19 S804j 사용자 "발판 자체를 없애자 석상만있게하자": 받침대가 없어 빈 땅이다)도 말을 걸지 않는다
		if d < bestD and math.abs(npc.def.y - y) < R.y and not carved and not npc.vacant then
			best, bestD = npc.def, d
		end
	end
	return best
end

-- 주인공 가까이에 있는 문(없으면 nil)
-- 문 · 간이 포탈의 이름표를 지금의 「위」 글쇠로 다시 적는다(2026-12-03 점검: 키 설정에서 조작 타입을 바꿔도 맵을 옮길 때까지 「↑」 그대로였다 — boot.luau state.relabelUp)
function SceneView:relabelUp()
	local Input = require(script.Parent.input)
	for _, t in self.tags do
		if t.portal and typeof(t.portal.label) == "string" then
			t.label:SetText(Input.upLead(t.portal.label))
		elseif t.up then
			t.label:SetText(Input.upFix(t.up)) -- (마을의 축포 상자 — 언어 · 조작 타입을 바꿔도 맵을 옮길 때까지 옛 글이 남았다 — S949)
		end
	end
end

function SceneView:portalNear(x: number, y: number)
	-- 문 가운데에서 26도트 안(서버는 28까지 받는다 — Pick.REACH.gate). 맵 끝의 문은 벽에 붙어 서서도 들어갈 수 있어야 한다 — 16으로 두었더니 벽까지 달려간 뒤에는 들어가지 못했다
	--  닿는 열린 문이 둘이면 가까운 쪽(2026-12-01 — 그 전: 목록의 앞 문. 식어 가는 불길의 문 둘(48점 간격)은 겹치는 4점에서 「벽화의 방」이 먼저 잡혔다)
	return Pick.near("gate", self.scene.portals, x, y, function(p)
		return self:portalOpen(p)
	end)
end

-- 주인공 가까이에 있는 간이 포탈(없으면 nil) — 앞에서 ↑를 누르면 같은 맵의 짝으로(boot.luau → 서버 Hop)
function SceneView:warpNear(x: number, y: number)
	return Pick.near("warp", self.scene.warps, x, y)
end

function SceneView:destroy()
	Canvas.detach() -- 그림판은 다음 장면이 다시 쓴다(맵 틀과 같이 없애지 않는다)
	if self.splitBox then
		self.splitBox:Destroy() -- 화면 가르기의 조각(client/lune/cast.luau의 split — 2026-10-24)
	end
	self.root:Destroy()
	for _, t in self.tags do
		t.label:Destroy()
	end
end

return SceneView
