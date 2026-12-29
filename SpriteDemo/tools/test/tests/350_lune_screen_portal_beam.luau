-- 「달의 계승자」 — 포탈의 그림(2026-12-29 S895 — 공방 design/portal.js BEAM · client/lune/sceneView.luau)
--  사용자: "이정도 좋다 연하게로 적용하고 그사냥터에서 좌우로 타는포탈은 그대로 두고 이동용 포탈만 연하게로 바꿔"
--  보는 것: ① 다른 맵 · 건물로 가는 문은 모두 솟아오르는 빛 · 사냥터의 끝에서 끝으로 가는 간이 포탈은 그 전의 그림 그대로(옅기도) ② 땅 줄이 문의 발밑에 ③ 장이 저마다의 빠르기로 돈다 ④ 닫힌 문은 안 보인다 ⑤ 큰 문(던전 · 보스) ⑥ 탄다
local PORTAL = req("ReplicatedStorage/shared/lune/data/portal.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated").scenes
local BEAM = PORTAL.beam
expect(ASSETS[BEAM.img] and ASSETS[BEAM.img] ~= "" and ASSETS[BEAM.img] ~= ASSETS[PORTAL.img], "새 그림이 올라가 있다")
expect(BEAM.w * BEAM.frames <= 1024 and BEAM.foot < BEAM.h, "그림의 크기")

local g = SCREEN_GAME({ seed = 350, who = "riven", levels = { riven = 200 }, admin = true })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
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

-- 다 도는 맵: 마을 · 건물 안 · 사냥터(간이 포탈이 있는 것) · 던전의 문 · 보스의 문 · 탑
local list, warps, big = { "town", "in_elder", "r2b1", "r11t", "ct", "r7a1" }, 0, 0
for key, sc in SCENES do
	if #list < 12 and (sc.warps and #sc.warps > 0) then
		table.insert(list, key)
	end
end
for key, sc in SCENES do
	for _, p in sc.portals or {} do
		if (p.scale or 1) > 1 and big < 2 and not sc.indoor then
			big += 1
			table.insert(list, key)
			break
		end
	end
end
expect(big >= 1, "큰 문이 있는 맵도 본다")
for _, key in list do
	World.jump(ME, key)
	rig.run(3)
	closeAll()
	local v = state.view
	local seen = { 0, 0 }
	for _, pt in v.portals do
		local l, d = pt.label, pt.def
		if pt.warp then
			warps += 1
			eq(l.Image, ASSETS[PORTAL.img], key .. ": 간이 포탈은 그 전의 그림")
			eq(l.ImageRectSize.X, PORTAL.w, key .. ": 간이 포탈의 장 크기")
			expect(l.ImageTransparency > 0.5, key .. ": 간이 포탈은 전처럼 옅다")
			eq(l.Position.Y.Offset + PORTAL.h, d.y, key .. ": 간이 포탈의 자리는 그대로")
		else
			local sc = d.scale or 1
			eq(l.Image, ASSETS[BEAM.img], key .. ": 문은 솟아오르는 빛 " .. tostring(d.to))
			eq(l.ImageRectSize.X, BEAM.w, key .. ": 장의 폭")
			eq(l.ImageRectSize.Y, BEAM.h, key .. ": 장의 높이")
			eq(l.Position.Y.Offset + math.floor(BEAM.foot * sc + 0.5), d.y - (d.lift or 0), key .. ": 땅 줄이 문의 발밑에 " .. tostring(d.to))
			expect(math.abs(l.Position.X.Offset + l.Size.X.Offset / 2 - d.x) <= 1, key .. ": 문의 가운데에 " .. tostring(d.to))
			eq(l.Visible, pt.open, key .. ": 닫힌 문은 안 보인다")
		end
	end
	-- 도는 장: 시트를 벗어나지 않고 1초에 저마다의 장 수만큼
	for i = 1, 24 do
		rig.run(0.05)
		for _, pt in v.portals do
			local a = pt.art
			local at = pt.label.ImageRectOffset.X
			if at % a.w ~= 0 or at < 0 or at >= a.w * a.frames then
				seen[2] += 1
			end
			if i == 1 then
				pt.first = at
			elseif at ~= pt.first then
				pt.moved = true
			end
		end
	end
	for _, pt in v.portals do
		if not pt.moved then
			seen[1] += 1
		end
	end
	eq(seen[1], 0, key .. ": 모든 포탈이 움직인다")
	eq(seen[2], 0, key .. ": 장이 시트 안이다")
end
expect(warps >= 4, "간이 포탈도 보았다 " .. warps)

-- 문을 탄다(마을의 성문): 걸어가서 ↑
World.jump(ME, "town")
rig.run(5)
closeAll()
local gate = nil
for _, pt in state.view.portals do
	local to = SCENES[pt.def.to]
	if not gate and not pt.warp and pt.open and to and not to.indoor and not pt.def.dungeon and not pt.def.weekly then
		gate = pt.def
	end
end
expect(gate ~= nil, "마을의 성문")
state.body.x, s.hero.x = gate.x, gate.x
rig.run(0.5)
local key = g.Input.BIND.interact or g.Input.BIND.up
rig.key(key.Name, true)
rig.run(0.1)
rig.key(key.Name, false)
rig.run(5)
eq(state.sceneKey, gate.to, "새 포탈로 옮겨 간다")
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
