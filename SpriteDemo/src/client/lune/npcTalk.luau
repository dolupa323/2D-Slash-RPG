-- 주민과 말하기: 퀘스트의 말(state.questTalk) · 떠나는 탈것의 사람(state.sailTalk) · 역마차(state.coachTalk) · 기간 이벤트의 주민(state.eventTalk) ·
--  주민에게 말을 걸었을 때 무엇을 할지(state.openNpc) — boot.luau의 Boot.start() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  Boot.start()가 원래 자리에서 Ops.bind({ … })를 한 번 부른다(state에 함수를 다는 차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Bond = require(ReplicatedStorage.shared.lune.sim.bond) -- 2편의 호감도 · 모험의 서 · 달조각 · 숨은 이야기(셈 — 화면은 서버가 준 view를 그린다)
local Daily = require(lune.sim.daily) -- 일일 의뢰(마을의 게시판)
local Effects = require(script.Parent.effects)
local ForgeWindow = require(script.Parent.ui.forgeWindow)
local Format = require(lune.ui.format)
local Guide = require(script.Parent.guide)
local Input = require(script.Parent.input)
local Items = require(lune.sim.items)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local Net = require(lune.net.net)
local Quests = require(lune.sim.quests)
local SCENES = require(lune.data["scenes.generated"])
local Talk = require(script.Parent.ui.talk)
local Tutorial = require(lune.sim.tutorial)
local Ui = require(script.Parent.ui.ui)
local Voyage = require(lune.sim.voyage) -- 배(2026-10-16)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local openService, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 Boot.start()가 부른다: d = boot.luau의 것들
function Ops.bind(d)
	openService, state = d.openService, d.state
	for _, name in { "openService", "state" } do
		assert(d[name] ~= nil, "npcTalk: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 그 주민과 퀘스트의 말을 시작한다: 돌려줄 것이 있으면 그것부터, 없으면 받을 것 하나(한 번에 하나만 — 퀘스트는 한 줄이다). 시작했으면 true
	--  돌려주면 state.chain에 적어 둔다 — 서버가 끝냈다고 알려 오면 그 주민이 줄 다음 것으로 말이 이어진다(그리는 고리가 잇는다)
	state.questTalk = function(npc): boolean
		if Tutorial.isDream(state.sceneKey) then
			return false -- 꿈(튜토리얼)의 샛별은 퀘스트를 주지 않는다
		end
		local level = if state.me then state.me.level else 1
		local here = SCENES.scenes[state.sceneKey]
		local at = Quests.atNpc(state.quests or {}, level, npc.id, here.region, here.also)
		-- 보낸 퀘스트(수락 · 완료)는 서버의 답이 올 때까지(늦어도 2초) 다시 권하지도 돌려주지도 않는다(2026-12-13 S744 디버그 AI가 찾음 —
		--  마지막 장에서 ↑를 한 번 더 누르면 답이 오기 전이라 같은 퀘스트의 말이 다시 열렸고, 그것도 넘기면 서버가 「이미 받은 퀘스트다」로 빨갛게 거절했다)
		local sent = state.questSent or {}
		state.questSent = sent
		for _, list in { at.ready, at.offer } do
			for i = #list, 1, -1 do
				if (sent[list[i]] or 0) > os.clock() then
					table.remove(list, i)
				end
			end
		end
		local function ready(id)
			local def = Quests.def(id)
			Talk.start(npc, def.done, def.name, function()
				state.chain = { npc = npc, scene = state.sceneKey, done = def.id, till = os.clock() + 3 }
				sent[def.id] = os.clock() + 2
				Net.FireServer("Quest", "complete", def.id)
			end, "완료")
		end
		local function offer(id)
			local def = Quests.def(id)
			if Quests.activeCount(state.quests or {}) >= Quests.MAX_ACTIVE then
				-- 받아 둔 퀘스트가 가득(10개 — 서버 Q.accept는 받지 않는다): 대화를 열지 않고 그 까닭을 먼저 알린다(2026-12-11 S722 —
				--  전에는 대화를 끝까지 넘기고 「수락」을 누른 뒤에야 빨간 알림이 떴다 · 제가 정한 것: 대화 대신 알림)
				Guide.toast(Quests.FULL, "bad")
				return
			end
			Talk.start(npc, def.offer, def.name, function()
				sent[def.id] = os.clock() + 2
				Net.FireServer("Quest", "accept", def.id)
				Music.sfx("secret2") -- 퀘스트 수락
			end, "수락")
		end
		-- 할 일이 둘 넘으면(돌려줄 · 받을 · 하는 중인 퀘스트) 고르는 말(2026-10-18 — 메이플스토리의 NPC 대화처럼. 전에는 정해진 차례로 하나씩만 나왔다)
		local menu = Quests.talkMenu(at, Talk.LINES)
		if menu then
			local items = {}
			for _, m in menu do
				table.insert(items, { text = m.text, color = if m.kind == "ready" then Ui.COLOR.gold elseif m.kind == "offer" then Ui.COLOR.accent elseif m.kind == "wait" then Ui.COLOR.dim else Ui.COLOR.text })
			end
			Input.take("down") -- 앞서 눌러 둔 ↓(아래 발판 · 사다리 · 폰의 막대)가 남아 첫 장에 줄을 옮기지 않게(2026-10-18 검토)
			Talk.menu(npc, items, function(i)
				local m = menu[i]
				if m.kind == "ready" then
					ready(m.id)
				elseif m.kind == "offer" then
					offer(m.id)
				elseif m.kind == "wait" then
					local def = Quests.def(m.id)
					Talk.start(npc, def.wait, def.name)
				else
					Talk.start(npc, Talk.said(npc)) -- (랭킹 석상에 선 사람의 말 — 2026-11-05 · 숲의 사람들의 바뀐 말 — 2026-12-26)
				end
			end)
			return true
		end
		if #at.ready > 0 then
			ready(at.ready[1])
			return true
		elseif #at.offer > 0 then
			offer(at.offer[1])
			return true
		end
		return false
	end
	-- 탈것(2026-10-16): 떠나는 탈것의 사람(마을의 선장 · 부두의 선장과 뱃사공 · 꼭대기의 승강장 일꾼)에게 말을 걸면 「○○로 가는 배」 → 「탑승」 → 서버가 갑판으로 옮긴다
	--  2026-10-23 사용자: "갈건지 말건지 안물어보고 그냥 바로 배태워버리는데 이러면안된다 물어봐야해" → 마지막 장 = 묻는 말(r.ask) + 「탑승」 · 「거절」 단추(그 장은 단추로만 — Talk.start의 ask)
	Talk.later = function(id) -- 끝낸 퀘스트에 따라 바뀐 말(숲을 떠난 아르테를 잊은 사람들 — 2026-12-26 S864)
		return Quests.saidOf(state.quests or {}, id)
	end
	state.sailTalk = function(npc): boolean
		local r = Voyage.route(state.sceneKey, npc.id)
		if not r then
			return false -- 갑판 위의 사람 · 탈것이 없는 사람은 그냥 말만 한다
		end
		local W = Voyage.DATA.words
		if not Voyage.open(state.quests or {}, r, state.me ~= nil and state.me.admin ~= nil) then -- (아직 열지 않은 지역으로 가는 길: 관리자만 — 2026-11-10)
			Talk.start(npc, { r.closed or r.locked or "아직은 탈 수 없다." }, npc.role)
			return true
		end
		local said = table.clone(r.lines)
		if r.ask then
			table.insert(said, r.ask)
		end
		Talk.start(npc, said, npc.role, function()
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Sail", npc.id)
				if ok and res and not res.ok and res.why and state.fx and state.body then
					state.fx:float(res.why, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
				end
			end)
		end, W.board, { ask = true })
		return true
	end
	-- 역마차(2026-10-26 사용자 "npc 통해서 이동하는거야" — 메이플의 택시처럼): 정류장의 마부에게 말을 걸면 같은 땅의 다른 정류장 목록(「○○ · 달돈 n」 — 대화창 한 번에 세 줄,
	--  넘치면 두 줄 + 「다른 정류장 보기」) → 고르면 「○○까지 달돈 n이네. 가겠나?」 + 「탄다」 · 「거절」 → 서버가 마부 곁 · 삯 · 달돈을 다시 보고 그 정류장으로 옮긴다(sim/coach.luau)
	state.coachTalk = function(npc): boolean
		if npc.id ~= "coachman" then
			return false
		end
		local Coach = require(lune.sim.coach)
		local W = Coach.WORDS
		local list = Coach.from(state.sceneKey)
		if #list == 0 then
			Talk.start(npc, { W.none }, npc.role)
			return true
		end
		local fits = #list <= Talk.LINES
		local per = if fits then Talk.LINES else Talk.LINES - 1
		local pages = math.ceil(#list / per)
		local page = 1
		local function ask(st)
			Talk.start(npc, { Format.fill(W.ask, { name = st.name, n = Format.comma(st.fare) }) }, npc.role, function()
				task.spawn(function()
					local ok, res = pcall(Net.Invoke, "Coach", st.scene)
					if ok and res and res.ok then
						require(script.Parent.uiSound).play("w_coach") -- 역마차가 떠난다(2026-12-28 S879)
					end
					if ok and res and not res.ok and res.msg and state.fx and state.body then
						state.fx:float(res.msg, state.body.x, state.body.y - 46, Effects.MINT, 1.6)
					end
				end)
			end, W.board, { ask = true })
		end
		local function show()
			local items, picks = {}, {}
			local first = (page - 1) * per + 1
			for i = first, math.min(#list, first + per - 1) do
				local st = list[i]
				local poor = state.me ~= nil and (state.me.money or 0) < st.fare
				table.insert(items, { text = Format.fill(W.menu, { name = st.name, n = Format.comma(st.fare) }), color = if poor then Ui.COLOR.dim else Ui.COLOR.text })
				table.insert(picks, st)
			end
			if not fits then
				table.insert(items, { text = W.more, color = Ui.COLOR.accent })
			end
			Input.take("down") -- (앞서 눌러 둔 ↓가 첫 장에 줄을 옮기지 않게 — 퀘스트의 고르는 말과 같다)
			Talk.menu(npc, items, function(i)
				local st = picks[i]
				if st then
					ask(st)
				else
					page = page % pages + 1
					show()
				end
			end)
		end
		show()
		return true
	end
	-- 기간 이벤트의 주민(2026-10-29 — sim/event.luau · 할로윈의 호박 마녀 할로): 말을 걸면 그 이벤트의 상점 창(ui/shopWindow.luau의 event:<이름표> — 잡화 상인의 창과 같은 짜임)과 가방
	--  (사용자 2026-10-29: "할로윈 이벤트 상점 ui 처럼해 지금 할로한테 말걸어서 뭐사는거 엄청나게 불편하게되있잖아" — 전에는 대화창의 고르는 말로 하나씩 골라 「바꿀까?」를 거쳤다)
	state.eventTalk = function(npc): boolean
		if not npc.event or not require(lune.sim.event).def(npc.event) then
			return false
		end
		Windows.open("shop", "event:" .. npc.event, true)
		Windows.open("bag", nil, true)
		state.ui.npc, state.ui.scene = npc, state.sceneKey -- 멀어지면 닫힌다(2026-11-19 검토 ③ — 이벤트 상점만 이것이 없어 사냥터까지 따라왔다)
		return true
	end
	state.openNpc = function(npc): boolean
		-- 만나면 열림(2026-10-16 — 호감도 대신): 그 사람에게 처음 말을 걸면 인사(누구이고 무엇을 하는지)를 나누고, 끝나면 그 기능이 열려 바로 그 창이 뜬다
		if Bond.isMeet(npc.id) and state.bond and not (state.bond.met or {})[npc.id] then
			local m = Bond.DATA.meet[npc.id]
			local said = m.lines
			local ask = Quests.askOf(state.quests, npc.id) -- 아르테의 「하얀 달」: 인사 끝에 만월성을 묻는다(2026-12-26 S864)
			if ask then
				said = table.clone(m.lines)
				table.insert(said, ask[1])
				table.insert(said, ask[2])
			end
			Talk.start(npc, said, npc.role, function()
				task.spawn(function()
					local ok, res = pcall(Net.Invoke, "Bond", "meet", npc.id)
					if ok and res and res.view then
						state.setBond(res.view, res.note)
						if res.ok and state.view and state.view:npcNear(state.body.x, state.body.y) == npc then
							state.openNpc(npc) -- 열린 그 창을 바로
						end
					end
				end)
			end, "인사")
			return true
		end
		local kind = Items.data.NPCDO[npc.id]
		local who = if npc.role and npc.name then npc.role .. " " .. npc.name else nil -- 창의 제목(대장장이 · 창고지기가 마을 · 도시에 따로 있다 — 2026-10-16)
		ForgeWindow.opener = who -- (창고는 계정의 것이라 제목이 늘 「창고」다)
		local level = state.me.level
		if kind == "daily" then
			-- 의뢰 게시판: 일일 의뢰 창(Lv.10부터 — 그 앞에는 「Lv.10부터 의뢰를 받을 수 있다」는 말만 뜬다)
			local dregion = Daily.regionAt(state.sceneKey, npc.id)
			local dboard = dregion and Daily.DATA.boards[dregion]
			if not dboard or level < math.max(Daily.FROM, dboard.from or 0) then
				return false -- 아직 열리지 않았다(은달 항구의 의뢰소는 Lv.30부터 — 그 앞에는 그냥 말을 건다)
			end
			if state.fetchDaily then
				state.fetchDaily() -- 날이 바뀌었으면 새 의뢰가 온다
			end
			Windows.open("daily", Daily.regionAt(state.sceneKey, npc.id), true) -- 그 게시판의 지역(초승달 마을 · 은달 항구 — 2026-10-16)
		elseif kind == "rift" then
			-- 토벌대장: 토벌 창(단계 · 남은 보상 — 들어가는 레벨은 단계마다 창이 가른다)
			task.spawn(function()
				local ok, res = pcall(Net.Invoke, "Rift", "view")
				if ok and res then
					state.rift = res
					Windows.refresh(state.me)
				end
			end)
			Windows.open("rift", nil, true)
		elseif kind == "guild" then
			-- 회관 접수원 다솜(2026-11-24): 길드 창을 「다솜 앞」으로 연다(길드 만들기 · 길드 하우스 열기 · 들어가기)
			Windows.open("guild", "clerk", true)
		elseif kind == "auction" then
			-- 경매사: 경매장 창(넓은 창 — 다른 창을 닫고 혼자 뜬다). 메뉴의 「경매장」(Y)으로 여는 것과 같은 창이다(메이플 옥션 방식 — 주민에게서 멀어져도 닫히지 않는다)
			Windows.open("auction", nil, true)
		elseif kind == "hall" then
			-- 명예의 전당의 비석: 그 비석의 순위판을 연다(hall_level → "level")
			Windows.open("hall", string.match(npc.id, "^hall_(%a+)$") or "level", true)
		elseif kind == "coinshop" then
			-- 보스 주화(2026-11-05 — design/bosscoin.js): 화롯골의 대장장이 숯돌 = 「숯돌의 화로」 창(그 사람이 맡은 세트 — 화심 세트)과 가방
			local setId = nil
			for _, st in require(lune.sim.bosscoin).DATA.sets do
				if st.npc == npc.id then
					setId = st.id
				end
			end
			Windows.close("shop")
			Windows.open("coinshop", setId)
			Windows.open("bag", nil, true)
		elseif kind == "gem" then
			-- 룬 세공사(2026-12-21 S822 사용자 "둘다 가능하게해" — 공방 design/gem.js GEM.npc): 「룬 옵션 변경」 창(가방의 룬 목록이 그 창 안에 있다 · 가방 룬 상세의 「옵션 변경」 단추도 그대로)
			Windows.open("gemroll", nil, true)
		elseif kind == "shop" then
			openService("merchant")
		elseif kind == "smith" then
			-- 대장장이: 강화가 열린 뒤(Lv.8)에는 강화 창부터, 그 전에는 상점부터(상점에서 「제작하러 가기」로 재료 제작을 한다 — 제작은 Lv.1부터)
			openService("forge", if level >= Items.data.OPEN.forge then "enhance" else "craft") -- 강화가 열리기 전(Lv.8)에는 제작 탭부터
		elseif kind == "store" and level >= Items.data.OPEN.store then
			openService("store")
		else
			return false
		end
		Talk.close()
		state.ui.npc, state.ui.scene = npc, state.sceneKey
		return true
	end
end

return Ops
