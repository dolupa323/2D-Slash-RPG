-- 손의 기록(2026-11-13 사용자: "다른 매크로 탐지 상용게임에서 어떤 알고리즘을 사용하고 로그를 어떻게 수집하는지 더 자세하게 알아봐야할거같아" ·
--  "진짜 매크로는 잡지도못하고"). 공방 design/macro.js의 input · 서버 macroGuard.luau(Macro "input") · sim/macro.luau Macro.inputNote.
--  조사: Irdeto(2023 「Visualize evidence to catch bots with confidence」) — 봇은 같은 점을 되풀이해 누르고(가장 많이 누른 25%의 점이 사람 약 25% · 봇 53.8%),
--   누르는 시간의 흔들림이 너무 작다(사분위 범위 봇 3ms · 사람 36ms).
--  여기서 세는 것(every초마다 서버로 — 그 사이 누른 것이 없으면 보내지 않는다):
--   kt = 키보드 키 · 마우스 단추를 누른 수(뗄 때 센다) · kz = 그 가운데 누른 시간이 zeroHold초보다 짧은 수
--        (AutoHotkey의 Send 같은 프로그램은 누름과 뗌을 한꺼번에 보내 같은 프레임에 둘 다 온다 — 사람의 손가락은 한 프레임 안에 누르고 뗄 수 없다)
--   tt = 폰의 터치 수 · ts = 그 가운데 지난 ring번의 터치(바로 앞의 것은 빼고 — Irdeto: 사람도 같은 자리를 잇달아 누를 수 있다) 가운데 하나와 같은 점(픽셀)인 수
--        (오토 클리커 앱은 정해 둔 점을 누른다 — 손가락의 닿는 점은 몇 점씩 흔들린다)
--  2026-11-16 손의 분석(사용자: "버튼을 입력하는 주기, 어디를 누르는지 … 고정 프로그램과 사람의 차이를 분석하는게 주 매커니즘이 되어야해") — 같은 단추(키마다 · 폰은 near점 안의 터치 묶음마다)끼리:
--   it · ir = 잇달아 누른 간격(gapMax초 이하) 가운데 앞 간격이 있는 것의 수 · 그 가운데 앞 간격과 tol프레임 안으로 같은 수(「같은 주기」 — 고정 주기 프로그램은 거의 모두)
--   ht · hr = 짧게 누른 것(hold.max초 이하)의 길이 가운데 앞의 것이 있는 수 · 그 가운데 앞의 길이와 tol프레임 안으로 같은 수(「같은 누름 길이」) · tz = 폰의 터치 가운데 한 프레임도 안 된 수
--   top = 이 1분에 가장 많이 누른 단추의 누른 수 · sv = 「고른 빠르기」: 한 단추를 분마다 누른 수가 지난 steady.win분 동안 모두 steady.rate번 넘을 때 그 흔들림(변동 계수 x 1000 — 가장 작은 단추의 것)
--   로블록스는 입력을 프레임마다 알린다 — 화면이 느리면(한 프레임이 frameMax초 넘으면) 눈금이 거칠어 사람도 같아 보이므로 it · ht는 세지 않는다(sv는 수를 세므로 상관없다)
--  글자를 쓰는 칸(채팅 · 닉네임)에 쓰는 키는 세지 않는다(gameProcessed). 어떤 키를 눌렀는지는 보내지 않는다 — 수만 보낸다.
--  [제가 정한 것] 모두(숫자는 공방 macro.js input)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local D = require(ReplicatedStorage.shared.lune.data["macro.generated"]).input
local CF = require(ReplicatedStorage.shared.lune.data["macro.generated"]).confirm -- 확정(2026-11-16 — 아래 InputStat.checkBegin)

local InputStat = {}

local KEYS = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
}

-- 셈만(시험이 직접 부른다): 새 통
--  src[단추] = { last 마지막으로 누른 때 · g 앞 간격 · h 앞의 누름 길이 · n 이 1분에 누른 수 · it · ir · ht · hr 이 1분에 견준 간격 · 길이(같은 수) · mins 지난 분들의 누른 수 · idle 누르지 않은 분 } · spots = 폰의 터치 묶음 { x, y, id, at }
--  (간격 · 길이는 단추마다 따로 세고, 1분마다 가장 많이 견준 단추의 것만 보낸다 — 사람이 걷는 키를 섞어 눌러도 프로그램이 누르는 단추의 몫이 묽어지지 않게)
function InputStat.new()
	return { kt = 0, kz = 0, tt = 0, ts = 0, tz = 0, it = 0, ir = 0, ht = 0, hr = 0, down = {}, ring = {}, prev = nil :: string?, src = {}, spots = {}, seq = 0 }
end

