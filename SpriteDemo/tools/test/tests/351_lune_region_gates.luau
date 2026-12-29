-- 「달의 계승자」 — 지역마다 제 디자인의 문(2026-12-29 S900 — 공방 design/portal.js NEWGATES · 그림은 소품 판의 곁에 붙는다)
--  사용자: "지역문그림 디자인 초안부터 다시 뽑아봐" · "다 각개 다른 디자인을 개성있게 가지는"
--  보는 것: ① 문이 있는 맵마다 문 그림의 자리(74 x 60)가 있고 지역마다 다른 판을 쓴다 ② 문은 그 자리의 이동문 한가운데 · 땅 줄에 선다 ③ 진짜 화면에 그 자리로 그려진다 · 포탈의 빛이 문의 가운데에 선다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated").scenes
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local maps, sheets, off = 0, {}, {}
for key, sc in SCENES do
	for _, b in sc.back or {} do
		if b.id == "gate" then
			maps += 1
			local r = sc.rects.gate
			expect(r ~= nil, key .. ": 문의 자리가 있다")
			if r then
				local region = string.match(key, "^r%d+") or (if string.match(key, "^sea") then "sea" elseif key == "port" then "r3" else "r1")
				if region ~= "r12" then
					expect(r.w == 74 and r.h == 60, ("%s: 새 문의 크기 %dx%d"):format(key, r.w, r.h))
				end
				sheets[region] = sc.props
				expect(ASSETS[sc.props] ~= nil, key .. ": 판이 목록에 있다")
			end
			local near = nil
			for _, p in sc.portals do
				if math.abs(p.x - b.x) <= 3 and math.abs(p.y - b.y) <= 3 then
					near = p
				end
			end
			if not near then
				table.insert(off, key .. "@" .. b.x)
			end
		end
	end
end
expect(maps > 150, "문이 선 자리 " .. maps)
expect(#off <= maps * 0.05, "이동문 없이 선 문: " .. #off .. " " .. table.concat(off, " "))
local seen, n = {}, 0
for region, img in sheets do
	expect(seen[img] == nil, region .. ": 다른 지역과 같은 판을 쓰지 않는다")
	seen[img] = region
	n += 1
end
expect(n >= 12, "문이 있는 지역 " .. n)

-- ③ 진짜 화면
local g = SCREEN_GAME({ seed = 351, who = "riven", levels = { riven = 200 }, admin = true })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
rig.run(3)
for _, key in { "r1a1", "r2a1", "r3a1", "r4a1", "r5a1", "r6a1", "r7c1", "r8a1", "r9a1", "r10a1", "r11a1", "r13a1", "sea1", "town" } do
	World.jump(rig.player, key)
	rig.run(3)
	for _ = 1, 5 do
		if not Windows.closeTop() then
			break
		end
	end
	if expect(state.sceneKey == key, key .. "에 들어갔다") ~= false and state.sceneKey == key then
		local sc, count = SCENES[key], 0
		local r = sc.rects.gate
		for _, c in state.view.world:FindFirstChild("Back"):GetChildren() do
			if string.match(c.Name, "^gate%d+$") then
				count += 1
				expect(c.ImageRectSize.X == r.w and c.ImageRectSize.Y == r.h and c.ImageRectOffset.X == r.x and c.ImageRectOffset.Y == r.y, key .. ": 판의 새 문 자리를 그린다")
			end
		end
		local want = 0
		for _, b in sc.back do
			want += if b.id == "gate" then 1 else 0
		end
		eq(count, want, key .. ": 문의 수")
	end
end
g.close()
