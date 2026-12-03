-- Guild boss records as a balance gauge (2026-11-25) - the user:
--  "이제 최선의 dps 를 계속 길드보스 허수아비로 치잖아 이걸 다 수집해서 이게 약간 밸런스지표로 삼으면되는거야 이론상 최대 dps 를 유저가 계속 뽑아주는거라서
--   어떤 스펙에서 어느정도 dps 가 나오는지 정확하게 파악할수있는거지"
--  Every finished guild boss run (60 s on the guardian tree - as many runs as wanted since S614 2026-12-04, the week's best stays) writes one row: who it was by spec, and the damage per second.
--   row = { c class · lv level · pw power (Hero.power) · ws weapon stars · as armor stars summed · aw 1 = awakening learned · d damage per second · t when (os.time) }
--  Kept per week (Thursday 00:00 KST - the guild week) and per class, one row per character = that character's best of the week
--   (server store.luau Store.dpsAdd · world.luau World.dpsLog). Read by the admin window's "DPS" tab (world.luau onAdmin "dps").
--  Not written: admins with a damage multiplier or invincibility on, guests, a run of 0.
--  What a row does NOT hold (so two equal specs can differ): party / guild buffs and coupons that were on, and how well the player pressed.
local Dps = {}
Dps.CAP = 3000 -- rows kept per class per week (a row is about 90 bytes - far under the 4 MB of one key)
Dps.PER = 8 -- rows on one page of the admin table
Dps.ARMOR = { "hat", "suit", "glove", "shoes" } -- (items.generated GEAR without the weapon - test 208 compares)

-- the row of a finished run (nil = not a record: no damage)
function Dps.row(h, power: number, awakened: boolean, dps: number, now: number): any
	if typeof(dps) ~= "number" or dps < 1 then
		return nil
	end
	local stars = 0
	for _, slot in Dps.ARMOR do
		local it = h.equip and h.equip[slot]
		stars += (it and it.star) or 0
	end
	local weapon = h.equip and h.equip.weapon
	return { c = h.class, lv = h.level, pw = math.floor(power), ws = (weapon and weapon.star) or 0, as = stars, aw = if awakened then 1 else 0, d = math.floor(dps), t = now }
end

-- one class's document of a week: add the row (the character's better one stays). fn for UpdateAsync - nil = nothing to write
function Dps.put(old: any, key: string, row: any): any
	local rows = if typeof(old) == "table" and typeof(old.rows) == "table" then old.rows else {}
	local had = rows[key]
	if typeof(had) == "table" and (had.d or 0) >= row.d then
		return nil
	end
	local n = 0
	for _ in rows do
		n += 1
	end
	if not had and n >= Dps.CAP then
		return nil
	end
	local new = table.clone(rows)
	new[key] = row
	return { rows = new }
end

local function clean(doc: any): { any }
	local list = {}
	if typeof(doc) == "table" and typeof(doc.rows) == "table" then
		for _, r in doc.rows do
			if typeof(r) == "table" and typeof(r.d) == "number" and typeof(r.pw) == "number" then
				table.insert(list, r)
			end
		end
	end
	return list
end

-- (2026-12-04 S614 - the user: "보스 dps 무슨 지난주랑 이번주밖에 못봐? 이거 수집해야하는 데이터라고 계속 모아야 밸런스패치를하지"):
--  every week's documents are kept in the store (nothing deletes them) - the admin tabs only ever asked for this week and last week.
--  Now they ask for any week back to the first one, or all weeks merged. FIRST = the first week with records (Thursday-week index - GW.weekOf):
--  2968 = the week of 2026-11-19 ~ 11-25 (S515 started writing on 11-25)
Dps.FIRST = 2968
-- several weeks of one class merged into one document: list = { { week = number, doc = document } … } · a character's row of each week stays its own row
function Dps.merge(list): any
	local rows = {}
	for _, e in list do
		if typeof(e) == "table" and typeof(e.doc) == "table" and typeof(e.doc.rows) == "table" then
			for key, r in e.doc.rows do
				if typeof(r) == "table" then
					rows[tostring(key) .. "@" .. tostring(e.week)] = r
				end
			end
		end
	end
	return { rows = rows }
end

-- one class's numbers: n rows · avg / top damage per second · pw average power · per = damage per second for one point of power (sum of damage / sum of power)
function Dps.summary(doc: any): any
	local list = clean(doc)
	local sum, top, power = 0, 0, 0
	for _, r in list do
		sum += r.d
		power += r.pw
		top = math.max(top, r.d)
	end
	local n = #list
	return { n = n, avg = if n > 0 then math.floor(sum / n) else 0, top = top, pw = if n > 0 then math.floor(power / n) else 0, per = if power > 0 then sum / power else 0 }
end

-- one class's rows, strongest power first (same power: more damage first) - one page of them. Returns rows, pages, page
--  per = rows on a page (nil = Dps.PER · the raid boss tab uses sim/bossLog.luau Boss.PER - 2026-11-29)
function Dps.page(doc: any, page: number?, per: number?): ({ any }, number, number)
	local PER = if typeof(per) == "number" and per >= 1 then math.floor(per) else Dps.PER
	local list = clean(doc)
	table.sort(list, function(a, b)
		if a.pw ~= b.pw then
			return a.pw > b.pw
		elseif a.d ~= b.d then
			return a.d > b.d
		end
		return (a.t or 0) < (b.t or 0)
	end)
	local pages = math.max(1, math.ceil(#list / PER))
	local at = math.clamp(math.floor(tonumber(page) or 1), 1, pages)
	local out = {}
	for i = (at - 1) * PER + 1, math.min(#list, at * PER) do
		table.insert(out, list[i])
	end
	return out, pages, at
end

return Dps
