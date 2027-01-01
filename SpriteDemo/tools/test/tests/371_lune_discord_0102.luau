-- 「달의 계승자」 — 디스코드 버그 제보 셋(2027-01-02 S945 사용자 "디스코드 버그제보 최근 글 4개 찾아서 확인하고 고쳐" · 넷째 = 윷놀이 무니 말의 짝짝이 눈 — 그림)
--  ① 「가만히 있질 못하네요 — 폰만 이래요」: 버프 자리를 메뉴 줄 아래로 옮긴 폰에서 버프 셋이 3.3초마다 아랫줄로 내려갔다 올라왔다
--     (체력 줄에 막혀 두 줄 → 체력 줄이 비킨다 → 한 줄 → 3초 뒤 돌아온다 → 또 두 줄). 보는 것: 버프 자리 · 배치 · 화면 크기 · 버프 수를 바꿔 가며 15초 동안 칸의 자리와 체력 줄이 한 번 자리 잡은 뒤 움직이지 않는가 · 겹치지 않는가
--  ② 「다른 무니가 쓴 달빛낙하도 제 화면 중앙에 나타나요」: 여섯 직업의 모든 스킬을 먼 곳의 남이 썼을 때 내 화면 안에 점 하나도 찍히지 않는가
--  ③ 투호 278점에 「기록을 보내지 못했다」: 대답이 늦을 때 「한 번 더」를 두 번 누르면 기록이 버려졌다(민속놀이 셋 · 눈길 질주)

-- ① ------------------------------------------------------------------------------------------------
do
	local g = SCREEN_GAME({ seed = 371, who = "mooni", levels = { mooni = 200 }, before = function(rig)
		rig.touchMode(true)
		rig.resize(832, 384)
	end })
	local rig, Windows = g.rig, g.Windows
	local Hud, Stage, BossView = g.creq("Client/lune/hud"), g.Stage, g.creq("Client/lune/bossView")
	rig.run(3)
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.5)
	local pics = { "skill_mn_tide", "skill_mn_guard", "skill_mn_bless", "skill_mn_crystal", "skill_mn_sanct", "skill_mn_heal", "skill_mn_wall", "skill_mn_range", "skill_mn_smash", "skill_c_hero", "skill_mn_plant", "skill_mn_divide" }
	local set0 = Hud.setBuffs
	local many = 8
	Hud.setBuffs = function() -- (게임이 0.1초마다 부르는 그 자리에서 칸의 수만 정해 준다)
		local list = {}
		for i = 1, many do
			list[i] = { pic = pics[i], text = "59초" }
		end
		set0(list)
	end
	local function snap(): string
		local out = {}
		for i, item in Hud.buffs do
			out[i] = ("%d,%d"):format(item.frame.Position.X.Offset, item.frame.Position.Y.Offset)
		end
		return table.concat(out, " ") .. " | " .. tostring(BossView.top)
	end
	local worst, looked, twoRows = 0, 0, 0
	for _, size in { { 832, 384 }, { 956, 440 } } do -- (378가지를 모두 돌려 본 뒤 줄였다: 태블릿 1194 x 834 · 세로 일곱 자리 · 가로 세 자리 · 세 가지 수)
		rig.resize(size[1], size[2])
		rig.run(0.5)
		for _, bar in { true, false } do
			Hud.setBar(bar)
			for _, dy in { 0, 36, 50, 130 } do
				for _, dx in { 0, 280, -200 } do -- (280 = 제보 영상의 자리: 오른쪽 끝의 메뉴 줄 바로 아래)
					Stage.moved.Buffs = if dy == 0 and dx == 0 then nil else { x = dx, y = dy }
					Hud.setTouch(true)
					for _, n in { 8, 12 } do
						many = n
						rig.run(4) -- (앞 자리에서 줄어든 줄을 3초 붙들고 있는 것이 끝날 때까지)
						local seen, changes, last = {}, 0, snap()
						for _ = 1, 45 do
							rig.run(0.1)
							local s = snap()
							if s ~= last then
								changes += 1
								last = s
							end
						end
						worst = math.max(worst, changes)
						looked += 1
						if changes > 0 then
							expect(false, ("%dx%d %s 옮김(%d, %d) 버프 %d칸: 4.5초 동안 %d번 움직였다"):format(size[1], size[2], if bar then "바로가기" else "메뉴", dx, dy, n, changes))
						end
						if Stage.buffDrop > 0 then
							twoRows += 1
						end
						-- 체력 줄과 겹치지 않는다
						local b = rig.layout(BossView.box)
						for i, item in Hud.buffs do
							local l = rig.layout(item.frame)
							if l.ax < b.ax + b.aw - 1 and l.ax + l.aw > b.ax + 1 and l.ay < b.ay + b.ah - 1 and l.ay + l.ah > b.ay + 1 then
								expect(false, ("%dx%d %s 옮김(%d, %d) 버프 %d칸: %d째 칸이 보스 체력 줄과 겹친다"):format(size[1], size[2], if bar then "바로가기" else "메뉴", dx, dy, n, i))
								break
							end
						end
					end
				end
			end
		end
	end
	eq(worst, 0, "버프 칸과 체력 줄이 가만히 있다(" .. looked .. "가지)")
	expect(twoRows > 5, "두 줄이 되는 모습도 보았다 " .. twoRows)
	eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
