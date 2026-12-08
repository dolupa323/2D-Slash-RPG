-- 루돌프 레이싱의 화면(2026-12-08 S680 — client/lune/raceView.luau): 진짜 Ui · Stage의 모양대로(없는 칸을 읽거나 쓰면 오류) 짓고,
--  서버의 알림(RaceEv)을 한 판의 차례대로 받아 본다 — 기다리는 띠 → 방에 들어섬 → 3 · 2 · 1 → 출발 → 등수 → 아이템 → 빙판 · 눈덩이 → 마지막 바퀴 → 골인 → 결과판 → 돌아감.
--  한국어 · 영문 둘 다: 모든 글이 칸에 든다(가장 긴 이름 — 한글 6자 · 영문 12자) · 영문 화면에 한글이 없다.
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local pixelText = req("Client/ui/pixelText")
local Lang = req("ReplicatedStorage/shared/lune/lang")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
pixelText.Register("title", KIT.font.title, {})
local D = Race.DATA
local W = D.words

-- ---------- 엄격한 가짜(진짜에 없는 칸 = 오류) ----------
local function strict(t, what)
	return setmetatable(t, {
		__index = function(_, k)
			error(what .. "에 없는 칸을 읽었다: " .. tostring(k), 2)
		end,
	})
end
local PROPS = { Name = true, Visible = true, ZIndex = true, Position = true, Size = true, Rotation = true, BackgroundColor3 = true, BackgroundTransparency = true, ImageRectOffset = true, ImageRectSize = true, ClipsDescendants = true }
local all = {}
local function inst(kind, name, parent)
	local raw = { Name = name, Visible = true, ZIndex = 1, Rotation = 0, BackgroundTransparency = 0, gone = false, parent = parent, kind = kind }
	local f = setmetatable({}, {
		__index = function(_, k)
			if k == "Destroy" then
				return function()
					raw.gone = true
				end
			end
			if rawget(raw, k) ~= nil or PROPS[k] then
				return raw[k]
			end
			error(kind .. "에 없는 칸을 읽었다: " .. tostring(k), 2)
		end,
		__newindex = function(_, k, v)
			if not PROPS[k] then
				error(kind .. "에 없는 칸을 썼다: " .. tostring(k), 2)
			end
			raw[k] = v
		end,
	})
	all[f] = raw
	return f
end
local function gone(f)
	local r = all[f]
	while r do
		if r.gone then
			return true
		end
		r = r.parent and all[r.parent]
	end
	return false
end
local function shown(f)
	local r = all[f]
	while r do
		if r.gone or r.Visible == false then
			return false
		end
		r = r.parent and all[r.parent]
	end
	return true
end

local texts, buttons, placed = {}, {}, {}
local COLOR = {}
for k in KIT.ui.colors do
	COLOR[k] = "C." .. k
