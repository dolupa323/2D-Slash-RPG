-- 「달의 계승자」 — 실시간 숫자(게시하지 않고 숫자 바꾸기 · shared/lune/sim/tune.luau + server/lune/modules/liveTune.luau — 2026-12-13 S744).
--  사용자 2026-12-13: "라이브서버에서 지금은 작은 수치변동도 퍼블리시하고 서버를 껐다켜야 적용되는데 간단하게 바로 적용할수있는 방법도 만들어보고"
--  ① 이름 → 칸(표.칸.칸 · 배열 번호) ② 덮기 · 거절(없는 칸 · 다른 갈래 · 표 · NaN · lang_) ③ 목록에서 빠지면 처음 값으로 ④ 서버 → 화면 글(이름=값) 오가기
--  ⑤ Configs의 값(JSON 표 · JSON 글)을 받고, 새 값이 게시되면(UpdateAvailable) 다시 덮는다 ⑥ 진짜 서버 · 화면(SCREEN_GAME)에서 서버가 덮으면 화면의 표도 같은 값
local Tune = req("ReplicatedStorage/shared/lune/sim/tune")
local LiveTune = req("ServerScriptService/server/lune/modules/liveTune")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local NUMBERS = req("ReplicatedStorage/shared/lune/data/numbers.generated")

local dmg0 = COMBAT.rules.dmgScale
local party0 = NUMBERS.XPRULE.partyMax
local cut0 = NUMBERS.XP_CUT[1].k
local ready0 = COMBAT.ready.ax_slam

-- ① 이름 → 칸
do
	local t, key, v = Tune.resolve("combat.rules.dmgScale")
	expect(t == COMBAT.rules and key == "dmgScale" and v == dmg0, "combat.rules.dmgScale → 싸움 표의 그 칸")
	t, key, v = Tune.resolve("numbers.XP_CUT.1.k")
	expect(t == NUMBERS.XP_CUT[1] and key == "k" and v == cut0, "배열은 1부터의 번호(numbers.XP_CUT.1.k)")
	expect(Tune.resolve("combat.rules.nope") == nil, "없는 칸")
	expect(Tune.resolve("nothing.a") == nil, "없는 표")
	expect(Tune.resolve("lang_en.x") == nil, "lang_ 표는 받지 않는다")
	expect(Tune.resolve("combat") == nil, "「표.칸」 꼴이 아니다")
end

