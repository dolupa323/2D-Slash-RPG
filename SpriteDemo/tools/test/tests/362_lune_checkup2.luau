-- 둘째 점검에서 찾은 것(2026-12-31 S922 — 사용자 「버그 열심히찾아봐」)
--  ① 경매장: 막 끝낸 장신구 판매를 「사라진 판매」로 되찾지 않는다(대금 · 물건이 두 번 나왔다)
--  ② 저장: 이 서버가 모르는 장비 · 아이템 · 칭호 · 퀘스트 · 여정 · 업적 · 맡긴 것을 버리지 않는다
--  ③ 길드: 0포인트로 잘못 정해진 주를 다시 정한다 · 다음 메인: 나란한 지역의 받을 수 있는 메인을 먼저
--  ④ 이름의 대소문자만 바꿔도 이름 장부에서 내 것 · 각성기의 잠금은 나가며 풀린다
--  ⑤ 화면: 달빛 상점에 들어가면 열린 창이 모두 닫힌다 · 멈췄다 돌아오면 쿨타임도 그만큼 지나 있다 · 굴린 자리는 화면의 화소
local Market = req("ReplicatedStorage/shared/lune/sim/market")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Achieve = req("ReplicatedStorage/shared/lune/sim/achieve")
local GW = req("ReplicatedStorage/shared/lune/sim/guildWar")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")

