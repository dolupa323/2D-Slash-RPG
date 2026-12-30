-- 길드의 서버(2026-11-24 사용자: "우리 길드시스템도 도입되어야하고 길드 하우스도 만들수있게하고 , 기존 ui 나 시스템과 충돌나서 고장나는일 없어야하고").
--  셈 = shared/lune/sim/guild.luau(문서를 고치는 tx… · 화면의 꼴). 여기는 저장소 · 돈 · 알림 · 같은 서버의 초대를 잇는다. world.luau에는 이음매만 있다(World.start 안 — 맨 위 지역 변수를 더하지 않는다).
--  저장소: 길드마다 문서 하나(열쇠 g_<번호>) + 길드 이름 장부(열쇠 n_<이름>) — 모두 UpdateAsync(여러 서버가 같이 쓴다). Store.guildRead · guildUpdate가 없으면(시험의 가짜 저장소) 이 파일의 메모리에 둔다.
--  캐릭터에는 든 길드의 번호 · 이름만 적어 둔다(hero.guild · hero.gname — 이름표에 바로 쓴다). 기준은 문서다: 들어올 때 · 5분마다 문서와 맞춰 본다(다른 서버에서 내보내졌거나 해체됐으면 여기서 풀린다).
--  돈(달돈): 먼저 빼고 → 문서에 쓰고 → 안 됐으면 돌려준다 → 됐으면 바로 저장(경매장에서 사는 차례와 같다). 그동안 s.guildBusy(나가기가 기다린다 — world.luau).
--  1차에 없는 것: 다른 서버에 있는 사람 초대 · 서버를 넘는 채팅과 접속 표시 · 길드 레벨 · 스킬 · 창고(LUNE_PLAN S500).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Sim = require(lune.sim.guild)
local GuildMark = require(lune.sim.guildMark) -- 길드 마크(2026-12-30 S908)
local Rank = require(lune.sim.rank)
local Account = require(lune.sim.account)
local Hero = require(lune.sim.hero)
local Store = require(script.Parent.store)

local RULE, WHY, WORDS = Sim.RULE, Sim.DATA.why, Sim.DATA.words
local TOPIC = "LuneGuild"
local CACHE = 20 -- 문서를 다시 읽지 않는 시간(초)
local CHECK = 300 -- 캐릭터에 적힌 길드를 문서와 맞춰 보는 간격(초)

local Guild = {}
local hooks = nil
-- 일이 끝날 때까지 캐릭터가 나가지 않게(world.luau의 World.held — 2026-12-12 S734)
local function hold(s, fn, ...)
	if hooks.held then
		return hooks.held(s, fn, ...)
	end
	return fn(...)
end
local cache = {} -- [길드 번호] = { doc = 문서 | false(없다), at }
local asks = {} -- [받은 사람의 번호] = { gid, guild 이름, from 초대한 사람의 번호, by 그 사람의 열쇠, name 그 사람의 이름, at }
local mem = {} -- 저장소 함수가 없을 때(시험)
Guild.houses = {} -- [길드 번호] = 그 길드 하우스의 방 열쇠(이 서버에서 — world.luau가 짓는다)

-- ---------- 저장소 ----------
local function read(key: string, fresh: boolean?): (boolean, any)
	if Store.guildRead then
		return Store.guildRead(key, fresh)
	end
	return true, mem[key]
end
local function update(key: string, fn): (boolean, any, any, any)
	if Store.guildUpdate then
		return Store.guildUpdate(key, fn)
	end
	local new, a, b = fn(mem[key])
	if new ~= nil then
		mem[key] = new
	end
	return true, a, b, mem[key]
end
Guild.memory = mem

local function now(): number
	return hooks.clock()
end
local function keyOf(s): string
	return Rank.charKey(s.player.UserId, s.cid)
end
local function cardOf(s)
	return Sim.card(s.name, s.hero.class, s.hero.level)
end
-- ---------- 길드 찾기의 목록(2026-11-30 — 디스코드 「길드 추천」의 의견: "추천 길드같은 시스템을 만들어서 어떤 이름의 길드들이 있는지 더 많이 알 수 있게" → 사용자 "이 스크린샷 의견 반영해주고") ----------
--  장부의 문서 하나(DIR_KEY)에 길드마다 한 줄 [길드 번호] = { n 이름 · c 길드원 수 · m 길드장의 이름 · at 마지막으로 적은 때 }. 서버를 넘어 모든 길드가 한 문서에 모인다.
--  적는 때 = 이 서버가 그 길드의 문서를 읽거나 쓴 뒤(remember)에 그 줄이 다를 때만(이름 · 수 · 길드장이 바뀌었거나 keep초가 지났다) — 길드가 생기고 · 사람이 들고 나고 · 해체될 때 저절로 맞는다.
--  이 기능 전에 만든 길드는 길드원이 한 번 접속하면(문서를 읽는다) 목록에 든다. live초 동안 아무도 보지 않은 길드(쉬는 길드)는 목록에 내지 않는다.
--  읽는 것은 cache초에 한 번(서버가 기억해 두고 여러 사람에게 같은 것을 준다) · 쓰는 것은 길드마다 한 번에 하나(dirBusy). 수 = 공방 ui.js GUILD.rule.dir [제가 정한 것]
local DIR_KEY = "dir_1"
local DIR = RULE.dir or { cache = 60, keep = 604800, live = 1209600, show = 20, shuffle = 300 }
local dir = { at = -1e9, list = nil :: any } -- list = 마지막으로 읽은 목록(nil = 아직 읽지 않았다)
local dirBusy = {}
local function dirClean(v)
	local out = {}
	if typeof(v) == "table" and typeof(v.list) == "table" then
		for gid, e in v.list do
			if typeof(gid) == "string" and #gid <= 40 and typeof(e) == "table" and typeof(e.n) == "string" and #e.n <= 48 and typeof(e.c) == "number" and typeof(e.at) == "number" then
				out[gid] = { n = e.n, c = e.c, m = if typeof(e.m) == "string" then e.m else "", at = e.at, k = GuildMark.clean(e.k) } -- k = 길드 마크(S908)
			end
		end
	end
	return out
end
local function dirLoad(fresh: boolean?)
	if dir.list and not fresh and os.clock() - dir.at < DIR.cache then
		return dir.list
	end
	local ok, v = read(DIR_KEY, fresh)
	if ok then
		dir.list, dir.at = dirClean(v), os.clock()
	end
	return dir.list -- (못 읽었으면 있던 것 · 없으면 nil)
end
local function dirSame(e, want, at: number): boolean
	return e ~= nil and e.n == want.n and e.c == want.c and e.m == want.m and e.k == want.k and at - e.at < DIR.keep
end
-- 그 길드의 줄을 맞춘다(doc = 지금의 문서 · nil이면 그 길드는 없다 = 줄을 지운다). 기다리지 않는다(따로 돈다)
local function dirNote(id: string, doc)
	if not hooks or dirBusy[id] then
		return
	end
	local want = nil
	if doc then
		local m = doc.members[doc.master]
		want = { n = doc.name, c = Sim.count(doc), m = if m then m.n else "", k = Sim.markOf(doc) }
	end
	local at = now()
	if dir.list then
		local e = dir.list[id]
		if (want == nil and e == nil) or (want ~= nil and dirSame(e, want, at)) then
			return -- 그대로다
		end
	end
	dirBusy[id] = true
	task.spawn(function()
		pcall(function()
			local list = dirLoad()
			if list then
				local e = list[id]
				if (want == nil and e == nil) or (want ~= nil and dirSame(e, want, at)) then
					return
				end
			end
			local wrote = update(DIR_KEY, function(old)
				local d = dirClean(old)
				if want == nil then
					if not d[id] then
						return nil, true
					end
					d[id] = nil
				else
					if dirSame(d[id], want, at) then
						return nil, true
					end
					d[id] = { n = want.n, c = want.c, m = want.m, at = at, k = want.k }
				end
				-- 아주 오래 아무도 보지 않은 줄(live의 네 배 — 56일)은 이참에 지운다(문서가 끝없이 자라지 않게 · 길드원이 돌아오면 다시 적힌다 — 제가 정한 것)
				for gid, e in d do
					if at - e.at > DIR.live * 4 then
						d[gid] = nil
					end
				end
				return { v = 1, list = d }, true
			end)
			if wrote then
				dir.list = dir.list or {}
				dir.list[id] = if want then { n = want.n, c = want.c, m = want.m, at = at, k = want.k } else nil
			end
		end)
		dirBusy[id] = nil
	end)
