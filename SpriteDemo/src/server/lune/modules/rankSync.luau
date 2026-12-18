-- 명예의 전당의 줄 바로잡기: 판의 줄 가운데 이 서버에 없는 캐릭터의 것을 저장본으로 다시 셈한다(World.rankSync — 레벨 판 · 전투력 판 World.rankSyncPower)와
--  마을의 랭킹 석상 1 · 2 · 3(World.statueRows) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  판을 읽어 두는 rankBoards · 그 판을 주는 onRank · 후원 판(World.addSpent)은 읽어 둔 판(rankCache)을 같이 써서 world.luau에 둔다. world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Hero = require(lune.sim.hero)
local N = require(lune.config.numbers)
local Rank = require(lune.sim.rank) -- 명예의 전당(순위판 셋)
local Store = require(script.Parent.store)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 접속하지 않은 사람의 레벨 줄도 다시 셈한다(2026-11-11 저녁 사용자: "그니까 랭킹 누가 접속을 안해도 갱신이 되어야하는거아니야?"):
--  전에는 줄을 그 캐릭터가 이 게임에 들어와 있을 때만 고쳐 적어(pushRank) 셈이 바뀌면(150 위가 열림 · 150끼리 찍은 차례) 들어오지 않은 사람의 줄이 옛 셈으로 남았다.
--  이제 서버가 판을 읽을 때(60초마다) 그 판의 줄 가운데 이 서버에 없는 캐릭터의 것을 그 계정의 저장본(Store.loadAccount → chars[].hero)으로 다시 셈해 다르면 고쳐 적는다.
--  한 줄은 한 서버에서 30분에 한 번만 읽는다(저장소 읽기의 몫 — 판의 스무 줄이면 30분에 많아야 스무 번 · 제가 정한 것) · 뒤에서 한다(판을 주는 일은 기다리지 않는다).
--  Lv.150인데 저장본에 찍은 때(maxAt)가 없으면(10-24 전에 오르고 그 뒤로 들어오지 않음) 그 줄은 그대로 둔다 — 지금 때로 셈하면 늦게 찍은 것으로 떨어진다. 찾아 둔 셋(Rank.MAX_FIX)은 그 때로
--  board = "power"(2026-11-29 — 사용자 "전투력 랭킹에 길드스킬쓰면 반영되서 올라가버려"): 전투력 판도 저장본의 전투력(Hero.power — 이제 버프를 뺀 값)으로 다시 셈해, 줄이 더 높으면 낮춘다.
--   (버프가 걸린 채 적힌 줄을 그 사람이 다시 들어오지 않아도 바로잡는다 · 올리는 쪽은 고치지 않는다 — 다른 서버에서 노는 사람의 줄은 그 서버가 새로 적는다)
Ops.world.rankSyncState = { at = {}, busy = false, EVERY = 1800 }
function Ops.world.rankSync(rows, board: string?)
	local st = World.rankSyncState
	if st.busy or (Store.isOffline and Store.isOffline()) then
		return
	end
	if board == "power" then
		return World.rankSyncPower(rows)
	end
	local online = {}
	for _, s in sessions do
		if s.player and s.cid then
			online[Rank.charKey(s.player.UserId, s.cid)] = true
		end
	end
	local todo = {}
	for _, row in rows do
		if not online[row.key] and World.now - (st.at[row.key] or -1e9) >= st.EVERY then
			table.insert(todo, row)
		end
	end
	if #todo == 0 then
		return
	end
	st.busy = true
	task.spawn(function()
		local changed = false
		for _, row in todo do
			st.at[row.key] = World.now
			local uid, cid = string.match(row.key, "^c(%d+)_(%d+)$")
			uid, cid = tonumber(uid), tonumber(cid)
			local ok, data, failed = false, nil, nil
			if uid and cid then
				ok, data, failed = pcall(Store.loadAccount, uid)
			end
			if ok and not failed and typeof(data) == "table" and typeof(data.chars) == "table" then
				for _, c in data.chars do
					if typeof(c) == "table" and c.id == cid and c.hero ~= nil then
						local okH, h = pcall(Hero.unpack, uid, c.hero)
						if okH and h then
							local fixAt = Rank.MAX_FIX[row.key]
							local maxAt = if fixAt and (not h.maxAt or h.maxAt > fixAt) then fixAt else h.maxAt
							if not (h.level == N.MAX_LEVEL and not maxAt) then
								local score = Rank.levelScore(h.level, h.xp, Hero.xpNeed(h), maxAt, h.capAt)
								-- 고쳐 적는 것은 셋만: 저장본의 레벨이 줄보다 높다 · Lv.150(찍은 차례로 다시 세운다) · Lv.200(오른 차례).
								--  같은 레벨(151 ~ 199)의 경험치 비율은 고치지 않는다 — 다른 서버에서 놀고 있는 사람의 줄(그 서버가 30초마다 새로 적는다)을 조금 늦은 저장본으로 덮지 않게 · 레벨이 낮아지는 쪽으로도 고치지 않는다
								local saved, onBoard = Rank.levelOf(score), Rank.levelOf(row.score)
								local fix = saved > onBoard or (saved == onBoard and (h.level == N.MAX_LEVEL or h.level >= N.LEVEL_CAP))
								if fix and score ~= row.score then
									Store.rankSet("level", row.key, score)
									changed = true
								end
							end
						end
						break
					end
				end
			end
		end
		st.busy = false
		if changed then
			st.dirty = true -- 다음에 물을 때 고친 판을 다시 읽는다(rankCache = nil로 하면 판을 짓는 도중에 끝난 셈이 그 끝에 다시 옛 판으로 덮였다)
		end
	end)
