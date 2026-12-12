-- 「달의 계승자」 — 리븐 「종결」: 그 적이 쓰러지면 다시 쓰기가 바로 돌아온다(2026-12-12 S732)
--  디스코드 🐛버그・제보 「리븐종결스킬」(12-11): "한번에 죽이면 쿨탐없이 다시 쓸 수 있는데 가끔 한방컷 내도 쿨이 돌아요"
--  까닭: 종결은 본 타가 들어간 바로 그때 그 적이 죽었는지 한 번 본다. 같은 순간 따라붙는 잔영 베기(사출기 — 확률)가 마지막 체력을 깎으면
--   적은 쓰러졌는데 「죽음」 표시(caster의 m.dead)가 붙지 않아 되돌리지 않았다 → 이제 따라붙는 타까지 들어간 뒤의 생사를 적는다(Caster:follow).
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
COMBAT.kit.riven.toggle.chance = 100 -- 잔영 베기가 늘 나가게
local SUB = 1 / 60
local X, Y = 200, 176

-- 종결 한 번 → 그 적에게 들어간 피해 합 · 쓰러졌나 · 다시 쓰기가 남았나
local function cast(hp: number, star: boolean): (number, boolean, boolean)
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(7))
	local h = Hero.new(1, "riven")
	h.level = 171
	h.skills = { rv_execute = 15, rv_mark = 10, rv_mark2 = 10, rv_star = 10 }
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	for _, m in room.mobs do
		m.state = "gone"
	end
	local foe = room.mobs[1]
	foe.state, foe.a, foe.b, foe.y, foe.x = "idle", 0, 9000, Y, X + 60
	foe.hp, foe.maxHp = hp, hp
	if Kit.firing(h) ~= star then
		Kit.toggle(h)
	end
	expect(Kit.firing(h) == star, "사출기 켜고 끄기")
	room:mark(h, foe, { hits = {} })
	local c = room.caster
	c:actor(h).out = { hits = {}, kills = {} }
	h.cds.rv_execute = 20 -- (서버는 쓰는 순간 다시 쓰기를 건다 — world.luau)
	expect(c:begin(h, "rv_execute", 1, nil), "종결")
	for _ = 1, 60 do
		room.time += SUB
		c:sub(SUB)
	end
	return hp - math.max(0, foe.hp), foe.state == "gone" or foe.state == "dead" or foe.hp <= 0, h.cds.rv_execute ~= nil
end
local alone = cast(1e12, false) -- 본 타만
local both = cast(1e12, true) -- 본 타 + 잔영 베기
expect(alone > 0 and both > alone * 1.02, ("잔영이 따라 벤다(본 타 %.0f · 잔영까지 %.0f)"):format(alone, both))
for _, case in {
	{ "본 타에 쓰러짐", alone * 0.5, false, true },
	{ "본 타에 쓰러짐(잔영이 켜져 있다)", alone * 0.5, true, true },
	{ "잔영이 마무리", (alone + both) / 2, true, true },
	{ "살아남음", both * 1.5, true, false },
} do
	local _, dead, waits = cast(case[2], case[3])
	expect(dead == case[4], case[1] .. " — 쓰러졌는가")
	expect(waits == not case[4], case[1] .. " — 쓰러지면 다시 쓰기가 바로 돌아오고, 살아남으면 돈다")
end
