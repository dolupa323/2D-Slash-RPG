-- 「달의 계승자」 — 줄여 그리는 그림(펫 · 탄 영웅)의 점이 화면에서 고르다(2026-12-25 S857 — client/lune/sprite.luau의 Fit)
-- 줄여 그리는 그림이 화면에서 정확히 정수 화소인가(2026-12-25 S857 사용자 "아가그리핀 펫 마저 다 작업하고"): UDim2는 소수를 버린다 → 크기는 칸 그대로 · UIScale(Fit)로 줄인다.
--  스튜디오에서 잰 셈 그대로: 화면의 크기 = Size x Fit x 배율 · 화면의 왼쪽 위 = Position x 배율 - AnchorPoint x 화면의 크기
do
	local Sprite, Stage = req("Client/lune/sprite"), req("Client/lune/stage")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local real = Stage.scale
	local layer = Instance.new("Frame")
	local pets, checked = 0, 0
	local function near(v: number): boolean
		return math.abs(v - math.floor(v + 0.5)) < 1e-3
	end
	for id, char in CHARS.chars do
		if string.sub(id, 1, 4) == "pet_" and char.size and char.size ~= 1 then
			pets += 1
			for _, k in if id == "pet_top200_griffin" then { 3, 4, 5, 6 } else { 3, 5 } do
				Stage.scale = k
				local sp = Sprite.new(layer, id, 1)
				local dot = Sprite.sizeOf(char) * k -- 한 점의 화소
				for clip, c in char.clips do
					for i, f in c.frames do
						if f and not c.k then
							for _, dir in { 1, -1 } do
								sp:set(clip, i, 100, 80, dir)
								local l = sp.label
								local w, h = l.Size.X.Offset * sp.fit.Scale * k, l.Size.Y.Offset * sp.fit.Scale * k
								local x = l.Position.X.Offset * k - l.AnchorPoint.X * w
								local y = l.Position.Y.Offset * k - l.AnchorPoint.Y * h
								local ox, oy = c.ox or char.ox, c.oy or char.oy
								local wantX = 100 * k - (if dir >= 0 then ox - f[6] else f[6] + f[4] - ox) * dot
								checked += 1
								if not (near(w) and near(h) and math.abs(w - f[4] * dot) < 1e-3 and math.abs(h - f[5] * dot) < 1e-3 and math.abs(x - wantX) < 1e-3 and math.abs(y - (80 * k - (oy - f[7]) * dot)) < 1e-3) and not (c.fw and not c.ox) then
									expect(false, ("%s %s %d장 %d배: 크기 %.2f x %.2f · 자리 %.2f, %.2f(바른 자리 %.2f)"):format(id, clip, i, k, w, h, x, y, wantX))
								end
							end
						end
					end
				end
			end
		end
	end
	expect(pets >= 10 and checked > 1000, ("펫 %d · 장 %d을 쟀다"):format(pets, checked))
	-- 같은 그림을 줄였다가(탄 영웅) 제 크기로 돌아오면 기준점 · 배율도 돌아온다
	Stage.scale = 5
	local hero = Sprite.new(layer, "axion", 1)
	hero:set("idle", 1, 50, 60, 1, 0.8)
	expect(hero.fit.Scale == 0.8, "탄 영웅은 줄여서")
	hero:set("idle", 1, 50, 60, 1)
	local f = CHARS.chars.axion.clips.idle.frames[1]
	expect(hero.fit.Scale == 1 and hero.label.AnchorPoint == Vector2.zero and hero.label.Size.X.Offset == f[4], "내리면 제 크기")
	Stage.scale = real
end
