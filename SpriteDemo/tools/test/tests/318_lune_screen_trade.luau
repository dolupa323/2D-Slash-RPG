-- 1대1 교환을 진짜 게임 전체에서(2026-12-24 S853 — 진짜 화면 코드 + 진짜 서버 코드: tools/test/screen_game.luau)
--  ① 닫혀 있을 때(design/trade.js의 on = false): 「캐릭터 정보」 창에 단추가 없다 · 관리자에게는 있다
--  ② 다른 사람의 몸을 누른다 → 「캐릭터 정보」 → 「교환 신청」 → 상대가 수락 → 「교환」 창이 뜬다
--  ③ 가방의 장비를 누르면 올라가고 · 묶음은 수를 묻고 · 올린 것을 누르면 내려온다 · 달돈을 적는다 · 상대가 올린 것이 보이고 바뀌면 알린다
--  ④ 확정은 잠깐 뒤에 눌린다 · 둘 다 확정하면 바뀌고 창이 닫힌다
--  ⑤ 상대가 신청하면 위쪽에 「수락 · 거절」 상자가 뜬다 → 누르면 시작한다 · 창을 닫으면 취소된다 · 맵을 떠나면 취소된다
local DATA = "ReplicatedStorage/shared/lune/data/trade.generated"
local function game318(on: boolean)
	return SCREEN_GAME({ seed = 318, who = "riven", levels = { riven = 60 }, before = function(rig)
		rig.server.require(DATA).on = on
		rig.client.require(DATA).on = on
	end })
end
local function closeAll(g)
	for _, w in g.Windows.all() do
		if g.Windows.isOpen(w.id) then
			g.Windows.close(w.id)
		end
	end
	for _, id in { "inspect", "trade" } do -- (키가 없는 창은 Windows.all()에 없다)
		g.Windows.close(id)
	end
	g.rig.run(0.5)
end
-- 그 사람의 몸을 화면에서 누른다
local function tapOther(g, o): boolean
	local Tap = g.creq("Client/lune/inspectTap")
	local id = g.World.session(o.p).hero.id
	for _, q in Tap.spots(g.state.others) do
		if q.id == id then
			local k = math.max(g.Stage.uiScale or 1, 0.01)
			local at = g.Stage.ui.AbsolutePosition
			g.rig.press(at.X + (q.x + q.w / 2) * k, at.Y + (q.y + q.h / 2) * k)
			g.rig.run(1)
			return true
		end
	end
	return false
end
local function near(g, o) -- 마을에서 내 옆에 세운다
	g.World.jump(g.rig.player, "town")
	g.World.jump(o.p, "town")
	g.rig.run(4)
	closeAll(g)
	local me, h = g.session().hero, g.World.session(o.p).hero
	h.x, h.y = me.x + 60, me.y
	g.World.session(o.p).loading = nil -- (화면 없는 사람 — 맵을 다 읽었다고 알릴 클라이언트가 없다)
	g.rig.run(2)
end
do -- ①
	local g = game318(false)
	g.rig.run(3)
	local o = g.addOther(77318, "axion", "이웃")
	near(g, o)
	expect(tapOther(g, o) and g.Windows.isOpen("inspect"), "닫힘: 사람을 누르면 「캐릭터 정보」 창이 뜬다")
	expect(g.findButton("TradeAskButton") == nil, "닫힘: 「교환 신청」 단추가 없다")
	g.rig.from(g.rig.player, "Trade", "ask", o.p.UserId)
	g.rig.run(0.5)
	expect(g.session().trade == nil and g.creq("Client/lune/tradeLink").prompt == nil, "닫힘: 요청을 직접 보내도 신청되지 않는다")
	closeAll(g)
	local Admin = g.sreq("ServerScriptService/server/lune/modules/admin")
	Admin.is = function(p)
		return p == g.rig.player
	end
	g.rig.from(g.rig.player, "Item", "sort", "gear") -- (내 상태를 다시 보내게 한다)
	g.rig.run(1)
	expect(tapOther(g, o) and g.findButton("TradeAskButton") ~= nil, "닫힘: 관리자에게는 단추가 있다(확인용)")
	local b = g.findButton("TradeAskButton")
	if b then
		g.rig.press(b.x, b.y)
		g.rig.run(0.6)
	end
	g.rig.from(o.p, "Trade", "answer", "accept")
	g.rig.run(1)
	expect(g.Windows.isOpen("trade") and g.session().trade ~= nil, "닫힘: 관리자가 신청하면 상대가 누구든 확인해 볼 수 있다")
	closeAll(g)
	g.rig.run(g.sreq(DATA).resend + 1)
	g.rig.from(o.p, "Trade", "ask", g.rig.player.UserId)
	g.rig.run(0.5)
	expect(g.creq("Client/lune/tradeLink").prompt == nil, "닫힘: 관리자가 아닌 사람은 관리자에게도 신청하지 못한다")
	g.close()
