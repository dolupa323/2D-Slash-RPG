-- 「달의 계승자」 — 퀘스트(shared/lune/sim/quests.luau): 받기 · 잡은 것 세기 · 모으기 · 돌려주기 · 보상 · 주민 머리 위의 표시 · 저장 · 대사가 대화 상자에 들어가는지
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local D = req("ReplicatedStorage/shared/lune/data/quests.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0 -- 치명타는 따로 본다(22_lune_passives.luau의 치명타 검사) — 이 파일은 치명타 없이 피해를 그대로 잰다
local Q = req("ReplicatedStorage/shared/lune/sim/quests")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local F = req("ReplicatedStorage/shared/lune/ui/format")
local pixelText = req("Client/ui/pixelText")

local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
pixelText.Register("small", KIT.font.small, {}) -- 알리미의 할 일은 작은 글씨, 퀘스트 이름과 말풍선의 말은 본문 글씨(client/lune/questHud.luau · ui/talk.luau)
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local QUEST_W = UI.hud.quest.w -- 알리미의 글이 쓸 수 있는 폭

local function measure(text)
	return (pixelText.Measure(text, "small"))
end

-- ---- 1) 자료의 짜임 ----
local npcs = {}
for _, scene in SCENES.scenes do
	for _, n in scene.npcs or {} do
		npcs[n.id] = n
	end
