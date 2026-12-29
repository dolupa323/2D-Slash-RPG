-- 길드(2026-11-24 사용자: "우리 길드시스템도 도입되어야하고 길드 하우스도 만들수있게하고 , 기존 ui 나 시스템과 충돌나서 고장나는일 없어야하고") — 순수한 셈.
--  길드의 자료는 저장소의 문서 하나다(서버가 여럿이어도 같은 길드 — server/lune/modules/guild.luau가 읽고 쓴다). 여기는 그 문서를 고치는 셈(tx…)과 보여 줄 꼴(view)만 다룬다.
--  문서 = { v, id, name, master = 길드장의 열쇠, made, notice, house = 하우스를 연 때 | false, members = { [열쇠] = { n 이름, c 직업, l 레벨, r 직위, j 들어온 때 } }, log = { { t, k, a, b } … }, gone = 해체됐다 }
--   사람의 열쇠 = 캐릭터마다(sim/rank.luau Rank.charKey — "c<사람>_<캐릭터>"): 길드는 계정이 아니라 캐릭터가 든다.
--  tx…(지금의 문서, …) → 새 문서 | nil, 됐는가, 까닭: 저장소의 UpdateAsync 안에서 불린다 — 여러 번 불릴 수 있으므로 받은 문서만 보고 답한다(받은 표를 고치지 않고 새 표를 돌려준다).
--  수(공방 js/lune/design/ui.js GUILD.rule → data/ui.generated.luau의 guild.rule): from 레벨 · cost 만드는 값 · max 사람 수 · notice 공지의 글자 수 · house 하우스의 값 · askLife 초대가 살아 있는 초
local UI = require(script.Parent.Parent.data["ui.generated"])
local GuildMark = require(script.Parent.guildMark) -- 길드 마크(2026-12-30 S908)

local Guild = {}
Guild.DATA = UI.guild
Guild.RULE = UI.guild.rule
Guild.ROLES = { "master", "officer", "member" } -- 길드장 · 부길드장 · 길드원(높은 차례)
Guild.LOG_KEEP = 50
local RANK_OF = { master = 1, officer = 2, member = 3 }
local W = UI.guild.why -- 안 되는 까닭의 글(공방 GUILD.why — 영문도 거기서)

