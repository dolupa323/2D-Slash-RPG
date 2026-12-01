-- 「달의 계승자」 — 매크로의 자동 제재 없음(2026-12-01 사용자: "관리탭에서 매크로 사용자의 제재를 내가 풀어줄수있는 기능이필요하고 이제 매크로 임의판단 자동제재는 하지마").
--  공방 design/macro.js의 auto(jail · warn · ladder · often 모두 false) · afk.js의 when.stopped = false → sim/macro.luau Macro.auto · server macroGuard.luau
--  보는 것(게임에 실린 설계 그대로 — 스위치를 건드리지 않는다):
--   ① 스위치가 모두 꺼져 있다 ② 확정이 둘인 계정도 가두지 않는다 · 자동 경고가 없다 · 확인이 잦아지지 않는다(관리 창의 판정 낱말은 그대로 적힌다)
--   ③ 문제가 떠 있는 동안 기계처럼 누른 놓침도 대기가 0초(곧바로 다시 확인) · 전에 걸린 대기도 0초 ④ 남는 것: 놓치면 「사냥 보상 멈춤」 → 풀면 풀린다
--   ⑤ 감옥에 누가 걸었는지 적힌다(관리자 = admin) · 저장했다 읽어도 같다 · 접속할 때 자동의 것은 풀리고 관리자의 것은 남는다 ⑥ 스스로 오는 날파리가 없다
local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local D = Macro.DATA

-- ①
for _, k in { "jail", "warn", "ladder", "often", "quiz" } do -- (quiz = 매크로 확인 문제 — 2026-12-01 밤 S571 사용자 "매크로방지 그림뜨는거 그런것도걍 없애자" · 서버 쪽은 시험 85 끝)
	eq(D.auto[k], false, "설계: 자동 " .. k .. " 꺼짐")
	eq(Macro.auto(k), false, "셈: 자동 " .. k .. " 꺼짐")
end
eq(COMBAT.afk.when.stopped, false, "설계: 스스로 오는 날파리 꺼짐")
eq(#COMBAT.afk.when.levels, 0, "날파리: 의심 단계로도 오지 않는다")

local now = 10 * 86400
local function sureAccount()
	local st = Macro.new(now - 3600, nil)
	st.saved.days[Macro.dayKey(now)] = { m = 120 }
	st.saved.sure = {
		{ t = now - 3600, k = "miss", n = 48, span = 40, why = "period", it = 45, ir = 45, f = 167 },
		{ t = now - 60, k = "miss", n = 60, span = 50, why = "period", it = 57, ir = 57, f = 167 },
	}
	st.total = Macro.total(st.saved, now)
	st.jailHunt = D.jail.hunt + 5
	return st
end

-- ②
do
	local st = sureAccount()
	eq(st.total.proof, true, "확정 둘 = 증거는 그대로 적힌다")
	eq(Macro.verdict(st.total), "sanction", "판정의 이름표는 그대로(낱말만 「확정 2회+」)")
	eq(D.record.words.verdict.sanction, "확정 2회+", "관리 창의 낱말: 「제재 중」이 아니다")
	expect(not Macro.jailDue(st, now), "확정이 둘이어도 스스로 가두지 않는다")
	expect(not Macro.warnDue(st, now), "자동 경고가 없다")
	eq(Macro.level(st, now), "low", "확인이 잦아지지 않는다(낮음)")
	eq(Macro.level(st, now, true), "low", "날파리의 셈도 낮음")
end

-- ③ · ④
do
	local st = sureAccount()
	st.check = { machine = { n = 60, span = 50, why = "period", it = 57, ir = 57, f = 167 } }
	local n1, w1 = Macro.fail(st, now)
	eq(w1, 0, "기계처럼 누른 놓침도 대기 0초")
	st.check = { machine = { n = 60, span = 50, why = "period", it = 57, ir = 57, f = 167 } }
	local n2, w2 = Macro.fail(st, now + 10)
	expect(n2 >= 2 and w2 == 0, "두 번째 놓침도 대기 0초(사다리 없음)")
	expect(Macro.stopped(st), "남는 것: 놓치면 「사냥 보상 멈춤」")
	st.saved.stopUntil = now + 21600
	eq(Macro.retryIn(st, now), 0, "전에 걸린 6시간 대기도 곧바로 다시 확인할 수 있다")
	Macro.clear(st)
	expect(not Macro.stopped(st), "풀면 보상 멈춤이 풀린다")
end

-- ⑤
do
	local st = sureAccount()
	local from = { k = "hunt", x = 100, y = 100, cid = 1 }
	Macro.jailStart(st, now, from, nil)
	eq(st.saved.jail.by, "auto", "게임이 건 감옥 = auto")
	local back = Macro.unpack(Macro.pack(st.saved))
	eq(back.jail.by, "auto", "저장했다 읽어도 같다")
	local st2 = Macro.new(now + 5, back)
	expect(Macro.jailed(st2, now + 5), "읽은 직후에는 아직 갇혀 있다")
	expect(Macro.autoFree(st2, now + 5), "접속할 때: 자동의 감옥은 푼다")
	expect(not Macro.jailed(st2, now + 5), "풀렸다")
	-- 관리자가 건 것
	local st3 = sureAccount()
	Macro.jailStart(st3, now, from, 3600)
	eq(st3.saved.jail.by, "admin", "관리자가 건 감옥 = admin")
	local st4 = Macro.new(now + 5, Macro.unpack(Macro.pack(st3.saved)))
	expect(not Macro.autoFree(st4, now + 5), "관리자의 감옥은 풀지 않는다")
	expect(Macro.jailed(st4, now + 5), "그대로 갇혀 있다")
	Macro.jailFree(st4)
	expect(not Macro.jailed(st4, now + 5), "관리자의 「제재 풀기」로 나온다")
	-- 누가 걸었는지 적혀 있지 않은 옛 감옥(이 고침 전)
	local old = Macro.unpack(Macro.pack(st3.saved))
	old.jail.by = nil
	local st5 = Macro.new(now + 5, old)
	expect(Macro.autoFree(st5, now + 5), "누가 걸었는지 없는 옛 감옥은 함께 풀린다")
end

-- ⑥ 스스로 오는 날파리(server macroGuard.luau Guard.flyWanted의 두 길): 「보상 멈춤 + kills마리」는 when.stopped가 꺼져 있어 없다 · 의심 단계의 길은 levels가 비어 없다(위 ①)
do
	local st = sureAccount()
	st.saved.stopped = true
	st.stopKills = 100
	local W = COMBAT.afk.when
	local byStop = W.stopped and Macro.stopped(st) and Macro.stopKills(st) >= (W.kills or 0)
	local byLevel = #W.levels > 0 and table.find(W.levels, Macro.level(st, now, true)) ~= nil
	expect(not byStop and not byLevel, "보상 멈춤 + 100마리여도 날파리를 보내지 않는다")
end
