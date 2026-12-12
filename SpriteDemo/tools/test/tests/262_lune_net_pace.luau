-- 「달의 계승자」 — 요청의 빈도(2026-12-11 S721 — 스스로 찾은 것: 크리에이터 대시보드 오류 보고 V3400 「Net: 'Market' 요청이 빈도 제한을 넘어 버려졌다」 하루 14번)
--  그 전: 서버가 빈도를 넘긴 묻는 요청(RemoteFunction)을 버려 클라이언트는 nil을 받았다 — 경매장에서 빠르게 누르면 「지금은 경매장을 쓸 수 없다」는 빨간 글.
--  이제: 클라이언트(net.luau Net.Invoke)가 Pace.wait만큼 기다렸다 보낸다.
--  보는 것: ① 서버의 통(Pace.allow)은 예전 net.luau의 셈 그대로 ② 묻는 요청 패킷마다 — 한꺼번에 30번 · 답을 받자마자 다시 60번 —
--   기다렸다 보내면 서버가 하나도 버리지 않는다(오는 길 0.05 ~ 0.25초 · 차례는 지킨다) ③ 기다리지 않으면 버려졌다(시험이 헛돌지 않게)
--   ④ 빈도 안에서는 기다리지 않는다 ⑤ 기다림이 끝없이 쌓이지 않는다
local Pace = req("ReplicatedStorage/shared/lune/net/pace")
local packets = req("ReplicatedStorage/shared/lune/net/packets")

local seed = 12345
local function rnd(): number -- 시험마다 같은 흔들림(0 ~ 1)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

