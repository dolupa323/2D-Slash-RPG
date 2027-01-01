-- 레전드리 탈것 「흰 가면의 밤짐승」(2027-01-01 S942)
--  사용자: "흰가면 크리처는 대시할때 그림자로 변해버리고 도착하는 느낌으로 엄청멋진 대시모션" · "흰가면의 크리처는 래전두리답게 idle 모션도 여러개 여야해"
--  ① 그림: 쉬는 모션 넷(act_…) · 대시 · 도착 · 허물 · 장마다 영웅의 자리 ② 진짜 게임에서 탄 채 대시: 거리 · 빠르기 · 다시 쓰기는 다른 탈것과 같다 ·
--   내달리는 동안 「대시」 → 다 오면 「도착」 → 서기 · 영웅은 그림자에 잠겼다 떠오른다 · 직업 색 잔상은 없고 떠난 자리에 허물이 남는다 ③ 달리면서 쓰면 도착의 뒷부분은 달리기로
--  ④ 서 있으면 쉬는 모션이 잇달아 나온다(모두 나온다 · 같은 것이 잇달아 나오지 않는다) · 움직이면 곧바로 그친다 ⑤ 다른 탈것은 그대로 ⑥ 다른 사람의 화면도 같다
local ID = "mount_rb_maskbeast"
local g = SCREEN_GAME({ seed = 370, who = "riven", levels = { riven = 120 } })
local rig, World, state = g.rig, g.World, g.state
local ME = rig.player
local CHARS = g.creq("ReplicatedStorage/shared/lune/data/chars.generated")
local RIDE = g.creq("ReplicatedStorage/shared/lune/data/ride.generated")
local RideView = g.creq("Client/lune/rideView")
local M = {}
for _, q in RIDE.mounts do
	M[q.id] = q
end
local m, ch = M[ID], CHARS.chars[ID]
local KR = g.creq("Client/lune/input").BIND.right.Name