end
-- 글의 한 토막이 그 이름에 들었는가(대소문자를 가리지 않는다)
local function nameHas(name: string, low: string): boolean
	return string.find(Account.nameKey(name), low, 1, true) ~= nil
end
-- 줄을 섞는 수(같은 사람 · 같은 때에는 같은 차례 — 볼 때마다 줄이 뛰지 않게)
local function mixOf(gid: string, seed: number): number
	local h = seed % 2147483647
	for i = 1, #gid do
		h = (h * 31 + string.byte(gid, i)) % 2147483647
	end
	return (h * 1103515245 + 12345) % 2147483647
end
-- 길드가 없는 사람에게 보여 주는 길드들: { rows = { { gid, name, n, max, rank(길드 보스 순위 — 없으면 false) } … }, found = 찾는 중인가(이름의 토막) }
--  차례 = 자리가 남은 길드 먼저 → 그 안에서는 섞는다(사람마다 · shuffle초마다 다르게 — 늘 같은 큰 길드만 위에 뜨지 않게). show줄까지
local function listFor(s)
	local list = dirLoad()
	if not list then
		return nil
	end
	local rank = {}
	if Guild.rankMap then
		local ok, map = pcall(Guild.rankMap)
		if ok and typeof(map) == "table" then
			rank = map
		end
	end
	local at, q = now(), s.gquery
	local seed = s.player.UserId + math.floor(at / DIR.shuffle)
	local rows = {}
	for gid, e in list do
		if at - e.at <= DIR.live and e.c >= 1 and (not q or nameHas(e.n, q)) then
			table.insert(rows, { gid = gid, name = e.n, mark = e.k or false, n = e.c, max = RULE.max, rank = rank[gid] or false, mix = mixOf(gid, seed) })
		end
	end
	table.sort(rows, function(a, c)
		local fa, fc = a.n >= a.max, c.n >= c.max
		if fa ~= fc then
			return fc -- 자리가 남은 길드가 먼저
		elseif a.mix ~= c.mix then
			return a.mix < c.mix
		end
		return a.gid < c.gid
	end)
	while #rows > DIR.show do
		table.remove(rows)
	end
	for _, r in rows do
		r.mix = nil
	end
	return { rows = rows, found = q ~= nil }
end

local function remember(id: string, doc)
	cache[id] = { doc = Sim.clean(doc) or false, at = os.clock() }
	-- 길드 하우스에 놓은 의자(2026-12-21 S831): 이 서버에 그 길드의 하우스 방이 열려 있으면 의자 자리 표를 문서대로 맞춘다(hooks.syncChairs — guildOps.luau)
	if hooks and hooks.syncChairs then
		pcall(hooks.syncChairs, id, if cache[id].doc then Sim.chairs(cache[id].doc) else {})
	end
	dirNote(id, cache[id].doc or nil) -- 길드 찾기의 목록에 이 길드의 줄을 맞춘다(바뀐 것이 있을 때만 적는다 — 2026-11-30)
end
-- 길드의 문서(없으면 nil). 돌려주는 것: 읽었는가, 문서
local function fetch(id: string, fresh: boolean?): (boolean, any)
	local c = cache[id]
	if c and not fresh and os.clock() - c.at < CACHE then
		return true, c.doc or nil
	end
	local ok, doc = read("g_" .. id, fresh)
	if not ok then
		return false, nil
	end
	remember(id, doc)
	return true, cache[id].doc or nil
end

-- 다른 서버에 「그 길드가 바뀌었다」고 알린다(받은 서버는 문서를 다시 읽는다)
local sentAt = {} -- [길드 번호] = 이 서버가 소식을 보낸 때(그 소식은 이 서버에도 돌아온다 — 방금 쓴 문서를 버리지 않게 건너뛴다)
local function publish(id: string)
	sentAt[id] = os.clock()
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(TOPIC, { g = id })
		end)
	end)
end
-- 가입 신청을 받거나 거절했다(2026-11-25): 그 사람이 있는 서버가 바로 알게 — u = 그 사람의 번호
local function publishTo(id: string, uid: number)
	sentAt[id] = os.clock()
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(TOPIC, { g = id, u = uid })
		end)
	end)
end
-- 가입 신청의 문서 다루기(2026-11-25 — 아래 「가입 신청」 머리말)
local function lowerName(name: any): string?
	return if typeof(name) == "string" and #name <= 48 then Account.nameKey(name) else nil
end
local function cleanApps(old)
	local out = { list = {} }
	if typeof(old) == "table" and typeof(old.list) == "table" then
		for k, v in old.list do
			if typeof(k) == "string" and #k <= 40 and typeof(v) == "table" and typeof(v.u) == "number" and typeof(v.n) == "string" and typeof(v.at) == "number" then
				-- p = 신청할 때의 전투력(2026-11-30 신청자 프로필 — 그 전의 신청에는 없다: nil 그대로)
				out.list[k] = { u = v.u, n = v.n, c = if typeof(v.c) == "string" then v.c else "axion", l = if typeof(v.l) == "number" then v.l else 1, p = if typeof(v.p) == "number" and v.p >= 0 then math.floor(v.p) else nil, at = v.at }
			end
		end
	end
	return out
end
local function liveApps(apps, at: number)
	for k, v in apps.list do
		if at - v.at > (RULE.applyLife or 604800) then
			apps.list[k] = nil
		end
	end
	return apps
end
-- 그 길드의 신청 하나를 지운다(없으면 그대로)
local function dropApp(gid: string, key: string)
	update("a_" .. gid, function(old)
		local a = cleanApps(old)
		if not a.list[key] then
			return nil, true
		end
		a.list[key] = nil
		return a, true
	end)
end
Guild.applyGone = dropApp -- (캐릭터를 지웠다 — charsOps.luau · 2026-12-31 S922)
-- 내가 넣은 신청을 거둔다(다른 길드에 들어가거나 · 만들거나 · 다른 길드에 신청할 때)
local function dropMine(s)
	local ap = s.hero.gapply
	if ap then
		s.hero.gapply = nil
		s.dirty = true
		pcall(dropApp, ap.g, keyOf(s))
		publish(ap.g)
	end
end
Guild.dropMine = dropMine


-- 이 서버에 지금 있는 그 길드의 사람들
local function membersHere(id: string)
	local out = {}
	for _, s in hooks.sessions() do
		if s.hero and s.cid and s.hero.guild == id then
			table.insert(out, s)
		end
	end
	return out
end
local function note(s, text: string, ok: boolean?)
	hooks.fire("ItemDone", s.player, { action = "guild", ok = ok ~= false, why = text })
end
-- 그 길드의 이 서버 사람들에게: 창을 다시 읽어라
local function ping(id: string)
	for _, s in membersHere(id) do
		hooks.fire("GuildPing", s.player)
	end
end

-- 캐릭터에 길드를 적는다 / 지운다 → 내 화면 · 방 사람들의 이름표
local function setTag(s, doc)
	local h = s.hero
	local id, name = if doc then doc.id else nil, if doc then doc.name else nil
	local mark = Sim.markOf(doc) -- (길드 마크 — 2026-12-30 S908)
	if h.guild == id and h.gname == name and h.gmark == mark then
		return
	end
	h.guild, h.gname, h.gmark = id, name, mark
	s.dirty = true
	s.guildSeen = os.clock()
	hooks.sendSelf(s)
	if s.scene then
		hooks.sendWho(s.scene)
	end
end
-- 길드에서 빠졌다(나감 · 내보내짐 · 해체): 이름표를 지우고 · 길드 하우스 안이면 밖으로
--  다시 가입하기까지(2026-11-24 밤 — 사용자: "길드 추방당하거나 길드 탈퇴하면 24시간 뒤에 길드가입할수있게"): 빠진 때를 캐릭터에 적는다(h.gout).
--   doc = 내가 빠져 있던 것을 뒤늦게 안 그 길드의 문서(다른 서버에서 · 접속해 있지 않을 때 내보내졌다) — 그 기록(log)에서 나를 내보낸 때를 찾아 그때로 적는다(늦게 알았다고 더 기다리지 않게)
local function outAt(doc, name: string): number?
	local log = typeof(doc) == "table" and doc.log
	if typeof(log) ~= "table" then
		return nil
	end
	for i = #log, 1, -1 do
		local e = log[i]
		if typeof(e) == "table" and (e.k == "kick" or e.k == "left") and e.a == name and typeof(e.t) == "number" then
			return e.t
		end
	end
	return nil
