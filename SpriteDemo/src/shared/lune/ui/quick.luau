-- 퀵슬롯의 셈 — 화면 가운데 아래의 스킬 칸(여섯 x 두 줄). 그리지는 않는다: 화면(client/lune/hud.luau · boot.luau)과 서버(sim/hero.luau), 테스트가 같이 쓴다.
--  사용자 2026-10-07: "스킬키를 단축키에 등록하기 쉬워야합니다. … 드래그앤 드랍으로 배치도 되어야하고, 스킬탭에서 스킬아이콘을 꾹누르거나 클릭하면 퀵슬롯쪽이 반짝거리고 거기서 퀵슬롯을 누르면 배치된다던가"
--  키는 스킬이 아니라 칸에 붙는다(칸마다 키 하나). 칸에는 스킬의 이름표나 소비 아이템의 이름표("potion1" … — data/items.generated.luau의 GOODS)가 놓인다. 빈 칸은 false.
--   소비 아이템은 저마다 따로 놓는다(사용자 2026-10-08 — 가방의 진짜 아이템이다): 작은 달빛 물약과 큰 달빛 물약은 다른 칸. 칸의 숫자 = 가방에 든 그 아이템의 수.
--  값과 놓는 법은 공방 js/lune/design/ui.js의 QUICK · quickPlace · quickClear · quickStart(횡스크롤 시험 탭이 같은 셈으로 논다) — data/ui.generated.luau의 quick.
local UI = require(script.Parent.Parent.data["ui.generated"])
local ITEMS = require(script.Parent.Parent.data["items.generated"])

local GOODS = {}
for _, g in ITEMS.GOODS do
	GOODS[g.id] = g
end

local PICS = require(script.Parent.Parent.data["kit.generated"]).parts.pics.icons -- 화면의 그림(24x24)의 이름들
local Q = {}
Q.show = nil :: ((string) -> string)? -- 그 칸에 지금 보일 스킬의 이름표(무니의 「가호」 — 화면 boot가 넣어 준다)
Q.DATA = UI.quick
Q.N = UI.quick.n -- 칸의 수
Q.COLS = UI.quick.cols -- 한 줄
Q.START_POTION = UI.quick.potion -- 새 캐릭터의 첫 칸에 놓이는 물약(작은 달빛 물약)
Q.seqFirst = nil :: ((string, number) -> string?)? -- 시퀀스의 첫 칸(가지 · 번호 → 이름표 — 화면이 넣어 준다 · 2026-10-30)
Q.OLD_POTION = "potion" -- 예전 저장의 물약 칸(물약이 한 가지였을 때의 이름표) — Q.renew가 지금의 이름표로 바꾼다

-- 칸에 놓인 것이 소비 아이템이면 그 자료(스킬이면 nil)
function Q.item(what: any)
	return if typeof(what) == "string" then GOODS[what] else nil
end
-- 물약인가(다시 마시기까지가 칸에 덮인다 — 2026-10-27 3초)
function Q.isPotion(what: any): boolean
	local g = Q.item(what)
	return g ~= nil and g.kind == "potion"
end

-- 칸에 놓인 것이 펫 · 탈것이면 "pet" · "mount"(2026-10-21 사용자: 가방의 캐시 탭에서 꺼내기 · 타기 — 퀵슬롯에 놓으면 그 키로 꺼내고 넣고 타고 내린다)
-- 시퀀스의 칸이면 그 구석에 적는 글 「S1」(스킬 시퀀스) · 「B1」(버프 시퀀스)(2026-10-30 — 스킬과 헷갈리지 않게) · 아니면 nil
function Q.seqMark(what: any): string?
	if typeof(what) ~= "string" then
		return nil
	end
	local b = string.match(what, "^bseq_(%d+)$")
	local k = string.match(what, "^seq_(%d+)$")
	local M = UI.skillWords.seq.mark
	return if b then (string.gsub(M.buff, "{n}", b)) elseif k then (string.gsub(M.skill, "{n}", k)) else nil
end

function Q.ride(what: any): string?
	if typeof(what) ~= "string" then
		return nil
	end
	if string.sub(what, 1, 4) == "pet_" then
		return "pet"
	elseif string.sub(what, 1, 6) == "mount_" then
		return "mount"
	end
	return nil
end