-- ② 덮기 · 거절
do
	local done, bad, back = Tune.apply({
		["combat.rules.dmgScale"] = dmg0 * 1.5,
		["numbers.XPRULE.partyMax"] = party0 + 1,
		["numbers.XP_CUT.1.k"] = 0.7,
		["combat.ready.ax_slam"] = false,
		["combat.rules.nope"] = 1,
		["combat.rules"] = 2,
		["numbers.MAX_LEVEL"] = "200",
		["combat.ready.ax_combo"] = 1,
		["numbers.LEVEL_CAP"] = 0 / 0,
	})
	eq(#done, 4, "덮은 칸 4개")
	eq(#bad, 5, "거절 5개(없는 칸 · 표 · 글자 · 참/거짓 칸에 숫자 · NaN)")
	eq(#back, 0, "되돌린 것 없음")
	eq(COMBAT.rules.dmgScale, dmg0 * 1.5, "피해 배율이 바뀌었다(같은 표 — 쓰는 곳이 모두 본다)")
	eq(NUMBERS.XPRULE.partyMax, party0 + 1, "파티 인원")
	eq(NUMBERS.XP_CUT[1].k, 0.7, "배열 안의 칸")
	eq(COMBAT.ready.ax_slam, false, "참/거짓 칸")
	eq(NUMBERS.MAX_LEVEL, 150, "거절한 칸은 그대로")
	local why = {}
	for _, b in bad do
		why[b[1]] = b[2]
	end
	expect(why["combat.rules.nope"] and string.find(why["combat.rules.nope"], "nope", 1, true) ~= nil, "까닭에 없는 이름이 적힌다: " .. tostring(why["combat.rules.nope"]))
	expect(why["numbers.MAX_LEVEL"] ~= nil and why["numbers.LEVEL_CAP"] ~= nil, "글자 · NaN 거절")
	-- 같은 목록을 다시 받으면 아무것도 하지 않는다
	done = Tune.apply({ ["combat.rules.dmgScale"] = dmg0 * 1.5, ["numbers.XPRULE.partyMax"] = party0 + 1, ["numbers.XP_CUT.1.k"] = 0.7, ["combat.ready.ax_slam"] = false })
	eq(#done, 0, "같은 목록은 다시 덮지 않는다")
	-- ③ 빠진 이름은 처음 값으로
	local _, _, back2 = Tune.apply({ ["combat.rules.dmgScale"] = dmg0 * 2 })
	eq(#back2, 3, "빠진 세 칸은 되돌린다")
	eq(NUMBERS.XPRULE.partyMax, party0, "파티 인원이 처음 값으로")
	eq(NUMBERS.XP_CUT[1].k, cut0, "배열 칸이 처음 값으로")
	eq(COMBAT.ready.ax_slam, ready0, "참/거짓 칸이 처음 값으로")
	eq(COMBAT.rules.dmgScale, dmg0 * 2, "남은 칸은 새 값")
	eq(Tune.original("combat.rules.dmgScale"), dmg0, "처음 값을 기억한다(두 번 덮어도)")
	Tune.apply({})
	eq(COMBAT.rules.dmgScale, dmg0, "빈 목록 = 모두 처음 값")
end

-- ④ 서버 → 화면 글
do
	local map = { ["combat.rules.dmgScale"] = 0.1 + 0.2, ["numbers.XPRULE.partyMax"] = 5, ["combat.ready.ax_slam"] = false, ["a.b"] = true }
	local back = Tune.decode(Tune.encode(map))
	for k, v in map do
		eq(back[k], v, "글로 오가도 같은 값: " .. k)
	end
	eq(next(Tune.decode(nil)), nil, "속성이 없으면 빈 목록")
end

-- ⑤ Configs의 값 → 덮기 · 게시되면 다시
do
	-- (가짜 틀의 HttpService에는 JSONDecode가 없다 — 이 시험에 필요한 만큼: 한 겹의 표 · 숫자 · 참/거짓)
	SERVICE("HttpService", { JSONDecode = function(_, text)
		assert(string.match(text, "^%s*{.*}%s*$"), "Can't parse JSON")
		local out = {}
		for k, v in string.gmatch(text, '"([^"]+)"%s*:%s*([^,}%s]+)') do
			out[k] = if v == "true" then true elseif v == "false" then false else assert(tonumber(v))
		end
		return out
	end })
	local attrs = {}
	local ws = { SetAttribute = function(_, k, v) attrs[k] = v end }
	local value: any = { ["combat.rules.dmgScale"] = 3 }
	local listeners = {}
	local snap = {
		GetValue = function(_, key)
			return if key == Tune.KEY then value else nil
		end,
		Refresh = function() end,
		UpdateAvailable = { Connect = function(_, fn) table.insert(listeners, fn) end },
	}
	LiveTune.boot({ service = { GetConfigAsync = function() return snap end }, workspace = ws })
	eq(COMBAT.rules.dmgScale, 3, "서버가 열릴 때 Configs의 값으로 덮는다")
	eq(attrs[Tune.ATTR], "combat.rules.dmgScale=3", "화면들에 건네는 속성")
	eq(#listeners, 1, "새 값을 기다린다(UpdateAvailable)")
	value = '{"combat.rules.dmgScale": 1.25, "numbers.XPRULE.partyMax": 3}' -- JSON 글로 와도
	listeners[1]()
	eq(COMBAT.rules.dmgScale, 1.25, "게시되면 다시 덮는다")
	eq(NUMBERS.XPRULE.partyMax, 3, "JSON 글도 읽는다")
	value = "not json"
	listeners[1]()
	eq(COMBAT.rules.dmgScale, 1.25, "JSON이 아니면 덮어 둔 것 그대로")
	value = nil
	listeners[1]()
	eq(COMBAT.rules.dmgScale, dmg0, "열쇠를 지우면 처음 값")
	eq(attrs[Tune.ATTR], "", "속성도 비운다")
	-- Configs를 못 읽어도 서버는 연다
	LiveTune.boot({ service = { GetConfigAsync = function() error("offline") end }, workspace = ws })
	eq(COMBAT.rules.dmgScale, dmg0, "못 읽으면 게시된 판의 값 그대로")
	SERVICE("HttpService", nil) -- (뒤의 시험에 남기지 않는다)
end

-- ⑥ 진짜 서버 · 화면: 서버가 덮으면 화면의 표도 같은 값(Workspace 속성 LuneTune)
do
	local g = SCREEN_GAME({ seed = 287, who = "riven" })
	local LT = g.sreq("ServerScriptService/server/lune/modules/liveTune")
	local sC = g.sreq("ReplicatedStorage/shared/lune/data/combat.generated")
	local cC = g.creq("ReplicatedStorage/shared/lune/data/combat.generated")
	expect(sC ~= cC, "서버와 화면은 표를 따로 가진다(틀이 진짜처럼 둘로 나뉘었는지)")
	local base = cC.rules.dmgScale
	LT.use({ ["combat.rules.dmgScale"] = base * 1.1 })
	g.rig.run(0.1)
	eq(sC.rules.dmgScale, base * 1.1, "서버의 표")
	eq(cC.rules.dmgScale, base * 1.1, "화면의 표도 같은 값")
	LT.use({})
	g.rig.run(0.1)
	eq(cC.rules.dmgScale, base, "지우면 화면도 처음 값")
	eq(#g.rig.errors, 0, "화면 · 서버 오류 없음")
end