end
local playable, mains = 0, 0
for _, def in D.list do
	expect(def.kind == "main" or def.kind == "side" or def.kind == "job", "갈래 " .. def.id)
	expect(def.lv >= 1 and (def.reward.xp > 0 or def.kind == "job"), "레벨과 경험치 " .. def.id) -- 전직 퀘스트는 경험치가 아니라 다음 차수를 준다
	if def.kind == "main" and string.match(def.id, "^r%d+") == "r1" then -- (2026-12-09: 앞 두 글자로 자르면 r10이 r1로 셌다)
		mains += 1
	end
	-- 이름표 = 지역 + m(메인) / s(부탁) + 차례
	expect(string.match(def.id, "^r%d+[ms]%d+$") ~= nil or (def.region == "arte" and string.match(def.id, "^ar%d%d$") ~= nil) --[[ 아르테의 메인 — 2026-12-26 S864 ]] or (def.city and (string.match(def.id, "^cq%d%d$") ~= nil or string.match(def.id, "^dq%d%d$") ~= nil or string.match(def.id, "^wq%d%db?$") ~= nil)) or (def.kind == "job" and def.id == "job" .. tostring(def.reward.job)), "이름표의 꼴 " .. def.id) -- cq = 2편의 흩어진 퀘스트(2026-10-16)
	if def.after then
		expect(Q.def(def.after) ~= nil, "앞 퀘스트가 있다 " .. def.id)
	end
	if def.playable then
		playable += 1
		expect(SCENES.scenes[def.scene] ~= nil, "할 수 있는 퀘스트의 맵이 있다 " .. def.id)
		expect(npcs[def.giver] ~= nil and (npcs[def.endNpc] ~= nil or def.endNpc == false), "주고받는 주민이 있다 " .. def.id) -- endNpc false = 그 자리에서 끝난다(던전의 문 「수정 틈의 문」 dq01 — 2026-10-21)
		expect(#def.done > 0, "돌려줄 때의 말이 있다 " .. def.id)
		expect(def.auto or #def.offer > 0, "받을 때의 말이 있다 " .. def.id)
		for _, step in def.steps do
			expect(step.n >= 1 and step.pct > 0 and step.pct <= 100, "수와 확률 " .. def.id)
			if step.type == "visit" then
				expect(step.mob == false and SCENES.scenes[step.at] ~= nil, "들르는 맵이 있다 " .. def.id) -- 2026-10-16
			elseif step.type == "meet" then
				-- 만나기(2026-10-16 — 만나면 열림): 졸개가 없고, 그 사람이 어느 장면엔가 서 있다
				local stands = false
				for _, sc in SCENES.scenes do
					for _, n in sc.npcs or {} do
						stands = stands or n.id == step.npc
					end
				end
				expect(step.mob == false and stands, "만날 사람이 서 있다 " .. def.id .. "(" .. tostring(step.npc) .. ")")
			elseif step.type == "beat" then
				-- 주간 보스를 격파(2026-11-27 — 쓰러뜨리고 알리는 퀘스트): 그 보스가 있다 · 한 번 · 그 보스의 문이 있는 맵
				local wb = req("ReplicatedStorage/shared/lune/sim/weekly").boss(step.mob)
				expect(wb ~= nil and step.n == 1 and step.at == wb.door.scene, ("격파할 주간 보스 %s(%s)"):format(def.id, tostring(step.mob)))
			elseif step.type == "use" then
				-- 맵에 놓인 것 앞에서 ↑를 누르는 일: 졸개가 없고 자리가 있다(자리의 검사는 28 · 닿을 수 있는지는 25)
				expect(step.mob == false and typeof(step.spot) == "string" and typeof(step.x) == "number" and typeof(step.y) == "number", "↑를 누르는 일의 자리 " .. def.id)
			else
				expect(COMBAT.mobs[step.mob] ~= nil, ("할 일의 졸개가 있다 %s(%s)"):format(def.id, tostring(step.mob)))
				-- 그 맵에 그 졸개가 실제로 나온다
				local found = false
				for _, m in SCENES.scenes[Q.stepScene(def, step)].mobs do
					found = found or m.kind == step.mob
				end
				for _, m in SCENES.scenes[def.scene].bosses or {} do -- 스토리 보스는 졸개의 목록이 아니라 장면의 bosses에 있다
					found = found or m.kind == step.mob
				end
				expect(found, ("그 맵에 그 졸개가 있다 %s(%s)"):format(def.id, tostring(step.mob)))
			end
			expect(measure(Q.stepText(step, step.n)) <= QUEST_W, ("할 일의 글이 알리미에 들어감 %s — 폭 %d"):format(def.id, measure(Q.stepText(step, step.n))))
		end
		-- 대사: 한 마디가 대화창의 줄 수(세 줄)에 들어간다(2026-10-14부터 퀘스트의 말은 화면 아래의 대화창에 — 폭 F.DIALOG_TEXT_W)
		for _, group in { def.offer, def.wait, def.done } do
			for _, line in group do
				local lines = #string.split(pixelText.Wrap(line, F.DIALOG_TEXT_W, "body"), "\n")
				expect(lines <= F.DIALOG.lines, ("%s의 말이 대화창 %d줄에 들어감(지금 %d줄) — %s"):format(def.id, F.DIALOG.lines, lines, line))
			end
		end
		expect((pixelText.Measure(def.name, "body")) <= QUEST_W, ("퀘스트 이름(본문 글씨)이 알리미에 들어감 %s — 폭 %d"):format(def.name, (pixelText.Measure(def.name, "body"))))
	end
end
expect(playable >= 5, "지금 할 수 있는 퀘스트가 다섯은 된다")
eq(mains, 14, "1지역의 줄 열넷(2026-10-15 간소화 — 스물에서 같은 몬스터를 두 번 잡는 것을 뺐다. 게임에서는 모두 메인이다)")
-- 퀘스트의 줄(사용자 2026-10-13: "라인이 이어지듯이" · "한npc 에 같은시점에 몇개를 겹쳐서" 안 된다): 1지역의 퀘스트는 자료의 차례대로 한 줄 — 앞의 것을 끝내야 다음 것이 열린다
do
	local prev, lastLv, fit = false, 0, {}
	for _, def in D.list do
		if def.region == "r1" and not def.city and def.kind ~= "job" and def.playable then -- (2편의 「큰 항구로」는 줄 밖 — 2026-10-16) 줄에서 뺀 것(2026-10-15)은 받을 수 없다(아래에서 따로 본다)
			expect(def.line == true and def.kind == "main", "줄에 든 퀘스트는 메인이다 " .. def.id)
			eq(def.after, prev, "앞 퀘스트 = 줄의 바로 앞 " .. def.id)
			expect(def.lv >= lastLv, "줄은 레벨이 낮아지지 않는다 " .. def.id)
			prev, lastLv = def.id, def.lv
			table.insert(fit, def)
		end
	end
	-- 어느 때든 받을 수 있는 것은 하나뿐이다: 줄을 처음부터 끝까지 따라가 본다(레벨은 넉넉하게)
	local b = {}
	for i, def in fit do
		local open = 0
		for _, other in fit do
			if Q.state(b, 60, other.id) == "open" then
				open += 1
			end
		end
		eq(open, 1, "받을 수 있는 것은 하나 — " .. def.name)
		eq(Q.state(b, 60, def.id), "open", "그것이 줄의 다음 것이다 " .. def.id)
		expect(Q.accept(b, 60, def.id), "받는다 " .. def.id)
		for _, other in fit do
			expect(Q.state(b, 60, other.id) ~= "open", "하는 중에는 줄의 다른 것을 받을 수 없다 " .. other.id)
		end
		for k, step in def.steps do
			b[def.id].c[k] = step.n
		end
		expect(Q.complete(b, def.id) ~= nil, "돌려준다 " .. def.id)
		-- Lv.10까지는 끊기지 않는다: 돌려받은 주민이 다음 것을 준다(첫 퀘스트만 빼고 — 사당 안에서 끝난다)
		local nextDef = fit[i + 1]
		if nextDef and i > 1 and nextDef.lv < 10 then
			eq(nextDef.giver, def.endNpc, ("「%s」을 돌려받는 주민이 「%s」을 준다"):format(def.name, nextDef.name))
		end
	end
	-- Lv.30까지 줄만 따라가도 레벨이 된다(2026-10-15 사용자: "메인퀘스트만 따라가도 30이 찍힐정도로" — 전에는 Lv.10까지): 퀘스트의 경험치 + 퀘스트가 시키는 사냥(가장 낮은 경험치로)
	local have, lv = N.xpNeed(1), 2 -- 튜토리얼 「달빛 꿈」에서 Lv.2가 되어 사당에서 깬다(2026-10-14 — 공방 questplay.js의 LINE_START)
	local function levelOf(xp: number): number
		local L = 1
		while xp >= N.xpNeed(L) do
			xp -= N.xpNeed(L)
			L += 1
		end
		return L
	end
	for _, def in fit do
		lv = levelOf(have)
		if def.lv <= 30 then
			expect(lv >= def.lv, ("「%s」(Lv.%d)을 받을 때 Lv.%d — 사냥을 더 하지 않아도 된다"):format(def.name, def.lv, lv))
		end
		for _, step in def.steps do
			if step.type ~= "use" then
				have += step.n / (step.pct / 100) * N.mobXp(1)
			end
		end
		have += def.reward.xp
		lv = levelOf(have)
	end
	expect(lv >= 30, "1지역의 줄을 다 따라가면 Lv.30이 된다(2차 전직) — " .. lv)
	-- 메인 줄에서 같은 몬스터를 두 번 잡지 않는다(2026-10-15 사용자: "메인퀘스트에서 반복은 없어야합니다")
	local seenMob = {}
	for _, def in fit do
		for _, step in def.steps do
			if step.mob then
				expect(seenMob[step.mob] == nil, ("줄에서 %s를 두 번 잡지 않는다 — %s · %s"):format(step.mob, tostring(seenMob[step.mob]), def.name))
				seenMob[step.mob] = def.name
			end
		end
	end
	-- 줄에서 뺀 것은 받을 수 없다(이름표는 그대로 — 저장이 다른 퀘스트로 밀리지 않게)
	for _, id in { "r1s1", "r1s2", "r1s4", "r1s5", "r1s8", "r1s9" } do
		local def = Q.def(id)
		expect(def ~= nil and not def.playable and not def.line, "줄에서 뺀 퀘스트 " .. id)
		eq(Q.state({ r1m1 = { done = true, c = {} } }, 60, id), "locked", "뺀 퀘스트는 받을 수 없다 " .. id)
	end
	-- 첫머리의 퀘스트가 귀환 주문서를 준다(사용자: "완전 초반부 퀘스트에서 마을귀환주문서를 뿌려야합니다")
	expect(Q.def("r1m1").reward.scrolls >= 1, "첫 퀘스트의 보상에 귀환 주문서가 있다")
end
-- 2지역: 첫 메인은 도시의 「성문 앞의 견습 기사」(cq03 — 2026-10-24부터 메인)를 끝내야 열린다(전에는 레벨만 되면 — 사용자 2026-10-24 "메인 도시로 오면 메인스토리가 끝나잖아 이어지는 메인스토리 쭉 만들어") · 그 뒤는 앞 메인을 끝내야 열린다
do
	local b = {}
	eq(Q.state(b, 29, "r2m1"), "locked", "2지역의 첫 메인은 Lv.30부터")
	eq(Q.state(b, 30, "r2m1"), "locked", "도시의 「성문 앞의 견습 기사」를 끝내기 전에는 받지 못한다")
	eq(Q.def("cq03").kind, "main", "「성문 앞의 견습 기사」는 메인이다")
	eq(Q.def("r2m1").after, "cq03", "2편의 첫 메인은 「성문 앞의 견습 기사」 뒤")
	eq(Q.def("r3m1").after, "r2m9", "3편의 첫 메인은 2편의 마지막 메인 뒤")
	eq(Q.def("r4m1").after, "r3m9", "4편의 첫 메인은 3편의 마지막 메인(분화구의 깃발) 뒤")
	-- 메인은 보스와 싸우지 않는다(사용자 2026-10-24 "메인퀘스트에 보스가 연관되는게 아니야 메인퀘스트는 그냥 쭉 이야기가 진행되는거야") — 2~4편의 메인 스물일곱은 모두 할 수 있고, 보스를 잡는 할 일이 없다
	for _, r in { "r2", "r3", "r4" } do
		for k = 1, 9 do
			local id = r .. "m" .. k
			local def = Q.def(id)
			expect(def ~= nil and def.playable, "메인을 할 수 있다 " .. id)
			for _, st in (def and def.steps or {}) do
				local mob = st.mob and COMBAT.mobs[st.mob]
				expect(not (mob and mob.boss), "메인에 보스 싸움이 없다 " .. id .. " " .. tostring(st.mob))
			end
		end
	end
	eq(Q.def("r3m9").name, "분화구의 깃발", "3편의 끝 = 분화구의 깃발(↑ 찾기)")
	eq(Q.def("r4m8").name, "열린 성문", "4편 여덟째 = 열린 성문(↑ 빗장 풀기)")
	eq(Q.def("r4m9").name, "봉인의 문", "4편 아홉째 = 봉인의 문(↑ 살피기)")
	b.cq03 = { done = true, c = {} }
	eq(Q.state(b, 30, "r2m1"), "open", "「성문 앞의 견습 기사」를 끝내면 Lv.30에 받는다")
	eq(Q.state(b, 40, "r2m2"), "locked", "2지역도 앞 메인을 끝내야 다음이 열린다")
	expect(Q.accept(b, 30, "r2m1"), "「수정 숲으로」를 받는다")
	eq(Q.state(b, 30, "r2m1"), "ready", "할 일이 없는 메인은 받자마자 돌려줄 수 있다(하늬에게 말을 건다)")
	eq(Q.def("r2m1").giver, "squire", "하늬가 준다(뱃사공은 역할 주민이라 퀘스트를 주지 않는다 — 2026-10-11)")
	eq(Q.def("r2m1").endNpc, "squire", "하늬에게 돌려준다")
	expect(Q.complete(b, "r2m1") ~= nil, "돌려준다")
	eq(Q.state(b, 31, "r2m2"), "open", "다음 메인이 열린다")
	eq(Q.state(b, 60, "r2m7"), "locked", "앞 메인을 끝내지 않은 메인은 받을 수 없다")
end
-- 주민은 제가 선 지역의 퀘스트만 준다(2026-10-10): 여러 맵에 서는 샛별은 1지역에서는 「마을 밖의 그림자」를, 3지역에서는 「땅속으로」를 준다 — 돌려받는 것은 어디서든
do
	local b = {}
	local function has(list, id)
		return table.find(list, id) ~= nil
	end
	for _, def in D.list do
		expect(def.region == string.match(def.id, "^r%d+") or (def.region == "arte" and def.cls == "bow") or def.kind == "job" or (def.city and (def.region == false or def.region == "r1" or def.region == "r2" or ((string.match(def.id, "^wq") ~= nil or string.match(def.id, "^dq") ~= nil) and (def.region == "r3" or def.region == "r4" or def.region == "r5" or def.region == "r8" or def.region == "r9" or def.region == "r10" or def.region == "r11")))), "퀘스트의 지역 " .. def.id) -- (r10 — wq17 풀려난 검은 날개 2026-12-11 S719) -- (r11 — wq16 깨어난 검은 뿔 2026-12-10 S710) -- (r9 — wq13 모래에 묻힌 검은 꼬리 2026-12-03 S605) -- (r8 — wq12 얼어붙은 검은 발톱 · 2026-12-03) -- 2편의 퀘스트: 도시(false) · 반달 나루(r2) · 주간 보스의 퀘스트(wq — 주는 사람이 선 지역) · 던전의 문 퀘스트(dq — 같은 꼴 · 2026-12-01 Lv.50 ~ 160의 열하나)
	end
	for key, scene in SCENES.scenes do
		expect(scene.region == false or scene.region == "r13" or scene.region == "r1" or scene.region == "r2" or scene.region == "r3" or scene.region == "r4" or scene.region == "r5" or scene.region == "r6" or scene.region == "r7" or scene.region == "r8" or scene.region == "r9" or scene.region == "r10" or scene.region == "r11", "장면의 지역 " .. key) -- (r11 — 단풍 계곡 2026-12-10) -- (r10 — 구름 군도 2026-12-09) -- (r9 — 은모래 사막 2026-12-03) -- (r8 — 얼음 산맥 2026-12-03) -- (r7 — 태엽 고원 2026-11-21) -- (r6 — 백석 도성 2026-11-14) -- (r5 — 윤슬 호수: 2026-11-12 전에는 지역 없음으로 내보내져 호수 주민이 퀘스트를 주지 못했다)
	end
	eq(SCENES.scenes.town.region, "r1", "마을은 1지역")
	eq(SCENES.scenes.port.region, "r3", "등불 포구는 3지역의 들머리")
	b.r1m1 = { done = true, c = {} } -- (줄의 앞의 것 — 첫 기술 — 을 끝냈다)
	b.r2m9 = { done = true, c = {} } -- (3편의 첫 메인은 2편의 마지막 메인 뒤 — 2026-10-24)
	expect(has(Q.atNpc(b, 60, "guide", "r1").offer, "r1m2"), "1지역의 샛별은 마을 밖의 그림자를 준다")
	expect(not has(Q.atNpc(b, 60, "guide", "r3").offer, "r1m2"), "3지역의 샛별은 1지역의 퀘스트를 주지 않는다")
	expect(has(Q.atNpc(b, 60, "guide", "r3").offer, "r3m1"), "3지역의 샛별은 땅속으로를 준다")
	expect(not has(Q.atNpc(b, 60, "guide", "r1").offer, "r3m1"), "1지역의 샛별은 3지역의 메인을 주지 않는다")
	eq(Q.mark(b, 60, "guide", "r2"), nil, "2지역의 샛별에게는 줄 것이 없다")
	eq(Q.mark(b, 60, "guide", "r3"), "!", "3지역의 샛별은 「!」")
	expect(Q.accept(b, 60, "r3m1"), "땅속으로를 받는다")
	b.r3m1.c[1] = 12
	expect(has(Q.atNpc(b, 60, "guide", "r1").ready, "r3m1"), "돌려주는 것은 어느 지역의 샛별에게나")
end

-- ---- 2) 받기와 차례 ----
local book = {}
eq(Q.state(book, 1, "r1m1"), "open", "첫 메인은 받을 수 있다")
eq(Q.state(book, 1, "r1m2"), "locked", "앞 메인을 끝내야 다음이 열린다")
eq(Q.state(book, 3, "r1m2"), "locked", "레벨이 돼도 줄의 앞의 것(첫 기술)을 끝내야 열린다")
eq(Q.state(book, 30, "r1m4"), "locked", "맵이 없는 퀘스트는 받을 수 없다")
-- 저절로 받는 퀘스트는 없다(사용자 2026-10-11: "퀘스트를 부여해주는 npc 랑 말을하고 퀘스트를 수락해야 퀘스트가 수락되고") — 첫 메인도 사제에게 말을 걸어 받는다
for _, def in Q.list do
	expect(not def.auto, "저절로 받는 퀘스트가 아니다 " .. def.id)
end
eq(#Q.start(book, 1), 0, "Q.start는 아무것도 받지 않는다")
eq(Q.state(book, 1, "r1m1"), "open", "받기 전이다")
eq(Q.mark(book, 1, "master"), "!", "사제의 머리 위에 !")
expect(Q.isNew(book, 1), "받기 전에도 새 캐릭터다(기술이 잠겨 있다)")
expect(Q.accept(book, 1, "r1m1"), "사제에게서 첫 메인을 받는다")
eq(Q.state(book, 1, "r1m1"), "ready", "첫 메인은 할 일이 없어 받자마자 돌려줄 수 있다")
expect(Q.isNew(book, 1), "받은 뒤에도 끝내기 전에는 새 캐릭터다")
local ok, why = Q.accept(book, 1, "r1m1")
expect(not ok and why == "이미 받은 퀘스트다", "두 번 받지 못한다")
ok, why = Q.accept(book, 9, "r1m2")
expect(not ok and why == "아직 받을 수 없다", "앞 것을 끝내기 전에는 못 받는다")
ok, why = Q.accept({ r1m1 = { done = true, c = {} } }, 2, "r1m2")
expect(not ok and string.find(why, "Lv.3") ~= nil, "레벨이 모자라면 까닭을 알린다(마을 밖의 그림자 Lv.3)")
eq(Q.accept(book, 1, "nothing"), nil, "없는 퀘스트")
eq(Q.accept(book, 1, 42), nil, "id가 글이 아니다")
-- 주민 머리 위의 표시
eq(Q.mark(book, 1, "master"), "?", "돌려줄 것이 있으면 ?")
eq(Q.mark(book, 1, "guide"), nil, "아직 줄 것이 없다")
local reward = Q.complete(book, "r1m1")
expect(reward ~= nil and reward.xp > 0, "첫 메인을 돌려준다")
eq(Q.state(book, 1, "r1m1"), "done", "끝냈다")
eq(Q.complete(book, "r1m1"), nil, "두 번 돌려주지 못한다")
eq(Q.mark(book, 1, "master"), nil, "돌려준 뒤에는 표시가 없다")
eq(Q.mark(book, 2, "guide"), nil, "레벨이 모자라면 아직 표시가 없다(마을 밖의 그림자 Lv.3)")
eq(Q.mark(book, 3, "guide"), "!", "줄의 다음 것(마을 밖의 그림자)을 주는 주민에게 !")
eq(Q.state(book, 3, "r1m2"), "open", "앞의 것을 끝내고 레벨이 되면 받을 수 있다")
local at = Q.atNpc(book, 3, "guide")
eq(#at.offer, 1, "샛별이 줄 퀘스트 하나")
at = Q.atNpc(book, 60, "guide", "r1")
eq(#at.offer, 1, "레벨이 높아도 한 번에 하나만 준다(퀘스트는 한 줄이다)")

-- ---- 3) 잡기 ----
expect(Q.accept(book, 3, "r1m2"), "마을 밖의 그림자를 받는다")
eq(Q.state(book, 1, "r1m2"), "active", "하는 중")
eq(Q.mark(book, 1, "guide"), nil, "하는 중에는 표시가 없다")
eq(#Q.atNpc(book, 1, "elder").wait, 1, "하는 중인 것을 안다(돌려받는 주민 — 촌장)")
local rng = Random.new(5)
-- 퀘스트마다의 맵과 졸개(자료가 바뀌어도 테스트가 따라가게 자료에서 읽는다)
local M2, M3 = Q.def("r1m2"), Q.def("r1m3")
-- 졸개 한 마리를 잡고, 떨어진 퀘스트의 물건을 모두 줍는다. 바뀐 퀘스트들의 id를 돌려준다.
--  잡는 일은 잡는 순간 오르고(Q.onKill), 모으는 물건은 땅에 떨어진 것(Q.drops)을 주우면 가방에 들어가며 가방에 든 수가 곧 숫자다(Q.sync) — 사용자 2026-10-07 · 10-08.
--  여기서는 가방 없이 책만 본다: 주운 수를 책마다 따로 세어 두고 그것으로 맞춘다
local looted = {} -- [책] = { [아이템] = 주운 수 }
local function kill(b, def, r)
	local mob, scene = def.steps[1].mob, def.scene
	local changed = Q.onKill(b, mob, scene)
	looted[b] = looted[b] or {}
	for _, d in Q.drops(b, mob, scene, r or rng) do
		looted[b][d.goods] = (looted[b][d.goods] or 0) + 1
		table.insert(changed, d.quest)
	end
	Q.sync(b, function(item)
		return looted[b][item] or 0
	end)
	return changed
end
eq(#Q.onKill(book, "archer", M2.scene, rng), 0, "다른 졸개는 세지 않는다")
-- 어느 맵에서 잡든 그 몬스터면 센다 · 떨어뜨린다(사용자 2026-10-13: "똑같은 몬스터인데 … 달그림자 사냥터  검병한테는 드랍이 안되고 사냥터 깊은곳 검병한테는 드랍이되고  이런식이면 안됩니다")
do
	-- 2026-10-14부터 한 몬스터는 한 맵에만 산다(한 맵에 한 종류) — 그래도 떨어뜨리는 규칙은 맵이 아니라 몬스터에 붙는다: 「빈 갑옷」의 검병을 다른 장면에서 잡아도 갑옷 조각이 나온다
	local any = { r1m2 = { done = false, c = {} }, r1m3 = { done = false, c = {} } }
	eq(#Q.onKill(any, M2.steps[1].mob, "town"), 1, "다른 맵에서 잡아도 센다")
	local M3 = Q.def("r1m3")
	local got = 0
	for _ = 1, 20 do
		got += #Q.drops(any, M3.steps[1].mob, "r1c1", Random.new(got + 3)) + #Q.drops(any, M3.steps[1].mob, M3.scene, Random.new(got + 9))
	end
	expect(M3.scene == "hunt" and M3.steps[1].type == "gather" and got == 40, "갑옷 조각은 달그림자 사냥터의 검병에게서도, 다른 맵의 검병에게서도 나온다 " .. got)
	-- 이야기의 자리에서만 세는 일(only): 「불타는 마을」의 정예 검병은 사당 지하의 것만
	local M9 = Q.def("r1m9")
	local story = { r1m9 = { done = false, c = {} } }
	expect(M9.steps[1].only == true, "불타는 마을은 그 자리의 것만 센다")
	eq(#Q.onKill(story, M9.steps[1].mob, "r1c1"), 0, "망루에서 잡은 정예 검병은 세지 않는다")
	eq(#Q.onKill(story, M9.steps[1].mob, M9.scene), 1, "사당 지하에서 잡으면 센다")
end
for i = 1, 4 do
	eq(#kill(book, M2), 1, "수습 검병을 잡으면 센다 " .. i)
end
eq(Q.todo(book, "r1m2", { guide = "샛별" })[1], "수습 검병 4/5", "알리미의 글")
eq(Q.state(book, 1, "r1m2"), "active", "넷으로는 모자라다")
eq(Q.complete(book, "r1m2"), nil, "다 하기 전에는 못 돌려준다")
kill(book, M2)
eq(Q.state(book, 1, "r1m2"), "ready", "다섯이면 다 됐다")
eq(#kill(book, M2), 0, "다 찬 뒤에는 더 세지 않는다")
eq(Q.todo(book, "r1m2", { guide = "샛별", elder = "보름 영감" })[1], "보름 영감에게 간다", "다 되면 돌려받을 주민에게 가라고 적는다(촌장 — 다음 퀘스트를 주는 사람)")
eq(Q.mark(book, 1, "elder"), "?", "돌려줄 주민에게 ?")
expect(Q.complete(book, "r1m2") ~= nil, "돌려준다")

-- ---- 4) 모으기: 잡을 때마다 확률로 하나 ----
local b2 = {}
Q.accept(b2, 5, "r1m1")
Q.complete(b2, "r1m1")
Q.accept(b2, 5, "r1m2")
for _ = 1, 5 do
	kill(b2, M2)
end
Q.complete(b2, "r1m2")
expect(Q.accept(b2, 5, "r1m3"), "빈 갑옷을 받는다")
local def3 = Q.def("r1m3")
local kills = 0
while Q.state(b2, 5, "r1m3") ~= "ready" and kills < 500 do
	kill(b2, M3)
	kills += 1
end
eq(Q.state(b2, 5, "r1m3"), "ready", "모으다 보면 다 찬다")
expect(kills >= def3.steps[1].n and kills <= 60, ("여덟 개를 모으는 데 %d마리(평균 열여섯)"):format(kills))
-- 확률: 만 번 굴려 본다
local hits, tries = 0, 20000
for _ = 1, tries do
	local b = { r1m3 = { done = false, c = {} } }
	if #kill(b, M3) > 0 then
		hits += 1
	end
end
expect(math.abs(hits / tries * 100 - def3.steps[1].pct) < 2, ("모으는 물건이 %d%%로 나온다 — %.1f"):format(def3.steps[1].pct, hits / tries * 100))
-- (2026-10-15부터 메인 줄에는 같은 졸개를 잡는 퀘스트가 둘 있지 않다 — 위의 「줄에서 두 번 잡지 않는다」)

-- ---- 5) 그만두기 · 하는 중인 것의 차례 ----
local b4 = { cq03 = { done = true, c = {} } } -- (2편의 첫 메인은 「성문 앞의 견습 기사」 뒤 — 2026-10-24)
local side2 -- 2지역의 첫 부탁(줄을 아직 짜지 않은 지역 — 메인끼리, 부탁끼리 차례로 열린다)
for _, def in D.list do
	if def.kind == "side" and def.playable and def.region == "r2" and not side2 then
		side2 = def
	end
end
expect(side2 ~= nil and side2.after == false, "2지역의 첫 부탁")
expect(Q.accept(b4, 60, side2.id) and Q.accept(b4, 60, "r2m1"), "부탁 하나와 메인 하나를 받는다")
local active = Q.active(b4)
eq(active[1], "r2m1", "메인이 맨 위")
eq(active[2], side2.id, "그다음이 부탁")
eq(#active, 2, "하는 중 둘")
ok, why = Q.drop(b4, "r2m1")
expect(not ok and why == "메인 퀘스트는 그만둘 수 없다", "메인은 못 그만둔다")
expect(Q.drop(b4, side2.id), "주민의 부탁은 그만둘 수 있다")
eq(Q.state(b4, 60, side2.id), "open", "그만두면 다시 받을 수 있다")
eq(Q.drop(b4, side2.id), nil, "받지 않은 것은 그만둘 수 없다")
-- 2지역의 부탁은 흩어져 있다(2026-10-16 — 사용자: "퀘스트는 필수 진행이 아니라, 여기저기 흩어져있고"): 레벨이 되면 저마다 열린다 — 앞뒤가 없다
do
	local opens = 0
	for _, def in D.list do
		if def.kind == "side" and def.region == "r2" and Q.state(b4, 60, def.id) == "open" then
			opens += 1
		end
	end
	expect(opens > 1, "2지역의 부탁은 레벨이 되면 여럿이 열린다(흩어진 부탁) — " .. opens)
end

-- ---- 6) 캐릭터: 보상 · 저장 ----
local h = Hero.new(1, "axion")
eq(Q.state(h.quests, 1, "r1m1"), "open", "새 캐릭터는 첫 메인을 아직 받지 않았다")
eq(Hero.questDone(h, "r1m1"), nil, "받지 않은 퀘스트는 돌려주지 못한다")
expect(Q.accept(h.quests, 1, "r1m1"), "사제에게서 받는다")
local money0, xpNeed = h.money, N.xpNeed(1)
local got, ups = Hero.questDone(h, "r1m1")
expect(got ~= nil, "돌려주고 보상을 받는다")
eq(h.money, money0 + got.money, "달돈")
expect(ups >= 1 and h.level >= 2, ("경험치 %d로 레벨이 오른다(Lv.1의 필요 %d)"):format(got.xp, xpNeed))
local none, whyNot = Hero.questDone(h, "r1m1")
expect(none == nil and whyNot == "이미 끝낸 퀘스트다", "두 번 받지 못한다")
expect(Q.accept(h.quests, math.max(h.level, 3), "r1m2"), "줄의 다음 것(마을 밖의 그림자)을 받는다")
h.quests.r1m2 = { done = false, c = { 2 } } -- (저장을 보려고 하는 중인 잡기 퀘스트를 하나 넣어 둔다)
local Bag17 = req("ReplicatedStorage/shared/lune/sim/bag")
local pots = Hero.potions(h)
local back = Hero.unpack(1, Hero.pack(h))
eq(Q.state(back.quests, back.level, "r1m1"), "done", "끝낸 것이 그대로")
eq(Q.state(back.quests, back.level, "r1m2"), "active", "하는 중인 것이 그대로")
eq(back.quests.r1m2.c[1], 2, "센 수가 그대로")
-- 물약 보상
-- 모으는 물건은 가방에 든다(빈 갑옷 — 검병의 갑옷 조각): 모자라면 돌려주지 못하고, 돌려주면 모은 만큼 빠진다
do
	h.quests.r1m2 = { done = true, c = { 5 } }
	h.level = math.max(h.level, 4)
	h.quests.r1m3 = { done = false, c = {} }
	local def3h = Q.def("r1m3")
	local item, need = def3h.steps[1].item, def3h.steps[1].n
	Bag17.give(h, item, need - 1)
	expect(Hero.syncQuests(h) and h.quests.r1m3.c[1] == need - 1, "가방에 든 수가 숫자다")
	local no, whyNo = Hero.questDone(h, "r1m3")
	expect(no == nil and whyNo == "아직 다 하지 못했다", "하나 모자라면 돌려주지 못한다")
	Bag17.give(h, item, 3)
	Hero.syncQuests(h)
	eq(h.quests.r1m3.c[1], need, "모을 수까지만 센다")
	expect(Hero.questDone(h, "r1m3") ~= nil, "다 모으면 돌려준다")
	eq(Bag17.count(h, item), 2, "모은 만큼 가방에서 빠진다(남는 것은 그대로)")
end
-- 보상의 물약(마을 밖의 그림자 — 2026-10-15에 등불 심지의 물약을 이어받았다): 소비 칸이 가득 차면 돌려주지 못한다(아무것도 잃지 않는다)
do
	local hp = Hero.new(3, "riven")
	hp.level = 3
	hp.quests.r1m1 = { done = true, c = {} }
	hp.quests.r1m2 = { done = false, c = { Q.def("r1m2").steps[1].n } }
	local pots2 = Hero.potions(hp)
	local keep = table.clone(hp.use)
	for i = 1, Bag17.size(hp) do
		hp.use[i] = { item = "potion4", n = 200 }
	end
	local full, whyFull = Hero.questDone(hp, "r1m2")
	expect(full == nil and whyFull == "가방의 소비 칸이 모자란다" and not hp.quests.r1m2.done, "소비 칸이 가득 차면 돌려주지 못한다")
	hp.use = keep
	local r2 = Hero.questDone(hp, "r1m2")
	expect(r2 ~= nil and r2.potions > 0 and Hero.potions(hp) == pots2 + r2.potions, "물약을 받는다(가방의 소비 탭)")
end
-- 그만두면 모으던 물건도 사라진다
do
	-- (그만둘 수 있는 것은 주민의 부탁뿐이다 — 1지역은 모두 줄에 든 메인이라, 물건을 모으는 다른 지역의 부탁으로 본다)
	local gs
	for _, def in D.list do
		if def.kind == "side" and def.playable and def.steps[1] and def.steps[1].type == "gather" and def.steps[1].n >= 4 and not gs then
			gs = def
		end
	end
	expect(gs ~= nil, "물건을 모으는 부탁이 있다")
	local hd = Hero.new(7, "mooni")
	hd.level = 60
	hd.quests[gs.id] = { done = false, c = {} }
	local item = gs.steps[1].item
	Bag17.give(hd, item, 4)
	Hero.syncQuests(hd)
	eq(hd.quests[gs.id].c[1], 4, "넷을 모았다")
	expect(Hero.questDrop(hd, gs.id), "그만둔다")
	eq(Bag17.count(hd, item), 0, "그만두면 모으던 물건도 사라진다")
	eq(Hero.questDrop(hd, gs.id), nil, "하는 중이 아니면 그만둘 수 없다")
	hd.quests.r1m2 = { done = false, c = {} }
	eq(Hero.questDrop(hd, "r1m2"), nil, "줄에 든 퀘스트(마을 밖의 그림자)는 메인이라 그만둘 수 없다")
	eq(Hero.questDrop(hd, "r1m1"), nil, "메인은 그만둘 수 없다")
end
-- 줄에서 뺀 퀘스트(2026-10-15)를 하는 중이던 저장: 읽을 때 지운다(끝낼 수도 돌려줄 주민도 없다) — 끝낸 것은 남긴다. 길찾기가 주민을 찾다 멈추지 않는다
do
	local saved = Q.pack({ r1m1 = { done = true, c = {} }, r1s1 = { done = false, c = { 2 } }, r1s2 = { done = true, c = {} }, r1m2 = { done = false, c = { 1 } } })
	local back = Q.unpack(saved)
	eq(back.r1s1, nil, "하는 중이던 뺀 퀘스트는 지운다(등불 심지)")
	expect(back.r1s2 ~= nil and back.r1s2.done, "끝낸 뺀 퀘스트는 남긴다(낡은 달력)")
	expect(back.r1m2 ~= nil and back.r1m2.c[1] == 1, "줄의 퀘스트는 그대로")
	eq(Q.endScene(Q.def("r1s1")), nil, "주민이 없는 퀘스트의 장면은 nil(오류가 아니다)")
	eq(Q.giverScene(Q.def("r1s1")), nil, "주는 주민이 없어도 nil")
end
-- 퀘스트가 생기기 전의 저장 · 깨진 저장
local old = Hero.pack(Hero.new(2, "riven"))
old.quests = nil
eq(Q.state(Hero.unpack(2, old).quests, 1, "r1m1"), "open", "옛 저장의 캐릭터도 첫 메인을 사제에게 받을 수 있다")
local bad = Hero.pack(h)
bad.quests = { r1m2 = { d = 0, c = { 99, 5 } }, ghost = { d = 1, c = {} }, r1m3 = "x", r1m1 = { d = 1, c = "y" } }
local fixed = Hero.unpack(1, bad)
eq(fixed.quests.r1m2.c[1], 5, "넘치는 수는 필요한 만큼으로")
eq(fixed.quests.ghost, nil, "모르는 퀘스트는 버린다")
eq(fixed.quests.r1m3, nil, "꼴이 이상한 것은 버린다")
eq(Q.state(fixed.quests, 5, "r1m1"), "done", "끝낸 표시는 살린다")
-- 화면에 보내는 꼴: 수의 표에 빈 데가 없다
local v = Q.view({ r1m2 = { done = false, c = {} }, r1m1 = { done = true, c = {} } })
eq(v.r1m2.c[1], 0, "안 센 것은 0으로 채운다")
eq(#v.r1m1.c, 0, "할 일이 없는 퀘스트")

-- ---- 9) 모으는 물건은 땅에 떨어지고, 주워야 오른다 ----
--  사용자 2026-10-07: "퀘스트 아이템이나 , 기타아이템들은 왜 드롭도되지않고 그림도없고 그냥 텍스트로만 오르나요?"
do
	local KIT9 = req("ReplicatedStorage/shared/lune/data/kit.generated")
	local gathers = 0
	for _, def in D.list do
		for _, step in def.steps do
			if step.type == "gather" then
				gathers += 1
				expect(typeof(step.icon) == "string" and KIT9.parts.icons.icons[step.icon] ~= nil, ("모으는 물건마다 제 그림이 있다: %s(%s)"):format(step.name, tostring(step.icon)))
			else
				eq(step.icon, false, "잡는 일에는 물건의 그림이 없다 " .. def.id)
			end
		end
	end
	expect(gathers >= 3, "모으는 퀘스트가 있다")
	local def = Q.def("r1m3")
	local step = def.steps[1]
	local book = { r1m3 = { done = false, c = {} } }
	-- 잡기만 해서는 오르지 않는다
	for _ = 1, 200 do
		eq(#Q.onKill(book, step.mob, def.scene), 0, "모으는 퀘스트는 잡는 것만으로 오르지 않는다")
	end
	eq(book.r1m3.c[1] or 0, 0, "줍기 전에는 0개")
	-- 떨어진 것: 그 퀘스트 · 그 일 · 물건의 이름과 그림
	local r9 = Random.new(11)
	local seen = nil
	for _ = 1, 100 do
		for _, d in Q.drops(book, step.mob, def.scene, r9) do
			seen = d
		end
	end
	expect(seen ~= nil and seen.quest == "r1m3" and seen.step == 1 and seen.name == step.name and seen.icon == step.icon, "떨어진 물건이 그 퀘스트의 것이다")
	eq(#Q.drops(book, "archer", def.scene, r9), 0, "다른 졸개에게서는 떨어지지 않는다")
	eq(#Q.drops(book, step.mob, "town", r9), 1, "어느 맵에서 잡든 그 몬스터면 떨어뜨린다(맵으로 가리지 않는다 — 사용자 2026-10-13)")
	eq(#Q.drops({}, step.mob, def.scene, r9), 0, "받지 않은 퀘스트의 물건은 떨어지지 않는다")
	expect(seen.goods == step.item and typeof(step.item) == "string", "떨어진 물건은 가방에 들어갈 아이템의 이름표를 갖고 있다")
	-- 가방에 든 수가 곧 숫자다(Q.sync): 하나씩 오르고, 모을 수를 넘지 않는다(다 모으면 더 떨어지지도 않는다)
	local have = 0
	local function count(item)
		return if item == step.item then have else 0
	end
	expect(not Q.sync(book, count), "가진 것이 없으면 바뀌는 것도 없다")
	for i = 1, step.n do
		have = i
		expect(Q.sync(book, count), "가방에 들어오면 오른다 " .. i)
		eq(book.r1m3.c[1], i, "하나씩 오른다")
	end
	have = step.n + 5
	expect(not Q.sync(book, count), "모을 수를 넘게 가져도 숫자는 그대로다")
	eq(book.r1m3.c[1], step.n, "모을 수를 넘지 않는다")
	for _ = 1, 50 do
		eq(#Q.drops(book, step.mob, def.scene, r9), 0, "다 모은 뒤에는 떨어지지 않는다")
	end
	-- 버려서 줄면 숫자도 준다(가방이 참이다) · 끝낸 퀘스트는 건드리지 않는다
	have = 2
	expect(Q.sync(book, count) and book.r1m3.c[1] == 2 and not Q.isReady(book, "r1m3"), "가진 수가 줄면 숫자도 준다")
	have = step.n
	Q.sync(book, count)
	expect(Q.isReady(book, "r1m3"), "다시 다 모았다")
	local doneBook = { r1m3 = { done = true, c = { step.n } } }
	have = 0
	expect(not Q.sync(doneBook, count) and doneBook.r1m3.c[1] == step.n, "끝낸 퀘스트의 숫자는 가방을 따라 줄지 않는다")
	-- 돌려줄 때 가져가는 것 · 그 물건을 모으는 퀘스트가 있는가
	local takes = Q.takes("r1m3")
	expect(#takes == 1 and takes[1].item == step.item and takes[1].n == step.n, "돌려줄 때 모은 만큼 가져간다")
	eq(#Q.takes("r1m2"), 0, "잡는 퀘스트는 가져가는 것이 없다")
	eq(#Q.takes("no_such"), 0, "없는 퀘스트")
	expect(Q.wants(book, step.item) and not Q.wants(book, step.item, "r1m3") and not Q.wants(doneBook, step.item) and not Q.wants({}, step.item), "그 물건을 모으는 중인 퀘스트가 있는가")
	-- 모으는 물건마다 아이템 목록(GOODS)에 있다: 기타 탭 · 같은 이름과 그림 · 그 퀘스트
	local ItemsQ = req("ReplicatedStorage/shared/lune/sim/items")
	for _, d in Q.list do
		for _, st in d.steps do
			if st.type == "gather" then
				local g = ItemsQ.goods(st.item)
				expect(g ~= nil and g.tab == "etc" and g.kind == "quest" and g.name == st.name and g.icon == st.icon, "모으는 물건 = 기타 아이템: " .. st.name)
			else
				eq(st.item, false, "잡는 일에는 아이템이 없다 " .. d.id)
			end
		end
	end
end
