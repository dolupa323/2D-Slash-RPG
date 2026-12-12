-- 「달의 계승자」 — 구름 군도의 바람에서 몸이 하는 일(2026-12-13 S741 — shared/lune/sim/wind.luau · client/lune/rideView.luau):
--  사용자: "구름에서 뛰면 사이에 펫끼면 펫 고장나버려" · "구름에서 아래키누르면 안튀고" · "바람이랑, 구름 이 지역로직이 버그가 많이발생해 이거 제대로확인해"
--  ① 구름은 ↓를 누르고 있어도 튄다 · ↓ + 뛰기는 지나 내려간다 ② 뛰기를 일찍 · 늦게 눌러도 높이 튄다(눌러서 낮아지지 않는다)
--  ③ 대쉬 · 떠서 쓰는 스킬은 바람 기둥을 놓지 않는다 ④ 날개 발판의 어디에서 날든 · 나는 동안 제자리 기술을 써도 정해진 곳에 내린다
--  ⑤ 펫은 구름에서 튀지 않고 기둥에 실리지 않는다 — 영웅이 그 곁에서 무엇을 하든 되풀이해 순간 이동하지 않는다 ⑥ 바람이 없는 맵은 전과 똑같다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local G = req("ReplicatedStorage/shared/lune/config/game")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local Wind = req("ReplicatedStorage/shared/lune/sim/wind")
MOCK("Client/lune/sprite", {
	new = function(_, id)
		local s = { char = { id = id }, label = { Visible = true } }
		function s.set() end
		function s.destroy() end
		return s
	end,
	frameAt = function()
		return 1
	end,
	sizeOn = function(v)
		return v
	end,
})
local RideView = req("Client/lune/rideView")
local DT = 1 / 60
local W = Wind.W

-- 바람이 있는 맵들(이름 차례)
local KEYS = {}
for key, sc in SCENES.scenes do
	if sc.winds and #sc.winds > 0 then
		table.insert(KEYS, key)
	end
