-- Raid boss records as a balance gauge (2026-11-29) - the user:
--  "보스에서 찍히는 dps도 수집해야하고 우리가 밸런스패치할수있는 근거자료를 계속수집해야해 다른 상용rpg처럼"
--  What commercial games look at (looked up 11-29): DPS by class in the top content, compared inside a gear bracket (Warcraft Logs brackets · Archon uses the 95th percentile),
--   how much of a class's damage each skill makes (Maple's patch notes speak of 「핵심 스킬 간 점유율」), clear data of the content (Lost Ark: 「최상위 콘텐츠의 실전 데이터」).
--  So every weekly boss fight (sim/weekly.luau - normal · hard · practice) leaves:
--   (1) a row per character who stood in the room when the boss fell - spec + damage per second on the boss (sim/dpsLog.luau Dps.row) + party size · fight seconds · deaths · practice.
--       One document per week · boss · mode · class: rows = { [character] = that character's best row of the week } · sk = { [skill id] = damage on the boss, summed over every clear }
--       (damage of a skill = its own hits and what follows them (사출기 · 공명) - sim/room.luau Room:skillHit / sim/caster.luau set room.noteSkill; anything else = "etc")
--   (2) one run document per week · boss · mode: tries · clears · time-outs · given up (the room emptied during the fight) · practice clears · clear seconds (sum · fastest) ·
--       deaths in clears · party sizes of clears · characters per class in clears.
--  Fight seconds = from the first hit in the room (wk.hit0 - any person, boss or gimmick add) to the end. A multi-room boss (용암 거인) carries it to the next room (server World.toStage).
--  Not written (server world.luau World.bossLog): a fight with an admin damage multiplier or invincibility in the room (the whole fight - the clock is not real), guests, 0 damage.
--  Read by the admin window's 「보스 DPS」 tab (world.luau onAdmin "boss").
local Dps = require(script.Parent.dpsLog)

local Boss = {}
Boss.CAP = Dps.CAP -- rows kept per class per boss · mode · week
Boss.PER = 5 -- rows on one page of the admin table (the guild boss tab has 8: here the boss row takes 2 lines in Korean, 3 in English, and the view row 2 in English)
Boss.SKILLS = 24 -- skill sums kept per class document (the biggest)
Boss.MIN_SECS = 5 -- a fight shorter than this is not a record (an admin test kill · a broken clock)
Boss.PARTY = 4 -- party sizes counted (1 ~ 4)

function Boss.docName(week: number, boss: string, mode: string, class: string): string
	return ("bdps_%d_%s_%s_%s"):format(week, boss, mode, class)
end
function Boss.runName(week: number, boss: string, mode: string): string
	return ("brun_%d_%s_%s"):format(week, boss, mode)
end

-- seconds of the fight: first hit → now (0 = nobody hit)
function Boss.secs(wk): number
	if typeof(wk) ~= "table" or typeof(wk.t) ~= "number" or typeof(wk.hit0) ~= "number" then
		return 0
	end
	return math.max(0, wk.t - wk.hit0)
end

-- the row of one character in a cleared fight (nil = not a record). st = that character's wk.stats entry { dmg, deaths }
function Boss.row(h, power: number, awakened: boolean, st, secs: number, party: number, practice: boolean?, now: number): any
	if typeof(st) ~= "table" or typeof(st.dmg) ~= "number" or typeof(secs) ~= "number" or secs < Boss.MIN_SECS then
		return nil
	end
	local r = Dps.row(h, power, awakened, st.dmg / secs, now)
	if not r then
		return nil
	end
	r.n = math.clamp(math.floor(party), 1, Boss.PARTY)
	r.s = math.floor(secs)
	r.dt = math.max(0, math.floor(tonumber(st.deaths) or 0))
	r.p = if practice then 1 else nil
	return r
end

-- keep the biggest SKILLS entries of a skill map
local function trim(sk)
	local list = {}
	for id, d in sk do
		table.insert(list, { id, d })
	end
	if #list <= Boss.SKILLS then
		return sk
	end
	table.sort(list, function(a, b)
		if a[2] ~= b[2] then
			return a[2] > b[2]
		end
		return a[1] < b[1]
	end)
	local out = {}
	for i = 1, Boss.SKILLS do
		out[list[i][1]] = list[i][2]
	end
	return out
end

-- one class's document of a week · boss · mode: add the characters of one cleared fight (fn for UpdateAsync - nil = nothing to write).
--  list = { { key = character key, row = Boss.row (or nil), sk = { [skill id] = damage } } … }: the character's better row stays · the skill damage always adds
function Boss.put(old: any, list): any
	local had = if typeof(old) == "table" then old else {}
	local rows = if typeof(had.rows) == "table" then table.clone(had.rows) else {}
	local sk = if typeof(had.sk) == "table" then table.clone(had.sk) else {}
	local n = 0
	for _ in rows do
		n += 1
	end
	local changed = false
	for _, e in list do
		local row = e.row
		if typeof(row) == "table" and typeof(e.key) == "string" then
			local was = rows[e.key]
			if typeof(was) == "table" and (was.d or 0) >= row.d then
				-- (the better one stays)
			elseif was ~= nil or n < Boss.CAP then
				if was == nil then
					n += 1
				end
				rows[e.key] = row
				changed = true
			end
		end
		if typeof(e.sk) == "table" then
			for id, d in e.sk do
				if typeof(id) == "string" and typeof(d) == "number" and d > 0 then
					sk[id] = (if typeof(sk[id]) == "number" then sk[id] else 0) + math.floor(d)
					changed = true
				end
			end
		end
	end
	if not changed then
		return nil
	end
	return { rows = rows, sk = trim(sk) }
end

-- the skill shares of a class document: { { id, share (0 ~ 1) } … } biggest first · k at most (nil = all)
function Boss.shares(doc: any, k: number?): { any }
	local sk = if typeof(doc) == "table" and typeof(doc.sk) == "table" then doc.sk else {}
	local list, sum = {}, 0
	for id, d in sk do
		if typeof(id) == "string" and typeof(d) == "number" and d > 0 then
			table.insert(list, { id, d })
			sum += d
		end
	end
	table.sort(list, function(a, b)
		if a[2] ~= b[2] then
			return a[2] > b[2]
		end
		return a[1] < b[1]
	end)
	local out = {}
	for i, e in list do
		if k and i > k then
			break
		end
		table.insert(out, { e[1], e[2] / sum })
	end
	return out
end

-- the run document: add one ended fight (fn for UpdateAsync). ev = { kind = "clear" | "fail" | "quit", secs, deaths, classes = { class … } (the people at the clear), practice,
--  dp = { [cause] = deaths } (2026-11-29 — what knocked people down in that fight: the boss pattern's id · "gim:<kind>" a gimmick · "add:<kind>" a summoned add · "boss" the body) }
Boss.CAUSES = 24 -- causes kept per run document (the biggest)
function Boss.run(old: any, ev): any
	if typeof(ev) ~= "table" or (ev.kind ~= "clear" and ev.kind ~= "fail" and ev.kind ~= "quit") then
		return nil
	end
	local d = if typeof(old) == "table" then table.clone(old) else {}
	local function num(k)
		return if typeof(d[k]) == "number" then d[k] else 0
	end
	if typeof(ev.dp) == "table" and next(ev.dp) ~= nil then
		local dp = if typeof(d.dp) == "table" then table.clone(d.dp) else {}
		for cause, n in ev.dp do
			if typeof(cause) == "string" and #cause <= 40 and typeof(n) == "number" and n > 0 then
				dp[cause] = (if typeof(dp[cause]) == "number" then dp[cause] else 0) + math.floor(n)
			end
		end
		local list = {}
		for cause, n in dp do
			table.insert(list, { cause, n })
		end
		if #list > Boss.CAUSES then
			table.sort(list, function(a, b)
				return if a[2] ~= b[2] then a[2] > b[2] else a[1] < b[1]
			end)
			dp = {}
			for i = 1, Boss.CAUSES do
				dp[list[i][1]] = list[i][2]
			end
		end
		d.dp = dp
	end
	d.tr = num("tr") + 1
	if ev.kind == "clear" then
		local secs = math.max(0, math.floor(tonumber(ev.secs) or 0))
		d.cl = num("cl") + 1
		d.cs = num("cs") + secs
		d.best = if typeof(d.best) == "number" and d.best > 0 then math.min(d.best, secs) else secs
		d.dt = num("dt") + math.max(0, math.floor(tonumber(ev.deaths) or 0))
		if ev.practice then
			d.pr = num("pr") + 1
		end
		local np = if typeof(d.np) == "table" then table.clone(d.np) else {}
		local cc = if typeof(d.cc) == "table" then table.clone(d.cc) else {}
		local people = if typeof(ev.classes) == "table" then ev.classes else {}
		local size = tostring(math.clamp(#people, 1, Boss.PARTY))
		np[size] = (if typeof(np[size]) == "number" then np[size] else 0) + 1
		for _, c in people do
			if typeof(c) == "string" then
				cc[c] = (if typeof(cc[c]) == "number" then cc[c] else 0) + 1
			end
		end
		d.np, d.cc = np, cc
	elseif ev.kind == "fail" then
		d.fl = num("fl") + 1
	else
		d.gu = num("gu") + 1
	end
	return d
end

-- the run document as numbers for the admin table
function Boss.runView(doc: any): any
	local d = if typeof(doc) == "table" then doc else {}
	local function num(k)
		return if typeof(d[k]) == "number" then d[k] else 0
	end
	local cl = num("cl")
	local np = {}
	local people = 0
	for i = 1, Boss.PARTY do
		local n = if typeof(d.np) == "table" and typeof(d.np[tostring(i)]) == "number" then d.np[tostring(i)] else 0
		np[i] = n
		people += i * n
	end
	local cc = {}
	if typeof(d.cc) == "table" then
		for c, n in d.cc do
			if typeof(c) == "string" and typeof(n) == "number" then
				cc[c] = n
			end
		end
	end
	-- what knocked people down, most first ({ { cause, n } … })
	local dp = {}
	if typeof(d.dp) == "table" then
		for cause, n in d.dp do
			if typeof(cause) == "string" and typeof(n) == "number" and n > 0 then
				table.insert(dp, { cause, n })
			end
		end
		table.sort(dp, function(a, b)
			return if a[2] ~= b[2] then a[2] > b[2] else a[1] < b[1]
		end)
	end
	return {
		dp = dp,
		tries = num("tr"),
		clears = cl,
		fails = num("fl"),
		quits = num("gu"),
		practice = num("pr"),
		rate = if num("tr") > 0 then cl / num("tr") else 0,
		avg = if cl > 0 then math.floor(num("cs") / cl) else 0,
		best = num("best"),
		deaths = if cl > 0 then num("dt") / cl else 0,
		party = if cl > 0 then people / cl else 0,
		np = np,
		cc = cc,
	}
end

-- (2026-12-04 S614 - all weeks, not only this week and last: see sim/dpsLog.luau Dps.FIRST) the first week with raid records (S547 started on 2026-11-29)
Boss.FIRST = 2969
-- several weeks of one class document merged: rows of each week stay their own (key@week) · the skill damage adds up
function Boss.mergeDocs(list): any
	local merged = Dps.merge(list)
	local sk = {}
	for _, e in list do
		local d = if typeof(e) == "table" then e.doc else nil
		if typeof(d) == "table" and typeof(d.sk) == "table" then
			for id, n in d.sk do
				if typeof(id) == "string" and typeof(n) == "number" and n > 0 then
					sk[id] = (sk[id] or 0) + n
				end
			end
		end
	end
	merged.sk = trim(sk)
	return merged
end
-- several weeks of the run document merged (counts and sums add · the fastest clear is the smallest · deaths per pattern add, biggest Boss.CAUSES kept)
function Boss.mergeRuns(docs: { any }): any
	local out = {}
	local function add(k, v)
		if typeof(v) == "number" then
			out[k] = (out[k] or 0) + v
		end
	end
	local np, cc, dp = {}, {}, {}
	for _, d in docs do
		if typeof(d) == "table" then
			for _, k in { "tr", "cl", "cs", "dt", "pr", "fl", "gu" } do
				add(k, d[k])
			end
			if typeof(d.best) == "number" and d.best > 0 then
				out.best = if typeof(out.best) == "number" then math.min(out.best, d.best) else d.best
			end
			for _, pair in { { np, d.np }, { cc, d.cc }, { dp, d.dp } } do
				local into, from = pair[1], pair[2]
				if typeof(from) == "table" then
					for k, v in from do
						if typeof(k) == "string" and typeof(v) == "number" then
							into[k] = (into[k] or 0) + v
						end
					end
				end
			end
		end
	end
	local list = {}
	for cause, n in dp do
		table.insert(list, { cause, n })
	end
	table.sort(list, function(a, b)
		return if a[2] ~= b[2] then a[2] > b[2] else a[1] < b[1]
	end)
	local keep = {}
	for i = 1, math.min(#list, Boss.CAUSES) do
		keep[list[i][1]] = list[i][2]
	end
	out.np, out.cc, out.dp = np, cc, keep
	return out
end

-- seconds → 「m:ss」
function Boss.clock(secs: number): string
	local s = math.max(0, math.floor(tonumber(secs) or 0))
	return ("%d:%02d"):format(s // 60, s % 60)
end

return Boss
