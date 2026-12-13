-- 게시하지 않고 숫자 바꾸기(실시간 숫자 — 2026-12-13 S744 · 사용자: "라이브서버에서 지금은 작은 수치변동도 퍼블리시하고 서버를 껐다켜야 적용되는데
--  간단하게 바로 적용할수있는 방법도 만들어보고"). 서버(server/lune/modules/liveTune.luau)와 화면(client/lune/boot.luau의 맨 위)이 같은 셈으로 덮는다.
--
--  무엇을: Creator Hub → 이 경험 → Configs의 열쇠 「lune_tune」(JSON) 하나에 「이름 = 값」을 적으면, 지금 열린 서버들이 몇 초 ~ 5분 안에 읽어
--   shared/lune/data/*.generated.luau(공방이 내보낸 표)의 그 칸을 덮어쓴다. 서버가 덮은 목록을 Workspace의 속성 LuneTune으로 화면들에 건네고,
--   화면도 제 표를 같은 값으로 덮는다(스킬 창의 % · 상점의 값이 서버와 같게).
--  이름: 「표.칸.칸…」 — 표 = data 폴더의 파일 이름에서 .generated를 뺀 것(combat · numbers · items · quests · event · winter …), 칸 = 그 표 안의 이름(배열은 1부터의 번호).
--   예: {"combat.rules.dmgScale": 1.1, "numbers.XPRULE.partyMax": 4, "numbers.XP_CUT.1.k": 0.8}
--  받는 것: 숫자 칸에 숫자 · 참/거짓 칸에 참/거짓(제가 정한 것 — 글자 · 표 · 새 칸은 받지 않는다: 오타 하나가 칸을 새로 만들거나 표를 통째로 바꾸지 않게).
--   없는 이름 · 다른 갈래의 값 · 숫자가 아닌 수(NaN · 무한) · lang_ 표(말 — 번역 길이 따로 있다)는 거절하고 서버의 출력 창에 까닭을 적는다.
--  지우면: 목록에서 빠진 이름은 처음 값(게시된 판의 값)으로 돌아간다.
--  언제 듣나: 쓸 때마다 표에서 읽는 값(대부분 — 피해 % · 몬스터 체력 · 값 · 확률)은 바로. 모듈을 처음 불러올 때 한 번 읽어 두는 값은 새로 열리는 서버 · 새로 들어온 화면부터
--   (서버는 다른 모듈보다 먼저 덮고 연다 — 그래서 새 서버에서는 모든 값이 듣는다).
--  게시와의 관계: 여기서 바꾼 값을 공방(dino-workshop)의 설계에도 옮겨 게시했으면 이 목록에서 그 줄을 지운다(남겨 두면 계속 이 값이 이긴다).
local Tune = {}

Tune.KEY = "lune_tune" -- ConfigService의 열쇠
Tune.ATTR = "LuneTune" -- Workspace 속성(서버 → 화면): 「이름=값」 줄들
Tune.MAX = 200 -- 한 번에 받는 줄 수

local DATA = script.Parent.Parent.data
local orig = {} -- 이름 → 처음 값(게시된 판의 값)
local cur = {} -- 이름 → 지금 덮은 값
local roots = {} -- 표 이름 → 표

local function rootOf(name: string)
	if roots[name] ~= nil then
		return roots[name] or nil
	end
	local t = nil
	if name:match("^[%w_]+$") and not name:match("^lang_") then
		local ok, v = pcall(function()
			return require(DATA[name .. ".generated"]) :: any
		end)
		if ok and typeof(v) == "table" then
			t = v
		end
	end
	roots[name] = t or false
	return t
end

-- 이름 → (그 칸을 가진 표, 칸 이름, 지금 값) 또는 (nil, 까닭)
function Tune.resolve(path: string): (any, any, any)
	if typeof(path) ~= "string" or #path == 0 or #path > 200 then
		return nil, "이름이 비었거나 너무 길다"
	end
	local parts = string.split(path, ".")
	if #parts < 2 then
		return nil, "「표.칸」 꼴이 아니다"
	end
	local t = rootOf(parts[1])
	if not t then
		return nil, ("표 「%s」가 없다(data 폴더의 .generated 표 · lang_ 표는 받지 않는다)"):format(parts[1])
	end
	for i = 2, #parts do
		local seg: any = parts[i]
		if typeof(t) ~= "table" then
			return nil, ("「%s」 앞이 표가 아니다"):format(seg)
		end
		local key: any = seg
		if t[seg] == nil and tonumber(seg) ~= nil and t[tonumber(seg)] ~= nil then
			key = tonumber(seg)
		end
		if t[key] == nil then
			return nil, ("「%s」라는 칸이 없다"):format(seg)
		end
		if i == #parts then
			return t, key, t[key]
		end
		t = t[key]
	end
	return nil, "?"
end

local function finite(v: number): boolean
	return v == v and v ~= math.huge and v ~= -math.huge
end

-- 그 이름에 그 값을 넣어도 되는가 → (true) 또는 (false, 까닭)
function Tune.check(path: string, value: any): (boolean, string?)
	local t, key, now = Tune.resolve(path)
	if t == nil then
		return false, key
	end
	local old = if orig[path] ~= nil then orig[path] else now
	if typeof(old) == "number" then
		if typeof(value) ~= "number" or not finite(value) then
			return false, "숫자 칸에는 숫자만"
		end
	elseif typeof(old) == "boolean" then
		if typeof(value) ~= "boolean" then
			return false, "참/거짓 칸에는 true · false만"
		end
	else
		return false, ("%s 칸은 바꾸지 않는다(숫자 · 참/거짓만)"):format(typeof(old))
	end
	return true, nil
end

-- 목록 전체를 지금의 덮개로 → (덮은 이름들, 거절 { 이름, 까닭 }, 되돌린 이름들). 목록에서 빠진 이름은 처음 값으로 돌아간다
function Tune.apply(map: any)
	local done, bad, back = {}, {}, {}
	map = if typeof(map) == "table" then map else {}
	local want = {}
	local n = 0
	for path, value in map do
		n += 1
		if n > Tune.MAX then
			table.insert(bad, { tostring(path), ("한 번에 %d줄까지"):format(Tune.MAX) })
			continue
		end
		local ok, why = Tune.check(path, value)
		if ok then
			want[path] = value
		else
			table.insert(bad, { tostring(path), why or "?" })
		end
	end
	for path in table.clone(cur) do
		if want[path] == nil then
			local t, key = Tune.resolve(path)
			if t ~= nil then
				t[key] = orig[path]
			end
			cur[path], orig[path] = nil, nil
			table.insert(back, path)
		end
	end
	for path, value in want do
		local t, key, now = Tune.resolve(path)
		if orig[path] == nil then
			orig[path] = now
		end
		if now ~= value or cur[path] == nil then
			t[key] = value
			table.insert(done, path)
		end
		cur[path] = value
	end
	table.sort(done)
	table.sort(back)
	table.sort(bad, function(a, b)
		return a[1] < b[1]
	end)
	return done, bad, back
end

function Tune.current()
	return table.clone(cur)
end

function Tune.original(path: string): any
	return orig[path]
end

-- 서버 → 화면: 「이름=값」 줄들(JSON을 쓰지 않는다 — 숫자 · 참/거짓뿐이라 이것으로 넉넉하다)
function Tune.encode(map): string
	local lines = {}
	for path, value in map do
		local v = if typeof(value) == "number" then string.format("%.17g", value) else tostring(value)
		table.insert(lines, path .. "=" .. v)
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

function Tune.decode(text: any)
	local map = {}
	if typeof(text) ~= "string" then
		return map
	end
	for _, line in string.split(text, "\n") do
		local path, v = line:match("^([^=]+)=(.*)$")
		if path then
			if v == "true" then
				map[path] = true
			elseif v == "false" then
				map[path] = false
			elseif tonumber(v) ~= nil then
				map[path] = tonumber(v)
			end
		end
	end
	return map
end

-- 화면: 서버가 건넨 목록을 지금 · 앞으로 바뀔 때마다 덮는다(client/lune/boot.luau의 맨 위 — 다른 모듈보다 먼저)
function Tune.client(ws: any?)
	local w = ws or workspace
	local function pull()
		local ok, err = pcall(function()
			Tune.apply(Tune.decode(w:GetAttribute(Tune.ATTR)))
		end)
		if not ok then
			warn("[실시간 숫자] 화면에서 덮지 못함: " .. tostring(err))
		end
	end
	pull()
	pcall(function()
		w:GetAttributeChangedSignal(Tune.ATTR):Connect(pull)
	end)
end

-- (시험만) 처음 값으로 모두 돌린다
function Tune.reset()
	Tune.apply({})
	table.clear(roots)
end

return Tune
