-- 친구 · 귓속말의 서버(2026-11-27 사용자 "오케이 1,2,3 작업해" ③ — 메이플의 친구 목록 · 귓속말).
--  셈 = shared/lune/sim/friend.luau · 글 · 수 = 공방 js/lune/design/ui.js의 FRIEND. world.luau에는 이음매만 있다(World.start 안 — 맨 위 지역 변수를 더하지 않는다).
--  ① 친구 목록은 캐릭터에 저장한다(hero.friends). 지우기는 내 목록에서만.
--     친구 신청(2026-11-28 다시 — 사용자 "친구신청을 이서버의 사람에서 신청하는게아니라 친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼"):
--      닉네임 → 이름 장부(Store.nameOwner — 그 이름의 계정) → 그 계정의 신청함(Store.friendRead · friendUpdate — LuneFriend_v1 m_<사람 번호>)에 넣는다. 신청함의 꼴 = Sim.box.
--      다른 서버 · 접속하지 않은 사람에게도 간다: 그 사람이 이 서버에 있으면 바로 · 다른 서버면 MessagingService(TOPIC)로 「신청함을 다시 보라」 · 접속하지 않았으면 다음에 들어올 때(Friend.tick).
--      받은 사람이 수락하면 내 목록에 넣고, 보낸 사람의 신청함에 답(ans)을 남긴다 → 보낸 사람의 서버가 그 답을 읽고(drain) 그 사람의 목록에 넣는다. 거절 · 취소도 같은 길.
--      (2026-11-27의 첫 판: 같은 서버의 사람에게만 · 「이 서버의 사람」 탭에서 · 30초 뒤 사라짐 — 걷었다)
--  ② 접속 표시(서버를 넘어): 서버마다 presence초마다 이 서버의 캐릭터들을 MemoryStore의 해시맵에 적는다(열쇠 = 캐릭터의 열쇠 · presenceLife초 뒤 지워진다 · 나갈 때 지운다).
--     값 = { n 이름, c 직업, l 레벨, s 장면(닫힌 지역 · 공개하지 않은 보스의 방은 false — World.placeFor), j 이 서버의 번호 }. 다른 서버의 친구는 seenCache초 동안 다시 묻지 않는다.
--     MemoryStore를 쓸 수 없으면(자동 검사 · Studio에서 막혔을 때) 이 파일의 메모리에 둔다(같은 서버만 보인다).
--     레벨(2026-12-23 S848 — 사용자 "랭킹판은 바로반영되는데 왜 친구창은 레벨이 바로반영이안되는지?"): 전에는 그 친구가 접속해 있는 동안 내가 창을 열었을 때만 새로 적어,
--      레벨을 올리고 나간 친구는 옛 레벨로 남았다 → 이 서버에 없는 친구의 레벨은 순위판(레벨 판 — 저장할 때마다 적힌다)에서 읽는다(RULE.levelKeep초에 한 번 · lookup).
--      이 서버의 사람은 레벨이 오르면 다음 고리(TICK초)에 접속 표시를 다시 적어 다른 서버의 친구에게도 빨리 닿는다.
--  ③ 귓속말 = 같은 서버의 사람에게만: TextChatService에 두 사람만 든 채널(이름 = Friend.channelName) — SetDirectChatRequester(보내는 사람)로 받는 사람의 대화 설정을 따른다.
--     화면이 그 채널로 TextChannel:SendAsync — 글 거르기는 Roblox가 한다. 둘 가운데 하나가 서버를 떠나면 그 채널을 걷는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Sim = require(lune.sim.friend)
local Rank = require(lune.sim.rank)
local Account = require(lune.sim.account)
local Format = require(lune.ui.format)
local Store = require(script.Parent.store)

local RULE, WHY, WORDS = Sim.RULE, Sim.WHY, Sim.WORDS
local MAP = "LuneFriendSeen_v1"
local TOPIC = "LuneFriend" -- 「이 사람의 신청함을 다시 보라」 { u = 사람 번호 }
local TICK = 10 -- 들어온 사람의 신청함을 처음 읽고 · 답을 기다리는 사람의 신청함을 다시 읽는 고리의 간격(초)

