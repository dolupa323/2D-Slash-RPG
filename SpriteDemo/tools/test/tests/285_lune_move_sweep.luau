-- 「달의 계승자」 — 「이상한 움직임」을 센다(2026-12-13 S743 — 사용자 "내가 디버깅하라고 엄청많이말했는데 왜아직도 버그가나오냐"):
--  다른 시험은 정해 둔 상황의 값 · 글을 본다. 여기서는 진짜 화면 코드 + 진짜 서버 코드로 맵을 돌며 걷기 · 뛰기 · 대쉬 · 기술 · 탈것 · 펫 셋 · 줍기 · 쓰러짐을 섞어 하고, 화면마다 아래를 잰다:
--   몸 = 벽 속 · 받침 없이 선다 · 서버가 아는 자리와 멀다 · 그림이 안 보인다 · 화면이 멈춘다 · 움직이지 못한다
--   펫 = 벽 속 · 영웅이 서 있는데 계속 움직인다 / 순간 이동한다 / 멀리 남는다
--   몬스터 · 떨어진 것 · 놓인 것 · 다른 사람 = 벽 속 · 허공 · 화면에 없다 · 서버와 자리가 다르다 · 죽었는데 남아 보인다
--  그냥 돌리면 짧게(맵 여섯 · 던전 하나 · 보스 하나). 길게(다섯 직업을 모두 돌리면 한 갈래에 2 ~ 4분 — 조각 여덟을 나란히):
--   LUNE_SWEEP=field · touch(폰 조작) · rift(던전 · 수정 틈) · boss(주간 보스) · santa 가운데 하나
--   LUNE_SCREEN=<조각 1 ~ 8>:<씨앗>:<직업> LUNE_BUNDLE=_bundle_sw1.luau LUNE_SWEEP=touch python tools/test/run.py 285_lune_move_sweep
--  「영웅이 화면 위로 나감」: 전에는 알려진 것(세기만)이었다 — 층이 없는 맵도 카메라가 위로 따라가게 된 뒤(2026-12-14 S747 · 시험 288) 실패로 친다
local MODE = SWEEP_MODE
local PART, SEED, WHO = if MODE then SCREEN_N or 1 else 1, SCREEN_SEED or 285, SCREEN_WHO or "riven"
local PARTS = if MODE then 8 else 50
local LV = { axion = 200, riven = 200, reaper = 200, salamander = 200, mooni = 200 }
local g = SCREEN_GAME({ seed = SEED, who = WHO, long = true, admin = true, levels = LV })
local rig, state, World, SCENES, Input, Windows, Weekly = g.rig, g.state, g.World, g.SCENES, g.Input, g.Windows, g.Weekly
local rnd, int, pick, session = g.rnd, g.int, g.pick, g.session
local ME = rig.player
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local Physics = g.sreq("ReplicatedStorage/shared/lune/sim/physics")
local G = g.sreq("ReplicatedStorage/shared/lune/config/game")
local RIDE = g.creq("ReplicatedStorage/shared/lune/data/ride.generated")
local T = 16
local KNOWN = {}

local function base(key): string
	return (string.gsub(tostring(key), "#.*$", ""))
end
local function ids(list)
	local out = {}
	for _, p in list do
		table.insert(out, p.id)
	end
	return out
end
local PETS, MOUNTS = ids(RIDE.pets), ids(RIDE.mounts)

-- ---------- 나온 것 ----------
local seen, order = {}, {}
local function odd(kind: string, text: string)
	local k = kind .. " @" .. base(state.sceneKey)
	if not seen[k] then
		seen[k] = { n = 0, kind = kind, first = text, last = rig.last }
		table.insert(order, k)
	end
	seen[k].n += 1
end
-- 조금 이어져야 이상한 것이다: q의 그 시계가 sec초를 넘으면 true(그리고 다시 센다)
local function over(q, name: string, on: boolean, dt: number, sec: number): boolean
	q[name] = if on then (q[name] or 0) + dt else 0
	if q[name] > sec then
		q[name] = 0
		return true
	end
	return false
end
-- 서버가 내 자리를 되돌렸다(자리 보고를 받지 않았다 · 떠 있다고 끌어내렸다). 간이 포탈 · 보스가 되감거나 던지는 것은 정한 일이다
local quiet, hopAt = true, -9
local fire0 = Net.FireClient
Net.FireClient = function(name, p, ...)
	if name == "Warp" and p == ME then
		local from = debug.traceback()
		hopAt = clock.now
		if not quiet and (string.find(from, "onMove", 1, true) or string.find(from, "hoverStep", 1, true)) then
			local x, y = ...
			odd("서버가 자리를 되돌림", ("화면 %.0f,%.0f → %.0f,%.0f"):format(state.body.x, state.body.y, x or 0, y or 0))
		end
	end
	return fire0(name, p, ...)
