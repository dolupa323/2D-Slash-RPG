-- 「달의 계승자」 — 영문: 이어 붙인 글 · 틀 · 이름 안내가 한글 없이 나오는가
--  (2026-11-16 사용자: "저번에 ui개선 들어가면서 영어 번역 문제생긴게 있어 누락된게 꽤있다").
--  시험 100은 자료의 글 하나하나를, 공방의 규칙 검사는 코드에 적힌 글 하나하나를 본다 — 여기서는 그 둘이 못 보는 것을 본다:
--   ① 닉네임 안내 글(names.generated의 text — 금지어 목록과 한 파일이라 전에는 통째로 빠져 영문이 없었다)
--   ② 자료의 모든 묶음(시험 100의 목록에 없던 event · rune · portal … 까지) — 한글이 남지 않는다
--   ③ 사전의 틀 하나하나에 실제 이름 · 숫자를 채워 넣으면 그 틀의 영문이 나온다(다른 틀이 먼저 헐겁게 잡지 않는다 · 「%%」 · 자리 열 개 넘는 틀)
--   ④ 스킬 창이 이어 붙이는 % 피해 글(모든 스킬 · 모든 레벨)
--   ⑤ 겹친 틀(틀 안에 틀)과 낱말 묶음 — 전에는 처음 맞은 틀에서 끝나 반만 바뀌었다
local Lang = req("ReplicatedStorage/shared/lune/lang")
Lang.set("en")
local D = req("ReplicatedStorage/shared/lune/data/lang_en.generated")
local function en(s: string): string
	return Lang.t(s)
