-- 퀘스트의 셈 — 받기 · 잡은 것 세기 · 다 됐는지 · 돌려주기. 화면도 서버도 모르는 순수한 셈이다.
--  자료는 data/quests.generated.luau(공방 js/lune/design/questplay.js에서 내보낸 것): 누구에게서 받고 · 무엇을 몇 개 · 누구에게 돌려주고 · 무엇을 받나.
--  사람마다의 상태(book) = { [퀘스트 id] = { done = 끝냈는가, c = { [할 일 차례] = 지금까지의 수 } } } — 받지 않은 퀘스트는 들어 있지 않다.
--  서버는 캐릭터의 표에(h.quests), 클라이언트는 서버가 보내 준 것을 그대로 갖고 같은 함수로 주민 머리 위의 표시와 알리미를 셈한다.
local D = require(script.Parent.Parent.data["quests.generated"])

local Q = {}
Q.list = D.list
Q.MAX_ACTIVE = 10 -- 한 번에 받아 둘 수 있는 수

local byId = {}
for i, def in D.list do
	byId[def.id] = def
	def.order = i
end

function Q.def(id: any)
	return if typeof(id) == "string" then byId[id] else nil
end

-- ---------- 직업마다 다른 줄(2026-12-24 S851 — 아르테의 시작 세계 「사슴신의 숲」) ----------
--  사용자 2026-12-24: "처음 스토리라인은 아예달라야지 … 아르테전용 마을만들어서 퀴스트라인 별개로 둬야한다" · "다른캐릭터들이랑 공유하거나 같은퀘스트가 있으면안되는거야".
--  def.cls = 그 직업만 받는 퀘스트. book이 누구의 것인지는 Q.bind가 붙여 둔다(표의 꼬리표 — 저장 · 보내는 꼴 · 세는 고리에는 나오지 않는다):
--   서버 = sim/hero.luau의 Hero.new · unpack, 화면 = 서버가 보낸 book을 받는 두 곳(boot · questLink).
--  D.homeOf[직업] = { region = 그 세계의 지역, town = 그 세계의 마을, leave = 끝내면 그 세계를 떠난 것, skip = 다른 직업들의 시작 지역(이 직업은 그 줄을 받지 않는다) }
function Q.bind(book, cls: any)
	return setmetatable(book, { cls = cls })
end
local function clsOf(book): any
	local mt = if typeof(book) == "table" then getmetatable(book) else nil
	return if typeof(mt) == "table" then mt.cls else nil
end
Q.clsOf = clsOf
-- 다른 세계에서 시작한 직업인가(그 자료) — 그 세계가 생기기 전에 만들어 다른 직업들의 줄을 시작한 캐릭터는 하던 대로(nil)
local function originOf(book)
	local home = D.homeOf and D.homeOf[clsOf(book)]
	return if home and not book[D.first.quest] then home else nil
end
Q.originOf = originOf
-- 그 직업의 첫 걸음 { quest, scene, npc, learn, hunt }(다른 세계에서 시작한 직업만 — 공방 questplay.js FIRST_OF)
function Q.firstOf(book)
	return if originOf(book) then D.firstOf[clsOf(book)] else nil
end
-- 아직 제 세계에 사는가: 그 세계의 자료(떠났으면 nil)
function Q.homeOf(book)
	local home = originOf(book)
	return if home and not (book[home.leave] and book[home.leave].done) then home else nil
end
-- 이 사람에게 아예 없는 퀘스트인가(받지도 · 보이지도 않는다)
local function notMine(book, def): boolean
	if def.cls then
		return def.cls ~= clsOf(book) or originOf(book) == nil
	end
	local home = originOf(book)
	-- own(2026-12-26 S864) = 그 세계를 떠난 뒤에도 제 메인 줄이 있다: 다른 직업들의 메인 · 전직 퀘스트를 받지 않는다(부탁 · 보스 · 던전 · 일일 의뢰는 같이 한다)
	return home ~= nil and (def.region == home.skip or Q.homeOf(book) ~= nil or (home.own ~= nil and (def.kind == "main" or def.kind == "job")))
end
Q.notMine = notMine
-- 앞의 것(after)을 끝냈는가 — 이 사람에게 없는 줄의 퀘스트면 끝낸 것으로 친다(아르테가 은달 항구에서 1지역 다음 이야기를 잇는다 · 마을의 나루도 다시 탈 수 있다)
--  eq(2026-12-26 S864) = 다른 직업의 메인을 대신하는 제 메인: 그것을 끝냈으면 끝낸 것으로 친다(그 메인 뒤에 열리는 배 · 문 · 주간 보스의 퀘스트 · 일일 의뢰)
local function past(book, id: any): boolean
	if book[id] and book[id].done then
		return true
	end
	local home, def = originOf(book), byId[id]
	if not home or not def or def.cls then
		return false
	end
	local own = home.eq and home.eq[id]
	return def.region == home.skip or (own ~= nil and book[own] ~= nil and book[own].done == true)
end
-- 다른 직업의 메인 id를 이 사람의 것으로: 대신하는 제 메인이 있으면 그것(없으면 그대로)
function Q.mine(book, id: any): any
	local home = originOf(book)
	return if home and home.eq and home.eq[id] then home.eq[id] else id
end

-- 시작 지역의 줄(업적 「산골의 이야기」 같은 것이 센다): 다른 세계에서 시작한 직업은 제 세계의 것
function Q.lineRegion(book, region: any): any
	local home = if book then originOf(book) else nil
	return if home and home.skip == region then home.region else region
end
-- 이 사람에게 없는 퀘스트를 하는 중이면 거둔다(2026-12-26 S864 — 아르테가 제 메인 줄을 갖기 전에 다른 직업의 메인을 받아 둔 캐릭터). 끝낸 것은 그대로 둔다
function Q.dropForeign(book)
	for id, st in book do
		local def = byId[id]
		if def and not st.done and notMine(book, def) then
			book[id] = nil
		end
	end
end
-- 그 주민이 지금 이 사람에게 하는 혼잣말(2026-12-26 S864 — 아르테가 숲을 떠나면 마을이 아르테를 잊는다): 끝낸 퀘스트 가운데 가장 뒤의 것. 없으면 nil(하던 말 그대로)
function Q.saidOf(book, npc: any): { string }?
	local list = if typeof(npc) == "string" and D.later then D.later[npc] else nil
	local out = nil
	if list and originOf(book) then
		for _, r in list do
			if past(book, r.after) then
				out = r.lines
			end
		end
	end
	return out
end
-- 처음 인사하는 사람에게 덧붙이는 물음과 대답(아르테의 「하얀 달」 — 만월성을 묻는다). 그 퀘스트를 하는 중이 아니면 nil
function Q.askOf(book, npc: any): { string }?
	local A = D.ask
	local st = A and book and book[A.quest]
	local line = if st and not st.done and typeof(npc) == "string" then A.lines[npc] else nil
	return if line then { "@hero " .. A.hero, line } else nil
end

-- 할 일 하나를 화면에 적는 꼴: 「수습 검병 3/5」 · 들르는 일은 「달맞이 광장 들르기」 · 다 했으면 「… ✓」
function Q.stepText(step, have: number): string
	if step.type == "visit" then
		return ("%s 들르기%s"):format(step.name, if have >= step.n then " ✓" else "")
	elseif step.type == "meet" then
		return ("%s 만나기%s"):format(step.name, if have >= step.n then " ✓" else "") -- 처음 인사(2026-10-16 — 만나면 그 사람의 기능이 열린다)
	end
	return ("%s %d/%d"):format(step.name, math.min(have, step.n), step.n)
