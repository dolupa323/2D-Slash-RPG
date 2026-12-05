-- 병아리 지원(2026-12-05 S649 — 공방 js/lune/design/chick.js · sim/chick.luau · client ui/chickWindow.luau · 이벤트 창의 personal 배너).
--  사용자: "아예기존 캐릭터가없는 신규유저들에게 병아리지원이벤트 상시적용되는거 설계해서 만들어봐"
--  ① 자료 ② 누가(처음 만든 캐릭터 · 지우면 다음 캐릭터 · 졸업 뒤엔 그대로) ③ 경험치 덤 ④ 출석(들어온 날마다) ⑤ 받기 ⑥ 저장 ⑦ 창 ⑧ 이벤트 창의 배너
local CK = req("ReplicatedStorage/shared/lune/data/chick.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local Chick = req("ReplicatedStorage/shared/lune/sim/chick")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local DAY = 86400
local T0 = 1796000000 -- (어느 날 — 날 번호만 쓴다)

-- 새 계정에 캐릭터 하나를 만든다(서버 world.luau Chars "create"와 같은 차례: 만들기 전에 next == 1인지 본다) → 계정 · 그 캐릭터의 번호 · 병아리가 됐나
local function create(acct, name, class)
	local fresh = acct.next == 1
	local h = Hero.new(1, class or "riven")
	local c = Account.add(acct, name, class or "riven", Hero.pack(h), 0)
	local got = Chick.made(acct, fresh, c.id, T0)
	return c.id, got, h
end

-- ---- ① 자료 ----
do
	expect(CK.grad == 100, "졸업 Lv.100")
	local prev = 0
	for _, r in CK.levels do
		expect(r.lv > prev, "성장 보상의 레벨이 차례대로 " .. r.lv)
		prev = r.lv
		for _, g in r.give do
			expect(g.k ~= "item" or (g.id ~= "bm_exp" and g.id ~= "bm_drop" and g.id ~= "yunseul"), ("Lv.%d: 경매장에 오르는 쿠폰 · 윤슬은 넣지 않는다(공짜 보상 = 교환 불가 — 사용자 11-25)"):format(r.lv))
			local icon = Winter.partIcon(g)
			expect(g.k == "gear" or g.k == "title" or (icon ~= nil and KIT.parts.pics.icons[icon] ~= nil), ("Lv.%d: 보상의 그림이 UI 키트에 있다(%s)"):format(r.lv, tostring(icon)))
		end
	end
	eq(#CK.levels, 13, "성장 보상 열세 칸")
	eq(CK.attend.days, 7, "출석 일곱 칸")
	local pet = nil
	for _, q in RIDE.pets do
		if q.id == CK.pet then
			pet = q
		end
	end
	expect(pet ~= nil and pet.free == "chick", "펫 「아기 병아리」가 있다(팔지 않는다 — free chick)")
	local CH = req("ReplicatedStorage/shared/lune/data/chars.generated").chars[CK.pet]
	expect(CH ~= nil and (CH.size or 1) <= 0.45, "펫의 크기 = 다른 이벤트 펫처럼 작게(영웅보다 작게 — 시험 64가 키를 본다)")
	expect(Cash.NTAG[CK.ntag] ~= nil, "이름표 「병아리 이름표」가 있다")
	expect(KIT.parts.pics.icons["ride_" .. CK.pet] ~= nil and KIT.parts.icons.icons["ride_" .. CK.pet] ~= nil, "펫의 아이콘(18 · 24)이 UI 키트에")
	for _, t in CK.titles do
		expect(Titles.def(t.id) ~= nil, "칭호가 칭호 목록에 " .. t.id)
	end
	local e = EventTab.find("chick")
	expect(e ~= nil and e.personal == true and e.win == "chick", "이벤트 창의 배너(그 계정의 것)")
	-- 버닝과 같은 레벨의 장비 칸은 별도 같게(달빛 버닝의 줄)
	for _, r in CK.levels do
		for _, g in r.give do
			if g.k == "gear" then
				local want = if g.stage <= 20 then 3 elseif g.stage <= 50 then 5 elseif g.stage <= 90 then 7 else 10
				eq(g.star, want, ("Lv.%d 장비의 별 = 달빛 버닝과 같은 줄"):format(r.lv))
			end
		end
	end
end

-- ---- ② 누가 ----
do
	local acct = Account.new()
	local a, got = create(acct, "병아리하나")
	expect(got and Chick.isChick(acct, a), "캐릭터를 한 번도 만들지 않은 계정의 첫 캐릭터 = 병아리")
	local b, got2 = create(acct, "둘째")
	expect(not got2 and not Chick.isChick(acct, b), "둘째 캐릭터는 병아리가 아니다")
	-- 지우면 다음 캐릭터가 이어받는다(받은 것은 그대로)
	acct.ck.got[5] = true
	Chick.deleted(acct, a)
	Account.remove(acct, a)
	expect(acct.ck.id == false, "졸업 전에 병아리를 지우면 자리가 빈다")
	local c, got3 = create(acct, "셋째")
	expect(got3 and Chick.isChick(acct, c), "다음에 만든 캐릭터가 병아리를 이어받는다")
	expect(acct.ck.got[5] == true, "받은 보상은 받은 것으로 남는다(다시 받지 못한다)")
	-- 졸업한 병아리를 지우면 그대로(다시 생기지 않는다)
	acct.ck.gd = true
	Chick.deleted(acct, c)
	expect(acct.ck.id == c, "졸업한 병아리를 지워도 자리가 비지 않는다")
	-- 이미 캐릭터가 있던 계정(이 기능 전의 저장) = 받지 않는다
	local old = Account.new()
	Account.add(old, "옛캐릭터", "riven", Hero.pack(Hero.new(1, "riven")), 0)
	local saved = Account.pack(old)
	saved.ck = nil -- (그 전의 저장에는 칸이 없다)
	local back = Account.unpack(saved)
	local d, got4 = create(back, "새캐릭터")
	expect(back.ck == false and not got4 and not Chick.isChick(back, d), "이미 캐릭터가 있던 계정은 새 캐릭터를 만들어도 받지 않는다")
	-- 모든 캐릭터를 지운 계정도 받지 않는다(next가 1이 아니다)
	local gone = Account.new()
	local x = create(gone, "곧지움")
	gone.ck = false
	Account.remove(gone, x)
	local _, got5 = create(gone, "다시")
	expect(not got5, "캐릭터를 지운 적이 있는 계정 = 처음이 아니다")
end

-- ---- ③ 경험치 덤 ----
do
	eq(Chick.xpPct(1), 100, "Lv.1 +100%")
	eq(Chick.xpPct(29), 100, "Lv.29 +100%")
	eq(Chick.xpPct(30), 50, "Lv.30 +50%")
	eq(Chick.xpPct(69), 50, "Lv.69 +50%")
	eq(Chick.xpPct(70), 20, "Lv.70 +20%")
	eq(Chick.xpPct(99), 20, "Lv.99 +20%")
	eq(Chick.xpPct(100), 0, "Lv.100 졸업 = 덤 없음")
	local acct = Account.new()
	local a, _, h = create(acct, "경험치")
	Chick.apply(acct, h, a)
	expect(h.ckXp == 1, "병아리 캐릭터에게 h.ckXp = 1.0")
	expect(math.abs(Cash.expMul(h) - 2) < 1e-9, "사냥 경험치 배율 2배(덤 +100%)")
	local b, _, h2 = create(acct, "남")
	Chick.apply(acct, h2, b)
	expect(h2.ckXp == nil, "다른 캐릭터에게는 덤이 없다")
	h.level = 100
	local gd, now = Chick.apply(acct, h, a)
	expect(gd and now and acct.ck.gd and h.ckXp == nil, "Lv.100 = 졸업 · 덤이 끝난다")
	local _, again = Chick.apply(acct, h, a)
	expect(not again, "졸업은 한 번만 「막」 된다")
	h.level = 50
	Chick.apply(acct, h, a)
	expect(h.ckXp == nil, "졸업 뒤에는 레벨이 낮아도 덤이 없다")
end

-- ---- ④ 출석 ----
do
	local acct = Account.new()
	create(acct, "출석")
	expect(Chick.tick(acct, T0), "첫날 한 칸")
	expect(not Chick.tick(acct, T0 + 3600), "같은 날은 한 번")
	eq(acct.ck.an, 1, "칸 1")
	expect(Chick.tick(acct, T0 + 5 * DAY), "며칠 건너뛰고 와도 다음 칸(이어서 오지 않아도 된다)")
	eq(acct.ck.an, 2, "칸 2")
	for k = 3, 9 do
		Chick.tick(acct, T0 + (k + 10) * DAY)
	end
	eq(acct.ck.an, 7, "일곱 칸에서 멈춘다")
	-- 한국 시간의 자정에 바뀐다
	local acct2 = Account.new()
	create(acct2, "자정")
	local midnight = (Chick.dayOf(T0) + 1) * DAY - 9 * 3600 -- 다음 날 0시(한국 시간)
	Chick.tick(acct2, midnight - 1)
	expect(Chick.tick(acct2, midnight), "한국 시간 0시에 다음 날")
end

-- ---- ⑤ 받기 ----
do
	local acct = Account.new()
	local a, _, h = create(acct, "받기")
	local b = create(acct, "남")
	local n, why = Chick.takeLevel(acct, h, a, 5)
	expect(n == 0 and why == "low", "Lv.1은 Lv.5 칸을 받지 못한다")
	h.level = 12
	n, why = Chick.takeLevel(acct, h, b, 5)
	expect(n == 0 and why == "not", "병아리가 아닌 캐릭터로는 받지 못한다")
	n, why = Chick.takeLevel(acct, h, a, 7)
	expect(n == 0 and why == "bad", "없는 칸")
	eq(Chick.levelReady(acct, a, 12), 2, "Lv.12 = Lv.5 · 10 두 칸")
	n = Chick.takeLevel(acct, h, a, 10)
	eq(n, 1, "Lv.10 칸을 받았다")
	expect(acct.bm.pets[CK.pet] == true, "펫 「아기 병아리」가 계정에")
	local gears, bound = 0, 0
	for _, it in h.gear do
		if type(it) == "table" and it.star == 3 then
			gears += 1
			if Items.bound(it) then
				bound += 1
			end
		end
	end
	expect(gears >= 5 and bound == gears, ("장비 한 벌(별 3 · 교환 불가) %d / %d"):format(bound, gears))
	n, why = Chick.takeLevel(acct, h, a, 10)
	expect(n == 0 and why == "had", "같은 칸은 한 번")
	-- 출석
	n, why = Chick.takeAtt(acct, h, 1)
	expect(n == 0 and why == "wait", "들어온 날이 없으면 출석 칸을 받지 못한다")
	acct.ck.an = 7
	for k = 1, 7 do
		n = Chick.takeAtt(acct, h, k)
		eq(n, 1, ("출석 %d칸을 받았다"):format(k))
	end
	expect(acct.bm.ntags[CK.ntag] == true, "7일째 = 이름표 「병아리 이름표」가 계정에")
	expect(Titles.has(h, CK.attTitle), "7일째 = 칭호 「부지런한 병아리」")
	eq(Chick.attReady(acct), 0, "다 받았다")
	-- 다 받으면 배너가 사라진다
	expect(Chick.shown(acct), "성장 보상이 남았으면 배너가 있다")
	h.level = 100
	for _, r in CK.levels do
		Chick.takeLevel(acct, h, a, r.lv)
		-- (가방이 차면 비운다 — 장비 열두 벌)
		for i = 1, #h.gear do
			h.gear[i] = false
		end
	end
	expect(Chick.allDone(acct) and not Chick.shown(acct), "모두 받으면 배너가 사라진다")
	expect(Titles.has(h, CK.title), "Lv.100 = 칭호 「다 자란 병아리」")
end

-- ---- ⑥ 저장 ----
do
	local acct = Account.new()
	local a = create(acct, "저장")
	acct.ck.got[5], acct.ck.got[10] = true, true
	acct.ck.an, acct.ck.ad, acct.ck.ag[1] = 3, 20000, true
	acct.ck.told = true
	local back = Account.unpack(Account.pack(acct))
	expect(typeof(back.ck) == "table" and back.ck.id == a, "병아리 캐릭터의 번호가 남는다")
	expect(back.ck.got[5] and back.ck.got[10] and not back.ck.got[15], "받은 성장 보상")
	expect(back.ck.an == 3 and back.ck.ad == 20000 and back.ck.ag[1] and not back.ck.ag[2], "출석 칸 · 받은 칸")
	expect(back.ck.told == true and back.ck.gd == false, "알림 · 졸업")
	acct.ck.id = false
	local back2 = Account.unpack(Account.pack(acct))
	expect(back2.ck ~= false and back2.ck.id == false, "지워서 빈 자리도 남는다")
	expect(Account.unpack(Account.pack(Account.new())).ck == false, "받지 않는 계정 = false")
end

-- ---- ⑦ 창 ----
local texts, buttons, boxes, groups, pics, hits = {}, {}, {}, {}, {}, {}
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1 }
	function f:Destroy()
		f.gone = true
	end
	return f
end
local function alive(f)
	while f do
		if f.gone then
			return false
		end
		f = f.parent
	end
	return true
end
local COLOR = setmetatable({}, { __index = function(_, k) return k end })
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	M = { small = 10, smallLine = 14, body = 12, button = 26 },
	measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
	text = function(parent, value, x, y, width, opts)
		local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
		function it.set(_, v) it.value = v end
		function it.color(_, c) it.tint = c end
		function it.show(_, on) it.shown = on end
		table.insert(texts, it)
		return it
	end,
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group")
		f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
		table.insert(groups, f)
		return f
	end,
	box = function(parent, x, y, w, h, color)
		local f = frame("Box")
		f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
		table.insert(boxes, f)
		return f
	end,
	hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
	pic = function(parent, name, x, y)
		local p = { parent = parent, name = name, x = x, y = y }
		table.insert(pics, p)
		return p
	end,
	smallIcon = function(parent, name, x, y)
		local p = { parent = parent, name = name, x = x, y = y, small = true }
		table.insert(pics, p)
		return p
	end,
	hit = function(parent)
		local hh = { parent = parent }
		hh.Activated = { Connect = function(_, fn) hh.fn = fn; parent.press = fn end }
		table.insert(hits, hh)
		return hh
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
		function b.setEnabled(_, on) b.enabled = on end
		table.insert(buttons, b)
		return b
	end,
})
local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
local sprites = {}
MOCK("Client/lune/stage", { uiScale = 2, scale = 5, ratio = 2, onResize = function() end })
MOCK("Client/lune/sprite", {
	has = function(id) return CHARS_ALL.chars[id] ~= nil end,
	new = function(parent, id)
		local sp = { char = CHARS_ALL.chars[id], label = { Parent = true }, who = id, frames = 0, parent = parent }
		function sp.set() sp.frames += 1 end
		function sp.destroy() sp.gone = true end
		table.insert(sprites, sp)
		return sp
	end,
	frameAt = function() return 1 end,
	sizeOn = function(s) return s end,
})
local bound = {}
SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
local function fits(tag)
	for _, it in texts do
		if type(it.value) == "string" and it.value ~= "" and alive(it.parent) then
			local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
			local lines = it.opts.lines or 1
			if lines == 1 then
				local wd = pixelText.Measure(it.value, font)
				if wd > it.width and font == "body" and Lang.code ~= "ko" then
					wd = pixelText.Measure(it.value, "small")
				end
				expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, it.width))
			else
				local wrapped = pixelText.Wrap(it.value, it.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
			end
			expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
		end
	end
end
local function named(prefix)
	local out = {}
	for _, b in boxes do
		if type(b.Name) == "string" and string.sub(b.Name, 1, #prefix) == prefix and alive(b) then
			out[b.Name] = b
		end
	end
	return out
end
do
	local CW = req("Client/lune/ui/chickWindow")
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local acct = Account.new()
		local a, _, h = create(acct, "Chicky")
		create(acct, "Second") -- (영문 이름 — 캐릭터 이름은 번역하지 않는다)
		h.level = 12
		acct.ck.an = 2
		local sent = {}
		local me = { level = 12, ck = { an = 2 } }
		local ctx = {
			me = function() return me end,
			chick = function() return Chick.view(acct, a, h.level, T0) end,
			chickDo = function(action, x)
				table.insert(sent, { action, x })
				local n = if action == "take" then Chick.takeLevel(acct, h, a, x) else Chick.takeAtt(acct, h, x)
				return { ok = n > 0, msg = if n > 0 then "ok" else "no" }
			end,
		}
		table.clear(texts)
		table.clear(boxes)
		table.clear(groups)
		table.clear(pics)
		table.clear(hits)
		table.clear(sprites)
		CW.sel = nil
		local w, hh = CW.size()
		expect(w + 36 <= 768 and hh + 44 + 20 <= 432, ("%s: 스마트폰의 화면 틀에 들어간다(%d x %d)"):format(code, w, hh))
		local view = CW.build(frame("Body"), ctx, w, hh)
		fits(code .. " 창")
		local road, att = named("Road_"), named("Att_")
		local nr, na = 0, 0
		for _ in road do
			nr += 1
		end
		for _ in att do
			na += 1
		end
		eq(nr, 13, code .. ": 성장 보상 마디 열셋")
		eq(na, 7, code .. ": 출석 칸 일곱")
		for _, b in road do
			expect(b.x >= 0 and b.x + b.w <= w, code .. ": 마디가 창 안에 " .. b.Name)
		end
		for _, b in att do
			expect(b.x >= 0 and b.x + b.w <= w and b.y + b.h <= hh, code .. ": 출석 칸이 창 안에 " .. b.Name)
		end
		-- 띠의 펫 · 경험치 줄
		expect(#sprites >= 1, code .. ": 띠에 병아리가 선다")
		local xpShown = false
		for _, it in texts do
			if it.value == Format.fill(Chick.WORDS.xpLine, { n = 100, lv = 29 }) then
				xpShown = true
			end
		end
		expect(xpShown, code .. ": 띠에 「사냥 경험치 +100% · Lv.29까지」")
		-- 받을 수 있는 마디(Lv.5 · 10)를 누르면 그 칸을 받는다
		expect(road.Road_10 and road.Road_10.press, code .. ": Lv.10 마디를 누를 수 있다")
		road.Road_10.press()
		expect(#sent == 1 and sent[1][1] == "take" and sent[1][2] == 10, code .. ": Lv.10 마디 = take 10")
		-- 받지 못하는 마디는 아래 칸에 그 보상의 글만
		road.Road_50.press()
		eq(#sent, 1, code .. ": Lv.50 마디는 보내지 않는다")
		local det = false
		for _, it in texts do
			if it.value == Format.fill(Chick.WORDS.at, { n = 50 }) and alive(it.parent) then
				det = true
			end
		end
		expect(det, code .. ": 아래 칸 = 「Lv.50」의 보상")
		-- 출석 칸
		att = named("Att_")
		att.Att_1.press()
		expect(sent[#sent][1] == "att" and sent[#sent][2] == 1, code .. ": 출석 1칸 = att 1")
		att = named("Att_")
		att.Att_5.press()
		expect(sent[#sent][2] ~= 5, code .. ": 아직인 출석 칸은 보내지 않는다")
		fits(code .. " 누른 뒤")
		-- 내 상태가 같으면 다시 짓지 않는다
		local nb = #boxes
		for _ = 1, 20 do
			view.refresh(me)
		end
		eq(#boxes, nb, code .. ": 바뀐 것이 없으면 다시 짓지 않는다")
		-- 병아리가 아닌 캐릭터로 연 창
		local ctx2 = { chick = function() return Chick.view(acct, a + 1, 30, T0) end }
		table.clear(texts)
		CW.build(frame("Body2"), ctx2, w, hh)
		fits(code .. " 다른 캐릭터")
		view.destroy()
		expect(bound.LuneChickWindow == nil, code .. ": 창을 닫으면 장마다의 일이 멈춘다")
	end
end

-- ---- ⑧ 이벤트 창의 배너(그 계정의 것) ----
do
	local EW = req("Client/lune/ui/eventWindow")
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		EventTab.clock = function() return Winter.at({ 2027, 3, 3 }) + 3600 end -- (겨울 배너가 없는 날)
		EventTab.mine.chick = nil
		eq(#EventTab.list(), 0, code .. ": 받지 않는 계정 = 배너 없음")
		local CWD = Chick.WORDS
		EventTab.mine.chick = { text = Format.fill(CWD.bannerState, { lv = 12, max = 100 }),
			lines = { Format.fill(CWD.xpLine, { n = 100, lv = 29 }), Format.fill(CWD.lvGift, { lv = 10, what = Winter.partText({ k = "pet", id = CK.pet }) }) } }
		local list = EventTab.list()
		expect(#list == 1 and list[1].def.id == "chick", code .. ": 병아리 지원의 배너")
		table.clear(texts)
		table.clear(groups)
		table.clear(sprites)
		local opened = nil
		local w, h = EW.size()
		EW.build(frame("Body"), { eventOpen = function(e) opened = e end, eventReady = function(id) return id == "chick" end }, w, h)
		fits(code .. " 배너")
		local banner = nil
		for _, g in groups do
			if g.Name == "Banner_chick" and alive(g) then
				banner = g
			end
		end
		expect(banner ~= nil, code .. ": 배너가 지어진다")
		local S = WN.tab.layout
		for _, it in texts do
			if it.parent == banner then
				expect(it.y + 10 <= S.h - S.ground, ("%s: 배너의 글이 풀밭 위에 「%s」"):format(code, Lang.t(it.value)))
			end
		end
		expect(#sprites >= 1, code .. ": 배너에 병아리가 선다")
		banner.press()
		expect(opened ~= nil and opened.win == "chick", code .. ": 누르면 병아리 지원 창")
		EventTab.mine.chick = nil
	end
	EventTab.clock = os.time
end
if not LANG_SWEEP then
	pixelText.SetTranslator(nil)
end
Lang.set("ko")