local function srcOf(c, id: string)
	local s = c.src[id]
	if not s then
		s = { n = 0, mins = {}, idle = 0, it = 0, ir = 0, ht = 0, hr = 0 }
		c.src[id] = s
	end
	return s
end
-- 그 단추를 눌렀다: 누른 수 · 앞 간격과 견준다. t = nil이면 수만 · tol = nil(화면이 느리다)이면 간격을 견주지 않고 앞 간격도 버린다
local function press(c, id: string, t: number?, tol: number?)
	local s = srcOf(c, id)
	s.n += 1
	if not t then
		return
	end
	local last = s.last
	s.last = t
	if not last or not tol then
		s.g = nil
		return
	end
	local g = t - last
	if g <= 0 or g > D.gapMax then
		s.g = nil -- (쉼 — 다시 누르기 시작한 뒤의 간격부터 견준다)
		return
	end
	if s.g then
		s.it += 1
		if math.abs(g - s.g) <= tol then
			s.ir += 1
		end
	end
	s.g = g
end
-- 그 단추를 뗐다: 짧게 누른 것의 길이를 앞의 것과 견준다
local function release(c, id: string, hold: number, tol: number?)
	local s = c.src[id]
	if not s then
		return
	end
	if not tol or hold > D.hold.max then
		s.h = nil
		return
	end
	if s.h then
		s.ht += 1
		if math.abs(hold - s.h) <= tol then
			s.hr += 1
		end
	end
	s.h = hold
end

-- ---------- 확정(2026-11-16 사용자: "그러면 매크로만 잡을수있는 정확한 설계로 바꿔야하는거 아닌가?" — 공방 design/macro.js의 confirm) ----------
--  「매크로 확인」 문제가 떠 있는 동안의 손을 문제마다 따로 센다(c.chk): 단추마다 { n 누른 수 · first · last 첫 · 마지막 누름 · it · ir 견준 간격 · 앞과 같은 수 · tt · ts 터치 · 같은 점 · kt · kz 키 · 한 프레임 }.
--  한 단추가 presses번 · span초를 넘으면 그 단추의 것을 한 번 보낸다(InputStat.checkReport) — 기계인지는 서버가 정한다(sim/macro.luau Macro.during).
--  사람은 문제가 뜨면 사냥 단추를 멈추고 그림을 누른다 — 화면을 보지 않는 프로그램만 같은 단추를 그대로 누른다
function InputStat.checkBegin(c, token: any)
	c.chk = { token = token, src = {}, sent = false }
end
function InputStat.checkEnd(c)
	c.chk = nil
end
local function chkOf(c, id: string, t: number)
	local b = c.chk.src[id]
	if not b then
		b = { n = 0, first = t, last = t, it = 0, ir = 0, tt = 0, ts = 0, kt = 0, kz = 0 }
		c.chk.src[id] = b
	end
	return b
end
-- 문제가 떠 있는 동안 그 단추를 눌렀다(px = 폰의 터치가 닿은 점(픽셀) — 키는 nil).
--  같은 점 = 이 문제 동안 그 단추에서 이미 누른 점과 같다(바로 앞의 것도 센다 — 날마다의 ts는 바로 앞을 빼서 한 점만 누르는 오토 클리커가 0%로 나온다. 여기서는 문제가 화면을 덮고 있는 동안이라 넣는다)
local function chkPress(c, id: string, t: number, tol: number?, px: string?)
	local b = chkOf(c, id, t)
	local same: boolean? = nil
	if px then
		b.px = b.px or {}
		same = b.px[px] == true
		b.px[px] = true
	end
	b.n += 1
	if b.at and tol then
		local g = t - b.at
		if g > 0 and g <= D.gapMax then
			if b.g then
				b.it += 1
				if math.abs(g - b.g) <= tol then
					b.ir += 1
				end
				b.tolMax = math.max(b.tolMax or 0, tol) -- 견준 동안 가장 느렸던 화면(2026-11-30 — 느린 화면에서는 사람의 간격도 같아 보인다: 서버가 「느린 같은 주기」 확정에 본다)
			end
			b.g = g
		else
			b.g = nil
		end
	else
		b.g = nil
	end
	b.at, b.last = t, t
	if same ~= nil then
		b.tt += 1
		if same then
			b.ts += 1
		end
	end
end
-- 보낼 때인가: 한 단추가 presses번 · span초를 넘었다 → 그 단추의 것(문제 하나에 한 번) · 아니면 nil
function InputStat.checkReport(c)
	local k = c.chk
	if not k or k.sent or not CF then
		return nil
	end
	for _, b in k.src do
		if b.n >= CF.presses and b.last - b.first >= CF.span then
			k.sent = true
			local function cap(n: number): number
				return math.min(n, D.max)
			end
			-- f = 간격을 견준 동안 가장 느렸던 한 프레임(0.1ms — 견준 것이 없으면 nil · 2026-11-30 공방 design/macro.js confirm.frame)
			return { n = cap(b.n), span = math.floor(b.last - b.first), it = cap(b.it), ir = cap(b.ir), tt = cap(b.tt), ts = cap(b.ts), kt = cap(b.kt), kz = cap(b.kz), f = if b.tolMax then cap(math.ceil(b.tolMax / D.tol * 10000)) else nil }
		end
	end
	return nil
