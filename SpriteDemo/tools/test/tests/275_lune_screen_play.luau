-- 「달의 계승자」 — 진짜 화면 코드 전체(client/lune/boot.luau의 시작부터)와 진짜 서버 코드를 함께 돌리며 아무 단추 · 아무 키나 누른다
--  (2026-12-12 S735 — 사용자 "더 디버깅꼼꼼히해봐"). 틀 = tools/test/screen_rig.luau(로블록스의 공식 API 목록대로 엄한 흉내) · 준비 = tools/test/screen_game.luau.
--  보는 것:
--   ① 화면 · 서버 코드에서 오류가 나지 않는다(없는 속성 · 꼴이 다른 값 · 크기에 NaN · 무한)
--   ② 마구 누른 뒤에도 창 · 대화를 닫으면 걷는다(멈춘 채로 남는 깃발이 없다) · 화면과 서버가 같은 것을 안다(맵 · 상점 안 · 쓰러짐 · 레벨 · 돈 · 체력 · 가방 · 자리)
--   ③ 화면에 남는 것이 쌓이지 않는다(장면을 오가고 창을 여닫아도 인스턴스 · 연결의 수가 끝없이 늘지 않는다)
--  손 = 마구(단추 · 키 · 문 · 맵 옮기기) + 한 가지를 파고드는 묶음(창 하나 · 일하는 주민 · 보스 하나 · 달빛 상점 · 캐릭터 고르기 · 다른 사람 둘과 파티 · 길드 · 친구 · 파티 찾기)
--  LUNE_SCREEN=<누르는 횟수>[:<씨앗>[:<직업>]] 이면 그만큼 길게(보통은 짧게 — 씨앗이 짝수면 관리자로).
local CALLS = SCREEN_N or 250
local SEED = SCREEN_SEED or 735
local WHO = SCREEN_WHO or "riven"
local LONG = SCREEN_N ~= nil

local g = SCREEN_GAME({ seed = SEED, who = WHO, long = LONG, admin = SEED % 2 == 0, locale = ({ "ko-kr", "en-us", "es-mx", "th-th", "ja-jp", "zh-tw" })[SEED % 6 + 1] })
local rig, state, World, SCENES, Weekly, Input, Windows, Stage = g.rig, g.state, g.World, g.SCENES, g.Weekly, g.Input, g.Windows, g.Stage
local session, atTitle, enterAs, findButton, dump, rnd, int, pick, sreq, creq, ORDER = g.session, g.atTitle, g.enterAs, g.findButton, g.dump, g.rnd, g.int, g.pick, g.sreq, g.creq, g.ORDER
local V = Vector2.new
rig.tracing = LONG
rig.ping = ({ 0.033, 0.12, 0.3 })[SEED % 3 + 1] -- (먼 곳 · 느린 줄에서도 — 오가는 사이가 길수록 순서가 어긋나는 결함이 드러난다)
local shown = 0
local report1 = rig.report
function rig.report(kind: string, text: string) -- (길게 돌릴 때: 어긋남 · 멈춤 · 오류의 처음 몇은 그 앞에 오간 것도 보여 준다)
	if LONG and shown < 3 and kind ~= "붙이기" then
		shown += 1
		print(("[앞뒤] %s | %s\n      %s"):format(kind, text, rig.tail(45)))
	end
	return report1(kind, text)
end

-- ---------- 아무거나 하는 손 ----------
local scenes = {}
for key in SCENES.scenes do
	if not string.find(key, "#", 1, true) then
		table.insert(scenes, key)
	end
