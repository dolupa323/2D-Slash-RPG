-- 총점검에서 찾은 것(2026-12-30 S921 — 사용자 「다 버그없는지 총점검」)
--  ① 윷놀이의 서버: 두다가 한 사람이 캐릭터 고르기로 나가도 남은 사람은 엽전 · 이긴 판 · 「끝」을 받는다 · 잊은 판은 5분 뒤 닫힌다
--  ② 윷놀이의 창(진짜 화면): 구르는 동안 나가면 윷가락이 남지 않는다 · 다시 열면 바로 목록 · 구르는 동안 말을 눌러도 옮겨지지 않는다 · 누른 말이 움직인다 · 캐릭터 고르기로 나가면 자리에서 일어난다
--  ③ 여러 개 뽑기의 결과가 폰 화면에 든다(1 ~ 27가지)
--  ④ 저장: 모르는 이름표 · 모르는 언어를 버리지 않는다
local Yut = req("ReplicatedStorage/shared/lune/sim/yut")
local YG = req("ServerScriptService/server/lune/modules/yutGame")
local D = Yut.D

runTest("윷놀이: 한 사람이 캐릭터 고르기로 나가도 남은 사람은 다 받는다", function()
	for mode = 1, 2 do -- 1 = 자리에서 일어난다(left) · 2 = 일어나는 것을 놓쳤어도(캐릭터만 없다)
		table.clear(YG.tables)
		table.clear(YG.at)
		local now, seed, sess, fired, paid = 0, 11 + mode, {}, {}, {}
		local deps = {
			session = function(uid) return sess[uid] end,
			fire = function(name, player, v) table.insert(fired, { name = name, uid = player.UserId, v = v }) end,
			saveSoon = function() end, title = function() end, clock = function() return now end,
			rng = function() seed = (seed * 48271) % 2147483647; return seed / 2147483647 end,
			done = function(s) paid[s.player.UserId] = (paid[s.player.UserId] or 0) + #s.hero.class end, -- (캐릭터가 없으면 진짜처럼 오류)
		}
		for uid = 1, 3 do
			sess[uid] = { player = { UserId = uid, Name = "u" .. uid }, name = "사람" .. uid, hero = { class = "riven" }, acct = { yut = { w = 0, p = 0 } } }
		end
		YG.on(sess[1], "make", nil, nil, deps)
		local t = YG.tables[YG.at[1]]
		YG.on(sess[2], "join", t.id, nil, deps)
		YG.on(sess[3], "join", t.id, nil, deps)
		YG.on(sess[1], "start", nil, nil, deps)
		expect(t.phase == "play", "셋이 시작")
		if mode == 1 then
			YG.left(sess[1], deps)
			expect(fired[#fired].uid == 1 and fired[#fired].v.phase == "closed", "나간 사람의 화면도 그 판을 잊는다")
			expect(YG.at[1] == nil, "자리에서 일어났다")
		end
		sess[1].hero = nil
		for _ = 1, 40000 do
			if t.phase ~= "play" then
				break
			end
			now += 0.5
			YG.step(deps)
		end
		eq(t.phase, "end", "끝까지 갔다")
		expect(paid[2] ~= nil and paid[3] ~= nil and paid[1] == nil, "남은 두 사람만 받았다")
		eq(sess[2].acct.yut.p + sess[3].acct.yut.p, 2, "둔 판을 센다")
		local seen = {}
		for _, f in fired do
			if f.v.phase == "end" then
				seen[f.uid] = true
			end
		end
		expect(seen[2] and seen[3], "남은 사람에게 「끝」이 간다")
	end
end)

runTest("윷놀이: 만들어 두고 잊은 판은 닫힌다", function()
	table.clear(YG.tables)
	table.clear(YG.at)
	local now, fired = 0, {}
	local s = { player = { UserId = 9, Name = "u9" }, name = "사람", hero = { class = "riven" }, acct = {} }
	local deps = { session = function() return s end, fire = function(_, _, v) table.insert(fired, v) end, clock = function() return now end, rng = function() return 0.5 end }
	YG.on(s, "make", nil, nil, deps)
	now = D.waitStay - 1
	YG.step(deps)
	expect(YG.at[9] ~= nil, "그 전에는 그대로")
	YG.on(s, "bot", nil, nil, deps)
	now += D.waitStay - 1
	YG.step(deps)
	expect(YG.at[9] ~= nil, "무엇이든 하면 다시 센다")
	now += 2
	YG.step(deps)
	expect(YG.at[9] == nil and next(YG.tables) == nil and fired[#fired].phase == "closed", "닫히고 알린다")
end)

runTest("저장: 이 서버가 모르는 것을 버리지 않는다", function()
	local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
	local Account = req("ReplicatedStorage/shared/lune/sim/account")
	local c = Cash.new()
	c.luna = 7
	local d = Cash.pack(c)
	table.insert(d.box, { id = "bm_from_future", n = 3 })
	table.insert(d.wskins, "ws_future")
	table.insert(d.mounts, "mt_future")
	d.extra.ws_future = 2
	table.insert(d.box, { id = "bm_bad", n = -1 })
	local c2 = Cash.unpack(d)
	expect(c2.wskins.ws_future == nil and #c2.box == 0, "쓰는 데에는 나오지 않는다")
	local e = Cash.pack(Cash.unpack(Cash.pack(c2)))
	expect(table.find(e.wskins, "ws_future") and table.find(e.mounts, "mt_future") and e.extra.ws_future == 2, "두 번 저장해도 그대로 있다")
	expect(#e.box == 1 and e.box[1].id == "bm_from_future" and e.box[1].n == 3, "안 연 상자도(꼴이 이상한 것은 버린다)")
	eq(e.luna, 7, "나머지는 그대로")
	local snd = Account.soundDefault()
	snd.lang, snd.music = "xx", 0
	local raw = Account.pack(Account.new())
	raw.sound = snd
	local acct = Account.unpack(raw)
	expect(acct.sound.lang == "auto" and acct.sound.music == 0, "모르는 언어 = 「자동」으로 · 음량은 그대로")
end)

-- ② ③ 진짜 화면
local function press(g, name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	g.rig.press(b.x, b.y)
	g.rig.run(0.05)
	return true
end
do
	local g = SCREEN_GAME({ seed = 361, who = "mooni", admin = true, levels = { mooni = 60 }, locale = "ko-kr" })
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
	local YS = g.sreq("ServerScriptService/server/lune/modules/yutGame")
	local YW = g.creq("Client/lune/ui/yutWindow")
	local function sit()
		expect(press(g, "Do_yutMake"), "「판 만들기」")
		rig.run(0.3)
		press(g, "Do_yutBot")
		rig.run(0.3)
		press(g, "Do_yutThrow")
		rig.run(0.3)
		local t = YS.tables[YS.at[ME.UserId]]
		expect(t and t.phase == "play", "시작했다")
		return t
	end
	local function mine(t): number
		for i, s in t.seats do
			if s.uid == ME.UserId then
				return i
			end
		end
		return 0
	end
	local function sticks(): number -- 화면에 그려진 윷가락의 수
		local n = 0
		for _, e in rig.painted() do
			if string.find(rig.fullName(e.t), "Window_yut", 1, true) and string.sub(e.t.Name, 1, 3) == "st_" then
				n += 1
			end
		end
		return n
	end
	rig.ctask.spawn(Windows.open, "yut", nil, true)
	rig.run(1)
	local t = sit()
	rig.run(1)
	-- 구르는 동안 나간다
	local seat = mine(t)
	for _ = 1, 600 do
		if Yut.current(t.st) == seat and g.findButton("Do_yutThrow") then
			break
		end
		rig.run(0.2)
	end
	rig.run(2)
	press(g, "Do_yutThrow")
	rig.run(0.2)
	for _ = 1, 8 do
		if sticks() > 0 then
			break
		end
		rig.run(0.05)
	end
	expect(t.ev and t.ev.kind == "throw", "던졌다")
	expect(sticks() > 0, "윷가락이 구른다")
	press(g, "Do_yutLeave")
	rig.run(0.2)
	expect(YS.at[ME.UserId] ~= nil and g.findButton("Do_yutQuitYes") ~= nil, "두는 중에는 나갈지 묻는다(2026-12-31 S927)")
	press(g, "Do_yutQuitNo")
	rig.run(0.2)
	expect(YS.at[ME.UserId] ~= nil and g.findButton("Do_yutQuitYes") == nil, "「계속 두기」 = 그대로")
	press(g, "Do_yutLeave")
	rig.run(0.1)
	press(g, "Do_yutQuitYes")
	rig.run(0.5)
	expect(YS.at[ME.UserId] == nil, "판에서 나갔다")
	expect(g.findButton("Do_yutMake") ~= nil, "목록이 보인다")
	eq(sticks(), 0, "목록 위에 윷가락이 남지 않는다")
	eq(YW.last, nil, "나온 판을 잊었다")
	Windows.close("yut")
	rig.run(0.3)
	rig.ctask.spawn(Windows.open, "yut", nil, true)
	rig.run(0.05)
	expect(g.findButton("Do_yutMake") ~= nil, "다시 열면 바로 목록")
	-- 뒤의 말이 갈 곳이 앞의 내 말을 덮어도, 누른 말이 움직인다
	rig.run(1)
	t = sit()
	seat = mine(t)
	for _ = 1, 600 do
		if Yut.current(t.st) == seat and t.st.phase == "throw" then
			break
		end
		rig.run(0.2)
	end
	local st = t.st
	for k, spot in { 3, 4 } do
		local p = st.pieces[seat][k]
		p.at, p.route, p.idx, p.goal = "board", 1, spot, false
	end
	st.phase, st.results = "move", { 1 }
	t.due = 1e9
	t.ev = { kind = "start", n = (t.ev and t.ev.n or 0) + 1 }
	YS.push(t, World.yutDeps())
	rig.run(0.5)
	expect(press(g, "Piece" .. seat .. "_2"), "앞의 말(4번 밭)을 누른다")
	rig.run(0.5)
	eq(st.pieces[seat][2].idx, 4, "말만 눌러서는 가지 않는다(2026-12-31 S927 — 쓸 윷을 골라야 간다)")
	expect(press(g, "Do_yutPick1"), "쓸 윷(도)을 누른다")
	rig.run(0.5)
	eq(st.pieces[seat][1].idx, 3, "뒤의 말은 그대로")
	eq(st.pieces[seat][2].idx, 5, "누른 말이 5번 밭으로 갔다")
	-- 구르는 동안에는 말이 눌리지 않는다
	for _ = 1, 600 do
		if Yut.current(t.st) == seat and t.st.phase == "throw" then
			break
		end
		if t.phase ~= "play" then
			break
		end
		rig.run(0.2)
	end
	rig.run(2.5)
	if t.phase == "play" and Yut.current(st) == seat and st.phase == "throw" then
		local before = {}
		for k, p in st.pieces[seat] do
			before[k] = p.at .. p.route .. "/" .. p.idx
		end
		press(g, "Do_yutThrow")
		rig.run(0.3)
		press(g, "Piece" .. seat .. "_1")
		press(g, "Piece" .. seat .. "_2")
		local same = true
		for k, p in st.pieces[seat] do
			same = same and before[k] == p.at .. p.route .. "/" .. p.idx
		end
		expect(same, "윷이 구르는 동안 말을 눌러도 옮겨지지 않는다")
	end
	-- 캐릭터 고르기로
	rig.run(1)
	expect(YS.at[ME.UserId] ~= nil, "앉아 있다")
	rig.from(ME, "Chars", "leave")
	rig.run(1)
	eq(YS.at[ME.UserId], nil, "캐릭터 고르기로 나가면 자리에서 일어난다")
	eq(YW.last == nil or YW.last.phase == "closed", true, "화면도 그 판을 잊었다")
	eq(#rig.errors, 0, "화면 오류 " .. tostring(rig.errors[1]))
end

-- ③ 폰: 염색 상자를 많이 열었을 때
do
	local g = SCREEN_GAME({ seed = 362, who = "mooni", admin = true, levels = { mooni = 60 }, locale = "ko-kr", before = function(rig)
		rig.touchMode(true)
		rig.resize(832, 419)
	end })
	local rig = g.rig
	rig.run(2)
	local GV = g.creq("Client/lune/ui/gachaView")
	local Stage = g.creq("Client/lune/stage")
	local box = g.sreq("ReplicatedStorage/shared/lune/sim/gacha")
	local key, b = nil, nil
	for _, id in { "dyebox", "hornbox", "bm_dyebox" } do
		if box.box(id) then
			key, b = id, box.box(id)
		end
	end
	if not key then
		for _, p in g.sreq("ReplicatedStorage/shared/lune/data/bm.generated").products do
			local q = box.box(p.id)
			if q and q.kind == "horn" then
				key, b = p.id, q
			end
		end
	end
	expect(key ~= nil, "염색 상자를 찾았다")
	local pool = {}
	for _, q in g.sreq("ReplicatedStorage/shared/lune/data/dye.generated").horns.list do
		if q.grade then
			table.insert(pool, q.id)
		end
	end
	local _ = b
	for _, n in { 1, 6, 12, 19, 25, #pool } do
		local list = {}
		for i = 1, math.min(n, #pool) do
			table.insert(list, { got = pool[i], n = 2 })
		end
		local spec = GV.specMany(key, list)
		if spec then
			local c = GV.open(spec)
			rig.run(4)
			local half = c.gridH / 2
			expect(c.cy - half >= 0 and c.cy + half <= Stage.uiH, n .. "가지: 칸들이 화면에 든다 " .. (c.cy - half) .. " ~ " .. (c.cy + half) .. " / " .. Stage.uiH)
			local okY = c.ok.frame.Position.Y.Offset
			expect(okY + 20 <= Stage.uiH, n .. "가지: 「확인」이 화면에 든다 " .. okY .. " / " .. Stage.uiH)
			expect(c.nameY0 >= 16, n .. "가지: 제목이 화면에 든다 " .. c.nameY0)
			GV.close()
		else
			expect(false, n .. "가지: 결과를 못 만들었다")
		end
	end
end
