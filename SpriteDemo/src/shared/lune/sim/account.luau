-- 계정 — 한 사람(Roblox 계정)이 가진 캐릭터들과 그 캐릭터들이 같이 쓰는 창고.
--  사용자 2026-10-10: "처음 접속할때 캐릭터를 선택하고 그 캐릭터를 계속 키우는형식 … 캐릭터 만들기도 있고, 캐릭터 삭제도 있고, 내가 만든 캐릭터 중 하나를 선택해서 접속하는 방식",
--   "창고는 내 계정내의 캐릭터들이 공유하는 창고입니다", "캐릭터 이름은 처음에 생성할때 캐릭터 이름을 짓습니다. 중복확인을하고, 현재처럼 그냥 로블록스의 아이디를 가져와서 사용하지않습니다".
--  여기는 셈만 한다(저장소 · 글 거르기 · 이름 장부는 서버의 것 — server/lune/modules/world.luau · store.luau).
--  계정의 표: { next = 다음 캐릭터 번호, last = 마지막으로 들어간 캐릭터의 번호(없으면 false), chars = { { id, name, class, made, hero = 저장된 캐릭터(sim/hero.luau의 pack — 창고는 빼고) } … }, store = 같이 쓰는 창고(sim/bag.luau의 packStore) }
--  캐릭터의 이름이 ""인 것 = 이름을 짓기 전에 만들어진 캐릭터(계정이 생기기 전의 저장을 옮긴 것) — 들어가기 전에 이름을 지어야 한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local CLASSES = require(lune.data["classes.generated"])
local Market = require(lune.sim.market) -- 경매장에 맡긴 것의 꼴
local Trade = require(script.Parent.trade) -- 1대1 교환(끝나지 않은 교환 · 교환 기록 — 2026-12-24 S853: acct.tr)
local MoonMarket = require(script.Parent.moonMarket) -- 달돈 마켓의 셈(맡긴 것 · 내 거래 — 2026-12-23 S847)
local Attend = require(lune.sim.attend) -- 출석(계정의 것 — 2026-10-15)
local Countdown = require(lune.sim.countdown) -- 겨울 카운트다운의 도장(계정의 것 — 2026-11-24)
local Winter = require(lune.sim.winter) -- 겨울 이벤트 「눈꽃 달밤」의 기록(계정의 것 — 2026-11-24)
local Achieve = require(lune.sim.achieve) -- 업적(계정의 것 — 2026-10-15)
local Titles = require(lune.sim.titles) -- 칭호 창고(계정의 것 — 2026-12-05)
local Invite = require(lune.sim.invite) -- 달빛 동행(친구 초대 — 2026-12-18 S800: acct.iv)
local Chick = require(lune.sim.chick) -- 병아리 지원(계정의 것 — 2026-12-05 S649 · S650: 캐릭터가 없거나 모두 Lv.50 이하인 계정이 새로 만드는 캐릭터)
local Macro = require(lune.sim.macro) -- 매크로 확인(놓친 때 · 보상 멈춤 — 계정에 남는다, 2026-10-23)
local Cash = require(lune.sim.cash) -- 유료 상품(구매 보관함 · 처리한 결제 · 주간 수 · 사서 늘린 칸 — 2026-10-20)
local NAMES = require(lune.data["names.generated"]) -- 이름의 규칙(공방의 js/lune/design/names.js)
local NameChars = require(lune.sim.nameChars) -- 이름에 쓸 수 있는 글자(한글 · 영문 · 숫자 · 일본어 — 2026-12-07 S666)
local SOUND = require(lune.data["ui.generated"]).layout.sound -- 소리 설정의 칸 수(steps) · 처음 크기(start)
local N = require(lune.config.numbers) -- 레벨의 필요 경험치(xpCut — 아래 Account.XPCUT_ID)
local BcFix = require(lune.sim.bcFix) -- 검은 발톱의 보상을 바뀐 보상으로(2026-12-11 S724 — 들어올 때 한 번: 서리 주화를 화심 장비에 쓴 만큼 돌려준다)

local Account = {}
Account.VERSION = 1
-- Lv.170 ~ 199의 필요 경험치를 줄였다(2026-12-09 S689 사용자 "170~200 구간 경험치좀 줄이고 적용되면서 비율로 원래 가지고있던 경험치 다 비율맞춰서 적용해주고" —
--  공방 numbers.js XP_CUT: 170 ~ 179 x 0.9 · 180 ~ 189 x 0.85 · 190 ~ 199 x 0.8 · 그 전에는 Lv.160부터 모두 x 1).
--  ★ 가진 경험치는 그대로 둔다(같은 날 사용자 "가지고있는경험치를 없애면 어떻게해") — 필요한 양만 줄어 막대가 그만큼 올라가고, 넘치면 들어올 때 레벨이 오른다(Hero.unpack의 gainXp(0)).
--    (처음 판(커밋 37a8d15)은 저장된 경험치에도 같은 몫을 곱해 줄였다 — 뺐다. 그 판이 퍼블리시되어 줄어든 계정이 있으면 아래 Account.xpCutUndo가 한 번 되돌린다:
--     그 판이 남긴 표시 evGift[XPCUT_ID]가 있는 계정의 Lv.170 ~ 199 경험치 ÷ 그 몫 · 되돌렸다는 표시 evGift[XPBACK_ID] — 접속 선물 칸이라 옛 서버도 그대로 다시 적는다)
Account.XPCUT_ID, Account.XPBACK_ID, Account.XPCUT_YEAR, Account.XPCUT_FROM = "xpcut1209", "xpback1209", 2026, 170
-- 이미 Lv.151 ~ 199인 캐릭터의 보정(2026-12-09 S690 사용자 "보정은 되는거지? … 이미 176을 찍은사람은 보정이 안들어가면 이 패치 이후에 176을 찍은사람보다 더 많은 경험치를 얻고도 같은레벨인거야"
--  → 같은 날 S691 "150이후부터 200이 엄청 빡세 그냥 전체적으로 줄이고, 유저들의 획득한 경험치만큼 레벨보정,경험치 보정을 꼼꼼히 해라" — Lv.150 ~ 199의 곡선을 새로 짰다: config/numbers.luau N.xpNeed):
--  지나온 레벨(150 ~ 지금 레벨 - 1)을 옛 필요량으로 올렸으니 「옛 필요량 - 새 필요량」을 모두 경험치로 더 준다 → 들어올 때(Hero.unpack의 gainXp(0)) 새 필요량대로 레벨이 오르고
--  (능력치 · 스킬 점수도 오른 레벨만큼) 남은 몫이 막대에 = Lv.150부터 번 경험치(지나온 레벨의 옛 필요량 + 막대)를 새 곡선으로 다시 센 것과 같다. 가진 경험치는 하나도 줄지 않는다.
--  옛 필요량 = 퍼블리시된 2026-12-09 전의 곡선(Lv.150부터 1억 5,500만 x 1.149^(L - 150) · Lv.150 ~ 159는 x 0.85 — 그때의 공방 jobs.js XP_TOP · numbers.js XP_CUT)을 여기에 박아 둔다(Account.xpNeedBefore).
--  한 계정에 한 번 — 표시 evGift[XPFIX_ID](접속 선물 칸: 옛 서버도 그대로 다시 적는다) · 새 계정은 처음부터 표시(새 기준으로만 올린다).
--  (S690의 표시 "xpfix1209"(Lv.170부터)는 퍼블리시하지 않았다 — 새 이름표로 바꿨다)
--  ★ S692(같은 날 사용자 "정확히해야지"): Lv.150 위의 곡선은 그 전에도 네 번 바뀌었다 — 레벨마다 「그 레벨을 지난 때의 값」을 냈다(모두 12-01 뒤의 값으로 치면 일찍 지난 사람에게 수십억을 더 준다).
--   그때의 값(공지를 올린 때 — 한국 시각 · 공지 원문 notices.generated):
--    A 11-11 20:21 ~ 23:41  1억 x 1.122^(L - 150)                 (Lv.200을 향한 길 · 그 전은 한 레벨 720억의 벽 — 아무도 넘지 못했다)
--    B 11-11 23:41 ~ 11-27 04:14  1억 5,500만 x 1.122^(L - 150)    (윤슬 호수 준비 S403)
--    C 11-27 04:14 ~ 11-28 00:30  B x 0.85(Lv.150 ~ 159만)        (요구량 15% 줄임 S525)
--    D 11-28 00:30 ~ 12-01 23:03  1억 5,500만 x 1.136^(L - 150) x 0.85(150 ~ 159)   (백석 도성 S539)
--    E 12-01 23:03 ~ 이번 퍼블리시  1억 5,500만 x 1.149^(L - 150) x 0.85(150 ~ 159) = Account.xpNeedBefore (태엽 고원 S573)
--   그 레벨을 언제 지났는가 = 그 네 때의 저장본(로블록스 저장소가 키마다 한 시간에 한 판 · 덮어쓰인 날부터 30일 남긴다 — DataStore:GetVersionAtTimeAsync)의 캐릭터 레벨.
--    서버가 들어올 때 읽는다(Account.xpHist — server world.luau). 값이 오른 때(A→B · C→D · D→E)는 한 시간 앞의 판(그때 덜 지난 것으로 → 비싼 쪽), 내린 때(B→C)는 그때의 판(→ 비싼 쪽) — 덜 주지 않게.
--   읽지 못하면(저장소 오류 · Studio) 모두 E로 친다(S691 그대로 — 넉넉한 쪽). 다시 센 것이 지금보다 낮으면 지금 그대로(줄이지 않는다 — 사용자 "경험치도 자산").
Account.XPFIX_ID = "xpfix150"
-- Lv.195 ~ 199를 한 번 더 줄였다(2026-12-21 S819 사용자 "195~200 구간 좀 완화하고" — config/numbers.luau N.xpNeed의 knee2 · ratio3):
--  이미 Lv.196 ~ 199인 캐릭터는 지나온 레벨(195 ~ 지금 - 1)을 그 전 값(2026-12-09에 퍼블리시된 곡선 — Account.xpNeed1209)으로 올렸으니 「그 전 값 - 새 값」을 경험치로 더 준다.
--  가진 경험치는 그대로(막대가 올라가고, 넘치면 들어올 때 레벨이 오른다). Lv.200은 경험치를 쌓지 않아(Hero.gainXp가 0으로 둔다) 줄 것이 없다.
--  한 계정에 한 번 — 표시 evGift[XPFIX195_ID] · 새 계정은 처음부터 표시. 위 XPFIX_ID(150 보정)를 이번에 함께 하는 계정은 그 보정이 이미 새 곡선으로 센 것이라 더 주지 않고 표시만 한다.
Account.XPFIX195_ID, Account.XP195_FROM = "xpfix195", 195
function Account.xpNeed1209(L: number): number -- 2026-12-09 ~ 12-21의 Lv.178 ~ 199 한 레벨(1억 x 1.138^27에서 한 레벨마다 x1.068 — 그때의 config/numbers.luau와 같은 셈)
	return math.floor(math.floor(100000000 * 1.138 ^ 27 + 0.5) * 1.068 ^ (L - 177) + 0.5)
