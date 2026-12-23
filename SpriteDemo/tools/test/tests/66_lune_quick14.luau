-- 「달의 계승자」 — 퀵슬롯 14칸 · 펫 · 탈것을 퀵슬롯에(2026-10-21 사용자: "중앙에 퀵슬롯도 몇개 늘어나야합니다" · 가방의 캐시 탭에서 펫 · 탈것).
--  보는 것: 칸 14 · 예전 칸 1~12의 키는 그대로(Ctrl Q A Shift W S / E D R F 1 2) · 새 칸 13 = X(아랫줄 끝) · 14 = 3(윗줄 끝) ·
--   예전에 저장된 12칸 배치가 그대로 읽힌다 · 펫 · 탈것의 이름표를 칸에 놓을 수 있다(서버의 Hero.setSlots) · 그림 = 달빛 상점의 그림(ride_<이름표>) · 윗줄이 쓰이는지는 줄의 표로
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")

eq(Quick.N, 14, "퀵슬롯 14칸")
local old = { "LeftControl", "Q", "A", "LeftShift", "W", "S", "E", "D", "R", "F", "One", "Two" }
for i, k in old do
	eq(Quick.DATA.keys[i], k, "예전 칸 " .. i .. "의 키는 그대로")
end
eq(Quick.DATA.keys[13], "X", "칸 13 = X")
eq(Quick.DATA.keys[14], "Three", "칸 14 = 3")
expect(table.find(Quick.DATA.rows[1], 13) == 7 and table.find(Quick.DATA.rows[2], 14) == 7, "새 칸은 아랫줄 · 윗줄의 끝")

-- 펫 · 탈것
eq(Quick.ride("pet_silver"), "pet", "펫의 이름표")
eq(Quick.ride("mount_wolf"), "mount", "탈것의 이름표")
eq(Quick.ride("ax_slam"), nil, "스킬은 아니다")
eq(Quick.pic("pet_scarf"), "ride_pet_scarf", "칸의 그림 = 달빛 상점의 펫 그림")
eq(Quick.item("pet_scarf"), nil, "펫은 소비 아이템이 아니다(수를 적지 않는다)")

local h = Hero.new(1, "axion")
local saved = table.clone(h.slots)
local list = table.clone(h.slots)
list[13], list[14] = RIDE.pets[1].id, RIDE.mounts[1].id
expect(Hero.setSlots(h, list), "펫 · 탈것을 칸 13 · 14에 놓는다(서버가 받는다)")
eq(h.slots[13], RIDE.pets[1].id, "칸 13 = 펫")
eq(h.slots[14], RIDE.mounts[1].id, "칸 14 = 탈것")
expect(Quick.usesTop(h.slots), "칸 14(윗줄)에 놓이면 윗줄이 쓰인다")
local bad = table.clone(list)
bad[13] = "pet_nobody"
expect(not Hero.setSlots(h, bad), "없는 펫의 이름표는 받지 않는다")
-- 예전 저장(12칸)
local twelve = {}
for i = 1, 12 do
	twelve[i] = saved[i] or false
