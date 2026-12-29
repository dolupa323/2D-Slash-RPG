-- 「달의 계승자」 — 빛 효과(2026-12-29 S890 — 공방 design/light.js · client/lune/lightView.luau)
--  사용자: "현재랑 똑같은 플레이감각이어야해 갑자기 느려지거나 하면안되거든?" · "그리고 pixelcore 빛작업하던거 로블록스에서 구현하는거 마저 작업해보자 / 그리고 on, off 할수있게"
--  보는 것: ① 자료(모든 맵 · 판 · 조각이 판 안에 · 움직이는 빛의 네모가 조각을 벗어나지 않는다) ② 켬 / 끔(PC는 켬 · 폰은 끔으로 시작 · 설정 창의 단추 · 저장)
--   (S892 · S896) 땅과 뜬 발판의 새 그림은 장면의 그림 그 자체 — 빛은 얹기만 한다: 땅 그림 아래의 띠가 켜면 빛 받은 색 · 끄면 본디 색
--   ③ 끄면 아무것도 남지 않는다 ④ 맵을 옮기면 막 뒤에서 이미 다 켜져 있다 — 막이 걷힌 뒤에 바뀌는 것이 없다(S896 사용자 "포탈타서 이동하면 래거시가 나오고 … 빛이 갑자기 켜져") ⑤ 몸 · 스킬 · 등을 단 몬스터 ⑥ 느려지면 낮춘다 ⑦ 맵을 옮겨 다녀도 쌓이지 않는다 · 오류 없음
local LIGHT = req("ReplicatedStorage/shared/lune/data/light.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
-- ---------- ① 자료 ----------
do
	local n, miss = 0, {}
	for key, sc in SCENES.scenes do
		if sc.ground and #sc.ground > 0 and sc.props then
			n += 1
			if not LIGHT.maps[key] and not LIGHT.maps[LIGHT.like[key] or ""] then
				table.insert(miss, key)
			end
		end
	end
	eq(#miss, 0, "땅이 있는 맵은 모두 빛이 있다: " .. table.concat(miss, " "))
	expect(n >= 270, "맵 " .. n)
	for _, p in LIGHT.pages do
		expect(ASSETS[p] and ASSETS[p] ~= "", p .. ": 올라가 있다")
	end
	local r = LIGHT.rule.spot.r
	local bad = 0
	for key, m in LIGHT.maps do
		local sc = SCENES.scenes[key]
		-- 다시 찍은 땅(S892): base의 조각들이 맵의 맨 아랫줄까지 가로로 빈틈없이 닿는다 · 그 아래로 이어지는 색이 있다
		local wide = 0
		for _, p in m.base do
			if p[7] + p[5] == m.h then
				wide += p[4]
			end
		end
		if wide ~= m.w or not m.deep or #m.deep ~= 3 then
			bad += 1
		end
		if sc.w * 16 ~= m.w or sc.h * 16 ~= m.h then
			bad += 1
		end
		for _, list in { m.base, m.lamp, m.rev } do
			for _, p in list do
				if p[2] < 0 or p[3] < 0 or p[2] + p[4] > 1024 or p[3] + p[5] > 1024 or p[4] < 1 or p[5] < 1 then
					bad += 1
				end
			end
		end
		local at = 0
		for _, p in m.rev do -- 가운데가 놓일 수 있는 가로가 맵을 빈틈없이 덮고, 그 어디에서도 네모가 조각 안이다
			if p[8] ~= at or p[6] > p[8] - r or p[6] + p[4] < p[9] + r then
				bad += 1
			end
			at = p[9]
		end
		if #m.rev > 0 and at ~= m.w then
			bad += 1
		end
	end
	eq(bad, 0, "조각의 자리가 모두 맞다")
	eq(Account.cleanSound({ music = 5, sfx = 5, on = true, light = false }).light, false, "저장: 끔")
	eq(Account.cleanSound({ music = 5, sfx = 5, on = true, light = true }).light, true, "저장: 켬")
	eq(Account.cleanSound({ music = 5, sfx = 5, on = true, light = 3 }).light, nil, "저장: 모르는 값은 버린다")
end

for _, mode in { "PC", "폰" } do
	local g = SCREEN_GAME({ seed = 349, who = "riven", levels = { riven = 200, mooni = 200 }, before = function(rig)
		if mode == "폰" then
			rig.touchMode(true)
			rig.resize(832, 419)
		end
	end })
	local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
	local ME = rig.player
	local LV, VO = g.creq("Client/lune/lightView"), g.creq("Client/lune/viewOpts")
	local RULE = g.creq("ReplicatedStorage/shared/lune/data/light.generated").rule
	RULE.guard.fps = 0
	local function closeAll()
		for _ = 1, 9 do
			if not Windows.closeTop() then
				break
			end
		end
		rig.run(0.2)
	end
	rig.run(3)
	closeAll()
	local s = g.session()
	s.trust, s.hero.god = true, true
	-- 화면에 놓인 빛의 것: 맵의 조각 · 몸의 시트
	local function count(): (number, number)
		local group = state.view.world:FindFirstChild("Light")
		local a = if group and LV.level > 0 then #group:GetChildren() else 0
		local b = 0
		for _, sp in { state.sprite, table.unpack((function()
			local out = {}
			for _, m in state.mobs.mobs do
				table.insert(out, m.sprite)
			end
			return out
		end)()) } do
			if sp.lit then
				b += 1
			end
		end
		return a, b
	end
	World.jump(ME, "r2b1")
	rig.run(5)
	closeAll()
	if mode == "폰" then
		eq(VO.lightOn(), false, "폰: 처음에는 끔")
		eq(LV.level, 0, "폰: 끈 채로 시작")
		local a, b = count()
		eq(a + b, 0, "폰: 아무것도 놓지 않았다")
		eq(#LV.pagesOf("r2b1"), 0, "폰: 그림도 받지 않는다")
	else
		eq(VO.lightOn(), true, "PC: 처음에는 켬")
		eq(LV.level, 3, "PC: 모두 켠 채로 시작")
	end
	-- 땅 그림 아래의 띠: 켜면 다시 찍은 땅의 색 · 끄면 본디 색(S892)
	local function deep(): (Color3, Color3)
		local n = LV.now()
		return state.view.world:FindFirstChild("Ground"):FindFirstChild("Deep").BackgroundColor3, Color3.fromRGB(n.map.deep[1], n.map.deep[2], n.map.deep[3])
	end
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01
	end
	local base0 = LV.now().deepC
	do
		local a, b = deep()
		expect(same(a, if mode == "PC" then b else base0) and not same(b, base0), mode .. ": 땅 아래의 띠")
	end
	-- 설정 창의 단추(「빛 효과」 줄의 오른쪽 끝): 오른쪽 줄에 선 켜짐 / 꺼짐 단추를 위에서부터 — 다른 사람의 스킬 효과 · 내 피해 숫자 · 빛 효과 · 이름표의 길드
	local PT = g.creq("Client/modules/ui/pixelText")
	local function press(): boolean
		local at, right = {}, 0
		for fr, t in PT.Texts() do
			if (t == "켜짐" or t == "꺼짐") and fr.Parent then
				local ok, l = pcall(rig.layout, fr)
				if ok and l.ax > 0 then
					table.insert(at, l)
					right = math.max(right, l.ax)
				end
			end
		end
		local col = {}
		for _, l in at do
			if l.ax > right - 40 then
				table.insert(col, l)
			end
		end
		table.sort(col, function(a, b)
			return a.ay < b.ay
		end)
		eq(#col, 4, mode .. ": 오른쪽 줄의 단추 넷")
		if not col[3] then
			return false
		end
		rig.press(col[3].ax + 4, col[3].ay + 4)
		rig.run(0.5)
		return true
	end
	Windows.open("sound", nil, true)
	rig.run(0.4)
	if mode == "PC" then
		expect(press(), "PC: 단추를 눌러 끈다")
		eq(VO.lightOn(), false, "PC: 꺼졌다")
		eq(LV.level, 0, "PC: 단계 0")
		local a, b = count()
		eq(b, 0, "PC: 몸의 시트도 걷혔다")
		expect(same((deep()), base0), "PC: 끄면 땅 아래의 띠도 본디 색")
		eq(state.view.world:FindFirstChild("Light").Visible, false, "PC: 맵의 빛이 안 보인다")
		rig.run(1)
		eq(World.session(ME).acct.sound.light, false, "PC: 저장됐다")
		a = nil
	end
	expect(press(), mode .. ": 단추를 눌러 켠다")
	eq(VO.lightOn(), true, mode .. ": 켜졌다")
	rig.run(1)
	eq(World.session(ME).acct.sound.light, true, mode .. ": 켠 것이 저장됐다")
	closeAll()
	rig.run(1)
	eq(LV.level, RULE.levels[if mode == "PC" then "pc" else "touch"], mode .. ": 단계")
	local now = LV.now()
	eq(now.seen, 1, mode .. ": 다 밝아졌다")
	do
		local a, b = deep()
		expect(same(a, b), mode .. ": 켜면 땅 아래의 띠가 새 땅의 색")
	end
	for _, e in now.pieces.base do
		expect(e.o.ImageTransparency == 0 and e.o.Image ~= "", mode .. ": 달빛의 조각이 보인다")
	end
	local _, lit = count()
	expect(state.sprite.lit ~= nil and lit >= 5, mode .. ": 나와 몬스터가 빛을 받는다 " .. lit)
	expect(now.n >= 1, mode .. ": 여우의 꼬리불이 둘레를 비춘다 " .. now.n)
	-- 새 장면: 놓는 그 순간 이미 그림이 걸리고 밝다(막이 이 그림들을 기다린다) · 막이 닫혀 있든 걷히든 달라지는 것이 없다
	LV.enter(state.view, "r2b1")
	local function shape(): string
		local out = {}
		for _, list in { LV.now().pieces.base, LV.now().pieces.lamp } do
			for _, e in list do
				table.insert(out, e.o.Image .. (if list == LV.now().pieces.base then tostring(e.o.ImageTransparency) else ""))
			end
		end
		return table.concat(out, " ")
	end
	local before = shape()
	for _, e in LV.now().pieces.base do
		expect(e.o.Image ~= "" and e.o.ImageTransparency == 0, mode .. ": 막 뒤에서 이미 켜져 있다")
	end
	LV.update(0.03, state.sprite, "riven", 1, false, state.mobs, state.others, true)
	LV.update(0.03, state.sprite, "riven", 1, false, state.mobs, state.others, false)
	eq(shape(), before, mode .. ": 막이 걷힌 뒤에 바뀌는 것이 없다")
	-- 막이 기다리는 그림에 빛의 판이 모두 들어 있다(움직이는 빛 · 몬스터의 몸까지)
	do
		local have = {}
		for _, id in g.creq("Client/lune/curtain").images({ g.creq("Client/lune/stage").gui }) do
			have[id] = true
		end
		local need, miss2 = LV.pagesOf("r2b1"), 0
		for _, id in need do
			if not have[id] then
				miss2 += 1
			end
		end
		expect(#need >= 2, mode .. ": 이 맵의 빛 판 " .. #need)
		eq(miss2, 0, mode .. ": 막이 빛 그림도 다 기다린다")
	end
	-- 스킬: 내 자리가 밝아졌다 꺼진다
	rig.run(1)
	for _ = 1, 16 do
		LV.update(0.03, state.sprite, "riven", 1, true, state.mobs, state.others, false)
	end
	expect(state.sprite.lit.flash >= 0.99, mode .. ": 스킬을 쓰는 동안 빛난다")
	local mine = false
	for _, sp in LV.now().spots do
		mine = mine or (sp.key == state.sprite and sp.o.Visible)
	end
	expect(mine, mode .. ": 땅에도 비친다")
	for _ = 1, 20 do
		LV.update(0.03, state.sprite, "riven", 1, false, state.mobs, state.others, false)
	end
	eq(state.sprite.lit.flash, 0, mode .. ": 끝나면 꺼진다")
	-- 옮겨 다니기: 층 하나에 빛 묶음은 하나 · 오류 없음
	for _, key in { "town", "hunt", "r5t", "r9a1", "r7a1", "ct", "r2b1" } do
		World.jump(ME, key)
		rig.run(4)
		local k = 0
		for _, c in state.view.world:GetChildren() do
			if c.Name == "Light" then
				k += 1
			end
		end
		eq(k, 1, mode .. " " .. key .. ": 빛 묶음 하나")
		eq(LV.level, 3, mode .. " " .. key .. ": 켜져 있다")
	end
	-- 채널 · 따로 된 방의 이름(r2b1#c2)에서도 그 맵의 빛
	LV.enter(state.view, "r2b1#c2")
	expect(LV.now() ~= nil and #LV.now().map.lamps > 5, mode .. ": 채널 2에서도 켜진다")
	-- 느려지면 한 단계씩 낮춘다(구운 맵 빛 아래로는 아니다)
	RULE.guard.fps = 48
	for _ = 1, 60 * 12 do
		LV.update(1 / 20, state.sprite, "riven", 1, false, state.mobs, state.others, false)
	end
	eq(LV.level, 1, mode .. ": 초당 20장이면 1단계까지 낮춘다")
	expect(state.sprite.lit == nil, mode .. ": 낮추면 몸의 시트를 걷는다")
	eq(#rig.order, 0, mode .. ": 화면 오류가 없다 " .. tostring(rig.order[1]))
end
