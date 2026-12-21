-- 「달의 계승자」 — 무니 보스기의 거두는 동작을 움직여 끊는다(2026-12-16 S791 — 디스코드 제보 "보스기 사용이후 딜레이땜에 검모드에서 보스기는 쓰지도못하는상황이라
--  월광대참이후 이동가능까지의 딜레이만 줄여주실수있나요"). 진짜 화면 코드 + 진짜 서버 코드(tools/test/screen_game.luau).
--  보는 것:
--   ① 마지막 타의 장 전에는 →를 누르고 있어도 서 있다(타가 나가는 자리 그대로)
--   ② 마지막 타 뒤 →를 누르고 있으면 그다음 장부터 걷는다 — 원래 동작이 끝나기 전에 앞으로 나아간다
--   ③ 끊은 뒤 원래 동작이 끝나기 전에 누른 다음 기술 · 대쉬는 나가지 않는다 · 끝난 뒤에는 나가고 서버도 받는다(딜은 그대로)
--   ④ 아무것도 누르지 않으면 예전처럼 끝까지 · 뛰기로도 끊는다(뛰어오른다)
--   ⑤ 월광 대참: 휩쓸기를 이어 눌렀으면 내려베기 뒤에 끊지 않고 휩쓸기가 나간다 — 휩쓸기 뒤에 끊는다 · 이어 누르지 않았으면 내려베기 뒤에 끊는다
--   ⑥ moveOut이 없는 기술(찌르기 mn_thrust)은 →를 누르고 있어도 끝까지 서 있다
--   ⑦ 다른 사람의 화면: 그 사람이 마지막 타 뒤에 움직이면 기술 모습을 끊는다 · 타 전에 움직인 것은 그대로
local FIELD = "r3d2"
local g = SCREEN_GAME({ seed = 295, who = "mooni", levels = { axion = 100, riven = 100, reaper = 100, salamander = 100, mooni = 200 } })
local rig, state, World, Input = g.rig, g.state, g.World, g.Input
local Caster = g.sreq("ReplicatedStorage/shared/lune/sim/caster")
local Kitset = g.sreq("ReplicatedStorage/shared/lune/kitset")
local ME = rig.player
World.jump(ME, FIELD)
rig.run(4)
local s = g.session()
local h, room = s.hero, World.room(s.scene)
for _, m in room.mobs do
	m.away, m.state, m.respawn = true, "gone", math.huge
end
expect((h.skills.mn_smash or 0) > 0 and (h.skills.mn_ray or 0) > 0 and (h.skills.mn_divide or 0) > 0 and (h.skills.mn_thrust or 0) > 0 and (h.skills.mn_shard or 0) > 0, "무니 Lv.200: 내려찍기 · 월광선 · 월광 대참 · 찌르기 · 달빛 전환을 배웠다")

-- 서버가 받은 기술
local begun = {}
local begin0 = room.caster.begin
room.caster.begin = function(self, hero, id, seg, ...)
	local ok, lv = begin0(self, hero, id, seg, ...)
	if hero == h and ok then
		table.insert(begun, id .. "#" .. seg)
	end
	return ok, lv
end
local function count(key: string): number
	local n = 0
	for _, k in begun do
		if k == key then
			n += 1
		end
	end
	return n
end

local SLOT1, SLOT2 = Input.BIND["slot:1"].Name, Input.BIND["slot:2"].Name
local RIGHT, JUMP = Input.BIND.right.Name, Input.BIND.jump.Name
local W = g.SCENES.scenes[FIELD].w * 16
local function tap(key: string)
	rig.key(key, true)
	rig.run(1 / 30)
	rig.key(key, false)
end
-- 「검」으로(달빛 전환)
state.slots[2] = "mn_shard"
if not (state.me and state.me.kit and state.me.kit.on) then
	tap(SLOT2)
	rig.run(1)
end
expect(state.me.kit.on == true and h.kit.on == true, "「검」 모드다(화면 · 서버)")

-- →로 60점 넘게 걸을 수 있는 평평한 자리(벽 · 낭떠러지가 없는 곳)
local X0, Y0 = nil, nil
for cx = 60, W - 160, 24 do
	rig.upAll()
	s.trust = true
	state.body.x, state.body.vx, state.body.vy, state.dir = cx, 0, 0, 1
	rig.run(0.8)
	if state.body.ground then
		local x1, y1 = state.body.x, state.body.y
		rig.key(RIGHT, true)
		rig.run(0.7)
		rig.key(RIGHT, false)
		if state.body.x - x1 > 55 and math.abs(state.body.y - y1) < 0.5 and state.body.ground then
			X0, Y0 = x1, y1
			break
		end
	end
end
expect(X0 ~= nil, "→로 걸을 수 있는 평평한 자리를 찾았다")
local function ready()
	rig.upAll()
	table.clear(h.cds)
	table.clear(state.cds)
	h.hp, h.alive, h.invuln = h.maxHp, true, 0
	s.trust = true
	state.body.x, state.body.y, state.body.vx, state.body.vy, state.dir = X0 or W / 2, (Y0 or state.body.y) - 1, 0, 0, 1
	rig.run(1.5)
end
local function segTime(id: string, seg: number): number
	return Caster.segTime("mooni", Kitset.skill(id).segs[seg])
end
local function hitTime(id: string, seg: number): number
	local sg = Kitset.skill(id).segs[seg]
	local evs = sg.evs
	return (evs[#evs][1] - (sg.from or 0)) / (sg.fps or 14)
end

-- ①②③ 내려찍기 · 월광선: 처음부터 →를 누르고 있는다
for _, id in { "mn_smash", "mn_ray", "mn_wave", "mn_burst", "mn_arc" } do -- (S834 2026-12-22: the hunting skills and the crystal spikes can be cut the same way)
	ready()
	state.slots[1] = id
	local n0 = count(id .. "#1")
	tap(SLOT1)
	expect(state.skill ~= nil and state.skill.id == id, id .. ": 나갔다")
	local t0 = state.clock - 1 / 30
	local x0 = state.body.x
	rig.key(RIGHT, true)
	local cutAt, movedEarly = nil, false
	for _ = 1, 60 do
		rig.run(1 / 30)
		if state.skill and math.abs(state.body.x - x0) > 0.01 then
			movedEarly = true
		end
		if not state.skill then
			cutAt = state.clock - t0
			break
		end
	end
	local hs = state.haste or 1 -- (공격 속도: 동작이 그만큼 빠르다)
	local hit, full = hitTime(id, 1) / hs, segTime(id, 1) / hs
	expect(not movedEarly, id .. ": 동작 중에는 →를 누르고 있어도 서 있다")
	expect(cutAt ~= nil and cutAt > hit and cutAt < full - 0.15, ("%s: 마지막 타(%.2f초) 뒤 · 원래 끝(%.2f초) 전에 끊었다 — %s초"):format(id, hit, full, tostring(cutAt and math.floor(cutAt * 100) / 100)))
	expect(math.abs((state.skillHold or 0) - (t0 + full)) < 0.05, ("%s: 다음 기술은 원래 끝(%.2f초)까지 기다린다 — %.2f초"):format(id, full, (state.skillHold or 0) - t0))
	-- 기다리는 동안 누른 기술 · 대쉬는 나가지 않는다
	tap(SLOT1)
	expect(state.skill == nil, id .. ": 원래 끝 전에 누른 다음 기술은 나가지 않는다")
	local dash = nil
	for did, d in g.sreq("ReplicatedStorage/shared/lune/data/combat.generated").skills do
		if d.who == "mooni" and d.type == "move" then
			dash = did
		end
	end
	if dash then
		state.slots[1] = dash
		tap(SLOT1)
		expect(state.skill == nil, id .. ": 원래 끝 전에는 대쉬도 나가지 않는다")
		state.slots[1] = id
	end
	-- 원래 끝까지 걷는다
	while state.clock < (state.skillHold or 0) do
		rig.run(1 / 30)
	end
	expect(state.body.x - x0 > 10, ("%s: 원래 끝 전에 앞으로 걸었다(%.0f점)"):format(id, state.body.x - x0))
	rig.key(RIGHT, false)
	rig.run(0.1)
	tap(SLOT1)
	expect(state.skill ~= nil and state.skill.id == id, id .. ": 원래 끝 뒤에는 다음 기술이 나간다")
	rig.run(0.4)
	eq(count(id .. "#1") - n0, 2, id .. ": 서버도 두 번 다 받았다")
	rig.run(1.2)
end

-- ④ 아무것도 누르지 않으면 끝까지 · 뛰기로 끊는다
do
	ready()
	state.slots[1] = "mn_ray"
	tap(SLOT1)
	local t0 = state.clock - 1 / 30
	local hs = state.haste or 1
	local full = segTime("mn_ray", 1) / hs
	rig.run(hitTime("mn_ray", 1) / hs + 0.12)
	expect(state.skill ~= nil, "월광선: 누르지 않으면 타 뒤에도 동작이 이어진다")
	expect(state.body.ground, "월광선: 땅에 서 있다")
	local y0 = state.body.y
	rig.key(JUMP, true)
	rig.run(1 / 30)
	expect(state.skill == nil, "월광선: 타 뒤에 뛰기를 누르면 끊는다")
	rig.run(0.1)
	expect(state.body.y < y0 - 3, ("월광선: 끊은 그 뛰기로 뛰어올랐다(%.1f점)"):format(y0 - state.body.y))
	rig.key(JUMP, false)
	expect(state.clock < t0 + full, "월광선: 원래 끝 전이다")
	rig.run(1.5)
end
do
	ready()
	state.slots[1] = "mn_smash"
	tap(SLOT1)
	local done = nil
	local t0 = state.clock - 1 / 30
	for _ = 1, 60 do
		rig.run(1 / 30)
		if not state.skill then
			done = state.clock - t0
			break
		end
	end
	local full = segTime("mn_smash", 1) / (state.haste or 1)
	expect(done ~= nil and done >= full - 0.04, ("내려찍기: 아무것도 누르지 않으면 원래 끝(%.2f초)까지 — %s초"):format(full, tostring(done and math.floor(done * 100) / 100)))
	rig.run(1)
end

-- ⑤ 월광 대참
do
	ready()
	state.slots[1] = "mn_divide"
	local n1, n2 = count("mn_divide#1"), count("mn_divide#2")
	tap(SLOT1)
	rig.run(0.2)
	tap(SLOT1) -- 휩쓸기를 이어 누른다
	rig.key(RIGHT, true)
	local x0 = state.body.x
	local sawSeg2, cutSeg, movedEarly = false, nil, false
	for _ = 1, 90 do
		rig.run(1 / 30)
		if state.skill then
			sawSeg2 = sawSeg2 or state.skill.seg == 2
			if math.abs(state.body.x - x0) > 0.01 then
				movedEarly = true
			end
		else
			cutSeg = if sawSeg2 then 2 else 1
			break
		end
	end
	expect(sawSeg2 and cutSeg == 2 and not movedEarly, "월광 대참: 이어 눌렀으면 내려베기 뒤에 끊지 않고 휩쓸기 — 휩쓸기 뒤에 끊는다")
	rig.key(RIGHT, false)
	rig.run(1.5)
	eq(count("mn_divide#1") - n1, 1, "월광 대참: 서버가 내려베기를 받았다")
	eq(count("mn_divide#2") - n2, 1, "월광 대참: 서버가 휩쓸기를 받았다")

	ready()
	tap(SLOT1)
	rig.key(RIGHT, true)
	local t0 = state.clock - 1 / 30
	local cutAt, seg = nil, nil
	for _ = 1, 60 do
		local cur = state.skill
		rig.run(1 / 30)
		if not state.skill then
			cutAt, seg = state.clock - t0, cur and cur.seg
			break
		end
	end
	expect(seg == 1 and cutAt ~= nil and cutAt < segTime("mn_divide", 1) / (state.haste or 1) - 0.15, "월광 대참: 이어 누르지 않았으면 내려베기 뒤에 끊는다")
	tap(SLOT1)
	expect(state.skill == nil, "월광 대참: 끊은 뒤 원래 끝 전에 누른 것은 나가지 않는다(휩쓸기도 새 판도)")
	rig.key(RIGHT, false)
	rig.run(1.5)
end

-- ⑥ moveOut이 없는 기술
do
	ready()
	state.slots[1] = "mn_thrust"
	tap(SLOT1)
	expect(state.skill ~= nil and state.skill.id == "mn_thrust", "찌르기: 나갔다")
	local x0 = state.body.x
	rig.key(RIGHT, true)
	local t0 = state.clock - 1 / 30
	local done = nil
	local moved = false
	for _ = 1, 60 do
		rig.run(1 / 30)
		if state.skill and math.abs(state.body.x - x0) > 0.01 then
			moved = true
		end
		if not state.skill then
			done = state.clock - t0
			break
		end
	end
	expect(not moved and done ~= nil and done >= segTime("mn_thrust", 1) / (state.haste or 1) - 0.04, "찌르기: →를 누르고 있어도 끝까지 서 있다(그대로)")
	rig.key(RIGHT, false)
	rig.run(1)
end

-- ⑦ 다른 사람의 화면
do
	local other = g.addOther(900295, "mooni", "곁")
	World.jump(other.p, FIELD)
	rig.run(3)
	local os_ = World.session(other.p)
	local oh = os_.hero
	oh.kit.on = true
	os_.trust = true
	local o = state.others and state.others.list[oh.id]
	expect(o ~= nil, "다른 사람이 내 화면에 있다")
	if o then
		local function act(moveAfter: number): boolean
			table.clear(oh.cds)
			rig.run(1.5)
			local x, y = oh.x, oh.y
			rig.from(other.p, "Skill", "mn_smash", 1, x, y, 1)
			rig.run(moveAfter)
			rig.from(other.p, "Move", x + 12, y, 1, os_.scene)
			rig.run(0.15)
			local cut = o.act == nil
			rig.run(1)
			rig.from(other.p, "Move", x, y, 1, os_.scene)
			rig.run(0.3)
			return cut
		end
		expect(act(hitTime("mn_smash", 1) / (oh.haste or 1) + 0.1), "다른 사람: 마지막 타 뒤에 움직이면 기술 모습을 끊는다")
		expect(not act(0.1), "다른 사람: 타 전에 움직인 것은 기술 모습 그대로")
	end
end

g.close()