local Friend = {}
local hooks = nil
-- 일이 끝날 때까지 캐릭터가 나가지 않게(world.luau의 World.held — 2026-12-12 S734)
local function hold(s, fn, ...)
	if hooks.held then
		return hooks.held(s, fn, ...)
	end
	return fn(...)
end
local seenCache = {} -- [캐릭터의 열쇠] = { v = 값 | false, at }
local mem = {} -- MemoryStore를 쓸 수 없을 때
local levels = {} -- [캐릭터의 열쇠] = { l = 순위판의 레벨 | false, at } — 이 서버에 없는 친구의 레벨
local LEVEL_KEEP = RULE.levelKeep or 120
local boxes = {} -- 신청함 — 저장소 함수가 없을 때(시험의 가짜 저장소)
Friend.memory = mem
Friend.boxes = boxes
Friend.JOB = string.sub(tostring(game.JobId), 1, 12) -- 이 서버의 번호(Studio · 자동 검사 = "")
local hashMap = nil :: any
local storeOk = false

local function now(): number
	return hooks.clock()
end
local function keyOf(s): string
	return Rank.charKey(s.player.UserId, s.cid)
end
local function listOf(s)
	s.hero.friends = s.hero.friends or {}
	return s.hero.friends
end
local function whyText(k: string?, vals: any?): string?
	if not k then
		return nil
	end
	local t = WHY[k] or k
	return if vals then Format.fill(t, vals) else t
end
local function fill(t: string, name: string): string
	return Format.fill(t, { name = name })
end

-- ---------- 신청함(저장소) ----------
local function boxKey(uid: number): string
	return "m_" .. tostring(uid)
end
local function bread(key: string): (boolean, any)
	if Store.friendRead then
		return Store.friendRead(key, true)
	end
	return true, boxes[key]
end
-- fn(옛것) → 새것(nil = 쓰지 않는다), a, b. 돌려주는 것: 썼나(읽었나), a, b, 지금의 문서
local function bupdate(key: string, fn): (boolean, any, any, any)
	if Store.friendUpdate then
		return Store.friendUpdate(key, fn)
	end
	local new, a, b = fn(boxes[key])
	if new ~= nil then
		boxes[key] = new
	end
	return true, a, b, boxes[key]
end

-- ---------- 접속 표시(MemoryStore) ----------
local function seenWrite(key: string, v: any)
	if storeOk and hashMap then
		pcall(function()
			hashMap:SetAsync(key, v, RULE.presenceLife)
		end)
	else
		mem[key] = { v = v, at = os.clock() }
	end
end
local function seenRemove(key: string)
	seenCache[key] = nil
	if storeOk and hashMap then
		task.spawn(function()
			pcall(function()
				hashMap:RemoveAsync(key)
			end)
		end)
	else
		mem[key] = nil
	end
end
local function seenRead(key: string)
	local c = seenCache[key]
	if c and os.clock() - c.at < RULE.seenCache then
		return c.v or nil
	end
	local v = nil
	if storeOk and hashMap then
		local ok, got = pcall(function()
			return hashMap:GetAsync(key)
		end)
		v = if ok and typeof(got) == "table" then got else nil
	else
		local m = mem[key]
		v = if m and os.clock() - m.at < RULE.presenceLife then m.v else nil
	end
	seenCache[key] = { v = v or false, at = os.clock() }
	return v
end
-- 한 사람의 값(보는 사람이 없는 자리 — 닫힌 지역 · 공개하지 않은 보스의 방은 false)
local function valueOf(s)
	return { n = s.name, c = s.hero.class, l = s.hero.level, s = hooks.placeFor(s.scene, nil), j = Friend.JOB }
end
local function canShow(s): boolean
	return s.hero ~= nil and s.cid ~= nil and not s.guest and typeof(s.name) == "string" and s.name ~= "" and not hooks.isBot(s)
end
-- 이 서버의 사람들을 적는다(presence초마다 — 아래 start)
function Friend.publish()
	for _, s in hooks.sessions() do
		if canShow(s) then
			seenWrite(keyOf(s), valueOf(s))
		end
	end
end

-- 이 서버에서 그 열쇠의 캐릭터로 들어와 있는 사람
local function sessionOfKey(key: string)
	for _, o in hooks.sessions() do
		if o.hero and o.cid and keyOf(o) == key then
			return o
		end
	end
	return nil
end

