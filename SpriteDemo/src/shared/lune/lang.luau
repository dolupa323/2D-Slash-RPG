-- 언어(2026-10-27 사용자 "한국어유저가 아닌 유저들이 들어왔을때 모든게 영문번역 되어야해 서비스제공이 누락사안없이").
--  화면이 그리는 글을 그리기 바로 전에 바꾼다(client/modules/ui/pixelText의 SetTranslator · 입력칸의 안내 · 채팅 알림).
--  게임의 셈과 서버는 한국어 그대로다 — 서버가 보낸 글도 화면이 여기서 바꾼다. 영문은 공방 lang/en.json → data/lang_en.generated.luau.
--  바꾸는 차례(Lang.t):
--   ① 한글이 없으면 그대로 ② 열쇠 = 숫자를 「#」로 바꾼 글 — 사전에 있으면 영문의 「#」에 숫자를 차례로 넣는다(「#2」처럼 번호가 있으면 그 번째)
--   ③ 틀(%s · %d · {이름}이 든 글 — 코드가 string.format · Format.fill로 채운 것): 틀에 맞으면 채운 값도 바꿔 영문 틀의 {1} {2} …(자리의 차례)에 넣는다 — 틀의 숫자(#)는 영문의 「#」에
--   ④ 나누기: 「 · 」 「 — 」 줄바꿈 … 으로 이은 글은 조각마다 바꿔 다시 잇는다 ⑤ 못 바꾸면 그대로 두고 Lang.missing에 적는다(시험이 본다)
--  2026-11-16(사용자: "영어 번역 문제생긴게 있어 누락된게 꽤있다"): 한글이 남는 답(반만 바뀐 글)은 버금으로 두고 다른 길을 더 본다 —
--   전에는 틀이 헐겁게 먼저 맞으면(「%s — %s로 가는 %s」가 「초승달 마을의 「선장 — 은달 항구로 가는 배」」를 통째로 잡는다) 반만 바뀐 채 끝났다.
--   차례: 틀마다(한글이 남지 않는 첫 답) → 나누기 → 낱말 묶음 → 앞뒤 조각. 어느 길도 다 바꾸지 못하면 처음 나온 버금(사람의 이름이 든 글이 이렇다).
--   이음표로 시작하는 열쇠(「 · 보스가 아닌 적에게는 {x}배」 — 코드가 뒤에 붙이는 조각)는 이음표를 뗀 열쇠로도 둔다(나눈 조각이 혼자서도 바뀌게).
local Lang = {}
Lang.code = "ko"
Lang.missing = {} :: { [string]: boolean }

local D = nil -- 사전(처음 쓸 때 읽는다 — 한국어로만 노는 사람은 읽지 않는다)
local templates = nil :: { any }?
local fragPre, fragSuf = {} :: { any }, {} :: { any } -- 앞 조각 · 뒤 조각(load가 채운다)
local memo = {} :: { [string]: string }
local memoN = 0
-- 한 글을 바꾸는 데 쓰는 일의 끝(2026-12-10 — 크리에이터 대시보드 오류 보고: lang:218 · 229 · 264 · 300 · 307의 「Script timeout: exhausted allowed execution time」가
--  12-08부터 하루 스무 번 넘게 — 폰이 15초 넘게 멈췄다가 끊겼다): 사전에 없는 긴 한국어 글(사람이 지은 이름 · 길드의 글 …)은 틀 · 나누기 · 낱말 묶음을 모두 거쳐
--  글이 길수록 제곱으로 오래 걸렸다(60낱말 = PC에서 0.17초 · 폰은 몇 배). one()이 본 글의 길이(바이트)를 더해 이 끝을 넘으면 더 찾지 않는다(그때까지 나온 버금 · 없으면 그대로).
--  게임 자료의 글은 가장 많이 든 것이 3,447 — 끝은 그 6배쯤(제가 정한 것)
Lang.BUDGET = 20000
local work = 0
Lang.cut = {} :: { [string]: boolean } -- 끝에 닿아 그만둔 글(시험이 본다)

local function hasHangul(s: string): boolean
	return string.find(s, "[\234-\237][\128-\191][\128-\191]") ~= nil or string.find(s, "\227\132[\177-\191]") ~= nil or string.find(s, "\227\133[\128-\163]") ~= nil
end
Lang.hasHangul = hasHangul

-- 숫자를 「#」로(끝에 붙은 . , 는 숫자에 넣지 않는다) — 공방 tools/lang_keys.mjs의 normKey와 같은 셈
local function norm(s: string): (string, { string })
	local vals = {}
	local out = string.gsub(s, "%d[%d%.,]*", function(m)
		local tail = string.match(m, "[%.,]+$") or ""
		table.insert(vals, string.sub(m, 1, #m - #tail))
		return "#" .. tail
	end)
	return out, vals
end
Lang.norm = norm

-- 영문에 숫자를 넣는다: 「#」 = 다음 숫자 · 「#2」 = 두 번째 숫자
local function refill(en: string, vals: { string }): string
	local i = 0
	return (string.gsub(en, "#(%d?)", function(d)
		if d ~= "" then
			return vals[tonumber(d)] or ""
		end
		i += 1
		return vals[i] or "#"
	end))
end

local MAGIC = "[%^%$%(%)%%%.%[%]%*%+%-%?]"
local NUMPAT = "(%-?[%d%.,]+[KMB]?~?[%d%.,]*[KMB]?)" -- (숫자 자리: 큰 수는 영문에서 K · M · B가 붙는다 — format.short · 2026-12-10: 「1~5」처럼 범위도 한 자리 — 주간 보스 창의 「윤슬 조각 1~5개」가 틀 「{item} {n}개」에 맞지 않아 모든 길을 다 찾았다(PC에서도 10분 넘게))
local NUMSLOT = { n = true, lv = true, pct = true, max = true, a = true, b = true, cap = true, days = true, fee = true, hi = true, lo = true, hp = true, job = true, level = true, m = true, month = true, need = true, p = true, power = true, price = true, ratio = true, s = true, today = true, left = true, sec = true } -- (sec: 2026-12-07 S670 윷놀이 「{sec}초」 — 글 자리로 보면 「Narae 승리! · 13초 …」의 앞 글까지 잡아 영문이 뒤섞였다)
-- 언어마다 사전(2026-12-06 S663 — 사용자 "인게임 언어전환 태국어,스페인어 만들고"): 영문 사전을 바탕으로 그 언어의 번역을 덮는다 —
--  번역이 아직 없는 글(새로 더한 글 · 검사를 못 지난 글)은 영문으로 보인다. 공방 lang/loc → tools/lang_export.mjs가 lang_<언어>.generated.luau를 쓴다
local loadedCode = nil :: string?
local function load()
	if D and loadedCode == Lang.code then
		return
	end
	loadedCode = Lang.code
	local words = table.clone(require(script.Parent.data["lang_en.generated"]).words)
	local mod = if Lang.code ~= "en" then script.Parent.data:FindFirstChild("lang_" .. Lang.code .. ".generated") else nil
	if mod then
		for k, v in require(mod :: any).words do
			words[k] = v
		end
	end
	D = { words = words }
	-- 말하는 사람 표시(「@hero 말」 — 대화창 client/lune/ui/talk.luau의 Talk.speaker가 떼고 그린다)를 뗀 열쇠도 둔다(2026-10-27)
	local extra = {}
	for ko, en in D.words do
		local who, rest = string.match(ko, "^@([%w_]+) (.+)$")
		if who then
			extra[rest] = string.match(en, "^@[%w_]+ (.+)$") or en
		end
	end
	-- 이음표로 시작하거나 끝나는 열쇠(코드가 붙이는 조각): 이음표를 뗀 열쇠도 둔다(2026-11-16) — 영문도 같은 이음표로 시작 · 끝날 때만
	for _, sep in { " · ", " — ", " / ", ", " } do
		for ko, en in D.words do
			if #ko > #sep and #en > #sep then
				if string.sub(ko, 1, #sep) == sep and string.sub(en, 1, #sep) == sep then
					extra[string.sub(ko, #sep + 1)] = string.sub(en, #sep + 1)
				elseif string.sub(ko, -#sep) == sep and string.sub(en, -#sep) == sep then
					extra[string.sub(ko, 1, #ko - #sep)] = string.sub(en, 1, #en - #sep)
				end
			end
		end
	end
	for k, v in extra do
		if D.words[k] == nil then
			D.words[k] = v
		end
	end
	local list = {}
	for ko, en in D.words do
		if string.find(ko, "%%[sdif]") or string.find(ko, "%%%.%d+f") or string.find(ko, "{[%w_:]+}") then
			-- 틀을 패턴으로: 자리(%s · %d · %.1f · {이름})와 숫자(#)는 붙잡고, 나머지는 글자 그대로
			-- 숫자 자리: %d · %.1f와 숫자를 뜻하는 이름({n} · {lv} · {pct} …)은 숫자만(큰 수의 K · M · B · 만 · 억까지) — 글 자리끼리 빈칸으로 붙어 있어도 갈라 잡게
			local pat, wide, kinds, i = { "^" }, { "^" }, {}, 1
			while i <= #ko do
				local slot = string.match(ko, "^%%%.%d+f", i) or string.match(ko, "^%%[sdif]", i) or string.match(ko, "^{[%w_:]+}", i)
				if string.sub(ko, i, i + 1) == "%%" then
					-- string.format의 「%%」 = 화면의 「%」 한 글자(2026-11-16: 전에는 두 글자로 보아 「%d%%가 되면 받는다」 같은 틀이 영영 맞지 않았다)
					table.insert(pat, "%%")
					table.insert(wide, "%%")
					i += 2
				elseif slot then
					local numeric = (string.find(slot, "^%%") and not string.find(slot, "s$")) or NUMSLOT[string.match(slot, "^{([%w_]+)}$") or ""]
					table.insert(pat, if numeric then NUMPAT else "(.-)")
					table.insert(wide, if numeric then NUMPAT else "(.+)")
					table.insert(kinds, "p")
					i += #slot
				else
					local ch = string.sub(ko, i, i)
					local piece = if ch == "#" then "(%-?[%d%.,]+)" else (string.gsub(ch, MAGIC, "%%%0"))
					if ch == "#" then
						table.insert(kinds, "n")
					end
					table.insert(pat, piece)
					table.insert(wide, piece)
					i += 1
				end
			end
			table.insert(pat, "$")
			table.insert(wide, "$")
			table.insert(list, { pat = table.concat(pat), wide = table.concat(wide), en = en, kinds = kinds, len = #ko })
		end
	end
	table.sort(list, function(a, b) -- 긴 틀부터(짧은 틀이 긴 글을 먼저 잡지 않게)
		return a.len > b.len
	end)
	templates = list
	-- 조각(코드가 이어 붙이는 글 — 「주민: 」 .. 이름들 · 이름 .. 「 (부서짐)」): 빈칸 · 쌍점 · 마침표로 끝나는 열쇠는 앞 조각, 빈칸으로 시작하는 열쇠는 뒤 조각(2026-10-27)
	local pre, suf = {}, {}
	for ko, en in D.words do
		if #ko >= 4 and not string.find(ko, "[%%{#]") then
			local last, first = string.sub(ko, -1), string.sub(ko, 1, 1)
			if last == " " or last == ":" or last == "." then
				table.insert(pre, { ko = ko, en = en })
			end
			if first == " " then
				table.insert(suf, { ko = ko, en = en })
			end
		end
	end
	table.sort(pre, function(a, b)
		return #a.ko > #b.ko
	end)
	table.sort(suf, function(a, b)
		return #a.ko > #b.ko
	end)
	fragPre, fragSuf = pre, suf
end

-- 앞뒤에 붙은 것(빈칸 · 괄호 · 꺾쇠 · 마침표 …)을 떼어 본다 — 여러 바이트 글자는 바이트 묶음으로 다루지 않는다(한글을 반쪽 내지 않게)
local EDGE_HEAD = { " ", "(", "[", "「", "『", "\"", "'", "\n" }
local EDGE_TAIL = { " ", ")", "]", "」", "』", "\"", "'", ".", "!", "?", "…", "\n", ":" }
local function strip(s: string): (string, string, string)
	local head, tail = "", ""
	local moved = true
	while moved do
		moved = false
		for _, e in EDGE_HEAD do
			if #s > #e and string.sub(s, 1, #e) == e then
				head ..= e
				s = string.sub(s, #e + 1)
				moved = true
			end
		end
	end
	moved = true
	while moved do
		moved = false
		for _, e in EDGE_TAIL do
			if #s > #e and string.sub(s, -#e) == e then
				tail = e .. tail
				s = string.sub(s, 1, #s - #e)
				moved = true
			end
		end
	end
	return head, s, tail
end

local translate
local try -- (아래에서 채운다 — 틀의 채운 값을 바꿀 때 쓴다)
-- 한 조각(나누지 않고): 사전 → 앞뒤를 뗀 사전 → 틀
local function one(s: string): string?
	work += #s
	if work > Lang.BUDGET then
		return nil
	end
	local key, vals = norm(s)
	local en = D.words[key]
	if en then
		return refill(en, vals)
	end
	local head, body, tail = strip(s)
	if body ~= s and body ~= "" then
		local k2, v2 = norm(body)
		local e2 = D.words[k2]
		if e2 then
			return head .. refill(e2, v2) .. tail
		end
	end
	-- 틀: 짧게 잡아 본 뒤, 채운 값 가운데 바뀌지 않는 한글이 있으면 길게 잡아 다시(「{name} {n}마리」 — 「포자 주머니 8마리」를 「포자」 · 「주머니 8」로 가르지 않게)
	local function fill(t, caps): (string, boolean)
		local slots, nums, clean = {}, {}, true
		for i, kind in t.kinds do
			if kind == "p" then
				table.insert(slots, caps[i])
			else
				table.insert(nums, caps[i])
			end
		end
		local out = string.gsub(t.en, "{(%d+)}", function(d) -- (%d+ — 자리가 열 개를 넘는 틀의 {10} {11} …: 2026-11-16)
			local v = slots[tonumber(d)]
			if not v then
				return ""
			end
			local e = try(v)
			if not e then
				clean = false -- (사람의 이름처럼 사전에 없는 것은 그대로 둔다 — 못 바꾼 것으로 적지 않는다)
			end
			return e or v
		end)
		return refill(out, nums), clean
	end
	-- 한글이 남지 않는 첫 답을 고른다 — 없으면 처음 맞은 틀의 답(버금: 사람의 이름처럼 사전에 없는 것이 든 글). 2026-11-16: 전에는 처음 맞은 틀에서 끝났다
	local second = nil :: string?
	for _, t in templates :: { any } do
		local caps = table.pack(string.match(s, t.pat))
		if caps.n > 0 and caps[1] ~= nil then
			local out, clean = fill(t, caps)
			if clean and not hasHangul(out) then
				return out
			end
			local caps2 = table.pack(string.match(s, t.wide))
			if caps2.n > 0 and caps2[1] ~= nil then
				local out2, clean2 = fill(t, caps2)
				if clean2 and not hasHangul(out2) then
					return out2
				end
			end
			second = second or out
		end
	end
	return second
end

local SEPS = { "\n", " · ", " — ", " / ", " → ", ": ", ", " }

-- 칸에 안 드는 글의 짧은 말을 찾는 열쇠의 머리(pixelText.SHORT와 같다)
Lang.SHORT = "@short "

-- 바꾸지 않는 글: 제 말로 적는 언어 이름(설정 창의 「한국어」 — 어느 언어에서도 그대로)
Lang.KEEP = { ["한국어"] = true } :: { [string]: boolean }

-- 빈칸으로 이은 낱말들(코드가 붙인 이름 — 「빼어난 Lv.20 큰 도끼」): 앞에서부터 가장 긴 낱말 묶음이 사전에 있는 것을 고른다(「큰 도끼」를 「큰」 · 「도끼」로 쪼개지 않게)
local function byWords(s: string): string?
	local words = string.split(s, " ")
	if #words < 2 then
		return nil
	end
	local out, i = {}, 1
	while i <= #words do
		local took, upto = nil, i
		for j = #words, i, -1 do
			local piece = table.concat(words, " ", i, j)
			local e = if hasHangul(piece) then one(piece) else (if j == i then piece else nil)
			if e and not hasHangul(e) then -- (낱말 묶음은 다 바뀐 것만 — 틀이 이름 자리를 못 바꾼 채 돌려준 것은 받지 않는다)
				took, upto = e, j
				break
			end
		end
		if not took then
			return nil
		end
		table.insert(out, took)
		i = upto + 1
	end
	return table.concat(out, " ")
end

-- 못 바꾸면 nil(적지 않는다 — 맨 위의 translate만 Lang.missing에 적는다)
try = function(s: string): string?
	if Lang.KEEP[s] or not hasHangul(s) then
		return s
	end
	local hit = memo[s]
	if hit and not hasHangul(hit) then
		return hit
	end
	if work > Lang.BUDGET then
		return nil -- (끝에 닿았다 — 위 Lang.BUDGET)
	end
	-- 답을 고른다(2026-11-16): 한글이 남지 않는 답이 나오면 그것 — 한글이 남는 답(반만 바뀐 글)은 버금으로 두고 다음 길을 더 본다
	local second = nil :: string?
	local function take(c: string?): string?
		if c == nil then
			return nil
		end
		if not hasHangul(c) then
			return c
		end
		second = second or c
		return nil
	end
	local out = take(one(s))
	if not out then
		-- 이은 글: 조각마다 바꿔 다시 잇는다(한 조각이라도 못 바꾸면 다음 나누기로)
		for _, sep in SEPS do
			if string.find(s, sep, 1, true) then
				local parts, ok = {}, true
				for piece in (s .. sep):gmatch("(.-)" .. string.gsub(sep, MAGIC, "%%%0")) do
					local p = try(piece)
					if not p then
						ok = false
						break
					end
					table.insert(parts, p)
				end
				if ok then
					out = take(table.concat(parts, sep))
					if out then
						break
					end
				end
			end
		end
	end
	if not out and string.find(s, " ", 1, true) then
		out = take(byWords(s))
	end
	if not out then
		-- 앞 조각 + 나머지 · 나머지 + 뒤 조각(나머지도 바뀌어야 한다)
		for _, f in fragPre do
			if #s > #f.ko and string.sub(s, 1, #f.ko) == f.ko then
				local rest = try(string.sub(s, #f.ko + 1))
				if rest then
					out = take(f.en .. rest)
					if out then
						break
					end
				end
			end
		end
	end
	if not out then
		for _, f in fragSuf do
			if #s > #f.ko and string.sub(s, -#f.ko) == f.ko then
				local head = try(string.sub(s, 1, #s - #f.ko))
				if head then
					out = take(head .. f.en)
					if out then
						break
					end
				end
			end
		end
	end
	out = out or second
	if out and work <= Lang.BUDGET then -- (끝에 닿은 뒤의 답은 외우지 않는다 — 그 조각만 따로 그릴 때는 처음부터 다 찾게)
		memoN += 1
		if memoN > 20000 then
			table.clear(memo)
			memoN = 0
		end
		memo[s] = out
	end
	return out
end

translate = function(s: string): string
	if Lang.code == "ko" or s == "" or Lang.KEEP[s] or not hasHangul(s) then
		return s
	end
	-- 한 번 바꾼 글은 다시 찾지 않는다 — 못 바꿔 그대로 둔 글도(2026-12-10: 전에는 위 try가 한글이 남는 답을 건너뛰어, 못 바꾼 글은 그릴 때마다
	--  처음부터 다시 찾았다 — 한 칸을 그리는 데 줄이기 · 재기 · 나누기로 6~7번)
	local hit = memo[s]
	if hit then
		return hit
	end
	load()
	if string.sub(s, 1, #Lang.SHORT) == Lang.SHORT then
		-- 칸에 안 드는 글의 짧은 말(pixelText.Shorten — 2026-12-06 S663): 사전에 그대로 있는 열쇠만(열쇠 27개 모두 자리 · 숫자가 없다).
		--  틀 · 나누기로 찾지 않는다(2026-12-10: 긴 스킬 설명의 「@short …」가 일의 끝까지 찾았다 — 시험 114)
		local en = D.words[s]
		if not en then
			Lang.missing[s] = true
		end
		memo[s] = en or s
		memoN += 1
		return en or s
	end
	work = 0
	local out = try(s)
	if work > Lang.BUDGET and string.find(s, " · ", 1, true) then
		-- 끝에 닿은 「 · 」로 이은 글(2026-12-10 S706 — 시험 202: 겨울 이벤트 버닝 보상 「Lv.30 장비 한 벌 ★5 · 물약 100 · 달가루 200 · 경험쿠폰 1개」가
		--  영문 화면에 한국어로 남았다): 통째로 틀에 맞추면 틀의 자리마다 남은 글을 다시 나누어 찾느라 끝에 닿았다. 조각마다 따로 한 번 더 —
		--  일의 끝을 처음으로 돌려 조각들이 함께 쓴다(더 드는 일은 많아야 Lang.BUDGET 한 번). 끝에 닿지 않은 글은 전과 같다
		work = 0
		local parts = {}
		for piece in (s .. " · "):gmatch("(.-) · ") do
			local p = try(piece)
			if not p or work > Lang.BUDGET then
				parts = nil
				break
			end
			table.insert(parts, p)
		end
		local whole = parts and table.concat(parts, " · ")
		out = whole or out -- (조각마다 다 찾은 답 — 사람의 이름처럼 그대로 둔 한글이 있어도 끝에 닿아 그만둔 답보다 낫다)
		if not whole or hasHangul(whole) then
			work = Lang.BUDGET + 1 -- (다 바뀌지 않았으면 끝에 닿은 글로 적는다)
		end
	end
	if work > Lang.BUDGET then
		Lang.cut[s] = true
	end
	if not out then
		Lang.missing[s] = true
		out = s
	end
	memoN += 1
	if memoN > 20000 then
		table.clear(memo)
		memoN = 0
	end
	memo[s] = out
	return out
end
Lang.t = translate

-- 화면이 그릴 수 있는 언어(2026-12-06 S663): 스페인어 = 글꼴의 덧붙인 글자판(á é ñ ¿ …) · 태국어 = 같은 판의 태국 글자(도트 글꼴 「Plain Pixel」, CC BY 4.0)
--  · 일본어(S664) = 같은 판의 가나 · 한자(갈무리에 있는 글자 — 사전에 쓰인 것만 판에 넣는다)
--  · 번체 중국어(2026-12-30 S918 "zh") = 따로 둔 글자판(kit.generated의 font.hant)
Lang.SUPPORTED = { ko = true, en = true, es = true, th = true, ja = true, zh = true } :: { [string]: boolean }

-- 언어를 정한다("ko" · "en" · "es" · "th" · "ja" · "zh"). 못 그리는 언어는 영문. 바꾸면 외워 둔 것을 비운다
function Lang.set(code: string)
	if not Lang.SUPPORTED[code] then
		code = "en"
	end
	if code ~= Lang.code then
		Lang.code = code
		table.clear(memo)
		memoN = 0
	end
end

-- 로블록스의 언어 설정(LocaleId · "ko-kr" · "es-mx" · "th-th" …)에서: 앞 두 글자가 그릴 수 있는 언어면 그것, 아니면 "en".
--  중국어(zh-tw · zh-hk · zh-cn …)는 모두 번체로(S918: 로블록스의 중국어는 zh-cn · zh-tw 둘뿐이라 싱가포르의 중국어 사용자는 zh-cn으로 온다 — 제가 정한 것)
--  설정 창에서 고른 것(choice: "auto" · "ko" · "en" · "es" · "th" · "ja" · "zh")이 있으면 그것(2026-12-06 S663 — 스페인어 · 태국어 · S664 일본어)
function Lang.pick(localeId: any, choice: any): string
	if typeof(choice) == "string" and choice ~= "auto" and Lang.SUPPORTED[choice] then
		return choice
	end
	local two = if typeof(localeId) == "string" then string.sub(string.lower(localeId), 1, 2) else ""
	return if Lang.SUPPORTED[two] then two else "en"
end

return Lang
