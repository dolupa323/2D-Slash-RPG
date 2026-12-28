-- 의자(2026-12-18 S799 — 공방 design/chair.js · 기획 bmPlan.js chair): 서버만 드는 자리 표. 화면은 「앉고 싶다」만 보내고, 방 사람 목록(Who)으로 받은 표대로 그린다.
--  사용자 12-18: "그냥 꾸밈이고, 같이앉는건 아무나 / 전투중엔 보스중에는 의자앉을수없고 / 같이앉는거에서 버그 생기면안된다"
--  book = 서버 하나의 표 { chairs = { [주인] = 의자 }, at = { [사람] = { owner, seat, x, y } }, kicks = { [주인] = { [사람] = 풀리는 때 } }, fight = { [사람] = 싸운 때 } }
--   의자 = { id, owner, scene, x, y(주인이 편 자리 — 땅), dir, seats = { [자리 번호] = 사람 }(1 = 주인), t0, info? }
--  지우는 길은 하나: 어떤 까닭이든 Chair.stand(일어나기)만 부른다 — 주인이면 의자를 접고 앉은 사람 모두를 내린다 · 같이 앉은 사람이면 그 자리만 빈다
--  한 사람은 한 자리만: 펴기 · 같이 앉기 전에 그 사람을 먼저 일으킨다(자기 의자를 펴고 있었으면 접힌다)
--  Chair.check = 시험이 보는 불변식(한 사람이 두 자리에 없다 · 주인 없는 의자가 없다 · 방에 없는 사람이 자리에 없다)
local lune = script.Parent.Parent
local CH = require(lune.data["chair.generated"])
local SCENES = require(lune.data["scenes.generated"])
local WMD = require(lune.data["worldmap.generated"])

