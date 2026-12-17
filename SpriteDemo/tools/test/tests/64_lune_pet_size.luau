-- 「달의 계승자」 — 펫을 그리는 크기(client/lune/sprite.luau의 Sprite.sizeOn — 2026-10-21 사용자 "이게 펫이 해상도가 딱 맞는 크기가 있을거야 좀키우면서 그게 어느정도인지 찾아봐").
--  보는 것: 펫(chars.generated의 size 0.6)의 한 점이 화면마다 정수 화소(점마다 크기가 같다) · 펫이 영웅(키 20점)보다 작다 · 화면에 꽉 차게 키우는 폰(소수 배율)은 그대로 · size 1은 그대로
local stage = { scale = 5 }
MOCK("Client/lune/stage", stage)
local Sprite = req("Client/lune/sprite")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")

local HERO = 20 -- 영웅의 키(점 — 엑시온 서기의 첫 장)
-- 영웅보다 조금 커도 되는 펫(2026-12-07 S668 사용자 "아기예티, 눈표범 그대로 둬" — 화면 2배 · 4배에서 20.5 · 21.0점, 영웅보다 반 점 ~ 한 점 크다):
--  이 펫들은 영웅 + 1점까지 본다(그보다 커지면 다시 잡는다)
local BIGGER_OK = { pet_wb_yeti = true, pet_wb_leopard = true }
for _, p in RIDE.pets do
	local c = CHARS.chars[p.id]
	expect(c and c.size, p.id .. ": 줄여 그리는 크기가 있다")
	for _, k in { 2, 3, 4, 5, 6, 7, 8, 10 } do
		stage.scale = k
		local s = Sprite.sizeOn(c.size)
		local px = k * s
		expect(math.abs(px - math.floor(px + 0.5)) < 1e-9, ("%s: 배율 %d에서 한 점 %.2f화소 — 정수여야"):format(p.id, k, px))
		expect(math.abs(s - c.size) <= 0.5 / k + 1e-9, ("%s: 배율 %d에서 %.3f배 — 정한 크기 %.2f에서 반 화소 안"):format(p.id, k, s, c.size))
		local top = c.clips.idle.frames[1][7] -- 서기 첫 장 그림의 윗줄(판 안 — 보통 위의 빈 줄 6 · 리틀 펫은 뛰는 자리를 비워 12~18 — 2026-12-06 S655)
		local tall = (c.oy - top) * s -- 그림의 키(윗줄 ~ 발밑 oy)
		if BIGGER_OK[p.id] then
			expect(tall <= HERO + 1, ("%s: 배율 %d에서 키 %.1f점 — 영웅(%d점) + 1점까지(사용자가 그대로 두기로 한 펫)"):format(p.id, k, tall, HERO))
		else
			expect(tall < HERO, ("%s: 배율 %d에서 키 %.1f점 — 영웅(%d점)보다 작아야"):format(p.id, k, tall, HERO))
		end
	end
end
stage.scale = 5
eq(Sprite.sizeOn(0.6), 0.6, "1080p(배율 5): 0.6배 = 한 점 3화소")
stage.scale = 6
expect(math.abs(Sprite.sizeOn(0.6) - 4 / 6) < 1e-9, "1440p(배율 6): 한 점 4화소(0.67배)")
stage.scale = 3
expect(math.abs(Sprite.sizeOn(0.6) - 2 / 3) < 1e-9, "720p(배율 3): 한 점 2화소(0.67배)")
stage.scale = 1.8
eq(Sprite.sizeOn(0.6), 0.6, "폰(소수 배율 1.8): 그대로")
-- 2026-12-18 S798g: 2배 이상의 소수 배율(PC 최대화 창 약 4.68배 · 1440p 창 6.67배 · 768p 노트북 3.56배 · 태블릿)도 한 점이 정수 화소
for _, k in { 2.5, 3.56, 4.68, 5.4, 6.67 } do
	stage.scale = k
	for _, p in RIDE.pets do
		local c = CHARS.chars[p.id]
		local s = Sprite.sizeOn(c.size)
		local px = k * s
		expect(math.abs(px - math.floor(px + 0.5)) < 1e-9, ("%s: 소수 배율 %.2f에서 한 점 %.3f화소 — 정수여야"):format(p.id, k, px))
		local tall = (c.oy - c.clips.idle.frames[1][7]) * s
		expect(tall <= HERO + (if BIGGER_OK[p.id] then 1 else 0), ("%s: 소수 배율 %.2f에서 키 %.1f점 — 영웅(%d점)보다 크면 안 됨"):format(p.id, k, tall, HERO))
	end
	for _, m in RIDE.mounts do
		local c = CHARS.chars[m.id]
		if c and c.size and c.size ~= 1 then
			local px = k * Sprite.sizeOn(c.size)
			expect(math.abs(px - math.floor(px + 0.5)) < 1e-9, ("%s: 소수 배율 %.2f에서 한 점 %.3f화소 — 정수여야"):format(m.id, k, px))
		end
	end
end
stage.scale = 4.68
expect(math.abs(Sprite.sizeOn(0.4) * 4.68 - 2) < 1e-9, "PC 최대화 창(4.68배): 0.4배 펫 = 한 점 2화소(전: 1.87화소 — 찌그러짐)")
stage.scale = 5
eq(Sprite.sizeOn(1), 1, "크기 1은 그대로")
