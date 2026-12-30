-- 가짜 로블록스 환경(테스트용) — tools/test/run.py가 이 파일 뒤에 모듈들과 테스트를 붙여 한 파일로 실행한다.
--  MODULES[경로] = 모듈 함수. 경로 = "ReplicatedStorage/shared/…" · "ServerScriptService/server/…".
--  req(경로)로 불러온다. 가짜 모듈로 바꾸려면 불러오기 전에 MOCK(경로, 값).
--  시간: clock.now(가짜 시계, os.clock이 이 값을 돌려준다) · advance(초)로 흘려보내면 task.delay · task.wait가 그때 실행된다.
MODULES = {}
local LOADED = {}

-- ---------- Vector2 ----------
local V2 = {}
V2.__index = function(t, k)
	if k == "Magnitude" then
		return math.sqrt(t.X * t.X + t.Y * t.Y)
	elseif k == "Unit" then
		local m = math.sqrt(t.X * t.X + t.Y * t.Y)
		return if m > 0 then setmetatable({ X = t.X / m, Y = t.Y / m }, V2) else setmetatable({ X = 0, Y = 0 }, V2)
	end
	return V2[k]
end
local function vec(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, V2)
end
V2.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b)
	if type(a) == "number" then return vec(a * b.X, a * b.Y) end
	if type(b) == "number" then return vec(a.X * b, a.Y * b) end
	return vec(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a, b)
	if type(b) == "number" then return vec(a.X / b, a.Y / b) end
	return vec(a.X / b.X, a.Y / b.Y)
