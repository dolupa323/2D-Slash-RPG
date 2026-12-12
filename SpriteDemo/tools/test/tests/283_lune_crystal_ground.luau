-- 「달의 계승자」 — 무니의 달 수정 · 치유의 샘은 땅에 선다(2026-12-13 S743 — sim/bosspat.luau의 settleY · sim/room.luau의 place · 화면 cast.luau의 g.settleY):
--  모든 맵을 쓸어 찾았다: 뛰는 동안 놓으면 그 높이에 뜬 채 있었다(맵 28곳에서 잡힘 — 달 수정 60초 · 샘 20초).
--  ① 뛰는 동안 놓아도 바로 아래의 땅 · 발판 위 ② 땅에 서서 놓으면 전과 같다 ③ 발밑이 뚫렸거나 땅이 240점보다 아래면 그 높이 그대로
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local BossPat = req("ReplicatedStorage/shared/lune/sim/bosspat")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")

local sc = { w = 12, h = 20, rows = {}, spawn = { x = 24, y = 16 }, mobs = {}, portals = {} }
for i = 1, 20 do
	sc.rows[i] = "............"
end
sc.rows[6] = "..====......"
sc.rows[20] = "########...."
eq(BossPat.settleY(sc, 60, 50), 80, "발판 위에서 뛰는 동안 → 그 발판(80)")
eq(BossPat.settleY(sc, 60, 80), 80, "발판에 서 있으면 그 자리")
eq(BossPat.settleY(sc, 110, 100), 304, "발판이 없는 데 → 아래의 땅(304)")
eq(BossPat.settleY(sc, 110, 40), 40, "땅이 240점보다 아래면 그 높이 그대로")
eq(BossPat.settleY(sc, 170, 200), 200, "발밑이 뚫린 곳이면 그 높이 그대로")
eq(BossPat.settleY(nil, 10, 20), 20, "맵이 없으면 그대로")

-- 모든 사냥터: 땅에서 60점 뛰어오른 자리에서 놓는다 → 땅 위
local n, bad = 0, 0
for key, scene in SCENES.scenes do
	if #(scene.mobs or {}) > 0 and not string.find(key, "#", 1, true) then
		local room = Room.new(key, scene, Random.new(1))
		local h = Hero.new(1, "mooni")
		for _, id in { "mn_crystal", "mn_plant_g" } do
			h.x, h.y, h.dir = scene.spawn.x, scene.spawn.y - 60, 1
			if not P.solidBox(scene, h.x, h.y) then
				room.placed = {}
				room:place(h, id, 1, { hits = {}, kills = {} })
				local o = if id == "mn_crystal" then room.crystals[#room.crystals] else room.placed[1]
				n += 1
				local k1, k2 = P.cell(scene, math.floor((o.x - 5) / 16), math.floor(o.y / 16)), P.cell(scene, math.floor((o.x + 4) / 16), math.floor(o.y / 16))
				if o.y % 16 ~= 0 or not (k1 == "#" or k1 == "=" or k2 == "#" or k2 == "=") then
					bad += 1
				end
			end
		end
	end
end
expect(n > 200, "놓아 본 수 " .. n)
eq(bad, 0, "모든 사냥터: 뛰는 동안 놓아도 땅 위에 선다")