end
table.sort(KEYS)
eq(#KEYS, 12, "바람이 있는 맵 = 바람개비 마을 + 세로 사냥터 열하나")

local function body(x: number, y: number, ground: boolean)
	return { x = x, y = y, vx = 0, vy = 0, ground = ground, air = 0 } :: any
end
local function each(kind: string, f)
	for _, key in KEYS do
		local scene = SCENES.scenes[key]
		for i, w in scene.winds do
			if w.k == kind then
				f(scene, w, i, ("%s %s %d"):format(key, kind, i))
			end
		end
	end
end
-- 구름 위에서 떨어져 secs초: 튄 수 · 첫 튐 뒤 가장 높이(도트) · press[걸음] = 그 걸음(첫 튐부터 센다 — 0 = 튄 다음 걸음)에 뛰기를 누른다
local function bounce(scene, w, opt)
	local b = body((w.x1 + w.x2) / 2, w.y - 60, false)
	local n, top, since = 0, 0, -1
	for _ = 1, opt.secs * 60 do
		if since >= 0 then
			since += 1
		end
		P.step(scene, b, { mx = 0, down = opt.down, hold = opt.hold, jump = opt.press ~= nil and since == opt.press }, DT)
		if (b.bounced or 0) > n then
			n = b.bounced
			if since < 0 then
				since = 0
			end
		end
		if since >= 0 and n == 1 then
			top = math.max(top, w.y - b.y)
		end
	end
	return n, top, b
end

-- ① ↓를 누르고 있어도 튄다 · ↓ + 뛰기 = 지나 내려간다
each("cloud", function(scene, w, _, name)
	local n, top = bounce(scene, w, { secs = 6, down = true })
	expect(n >= 5 and top > 100, ("%s: ↓를 누르고 있어도 튄다(6초에 %d번 · %d점)"):format(name, n, top))
	for _, wait in { 0, 6, 20, 40, 60 } do -- 튄 뒤 몇 걸음째에 ↓ + 뛰기를 누르나(오르는 중 · 꼭대기 · 내려오는 중)
		local b = body((w.x1 + w.x2) / 2, w.y - 60, false)
		local since, under, hops = -1, false, 0
		for _ = 1, 360 do
			if since >= 0 then
				since += 1
			end
			local now = since == wait + 1
			P.step(scene, b, { mx = 0, down = now, jump = now }, DT)
			if since < 0 and (b.bounced or 0) == 1 then
				since = 0
			end
			hops = b.bounced or 0
			if b.ground and b.y > w.y + 1 then
				under = true
				break
			end
		end
		expect(under and hops == 1, ("%s: 튄 지 %d걸음에 ↓ + 뛰기 → 구름을 지나 아래에 내려선다(튄 수 %d · 선 곳 %d)"):format(name, wait, hops, b.y))
		expect(b.through == nil and b.cloud == nil, name .. ": 내려서면 구름에서 쓰던 것을 지운다")
	end
	-- 다음에 내려서면 다시 튄다(지나가는 것은 한 번뿐)
	local b = body((w.x1 + w.x2) / 2, w.y - 60, false)
	b.through = nil
	for _ = 1, 60 do
		P.step(scene, b, { mx = 0 }, DT)
	end
	expect((b.bounced or 0) >= 1, name .. ": 다시 내려서면 튄다")
end)

-- ② 뛰기를 누른 때: 튄 바로 뒤(0.25초 안) · 내려서기 바로 앞(0.12초 안)이면 높이 튄다 · 그 밖의 때에도 누르지 않은 것보다 낮아지지 않는다
do
	local scene, w = SCENES.scenes.r10t, nil
	for _, v in scene.winds do
		if v.k == "cloud" then
			w = v
			break
		end
	end
	local _, plain = bounce(scene, w, { secs = 3 })
	local _, high = bounce(scene, w, { secs = 3, hold = true })
	expect(plain > 105 and plain < 120 and high > 160 and high < 176, ("그냥 튀면 %.0f점 · 누르고 있으면 %.0f점"):format(plain, high))
	for press = 1, 60 do
		local _, top, b = bounce(scene, w, { secs = 1.6, press = press })
		expect(top >= plain - 0.5, ("튄 지 %d걸음에 뛰기: %.0f점 — 누르지 않은 %.0f점보다 낮지 않다"):format(press, top, plain))
		if press <= 14 then
			expect(top > plain + 20, ("튄 지 %d걸음에 뛰기 = 높이 튄다(%.0f점)"):format(press, top))
			expect((b.air or 0) == 0, "높이 튀어도 공중 뛰기는 남아 있다")
		end
	end
	-- 내려서기 바로 앞
	for ahead = 1, 6 do
		local b = body((w.x1 + w.x2) / 2, w.y - 60, false)
		local hit
		local p = table.clone(b)
		for k = 1, 120 do
			P.step(scene, p, { mx = 0 }, DT)
			if (p.bounced or 0) == 1 then
				hit = k
				break
			end
		end
		local top = 0
		for k = 1, hit + 50 do
			P.step(scene, b, { mx = 0, jump = k == hit - ahead }, DT)
			if (b.bounced or 0) == 1 then
				top = math.max(top, w.y - b.y)
			end
		end
		expect(top > 160, ("내려서기 %d걸음 앞에 뛰기 = 높이 튄다(%.0f점)"):format(ahead, top))
	end
end

-- ③ 바람 기둥: 대쉬 · 떠서 쓰는 스킬(떨어지지 않는 동안)은 기둥을 놓지 않는다 — 그 높이에 멈췄다가 이어 오른다 · 옆으로 나가면 놓는다
each("lift", function(scene, w, i, name)
	local cx = (w.x1 + w.x2) / 2
	local b = body(cx, w.bottom, true)
	P.step(scene, b, { mx = 0, jump = true }, DT)
	for _ = 1, 20 do
		P.step(scene, b, { mx = 0 }, DT)
	end
	eq(b.lift, i, name .. ": 탔다")
	local y = b.y
	for _ = 1, 40 do
		P.step(scene, b, { mx = 0, vx = 0, float = true }, DT)
	end
	expect(b.y == y and b.lift == i, name .. ": 떠서 쓰는 스킬 동안 그 높이에 멈춘다")
	local low = b.y
	for _ = 1, 360 do
		P.step(scene, b, { mx = 0 }, DT)
		low = math.max(low, b.y)
		if b.ground then
			break
		end
	end
	expect(low <= y + 0.5 and b.ground and math.abs(b.y - w.top) < 0.5, ("%s: 스킬이 끝나면 이어 올라 꼭대기에 선다(가장 낮게 %.0f · 선 곳 %.0f)"):format(name, low, b.y))
	-- 기둥 밖으로 나가는 대쉬
	local d = body(cx, w.bottom, true)
	P.step(scene, d, { mx = 0, jump = true }, DT)
	for _ = 1, 20 do
		P.step(scene, d, { mx = 0 }, DT)
	end
	for _ = 1, 12 do
		P.step(scene, d, { mx = 0, vx = 300, float = true }, DT)
	end
	P.step(scene, d, { mx = 0 }, DT)
	expect(d.x <= w.x2 or d.lift == nil, name .. ": 대쉬로 나가면 놓는다")
	-- 제자리 공격은 기둥에서 그대로 오른다
	local a = body(cx, w.bottom, true)
	P.step(scene, a, { mx = 0, jump = true }, DT)
	for _ = 1, 360 do
		P.step(scene, a, { mx = 0, vx = 0, down = false, cast = true }, DT)
		if a.ground then
			break
		end
	end
	expect(a.ground and math.abs(a.y - w.top) < 0.5, name .. ": 공격을 이어 쓰며 타도 꼭대기에 선다")
end)

-- ④ 날개 발판: 나는 동안 제자리 기술(걷는 것 · 떠서 쓰는 것)을 써도 정해진 곳에 내린다 · 대쉬는 날기를 끝낸다
each("pad", function(scene, w, _, name)
	for _, skill in { { vx = 0 }, { vx = 30 }, { vx = 0, float = true }, { mx = 1, speed = 0.4 } } do
		local b = body((w.x1 + w.x2) / 2, w.y, true)
		expect(Wind.launch(scene, b) ~= nil, name .. ": 난다")
		local t = 0
		for k = 1, 300 do
			local input = { mx = 0 } :: any
			if k > 10 and k < 60 then
				input = { mx = skill.mx or 0, vx = skill.vx, speed = skill.speed, float = skill.float, down = false, cast = true }
			end
			P.step(scene, b, input, DT)
			t = k
			if b.ground then
				break
			end
		end
		expect(b.ground and math.abs(b.x - w.tx) <= 8 and math.abs(b.y - w.ty) < 0.5, ("%s: 나는 동안 공격해도 (%d, %d)에 내린다 — 선 곳 (%d, %d) · %.1f초"):format(name, w.tx, w.ty, b.x, b.y, t / 60))
	end
	-- 발판의 어디에서 · 무엇을 누른 채 날든 같은 곳에 내린다(전에는 4층 발판의 왼쪽 끝에서 날면 4층에 도로 내려섰다)
	for x = w.x1 - 4, w.x2 + 4 do
		for _, held in { -1, 0, 1 } do
			local e = body(x, w.y, true)
			if Wind.launch(scene, e) then
				for _ = 1, 300 do
					P.step(scene, e, { mx = held, jump = held ~= 0 }, DT)
					if e.ground then
						break
					end
				end
				expect(e.ground and math.abs(e.x - w.tx) <= 8 and math.abs(e.y - w.ty) < 0.5, ("%s: 발판의 x%d에서 날아도 (%d, %d)에 내린다 — 선 곳 (%d, %d)"):format(name, x, w.tx, w.ty, e.x, e.y))
			end
		end
	end
	local b = body((w.x1 + w.x2) / 2, w.y, true)
	Wind.launch(scene, b)
	for _ = 1, 10 do
		P.step(scene, b, { mx = 0 }, DT)
	end
	P.step(scene, b, { mx = 0, vx = 300, float = true }, DT)
	expect(b.fly == nil, name .. ": 대쉬는 날기를 끝낸다(제 뜻대로 움직인다)")
end)

-- ⑤ 펫
--  구름 곁의 자리마다: 영웅이 구름에서 튄다(그냥 · ↓를 누른 채 · 뛰기를 누른 채) · 펫은 구름 위 · 구름 밑 · 위층 · 아래층에서 시작한다
local function petRun(scene, hx, hy, px, py, secs, input)
	local rv = RideView.new({}, 10, scene)
	rv:setPets({ "a" })
	rv.body = body(px, py, false)
	local b = body(hx, hy, false)
	local t, tele, air, lx, ly = 0, 0, 0, nil, nil
	for f = 1, secs * 60 do
		t += DT
		P.step(scene, b, input(f, b), DT)
		rv:update(t, DT, b.x, b.y, 1, math.abs(b.vx) > 1, not b.ground, false, {}, function() end)
		local pb = rv.body
		if lx and (math.abs(pb.x - lx) > 20 or math.abs(pb.y - ly) > 20) then
			tele += 1
		end
		lx, ly = pb.x, pb.y
		if not pb.ground then
			air += DT
		end
	end
	return rv.body, tele, air, b
end
each("cloud", function(scene, w, _, name)
	local cx = (w.x1 + w.x2) / 2
	for label, input in {
		["그냥 튄다"] = function()
			return { mx = 0 }
		end,
		["↓를 누른 채"] = function()
			return { mx = 0, down = true }
		end,
		["뛰기를 누른 채"] = function(f)
			return { mx = 0, hold = true, jump = f % 40 == 1 }
		end,
		["좌우로 오간다"] = function(f, b)
			return { mx = if b.x < cx - 12 then 1 elseif b.x > cx + 12 then -1 elseif f % 120 < 60 then 1 else -1 }
		end,
	} do
		for _, at in { { cx, w.y }, { cx - 10, w.y - 40 }, { cx, w.y + 24 }, { w.x1 - 30, w.y - 60 }, { w.x2 + 30, w.y - 60 } } do
			if not P.solidBox(scene, at[1], at[2]) then
				local pb, tele, air = petRun(scene, cx, w.y - 60, at[1], at[2], 10, input)
				local say = ("%s · 영웅 %s · 펫 (%d, %d): "):format(name, label, at[1], at[2])
				eq(pb.bounced or 0, 0, say .. "펫은 구름에서 튀지 않는다")
				expect(pb.lift == nil, say .. "펫은 기둥에 실리지 않는다")
				expect(tele <= 2, say .. ("순간 이동 %d번(10초)"):format(tele))
				expect(air < 4, say .. ("떠 있던 시간 %.1f/10초"):format(air))
			end
		end
	end
end)
-- 마구 돌아다니는 사람(맵마다 90초): 펫은 한 번도 튀지 않고 기둥에 실리지 않는다 · 영웅이 2초 넘게 서 있으면 곁에 서 있다
for n, key in KEYS do
	local scene = SCENES.scenes[key]
	local rnd = Random.new(7410 + n)
	local rv = RideView.new({}, 10, scene)
	rv:setPets({ "a", "b", "c" })
	local all = { rv, rv.extra[2], rv.extra[3] }
	local clouds = {}
	for _, w in scene.winds do
		if w.k == "cloud" then
			table.insert(clouds, w)
		end
	end
	local b = body(scene.spawn.x, scene.spawn.y, true)
	local t, dir, still, apart, rode, seg = 0, 1, 0, 0, 0, { till = 0, f = 0 } :: any
	local tele, last = 0, {}
	while t < 90 do
		t += DT
		if t >= seg.till then
			local r = rnd:NextNumber()
			seg = { till = t + rnd:NextNumber(0.3, 2.5), mx = rnd:NextInteger(-1, 1), jump = rnd:NextNumber() < 0.5, down = rnd:NextNumber() < 0.15, hold = rnd:NextNumber() < 0.3, f = 0 }
			if r < 0.3 then
				local c = clouds[rnd:NextInteger(1, #clouds)]
				seg.mx, seg.jump = if c.x1 + 24 > b.x then 1 else -1, true
			elseif r < 0.4 then
				seg.mx, seg.jump, seg.down, seg.till = 0, false, false, t + 5
			elseif r < 0.5 then -- 구름 위로 바로(튀는 자리를 넉넉히 겪게)
				local c = clouds[rnd:NextInteger(1, #clouds)]
				b.x, b.y, b.vy, b.ground, seg.mx = (c.x1 + c.x2) / 2, c.y - 30, 0, false, 0
			end
		end
		seg.f += 1
		if seg.mx ~= 0 then
			dir = seg.mx
		end
		if P.step(scene, b, { mx = seg.mx, jump = seg.jump and seg.f % 24 == 1, down = seg.down, hold = seg.hold }, DT) == "respawn" then
			b.ground = true
		end
		rv:update(t, DT, b.x, b.y, dir, math.abs(b.vx) > 1, not b.ground, false, {}, function() end)
		still = if b.ground and seg.mx == 0 then still + DT else 0
		for i, p in all do
			rode += (p.body.bounced or 0) + (if p.body.lift then 1 else 0)
			if still > 2 and (math.abs(p.body.y - b.y) > 72 or not p.body.ground) then
				apart += DT
			end
			if last[i] and (math.abs(p.body.x - last[i][1]) > 20 or math.abs(p.body.y - last[i][2]) > 20) then
				tele += 1
			end
			last[i] = { p.body.x, p.body.y }
		end
	end
	eq(rode, 0, key .. ": 90초 동안 펫 셋이 구름에서 튀거나 기둥에 실린 적이 없다")
	expect(apart < 1, ("%s: 영웅이 2초 넘게 서 있는데 펫이 곁에 없거나 떠 있던 시간 %.1f초"):format(key, apart))
	expect(tele < 3 * 45, ("%s: 펫 셋의 순간 이동 %d번(90초)"):format(key, tele))
end

-- ⑥ 바람이 없는 맵: 이 걸음의 셈은 전과 같다(입력을 바꾸지 않는다 · 남은 것을 지운다)
do
	local scene
	for key, sc in SCENES.scenes do
		if not sc.winds and not sc.sea and key ~= "r10t" then
			scene = sc
			break
		end
	end
	local input = { mx = 1, jump = true, down = true, hold = true }
	local b = body(scene.spawn.x, scene.spawn.y, true)
	b.lift, b.fly, b.cloud, b.through, b.early = 1, { vx = 1, t = 0 }, 1, 1, true
	expect(Wind.pre(scene, b, input, DT) == input, "바람이 없는 맵: 입력 그대로")
	expect(b.lift == nil and b.fly == nil and b.cloud == nil and b.through == nil and b.early == nil, "바람이 없는 맵: 남은 것을 지운다(바람개비 마을에서 튀던 채로 문을 지난 사람)")
end
