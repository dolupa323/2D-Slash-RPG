-- [lune] the guild window's three new tabs "Boss" "Skills" "Grades" (client/lune/ui/guildWarTabs.luau — 2026-11-24 evening) built without a screen.
--  The fake parts have the same shape as the real ones (reading a missing field = an error at once — memory ui-window-build-test).
--   (1) every text and button label fits its box with the REAL dot font, in Korean and in English, for master / manager / member / no-skill grade
--   (2) nothing is drawn outside the tab's area (below the tab line, above the reason line) and rows do not overlap
--   (3) Boss: weekly guild score, joined count, my record, a row per member with grade + record or a dash, "Enter" needs two presses and is off after entering / outside a town,
--       "Guild Ranking" shows this week / last week boards and comes back
--   (4) Skills: points, two skills with level and effect, + and - only for managers (off at 0 / at the top / without points), "Use Guild Skills" off without the right or without points
--   (5) Grades: the master row, a row per grade, permission buttons only for the master (others read text), add / rename / delete with the name field,
--       pick a grade then "Give" on a member; managers can give but not edit; plain members only read
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local D = req("ReplicatedStorage/shared/lune/data/guildwar.generated")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local W, L = D.words, D.layout

local texts, buttons, scrolls, hits, pics, boxes = {}, {}, {}, {}, {}, {}
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s has no field '%s'"):format(what, tostring(k)), 2)
	end })
end
local function frame(name, parent)
	return { Name = name, Visible = true, parent = parent }
end
MOCK("Client/lune/ui/ui", strict({
	COLOR = setmetatable({}, { __index = function(_, k) return k end }),
	M = { small = 10, smallLine = 14, body = 12, button = 26 },
	measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
	text = function(parent, value, x, y, width, opts)
		local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
		table.insert(texts, it)
		return it
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button", parent), parent = parent, text = text, x = x, y = y, w = w, h = (opts and opts.h) or 26, enabled = true, click = onClick, opts = opts or {} }
		function b.setEnabled(_, on) b.enabled = on end
		table.insert(buttons, b)
		return strict(b, "button")
	end,
	holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
	scroll = function(parent, x, y, w, h, contentH)
		local f = frame("Scroll", parent)
		f.x, f.y, f.w, f.h, f.contentH, f.isScroll = x, y, w, h, contentH, true
		table.insert(scrolls, f)
		return f
	end,
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group", parent)
		f.x, f.y, f.w, f.h = x, y, w, h
		return f
	end,
	box = function(parent, x, y, w, h)
		local f = frame("Box", parent)
		f.x, f.y, f.w, f.h = x, y, w, h
		table.insert(boxes, f)
		return f
	end,
	hit = function(parent)
		local h = { parent = parent, Activated = {} }
		function h.Activated:Connect(fn) h.fn = fn end
		table.insert(hits, h)
		return h
	end,
	pic = function(parent, name, x, y)
		expect(KIT.parts.pics.icons[name] ~= nil, "the picture exists in the kit: " .. tostring(name))
		local p = { parent = parent, name = name, x = x, y = y }
		table.insert(pics, p)
		return p
	end,
}, "Ui"))
local Tabs = req("Client/lune/ui/guildWarTabs")
local WIDTH = 300

local function grades(extra)
	local list = {}
	for _, g in D.grades.start do
		table.insert(list, { id = g.id, name = g.name, base = g.base, skill = g.skill, manage = g.manage })
	end
	for _, g in extra or {} do
		table.insert(list, g)
	end
	return list
