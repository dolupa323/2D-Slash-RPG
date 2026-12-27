-- 「달의 계승자」 — 디스코드 🐛버그・제보 「별똥별」(2026-12-12): "버?그인지는 모르겠는데 공중에 스폰 되네요 자꾸" · "캐릭터가 있던 높이에 스폰 되던디"
--  별똥별 조각은 사냥 중인 사람의 곁에 6 ~ 10분에 한 번 떨어진다. 그 순간의 몸의 높이에 놓여, 뛰어오른 때에 떨어지면 공중에 떠 있었다(줍지 못하면 「놓침」으로도 적혔다)
--  → 발밑의 땅 위(Room:standUnder). 모든 사냥터의 몬스터 자리에서 · 2단 점프로 오르는 높이까지 · 발판 끝에서도 본다
local sent = nil
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, _player, v)
		if name == "Bait" and v.x then
			sent = v
		end
	end,
	FireAllClients = function() end, OnServer = function() end, OnClient = function() end, FireServer = function() end, Invoke = function() end,
})
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
local Rune = req("ReplicatedStorage/shared/lune/sim/rune")
local Guard = req("ServerScriptService/server/lune/modules/macroGuard")
local RG = req("ServerScriptService/server/lune/modules/runeGuard")
local rooms = {}
RG.bind({ roomFor = function(s)
	return rooms[s.scene]
end })
local maps, drops, inAir = 0, 0, 0
for key, scene in SCENES.scenes do
	if Guard.huntScene(key) and not scene.sea then
		maps += 1
		rooms[key] = Room.new(key, scene, Random.new(3))
		for i, m in scene.mobs do
			if i % 3 == 1 then
				for _, up in { 0, 25, 60, 95 } do
					local x, y = m.x, m.y
					if not P.solidBox(scene, x, y - up) then
						local now = 1700000000 + math.floor(clock.now) -- (서버의 모듈이 보는 시계 — mock.luau osMock)
						local st = Macro.new(now, nil)
						st.kills = { now, now, now, now }
						for dx = -40, 40, 8 do
							Macro.onMove(st, x + dx, y, now)
						end
						local s = { player = {}, macro = st, hero = { x = x, y = y - up, alive = true }, scene = key }
						RG.tick(s, key)
						s.rune.bait.nextAt = now
						sent = nil
						RG.tick(s, key)
						if sent then
							drops += 1
							-- 땅 위인가: 바로 밑이 막힌 칸 · 발판이고 몸이 들어간다
							local under = P.cell(scene, math.floor(sent.x / 16), math.floor(sent.y / 16))
							local onGround = sent.y % 16 == 0 and (under == "#" or under == "=") and not P.solidBox(scene, math.clamp(sent.x, 8, scene.w * 16 - 8), sent.y)
							if not onGround then
								inAir += 1
							end
							expect(onGround, ("%s: (%d, %d)에서 %d도트 떠 있을 때의 별똥별이 땅 위에(%d, %d · %s)"):format(key, x, y, up, sent.x, sent.y, under))
						else
							expect(false, ("%s: 별똥별이 떨어졌다(%d, %d · %d)"):format(key, x, y, up))
						end
					end
				end
			end
		end
	end
end
expect(maps > 50 and drops > 1000, ("사냥터 %d장 · 별똥별 %d개"):format(maps, drops))
print(("    사냥터 %d장 · 별똥별 %d개 · 공중에 놓인 것 %d개"):format(maps, drops, inAir))

-- 발밑이 뚫린 곳을 지나는 중이면 그때는 떨어지지 않고 1초 뒤에 다시
do
	local scene = { w = 20, h = 10, rows = {}, mobs = {}, spawn = { x = 40, y = 128 } }
	for ty = 1, 10 do
		scene.rows[ty] = if ty >= 9 then "######........######" else "...................."
	end
	local room = setmetatable({ scene = scene }, { __index = Room })
	local x, y = room:standUnder(160, 60)
	expect(x == nil and y == nil, "구덩이 위에는 땅이 없다")
	x, y = room:standUnder(60, 40)
	expect(x == 60 and y == 128, "뛰어오른 사람의 땅")
	x, y = room:standUnder(99, 128) -- 발판 끝에 발 하나만 걸쳤다
	expect(y == 128 and x < 96, ("발 하나만 걸친 사람도 그 발판(%s, %s)"):format(tostring(x), tostring(y)))
end
