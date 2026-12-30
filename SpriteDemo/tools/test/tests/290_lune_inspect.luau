-- 「달의 계승자」 — 다른 사람의 「캐릭터 정보」(2026-12-14 S755 — 사용자 "인게임내에서도 그 캐릭터 눌러서 그캐릭터가 끼고있는 장비창이랑 전투력 이런거 볼수있게못하나? 메이플처럼?").
--  보는 것:
--   ① 서버(modules/inspectOps.luau — Net "Inspect"): 같은 맵의 사람 → 그 사람의 이름 · 레벨 · 직업 · 길드 · 칭호 · 전투력(Hero.power) · 최대 체력 · 능력치 표(Hero.sheet) · 낀 장비(잠금은 뺀다) /
--      다른 맵 · 나 · 모르는 번호 · 번호가 아닌 것 · 달빛 상점 안(보는 사람 · 보이는 사람) → 안 된다 / 묻기만 해서는 아무것도 바뀌지 않는다(저장 표시 · 보낸 소식 · 장비)
--   ② 누르기(client/lune/inspectTap.luau): 몸 그림 · 이름표의 네모 · 넓혀 받는 폭(마우스 · 손가락) · 겹치면 가까운 사람 · 숨은 사람 · 누름과 끌기 ·
--      입력을 흘려 본다(게임이 받은 입력 · 움직임 · 장면 연출 · 단추 위 · 채팅 창 안은 넘긴다)
--   ③ 창(ui/inspectWindow.luau — 화면 없이 짓고 누른다): 위 두 줄 · 13부위의 글 · 능력치 표 = Sheet.values · 칸을 누르면 상세(단추 없음) · 다시 누르면 닫힌다 · 마우스 올림 ·
--      안 된 까닭 · 답이 없으면 세 번 묻고 「불러오지 못했습니다」 · 닫은 뒤 온 답은 버린다
--   ④ 창 목록 · 통로 · 글: 공방의 창 목록 · 통로의 꼴 · 다섯 언어에서 위 두 줄이 창에 든다 · 새 글의 영어 · 스페인어 · 태국어 · 일본어
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Sheet = req("ReplicatedStorage/shared/lune/ui/sheet")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local PACKETS = req("ReplicatedStorage/shared/lune/net/packets")
local TOWN = SCENES.start

local function sig()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end }
	end
	function s:Fire(...)
		for _, f in self.fns do
			f(...)
		end
	end
	return s
end

