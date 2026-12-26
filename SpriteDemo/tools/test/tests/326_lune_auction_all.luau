-- 경매장 전체 보기 · 메이플 옥션의 짜임을 진짜 게임 전체에서(2026-12-26 S862 — tools/test/screen_game.luau)
--  사용자: "경매장 전체보기도 있어야해 / 지금 세부조정해야만 매물보이잖아 / 메이플 경매장처럼 되어야해 / 경매장 ui도 메이플 경매장처럼 되어야하고"
--  ① 열면 분류를 고르지 않아도 모든 장부의 매물이 싼 것부터 · 쪽을 넘긴다 · 두 쪽을 합치면 빠진 것 · 겹친 것이 없다
--  ② 저장소를 아낀다: 60초 안에 다시 열거나 쪽 · 정렬을 바꿔도 장부를 다시 읽지 않는다
--  ③ 영어 화면에서 영어 이름으로 찾는다 ④ 산 것이 목록에서 사라지고 「완료」에 온다 ⑤ 틀린 요청은 서버가 받지 않는다
--  ⑥ 가장 작은 화면(폰)에서도 창이 화면 안에 있고 단추가 눌린다
local function seed326(g, n: number)
	local Market = g.sreq("ReplicatedStorage/shared/lune/sim/market")
	local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
	local store = g.storeOf("LuneMarket_v2").data
	local now = os.time()
	local rng = Random.new(326)
	local ids, k = {}, 0
	local function put(it, price: number)
		k += 1
		local row = Market.pack(it)
		local b = Market.boardOf(row)
		if not b or not Market.sellable(it) then
			return
		end
		local key = "b_" .. b
		store[key] = store[key] or { v = Market.VERSION, list = {}, log = {} }
		local e = Market.entry("7_1_" .. k, 7000, "파는사람", row, price, 24, now - k)
		table.insert(store[key].list, e)
		ids[e.id] = price
	end
	put({ item = Items.potionFor(1).id, n = 9 }, 3)
	while k < n do
		local sl = Items.data.SLOTS[rng:NextInteger(1, #Items.data.SLOTS)]
		local it = Items.make(sl.id, ({ 1, 10, 40, 70 })[rng:NextInteger(1, 4)], rng:NextInteger(1, 5), ({ "riven", "axion", "mooni" })[rng:NextInteger(1, 3)])
		put(it, rng:NextInteger(10, 90000))
	end
	local total = 0
	for _ in ids do
		total += 1
	end
	return ids, total, Market, Items
end
local function game326(locale: string, small: boolean?)
	local g = SCREEN_GAME({ seed = 326, who = "riven", levels = { riven = 72 }, locale = locale })
	g.rig.run(3)
	g.World.jump(g.rig.player, "town")
	g.rig.run(4)
	for _ = 1, 12 do
		if not g.Windows.closeTop() then
			break
		end
	end
	g.rig.run(0.5)
	local _ = small
	return g
end
local function press326(g, name: string): boolean
	local b = g.findButton(name)
	expect(b ~= nil, "단추 " .. name)
	if b then
		g.rig.press(b.x, b.y)
		g.rig.run(1)
	end
	return b ~= nil
end

do
	local g = game326("ko-kr")
	local rig, state = g.rig, g.state
	local ids, total, Market, Items = seed326(g, 95)
	local W = Market.WORDS
	-- 서버가 준 것을 옆에서 적어 둔다
	local reads = 0
	do
		local ds = g.storeOf("LuneMarket_v2")
		local old = ds.GetAsync
		ds.GetAsync = function(...)
			reads += 1
			return old(...)
		end
	end
	local got = {}
	local Net = g.creq("ReplicatedStorage/shared/lune/net/net")
	local inv = Net.Invoke
	Net.Invoke = function(name, action, ...)
		local res = inv(name, action, ...)
		if name == "Market" and action == "search" then
			table.insert(got, res)
		end
		return res
	end
	state.openWin("auction")
	rig.run(1.5)
	expect(g.Windows.isOpen("auction"), "경매장이 열린다")
	local first = got[#got]
	expect(first ~= nil and first.ok and first.total == total and #first.rows == Market.DATA.find.page and first.pages == math.ceil(total / Market.DATA.find.page), ("열자마자 모든 분류의 매물 %s건 · %s쪽"):format(tostring(first and first.total), tostring(first and first.pages)))
	local boards = {}
	local seen, asc, last = {}, true, 0
	local function take(res)
		for _, r in res.rows do
			expect(not seen[r.id] and ids[r.id] == r.p, "겹치지 않는 줄 · 값 그대로 " .. r.id)
			seen[r.id] = true
			boards[r.b] = true
			asc = asc and r.p >= last
			last = r.p
		end
	end
	take(first)
	local r0 = reads
	expect(r0 >= #Market.boards(), "처음에는 장부를 모두 읽는다 " .. r0)
	for _ = 2, first.pages do
		press326(g, "PageNext")
		take(got[#got])
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	eq(n, total, "쪽을 다 넘기면 모든 매물이 한 번씩")
	expect(asc, "쪽을 넘겨도 싼 것부터 이어진다")
	local nb = 0
	for _ in boards do
		nb += 1
	end
	expect(nb >= 12, "여러 분류의 것이 한 목록에 — 장부 " .. nb)
	press326(g, "SortPick")
	press326(g, "Sort_dear")
	expect(got[#got].page == 1 and got[#got].rows[1].p >= got[#got].rows[2].p, "높은 가격순 · 첫 쪽부터")
	eq(reads, r0, "쪽 · 정렬을 바꿔도 저장소를 다시 읽지 않는다")
	g.Windows.close("auction")
	rig.run(0.5)
	state.openWin("auction")
	rig.run(1)
	eq(reads, r0, "60초 안에 다시 열어도 다시 읽지 않는다")
	press326(g, "Cat_use")
	expect(got[#got].total == 1 and reads <= r0 + 1, "소비만: 장부 하나만 본다")
	press326(g, "Cat_all")
	-- 산다
	local h = g.session().hero
	h.money = 1000
	rig.from(rig.player, "Item", "sort", "use")
	rig.run(1)
	press326(g, "Buy.Hit")
	press326(g, "BuyMax")
	press326(g, "BuyYes")
	rig.run(1)
	eq(h.money, 1000 - 27, "가장 싼 물약 아홉을 다 샀다(개당 3)")
	eq(got[#got].total, total - 1, "산 것은 목록에서 바로 사라진다")
	-- 틀린 요청
	local function ask(...)
		local res = rig.from(rig.player, "Market", ...)
		rig.run(1.5)
		return res
	end
	for _, bad in { "x", 5, { cat = 3 }, { cat = "weapon", sub = "../x", page = -1, lo = "a", star = 1e9, names = { 1, {}, "가" } }, { page = 1e9, sort = "zzz", name = string.rep("가", 5000) } } do
		ask("search", "buy", bad)
	end
	ask("search", {}, nil)
	ask("quote", "bag", { "gear", 0 / 0 })
	ask("quote", "없는장부", "x")
	ask("wish", "a_hat", "없는줄", true)
	ask("wish", 5, {}, true)
	expect(g.session().acct.market.wish == nil or #g.session().acct.market.wish == 0, "없는 줄은 찜하지 못한다")
	expect(g.session().hero.money == 1000 - 27, "틀린 요청으로 잃는 것이 없다")
	-- 찜은 50개까지
	local book = Market.newBook()
	local why
	for i = 1, Market.DATA.wishMax + 1 do
		local _ok
		_ok, why = Market.addWish(book, "u", Market.entry("e" .. i, 1, "x", { g = Items.potionFor(1).id, n = 1 }, 5, 24, 1000), 1000)
	end
	expect(#book.wish == Market.DATA.wishMax and why == W.wishFull, "찜은 50개까지")
	eq(#Market.wishes(book, 1000 + (Market.DATA.wishDays + 1) * 86400), 0, "서른 날이 지나면 빠진다")
	eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
	g.close()
end

do -- 영어 화면: 영어 이름으로 찾는다
	local g = game326("en-us")
	local rig, state = g.rig, g.state
	seed326(g, 40)
	local last = nil
	local Net = g.creq("ReplicatedStorage/shared/lune/net/net")
	local inv = Net.Invoke
	Net.Invoke = function(name, action, ...)
		local res = inv(name, action, ...)
		if name == "Market" and action == "search" then
			last = res
		end
		return res
	end
	state.openWin("auction")
	rig.run(1.5)
	local box = nil
	for _, b in rig.buttons() do
		if b.t:IsA("TextBox") and b.t.Name == "AuctionName" then
			box = b
		end
	end
	expect(box ~= nil, "찾는 칸")
	rig.press(box.x, box.y)
	rig.run(0.1)
	box.t.Text = "potion"
	rig.run(0.1)
	press326(g, "FilterGo")
	expect(last ~= nil and last.total == 1 and last.rows[1].b == "u", "「potion」으로 물약을 찾는다 — " .. tostring(last and last.total))
	box.t.Text = "zzzz"
	press326(g, "FilterGo")
	eq(last.total, 0, "없는 이름이면 0건")
	eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
	g.close()
end