end
V2.__unm = function(a) return vec(-a.X, -a.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
function V2.Dot(a, b) return a.X * b.X + a.Y * b.Y end
function V2.Lerp(a, b, t) return vec(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
local Vector2 = { new = vec, zero = vec(0, 0), one = vec(1, 1) }

-- ---------- Random(정해진 순서 — 테스트가 매번 같게) ----------
local Random = {}
function Random.new(seed)
	local s = (seed or 12345) % 2147483647
	local r = {}
	local function nextf()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	function r:NextNumber(a, b)
		local f = nextf()
		if a and b then return a + (b - a) * f end
		return f
	end
	function r:NextInteger(a, b)
		return a + math.floor(nextf() * (b - a + 1))
	end
	return r
end

-- ---------- 가짜 시계 · task ----------
clock = { now = 1000, base = 1700000000 } -- base = 검사의 날짜(바꾼 검사는 끝에 되돌린다 — 273)
local timers = {}
local task = {}
function task.delay(t, fn, ...)
	table.insert(timers, { at = clock.now + t, fn = fn, args = { ... } })
end
function task.spawn(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(err, 0) end
	return co
end
function task.defer(fn, ...) return task.spawn(fn, ...) end
function task.wait(t)
	local co = coroutine.running()
	t = t or 0.03
	table.insert(timers, { at = clock.now + t, co = co, waited = t })
	return coroutine.yield()
end
-- 시간을 흘려보낸다: 그 사이 예약된 것들을 시각 순서대로 실행
function advance(seconds)
	local target = clock.now + seconds
	while true do
		local best
		for i, tm in timers do
			if tm.at <= target and (not best or tm.at < timers[best].at) then best = i end
		end
		if not best then break end
		local tm = table.remove(timers, best)
		clock.now = math.max(clock.now, tm.at)
		if tm.co then
			local ok, err = coroutine.resume(tm.co, tm.waited)
			if not ok then error(err, 0) end
		else
			tm.fn(table.unpack(tm.args))
		end
	end
	clock.now = target
end
-- 시계를 건너뛴다(2026-12-12 S734): 하루 · 한 해 뒤를 만들 때. advance는 그 사이의 서버 반복 일을 모두 돌려 41번 시험의 「1년 뒤」 한 줄이 전체 검사의 절반 넘는 시간을 썼다.
--  기다리던 일은 건너뛴 뒤 한 번씩만 깨어난다(서버가 그동안 멎어 있었던 것과 같다).
function leap(seconds)
	clock.now += seconds
	advance(10)
end
local osMock = setmetatable({ clock = function() return clock.now end, time = function() return clock.base + math.floor(clock.now) end }, { __index = os })

-- ---------- 인스턴스 흉내(경로 노드) ----------
local nodeMeta = {}
local function node(path)
	return setmetatable({ __path = path }, nodeMeta)
end
local function exists(path)
	if MODULES[path] or LOADED[path] ~= nil then return true end
	local prefix = path .. "/"
	for p in MODULES do
		if string.sub(p, 1, #prefix) == prefix then return true end
	end
	return false
end
nodeMeta.__index = function(t, k)
	local path = rawget(t, "__path")
	if k == "Parent" then
		local parent = string.match(path, "^(.*)/[^/]+$")
		return node(parent or "")
	elseif k == "Name" then
		return string.match(path, "([^/]+)$")
	elseif k == "FindFirstChild" or k == "WaitForChild" then
		return function(_, name)
			local p = path .. "/" .. name
			return if exists(p) then node(p) else nil
		end
	elseif k == "GetChildren" then
		return function()
			local seen, out = {}, {}
			local prefix = path .. "/"
			for p in MODULES do
				if string.sub(p, 1, #prefix) == prefix then
					local child = string.match(string.sub(p, #prefix + 1), "^[^/]+")
					if not seen[child] then seen[child] = true; table.insert(out, node(prefix .. child)) end
				end
			end
			return out
		end
	elseif k == "IsA" then
		return function(_, class) return class == "ModuleScript" and MODULES[path] ~= nil end
	end
	return node(path .. "/" .. k)
end

local services = {}
local game = {}
function game:GetService(name)
	return services[name] or node(name)
end
-- 테스트가 가짜 서비스를 끼워 넣는다(Players · RunService 등)
function SERVICE(name, value) services[name] = value end

local function typeofMock(v)
	if type(v) == "table" then
		local mt = getmetatable(v)
		if mt == V2 then return "Vector2" end
		if mt == nodeMeta then return "Instance" end
		if rawget(v, "__type") then return rawget(v, "__type") end
	end
	return type(v)
end

local Color3 = { fromRGB = function(r, g, b) return { __type = "Color3", R = r / 255, G = g / 255, B = b / 255 } end, new = function(r, g, b) return { __type = "Color3", R = r, G = g, B = b } end,
	fromHex = function(hex) local h = hex:gsub("#", ""); assert(#h == 6 and h:match("^%x+$"), "색의 꼴이 틀렸다 " .. tostring(hex)); return { __type = "Color3", R = tonumber(h:sub(1, 2), 16) / 255, G = tonumber(h:sub(3, 4), 16) / 255, B = tonumber(h:sub(5, 6), 16) / 255, hex = "#" .. h:lower() } end }
local UDim2 = { fromOffset = function(x, y) return { X = { Offset = x, Scale = 0 }, Y = { Offset = y, Scale = 0 } } end, new = function(xs, xo, ys, yo) return { X = { Offset = xo, Scale = xs }, Y = { Offset = yo, Scale = ys } } end, fromScale = function(xs, ys) return { X = { Offset = 0, Scale = xs }, Y = { Offset = 0, Scale = ys } } end }
local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end }) end })
-- 만든 것의 사건(MouseEnter · Activated …)은 읽는 순간 가짜 신호가 된다(2026-10-18 — 화면 모듈을 화면 없이 돌릴 때: Connect로 받아 두고 테스트가 Fire로 부른다)
local SIGNALS = { MouseEnter = true, MouseLeave = true, Activated = true, InputBegan = true, InputEnded = true, InputChanged = true, MouseButton1Click = true, MouseButton1Down = true, FocusLost = true, Changed = true }
local function signalMock()
	local sig = { fns = {} }
	function sig:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end }
	end
	function sig:Fire(...)
		for _, f in self.fns do
			f(...)
		end
	end
	return sig
end
CREATED = {} -- 화면 모듈이 Instance.new로 만든 것들(테스트가 이름으로 찾아 사건을 부른다 — RESET이 비운다)
-- 속성(SetAttribute · GetAttribute — 2026-12-14 S746: 디버그 AI의 손가락이 칸 · 줄을 찾는 이름표를 화면 코드가 단다)
local function setAttr(t, name, v)
	local a = rawget(t, "__attrs")
	if not a then
		a = {}
		rawset(t, "__attrs", a)
	end
	a[name] = v
end
local function getAttr(t, name)
	local a = rawget(t, "__attrs")
	return a and a[name]
end
local Instance = { new = function(class)
	local inst = setmetatable({ ClassName = class }, { __index = function(t, k)
		if SIGNALS[k] then local sig = signalMock(); rawset(t, k, sig); return sig end
		if k == "SetAttribute" then return setAttr end
		if k == "GetAttribute" then return getAttr end
		return nil
	end })
	table.insert(CREATED, inst)
	return inst
end }
warnings = {}
local function warnMock(...) table.insert(warnings, table.concat({ ... }, " ")) end
local quietPrint = function() end

-- LUNE_BAD_SWEEP=1 (2026-12-11 S722 — 사용자 "화면에 보이는오류도 확인해야해"): 화면에 그려지는 글 · 서버가 보내는 값에 오류의 모양이 있는지 모은다(finish가 BAD 줄로).
--  nil · nan · inf(값이 비었거나 0으로 나눈 숫자) · 남은 %d · %s(채우지 못한 틀) · {이름}(채우지 못한 자리) · #(언어 틀의 숫자 자리) · table: · 오류 문구 · 1e+ · 소수 넷째 자리 이상
local BAD_PATTERNS = {
	{ "%f[%w]nil%f[%W]", "nil" },
	{ "%f[%w][Nn]a[Nn]%f[%W]", "nan" },
	{ "%f[%w]inf%f[%W]", "inf" },
	{ "%%[%-%+#0]*%d*%.?%d*[dsfgxXiq]", "format" },
	{ "{[%w_]+}", "slot" },
	{ "#", "hash" },
	{ "table: ", "table" },
	{ "function: ", "function" },
	{ "userdata", "userdata" },
	{ "attempt to ", "error" },
	{ "%.luau:%d", "error" },
	{ "stack traceback", "error" },
	{ "%de[%+%-]%d", "exp" },
	{ "%d%.%d%d%d%d", "float" },
}
SWEEP_BAD = {}
local BAD_SEEN = {}
local BAD_COUNT = {} -- (본 글의 수 — 어디서 본 것인지: TEXT = 도트 글씨 · UI = 창 시험의 가짜 Ui · Text = Roblox 글씨 · NET:이름 = 서버가 보낸 값)
local function badText(text, where)
	if type(text) ~= "string" or text == "" or BAD_SEEN[text] then
		return
	end
	BAD_SEEN[text] = true
	BAD_COUNT[where or "TEXT"] = (BAD_COUNT[where or "TEXT"] or 0) + 1
	local isId = string.find(text, "^[%w_]+#[%w_]+$") ~= nil -- (방 · 채널의 이름표 「dream#3」 「r2b5#wn1」 — 화면에 적는 글이 아니다)
	for _, p in BAD_PATTERNS do
		if not (isId and p[2] == "hash") and string.find(text, p[1]) then
			local key = p[2] .. " | " .. (string.gsub(string.sub(text, 1, 160), "\n", "\\n"))
			SWEEP_BAD[key] = SWEEP_BAD[key] or (SWEEP_TEST .. (if where then " " .. where else ""))
		end
	end
end
local function badValue(name, v, depth, seen)
	depth = depth or 0
	if type(v) == "string" then
		if #v < 400 then
			BAD_SEEN[v] = nil -- (같은 글이 화면에서 먼저 보였어도 서버의 값으로 한 번 더 — 어디서 왔는지 적는다)
			badText(v, "NET:" .. tostring(name))
		end
	elseif type(v) == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			local key = "number | " .. tostring(v) .. " in NET:" .. tostring(name)
			SWEEP_BAD[key] = SWEEP_BAD[key] or SWEEP_TEST
		end
	elseif type(v) == "table" and depth < 6 then
		seen = seen or {}
		if seen[v] then
			return
		end
		seen[v] = true
		local n = 0
		for k, x in v do
			n += 1
			if n > 300 then
				break
			end
			if type(k) == "number" and (k ~= k or k == math.huge) then
				local key = "number | key " .. tostring(k) .. " in NET:" .. tostring(name)
				SWEEP_BAD[key] = SWEEP_BAD[key] or SWEEP_TEST
			end
			badValue(name, x, depth + 1, seen)
		end
	end
end

local function requireMock(target)
	local path = if type(target) == "string" then target else rawget(target, "__path")
	if LOADED[path] ~= nil then return LOADED[path] end
	local fn = MODULES[path]
	if not fn then error("모듈 없음: " .. tostring(path), 2) end
	local result = fn(node(path), game, requireMock, task, osMock, typeofMock, Vector2, Random, Color3, UDim2, Enum, Instance, warnMock, quietPrint, node("Workspace"), function() return clock.now end)
	LOADED[path] = result
	-- (2026-11-24) 글씨 모듈이 글을 자르는 순간을 모은다 — 영문(LANG_SWEEP) · 한국어(CUT_SWEEP — 견줄 바탕). finish가 CUT 줄로 적는다
	if (LANG_SWEEP or CUT_SWEEP) and path == "Client/ui/pixelText" then
		result.OnCut = function(kind, text, w, lines, font)
			local key = ("%s | %sx%s %s | %s"):format(kind, tostring(w), tostring(lines or "-"), tostring(font or "body"), (string.gsub(text, "\n", "\\n")))
			SWEEP_CUT[key] = SWEEP_CUT[key] or SWEEP_TEST
		end
	end
	-- LUNE_BAD_SWEEP=1(S722): 도트 글씨의 모든 글은 clean → 바꾸는 것(translator)을 지난다 — 바꾼 뒤의 글(= 화면에 그려질 글)을 본다.
	--  시험이 · 언어 훑기가 바꾸는 것을 새로 걸어도 이 검사가 감싼다(없으면 그대로 돌려준다 — Shorten은 「바꾼 글이 처음과 같으면 그대로」라 결과가 같다)
	if BAD_SWEEP and path == "Client/ui/pixelText" then
		local set0 = result.SetTranslator
		local function wrapT(fn)
			return function(text)
				local out = if fn then fn(text) else text
				badText(out)
				return out
			end
		end
		result.SetTranslator = function(fn)
			return set0(wrapT(fn))
		end
		set0(wrapT(nil))
	end
	-- LUNE_LANG_SWEEP=1(2026-10-27 영문): 도트 글씨가 그리는 글을 모두 영문으로 바꿔 보고, 못 바꾼 글을 모은다(finish가 적는다)
	-- 번체 중국어(2026-12-30 S918): 게임(client/lune/ui/ui.luau · boot)이 거는 글자판과 고리를 시험에도 — 화면 틀 없이 글씨 모듈만 쓰는 시험이 중국어를 진짜 폭으로 잰다
	if path == "Client/ui/pixelText" and type(result) == "table" and result.RegisterHant then
		local Lang = requireMock("ReplicatedStorage/shared/lune/lang")
		local HANT = requireMock("ReplicatedStorage/shared/lune/data/kit.generated").font.hant
		local sets = {}
		for key, meta in HANT.sets do
			sets[key] = { meta = meta, images = meta.files }
		end
		local reg = result.Register
		result.Register = function(key, meta, pages)
			reg(key, meta, pages)
			result.RegisterHant(HANT.chars, sets)
		end
		result.RegisterHant(HANT.chars, sets)
		result.HantWhen = function()
			return Lang.code == "zh"
		end
	end
	if LANG_SWEEP and path == "Client/ui/pixelText" then
		local Lang = requireMock("ReplicatedStorage/shared/lune/lang")
		Lang.set(SWEEP_LANG) -- (2026-12-06 S663: LUNE_LANG_SWEEP=es · th = that language — words it lacks show in English)
		result.ShrinkWhen = function() -- (like boot: a one-line body text too wide for its box is drawn with the small font when the screen is not Korean)
			return true
		end
		result.SetTranslator(function(text)
			Lang.set(SWEEP_LANG) -- (a test may have switched to Korean - the sweep always reads the sweep's language)
			local out = Lang.t(text)
			for k in Lang.missing do
				if string.sub(k, 1, 7) ~= "@short " then -- (a long text with no short word is not a missing word - pixelText.Shorten)
					SWEEP_MISSING[k] = SWEEP_MISSING[k] or SWEEP_TEST
				end
			end
			for k in Lang.cut do -- 일의 끝(Lang.BUDGET — 2026-12-10)에 닿아 찾다가 그만둔 글: 게임의 글이면 끝이 너무 낮다
				SWEEP_LANGCUT = SWEEP_LANGCUT or {}
				SWEEP_LANGCUT[k] = SWEEP_LANGCUT[k] or SWEEP_TEST
			end
			if Lang.hasHangul(out) and not Lang.missing[text] then -- 반만 바뀐 글(2026-11-16): 틀은 맞았는데 채운 값이 한글로 남았다
				SWEEP_PART = SWEEP_PART or {}
				SWEEP_PART[text] = SWEEP_PART[text] or (SWEEP_TEST .. " | " .. text .. "  =>  " .. out)
			end
			return out
		end)
	end
	return result
end
req = requireMock
-- LUNE_LANG_SWEEP=1(2026-11-16 — 사용자 "영어 번역 문제생긴게 있어 누락된게 꽤있다"): 서버가 보내는 글(FireClient · FireAllClients의 값 · OnServer의 답)도 영문으로 바꿔 본다
--  — 서버의 글은 화면이 그릴 때 바꾸는데(shared/lune/lang.luau), 시험은 서버의 글을 화면에 그리지 않아 전에는 보지 못했다. 사람의 이름 · 채팅 글(시험이 지은 것)은 섞여 나온다.
local function sweepNet(name, v, depth, seen)
	depth = depth or 0
	seen = seen or {}
	if type(v) == "string" then
		if #v < 400 and string.find(v, "[\234-\237][\128-\191][\128-\191]") then
			local Lang = requireMock("ReplicatedStorage/shared/lune/lang")
			Lang.set("en")
			local out = Lang.t(v)
			if Lang.hasHangul(out) then
				local where = SWEEP_TEST .. " NET:" .. tostring(name)
				if Lang.missing[v] then
					SWEEP_MISSING[v] = SWEEP_MISSING[v] or where
				else
					SWEEP_PART = SWEEP_PART or {}
					SWEEP_PART[v] = SWEEP_PART[v] or (where .. " | " .. v .. "  =>  " .. out)
				end
			end
		end
	elseif type(v) == "table" and depth < 6 and not seen[v] then
		seen[v] = true
		local n = 0
		for _, x in v do
			n += 1
			if n > 200 then
				break
			end
			sweepNet(name, x, depth + 1, seen)
		end
	end
end
function MOCK(path, value)
	if (LANG_SWEEP or BAD_SWEEP) and type(value) == "table" and string.find(path, "lune/net/net$") then
		local function look(name, v)
			if LANG_SWEEP then
				pcall(sweepNet, name, v)
			end
			if BAD_SWEEP then -- (S722: 서버가 보내는 글 · 숫자의 오류 모양 — nil · nan · inf …)
				pcall(badValue, name, v)
			end
		end
		for _, fnName in { "FireClient", "FireAllClients" } do
			local f = value[fnName]
			if type(f) == "function" then
				value[fnName] = function(name, ...)
					look(name, { ... })
					return f(name, ...)
				end
			end
		end
		local on = value.OnServer
		if type(on) == "function" then
			value.OnServer = function(name, fn, ...)
				if type(fn) ~= "function" then
					return on(name, fn, ...)
				end
				return on(name, function(...)
					local res = table.pack(fn(...))
					look(name, res)
					return table.unpack(res, 1, res.n)
				end, ...)
			end
		end
	end
	-- (2026-11-24) 창 시험의 가짜 Ui(시험마다 제 것 — 43개)가 적는 글 · 단추의 글도 진짜 글씨 모듈로 칸에 맞춰 본다 — 잘리면 CUT 줄로 나온다.
	--  그 전: 가짜 Ui는 글씨 모듈을 부르지 않아 창 안의 글이 영문에서 칸을 넘는지 훑기가 보지 못했다. 게임의 Ui.text · Ui.button과 같은 셈(폭 · 줄 수 · 글씨 · 단추는 폭 - 6)
	if (LANG_SWEEP or CUT_SWEEP or BAD_SWEEP) and type(value) == "table" and string.find(path, "lune/ui/ui$") then
		local function sweepText()
			local P = requireMock("Client/ui/pixelText")
			if not rawget(P, "__sweepFonts") then -- (the game's fonts - client/lune/ui/kit.luau registers them at boot; a test that never measured text has not)
				rawset(P, "__sweepFonts", true)
				local KIT = requireMock("ReplicatedStorage/shared/lune/data/kit.generated")
				P.Register("small", KIT.font.small, {})
				P.Register("body", KIT.font.body, {})
				for key, meta in KIT.font.more or {} do -- (Spanish · Thai letters - 2026-12-06 S663)
					P.RegisterMore(key, meta, "")
				end
			end
			return P
		end
		local function fit(text, width, lines, font, raw)
			if BAD_SWEEP and not raw then
				badText(text, "UI")
			end
			if not (LANG_SWEEP or CUT_SWEEP) then
				return
			end
			if type(text) ~= "string" or text == "" or type(width) ~= "number" or raw then
				return
			end
			pcall(function()
				local P = sweepText()
				local f = font or "small"
				-- (the game draws a one-line body text that is too wide with the small font when the screen is not Korean - pixelText.Shrinks · Ui.text AltFont)
				if LANG_SWEEP and f == "body" and (lines or 1) == 1 and P.Measure(text, "body") > width then
					f = "small"
				end
				if P.Shorten then -- (the game's labels use the dictionary's short word when a text does not fit its box - pixelText.Shorten · 2026-12-06 S663)
					text = P.Shorten(text, width, f, nil, lines or 1)
				end
				P.Fit(text, width, lines or 1, f)
			end)
		end
		local function fontOf(opts)
			return if type(opts) == "table" and opts.font == "body" then "body" else "small"
		end
		local function field(k) -- (창 시험의 가짜 Ui는 없는 칸을 읽으면 멈춘다 — 205 · 248)
			local ok, v = pcall(function()
				return value[k]
			end)
			return if ok then v else nil
		end
		local text0 = field("text")
		if type(text0) == "function" then
			value.text = function(parent, text, x, y, width, opts, ...)
				local o = if type(opts) == "table" then opts else {}
				fit(text, width, o.lines, fontOf(o), o.raw)
				local item = text0(parent, text, x, y, width, opts, ...)
				if type(item) == "table" and type(rawget(item, "set")) == "function" and not rawget(item, "__cutWrapped") then
					local set0 = item.set
					rawset(item, "__cutWrapped", true)
					item.set = function(self, v, ...)
						fit(v, width, o.lines, fontOf(o), o.raw)
						return set0(self, v, ...)
					end
				end
				return item
			end
		end
		-- 탭 줄: 탭은 글의 폭만큼 자리를 차지한다(Ui.tab — 작은 글씨) → 한 줄에 놓인 탭들의 글 폭의 합을 모은다(finish가 TABROW 줄로 — 창의 폭과 견주는 것은 사람이)
		-- (2026-12-06 S663) the fake Ui's measure counts bytes - a window that sizes a button or chooses two lines by the width of its words
		--  (friendWindow.pickW · menuGrid names) would be judged by the Korean width. On a language sweep it measures the shown words like the game's Ui.measure.
		if LANG_SWEEP and type(field("measure")) == "function" then
			local measure0 = field("measure")
			value.measure = function(text, font, ...)
				local ok, wd = pcall(function()
					return (sweepText().Measure(text, font or "small"))
				end)
				if ok and type(wd) == "number" then
					return wd
				end
				return measure0(text, font, ...)
			end
		end
		local tab0 = field("tab")
		if type(tab0) == "function" then
			value.tab = function(parent, text, x, y, ...)
				pcall(function()
					SWEEP_TABS = SWEEP_TABS or {}
					local wd = requireMock("Client/ui/pixelText").Measure(text, "small")
					local key = tostring(SWEEP_TEST) .. " | " .. tostring(parent) .. " | y" .. tostring(y)
					local row = SWEEP_TABS[key] or { test = SWEEP_TEST, sum = 0, names = {} }
					SWEEP_TABS[key] = row
					row.sum += wd
					table.insert(row.names, tostring(text))
				end)
				return tab0(parent, text, x, y, ...)
			end
		end
		local button0 = field("button")
		if type(button0) == "function" then
			value.button = function(parent, text, x, y, w, onClick, opts, ...)
				local o = if type(opts) == "table" then opts else {}
				local h = o.h or 26
				local font = o.font or (if h >= 26 then "body" else "small")
				if type(w) == "number" then
					fit(text, w - 6, 1, font)
				end
				local item = button0(parent, text, x, y, w, onClick, opts, ...)
				if type(item) == "table" and type(rawget(item, "setText")) == "function" and not rawget(item, "__cutWrapped") then
					local set0 = item.setText
					rawset(item, "__cutWrapped", true)
					item.setText = function(self, v, ...)
						if type(w) == "number" then
							fit(v, w - 6, 1, font)
						end
						return set0(self, v, ...)
					end
				end
				return item
			end
		end
	end
	LOADED[path] = value
end
shared = { LUNE_NOEXTRA = true } -- 장비 추가 옵션(2026-11-07 — sim/items.luau의 Items.ensureExtra)을 굴리지 않는다: 옛 검사들이 정한 숫자를 그대로 본다 · tests/133이 켜 본다
function RESET() shared.LUNE_NOEXTRA = true; table.clear(LOADED); table.clear(timers); table.clear(services); table.clear(warnings); table.clear(CREATED); clock.now = 1000 end
V = vec
NODE, VECTOR2, RANDOM = node, Vector2, Random -- (tools/test/screen_rig.luau가 쓴다 — 화면 전체를 돌려 보는 틀: 2026-12-12 S735)
RandomNew = Random.new

-- ---------- 테스트 도구 ----------
local total, failed, current = 0, 0, ""
function expect(cond, msg)
	total += 1
	if not cond then
		failed += 1
		print(("  FAIL [%s] %s"):format(current, tostring(msg)))
	end
end
function eq(a, b, msg)
	expect(a == b, ("%s (기대 %s, 실제 %s)"):format(tostring(msg), tostring(b), tostring(a)))
end
function runTest(name, fn)
	current = name
	SWEEP_TEST = name
	RESET()
	local before, beforeFailed, began = total, failed, os.clock()
	local ok, err = pcall(fn)
	if not ok then
		failed += 1; total += 1
		print(("  FAIL [%s] 실행 중 오류: %s"):format(name, tostring(err)))
	end
	if BAD_SWEEP then -- (S722) Roblox 글씨로 그린 글(TextLabel · TextButton의 Text)도 본다
		for _, inst in CREATED do
			local t = rawget(inst, "Text")
			if type(t) == "string" then
				badText(t, "Text")
			end
		end
	end
	print(("[%s] 검사 %d개, 실패 %d개"):format(name, total - before, failed - beforeFailed))
	print(("[TIME] %s %.2f"):format(name, os.clock() - began)) -- 걸린 초(run.py가 읽고 지운다 — 다음 번에 고르게 나눈다: 2026-12-12 S734)
end
function finish()
	if BAD_SWEEP then
		local list = {}
		for k, where in SWEEP_BAD do
			table.insert(list, k .. "  @ " .. where)
		end
		table.sort(list)
		local seenBy, nNet, nAll = {}, 0, 0
		for k, n in BAD_COUNT do
			nAll += n
			if string.sub(k, 1, 4) == "NET:" then
				nNet += n
			else
				table.insert(seenBy, k .. " " .. n)
			end
		end
		table.sort(seenBy)
		print(("== 본 글 %d개(%s · 서버가 보낸 값 %d개) =="):format(nAll, table.concat(seenBy, " · "), nNet))
		print(("== 화면 · 서버 값의 오류 모양 %d개 =="):format(#list))
		for _, line in list do
			print("  BAD " .. line)
		end
	end
	if LANG_SWEEP then
		local lc = {}
		for k, where in SWEEP_LANGCUT or {} do
			table.insert(lc, where .. " | " .. (string.gsub(k, "\n", "\\n")))
		end
		table.sort(lc)
		print(("== 바꾸다 일의 끝에 닿은 글 %d개(Lang.BUDGET) =="):format(#lc))
		for _, line in lc do
			print("  LANGCUT " .. line)
		end
	end
	if LANG_SWEEP or CUT_SWEEP then
		local cuts = {}
		for k, where in SWEEP_CUT do
			table.insert(cuts, where .. " | " .. k)
		end
		table.sort(cuts)
		print(("== 칸에서 잘린 글 %d개 =="):format(#cuts))
		for _, line in cuts do
			print("  CUT " .. line)
		end
		local rows, seenRow = {}, {}
		for _, row in SWEEP_TABS or {} do
			local line = ("%s | %d tabs | text width %d | %s"):format(tostring(row.test), #row.names, row.sum, table.concat(row.names, " / "))
			if not seenRow[line] then
				seenRow[line] = true
				table.insert(rows, line)
			end
		end
		table.sort(rows)
		for _, line in rows do
			print("  TABROW " .. line)
		end
	end
	if LANG_SWEEP then
		local list = {}
		for k, where in SWEEP_MISSING do
			table.insert(list, where .. " | " .. k)
		end
		table.sort(list)
		print(("== 영문으로 못 바꾼 글 %d개 =="):format(#list))
		for _, line in list do
			print("  MISS " .. (string.gsub(line, "\n", "\\n")))
		end
		local parts = {}
		for _, line in SWEEP_PART or {} do
			table.insert(parts, line)
		end
		table.sort(parts)
		print(("== 반만 바뀐 글 %d개 =="):format(#parts))
		for _, line in parts do
			print("  PART " .. (string.gsub(line, "\n", "\\n")))
		end
	end
	print(("== 전체 검사 %d개, 실패 %d개 =="):format(total, failed))
end