-- ---- ① 서버 ----
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local guiAt = {} -- (②: 그 자리의 화면 틀 — GetGuiObjectsAtPosition)
local LP = {
	UserId = 1,
	FindFirstChildOfClass = function(_, cls)
		if cls == "PlayerGui" then
			return { GetGuiObjectsAtPosition = function() return guiAt end }
		end
		return nil
	end,
}
SERVICE("Players", { PlayerAdded = sig(), PlayerRemoving = sig(), GetPlayers = function() return {} end, LocalPlayer = LP })
SERVICE("RunService", { Heartbeat = sig() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("MemoryStoreService", { GetHashMap = function() error("(시험: MemoryStore 없음)") end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	friendRead = function() return true, nil end,
	friendUpdate = function(_, fn) local new = fn(nil) return true, nil, nil, new end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local InspectOps = req("ServerScriptService/server/lune/modules/inspectOps")
World.start()
local function join(uid, name, cls, where)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	if where then
		World.jump(p, where)
	end
	return p, World.session(p)
end
local pa, a = join(29001, "구경꾼", "axion", TOWN)
local pb, b = join(29002, "사냥꾼", "riven", TOWN)
local pc, c = join(29003, "먼사람", "mooni", "hunt")
expect(a.scene == TOWN and b.scene == TOWN and c.scene ~= TOWN, "보는 사람 · 보이는 사람은 마을 · 셋째는 다른 맵")
expect(typeof(handlers.Inspect) == "function", "Net 「Inspect」를 받는다")

-- 보이는 사람(b)에게 장비 · 길드 · 칭호를 입힌다
local h = b.hero
h.level = 200
local sword = Items.make("weapon", 190, 4, "riven")
sword.star = 17
local hat = Items.make("hat", 150, 3, nil)
local medal = Items.makeUnique("claw_medal")
medal.star = 22
for _, it in { sword, hat, medal } do
	expect(Bag.add(h, it) ~= nil, "가방에 넣는다 — " .. it.slot)
	expect(Bag.equip(h, it.id), "낀다 — " .. it.slot)
end
if h.equip.suit then
	expect(Bag.unequip(h, "suit"), "처음 받은 옷은 벗는다(빈 칸을 본다)")
end
local _, _, at = Bag.find(h, sword.id)
expect(at == "weapon" and h.equip.weapon == sword, "무기를 꼈다")
sword.lock = true -- (그 사람의 잠금 — 보내지 않는다)
h.gname, h.title = "달빛 수호대", "max1"

local function snap()
	return { dirty = b.dirty, money = h.money, n = #sent, wn = #Bag.worn(h), lock = sword.lock, star = sword.star, lvl = h.level, adirty = a.dirty }
end
local before = snap()
local r = handlers.Inspect(pa, h.id)
expect(typeof(r) == "table" and r.ok == true, "같은 맵의 사람을 본다")
eq(r.name, "사냥꾼", "이름")
eq(r.level, 200, "레벨")
eq(r.class, "riven", "직업")
eq(r.guild, "달빛 수호대", "길드 이름")
eq(r.title, "max1", "단 칭호")
eq(r.power, Hero.power(h), "전투력 = 버프를 뺀 전투력(명예의 전당과 같은 수)")
eq(r.maxHp, h.maxHp, "최대 체력")
local want = Hero.sheet(h)
eq(r.sheet.atk[1], want.atk[1], "능력치 표 — 스탯 공격력(작게)")
eq(r.sheet.atk[2], want.atk[2], "능력치 표 — 스탯 공격력(크게)")
eq(r.sheet.crit, want.crit, "능력치 표 — 크리티컬 확률")
eq(r.sheet.def, want.def, "능력치 표 — 방어력")
local worn = 0
for slot, it in h.equip do
	worn += 1
	local v = r.equip[slot]
	expect(v ~= nil and v.id == it.id and v.q == it.q and v.star == it.star and v.stage == it.stage and v.slot == slot, "낀 장비가 그대로 — " .. slot)
end
local sent0 = 0
for _ in r.equip do
	sent0 += 1
end
eq(sent0, worn, "낀 것만 보낸다(가방의 것은 보내지 않는다)")
expect(r.equip.weapon.lock == nil and sword.lock == true, "잠금은 보내지 않는다 · 그 사람의 잠금은 그대로")
eq(r.equip.medal.star, 22, "장신구의 별")
local after = snap()
for k, v in before do
	eq(after[k], v, "보기만 해서는 바뀌지 않는다 — " .. k)
end
-- 안 되는 것
local function refused(got, what: string)
	expect(typeof(got) == "table" and got.ok == false and got.why == InspectOps.WHY.gone, what)
end
refused(handlers.Inspect(pa, c.hero.id), "다른 맵의 사람은 안 된다")
refused(handlers.Inspect(pa, a.hero.id), "나는 안 된다(장비 창이 있다)")
refused(handlers.Inspect(pa, 424242), "모르는 번호")
refused(handlers.Inspect(pa, "29002"), "번호가 아닌 것")
refused(handlers.Inspect(pa, nil), "번호가 없다")
b.shop = true
refused(handlers.Inspect(pa, h.id), "달빛 상점에 들어가 있는 사람은 맵에서 빠져 있다")
b.shop = nil
a.shop = true
eq(handlers.Inspect(pa, h.id), nil, "내가 달빛 상점 안이면 답하지 않는다")
a.shop = nil
eq(handlers.Inspect({ UserId = 77 }, h.id), nil, "캐릭터로 들어오지 않은 사람에게는 답하지 않는다")
World.jump(pb, "hunt")
refused(handlers.Inspect(pa, h.id), "그 사람이 맵을 떠나면 안 된다")
local r2 = handlers.Inspect(pc, h.id)
expect(r2 and r2.ok == true and r2.name == "사냥꾼", "그 맵에 간 사람에게는 보인다")
World.jump(pb, TOWN)
-- 통로
local pk = PACKETS.Inspect
expect(pk and pk.Kind == "Function" and pk.Direction == "ClientToServer" and #pk.Args == 1 and pk.RateLimit and pk.RateLimit.PerSecond <= 2, "통로: 묻고 답을 받는다 · 번호 하나 · 1초에 둘까지")
expect(pk.Args[1](5) and not pk.Args[1]("5") and not pk.Args[1](0 / 0), "통로: 번호만 받는다")

-- ---- ② 누르기 ----
local function frame(name)
	local f = { Name = name, Visible = true, AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(100, 100) }
	function f:Destroy() end
	return f
end
local stageUi = frame("Ui")
stageUi.AbsolutePosition = Vector2.new(10, 20)
MOCK("Client/lune/stage", { ratio = 2, uiScale = 2, scale = 4, ui = stageUi, uiW = 960, uiH = 540, onResize = function() end })
local any = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end })
local texts = {}
local function text(_, value, x, y, width, opts)
	local t = { text = value or "", shown = true, x = x, y = y, width = width, opts = opts or {} }
	t.label = { Frame = frame("TextFrame"), SetMaxWidth = function(_, mw) t.maxW = mw end }
	function t.set(_, v) t.text = v end
	function t.move(_, nx, ny) t.x, t.y = nx, ny end
	function t.show(_, on) t.shown = on end
	function t.color(_, col) t.c = col end
	function t.limit(_, w) t.limitW = w end
	function t.size() return #t.text * 4, 10 end
	table.insert(texts, t)
	return t
end
MOCK("Client/lune/ui/ui", {
	COLOR = any,
	TAG_H = 13,
	M = { small = 10 }, -- (길드 마크의 가운데 — S908)
	measure = function(s) return #s * 4 end,
	text = text,
	line = function() return frame("Line") end,
	-- (2026-12-18 S799 의자) 둘째 줄 오른쪽의 「내려 주기」 단추 — 누른 일을 시험이 부른다
	button = function(_, label, x, y, bw, onClick, opts)
		local b = { frame = frame("Button"), label = label, x = x, y = y, w = bw, onClick = onClick, opts = opts or {} }
		function b:setEnabled(on)
			self.enabled = on
		end
		return b
	end,
})
local began, ended = sig(), sig()
SERVICE("UserInputService", { InputBegan = began, InputEnded = ended, GetLastInputType = function() return Enum.UserInputType.MouseMovement end })
SERVICE("GuiService", { MenuIsOpen = false })
local Overlay = req("Client/lune/overlay")
local Tap = req("Client/lune/inspectTap")
Overlay.setCamera(100, 50)
local function person(x, y, w, hgt, tagX, tagY, tagW)
	return {
		placed = true,
		sprite = { label = { Visible = true }, box = { x = x, y = y, s = 1, f = { 1, 0, 0, w, hgt } } },
		tag = { Frame = { Visible = true, Position = UDim2.fromOffset(tagX, tagY) }, Width = tagW },
	}
end
local others = { list = { [5] = person(120, 60, 20, 30, 30, 90, 40) } }
local spots = Tap.spots(others)
eq(#spots, 2, "한 사람 = 몸 그림 · 이름표 두 네모")
local body = spots[1]
expect(body.id == 5 and body.x == 40 and body.y == 20 and body.w == 40 and body.h == 60, "몸 그림의 네모 = 세계 점 → 화면 틀의 점(카메라 · 배율): " .. ("%d,%d %dx%d"):format(body.x, body.y, body.w, body.h))
eq(Tap.pick(spots, 60, 50, Tap.PAD.mouse), 5, "몸 한가운데를 누르면 그 사람")
eq(Tap.pick(spots, 39, 50, Tap.PAD.mouse), 5, "네모 바로 바깥(1점)도 마우스의 넓힌 폭 안")
eq(Tap.pick(spots, 35, 50, Tap.PAD.mouse), nil, "마우스: 5점 바깥은 아니다")
eq(Tap.pick(spots, 35, 50, Tap.PAD.touch), 5, "손가락: 넓게 받는다")
eq(Tap.pick(spots, 50, 95, Tap.PAD.mouse), 5, "이름표를 눌러도 그 사람")
eq(Tap.pick(spots, 300, 300, Tap.PAD.touch), nil, "빈 곳")
expect(Tap.PAD.touch > Tap.PAD.mouse, "손가락의 넓힌 폭이 더 크다")
-- 겹치면 네모의 가운데가 가까운 사람
others.list[9] = person(130, 60, 20, 30, 200, 200, 10)
eq(Tap.pick(Tap.spots(others), 46, 50, 2), 5, "겹친 곳: 가운데가 가까운 쪽(왼쪽 사람)")
eq(Tap.pick(Tap.spots(others), 76, 50, 2), 9, "겹친 곳: 가운데가 가까운 쪽(오른쪽 사람)")
others.list[9] = nil
-- 숨은 사람 · 자리를 아직 모르는 사람
local hidden = person(120, 60, 20, 30, 30, 90, 40)
hidden.sprite.label.Visible = false
hidden.tag.Frame.Visible = false
eq(#Tap.spots({ list = { [3] = hidden } }), 0, "그림 · 이름표가 숨은 사람(쓰러져 비석 · 장면 연출)은 누르지 못한다")
local unplaced = person(120, 60, 20, 30, 30, 90, 40)
unplaced.placed = false
eq(#Tap.spots({ list = { [3] = unplaced } }), 0, "아직 자리를 받지 않은 사람")
eq(#Tap.spots(nil), 0, "다른 사람 목록이 없다(캐릭터 고르기)")
-- 누름 · 끌기
expect(Tap.isTap(0.1, 2) and Tap.isTap(Tap.HOLD, Tap.MOVE), "짧게 · 조금 = 누름")
expect(not Tap.isTap(Tap.HOLD + 0.1, 0) and not Tap.isTap(0.1, Tap.MOVE + 1), "길게 누르기 · 끌기는 누름이 아니다")
local ux, uy = Tap.toUi(30, 60)
expect(ux == 10 and uy == 20, "화면의 화소 → 화면 틀의 점(왼쪽 위 · 배율)")
-- 입력을 흘려 본다
local opened, block = {}, false
Tap.on = nil
Tap.init({
	others = function() return others end,
	blocked = function() return block end,
	open = function(id) table.insert(opened, id) end,
})
expect(Tap.on == true, "입력에 이었다")
local function click(px, py, kind, processed, ex, ey)
	local input = { UserInputType = kind or Enum.UserInputType.MouseButton1, Position = Vector2.new(px, py) }
	began:Fire(input, processed == true)
	local up = { UserInputType = input.UserInputType, Position = Vector2.new(ex or px, ey or py) }
	ended:Fire(if input.UserInputType == Enum.UserInputType.Touch then input else up)
end
-- 몸 한가운데 = 화면 틀 (60, 50) = 화소 (10 + 60x2, 20 + 50x2)
local PX, PY = 10 + 60 * 2, 20 + 50 * 2
click(PX, PY)
expect(#opened == 1 and opened[1] == 5, "클릭하면 그 사람의 창을 연다")
click(PX, PY, Enum.UserInputType.Touch)
expect(#opened == 2 and opened[2] == 5, "폰: 톡")
click(PX, PY, nil, true)
eq(#opened, 2, "게임이 받은 입력(창 · 단추 위)은 넘긴다")
click(PX, PY, nil, false, PX + 40, PY)
eq(#opened, 2, "끌기(20점)는 넘긴다")
block = true
click(PX, PY)
eq(#opened, 2, "장면 연출 동안은 넘긴다")
block = false
local btn = { Name = "Do_x", Parent = nil, IsA = function(_, c) return c == "GuiButton" end }
guiAt = { btn }
click(PX, PY)
eq(#opened, 2, "그 자리에 단추가 있으면 넘긴다")
local chat = { Name = "Chat", Parent = stageUi, IsA = function(_, c) return c == "GuiObject" end }
local line = { Name = "Line", Parent = chat, IsA = function(_, c) return c == "GuiObject" end }
guiAt = { line }
click(PX, PY)
eq(#opened, 2, "채팅 창 안은 넘긴다")
local plain = { Name = "Over", Parent = stageUi, IsA = function(_, c) return c == "GuiObject" end }
guiAt = { plain }
click(PX, PY)
eq(#opened, 3, "이름표 층(그림만 있는 판) 위는 그대로 누른다")
guiAt = {}
click(10 + 300 * 2, 20 + 300 * 2)
eq(#opened, 3, "빈 곳을 누르면 아무 일도 없다")
local right = { UserInputType = Enum.UserInputType.MouseButton2, Position = Vector2.new(PX, PY) }
began:Fire(right, false)
ended:Fire(right)
eq(#opened, 3, "오른쪽 클릭은 아니다")

-- ---- ③ 창 ----
local cells = {}
MOCK("Client/lune/ui/itemCell", {
	size = function() return 40 end,
	color = function() return Color3.fromRGB(9, 9, 9) end,
	new = function(_, x, y, onClick)
		local cl = { x = x, y = y, onClick = onClick, enter = sig(), leave = sig() }
		cl.hit = { MouseEnter = cl.enter, MouseLeave = cl.leave }
		function cl.set(_, item, o)
			cl.item, cl.sel = item, o and o.selected
		end
		table.insert(cells, cl)
		return cl
	end,
})
local shown = {}
MOCK("Client/lune/ui/itemDetail", {
	show = function(owner, spec) shown.owner, shown.spec = owner, spec end,
	hide = function(owner) if owner == nil or shown.owner == owner then shown.owner, shown.spec = nil, nil end end,
	pinned = function() return if shown.spec and not shown.spec.peek then shown.owner else nil end,
})
local IW = req("Client/lune/ui/inspectWindow")
local ew, eh, rx = Layout.equipBody(2)
local w, hh = IW.size()
expect(w == ew and hh == eh + IW.HEAD + IW.SOCIAL, "창의 크기 = 장비 창의 속 + 위 두 줄 + 함께하는 단추 줄(2026-12-27 S868)")
local function textOf(v)
	for _, t in texts do
		if t.text == v and t.shown ~= false then
			return t
		end
	end
	return nil
end
local calls = 0
local answer = function(id)
	calls += 1
	return handlers.Inspect(pa, id)
end
local ui = {}
local ctx = { ui = ui, inspect = function(id) return answer(id) end }
table.clear(texts)
table.clear(cells)
local view = IW.build(frame("Body"), ctx, w, hh, h.id)
eq(calls, 1, "열면 서버에 한 번 묻는다")
local info = handlers.Inspect(pa, h.id)
local hd = view.head
eq(hd.lv.text, "Lv.200", "첫 줄: 레벨")
eq(hd.name.text, "사냥꾼", "첫 줄: 이름")
expect(hd.name.opts.raw == true and hd.guild.opts.raw == true, "사람이 지은 이름 · 길드 이름은 낱말로 옮기지 않는다")
eq(hd.class.text, CLASSES.classes.riven.name, "첫 줄: 직업(오른쪽)")
eq(hd.guild.text, "달빛 수호대", "둘째 줄: 길드")
eq(hd.title.text, req("ReplicatedStorage/shared/lune/sim/titles").def("max1").name, "둘째 줄: 칭호")
expect(hd.note.shown == false, "받으면 「불러오는 중」을 감춘다")
-- 의자(S799): 내 의자에 같이 앉은 사람이 아니면 「내려 주기」가 없고 칭호가 보인다(ctx.onMyChair가 없는 창 = 아무도 아님)
expect(hd.kick.frame.Visible == false and hd.title.shown ~= false, "내 의자에 앉지 않은 사람: 「내려 주기」 없음 · 칭호 보임")
eq(hd.kick.label, req("ReplicatedStorage/shared/lune/data/chair.generated").words.kick, "단추 글 = 의자 자료의 kick 낱말")
expect(hd.kick.x + hd.kick.w == w and hd.kick.x >= w - math.floor(w / 2) + 4, "단추는 둘째 줄 오른쪽 끝(칭호 자리 · 길드가 있는 왼쪽 반에 닿지 않음)")
eq(hd.name.x, hd.lv:size() + 6, "이름은 레벨 글 바로 뒤")
eq(hd.name.maxW, IW.nameW(w, hd.lv:size(), #hd.class.text * 4), "이름의 폭 = 레벨 · 직업 글을 뺀 만큼")
for id, row in view.rows do
	local it = info.equip[id]
	expect((row.cell.item == nil) == (it == nil) and (it == nil or row.cell.item.id == it.id), "칸 = 그 사람이 낀 것 — " .. id)
	if row.text then
		eq(row.text.text, IW.rowText(it, row.slot), "칸 옆의 글 — " .. id)
	end
end
eq(view.rows.weapon.text.text, "Lv.190 ★17", "무기 칸 옆: 「Lv.190 ★17」")
eq(view.rows.suit.text.text, "옷", "빈 칸 옆: 부위 이름")
local values = Sheet.values(info)
for id, cell in view.sheet do
	eq(cell.value.text, values[id] or "", "능력치 표 — " .. id)
	eq(cell.label.limitW, Sheet.labelW(cell.w, #cell.value.text * 4), "능력치 표 — 이름은 값의 왼쪽까지(칸 - 값 - 사이 · S756) " .. id)
end
expect(values.power ~= nil and view.sheet.power.value.text == values.power, "전투력 칸")
-- 칸을 누른다 → 상세(보기만)
view.rows.weapon.cell.onClick(view.rows.weapon.cell.item)
expect(shown.owner == "inspect" and shown.spec and shown.spec.item.id == sword.id, "무기 칸을 누르면 그 무기의 상세가 창 옆에")
eq(#shown.spec.buttons, 0, "상세에 단추가 없다(해제 · 강화는 제 장비에만)")
expect(shown.spec.peek == false and ui.detail == "inspect", "눌러서 띄웠다(주인 = 이 창)")
expect(typeof(shown.spec.info) == "table" and shown.spec.info.name == Items.name(info.equip.weapon), "상세의 글 = 그 장비(ItemInfo.gear)")
expect(view.rows.weapon.cell.sel == true, "누른 칸이 밝게")
view.rows.weapon.cell.onClick(view.rows.weapon.cell.item)
expect(shown.spec == nil and ui.detail == nil, "같은 칸을 다시 누르면 닫힌다")
view.rows.medal.cell.onClick(view.rows.medal.cell.item)
expect(shown.spec and shown.spec.item.id == medal.id, "장신구 칸")
view.rows.suit.cell.onClick(nil)
expect(shown.spec == nil, "빈 칸을 누르면 닫힌다")
-- 마우스 올림: 고른 것이 없을 때 정보만
view.rows.hat.cell.enter:Fire()
expect(shown.spec and shown.spec.peek == true and shown.spec.item.id == hat.id, "마우스를 올리면 정보만(peek)")
view.rows.hat.cell.leave:Fire()
expect(shown.spec == nil, "벗어나면 닫힌다")
-- 상세의 ×
view.rows.weapon.cell.onClick(view.rows.weapon.cell.item)
shown.spec.onClose()
expect(shown.spec == nil and ui.detail == nil and view.rows.weapon.cell.sel == false, "상세의 ×")
view.destroy()
expect(shown.spec == nil, "창을 닫으면 상세도")
-- 안 된 까닭
table.clear(texts)
answer = function()
	calls += 1
	return { ok = false, why = InspectOps.WHY.gone }
end
local v2 = IW.build(frame("Body2"), ctx, w, hh, 1)
expect(v2.head.note.shown and v2.head.note.text == InspectOps.WHY.gone, "그 사람이 맵을 떠났으면 그 까닭")
expect(v2.head.name.text == "" and v2.rows.weapon.cell.item == nil and v2.sheet.power.value.text == "", "받은 것이 없으면 비어 있다")
v2.destroy()
-- 답이 없다(빠르기의 한도): 세 번 묻고 「불러오지 못했습니다」
table.clear(texts)
calls = 0
answer = function()
	calls += 1
	return nil
end
local v3 = IW.build(frame("Body3"), ctx, w, hh, 1)
eq(v3.head.note.text, IW.WORDS.loading, "묻는 동안: 「불러오는 중 …」")
advance(5)
eq(calls, IW.TRIES, "답이 없으면 세 번까지 묻는다")
eq(v3.head.note.text, IW.WORDS.failed, "그래도 없으면 「불러오지 못했습니다」")
v3.destroy()
-- 닫은 뒤에 온 답은 버린다
local v4 = IW.build(frame("Body4"), ctx, w, hh, 1)
v4.destroy()
calls = 0
answer = function(id)
	calls += 1
	return handlers.Inspect(pa, h.id)
end
advance(5)
eq(calls, 0, "닫은 창은 더 묻지 않는다")
expect(v4.head.name.text == "", "닫은 창에는 그리지 않는다")
-- 의자(S799): 그 사람이 내 의자에 같이 앉아 있으면 「내려 주기」가 칭호 자리에 · 누르면 그 사람의 id로 부른다
local kicked = nil
local cctx = {
	ui = {},
	inspect = function() return handlers.Inspect(pa, h.id) end,
	onMyChair = function(id) return id == h.id end,
	chairKick = function(id) kicked = id end,
}
table.clear(texts)
local v5 = IW.build(frame("Body5"), cctx, w, hh, h.id)
expect(v5.head.kick.frame.Visible == true and v5.head.title.shown == false, "내 의자에 앉은 사람: 「내려 주기」 보임 · 칭호 감춤(겹치지 않게)")
v5.head.kick.onClick()
eq(kicked, h.id, "「내려 주기」 = 그 사람의 id로 chairKick")
v5.destroy()
cctx.onMyChair = function() return false end
local v6 = IW.build(frame("Body6"), cctx, w, hh, h.id)
expect(v6.head.kick.frame.Visible == false and v6.head.title.shown ~= false, "남의 의자 · 앉지 않은 사람: 단추 없음 · 칭호 보임")
v6.destroy()

-- ---- ④ 창 목록 · 글 ----
local listed = nil
for _, wd in UI.windows do
	if wd.id == "inspect" then
		listed = wd
	end
end
expect(listed and listed.name == "캐릭터 정보" and listed.key == false and listed.menu == false and listed.from == 1, "공방의 창 목록: 「캐릭터 정보」 · 키 없음 · 메뉴에 없음 · 처음부터")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
pixelText.RegisterMore("small", KIT.font.more.small, "") -- (일본어 · 태국어 · 스페인어 글자)
local function width(s: string): number
	return (pixelText.Measure(s, "small"))
end
for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
	Lang.set(code)
	local tr = if code == "ko" then function(s) return s end else Lang.t
	for _, k in { "캐릭터 정보", InspectOps.WHY.gone, IW.WORDS.failed, IW.WORDS.loading } do
		expect(code == "ko" or tr(k) ~= k, ("%s: 「%s」의 글이 있다"):format(code, k))
	end
	-- 「내려 주기」(S799): 단추 64점 - 양쪽 3점 = 글 58점 안(작은 글씨 — 높이 14 단추)
	local kickWord = req("ReplicatedStorage/shared/lune/data/chair.generated").words.kick
	expect(code == "ko" or tr(kickWord) ~= kickWord, ("%s: 「%s」의 글이 있다"):format(code, kickWord))
	expect(width(tr(kickWord)) <= 58, ("%s: 「%s」 %d점 ≤ 58"):format(code, tr(kickWord), width(tr(kickWord))))
	-- 가장 작은 화면(배율 1.6)부터: 「Lv.200」 + 가장 긴 직업 이름을 빼고도 이름이 들어갈 자리(40점 — 네 글자쯤)
	for _, ratio in { 1.6, 2, 2.5, 3 } do
		local ww = Layout.equipBody(ratio)
		local longest = 0
		for _, cl in CLASSES.classes do
			longest = math.max(longest, width(tr(cl.name)))
		end
		expect(IW.nameW(ww, width("Lv.200"), longest) >= 40, ("%s · 배율 %.1f: 이름 칸 %d점(창 %d)"):format(code, ratio, IW.nameW(ww, width("Lv.200"), longest), ww))
		expect(width(tr(IW.WORDS.failed)) <= ww and width(tr(InspectOps.WHY.gone)) <= ww * 2, ("%s · 배율 %.1f: 까닭 글이 창에 든다(두 줄까지)"):format(code, ratio))
	end
end
Lang.set("ko")
local _ = rx
