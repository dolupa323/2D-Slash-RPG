-- More balance evidence (2026-11-29) - the user: "밸런스 근거 수집좋다" (to my list of what commercial games look at and we did not collect yet):
--  (1) act = characters that played this week, per class x level band (the census counts every character ever made - this is who is actually playing)
--      counted once per character per week (h.actWk - saved) at the level it had when first seen that week
--  (2) lvt = how long one level takes, per class x level: the play seconds from reaching a level to reaching the next one (h.lvAt · h.lvL - saved;
--      only single level-ups that were watched from start to end - a character's first level-up after this build only starts the clock)
--  (3) deaths per boss pattern - kept in the raid boss run document (sim/bossLog.luau dp · sim/weekly.luau Weekly.noteDeath)
--  World documents per week (Thursday 00:00 KST): act_<week> = { [class] = { [band] = n } } · lvt_<week> = { [class] = { [level] = { n, s } } }.
--  The server adds into a buffer and writes it once a minute (server world.luau World.statFlush). Read by the admin window's 「DPS」 tab (views 「인구」 · 「레벨 시간」).
--  Not counted: admins, guests, bots (the analytics module does not watch them; pushRank skips admins).
local Stat = {}
-- level bands (the job advancements are Lv.30 · 60 · 100; 150 = the old cap) - MY choice
Stat.BANDS = { { 1, 29 }, { 30, 59 }, { 60, 99 }, { 100, 149 }, { 150, 179 }, { 180, 200 } }
Stat.FEW = 10 -- fewer level-ups than this in a cell = shown dim (too few to trust)

function Stat.band(level: number): number
	local lv = math.floor(tonumber(level) or 1)
	for i, b in Stat.BANDS do
		if lv <= b[2] then
			return i
		end
	end
	return #Stat.BANDS
end
function Stat.actName(week: number): string
	return ("act_%d"):format(week)
end
function Stat.lvtName(week: number): string
	return ("lvt_%d"):format(week)
end
-- cur (2026-12-14 S760 - the official site's 「직업별 인원」 asked for it: act stays at the level a character had when first seen that week,
--  so the table never moved when people levelled up): the characters that played this week, at their CURRENT level band.
--  cur_<week> = { since = os.time() when the document was first written, [class] = { [band] = n } } - a character is +1 in its band when first seen
--  that week (h.curWk · h.curB - saved) and moves (-1 old band · +1 new band) when pushRank sees it in another band. Same people not counted as act.
function Stat.curName(week: number): string
	return ("cur_%d"):format(week)
end

local function num(v): number
	return if typeof(v) == "number" and v == v and v >= 0 and v < 1e12 then v else 0
end

-- act: add a buffer { [class] = { [band] = n } } into the document (fn for UpdateAsync - nil = nothing to add)
function Stat.addAct(old: any, adds): any
	local d = if typeof(old) == "table" then table.clone(old) else {}
	local any = false
	for class, bands in adds do
		if typeof(class) == "string" and typeof(bands) == "table" then
			local row = if typeof(d[class]) == "table" then table.clone(d[class]) else {}
			for band, n in bands do
				local k = tostring(band)
				if num(n) > 0 then
					row[k] = num(row[k]) + math.floor(n)
					any = true
				end
			end
			d[class] = row
		end
	end
	return if any then d else nil
end

-- cur: add a buffer { [class] = { [band] = +n or -n } } (moves can be negative - never below 0) · since = when the document was first written
function Stat.addCur(old: any, adds, now: number): any
	local d = if typeof(old) == "table" then table.clone(old) else {}
	if typeof(d.since) ~= "number" then
		d.since = math.floor(now)
	end
	local any = false
	for class, bands in adds do
		if typeof(class) == "string" and class ~= "since" and typeof(bands) == "table" then
			local row = if typeof(d[class]) == "table" then table.clone(d[class]) else {}
			for band, n in bands do
				local k = tostring(band)
				if typeof(n) == "number" and n == n and n ~= 0 and math.abs(n) < 1e9 then
					row[k] = math.max(0, num(row[k]) + math.floor(n))
					any = true
				end
			end
			d[class] = row
		end
	end
	return if any then d else nil
end

-- lvt: add a buffer { [class] = { [level] = { n, s } } }
function Stat.addLvt(old: any, adds): any
	local d = if typeof(old) == "table" then table.clone(old) else {}
	local any = false
	for class, levels in adds do
		if typeof(class) == "string" and typeof(levels) == "table" then
			local row = if typeof(d[class]) == "table" then table.clone(d[class]) else {}
			for lv, e in levels do
				local k = tostring(lv)
				if typeof(e) == "table" and num(e[1]) > 0 then
					local was = if typeof(row[k]) == "table" then row[k] else { 0, 0 }
					row[k] = { num(was[1]) + math.floor(e[1]), num(was[2]) + math.floor(num(e[2])) }
					any = true
				end
			end
			d[class] = row
		end
	end
	return if any then d else nil
end

-- (2026-12-04 S614 - any week or all weeks: see sim/dpsLog.luau Dps.FIRST) the first week with these records (S549 started on 2026-11-29)
Stat.FIRST = 2969
-- several weeks merged (characters per band add up = character-weeks · level-ups and their seconds add up): view = "act" | "lvt"
function Stat.merge(view: string, docs: { any }): any
	local acc = {}
	for _, d in docs do
		if typeof(d) == "table" then
			local new = if view == "lvt" then Stat.addLvt(acc, d) else Stat.addAct(acc, d)
			if new then
				acc = new
			end
		end
	end
	return acc
end

-- the buffer side: one more active character / one more level-up
function Stat.bufAct(buf, class: string, level: number)
	buf[class] = buf[class] or {}
	local b = Stat.band(level)
	buf[class][b] = (buf[class][b] or 0) + 1
end
-- cur: +d in that band (d = 1 · -1)
function Stat.bufCur(buf, class: string, band: number, d: number)
	buf[class] = buf[class] or {}
	buf[class][band] = (buf[class][band] or 0) + d
end
function Stat.bufLvt(buf, class: string, level: number, secs: number)
	buf[class] = buf[class] or {}
	local e = buf[class][level] or { 0, 0 }
	e[1] += 1
	e[2] += math.max(0, math.floor(secs))
	buf[class][level] = e
end
function Stat.empty(buf): boolean
	return next(buf) == nil
end

-- the views for the admin table: classes = the class order · returns { [class] = { cells = { … per band }, total = … } }
--  act: cells = characters per band · total
--  lvt: cells = { min = average minutes per level (nil = none), n = level-ups } · total = the same over every band
function Stat.actView(doc: any, classes: { string }): any
	local out = {}
	for _, c in classes do
		local row = if typeof(doc) == "table" and typeof(doc[c]) == "table" then doc[c] else {}
		local cells, total = {}, 0
		for i = 1, #Stat.BANDS do
			local n = math.floor(num(row[tostring(i)]))
			cells[i] = n
			total += n
		end
		out[c] = { cells = cells, total = total }
	end
	return out
end
function Stat.lvtView(doc: any, classes: { string }): any
	local out = {}
	for _, c in classes do
		local row = if typeof(doc) == "table" and typeof(doc[c]) == "table" then doc[c] else {}
		local n, s = table.create(#Stat.BANDS, 0), table.create(#Stat.BANDS, 0)
		for k, e in row do
			local lv = tonumber(k)
			if lv and typeof(e) == "table" then
				local b = Stat.band(lv)
				n[b] += num(e[1])
				s[b] += num(e[2])
			end
		end
		local cells, tn, ts = {}, 0, 0
		for i = 1, #Stat.BANDS do
			cells[i] = { n = n[i], min = if n[i] > 0 then s[i] / n[i] / 60 else nil }
			tn += n[i]
			ts += s[i]
		end
		out[c] = { cells = cells, total = { n = tn, min = if tn > 0 then ts / tn / 60 else nil } }
	end
	return out
end

-- a level-up seen by the server (from → to): what to record (level, seconds) or nil, and the new clock (lvL, lvAt)
--  only a single level-up whose start this character's clock saw (lvL == from) is recorded
function Stat.levelUp(lvL: any, lvAt: any, played: number, from: number, to: number): (number?, number?, number, number)
	local at = math.floor(played)
	if to == from + 1 and lvL == from and typeof(lvAt) == "number" and at > lvAt then
		return from, at - lvAt, to, at
	end
	return nil, nil, to, at
end

-- minutes as the table shows them: under 100 with one decimal, else whole
function Stat.minText(m: number?): string
	if not m then
		return "-"
	end
	return if m < 100 then ("%.1f"):format(m) else tostring(math.floor(m + 0.5))
end

return Stat
