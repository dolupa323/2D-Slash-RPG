-- 「달의 계승자」 — 손의 분석(2026-11-16 사용자: "미끼는 그냥 지표일뿐 별 변별력이없어 … 버튼을 입력하는 주기, 어디를 누르는지, 사냥 패턴에대한 것이라던지
--  이런 고정 프로그램과 사람의 차이를 분석하는게 주 매커니즘이 되어야해 지금은 매크로 탐지 로직이 제대로 동작하고있지않아").
--  client inputStat.luau(같은 주기 · 누름 길이 · 고른 빠르기 · 같은 점) · sim/macro.luau(inputNote · scoreOf · proof) · 공방 design/macro.js input · proof
--  보는 것: ① 화면의 셈 — 프레임 눈금(60fps)에 맞춘 가짜 입력을 흘려: 고정 주기 프로그램 · 주기를 흩는 오토 클리커 · 사람 흉내(간격 · 길이가 어긋나고 쉰다)
--   ② 서버의 셈 — 그 값이 날마다의 칸 · 항목 · 종합 점수로 ③ 증거 = 손의 넷 가운데 둘 ④ 미끼만으로는 15 ⑤ 옛 화면(새 칸 없음)도 받는다 ⑥ 느린 화면에서는 주기를 보지 않는다
--  (사람 흉내의 숫자는 출처의 값 — 간격 표준편차 20ms 넘게(신영진 2012 · 마인크래프트 안티치트) · 누름 길이 사분위 범위 36ms(Irdeto 2023) — 실제 우리 게임 사람의 값이 아니다)
SERVICE("UserInputService", { InputBegan = { Connect = function() end }, InputEnded = { Connect = function() end }, GetFocusedTextBox = function() return nil end })
local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
-- (2026-12-01 사용자 "이제 매크로 임의판단 자동제재는 하지마": 게임의 설계는 자동 제재를 모두 껐다(design/macro.js auto — 그 모습은 시험 218). 이 시험은 그 셈 자체가 맞는지를 보므로 켜 놓고 본다 — 끝에서 되돌린다)
local AUTO_WAS = table.clone(Macro.DATA.auto or {})
for k in Macro.DATA.auto or {} do
	Macro.DATA.auto[k] = true
end
local IS = req("Client/lune/inputStat")
local D = Macro.DATA
local IN = D.input

-- 정해진 씨앗의 난수(시험이 늘 같게)
local seed = 12345
local function rnd(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local function gauss(): number
	return math.sqrt(-2 * math.log(math.max(1e-9, rnd()))) * math.cos(2 * math.pi * rnd())
end
local FRAME = 1 / 60
local TOL = FRAME * IN.tol
local function snap(t: number): number -- 로블록스는 입력을 프레임마다 알린다
	return math.ceil(t / FRAME) * FRAME
end

-- 한 단추를 minutes분 동안 누른다: gap() = 다음 누름까지(초) · hold() = 누르고 있는 시간(초) · 키(touch = nil) 또는 터치({ x, y, jitter })
--  → 분마다의 보낼 것들
local function run(minutes: number, gap: () -> number, hold: () -> number, touch: any?, tol: number?)
	local c = IS.new()
	local outs = {}
	local t = 0
	for m = 1, minutes do
		local stop = m * 60
		while t < stop do
			local t0, t1 = snap(t), snap(t + hold())
			if touch then
				local id = IS.touch(c, touch.x + (if touch.jitter then gauss() * touch.jitter else 0), touch.y + (if touch.jitter then gauss() * touch.jitter else 0), t0, tol)
				IS.touchUp(c, id, t0, t1, false, tol)
			else
				IS.keyDown(c, "Z", t0, tol)
				IS.keyUp(c, "Z", t1, false, tol)
			end
			t += gap()
		end
		table.insert(outs, IS.take(c) or false)
	end
	return outs
end
local function sum(outs)
	local s = { kt = 0, kz = 0, tt = 0, ts = 0, tz = 0, it = 0, ir = 0, ht = 0, hr = 0, sn = 0, svMin = math.huge, svMax = 0, top = 0 }
	for _, o in outs do
		if o then
			for _, f in { "kt", "kz", "tt", "ts", "tz", "it", "ir", "ht", "hr" } do
				s[f] += o[f]
			end
			s.top = math.max(s.top, o.top)
			if o.sv then
				s.sn += 1
				s.svMin, s.svMax = math.min(s.svMin, o.sv), math.max(s.svMax, o.sv)
			end
		end
	end
	return s
end
-- 그 분들을 서버에 보낸 뒤의 종합
local function total(outs)
	local now = 1700000000
	local saved = Macro.newSaved()
	local st = Macro.new(now, saved)
	for _, o in outs do
		if o then
			expect(Macro.inputNote(st, o, now), "화면이 보낸 꼴을 서버가 받는다")
		end
	end
	return Macro.total(saved, now), saved
end

-- ① 고정 주기 프로그램(PC — 110ms마다 · 40ms 누름): 같은 주기 · 같은 누름 길이 · 고른 빠르기 모두 가득
do
	local outs = run(40, function() return 0.110 end, function() return 0.040 end, nil, TOL)
	local s = sum(outs)
	expect(s.ir / s.it > 0.98, ("고정 주기: 앞 간격과 같은 몫 %.3f"):format(s.ir / s.it))
	expect(s.hr / s.ht > 0.98, ("고정 주기: 앞의 누름 길이와 같은 몫 %.3f"):format(s.hr / s.ht))
	expect(s.sn >= 30 and s.svMax <= 10, ("고정 주기: 분마다 누른 수의 흔들림 1%% 아래(%d분 · 가장 큰 값 %d)"):format(s.sn, s.svMax))
	local t = total(outs)
	expect(t.parts.period > 0.9 and t.parts.hold > 0.9 and t.parts.steady > 0.9 and t.parts.spot == 0, ("고정 주기: 주기 %.2f · 길이 %.2f · 빠르기 %.2f"):format(t.parts.period, t.parts.hold, t.parts.steady))
	expect(t.proof == false and t.grade == "severe", ("고정 주기: 심각 — 그래도 통계만으로는 증거(벌)가 아니다(%d)"):format(t.score))
	print(("[HAND] 고정 주기(110ms · 40ms 누름): 같은 주기 %.1f%% · 같은 누름 길이 %.1f%% · 분마다 흔들림 %.1f ~ %.1f%% · 종합 %d"):format(s.ir / s.it * 100, s.hr / s.ht * 100, s.svMin / 10, s.svMax / 10, t.score))
	expect(not t.human, "사람으로 보지 않는다")
end

-- ② 주기를 흩는 오토 클리커(폰 — 80 ~ 160ms 아무렇게나 · 30 ~ 60ms 누름 · 정해 둔 한 점은 아니고 두 점을 번갈아): 주기는 사람처럼 보여도 고른 빠르기 + 같은 점
do
	local c = IS.new()
	local outs = {}
	local t = 0
	local i = 0
	for m = 1, 40 do
		while t < m * 60 do
			i += 1
			local t0, t1 = snap(t), snap(t + 0.030 + rnd() * 0.030)
			local id = IS.touch(c, if i % 2 == 0 then 500 else 620, 300, t0, TOL)
			IS.touchUp(c, id, t0, t1, false, TOL)
			t += 0.080 + rnd() * 0.080
		end
		table.insert(outs, IS.take(c) or false)
	end
	local s = sum(outs)
	expect(s.ir / s.it < 0.9, ("흩는 클리커: 앞 간격과 같은 몫은 낮다(%.3f)"):format(s.ir / s.it))
	expect(s.ts / s.tt > 0.95, ("흩는 클리커: 같은 점 %.3f"):format(s.ts / s.tt))
	expect(s.sn >= 30 and s.svMax <= 20, ("흩는 클리커: 분마다 누른 수의 흔들림 2%% 아래(가장 큰 값 %d)"):format(s.svMax))
	local tt = total(outs)
	expect(tt.parts.period == 0 and tt.parts.steady > 0.5 and tt.parts.spot > 0.9, ("흩는 클리커: 주기 %.2f · 빠르기 %.2f · 같은 점 %.2f"):format(tt.parts.period, tt.parts.steady, tt.parts.spot))
	expect(tt.proof == false and tt.grade == "severe", "흩는 클리커: 고른 빠르기 + 같은 점 = 심각(의심) — 증거는 확정으로만")
	print(("[HAND] 흩는 클리커(80 ~ 160ms · 두 점): 같은 주기 %.1f%% · 같은 누름 길이 %.1f%% · 분마다 흔들림 %.1f ~ %.1f%% · 같은 점 %.1f%% · 종합 %d"):format(s.ir / s.it * 100, s.hr / s.ht * 100, s.svMin / 10, s.svMax / 10, s.ts / s.tt * 100, tt.score))
end

-- ③ 사람 흉내(폰 — 한 단추를 빠르게 두드린다: 간격 160ms에 표준편차 22ms · 박자가 분마다 조금씩 달라지고 · 가끔 쉰다 · 누름 90ms에 표준편차 27ms · 닿는 점이 8점씩 흔들린다)
do
	local tempo = 0.160
	local n = 0
	local outs = run(40, function()
		n += 1
		if n % 400 == 0 then
			tempo = math.clamp(tempo * (1 + gauss() * 0.06), 0.13, 0.22) -- 박자가 달라진다
		end
		if rnd() < 0.004 then
			return 1.5 + rnd() * 6 -- 쉰다(걷는다 · 줍는다 · 본다)
		end
		return math.max(0.07, tempo + gauss() * 0.022)
	end, function()
		return math.max(0.03, 0.090 + gauss() * 0.027)
	end, { x = 500, y = 300, jitter = 8 }, TOL)
	local s = sum(outs)
	expect(s.it > 3000, "사람 흉내: 견준 간격이 넉넉하다(" .. s.it .. ")")
	expect(s.ir / s.it < 0.8, ("사람 흉내: 앞 간격과 같은 몫 %.3f"):format(s.ir / s.it))
	expect(s.hr / s.ht < 0.8, ("사람 흉내: 앞의 누름 길이와 같은 몫 %.3f"):format(s.hr / s.ht))
	expect(s.ts / s.tt < 0.5, ("사람 흉내: 같은 점 %.3f"):format(s.ts / s.tt))
	expect(s.sn == 0 or s.svMin >= 30, ("사람 흉내: 분마다 누른 수가 흔들린다(가장 작은 값 %s)"):format(tostring(s.svMin)))
	local t = total(outs)
	eq(t.parts.input, 0, "사람 흉내: 손의 넷이 모두 0")
	print(("[HAND] 사람 흉내(160ms ± 22ms · 90ms ± 27ms 누름 · 8점 흔들림): 같은 주기 %.1f%% · 같은 누름 길이 %.1f%% · 흔들림을 본 분 %d(가장 작은 값 %s) · 같은 점 %.1f%% · 종합 %d"):format(s.ir / s.it * 100, s.hr / s.ht * 100, s.sn, if s.sn > 0 then tostring(s.svMin / 10) .. "%" else "-", s.ts / s.tt * 100, t.score))
	eq(t.score, 0, "사람 흉내: 종합 0")
	expect(t.proof == false, "증거 없음")
end

-- ④ 증거 = 손의 넷 가운데 둘(하나만으로는 아니다) · 미끼만으로는 15
do
	local now = 1700000000
	local key = Macro.dayKey(now)
	local s1 = Macro.newSaved()
	s1.days[key] = { m = 300, tt = 60000, ts = 57000 } -- 같은 점만(폰 게임을 PC 에뮬레이터의 키 맞춤으로 하는 사람도 이렇다)
	local t1 = Macro.total(s1, now)
	expect(t1.parts.spot == 1 and t1.score == 70 and t1.grade == "problem", ("같은 점 하나 = 70 「문제」(%d)"):format(t1.score))
	eq(t1.proof, false, "하나만으로는 증거가 아니다")
	s1.days[key].sn, s1.days[key].ss = 100, 80 -- + 고른 빠르기
	local t2 = Macro.total(s1, now)
	expect(t2.parts.steady == 1 and t2.score == 91 and t2.grade == "severe", ("둘 = 91 「심각」(%d)"):format(t2.score))
	eq(t2.proof, false, "손의 통계 둘로도 증거가 아니다(확정만 — 2026-11-16 저녁)")
	-- 미끼: 40개를 모두 놓쳐도 15(주의에도 닿지 않는다) — 2026-11-16 사용자 "미끼는 그냥 지표일뿐"
	local s3 = Macro.newSaved()
	s3.br = string.rep("0", 40)
	s3.days[key] = { m = 300, bm = 40 }
	local t3 = Macro.total(s3, now)
	expect(t3.parts.bait == 1 and t3.score == 15 and t3.grade == "none", ("미끼만 = 15(%d)"):format(t3.score))
	-- 그때의 「구름이」(미끼 37/40 놓침 · 같은 점 96%): 88 「심각」 → 75 「문제」
	local s4 = Macro.newSaved()
	s4.br = string.rep("0", 37) .. "111"
	s4.days[key] = { m = 145, tt = 65474, ts = 62855, ci = 38, cp = 37 }
	local t4 = Macro.total(s4, now)
	expect(t4.score == 75 and t4.grade == "problem" and t4.proof == false, ("미끼 + 같은 점 = 75 「문제」 · 증거 없음(%d)"):format(t4.score))
	-- 관리 창의 기록
	local view = Macro.recordView(s1, now)
	expect(view.parts.spot == 100 and view.parts.steady == 100 and view.parts.period == 0 and view.parts.hold == 0, "기록에 손의 넷")
	expect(view.days[1].sn == 100 and view.days[1].ss == 80, "날마다 줄에 고른 빠르기를 본 분 · 가득 찬 분")
end

-- ⑤ 서버가 받는 꼴: 옛 화면(새 칸 없음) · 틀린 꼴 · 가장 빠른 분은 큰 것만 남는다
do
	local now = 1700000000
	local saved = Macro.newSaved()
	local st = Macro.new(now, saved)
	expect(Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0 }, now), "옛 화면의 꼴도 받는다")
	expect(not Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, it = 10, ir = 11 }, now), "ir > it는 버린다")
	expect(not Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, ht = 10, hr = 11 }, now), "hr > ht는 버린다")
	expect(not Macro.inputNote(st, { kt = 0, kz = 0, tt = 10, ts = 0, tz = 11 }, now), "tz > tt는 버린다")
	expect(not Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, sv = 1001 }, now), "sv는 0 ~ 1000")
	expect(not Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, sv = 1.5 }, now), "sv는 정수")
	expect(Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, top = 300, sv = 5 }, now), "새 꼴")
	expect(Macro.inputNote(st, { kt = 100, kz = 0, tt = 0, ts = 0, top = 200, sv = 40 }, now), "새 꼴 둘째")
	local d = saved.days[Macro.dayKey(now)]
	eq(d.pk, 300, "가장 빠른 분은 큰 것만")
	eq(d.sn, 2, "고른 빠르기를 본 분 2")
	eq(d.ss, 1, "흔들림 0.5% = 1 · 4% = 0")
	eq(d.kt, 300, "누른 수는 더한다")
	local back = Macro.unpack(Macro.pack(saved))
	eq(back.days[Macro.dayKey(now)].pk, 300, "계정에 남는다")
