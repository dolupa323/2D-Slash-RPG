-- 「달의 계승자」 — 모든 창: 목록 · 글을 내려 읽는 동안 저절로 맨 위로 올라가지 않는가(2026-12-29 S884)
--  사용자: "공지에 버그있다는데 스크롤 내리면 좀있다 위로올라감 이라는데 이거 인게임, 디스코드 둘다 확인해봐"
--  까닭: 서버가 내 상태를 보낼 때마다(체력이 차는 동안은 1초에 스무 번까지) 열린 창을 고쳐 그리는데, 속을 통째로 다시 짓는 창은 굴린 자리를 잊었다
--  → 진짜 화면으로 창을 하나씩 열고 탭을 하나씩 눌러 가며, 끝까지 굴린 뒤 내 상태가 다시 왔을 때 그 자리에 있는지 본다
local g = SCREEN_GAME({ seed = 344, who = "riven", levels = { riven = 200 } })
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
local bad, seen, looked, rolled, opened = {}, {}, 0, 0, {}
local function note(where: string, text: string)
	local k = where .. text
	if not seen[k] then
		seen[k] = true
		table.insert(bad, ("[%s] %s"):format(where, text))
	end
end
-- 창 안의 굴리는 틀들: 길(이름 — 같은 이름의 형제는 차례) → 틀
local function scrolls(holder)
	local out = {}
	local function walk(t, path)
		if t.Visible == false then
			return
		end
		local count = {}
		for _, c in t:GetChildren() do
			if c:IsA("GuiObject") then
				count[c.Name] = (count[c.Name] or 0) + 1
				local p = path .. "/" .. c.Name .. "#" .. count[c.Name]
				if c.ClassName == "ScrollingFrame" and c.Visible and c.ScrollingEnabled then
					out[p] = c
				end
				walk(c, p)
			end
		end
	end
	walk(holder, "")
	return out
end
local function look(id: string, where: string)
	local holder = g.ui():FindFirstChild("Window_" .. id, true)
	if not holder then
		return
	end
	looked += 1
	local want = {}
	for p, f in scrolls(holder) do
		local dy = math.max(0, f.CanvasSize.Y.Offset - f.Size.Y.Offset)
		local dx = math.max(0, f.CanvasSize.X.Offset - f.Size.X.Offset)
		if dy > 0 or dx > 0 then
			f.CanvasPosition = Vector2.new(dx, dy)
			want[p] = f.CanvasPosition
			rolled += 1
		end
	end
	for _ = 1, 3 do
		Windows.refresh(state.me)
		rig.run(0.1)
	end
	holder = g.ui():FindFirstChild("Window_" .. id, true)
	if not holder then
		return
	end
	local now = scrolls(holder)
	for p, at in want do
		local f = now[p]
		if not f then
			note(where, p .. " 틀이 사라졌다")
		elseif math.abs(f.CanvasPosition.Y - at.Y) > 2 or math.abs(f.CanvasPosition.X - at.X) > 2 then
			note(where, ("%s %d → %d점"):format(p, at.Y + at.X, f.CanvasPosition.Y + f.CanvasPosition.X))
		end
	end
end
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.2)
end
for _, size in { { "PC 1366x768", 1366, 768, false }, { "폰 844x390", 844, 390, true } } do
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
-- 서버에 20초마다 다시 묻는 창(친구 · 길드): 사람이 많은 판으로 — 새 대답(다른 표 · 같은 내용)이 와도 · 줄을 골라도 보던 자리 그대로
local function people(n: number)
	local out = {}
	for i = 1, n do
		table.insert(out, { key = "k" .. i, name = "사람" .. i, class = "riven", level = 100 + i, on = i % 2 == 0, same = false, here = i % 2 == 0, place = "", role = if i == 1 then "master" else "member", seen = 0, at = 0, grade = if i == 1 then 0 else 2, gname = "길드원", done = false, d = 0 })
	end
	return out
end
local function friendView()
	return { rows = people(30), count = 30, max = 50, ins = people(20), outs = people(20) }
end
local function guildView()
	return { guild = { name = "달무리", me = "k1", role = "master", count = 40, max = 50, notice = "", house = true, level = 1, members = people(40), can = { notice = true, invite = true, kick = true, role = true, house = true, give = true } }, ask = false, who = people(20), apply = false, apps = people(12) }
