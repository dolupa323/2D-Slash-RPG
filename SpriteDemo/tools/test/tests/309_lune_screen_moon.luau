-- 달돈 마켓을 진짜 게임 전체에서(2026-12-23 S847 — 진짜 화면 코드 + 진짜 서버 코드: tools/test/screen_game.luau)
--  ① 마을에서 「메뉴」 → 「전체 메뉴」의 「달돈 마켓」 칸으로 연다 · 경매장 창의 「달돈 마켓」 단추로도 연다(경매장은 닫힌다)
--  ② 값 · 수량을 적고 「주문」 → 한 번 더 묻는다 → 걸린다 · 다른 사람이 그 값에 팔면 획득 알림이 뜨고 창의 「내 주문」이 바뀐다 → 「그만두고 받기」로 받는다
--  ③ 「달돈 팔기」 탭: 호가 줄을 누르면 그 값이 적힌다 · 모자라면 주문할 수 없다
--  ④ 마을 밖에서는 열리지 않는다 · 열어 둔 채 마을을 나가면 닫힌다
--  ⑤ 닫아 두었을 때(design/moonMarket.js의 on = false — 2026-12-23 사용자: "비활성화해 접근불가능하게 … 버튼같은거 다시 안보이게하고"): 메뉴의 칸 · 경매장 창의 단추 · 키 설정의 줄이 없고, 불러도 열리지 않는다
local DATA = "ReplicatedStorage/shared/lune/data/moonmarket.generated"
local function game309(on: boolean)
	return SCREEN_GAME({ seed = 309, who = "riven", levels = { riven = 60 }, before = function(rig)
		rig.server.require(DATA).on = on
		rig.client.require(DATA).on = on
	end })
end
do -- ⑤
	local g = game309(false)
	local rig, Windows = g.rig, g.Windows
	rig.run(3)
	g.World.jump(rig.player, "town")
	rig.run(5)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	rig.run(0.5)
	local more = g.findButton("Menu_more")
	rig.press(more.x, more.y)
	rig.run(1)
	expect(g.findButton("Tile_auction") ~= nil and g.findButton("Tile_coupon") ~= nil, "닫힘: 메뉴는 열렸다(경매장 · 쿠폰 칸이 있다)")
	expect(g.findButton("Tile_moonmarket") == nil, "닫힘: 메뉴에 「달돈 마켓」 칸이 없다")
	g.state.openWin("auction")
	rig.run(1.5)
	expect(Windows.isOpen("auction") and g.findButton("MoonMarket") == nil, "닫힘: 경매장 창에 단추가 없다")
	expect(Windows.info("moonmarket") == nil, "닫힘: 창이 등록되지 않았다")
	g.state.openWin("moonmarket")
	rig.run(0.5)
	for _, w in Windows.all() do
		expect(w.id ~= "moonmarket", "닫힘: 창의 목록(키 설정)에도 없다")
	end
	rig.from(rig.player, "MoonMarket", "place", "b", 10, 1)
	rig.run(1)
	expect(g.session().acct.mm.ord == nil, "닫힘: 요청을 직접 보내도 주문되지 않는다")
	g.close()
end
local g = game309(true)
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local session = g.session
local ME = rig.player
local MM = g.sreq("ReplicatedStorage/shared/lune/sim/moonMarket")
local GainLog = g.creq("Client/lune/gainLog")
local UNIT = MM.UNIT
local notes = {}
local add0 = GainLog.add
GainLog.add = function(kind, text, ...)
	table.insert(notes, tostring(text))
	return add0(kind, text, ...)
end
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(1)
	return true
end
local function boxOf(name: string)
	for _, b in rig.buttons() do
		if b.t:IsA("TextBox") and string.find(rig.fullName(b.t), "Window", 1, true) and (b.t.Name == name) then
			return b
		end
	end
	return nil
end
local function typeIn(name: string, text: string)
	local b = boxOf(name)
	expect(b ~= nil, name .. " 칸이 있다")
	if b then
		rig.press(b.x, b.y)
		rig.run(0.1)
		expect(rig.focused == b.t, name .. " 칸을 누르면 글을 적을 수 있다")
		b.t.Text = text
		rig.run(0.1)
		b.t:ReleaseFocus(true)
		rig.run(0.2)
	end
end
local function has(name: string): boolean
	return g.findButton(name) ~= nil
end
local function closeAll()
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	rig.run(0.5)
end
rig.run(3)
World.jump(ME, "town")
rig.run(5)
local o = g.addOther(77001, "axion", "판매")
World.jump(o.p, "town")
rig.run(3)
session().acct.bm.luna, session().hero.money = 5000, 3 * UNIT + 77
World.session(o.p).acct.bm.luna, World.session(o.p).hero.money = 0, 50 * UNIT
rig.run(2)