local function note(s, text: string, ok: boolean?)
	hooks.fire("ItemDone", s.player, { action = "friend", ok = ok ~= false, why = text })
end

-- ---------- 신청함 읽기 · 답 받기 ----------
local drain
-- 신청함의 문서 → 이 캐릭터가 볼 것(받은 신청 = 지금 이름 앞으로 온 것 · 보낸 신청 = 이 캐릭터가 보낸 것)
local function setView(s, doc)
	local b = Sim.box(doc, now())
	local nk, key = Account.nameKey(s.name), keyOf(s)
	local ins, outs = {}, {}
	for _, e in b.ins do
		if e.to == nk and e.k ~= key then
			table.insert(ins, e)
		end
	end
	for _, o in b.outs do
		if o.f == key then
			table.insert(outs, o)
		end
	end
	s.fview = { ins = ins, outs = outs }
	s.fboxAt = os.clock()
	s.fboxCid = s.cid
end
-- 그 사람이 이 서버에 있으면 바로 신청함을 다시 읽게 · 아니면 다른 서버에 알린다
local function tell(uid: number)
	local o = hooks.byUser(uid)
	if o then
		task.spawn(drain, o)
		return
	end
	if hooks.store ~= false then
		task.spawn(function()
			pcall(function()
				game:GetService("MessagingService"):PublishAsync(TOPIC, { u = uid })
			end)
		end)
	end
end
-- 신청함을 읽는다: 내가 보낸 신청에 온 답을 받아 목록에 넣고(지운다) · 새로 온 신청을 알린다
drain = function(s)
	if not hooks or not canShow(s) or s.fboxBusy or s.leaving then
		return
	end
	s.fboxBusy = true
	local ok, err = pcall(hold, s, function() -- (hold = 답을 목록에 넣을 때까지 캐릭터가 나가지 않는다 — 2026-12-12 S734: 전에는 나가는 사이에 읽은 「받았다」는 답이 지워지기만 했다)
		local uid, key, at = s.player.UserId, keyOf(s), now()
		local got, doc = bread(boxKey(uid))
		if not got then
			return
		end
		local took = {}
		for _, e in Sim.box(doc, at).ans do
			if e.f == key then
				table.insert(took, e)
				break
			end
		end
		if #took > 0 then
			local wrote, _, _, newDoc = bupdate(boxKey(uid), function(old)
				local b = Sim.box(old, at)
				table.clear(took)
				local keep = {}
				for _, e in b.ans do
					table.insert(if e.f == key then took else keep, e)
				end
				if #took == 0 then
					return nil
				end
				b.ans = keep
				local outs = {}
				for _, o in b.outs do
					local answered = false
					for _, e in took do
						answered = answered or (o.f == key and o.t == e.t)
					end
					if not answered then
						table.insert(outs, o)
					end
				end
				b.outs = outs
				return b
			end)
			if wrote then
				doc = newDoc
			else
				table.clear(took) -- (못 썼다 — 다음에 다시)
			end
		end
		local list = listOf(s)
		for _, e in took do
			if not e.yes then
				note(s, fill(WORDS.declinedOther, e.n), false)
			elseif list[e.k] then
				-- (이미 친구)
			elseif Sim.count(list) >= RULE.max then
				note(s, fill(WORDS.fullGot, e.n), false)
			else
				Sim.add(list, e.k, { name = e.n, class = e.c, level = e.l }, at)
				s.dirty = true
				note(s, fill(WORDS.acceptedOther, e.n))
			end
		end
		if #took > 0 and s.dirty and hooks.saveNow then
			task.spawn(hooks.saveNow, s)
		end
		local before = s.fview
		setView(s, doc)
		-- 새로 온 신청을 알린다(가장 새것 셋까지 · 꿈 · 감옥에서는 나중에)
		s.fseen = s.fseen or {}
		local told = 0
		local fresh = false
		if not hooks.shut(s) then
			for _, e in s.fview.ins do
				local id = e.k .. "@" .. tostring(e.at)
				if not s.fseen[id] then
					s.fseen[id] = true
					fresh = true
					if told < 3 then
						told += 1
						hooks.fire("FriendAsk", s.player, { name = e.n, class = e.c, level = e.l, key = e.k })
					end
				end
			end
		end
		local changed = #took > 0 or fresh or not before or #before.ins ~= #s.fview.ins or #before.outs ~= #s.fview.outs
		if changed then
			hooks.fire("FriendPing", s.player)
		end
	end)
	s.fboxBusy = nil
	if not ok then
		warn("[lune] 친구 신청함: " .. tostring(err))
	end
