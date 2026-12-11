-- 받지 못한 그림을 다시 받는다(2026-12-11 S723 — client/lune/imgRetry.luau · warm.luau · sprite.luau · curtain.luau)
--  디스코드 🐛버그・제보 「몬스터가 투명화물약먹었어요」: 사냥터의 몬스터가 한 시간 넘게 보이지 않다가 다시 접속하니 보였다.
--  로블록스는 받기에 실패한 그림 주소를 접속 내내 다시 받지 않는다 → 주소 끝에 「&retry=n」을 붙인 새 주소로 바꿔 다시 받는다.
--  보는 것: ① 실패 → 화면의 그 그림이 모두 &retry=1로 · 또 실패 → &retry=2 · 3번까지만
--   ② 처음 주소로 새로 지은 그림이 또 실패를 알리면 이미 다시 받은 주소로(횟수를 쓰지 않는다)
--   ③ 그 뒤로 새로 짓는 캐릭터 그림(Sprite) · 판 조각(Warm.piece)은 새 주소를 쓴다 · 화면에 새로 붙는 그림 · 장면의 그림 목록(Curtain.images)도 고친다
--   ④ 판 조각이 WAIT초 넘게 그려지지 않으면 받아졌는지 묻는다(그려지면 묻지 않는다)
--   ⑤ rbxassetid가 아닌 것 · 실패가 아닌 결과는 건드리지 않는다

local function label(image)
	return {
		Image = image,
		IsA = function(_, c)
			return c == "ImageLabel"
		end,
	}
end
local function fakeRoot(list)
	local added = {}
	return {
		GetDescendants = function()
			return list
		end,
		DescendantAdded = {
			Connect = function(_, fn)
				table.insert(added, fn)
			end,
		},
		add = function(d)
			table.insert(list, d)
			for _, fn in added do
				fn(d)
			end
		end,
		hooks = added,
	}
end