end
table.sort(scenes)
local KEYS = { "Escape", "Return", "Tab", "Space", "LeftShift", "LeftControl", "Up", "Down", "Left", "Right", "Backspace", "Slash", "F1", "F2", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero", "Minus", "Equals", "PageUp", "PageDown", "Insert", "Delete", "Home", "End" }
for c = string.byte("A"), string.byte("Z") do
	table.insert(KEYS, string.char(c))
end
local TEXTS = { "", " ", "가나다", "1", "0", "-5", "999999999999", "abc", "화면2", "fuzz1", "1.5", "가", string.rep("가", 60), "\240\159\152\128", "쿠폰", "%d {name}" }
local function text(b)
	local t = b.t
	rig.press(b.x, b.y)
	if rig.focused == t then
		rig.run(0.1)
		if rig.focused == t then
			t.Text = pick(TEXTS)
			rig.run(0.1)
			if rnd() < 0.7 and rig.focused == t then
				t:ReleaseFocus(rnd() < 0.7)
			end
		end
	end
end
local pressed = {} -- [단추의 이름] = 누른 수(적게 누른 것을 먼저)
local function label(t): string
	return (string.gsub(string.gsub(rig.fullName(t), "^.*LuneStage%.Holder%.", ""), "%d+", "n"))
end
local OUTSIDE = { "Ui.Hud", "Ui.Touch", "Shield", "Close", "Content.Leave" }
local function pressSome(inside: string?) -- inside = 이름에 이 글이 든 단추만(한 창 안 — 없으면 모두) · "일" = 바로가기 · 손가락 단추 · 닫기를 뺀 것(창과 그 상세 판 · 묻는 판)
	local list = rig.buttons()
	if inside == "일" then
		local only = {}
		for _, b in list do
			local name, out = rig.fullName(b.t), false
			for _, w in OUTSIDE do
				out = out or string.find(name, w, 1, true) ~= nil
			end
			if not out then
				table.insert(only, b)
			end
		end
		list = if #only > 0 then only else list
		inside = nil
	end
	if inside then
		local only = {}
		for _, b in list do
			if string.find(rig.fullName(b.t), inside, 1, true) then
				table.insert(only, b)
			end
		end
		if #only > 0 then
			list = only
		end
	end
	if #list == 0 then
		return
	end
	local best, score = nil, math.huge
	for _ = 1, 8 do
		local b = pick(list)
		local name0 = label(b.t)
		local s = (pressed[name0] or 0) * (if string.find(name0, "Cell", 1, true) or string.find(name0, "Slot", 1, true) then 0.1 else 1) + rnd() -- (칸은 이름이 같아도 든 것이 다르다)
		if s < score then
			best, score = b, s
		end
	end
	local name = label(best.t)
	pressed[name] = (pressed[name] or 0) + 1
	local r = rnd()
	if best.t:IsA("TextBox") then
		rig.last = "글 칸 " .. name
		text(best)
	elseif r < 0.08 then
		local to = pick(list)
		rig.last = "끌기 " .. name .. " → " .. label(to.t)
		rig.press(best.x, best.y, { to = V(to.x, to.y) })
	elseif r < 0.12 then
		rig.last = "오른쪽 단추 " .. name
		rig.press(best.x, best.y, { right = true })
	elseif r < 0.17 then
		rig.last = "길게 " .. name
		rig.press(best.x, best.y, { hold = int(10, 40) })
	elseif r < 0.22 then
		rig.last = "두 번 " .. name
		rig.press(best.x, best.y)
		rig.press(best.x, best.y)
	else
		rig.last = "누르기 " .. name
		rig.press(best.x, best.y)
	end
end
local function holdKeys()
	local names = {}
	local slots = {}
	for action, key in Input.BIND do
		if key and string.sub(action, 1, 5) == "slot:" then
			table.insert(slots, key.Name)
		end
	end
	table.sort(slots)
	local dirKey = Input.BIND[if rnd() < 0.5 then "left" else "right"]
	if dirKey and rnd() < 0.7 then
		table.insert(names, dirKey.Name)
	end
	if rnd() < 0.3 and Input.BIND.jump then
		table.insert(names, Input.BIND.jump.Name)
	end
	if rnd() < 0.6 and #slots > 0 then
		table.insert(names, pick(slots))
	end
	if rnd() < 0.2 and Input.BIND.up then
		table.insert(names, Input.BIND.up.Name)
	end
	if rnd() < 0.2 then
		table.insert(names, Input.BIND.pickup.Name)
	end
	rig.last = "누르고 있기 " .. table.concat(names, "+") .. " @" .. tostring(state.sceneKey)
	for _, n in names do
		rig.key(n, true)
		rig.run(0.05)
	end
	rig.run(0.2 + rnd() * 1.2)
	for _, n in names do
		rig.key(n, false)
	end
end
local function tapKey()
	local n = pick(KEYS)
	rig.last = "키 " .. n .. " @" .. tostring(state.sceneKey)
	rig.key(n, true)
	rig.run(0.03 + rnd() * 0.1)
	rig.key(n, false)
end
local visited = {}
local function toSpot() -- 그 맵의 주민 · 문 · 몬스터 곁으로(걸어가는 것은 오래 걸린다)
	local s = session()
	local scene = SCENES.scenes[state.sceneKey]
	if not s or not s.hero or not scene or not state.body or atTitle() or s.shop then
		return
	end
	local spots = {}
	for what, list in { npcs = scene.npcs or {}, portals = scene.portals or {}, spawns = scene.spawns or {} } do
		for _, e in list do
			if type(e) == "table" and type(e.x) == "number" and type(e.y) == "number" then
				table.insert(spots, { x = e.x, y = e.y, what = what })
			end
		end
	end
	if #spots == 0 or state.busy or (string.gsub(tostring(state.sceneKey), "#.*$", "")) ~= (string.gsub(tostring(s.scene), "#.*$", "")) then -- (맵을 옮기는 사이에는 앞 맵의 자리다)
		return
	end
	table.sort(spots, function(a, b)
		return a.x < b.x or (a.x == b.x and a.y < b.y)
	end)
	local e = pick(spots)
	rig.last = "옮기기 " .. e.what .. " @" .. tostring(state.sceneKey)
	s.hero.x, s.hero.y = e.x, e.y
	sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", rig.player, e.x, e.y)
	rig.run(0.4)
	if rnd() < 0.7 and Input.BIND.up then
		rig.last = "↑ " .. e.what .. " @" .. tostring(state.sceneKey)
		rig.key(Input.BIND.up.Name, true)
		rig.run(0.1)
		rig.key(Input.BIND.up.Name, false)
		rig.run(0.6)
	end
end
local function jump()
	local s = session()
	if s and s.hero and not atTitle() and not s.shop then
		local key = pick(scenes)
		visited[key] = true
		rig.last = "맵 " .. key
		if s.hero.alive then
			World.jump(rig.player, key)
		end
		rig.run(1.5)
	end
end
local hpTouched = false
local function special()
	local s = session()
	if not s or not s.hero or atTitle() or s.shop then
		return
	end
	local k = int(1, 6)
	if k == 1 then -- 주간 보스 · 던전의 보스
		local list = {}
		for _, b in Weekly.DATA.bosses do
			table.insert(list, b)
		end
		local b = pick(list)
		local mode = if rnd() < 0.5 then "normal" else "hard"
		rig.last = "보스 " .. tostring(b.id) .. " " .. mode
		if s.hero.alive then
			World.enterWeekly({ s }, b, mode, rnd() < 0.3)
		end
		rig.run(6)
	elseif k == 2 then
		rig.last = "죽을 만큼"
		s.hero.hp = 1
		hpTouched = true
		rig.run(1)
	elseif k == 3 then
		rig.last = "창 크기"
		local sizes = { { 1920, 1080 }, { 1280, 720 }, { 1916, 1010 }, { 844, 390 }, { 1024, 768 }, { 2560, 1440 }, { 667, 375 } }
		local z = pick(sizes)
		rig.resize(z[1], z[2])
		rig.run(0.3)
	elseif k == 4 then
		rig.last = "기기 바꾸기"
		rig.touchMode(rnd() < 0.5)
		rig.run(0.5)
	elseif k == 5 then
		rig.last = "돈"
		s.hero.money += 100000
		s.hero.hp = s.hero.maxHp
		World.jump(rig.player, (string.gsub(s.scene, "#.*$", "")))
		rig.run(1)
	else
		rig.last = "잠깐 멈칫"
		rig.frame(1.5) -- 한 화면이 1.5초(렉)
		rig.run(0.2)
	end
end

-- ---------- 멈춘 채로 남았는가: 손을 다 떼고 · 창을 닫고 · 걸어 본다 ----------
local Talk = creq("Client/lune/ui/talk")
local CineView = creq("Client/lune/cineView")
local CashShop = creq("Client/lune/cashShop")
local GachaView = creq("Client/lune/ui/gachaView")
local DeathBox = creq("Client/lune/ui/deathBox")
local function modal(): string?
	if atTitle() then
		return nil
	elseif Talk.npc then
		return "대화"
	elseif CineView.active() then
		return "장면"
	elseif GachaView.isOpen() then
		return "상자 열기"
	elseif CashShop.isOpen() then
		return "달빛 상점"
	elseif creq("Client/lune/raceView").active() then
		return "달리기"
	end
	return nil
end
-- 두 표에서 처음으로 다른 곳의 이름(같으면 nil). skip = 보지 않는 이름
local function diff(a, b, path: string, skip): string?
	if type(a) == "table" and type(b) == "table" then
		local keys, seen = {}, {}
		for _, t in { a, b } do
			for k in t do
				if not seen[k] then
					seen[k] = true
					table.insert(keys, k)
				end
			end
		end
		table.sort(keys, function(x, y)
			return tostring(x) < tostring(y)
		end)
		for _, k in keys do
			if not (skip and skip[k]) then
				local d = diff(a[k], b[k], path .. "." .. tostring(k), nil)
				if d then
					return d
				end
			end
		end
		return nil
	end
	if type(a) == "number" and type(b) == "number" then
		return if math.abs(a - b) > 1e-6 * math.max(1, math.abs(a)) then ("%s: 화면 %s · 서버 %s"):format(path, tostring(a), tostring(b)) else nil
	end
	return if (a or false) ~= (b or false) then ("%s: 화면 %s · 서버 %s"):format(path, string.sub(tostring(a), 1, 60), string.sub(tostring(b), 1, 60)) else nil
end
local SHero = sreq("ReplicatedStorage/shared/lune/sim/hero")
local SBag = sreq("ReplicatedStorage/shared/lune/sim/bag")
local SQuests = sreq("ReplicatedStorage/shared/lune/sim/quests")
local VOLATILE = { hp = true, maxHp = true, sheet = true, weak = true, expLeft = true, dropLeft = true, kit = true, alive = true, run = true, jump = true, spec = true, cine = true, money = true, passes = true, awakeLock = true, slots = true, tslots = true, tpages = true, keys = true } -- (칸들은 화면이 쓰는 것끼리 아래에서 본다)
local function deepCompare(tell: (string, string) -> ())
	local s = session()
	local h = s.hero
	local me, mine = {}, SHero.view(h)
	for k in mine do
		me[k] = state.me[k]
	end
	for label2, d in {
		["내 상태"] = diff(me, mine, "me", VOLATILE) or false,
		["가방"] = diff(state.bag, SBag.view(h), "bag", nil) or false,
		["퀵슬롯"] = diff(state.slots, h.slots, "slots", nil) or false,
		["폰 단추 1쪽"] = diff(state.touchBase or h.tslots, h.tslots, "tslots", nil) or false,
		["폰 단추 2쪽부터"] = diff(state.touchPages or {}, h.tpages or {}, "tpages", nil) or false,
		["퀘스트"] = diff(state.quests, SQuests.view(h.quests), "quests", nil) or false,
	} do
		if d then
			tell("어긋남", label2 .. " — " .. d)
		end
	end
	-- 걸린 버프 · 다시 쓰기
	local have, real = {}, {}
	for _, b in state.buffs do
		if (b.t or 1) - (state.now - state.buffAt) > 1 then
			have[b.id] = true
		end
	end
	for id, b in h.buffs do
		if (b.t or 1) > 1 then
			real[id] = true
		end
	end
	local d = diff(have, real, "버프", nil)
	if d then
		tell("어긋남", d)
	end
	-- 같은 맵의 것: 몬스터 · 떨어진 것 · 다른 사람
	local room = World.room(s.scene)
	local function ids(list, ok)
		local out = {}
		for _, e in list do
			if ok(e) then
				out[e.id] = true
			end
		end
		return out
	end
	local function keysOf(list)
		local out = {}
		for id in list do
			out[id] = true
		end
		return out
	end
	local function all()
		return true
	end
	local people = {}
	for _, p in rig.players do
		local o = World.session(p)
		if o and o ~= s and o.hero and o.scene == s.scene and not o.shop then
			people[o.hero.id] = true
		end
	end
	for what, pair in {
		["몬스터"] = { keysOf(state.mobs.mobs), ids(room.mobs, all) },
		["떨어진 것"] = { keysOf(state.fx.drops), ids(room.drops, function(e)
			return e.kind ~= "quest" or e.owner == h.id
		end) },
		["같은 맵의 사람"] = { keysOf(state.others.list), people },
	} do
		local dd = diff(pair[1], pair[2], what, nil)
		if dd then
			tell("어긋남", dd .. " @" .. tostring(s.scene))
		end
	end
	for id, at in h.cds do
		local left, mineLeft = at - World.now, (state.cds[id] or 0) - state.clock
		if left > 1 and math.abs(left - mineLeft) > 1.2 then
			tell("어긋남", ("다시 쓰기 %s: 화면 %.1f초 · 서버 %.1f초"):format(id, math.max(0, mineLeft), left))
		end
	end
end
local CLOSERS = { "Close", "Leave", "Exit", "Decline", "Cancel", "No", "Skip", "Next", "Ok", "Confirm", "Back", "Out" }
local canWalk
function canWalk(again: number?): (boolean, string)
	rig.upAll()
	if rig.focused then
		rig.focused:ReleaseFocus(false)
	end
	if atTitle() then
		return true, "처음 화면"
	end
	for _ = 1, 14 do -- 창 · 상자 · 대화를 닫는다(ESC는 로블록스 메뉴라 닫기 단추 · 창마다의 닫기를 쓴다)
		rig.run(0.3)
		if not (state.sceneRunning or state.busy) then
			break
		end
	end
	local lastModal = nil
	for k = 1, 60 do -- 사람처럼 닫는다: 대화 · 장면은 스페이스 · 나머지는 닫는 단추
		for _ = 1, 12 do
			if not Windows.closeTop() then
				break
			end
		end
		lastModal = modal()
		if not lastModal then
			break
		end
		if lastModal == "대화" or lastModal == "장면" then
			rig.key(Input.BIND.jump.Name, true)
			rig.run(0.6)
			rig.key(Input.BIND.jump.Name, false)
			rig.run(0.2)
		end
		if modal() == lastModal then
			local list = rig.buttons()
			local best = nil
			for _, name in CLOSERS do
				for _, b in list do
					if string.find(rig.fullName(b.t), name, 1, true) then
						best = best or b
					end
				end
			end
			if not best or k % 3 == 0 then
				best = pick(list)
			end
			if best then
				rig.press(best.x, best.y)
			end
			rig.run(0.4)
		end
	end
	if lastModal and modal() then
		local names = {}
		for _, b in rig.buttons() do
			if #names < 8 then
				table.insert(names, label(b.t))
			end
		end
		return false, "닫히지 않는다: " .. tostring(modal()) .. " — " .. table.concat(names, " · ")
	end
	rig.run(6) -- 쓰던 기술 · 맞은 것 · 막이 끝날 때까지
	local s = session()
	if not s or not s.hero then
		return true, "들어와 있지 않다"
	end
	if state.dead or not s.hero.alive then
		return true, "쓰러져 있다"
	end
	-- 서버와 화면이 같은 것을 알고 있는가
	if hpTouched and not s.shop then
		hpTouched = false
		World.jump(rig.player, (string.gsub(s.scene, "#c%d+$", "")))
		rig.run(3)
	end
	local function compare(tell: (string, string) -> ())
		local h, me = s.hero, state.me
		local function same(what: string, a, b)
			if a ~= b then
				tell("어긋남", ("%s: 화면 %s · 서버 %s"):format(what, tostring(a), tostring(b)))
			end
		end
		same("맵 이름", (string.gsub(tostring(state.sceneKey), "#.*$", "")), (string.gsub(tostring(s.scene), "#.*$", "")))
		same("상점 안", CashShop.isOpen() == true, s.shop ~= nil and s.shop ~= false)
		same("쓰러짐", state.dead == true, h.alive == false)
		same("레벨", me.level, h.level)
		same("돈", me.money, h.money)
		if not hpTouched and math.abs(me.hp - h.hp) > h.maxHp * 0.02 and h.hp > 1 then -- (차오르는 한 번은 오는 중일 수 있다 · 1 = 시험이 깎은 것)
			tell("어긋남", ("체력: 화면 %.0f · 서버 %.0f / %.0f"):format(me.hp, h.hp, h.maxHp))
		end
		same("탄 것", state.myRide and true or false, s.riding and true or false)
		for _, tab in { "use", "etc" } do
			local function count(list)
				local n = 0
				for _, st in list or {} do
					if type(st) == "table" then
						n += st.n or 1
					end
				end
				return n
			end
			same("가방 " .. tab, count(state.bag[tab]), count(h[tab]))
		end
		deepCompare(tell)
		if math.abs(state.body.x - h.x) > 30 or math.abs(state.body.y - h.y) > 30 then
			tell("어긋남", ("자리 %s: 화면 %.0f,%.0f · 서버 %.0f,%.0f"):format(tostring(state.sceneKey), state.body.x, state.body.y, h.x, h.y))
		end
	end
	local off = 0
	compare(function()
		off += 1
	end)
	if off > 0 then -- (오는 중일 수 있다 — 조금 뒤에도 그대로면 어긋난 것)
		rig.run(3)
		if session() == s and s.hero and s.hero.alive and not state.dead then
			compare(rig.report)
		end
	end
	for _, dir in { "right", "left" } do
		local key = Input.BIND[dir]
		local x0 = state.body.x
		if key then
			rig.key(key.Name, true)
			rig.run(0.8)
			if math.abs(state.body.x - x0) <= 8 then -- (한 칸 폭의 구덩이 — r3b3 — 는 뛰어야 나온다)
				rig.key(Input.BIND.jump.Name, true)
				rig.run(0.7)
				rig.key(Input.BIND.jump.Name, false)
				rig.run(0.3)
			end
			rig.key(key.Name, false)
			if math.abs(state.body.x - x0) > 8 then
				return true, "걷는다"
			end
		end
	end
	local b = state.body
	if modal() and (again or 0) < 4 then -- (그 사이에 대화 · 장면이 시작했다 — 닫고 다시 걸어 본다)
		return canWalk((again or 0) + 1)
	elseif Input.imeSuspect and (string.len(Input.BIND.left.Name) == 1 or string.len(Input.BIND.right.Name) == 1) then
		return true, "한글 상태로 본다(글자 키는 한 번 누름으로만 — 정한 것)"
	end
	return false, ("못 걷는다: 맵 %s · 자리 %.0f,%.0f(서버 %.0f,%.0f) · busy %s · 멈춤 %s,%s · skill %s · held %s · 탈것 %s · 사다리 %s · 밀림 %s · 속도 %s · 키 %s/%s · 루프 %.2f · 지금 뜬 것 %s · 죽음 %s · 창 %s"):format(tostring(state.sceneKey), b.x, b.y, s.hero.x, s.hero.y, tostring(state.busy), tostring(state.paused), tostring(Input.paused), tostring(state.skill and state.skill.id), tostring(state.held), tostring(state.me and state.me.ride), tostring(b.climb), tostring(state.push), tostring(b.run), Input.BIND.left.Name, Input.BIND.right.Name, state.clock or 0, tostring(modal()), tostring(state.dead), tostring(Windows.anyOpen()))
end

-- ---------- 한 가지를 파고드는 묶음 ----------
local Items = sreq("ReplicatedStorage/shared/lune/sim/items")
local mate, mate2 = g.addOther(900201, "mooni", "짝"), g.addOther(900202, "reaper", "벗")
local OTHERS = { mate, mate2 }
local WIN_IDS = { "achieve", "admin", "attend", "auction", "bag", "cash", "channel", "chick", "coinshop", "countdown", "coupon", "cube", "daily", "dungeon", "equip", "event", "finder", "forge", "friend", "guild", "hall", "keys", "map", "notice", "odds", "party", "quest", "race", "rift", "schedule", "seq", "shop", "skill", "sound", "stat", "tome", "weekly", "winter", "xmas" }
local workers = {} -- 일을 보는 주민 { 장면, 주민 }
for key, sc in SCENES.scenes do
	if not string.find(key, "#", 1, true) then
		for _, n in sc.npcs or {} do
			if Items.data.NPCDO[n.id] or n.fire or n.stone then
				table.insert(workers, { key = key, npc = n })
			end
		end
	end
end
table.sort(workers, function(a, b)
	return a.key < b.key or (a.key == b.key and a.npc.x < b.npc.x)
end)
local bosses = {}
for _, b in Weekly.DATA.bosses do
	table.insert(bosses, b)
end
local turn = { win = int(0, 100), npc = int(0, 1000), boss = int(0, 100) } -- (차례대로 — 아무거나 고르면 안 열리는 것이 남는다)
local function free() -- 세계에 서 있는가(처음 화면 · 달빛 상점이 아니다)
	local s = session()
	return s ~= nil and s.hero ~= nil and not atTitle() and not s.shop
end
local function heal()
	hpTouched = true -- (시험이 바로 고쳤다 — 다음에 맵을 옮길 때까지 화면은 모른다)
	local s = session()
	if s and s.hero and s.hero.alive then
		s.hero.hp = s.hero.maxHp
	end
end
local function goTo(key: string, x: number, y: number)
	local s = session()
	if s.hero.alive and World.jump(rig.player, key) then
		rig.run(1.6)
		if state.body and s.hero then
			s.hero.x, s.hero.y = x, y
			sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", rig.player, x, y)
			rig.run(0.4)
		end
	end
end
local EP = {}
function EP.window()
	turn.win += 1
	local id = WIN_IDS[turn.win % #WIN_IDS + 1]
	rig.last = "창 " .. id
	if free() then
		rig.ctask.spawn(function()
			if id == "cash" or rnd() < 0.3 then
				state.openWin(id)
			elseif id == "weekly" then
				Windows.open(id, pick(bosses).id, true)
			elseif id == "coinshop" or id == "shop" or id == "daily" or id == "rift" or id == "dungeon" or id == "forge" or id == "cube" or id == "hall" then
				Windows.open(id, nil, true) -- (주민 없이 여는 길은 없다 — 주민 묶음이 제대로 연다. 여기서는 빈 채로도 서지 않는지)
			else
				Windows.open(id, nil, true)
			end
		end)
	end
	rig.run(0.6)
	return int(10, 26), function()
		pressSome(if (id == "bag" or id == "equip" or id == "forge") and rnd() < 0.5 then nil else "Window_" .. id) -- (고른 물건의 단추는 창 밖의 상세 판에 있다)
	end
end
function EP.npc()
	turn.npc += 7
	local w = workers[turn.npc % #workers + 1]
	rig.last = "주민 " .. tostring(w.npc.id) .. " @" .. w.key
	if free() then
		goTo(w.key, w.npc.x, w.npc.y)
		rig.ctask.spawn(function()
			if state.openNpc and rnd() < 0.5 then
				state.openNpc(w.npc)
			end
		end)
		rig.key(Input.BIND.up.Name, true)
		rig.run(0.1)
		rig.key(Input.BIND.up.Name, false)
		rig.run(0.8)
	end
	return int(8, 22), function()
		if rnd() < 0.2 then
			rig.key(Input.BIND.up.Name, true)
			rig.run(0.1)
			rig.key(Input.BIND.up.Name, false)
		elseif rnd() < 0.2 then
			rig.key(Input.BIND.jump.Name, true)
			rig.run(0.1)
			rig.key(Input.BIND.jump.Name, false)
		else
			pressSome(if rnd() < 0.8 then "Window_" else nil)
		end
	end
end
function EP.boss()
	turn.boss += 1
	local b = bosses[turn.boss % #bosses + 1]
	local mode = if b.hard and rnd() < 0.5 then "hard" else "normal"
	local s = session()
	rig.last = "보스 " .. b.id .. " " .. mode
	local steps = int(16, 34)
	local n = 0
	if free() and s.hero.alive then
		local going = { s }
		for _, o in OTHERS do
			local os_ = World.session(o.p)
			if os_ and os_.hero and os_.hero.alive and rnd() < 0.3 then
				table.insert(going, os_)
			end
		end
		World.enterWeekly(going, b, mode, rnd() < 0.2)
		rig.run(3)
	end
	return steps, function()
		n += 1
		heal()
		local s2 = session()
		local room = s2 and s2.scene and World.room(s2.scene)
		if room and room.weekly and room.weekly.state == "fight" then
			if n == steps - 6 then
				rig.last = "격파 " .. b.id
				Weekly.cleared(room)
				rig.run(rnd() * 6)
				return
			end
			for _, m in room.mobs or {} do -- (체력을 조금씩 깎아 다음 장 · 다음 패턴으로)
				if m.hp and m.maxHp and m.hp > m.maxHp * 0.1 and rnd() < 0.3 then
					m.hp -= m.maxHp * 0.08
				end
			end
		elseif room and room.box and not room.box.opened then
			local c = SCENES.scenes[s2.scene].chest
			s2.hero.x, s2.hero.y = c.x, c.y
			sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", rig.player, c.x, c.y)
			rig.run(0.3)
			rig.key(Input.BIND.up.Name, true)
			rig.run(0.1)
			rig.key(Input.BIND.up.Name, false)
		end
		holdKeys()
		rig.run(0.5)
	end
end
function EP.cash()
	rig.last = "달빛 상점"
	if free() and session().hero.alive then
		World.jump(rig.player, "town")
		rig.run(2)
		rig.ctask.spawn(state.openWin, "cash")
		rig.run(2.5)
	end
	return int(40, 70), function()
		if rnd() < 0.25 then -- (사는 길의 끝: 「구매」 · 「확인」 · 「열기」를 골라 누른다)
			local list = {}
			for _, b in rig.buttons() do
				local name = rig.fullName(b.t)
				for _, w in { "Buy", "Yes", "Ok", "Open", "Again", "Take", "Card", "Gift" } do
					if string.find(name, w, 1, true) then
						table.insert(list, b)
						break
					end
				end
			end
			if #list > 0 then
				local b = pick(list)
				rig.last = "누르기 " .. label(b.t)
				rig.press(b.x, b.y)
				rig.run(0.3)
				return
			end
		end
		pressSome("일")
	end
end
function EP.title()
	rig.last = "캐릭터 고르기로"
	if free() and state.toSelect then
		rig.ctask.spawn(state.toSelect)
		rig.run(2)
	end
	return int(6, 14), function()
		if atTitle() then
			pressSome(nil)
		end
	end
end
-- 다른 사람들: 같은 맵으로 와서 걷고 · 기술을 쓰고 · 파티 · 길드 · 친구 · 파티 찾기를 부탁한다(화면의 사람은 온 것에 답하는 단추를 누른다)
local GUILD = { "view", "create", "invite", "kick", "role", "master", "notice", "check", "find", "apply", "approve", "reject", "accept", "decline", "leave", "donate", "enter", "house" }
local FRIEND = { "view", "send", "accept", "decline", "cancel", "remove", "whisper" }
local function act(o)
	local s = World.session(o.p)
	if not s or not s.hero then
		rig.from(o.p, "Chars", "enter", 1)
		return
	end
	if not s.hero.alive then
		rig.from(o.p, "Return")
		return
	end
	local k = int(1, 9)
	rig.last = "다른 사람 " .. k .. " @" .. tostring(state.sceneKey)
	if k <= 2 then
		rig.from(o.p, "Move", s.hero.x + int(-40, 40), s.hero.y, if rnd() < 0.5 then 1 else -1, pick({ "run", "idle", "jump" }))
	elseif k <= 4 then
		local ids = {}
		for id, lv in s.hero.skills do
			if lv > 0 then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		if #ids > 0 then
			rig.from(o.p, "Skill", pick(ids), int(1, 3), s.hero.x, s.hero.y, if rnd() < 0.5 then 1 else -1)
		end
	elseif k == 5 then
		local what = pick({ "invite", "invite", "accept", "decline", "leave", "who" })
		rig.from(o.p, "Party", what, if what == "invite" then g.UID else nil)
	elseif k == 6 then
		local what = pick(GUILD)
		rig.from(o.p, "Guild", what, pick({ "화면1", "화면2", g.UID, "달빛모임", o.name, 1 }), pick({ 1, 2, nil }))
	elseif k == 7 then
		rig.from(o.p, "Friend", pick(FRIEND), pick({ "화면1", "화면2", "화면3", g.UID }))
	elseif k == 8 then
		local what = pick({ "view", "make", "apply", "withdraw", "accept", "deny", "leave", "start" })
		rig.from(o.p, "Finder", what, if what == "make" then pick(bosses).id else g.UID, pick({ "normal", "hard" }), { title = "같이", step = 1 })
	else
		if rnd() < 0.5 then
			rig.leave(o.p)
			rig.run(1)
			signalBack(o)
		else
			World.jump(o.p, (string.gsub(tostring(session() and session().scene or "town"), "#.*$", "")))
		end
	end
end
function signalBack(o) -- 나간 사람이 다시 들어온다
	o.p = rig.other(o.uid, "fuzz" .. o.uid)
	rig.run(0.5)
	rig.from(o.p, "Ready")
	rig.run(0.5)
	rig.from(o.p, "Chars", "enter", 1)
	rig.run(0.5)
end
local OFFER = { "Ask", "Accept", "Decline", "Invite" }
function EP.people()
	rig.last = "다른 사람들"
	if free() and session().hero.alive then
		if rnd() < 0.5 then
			World.jump(rig.player, "town")
			rig.run(1.5)
		end
		for _, o in OTHERS do
			local s = World.session(o.p)
			if s and s.hero and s.hero.alive then
				World.jump(o.p, (string.gsub(session().scene, "#.*$", "")))
				s.hero.x, s.hero.y = session().hero.x + int(-60, 60), session().hero.y
			end
		end
		local id = pick({ "party", "friend", "guild", "finder", "none" })
		if id ~= "none" then
			rig.ctask.spawn(Windows.open, id, nil, true)
		end
	end
	rig.run(0.5)
	return int(20, 40), function()
		if rnd() < 0.55 then
			act(pick(OTHERS))
		elseif rnd() < 0.4 then
			local list = rig.buttons()
			for _, b in list do
				local name = rig.fullName(b.t)
				for _, w in OFFER do
					if string.find(name, w, 1, true) then
						rig.last = "답하기 " .. label(b.t)
						rig.press(b.x, b.y)
						return
					end
				end
			end
			pressSome("Window_")
		else
			pressSome("Window_")
		end
	end
end
-- 길드: 화면의 사람이 길드를 만들고(없으면) 한 사람을 들인다 → 길드 창의 탭 · 하우스 · 보스
local guildN = 0
function EP.guild()
	rig.last = "길드"
	local s = session()
	if free() and s.hero.alive then
		World.jump(rig.player, "town")
		rig.run(1.6)
		if not s.hero.guild then
			guildN += 1
			g.makeGuild("시험길드" .. string.char(96 + guildN % 26 + 1))
		end
		local o = pick(OTHERS)
		rig.from(rig.player, "Guild", "invite", o.name)
		rig.run(0.6)
		rig.from(o.p, "Guild", "accept")
		rig.run(0.6)
		if rnd() < 0.35 then
			rig.last = "길드 보스"
			rig.from(rig.player, "GuildWar", "enter")
			rig.run(3)
			return int(14, 30), function()
				heal()
				holdKeys()
			end
		end
		rig.ctask.spawn(Windows.open, "guild", nil, true)
		rig.run(1)
	end
	return int(20, 40), function()
		if not Windows.isOpen("guild") and free() and rnd() < 0.5 then
			rig.ctask.spawn(Windows.open, "guild", nil, true)
			rig.run(0.3)
		end
		pressSome("Window_guild")
	end
end
-- 눈길 질주: 시작해서 뛰고 · 숙이고 · 끝까지
function EP.race()
	rig.last = "눈길 질주"
	if free() and session().hero.alive then
		World.jump(rig.player, "town")
		rig.run(2)
		rig.ctask.spawn(function()
			creq("Client/lune/raceView").begin()
		end)
		rig.run(1.5)
	end
	return int(20, 40), function()
		local k = pick({ "Space", "Up", "Down", "Space", "Space" })
		rig.key(k, true)
		rig.run(0.05 + rnd() * 0.4)
		rig.key(k, false)
		rig.run(rnd() * 0.8)
		if rnd() < 0.1 then
			pressSome(nil)
		end
	end
end
-- 룬: 사냥터에 내 룬을 세우고 푼다(화살표는 아무거나 · 가끔 맞게)
function EP.rune()
	rig.last = "룬"
	local s = session()
	if free() and s.hero.alive and s.rune then
		s.rune.h, s.rune.cdUntil, s.rune.retryAt = 100000, 0, 0
		local hunt = {}
		for _, key in scenes do
			local sc = SCENES.scenes[key]
			if sc.mobs and #sc.mobs > 2 and not sc.boss then
				table.insert(hunt, key)
			end
		end
		World.jump(rig.player, pick(hunt))
		rig.run(2.5)
		local m = s.rune.mine
		if m then
			s.hero.x, s.hero.y = m.x, m.y
			sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", rig.player, m.x, m.y)
			rig.run(0.5)
			rig.key(Input.BIND.up.Name, true)
			rig.run(0.1)
			rig.key(Input.BIND.up.Name, false)
			rig.run(0.6)
		end
	end
	return int(6, 14), function()
		heal()
		local arrows = s and s.rune and s.rune.try and s.rune.try.arrows
		if arrows and rnd() < 0.6 then
			for _, a in arrows do
				local name = if type(a) == "string" then a else ({ "Up", "Down", "Left", "Right" })[a]
				name = string.upper(string.sub(tostring(name), 1, 1)) .. string.sub(tostring(name), 2)
				if not table.find(KEYS, name) then
					name = pick({ "Up", "Down", "Left", "Right" })
				end
				rig.key(name, true)
				rig.run(0.1)
				rig.key(name, false)
				rig.run(0.1)
			end
		else
			tapKey()
		end
	end
end
-- 퀘스트의 장면들: 아무 맵에서나 하나씩 틀고 넘긴다 · 건너뛴다
local CINES = sreq("ReplicatedStorage/shared/lune/cine").DATA.list
turn.cine = int(0, #CINES)
function EP.cine()
	turn.cine += 1
	local def = CINES[turn.cine % #CINES + 1]
	rig.last = "장면 " .. tostring(def.id)
	if free() and session().hero.alive then
		local key = def.scene or def.at
		if type(key) == "string" and SCENES.scenes[key] then
			World.jump(rig.player, key)
			rig.run(2)
		end
		table.insert(state.cineQueue, def)
		rig.run(1)
	end
	return int(8, 20), function()
		local r = rnd()
		if r < 0.6 then
			rig.key(Input.BIND.jump.Name, true)
			rig.run(0.1 + rnd())
			rig.key(Input.BIND.jump.Name, false)
		elseif r < 0.7 then
			pressSome(nil)
		else
			rig.run(1.5)
		end
	end
end
-- 산타 레이드(마을에서 들어간다 — 2026-12-21 S829b: 그 전에는 마을에 산타를 불렀다) · 눈싸움(큰 마을)
function EP.santa()
	rig.last = "산타"
	if free() and session().hero.alive then
		World.jump(rig.player, "town")
		rig.run(2)
		if rnd() < 0.5 then
			World.santaEnter(session(), false, true) -- (날짜와 상관없이 · 혼자 — 관리 창의 「산타 레이드 입장」과 같은 길)
		end
		rig.run(1)
		for _, o in OTHERS do
			World.jump(o.p, "town")
		end
	end
	return int(16, 34), function()
		heal()
		local r = rnd()
		if r < 0.35 and free() then
			rig.from(rig.player, "Snow", pick({ "throw", "scoop" }), if rnd() < 0.5 then 1 else -1)
		elseif r < 0.6 then
			local b = findButton("Snow") or findButton("snow")
			if b then
				rig.last = "눈 단추"
				rig.press(b.x, b.y)
			end
			local x = int(300, 1600)
			rig.press(x, 500)
		elseif r < 0.8 then
			toSpot()
		else
			holdKeys()
		end
		rig.run(0.6)
	end
end
-- 새 캐릭터: 고르기 화면에서 하나 지우고(열 칸이 찼으면) 새로 만든다 → 꿈(튜토리얼)
function EP.newbie()
	rig.last = "새 캐릭터"
	if free() and state.toSelect then
		rig.ctask.spawn(state.toSelect)
		rig.run(2.5)
		local b = findButton("Bottom.Create")
		if b then
			rig.press(b.x, b.y)
			rig.run(0.6)
			for _ = 1, 12 do
				pressSome("Title")
				rig.run(0.2)
				for _, d in rig.buttons() do
					if d.t:IsA("TextBox") then
						rig.press(d.x, d.y)
						rig.run(0.1)
						if rig.focused == d.t then
							d.t.Text = "새싹" .. int(1, 999)
							rig.run(0.1)
							d.t:ReleaseFocus(true)
						end
						break
					end
				end
				for _, name in { "Check", "Make", "BurnYes", "Make" } do
					local m = findButton(name)
					if m and rnd() < 0.7 then
						rig.last = "만들기 " .. name
						rig.press(m.x, m.y)
						rig.run(0.5)
					end
				end
				if not atTitle() then
					break
				end
			end
			rig.run(4)
		end
	end
	return int(15, 30), function()
		if atTitle() then
			enterAs(nil)
		else
			local r = rnd()
			if r < 0.5 then
				holdKeys()
			elseif r < 0.75 then
				toSpot()
			else
				pressSome(nil)
			end
		end
	end
end
-- 일하는 주민의 창(상점 · 창고 · 대장간 · 주화 상점 · 경매장 · 의뢰소)을 열고 그 안만 누른다 · 가방의 물건을 하나하나 누르고 상세 판의 단추를 누른다
function EP.work()
	turn.npc += 1
	local w = workers[turn.npc % #workers + 1]
	for _ = 1, 40 do
		if Items.data.NPCDO[w.npc.id] then
			break
		end
		turn.npc += 1
		w = workers[turn.npc % #workers + 1]
	end
	if free() and session().hero.alive then
		goTo(w.key, w.npc.x, w.npc.y)
		rig.last = "일하는 주민 " .. tostring(w.npc.id)
		rig.ctask.spawn(state.openNpc, w.npc)
		rig.run(0.8)
	end
	return int(20, 45), function()
		pressSome("일")
	end
end
function EP.bag()
	rig.last = "가방의 물건"
	if free() and session().hero.alive then
		rig.ctask.spawn(Windows.open, "bag", nil, true)
		rig.run(0.5)
	end
	return int(25, 50), function()
		if not Windows.isOpen("bag") and free() then
			rig.ctask.spawn(Windows.open, "bag", nil, true)
			rig.run(0.3)
		end
		pressSome("일")
	end
end
function EP.finder()
	rig.last = "파티 찾기"
	if free() and session().hero.alive then
		for _, o in OTHERS do
			rig.from(o.p, "Finder", "make", pick(bosses).id, pick({ "normal", "hard" }), { title = "같이", step = 1 })
		end
		rig.run(0.5)
		rig.ctask.spawn(Windows.open, "finder", nil, true)
		rig.run(0.6)
	end
	return int(20, 40), function()
		if rnd() < 0.2 then
			rig.from(pick(OTHERS).p, "Finder", pick({ "apply", "accept", "deny", "withdraw", "start", "leave" }), g.UID)
			rig.run(0.2)
		end
		pressSome("일")
	end
end
local EPS = { "work", "work", "work", "bag", "bag", "finder", "cash", "cash", "window", "window", "window", "npc", "npc", "npc", "boss", "boss", "cash", "title", "people", "people", "guild", "race", "rune", "cine", "cine", "santa", "newbie" }

local grown = {}
local every = 50
local left, step = 0, nil
for n = 1, CALLS do
	if left > 0 and step then
		left -= 1
		step()
	elseif atTitle() then
		if rnd() < 0.5 then
			rig.last = "캐릭터로 들어가기"
			enterAs(nil)
		else
			pressSome()
		end
	elseif rnd() < 0.09 then
		left, step = EP[pick(EPS)]()
	else
		local r = rnd()
		if r < 0.55 then
			pressSome()
		elseif r < 0.72 then
			holdKeys()
		elseif r < 0.83 then
			tapKey()
		elseif r < 0.92 then
			toSpot()
		elseif r < 0.96 then
			jump()
		else
			special()
		end
	end
	rig.run(rnd() * 0.4)
	if n % every == 0 then
		local after = rig.last
		local ok, why = canWalk()
		if not ok then
			rig.last = after
			rig.report("멈춤", why)
		end
		table.insert(grown, rig.alive)
		if LONG and rig.alive > 5000 then -- (무엇이 많은가)
			local by, rows = {}, {}
			for _, d in rig.playerGui:GetDescendants() do
				local name = string.gsub(string.gsub(rig.fullName(d), "^.*LuneStage%.", ""), "%d+", "n")
				name = string.match(name, "^[^.]*%.?[^.]*%.?[^.]*%.?[^.]*") or name
				by[name] = (by[name] or 0) + 1
			end
			for name, c in by do
				table.insert(rows, { name, c })
			end
			table.sort(rows, function(a, b)
				return a[2] > b[2]
			end)
			local list = {}
			for k = 1, math.min(6, #rows) do
				list[k] = rows[k][1] .. "=" .. rows[k][2]
			end
			print(("[많다] %d번 %d개 @%s: %s"):format(n, rig.alive, tostring(state.sceneKey), table.concat(list, " · ")))
		end
		if LONG and n % (every * 10) == 0 then
			dump(("%d번 · %s"):format(n, why))
		end
	end
end
if LONG then
	dump("끝")
end
-- 알아 두기만 하는 것: 부순 창에 붙이려던 것(창을 닫은 뒤 온 대답이 사라진 칸을 그린다 — 화면에 보이지 않고 로블록스에서도 조용하다) · 문의 거절 알림
local HARMLESS = { "^붙이기", "문이 열리지 않았다", "'Coupon' 요청 인자" } -- (쿠폰: 200자가 넘는 글 — 화면에는 「쓸 수 없는 쿠폰입니다.」가 뜬다)
local bad = {}
for _, key in rig.order do
	local e = rig.errors[key]
	local quiet = false
	for _, pat in HARMLESS do
		quiet = quiet or string.find(key, pat) ~= nil
	end
	local line = ("ERR %d번 [%s 뒤] %s"):format(e.n, e.after, key)
	if not quiet then
		table.insert(bad, line)
	end
	if LONG then
		print("  " .. line)
	end
end
if LONG then
	local nButtons = 0
	for _ in pressed do
		nButtons += 1
	end
	print(("[screen] 단추 %d가지"):format(nButtons))
end
expect(#bad == 0, ("%d번 마구 눌러도 화면 · 서버에 오류 · 멈춤 · 어긋남이 없다(씨앗 %d · %s)"):format(CALLS, SEED, WHO) .. (if #bad > 0 then " — " .. table.concat(bad, "\n    ", 1, math.min(#bad, 6)) else ""))
local most = 0
for _, v in grown do
	most = math.max(most, v)
end
expect(most < 9000, ("화면의 인스턴스가 쌓이지 않는다(가장 많을 때 %d)"):format(most))
g.close()