end

-- 받침이 있으면 a, 없으면 b(을 · 를 / 이 · 가)를 고른다 — 한글로 끝나지 않으면 a
local function josa(word: string, a: string, b: string): string
	local last = nil
	for _, code in utf8.codes(word) do
		last = code
	end
	if last and last >= 0xAC00 and last <= 0xD7A3 and (last - 0xAC00) % 28 == 0 then
		return b
	end
	return a
end
Q.josa = josa

-- 그 일을 어디서 무엇을 잡아 하는가: 「달그림자 사냥터의 검병을 잡으면 떨어진다」 · 「마을 어귀에 있다」
--  사용자 2026-10-07: "뭘잡아야 갑옷조각이 나오는지를 자연스럽게 적어둬야 퀘스트를 진행할거아닙니까 이렇게 적으면 누가 어떻게 알아요"
-- 그 일을 하는 맵(2026-12-26 S864): 잡는 맵과 ↑를 누르는 맵이 다른 퀘스트는 할 일마다 at을 적는다(없으면 그 퀘스트의 맵)
local function stepScene(def, step): any
	return if typeof(step.at) == "string" then step.at else def.scene
end
Q.stepScene = stepScene
function Q.stepHint(def, step): string
	local SCENES = require(script.Parent.Parent.data["scenes.generated"])
	local COMBAT = require(script.Parent.Parent.data["combat.generated"])
	local where = stepScene(def, step)
	local scene = where and SCENES.scenes[where]
	local place = if scene then scene.name else "이 근처"
	local mob = COMBAT.mobs[step.mob]
	local name = if mob then mob.name else step.name
	if step.type == "gather" then
		return ("%s의 %s에게서 떨어진다"):format(place, name) -- (조사를 고르지 않는 말 — 영문은 틀 하나로 바꾼다: 2026-10-27)
	elseif step.type == "use" then
		return ("%s — %s 앞에서 ↑"):format(place, step.place) -- 맵에 놓인 것 앞에서 ↑를 누르는 일
	elseif step.type == "visit" then
		return ("%s에 가 본다"):format(step.name) -- 그 맵에 들어가면 된다(2026-10-16)
	elseif step.type == "meet" then
		local town, house = Q.placeParts(Q.npcScene(def, step.npc)) -- (집 안이면 그 마을과 집 — 2026-11-28)
		if house then
			return ("%s 「%s」 — %s에게 말을 건다"):format(town, house, step.name)
		end
		return ("%s — %s에게 말을 건다"):format(town or place, step.name)
	end
	return ("%s에 있다"):format(place)
end

-- 아직 다 하지 못한 일들의 길잡이(퀘스트 창에 적는다)
function Q.hints(book, id: string): { string }
	local def, st = byId[id], book[id]
	local out = {}
	if def and st then
		for i, step in def.steps do
			if (st.c[i] or 0) < step.n then
				table.insert(out, Q.stepHint(def, step))
			end
		end
	end
	return out
end

-- 알리미에 적는 한 줄: 모으는 일은 떨어뜨리는 졸개의 이름을 앞에 — 「검병 · 갑옷 조각 0/8」
function Q.trackText(step, have: number): string
	if step.type == "gather" then
		local COMBAT = require(script.Parent.Parent.data["combat.generated"])
		local mob = COMBAT.mobs[step.mob]
		if mob then
			return ("%s · %s"):format(mob.name, Q.stepText(step, have))
		end
	end
	return Q.stepText(step, have)
end

-- 받아 둔 퀘스트의 할 일이 다 됐는가
function Q.isReady(book, id: string): boolean
	local def, st = byId[id], book[id]
	if not def or not st or st.done then
		return false
	end
	for i, step in def.steps do
		if (st.c[i] or 0) < step.n then
			return false
		end
	end
	return true
end

-- 던전 문의 퀘스트(「!!」 dq01 ~ — 끝내면 그 던전의 문이 열린다): 그 던전의 레벨 상한(lvMax)을 넘은 캐릭터에게는 띄우지 않는다(2026-12-03 점검 —
--  그 전: 버닝으로 Lv.46이 된 캐릭터도 「수정 거울숲」(Lv.30 ~ 40)의 퀘스트를 받아 끝내고 「하루 한 번 들 수 있다」는 말을 들은 뒤 문에서 「Lv.40까지」로 막혔다). 이미 받은 것은 그대로 끝낼 수 있다
local DUNGEON_CAP = nil :: { [string]: number }?
function Q.dungeonCap(id: any): number?
	if not DUNGEON_CAP then
		local caps = {}
		for _, t in require(script.Parent.Parent.data["city.generated"]).dungeon.tiers do
			if typeof(t.quest) == "string" and typeof(t.lvMax) == "number" then
				caps[t.quest] = t.lvMax
			end
		end
		DUNGEON_CAP = caps
	end
	return (DUNGEON_CAP :: { [string]: number })[id]
end

-- 퀘스트의 지금 모습: "done" 끝냄 · "ready" 돌려주면 된다 · "active" 하는 중 · "open" 받을 수 있다 · "locked" 아직 못 받는다
function Q.state(book, level: number, id: string): string
	local def, st = byId[id], book[id]
	if not def then
		return "locked"
	elseif st then
		return if st.done then "done" elseif Q.isReady(book, id) then "ready" else "active"
	elseif not def.playable or level < def.lv or notMine(book, def) then
		return "locked"
	elseif Q.dungeonCap(id) and level > (Q.dungeonCap(id) :: number) then
		return "locked" -- (위 Q.dungeonCap — 그 던전에 더는 들어갈 수 없는 레벨)
	elseif def.reveal and not require(script.Parent.reveal).open(def.reveal) then
		return "locked" -- 그 보스가 아직 출현하지 않았다(2026-11-05 — sim/reveal.luau · 용암 거인의 「다시 깨어난 분화구」)
	elseif def.after and not past(book, def.after) then
		return "locked"
	elseif def.kind == "job" and def.reward.job and def.reward.job > 2 then
		-- 전직은 차례대로(2026-10-18 검토): 앞 차수의 전직 퀘스트를 끝내야 받는다 — 2차를 건너뛰고 Lv.60에 3차를 받아 돌려주면
		--  전직은 되지 않고(Hero.advance는 바로 다음 차수만) 퀘스트만 끝나 3차를 영영 못 했다
		local prev = Q.jobQuest(def.reward.job - 1, book)
		if prev and not (book[prev.id] and book[prev.id].done) then
			return "locked"
		end
	end
	return "open"
end

local function activeCount(book): number
	local n = 0
	for _, st in book do
		if not st.done then
			n += 1
		end
	end
	return n
end
-- 받아 둔(아직 끝내지 않은) 퀘스트의 수 — 화면도 같은 셈으로 「가득」을 먼저 알린다(Q.view의 꼴에도 쓴다 · 2026-12-11 S722)
Q.activeCount = activeCount
Q.FULL = "퀘스트를 10개까지만 받는다 — 하던 것을 끝내거나 퀘스트 창에서 포기한다" -- (까닭과 할 일 — 2026-12-27 S868 · 10 = Q.MAX_ACTIVE)

