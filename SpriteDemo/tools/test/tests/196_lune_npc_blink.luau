-- 「달의 계승자」 — 주민의 눈 깜박임(2026-11-21 — 그림 품질 올리기)
--  주민 그림판(villagers.png)의 위 절반 = 서 있는 동작 2장(칸 n = n % npcCols 열 · n // npcCols 묶음, 묶음마다 2줄),
--  아래 절반 = 똑같은 배치의 「눈을 감은 장」. 장면 자료의 npcBlink = 아래 절반이 시작하는 y — client sceneView.luau · cineView.luau가 y에 더한다.
--  여기서는 자료가 맞는지 본다: 주민 그림을 쓰는 장면마다 npcBlink가 있고, 모든 주민의 칸이 그 위에 들어간다(감은 장과 겹치면 다른 사람의 눈이 깜박인다).
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")

local withSheet, people, blinkY = 0, 0, nil
for key, sc in SCENES.scenes do
	if sc.npcSheet then
		withSheet += 1
		local nh, cols = sc.npcCell[2], sc.npcCols or 999
		expect(type(sc.npcBlink) == "number" and sc.npcBlink > 0, ("%s: 주민 그림을 쓰는 장면에 npcBlink가 있다"):format(key))
		if type(sc.npcBlink) == "number" then
			expect(sc.npcBlink % (nh * 2) == 0, ("%s: npcBlink(%d)는 한 묶음(동작 2장 = %d점)의 배수"):format(key, sc.npcBlink, nh * 2))
			blinkY = blinkY or sc.npcBlink
			expect(sc.npcBlink == blinkY, ("%s: 모든 장면의 npcBlink가 같다(같은 그림판) — %d ≠ %d"):format(key, sc.npcBlink, blinkY))
			expect(sc.npcBlink * 2 <= 1024, ("%s: 그림판의 높이(%d)가 1024점을 넘지 않는다"):format(key, sc.npcBlink * 2))
			for _, n in sc.npcs or {} do
				if type(n.cell) == "number" then
					people += 1
					local bottom = (n.cell // cols * 2 + 2) * nh -- 그 칸의 둘째 장의 아랫변
					expect(bottom <= sc.npcBlink, ("%s: %s의 칸(%d)이 감은 장(y %d부터) 위에 들어간다 — 아랫변 %d"):format(key, tostring(n.id), n.cell, sc.npcBlink, bottom))
				end
			end
		end
	else
		expect(sc.npcBlink == nil, ("%s: 주민 그림이 없는 장면에는 npcBlink가 없다"):format(key))
	end
end
expect(withSheet > 50, ("주민 그림을 쓰는 장면을 셌다(%d)"):format(withSheet))
expect(people > 100, ("칸이 있는 주민을 셌다(%d)"):format(people))
