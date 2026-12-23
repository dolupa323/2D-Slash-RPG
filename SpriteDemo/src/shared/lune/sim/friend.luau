-- 친구 · 귓속말의 셈(2026-11-27 사용자 "오케이 1,2,3 작업해" ③ — 메이플의 친구 목록 · 귓속말). 공방 js/lune/design/ui.js의 FRIEND(data/ui.generated의 friend).
--  친구 목록 = 캐릭터의 것(저장한다 — sim/hero.luau의 pack · unpack): { [열쇠(sim/rank.luau Rank.charKey = "c<계정>_<캐릭터>")] = { n = 이름, c = 직업, l = 레벨, at = 친구가 된 때 } }
--  여기는 화면 · 서버 · 저장소를 모르는 셈만 둔다(목록 다루기 · 화면의 줄). 신청 · 접속 표시 · 귓속말 채널은 server/lune/modules/friend.luau
local UI = require(script.Parent.Parent.data["ui.generated"])

local F = UI.friend
local Friend = {}
Friend.RULE, Friend.WHY, Friend.WORDS = F.rule, F.why, F.words

local CLASSES = require(script.Parent.Parent.data["classes.generated"]).classes -- every class the game knows (the hidden bow class too, S845) - before: a hand-written list of five

local function okKey(k: any): boolean
	return typeof(k) == "string" and #k <= 40 and string.match(k, "^c%d+_%d+$") ~= nil
end
Friend.okKey = okKey

-- 저장된 것(또는 아무것)에서 목록을 되살린다 — 꼴이 맞는 것만 · max명까지(친구가 된 차례로)
function Friend.clean(data: any)
	local rows = {}
	if typeof(data) == "table" then
		for k, v in data do
			if okKey(k) and typeof(v) == "table" and typeof(v.n) == "string" and #v.n > 0 and #v.n <= 40 then
				table.insert(rows, {
					k = k,
					v = {
						n = v.n,
						c = if CLASSES[v.c] then v.c else "axion",
						l = if typeof(v.l) == "number" and v.l >= 1 and v.l <= 1000 then math.floor(v.l) else 1,
						at = if typeof(v.at) == "number" and v.at >= 0 and v.at < 1e11 then math.floor(v.at) else 0,
					},
				})
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.v.at ~= b.v.at then
			return a.v.at < b.v.at
		end
		return a.k < b.k
	end)
	local out = {}
	for i, r in rows do
		if i > Friend.RULE.max then
			break
		end
		out[r.k] = r.v
	end
	return out
end

function Friend.count(list): number
	local n = 0
	for _ in list or {} do
		n += 1
	end
	return n
end

-- 친구로 넣는다(card = { name, class, level }) → true / nil, 까닭(why의 열쇠: have · full)
function Friend.add(list, key: string, card, at: number): (boolean?, string?)
	if not okKey(key) then
		return nil, "none"
	end
	if list[key] then
		return nil, "have"
	end
	if Friend.count(list) >= Friend.RULE.max then
		return nil, "full"
	end
	list[key] = { n = tostring(card.name), c = if CLASSES[card.class] then card.class else "axion", l = math.max(1, math.floor(tonumber(card.level) or 1)), at = math.floor(at) }
	return true
end

-- 내 목록에서 지운다(상대의 목록은 그대로) → 지웠나
function Friend.remove(list, key: any): boolean
	if typeof(key) ~= "string" or not list[key] then
		return false
	end
	list[key] = nil
	return true
end

-- 접속해 있는 것을 보았을 때 목록의 이름 · 직업 · 레벨을 새로 적는다 → 바뀌었나(바뀌었으면 저장할 것)
function Friend.touch(list, key: string, name: any, class: any, level: any): boolean
	local v = list[key]
	if not v then
		return false
	end
	local changed = false
	if typeof(name) == "string" and #name > 0 and #name <= 40 and v.n ~= name then
		v.n, changed = name, true
	end
	if CLASSES[class] and v.c ~= class then
		v.c, changed = class, true
	end
	if typeof(level) == "number" and level >= 1 and v.l ~= math.floor(level) then
		v.l, changed = math.floor(level), true
	end
	return changed
end

-- 화면의 줄: 접속 중인 사람 먼저(같은 서버 → 다른 서버) · 그다음 접속하지 않은 사람 · 같은 무리 안에서는 이름 차례
--  seen[열쇠] = { on = 접속 중인가, same = 같은 서버인가, place = 장면의 열쇠 | false(알리지 않는 자리) | nil(모른다) }(서버가 채운다)
--  돌려주는 줄 = { key, name, class, level, on, same, place, whisper(귓속말을 보낼 수 있나 = 같은 서버) }
function Friend.rows(list, seen)
	local out = {}
	for k, v in list or {} do
		local s = (seen or {})[k]
		local on = s ~= nil and s.on == true
		local same = on and s.same == true
		table.insert(out, { key = k, name = v.n, class = v.c, level = v.l, on = on, same = same, place = if on then s.place else nil, whisper = same })
	end
	table.sort(out, function(a, b)
		local ra = if a.same then 0 elseif a.on then 1 else 2
		local rb = if b.same then 0 elseif b.on then 1 else 2
		if ra ~= rb then
			return ra < rb
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.key < b.key
	end)
	return out
