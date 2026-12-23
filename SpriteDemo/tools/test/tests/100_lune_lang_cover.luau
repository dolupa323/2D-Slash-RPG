-- 「달의 계승자」 — 영문이 빠짐없이 덮는가(2026-10-27 사용자 "한국어유저가 아닌 유저들이 들어왔을때 모든게 영문번역 되어야해 서비스제공이 누락사안없이").
--  게임의 데이터(data/*.generated — 스킬 · 아이템 · 퀘스트 · 대사 · 맵 · 화면 글 …)에 든 한국어 글을 모두 훑어, 실제 사전(lang_en.generated)으로 영문이 나오는지 본다.
--  코드에 적힌 글은 공방의 규칙 검사(tools/check_lune_design.mjs — tools/lang_keys.mjs가 코드를 훑는다)가 본다. 닉네임 금지어 목록(names)은 화면에 나오지 않아 뺀다.
local Lang = req("ReplicatedStorage/shared/lune/lang")
Lang.set("en")
local MODULES = { "achieve", "attend", "bm", "chars", "cine", "city", "classes", "combat", "daily", "dye", "items", "macro", "numbers", "quests", "ride", "scenes", "title", "ui", "worldmap" }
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
local seen, count = {}, 0
local function walk(v, key)
	if hidden(v, key) then
		return
	end
	if typeof(v) == "string" then
		if Lang.hasHangul(v) then
			count += 1
			Lang.t(v)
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
local miss = {}
for s in Lang.missing do
	table.insert(miss, s)
end
table.sort(miss)
expect(count > 3000, ("훑은 한국어 글 %d개"):format(count))
expect(#miss == 0, ("영문이 나오지 않는 데이터의 글 %d개(데이터의 한국어 글 %d개 가운데): %s"):format(#miss, count, table.concat(miss, " | ", 1, math.min(#miss, 12))))
local cut = {}
for s in Lang.cut do
	table.insert(cut, s)
end
expect(#cut == 0, ("데이터의 글은 일의 끝(Lang.BUDGET — 2026-12-10)에 닿지 않는다: %d개 %s"):format(#cut, table.concat(cut, " | ", 1, math.min(#cut, 5))))
Lang.set("ko")