-- 폰의 단추 배치에만 놓이는 「하는 일」: 점프 · 상호작용(2026-10-21 사용자: "모바일에서 상호작용, 점프키 같은거 위치 다 바꿀수있어야해요 드래그앤 드랍으로 다른 버튼들처럼").
--  { [이름표] = { home = 처음 놓이는 칸, name = 단추의 글 } } — 공방 ui.js의 QUICK.acts. 늘 하나씩 있다(빼지도 · 밖에서 온 것으로 덮지도 못한다 — 끌어서 자리만 바꾼다)
Q.ACTS = UI.quick.acts or {}
local ACT_KIND = { act_jump = "jump", act_interact = "interact" }
-- 칸에 놓인 것이 점프 · 상호작용이면 "jump" · "interact"
function Q.act(what: any): string?
	return if typeof(what) == "string" and Q.ACTS[what] then ACT_KIND[what] else nil
end

-- 칸에 놓인 것의 그림 이름(화면의 그림 24x24 — 공방의 아이콘 이름). 점프 · 상호작용은 그림이 없다(단추에 글로 적는다 — touch.luau)
-- 버프 칸 · 설명의 스킬 그림(2026-11-20): 그 이름표의 그림이 있으면 그것 · 없고 무니의 「가호」의 얼굴(<이름표>_g)이면 그 스킬의 그림
local FACE_BASE = require(script.Parent.Parent.data["combat.generated"]).faceBase or {}
function Q.skillPic(id: string): string
	if not PICS["skill_" .. id] and FACE_BASE[id] then
		return "skill_" .. FACE_BASE[id]
	end
	return "skill_" .. id
end
function Q.pic(what: string): string?
	if Q.ACTS[what] then
		return nil
	end
	local g = GOODS[what]
	if g then
		return g.icon
	end
	if Q.ride(what) then
		return "ride_" .. what -- 펫 · 탈것의 그림(달빛 상점의 것과 같다)
	end
	-- 시퀀스(2026-10-30 — sim/sequence.luau): 넣어 둔 첫 칸의 그림 · 비었으면 스킬 창의 그림. seqFirst(가지, 번호) = 그 시퀀스의 첫 칸(화면 boot가 넣어 준다)
	local b = tonumber(string.match(what, "^bseq_(%d+)$"))
	local k = tonumber(string.match(what, "^seq_(%d+)$"))
	if b or k then
		local first = Q.seqFirst and Q.seqFirst(if b then "buff" else "skill", (b or k) :: number)
		return if first and not string.match(first, "seq_") then (Q.pic(first) or "menu_skill") else "menu_skill"
	end
	-- 무니의 두 얼굴(2026-11-20): 지금 「가호」면 그 스킬의 얼굴(<이름표>_g)의 그림 — 그 그림이 아직 없으면 그 스킬의 그림 그대로. Q.show = 지금 보일 이름표(화면 boot가 넣어 준다)
	local show = if Q.show then Q.show(what) else what
	if show ~= what and not PICS["skill_" .. show] then
		show = what
	end
	return "skill_" .. show
end

-- 예전 저장의 칸들을 지금 꼴로: "potion" → potionId(그때 마시던 물약). 꼴이 다른 것은 그대로 돌려준다(Q.clean이 걸러 낸다)
function Q.renew(list: any, potionId: string): any
	if typeof(list) ~= "table" then
		return list
	end
	local out = table.clone(list)
	for k, v in out do
		if v == Q.OLD_POTION then
			out[k] = potionId
		end
	end
	return out
end

local function copy(slots)
	local out = table.create(Q.N, false)
	for i = 1, Q.N do
		out[i] = slots[i] or false
	end
	return out
end

local function find(slots, what): number?
	for i = 1, Q.N do
		if slots[i] == what then
			return i
		end
	end
	return nil
end
Q.find = find

-- 칸에 놓는다: what(스킬 · 소비 아이템의 이름표)을 j째 칸에. 이미 다른 칸에 있던 것이면 두 칸이 자리를 바꾼다.
--  창(스킬 창 · 가방)에서 온 것이면 그 칸에 있던 것은 빠진다. 새 칸들을 돌려준다(못 놓으면 nil)
function Q.place(slots, what: string, j: number)
	if typeof(what) ~= "string" or what == "" or j < 1 or j > Q.N or j % 1 ~= 0 then
		return nil
	end
	local out = copy(slots)
	local i = find(out, what)
	if i == j then
		return out
	end
	if not i and Q.ACTS[out[j]] then
		return nil -- 점프 · 상호작용(폰)은 밖에서 온 것으로 덮지 않는다 — 끌어서 자리만 바꾼다(2026-10-21)
	end
	local old = out[j]
	out[j] = what
	if i then
		out[i] = old
	end
	return out