end

local g = game318(true)
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local session = g.session
local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local W = g.sreq("ReplicatedStorage/shared/lune/sim/trade").WORDS
local D = g.sreq(DATA)
local Link = g.creq("Client/lune/tradeLink")
local CountBox = g.creq("Client/lune/ui/countBox")
local Guide = g.creq("Client/lune/guide")
local toasts = {}
local toast0 = Guide.toast
Guide.toast = function(text, tone)
	table.insert(toasts, tostring(text))
	return toast0(text, tone)
end
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.6)
	return true
end
local function told(text: string): boolean
	for _, t in toasts do
		if string.find(t, text, 1, true) then
			return true
		end
	end
	return false
end
rig.run(3)
local o = g.addOther(77319, "axion", "단짝")
near(g, o)
local h, oh = session().hero, World.session(o.p).hero
for _, q in { h, oh } do
	q.money = 1000000
	for i = 1, Bag.size(q) do
		q.gear[i], q.use[i], q.etc[i] = false, false, false
	end
end
local spear = Items.make("weapon", 100, 4, "riven")
spear.star = 7
local ring = Items.make("ring", 100, 3, nil)
local locked = Items.make("hat", 100, 3, nil)
locked.lock = true
Bag.add(h, spear)
Bag.add(h, ring)
Bag.add(h, locked)
Bag.give(h, "bm_exp", 30)
local axe = Items.make("weapon", 100, 5, "axion")
Bag.add(oh, axe)
rig.from(ME, "Item", "sort", "gear") -- (가방을 다시 보내게 한다)
rig.run(1)

-- ② 신청 → 창
expect(tapOther(g, o) and Windows.isOpen("inspect"), "사람을 누르면 「캐릭터 정보」 창")
expect(press("TradeAskButton"), "「교환 신청」 단추를 누른다")
expect(told("단짝1"), "신청했다는 알림 — " .. table.concat(toasts, " / "))
expect(not Windows.isOpen("trade"), "수락하기 전에는 창이 뜨지 않는다")
rig.from(o.p, "Trade", "answer", "accept")
rig.run(1)
expect(Windows.isOpen("trade") and not Windows.isOpen("inspect"), "상대가 수락하면 「교환」 창이 뜬다")
local function bagSlot(it): string
	for i = 1, Bag.size(h) do
		if h.gear[i] == it then
			return "Bag_" .. i
		end
	end
	return "없음"
end
local t = session().trade
local function mine()
	return t.offer[session()]
end