end
Friend.drain = function(s)
	drain(s)
end

-- 이 서버에 없는 친구들의 레벨을 순위판에서 읽는다(읽은 지 LEVEL_KEEP초가 지난 것만 · 하나씩). 달라진 것이 있으면 화면에 다시 읽으라고 알린다
local function lookup(s)
	if s.flook or not Store.rankGet then
		return
	end
	local list, want = listOf(s), {}
	for k in list do
		local c = levels[k]
		if (not c or os.clock() - c.at >= LEVEL_KEEP) and not sessionOfKey(k) then
			table.insert(want, k)
		end
	end
	if #want == 0 then
		return
	end
	s.flook = true
	task.spawn(function()
		local fresh = false
		for _, k in want do
			local ok, score = Store.rankGet("level", k)
			if not ok then
				break -- (저장소의 몫이 모자라거나 답이 없다 — 다음에 창을 볼 때 이어서)
			end
			local l = if typeof(score) == "number" and score > 0 then Rank.levelOf(score) else false
			levels[k] = { l = l, at = os.clock() }
			local v = list[k]
			fresh = fresh or (v ~= nil and l ~= false and l > v.l)
		end
		s.flook = nil
		if fresh and s.hero and s.hero.friends == list then
			hooks.fire("FriendPing", s.player)
		end
	end)
end

-- ---------- 화면의 꼴 ----------
local function viewOf(s)
	local list = listOf(s)
	local seen = {}
	local changed = false
	for k in list do
		local o = sessionOfKey(k)
		if o then
			seen[k] = { on = true, same = true, place = hooks.placeFor(o.scene, s) }
			changed = Sim.touch(list, k, o.name, o.hero.class, o.hero.level) or changed
		else
			local v = seenRead(k)
			if v and v.j ~= Friend.JOB then
				seen[k] = { on = true, same = false, place = if typeof(v.s) == "string" then hooks.placeFor(v.s, s) else false }
				changed = Sim.touch(list, k, v.n, v.c, v.l) or changed
			end
			local c, e = levels[k], list[k]
			if c and c.l and c.l > e.l then -- (레벨은 내려가지 않는다 — 접속 표시와 순위판 가운데 높은 것)
				changed = Sim.touch(list, k, e.n, e.c, c.l) or changed
			end
		end
	end
	if changed then
		s.dirty = true
	end
	local fv = s.fview or { ins = {}, outs = {} }
	local ins, outs = {}, {}
	for _, e in fv.ins do
		table.insert(ins, { key = e.k, name = e.n, class = e.c, level = e.l, at = e.at })
	end
	for _, o in fv.outs do
		table.insert(outs, { t = o.t, name = o.n, at = o.at })
	end
	return {
		rows = Sim.rows(list, seen),
		count = Sim.count(list),
		max = RULE.max,
		ins = ins,
		outs = outs,
	}
end
Friend.viewOf = viewOf

local function reply(s, ok: boolean, why: string?)
	return { ok = ok, why = why, view = viewOf(s) }
end

