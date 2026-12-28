-- 「달의 계승자」 — 모든 창: 속이 창 밖으로 튀어나가지 않는가 · 내용이 넘치는 목록은 굴릴 수 있는가(2026-12-28 S881)
--  디스코드 제보 「계승창 버그」(우냐): "보스장비가 5개까지만 표시되고 그 뒤에건 안보여요 / 장비 선택창 자체도 살짝 튀어나가있습니다" — 사용자 "계승창버그 확인해서고쳐 … 확인자체를 안한건데"
--  까닭: ① 목록을 「속 = 보이는 높이」로 지으면 굴리기가 꺼진 채이고, 뒤에 속(CanvasSize)만 늘리면 켜지지 않는다(가방 칭호 탭 12-05와 같은 고장 — 대장간의 강화 목록도 그랬다)
--        ② 장비 칸은 화면 배율을 따라 41 ~ 59점인데 창의 높이가 340점으로 굳어 있었다
--  → 진짜 화면으로 창을 하나씩 열고 탭을 하나씩 눌러 가며, 화면 크기마다 · 가방을 가득 채운 채 본다
local g = SCREEN_GAME({ seed = 341, who = "riven", levels = { riven = 200 } })
local rig, state, World, Windows, SCENES = g.rig, g.state, g.World, g.Windows, g.SCENES
local ME = rig.player
local Items, BossCoin = g.sreq("ReplicatedStorage/shared/lune/sim/items"), g.sreq("ReplicatedStorage/shared/lune/sim/bosscoin")
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local UI_DATA = g.creq("ReplicatedStorage/shared/lune/data/ui.generated")
rig.run(3)
World.jump(ME, "town")
rig.run(4)
for _ = 1, 4 do
	rig.run(3)
	while Windows.closeTop() do
	end
end
local s = g.session()
local h = s.hero
s.hero.god, s.trust = true, true
-- 가방을 가득: 보스 주화 장비(내 직업 — 계승 목록 · 강화 목록 · 재설정) · 젬(합성 · 옵션 변경) · 물건
for _ = 1, 9 do
	Bag.growPaid(h)
