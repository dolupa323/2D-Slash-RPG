-- 보스 기믹(sim/*gim.luau)이 같이 쓰는 작은 셈 — 한 곳(2026-12-13 S744 · 사용자 "코드도 여러군데 계속 중복수정하지않게 최적화를진행해").
--  전에는 기믹 파일마다 같은 몇 줄이 따로 있었다: 기믹 표(G — 열 곳) · 기믹을 받는 사람(alive — 여덟 곳: 살아 있고 연출 중이 아니다) ·
--  트루 데미지 한 방(trueHit — 다섯 곳) · 하드의 수 덮기(part — 세 곳). 「누가 기믹을 받나」 같은 규칙이 바뀌면 여기만 고친다.
local Hero = require(script.Parent.hero)

local GimKit = {}

-- 그 보스의 기믹 표(설계 weekboss.js의 gimmick)
function GimKit.G(mob)
	return mob.def.story.gimmick
end

-- 기믹을 받는 사람: 살아 있고 연출(컷신) 중이 아니다
function GimKit.alive(h): boolean
	return h.alive and not h.inCine
end

function GimKit.aliveN(heroes): number
	local n = 0
	for _, h in heroes do
		if GimKit.alive(h) then
			n += 1
		end
	end
	return n
end

-- 최대 체력의 frac몫을 트루 데미지로(방어 · 감소를 지나지 않는다) — 맞았으면 화면에 「hurt」
--  각성기의 무적도 · 맞은 직후의 무적도 지나 들어간다(S872 — Hero.hurt의 gim · Hero.noGrace). tick = 잇달아 드는 것(바닥의 검은 모래)은 맞은 직후의 무적을 그대로 본다
function GimKit.trueHit(events, h, mob, frac: number, tick: boolean?)
	if not tick then
		Hero.noGrace(h)
	end
	local dmg = Hero.hurt(h, h.maxHp * frac, true, true) -- (기믹 = 트루 데미지)
	if dmg > 0 then
		table.insert(events, { type = "hurt", hero = h.id, dmg = dmg, hp = h.hp, from = mob.x, dead = not h.alive })
	end
end

-- 하드의 수(gimmick.hard[key]가 gimmick[key]를 한 겹 덮는다 — 하드의 방에서만)
function GimKit.part(room, mob, key: string)
	local g = GimKit.G(mob)
	local base = g[key]
	local hard = g.hard and g.hard[key]
	if hard and room.weeklyMode == "hard" then
		local out = table.clone(base)
		for k, v in hard do
			out[k] = v
		end
		return out
	end
	return base
end

return GimKit
