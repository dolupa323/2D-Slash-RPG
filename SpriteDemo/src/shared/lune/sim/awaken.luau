-- 각성기(Lv.150 — 2026-11-14 · 공방 design/jobs.js의 AWAKEN · 직업마다 하나 = classes.generated의 awaken)
--  사용자: "이펙트가 시작하기시작하면 무적이고 … 이 각성기를 그냥 주는게 아니라 … 각성기를 얻는 퀘스트를 부여받고 그 퀘스트는 꽤 난이도가 있는형태로 해서 얻으면 상당한 각성기를 얻는형식으로한다.
--   이 각성기는 기본적으로 쿨 60초에 보스에서는 한번밖에 못쓰고, 사냥터에서는 60초에 한번쓰는식으로 설계를한다"
--  · 배우기: 스킬 포인트로 찍지 않는다 — 각성 퀘스트(awaken.quest — 윤슬 호수 메인 「계승의 시련」)를 마치면 레벨 1(마스터 1). 초기화 · 레벨 맞추기 · 불러오기를 거쳐도 남는다(Awaken.grant)
--  · 무적: 쓰는 순간부터 guard초(combat.generated cast의 guard — 이펙트가 끝날 때까지) 보통 공격은 받지 않는다. 보스의 기믹(트루 데미지 · 즉사 — 대분화 · 만월 …)은 지나 들어온다(2026-12-27 S872 · Hero.hurt의 gim)
--  · 다시 쓰기: 보스와 싸우는 방(Room:bossFight — 보스가 서 있다 · 주간 보스의 방) · 길드 보스의 방(2026-12-08)에서는 그 싸움에 한 번(방의 awakeUsed — 방이 새로 지어지면 다시) · 그 밖에서는 60초
--    보스 방에서 쓰면 다시 쓰기를 LOCK초로 잠가 칸이 어둡게 남는다 → 싸움이 끝나거나 방을 나가면(Awaken.release — 서버가 1초마다 본다) 60초로 돌아간다
local root = script.Parent.Parent
local CLASSES = require(root.data["classes.generated"])
local COMBAT = require(root.data["combat.generated"])

local Awaken = {}
Awaken.ID = {} :: { [string]: string } -- [직업] = 각성기
Awaken.OF = {} :: { [string]: string } -- [각성기] = 직업
Awaken.QUEST = nil :: string?
Awaken.LV = 150
Awaken.OPEN = true -- 플레이어에게 열었는가(공방 design/jobs.js AWAKEN.open — 2026-11-16 사용자: "각성기는 아직 업데이트 안되는거지? 막아뒀지?"): false면 서버가 각성기를 받지 않는다(관리자만 · server world.luau)
Awaken.LOCK = 99999 -- 보스와의 싸움에서 쓴 뒤 다시 쓰기를 잠그는 시간(초 — 싸움이 끝나면 풀린다)
for class, c in CLASSES.classes do
	if c.awaken then
		Awaken.ID[class] = c.awaken.id
		Awaken.OF[c.awaken.id] = class
		Awaken.QUEST = c.awaken.quest
		Awaken.LV = c.awaken.lv or Awaken.LV
		if c.awaken.open == false then
			Awaken.OPEN = false
		end
	end
end

function Awaken.is(id: any): boolean
	return typeof(id) == "string" and Awaken.OF[id] ~= nil
end

-- 그 직업의 각성기(없으면 nil)
function Awaken.idOf(class: string): string?
	return Awaken.ID[class]
end

-- 각성 퀘스트를 마쳤는가
function Awaken.earned(h): boolean
	local quests = require(script.Parent.quests)
	return Awaken.QUEST ~= nil and h.quests ~= nil and quests.finished(h.quests, Awaken.QUEST) -- (아르테는 제 메인 「빈손」이 이것을 대신한다 — sim/quests.luau eq · 2026-12-26 S864)
end

-- 배운 것으로 적는다(퀘스트를 마쳤으면 — 스킬 초기화 · 레벨 맞추기 · 불러오기 · 퀘스트를 마친 뒤에 부른다). 새로 배웠으면 true
function Awaken.grant(h): boolean
	local id = Awaken.ID[h.class]
	if id and Awaken.earned(h) and (h.skills[id] or 0) < 1 then
		h.skills[id] = 1
		return true
	end
	return false
end

-- 지금 무적인가(각성기를 쓰는 동안)
function Awaken.guarding(h): boolean
	return (h.awakeT or 0) > 0
end

-- 한 번만 쓰는 싸움인가: 보스와 싸우는 방(Room:bossFight) · 길드 보스의 방(scene.gboss — 수호목은 보스로 친다)
--  2026-12-08 사용자: "일부직업 길드보스에서 타이밍맞춰서 각성기 두번돌린다 … 길드보스는 완전히 본인의 Dps를 증명하는장소여야해 버그나 … 적용되면안되는거야"
--   — 길드 보스의 방은 보스가 서 있는 방이 아니라(Room:bossFight = false) 다시 쓰기가 60초였고, 재는 시간도 첫 타부터 60초라 첫 타와 끝 바로 앞에 두 번 들어갔다.
--   이제 들어갈 때마다 한 번(방이 새로 지어진다 — in_gboss#<번호>). 나오면 잠금이 풀려 다시 쓰기 60초로
function Awaken.once(room): boolean
	if not room then
		return false
	end
	if room.scene and room.scene.gboss then
		return true
	end
	return room:bossFight()
end

-- 이 방에서 쓸 수 있는가: 보스와의 싸움에서 이미 썼으면 false
function Awaken.can(room, h): boolean
	return not (room and room.awakeUsed and room.awakeUsed[h.id])
end

-- 썼다(첫 구간이 받아들여진 때): 무적 · 다시 쓰기 · 보스와의 싸움이면 그 싸움 동안 잠근다
function Awaken.used(room, h, id: string, now: number)
	local def = COMBAT.cast[id]
	h.awakeT = math.max(h.awakeT or 0, (def and def.guard) or 4.4)
	if Awaken.once(room) then
		room.awakeUsed = room.awakeUsed or {}
		room.awakeUsed[h.id] = true
		h.cds[id] = now + Awaken.LOCK
		h.awakeLock = room -- (그 싸움의 방 — 풀 때 그 방의 표시도 지운다: 같은 이야기의 방에서 다음 싸움에는 다시 쓴다)
	else
		h.cds[id] = now + ((def and def.cd) or 60)
	end
end

-- 잠금을 풀 때인가(보스와의 싸움이 끝났다 · 그 방을 떠났다) — 풀었으면 true(화면에 알린다)
function Awaken.release(h, room, now: number): boolean
	if not h.awakeLock then
		return false
	end
	local fight = h.awakeLock
	if room == fight and Awaken.once(room) then
		return false -- 아직 그 싸움 중이다(그 방에 있다)
	end
	if typeof(fight) == "table" and fight.awakeUsed then
		fight.awakeUsed[h.id] = nil
	end
	h.awakeLock = nil
	local id = Awaken.ID[h.class]
	local cd = (id and COMBAT.cast[id] and COMBAT.cast[id].cd) or 60
	if id and (h.cds[id] or 0) > now + cd then
		h.cds[id] = now + cd
	end
	return true
end

-- 시간이 흐른다(무적이 줄어든다)
function Awaken.tick(h, dt: number)
	if h.awakeT then
		h.awakeT = math.max(0, h.awakeT - dt)
		if h.awakeT <= 0 then
			h.awakeT = nil
		end
	end
end

return Awaken