runTest("실패한 그림은 &retry=n의 새 주소로 — 화면의 그 그림이 모두 바뀐다", function()
	local ImgRetry = req("Client/lune/imgRetry")
	ImgRetry.reset()
	local base = "rbxassetid://111"
	local a, b, other = label(base), label(base), label("rbxassetid://222")
	local root = fakeRoot({ a, b, other })
	ImgRetry.root = function()
		return root
	end
	eq(ImgRetry.of(base), base, "실패 전에는 처음 주소 그대로")
	eq(ImgRetry.fail(base), 2, "그 그림을 쓰는 둘을 바꿨다")
	eq(a.Image, base .. "&retry=1", "첫째 그림 → &retry=1")
	eq(b.Image, base .. "&retry=1", "둘째 그림 → &retry=1")
	eq(other.Image, "rbxassetid://222", "다른 그림은 그대로")
	eq(ImgRetry.of(base), base .. "&retry=1", "of = 새 주소")
	eq(#ImgRetry.log, 1, "다시 받은 것을 적었다")
	expect(#warnings == 1 and string.find(warnings[1], "다시 받는다", 1, true) ~= nil, "오류 보고에 남긴다: " .. tostring(warnings[1]))
	-- 새 주소도 실패 → &retry=2(새 주소로 알려 와도 · 처음 주소로 남은 그림도 함께)
	local late = label(base)
	root.add(late) -- (붙을 때 고친다 — 아래 시험에서 따로 본다)
	late.Image = base -- 일부러 처음 주소로 되돌린다
	eq(ImgRetry.fail(base .. "&retry=1"), 3, "새 주소 둘 + 처음 주소 하나")
	eq(a.Image, base .. "&retry=2", "&retry=2")
	eq(late.Image, base .. "&retry=2", "처음 주소로 남은 그림도 &retry=2")
	eq(ImgRetry.of(base), base .. "&retry=2", "of = &retry=2")
	ImgRetry.fail(base .. "&retry=2")
	eq(ImgRetry.of(base), base .. "&retry=3", "&retry=3")
	eq(ImgRetry.fail(base .. "&retry=3"), 0, "MAX(3)번을 넘으면 더 바꾸지 않는다")
	eq(ImgRetry.of(base), base .. "&retry=3", "마지막 주소 그대로")
	eq(#ImgRetry.log, ImgRetry.MAX, "다시 받은 것 MAX번")
end)

runTest("처음 주소로 새로 지은 그림의 실패 → 이미 다시 받은 주소로(횟수를 쓰지 않는다)", function()
	local ImgRetry = req("Client/lune/imgRetry")
	ImgRetry.reset()
	local base = "rbxassetid://333"
	local list = { label(base) }
	local root = fakeRoot(list)
	ImgRetry.root = function()
		return root
	end
	ImgRetry.fail(base)
	local fresh = label(base) -- (붙을 때 고치는 길을 거치지 않고 생긴 것 — 장면의 그림은 이름 · 부모를 먼저 놓고 그림을 나중에 적는다)
	table.insert(list, fresh)
	eq(ImgRetry.fail(base), 1, "처음 주소를 쓰는 그림 하나를 바꿨다")
	eq(fresh.Image, base .. "&retry=1", "→ 이미 다시 받은 주소")
	eq(#ImgRetry.log, 1, "다시 받은 횟수는 그대로 1번")
	eq(ImgRetry.of(base), base .. "&retry=1", "of는 그대로 &retry=1")
end)

runTest("rbxassetid가 아닌 것 · 실패가 아닌 결과는 건드리지 않는다", function()
	local ImgRetry = req("Client/lune/imgRetry")
	ImgRetry.reset()
	local list = { label("") }
	ImgRetry.root = function()
		return fakeRoot(list)
	end
	eq(ImgRetry.fail(""), 0, "빈 주소")
	eq(ImgRetry.fail(nil), 0, "nil")
	eq(ImgRetry.fail("http://example.com/x.png"), 0, "다른 꼴의 주소")
	eq(#ImgRetry.log, 0, "다시 받은 것 없음")
	expect(ImgRetry.bad(Enum.AssetFetchStatus.Failure), "Failure = 실패")
	expect(ImgRetry.bad(Enum.AssetFetchStatus.TimedOut), "TimedOut = 실패")
	expect(not ImgRetry.bad(Enum.AssetFetchStatus.Success), "Success는 실패가 아니다")
	expect(not ImgRetry.bad(Enum.AssetFetchStatus.Loading), "Loading은 실패가 아니다")
	-- 다시 받은 그림이 없으면 fix는 아무것도 하지 않는다(장면마다 모든 그림을 지나가므로 가볍게)
	local l = label("rbxassetid://444")
	eq(ImgRetry.fix(l), false, "다시 받은 그림이 없다")
	eq(l.Image, "rbxassetid://444", "그대로")
end)

runTest("다시 받은 뒤 — 화면에 새로 붙는 그림 · 장면의 그림 목록도 새 주소로", function()
	local ImgRetry = req("Client/lune/imgRetry")
	ImgRetry.reset()
	local base = "rbxassetid://555"
	local root = fakeRoot({ label(base) })
	ImgRetry.root = function()
		return root
	end
	eq(#root.hooks, 0, "다시 받기 전에는 화면을 지켜보지 않는다")
	ImgRetry.fail(base)
	eq(#root.hooks, 1, "다시 받은 뒤로 화면에 새로 붙는 그림을 본다")
	ImgRetry.fail("rbxassetid://556")
	eq(#root.hooks, 1, "한 번만 잇는다")
	local win = label(base) -- 창이 ASSETS의 처음 주소로 지은 그림
	root.add(win)
	eq(win.Image, base .. "&retry=1", "붙자마자 새 주소로")
	local frame = { IsA = function() return false end }
	root.add(frame) -- (그림이 아닌 것)
	expect(true, "그림이 아닌 것이 붙어도 괜찮다")
	-- 장면의 그림 목록: 처음 주소로 지은 땅 그림을 새 주소로 고치고 센다(그 전에는 처음 주소가 「끝내 오지 않은 그림」으로 빠져 영영 비었다)
	local Curtain = req("Client/lune/curtain")
	local ground = label(base)
	ground.IsDescendantOf = function()
		return false
	end
	local sceneRoot = {
		GetDescendants = function()
			return { ground }
		end,
	}
	local list = Curtain.images({ sceneRoot })
	eq(ground.Image, base .. "&retry=1", "땅 그림을 새 주소로 고쳤다")
	eq(list[1], base .. "&retry=1", "목록에도 새 주소")
end)

runTest("캐릭터 그림 · 판 조각은 새 주소를 쓴다 · 그려지지 않은 조각은 WAIT초 뒤에 묻는다", function()
	local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
	local gui = { Name = "LuneStage" }
	local stageMock = { gui = gui }
	function stageMock.image(parent, name)
		return { Name = name, Parent = parent, Visible = false, ZIndex = 1, ImageTransparency = 0, Image = "" }
	end
	MOCK("Client/lune/stage", stageMock)
	local ImgRetry = req("Client/lune/imgRetry")
	local Sprite = req("Client/lune/sprite")
	local Warm = req("Client/lune/warm")
	ImgRetry.reset()
	ImgRetry.root = function()
		return fakeRoot({})
	end
	local pages = Sprite.pagesOf("thiefboss")
	expect(#pages >= 1, "도둑 두목의 판")
	local page = pages[1]
	-- 판 하나를 받지 못했다 → 그 뒤로 짓는 그림은 새 주소
	ImgRetry.fail(page)
	local s = Sprite.new({ Name = "layer" }, "thiefboss", 2)
	local usesPage = false
	for _, f in ASSETS do
		if f == page .. "&retry=1" then
			usesPage = true
		end
	end
	expect(not usesPage, "(ASSETS에는 처음 주소만 있다)")
	local seen = {}
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" then
			seen[inst.Image] = inst
		end
	end
	expect(seen[page .. "&retry=1"] ~= nil, "판 조각 = 새 주소")
	expect(seen[page] == nil, "판 조각에 처음 주소는 없다")
	local img = s.label.Image
	expect(img ~= page, "캐릭터 그림에 처음 주소를 쓰지 않는다: " .. tostring(img))
	-- 그려지지 않은 조각: WAIT초 넘게 서지 않으면 묻는다 · 그려진 조각은 묻지 않는다
	local asked = {}
	ImgRetry.ask = function(p)
		table.insert(asked, p.Image)
	end
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" then
			inst.IsLoaded = inst.Image ~= page .. "&retry=1" -- 이 판만 그려지지 않는다
		end
	end
	advance(2.1) -- 처음 훑기: 그려지지 않은 것을 적어 둔다
	eq(#asked, 0, "바로 묻지 않는다")
	advance(ImgRetry.WAIT + 2.1)
	eq(#asked, 1, "WAIT초 넘게 그려지지 않은 조각 하나만 묻는다")
	eq(asked[1], page .. "&retry=1", "물은 것 = 그려지지 않은 판")
	advance(2.1)
	eq(#asked, 1, "물은 뒤 곧바로 또 묻지 않는다(WAIT초마다)")
	for _, inst in CREATED do
		if inst.ClassName == "ImageLabel" and inst.Name == "Page" then
			inst.IsLoaded = true
		end
	end
	advance(ImgRetry.WAIT * 3)
	eq(#asked, 1, "그려지면 더 묻지 않는다")
end)

finish()