local function whole(v, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

-- 한 사람의 카드(문서에 적는 꼴): 이름 · 직업 · 레벨
function Guild.card(name: string, class: string, level: number)
	return { n = name, c = class, l = level }
end

-- 문서를 깊이 베낀다(tx가 받은 표를 고치지 않게)
local function copy(doc)
	local out = table.clone(doc)
	out.members = {}
	for key, m in doc.members do
		out.members[key] = table.clone(m)
	end
	out.log = table.clone(doc.log or {})
	return out
end

-- ---------- 길드 하우스에 놓은 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘") ----------
--  문서의 chairs = { { k = 놓은 길드원의 열쇠, n = 그 의자의 번호(문서 안에서 하나뿐 — doc.chairSeq로 매긴다 · S842 전에 놓은 것은 0), id = 의자, x, y(발 — 맵의 점), d = 보는 쪽, t = 놓은 때,
--                    lv?, cp?(전광판 의자 — 놓을 때의 레벨 · 전투력) } … }
--  하우스 꾸미기(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야"):
--   · 가진 의자 가운데 하나를 골라 지금 선 자리에 놓는다(앉지 않아도 된다 — 그 전: 먼저 그 의자에 앉은 뒤 길드 창의 「내 의자 놓기」) · 놓은 것은 옮기고(같은 번호 — 자리 · 보는 쪽만 바뀐다) 거둔다
--   · 한 사람이 RULE.chairPer개까지(그 전: 하나 — 다시 놓으면 갈음했다) · 하우스에 모두 RULE.chairMax개 · 같은 의자는 가진 수만큼만(have — 서버가 넣어 준다)
--   · 길드에서 빠진 사람의 의자는 같이 빠진다(txLeave · txKick · 읽을 때도 거른다)
--  의자는 그대로 그 사람의 것이다(가방에서 빠지지 않는다 — 다른 맵에서 전처럼 펼 수 있다). 가진 것인지는 서버가 놓을 때 본다(modules/guild.luau — 팔았으면 다음 확인 때 거둔다)
local function chairOk(c): boolean
	return typeof(c) == "table" and typeof(c.k) == "string" and typeof(c.id) == "string" and #c.id >= 1 and #c.id <= 40
		and typeof(c.x) == "number" and c.x == c.x and math.abs(c.x) <= 20000 and typeof(c.y) == "number" and c.y == c.y and math.abs(c.y) <= 20000
		and (c.d == 1 or c.d == -1) and (c.n == nil or whole(c.n, 0, 1e9))
end
-- 지금 길드원이 놓은 의자들(놓은 차례 — 꼴이 틀린 줄 · 길드원이 아닌 사람의 줄 · 번호가 겹치는 줄은 뺀다). 새 표를 돌려준다
function Guild.chairs(doc): { any }
	local out, seen = {}, {}
	if typeof(doc) == "table" and typeof(doc.chairs) == "table" and typeof(doc.members) == "table" then
		for _, c in doc.chairs do
			if chairOk(c) and doc.members[c.k] then
				local n = tonumber(c.n) or 0
				local tag = c.k .. ":" .. n
				if not seen[tag] then
					seen[tag] = true
					table.insert(out, { k = c.k, n = n, id = c.id, x = c.x, y = c.y, d = c.d, t = tonumber(c.t) or 0, lv = tonumber(c.lv), cp = tonumber(c.cp) })
				end
			end
		end
	end
	return out
end
-- 그 계정의 캐릭터들이 놓아 둔 의자 가운데 더는 갖고 있지 않은 것들 { { k = 놓은 열쇠, n = 번호 } … }(2026-12-21 S832 — S831의 검토에서 찾은 것):
--  의자는 계정의 것(달빛 상점의 보관함)이고 놓은 열쇠는 캐릭터의 것(「c<사람>_<캐릭터>」 — sim/rank.luau Rank.charKey)이라, 같은 계정의 다른 캐릭터가 놓은 것도 같이 본다.
--  count(의자) = 그 계정이 지금 가진 그 의자의 수(서버가 넣어 준다) — 놓은 수가 가진 수보다 많으면 나중에 놓은 것부터 거둔다(S842: 한 사람이 여러 개를 놓는다)
function Guild.chairsLost(doc, userId: number, count: (string) -> number): { any }
	local mine, out, placed = ("c%d_"):format(userId), {}, {}
	for _, c in Guild.chairs(doc) do
		if string.sub(c.k, 1, #mine) == mine then
			placed[c.id] = (placed[c.id] or 0) + 1
			if placed[c.id] > math.max(0, count(c.id)) then
				table.insert(out, { k = c.k, n = c.n })
			end
		end
	end
	return out
end
-- 놓은 의자의 열쇠(서버의 의자 자리 표 · 화면이 같이 쓴다 — 사람의 번호와 겹치지 않는 글). n = 그 의자의 번호(0 · 없음 = S842 전에 놓은 것 — 그때의 열쇠 그대로)
function Guild.chairKey(gid: string, k: string, n: number?): string
	return "g:" .. gid .. ":" .. k .. (if n and n > 0 then ":" .. n else "")
end
-- 그 길드원이 놓은 의자의 수
function Guild.chairCount(doc, k: string): number
	local n = 0
	for _, c in Guild.chairs(doc) do
		if c.k == k then
			n += 1
		end
	end
	return n
end

local function note(doc, at: number, kind: string, a: any, b: any)
	table.insert(doc.log, { t = at, k = kind, a = a or false, b = b or false })
	while #doc.log > Guild.LOG_KEEP do
		table.remove(doc.log, 1)
	end
end

-- 저장소에서 읽은 문서가 말이 되는가(아니면 nil — 깨진 문서로는 아무것도 하지 않는다)
function Guild.clean(doc)
	if typeof(doc) ~= "table" or typeof(doc.id) ~= "string" or typeof(doc.name) ~= "string" or typeof(doc.members) ~= "table" then
		return nil
	end
	if doc.gone == true then
		return nil
	end
	if typeof(doc.master) ~= "string" or typeof(doc.members[doc.master]) ~= "table" then
		return nil
	end
	for key, m in doc.members do
		if typeof(key) ~= "string" or typeof(m) ~= "table" or typeof(m.n) ~= "string" or typeof(m.c) ~= "string" or not whole(m.l, 1, 1e6) or not RANK_OF[m.r] then
			return nil
		end
	end
	return doc
end

function Guild.count(doc): number
	local n = 0
	for _ in doc.members do
		n += 1
	end
	return n
end

function Guild.roleOf(doc, key: string): string?
	local m = doc and doc.members[key]
	return if m then m.r else nil
end

-- 그 사람이 그 일을 해도 되는가: invite · notice = 길드장 · 부길드장 / kick = 길드장(누구나) · 부길드장(길드원만) / role · master · house · disband = 길드장
function Guild.can(doc, key: string, what: string, target: string?): boolean
	local r = Guild.roleOf(doc, key)
	if not r then
		return false
	end
	if what == "invite" or what == "notice" or what == "wall" or what == "mark" then -- (wall = 하우스의 벽지 — S848 · mark = 길드 마크 — S908)
		return r == "master" or r == "officer"
	elseif what == "kick" then
		local tr = target and Guild.roleOf(doc, target)
		if not tr or target == key then
			return false
		end
		return r == "master" or (r == "officer" and tr == "member")
	elseif what == "role" or what == "master" then
		return r == "master" and target ~= nil and target ~= key and doc.members[target] ~= nil
	elseif what == "house" or what == "disband" then
		return r == "master"
	end
	return false
end

-- ---------- 문서를 고치는 셈 ----------
-- 새 길드: 그 열쇠에 아무것도 없을 때만
function Guild.txCreate(old, id: string, name: string, key: string, card, at: number)
	if old ~= nil and not (typeof(old) == "table" and old.gone == true) then
		return nil, false, W.taken
	end
	local doc = { v = 1, id = id, name = name, master = key, made = at, notice = "", house = false, members = {}, log = {} }
	doc.members[key] = { n = card.n, c = card.c, l = card.l, r = "master", j = at, s = at }
	note(doc, at, "made", card.n)
	return doc, true, nil
end

-- 들어온다(초대를 받아): 초대한 사람이 아직 초대할 수 있고 · 자리가 있을 때
function Guild.txJoin(old, key: string, card, by: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif doc.members[key] then
		return nil, true, nil -- 이미 들어와 있다(다시 불린 것)
	elseif not Guild.can(doc, by, "invite") then
		return nil, false, W.noRight
	elseif Guild.count(doc) >= Guild.RULE.max then
		return nil, false, W.full
	end
	doc = copy(doc)
	doc.members[key] = { n = card.n, c = card.c, l = card.l, r = "member", j = at, s = at }
	note(doc, at, "join", card.n)
	return doc, true, nil
end

-- 나간다: 길드장은 혼자 남았을 때만(그때는 길드가 해체된다 — gone)
function Guild.txLeave(old, key: string, at: number)
	local doc = Guild.clean(old)
	if not doc or not doc.members[key] then
		return nil, true, nil -- 이미 없다
	end
	if doc.master == key then
		if Guild.count(doc) > 1 then
			return nil, false, W.masterStay
		end
		return { v = 1, id = doc.id, name = doc.name, gone = true, at = at }, true, "gone"
	end
	doc = copy(doc)
	note(doc, at, "left", doc.members[key].n)
	doc.members[key] = nil
	doc.chairs = Guild.chairs(doc) -- (나간 사람이 놓은 의자도 같이 — S831)
	return doc, true, nil
end

function Guild.txKick(old, by: string, target: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif not doc.members[target] then
		return nil, true, nil
	elseif not Guild.can(doc, by, "kick", target) then
		return nil, false, W.noRight
	end
	doc = copy(doc)
	note(doc, at, "kick", doc.members[target].n, doc.members[by].n)
	doc.members[target] = nil
	doc.chairs = Guild.chairs(doc) -- (내보낸 사람이 놓은 의자도 같이 — S831)
	return doc, true, nil
end

-- 직위를 바꾼다(길드장만): 부길드장 ↔ 길드원
function Guild.txRole(old, by: string, target: string, role: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif (role ~= "officer" and role ~= "member") or not Guild.can(doc, by, "role", target) then
		return nil, false, W.noRight
	end
	if doc.members[target].r == role then
		return nil, true, nil
	end
	doc = copy(doc)
	doc.members[target].r = role
	note(doc, at, "role", doc.members[target].n, role)
	return doc, true, nil
end

-- 길드장을 넘긴다: 받은 사람이 길드장 · 넘긴 사람은 부길드장
function Guild.txMaster(old, by: string, target: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif not Guild.can(doc, by, "master", target) then
		return nil, false, W.noRight
	end
	doc = copy(doc)
	doc.members[target].r = "master"
	doc.members[by].r = "officer"
	doc.master = target
	note(doc, at, "master", doc.members[target].n)
	return doc, true, nil
end
-- 관리자가 길드장을 옮긴다(2026-12-06 S656 사용자: "길드 마스터가 실수로 길드 모르는사람한테 넘겼는데 내가 어드민권한으로 길드마스터 옮겨줄수있게해줘"):
--  target(그 길드의 길드원)이 길드장 · 지금의 길드장은 길드원으로(넘겨받은 모르는 사람이 부길드장으로 남아 내보내기 · 직위를 하지 못하게 — 제가 정한 것) · 길드의 기록에 「길드장」 한 줄(보통 넘기기와 같은 줄)
--  oldRole = 지금 길드장이 내려가 받을 직위(S657 — 잘못 옮긴 것을 되돌릴 때 그 사람이 길드장이 되기 전의 직위 · 없으면 길드원)
--  → 새 문서 | nil, 됐는가, 까닭("gone" · "notMember" · "already")
function Guild.txAdminMaster(old, target: string, at: number, oldRole: string?)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, "gone"
	elseif not doc.members[target] then
		return nil, false, "notMember"
	elseif doc.master == target then
		return nil, false, "already"
	end
	doc = copy(doc)
	doc.members[doc.master].r = if oldRole == "officer" then "officer" else "member"
	doc.members[target].r = "master"
	doc.master = target
	note(doc, at, "master", doc.members[target].n)
	return doc, true, nil
end

-- 길드 기록으로 본 길드장의 내력(S657 — 관리자의 「되돌리기」): 지금 길드장 바로 전의 길드장 이름 · 지금 길드장이 길드장이 되기 전의 직위
--  기록 = 「만듦」(만든 사람 = 길드장) · 「들어옴」(길드원) · 「직위」(그 직위) · 「길드장」(그 사람이 길드장) — 50줄까지라 잘렸으면 만든 사람(들어온 때 = 길드를 만든 때)을 전 길드장으로 본다
--  → 전 길드장의 이름 | nil, 지금 길드장의 전 직위("officer" · "member")
function Guild.masterHistory(doc): (string?, string)
	local cur = doc.members[doc.master]
	local curName = if cur then cur.n else nil
	local roleOf, before, prev, m = {}, {}, nil, nil
	for _, e in doc.log or {} do
		local a = e.a
		if typeof(a) == "string" then
			if e.k == "made" then
				roleOf[a] = "master"
				m = a
			elseif e.k == "join" then
				roleOf[a] = "member"
			elseif e.k == "role" and (e.b == "officer" or e.b == "member") then
				roleOf[a] = e.b
			elseif e.k == "master" then
				before[a] = roleOf[a]
				if m and m ~= a then
					roleOf[m] = "officer" -- (길드장을 넘긴 사람은 부길드장 — txMaster)
				end
				roleOf[a] = "master"
				m = a
			end
			if (e.k == "made" or e.k == "master") and a ~= curName then
				prev = a
			end
		end
	end
	if not prev then
		for k, m in doc.members do
			if k ~= doc.master and m.j == doc.made then
				prev = m.n -- (기록이 잘렸다: 만든 사람)
			end
		end
	end
	local was = if curName then before[curName] else nil
	return prev, if was == "officer" then "officer" else "member"
end

function Guild.txNotice(old, by: string, text: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif not Guild.can(doc, by, "notice") then
		return nil, false, W.noRight
	end
	doc = copy(doc)
	doc.notice = text
	note(doc, at, "notice", doc.members[by].n)
	return doc, true, nil
end

-- 길드 하우스에 의자를 놓는다 · 옮긴다(길드원 누구나 · 하우스가 있을 때): c = { id, x, y, d, lv?, cp?, n? } · have = 그 계정이 가진 그 의자의 수(서버가 넣는다 — 없으면 1)
--  c.n(내가 놓아 둔 의자의 번호)이 있으면 그 의자를 옮긴다(자리 · 보는 쪽 · 전광판의 값 — 의자는 그대로) · 없으면 새로 놓는다(한 사람 chairPer개 · 하우스 chairMax개 · 같은 의자는 have개까지)
--  돌려주는 까닭: 놓았으면 nil · 옮겼으면 "moved"(서버가 알림의 글을 고른다)
function Guild.txChair(old, by: string, c: any, at: number, have: number?)
	local doc = Guild.clean(old)
	if not doc or not doc.members[by] then
		return nil, false, W.gone
	elseif not doc.house then
		return nil, false, W.noHouse
	end
	local list = Guild.chairs(doc)
	local moveN = c and tonumber(c.n) or nil
	if moveN ~= nil then
		for _, o in list do
			if o.k == by and o.n == moveN then
				local row = { k = by, n = o.n, id = o.id, x = c.x, y = c.y, d = c.d, t = o.t, lv = tonumber(c.lv) or o.lv, cp = tonumber(c.cp) or o.cp }
				if not chairOk(row) then
					return nil, false, W.chairSpot
				end
				o.x, o.y, o.d, o.lv, o.cp = row.x, row.y, row.d, row.lv, row.cp
				doc = copy(doc)
				doc.chairs = list
				return doc, true, "moved"
			end
		end
		return nil, false, W.chairNone
	end
	local seq = math.max(0, math.floor(tonumber(doc.chairSeq) or 0))
	for _, o in list do
		seq = math.max(seq, o.n)
	end
	local row = { k = by, n = seq + 1, id = c and c.id, x = c and c.x, y = c and c.y, d = c and c.d, t = at, lv = c and tonumber(c.lv) or nil, cp = c and tonumber(c.cp) or nil }
	if not chairOk(row) then
		return nil, false, W.chairSpot
	end
	-- 같은 의자의 수는 계정으로 센다(의자는 계정의 것 — 같은 계정의 다른 캐릭터가 이미 놓은 것도 같은 한 개다 · 열쇠 「c<사람>_<캐릭터>」의 앞머리 — 위 chairsLost와 같은 셈)
	local acct = string.match(by, "^(c%d+_)")
	local mine, same = 0, 0
	for _, o in list do
		if o.k == by then
			mine += 1
		end
		if o.id == row.id and (o.k == by or (acct ~= nil and string.sub(o.k, 1, #acct) == acct)) then
			same += 1
		end
	end
	if same >= math.max(1, math.floor(have or 1)) then
		return nil, false, W.chairSame
	elseif mine >= (Guild.RULE.chairPer or 1) then
		return nil, false, W.chairPer
	elseif #list >= (Guild.RULE.chairMax or 12) then
		return nil, false, W.chairFull
	end
	table.insert(list, row)
	doc = copy(doc)
	doc.chairs = list
	doc.chairSeq = row.n
	return doc, true, nil
end
-- 놓아 둔 의자를 거둔다: target = 그 길드원의 열쇠(없으면 나) · n = 그 의자의 번호(없으면 그 사람의 것 모두) — 남의 것은 그 사람을 내보낼 수 있는 직위만(길드장 = 누구나 · 부길드장 = 길드원)
function Guild.txChairOff(old, by: string, target: string?, at: number, n: number?)
	local doc = Guild.clean(old)
	if not doc or not doc.members[by] then
		return nil, false, W.gone
	end
	local who = target or by
	if who ~= by and not Guild.can(doc, by, "kick", who) then
		return nil, false, W.noRight
	end
	local list, found = {}, false
	for _, o in Guild.chairs(doc) do
		if o.k == who and (n == nil or o.n == n) then
			found = true
		else
			table.insert(list, o)
		end
	end
	if not found then
		return nil, false, W.chairNone
	end
	doc = copy(doc)
	doc.chairs = list
	return doc, true, nil
end

-- ---------- 하우스의 벽지(2026-12-23 S848 디스코드 제안) ----------
--  문서의 wall = 벽지의 이름표(공방 design/ui.js GUILD.walls — 없거나 모르는 것이면 첫 것 = 원래의 돌벽). 길드장 · 부길드장이 바꾼다
Guild.WALLS = Guild.DATA.walls or { { id = "stone", name = "돌벽" } }
function Guild.wallOf(doc): string
	local id = if typeof(doc) == "table" then doc.wall else nil
	for _, w in Guild.WALLS do
		if w.id == id then
			return w.id
		end
	end
	return Guild.WALLS[1].id
end
function Guild.txWall(old, by: string, id: any)
	local doc = Guild.clean(old)
	if not doc or not doc.members[by] then
		return nil, false, W.gone
	elseif not doc.house then
		return nil, false, W.noHouse
	elseif not Guild.can(doc, by, "wall") then
		return nil, false, Guild.DATA.words.wallWho
	end
	local known = false
	for _, w in Guild.WALLS do
		known = known or w.id == id
	end
	if not known then
		return nil, false, W.fail
	elseif Guild.wallOf(doc) == id then
		return nil, true, nil
	end
	doc = copy(doc)
	doc.wall = id
	return doc, true, nil
end

-- ---------- 길드 마크(2026-12-30 S908 사용자 "달돈 받자 처음 만들때랑 바꿀때 5000만달돈") ----------
--  문서의 mark = 마크의 글(sim/guildMark.luau — 없으면 마크가 없는 길드). 길드장 · 부길드장이 만들고 바꾼다. 값은 서버(modules/guild.luau markSet)가 고른 사람에게서 받는다.
--  까닭 "same" = 지금 마크와 같다(문서를 쓰지 않는다 — 값도 받지 않는다)
function Guild.markOf(doc): string?
	return if typeof(doc) == "table" then GuildMark.clean(doc.mark) else nil
end
function Guild.txMark(old, by: string, code: any)
	local doc = Guild.clean(old)
	if not doc or not doc.members[by] then
		return nil, false, W.gone
	elseif not Guild.can(doc, by, "mark") then
		return nil, false, GuildMark.DATA.words.who
	end
	local mark = GuildMark.clean(code)
	if not mark then
		return nil, false, W.fail
	elseif Guild.markOf(doc) == mark then
		return nil, false, GuildMark.DATA.words.same
	end
	doc = copy(doc)
	doc.mark = mark
	return doc, true, nil
end

-- 길드 하우스를 연다(길드장 · 한 번)
function Guild.txHouse(old, by: string, at: number)
	local doc = Guild.clean(old)
	if not doc then
		return nil, false, W.gone
	elseif not Guild.can(doc, by, "house") then
		return nil, false, W.noRight
	elseif doc.house then
		return nil, false, W.houseHave
	end
	doc = copy(doc)
	doc.house = at
	note(doc, at, "house", doc.members[by].n)
	return doc, true, nil
end

-- 내 카드(이름 · 레벨)를 지금의 것으로(바뀌었을 때만 쓴다)
-- seen = 지금(마지막 접속 — 2026-12-01 밤 유저 의견 "길드원 최근 접속 시각"): 적어 둔 것보다 Guild.SEEN_GAP초 넘게 지났을 때만 새로 적는다(접속 중인 사람이 5분마다 쓰지 않게)
Guild.SEEN_GAP = 600
function Guild.seenStale(m, seen: number?): boolean
	return seen ~= nil and seen - (tonumber(m.s) or 0) >= Guild.SEEN_GAP
end
function Guild.txCard(old, key: string, card, seen: number?)
	local doc = Guild.clean(old)
	local m = doc and doc.members[key]
	if not m or (m.n == card.n and m.c == card.c and m.l == card.l and not Guild.seenStale(m, seen)) then
		return nil, true, nil
	end
	doc = copy(doc)
	doc.members[key].n, doc.members[key].c, doc.members[key].l = card.n, card.c, card.l
	if seen then
		doc.members[key].s = seen
	end
	return doc, true, nil
end

-- ---------- 화면에 보내는 꼴 ----------
--  online = { [열쇠] = true }(이 서버에 지금 있는 길드원 — 다른 서버의 사람은 모른다). 사람들은 직위 → 들어온 차례로
function Guild.view(doc, key: string, online)
	local list = {}
	for k, m in doc.members do
		table.insert(list, { key = k, name = m.n, class = m.c, level = m.l, role = m.r, joined = m.j or 0, seen = tonumber(m.s) or 0, here = online ~= nil and online[k] == true }) -- seen = 마지막 접속(초 — 0 = 모름: 이 고침 전에 들어와 아직 접속하지 않았다)
	end
	table.sort(list, function(a, b)
		if RANK_OF[a.role] ~= RANK_OF[b.role] then
			return RANK_OF[a.role] < RANK_OF[b.role]
		elseif a.joined ~= b.joined then
			return a.joined < b.joined
		end
		return a.key < b.key
	end)
	local me = Guild.roleOf(doc, key)
	-- 하우스에 놓은 의자(S831): key = 의자 자리 표의 열쇠 · by = 놓은 길드원 · n = 그 의자의 번호 · info = 전광판의 값 · off = 내가 거둘 수 있는가(내 것 · 내보낼 수 있는 사람의 것 — S842)
	local chairs = {}
	for _, c in Guild.chairs(doc) do
		table.insert(chairs, { key = Guild.chairKey(doc.id, c.k, c.n), by = c.k, n = c.n, name = doc.members[c.k].n, id = c.id, x = c.x, y = c.y, d = c.d, t = c.t, info = if c.lv then { lv = c.lv, cp = c.cp or 0 } else false,
			off = c.k == key or Guild.can(doc, key, "kick", c.k) })
	end
	return {
		chairs = chairs,
		wall = Guild.wallOf(doc), -- 하우스의 벽지(S848) · wallCan = 내가 바꿀 수 있는가
		wallCan = Guild.can(doc, key, "wall"),
		mark = Guild.markOf(doc) or false, -- 길드 마크(S908) · can.mark = 내가 만들고 바꿀 수 있는가
		chairMax = Guild.RULE.chairMax or 12,
		chairPer = Guild.RULE.chairPer or 1,
		id = doc.id,
		name = doc.name,
		notice = doc.notice or "",
		house = doc.house ~= nil and doc.house ~= false,
		count = #list,
		max = Guild.RULE.max,
		members = list,
		me = key,
		role = me or false,
		can = { invite = Guild.can(doc, key, "invite"), notice = Guild.can(doc, key, "notice"), mark = Guild.can(doc, key, "mark"), house = Guild.can(doc, key, "house"), master = me == "master" },
	}
end

return Guild
