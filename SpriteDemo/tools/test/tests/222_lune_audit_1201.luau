-- 「달의 계승자」 — 2026-12-01 밤 전체 점검에서 고친 것들(LUNE_PLAN S563).
--  사용자: "의도한대로 전부동작하는지 이벤트에서 요구하는데 수행이불가능한건없는지 … 리메이크 캐릭터들도 잘작동하는지 확인하고"
--  ① 무니: 「달빛 전환」을 처음 배운 순간 「검」(켜짐)으로 시작한다 — 그 전: 꺼진 채라 곧바로 「가호」(힐러)가 되어 대검 기술이 거절되거나 60% 세기로 바뀌었다
--  ② 겨울 「매주」: 눈꽃 사냥터의 지역은 모두 열린 지역 · 「던전 n번」은 다섯 번까지 · 「주간 보스 n번」은 끝 주 말고 한 번 · 눈싸움은 「던지기」로 센다
--  (던전의 마지막 구간 = 레벨 상한은 시험 220 · 눈꽃 여정의 던전 미션은 시험 202 · 눈덩이를 던질 때 세는 것은 시험 219 · 리븐 질풍 일섬은 아래 ③)
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local WINTER = req("ReplicatedStorage/shared/lune/data/winter.generated")
local WM = req("ReplicatedStorage/shared/lune/data/worldmap.generated")

-- ① 무니
do
	local h = Hero.new(22201, "mooni")
	Hero.setLevel(h, 30, Hero.jobAt(30))
	expect((h.skills.mn_shard or 0) == 0 and not Kit.grace(h), "달빛 전환을 배우기 전 = 가호가 아니다")
	Hero.autoSkill(h) -- 「추천대로 찍기」
	expect((h.skills.mn_shard or 0) >= 1, "추천대로 찍으면 달빛 전환을 배운다")
	expect(h.kit.on == true and not Kit.grace(h), "처음 배운 순간 = 켜짐(검) — 가호가 아니다")
	expect(Kit.faceOk(h, "mn_spin"), "대검 사냥기를 그대로 쓸 수 있다")
	Kit.toggle(h)
	expect(h.kit.on == false and Kit.grace(h), "한 번 누르면 가호")
	local lv = h.skills.mn_shard
	Hero.setLevel(h, 60, Hero.jobAt(60))
	if (h.skills.mn_shard or 0) >= 1 then
		Hero.autoSkill(h)
		expect(h.kit.on == false and Kit.grace(h), "배운 뒤에 더 올릴 때는 모드를 건드리지 않는다(가호 그대로)")
	end
	local _ = lv
	-- 다른 직업의 사출기는 그대로(배워도 저절로 켜지지 않는다)
	local a = Hero.new(22202, "axion")
	Hero.setLevel(a, 30, Hero.jobAt(30))
	Hero.autoSkill(a)
	local learned = false
	for id in a.skills do
		learned = learned or Kit.isToggle(a, id)
	end
	expect(learned and a.kit.on == false, "액시온의 사출기는 배워도 꺼진 채(그대로)")
end

-- ② 겨울 「매주」
do
	local M = WINTER.more or (WINTER.event and WINTER.event.more)
	expect(M ~= nil, "겨울 「매주」의 자료")
	if M then
		for w, regions in M.zone.weeks do
			for _, rid in regions do
				expect(WM.regions[rid] ~= nil and not WM.regions[rid].closed, ("%d주차 눈꽃 사냥터 %s = 열린 지역"):format(w, tostring(rid)))
			end
		end
		for w, th in M.themes do
			for _, m in th.missions do
				if m.what == "dungeon" then
					expect(m.n <= 5, ("%d주차 「던전 %d번」 — 다섯 번까지(던전은 하루 한 번)"):format(w, m.n))
				elseif m.what == "boss" and w < #M.themes then
					expect(m.n <= 1, ("%d주차 「주간 보스 %d번」 — 끝 주 말고 한 번"):format(w, m.n))
				end
			end
		end
		expect(string.find(M.words.mission.snow, "던지기", 1, true) ~= nil, "눈싸움의 미션 글 = 던지기")
	end
