-- 「달의 계승자」 — 캐릭터 그림판을 미리 받아 띄워 두기(2026-12-05 S643 — client/lune/warm.luau · sprite.luau의 Sprite.new)
--  사용자: "보스 왜이렇게 깜빡거리냐 보스전하면 계속 보스 나왔다가 안나왔다가 … 동작 전환할때 로드속도가 안나오는거같은데 최적화를 좀 해야겠는데 방식을"
--  까닭: 보스 하나의 장이 그림판 16 ~ 31장에 흩어져(키 순서로 섞어 채웠다) 동작이 바뀔 때마다 아직 받지 않은 판으로 넘어갔다.
--  보는 것: ① 판을 캐릭터끼리 모았다 — 보스 하나가 쓰는 판의 수(용암 거인 말고 4장 이하 — 12-08 S678 동작 사이를 잇느라 Aether의 장을 더 써서 3 → 4) · 영웅 2장 이하
--   ② 그림이 생기면 그 캐릭터의 판을 모두 1점짜리 조각으로 띄운다(판마다 하나 · 같은 판을 두 번 놓지 않는다) · 실루엣 그림은 실루엣 판
--   ③ 같은 캐릭터의 그림이 둘이면 하나가 없어져도 판을 쥐고 있다 · 다 없어지면 LINGER초 뒤에 조각을 치운다
--   ④ 화면이 없으면(시험 · Stage.gui 없음) 아무것도 하지 않는다
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")

local gui = { Name = "LuneStage" }
local stageMock = { gui = gui }
function stageMock.image(parent, name)
	return { Name = name, Parent = parent, Visible = false, ZIndex = 1, ImageTransparency = 0, Image = "" }
end
MOCK("Client/lune/stage", stageMock)
local Sprite = req("Client/lune/sprite")
local Warm = req("Client/lune/warm")

local function pagesUsed(who, bodyOnly)
	local seen, n = {}, 0
	for name, c in CHARS.chars[who].clips do
		for _, f in (if bodyOnly and string.sub(name, 1, 3) == "fx_" then {} else c.frames) do
			if f and not seen[f[1]] then
				seen[f[1]] = true
				n += 1
			end
		end
	end
	return n
end

runTest("화면이 없으면 아무것도 하지 않는다", function()
	stageMock.gui = nil
	local before = Warm.count()
	eq(before, 0, "처음에는 쥔 판이 없다")
	Sprite.new({ Name = "layer" }, "axion", 2)
	eq(Warm.count(), before, "Stage.gui가 없으면 판을 쥐지 않는다")
	stageMock.gui = gui
	local _ = ASSETS
end)

