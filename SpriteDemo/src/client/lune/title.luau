-- 처음 화면 — 「달의 계승자」 로딩 화면 → START → 캐릭터 고르기(만들기 · 삭제 · 들어가기).
--  사용자 2026-10-10: "맨처음에 게임을 접속할때 로딩화면을 멋있게 구현해야하고, 그 로딩화면에서 스타트 누르면 캐릭터 선택창 나오고 거기에 캐릭터 만들기도 있고,
--   캐릭터 삭제도 있고, 내가 만든 캐릭터 중 하나를 선택해서 접속하는 방식", "캐릭터 이름은 처음에 생성할때 캐릭터 이름을 짓습니다. 중복확인을하고".
--  바탕(큰 달의 하늘 · 흘러가는 구름 · 떠오르는 달가루 · 언덕 · 제목)은 처음부터 끝까지 그대로 있고, 그 위의 것만 단계마다 바뀐다:
--   로딩   = 달 앞에 다섯 영웅의 실루엣. 그림을 다 불러오면 START 단추가 뜬다(Enter · Space · 화면을 눌러도 된다).
--   고르기 = 내 캐릭터들이 언덕에 서 있다. ← → 로 고르고 Enter(또는 「게임 시작」)로 들어간다. 「캐릭터 만들기」 · 「캐릭터 삭제」.
--   만들기 = 다섯 직업 가운데 하나를 고르고(외형은 정해져 있다), 이름을 적어 「중복 확인」을 받은 뒤 「만들기」.
--   삭제   = 캐릭터의 이름을 그대로 적어야 지워진다. 이름 짓기 = 이름이 없는 캐릭터(계정이 생기기 전의 캐릭터)에 이름을 지어 준다.
--  그림 · 자리 · 글은 shared/lune/data/title.generated.luau(공방의 js/lune/design/title.js · tools/build_lune_title.mjs).
--  하늘 · 언덕 · 캐릭터는 게임 세계의 층에, 글 · 단추 · 판은 화면 틀의 층(고운 격자)에 그린다. 이름을 적는 칸은 Roblox의 글자 입력 칸이다(채팅과 같다).
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local G = require(lune.config.game)
local T = require(lune.data["title.generated"])
local CLASSES = require(lune.data["classes.generated"])
local COMBAT = require(lune.data["combat.generated"])
local ASSETS = require(lune.data["assets.generated"])
local Account = require(lune.sim.account)
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR
local TXT = T.text
local WHITE, GRAY, OFF, MINT, PINK = C.text, C.dim, C.off, C.accent, C.pink
-- 직업 색이 mint · pink가 아닌 직업(살라맨더 fire — 2026-11-30 분홍 → 불색)의 이름 색: 그 직업 색(combat.generated fx.tones의 n · 전에는 분홍이 아니면 모두 민트였다)
local function toneColor(name: string): Color3
	if name == "pink" then
		return PINK
	end
	local t = name ~= "mint" and COMBAT.fx.tones[name]
	return if t then Color3.fromRGB(t.n[1], t.n[2], t.n[3]) else MINT
end
local GROUND = T.ground
local CLOUD_SPEED = 2.2 -- 구름이 흘러가는 빠르기(도트/초)
local DUST = 18 -- 떠오르는 달가루의 수
local FADE = 0.22 -- 단계를 바꿀 때 어두워졌다 밝아지는 시간(초)
local NAME_MAX = 12 -- 이름 칸에 적을 수 있는 글자 수(한글은 여섯 자까지 — 셈은 sim/account.luau)

local Title = {}

local function hexColor(hex: string): Color3
	return Color3.fromRGB(tonumber(hex:sub(2, 3), 16) :: number, tonumber(hex:sub(4, 5), 16) :: number, tonumber(hex:sub(6, 7), 16) :: number)
end

-- 이름을 적는 칸(틀 + Roblox의 글자 입력 칸). 돌려주는 것: 입력 칸
local function nameField(parent: Instance, x: number, y: number, w: number, h: number, placeholder: string): TextBox
	local field = Ui.group(parent, x, y, w, h, "Field")
	Ui.part(field, "uField", 0, 0, w, h)
	local box = Instance.new("TextBox")
	box.Name = "Input"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(6, 0)
	box.Size = UDim2.new(1, -12, 1, 0)
	box.Font = Enum.Font.SourceSans
	box.TextSize = 12
	box.TextColor3 = C.text
	box.PlaceholderText = require(game:GetService("ReplicatedStorage").shared.lune.lang).t(placeholder) -- (영문 — 2026-10-27)
	box.PlaceholderColor3 = C.off
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Text = ""
	box.ZIndex = 6
	box.Parent = field
	-- 띄어쓰기는 적히지 않는다(이름에 쓸 수 없다 — 끝에 딸려 들어온 빈칸 때문에 중복 확인이 안 되는 일이 없게). 너무 길게도 적히지 않는다(자세한 규칙은 중복 확인이 알려 준다)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local bare = string.gsub(box.Text, "[ \t\r\n]", "") -- (%s는 한글의 가운데 바이트를 빈칸으로 볼 수 있다 — 반쪽 글자가 생겼다 · 2026-10-21 오류 보고)
		if bare ~= box.Text then
			box.Text = bare
			return
		end
		local n = utf8.len(box.Text)
		if n and n > NAME_MAX then
			box.Text = string.sub(box.Text, 1, (utf8.offset(box.Text, NAME_MAX + 1) :: number) - 1)
		end
	end)
	return box
end

-- 처음 화면을 띄우고, 캐릭터로 들어갈 때까지 기다린다. 돌려주는 것 = 서버가 준 내 상태와 방(Ready가 주던 것과 같다).
--  select = 서버가 준 고르기 화면의 표({ chars, max, last }) · io.invoke(하는 일, a, b) = 서버에 묻는다(Chars 패킷) · io.preload(알림) = 그림을 불러온다(알림(끝난 수, 모두))
--  io.skipLoading = 로딩 화면 없이 고르기 화면부터(게임 안에서 메뉴 → 캐릭터 선택으로 돌아왔을 때)
-- 처음 화면(로딩)에 선 영웅들의 실루엣 판 — boot가 처음 화면을 띄우기 전에 이것만 받는다(2026-12-29 S906)
function Title.firstPages(): { string }
	local list = {}
	for _, id in CLASSES.order do
		for _, page in Sprite.pagesOf(id, true) do
			if not table.find(list, page) then
				table.insert(list, page)
			end
		end
	end
	return list
end

