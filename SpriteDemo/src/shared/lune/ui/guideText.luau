-- 조작 안내의 글 — 처음 하는 사람에게 지금 누를 키를 한 줄로 알려 준다(공방 js/lune/design/startplan.js의 차례 ② 「첫 5분」 · basics.js의 START).
--  화면을 모르는 셈이다: 캐릭터의 지금 상태에서 그때그때 고른다 — 무엇을 봤는지 따로 저장하지 않는다(할 일을 하면 그 안내는 저절로 사라진다).
--  맨 처음에만 가르친다(사용자 2026-10-11: "레벨업 했을때 능력치, 스킬 찍으라고 계속 글씨뜨는거 이거 빼세요 맨처음 튜토리얼때 가르쳐주는거지 계속적인 알림을 보내는게 아닙니다."):
--   첫 사냥 퀘스트 「마을 밖의 그림자」를 돌려주면 그 뒤로는 어떤 안내도 뜨지 않는다. 능력치 · 스킬을 찍으라는 안내는 처음 점수를 받은 Lv.2에서만 뜬다(그 뒤의 레벨업에서는 뜨지 않는다).
--  그리는 것은 client/lune/guide.luau. 자동 검사(27_lune_start)가 모든 안내 글이 칸(W x LINES줄)에 들어가는지 본다.
local Quests = require(script.Parent.Parent.sim.quests)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])

local Guide = {}
Guide.W, Guide.LINES = 420, 2 -- 안내 글의 칸(화면 틀의 고운 격자의 점 · 작은 글씨)
Guide.UNTIL = 5 -- 이 레벨이 지나면 조작 안내는 뜨지 않는다(퀘스트의 길잡이는 알리미가 한다)

-- 지금 띄울 안내를 고른다. s = 지금의 상태:
--  { level, quests(book), scene(장면 이름표), touch(스마트폰 단추인가), nearNpc(가까이 선 주민의 id), drop(주울 것이 발밑에 있는가), hpShare(체력 0~1), potions(가방의 물약 수),
--    ap · sp(안 찍은 점수), key = function(하는 일) → 키 이름, slotOf = function(갈래 "mob" · "boss" · "move" · "potion") → 그것이 놓인 칸의 키 이름과 이름(없으면 nil) }
--  돌려주는 것: 안내 글(없으면 nil). 화면을 모르는 셈이라 자동 검사가 그대로 부른다
-- 튜토리얼이 따라가는 두 퀘스트: 첫 퀘스트(「첫 기술」)와 줄에서 그 바로 다음 것(첫 사냥) — 자료에서 읽는다(줄의 차례가 바뀌어도 따라간다)
local FIRST = Quests.FIRST.quest
local SECOND = nil
for _, def in Quests.list do
	if def.after == FIRST and def.playable then
		SECOND = def
	end
end
local PREY = "몬스터" -- 첫 사냥에서 잡는 몬스터의 이름
do
	local step = SECOND and SECOND.steps[1]
	local mob = step and step.mob and COMBAT.mobs[step.mob]
	if mob then
		PREY = mob.name
	end
end

-- 다른 세계에서 시작하는 직업(2026-12-24 S851 — 아르테의 「사슴신의 숲」)의 안내: 잎새에게 말 걸기 → 문으로 마을에 → (하얀 화살을 받은 뒤) 줍기 · 물약 · 점수 찍기 · 첫 사냥
--  첫 사냥(하얀 화살을 받은 바로 다음 퀘스트)을 돌려주면 그 뒤로는 어떤 안내도 뜨지 않는다 — 다른 직업의 안내(Guide.pick)와 같은 규칙 · 글은 제가 정한 것
local function pickWorld(s, book, key): (string?, any?)
	local first = Quests.firstOf(book)
	local hunt = Quests.def(first.hunt)
	local st = book[first.quest]
	if not st then
		if s.nearNpc == first.npc then
			return if s.touch then "「말 걸기」 단추: 잎새에게 말을 건다" else ("%s 키: 잎새에게 말을 건다"):format(key("up"))
		end
		return if s.touch then "왼쪽 아래의 조이스틱으로 걷는다 — 잎새에게 간다" else ("%s %s 키로 걷는다 — 잎새에게 간다"):format(key("left"), key("right"))
	elseif not st.done then
		if s.scene == first.scene then
			return if s.touch then "왼쪽 끝의 문 앞에서 「들어가기」 단추: 마을로 내려간다" else ("왼쪽 끝의 문 앞에서 %s 키: 마을로 내려간다"):format(key("up"))
		end
		return nil
	elseif not Quests.finished(book, first.learn) or not hunt or Quests.finished(book, first.hunt) then
		return nil
	end
	return nil, hunt
end