end
-- 전투력 판(위 World.rankSync의 board "power" — 2026-11-29): 이 서버에 없는 캐릭터의 줄을 저장본의 전투력으로 다시 셈해 줄이 더 높으면 낮춘다(같은 30분 · 같은 바쁨 표시)
function Ops.world.rankSyncPower(rows)
	local st = World.rankSyncState
	local online = {}
	for _, s in sessions do
		if s.player and s.cid then
			online[Rank.charKey(s.player.UserId, s.cid)] = true
		end
	end
	local todo = {}
	for _, row in rows do
		if not online[row.key] and World.now - (st.at["p:" .. row.key] or -1e9) >= st.EVERY then
			table.insert(todo, row)
		end
	end
	if #todo == 0 then
		return
	end
	st.busy = true
	task.spawn(function()
		local changed = false
		for _, row in todo do
			st.at["p:" .. row.key] = World.now
			local uid, cid = string.match(row.key, "^c(%d+)_(%d+)$")
			uid, cid = tonumber(uid), tonumber(cid)
			local ok, data, failed = false, nil, nil
			if uid and cid then
				ok, data, failed = pcall(Store.loadAccount, uid)
			end
			if ok and not failed and typeof(data) == "table" and typeof(data.chars) == "table" then
				for _, c in data.chars do
					if typeof(c) == "table" and c.id == cid and c.hero ~= nil then
						local okH, h = pcall(Hero.unpack, uid, c.hero)
						if okH and h then
							local okP, power = pcall(Hero.power, h)
							if okP and typeof(power) == "number" and typeof(row.score) == "number" and power < row.score then
								Store.rankSet("power", row.key, power)
								changed = true
							end
						end
						break
					end
				end
			end
		end
		st.busy = false
		if changed then
			st.dirty = true
		end
	end)
end

-- 마을(초승달 마을 · 은달 항구)의 랭킹 석상 1 · 2 · 3(2026-11-12 사용자: "석상은 150레벨때 찍은 순서대로 랭킹 1,2,3등이 박제되는거야 200확장으로인해서 랭킹변동된다고
--  석상사람이 바뀌면 안되지 뭐하는거야? 200으로 인한 랭킹석상은 또 다른곳에 만들거야"): 레벨 판이 아니라 Lv.150에 오른 차례의 세계 기록으로 — 레벨이 올라도 바뀌지 않는다.
--  1위 = 처음 만렙의 기록(firstMax) · 2 · 3위 = 만렙 열 사람의 기록(maxTen — titles.luau)에서 1위를 뺀 차례의 첫 둘(순위 사슴 선물 CashServer.maxGift와 같은 기록).
--  이름만 지금의 것(이름 바꾸기 주문서 — 레벨 판의 이름 기록 rankInfo · 없으면 기록의 이름) · 직업은 기록의 것. 기록이 아직 없으면 false(받침대만)
--  (11-11 S404에서 레벨 판을 레벨 차례로 바꾸면서 석상이 그 판을 따라 바뀌었다 — 제 실수)
function Ops.world.statueRows()
	local first = require(script.Parent.firstMax).get()
	local ten = require(script.Parent.titles).ten()
	local recs = {}
	if typeof(first) == "table" and typeof(first.key) == "string" then
		table.insert(recs, first)
	end
	for _, rec in (if typeof(ten) == "table" then ten else {}) do
		if #recs >= 3 then
			break
		end
		if typeof(rec) == "table" and typeof(rec.key) == "string" and not (first and rec.key == first.key) then
			table.insert(recs, rec)
		end
	end
	local out = {}
	for i = 1, 3 do
		local rec = recs[i]
		if rec and typeof(rec.class) == "string" then
			local info = Store.rankInfoGet(rec.key)
			local name = if typeof(info) == "table" and typeof(info.name) == "string" and info.name ~= "" then info.name else rec.name
			out[i] = { name = name, class = rec.class, key = rec.key }
		else
			out[i] = false
		end
	end
	return out
end

-- Lv.200 석상 1 ~ 5(2026-12-18 S804 사용자: "석상은 1~5등까지 1등부터 크기 제일크게해서 현재 150만랩 동상있는지역은 그대로 150만렙동상이있는거고
--  그 이후지역 마을부터 200만렙 동상 들어가면된다. 나중에 만렙풀린다고 동상 박제가 변동되면안되는거고"): Lv.200에 오른 차례의 세계 기록(capThree — titles.luau · 뒤에 붙이기만)의
--  첫 다섯. 이름만 지금의 것(이름 바꾸기 — rankInfo · 없으면 기록의 이름) · 직업은 기록의 것 · 아직 없으면 false(받침대만). 상한이 올라도 이 기록은 그대로다
function Ops.world.statue200Rows()
	local list = require(script.Parent.titles).cap()
	local out = {}
	for i = 1, 5 do
		local rec = if typeof(list) == "table" then list[i] else nil
		if typeof(rec) == "table" and typeof(rec.key) == "string" and typeof(rec.class) == "string" then
			local info = Store.rankInfoGet(rec.key)
			local name = if typeof(info) == "table" and typeof(info.name) == "string" and info.name ~= "" then info.name else rec.name
			out[i] = { name = name, class = rec.class, key = rec.key }
		else
			out[i] = false
		end
	end
	return out
end

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	sessions = d.sessions
	for _, name in { "sessions" } do
		assert(d[name] ~= nil, "rankSync: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
