-- 화면 전체를 돌려 보는 틀(2026-12-12 S735 — 사용자 "더 디버깅꼼꼼히해봐"): 진짜 서버 코드와 진짜 화면 코드(client/lune/boot.luau)를 한 자리에서 함께 돌린다.
--  그 전의 시험들은 화면의 시작점(boot 7,500줄)을 한 번도 돌리지 않았다 — 창 하나 · 셈 하나씩만 따로 돌렸다.
--  로블록스의 흉내는 공식 API 목록(roblox_api.luau)대로 엄하다: 없는 속성을 읽거나 쓰면 · 꼴이 다른 값을 넣으면 · 읽기만 되는 것에 쓰면 · 부순 것을 다시 붙이면 실제 게임처럼 오류다.
--  시험이 하는 일: local rig = SCREEN_RIG(); rig.server.require(경로) · rig.client.require(경로) · rig.frame(초) …
--  오류는 멈추지 않고 rig.errors에 모인다(실제 게임도 실 하나가 멈출 뿐 나머지는 계속 돈다).
function SCREEN_RIG()
	local API = ROBLOX_API
	local rig = { errors = {}, order = {}, count = 0, last = "", conns = 0, made = 0, alive = 0 }

	-- ---------- 오류 모으기 ----------
	local function place(err: string, trace: string?): string
		local at = {}
		for file, line in string.gmatch(trace or "", "([%w_/%.%-]+):(%d+)") do
			if #at < 7 then
				table.insert(at, file .. ":" .. line)
			end
		end
		return err .. (if #at > 0 then "  [" .. table.concat(at, " < ") .. "]" else "")
	end
	function rig.report(kind: string, text: string)
		local key = kind .. " | " .. text
		rig.count += 1
		if not rig.errors[key] then
			rig.errors[key] = { n = 0, after = rig.last, at = clock.now }
			table.insert(rig.order, key)
		end
		rig.errors[key].n += 1
	end

	-- ---------- 시간 · 실(task) ----------
	local heap, seq = {}, 0
	local function less(a, b)
		return a.at < b.at or (a.at == b.at and a.seq < b.seq)
	end
	local function push(at: number, item)
		seq += 1
		item.at, item.seq = at, seq
		table.insert(heap, item)
		local i = #heap
		while i > 1 do
			local p = i // 2
			if not less(heap[i], heap[p]) then
				break
			end
			heap[i], heap[p] = heap[p], heap[i]
			i = p
		end
		return item
	end
	local function pop()
		local top = heap[1]
		local n = #heap
		heap[1] = heap[n]
		heap[n] = nil
		n -= 1
		local i = 1
		while true do
			local l, r, m = i * 2, i * 2 + 1, i
			if l <= n and less(heap[l], heap[m]) then
				m = l
			end
			if r <= n and less(heap[r], heap[m]) then
				m = r
			end
			if m == i then
				break
			end
			heap[i], heap[m] = heap[m], heap[i]
			i = m
		end
		return top
	end
	local side = setmetatable({}, { __mode = "k" }) -- [실] = "서버" · "화면"
	local function resume(co, ...)
		if coroutine.status(co) == "dead" then
			return
		end
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			rig.report((side[co] or "?") .. " 오류", place(tostring(err), debug.traceback(co)))
		end
	end
	local function newTask(who: string)
		local T = {}
		local function thread(fn)
			if type(fn) == "thread" then
				return fn
			end
			assert(type(fn) == "function", "task에 함수가 아닌 것: " .. type(fn))
			local co = coroutine.create(fn)
			side[co] = who
			return co
		end
		function T.spawn(fn, ...)
			local co = thread(fn)
			resume(co, ...)
			return co
		end
		function T.delay(t, fn, ...)
			assert(type(t) == "number" and t == t, "task.delay의 초가 수가 아니다")
			local co = thread(fn)
			push(clock.now + math.max(0, t), { co = co, args = table.pack(...) })
			return co
		end
		function T.defer(fn, ...)
			return T.delay(0, fn, ...)
		end
		function T.wait(t)
			assert(t == nil or (type(t) == "number" and t == t), "task.wait의 초가 수가 아니다")
			local co = coroutine.running()
			side[co] = side[co] or who
			push(clock.now + math.max(1 / 60, t or 0), { co = co, wait = clock.now })
			return coroutine.yield()
		end
		function T.cancel(co)
			if type(co) == "thread" and coroutine.status(co) ~= "dead" then
				pcall(coroutine.close, co)
			end
		end
		return T
	end
	local function runDue()
		local guard = 0
		while heap[1] and heap[1].at <= clock.now + 1e-9 do
			local it = pop()
			guard += 1
			if guard > 200000 then
				rig.report("틀", "한 화면에 일이 200000개를 넘었다(끝없이 도는 실?)")
				break
			end
			if it.fn then
				it.fn()
			elseif it.wait then
				resume(it.co, clock.now - it.wait)
			else
				resume(it.co, table.unpack(it.args, 1, it.args.n))
			end
		end
	end
	local ctask, stask = newTask("화면"), newTask("서버")
	rig.ctask, rig.stask = ctask, stask

	-- ---------- 값의 종류 ----------
	local KIND = {} -- [메타표] = 종류의 이름
	KIND[getmetatable(V(0, 0))] = "Vector2"
	local function kind(name: string, methods, ops)
		local mt = { __index = methods or {} }
		for k, f in ops or {} do
			mt[k] = f
		end
		KIND[mt] = name
		return mt
	end
	local function num(v, what: string)
		if type(v) ~= "number" then
			error(("invalid argument (number expected, got %s) in %s"):format(type(v), what), 3)
		end
		if v ~= v or v == math.huge or v == -math.huge then
			rig.report("화면 숫자", what .. " = " .. tostring(v) .. place("", debug.traceback(nil, 3)))
			return 0
		end
		return v
	end
	local V3meta = kind("Vector3", {}, {
		__sub = function(a, b) return Vector3Rig(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
		__add = function(a, b) return Vector3Rig(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
	})
	Vector3Rig = function(x, y, z)
		return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3meta)
	end
	local UDmeta
	local function udim(s, o)
		return setmetatable({ Scale = num(s or 0, "UDim.Scale"), Offset = num(o or 0, "UDim.Offset") }, UDmeta)
	end
	UDmeta = kind("UDim", {}, {
		__add = function(a, b) return udim(a.Scale + b.Scale, a.Offset + b.Offset) end,
		__sub = function(a, b) return udim(a.Scale - b.Scale, a.Offset - b.Offset) end,
		__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end,
	})
	local U2meta
	local function udim2(xs, xo, ys, yo)
		local x, y = udim(xs, xo), udim(ys, yo)
		return setmetatable({ X = x, Y = y, Width = x, Height = y }, U2meta)
	end
	U2meta = kind("UDim2", {
		Lerp = function(a, b, t)
			return udim2(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t)
		end,
	}, {
		__add = function(a, b) return udim2(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end,
		__sub = function(a, b) return udim2(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end,
		__eq = function(a, b) return a.X == b.X and a.Y == b.Y end,
	})
	local UDim2 = {
		new = function(a, b, c, d)
			if type(a) == "table" then
				return udim2(a.Scale, a.Offset, b.Scale, b.Offset)
			end
			return udim2(a, b, c, d)
		end,
		fromOffset = function(x, y) return udim2(0, x, 0, y) end,
		fromScale = function(x, y) return udim2(x, 0, y, 0) end,
	}
	UDim = { new = udim }
	local C3meta
	local function color(r, g, b)
		return setmetatable({ R = num(r or 0, "Color3"), G = num(g or 0, "Color3"), B = num(b or 0, "Color3") }, C3meta)
	end
	C3meta = kind("Color3", {
		Lerp = function(a, b, t)
			return color(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
		end,
		ToHex = function(a)
			return ("%02x%02x%02x"):format(math.floor(a.R * 255 + 0.5), math.floor(a.G * 255 + 0.5), math.floor(a.B * 255 + 0.5))
		end,
		ToHSV = function(a)
			local mx, mn = math.max(a.R, a.G, a.B), math.min(a.R, a.G, a.B)
			local d, h = mx - mn, 0
			if d > 0 then
				h = if mx == a.R then ((a.G - a.B) / d) % 6 elseif mx == a.G then (a.B - a.R) / d + 2 else (a.R - a.G) / d + 4
			end
			return h / 6, if mx > 0 then d / mx else 0, mx
		end,
	}, { __eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end })
	local Color3 = {
		new = color,
		fromRGB = function(r, g, b) return color((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end,
		fromHex = function(hex)
			local h = string.gsub(hex, "#", "")
			assert(#h == 6 and string.match(h, "^%x+$"), "Unable to convert characters to hex value " .. tostring(hex))
			return color(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255)
		end,
		fromHSV = function(h, s, v)
			local i = math.floor(h * 6)
			local f = h * 6 - i
			local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
			i %= 6
			if i == 0 then return color(v, t, p) elseif i == 1 then return color(q, v, p) elseif i == 2 then return color(p, v, t) elseif i == 3 then return color(p, q, v) elseif i == 4 then return color(t, p, v) end
			return color(v, p, q)
		end,
	}
	local function plain(name: string)
		local mt = kind(name)
		return function(t)
			return setmetatable(t, mt)
		end
	end
	local rectOf, nsOf, nskOf, csOf, cskOf, nrOf, tiOf, contentOf = plain("Rect"), plain("NumberSequence"), plain("NumberSequenceKeypoint"), plain("ColorSequence"), plain("ColorSequenceKeypoint"), plain("NumberRange"), plain("TweenInfo"), plain("Content")
	Rect = { new = function(a, b, c, d)
		if type(a) == "table" then
			return rectOf({ Min = a, Max = b, Width = b.X - a.X, Height = b.Y - a.Y })
		end
		return rectOf({ Min = V(num(a, "Rect"), num(b, "Rect")), Max = V(num(c, "Rect"), num(d, "Rect")), Width = c - a, Height = d - b })
	end }
	local function ordered(list, what: string)
		assert(#list >= 2, what .. ": 점이 둘보다 적다")
		assert(list[1].Time == 0 and list[#list].Time == 1, what .. ": must start at time=0 and end at time=1")
		for i = 2, #list do
			assert(list[i].Time >= list[i - 1].Time, what .. ": 점의 차례가 거꾸로다")
		end
		assert(#list <= 20, what .. ": 점이 20개를 넘는다")
	end
	NumberSequenceKeypoint = { new = function(t, v, e) return nskOf({ Time = num(t, "NumberSequenceKeypoint"), Value = num(v, "NumberSequenceKeypoint"), Envelope = e or 0 }) end }
	NumberSequence = { new = function(a, b)
		if type(a) == "table" then
			ordered(a, "NumberSequence")
			return nsOf({ Keypoints = a })
		end
		return nsOf({ Keypoints = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) } })
	end }
	ColorSequenceKeypoint = { new = function(t, v) return cskOf({ Time = num(t, "ColorSequenceKeypoint"), Value = v }) end }
	ColorSequence = { new = function(a, b)
		if KIND[getmetatable(a)] == "Color3" then
			return csOf({ Keypoints = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) } })
		end
		ordered(a, "ColorSequence")
		return csOf({ Keypoints = a })
	end }
	NumberRange = { new = function(a, b) return nrOf({ Min = a, Max = b or a }) end }
	TweenInfo = { new = function(t, style, dir, rep, rev, delay) return tiOf({ Time = t or 1, EasingStyle = style, EasingDirection = dir, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0 }) end }
	Content = { fromObject = function(o) return contentOf({ Object = o }) end, fromUri = function(u) return contentOf({ Uri = u }) end }

	-- ---------- Enum ----------
	local itemMeta = { __tostring = function(t) return "Enum." .. t.EnumType .. "." .. t.Name end }
	KIND[itemMeta] = "EnumItem"
	local Enum = {}
	for name, items in API.enums do
		local e = {}
		local byValue = {} -- (이름이 바뀐 것은 옛 이름으로도 같은 것을 준다 — LegacyNames)
		for k, v in items do
			byValue[v] = byValue[v] or setmetatable({ Name = k, Value = v, EnumType = name }, itemMeta)
			e[k] = byValue[v]
		end
		Enum[name] = setmetatable(e, { __index = function(_, k)
			if k == "GetEnumItems" then
				return function()
					local out = {}
					for _, it in e do
						table.insert(out, it)
					end
					table.sort(out, function(a, b) return a.Value < b.Value end)
					return out
				end
			elseif k == "FromName" then
				return function(_, n) return rawget(e, n) end
			end
			error(("%s is not a valid member of \"Enum.%s\""):format(tostring(k), name), 2)
		end })
	end
	setmetatable(Enum, { __index = function(_, k) error(tostring(k) .. " is not a valid member of \"Enum\"", 2) end })
	rig.Enum = Enum

	-- ---------- 사건(신호) ----------
	local connMeta, sigMeta = {}, {}
	KIND[connMeta], KIND[sigMeta] = "RBXScriptConnection", "RBXScriptSignal"
	connMeta.__index = function(_, k)
		if k == "Disconnect" or k == "disconnect" then
			return function(self)
				if self.Connected then
					rawset(self, "Connected", false)
					rig.conns -= 1
					local list = rawget(self, "sig").list
					local i = table.find(list, self)
					if i then
						table.remove(list, i)
					end
				end
			end
		end
		error(tostring(k) .. " is not a valid member of RBXScriptConnection", 2)
	end
	local S = {}
	function S.Connect(self, fn)
		assert(type(fn) == "function", "Attempt to connect failed: Passed value is not a function")
		local c = setmetatable({ Connected = true, fn = fn, sig = self, who = side[coroutine.running()] or rig.loading or "화면" }, connMeta)
		rig.conns += 1
		table.insert(self.list, c)
		if self.queue then -- (아직 듣는 사람이 없을 때 온 것 — 로블록스의 OnClientEvent처럼 쌓였다가 처음 듣는 순간 온다)
			local q = self.queue
			self.queue = nil
			for _, args in q do
				S.Fire(self, table.unpack(args, 1, args.n))
			end
		end
		return c
	end
	function S.Once(self, fn)
		local c
		c = S.Connect(self, function(...)
			c:Disconnect()
			fn(...)
		end)
		return c
	end
	function S.Wait(self)
		local co = coroutine.running()
		local c
		c = S.Connect(self, function(...)
			c:Disconnect()
			resume(co, ...)
		end)
		return coroutine.yield()
	end
	function S.Fire(self, ...)
		local list = self.list
		if #list == 0 then
			if self.queues then
				self.queue = self.queue or {}
				if #self.queue < 512 then
					table.insert(self.queue, table.pack(...))
				end
			end
			return
		end
		for _, c in table.clone(list) do
			if c.Connected then
				local co = coroutine.create(c.fn)
				side[co] = c.who
				resume(co, ...)
			end
		end
	end
	sigMeta.__index = S
	local function Signal(name: string)
		return setmetatable({ list = {}, name = name }, sigMeta)
	end
	rig.Signal = Signal

	-- ---------- 인스턴스 ----------
	local IM = {}
	KIND[IM] = "Instance"
	local function typeofRig(v)
		if type(v) == "table" then
			local mt = getmetatable(v)
			local k = if mt then KIND[mt] else nil
			if k then
				return k
			end
			if rawget(v, "__path") then
				return "Instance"
			end
		end
		return type(v)
	end
	rig.typeof = typeofRig
	local ZERO2 = udim2(0, 0, 0, 0)
	local TYPE_DEFAULT = {
		bool = false, int = 0, int64 = 0, float = 0, double = 0, string = "", ContentId = "",
		UDim2 = ZERO2, UDim = udim(0, 0), Vector2 = V(0, 0), Color3 = color(1, 1, 1),
	}
	local PROP_DEFAULT = { Visible = true, Enabled = true, Archivable = true, BackgroundColor3 = color(0.64, 0.64, 0.64), TextColor3 = color(0.1, 0.1, 0.1), ZIndex = 1, BorderSizePixel = 1, Scale = 1, Volume = 0.5, PlaybackSpeed = 1, RichText = false, ResetOnSpawn = true, TextSize = 14 }
	local gen = 1 -- 자리 · 크기가 바뀔 때마다(셈해 둔 자리를 버린다)
	local LAYOUT = { Size = true, Position = true, AnchorPoint = true, Scale = true, CanvasPosition = true, Visible = true }
	local INTS = { int = true, int64 = true }
	local function fullName(t): string
		local d = rawget(t, "__d")
		local out = d.name
		local p = d.parent
		local n = 0
		while p and n < 12 do
			local pd = rawget(p, "__d")
			out = pd.name .. "." .. out
			p = pd.parent
			n += 1
		end
		return out
	end
	rig.fullName = fullName
	local function fits(ty: string, v, d, k: string): (boolean, any)
		if ty == "bool" then
			return type(v) == "boolean", v
		elseif ty == "string" or ty == "ContentId" then
			if type(v) == "number" then
				return true, tostring(v)
			end
			return type(v) == "string", v
		elseif ty == "int" or ty == "int64" or ty == "float" or ty == "double" then
			if type(v) == "string" and tonumber(v) then
				v = tonumber(v)
			end
			if type(v) ~= "number" then
				return false, v
			end
			if v ~= v or v == math.huge or v == -math.huge then
				rig.report("화면 숫자", d.class .. "." .. k .. " = " .. tostring(v) .. place("", debug.traceback(nil, 3)))
				v = 0
			end
			if INTS[ty] then
				v = if v >= 0 then math.floor(v) else math.ceil(v)
			end
			return true, v
		elseif string.sub(ty, 1, 5) == "enum:" then
			local e = Enum[string.sub(ty, 6)]
			if typeofRig(v) == "EnumItem" then
				return v.EnumType == string.sub(ty, 6), v
			elseif type(v) == "string" then
				return rawget(e, v) ~= nil, rawget(e, v)
			end
			return false, v
		elseif string.sub(ty, 1, 5) == "inst:" then
			if v == nil then
				return true, nil
			end
			return typeofRig(v) == "Instance" and rawget(v, "__d") ~= nil and rawget(v, "__d").def.is[string.sub(ty, 6)] == true, v
		end
		return typeofRig(v) == ty, v
	end
	local METHODS = {}
	local COMPUTED = {}
	local function signalOf(d, k: string)
		local s = d.sig[k]
		if not s then
			s = Signal(d.class .. "." .. k)
			d.sig[k] = s
		end
		return s
	end
	rig.signalOf = function(t, k: string)
		return signalOf(rawget(t, "__d"), k)
	end
	IM.__index = function(t, k)
		local d = rawget(t, "__d")
		if k == "Parent" then
			return d.parent
		elseif k == "Name" then
			return d.name
		end
		local v = d.props[k]
		if v ~= nil then
			return v
		end
		local extra = if d.extra then d.extra[k] else nil
		if extra ~= nil then
			return extra
		end
		local pd = d.def.p[k]
		if pd then
			local f = COMPUTED[k]
			if f then
				return f(t, d)
			end
			local dv, ty = pd[2], pd[1]
			if string.sub(ty, 1, 1) == "!" then
				ty = string.sub(ty, 2)
			end
			if dv ~= nil then
				if string.sub(ty, 1, 5) == "enum:" then
					return rawget(Enum[string.sub(ty, 6)], dv)
				end
				return dv
			end
			if PROP_DEFAULT[k] ~= nil then
				return PROP_DEFAULT[k]
			end
			return TYPE_DEFAULT[ty]
		end
		if d.def.e[k] then
			return signalOf(d, k)
		end
		if d.def.m[k] then
			local m = METHODS[k]
			if m then
				return m
			end
			if d.class == "EditableImage" then
				return function() end
			end
			error(("틀: 아직 흉내 내지 않은 것 %s:%s()"):format(d.class, k), 2)
		end
		for _, c in d.kids do
			if rawget(c, "__d").name == k then
				return c
			end
		end
		error(("%s is not a valid member of %s \"%s\""):format(tostring(k), d.class, fullName(t)), 2)
	end
	local function changed(t, d, k: string)
		if LAYOUT[k] then
			gen += 1
		end
		local s = d.sig["@" .. k]
		if s then
			s:Fire()
		end
		s = d.sig.Changed
		if s then
			s:Fire(k)
		end
	end
	local remotes = {} -- ReplicatedStorage 바로 아래의 것
	local RStorage
	local function setParent(t, d, p)
		if p ~= nil and p == RStorage then -- (net.luau가 만든 폴더 — ReplicatedStorage는 길의 흉내라 여기서 받아 둔다)
			remotes[d.name] = t
			return
		end
		if d.destroyed then
			if p == nil then
				return
			end
			error(("The Parent property of %s is locked, current parent: NULL, new parent %s"):format(d.name, if typeofRig(p) == "Instance" and rawget(p, "__d") then rawget(p, "__d").name else tostring(p)), 3)
		end
		if p ~= nil and not (typeofRig(p) == "Instance" and rawget(p, "__d")) then
			error(("invalid argument #3 (Instance expected, got %s)"):format(typeofRig(p)), 3)
		end
		if p == t then
			error("Attempt to set " .. d.name .. " as its own parent", 3)
		end
		local old = d.parent
		if old == p then
			return
		end
		gen += 1
		if old then
			local od = rawget(old, "__d")
			local i = table.find(od.kids, t)
			if i then
				table.remove(od.kids, i)
			end
			if od.uiscale == t then
				od.uiscale = nil
			end
			if od.sig.ChildRemoved then
				od.sig.ChildRemoved:Fire(t)
			end
		end
		d.parent = p
		if p then
			local pd = rawget(p, "__d")
			if pd.destroyed then
				rig.report("붙이기", "부순 것에 붙였다: " .. d.class .. " " .. d.name .. " → " .. pd.name .. place("", debug.traceback(nil, 3)))
			end
			table.insert(pd.kids, t)
			if d.class == "UIScale" then
				pd.uiscale = t
			end
			if pd.sig.ChildAdded then
				pd.sig.ChildAdded:Fire(t)
			end
		end
		if d.sig.AncestryChanged then
			d.sig.AncestryChanged:Fire(t, p)
		end
		changed(t, d, "Parent")
	end
	local CALLBACK = { OnServerInvoke = true, OnClientInvoke = true, ProcessReceipt = true, OnIncomingMessage = true, OnBubbleAdded = true, OnChatWindowAdded = true, ShouldDeliverCallback = true }
	IM.__newindex = function(t, k, v)
		local d = rawget(t, "__d")
		if k == "Parent" then
			return setParent(t, d, v)
		elseif k == "Name" then
			if type(v) ~= "string" then
				error(("invalid argument #3 (string expected, got %s) Name"):format(typeofRig(v)), 2)
			end
			d.name = v
			return
		end
		local pd = d.def.p[k]
		if not pd then
			if CALLBACK[k] then
				d.props[k] = v
				return
			end
			error(("%s is not a valid member of %s \"%s\""):format(tostring(k), d.class, fullName(t)), 2)
		end
		local ty = pd[1]
		if string.sub(ty, 1, 1) == "!" then
			error(("Unable to assign property %s. Property is read only"):format(k), 2)
		end
		local ok, got = fits(ty, v, d, k)
		if not ok then
			error(("Unable to assign property %s. %s expected, got %s (%s)"):format(k, ty, typeofRig(v), d.class), 2)
		end
		if d.props[k] == got and got ~= nil then
			return
		end
		d.props[k] = got
		changed(t, d, k)
	end
	IM.__tostring = function(t)
		return rawget(t, "__d").name
	end
	local function make(class: string, any: boolean?)
		local def = API.classes[class]
		if not def or (not def.can and not any) then
			error("Unable to create an Instance of type \"" .. tostring(class) .. "\"", 3)
		end
		local d = { class = class, def = def, name = class, props = {}, kids = {}, sig = {} }
		rig.made += 1
		rig.alive += 1
		d.props.ClassName = class
		return setmetatable({ __d = d }, IM)
	end
	local Instance = { new = function(class, parent)
		local inst = make(class)
		if parent ~= nil then
			inst.Parent = parent
		end
		return inst
	end }
	rig.make = make
	local function raw(t, k: string, v) -- 읽기만 되는 것도 넣는다(틀이 쓰는 것 — 사건도 낸다)
		local d = rawget(t, "__d")
		d.props[k] = v
		changed(t, d, k)
	end
	rig.raw = raw

	local function destroy(t)
		local d = rawget(t, "__d")
		if d.destroyed then
			return
		end
		if d.sig.Destroying then
			d.sig.Destroying:Fire()
		end
		if rig.focused and (rig.focused == t or METHODS.IsDescendantOf(rig.focused, t)) then
			local f = rig.focused
			rig.focused = nil
			rig.UIS.TextBoxFocusReleased:Fire(f)
		end
		setParent(t, d, nil)
		local function sweep(x)
			local xd = rawget(x, "__d")
			xd.destroyed = true
			rig.alive -= 1
			for _, s in xd.sig do
				for _, c in table.clone(s.list) do
					c:Disconnect()
				end
			end
			for _, c in xd.kids do
				sweep(c)
				rawget(c, "__d").parent = nil
			end
			table.clear(xd.kids)
		end
		sweep(t)
	end
	METHODS.Destroy = destroy
	METHODS.destroy = destroy
	function METHODS.Remove(t)
		t.Parent = nil
	end
	function METHODS.ClearAllChildren(t)
		for _, c in table.clone(rawget(t, "__d").kids) do
			destroy(c)
		end
	end
	function METHODS.Clone(t)
		local d = rawget(t, "__d")
		local c = make(d.class, true)
		local cd = rawget(c, "__d")
		cd.name = d.name
		for k, v in d.props do
			cd.props[k] = v
		end
		if d.attrs then
			cd.attrs = table.clone(d.attrs)
		end
		for _, kid in d.kids do
			METHODS.Clone(kid).Parent = c
		end
		return c
	end
	function METHODS.GetChildren(t)
		return table.clone(rawget(t, "__d").kids)
	end
	function METHODS.GetDescendants(t)
		local out = {}
		local function walk(x)
			for _, c in rawget(x, "__d").kids do
				table.insert(out, c)
				walk(c)
			end
		end
		walk(t)
		return out
	end
	function METHODS.IsA(t, class)
		return rawget(t, "__d").def.is[class] == true
	end
	function METHODS.IsDescendantOf(t, other)
		local p = rawget(t, "__d").parent
		while p do
			if p == other then
				return true
			end
			p = rawget(p, "__d").parent
		end
		return other == nil
	end
	function METHODS.IsAncestorOf(t, other)
		return METHODS.IsDescendantOf(other, t)
	end
	function METHODS.FindFirstChild(t, name, deep)
		assert(type(name) == "string", "FindFirstChild: string expected, got " .. type(name))
		for _, c in rawget(t, "__d").kids do
			if rawget(c, "__d").name == name then
				return c
			end
		end
		if deep then
			for _, c in rawget(t, "__d").kids do
				local got = METHODS.FindFirstChild(c, name, true)
				if got then
					return got
				end
			end
		end
		return nil
	end
	function METHODS.WaitForChild(t, name, timeout)
		local got = METHODS.FindFirstChild(t, name)
		local began = clock.now
		while not got do
			ctask.wait(0.1)
			got = METHODS.FindFirstChild(t, name)
			if not got and timeout and clock.now - began > timeout then
				return nil
			end
			if not got and not timeout and clock.now - began > 20 then
				error("틀: 오지 않는 것을 기다린다 " .. fullName(t) .. ":WaitForChild(" .. name .. ")")
			end
		end
		return got
	end
	function METHODS.FindFirstChildOfClass(t, class)
		for _, c in rawget(t, "__d").kids do
			if rawget(c, "__d").class == class then
				return c
			end
		end
		return nil
	end
	function METHODS.FindFirstChildWhichIsA(t, class)
		for _, c in rawget(t, "__d").kids do
			if rawget(c, "__d").def.is[class] then
				return c
			end
		end
		return nil
	end
	function METHODS.FindFirstAncestor(t, name)
		local p = rawget(t, "__d").parent
		while p and rawget(p, "__d").name ~= name do
			p = rawget(p, "__d").parent
		end
		return p
	end
	function METHODS.FindFirstAncestorOfClass(t, class)
		local p = rawget(t, "__d").parent
		while p and rawget(p, "__d").class ~= class do
			p = rawget(p, "__d").parent
		end
		return p
	end
	METHODS.GetFullName = fullName
	local ATTR = { string = true, boolean = true, number = true, Color3 = true, Vector2 = true, UDim2 = true, UDim = true, Rect = true }
	function METHODS.SetAttribute(t, k, v)
		local d = rawget(t, "__d")
		d.attrs = d.attrs or {}
		if v ~= nil and not ATTR[typeofRig(v)] then
			error(typeofRig(v) .. " is not a supported attribute type", 2)
		end
		if d.attrs[k] ~= v then
			d.attrs[k] = v
			if d.sig["#" .. k] then
				d.sig["#" .. k]:Fire()
			end
		end
	end
	function METHODS.GetAttribute(t, k)
		local a = rawget(t, "__d").attrs
		return if a then a[k] else nil
	end
	function METHODS.GetAttributes(t)
		return table.clone(rawget(t, "__d").attrs or {})
	end
	function METHODS.GetAttributeChangedSignal(t, k)
		return signalOf(rawget(t, "__d"), "#" .. k)
	end
	function METHODS.GetPropertyChangedSignal(t, k)
		local d = rawget(t, "__d")
		if not d.def.p[k] then
			error(("%s is not a valid property name."):format(tostring(k)), 2)
		end
		return signalOf(d, "@" .. k)
	end
	-- 소리
	function METHODS.Play(t)
		local d = rawget(t, "__d")
		if d.class == "Tween" then
			return d.extra.play(t)
		end
		d.props.Playing, d.props.IsPlaying = true, true
		d.began = clock.now
		if t.SoundId == "" then
			return
		end
		if not t.Looped then
			ctask.delay(0.4, function()
				if not d.destroyed and d.props.Playing and d.began and clock.now - d.began >= 0.35 then
					d.props.Playing, d.props.IsPlaying = false, false
					signalOf(d, "Ended"):Fire(d.props.SoundId)
				end
			end)
		end
	end
	function METHODS.Stop(t)
		local d = rawget(t, "__d")
		d.props.Playing, d.props.IsPlaying = false, false
	end
	METHODS.Pause = METHODS.Stop
	METHODS.Resume = METHODS.Play
	function COMPUTED.IsLoaded()
		return true
	end
	function COMPUTED.TimeLength()
		return 0.4
	end
	-- 글 칸
	function METHODS.CaptureFocus(t)
		if rig.focused ~= t then
			if rig.focused then
				METHODS.ReleaseFocus(rig.focused)
			end
			rig.focused = t
			signalOf(rawget(t, "__d"), "Focused"):Fire()
			rig.UIS.TextBoxFocused:Fire(t)
		end
	end
	function METHODS.ReleaseFocus(t, enter)
		if rig.focused == t then
			rig.focused = nil
			signalOf(rawget(t, "__d"), "FocusLost"):Fire(enter == true)
			rig.UIS.TextBoxFocusReleased:Fire(t)
		end
	end
	function METHODS.IsFocused(t)
		return rig.focused == t
	end
	function COMPUTED.TextBounds(t)
		return V(#t.Text * 7, 14)
	end

	-- ---------- 자리와 크기 ----------
	local VIEW = V(1920, 1080)
	rig.view = VIEW
	local function layout(t)
		local d = rawget(t, "__d")
		if d.gen == gen then
			return d
		end
		if d.def.is.GuiObject then
			local p = d.parent
			local px, py, pw, ph, ps = 0, 0, VIEW.X, VIEW.Y, 1
			if p and rawget(p, "__d").def.is.GuiBase2d then
				local pl = layout(p)
				px, py, pw, ph, ps = pl.ax, pl.ay, pl.aw, pl.ah, pl.as
				if pl.class == "ScrollingFrame" then
					local cp = p.CanvasPosition
					px, py = px - cp.X, py - cp.Y -- (굴린 자리는 화면의 화소 — 배율을 타지 않는다: 2026-12-31 S922 Studio에서 쟀다)
				end
			end
			local own = if d.uiscale then rawget(d.uiscale, "__d").props.Scale or 1 else 1
			local size, pos = d.props.Size or ZERO2, d.props.Position or ZERO2
			local w = (size.X.Scale * pw + size.X.Offset * ps) * own
			local h = (size.Y.Scale * ph + size.Y.Offset * ps) * own
			local a = d.props.AnchorPoint
			d.ax = px + pos.X.Scale * pw + pos.X.Offset * ps - (if a then a.X * w else 0)
			d.ay = py + pos.Y.Scale * ph + pos.Y.Offset * ps - (if a then a.Y * h else 0)
			d.aw, d.ah, d.as = w, h, ps * own
		else
			d.ax, d.ay, d.aw, d.ah, d.as = 0, 0, VIEW.X, VIEW.Y, 1
		end
		d.gen = gen
		return d
	end
	rig.layout = layout
	function COMPUTED.AbsoluteSize(t)
		local l = layout(t)
		return V(l.aw, l.ah)
	end
	COMPUTED.AbsoluteWindowSize = COMPUTED.AbsoluteSize
	function COMPUTED.AbsolutePosition(t)
		local l = layout(t)
		return V(l.ax, l.ay)
	end
	function COMPUTED.AbsoluteCanvasSize(t)
		local c = t.CanvasSize
		local l = layout(t)
		return V(math.max(l.aw, c.X.Offset * l.as), math.max(l.ah, c.Y.Offset * l.as))
	end

	-- ---------- 화면에서 그 점에 놓인 맨 위의 것(클릭 · 손가락이 닿는 것) ----------
	local function byZ(a, b)
		return a[2] < b[2] or (a[2] == b[2] and a[3] < b[3])
	end
	local function guiKids(t)
		local kids = {}
		for i, c in rawget(t, "__d").kids do
			if rawget(c, "__d").def.is.GuiObject then
				table.insert(kids, { c, c.ZIndex, i })
			end
		end
		table.sort(kids, byZ)
		return kids
	end
	local function walk(t, clip, out)
		if t.Visible == false then
			return
		end
		local l = layout(t)
		local box = clip
		table.insert(out, { t = t, x = l.ax, y = l.ay, w = l.aw, h = l.ah, clip = clip })
		if t.ClipsDescendants or l.class == "ScrollingFrame" then
			box = { math.max(clip[1], l.ax), math.max(clip[2], l.ay), math.min(clip[3], l.ax + l.aw), math.min(clip[4], l.ay + l.ah) }
			if box[1] >= box[3] or box[2] >= box[4] then
				return
			end
		end
		for _, c in guiKids(t) do
			walk(c[1], box, out)
		end
	end
	function rig.painted()
		local guis = {}
		for i, g in rawget(rig.playerGui, "__d").kids do
			if g:IsA("ScreenGui") and g.Enabled then
				table.insert(guis, { g, g.DisplayOrder, i })
			end
		end
		table.sort(guis, byZ)
		local out = {}
		for _, g in guis do
			for _, c in guiKids(g[1]) do
				walk(c[1], { 0, 0, VIEW.X, VIEW.Y }, out)
			end
		end
		return out
	end
	local function inside(e, x: number, y: number): boolean
		return x >= e.x and x < e.x + e.w and y >= e.y and y < e.y + e.h and x >= e.clip[1] and x < e.clip[3] and y >= e.clip[2] and y < e.clip[4]
	end
	function rig.hit(x: number, y: number, list) -- 그 점에서 입력을 받는 맨 위의 것(단추 · 글 칸 · Active인 틀)
		list = list or rig.painted()
		for i = #list, 1, -1 do
			local e = list[i]
			if inside(e, x, y) then
				local is = rawget(e.t, "__d").def.is
				if is.GuiButton or is.TextBox or is.ScrollingFrame or e.t.Active then
					return e.t, e
				end
			end
		end
		return nil
	end
	-- 지금 누를 수 있는 것들(화면에 보이고 · 화면 안이고 · 다른 것에 덮이지 않은 단추와 글 칸)
	function rig.buttons()
		local list = rig.painted()
		local out = {}
		for _, e in list do
			local is = rawget(e.t, "__d").def.is
			if (is.GuiButton or is.TextBox) and e.w >= 1 and e.h >= 1 then
				local x0, y0 = math.max(e.x, e.clip[1]), math.max(e.y, e.clip[2])
				local x1, y1 = math.min(e.x + e.w, e.clip[3]), math.min(e.y + e.h, e.clip[4])
				if x1 - x0 >= 1 and y1 - y0 >= 1 then
					local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
					if rig.hit(cx, cy, list) == e.t then
						table.insert(out, { t = e.t, x = cx, y = cy, w = e.w, h = e.h })
					end
				end
			end
		end
		return out
	end

	-- ---------- 서비스 ----------
	local function service(class: string, methods, values)
		local s = make(class, true)
		local d = rawget(s, "__d")
		d.extra = methods
		for k, v in values or {} do
			d.props[k] = v
		end
		return s
	end
	rig.service = service
	local UIS
	local down = {} -- [KeyCode] = true
	rig.down = down
	rig.mouse = V(960, 540)
	local NOKEY = Enum.KeyCode.Unknown
	local function inputOf(values)
		local i = make("InputObject", true)
		rig.alive -= 1
		for k, v in values do
			rawget(i, "__d").props[k] = v
		end
		return i
	end
	UIS = service("UserInputService", {
		GetMouseLocation = function() return rig.mouse end,
		GetFocusedTextBox = function() return rig.focused end,
		IsKeyDown = function(_, key)
			if type(key) == "string" then
				key = Enum.KeyCode[key]
			end
			assert(typeofRig(key) == "EnumItem" and key.EnumType == "KeyCode", "IsKeyDown: KeyCode가 아니다 " .. tostring(key))
			return down[key] == true
		end,
		IsMouseButtonPressed = function(_, b) return down[b] == true end,
		GetKeysPressed = function()
			local out = {}
			for key in down do
				if key.EnumType == "KeyCode" then
					table.insert(out, inputOf({ KeyCode = key, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }))
				end
			end
			return out
		end,
		GetStringForKeyCode = function(_, key) return key.Name end,
		GetLastInputType = function() return rig.lastInput or Enum.UserInputType.Keyboard end,
		GetConnectedGamepads = function() return {} end,
		GetGamepadState = function() return {} end,
		IsGamepadButtonDown = function() return false end,
	}, { KeyboardEnabled = true, MouseEnabled = true, TouchEnabled = false, GamepadEnabled = false, OnScreenKeyboardVisible = false, PreferredInput = Enum.PreferredInput.KeyboardAndMouse })
	rig.UIS = UIS
	local steps = {} -- BindToRenderStep
	local RS = service("RunService", {
		BindToRenderStep = function(_, name, priority, fn)
			assert(type(name) == "string" and type(priority) == "number" and type(fn) == "function", "BindToRenderStep의 값")
			table.insert(steps, { name = name, p = priority, fn = fn })
			table.sort(steps, function(a, b) return a.p < b.p end)
		end,
		UnbindFromRenderStep = function(_, name)
			for i = #steps, 1, -1 do
				if steps[i].name == name then
					table.remove(steps, i)
					return
				end
			end
		end,
		IsServer = function() return false end, IsClient = function() return true end, IsStudio = function() return false end, IsRunning = function() return true end, IsEdit = function() return false end,
	})
	rig.steps = steps
	local SRS = service("RunService", { IsServer = function() return true end, IsClient = function() return false end, IsStudio = function() return false end, IsRunning = function() return true end })
	rig.RS, rig.SRS = RS, SRS

	local player = make("Player", true)
	rig.player = player
	local playerGui = make("PlayerGui", true)
	playerGui.Parent = player
	rig.playerGui = playerGui
	rig.players = { player } -- (시험이 더 넣을 수 있다 — 화면 없는 사람들)
	local playersCommon = {
		GetPlayers = function() return table.clone(rig.players) end,
		GetPlayerByUserId = function(_, id)
			for _, p in rig.players do
				if p.UserId == id then
					return p
				end
			end
			return nil
		end,
		GetNameFromUserIdAsync = function(_, id) return "fuzz" .. id end,
		GetUserThumbnailAsync = function() return "", true end,
	}
	local CPlayers = service("Players", playersCommon, { LocalPlayer = player })
	local SPlayers = service("Players", playersCommon)
	rig.CPlayers, rig.SPlayers = CPlayers, SPlayers
	rawget(player, "__d").parent = SPlayers
	rawget(player, "__d").extra = { Kick = function(_, why) rig.kicked = why or true end, IsInGroup = function() return false end, IsInGroupAsync = function() return false end, GetRankInGroup = function() return 0 end }

	local camera = make("Camera", true)
	rawget(camera, "__d").props.ViewportSize = VIEW
	local ws = service("Workspace", { GetServerTimeNow = function() return clock.base + clock.now end }, { CurrentCamera = camera })

	local channels = make("Folder")
	channels.Name = "TextChannels"
	local tcs = service("TextChatService", { CanUserChatAsync = function() return true end }, {}) -- (만화 액자의 대사 — 2026-12-25 S855)
	channels.Parent = tcs
	rig.TCS, rig.channels = tcs, channels

	local ContentProvider = service("ContentProvider", {
		PreloadAsync = function(_, list, fn)
			assert(type(list) == "table", "PreloadAsync: 표가 아니다")
			ctask.wait(0.05)
			for _, id in list do
				if fn then
					fn(if type(id) == "string" then id else "", Enum.AssetFetchStatus.Success)
				end
			end
		end,
		GetAssetFetchStatus = function(_, id)
			assert(type(id) == "string", "GetAssetFetchStatus: string")
			return Enum.AssetFetchStatus.Success
		end,
		GetAssetFetchStatusChangedSignal = function(_, id)
			return Signal("fetch " .. tostring(id))
		end,
	}, { RequestQueueSize = 0 })

	local clientServices = {
		UserInputService = UIS, RunService = RS, Players = CPlayers, TextChatService = tcs, ContentProvider = ContentProvider, Workspace = ws,
		GuiService = service("GuiService", {
			GetGuiInset = function() return V(0, 58), V(0, 0) end,
			IsTenFootInterface = function() return false end,
		}, { TopbarInset = Rect.new(208, 0, 1920, 58), MenuIsOpen = false, TouchControlsEnabled = true }),
		StarterGui = service("StarterGui", { SetCoreGuiEnabled = function() end, SetCore = function() end, GetCore = function() return nil end, GetCoreGuiEnabled = function() return false end }),
		LocalizationService = service("LocalizationService", { GetCountryRegionForPlayerAsync = function() return "KR" end }, { RobloxLocaleId = "ko-kr", SystemLocaleId = "ko-kr" }),
		SoundService = service("SoundService", {}),
		AssetService = service("AssetService", { CreateEditableImage = function(_, opts)
			local img = make("EditableImage", true)
			rawget(img, "__d").props.Size = if opts and opts.Size then opts.Size else V(64, 64)
			return img
		end }),
		TweenService = service("TweenService", {
			Create = function(_, inst, info, goal)
				assert(typeofRig(inst) == "Instance" and typeofRig(info) == "TweenInfo" and type(goal) == "table", "TweenService:Create의 값")
				for k in goal do
					if not rawget(inst, "__d").def.p[k] then
						error(("TweenService:Create no property named '%s' for object '%s'"):format(tostring(k), inst.Name), 2)
					end
				end
				local tw = make("Tween", true)
				rig.alive -= 1
				local d = rawget(tw, "__d")
				d.extra = {
					play = function()
						local at = clock.now
						d.playing = at
						if info.RepeatCount < 0 then
							return
						end
						ctask.delay(info.DelayTime + info.Time * (info.RepeatCount + 1), function()
							if d.playing == at then
								if not info.Reverses then
									for k, v in goal do
										inst[k] = v
									end
								end
								signalOf(d, "Completed"):Fire(Enum.PlaybackState.Completed)
							end
						end)
					end,
					Cancel = function() d.playing = nil end,
				}
				return tw
			end,
			GetValue = function(_, a) return a end,
		}),
		MarketplaceService = service("MarketplaceService", { PromptProductPurchase = function() end, PromptGamePassPurchase = function() end }),
	}
	rig.clientServices = clientServices

	-- ---------- 통신: 서버와 화면이 같은 리모트를 본다. 값은 로블록스 통신처럼 새 표로(섞인 표는 이름 쪽이 사라지고 · 1부터 이어지지 않는 번호 열쇠는 글이 된다) ----------
	rig.ping = 0.04
	local function wire(v, depth: number)
		if type(v) == "table" and not KIND[getmetatable(v)] then
			if depth > 20 then
				error("틀: 되도는 표를 보냈다")
			end
			local out = {}
			if v[1] ~= nil then
				local i = 1
				while v[i] ~= nil do
					out[i] = wire(v[i], depth + 1)
					i += 1
				end
			else
				for k, x in v do
					out[if type(k) == "number" then tostring(k) else k] = wire(x, depth + 1)
				end
			end
			return out
		elseif type(v) == "function" or type(v) == "thread" then
			return nil
		end
		return v
	end
	local function pack(...)
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = wire(args[i], 0)
		end
		return args
	end
	rig.sent = {} -- [이름] = 화면이 서버로 보낸 수
	rig.got = {} -- [이름] = 서버가 화면으로 보낸 수
	-- 오간 것의 마지막 몇 줄(어긋남을 찾을 때 — rig.tail()). 자주 오는 것은 뺀다
	local ring, OFTEN = {}, { Move = true, Snap = true, Heroes = true, Vitals = true, Kit = true, Hit = true, Hits = true, Sums = true, Buffs = true, Hp = true }
	local function brief(v, depth): string
		if type(v) ~= "table" then
			return string.sub(tostring(v), 1, 40)
		elseif depth > 1 then
			return "{…}"
		end
		local out, n = {}, 0
		for k, x in v do
			n += 1
			if n > 8 then
				table.insert(out, "…")
				break
			end
			table.insert(out, tostring(k) .. "=" .. brief(x, depth + 1))
		end
		return "{" .. table.concat(out, ",") .. "}"
	end
	function rig.note(text: string)
		table.insert(ring, ("%.2f [%s] %s"):format(clock.now - 1000, tostring(rig.last), text))
		if #ring > 400 then
			table.remove(ring, 1)
		end
	end
	local function record(arrow: string, name: string, args)
		if not OFTEN[name] and rig.tracing then
			local list = {}
			for i = 1, args.n do
				list[i] = brief(args[i], 0)
			end
			rig.note(arrow .. " " .. name .. "(" .. string.sub(table.concat(list, ", "), 1, 260) .. ")")
		end
	end
	function rig.tail(n: number): string
		return table.concat(ring, "\n      ", math.max(1, #ring - n + 1), #ring)
	end
	rig.onSent = nil -- (시험이 본다: 서버가 화면 없는 사람에게 보낸 것)
	METHODS.FireServer = function(t, ...)
		local d = rawget(t, "__d")
		rig.sent[d.name] = (rig.sent[d.name] or 0) + 1
		local args = pack(...)
		record("화면→", d.name, args)
		push(clock.now + rig.ping, { fn = function()
			signalOf(d, "OnServerEvent"):Fire(player, table.unpack(args, 1, args.n))
		end })
	end
	METHODS.InvokeServer = function(t, ...)
		local d = rawget(t, "__d")
		rig.sent[d.name] = (rig.sent[d.name] or 0) + 1
		local args = pack(...)
		record("화면→?", d.name, args)
		local co = coroutine.running()
		push(clock.now + rig.ping, { fn = function()
			stask.spawn(function()
				local fn = d.props.OnServerInvoke
				assert(fn, "틀: 서버가 듣지 않는 것을 물었다 " .. d.name)
				local res
				local ok, err = xpcall(function()
					res = pack(fn(player, table.unpack(args, 1, args.n)))
				end, function(e)
					return place(tostring(e), debug.traceback(nil, 2))
				end)
				if not ok then
					rig.report("서버 오류", d.name .. " — " .. tostring(err))
				end
				record("서버→답", d.name, res or { n = 0 })
				push(clock.now + rig.ping, { fn = function()
					if ok then
						resume(co, true, table.unpack(res, 1, res.n))
					else
						resume(co, false, tostring(err))
					end
				end })
			end)
		end })
		local back = table.pack(coroutine.yield())
		if back[1] ~= true then
			error(back[2], 2)
		end
		return table.unpack(back, 2, back.n)
	end
	local function toClient(d, args)
		rig.got[d.name] = (rig.got[d.name] or 0) + 1
		record("서버→", d.name, args)
		push(clock.now + rig.ping, { fn = function()
			local s = signalOf(d, "OnClientEvent")
			s.queues = true
			s:Fire(table.unpack(args, 1, args.n))
		end })
	end
	METHODS.FireClient = function(t, who, ...)
		assert(type(who) == "table", "FireClient: Argument 1 missing or nil")
		if who == player then
			toClient(rawget(t, "__d"), pack(...))
		elseif rig.onSent then
			rig.onSent(rawget(t, "__d").name, who, ...)
		end
	end
	METHODS.FireAllClients = function(t, ...)
		toClient(rawget(t, "__d"), pack(...))
	end
	RStorage = setmetatable({ __path = "ReplicatedStorage" }, { __index = function(_, k)
		if k == "FindFirstChild" or k == "WaitForChild" then
			return function(_, name)
				return remotes[name] or NODE("ReplicatedStorage"):FindFirstChild(name)
			end
		elseif k == "Name" then
			return "ReplicatedStorage"
		end
		return NODE("ReplicatedStorage/" .. k)
	end })
	clientServices.ReplicatedStorage = RStorage
	-- 화면 없는 사람(파티 · 길드 · 친구를 시험할 때): 그 사람이 서버에 보낸 것처럼 부른다
	function rig.other(uid: number, name: string)
		local p = make("Player", true)
		local d = rawget(p, "__d")
		d.props.UserId, d.name, d.props.DisplayName = uid, name, name
		d.parent = SPlayers
		d.extra = rawget(player, "__d").extra
		table.insert(rig.players, p)
		signalOf(rawget(SPlayers, "__d"), "PlayerAdded"):Fire(p)
		return p
	end
	function rig.leave(p) -- 그 사람이 게임을 끈다
		local i = table.find(rig.players, p)
		if i then
			table.remove(rig.players, i)
		end
		signalOf(rawget(SPlayers, "__d"), "PlayerRemoving"):Fire(p)
	end
	function rig.from(p, name: string, ...)
		local t = remotes.LuneRemotes:FindFirstChild(name)
		local d = rawget(t, "__d")
		local args = pack(...)
		local res = nil
		if d.class == "RemoteFunction" then
			stask.spawn(function()
				res = table.pack(d.props.OnServerInvoke(p, table.unpack(args, 1, args.n)))
			end)
		else
			signalOf(d, "OnServerEvent"):Fire(p, table.unpack(args, 1, args.n))
		end
		return res and res[1]
	end

	-- ---------- 두 쪽(서버 · 화면)의 모듈 ----------
	MODULES["Client/modules/ui/pixelText"] = MODULES["Client/ui/pixelText"]
	MODULES["Client/modules/ui/pixelUI"] = MODULES["Client/ui/pixelUI"]
	local osRig = setmetatable({ clock = function() return clock.now end, time = function(t)
		if t then
			return os.time(t)
		end
		return clock.base + math.floor(clock.now)
	end, date = function(fmt, t)
		return os.date(fmt, t or (clock.base + math.floor(clock.now)))
	end }, { __index = os })
	local PROPS = { JobId = "job-1", PlaceId = 96192775933291, GameId = 10578118550, PlaceVersion = 1, PrivateServerId = "", PrivateServerOwnerId = 0, CreatorId = 0 }
	local function realm(who: string, services, tk)
		local loaded, loading = {}, {}
		local R = { loaded = loaded, services = services }
		local game = {}
		function game:GetService(name)
			local s = services[name]
			if s == nil then
				error("틀: 흉내 내지 않은 서비스 " .. tostring(name) .. "(" .. who .. ")", 2)
			end
			return s
		end
		function game:BindToClose(fn)
			R.onClose = fn
		end
		setmetatable(game, { __index = function(_, k)
			if PROPS[k] ~= nil then
				return PROPS[k]
			end
			error(tostring(k) .. " is not a valid member of DataModel", 2)
		end })
		R.game = game
		local function warnRig(...)
			local t = {}
			for i = 1, select("#", ...) do
				t[i] = tostring((select(i, ...)))
			end
			rig.report(who .. " 알림", table.concat(t, " "))
		end
		local function req(target)
			local path = if type(target) == "string" then target else rawget(target, "__path")
			local got = loaded[path]
			if got ~= nil then
				return got
			end
			local fn = MODULES[path]
			if not fn then
				error("Attempted to call require with invalid argument(s): " .. tostring(path), 2)
			end
			assert(not loading[path], "require가 되돈다 " .. tostring(path))
			loading[path] = true
			local was = rig.loading
			rig.loading = who
			local result = fn(NODE(path), game, req, tk, osRig, typeofRig, VECTOR2, RANDOM, Color3, UDim2, Enum, Instance, warnRig, function() end, ws, function() return clock.now end)
			rig.loading = was
			loading[path] = nil
			loaded[path] = result
			return result
		end
		R.require = req
		return R
	end
	rig.client = realm("화면", clientServices, ctask)
	local serverServices = { RunService = SRS, Players = SPlayers, ReplicatedStorage = RStorage, Workspace = ws, TextChatService = tcs, LocalizationService = clientServices.LocalizationService }
	rig.serverServices = serverServices
	rig.server = realm("서버", serverServices, stask)

	-- ---------- 한 화면 ----------
	function rig.frame(dt: number)
		clock.now += dt
		runDue()
		for _, s in table.clone(steps) do
			local co = coroutine.create(s.fn)
			side[co] = "화면"
			resume(co, dt)
		end
		RS.PreRender:Fire(dt)
		RS.RenderStepped:Fire(dt)
		RS.Stepped:Fire(clock.now, dt)
		SRS.Heartbeat:Fire(dt)
		RS.Heartbeat:Fire(dt)
	end
	function rig.run(seconds: number, dt: number?)
		dt = dt or 1 / 30
		for _ = 1, math.ceil(seconds / dt) do
			rig.frame(dt)
		end
	end
	-- 창 크기를 바꾼다
	function rig.resize(w: number, h: number, silent: boolean?) -- (silent = 크기가 바뀌었다는 신호 없이 — 신호를 놓친 때)
		VIEW = V(w, h)
		rig.view = VIEW
		gen += 1
		raw(camera, "ViewportSize", VIEW)
		raw(clientServices.GuiService, "TopbarInset", Rect.new(208, 0, math.max(208, w), 58))
		if silent then
			return
		end
		for _, g in table.clone(rawget(playerGui, "__d").kids) do
			local s = rawget(g, "__d").sig["@AbsoluteSize"]
			if s then
				s:Fire()
			end
		end
	end

	-- ---------- 입력 ----------
	function rig.key(name: string, on: boolean)
		local key = Enum.KeyCode[name]
		rig.lastInput = Enum.UserInputType.Keyboard
		if on == (down[key] == true) then
			return
		end
		down[key] = if on then true else nil
		local i = inputOf({ KeyCode = key, UserInputType = Enum.UserInputType.Keyboard, UserInputState = if on then Enum.UserInputState.Begin else Enum.UserInputState.End })
		UIS[if on then "InputBegan" else "InputEnded"]:Fire(i, rig.focused ~= nil or name == "Left" or name == "Right") -- (진짜 로블록스처럼: ← →는 기본 카메라 조작이 먼저 가져가 늘 「처리됨」으로 온다 — 2026-12-30 S921)
	end
	function rig.upAll()
		for key in table.clone(down) do
			if key.EnumType == "KeyCode" then
				rig.key(key.Name, false)
			end
		end
	end
	-- 그 자리를 누른다(마우스 왼쪽 · 손가락). 맨 위의 단추가 받는다. hold = 누르고 있는 화면의 수 · to = 끌어다 놓는 자리
	function rig.press(x: number, y: number, opts)
		opts = opts or {}
		local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
		local ty = if touch then Enum.UserInputType.Touch elseif opts.right then Enum.UserInputType.MouseButton2 else Enum.UserInputType.MouseButton1
		rig.lastInput = ty
		rig.mouse = V(x, y)
		local t = rig.hit(x, y)
		local i = inputOf({ UserInputType = ty, UserInputState = Enum.UserInputState.Begin, Position = Vector3Rig(x, y, 0), KeyCode = NOKEY, Delta = Vector3Rig(0, 0, 0) })
		local idp = rawget(i, "__d").props
		local function chain(sig: string, ...)
			local p = t
			while p and rawget(p, "__d").def.is.GuiObject do
				local d = rawget(p, "__d")
				if d.destroyed then
					break
				end
				local up = d.parent
				if d.sig[sig] then
					d.sig[sig]:Fire(...)
				end
				p = up
			end
		end
		local function gone(): boolean
			return rawget(t, "__d").destroyed == true
		end
		if rig.focused and t ~= rig.focused then
			METHODS.ReleaseFocus(rig.focused, false)
		end
		if t then
			chain("MouseEnter", x, y)
			chain("InputBegan", i)
			if not gone() and rawget(t, "__d").sig.MouseButton1Down and not opts.right then
				rawget(t, "__d").sig.MouseButton1Down:Fire(x, y)
			end
		end
		if not touch then
			down[ty] = true
		end
		UIS.InputBegan:Fire(i, t ~= nil)
		for _ = 1, opts.hold or 1 do
			rig.frame(1 / 30)
		end
		local ex, ey = x, y
		if opts.to then
			ex, ey = opts.to.X, opts.to.Y
			for s = 1, 4 do
				local mx, my = x + (ex - x) * s / 4, y + (ey - y) * s / 4
				rig.mouse = V(mx, my)
				idp.UserInputState = Enum.UserInputState.Change
				idp.Position = Vector3Rig(mx, my, 0)
				local moved = if touch then i else inputOf({ UserInputType = Enum.UserInputType.MouseMovement, UserInputState = Enum.UserInputState.Change, Position = Vector3Rig(mx, my, 0), KeyCode = NOKEY, Delta = Vector3Rig((ex - x) / 4, (ey - y) / 4, 0) })
				chain("InputChanged", moved)
				UIS.InputChanged:Fire(moved, false)
				rig.frame(1 / 30)
			end
		end
		idp.UserInputState = Enum.UserInputState.End
		if not touch then
			down[ty] = nil
		end
		if t and not gone() then
			chain("InputEnded", i)
			local d = rawget(t, "__d")
			if not gone() and not opts.right and rig.hit(ex, ey) == t then
				if d.def.is.TextBox then
					METHODS.CaptureFocus(t)
				elseif d.def.is.GuiButton then
					for _, sig in { "MouseButton1Up", "MouseButton1Click", "Activated" } do
						if d.sig[sig] and not d.destroyed then
							if sig == "Activated" then
								d.sig[sig]:Fire(i, 1)
							else
								d.sig[sig]:Fire(ex, ey)
							end
						end
					end
				end
			end
			chain("MouseLeave", ex, ey)
		end
		UIS.InputEnded:Fire(i, t ~= nil)
		return t
	end
	-- 화면에 대고 있는 손가락 하나(여럿을 함께 댈 수 있다 — 조이스틱을 민 채 점프 · 기술을 누른다): 대자마자 돌아온다 → { move(x, y) · up() }. 시간은 부른 쪽이 흘린다
	function rig.finger(x: number, y: number)
		local t = rig.hit(x, y)
		rig.lastInput = Enum.UserInputType.Touch
		local i = inputOf({ UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, Position = Vector3Rig(x, y, 0), KeyCode = NOKEY, Delta = Vector3Rig(0, 0, 0) })
		local idp = rawget(i, "__d").props
		local function chain(sig: string, ...)
			local p = t
			while p and rawget(p, "__d").def.is.GuiObject do
				local d = rawget(p, "__d")
				if d.destroyed then
					break
				end
				local up = d.parent
				if d.sig[sig] then
					d.sig[sig]:Fire(...)
				end
				p = up
			end
		end
		chain("InputBegan", i)
		UIS.InputBegan:Fire(i, t ~= nil)
		local F = { hit = t, down = true }
		function F.move(mx: number, my: number)
			idp.UserInputState = Enum.UserInputState.Change
			idp.Position = Vector3Rig(mx, my, 0)
			x, y = mx, my
			chain("InputChanged", i)
			UIS.InputChanged:Fire(i, t ~= nil)
		end
		function F.up()
			if not F.down then
				return
			end
			F.down = false
			idp.UserInputState = Enum.UserInputState.End
			chain("InputEnded", i)
			if t and not rawget(t, "__d").destroyed and rawget(t, "__d").def.is.GuiButton and rig.hit(x, y) == t then
				for _, sig in { "MouseButton1Up", "MouseButton1Click", "Activated" } do
					local d = rawget(t, "__d")
					if d.sig[sig] and not d.destroyed then
						if sig == "Activated" then
							d.sig[sig]:Fire(i, 1)
						else
							d.sig[sig]:Fire(x, y)
						end
					end
				end
			end
			UIS.InputEnded:Fire(i, t ~= nil)
		end
		return F
	end
	-- 손가락으로 하는 기기로(화면 크기도 폰으로)
	function rig.touchMode(on: boolean)
		raw(UIS, "TouchEnabled", on)
		raw(UIS, "KeyboardEnabled", not on)
		raw(UIS, "MouseEnabled", not on)
		raw(UIS, "PreferredInput", if on then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse)
	end
	return rig
end