end
MOCK("Client/lune/ui/ui", strict({
	COLOR = strict(COLOR, "Ui.COLOR"),
	M = strict({ small = 10, smallLine = 14, body = 12, button = 26 }, "Ui.M"),
	measure = function(text, font)
		return (pixelText.Measure(text, font or "small"))
	end,
	text = function(parent, value, x, y, width, opts)
		local it = { label = {}, x = x, y = y, width = width, align = (opts or {}).align or "left" }
		local meta = { parent = parent, value = value, opts = opts or {}, on = true }
		function it.set(_, v)
			assert(type(v) == "string", "Ui.text:set에 글이 아닌 것: " .. tostring(v))
			meta.value = v
		end
		function it.color(_, c)
			meta.tint = c
		end
		function it.move(_, nx, ny)
			it.x, it.y = nx, ny
		end
		function it.show(_, on)
			meta.on = on
		end
		function it.size()
			return width, 10
		end
		function it.destroy() end
		table.insert(texts, meta)
		meta.item = it
		return strict(it, "Ui.text")
	end,
	box = function(parent, x, y, w, h, color, alpha)
		local f = inst("Frame", "Box", parent)
		f.BackgroundColor3 = color
		return f
	end,
	group = function(parent, x, y, w, h, name)
		return inst("Frame", name or "Group", parent)
	end,
	panel = function(parent, x, y, w, h)
		return inst("Frame", "Panel", parent)
	end,
	part = function(parent, name, x, y, w, h)
		local f = inst("ImageLabel", name, parent)
		f.Size = UDim2.fromOffset(w, h)
		return f
	end,
	hit = function(parent)
		local h = { fns = {} }
		h.Activated = { Connect = function(_, fn) table.insert(h.fns, fn) end }
		return h
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = inst("Frame", "Button", parent), enabled = true, main = (opts or {}).main == true, hot = false }
		local meta = { text = text, w = w, click = onClick, opts = opts or {}, item = b }
		function b.setEnabled(_, on)
			b.enabled = on
		end
		function b.setText(_, v)
			meta.text = v
		end
		function b.setMain(_, on)
			b.main = on
		end
		table.insert(buttons, meta)
		return strict(b, "Ui.button")
	end,
}, "Ui"))
MOCK("Client/lune/stage", strict({
	REF_W = 960,
	REF_H = 540,
	place = function(parent, name, at, x, y, w, h)
		local f = inst("Frame", name, parent)
		placed[name] = { f = f, at = at, x = x, y = y, w = w, h = h }
		return f
	end,
	group = function(parent, name, z)
		return inst("Frame", name, parent)
	end,
	image = function(parent, name, image, w, h)
		local f = inst("ImageLabel", name, parent)
		return f
	end,
}, "Stage"))

-- 그림(Sprite): 게임의 캐릭터 판(chars.generated)에 실린 그림만 · 진짜와 같은 칸(who · char · label · set · destroy)
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local sprites = {}
MOCK("Client/lune/sprite", strict({
	has = function(who)
		return CHARS.chars[who] ~= nil
	end,
	new = function(parent, who, z)
		local char = CHARS.chars[who]
		assert(char, "없는 캐릭터 " .. tostring(who))
		local sp = { who = who, char = char, label = inst("ImageLabel", who, parent), at = nil }
		function sp.set(self, clip, frame, x, y, dir, scale)
			local c = char.clips[clip]
			assert(c and c.frames[frame], ("%s: 없는 장 %s %s"):format(who, tostring(clip), tostring(frame)))
			sp.at = { x = x, y = y }
			sp.label.Visible = true
		end
		function sp.destroy()
			all[sp.label].gone = true
		end
		table.insert(sprites, sp)
		return strict(sp, "Sprite")
	end,
}, "Sprite"))
local function spritesNamed(who)
	local out = {}
	for _, sp in sprites do
		if sp.who == who and not gone(sp.label) then
			table.insert(out, sp)
		end
	end
	return out
end

local RV = req("Client/lune/raceView")
local T = 0
RV.clock = function()
	return T
end
local function textOf(item)
	for _, m in texts do
		if m.item == item then
			return m.value
		end
	end
	return nil
end
local function has(text, part)
	return type(text) == "string" and string.find(text, part, 1, true) ~= nil
end
local function buttonNamed(word)
	for _, b in buttons do
		if b.text == word then
			return b
		end
	end
	return nil
end

