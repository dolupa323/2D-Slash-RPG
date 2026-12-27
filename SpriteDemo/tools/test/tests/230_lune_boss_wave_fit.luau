-- 보스의 물결 · 화살: 판정 = 그림(2026-12-02 사용자 "맞춰" — S585 보고의 「그림이 판정보다 크다」 표에)
--  그 전: 그림과 판정을 따로 정해 — 그림자 사수의 「높은 관통 화살」은 바닥에서 53 ~ 69에 날아가는데 발이 12만 떠도 맞았고(화살보다 한참 아래),
--         「관통 화살」은 서 있는 머리(17) 위 21부터 그려졌는데 서 있으면 맞았다. 수문장의 물살은 34점 높이로 그려졌는데 18 아래만 맞았다 …
--  이제: 그림의 또렷한 몸(tools/wave_core.py가 잰다 — 옅은 연기 · 흩날리는 몇 점은 뺀다)이 맞는 곳 —
--        가로 = 가운데 cx · 반 너비 w · 위 끝 = up(발이 그보다 낮으면 맞는다) · 높은 것의 아래 끝 = lift + 몸 17
--  ① 자료: 모든 스토리 보스의 그림 있는 물결이 아래 CORE와 맞는다(1점 너그럽게)
--  ② 서버의 진짜 판정(Room의 물결 — room.waves): 몸이 그림에 닿는 곳 = 맞는 곳
--  ③ 되풀이하는 장(wave.seq — 2026-12-20 S812 Discord 버그 제보 「얼어붙은 검은발톱」 "눈사태와 같은 장판기의 판정이 너무 좋다"):
--     날아가는 동안 보이는 장이 모두 판정 높이만큼 크다(3점 너그럽게) · 그 전 = 눈사태가 6장(높이 11 · 20 · 39 · 41 · 27 · 14)을 0.5초마다 되풀이해 3분의 2의 때는 판정 41보다 작게 보였다
--     (seq가 있는 그림의 CORE = 그 장만 잰 것 — tools/wave_core.py의 SEQ)
-- 그림을 바꾸면: python tools/wave_core.py → 아래 CORE · 공방 design/weekboss.js · bosses.js의 wave(w · cx · up · fly)
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local BossFx = req("ReplicatedStorage/shared/lune/bossfx")
local HW, HH = 5, BossFx.HERO_H

-- { 가로 뒤 끝, 앞 끝, 세로 아래 끝, 위 끝 } — 그림의 발에서(fly 빼고)
local CORE = { -- (2026-12-28 S876: 보스 열여덟의 물결이 모두 pixelcore 그림 — tools/wave_core.py: 장마다 잰 값의 가운데 값 · 뒤로 끌리는 가는 꼬리는 몸이 아니다)
	["oldbear/fx_wave"] = { -16, 11, 2, 23 },
	["rotstag/fx_root"] = { -18, 10, 2, 19 },
	["fallenknight/fx_shock"] = { -14, 16, 1, 18 },
	["fallenknight/fx_blade"] = { -14, 15, 5, 30 },
	["fallenknight/fx_bladeHigh"] = { -24, 24, 9, 49 },
	["shadowarcher/fx_bolt"] = { -30, 28, 3, 9 },
	["shadowarcher/fx_pierce"] = { -31, 33, 4, 19 },
	["sluicekeeper/fx_wave"] = { -21, 25, 2, 34 },
	["towerlieutenant/fx_wave"] = { -12, 9, 1, 19 },
	["lavagiant/fx_wave"] = { -14, 21, 1, 10 },
	["scoutcaptain/fx_shock"] = { -11, 17, 1, 18 },
	["olddragon/fx_breath"] = { -18, 47, 2, 16 },
	["blackclaw/fx_avalanche"] = { -27, 46, 2, 36 },
	["blacktail/fx_storm"] = { -28, 22, 2, 48 },
	["sandwhale/fx_swell"] = { -20, 32, 2, 34 },
	["blackhorn/fx_gale"] = { -28, 27, 4, 48 },
	["blackwing/fx_blade"] = { -32, 25, 3, 12 },
	["blackwing/fx_gust"] = { -36, 31, 3, 34 },
}