end
local function show(list, n)
	local out = {}
	for i = 1, math.min(#list, n or 8) do
		out[i] = (string.gsub(list[i], "\n", "\\n"))
	end
	return table.concat(out, " | ")
end

-- ① 닉네임 안내 글
do
	local NAMES = req("ReplicatedStorage/shared/lune/data/names.generated")
	local bad, n = {}, 0
	for _, text in NAMES.text do
		n += 1
		if Lang.hasHangul(en(text)) then
			table.insert(bad, text)
		end
	end
	expect(n >= 11, ("닉네임 안내 글 %d개"):format(n))
	expect(#bad == 0, ("닉네임 안내 글에 영문이 없는 것 %d개: %s"):format(#bad, show(bad)))
	eq(en("너무 짧습니다(한글 2자 · 영문 4자부터)"), "Too short (at least 2 Korean or 4 English characters)", "숫자가 든 안내 글")
end

-- ② 자료의 모든 묶음(닉네임 금지어 목록 · 사전 · 공지는 뺀다 — 공지는 사용자가 쓴 글 그대로 보인다)
do
	local MODULES = { "achieve", "assets", "attend", "bm", "chars", "cine", "city", "classes", "combat", "daily", "dye", "event", "fxart", "items", "kit", "macro", "music", "numbers", "portal", "quests", "ride", "rune", "salaHeads", "scenes", "title", "ui", "worldmap" }
	-- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845)의 글은 아직 번역하지 않는다(이름이 정해지면 번역한다 — 다른 사람에게는 그 직업의 화면이 열리지 않는다).
	--  그 직업의 표는 훑지 않는다: 열쇠가 그 직업 · 그 직업의 스킬인 것 · id / who / class가 그 직업 · 그 직업의 스킬인 것
	local HID = {}
	do
		local CL = req("ReplicatedStorage/shared/lune/data/classes.generated")
		for id, c in CL.classes do
			if c.hidden then
				HID[id] = true
				for _, t in c.tiers do
					for _, sk in t.skills do
						HID[sk.id] = true
					end
				end
				for _, sk in c.skills or {} do
					HID[sk.id] = true
				end
				if c.awaken then
					HID[c.awaken.id] = true
				end
			end
		end
	end
	local function hidden(v, key): boolean
		return (key ~= nil and HID[key] == true) or (typeof(v) == "table" and (HID[v.id] == true or HID[v.who] == true or HID[v.class] == true))
	end
	local seen, count, bad = {}, 0, {}
	local function walk(v, key)
		if hidden(v, key) then
			return
		end
		if typeof(v) == "string" then
			if Lang.hasHangul(v) then
				count += 1
				if Lang.hasHangul(en(v)) and not Lang.KEEP[v] then
					table.insert(bad, v)
				end
			end
		elseif typeof(v) == "table" and not seen[v] then
			seen[v] = true
			for k, x in v do
				walk(x, k)
			end
		end
	end
	for _, name in MODULES do
		walk(req("ReplicatedStorage/shared/lune/data/" .. name .. ".generated"))
	end
	expect(count > 9000, ("훑은 한국어 글 %d개"):format(count))
	expect(#bad == 0, ("자료의 글 가운데 영문에 한글이 남는 것 %d개: %s"):format(#bad, show(bad)))
end

-- ③ 틀마다: 글 자리에 실제 이름 · 숫자 자리에 숫자를 넣어 그리면 그 틀의 영문에 한글이 남지 않는다
--   (글 자리 둘이 붙어 있거나 빈칸 하나로만 떨어진 틀 「%s%s」 · 「%s %s」과 키 이름 자리 {key:…}는 뺀다 — 이름 둘을 붙여 넣으면 한 낱말이 되어 버린다 · 키 이름은 글자다)
do
	local NUMSLOT = { n = true, lv = true, pct = true, max = true, a = true, b = true, cap = true, days = true, fee = true, hi = true, lo = true, hp = true, job = true, level = true, m = true, month = true, need = true, p = true, power = true, price = true, ratio = true, s = true, today = true, left = true, sec = true } -- (sec: 2026-12-07 S670 윷놀이 — 게임 lang.luau와 같게 · S674에서 맞춤)
	local SAMPLES = { "초승달 마을", "포자 주머니", "선장", "큰 도끼", "마지막 한 수 내려놓기", "달빛 부적" }
	for _, w in SAMPLES do
		expect(D.words[w] ~= nil, "채워 넣을 이름이 사전에 있다 " .. w)
	end
	local keys = {}
	for ko in D.words do
		table.insert(keys, ko)
	end
	table.sort(keys)
	local nTpl, bad = 0, {}
	for _, ko in keys do
		local isFormat = string.find(ko, "%%[sdif]") ~= nil or string.find(ko, "%%%.%d+f") ~= nil
		if (isFormat or string.find(ko, "{[%w_:]+}")) and not string.find(ko, "%s%s", 1, true) and not string.find(ko, "%s %s", 1, true) and not string.find(ko, "{key:", 1, true) then
			nTpl += 1
			local parts, i, num, textN = {}, 1, 2, 0
			while i <= #ko do
				local slot = string.match(ko, "^%%%.%d+f", i) or string.match(ko, "^%%[sdif]", i) or string.match(ko, "^{[%w_:]+}", i)
				if isFormat and string.sub(ko, i, i + 1) == "%%" then
					table.insert(parts, "%") -- (string.format의 「%%」 = 화면의 「%」)
					i += 2
				elseif slot then
					local numeric = (string.find(slot, "^%%") and not string.find(slot, "s$")) or NUMSLOT[string.match(slot, "^{([%w_]+)}$") or ""]
					if numeric then
						num += 1
						table.insert(parts, tostring(num))
					else
						textN += 1
						table.insert(parts, SAMPLES[(textN - 1) % #SAMPLES + 1])
					end
					i += #slot
				else
					local ch = string.sub(ko, i, i)
					if ch == "#" then
						num += 1
						table.insert(parts, tostring(num))
					else
						table.insert(parts, ch)
					end
					i += 1
				end
			end
			local text = table.concat(parts)
			local got = en(text)
			if Lang.hasHangul(got) or string.find(got, "{%d+}") then
				table.insert(bad, text .. " => " .. got)
			end
		end
	end
	expect(nTpl > 400, ("사전의 틀 %d개"):format(nTpl))
	expect(#bad == 0, ("채워 넣으면 한글이 남는 틀 %d개: %s"):format(#bad, show(bad, 6)))
end

-- ④ 스킬 창의 % 피해 글(모든 스킬 · 모든 레벨 — 「… · 보스가 아닌 적에게는 4배 · 쓰는 시간 2.2초」처럼 코드가 이어 붙인다)
do
	local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
	local SD = req("ReplicatedStorage/shared/lune/ui/skillDamage")
	local CLASSES_ALL = req("ReplicatedStorage/shared/lune/data/classes.generated")
	local lines, bad = 0, {}
	for _, book in { COMBAT.cast, COMBAT.skills } do
		for id, def in book do
			if CLASSES_ALL.classes[def.who] and CLASSES_ALL.classes[def.who].hidden then
				continue -- 숨김 직업(궁수 — 가제 · 2026-12-23 S845)의 글은 아직 번역하지 않는다
			end
			for lv = 1, def.max or 1 do
				local ok, text = pcall(SD.text, id, lv)
				if ok and text then
					lines += 1
					if Lang.hasHangul(en(text)) then
						table.insert(bad, id .. ": " .. text)
						break
					end
				end
			end
		end
	end
	expect(lines > 1000, ("스킬의 %% 피해 글 %d줄"):format(lines))
	expect(#bad == 0, ("영문에 한글이 남는 스킬 %d개: %s"):format(#bad, show(bad, 4)))
end

-- ⑤ 겹친 틀 · 낱말 묶음 · 「%%」 · 자리 열 개 넘는 틀(전에 반만 바뀌던 글)
eq(en("8번에 나눠 모두 594%의 피해 · 보스가 아닌 적에게는 4배 · 쓰는 시간 2.2초"), "8 hits, 594% DMG in total · x4 vs. non-boss foes · Cast time 2.2s", "이음표로 붙인 조각도 혼자 바뀐다")
eq(en("쓸 때마다 평균 855%의 피해 · 쓰는 시간 0.3초"), "Avg. 855% DMG per use · Cast time 0.3s", "틀 + 조각")
eq(en("초승달 마을의 「선장 — 은달 항구로 가는 배」"), "Crescent Village: 'Captain — Ship to Silvermoon Harbor'", "틀 안의 틀(전에는 긴 틀이 통째로 잡아 반만 바뀌었다)")
-- (2026-11-27: 문의 할 일이 「마지막 한 수 내려놓기」 → 「한 수 내려놓기」(S531 — 8자)로 바뀌어 사전에 「한 수 내려놓기」가 생기자 옛 본보기는 「마지막 %s」 틀이 다 바꾼 답(Last Lay down the Move)을 냈다 — 옛 글은 게임 자료에 더 없다. 같은 규칙을 지금 있는 낱말로 본다)
eq(en("마지막 한 수 1/1"), "The Last Move 1/1", "「마지막 %s」 틀보다 낱말 묶음(다 바뀌는 답)이 먼저")
eq(en("한 수 내려놓기 1/1"), "Lay down the Move 1/1", "잔재의 문 앞 할 일(지금의 글)")
eq(en("퀘스트 완료: 마지막 한 수 내려놓기"), "Quest Complete: Lay down The Last Move", "틀에 채운 이름")
eq(en("50%가 되면 받는다"), "Claim at 50%", "틀의 「%%」는 화면의 「%」 한 글자")
expect(not string.find(en("11-06 · 같은 주기 100%(7번) · 누름 길이 100%(7번) · 한 프레임 키 100% · 터치 100%\n   고른 빠르기 14/14분 · 가장 빠른 분 50번 · 같은 점 100%(7번)"), "{%d+}"), "자리가 열 개를 넘는 틀도 다 채운다")
-- 사람의 이름(사전에 없는 글)이 든 글: 틀은 바뀌고 이름만 그대로 — 못 바꾼 글로 적지 않는다
do
	local before = 0
	for _ in Lang.missing do
		before += 1
	end
	local out = en("퀘스트 완료: 은빛달토끼")
	eq(out, "Quest Complete: 은빛달토끼", "이름은 그대로 · 틀은 영문")
	local after = 0
	for _ in Lang.missing do
		after += 1
	end
	eq(after, before, "이름이 든 글은 못 바꾼 글로 적지 않는다")
end
-- ⑥ 영문의 글이 칸에 드는가(2026-11-16 — 한국어의 폭 검사는 시험마다 있다 · 영문은 여기서): 글이 길어 넘치던 곳들
local pixelText = req("Client/ui/pixelText")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
pixelText.SetTranslator(Lang.t)
local function cut(text: string, width: number, lines: number, font: string): boolean -- 그 칸(폭 · 줄 수)에 다 못 들어가 「…」로 잘리는가
	local shown = pixelText.Fit(pixelText.Shorten(text, width, font, nil, lines), width, lines, font) -- (the game's label uses the dictionary's short word first - pixelText.Shorten · 2026-12-06 S663)
	return string.find(shown, "…", 1, true) ~= nil and string.find(en(text), "…", 1, true) == nil
end

-- 튜토리얼의 판: 제목 옆에 샛별의 말이 못 들어가면 아랫줄로(Tutorial.sayBelow) — 제목 · 말이 저마다 판의 안쪽에 든다
do
	local Tut = req("ReplicatedStorage/shared/lune/sim/tutorial")
	local below, bad = 0, {}
	for i, def in Tut.DATA.steps do
		local head = Tut.head({ step = i, n = 0, done = false }) .. " · " .. def.title .. " 3/3"
		local hw, sw = pixelText.Measure(head, "body"), pixelText.Measure(def.say, "small")
		if Tut.sayBelow(hw, sw) then
			below += 1
		end
		if hw > Tut.DATA.panel.w - 24 or sw > Tut.DATA.panel.w - 24 then
			table.insert(bad, en(head) .. " / " .. en(def.say))
		end
	end
	expect(below > 0, ("영문에서는 샛별의 말을 아랫줄로 내리는 미션이 있다(%d개)"):format(below))
	expect(#bad == 0, ("영문의 튜토리얼 제목 · 말이 판에 들지 않는 것 %d개: %s"):format(#bad, show(bad, 3)))
end

-- 퀘스트 알리미: 한 줄에 못 들어가는 이름 · 할 일은 두 줄로 쓰고(tall) 아래 줄을 내린다 — 두 줄에는 다 든다
do
	local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
	local Panel = req("ReplicatedStorage/shared/lune/ui/questPanel")
	local stepW = Panel.INNER - 2 - Panel.COUNT_W
	local tallNames, tallSteps, bad = 0, 0, {}
	for _, def in Quests.list do
		if def.playable then
			if pixelText.Measure(def.name, "body") > Panel.NAME_W then
				tallNames += 1
				if cut(def.name, Panel.NAME_W, 2, "body") then
					table.insert(bad, en(def.name))
				end
			end
			for _, st in def.steps do
				local label = Panel.split(Quests.trackText(st, st.n))
				if pixelText.Measure(label, "small") > stepW then
					tallSteps += 1
					if cut(label, stepW, 2, "small") then
						table.insert(bad, en(label))
					end
				end
			end
		end
	end
	expect(tallSteps > 0, ("영문에서 두 줄이 되는 할 일 %d개(이름 %d개 — 이름은 영문을 줄여 한 줄에 맞췄다)"):format(tallSteps, tallNames))
	expect(#bad == 0, ("영문의 알리미 글이 두 줄에도 들지 않는 것 %d개: %s"):format(#bad, show(bad, 4)))
	-- 판의 셈: 넘친다고 알려 주면(wide) 그 줄은 tall이고 다음 줄이 그만큼 내려간다 · 알려 주지 않으면 전과 같다
	local id
	for _, def in Quests.list do
		if def.playable and #def.steps > 0 and def.steps[1].n > 0 then
			id = def.id
			break
		end
	end
	local book = { [id] = { c = {} } }
	local plain = Panel.layout(book, {}, 200, 9999, nil, Panel.MAX)
	local tall = Panel.layout(book, {}, 200, 9999, nil, Panel.MAX, function()
		return true
	end)
	expect(#plain >= 2 and #tall == #plain, "같은 줄들")
	expect(plain[1].tall ~= true and tall[1].tall == true, "넘치는 이름의 줄은 tall")
	eq(tall[2].y - plain[2].y, Panel.NAME_MORE, "이름이 두 줄이면 다음 줄이 그만큼 아래")
	if #plain >= 3 then
		eq(tall[3].y - plain[3].y, Panel.NAME_MORE + Panel.STEP_MORE, "할 일이 두 줄이면 그다음 줄도 그만큼 아래")
	end
end
-- 「전체 메뉴」의 칸(ui/menuGrid.luau — 2026-11-13의 묶음 메뉴): 영문 이름이 한 줄에 안 들면 두 줄 — 두 줄에는 다 든다(전에는 한 줄로 잘려 「Auction Ho…」)
do
	MOCK("Client/lune/ui/ui", { COLOR = {} })
	local MenuGrid = req("Client/lune/ui/menuGrid")
	local UIG = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local labels = UIG.layout.menu.labels or {}
	local two, bad, n = 0, {}, 0
	for _, wdef in UIG.windows do
		local name = labels[wdef.id] or wdef.name
		if typeof(name) == "string" and name ~= "" then
			n += 1
			for _, K in { MenuGrid.K, MenuGrid.K_SIDE } do
				local w = K.tileW + MenuGrid.NAME_MORE * 2
				if pixelText.Measure(name, "small") > w then
					two += 1
					if cut(name, w, 2, "small") then
						table.insert(bad, en(name))
					end
				end
			end
		end
	end
	expect(n >= 20, ("메뉴의 창 %d개"):format(n))
	expect(two > 0, ("영문에서 두 줄이 되는 칸 이름 %d개"):format(two))
	expect(#bad == 0, ("영문의 칸 이름이 두 줄에도 들지 않는 것 %d개: %s"):format(#bad, show(bad, 6)))
end
-- ENGLISH_FIT_MORE
pixelText.SetTranslator(nil)
Lang.set("ko")