-- 그 지역의 퀘스트 줄에서 아직 끝내지 않은 퀘스트가 잡게 하는 몬스터 { [몬스터] = true } — 일일 의뢰가 피한다(sim/daily.luau — 2026-10-15
--  사용자: "메인퀘스트에서 궁병잡는거 중간에 일일퀘스트도 자연스럽게하면 너무 반복됩니다")
function Q.lineMobs(book, region: string): { [string]: boolean }
	local out = {}
	for _, def in D.list do
		if def.line and def.region == region and def.playable and not (book[def.id] and book[def.id].done) then
			for _, step in def.steps do
				if step.mob then
					out[step.mob] = true
				end
			end
		end
	end
	return out
end

-- 받는다
function Q.accept(book, level: number, id: any): (boolean?, string?)
	local def = Q.def(id)
	if not def then
		return nil, "없는 퀘스트다"
	end
	local state = Q.state(book, level, id)
	if state == "locked" then
		return nil, if level < def.lv then ("Lv.%d부터 받는다"):format(def.lv) else "아직 받을 수 없다"
	elseif state ~= "open" then
		return nil, "이미 받은 퀘스트다"
	elseif activeCount(book) >= Q.MAX_ACTIVE then
		return nil, Q.FULL
	end
	book[id] = { done = false, c = {} }
	return true
end

-- 저절로 받는 퀘스트(자료의 auto) — 지금은 하나도 없다: 모든 퀘스트는 주는 주민에게 말을 걸어 받는다
--  (사용자 2026-10-11: "퀘스트를 부여해주는 npc 랑 말을하고 퀘스트를 수락해야 퀘스트가 수락되고 … 정석적으로". 전에는 새 캐릭터의 「첫 기술」과 전직 퀘스트를 여기서 저절로 받았다.)
--  공방의 검사가 auto를 막는다.
-- 이어 받는 줄(자료의 flow — 2026-12-25 S855 아르테의 숲: 사용자 "퀘스트 하나 마치고 다음 퀘스트 자동길찾기좀해라 자동수락이되던가"): 앞의 것을 끝냈으면 다음 것을 저절로 받는다.
--  부르는 때 = 퀘스트를 돌려준 뒤(Hero.questDone) · 레벨이 올랐을 때 · 들어왔을 때. 줄의 첫 것(after가 없다)은 주는 사람에게서 받는다
function Q.start(book, level: number): { string }
	local got = {}
	for _, def in D.list do
		if (def.auto or (def.flow and def.after and past(book, def.after))) and Q.state(book, level, def.id) == "open" then
			if Q.accept(book, level, def.id) then
				table.insert(got, def.id)
			end
		end
	end
	return got
end

-- 그 캐릭터의 몸 그림(없으면 직업의 것 그대로): 아르테는 사슴신의 하얀 화살을 받기 전(learn)까지 등에 화살이 없다(2026-12-26 S864 — bow1)
function Q.bodyOf(book, class: string): string
	local first = if Q.homeOf(book) then D.firstOf[class] else nil
	if first and first.bare and not Q.finished(book, first.learn) and not Q.isReady(book, first.learn) then
		return first.bare
	end
	return class
end

-- 새 캐릭터가 서는 곳: 첫 퀘스트(「첫 기술」)를 끝내기 전에는 그것을 주는 사제의 사당 안(공방 questplay.js의 FIRST) — 끝낸 뒤에는 nil(마을의 시작 자리).
--  Lv.1일 때만이다: 첫 퀘스트를 건너뛰고 자란 예전 캐릭터(이 규칙이 생기기 전 — 2026-10-10)는 하던 대로 마을에서 시작하고 기술도 그대로 쓴다.
--  받기 전(사제에게 아직 말을 걸지 않았다)이든 받은 뒤든, 끝내기 전이면 새 캐릭터다
Q.FIRST = D.first
function Q.isNew(book, level: number): boolean
	local home = Q.homeOf(book)
	if home then -- 다른 세계에서 시작하는 직업(아르테): 하얀 화살을 받기 전(learn)에는 쏠 것이 없다 — 레벨과 상관없이
		return not Q.finished(book, D.firstOf[clsOf(book)].learn)
	end
	local st = book[D.first.quest]
	return level <= 1 and not (st ~= nil and st.done)
end
function Q.firstScene(book, level: number): string?
	if Q.homeOf(book) then
		local first = D.firstOf[clsOf(book)]
		return if Q.finished(book, first.quest) then nil else first.scene
	end
	return if Q.isNew(book, level) then D.first.scene else nil
end
-- 첫 걸음을 건너뛴다(관리자의 레벨 올리기 · 확인용 캐릭터): 그 직업의 첫 퀘스트(아르테는 기술을 배우는 데까지)를 끝낸 것으로
function Q.skipFirst(book)
	local first = if originOf(book) then D.firstOf[clsOf(book)] else nil
	if first then
		Q.finishBefore(book, first.learn)
		book[first.learn] = { done = true, c = {} }
	else
		book[D.first.quest] = { done = true, c = {} }
	end
end

-- 그 차수로 올려 주는 전직 퀘스트(없으면 nil — 그 차수는 레벨만 되면 오른다)
function Q.jobQuest(job: number, book: any?)
	local home = if book then originOf(book) else nil
	for _, def in D.list do
		if (def.kind == "job" or def.cls) and def.playable and def.reward.job == job
			and (if def.cls then home ~= nil and def.cls == clsOf(book) else not (home and def.region == home.skip)) then -- (직업마다 다른 전직 퀘스트 — 아르테의 2차는 제 메인 줄에 든 「한밤의 뿔나무」)
			return def
		end
	end
	return nil
end

-- 이미 닿은 차수의 전직 퀘스트는 끝낸 것으로 적는다(전직 퀘스트가 생기기 전의 캐릭터 · 확인용 캐릭터가 다시 받지 않게)
function Q.jobsDone(book, job: number)
	for _, def in D.list do
		if (def.kind == "job" or def.cls) and def.reward.job and def.reward.job <= job and (if def.cls then def.cls == clsOf(book) and originOf(book) ~= nil else not (originOf(book) and def.region == (originOf(book) :: any).skip)) then
			book[def.id] = { done = true, c = {} }
		end
	end
end