-- 장마다의 위 끝(tools/wave_core.py의 TALL — seq가 있는 그림 · pixelcore로 뽑아 모든 장을 되풀이하는 그림)
local TALL = {
	["oldbear/fx_wave"] = { 20, 22, 24, 25, 25, 24, 22, 20, 19, 19, 21, 23, 25, 25, 24, 22 },
	["rotstag/fx_root"] = { 19, 19, 20, 20, 19, 19, 19, 19, 19, 19, 19, 19, 19, 20, 19, 19 },
	["fallenknight/fx_shock"] = { 18, 18, 19, 19, 19, 19, 18, 18, 18, 18, 18, 18, 18, 18 },
	["fallenknight/fx_blade"] = { 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 29, 29 },
	["fallenknight/fx_bladeHigh"] = { 49, 50, 50, 50, 50, 49, 49, 49, 49, 49, 49, 49 },
	["shadowarcher/fx_bolt"] = { 9, 9, 9, 10, 9, 9, 9, 9, 9, 9, 8, 9 },
	["shadowarcher/fx_pierce"] = { 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19 },
	["sluicekeeper/fx_wave"] = { 34, 34, 34, 34, 34, 34, 34, 34, 33, 33, 32, 33, 33, 33, 33, 33, 34, 34 },
	["towerlieutenant/fx_wave"] = { 19, 20, 20, 21, 21, 20, 20, 19, 18, 18, 18, 18, 19, 19 },
	["lavagiant/fx_wave"] = { 9, 10, 7, 10, 9, 10, 10, 8, 10, 9, 10, 11, 10, 10, 11, 10 },
	["scoutcaptain/fx_shock"] = { 18, 19, 19, 19, 19, 19, 18, 18, 18, 17, 17, 17, 18, 18 },
	["olddragon/fx_breath"] = { 15, 16, 16, 16, 16, 17, 17, 18, 17, 16, 16, 16, 17, 16, 16, 15 },
	["blackclaw/fx_avalanche"] = { 35, 34, 36, 40, 40, 38, 38, 38, 35, 36, 35, 36, 38, 38, 36, 35, 36, 36 },
	["blacktail/fx_storm"] = { 47, 47, 47, 47, 48, 48, 49, 48, 48, 48, 48, 49, 48, 48, 48, 48, 47, 47 },
	["sandwhale/fx_swell"] = { 34, 34, 34, 35, 35, 35, 35, 35, 34, 34, 34, 34, 34, 34, 34, 34, 34, 34 },
	["blackhorn/fx_gale"] = { 50, 50, 49, 48, 46, 47, 47, 47, 50, 48, 46, 46, 45, 46, 48, 49, 50, 51 },
	["blackwing/fx_blade"] = { 13, 13, 11, 12, 11, 13, 12, 12, 13, 13, 11, 12, 11, 13, 12, 12 },
	["blackwing/fx_gust"] = { 34, 35, 36, 36, 35, 34, 34, 35, 34, 34, 34, 34, 33, 34, 34, 35, 35, 33 },
}

