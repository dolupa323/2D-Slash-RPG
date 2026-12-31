-- 관리 창 — 관리자(게임의 주인)에게만 보이는 시험용 창. 「메뉴」 안의 「관리」로 연다.
--  사용자 2026-10-11: "저만 쓸수있는 어드민용 탭 만들어주세요 다른 유저들에게는 보이지않고, 어드민만 보이는 어드민관리탭 … 경험치 배율증가, 레벨 조정, 아이템발급 등등
--   여러 테스트용 편의 기능 … 누군가 해킹같은거해서 사용도 못해야하고 오직 어드민만 사용할수있어야합니다."
--  이 창은 단추를 누르면 서버에 「Admin」 패킷으로 부탁만 한다. 들어줄지는 서버가 보낸 사람의 계정 번호로 정한다(server/lune/modules/admin.luau) —
--   관리자가 아닌 사람이 이 창을 억지로 띄워 단추를 눌러도 서버는 아무 일도 하지 않는다. 그래서 창을 감추는 것(메뉴에 「관리」가 안 보인다)은 보기 좋으라고 하는 것이다.
--  탭 넷: 성장(경험치 배율 · 레벨 · 차수 · 스킬과 능력치 · 퀘스트) · 아이템(달돈 · 달가루 · 장비 한 벌 · 소비와 기타 아이템 · 경매장의 시험 물건) · 이동(맵을 골라 옮겨 간다) · 전투(체력 · 무적 · 피해 배율)
--  아래 줄에 서버의 대답이 뜬다(「Lv.30 · 1차」 · 「없는 단계다」).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local SCENES = require(lune.data["scenes.generated"])
local WORLDMAP = require(lune.data["worldmap.generated"])
local ITEMS = require(lune.data["items.generated"])
local N = require(lune.config.numbers)
local Lang = require(lune.lang)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local MACRO = require(lune.data["macro.generated"]) -- 매크로 탭의 등급 이름 · 문턱(2026-11-09)
local MACRO_QUIZ = not (MACRO.auto and MACRO.auto.quiz == false) -- 매크로 확인 문제가 켜져 있나(2026-12-01 밤 S571 — 꺼져 있으면 「보내기」를 숨긴다)
local ViewOpts = require(script.Parent.Parent.viewOpts)
local CLASSES = require(lune.data["classes.generated"]) -- 「DPS」 탭의 직업 이름(2026-11-25)
local All = require(lune.sim.cosAll) -- 「캐시」 탭의 물건들(탈것 · 펫 · 의자 … — 2027-01-01 S934)
local ItemCell = require(script.Parent.itemCell) -- (그 물건의 아이콘 이름)

local C = Ui.COLOR

local AdminWindow = {}
AdminWindow.LANG_W = 60 -- 아래 줄 오른쪽의 언어 단추(2026-10-27)

-- 주간 보스의 짧은 이름(한 줄에 많이 들게 — 「성장 → 보스전」 줄 · 「보스」 탭의 보스 고르기). 없는 보스는 자료의 이름 그대로
AdminWindow.BOSS_SHORT = { shadowarcher = "사수", fallenknight = "부단장", thiefboss = "두목", lavagiant = "용암", sluicekeeper = "수문", bellringer = "종지기", olddragon = "세머리",
	firstdragon = "잔재", blackclaw = "발톱", blacktail = "꼬리", sandwhale = "고래", sandcolossus = "거상", blackhorn = "뿔", blackwing = "날개" } -- 없는 보스는 전체 이름(새 보스도 단추는 생긴다). 짧은 이름은 번역이 있어야 한다(S725 「날개」 추가 — 「바람」은 사람 이름 Baram으로 옮겨져 있다)
