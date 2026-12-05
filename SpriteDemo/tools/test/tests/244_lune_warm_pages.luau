-- 「달의 계승자」 — 캐릭터 그림판을 미리 받아 띄워 두기(2026-12-05 S643 — client/lune/warm.luau · sprite.luau의 Sprite.new)
--  사용자: "보스 왜이렇게 깜빡거리냐 보스전하면 계속 보스 나왔다가 안나왔다가 … 동작 전환할때 로드속도가 안나오는거같은데 최적화를 좀 해야겠는데 방식을"
--  까닭: 보스 하나의 장이 그림판 16 ~ 31장에 흩어져(키 순서로 섞어 채웠다) 동작이 바뀔 때마다 아직 받지 않은 판으로 넘어갔다.
--  보는 것: ① 판을 캐릭터끼리 모았다 — 보스 하나가 쓰는 판의 수(용암 거인 말고 3장 이하) · 영웅 2장 이하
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

local function pagesUsed(who)
	local seen, n = {}, 0
	for _, c in CHARS.chars[who].clips do
		for _, f in c.frames do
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
		local n = pagesUsed(b)
		expect(n >= 1 and n <= 3, ("%s: 판 %d장(3장 이하 — 전에는 16 ~ 23장)"):format(b, n))
	end
	local lava = pagesUsed("lavagiant")
	expect(lava <= 14, ("용암 거인: 판 %d장(14장 이하 — 전에는 31장)"):format(lava))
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
	eq(#masks, #want, "실루엣 판도 같은 수")
	eq(Warm.count(), #want * 2, "실루엣 판까지 쥔다")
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
	eq(Warm.count(), #want * 2, "같은 캐릭터의 그림이 남아 있으면 판을 쥔다")
	-- 다 없어진다: LINGER초 동안은 쥐고, 그 뒤에 치운다
	b.label.Parent = nil
	m.label.Parent = nil
	advance(2.5)
	eq(Warm.count(), #want * 2, "다 없어진 바로 뒤에도 잠시(LINGER) 쥐고 있다")
	advance(Warm.LINGER + 3)
	eq(Warm.count(), 0, "LINGER초 뒤에 치운다")
	local gone = 0
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" and inst.destroyed then
			gone += 1
		end
	end
	eq(gone, #want * 2, "조각을 지웠다")
	-- 다시 생기면 다시 띄운다
	local c = Sprite.new(layer, "thiefboss", 2)
	giveDestroy()
	eq(Warm.count(), #want, "다시 생기면 다시 쥔다")
	c.label.Parent = nil
	advance(2.5 + Warm.LINGER + 3)
	eq(Warm.count(), 0, "다시 치운다")
end)

finish()