-- ① 예전 net.luau의 takeToken(2026-12-11 S721 전) 그대로
local function oldTake(bucket, limit, now)
	if bucket.tokens == nil then
		bucket.tokens, bucket.last = limit.Burst, now
	end
	bucket.tokens = math.min(limit.Burst, bucket.tokens + (now - bucket.last) * limit.PerSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end
do
	local limit = { PerSecond = 3, Burst = 6 }
	local a, b, t, same = {}, {}, 0, 0
	for _ = 1, 400 do
		t += rnd() * 0.6
		if oldTake(a, limit, t) == Pace.allow(b, limit, t) then
			same += 1
		end
	end
	eq(same, 400, "서버의 통(Pace.allow)은 예전 net.luau의 셈과 400번 모두 같다")
end

-- 서버가 받는 차례대로 세어 버려진 수를 돌려준다. sends = 클라이언트가 보낸 때들(차례대로)
local function drops(limit, sends): number
	local bucket, at, n = {}, -math.huge, 0
	for _, s in sends do
		at = math.max(at, s + 0.05 + rnd() * 0.2) -- 오는 길(차례는 지킨다 — 리모트는 보낸 차례로 닿는다)
		if not Pace.allow(bucket, limit, at) then
			n += 1
		end
	end
	return n
end

local fns = {}
for name, def in packets do
	if def.Kind == "Function" and def.Direction == "ClientToServer" and def.RateLimit then
		table.insert(fns, name)
	end
end
table.sort(fns)
expect(#fns >= 20, ("묻는 요청 패킷 %d개를 본다"):format(#fns))

local badBurst, badSeq, waitMax = {}, {}, 0
for _, name in fns do
	local limit = packets[name].RateLimit
	-- 한꺼번에 30번(답을 기다리지 않고 따로따로 부른다 — 매크로 보고처럼)
	local st, sends = {}, {}
	for _ = 1, 30 do
		local w = Pace.wait(st, limit, 0)
		waitMax = math.max(waitMax, w)
		table.insert(sends, w)
	end
	if drops(limit, sends) > 0 then
		table.insert(badBurst, name)
	end
	-- 답을 받자마자 다시(경매장의 한 번에 하나): 답은 0.05 ~ 0.35초 뒤
	local st2, sends2, now = {}, {}, 10
	for _ = 1, 60 do
		local send = now + Pace.wait(st2, limit, now)
		table.insert(sends2, send)
		now = send + 0.05 + rnd() * 0.3
	end
	if drops(limit, sends2) > 0 then
		table.insert(badSeq, name)
	end
end
eq(table.concat(badBurst, " · "), "", "② 한꺼번에 30번: 기다렸다 보내면 서버가 버리는 패킷이 없다")
eq(table.concat(badSeq, " · "), "", "② 답을 받자마자 다시 60번: 기다렸다 보내면 서버가 버리는 패킷이 없다")

-- ③ 기다리지 않으면(예전): 경매장을 한꺼번에 30번 · 답을 받자마자 0.1초마다 — 버려졌다
do
	local limit = packets.Market.RateLimit
	local sends = {}
	for _ = 1, 30 do
		table.insert(sends, 0)
	end
	expect(drops(limit, sends) > 0, "③ 예전처럼 기다리지 않으면 경매장 요청이 버려진다(한꺼번에 30번)")
	local seq = {}
	for i = 1, 60 do
		table.insert(seq, i * 0.1)
	end
	expect(drops(limit, seq) > 0, "③ 예전처럼 기다리지 않으면 경매장 요청이 버려진다(0.1초마다)")
end

-- ④ 빈도 안이면 기다리지 않는다: 경매장을 0.5초마다 100번 · 길드를 처음 5번 한꺼번에
do
	local st, waited = {}, 0
	for i = 1, 100 do
		waited += Pace.wait(st, packets.Market.RateLimit, i * 0.5)
	end
	eq(waited, 0, "④ 경매장을 0.5초마다(초당 2번 · 서버는 3번까지) 부르면 한 번도 기다리지 않는다")
	local g, gw = {}, 0
	for _ = 1, packets.Guild.RateLimit.Burst - Pace.SPARE do
		gw += Pace.wait(g, packets.Guild.RateLimit, 0)
	end
	eq(gw, 0, "④ 처음 몇 번(서버 통 - 1)은 한꺼번에 불러도 기다리지 않는다")
end

-- ⑤ 기다림: 30번째도 (30 - 통) ÷ (초당 x 0.9)초를 넘지 않고 · 쉬면 다시 찬다
do
	local L = packets.Market.RateLimit
	local cap = L.Burst - Pace.SPARE
	local st, last = {}, 0
	for _ = 1, 30 do
		last = Pace.wait(st, L, 0)
	end
	expect(math.abs(last - (30 - cap) / (L.PerSecond * Pace.RATE)) < 1e-6, ("⑤ 경매장 30번째의 기다림 %.2f초 = (30 - %d) ÷ %.1f"):format(last, cap, L.PerSecond * Pace.RATE))
	eq(Pace.wait(st, L, 60), 0, "⑤ 1분 쉬면 통이 다시 차 바로 보낸다")
	expect(waitMax < 40, ("⑤ 모든 패킷의 30번째 기다림이 40초 안(가장 긴 것 %.1f초)"):format(waitMax))
end

-- ⑥ 문(2026-12-12 S732 — 제보 「아딕도 가끔 화면만 깜빡거려요」): 인터넷이 4초 끊겼다 이어져 밀린 자리 보고(초당 10번) 40개가 한꺼번에 닿으면 뒤의 것이 버려져
--  서버는 옛 자리를 안다(문에서 멀다 → 거절). 화면이 0.25초 뒤 다시 알리면 받는다(boot.luau의 문)
do
	local limit, bucket = packets.Move.RateLimit, {}
	Pace.allow(bucket, limit, 0)
	local last = 0
	for i = 1, 40 do
		if Pace.allow(bucket, limit, 4) then
			last = i
		end
	end
	expect(last < 40, ("밀린 보고 40개 가운데 %d번째까지만 받는다(마지막 자리 = 문 앞이 버려진다)"):format(last))
	expect(Pace.allow(bucket, limit, 4.25), "0.25초 뒤의 보고는 받는다")
end

-- ⑦ 보내기만 하는 요청 가운데 Queue가 적힌 것(2026-12-12 S734 — 라이브 하루 반에 SkillAuto · StatAuto · SkillUp · StatAdd 10번이 버려졌다): 0.04초마다 60번 눌러도 버려지지 않고 차례로 간다
do
	local bad, n, tested = {}, 0, {}
	for name, def in packets do
		if def.Queue then
			n += 1
			tested[name] = true
			expect(def.Kind == "Event" and def.Direction == "ClientToServer" and def.RateLimit ~= nil, ("⑦ %s: Queue는 보내기만 하는 요청에만"):format(name))
			local st, sends, cut, order = {}, {}, 0, true
			for i = 1, 60 do
				local now = i * 0.04
				local w = Pace.hold(st, def.RateLimit, now)
				if w then
					order = order and now + w >= (sends[#sends] or 0)
					table.insert(sends, now + w)
					expect(w <= Pace.MAX, ("⑦ %s: 기다림이 %d초를 넘지 않는다"):format(name, Pace.MAX))
				else
					cut += 1
				end
			end
			if drops(def.RateLimit, sends) > 0 or not order then
				table.insert(bad, name)
			end
			expect(#sends + cut == 60 and #sends >= def.RateLimit.Burst - 1, ("⑦ %s: 60번 가운데 %d번을 보낸다(밀린 %d번은 보내지 않는다)"):format(name, #sends, cut))
		end
	end
	eq(table.concat(bad, " · "), "", "⑦ Queue 패킷: 빠르게 눌러도 서버가 버리지 않고 차례도 바뀌지 않는다")
	expect(n >= 13, ("⑦ Queue 패킷 %d개"):format(n))
	for _, name in { "StatAdd", "StatAuto", "SkillUp", "SkillDown", "SkillAuto", "Keys", "Sound", "Quest", "Cine" } do
		expect(tested[name], "⑦ " .. name .. "은(는) 줄을 선다")
	end
	for _, name in { "Move", "Skill", "Pickup", "PetPick", "Item", "Potion" } do
		expect(not tested[name], "⑦ " .. name .. "은(는) 늦게 보내지 않는다")
	end
	-- 찍기 한 번 · 설정 저장 한 번은 바로 간다
	eq(Pace.hold({}, packets.SkillUp.RateLimit, 5), 0, "⑦ 한 번 누르면 바로 보낸다")
	-- 보내지 않은 것은 통을 더 비우지 않는다: 오래 눌러도 쉬면 바로 돌아온다
	local st = {}
	for _ = 1, 500 do
		Pace.hold(st, packets.StatAuto.RateLimit, 0)
	end
	eq(Pace.hold(st, packets.StatAuto.RateLimit, 6), 0, "⑦ 500번을 한꺼번에 눌러도 6초 뒤에는 바로 보낸다")
end
