-- 크리스마스 0시 인사를 진짜 게임 전체에서(2026-12-24 S852 — tools/test/screen_game.luau: 진짜 서버 + 진짜 화면)
--  ① 관리자가 관리 창 「이벤트 → 크리스마스」의 「0시 인사 나에게만」을 누르면 큰 알림 「메리 크리스마스!」 · 채팅 한 줄 · 가방에 쿠폰 10개(화면의 가방에도)
--  ② 자정이 되면 화면의 사람과 다른 사람 모두에게 저절로 ③ 「0시 인사 모두에게」는 한 번 눌러서는 나가지 않는다 · 두 번 누르면 나간다(다섯 언어의 글은 314)
local g = SCREEN_GAME({ seed = 315, who = "riven", admin = true })
local rig, state, Windows = g.rig, g.state, g.Windows
local Guide, Chat = g.creq("Client/lune/guide"), g.creq("Client/lune/chat")
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local Event = g.sreq("ReplicatedStorage/shared/lune/sim/event")
local G = Event.GREETS[1]
local shown, notes = {}, {}
local was, wasNote = Guide.banner, Chat.note
Guide.banner = function(head, line, sec, first)
	table.insert(shown, { head, line, sec })
	return was(head, line, sec, first)
end
Chat.note = function(text)
	table.insert(notes, text)
	return wasNote(text)
end
local function hello(): number
	local n = 0
	for _, s in shown do
		if s[1] == G.words.head and s[2] == G.words.text then
			n += 1
		end
	end
	return n
end
local function noted(): number
	local n = 0
	for _, t in notes do
		if string.find(t, G.words.head, 1, true) and string.find(t, G.words.text, 1, true) then
			n += 1
		end
	end
	return n
end
local function count(s): number
	return Bag.count(s.hero, G.item)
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
local other = g.addOther(900501, "axion", "인사다른")
local otherS = g.World.session(other.p)
rig.run(3)
for _, w in Windows.all() do
	if Windows.isOpen(w.id) then
		Windows.close(w.id)
	end
end
rig.run(0.5)
local me = g.session()
local have0, other0 = count(me), count(otherS)
expect(hello() == 0, "아직 인사가 없다")

-- ① 나에게만(12월 초의 어느 날 — 0시가 되기 전에 미리 본다)
Windows.open("admin")
rig.run(0.6)
expect(press("Tab_event"), "관리 창 「이벤트」 탭")
expect(press("Do_greetMe"), "「0시 인사 나에게만」 단추")
rig.run(1)
eq(count(me), have0 + 10, "나에게 쿠폰 10개")
eq(hello(), 1, "큰 알림 「메리 크리스마스!」")
eq(Guide.now, G.words.head, "떠 있던 알림(업적 …)에 가리지 않고 바로 뜬다")
eq(noted(), 1, "채팅에도 한 줄")
eq(count(otherS), other0, "다른 사람에게는 가지 않는다")
local onScreen = 0
for _, it in (state.bag and state.bag.use) or {} do
	if it and it.item == G.item then
		onScreen += it.n or 0
	end
end
eq(onScreen, have0 + 10, "화면의 가방에도 보인다")

-- ③ 모두에게: 한 번 누르면 묻고, 시간이 지나면 다시 처음부터
expect(press("Do_greetAll"), "「0시 인사 모두에게」 단추")
rig.run(1)
eq(count(otherS), other0, "한 번 눌러서는 나가지 않는다")
rig.run(8)
expect(press("Do_greetAll"), "8초 뒤에 또 눌렀다")
rig.run(1)
eq(count(otherS), other0, "너무 늦게 누른 둘째는 다시 첫째다(나가지 않는다)")
rig.run(8)

-- ② 자정: 시계를 12월 24일 23시 59분 55초로 옮기고 흘린다
rig.run(6)
clock.base = G.at - 5 - math.floor(clock.now)
table.clear(shown)
table.clear(notes)
rig.run(3)
expect(hello() == 0 and count(me) == have0 + 10 and count(otherS) == other0, "0시 전에는 아무 일도 없다")
rig.run(4)
eq(count(me), have0 + 20, "0시: 나도(나에게만 해 본 것과 따로)")
eq(count(otherS), other0 + 10, "0시: 다른 사람도")
eq(hello(), 1, "인사는 한 번")
eq(noted(), 1, "채팅 한 줄")
-- (그때 「메리 크리스마스! — 산타의 선물이 도착했다」(12월 25일의 선물 — selfLink.luau)도 함께 온다: 인사가 먼저 · 그 알림은 그 뒤에)
eq(Guide.now, G.words.head, "0시: 인사가 바로 떠 있다")
rig.run(6)
eq(Guide.now, G.words.head, "몇 초 뒤에도 떠 있다(12초)")
local after = nil
for _ = 1, 24 do
	rig.run(0.5)
	if Guide.now ~= G.words.head then
		after = Guide.now
		break
	end
end
eq(after, "메리 크리스마스!", "그다음에 「산타의 선물이 도착했다」가 뜬다(잃지 않는다)")
rig.run(20)
eq(count(me), have0 + 20, "다시 주지 않는다")

-- 0시 뒤에 「모두에게」를 두 번 눌러도 이미 받은 계정은 그대로 · 아직 안 받은 계정만
me.acct.evGift.xmas26 = nil
clock.base = G.at + 3600 - math.floor(clock.now)
rig.run(2)
eq(count(me), have0 + 20, "1시간 뒤에는 닫혀 있다")
expect(press("Do_greetAll") and press("Do_greetAll"), "두 번 눌렀다")
rig.run(2)
eq(count(me), have0 + 30, "아직 안 받은 계정이 받는다")
eq(count(otherS), other0 + 10, "이미 받은 계정은 그대로")

expect(#rig.order == 0, "화면 · 서버 오류 없음 " .. #rig.order .. " " .. tostring(rig.order[1]))
g.close()