end
local Gem = g.sreq("ReplicatedStorage/shared/lune/sim/gem")
local GEMS = Gem.skills("riven")
local sets, made = BossCoin.DATA.sets, 0
for i = 1, 26 do
	local list = BossCoin.gear(sets[(i - 1) % #sets + 1], "riven")
	local it = Items.makeUnique(list[(i - 1) % #list + 1].id)
	it.star = i % 23
	made += if Bag.add(h, it) then 1 else 0
end
for i = 1, 26 do
	local ok, it = pcall(function()
		return Gem.make("riven", GEMS[(i - 1) % #GEMS + 1], i % 9 + 1)
	end)
	made += if ok and it and Bag.add(h, it) then 1 else 0
end
for i, d in Items.data.GOODS or {} do
	if i <= 60 then
		pcall(Bag.give, h, d.id, 3)
	end
end
expect(made >= 45, "가방에 장비를 가득 넣었다 " .. made)
h.money, h.dust, h.essence = 1e9, 1e9, 1e6
rig.from(ME, "Item", "sort", "gear") -- (정리하면 서버가 가방을 다시 보낸다)
rig.run(1)
local n0 = 0
for _, it in state.bag.gear do
	n0 += if it then 1 else 0
end
expect(n0 >= 45, "화면도 가득 찬 가방을 받았다 " .. n0)

local LIST = { { "bag" }, { "equip" }, { "stat" }, { "skill" }, { "seq" }, { "quest" }, { "map" }, { "party" }, { "friend" }, { "guild" }, { "guild", "clerk" }, { "auction" }, { "forge", "enhance" }, { "forge", "craft" }, { "keys" }, { "daily", "r1" },
	{ "sound" }, { "shop", "merchant" }, { "shop", "store" }, { "hall", "level" }, { "attend" }, { "achieve" }, { "cash" }, { "weekly", "lavagiant" }, { "rift" }, { "tome" }, { "finder" }, { "channel" }, { "schedule" }, { "event" }, { "countdown" }, { "winter" },
	{ "xmas" }, { "seolday" }, { "chick" }, { "invite" }, { "yut" }, { "notice" }, { "coupon" }, { "odds" }, { "gemroll" }, { "gemfuse" } }
for _, set in sets do
	table.insert(LIST, { "coinshop", set.id })
end
local bad, seen = {}, {}
local looked, opened = 0, {}
local function note(kind: string, where: string, text: string)
	local k = kind .. where .. text
	if not seen[k] then
		seen[k] = true
		table.insert(bad, ("%s [%s] %s"):format(kind, where, text))
	end
end
-- 창 하나를 본다: 굴릴 수 없는 목록 · 창 밖으로 나간 것
local function look(id: string, where: string)
	local holder = g.ui():FindFirstChild("Window_" .. id, true)
	if not holder then
		return
	end
	looked += 1
	local win = rig.layout(holder)
	local sc = g.Stage.uiScale
	local function walk(t, clip)
		if t.Visible == false then
			return
		end
		local l = rig.layout(t)
		local x1, y1 = l.ax + l.aw, l.ay + l.ah
		local seenBox = (t.BackgroundTransparency or 1) < 0.95 or (t.ClassName == "ImageLabel" and t.Image ~= "" and (t.ImageTransparency or 0) < 0.95) or (t.ClassName == "ScrollingFrame")
		if not clip and seenBox and l.aw > 0 and l.ah > 0 and (y1 > win.ay + win.ah + sc or x1 > win.ax + win.aw + sc) then
			note("창 밖", where, ("%s 아래 %.0f · 오른쪽 %.0f점"):format(string.gsub(rig.fullName(t), "^.*Window_[^%.]+%.", ""), math.max(0, (y1 - win.ay - win.ah) / sc), math.max(0, (x1 - win.ax - win.aw) / sc)))
		end
		if t.ClassName == "ScrollingFrame" then
			local cy, sy, cx, sx = t.CanvasSize.Y.Offset, t.Size.Y.Offset, t.CanvasSize.X.Offset, t.Size.X.Offset
			if (cy > sy + 0.5 or cx > sx + 0.5) and not t.ScrollingEnabled then
				note("못 굴림", where, ("%s 속 %d > 보이는 %d"):format(t.Name, cy, sy))
			elseif cy > sy + 0.5 and (t.ScrollBarThickness or 0) <= 0 then
				note("막대 없음", where, ("%s 속 %d > 보이는 %d"):format(t.Name, cy, sy))
			end
			-- 속(CanvasSize)보다 아래에 놓인 것: 끝까지 굴려도 보이지 않는다
			for _, c in t:GetChildren() do
				if c:IsA("GuiObject") and c.Visible and cy > 0 and c.Position.Y.Offset + math.min(c.Size.Y.Offset, 8) > math.max(cy, sy) + 1 then
					note("속 밖", where, ("%s 안의 %s %d > %d"):format(t.Name, c.Name, c.Position.Y.Offset, math.max(cy, sy)))
				end
			end
		end
		local inside = clip or t.ClipsDescendants or t.ClassName == "ScrollingFrame"
		for _, c in t:GetChildren() do
			if c:IsA("GuiObject") then
				walk(c, inside)
			end
		end
	end
	walk(holder, false)
end
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.2)
end
for _, size in { { "PC 1920x1080", 1920, 1080, false }, { "PC 1366x768", 1366, 768, false }, { "폰 844x390", 844, 390, true }, { "태블릿 1024x768", 1024, 768, true } } do
	rig.touchMode(size[4])
	rig.resize(size[2], size[3])
	rig.run(1)
	for _, e in LIST do
		local id, arg = e[1], e[2]
		local where = size[1] .. " " .. id .. (if arg then ":" .. arg else "")
		closeAll()
		local ok = pcall(Windows.open, id, arg, true)
		rig.run(0.3)
		if ok and Windows.isOpen(id) then
			opened[id] = true
			look(id, where)
			-- 탭을 하나씩
			local tabs = {}
			for _, b in rig.buttons() do
				local n = rig.fullName(b.t)
				if string.find(n, "Window_" .. id .. ".", 1, true) and string.find(n, "%.Tab") then
					table.insert(tabs, { b.x, b.y, n })
				end
			end
			for k, b in tabs do
				if k <= 12 and Windows.isOpen(id) then
					rig.press(b[1], b[2])
					rig.run(0.25)
					look(id, where .. " 탭" .. k)
				end
			end
		end
	end
end
closeAll()
local nOpen = 0
for _ in opened do
	nOpen += 1
end
print(("[341] 연 창 %d가지 · 본 모습 %d · 고장 %d"):format(nOpen, looked, #bad))
for i, b in bad do
	if i <= 150 then
		print("  " .. b)
	end
end
expect(looked >= 200, "창의 모습을 정말로 보았다 " .. looked)
expect(nOpen >= 35, "창을 거의 모두 열어 보았다 " .. nOpen)
expect(#bad == 0, "창 밖으로 나가거나 굴릴 수 없는 목록이 없다 " .. #bad .. " " .. (bad[1] or ""))
