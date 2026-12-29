-- 계정 확인 번호를 진짜 게임 전체에서(2026-12-29 S899): 바깥의 봇이 준 번호 「ID-XXXXXX」를 「쿠폰」 창에 적으면 저장소에 그 계정을 적는다
--  ① 번호의 꼴 ② 메뉴 → 쿠폰 창 → 적고 「사용」 → 한 번 묻고 → 다시 「사용」 → code_<번호> = { u, at } ③ 새 번호를 적으면 앞의 것은 지운다 ④ 남이 방금 적은 번호는 안 된다 · 오래된 것은 된다
--  ⑤ 1분에 다섯 번 · 보통 쿠폰은 그대로 ⑥ 화면의 글에 바깥 서비스의 이름 · 주소가 없다(로블록스 규정) · 다섯 언어에서 두 줄 안
local g = SCREEN_GAME({ seed = 351, who = "riven", levels = { riven = 60 } })
local rig, World, Windows = g.rig, g.World, g.Windows
local ME = rig.player
local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
local UI = g.creq("ReplicatedStorage/shared/lune/data/ui.generated")
local pixelText = g.creq("Client/ui/pixelText")
local data = g.storeOf("LuneDiscord_v1").data

-- ① 번호의 꼴
local function code(t)
	return Cash.linkCode(Cash.couponCode(t))
end
eq(code("ID-K7M2QX"), "K7M2QX", "봇이 준 그대로")
eq(code(" id-k7m2qx "), "K7M2QX", "작은 글자 · 빈칸도")
eq(code("K7M2QX"), nil, "ID가 없으면 쿠폰 번호로 본다")
eq(code("ID-K7M2Q"), nil, "다섯 글자는 아니다")
eq(code("ID-K7M2QXA"), nil, "일곱 글자는 아니다")
for _, bad in { "ID-K7M2Q0", "ID-K7M2QO", "ID-K7M2Q1", "ID-K7M2QI" } do
	eq(code(bad), nil, "헷갈리는 글자는 쓰지 않는다 " .. bad)