end

-- ② ------------------------------------------------------------------------------------------------
do
	local g = SCREEN_GAME({ seed = 372, who = "mooni", levels = { mooni = 200 } })
	local rig = g.rig
	rig.run(3)
	local Cast = g.creq("Client/lune/cast")
	local Kitset = g.creq("ReplicatedStorage/shared/lune/kitset")
	local G = g.creq("ReplicatedStorage/shared/lune/config/game")
	local FAR, CAM = 1000, 5000 -- 쓴 사람의 자리 · 내 카메라
	local scene = g.state.cast.scene
	expect(scene ~= nil and scene.w ~= nil, "장면의 자료가 있다")
	local function pen(log) -- 찍은 자리를 적는 그림판
		local p = {}
		local function at(x0, x1, y0, y1)
			if x1 > log.cam and x0 < log.cam + G.VIEW_W and y1 > 0 and y0 < G.VIEW_H and log.a > 0.02 then
				log.n += 1
			end
			log.all += 1
		end
		p.alpha = function(_, a) log.a = a end
		p.rect = function(_, x, y, w, h) at(x, x + w, y, y + h) end
		p.blit = function(_, _, _, _, w, h, x, y) at(x - w, x + w, y - h, y + h) end
		p.blitMap = function(_, _, _, _, w, h, x, y) at(x - w, x + w, y - h, y + h) end
		p.blitRot = p.blitMap
		return setmetatable(p, { __index = function() return function() end end })
	end
	local now = nil -- 지금 적는 것
	local fx = setmetatable({ play = function(_, _, _, x) -- (큰 그림 — 세계의 자리 x)
		if now and x > now.cam - 20 and x < now.cam + G.VIEW_W + 20 then
			now.n += 1
		end
	end }, { __index = function() return function() end end })
	local bad, skills, drew = {}, 0, 0
	for _, who in { "axion", "riven", "reaper", "salamander", "mooni", "bow" } do
		local kit = Kitset.of(who)
		for _, sk in kit.skills do
			for seg, _ in sk.segs or {} do
				for _, own in { false, true } do
					local log = { n = 0, all = 0, a = 1, cam = if own then FAR - 192 else CAM }
					now = log
					local view = { fxBack = pen(log), fxFront = pen(log), camX = log.cam, camY = 0, width = 9000, root = g.Stage.ui }
					local mobs = { mobs = {} }
					for i = 1, 3 do
						mobs.mobs[i] = { x = FAR + 60 * i, dir = 1, w = 20, vx = 0, state = "idle", def = { id = "slime", body = { 20, 20 }, w = 20, h = 20 }, info = { id = i, y = 176, maxHp = 100, hp = 100 }, hp = 100 }
					end
					local c = Cast.new(view, scene, fx, mobs)
					local a = c:actor(77, who, own)
					a.x, a.y, a.dir, a.scale = FAR, 176, 1, 1
					c:syncMobs(0)
					local ok, err = pcall(function()
						c:start(a, sk.id, seg, 10)
						a.clip = nil
						for _, sg in sk.segs do
							for frame, fn in sg.ev or {} do
								if typeof(fn) == "function" then
									fn(a.g)
								end
							end
							if typeof(sg.start) == "function" then
								sg.start(a.g)
							end
						end
						for _ = 1, 150 do
							c:update(1 / 30)
							c:draw()
						end
					end)
					if not ok and not own then
						log.err = tostring(err)
					end
					if own then
						drew += (if log.n > 0 then 1 else 0)
					else
						skills += 1
						if log.n > 0 then
							table.insert(bad, who .. " " .. sk.id .. "(" .. log.n .. ")")
						end
						expect(ok, who .. " " .. sk.id .. ": 남이 쓴 것을 그리다 오류 " .. tostring(log.err))
					end
				end
			end
		end
	end
	eq(table.concat(bad, " · "), "", "먼 곳의 남이 쓴 스킬은 내 화면에 그려지지 않는다(" .. skills .. "가지)")
	expect(drew > 60, "내가 쓴 것은 내 화면에 그려진다 " .. drew .. "/" .. skills)
end

