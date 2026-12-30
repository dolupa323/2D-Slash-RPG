-- 번체 중국어(2026-12-30 S918 사용자 "다 하고나서는 대만, 싱가포르용 번체중국어로 게임 플레이할수있게해줘")
--  ① 언어 고르기: 로블록스의 중국어(zh-tw · zh-hk · zh-cn)는 모두 번체 · 설정 창에서 고르기 · 계정에 저장 ② 사전: 영문 사전의 모든 글이 옮겨져 있고 · 한글이 남지 않고 · 글자판에 있는 글자뿐
--  ③ 글자: 대만 모양의 판에서 · 폭 12 / 10 / 16 · 중국어 화면이 아니어도(남의 채팅 · 이름) 보인다 ④ 줄바꿈: 한자 사이 어디서나 · 줄머리에 「，。」가 오지 않는다 · 숫자와 영문은 나뉘지 않는다
--  ⑤ 이름: 한자로 지을 수 있다 · 운영자 사칭은 막힌다 ⑥ 설정 창의 단추 일곱 ⑦ 진짜 게임을 중국어로 켜서 창들을 열어 한글이 남지 않는지
local g = SCREEN_GAME({ seed = 358, who = "riven", admin = false, levels = { riven = 80 }, locale = "zh-tw" })
local rig, Windows = g.rig, g.Windows
local Lang = g.sreq("ReplicatedStorage/shared/lune/lang")
local KIT = g.sreq("ReplicatedStorage/shared/lune/data/kit.generated")
local text = g.creq("Client/modules/ui/pixelText")
local CLang = g.creq("ReplicatedStorage/shared/lune/lang")
local HANT = KIT.font.hant

-- ① 언어
for _, code in { "zh-tw", "zh-hk", "zh-cn", "zh-hant" } do
	eq(Lang.pick(code, nil), "zh", code .. " = 번체 중국어")
end
eq(Lang.pick("en-us", "zh"), "zh", "설정 창에서 고른 것이 먼저")
eq(Lang.pick("zh-tw", "en"), "en", "중국어 사용자가 영문을 고를 수 있다")
eq(CLang.code, "zh", "로블록스의 언어가 zh-tw면 켜자마자 중국어")
eq(text.HantWhen(), true, "중국어 화면은 한자를 대만의 모양으로")

-- ② 사전
local map, n = {}, 0
for _, c in utf8.codes(HANT.chars) do
	n += 1
	map[c] = n
