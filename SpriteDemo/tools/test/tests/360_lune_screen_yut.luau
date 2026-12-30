-- 윷놀이 창을 진짜 게임 전체에서(2026-12-30 S920 — 「달의 힘」 · 본인 캐릭터의 귀여운 말 · 새 놀이판)
--  ① 한국어 · 컴퓨터 하나: 목록 → 「힘 보기」 → 판 만들기 → 시작 → 화면의 단추로만 끝까지(던지기 · 갈 곳 · 새 말 · 나온 윷 고르기 · 힘 쓰기) → 등수 → 닫힘 → 목록. 오류 0 · 잘린 글 0
--  ② 여섯 언어 · 스마트폰(832x419) · 네 사람: 목록 · 힘 보기 · 기다리는 판 · 두는 판에서 잘린 글 0 · 띠에 뜨는 모든 글이 칸에 든다 · 창이 화면에 든다
local LOC = { "ko-kr", "en-us", "es-es", "th-th", "ja-jp", "zh-tw" }
local function open(seed: number, locale: string, phone: boolean, who: string)
	local g = SCREEN_GAME({ seed = seed, who = who, admin = true, levels = { [who] = 60 }, locale = locale, before = if phone then function(rig)
		rig.touchMode(true)
		rig.resize(832, 419)
	end else nil })
	local rig, World, Windows = g.rig, g.World, g.Windows
	local ME = rig.player
	rig.run(2)
	World.jump(ME, "town")
	rig.run(3)
	rig.from(ME, "Admin", "evdate", "2027-01-10")
	rig.run(1)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	local text = g.creq("Client/modules/ui/pixelText")
	local cuts = {}
	text.OnCut = function(kind, s, width)
		cuts[kind .. ": " .. s .. " (" .. tostring(width) .. ")"] = true
	end
	rig.ctask.spawn(Windows.open, "yut", nil, true)
	rig.run(1)
	return g, cuts