function Title.run(select, io)
	local view = select
	-- ---------- 바탕(게임 세계의 층) ----------
	local root = Stage.group(Stage.view, "Title", 200)
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = Color3.fromRGB(90, 106, 130)
	root.ClipsDescendants = true
	Stage.image(root, "Sky", ASSETS[T.img.sky] or "", G.VIEW_W, G.VIEW_H).ZIndex = 1
	local clouds = {}
	for i = 1, 2 do
		local c = Stage.image(root, "Clouds" .. i, ASSETS[T.img.clouds] or "", T.clouds.w, T.clouds.h)
		c.ZIndex = 2
		clouds[i] = c
	end
	local dust = {}
	local rng = Random.new(20261010)
	for i = 1, DUST do
		local f = Instance.new("Frame")
		f.Name = "Dust"
		f.Size = UDim2.fromOffset(1, 1)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = if i % 3 == 0 then Color3.fromRGB(62, 255, 215) else Color3.fromRGB(207, 221, 230)
		f.ZIndex = 3
		f.Parent = root
		dust[i] = { frame = f, x = rng:NextNumber(0, G.VIEW_W), y = rng:NextNumber(20, GROUND), speed = rng:NextNumber(3, 8), sway = rng:NextNumber(0, 6.28), life = rng:NextNumber(0, 1) }
	end
	local ridge = Stage.image(root, "Ridge", ASSETS[T.img.ridge] or "", G.VIEW_W, T.ridge.h)
	ridge.Position = UDim2.fromOffset(0, T.ridge.y)
	ridge.ZIndex = 5
	local actors = Stage.group(root, "Actors", 6)
	-- 제목 글씨: 영문 화면이면 영문 그림(2026-10-27 — 「Heir of the Moon」 · 공방 tools/build_lune_title.mjs의 logo_en)
	local en = require(ReplicatedStorage.shared.lune.lang).code ~= "ko" and T.img.logoEn ~= nil and T.logoEn ~= nil
	local LG = if en then T.logoEn else T.logo
	local logo = Stage.image(root, "Logo", ASSETS[if en then T.img.logoEn else T.img.logo] or "", LG.w, LG.h)
	logo.Position = UDim2.fromOffset(math.floor((G.VIEW_W - LG.w) / 2), LG.y)
	logo.ZIndex = 7
	logo.ImageTransparency = 1

	-- ---------- 글의 층(화면 틀) ----------
	local over = Stage.group(Stage.ui, "Title", 200)
	local shade = Instance.new("Frame") -- 단계를 바꿀 때 잠깐 덮는 어둠
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = C.ink
	shade.BorderSizePixel = 0
	shade.ZIndex = 90
	shade.Parent = over

	local clock = 0
	local result = nil
	local busy = false
	local sv: Frame? = nil -- 지금 단계의 것(게임 세계의 층)
	local su: Frame? = nil -- 지금 단계의 것(화면 틀의 층)
	local stageStep: ((number) -> ())? = nil
	local stageKey: ((Enum.KeyCode) -> ())? = nil
	local stagePlace: (() -> ())? = nil -- 화면 틀의 배율이 바뀌면 다시 놓을 것
	local shadeFrom, shadeTo, shadeT = 1, 0, 0 -- 처음에는 어둠에서 밝아진다

	local function open(): (Frame, Frame)
		if sv then
			sv:Destroy()
		end
		if su then
			su:Destroy()
		end
		stageStep, stageKey, stagePlace = nil, nil, nil
		local a, b = Stage.group(actors, "Stage", 1), Stage.group(over, "Stage", 1)
		sv, su = a, b
		return a, b
	end

	-- 어두워졌다가(그 사이에 화면을 바꾸고) 밝아진다
	local function switch(build: () -> ())
		shadeFrom, shadeTo, shadeT = shade.BackgroundTransparency, 0, 0
		task.delay(FADE, function()
			if root.Parent then
				build()
				shadeFrom, shadeTo, shadeT = 0, 1, 0
			end
		end)
	end

	-- 서버에 묻는다(답을 기다리는 동안에는 다른 것을 누를 수 없다). 답이 없으면 nil
	local function ask(action: string, a: any, b: any, c: any): any -- c = 만들 때 「달빛 버닝 캐릭터로」(create — 2026-11-27)
		if busy then
			return nil
		end
		busy = true
		local ok, res = pcall(io.invoke, action, a, b, c)
		busy = false
		return if ok then res else nil
	end

	local showSelect, showCreate
	local selPage: number? = nil -- 캐릭터 고르기의 쪽(2026-11-27)
	local pageForced = false -- 「<」 「>」로 넘긴 쪽(캐릭터가 없는 빈 칸의 쪽도 그대로 보인다) — 아니면 고른 캐릭터의 쪽

	-- 게임 세계의 도트 자리(x, y)를 화면 틀의 자리로
	local function toUi(x: number, y: number): (number, number)
		return math.floor(x * Stage.ratio + 0.5), math.floor(y * Stage.ratio + 0.5)
	end
	-- 자리(길이가 아니라): 게임 세계를 키워 둘레를 잘랐으면 화면 틀은 보이는 판에서 시작한다 — 잘린 만큼을 뺀다(stage.luau 「(다)」 · 2026-12-18 S798h)
	local function atUi(x: number, y: number): (number, number)
		return math.floor(x * Stage.ratio - (Stage.cutX or 0) + 0.5), math.floor(y * Stage.ratio - (Stage.cutY or 0) + 0.5)
	end

	-- 캐릭터 만들기에서 고른 직업이 써 보이는 기술(공방의 title.js의 show — 몸 동작만으로도 무엇을 하는지 보이는 것).
	--  돌려주는 것: 그 기술, 이 화면에서 한 번 트는 데 걸리는 시간(초 — 게임 안보다 조금 느리게 보여 준다)
	local SHOW = T.show
	local function showOf(id: string)
		local sk = COMBAT.skills[SHOW.skill[id]]
		if not sk then
			-- 써 보이는 기술이 직업 묶음의 스킬인 직업(궁수의 평타 「마법 화살」 — 2026-12-23 S845: 1차부터 직업 묶음이 돈다): 그 스킬의 몸 동작만 같은 꼴로 튼다(이펙트는 없다)
			local def = require(lune.kitset).skill(SHOW.skill[id])
			local char = require(lune.data["chars.generated"]).chars[id]
			if def and def.segs and char then
				local segs = {}
				for _, seg in def.segs do
					local clip = char.clips[seg.clip]
					if clip and seg.fps then
						local from = seg.from or 0
						local to = seg.to or (#clip.frames - 1)
						table.insert(segs, { clip = seg.clip, from = from, to = to, fps = seg.fps, time = (to - from + 1) / seg.fps })
					end
				end
				sk = if #segs > 0 then { segs = segs } else nil
			end
		end
		local total = 0
		if sk then
			for _, seg in sk.segs do
				total += seg.time / SHOW.speed
			end
		end
		return sk, total
	end

	-- ---------- 로딩 ----------
	local function showLoading()
		local a, b = open()
		local order = CLASSES.order
		local n = #order
		local tint = hexColor(T.heroes.tint)
		local sil = {}
		for i, id in order do
			local sp = Sprite.new(a, id, 1, true) -- 흰 그림(mask)에 색을 입히면 실루엣이 된다
			sp.label.ImageColor3 = tint
			sil[i] = { sprite = sp, x = T.moon.x + (i - (n + 1) / 2) * T.heroes.gap }
		end
		local holder = Stage.place(b, "Load", "bc", Stage.REF_W / 2 - 160, Stage.REF_H - 96, 320, 80)
		local label = Ui.text(holder, TXT.loading, 0, 6, 320, { align = "center", outline = true })
		local bar = Ui.bar(holder, 60, 24, 200, 6, MINT, C.panel)
		bar:set(0)
		local loaded = false
		local done, total, shown = 0, 1, -1
		local start = nil
		local hint = nil
		local function go()
			if loaded and not result then
				loaded = false -- 한 번만
				switch(function()
					showSelect(nil)
				end)
			end
		end
		-- 화면 어디를 눌러도 시작한다(START 단추 아래에 깔린 누르는 자리)
		local anywhere = Instance.new("TextButton")
		anywhere.Name = "Anywhere"
		anywhere.Text = ""
		anywhere.BackgroundTransparency = 1
		anywhere.Size = UDim2.fromScale(1, 1)
		anywhere.ZIndex = 1
		anywhere.Parent = b
		anywhere.Activated:Connect(go)
		task.spawn(function()
			io.preload(function(d: number, t: number)
				done, total = d, t
			end)
			if not root.Parent then
				return
			end
			label:show(false)
			bar.frame.Visible = false
			start = Ui.button(holder, TXT.start, 80, 8, 160, go, { main = true, h = 30 })
			start.frame.Name = "Start"
			if UserInputService.KeyboardEnabled then
				hint = Ui.text(holder, TXT.startHint, 0, 48, 320, { align = "center", outline = true, color = GRAY })
			end
			loaded = true
		end)
		stageStep = function(_dt)
			for i, s in sil do
				local frame = Sprite.frameAt(s.sprite.char, "idle", clock + i * 0.23, false)
				s.sprite:set("idle", frame, s.x, GROUND, 1)
			end
			if start == nil and done ~= shown then
				shown = done
				bar:set(done / math.max(1, total))
				label:set(("%s  %d / %d"):format(TXT.loading, done, total))
			end
			if hint then
				hint:show(clock % 1.6 < 1.1) -- 천천히 깜빡인다
			end
		end
		stageKey = function(key)
			if key == Enum.KeyCode.Return or key == Enum.KeyCode.Space or key == Enum.KeyCode.KeypadEnter then
				go()
			end
		end
	end

	-- ---------- 이름을 적는 상자(삭제 · 이름 짓기가 같이 쓴다): 가운데의 판과 그 뒤의 어둠 ----------
	local function modal(parent: Instance, w: number, h: number): (Frame, TextButton)
		local dim = Instance.new("TextButton") -- 뒤의 것을 누르지 못하게 덮는다
		dim.Name = "Dim"
		dim.Text = ""
		dim.AutoButtonColor = false
		dim.Size = UDim2.fromScale(1, 1)
		dim.BackgroundColor3 = C.ink
		dim.BackgroundTransparency = 0.45
		dim.BorderSizePixel = 0
		dim.ZIndex = 40
		dim.Parent = parent
		local holder = Stage.place(dim, "Box", "tc", Stage.REF_W / 2 - w / 2, 150, w, h)
		holder.ZIndex = 41
		return Ui.panel(holder, 0, 0, w, h), dim
	end
	-- 조작 타입 고르기 판(2026-11-24 저녁 — 공방 design/ui.js의 KEYTYPE): 계정이 아직 고르지 않았고 키보드로 하는 사람이면 두 장 가운데 하나를 고르게 한다 → 서버가 계정에 적는다
	--  (2026-12-01 밤 사용자 "wasd 이동 구현 하나도안되있고" — 그 전에는 새 캐릭터를 만든 직후에만 물어, 11-24 전에 만든 계정은 묻지도 않고 방향키 타입이었다: 이제 캐릭터를 골라 들어갈 때도 한 번 묻는다)
	local function askKeyType(b, sel): boolean
		if not (sel and sel.keyType == false and UserInputService.KeyboardEnabled and not Stage.touchLike()) then
			return false
		end
			busy = true -- (고르는 동안 「만들기」가 다시 눌리지 않게)
			local KT = require(ReplicatedStorage.shared.lune.data["ui.generated"]).keyType
			local A = KT.ask
			local kpanel, kdim = modal(b, A.w, A.h)
			local chosenType: string? = nil
			Ui.text(kpanel, KT.words.title, 0, 10, A.w, { font = "body", align = "center", color = C.gold })
			for i, q in KT.list do
				local cx = math.floor((A.w - A.cardW * #KT.list - 8 * (#KT.list - 1)) / 2) + (i - 1) * (A.cardW + 8)
				local card = Ui.panel(kpanel, cx, 32, A.cardW, A.cardH)
				card.Name = "KeyType_" .. q.id
				Ui.text(card, q.name, 0, 8, A.cardW, { font = "body", align = "center", color = C.accent })
				for k, line in q.lines do
					Ui.text(card, line, 8, 26 + (k - 1) * 14, A.cardW - 16, { align = "center" })
				end
				Ui.button(card, KT.words.pick, math.floor((A.cardW - 120) / 2), A.cardH - 30, 120, function()
					chosenType = chosenType or q.id
				end, { h = 24, main = true }).frame.Name = "Pick"
			end
			Ui.text(kpanel, KT.words.hint, 0, A.h - 22, A.w, { align = "center", color = GRAY })
			while not chosenType and kdim.Parent do
				task.wait(0.05)
			end
			if kdim.Parent then
				kdim:Destroy()
			end
			busy = false -- (먼저 푼다 — ask는 busy인 동안 아무것도 보내지 않는다: 2026-12-01 밤까지 고른 타입이 서버에 가지 않아 들어올 때마다 다시 물었다)
			if chosenType then
				ask("keytype", chosenType, nil)
			end
		sel.keyType = chosenType or sel.keyType -- (다시 묻지 않게 — 서버도 적었다)
		return true
	end

	-- ---------- 캐릭터 고르기 ----------
	local picked = 1
	for i, c in view.chars do
		if c.id == view.last then
			picked = i -- 마지막으로 하던 캐릭터가 골라져 있다
		end
	end
	-- 화면의 머리글(왼쪽 위): 지금 무엇을 하는 화면인지
	local function header(parent: Instance, title: string, hint: string?)
		local box = Stage.place(parent, "Header", "tl", 22, 18, 300, 40)
		Ui.text(box, title, 0, 0, 300, { font = "body", outline = true, color = MINT })
		if hint and UserInputService.KeyboardEnabled then
			Ui.text(box, hint, 0, 20, 300, { outline = true, color = GRAY })
		end
	end
	showSelect = function(note: string?)
		local a, b = open()
		local chars, max = view.chars, view.max
		if #chars == 0 then
			showCreate() -- 캐릭터가 없으면 만들기부터
			return
		end
		picked = math.clamp(picked, 1, #chars)
		header(b, TXT.select, TXT.selectHint)
		local slots = {}
		-- 쪽(2026-11-27 사용자 "캐릭터 선택창도 페이지 식으로해서 슬롯만늘리면 캐릭터 20개 이런식으로 만들수있어야하고"): 한 쪽에 T.slots.per칸 — 「◀ 쪽/모든 쪽 ▶」 · ←→로 끝 칸을 넘으면 다음 쪽.
		--  (그 전 2026-10-31: 칸이 많으면 사이를 좁혀 한 줄에 다 놓았다 — 열둘이면 30도트라 이름이 겹쳤다)
		local PER = T.slots.per or 6
		local pages = math.max(1, math.ceil(max / PER))
		local page = math.clamp(if pageForced and selPage then selPage else math.ceil(picked / PER), 1, pages)
		selPage, pageForced = page, false
		local first, last = (page - 1) * PER + 1, math.min(max, page * PER)
		local onPage = last - first + 1
		local gap = T.slots.gap
		local stagger = false
		local burnWord = require(ReplicatedStorage.shared.lune.sim.winter).WORDS.burnTag -- 달빛 버닝 캐릭터의 표시(2026-11-27)
		local CKS = require(ReplicatedStorage.shared.lune.sim.chick) -- 병아리 캐릭터의 표시(2026-12-05 S650 — 버닝 표시 아래 · 둘 다일 수 있다)
		for i = first, last do
			local c = chars[i]
			local x = G.VIEW_W / 2 + ((i - first + 1) - (onPage + 1) / 2) * gap
			local slot = { x = x, char = c }
			if c then
				slot.sprite = Sprite.new(a, c.class, 2)
				slot.sprite:setLook({ point = c.look and c.look.point, robe = c.look and c.look.robe, skin = c.skin, horn = c.horn }) -- 그 캐릭터의 무기 · 로브 색(염색 — 2026-10-22) · 낀 무기 스킨 · 뿔 염색(2026-12-30 S914)
				slot.name = Ui.tag(b, if c.name ~= "" then c.name else "이름 없음", WHITE, 130, true)
				slot.sub = Ui.tag(b, ("Lv.%d %s"):format(c.level, CLASSES.classes[c.class].name), GRAY, 130)
				if c.burn then
					slot.burn = Ui.tag(b, burnWord, C.gold, 130) -- (겨울 이벤트 동안 — 서버의 Account.view가 준다)
				end
				if c.chick then
					slot.chick = Ui.tag(b, CKS.WORDS.tag, Color3.fromHex(CKS.DATA.look.chick), 130) -- (졸업 전 — 서버의 Account.view가 준다)
				end
				local hit = Instance.new("TextButton")
				hit.Name = "Pick" .. i
				hit.Text = ""
				hit.BackgroundTransparency = 1
				hit.ZIndex = 8
				hit.Parent = b
				slot.hit = hit
			else
				slot.name = Ui.tag(b, TXT.empty, OFF, 130)
			end
			slots[i] = slot
		end
		-- 고른 캐릭터의 머리 위에 민트 세모
		local mark = Stage.group(a, "Mark", 5)
		for row = 0, 2 do
			local f = Instance.new("Frame")
			f.Size = UDim2.fromOffset(5 - row * 2, 1)
			f.Position = UDim2.fromOffset(row, row)
			f.BackgroundColor3 = MINT
			f.BorderSizePixel = 0
			f.Parent = mark
		end
		mark.Size = UDim2.fromOffset(5, 3)

		local bottom = Stage.place(b, "Bottom", "bc", Stage.REF_W / 2 - 220, Stage.REF_H - 76, 440, 76)
		local status = Ui.text(bottom, note or "", 0, 0, 440, { align = "center", outline = true, color = PINK })
		local enterButton, createButton, removeButton, moveLeft, moveRight
		local function refresh()
			local c = chars[picked]
			for i, s in slots do
				if s.char then
					s.name:SetColor(if i == picked then WHITE else GRAY)
					s.sprite.label.ImageColor3 = if i == picked then Color3.new(1, 1, 1) else Color3.fromRGB(150, 160, 178)
				end
			end
			enterButton:setText(if c.name == "" then TXT.giveName else TXT.enter)
			enterButton:setEnabled(picked >= first and picked <= last) -- (고른 캐릭터가 이 쪽에 없으면 — 빈 칸의 쪽 — 들어가기를 끈다 · 2026-11-27)
			createButton:setEnabled(#chars < max)
			local here = picked >= first and picked <= last
			moveLeft:setEnabled(here and picked > 1)
			moveRight:setEnabled(here and picked < #chars)
		end
		local function place()
			for i, s in slots do
				local cx, gy = atUi(s.x, GROUND)
				local down = if stagger and i % 2 == 0 then (Ui.TAG_H + 3) * 2 + 2 else 0 -- (좁으면 한 칸 걸러 이름 두 줄을 아래로)
				s.name.Frame.Position = UDim2.fromOffset(cx - math.floor(s.name.Width / 2), gy + 7 + down)
				if s.sub then
					s.sub.Frame.Position = UDim2.fromOffset(cx - math.floor(s.sub.Width / 2), gy + 7 + Ui.TAG_H + 3 + down)
				end
				if s.burn then
					s.burn.Frame.Position = UDim2.fromOffset(cx - math.floor(s.burn.Width / 2), gy + 7 + (Ui.TAG_H + 3) * 2 + down)
				end
				if s.chick then
					s.chick.Frame.Position = UDim2.fromOffset(cx - math.floor(s.chick.Width / 2), gy + 7 + (Ui.TAG_H + 3) * (if s.burn then 3 else 2) + down)
				end
				if s.hit then
					local w, h = toUi(gap, 44)
					s.hit.Position = UDim2.fromOffset(cx - math.floor(w / 2), gy - h)
					s.hit.Size = UDim2.fromOffset(w, h + 34 + down)
				end
			end
		end
		stagePlace = place

		-- 이름 짓기(이름이 없는 캐릭터)
		local function openName(c)
			local panel, dim = modal(b, 360, 150)
			Ui.text(panel, TXT.nameTitle, 16, 14, 328, { font = "body", color = MINT })
			Ui.text(panel, TXT.nameRule, 16, 38, 328, { color = GRAY })
			local box = nameField(panel, 16, 56, 228, 24, TXT.namePlaceholder)
			local say = Ui.text(panel, TXT.needCheck, 16, 86, 328, { lines = 2, line = 12, color = GRAY })
			local okName: string? = nil
			local setButton
			local function check()
				if busy then
					return
				end
				local name = box.Text
				okName = nil
				setButton:setEnabled(false)
				say:color(GRAY)
				say:set(TXT.checking)
				local res = ask("check", name, nil)
				if not dim.Parent then
					return
				end
				if res and res.ok then
					okName = name
					say:color(MINT)
					say:set(TXT.nameFree)
					setButton:setEnabled(true)
				else
					say:color(PINK)
					say:set(if res then res.why or TXT.failed else TXT.failed)
				end
			end
			Ui.button(panel, TXT.check, 250, 56, 94, check, { h = 24 })
			setButton = Ui.button(panel, TXT.setName, 16, 114, 200, function()
				if busy or not okName or okName ~= box.Text then
					return
				end
				local res = ask("name", c.id, okName)
				if res and res.ok then
					view = res.select
					showSelect(nil)
				elseif dim.Parent then
					say:color(PINK)
					say:set(if res then res.why or TXT.failed else TXT.failed)
					setButton:setEnabled(false)
				end
			end, { main = true })
			setButton:setEnabled(false)
			Ui.button(panel, TXT.cancel, 224, 114, 120, function()
				dim:Destroy()
			end)
			box:GetPropertyChangedSignal("Text"):Connect(function()
				if okName and box.Text ~= okName then
					okName = nil
					setButton:setEnabled(false)
					say:color(GRAY)
					say:set(TXT.needCheck)
				end
			end)
			box.FocusLost:Connect(function(enter: boolean)
				if enter and box.Text ~= "" then
					check()
				end
			end)
			box:CaptureFocus()
		end

		local function enter()
			local c = chars[picked]
			if not c or result or busy or picked < first or picked > last then -- (다른 쪽의 캐릭터 — 2026-11-27)
				return
			end
			if c.name == "" then
				openName(c)
				return
			end
			if view and askKeyType(b, view) then -- (조작 타입을 아직 고르지 않은 계정 — 2026-12-01 밤)
				if result then
					return
				end
			end
			status:color(GRAY)
			status:set(TXT.wait)
			local res = ask("enter", c.id, nil)
			if res and res.self then
				result = res
			elseif res and res.select then
				view = res.select -- 이름을 더 쓸 수 없게 된 캐릭터: 서버가 이름을 비웠다 — 다시 지어야 들어간다
				showSelect(res.why)
			elseif status.label.Frame.Parent then
				status:color(PINK)
				status:set(if res then res.why or TXT.failed else TXT.failed)
			end
		end

		-- 삭제: 이름을 그대로 적어야 지워진다(이름이 없는 캐릭터는 적을 것이 없다)
		local function openRemove()
			local c = chars[picked]
			if not c then
				return
			end
			local named = c.name ~= ""
			-- 달빛 버닝 캐릭터면 한 번 더 알린다(2026-12-01 밤 사용자 "경고도띄우고" — 지우면 다시 버닝으로 만들 수 있지만 받은 버닝 보상은 다시 받지 못한다 · 서버 world.luau의 delete)
			-- 병아리 캐릭터도 같이 알린다(2026-12-05 S650 — 졸업 전에 지우면 다음에 만드는 캐릭터가 이어받고 받은 보상은 다시 받지 못한다 · sim/chick.luau)
			local burnH = if c.burn then 40 else 0
			local chickH = if c.chick then 40 else 0
			local panel, dim = modal(b, 380, (if named then 186 else 132) + burnH + chickH)
			Ui.text(panel, TXT.removeTitle, 16, 14, 348, { font = "body", color = PINK })
			Ui.text(panel, ("%s  ·  Lv.%d %s"):format(if named then c.name else "이름 없음", c.level, CLASSES.classes[c.class].name), 16, 38, 348, { color = WHITE })
			Ui.text(panel, TXT.removeWarn, 16, 56, 348, { lines = 2, line = 12, color = GRAY })
			if c.burn then
				Ui.text(panel, TXT.removeBurn, 16, 84, 348, { lines = 3, line = 12, color = PINK })
			end
			if c.chick then
				Ui.text(panel, require(ReplicatedStorage.shared.lune.sim.chick).WORDS.removeChick, 16, 84 + burnH, 348, { lines = 3, line = 12, color = PINK })
			end
			local y = 86 + burnH + chickH
			local box: TextBox? = nil
			local doButton
			if named then
				Ui.text(panel, TXT.removeAsk, 16, y, 348, { color = GRAY })
				box = nameField(panel, 16, y + 16, 348, 24, c.name)
				y += 50
			end
			local say = Ui.text(panel, "", 16, y - 8, 348, { color = PINK })
			doButton = Ui.button(panel, TXT.removeDo, 16, y + 8, 170, function()
				if busy or (named and (not box or box.Text ~= c.name)) then
					return
				end
				local res = ask("delete", c.id, if named then c.name else nil)
				if res and res.ok then
					view = res.select
					picked = math.max(1, picked - 1)
					showSelect(nil)
				elseif dim.Parent then
					say:set(if res then res.why or TXT.failed else TXT.failed)
				end
			end)
			Ui.button(panel, TXT.cancel, 194, y + 8, 170, function()
				dim:Destroy()
			end, { main = true })
			if box then
				local field = box
				doButton:setEnabled(false)
				field:GetPropertyChangedSignal("Text"):Connect(function()
					doButton:setEnabled(field.Text == c.name)
				end)
				field:CaptureFocus()
			end
		end

		enterButton = Ui.button(bottom, TXT.enter, 0, 16, 160, enter, { main = true })
		enterButton.frame.Name = "Enter"
		createButton = Ui.button(bottom, TXT.create, 168, 16, 132, function()
			if #chars < max and not busy then
				switch(showCreate)
			end
		end)
		createButton.frame.Name = "Create"
		removeButton = Ui.button(bottom, TXT.remove, 308, 16, 132, openRemove)
		removeButton.frame.Name = "Remove"
		-- 자리 옮기기(2026-12-04 사용자 "캐릭터 선택창에서 캐릭터 배치 위치 바꿀수 있게 해주고"): 고른 캐릭터를 왼쪽 · 오른쪽 캐릭터와 바꾼다
		--  (서버 Chars "move" — 계정의 캐릭터 차례가 바뀐다 · 고른 것은 그 캐릭터를 따라가고, 쪽 끝을 넘으면 그 쪽이 열린다)
		local function move(delta: number)
			local c = chars[picked]
			if busy or not c or picked < first or picked > last then
				return
			end
			local to = picked + delta
			if to < 1 or to > #chars then
				return
			end
			local res = ask("move", c.id, delta)
			if res and res.ok and res.select then
				view = res.select
				picked = to
				showSelect(nil)
			elseif status.label.Frame.Parent then
				status:color(PINK)
				status:set(if res then res.why or TXT.failed else TXT.failed)
			end
		end
		moveLeft = Ui.button(bottom, TXT.moveLeft, 96, 48, 120, function()
			move(-1)
		end, { h = 22 })
		moveLeft.frame.Name = "MoveLeft"
		moveRight = Ui.button(bottom, TXT.moveRight, 224, 48, 120, function()
			move(1)
		end, { h = 22 })
		moveRight.frame.Name = "MoveRight"
		-- 쪽 넘기기(쪽이 둘 넘을 때만 — 2026-11-27): 「<  2/4  >」 — 넘긴 쪽에 캐릭터가 있으면 그 쪽의 첫 캐릭터를 고른다
		if pages > 1 then
			local bar = Stage.place(b, "Pages", "bc", Stage.REF_W / 2 - 70, Stage.REF_H - 104, 140, 22)
			Ui.text(bar, ("%d / %d"):format(page, pages), 30, 5, 80, { align = "center", outline = true, color = WHITE })
			local function go(to: number)
				if busy or to < 1 or to > pages or to == page then
					return
				end
				local firstChar = (to - 1) * PER + 1
				if chars[firstChar] then
					picked = firstChar
				end
				selPage, pageForced = to, true
				showSelect(nil)
			end
			local prev = Ui.button(bar, "<", 0, 0, 28, function()
				go(page - 1)
			end, { h = 22 })
			prev.frame.Name = "PagePrev"
			prev:setEnabled(page > 1)
			local nextB = Ui.button(bar, ">", 112, 0, 28, function()
				go(page + 1)
			end, { h = 22 })
			nextB.frame.Name = "PageNext"
			nextB:setEnabled(page < pages)
		end
		for i, s in slots do
			if s.hit then
				s.hit.Activated:Connect(function()
					if i == picked then
						enter() -- 고른 캐릭터를 한 번 더 누르면 들어간다
					else
						picked = i
						refresh()
					end
				end)
			end
		end
		refresh()
		place()
		stageStep = function(_dt)
			for i, s in slots do
				if s.sprite then
					local frame = if i == picked then Sprite.frameAt(s.sprite.char, "idle", clock, false) else 1
					s.sprite:set("idle", frame, s.x, GROUND, 1)
				end
			end
			local s = slots[picked]
			mark.Visible = s ~= nil -- (고른 캐릭터가 다른 쪽에 있다)
			if s then
				mark.Position = UDim2.fromOffset(math.floor(s.x) - 2, GROUND - 30 + math.floor(math.sin(clock * 3) + 0.5))
			end
		end
		stageKey = function(key)
			if b:FindFirstChild("Dim") then
				return -- 상자가 떠 있다
			end
			if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
				picked = if key == Enum.KeyCode.Left then (picked - 2) % #chars + 1 else picked % #chars + 1
				if picked < first or picked > last then
					selPage = nil -- 다른 쪽의 캐릭터: 그 쪽을 다시 그린다
					showSelect(nil)
				else
					refresh()
				end
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				enter()
			end
		end
	end

	-- ---------- 캐릭터 만들기 ----------
	showCreate = function()
		local a, b = open()
		local order = CLASSES.order
		-- 숨김 직업(궁수 — 2026-12-23 S845 사용자 "먹록에 뜨지도 않아야함 / 나만 생성할수있음"): 서버가 관리자에게만 알린 직업(view.hidden — server modules/charsOps.luau selectView)을 뒤에 더한다.
		--  다른 사람에게는 그 목록이 오지 않아 여기에 나오지 않는다(직접 요청을 보내도 서버가 받지 않는다)
		if view and typeof(view.hidden) == "table" then
			order = table.clone(order)
			for _, id in view.hidden do
				if CLASSES.classes[id] and not table.find(order, id) then
					table.insert(order, id)
				end
			end
		end
		local n = #order
		local slots = {}
		for i, id in order do
			local slot = { id = id, class = CLASSES.classes[id], x = G.VIEW_W / 2 + (i - (n + 1) / 2) * T.create.gap }
			slot.sprite = Sprite.new(a, id, 2)
			slot.show, slot.showTime = showOf(id)
			slot.name = Ui.tag(b, slot.class.name, WHITE, 140)
			local hit = Instance.new("TextButton")
			hit.Name = "Class_" .. id
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.ZIndex = 8
			hit.Parent = b
			slot.hit = hit
			slots[i] = slot
		end
		header(b, TXT.createTitle, TXT.createHint)
		-- 병아리 지원(2026-12-05 S650 사용자 "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자 / 병아리 이벤트+달빛버닝이 가능해야해"):
		--  이 계정이 만드는 캐릭터가 병아리가 되면(서버가 준 view.ckNew) 제목 아래에 알린다 — 덤 · Lv.10 펫 · 버닝을 물을 때(겨울 이벤트)는 「버닝으로 만들어도 함께」
		local burnLine -- (그 알림의 버닝 줄 — 버닝을 받지 않는 직업을 고르면 숨긴다: show)
		if view.ckNew then
			local CKS = require(ReplicatedStorage.shared.lune.sim.chick)
			local Fmt = require(ReplicatedStorage.shared.lune.ui.format)
			local CW, CD = CKS.WORDS, CKS.DATA
			local lines = {
				Fmt.fill(CW.xpLine, { n = CKS.xpPct(1), lv = CKS.xpTo(1) or CD.grad }),
				Fmt.fill(CW.lvGift, { lv = 10, what = require(ReplicatedStorage.shared.lune.sim.winter).partText({ k = "pet", id = CD.pet }) }),
			}
			if view.burnAsk then
				table.insert(lines, CW.createBurn)
			end
			local nb = Stage.place(b, "ChickNote", "tl", 22, 62, 300, 16 + 14 * #lines)
			Ui.text(nb, CW.createNote, 0, 0, 300, { outline = true, color = Color3.fromHex(CD.look.chick) })
			for k, line in lines do
				local t = Ui.text(nb, line, 0, 2 + 14 * k, 300, { outline = true, color = if view.burnAsk and k == #lines then C.gold else WHITE })
				if view.burnAsk and k == #lines then
					burnLine = t
				end
			end
		end
		local W, H = 600, 100
		local holder = Stage.place(b, "Panel", "bc", Stage.REF_W / 2 - W / 2, Stage.REF_H - H - 8, W, H)
		local panel = Ui.panel(holder, 0, 0, W, H)
		-- 왼쪽: 고른 직업
		local head = Ui.text(panel, "", 14, 11, 272, { font = "body", color = MINT })
		local weapon = Ui.text(panel, "", 14, 13, 272, { align = "right", color = GRAY })
		local role = Ui.text(panel, "", 14, 32, 272, { lines = 2, line = 14 })
		Ui.box(panel, 300, 12, 1, H - 24, C.line)
		-- 오른쪽: 이름
		Ui.text(panel, TXT.nameLabel, 314, 11, 60, { color = WHITE })
		Ui.text(panel, TXT.nameRule, 314, 11, 272, { align = "right", color = OFF })
		local box = nameField(panel, 314, 28, 176, 24, TXT.namePlaceholder)
		local say = Ui.text(panel, TXT.needCheck, 314, 58, 272, { lines = 2, line = 12, color = GRAY })
		local chosen = math.ceil(n / 2)
		local chosenAt = 0
		local okName: string? = nil
		local makeButton
		-- 적고 있는 이름을 고른 직업의 머리 위에 이름표로 보여 준다(게임 안에서 보일 글씨 그대로 — 글꼴에 없는 글자는 "?"로 보인다)
		local preview = Ui.tag(b, "", WHITE, 140, true)
		local function placePreview()
			local cx, top = atUi(slots[chosen].x, GROUND - 27)
			preview.Frame.Position = UDim2.fromOffset(cx - math.floor(preview.Width / 2), top - Ui.TAG_H)
		end
		local function show()
			local slot = slots[chosen]
			local c = slot.class
			head:color(toneColor(c.tone))
			head:set(c.name)
			weapon:set(c.weapon)
			role:set(c.role)
			for i, s in slots do
				s.name:SetColor(if i == chosen then WHITE else GRAY)
				s.sprite.label.ImageColor3 = if i == chosen then Color3.new(1, 1, 1) else Color3.fromRGB(150, 160, 178)
			end
			if burnLine then
				burnLine:set(if require(ReplicatedStorage.shared.lune.sim.winter).burnClass(slot.id) then require(ReplicatedStorage.shared.lune.sim.chick).WORDS.createBurn else "")
			end
			chosenAt = clock
			placePreview()
		end
		local function place()
			for _, s in slots do
				local cx, gy = atUi(s.x, GROUND)
				s.name.Frame.Position = UDim2.fromOffset(cx - math.floor(s.name.Width / 2), gy + 7)
				local w, h = toUi(T.create.gap, 44)
				s.hit.Position = UDim2.fromOffset(cx - math.floor(w / 2), gy - h)
				s.hit.Size = UDim2.fromOffset(w, h + 22)
			end
			placePreview()
		end
		stagePlace = place
		local function fail(res)
			say:color(PINK)
			say:set(if res then res.why or TXT.failed else TXT.failed)
		end
		local function check()
			if busy then
				return
			end
			local name = box.Text
			okName = nil
			makeButton:setEnabled(false)
			say:color(GRAY)
			say:set(TXT.checking)
			local res = ask("check", name, nil)
			if not panel.Parent then
				return
			end
			if res and res.ok then
				okName = name
				say:color(MINT)
				say:set(TXT.nameFree)
				makeButton:setEnabled(true)
			else
				fail(res)
			end
		end
		Ui.button(panel, TXT.check, 496, 28, 90, check, { h = 24 }).frame.Name = "Check"
		local backButton = Ui.button(panel, TXT.back, 14, 66, 100, function()
			if #view.chars > 0 and not busy then
				switch(function()
					showSelect(nil)
				end)
			end
		end)
		backButton.frame.Name = "BackButton"
		backButton.frame.Visible = #view.chars > 0 -- 첫 캐릭터를 만들 때는 돌아갈 고르기 화면이 없다
		makeButton = Ui.button(panel, TXT.make, 122, 66, 164, function()
			if busy or not okName or okName ~= box.Text or result then
				return
			end
			-- 달빛 버닝(2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식이어야해"):
			--  겨울 이벤트 동안 · 이 계정에 버닝 캐릭터가 없으면(서버가 준 view.burnAsk) 만들기 전에 묻는다 — 「버닝으로 만들기」 · 「그냥 만들기」(닫는 단추는 없다)
			--  이번 버닝을 받지 않는 직업(새 직업 — 2026-12-23 사용자 "신캐릭터는 이번 겨울버닝 적용안된다")이면 묻지 않는다
			local burn = false
			if view.burnAsk and require(ReplicatedStorage.shared.lune.sim.winter).burnClass(slots[chosen].id) then
				busy = true
				local WS = require(ReplicatedStorage.shared.lune.sim.winter)
				local CA = WS.WORDS.createAsk
				local BW, BH = 380, 148
				local bpanel, bdim = modal(b, BW, BH)
				bpanel.Name = "BurnAsk"
				Ui.text(bpanel, CA.title, 0, 12, BW, { font = "body", align = "center", color = C.gold })
				for k, line in CA.lines do
					Ui.text(bpanel, (string.gsub(line, "{to}", tostring(WS.DATA.burn.to))), 16, 34 + (k - 1) * 16, BW - 32, { align = "center", color = if k == #CA.lines then GRAY else WHITE })
				end
				-- 버닝이 끝나는 날(2026-12-29 S903 사용자 "버닝이벤트 기간좀 늘리자 설날이벤트 끝날때까지")
				Ui.text(bpanel, require(ReplicatedStorage.shared.lune.ui.format).fill(WS.WORDS.burnUntil, { m = WS.DATA.to[2], d = WS.DATA.to[3] }), 16, 34 + #CA.lines * 16, BW - 32, { align = "center", color = C.gold })
				local answer: string? = nil
				Ui.button(bpanel, CA.yes, 16, BH - 36, 170, function()
					answer = answer or "yes"
				end, { h = 26, main = true }).frame.Name = "BurnYes"
				Ui.button(bpanel, CA.no, BW - 16 - 170, BH - 36, 170, function()
					answer = answer or "no"
				end, { h = 26 }).frame.Name = "BurnNo"
				while not answer and bdim.Parent do
					task.wait(0.05)
				end
				if bdim.Parent then
					bdim:Destroy()
				end
				busy = false
				if not answer then
					return
				end
				burn = answer == "yes"
			end
			say:color(GRAY)
			say:set(TXT.wait)
			local res = ask("create", okName, slots[chosen].id, burn)
			if not (res and res.ok) then
				if panel.Parent then
					fail(res)
					makeButton:setEnabled(false)
					okName = nil
				end
				return
			end
			-- 조작 타입 고르기(2026-11-24 저녁 — 공방 design/ui.js의 KEYTYPE · 사용자 "처음에 선택할수있게해줘 wasd 가 익숙한 키타입, 방향키가 익숙한 키타입 나누어서"):
			--  이 계정이 아직 고르지 않았고 키보드로 하는 사람이면(폰은 단추라 묻지 않는다) 두 장 가운데 하나를 고르게 한다 → 서버가 계정에 적는다. 닫는 단추는 없다(하나는 골라야 한다)
			askKeyType(b, res.select)
			-- 만든 캐릭터로 바로 들어간다
			view = res.select
			local entered = ask("enter", res.id, nil)
			if entered and entered.self then
				result = entered
			else
				view = if entered and entered.select then entered.select else view -- 서버가 준 목록으로(그 사이 이름이 비워졌으면 그것이 보이게 — 2026-10-18 검토)
				picked = #view.chars
				showSelect(if entered then entered.why else TXT.failed)
			end
		end, { main = true })
		makeButton.frame.Name = "Make"
		makeButton:setEnabled(false)
		box:GetPropertyChangedSignal("Text"):Connect(function()
			preview:SetText(box.Text)
			placePreview()
			if okName and box.Text ~= okName then
				okName = nil
				makeButton:setEnabled(false)
				say:color(GRAY)
				say:set(TXT.needCheck)
			end
		end)
		box.FocusLost:Connect(function(enter: boolean)
			if enter and box.Text ~= "" then
				check()
			end
		end)
		for i, s in slots do
			s.hit.Activated:Connect(function()
				if chosen ~= i then
					chosen = i
					show()
				end
			end)
		end
		show()
		place()
		-- 고른 직업은 기술을 써 보이고, 나머지는 서 있다.
		--  고른 직업: 서 있다가(lead초) 기술을 한 번 쓰고, 다시 서 있다가(rest초) 또 쓴다. 서 있는 동작은 그때마다 첫 장부터 튼다 —
		--   고른 순간과 기술이 끝난 순간에 서 있는 동작의 중간 장으로 건너뛰지 않게(사용자 2026-10-10: "자연스럽지가 않고")
		stageStep = function(_dt)
			for i, s in slots do
				local char = s.sprite.char
				local clip, frame = "idle", Sprite.frameAt(char, "idle", clock + i * 0.2, false)
				if i == chosen then
					local t = clock - chosenAt
					local sk, total = s.show, s.showTime
					if sk and total > 0 and t >= SHOW.lead then
						t = (t - SHOW.lead) % (total + SHOW.rest)
						if t < total then
							local at = t * SHOW.speed -- 게임 안의 시간으로
							for _, seg in sk.segs do
								if at < seg.time then
									clip, frame = seg.clip, seg.from + math.min(seg.to - seg.from, math.floor(at * seg.fps)) + 1
									break
								end
								at -= seg.time
							end
						else
							frame = Sprite.frameAt(char, "idle", t - total, false)
						end
					else
						frame = Sprite.frameAt(char, "idle", t, false)
					end
				end
				s.sprite:set(clip, frame, s.x, GROUND, 1)
			end
		end
		stageKey = function(key)
			if key == Enum.KeyCode.Left then
				chosen = (chosen - 2) % n + 1
				show()
			elseif key == Enum.KeyCode.Right then
				chosen = chosen % n + 1
				show()
			end
		end
	end

	-- ---------- 돌리기 ----------
	-- 화면은 BindToRenderStep으로 고친다(게임 화면 boot.luau와 같은 때). RunService.RenderStepped 이벤트에서 고치면 안 된다:
	--  그 이벤트는 Roblox가 그 장의 틀 크기를 이미 셈한 뒤에 불려서, 캐릭터 그림의 자리(ImageRect)는 이번 장에 · 틀의 크기(Size)는 다음 장에 적용된다.
	--  그러면 동작의 장이 바뀔 때마다 한 장씩 「새 그림이 앞 장의 크기로 늘어나거나 눌린 채」 그려진다 — 크기가 크게 다른 장 사이(기술이 끝나 서는 자세로 돌아올 때)에서 크게 튄다.
	--  (사용자 2026-10-10의 영상 bug.mp4: "애니메이션 종료시점이랑 돌아오는게 연결이 안되서 엄청나게 이상하게 튕기는 현상". 시험으로 확인: 같은 값을 RenderStepped에서 넣으면 어긋나고 BindToRenderStep에서 넣으면 맞는다.)
	local connections = {}
	local STEP_NAME = "LuneTitle"
	pcall(function()
		RunService:UnbindFromRenderStep(STEP_NAME)
	end)
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value - 1, function(dt)
		clock += dt
		-- 구름: 왼쪽으로 흘러가고, 한 장이 지나가면 뒤에 이어 붙는다
		local off = (clock * CLOUD_SPEED) % T.clouds.w
		clouds[1].Position = UDim2.fromOffset(-math.floor(off), 0)
		clouds[2].Position = UDim2.fromOffset(T.clouds.w - math.floor(off), 0)
		-- 달가루: 천천히 떠오르며 흔들리고, 위에서 사라졌다가 땅에서 다시 생긴다
		for _, d in dust do
			d.y -= d.speed * dt
			d.life += dt * 0.25
			if d.y < 8 then
				d.y = GROUND - 2
				d.x = rng:NextNumber(0, G.VIEW_W)
				d.life = 0
			end
			d.frame.Position = UDim2.fromOffset(math.floor(d.x + math.sin(clock * 0.8 + d.sway) * 3), math.floor(d.y))
			d.frame.BackgroundTransparency = 0.25 + 0.5 * math.abs(math.sin(clock * 1.3 + d.sway))
		end
		-- 제목은 처음에 천천히 나타난다
		logo.ImageTransparency = math.clamp(1 - (clock - 0.3) / 1.2, 0, 1)
		-- 단계를 바꿀 때의 어둠
		if shadeT < 1 then
			shadeT = math.min(1, shadeT + dt / (if shadeTo == 1 then FADE * 1.6 else FADE))
			shade.BackgroundTransparency = shadeFrom + (shadeTo - shadeFrom) * shadeT
		end
		if stageStep then
			stageStep(dt)
		end
	end)
	table.insert(connections, UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox() or busy then
			return
		end
		if stageKey then
			stageKey(input.KeyCode)
		end
	end))
	local unResize = Stage.onResize(function()
		if over.Parent and stagePlace then
			stagePlace()
		end
	end)
	table.insert(connections, { Disconnect = function() unResize() end }) -- (닫을 때 함께 뺀다)

	shadeFrom, shadeTo, shadeT = 0, 1, 0
	shade.BackgroundTransparency = 0
	if io.skipLoading then
		showSelect(nil) -- 게임 안에서 돌아온 것: 불러올 것이 없다
	else
		showLoading()
	end
	while not result do
		task.wait()
	end
	for _, c in connections do
		c:Disconnect()
	end
	RunService:UnbindFromRenderStep(STEP_NAME)
	Title.root, Title.over = root, over -- 게임 화면이 그려질 때까지 그대로 둔다 — 부른 쪽이 close()로 닫는다
	return result
end

function Title.close()
	if Title.root then
		Title.root:Destroy()
		Title.root = nil
	end
	if Title.over then
		Title.over:Destroy()
		Title.over = nil
	end
end

return Title
