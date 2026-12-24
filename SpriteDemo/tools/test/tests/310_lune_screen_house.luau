-- 길드 하우스의 벽지 · 놓아 둔 「모험가 전광판」 · 친구 창의 레벨을 진짜 게임 전체에서(2026-12-23 S848 — tools/test/screen_game.luau)
--  ① 길드장이 하우스에 들어가 「하우스 꾸미기」의 벽지 단추를 누르면 배경 층의 그림이 그 벽지로 바뀐다 · 나갔다 들어와도 그대로 · 「돌벽」이면 원래 그림
--  ② 전광판을 놓고 앉으면 내 레벨 · 전투력이 판에 · 일어나면 꺼진다
--  ③ 다른 서버로 간 친구(이 서버에 없다)의 레벨이 순위판의 것으로 친구 창에 뜬다
local g = SCREEN_GAME({ seed = 310, who = "riven", levels = { riven = 72 } })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local session = g.session
local ME = rig.player
local ASSETS = g.creq("ReplicatedStorage/shared/lune/data/assets.generated")
local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
local Store = g.sreq("ServerScriptService/server/lune/modules/store")
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(1)
	return true
end
local function base(k: string): string
	return string.match(k, "^(.-)#") or k
end
local function wallNow(): string
	return state.view.layers[1].labels[1].Image
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
expect(g.makeGuild("시험길드"), "길드를 만들었다")
session().hero.money = 99000000
rig.from(ME, "Guild", "house", nil)
rig.run(2)
World.jump(ME, "town")
rig.run(4)
rig.from(ME, "Guild", "enter", nil)
rig.run(5)
expect(base(state.sceneKey) == "ct_guild", "하우스에 들어왔다 " .. tostring(state.sceneKey))

-- ① 벽지
do
	local stone = wallNow()
	expect(stone == ASSETS["back_ct_guild.png"], "처음은 원래 그림(돌벽)")
	state.guildFetch()
	rig.run(1)
	Windows.open("decor", nil, true)
	rig.run(1)
	expect(g.findButton("DecorWall_night") ~= nil and g.findButton("DecorWall_rose") ~= nil, "꾸미기 창에 벽지 단추가 있다")
	expect(press("DecorWall_night") and wallNow() == ASSETS["wall_ct_night.png"], "「별밤」을 누르면 벽 그림이 바뀐다")
	press("DecorWall_forest")
	expect(wallNow() == ASSETS["wall_ct_forest.png"], "「숲속」")
	Windows.close("decor")
	World.jump(ME, "town")
	rig.run(4)
	rig.from(ME, "Guild", "enter", nil)
	rig.run(5)
	expect(base(state.sceneKey) == "ct_guild" and wallNow() == ASSETS["wall_ct_forest.png"], "나갔다 들어와도 그 벽지")
	Windows.open("decor", nil, true)
	rig.run(1)
	press("DecorWall_stone")
	expect(wallNow() == stone, "「돌벽」이면 원래 그림으로")
	press("DecorWall_rose")
end

-- ② 전광판
do
	local bm = session().acct.bm
	bm.chairs = bm.chairs or {}
	bm.chairs.chair_board = true
	if Cash.count(bm, "chair_board") <= 0 then
		table.insert(bm.chairs, "chair_board")
	end
	expect(Cash.count(bm, "chair_board") > 0, "전광판 의자를 가졌다")
	World.jump(ME, state.sceneKey)
	rig.run(1)
	local h = session().hero
	h.x, h.y = 300, 336
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, 300, 336)
	rig.run(1)
	state.decorDo("chair", { id = "chair_board" })
	rig.run(2)
	local key, rec = nil, nil
	for k, r in state.chairs.recs do
		if r.placed then
			key, rec = k, r
		end
	end
	expect(rec ~= nil and rec.id == "chair_board", "전광판을 놓았다")
	expect(rec and rec.info == nil, "아무도 앉지 않은 전광판은 꺼져 있다")
	local r = rig.from(ME, "Cash", "chair", { a = "join", owner = key, seat = 1 })
	rig.run(1.5)
	rec = state.chairs.recs[key]
	expect(rec and rec.s[1] == ME.UserId, "앉았다 " .. tostring(r and r.why))
	expect(rec and rec.info and rec.info.lv == 72 and rec.info.cp > 0, "판에 앉은 내 레벨 · 전투력이 뜬다(" .. tostring(rec and rec.info and rec.info.lv) .. ")")
	rig.from(ME, "Cash", "chair", { a = "stand" })
	rig.run(1.5)
	expect(state.chairs.recs[key] and state.chairs.recs[key].info == nil, "일어나면 꺼진다")
	Windows.close("decor")