-- ---- ① 자료 ----
local n = 0
local list = {}
for kind, def in COMBAT.mobs do
	if def.story then
		for _, p in def.story.patterns do
			local W = p.wave
			if W and W.fx then
				local c = CORE[kind .. "/" .. W.fx]
				expect(c ~= nil, ("%s %s: 그림 %s의 또렷한 몸을 잰 값이 있다(tools/wave_core.py)"):format(kind, p.id, W.fx))
				if c then
					local fly = W.fly or 0
					local cx, half = (c[1] + c[2]) / 2, (c[2] - c[1]) / 2
					expect(math.abs((W.cx or 0) - cx) <= 1, ("%s %s: 맞는 가운데 %s = 그림의 가운데 %.1f"):format(kind, p.id, tostring(W.cx or 0), cx))
					expect(math.abs(W.w - half) <= 1, ("%s %s: 맞는 반 너비 %d = 그림의 반 너비 %.1f"):format(kind, p.id, W.w, half))
					expect(math.abs(W.up - (c[4] + fly)) <= 1, ("%s %s: 맞는 위 끝 %d = 그림의 위 끝 %d"):format(kind, p.id, W.up, c[4] + fly))
					if (W.lift or 0) > 0 then
						expect(math.abs(BossFx.liftDrawn(W.lift) - (c[3] + fly)) <= 1, ("%s %s: 높은 것 — 그림의 아래 끝 %d = 발 %d + 몸 %d"):format(kind, p.id, c[3] + fly, W.lift, HH))
					else
						expect(c[3] + fly <= HH, ("%s %s: 서 있는 몸(머리 %d)이 그림(아래 끝 %d)에 닿는다 — 서 있으면 맞는다"):format(kind, p.id, HH, c[3] + fly))
					end
					if (W.lift or 0) == 0 then
						expect(W.up <= 50, ("%s %s: 한 번 뛰어(57) 넘을 수 있다 — 위 끝 %d"):format(kind, p.id, W.up))
					end
					-- ③ 되풀이하는 장
					local tall = TALL[kind .. "/" .. W.fx]
					if not W.seq and tall then
						for i, ht in tall do
							expect(ht + fly >= W.up - 3, ("%s %s: 되풀이하는 %d장(1부터)의 높이 %d = 판정 높이 %d만큼"):format(kind, p.id, i, ht, W.up))
						end
					end
					if W.seq then
						expect(tall ~= nil and #W.seq > 0, ("%s %s: 되풀이하는 장 %d개 · 장마다 높이를 잰 값이 있다(tools/wave_core.py TALL)"):format(kind, p.id, #W.seq))
						for _, i in W.seq do
							local ht = tall and tall[i + 1]
							expect(ht ~= nil and ht + fly >= W.up - 3, ("%s %s: 되풀이하는 %d장(0부터)의 높이 %s = 판정 높이 %d만큼"):format(kind, p.id, i, tostring(ht), W.up))
						end
					end
					table.insert(list, { kind = kind, p = p, c = c })
					n += 1
				end
			end
		end
	end
end
expect(n >= 15, ("그림 있는 물결 · 화살 %d개(15)"):format(n))

-- ---- ② 서버의 진짜 판정: 몸이 그림에 닿는 곳 = 맞는 곳 ----
local where = {}
for key, sc in SCENES.scenes do
	for _, b in sc.bosses or {} do
		if COMBAT.mobs[b.kind] and COMBAT.mobs[b.kind].story and not where[b.kind] then
			where[b.kind] = { key = key, sc = sc, b = b }
		end
	end
end
local bad = {}
for _, it in list do
	local w = where[it.kind]
	if w then
		local room = Room.new(w.key .. "#wn1", w.sc, Random.new(7))
		local h = Hero.new(1, "axion")
		Hero.setLevel(h, 200)
		local heroes = { [h.id] = h }
		room:step(heroes, 1 / 20)
		local m
		for _, mm in room.bosses do
			if mm.kind == it.kind then
				m = mm
			end
		end
		local W, c, fly = it.p.wave, it.c, it.p.wave.fly or 0
		local fy = m.y
		local miss = 0
		for _, dir in { 1, -1 } do
			local X = (w.b.range[1] + w.b.range[2]) / 2
			for dx = -80, 80, 2 do
				for _, f in { 0, 4, 10, 14, 20, 26, 30, 36, 44, 52, 60, 72 } do
					-- 그림의 또렷한 몸(dir 쪽으로 뒤집힌다)
					local gx0, gx1 = if dir > 0 then X + c[1] else X - c[2], if dir > 0 then X + c[2] else X - c[1]
					local gb, gt = c[3] + fly, c[4] + fly
					local hx = X + dx
					local touch = hx + HW >= gx0 - 1 and hx - HW <= gx1 + 1 and f <= gt + 1 and f + HH >= gb - 1
					local touchTight = hx + HW >= gx0 + 1 and hx - HW <= gx1 - 1 and f <= gt - 1 and f + HH >= gb + 1
					-- (물결의 주인 = 그 보스의 몸을 빌린 것 — 보스가 방을 떠나도(gone) 물결이 지워지지 않게)
					local wave = { mob = setmetatable({ state = "idle" }, { __index = m }), x = X, y = fy, dir = dir, wait = 0, left = 9999, def = W, mul = 0, hit = {}, pat = "fit" }
					room.waves = { wave }
					h.x, h.y, h.hp, h.alive, h.invuln = hx, fy - f, h.maxHp, true, 0
					m.x = X + 400 -- (보스의 몸 · 치는 자리는 멀리)
					room:step(heroes, 0.0001)
					local hit = wave.hit[h.id] == true
					if (hit and not touch) or (not hit and touchTight) then
						miss += 1
						if miss <= 2 then
							table.insert(bad, ("%s %s(dir %d): 그림에서 %d · 발 %d — 맞음 %s · 그림에 닿음 %s"):format(it.kind, it.p.id, dir, dx, f, tostring(hit), tostring(touch)))
						end
					end
				end
			end
		end
	end
end
expect(#bad == 0, "물결 · 화살: 맞는 곳 = 몸이 그림에 닿는 곳 — " .. table.concat(bad, " / "))