end

-- 칸에서 뺀다(소비 아이템도 빠진다 — 가방의 소비 탭에서 다시 끌어다 놓는다)
function Q.clear(slots, i: number)
	if i < 1 or i > Q.N or Q.ACTS[slots[i]] then
		return nil -- (점프 · 상호작용은 빼지 못한다 — 2026-10-21)
	end
	local out = copy(slots)
	out[i] = false
	return out
end

-- 새 캐릭터의 칸: start의 차례대로(물약 · 사냥기 · 보스기 · 이동기 — 스킬은 그 갈래의 첫 스킬). skills = { { id, type } … }
function Q.start(skills)
	local out = table.create(Q.N, false)
	for k, kind in UI.quick.start do
		if kind == "potion" then
			out[k] = Q.START_POTION
		else
			for _, s in skills do
				if s.type == kind or (kind == "form" and s.start) then -- (form 칸 = 그 직업이 처음부터 받는 그 밖의 스킬: 리퍼의 첫 소환수 — 2026-12-01 · 그 전: 사신화)
					out[k] = s.id
					break
				end
			end
		end
	end
	-- 사냥기 · 보스기가 따로 없는 직업(궁수 — 평타 하나를 사냥 · 보스에서 계속 쓴다: 2026-12-23 S845): 처음부터 받는 그 평타(form 칸에 놓였다)를 사냥기 칸으로 옮긴다
	local mobAt, formAt = table.find(UI.quick.start, "mob"), table.find(UI.quick.start, "form")
	if mobAt and formAt and out[mobAt] == false and out[formAt] ~= false then
		out[mobAt], out[formAt] = out[formAt], false
	end
	return out
end

-- 스마트폰의 단추 배치. 단추가 있는 칸은 Q.TOUCH뿐이다(공방 basics.js의 TOUCH —
--  사용자 2026-10-13(폰에서 해 보고): "모바일에서 상호작용 버튼 아래에 있는 버튼 없애고" → 칸 1의 단추가 없어졌다. 칸 2 ~ 12의 열하나).
--  단추가 없는 칸에 놓인 것은 단추가 있는 첫 빈 칸으로 옮긴다(빈 칸이 없으면 뺀다) — 새 캐릭터의 물약은 칸 5로, 전에 칸 1에 놓아 둔 것도 들어올 때 옮겨진다.
--  공방 js/lune/design/ui.js의 quickTouchFix와 같은 셈(data/ui.generated.luau의 quick.touchCheck로 맞춰 본다)
Q.TOUCH = UI.quick.touch
local hasTouch = {}
for _, i in Q.TOUCH do
	hasTouch[i] = true
end
--  2026-10-21: 점프 · 상호작용(Q.ACTS)은 늘 하나씩 — 없으면 처음 칸(home)에 넣는다(거기 있던 것은 단추가 있는 첫 빈 칸으로 · 빈 칸이 없으면 빠진다). 둘 이상이면 첫 것만 남긴다
local ACT_ORDER = { "act_jump", "act_interact" } -- (공방의 Object.entries(QUICK.acts)와 같은 차례)
local function firstFree(out): number?
	for _, j in Q.TOUCH do
		if not out[j] then
			return j
		end
	end
	return nil
end
function Q.touchFix(slots)
	local out = copy(slots)
	for k = 1, Q.N do
		if not hasTouch[k] and out[k] then
			local j = firstFree(out)
			if j then
				out[j] = out[k]
			end
			out[k] = false
		end
	end
	for _, id in ACT_ORDER do
		local a = Q.ACTS[id]
		if a then
			local at = find(out, id)
			if at then
				for k = at + 1, Q.N do
					if out[k] == id then
						out[k] = false
					end
				end
			else
				local old = out[a.home]
				out[a.home] = id
				if old then
					local j = firstFree(out)
					if j then
						out[j] = old
					end
				end
			end
		end
	end
	return out
