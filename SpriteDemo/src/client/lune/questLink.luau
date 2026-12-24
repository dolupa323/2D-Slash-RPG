-- 퀘스트의 화면 이음매: 서버가 보낸 퀘스트의 상태(Net "Quests") — 받은 퀘스트의 「수락」 · 길찾기 · 퀘스트 연출(받음 · 할 일을 다 함 · 돌려줌) · 「완료」 ·
--  첫 기술을 배워 스킬 칸이 생김 · 열린 문의 알림 · 전직 — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Cine = require(lune.cine)
local Effects = require(script.Parent.effects)
local GainLog = require(script.Parent.gainLog) -- 얻은 것을 줄로 쌓는 획득 알림(2026-10-18)
local Guide = require(script.Parent.guide)
local Hud = require(script.Parent.hud)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local Quests = require(lune.sim.quests)

local Ops = {}
local cineSeen, jobCall, queueCine, skillsLocked, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	cineSeen, jobCall, queueCine, skillsLocked, state = d.cineSeen, d.jobCall, d.queueCine, d.skillsLocked, d.state
	for _, name in { "cineSeen", "jobCall", "queueCine", "skillsLocked", "state" } do
		assert(d[name] ~= nil, "questLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 퀘스트: 바뀐 상태. doneId = 방금 끝낸 퀘스트
	Net.OnClient("Quests", function(book, doneId)
		local lockedWas = skillsLocked(true)
		-- 방금 받은 퀘스트: 머리 위에 「○○ 수락」
		for id, st in book do
			local q = Quests.def(id)
			if q and not st.done and not (state.quests or {})[id] then
				if state.fx then
					state.fx:float(("「%s」 수락"):format(q.name), state.body.x, state.body.y - 84, Effects.MINT, 2)
				end
				-- 메인 · 전직 퀘스트는 받으면 길찾기가 켜진다(사용자 2026-10-13: "메인 퀘스트는 수락하면  길찾기가 활성화가 되는게 디폴트입니다") — 알리미의 화살표 단추로 끈다
				if q.kind == "main" or q.kind == "job" then
					state.navi = id
				end
				-- 저절로 이어 받은 것(flow — 아르테의 숲 · 2026-12-25 S855): 주는 사람의 말을 이어서 띄운다(boot.luau의 고리 — 장면이 끝난 뒤). 말을 걸어 받은 것(questSent)은 이미 들었다
				if q.flow and ((state.questSent or {})[id] or 0) <= os.clock() then
					state.flowTalk = { id = id, at = os.clock() + 0.6 }
				end
			end
		end
		-- 퀘스트 연출: 받은 퀘스트(장의 이름 · 받은 뒤의 장면) · 할 일을 다 한 퀘스트 · 돌려준 퀘스트의 장면을 줄 세운다(들어올 때의 첫 상태는 거른다)
		if state.quests then
			local old, seen = state.quests, cineSeen()
			for id, st in book do
				if not st.done and not old[id] then
					queueCine(Cine.findAll("accept", id, nil, seen))
				end
				if old[id] and Quests.isReady(book, id) and not Quests.isReady(old, id) then
					queueCine(Cine.findAll("goal", id, state.sceneKey, seen))
				end
			end
			if doneId then
				queueCine(Cine.findAll("complete", doneId, nil, seen))
			end
		end
		state.quests = Quests.bind(book, state.who) -- (누구의 퀘스트인지 — 직업마다 다른 줄: sim/quests.luau Q.bind)
		if state.drawQuests then
			state.drawQuests()
		end
		local def = doneId and Quests.def(doneId)
		if def and state.fx and def.kind ~= "job" then -- 전직은 화면 가운데의 큰 알림이 알린다
			state.fx:float(("「%s」 완료"):format(def.name), state.body.x, state.body.y - 84, Effects.GOLD, 2.2) -- 쌓인 이름표 · 레벨 업 글씨보다 위에
			GainLog.quest(def.name)
			Music.sfx("success") -- 효과음(사용자 2026-10-14: 퀘스트 완료 징글은 없다)
		end
		-- 사제에게 첫 기술을 배웠다: 스킬 칸이 생긴다
		if lockedWas and not skillsLocked(true) then
			Hud.setLocked(false)
			Guide.banner("기술을 배웠다", "화면 아래에 스킬 칸이 생겼다", 4)
		end
		-- 그 퀘스트를 끝내야 열리는 문이 열렸다(초승달 마을의 작은 나루 — 「불타는 마을」): 어디에 무엇이 열렸는지 알린다
		if def then
			for _, o in Quests.opens(def.id) do
				Guide.banner(Quests.OPENED.head, Quests.OPENED.line:format(o.place, o.label), 7)
			end
		end
		-- 전직 퀘스트: 받을 수 있게 됐다("달이 부른다") · 돌려줘서 전직했다
		jobCall()
		if def and (def.kind == "job" or def.cls) and def.reward.job then -- (아르테의 2차 전직은 제 메인 줄에 들어 있다)
			Guide.banner(("%d차 전직"):format(def.reward.job), "스킬 창에 새 스킬이 열렸다 — 사냥기와 보스기가 새것으로 바뀌었다", 6)
			Music.jingle("jobup")
		end
	end)
end

return Ops