end
function Account.xpCredit195(level: number): number
	local credit = 0
	for L = Account.XP195_FROM, math.floor(level) - 1 do
		credit += Account.xpNeed1209(L) - N.xpNeed(L)
	end
	return math.max(0, credit)
end
function Account.xpNeedBefore(L: number): number
	return math.floor(155000000 * 1.149 ^ (L - 150) * (if L < 160 then 0.85 else 1) + 0.5)
end
Account.XP_ERA_AT = { 1794408060, 1795720440, 1795793400, 1796133780 } -- A→B 11-11 23:41 · B→C 11-27 04:14 · C→D 11-28 00:30 · D→E 12-01 23:03(한국 시각 · 유닉스 초)
Account.XP_READ_AT = { 1794408060 - 3600, 1795720440, 1795793400 - 3600, 1796133780 - 3600 } -- 저장본을 읽는 때(위 「덜 주지 않게」)
function Account.xpNeedEra(era: number, L: number): number -- era 1 ~ 5 = A ~ E의 한 레벨(그때의 config/numbers.luau와 같은 셈)
	local k = L - 150
	local cut = if L < 160 then 0.85 else 1
	if era == 1 then
		return math.floor(100000000 * 1.122 ^ k + 0.5)
	elseif era == 2 then
		return math.floor(155000000 * 1.122 ^ k + 0.5)
	elseif era == 3 then
		return math.floor(155000000 * 1.122 ^ k * cut + 0.5)
	elseif era == 4 then
		return math.floor(155000000 * 1.136 ^ k * cut + 0.5)
	end
	return Account.xpNeedBefore(L)
end
-- 저장된 계정(아직 풀지 않은 것)에 보정할 캐릭터가 있는가: 표시가 없고 Lv.151 ~ 199인 캐릭터가 있다 → 서버가 저장본을 읽을지 정한다
function Account.xpFixNeeded(data: any): boolean
	if typeof(data) ~= "table" or typeof(data.chars) ~= "table" then
		return false
	end
	if typeof(data.evGift) == "table" and data.evGift[Account.XPFIX_ID] ~= nil then
		return false
	end
	for _, raw in data.chars do
		local h = typeof(raw) == "table" and raw.hero
		if typeof(h) == "table" and typeof(h.level) == "number" and h.level > N.MAX_LEVEL and h.level < N.LEVEL_CAP then
			return true
		end
	end
	return false
end
-- 네 때의 저장본에서 캐릭터마다 레벨을 모은다 — readAt(유닉스 초) → 읽었는가, 그때의 저장(없으면 nil = 그때 계정이 없었다)
--  → { lv = { [1 ~ 4] = { [캐릭터 번호] = 레벨 } } } · 하나라도 읽지 못했으면 { fallback = true }
function Account.xpHist(readAt: (number) -> (boolean, any)): any
	local lv = {}
	for i, at in Account.XP_READ_AT do
		local ok, old = readAt(at)
		if not ok then
			return { fallback = true }
		end
		local m = {}
		if typeof(old) == "table" and typeof(old.chars) == "table" then
			for _, raw in old.chars do
				if typeof(raw) == "table" and typeof(raw.id) == "number" and typeof(raw.hero) == "table" and typeof(raw.hero.level) == "number" then
					m[raw.id] = math.floor(raw.hero.level)
				end
			end
		end
		lv[i] = m
	end
	return { lv = lv }
end
-- 캐릭터 하나의 보정: 지나온 레벨(150 ~ level - 1)마다 「그때 낸 값 - 새 필요량」의 합(0보다 작으면 0) · at = 네 때의 레벨 { [1 ~ 4] = 레벨 }(없으면 모두 E)
function Account.xpCredit(level: number, at: { number }?): number
	local credit = 0
	for L = N.MAX_LEVEL, math.floor(level) - 1 do
		local era = 5
		if at then
			local seen = 0
			for i = 1, 4 do
				seen = math.max(seen, at[i] or 0) -- (뒤의 때일수록 레벨이 낮지 않다)
				if L < seen then
					era = i
					break
				end
			end
		end
		credit += Account.xpNeedEra(era, L) - N.xpNeed(L)
	end
	return math.max(0, credit)