end

-- ⑥ 느린 화면(견줄 폭 없음 = 한 프레임이 frameMax초 넘는다): 주기 · 누름 길이는 세지 않는다 · 고른 빠르기는 센다
do
	local outs = run(15, function() return 0.110 end, function() return 0.040 end, nil, nil)
	local s = sum(outs)
	eq(s.it, 0, "느린 화면: 간격을 견주지 않는다")
	eq(s.ht, 0, "느린 화면: 누름 길이를 견주지 않는다")
	expect(s.sn >= 5 and s.svMax <= 10, "느린 화면: 고른 빠르기는 본다(" .. s.sn .. "분)")
	expect(s.top >= 500, "한 단추를 1분에 누른 수(" .. s.top .. ")")
	-- 폰의 한 프레임도 안 된 터치: 화면이 고울 때만 센다
	local c = IS.new()
	local id = IS.touch(c, 100, 100, 1.0, TOL)
	IS.touchUp(c, id, 1.0, 1.0005, false, TOL)
	local id2 = IS.touch(c, 300, 100, 2.0, nil)
	IS.touchUp(c, id2, 2.0, 2.0005, false, nil)
	local id3 = IS.touch(c, 500, 100, 3.0, TOL)
	IS.touchUp(c, id3, 3.0, 3.09, false, TOL)
	local o = IS.take(c)
	expect(o and o.tt == 3 and o.tz == 1, "터치 3 · 한 프레임 1(느린 화면의 것 · 사람의 90ms는 뺀다)")