end

-- ③ 버닝 캐릭터를 지우면(2026-12-01 밤 사용자 "버닝캐릭터를 지우면 다시 버닝캐릭터를 생성할수있는데 수령한 버닝보상을 또받지는못해. 경고도띄우고"):
--   버닝의 자리가 비어 새 캐릭터를 다시 버닝으로 만들 수 있다 · 이미 받은 레벨 달성 보상은 다시 받지 못한다 · 지우는 창에 알림 글이 있다
do
	local handlers = {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function() end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local disk, book, logs = {}, {}, {}
	MOCK("ServerScriptService/server/lune/modules/store", {
		loadAccount = function(id) return disk[id] end,
		saveAccount = function(id, data) disk[id] = data; return true end,
		loadOld = function() return nil end,
		nameOwner = function(key) return book[key] end,
		claimName = function(key, id) book[key] = id; return true end,
		freeName = function(key) book[key] = nil end,
		rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		logAdd = function(key, n) logs[key] = (logs[key] or 0) + (n or 0); return logs[key] end,
		logGet = function(key) return logs[key] or 0 end,
		isOffline = function() return false end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
	local TITLE = req("ReplicatedStorage/shared/lune/data/title.generated")
	local clock0 = Winter.clock
	Winter.clock = function()
		return Winter.FROM + 86400 + 3600
	end
	World.start()
	local p = { UserId = 22290, Name = "burn22290", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", "버닝하나", "riven", true)
	expect(made and made.ok and made.burn == true, "버닝 캐릭터로 만들었다")
	handlers.Chars(p, "enter", made.id)
	local s = World.session(p)
	local wn = s.acct.wn
	eq(wn.burn, made.id, "계정의 버닝 캐릭터")
	-- Lv.10의 보상을 받는다
	s.hero.level = 10
	local r = handlers.Winter(p, "burnTake", 10)
	expect(r and r.ok == true and wn.burnGot[10] == true, "버닝 Lv.10의 보상을 받았다")
	-- 캐릭터 고르기로 나가 지운다(이름을 똑같이 적어)
	local left = handlers.Chars(p, "leave")
	local view0 = left and (left.select or left)
	local seen = false
	for _, c in (view0 and view0.chars) or {} do
		seen = seen or (c.id == made.id and c.burn == true)
	end
	expect(seen, "고르는 화면의 표에 버닝 캐릭터의 표시(burn) — 지우는 창이 이것으로 알림을 띄운다")
	expect(typeof(TITLE.text.removeBurn) == "string" and string.find(TITLE.text.removeBurn, "버닝", 1, true) ~= nil, "지우는 창의 알림 글이 있다")
	local del = handlers.Chars(p, "delete", made.id, "버닝하나")
	expect(del and del.ok == true, "지웠다")
	local acct = s.acct
	eq(acct.wn.burn, false, "버닝의 자리가 비었다")
	expect(acct.wn.burnGot[10] == true, "받은 버닝 보상의 기록은 남는다")
	expect(del.select.burnAsk == true, "새 캐릭터를 만들 때 다시 「버닝으로 만들까요?」를 묻는다")
	local again = handlers.Chars(p, "create", "버닝둘", "axion", true)
	expect(again and again.ok and again.burn == true and acct.wn.burn == again.id, "새 캐릭터를 다시 버닝으로 만들었다")
	handlers.Chars(p, "enter", again.id)
	local s2 = World.session(p)
	s2.hero.level = 20
	r = handlers.Winter(p, "burnTake", 10)
	expect(r and r.ok ~= true, "이미 받은 Lv.10의 보상은 다시 받지 못한다")
	r = handlers.Winter(p, "burnTake", 20)
	expect(r and r.ok == true, "아직 받지 않은 Lv.20의 보상은 받는다")
	World.removePlayer(p)
	Winter.clock = clock0
end