end
-- 처음 판(37a8d15)이 곱한 몫 — 되돌릴 때 쓴다(그 뒤 S690에 Lv.175부터의 필요 경험치를 다시 바꿔 지금의 N.xpCut과 다르다: 그 판의 숫자를 여기에 박아 둔다)
function Account.xpCutOld(L: number): number
	return if L < 180 then 0.9 elseif L < 190 then 0.85 else 0.8
end
Account.MAX = 6 -- 한 계정의 캐릭터 수(내 제안 — 직업 다섯에 하나 더)
-- 이름의 길이: 한글은 한 글자가 2칸, 영문 · 숫자는 1칸 — 모두 4~12칸(한글 2~6자 · 영문 4~12자. 메이플스토리의 셈과 같다)
Account.NAME_MIN, Account.NAME_MAX = NAMES.min, NAMES.max
Account.TEXT = NAMES.text
local MAX_BYTES = 48 -- 이보다 긴 글은 따져 보지도 않는다(한글 여섯 자 = 18바이트)

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

-- 소리 설정 { music = 배경 음악의 크기, sfx = 효과음의 크기(0~steps칸 — 한 칸 10%), on = 모두 켰는가 }. 계정의 것이다(캐릭터를 바꿔도 같다)
--  사용자 2026-10-13: "소리조절 있어야합니다."
function Account.soundDefault()
	return { music = SOUND.start, sfx = SOUND.start, on = true, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" } -- fx · nums = 화면 설정(다른 사람의 스킬 효과 · 피해 숫자 — 2026-10-18) · lang = 언어("auto" 로블록스의 언어 설정을 따른다 · "ko" · "en" — 2026-10-27)
end
Account.BAR_MAX = 5 -- 바로가기 줄의 칸(「전체」 빼고 — 2026-11-13)
-- 받은 것 · 저장된 것의 꼴을 본다: 맞으면 새 표, 아니면 nil
function Account.cleanSound(v: any)
	if typeof(v) ~= "table" or not whole(v.music, 0, SOUND.steps) or not whole(v.sfx, 0, SOUND.steps) or typeof(v.on) ~= "boolean" then
		return nil
	end
	-- 화면(2026-10-18 — 설정 창의 「화면」): fx = 다른 사람의 스킬 효과 · nums = 다른 사람의 피해 숫자를 보일지. 없으면(그 전의 저장) 켜짐 · 참거짓이 아니면 받지 않는다
	if (v.fx ~= nil and typeof(v.fx) ~= "boolean") or (v.nums ~= nil and typeof(v.nums) ~= "boolean") or (v.myNums ~= nil and typeof(v.myNums) ~= "boolean") then -- myNums = 내가 때린 피해 숫자(2026-10-30)
		return nil
	end
	-- 언어(2026-10-27): "auto" · "ko" · "en" · "es" · "th"(2026-12-06 S663) · "ja"(S664)(없으면 — 그 전의 저장 — "auto" · 그 밖의 값은 받지 않는다)
	if v.lang ~= nil and v.lang ~= "auto" and v.lang ~= "ko" and v.lang ~= "en" and v.lang ~= "es" and v.lang ~= "th" and v.lang ~= "ja" and v.lang ~= "zh" --[[ 번체 중국어 — 2026-12-30 S918 ]] then
		return nil
	end
	-- 폰 단추 배치(2026-10-28): "new" · "old" · "bar"(바로가기 — 2026-11-13)(없으면 — 그 전의 저장 — "new" · 그 밖의 값은 받지 않는다)
	if v.touch ~= nil and v.touch ~= "new" and v.touch ~= "old" and v.touch ~= "bar" and v.touch ~= "left" then -- (left = 왼손 배치 · bar = 2026-11-13의 바로가기 — 이제 새 배치로 읽는다)
		return nil
	end
	-- 채팅 창을 옮긴 자리(2026-11-09 — client chat.luau Chat.pos): { x, y } 정수(화면 틀의 점 · ±2000 안) · 꼴이 틀리면 처음 자리(nil)로
	local chat = nil
	if typeof(v.chat) == "table" and whole(v.chat.x, -2000, 2000) and whole(v.chat.y, -2000, 2000) then
		chat = { x = v.chat.x, y = v.chat.y }
	end
	-- 화면 배치(2026-11-12 — client ui/arrange.luau · 창의 제목 줄 끌기): { pc = { [판의 이름] = { x, y } }, touch = { … } } — 이름은 영문 · 숫자 · _ 40자까지 · 기기마다 60개까지 ·
	--  x · y는 정수(±2000) · 꼴이 틀린 줄은 버린다(나머지는 받는다)
	local ui = nil
	if typeof(v.ui) == "table" then
		ui = { pc = {}, touch = {} }
		for _, kind in { "pc", "touch" } do
			local src = v.ui[kind]
			if typeof(src) == "table" then
				local n = 0
				for name, p in src do
					if n >= 60 then
						break
					end
					if typeof(name) == "string" and #name <= 40 and string.match(name, "^[%w_]+$") and typeof(p) == "table" and whole(p.x, -2000, 2000) and whole(p.y, -2000, 2000) then
						-- gw · gh = 옮길 때의 격자(2026-12-21 S831 — 둘 다 100 ~ 4000의 정수일 때만 받는다 · 아니면 없는 것으로)
						local grid = whole(p.gw, 100, 4000) and whole(p.gh, 100, 4000)
						ui[kind][name] = { x = p.x, y = p.y, gw = if grid then p.gw else nil, gh = if grid then p.gh else nil }
						n += 1
					end
				end
			end
		end
	end
	-- 바로가기 줄에 놓은 것(2026-11-13 — 폰 「바로가기」 배치 · 묶음 메뉴의 「바로가기 고치기」): 창의 이름 다섯까지(영문 · 숫자 · _ · @ 20자 · 겹치지 않게) · 꼴이 틀린 것은 버린다 · 없으면 처음 차례
	local bar = nil
	if typeof(v.bar) == "table" then
		bar = {}
		local seen = {}
		for _, id in v.bar do
			if #bar >= Account.BAR_MAX then
				break
			end
			if typeof(id) == "string" and #id <= 20 and string.match(id, "^[%w_@]+$") and id ~= "@all" and not seen[id] then
				seen[id] = true
				table.insert(bar, id)
			end
		end
	end
	-- 마지막으로 본 공지의 번호(2026-11-14 — 메뉴 → 「공지」 · 안 읽은 공지가 있으면 메뉴 칸에 노란 점): 0 ~ 1000000의 정수만
	local notice = if typeof(v.notice) == "number" and v.notice >= 0 and v.notice <= 1000000 and v.notice % 1 == 0 then v.notice else nil
	-- 이름표의 칭호 · 길드를 보일지(2026-11-25 사용자 "설정에 칭호, 길드 이런거 보이게,안보이게 할수있는거 옵션에 넣고"): 끈 것(false)만 남긴다 — 켜짐은 nil(그 전의 저장과 같은 꼴)
	return { music = v.music, sfx = v.sfx, on = v.on, fx = v.fx ~= false, nums = v.nums ~= false, myNums = v.myNums ~= false, lang = v.lang or "auto", touch = v.touch or "new", chat = chat, ui = ui, bar = bar, notice = notice,
		pets = if whole(v.pets, 1, 2) then v.pets else nil, summons = if whole(v.summons, 1, 2) then v.summons else nil, -- 펫 · 소환수를 흐리게(2026-12-29 S888)
		others = if whole(v.others, 1, 2) then v.others else nil, -- 다른 사람의 캐릭터를 흐리게(1 · 2단계 — 2026-12-29 S885 · 그대로 = nil)
		dnum = if v.dnum == 1 then 1 else nil, -- 피해 숫자 모양(1 = 솟는 숫자 — 2026-12-29 S906 · 쌓이는 숫자 = nil)
		light = if typeof(v.light) == "boolean" then v.light else nil, -- 빛 효과(2026-12-29 S890 — 고른 적이 있을 때만 · 없으면 기기마다의 처음 값)
		tagTitle = if v.tagTitle == false then false else nil, tagGuild = if v.tagGuild == false then false else nil,
		-- 채팅 창 크게 · 최소화 · 퀘스트 알리미의 크기(0 최소 · 1 중간 · 2 최대 — 2026-12-27 S868): 처음과 다른 것만 남긴다
		chatBig = if v.chatBig == true then true else nil, chatMin = if v.chatMin == true then true else nil,
		questSize = if whole(v.questSize, 0, 2) and v.questSize ~= 1 then v.questSize else nil }
end
function Account.setSound(acct, v: any): boolean
	local sound = Account.cleanSound(v)
	if not sound then
		return false
	end
	acct.sound = sound
	return true
end

-- 화면 아래 메뉴 단추의 차례(2026-11-06 사용자: "팝업 ui들 퀘스트, 인벤토리 이런거 버튼있잖아 이런것도 드래그앤 드랍으로 위치 바꿀수있게"):
--  끌어 옮긴 차례를 창의 이름표 목록으로(계정의 모든 캐릭터가 같이 — 소리 설정처럼). 이름표는 영문 소문자 · 겹치지 않게 · 16개까지(모르는 이름표는 화면이 건너뛴다)
function Account.cleanMenu(v: any): { string }?
	if typeof(v) ~= "table" or #v > 16 then
		return nil
	end
	local out, seen = {}, {}
	for _, id in ipairs(v) do
		if typeof(id) ~= "string" or #id > 16 or not string.match(id, "^[a-z]+$") or seen[id] then
			return nil
		end
		seen[id] = true
		table.insert(out, id)
	end
	return out
end
function Account.setMenu(acct, v: any): boolean
	local list = Account.cleanMenu(v)
	if not list then
		return false
	end
	acct.menu = list
	return true
end

-- 키 설정(2026-11-07 사용자: "지금 키세팅을 캐릭터별로 해줘야하는 불편함이있어"): 계정의 모든 캐릭터가 같이 쓴다(소리 설정 · 메뉴 단추의 차례처럼).
--  꼴 = 캐릭터의 것과 같다(sim/hero.luau의 keys — 기본과 다른 것만 { [하는 일] = 키 이름 } · 빈 표 = 모두 기본). false = 아직 계정에 적지 않았다(그 전의 저장 —
--  들어가는 캐릭터가 바꿔 둔 키가 있으면 그것을 계정의 것으로 삼는다: world.luau의 「enter」). 퀵슬롯에 놓은 스킬은 직업마다 달라 캐릭터의 것 그대로
function Account.cleanKeys(v: any): { [string]: string }?
	if typeof(v) ~= "table" then
		return nil
	end
	local out, n = {}, 0
	for action, key in v do
		if typeof(action) == "string" and typeof(key) == "string" and #action <= 40 and #key <= 24 and string.match(action, "^[%w:_]+$") and string.match(key, "^%w+$") then
			n += 1
			if n > 48 then
				return nil
			end
			out[action] = key
		end
	end
	return out
end

function Account.new()
	-- spent = 이 계정이 게임에 쓴 로벅스(명예의 전당의 후원 판) · sound = 소리 설정
	-- market = 경매장에 맡긴 것(올린 물건 · 아직 찾지 않은 것 — sim/market.luau). 창고처럼 계정의 캐릭터들이 같이 본다
	return { next = 1, last = false, chars = {}, store = false, storeGot = {}, broken = {}, spent = 0, sound = Account.soundDefault(), market = Market.newBook(), mm = MoonMarket.newBook(), tr = Trade.newBook(), tutDone = false, att = Attend.new(), ach = Achieve.new(), bm = Cash.new(), macro = Macro.newSaved(), menu = false, keys = false, evGift = { [Account.XPFIX_ID] = Account.XPCUT_YEAR, [Account.XPFIX195_ID] = Account.XPCUT_YEAR, [BcFix.ID] = BcFix.YEAR }, cd = Countdown.new(), wn = Winter.new(), keyType = false, titleBox = {}, ck = false, iv = Invite.new(), yut = { w = 0, p = 0 } } -- (evGift의 BcFix.ID = 새 계정은 검은 발톱의 옛 보상을 받은 적이 없다 — 2026-12-11 S724) -- (ck = 병아리 지원의 기록 — false = 받지 않는 계정 · 첫 캐릭터를 만들 때 생긴다: sim/chick.luau · 2026-12-05) -- (titleBox = 창고에 맡긴 칭호 { [id] = true } — 2026-12-05 · sim/titles.luau) -- (keyType = 조작 타입 "arrow" · "wasd" · 고르지 않았으면 false — 2026-11-24 저녁) -- evGift = 접속 선물을 받은 해 { [선물] = 해 }(2026-11-10 빼빼로 데이 — sim/event.luau) -- menu = 메뉴 단추의 차례(끌어 옮긴 것 — 없으면 처음 차례) · att = 출석(sim/attend.luau) · ach = 업적(sim/achieve.luau) — 계정의 것(2026-10-15) -- tutDone = 이 계정의 캐릭터가 튜토리얼 「달빛 꿈」을 한 번 끝냈다(그 뒤의 새 캐릭터는 건너뛸 수 있다)
end

-- 이름을 견줄 때의 꼴(영문은 소문자로 — Moon과 moon은 같은 이름이다)
function Account.nameKey(name: string): string
	return string.lower(name)
end

-- ---------- 지을 수 없는 말 ----------
--  사용자 2026-10-10(「성관계장인」이 통과되는 사진): "조금만 우회해도 문제되는 닉네임이 통과됩니다."
--  공방의 tools/build_lune_names.mjs의 banned()와 같은 셈이다(같은 이름들로 양쪽을 맞춰 본다 — NAMES.check). 고칠 때는 둘을 같이 고친다.
--   한글: 이름에서 한글만 뽑아 견준다(시1발 · 시a발 → 시발). 모음을 늘인 것은 줄인다(씨이발 → 씨발). loose의 말은 소리의 뼈대로 견준다(쎅쓰 → 섹스).
--   영문: 이름에서 영문만 뽑아 견준다(fu달ck → fuck). 숫자로 바꿔 적은 것(sh1t) · 같은 글자를 늘인 것(fuuck)도 같은 말이다.
--         whole의 말(ass · tit · cum …)은 영문 덩어리 전체가 그 말일 때만 막는다(class · title을 막지 않는다).
--   allow의 말(성기사 · 시발점 · essex …)은 먼저 가려 놓는다.
local SEN = "\1" -- 가려 놓은 말의 자리(어느 금칙어와도 이어지지 않는다)
local CHO = { [1] = 0, [4] = 3, [8] = 7, [10] = 9, [13] = 12 } -- 된소리 → 예사소리
local JUNG = { [1] = 5, [3] = 5, [7] = 5, [10] = 11, [15] = 11, [19] = 20, [16] = 20 } -- ㅐ ㅒ ㅖ → ㅔ · ㅙ ㅞ → ㅚ · ㅢ ㅟ → ㅣ
local JONG = {} -- 받침은 소리가 같은 것끼리
for to, list in { [1] = { 1, 2, 3, 24, 9 }, [4] = { 4, 5, 6 }, [7] = { 7, 19, 20, 22, 23, 25 }, [8] = { 8, 11, 12, 13, 15 }, [16] = { 10, 16 }, [17] = { 17, 18, 26, 14 } } do
	for _, jong in list do
		JONG[jong] = to
	end
end

local function isHangul(code: number): boolean
	return code >= 0xAC00 and code <= 0xD7A3
end

-- 한글 한 글자를 초성 · 중성 · 종성의 번호로
local function parts(code: number): (number, number, number)
	local i = code - 0xAC00
	return i // 588, (i % 588) // 28, i % 28
end

-- 모음을 늘인 것을 줄인다: 받침 없는 글자 뒤에 같은 모음의 「ㅇ + 모음」이 오면 뺀다. codes = 한글(과 가려 놓은 자리 1)의 코드들
local function shorten(codes: { number }): { number }
	local out = {}
	local prevV, prevT = nil, nil
	for _, code in codes do
		if code == 1 then
			table.insert(out, code)
			prevV, prevT = nil, nil
		else
			local c, j, t = parts(code)
			local v = JUNG[j] or j
			if not (prevV and c == 11 and t == 0 and prevT == 0 and prevV == v) then
				table.insert(out, code)
				prevV, prevT = v, t
			end
		end
	end
	return out
end

-- 소리의 뼈대: 글자마다 (초성 · 중성 · 종성)을 비슷한 것끼리 묶어 세 바이트로
local function skeleton(codes: { number }): string
	local out = table.create(#codes)
	for i, code in codes do
		if code == 1 then
			out[i] = SEN .. SEN .. SEN
		else
			local c, j, t = parts(code)
			out[i] = string.char(65 + (CHO[c] or c), 65 + (JUNG[j] or j), 65 + (JONG[t] or t))
		end
	end
	return table.concat(out)
end

local function hasAligned(s: string, word: string): boolean
	local from = 1
	while true do
		local at = string.find(s, word, from, true)
		if not at then
			return false
		elseif (at - 1) % 3 == 0 then
			return true
		end
		from = at + 1
	end
end

-- 글자의 덩이(같은 글자가 이어진 것): { 글자들, 길이들 }
local function runsOf(s: string)
	local chars, counts = {}, {}
	for i = 1, #s do
		local ch = string.sub(s, i, i)
		if chars[#chars] == ch then
			counts[#counts] += 1
		else
			table.insert(chars, ch)
			table.insert(counts, 1)
		end
	end
	return { chars = chars, counts = counts }
end

-- 이름의 덩이 속에 금칙어의 덩이가 있는가(이름의 덩이가 같거나 길면 같은 말이다 — fuuck = fuck, 하지만 niger ≠ nigger)
local function runsHave(name, word): boolean
	local n, m = #name.chars, #word.chars
	for i = 1, n - m + 1 do
		local ok = true
		for k = 1, m do
			if name.chars[i + k - 1] ~= word.chars[k] or name.counts[i + k - 1] < word.counts[k] then
				ok = false
				break
			end
		end
		if ok then
			return true
		end
	end
	return false
end

local function codesOf(s: string): { number }
	local out = {}
	for _, code in utf8.codes(s) do
		table.insert(out, code)
	end
	return out
end

-- 미리 지어 두는 것
local WHOLE, RESWHOLE = {}, {}
for _, w in NAMES.whole do
	WHOLE[w] = true
end
for _, w in NAMES.reservedWhole do
	RESWHOLE[w] = true
end
local EN_RUNS = table.create(#NAMES.en)
for i, w in NAMES.en do
	EN_RUNS[i] = runsOf(w)
end
local LOOSE = table.create(#NAMES.loose)
for i, w in NAMES.loose do
	LOOSE[i] = skeleton(codesOf(w))
end

local function leetOf(s: string): string
	return (string.gsub(s, "%d", function(d)
		return NAMES.leet["d" .. d] or d
	end))
end

-- 글에서 word를 모두 가려 놓는다
local function mask(s: string, word: string): string
	local out, from = {}, 1
	while true do
		local a, b = string.find(s, word, from, true)
		if not a then
			break
		end
		table.insert(out, string.sub(s, from, a - 1))
		table.insert(out, SEN)
		from = (b :: number) + 1
	end
	if from == 1 then
		return s
	end
	table.insert(out, string.sub(s, from))
	return table.concat(out)
end

-- 운영자 사칭(2026-10-29 사용자: "운영자 사칭할수 있는 닉네임들은 다 … dolupa, dolupa95, 운영자, 제작자, 개발자, 어드민 기타등등 운영자를 사칭할수있는 모든 경우의수 걸리게"):
--  공방 tools/build_lune_names.mjs의 staff()와 같은 셈(고칠 때는 둘을 같이 — 이름들 NAMES.check로 맞춰 본다).
--  영문 덩어리 전체(gm · mod · dev …) · 들어 있는 말(reserved) · 한글만 뽑아 소리의 뼈대로(staffKo — 운a영자 · 재작자 · 쥐엠) ·
--  영문만 뽑아 닮은 글자를 같게 보고(숫자 → 글자 · l → i · rn → m · vv → w) 같은 글자를 늘인 것까지(staffEn — ADM1N · admln · aadmiin · D0LUPA)
local function confOf(s: string): string
	return (string.gsub((string.gsub((string.gsub(s, "l", "i")), "rn", "m")), "vv", "w"))
end
local STAFF_KO, STAFF_EN = table.create(#NAMES.staffKo), table.create(#NAMES.staffEn)
for i, w in NAMES.staffKo do
	STAFF_KO[i] = skeleton(shorten(codesOf(w)))
end
for i, w in NAMES.staffEn do
	STAFF_EN[i] = runsOf(confOf(leetOf(w)))
end
function Account.nameStaff(name: string): boolean
	local key0 = Account.nameKey(name)
	for seg in string.gmatch(key0, "%a+") do
		if RESWHOLE[seg] then
			return true
		end
	end
	local key = key0
	for _, a in NAMES.allow do
		key = mask(key, a) -- 멀쩡한 말(badminton …)은 먼저 가려 놓는다
	end
	local bare0, leet0 = string.gsub(key, "%d", ""), leetOf(key)
	for _, w in NAMES.reserved do
		if string.find(key, w, 1, true) or string.find(bare0, w, 1, true) or string.find(leet0, w, 1, true) then
			return true
		end
	end
	local hangCodes = {}
	for _, code in utf8.codes(key) do
		if code == 1 or isHangul(code) then
			table.insert(hangCodes, code)
		end
	end
	if #hangCodes > 0 then
		local sk1, sk2 = skeleton(hangCodes), skeleton(shorten(hangCodes))
		for _, w in STAFF_KO do
			if hasAligned(sk1, w) or hasAligned(sk2, w) then
				return true
			end
		end
	end
	local lat = confOf((string.gsub(leetOf(key), "[^%l%c]", "")))
	if lat ~= "" then
		local r = runsOf(lat)
		for _, w in STAFF_EN do
			if runsHave(r, w) then
				return true
			end
		end
	end
	return false
end

-- 지을 수 없는 말이 들었는가(바른 UTF-8의 글이어야 한다 — Account.nameOk가 먼저 본다). staffOk = 운영자 사칭은 보지 않는다(관리자 계정의 캐릭터 — 2026-10-29)
function Account.nameBanned(name: string, staffOk: boolean?): boolean
	if not staffOk and Account.nameStaff(name) then
		return true
	end
	local key0 = Account.nameKey(name)
	local key = key0
	for _, a in NAMES.allow do
		key = mask(key, a)
	end
	-- 한글만 · 영문만 뽑는다
	local hangCodes, lat = {}, {}
	for _, code in utf8.codes(key) do
		if code == 1 then
			table.insert(hangCodes, code)
			table.insert(lat, SEN)
		elseif isHangul(code) then
			table.insert(hangCodes, code)
		elseif code >= 97 and code <= 122 then
			table.insert(lat, string.char(code))
		end
	end
	local shortCodes = shorten(hangCodes)
	local hang, hang2 = utf8.char(table.unpack(hangCodes)), utf8.char(table.unpack(shortCodes))
	if hang ~= "" then
		for _, w in NAMES.ko do
			if string.find(hang, w, 1, true) or string.find(hang2, w, 1, true) then
				return true
			end
		end
	end
	for _, w in NAMES.mixed do
		if string.find(key, w, 1, true) then
			return true
		end
	end
	-- 영문: 글자만(숫자는 뺀다) · 숫자를 글자로 바꾼 것 — 글자의 덩이로 견준다
	local latin = table.concat(lat)
	local leetLatin = string.gsub(leetOf(key), "[^%l%c]", "") -- 소문자와 가려 놓은 자리만 남긴다(한글의 바이트 · 남은 숫자는 뺀다)
	if latin ~= "" or leetLatin ~= "" then
		local a, b = runsOf(latin), runsOf(leetLatin)
		for _, w in EN_RUNS do
			if runsHave(a, w) or runsHave(b, w) then
				return true
			end
		end
	end
	-- 영문 덩어리 전체가 그 말인가(a55 → ass)
	for seg in string.gmatch(key, "[%l%d]+") do
		if WHOLE[(string.gsub(seg, "%d", ""))] or WHOLE[(string.gsub(leetOf(seg), "%d", ""))] then
			return true
		end
	end
	-- 소리가 같은 말
	if #shortCodes > 0 then
		local sk = skeleton(shortCodes)
		for _, w in LOOSE do
			if hasAligned(sk, w) then
				return true
			end
		end
	end
	return false
end

-- 이름의 꼴을 본다. 돌려주는 것: 되는가, 안 되는 까닭(화면에 그대로 적는 글)
--  차례: 글인가 → 너무 긴 글이 아닌가 → 쓸 수 있는 글자뿐인가(완성된 한글 · 영문 · 숫자 · 일본어 — sim/nameChars.luau) → 숫자만은 아닌가 → 길이 → 지을 수 없는 말
function Account.nameOk(name: any, staffOk: boolean?): (boolean, string?)
	local TEXT = NAMES.text
	if typeof(name) ~= "string" or name == "" then
		return false, TEXT.empty
	end
	if #name > MAX_BYTES then
		return false, TEXT.long
	end
	if not utf8.len(name) then
		return false, TEXT.chars
	end
	local width, letters = 0, 0
	for _, code in utf8.codes(name) do
		local kind = NameChars.kind(code) -- (일본어도 — 2026-12-07 S666: 가나 · 「ー」 · 「々」 · 글꼴에 있는 한자는 한글처럼 2칸)
		if kind == "ko" or kind == "ja" then
			width += 2
			letters += 1
		elseif kind == "en" then
			width += 1
			letters += 1
		elseif kind == "digit" then
			width += 1
		else
			return false, TEXT.chars
		end
	end
	if width < Account.NAME_MIN then
		return false, TEXT.short
	elseif width > Account.NAME_MAX then
		return false, TEXT.long
	elseif letters == 0 and not NAMES.digitsOnly then
		return false, TEXT.digits
	end
	if not staffOk and Account.nameStaff(name) then
		return false, TEXT.staff -- 운영자 사칭(2026-10-29)
	end
	if Account.nameBanned(name, true) then
		return false, TEXT.banned
	end
	return true, nil
end

function Account.find(acct, id: any)
	for i, c in acct.chars do
		if c.id == id then
			return c, i
		end
	end
	return nil, nil
end

-- 내 캐릭터 가운데 그 이름이 있는가(skip = 견주지 않을 캐릭터의 번호)
function Account.hasName(acct, name: string, skip: any?): boolean
	local key = Account.nameKey(name)
	for _, c in acct.chars do
		if c.id ~= skip and c.name ~= "" and Account.nameKey(c.name) == key then
			return true
		end
	end
	return false
end

-- 이 계정의 캐릭터 칸: 처음 MAX + 「캐릭터 칸 +1」로 산 것(유료 — 2026-10-20)
function Account.maxChars(acct): number
	return Account.MAX + (if acct.bm then acct.bm.slots else 0)
end

function Account.full(acct): boolean
	return #acct.chars >= Account.maxChars(acct)
end

-- 캐릭터를 하나 넣는다(hero = 저장할 꼴의 캐릭터). 꽉 찼으면 nil
function Account.add(acct, name: string, class: string, hero, now: number?)
	if Account.full(acct) or not CLASSES.classes[class] then
		return nil
	end
	local c = { id = acct.next, name = name, class = class, made = now or 0, hero = hero }
	acct.next += 1
	table.insert(acct.chars, c)
	return c
end

-- 캐릭터의 자리를 옮긴다(캐릭터 고르기 — 2026-12-04 사용자 "캐릭터 선택창에서 캐릭터 배치 위치 바꿀수 있게 해주고"):
--  그 캐릭터를 바로 왼쪽(-1) · 오른쪽(+1)의 캐릭터와 바꾼다(고르는 화면은 이 차례대로 놓는다 · 쪽을 넘어가도 같다). 돌려주는 것: 옮겼는가
function Account.move(acct, id: any, delta: any): boolean
	if delta ~= 1 and delta ~= -1 then
		return false
	end
	local c, i = Account.find(acct, id)
	if not c then
		return false
	end
	local j = i + delta
	if j < 1 or j > #acct.chars then
		return false
	end
	acct.chars[i], acct.chars[j] = acct.chars[j], acct.chars[i]
	return true
end

-- 캐릭터를 지운다. 지운 캐릭터를 돌려준다
function Account.remove(acct, id: any)
	local c, i = Account.find(acct, id)
	if not c then
		return nil
	end
	table.remove(acct.chars, i)
	if acct.last == id then
		acct.last = false
	end
	return c
end

-- 계정이 생기기 전의 저장(캐릭터 하나 — 이름이 없다)을 계정으로 옮긴다: 그 캐릭터가 첫 캐릭터가 되고, 그 캐릭터의 창고가 계정의 창고가 된다
function Account.adopt(old: any, _now: number?)
	local acct = Account.new()
	if typeof(old) == "table" and CLASSES.classes[old.class] then
		if typeof(old.bag) == "table" then
			acct.store = old.bag.store or false
			old.bag.store = nil
		end
		Account.add(acct, "", old.class, old, 0) -- (만든 때 0 = 오래된 캐릭터: 계정 전의 저장이다 — 옮긴 때(now)로 적으면 병아리 지원의 「시작한 지 5일 안」이 오래 키운 캐릭터에도 맞았다 · 2026-12-06 S656)
	end
	return acct
end

-- ---------- 저장 ----------
function Account.pack(acct)
	local chars = {}
	for _, c in acct.chars do
		table.insert(chars, { id = c.id, name = c.name, class = c.class, made = c.made, hero = c.hero })
	end
	-- 읽지 못한 캐릭터(꼴이 맞지 않던 것)도 그대로 다시 적는다 — 읽는 쪽의 실수로 캐릭터가 사라지지 않게
	for _, raw in acct.broken do
		table.insert(chars, raw)
	end
	return { v = Account.VERSION, next = acct.next, last = acct.last, chars = chars, store = acct.store, storeGot = acct.storeGot, spent = acct.spent, sound = acct.sound, market = Market.packBook(acct.market), mm = MoonMarket.pack(acct.mm), tr = Trade.pack(acct.tr), tutDone = acct.tutDone == true, att = Attend.pack(acct.att), ach = Achieve.pack(acct.ach), bm = Cash.pack(acct.bm), macro = Macro.pack(acct.macro), menu = acct.menu, keys = acct.keys, evGift = acct.evGift, cd = Countdown.pack(acct.cd or Countdown.new()), wn = Winter.pack(acct.wn or Winter.new()), keyType = acct.keyType or false, titleBox = Titles.packBox(acct.titleBox), ck = Chick.pack(acct.ck), iv = Invite.pack(acct.iv), yut = Account.packYut(acct.yut) }
end

-- 윷놀이의 기록(2026-12-07 S670): 숫자만 — 없거나 이상하면 0
function Account.packYut(y: any)
	local function n(v)
		return if type(v) == "number" and v == v and v >= 0 then math.floor(v) else 0
	end
	return { w = n(type(y) == "table" and y.w), p = n(type(y) == "table" and y.p) }
end

-- 처음 판(37a8d15)이 줄인 경험치를 되돌린다(2026-12-09 S689 — 위 XPCUT_ID): 그 판의 표시가 있고 아직 되돌리지 않은 계정만 · Lv.170 ~ 199의 경험치 ÷ N.xpCut.
--  표시가 없는 계정(그 판을 거치지 않은 저장)은 건드리지 않는다. 되돌린 캐릭터 수를 돌려준다
function Account.xpCutUndo(acct): number
	if not acct.evGift[Account.XPCUT_ID] or acct.evGift[Account.XPBACK_ID] then
		return 0
	end
	local n = 0
	for _, c in acct.chars do
		local h = c.hero
		if typeof(h) == "table" and typeof(h.level) == "number" and typeof(h.xp) == "number" and h.level >= Account.XPCUT_FROM and h.level < N.LEVEL_CAP and h.xp > 0 then
			h.xp = math.floor(h.xp / Account.xpCutOld(h.level) + 0.5)
			n += 1
		end
	end
	acct.evGift[Account.XPBACK_ID] = Account.XPCUT_YEAR
	return n
end

-- 위 XPFIX_ID의 보정: Lv.151 ~ 199 캐릭터에 Account.xpCredit(레벨마다 그때 낸 값 - 새 필요량)을 더한다. 더해 준 캐릭터 수를 돌려준다
--  hist = 서버가 읽은 네 때의 레벨(Account.xpHist) · { fallback = true }면 모두 E로 · nil이면 하지 않는다(표시도 하지 않는다 — 들어올 때가 아닌 읽기:
--  선물 · 관리 창이 계정을 읽고 저장해도 보정은 그 사람이 들어올 때 저장본과 함께 한 번)
function Account.xpFix(acct, hist: any?): number
	if acct.evGift[Account.XPFIX_ID] or typeof(hist) ~= "table" then
		return 0
	end
	local n = 0
	for _, c in acct.chars do
		local h = c.hero
		if typeof(h) == "table" and typeof(h.level) == "number" and typeof(h.xp) == "number" and h.level > N.MAX_LEVEL and h.level < N.LEVEL_CAP then
			local at = nil
			if typeof(hist.lv) == "table" then
				at = {}
				for i = 1, 4 do
					at[i] = (hist.lv[i] or {})[c.id] or 0
				end
			end
			local credit = Account.xpCredit(h.level, at)
			-- 기록(저장하지 않는 칸 — 서버가 세계 기록 xpfix_1209에 옮겨 적는다: 누구의 어느 캐릭터가 몇 레벨에서 얼마를 받았나 · 네 때의 레벨)
			acct.xpFixRows = acct.xpFixRows or {}
			table.insert(acct.xpFixRows, { id = c.id, name = c.name, lv = math.floor(h.level), xp = math.floor(h.xp), add = credit, at = at or false })
			if credit > 0 then
				h.xp = math.floor(h.xp) + credit
				n += 1
			end
		end
	end
	acct.evGift[Account.XPFIX_ID] = Account.XPCUT_YEAR
	return n
end
-- 위 XPFIX195_ID의 보정: Lv.196 ~ 199 캐릭터에 Account.xpCredit195를 더한다. 더해 준 캐릭터 수를 돌려준다
--  had150 = 이번에 읽기 전부터 150 보정의 표시가 있었는가(없었으면 방금 한 150 보정이 새 곡선으로 센 것 — 더 주지 않는다) · hist = 들어올 때만(xpFix와 같다 — 표가 아니면 하지 않는다)
--  150 보정의 표시가 아직 없으면(읽지 못한 것이 아니라 들어올 때가 아닌 읽기) 이것도 하지 않는다
function Account.xpFix195(acct, had150: boolean, hist: any?): number
	if acct.evGift[Account.XPFIX195_ID] or typeof(hist) ~= "table" or not acct.evGift[Account.XPFIX_ID] then
		return 0
	end
	local n = 0
	if had150 then
		for _, c in acct.chars do
			local h = c.hero
			if typeof(h) == "table" and typeof(h.level) == "number" and typeof(h.xp) == "number" and h.level > Account.XP195_FROM and h.level < N.LEVEL_CAP then
				local credit = Account.xpCredit195(h.level)
				acct.xpFixRows = acct.xpFixRows or {} -- (기록 — 서버가 세계 기록 xpfix_1209에 옮겨 적는다 · fix = 195로 가른다)
				table.insert(acct.xpFixRows, { id = c.id, name = c.name, lv = math.floor(h.level), xp = math.floor(h.xp), add = credit, at = false, fix = 195 })
				if credit > 0 then
					h.xp = math.floor(h.xp) + credit
					n += 1
				end
			end
		end
	end
	acct.evGift[Account.XPFIX195_ID] = Account.XPCUT_YEAR
	return n
end

function Account.unpack(data: any, xpHist: any?, bcHist: any?) -- xpHist = 경험치 보정의 네 때 레벨(들어올 때 서버가 읽은 것 — Account.xpHist · 아니면 nil) · bcHist = 검은 발톱 첫 주의 기록(BcFix.hist · 아니면 nil)
	if typeof(data) ~= "table" or typeof(data.chars) ~= "table" then
		return nil
	end
	local acct = Account.new()
	-- 유료 상품의 것을 캐릭터보다 먼저 읽는다: 사서 늘린 캐릭터 칸이 있어야 일곱 번째 캐릭터부터가 「읽지 못한 것」으로 빠지지 않는다
	acct.bm = Cash.unpack(data.bm, Account.MAX)
	acct.macro = Macro.unpack(data.macro)
	local top = 0
	for _, raw in data.chars do
		local fine = typeof(raw) == "table" and whole(raw.id, 1, 9e9) and typeof(raw.name) == "string" and CLASSES.classes[raw.class] ~= nil and typeof(raw.hero) == "table" and not Account.find(acct, raw.id)
		if fine and #acct.chars < Account.maxChars(acct) then
			table.insert(acct.chars, { id = raw.id, name = raw.name, class = raw.class, made = if typeof(raw.made) == "number" then raw.made else 0, hero = raw.hero })
		else
			table.insert(acct.broken, raw)
		end
		if typeof(raw) == "table" and whole(raw.id, 1, 9e9) then
			top = math.max(top, raw.id)
		end
	end
	acct.next = math.max(if whole(data.next, 1, 9e9) then data.next else 1, top + 1)
	acct.last = if Account.find(acct, data.last) then data.last else false
	acct.store = if typeof(data.store) == "table" then data.store else false
	-- 창고를 늘린 부탁들(2026-10-18 — 「창고 칸 +4」 보상: 계정에 한 번씩. 이름표 → true). 생기기 전의 저장 = 없음
	acct.storeGot = {}
	if typeof(data.storeGot) == "table" then
		for id, on in data.storeGot do
			if typeof(id) == "string" and #id <= 20 and on == true then
				acct.storeGot[id] = true
			end
		end
	end
	acct.spent = if whole(data.spent, 0, 9e12) then data.spent else 0
	if typeof(data.sound) == "table" and typeof(data.sound.lang) == "string" and #data.sound.lang <= 8 and not Account.cleanSound(data.sound) then
		local v = table.clone(data.sound) -- (모르는 언어로 저장된 것 — 업데이트 뒤 아직 켜져 있는 옛 서버: 언어만 「자동」으로 · 나머지 설정은 지킨다 — 2026-12-30 S921)
		v.lang = "auto"
		data.sound = v
	end
	acct.sound = Account.cleanSound(data.sound) or Account.soundDefault() -- 소리 설정이 생기기 전의 저장 = 처음 크기
	acct.menu = Account.cleanMenu(data.menu) or false -- 메뉴 단추의 차례(2026-11-06 — 그 전의 저장 = 처음 차례)
	acct.keys = Account.cleanKeys(data.keys) or false -- 키 설정(2026-11-07 — 그 전의 저장 = 아직 없다: 들어가는 캐릭터의 것을 삼는다)
	-- 접속 선물을 받은 해(2026-11-10 — 그 전의 저장 = 아직 안 받음): 이름표(20자 안) → 해(정수)
	acct.evGift = {}
	if typeof(data.evGift) == "table" then
		for id, y in data.evGift do
			if typeof(id) == "string" and #id <= 20 and whole(y, 2000, 3000) then
				acct.evGift[id] = y
			end
		end
	end
	local had150 = acct.evGift[Account.XPFIX_ID] ~= nil -- (아래 xpFix195 — 150 보정을 전에 이미 한 계정만 195의 차이를 받는다)
	Account.xpCutUndo(acct) -- 처음 판(37a8d15)이 줄인 경험치를 되돌린다(2026-12-09 S689 — 가진 경험치는 그대로: 위 XPCUT_ID)
	Account.xpFix(acct, xpHist) -- 이미 Lv.151 ~ 199인 캐릭터: 지나온 레벨마다 그때 낸 값으로 다시 세어 더 준다(S690 → S691 Lv.150부터 → S692 그때의 값 — 위 XPFIX_ID · 들어올 때 한 번)
	Account.xpFix195(acct, had150, xpHist) -- Lv.195 ~ 199를 한 번 더 줄인 몫(2026-12-21 S819 — 위 XPFIX195_ID · 들어올 때 한 번)
	acct.bcFixRow = BcFix.apply(acct, data, bcHist) -- 검은 발톱의 보상을 바뀐 보상으로(S724 — sim/bcFix.luau · 들어올 때 한 번 · 저장하지 않는 칸: 서버가 세계 기록 bcfix_1211에 옮겨 적는다)
	acct.market = Market.unpackBook(data.market) -- 경매장이 생기기 전의 저장 = 맡긴 것 없음
	acct.tr = Trade.unpack(data.tr) -- 1대1 교환(2026-12-24 S853 — 그 전의 저장 = 없음)
	acct.mm = MoonMarket.unpack(data.mm) -- 달돈 마켓에 맡긴 것 · 내 거래(2026-12-23 S847 — 그 전의 저장 = 없음)
	acct.att = Attend.unpack(data.att) -- 출석 · 업적이 생기기 전(2026-10-15)의 저장 = 새 판 · 아무것도 안 함
	acct.cd = Countdown.unpack(data.cd) -- 겨울 카운트다운(2026-11-24 — 없거나 다른 해의 것이면 새 판)
	acct.wn = Winter.unpack(data.wn) -- 겨울 이벤트(2026-11-24 — 없거나 다른 해의 것이면 새 판)
	acct.keyType = if data.keyType == "arrow" or data.keyType == "wasd" then data.keyType else false -- 조작 타입(2026-11-24 저녁 — 고르지 않은 계정은 false = 방향키 타입)
	acct.titleBox = Titles.unpackBox(data.titleBox) -- 창고에 맡긴 칭호(2026-12-05 — 그 전의 저장 = 빈 창고)
	acct.iv = Invite.unpack(data.iv) -- 달빛 동행(친구 초대 — 2026-12-18 S800 · 그 전의 저장 = 없음: 이어지지 않은 새 기록)
	acct.ck = Chick.unpack(data.ck) -- 병아리 지원(2026-12-05 S649 — 그 전의 저장 = false: 아직 병아리가 없었다 · 받을 수 있는지는 Chick.open이 캐릭터 레벨로 본다 — S650)
	acct.yut = Account.packYut(data.yut) -- 윷놀이(2026-12-07 S670 — server yutGame.luau): w = 사람과 겨뤄 이긴 판 · p = 사람 둘 이상으로 끝까지 둔 판(그 전의 저장 = 0 · 0)
	acct.ach = Achieve.unpack(data.ach)
	-- 튜토리얼을 한 번 끝냈는가: 저장된 표시, 또는 튜토리얼이 생기기 전(2026-10-14)의 캐릭터 · 꿈에서 깬 캐릭터가 있다
	acct.tutDone = data.tutDone == true
	for _, c in acct.chars do
		if typeof(c.hero) == "table" and (typeof(c.hero.tut) ~= "table" or c.hero.tut.done == true) then
			acct.tutDone = true
		end
	end
	return acct
end

-- ---------- 화면에 보내는 것 ----------
-- 캐릭터 고르기 화면의 표: 캐릭터마다 번호 · 이름 · 직업 · 레벨, 그리고 만들 수 있는 수 · 마지막으로 들어간 캐릭터
function Account.view(acct)
	local chars = {}
	local wn = acct.wn
	local burnOn = wn ~= nil and Winter.on(Winter.nowOf(wn)) -- 겨울 이벤트 동안(관리자의 날짜 미리 보기 — wn.shift)
	for _, c in acct.chars do
		local level = if typeof(c.hero.level) == "number" then c.hero.level else 1
		-- chick = 졸업 전의 병아리 캐릭터(2026-12-05 S650 — 이름 아래에 「병아리」)
		table.insert(chars, { id = c.id, name = c.name, class = c.class, level = level, look = require(lune.sim.dye).shown(c.hero.look, c.class, c.hero.job), skin = (typeof(c.hero.wskin) == "string" and acct.bm and acct.bm.wskins[c.hero.wskin] and c.hero.wskin) or nil, horn = (typeof(c.hero.horn) == "string" and acct.bm and acct.bm.horns and acct.bm.horns[c.hero.horn] and c.hero.horn) or nil --[[ 낀 무기 스킨 · 뿔 염색도(2026-12-30 S914) ]], burn = burnOn and wn.burn == c.id or nil, chick = (Chick.isChick(acct, c.id) and not acct.ck.gd) or nil }) -- look = 무기 · 로브 색(염색 — 고르는 화면의 그림도 그 색) · burn = 달빛 버닝 캐릭터(2026-11-27 — 이름 아래에 표시)
	end
	-- burnAsk = 새 캐릭터를 만들 때 「달빛 버닝 캐릭터로 만들까요?」를 묻는다(2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식"):
	--  겨울 이벤트 동안 · 이 계정에 아직 버닝 캐릭터가 없을 때만
	-- ckNew = 다음에 만드는 캐릭터가 병아리가 된다(2026-12-05 S650 — 만들기 화면에 「이 캐릭터는 병아리 지원을 받습니다」 · 버닝과 함께 받는다)
	return { chars = chars, max = Account.maxChars(acct), last = acct.last, sound = acct.sound, menu = acct.menu or nil, keyType = acct.keyType or false, burnAsk = burnOn and wn.burn == false, ckNew = Chick.open(acct) ~= nil } -- sound = 소리 설정(처음 화면부터 그 크기로 튼다)
end

-- 계정이 받은 창고 칸(탭마다 — 2026-10-18): 「창고 칸」 보상을 준 부탁마다 그 보상의 칸 수(quests의 정의를 본다)
function Account.storeExtra(acct): number
	local Quests = require(script.Parent.quests)
	local n = 0
	for id in acct.storeGot or {} do
		local def = Quests.def(id)
		if def and (def.reward.store or 0) > 0 then
			n += def.reward.store
		end
	end
	-- 창고 확장권(유료 — 2026-10-20): 쓴 번 x 한 장의 칸
	if acct.bm then
		n += acct.bm.store * Cash.RULES.storeStep
	end
	return n
end

return Account