-- ① 그림
local ACTS = { "act_howl", "act_mask", "act_shake", "act_tail" }
do
	for _, a in ACTS do
		local c, f = ch.clips[a], ch.clips[a .. "_front"]
		expect(c ~= nil and f ~= nil and #c.frames >= 24 and #f.frames == #c.frames, a .. ": 쉬는 모션 24장 넘게 · 영웅 앞 그림도")
		local sec = #c.frames / c.fps
		expect(sec >= 1.4 and sec <= 4, ("%s: %.1f초"):format(a, sec))
		for i = 1, #c.frames do
			eq(m.bob[a][i], m.bob.idle[1], a .. ": 안장이 한 자리(탄 영웅이 흔들리지 않는다)")
		end
	end
	eq(#ch.clips.dash.frames, #m.shade.dash, "대시의 장마다 영웅이 잠긴 몫")
	eq(#ch.clips.land.frames, #m.shade.land, "도착의 장마다 영웅이 잠긴 몫")
	eq(m.shade.dash[1], 0, "대시의 첫 장에는 영웅이 보인다")
	eq(m.shade.land[#m.shade.land], 0, "도착의 끝에는 영웅이 모두 보인다")
	expect(ch.clips.husk ~= nil and #ch.clips.husk.frames == 6, "떠난 자리의 허물 6장")
	for k, v in RIDE.mountDash do
		eq(m.dash[k], v, "대시의 수는 다른 탈것과 같다: " .. k)
	end
	eq(m.speed, nil, "빠르기도 같다")
end

rig.run(3)
for _ = 1, 8 do
	if not g.Windows.closeTop() then
		break
	end
end
World.jump(ME, "r5a1")
rig.run(3)
local s = World.session(ME)
s.hero.god = true
s.acct.bm.mounts[ID] = true
s.acct.bm.mounts.mount_rb_capy = true
rig.from(ME, "Cash", "ride", ID)
rig.run(1.2)
rig.key(KR, true)
rig.run(1)
rig.key(KR, false)
rig.run(0.5)
local function count(name: string): number
	local n = 0
	for _, sp in state.fx.sprites do
		if sp.clip == name then
			n += 1
		end
	end
	return n
end

-- ② 선 채로 대시
local moved = {}
do
	local function dash(id: string)
		rig.from(ME, "Cash", "ride", id)
		rig.run(1)
		local x0 = state.body.x
		local ghosts, husk, clips, hid = 0, 0, {}, 0
		expect(state.rideDashTry(), id .. ": 탄 채 대시")
		for _ = 1, 60 do
			rig.run(1 / 60)
			ghosts = math.max(ghosts, #state.fx.ghosts)
			husk = math.max(husk, count("husk"))
			local c = state.ride.shownClip
			if clips[#clips] ~= c then
				table.insert(clips, c)
			end
			if not state.sprite.label.Visible then
				hid += 1
			end
		end
		moved[id] = math.abs(state.body.x - x0)
		return table.concat(clips, ">"), ghosts, husk, hid
	end
	local clips, ghosts, husk, hid = dash(ID)
	expect(string.find(clips, "dash>land>idle", 1, true) ~= nil, "대시 → 도착 → 서기: " .. clips)
	eq(ghosts, 1, "직업 색 잔상 대신 떠난 자리에 탄 영웅의 그림자 하나")
	eq(husk, 1, "떠난 자리에 그림자 허물 하나")
	expect(hid >= 10 and hid <= 36, "영웅은 그림자에 잠겼다가 떠오른다(장 " .. hid .. ")")
	expect(state.sprite.label.Visible and state.sprite.melt == nil, "다 온 뒤 영웅이 온전히 보인다")
	-- ⑤ 다른 탈것은 그대로(잔상 여러 벌 · 영웅은 늘 보인다)
	rig.run(1)
	local c2, g2, h2, hid2 = dash("mount_rb_capy")
	expect(string.find(c2, "land", 1, true) == nil and g2 >= 4 and h2 == 0 and hid2 == 0, "다른 탈것의 대시는 그대로: " .. c2 .. " · 잔상 " .. g2)
	expect(math.abs(moved[ID] - moved.mount_rb_capy) < 8, ("간 거리가 같다: %.0f · %.0f"):format(moved[ID], moved.mount_rb_capy))
end

-- ③ 달리면서
do
	rig.from(ME, "Cash", "ride", ID)
	rig.run(1)
	World.jump(ME, "r5a1")
	rig.run(3)
	rig.key(KR, true)
	rig.run(0.5)
	expect(state.rideDashTry(), "달리면서 대시")
	local land, back = 0, false
	for _ = 1, 54 do
		rig.run(1 / 60)
		local c, f = state.ride.shownClip, state.ride.shownF
		if c == "land" then
			land = math.max(land, f)
			expect(not back, "달리기로 넘어간 뒤 도착의 장으로 돌아오지 않는다")
		elseif c == "run" and land > 0 then
			back = true
		end
	end
	rig.key(KR, false)
	expect(land >= 5 and land < m.shade.free and back, "도착의 " .. (m.shade.free - 1) .. "장까지만 · 그 뒤는 달리기(" .. land .. ")")
	rig.run(0.5)
end

-- ④ 쉬는 모션
do
	local seen, order, last = {}, {}, nil
	for _ = 1, 60 * 45 do
		rig.run(1 / 60)
		local c = state.ride.shownClip
		if c ~= last and string.find(c or "", "^act_") then
			seen[c] = (seen[c] or 0) + 1
			table.insert(order, c)
		end
		if last ~= nil and string.find(last, "^act_") and c ~= last then
			eq(c, "idle", "모션이 끝나면 숨쉬기로")
			eq(state.ride.shownF, 1, "숨쉬기의 첫 장부터")
		end
		last = c
	end
	expect(#order >= 5, "45초에 쉬는 모션 " .. #order .. "번")
	for _, a in ACTS do
		expect((seen[a] or 0) >= 1, a .. ": 나왔다")
	end
	for i = 2, #order do
		expect(order[i] ~= order[i - 1], "같은 모션이 잇달아 나오지 않는다")
	end
	for _ = 1, 60 * 12 do -- 모션 도중에 움직이면
		rig.run(1 / 60)
		if string.find(state.ride.shownClip or "", "^act_") then
			break
		end
	end
	expect(string.find(state.ride.shownClip or "", "^act_") ~= nil, "모션이 도는 중")
	rig.key(KR, true)
	rig.run(0.15)
	eq(state.ride.shownClip, "run", "움직이면 곧바로 달린다")
	rig.key(KR, false)
	rig.run(0.5)
	eq(state.ride.shownClip, "idle", "다시 서면 숨쉬기부터")
end
-- 쉬는 모션이 없는 탈것은 늘 서기
do
	rig.from(ME, "Cash", "ride", "mount_rb_capy")
	rig.run(1)
	for _ = 1, 60 * 10 do
		rig.run(1 / 60)
		expect(state.ride.shownClip == "idle", "카피바라는 서기뿐: " .. tostring(state.ride.shownClip))
	end
end

-- ⑥ 다른 사람의 화면(같은 판 · 대시가 0.1초 길게 온다)
do
	local layer = state.view.heroLayer
	local rv = RideView.new(layer, 7, nil)
	rv:setRide(ID)
	rv.dashAt, rv.dashTo = 100, 100 + m.dash.dist / m.dash.speed + 0.1
	local clips, sunk = {}, 0
	for i = 0, 60 do
		local x, _, _, h = rv:update(100 + i / 60 + 0.001, 1 / 60, 300 + math.min(i, 24) * 5, 200, 1, i < 24, false, false)
		expect(x ~= nil, "탄 자리를 돌려준다")
		sunk += if h == 1 then 1 else 0
		if clips[#clips] ~= rv.shownClip then
			table.insert(clips, rv.shownClip)
		end
	end
	expect(string.find(table.concat(clips, ">"), "dash>land>idle", 1, true) ~= nil and sunk > 15, "다른 사람의 화면도 같다: " .. table.concat(clips, ">"))
	rv:destroy()
end
eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
g.close()
