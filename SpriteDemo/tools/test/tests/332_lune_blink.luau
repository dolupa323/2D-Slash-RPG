-- 텔레포트 판정(2026-12-27 S869 — 사용자 「직업들 기본처음 대시스킬말고 순수 이동기 나중에 또배우잖아 리퍼로 치면 3차 망령돌진 이런거 텔포판정 들어가야해 … 중간에 데미지입는 기물이있으면
--  뛰어넘는개념 그 기물데미지가안들어오는거지」): 3차 이동기 다섯(돌격 · 연쇄 순보 · 망령 돌진 · 불꽃 돌진 · 바람 타기)
--  ① 셈(Physics.blink): 벽 앞에 선다 · 맵 밖으로 나가지 않는다 ② 방(서버): 사이의 가시 · 바닥에 남은 장판 · 밀려오는 물결에 맞지 않는다(몸이 사이의 자리에 있는 때가 없다) — 걸어가면 맞는다
--   · 떠난 자리 · 닿은 자리에 있는 것에는 그대로 맞는다 · 기본 대시는 그대로 ③ 켠 게임: 화면의 몸은 바로 도착 · 그림은 나눠 따라간다 · 서버와 어긋나지 않는다(되돌림 0)
local g = SCREEN_GAME({ seed = 332, who = "reaper", levels = { axion = 118, riven = 155, reaper = 118, salamander = 200, mooni = 88 } })
local rig, state, World = g.rig, g.state, g.World
local COMBAT = g.sreq("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = g.sreq("ReplicatedStorage/shared/lune/data/scenes.generated")
local Room = g.sreq("ReplicatedStorage/shared/lune/sim/room")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local Physics = g.sreq("ReplicatedStorage/shared/lune/sim/physics")
local FIVE = { { "axion", "ax_leap" }, { "riven", "rv_chain", 2 }, { "reaper", "rp_drag" }, { "salamander", "sl_rush" }, { "bow", "bw_glide" } } -- (셋째 = 옮기는 구간)

-- 평평한 방: 너비 60칸 · 땅은 11째 줄 · marks[칸] = 그 칸의 글자(가시 "^" · 벽 "#")
local FLOOR = 11
local function flat(marks)
	local scene = table.clone(SCENES.scenes.hunt)
	scene.w, scene.h = 60, 13
	scene.rows = {}
	for y = 1, 13 do
		scene.rows[y] = string.rep(if y > FLOOR then "#" else ".", 60)
	end
	local row = {}
	for x = 0, 59 do
		row[x + 1] = marks[x] or "."
	end
	scene.rows[FLOOR] = table.concat(row)
	scene.mobs, scene.portals, scene.warps, scene.ladders, scene.stairs, scene.winds, scene.rest = {}, {}, nil, nil, nil, nil, nil
	return scene
end
local Y = FLOOR * 16

-- ① 셈 ----------------------------------------------------------------
do
	local open = flat({})
	eq(Physics.blink(open, 100, Y, 90), 190, "빈 땅: 그 거리 그대로")
	eq(Physics.blink(open, 300, Y, -90), 210, "왼쪽으로도")
	expect(Physics.blink(open, 940, Y, 90) <= 60 * 16 - 8, "맵의 오른쪽 끝을 넘지 않는다")
	expect(Physics.blink(open, 20, Y, -90) >= 8, "맵의 왼쪽 끝을 넘지 않는다")
	local wall = flat({ [10] = "#" })
	local x = Physics.blink(wall, 100, Y, 90)
	expect(x < 160 and x >= 150, "벽은 넘지 못하고 그 앞에 선다 — " .. x)
	expect(not Physics.solidBox(wall, x, Y), "벽에 끼지 않는다")
	eq(Physics.blink(flat({ [8] = "^", [9] = "^", [10] = "^" }), 100, Y, 90), 190, "가시는 막지 않는다(뛰어넘는다)")
end

-- ② 방(서버) -----------------------------------------------------------
local function setup(class: string, id: string, scene, x: number)
	local room = Room.new("blinktest", scene, Random.new(7))
	room.mobs = {}
	local h = Hero.new(1, class)
	h.level = 120
	h.skills = { [id] = 5 }
	Hero.recalc(h)
	h.hp, h.x, h.y, h.dir, h.invuln = h.maxHp, x, Y, 1, 0
	return room, h
end
-- 그 스킬을 쓰고 0.6초 흘린다 → 맞은 일의 수 · 몸이 있었던 자리들
local function leap(room, h, id: string, seg2: number?)
	local hurts, seen = 0, {}
	local function step(n: number)
		for _ = 1, n do
			local events = {}
			for _, e in room:step({ [h.id] = h }, 1 / 60) or {} do
				table.insert(events, e)
			end
			for _, e in events do
				if e.type == "hurt" then
					hurts += 1
				end
			end
			seen[math.floor(h.x * 10 + 0.5) / 10] = true
		end
	end
	expect(room.caster:begin(h, id, 1, nil), "쓴다 " .. id)
	if seg2 then
		step(13)
		expect(room.caster:begin(h, id, 2, nil), "둘째 구간 " .. id)
	end
	step(36)
	eq(#room.caster.errors, 0, "묶음의 오류 없음 " .. id .. (if room.caster.errors[1] then " — " .. room.caster.errors[1] else ""))
	return hurts, seen
end
local FAKE = { id = 99, state = "idle", x = 0, y = Y, dir = 1, a = 0, b = 900, def = { atk = { mul = 1 }, boss = true }, atk = 100, level = 100, hp = 1, maxHp = 1 }
for _, c in FIVE do
	local class, id, seg2 = c[1], c[2], c[3]
	local dist = COMBAT.moveCast[id].dist[5]
	eq(COMBAT.cast[id].type, "move", id .. " = 이동기")
	-- 가시: 사이(뛰는 거리 90 가운데 20 ~ 68)
	local marks = { [8] = "^", [9] = "^", [10] = "^" } -- 128 ~ 176
	local room, h = setup(class, id, flat(marks), 100)
	local hurts, seen = leap(room, h, id, seg2)
	eq(math.floor(h.x + 0.5), 100 + dist, id .. ": 설계의 거리만큼 한 번에")
	eq(hurts, 0, id .. ": 사이의 가시에 맞지 않는다")
	local places = 0
	for x in seen do
		places += 1
		expect(x == 100 or x == 100 + dist, id .. ": 몸이 사이의 자리에 있었다 " .. x)
	end
	expect(places <= 2, id .. ": 떠난 자리 · 닿은 자리뿐")
	eq(h.hp, h.maxHp, id .. ": 체력 그대로")
	-- 바닥에 남은 장판(보스 패턴이 남기는 것) · 앞에서 밀려오는 물결
	local room2, h2 = setup(class, id, flat({}), 100)
	local hit2 = 0
	room2.hurtHero = function(_, _events, _h)
		hit2 += 1
	end
	room2.stays = { { mob = FAKE, x = 145, y = Y, t = 5, def = { r = 18, stayR = 18 }, mul = 1, hit = {} } }
	room2.waves = { { mob = FAKE, x = 150, y = Y, dir = -1, left = 400, wait = 0, def = { speed = 40, w = 10, up = 60 }, mul = 1, hit = {} } }
	leap(room2, h2, id, seg2)
	eq(hit2, 0, id .. ": 사이의 장판 · 물결에 맞지 않는다")
	-- 닿은 자리의 가시에는 맞는다(사이만 뛰어넘는다)
	local room3, h3 = setup(class, id, flat({ [11] = "^", [12] = "^" }), 100) -- 176 ~ 208
	local hurt3 = leap(room3, h3, id, seg2)
	expect(hurt3 >= 1, id .. ": 닿은 자리의 가시에는 맞는다")
	-- 쓰러진 몸 · 벽
	local room4, h4 = setup(class, id, flat({ [9] = "#" }), 100)
	leap(room4, h4, id, seg2)
	expect(h4.x < 144 and h4.x >= 134, id .. ": 벽 앞에 선다 — " .. h4.x)
end
-- 견줌: 걸어서 지나가면 그 가시에 맞는다
do
	local room, h = setup("reaper", "rp_drag", flat({ [8] = "^", [9] = "^", [10] = "^" }), 100)
	local hurts = 0
	for _ = 1, 60 do
		h.x += 1.5
		for _, e in room:step({ [h.id] = h }, 1 / 60) or {} do
			if e.type == "hurt" then
				hurts += 1
			end
		end
	end
	expect(hurts >= 1, "걸어서 지나가면 가시에 맞는다")
end

-- ③ 켠 게임(리퍼) --------------------------------------------------------
do
	local ME = rig.player
	World.jump(ME, "hunt")
	rig.run(5)
	for _ = 1, 8 do
		if not g.Windows.closeTop() then
			break
		end
	end
	local h = g.session().hero
	h.skills.rp_drag = 5
	rig.run(1)
	local function quiet() -- 졸개는 이 시험과 상관없다
		for _, m in World.room(g.session().scene).mobs do
			m.state, m.hp, m.t = "gone", 0, -1e6
		end
	end
	quiet()
	state.me.skills.rp_drag = 5
	-- 평평한 자리를 찾는다(앞으로 100점 넘게)
	local scene = SCENES.scenes[state.sceneKey] or SCENES.scenes.hunt
	local from = nil
	for x = 40, scene.w * 16 - 200, 8 do
		if not from and Physics.blink(scene, x, state.body.y, 110) == x + 110 then
			local ok = true
			for dx = 0, 110, 8 do
				ok = ok and Physics.solidBox(scene, x + dx, state.body.y + 4)
			end
			from = if ok then x else nil
		end
	end
	expect(from ~= nil, "평평한 자리")
	if from then
		h.x, h.y = from, state.body.y
		state.body.x = from
		g.session().trust = true
		rig.run(0.4)
		local slot = 2
		h.slots[slot], state.slots[slot] = "rp_drag", "rp_drag"
		state.dir = 1
		local x0 = state.body.x
		local wants = x0 + COMBAT.moveCast.rp_drag.dist[5]
		local key = g.Input.BIND["slot:" .. slot].Name
		rig.key(key, true)
		local drawn, bodyAt, serverMid, n, last = {}, nil, 0, 0, nil
		for i = 1, 30 do
			rig.run(1 / 60)
			if state.body.x > x0 + 1 and not bodyAt then
				bodyAt = { i, state.body.x }
			end
			if bodyAt and state.drawX and state.drawX ~= last then
				last = state.drawX
				n += 1
				drawn[n] = last
			end
			if g.session().hero.x > x0 + 2 and g.session().hero.x < wants - 2 then
				serverMid += 1
			end
		end
		rig.key(key, false)
		expect(bodyAt ~= nil and math.abs(bodyAt[2] - wants) < 1, ("화면의 몸은 한 번에 도착한다 — %s(기대 %.0f)"):format(tostring(bodyAt and bodyAt[2]), wants))
		expect(n >= 5, "그림은 나눠 따라간다 — " .. n .. "걸음")
		for i = 2, n do
			expect(drawn[i] >= drawn[i - 1] - 0.01 and drawn[i] <= wants + 0.01, "그림은 앞으로만 간다 " .. drawn[i])
		end
		expect(math.abs((drawn[n] or 0) - wants) < 1, "그림도 도착한다")
		eq(serverMid, 0, "서버의 몸이 사이의 자리에 있던 때가 없다")
		rig.run(1)
		expect(math.abs(g.session().hero.x - wants) < 1 and math.abs(state.body.x - wants) < 1, ("서버와 화면이 같은 자리 — %.1f · %.1f(기대 %.1f)"):format(g.session().hero.x, state.body.x, wants))
	end
end