end
do
	local en = g.sreq("ReplicatedStorage/shared/lune/data/lang_en.generated").words
	local zh = g.sreq("ReplicatedStorage/shared/lune/data/lang_zh.generated").words
	local extra = {}
	for _, ch in KIT.font.small.extra do
		extra[utf8.codepoint(ch)] = true
	end
	local miss, all, missing = 0, 0, {}
	for k in en do
		all += 1
		if zh[k] == nil then
			miss += 1
			table.insert(missing, k)
		end
	end
	table.sort(missing)
	expect(miss <= all * 0.03, ("옮긴 글 %d / %d — 없는 것(게임에서 사라진 옛 글): %s"):format(all - miss, all, table.concat(missing, " / ", 1, math.min(5, #missing))))
	local bad, ko = nil, nil
	for k, v in zh do
		if Lang.hasHangul(v) then
			ko = ko or (k .. " → " .. v)
		end
		for _, c in utf8.codes(v) do
			if not ((c >= 32 and c <= 126) or c == 10 or map[c] or extra[c]) then
				bad = bad or (utf8.char(c) .. " — " .. v)
			end
		end
	end
	eq(ko, nil, "한글이 남은 번역이 없다")
	eq(bad, nil, "글자판에 있는 글자뿐")
end

-- ③ 글자
eq(n, #string.gsub(HANT.chars, "[\128-\191]", ""), "글자의 수")
expect(n >= 5400, "대만의 상용한자 5,401자 이상 — " .. n)
eq((text.Measure("繁體中文", "body", true)), 48, "본문 한 글자 = 12점")
eq((text.Measure("繁體中文", "small", true)), 40, "작은 글씨 = 10점")
eq((text.Measure("繁體中文", "title", true)), 64, "제목 = 16점")
local ASSETS = g.sreq("ReplicatedStorage/shared/lune/data/assets.generated")
local function glyphOf(ch: string, font: string)
	local label = text.new(nil, { Text = ch, Font = font, Raw = true })
	local q = label._glyphs[1]
	return q and q.Image, q and q.ImageRectOffset
end
local function imageOk(ch: string, key: string, where: string)
	local set = HANT.sets[key]
	local k = map[utf8.codepoint(ch)] - 1
	local img, off = glyphOf(ch, key)
	eq(img, ASSETS[set.files[k // set.perPage + 1]] or "", where .. ": 「" .. ch .. "」의 판")
	local j = k % set.perPage
	expect(off.X == (j % set.cols) * set.cellW and off.Y == (j // set.cols) * set.cellH, where .. ": 「" .. ch .. "」의 칸")
end
for _, key in { "small", "small_o", "body", "body_o", "title" } do
	expect(HANT.sets[key] ~= nil, key .. ": 판의 규칙")
	for _, file in HANT.sets[key].files do
		expect((ASSETS[file] or "") ~= "", file .. ": 올린 그림")
	end
	for _, ch in { "你", "月", "龍", "！" } do
		imageOk(ch, key, "중국어 화면")
	end
end
local hantWhen = text.HantWhen
text.HantWhen = nil
for _, key in { "small", "body", "title" } do
	imageOk("你", key, "다른 말 화면(일본 글자판에 없는 글자)")
	local img = glyphOf("月", key)
	expect(img ~= ASSETS[HANT.sets[key].files[1]], key .. ": 다른 말 화면의 「月」은 지금까지의 글자판")
end
text.HantWhen = hantWhen

-- ④ 줄바꿈
eq((string.gsub(text.Wrap("把裝備拿到鐵匠那裡強化。", 60, "body", true), utf8.char(0x200B), "")), "把裝備拿到\n鐵匠那裡強\n化。", "한자 사이 어디서나 줄을 바꾼다(한 줄을 꽉 채운다)")
for _, w in { 36, 48, 60, 72, 100 } do
	for _, s in { "把裝備拿到鐵匠那裡強化，成功後能力值會提升。", "擊敗Lv.30以上的怪物，可獲得「月塵」與經驗值+10%！", "（注意）每週三重置：請在前一天領取獎勵。" } do
		local zw = text.Wrap(s, w, "body", true)
		eq((string.gsub(string.gsub(zw, "\n", ""), utf8.char(0x200B), "")), s, "글이 그대로 남는다")
		for i, line in string.split(zw, "\n") do
			expect(text.Measure(line, "body", true) <= math.max(w, 48), ("폭 %d: 「%s」"):format(w, line))
			for _, mark in { "，", "。", "！", "」", "：", "）" } do
				expect(i == 1 or string.sub(line, 1, #mark) ~= mark, ("줄머리에 「%s」가 오지 않는다: %s"):format(mark, zw))
			end
		end
		if w >= 60 then
			expect(not string.find(s, "Lv.30", 1, true) or string.find(zw, "Lv.30", 1, true) ~= nil, "「Lv.30」은 나뉘지 않는다: " .. zw)
			expect(not string.find(s, "+10%", 1, true) or string.find(zw, "+10%", 1, true) ~= nil, "「+10%」는 나뉘지 않는다: " .. zw)
		end
	end
end

-- ⑤ 이름
do
	local Account = g.sreq("ReplicatedStorage/shared/lune/sim/account")
	for _, name in { "小月兒", "你好嗎", "夜貓子", "雷霆之怒", "貓咪Moon" } do
		expect((Account.nameOk(name)), "이름으로 쓸 수 있다: " .. name)
	end
	for _, name in { "管理員", "官方客服", "營運團隊", "月之繼承者" } do
		expect(not (Account.nameOk(name)), "운영자 사칭: " .. name)
	end
	local long = select(2, Account.nameOk("一二三四五六七"))
	expect(type(long) == "string", "일곱 글자는 길다(한자 하나 = 2칸)")
end

-- ⑥ 설정 창
do
	local L = g.sreq("ReplicatedStorage/shared/lune/ui/layout").SOUND
	local G, sum = L.lang, 0
	eq(#G.choices, 7, "언어 단추 일곱")
	for _, def in G.choices do
		sum += (def[3] or G.btnW) + G.btnGap
		expect(text.Measure(def[2], "small", true) <= (def[3] or G.btnW) - 6, "단추 안에 든다: " .. def[2])
	end
	expect(sum - G.btnGap <= L.w, "일곱이 창 폭 " .. L.w .. "에 든다 — " .. (sum - G.btnGap))
	local a = g.sreq("ReplicatedStorage/shared/lune/sim/account")
	local snd = a.soundDefault()
	snd.lang = "zh"
	eq((a.cleanSound(snd) or {}).lang, "zh", "고른 언어가 계정에 저장된다")
	snd.lang = "fr"
	eq(a.cleanSound(snd), nil, "없는 언어는 받지 않는다")
end

-- ⑦ 진짜 게임: 창을 하나씩 열어 그려진 글에 한글이 없다(이름 · 채팅은 빼고)
rig.run(4)
for _ = 1, 8 do
	if not Windows.closeTop() then
		break
	end
end
do
	local opened, left = 0, {}
	for _, w in Windows.all() do
		rig.ctask.spawn(Windows.open, w.id, nil, true)
		rig.run(0.3)
		if Windows.isOpen(w.id) then
			opened += 1
		end
		for s in Lang.missing do
			left[s] = w.id
		end
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
			rig.run(0.1)
		end
	end
	for s in CLang.missing do
		left[s] = left[s] or "?"
	end
	expect(opened >= 10, "열어 본 창 " .. opened)
	local list = {}
	for s, id in left do
		if string.sub(s, 1, 1) ~= "@" and not string.find(s, "화면%d") then -- (@short … = 짧은 말을 찾아본 것 · 화면1 … = 시험의 사람 이름)
			table.insert(list, id .. ": " .. s)
		end
	end
	table.sort(list)
	expect(#list == 0, ("옮겨지지 않은 글 %d개 — %s"):format(#list, table.concat(list, " / ", 1, math.min(12, #list))))
end
