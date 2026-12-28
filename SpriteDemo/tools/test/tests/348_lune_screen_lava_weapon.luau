-- 「달의 계승자」 — 캐시 무기 「용암 무기」를 낀 화면(2026-12-29 S889)
--  사용자: "살라맨더 용암무기가 지금 안낀거랑 다를게없어서 수정좀하고" — 살라맨더의 불은 본디 주황이라 주황 용암이 안 낀 것과 같아 보였다 → 살라맨더만 검은 돌 + 붉은 금
--  보는 것: 진짜 화면에서 끼면 피어오르는 불씨가 그 직업의 색(살라맨더 = 붉은색 · 액시온 = 주황) · 벗으면 사라진다 · 화면 오류 없음
local DYE = req("ReplicatedStorage/shared/lune/data/dye.generated")
local lava
for _, q in DYE.skins do
	if q.id == "wskin_lava" then
		lava = q
	end
end
for _, who in { "salamander", "axion" } do
	local g = SCREEN_GAME({ seed = 348, who = who, levels = { [who] = 60 } })
	local rig, state, World = g.rig, g.state, g.World
	local ME = rig.player
	rig.run(3)
	for _ = 1, 8 do
		if not g.Windows.closeTop() then
			break
		end
	end
	World.jump(ME, "r1a1")
	rig.run(3)
	local s = World.session(ME)
	s.trust, s.hero.god = true, true
	s.acct.bm.wskins.wskin_lava = true
	local function dots(): { [number]: number }
		local out = {}
		for _, d in state.view.heroLayer:GetChildren() do
			if d.Name == "WeaponDot" and (d.BackgroundTransparency or 1) < 1 then
				local c = d.BackgroundColor3
				local v = math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
				out[v] = (out[v] or 0) + 1
			end
		end
		return out
	end
	expect(next(dots()) == nil, who .. ": 안 꼈으면 불씨가 없다")
	rig.from(ME, "Cash", "wskin", "wskin_lava")
	rig.run(2)
	eq(state.mySkin, "wskin_lava", who .. ": 용암 무기를 꼈다")
	local want = if who == "salamander" then lava.who.salamander.colors else lava.fx.colors
	local n = 0
	for v, k in dots() do
		n += k
		expect(table.find(want, v) ~= nil, ("%s: 불씨의 색 %06x"):format(who, v))
	end
	expect(n >= 4, who .. ": 불씨가 피어오른다 " .. n)
	rig.from(ME, "Cash", "wskin", false)
	rig.run(2.5)
	expect(next(dots()) == nil, who .. ": 벗으면 사라진다")
	eq(#rig.order, 0, who .. ": 화면 오류가 없다 " .. tostring(rig.order[1]))
end