-- ---------- 일 ----------
local accept
-- 친구 신청을 보낸다(닉네임)
local function send(s, name: any)
	if typeof(name) ~= "string" then
		return reply(s, false, whyText("name"))
	end
	name = string.match(name, "^%s*(.-)%s*$") or ""
	if name == "" or #name > 40 then
		return reply(s, false, whyText("name"))
	end
	if hooks.shut(s) then
		return reply(s, false, whyText("shut"))
	end
	if s.fsendAt and os.clock() - s.fsendAt < RULE.sendGap then
		return reply(s, false, whyText("busy"))
	end
	local nk = Account.nameKey(name)
	if nk == Account.nameKey(s.name) then
		return reply(s, false, whyText("self"))
	end
	local list = listOf(s)
	for _, v in list do
		if Account.nameKey(v.n) == nk then
			return reply(s, false, whyText("have"))
		end
	end
	if Sim.count(list) >= RULE.max then
		return reply(s, false, whyText("full"))
	end
	if not s.fview or s.fboxCid ~= s.cid then
		drain(s)
	end
	local fv = s.fview or { ins = {}, outs = {} }
	for _, e in fv.ins do -- 그 사람이 먼저 나에게 신청해 두었다 = 서로 원한다: 그 신청을 수락한다
		if Account.nameKey(e.n) == nk then
			return accept(s, e.k)
		end
	end
	for _, o in fv.outs do
		if o.t == nk then
			return reply(s, false, whyText("sentAlready"))
		end
	end
	s.fsendAt = os.clock()
	local owner = if hooks.nameOwner then hooks.nameOwner(nk) else nil
	if owner == false then
		return reply(s, false, whyText("fail"))
	elseif typeof(owner) ~= "number" then
		return reply(s, false, whyText("noName"))
	elseif owner == s.player.UserId then
		return reply(s, false, whyText("mine"))
	end
	local at, key = now(), keyOf(s)
	local entry = { k = key, u = s.player.UserId, n = s.name, c = s.hero.class, l = s.hero.level, to = nk, at = at }
	local wrote, done, why = bupdate(boxKey(owner), function(old)
		local b = Sim.box(old, at)
		local keep = {}
		for _, e in b.ins do
			if not (e.k == key and e.to == nk) then
				table.insert(keep, e)
			end
		end
		if #keep >= (RULE.inMax or 30) then
			return nil, false, "boxFull"
		end
		table.insert(keep, 1, entry)
		b.ins = keep
		return b, true
	end)
	if not wrote then
		return reply(s, false, whyText("fail"))
	elseif not done then
		return reply(s, false, whyText(why or "fail"))
	end
	local mine, _, _, doc = bupdate(boxKey(s.player.UserId), function(old)
		local b = Sim.box(old, at)
		local keep = { { t = nk, n = name, u = owner, f = key, at = at } }
		for _, o in b.outs do
			if not (o.t == nk and o.f == key) and #keep < (RULE.outMax or 20) then
				table.insert(keep, o)
			end
		end
		b.outs = keep
		return b
	end)
	if mine then
		setView(s, doc)
	end
	tell(owner)
	return reply(s, true, fill(WORDS.sentTo, name))
end

-- 받은 신청을 집어낸다(내 신청함에서 지운다) → 그 신청 | nil, 읽었나
local function takeIn(s, fromKey: string)
	local nk, at = Account.nameKey(s.name), now()
	local took = nil
	local wrote, _, _, doc = bupdate(boxKey(s.player.UserId), function(old)
		local b = Sim.box(old, at)
		took = nil
		local keep = {}
		for _, e in b.ins do
			if not took and e.k == fromKey and e.to == nk then
				took = e
			else
				table.insert(keep, e)
			end
		end
		if not took then
			return nil
		end
		b.ins = keep
		return b
	end)
	if not wrote then
		return nil, false
	end
	setView(s, doc)
	return took, true
end
-- 보낸 사람의 신청함에 답을 남기고 알린다
local function answer(s, took, yes: boolean)
	local at = now()
	bupdate(boxKey(took.u), function(old)
		local b = Sim.box(old, at)
		table.insert(b.ans, 1, { k = keyOf(s), n = s.name, c = s.hero.class, l = s.hero.level, f = took.k, t = took.to, yes = yes, at = at })
		return b
	end)
	tell(took.u)
end

accept = function(s, fromKey: any)
	if typeof(fromKey) ~= "string" or not Sim.okKey(fromKey) then
		return reply(s, false, whyText("noAsk"))
	end
	local list = listOf(s)
	if not list[fromKey] and Sim.count(list) >= RULE.max then
		return reply(s, false, whyText("full"))
	end
	local took, read = takeIn(s, fromKey)
	if not read then
		return reply(s, false, whyText("fail"))
	elseif not took then
		return reply(s, false, whyText("noAsk"))
	end
	if not list[took.k] then
		Sim.add(list, took.k, { name = took.n, class = took.c, level = took.l }, now())
	end
	s.dirty = true
	if hooks.saveNow then
		task.spawn(hooks.saveNow, s)
	end
	answer(s, took, true)
	return reply(s, true, fill(WORDS.added, took.n))
end

