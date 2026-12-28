-- 「달의 계승자」 — 게임 설정의 「다른 사람의 캐릭터」 [그대로 · 흐리게 · 더 흐리게](2026-12-29 S885)
--  사용자: "옵션에서 캐릭터를 타 캐릭터 희미하게 할수있는기능 넣어줄래? 내 캐릭터만 원래대로 보고 파티플레이할때 구분이 잘안가니까"
--  보는 것: ① 창의 단추를 진짜로 눌러 바뀌고 저장된다(다시 들어와도 남는 꼴) ② 다른 사람의 몸 · 탈것 · 펫 · 소환수 · 수호령 · 의자가 그만큼 비친다
--   ③ 내 몸 · 내 펫 · 내 탈것은 그대로 · 맨 앞 ④ 그대로로 돌리면 모두 처음과 같다(비침 · 층)
local g = SCREEN_GAME({ seed = 346, who = "riven", levels = { riven = 200, reaper = 200, mooni = 200 } })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local Account = g.sreq("ReplicatedStorage/shared/lune/sim/account")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local ViewOpts = g.creq("Client/lune/viewOpts")
local RideView = g.creq("Client/lune/rideView")
local RIDE = g.creq("ReplicatedStorage/shared/lune/data/ride.generated")
rig.run(3)
local ps = { g.addOther(900501, "reaper", "가"), g.addOther(900502, "mooni", "나") }
local S = { g.session(), World.session(ps[1].p), World.session(ps[2].p) }
for _, s in S do
	while s.hero.level < 200 do
		Hero.gainXp(s.hero, 1e12)
	end
	Hero.advanceAll(s.hero)
	s.hero.god, s.trust = true, true
end
World.jump(ME, "r2a2")
rig.run(4)
for _, o in ps do
	World.jump(o.p, "r2a2")
	rig.from(o.p, "Ready")
	rig.run(1)
	rig.from(o.p, "Party", "invite", ME.UserId)
	rig.run(0.3)
	rig.from(ME, "Party", "accept")
	rig.run(1)
end
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.2)
end
closeAll()
local function cast(k: number, id: string)
	local s = S[k + 1]
	s.skill = nil
	table.clear(s.hero.cds)
	s.hero.kit.souls = 99
	s.hero.x, s.hero.y = S[1].hero.x + 20 * k, S[1].hero.y
	rig.from(ps[k].p, "Skill", id, 1, s.hero.x, s.hero.y, 1)
	rig.run(1)
end
cast(1, "rp_ghost2")
cast(2, "mn_guard")
-- 탈것 · 펫(화면이 받은 명단처럼 바로 얹는다)
local mount = "mount_top200_griffin"
local pet = "pet_top200_griffin"
local function dress()
	for _, o in state.others.list do
		o.rv:setRide(mount)
		o.rv:setPets({ pet, pet })
	end
	state.ride:setRide(mount)
	state.ride:setPets({ pet, pet })
end
dress()
rig.run(0.4)
-- 모든 것을 모은다: { 이름 = 비침 } — 다른 사람의 것 · 내 것
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 0.011
end
local function rides(rv, out, tag: string)
	out[tag .. " 탈것"] = rv.mount and rv.mount.label.ImageTransparency
	out[tag .. " 탈것의 등"] = rv.front and rv.front.label.ImageTransparency
	out[tag .. " 펫"] = rv.pet and rv.pet.label.ImageTransparency
	for k, e in rv.extra do
		out[tag .. " 펫" .. k] = e.pet and e.pet.label.ImageTransparency
	end
end
local function look(): (any, any, any)
	local others, mine, z = {}, { ["내 몸"] = state.sprite.label.ImageTransparency }, {}
	for _, o in state.others.list do
		others[o.class .. " 몸"] = o.sprite.label.ImageTransparency
		rides(o.rv, others, o.class)
		z[o.class] = o.sprite.label.ZIndex
	end
	rides(state.ride, mine, "내")
	return others, mine, z
end
local function count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
-- 리퍼의 소환수(그림판 pics의 rs_* — 그 공격 그림 rq_*는 스킬 효과라 세지 않는다)의 비침 가운데 가장 진한 것
local function summon(): number
	local best = 1
	for i = 1, state.cast.picN do
		if state.cast.pics[i].who:sub(1, 3) == "rs_" then
			best = math.min(best, state.cast.pics[i].label.ImageTransparency)
		end
	end
	return best