runTest("판을 캐릭터끼리 모았다 — 보스 하나가 쓰는 판의 수", function()
	local bosses = { "sandcolossus", "towerlieutenant", "shadowarcher", "scoutcaptain", "fallenknight", "thiefboss", "sluicekeeper", "bellringer", "blackclaw", "blacktail", "sandwhale", "firstdragon", "olddragon" }
	for _, b in bosses do
		-- 2026-12-28 S876: 패턴 이펙트가 모두 새 그림(열몇 ~ 스물몇 장)이 되어 몸 4장 + 이펙트 4장까지. 실루엣은 몸의 판만 띄운다 → 쥐는 판 = 몸 x 2 + 이펙트(12장 이하 — 그 전 6 ~ 10)
		local n, body = pagesUsed(b), pagesUsed(b, true)
		expect(n >= 1 and n <= 8 and body <= 4, ("%s: 판 %d장(8장 이하 — 전에는 16 ~ 23장) · 몸 %d장(4장 이하)"):format(b, n, body))
		expect(#Sprite.pagesOf(b, true) == body, ("%s: 실루엣은 몸이 든 판만(%d장)"):format(b, body))
	end
	local lava = pagesUsed("lavagiant")
	expect(lava <= 15, ("용암 거인: 판 %d장(15장 이하 — 전에는 31장)"):format(lava))
	for _, h in { "axion", "riven", "reaper", "mooni", "salamander" } do
		expect(pagesUsed(h) <= 2, ("%s: 판 %d장(2장 이하)"):format(h, pagesUsed(h)))
	end
end)

runTest("그림이 생기면 그 캐릭터의 판을 모두 띄운다", function()
	local layer = { Name = "layer" }
	local want = Sprite.pagesOf("thiefboss")
	eq(#want, pagesUsed("thiefboss"), "pagesOf = 그 캐릭터가 쓰는 판의 수")
	for _, id in want do
		expect(string.match(id, "^rbxassetid://%d+$") ~= nil, "판마다 올린 에셋 id: " .. tostring(id))
	end
	local a = Sprite.new(layer, "thiefboss", 2)
	eq(Warm.count(), #want, "쥔 판 = 도둑 두목의 판")
	-- 조각: 판마다 하나 · 1점 · 판의 왼쪽 위 한 점
	local pieces = {}
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" then
			pieces[inst.Image] = (pieces[inst.Image] or 0) + 1
			expect(inst.Size.X.Offset == 1 and inst.Size.Y.Offset == 1, "조각의 크기 1점")
			expect(inst.ImageRectSize.X == 1 and inst.ImageRectSize.Y == 1 and inst.ImageRectOffset.X == 0 and inst.ImageRectOffset.Y == 0, "판의 왼쪽 위 한 점만 그린다(투명한 띠)")
		end
	end
	for _, id in want do
		eq(pieces[id], 1, "판마다 조각 하나: " .. id)
	end
	-- 같은 캐릭터의 그림이 하나 더 · 실루엣 그림(흰 번쩍임 · 예고 윤곽)
	local b = Sprite.new(layer, "thiefboss", 2)
	eq(Warm.count(), #want, "같은 캐릭터의 그림이 둘이어도 판은 그대로")
	local m = Sprite.new(layer, "thiefboss", 3, true)
	local masks = Sprite.pagesOf("thiefboss", true)
	eq(#masks, pagesUsed("thiefboss", true), "실루엣 판 = 몸의 장이 든 판(이펙트의 실루엣은 쓰지 않는다 — 2026-12-28 S876)")
	local both = #want + #masks
	eq(Warm.count(), both, "실루엣 판까지 쥔다")
	local function giveDestroy() -- (흉내 인스턴스에는 Destroy가 없다 — 조각을 치울 때 부른다)
		for _, inst in CREATED do
			if inst.ClassName == "ImageLabel" and rawget(inst, "Destroy") == nil then
				inst.Destroy = function(self)
					self.destroyed = true
				end
			end
		end
	end
	giveDestroy()
	-- 하나가 없어진다(부모가 없어짐 → 다음 훑기에 놓는다): 다른 하나가 있어 판은 그대로
	a.label.Parent = nil
	advance(2.5)
	eq(Warm.count(), both, "같은 캐릭터의 그림이 남아 있으면 판을 쥔다")
	-- 다 없어진다: LINGER초 동안은 쥐고, 그 뒤에 치운다
	b.label.Parent = nil
	m.label.Parent = nil
	advance(2.5)
	eq(Warm.count(), both, "다 없어진 바로 뒤에도 잠시(LINGER) 쥐고 있다")
	advance(Warm.LINGER + 3)
	eq(Warm.count(), 0, "LINGER초 뒤에 치운다")
	local gone = 0
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" and inst.destroyed then
			gone += 1
		end
	end
	eq(gone, both, "조각을 지웠다")
	-- 다시 생기면 다시 띄운다
	local c = Sprite.new(layer, "thiefboss", 2)
	giveDestroy()
	eq(Warm.count(), #want, "다시 생기면 다시 쥔다")
	c.label.Parent = nil
	advance(2.5 + Warm.LINGER + 3)
	eq(Warm.count(), 0, "다시 치운다")
end)

-- 미리 받기(2026-12-05 S644 — 사용자 "맵도, 스킬도 모든것들이 이런식으로 최적화하자": client/lune/preload.luau)
runTest("내 직업의 스킬 이펙트 판 — 직업끼리 모았다", function()
	local Preload = req("Client/lune/preload")
	local Warm, Sprite = req("Client/lune/warm"), req("Client/lune/sprite") -- (시험마다 모듈을 새로 부른다 — Preload가 쓰는 것과 같은 것)
	local most = { axion = 3, riven = 2, reaper = 3, mooni = 4, salamander = 8 }
	for cls, cap in most do
		local pages = Preload.kitPages(cls)
		expect(#pages >= 1 and #pages <= cap, ("%s: 스킬 이펙트 판 %d장(%d장 이하 — 전에는 직업 하나가 2 ~ 9장에 흩어져 있었다)"):format(cls, #pages, cap))
	end
	-- 그 직업의 이펙트(이름 머리)는 모두 그 판들 안에 있다
	local pages = {}
	for _, id in Preload.kitPages("salamander") do
		pages[id] = true
	end
	for name in CHARS.chars do
		if string.sub(name, 1, 7) == "pfx_sl_" or string.sub(name, 1, 7) == "or3_sl_" then
			for _, id in Sprite.pagesOf(name) do
				expect(pages[id] == true, "살라맨더의 이펙트 " .. name .. "의 판을 미리 받는다")
			end
		end
	end
	Preload.kit("mooni")
	eq(#Warm.groupOf("kit"), #Preload.kitPages("mooni"), "kit 무리 = 무니의 이펙트 판")
	Preload.kit("riven")
	eq(#Warm.groupOf("kit"), #Preload.kitPages("riven"), "직업이 바뀌면 그 직업의 것으로 바꾼다")
end)

runTest("장면: 지금 장면을 쥐고 이웃 장면을 미리 받는다", function()
	local Preload = req("Client/lune/preload")
	local Warm, Sprite = req("Client/lune/warm"), req("Client/lune/sprite") -- (시험마다 모듈을 새로 부른다 — Preload가 쓰는 것과 같은 것)
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	-- 모든 장면: 그림 파일을 하나 이상 찾는다(땅 · 배경) · 이웃은 있는 장면만
	local withNext, key = 0, nil
	for k in SCENES.scenes do
		local pngs = Preload.sceneImages(k)
		local sc = SCENES.scenes[k]
		if #(sc.ground or {}) > 0 or #(sc.layers or {}) > 0 then -- (감옥처럼 그림 없는 검은 방은 빼고)
			expect(#pngs >= 1, k .. ": 장면의 그림 파일을 찾는다")
		end
		local near = Preload.neighbors(k)
		for _, n in near do
			expect(SCENES.scenes[n] ~= nil and n ~= k, k .. " → " .. n .. ": 이웃은 있는 장면")
		end
		if #near > 0 then
			withNext += 1
			key = key or k
		end
	end
	expect(withNext > 100, ("문으로 이어진 장면 %d개"):format(withNext))
	-- 장면이 열렸다: 지금 장면의 그림 = scene 무리 · 이웃의 그림 = next 무리(지금 장면에 있는 것은 빼고 · 한도 안)
	local cur = Preload.sceneImages(key)
	Preload.scene(key, cur)
	eq(#Warm.groupOf("scene"), #cur, "scene 무리 = 막이 기다린 그림")
	local nxt = Warm.groupOf("next")
	expect(#nxt >= 1 and #nxt <= Preload.NEXT_PNG + Preload.NEXT_CHARS, ("next 무리 %d장(한도 %d)"):format(#nxt, Preload.NEXT_PNG + Preload.NEXT_CHARS))
	local inCur = {}
	for _, id in cur do
		inCur[id] = true
	end
	for _, id in nxt do
		expect(not inCur[id], "이웃 무리에 지금 장면의 그림은 없다")
	end
	-- 다른 장면으로: 앞 장면의 무리를 놓고 새것을 쥔다(놓은 것은 LINGER초 뒤에 치운다)
	local before = Warm.count()
	local other = Preload.neighbors(key)[1]
	Preload.scene(other, (Preload.sceneImages(other)))
	advance(Warm.LINGER + 5)
	expect(Warm.count() <= before + 60, "장면을 옮겨도 쥔 판이 쌓이지 않는다")
end)

runTest("UI의 그림 — 시작할 때 늘 쥔다", function()
	local Preload = req("Client/lune/preload")
	local Warm, Sprite = req("Client/lune/warm"), req("Client/lune/sprite") -- (시험마다 모듈을 새로 부른다 — Preload가 쓰는 것과 같은 것)
	local ui = Preload.uiImages()
	local want = { "ui_kit.png", "bossbar.png", "shop_bg.png", "font_body_o_1.png", "font_small_1.png" }
	local has = {}
	for _, id in ui do
		has[id] = true
	end
	for _, f in want do
		expect(ASSETS[f] ~= nil and has[ASSETS[f]] == true, "UI 무리에 " .. f)
	end
	local maps = 0
	for f, id in ASSETS do
		if string.sub(f, 1, 9) == "worldmap_" then
			maps += 1
			expect(has[id] == true, "UI 무리에 " .. f)
		end
	end
	expect(maps >= 8, "월드맵 그림 " .. maps .. "장")
	for f, id in ASSETS do
		if string.sub(f, 1, 6) == "chars_" or string.sub(f, 1, 7) == "ground_" then
			expect(not has[id], "UI 무리에 캐릭터 · 땅의 판은 없다: " .. f)
		end
	end
	Preload.ui()
	eq(#Warm.groupOf("ui"), #ui, "ui 무리")
end)

-- 레벨 업 효과(2026-12-10 S703 — 사용자 "레벨업 이펙트도 좀더 화려하게"): 모든 직업이 보는 그림이라 시작할 때 「fx」 무리로 쥔다 · 뒤 · 앞 두 그림
runTest("레벨 업 효과의 판 — 시작할 때 늘 쥔다", function()
	local Preload = req("Client/lune/preload")
	local Warm, Sprite = req("Client/lune/warm"), req("Client/lune/sprite")
	expect(CHARS.chars.pfx_levelup == nil and CHARS.chars.pfx_levelup_back == nil and CHARS.chars.pfx_levelhorns == nil, "옛 「LEVEL UP!」 글자 그림은 뺐다(2026-12-25 S855)")
	for _, name in { "pfx_levelmoon" } do
		local c = CHARS.chars[name]
		expect(c ~= nil and c.clips.play ~= nil, name .. "이 그림판에 있다")
		if c then
			expect(#c.clips.play.frames == 17 and c.clips.play.fps == 14, ("%s: %d장 · 1초에 %d장(1.2초)"):format(name, #c.clips.play.frames, c.clips.play.fps))
		end
	end
	local pages = Preload.commonPages()
	expect(#pages >= 1 and #pages <= 2, ("레벨 업의 판 %d장(1 ~ 2장)"):format(#pages))
	local has = {}
	for _, id in pages do
		has[id] = true
	end
	for _, name in { "pfx_levelmoon" } do
		for _, id in Sprite.pagesOf(name) do
			expect(has[id] == true, name .. "의 판을 미리 받는다")
		end
	end
	Preload.ui()
	eq(#Warm.groupOf("fx"), #pages, "fx 무리 = 레벨 업의 판")
end)

-- 2026-12-08 누수 고침(사용자 "게임이점점 무거워서 플레이시 랙이걸리는데"): 장면의 그림 목록(Curtain.images)에 Warm의 조각이 섞이면
--  「scene」 무리가 미리 받아 쥔 판(이웃 장면 · 캐릭터 · 남은 20초의 것)을 다시 쥐어 맵을 옮길 때마다 쥔 판이 쌓이기만 했다 — skip으로 Warm의 틀 아래를 뺀다
runTest("장면의 그림 목록은 Warm의 조각을 빼고 센다", function()
	local Curtain = req("Client/lune/curtain")
	-- 가짜 틀: 장면의 그림 하나 + Warm의 틀(조각 둘)
	local warmRoot = { Name = "Warm" }
	local function img(image, under)
		return {
			Image = image,
			IsA = function(_, c)
				return c == "ImageLabel"
			end,
			IsDescendantOf = function(_, x)
				return x ~= nil and x == under
			end,
		}
	end
	local kids = { img("rbxassetid://1", nil), img("rbxassetid://2", warmRoot), img("rbxassetid://3", warmRoot), img("rbxassetid://1", nil) }
	local root = {
		GetDescendants = function()
			return kids
		end,
	}
	local all = Curtain.images({ root })
	eq(#all, 3, "빼지 않으면 조각의 판까지 셋")
	local scene = Curtain.images({ root }, warmRoot :: any)
	eq(#scene, 1, "Warm의 틀을 빼면 장면의 그림 하나")
	eq(scene[1], "rbxassetid://1", "남는 것 = 장면의 그림")
	-- 장면을 셋 옮겨도 「scene」 무리는 그 장면의 그림만 쥔다(앞 장면의 것을 놓는다)
	local Preload, Warm = req("Client/lune/preload"), req("Client/lune/warm")
	Preload.scene(nil, { "rbxassetid://11" })
	Preload.scene(nil, { "rbxassetid://12" })
	Preload.scene(nil, { "rbxassetid://13" })
	local g = Warm.groupOf("scene")
	eq(#g, 1, "scene 무리 = 지금 장면의 그림만")
	eq(g[1], "rbxassetid://13", "지금 장면의 그림")
end)

finish()