end

-- ---------- 재기 ----------
local function floorAt(scene, x: number, y: number, half: number): boolean
	for tx = math.floor((x - half) / T), math.floor((x + half - 1) / T) do
		local k = Physics.cell(scene, tx, math.floor((y + 0.6) / T))
		if k == "#" or k == "=" then
			return true
		end
	end
	return false
end
local function ready(): any -- 잴 수 있는 때면 그 장면
	local s = session()
	if not s or not s.hero or not s.hero.alive or not state.body or not state.view or state.busy or state.sceneRunning or state.dead or state.sceneKey ~= s.scene then
		return nil
	end
	return SCENES.scenes[base(state.sceneKey)]
end
local me, petMem, mobMem, dropMem, botMem = {}, {}, {}, {}, {}
local still, lastX, lastY, dropAt, frozen, nowWas = 0, 0, 0, -9, 0, 0
local slow, enterAt = 0, 0
local function forget()
	still, me, petMem, mobMem, dropMem, botMem, enterAt = 0, {}, {}, {}, {}, {}, clock.now
end

local function checkMe(scene, dt: number)
	local b, h = state.body, session().hero
	if over(me, "wall", Physics.solidBox(scene, b.x, b.y), dt, 0.2) then
		odd("벽 속", ("%.0f,%.0f"):format(b.x, b.y))
	end
	-- (대쉬는 0.5초까지 높이를 지킨다 — sim/physics.luau의 float)
	if over(me, "float", b.ground and not b.lift and not b.climb and not floorAt(scene, b.x, b.y, 7), dt, 0.6) then
		odd("받침 없이 섰다", ("%.1f,%.1f 기술 %s"):format(b.x, b.y, tostring(state.skill and state.skill.id)))
	end
	if clock.now - hopAt > 1 and over(me, "apart", math.abs(h.x - b.x) > 160 or math.abs(h.y - b.y) > 160, dt, 0.4) then
		odd("서버와 멀다", ("화면 %.0f,%.0f 서버 %.0f,%.0f"):format(b.x, b.y, h.x, h.y))
	end
	local label = state.sprite and state.sprite.label
	if over(me, "hid", label ~= nil and label.Visible == false, dt, 1.5) then
		odd("영웅이 안 보임", ("%.0f,%.0f 기술 %s"):format(b.x, b.y, tostring(state.skill and state.skill.id)))
	end
	local cx, cy = b.x - state.view.camX, b.y - state.view.camY
	if not state.view.camOverride and b.y < scene.h * T then
		if over(me, "up", cy < 6, dt, 0.5) then
			odd("영웅이 화면 위로 나감", ("영웅 %.0f,%.0f 화면 자리 %.0f,%.0f"):format(b.x, b.y, cx, cy))
		end
		if over(me, "out", cx < 2 or cx > G.VIEW_W - 2 or cy > G.VIEW_H + 8, dt, 0.5) then
			odd("영웅이 화면 밖", ("영웅 %.0f,%.0f 화면 자리 %.0f,%.0f"):format(b.x, b.y, cx, cy))
		end
	end
	still = if math.abs(b.x - lastX) < 0.5 and math.abs(b.y - lastY) < 0.5 and b.ground then still + dt else 0
	lastX, lastY = b.x, b.y
end

local function checkPets(scene, dt: number)
	local b = state.body
	if next(state.fx.drops) then
		dropAt = clock.now -- 주우러 다니는 것은 이상한 것이 아니다
	end
	local calm = still > 5 and clock.now - dropAt > 5
	for i, p in { state.ride, state.ride and state.ride.extra[2], state.ride and state.ride.extra[3] } do
		if not (p and p.body and p.pet) then
			continue
		end
		local pb, q = p.body, petMem[i]
		if not q then
			petMem[i] = { x = pb.x, y = pb.y, warps = p.warps, moved = 0 }
			continue
		end
		local at = ("펫 %d %.0f,%.0f · 영웅 %.0f,%.0f"):format(i, pb.x, pb.y, b.x, b.y)
		if pb.x ~= pb.x or Physics.solidBox(scene, pb.x, pb.y) then
			odd("펫이 벽 속", at)
		end
		if calm then
			q.moved += math.sqrt((pb.x - q.x) ^ 2 + (pb.y - q.y) ^ 2)
			if p.warps ~= q.warps then
				odd("서 있는데 펫이 순간 이동", at)
			elseif q.moved > 160 then
				q.moved = 0
				odd("서 있는데 펫이 계속 움직임", at)
			end
			if over(q, "far", math.abs(pb.x - b.x) > 200 or math.abs(pb.y - b.y) > 90, dt, 1) then
				odd("펫이 멀리 남음", at)
			end
		else
			q.moved = 0
		end
		q.x, q.y, q.warps = pb.x, pb.y, p.warps
	end
