-- 「달의 계승자」 — 무니 「달빛 파도」: 맞는 자리 = 그림의 크기(2026-12-12 S732)
--  디스코드 🐛en-bug-report 「mooni's moonlight wave」(11-26): "verdict is more smaller then effect"
--  까닭: 파도의 그림은 땅에서 49점까지 서고 앞으로 18점 나오는데, 맞는 높이 h = 40이 땅을 가운데로 위 20 · 땅 밑 20으로 갈려 있었다
--   → 파도가 지나가는 계단 · 낮은 발판(두 칸 = 32점 위)의 적은 그림에 덮여도 맞지 않았다.
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local SUB = 1 / 60
local X, Y = 400, 176

-- 달빛 파도 한 번 → 무니에서 at점 앞 · up점 위에 발을 둔 적에게 들어간 피해
local function cast(at: number, up: number): number
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(7))
	local h = Hero.new(1, "mooni")
	h.level = 60
	h.skills = { mn_wave = 20 }
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	for _, m in room.mobs do
		m.state = "gone"
	end
	local foe = room.mobs[1]
	foe.state, foe.a, foe.b, foe.x, foe.y = "idle", 0, 9000, X + at, Y - up
	foe.hp, foe.maxHp = 1e12, 1e12
	local c = room.caster
	c:actor(h).out = { hits = {}, kills = {} }
	expect(c:begin(h, "mn_wave", 1, nil), "달빛 파도")
	for _ = 1, 120 do
		room.time += SUB
		c:sub(SUB)
	end
	return 1e12 - foe.hp
end
local flat = cast(90, 0)
expect(flat > 0, "같은 땅 앞 90점의 적이 맞는다")
for _, up in { 16, 24, 32, 40, 47 } do
	eq(cast(90, up), flat, ("앞 90점 · %d점 위(파도의 그림 안)의 적도 같은 세기로 맞는다"):format(up))
end
for _, up in { 60, 80 } do
	eq(cast(90, up), 0, ("%d점 위(그림 밖)는 맞지 않는다"):format(up))
end
eq(cast(90, -16), flat, "한 칸 아래의 적은 전처럼 맞는다")
expect(cast(-60, 32) > 0, "뒤로 이는 작은 파도(높이 37)도 두 칸 위의 적을 친다")
eq(cast(-60, 47), 0, "뒤의 작은 파도는 47점 위까지는 닿지 않는다(그림이 낮다)")
expect(cast(300, 0) == 0, "파도가 닿지 않는 먼 적은 맞지 않는다")
