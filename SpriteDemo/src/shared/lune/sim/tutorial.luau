-- 튜토리얼 「달빛 꿈」(2026-10-14) — 새 캐릭터가 사당에서 깨어나기 전의 꿈에서 조작을 하나씩 익힌다(메이플스토리 「테라 블링크」의 번호 붙은 미션처럼).
--  사용자: "처음 게임을 시작하고 별도의 스타트맵을만들어서 거기서 조작을 알려주는 튜토리얼이 필요해 메이플스토리의 테라블링크를 예로들면 되겠다" · 고르신 것: 깨기 전의 꿈 · 안내자 샛별.
--  자료는 공방 js/lune/design/tutorial.js(→ data/ui.generated.luau의 tutorial). 화면이 필요 없는 셈만 여기에 둔다 — 서버(진행을 저장) · 화면(미션 판) · 자동 검사가 같이 쓴다.
--  캐릭터의 tut = { step = 지금 할 미션(1부터), n = 그 미션에서 센 수(수련 인형), done = 꿈에서 깨어났는가 }.
--  미션이 끝나는 때(check)는 둘로 나뉜다: 서버가 아는 일(kill · pickup · potion · stat · sp — 잡기 · 줍기 · 물약 · 능력치 · 스킬 찍기)은 서버가 세고,
--  화면만 아는 일(walk · zone · drop · talk · skill · window)은 화면이 "끝냈다"고 알리면 서버가 그 미션의 차례인지만 보고 넘긴다(꿈의 보상은 없다 — 속여도 얻는 것이 없다).
--  마지막 미션(exit)은 빛나는 문으로 나가는 것 — 서버의 문(onTravel)이 그 차례일 때만 열어 준다.
local UIG = require(script.Parent.Parent.data["ui.generated"])

local T = {}
T.DATA = UIG.tutorial
T.SCENE = T.DATA.scene
-- 직업의 첫 장면이 곧 조작을 익히는 싸움인 판(2026-12-26 S864 — 아르테의 「마지막 싸움」): 같은 미션 판 · 같은 셈으로 돈다. 캐릭터의 tut.course = 그 직업
--  courses[직업] = { scene, name, exit(끝나고 깨어나는 곳), look(그동안의 몸 그림), outro(문을 닫을 때의 장면), skill(첫 기술을 부르는 이름), shut(미션이 남았는데 문을 눌렀을 때), steps }
T.COURSES = T.DATA.courses or {}
local function dataOf(t: any)
	return if t and t.course and T.COURSES[t.course] then T.COURSES[t.course] else T.DATA
end
T.dataOf = dataOf
local byScene = {}
for _, c in T.COURSES do
	byScene[c.scene] = c
end
local function baseOf(key: any): any
	return if type(key) == "string" then (string.match(key, "^(.-)#c?w?p?[nh]?%d+$") or key) else key