end
local function press(g, name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	g.rig.press(b.x, b.y)
	g.rig.run(0.05)
	return true
end
local function list(cuts): string
	local out = {}
	for k in cuts do
		table.insert(out, k)
	end
	table.sort(out)
	return table.concat(out, " | ", 1, math.min(6, #out))
end

-- ① 끝까지
do
	local g, cuts = open(360, "ko-kr", false, "mooni")
	local rig, Windows = g.rig, g.Windows
	local uid = rig.player.UserId
	local YG = g.sreq("ServerScriptService/server/lune/modules/yutGame")
	local Yut = g.sreq("ReplicatedStorage/shared/lune/sim/yut")
	expect(Windows.isOpen("yut"), "창이 열린다 " .. tostring(rig.order[1]))
	expect(press(g, "Do_yutHelpLobby") and g.findButton("Do_yutHelpClose") ~= nil, "「힘 보기」가 열린다")
	expect(press(g, "Do_yutHelpClose") and g.findButton("Do_yutHelpClose") == nil, "닫힌다")
	expect(press(g, "Do_yutMake"), "「판 만들기」")
	rig.run(0.3)
	expect(YG.at[uid] ~= nil, "판에 앉았다")
	expect(press(g, "Do_yutBot"), "「컴퓨터 넣기」")
	rig.run(0.3)
	expect(press(g, "Do_yutThrow"), "금빛 단추 = 「시작」")
	rig.run(0.3)
	local t = YG.tables[YG.at[uid]]
	expect(t and t.phase == "play", "시작했다")
	local seat = nil
	for i, s in t.seats do
		if s.uid == uid then
			seat = i
		end
	end
	local throws, moves, news, chips, powers, tried = 0, 0, 0, 0, 0, {}
	local lastN, stuck = 0, 0
	for _ = 1, 4000 do
		if t.phase ~= "play" then
			break
		end
		if t.ev.n ~= lastN then
			lastN, stuck = t.ev.n, 0
			rig.run(0.4)
		else
			stuck += 1
		end
		if stuck > 300 then
			expect(false, "30초 동안 아무 일도 없다: " .. t.st.phase)
			break
		end
		if Yut.current(t.st) == seat and t.st.seats[seat].bot == false then
			local n0 = t.ev.n
			if t.st.phase == "throw" then
				-- 힘: 쓸 수 있으면 화면에서 쓴다
				local did = false
				for _, kind in { "y", "h" } do
					local id = t.st.powers[seat][kind]
					if not did and not tried[id] and Yut.canPower(t.st, seat, id) and press(g, "Do_yutPowA1" .. kind) then
						local use = g.findButton("Do_yutUse")
						if use and press(g, "Do_yutUse") then
							for _, need in Yut.POWER[id].need do
								local tar = Yut.targets(t.st, seat, id)
								if need == "mine" then
									for _, m in tar.mine do
										if press(g, "Aim" .. (m + 1) .. ".") then break end
									end
								elseif need == "foe" then
									for _, f in tar.foe do
										if press(g, "Aim" .. (f.spot + 1) .. ".") then break end
									end
								else
									press(g, "Aim" .. (tar.spot[#tar.spot] + 1) .. ".")
								end
								rig.run(0.1)
							end
							rig.run(0.3)
							if t.ev.n > n0 and t.ev.kind == "power" and t.ev.id == id then
								powers += 1
								tried[id] = true
								did = true
							elseif g.findButton("Do_yutThrow") then
								press(g, "Do_yutThrow") -- (고르는 중이면 「그만두기」)
							end
						else
							press(g, "Do_yutCardClose")
						end
					end
				end
				if not did and t.st.phase == "throw" and Yut.current(t.st) == seat then
					if press(g, "Do_yutThrow") then
						rig.run(0.1)
						if t.ev.n > n0 and t.ev.kind == "throw" then
							throws += 1
						end
					end
				end
			else
				local done = false
				for i = 1, 6 do
					if not done and g.findButton("Ghost" .. i .. ".") then
						press(g, "Ghost" .. i .. ".")
						rig.run(0.1)
						done = t.ev.n > n0 and t.ev.kind == "move"
						if done then
							moves += 1
						end
					end
				end
				if not done and t.ev.n == n0 then
					for k = 1, 4 do
						if not done and press(g, "Do_yutNewA1_" .. k) then
							rig.run(0.1)
							done = t.ev.n > n0
							if done then
								news += 1
							end
						end
					end
				end
				if not done and #t.st.results > 1 and t.ev.n == n0 then
					chips += 1
					press(g, "Do_yutChip" .. (chips % math.min(5, #t.st.results) + 1))
				end
			end
		end
		rig.run(0.1)
	end
	eq(t.phase, "end", "화면의 단추로만 끝까지 둔다")
	expect(throws >= 5 and moves + news >= 5, ("던지기 %d · 갈 곳 %d · 새 말 %d"):format(throws, moves, news))
	expect(powers >= 1, ("화면에서 쓴 힘 %d"):format(powers))
	rig.run(2)
	expect(next(cuts) == nil, "잘린 글이 없다: " .. list(cuts))
	rig.run(Yut.D.endStay + 1)
	expect(YG.at[uid] == nil and g.findButton("Do_yutMake") ~= nil, "닫히면 다시 목록")
	eq(#rig.order, 0, "오류가 없다 " .. tostring(rig.order[1]))
	print(("[윷놀이 창] 던지기 %d · 옮기기 %d · 새 말 %d · 힘 %d"):format(throws, moves, news, powers))
	g.close()
end

-- ② 여섯 언어
for i, loc in LOC do
	local g, cuts = open(3600 + i, loc, true, ({ "axion", "riven", "reaper", "mooni", "salamander", "riven" })[i])
	local rig = g.rig
	local uid = rig.player.UserId
	local YG = g.sreq("ServerScriptService/server/lune/modules/yutGame")
	local Yut = g.sreq("ReplicatedStorage/shared/lune/sim/yut")
	local W = Yut.D.words
	press(g, "Do_yutHelpLobby")
	rig.run(0.2)
	press(g, "Do_yutHelpClose")
	press(g, "Do_yutMake")
	rig.run(0.3)
	for _ = 1, 3 do
		press(g, "Do_yutBot")
		rig.run(0.2)
	end
	press(g, "Do_yutThrow")
	rig.run(0.3)
	local t = YG.tables[YG.at[uid]]
	expect(t and t.phase == "play" and #t.seats == 4, loc .. ": 네 사람 판")
	-- 힘 열여섯의 설명 판을 모두 그려 본다(잘리지 않는다)
	local seat = 1
	for k, s in t.seats do
		if s.uid == uid then
			seat = k
		end
	end
	for k = 1, 8 do
		t.st.powers[seat].y, t.st.powers[seat].h = Yut.D.powers.y[k].id, Yut.D.powers.h[k].id
		YG.push(t, g.sreq("ServerScriptService/server/lune/modules/world").yutDeps())
		rig.run(0.1)
		for _, kind in { "y", "h" } do
			press(g, "Do_yutPowB1" .. kind)
			rig.run(0.05)
			press(g, "Do_yutCardClose")
		end
	end
	rig.run(25)
	-- 띠에 뜨는 글: 그 언어의 가장 긴 것도 칸에 든다
	local text = g.creq("Client/modules/ui/pixelText")
	local Lang = g.creq("ReplicatedStorage/shared/lune/lang")
	local Fmt = g.creq("ReplicatedStorage/shared/lune/ui/format")
	local YW = g.creq("Client/lune/ui/yutWindow")
	local w, h = YW.size()
	local Stage = g.creq("Client/lune/stage")
	expect(w + 36 <= Stage.uiW and h + 64 <= Stage.uiH, ("%s: 창이 화면에 든다(%d x %d / %d x %d)"):format(loc, w, h, Stage.uiW, Stage.uiH))
	local P = g.creq("Client/modules/ui/pixelText")
	local room = w - math.max(74, P.Measure(Lang.t(W.leave), "small") + 14) - math.max(64, P.Measure(Lang.t(W.help), "small") + 14) - 20
	local N = "Moonlight12"
	for _, s in { W.turnMe, W.pickMe, W.pickMine, W.pickFoe, W.pickSpot, W.hostWait, W.needMore, W.noCount, W.lost, W.saved, W.began, W.full, W.gone, W.tooMany, W.busy,
		Fmt.fill(W.turnOf, { name = N }), Fmt.fill(W.caught, { name = N }), Fmt.fill(W.caughtBy, { name = N }), Fmt.fill(W.caughtOther, { name = N, who = N }), Fmt.fill(W.out, { name = N }), Fmt.fill(W.gated, { name = N }), Fmt.fill(W.bombed, { name = N }), Fmt.fill(W.winner, { name = N }), Fmt.fill(W.leftGame, { name = N }), Fmt.fill(W.waiting, { n = 2, max = 4 }) } do
		local v = Lang.t(s)
		expect(P.Measure(v, "small") <= room, ("%s: 띠에 든다 「%s」 %d / %d"):format(loc, v, P.Measure(v, "small"), room))
		expect(loc == "ko-kr" or not Lang.hasHangul(v), loc .. ": 한글이 남지 않는다 " .. v)
	end
	expect(next(cuts) == nil, loc .. ": 잘린 글이 없다: " .. list(cuts))
	eq(#rig.order, 0, loc .. ": 오류가 없다 " .. tostring(rig.order[1]))
	g.close()
end