end

-- ⑦ 여러 단추: 단추마다 따로 견준다(사람이 걷는 키를 섞어 눌러도 프로그램의 단추는 고르다)
do
	local c = IS.new()
	local t = 0
	local outs = {}
	for m = 1, 15 do
		while t < m * 60 do
			IS.keyDown(c, "Z", snap(t), TOL) -- 프로그램: 120ms마다
			IS.keyUp(c, "Z", snap(t + 0.05), false, TOL)
			if rnd() < 0.2 then -- 사람: 가끔 걷는 키
				local a = t + rnd() * 0.1
				IS.keyDown(c, "Left", snap(a), TOL)
				IS.keyUp(c, "Left", snap(a + 0.2 + rnd() * 0.8), false, TOL)
			end
			t += 0.120
		end
		table.insert(outs, IS.take(c) or false)
	end
	local s = sum(outs)
	expect(s.ir / s.it > 0.9, ("섞어 눌러도 프로그램의 단추는 같은 주기(%.3f)"):format(s.ir / s.it))
	expect(s.sn >= 5 and s.svMax <= 10, "섞어 눌러도 그 단추의 빠르기는 고르다")
end

-- ⑧ 확정(2026-11-16 사용자: "그러면 매크로만 잡을수있는 정확한 설계로 바꿔야하는거 아닌가?" — design/macro.js confirm · Macro.during):
--  「매크로 확인」 문제가 떠 있는데도 한 단추를 기계처럼 계속 눌렀다 → 그 문제가 닫힐 때 계정에 적힌다 · 두 번이면 증거(벌)
do
	local CF = D.confirm
	-- 화면: 문제가 떠 있는 동안의 손을 문제마다 따로 센다
	local c = IS.new()
	IS.checkBegin(c, "tok1")
	for i = 1, 6 do -- 사람: 그림 여섯 칸을 여기저기 누른다
		local id = IS.touch(c, 200 + i * 47, 150 + (i % 3) * 44, i * 1.3, TOL)
		IS.touchUp(c, id, i * 1.3, i * 1.3 + 0.09, false, TOL)
	end
	eq(IS.checkReport(c), nil, "사람이 문제를 푸는 손은 보내지 않는다")
	IS.checkEnd(c)
	IS.checkBegin(c, "tok2")
	local t = 100
	local rep = nil
	while t < 125 and not rep do -- 오토 클리커: 한 점을 150ms마다
		local t0 = snap(t)
		local id = IS.touch(c, 500, 300, t0, TOL) -- (한 점만 누르는 클리커 — 날마다의 「같은 점」은 바로 앞을 빼서 0%지만 여기서는 센다)
		IS.touchUp(c, id, t0, snap(t + 0.04), false, TOL)
		rep = IS.checkReport(c)
		t += 0.150
	end
	expect(rep ~= nil and rep.n >= CF.presses and rep.span >= CF.span, "한 단추를 " .. CF.presses .. "번 · " .. CF.span .. "초 넘게 누르면 보낸다")
	expect(rep and rep.tt >= CF.pairs and rep.ts / rep.tt >= CF.spot, ("그 단추의 터치는 같은 점(%s/%s)"):format(tostring(rep and rep.ts), tostring(rep and rep.tt)))
	eq(IS.checkReport(c), nil, "문제 하나에 한 번만 보낸다")
	-- 서버: 판정
	local now = 1700000000
	local st = Macro.new(now, nil)
	local key = Macro.dayKey(now)
	Macro.issue(st, now, function(n) return n end)
	expect(not Macro.during(st, rep, now + 5), "문제가 떠 있던 시간보다 긴 것은 받지 않는다")
	st.check.told = nil
	-- 2026-11-17 사용자: "정확히 매크로 쓴사람한테만 그 제재가 들어가야하는건데" — 확정은 손으로는 낼 수 없는 것만(1초에 fast번 넘게 · 1초에 slow번 아래의 같은 주기).
	--  이 오토 클리커(150ms마다 = 1초에 6.7번 · 같은 점)는 빠른 연타 · 에뮬레이터의 사람도 낼 수 있다 → 「기계 의심」으로 적기만
	expect(not Macro.during(st, rep, now + 30) and st.check.machine == nil and st.check.soft ~= nil and st.check.soft.why == "period", "1초에 6.7번의 같은 주기 = 기계 의심(확정이 아니다)")
	expect(not Macro.during(st, rep, now + 31), "문제 하나에 한 번")
	local n1, wait1 = Macro.fail(st, now + 61)
	expect((st.saved.days[key].cf or 0) == 0 and st.saved.days[key].ca == 1 and #st.saved.sure == 1 and st.saved.sure[1].k == "miss" and st.saved.sure[1].why == "period" and not Macro.sureHard(st.saved.sure[1]),
		"놓쳤다: 기계 의심 1(기록만) · 사다리에 세지 않는다(자리 비움 ca)")
	eq(wait1, 0, "보상 멈춤은 0초(다시 확인하면 바로 풀린다)")
	-- 화면이 느려 간격을 못 견줘도(it = 0) 같은 점은 의심으로 적힌다(에뮬레이터의 키 맞춤으로 하는 사람은 늘 같은 점)
	do
		local sx = Macro.new(now, nil)
		Macro.issue(sx, now, function(n) return n end)
		expect(not Macro.during(sx, { n = rep.n, span = rep.span, it = 0, ir = 0, tt = rep.tt, ts = rep.ts, kt = 0, kz = 0 }, now + 30) and sx.check.soft.why == "spot", "느린 화면: 같은 점 = 기계 의심(확정이 아니다)")
	end
	local t1 = Macro.total(st.saved, now + 62)
	expect(t1.proof == false and t1.sure == 0 and t1.sureSoft == 1, "기계 의심은 증거가 아니다")
	st.total = t1
	eq(Macro.level(st, now + 62), "low", "기계 의심만으로는 확인도 잦아지지 않는다")
	-- 포유의 것 그대로(20초에 194번 · 같은 주기 = 1초에 9.7번): 기계 의심
	expect(not Macro.sureHard({ n = 194, span = 20, why = "period" }), "1초에 9.7번의 같은 주기는 확정으로 세지 않는다(빠른 연타로도 나올 수 있다)")
	-- 2026-11-30 사용자: "좀더 느슨하게 확실한 매크로만 매크로로 규정되게 … 사람에게 오인제재가 들어가서는 안된다" — 「느린 같은 주기」는 1초에 1.25번 아래 · 견준 간격 30개 넘게 · 같은 몫 98% · 55프레임보다 고울 때만
	expect(not Macro.sureHard({ n = 78, span = 20, why = "period" }) and not Macro.sureHard({ n = 51, span = 20, why = "period" }), "Unfetched(1초에 3.9번) · Lostsoul(1초에 2.55번)의 옛 기록은 확정이 아니다(박자가 고른 손으로도 나온다)")
	expect(not Macro.sureHard({ n = 60, span = 40, why = "period" }), "견준 수 · 프레임이 없는 옛 「느린 같은 주기」는 세지 않는다")
	expect(Macro.sureHard({ n = 48, span = 40, why = "period", it = 45, ir = 45, f = 167 }), "1초에 1.2번 · 45개가 모두 같다 · 60프레임 = 확정")
	expect(not Macro.sureHard({ n = 48, span = 40, why = "period", it = 45, ir = 43, f = 167 }), "같은 몫 95% = 확정이 아니다")
	expect(not Macro.sureHard({ n = 48, span = 40, why = "period", it = 45, ir = 45, f = 222 }), "45프레임(느린 화면) = 확정이 아니다")
	expect(not Macro.sureHard({ n = 48, span = 40, why = "period", it = 45, ir = 45 }), "프레임을 보내지 않은 옛 화면 = 확정이 아니다")
	expect(not Macro.sureHard({ n = 48, span = 40, why = "period", it = 20, ir = 20, f = 167 }), "견준 간격이 30개 아래 = 확정이 아니다")
	expect(not Macro.sureHard({ n = 60, span = 40, why = "period", it = 57, ir = 57, f = 167 }), "1초에 1.5번 = 확정이 아니다(1.25번 아래만)")
	-- 확정 ①: 느린 같은 주기(1초에 1.2번 — 손의 흔들림이 견주는 폭을 넘는 빠르기인데도 간격이 모두 같다) · 손으로 풀었어도 적힌다
	st.saved.stopped = false
	Macro.issue(st, now + 600, function(n) return n end)
	expect(Macro.during(st, { n = 48, span = 40, it = 45, ir = 45, tt = 0, ts = 0, kt = 48, kz = 0, f = 167 }, now + 645) and st.check.machine.why == "period" and st.check.machine.it == 45 and st.check.machine.f == 167, "1초에 1.2번 · 45개가 모두 같다 · 60프레임 = 확정")
	local picks = {}
	for i in st.check.answer do
		table.insert(picks, i)
	end
	eq(Macro.answer(st, st.check.token, picks, now + 650), "pass", "문제는 풀었다")
	expect(#st.saved.sure == 2 and st.saved.sure[2].k == "pass" and Macro.sureHard(st.saved.sure[2]), "풀었어도 확정 1")
	local t1b = Macro.total(st.saved, now + 651)
	expect(t1b.proof == false and t1b.sure == 1, "한 번으로는 증거가 아니다")
	st.total = t1b
	eq(Macro.level(st, now + 651), "mid", "확정 한 번 = 확인을 조금 자주(중간)")
	st.jailHunt = D.jail.hunt
	expect(not Macro.jailDue(st, now + 651), "확정 한 번으로는 가두지 않는다")
	-- 확정 ②: 손으로 못 내는 빠르기(1미리의 것 그대로 — 20초에 1,281번 = 1초에 64번)
	Macro.issue(st, now + 1200, function(n) return n end)
	expect(Macro.during(st, { n = 1281, span = 20, it = 1200, ir = 1164, tt = 0, ts = 0, kt = 1281, kz = 1255 }, now + 1225) and st.check.machine.why == "fast", "1초에 64번 = 확정(빠르기)")
	local _, wait2 = Macro.fail(st, now + 1261)
	expect(st.saved.days[key].cf == 1 and #st.saved.sure == 3 and st.saved.sure[3].k == "miss" and st.saved.sure[3].why == "fast", "놓쳤다: 확정 2 · 잡으면서 무시(cf)")
	eq(wait2, D.stop[1], "사다리의 첫 칸")
	local t2 = Macro.total(st.saved, now + 1262)
	expect(t2.proof == true and t2.sure == 2 and t2.sureSoft == 1 and t2.score >= 90 and t2.grade == "severe", ("확정 둘 = 증거 · 심각(%d)"):format(t2.score))
	expect(not t2.human, "확정이 둘이면 사람으로 보지 않는다")
	st.total = t2
	eq(Macro.level(st, now + 1262), "high", "확정 둘 = 의심 높음")
	st.saved.stopped = false
	expect(Macro.jailDue(st, now + 1262), "확정 둘 → 감옥")
	-- 사람: 문제가 떠 있는 동안 많이 눌렀어도 손 같으면 기록만
	local s2 = Macro.new(now, nil)
	Macro.issue(s2, now, function(n) return n end)
	expect(not Macro.during(s2, { n = 60, span = 30, it = 50, ir = 26, tt = 60, ts = 5, kt = 0, kz = 0 }, now + 35), "당황해 연타한 사람(간격 · 점이 흔들린다)은 확정이 아니다")
	eq(s2.saved.days[key].cn, 1, "기록에만 남는다(cn)")
	for _ = 1, 8 do
		Macro.onKill(s2, now + 40) -- 켜 둔 사출기 · 남은 피해가 잡았다
	end
	Macro.fail(s2, now + 61)
	expect((s2.saved.days[key].cf or 0) == 0 and s2.saved.days[key].ca == 1 and #s2.saved.sure == 0, "문제가 떠 있는 동안의 처치만으로는 벌이 없다(자리 비움)")
	-- 한 프레임 키만으로는 확정이 아니다(사용자 2026-11-17: "리퍼는 사람인데 그럼 억울한건데?" — 리퍼: 확인 중에 한 단추를 20초에 72번 · 한 프레임 키, 간격은 사람처럼 흔들렸다)
	do
		local sr = Macro.new(now, nil)
		Macro.issue(sr, now, function(n) return n end)
		expect(not Macro.during(sr, { n = 72, span = 20, it = 70, ir = 20, tt = 0, ts = 0, kt = 72, kz = 60 }, now + 25), "한 프레임 키 83% · 간격은 흔들린다 → 확정이 아니다")
		eq(sr.saved.days[key].cn, 1, "기록에만 남는다(cn)")
		Macro.fail(sr, now + 61)
		expect(#sr.saved.sure == 1 and sr.saved.sure[1].why == "zero" and not Macro.sureHard(sr.saved.sure[1]) and (sr.saved.days[key].cf or 0) == 0, "기계 의심으로 적히기만 한다(확정이 아니다)")
		-- 전에 「한 프레임 키」로 적힌 확정 넷은 세지 않는다 · 같은 주기의 것은 센다
		local old = Macro.newSaved()
		old.sure = {}
		for i = 1, 4 do
			table.insert(old.sure, { t = now - i * 3600, k = "miss", n = 72, span = 20, why = "zero" })
		end
		local n, zero, last, softLast = Macro.sureCount(old, now)
		expect(n == 0 and zero == 4 and last == nil and softLast.why == "zero", "옛 「한 프레임 키」 확정 넷 = 센 수 0 · 기계 의심 4")
		local to = Macro.total(old, now)
		expect(to.proof == false and to.sure == 0 and to.sureSoft == 4, "증거가 아니다 — 감옥 · 경고 없음")
		local vo = Macro.recordView(old, now)
		expect(vo.sure.n == 0 and vo.sure.soft == 4 and vo.sure.last == nil and vo.sure.softLast.why == "zero", "관리 창의 기록: 확정 0 · 기계 의심 4")
		table.insert(old.sure, { t = now - 60, k = "miss", n = 1281, span = 20, why = "period" }) -- (1미리의 옛 기록 — 1초에 64번)
		local n2, zero2, last2 = Macro.sureCount(old, now)
		expect(n2 == 1 and zero2 == 4 and last2.n == 1281, "옛 기록이어도 손으로 못 내는 빠르기는 센다")
	end
	-- 리퍼의 11-17 기록 그대로(사람): 같은 주기 29%(30667번) · 누름 길이 89%(30983번) · 한 프레임 키 79% · 고른 빠르기 4/69분 → 누름 길이는 참고일 뿐 점수에 없다
	do
		local sv = Macro.newSaved()
		sv.days[key] = { m = 191, kt = 31000, kz = 24490, it = 30667, ir = 8893, ht = 30983, hr = 27575, sn = 69, ss = 4 }
		local t = Macro.total(sv, now)
		expect(t.parts.holdRaw > 0.9 and t.parts.hold == 0 and t.parts.period == 0 and t.parts.steady == 0, ("리퍼: 누름 길이 그대로 %.2f · 점수에 든 것 %.2f"):format(t.parts.holdRaw, t.parts.hold))
		expect(t.score < D.record.grade.watch, ("리퍼: 손만으로는 「주의」도 아니다(%d)"):format(t.score))
		local v = Macro.recordView(sv, now)
		expect(v.parts.holdRaw >= 90 and v.parts.hold == 0, "관리 창: 누름 길이는 그대로 보이고(참고) 점수의 것은 0")
	end
	-- 1미리의 11-17 기록 그대로(프로그램): 같은 주기 97%(250790번) · 누름 길이 100% · 한 프레임 키 98% · 고른 빠르기 10/32분 → 그대로 심각
	do
		local sv = Macro.newSaved()
		sv.days[key] = { m = 107, kt = 251000, kz = 245980, it = 250790, ir = 243266, ht = 250994, hr = 250994, sn = 32, ss = 10 }
		local t = Macro.total(sv, now)
		expect(t.parts.period > 0.8 and t.parts.hold > 0.9 and t.parts.steady > 0.5, ("1미리: 주기 %.2f · 길이 %.2f · 빠르기 %.2f"):format(t.parts.period, t.parts.hold, t.parts.steady))
		expect(t.grade == "severe", ("1미리: 심각(%d)"):format(t.score))
	end
	-- 판정(2026-11-19 사용자: "관리에서 보면 계속 97 심각 이런식으로 뜬단말이야 … 이걸로 인해 제재가 되는건지 아무것도 직관적으로 보이지도않고"): 계정마다 낱말 하나 · 제재는 점수가 아니라 이것으로만
	do
		local function acct(sure, trust)
			local sv = Macro.newSaved()
			sv.days[key] = { m = 600, ls = 600, rc = 600, kt = 31000, kz = 30000, it = 30000, ir = 29700, ht = 30000, hr = 29700, sn = 60, ss = 60 } -- (통계는 모두 가득 — 참고 점수 100에 가깝다)
			sv.sure = sure
			sv.trust = trust
			return Macro.total(sv, now), sv
		end
		local hard = { t = now - 60, k = "miss", n = 1281, span = 20, why = "fast" }
		local softE = { t = now - 60, k = "miss", n = 194, span = 20, why = "period" }
		local t0 = acct({})
		expect(t0.score >= 90 and t0.verdict == "none" and t0.proof == false, ("참고 점수가 %d여도 확정이 없으면 판정은 「정상」 — 제재 없음"):format(t0.score))
		local st0 = Macro.new(now, nil)
		st0.total, st0.jailHunt = t0, 999
		expect(not Macro.jailDue(st0, now) and not Macro.warnDue(st0, now) and Macro.level(st0, now) == "low", "점수만으로는 감옥 · 자동 경고 · 잦은 확인이 없다")
		eq(acct({ softE }).verdict, "soft", "기계 의심")
		eq(acct({ hard }).verdict, "watch", "확정 1회")
		local t2 = acct({ hard, hard })
		eq(t2.verdict, "sanction", "제재 중")
		eq(acct({ hard, hard }, true).verdict, "trust", "사람 확인이 먼저다")
		-- 순위판의 수: 판정의 차례 x 1000 + 참고 점수 — 제재 중인 계정이 참고 점수 100의 정상 계정보다 위
		expect(Macro.boardValue(t2) > Macro.boardValue(t0) and Macro.boardValue(acct({ hard })) > Macro.boardValue(acct({ softE })) and Macro.boardValue(acct({ softE })) > Macro.boardValue(t0), "순위판: 제재 중 → 확정 1회 → 기계 의심 → 그 밖")
		local rk, sc = Macro.boardRead(Macro.boardValue(t2))
		expect(rk == 3 and sc == t2.score, "순위판의 수에서 차례 · 점수를 되읽는다")
		local r0, s0 = Macro.boardRead(97)
		expect(r0 == 0 and s0 == 97, "옛 판이 적은 수(97)는 점수만 — 판정은 곁의 정보에 없으므로 「옛 기록」")
		expect(Macro.recordView(select(2, acct({ hard, hard })), now).verdict == "sanction", "관리 창의 기록에 판정")
	end
	-- 틀린 꼴 · 모자란 것
	local s3 = Macro.new(now, nil)
	Macro.issue(s3, now, function(n) return n end)
	expect(not Macro.during(s3, { n = CF.presses - 1, span = 30, it = 30, ir = 30, tt = 0, ts = 0, kt = 0, kz = 0 }, now + 40), "누른 수가 모자라다")
	s3.check.told = nil
	expect(not Macro.during(s3, { n = 60, span = 30, it = 30, ir = 31, tt = 0, ts = 0, kt = 0, kz = 0 }, now + 40), "ir > it는 버린다")
	-- 계정에 남는다 · 7일이 지나면 세지 않는다
	local back = Macro.unpack(Macro.pack(st.saved))
	eq(#back.sure, 3, "확정 · 기계 의심은 계정에 남는다")
	eq(Macro.sureCount(back, now + 1262 + CF.days * 86400 + 10), 0, "지난 " .. CF.days .. "일의 것만 센다")
	local view = Macro.recordView(st.saved, now + 1262)
	expect(view.sure.n == 2 and view.sure.soft == 1 and view.sure.need == CF.need and view.sure.last.why == "fast", "관리 창의 기록에 확정 · 기계 의심")
end

-- (자동 제재의 스위치를 설계의 값으로 되돌린다)
for k, v in AUTO_WAS do
	Macro.DATA.auto[k] = v
end