local Chair = {}
Chair.DATA = CH
Chair.RULES = CH.rules
Chair.WORDS = CH.words
local R = CH.rules
local W = CH.words
local BY: { [string]: any } = {}
local MAXSEAT = 1
for _, q in CH.list do
	BY[q.id] = q
	MAXSEAT = math.max(MAXSEAT, #q.seats)
end
Chair.BY = BY
Chair.MAXSEAT = MAXSEAT

-- 앉을 수 없는 맵(보스와 싸우는 곳): 보스가 있는 맵 · 지도에서 보스 칸 · 파티마다 드는 방(inst party — 보스 방 · 파티 던전 · 튜토리얼) ·
--  토벌(rf) · 구간 던전(dg) · 보상의 방(wkbox) · 길드 보스 · 눈길 질주(제가 정한 것 — 기획 「보스 맵 · 레이드 · 토벌 방」)
local NO_SCENE = { in_gboss = true, xm_race = true, rf1 = true, rf2 = true, rf3 = true }
local NO_PREFIX = { "^dg%d", "^wkbox" }
local function nodeOf(key: string): any
	local at = WMD.sceneNode[key]
	local region = at and WMD.regions[at.region]
	if not region then
		return nil
	end
	for _, n in region.nodes do
		if n.id == at.node then
			return n
		end
	end
	return nil
end
function Chair.sceneOk(scene: any): (boolean, string?)
	if typeof(scene) ~= "string" then
		return false, W.noBoss
	end
	local base = SCENES.base(scene) :: string
	local sc = SCENES.scenes[base]
	if not sc or NO_SCENE[base] or sc.inst == "party" or (sc.bosses and #sc.bosses > 0) then
		return false, W.noBoss
	end
	for _, p in NO_PREFIX do
		if string.match(base, p) then
			return false, W.noBoss
		end
	end
	local n = nodeOf(base)
	if n and n.kind == "boss" then
		return false, W.noBoss
	end
	return true, nil
end

function Chair.newBook()
	return { chairs = {}, at = {}, kicks = {}, fight = {} }
end

-- 싸운 뒤 남은 초(0 = 앉을 수 있다)
function Chair.fightLeft(book, uid: any, now: number): number
	local t = book.fight[uid]
	if typeof(t) ~= "number" then
		return 0
	end
	return math.max(0, R.fight - (now - t))
end

-- 자리 k에 선 영웅의 기준점(세계의 점 — 장 f의 옮김까지 · f가 없으면 첫 장) · 직업의 가로 고침(heroX)은 화면이 더한다
function Chair.seatPos(rec, k: number, f: number?): (number, number)
	local q = BY[rec.id]
	local st = q.seats[k]
	local off = if f then st.off[f] else st.off[1]
	local dx, dy = (off and off[1]) or 0, (off and off[2]) or 0
	return rec.x + (st.x + dx - q.foot[1]) * rec.dir, rec.y + (st.y + 1 + dy - q.foot[2])
end

-- 일어나기 — 지우는 길은 이것 하나. touched = 바뀐 방들 { [장면] = true }(부른 쪽이 그 방에 사람 목록을 다시 보낸다)
function Chair.stand(book, uid: any, touched: any?): any
	touched = touched or {}
	local own = book.chairs[uid]
	if own then -- 주인: 의자를 접고 앉은 사람 모두를 내린다
		for k = 1, MAXSEAT do
			local who = own.seats[k]
			if who ~= nil then
				local a = book.at[who]
				if a and a.owner == uid then
					book.at[who] = nil
				end
			end
		end
		book.chairs[uid] = nil
		touched[own.scene] = true
	end
	local at = book.at[uid]
	if at then
		if at.owner ~= uid then
			local rec = book.chairs[at.owner]
			if rec and rec.seats[at.seat] == uid then
				rec.seats[at.seat] = nil
				touched[rec.scene] = true
			end
		end
		book.at[uid] = nil
	end
	return touched
end

-- 편다(주인): id = 의자 · (x, y) = 주인의 발 · dir = 보는 쪽 · info = 전광판의 값 { lv, cp } 등 → true, nil, touched / false, 까닭
function Chair.open(book, uid: any, scene: any, id: any, x: number, y: number, dir: number, now: number, info: any?): (boolean, string?, any)
	if typeof(id) ~= "string" or not BY[id] then
		return false, W.noHave, nil
	end
	local ok, why = Chair.sceneOk(scene)
	if not ok then
		return false, why, nil
	end
	if Chair.fightLeft(book, uid, now) > 0 then
		return false, W.noFight, nil
	end
	local touched = Chair.stand(book, uid) -- 한 사람은 한 자리만(펴 둔 의자 · 같이 앉은 자리에서 먼저)
	book.chairs[uid] = { id = id, owner = uid, scene = scene, x = x, y = y, dir = (if dir < 0 then -1 else 1) * (if BY[id].face == -1 then -1 else 1), seats = { [1] = uid }, t0 = now, info = info }
	book.at[uid] = { owner = uid, seat = 1, x = x, y = y }
	touched[scene] = true
	return true, nil, touched
end

-- ---------- 놓아 둔 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘" — 길드 하우스 · sim/guild.luau의 chairs) ----------
--  사람이 아니라 방에 놓인 의자: 표의 열쇠 = 글(「g:길드:놓은 사람」 — 사람의 번호와 겹치지 않는다) · placed = true · 주인 자리가 없다(자리 1부터 아무나 같이 앉는다 — Chair.join).
--  펴기 · 접기는 사람이 하지 않는다: 서버가 길드의 문서대로 Chair.placeAll을 부른다(없어진 것 · 옮긴 것 · 다른 방의 것은 걷고 앉은 사람을 내린다 — 내리는 길은 아래 unplace 하나)
local function unplace(book, key: any, touched: any)
	local rec = book.chairs[key]
	if not rec or not rec.placed then
		return
	end
	for _, who in rec.seats do
		local a = book.at[who]
		if a and a.owner == key then
			book.at[who] = nil
		end
	end
	book.chairs[key] = nil
	touched[rec.scene] = true
end
-- scene의 방에 list대로 놓는다: prefix = 그 길드의 열쇠 머리(「g:길드:」 — 이 머리의 놓인 의자만 건드린다) · list = { { key, id, x, y, dir, t?, info? } … } → touched
function Chair.placeAll(book, scene: string, prefix: string, list: any, now: number): any
	local touched = {}
	local want = {}
	for _, c in list or {} do
		if typeof(c) == "table" and typeof(c.key) == "string" and string.sub(c.key, 1, #prefix) == prefix and BY[c.id] and typeof(c.x) == "number" and typeof(c.y) == "number" then
			want[c.key] = c
		end
	end
	local drop = {}
	for key, rec in book.chairs do
		if rec.placed and typeof(key) == "string" and string.sub(key, 1, #prefix) == prefix then
			local c = want[key]
			if not c or rec.scene ~= scene or rec.id ~= c.id or rec.x ~= c.x or rec.y ~= c.y or rec.dir ~= (if c.dir == -1 then -1 else 1) then
				table.insert(drop, key)
			end
		end
	end
	for _, key in drop do
		unplace(book, key, touched)
	end
	for key, c in want do
		if not book.chairs[key] then
			book.chairs[key] = { id = c.id, owner = key, scene = scene, x = c.x, y = c.y, dir = if c.dir == -1 then -1 else 1, seats = {}, t0 = tonumber(c.t) or now, info = c.info, placed = true }
			touched[scene] = true
		end
	end
	return touched
end
-- 그 방에 놓인 의자들(시험 · 살펴보기) → { [열쇠] = 의자 }
function Chair.placedIn(book, scene: string): any
	local out = {}
	for key, rec in book.chairs do
		if rec.placed and rec.scene == scene then
			out[key] = rec
		end
	end
	return out
end

-- 같이 앉는다: owner의 의자의 자리 seat(2부터 — 놓아 둔 의자는 1부터)에 — (x, y) = 그 사람의 발(그 자리 앞에 서 있어야 한다)
function Chair.join(book, uid: any, scene: any, owner: any, seat: any, x: number, y: number, now: number): (boolean, string?, any)
	local rec = book.chairs[owner]
	if not rec or rec.scene ~= scene or uid == owner then
		return false, W.gone, nil
	end
	local q = BY[rec.id]
	if typeof(seat) ~= "number" or seat ~= math.floor(seat) or seat < (if rec.placed then 1 else 2) or seat > #q.seats then
		return false, W.full, nil
	end
	if rec.seats[seat] ~= nil then
		return false, W.full, nil
	end
	local k = book.kicks[owner]
	if k and k[uid] and now < k[uid] then
		return false, W.kicked, nil
	end
	if Chair.fightLeft(book, uid, now) > 0 then
		return false, W.noFight, nil
	end
	local sx = Chair.seatPos(rec, seat)
	if math.abs(x - sx) > R.reach or math.abs(y - rec.y) > R.reachY then
		return false, W.far, nil
	end
	local touched = Chair.stand(book, uid) -- (uid ≠ owner — 이 의자는 그대로다. 같은 의자의 다른 자리에 있었으면 그 자리만 빈다)
	if book.chairs[owner] ~= rec or rec.seats[seat] ~= nil then
		return false, W.full, touched -- (일어나기가 이 의자를 바꿀 수는 없지만 — 혹시라도)
	end
	rec.seats[seat] = uid
	book.at[uid] = { owner = owner, seat = seat, x = x, y = y }
	touched[scene] = true
	return true, nil, touched
end

-- 주인이 같이 앉은 사람을 내려 준다 — 그 사람은 그 주인의 의자에 R.kick초 동안 다시 못 앉는다
function Chair.kick(book, owner: any, target: any, now: number): (boolean, any)
	local at = book.at[target]
	if target == owner or not book.chairs[owner] or not at or at.owner ~= owner then
		return false, nil
	end
	local touched = Chair.stand(book, target)
	book.kicks[owner] = book.kicks[owner] or {}
	for who, t in book.kicks[owner] do -- (지난 것은 버린다)
		if t <= now then
			book.kicks[owner][who] = nil
		end
	end
	book.kicks[owner][target] = now + R.kick
	return true, touched
end

-- 싸웠다(기술을 썼다 · 몬스터에게 맞았다 · 쓰러졌다): R.fight초 동안 못 앉고, 앉아 있었으면 내려온다
function Chair.fight(book, uid: any, now: number): any
	book.fight[uid] = now
	return Chair.stand(book, uid)
end

-- 자리 보고: 앉은 곳에서 R.moveOff점 넘게 옮겼으면 내려온다 → touched 또는 nil
function Chair.moved(book, uid: any, x: number, y: number): any
	local at = book.at[uid]
	if not at then
		return nil
	end
	if math.abs(x - at.x) > R.moveOff or math.abs(y - at.y) > R.moveOff then
		return Chair.stand(book, uid)
	end
	return nil
end

-- 서버를 떠났다: 일어나고 그 사람의 표를 버린다
function Chair.forget(book, uid: any): any
	local touched = Chair.stand(book, uid)
	book.fight[uid] = nil
	book.kicks[uid] = nil
	return touched
end

-- 방 사람 목록(Who)에 싣는 것: 주인 = { id, x, y, d, s = { 자리마다 사람 · 빈 자리 0 }, t, info } · 같이 앉은 사람 = { on = 주인, k = 자리 } · 아니면 false
function Chair.whoOf(book, uid: any): any
	local at = book.at[uid]
	local rec = at and book.chairs[at.owner]
	if not rec then
		return false
	end
	if at.owner == uid then
		local s = {}
		for k = 1, #BY[rec.id].seats do
			s[k] = rec.seats[k] or 0
		end
		return { id = rec.id, x = rec.x, y = rec.y, d = rec.dir, s = s, t = rec.t0, info = rec.info }
	end
	return { on = at.owner, k = at.seat }
end

-- 불변식(시험): where = { [사람] = 지금 있는 방 }(주면 방까지 본다) → 어긋난 것들의 글 목록(비면 맞다)
function Chair.check(book, where: any?): { string }
	local bad = {}
	local seen = {}
	for owner, rec in book.chairs do
		if rec.owner ~= owner then
			table.insert(bad, ("의자 %s: 주인 표시 %s"):format(tostring(owner), tostring(rec.owner)))
		end
		if not rec.placed and rec.seats[1] ~= owner then -- (놓아 둔 의자는 주인 자리가 없다 — S831)
			table.insert(bad, ("의자 %s: 첫 자리가 주인이 아니다"):format(tostring(owner)))
		end
		if rec.placed and typeof(owner) ~= "string" then
			table.insert(bad, ("놓아 둔 의자 %s: 열쇠가 글이 아니다"):format(tostring(owner)))
		end
		local q = BY[rec.id]
		for k, who in rec.seats do
			if typeof(k) ~= "number" or k < 1 or k > #q.seats then
				table.insert(bad, ("의자 %s: 없는 자리 %s"):format(tostring(owner), tostring(k)))
			end
			if seen[who] then
				table.insert(bad, ("사람 %s: 두 자리(%s · %s)"):format(tostring(who), seen[who], tostring(owner) .. "/" .. tostring(k)))
			end
			seen[who] = tostring(owner) .. "/" .. tostring(k)
			local a = book.at[who]
			if not a or a.owner ~= owner or a.seat ~= k then
				table.insert(bad, ("사람 %s: 자리 표(at)와 의자가 다르다"):format(tostring(who)))
			end
			if where and where[who] ~= rec.scene then
				table.insert(bad, ("사람 %s: 방(%s)에 없는데 의자(%s)에 앉아 있다"):format(tostring(who), tostring(where[who]), rec.scene))
			end
		end
		if where and not rec.placed and where[owner] ~= rec.scene then
			table.insert(bad, ("의자 %s: 주인이 방에 없다"):format(tostring(owner)))
		end
	end
	for who, a in book.at do
		local rec = book.chairs[a.owner]
		if not rec or rec.seats[a.seat] ~= who then
			table.insert(bad, ("사람 %s: 자리 표(at)가 없는 자리를 가리킨다"):format(tostring(who)))
		end
	end
	return bad
end

return Chair