end
expect(Hero.setSlots(h, twelve), "예전 12칸 배치가 그대로 들어온다")
eq(h.slots[13], false, "늘어난 칸은 비어 있다")
eq(#h.slots, 14, "칸 수 = 14")

-- 스마트폰(2026-10-21 점검 — 사용자 "지금 추가한 모든 작업들 달빛상점이나 다른요소들 모바일에서도 정상동작하게"):
--  ① 폰의 칸 단추(tslots)에도 펫 · 탈것을 놓는다(서버의 TouchSlots = Hero.setSlots(…, true))
--  ② 단추 배치의 목록(touch.luau openChooser · Layout.touchChooser)에 가진 펫 · 탈것이 더해져도: 이름은 칸 아래 글자리(44+6 = 50점 · 두 줄)에 잘리지 않고,
--   판은 폰의 화면 틀(높이 432 — 왼쪽 위의 Roblox 단추가 가리는 만큼 뺀 것) 안에 서며(넘치는 줄은 민다) · 오른쪽 아래의 칸 단추를 덮지 않는다
local tl = table.clone(h.tslots)
tl[2], tl[3] = RIDE.pets[1].id, RIDE.mounts[1].id
expect(Hero.setSlots(h, tl, true), "폰의 단추에도 펫 · 탈것을 놓는다")
eq(h.tslots[2], RIDE.pets[1].id, "단추 2 = 펫")
eq(h.tslots[3], RIDE.mounts[1].id, "단추 3 = 탈것")
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small_o", KIT.font.small_o, {}) -- 게임에서는 client/lune/ui/ui.luau가 등록한다
local BM = req("ReplicatedStorage/shared/lune/data/bm.generated")
local names = {}
for _, p in BM.products or BM.items or BM do
	if typeof(p) == "table" and p.id and Quick.ride(p.id) then
		names[p.id] = p.name
	end
end
-- 목록의 이름(2026-12-01 사용자 "잘고쳐봐, 영문으로 잘리는건 확인했는지" — 그 전의 검사는 펫 · 탈것의 한국어 이름만, 그것도 화면이 쓰지 않는 본문 글씨로 쟀다:
--  그래서 화면에서는 드는 「진저브레드 쿠키」 · 「꼬마 산타 펭귄」이 늘 실패로 나왔고, 정작 영문에서 한 낱말이 50점을 넘어 낱말 가운데서 줄이 바뀌던 이름 23개(Shockwav/e · Afterimag/e Cut …)는 보지 못했다).
--  이제: 목록에 뜰 수 있는 모든 것(점프 · 상호작용 · 소비 아이템 · 다섯 직업의 스킬 · 시퀀스 · 펫 · 탈것)을 화면의 글씨(작은 글씨 + 테두리 small_o) · 화면의 폭(Layout.touchChooserCols의 nameW) ·
--   화면의 줄 수(한국어 2 · 영문 3)로 — 끝이 「…」로 잘리지 않고 · 낱말이 가운데서 끊기지 않는다. 한국어 · 영문 모두.
local Layout0 = req("ReplicatedStorage/shared/lune/ui/layout")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local CLASSES0 = req("ReplicatedStorage/shared/lune/data/classes.generated")
local Items0 = req("ReplicatedStorage/shared/lune/sim/items")
local Seq = req("ReplicatedStorage/shared/lune/sim/sequence")
local chooserStep, chooserNameW, chooserColsW = Layout0.touchChooserCols()
expect(chooserStep >= chooserNameW + 2, ("칸의 간격(%d)이 이름의 폭(%d)보다 2점 넘게 넓다 — 옆 칸의 이름과 붙지 않는다"):format(chooserStep, chooserNameW))
expect((chooserNameW - Layout0.TOUCHCHOOSER.cell) / 2 <= Layout0.TOUCHCHOOSER.pad, "양 끝 칸의 이름이 판의 여백 안에 든다")
expect(Layout0.TOUCHCHOOSER.x + Layout0.TOUCHCHOOSER.pad * 2 + chooserColsW + Layout0.TOUCHCHOOSER.bar + Layout0.TOUCHCHOOSER.gap <= 384, "판이 화면 틀의 왼쪽 절반 안에 선다(오른쪽의 칸 단추들을 가리지 않는다)")
local entries = {}
local HID_NOW = false -- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845)의 스킬을 넣는 동안 true: 그 이름은 아직 번역하지 않는다(한국어의 줄 맞춤만 본다)
local function entry(kind: string, id: string, name: any)
	expect(typeof(name) == "string" and name ~= "", ("%s %s: 목록에 적을 이름이 있다"):format(kind, id))
	if typeof(name) == "string" and name ~= "" then
		table.insert(entries, { kind = kind, id = id, name = name, hid = HID_NOW })
	end
end
for id, a in Quick.ACTS do
	entry("act", id, a.name)
end
for _, g in Items0.data.GOODS do
	if g.tab == "use" then
		entry("소비", g.id, g.short)
	end
end
for who, c in CLASSES0.classes do
	HID_NOW = c.hidden == true
	local seen = {}
	for _, sk in c.skills or {} do
		if not seen[sk.id] then
			seen[sk.id] = true
			entry("스킬 " .. who, sk.id, sk.name)
		end
	end
	for _, t in c.tiers do
		for _, sk in t.skills do
			if not seen[sk.id] then
				seen[sk.id] = true
				entry("스킬 " .. who, sk.id, sk.name)
			end
		end
	end
end
HID_NOW = false
for _, kind in Seq.KINDS do
	for k = 1, 9 do
		entry("시퀀스", Seq.id(kind, k), Seq.name(kind, k))
	end
