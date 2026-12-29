-- 길드 마크의 셈(2026-12-30 S908 — 사용자 "길드마크 만들어서 …" · "달돈 받자 처음 만들때랑 바꿀때 5000만달돈"). 자료 = data/guildmark.generated.luau(공방 js/lune/design/guildmark.js).
--  마크는 고른 번호 일곱을 쉼표로 이은 짧은 글 하나다: 「바탕,바탕 색,나누기,둘째 색,무늬,무늬 색,테두리」(예 "1,13,1,0,1,5,1" = 둥근 남색 바탕에 금색 초승달).
--   바탕 0 = 없음(무늬만 — 바탕 색 · 나누기 · 둘째 색도 0 · 테두리는 늘 있다) · 나누기 1 = 한 색(둘째 색 0) · 테두리 1 = 있음 · 0 = 없음
--  이 글이 길드의 문서(doc.mark) · 캐릭터(hero.gmark — 이름 gname 곁) · 이름표(Who의 gmark)로 그대로 오간다. 사람이 올린 그림은 없다 → 받은 글은 늘 clean으로 거른다.
local D = require(script.Parent.Parent.data["guildmark.generated"])

local GuildMark = {}
GuildMark.DATA = D
GuildMark.COST = D.cost
local P, S, DIV, COL = #D.plates, #D.symbols, D.divs, #D.colors
GuildMark.COUNT = { plates = P, symbols = S, divs = DIV, colors = COL }

local function int(v: any, lo: number, hi: number): number?
	local n = tonumber(v)
	return if n and n == math.floor(n) and n >= lo and n <= hi then n else nil
end

-- 고른 것들의 표 { b, c1, d, c2, s, sc, line }를 말이 되는 꼴로(쓰지 않는 칸은 0) — 틀린 것이 있으면 nil
local function tidy(b: any, c1: any, d: any, c2: any, s: any, sc: any, line: any)
	local t = { b = int(b, 0, P), s = int(s, 1, S), sc = int(sc, 1, COL), line = int(line, 0, 1), c1 = 0, d = 0, c2 = 0 }
	if not t.b or not t.s or not t.sc or not t.line then
		return nil
	end
	if t.b == 0 then
		t.line = 1
		return t
	end
	local a, div = int(c1, 1, COL), int(d, 1, DIV)
	if not a or not div then
		return nil
	end
	t.c1, t.d = a, div
	if div > 1 then
		local two = int(c2, 1, COL)
		if not two then
			return nil
		end
		t.c2 = two
	end
	return t
end
-- 글 → 표(틀렸으면 nil)
function GuildMark.parse(v: any)
	if typeof(v) ~= "string" or #v > 24 then
		return nil
	end
	local q = {}
	for part in string.gmatch(v, "[^,]+") do
		if not string.match(part, "^%d+$") then
			return nil
		end
		table.insert(q, tonumber(part))
	end
	if #q ~= 7 then
		return nil
	end
	return tidy(q[1], q[2], q[3], q[4], q[5], q[6], q[7])
end
-- 표 → 글(틀렸으면 nil)
function GuildMark.pack(t: any): string?
	local q = if typeof(t) == "table" then tidy(t.b, t.c1, t.d, t.c2, t.s, t.sc, t.line) else nil
	return if q then table.concat({ q.b, q.c1, q.d, q.c2, q.s, q.sc, q.line }, ",") else nil
end
-- 밖에서 온 글을 거른다: 말이 되면 가지런한 글 · 아니면 nil
function GuildMark.clean(v: any): string?
	local t = GuildMark.parse(v)
	return if t then GuildMark.pack(t) else nil
end

-- 그림판의 칸(0부터): 바탕 → 바탕마다 나누기 2부터의 둘째 색 겹 → 무늬(테두리 있음) → 무늬(테두리 없음)
function GuildMark.plateCell(b: number): number
	return b - 1
end
function GuildMark.divCell(b: number, d: number): number
	return P + (b - 1) * (DIV - 1) + (d - 2)
end
function GuildMark.symbolCell(s: number, line: number): number
	return P * DIV + (if line == 1 then 0 else S) + (s - 1)
end
-- 칸 → 그림판의 자리(왼쪽 위)
function GuildMark.cellAt(i: number): (number, number)
	return (i % D.cols) * D.cell, math.floor(i / D.cols) * D.cell
end

-- 그리는 법: { w, h = 마크의 폭 · 높이(점), layers = { { cell 칸, color 색 번호, x, y = 그 칸의 왼쪽 위(마크의 왼쪽 위에서 점) } … }(뒤에서부터) }
--  그림은 칸의 한가운데(내림)에 있다. 무늬는 바탕의 한가운데에서 up만큼 옮기되 바탕(무늬가 더 크면 무늬)의 위아래를 넘지 않는다(시안 mock2.py의 mark와 같은 셈)
--  plain = 바탕만(무늬 없이 — 「길드 마크」 창의 모양 · 나누기 칸)
function GuildMark.layout(t: any, plain: boolean?)
	local C = D.cell
	local sw, sh = D.symbols[t.s][1], D.symbols[t.s][2]
	local sym = { cell = GuildMark.symbolCell(t.s, t.line), color = t.sc, x = 0, y = 0 }
	if t.b == 0 then
		sym.x, sym.y = -((C - sw) // 2), -((C - sh) // 2)
		return { w = sw, h = sh, layers = { sym } }
	end
	local pw, ph = D.plates[t.b][1], D.plates[t.b][2]
	if plain then
		sw, sh = 0, 0
	end
	local w, h = math.max(pw, sw), math.max(ph, sh)
	local px, py = (w - pw) // 2 - (C - pw) // 2, (h - ph) // 2 - (C - ph) // 2
	local layers = { { cell = GuildMark.plateCell(t.b), color = t.c1, x = px, y = py } }
	if t.d > 1 then
		table.insert(layers, { cell = GuildMark.divCell(t.b, t.d), color = t.c2, x = px, y = py })
	end
	if plain then
		return { w = w, h = h, layers = layers }
	end
	local top = math.min(math.max(0, (h - sh) // 2 + D.up[t.b]), h - sh)
	sym.x, sym.y = (w - sw) // 2 - (C - sw) // 2, top - (C - sh) // 2
	table.insert(layers, sym)
	return { w = w, h = h, layers = layers }
end

return GuildMark