end
-- a board as the server sends it (sim/guildWar.luau GW.view) — big numbers and the longest names
local function war(role, o)
	o = o or {}
	local rows = {
		{ key = "k_boss", name = "길드장님이름열두글자", role = "master", grade = 0, gname = D.grades.master, done = true, d = 987654321 },
		{ key = "k_off", name = "WWWWWWWWWWWW", role = "officer", grade = 1, gname = "부길드장", done = true, d = 123456789 },
		{ key = "k_mem", name = "새내기", role = "member", grade = 2, gname = "길드원", done = false, d = 0 },
		{ key = "k_new", name = "가나다라마바사아자차카타", role = "member", grade = 4, gname = "여덟글자직급이름", done = true, d = 55 },
	}
	for i = 1, 8 do
		table.insert(rows, { key = "k_" .. i, name = "길드원" .. i, role = "member", grade = 3, gname = "수습", done = false, d = 0 })
	end
	return {
		week = 100, next = 0, total = 1111111110, joined = 3, count = #rows, entered = o.entered == true, blocked = o.blocked == true, mine = if o.entered then 987654321 else 0, rows = rows,
		pts = o.pts or 40, rank = o.rank or 1, used = o.used or 25, sk = o.sk or { dmg = 20, crit = 5 },
		power = o.power or { dmg = { lv = 20, p = 15 }, crit = { lv = 5, p = 2.5 } },
		grades = grades({ { id = 4, name = "여덟글자직급이름", base = "member", skill = true, manage = role == "manager" }, { id = 5, name = "WWWWWWWW", base = "member", skill = false, manage = false } }),
		role = if role == "master" then "master" else "member",
		canSkill = o.canSkill ~= false, canManage = role == "master" or role == "manager", isMaster = role == "master",
	}
end
local function board(last, n)
	local rows = {}
	for i = 1, n do
		table.insert(rows, { r = i, name = if i == 1 then "길드이름열두글자가나다라" else "길드" .. i, score = 9876543210 - i * 1000, pts = math.max(0, 40 - 2 * (i - 1)), mine = i == 2 })
	end
	return { week = 100, rows = rows, last = last }
end

local sent, refreshed = {}, 0
local armed = {}
local town, inHouse = true, false
local ctx = {
	inTown = function() return town end,
	inGuildHouse = function() return inHouse end,
}
local gradeBox = { Text = "" }
local env
local function draw(id, w, b)
	table.clear(texts)
	table.clear(buttons)
	table.clear(scrolls)
	table.clear(hits)
	table.clear(pics)
	table.clear(boxes)
	env = {
		war = w, board = b,
		act = function(...) table.insert(sent, { ... }) end,
		refresh = function() refreshed += 1 end,
		sure = function(key, fn)
			if armed[key] then
				armed[key] = nil
				fn()
				return true
			end
			armed[key] = true
			return false
		end,
		label = function(key, text) return if armed[key] then "한 번 더" else text end,
		gradeBox = gradeBox,
	}
	local body = frame("Body")
	local ok, err = pcall(Tabs.draw, id, body, ctx, WIDTH, env)
	expect(ok, ("the %s tab builds to the end — %s"):format(id, tostring(err)))
	return body
end
local function button(name)
	for _, b in buttons do
		if b.frame.Name == name then
			return b
		end
	end
	return nil
end
local function hasText(s)
	for _, t in texts do
		if typeof(t.value) == "string" and string.find(t.value, s, 1, true) then
			return true
		end
	end
	return false