-- ③ ------------------------------------------------------------------------------------------------
do
	local g = SCREEN_GAME({ seed = 373, who = "riven", admin = true, levels = { riven = 60 } })
	local rig, World, Windows = g.rig, g.World, g.Windows
	local ME = rig.player
	local FV, RV = g.creq("Client/lune/folkView"), g.creq("Client/lune/raceView")
	local FT, WW = g.creq("Client/lune/ui/folkTab"), g.creq("Client/lune/ui/winterWindow")
	local Folk = g.sreq("ReplicatedStorage/shared/lune/sim/folk")
	local FG = g.sreq("ServerScriptService/server/lune/modules/folkGame")
	local RG = g.sreq("ServerScriptService/server/lune/modules/raceGame")
	rig.run(3)
	World.jump(ME, "town")
	rig.run(4)
	rig.from(ME, "Admin", "evdate", "2027-01-10")
	rig.run(1.5)
	-- 순위 저장소가 느린 때: 판을 여는 대답이 0.7초 늦는다
	for _, M in { FG, RG } do
		local view0 = M.view
		M.view = function(...)
			rig.stask.wait(0.7)
			return view0(...)
		end
	end
	local function find(name: string)
		local b = g.findButton(name)
		expect(b ~= nil, name .. " 단추가 있다")
		return b
	end
	local function finish(V, tag: string)
		local t = 0
		while V.state() and V.state().phase ~= "result" and t < 420 do
			rig.run(1)
			t += 1
		end
		rig.run(2)
		local R = V.state()
		expect(R and R.phase == "result" and R.res ~= nil and R.err == nil, tag .. ": 기록이 들어간다 " .. tostring(R and R.err))
		return R and R.res
	end
	for _, id in { "tuho", "jegi", "kite" } do
		WW.tab, FT.sel = nil, id
		rig.ctask.spawn(Windows.open, "winter", nil, true)
		rig.run(2)
		FV.pilot = function(st, mem)
			return Folk.pilot(st, mem)
		end
		local b = find("FolkStart")
		rig.press(b.x, b.y)
		rig.run(1.5)
		expect(FV.active(), id .. ": 판이 뜬다")
		finish(FV, id .. " 첫 판")
		-- 「한 번 더」를 빠르게 세 번
		b = find("FolkAgain")
		local id1 = FV.state().id
		for _ = 1, 3 do
			rig.press(b.x, b.y)
			rig.run(0.15)
		end
		rig.run(1.5)
		expect(FV.active() and FV.state().id ~= id1 and FV.state().phase ~= "result", id .. ": 새 판이 떴다")
		eq(FG.runs[ME.UserId] and FG.runs[ME.UserId].id, FV.state() and FV.state().id, id .. ": 화면의 판 = 서버가 기억하는 판")
		local res = finish(FV, id .. " 「한 번 더」를 세 번 누른 판")
		expect(res and res.score > 0, id .. ": 점수 " .. tostring(res and res.score))
		-- 「한 번 더」를 누르고 대답이 오기 전에 나갔다가 곧바로 「시작」(S946): 누름이 사라지지 않고 판이 열린다
		b = find("FolkAgain")
		rig.press(b.x, b.y)
		rig.run(0.1)
		FV.close()
		WW.tab, FT.sel = nil, id
		rig.ctask.spawn(Windows.open, "winter", nil, true)
		rig.run(0.15)
		b = find("FolkStart")
		rig.press(b.x, b.y)
		rig.run(2.5)
		expect(FV.active() and FV.state().id == (FG.runs[ME.UserId] and FG.runs[ME.UserId].id), id .. ": 나갔다가 바로 누른 「시작」도 판을 연다")
		-- 단추를 거치지 않고 두 번 물어도(대답이 아주 늦어 다시 누를 수 있게 된 때) 서버는 같은 판을 준다
		FV.close()
		if Windows.isOpen("winter") then
			Windows.close("winter")
		end
		rig.run(0.5)
		local s = g.session()
		local r1, r2
		rig.stask.spawn(function()
			r1 = FG.on(s, "start", id, World.folkDeps())
			r2 = FG.on(s, "start", id, World.folkDeps())
		end)
		rig.run(2)
		expect(r1.ok and r2.ok and r1.id == r2.id and r1.seed == r2.seed, id .. ": 곧바로 또 연 판은 같은 판")
		FG.runs[ME.UserId] = nil
		FV.pilot = nil
	end
	do -- 눈길 질주: 서버가 같은 판을 준다 · 화면은 여는 중에 또 묻지 않는다
		local s = g.session()
		rig.from(ME, "Admin", "evdate", "2026-12-20")
		rig.run(1.5)
		local r1, r2
		rig.stask.spawn(function()
			r1 = RG.on(s, "start", nil, World.raceDeps())
			r2 = RG.on(s, "start", nil, World.raceDeps())
		end)
		rig.run(2)
		expect(r1.ok and r2.ok and r1.id == r2.id and r1.seed == r2.seed, "눈길 질주: 곧바로 또 연 판은 같은 판 " .. tostring(r1.msg))
		RG.runs[ME.UserId] = nil
		local asked = 0
		local start0 = RG.on
		RG.on = function(who, action, ...)
			if action == "start" then
				asked += 1
			end
			return start0(who, action, ...)
		end
		rig.ctask.spawn(RV.begin)
		rig.run(0.1)
		rig.ctask.spawn(RV.begin)
		rig.run(2)
		eq(asked, 1, "눈길 질주: 여는 중에 또 누른 것은 보내지 않는다")
		expect(RV.active() and RG.runs[ME.UserId] and RV.state().id == RG.runs[ME.UserId].id, "눈길 질주: 화면의 판 = 서버가 기억하는 판")
		RV.close()
	end
	eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
end
