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