end

-- 다른 사람(같은 맵에서 제 몸으로 걷고 뛴다)
local BOT = g.addOther(900202, "mooni", "곁")
local bot = { body = nil :: any, t = 0, mx = 1, rt = 0, jump = false }
local function botGo(key: string)
	World.jump(BOT.p, key)
	bot.body = nil
end
local function botStep(dt: number)
	local s = World.session(BOT.p)
	local scene = s and s.hero and s.hero.alive and SCENES.scenes[base(s.scene)]
	if not scene then
		return
	end
	s.hero.hp = s.hero.maxHp
	if not bot.body then
		bot.body = { x = s.hero.x, y = s.hero.y, vx = 0, vy = 0, ground = false, air = 0 }
		rig.from(BOT.p, "Ready")
	end
	bot.t -= dt
	if bot.t <= 0 then
		bot.t, bot.mx, bot.jump = 0.4 + rnd() * 1.5, int(-1, 1), rnd() < 0.5
	end
	for _ = 1, 2 do
		if Physics.step(scene, bot.body, { mx = bot.mx, jump = bot.jump }, 1 / 60) == "respawn" then
			bot.body.x, bot.body.y, bot.body.vy = scene.spawn.x, scene.spawn.y, 0
		end
		bot.jump = false
	end
	bot.rt -= dt
	if bot.rt <= 0 then
		bot.rt = 0.1
		rig.from(BOT.p, "Move", math.floor(bot.body.x * 10 + 0.5) / 10, math.floor(bot.body.y * 10 + 0.5) / 10, if bot.mx < 0 then -1 else 1, s.scene)
	end
end
local function checkBot(dt: number)
	local bs = World.session(BOT.p)
	if not bs or not bs.hero or bs.scene ~= session().scene or not bot.body then
		return
	end
	local o = state.others and state.others.list[BOT.uid]
	if over(botMem, "none", o == nil, dt, 3) then
		odd("다른 사람이 안 보임", tostring(BOT.uid))
	end
	if o and over(botMem, "far", math.abs((o.x or 0) - bot.body.x) > 70 or math.abs((o.y or 0) - bot.body.y) > 90, dt, 1) then
		odd("다른 사람 자리가 다름", ("몸 %.0f,%.0f 화면 %.0f,%.0f"):format(bot.body.x, bot.body.y, o.x or -1, o.y or -1))
	end
end