end
eq(#Cash.LINK_SET, 32, "글자 서른둘")

rig.run(3)
World.jump(ME, "town")
rig.run(4)
for _, w in Windows.all() do
	if Windows.isOpen(w.id) then
		Windows.close(w.id)
	end
end
rig.run(0.5)
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(1.2)
	return true
end
local function field()
	for _, b in rig.buttons() do
		if b.t:IsA("TextBox") and b.t.Name == "CouponInput" then
			return b
		end
	end
	return nil
end
local function typeIn(text: string)
	local b = field()
	expect(b ~= nil, "번호를 적는 칸이 있다")
	rig.press(b.x, b.y)
	rig.run(0.1)
	b.t.Text = text
	rig.run(0.1)
	b.t:ReleaseFocus(false)
	rig.run(0.2)
end
local wrap = pixelText.Wrap
-- 창의 결과 줄에 무엇이 뜨는가
local said = {}
local CouponWindow = g.creq("Client/lune/ui/couponWindow")
local build0 = CouponWindow.build
CouponWindow.build = function(...)
	local v = build0(...)
	local set0 = v.note.set
	v.note.set = function(self, text, ...)
		table.insert(said, tostring(text))
		return set0(self, text, ...)
	end
	return v
end
expect(press("Menu_more"), "메뉴를 연다")
expect(press("Tile_coupon") or press("Do_menu_coupon"), "메뉴의 「쿠폰」 칸")
expect(Windows.isOpen("coupon"), "쿠폰 창이 열렸다")

-- ② 적고 두 번 누른다
typeIn("ID-K7M2QX")
expect(press("Do_coupon"), "「사용」")
expect(data.code_K7M2QX == nil, "한 번 눌러서는 적지 않는다(먼저 묻는다)")
eq(field().t.Text, "ID-K7M2QX", "적은 글은 남아 있다")
eq(said[#said], "내 계정을 확인하는 번호입니다. 내가 직접 받은 번호가 맞으면 「사용」을 한 번 더 누르세요.", "무슨 번호인지 알려 준다")
press("Do_coupon")
rig.run(1)
local e = data.code_K7M2QX
expect(e ~= nil and e.u == ME.UserId, "두 번째에 내 사람 번호를 적는다")
expect(e ~= nil and typeof(e.at) == "number" and e.at > 1e9 and e.at % 1 == 0, "적은 때 = 초(os.time)")
local t0 = e.at
eq(field().t.Text, "", "적은 글을 비운다")
eq(said[#said], UI.layout.coupon.words.linked, "「계정 확인이 끝났습니다」")
eq(data["u_" .. ME.UserId] and data["u_" .. ME.UserId].c, "K7M2QX", "마지막 번호")

-- ③ 새 번호: 앞의 것은 지운다
rig.run(61)
typeIn("id-abc234")
press("Do_coupon")
press("Do_coupon")
rig.run(1)
expect(data.code_ABC234 ~= nil and data.code_ABC234.u == ME.UserId, "새 번호를 적었다")
expect(data.code_K7M2QX == nil, "앞의 번호는 지웠다")
local t1 = data.code_ABC234.at
expect(t1 - t0 >= 60 and t1 - t0 <= 80, "때는 흐른 만큼 — " .. (t1 - t0))

-- ④ 남의 번호
rig.run(61)
local now = t1
data.code_ZZZ999 = { u = 42, at = now + 60 }
typeIn("ID-ZZZ999")
press("Do_coupon")
press("Do_coupon")
rig.run(1)
eq(data.code_ZZZ999.u, 42, "남이 방금 적은 번호는 바꾸지 않는다")
eq(said[#said], "이미 쓰인 번호입니다. 새 번호를 받아 주세요.", "까닭을 알려 준다")
expect(data.code_ABC234 ~= nil, "내 앞의 번호도 그대로")
rig.run(61)
data.code_YYY888 = { u = 42, at = now - 5000 }
typeIn("ID-YYY888")
press("Do_coupon")
press("Do_coupon")
rig.run(1)
eq(data.code_YYY888.u, ME.UserId, "10분이 지난 남의 것은 쓸 수 있다")

-- ⑤ 1분에 다섯 번 · 다른 번호를 적으면 다시 묻는다 · 보통 쿠폰은 그대로
rig.run(61)
local H = function(t)
	rig.run(1.2) -- (보내는 빠르기의 한도 — 1초에 하나)
	return rig.from(ME, "Coupon", t)
end
local a1 = H("ID-AAA222")
expect(a1 and a1.ask == true and not a1.ok, "처음은 묻는다")
local a2 = H("ID-BBB333")
expect(a2 and a2.ask == true, "다른 번호를 적으면 다시 묻는다")
expect(data.code_AAA222 == nil and data.code_BBB333 == nil, "아직 아무것도 적지 않았다")
local a3 = H("ID-AAA222")
expect(a3 and a3.ask == true, "앞의 번호로 돌아와도 다시 묻는다")
H("ID-CCC444")
H("ID-DDD555")
local a6 = H("ID-DDD555")
expect(a6 and not a6.ok and a6.why == "잠시 뒤에 다시 적어 주세요", "1분에 다섯 번까지")
expect(data.code_DDD555 == nil, "넘은 것은 적지 않는다")
rig.run(61)
H("DONGGEULI") -- (저장하느라 답이 늦게 온다 — 결과로 본다)
rig.run(2)
local bm = g.session().acct.bm
expect(bm.pets.pet_crow == true and bm.coupons.DONGGEULI ~= nil, "보통 쿠폰은 전과 같다(펫을 받았다)")
local none = H("K7M2QX")
expect(none and none.why == "없는 쿠폰 번호다", "ID 없는 여섯 글자는 없는 쿠폰")

-- ⑥ 글: 다섯 언어에서 두 줄 안 · 바깥의 이름 · 주소가 없다
local CP = UI.layout.coupon
local texts = { a1.why, "이미 쓰인 번호입니다. 새 번호를 받아 주세요.", CP.words.linked, "저장하지 못했다 — 잠시 뒤에 다시 적어 주세요" }
for _, lang in { "ko", "en", "es", "th", "ja" } do
	local map = if lang == "ko" then nil else g.creq("ReplicatedStorage/shared/lune/data/lang_" .. lang .. ".generated")
	for _, ko in texts do
		local t = ko
		if map then
			local dict = map.words
			t = dict[ko]
			expect(typeof(t) == "string", lang .. ": 번역이 있다 — " .. ko)
		end
		if typeof(t) == "string" then
			local n = #string.split(wrap(t, CP.w), "\n")
			expect(n <= 2, ("%s: 두 줄 안(%d줄) — %s"):format(lang, n, t))
			local low = string.lower(t)
			expect(not (string.find(low, "discord", 1, true) or string.find(t, "디스코드", 1, true) or string.find(low, "http", 1, true)), lang .. ": 바깥의 이름 · 주소가 없다")
		end
	end
end
g.close()