runTest("경매장: 되찾기는 고치기 전에 올린 장신구만", function()
	local ring = Items.packRow(Items.make("ring", 60, 3))
	local function row(id, t) return { id = id, u = 5, it = ring, p = 100, t = t, e = t + 86400, l = 1, sn = "나" } end
	local cut = Market.ORPHAN_TILL
	local out = Market.orphans({ list = { row("5_old", cut - 10), row("5_new", cut + 10) } }, "a_ring", 5, Market.newBook(), cut + 100)
	expect(#out == 1 and out[1].id == "5_old", "그 뒤에 올린 것은 되찾지 않는다(" .. #out .. ")")
end)

runTest("저장: 모르는 것을 들고 있다가 그대로 다시 적는다", function()
	local h = Hero.new(1, "riven")
	local d = Hero.pack(h)
	table.insert(d.bag.gear, { "zz_newslot", 200, 3, 5, "", 0, 0, "future_ring" })
	table.insert(d.bag.etc, { "etc_from_future", 7 })
	table.insert(d.bag.store.use, { "use_from_future", 2, 1 })
	table.insert(d.titles, "title_from_future")
	d.quests = d.quests or {}
	d.quests.q_from_future = { d = 1, c = { 3 } }
	local function has(list, id)
		for _, r in list or {} do
			if r == id or (type(r) == "table" and (r[1] == id or (type(r[2]) == "table" and r[2][1] == id))) then
				return true
			end
		end
		return false
	end
	local out = d
	for round = 1, 3 do
		out = Hero.pack(Hero.unpack(1, out) or error("못 읽었다"))
		expect(has(out.bag.keep, "zz_newslot") and has(out.bag.keep, "etc_from_future"), round .. ": 가방의 새 장비 · 새 아이템")
		expect(has(out.bag.store.keep, "use_from_future"), round .. ": 창고의 새 아이템")
		expect(has(out.titles, "title_from_future"), round .. ": 새 칭호")
		expect(out.quests.q_from_future ~= nil and out.quests.q_from_future.d == 1, round .. ": 새 퀘스트")
	end
	-- 이제 아는 서버: 들고 있던 것이 빈 칸으로
	local known = Hero.pack(Hero.new(1, "riven"))
	known.bag.keep = { { "etc", { "bm_exp_nt", 3 } }, { "gear", Items.packRow(Items.make("ring", 60, 2)) } }
	local h2 = Hero.unpack(1, known)
	expect(Bag.count(h2, "bm_exp_nt") == 3 and h2.keep == nil, "아는 것이 되면 가방으로 돌아온다")
	-- 여정 · 업적 · 칭호 창고
	local w = Winter.pack(Winter.new())
	w.shop.item_from_future = { k = "x", n = 2 }
	table.insert(w.jr.got, "m_from_future")
	local w2 = Winter.pack(Winter.unpack(Winter.pack(Winter.unpack(w))))
	expect(w2.shop.item_from_future ~= nil and table.find(w2.jr.got, "m_from_future") ~= nil, "여정의 받은 표시 · 산 수")
	local a = Achieve.pack(Achieve.new())
	table.insert(a.done, "a_from_future")
	expect(table.find(Achieve.pack(Achieve.unpack(a)).done, "a_from_future") ~= nil, "업적")
	expect(table.find(Titles.packBox(Titles.unpackBox({ "title_from_future" })), "title_from_future") ~= nil, "칭호 창고")
end)

runTest("가방이 가득하면 창고에", function()
	local h = Hero.new(1, "riven")
	expect(Bag.toStore(h, Items.make("ring", 60, 2)) and h.store.gear[1] ~= false, "창고의 빈 칸에 들어간다")
	for i = 1, #h.store.gear do
		h.store.gear[i] = h.store.gear[i] or Items.make("ring", 60, 1)
	end
	expect(not Bag.toStore(h, Items.make("ring", 60, 2)), "창고도 가득하면 false")
end)

runTest("길드 스킬 포인트: 0으로 잘못 정해진 주를 다시 정한다", function()
	local x = GW.clean(nil)
	x = select(1, GW.txSettle(x, 100, 0))
	expect(x.sp.wk == 100 and x.sp.pts == 0, "순위를 못 찾아 0포인트")
	expect(GW.txSettle(x, 100, 11) == nil, "보통은 한 주에 한 번")
	local y = GW.txSettle(x, 100, 11, true)
	expect(y ~= nil and y.sp.rank == 11 and y.sp.pts == GW.points(11) and y.sp.pts > 0, "다시 정하면 11위의 포인트")
	expect(GW.txSettle(y, 100, 3, true) == nil, "제대로 정해진 것은 바꾸지 않는다")
end)

runTest("다음 메인: 지금 받을 수 있는 것을 먼저", function()
	local book = {}
	for _, def in Quests.LIST or req("ReplicatedStorage/shared/lune/data/quests.generated").list do
		if def.kind == "main" and def.lv < 160 then
			book[def.id] = { done = true, c = {} }
		end
	end
	local def, why = Quests.nextMain(book, 160)
	expect(def ~= nil and why == "open" and def.lv <= 160, "Lv.160 — 받을 수 있는 메인을 말한다: " .. tostring(def and def.name) .. " · " .. tostring(why))
	local def2, why2 = Quests.nextMain(book, 159)
	expect(def2 ~= nil and why2 == "level" and def2.lv == 160, "Lv.159 — 가장 낮은 레벨의 것(" .. tostring(def2 and def2.lv) .. ")")
end)

runTest("각성기의 잠금은 방을 떠나면 풀린다", function()
	local id = Awaken.ID.riven
	local h = { id = 1, class = "riven", cds = { [id] = 1000 + 99999 }, awakeLock = { awakeUsed = { [1] = true } } }
	expect(Awaken.release(h, nil, 1000) and h.awakeLock == nil and h.cds[id] <= 1000 + 120, "보통의 다시 쓰기로 돌아온다(" .. tostring(h.cds[id] - 1000) .. ")")
end)

do
	local g = SCREEN_GAME({ seed = 364, who = "riven", admin = true, levels = { riven = 120 }, locale = "ko-kr" })
	local rig, World, Windows, state = g.rig, g.World, g.Windows, g.state
	local ME = rig.player
	rig.run(2)
	World.jump(ME, "town")
	rig.run(4)
	for _ = 1, 12 do
		if not Windows.closeTop() then
			break
		end
	end
	-- 이름의 대소문자
	local s = World.session(ME)
	local Store = g.sreq("ServerScriptService/server/lune/modules/store")
	local Account = g.sreq("ReplicatedStorage/shared/lune/sim/account")
	local SBag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
	SBag.give(s.hero, "bm_rename", 2)
	rig.from(ME, "Cash", "rename", "moonlight")
	rig.run(3)
	eq(s.name, "moonlight", "처음 바꿨다")
	rig.from(ME, "Cash", "rename", "MoonLight")
	rig.run(3)
	eq(s.name, "MoonLight", "대소문자만 바꿨다")
	local owner = "아직"
	rig.stask.spawn(function()
		owner = Store.nameOwner(Account.nameKey("MoonLight"))
	end)
	rig.run(1)
	eq(owner, ME.UserId, "이름은 그대로 내 것")
	-- 달빛 상점: 여는 키가 없는 창도 닫힌다
	for _, id in { "attend", "notice", "sound" } do
		rig.ctask.spawn(Windows.open, id, nil, true)
		rig.run(1)
		expect(Windows.isOpen(id), "「" .. id .. "」 창을 열었다")
		local CashShop = g.creq("Client/lune/cashShop")
		rig.ctask.spawn(CashShop.enter, state.shopCtx)
		rig.run(4)
		expect(CashShop.isOpen() and not Windows.anyOpen(), "「" .. id .. "」 창이 상점 위에 남지 않는다")
		rig.ctask.spawn(CashShop.leave, state.shopCtx)
		rig.run(4)
	end
	-- 굴린 자리 = 화면의 화소
	local Ui = g.creq("Client/lune/ui/ui")
	local Stage = g.creq("Client/lune/stage")
	local sc = Ui.scroll(Stage.ui, 0, 0, 100, 100, 1000)
	local mark = Ui.group(sc, 0, 300, 10, 10, "Mark")
	rig.run(0.1)
	Ui.scrollTo(sc, 300)
	rig.run(0.1)
	expect(math.abs(rig.layout(mark).ay - rig.layout(sc).ay) < 1.5, "300점 아래의 것이 맨 위에 온다 " .. rig.layout(mark).ay .. " / " .. rig.layout(sc).ay)
	sc:Destroy()
	-- 멈췄다 돌아온다(창을 최소화했다)
	state.cds.test_skill = state.clock + 300
	local left0 = state.cds.test_skill - state.clock
	rig.sleep = rig.sleep
	if rig.freeze then
		rig.freeze(305)
	else
		clock.now += 305 -- (화면이 그리지 않은 채 시간만 흘렀다)
	end
	rig.run(0.2)
	local left1 = state.cds.test_skill - state.clock
	expect(left0 > 299 and left1 < 5, ("305초 멈췄다 돌아오면 쿨타임도 지나 있다(%.0f → %.0f)"):format(left0, left1))
	eq(#rig.errors, 0, "화면 오류 " .. tostring(rig.errors[1]))
end