end

-- 키 · 단추를 눌렀다(id = 그 키 · 단추의 이름 · t = os.clock() · tol = 견줄 폭(초) — 없으면 간격을 보지 않는다)
function InputStat.keyDown(c, id: string, t: number, tol: number?)
	c.down[id] = t
	press(c, id, t, tol)
	if c.chk then
		chkPress(c, id, t, tol, nil)
	end
end
-- 뗐다: 누른 시간이 zeroHold초보다 짧으면 kz. slow = 화면이 느리다(한 프레임이 길면 사람이 누르고 뗀 것도 같은 프레임에 올 수 있다 — 세지 않는다)
function InputStat.keyUp(c, id: string, t: number, slow: boolean?, tol: number?)
	local t0 = c.down[id]
	c.down[id] = nil
	if not t0 or slow then
		return
	end
	c.kt += 1
	if t - t0 < D.zeroHold then
		c.kz += 1
	end
	if c.chk and c.chk.src[id] then -- 문제가 떠 있는 동안 누른 키
		local b = c.chk.src[id]
		b.kt += 1
		if t - t0 < D.zeroHold then
			b.kz += 1
		end
	end
	release(c, id, t - t0, tol)
end
-- 터치가 닿았다(x, y = 화면의 점 · t · tol = 위와 같다) → 그 터치의 묶음(뗄 때 InputStat.touchUp에 넘긴다)
function InputStat.touch(c, x: number, y: number, t: number?, tol: number?): string
	local key = math.floor(x + 0.5) .. "," .. math.floor(y + 0.5)
	c.tt += 1
	local same = key ~= c.prev and table.find(c.ring, key) ~= nil
	if same then
		c.ts += 1
	end
	if c.prev then
		table.insert(c.ring, c.prev) -- (바로 앞의 것은 다음 터치부터 견준다)
		while #c.ring > D.ring do
			table.remove(c.ring, 1)
		end
	end
	c.prev = key
	-- 묶음(같은 단추로 본다): near점 안의 가장 가까운 것 · 없으면 새로(가장 많이 spots곳 — 넘으면 가장 오래 안 쓴 것을 버린다)
	c.seq += 1
	local best, bestD = nil, D.near * D.near
	for _, sp in c.spots do
		local d = (sp.x - x) ^ 2 + (sp.y - y) ^ 2
		if d <= bestD then
			best, bestD = sp, d
		end
	end
	if not best then
		if #c.spots >= D.spots then
			local old = 1
			for i, sp in c.spots do
				if sp.at < c.spots[old].at then
					old = i
				end
			end
			c.src[c.spots[old].id] = nil
			table.remove(c.spots, old)
		end
		best = { x = x, y = y, id = "t" .. c.seq, at = c.seq }
		table.insert(c.spots, best)
	end
	best.at = c.seq
	press(c, best.id, t, tol)
	if c.chk and t then
		chkPress(c, best.id, t, tol, key)
	end
	return best.id
end
-- 터치를 뗐다(id = InputStat.touch가 준 묶음 · t0 닿은 때 · t 뗀 때)
function InputStat.touchUp(c, id: string, t0: number, t: number, slow: boolean?, tol: number?)
	if slow then
		return
	end
	-- (화면이 고울 때만 — 한 프레임이 길면 사람의 아주 짧은 터치(20 ~ 30ms)도 한 프레임 안에 닿고 떨어진다)
	if tol and t - t0 < D.zeroHold then
		c.tz += 1
	end
	release(c, id, t - t0, tol)