-- 졸개를 잡았다. 바뀐 퀘스트들의 id를 돌려준다(없으면 빈 표). 잡는 일만 센다 — 모으는 물건은 땅에 떨어지고(Q.drops) 주우면 가방에 들어가며, 가방에 든 수가 곧 숫자다(Q.sync)
--  **어느 맵에서 잡든 그 몬스터면 센다**(사용자 2026-10-13: "똑같은 몬스터인데 … 달그림자 사냥터  검병한테는 드랍이 안되고 사냥터 깊은곳 검병한테는 드랍이되고  이런식이면 안됩니다.
--   하드코딩 박는식으로 개발을하면안되요" — 전에는 그 퀘스트의 맵에서 잡은 것만 세고 떨어뜨렸다). 이야기의 자리에서만 세는 일(only — 사당 지하를 지키는 「불타는 마을」)만 그 맵을 본다.
-- 방의 이름 → 장면의 이름(r1c4#5 → r1c4): 파티마다 따로 들어가는 장면(스토리 보스 · 사당 지하 · 꿈 — scenes의 inst)의 방에서도 설계의 scene과 견준다(2026-10-21)
local function baseOf(scene: any): any
	return if type(scene) == "string" then (string.match(scene, "^(.-)#c?w?p?[nh]?%d+$") or scene) else scene
end
Q.baseOf = baseOf
local function counts(def, step, scene: string): boolean
	return not step.only or def.scene == scene
end
function Q.onKill(book, mobKind: string, scene: string): { string }
	scene = baseOf(scene)
	local changed = {}
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				local have = st.c[i] or 0
				if step.type == "kill" and step.mob == mobKind and have < step.n and counts(def, step, scene) then
					st.c[i] = have + 1
					table.insert(changed, id)
				end
			end
		end
	end
	return changed
end

-- 그 주간 보스를 격파했다(2026-11-27 — 단계 type "beat" · mob = 보스의 이름표: 쓰러뜨리고 알리는 퀘스트 「물이 돌아온 우물」 · 「시각을 알리는 종」 · 「다시 잠든 뒷산」).
--  서버 world.luau가 격파한 방의 사람마다 부른다(쌍둥이는 둘 다 쓰러져야 격파 — 하나가 쓰러진 것은 세지 않는다). 바뀐 퀘스트들
function Q.onBeat(book, bossId: string): { string }
	local changed = {}
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				local have = st.c[i] or 0
				if step.type == "beat" and step.mob == bossId and have < step.n then
					st.c[i] = have + 1
					table.insert(changed, id)
				end
			end
		end
	end
	return changed
end

-- 그 맵에 들어갔다: 하는 중인 퀘스트의 「들르기」가 된다(2026-10-16 — 「항구의 첫날」처럼 도시를 둘러보는 퀘스트). 바뀐 퀘스트들
function Q.onVisit(book, scene: string): { string }
	scene = baseOf(scene)
	local changed = {}
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if step.type == "visit" and step.at == scene and (st.c[i] or 0) < step.n then
					st.c[i] = step.n
					table.insert(changed, id)
				end
			end
		end
	end
	return changed
end

-- 그 사람과 처음 인사를 나눴다: 하는 중인 퀘스트의 「만나기」가 된다(2026-10-16 — 「항구의 첫날」). 바뀐 퀘스트들
function Q.onMeet(book, npc: string): { string }
	local changed = {}
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if step.type == "meet" and step.npc == npc and (st.c[i] or 0) < step.n then
					st.c[i] = step.n
					table.insert(changed, id)
				end
			end
		end
	end
	return changed
end

-- 그 장면의 그 몬스터를 아직 잡아야 하는가(하는 중인 퀘스트의 못 다 한 잡기). 스토리 보스는 이것이 참인 사람이 방에 있을 때만 서 있다(sim/room.luau)
-- 그 퀘스트에 닿았는가: 받았거나(하는 중) 끝냈다 — 그 퀘스트를 받아야 열리는 문(장면의 portals의 need — 사당 지하)이 쓴다
--  id가 표면 그 가운데 하나라도(사당 지하 = 「불타는 마을」 또는 2차 전직)
function Q.reached(book, id: any): boolean
	if book == nil then
		return false
	elseif typeof(id) == "table" then
		for _, one in id do
			if Q.reached(book, one) then
				return true
			end
		end
		return false
	end
	return typeof(id) == "string" and (book[id] ~= nil or book[Q.mine(book, id)] ~= nil or past(book, id))
end

-- 그 퀘스트를 끝냈는가 — 끝내야 열리는 문(장면의 portals의 done — 초승달 마을의 작은 나루: 「불타는 마을」을 끝내야 은달 항구로 가는 배가 뜬다)
function Q.finished(book, id: any): boolean
	if book == nil then
		return false
	elseif typeof(id) == "table" then
		for _, one in id do
			if not Q.finished(book, one) then
				return false
			end
		end
		return true
	end
	return typeof(id) == "string" and past(book, id)
end

-- 줄에서 그 퀘스트 앞의 것들을 모두 끝낸 것으로 적는다(자동 검사 · 시험용 — 그 퀘스트는 건드리지 않는다). 퀘스트는 한 줄이라 앞의 것을 끝내야 받는다
function Q.finishBefore(book, id: any)
	local def = byId[id]
	while def and def.after do
		local st = book[def.after]
		if st then
			st.done = true
		else
			book[def.after] = { done = true, c = {} }
		end
		def = byId[def.after]
	end
end

-- 그 퀘스트를 끝내면 열리는 문들: { { scene(장면의 이름표), place(맵의 이름), label(문의 글) } … } — 끝낸 순간 화면이 「새 길이 열렸다」고 알린다(client/lune/boot.luau)
function Q.opens(id: any)
	local SCENES = require(script.Parent.Parent.data["scenes.generated"])
	local out = {}
	for key, sc in SCENES.scenes do
		for _, p in sc.portals or {} do
			local hit = p.done == id
			if typeof(p.done) == "table" then
				hit = table.find(p.done, id) ~= nil
			end
			if hit then
				table.insert(out, { scene = key, place = sc.name, label = p.label })
			end
		end
	end
	-- 탈것(2026-10-16 — 문 대신 사람): 그 퀘스트를 끝내야 태우는 탈것(마을 → 은달 항구의 배 — sim/voyage.luau의 open과 같은 자물쇠)
	local V = require(script.Parent.Parent.data["city.generated"]).voyage
	for _, r in V.routes do
		local from = SCENES.scenes[r.from]
		if r.need == id and from then
			local who = nil
			for _, n in from.npcs or {} do
				if n.id == r.npc then
					who = n.role
				end
			end
			table.insert(out, { scene = r.from, place = from.name, label = ("%s — %s로 가는 %s"):format(who or "배", r.dest, if r.kind == "airship" then "비행선" elseif r.kind == "whale" then "별고래" elseif r.kind == "sandship" then "모래배" else "배") }) -- (whale = 별고래 — 2026-11-07 · sandship = 모래배 — 2026-12-03 9지역)
		end
	end
	table.sort(out, function(a, b)
		return a.scene < b.scene
	end)
	return out
end
Q.OPENED = { head = "새 길이 열렸다", line = "%s의 「%s」" } -- 그때의 큰 알림(제목 · 줄 — 맵의 이름 · 문의 글)

-- 그 문이 열렸는가: need = 그 퀘스트를 받은 뒤 · done = 그 퀘스트를 끝낸 뒤(서버 · 화면 · 길찾기 · 월드맵이 모두 이것으로 본다)
function Q.portalOpen(book, portal): boolean
	return (portal.need == nil or Q.reached(book, portal.need)) and (portal.done == nil or Q.finished(book, portal.done))
end

-- 그 장면의 그 졸개가 필요한가: 하는 중인 퀘스트에 그 졸개를 잡는 일 · 그 졸개에게서 모으는 일이 남아 있다 — 이야기의 방(사당 지하)의 졸개가 이것으로 나온다
function Q.wantsMob(book, mobKind: string, scene: string): boolean
	scene = baseOf(scene)
	if not book then
		return false
	end
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if (step.type == "kill" or step.type == "gather") and stepScene(def, step) == scene and step.mob == mobKind and (st.c[i] or 0) < step.n then
					return true
				end
			end
		end
	end
	return false
end

function Q.wantsKill(book, mobKind: string, scene: string): boolean
	scene = baseOf(scene)
	if not book then
		return false
	end
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if step.type == "kill" and stepScene(def, step) == scene and step.mob == mobKind and (st.c[i] or 0) < step.n then
					return true
				end
			end
		end
	end
	return false
end

-- ---------- 맵에 놓인 것 앞에서 ↑를 누르는 일(type "use") ----------
Q.USE_REACH = { x = 30, y = 24 } -- 그 자리에서 이만큼 안에 서야 한다(게임의 도트 — 주민에게 말을 걸 때와 같은 폭)

-- 그 장면에서 지금 ↑를 누를 수 있는 자리들: 하는 중인 퀘스트의 아직 못 한 일. { { quest, step, x, y, up(「!」의 높이), place, act } … }(자료의 차례)
function Q.spotsIn(book, scene: string)
	scene = baseOf(scene)
	local out = {}
	for _, def in D.list do
		local st = book[def.id]
		if st and not st.done and def.scene == scene then
			for i, step in def.steps do
				if step.type == "use" and (st.c[i] or 0) < step.n then
					table.insert(out, { quest = def.id, step = i, x = step.x, y = step.y, up = step.up, place = step.place, act = step.act })
				end
			end
		end
	end
	return out
end

-- 그 자리 앞에서 ↑를 눌렀다: 그 퀘스트의 아직 못 한 일 가운데 가까이에 있는 것의 숫자가 하나 오른다. 됐으면 true(아니면 nil과 까닭)
function Q.use(book, id: any, scene: string, x: number, y: number): (boolean?, string?)
	scene = baseOf(scene)
	local def = Q.def(id)
	local st = def and book[id]
	if not def or not st or st.done then
		return nil, "하는 중인 퀘스트가 아니다"
	elseif def.scene ~= scene then
		return nil, "여기가 아니다"
	end
	for i, step in def.steps do
		if step.type == "use" and (st.c[i] or 0) < step.n then
			if math.abs(step.x - x) <= Q.USE_REACH.x and math.abs(step.y - y) <= Q.USE_REACH.y then
				st.c[i] = (st.c[i] or 0) + 1
				return true
			end
			return nil, "그 자리 앞이 아니다"
		end
	end
	return nil, "여기서 할 일이 없다"
end

-- 졸개를 잡았을 때 떨어지는 퀘스트의 물건들: 아직 모으는 중인 물건마다 그 확률(pct)로 하나. { { quest, step, name, icon } … }
--  사용자 2026-10-07: "퀘스트 아이템이나 , 기타아이템들은 왜 드롭도되지않고 그림도없고 그냥 텍스트로만 오르나요?" — 잡으면 숫자만 오르던 것을, 그림이 있는 물건이 땅에 떨어지고 주워야 오르게 고쳤다
function Q.drops(book, mobKind: string, scene: string, rng)
	scene = baseOf(scene)
	local out = {}
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if step.type == "gather" and step.mob == mobKind and counts(def, step, scene) and (st.c[i] or 0) < step.n and rng:NextNumber(0, 100) < step.pct then
					table.insert(out, { quest = id, step = i, name = step.name, icon = step.icon, goods = step.item })
				end
			end
		end
	end
	return out
end

-- 모으는 일의 숫자를 가방에 맞춘다 — 모으는 물건은 가방의 기타 탭에 놓이는 진짜 아이템이고, 가방에 든 수가 곧 퀘스트의 숫자다
--  (사용자 2026-10-08: "품목이 고정되어있고 거기서 수량 1/8 이런식으로 표기하는게 인벤토리가 아닙니다" — 숫자를 따로 세던 것을 고쳤다. 버리면 숫자도 준다).
--  count(이름표) → 가방에 든 수. 바뀐 것이 있으면 true(부른 쪽이 화면에 알린다)
function Q.sync(book, count: (string) -> number): boolean
	local changed = false
	for id, st in book do
		local def = byId[id]
		if def and not st.done then
			for i, step in def.steps do
				if step.type == "gather" and step.item then
					local have = math.min(step.n, count(step.item))
					if (st.c[i] or 0) ~= have then
						st.c[i] = have
						changed = true
					end
				end
			end
		end
	end
	return changed
end

-- 그 퀘스트가 모으게 하는 물건들 { { item = 이름표, n = 모을 수 } … }(돌려줄 때 가방에서 빠진다)
function Q.takes(id: any)
	local out = {}
	local def = byId[id]
	for _, step in if def then def.steps else {} do
		if step.type == "gather" and step.item then
			table.insert(out, { item = step.item, n = step.n })
		end
	end
	return out
end

-- 하는 중인 퀘스트 가운데 그 물건을 모으는 것이 있는가(except = 빼고 볼 퀘스트)
function Q.wants(book, item: string, except: string?): boolean
	for id, st in book do
		local def = byId[id]
		if def and not st.done and id ~= except then
			for _, step in def.steps do
				if step.type == "gather" and step.item == item then
					return true
				end
			end
		end
	end
	return false
end

-- 돌려준다. 끝낸 것으로 적고 보상을 돌려준다(보상을 실제로 주는 것은 부른 쪽 — sim/hero.luau의 questDone)
function Q.complete(book, id: any)
	local def = Q.def(id)
	if not def or not book[id] then
		return nil, "받지 않은 퀘스트다"
	elseif book[id].done then
		return nil, "이미 끝낸 퀘스트다"
	elseif not Q.isReady(book, id) then
		return nil, "아직 다 하지 못했다"
	end
	book[id].done = true
	return def.reward
end

-- 그만둔다(메인은 그만둘 수 없다). 다시 받으면 처음부터다
function Q.drop(book, id: any): (boolean?, string?)
	local def = Q.def(id)
	if not def or not book[id] or book[id].done then
		return nil, "하는 중인 퀘스트가 아니다"
	elseif def.kind ~= "side" then
		return nil, if def.kind == "job" then "전직 퀘스트는 그만둘 수 없다" else "메인 퀘스트는 그만둘 수 없다"
	end
	book[id] = nil
	return true
end

-- 그 주민에게서 할 수 있는 것: ready = 돌려줄 것 · offer = 받을 것 · wait = 받아서 하는 중인 것(이 주민에게 돌려줄 것)
--  region = 그 주민이 서 있는 맵의 지역(장면 자료의 region). 여러 맵에 서는 주민(샛별 · 반달 · 하늬 …)은 제가 선 지역의 퀘스트만 준다 — 돌려받는 것은 어디서든 한다. 주지 않으면(nil) 가리지 않는다
--  also = 그 맵에 선 사람이 더 주는 지역(장면 자료의 also — 은달 항구 = 성문 밖 수정 숲 r2: 2026-10-16 밤에 반달 나루를 빼고 하늬 · 버들이 도시로 왔다)
function Q.atNpc(book, level: number, npc: string, region: any?, also: any?)
	local out = { ready = {}, offer = {}, wait = {} }
	for _, def in D.list do
		local state = Q.state(book, level, def.id)
		if def.endNpc == npc and state == "ready" then
			table.insert(out.ready, def.id)
		elseif def.giver == npc and state == "open" and not def.auto and (region == nil or Q.givesIn(def, region, also)) then
			table.insert(out.offer, def.id)
		elseif def.endNpc == npc and state == "active" then
			table.insert(out.wait, def.id)
		end
	end
	return out
end

-- 그 지역(region · also)의 맵에 선 사람이 그 퀘스트를 주는가 — 서버의 받기도 같은 것으로 가린다. 전직 퀘스트는 사제가 어디서든 준다
-- 주는 사람이 그 퀘스트의 지역에 서 있지 않으면 그 사람이 선 곳이면 어디서든 준다
--  (2026-11-12 사용자: "메인퀘 초승달마을에서 안받아지는데" — 제5편의 첫 메인은 「봉인의 문」을 돌려받은 초승달 마을의 촌장 보름 영감(촌장의 집 — 1지역)이 주는데,
--   「주민은 제 지역의 퀘스트만」에 걸려 윤슬 호수를 연 뒤에도 받을 수 없었다 · 「!」도 뜨지 않았다.
--   여러 지역에 서는 주민(샛별 · 반달 · 하늬 …)은 그 퀘스트의 지역에도 서 있으니 전처럼 그 지역에서만 준다)
local npcRegions: { [string]: { [any]: boolean } }? = nil
local function standsIn(npc: any, region: any): boolean
	if not npcRegions then
		npcRegions = {}
		local SC = require(script.Parent.Parent.data["scenes.generated"])
		for _, sc in SC.scenes do
			for _, n in sc.npcs or {} do
				if typeof(n.id) == "string" then
					npcRegions[n.id] = npcRegions[n.id] or {}
					npcRegions[n.id][sc.region] = true
					if sc.also then
						npcRegions[n.id][sc.also] = true
					end
				end
			end
		end
	end
	local set = (npcRegions :: any)[npc]
	return set ~= nil and set[region] == true
end
local function handoff(def): boolean
	return typeof(def.giver) == "string" and not standsIn(def.giver, def.region)
end
function Q.givesIn(def, region: any, also: any?): boolean
	return def.region == region or (also ~= nil and also ~= false and def.region == also) or def.kind == "job" or handoff(def)
end

-- 주민에게 말을 걸었을 때의 고르는 말(2026-10-18 — 메이플스토리의 NPC 대화처럼): 돌려줄 · 받을 · 하는 중인 퀘스트가 모두 합쳐 둘 넘으면
--  줄마다 하나씩(돌려줄 것 → 받을 것 → 하는 중인 것 차례) + 마지막 줄 「대화하기」. rows = 대화창의 줄 수(넘는 퀘스트는 다음에 말을 걸 때 — 돌려주거나 받으면 줄이 빈다)
--  하나뿐이면 nil(그것을 바로 말한다 — 전과 같다). 돌려주는 것 = { { kind = "ready" | "offer" | "wait" | "chat", id, text } }
Q.MENU_WORDS = { ready = "완료 가능", offer = "새 퀘스트", wait = "진행 중", chat = "대화하기" }
function Q.talkMenu(at, rows: number)
	local n = #at.ready + #at.offer + #at.wait
	if n < 2 then
		return nil
	end
	local out = {}
	for _, kind in { "ready", "offer", "wait" } do
		for _, id in at[kind] do
			if #out < rows - 1 then
				local def = Q.def(id)
				table.insert(out, { kind = kind, id = id, text = ("%s  「%s」"):format(Q.MENU_WORDS[kind], def and def.name or id) })
			end
		end
	end
	table.insert(out, { kind = "chat", text = Q.MENU_WORDS.chat })
	return out
end

-- 주민 머리 위의 표시(메인을 가른다 — 2026-10-24 사용자 "메인퀘스트도 느낌표 메인퀘스트로 특별하게 뜨게하고, 일반 사이드 퀘스트와 구분되어지게"):
--  "M?" 돌려줄 메인 · "?" 돌려줄 것 · "!!" 큰 「!」(줄 것 가운데 중요한 것 — def.big · 던전 · 보스의 문) · "M!" 줄 메인 · "!" 줄 것 · nil. 앞에 있는 것일수록 먼저
local function isMain(id: string): boolean
	local def = byId[id]
	return def ~= nil and def.kind == "main"
end
function Q.markFull(book, level: number, npc: string, region: any?, also: any?): string?
	local at = Q.atNpc(book, level, npc, region, also)
	for _, id in at.ready do
		if isMain(id) then
			return "M?"
		end
	end
	if #at.ready > 0 then
		return "?"
	end
	for _, id in at.offer do
		local def = byId[id]
		if def and def.big then
			return "!!"
		end
	end
	for _, id in at.offer do
		if isMain(id) then
			return "M!"
		end
	end
	return if #at.offer > 0 then "!" else nil
end
-- 메인을 가르지 않는 표시: "?" · "!!" · "!" · nil(지도 · 시험들이 쓴다)
function Q.mark(book, level: number, npc: string, region: any?, also: any?): string?
	local m = Q.markFull(book, level, npc, region, also)
	return if m == "M?" then "?" elseif m == "M!" then "!" else m
end

-- ---------- 길잡이(알리미가 적는다 — 메이플스토리의 전구 구실) ----------
-- 다음에 할 메인: 아직 받지 않은 첫 메인. 돌려주는 것: 퀘스트, "open"(지금 받을 수 있다) · "level"(레벨이 모자란다). 앞의 메인을 하는 중이면 nil
--  2026-12-31 S922: 끝까지 훑는다 — 지역의 메인이 나란히 있을 때(백석 도성 옆의 은모래 사막 · 얼음 산맥) 앞의 것이 레벨을 기다리면, 지금 받을 수 있는 뒤의 메인을 「아직 없다」고 했다.
--   받을 수 있는 것이 있으면 그것(자료의 차례로 첫째) · 없으면 레벨만 모자란 것 가운데 레벨이 가장 낮은 것
function Q.nextMain(book, level: number)
	local wait = nil
	for _, def in D.list do
		if def.kind == "main" and def.playable and not book[def.id] and not notMine(book, def) then
			if Q.state(book, level, def.id) == "open" then
				return def, "open"
			elseif level < def.lv and (not def.after or past(book, def.after)) and (not wait or def.lv < wait.lv) then
				wait = def
			end
		end
	end
	if wait then
		return wait, "level"
	end
	return nil
end

-- 지금 받을 수 있는 전직 퀘스트들(레벨이 됐다 — 그믐 사제에게 가서 받는다)
function Q.openJobs(book, level: number)
	local out = {}
	for _, def in D.list do
		if def.kind == "job" and def.playable and not def.auto and Q.state(book, level, def.id) == "open" then
			table.insert(out, def)
		end
	end
	return out
end

-- 지금 받을 수 있는 주민의 부탁들(자료의 차례)
function Q.openSides(book, level: number)
	local out = {}
	for _, def in D.list do
		if def.kind == "side" and not def.auto and Q.state(book, level, def.id) == "open" then
			table.insert(out, def)
		end
	end
	return out
end

-- 보스 퀘스트(2026-12-04 S616 — 사용자: "신규보스 메인퀘 말고 다른퀘스트 깨야하는거 인식이 너무 어려운데? 표시를하던가"):
--  주간 보스의 문을 여는 퀘스트 = city.generated weekly.bosses[].quest와 그 이음(chain — 쌍둥이 수문처럼 두 갈래). 자료에서는 「부탁」(side)이라 퀘스트 창에 부탁과 섞였다.
--  이제 퀘스트 창 「시작 가능」에서 메인 다음 · 부탁 앞에 「보스 · 이름」(붉은 글) · 화면 위의 큰 알림(boot.luau) · 스케줄러 주간 탭의 그 보스 줄 「퀘스트를 받는다」 + 「→」(sim/schedule.luau)
Q.BOSS_TAG = "보스" -- 퀘스트 창의 이름 앞(「보스 · 얼어붙은 산맥」)
Q.BOSS_HEAD = "새 보스 퀘스트" -- 화면 위의 큰 알림의 머리
local bossSet: { [string]: string }? = nil -- [퀘스트] = 보스
function Q.bossOf(id: any): string?
	if not bossSet then
		local set = {}
		for _, b in require(script.Parent.Parent.data["city.generated"]).weekly.bosses do
			local q = if b.dev then nil else b.quest -- (퍼블리시하지 않는 보스는 빼고)
			while typeof(q) == "string" and byId[q] and not set[q] do
				set[q] = b.id
				q = byId[q].chain
			end
		end
		bossSet = set
	end
	return if typeof(id) == "string" then (bossSet :: any)[id] else nil
end
function Q.isBoss(id: any): boolean
	return Q.bossOf(id) ~= nil
end
-- 지금 받을 수 있는 보스 퀘스트들(자료의 차례)
function Q.openBoss(book, level: number)
	local out = {}
	for _, def in Q.openSides(book, level) do
		if Q.isBoss(def.id) then
			table.insert(out, def)
		end
	end
	return out
end

-- 퀘스트 창의 「시작 가능」(메이플스토리의 퀘스트 창처럼): 지금 받을 수 있는 것(전직 · 메인 · 보스 퀘스트 · 부탁 — 각각 자료의 차례), 맨 끝에 레벨이 모자란 다음 메인 하나(그 줄은 Q.state가 "locked"다)
function Q.listOpen(book, level: number): { string }
	local out = {}
	for _, def in Q.openJobs(book, level) do
		table.insert(out, def.id) -- 전직 퀘스트가 맨 위
	end
	for _, def in D.list do
		if def.kind == "main" and not def.auto and Q.state(book, level, def.id) == "open" then
			table.insert(out, def.id)
		end
	end
	for _, def in Q.openBoss(book, level) do
		table.insert(out, def.id) -- 보스 퀘스트(2026-12-04 S616 — 부탁 앞으로)
	end
	for _, def in Q.openSides(book, level) do
		if not Q.isBoss(def.id) then
			table.insert(out, def.id)
		end
	end
	local main, why = Q.nextMain(book, level)
	if main and why == "level" then
		table.insert(out, main.id)
	end
	return out
end

-- 퀘스트 창의 「완료」: 끝낸 것(자료의 차례 — 전직 · 메인 · 부탁)
function Q.listDone(book): { string }
	local out = {}
	for _, def in D.list do
		local st = book[def.id]
		if st and st.done then
			table.insert(out, def.id)
		end
	end
	return out
end

-- 그 퀘스트를 주는 주민이 서 있는 맵의 이름 — 그 퀘스트의 지역 안에서(주민은 제가 선 지역의 퀘스트만 준다).
--  여러 맵에 서 있으면(샛별 · 반달 · 하늬) 그 퀘스트를 하는 맵에서 문으로 가장 가까운 곳 — 같으면 몬스터가 없는 맵, 그다음은 이름표의 차례. 못 찾으면 nil
local placeOf = {}
-- 그 주민이 서 있는 장면의 이름표(월드맵이 그 맵에 ! 를 찍는다). 못 찾으면 nil
function Q.npcScene(def, npcId: string?): string?
	if typeof(npcId) ~= "string" then
		return nil -- 주는 · 돌려받는 주민이 없는 퀘스트(놀이 자료가 없다 — 2026-10-15에 줄에서 뺀 것): 갈 곳이 없다
	end
	local cacheKey = def.id .. "|" .. npcId
	if placeOf[cacheKey] ~= nil then
		return placeOf[cacheKey] or nil
	end
	local SCENES = require(script.Parent.Parent.data["scenes.generated"])
	-- 퀘스트를 하는 맵에서 문을 몇 번 지나야 닿는가
	local dist = {}
	if def.scene and SCENES.scenes[def.scene] then
		dist[def.scene] = 0
		local queue, at = { def.scene }, 1
		while queue[at] do
			local key = queue[at]
			at += 1
			for _, p in SCENES.scenes[key].portals or {} do
				if SCENES.scenes[p.to] and dist[p.to] == nil then
					dist[p.to] = dist[key] + 1
					table.insert(queue, p.to)
				end
			end
		end
	end
	local keys = {}
	for key, sc in SCENES.scenes do
		if Q.givesIn(def, sc.region, sc.also) and (def.kind ~= "job" or sc.region == def.region) then -- (은달 항구 = 수정 숲의 퀘스트도 — also)
			for _, n in sc.npcs or {} do
				if n.id == npcId then
					table.insert(keys, key)
					break
				end
			end
		end
	end
	if #keys == 0 then
		-- 그 지역에 없는 사람(2026-10-16 — 촌장이 주고 도시의 안내인이 돌려받는 「큰 항구로」 · 도시의 안내인이 주고 나루의 견습 기사가 돌려받는 「강 위의 나루」): 어디든
		for key, sc in SCENES.scenes do
			for _, n in sc.npcs or {} do
				if n.id == npcId then
					table.insert(keys, key)
					break
				end
			end
		end
	end
	table.sort(keys, function(a, b)
		local da, db = dist[a] or math.huge, dist[b] or math.huge
		if da ~= db then
			return da < db
		end
		local qa, qb = #(SCENES.scenes[a].mobs or {}) == 0, #(SCENES.scenes[b].mobs or {}) == 0
		if qa ~= qb then
			return qa
		end
		-- 같은 거리면 마을(쓰러졌을 때 돌아오는 곳 — 초승달 마을 · 고갯마루 주막)이 먼저다: 샛별은 마을에도 세 갈래 길에도 서 있다(2026-10-13 — 길을 다시 이으며 둘이 같은 거리가 됐다)
		local ha, hb = SCENES.homes[a] ~= nil, SCENES.homes[b] ~= nil
		if ha ~= hb then
			return ha
		end
		return a < b
	end)
	placeOf[cacheKey] = keys[1] or false
	return keys[1]
end
-- 그 퀘스트를 주는 주민이 선 장면 · 돌려받는 주민이 선 장면
function Q.giverScene(def): string?
	return Q.npcScene(def, def.giver)
end
function Q.endScene(def): string?
	return Q.npcScene(def, def.endNpc)
end

-- 이야기를 따라갈 때 지금 가야 할 곳(월드맵이 거기까지의 길을 그린다 — 메이플스토리의 월드맵이 가는 길을 보여 주듯):
--  하는 중인 전직 · 메인 퀘스트가 있으면 그 퀘스트를 하는 맵(다 했으면 돌려받는 주민이 선 곳), 없으면 지금 받을 수 있는 다음 메인을 주는 주민이 선 곳.
--  { def, scene, kind = "do"(하러) · "back"(돌려주러) · "take"(받으러) } — 갈 곳이 없으면 nil(레벨이 모자라 다음 메인을 못 받을 때)
function Q.goal(book, level: number)
	for _, id in Q.active(book) do
		local def = byId[id]
		if def.kind == "job" or def.kind == "main" then
			if Q.state(book, level, id) == "ready" then
				local scene = Q.endScene(def)
				if scene then
					return { def = def, scene = scene, kind = "back" }
				end
			elseif def.scene then
				-- 아직 남은 첫 일의 맵으로(차례대로 — 2026-10-16 · 2026-12-26 S864: 길찾기 화살표(ui/navi.luau)와 같은 차례 · 잡는 맵과 ↑를 누르는 맵이 다른 퀘스트)
				local st = book[id]
				for i, step in def.steps do
					if (st.c[i] or 0) < step.n then
						if step.type == "meet" then
							local at = Q.npcScene(def, step.npc) -- 만날 사람이 선 곳
							if at then
								return { def = def, scene = at, kind = "do", npc = step.npc }
							end
						else
							return { def = def, scene = stepScene(def, step), kind = "do" }
						end
					end
				end
				return { def = def, scene = def.scene, kind = "do" }
			end
		end
	end
	-- 받을 수 있는 전직 퀘스트가 있으면 그것을 주는 사제에게 먼저
	for _, job in Q.openJobs(book, level) do
		local scene = Q.giverScene(job)
		if scene then
			return { def = job, scene = scene, kind = "take" }
		end
	end
	local def, why = Q.nextMain(book, level)
	if def and why == "open" and not def.auto then
		local scene = Q.giverScene(def)
		if scene then
			return { def = def, scene = scene, kind = "take" }
		end
	end
	return nil
end

-- 그 장면이 사람에게 보이는 자리 → 맵의 이름, 집의 이름(2026-11-28 — 플레이어 글 「길치를 위한 개선책」:
--  "마을 집들이나 그런건 안되서 … 퀘스트 발견하면 마을에 있는 집인데 다른데까지 막 가는 일이 좀 많이 허다합니다").
--  집 · 가게 안(indoor — 마을의 문으로 들어가는 곳)이면 그 문이 선 마을(ret)의 이름과 집의 이름 「은달 항구」 · 「갈매의 집」,
--  아니면 그 맵의 이름 하나(집은 nil). 전에는 집의 이름만 적어(「갈매의 집」) 어느 마을의 집인지 몰랐다. 못 찾으면 nil
function Q.placeParts(key: any): (string?, string?)
	local SC = require(script.Parent.Parent.data["scenes.generated"]).scenes
	local sc = if typeof(key) == "string" then SC[key] else nil
	if not sc then
		return nil, nil
	end
	local town = sc.indoor and sc.ret and SC[sc.ret]
	if town and not town.indoor then
		return town.name, sc.name
	end
	return sc.name, nil
end
-- 그 퀘스트를 주는 주민이 선 곳: 맵(또는 집이 선 마을)의 이름, 집의 이름(집 밖이면 nil)
function Q.giverPlace(def): (string?, string?)
	return Q.placeParts(Q.giverScene(def))
end
-- 알리미의 길잡이 한 줄: 「샛별에게 받는다 · 초승달 마을」 · 집 안이면 집의 이름 「보름 영감에게 받는다 · 촌장의 집」
--  (알리미는 좁아 「초승달 마을 「촌장의 집」」이 들지 않는다 — 2026-11-28 시험 27. 마을까지 적는 것은 퀘스트 창 · 월드맵. 알리미에는 바로 옆에 길찾기 단추가 있다)
function Q.giverLine(def, who: string): string
	local place, house = Q.giverPlace(def)
	place = house or place
	return if place then ("%s에게 받는다 · %s"):format(who, place) else ("%s에게 받는다"):format(who)
end

-- 알리미의 길잡이 줄들: { { title, line, kind = "job" | "open" | "level" | "side" } … } — 받을 수 있는 전직 퀘스트 · 다음 메인 하나 · 받을 수 있는 부탁 둘까지. names = 주민 id → 이름
function Q.guide(book, level: number, names)
	local out = {}
	local function who(def): string
		return (names and names[def.giver]) or "주민"
	end
	for _, def in Q.openJobs(book, level) do
		table.insert(out, { id = def.id, title = "! " .. def.name, line = Q.giverLine(def, who(def)), kind = "job" })
	end
	local main, why = Q.nextMain(book, level)
	if main and why == "open" then
		table.insert(out, { id = main.id, title = "! " .. main.name, line = Q.giverLine(main, who(main)), kind = "open" })
	elseif main then
		table.insert(out, { title = main.name, line = ("Lv.%d부터 받는다"):format(main.lv), kind = "level" })
	end
	local sides = Q.openSides(book, level)
	for i = 1, math.min(2, #sides) do
		local def = sides[i]
		table.insert(out, { id = def.id, title = "! " .. def.name, line = Q.giverLine(def, who(def)), kind = "side" })
	end
	return out
end

-- 하는 중인 퀘스트들(전직 퀘스트가 맨 위 · 메인 · 그다음은 받은 차례가 아니라 자료의 차례)
local KIND_ORDER = { job = 1, main = 2, side = 3 }
function Q.active(book): { string }
	local list = {}
	for id, st in book do
		if not st.done and byId[id] then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		local da, db = byId[a], byId[b]
		local ka, kb = KIND_ORDER[da.kind] or 9, KIND_ORDER[db.kind] or 9
		if ka ~= kb then
			return ka < kb
		end
		return da.order < db.order
	end)
	return list
end

-- 알리미에 적는 줄들: 할 일이 남았으면 그것들, 다 됐으면 「○○에게 돌아간다」. names = 주민 id → 이름
function Q.todo(book, id: string, names): { string }
	local def, st = byId[id], book[id]
	local out = {}
	if not def or not st then
		return out
	end
	for i, step in def.steps do
		if (st.c[i] or 0) < step.n then
			table.insert(out, Q.trackText(step, st.c[i] or 0))
		end
	end
	if #out == 0 then
		table.insert(out, ("%s에게 간다"):format((names and names[def.endNpc]) or "주민"))
	end
	return out
end

-- 클라이언트에 보내는 꼴(수의 표를 빈 데 없이 채운다 — 빈 데가 있으면 보낼 때 잘린다)
function Q.view(book)
	local out = {}
	for id, st in book do
		local def = byId[id]
		if def then
			local counts = {}
			for i in def.steps do
				counts[i] = st.c[i] or 0
			end
			out[id] = { done = st.done, c = counts }
		end
	end
	return out
end

-- ---------- 저장 ----------
local UNKNOWN = setmetatable({}, { __mode = "k" }) -- [장부] = { [모르는 퀘스트] = 저장된 줄 }
function Q.pack(book)
	local out = {}
	for id, row in UNKNOWN[book] or {} do
		out[id] = row
	end
	for id, st in book do
		if byId[id] then
			local counts = {}
			for i, step in byId[id].steps do
				counts[i] = math.min(st.c[i] or 0, step.n)
			end
			out[id] = { d = if st.done then 1 else 0, c = counts }
		end
	end
	return out
end

-- 저장된 것을 되살린다(이상한 수는 버린다 · 이 서버가 모르는 퀘스트는 쓰지 않고 들고 있다가 그대로 다시 적는다 — 업데이트 뒤 아직 켜져 있는 옛 서버: 2026-12-31 S922)
function Q.unpack(data: any)
	local book = {}
	if typeof(data) ~= "table" then
		return book
	end
	for id, row in data do
		local def = Q.def(id)
		-- 하는 중이던 퀘스트가 이제 할 수 없는 것이면(2026-10-15에 줄에서 뺀 등불 심지 · 낡은 달력 …) 지운다 — 끝낼 수도, 돌려줄 주민도 없어 알리미 · 길찾기에 남는다.
		--  끝낸 것은 그대로 둔다(줄의 앞뒤 · 열리는 문이 끝낸 것을 본다)
		if def and typeof(row) == "table" and (row.d == 1 or def.playable) then
			local st = { done = row.d == 1, c = {} }
			if typeof(row.c) == "table" then
				for i, step in def.steps do
					local n = row.c[i]
					if typeof(n) == "number" and n == math.floor(n) and n >= 0 then
						st.c[i] = math.min(n, step.n)
					end
				end
			end
			book[id] = st
		elseif not def and typeof(id) == "string" and #id <= 40 and typeof(row) == "table" then
			UNKNOWN[book] = UNKNOWN[book] or {}
			UNKNOWN[book][id] = row
		end
	end
	return book
end

return Q
