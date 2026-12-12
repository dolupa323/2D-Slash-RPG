-- 「달의 계승자」 — 맵 지붕 위에는 설 수 없다 · 버프 시퀀스의 쿠폰 사이 시간(2026-12-12 S732)
--  ① 디스코드 🐛버그・제보 「영자님」(12-12 · 아이패드 · 리븐 Lv.171 · 영상): 「추의 방」(태엽 마을 던전) 왼쪽 벽 옆에서 두 번 뛰어 무영 섬을 쓰면 맵 지붕 위에 섰다.
--     까닭: 무영 섬은 내릴 자리가 막혔으면 48도트까지 올려 보는데, 맵 위(맨 윗줄보다 위)는 모두 「빈 칸」으로 셌다 → 천장(두 칸 = 32도트) 위에 내렸다.
--     지붕 위에서는 몬스터에게 맞지 않고 맵 전체 스킬은 아래에 다 맞았다. 이제 맨 윗줄이 막힌 칸이면 그 위도 막힌 칸이다(physics.luau의 cell).
--  ② 크리에이터 대시보드: 버프 시퀀스에서 쿠폰을 쓸 때마다 「boot:1862: attempt to perform arithmetic (add) on number and string」(하루 13번) —
--     공방 ui.js의 seq에 이름이 item인 값이 둘(0.35초 · 글 「버프 아이템」)이라 글이 덮어썼다 → itemGap
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local Seq = req("ReplicatedStorage/shared/lune/sim/sequence")
local SUB = 1 / 60

-- ① 천장이 있는 모든 맵: 지붕 위(y = 0)의 어느 자리도 빈 자리가 아니다 · 지붕 위 · 천장 속에 있는 몸은 맵 안의 빈 자리로 꺼낸다
local roofs, full = 0, 0
for key, scene in SCENES.scenes do
	local row = scene.rows[1]
	if string.find(row, "#", 1, true) then
		roofs += 1
		local any = 0
		for tx = 0, scene.w - 1 do
			if string.sub(row, tx + 1, tx + 1) == "#" then
				any += 1
				expect(P.solidBox(scene, tx * 16 + 8, 0), ("%s: 지붕 위는 막혔다(칸 %d)"):format(key, tx))
			end
		end
		if any == scene.w then
			full += 1
			for _, y in { -20, 0, 16, 31 } do
				for x = 24, scene.w * 16 - 24, 40 do
					local fx, fy = P.freeSpot(scene, x, y)
					expect(fy > 16 and not P.solidBox(scene, fx, fy), ("%s: 지붕 · 천장 속(%d, %d)에서 맵 안으로 꺼낸다 → (%d, %d)"):format(key, x, y, fx, fy))
				end
			end
		end
	else
		expect(not P.solidBox(scene, scene.w * 8, -40), key .. ": 천장이 없는 맵의 위는 그대로 빈 칸")
	end
end
expect(full >= 30, ("천장이 다 덮인 맵 %d장"):format(full))

-- ①-2 무영 섬: 천장이 있는 맵마다 벽 옆의 설 수 있는 높이 전부에서 써 본다 → 늘 맵 안의 빈 자리
local tried, worst = 0, 0
for key, scene in SCENES.scenes do
	if select(2, string.gsub(scene.rows[1], "#", "")) == scene.w then
		for _, dir in { -1, 1 } do
			for feet = 34, 130, 6 do
				for _, off in { 8, 40, 90 } do
					-- 벽에서 off도트 안쪽
					local x = if dir < 0 then 32 + off else scene.w * 16 - 32 - off
					if not P.solidBox(scene, x, feet) then
						local room = Room.new(key, scene, Random.new(7))
						local h = Hero.new(1, "riven")
						h.level = 171
						h.skills = { rv_phantom = 20 }
						Hero.recalc(h)
						h.hp = h.maxHp
						h.x, h.y, h.dir = x, feet, dir
						for _, m in room.mobs do
							m.state = "gone"
						end
						local c = room.caster
						local a = c:actor(h)
						a.out = { hits = {}, kills = {} }
						expect(c:begin(h, "rv_phantom", 1, nil), "무영 섬")
						for _ = 1, 40 do
							room.time += SUB
							c:sub(SUB)
						end
						tried += 1
						if h.y <= 17 then
							worst += 1
						end
						expect(h.y > 17 and not P.solidBox(scene, h.x, h.y), ("%s: 무영 섬 뒤 맵 안(쓴 자리 %d, %d → %d, %d)"):format(key, x, feet, h.x, h.y))
					end
				end
			end
		end
	end
end
expect(tried > 300, ("무영 섬 %d번"):format(tried))
print(("    천장 있는 맵 %d장(다 덮인 것 %d) · 무영 섬 %d번 · 지붕에 선 것 %d"):format(roofs, full, tried, worst))

-- ② 버프 시퀀스: 시간 셋은 숫자 · 글은 글
for _, k in { "ok", "fail", "itemGap" } do
	expect(typeof(Seq.DATA[k]) == "number" and Seq.DATA[k] > 0, "시퀀스의 사이 시간 " .. k .. "은 숫자다")
end
expect(typeof(Seq.DATA.item) == "string", "버프 아이템의 이름표는 글이다")