local function decline(s, fromKey: any)
	if typeof(fromKey) ~= "string" or not Sim.okKey(fromKey) then
		return reply(s, false, whyText("noAsk"))
	end
	local took, read = takeIn(s, fromKey)
	if not read then
		return reply(s, false, whyText("fail"))
	elseif not took then
		return reply(s, false, whyText("noAsk"))
	end
	answer(s, took, false)
	return reply(s, true, WORDS.declined)
end

-- 보낸 신청을 거둔다(t = 받는 이름의 nameKey)
local function cancel(s, t: any)
	if typeof(t) ~= "string" or #t > 48 then
		return reply(s, false, whyText("noOut"))
	end
	local key, at = keyOf(s), now()
	local gone = nil
	local wrote, _, _, doc = bupdate(boxKey(s.player.UserId), function(old)
		local b = Sim.box(old, at)
		gone = nil
		local keep = {}
		for _, o in b.outs do
			if not gone and o.t == t and o.f == key then
				gone = o
			else
				table.insert(keep, o)
			end
		end
		if not gone then
			return nil
		end
		b.outs = keep
		return b
	end)
	if not wrote then
		return reply(s, false, whyText("fail"))
	end
	setView(s, doc)
	if not gone then
		return reply(s, false, whyText("noOut"))
	end
	bupdate(boxKey(gone.u), function(old)
		local b = Sim.box(old, at)
		local keep = {}
		for _, e in b.ins do
			if not (e.k == key and e.to == t) then
				table.insert(keep, e)
			end
		end
		if #keep == #b.ins then
			return nil
		end
		b.ins = keep
		return b
	end)
	tell(gone.u)
	return reply(s, true, WORDS.cancelled)
end

local function remove(s, key: any)
	if not Sim.remove(listOf(s), key) then
		return reply(s, false, whyText("none"))
	end
	s.dirty = true
	return reply(s, true, WORDS.removed)
end

-- 귓속말: 이름(이 서버의 사람 — 대소문자 상관없이)으로 그 사람과의 채널을 연다 → { ok, channel, to = 그 사람의 이름 } / { ok = false, why }
local function whisper(s, name: any)
	if typeof(name) ~= "string" or name == "" or #name > 48 then
		return { ok = false, why = whyText("name") }
	end
	local want = Account.nameKey(name)
	local o = nil
	for _, x in hooks.sessions() do
		if x.hero and typeof(x.name) == "string" and Account.nameKey(x.name) == want and canShow(x) then
			o = x
		end
	end
	if not o then
		-- 친구 목록에 있는 이름이면 「같은 서버에만」 · 아니면 「그런 사람이 없다」
		for _, v in listOf(s) do
			if Account.nameKey(v.n) == want then
				return { ok = false, why = whyText("far") }
			end
		end
		return { ok = false, why = whyText("noOne") }
	end
	if o == s then
		return { ok = false, why = whyText("self") }
	end
	local channel, why = hooks.whisperChannel(s.player, o.player)
	if not channel then
		return { ok = false, why = whyText(why or "chatOff") }
	end
	return { ok = true, channel = channel, to = o.name }
end

function Friend.onRemote(s, action: any, a: any)
	if not s or not s.hero or not s.cid then
		return nil
	end
	if action == "view" then
		if not s.fview or s.fboxCid ~= s.cid or os.clock() - (s.fboxAt or -1e9) >= RULE.viewGap then
			drain(s)
		end
		lookup(s)
		return reply(s, true, nil)
	elseif action == "send" then
		return send(s, a)
	elseif action == "accept" then
		return accept(s, a)
	elseif action == "decline" then
		return decline(s, a)
	elseif action == "cancel" then
		return cancel(s, a)
	elseif action == "remove" then
		return remove(s, a)
	elseif action == "whisper" then
		return whisper(s, a)
	end
	return nil
end

-- 고리(TICK초마다): 막 들어온 캐릭터(또는 바꾼 캐릭터)의 신청함을 읽는다 · 보낸 신청의 답을 기다리는 사람은 check초마다 다시 읽는다
function Friend.tick()
	if not hooks then
		return
	end
	for _, s in hooks.sessions() do
		if canShow(s) and s.fseenLevel ~= s.hero.level then -- 레벨이 올랐다: 접속 표시를 바로 다시 적는다(presence초를 기다리지 않는다 — S848)
			local first = s.fseenLevel == nil
			s.fseenLevel = s.hero.level
			if not first then
				task.spawn(seenWrite, keyOf(s), valueOf(s))
			end
		end
		if canShow(s) and not s.fboxBusy then
			if s.fboxCid ~= s.cid then
				task.spawn(drain, s)
			elseif s.fview and #s.fview.outs > 0 and os.clock() - (s.fboxAt or 0) >= RULE.check then
				task.spawn(drain, s)
			end
		end
	end
