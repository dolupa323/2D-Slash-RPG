-- 매크로 확인의 서버(2026-10-23 사용자: "현재 게임에서 매크로 유저들이 많아 어떻게 잡을지 해결해봐") — 셈은 shared/lune/sim/macro.luau · 설계 공방 js/lune/design/macro.js.
--  world.luau가 부른다: start(세션이 생겼다) · onKill · onMove · onSkill · tick(1초마다쯤) · onRemote(화면의 대답 · 「다시 확인」) · save(계정에 남긴다) · force · clear · list(관리 창).
--  하는 일: 사냥 맵에서 쉬지 않고 잡는 사람에게 때가 되면 문제를 보낸다(MacroView { check }) → 화면이 고른 칸을 보낸다(Macro "answer") → 서버가 채점한다.
--   놓치면(시간이 다 됐거나 세 번 틀림) 「사냥 보상 멈춤」 — hero.noReward(방이 경험치 · 달돈 · 떨어지는 것 · 퀘스트 처치 수를 주지 않는다 — sim/room.luau).
--   문제가 떠 있는 동안: hero.inCheck(맞지 않는다 — sim/hero.luau의 Hero.hurt) · 보상도 없다. 둘 다 저장하지 않는 표시다.
--  정지(밴)는 하지 않는다 — 기록을 관리 창에 남겨 사람이 본다(로스트아크 2022: 자동 정지로 정상 이용자가 정지되어 이틀 만에 내렸다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Macro = require(lune.sim.macro)
local SCENES = require(lune.data["scenes.generated"])
local Tutorial = require(lune.sim.tutorial)
local Voyage = require(lune.sim.voyage)
local Net = require(lune.net.net)
local Analytics = require(script.Parent.analytics)
local MD = require(lune.data["macro.generated"])
local COMBAT = require(lune.data["combat.generated"])

local Guard = {}
local rng = Random.new()
local LOG_MAX = 60
Guard.log = {} -- 이 서버의 최근 일(관리 창): { t, uid, name, what = "issue" · "pass" · "wrong" · "fail" · "force" · "clear" · "warn" · "jail"(n = 몇 번째 · wait = 길이 초) · "unjail", n = 놓친 수, wait = 기다릴 초 }

local function note(s, what: string, n: number?, wait: number?)
	table.insert(Guard.log, 1, { t = os.time(), uid = s.player.UserId, name = s.name or s.player.Name, what = what, n = n, wait = wait })
	while #Guard.log > LOG_MAX do
		table.remove(Guard.log)
	end
end

-- 사냥 맵인가(몬스터가 있고 · 마을 · 실내 · 토벌 · 던전 · 보스 방 · 꿈 · 배 위가 아니다)
function Guard.huntScene(key: string?): boolean
	if not key then
		return false
	end
	local base = SCENES.base(key) or key
	local sc = SCENES.scenes[base]
	if not sc or not sc.mobs or #sc.mobs == 0 then
		return false
	end
	if sc.rest or sc.rift or sc.dungeon or (sc.bosses and #sc.bosses > 0) then
		return false
	end
	return not Tutorial.isDream(base) and not Voyage.onShip(base)
end

-- 문제가 닫혔다(통과 · 놓침 · 시간 끝 · 관리자가 풂): MD.after초 동안 맞지 않는다 — 문제를 푸는 동안 둘러싼 몬스터에게 닫히자마자 쓰러지지 않게
--  (2026-10-28 사용자 "현재 매크로 방지문제가 뜨면 그걸 푸는동안 죽어버려 방지문제를 푸는동안은 무적이여야해" — 떠 있는 동안은 Hero.hurt가 막고 몬스터 · 날파리가 노리지 않는다)
local function shield(s)
	if s.hero then
		s.hero.invuln = math.max(s.hero.invuln or 0, MD.after)
	end
end

-- 방이 보는 표시(저장하지 않는다)
local function mark(s)
	local st = s.macro
	if st and s.hero then
		s.hero.noReward = Macro.stopped(st) or Macro.pending(st) or nil
		s.hero.rewardStop = Macro.stopped(st) or nil -- 보상 멈춤(문제가 떠 있기만 한 것은 아니다 — sim/room.luau가 파티원에게 가는 몫을 0으로 할 때 본다 · 2026-11-19 검토 ②: 문제가 뜬 정직한 파티원 때문에 곁의 파티원이 덜 받지 않게)
		s.hero.inCheck = Macro.pending(st) or nil
	end
end

-- 화면에 알린다: 떠 있는 문제 · 보상 멈춤(다시 확인까지 남은 초) · 방금의 결과 · 감옥(남은 초 — 0 = 갇히지 않았다 · 2026-11-11)
--  jailNew = 방금 갇혔다(분 — 화면 위 알림 + 채팅 글) · jailOut = 방금 풀려 나왔다
local function push(s, result: string?, jailNew: number?, jailOut: boolean?)
	local st = s.macro
	if not st then
		return
	end
	local now = os.time()
	Net.FireClient("MacroView", s.player, {
		check = Macro.view(st, now),
		stopped = Macro.stopped(st),
		retryIn = Macro.retryIn(st, now),
		result = result,
		jail = Macro.jailLeft(st, now),
		jailNew = jailNew,
		jailOut = jailOut,
	})
end

function Guard.start(s)
	local acct = s.acct
	s.macro = Macro.new(os.time(), if acct then acct.macro else nil)
	if not Macro.auto("quiz") and (Macro.stopped(s.macro) or Macro.pending(s.macro)) then -- 문제를 없앤 뒤(2026-12-01 밤 S571 — 설계 auto.quiz): 남아 있던 문제 · 「사냥 보상 멈춤」을 푼다
		Macro.clear(s.macro)
		s.dirty = true
	end
	if Macro.autoFree(s.macro, os.time()) then -- 자동 감옥을 끈 뒤(2026-12-01): 게임이 스스로 걸어 둔 감옥이 남아 있으면 푼다(다음 1초에 World.jailStep이 잡혀 온 자리로)
		s.dirty = true
	end
	if acct then
		acct.macro = s.macro.saved -- 같은 것을 가리킨다(저장하면 그대로 남는다)
	end
	mark(s)
	if Macro.stopped(s.macro) or Macro.jailed(s.macro, os.time()) then
		push(s, nil) -- 보상 멈춤 · 감옥인 채 들어왔다: 화면 위의 「사냥 보상 멈춤」 · 「사냥 정지」 띠
	end
end

function Guard.onKill(s)
	if s.macro then
		Macro.onKill(s.macro, os.time())
	end
end

function Guard.onMove(s, x: number, y: number)
	if s.macro then
		Macro.onMove(s.macro, x, y, os.time())
		Macro.cell(s.macro, x, y, os.clock(), os.time()) -- 행동 로그: 지난 칸의 차례(같은 길 — 2026-11-09)
	end
end
-- 행동 로그(2026-11-09 — sim/macro.luau Macro.act): 줍기 "pick" · 물약 "potion" · 문 "hop" — world.luau가 부른다
function Guard.onAct(s, kind: string)
	if s.macro then
		Macro.act(s.macro, kind, os.clock(), os.time())
	end
end

function Guard.onSkill(s, id: string)
	if s.macro then
		Macro.onSkill(s.macro, id, os.clock())
		Macro.act(s.macro, "s:" .. id, os.clock(), os.time()) -- 행동 로그: 1분의 벡터 · 차례(2026-11-09)
		-- 게임 창이 앞에 없는데(다른 창을 보고 있다 · 내려 두었다) 스킬이 들어왔다 = 사람이 누른 것이 아니다(2026-10-24)
		if s.macroBlur then
			Macro.onBlind(s.macro, os.time())
		end
	end
end

-- 장면이 바뀌었다(마을 · 실내 = 쉼)
function Guard.onScene(s, key: string)
	local base = SCENES.base(key) or key
	local sc = SCENES.scenes[base]
	if s.macro and sc and sc.rest then
		Macro.onRest(s.macro, os.time())
	end
end

-- 1초마다쯤
function Guard.tick(s, key: string?)
	if not s.macro and s.acct then
		Guard.start(s) -- 계정이 열린 세션을 처음 볼 때(손님 · 새 계정 · 옛 계정 모두 — 2026-10-23)
	end
	local st = s.macro
	if not st or not s.hero then
		return
	end
	mark(s)
	local now = os.time()
	-- 문제가 떠 있으면 5초마다 다시 보낸다(2026-10-24 사용자: "매크로 뭐 다른 ui 열면 안열린다고" — 다른 창 · 상점에 가려지거나 닫혀도 다시 뜬다. 화면은 같은 문제면 시간만 고친다)
	if Macro.pending(st) and now - (s.macroPushAt or 0) >= 5 then
		s.macroPushAt = now
		push(s, nil)
	end
	-- 계정의 매크로 기록(2026-11-09 — sim/macro.luau Macro.minute · Macro.total · 공방 design/macro.js의 record): 1분마다
	--  사냥 맵에서 사냥 중이면 그 1분(로그 점수 · 룬의 저주 · 의심 구간)을 계정에 적고, 종합 점수를 다시 셈한다 → 모든 서버의 「위험 순위」 · 심각이면 경고
	local minute = now // 60
	if s.macroMin ~= minute then
		s.macroMin = minute
		local hunted = Guard.huntScene(key) and Macro.hunting(st, now)
		if hunted then
			local r0 = Macro.logScore(st, now)
			Macro.minute(st, now, if r0 then r0.score else 0, s.hero.curse or 0, SCENES.base(key or "") or key or "", Macro.how(r0))
			Macro.jailMinute(st) -- 감옥(2026-11-11): 이 접속 · 지난 감옥 뒤로 사냥한 1분
			s.dirty = true
		else
			Macro.endEp(st)
		end
		st.total = Macro.total(st.saved, now)
		Guard.board(s, now)
		if Macro.warnDue(st, now) then
			Guard.warn(s, "auto")
		end
		-- 감옥(2026-11-11 사용자 "매크로 점수 너무 높으면 사냥 정지 아무것도 없는 검정방에 가둬버려"): 지금 사냥 맵에서 사냥하던 중일 때만(옮기는 것은 world.luau World.jailStep)
		if hunted and s.hero.alive and Macro.jailDue(st, now) then
			Guard.jail(s, key)
		end
	end
	-- 갇혀 있는 동안 10초마다 남은 시간을 다시 알린다(화면이 늦게 열렸거나 시계가 어긋났을 때)
	if Macro.jailed(st, now) and now - (s.jailPushAt or 0) >= 10 then
		s.jailPushAt = now
		push(s, nil)
	end
	-- 행동 로그의 점수가 높으면 Analytics에 남긴다(그 숫자로 문턱을 고친다 — 2026-11-09 · 한 사람에 note초에 한 번)
	local lr = Macro.logScore(st, now)
	if lr and lr.score >= MD.log.level.mid and now - (s.macroLogAt or -math.huge) >= MD.log.note then
		s.macroLogAt = now
		Analytics.custom(s, "MacroLog", math.floor(lr.score * 100), if lr.score >= MD.log.level.high then "high" else "mid")
	end
	local scT = if key then SCENES.scenes[SCENES.base(key) or key] else nil
	local what = Macro.tick(st, now, { hunt = Guard.huntScene(key), rift = scT ~= nil and scT.rift ~= nil and scT.rift ~= false and not scT.dungeon }, function() -- (rift = 균열의 방: 사냥 맵은 아니지만 쉬는 곳도 아니다 — 2026-11-19 검토 ④)
		return rng:NextNumber()
	end)
	if what == "issue" and Macro.auto("quiz") then -- (문제가 꺼져 있으면 내지 않는다 — 2026-12-01 밤 S571 사용자 "매크로방지 그림뜨는거 … 걍 없애자")
		st.asked = nil -- 서버가 낸 문제(스스로 청한 것이 아니다)
		Macro.issue(st, now, function(n)
			return rng:NextInteger(1, n)
		end)
		note(s, "issue")
		Analytics.custom(s, "MacroCheck", 1, "issue")
		mark(s)
		push(s, nil)
	elseif what == "expire" then
		local n, wait = Macro.fail(st, now)
		if not st.asked then
			shield(s)
		end
		st.asked = nil -- (2026-11-19 검토 ②: 스스로 청한 문제가 시간이 다 된 것도 보호가 없다 · 표시가 남으면 다음의 보통 문제까지 보호를 잃었다)
		note(s, "fail", n, wait)
		Analytics.custom(s, "MacroCheck", 1, "fail")
		mark(s)
		push(s, "fail")
		s.dirty = true
	end
end

-- 화면이 보낸 것: "answer"(token, 고른 칸들) · "again"(보상 멈춤에서 다시 확인) → 돌려주는 값 { result, check?, stopped, retryIn }
function Guard.onRemote(s, action: string, a: any, b: any)
	local st = s.macro
	if not st then
		return { result = "bad" }
	end
	local now = os.time()
	if action == "answer" then
		local r = Macro.answer(st, a, b, now)
		if r == "pass" or (r == "fail" and not st.asked) then
			shield(s) -- 문제가 닫혔다(스스로 청한 「다시 확인」을 놓친 것은 지켜 주지 않는다 — 2026-11-19 검토)
		end
		if r == "pass" or r == "fail" then
			st.asked = nil
		end
		if r == "pass" or r == "fail" or r == "wrong" then
			local n = if r == "fail" then #st.saved.fails else nil
			note(s, r, n, if r == "fail" then Macro.retryIn(st, now) else nil)
			Analytics.custom(s, "MacroCheck", 1, r)
			s.dirty = true
		end
		mark(s)
		return { result = r, check = Macro.view(st, now), stopped = Macro.stopped(st), retryIn = Macro.retryIn(st, now) }
	elseif action == "again" then
		-- (2026-11-19 검토: 「다시 확인」은 보스 방 · 균열 · 던전에서는 청할 수 없다 — 문제가 떠 있는 동안과 닫힌 뒤 MD.after초는 맞지 않아,
		--  보상이 멈춘 사람이 문제를 청하고 → 세 번 틀리고 → 다시 청하기를 되풀이하면 토벌에서 내내 맞지 않을 수 있었다)
		local sc = SCENES.scenes[SCENES.base(s.scene) or s.scene]
		local danger = sc ~= nil and (sc.rift or sc.dungeon or (sc.bosses ~= nil and #sc.bosses > 0)) or false
		if Macro.auto("quiz") and not danger and Macro.stopped(st) and not Macro.pending(st) and Macro.retryIn(st, now) <= 0 then
			st.asked = true
			Macro.issue(st, now, function(n)
				return rng:NextInteger(1, n)
			end)
			note(s, "issue")
			mark(s)
		end
		return { result = nil, check = Macro.view(st, now), stopped = Macro.stopped(st), retryIn = Macro.retryIn(st, now) }
	elseif action == "focus" then
		-- 게임 창이 앞에 있는가(화면이 UserInputService.WindowFocused · WindowFocusReleased로 알린다 — 2026-10-24)
		s.macroBlur = a == false or nil
		return { result = nil }
	elseif action == "during" then
		-- 확정(2026-11-16 — client inputStat.luau · sim/macro.luau Macro.during): 문제가 떠 있는 동안 한 단추를 기계처럼 계속 눌렀다 — 문제가 떠 있을 때만 · 문제 하나에 한 번
		if Macro.pending(st) and Macro.during(st, a, now) then
			s.dirty = true
			Analytics.custom(s, "MacroSure", st.check.machine.n, st.check.machine.why)
		end
		return { result = nil }
	elseif action == "input" then
		-- 손의 기록(2026-11-13 — client inputStat.luau · sim/macro.luau Macro.inputNote): 사냥 맵에서 사냥 중일 때만 · input.every초에 한 번만 받는다(더 자주 오면 버린다)
		local IN = MD.input
		if now - (s.macroInAt or -math.huge) < IN.every * 0.8 then
			return { result = nil }
		end
		s.macroInAt = now
		if Guard.huntScene(s.scene) and Macro.hunting(st, now) and Macro.inputNote(st, a, now) then
			s.dirty = true
			local kt, tt = (a.kt or 0), (a.tt or 0)
			if (kt > 0 and a.kz / kt >= IN.key.lo) or (tt > 0 and a.ts / tt >= IN.touch.lo) then
				Analytics.custom(s, "MacroInput", math.floor(math.max(if kt > 0 then a.kz / kt else 0, if tt > 0 then a.ts / tt else 0) * 100), if kt >= tt then "key" else "touch")
			end
			-- 손의 분석(2026-11-16)의 실제 값을 모은다(숫자를 사람의 값으로 맞추려고 — 모든 사람의 것을 다섯 번에 한 번): 같은 주기 % · 같은 누름 길이 % · 고른 빠르기(변동 계수 x 1000) · 같은 점 %
			s.macroHandN = (s.macroHandN or 0) + 1
			if s.macroHandN % 5 == 1 then
				local it, ht = (a.it or 0), (a.ht or 0)
				if it >= 60 then
					Analytics.custom(s, "MacroHand", math.floor(a.ir / it * 100), "period")
				end
				if ht >= 60 then
					Analytics.custom(s, "MacroHand", math.floor(a.hr / ht * 100), "hold")
				end
				if a.sv ~= nil then
					Analytics.custom(s, "MacroHand", a.sv, "steady")
				end
				if tt >= 60 then
					Analytics.custom(s, "MacroHand", math.floor(a.ts / tt * 100), "spot")
				end
			end
		end
		return { result = nil }
	end
	return { result = "bad" }
end

-- 매크로 방지 날파리(2026-10-28 — design/afk.js의 when): 이 사람에게 날파리를 보낼 때인가 — 「사냥 보상 멈춤」 · 매크로 의심(오래 쉬지 않은 것은 빼고)이 그 단계
--  (사용자 "그냥 뜨는게 아니라 어느정도 매크로라고 판명되면 뜨는걸로하자" — 전에는 2분 동안 아무것도 안 하면 왔다)
function Guard.flyWanted(s): boolean
	local st = s.macro
	if not st or Macro.pending(st) or st.saved.trust then -- (사람 확인 — 관리자가 지정한 계정에는 날파리도 없다: 2026-11-19)
		return false
	end
	local W = COMBAT.afk.when
	-- 2026-10-28 사용자 "진짜 매크로여야 나오는수준으로": 「사냥 보상 멈춤」인데도 그 뒤로 kills마리 넘게 잡았을 때만(잠깐 자리를 비워 확인을 놓친 사람은 그동안 잡지 않는다)
	if W.stopped and Macro.stopped(st) and Macro.stopKills(st) >= (W.kills or 0) then
		return true
	end
	return #W.levels > 0 and table.find(W.levels, Macro.level(st, os.time(), true)) ~= nil
end

-- 관리자
function Guard.force(s)
	if s.macro and Macro.auto("quiz") then -- (문제가 꺼져 있으면 관리자도 보내지 않는다 — S571)
		Macro.forceNow(s.macro)
		note(s, "force")
	end
end
function Guard.clear(s)
	if s.macro then
		Macro.clear(s.macro)
		Macro.jailFree(s.macro) -- 감옥도 푼다(2026-11-11 — 다음 1초에 World.jailStep이 잡혀 온 자리로 꺼낸다 · 횟수는 그대로)
		shield(s)
		note(s, "clear")
		mark(s)
		push(s, "pass")
		s.dirty = true
	end
end
-- 사람 확인(2026-11-19 — sim/macro.luau Macro.trust): 관리자가 이 계정을 사람으로 지정한다 · 거둔다. 점수 · 증거를 바로 다시 낸다(다음 1분을 기다리지 않는다)
function Guard.trust(s, on: boolean)
	if s.macro then
		Macro.trust(s.macro, on)
		s.macro.total = Macro.total(s.macro.saved, os.time())
		note(s, if on then "trust" else "untrust")
		s.dirty = true
	end
end
-- 모든 서버의 「모든 계정」(순위판 macro — 열쇠 = UserId · 점수 = 종합 점수): record.board.every초마다 · min 넘으면 적고, 내려가면 이 접속에서 한 번 지운다
--  (2026-11-13 사용자 "모든계정 누르면 왜 모든계정이 안나오고 11명만나와?" — min 30 → 0: 모든 계정을 적는다)
-- force = 기다리지 않고 지금(나갈 때 — 2026-11-12 사용자: "접속자 뿐만아니라 비접속자도 내가 지표를 볼수있어야지": 마지막 점수가 남게)
function Guard.board(s, now: number, force: boolean?)
	local st = s.macro
	local BD = MD.record.board
	if st and force then
		st.total = Macro.total(st.saved, now)
	end
	if not st or not st.total or (not force and now - (s.macroBoardAt or -math.huge) < BD.every) then
		return
	end
	s.macroBoardAt = now
	local Store = require(script.Parent.store)
	local uid = tostring(s.player.UserId)
	-- 저장소에 쓰는 것은 따로 돌린다(2026-11-09 — 이 함수는 서버 틱(Heartbeat) 안에서 불린다: 쓰기를 기다리면 그동안 틱 전체가 멈춘다)
	if st.total.score >= BD.min then
		-- 2026-11-19: 순위판의 수 = 판정의 차례 x 1000 + 참고 점수(Macro.boardValue — 제재 중인 계정이 맨 위) · 곁의 정보에 판정(v)과 규칙의 판(ver 2 — 없으면 이 규칙 전에 적힌 「옛 기록」)
		local score, info = Macro.boardValue(st.total), { name = s.name or s.player.Name, at = now, v = st.total.verdict, ver = 2 }
		task.spawn(function()
			Store.rankSet("macro", uid, score)
			Store.rankInfoSet("macro_" .. uid, info)
		end)
		s.macroBoardOff = nil
	elseif not s.macroBoardOff then
		task.spawn(Store.rankRemove, "macro", uid)
		s.macroBoardOff = true
	end
end
-- 경고(2026-11-09 사용자 "심각한 유저의 경우 채팅창에 경고 주고 개선되는지도 파악할수있어야해"): 그 사람의 채팅창 · 화면 위에 「운영 경고」 · 계정의 warns에 남긴다(관리 창이 전 · 뒤를 견준다)
--  by = "auto"(심각 · 하루에 한 번 — Macro.warnDue) · "admin"(관리 창의 「경고」)
function Guard.warn(s, by: string)
	local st = s.macro
	if not st then
		return
	end
	local now = os.time()
	st.total = st.total or Macro.total(st.saved, now)
	Macro.warned(st, now, by)
	Net.FireClient("MacroWarn", s.player, MD.record.words.warn)
	note(s, "warn")
	Analytics.custom(s, "MacroWarn", st.total.score, by)
	s.dirty = true
end
-- ---------- 감옥(2026-11-11 사용자: "매크로 점수 너무 높으면 사냥 정지 아무것도 없는 검정방에 가둬버려 처음엔 5분가두고 그다음에 또 높으면 10분가두고") ----------
--  공방 design/macro.js의 jail · 셈은 sim/macro.luau(Macro.jailDue · jailStart) · 장면 「검정 방」(그 사람 혼자 — 문 · 몬스터 · 주민이 없다).
--  여기는 정하고 알리기만 한다 — 사람을 옮기는 것은 world.luau의 World.jailStep(1초마다 Guard.jailWant를 보고 검정 방으로 · 잡혀 온 자리로).
local JAIL = MD.jail.scene
Guard.JAIL = JAIL -- 장면의 이름표(world.luau가 들어올 때 · 옮길 때 쓴다)
-- sec = 길이(초 — 관리자가 넣을 때: 관리 창 · server adminCmd.luau). 없으면 횟수의 규칙(5분 · 10분) → 넣은 길이(초)
function Guard.jail(s, key: string?, sec0: number?): number?
	if not s.macro and s.acct then
		Guard.start(s)
	end
	local st = s.macro
	if not st or not s.hero then
		return nil
	end
	local now = os.time()
	local from = { k = SCENES.base(key or "") or key or "", x = s.hero.x, y = s.hero.y, cid = s.cid } -- cid = 잡혀 온 캐릭터(다른 캐릭터로 풀려나면 그 맵으로 보내지 않는다)
	if Macro.jailed(st, now) then
		from = st.saved.jail.from or from -- (이미 갇혀 있다: 잡혀 온 자리는 그대로 — 검정 방을 잡혀 온 자리로 적지 않는다)
	end
	local sec, n = Macro.jailStart(st, now, from, sec0)
	note(s, if sec0 then "jailAdmin" else "jail", n, sec)
	Analytics.custom(s, "MacroJail", st.total and st.total.score or 0, tostring(n))
	s.jailPushAt = now
	push(s, nil, math.ceil(sec / 60))
	s.dirty = true
	return sec
end
-- 그 장면이 검정 방인가(방 이름 jail#번호도)
function Guard.isJail(key: string?): boolean
	return key ~= nil and (SCENES.base(key) or key) == JAIL
end
-- 1초마다(world.luau): "in" = 갇혀 있는데 검정 방 밖이다 · "out" = 시간이 다 됐는데(또는 풀렸는데) 아직 검정 방이다 · nil = 그대로
function Guard.jailWant(s, key: string?): string?
	local st = s.macro
	if not st or not s.hero or not key then
		return nil
	end
	local inJail = Guard.isJail(key)
	if Macro.jailed(st, os.time()) then
		return if inJail then nil else "in"
	end
	return if inJail then "out" else nil
end
-- 검정 방에서 꺼냈다(world.luau가 옮긴 뒤): 잡혀 온 자리를 돌려준다(꺼낸 뒤에는 nil) · 화면에 「사냥 정지가 끝났습니다」
function Guard.jailTakeFrom(s)
	return if s.macro then Macro.jailTakeFrom(s.macro) else nil
end
function Guard.jailOut(s)
	if s.macro then
		note(s, "unjail")
		push(s, nil, nil, true)
		s.dirty = true
	end
end
-- 들어올 때(world.luau — 세션의 매크로 셈이 아직 없을 수 있다): 이 계정이 지금 갇혀 있나
function Guard.jailedAcct(s): boolean
	local now = os.time()
	if s.macro then
		return Macro.jailed(s.macro, now)
	end
	return s.acct ~= nil and Macro.jailedRaw(s.acct.macro, now)
end
-- 미끼(별똥별 조각)의 결과(server runeGuard.luau가 부른다): 주웠다 · 놓쳤다 → 계정의 최근 결과 · 그날의 수
function Guard.bait(s, got: boolean)
	if s.macro then
		Macro.baitResult(s.macro, got, os.time())
		s.dirty = true
	end
end
-- 관리 창의 「기록」(접속 중인 사람 — 지금의 계정 자료로): Macro.recordView + 이름
function Guard.record(s)
	local st = s.macro
	if not st then
		return nil
	end
	local v = Macro.recordView(st.saved, os.time())
	v.name, v.uid, v.online = s.name or s.player.Name, s.player.UserId, true
	return v
end
-- 관리 창에 보일 행동 로그의 까닭(2026-11-09 — 숫자는 % · 0 ~ 100): { score, sim = { 평균, 흩어짐, 분 수 }, loop · route = { 덮는 몫, 한 바퀴 흔들림, 바퀴 수 } } 또는 nil
function Guard.logView(st, now: number)
	local r = Macro.logScore(st, now)
	if not r then
		return nil
	end
	local function pct(v: number): number
		return math.floor(v * 100 + 0.5)
	end
	local function ring(x)
		return if x then { pct(x.cover), pct(x.cv), x.laps } else nil
	end
	return { score = pct(r.score), sim = if r.sim then { pct(r.sim.mean), pct(r.sim.sd), r.sim.n } else nil, loop = ring(r.loop), route = ring(r.route) }
end
-- 관리 창의 줄(이 서버의 사람들 — 의심이 높은 차례): { uid, name, level, suspect, huntMin, fails, stopped, pending }
function Guard.list(sessions)
	local now = os.time()
	local out = {}
	for _, s in sessions do
		local st = s.macro
		if st and s.hero then
			table.insert(out, { uid = s.player.UserId, name = s.name or s.player.Name, level = s.hero.level, suspect = Macro.level(st, now), huntMin = math.floor(Macro.huntFor(st, now) / 60), fails = #st.saved.fails, stopped = Macro.stopped(st), pending = Macro.pending(st), bait = { require(lune.sim.rune).baitCounts(st.bait, now) }, log = Guard.logView(st, now), total = st.total and st.total.score, grade = st.total and st.total.grade, verdict = Macro.verdict(st.total), jail = Macro.jailLeft(st, now), jails = st.saved.jail and st.saved.jail.n or 0 }) -- bait = 지난 한 시간의 별똥별 조각 { 주운 수, 떨어진 수 }(2026-11-07) · jail = 감옥의 남은 초 · jails = 갇힌 횟수(2026-11-11)
		end
	end
	-- 판정의 차례(제재 중 → 확정 1회 → 기계 의심 → 그 밖) · 같으면 참고 점수 높은 차례(2026-11-19)
	local RK = Macro.VERDICT_RANK
	table.sort(out, function(p1, q1)
		local a1, b1 = RK[p1.verdict] or 0, RK[q1.verdict] or 0
		if a1 ~= b1 then
			return a1 > b1
		end
		return (p1.total or 0) > (q1.total or 0)
	end)
	return out
end

return Guard
