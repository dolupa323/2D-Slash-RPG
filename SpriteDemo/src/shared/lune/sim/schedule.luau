-- 스케줄러(2026-11-03 사용자 "스케줄러를 만들어서 모바일,pc 에서 스케줄러 ui 가 나오고 일일퀘스트, 보스 했는지 이번주 잡았는지, 오늘 깼는지 던전 이런거 보이고
--  깨면 체크표시되고 메이플에 스케줄러기능이있어 참고하면된다"). 메이플스토리의 스케줄러(일일 · 주간 컨텐츠의 진행과 보스 클리어 현황을 한 창에서 — 끝낸 것에 체크)처럼
--  이 캐릭터가 매일 · 매주 할 일을 모아 보여 준다(보기만 한다 — 하는 곳은 그 자리: 게시판 · 토벌대장 · 던전의 문 · 보스의 문).
--  일일: 출석(계정) · 일일 의뢰(게시판마다 — 오늘 낸 의뢰 / 둘) · 수정 틈 토벌(오늘 받은 보상 / 둘) · 던전마다(오늘 끝냈나)
--  주간: 보스마다(이번 주 격파 — 노말 · 하드 가운데 하나)
--  줄 = { id, name, text, done(체크) , locked(아직 열리지 않았다 — 흐림), go(「→」 바로가기를 누를 수 있다 — 2026-11-27) } · 셈만 한다(저장을 바꾸지 않는다 — 날이 바뀐 기록은 0으로 읽는다)
--  글은 공방 js/lune/design/ui.js의 SCHEDULE(ui.generated의 schedule) · 창은 client/lune/ui/scheduleWindow.luau · 공방 시험 탭 ui/paint.js의 paintSchedule
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local CITY = require(lune.data["city.generated"])
local Daily = require(script.Parent.daily)
local Weekly = require(script.Parent.weekly)
local Attend = require(script.Parent.attend)
local Quests = require(script.Parent.quests) -- (보스 퀘스트를 받을 수 있는가 · 주는 주민 — 2026-12-04 S616)
local Format = require(lune.ui.format)

local Schedule = {}
local W = UI.schedule

-- 일일 의뢰 게시판의 차례(여는 레벨이 낮은 것부터)
local function boards(): { string }
	local list = {}
	for region in Daily.DATA.boards do
		table.insert(list, region)
	end
	table.sort(list, function(a, b)
		local fa, fb = Daily.DATA.boards[a].from or 0, Daily.DATA.boards[b].from or 0
		return if fa ~= fb then fa < fb else a < b
	end)
	return list
end

-- 남은 시간 글(「3시간 12분」 · 「12분」)
local function leftText(s: number): string
	local m = math.max(1, math.ceil(s / 60))
	if m >= 60 then
		return Format.fill(W.hour, { h = math.floor(m / 60), m = m % 60 })
	end
	return Format.fill(W.min, { m = m })
end
Schedule.leftText = leftText

-- h = 캐릭터 · acct = 계정(출석 — 없으면 그 줄을 뺀다) · now = 지금(초)
function Schedule.view(h, acct, now: number)
	local today = Daily.dayOf(now)
	local daily, weekly = {}, {}
	-- 출석(계정의 것 — 그날 처음 들어오면 칸이 차고, 받으면 끝)
	local att = acct and acct.att
	if att then
		local ready = Attend.ready(att)
		local checked = att.last == today
		table.insert(daily, { id = "attend", name = W.attend, text = if ready > 0 then Format.fill(W.claim, { n = ready }) elseif checked then W.done else Format.fill(W.today, { a = 0, b = 1 }), done = checked and ready <= 0, locked = false })
	end
	-- 일일 의뢰: 게시판마다 오늘 낸 수 / 의뢰 수(여는 레벨 전이면 잠김)
	for _, region in boards() do
		local b = Daily.DATA.boards[region]
		local need = math.max(Daily.DATA.from, b.from or 0)
		local st = h.daily and h.daily[region]
		local n, done = b.perDay or Daily.DATA.perDay or 2, 0 -- (게시판마다의 수 — 기도 탑 = 셋)
		if st and st.day == today then
			n = #st.tasks
			for _, t in st.tasks do
				if t.st == Daily.DONE then
					done += 1
				end
			end
		end
		local locked = h.level < need
		table.insert(daily, { id = "daily:" .. region, name = Format.fill(W.daily, { place = b.name }), text = if locked then Format.fill(W.low, { a = need }) elseif done >= n then W.done else Format.fill(W.today, { a = done, b = n }), done = not locked and done >= n, locked = locked })
	end
	-- 수정 틈 토벌: 오늘 받은 보상 / 하루의 수
	do
		local D = CITY.rift
		local r = h.rift or {}
		local used = if r.day == today then r.used or 0 else 0
		local need = D.tiers[1].lv
		local locked = h.level < need
		table.insert(daily, { id = "rift", name = W.rift, text = if locked then Format.fill(W.low, { a = need }) elseif used >= D.perDay then W.done else Format.fill(W.today, { a = used, b = D.perDay }), done = not locked and used >= D.perDay, locked = locked })
	end
	-- 던전마다: 오늘 끝냈나(문은 그 퀘스트를 끝내야 열린다 · 레벨 구간)
	--  (2026-12-01 던전이 열셋(Lv.30 ~ 160)이 되었다 — 모두 적으면 줄이 열셋이라, 지금 레벨의 구간 것 · 오늘 끝낸 것만 적는다. 첫 구간에 닿기 전(Lv.30 아래)에는 첫 던전 하나를 「잠김」으로)
	local inBand = false
	for _, t in CITY.dungeon.tiers do
		if h.level >= t.lv and h.level <= t.lvMax then
			inBand = true
		end
	end
	for i, t in CITY.dungeon.tiers do
		local q = h.quests and h.quests[t.quest]
		local open = q ~= nil and q.done == true
		local finished = ((h.rift or {}).dungeon or {})[t.id] == today
		local mine = h.level >= t.lv and h.level <= t.lvMax
		if not (mine or finished or (not inBand and i == 1 and h.level < t.lv)) then
			continue
		end
		local text, locked
		local take = false -- 던전의 문 퀘스트를 지금 받을 수 있다: 보스 줄(아래)과 같게 「퀘스트를 받는다」 + 「→」 = 그 주민 앞(2026-12-27 S868 — 전에는 「퀘스트를 끝내면 열린다」와 눌리지 않는 화살표뿐이었다)
		if finished then
			text, locked = W.done, false
		elseif q == nil and mine and Quests.state(h.quests or {}, h.level, t.quest) == "open" then
			text, locked, take = W.takeQuest or W.closed, true, true
		elseif not open then
			text, locked = W.closed, true
		elseif h.level < t.lv then
			text, locked = Format.fill(W.low, { a = t.lv }), true
		elseif h.level > t.lvMax then
			text, locked = Format.fill(W.high, { b = t.lvMax }), true
		else
			text, locked = Format.fill(W.today, { a = 0, b = 1 }), false
		end
		-- 문 퀘스트(dq)를 받아 두었으면 「닫힘」이어도 그 문 앞으로 간다(2026-12-03 사용자 "던전들 스케줄러이동되야하고" — 그 퀘스트는 문 앞에서 끝낸다 · 받은 사람만: 그 지역에 이미 닿았다)
		local took = q ~= nil and not q.done and h.level >= t.lv and h.level <= t.lvMax
		table.insert(daily, { id = "dungeon:" .. t.id, name = t.name, text = text, done = finished, locked = locked, doorQuest = took, take = take, quest = if take then t.quest else nil })
	end
	-- 주간 보스마다: 이번 주 격파(노말 · 하드 가운데 하나 — 한국 시간 목요일 0시에 다시)
	for _, b in Weekly.DATA.bosses do
		if b.dev or not require(script.Parent.reveal).open(b.id, now) then
			continue -- 퍼블리시하지 않는 보스(2026-11-04) · 아직 출현하지 않은 보스(2026-11-05 — 출현하면 줄이 생긴다)
		end
		local q = h.quests and h.quests[b.quest]
		local open = q ~= nil and q.done == true
		local mode = Weekly.done(h.rift, b.id, now)
		local need = b.normal and b.normal.need or 1
		local text, locked, take = nil, nil, false
		-- 보스 퀘스트를 아직 받지 않았다(2026-12-04 S616 — 사용자 "신규보스 메인퀘 말고 다른퀘스트 깨야하는거 인식이 너무 어려운데? 표시를하던가"):
		--  지금 받을 수 있으면 「퀘스트를 받는다」(금빛) + 「→」 = 그 퀘스트를 주는 주민 앞 · 레벨이 모자라면 「Lv.170부터」(그 퀘스트의 레벨) — 그 전에는 모두 「퀘스트를 끝내면 열린다」뿐이었다
		local qdef = if q == nil then Quests.def(b.quest) else nil
		if mode then
			text, locked = Format.fill(W.beaten, { mode = Weekly.DATA.modes[mode] and Weekly.DATA.modes[mode].name or "" }), false
		elseif qdef and Quests.state(h.quests or {}, h.level, b.quest) == "open" then
			text, locked, take = W.takeQuest or W.closed, true, true
		elseif qdef and h.level < qdef.lv then
			text, locked = Format.fill(W.low, { a = qdef.lv }), true
		elseif not open then
			text, locked = W.closed, true
		elseif h.level < need then
			text, locked = Format.fill(W.low, { a = need }), true
		else
			text, locked = Format.fill(W.week, { a = 0, b = 1 }), false
		end
		table.insert(weekly, { id = "boss:" .. b.id, name = b.name, text = text, done = mode ~= nil, locked = locked, take = take, quest = if take then b.quest else nil, doorQuest = q ~= nil and not q.done and h.level >= need }) -- (보스 퀘스트를 받아 두었으면 그 문 앞으로 — 던전과 같다)
	end
	-- 바로가기(2026-11-27): 갈 곳이 있고 잠기지 않은 줄만 「→」가 눌린다(끝낸 줄도 — 메이플처럼 이미 잡은 보스의 문 앞으로도) · 받을 보스 퀘스트가 있는 줄은 그 주민 앞으로(S616)
	for _, list in { daily, weekly } do
		for _, r in list do
			r.go = (not r.locked or r.doorQuest == true or r.take == true) and Schedule.targetRow(r) ~= nil
		end
	end
	local week = Weekly.view(h.rift, now)
	return { daily = daily, weekly = weekly, dayLeft = Daily.left(now), weekLeft = week.reset }
end

-- ---------- 바로가기(2026-11-27 사용자 "스케줄러에서 모든 컨텐츠 화살표버튼 눌러서 바로가기 기능추가해주고") ----------
--  메이플 스케줄러의 「이동」(공식 업데이트 안내: 컨텐츠를 이용할 수 있는 필드로 이동 · 선행 조건을 못 채운 컨텐츠는 제한 · 2026-03-19 「이미 완료한 보스 입장 대기 맵으로도 이동」)처럼:
--  줄의 「→」 = 그 컨텐츠를 하는 자리 — 일일 의뢰 = 그 게시판 앞 · 토벌 = 토벌대장 앞 · 던전 = 그 문 앞 · 주간 보스 = 그 보스의 문 앞(이번 주에 잡았어도 간다) · 출석 = 출석 창(옮기지 않는다).
--  잠긴 줄(레벨 · 퀘스트가 모자라다)은 가지 않는다. 무료 · 서버가 3초에 한 번(world.luau의 "ScheduleGo"). 갈 수 없는 곳(따로 된 방 — 보스 · 던전 · 토벌 · 꿈 · 스토리 · 연무장 · 배 · 감옥)에서는 쓰지 않는다 — 제가 정한 것
local SCENES = require(lune.data["scenes.generated"])
Schedule.GO_GAP = 3 -- 다시 누를 수 있기까지(초)

-- 그 장면(방)에서 바로가기를 쓸 수 있는가(들판 · 마을 · 쉼터 · 채널의 방만)
function Schedule.canLeave(key: any): boolean
	if typeof(key) ~= "string" then
		return false
	end
	local tail = string.match(key, "#(.*)$")
	if tail and not string.match(tail, "^c%d+$") then
		return false -- 따로 된 방(보스 #wn · 토벌 · 던전 · 스토리의 방 #번호)
	end
	local base = string.match(key, "^(.-)#") or key
	local sc = rawget(SCENES.scenes, base)
	if not sc or sc.rift or sc.inst or sc.dojo or sc.jail or (sc.bosses and #sc.bosses > 0) then
		return false
	end
	if require(script.Parent.tutorial).isDream(base) or require(script.Parent.voyage).onShip(base) then
		return false
	end
	return true
end

-- 그 장면의 NPC 앞(왼쪽 24점 — 토벌대장 앞에 내려 주는 자리와 같다)
local function npcSpot(scene: string, npc: string): (number?, number?)
	local sc = rawget(SCENES.scenes, scene)
	for _, n in (sc and sc.npcs) or {} do
		if n.id == npc then
			return n.x - 24, n.y
		end
	end
	return nil, nil
end

-- 문(포탈) 앞(왼쪽 30점 — 던전 · 보스에서 나왔을 때 서는 자리와 같다). key = 포탈의 dungeon · weekly 칸
local function doorSpot(scene: string, key: string, id: string, fallX: number?): (number?, number?)
	local sc = rawget(SCENES.scenes, scene)
	if not sc then
		return nil, nil
	end
	for _, p in sc.portals or {} do
		if p[key] == id then
			return p.x - 30, p.y
		end
	end
	if fallX then
		return fallX - 30, sc.spawn.y
	end
	return nil, nil
end

-- 줄의 갈 곳: "attend"(출석 창) · scene, x, y · 없으면 nil(그 줄은 단추가 없다)
function Schedule.target(id: any): (string?, number?, number?)
	if typeof(id) ~= "string" then
		return nil
	end
	if id == "attend" then
		return "attend"
	end
	local kind, key = string.match(id, "^(%a+):(.+)$")
	if id == "rift" then
		local D = CITY.rift
		local x, y = npcSpot(D.scene, D.npc)
		if x then
			return D.scene, x, y
		end
	elseif kind == "daily" then
		local b = Daily.DATA.boards[key]
		if b then
			local x, y = npcSpot(b.scene, b.npc)
			if x then
				return b.scene, x, y
			end
		end
	elseif kind == "dungeon" then
		for _, t in CITY.dungeon.tiers do
			if t.id == key and t.door then
				local x, y = doorSpot(t.door.scene, "dungeon", t.id, t.door.x)
				if x then
					return t.door.scene, x, y
				end
			end
		end
	elseif kind == "boss" then
		local b = Weekly.boss(key)
		if b and b.door then
			local x, y = doorSpot(b.door.scene, "weekly", b.id, b.door.x)
			if x then
				return b.door.scene, x, y
			end
		end
	end
	return nil
end

-- 그 줄의 갈 곳(2026-12-04 S616): 받을 보스 퀘스트가 있는 줄(take) = 그 퀘스트를 주는 주민 앞(Quests.giverScene — 집 안이면 그 집 안) · 아니면 Schedule.target
function Schedule.targetRow(r): (string?, number?, number?)
	if typeof(r) ~= "table" then
		return nil
	end
	if r.take and typeof(r.quest) == "string" then
		local def = Quests.def(r.quest)
		local scene = def and Quests.giverScene(def)
		if scene then
			local x, y = npcSpot(scene, def.giver)
			if x then
				return scene, x, y
			end
		end
		return nil
	end
	return Schedule.target(r.id)
end

-- 끝낸 수 · 할 수 있는 수(잠긴 줄은 빼고) — 탭 이름 옆의 「2/5」
function Schedule.count(rows): (number, number)
	local done, total = 0, 0
	for _, r in rows or {} do
		if not r.locked then
			total += 1
			if r.done then
				done += 1
			end
		end
	end
	return done, total
end

return Schedule