end

-- ---------- 친구 신청함(2026-11-28 — 서버 server/lune/modules/friend.luau · 저장 DataStore LuneFriend_v1 m_<사람 번호>) ----------
--  사용자 "친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼" — 다른 서버 · 접속하지 않은 사람에게도 간다.
--  신청함 = 한 계정(사람 번호)에 하나: { ins = 받은 신청, ans = 내가 보낸 신청에 온 답, outs = 내가 보낸 신청 }
--   ins  = { k 보낸 캐릭터의 열쇠, u 보낸 사람의 번호, n 이름, c 직업, l 레벨, to 받는 캐릭터의 이름(Account.nameKey — 그 이름의 캐릭터에게만 보인다), at }
--   ans  = { k 답한 캐릭터의 열쇠, n 이름, c, l, f 신청한 캐릭터의 열쇠(나), t 신청한 이름(nameKey), yes 수락했나, at }
--   outs = { t 받는 이름(nameKey), n 적은 이름, u 받는 사람의 번호, f 보낸 캐릭터의 열쇠(나), at }
--  inLife초가 지난 것 · 꼴이 틀린 것은 버린다 · 셋 다 새것부터 inMax(outs는 outMax)개까지
local function str(v: any, max: number): boolean
	return typeof(v) == "string" and #v > 0 and #v <= max
end
local function num(v: any): boolean
	return typeof(v) == "number" and v == v and v >= 0 and v < 1e12
end
local function newestFirst(list, cap: number)
	table.sort(list, function(a, b)
		return a.at > b.at
	end)
	while #list > cap do
		table.remove(list)
	end
	return list
end
function Friend.box(old: any, now: number)
	local R = Friend.RULE
	local life = R.inLife or 604800
	local b = { ins = {}, ans = {}, outs = {} }
	if typeof(old) ~= "table" then
		return b
	end
	local function live(e): boolean
		return typeof(e) == "table" and num(e.at) and now - e.at <= life and e.at <= now + 3600
	end
	for _, e in (if typeof(old.ins) == "table" then old.ins else {}) do
		if live(e) and okKey(e.k) and num(e.u) and str(e.n, 40) and str(e.to, 48) then
			table.insert(b.ins, { k = e.k, u = e.u, n = e.n, c = if CLASSES[e.c] then e.c else "axion", l = if num(e.l) then math.floor(e.l) else 1, to = e.to, at = e.at })
		end
	end
	for _, e in (if typeof(old.ans) == "table" then old.ans else {}) do
		if live(e) and okKey(e.k) and okKey(e.f) and str(e.n, 40) then
			table.insert(b.ans, { k = e.k, n = e.n, c = if CLASSES[e.c] then e.c else "axion", l = if num(e.l) then math.floor(e.l) else 1, f = e.f, t = if str(e.t, 48) then e.t else "", yes = e.yes == true, at = e.at })
		end
	end
	for _, e in (if typeof(old.outs) == "table" then old.outs else {}) do
		if live(e) and str(e.t, 48) and str(e.n, 40) and num(e.u) and okKey(e.f) then
			table.insert(b.outs, { t = e.t, n = e.n, u = e.u, f = e.f, at = e.at })
		end
	end
	newestFirst(b.ins, R.inMax or 30)
	newestFirst(b.ans, R.inMax or 30)
	newestFirst(b.outs, R.outMax or 20)
	return b
end

-- 채팅의 귓속말 말머리를 푼다: 「/w 이름 할 말」 · 「/귓 이름 할 말」 → "to", 이름, 할 말 / 「/r 할 말」 · 「/답 할 말」 → "reply", nil, 할 말 / 아니면 nil
function Friend.parseWhisper(text: string): (string?, string?, string?)
	local W = UI.chatUi.whisper
	local head, rest = string.match(text, "^%s*(%S+)%s*(.*)$")
	if not head then
		return nil
	end
	local lower = string.lower(head)
	for _, c in W.cmd do
		if lower == c then
			local name, body = string.match(rest, "^(%S+)%s*(.*)$")
			return "to", name, body or ""
		end
	end
	for _, c in W.reply do
		if lower == c then
			return "reply", nil, rest
		end
	end
	return nil
end

-- 두 사람의 귓속말 채널 이름(번호가 작은 사람이 앞 — 누가 먼저 보내도 같은 채널)
function Friend.channelName(a: number, b: number): string
	return ("%s%d_%d"):format(UI.chatUi.whisper.channel, math.min(a, b), math.max(a, b))
end
-- 그 이름이 귓속말 채널인가
function Friend.isChannel(name: any): boolean
	local pre = UI.chatUi.whisper.channel
	return typeof(name) == "string" and string.sub(name, 1, #pre) == pre
end

return Friend
