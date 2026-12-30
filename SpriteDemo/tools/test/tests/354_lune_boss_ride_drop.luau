-- 하드 「검은 심장의 잔재」의 탈것 「되살아난 잔재」를 진짜 게임 전체에서(2026-12-30 S910 — 사용자 "잔재하드잡으면 엄청나게 낮은확률로 잔재 라이딩 나오게할거야 0.0001 막 이런확률로  그리핀처럼 날아다니는 탈것에 생긴건 잔재랑 똑같은느낌으로")
--  ① 확률: 하드 잔재만 · 꼭 0.0001(1만 번에 한 번) · 드롭률 배율만큼 · 상자 하나에 한 번
--  ② 상자에서 나와 땅에 떨어진다 → 주운 사람의 계정에(저장) · 모든 서버에 알린다 · 이미 가진 사람은 줍지 못하고 땅에 남는다 · 줍지 않고 방이 닫히면 없는 사람에게
--  ③ 그리폰과 같은 나는 탈것: 빠르기 · 날기 · 대쉬 · 그림(날기 · 대시 동작과 앞 그림) · 타면 뜬다
--  ④ 보스 창(하드)에 한 줄 · 노말에는 없다 · 창이 폰에서도 들어간다
local g = SCREEN_GAME({ seed = 354, who = "riven", levels = { riven = 190 } })
local rig, state, World, Windows, Weekly = g.rig, g.state, g.World, g.Windows, g.Weekly
local ME = rig.player
local session = g.session
local RIDE = g.sreq("ReplicatedStorage/shared/lune/data/ride.generated")
local CHARS = g.sreq("ReplicatedStorage/shared/lune/data/chars.generated")
local ID = "mount_remnant"
local boss = Weekly.boss("firstdragon")

-- ① 확률
do
	local function rng(v: number)
		return { NextNumber = function() return v end }
	end
	expect(boss.pay.hard.ride ~= nil and boss.pay.hard.ride.id == ID and boss.pay.hard.ride.chance == 0.0001, "하드 잔재 · 확률 0.0001")
	expect(Weekly.rollRide(boss, "hard", rng(0.0000999)) == ID, "0.0001보다 작게 굴리면 나온다")
	expect(Weekly.rollRide(boss, "hard", rng(0.0001)) == nil and Weekly.rollRide(boss, "hard", rng(0.5)) == nil, "그 밖에는 나오지 않는다")
	expect(Weekly.rollRide(boss, "hard", rng(0.00015), nil, 2) == ID and Weekly.rollRide(boss, "hard", rng(0.0002), nil, 2) == nil, "드롭률 2배면 0.0002")
	expect(Weekly.rollRide(boss, "normal", rng(0)) == nil, "노말에서는 나오지 않는다")
	local n = 0
	for _, b in Weekly.DATA.bosses do
		for mode, p in b.pay or {} do
			if typeof(p) == "table" and p.ride then
				n += 1
				expect(b.id == "firstdragon" and mode == "hard", "탈것이 나오는 보스 " .. b.id .. " " .. mode)
			end
		end
	end
	expect(n == 1, "탈것은 하드 잔재에서만")
	-- 정말 굴려 본다: 300만 번에 300번쯤
	local r, hit = Random.new(910), 0
	for _ = 1, 3000000 do
		if r:NextNumber() < boss.pay.hard.ride.chance then
			hit += 1
		end
	end
	expect(hit > 220 and hit < 390, "300만 번 굴리면 300번쯤 — " .. hit)
end