end

-- ④ 만화 액자(2026-12-24 S855 디스코드 「만화 액자 버그」 "만화 액자를 길드 하우스에 배치하면 말풍선에 말을 쓸 수 없고 본인 화면 기준 캐릭터가 안보여요!") ·
--    전광판의 세 줄(같은 날 사용자 "전투력,이름표기 의자 길드하우스에 배치하면 앉은사람의 전투력이랑 이름이 나와야한다")
do
	local RideView = g.creq("Client/lune/rideView")
	local bm = session().acct.bm
	bm.chairs.chair_comic = true
	expect(Cash.count(bm, "chair_comic") > 0, "만화 액자를 가졌다")
	local h = session().hero
	local function placeOf(id: string)
		for k, r in state.chairs.recs do
			if r.placed and r.id == id then
				return k, r, state.chairs.views[k]
			end
		end
		return nil, nil, nil
	end
	local function walkTo(x: number)
		h.x, h.y = x, 336
		g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, x, 336)
		rig.run(1)
	end
	local function textsOf(v): string
		local out = {}
		for i, line in v and v.lines or {} do
			out[i] = line.text or ""
		end
		return table.concat(out, " / ")
	end
	-- 전광판: 이름 · 레벨 · 전투력
	local bk = placeOf("chair_board")
	expect(bk ~= nil, "전광판이 놓여 있다")
	walkTo(300)
	rig.from(ME, "Cash", "chair", { a = "join", owner = bk, seat = 1 })
	rig.run(1.5)
	local _, _, bv = placeOf("chair_board")
	local want = session().name .. " / Lv.72 / 전투력 "
	expect(string.sub(textsOf(bv), 1, #want) == want, "전광판에 앉은 사람의 이름 · 레벨 · 전투력 — " .. textsOf(bv))
	expect(bv.sprite.label.ZIndex < RideView.Z.me, "내가 앉은 의자는 내 뒤에 그려진다")
	rig.from(ME, "Cash", "chair", { a = "stand" })
	rig.run(1.5)
	_, _, bv = placeOf("chair_board")
	expect(string.gsub(textsOf(bv), "[ /]", "") == "", "일어나면 세 줄 모두 꺼진다")
	-- 만화 액자를 놓는다
	walkTo(400)
	local put, note = nil, nil
	state.decorDo("chair", { id = "chair_comic" }, function(good, text)
		put, note = good, text
	end)
	rig.run(2)
	Windows.close("decor")
	local ck, _, cv = placeOf("chair_comic")
	expect(put == true and ck ~= nil and cv ~= nil, "만화 액자를 놓았다 " .. tostring(note))
	expect(cv.sprite.label.ZIndex < RideView.Z.me, ("빈 액자 곁에 서도 내 캐릭터가 앞에 보인다(액자 %d · 나 %d)"):format(cv.sprite.label.ZIndex, RideView.Z.me))
	-- ↑로 앉으면 대사를 적는 칸이 뜬다
	Windows.close("attend") -- (저절로 뜬 출석 창 — 창이 떠 있으면 ↑가 먹지 않는다)
	rig.run(0.5)
	local owner, k = state.chairs:freeSeatNear(state.body.x, state.body.y)
	expect(owner == ck and k == 1, "액자의 빈 자리 곁이다")
	local UP = g.creq("Client/lune/input").BIND.up.Name -- (「위」 글쇠 — 방향키 타입 ↑ · WASD 타입 W)
	rig.key(UP, true)
	rig.run(0.2)
	rig.key(UP, false)
	rig.run(1)
	expect(Windows.isOpen("cash") and g.findButton("ComicGo") ~= nil, "앉으려 하면 대사를 적는 칸이 뜬다")
	expect(state.chairs.seatOf[ME.UserId] == nil, "아직 앉지 않았다")
	for _, b in rig.buttons() do
		if b.t:IsA("TextBox") and string.find(rig.fullName(b.t), "Window", 1, true) then
			rig.press(b.x, b.y)
			rig.run(0.1)
			b.t.Text = "메리 크리스마스"
			rig.run(0.1)
			b.t:ReleaseFocus(false)
			break
		end
	end
	expect(press("ComicGo"), "「의자에 앉기」")
	rig.run(1.5)
	local seat = state.chairs.seatOf[ME.UserId]
	expect(seat ~= nil and seat.owner == ck, "앉았다")
	_, _, cv = placeOf("chair_comic")
	eq(textsOf(cv), "메리 크리스마스", "적은 대사가 말풍선에 뜬다")
	expect(cv.lines[1].label.label.Frame.Visible ~= false, "글이 보인다")
	expect(not Windows.isOpen("cash"), "창은 닫힌다")
	-- 다른 길드원이 앉은 액자 곁에서도 내 캐릭터가 가려지지 않는다
	rig.from(ME, "Cash", "chair", { a = "stand" })
	rig.run(1.5)
	_, _, cv = placeOf("chair_comic")
	eq(textsOf(cv), "", "일어나면 말풍선이 빈다")
	-- 비워 두고 앉아도 된다
	state.chairJoin(ck, 1, "")
	rig.run(1.5)
	expect(state.chairs.seatOf[ME.UserId] ~= nil and textsOf((select(3, placeOf("chair_comic")))) == "", "대사 없이도 앉는다")
	rig.from(ME, "Cash", "chair", { a = "stand" })
	rig.run(1)
	-- 가방에서 펴는 내 액자는 전처럼
	Windows.open("cash", "comic:chair_comic", true)
	Windows.close("cash")
	state.comicSeat = { owner = ck, k = 1, id = "chair_comic" }
	state.toggleChair("chair_comic")
	expect(state.comicSeat == nil and Windows.isOpen("cash"), "가방에서 앉기를 누르면 놓인 액자의 자리는 잊는다")
	Windows.close("cash")
	-- 남이 앉은 의자도 내 캐릭터를 가리지 않는다
	local rec = state.chairs.recs[ck]
	rec.s[1] = 999001
	state.chairs:update(state.now, function(uid)
		return if uid == ME.UserId then RideView.Z.me else RideView.Z.other
	end, false)
	_, _, cv = placeOf("chair_comic")
	expect(cv.sprite.label.ZIndex < RideView.Z.me, "남이 앉은 액자도 내 캐릭터 뒤에")
	rec.s[1] = 0
end

-- ③ 친구의 레벨
do
	local key = "c900001_1"
	session().hero.friends = session().hero.friends or {}
	session().hero.friends[key] = { n = "먼친구", c = "axion", l = 41, at = 1 }
	rig.stask.spawn(Store.rankSet, "level", key, 57 * 1000000 + 123456)
	rig.run(1)
	state.friendFetch()
	rig.run(3)
	local row = nil
	for _, x in state.friend.rows do
		if x.key == key then
			row = x
		end
	end
	expect(row and row.level == 57 and not row.on, "접속하지 않은 친구의 레벨 41 → 57(" .. tostring(row and row.level) .. ")")
end
g.close()