-- 주간 보스마다 단추 하나 { id, text, w } — 보스 자료(city weekly.bosses)를 그대로 돈다(노말 입장 레벨 차례).
--  2026-12-12 사용자 "지금 그 바람쪽 보스 들어갈수가없는데? 관리탭에도없고?": S719에 「풀려난 검은 날개」를 지으며 손으로 적은 이 줄에 넣지 않았다(S611 발톱 · 꼬리와 같은 실수) →
--  이제 손으로 적지 않는다: 새 보스는 자료에 들어가는 순간 단추가 생긴다(시험 266이 본다)
function AdminWindow.bossPicks(): { { id: string, text: string, w: number } }
	local Weekly = require(lune.sim.weekly)
	local list = {}
	for i, b in Weekly.DATA.bosses do
		table.insert(list, { b = b, i = i })
	end
	table.sort(list, function(x, y)
		local a, c = x.b.normal and x.b.normal.need or 0, y.b.normal and y.b.normal.need or 0
		if a ~= c then
			return a < c
		end
		return x.i < y.i
	end)
	local out = {}
	for _, e in list do
		local text = AdminWindow.BOSS_SHORT[e.b.id] or e.b.name
		table.insert(out, { id = e.b.id, text = text, w = math.max(32, 16 + 12 * (utf8.len(text) or #text)) })
	end
	return out
end

-- 언어 단추의 글 = 누르면 바뀔 말(지금 한국어면 「English」 · 영문이면 「한국어」 — 「한국어」는 영문으로 바꾸지 않는다: Lang.KEEP)
function AdminWindow.langLabel(): string
	return if Lang.code ~= "ko" then "한국어" else "English" -- (스페인어 · 태국어 화면에서도 「한국어」 — 2026-12-06)
end

-- 한국어 ↔ English(사용자 2026-10-27: "관리탭에서 영문, 한글 바꿀수있게"): 게임 설정 창의 「언어」와 같은 값을 바꾸고 계정에 저장한다
function AdminWindow.switchLang(ctx)
	ViewOpts.lang = if Lang.code ~= "ko" then "ko" else "en"
	ViewOpts.applyLang()
	if ctx.saveSound then
		ctx.saveSound()
	end
end
AdminWindow.W, AdminWindow.H = 480, 360 -- (356 x 300 → 480 x 360 — 2026-11-09 매크로 탭의 계정 기록 · 폰 화면 틀 768 x 432에 들어가는 만큼)
AdminWindow.TABS = { { id = "grow", name = "성장" }, { id = "item", name = "아이템" }, { id = "cos", name = "캐시" }, { id = "bgear", name = "장비" }, { id = "move", name = "이동" }, { id = "fight", name = "전투" }, { id = "acct", name = "계정" }, { id = "macro", name = "매크로" }, { id = "ban", name = "정지" }, { id = "event", name = "이벤트" }, { id = "comp", name = "뽑기 보상" }, { id = "dps", name = "DPS" }, { id = "boss", name = "보스 DPS" } } -- 뽑기 보상 = 뽑기 겹침 보상 보내기(2026-11-10) · 계정 = 쿠폰 기록 지우기(2026-10-21) · 매크로 = 매크로 확인(2026-10-23) · 정지 = 닉네임으로 영구 정지(2026-10-26) · 이벤트 = 기간 이벤트의 사탕 지급(2026-10-29)
AdminWindow.XP = { 1, 2, 5, 10, 50, 100 } -- 경험치 배율(서버가 같은 표로 다시 본다)
AdminWindow.DMG = { 1, 5, 20, 100 } -- 피해 배율
AdminWindow.BOSS_SHOW = { 100, 75, 60, 50, 40 } -- 보스의 그림 크기 미리보기(서 있는 그림의 몇 %)
AdminWindow.LEVELS = { 10, 20, 30, 60, 100, 150 } -- 바로 가는 레벨
AdminWindow.STAGES = { 1, 10, 20, 30, 60, 100, 120, 140 } -- 한 벌을 받는 장비의 단계(120 · 140 — 2026-11-04 사용자 "100레벨장비까지밖에 못받는데?": 게임의 장비는 140단계까지)
AdminWindow.RARE = { 0, 25, 100 } -- 주간 보스의 이름 붙은 장비 확률(%) — 0 = 설계의 값(2026-10-27 사용자 "나는 이런 희귀아이템 확률조절해서 테스트할수있게해줘")
AdminWindow.rare = 1 -- 지금 고른 것(RARE의 차례 — 서버의 세션에만 걸린다: 다시 들어오면 설계의 값)
AdminWindow.GREET_SURE = 6 -- 이벤트 탭 「0시 인사 모두에게」: 이 초 안에 한 번 더 눌러야 나간다
AdminWindow.CANDY_ME = { 100, 1000, 5000 } -- 이벤트 탭: 나에게 주는 사탕의 수
AdminWindow.CANDY_TO = { 10, 100, 1000 } -- 이벤트 탭: 닉네임에게 주는 사탕의 수(서버가 다시 본다 — 한 번에 9,999까지)
AdminWindow.FIX_N = { 1, 2, 3, 5, 10 } -- 보상 탭: 한 번에 보내는 겹침 보상의 횟수(서버가 다시 본다 — 1~99)
AdminWindow.fix = { name = "", box = 1, look = nil } -- 보상 탭: 적은 닉네임 · 고른 상자(차례) · 조회한 것 { head, lines }
AdminWindow.LINES = 5 -- 이동 탭의 한 쪽 = 다섯 줄(한 줄에 맵 셋 — 영문의 긴 이름이면 둘)
-- 탭 사이(2026-12-14 S754 「장비」 탭을 더하며): 16점 — 탭 줄이 창 폭을 넘으면 12점까지 줄인다(Ui.TAB_PAD.side 6 x 2 = 눌리는 영역이 이웃 탭과 겹치지 않는 가장 작은 값)
AdminWindow.TAB_GAP = { max = 16, min = 12 }
function AdminWindow.tabGap(sum: number, n: number, w: number): number
	if n <= 1 then
		return AdminWindow.TAB_GAP.max
	end
	return math.clamp(math.floor((w - sum) / (n - 1)), AdminWindow.TAB_GAP.min, AdminWindow.TAB_GAP.max)
end

-- 「장비」 탭(2026-12-14 S754 — 사용자 "그리고 관리자탭에 왜 신장비들지급탭없냐"): 보스 주화 세트 장비 · 보스 장신구를 바로 받는다.
--  손으로 적지 않는다 — 아이템 자료(items.generated의 GEARSETS · UNIQUES)를 그대로 돈다: 새 세트 · 새 보스 장신구는 자료에 들어가는 순간 단추가 생긴다(시험 30이 본다)
local function isGearSlot(slot: any): boolean
	return table.find(ITEMS.GEAR, slot) ~= nil
end
-- 보스 세트(무기 · 방어구 부위의 이름 붙은 장비가 있는 세트 — 화심 · 흑빙 · 흑풍 · 홍엽 …): { id, name, stage } — 세트 자료의 차례
function AdminWindow.gearSets(): { { id: string, name: string, stage: number } }
	local out = {}
	for _, gs in ITEMS.GEARSETS or {} do
		for _, u in ITEMS.UNIQUES or {} do
			if u.set == gs.id and isGearSlot(u.slot) then
				table.insert(out, { id = gs.id, name = gs.name, stage = u.stage })
				break
			end
		end
	end
	return out
end
-- 보스 장신구(무기 · 방어구가 아닌 이름 붙은 장비 — 흑수정 마안 · 서리 발톱 훈장 …): { id, name } — 자료의 차례
function AdminWindow.accs(): { { id: string, name: string } }
	local out = {}
	for _, u in ITEMS.UNIQUES or {} do
		if not isGearSlot(u.slot) then
			table.insert(out, { id = u.id, name = u.name })
		end
	end
	return out
end
-- 부위의 이름(무기 · 모자 · 옷 · 장갑 · 신발 — 아이템 자료의 SLOTS)
function AdminWindow.slotName(slot: string): string
	for _, s in ITEMS.SLOTS do
		if s.id == slot then
			return s.name
		end
	end
	return slot
end
AdminWindow.ACC_LINES = 3 -- 「장비」 탭의 보스 장신구: 한 쪽 = 세 줄(한 줄에 셋 — 영문의 긴 이름이면 둘)
-- 「DPS」 탭의 칸(2026-11-25): { 왼쪽 끝, 폭 } — 첫 칸(직업)만 왼쪽 맞춤 · 나머지는 오른쪽 맞춤. 요약 여섯 칸 · 기록 일곱 칸(창의 폭 480 안)
AdminWindow.DPS_COL = { { 0, 70 }, { 70, 60 }, { 130, 90 }, { 220, 90 }, { 310, 90 }, { 400, 80 } }
AdminWindow.DPS_COL2 = { { 0, 40 }, { 40, 80 }, { 120, 60 }, { 180, 70 }, { 250, 50 }, { 300, 100 }, { 400, 80 } }
-- 「보스 DPS」 탭의 칸(2026-11-29 — 레이드 보스 기록 · shared sim/bossLog.luau): 요약 일곱 칸(직업 · 기록 수 · 격파(그 자리에 있던 캐릭터 수) · 평균 · 최고 DPS · 평균 전투력 · 가장 큰 스킬의 몫) ·
--  직업의 줄 아홉 칸(Lv · 전투력 · 무기★ · 방어구★ · 각성 · 인원 · 시간 · DPS · 전투력당). 폭은 영문(Little Reaper · AWAKENING …)이 들어가게
AdminWindow.BOSS_SUM = { { 0, 68 }, { 68, 44 }, { 112, 36 }, { 148, 62 }, { 210, 62 }, { 272, 60 }, { 332, 148 } }
AdminWindow.BOSS_COL = { { 0, 28 }, { 28, 56 }, { 84, 52 }, { 136, 48 }, { 184, 56 }, { 240, 36 }, { 276, 40 }, { 316, 84 }, { 400, 80 } }
AdminWindow.MODE_NAME = { normal = "노말", hard = "하드" }
-- 「DPS」 탭의 「인구」 · 「레벨 시간」 표의 칸(2026-11-29 — shared sim/statLog.luau): 직업 · 레벨 구간 여섯 · 합(전체)
AdminWindow.STAT_COL = { { 0, 68 }, { 68, 58 }, { 126, 58 }, { 184, 58 }, { 242, 58 }, { 300, 58 }, { 358, 58 }, { 416, 64 } }
-- 고른 주의 이름(2026-12-04 S614): 0 이번 주 · 1 지난주 · n 「n주 전」 · -1 모든 주
function AdminWindow.weekName(back: number): string
	return if back == -1 then "모든 주" elseif back == 0 then "이번 주" elseif back == 1 then "지난주" else ("%d주 전"):format(back)
end
-- 주를 고르는 단추 넷(2026-12-04 S614 — 사용자 "보스 dps 무슨 지난주랑 이번주밖에 못봐? 이거 수집해야하는 데이터라고 계속 모아야 밸런스패치를하지"):
--  전에는 「이번 주」 · 「지난주」 둘뿐 → 「<」 한 주 앞(기록을 모으기 시작한 주 = 서버가 보낸 maxBack까지) · 가운데 = 고른 주의 이름(누르면 이번 주로) ·
--  「>」 한 주 뒤(이번 주까지) · 「모든 주」(모은 주를 모두 합친다). 모든 주에서 「<」 = 지난주 · 「>」 = 이번 주. idp = 단추 이름의 앞(dpsWeek · bossWeek)
function AdminWindow.weekButtons(idp: string, back: number, maxBack: number?, onWeek: (number) -> ())
	local far = math.max(0, tonumber(maxBack) or 1)
	local older = if back == -1 then math.min(1, far) else math.min(back + 1, far)
	local newer = if back == -1 then 0 else math.max(back - 1, 0)
	return {
		{ text = "<", id = idp .. "Older", w = 22, on = function() onWeek(older) end },
		{ text = AdminWindow.weekName(if back == -1 then 0 else back), id = idp .. "Pick", w = 56, main = back >= 0, on = function() onWeek(0) end },
		{ text = ">", id = idp .. "Newer", w = 22, on = function() onWeek(newer) end },
		{ text = "모든 주", id = idp .. "All", w = 52, main = back == -1, on = function() onWeek(-1) end },
	}
end
-- 「DPS」 탭 첫 줄의 단추: 주 넷(AdminWindow.weekButtons) · 보기 셋(길드 보스 · 인구 · 레벨 시간). onWeek(주) · onView(보기)
function AdminWindow.dpsViews(back: number, current: string, onWeek: (number) -> (), onView: (string) -> (), maxBack: number?)
	local list = AdminWindow.weekButtons("dpsWeek", back, maxBack, onWeek)
	for _, v in { { "guild", "길드 보스" }, { "act", "인구" }, { "lvt", "레벨 시간" } } do
		table.insert(list, { text = v[2], id = "dpsView_" .. v[1], w = 40, main = current == v[1], on = function() onView(v[1]) end })
	end
	return list
end
-- 쓰러뜨린 것의 이름(「보스 DPS」 요약의 「쓰러짐이 많은 패턴」 — 서버 sim/room.luau Room.causeOf): 패턴의 이름표 → 그 보스의 패턴 이름 · "boss" 몸 · "gim:" 기믹 · "add:" 부른 졸개
function AdminWindow.causeName(bossId: string, cause: string): string
	local COMBAT = require(lune.data["combat.generated"])
	if cause == "boss" then
		return "보스의 몸"
	end
	local kind = string.match(cause, "^gim:(.+)$") or string.match(cause, "^add:(.+)$")
	if kind then
		local def = COMBAT.mobs[kind]
		return if def and def.name then def.name else (if string.sub(cause, 1, 4) == "gim:" then "기믹" else kind)
	end
	local def = COMBAT.mobs[bossId]
	for _, pat in (def and def.story and def.story.patterns) or {} do
		if pat.id == cause then
			return pat.name or cause
		end
	end
	return cause
end

-- 스킬의 이름(보스 DPS 탭의 스킬 몫): 기술 밖의 타("etc" — 시간 차를 둔 분신 · 독 같은 것) = 「그 밖」
function AdminWindow.skillName(id: any): string
	if id == "etc" then
		return "그 밖"
	end
	return AdminWindow.actName("s:" .. tostring(id))
end

-- 매크로 기록의 행동 이름(2026-11-09 — sim/macro.luau Macro.act의 kind): "s:<스킬>" = 스킬의 이름 · pick 줍기 · potion 물약 · hop 문
local ACT_NAME = nil
function AdminWindow.actName(kind: string): string
	if not ACT_NAME then
		ACT_NAME = { pick = "줍기", potion = "물약", hop = "문" }
		local CL = require(lune.data["classes.generated"])
		for _, c in CL.classes do
			for _, t in c.tiers or {} do
				for _, sk in t.skills or {} do
					ACT_NAME["s:" .. sk.id] = sk.name
				end
			end
		end
	end
	return ACT_NAME[kind] or string.gsub(kind, "^s:", "")
end
-- 장면의 이름(없으면 이름표 그대로)
function AdminWindow.mapName(key: any): string
	local sc = typeof(key) == "string" and SCENES.scenes[key]
	return if sc and sc.name then sc.name else tostring(key or "-")
end
function AdminWindow.size(): (number, number)
	return AdminWindow.W, AdminWindow.H
end

-- 맵의 묶음(이동 탭): 지역마다의 장면들 — 월드맵의 지역 차례, 그 밖(실내 · 숨은 방)은 「그 밖」
function AdminWindow.places()
	local groups, seen = {}, {}
	for _, rid in WORLDMAP.order do
		local region = WORLDMAP.regions[rid]
		local list = {}
		for _, n in region.nodes do
			for _, key in n.scenes do
				if SCENES.scenes[key] and not seen[key] then
					seen[key] = true
					table.insert(list, { key = key, name = SCENES.scenes[key].name })
				end
			end
		end
		table.insert(groups, { id = rid, name = region.name, list = list })
	end
	local rest = {}
	for key, sc in SCENES.scenes do
		if not seen[key] then
			table.insert(rest, { key = key, name = sc.name })
		end
	end
	table.sort(rest, function(a, b)
		return a.key < b.key
	end)
	table.insert(groups, { id = "etc", name = "그 밖", list = rest })
	return groups
end

-- 받을 수 있는 소비 · 기타 아이템(퀘스트의 물건은 뺀다 — 그것은 「퀘스트의 할 일 채우기」로)
function AdminWindow.goods()
	local out = {}
	for _, g in ITEMS.GOODS do
		if not g.quest then
			table.insert(out, { id = g.id, name = g.short or g.name, n = if g.kind == "potion" then 50 elseif g.kind == "scroll" then 10 else 50 })
		end
	end
	return out
end

-- 「캐시」 탭의 칸 하나(그림 · 이름 · 지금 상태): 한 줄에 셋 — 이름이 두 줄에도 들어가지 않는 말이면 둘
AdminWindow.COS_GAP = 4
AdminWindow.BOX_N = { 1, 10 } -- 상자를 한 번에 몇 개

function AdminWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local cosKind, cosTake, boxN = "mount", false, 1 -- 「캐시」 탭(S934): 고른 갈래 · 「빼기」를 켰나 · 상자의 수
	local cosScroll: ScrollingFrame? = nil -- 지금 그려진 목록(다시 그려도 보던 자리로)
	local cosShown = "" -- 그 목록의 갈래
	local tab = "grow"
	local page: Frame? = nil
	local alive = true
	local quality, star = 3, 0 -- 받을 장비의 성능(1 낡은 ~ 5 빼어난) · 별
	local placeGroup, placePage = 1, 1
	local goodsPage = 1
	local gearMode, gemLv = "boss", 1 -- 「장비」 탭의 「보스 장비 | 룬」(2026-12-21 S813 — 탭을 하나 더 두면 영어 탭 줄이 창 폭을 넘는다) · 받을 룬의 레벨
	local gearSet, accPage = 1, 1 -- 「장비」 탭(S754): 고른 보스 세트(gearSets의 차례) · 보스 장신구의 쪽
	local macroGot = nil -- 매크로 탭: 서버가 보낸 이 서버의 사람들 · 최근 일(탭을 열 때 · 「이 서버」)
	local macroMode, macroName, macroRec, macroTop = "list", "", nil, nil -- 매크로 탭(2026-11-09): "list" 이 서버 · "top" 위험 순위 · "rec" 한 계정의 기록 · 적은 닉네임
	local macroAll, macroAllPage = nil, 1 -- 매크로 탭 「접속자」(2026-11-12): 모든 서버의 접속자(점수 높은 차례) · 쪽
	local macroAllInfo = {} :: any -- 이 서버의 판 pv · 사냥 시간 제한 hc · 가장 새 판 top(2026-11-13)
	local macroTopPage = 1 -- 매크로 탭 「모든 계정」의 쪽(2026-11-12)
	local macroTopInfo = { pages = 1, total = 0, more = false } -- 서버가 쪽마다 보낸다(2026-11-13 — 모든 계정: 쪽마다 서버에 묻는다)
	local macroRecTab = "day" -- 한 계정의 기록의 아래 칸: "day" 날마다 · "hand" 손의 기록 · "ep" 구간 · 경고(2026-11-16)
	local banName, banGot = "", nil -- 정지 탭: 적은 닉네임 · 서버가 찾아 준 그 사람(계정 번호 · 로블록스 이름)
	local gmGuild, gmNick, gmMsg = "", "", nil -- 정지 탭 아래 「길드장 옮기기」(2026-12-06 S657): 길드 이름 · 길드장이 될 캐릭터의 닉네임 · 서버의 답 { ok, msg }
	-- 「DPS」 탭(2026-11-25): 서버가 보낸 것 { back, class, sum, rows, pages, page } · 물어 본 적이 있는가(탭을 처음 열 때 한 번 묻는다)
	local dpsGot, dpsAsked = nil :: any, false
	-- 「보스 DPS」 탭(2026-11-29): 서버가 보낸 것 { back, boss, mode, class, run, sum, top, rows, pages, page, sk } · 물어 본 적이 있는가
	local bossGot, bossAsked = nil :: any, false
	-- 「DPS」 탭의 보기(2026-11-29 — 밸런스 근거): "guild" 길드 보스 DPS · "act" 이번 주에 논 캐릭터 · "lvt" 레벨 하나에 걸린 시간. statGot = 서버가 보낸 것 { back, view, rows }
	local dpsView = "guild"
	local statGot = nil :: any
	local greetAt = -math.huge -- 이벤트 탭 「0시 인사 모두에게」를 처음 누른 때(창을 닫으면 처음부터)
	local candyName, eventPick = "", 1 -- 이벤트 탭: 받을 사람의 닉네임 · 고른 이벤트
	local tabs = {}
	-- 탭 줄: 언어를 바꾸면 이름의 폭이 달라져 다시 놓는다
	local function layTabs()
		for _, item in tabs do
			if item.frame then
				item.frame:Destroy()
			end
		end
		table.clear(tabs)
		local tx = 0
		local sum = 0
		for _, t in AdminWindow.TABS do
			sum += Ui.measure(t.name)
		end
		local gap = AdminWindow.tabGap(sum, #AdminWindow.TABS, w) -- (넘치면 사이를 줄인다 — S754)
		for _, t in AdminWindow.TABS do
			local item
			item = Ui.tab(body, t.name, tx, 0, function()
				tab = t.id
				view.draw()
			end)
			if item.frame then
				item.frame.Name = "Tab_" .. t.id -- 탭마다 이름(Play에서 가려 누를 수 있게)
			end
			tabs[t.id] = item
			tx += item.width + gap
		end
	end
	layTabs()
	Ui.line(body, 0, 20, w)
	Ui.line(body, 0, h - 20, w)
	local status = Ui.text(body, "관리자에게만 보이는 창이다", 0, h - 15, w - AdminWindow.LANG_W - 6, { color = C.dim })
	-- 언어 단추(아래 줄 오른쪽 — 어느 탭에서나): 한국어 ↔ English
	local langBtn
	langBtn = Ui.button(body, AdminWindow.langLabel(), w - AdminWindow.LANG_W, h - 18, AdminWindow.LANG_W, function()
		AdminWindow.switchLang(ctx)
		langBtn:setText(AdminWindow.langLabel())
		layTabs()
		view.draw()
	end, { h = 16, font = "small" })
	langBtn.frame.Name = "Do_lang"

	-- 서버에 부탁한다(대답이 오면 아래 줄에 적는다)
	local function ask(what: string, a: any, b: any, c: any, after: ((any) -> ())?) -- after = 대답을 받은 뒤(확성기: 보냈으면 칸을 비운다)
		status:set("…")
		status:color(C.dim)
		task.spawn(function()
			local got = ctx.admin(what, a, b, c)
			if not alive then
				return
			end
			if typeof(got) ~= "table" then
				status:set("서버가 듣지 않았다(관리자가 아니다)")
				status:color(C.red)
			else
				status:set(tostring(got.msg or ""))
				status:color(if got.ok then C.green else C.red)
			end
			if after then
				after(got)
			end
		end)
	end
	-- 「모든 계정」의 n쪽을 서버에 묻는다(2026-11-13 — 쪽마다 · 서버가 순위판을 그 쪽까지 읽는다)
	function view.topPage(n: number)
		ask("macroTop", n, nil, nil, function(got)
			if alive and typeof(got) == "table" and got.ok then
				macroTop, macroMode = got.top or {}, "top"
				macroTopPage = got.page or n
				macroTopInfo = { pages = got.pages or 1, total = got.total or #macroTop, more = got.more == true }
				if tab == "macro" then
					view.draw()
				end
			end
		end)
	end

	-- 「DPS」 탭: 길드 보스 기록을 서버에 묻는다(주 0 이번 주 · n 몇 주 전 · -1 모든 주(S614) · 직업 · 쪽 — 서버 world.luau onAdmin "dps")
	function view.dpsAsk(back: number, class: string?, n: number?)
		dpsAsked = true
		ask("dps", back, class, n, function(got)
			if alive and typeof(got) == "table" and got.ok and typeof(got.dps) == "table" then
				dpsGot = got.dps
				if tab == "dps" then
					view.draw()
				end
			end
		end)
	end
	-- 「DPS」 탭의 「인구」 · 「레벨 시간」: 서버에 묻는다(주 0 · 1 · 보기 — 서버 world.luau onAdmin "stat")
	function view.statAsk(back: number, which: string)
		ask("stat", back, which, nil, function(got)
			if alive and typeof(got) == "table" and got.ok and typeof(got.stat) == "table" then
				statGot = got.stat
				if tab == "dps" then
					view.draw()
				end
			end
		end)
	end
	-- 「보스 DPS」 탭: 레이드 보스 기록을 서버에 묻는다(주 · 보스 · 난이도 · 직업(nil = 요약) · 쪽 — 서버 world.luau onAdmin "boss")
	function view.bossAsk(back: number, boss: string, mode: string, class: string?, n: number?)
		bossAsked = true
		ask("boss", back, ("%s|%s|%s"):format(boss, mode, class or ""), n or 1, function(got)
			if alive and typeof(got) == "table" and got.ok and typeof(got.boss) == "table" then
				bossGot = got.boss
				if tab == "boss" then
					view.draw()
				end
			end
		end)
	end

	-- 한 줄: 왼쪽에 이름, 그 옆에 단추들. 돌려주는 것: 다음 줄의 y
	--  단추는 글이 들어가게 넓히고(영문은 길다 — 2026-10-27), 창의 폭을 넘으면 다음 줄로 넘긴다
	local function row(parent: Frame, y: number, label: string, buttons, bw: number?)
		Ui.text(parent, label, 0, y + 6, 78, { color = C.dim })
		local x = 82
		local width = bw or 40
		for _, b in buttons do
			local bwidth = math.max(b.w or width, Ui.measure(b.text) + 8)
			if x > 82 and x + bwidth > w then
				x, y = 82, y + 26
			end
			Ui.button(parent, b.text, x, y, bwidth, b.on, { h = 22, main = b.main == true }).frame.Name = "Do_" .. (b.id or b.text)
			x += bwidth + 4
		end
		return y + 28
	end

	-- 「캐시」 탭: 지금 쓰는 것인가(화면이 아는 것 — 서버의 사람 목록이 알려 준 나의 모습)
	local WORN = { wskin = "mySkin", horn = "myHorn", dskin = "myDskin", bubble = "myBubble", ntag = "myNtag", chair = "myChair", mount = "myRide" }
	local function worn(kind: string, id: string): boolean
		if kind == "pet" then
			return ctx.myPets ~= nil and table.find(ctx.myPets() or {}, id) ~= nil
		end
		local get = WORN[kind] and ctx[WORN[kind]]
		return get ~= nil and get() == id
	end
	local function cosAsk(kind: string, id: string, how: any)
		ask("cos", kind, id, how, function()
			if tab == "cos" then
				view.draw()
			end
		end)
	end
	-- 「캐시」 탭(2027-01-01 S934 사용자 "이런거 내가 어드민기능으로 바로 획득할수있는기능 붙여 그래야 탈것이랑 이것저것 다 테스트하지"):
	--  갈래를 고르고 물건을 누르면 받아서 바로 쓴다(탈것은 타고 · 펫은 꺼내고 · 의자는 앉고 · 나머지는 장착) · 쓰는 것을 누르면 그만 쓴다 · 「빼기」를 켜고 누르면 뺀다(이 탭에서 받은 것만)
	--  상자는 가방 「소비」 탭에 안 연 채로 들어온다. 아직 내놓지 않은 것이 맨 앞(「미공개」)
	local function drawCos(p: Frame)
		local cash = ctx.cash and ctx.cash()
		if not cash and ctx.cashFetch then
			ctx.cashFetch() -- (가진 것을 아직 모른다 — 받으면 Windows.refresh가 view.refresh를 부른다)
		end
		local x, y = 0, 0
		for _, k in All.KINDS do
			local bw = Ui.measure(k.name) + 12
			if x + bw > w then
				x, y = 0, y + 23
			end
			Ui.button(p, k.name, x, y, bw, function()
				cosKind = k.id
				view.draw()
			end, { h = 20, font = "small", main = k.id == cosKind }).frame.Name = "Do_cosKind_" .. k.id
			x += bw + 3
		end
		y += 27
		local kind = All.kind(cosKind)
		local list = All.list(cosKind)
		local own, have = {}, 0
		for _, id in (cash and kind.field and cash[kind.field]) or {} do
			own[id] = true
		end
		for _, q in list do
			if own[q.id] then
				have += 1
			end
		end
		if cosKind == "box" then
			local ns = {}
			for _, n in AdminWindow.BOX_N do
				table.insert(ns, { text = Format.fill("{n}개", { n = n }), id = "cosN" .. n, main = boxN == n, on = function()
					boxN = n
					view.draw()
				end })
			end
			y = row(p, y, "한 번에", ns)
			Ui.text(p, "누르면 가방 「소비」 탭에 들어온다 — 거기서 연다.", 0, y - 2, w, { color = C.off })
		else
			y = row(p, y, ("%d / %d"):format(have, #list), {
				{ text = "모두 받기", id = "cosAll", w = 70, on = function() cosAsk(cosKind, "*", "give") end },
				{ text = "빼기", id = "cosTake", w = 48, main = cosTake, on = function()
					cosTake = not cosTake
					view.draw()
				end },
				{ text = "받은 것 모두 빼기", id = "cosClear", w = 104, on = function() cosAsk(cosKind, "*", "take") end },
			})
			Ui.text(p, if cosTake then "누르면 뺀다 — 이 탭에서 받은 것만 빠진다." else "누르면 받아서 바로 쓴다 · 쓰는 것을 누르면 그만 쓴다.", 0, y - 2, w, { color = if cosTake then C.gold else C.off })
		end
		y += 14
		local S = ItemCell.size()
		local gap = AdminWindow.COS_GAP
		local inner = w - 6 -- (오른쪽의 스크롤 막대)
		local cols = 3
		for _, q in list do
			if Ui.measure(q.name) > (math.floor((inner - gap * 2) / 3) - S - 8) * 2 - 12 then
				cols = 2
				break
			end
		end
		local cw = math.floor((inner - gap * (cols - 1)) / cols)
		local sc = Ui.scroll(p, 0, y, w, h - 52 - y, math.ceil(#list / cols) * (S + gap) - gap)
		cosScroll, cosShown = sc, cosKind
		for i, q in list do
			local g = Ui.group(sc, ((i - 1) % cols) * (cw + gap), math.floor((i - 1) / cols) * (S + gap), cw, S, "Do_cos_" .. q.id)
			local on = worn(cosKind, q.id)
			local slot = Ui.slot(g, 0, 0, S)
			slot:setOn(on)
			local icon = Ui.worldIcon(slot.frame, ItemCell.icon(if cosKind == "box" then { item = q.id } else { ride = q.id, kind = cosKind }), 0, 0, S)
			if cosKind ~= "box" and not own[q.id] then
				icon.ImageTransparency = 0.2 -- 아직 없는 것은 조금 연하게
			end
			local tw = cw - S - 6
			local long = Ui.measure(q.name) > tw
			local top = math.floor((S - (if long then 38 else 26)) / 2)
			Ui.text(g, q.name, S + 6, top, tw, { lines = 2, color = if on then C.accent elseif own[q.id] or cosKind == "box" then C.text else C.dim })
			local state = if on then kind.worn elseif own[q.id] then "가짐" elseif cosKind == "box" then "" else "없음"
			local sy = top + (if long then 26 else 14)
			if q.held then
				Ui.text(g, "미공개", S + 6, sy, tw, { color = C.gold })
				Ui.text(g, state, S + 6 + Ui.measure("미공개") + 6, sy, math.max(10, tw - Ui.measure("미공개") - 6), { color = if on then C.accent else C.off })
			else
				Ui.text(g, state, S + 6, sy, tw, { color = if on then C.accent else C.off })
			end
			Ui.onTap(Ui.hit(g), function()
				if cosKind == "box" then
					cosAsk("box", q.id, boxN)
				else
					cosAsk(cosKind, q.id, if cosTake then "take" elseif worn(cosKind, q.id) then "stop" else "use")
				end
			end)
		end
	end

	function view.draw()
		local keep = if cosScroll and cosShown == cosKind and tab == "cos" then cosScroll.CanvasPosition.Y else 0 -- (「캐시」 탭: 다시 그려도 보던 자리)
		cosScroll = nil
		if page then
			page:Destroy()
		end
		for id, t in tabs do
			t:setOn(id == tab)
		end
		local p = Ui.group(body, 0, 28, w, h - 52, "Page")
		page = p
		local me = ctx.me()
		local on = (me and me.admin) or { xp = 1, dmg = 1, god = false }
		local level = if me then me.level else 1
		local y = 0
		if tab == "grow" then
			local xs = {}
			for _, v in AdminWindow.XP do
				table.insert(xs, { text = "x" .. v, id = "xp" .. v, main = on.xp == v, on = function() ask("xp", v) end })
			end
			y = row(p, y, "경험치 배율", xs)
			y = row(p, y, ("레벨(지금 %d)"):format(level), {
				{ text = "-10", id = "lvm10", on = function() ask("level", math.max(1, level - 10)) end },
				{ text = "-1", id = "lvm1", on = function() ask("level", math.max(1, level - 1)) end },
				{ text = "+1", id = "lvp1", on = function() ask("level", math.min(N.LEVEL_CAP, level + 1)) end },
				{ text = "+10", id = "lvp10", on = function() ask("level", math.min(N.LEVEL_CAP, level + 10)) end },
			})
			local ls = {}
			for _, v in AdminWindow.LEVELS do
				table.insert(ls, { text = tostring(v), id = "lv" .. v, main = level == v, on = function() ask("level", v) end })
			end
			y = row(p, y, "레벨로 바로", ls)
			local js = {}
			for j = 1, 4 do
				table.insert(js, { text = j .. "차", id = "job" .. j, main = me ~= nil and me.job == j, on = function() ask("job", j) end })
			end
			y = row(p, y, "차수", js)
			y = row(p, y, "스킬", {
				{ text = "모두 마스터", id = "skmax", w = 86, on = function() ask("skills", "max") end },
				{ text = "되돌리기", id = "skreset", w = 70, on = function() ask("skills", "reset") end },
			})
			-- 각성기(2026-11-15 사용자 "각성퀘스트를 어떻게 마친것으로하는데?"): 각성 퀘스트를 끝낸 것으로 · Lv.150보다 낮으면 150 · 4차 · 퀵슬롯의 빈 칸에 놓는다
			y = row(p, y, "각성기", { { text = "퀘스트 끝내고 배우기", id = "awaken", w = 130, on = function() ask("awaken") end } })
			y = row(p, y, "능력치", { { text = "되돌리기", id = "streset", w = 70, on = function() ask("stats", "reset") end } })
			y = row(p, y, "퀘스트", { { text = "하는 중인 것의 할 일 채우기", id = "qfill", w = 170, on = function() ask("quests", "fill") end } })
			-- 스토리 보스 · 사당 지하를 바로 해 볼 때: 그 메인을 받은 것으로 한다(앞의 메인은 끝낸 것으로 · 레벨이 모자라면 올린다) → 「이동」 탭에서 망루 꼭대기로(「불타는 마을」은 마을의 달의 사당으로)
			y = row(p, y, "보스 퀘스트", {
				{ text = "성벽 거인", id = "qboss1", w = 76, on = function() ask("quests", "to", "r1m7") end }, -- 2026-10-15 보스의 새 이름(망루의 부관 → 성벽 거인 · 정찰대장 → 쇠사슬 간수)
				{ text = "쇠사슬 간수", id = "qboss2", w = 88, on = function() ask("quests", "to", "r1m8") end },
				{ text = "불타는 마을", id = "qcellar", w = 86, on = function() ask("quests", "to", "r1m9") end }, -- 사당 지하(달의 사당 안의 포탈로 내려간다 — 2026-10-13)
			})
			-- 문으로 들어가는 보스전(2026-10-27 그림자 사수): 보스 퀘스트를 끝낸 것으로 · 레벨 · 이번 주 기록을 지우고 그 보스의 문 앞으로
			-- (2026-12-12: 단추를 손으로 적지 않고 보스 자료에서 — AdminWindow.bossPicks. 단추의 이름표 wk_<보스> · 줄이 넘으면 다음 줄로: row)
			do
				local picks = {}
				for _, bp in AdminWindow.bossPicks() do
					table.insert(picks, { text = bp.text, id = "wk_" .. bp.id, w = bp.w, on = function() ask("week", bp.id) end })
				end
				y = row(p, y, "보스전", picks)
			end
			Ui.text(p, "레벨 · 차수를 바꾸면 능력치와 스킬을 다시 찍는다.", 0, y + 4, w, { color = C.off })
		elseif tab == "item" then
			y = row(p, y, "달돈", {
				{ text = "+1만", id = "m1", w = 56, on = function() ask("money", 10000) end },
				{ text = "+100만", id = "m2", w = 64, on = function() ask("money", 1000000) end },
				{ text = "+1억", id = "m3", w = 56, on = function() ask("money", 100000000) end },
			})
			y = row(p, y, "달가루", {
				{ text = "+100", id = "d1", w = 56, on = function() ask("dust", 100) end },
				{ text = "+1만", id = "d2", w = 56, on = function() ask("dust", 10000) end },
				{ text = "+100만", id = "d3", w = 64, on = function() ask("dust", 1000000) end },
			})
			-- 장비 한 벌: 성능과 별을 고르고 단계를 누른다
			local qname = ITEMS.QUALITY[quality].name
			y = row(p, y, "장비의 성능 · 별", {
				{ text = qname, id = "q", w = 70, on = function()
					quality = quality % #ITEMS.QUALITY + 1
					view.draw()
				end },
				{ text = ("별 %d"):format(star), id = "star", w = 56, on = function()
					-- 0 → 5 → 10 → 15 → 20 → 22(가장 높은 별 — 2026-11-04 사용자 "나 장비 22성 만들수있게 해줘") → 0
					star = if star >= 22 then 0 elseif star >= 20 then 22 else star + 5
					view.draw()
				end },
			})
			local ss = {}
			for _, v in AdminWindow.STAGES do
				table.insert(ss, { text = "Lv." .. v, id = "g" .. v, w = 42, on = function() ask("gear", v, quality, star) end })
			end
			y = row(p, y, "장비 한 벌 받기", ss)
			-- 소비 · 기타 아이템: 한 쪽에 여덟(두 줄 x 넷)
			local goods = AdminWindow.goods()
			local pages = math.max(1, math.ceil(#goods / 8))
			goodsPage = math.clamp(goodsPage, 1, pages)
			Ui.text(p, ("소비 · 기타(%d/%d)"):format(goodsPage, pages), 0, y + 6, 78, { color = C.dim })
			Ui.button(p, "다음", w - 44, y, 44, function()
				goodsPage = goodsPage % pages + 1
				view.draw()
			end, { h = 22 }).frame.Name = "Do_goodsNext"
			y += 28
			for i = 1, 8 do
				local g = goods[(goodsPage - 1) * 8 + i]
				if g then
					local col, line = (i - 1) % 4, math.floor((i - 1) / 4)
					Ui.button(p, ("%s %d"):format(g.name, g.n), col * 90, y + line * 26, 86, function()
						ask("goods", g.id, g.n)
					end, { h = 22, font = "small" }).frame.Name = "Do_goods_" .. g.id
				end
			end
			-- 경매장을 혼자서 해 볼 때: 「시험 판매자」의 물건 셋(내 직업의 무기 · 모자 · 물약)을 올린다 → 은달 항구의 경매사에게서 산다. 다 보면 치운다
			row(p, y + 56, "경매장 시험", {
				{ text = "시험 물건 올리기", id = "mkfill", w = 112, on = function() ask("market", "fill") end },
				{ text = "치우기", id = "mkclear", w = 56, on = function() ask("market", "clear") end },
			})
		elseif tab == "cos" then
			drawCos(p)
			if keep > 0 and cosScroll then
				Ui.scrollKeep(cosScroll, keep)
			end
		elseif tab == "bgear" then
			-- 「장비」 탭(2026-12-14 S754 — 사용자 "그리고 관리자탭에 왜 신장비들지급탭없냐"): 사냥 장비 한 벌은 「아이템」 탭 · 여기는 보스 장비
			--  보스 세트: 세트를 고르고 · 성능과 별(「아이템」 탭과 같은 값)을 고르고 · 한 벌 또는 한 부위 — 내 직업의 것(서버 adminOps "setGear")
			y = row(p, y, "받을 것", {
				{ text = "보스 장비", id = "gmBoss", w = 70, main = gearMode == "boss", on = function()
					gearMode = "boss"
					view.draw()
				end },
				{ text = "젬", id = "gmGem", w = 44, main = gearMode == "gem", on = function()
					gearMode = "gem"
					view.draw()
				end },
			})
			if gearMode == "gem" then
				-- 「장비」 탭의 「룬」(2026-12-21 S813 — 사용자 "운영자한테 룬 지급기능 있어야해"): 레벨을 고르고 스킬을 누르면 그 룬 하나가 가방 「장비」 탭에 들어온다
				--  내 직업의 룬만(서버 adminOps "gem" — 스킬 · 레벨을 서버가 다시 본다) · 스킬의 목록은 룬의 자료(Gem.skills)를 그대로 돈다: 새 스킬은 자료에 들어가는 순간 단추가 생긴다
				local Gem = require(lune.sim.gem)
				local lvs = {}
				for lv = 1, Gem.MAX do
					table.insert(lvs, { text = "Lv." .. lv, id = "gemLv" .. lv, w = 34, main = lv == gemLv, on = function()
						gemLv = lv
						view.draw()
					end })
				end
				y = row(p, y, "젬 레벨", lvs)
				y = row(p, y, ("피해 +%d%%"):format(Gem.pct(gemLv)), {
					{ text = "무작위 스킬", id = "gemAny", w = 84, on = function() ask("gem", "", gemLv) end },
				})
				local skills = Gem.skills(if me then me.class else nil)
				local cols = 3
				for _, id in skills do
					if Ui.measure(Gem.skillName(id), "small") + 8 > math.floor((w - 8) / 3) then
						cols = 2
						break
					end
				end
				local bw = math.floor((w - (cols - 1) * 4) / cols)
				for i, id in skills do
					local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
					Ui.button(p, Gem.skillName(id), col * (bw + 4), y + line * 24, bw, function()
						ask("gem", id, gemLv)
					end, { h = 22, font = "small" }).frame.Name = "Do_gem_" .. id
				end
				y += math.ceil(#skills / cols) * 24 + 4
				Ui.text(p, "스킬을 누르면 고른 레벨의 내 직업 젬 하나가 가방 「장비」 탭에 들어온다.", 0, y + 4, w, { color = C.off })
			else
			local sets = AdminWindow.gearSets()
			gearSet = math.clamp(gearSet, 1, math.max(1, #sets))
			local ps = {}
			for i, gs in sets do
				table.insert(ps, { text = gs.name, id = "gs_" .. gs.id, main = i == gearSet, on = function()
					gearSet = i
					view.draw()
				end })
			end
			y = row(p, y, "보스 세트", ps)
			y = row(p, y, "성능 · 별", {
				{ text = ITEMS.QUALITY[quality].name, id = "gq", w = 70, on = function()
					quality = quality % #ITEMS.QUALITY + 1
					view.draw()
				end },
				{ text = ("별 %d"):format(star), id = "gstar", w = 56, on = function()
					star = if star >= 22 then 0 elseif star >= 20 then 22 else star + 5 -- (「아이템」 탭의 별과 같은 차례: 0 → 5 → 10 → 15 → 20 → 22 → 0)
					view.draw()
				end },
			})
			local cur = sets[gearSet]
			if cur then
				local parts = { { text = "한 벌", id = "gsAll", w = 48, on = function() ask("setGear", cur.id .. "|all", quality, star) end } }
				for _, slot in ITEMS.GEAR do
					table.insert(parts, { text = AdminWindow.slotName(slot), id = "gsp_" .. slot, on = function() ask("setGear", cur.id .. "|" .. slot, quality, star) end })
				end
				y = row(p, y, ("Lv.%d 받기"):format(cur.stage), parts)
			end
			-- 보스 장신구: 하나씩(서버 "unique" — 고른 별 · 성능은 보스가 주는 그대로) · 「모두 받기」 = 하나씩 모두(서버 "accAll" — 고른 별)
			local accs = AdminWindow.accs()
			local cols = 3
			for _, a in accs do
				if Ui.measure(a.name) + 8 > math.floor((w - 8) / 3) then
					cols = 2
					break
				end
			end
			local per = AdminWindow.ACC_LINES * cols
			local pages = math.max(1, math.ceil(#accs / per))
			accPage = math.clamp(accPage, 1, pages)
			Ui.text(p, ("보스 장신구(%d/%d)"):format(accPage, pages), 0, y + 6, 160, { color = C.dim })
			local allW = math.max(70, Ui.measure("모두 받기") + 8)
			local nextW = math.max(44, Ui.measure("다음") + 8)
			Ui.button(p, "다음", w - nextW, y, nextW, function()
				accPage = accPage % pages + 1
				view.draw()
			end, { h = 22 }).frame.Name = "Do_accNext"
			-- (장신구도 고른 별로 — 2026-12-14 사용자 "장신구들은 22성으로 못받네?": 모든 장비가 22성까지 붙는다. 성능은 보스가 주는 그대로 — 보스는 언제나 빼어난으로 준다)
			Ui.button(p, "모두 받기", w - nextW - 4 - allW, y, allW, function()
				ask("accAll", star)
			end, { h = 22 }).frame.Name = "Do_accAll"
			y += 28
			local bw = math.floor((w - (cols - 1) * 4) / cols)
			for i = 1, per do
				local a = accs[(accPage - 1) * per + i]
				if a then
					local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
					Ui.button(p, a.name, col * (bw + 4), y + line * 26, bw, function()
						ask("unique", a.id, star)
					end, { h = 22, font = "small" }).frame.Name = "Do_acc_" .. a.id
				end
			end
			y += AdminWindow.ACC_LINES * 26 + 4
			Ui.text(p, "보스 세트는 내 직업의 것을 고른 성능 · 별로 준다.", 0, y + 4, w, { color = C.off })
			Ui.text(p, "장신구는 고른 별로 준다(성능은 보스가 주는 그대로).", 0, y + 18, w, { color = C.off })
			end -- (gearMode)
		elseif tab == "move" then
			local groups = AdminWindow.places()
			placeGroup = math.clamp(placeGroup, 1, #groups)
			-- 지역의 단추들: 창의 폭을 넘으면 다음 줄로 넘긴다
			local gx, gy = 0, 0
			for i, g in groups do
				local bwidth = Ui.measure(g.name) + 12
				if gx + bwidth > w then
					gx, gy = 0, gy + 23
				end
				Ui.button(p, g.name, gx, gy, bwidth, function()
					placeGroup, placePage = i, 1
					view.draw()
				end, { h = 20, font = "small", main = i == placeGroup }).frame.Name = "Do_group_" .. g.id
				gx += bwidth + 3
			end
			local top = gy + 28
			local list = groups[placeGroup].list
			-- 맵 단추: 한 줄에 셋 — 이름이 단추에 들어가지 않으면(영문의 긴 이름) 둘(2026-10-27)
			local cols = 3
			for _, at in list do
				if Ui.measure(at.name) + 8 > math.floor((w - 6) / 3) then
					cols = 2
					break
				end
			end
			local bw = math.floor((w - (cols - 1) * 3) / cols)
			local per = AdminWindow.LINES * cols
			local pages = math.max(1, math.ceil(#list / per))
			placePage = math.clamp(placePage, 1, pages)
			for i = 1, per do
				local at = list[(placePage - 1) * per + i]
				if at then
					local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
					Ui.button(p, at.name, col * (bw + 3), top + line * 26, bw, function()
						ask("goto", at.key)
					end, { h = 22, font = "small" }).frame.Name = "Do_goto_" .. at.key
				end
			end
			if pages > 1 then
				Ui.text(p, ("%d / %d"):format(placePage, pages), 0, top + 5 * 26 + 6, 60, { color = C.dim })
				Ui.button(p, "다음 쪽", w - 60, top + 5 * 26, 60, function()
					placePage = placePage % pages + 1
					view.draw()
				end, { h = 22, font = "small" }).frame.Name = "Do_placeNext"
			end
		elseif tab == "macro" then
			-- 매크로(2026-10-23 매크로 확인 · 2026-11-09 계정마다의 기록 — server modules/macroGuard.luau · sim/macro.luau Macro.recordView):
			--  사용자 2026-11-09 "계정마다 종속된 로그기록이랑 점수를 내가 계속 볼수있어야해 초기화되는게아니라 … 종합점수로 쭉 내가 유저로그를 볼수있어야해 … 경고 주고 개선되는지도 파악할수있어야해"
			--  위 줄: 닉네임 → 「기록」(그 계정의 기록 — 접속하지 않았어도 저장된 것) · 「위험 순위」(모든 서버 — 종합 점수 높은 차례) · 「이 서버」(지금 이 서버의 사람들)
			-- 판정(2026-11-19 사용자: "관리에서 보면 계속 97 심각 이런식으로 뜬단말이야 … 이걸로 인해 제재가 되는건지 아무것도 직관적으로 보이지도않고 … 들어가서 보면 의심낮음인데 목록에서는 심각으로 나오고 뭐가 뭐인거야"):
			--  계정마다 낱말 하나(제재 중 · 확정 1회 · 기계 의심 · 정상 · 사람 확인 · 옛 기록 — sim/macro.luau Macro.verdict)를 모든 목록 · 기록이 똑같이 쓴다. 자동 제재는 이것으로만 걸린다.
			--  전의 「심각 · 문제 · 주의」(점수의 등급)와 「의심 높음 · 중간 · 낮음」(확인의 잦기)은 화면에서 뺐다 — 점수는 「참고 N」(제재와 무관). 빨강 = 제재 중 · 감옥 · 금색 = 확정 1회 · 기계 의심
			local VD = MACRO.record.words.verdict
			local VW = MACRO.record.words.verdictWhy
			local function vName(v: any): string
				return VD[v] or "-"
			end
			local function vColor(v: any)
				-- (2026-12-01 자동 제재 없음: 확정이 몇 번이든 금색 — 빨강은 지금 걸려 있는 것(감옥 · 보상 멈춤)에만 쓴다)
				return if v == "sanction" or v == "watch" or v == "soft" then C.gold elseif v == "trust" then C.green else C.text
			end
			local WHAT = { issue = "문제를 받음", pass = "통과", wrong = "틀림", fail = "놓침", force = "관리자가 보냄", clear = "관리자가 풂", warn = "경고", jail = "감옥", unjail = "감옥에서 나옴", trust = "사람 확인", untrust = "확인 거두기" } -- (감옥 — 2026-11-11 · 사람 확인 — 2026-11-19)
			local function refresh()
				ask("macroList", nil, nil, nil, function(got)
					if alive and typeof(got) == "table" and got.ok then
						macroGot = got
						if tab == "macro" then
							view.draw()
						end
					end
				end)
			end
			local function openRec(name: string)
				ask("macroFind", name, nil, nil, function(got)
					if alive and typeof(got) == "table" and got.ok and typeof(got.record) == "table" then
						macroRec, macroMode = got.record, "rec"
						if tab == "macro" then
							view.draw()
						end
					end
				end)
			end
			-- (단추의 폭 = 글의 폭 + 10 — 영문이 길다)
			local bwFind = math.max(40, Ui.measure("기록", "small") + 10)
			local bwTop = math.max(64, Ui.measure("모든 계정", "small") + 10) -- (「위험 순위」 → 「모든 계정」 — 2026-11-12: 접속하지 않은 사람도)
			local bwHere = math.max(60, Ui.measure("이 서버", "small") + 10)
			local bwAll = math.max(60, Ui.measure("접속자", "small") + 10) -- (「모든 서버」 → 「접속자」 — 지금 모든 서버에 있는 사람)
			local xHere = w - bwHere
			local xAll = xHere - 4 - bwAll
			local xTop = xAll - 4 - bwTop
			local xFind = xTop - 4 - bwFind
			local field = Ui.field(p, 0, 0, xFind - 4, 22, "닉네임")
			field.Name = "MacroInput"
			field.Text = macroName
			field:GetPropertyChangedSignal("Text"):Connect(function()
				macroName = field.Text
			end)
			Ui.button(p, "기록", xFind, 0, bwFind, function() openRec(field.Text) end, { h = 22, font = "small", main = true }).frame.Name = "Do_macroFind"
			Ui.button(p, "모든 계정", xTop, 0, bwTop, function()
				view.topPage(1)
			end, { h = 22, font = "small" }).frame.Name = "Do_macroTop"
			Ui.button(p, "이 서버", xHere, 0, bwHere, function()
				macroMode = "list"
				refresh()
			end, { h = 22, font = "small" }).frame.Name = "Do_macroRefresh"
			-- 모든 서버의 접속자(2026-11-12 사용자: "매크로 점수 내가 같은서버인유저밖에 못봐 모든유저를 확인하고 …") — server adminCmd.luau(30초마다 서버마다 적는다)
			Ui.button(p, "접속자", xAll, 0, bwAll, function()
				ask("macroAll", nil, nil, nil, function(got)
					if alive and typeof(got) == "table" and got.ok then
						macroAll, macroAllPage, macroMode = got.all or {}, 1, "all"
						macroAllInfo = { pv = got.pv, hc = got.hc == true }
						if tab == "macro" then
							view.draw()
						end
					end
				end)
			end, { h = 22, font = "small" }).frame.Name = "Do_macroAll"
			y = 28
			local function line(text: string, color, lines: number?)
				Ui.text(p, text, 0, y, w, { color = color or C.text, lines = lines })
				y += 14 * (lines or 1)
			end
			local function md(t: number?): string -- 날짜 · 시각(KST)
				return if t then os.date("!%m-%d %H:%M", t + 9 * 3600) else "-"
			end
			if macroMode == "rec" and macroRec then
				-- 한 계정의 기록: 종합 점수 · 항목 · 날마다 · 의심 구간(언제 · 어디서 · 어떻게) · 경고(전 · 뒤)
				local r = macroRec
				-- 위 덩어리(2026-11-19 다시): ① 이름 · 판정 · 지금 걸려 있는 것 ② 그 판정의 까닭(제재가 걸리는가) ③ 마지막으로 잡힌 것 ④ 참고 점수(제재와 무관) · 손의 넷 · 그 밖
				local v = r.verdict or "none"
				local su = if typeof(r.sure) == "table" then r.sure else { n = 0, need = MACRO.confirm.need }
				do
					local now = {}
					if typeof(r.jail) == "table" and (r.jail.left or 0) > 0 then
						table.insert(now, ("감옥 %d분 남음"):format(math.ceil(r.jail.left / 60)))
					end
					if r.stopped then
						table.insert(now, "사냥 보상 멈춤")
					end
					if typeof(r.jail) == "table" and (r.jail.n or 0) > 0 then
						table.insert(now, ("갇힘 %d번"):format(r.jail.n)) -- (감옥에 간 횟수 — 다음 감옥의 길이에 남는다 · 「사람 확인」을 누르면 0)
					end
					local held = (typeof(r.jail) == "table" and (r.jail.left or 0) > 0) or r.stopped == true -- 지금 걸려 있는 것(감옥 · 보상 멈춤)이 있으면 첫 줄이 빨강 — 「제재 풀기」로 푼다
					line(("%s · %s · %s%s"):format(tostring(r.name), vName(v), if r.online then "이 서버에 있다" else "저장된 기록", if #now > 0 then " · " .. table.concat(now, " · ") else ""), if held then C.red else vColor(v))
					line(Format.fill(VW[v] or VW.none, { n = if v == "soft" then su.soft or 0 else su.n or 0 }), vColor(v))
					local WHY = { fast = "너무 빠름", period = "같은 주기", spot = "같은 점", zero = "한 프레임 키" }
					local e = if (su.n or 0) > 0 then su.last else su.softLast
					if typeof(e) == "table" then
						-- (2026-11-30: 「같은 주기」에 견준 간격이 적혀 있으면 괄호 안에 「같은 주기 n% · m번 · f프레임」 — 사용자가 직접 가를 때 본다 · 줄이 길어지지 않게 괄호 안에만)
						local why = WHY[e.why] or "-"
						if e.why == "period" and typeof(e.it) == "number" and e.it > 0 then
							why = ("같은 주기 %d%% · %d번%s"):format(math.floor((e.ir or 0) / e.it * 100), e.it, if typeof(e.f) == "number" and e.f > 0 then (" · %d프레임"):format(math.floor(10000 / e.f + 0.5)) else "")
						end
						line(("마지막 %s — 확인 중에도 한 단추를 %d번 · %d초(%s)"):format(md(e.t), e.n or 0, e.span or 0, why), C.text)
					end
				end
				local pt = r.parts or {}
				local bait = r.bait or { 0, 0 }
				line(Format.fill(MACRO.record.words.scoreNote, { a = r.score or 0 }), C.dim)
				line(("손 — 같은 주기 %d · 고른 빠르기 %d · 누름 길이 %d%s · 같은 점 %d"):format(pt.period or 0, pt.steady or 0, pt.holdRaw or pt.hold or 0, if (pt.holdRaw or 0) > (pt.hold or 0) then "(참고)" else "", pt.spot or 0), C.dim)
				line(("행동 %d · 확인 %d · 룬 %d · 미끼 %d(주움 %d/%d)"):format(pt.behave or 0, pt.check or 0, pt.rune or 0, pt.bait or 0, bait[1] or 0, bait[2] or 0), C.dim)
				-- 바로 하는 조치(2026-11-12 사용자: "즉시 경고메시지보내고 … 경험치 쿠폰도 … 제재도 즉시 … 깜빵에 바로 … 날파리를 날릴수도" · "룬의 저주 … 풀어줄수있는기능도"):
				--  어느 서버에 있든 · 접속하지 않았어도(다음에 들어올 때) — server world.luau onAdmin "macroAct" · adminCmd.luau. 정지는 정지 탭과 같은 길(바로 모든 서버에서 내보낸다)
				do
					local acts = {
						{ "경고", "warn" }, { "감옥 10분", "jail", 10 }, { "감옥 60분", "jail", 60 }, { "제재 풀기", "unjail" } --[[ 보상 멈춤 · 감옥 · 날파리 · 룬의 저주를 한 번에(2026-12-01 — 그 전 이름 「풀기」) ]], { "날파리", "fly" }, { "날파리 거두기", "unfly" }, -- (거두기 — 2026-11-12)
						{ "저주 풀기", "uncurse" }, { "쿠폰 +1", "coupon", 1 }, { "쿠폰 +10", "coupon", 10 }, { "이름 변경권", "rename", 1 }, { "정지", "ban" }, { "정지 풀기", "unban" }, -- (이름 변경권 = 이름 바꾸기 주문서 하나 — 2026-11-14)
						if r.trust then { "확인 거두기", "untrust" } else { "사람 확인", "trust" }, -- (사람 확인 = 이 계정을 사람으로 지정: 감옥 · 자동 경고 · 잦은 확인에서 뺀다 — 2026-11-19)
						{ "드롭 패스", "pass", "drop125" }, { "경험치 패스", "pass", "xp125" }, -- (영구 패스를 계정에 준다 — 로블록스 패스와 같은 효과 · 루나는 그대로 · 2026-12-06)
					}
					local bx, by = 0, y + 2
					for i, act in acts do
						local bw = math.max(44, Ui.measure(act[1], "small") + 12)
						if bx + bw > w then
							bx, by = 0, by + 24
						end
						Ui.button(p, act[1], bx, by, bw, function()
							ask("macroAct", r.name, act[2], act[3], function(got)
								if alive and typeof(got) == "table" and got.ok and typeof(got.record) == "table" then
									macroRec = got.record
									if tab == "macro" then
										view.draw()
									end
								end
							end)
						end, { h = 22, font = "small", main = act[2] == "warn" or act[2] == "ban" }).frame.Name = "Do_macroAct" .. i
						bx += bw + 4
					end
					y = by + 26
				end
				Ui.line(p, 0, y + 1, w)
				y += 4
				-- 아래 칸 셋(2026-11-16 — 한 화면에 다 넣으면 창을 넘친다): 「날마다」 · 「손의 기록」 · 「구간 · 경고」 — 모두 보이는 단추(눌러서 차례로 바꾸는 단추가 아니다)
				do
					local SEG = { { "day", "날마다" }, { "hand", "손의 기록" }, { "ep", "구간 · 경고" } }
					local sx = 0
					for i, sg in SEG do
						local bw = math.max(56, Ui.measure(sg[2], "small") + 12)
						Ui.button(p, sg[2], sx, y, bw, function()
							macroRecTab = sg[1]
							view.draw()
						end, { h = 22, font = "small", main = macroRecTab == sg[1] }).frame.Name = "Do_macroRecTab" .. i
						sx += bw + 4
					end
					y += 26
				end
				local room = h - 52 - y -- 아래에 남은 높이(점)
				local floorY = y + room -- 아래 칸의 줄은 여기를 넘지 않는다(2026-11-19 — 위 덩어리가 길어져도 창을 넘치지 않게)
				local function pc(a: number?, b: number?): string
					return if (b or 0) > 0 then ("%d%%"):format(math.floor((a or 0) / (b :: number) * 100 + 0.5)) else "-"
				end
				local function dayName(d): string
					local k = tostring(d.key)
					return string.sub(k, 5, 6) .. "-" .. string.sub(k, 7, 8)
				end
				-- 그날의 「누름 길이」: 한 프레임도 안 된 키 · 터치 · 앞의 길이와 같은 것 가운데 가장 큰 몫
				local function holdPc(d): string
					local best = -1
					for _, pr in { { d.kz, d.kt }, { d.tz, d.tt }, { d.hr, d.ht } } do
						if (pr[2] or 0) > 0 then
							best = math.max(best, (pr[1] or 0) / pr[2])
						end
					end
					return if best >= 0 then ("%d%%"):format(math.floor(best * 100 + 0.5)) else "-"
				end
				if macroRecTab == "hand" then
					-- 손의 기록: 날마다 두 줄 — 같은 주기(앞 간격과 같은 몫 · 견준 수) · 누름 길이(앞과 같은 몫 · 견준 수 · 한 프레임도 안 된 키 · 터치) / 고른 빠르기(가득 찬 분 · 본 분) · 한 단추를 1분에 가장 많이 누른 수 · 같은 점(몫 · 터치 수)
					local IN = MACRO.input
					line(("기계로 보는 선: 같은 주기 · 누름 길이 %d%% → %d%% · 고른 분의 몫 %d%% → %d%% · 같은 점 %d%% → %d%%"):format(IN.period.lo * 100, IN.period.hi * 100, IN.steady.lo * 100, IN.steady.hi * 100, IN.touch.lo * 100, IN.touch.hi * 100), C.dim)
					local fit = math.max(1, (room - 14) // 28)
					for i, d in r.days or {} do
						if i > fit then
							break
						end
						line(("%s · 같은 주기 %s(%d번) · 누름 길이 %s(%d번) · 한 프레임 키 %s · 터치 %s\n   고른 빠르기 %d/%d분 · 가장 빠른 분 %d번 · 같은 점 %s(%d번)"):format(dayName(d), pc(d.ir, d.it), d.it or 0, pc(d.hr, d.ht), d.ht or 0, pc(d.kz, d.kt), pc(d.tz, d.tt),
							d.ss or 0, d.sn or 0, d.pk or 0, pc(d.ts, d.tt), d.tt or 0),
							if (d.score or 0) >= MACRO.record.grade.problem then C.text else C.off, 2)
					end
					if #(r.days or {}) == 0 then
						line("사냥한 기록이 없다", C.off)
					end
				elseif macroRecTab == "ep" then
					for i, e in r.eps or {} do
						if i > 2 or y + 42 + 18 > floorY then -- (구간 하나 = 세 줄 · 아래에 경고 한 줄의 자리를 남긴다)
							break
						end
						local how = typeof(e.how) == "table" and e.how or {}
						local parts = {}
						if typeof(how.loop) == "table" then
							local names = {}
							for kind in string.gmatch(tostring(how.loop.seq or ""), "[^|]+") do
								table.insert(names, AdminWindow.actName(kind))
							end
							table.insert(parts, ("%s · %s초 · %d바퀴 · 흔들림 %d%%"):format(table.concat(names, ">"), tostring(how.loop.lap or 0), how.loop.laps or 0, how.loop.cv or 0))
						end
						if typeof(how.route) == "table" then
							table.insert(parts, ("같은 길 %d칸 · %s초 · %d바퀴"):format(how.route.n or 0, tostring(how.route.lap or 0), how.route.laps or 0))
						end
						if how.sim then
							table.insert(parts, ("1분 되풀이 %d%%"):format(how.sim))
						end
						line(("%s ~ %s · %s · 최고 %d"):format(md(e.t0), string.sub(md(e.t1), 7), AdminWindow.mapName(e.map), e.peak or 0), C.text)
						line(if #parts > 0 then table.concat(parts, " · ") else "-", C.dim, 2)
					end
					if #(r.eps or {}) == 0 then
						line("의심 구간이 없다", C.off)
					end
					Ui.line(p, 0, y + 1, w)
					y += 4
					for i, wn in r.warns or {} do
						if i > 2 or y + 14 > floorY then
							break
						end
						line(("%s 경고(%s) 점수 %d · 전 %s → 뒤 %s"):format(md(wn.t), if wn.by == "admin" then "관리자" else "자동", wn.s or 0, if wn.before then tostring(wn.before) else "-", if wn.after then tostring(wn.after) else "-"), C.text)
					end
					if #(r.warns or {}) == 0 then
						line("경고한 적이 없다", C.off)
					end
				else
					-- 날마다: 두 줄(2026-11-13) — 둘째 줄 = 확인을 자리 비움으로 놓친 수(점수에 넣지 않는다) · 길 위 별똥별을 주운 수(사람의 증거가 아니다) · 손의 넷(같은 주기 · 누름 길이 · 고른 빠르기가 가득 찬 분/본 분 · 같은 점 — 2026-11-16)
					local fit = math.max(1, room // 28)
					for i, d in r.days or {} do
						if i > fit then
							break
						end
						line(("%s · 사냥 %d분 · 행동 %d · 미끼 %d/%d · 확인 %d/%d/%d · 룬 %d분 · 재접속 %d · 참고 %d\n   자리 비움 %d · 길 위 미끼 %d · 주기 %s · 누름 길이 %s · 고른 분 %d/%d · 같은 점 %s"):format(dayName(d), d.m or 0, d.ls or 0, d.bg or 0, (d.bg or 0) + (d.bm or 0), d.ci or 0, d.cp or 0, d.cf or 0, d.rc or 0, d.rl or 0, d.score or 0,
							d.ca or 0, d.br2 or 0, pc(d.ir, d.it), holdPc(d), d.ss or 0, d.sn or 0, pc(d.ts, d.tt)), -- 재접속 = 사냥 중에 나갔다 15분 안에 다시 들어온 수(2026-11-13)
							if (d.score or 0) >= MACRO.record.grade.problem then C.text else C.off, 2)
					end
					if #(r.days or {}) == 0 then
						line("사냥한 기록이 없다", C.off)
					end
				end
			elseif macroMode == "all" and macroAll then
				-- 모든 서버의 접속자(점수 높은 차례 · 한 쪽에 PER명) — 줄을 누르면 그 계정의 기록(아래에 바로 하는 조치 단추)
				local PER = 12
				local pages = math.max(1, math.ceil(#macroAll / PER))
				macroAllPage = math.clamp(macroAllPage, 1, pages)
				line(("모든 서버의 접속자 %d명 · 확정이 많은 사람부터 · %d / %d쪽"):format(#macroAll, macroAllPage, pages), C.dim)
				-- 판(2026-11-13 사용자 "라이브버전에서 사냥시간제한 있는버전인지 없는버전인지 어떻게알아?"): 이 서버의 판 · 사냥 시간 제한 · 가장 새 판보다 옛 판인 서버에 있는 사람 수
				do
					local top, old = macroAllInfo.pv or 0, 0
					for _, r in macroAll do
						top = math.max(top, r.pv or 0)
					end
					for _, r in macroAll do
						if (r.pv or top) < top then
							old += 1
						end
					end
					line(("이 서버: 판 %d · 사냥 시간 제한 %s · 가장 새 판 %d%s"):format(macroAllInfo.pv or 0, if macroAllInfo.hc then "켜짐" else "꺼짐", top, if old > 0 then (" · 옛 판 서버에 %d명"):format(old) else ""), if old > 0 or macroAllInfo.hc then C.red else C.dim)
					macroAllInfo.top = top
				end
				for i = (macroAllPage - 1) * PER + 1, math.min(#macroAll, macroAllPage * PER) do
					local r = macroAll[i]
					local name = tostring(r.n or r.uid)
					local tags = {}
					if (r.j or 0) > 0 then
						table.insert(tags, ("감옥 %d분"):format(math.ceil(r.j / 60)))
					end
					if (r.rc or 0) > 0 then
						table.insert(tags, ("저주 %d"):format(r.rc))
					end
					if r.here then
						table.insert(tags, "이 서버")
					end
					if r.pv and macroAllInfo.top and r.pv < macroAllInfo.top then
						table.insert(tags, ("옛 판 %d"):format(r.pv)) -- (그 서버는 다시 시작하기 전까지 옛 코드 — 2026-11-13)
					end
					local text = ("%d. %s Lv.%d · %s · 참고 %d · %s · 채널 %d%s"):format(i, name, r.l or 0, vName(r.v), r.s or 0, AdminWindow.mapName(r.m), r.ch or 1, if #tags > 0 then " · " .. table.concat(tags, " · ") else "")
					Ui.button(p, text, 0, y, w, function() openRec(name) end, { h = 16, font = "small", main = (r.j or 0) > 0 }).frame.Name = "Do_macroAllRow" .. i
					y += 18
				end
				if #macroAll == 0 then
					line("아무도 없다", C.off)
				end
				if pages > 1 then
					Ui.button(p, "이전", 0, y + 4, 52, function()
						macroAllPage -= 1
						view.draw()
					end, { h = 22, font = "small" }).frame.Name = "Do_macroAllPrev"
					Ui.button(p, "다음", 56, y + 4, 52, function()
						macroAllPage += 1
						view.draw()
					end, { h = 22, font = "small" }).frame.Name = "Do_macroAllNext"
				end
			elseif macroMode == "top" and macroTop then
				-- 「모든 계정」(2026-11-12 사용자: "접속자 뿐만아니라 비접속자도 내가 지표를 볼수있어야지"): 모든 계정(모든 서버 · 나간 사람도 마지막 점수) · 높은 차례 · 12명씩 쪽
				--  2026-11-13 사용자 "모든계정 누르면 왜 모든계정이 안나오고 11명만나와?": 전에는 종합 30 넘는 50명만 — 이제 모든 계정 · 쪽마다 서버에 묻는다(macroTop = 그 쪽의 줄)
				--  줄 = 순서 · 이름 · 종합(등급) · 마지막으로 적은 때 · 접속 중 · 사람으로 봄 — 누르면 그 계정의 기록(접속하지 않았어도 저장된 것 · 위에 바로 하는 조치 단추)
				local pages = macroTopInfo.pages
				line(("모든 계정 %d명%s · 확정이 많은 계정부터 · %d / %d쪽%s"):format(macroTopInfo.total, if macroTopInfo.more then " 넘게" else "", macroTopPage, pages, if macroTopInfo.more then "+" else ""), C.dim)
				for k, r in macroTop do
					local i = r.i or k
					local name = tostring(r.name)
					local tags = {}
					table.insert(tags, if r.on then "접속 중" else ("마지막 %s"):format(md(r.at)))
					-- 「옛 기록」 = 이 규칙 전에 적힌 점수(그 계정이 다시 접속하면 새로 적힌다 — 눌러서 기록을 열면 지금의 규칙으로 다시 낸 판정이 나온다)
					Ui.button(p, ("%d. %s · %s · 참고 %d · %s"):format(i, name, vName(r.v), r.score or 0, table.concat(tags, " · ")), 0, y, w, function() openRec(name) end, { h = 16, font = "small" }).frame.Name = "Do_macroTopRow" .. i
					y += 18
				end
				if #macroTop == 0 then
					line("아무도 없다", C.off)
				end
				if pages > 1 or macroTopInfo.more then
					Ui.button(p, "이전", 0, y + 4, 52, function()
						view.topPage(math.max(1, macroTopPage - 1))
					end, { h = 22, font = "small" }).frame.Name = "Do_macroTopPrev"
					Ui.button(p, "다음", 56, y + 4, 52, function()
						view.topPage(macroTopPage + 1)
					end, { h = 22, font = "small" }).frame.Name = "Do_macroTopNext"
				end
			else
				if not macroGot then
					refresh()
				else
					line("이 서버의 사람 · 확정이 많은 사람부터 — 빨강 = 지금 감옥 · 금색 = 확정 · 기계 의심(자동 제재 없음)", C.dim)
					local shown = 0
					for _, r in macroGot.rows or {} do
						if shown >= 4 then
							break
						end
						shown += 1
						local state = (if (r.jail or 0) > 0 then (" · 감옥 %d분"):format(math.ceil(r.jail / 60)) else "") .. (if r.pending then " · 문제 중" elseif r.stopped then " · 보상 멈춤" else "") .. (if (r.jails or 0) > 0 then (" · 갇힘 %d번"):format(r.jails) else "") -- (감옥 — 2026-11-11: 남은 분 · 갇힌 횟수)
						local text = ("%s Lv.%d · %s · 참고 %d · 사냥 %d분%s"):format(tostring(r.name), r.level or 0, vName(r.verdict), r.total or 0, r.huntMin or 0, state)
						Ui.text(p, text, 0, y + 6, w - 148, { color = if (r.jail or 0) > 0 then C.red else vColor(r.verdict) })
						local name = tostring(r.name)
						Ui.button(p, "기록", w - 146, y, 46, function() openRec(name) end, { h = 22, font = "small" }).frame.Name = "Do_macroRec" .. shown
						if MACRO_QUIZ then -- (매크로 확인 문제를 없앤 동안은 「보내기」가 없다 — 2026-12-01 밤 S571 · 설계 auto.quiz)
							Ui.button(p, "보내기", w - 96, y, 46, function() ask("macroSend", r.uid, nil, nil, function() refresh() end) end, { h = 22, font = "small" }).frame.Name = "Do_macroSend" .. shown
						end
						Ui.button(p, "풀기", w - 46, y, 46, function() ask("macroClear", r.uid, nil, nil, function() refresh() end) end, { h = 22, font = "small" }).frame.Name = "Do_macroClear" .. shown
						y += 26
						-- (행동 로그의 까닭 줄은 2026-11-19에 뺐다 — 제재와 무관한 수가 줄마다 붙어 무엇이 걸리는지 가렸다. 구간은 그 계정의 기록 「구간 · 경고」에 있다)
					end
					if shown == 0 then
						Ui.text(p, "아무도 없다", 0, y + 6, w, { color = C.off })
						y += 26
					end
					Ui.line(p, 0, y + 2, w)
					y += 8
					for i, e in macroGot.log or {} do
						if i > 3 then
							break
						end
						local ago = math.max(0, math.floor((os.time() - (e.t or 0)) / 60))
						Ui.text(p, ("%d분 전 · %s · %s%s"):format(ago, tostring(e.name), WHAT[e.what] or tostring(e.what), if e.what == "jail" and e.n then (" (%d번째 · %d분)"):format(e.n, math.ceil((e.wait or 0) / 60)) elseif e.n then (" (24시간 안 %d번째)"):format(e.n) else ""), 0, y, w, { color = C.off })
						y += 14
					end
				end
			end
		elseif tab == "ban" then
			-- 정지(2026-10-26 사용자: "클라 라는 닉네임 유저 찾아서 ip 까지 딴다음에 아예 게임못하게 정지시켜"): 닉네임을 적고 「찾기」로 누구인지 본 뒤 「정지」 —
			--  서버가 로블록스의 정지(BanAsync — 영구 · 부계정도)를 건다(server/lune/modules/ban.luau). 「풀기」 = 정지를 푼다
			Ui.text(p, "닉네임", 0, 6, 78, { color = C.dim })
			local field = Ui.field(p, 82, 0, w - 82, 22, "정지할 사람의 닉네임")
			field.Name = "BanInput"
			field.Text = banName
			field:GetPropertyChangedSignal("Text"):Connect(function()
				banName = field.Text
				if banGot and banGot.name ~= banName then
					banGot = nil -- 찾은 뒤 이름을 고쳤다: 찾은 사람을 지운다(다시 찾기)
				end
			end)
			local function act(action: string)
				local name = field.Text
				ask("ban", name, action, nil, function(got)
					if alive and typeof(got) == "table" and got.uid then
						banGot = { name = name, uid = got.uid, roblox = got.roblox, done = if got.ok and action ~= "find" then action else nil }
						if tab == "ban" then
							view.draw()
						end
					end
				end)
			end
			y = row(p, 28, "", {
				{ text = "찾기", id = "banFind", w = 56, on = function() act("find") end },
				{ text = "정지", id = "banDo", w = 56, main = true, on = function() act("ban") end },
				{ text = "풀기", id = "banUndo", w = 56, on = function() act("unban") end },
			})
			if banGot then
				Ui.text(p, ("계정 번호 %d · 로블록스 @%s"):format(banGot.uid, tostring(banGot.roblox)), 0, y + 2, w, { color = C.text }).label.Frame.Name = "BanWho" -- (Ui.text에는 .frame이 없다 — 2026-10-26 능력치 창)
				if banGot.done then
					Ui.text(p, if banGot.done == "ban" then "영구 정지됨" else "정지 풀림", 0, y + 16, w, { color = if banGot.done == "ban" then C.red else C.green })
				end
			end
			y += 36
			Ui.text(p, "닉네임의 계정을 이 게임에서 영구 정지한다.", 0, y, w, { color = C.off })
			Ui.text(p, "접속 중이면 바로 쫓겨나고 다시 못 들어온다.", 0, y + 14, w, { color = C.off })
			Ui.text(p, "로블록스가 같은 사람의 부계정으로 보는 계정도 막는다.", 0, y + 28, w, { color = C.off })
			Ui.text(p, "IP는 로블록스가 주지 않아 쓰지 않는다.", 0, y + 42, w, { color = C.off })
			Ui.text(p, "풀기 = 정지를 푼다 · 관리자는 정지할 수 없다.", 0, y + 56, w, { color = C.off })
			-- 길드장 옮기기(2026-12-06 S657 사용자: "길드닉 받고 길드장이 될 캐릭터의 닉네임을 받아야지"): 길드 이름 + 길드장이 될 캐릭터의 닉네임 → 「길드장 옮기기」
			--  그 길드의 길드원 가운데 그 닉네임이 길드장 · 지금의 길드장은 길드원(server guild.luau Guild.adminMaster) · 닉네임을 비우고 누르면 지금 · 전 길드장만 본다(바꾸지 않는다)
			--  (탭 줄이 꽉 차 「길드」 탭을 따로 두지 않고 여기에 — 제가 정한 것)
			y += 80
			Ui.line(p, 0, y, w)
			Ui.text(p, "길드장 옮기기", 0, y + 6, w, { color = C.text })
			Ui.text(p, "길드 이름", 0, y + 28, 78, { color = C.dim })
			local gField = Ui.field(p, 82, y + 22, w - 82 - 104, 22, "길드 이름")
			gField.Name = "GuildMasterGuild"
			gField.Text = gmGuild
			gField:GetPropertyChangedSignal("Text"):Connect(function()
				gmGuild = gField.Text
			end)
			local function gmAsk(nick: any, back: any)
				ask("guildMaster", gField.Text, nick, back, function(got)
					if alive and typeof(got) == "table" then
						gmMsg = { ok = got.ok == true, msg = tostring(got.msg or "") }
						if tab == "ban" then
							view.draw()
						end
					end
				end)
			end
			-- 되돌리기(S657 사용자 "리틀단을 원래 주인한테 돌려줘야하는거고"): 길드 기록의 전 길드장에게 · 지금 길드장은 그 전의 직위로
			Ui.button(p, "되돌리기", w - 100, y + 22, 100, function()
				gmAsk(nil, "back")
			end, { h = 22 }).frame.Name = "Do_guildMasterBack"
			Ui.text(p, "새 길드장", 0, y + 54, 78, { color = C.dim })
			local nField = Ui.field(p, 82, y + 48, w - 82 - 104, 22, "길드장이 될 캐릭터의 닉네임")
			nField.Name = "GuildMasterNick"
			nField.Text = gmNick
			nField:GetPropertyChangedSignal("Text"):Connect(function()
				gmNick = nField.Text
			end)
			Ui.button(p, "길드장 옮기기", w - 100, y + 48, 100, function()
				gmAsk(nField.Text, nil)
			end, { h = 22, main = true }).frame.Name = "Do_guildMaster"
			if gmMsg then
				Ui.text(p, gmMsg.msg, 0, y + 76, w, { color = if gmMsg.ok then C.green else C.red, lines = 2, line = 14 }).label.Frame.Name = "GuildMasterResult"
			else
				Ui.text(p, "옮기기 = 그 길드의 길드원이 길드장 · 지금 길드장은 길드원으로.", 0, y + 76, w, { color = C.off })
				Ui.text(p, "되돌리기 = 길드 기록의 전 길드장에게 · 지금 길드장은 전 직위로.", 0, y + 90, w, { color = C.off })
				Ui.text(p, "새 길드장을 비우고 옮기기 = 바꾸지 않고 지금 · 전 길드장만 본다.", 0, y + 104, w, { color = C.off })
			end
		elseif tab == "event" then
			-- 겨울 · 크리스마스 시험(2026-11-28 사용자: "이벤트로 얻어지는 모든건 내가 어드민기능으로 그냥 획득해볼수 있어야해 그래야 테스트를하니까"):
			--  「물품 모두 받기」 = 겨울 이벤트(상점 · 패스 · 여정 · 버닝) · 크리스마스 선물의 탈것 · 펫 · 데미지 스킨 · 말풍선 · 이름표(계정) · 칭호(이 캐릭터) — 서버 World.winterAdmin
			y = row(p, y, "겨울 이벤트", {
				{ text = "물품 모두 받기", id = "wnAll", w = 96, main = true, on = function() ask("wnAll") end },
				{ text = "눈꽃 +1,000", id = "wnCoin1000", w = 76, on = function() ask("wnCoin", nil, nil, 1000) end },
				{ text = "눈꽃 +10,000", id = "wnCoin10000", w = 84, on = function() ask("wnCoin", nil, nil, 10000) end },
			})
			y = row(p, y, "겨울 패스", {
				{ text = "프리미엄 켜기", id = "wnPrem", w = 90, on = function() ask("wnPass", "prem") end },
				{ text = "마지막 단계로", id = "wnMax", w = 90, on = function() ask("wnPass", "max") end },
			})
			-- 산타 레이드(2026-12-21 S829b — server santaRaid.luau World.santaEnter): 마을에서 누르면 산타의 눈밭에 바로 들어간다(날짜와 상관없이 · 혼자 · 보상은 진짜)
			-- 크리스마스 0시 인사(2026-12-24 S852 — server greet.luau): 12월 25일 0시에 저절로 나간다. 「나에게만」 = 글과 쿠폰을 미리 본다 · 「모두에게」 = 지금 보낸다(두 번 눌러야 나간다 — 되돌릴 수 없다)
			y = row(p, y, "크리스마스", {
				{ text = "산타 레이드 입장", id = "santaCall", w = 104, on = function() ask("santa") end },
			})
			-- 0시 인사(2026-12-24 S852 크리스마스 · 2026-12-30 S916 새해): 서버가 아직 끝나지 않은 첫 인사를 고른다(지금 = 2027년 1월 1일 0시의 새해 인사)
			y = row(p, y, "0시 인사", {
				{ text = "0시 인사 나에게만", id = "greetMe", w = 108, on = function() ask("greet", "me") end },
				{ text = "0시 인사 모두에게", id = "greetAll", w = 108, on = function()
					if os.clock() - greetAt > AdminWindow.GREET_SURE then
						greetAt = os.clock()
						status:set("지금 모든 서버에 인사와 선물을 보낸다 — 한 번 더 누르면 나간다")
						status:color(C.gold)
						return
					end
					greetAt = -math.huge
					ask("greet", "all")
				end },
			})
			-- 병아리 지원(2026-12-05 S649 — sim/chick.luau): 이 캐릭터를 병아리로(새 기록) · 출석 한 칸 · 기록 지우기
			y = row(p, y, "병아리 지원", {
				{ text = "병아리로", id = "ckOn", w = 70, on = function() ask("ckOn") end },
				{ text = "출석 +1", id = "ckDay", w = 60, on = function() ask("ckDay") end },
				{ text = "기록 지우기", id = "ckOff", w = 80, on = function() ask("ckOff") end },
			})
			Ui.text(p, "받은 것은 이 계정에 남는다 · 날짜 미리 보기 = 이벤트 창 맨 아래", 0, y, w, { color = C.off })
			y += 18
			-- 기간 이벤트의 사탕(2026-10-29 사용자: "나 어드민 호박사탕 지급 탭 만들어주고"): 나에게 · 닉네임에게 — 서버가 이 서버에 있으면 바로 · 다른 서버에 있으면 곧 ·
			--  접속하지 않았으면 다음에 그 캐릭터로 들어올 때(server/lune/modules/gifts.luau). 이벤트가 닫혀 있어도 준다(상점은 기간에만 열린다)
			local EventMod = require(lune.sim.event)
			local evs = EventMod.DATA.list
			eventPick = math.clamp(eventPick, 1, math.max(1, #evs))
			local e = evs[eventPick]
			if not e then
				Ui.text(p, "이벤트가 없다", 0, 6, w, { color = C.off })
				return
			end
			local evButtons = {}
			for i, q in evs do
				table.insert(evButtons, { text = q.name, id = "ev_" .. q.id, w = 80, main = i == eventPick, on = function()
					eventPick = i
					view.draw()
				end })
			end
			y = row(p, y, "이벤트", evButtons)
			local candyShown = e.candy.id
			for _, g in ITEMS.GOODS do
				if g.id == e.candy.id then
					candyShown = g.name
				end
			end
			local open = EventMod.on(e.id)
			Ui.text(p, ("%s · %s"):format(candyShown, if open then "지금 열림" else "지금 닫힘"), 82, y - 2, w - 82, { color = if open then C.green else C.off })
			y += 18
			local mine = {}
			for _, n in AdminWindow.CANDY_ME do
				table.insert(mine, { text = "+" .. Format.comma(n), id = "candyMe" .. n, w = 52, on = function() ask("candy", e.id, "", n) end })
			end
			table.insert(mine, { text = "모두 빼기", id = "candyClear", w = 64, on = function() ask("candyClear", e.id) end })
			y = row(p, y, "나에게", mine)
			Ui.text(p, "닉네임", 0, y + 6, 78, { color = C.dim })
			local field = Ui.field(p, 82, y, w - 82, 22, "받을 사람의 닉네임")
			field.Name = "CandyInput"
			field.Text = candyName
			field:GetPropertyChangedSignal("Text"):Connect(function()
				candyName = field.Text
			end)
			y += 28
			local to = {}
			for _, n in AdminWindow.CANDY_TO do
				table.insert(to, { text = "+" .. Format.comma(n), id = "candyTo" .. n, w = 52, on = function() ask("candy", e.id, field.Text, n) end })
			end
			y = row(p, y, "닉네임에게", to)
			Ui.text(p, "이 서버에 있으면 바로 · 다른 서버에 있으면 곧 받는다.", 0, y + 4, w, { color = C.off })
			Ui.text(p, "접속하지 않았으면 다음에 그 캐릭터로 들어올 때 받는다.", 0, y + 18, w, { color = C.off })
			Ui.text(p, "받는 사람의 화면 위에 「운영자의 선물」 알림이 뜬다.", 0, y + 32, w, { color = C.off })
		elseif tab == "dps" and dpsView ~= "guild" then
			-- 밸런스 근거(2026-11-29 사용자 "밸런스 근거 수집좋다" — shared sim/statLog.luau · 서버 onAdmin "stat"):
			--  「인구」 = 이번 주에 논 캐릭터(처음 들어온 때의 레벨 구간) · 「레벨 시간」 = 그 구간에서 레벨 하나에 걸린 평균 분(논 시간) — 직업 다섯 x 레벨 구간 여섯 + 합
			local Stat = require(lune.sim.statLog)
			local sg = if statGot and statGot.view == dpsView then statGot else { back = 0, view = dpsView, rows = {} }
			y = row(p, y, "주 · 보기", AdminWindow.dpsViews(sg.back, dpsView, function(back)
				view.statAsk(back, dpsView)
			end, function(which)
				dpsView = which
				if which == "guild" then
					view.dpsAsk(sg.back, nil, 1)
				else
					view.statAsk(sg.back, which)
				end
			end, sg.maxBack))
			local COL = AdminWindow.STAT_COL
			local function cells(yy: number, list, colors)
				for i, text in list do
					local c = if typeof(colors) == "table" then colors[i] else colors
					Ui.text(p, text, COL[i][1], yy, COL[i][2], { color = c, align = if i == 1 then "left" else "right" })
				end
			end
			local head = { "직업" }
			for _, b in Stat.BANDS do
				table.insert(head, ("%d~%d"):format(b[1], b[2]))
			end
			table.insert(head, if dpsView == "lvt" then "전체" else "합")
			cells(y, head, C.dim)
			y += 14
			for _, id in CLASSES.order do
				local r = sg.rows and sg.rows[id]
				local list, colors = { CLASSES.classes[id].name }, { C.text }
				for i = 1, #Stat.BANDS do
					if dpsView == "lvt" then
						local cell = r and r.cells and r.cells[i]
						table.insert(list, Stat.minText(cell and cell.min))
						table.insert(colors, if cell and (cell.n or 0) >= Stat.FEW then C.text else C.dim)
					else
						table.insert(list, Format.comma(r and r.cells and r.cells[i] or 0))
						table.insert(colors, C.text)
					end
				end
				if dpsView == "lvt" then
					local t = r and r.total
					table.insert(list, Stat.minText(t and t.min))
					table.insert(colors, if t and (t.n or 0) >= Stat.FEW then C.accent else C.dim)
				else
					table.insert(list, Format.comma(r and r.total or 0))
					table.insert(colors, C.accent)
				end
				cells(y, list, colors)
				y += 14
			end
			Ui.line(p, 0, y + 2, w)
			y += 8
			if dpsView == "lvt" then
				Ui.text(p, ("칸 = 그 레벨 구간에서 레벨 하나에 걸린 평균 시간(분 · 그 캐릭터로 논 시간). 흐린 칸 = 레벨업 %d번 미만이라 아직 믿기 어려운 값."):format(Stat.FEW), 0, y, w, { color = C.off, lines = 2 })
				y += 28
				Ui.text(p, "한 번에 한 레벨씩 오른 것만 센다 · 이 판 뒤의 첫 레벨업은 시계를 걸기만 한다 · 관리자 · 손님은 빼고.", 0, y, w, { color = C.off, lines = 2 })
			else
				Ui.text(p, "그 주(목요일 0시부터)에 한 번이라도 들어온 캐릭터를, 그 주에 처음 들어온 때의 레벨 구간에 한 번 센다. 관리자 · 손님은 빼고.", 0, y, w, { color = C.off, lines = 2 })
				y += 28
				Ui.text(p, if sg.back == -1 then "「모든 주」 = 주마다 센 수의 합(여러 주에 논 캐릭터는 그 주의 수만큼 센다)." else "직업마다 지금 몇 명이 어느 구간에서 노는지 — 「계정」 탭의 직업별 인구는 만든 캐릭터 모두를 센다.", 0, y, w, { color = C.off, lines = 2 })
			end
		elseif tab == "dps" then
			-- 길드 보스 기록(2026-11-25 사용자: "이제 최선의 dps 를 계속 길드보스 허수아비로 치잖아 이걸 다 수집해서 이게 약간 밸런스지표로 삼으면되는거야 …
			--  어떤 스펙에서 어느정도 dps 가 나오는지 정확하게 파악할수있는거지") — 길드 보스 한 판(60초)이 끝날 때마다 서버가 한 줄씩 모은 것(shared sim/dpsLog.luau).
			--  위 = 다섯 직업의 요약(그 주) · 아래 = 고른 직업의 기록(전투력 높은 차례 · 한 쪽에 여덟 줄)
			if not dpsAsked then
				view.dpsAsk(0, nil, 1)
			end
			local got = dpsGot or { back = 0, class = CLASSES.order[1], sum = {}, rows = {}, pages = 1, page = 1 }
			y = row(p, y, "주 · 보기", AdminWindow.dpsViews(got.back, "guild", function(back)
				view.dpsAsk(back, got.class, 1)
			end, function(which)
				dpsView = which
				if which == "guild" then
					view.dpsAsk(got.back, got.class, 1)
				else
					view.statAsk(got.back, which)
				end
			end, got.maxBack))
			local cs = {}
			for _, id in CLASSES.order do
				table.insert(cs, { text = CLASSES.classes[id].name, id = "dpsClass_" .. id, w = 64, main = got.class == id, on = function() view.dpsAsk(got.back, id, 1) end })
			end
			y = row(p, y, "직업", cs)
			-- 요약: 직업 · 기록 수 · 평균 DPS · 최고 DPS · 평균 전투력 · 전투력 1당 DPS
			local COL = AdminWindow.DPS_COL
			local function cells(yy: number, list, color)
				for i, text in list do
					Ui.text(p, text, COL[i][1], yy, COL[i][2], { color = color, align = if i == 1 then "left" else "right" })
				end
			end
			cells(y, { "직업", "기록 수", "평균 DPS", "최고 DPS", "평균 전투력", "전투력당" }, C.dim)
			y += 14
			for _, id in CLASSES.order do
				local sm = got.sum[id] or { n = 0, avg = 0, top = 0, pw = 0, per = 0 }
				cells(y, { CLASSES.classes[id].name, tostring(sm.n), Format.comma(sm.avg), Format.comma(sm.top), Format.comma(sm.pw), ("%.1f"):format(sm.per) }, if id == got.class then C.accent else C.text)
				y += 14
			end
			Ui.line(p, 0, y + 3, w)
			y += 8
			-- 고른 직업의 기록: Lv · 전투력 · 무기★ · 방어구★(넷의 합) · 각성 · DPS · 전투력 1당
			local COL2 = AdminWindow.DPS_COL2
			local function cells2(yy: number, list, color)
				for i, text in list do
					Ui.text(p, text, COL2[i][1], yy, COL2[i][2], { color = color, align = "right" })
				end
			end
			cells2(y, { "Lv", "전투력", "무기★", "방어구★", "각성", "DPS", "전투력당" }, C.dim)
			y += 14
			local rowsTop = y
			if #got.rows == 0 then
				Ui.text(p, "이 주에 이 직업의 기록이 없다", 0, y, w, { color = C.off })
			end
			for _, r in got.rows do
				cells2(y, { tostring(r.lv or 0), Format.comma(r.pw or 0), tostring(r.ws or 0), tostring(r.as or 0), if r.aw == 1 then "O" else "-", Format.comma(r.d or 0), ("%.1f"):format(if (r.pw or 0) > 0 then r.d / r.pw else 0) }, C.text)
				y += 14
			end
			local py = rowsTop + require(lune.sim.dpsLog).PER * 14 + 2 -- (쪽 줄은 늘 같은 자리 — 그 쪽의 줄 수가 달라도 · 2 x 28 + 84 + 8 + 14 + 112 + 2 = 276: 단추 20까지 296 ≤ 쪽의 높이 308)
			Ui.text(p, ("%d / %d쪽"):format(got.page, got.pages), 0, py + 5, 80, { color = C.dim })
			Ui.text(p, if got.back == -1 then "캐릭터마다 주마다의 최고 기록 한 줄" else "캐릭터마다 그 주의 최고 기록 한 줄", 84, py + 5, w - 124 - 88, { color = C.off })
			Ui.button(p, "이전 쪽", w - 124, py, 60, function()
				if got.page > 1 then
					view.dpsAsk(got.back, got.class, got.page - 1)
				end
			end, { h = 20, font = "small" }).frame.Name = "Do_dpsPrev"
			Ui.button(p, "다음 쪽", w - 60, py, 60, function()
				if got.page < got.pages then
					view.dpsAsk(got.back, got.class, got.page + 1)
				end
			end, { h = 20, font = "small" }).frame.Name = "Do_dpsNext"
		elseif tab == "boss" then
			-- 레이드 보스 기록(2026-11-29 사용자: "보스에서 찍히는 dps도 수집해야하고 우리가 밸런스패치할수있는 근거자료를 계속수집해야해 다른 상용rpg처럼") —
			--  주간 보스(노말 · 하드 · 연습)의 싸움이 끝날 때마다 서버가 모은 것(shared sim/bossLog.luau · 서버 World.bossLog).
			--  위 = 주 · 난이도 · 보스 · 보기. 「요약」 = 판의 숫자 두 줄 + 다섯 직업(기록 수 · 평균 / 최고 DPS · 평균 전투력 · 가장 큰 스킬의 몫) + 격파한 캐릭터의 직업 · 파티의 인원.
			--  직업을 고르면 = 그 직업의 스킬 몫(보스에게 넣은 피해) + 캐릭터마다의 줄(그 주의 가장 높은 것 · 전투력 높은 차례 · 한 쪽에 Boss.PER줄)
			local Weekly = require(lune.sim.weekly)
			local BossLog = require(lune.sim.bossLog)
			local first = Weekly.DATA.bosses[1].id
			if not bossAsked then
				view.bossAsk(0, first, Weekly.MODES[1], nil, 1)
			end
			local got = bossGot or { back = 0, boss = first, mode = Weekly.MODES[1], class = nil, run = BossLog.runView(nil), sum = {}, top = {}, rows = {}, pages = 1, page = 1, sk = {} }
			local rv = got.run or BossLog.runView(nil)
			local top = AdminWindow.weekButtons("bossWeek", got.back, got.maxBack, function(back)
				view.bossAsk(back, got.boss, got.mode, got.class, 1)
			end)
			for _, m in Weekly.MODES do
				table.insert(top, { text = AdminWindow.MODE_NAME[m] or m, id = "bossMode_" .. m, w = 50, main = got.mode == m, on = function() view.bossAsk(got.back, got.boss, m, got.class, 1) end })
			end
			y = row(p, y, "주 · 난이도", top)
			local bs = {}
			-- (2026-12-04 S625 — 보스가 열넷이 되어 전체 이름으로는 영문에서 줄이 하나 더 생겨 아래 표가 창 밖으로 밀렸다: 「성장 → 보스전」 줄과 같은 짧은 이름 · 없으면 전체 이름)
			local SHORT = AdminWindow.BOSS_SHORT
			for _, b in Weekly.DATA.bosses do
				local bt = SHORT[b.id] or b.name
				table.insert(bs, { text = bt, id = "bossPick_" .. b.id, w = math.max(40, 16 + 12 * (utf8.len(bt) or #bt)), main = got.boss == b.id, on = function() view.bossAsk(got.back, b.id, got.mode, got.class, 1) end })
			end
			y = row(p, y, "보스", bs)
			local vs = { { text = "요약", id = "bossView_sum", w = 44, main = got.class == nil, on = function() view.bossAsk(got.back, got.boss, got.mode, nil, 1) end } }
			for _, id in CLASSES.order do
				table.insert(vs, { text = CLASSES.classes[id].name, id = "bossView_" .. id, w = 44, main = got.class == id, on = function() view.bossAsk(got.back, got.boss, got.mode, id, 1) end })
			end
			y = row(p, y, "보기", vs)
			local function pct(x: number): number
				return math.floor((tonumber(x) or 0) * 100 + 0.5)
			end
			if got.class == nil then
				-- 판의 숫자(그 주 · 그 보스 · 그 난이도 — 연습도 센다)
				Ui.text(p, ("도전 %d판 · 격파 %d판(%d%%) · 시간 초과 %d · 포기 %d · 그중 연습 격파 %d"):format(rv.tries, rv.clears, pct(rv.rate), rv.fails, rv.quits, rv.practice), 0, y, w, { color = C.text })
				y += 14
				Ui.text(p, ("격파 시간 평균 %s · 가장 빠름 %s · 한 판의 쓰러짐 %s번 · 평균 %s명"):format(BossLog.clock(rv.avg), BossLog.clock(rv.best), ("%.1f"):format(rv.deaths), ("%.1f"):format(rv.party)), 0, y, w, { color = C.text })
				y += 16
				local COL = AdminWindow.BOSS_SUM
				local function cells(yy: number, list, color)
					for i, text in list do
						local pad = if i == #COL then 10 else 0 -- (마지막 칸은 왼쪽 맞춤 — 앞 칸의 숫자와 붙지 않게)
						Ui.text(p, text, COL[i][1] + pad, yy, COL[i][2] - pad, { color = color, align = if i == 1 or i == #COL then "left" else "right" })
					end
				end
				-- 다섯 직업: 기록 수(캐릭터마다 가장 높은 한 줄) · 격파(그 자리에 있던 그 직업의 캐릭터 — 손님도 센다) · DPS · 전투력 · 가장 큰 스킬의 몫
				cells(y, { "직업", "기록 수", "격파", "평균 DPS", "최고 DPS", "평균 전투력", "가장 큰 스킬" }, C.dim)
				y += 14
				for _, id in CLASSES.order do
					local sm = got.sum[id] or { n = 0, avg = 0, top = 0, pw = 0, per = 0 }
					local tp = got.top and got.top[id]
					local skill = if typeof(tp) == "table" then ("%s %d%%"):format(AdminWindow.skillName(tp[1]), pct(tp[2])) else "-"
					cells(y, { CLASSES.classes[id].name, Format.comma(sm.n), Format.comma((rv.cc and rv.cc[id]) or 0), Format.comma(sm.avg), Format.comma(sm.top), Format.comma(sm.pw), skill }, C.text)
					y += 14
				end
				Ui.line(p, 0, y + 2, w)
				y += 6
				-- 격파한 파티의 인원
				local np = {}
				for i = 1, BossLog.PARTY do
					table.insert(np, ("%d명 %d판"):format(i, (rv.np and rv.np[i]) or 0))
				end
				Ui.text(p, "격파한 파티", 0, y, 96, { color = C.dim })
				Ui.text(p, table.concat(np, " · "), 96, y, w - 96, { color = C.text })
				y += 14
				-- 쓰러짐이 많은 패턴(2026-11-29 — 그 주 · 그 난이도의 모든 판: 격파 · 시간 초과 · 포기 — 셋까지)
				local deadly = {}
				for i, e in rv.dp or {} do
					local one = ("%s %d"):format(AdminWindow.causeName(got.boss, e[1]), e[2])
					-- (칸에 드는 만큼만 — 영문의 패턴 이름은 길다: 첫째는 늘 · 셋까지)
					if i > 3 or (#deadly > 0 and Ui.measure(table.concat(deadly, " · ") .. " · " .. one) > w - 96) then
						break
					end
					table.insert(deadly, one)
				end
				Ui.text(p, "쓰러뜨린 패턴", 0, y, 96, { color = C.dim })
				Ui.text(p, if #deadly > 0 then table.concat(deadly, " · ") else "-", 96, y, w - 96, { color = C.text })
			else
				-- 그 직업의 스킬 몫(그 주의 격파 모두 — 보스에게 넣은 피해. 「그 밖」 = 시간 차를 둔 분신 · 독처럼 기술 밖의 타)
				local parts = {}
				for _, e in got.sk or {} do
					table.insert(parts, ("%s %d%%"):format(AdminWindow.skillName(e[1]), pct(e[2])))
				end
				Ui.text(p, "스킬의 몫", 0, y, 78, { color = C.dim })
				Ui.text(p, if #parts > 0 then table.concat(parts, " · ") else "-", 82, y, w - 82, { color = C.text, lines = 2 })
				y += 28
				local COL = AdminWindow.BOSS_COL
				local function cells(yy: number, list, color)
					for i, text in list do
						Ui.text(p, text, COL[i][1], yy, COL[i][2], { color = color, align = "right" })
					end
				end
				cells(y, { "Lv", "전투력", "무기★", "방어구★", "각성", "인원", "시간", "DPS", "전투력당" }, C.dim)
				y += 14
				local rowsTop = y
				if #(got.rows or {}) == 0 then
					Ui.text(p, "이 주에 이 직업의 격파 기록이 없다", 0, y, w, { color = C.off })
				end
				for _, r in got.rows or {} do
					cells(y, { tostring(r.lv or 0), Format.comma(r.pw or 0), tostring(r.ws or 0), tostring(r.as or 0), if r.aw == 1 then "예" else "-", tostring(r.n or 1), BossLog.clock(r.s or 0), Format.comma(r.d or 0), ("%.1f"):format(if (r.pw or 0) > 0 then (r.d or 0) / r.pw else 0) }, if r.p == 1 then C.dim else C.text)
					y += 14
				end
				local py = rowsTop + BossLog.PER * 14 + 2 -- (쪽 줄은 늘 같은 자리)
				Ui.text(p, ("%d / %d쪽"):format(got.page or 1, got.pages or 1), 0, py + 5, 80, { color = C.dim })
				Ui.text(p, "흐린 줄 = 연습", 84, py + 5, w - 124 - 88, { color = C.off })
				Ui.button(p, "이전 쪽", w - 124, py, 60, function()
					if (got.page or 1) > 1 then
						view.bossAsk(got.back, got.boss, got.mode, got.class, got.page - 1)
					end
				end, { h = 20, font = "small" }).frame.Name = "Do_bossPrev"
				Ui.button(p, "다음 쪽", w - 60, py, 60, function()
					if (got.page or 1) < (got.pages or 1) then
						view.bossAsk(got.back, got.boss, got.mode, got.class, got.page + 1)
					end
				end, { h = 20, font = "small" }).frame.Name = "Do_bossNext"
			end
		elseif tab == "comp" then
			-- 겹침 보상 보내기(2026-11-10 사용자: "이미 샀는데 증발된사람들한테 소급적용 해줘야해 이미 날아간사람은 사기를당한거잖아 돈관련된건 철저하게해야해"):
			--  뽑기 상자에서 가진 것이 나와 윤슬 조각으로 바뀌었던 사람(S386 ~ S393)에게 — 무엇이 겹쳤는지는 저장되지 않아, 받은 사람이 그 상자에서 나온 가진 것을 골라 하나 더 받는다
			--  (서버 world.luau onAdmin "dupfix" → 달빛 상점 선물 상자 → sim/cash.luau dupfix · 가방 「캐시」 탭의 「겹침 보상 받기」)
			local BMD = require(lune.data["bm.generated"])
			local Gacha = require(lune.sim.gacha)
			local boxes = {}
			for _, pr in BMD.products do
				if Gacha.box(pr.id) then
					table.insert(boxes, pr)
				end
			end
			local F = AdminWindow.fix
			F.box = math.clamp(F.box, 1, math.max(1, #boxes))
			local boxButtons = {}
			for i, pr in boxes do
				table.insert(boxButtons, { text = pr.name, id = "fixBox_" .. pr.id, w = 80, main = i == F.box, on = function()
					F.box = i
					view.draw()
				end })
			end
			y = row(p, y, "상자", boxButtons)
			Ui.text(p, "닉네임", 0, y + 6, 78, { color = C.dim })
			local field = Ui.field(p, 82, y, w - 82, 22, "받을 사람의 닉네임(비우면 나)")
			field.Name = "FixInput"
			field.Text = F.name
			field:GetPropertyChangedSignal("Text"):Connect(function()
				F.name = field.Text
			end)
			y += 28
			local sendButtons = {}
			for _, n in AdminWindow.FIX_N do
				table.insert(sendButtons, { text = ("%d번"):format(n), id = "fixSend" .. n, w = 44, on = function()
					local pr = boxes[F.box]
					if pr then
						ask("dupfix", pr.id, field.Text, n)
					end
				end })
			end
			y = row(p, y, "보내기", sendButtons)
			-- 조회(2026-11-10 사용자 "정확히 파악해야 내가 보상을하지"): 그 닉네임의 상자마다 산 수(로블록스 판매 기록) · 가진 수 · 사라진 수 · 준 수 — 서버가 셈만 한다
			y = row(p, y, "조회", { { text = "바로잡기 보기", id = "fixLook", w = 100, on = function()
				ask("dupfixLook", field.Text, nil, nil, function(got)
					if alive and typeof(got) == "table" then
						F.look = { head = tostring(got.msg or ""), lines = if typeof(got.lines) == "table" then got.lines else {} }
						if tab == "comp" then
							view.draw()
						end
					end
				end)
			end } })
			if F.look then
				Ui.text(p, F.look.head, 0, y, w, { color = C.text })
				y += 14
				for i, line in F.look.lines do
					if i > 6 then
						break -- (상자는 다섯 + 남은 것 한 줄)
					end
					Ui.text(p, line, 0, y, w, { color = C.green })
					y += 14
				end
				y += 4
			end
			Ui.text(p, "상자를 산 사람: 들어오면 저절로 받은 것을 거두고 안 연 상자(산 수 + 3) · 선택 상자.", 0, y, w, { color = C.off })
			Ui.text(p, "보내기 = 그 사람의 「보관함」에 그 상자의 선택 상자(하나를 골라 받는다).", 0, y + 14, w, { color = C.off })
		elseif tab == "acct" then
			-- 쿠폰 기록 지우기(2026-10-21 사용자: "쿠폰 기록을 초기화해줘 쿠폰등록하는것부터 영상을찍어야해") — 내 계정의 쓴 쿠폰 · 쿠폰 펫 · 쿠폰 탈것을 지운다(서버의 CashServer.resetCoupons)
			y = row(p, y, "쿠폰", { { text = "쓴 기록 지우기", id = "couponReset", w = 110, on = function() ask("coupons") end } })
			Ui.text(p, "쓴 쿠폰 기록과 쿠폰으로 받은 펫을 지운다.", 0, y + 4, w, { color = C.off })
			-- (2026-11-27: 둘째 줄 「쿠폰을 처음 넣는 것부터 다시 해 볼 때 — 메뉴 → 「쿠폰」.」을 뺐다 — 눈꽃 여정의 칭호 다섯으로 칭호 줄이 늘어 아래 「순위 사슴」이 창 밖으로 밀렸다(시험 30))
			y += 22
			-- 직업별 인구(2026-11-21 사용자: "지금 직업별 인구수 말해줘"): 이 판 이후 접속한 캐릭터의 직업마다의 수를 아래 줄에 적는다(서버 world.luau onAdmin "census")
			y = row(p, y, "인구", { { text = "직업별 인구", id = "census", w = 96, on = function() ask("census") end } })
			-- 확성기(2026-10-21 사용자: "모든 서버에 확성기로 말할수있나? 어드민기능으로 확성기같은게 필요한데"): 적고 「보내기」(또는 Enter) → 모든 서버의 모두에게
			--  화면 위 큰 알림 「공지」 + 채팅 알림 글(서버가 글을 거른 뒤 — server/lune/modules/megaphone.luau · 80자까지 · 5초에 한 번)
			Ui.text(p, "확성기", 0, y + 6, 78, { color = C.dim })
			local SENDW = 64
			local field = Ui.field(p, 82, y, w - 82 - SENDW - 4, 22, "모든 서버에 보낼 글(80자까지)")
			field.Name = "MegaphoneInput"
			local function send()
				ask("megaphone", field.Text, nil, nil, function(got)
					if typeof(got) == "table" and got.ok then
						field.Text = "" -- 보냈으면 비운다(못 보냈으면 적은 글을 그대로 둔다)
					end
				end)
			end
			Ui.button(p, "보내기", w - SENDW, y, SENDW, send, { h = 22, main = true }).frame.Name = "Do_megaphone"
			field.FocusLost:Connect(function(enter: boolean)
				if enter then
					send()
				end
			end)
			Ui.text(p, "지금 돌아가는 모든 서버의 모두에게 — 화면 위 큰 알림 「공지」 + 채팅.", 0, y + 28, w, { color = C.off })
			y += 48
			-- 칭호 넣어 보기(2026-10-26 사용자: "나 어드민으로 껴볼수있게 해야지 난디자인을 봐야하는데"): 칭호마다 단추 하나(받고 바로 단다) · 「빼기」 = 모두 뺀다. 이 캐릭터에만(세계 기록은 그대로)
			local TitlesMod = require(game:GetService("ReplicatedStorage").shared.lune.sim.titles)
			-- 칭호가 셋(운영자 · 최초의 계승자 · 만월의 계승자)이라 한 줄에 칭호만 · 「빼기」는 다음 줄(운영자 칭호는 관리자에게 늘 있어 빼기 = 떼기만)
			-- 2026-10-27: 직업마다의 「가장 앞선 자」 다섯이 더해져 단추가 여덟이 되자 줄이 셋으로 접혀 아래 「순위 사슴」이 창 밖으로 밀렸다(시험 30)
			--   → 직업 칭호 다섯은 단추 하나(누를 때마다 다음 직업의 것을 받아 단다 — 색을 차례로 본다) · 「모두 빼기」도 같은 줄에
			local list, firsts, caps = {}, {}, {}
			-- (2026-11-28: 겨울 이벤트의 칭호(열둘)는 여기서 빼고 「이벤트」 탭의 「물품 모두 받기」로 — 칭호가 셋 더 늘어 「순위 사슴」이 다시 창 밖으로 밀렸다(시험 30))
			local winterTitle = {}
			for _, q in require(game:GetService("ReplicatedStorage").shared.lune.data["winter.generated"]).event.titles or {} do
				winterTitle[q.id] = true
			end
			for _, q in require(game:GetService("ReplicatedStorage").shared.lune.data["seol.generated"]).folk.titles do -- (민속놀이의 칭호 넷 — 2026-12-23 S846: 같은 까닭)
				winterTitle[q.id] = true
			end
			for _, q in require(game:GetService("ReplicatedStorage").shared.lune.data["yut.generated"]).titles or {} do -- (윷놀이의 칭호 둘 — 윷놀이가 「설날 대축제」에서 다시 열려 목록에 들어왔다)
				winterTitle[q.id] = true
			end
			for _, t in TitlesMod.LIST do
				if winterTitle[t.id] then
					continue
				elseif t.rule == "classFirst" then
					table.insert(firsts, t)
				elseif t.rule == "cap" then
					-- (2026-12-18 S804: Lv.200 다섯 사람의 칭호가 다섯이 되어(그 전 둘) 줄이 늘어 「순위 사슴」이 창 밖으로 밀렸다(시험 30)
					--   → 순위마다 짧은 단추 「1등」 ~ 「5등」(번역 열쇠 「{n}등」)을 「모두 빼기」 앞에 — 다섯 모두 보인다 · 누르면 그 칭호를 받아 단다 · 따로 한 줄로 두면 한 줄이 더 늘어 다시 밀린다)
					table.insert(caps, t)
				else
					-- (2026-11-27: 눈꽃 여정의 칭호 다섯이 더해져 줄이 늘어 「순위 사슴」이 창 밖으로 밀렸다(시험 30) → 칭호 단추는 글에 맞는 폭(그 전 80 고정) — 모두 보이게, 돌려 보기 단추로 묶지 않는다)
				table.insert(list, { text = t.name, id = "title_" .. t.id, on = function() ask("title", t.id) end })
				end
			end
			if #firsts > 0 then
				table.insert(list, { text = firsts[1].name .. " ▸", id = "titleClass", w = 80, on = function()
					AdminWindow.classTitle = (AdminWindow.classTitle or 0) % #firsts + 1
					ask("title", firsts[AdminWindow.classTitle].id)
				end })
			end
			table.sort(caps, function(a, b)
				return (a.rank or 0) < (b.rank or 0)
			end)
			for _, t in caps do
				table.insert(list, { text = Format.fill("{n}등", { n = t.rank }), id = "title_" .. t.id, w = 40, on = function() ask("title", t.id) end })
			end
			table.insert(list, { text = "모두 빼기", id = "titleOff", w = 64, on = function() ask("title", "") end })
			y = row(p, y, "칭호", list)
			-- 순위 사슴(2026-10-26 사용자: "1위는 금은동 다주고 … 그리고 나도 볼수있어야지"): 백금 · 실버 · 동색 사슴을 내 계정에 넣는다 · 뺀다(가방 「캐시」 탭에서 탄다)
			--  2026-12-19 S804g 「순위 선물」(사용자 "지금 그리폰이랑 의자랑 내가 확인해볼수가 없어"): Lv.200 금 · 은 · 동 그리폰 · 만월 왕좌 셋도 함께 — 서버 adminOps rankMounts
			y = row(p, y, "순위 선물", {
				{ text = "모두 받기", id = "rankMountsGive", w = 64, on = function() ask("rankMounts", "give") end },
				{ text = "빼기", id = "rankMountsTake", w = 48, on = function() ask("rankMounts", "take") end },
				-- 하드 잔재의 라이딩(2026-12-30 S914 사용자 "잔재 라이딩 어드민기능으로 받을수있게해야해" — 서버 adminOps remnant)
				{ text = "잔재 라이딩 받기", id = "remnantGive", w = 104, main = true, on = function() ask("remnant", "give") end },
				{ text = "빼기", id = "remnantTake", w = 48, on = function() ask("remnant", "take") end },
			})
			Ui.text(p, "칭호 · 순위 선물(사슴 · 그리폰 · 왕좌)을 넣어 본다(가방 「캐시」 탭).", 0, y + 4, w, { color = C.off })
		else
			y = row(p, y, "체력", { { text = "가득 채우기(쓰러졌으면 일어난다)", id = "heal", w = 200, on = function() ask("heal") end } })
			y = row(p, y, "무적", {
				{ text = "켜기", id = "godOn", w = 56, main = on.god == true, on = function() ask("god", true) end },
				{ text = "끄기", id = "godOff", w = 56, main = on.god ~= true, on = function() ask("god", false) end },
			})
			local ds = {}
			for _, v in AdminWindow.DMG do
				table.insert(ds, { text = "x" .. v, id = "dmg" .. v, main = on.dmg == v, on = function() ask("dmg", v) end })
			end
			y = row(p, y, "피해 배율", ds)
			-- 희귀 장신구(2026-10-27): 확률 = 누를 때마다 설계의 값(2%) → 25% → 100% — 내가 든 파티의 격파에만(다른 사람의 격파에는 걸리지 않는다) · 흑수정 마안을 가방에 바로
			local rp = AdminWindow.RARE[AdminWindow.rare]
			y = row(p, y, "희귀 장신구", {
				{ text = if rp == 0 then "확률 기본" else ("확률 %d%%"):format(rp), id = "rare", w = 82, main = rp ~= 0, on = function()
					AdminWindow.rare = AdminWindow.rare % #AdminWindow.RARE + 1
					ask("rare", AdminWindow.RARE[AdminWindow.rare])
				end },
				-- (보스마다 하나 — 2026-10-29 불씨 도둑 두목의 허리띠를 더하며 이름을 짧게: 창의 높이가 정해져 있어 줄이 늘지 않게)
				{ text = "마안 받기", id = "unique", w = 76, on = function() ask("unique", "archer_eye") end }, -- 흑수정 마안(그림자 사수 · 하드)
				{ text = "견장 받기", id = "unique2", w = 76, on = function() ask("unique", "vice_pauldron") end }, -- 검은 맹세 견장(타락한 부단장 · 하드 — 2026-10-28)
				{ text = "허리띠 받기", id = "unique3", w = 84, on = function() ask("unique", "thief_belt") end }, -- 잿불 도적의 허리띠(불씨 도둑 두목 · 하드 — 2026-10-29)
			})
			-- 잠수 방지 날파리(2026-10-28): 2분 기다리지 않고 지금 나에게 부른다(사냥터에서만 — 무적이면 찔려도 피해가 없다)
			y = row(p, y, "날파리", { { text = "지금 부르기", id = "fly", w = 96, on = function() ask("fly") end } })
			-- 보상의 방(2026-10-28): 보스를 잡지 않고 상자를 열어 본다(나 혼자 · 이번 주의 격파를 적지 않는다)
			y = row(p, y, "보상의 방", {
				{ text = "노말", id = "boxN", w = 56, on = function() ask("box", "normal") end },
				{ text = "하드", id = "boxH", w = 56, on = function() ask("box", "hard") end },
			})
			-- 보스의 그림 크기 미리보기(화면 쪽만 — 서버에 묻지 않는다): 받은 동작 그림을 작게 그릴수록 또렷하다. 고른 크기를 알려 주면 설계값(공방 bosses.js의 BOSS_SHOW)으로 굳힌다
			local now = ctx.bossShow and ctx.bossShow() -- 고운 그림이 없으면 nil(이 줄을 그리지 않는다)
			if now then
				local bs = {}
				for _, v in AdminWindow.BOSS_SHOW do
					table.insert(bs, { text = v .. "%", id = "boss" .. v, w = 44, main = now == v, on = function()
						ctx.bossShow(v)
						view.draw()
					end })
				end
				y = row(p, y, "보스 크기", bs)
			end
			Ui.text(p, "배율과 무적은 저장되지 않는다(다시 들어오면 꺼져 있다).", 0, y + 4, w, { color = C.off })
			Ui.text(p, "피해 배율은 보이는 전투력과 순위를 바꾸지 않는다.", 0, y + 18, w, { color = C.off })
			if now then
				Ui.text(p, "보스 크기는 그림만 바꿔 본다(맞는 자리는 그대로).", 0, y + 32, w, { color = C.off })
			end
		end
	end

	-- 내 상태가 오면(레벨 · 배율이 바뀌었다) 다시 그린다
	local last = ""
	function view.refresh(me)
		local a = (me and me.admin) or {}
		local sig = table.concat({ tostring(me and me.level), tostring(me and me.job), tostring(a.xp), tostring(a.dmg), tostring(a.god) }, "|")
		if tab == "cos" then -- 「캐시」 탭: 가진 것 · 쓰는 것이 바뀌었을 때도(탈것에서 내렸다 · 가방에서 갈아 꼈다)
			local parts = { sig, tostring(ctx.cash and ctx.cash()), table.concat((ctx.myPets and ctx.myPets()) or {}, ",") }
			for _, key in { "myRide", "mySkin", "myHorn", "myDskin", "myBubble", "myNtag", "myChair" } do
				table.insert(parts, tostring(ctx[key] and ctx[key]()))
			end
			sig = table.concat(parts, "|")
		end
		if sig ~= last then
			last = sig
			view.draw()
		end
	end

	function view.destroy()
		alive = false
		if page then
			page:Destroy()
			page = nil
		end
	end
	view.refresh(ctx.me())
	return view
end

return AdminWindow
