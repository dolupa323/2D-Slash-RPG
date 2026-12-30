-- 길드 보스 · 길드 랭킹 · 길드 스킬 · 길드 직급의 서버(공방 js/lune/design/guildwar.js · 셈 shared/lune/sim/guildWar.luau — 2026-11-24 저녁).
--  사용자: "길드원들이 각각 한번씩 들어가서 최고기록 dps 를 갱신할수 있고, 그 종합점수가 길드랭킹으로 들어가서 길드랭킹 게시판이 또 생겨서 … 매주 목요일마다 … 길드스킬이 생기고,
--   그 길드스킬을 길드원들은 버프스킬로 사용할수있어 … 길드 마스터는 길드 ui 에서 여러가지 직급을 만들수 있어야해 … 이 길드랭킹은 달의계승자 모든 존재하는 길드를 모두 포함한 랭킹"
--  저장: 길드의 곁 문서 x_<길드 번호>(길드의 장부 LuneGuild_v1 — 길드의 문서 g_<번호>와 따로) · 길드 랭킹 = 주마다의 순위판(store.luau의 guildRankSet / guildRankTop).
--  포인트: 주가 바뀐 뒤 그 길드의 곁 문서를 처음 볼 때 지난주의 순위판에서 그 길드의 순위를 읽어 적는다(지난주의 판은 더 바뀌지 않아 어느 서버가 해도 같은 값이다).
local lune = game:GetService("ReplicatedStorage").shared.lune
local GW = require(lune.sim.guildWar)
local Format = require(lune.ui.format)
local Store = require(script.Parent.store)
local Guild = require(script.Parent.guild)

local D, W = GW.DATA, GW.WORDS
local CACHE = 20 -- 곁 문서를 다시 읽지 않는 시간(초)
local War = {}
War.clock = os.time -- (the automatic tests replace it)
local hooks = nil -- { inTown(s) · enterBoss(s) · giveBuff(s, 버프, 세기, 초) · filtered(글, 번호) → 물어봤는가, 깨끗한가 · sendSelf(s) }
local cache = {} -- [길드 번호] = { x = 곁 문서, at }
local boards = {} -- [주] = { at, rows = { { key, score } … } }
local memRank = {} -- [주] = { [길드 번호] = 점수 }(저장소 함수가 없을 때 — 시험)
War.memRank = memRank

local function xkey(gid: string): string
	return "x_" .. gid
end
local function weekNow(): number
	return GW.weekOf(War.clock())
end

-- 길드의 곁 문서 → 읽었는가, 문서(없으면 새 판)
local function fetchX(gid: string, fresh: boolean?): (boolean, any)
	local c = cache[gid]
	if c and not fresh and os.clock() - c.at < CACHE then
		return true, c.x
	end
	local ok, v = Guild.raw.read(xkey(gid), fresh)
	if not ok then
		return false, nil
	end
	local x = GW.clean(v)
	cache[gid] = { x = x, at = os.clock() }
	return true, x
end
-- 곁 문서를 고친다: fn(옛 것) → 새 문서 | nil, 됐는가, 덤 → 됐는가, 덤, 문서
local function change(gid: string, fn): (boolean, any, any)
	local ok, done, extra, doc = Guild.raw.update(xkey(gid), fn)
	if not ok then
		return false, "fail", nil
	end
	if doc ~= nil then
		cache[gid] = { x = GW.clean(doc), at = os.clock() }
	end
	return done == true, extra, cache[gid] and cache[gid].x
end

