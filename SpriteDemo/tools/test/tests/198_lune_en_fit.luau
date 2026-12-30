-- English text that must fit its box (2026-11-24 - user: "월드맵 가는길 영문 넘치는것이나 여러 ui 에서 영문으로 변환하면서 길어져서 ui 를 넘어서는것도 체크하고 겹치는것등 영문에 알맞게 플레이할수있도록 수정해야하는거야")
--  ① pixelText.Shrinks: a one-line body text that is too wide is drawn with the small font - only when the screen is not Korean
--  ② every skill name fits the name box of the skill window list (94 dots) in English - body or small font
--  ③ every menu name fits the phone bar tile (tile - 2 dots) in English - by itself or by the bar-only short name ("@bar <name>")
--  ④ every title fits the wide title box of the stat window in English (the narrow box moves to the wide one when the title is long)
--  ⑤ no source file holds control characters (a patch once wrote Lua decimal escapes as octal bytes - the file compiled and broke only at run time)
local pixelText = req("Client/ui/pixelText")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local AC = req("ReplicatedStorage/shared/lune/data/achieve.generated")
local CL = req("ReplicatedStorage/shared/lune/data/classes.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {}) -- (the game's fonts - same as tests 28 / 161)
pixelText.Register("body", KIT.font.body, {})

local function en(fn)
	Lang.set("en")
	pixelText.SetTranslator(Lang.t)
	local ok, err = pcall(fn)
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
	expect(ok, "runs in English: " .. tostring(err))
end

-- ① the rule
do
	local was = pixelText.ShrinkWhen
	pixelText.ShrinkWhen = nil
	en(function()
		eq(pixelText.Shrinks("달빛 세례", 94, 1, "body", "small"), false, "no ShrinkWhen (tests · Korean boot): never")
		pixelText.ShrinkWhen = function() return Lang.code ~= "ko" end
		eq(pixelText.Shrinks("달빛 세례", 94, 1, "body", "small"), true, "English 'Moonlight Baptism' is wider than 94 in the body font: small font")
		eq(pixelText.Shrinks("돌진", 94, 1, "body", "small"), false, "a short name stays in the body font")
		eq(pixelText.Shrinks("달빛 세례", 94, 2, "body", "small"), false, "only one-line texts")
		eq(pixelText.Shrinks("달빛 세례", 94, 1, "body", nil), false, "no AltFont: never")
		eq(pixelText.Shrinks("달빛 세례", nil, 1, "body", "small"), false, "no width limit: never")
	end)
	Lang.set("ko")
	pixelText.SetTranslator(Lang.t)
	eq(pixelText.Shrinks("만월 너머의 계승자 만월 너머의 계승자", 94, 1, "body", "small"), false, "Korean screen: never (cut with … as before)")
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	pixelText.ShrinkWhen = was
end

-- ② skill names
do
	local names, seen = {}, {}
	local function walk(t, depth)
		if type(t) ~= "table" or depth > 8 then
			return
		end
		if type(t.id) == "string" and type(t.name) == "string" and (t.kind ~= nil or t.max ~= nil or t.type ~= nil) and not seen[t.name] then
			seen[t.name] = true
			table.insert(names, t.name)
		end
		for _, v in t do
			walk(v, depth + 1)
		end
	end
	walk(CL, 0)
	local S = UI.layout.skill
	local nameW = S.colW - S.slot - 8 - S.plusW * 2 - 8 -- (the same sum as skillWindow.luau)
	expect(#names >= 100, ("skill names found %d"):format(#names))
	en(function()
		local small, cut = 0, {}
		for _, n in names do
			if pixelText.Measure(n, "body") > nameW then
				small += 1
				if pixelText.Measure(n, "small") > nameW then
					table.insert(cut, Lang.t(n))
				end
			end
		end
		expect(small > 20, ("English: skill names that need the small font %d (box %d)"):format(small, nameW))
		eq(#cut, 0, "English: every skill name fits the list box in the small font - " .. table.concat(cut, " | "))
	end)
end

-- ③ phone bar tiles
do
	local B = UI.touchBar
	local labels = UI.layout.menu.labels or {}
	en(function()
		local long, bad = 0, {}
		for _, g in UI.menuGroups do
			for _, id in g.ids do
				local name = labels[id]
				for _, wdef in UI.windows do
					if wdef.id == id and not name then
						name = wdef.name
					end
				end
				if name and pixelText.Measure(name, "small") > B.tile - 2 then
					long += 1
					local short = Lang.t("@bar " .. name)
					if Lang.hasHangul(short) or string.sub(short, 1, 5) == "@bar " or pixelText.Measure(short, "small") > B.tile - 2 then
						table.insert(bad, Lang.t(name))
					end
				end
			end
		end
		expect(long >= 5, ("English: menu names wider than the bar tile %d"):format(long))
		eq(#bad, 0, "English: every long menu name has a bar-only short name that fits - " .. table.concat(bad, " | "))
		expect(pixelText.Measure(B.all, "small") <= B.tile - 2, "English: the 'All' tile fits")
	end)
end

-- ④ titles
do
	local S = UI.layout.stat
	en(function()
		local narrow = S.w - S.tagX - S.resetW - 6
		local wideX = pixelText.Measure(AC.titles.words.label, "body") + 6 -- (the same sum as statWindow.luau)
		local wide = S.w - wideX - S.resetW - 6
		expect(wideX < S.tagX, ("English: the label ends before the name column (%d < %d)"):format(wideX, S.tagX))
		local moved, bad = 0, {}
		for _, t in AC.titles.list do
			if pixelText.Measure(t.name, "body") > narrow then
				moved += 1
				if pixelText.Measure(t.name, "small") > wide then
					table.insert(bad, Lang.t(t.name))
				end
			end
		end
		expect(moved >= 3, ("English: titles that use the wide box %d"):format(moved))
		eq(#bad, 0, ("English: every title fits the wide box (%d) - %s"):format(wide, table.concat(bad, " | ")))
	end)
	-- Korean: the long titles fit the wide box in the body font (they were cut at 82 dots)
	local narrow = S.w - S.tagX - S.resetW - 6
	local wide = S.w - (pixelText.Measure(AC.titles.words.label, "body", true) + 6) - S.resetW - 6
	for _, t in AC.titles.list do
		if pixelText.Measure(t.name, "body", true) > narrow then
			expect(pixelText.Measure(t.name, "body", true) <= wide, "Korean: long title fits the wide box - " .. t.name)
		end
	end
end

-- ⑥ the map name line of the party panel (top-left, 130 dots) and of the party window: a long English name uses the map-only short name, the channel stays
do
	local Place = req("ReplicatedStorage/shared/lune/ui/partyPlace")
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	local row = SCENES.channel and SCENES.channel.words and SCENES.channel.words.row
	local chan = Format.fill(row or "채널 {n}", { n = 2 })
	local measure = function(t) return (pixelText.Measure(t, "small")) end
	local names, seen = {}, {}
	for _, sc in SCENES.scenes do
		if type(sc) == "table" and type(sc.name) == "string" and not seen[sc.name] then
			seen[sc.name] = true
			table.insert(names, sc.name)
		end
	end
	expect(#names > 100, ("map names %d"):format(#names))
	-- Korean: nothing changes
	pixelText.SetTranslator(Lang.t)
	for _, n in names do
		local text = n .. Place.SEP .. chan
		if Place.fit(text, 130, measure) ~= text then
			expect(false, "Korean: the line stays as it is - " .. text)
		end
	end
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	en(function()
		local long, short, still = 0, 0, {}
		for _, n in names do
			local text = n .. Place.SEP .. chan
			if measure(text) > 130 then
				long += 1
				local out = Place.fit(text, 130, measure)
				if out ~= text then
					short += 1
					expect(not Lang.hasHangul(out), "English: the fitted line is English - " .. out)
					expect(string.sub(out, -#Lang.t(chan)) == Lang.t(chan), "English: the channel stays at the end - " .. out)
				end
				if measure(out) > 130 then
					table.insert(still, Lang.t(n))
				end
			end
		end
		expect(short >= 1, ("English: lines shortened by the map-only name %d of %d long ones"):format(short, long))
		print(("party place line (130): long %d · shortened %d · still too long %d - %s"):format(long, short, #still, table.concat(still, " | ", 1, math.min(#still, 12))))
	end)
end

-- ⑥b (2026-12-18 S799 check) every map that splits channels, in every language: the party HUD line (130 dots) fits and the channel stays at the end -
--  (Korean is never cut - every Korean line with a channel already fits; checked here with the real font)
--  before, Spanish 65 · Thai 5 · English 3 lines were still too wide after the short name and the box cut the end, so the channel number was lost
do
	local Place = req("ReplicatedStorage/shared/lune/ui/partyPlace")
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	local Channel = req("ReplicatedStorage/shared/lune/sim/channel")
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	pixelText.RegisterMore("small", KIT.font.more.small, "") -- (Spanish · Thai · Japanese letters)
	local chan = Format.fill(Channel.DATA.words.row, { n = 2 })
	local measure = function(t) return (pixelText.Measure(t, "small")) end
	local longest = nil -- (the longest English map name that splits channels - for the narrow check below)
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local lines, cut, bad = 0, 0, {}
		local seen, same = {}, {} -- (줄인 줄 → 그 맵의 이름: 다른 이름의 맵 둘이 같은 줄이 되면 HUD에서 구별되지 않는다)
		for key, sc in SCENES.scenes do
			if type(sc) == "table" and type(sc.name) == "string" and Channel.splits(key) then
				lines += 1
				local text = sc.name .. Place.SEP .. chan
				local out = Place.fit(text, 130, measure)
				local shownTail = string.sub(Lang.t(text), #Lang.t(sc.name) + 1)
				if measure(out) > 130 or string.sub(Lang.t(out), -#shownTail) ~= shownTail then
					table.insert(bad, Lang.t(out))
				end
				if string.find(out, "…", 1, true) then
					cut += 1
				end
				local full = Lang.t(sc.name)
				if seen[out] and seen[out] ~= full then
					table.insert(same, seen[out] .. " = " .. full .. " → " .. out)
				end
				seen[out] = full
				if code == "en" and (longest == nil or measure(sc.name) > measure(longest)) then
					longest = sc.name
				end
			end
		end
		expect(#same == 0, ("%s: two different maps never share one shortened HUD line - %s"):format(code, table.concat(same, " | ", 1, math.min(#same, 4))))
		expect(lines > 100 and #bad == 0, ("%s: party HUD map lines with a channel fit 130 dots and keep the channel - %d lines · name cut with … %d · bad %d %s"):format(code, lines, cut, #bad, table.concat(bad, " | ", 1, math.min(#bad, 5))))
	end
	Lang.set("ko")
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	-- the cut keeps whole letters and drops a space before …
	Lang.set("en")
	pixelText.SetTranslator(Lang.t)
	local narrow = Place.fit(longest .. Place.SEP .. chan, 70, measure)
	expect(string.find(narrow, "…", 1, true) ~= nil and not string.find(narrow, " …", 1, true) and utf8.len(narrow) ~= nil and measure(narrow) <= 70, "70 dots: name cut with … · no space before … · whole letters - " .. narrow)
	Lang.set("ko")
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
end

-- ⑦ the monster line of the rift window (one line, the window's width): the elite name (last) is never cut
do
	local any = setmetatable({}, { __index = function() return "c" end })
	MOCK("Client/lune/ui/ui", { COLOR = any, M = { small = 10, body = 12, button = 26 }, measure = function(t, font) return (pixelText.Measure(t, font or "small")) end })
	local RiftWindow = req("Client/lune/ui/riftWindow")
	local Rift = req("ReplicatedStorage/shared/lune/sim/rift")
	local w = RiftWindow.size()
	en(function()
		local cut = 0
		for _, t in Rift.DATA.tiers do
			local plain = RiftWindow.mobsText(t)
			local out = RiftWindow.mobsShown(t, w)
			if pixelText.Measure(plain, "small") > w then
				cut += 1
				local names = string.split(plain, " · ")
				local elite = Lang.t(names[#names])
				expect(string.find(out, elite, 1, true) ~= nil, "English: the elite name stays - " .. out)
				expect(not Lang.hasHangul(out), "English: the fitted line is English - " .. out)
			end
			expect(pixelText.Measure(out, "small") <= w, ("English: the monster line fits %d - %s"):format(w, out))
		end
		expect(cut >= 1, "English: some monster lines are longer than the window - " .. cut)
	end)
	-- Korean: the plain line
	for _, t in Rift.DATA.tiers do
		eq(RiftWindow.mobsShown(t, w), RiftWindow.mobsText(t), "Korean: the monster line as it is")
	end
end