end
local o0, m0, z0 = look()
eq(count(o0), 10, "다른 사람 둘의 몸 · 탈것 · 탈것의 등 · 펫 둘")
for k, t in o0 do
	expect(near(t, 0), "처음에는 그대로: " .. k .. " " .. t)
end
local sum0 = summon()
expect(sum0 < 0.4, "리퍼의 소환수가 나와 있다 " .. sum0)
-- ① 창의 단추
Windows.open("sound", nil, true)
rig.run(0.4)
-- row = 같은 이름의 단추 가운데 위에서 몇째 줄(1 = 다른 사람의 캐릭터 · 2 = 펫 · 3 = 소환수 — S888)
local function press(text: string, row: number?): boolean
	local at = {}
	for fr, t in g.creq("Client/modules/ui/pixelText").Texts() do
		if t == text and fr.Parent then
			local ok, l = pcall(rig.layout, fr)
			if ok and l.ax > 0 then
				table.insert(at, l)
			end
		end
	end
	table.sort(at, function(a, b)
		return a.ay < b.ay
	end)
	local l = at[row or 1]
	if not l then
		return false
	end
	rig.press(l.ax + 4, l.ay + 4)
	rig.run(0.5)
	return true
end
for step, name in { "흐리게", "더 흐리게" } do
	expect(press(name), "단추 「" .. name .. "」를 눌렀다")
	eq(ViewOpts.others, step, name .. ": 설정이 바뀌었다")
	local v = ViewOpts.veil()
	expect(v < 0.7 and v > 0.1, name .. ": 비치지만 보인다 " .. v)
	rig.run(1)
	eq((S[1].acct or World.session(ME).acct or {}).sound and World.session(ME).acct.sound.others, step, name .. ": 계정에 저장된다")
	local ot, mn, z = look()
	for k, t in ot do
		expect(near(t, 1 - v), ("%s: %s 비침 %.2f(기대 %.2f)"):format(name, k, t, 1 - v))
	end
	for k, t in mn do
		expect(near(t, 0), ("%s: %s는 그대로 %.2f"):format(name, k, t))
	end
	expect(near(1 - summon(), (1 - sum0) * v), ("%s: 리퍼의 소환수도 %.2f → %.2f"):format(name, 1 - sum0, 1 - summon()))
	for c, k in z do
		expect(state.sprite.label.ZIndex > k + RideView.Z.band, name .. ": 내 캐릭터가 " .. c .. "보다 앞")
	end
	expect(state.ride.mount.label.ZIndex == state.sprite.label.ZIndex - 1 and state.ride.front.label.ZIndex == state.sprite.label.ZIndex + 1 and state.ride.pet.label.ZIndex == state.sprite.label.ZIndex - RideView.BACK, name .. ": 내 탈것 · 펫의 앞뒤 짜임은 그대로")
end
-- 저장된 꼴을 다시 읽는다(다시 접속) · 모르는 값은 그대로로
local packed = ViewOpts.into({ music = 5, sfx = 5, on = true })
eq(packed.others, 2, "저장하는 표에 실린다")
eq(Account.cleanSound(packed).others, 2, "서버가 받는다")
packed.others = 7
eq(Account.cleanSound(packed).others, nil, "모르는 값은 버린다(나머지 설정은 받는다)")
-- 의자: 남이 앉은 의자는 비치고 · 빈 의자는 그대로(chairView를 따로 지어 본다)
do
	local ChairView = g.creq("Client/lune/chairView")
	local id = nil
	for _, c in g.creq("ReplicatedStorage/shared/lune/data/chair.generated").list or {} do
		if not c.sand and not id then
			id = c.id
		end
	end
	expect(id ~= nil, "의자 " .. tostring(id))
	local cv = ChairView.new(state.view.heroLayer, state.over, state.myId)
	cv.recs = { [900501] = { id = id, x = 100, y = 100, d = 1, t = 0, s = { 900501 } }, [77] = { id = id, x = 200, y = 100, d = 1, t = 0, s = {} } }
	pcall(function()
		cv:update(1, function(uid)
			return if uid == 900501 then 7 else nil
		end, true, 0.5)
	end)
	expect(cv.views[900501] ~= nil and near(cv.views[900501].sprite.label.ImageTransparency, 0.5), "남이 앉은 의자는 비친다")
	expect(cv.views[77] ~= nil and near(cv.views[77].sprite.label.ImageTransparency, 0), "빈 의자는 그대로")
	for _, v in cv.views do
		v.sprite:destroy()
		if v.front then
			v.front:destroy()
		end
	end
