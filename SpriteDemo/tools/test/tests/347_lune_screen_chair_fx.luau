-- 「달의 계승자」 — 레전드리 의자 다섯 · 유니크 의자 셋의 이펙트 · 열기구의 오르내림(2026-12-29 S888 · S903 — 자료 공방 design/chair.js의 fx · lift · 화면 client/lune/chairView.luau)
--  사용자: "지금 우리 레전더리 의자들 좀더 멋진효과가 많았으면하네 좀 밋밋한느낌?" · "열기구 좀 위아래 고저차 좀더 높게 왔다갔다하는 재미있는느낌으로" · "유니크 의자들도 너무 밋밋해 작업해야할듯"(S903)
--  보는 것: ① 레전드리 · 유니크(전광판 빼고 — 사용자 "그 전투력 표기되는 의자는 그냥 그대로 둬도된다")는 이펙트가 있고 그 밖의 의자에는 없다 ② 오르내림의 셈(땅속으로 안 내려감 · 천장 · 뚝 끊기지 않음 · 되풀이 이음매)
--   ③ 진짜로 앉으면 보이고 일어나면 사라진다 ④ 열기구 · 앉은 사람이 같은 만큼 오르내린다 · 이름표의 가로는 흔들리지 않는다
--   ⑤ 남이 앉은 의자: 「다른 사람의 스킬 효과」를 끄면 이펙트만 사라진다(내 것은 그대로) · 흐리게면 함께 비친다 ⑥ 화면 오류가 없다
local g = SCREEN_GAME({ seed = 347, who = "riven", levels = { riven = 200, mooni = 200 } })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local ViewOpts = g.creq("Client/lune/viewOpts")
local ChairView = g.creq("Client/lune/chairView")
local CH = g.creq("ReplicatedStorage/shared/lune/data/chair.generated")
local CHARS = g.creq("ReplicatedStorage/shared/lune/data/chars.generated").chars
rig.run(3)
local other = g.addOther(900801, "mooni", "가")
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.2)
end
closeAll()