end
local function drop(s, text: string?, doc: any?)
	local was = s.hero.guild
	if was then
		local at = outAt(doc, s.name or "")
		s.hero.gout = math.min(now(), at or now())
		s.dirty = true
	end
	setTag(s, nil)
	if was and hooks.leaveHouse then
		hooks.leaveHouse(s, was)
	end
	if text then
		note(s, text)
	end
end

-- 다시 가입하기까지 남은 초(없으면 0) · 그 까닭의 글
local function rejoinLeft(h): number
	if typeof(h.gout) ~= "number" or not RULE.rejoin then
		return 0
	end
	return math.max(0, h.gout + RULE.rejoin - now())
end
Guild.rejoinLeft = rejoinLeft
local function rejoinText(left: number): string
	local minutes = math.ceil(left / 60)
	return (string.gsub(string.gsub(WHY.rejoin, "{a}", tostring(minutes // 60)), "{b}", tostring(minutes % 60)))
end

function Guild.sameGuild(a: number, b: number): boolean
	local sa, sb = hooks.byUser(a), hooks.byUser(b)
	return sa ~= nil and sb ~= nil and sa.hero ~= nil and sb.hero ~= nil and sa.hero.guild ~= nil and sa.hero.guild == sb.hero.guild
end

-- ---------- 화면에 보내는 것 ----------
local function viewOf(s, fresh: boolean?)
	local h = s.hero
	local out = { guild = false, rule = RULE, ask = false, money = h.money }
	local ask = asks[s.player.UserId]
	if ask and now() - ask.at <= RULE.askLife and ask.cid == s.cid then
		out.ask = { name = ask.name, guild = ask.guild }
	end
	if h.guild then
		local ok, doc = fetch(h.guild, fresh)
		if ok and doc and doc.members[keyOf(s)] then
			local online = {}
			for _, o in membersHere(doc.id) do
				online[keyOf(o)] = true
			end
			out.guild = Sim.view(doc, keyOf(s), online)
		elseif ok then
			drop(s, WORDS.kicked, doc) -- 문서에 내가 없다(다른 서버에서 내보내졌거나 해체됐다)
		else
			out.fail = true
		end
	end
	-- 초대할 수 있는 사람: 이 서버에 있고 · 길드가 없고 · 레벨이 되는 사람
	if out.guild and out.guild.can.invite then
		local who = {}
		for _, o in hooks.sessions() do
			if o ~= s and o.hero and o.cid and not o.guest and o.name ~= "" and not o.hero.guild and o.hero.level >= RULE.from and rejoinLeft(o.hero) <= 0 then
				table.insert(who, { id = o.player.UserId, name = o.name, class = o.hero.class, level = o.hero.level })
			end
		end
		table.sort(who, function(a, b)
			return a.name < b.name
		end)
		out.who = who
	end
	if not h.guild then
		out.rejoin = rejoinLeft(h) -- 다시 가입하기까지 남은 초(0 = 지금 된다 — 2026-11-24 밤 · 위에서 방금 빠진 것을 알았을 때도)
		out.apply = if h.gapply then { gid = h.gapply.g, name = h.gapply.n } else false -- 가입 신청 중인 길드(2026-11-25)
		out.found = s.gfound or false -- 찾은 길드의 카드
		out.checked = s.gchecked or false -- 중복 확인을 통과한 이름(「길드 만들기」는 이 이름일 때만)
		-- 추천 길드 · 찾은 길드의 줄(2026-11-30 — 위 listFor): 못 읽었으면 false(창은 목록을 그리지 않는다)
		local listed, rows = pcall(listFor, s)
		out.list = if listed and rows then rows else false
	end
	-- 받은 가입 신청(2026-11-25 — 초대할 수 있는 직위에게만): 오래된 것부터
	if out.guild and out.guild.can.invite then
		local got, v = read("a_" .. h.guild)
		local apps = {}
		if got then
			local a = cleanApps(v)
			for k, e in a.list do
				if now() - e.at <= (RULE.applyLife or 604800) then
					table.insert(apps, { key = k, name = e.n, class = e.c, level = e.l, power = e.p or false, at = e.at }) -- power = 신청할 때의 전투력(2026-11-30 — 그 전의 신청에는 없다: false)
				end
			end
		end
		table.sort(apps, function(x, y)
			return x.at < y.at
		end)
		out.apps = apps
	end
	return out
end

local function reply(s, ok: boolean, why: string?, fresh: boolean?)
	return { ok = ok, why = why, view = viewOf(s, fresh) }
end

-- 돈을 먼저 빼고 일을 한다. work() → 됐는가, 까닭. 안 됐으면 돌려준다 · 됐으면 바로 저장
local function pay(s, cost: number, what: string, work): (boolean, string?)
	local h = s.hero
	if h.money < cost then
		return false, WHY.money
	end
	s.guildBusy = true
	h.money -= cost
	s.dirty = true
	local ok, done, why = pcall(work)
	if not ok or not done then
		h.money += cost
		s.dirty = true
		s.guildBusy = nil
		return false, if ok then (why or WHY.fail) else WHY.fail
	end
	if hooks.spent then
		hooks.spent(s, what, cost)
	end
	hooks.saveNow(s)
	s.guildBusy = nil
	return true, nil
end

-- ---------- 요청 ----------
local function create(s, name: any)
	local h = s.hero
	if s.guest then
		return false, WHY.busy
	elseif h.guild then
		return false, WHY.have
	elseif h.level < RULE.from then
		return false, (string.gsub(WHY.level, "{n}", tostring(RULE.from)))
	elseif not hooks.nearClerk(s) then
		return false, WHY.far
	end
	if typeof(name) ~= "string" or s.gchecked ~= name then
		return false, WHY.needCheck -- 「중복 확인」을 통과한 이름만(2026-11-25 사용자 "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게 해야하고 운영자 사칭성 길드이름은 사용할수 없어야해 닉네임이랑 똑같아")
	end
	local shape, whyName = Account.nameOk(name)
	if not shape then
		return false, whyName or WHY.name
	end
	local asked, clean = hooks.filtered(name, s.player.UserId)
	if not asked then
		return false, WHY.later -- (닉네임과 같다 — 물어보지 못하면 잠시 뒤에 · 그 전: 그냥 지나갔다)
	elseif not clean then
		return false, WHY.name
	end
	local nameKey = "n_" .. Account.nameKey(name)
	local id = ("%d_%d"):format(s.player.UserId, now())
	local key, card, at = keyOf(s), cardOf(s), now()
	local made = nil
	local ok, why = pay(s, RULE.cost, "GuildCreate", function()
		-- 이름 장부: 비어 있을 때만 적는다(먼저 적은 길드의 것)
		local answered, claimed = update(nameKey, function(old)
			if typeof(old) == "table" and old.g and old.g ~= id then
				return nil, false
			end
			return { g = id, at = at }, true
		end)
		if not answered then
			return false, WHY.fail
		elseif not claimed then
			return false, WHY.taken
		end
		local wrote, done, w, doc = update("g_" .. id, function(old)
			return Sim.txCreate(old, id, name, key, card, at)
		end)
		if not wrote or not done then
			update(nameKey, function(old) -- 이름을 돌려놓는다
				if typeof(old) == "table" and old.g == id then
					return { g = false, at = at }, true
				end
				return nil, true
			end)
			return false, if wrote then w else WHY.fail
		end
		made = doc
		return true
	end)
	if not ok then
		return false, why
	end
	remember(id, made)
	s.gchecked = nil
	dropMine(s) -- (넣어 둔 가입 신청은 거둔다 — 2026-11-25)
	setTag(s, made)
	return true, (string.gsub(WORDS.made, "{name}", name))
end

local function invite(s, target: any)
	local h = s.hero
	if not h.guild then
		return false, WHY.none
	end
	local ok, doc = fetch(h.guild)
	if not ok or not doc then
		return false, WHY.fail
	elseif not Sim.can(doc, keyOf(s), "invite") then
		return false, WHY.noRight
	elseif Sim.count(doc) >= RULE.max then
		return false, WHY.full
	end
	local o = if typeof(target) == "number" then hooks.byUser(target) else nil
	if not o or not o.hero or not o.cid or o.guest or o.name == "" then
		return false, WHY.here
	elseif o.hero.guild then
		return false, WHY.inGuild
	elseif o.hero.level < RULE.from then
		return false, WHY.lowLv
	elseif rejoinLeft(o.hero) > 0 then
		return false, WHY.rejoinOther
	end
	local at = now()
	local old = asks[target]
	if old and at - old.at <= RULE.askLife then
		return false, WHY.asked
	end
	s.guildWait = s.guildWait or {}
	if (s.guildWait[target] or 0) > at then
		return false, WHY.wait
	end
	asks[target] = { gid = doc.id, guild = doc.name, from = s.player.UserId, by = keyOf(s), name = s.name, at = at, cid = o.cid } -- cid = 초대받은 캐릭터(2026-12-12 S734 — 다른 캐릭터로 바꿔 받으면 레벨 · 길드를 본 그 캐릭터가 아니다)
	hooks.fire("GuildAsk", o.player, { name = s.name, guild = doc.name })
	return true, WORDS.invited
end

local function accept(s)
	local uid = s.player.UserId
	local ask = asks[uid]
	if not ask or now() - ask.at > RULE.askLife or ask.cid ~= s.cid then
		asks[uid] = nil
		return false, WHY.noAsk
	elseif s.hero.guild then
		asks[uid] = nil
		return false, WHY.have
	elseif rejoinLeft(s.hero) > 0 then
		asks[uid] = nil
		hooks.fire("GuildAsk", s.player, { name = false })
		return false, rejoinText(rejoinLeft(s.hero))
	end
	asks[uid] = nil
	hooks.fire("GuildAsk", s.player, { name = false })
	local key, card, at = keyOf(s), cardOf(s), now()
	local wrote, done, why, doc = update("g_" .. ask.gid, function(old)
		return Sim.txJoin(old, key, card, ask.by, at)
	end)
	if not wrote then
		return false, WHY.fail
	elseif not done then
		return false, why
	end
	remember(ask.gid, doc)
	dropMine(s) -- (넣어 둔 가입 신청은 거둔다 — 2026-11-25: 두 길드에 들지 않게)
	setTag(s, Sim.clean(doc))
	hooks.saveNow(s)
	publish(ask.gid)
	ping(ask.gid)
	return true, (string.gsub(WORDS.joined, "{name}", ask.guild))
end

local function decline(s)
	local uid = s.player.UserId
	local ask = asks[uid]
	asks[uid] = nil
	hooks.fire("GuildAsk", s.player, { name = false })
	local from = ask and hooks.byUser(ask.from)
	if from then
		from.guildWait = from.guildWait or {}
		from.guildWait[uid] = now() + RULE.again
		note(from, WORDS.declined, false)
	end
	return true, nil
end

-- 길드의 문서를 고치는 일 하나(나가기 · 내보내기 · 직위 · 넘기기 · 공지): fn(old) = 그 tx. 됐으면 문서를 기억하고 알린다
local function change(s, fn): (boolean, string?, any)
	local id = s.hero.guild
	if not id then
		return false, WHY.none, nil
	end
	local wrote, done, why, doc = update("g_" .. id, fn)
	if not wrote then
		return false, WHY.fail, nil
	elseif not done then
		return false, why, nil
	end
	remember(id, doc)
	publish(id)
	return true, why, doc
end

local function freeName(doc, at: number)
	update("n_" .. Account.nameKey(doc.name), function(old)
		if typeof(old) == "table" and old.g == doc.id then
			return { g = false, at = at }, true
		end
		return nil, true
	end)
end

local function leave(s)
	local id, key, at = s.hero.guild, keyOf(s), now()
	local ok, why, doc = change(s, function(old)
		return Sim.txLeave(old, key, at)
	end)
	if not ok then
		return false, why
	end
	if why == "gone" and typeof(doc) == "table" then
		freeName(doc, at) -- 혼자 남은 길드장이 나갔다 = 해체: 이름을 돌려놓는다
		Guild.houses[id] = nil
	end
	drop(s, nil)
	hooks.saveNow(s)
	ping(id)
	return true, if why == "gone" then WORDS.disbanded else WORDS.left
end

-- 대상(열쇠)의 이 서버 세션
local function sessionOfKey(id: string, key: string)
	for _, o in membersHere(id) do
		if keyOf(o) == key then
			return o
		end
	end
	return nil
end

local function kick(s, target: any)
	if typeof(target) ~= "string" then
		return false, WHY.noRight
	end
	local id, key, at = s.hero.guild, keyOf(s), now()
	local ok, why = change(s, function(old)
		return Sim.txKick(old, key, target, at)
	end)
	if not ok then
		return false, why
	end
	local o = sessionOfKey(id, target)
	if o then
		drop(o, WORDS.kicked)
		hooks.saveNow(o)
	end
	ping(id)
	return true, nil
end

local function role(s, target: any, to: any)
	if typeof(target) ~= "string" or typeof(to) ~= "string" then
		return false, WHY.noRight
	end
	local id, key, at = s.hero.guild, keyOf(s), now()
	local ok, why = change(s, function(old)
		return Sim.txRole(old, key, target, to, at)
	end)
	if ok then
		ping(id)
	end
	return ok, why
end

local function master(s, target: any)
	if typeof(target) ~= "string" then
		return false, WHY.noRight
	end
	local id, key, at = s.hero.guild, keyOf(s), now()
	local ok, why = change(s, function(old)
		return Sim.txMaster(old, key, target, at)
	end)
	if ok then
		ping(id)
	end
	return ok, why
end

local function notice(s, text: any)
	if typeof(text) ~= "string" then
		return false, WHY.long
	end
	text = string.gsub(text, "[%c]", " ")
	local len = utf8.len(text)
	if not len or len > RULE.notice or #text > RULE.notice * 4 then
		return false, WHY.long
	end
	if text ~= "" then
		local asked, clean = hooks.filtered(text, s.player.UserId)
		if asked and not clean then
			return false, WHY.name
		end
	end
	local id, key, at = s.hero.guild, keyOf(s), now()
	local ok, why = change(s, function(old)
		return Sim.txNotice(old, key, text, at)
	end)
	if ok then
		ping(id)
	end
	return ok, why
end

-- 길드 하우스를 연다(길드장 · 다솜 앞에서 · 한 번)
local function house(s)
	local id = s.hero.guild
	if not id then
		return false, WHY.none
	elseif not hooks.nearClerk(s) then
		return false, WHY.far
	end
	local okRead, doc = fetch(id, true)
	if not okRead or not doc then
		return false, WHY.fail
	elseif not Sim.can(doc, keyOf(s), "house") then
		return false, WHY.noRight
	elseif doc.house then
		return false, WHY.houseHave
	end
	local key, at = keyOf(s), now()
	local ok, why = pay(s, RULE.house, "GuildHouse", function()
		local wrote, done, w, new = update("g_" .. id, function(old)
			return Sim.txHouse(old, key, at)
		end)
		if not wrote then
			return false, WHY.fail
		elseif not done then
			return false, w
		end
		remember(id, new)
		return true
	end)
	if not ok then
		return false, why
	end
	publish(id)
	ping(id)
	return true, WORDS.houseGot
end

-- ---------- 길드 하우스의 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘") ----------
--  하우스 꾸미기(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야" — 화면 client/lune/ui/decorWindow.luau):
--   놓기 = 가진 의자 하나를 골라(a = { id = 의자 }) 지금 선 자리에 — 앉지 않아도 된다(그 전: 먼저 그 의자에 앉은 뒤 길드 창의 「내 의자 놓기」 — 앉지 않고 누르면 아무 일도 없었다).
--   옮기기 = 놓아 둔 내 의자(a = { n = 번호 })를 지금 선 자리로 · 거두기 = a = { n = 번호, who? = 그 길드원의 열쇠(남의 것 — 내보낼 수 있는 직위만) }.
--   자리(hooks.chairSpot — guildOps.luau): 하우스 안 · 평평한 바닥 위(공중 · 계단 · 사다리가 아니다) · 문과 간이 포탈의 앞이 아니다 → 서버가 아는 내 자리 · 보는 쪽 그대로.
--   길드의 문서에 적는다(sim/guild.luau txChair — 한 사람 RULE.chairPer개 · 하우스 RULE.chairMax개 · 같은 의자는 가진 수만큼) → 그 자리에 놓인 의자가 남는다
--   (길드원 누구나 앉는다 — sim/chair.luau Chair.placeAll · join). 의자는 가방에서 빠지지 않는다. 그 의자를 더는 갖고 있지 않으면(경매장에 팔았다) 다음 확인(Guild.tick) 때 거둔다
local function chairPut(s, a: any)
	local id = s.hero.guild
	if not id then
		return false, WHY.none
	elseif not hooks.inHouse or not hooks.inHouse(s) or not hooks.chairSpot or not hooks.chairCount then
		return false, WHY.chairHouse
	end
	local n = if typeof(a) == "table" and typeof(a.n) == "number" and a.n == math.floor(a.n) and a.n >= 0 and a.n <= 1e9 then a.n else nil
	local chairId = if typeof(a) == "table" and typeof(a.id) == "string" and #a.id <= 40 then a.id else nil
	local key, at = keyOf(s), now()
	if n ~= nil then
		chairId = nil
		local ok, doc = fetch(id)
		for _, c in if ok and doc then Sim.chairs(doc) else {} do
			if c.k == key and c.n == n then
				chairId = c.id -- (옮기는 의자 — 전광판의 값을 다시 적을지 아래 chairSpot이 본다)
			end
		end
		if not chairId then
			return false, WHY.chairNone
		end
	elseif not chairId then
		return false, WHY.chairHave
	end
	local have = hooks.chairCount(s, chairId)
	if have <= 0 then
		return false, WHY.chairHave
	end
	local c, whySpot = hooks.chairSpot(s, chairId) -- { id, x, y, d, lv?, cp? } | nil, 까닭의 열쇠("floor" · "door")
	if not c then
		return false, if whySpot == "door" then WHY.chairDoor else WHY.chairSpot
	end
	c.n = n
	local ok, why = change(s, function(old)
		return Sim.txChair(old, key, c, at, have)
	end)
	if not ok then
		return false, if why == WHY.chairPer then (string.gsub(why, "{n}", tostring(RULE.chairPer or 1))) else why
	end
	ping(id)
	return true, if why == "moved" then WORDS.chairMovedNote else WORDS.chairPutNote
end
local function chairOff(s, a: any)
	local id = s.hero.guild
	if not id then
		return false, WHY.none
	end
	local key, at = keyOf(s), now()
	local who, n = nil, nil
	if typeof(a) == "table" then
		who = if typeof(a.who) == "string" and #a.who <= 60 then a.who else nil
		n = if typeof(a.n) == "number" and a.n == math.floor(a.n) and a.n >= 0 and a.n <= 1e9 then a.n else nil
	elseif typeof(a) == "string" and #a <= 60 then
		who = a -- (S842 전의 꼴: 그 길드원의 것 모두)
	end
	local ok, why = change(s, function(old)
		return Sim.txChairOff(old, key, who, at, n)
	end)
	if not ok then
		return false, why
	end
	ping(id)
	return true, WORDS.chairOffNote
end
-- 하우스의 벽지를 바꾼다(2026-12-23 S848 디스코드 제안 "혹시 길드 하우스 벽지도 바꿀 수 있으면 좋을거 같은데" — 길드장 · 부길드장 · 하우스 안에서): id = 벽지의 이름표
local function wallSet(s, id: any)
	if not s.hero.guild then
		return false, WHY.none
	elseif not hooks.inHouse or not hooks.inHouse(s) then
		return false, WORDS.decorOut
	end
	local key = keyOf(s)
	local ok, why = change(s, function(old)
		return Sim.txWall(old, key, id)
	end)
	if not ok then
		return false, why
	end
	ping(s.hero.guild)
	local name = ""
	for _, w in Sim.WALLS do
		name = if w.id == id then w.name else name
	end
	return true, (string.gsub(WORDS.wallNote, "{name}", name))
end
-- 길드 마크를 만든다 · 바꾼다(2026-12-30 S908 사용자 "달돈 받자 처음 만들때랑 바꿀때 5000만달돈" — 길드장 · 부길드장 · 어디서나): code = 마크의 글(sim/guildMark.luau).
--  값은 고른 사람의 달돈에서 먼저 빼고(pay), 문서에 적히지 못했거나 그사이 자격이 없어졌으면 그대로 돌려준다. 지금과 같은 마크면 받지 않는다.
--  적히면 이 서버의 길드원들의 이름표를 바로 고치고, 다른 서버는 소식(publish)을 받아 다음 걸음에 고친다(Guild.tick)
local function markSet(s, code: any)
	local id = s.hero.guild
	if not id then
		return false, WHY.none
	end
	local mark = GuildMark.clean(code)
	if not mark then
		return false, WHY.fail
	end
	local okRead, doc = fetch(id, true)
	if not okRead or not doc then
		return false, WHY.fail
	elseif not Sim.can(doc, keyOf(s), "mark") then
		return false, GuildMark.DATA.words.who
	elseif Sim.markOf(doc) == mark then
		return false, GuildMark.DATA.words.same
	end
	local first = Sim.markOf(doc) == nil
	local key, new = keyOf(s), nil
	local ok, why = pay(s, GuildMark.COST, "GuildMark", function()
		local done, w, d = change(s, function(old)
			return Sim.txMark(old, key, mark)
		end)
		new = d
		return done, w
	end)
	if not ok then
		return false, why
	end
	local now2 = Sim.clean(new)
	for _, o in if now2 then membersHere(id) else {} do
		if now2.members[keyOf(o)] then
			setTag(o, now2)
		end
	end
	ping(id)
	return true, if first then GuildMark.DATA.words.made else GuildMark.DATA.words.changed
end
-- 그 길드의 놓인 의자들(하우스에 들어갈 때 guildOps가 읽는다 — 둔 문서에서)
function Guild.chairsFor(id: string): { any }
	local ok, doc = fetch(id)
	return if ok and doc then Sim.chairs(doc) else {}
end

-- 길드 하우스로 들어간다(길드원 — 마을이면 어디서든: 2026-11-24 사용자 "마을이라면 어디서든길드 탭을 통해서 길드하우스에 들어갈수 있어야해". 그 전: 다솜 앞에서만)
local function enter(s)
	local id = s.hero.guild
	if not id then
		return false, WHY.none
	elseif hooks.inHouse and hooks.inHouse(s) then
		return false, WHY.inHouse
	elseif not hooks.inTown or not hooks.inTown(s) then
		return false, WHY.town
	end
	local ok, doc = fetch(id)
	if not ok or not doc then
		return false, WHY.fail
	elseif not doc.members[keyOf(s)] then
		drop(s, WORDS.kicked, doc)
		return false, WHY.none
	elseif not doc.house then
		return false, WHY.noHouse
	elseif not hooks.enterHouse then
		return false, WHY.noHouse
	end
	hooks.enterHouse(s, id)
	return true, nil
end


-- ---------- 이름 중복 확인 · 길드 찾기 · 가입 신청(2026-11-25) ----------
--  이름 확인(2026-11-25 사용자 "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게 해야하고 운영자 사칭성 길드이름은 사용할수 없어야해 닉네임이랑 똑같아"): 닉네임과 같은 셈 — 꼴 · 운영자 사칭 · 금지어(Account.nameOk) · 로블록스의 글 거르기(물어보지 못하면 「잠시 뒤에」) · 이름 장부(n_<이름>).
--   통과한 이름을 세션에 적어 둔다(s.gchecked) — 「길드 만들기」는 그 이름일 때만 된다(만들 때 장부를 다시 본다).
--  가입 신청(2026-11-25 사용자 "메이플처럼 길드가입하지않은 유저가 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입이 되는 형식이어야해 … 지금은 길드장이랑 신청하는유저가 동시에있어야 길드에 들어갈수있잖아"):
--   신청 = 길드마다 문서 하나(a_<길드 번호> = { list = { [캐릭터 열쇠] = { u 사람 번호, n 이름, c 직업, l 레벨, at } } }) — 길드의 문서(g_)와 따로 둬서 옛 서버가 건드리지 않는다.
--   캐릭터에는 신청한 길드를 적는다(hero.gapply) — 한 번에 한 길드(다른 길드에 신청하면 앞의 것을 거둔다). 신청이 남는 시간 RULE.applyLife · 한 길드에 RULE.applyMax까지(제가 정한 것).
--   받기 · 거절 = 초대할 수 있는 직위(길드장 · 부길드장 — Sim.can "invite"). 받으면 길드의 문서에 넣고(txJoin) 신청을 지운다 → 그 사람이 어느 서버에 있든(접속해 있지 않아도)
--   그 사람의 서버가 알게 되면(소식 · 5분마다의 확인 · 들어올 때) 이름표에 길드가 붙는다. 그 사이에 다른 길드에 들어갔으면(초대) 신청을 먼저 지워 둘 다에 들지 않게 한다.
-- 이름 확인과 길드 찾기는 RULE.checkGap초에 한 번(장부 · 글 거르기를 마구 부르지 못하게)
Guild.noGap = false -- (시험이 켠다 — 확인 사이의 틈을 건너뛴다)
local function tooSoon(s): boolean
	if Guild.noGap then
		return false
	end
	local at = os.clock()
	if s.gcheckAt and at - s.gcheckAt < (RULE.checkGap or 1.5) then
		return true
	end
	s.gcheckAt = at
	return false
end
local function checkName(s, name: any)
	s.gchecked = nil
	if typeof(name) ~= "string" or name == "" then
		return false, WHY.name
	elseif tooSoon(s) then
		return false, WHY.busy
	end
	local shape, whyName = Account.nameOk(name)
	if not shape then
		return false, whyName or WHY.name
	end
	local asked, clean = hooks.filtered(name, s.player.UserId)
	if not asked then
		return false, WHY.later
	elseif not clean then
		return false, WHY.name
	end
	local ok, v = read("n_" .. Account.nameKey(name), true)
	if not ok then
		return false, WHY.fail
	elseif typeof(v) == "table" and v.g then
		return false, WHY.taken
	end
	s.gchecked = name
	return true, WORDS.nameFree
end
-- 길드 찾기: 이름 그대로(대소문자는 가리지 않는다) → 그 길드의 카드.
--  2026-11-30(디스코드 「길드 추천」의 의견): 이름의 한 토막만 적어도 된다 — 그 토막이 든 길드들이 목록에 뜬다(s.gquery · 위 listFor) · 딱 맞는 이름이 있으면 카드도(길드 보스 순위 rank를 함께) ·
--  빈 글로 찾으면 찾기를 거두고 추천 길드로 돌아간다. 카드도 없고 토막이 든 길드도 없으면 「그런 이름의 길드가 없다」
local function find(s, name: any)
	s.gfound, s.gquery = nil, nil
	if name == "" then
		return true, nil
	end
	local low = lowerName(name)
	if not low or low == "" then
		return false, WHY.notFound
	elseif tooSoon(s) then
		return false, WHY.busy
	end
	local ok, v = read("n_" .. low, true)
	if not ok then
		return false, WHY.fail
	end
	if typeof(v) == "table" and typeof(v.g) == "string" then
		local got, doc = fetch(v.g, true)
		if not got then
			return false, WHY.fail
		elseif doc then
			local m = doc.members[doc.master]
			local rank = false
			if Guild.rankMap then
				local ran, map = pcall(Guild.rankMap)
				rank = (ran and typeof(map) == "table" and map[doc.id]) or false
			end
			s.gfound = { gid = doc.id, name = doc.name, mark = Sim.markOf(doc) or false, master = if m then m.n else "", n = Sim.count(doc), max = RULE.max, notice = doc.notice or "", rank = rank }
		end
	end
	-- 토막이 든 길드들(목록에서)
	local some = false
	local list = dirLoad()
	if list then
		local at = now()
		for _, e in list do
			if at - e.at <= DIR.live and nameHas(e.n, low) then
				some = true
				break
			end
		end
	end
	if not s.gfound and not some then
		return false, WHY.notFound
	end
	s.gquery = low
	return true, nil
end
local function apply(s, gid: any)
	local h = s.hero
	if s.guest or s.name == "" then
		return false, WHY.busy
	elseif h.guild then
		return false, WHY.have
	elseif h.level < RULE.from then
		return false, ("Lv.%d부터 신청한다"):format(RULE.from) -- (가입 신청 — 2026-12-11 S722: 전에는 만들기의 글 「Lv.30부터 길드를 만든다」가 떴다 · 파티 찾기와 같은 글이라 번역이 있다)
	elseif rejoinLeft(h) > 0 then
		return false, rejoinText(rejoinLeft(h))
	elseif typeof(gid) ~= "string" or #gid > 40 then
		return false, WHY.notFound
	elseif h.gapply and h.gapply.g == gid then
		return false, WHY.applied
	end
	local ok, doc = fetch(gid, true)
	if not ok then
		return false, WHY.fail
	elseif not doc then
		return false, WHY.gone
	elseif Sim.count(doc) >= RULE.max then
		return false, WHY.full
	end
	local key, card, at = keyOf(s), cardOf(s), now()
	local pok, pv = pcall(Hero.power, h) -- 신청할 때의 전투력(버프는 빼고 — 랭킹과 같은 셈)
	local power = if pok and typeof(pv) == "number" then math.max(0, math.floor(pv)) else 0
	local wrote, done, why = update("a_" .. gid, function(old)
		local a = liveApps(cleanApps(old), at)
		local n = 0
		for _ in a.list do
			n += 1
		end
		if not a.list[key] and n >= (RULE.applyMax or 30) then
			return nil, false, WHY.appsFull
		end
		a.list[key] = { u = s.player.UserId, n = card.n, c = card.c, l = card.l, p = power, at = at } -- p = 전투력(받는 쪽이 직업 · 레벨과 함께 본다 — 2026-11-30)
		return a, true
	end)
	if not wrote then
		return false, WHY.fail
	elseif not done then
		return false, why
	end
	if h.gapply and h.gapply.g ~= gid then
		local was = h.gapply.g
		pcall(dropApp, was, key)
		publish(was)
	end
	h.gapply = { g = gid, n = doc.name, at = at }
	s.dirty = true
	hooks.saveNow(s)
	publish(gid)
	ping(gid)
	-- 이 서버에 있는 길드장 · 부길드장(신청을 받을 수 있는 사람)에게 알린다(2026-12-27 S868 — 전에는 길드 창의 「초대」 탭을 열어 봐야만 알 수 있어 신청이 며칠씩 묵었다)
	for _, m in membersHere(gid) do
		if Sim.can(doc, keyOf(m), "invite") then
			hooks.fire("ItemDone", m.player, { action = "guild", ok = true, why = ("%s 님이 길드 가입을 신청했다"):format(card.n), result = "apply" })
		end
	end
	return true, (string.gsub(WORDS.appliedNote, "{name}", doc.name))
end
local function unapply(s)
	if not s.hero.gapply then
		return false, WHY.appGone
	end
	dropMine(s)
	hooks.saveNow(s)
	return true, WORDS.cancelled
end
-- 길드에서 받는다 · 거절한다(key = 신청한 캐릭터의 열쇠)
local function judge(s, key: any, yes: boolean)
	local h = s.hero
	if not h.guild then
		return false, WHY.none
	elseif typeof(key) ~= "string" or #key > 40 then
		return false, WHY.appGone
	end
	local gid = h.guild
	local ok, doc = fetch(gid, true)
	if not ok or not doc then
		return false, WHY.fail
	elseif not Sim.can(doc, keyOf(s), "invite") then
		return false, WHY.noRight
	elseif yes and Sim.count(doc) >= RULE.max then
		return false, WHY.full
	end
	local at = now()
	local took = nil
	local wrote = update("a_" .. gid, function(old)
		local a = liveApps(cleanApps(old), at)
		took = a.list[key]
		if not took then
			return nil, true
		end
		a.list[key] = nil
		return a, true
	end)
	if not wrote then
		return false, WHY.fail
	elseif not took then
		return false, WHY.appGone
	end
	if not yes then
		publishTo(gid, took.u)
		return true, (string.gsub(WORDS.rejectedNote, "{name}", took.n))
	end
	local joined, done, why, new = update("g_" .. gid, function(old)
		return Sim.txJoin(old, key, Sim.card(took.n, took.c, took.l), keyOf(s), at)
	end)
	if not joined or not done then
		-- 넣지 못했다: 신청을 돌려놓는다
		update("a_" .. gid, function(old)
			local a = cleanApps(old)
			a.list[key] = took
			return a, true
		end)
		return false, if joined then why else WHY.fail
	end
	remember(gid, new)
	publishTo(gid, took.u)
	ping(gid)
	local o = hooks.byUser(took.u)
	if o then
		o.gapplySeen = nil -- (같은 서버에 있다 — 다음 장에 바로 안다)
	end
	return true, (string.gsub(WORDS.approvedNote, "{name}", took.n))
end
-- 신청한 사람의 쪽: 그 길드가 나를 받았는가 · 거절했는가(들어올 때 · 소식을 받았을 때 · 5분마다 · 창을 열 때)
local function applyCheck(s)
	local h = s.hero
	local ap = h.gapply
	if not ap then
		return
	end
	local key = keyOf(s)
	if h.guild then -- 이미 다른 길드에 있다(그 사이 초대로): 신청한 길드가 나를 넣었으면 거기서 뺀다 · 신청을 지운다
		if h.guild ~= ap.g then
			update("g_" .. ap.g, function(old)
				local d = Sim.clean(old)
				if not d or not d.members[key] or d.master == key then
					return nil, true
				end
				return Sim.txLeave(d, key, now())
			end)
			pcall(dropApp, ap.g, key)
			publish(ap.g)
		end
		h.gapply = nil
		s.dirty = true
		return
	end
	local ok, doc = fetch(ap.g, true)
	if not ok then
		return
	end
	if doc and doc.members[key] then
		h.gapply = nil
		setTag(s, doc)
		hooks.saveNow(s)
		note(s, (string.gsub(WORDS.joined, "{name}", doc.name)))
		ping(doc.id)
		return
	end
	local got, v = read("a_" .. ap.g, true)
	if got then
		local a = cleanApps(v)
		if not doc or not a.list[key] or now() - a.list[key].at > (RULE.applyLife or 604800) then
			h.gapply = nil
			s.dirty = true
			hooks.sendSelf(s)
			note(s, (string.gsub(WORDS.rejected, "{name}", ap.n)), false)
		end
	end
end

local ACTIONS = {
	create = function(s, a)
		return create(s, a)
	end,
	invite = function(s, a)
		return invite(s, a)
	end,
	accept = accept,
	decline = decline,
	leave = leave,
	kick = function(s, a)
		return kick(s, a)
	end,
	role = function(s, a, b)
		return role(s, a, b)
	end,
	master = function(s, a)
		return master(s, a)
	end,
	notice = function(s, a)
		return notice(s, a)
	end,
	house = house,
	chair = function(s, a) -- 길드 하우스에 내 의자를 놓는다 · 옮긴다(S831 · S842 하우스 꾸미기: a = { id } | { n })
		return chairPut(s, a)
	end,
	chairOff = function(s, a) -- 거둔다(a = { n, who? })
		return chairOff(s, a)
	end,
	wall = function(s, a) -- 벽지(S848)
		return wallSet(s, a)
	end,
	mark = function(s, a) -- 길드 마크를 만든다 · 바꾼다(달돈 5,000만 — S908)
		return markSet(s, a)
	end,
	enter = enter,
	-- 2026-11-25: 이름 중복 확인 · 길드 찾기 · 가입 신청 · 신청 취소 · 받기 · 거절
	check = function(s, a)
		return checkName(s, a)
	end,
	find = function(s, a)
		return find(s, a)
	end,
	apply = function(s, a)
		return apply(s, a)
	end,
	unapply = unapply,
	approve = function(s, a)
		return judge(s, a, true)
	end,
	reject = function(s, a)
		return judge(s, a, false)
	end,
}

-- 화면의 요청(packets의 Guild): action, a, b → { ok, why, view }
function Guild.onRemote(s, action: any, a: any, b: any)
	if not hooks or not s or not s.hero or not s.cid or not s.hero.alive then
		return nil
	end
	if action == "view" then
		if s.hero.gapply and not s.guildWork then
			s.guildWork = true
			pcall(applyCheck, s) -- (가입 신청 중이면 받아 줬는지 먼저 본다 — 2026-11-25)
			s.guildWork = nil
		end
		return reply(s, true, nil, a == true)
	end
	local fn = if typeof(action) == "string" then ACTIONS[action] else nil
	if not fn then
		return nil
	end
	if s.guildBusy or s.guildWork then
		return reply(s, false, WHY.busy)
	end
	s.guildWork = true
	local ran, ok, why = pcall(fn, s, a, b)
	s.guildWork = nil
	if not ran then
		warn("[lune] 길드 " .. tostring(action) .. ": " .. tostring(ok))
		return reply(s, false, WHY.fail)
	end
	return reply(s, ok == true, why, ok == true)
end

-- 1초마다(world.luau의 stepSession): 캐릭터에 적힌 길드를 문서와 맞춰 본다(들어온 뒤 한 번 · 그 뒤 CHECK초마다) · 내 카드(이름 · 레벨)를 맞춘다
-- 의자를 물건으로 꺼냈다 · 회수됐다: 길드 하우스에 놓아 둔 것을 다음 걸음에 바로 다시 확인한다(5분을 기다리지 않는다 — 2026-12-21 S832)
function Guild.chairRecheck(s)
	if s and s.hero and s.hero.guild then
		s.guildSeen = nil
	end
end
function Guild.tick(s)
	-- 가입 신청 중(2026-11-25): 들어온 뒤 한 번 · 그 뒤 CHECK초마다 · 받았다는 소식을 받으면 바로(gapplySeen = nil)
	if hooks and s.hero and s.cid and s.hero.gapply and not s.guildChecking and not s.guildBusy and not s.guildWork
		and (s.gapplySeen == nil or os.clock() - s.gapplySeen >= CHECK) then
		s.gapplySeen = os.clock()
		s.guildChecking = true
		local cid = s.cid
		task.spawn(function()
			if s.cid == cid and s.hero then
				pcall(hold, s, applyCheck, s)
			end
			s.guildChecking = nil
		end)
		return
	end
	if not hooks or not s.hero or not s.cid or not s.hero.guild or s.guildChecking or s.guildBusy then
		return
	end
	if s.guildSeen and os.clock() - s.guildSeen < CHECK then
		return
	end
	s.guildChecking = true
	local cid = s.cid
	task.spawn(function()
		local id = s.hero.guild
		local ok, doc = fetch(id, s.guildSeen == nil)
		if s.cid == cid and s.hero and s.hero.guild == id then
			if ok then
				s.guildSeen = os.clock()
				local key = keyOf(s)
				local m = doc and doc.members[key]
				if not m then
					drop(s, WORDS.kicked, doc)
				else
					if s.hero.gname ~= doc.name or s.hero.gmark ~= Sim.markOf(doc) then -- (길드 마크도 — S908)
						setTag(s, doc)
					end
					-- 놓아 둔 내 의자를 더는 갖고 있지 않으면 치운다(경매장에 팔았다 — S831)
					--  S832(S831의 검토에서 찾은 것): 의자는 계정의 것이고 놓은 열쇠는 캐릭터의 것이라, 같은 계정의 다른 캐릭터가 이 길드에 놓은 것도 같이 본다
					--   (그 전: A로 놓고 B로 꺼내 팔면 A로 다시 들어올 때까지 남았다) · 저장을 기다린 사이에 캐릭터를 바꿨으면 그 뒤의 일(명함 고치기)은 하지 않는다
					--   (그 전: s.hero가 없어 오류가 나면 guildChecking이 남아 이 사람의 길드 확인이 서버를 나갈 때까지 멈췄다)
					if hooks.chairCount then
						local lost = Sim.chairsLost(doc, s.player.UserId, function(chairId)
							return hooks.chairCount(s, chairId)
						end)
						for _, row in lost do -- { k = 놓은 열쇠, n = 그 의자의 번호 }(S842: 한 사람이 여러 개 — 가진 수보다 많이 놓인 것만 거둔다)
							local wrote, done, _, new = update("g_" .. id, function(old)
								return Sim.txChairOff(old, row.k, nil, now(), row.n)
							end)
							if wrote and done and new then
								remember(id, new)
								publish(id)
								ping(id)
								doc = Sim.clean(new) or doc
								m = doc.members[key] or m
							end
						end
					end
					if s.cid ~= cid or not s.hero or s.hero.guild ~= id then
						s.guildChecking = nil
						return
					end
					local card, seen = cardOf(s), now()
					if m.n ~= card.n or m.l ~= card.l or m.c ~= card.c or Sim.seenStale(m, seen) then -- (마지막 접속도 — 2026-12-01 밤 · SEEN_GAP초마다)
						local wrote, _, _, new = update("g_" .. id, function(old)
							return Sim.txCard(old, key, card, seen)
						end)
						if wrote then
							remember(id, new)
						end
					end
				end
			end
		end
		s.guildChecking = nil
	end)
end

-- 캐릭터를 지웠다(그 캐릭터의 저장된 길드 번호): 길드에서 뺀다 — 길드장이었으면 먼저 들어온 부길드장 · 길드원에게 넘기고, 혼자였으면 해체
function Guild.charDeleted(userId: number, cid: number, id: any)
	if typeof(id) ~= "string" then
		return
	end
	local key, at = Rank.charKey(userId, cid), os.time()
	local wrote, _, why, doc = update("g_" .. id, function(old)
		local d = Sim.clean(old)
		if not d or not d.members[key] then
			return nil, true, nil
		end
		if d.master == key and Sim.count(d) > 1 then
			local view = Sim.view(d, key, nil)
			for _, m in view.members do
				if m.key ~= key then
					local moved = Sim.txMaster(d, key, m.key, at)
					if moved then
						d = moved
					end
					break
				end
			end
		end
		return Sim.txLeave(d, key, at)
	end)
	if wrote then
		remember(id, doc)
		if why == "gone" and typeof(doc) == "table" then
			freeName(doc, at)
		end
		publish(id)
	end
end

-- 관리자가 길드장을 옮긴다(2026-12-06 S657 사용자: "길드닉 받고 길드장이 될 캐릭터의 닉네임을 받아야지" — 관리 창 「정지」 탭의 「길드장 옮기기」 · world.luau onAdmin "guildMaster"):
--  gname = 길드 이름 · nick = 길드장이 될 캐릭터의 닉네임 → 그 길드의 문서에서 그 닉네임의 길드원을 찾아 길드장으로(sim/guild.luau txAdminMaster — 지금의 길드장은 길드원) ·
--  저장소에 바로 쓰고 모든 서버에 알린다(그 길드 사람들의 창 · 이름표가 다시 읽는다 · 접속하지 않아도 된다). 그 길드의 길드원이 아니면 바꾸지 않는다.
--  nick이 비었으면 바꾸지 않고 지금 길드장 · 기록의 전 길드장만 알린다(잘못 옮긴 것을 되돌릴 때 — 길드 기록의 「만듦」 · 「길드장」 줄)
--  (그 전 S656: 닉네임 하나만 받아 그 캐릭터가 든 길드를 찾았다 — 엉뚱한 길드(리틀단)의 길드장이 바뀌었다)
--  → 됐는가, 관리 창에 보일 글
--  back = true(「되돌리기」): 닉네임 대신 길드 기록의 전 길드장에게 돌려주고, 지금 길드장은 길드장이 되기 전의 직위로(sim/guild.luau masterHistory — S656의 잘못 옮긴 것을 되돌린다)
function Guild.adminMaster(gname: any, nick: any, back: any): (boolean, string)
	local function trim(v: any): any
		return if typeof(v) == "string" then string.match(v, "^%s*(.-)%s*$") else v -- (앞뒤 빈칸은 무시)
	end
	gname, nick = trim(gname), trim(nick)
	local low = lowerName(gname)
	if not low or low == "" then
		return false, "길드 이름을 적어 주세요"
	end
	local ok, v = read("n_" .. low, true)
	if not ok then
		return false, "저장소를 읽지 못했다 — 다시 눌러 주세요"
	end
	local id = if typeof(v) == "table" and typeof(v.g) == "string" then v.g else nil
	local doc = nil
	if id then
		local got, d = fetch(id, true)
		if not got then
			return false, "저장소를 읽지 못했다 — 다시 눌러 주세요"
		end
		doc = d
	end
	if not doc then
		return false, ("「%s」 길드가 없다"):format(tostring(gname))
	end
	local cur = doc.members[doc.master]
	local curName = if cur then cur.n else "-"
	local prev, wasRole = Sim.masterHistory(doc)
	if back == true then
		if not prev then
			return false, ("「%s」 기록에 전 길드장이 없다"):format(doc.name)
		end
		nick = prev
	end
	local want = if typeof(nick) == "string" then Account.nameKey(nick) else ""
	if want == "" then
		return true, ("「%s」 지금 길드장 %s · 전 길드장(기록) %s"):format(doc.name, curName, prev or "없음")
	end
	local key = nil
	for k, m in doc.members do
		if Account.nameKey(m.n) == want then
			key = k
		end
	end
	if not key then
		return false, ("「%s」에 「%s」 길드원이 없다"):format(doc.name, tostring(nick))
	end
	local oldRole = if back == true then wasRole else "member"
	local wrote, done, why, new = update("g_" .. id, function(old)
		return Sim.txAdminMaster(old, key, os.time(), oldRole)
	end)
	if not wrote then
		return false, "저장소에 적지 못했다 — 다시 눌러 주세요"
	elseif not done then
		return false, if why == "already" then ("이미 「%s」의 길드장이다"):format(doc.name) elseif why == "notMember" then ("「%s」에 「%s」 길드원이 없다"):format(doc.name, tostring(nick)) else ("「%s」 길드가 없다"):format(tostring(gname))
	end
	remember(id, new)
	publish(id)
	ping(id)
	return true, ("「%s」 길드장 %s → %s(%s: %s)"):format(new.name, curName, new.members[key].n, curName, if oldRole == "officer" then "부길드장" else "길드원")
end

-- 그 캐릭터가 길드 하우스에 들어가도 되는가(world.luau가 방에 들일 때 다시 본다)
function Guild.houseOpen(id: string): boolean
	local ok, doc = fetch(id)
	return ok and doc ~= nil and doc.house ~= nil and doc.house ~= false
end

-- hooks = { sessions() 모든 세션 · byUser(번호) · fire · sendSelf · sendWho · saveNow · nearClerk(s) · filtered(글, 번호) → 물어봤는가, 깨끗한가 · clock() 초 ·
--           spent(s, 무엇, 값)(기록) · enterHouse(s, 길드 번호) · leaveHouse(s, 길드 번호) }
function Guild.start(h)
	hooks = h
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(msg)
				local d = msg and msg.Data
				if typeof(d) == "table" and typeof(d.u) == "number" then -- 가입 신청을 받았다 · 거절했다(2026-11-25): 그 사람이 이 서버에 있으면 다음 장에 확인
					local o = hooks.byUser(d.u)
					if o then
						o.gapplySeen = nil
					end
				end
				if typeof(d) == "table" and typeof(d.g) == "string" and not (sentAt[d.g] and os.clock() - sentAt[d.g] < 5) then
					cache[d.g] = nil -- 다른 서버가 고쳤다: 다음에 다시 읽는다
					for _, s in membersHere(d.g) do
						s.guildSeen = nil
						hooks.fire("GuildPing", s.player)
					end
				end
			end)
		end)
	end)
end

-- 길드 보스 · 랭킹 · 스킬 · 직급의 모듈(modules/guildWar.luau — 2026-11-24 저녁)이 쓰는 것: 장부를 읽고 쓰기 · 길드의 문서 · 열쇠 · 이 서버의 길드원 · 알림
Guild.markOf = Sim.markOf -- 길드 마크(길드 보스 · 랭킹의 줄이 읽는다 — S908)
Guild.raw = {
	read = read,
	update = update,
	fetch = fetch,
	keyOf = keyOf,
	membersHere = membersHere,
	ping = ping,
	note = note,
	hooks = function()
		return hooks
	end,
	-- (시험이 쓴다) 길드 찾기의 목록을 다음에 다시 읽게 한다 · 목록의 열쇠
	dirDrop = function()
		dir.list, dir.at = nil, -1e9
	end,
	dirKey = DIR_KEY,
}

-- (시험이 쓴다) 기억해 둔 것을 비운다
function Guild.reset()
	dir.list, dir.at = nil, -1e9
	table.clear(dirBusy)
	table.clear(cache)
	table.clear(asks)
	table.clear(mem)
	table.clear(Guild.houses)
end

return Guild
