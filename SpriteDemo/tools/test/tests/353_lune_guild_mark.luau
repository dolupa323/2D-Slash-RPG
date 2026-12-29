-- 길드 마크를 진짜 게임 전체에서(2026-12-30 S908 — 사용자 "마크 크기가 너무 큰데?  달돈 받자 처음 만들때랑 바꿀때 5000만달돈" · tools/test/screen_game.luau)
--  ① 셈: 글을 거른다(없는 번호 · 이상한 글) · 칸이 그림판 안 · 바탕 없는 마크
--  ② 값: 처음 만들 때도 바꿀 때도 꼭 50,000,000 · 같은 마크 · 모자란 달돈 · 자격 없는 사람 · 장부에 못 적은 때는 한 푼도 빠지지 않는다
--  ③ 창: 고르면 미리 보기가 바뀌고 두 번 눌러야 산다 · 이름표의 마크가 길드 이름 바로 왼쪽에 글씨와 같은 높이로 · 다른 사람의 이름표에도 · 설정에서 끄면 같이 숨는다
--  ④ 나가면 지워진다 · 저장했다 읽어도 그대로
local g = SCREEN_GAME({ seed = 353, who = "riven", levels = { riven = 120 } })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local GuildMark = g.sreq("ReplicatedStorage/shared/lune/sim/guildMark")
local Sim = g.sreq("ReplicatedStorage/shared/lune/sim/guild")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local Store = g.sreq("ServerScriptService/server/lune/modules/store")
local GuildServer = g.sreq("ServerScriptService/server/lune/modules/guild")
local COST = 50000000
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.6)
	return true
end