-- ① 메뉴로
closeAll()
expect(press("Menu_more"), "「메뉴」 단추를 누른다")
expect(press("Tile_moonmarket"), "「전체 메뉴」에 「달돈 마켓」 칸이 있다")
expect(Windows.isOpen("moonmarket"), "누르면 창이 열린다")
closeAll()
state.openWin("auction")
rig.run(1.5)
expect(Windows.isOpen("auction") and press("MoonMarket"), "경매장 창에 「달돈 마켓」 단추가 있다")
expect(Windows.isOpen("moonmarket") and not Windows.isOpen("auction"), "누르면 경매장이 닫히고 달돈 마켓이 열린다")
rig.run(1)

-- ② 사기 주문
typeIn("Price", "12a0")
expect(boxOf("Price").t.Text == "120", "값에는 수만 적힌다 — " .. boxOf("Price").t.Text)
typeIn("Count", "10")
expect(has("Order") and not has("Yes"), "「달돈 사기 주문」 단추")
press("Order")
expect(has("Yes") and has(".No.") and session().acct.mm.ord == nil, "한 번 더 묻는다(아직 주문하지 않았다)")
press(".No.")
expect(has("Order") and not has("Yes"), "「취소」면 돌아온다")
press("Order")
press("Yes")
rig.run(1)
local s = session()
expect(s.acct.mm.ord and s.acct.mm.ord.p == 120 and s.acct.mm.ord.n == 10 and s.acct.bm.luna == 3800, "주문이 걸렸다(루나 1,200을 맡겼다)")
expect(has("Take"), "「그만두고 받기」가 보인다")
press("Order")
expect(not has("Yes"), "주문이 있는 동안에는 더 주문할 수 없다")
table.clear(notes)
local r = rig.from(o.p, "MoonMarket", "place", "s", 100, 4)
rig.run(2)
expect(World.session(o.p).acct.bm.luna == 476, "다른 사람이 넷을 팔았다(480 - 4)")
local told = false
for _, t in notes do
	told = told or string.find(t, "4000만", 1, true) ~= nil
end
expect(told, "걸어 둔 주문이 거래됐다는 획득 알림 — " .. table.concat(notes, " / "))
rig.run(12)
press("Take")
rig.run(1)
expect(s.acct.mm.ord == nil and s.hero.money == 7 * UNIT + 77 and s.acct.bm.luna == 4520, ("그만두고 받기: 달돈 넷 · 남은 720루나(%d · %d)"):format(s.hero.money, s.acct.bm.luna))
expect(state.me.money == s.hero.money, "화면의 달돈도 바뀐다")
expect(not has("Take"), "「내 주문」이 비었다")

-- ③ 팔기: 호가의 줄을 누르면 그 값
rig.from(o.p, "MoonMarket", "place", "b", 90, 5)
rig.run(12)
local tabs = {}
for _, b in rig.buttons() do
	local n = rig.fullName(b.t)
	if string.find(n, "Window", 1, true) and string.find(n, "%.Tab%.") then
		table.insert(tabs, b)
	end
end
table.sort(tabs, function(a, b)
	return a.x < b.x
end)
expect(#tabs == 2, "탭 둘")
rig.press(tabs[2].x, tabs[2].y)
rig.run(0.5)
expect(boxOf("Price").t.Text == "90", "팔기 탭에는 바로 거래되는 값이 먼저 적힌다 — " .. boxOf("Price").t.Text)
typeIn("Price", "300")
local levels = {}
for _, b in rig.buttons() do
	if string.find(rig.fullName(b.t), ".Level.", 1, true) then
		table.insert(levels, b)
	end
end
table.sort(levels, function(a, b)
	return a.y < b.y
end)
expect(#levels == 10, "호가 열 줄")
rig.press(levels[6].x, levels[6].y)
rig.run(0.5)
expect(boxOf("Price").t.Text == "90", "사려는 달돈의 첫 줄을 누르면 그 값이 적힌다")
rig.press(levels[1].x, levels[1].y)
rig.run(0.5)
expect(boxOf("Price").t.Text == "90", "빈 줄은 눌러도 그대로")
typeIn("Price", "300")
press("Now")
expect(boxOf("Price").t.Text == "90", "「바로 거래」를 누르면 그 값이 적힌다")
typeIn("Count", "8")
press("Order")
expect(not has("Yes"), "가진 달돈(일곱 묶음)보다 많이는 팔 수 없다")
press("Max")
expect(boxOf("Count").t.Text == "7", "「최대」 = 일곱 — " .. boxOf("Count").t.Text)
typeIn("Count", "5")
press("Order")
press("Yes")
rig.run(1)
expect(s.acct.mm.ord == nil and s.acct.bm.luna == 4520 + 446 and s.hero.money == 2 * UNIT + 77, ("바로 다 팔리면 그 자리에서 받는다(450 - 4 · %d)"):format(s.acct.bm.luna))

-- ④ 마을 밖
expect(Windows.isOpen("moonmarket"), "아직 열려 있다")
World.jump(ME, "r3d2")
rig.run(5)
expect(not Windows.isOpen("moonmarket"), "마을을 나가면 닫힌다")
state.openWin("moonmarket")
rig.run(1)
expect(not Windows.isOpen("moonmarket"), "사냥터에서는 열리지 않는다")
g.close()