local function checkRoom(scene, dt: number)
	local room = World.room(session().scene)
	if not room then
		return
	end
	for _, mob in room.mobs do
		local q = mobMem[mob.id]
		if not q then
			q = {}
			mobMem[mob.id] = q
		end
		local def, m = mob.def or {}, state.mobs and state.mobs.mobs[mob.id]
		local live = mob.state ~= "dead" and mob.state ~= "gone" and (mob.hp or 1) > 0
		local at = ("%s #%d %.0f,%.0f 상태 %s"):format(mob.kind, mob.id, mob.x, mob.y, tostring(mob.state))
		local walker = live and not scene.sea and not def.fly
		if over(q, "wall", walker and Physics.solidBox(scene, mob.x + 5, mob.y) and Physics.solidBox(scene, mob.x - 5, mob.y), dt, 0.6) then
			odd("몬스터가 벽 속", at)
		end
		if over(q, "air", walker and not mob.afk and mob.state ~= "leap" and not (def.story or def.weekly or def.raid) and not floorAt(scene, mob.x, mob.y, 8), dt, 0.6) then
			odd("몬스터가 허공", at)
		end
		if over(q, "none", live and m == nil, dt, 1.5) then
			odd("화면에 없는 몬스터", at)
		end
		-- (0.1초마다 오는 자리를 부드럽게 잇는다 — 내달리는 보스는 잠깐 벌어진다)
		if over(q, "far", live and m ~= nil and (math.abs((m.x or mob.x) - mob.x) > 48 or math.abs(m.info.y - mob.y) > 24), dt, 1.2) then
			odd("몬스터 자리가 다름", at .. (" 화면 %.0f,%.0f"):format(m.x or -1, m.info.y))
		end
		if over(q, "hid", live and m ~= nil and mob.state ~= "hide" and m.sprite.label.Visible == false and m.white.label.Visible == false, dt, 1) then
			odd("몬스터가 안 보임", at)
		end
		if over(q, "ghost", mob.state == "gone" and m ~= nil and m.sprite.label.Visible, dt, 1.2) then
			odd("죽은 몬스터가 남아 보임", at)
		end
	end
	for id, d in room.drops do
		local q, c = dropMem[id], state.fx.drops[id]
		if not q then
			q = {}
			dropMem[id] = q
		end
		local at = ("%s %.0f,%.0f"):format(tostring(d.kind), d.x, d.y)
		if over(q, "none", c == nil and not d.only, dt, 1.5) then
			odd("화면에 없는 물건", at)
		end
		if over(q, "far", c ~= nil and (math.abs(c.x - d.x) > 2 or math.abs(c.y - d.y) > 2), dt, 1.5) then
			odd("물건 자리가 다름", at)
		end
		if over(q, "air", Physics.solidBox(scene, d.x, d.y) or not floorAt(scene, d.x, d.y, 8), dt, 1.5) then
			odd("물건이 허공 · 벽 속", at)
		end
	end
	for id, d in state.fx.drops do
		local q = dropMem[id] or {}
		dropMem[id] = q
		if over(q, "ghost", room.drops[id] == nil, dt, 1.5) then
			odd("서버에 없는 물건이 남음", ("%s %.0f,%.0f"):format(tostring(d.kind), d.x, d.y))
		end
	end
	-- 땅에 놓인 것(따라다니는 · 떠도는 소환수는 아니다) · 달 수정
	for _, p in room.placed or {} do
		local kind = p.def and p.def.kind
		if kind ~= "roam" and kind ~= "follow" and not floorAt(scene, p.x, p.y, 8) then
			odd("놓인 것이 허공", ("%s %.0f,%.0f"):format(tostring(p.skill), p.x, p.y))
		end
	end
	for _, c in room.crystals or {} do
		if not floorAt(scene, c.x, c.y, 8) then
			odd("수정이 허공", ("%.0f,%.0f"):format(c.x, c.y))
		end
	end
end

local HOOK: any = nil -- 그 갈래만의 화면마다의 일(던전 · 보스)
local function go(sec: number)
	local dt = 1 / 30
	for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do
		botStep(dt)
		rig.run(dt)
		frozen = if state.now == nowWas then frozen + dt else 0
		nowWas = state.now
		if frozen > 1 then
			frozen = 0
			odd("화면이 멈춤", "시각 " .. tostring(state.now))
		end
		local scene = ready()
		if scene then
			checkMe(scene, dt)
			checkPets(scene, dt)
			slow += dt
			if slow >= 0.2 then
				if clock.now - enterAt > 4 then
					checkRoom(scene, slow)
					checkBot(slow)
				end
				slow = 0
			end
		else
			still, me, petMem = 0, {}, {}
		end
		if HOOK then
			HOOK(dt)
		end
	end
end

-- ---------- 손 ----------
local slots = {}
for action, key in Input.BIND do
	if key and string.sub(action, 1, 5) == "slot:" then
		table.insert(slots, key.Name)
	end