-- ③ 올리기
expect(press(bagSlot(spear) .. "."), "가방의 창을 누른다")
expect(#mine().items == 1 and mine().items[1].ref == spear and #state.trade.me.items == 1, "올라갔다")
press(bagSlot(spear) .. ".")
expect(#mine().items == 1, "이미 올린 것은 다시 올라가지 않는다")
press(bagSlot(locked) .. ".")
expect(#mine().items == 1, "잠근 것은 올라가지 않는다")
expect(press(bagSlot(ring) .. ".") and #mine().items == 2, "반지도")
expect(press("Mine_2") and #mine().items == 1, "올린 것을 누르면 내려온다")
-- 소비 탭: 수를 묻는다
local tabs = {}
for _, b in rig.buttons() do
	local name = rig.fullName(b.t)
	if string.find(name, "Window", 1, true) and string.find(name, ".Tab.", 1, true) then
		table.insert(tabs, b)
	end
end
expect(#tabs == 3, "가방의 탭 셋 — " .. #tabs)
if tabs[2] then
	table.sort(tabs, function(a, b)
		return a.x < b.x
	end)
	rig.press(tabs[2].x, tabs[2].y)
	rig.run(0.6)
end
expect(press("Bag_1.") and CountBox.owner() == "trade", "묶음을 누르면 수를 묻는다")
CountBox.type("12")
rig.run(0.2)
expect(press("Yes"), "「올리기」")
expect(#mine().items == 2 and mine().items[2].n == 12, "열둘이 올라갔다")
-- 달돈
local box = nil
for _, b in rig.buttons() do
	if b.t:IsA("TextBox") and b.t.Name == "TradeMoney" then
		box = b
	end
end
expect(box ~= nil, "달돈 칸")
if box then
	rig.press(box.x, box.y)
	rig.run(0.1)
	expect(rig.focused == box.t, "누르면 적을 수 있다")
	box.t.Text = "9a99999999"
	rig.run(0.1)
	expect(box.t.Text == "1000000", "가진 달돈까지만 — " .. box.t.Text)
	box.t.Text = "300000"
	rig.run(0.1)
	box.t:ReleaseFocus(true)
	rig.run(0.6)
end
expect(mine().m == 300000 and h.money == 1000000, "달돈을 올렸다(아직 내 것이다)")
-- 상대
local slot = 1
for i = 1, Bag.size(oh) do
	if oh.gear[i] == axe then
		slot = i
	end
end
rig.from(o.p, "Trade", "put", "gear", slot, 1)
rig.run(0.6)
expect(#state.trade.you.items == 1 and state.trade.you.items[1].id == nil, "상대가 올린 도끼가 보인다")
local ItemDetail = g.creq("Client/lune/ui/itemDetail")
expect(press("Theirs_1") and ItemDetail.owner() == "trade" and ItemDetail.pinned() == "trade", "상대의 칸을 누르면 상세가 뜬다")
press("Theirs_1")
expect(ItemDetail.owner() ~= "trade" or ItemDetail.pinned() == nil, "다시 누르면 닫힌다")

-- ④ 확정
rig.from(o.p, "Trade", "money", 50000)
rig.run(0.3)
local before = t.rev
press("TradeOk")
expect(not t.ok[session()] and t.rev == before, "바뀐 바로 뒤에는 「확정」이 눌리지 않는다")
rig.run(D.lock + 0.5)
expect(press("TradeOk") and t.ok[session()] == true, "2초 뒤에는 눌린다")
expect(state.trade.me.ok == true and Windows.isOpen("trade"), "상대를 기다린다")
rig.from(o.p, "Trade", "money", 60000)
rig.run(0.5)
expect(not t.ok[session()], "상대가 바꾸면 내 확정이 풀린다")
rig.run(D.lock + 0.5)
press("TradeOk")
table.clear(toasts)
rig.from(o.p, "Trade", "ok", t.rev)
rig.run(2)
expect(not Windows.isOpen("trade") and state.trade == nil, "둘 다 확정하면 바뀌고 창이 닫힌다")
expect(told(W.done), "「교환했다」 알림 — " .. table.concat(toasts, " / "))
expect(h.money == 1000000 - 300000 + 57000 and oh.money == 1000000 - 60000 + 285000, ("달돈(수수료 5%%) — %d · %d"):format(h.money, oh.money))
local function holds(q, slotName, q5): boolean
	for i = 1, Bag.size(q) do
		local it = q.gear[i]
		if it and it.slot == slotName and it.q == q5 then
			return true
		end
	end
	return false
end
expect(holds(h, "weapon", 5) and not holds(h, "weapon", 4) and holds(oh, "weapon", 4) and Bag.count(oh, "bm_exp") == 12 and Bag.count(h, "bm_exp") == 18, "물건이 오갔다")
expect(state.me.money == h.money, "화면의 달돈도 바뀌었다")

-- ⑤ 상대가 신청한다
rig.run(1)
table.clear(toasts)
rig.from(o.p, "Trade", "ask", ME.UserId)
rig.run(0.6)
expect(Link.prompt ~= nil, "위쪽에 묻는 상자가 뜬다")
expect(string.find(Link.askText({ from = 1, name = "단짝1", level = 60 }), "단짝1", 1, true) ~= nil, "누가 신청했는지 적힌다")
if Link.prompt then
	for _, b in rig.buttons() do
		if string.find(rig.fullName(b.t), "TradeAsk", 1, true) and string.find(rig.fullName(b.t), "Accept", 1, true) then
			rig.press(b.x, b.y)
			rig.run(1)
			break
		end
	end
end
expect(Windows.isOpen("trade") and Link.prompt == nil, "「수락」을 누르면 상자가 사라지고 창이 뜬다")
closeAll(g)
rig.run(0.6)
expect(session().trade == nil and World.session(o.p).trade == nil, "창을 닫으면 교환이 취소된다")
expect(told(W.stopped), "취소됐다는 알림")
rig.run(D.resend + 1)
rig.from(o.p, "Trade", "ask", ME.UserId)
rig.run(0.5)
rig.from(ME, "Trade", "answer", "accept")
rig.run(1)
expect(Windows.isOpen("trade"), "다시 시작했다")
World.jump(ME, "hunt")
rig.run(4)
expect(not Windows.isOpen("trade") and session().trade == nil and World.session(o.p).trade == nil and state.trade == nil, "맵을 떠나면 취소된다")
expect(h.money == 1000000 - 300000 + 57000, "취소로는 아무것도 바뀌지 않는다")
Guide.toast = toast0
g.close()