end
local function last()
	return sent[#sent] or {}
end
-- (1) + (2): fit and area
local function check(tag, body)
	for _, it in texts do
		if typeof(it.value) == "string" and it.value ~= "" then
			local raw = it.opts.raw == true
			local font = if it.opts.font == "body" then "body" else "small"
			local lines = it.opts.lines or 1
			local wd = pixelText.Measure(it.value, font, raw)
			if wd > it.width and font == "body" and Lang.code ~= "ko" then
				wd = pixelText.Measure(it.value, "small", raw)
			end
			-- names typed by players are cut by the label (MaxWidth) — only game texts must fit as they are
			if not raw then
				expect(wd <= it.width * lines, ("%s: the text fits 「%s」(%d / %d x %d)"):format(tag, Lang.t(it.value), wd, it.width, lines))
				expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: no Hangul left in English 「%s」"):format(tag, Lang.t(it.value)))
			end
			if it.parent == body then
				expect(it.y >= L.top and it.y + 10 * lines <= L.bottom + 2, ("%s: the text is inside the tab's area 「%s」(y %d)"):format(tag, it.value, it.y))
				expect(it.x >= 0 and it.x + it.width <= WIDTH, ("%s: the text is inside the window 「%s」(x %d + %d)"):format(tag, it.value, it.x, it.width))
			end
		end
	end
	for _, b in buttons do
		local font = if b.h >= 26 and not b.opts.font then "body" else "small"
		local wd = pixelText.Measure(b.text, font)
		if wd > b.w - 6 and font == "body" and Lang.code ~= "ko" then
			wd = pixelText.Measure(b.text, "small")
		end
		expect(wd <= b.w - 6, ("%s: the button label fits 「%s」(%d / %d)"):format(tag, Lang.t(b.text), wd, b.w - 6))
		expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(b.text))), ("%s: no Hangul left on a button 「%s」"):format(tag, Lang.t(b.text)))
		expect(b.x >= 0 and b.x + b.w <= WIDTH, ("%s: the button is inside the window 「%s」"):format(tag, b.text))
		if b.parent == body then
			expect(b.y >= L.top and b.y + b.h <= L.bottom, ("%s: the button is inside the tab's area 「%s」(y %d)"):format(tag, b.text, b.y))
		end
	end
	for _, s in scrolls do
		expect(s.y >= L.top and s.y + s.h <= L.bottom and s.h >= 2 * L.rankRow, ("%s: the list is inside the tab's area (y %d, h %d)"):format(tag, s.y, s.h))
	end
	-- buttons directly on the tab do not overlap each other
	for i, a in buttons do
		for j, b in buttons do
			if i < j and a.parent == b.parent then
				local apart = a.x + a.w <= b.x or b.x + b.w <= a.x or a.y + a.h <= b.y or b.y + b.h <= a.y
				expect(apart, ("%s: buttons do not overlap 「%s」 「%s」"):format(tag, a.text, b.text))
			end
		end
	end
	-- texts on the same line of the same parent do not overlap (by their drawn width)
	for i, a in texts do
		for j, b in texts do
			if i < j and a.parent == b.parent and a.y == b.y and typeof(a.value) == "string" and typeof(b.value) == "string" and a.value ~= "" and b.value ~= "" then
				local function span(t)
					local font = if t.opts.font == "body" then "body" else "small"
					local wd = math.min(t.width, pixelText.Measure(t.value, font, t.opts.raw == true))
					local x = if t.opts.align == "right" then t.x + t.width - wd else t.x
					return x, x + wd
				end
				local a0, a1 = span(a)
				local b0, b1 = span(b)
				expect(a1 <= b0 or b1 <= a0, ("%s: texts on one line do not overlap 「%s」 「%s」"):format(tag, Lang.t(a.value), Lang.t(b.value)))
			end
		end
	end
end