function Guide.pick(s): string?
	if s.level > Guide.UNTIL then
		return nil
	end
	local book = s.quests or {}
	local key = s.key
	local ownHunt = nil
	if Quests.originOf(book) then
		if not Quests.homeOf(book) then
			return nil
		end
		local text, h = pickWorld(s, book, key)
		if text or not h then
			return text
		end
		ownHunt = h
	end
	local first, second = book[FIRST], if SECOND then book[SECOND.id] else nil
	local SECOND, PREY = SECOND, PREY -- (아르테는 제 첫 사냥 — 위 pickWorld)
	if ownHunt then
		first, second, SECOND = { done = true }, book[ownHunt.id], ownHunt
		local step = ownHunt.steps[1]
		PREY = if COMBAT.mobs[step.mob] then COMBAT.mobs[step.mob].name else PREY
	end
	-- 튜토리얼(첫 기술 → 첫 사냥)이 끝났으면 더 가르치지 않는다
	if second and second.done then
		return nil
	end
	-- ① 첫 퀘스트 「첫 기술」: 사제에게 걸어가서 말을 걸어 받고, 한 번 더 말을 걸어 끝낸다(새 캐릭터 — Lv.1). 받기 전(first == nil)에도 뜬다 — 퀘스트는 저절로 받지 않는다
	if not (first and first.done) and s.level <= 2 then -- (<= 1 → <= 2: 꿈(튜토리얼)은 늘 Lv.2로 끝난다 — 2026-11-19 새 플레이어 조사: 사당에서 깬 새 캐릭터에게 이 안내가 한 번도 뜨지 않았다)
		if s.scene ~= "in_shrine" then
			return "달의 사당의 그믐 사제에게 간다"
		elseif s.nearNpc == "master" then
			local what = if first then "한 번 더 말을 걸어 「첫 기술」을 끝낸다" else "그믐 사제에게 말을 걸어 「첫 기술」을 받는다"
			return if s.touch then ("「말 걸기」 단추: %s"):format(what) else ("%s 키: %s"):format(key("up"), what)
		end
		return if s.touch then "왼쪽 아래의 조이스틱으로 걷는다 — 그믐 사제에게 간다" else ("%s %s 키로 걷는다 — 그믐 사제에게 간다"):format(key("left"), key("right"))
	end
	-- ② 주울 것이 발밑에 있다
	if s.drop then
		return if s.touch then "「줍기」 단추: 떨어진 것을 줍는다" else ("%s 키: 떨어진 것을 줍는다"):format(key("pickup"))
	end
	-- ③ 체력이 절반 아래다
	if s.hpShare < 0.5 and s.potions > 0 then
		local potionKey = s.slotOf("potion")
		if potionKey then
			return if s.touch then "물약 단추: 체력을 되찾는다" else ("%s 키: 물약을 마신다"):format(potionKey)
		end
	end
	-- ④ 처음 받은 점수를 찍는다(능력치 → 스킬) — 길 안내보다 먼저: 찍지 않으면 사냥이 느리다. 처음 점수를 받은 Lv.2에서만(그 뒤의 레벨업마다 되풀이하지 않는다)
	if s.level == 2 then
		if s.ap > 0 then
			return if s.touch then "「전체」 → 능력치: 받은 점수를 찍는다(「자동으로 찍기」)" else ("%s 키: 능력치 창 — 받은 점수를 찍는다(「자동으로 찍기」)"):format(key("win:stat"))
		elseif s.sp > 0 then
			return if s.touch then "오른쪽 위의 「스킬」: 스킬 포인트로 스킬을 올린다(「추천대로 찍기」)" else ("%s 키: 스킬 창 — 스킬 포인트로 스킬을 올린다(「추천대로 찍기」)"):format(key("win:skill"))
		end
	end
	-- ⑤ 첫 사냥(줄에서 첫 퀘스트 바로 다음 것 — 지금은 「등불 심지」): 받기 전에는 샛별에게, 받은 뒤에는 문 밖으로, 사냥터에서는 기술의 키
	if first and first.done and not (second and second.done) then
		if not second then
			if s.scene == "in_shrine" then
				return if s.touch then "문 앞에서 「들어가기」 단추: 사당 밖으로 나간다" else ("문 앞에서 %s 키: 사당 밖으로 나간다"):format(key("up"))
			elseif s.scene == "town" then
				return if s.touch
					then "「점프」로 뛴다 · 조이스틱 아래 + 「점프」로 내려간다 — 샛별은 맨 아래 길의 왼쪽"
					else ("%s 키로 뛴다 · %s + %s 키로 내려간다 — 샛별은 맨 아래 길의 왼쪽"):format(key("jump"), key("down"), key("jump"))
			end
		elseif SECOND and not Quests.isReady(book, SECOND.id) then
			if s.scene == SECOND.scene then
				local mobKey, mobName = s.slotOf("mob")
				local moveKey, moveName = s.slotOf("move")
				if s.touch then
					return ("오른쪽 아래의 기술 단추로 %s을 쓰러뜨린다"):format(PREY)
				elseif mobKey and moveKey then
					return ("%s을 쓰러뜨린다 — %s 키: %s · %s 키: %s"):format(PREY, mobKey, mobName, moveKey, moveName)
				end
			elseif s.scene == "town" then
				return if s.touch then "마을 왼쪽 끝의 문 앞에서 「들어가기」 단추: 마을 어귀로 나간다" else ("마을 왼쪽 끝의 문 앞에서 %s 키: 마을 어귀로 나간다"):format(key("up"))
			end
		end
	end
	return nil
end

return Guide