-- ① 셈
do
	expect(GuildMark.COST == COST, "값은 달돈 5,000만")
	expect(GuildMark.clean("1,13,1,0,1,5,1") == "1,13,1,0,1,5,1", "말이 되는 마크")
	expect(GuildMark.clean("1,13,1,7,1,5,1") == "1,13,1,0,1,5,1", "한 색이면 둘째 색은 지운다")
	expect(GuildMark.clean("0,3,4,5,72,20,0") == "0,0,0,0,72,20,1", "바탕이 없으면 무늬만 · 테두리는 늘 있다")
	for _, bad in { "", "1,13,1,0,1,5", "1,13,1,0,1,5,1,1", "20,13,1,0,1,5,1", "1,21,1,0,1,5,1", "1,13,13,2,1,5,1", "1,13,2,0,1,5,1", "1,13,1,0,73,5,1", "1,13,1,0,0,5,1", "1,13,1,0,1,5,2", "1.5,13,1,0,1,5,1", "-1,13,1,0,1,5,1", "a,b,c,d,e,f,g", string.rep("1,", 40), 7, {}, false } do
		expect(GuildMark.clean(bad) == nil, "틀린 마크는 버린다 " .. tostring(bad))
	end
	expect(GuildMark.clean(nil) == nil, "없으면 없다")
	local D, n = GuildMark.DATA, 0
	for b = 0, #D.plates do
		for d = 1, D.divs do
			for _, s in { 1, 30, #D.symbols } do
				for line = 0, 1 do
					local t = GuildMark.parse(GuildMark.pack({ b = b, c1 = 2, d = d, c2 = 3, s = s, sc = 4, line = line }))
					local lay = GuildMark.layout(t)
					local ok = lay.w >= 8 and lay.w <= 28 and lay.h >= 8 and lay.h <= 28
					for _, q in lay.layers do
						local cx, cy = GuildMark.cellAt(q.cell)
						ok = ok and cx + D.cell <= 1024 and cy + D.cell <= 330 and D.colors[q.color] ~= nil
					end
					ok = ok and #lay.layers == (if b == 0 then 1 elseif d > 1 then 3 else 2)
					n += if ok then 0 else 1
				end
			end
		end
	end
	expect(n == 0, "모든 조합의 칸이 그림판 안에 있다 (틀린 것 " .. n .. ")")
end

rig.run(3)
World.jump(ME, "town")
rig.run(3)
expect(g.makeGuild("시험길드"), "길드를 만들었다")
World.jump(ME, "town")
rig.run(4)
local session = g.session
local function money(): number
	return session().hero.money
end
local function ask(code: any)
	local r = rig.from(ME, "Guild", "mark", code)
	rig.run(0.3)
	return r
end
expect(session().hero.gmark == nil and session().hero.guild ~= nil, "막 만든 길드에는 마크가 없다")

-- ② 값
local function readDoc(): any -- (장부를 읽는 동안 멈춘다 — 따로 돌린다)
	local out = nil
	rig.ctask.spawn(function()
		local ok, doc = GuildServer.raw.fetch(session().hero.guild, true)
		out = if ok then doc else nil
	end)
	rig.run(1)
	return out
end
local function docMark(): string?
	return Sim.markOf(readDoc())
end
do
	session().hero.money = COST - 1
	local before = money()
	ask("1,13,1,0,1,5,1")
	expect(money() == before and docMark() == nil, "1 모자라면 만들지 못한다")
	session().hero.money = COST * 3 + 77
	ask("99,1,1,0,1,1,1")
	expect(money() == COST * 3 + 77 and docMark() == nil, "없는 번호의 마크는 받지 않는다(돈 그대로)")
	-- 장부에 적지 못했다: 돌려준다
	local real = Store.guildUpdate
	Store.guildUpdate = function()
		return false
	end
	ask("1,13,1,0,1,5,1")
	Store.guildUpdate = real
	expect(money() == COST * 3 + 77 and docMark() == nil and session().hero.gmark == nil, "장부에 못 적으면 달돈을 그대로 돌려준다 " .. money())
	ask("1,13,1,0,1,5,1")
	expect(money() == COST * 2 + 77 and docMark() == "1,13,1,0,1,5,1", "처음 만들 때 5,000만 " .. money())
	expect(session().hero.gmark == "1,13,1,0,1,5,1", "캐릭터에도 적힌다")
	ask("1,13,1,9,1,5,1") -- (한 색이라 둘째 색은 지워진다 = 같은 마크)
	expect(money() == COST * 2 + 77, "같은 마크면 값을 받지 않는다")
	ask("3,1,5,13,6,18,1")
	expect(money() == COST + 77 and docMark() == "3,1,5,13,6,18,1", "바꿀 때도 5,000만 " .. money())
	-- 자격: 길드원은 못 바꾼다(부길드장은 된다)
	local doc = readDoc()
	expect(doc ~= nil, "문서를 읽었다")
	local key = doc.master
	local d2 = Sim.txJoin(doc, "c9_9", Sim.card("나그네", "axion", 60), key, 1)
	expect(Sim.can(d2, "c9_9", "mark") == false and select(2, Sim.txMark(d2, "c9_9", "1,1,1,0,1,1,1")) == false, "길드원은 바꾸지 못한다")
	local d3 = Sim.txRole(d2, key, "c9_9", "officer", 2)
	local d4, ok4 = Sim.txMark(d3, "c9_9", "1,1,1,0,1,1,1")
	expect(ok4 and Sim.markOf(d4) == "1,1,1,0,1,1,1" and Sim.markOf(d3) == "3,1,5,13,6,18,1", "부길드장은 바꾼다 · 받은 문서는 그대로")
	expect(Sim.view(d4, key, {}).mark == "1,1,1,0,1,1,1" and Sim.view(d2, "c9_9", {}).can.mark == false and Sim.view(d2, "c9_9", {}).mark == "3,1,5,13,6,18,1", "화면에 보내는 것")
	d4.mark = "헛것"
	expect(Sim.markOf(d4) == nil and Sim.view(d4, key, {}).mark == false, "문서가 이상하면 마크 없음")
end

-- ③ 이름표 · 창
local function tagCheck(label: any, name: string, code: string, what: string)
	local m = label.guildMark
	expect(m ~= nil and m.code == code and m.Frame.Visible, what .. ": 마크가 보인다 " .. tostring(m and m.code))
	if not m then
		return
	end
	local a, t = rig.layout(m.Frame), rig.layout(label.guild.Frame)
	local gap = t.ax - (a.ax + a.aw)
	expect(gap >= 0 and gap <= 8, what .. ": 길드 이름 바로 왼쪽 " .. gap)
	expect(math.abs((a.ay + a.ah / 2) - (t.ay + t.ah / 2)) <= 2, what .. ": 글씨와 가운데가 맞는다")
	expect(a.ah <= 26 and a.ah >= 14, what .. ": 글씨와 같은 높이(1080p에서 26픽셀 아래) " .. a.ah)
	local plate = rig.layout(label.Frame)
	expect(math.abs((a.ax + t.ax + t.aw) / 2 - (plate.ax + plate.aw / 2)) <= 3, what .. ": 마크와 이름을 한 덩어리로 가운데에")
end
do
	rig.run(1)
	tagCheck(state.tag, "시험길드", "3,1,5,13,6,18,1", "내 이름표")
	state.guildFetch()
	rig.run(1)
	Windows.open("guild", nil, true)
	rig.run(1)
	expect(press("MarkOpen") and Windows.isOpen("gmark") and Windows.isOpen("guild"), "길드 창의 「마크」 단추 → 「길드 마크」 창(길드 창은 그대로)")
	local before = money()
	expect(press("Shape13") and press("Tab_color") and press("Color_c1_16") and press("Color_sc_18") and press("Tab_sym") and press("Sym20"), "모양 · 색 · 무늬를 고른다")
	expect(money() == before and session().hero.gmark == "3,1,5,13,6,18,1", "고르기만 해서는 값도 마크도 그대로")
	press("MarkBuy")
	expect(money() == before, "한 번 누르면 묻기만 한다")
	press("MarkBuy")
	rig.run(1)
	expect(money() == before - COST and session().hero.gmark == "13,16,5,13,20,18,1", "한 번 더 누르면 5,000만에 바뀐다 " .. tostring(session().hero.gmark))
	tagCheck(state.tag, "시험길드", "13,16,5,13,20,18,1", "바꾼 뒤의 이름표")
	press("MarkBuy")
	press("MarkBuy")
	expect(money() == before - COST, "지금 마크와 같으면 눌러도 값이 나가지 않는다")
	Windows.close("gmark")
	Windows.close("guild")
end
-- 다른 사람: 같은 길드 사람은 마크가 같이 바뀌고 · 다른 길드 사람은 그 길드의 마크
do
	local other = g.addOther(900353, "mooni", "이웃")
	local s2 = World.session(other.p)
	World.jump(other.p, "town")
	rig.from(other.p, "Ready")
	s2.guildSeen = os.clock() + 1e9
	s2.hero.guild, s2.hero.gname, s2.hero.gmark = "g_x", "이웃길드", "0,0,0,0,28,5,1"
	World.jump(other.p, "town")
	rig.run(2)
	local o = state.others.list[900353]
	expect(o ~= nil and o.tag ~= nil, "이웃이 보인다")
	if o and o.tag then
		tagCheck(o.tag, "이웃길드", "0,0,0,0,28,5,1", "이웃의 이름표")
		local ViewOpts = g.creq("Client/lune/viewOpts")
		ViewOpts.tagGuild = false
		ViewOpts.onTags()
		expect(not o.tag.guildMark.Frame.Visible and not state.tag.guildMark.Frame.Visible, "설정에서 길드 이름을 끄면 마크도 숨는다")
		ViewOpts.tagGuild = true
		ViewOpts.onTags()
		expect(o.tag.guildMark.Frame.Visible and state.tag.guildMark.Frame.Visible, "다시 켜면 다시 보인다")
	end
	-- 추천 길드의 줄 · 캐릭터 정보
	local Inspect = g.sreq("ServerScriptService/server/lune/modules/inspectOps")
	local info = Inspect.view(session(), s2)
	expect(info ~= nil and info.gmark == "0,0,0,0,28,5,1", "캐릭터 정보에도 마크")
	s2.hero.guild, s2.hero.gname, s2.hero.gmark = nil, nil, nil
	s2.hero.level = 60
	GuildServer.raw.dirDrop()
	rig.run(1)
	local r = nil
	rig.ctask.spawn(function()
		r = GuildServer.onRemote(s2, "view", nil, nil)
	end)
	rig.run(2)
	local row = r and r.view and r.view.list and r.view.list.rows[1]
	expect(row ~= nil and row.name == "시험길드" and row.mark == "13,16,5,13,20,18,1", "추천 길드의 줄에 마크 " .. tostring(row and row.mark))
end

-- ④ 저장 · 나가기
do
	local packed = Hero.pack(session().hero)
	expect(packed.gmark == "13,16,5,13,20,18,1", "저장에 적힌다")
	expect(Hero.unpack(1, packed).gmark == packed.gmark, "읽으면 그대로")
	packed.gmark = "헛것"
	expect(Hero.unpack(1, packed).gmark == nil, "이상한 저장은 버린다")
	rig.from(ME, "Guild", "leave", nil)
	rig.run(1)
	expect(session().hero.guild == nil and session().hero.gmark == nil, "길드에서 나가면 지워진다")
	expect(not state.tag.guildMark.Frame.Visible, "이름표에서도 사라진다")
end
g.close()
