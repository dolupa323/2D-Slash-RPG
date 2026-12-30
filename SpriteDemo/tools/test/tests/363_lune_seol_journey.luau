-- 「설날 대축제」 창이 새 기록을 받아 온다(2026-12-31 S922 — 디스코드 제보 「대축제 여정이 안깨져요 / 윷놀이빼고 다했은데 여정이 안깨져있음」)
--  서버는 제기차기 · 연날리기 · 투호를 끝낸 것으로 적었는데, 놀이 판 뒤에 열린 채 남은 창은 열 때 받은 옛 판을 그대로 그렸다(창을 닫았다 열어야 보였다)
runTest("설날 여정: 놀이를 끝내면 열려 있던 창에서도 바로 깬 것으로 보인다", function()
	local g = SCREEN_GAME({ seed = 306, who = "riven", admin = true, levels = { riven = 60 } })
	local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
	local ME = rig.player
	local FV = g.creq("Client/lune/folkView")
	local FT = g.creq("Client/lune/ui/folkTab")
	local WW = g.creq("Client/lune/ui/winterWindow")
	local Folk = g.sreq("ReplicatedStorage/shared/lune/sim/folk")
	local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
	local PT = g.creq("Client/modules/ui/pixelText")
	-- (그려 둔 글의 목록은 약한 표라 청소되면 화면에 있어도 빠진다 — 시험 동안 붙들어 둔다: 2026-12-31 S923)
	local kept, newText = {}, PT.new
	PT.new = function(...)
		local label = newText(...)
		table.insert(kept, label)
		return label
	end
	rig.run(2)
	World.jump(ME, "town")
	rig.run(3)
	rig.from(ME, "Admin", "evdate", "2027-01-10")
	rig.run(1.5)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	WW.tab, FT.sel = nil, "jegi"
	rig.ctask.spawn(Windows.open, "winter", nil, true)
	rig.run(1)
	local s = World.session(ME)
	local function onScreen(): { [string]: boolean }
		local d = {}
		for _, id in state.wn.jr.done do
			d[id] = true
		end
		return d
	end
	for _, id in { "jegi", "kite", "tuho" } do
		expect(not onScreen()["fk_" .. id], id .. ": 하기 전에는 안 깬 것")
		FT.sel = id
		rig.ctask.spawn(FV.begin, id)
		rig.run(1)
		local mem, n = {}, 0
		while FV.state() and FV.state().phase ~= "result" and n < 9000 do
			local R = FV.state()
			if R.phase == "run" then
				for _, c in Folk.pilot(R.st, mem) do
					table.insert(R.pending, c)
				end
			end
			rig.run(1 / 30)
			n += 1
		end
		rig.run(2.5)
		expect(s.acct.wn.jr.done["fk_" .. id] == true, id .. ": 서버에 깬 것으로 적힌다")
		expect(onScreen()["fk_" .. id] == true, id .. ": 화면도 바로 안다(창을 닫았다 열지 않아도)")
		local out = g.findButton("FolkOut") -- (결과 판의 「나가기」)
		expect(out ~= nil, id .. ": 결과 판의 「나가기」")
		if out then
			rig.press(out.x, out.y)
		end
		rig.run(1.5)
	end
	expect(Windows.isOpen("winter"), "창은 놀이 판 뒤에 열린 채 남는다")
	do -- 「놀이」 탭도 새로 그렸다: 마지막에 한 투호까지 셋 모두 「오늘 1/2판」
		local n = 0
		for _, e in rig.painted() do
			local par = e.t.Parent
			if par and PT.Texts()[par] and string.find(PT.Texts()[par], "1/2판", 1, true) and not par:GetAttribute("seen363") then
				par:SetAttribute("seen363", true)
				n += 1
			end
		end
		eq(n, 3, "「놀이」 탭의 「오늘 1/2판」이 셋")
	end
	-- 「여정」 탭을 누르면: 셋이 깬 것으로 그려진다
	local tab = g.findButton("Tab_journey")
	expect(tab ~= nil, "「여정」 탭이 있다")
	if tab then
		rig.press(tab.x, tab.y)
		rig.run(1)
	end
	eq(WW.tab, "journey", "탭이 바뀐다")
	-- 창을 연 채 사냥해도 수가 따라온다(10초마다) · 바뀐 것이 없으면 판을 갈지 않는다(누르던 단추가 사라지지 않게)
	rig.run(12)
	local v0 = state.wn
	rig.run(25)
	expect(state.wn == v0, "바뀐 것이 없으면 다시 그리지 않는다")
	local at = Winter.clock() + (s.evShift or 0)
	for _ = 1, 37 do
		Winter.killed(s.acct.wn, 1, at)
	end
	local want = Winter.missionHaves(s.acct.wn, at)
	for _ = 1, 13 do
		rig.stask.spawn(World.winterJourney, s, { { id = "s3_kill", name = "시험" } }) -- (사냥하는 동안은 잡을 때마다 내 상태가 온다)
		rig.run(1)
	end
	local off = {}
	for id, n in want do
		if state.wn.jr.have[id] ~= n then
			table.insert(off, id .. " " .. tostring(state.wn.jr.have[id]) .. "/" .. n)
		end
	end
	eq(#off, 0, "연 채로 잡은 수도 따라온다 " .. table.concat(off, ", "))
	-- 받기를 누르면 받은 것으로 남는다(먼저 물어 둔 옛 판이 되돌리지 않는다)
	local got0 = #state.wn.jr.got
	rig.ctask.spawn(state.winterFetch)
	rig.from(ME, "Winter", "journey", "m:fk_jegi")
	rig.run(12)
	expect(#state.wn.jr.got > got0, "받은 것이 화면에 남는다 " .. got0 .. " → " .. #state.wn.jr.got)
	eq(#rig.errors, 0, "화면 오류 " .. tostring(rig.errors[1]))
end)