end
-- ④ 되돌린다
expect(press("그대로"), "단추 「그대로」를 눌렀다")
rig.run(0.5)
local o1, _, z1 = look()
for k, t in o1 do
	expect(near(t, 0), "그대로로 돌리면 " .. k .. " " .. t)
end
eq(state.sprite.label.ZIndex, RideView.Z.me, "내 캐릭터의 층도 처음과 같다")
eq(z1.reaper, z0.reaper, "다른 사람의 층은 바뀐 적이 없다")
cast(1, "rp_ghost2") -- (앞의 소환수는 시간이 다 됐을 수 있다 — 다시 부른다)
expect(near(summon(), sum0), ("소환수도 처음과 같다 %.2f(처음 %.2f)"):format(summon(), sum0))
-- ⑤ 「펫」 · 「소환수」(2026-12-29 S888 사용자 "그리고 옵션에서 펫이랑, 소환수도 투명도 조절할수있게해줘"): 내 것까지 · 저마다 따로
for step, name in { "흐리게", "더 흐리게" } do
	expect(press(name, 2), "「펫」 줄의 「" .. name .. "」를 눌렀다")
	eq(ViewOpts.pets, step, name .. ": 펫 설정")
	eq(ViewOpts.others, 0, name .. ": 다른 사람의 캐릭터 설정은 그대로")
	eq(ViewOpts.summons, 0, name .. ": 소환수 설정은 그대로")
	local v = ViewOpts.petVeil()
	rig.run(1)
	eq(World.session(ME).acct.sound.pets, step, name .. ": 펫 설정이 저장된다")
	local ot, mn = look()
	for _, T in { ot, mn } do
		for k, t in T do
			local want = if k:find("펫") then 1 - v else 0
			expect(near(t, want), ("펫 %s: %s 비침 %.2f(기대 %.2f)"):format(name, k, t, want))
		end
	end
	expect(near(summon(), sum0), name .. ": 소환수는 그대로 " .. summon())
end
expect(press("그대로", 2), "펫을 그대로로")
cast(1, "rp_ghost2")
for step, name in { "흐리게", "더 흐리게" } do
	expect(press(name, 3), "「소환수」 줄의 「" .. name .. "」를 눌렀다")
	eq(ViewOpts.summons, step, name .. ": 소환수 설정")
	eq(ViewOpts.pets, 0, name .. ": 펫 설정은 그대로")
	local v = ViewOpts.summonVeil()
	rig.run(1)
	eq(World.session(ME).acct.sound.summons, step, name .. ": 소환수 설정이 저장된다")
	expect(near(1 - summon(), (1 - sum0) * v), ("소환수 %s: %.2f → %.2f"):format(name, 1 - sum0, 1 - summon()))
	local ot, mn = look()
	for _, T in { ot, mn } do
		for k, t in T do
			expect(near(t, 0), ("소환수 %s: %s는 그대로 %.2f"):format(name, k, t))
		end
	end
end
-- 둘을 함께 켜면 더 옅은 쪽이 아니라 곱해진다(그래도 보인다) · 저장하는 표
expect(press("흐리게", 1) and press("흐리게", 2), "다른 사람 + 펫 흐리게")
rig.run(1)
do
	local ot, mn = look()
	expect(ot["reaper 펫"] > ot["reaper 몸"] - 0.011 and ot["reaper 펫"] < 0.95, ("다른 사람의 펫은 몸보다 진하지 않고 사라지지도 않는다 %.2f"):format(ot["reaper 펫"]))
	expect(near(mn["내 펫"], 1 - ViewOpts.petVeil()) and near(mn["내 몸"], 0), "내 펫은 펫 설정만큼 · 내 몸은 그대로")
	local pk = ViewOpts.into({ music = 5, sfx = 5, on = true })
	local cl = Account.cleanSound(pk)
	expect(cl.others == 1 and cl.pets == 1 and cl.summons == 2, "세 설정이 저마다 실린다")
	pk.pets, pk.summons = 9, "x"
	cl = Account.cleanSound(pk)
	expect(cl ~= nil and cl.pets == nil and cl.summons == nil and cl.others == 1, "모르는 값은 버린다")
end
for row = 1, 3 do
	expect(press("그대로", row), row .. "째 줄을 그대로로")
end
eq(ViewOpts.others + ViewOpts.pets + ViewOpts.summons, 0, "모두 그대로")
closeAll()
eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