end
for _, list in { RIDE.pets, RIDE.mounts } do
	for _, r in list do
		local name = names[r.id] or ((r.free or r.box) and r.name) -- 쿠폰으로만 받는 펫(까망 동글이 — 상품이 아니다 · 2026-10-21)과 윤슬 상자에서만 나오는 펫 · 탈것(box — 2026-11-07)은 펫 표의 이름
		entry("펫 · 탈것", r.id, name)
	end
end
expect(#entries > 300, ("목록에 뜰 수 있는 것을 모두 셌다(%d)"):format(#entries))
for _, code in { "ko", "en" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	local lines = if code == "en" then 3 else 2 -- (client/lune/touch.luau의 nameLines)
	local bad = 0
	for _, it in entries do
		if it.hid and code ~= "ko" then
			continue
		end
		local shown = Lang.t(it.name)
		local fit = pixelText.Fit(it.name, chooserNameW, lines, "small_o")
		local ok = string.find(fit, "…", 1, true) == nil
		for word in string.gmatch(shown, "%S+") do
			ok = ok and (pixelText.Measure(word, "small_o", true)) <= chooserNameW
		end
		if code == "en" then
			ok = ok and not Lang.hasHangul(shown)
		end
		if it.kind == "act" then
			-- 점프 · 상호작용은 칸 안에 글로 적는다(칸의 폭 · 한 줄)
			ok = ok and (pixelText.Measure(shown, "small_o", true)) <= Layout0.TOUCHCHOOSER.cell
		end
		if not ok then
			bad += 1
			expect(false, ("%s %s %s 「%s」: 폰 단추 목록의 이름이 %d줄(%d점)에 잘리거나 낱말이 끊긴다 — 「%s」"):format(code, it.kind, it.id, shown, lines, chooserNameW, (string.gsub(fit, "\n", " / "))))
		end
	end
	expect(bad == 0, ("%s: 폰 단추 목록에서 잘리는 이름 %d개(모두 %d개)"):format(code, bad, #entries))
end
Lang.set("ko")
pixelText.SetTranslator(Lang.t)
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local K = Layout.TOUCHCHOOSER
local few = Layout.touchChooser(7, 432)
expect(not few.scroll and few.viewH == 2 * few.rowH, "놓을 것이 일곱이면 두 줄 · 밀지 않는다")
local uses = 0
for _, g in Items.data.GOODS do
	if g.tab == "use" then
		uses += 1
	end
end
for who, c in CLASSES.classes do
	local ids = {}
	for _, t in c.tiers do
		for _, sk in t.skills do
			ids[sk.id] = true
		end
	end
	for _, sk in c.skills or {} do
		ids[sk.id] = true
	end
	local n = uses + #RIDE.pets + #RIDE.mounts
	for _ in ids do
		n += 1
	end
	for _, inset in { 0, 40, 1000, 1040 } do -- (1000 + = 영문의 세 줄 이름 — 2026-12-01)
		local nameLines = if inset >= 1000 then 3 else 2
		inset = inset % 1000
		local m = Layout.touchChooserFit(n, 432, inset, UI.touch, 2, nameLines)
		expect(K.top + m.h <= 432 - inset - K.bottom, ("%s: 놓을 것 %d개 — 판의 아래 끝 %d(화면 틀 %d 안)"):format(who, n, inset + K.top + m.h, 432))
		expect(m.scroll and m.viewH < m.contentH, who .. ": 다 보이지 않는 줄은 밀어서 본다")
		-- 판이 칸 단추를 덮지 않는다(2026-10-21 — 왼쪽 아래의 칸 14(처음에는 상호작용)도 끌어 옮기는 단추다: 판은 그 위에서 끝난다)
		local px0, py0, px1, py1 = K.x, inset + K.top, K.x + m.w, inset + K.top + m.h
		for _, t in UI.touch do
			if t.slot then
				local over = px0 < t.x * 2 + t.w * 2 and t.x * 2 < px1 and py0 < t.y * 2 + t.h * 2 and t.y * 2 < py1
				expect(not over, ("%s: 판(%d,%d ~ %d,%d)이 칸 %d의 단추를 덮지 않는다"):format(who, px0, py0, px1, py1, t.slot))
			end
		end
	end
end