expect(L.top >= 78 and L.bottom <= 282, "the tab's area sits between the guild window's tab line and its reason line")
for _, code in { "ko", "en" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	for _, role in { "master", "manager", "member" } do
		local tag = code .. " " .. role
		-- ---- Boss ----
		Tabs.rankOn = false
		town, inHouse = true, false
		local body = draw("boss", war(role), nil)
		check(tag .. " boss", body)
		expect(hasText(D.boss.name), tag .. ": the boss's name")
		local enter, open = button("BossEnter"), button("RankOpen")
		expect(enter ~= nil and open ~= nil and enter.enabled, tag .. ": Enter and Guild Ranking")
		eq(scrolls[1].contentH, 12 * L.row, tag .. ": a row per member")
		if enter then
			local n = #sent
			enter.click()
			eq(#sent, n, tag .. ": the first press on Enter only arms it")
			enter.click()
			eq(last()[1], "enter", tag .. ": the second press enters")
		end
		-- (2026-12-04 S614 - the user: "길드 수호목 입장 계속 들어갈수있어야한다고 점수갱신하는거라고") after entering the button stays on (enter again - the best record stays)
		body = draw("boss", war(role, { entered = true }), nil)
		check(tag .. " boss entered", body)
		expect(button("BossEnter").enabled == true and not hasText(W.enterDone) and hasText((string.gsub(W.bossTime, "{n}", tostring(D.boss.time)))), tag .. ": after entering the button stays on and says the best record stays")
		-- only a record for another guild this week turns it off
		body = draw("boss", war(role, { entered = false, blocked = true }), nil)
		check(tag .. " boss blocked", body)
		expect(button("BossEnter").enabled == false and hasText(W.enterDone), tag .. ": recorded for another guild this week - the button is off and says why")
		town = false
		body = draw("boss", war(role), nil)
		check(tag .. " boss out of town", body)
		expect(button("BossEnter").enabled == false and hasText(W.enterTown), tag .. ": outside a town the button is off and says why")
		town = true
		-- the ranking board
		draw("boss", war(role), nil)
		button("RankOpen").click()
		expect(Tabs.rankOn and last()[1] == "rank" and last()[2] == nil, tag .. ": Guild Ranking asks for this week's board")
		body = draw("boss", war(role), nil)
		check(tag .. " rank waiting", body)
		expect(hasText("…"), tag .. ": waiting for the board")
		body = draw("boss", war(role), board(false, 20))
		check(tag .. " rank", body)
		eq(scrolls[1].contentH, 20 * L.rankRow, tag .. ": 20 guilds on the board")
		expect(hasText(W.colRank) and hasText(W.colGuild) and hasText(W.colScore) and hasText(W.colPts), tag .. ": the column names")
		button("RankLast").click()
		expect(Tabs.rankLast and last()[1] == "rank" and last()[2] == "last", tag .. ": Last week asks for last week's board")
		body = draw("boss", war(role), board(false, 20))
		expect(hasText("…"), tag .. ": this week's board is not shown as last week's")
		body = draw("boss", war(role), board(true, 0))
		check(tag .. " rank empty", body)
		expect(hasText(W.rankEmpty), tag .. ": an empty board says so")
		button("RankThis").click()
		expect(not Tabs.rankLast, tag .. ": back to this week")
		draw("boss", war(role), board(false, 3))
		button("RankBack").click()
		expect(not Tabs.rankOn, tag .. ": Back returns to the boss tab")
		-- ---- Skills ----
		body = draw("skill", war(role), nil)
		check(tag .. " skill", body)
		eq(#pics, #D.skills, tag .. ": a picture per skill")
		for _, q in D.skills do
			expect(hasText(q.name), tag .. ": the skill's name " .. q.id)
			local up, down = button("Up_" .. q.id), button("Down_" .. q.id)
			if role == "member" then
				expect(up == nil and down == nil, tag .. ": no + / - without the manage right")
			else
				expect(up ~= nil and down ~= nil, tag .. ": + / - for " .. q.id)
			end
		end
		if role ~= "member" then
			expect(button("Up_dmg").enabled == false and button("Down_dmg").enabled, tag .. ": a maxed skill cannot go up")
			expect(button("Up_crit").enabled and button("Down_crit").enabled, tag .. ": the other can go both ways")
			button("Up_crit").click()
			expect(last()[1] == "skill" and last()[2] == "crit" and last()[3] == 1, tag .. ": + sends skill crit +1")
			button("Down_dmg").click()
			expect(last()[1] == "skill" and last()[2] == "dmg" and last()[3] == -1, tag .. ": - sends skill dmg -1")
			draw("skill", war(role, { used = 40, sk = { dmg = 20, crit = 20 }, power = { dmg = { lv = 20, p = 15 }, crit = { lv = 20, p = 10 } } }), nil)
			expect(button("Up_crit").enabled == false, tag .. ": no points left = + is off")
			draw("skill", war(role, { pts = 0, rank = 0, used = 0, sk = { dmg = 0, crit = 0 }, power = { dmg = { lv = 0, p = 0 }, crit = { lv = 0, p = 0 } } }), nil)
			expect(button("Down_dmg").enabled == false and button("Up_dmg").enabled == false, tag .. ": 0 points = both off")
		else
			expect(hasText(W.noManage), tag .. ": says who spends the points")
		end
		draw("skill", war(role), nil)
		local use = button("SkillUse")
		expect(use ~= nil and use.enabled, tag .. ": Use Guild Skills")
		use.click()
		eq(last()[1], "use", tag .. ": it sends use")
		body = draw("skill", war(role, { canSkill = false }), nil)
		check(tag .. " skill no right", body)
		expect(button("SkillUse").enabled == false and hasText(W.useNo), tag .. ": a grade without skill use: off + why")
		body = draw("skill", war(role, { pts = 0, rank = 0, used = 0, sk = { dmg = 0, crit = 0 }, power = { dmg = { lv = 0, p = 0 }, crit = { lv = 0, p = 0 } } }), nil)
		check(tag .. " skill empty", body)
		expect(button("SkillUse").enabled == false and hasText(W.useZero) and hasText(W.pointsNone), tag .. ": nothing spent: off + why + no rank last week")
		-- ---- Grades ----
		Tabs.grade = nil
		gradeBox.Text = ""
		body = draw("grade", war(role), nil)
		check(tag .. " grade", body)
		eq(scrolls[1].contentH, (5 + 1) * L.row, tag .. ": the master's row + a row per grade")
		eq(scrolls[1].h, L.gradeRows * L.row, tag .. ": the grade list's height")
		expect(hasText(W.masterAll), tag .. ": the master has every right")
		eq(scrolls[2].contentH, 10 * L.row, tag .. ": only members (not master / officer) are listed for grades")
		if role == "master" then
			expect(button("Perm_skill_2") ~= nil and button("Perm_manage_5") ~= nil and button("GradeAdd") ~= nil, tag .. ": permission buttons and the add button")
			eq(button("Perm_skill_2").text, W.permOn, tag .. ": an allowed right reads Allowed")
			eq(button("Perm_skill_5").text, W.permOff, tag .. ": a denied right reads Off")
			button("Perm_manage_4").click()
			expect(last()[1] == "gradePerm" and last()[2] == 4 and last()[3] == "manage", tag .. ": a permission button toggles it")
			-- add: needs a name
			local n = #sent
			button("GradeAdd").click()
			eq(#sent, n, tag .. ": no name = nothing sent")
			gradeBox.Text = "선봉"
			button("GradeAdd").click()
			expect(last()[1] == "gradeAdd" and last()[2] == "선봉" and gradeBox.Text == "", tag .. ": add sends the name and clears the field")
			expect(button("GradeName").enabled == false and button("GradeDel").enabled == false, tag .. ": rename / delete need a picked grade")
			-- pick the officer grade: rename yes, delete no
			for _, h in hits do
				if h.parent.Name == "Grade1" then
					h.fn()
				end
			end
			eq(Tabs.grade, 1, tag .. ": pressing a grade row picks it")
			body = draw("grade", war(role), nil)
			check(tag .. " grade picked", body)
			expect(button("GradeName").enabled and button("GradeDel").enabled == false, tag .. ": the officer grade can be renamed, not deleted")
			eq(#boxes, 1, tag .. ": the picked row is highlighted")
			-- pick a member grade: delete needs two presses
			Tabs.grade = 5
			draw("grade", war(role), nil)
			gradeBox.Text = "새이름"
			button("GradeName").click()
			expect(last()[1] == "gradeName" and last()[2] == 5 and last()[3] == "새이름", tag .. ": rename sends the picked grade and the name")
			n = #sent
			button("GradeDel").click()
			eq(#sent, n, tag .. ": the first press on delete only arms it")
			button("GradeDel").click()
			expect(last()[1] == "gradeDel" and last()[2] == 5, tag .. ": the second press deletes")
		else
			expect(button("Perm_skill_2") == nil and button("GradeAdd") == nil and button("GradeName") == nil and button("GradeDel") == nil, tag .. ": only the master edits grades")
			expect(hasText(W.masterOnly) and hasText(W.permOn) and hasText(W.permOff), tag .. ": others read the rights as text")
		end
		-- give
		Tabs.grade = nil
		draw("grade", war(role), nil)
		if role == "member" then
			expect(button("Give1") == nil, tag .. ": no Give without the manage right")
		else
			expect(button("Give1") ~= nil and button("Give1").enabled == false and hasText(W.assignHint), tag .. ": Give is off until a grade is picked")
			Tabs.grade = 3
			draw("grade", war(role), nil)
			local on, off = 0, 0
			for _, b in buttons do
				if string.sub(b.frame.Name, 1, 4) == "Give" then
					if b.enabled then
						on += 1
					else
						off += 1
					end
				end
			end
			expect(on == 2 and off == 8, ("%s: Give is on only for members who do not hold that grade (%d on, %d off)"):format(tag, on, off))
			for _, b in buttons do
				if string.sub(b.frame.Name, 1, 4) == "Give" and b.enabled then
					b.click()
					break
				end
			end
			expect(last()[1] == "assign" and typeof(last()[2]) == "string" and last()[3] == 3, tag .. ": Give sends the member and the picked grade")
			Tabs.grade = 1
			draw("grade", war(role), nil)
			for _, b in buttons do
				if string.sub(b.frame.Name, 1, 4) == "Give" then
					expect(b.enabled == false, tag .. ": the officer grade cannot be handed out here")
				end
			end
		end
		Tabs.grade = nil
	end
	-- before the board arrives
	local body = draw("boss", nil, nil)
	expect(hasText("…") and #buttons == 0, code .. ": waiting for the server")
	check(code .. " waiting", body)
end
pixelText.SetTranslator(nil)
Lang.set("ko")

-- the grade names: the starting names follow the player's language, names typed by the master stay as typed
do
	eq(Tabs.gradeText("부길드장"), "부길드장", "Korean: the starting name as it is")
	Lang.set("en")
	expect(not Lang.hasHangul(Tabs.gradeText("부길드장")) and not Lang.hasHangul(Tabs.gradeText("길드원")) and not Lang.hasHangul(Tabs.gradeText("수습")) and not Lang.hasHangul(Tabs.gradeText(D.grades.master)), "English: the starting grade names are translated")
	eq(Tabs.gradeText("선봉"), "선봉", "a name typed by the master is never translated")
	Lang.set("ko")
	eq(Tabs.num(15), "15", "15%")
	eq(Tabs.num(7.5), "7.5", "7.5%")
	eq(Tabs.num(0.75), "0.75", "0.75%")
	eq(Tabs.num(0), "0", "0%")
	-- every reason the server can send is translated
	Lang.set("en")
	local bad = {}
	for _, k in { "off", "busy", "fail", "enterTown", "enterDone", "entered", "noManage", "noPoint", "maxed", "useNo", "useZero", "used", "gradeBad", "gradeUsed", "gradeKeep", "gradeMaster", "assignNo" } do
		if Lang.hasHangul(Lang.t(W[k])) then
			table.insert(bad, k)
		end
	end
	for _, t in { (string.gsub(W.gradeFull, "{n}", tostring(D.grades.max))), (string.gsub(W.runDone, "{n}", "1,234,567")), (string.gsub(W.runLeft, "{n}", "42")), (string.gsub(W.runWait, "{n}", tostring(D.boss.time))), (string.gsub(W.runBest, "{n}", "1.2M")), W.runHead,
		(string.gsub(W.runEndSub, "{n}", "12,345")), (string.gsub(string.gsub(W.runEndKeep, "{n}", "1,000"), "{m}", "10,000")), (string.gsub(W.bossTime, "{n}", tostring(D.boss.time))) } do -- (S614: the end notices · the hint)
		if Lang.hasHangul(Lang.t(t)) then
			table.insert(bad, t .. " => " .. Lang.t(t))
		end
	end
	Lang.set("ko")
	eq(#bad, 0, "English: every server reason and meter line translates - " .. table.concat(bad, " | "))
end
