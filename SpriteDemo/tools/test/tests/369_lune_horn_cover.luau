-- 뿔 염색 · 무기 스킨의 겹이 몸 그림과 어긋나지 않는다(2027-01-01 S935)
--  사용자: "뿔 염색들 시트마다 빈부분 생기잖아 빨간색 염색약썼는데 뿔흰부분보여버리고 똑바로해라"
--  까닭: 겹을 제 칸만 한 네모로 얹으면 소수 배율(최대화 창 4.68배 · 폰)에서 몸 그림과 따로 화소에 맞춰져 1화소씩 어긋난다 → 원래 흰 뿔이 샌다.
--  그래서: 뿔 = 몸 그림과 똑같은 네모로 그리고 그 칸만 보이게 자른다 · 무기 = 몸 그림과 똑같은 네모의 가리개를 먼저 깐다. 모든 직업 x 모든 장 x 양쪽에서 잰다
local g = SCREEN_GAME({ seed = 369, who = "riven", admin = true, levels = { riven = 120 } })
local rig = g.rig
local Sprite, SkinLayer = g.creq("Client/lune/sprite"), g.creq("Client/lune/skinLayer")
local DYE = g.sreq("ReplicatedStorage/shared/lune/data/dye.generated")
local CHARS = g.sreq("ReplicatedStorage/shared/lune/data/chars.generated")
rig.run(1)
local layer = g.state.view.heroLayer
local PW, PH = 1024, 140 -- 뿔 판(horn_dye.png)의 크기 — 판 밖을 읽으면 로블록스가 네모를 밀어 넣어 어긋난다

expect(DYE.cover == "wskin_cover.png", "무기 가리개 판")
local frames, bad, out, steps = 0, 0, 0, 0
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end
for _, who in { "axion", "riven", "reaper", "mooni", "salamander", "bow0", "bow1" } do
	local sp = Sprite.new(layer, who, 3)
	sp:setLook({ horn = "horn_aurora", skin = if who == "bow0" then nil else "wskin_night" })
	local n = 0
	for clip, c in CHARS.chars[who].clips do
		for i, f in c.frames do
			if f then
				for _, dir in { 1, -1 } do
					sp:set(clip, i, 200, 100, dir)
					local cell = SkinLayer.hornCell(f)
					if cell then
						n += 1
						frames += 1
						expect(sp.hornC.Visible and sp.hornC.ClipsDescendants, who .. "/" .. clip .. "/" .. i .. ": 뿔 틀")
						local cp, cs = sp.hornC.Position, sp.hornC.Size
						for s = 1, sp.hornN do
							local o = sp.hornL[s]
							steps += 1
							-- 몸 그림의 네모로 되짚으면 꼭 (0, 0) ~ (1, 1)
							local x, y = cp.X.Scale + o.Position.X.Scale * cs.X.Scale, cp.Y.Scale + o.Position.Y.Scale * cs.Y.Scale
							local w, h = o.Size.X.Scale * cs.X.Scale, o.Size.Y.Scale * cs.Y.Scale
							if not (o.Visible and near(x, 0) and near(y, 0) and near(w, 1) and near(h, 1) and near(math.abs(o.ImageRectSize.X), f[4]) and near(o.ImageRectSize.Y, f[5])) then
								bad += 1
							end
							local l = if o.ImageRectSize.X > 0 then o.ImageRectOffset.X else o.ImageRectOffset.X + o.ImageRectSize.X
							if l < 0 or o.ImageRectOffset.Y < 0 or l + f[4] > PW or o.ImageRectOffset.Y + f[5] > PH then
								out += 1
							end
						end
					else
						expect(not sp.hornC.Visible, who .. "/" .. clip .. "/" .. i .. ": 뿔이 없는 장에는 겹도 없다")
					end
					if sp.skinX and SkinLayer.skinCell(f) then
						local o = sp.skinX
						expect(o.Visible and near(o.Size.X.Scale, 1) and near(o.Size.Y.Scale, 1) and o.Size.X.Offset == 0 and near(math.abs(o.ImageRectSize.X), f[4]) and near(o.ImageRectOffset.Y, f[9]), who .. "/" .. clip .. "/" .. i .. ": 무기 가리개 = 몸 그림과 똑같은 네모")
					end
				end
			end
		end
	end
	expect(n > 20, who .. ": 뿔이 있는 장 " .. n / 2)
	sp:setLook({})
	expect(sp.hornC == nil and sp.skinX == nil and sp.hornL == nil, who .. ": 벗으면 모두 없다")
end
eq(bad, 0, "몸 그림의 네모와 어긋난 겹(" .. frames .. "장 · " .. steps .. "겹)")
eq(out, 0, "판 밖을 읽는 겹")

-- 전에 흰 뿔이 그대로 남던 장들: 리븐이 연기에서 나타나는 다섯 장 · 큰 기술 한 장 · 무니의 큰 기술 두 장
for _, q in { { "riven", "smokein", 2 }, { "riven", "smokein", 3 }, { "riven", "smokein", 4 }, { "riven", "smokein", 5 }, { "riven", "smokein", 6 }, { "riven", "special", 5 }, { "mooni", "special", 6 }, { "mooni", "special", 7 } } do
	expect(SkinLayer.hornCell(CHARS.chars[q[1]].clips[q[2]].frames[q[3]]) ~= false, q[1] .. "/" .. q[2] .. "/" .. q[3] .. ": 뿔 칸이 있다")
end

-- 흐리게 보는 동안(다른 사람의 캐릭터)은 가리개를 겹치지 않는다 · 색은 그 스킨의 둘째 색
do
	local sp = Sprite.new(layer, "axion", 3)
	sp:setLook({ skin = "wskin_night" })
	sp:set("idle", 1, 200, 100, 1)
	eq(sp.skinX.ImageTransparency, 0, "또렷할 때는 가리개가 있다")
	local want
	for _, q in DYE.skins do
		if q.id == "wskin_night" then
			want = q.ramp[2]
		end
	end
	local c = sp.skinX.ImageColor3
	eq(math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5), want, "가리개의 색")
	sp.label.ImageTransparency = 0.6
	sp:set("idle", 1, 200, 100, 1)
	eq(sp.skinX.ImageTransparency, 1, "흐릴 때는 한 겹만")
	eq(sp.skinB.ImageTransparency, 0.6, "무기도 몸만큼 흐리다")
end
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