end
local function warView()
	local gr = {}
	for i = 1, 5 do
		gr[i] = { id = i, name = "직급" .. i, base = "member", skill = false, manage = false }
	end
	return { pts = 5, used = 0, sk = { dmg = 0, crit = 0 }, count = 40, total = 0, mine = 0, rank = 1, entered = false, power = { dmg = { lv = 0, p = 0 }, crit = { lv = 0, p = 0 } }, grades = gr, role = "master", canSkill = true, canManage = true, isMaster = true, rows = people(40) }
end
state.friendFetch, state.guildFetch, state.warFetch = function() end, function() end, function() end
local function answer()
	state.friend, state.guild, state.war = friendView(), guildView(), warView()
	Windows.refresh(state.me)
	rig.run(0.1)
end
local polled = 0
for _, id in { "friend", "guild" } do
	answer()
	Windows.open(id, nil, true)
	rig.run(0.3)
	local tabs = {}
	for _, b in rig.buttons() do
		local n = rig.fullName(b.t)
		if string.find(n, "Window_" .. id .. ".", 1, true) and string.find(n, "%.Tab") then
			table.insert(tabs, { b.x, b.y, n })
		end
	end
	for k, b in tabs do
		rig.press(b[1], b[2])
		rig.run(0.2)
		local holder = g.ui():FindFirstChild("Window_" .. id, true)
		for p in scrolls(holder) do
			local f = scrolls(g.ui():FindFirstChild("Window_" .. id, true))[p] -- (앞의 대답으로 다시 지어졌다 — 지금 것을 굴린다)
			local dy = f.CanvasSize.Y.Offset - f.Size.Y.Offset
			f.CanvasPosition = Vector2.new(0, dy)
			polled += 1
			answer()
			local f2 = scrolls(g.ui():FindFirstChild("Window_" .. id, true))[p]
			if not f2 or math.abs(f2.CanvasPosition.Y - dy) > 2 then
				note(id .. " 탭" .. k .. " 새 대답", ("%s %d → %s점"):format(p, dy, tostring(f2 and f2.CanvasPosition.Y)))
			end
		end
	end
	-- 다른 탭으로 가면 맨 위부터
	closeAll()
end
expect(polled >= 6, "친구 · 길드 창의 긴 목록을 굴려 보았다 " .. polled)
-- 공지: 다른 공지를 고르면 본문은 처음부터 · 왼쪽 목록은 그 자리
do
	local NoticeWindow = g.creq("Client/lune/ui/noticeWindow")
	Windows.open("notice", nil, true)
	rig.run(0.3)
	local function parts()
		local h2 = g.ui():FindFirstChild("Window_notice", true)
		return h2:FindFirstChild("List", true), h2:FindFirstChild("Notice", true):FindFirstChild("Body")
	end
	local list, text = parts()
	list.CanvasPosition, text.CanvasPosition = Vector2.new(0, 200), Vector2.new(0, 300)
	rig.run(5) -- (서버가 내 상태를 보내는 진짜 길로도)
	local l1, t1 = parts()
	eq(t1.CanvasPosition.Y, 300, "5초 지나도 읽던 자리 그대로다")
	local was = NoticeWindow.picked
	local other = NoticeWindow.LIST[8]
	local box = rig.layout(l1:FindFirstChild("Row_" .. other.id))
	rig.press(box.ax + 8, box.ay + 8)
	rig.run(0.3)
	local l2, t2 = parts()
	expect(NoticeWindow.picked ~= was, "다른 공지를 골랐다")
	eq(t2.CanvasPosition.Y, 0, "고른 공지의 본문은 처음부터")
	eq(l2.CanvasPosition.Y, 200, "왼쪽 목록은 보던 자리 그대로")
	closeAll()
end
local nOpen = 0
for _ in opened do
	nOpen += 1
end
print(("[344] 연 창 %d가지 · 본 모습 %d · 굴려 본 틀 %d · 고장 %d"):format(nOpen, looked, rolled, #bad))
for i, b in bad do
	if i <= 150 then
		print("  " .. b)
	end
end
expect(looked >= 100, "창의 모습을 정말로 보았다 " .. looked)
expect(rolled >= 40, "정말로 굴려 보았다 " .. rolled)
expect(#bad == 0, "내 상태가 다시 와도 굴린 자리 그대로다 " .. #bad .. " " .. (bad[1] or ""))