-- 그 주의 순위판(위에서 n개) — 지난주의 것은 한 번 읽으면 그대로 · 이번 주의 것은 refresh초마다
local function boardOf(week: number, n: number)
	local b = boards[week]
	local past = week < weekNow()
	-- (2026-12-31 S922: 비석 · 석상이 10줄만 읽어 둔 판을 「충분하다」고 보아 11 ~ 20위 길드가 0포인트를 받고 찍어 둔 길드 스킬까지 깎였다 → 물은 줄 수(b.n)로 본다 ·
	--  지난주의 판은 그 주가 끝난 뒤에 읽은 것(b.past)만 그대로 쓴다)
	if b and (if past then b.past else os.clock() - b.at < D.rank.refresh) and (b.n >= n or #b.rows < b.n) then
		return b.rows
	end
	local read, rows = true, {}
	if Store.guildRankTop then
		read, rows = Store.guildRankTop(week, n)
	else
		for gid, score in memRank[week] or {} do
			table.insert(rows, { key = gid, score = score })
		end
		table.sort(rows, function(a, c)
			if a.score ~= c.score then
				return a.score > c.score
			end
			return a.key < c.key
		end)
		while #rows > n do
			table.remove(rows)
		end
	end
	if not read then
		return b and b.rows or nil -- (못 읽었다: 있던 것 — 없으면 nil = 다음에 다시)
	end
	boards[week] = { at = os.clock(), rows = rows, n = n, past = past }
	return rows
end
local function rankSet(week: number, gid: string, score: number)
	if Store.guildRankSet then
		Store.guildRankSet(week, gid, score)
	else
		memRank[week] = memRank[week] or {}
		memRank[week][gid] = score
	end
	local b = boards[week]
	if b then
		b.at = -1e9 -- (다음에 다시 읽는다)
	end
end

local rechecked: { [string]: boolean } = {} -- 순위 0을 한 번 더 본 「길드:주」
-- 포인트가 이번 주의 것이 아니면 지난주의 순위로 정한다(순위판을 못 읽었으면 그대로 두고 다음에)
local function settle(gid: string, x)
	local week = weekNow()
	-- (순위 0으로 정해진 길드는 이 서버에서 한 번 더 본다 — 위의 잘못으로 0포인트가 된 길드를 되돌린다: 2026-12-31 S922)
	local again = x.sp.wk == week and x.sp.rank == 0 and not rechecked[gid .. ":" .. week]
	if x.sp.wk == week and not again then
		return x
	end
	local need = math.ceil(D.rank.first / D.rank.step) + 1 -- (이 순위 아래는 0포인트라 읽지 않아도 된다)
	local rows = boardOf(week - 1, need)
	if not rows then
		return x
	end
	local rank = 0
	for i, r in rows do
		if r.key == gid and r.score > 0 then
			rank = i
			break
		end
	end
	if again then
		rechecked[gid .. ":" .. week] = true
		if rank == 0 or GW.points(rank) <= 0 then
			return x -- (정말 순위가 없었다)
		end
	end
	local ok, _, doc = change(gid, function(old)
		return GW.txSettle(old, week, rank, again)
	end)
	return if ok and doc then doc else (cache[gid] and cache[gid].x) or x
end

-- 그 캐릭터의 길드 · 문서 · 곁 문서 → gid, doc, x, key (없으면 nil)
local function mine(s, fresh: boolean?)
	local gid = s.hero and s.hero.guild
	if not gid or not s.cid then
		return nil
	end
	local ok, doc = Guild.raw.fetch(gid, fresh)
	if not ok or not doc then
		return nil
	end
	local key = Guild.raw.keyOf(s)
	if not doc.members[key] then
		return nil
	end
	local okX, x = fetchX(gid, fresh)
	if not okX then
		return nil
	end
	x = settle(gid, x)
	return gid, doc, x, key
end

function War.view(s, fresh: boolean?)
	local gid, doc, x, key = mine(s, fresh)
	if not gid then
		return nil
	end
	local week = weekNow()
	local copy = GW.clean(x)
	GW.roll(copy, week) -- (보여 주기만 — 주가 바뀐 것은 다음에 쓸 때 적힌다)
	local v = GW.view(copy, doc, key, week, War.clock())
	v.blocked = War.otherGuild(s, gid, week) -- (이번 주에 다른 길드의 기록을 냈다 — 2026-12-04 S614: 그때만 입장이 꺼진다)
	return v
end

-- 길드 랭킹의 판(이번 주 · 위에서 show개): { rows = { { r, name, score, pts(다음 주에 받을 포인트), mine } … }, my = 내 길드의 순위(판 밖이면 nil) }
function War.board(s, last: boolean?)
	local week = weekNow() - (if last then 1 else 0)
	local rows = boardOf(week, D.rank.show) or {}
	local out = {}
	local gid = s.hero and s.hero.guild
	for i, r in rows do
		if r.score > 0 then
			local ok, doc = Guild.raw.fetch(r.key)
			if ok and doc then
				-- 순위 = 판의 줄 번호 i(포인트를 줄 때의 settle과 같은 셈 — 2026-12-11 S722). 전에는 읽지 못한 줄(해체된 길드 · 잠깐 읽기 실패)을 빼고 다시 매겨,
				--  지난주 2위 길드가 해체되면 3위 길드의 판에 「2위 · 38」이 떴는데 실제로는 3위로 36포인트를 받았다
				table.insert(out, { r = i, name = doc.name, mark = Guild.markOf(doc) or false, score = r.score, pts = GW.points(i), mine = r.key == gid })
			end
		end
		if i % 8 == 0 then
			task.wait() -- (문서를 여러 개 읽는다 — 한 번에 몰지 않는다)
		end
	end
	return { week = week, rows = out, last = last == true }
end

local function reply(s, ok: boolean, why: string?, fresh: boolean?)
	return { ok = ok, why = why, war = War.view(s, fresh) }
end
local function managed(x, doc, key): boolean
	local m = doc.members[key]
	return m ~= nil and GW.canManage(x, m.r, key)
end
local function keysOf(doc)
	local keys = {}
	for k in doc.members do
		keys[k] = true
	end
	return keys
end
-- 글(직급의 이름)이 깨끗한가
local function cleanText(s, text: string): boolean
	if hooks and hooks.filtered then
		local asked, clean = hooks.filtered(text, s.player.UserId)
		if asked and not clean then
			return false
		end
	end
	return true
end

-- 이번 주에 다른 길드의 기록을 냈는가(gbw = 이 캐릭터가 들어간 주 · gbg = 그때의 길드 — 2026-11-24 저녁 "길드를 옮겨도 한 주에 한 번"의 남은 뜻:
--  한 사람의 힘이 한 주에 두 길드의 점수가 되지 않게). gbg가 없는 옛 저장(S614 전에 들어갔다) = 지금의 길드로 본다 [제가 정한 것 — 막는 쪽보다 들여보내는 쪽]
function War.otherGuild(s, gid: string, week: number): boolean
	local h = s.hero
	return h ~= nil and h.gbw == week and h.gbg ~= nil and h.gbg ~= gid
end

local ACTIONS = {}
-- 보스의 방에 들어간다(마을에서 — 2026-12-04 S614: 몇 번이든 · 이번 주의 가장 높은 기록이 남는다. 막는 것은 이번 주에 다른 길드의 기록을 낸 캐릭터뿐)
function ACTIONS.enter(s)
	local gid, _, _, key = mine(s, true)
	if not gid then
		return false, W.off
	elseif not hooks.inTown(s) then
		return false, W.enterTown
	end
	local week = weekNow()
	if War.otherGuild(s, gid, week) then
		return false, W.enterDone
	end
	local ok, why = change(gid, function(old)
		return GW.txEnter(old, key, s.name or "", week, War.clock())
	end)
	if not ok then
		return false, if why == "done" then W.enterDone else W.fail
	end
	s.gbRun = { gid = gid, key = key, week = week }
	s.hero.gbw = week
	s.hero.gbg = gid
	s.dirty = true
	hooks.enterBoss(s)
	Guild.raw.ping(gid)
	return true, W.entered
end
-- 스킬을 찍는다 · 뺀다(길드장 · 관리 직급)
function ACTIONS.skill(s, id, delta)
	local gid, doc, x, key = mine(s, true)
	if not gid then
		return false, W.off
	elseif not managed(x, doc, key) then
		return false, W.noManage
	end
	local week = weekNow()
	local ok, why = change(gid, function(old)
		return GW.txSkill(old, id, delta, week)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (W[why] or W.fail)
end
-- 길드 스킬을 쓴다(스킬 사용 권한의 직급): 찍힌 스킬마다 버프
function ACTIONS.use(s)
	local gid, doc, x, key = mine(s)
	if not gid then
		return false, W.off
	elseif not GW.canSkill(x, doc.members[key].r, key) then
		return false, W.useNo
	end
	local power = GW.power(x, weekNow())
	local any = false
	for _, q in D.skills do
		local p = power[q.id]
		if p.lv > 0 then
			hooks.giveBuff(s, q.buff, p.lv / q.max, D.buff.dur)
			any = true
		end
	end
	if not any then
		return false, W.useZero
	end
	return true, W.used
end
-- 직급(길드장만 고친다)
local function master(s)
	local gid, doc, x, key = mine(s, true)
	if not gid then
		return nil, W.off
	elseif doc.master ~= key then
		return nil, W.gradeMaster
	end
	return gid, doc, x, key
end
function ACTIONS.gradeAdd(s, name)
	local gid, why = master(s)
	if not gid then
		return false, why
	end
	local clean = GW.cleanName(name)
	if not clean or not cleanText(s, clean) then
		return false, W.gradeBad
	end
	local ok, bad = change(gid, function(old)
		return GW.txGradeAdd(old, clean)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (if bad == "gradeFull" then Format.fill(W.gradeFull, { n = D.grades.max }) else W[bad] or W.fail)
end
function ACTIONS.gradeName(s, id, name)
	local gid, why = master(s)
	if not gid then
		return false, why
	end
	local clean = GW.cleanName(name)
	if not clean or not cleanText(s, clean) then
		return false, W.gradeBad
	end
	local ok, bad = change(gid, function(old)
		return GW.txGradeName(old, id, clean)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (W[bad] or W.fail)
end
function ACTIONS.gradePerm(s, id, perm)
	local gid, why = master(s)
	if not gid then
		return false, why
	end
	local ok, bad = change(gid, function(old)
		return GW.txGradePerm(old, id, perm)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (W[bad] or W.fail)
end
function ACTIONS.gradeDel(s, id)
	local gid, doc = master(s)
	if not gid then
		return false, doc
	end
	local keys = keysOf(doc)
	local ok, bad = change(gid, function(old)
		return GW.txGradeDel(old, id, keys)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (W[bad] or W.fail)
end
-- 길드원에게 직급을 준다(길드장 · 관리 직급 — 길드원 자리의 사람에게만)
function ACTIONS.assign(s, target, id)
	local gid, doc, x, key = mine(s, true)
	if not gid then
		return false, W.off
	elseif not managed(x, doc, key) then
		return false, W.assignNo
	end
	local m = if typeof(target) == "string" then doc.members[target] else nil
	if not m or m.r ~= "member" then
		return false, W.assignNo
	end
	local keys = keysOf(doc)
	local ok, bad = change(gid, function(old)
		return GW.txAssign(old, target, id, keys)
	end)
	if ok then
		Guild.raw.ping(gid)
	end
	return ok, if ok then nil else (W[bad] or W.fail)
end

-- 마을의 랭킹판(명예의 전당의 「길드의 비석」 — 2026-11-24 밤 · 사용자: "플레이 타임 랭킹이랑, 길드랭킹 … 그 마을에 랭킹보여주는곳에서 랭킹판으로 보여야한다는거야"):
--  이번 주의 길드 순위 위에서 n개 { name = 길드 이름, value = 점수의 글, score = 점수 }. 이번 주에 아직 기록한 길드가 없으면(목요일에 막 바뀐 뒤) 지난주의 순위를 보여 준다 — 제가 정한 것
function War.rankRows(n: number)
	local week = weekNow()
	local function rowsOf(wk: number)
		local out = {}
		for i, r in boardOf(wk, n) or {} do
			if r.score > 0 then
				local ok, doc = Guild.raw.fetch(r.key)
				if ok and doc and typeof(doc.name) == "string" and doc.name ~= "" then
					table.insert(out, { name = doc.name, mark = Guild.markOf(doc) or false, class = false, value = Format.comma(r.score), score = r.score })
				end
			end
			if i % 8 == 0 then
				task.wait()
			end
		end
		return out
	end
	local rows = rowsOf(week)
	if #rows == 0 then
		rows = rowsOf(week - 1)
	end
	return rows
end

-- 화면의 요청(packets의 GuildWar): action, a, b → { ok, why, war = 판, board? }
function War.onRemote(s, action: any, a: any, b: any)
	if not hooks or not s or not s.hero or not s.cid or not s.hero.alive then
		return nil
	end
	if action == "view" then
		return reply(s, true, nil, a == true)
	elseif action == "rank" then
		if s.gwWork then
			return nil
		end
		s.gwWork = true
		local ran, board = pcall(War.board, s, a == "last")
		s.gwWork = nil
		return { ok = ran, board = if ran then board else nil, war = War.view(s) }
	end
	local fn = if typeof(action) == "string" then ACTIONS[action] else nil
	if not fn then
		return nil
	end
	if s.gwWork or s.guildBusy or s.guildWork then
		return reply(s, false, W.busy)
	end
	s.gwWork = true
	local ran, ok, why = pcall(fn, s, a, b)
	s.gwWork = nil
	if not ran then
		warn("[lune] 길드 보스 " .. tostring(action) .. ": " .. tostring(ok))
		return reply(s, false, W.fail)
	end
	return reply(s, ok == true, why, ok == true)
end

-- 측정이 끝났다(world.luau가 부른다): total = time초 동안 준 피해의 합 → 기록(초당 피해)을 적고 길드의 점수를 순위판에 올린다 → 기록
function War.finish(s, total: number): number
	local run = s.gbRun
	s.gbRun = nil
	if not run then
		return 0
	end
	local dps = math.max(0, math.floor(total / D.boss.time))
	local ok, sum, x = change(run.gid, function(old)
		return GW.txScore(old, run.key, dps, run.week, War.clock())
	end)
	if ok and typeof(sum) == "number" then
		rankSet(run.week, run.gid, sum)
	end
	pcall(Guild.raw.ping, run.gid)
	-- 이번 주의 가장 높은 기록(2026-12-04 S614 — 몇 번이든 들어간다): 이번 판이 그보다 낮으면 「그대로 남는다」고 알린다
	local best = dps
	if ok and typeof(x) == "table" then
		local _, mineD = GW.mine(x, run.key, run.week)
		best = math.max(dps, mineD)
	end
	-- (0시를 넘겨 주가 바뀐 판은 적히지 않는다 — 「올렸다」고 하지 않는다: 2026-12-31 S922)
	local why = if not ok then W.fail elseif best > dps then Format.fill(W.runEndKeep or W.runEndSub, { n = Format.comma(dps), m = Format.comma(best) }) else Format.fill(W.runEndSub, { n = Format.comma(dps) })
	-- 끝났다는 알림: 화면 위의 큰 알림으로(ItemDone의 action "gboss" — 화면 boot.luau가 Guide.banner로 띄운다 · 2026-11-24 밤)
	pcall(function()
		Guild.raw.hooks().fire("ItemDone", s.player, { action = "gboss", ok = ok == true, why = why })
	end) -- (the player may have left · the number with commas, not 만 · 억: the server always writes Korean and an English screen cannot translate those units)
	return dps
end

-- 길드 찾기의 줄 · 찾은 길드의 카드에 적는 길드 보스 순위(2026-11-30 — 디스코드 「길드 추천」의 의견: "길드도 검색했을때 길드원 수나 보스전 랭킹 순위같은거 뜨면"):
--  [길드 번호] = 순위 — 이번 주의 판에서 점수가 있는 길드의 차례(아직 기록한 길드가 없으면 지난주의 판 · 위 War.rankRows와 같은 규칙). 판은 boardOf가 refresh초 기억한다(따로 읽지 않는다)
function War.rankMap()
	local function of(week: number)
		local out, n = {}, 0
		for _, r in boardOf(week, D.rank.show) or {} do
			if r.score > 0 then
				n += 1
				out[r.key] = n
			end
		end
		return out, n
	end
	local map, n = of(weekNow())
	if n == 0 then
		map = of(weekNow() - 1)
	end
	return map
end
Guild.rankMap = War.rankMap -- (modules/guild.luau가 부른다 — 그쪽은 이 모듈을 부르지 못한다: 서로 물린다)

function War.start(h)
	hooks = h
end

-- (시험이 쓴다) 기억해 둔 것을 비운다
function War.reset()
	table.clear(cache)
	table.clear(boards)
	table.clear(memRank)
end

return War