end
table.sort(slots)
-- 폰: 같은 키 이름을 손가락으로 옮긴다(조이스틱 · 점프 · 상호작용 · 기술 단추 — 여럿을 함께)
local function phone()
	local Touch = g.creq("Client/lune/touch")
	rig.touchMode(true)
	rig.resize(844, 390)
	rig.run(1.5)
	local act, dirs, fingers, pad = {}, {}, {}, nil
	for name, key in Input.BIND do
		if key then
			act[key.Name] = name
		end
	end
	local skills = {}
	for i, w in state.touchBase or session().hero.tslots or {} do
		if typeof(w) == "string" and not string.find(w, "jump") and not string.find(w, "interact") then
			table.insert(skills, i)
		end
	end
	expect(#skills > 0 and Touch.frameOf("pad") ~= nil and Touch.frameOf("jump") ~= nil and Touch.frameOf("interact") ~= nil, "폰의 조이스틱 · 점프 · 상호작용 · 기술 단추가 있다")
	local function aim()
		local vx = (if dirs.right then 1 else 0) - (if dirs.left then 1 else 0)
		local vy = if dirs.down then 1 else 0
		if vx == 0 and vy == 0 then
			if pad then
				pad.up()
				pad = nil
			end
			return
		end
		local f = Touch.frameOf("pad")
		local c, r = f.AbsolutePosition + f.AbsoluteSize / 2, f.AbsoluteSize.X * 0.45 / math.sqrt(vx * vx + vy * vy)
		pad = pad or rig.finger(c.X, c.Y)
		pad.move(c.X + vx * r, c.Y + vy * r)
	end
	local function button(what: string, arg: number?, on: boolean)
		local key = what .. tostring(arg)
		if on and not fingers[key] then
			local f = Touch.frameOf(what, arg)
			local c = f.AbsolutePosition + f.AbsoluteSize / 2
			fingers[key] = rig.finger(c.X, c.Y)
		elseif not on and fingers[key] then
			fingers[key].up()
			fingers[key] = nil
		end
	end
	function rig.key(name: string, on: boolean)
		local a = act[name]
		if a == "left" or a == "right" or a == "down" then
			dirs[a] = on or nil
			aim()
		elseif a == "jump" then
			button("jump", nil, on)
		elseif a == "up" or a == "pickup" then
			button("interact", nil, on)
		elseif a and string.sub(a, 1, 5) == "slot:" then
			button("slot", skills[((tonumber(string.sub(a, 6)) or 1) - 1) % #skills + 1], on)
		end
	end
	function rig.upAll()
		table.clear(dirs)
		aim()
		for key, f in fingers do
			f.up()
			fingers[key] = nil
		end
	end
end
if MODE == "touch" then
	phone()
end

local function hold(name: string, on: boolean)
	rig.key(Input.BIND[name].Name, on)
end
local function tap(name: string, sec: number)
	hold(name, true)
	go(sec)
	hold(name, false)
end
local function closeAll()
	for _ = 1, 25 do -- 창을 닫고 · 대화는 끝까지 넘긴다
		while Windows.closeTop() do
		end
		local b = g.findButton("Talk.Dialog.Bye") or g.findButton("Talk.Dialog.MenuClose") or g.findButton("Talk.Dialog.Next")
		if not b then
			break
		end
		rig.press(b.x, b.y)
		rig.run(0.2)
	end
end
local function petsOut() -- 펫 셋(서버에도 — 그래야 주운 것이 들어온다)
	local list = { pick(PETS), pick(PETS), pick(PETS) }
	local bm = session().acct.bm
	bm.petsOut, bm.petOut = list, list[1]
	state.ride:setPets(list)
end
local function act()
	local r, dir = int(1, 14), if rnd() < 0.5 then "left" else "right"
	if r <= 4 then
		rig.last = "걷기 " .. dir
		hold(dir, true)
		go(0.4 + rnd() * 1.6)
		if rnd() < 0.5 then
			tap("jump", 0.1)
			go(0.15)
			if rnd() < 0.5 then
				tap("jump", 0.05)
			end
		end
		go(0.3)
		hold(dir, false)
	elseif r <= 6 then
		rig.last = "제자리 뛰기"
		tap("jump", 0.1)
		go(0.2)
		if rnd() < 0.6 then
			tap("jump", 0.05)
		end
		go(0.5)
	elseif r == 7 then
		rig.last = "하단 점프"
		hold("down", true)
		go(0.05)
		tap("jump", 0.05)
		go(0.1)
		hold("down", false)
		go(0.6)
	elseif r == 8 then
		rig.last = "↑"
		tap("up", 0.3 + rnd())
	elseif r <= 11 then
		local n = pick(slots)
		rig.last = "기술 " .. n
		if rnd() < 0.4 then
			hold(dir, true)
		end
		if rnd() < 0.3 then
			tap("jump", 0.05)
		end
		rig.key(n, true)
		go(0.05 + rnd() * 0.8)
		rig.key(n, false)
		go(0.2)
		hold(dir, false)
	elseif r == 12 then
		rig.last = "탈것"
		local m = if rnd() < 0.5 then pick(MOUNTS) else nil
		-- (서버도 무엇을 탔는지 안다 — 진짜 게임처럼: 나는 탈것(달빛 그리폰)을 화면에만 태우니 서버가 「탈것 없이 떠 있다」고 끌어내렸다 — 2026-12-23 S846)
		local s = session()
		if s and s.acct and s.acct.bm then
			s.riding, s.acct.bm.mount = m ~= nil, m
		end
		state.ride:setRide(m)
		go(0.2)
	elseif r == 13 then
		rig.last = "가만히"
		rig.upAll()
		go(7)
	else
		rig.last = "줍기"
		tap("pickup", 0.3)
	end
end
-- 손을 다 떼고 기다린 뒤 왼쪽 · 오른쪽으로 걷고 · 뛰어 본다: 꼼짝하지 않으면 갇힌 것이다
local function canMove()
	rig.upAll()
	go(1.2)
	closeAll()
	if not ready() or g.findButton("Talk.Dialog") then
		return
	end
	local key0, span = state.sceneKey, 0
	for _, dir in { "left", "right" } do
		for _, jump in { false, true } do
			local x0, y0 = state.body.x, state.body.y
			hold(dir, true)
			if jump then
				tap("jump", 0.1)
				span = math.max(span, math.abs(state.body.y - y0))
			end
			go(0.5)
			hold(dir, false)
			if state.sceneKey ~= key0 then
				return
			end
			span = math.max(span, math.abs(state.body.x - x0))
			go(0.15)
		end
	end
	if span < 6 then
		odd("움직이지 못함", ("%.1f,%.1f 창 %s 기술 %s"):format(state.body.x, state.body.y, tostring(Windows.top and Windows.top()), tostring(state.skill and state.skill.id)))
	end
end
-- 걷거나 뛰다가 한 대에 쓰러진다 → 제자리 소생(열에 넷) · 「마을로」
local MORTAL = false
local function die()
	local s = session()
	local room = s and s.hero and s.hero.alive and World.room(s.scene)
	if not room then
		return
	end
	rig.last = "쓰러짐"
	MORTAL = true
	s.hero.god = nil
	hold(if rnd() < 0.5 then "left" else "right", true)
	if rnd() < 0.6 then
		tap("jump", 0.05)
	end
	if rnd() < 0.5 then
		rig.key(pick(slots), true)
	end
	local mob = { lv = 100, x = s.hero.x, y = s.hero.y, def = {}, kind = "slime", state = "idle", id = 0 }
	local step = room.step
	room.step = function(self, ...)
		self.step = nil
		local ev = step(self, ...)
		s.hero.invuln = 0
		self:hurtHero(ev, s.hero, mob, 1, true)
		return ev
	end
	go(0.5)
	room.step = nil
	rig.upAll()
	rig.run(4)
	if not s.hero.alive then
		if rnd() < 0.4 then
			s.hero.alive, s.hero.hp = true, s.hero.maxHp
			Net.FireClient("Raise", ME, {})
			rig.run(0.6)
		else
			for _ = 1, 20 do
				local b = g.findButton("Death")
				if b then
					rig.press(b.x, b.y)
					break
				end
				rig.run(0.5)
			end
			rig.run(5)
		end
	end
	if state.dead or not session().hero.alive then
		odd("일어나지 못함", ("화면 %s 서버 %s"):format(tostring(state.dead), tostring(session().hero.alive)))
	end
	MORTAL = false
end
local function enter(key: string): boolean
	local s = session()
	quiet = true
	s.hero.alive, s.hero.hp, s.hero.god = true, s.hero.maxHp, nil
	if state.dead then
		Net.FireClient("Raise", ME, {})
	end
	World.jump(ME, key)
	botGo(key)
	rig.run(4)
	closeAll()
	forget()
	return base(state.sceneKey) == key
end
local function arrive()
	petsOut()
	quiet = false
end

-- ---------- 갈래 ----------
local visits = 0
local function mine(n: number): boolean -- 이 조각의 것인가
	return (n - 1) % PARTS == (PART - 1) % PARTS
end
local function field()
	local keys = {}
	for key, sc in SCENES.scenes do
		if not string.find(key, "#", 1, true) and not sc.race and not sc.jail and not sc.tut and not sc.vista then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	for n, key in keys do
		if mine(n) and enter(key) then
			arrive()
			visits += 1
			for turn = 1, 14 do
				if base(state.sceneKey) ~= key then
					break
				end
				session().hero.hp = session().hero.maxHp
				act()
				closeAll()
				if turn % 4 == 0 then
					canMove()
				end
			end
			if rnd() < 0.3 then
				die()
				canMove()
			end
			rig.upAll()
			rig.last = "끝에 가만히"
			go(7)
		end
	end
end

-- 가까운 적 쪽으로 걸어가 친다
local function attack(list)
	local best, bd = nil, math.huge
	for _, m in list do
		if not m.away and m.state ~= "gone" and m.state ~= "dead" and m.state ~= "hide" then
			local d = math.abs(m.x - state.body.x)
			if d < bd then
				best, bd = m, d
			end
		end
	end
	if not best then
		go(0.5)
		return
	end
	local dir, n = if best.x < state.body.x then "left" else "right", pick(slots)
	hold(dir, true)
	go(math.clamp((bd - 20) / 110, 0.05, 1.5))
	hold(dir, false)
	rig.key(n, true)
	go(0.3 + rnd() * 0.7)
	rig.key(n, false)
	go(0.1)
end
local function guard(key: string) -- 그 방에 있는 동안 쓰러지지 않는다(die()가 쓰러뜨릴 때만)
	local s = session()
	if s and s.hero and s.scene == key and s.hero.alive then
		s.hero.hp, s.hero.god = s.hero.maxHp, not MORTAL
	end
end

local function rift(limit: number?)
	local Rift = g.sreq("ReplicatedStorage/shared/lune/sim/rift")
	local Bond = g.sreq("ReplicatedStorage/shared/lune/sim/bond")
	local CNet = g.creq("ReplicatedStorage/shared/lune/net/net")
	local warden = nil
	for _, n in SCENES.scenes[Rift.DATA.scene].npcs do
		warden = if n.id == Rift.DATA.npc then n else warden
	end
	local can1, can2, opened = Rift.canEnter, Rift.canDungeon, Bond.opened
	local function open(on: boolean) -- 하루 몇 번 · 인사를 나눴는가는 보지 않는다(들어가는 동안만)
		local yes = function() return nil end
		Rift.canEnter, Rift.canDungeon = if on then yes else can1, if on then yes else can2
		Bond.opened = if on then function() return true end else opened
	end
	local list = {}
	for _, tiers in { Rift.DUNGEON.tiers, Rift.DATA.tiers } do
		for _, t in tiers do
			table.insert(list, t)
		end
	end
	for n, t in list do
		if not mine(n) or visits >= (limit or math.huge) then
			continue
		end
		local from, x, y = Rift.DATA.scene, warden.x, warden.y
		if Rift.isDungeon(t) then
			from, x, y = t.door.scene, t.door.x, t.door.y or SCENES.scenes[t.door.scene].spawn.y
		end
		enter(from)
		local s = session()
		s.hero.x, s.hero.y, s.trust = x, y, true
		state.body.x, state.body.y, state.body.vx, state.body.vy = x, y, 0, 0
		rig.run(0.6)
		open(true)
		rig.ctask.spawn(function()
			CNet.Invoke("Rift", "enter", t.id, false)
		end)
		rig.run(5)
		open(false)
		local key, room = session().scene, World.room(session().scene)
		expect(room ~= nil and room.rift ~= nil, "던전에 들어간다 " .. t.id)
		if not room or not room.rift then
			continue
		end
		forget()
		arrive()
		visits += 1
		HOOK = function()
			guard(key)
		end
		local fall = rnd() < 0.5
		for turn = 1, if limit then 15 else 90 do
			if session().scene ~= key or room.rift.state == "clear" or room.rift.state == "fail" then
				break
			end
			rig.last = t.id
			if rnd() < 0.66 then
				attack(room.mobs)
			else
				act()
			end
			closeAll()
			if turn % 15 == 0 then
				canMove()
			end
			if turn == 20 and fall then
				die()
			end
		end
		HOOK = nil
		session().hero.god = nil
		canMove()
	end
end

local function boss(limit: number?)
	local list = {}
	for _, b in Weekly.DATA.bosses do
		table.insert(list, { b, "normal" })
		if b.hard then
			table.insert(list, { b, "hard" })
		end
	end
	table.sort(list, function(p, q)
		return p[1].id .. p[2] < q[1].id .. q[2]
	end)
	for n, e in list do
		if not mine(n) or visits >= (limit or math.huge) then
			continue
		end
		local b, mode = e[1], e[2]
		enter("town")
		World.enterWeekly({ session() }, b, mode, true)
		rig.run(5)
		closeAll()
		local key, room = session().scene, World.room(session().scene)
		expect(room ~= nil and room.weekly ~= nil, "보스의 방에 들어간다 " .. b.id)
		if not room or not room.weekly then
			continue
		end
		forget()
		arrive()
		visits += 1
		local t0 = clock.now
		HOOK = function(dt)
			guard(key)
			if session().scene ~= key or not room.weekly or room.weekly.state ~= "fight" then
				return
			end
			for _, m in room.mobs do
				if m.boss and m.state ~= "dead" and m.state ~= "gone" then
					m.hp = math.max(m.maxHp * 0.04, m.maxHp * (1 - (clock.now - t0) / 110)) -- 110초에 걸쳐 모든 단계를 본다
					local q = mobMem[m.id] or {}
					mobMem[m.id] = q
					local same = q.bx == math.floor(m.x) and q.st == m.state and q.pat == m.pat
					q.bx, q.st, q.pat = math.floor(m.x), m.state, m.pat
					if over(q, "stop", same and m.state ~= "hide" and m.state ~= "open" and session().hero.alive, dt, 12) then -- (open = 첫 용의 「마지막 한 수」: 가슴이 30초 열린 채 서 있다)
						odd("보스가 멈춤", ("%s 상태 %s 패턴 %s 자리 %.0f,%.0f"):format(m.kind, tostring(m.state), tostring(m.pat), m.x, m.y))
					end
				end
			end
		end
		for turn = 1, if limit then 12 else 70 do
			if session().scene ~= key or not room.weekly or room.weekly.state ~= "fight" then
				break
			end
			act()
			rig.last = b.id .. " " .. mode .. " / " .. tostring(rig.last)
			if turn % 12 == 0 then
				canMove()
			end
			if turn == 30 and rnd() < 0.5 then
				die()
			end
		end
		if session().scene == key and room.weekly and room.weekly.state == "fight" then
			rig.last = b.id .. " 격파"
			Weekly.cleared(room)
			go(8)
		end
		HOOK = nil
		session().hero.god = nil
		canMove()
	end
end

local function santa()
	-- 산타 레이드(2026-12-21 S829b — 들어가서 잡는 레이드: server/lune/modules/santaRaid.luau): 큰 마을에서 들어가 평소 스킬로 잡고, 쓰러뜨리면 마을로 돌아온다
	local Santa = g.sreq("ReplicatedStorage/shared/lune/sim/santa")
	local SCENES2 = g.sreq("ReplicatedStorage/shared/lune/data/scenes.generated")
	local keys = { "town", "ct" }
	for n, key in keys do
		if not mine(n) or not enter(key) then
			continue
		end
		arrive()
		visits += 1
		rig.last = "산타 " .. key
		local okIn, whyIn = World.santaEnter(session(), false, true)
		expect(okIn, "산타 레이드에 들어간다 " .. key .. " — " .. tostring(whyIn))
		go(1.5)
		expect(SCENES2.base(session().scene) == Santa.DATA.scene, "산타의 방에 있다 " .. tostring(session().scene))
		local roomKey = session().scene
		for turn = 1, 60 do
			if session().scene ~= roomKey then
				break
			end
			local room = World.room(roomKey)
			local mob = room and Santa.mobOf(room) or nil
			if not mob then
				break
			end
			if turn == 40 then
				mob.hp = math.min(mob.hp, 1)
			end
			local dir = if mob.x < state.body.x then "left" else "right"
			hold(dir, true)
			go(math.clamp(math.abs(mob.x - state.body.x) / 150, 0.05, 1))
			hold(dir, false)
			local n2 = pick(slots)
			rig.key(n2, true)
			go(0.2)
			rig.key(n2, false)
			go(0.2)
			if rnd() < 0.3 then
				act()
				closeAll()
			end
		end
		go(Santa.DATA.down + 3)
		expect(SCENES2.base(session().scene) ~= Santa.DATA.scene, "쓰러뜨리면(또는 문으로) 방을 나와 있다 " .. tostring(session().scene))
		canMove()
	end
end

if MODE == "rift" then
	rift()
elseif MODE == "boss" then
	boss()
elseif MODE == "santa" then
	santa()
else
	field()
	if not MODE then
		expect(visits >= 5, "맵을 돌았다 " .. visits)
		visits = 0
		rift(1)
		visits = 0
		boss(1)
	end
end

quiet = true
Net.FireClient = fire0
if MODE then
	print(("[쓸기] %s %s 씨앗 %d 조각 %d: 들른 곳 %d"):format(MODE, WHO, SEED, PART, visits))
end
local bad = {}
for _, k in order do
	local e = seen[k]
	local line = ("%s %d번 | %s | 하던 것: %s"):format(k, e.n, e.first, tostring(e.last))
	if MODE then
		print("[이상] " .. line)
	end
	if not KNOWN[e.kind] then
		table.insert(bad, line)
	end
end
for _, e in rig.order do
	if not string.find(e, "^붙이기") then
		table.insert(bad, "[오류] " .. string.sub(e, 1, 300))
	end
end
expect(#bad == 0, "이상한 움직임이 없다: " .. table.concat(bad, "\n      "))
g.close()