-- ---------- ① 자료 ----------
local LEG, LIFT = {}, nil
for _, q in CH.list do
	if q.grade == "legendary" or (q.grade == "unique" and not q.board and q.free ~= "seol") then -- (설날의 「떡국 밥상」은 그림 안에서 김이 피어오른다 — S916)
		table.insert(LEG, q)
		expect(q.fx ~= nil, q.name .. ": 이펙트가 있다")
		local char = CHARS[q.fx or ""]
		expect(char ~= nil and char.clips.back ~= nil and char.clips.front ~= nil, q.name .. ": 뒤 겹 · 앞 겹의 그림")
		for name, clip in if char then char.clips else {} do
			expect(#clip.frames >= 4, ("%s: %s의 장 수 %d"):format(q.name, name, #clip.frames))
		end
	else
		eq(q.fx, nil, q.name .. ": 레어 · 에픽 의자와 전광판에는 이펙트가 없다")
	end
	if q.lift then
		expect(LIFT == nil, "떠오르는 의자는 하나")
		LIFT = q
	end
end
eq(#LEG, 8, "이펙트가 있는 의자의 수(레전드리 다섯 · 유니크 셋)")
expect(LIFT ~= nil and LIFT.id == "chair_balloon", "떠오르는 의자 = 열기구")

-- ---------- ② 오르내림의 셈 ----------
do
	local L = LIFT.lift
	for _, high in { 0, 20, L.high } do
		local lo, hi, step, px, py = math.huge, -math.huge, 0, nil, nil
		for i = 0, 60 * L.period * 2 do
			local x, y = ChairView.liftAt(L, i / 60, high)
			lo, hi = math.min(lo, y), math.max(hi, y)
			if px then
				step = math.max(step, math.abs(y - py), math.abs(x - px))
			end
			px, py = x, y
		end
		expect(lo >= 0, ("높이 %d: 땅속으로 내려가지 않는다(가장 낮을 때 %d)"):format(high, lo))
		expect(hi <= high + L.base + 4 and hi >= high + L.base, ("높이 %d: 가장 높을 때 %d"):format(high, hi))
		expect(step <= 5, ("높이 %d: 한 장면(1/60초)에 가장 크게 움직인 것 %d점 — 뚝 끊기지 않는다"):format(high, step))
	end
	expect(L.high >= 50, "고저차가 크다 " .. L.high)
end

-- ---------- ③ ④ 진짜로 앉는다 ----------
World.jump(ME, "r1a1")
World.jump(other.p, "r1a1")
rig.run(4)
rig.from(other.p, "Ready")
rig.run(1)
closeAll()
local A, B = World.session(ME), World.session(other.p)
for _, s in { A, B } do
	s.trust, s.hero.god = true, true
	s.acct.bm.chairs = s.acct.bm.chairs or {}
	for _, q in LEG do
		s.acct.bm.chairs[q.id] = true
	end
end
local X = 290
state.body.x, A.hero.x = X, X
rig.run(1.5)
B.hero.x, B.hero.y = X + 150, state.body.y
rig.run(0.5)
local function open(p, s, id: string): any
	s.fightAt = nil
	local r = rig.from(p, "Cash", "chair", { a = "open", id = id, d = 1 })
	rig.run(0.6)
	return r
end
local function stand(p)
	rig.from(p, "Cash", "chair", { a = "stand" })
	rig.run(0.6)
end
local function seen(v): (boolean, boolean) -- 뒤 겹이 보이는가 · 앞 겹이 보이는가
	return v ~= nil and v.fxBack ~= nil and v.fxBack.label.Visible, v ~= nil and v.fx ~= nil and v.fx.front.label.Visible
end
local meId, otherId = state.myId, other.p.UserId
for _, q in LEG do
	open(ME, A, q.id)
	expect(state.chairs:sitting(), q.name .. ": 앉았다")
	local v = state.chairs.views[meId]
	local b, f = seen(v)
	expect(b and f, q.name .. ": 앉으면 이펙트가 보인다")
	-- 천문대(S903): 밤하늘이 열린 동안에는 별 점을 뺀 건물 그림이 의자 그림을 갈음한다(두 벌이 겹쳐 보이지 않는다)
	eq(v.fxBare ~= nil, q.id == "chair_observatory", q.name .. ": 건물만의 그림이 있는가")
	expect(v.sprite.label.Visible == (v.fxBare == nil) and (v.fxBare == nil or v.fxBare.label.Visible), q.name .. ": 의자 그림은 언제나 한 벌만 보인다")
	-- 뒤 겹의 층(S903): 주민(30) · 몬스터(40)를 덮지 않는다 · 천문대의 밤하늘은 건물과 발판(10)보다도 뒤
	local holder = v.fxBack.label.Parent
	eq(holder.Name, if q.sky then "ChairSky" else "ChairBack", q.name .. ": 뒤 겹이 놓인 층")
	expect(holder.ZIndex < state.view.npcLayer.ZIndex and (not q.sky or holder.ZIndex < 10), q.name .. ": 주민 뒤")
	eq(q.sky == true, q.id == "chair_observatory", "하늘이 열리는 의자는 천문대뿐")
	if v.fxBare then
		expect(v.fxBare.label.ZIndex == v.sprite.label.ZIndex and v.fxBare.label.ZIndex < state.sprite.label.ZIndex, "건물은 앉은 사람 뒤")
	end
	expect(v and v.fxBack.label.ZIndex <= v.sprite.label.ZIndex and v.fx.front.label.ZIndex > state.sprite.label.ZIndex, q.name .. ": 뒤 겹은 의자 뒤 · 앞 겹은 사람 앞")
	if q.lift then
		local lo, hi, tagLo, tagHi = math.huge, -math.huge, math.huge, -math.huge
		local base = nil
		for _ = 1, 130 do
			rig.run(0.05)
			local _, ly = state.chairs:lift(meId, state.now)
			local c = state.chairs.recs[meId]
			local _, hy = state.chairs:seat(meId, "riven", state.now)
			base = base or hy + ly
			lo, hi = math.min(lo, ly), math.max(hi, ly)
			tagLo, tagHi = math.min(tagLo, state.seatX or 0), math.max(tagHi, state.seatX or 0)
			expect(math.abs(state.drawY - hy) < 0.51, ("몸이 자리와 함께 오르내린다 — 몸 %.1f 자리 %.1f"):format(state.drawY, hy))
			expect(math.abs(v.sprite.lastY - (c.y - ly)) < 0.51, "열기구 그림도 같은 만큼")
		end
		expect(hi - lo >= 60, ("고저차 %d점"):format(hi - lo))
		expect(tagHi - tagLo <= 2.01, ("이름표의 가로는 바구니처럼 흔들리지 않는다(%.1f점)"):format(tagHi - tagLo))
		expect(v.fx.ride ~= nil and v.fx.ride.label.Visible, "불꽃 · 별가루가 열기구를 따라다닌다")
	end
	stand(ME)
	expect(not state.chairs:sitting() and state.chairs.views[meId] == nil, q.name .. ": 일어나면 의자도 이펙트도 없다")
	expect(v.fxBack.label.Parent == nil and v.fx.front.label.Parent == nil, q.name .. ": 그림 조각이 남지 않는다")
	expect(next(state.chairs.lifts) == nil, q.name .. ": 오르내림의 기록도 남지 않는다")
end
-- 천장이 낮으면 그만큼만
do
	local real = state.chairs.headroom
	state.chairs.headroom = function()
		return LIFT.lift.top + LIFT.lift.base + 15
	end
	open(ME, A, LIFT.id)
	eq(state.chairs.lifts[meId] and state.chairs.lifts[meId].high, 15, "천장이 낮은 곳에서는 15점만 오른다")
	stand(ME)
	state.chairs.headroom = function()
		return 10
	end
	open(ME, A, LIFT.id)
	eq(state.chairs.lifts[meId] and state.chairs.lifts[meId].high, 0, "아주 낮으면 치솟지 않는다")
	stand(ME)
	state.chairs.headroom = real
	expect(real(X, state.body.y) > 0, "진짜 맵의 머리 위 " .. tostring(real(X, state.body.y)))
end

-- ---------- ⑤ 남이 앉은 의자 ----------
for _, q in LEG do
	open(other.p, B, q.id)
	rig.run(0.4)
	local v = state.chairs.views[otherId]
	local b, f = seen(v)
	expect(b and f, q.name .. ": 남이 앉아도 이펙트가 보인다")
	ViewOpts.fx = false
	rig.run(0.1)
	b, f = seen(v)
	expect(not b and not f and v.sprite.label.Visible, q.name .. ": 「다른 사람의 스킬 효과」를 끄면 이펙트만 사라진다")
	expect(v.fxBare == nil or not v.fxBare.label.Visible, q.name .. ": 끈 동안 원래 의자 그림으로")
	for name, sp in v.fx do
		expect(not sp.label.Visible, q.name .. ": 끈 동안 " .. name .. "도 안 보인다")
	end
	if q.id == LEG[1].id then
		open(ME, A, q.id)
		b, f = seen(state.chairs.views[meId])
		expect(b and f, "끈 동안에도 내가 앉은 의자의 이펙트는 보인다")
		stand(ME)
	end
	ViewOpts.fx = true
	ViewOpts.others = 1
	rig.run(0.2)
	expect(math.abs(v.fxBack.label.ImageTransparency - (1 - ViewOpts.veil())) < 0.011 and v.fx.front.label.ImageTransparency == v.sprite.label.ImageTransparency, q.name .. ": 흐리게면 의자와 함께 비친다")
	ViewOpts.others = 0
	rig.run(0.2)
	expect(v.fxBack.label.ImageTransparency == 0, q.name .. ": 그대로로 돌리면 진하다")
	stand(other.p)
	expect(state.chairs.views[otherId] == nil, q.name .. ": 남이 일어나면 사라진다")
end
eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
