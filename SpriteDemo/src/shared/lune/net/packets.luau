-- 「달의 계승자」의 네트워크 패킷 정의(단 하나의 출처). 짜임은 shared/net/packets.luau와 같다.
--  Direction: "ClientToServer" / "ServerToClient" · Kind: "Event" / "Function"
--  Args · RateLimit은 ClientToServer만 — net.luau가 인자 형식과 빈도를 검사한 뒤에야 핸들러를 부른다.
--  Queue = 보내기만 하는 요청 가운데, 빈도를 넘길 만큼 빨리 눌러도 버려지지 않고 차례로 조금 늦게 가는 것(2026-12-12 S734 — net.luau FireServer · pace.luau Pace.hold):
--   찍기 · 설정 저장 · 퀘스트처럼 늦어도 뜻이 같은 것만. 이동 · 기술 · 줍기는 늦으면 쓸모가 없고, 가방(Item)은 늦게 닿으면 그사이 자리가 바뀐 다른 물건에 쓰일 수 있어 뺐다.
--  원칙: 클라이언트는 "하고 싶다"만 보낸다. 체력 · 경험치 · 돈 · 졸개 · 떨어진 것의 진실은 서버가 갖는다.
local t = {}

function t.number(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function t.string(value: any): boolean
	return typeof(value) == "string" and #value <= 64
end

function t.dir(value: any): boolean
	return value == 1 or value == -1
end

function t.table(value: any): boolean
	return typeof(value) == "table"
end

function t.any(_value: any): boolean
	return true -- 꼴은 받는 쪽이 본다(없어도 된다)
end

local packets = {
	-- ===== 클라이언트 → 서버 =====
	-- 들어와서 처음 한 번: 캐릭터 고르기 화면에 놓을 것 { select = { chars = { { id, name, class, level } … }, max, last } }.
	--  이미 캐릭터로 들어가 있으면(다시 물었을 때) 내 상태와 지금 방 { self, scene, x, y, room … }
	Ready = { Kind = "Function", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 3 } },
	-- 캐릭터 고르기 화면의 일(하는 일, 대상 둘): check(이름) · create(이름, 직업) · name(번호, 이름) · delete(번호, 이름) · enter(번호) · leave()
	--  돌려주는 값: { ok, why, select … } — enter는 Ready의 뒤쪽과 같은 것(내 상태와 방). server/lune/modules/world.luau의 onChars
	Chars = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any }, RateLimit = { PerSecond = 2, Burst = 5 } }, -- 넷째 = 만들 때 「달빛 버닝 캐릭터로」(create · 2026-11-27)
	-- 명예의 전당: 순위판 셋의 위 열 줄 { level = { { name, class, value } … }, power = …, robux = … }
	Rank = { Kind = "Function", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 3 } },
	Schedule = { Kind = "Function", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 2, Burst = 4 } },
	ScheduleGo = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 1, Burst = 3 } }, -- 스케줄러의 바로가기(2026-11-27): 줄의 id("daily:r1" · "rift" · "dungeon:dg1" · "boss:lavagiant" · "attend") → { ok, msg, attend }(sim/schedule.luau target · canLeave)
	-- 길드(2026-11-24 — server/lune/modules/guild.luau): view(true = 지금의 것으로 다시 읽기) · create(이름) · invite(사람 번호) · accept · decline · leave · kick(열쇠) · role(열쇠, 직위) · master(열쇠) · notice(글) · house · enter
	--  돌려주는 것 { ok, why, view }. 이름 · 공지는 t.any로 받아 서버가 본다(t.string은 64바이트까지라 한글 스물한 자뿐이다)
	Guild = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	-- 친구 · 귓속말(2026-11-27 — server/lune/modules/friend.luau): view · ask(사람 번호) · accept · decline · remove(열쇠) → { ok, why, view } / whisper(이름) → { ok, channel, to, why }
	Friend = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	Finder = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 파티 찾기(2026-11-05): view · make(보스, 난이도, 조건 단계) · apply(방장) · withdraw · accept · deny(사람) · ready(켜기) · start · leave — sim/finder.luau -- 스케줄러 창(2026-11-03): 그 캐릭터의 일일 · 주간 할 일 { daily, weekly, dayLeft, weekLeft } — sim/schedule.luau
	-- 능력치에 점수를 찍는다(능력치 이름, 점수) · 남은 점수를 모두 주 능력치에
	StatAdd = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.number }, RateLimit = { PerSecond = 10, Burst = 20 } },
	StatAuto = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = {}, RateLimit = { PerSecond = 2, Burst = 3 } },
	-- 스킬을 올린다(스킬 id, 몇 레벨 — 2026-11-10 스킬 창의 「한 번에」 칸: 그만큼 · 포인트 · 마스터에서 멈춘다) · 남은 포인트를 추천대로
	SkillUp = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.number }, RateLimit = { PerSecond = 10, Burst = 20 } },
	SkillDown = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.any }, RateLimit = { PerSecond = 10, Burst = 20 } }, -- 스킬 레벨을 내린다(2026-10-31 — 스킬 창의 「-」 · 둘째 = 한 번에 내릴 레벨: 없으면 1 — 2026-11-19)
	SkillAuto = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = {}, RateLimit = { PerSecond = 2, Burst = 3 } },
	-- 전직하며 받은 공짜 초기화를 쓴다(스킬 창의 「초기화」 — 찍은 스킬을 모두 되돌린다)
	SkillReset = { Kind = "Event", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 2 } },
	StatReset = { Kind = "Event", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 2 } }, -- 찍은 능력치를 모두 되돌린다(공짜 — 2026-10-21)
	BuffOff = { Kind = "Event", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 4, Burst = 6 } }, -- 버프 줄의 칸을 오른쪽 클릭 — 그 스킬의 버프 · 리퍼의 소환수를 푼다(이름표 — 2026-12-05)
	DojoCd = { Kind = "Event", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 개인 연무장의 「다시 쓰기 초기화」(2026-12-23 S849 — 그 방에서만 스킬의 다시 쓰기를 모두 푼다)
	Title = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string }, RateLimit = { PerSecond = 3, Burst = 5 } }, -- 칭호를 단다(가진 칭호의 이름표 · ""이면 뗀다 — 2026-10-26)
	Coupon = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 1, Burst = 2 } }, -- 쿠폰 번호를 적었다 → { ok, why?, pet? }(2026-10-21 · 서버 modules/cash.luau의 CashServer.coupon)
	EventTrade = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.string }, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 기간 이벤트의 교환(이벤트 이름표 · 바꿀 것의 이름표) → { ok, msg }(2026-10-29 할로윈 — 서버가 기간 · 주민 곁 · 사탕 · 가방을 다시 본다: sim/event.luau)
	Channel = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 채널(2026-11-12 — server World.onChannel): "list" · "go"(채널 번호) → { ok, why, now, counts, count, wait, splits }
	Coach = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 1, Burst = 3 } }, -- 역마차를 탄다(갈 정류장의 장면 이름) → { ok, msg }(2026-10-26 — 서버가 지금 있는 곳 · 삯 · 달돈을 다시 본다: sim/coach.luau)
	Tele = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 1, Burst = 3 } }, -- 순간이동의 돌(갈 맵의 장면 이름) → { ok, msg }(2026-12-07 S674 — sim/tele.luau)
	-- 물건을 다룬다: 하는 일(equip · unequip · dismantle · buy · enhance · transfer · restore · grow · storeIn · storeOut)과 그 대상 둘(번호 · 부위 · 수 등)
	Item = { Kind = "Event", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any, t.any }, RateLimit = { PerSecond = 12, Burst = 20 } }, -- (2026-10-21: 8 · 12 → 12 · 20 — 가방 · 상점에서 빠르게 연달아 누르면 넘쳐 버려졌다 · 일마다 서버가 다시 본다)
	-- 파티: 하는 일(invite · accept · decline · leave)과 대상(초대할 사람의 번호)
	Party = { Kind = "Event", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 6 } },
	-- 다른 사람의 「캐릭터 정보」(2026-12-14 S755 — 같은 맵의 사람을 누르면): 그 사람의 번호 → { ok, name, level, class, guild, title, power, maxHp, stats, sheet, equip } · 안 되면 { ok = false, why }(server/lune/modules/inspectOps.luau)
	Inspect = { Kind = "Function", Direction = "ClientToServer", Args = { t.number }, RateLimit = { PerSecond = 2, Burst = 4 } },
	-- 퀘스트: 하는 일(accept · complete · drop)과 퀘스트 id — 받기와 돌려주기는 그 주민 앞에서만
	Quest = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 6 } },
	-- 바꾼 키를 저장한다 { [하는 일] = 키 이름 } — 꼴은 서버가 다시 본다
	Keys = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.table }, RateLimit = { PerSecond = 2, Burst = 4 } },
	-- 길드 보스 · 랭킹 · 스킬 · 직급(2026-11-24 저녁 — modules/guildWar.luau): "view" · "rank" · "enter" · "skill" 스킬, ±1 · "use" · "gradeAdd" 이름 · "gradeName" 번호, 이름 · "gradePerm" 번호, 권한 · "gradeDel" 번호 · "assign" 길드원, 번호
	GuildWar = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	KeyType = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 조작 타입을 바꿨다("arrow" · "wasd" — 키 설정 창 · 2026-11-24 저녁): 계정에 적고 바꿔 둔 키를 지운다
	-- 일일 의뢰: 하는 일(view 보기 · accept 받기 · turn 내기)과 지역 · 몇째 의뢰. 받기와 내기는 그 게시판 앞에서만.
	--  돌려주는 값 { ok, why, reward = { xp, money, dust, all, name }, view = sim/daily.luau의 view }
	Daily = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } },
	-- 출석(2026-10-15): "view" = 판 { view, fresh(오늘 처음 들어와 칸이 찼다 — 창을 한 번 띄운다) } · "claim" = 받지 않은 칸을 모두 받는다 { view, got, why }
	Attend = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 둘째 = 받을 칸(claim — 2026-11-30 골라 받기: 칸을 하나씩 누르므로 빈도를 1초에 둘 → 넷으로)
	-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — sim/winter.luau): "view" · "collect"(눈꽃 모으기) · "hunt"(눈 치우기) · "buy" 물건(눈꽃 상점) · "burn"(지금 캐릭터를 버닝 캐릭터로) ·
	--  "burnTake"(레벨 달성 보상) · "pass"(겨울 패스의 보상) · "premium"(프리미엄 — 루나) → { ok, msg?, view, cash?, big? }
	Winter = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	Chick = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 병아리 지원(2026-12-05 S649 — sim/chick.luau): "view" · "take" 레벨(성장 보상 한 칸) · "att" 칸(출석 한 칸) → { ok, msg?, view, cash? }
	Invite = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 달빛 동행(친구 초대 — 2026-12-18 S800 · server modules/inviteOps.luau): "view" · "link"(코드 글) · "fresh"(lv) · "friend"({ u, lv }) · "cum"(n)
	Xmas = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 크리스마스(2026-11-28 — sim/xmas.luau): "view" · "claim" → { ok, msg?, view, got?, cash? }
	Race = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 6, Burst = 12 } }, -- 루돌프 레이싱(2026-12-08 S680 → 2026-12-09 S686 혼자 달리기 — server raceGame.luau): "view" · "start" → { ok, msg?, id?, seed?, view } · "end" { id, n(셈 수), log(누른 기록 — 셈 x 4 + 누름) } → { ok, msg?, res?, view }
	Folk = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 6, Burst = 12 } }, -- 민속놀이 · 설 연휴 선물(2026-12-23 S846 — server folkGame.luau): "view" 놀이 · "start" 놀이 → { ok, id, game, seed, view } · "end" { id, n, log } → { ok, res, view } · "day" · "dayTake" → { ok, msg?, day, cash? }
	Yut = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 6, Burst = 12 } }, -- 윷놀이(2026-12-07 S670 — server yutGame.luau): "list" · "make" · "join" 판 · "leave" · "bot" · "botOut" · "start" · "throw" · "move" 윷의 몇째 · 밭|"new" · "power" 힘 · { mine, foe, at, spot }(2026-12-30 S920) → { ok, msg?, list, view? }
	Countdown = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 4 } }, -- 겨울 카운트다운: "view" · "claim" → { view, fresh?, got?, why?, title? }(2026-11-24)
	-- 업적(2026-10-15): "view" = { view = { score, rows = { [id] = { have, need, st } } } } · "claim" id = 그 업적의 보상 · "all" = 받을 것을 모두 { view, got, why }
	Achieve = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	-- 2편의 도시 생활(2026-10-16): "view" · "talk" 사람 · "gift" 사람, 선물 · "claim" 사람 · "read" 이야기 · "tome" 곳, % — 돌려주는 값 { ok, why, view, note } (server/lune/modules/world.luau의 onBond · 셈은 sim/bond.luau)
	Bond = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 6, Burst = 12 } },
	-- 수정 틈 토벌(2026-10-16): "view" · "enter" 단계 — 돌려주는 값 { ok, why, left, clears } (world.luau의 onRift · 셈은 sim/rift.luau)
	-- 탈것(2026-10-16): 그 사람(선장 · 뱃사공 · 승강장 일꾼 — 이름표) 앞에서 오른다 — 돌려주는 값 { ok, why, time, dest } (world.luau의 onSail · 셈은 sim/voyage.luau)
	Sail = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 4 } },
	Rift = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 셋째 = 던전에 파티로 들어가는가(2026-10-21)
	-- 주간 보스(2026-10-24): "view" · "enter" 보스 · 난이도("normal" | "hard") · 파티인가 — 돌려주는 값 { ok, why, view = { done = { 보스 = 격파한 난이도 | false }, reset = 다음 초기화까지 초 } } (world.luau · 셈은 sim/weekly.luau)
	Week = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- (다섯째 = 연습 — 2026-11-10)
	-- 경매장(메이플 옥션 방식 — 메뉴에서 어디서나): "mine" 내 것(판매 · 완료 탭) · "browse" 분류의 목록과 시세(장부의 이름, 새로 고침) · "list" 올리기(탭, 칸, 수, { 개당 값, 시간 }) ·
	--  "buy" 사기(장부, 줄, 수, 본 값) · "settle" 내 것 하나(번호, "take" 수령 · "collect" 대금 수령 · "back" 취소 / 반환 · "relist" 재등록) · "all" 모두 받기
	--  돌려주는 값 { ok, why, msg, rows(목록) · trades(시세) · board, mine(내 것), used · max(판매 수), now } — server/lune/modules/world.luau의 onMarket · 셈은 sim/market.luau
	Market = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	-- 달돈 마켓(루나 ↔ 달돈 — 2026-12-23 S847 · server/lune/modules/moonMarket.luau): view(true = 지금의 것으로 다시 읽기) · place("b" 사기 · "s" 팔기, 묶음당 루나, 묶음 수) · take(주문 번호 — 그만두고 받기 · 받기)
	--  돌려주는 값 { ok, why, msg, now, luna, money, view(호가 · 최근 값 · 날마다의 값), ord(내 주문), log(내 거래), today(오늘 넣은 수) }
	MoonMarket = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	-- 1대1 교환(2026-12-24 S853 · server/lune/modules/tradeOps.luau): "ask"(그 사람의 번호 — 신청) · "answer"("accept" | "decline") · "put"(가방의 탭, 칸, 수 — 올린다) · "pull"(올린 칸 — 내린다) ·
	--  "money"(달돈) · "ok"(본 창의 차례 rev — 확정) · "unok"(확정 풀기) · "close"(취소) → { ok, why, msg }. 창의 모습은 "TradeView"로 온다
	Trade = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any }, RateLimit = { PerSecond = 8, Burst = 16 } },
	-- 유료 상품의 창(2026-10-20): "view" · "buy"(상품 — 2026-11-11부터 루나로 산다) · "charge"(루나 묶음 — 로블록스의 구매 창 · 루나는 ProcessReceipt가 더한다) · "gift" · "take"(보관함의 줄) · "rename"(새 이름) (server/lune/modules/cash.luau)
	Cash = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	-- 매크로 확인(2026-10-23): "answer"(문제의 번호, 고른 칸 셋) · "again"(보상 멈춤에서 다시 확인) → { result = pass · wrong · fail · bad, check?, stopped, retryIn } (server modules/macroGuard.luau)
	Sequence = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.number, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 시퀀스 하나를 바꾼다(가지 "skill" · "buff", 번호, 넣은 것들 — 2026-10-30 · sim/sequence.luau)
	Macro = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 3, Burst = 6 } },
	Rune = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 룬 · 별똥별 조각(2026-11-07 — modules/runeGuard.luau): ("start") → 화살표 | ("answer", { 화살표 … }) → 결과 | ("bait", 번호) → 주웠나
	-- 소리 설정을 저장한다 { music = 0~10, sfx = 0~10, on = 켰는가 } — 꼴은 서버가 다시 본다(계정에 저장 — sim/account.luau의 setSound)
	Sound = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.table }, RateLimit = { PerSecond = 4, Burst = 12 } },
	-- 화면 아래 메뉴 단추의 차례를 저장한다(끌어 옮겼다 — 2026-11-06) { 창 이름표 … } — 꼴은 서버가 다시 본다(sim/account.luau의 setMenu)
	MenuOrder = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.table }, RateLimit = { PerSecond = 2, Burst = 6 } },
	Snow = { Kind = "Event", Direction = "ClientToServer", Args = { t.string, t.dir }, RateLimit = { PerSecond = 6, Burst = 8 } }, -- 마을 눈싸움(2026-11-28 — sim/snowball.luau): "scoop"(눈덩이 하나 뭉치기) · "throw"(보는 쪽으로 던지기) · 보는 쪽 — 때 · 곳 · 든 수 · 사이는 서버가 다시 본다
	Firework = { Kind = "Event", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 2 } }, -- 마을의 축포 상자 앞에서 ↑(2026-11-10 — 공방 design/ambient.js의 launch): 서버가 그 앞인지 · 한 사람 gap초 · 한 맵 roomGap초를 보고 같은 맵 모두에게 Fireworks
	-- 퀵슬롯을 바꿨다: 칸들 전체 { "potion" · 스킬의 이름표 · false … } — 꼴과 놓아도 되는 스킬인지는 서버가 다시 본다. 돌려주는 값 = 서버가 가진 칸들(받아들였으면 보낸 것, 아니면 예전 것)
	Slots = { Kind = "Function", Direction = "ClientToServer", Args = { t.table }, RateLimit = { PerSecond = 4, Burst = 8 } },
	-- 스마트폰의 단추 배치를 바꿨다: 같은 꼴(칸들 전체) — PC의 퀵슬롯과 따로 저장한다. 돌려주는 값 = 서버가 가진 배치
	TouchSlots = { Kind = "Function", Direction = "ClientToServer", Args = { t.table, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } }, -- 둘째 = 쪽(2026-11-25 — 없으면 1쪽: Hero.setPage)
	-- 내 자리(도트)와 보는 쪽. 움직임은 클라이언트가 셈하고 서버는 말이 되는지만 본다.
	--  넷째 = 그 자리가 어느 맵(방)의 것인가(2026-10-21 — 서버가 아는 맵과 다르면 받지 않는다: 다른 맵의 자리를 이 맵의 자리로 믿어 땅 속으로 되돌려 보낼 수 있었다)
	Move = { Kind = "Event", Direction = "ClientToServer", Args = { t.number, t.number, t.dir, t.any }, RateLimit = { PerSecond = 20, Burst = 30 } },
	-- 문으로 다른 장면에 간다. 돌려주는 값 { scene, x, y, room } 또는 nil(문 앞이 아님)
	Travel = { Kind = "Function", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 3 } },
	-- 튜토리얼 「달빛 꿈」(2026-10-14): "done" n = 화면만 아는 n째 미션을 끝냈다(돌려주는 값 = 내 튜토리얼 상태) · "skip" = 꿈을 건너뛴다(이 계정의 캐릭터가 한 번 끝낸 뒤에만 — 돌려주는 값은 Travel과 같다)
	Tut = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 6 } },
	-- 간이 포탈(2026-10-15): 사냥터 안의 그 포탈(id)로 짝의 자리에 간다 — 서버가 옮기고 Warp로 알린다(같은 맵 · 막 없이)
	Hop = { Kind = "Event", Direction = "ClientToServer", Args = { t.string }, RateLimit = { PerSecond = 2, Burst = 3 } },
	-- 퀘스트 연출(2026-10-15 — shared/lune/cine.luau): "on" = 장면이 시작됐다(그동안 맞지 않는다 — 90초 뒤 저절로 풀린다) · "off" = 끝났다 · "seen" id = 그 장면을 봤다(다시 틀지 않게 캐릭터에 적는다)
	Cine = { Kind = "Event", Direction = "ClientToServer", Queue = true, Args = { t.string, t.any }, RateLimit = { PerSecond = 4, Burst = 8 } },
	-- 기술을 쓴다: 기술 id, 몇째 구간, 쓴 자리(x, y), 보는 쪽
	Skill = { Kind = "Event", Direction = "ClientToServer", Args = { t.string, t.number, t.number, t.number, t.dir, t.any }, RateLimit = { PerSecond = 14, Burst = 20 } }, -- (2026-12-03 점검: 8 · 10이면 버프 시퀀스(0.12초마다)와 공격을 같이 쓸 때 넘쳐 서버가 조용히 버렸다 — 화면에는 걸리고 다시 쓰기가 돌았다. 받을지는 서버가 스킬마다 본다) -- (여섯째 = 화면이 그 판을 살라맨더의 강화판으로 그렸는가 — true · false · 없음, 받는 쪽 world.luau가 boolean만 쓴다 · 2026-11-04)
	-- 떨어진 것을 줍는다(물건 번호)
	Pickup = { Kind = "Event", Direction = "ClientToServer", Args = { t.number }, RateLimit = { PerSecond = 10, Burst = 15 } },
	-- 내 펫이 떨어진 것에 닿았다(물건 번호 — 2026-10-20). 서버가 펫을 꺼내 두었는지 · 영웅에게서 가까운지 · 주인을 확인하고 줍는다(펫은 0.3초에 하나)
	PetPick = { Kind = "Event", Direction = "ClientToServer", Args = { t.number, t.any }, RateLimit = { PerSecond = 24, Burst = 36 } }, -- (6 · 8 → 10 · 15 — 로벅스 펫은 0.15초마다 빨아들인다: 2026-10-22 · 둘째 = 펫의 차례 · 펫 셋이라 24 · 36: 2026-10-30)
	-- 확인용(Studio에서만 듣는다): "xp" 경험치를 준다 · "money" 달돈을 준다 · "hp" 체력을 정한다 · "reset" 캐릭터를 지운다(직업 고르기부터 다시)
	Debug = { Kind = "Event", Direction = "ClientToServer", Args = { t.string, t.number }, RateLimit = { PerSecond = 5, Burst = 5 } },
	-- 관리자의 시험용 명령(하는 일, 값 셋). 서버가 보낸 사람의 계정 번호로 관리자인지 올 때마다 다시 가린다 — 관리자가 아니면 아무 일도 하지 않고 nil(server/lune/modules/admin.luau)
	Admin = { Kind = "Function", Direction = "ClientToServer", Args = { t.string, t.any, t.any, t.any }, RateLimit = { PerSecond = 6, Burst = 10 } },
	-- 물약을 마신다
	Potion = { Kind = "Event", Direction = "ClientToServer", Args = { t.any }, RateLimit = { PerSecond = 3, Burst = 3 } }, -- 소비 아이템을 쓴다: 그 아이템의 이름표(안 주면 지금 마실 수 있는 가장 좋은 물약)

	-- ===== 서버 → 클라이언트 =====
	Self = { Kind = "Event", Direction = "ServerToClient", Doc = "내 상태(sim/hero.luau의 view)" },
	-- 체력만 찼다(2026-12-08 최적화): 지속 회복(살라맨더 「뜨거운 피」 · 무니 「만월의 기도」 · 「달의 요람」)이 틱마다(초당 20번) 내 상태 전체(약 1.9KB)를 다시 보내고
	--  화면은 받을 때마다 열린 창까지 다시 그렸다 — 체력이 찬 것뿐이면 이것만 보낸다(hp, maxHp)
	Hp = { Kind = "Event", Direction = "ServerToClient", Doc = "체력만 바뀌었다(hp, maxHp, shield, cut) — 지속 회복 · 보호막 · 받는 피해 감소(0~1 — 2026-12-10 체력 바)" },
	Kit = { Kind = "Event", Direction = "ServerToClient", Doc = "장치만 바뀌었다(Kit.view, 넘치는 힘의 남은 초) — 칠 때마다 오르는 열기 · 게이지 · 달" },
	CashGot = { Kind = "Event", Direction = "ServerToClient", Doc = "유료 상품을 받았다(구매 보관함이 바뀌었다) — 상품 이름표(2026-10-20) · 선물이면 { to = 받는 사람 } · { from = 보낸 사람 }(2026-10-31)" },
	Snap = { Kind = "Event", Direction = "ServerToClient", Doc = "장면 이름, 졸개 목록 { id, x, dir, 상태, 상태가 된 뒤 흐른 시간, 체력 }" },
	Hits = { Kind = "Event", Direction = "ServerToClient", Doc = "누가(userId), 맞은 졸개 목록 { mob, dmg, hp, dead, big, crit, proc(사출기 · 장치의 타), sx, sy(그것이 날아오는 자리), mark(표식의 남은 초) }" },
	Hurt = { Kind = "Event", Direction = "ServerToClient", Doc = "내가 맞았다 { dmg, hp, from, dead, soft(맞은 것이 아니다 — 검은 맥박이 마심 · 2026-11-27) }" },
	Gain = { Kind = "Event", Direction = "ServerToClient", Doc = "경험치를 얻었다 { xp, ups, level }" },
	DropAdd = { Kind = "Event", Direction = "ServerToClient", Doc = "떨어진 것 { id, kind(money · gear · dust), amount, x, y, item }" },
	Heroes = { Kind = "Event", Direction = "ServerToClient", Doc = "장면 이름, 그 방 사람들의 자리 { id, x, y, dir, 살아 있는가 } — 초당 10번" },
	Who = { Kind = "Event", Direction = "ServerToClient", Doc = "장면 이름, 그 방 사람들의 이름표 { id, name, class, level } — 들고 날 때 · 레벨이 오를 때" },
	Buffs = { Kind = "Event", Direction = "ServerToClient", Doc = "방의 누군가에게 걸린 버프가 바뀌었다: 누구, { { id, t, dur, x, y } … }(건 차례) — 그 사람의 몸에 버프의 모습이 보인다" },
	Fireworks = { Kind = "Event", Direction = "ServerToClient", Doc = "마을의 축포 상자에서 불꽃이 솟는다: 장면, 상자의 발밑 x, y, 씨앗(모두가 같은 모양 — 2026-11-10)" },
	SnowFly = { Kind = "Event", Direction = "ServerToClient", Doc = "마을 눈싸움(2026-11-28): 누군가 눈덩이를 던졌다 — 장면, 던진 사람의 번호, 손의 x, y, 보는 쪽(던진 사람에게는 보내지 않는다 — 제 화면이 먼저 그린다)" },
	SnowHit = { Kind = "Event", Direction = "ServerToClient", Doc = "마을 눈싸움: 눈덩이가 맞았다 — 장면, 맞은 사람의 번호, 맞은 자리 x, y, 피해, 던진 사람의 번호(같은 맵 모두에게 — 흰 눈가루 · 숫자 · 그 눈덩이를 거둔다)" },
	SnowMatch = { Kind = "Event", Direction = "ServerToClient", Doc = "대형마을의 눈싸움 한 판(2026-12-01): 내 머리 위에 띄울 글(든 팀 · 점수), 팀(1 청 · 2 백)" },
	YutState = { Kind = "Event", Direction = "ServerToClient", Doc = "윷놀이(2026-12-07 S670): 내가 앉은 판이 바뀌었다 — { id, host, phase(wait · play · end · closed), seats, st(규칙의 판), left(내 차례의 남은 초), close, ev(마지막 일), seq, counted }" },
	SnowHave = { Kind = "Event", Direction = "ServerToClient", Doc = "마을 눈싸움: 내가 든 눈덩이의 수(뭉치거나 던진 뒤 · 맵을 옮기면 0) · 이번에 맞힌 누적 수(칭호까지 — 없으면 nil)" },
	Act = { Kind = "Event", Direction = "ServerToClient", Doc = "다른 사람이 기술을 쓴다: 누구, 기술, 구간, x, y, 보는 쪽, 모은 단계(힘 모으기 — 없으면 0), 살라맨더의 강화판인가, 사출기의 모습(0 안 배움 · 1 켬 · 2 끔 — 무니의 모드, 2026-11-19)" },
	PartyInfo = { Kind = "Event", Direction = "ServerToClient", Doc = "내 파티 { leader, members = { { id, name, class, level, hp, maxHp, shield, cut, scene } … } } — 파티가 없으면 members가 비어 있다" },
	PartyAsk = { Kind = "Event", Direction = "ServerToClient", Doc = "파티 초대 { from, name } — 초대가 사라졌으면 from = false" },
	PartyWho = { Kind = "Event", Direction = "ServerToClient", Doc = "이 서버의 사람들 { { id, name, class, level, scene } … } — 파티 창이 Party \"who\"로 물으면(2026-11-21: 초대는 이 서버의 누구에게나)" },
	Quests = { Kind = "Event", Direction = "ServerToClient", Doc = "내 퀘스트의 상태 { [id] = { done, c = { 할 일마다의 수 } } } — 바뀔 때마다. 둘째 값 = 방금 끝낸 퀘스트의 id(없으면 nil)" },
	DailyView = { Kind = "Event", Direction = "ServerToClient", Doc = "일일 의뢰의 상태(sim/daily.luau의 view) — 잡은 수가 오를 때마다" },
	AchDone = { Kind = "Event", Direction = "ServerToClient", Doc = "새로 해낸 업적들의 id { … } — 화면 위의 띠 「업적 달성 · 이름」(2026-10-15)" },
	WeekMvp = { Kind = "Event", Direction = "ServerToClient", Doc = "주간 보스 격파의 MVP(2026-11-07): { boss, mode, rows = { { id, name, class, dmg, gim, deaths, score, mvp, best } … }, mvp, me }" },
	RuneMap = { Kind = "Event", Direction = "ServerToClient", Doc = "룬(2026-11-16 — 사람마다 자기 룬): 내 룬 { rune = { x, y, id } 또는 nil(지금 선 맵에), stage = curse = 내 저주 단계, buffLeft, cdLeft, need = 룬까지 더 사냥할 초, run = 시계가 가는 중, show = 시계가 가는 맵(버프 줄의 룬 칸 — 2026-12-26) }" },
	Bait = { Kind = "Event", Direction = "ServerToClient", Doc = "별똥별 조각(2026-11-07): 나에게만 { id, x, y, life } 또는 { gone = id }" },
	MacroView = { Kind = "Event", Direction = "ServerToClient", Doc = "매크로 확인: { check = 문제(위의 셋 · 아래 아홉 · 남은 초 · 남은 기회 — 답은 없다) 또는 nil, stopped = 사냥 보상 멈춤, retryIn = 다시 확인까지 초, result = 방금의 결과, jail = 감옥의 남은 초 · jailNew = 방금 갇힘(분) · jailOut = 방금 나옴(2026-11-11) } (2026-10-23)" },
	Voyage = { Kind = "Event", Direction = "ServerToClient", Doc = "배: { left = 닿기까지 초, dest } 갑판에 올랐다 · { arrived = 장면, dest } 닿았다(2026-10-16)" },
	RiftView = { Kind = "Event", Direction = "ServerToClient", Doc = "토벌의 방의 상태(sim/rift.luau의 view — 물결 · 남은 몬스터 · 시간 · 완료 · 실패, 2026-10-16)" },
	GuildAsk = { Kind = "Event", Direction = "ServerToClient", Doc = "길드 초대 { name 초대한 사람, guild 길드 이름 } — 초대가 사라졌으면 name = false(2026-11-24)" },
	GuildPing = { Kind = "Event", Direction = "ServerToClient", Doc = "내 길드가 바뀌었다 — 길드 창이 열려 있으면 다시 읽는다(2026-11-24)" },
	FriendAsk = { Kind = "Event", Direction = "ServerToClient", Doc = "친구 신청 { name, class, level, key = 보낸 캐릭터의 열쇠 } — 닉네임으로 보낸 신청이 내 신청함에 왔다(어느 서버에서든 · 2026-11-28 · server/lune/modules/friend.luau)" },
	FriendPing = { Kind = "Event", Direction = "ServerToClient", Doc = "내 친구 목록 · 받은 신청 · 보낸 신청이 바뀌었다 — 친구 창이 열려 있으면 다시 읽는다(2026-11-27 · 11-28)" },
	FinderView = { Kind = "Event", Direction = "ServerToClient", Doc = "파티 찾기의 화면(2026-11-05 — { rooms, mine, bosses, max, steps } · 내 방이 바뀌면 · 신청 · 수락 · 거절 · 출발 · 닫힘)" },
	WeekView = { Kind = "Event", Direction = "ServerToClient", Doc = "주간 보스의 방의 상태(sim/weekly.luau의 roomView — { boss, mode, state = fight | clear | fail, left, back }, 2026-10-24)" },
	WeekPay = { Kind = "Event", Direction = "ServerToClient", Doc = "주간 보스를 격파했다 { boss, mode, first(이번 주 처음), view } — 보상은 아직 없다(사용자: 보상설계는 나중에, 2026-10-24)" },
	RiftPay = { Kind = "Event", Direction = "ServerToClient", Doc = "토벌 완료의 보상 { xp, money, dust, gear(장비의 꼴 · 없으면 nil), full(가방이 차서 장비를 못 받았다), none(오늘 보상을 다 받았다), left }" },
	BondView = { Kind = "Event", Direction = "ServerToClient", Doc = "2편의 도시 생활(sim/bond.luau의 view)과 알림 { kind = shard · quest · open, … } — 달조각을 주웠다 · 퀘스트로 호감도가 올랐다 · 모험의 서가 열렸다(2026-10-16)" },
	AttendNew = { Kind = "Event", Direction = "ServerToClient", Doc = "게임 중에 자정이 지나 출석 칸이 찼다 — 출석 창을 띄운다(2026-10-15)" },
	Bag = { Kind = "Event", Direction = "ServerToClient", Doc = "가방 · 장비 · 창고 · 달가루(sim/bag.luau의 view) — 바뀔 때마다" },
	ItemDone = { Kind = "Event", Direction = "ServerToClient", Doc = "물건을 다룬 결과 { action, ok, why, result, cos(상자 결과물을 계정에 넣었다 — 2026-11-11) }" },
	DropGone = { Kind = "Event", Direction = "ServerToClient", Doc = "물건 번호, 주운 사람(userId — 사라진 것이면 nil), 양" },
	Shot = { Kind = "Event", Direction = "ServerToClient", Doc = "화살 { id, x, y, dir, speed, range, kind(쏜 졸개의 종류 — 제 그림이 있는 것은 그 그림으로 날아간다) }" },
	MobCast = { Kind = "Event", Direction = "ServerToClient", Doc = "몬스터의 마법이 뜸 { id, kind(쓴 몬스터의 종류), x, y, dir(쓴 몬스터가 보던 쪽 — 앞으로 뻗는 마법은 그쪽으로 그린다) } — 그 종류의 마법 그림(cast)이 그 자리에서 한 번 돈다. 맞는 것은 서버가 예고 뒤에 따로 알린다(Hurt)" },
	ShotEnd = { Kind = "Event", Direction = "ServerToClient", Doc = "화살 번호" },
	Megaphone = { Kind = "Event", Direction = "ServerToClient", Doc = "관리자의 확성기(모든 서버의 모두에게 — 2026-10-21): 글 — 화면 위 큰 알림 「공지」 + 채팅 알림 글 · 둘째(있으면) = 「공지」 대신 쓰는 제목(크리스마스 인사 — 2026-12-24)" },
	HuntTime = { Kind = "Event", Direction = "ServerToClient", Doc = "하루 사냥 시간(2026-11-12 — server World.huntCapStep): { left = 남은 분, cap = 하루의 분, over = 다 썼다, hunt = 지금 사냥 맵, crossed = 방금 다 썼다 }" },
	MacroWarn = { Kind = "Event", Direction = "ServerToClient", Doc = "매크로 운영 경고(2026-11-09 — server macroGuard.luau Guard.warn): 글 — 화면 위 알림 「운영 경고」 + 채팅 알림 글" },
	TitleGot = { Kind = "Event", Direction = "ServerToClient", Doc = "칭호를 받았다(2026-10-26): { 칭호의 이름표 … } — 화면 위 알림 「칭호 획득」 · 둘째가 true면 잃었다(황금왕이 넘어갔다 — 2026-10-29: 「칭호 이전」)" },
	Reveal = { Kind = "Event", Direction = "ServerToClient", Doc = "보스의 출현 시각(2026-11-05 — server modules/reveal.luau): { at = { [보스] = os.time }, now = 서버의 지금 } — 왼쪽 아래 닉네임 위의 빨간 남은 시간 · 보스 퀘스트 · 문이 그때 열린다" },
	RevealNews = { Kind = "Event", Direction = "ServerToClient", Doc = "보스 출현의 알림(모든 서버가 같은 때 — 2026-11-05): { kind = \"tease\"(남은 때마다 · left · line) | \"open\"(출현 · lv), boss, name } — 화면 위 큰 알림 + 채팅" },
	FirstClear = { Kind = "Event", Direction = "ServerToClient", Doc = "보스의 최초 격파(모든 서버의 모두에게 — 2026-11-05): { boss(이름), n(차례), max(파티 수), names(「A, B, C」), test(Studio의 시험) } — 화면 위 큰 알림 + 채팅 알림 글" },
	RideDrop = { Kind = "Event", Direction = "ServerToClient", Doc = "보스의 탈것이 나왔다(모든 서버의 모두에게 — 2026-12-30 S910): { boss(이름), name(얻은 사람), ride(탈것의 이름표) } — 화면 위 큰 알림 + 채팅" },
	FirstMax = { Kind = "Event", Direction = "ServerToClient", Doc = "만렙 최초 달성(모든 서버의 모두에게 — 2026-10-24): { name, class, level, rank? } — 화면 위 큰 알림 「축하」 · rank = Lv.200에 오른 차례(2026-11-11 — 셋까지) + 채팅 알림 글 · 명예의 전당을 바로 다시 받는다" },
	TradeAsk = { Kind = "Event", Direction = "ServerToClient", Doc = "1대1 교환 신청 { from(번호), name, level } — 사라졌으면 from = false(2026-12-24 S853)" },
	TradeView = { Kind = "Event", Direction = "ServerToClient", Doc = "1대1 교환의 창 { rev, lock(확정할 수 있을 때까지 초), run(바꾸는 중), with { id, name, level }, me · you { items { row, id? }, m, ok } } · 끝났다 { closed = true, done?, why? } · 까닭만 { note }(2026-12-24 S853)" },
	MoonFill = { Kind = "Event", Direction = "ServerToClient", Doc = "달돈 마켓에 걸어 둔 내 주문이 이루어졌다 { s(b · s), q(묶음) } · 들어왔을 때 받을 것이 있다 { ready = true } — 획득 알림 한 줄(2026-12-23 S847)" },
	Sold = { Kind = "Event", Direction = "ServerToClient", Doc = "경매장에 올린 내 물건이 팔렸다 { name(물건 이름), n(팔린 수) } — 획득 알림 한 줄 · 「경매」 단추의 점(2026-10-18)" },
	BoxView = { Kind = "Event", Direction = "ServerToClient", Doc = "보상의 방의 상자 { boss, mode, opened, left(남은 초), x · y(상자의 바닥 가운데) } — 2026-10-28 sim/weekly.luau의 boxView" },
	Fly = { Kind = "Event", Direction = "ServerToClient", Doc = "잠수 방지 날파리가 나에게 날아온다 — 화면 위 가운데에 알림(인자 없음 · 2026-10-28 design/afk.js)" },
	Gim = { Kind = "Event", Direction = "ServerToClient", Doc = "보스 기믹의 일(2026-10-28 불씨 도둑 두목 — sim/thiefgim.luau): { k = throw · boom · bat · backhit · stagger · recover · jar · jars · ember · emberGone · refill · filled · smoke · pop · clear · drop · hook · hookEnd · steal · bigjar, … } — 방의 모두에게 · 화면 client/lune/thiefView.luau · 쌍둥이 수문장(2026-11-14 — sim/twingim.luau): alone · revive · twinclear → client/lune/twinView.luau · 잠든 첫 용(2026-11-14 — sim/sealgim.luau): wait · moon · moonhit · open · seal · sealed · fail · pulse · beam · burn · drink · choke · gorge · pulseOff(2026-11-27 검은 맥박) → client/lune/sealView.luau" },
	Pull = { Kind = "Event", Direction = "ServerToClient", Doc = "갈고리에 걸려 끌려왔다: x(두목 앞의 자리 — 2026-10-28 불씨 도둑 두목의 낚아채기) — 내 몸을 그 자리로 옮기고 하던 기술을 거둔다" },
	Elite = { Kind = "Event", Direction = "ServerToClient", Doc = "사냥터 정예가 나옴 { room(그 맵), mob(졸개 번호), kind, x · y(나온 자리 — 그 자리에 분홍 기운이 솟는다 · 높이 — 그 자리로 옮겨 그린다) } — 화면 위 가운데에 알림(2026-10-18)" },
	Burst = { Kind = "Event", Direction = "ServerToClient", Doc = "폭탄병이 터짐 { mob, x, y }" },
	Sums = { Kind = "Event", Direction = "ServerToClient", Doc = "리퍼의 소환수(2026-12-01): 누구, { [스킬] = 남은 초 } — 그 사람의 소환수를 이 표에 맞춘다(없는 것은 세우고 · 표에 없는 것은 거둔다)" },
	Placed = { Kind = "Event", Direction = "ServerToClient", Doc = "방을 새로 그린 나에게: 다른 사람이 놓아 둔 오래 남는 것(치유의 샘 · 달의 요람 · 달의 성역 · 수정 수호령 · 저승문) — 누구, 스킬, x, y, 보는 쪽, 남은 초(2026-12-27 S871 world.luau World.sendPlaced · 화면 roomLink)" },
	Crystal = { Kind = "Event", Direction = "ServerToClient", Doc = "무니의 달 수정 { add = { { id, owner, x, y, life } … }, gone = { id … } }" },
	Dodge = { Kind = "Event", Direction = "ServerToClient", Doc = "내가 피했다(리븐의 날랜 몸)" },
	Rekindle = { Kind = "Event", Direction = "ServerToClient", Doc = "재점화(살라맨더)가 쓰러질 피해를 버텼다: 영웅 번호, x, y — 방의 모두가 그 자리에 분홍 불기둥(pixelfx 그림 pfx_sl_rekindle)을 본다 · 나면 흔들림 · 반전 · 글(2026-11-03)" },
	RideDash = { Kind = "Event", Direction = "ClientToServer", Args = { t.number, t.number, t.number }, RateLimit = { PerSecond = 3, Burst = 4 }, Doc = "탄 채 대쉬를 썼다(2026-11-03 — 대쉬가 있는 탈것 · ride.generated의 dash): x, y, dir — 서버가 같은 방 사람들에게 RideDashed로 알린다(움직임은 Move가 나른다 — 이동 몫 안)" },
	RideDashed = { Kind = "Event", Direction = "ServerToClient", Doc = "같은 방의 누가 탄 채 대쉬를 썼다: 영웅 번호, x, y, dir — 그 사람이 내달리는 동안 탈것 · 탄 영웅의 잔상(그 직업의 색 · 2026-11-03)" },
	Return = { Kind = "Event", Direction = "ClientToServer", Args = {}, RateLimit = { PerSecond = 1, Burst = 3 }, Doc = "쓰러진 뒤 마을로 돌아간다(「마을로 돌아갈까요?」 상자의 단추) — 쓰러지고 조금 지난 뒤부터 받는다" },
	Raise = { Kind = "Event", Direction = "ServerToClient", Doc = "소생을 받아 그 자리에서 일어났다 { hp }" },
	BotLog = { Kind = "Event", Direction = "ServerToClient", Doc = "디버그 AI(Studio에서만 — LuneBot · server/lune/modules/botWatch.luau): 서버에서 본 이상한 것 — 갈래(\"error\" 오류 · \"warp\" 자리 보고를 받지 않고 되돌림), 글(2026-12-13 S744)" },
	Warp = { Kind = "Event", Direction = "ServerToClient", Doc = "서버가 내 자리를 바로잡는다: x, y — 너무 멀리 간 자리 보고를 받지 않았을 때(그대로 두면 서버가 아는 자리와 영영 어긋난다)" },
	Healed = { Kind = "Event", Direction = "ServerToClient", Doc = "체력을 되찾았다: 양(누군가의 회복 스킬 — 무니의 달빛 치유)" },
	Cool = { Kind = "Event", Direction = "ServerToClient", Doc = "스킬의 다시 쓰기가 바뀌었다: 스킬, 남은 초(0 = 바로 다시 쓴다 — 리븐의 종결이 적을 쓰러뜨렸다)" },
	Revive = { Kind = "Event", Direction = "ServerToClient", Doc = "쓰러졌다가 마을에서 일어남 { scene, x, y, room }" },
}

return packets
