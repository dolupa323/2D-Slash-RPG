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
