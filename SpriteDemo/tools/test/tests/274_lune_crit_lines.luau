-- 「달의 계승자」 — 여러 번 나뉘어 맞는 스킬의 크리티컬 표시가 통신을 지나도 남는다(2026-12-12 S734)
--  서버는 「몇째 타가 크리티컬인가」를 crits로 보낸다. 로블록스의 통신은 번호가 1부터 이어지지 않는 표({ [2] = true, [3] = true })를 글자 열쇠로 바꾸거나 버린다(Studio에서 재 보았다):
--  첫 타가 크리티컬이 아니면 뒤의 크리티컬도 화면에서 보통 숫자(흰색)로 떴다 → 크리티컬이 아닌 칸을 false로 채운 배열로 보낸다.
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
req("ReplicatedStorage/shared/lune/sim/room")
local h = Hero.new(1, "axion")
h.level = 60
Hero.recalc(h)
h.x, h.y, h.dir = 2000, 176, 1

local withCrit, firstPlain, allPlain = 0, 0, 0
local dice = Random.new(734)
for _ = 1, 400 do
	local room, foe = Caster.makeDry(2014, 176)
	room.rng = dice -- (표적만 있는 방은 늘 같은 값을 굴린다)
	foe.hp, foe.maxHp = 1e9, 1e9
	local out = { hits = {}, kills = {} }
	room:strike(h, foe, 4000, h.x, nil, out, nil, 5, { chance = 40, mul = 2 })
	local e = out.hits[1]
	expect(e ~= nil and e.lines ~= nil and #e.lines == 5, "다섯 번으로 나뉘었다")
	if e.crits then
		withCrit += 1
		local n = 0
		for k, v in e.crits do
			n += 1
			expect(typeof(k) == "number" and typeof(v) == "boolean", "칸마다 참 · 거짓")
		end
		eq(n, 5, "타마다 한 칸(빈 칸이 없다)")
		eq(#e.crits, 5, "1부터 5까지 이어진다")
		if e.crits[1] == false then
			firstPlain += 1
		end
	else
		allPlain += 1
	end
end
expect(withCrit > 200 and firstPlain > 50 and allPlain > 5, ("첫 타가 보통인 때도 나왔다 %d / %d · 모두 보통 %d"):format(firstPlain, withCrit, allPlain))
