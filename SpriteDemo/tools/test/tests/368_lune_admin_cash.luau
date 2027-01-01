-- 관리 창 「캐시」 탭 — 탈것 · 펫 · 의자 · 무기 스킨 · 염색 · 데미지 스킨 · 말풍선 · 이름표 · 상자를 눌러서 바로 받아 쓴다(2027-01-01 S934)
--  사용자: "이런거 내가 어드민기능으로 바로 획득할수있는기능 붙여 그래야 탈것이랑 이것저것 다 테스트하지"
local TOWN = "town"
local function game_(admin: boolean, mode: string)
	local g = SCREEN_GAME({ seed = 368, who = "riven", admin = admin, levels = { riven = 120 } })
	if mode == "ph" then
		g.rig.touchMode(true)
		g.rig.resize(832, 419)
	end
	g.World.jump(g.rig.player, TOWN)
	g.rig.run(3)
	return g
end

-- ---- 1) 서버: 모든 물건을 하나씩 받아 쓴다 → 그만 쓴다 → 뺀다. 산 것은 빠지지 않는다 ----
do
	local g = game_(true, "pc")
	local rig, World, ME = g.rig, g.World, g.rig.player
	local All = g.sreq("ReplicatedStorage/shared/lune/sim/cosAll")
	local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
	local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
	local s = World.session(ME)
	local c = s.acct.bm
	s.hero.god = true
	local function ask(kind, id, how)
		local r = rig.from(ME, "Admin", "cos", kind, id, how)
		rig.run(0.25)
		return r
	end
	local function using(kind, id): boolean
		if kind == "mount" then
			return s.riding == true and c.mount == id
		elseif kind == "pet" then
			return table.find(Cash.petsOut(c), id) ~= nil
		elseif kind == "chair" then
			return g.state.myChair() == id
		elseif kind == "wskin" then
			return s.hero.wskin == id
		elseif kind == "horn" then
			return s.hero.horn == id
		end
		return c[kind] == id
	end
	-- 빠진 물건이 없다: 자료의 물건이 모두 목록에
	local want = { mount = Cash.MOUNT, pet = Cash.PET, chair = Cash.CHAIR, wskin = Cash.WSKIN, horn = Cash.HORN, dskin = Cash.DSKIN, bubble = Cash.BUBBLE, ntag = Cash.NTAG }
	for kind, map in want do
		local n = 0
		for id in map do
			n += 1
			expect(All.find(kind, id) ~= nil, ("%s %s: 목록에 있다"):format(kind, id))
		end
		eq(#All.list(kind), n, kind .. ": 목록의 수")
	end
	for _, k in { "horn", "mount", "wskin", "pet" } do -- (2027-01-01 S942: 닫아 둔 상자가 없다 — 다시 닫으면 그 안의 것이 맨 앞에 「미공개」로)
		for _, q in All.list(k) do
			expect(not q.held, k .. " " .. q.id .. ": 미공개가 아니다")
		end
	end

	-- 산 것 하나(적힌 것이 아니다)
	local bought = "mount_deer"
	c.mounts[bought] = true
	local mine = Cash.ownList(c.mounts) -- (시험 계정이 처음부터 가진 탈것까지 — 모두 이 탭에서 받은 것이 아니다)
	eq(ask("mount", bought, "take").ok, false, "산 것은 빼지 않는다")
	expect(c.mounts[bought] == true, "산 탈것은 그대로")
	local tried = 0
	for _, k in All.KINDS do
		if k.id ~= "box" then
			for i, q in All.list(k.id) do
				local had = c[k.field] and c[k.field][q.id]
				local r = ask(k.id, q.id, "use")
				expect(typeof(r) == "table" and r.ok == true, ("%s 「%s」: 받아서 쓴다 — %s"):format(k.name, q.name, tostring(r and r.msg)))
				expect(c[k.field][q.id] == true and using(k.id, q.id), ("%s 「%s」: 가졌고 쓰고 있다"):format(k.name, q.name))
				expect(typeof(r.cash) == "table" and table.find(r.cash[k.field], q.id) ~= nil, q.name .. ": 화면에 보낸 가진 목록에 있다")
				if i <= 2 then
					expect(ask(k.id, q.id, "stop").ok and not using(k.id, q.id) and c[k.field][q.id] == true, q.name .. ": 그만 써도 가지고 있다")
					ask(k.id, q.id, "use")
				end
				if not had then
					if i % 3 == 0 then
						c.extra[q.id] = 1 -- (그 뒤에 상자에서 하나 더 나왔다)
						expect(ask(k.id, q.id, "take").ok and c[k.field][q.id] == true and (c.extra[q.id] or 0) == 0, q.name .. ": 하나 더 나온 것이 있으면 하나만 준다")
						c[k.field][q.id] = nil
						Cash.petRemove(c, q.id)
					else
						expect(ask(k.id, q.id, "take").ok and not c[k.field][q.id] and not using(k.id, q.id), q.name .. ": 빼면 없고 쓰지도 않는다")
					end
				end
				tried += 1
			end
		end
	end
	expect(tried >= 190, "눌러 본 물건의 수 " .. tried)
	expect(c.mounts[bought] == true, "모두 해 본 뒤에도 산 탈것은 그대로")
	-- 모두 받기 · 받은 것 모두 빼기 · 저장
	ask("horn", "*", "give")
	eq(#Cash.hornList(c.horns), #All.list("horn"), "염색 모두 받기")
	ask("mount", "*", "give")
	local back = Cash.unpack(Cash.pack(c), 6)
	local n = 0
	for id in back.adm do
		n += 1
		expect(back.horns[id] or back.mounts[id], "저장된 것도 가진 것이다 " .. id)
	end
	eq(n, #All.list("horn") + #All.list("mount") - #mine, "받은 것의 표시가 저장된다(본디 가진 것은 빼고)")
	ask("mount", "*", "take")
	eq(table.concat(Cash.ownList(c.mounts), " "), table.concat(mine, " "), "받은 탈것 모두 빼기 — 본디 가진 것만 그대로 남는다")
	-- 상자
	for _, q in All.list("box") do
		local had = Bag.count(s.hero, q.id)
		expect(ask("box", q.id, 10).ok and Bag.count(s.hero, q.id) == had + 10, q.name .. " 10개")
		Bag.take(s.hero, q.id, 10)
	end
	for _, bad in { { "mount", "없는것", "use" }, { "없는갈래", "*", "give" }, { "mount", 12, "use" }, { "mount", bought, "모르는 일" }, { "mount", "*", "use" }, { "mount", "*", "stop" }, { "box", "potion1", 1 }, { "box", "bm_box_petbox", 0 }, { "box", "bm_box_petbox", 101 }, { "box", "bm_box_petbox", 1.5 }, { "box", "bm_box_petbox", 0 / 0 }, { "box", "*", 1 }, { nil, nil, nil } } do
		eq(ask(bad[1], bad[2], bad[3]).ok, false, "거절한다 — " .. tostring(bad[1]) .. " " .. tostring(bad[2]) .. " " .. tostring(bad[3]))
	end
	eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
end

-- ---- 2) 관리자가 아니면 아무 일도 없다 ----
do
	local g = game_(false, "pc")
	local rig, World, ME = g.rig, g.World, g.rig.player
	local c = World.session(ME).acct.bm
	local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
	local was = table.concat(Cash.ownList(c.mounts), " ")
	for _, t in { { "mount", "*", "give" }, { "mount", "mount_rb_dodo", "use" }, { "box", "bm_box_petbox", 10 } } do
		eq(rig.from(ME, "Admin", "cos", t[1], t[2], t[3]), nil, "관리자가 아니면 대답이 없다")
	end
	eq(table.concat(Cash.ownList(c.mounts), " "), was, "관리자가 아니면 받지 않는다")
end

-- ---- 3) 진짜 화면에서 누른다(PC · 폰 · 한국어 · 영어): 메뉴의 관리 창 → 「캐시」 → 물건 ----
for _, mode in { "pc", "ph" } do
	local g = game_(true, mode)
	local rig, World, ME = g.rig, g.World, g.rig.player
	local s = World.session(ME)
	local c = s.acct.bm
	local Windows = g.creq("Client/lune/ui/windows")
	local All = g.creq("ReplicatedStorage/shared/lune/sim/cosAll")
	local function press(name: string)
		local b = g.findButton(name)
		expect(b ~= nil, mode .. ": 단추 " .. name)
		if b then
			rig.press(b.x, b.y)
			rig.run(1)
		end
		return b
	end
	rig.ctask.spawn(Windows.open, "admin", nil, true)
	rig.run(1)
	press("Tab_cos")
	local dodo = "" -- 아직 없는 탈것 가운데 첫째(목록의 맨 위 — 굴리지 않고 눌린다)
	for _, q in All.list("mount") do
		if not c.mounts[q.id] then
			dodo = q.id
			break
		end
	end
	press("Do_cos_" .. dodo)
	expect(c.mounts[dodo] == true and s.riding and g.state.myRide == dodo, mode .. ": 누르면 받아서 바로 탄다")
	press("Do_cos_" .. dodo)
	expect(c.mounts[dodo] == true and not s.riding and g.state.myRide == nil, mode .. ": 다시 누르면 내린다")
	press("Do_cosTake")
	press("Do_cos_" .. dodo)
	expect(not c.mounts[dodo], mode .. ": 「빼기」를 켜고 누르면 빠진다")
	press("Do_cosTake")
	for _, k in All.KINDS do
		press("Do_cosKind_" .. k.id)
		local first = All.list(k.id)[1]
		local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
		local had = if k.id == "box" then Bag.count(s.hero, first.id) else 0
		press("Do_cos_" .. first.id)
		if k.id == "box" then
			eq(Bag.count(s.hero, first.id), had + 1, mode .. ": 상자 하나가 가방에")
		else
			expect(c[k.field][first.id] == true, mode .. ": " .. k.name .. "을 받았다")
		end
	end
	eq(#rig.order, 0, mode .. ": 오류 없음 " .. tostring(rig.order[1]))
end