end
-- 그 장면(방)이 꿈인가(그 직업의 판도): 꿈은 들어갈 때마다 따로 된 방(dream#번호 — 파티마다 따로 들어가는 장면 · 2026-10-21)이라 이름 뒤의 #번호를 떼고 본다
function T.isDream(key: any): boolean
	local base = baseOf(key)
	return base == T.SCENE or byScene[base] ~= nil
end
-- 그 장면에서 쓰는 몸 그림(없으면 그 직업의 것 그대로): 「마지막 싸움」의 아르테는 등에 옛 나무 활을 멨다
function T.lookOf(who: string, key: any): string
	local c = byScene[baseOf(key)]
	return if c and c.cls == who and c.look then c.look else who
end
T.STEPS = T.DATA.steps
T.TOTAL = #T.DATA.steps
T.SERVER = { kill = true, pickup = true, potion = true, stat = true, sp = true } -- 서버가 세는 일(능력치 · 스킬 찍기는 2026-10-14 둘째 판)
T.CLIENT = { walk = true, zone = true, drop = true, talk = true, skill = true, window = true } -- 화면이 알리는 일

-- 새 캐릭터의 튜토리얼(꿈에서 시작한다 — 제 판이 있는 직업은 그 판에서)
function T.new(class: string?)
	return { step = 1, n = 0, done = false, course = if class and T.COURSES[class] then class else nil }
end
function T.total(t: any): number
	return #dataOf(t).steps
end

-- 다 마친 것(이미 있던 캐릭터 · 자란 캐릭터 · 건너뛴 캐릭터)
function T.finished()
	return { step = T.TOTAL + 1, n = 0, done = true }
end

-- 저장된 것을 되살린다: 꼴이 이상하거나 없으면(튜토리얼이 생기기 전의 캐릭터) 마친 것으로
function T.unpack(v: any)
	local course = if typeof(v) == "table" and typeof(v.course) == "string" and T.COURSES[v.course] then v.course else nil
	if typeof(v) ~= "table" or typeof(v.step) ~= "number" or v.step ~= math.floor(v.step) or v.step < 1 or v.step > (if course then #T.COURSES[course].steps else T.TOTAL) + 1 then
		return T.finished()
	end
	return { step = v.step, n = if typeof(v.n) == "number" then math.max(0, math.floor(v.n)) else 0, done = v.done == true, course = course }
end

function T.pack(t)
	return { step = t.step, n = t.n, done = t.done, course = t.course }
end

-- 지금 할 미션의 자료(없으면 nil — 다 했다)
function T.current(t)
	if not t or t.done then
		return nil
	end
	return dataOf(t).steps[t.step]
end

-- 그 미션의 할 일의 갈래(check의 첫 열쇠): "walk" · "zone" · "drop" · "talk" · "skill" · "kill" · "pickup" · "potion" · "window" · "exit"
function T.kind(def): string
	for k in def.check do
		if k ~= "pass" then -- (pass = 시간이 지나면 넘어가는 덧붙임이지 할 일의 갈래가 아니다 — S668)
			return k
		end
	end
	return ""
end

-- 다음 미션으로(한 칸)
local function advance(t)
	t.step += 1
	t.n = 0
end

-- 서버가 아는 일이 일어났다(잡기 · 줍기 · 물약). 지금 미션이 그 일이면 세고, 다 했으면 넘긴다. 넘겼으면 true
function T.onEvent(t, kind: string): boolean
	local def = T.current(t)
	if not def or T.kind(def) ~= kind then
		return false
	end
	local need = if kind == "kill" then def.check.kill else 1
	t.n += 1
	if t.n >= need then
		advance(t)
		return true
	end
	return false
end

-- 화면이 "n째 미션을 끝냈다"고 알렸다: 그 미션이 지금 차례이고 화면만 아는 일이면 넘긴다. 넘겼으면 true
function T.report(t, n: any): boolean
	local def = T.current(t)
	if not def or n ~= t.step or not T.CLIENT[T.kind(def)] then
		return false
	end
	advance(t)
	return true
end

-- 빛나는 문으로 나갈 수 있는가(마지막 미션의 차례)
function T.canExit(t): boolean
	local def = T.current(t)
	return def ~= nil and T.kind(def) == "exit"
end

-- 꿈에서 깨어났다(문으로 나갔다 · 건너뛰었다)
function T.finish(t)
	t.step, t.n, t.done = T.total(t) + 1, 0, true
end

-- 잡으면 물약을 떨어뜨리는가: 줍기 · 물약 미션이 아직 남았을 때만(직업의 판 — 그 뒤의 무리는 떨어뜨리지 않는다). 꿈은 전처럼 늘
function T.dropsPotion(t): boolean
	if not t.course then
		return true
	end
	for i, def in dataOf(t).steps do
		if i >= t.step and (def.check.pickup or def.check.potion) then
			return true
		end
	end
	return false
end

-- ---------- 화면이 보는 것 ----------
-- 「아래로 내려가기」에서 「내려왔다」로 치는 높이(점 — 미션이 시작될 때 선 자리보다 이만큼 낮은 땅에 서면. 높은 바위 → 얇은 발판도 4줄 차이라 넉넉히 넘는다)
T.DROP_DOWN = 8

-- 화면만 아는 일이 끝났는가. s = { walked(처음 자리에서 걸은 점), zone(지금 선 미션 자리의 id), drop(얇은 발판을 ↓ + 뛰기로 내려왔다),
--  down(그 미션이 시작될 때 선 자리보다 낮은 땅에 선 점 — 걸어 내려와도 · 떨어져도), wait(그 미션의 차례가 된 뒤 지난 초), talked(말을 끝낸 주민 id), skill(첫 사냥기를 썼다), windows(열린 창 { [id] = true }) }
--  check.pass(초) = 그 미션을 못 해도 그만큼 지나면 그냥 넘어간다(2026-12-07 S668 사용자 "달빛꿈 완화해 그냥 통과되게" — 「아래로 내려가기」 5초)
function T.met(def, s): boolean
	local c = def.check
	if c.pass and (s.wait or 0) >= c.pass then
		return true
	end
	if c.walk then
		return (s.walked or 0) >= c.walk
	elseif c.zone then
		return s.zone == c.zone
	elseif c.drop then
		return s.drop == true or (s.down or 0) >= T.DROP_DOWN -- (어느 길로 내려와도 — S668)
	elseif c.talk then
		return s.talked == c.talk
	elseif c.skill then
		return s.skill == true
	elseif c.window then
		return s.windows ~= nil and s.windows[c.window] == true
	end
	return false
end

-- 그 자리(맵의 tut 구역)에 서 있는가: zones = 장면의 tut([{ id, a, b, y }] — 도트) → 선 구역의 id
function T.zoneAt(zones, x: number, y: number, ground: boolean): string?
	if not ground or not zones then
		return nil
	end
	for _, z in zones do
		if x >= z.a and x < z.b and math.abs(y - z.y) <= 2 then
			return z.id
		end
	end
	return nil
end

-- 미션 판의 글. touch = 스마트폰 단추인가 · key(하는 일) → 키 이름 · skill = 첫 사냥기의 「키 이름」 · potion = 물약이 놓인 칸의 「키」
function T.head(t): string
	local W = T.DATA.words
	local def = T.current(t)
	local total = T.total(t)
	local n = if def then t.step else total
	return (string.gsub(string.gsub(string.gsub(W.head, "{name}", dataOf(t).name), "{n}", tostring(n)), "{total}", tostring(total)))
end

function T.line(def, touch: boolean, key: (string) -> string, skill: string?, potion: string?): string
	local text = if touch then def.touch else def.pc
	text = string.gsub(text, "{key:([%w:]+)}", function(what)
		return key(what)
	end)
	text = string.gsub(text, "{skill}", skill or key("skill"))
	text = string.gsub(text, "{potion}", potion or "물약 칸의 키")
	return text
end

-- 수련 인형 미션의 셈(「수련 인형 잡기 2/3」처럼 — 판의 첫 줄 뒤에)
function T.count(t): string?
	local def = T.current(t)
	if def and def.check.kill then
		return ("%d/%d"):format(t.n, def.check.kill)
	end
	return nil
end

-- 판의 첫 줄: 제목(본문 글씨 · 폭 headW) 옆에 샛별의 말(작은 글씨 · 폭 sayW)이 들어가는가 — 안 들어가면 말을 아랫줄로 내리고 판을 한 줄 키운다
--  (2026-11-16 사용자: "영어 번역 문제생긴게 있어 누락된게 꽤있다" — 영문은 「Moonlight Dream 7/13 · Beat the Training Dummy」처럼 제목이 길어 말이 판 밖으로 나갔다)
function T.sayBelow(headW: number, sayW: number): boolean
	return 12 + headW + 10 + sayW > T.DATA.panel.w - 12
end

return T