end

-- 서버를 떠난다: 접속 표시를 지우고 · 그 사람이 든 귓속말 채널을 걷는다(신청함은 저장소에 그대로 — 다음에 들어올 때 읽는다)
function Friend.left(s)
	if not hooks or not s or not s.player then
		return
	end
	local uid = s.player.UserId
	if s.cid and not s.guest then
		seenRemove(keyOf(s))
	end
	s.fview = nil
	if hooks.dropChannels then
		hooks.dropChannels(uid)
	end
end

-- 귓속말 채널(TextChatService — 실제 게임): 두 사람만 든 채널을 짓는다(있으면 그대로). 돌려주는 것: 채널의 이름 / nil, 까닭
function Friend.textChannel(from: Player, to: Player): (string?, string?)
	local name = Sim.channelName(from.UserId, to.UserId)
	local ok, res, why = pcall(function()
		local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
		if not channels then
			return nil, "chatOff"
		end
		local ch = channels:FindFirstChild(name)
		if ch then
			return name
		end
		ch = Instance.new("TextChannel")
		ch.Name = name
		ch.Parent = channels
		ch:SetDirectChatRequester(from) -- (보내는 사람을 넣는다 — 받는 사람의 대화 설정을 따른다)
		local src = ch:AddUserAsync(to.UserId)
		if not src then
			ch:Destroy()
			return nil, "chatOff"
		end
		return name
	end)
	if not ok then
		return nil, "chatOff"
	end
	return res, why
end
function Friend.dropTextChannels(uid: number)
	pcall(function()
		local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
		if not channels then
			return
		end
		for _, ch in channels:GetChildren() do
			if ch:IsA("TextChannel") and Sim.isChannel(ch.Name) then
				local a, b = string.match(ch.Name, "(%d+)_(%d+)$")
				if tonumber(a) == uid or tonumber(b) == uid then
					ch:Destroy()
				end
			end
		end
	end)
end

-- h = { sessions, byUser, fire, saveNow, placeFor(scene, viewer), shut(s), isBot(s), clock, whisperChannel(from, to), dropChannels(uid), nameOwner(nameKey),
--       store = false(MemoryStore · MessagingService를 쓰지 않고 고리도 돌리지 않는다 — 자동 검사: Friend.tick을 직접 부른다) }
function Friend.start(h)
	hooks = h
	hooks.whisperChannel = hooks.whisperChannel or Friend.textChannel
	hooks.dropChannels = hooks.dropChannels or Friend.dropTextChannels
	hooks.nameOwner = hooks.nameOwner or function(nk: string)
		return Store.nameOwner(nk)
	end
	hooks.isBot = hooks.isBot or function()
		return false
	end
	hooks.shut = hooks.shut or function()
		return false
	end
	storeOk = false
	if h.store ~= false then
		local ok, map = pcall(function()
			return game:GetService("MemoryStoreService"):GetHashMap(MAP)
		end)
		if ok and map then
			hashMap, storeOk = map, true
		end
		task.spawn(function()
			while hooks == h do
				pcall(Friend.publish)
				task.wait(RULE.presence)
			end
		end)
		task.spawn(function()
			pcall(function()
				game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(msg)
					local d = msg and msg.Data
					local o = if typeof(d) == "table" and typeof(d.u) == "number" then hooks.byUser(d.u) else nil
					if o then
						task.spawn(drain, o)
					end
				end)
			end)
		end)
		task.spawn(function()
			while hooks == h do
				task.wait(TICK)
				pcall(Friend.tick)
			end
		end)
	end
end

function Friend.forget() -- (시험)
	table.clear(seenCache)
	table.clear(levels)
end
function Friend.reset()
	table.clear(seenCache)
	table.clear(levels)
	table.clear(mem)
	table.clear(boxes)
end

return Friend