end
-- ---------- 폰의 쪽(2026-11-25 사용자: "지금 모바일 버튼이 너무 부족하거든? 그래서 메이플 스토리 m 처럼 페이지 넘겨서 설정할수있게해서 1페이지 버튼 넘겨서 2페이지 버튼
--  이런식으로 엄청나게 많은스킬을 배치해서 쓸수있게 해줘야해") ----------
--  1쪽 = tslots(지금까지의 배치 그대로) · 2쪽부터 = 칸마다 따로 놓는 목록(같은 N칸 — 단추가 있는 칸만 쓴다).
--  점프 · 상호작용(Q.ACTS)은 1쪽에만 있고, 그것이 놓인 단추는 어느 쪽에서나 그대로 보인다(쪽을 넘겨도 뛰고 줍는 단추가 사라지지 않게 — 제가 정한 것).
--  쪽 수 = 공방 ui.js QUICK.pages(basics.js TOUCHSKILL.pages와 같다)
Q.PAGES = UI.quick.pages or 1
-- 2쪽부터의 목록을 바로잡는다(base = 1쪽): 점프 · 상호작용은 뺀다 · 단추가 없는 칸 · 1쪽이 점프 · 상호작용에 쓰는 칸에 놓인 것은 쓸 수 있는 첫 빈 칸으로(없으면 뺀다)
function Q.pageFix(list, base)
	local out = copy(list)
	base = base or {}
	local function blocked(k: number): boolean
		return not hasTouch[k] or Q.ACTS[base[k]] ~= nil
	end
	for k = 1, Q.N do
		if Q.ACTS[out[k]] then
			out[k] = false
		end
	end
	for k = 1, Q.N do
		if out[k] and blocked(k) then
			local moved = out[k]
			out[k] = false
			for _, j in Q.TOUCH do
				if not out[j] and not blocked(j) then
					out[j] = moved
					break
				end
			end
		end
	end
	return out
end
-- 화면에 보이는 칸들: 1쪽(base) 위에 page쪽의 것을 얹는다(점프 · 상호작용이 놓인 단추는 1쪽의 것 그대로). page가 nil이면 1쪽 그대로
function Q.merge(base, page)
	local out = copy(base)
	if typeof(page) == "table" then
		for _, k in Q.TOUCH do
			if not Q.ACTS[base[k]] then
				out[k] = page[k] or false
			end
		end
	end
	return out
end
-- 빈 쪽들(2쪽부터 — 새 캐릭터)
function Q.blankPages()
	local out = {}
	for p = 2, Q.PAGES do
		out[p - 1] = table.create(Q.N, false)
	end
	return out
end

-- 새 캐릭터의 스마트폰 배치: 처음 차림(Q.start)에서 단추가 없는 칸의 것을 옮긴 것
function Q.touchStart(skills)
	-- 큰 단추의 칸(사냥기 · 보스기 · 이동기)이 빈 직업(궁수 — 보스기가 따로 없다: 2026-12-23 S845)도 물약은 다른 직업과 같은 칸(5)에 놓인다:
	--  빈 큰 단추를 잠깐 막아 두고 옮긴 뒤 다시 비운다(그 칸은 나중에 배우는 스킬의 자리)
	local pc = Q.start(skills)
	local held = {}
	for k, kind in UI.quick.start do
		if (kind == "mob" or kind == "boss" or kind == "move") and pc[k] == false then
			pc[k] = "_hold"
			held[k] = true
		end
	end
	local out = Q.touchFix(pc)
	for k in held do
		out[k] = false
	end
	return out
end

-- 밖에서 온 칸들(클라이언트가 보낸 것 · 저장된 것)을 살핀다: 꼭 N칸, 칸마다 false · 놓아도 되는 것(ok(id)가 참 — 배운 스킬 · 소비 아이템), 겹치는 것 없이.
--  말이 되면 깨끗한 칸들을, 아니면 nil을 돌려준다
function Q.clean(list: any, ok: (string) -> boolean)
	if typeof(list) ~= "table" then
		return nil
	end
	local out = table.create(Q.N, false)
	local seen = {}
	for k in list do
		if typeof(k) ~= "number" or k < 1 or k > Q.N or k % 1 ~= 0 then
			return nil
		end
	end
	for i = 1, Q.N do
		local v = list[i]
		if v == nil or v == false then
			out[i] = false
		elseif typeof(v) == "string" and #v <= 40 and not seen[v] and ok(v) then
			seen[v] = true
			out[i] = v
		else
			return nil
		end
	end
	return out
end

-- 윗줄(둘째 줄)에 놓인 것이 있는가 — 있으면 윗줄도 늘 보인다
function Q.usesTop(slots): boolean
	for _, i in UI.quick.rows[2] do -- 윗줄의 칸(2026-10-21 — 번호가 아니라 줄의 표로: 새 칸 14는 윗줄 끝)
		if slots[i] then
			return true
		end
	end
	return false
end

return Q