end
-- 1분이 지났다: 단추마다 누른 수를 지난 분들에 넣고 「고른 빠르기」를 낸다 → 가장 많이 누른 단추의 수 · 변동 계수 x 1000(볼 수 없으면 nil)
local function minute(c): (number, number?)
	local S = D.steady
	local top, best = 0, nil
	local gone = {}
	c.it, c.ir, c.ht, c.hr = 0, 0, 0, 0
	for id, s in c.src do
		top = math.max(top, s.n)
		if s.it > c.it then -- 가장 많이 견준 단추의 간격 · 길이
			c.it, c.ir = s.it, s.ir
		end
		if s.ht > c.ht then
			c.ht, c.hr = s.ht, s.hr
		end
		s.it, s.ir, s.ht, s.hr = 0, 0, 0, 0
		table.insert(s.mins, s.n)
		while #s.mins > S.win do
			table.remove(s.mins, 1)
		end
		if #s.mins >= S.win then
			local ok, sum = true, 0
			for _, n in s.mins do
				if n < S.rate then
					ok = false
					break
				end
				sum += n
			end
			if ok then
				local mean = sum / #s.mins
				local q = 0
				for _, n in s.mins do
					q += (n - mean) ^ 2
				end
				local cv = math.sqrt(q / #s.mins) / mean
				best = if best then math.min(best, cv) else cv
			end
		end
		s.idle = if s.n == 0 then (s.idle or 0) + 1 else 0
		s.n = 0
		if s.idle >= S.win then
			table.insert(gone, id)
		end
	end
	for _, id in gone do -- 오래 누르지 않은 단추는 잊는다
		c.src[id] = nil
		for i, sp in c.spots do
			if sp.id == id then
				table.remove(c.spots, i)
				break
			end
		end
	end
	return top, if best then math.min(1000, math.floor(best * 1000 + 0.5)) else nil
end
-- 보낼 것을 꺼내고 수를 0으로(누르고 있는 키 · 지난 터치의 점 · 단추마다의 지난 분들은 둔다) → 없으면 nil. every초(1분)마다 한 번 부른다
function InputStat.take(c)
	local top, sv = minute(c)
	if c.kt + c.tt == 0 then
		return nil
	end
	local function cap(n: number): number
		return math.min(n, D.max)
	end
	local out = { kt = cap(c.kt), kz = cap(c.kz), tt = cap(c.tt), ts = cap(c.ts), tz = cap(c.tz), it = cap(c.it), ir = cap(c.ir), ht = cap(c.ht), hr = cap(c.hr), top = cap(top), sv = sv }
	c.kt, c.kz, c.tt, c.ts, c.tz, c.it, c.ir, c.ht, c.hr = 0, 0, 0, 0, 0, 0, 0, 0, 0
	return out
end

-- 게임에서: 입력을 듣고 every초마다 send(통)
--  opts = { checkToken = 떠 있는 「매크로 확인」 문제의 이름표(없으면 nil), sendCheck = 문제가 떠 있는 동안의 손을 보낸다 } — 확정(2026-11-16)
function InputStat.start(send: (any) -> (), opts: any?)
	local c = InputStat.new()
	local function checkStep()
		if not opts or not opts.checkToken then
			return
		end
		local token = opts.checkToken()
		if token ~= (c.chk and c.chk.token) then -- 문제가 떴다 · 닫혔다 · 다른 문제가 떴다
			if token ~= nil then
				InputStat.checkBegin(c, token)
			else
				InputStat.checkEnd(c)
			end
		end
	end
	local function checkSend()
		local r = InputStat.checkReport(c)
		if r and opts and opts.sendCheck then
			opts.sendCheck(r)
		end
	end
	-- 화면이 느린 때(한 프레임이 1/30초 넘은 뒤 0.5초 동안)는 키를 세지 않는다 · frame = 요즘의 한 프레임(초 — 간격을 견줄 폭 · frameMax 넘으면 견주지 않는다)
	local slowUntil = 0
	local frame = 1 / 60
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		frame += (dt - frame) * 0.1
		if dt > 1 / 30 then
			slowUntil = os.clock() + 0.5
		end
		checkStep()
	end)
	local function tolAt(now: number): number?
		return if now >= slowUntil and frame <= D.frameMax then frame * D.tol else nil
	end
	local touches = setmetatable({}, { __mode = "k" }) -- [그 터치] = { 묶음, 닿은 때 }
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		local ty = input.UserInputType
		local now = os.clock()
		if ty == Enum.UserInputType.Touch then
			touches[input] = { InputStat.touch(c, input.Position.X, input.Position.Y, now, tolAt(now)), now }
		elseif KEYS[ty] and not (gameProcessed and ty == Enum.UserInputType.Keyboard and UserInputService:GetFocusedTextBox() ~= nil) then
			InputStat.keyDown(c, if ty == Enum.UserInputType.Keyboard then input.KeyCode.Name else ty.Name, now, tolAt(now))
		end
		checkSend()
	end)
	UserInputService.InputEnded:Connect(function(input)
		local ty = input.UserInputType
		local now = os.clock()
		if ty == Enum.UserInputType.Touch then
			local rec = touches[input]
			touches[input] = nil
			if rec then
				InputStat.touchUp(c, rec[1], rec[2], now, now < slowUntil, tolAt(now))
			end
		elseif KEYS[ty] then
			InputStat.keyUp(c, if ty == Enum.UserInputType.Keyboard then input.KeyCode.Name else ty.Name, now, now < slowUntil, tolAt(now))
		end
		checkSend()
	end)
	task.spawn(function()
		while true do
			task.wait(D.every)
			local out = InputStat.take(c)
			if out then
				send(out)
			end
		end
	end)
end

return InputStat