-- ③ 자료
do
	local def, griffin = Weekly.rideDef(ID), Weekly.rideDef("mount_top200_griffin")
	expect(def ~= nil and def.speed == griffin.speed and def.fly ~= nil and def.fly.rise == griffin.fly.rise and def.fly.sink == griffin.fly.sink and def.dash ~= nil and def.dash.speed == griffin.dash.speed, "빠르기 · 날기 · 대쉬가 달빛 그리폰과 같다")
	local c = CHARS.chars[ID]
	expect(c ~= nil, "그림이 있다")
	for _, k in { "idle", "run", "jump", "fly", "dash" } do
		local a, b = c.clips[k], c.clips[k .. "_front"]
		expect(a ~= nil and b ~= nil and #a.frames == #b.frames and #a.frames >= 2, k .. " 동작과 앞 그림의 장 수")
		expect(def.bob[k] ~= nil and #def.bob[k] == #a.frames, k .. " 장마다 영웅의 자리")
	end
	expect(#c.clips.fly.frames >= 8, "날갯짓은 여덟 장 넘게")
end

rig.run(3)
World.jump(ME, "town")
rig.run(3)
local news = {}
g.sreq("ServerScriptService/server/lune/modules/rideNews")
local function dropOf()
	for id, d in World.room(session().field).drops do
		if d.kind == "ride" then
			return id, d
		end
	end
	return nil
end
local Banner = g.creq("Client/lune/guide")
local banner0 = Banner.banner
Banner.banner = function(head, sub, ...)
	table.insert(news, tostring(head) .. " / " .. tostring(sub))
	return banner0(head, sub, ...)
end
local function said(text: string): boolean
	for _, t in news do
		if string.find(t, text, 1, true) then
			return true
		end
	end
	return false
end
local function openBox(pct: number?)
	local h = session().hero
	World.openBoxFor({ session() }, "firstdragon", "hard", { [h.id] = true }, 1, pct)
	rig.run(2)
	local room = World.room(session().field)
	local c = room.scene.chest
	h.x, h.y = c.x, c.y
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, c.x, c.y)
	rig.run(0.5)
	rig.from(ME, "Week", "open")
	rig.run(3)
	return room
end
-- ② 나온다 → 줍는다
do
	session().acct.bm.mounts[ID] = nil -- (시험의 계정은 꾸밈 물건을 무작위로 가지고 시작한다)
	session().acct.bm.mount = false
	expect(session().acct.bm.mounts[ID] == nil, "처음에는 없다")
	openBox(nil)
	expect(dropOf() == nil, "보통 때(0.0001)는 나오지 않는다")
	World.jump(ME, "town")
	rig.run(3)
	openBox(100) -- (관리자의 시험 확률 100%)
	local id, d = dropOf()
	expect(id ~= nil and d.rare == true and d.name == "되살아난 잔재", "상자에서 탈것이 나와 땅에 떨어진다")
	if id then
		expect(state.fx.drops[id] ~= nil, "화면에도 놓인다")
		session().hero.x, session().hero.y = d.x, d.y
		g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, d.x, d.y)
		rig.run(0.3)
		local saves = session().dirty
		rig.from(ME, "Pickup", id)
		rig.run(1.5)
		expect(session().acct.bm.mounts[ID] == true and saves ~= nil, "주우면 계정에 들어간다")
		expect(session().acct.bm.mount ~= false, "고른 탈것이 없었으면 그것을 고른다")
		expect(dropOf() == nil and state.fx.drops[id] == nil, "땅에서 사라진다")
		expect(said("되살아난 잔재") and said("탈것이 나타났다"), "모두에게 알린다 — " .. table.concat(news, " | "))
	end
	-- 이미 가졌으면 줍지 못한다
	World.jump(ME, "town")
	rig.run(3)
	local room = openBox(100)
	local id2, d2 = dropOf()
	expect(id2 ~= nil, "또 나왔다(시험)")
	if id2 then
		session().hero.x, session().hero.y = d2.x, d2.y
		rig.run(0.2)
		rig.from(ME, "Pickup", id2)
		rig.run(0.5)
		expect(dropOf() ~= nil, "이미 가진 사람은 줍지 못한다(땅에 남는다)")
	end
	-- 줍지 않고 방이 닫힌다: 없는 사람에게
	session().acct.bm.mounts[ID], session().acct.bm.mount = nil, false
	World.boxSettle(room)
	rig.run(1)
	expect(session().acct.bm.mounts[ID] == true, "줍지 않아도 방이 닫힐 때 받는다")
	expect(World.ridePay(session(), ID, "firstdragon", "hard") == false, "가진 사람에게 두 번 주지 않는다")
end

-- ④ 보스 창
do
	World.jump(ME, "town")
	rig.run(3)
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	local WeeklyWindow = g.creq("Client/lune/ui/weeklyWindow")
	local hard, normal = Weekly.payLines(boss, "hard"), Weekly.payLines(boss, "normal")
	local function has(list): boolean
		for _, t in list do
			if string.find(t, "되살아난 잔재", 1, true) then
				return true
			end
		end
		return false
	end
	expect(has(hard) and not has(normal), "하드의 보상에만 적힌다")
	local _, h1 = WeeklyWindow.size("firstdragon")
	local _, h0 = WeeklyWindow.size("lava")
	expect(#hard == 5 and h1 > h0 and h1 + 60 <= 432, "한 줄만큼 큰 창 · 폰의 화면 틀에도 든다 " .. h1)
end

-- ③ 탄다 · 난다
do
	session().acct.bm.mount = ID
	rig.from(ME, "Cash", "ridePick", ID)
	rig.run(0.5)
	rig.key("N", true)
	rig.run(0.2)
	rig.key("N", false)
	rig.run(1.2)
	expect(session().riding == true or session().riding == ID or state.riding ~= nil, "타진다")
end
g.close()