local LONG = { ko = "가나다라마바", en = "WWWWWWWWWWWW" } -- 가장 긴 캐릭터 이름(names: 한글 2칸 · 영문 1칸 · 12칸까지)
for _, code in { "ko", "en" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	table.clear(texts)
	table.clear(buttons)
	table.clear(placed)
	table.clear(sprites)
	T = 100
	local calls, finals, notes = {}, {}, {}
	local answer = {} :: any
	local root = inst("Frame", "Root", nil)
	RV.init(root, {
		invoke = function(action, a)
			table.insert(calls, action)
			return answer[action]
		end,
		keyText = function()
			return "Z"
		end,
		touch = function()
			return false
		end,
		note = function(text)
			table.insert(notes, text)
		end,
		final = function(on)
			table.insert(finals, on)
		end,
	})
	for _, name in { "RaceTop", "RaceItem", "RaceRank", "RaceMsg", "RaceResult", "RaceQueue" } do
		local p = placed[name]
		expect(p ~= nil and p.f.Visible == false, code .. ": 화면 틀 " .. name .. "(처음엔 숨김)")
		if p then
			expect(p.x >= 0 and p.x + p.w <= 960 and p.y >= 0 and p.y + p.h <= 540, ("%s: %s가 화면(960x540) 안(%d,%d %dx%d)"):format(code, name, p.x, p.y, p.w, p.h))
		end
	end
	for k, id in D.art.item do
		local list = spritesNamed(id)
		expect(#list == 1 and list[1].label.Visible == false, code .. ": 아이템 칸의 그림 " .. id .. "(" .. k .. ") — 하나 · 처음엔 숨김")
	end
	-- 글이 칸에 든다(보이는 것만) · 영문 화면에 한글이 없다
	local function fits(tag)
		for _, it in texts do
			local item = it.item
			if type(it.value) == "string" and it.value ~= "" and it.on and shown(it.parent) then
				local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
				local lines = it.opts.lines or 1
				local wrapped = pixelText.Wrap(it.value, item.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
				if lines == 1 then
					expect(pixelText.Measure(it.value, font) <= item.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), pixelText.Measure(it.value, font), item.width))
				end
				expect(not (code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
			end
		end
		for _, b in buttons do
			if shown(b.item.frame) then
				local font = if (b.opts.h or 26) >= 26 then "body" else "small"
				expect(pixelText.Measure(b.text, font) <= b.w - 6, ("%s: 단추의 글이 든다 「%s」"):format(tag, Lang.t(b.text)))
			end
		end
	end

	-- ① 줄에 섰다(마을): 위 가운데의 띠 · 「기다리는 사람 3/8 · 출발까지 12초」 · 「그만」
	RV.on("queue", { n = 3, max = 8, left = 12, at = 1 })
	RV.update(0.016, nil, 1)
	expect(placed.RaceQueue.f.Visible, code .. ": 기다리는 띠가 보인다")
	local qText = nil
	for _, m in texts do
		if m.parent == placed.RaceQueue.f and m.value ~= W.name then
			qText = m.value
		end
	end
	expect(has(qText, "3/8") and has(qText, "12"), code .. ": 기다리는 사람 3/8 · 출발까지 12초 — " .. tostring(qText))
	fits(code .. " 줄")
	T += 5
	RV.update(0.016, nil, 1)
	for _, m in texts do
		if m.parent == placed.RaceQueue.f and m.value ~= W.name then
			qText = m.value
		end
	end
	expect(has(qText, "7"), code .. ": 초가 줄어든다(12 → 7) — " .. tostring(qText))
	local cancel = buttonNamed(W.cancel)
	expect(cancel ~= nil, code .. ": 띠의 「그만」")
	cancel.click()
	eq(calls[#calls], "cancel", code .. ": 「그만」 = 서버에 cancel")
	RV.update(0.016, nil, 1)
	expect(not placed.RaceQueue.f.Visible, code .. ": 그만두면 띠가 사라진다")

	-- ② 레이스의 방에 들어섬(장면) → 서버의 start: 체크포인트 다섯 · 선물 상자 · 얼음길 · 위의 판 · 등수 목록
	local scene = SCENES.scenes.xm_race
	expect(scene ~= nil and scene.race, "레이스 코스 맵(xm_race)이 있고 race 표시")
	local view = { world = inst("Frame", "World", nil), camLead = 0 }
	local key = "xm_race#1"
	RV.enter(view, key, scene)
	expect(not RV.active(), code .. ": start 전에는 레이스가 아니다")
	RV.on("queue", { n = 2, max = 8, left = 3, at = 1 })
	RV.on("start", { id = 1, key = key, me = 11, racers = { { uid = 11, name = LONG[code], cls = "axion", gx = 216 }, { uid = 12, name = if code == "en" then "Starlit" else "별빛", cls = "riven", gx = 196 }, { uid = 13, name = "Moon", cls = "mooni", gx = 176 } } })
	expect(RV.active(), code .. ": start 뒤 = 레이스의 방 안")
	eq(placed.RaceRank.f.Size.Y.Offset, D.hud.rank.pad * 2 + 3 * D.hud.rank.row, code .. ": 등수 목록의 높이 = 세 명")
	expect(RV.queue == nil, code .. ": 출발하면 기다리는 줄이 풀린다")
	expect(placed.RaceTop.f.Visible and placed.RaceItem.f.Visible and placed.RaceRank.f.Visible, code .. ": 위의 판 · 아이템 칸 · 등수 목록이 보인다")
	RV.update(0.016, { x = 216, y = 176, vx = 0 }, 1)
	expect(not placed.RaceQueue.f.Visible, code .. ": 방 안에서는 기다리는 띠가 없다")
	local gates, pads = 0, 0
	for f, r in all do
		if not r.gone and r.parent and gone(f) == false then
			if string.sub(r.Name or "", 1, 4) == "Gate" then
				gates += 1
			elseif string.match(r.Name or "", "^Pad%d") then
				pads += 1
			end
		end
	end
	eq(gates, 1, code .. ": Start = 코스 맵의 소품(화환 아치 " .. D.marks.start .. ")")
	for i = 1, 4 do
		local fl = spritesNamed(D.art.cp[i])
		expect(#fl == 1 and fl[1].at and fl[1].at.x == D.cps[i + 1].x, ("%s: 체크포인트 %d = 숫자 깃발 그림(%s) · 그 자리(x %d)"):format(code, i, D.art.cp[i], D.cps[i + 1].x))
	end
	local boxSp = spritesNamed(D.art.box)
	eq(#boxSp, #D.boxes, code .. ": 선물 상자 그림 " .. #D.boxes .. "개")
	eq(pads, #D.pads, code .. ": 얼음길 " .. #D.pads .. "개")
	fits(code .. " 불러오는 중")

	-- ③ 3 · 2 · 1 — 출발 전에는 서 있는다(뛰기는 된다)
	RV.on("count", { go = 3 })
	RV.update(0.016, { x = 216, y = 176, vx = 0 }, 1)
	local msg = nil
	for _, m in texts do
		if m.parent == placed.RaceMsg.f and m.opts.font == "title" and m.value ~= "" then
			msg = m.value
		end
	end
	eq(msg, "3", code .. ": 가운데 큰 글 3")
	local inp = RV.input({ mx = 1, jump = true, speed = 1 }, { x = 216, y = 176 })
	expect(inp.mx == 0 and inp.jump == true, code .. ": 출발 전 = 서 있는다(뛰기는 된다)")
	T += 3.1
	RV.update(0.016, { x = 216, y = 176, vx = 0 }, 1)
	for _, m in texts do
		if m.parent == placed.RaceMsg.f and m.opts.font == "title" and m.value ~= "" then
			msg = m.value
		end
	end
	eq(msg, W.go, code .. ": 출발!")
	inp = RV.input({ mx = 1, jump = false, speed = 1 }, { x = 300, y = 176 })
	expect(inp.mx == 1 and math.abs(inp.speed - Race.speedMul(RV.state(), T)) < 1e-6, code .. ": 출발 뒤 = 달린다 · 빠르기 = 레이스의 셈")

	-- ④ 등수(0.5초마다): 나는 2등 · 「2등」 · 「/ 3」 · 「바퀴 1/3」 · 「다음 1」 · 등수 목록에 이름
	RV.on("st", { list = { { uid = 12, k = 1, place = 1 }, { uid = 11, k = 0, place = 2 }, { uid = 13, k = 0, place = 3 } } })
	RV.update(0.016, { x = 400, y = 176, vx = 120 }, 1)
	local top = {}
	for _, m in texts do
		if m.parent == placed.RaceTop.f then
			table.insert(top, m.value)
		end
	end
	local topLine = table.concat(top, " | ")
	expect(has(topLine, "/ 3") and has(topLine, "1/3"), code .. ": 위의 판 — " .. topLine)
	local rankNames = {}
	for _, m in texts do
		if m.parent == placed.RaceRank.f and m.on and m.value ~= "" then
			table.insert(rankNames, m.value)
		end
	end
	expect(has(table.concat(rankNames, "|"), LONG[code]) and has(table.concat(rankNames, "|"), if code == "en" then "Starlit" else "별빛"), code .. ": 등수 목록에 이름 — " .. table.concat(rankNames, "|"))
	expect(view.camLead > 0, code .. ": 카메라가 달리는 쪽(오른쪽)으로 앞당겨진다")
	fits(code .. " 달리는 중")

	-- ⑤ 선물 상자 → 눈덩이: 아이템 칸 「눈덩이」 · 「Z 쓰기」 → 쓴다(서버에 use) → 칸이 빈다
	RV.on("me", { k = "box", item = "snowball" })
	RV.on("box", { i = 1, back = 4 })
	RV.update(0.016, { x = 400, y = 176, vx = 120 }, 1)
	expect(RV.hasItem(), code .. ": 아이템을 들었다")
	local itemLine = {}
	for _, m in texts do
		if m.parent == placed.RaceItem.f then
			table.insert(itemLine, m.value)
		end
	end
	expect(has(table.concat(itemLine, "|"), W.snowball) and has(table.concat(itemLine, "|"), "Z"), code .. ": 아이템 칸 — " .. table.concat(itemLine, "|"))
	for k, id in D.art.item do
		local pic = spritesNamed(id)[1]
		expect(pic and pic.label.Visible == (k == "snowball"), code .. ": 아이템 칸에는 든 것(눈덩이)의 그림만 — " .. k)
	end
	fits(code .. " 아이템")
	answer.use = { ok = true, k = "snowball" }
	RV.use(1)
	eq(calls[#calls], "use", code .. ": 쓰기 = 서버에 use")
	expect(not RV.hasItem(), code .. ": 쓰면 칸이 빈다")
	RV.update(0.016, { x = 400, y = 176, vx = 120 }, 1)
	for _, id in D.art.item do
		expect(spritesNamed(id)[1].label.Visible == false, code .. ": 쓰면 아이템 그림이 사라진다 " .. id)
	end
	-- 주운 상자는 back초 뒤 다시 보인다
	local box1 = boxSp[1].label
	expect(box1.Visible == false, code .. ": 주운 상자는 숨는다")
	expect(boxSp[2].label.Visible == true, code .. ": 다른 상자는 그대로")
	T += 4.1
	RV.update(0.016, { x = 400, y = 176, vx = 120 }, 1)
	expect(box1.Visible == true, code .. ": 4초 뒤 상자가 다시")

	-- ⑥ 빙판(남이 깐 것) · 눈덩이에 맞음 → 날아가는 동안은 달리고, 닿은 뒤 멈칫(뛰기도 막힘)
	RV.on("ice", { id = 7, x = 500, y = 176, life = 2 })
	local trapSp = spritesNamed(D.art.trap)
	expect(#trapSp == 1 and trapSp[1].at.x == 500, code .. ": 깔린 빙판(그림)이 맵 위에 — 그 자리")
	local trap = trapSp[1] and trapSp[1].label
	RV.on("throw", { from = 12, to = 11, res = "hit", fly = 0.4, x0 = 600, y0 = 176, x1 = 420, y1 = 176 })
	local ballSp = spritesNamed(D.art.ball)
	expect(#ballSp == 1, code .. ": 날아가는 눈덩이(그림)")
	RV.update(0.016, { x = 420, y = 176, vx = 0 }, 1)
	local midX = ballSp[1] and ballSp[1].at and ballSp[1].at.x
	expect(midX ~= nil and midX <= 600 and midX >= 420, code .. ": 눈덩이가 던진 자리에서 맞을 자리로 날아간다(x " .. tostring(midX) .. ")")
	inp = RV.input({ mx = 1, jump = true, speed = 1 }, { x = 420, y = 176 })
	expect(inp.mx == 1, code .. ": 눈덩이가 날아오는 동안은 달린다")
	T += 0.5
	inp = RV.input({ mx = 1, jump = true, speed = 1 }, { x = 420, y = 176 })
	expect(inp.mx == 0 and inp.jump == false and RV.stunned(), code .. ": 맞은 뒤 멈칫(뛰기도 막힘)")
	T += 2
	RV.update(0.016, { x = 420, y = 176, vx = 0 }, 1)
	expect(gone(trap), code .. ": 빙판은 제 시간이 지나면 걷힌다")
	expect(#spritesNamed(D.art.ball) == 0, code .. ": 날아간 눈덩이는 닿으면 걷힌다")
	inp = RV.input({ mx = 1, jump = true, speed = 1 }, { x = 420, y = 176 })
	expect(inp.mx == 1 and not RV.stunned(), code .. ": 멈칫이 끝나면 다시 달린다")

	-- ⑦ 마지막 바퀴: Start가 Final(체크 무늬) · 하얗게 깜빡임 · 음악 빠르게(final(true))
	for _ = 1, D.laps * Race.CPN do
		RV.on("me", { k = "cp" })
	end
	RV.on("me", { k = "final" })
	eq(finals[#finals], true, code .. ": 마지막 바퀴 = 음악을 빠르게")
	local flashes = 0
	for i = 1, 20 do
		T += 0.05
		if RV.flashing() then
			flashes += 1
		end
	end
	expect(flashes > 0 and flashes < 20, code .. ": 마지막 바퀴에 하얗게 깜빡인다(켜짐 " .. flashes .. "/20)")
	RV.update(0.016, { x = 400, y = 176, vx = 120 }, 1)
	top = {}
	for _, m in texts do
		if m.parent == placed.RaceTop.f then
			table.insert(top, m.value)
		end
	end
	expect(has(table.concat(top, "|"), W.fin), code .. ": 다음 = Final — " .. table.concat(top, "|"))
	local checks = nil
	for f, r in all do
		if r.Name == "Checks" and not gone(f) then
			checks = f
		end
	end
	expect(checks ~= nil and checks.Visible, code .. ": Start 문 위에 체크 무늬")
	fits(code .. " 마지막 바퀴")

	-- ⑧ 골인 1등 → 깜빡임 · 빠른 음악 끝 · 「골인! 1등 · 1:45.20」
	RV.on("fin", { uid = 11, place = 1, time = 105.2, after = 20 })
	eq(finals[#finals], false, code .. ": 골인하면 음악이 제 빠르기로")
	expect(not RV.flashing(), code .. ": 골인 뒤에는 깜빡이지 않는다")
	fits(code .. " 골인")

	-- ⑨ 결과판: 여덟 줄(가장 긴 이름) · 나감 · 완주 못함 · 눈꽃 · 오늘의 판 · 내 최고 기록 · 오늘의 기록 다섯
	local rows = {}
	for i = 1, D.max do
		table.insert(rows, { uid = if i == 1 then 11 else 100 + i, name = LONG[code], place = i, fin = i <= 5, time = if i <= 5 then 100 + i * 3.37 else nil, left = i == 8, coin = if i <= 5 then 150 else 20 })
	end
	rows[1].today, rows[1].best = 3, 10520
	local board = {}
	for i = 1, D.hud.result.board do
		table.insert(board, { name = LONG[code], time = 100 + i * 1.11 })
	end
	RV.on("result", { rows = rows, board = board, daily = 5, close = 20 })
	expect(placed.RaceResult.f.Visible, code .. ": 결과판이 보인다")
	expect(not placed.RaceTop.f.Visible and not placed.RaceRank.f.Visible and not placed.RaceItem.f.Visible, code .. ": 결과판이 뜨면 위의 판 · 등수 목록 · 아이템 칸은 숨는다")
	expect(placed.RaceResult.f.Size.Y.Offset <= placed.RaceResult.h and placed.RaceResult.f.Size.Y.Offset > 200, code .. ": 결과판의 높이 = 줄 수(" .. placed.RaceResult.f.Size.Y.Offset .. ")")
	RV.update(0.016, { x = 400, y = 176, vx = 0 }, 1)
	local resAll = {}
	for _, m in texts do
		if m.parent == placed.RaceResult.f and m.on and m.value ~= "" then
			table.insert(resAll, m.value)
		end
	end
	local resLine = table.concat(resAll, "|")
	expect(has(resLine, "3/5") and has(resLine, "1:45.20") and has(resLine, W.quit) and has(resLine, W.dnf), code .. ": 결과판 — 오늘 3/5판 · 내 최고 기록 · 나감 · 완주 못함")
	fits(code .. " 결과판")
	-- 오늘의 기록이 아직 없으면 「아직 기록이 없다」 한 줄 · 판이 그만큼 짧다 · 이름은 옮기지 않는다(raw)
	local fullH = placed.RaceResult.f.Size.Y.Offset
	RV.on("result", { rows = rows, board = {}, daily = 5, close = 20 })
	local noneShown = false
	for _, m in texts do
		if m.parent == placed.RaceResult.f and m.on and m.value == W.none then
			noneShown = true
		end
	end
	expect(noneShown, code .. ": 오늘의 기록이 없으면 「" .. W.none .. "」")
	expect(placed.RaceResult.f.Size.Y.Offset < fullH, code .. ": 기록이 없으면 결과판이 짧다(" .. placed.RaceResult.f.Size.Y.Offset .. " < " .. fullH .. ")")
	fits(code .. " 결과판(기록 없음)")
	RV.on("result", { rows = rows, board = board, daily = 5, close = 20 })
	local again, out = buttonNamed(W.again), buttonNamed(W.out)
	expect(again ~= nil and out ~= nil, code .. ": 「한 번 더」 · 「나가기」")
	answer.join = { ok = true, msg = W.joined }
	again.click()
	eq(calls[#calls], "join", code .. ": 「한 번 더」 = 다시 줄에 선다")
	expect(not again.item.enabled, code .. ": 한 번 더를 누르면 꺼진다")
	out.click()
	eq(calls[#calls], "out", code .. ": 「나가기」 = 서버에 out")

	-- ⑩ 돌아감(bye) → 화면 틀을 걷는다 · 카메라 제자리 · 다른 장면에 들어서면 맵 위의 것도 걷힌다
	RV.on("bye", {})
	expect(not RV.active() and not placed.RaceTop.f.Visible and not placed.RaceResult.f.Visible, code .. ": 돌아가면 화면 틀이 숨는다")
	eq(view.camLead, 0, code .. ": 카메라 제자리")
	RV.enter({ world = inst("Frame", "World2", nil) }, "town", SCENES.scenes.town)
	expect(checks ~= nil and gone(checks), code .. ": 마을로 가면 맵 위의 레이스 그림이 걷힌다")
	-- (모르는 알림 · 방 밖의 알림은 그냥 넘긴다)
	RV.on("st", { list = {} })
	RV.on("nonsense", "x")
end
pixelText.SetTranslator(nil)
Lang.set("ko")
