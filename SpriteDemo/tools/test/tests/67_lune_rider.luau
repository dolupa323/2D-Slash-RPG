-- 「달의 계승자」 — 탈것을 탄 영웅(client/lune/rideView.luau · 2026-10-21).
--  사용자: "캐릭터가 탑승한모습이 자연스럽지않아요" — 골라 주신 것: 앉은 자리가 어긋남 · 영웅이 너무 큼 · 상반신만 꽂혀 보임 · 영웅이 굳어 있음 ·
--   "탑승할때 플레이어도 idle 재생하면될듯 그 위치에서"
--  보는 것: ① 탄 동안 영웅의 크기 = 원래 크기(riderSize 1 — 사용자 "캐릭터가 탈것 탔을때 너무작다 크기는 원래대로해야겠네") ② update가 자리와 그 배를 돌려준다(내리면 nil)
--   ③ 영웅의 발 = 기준점 + seat + 그 장의 bob — 동작마다 한 자리(사용자 "플레이어 흔들림 없애고") ④ 달리기의 장 수(질주 · 걷기 — 12-10 · 12-11부터 Aether) · 장마다 _front(등 아래만 영웅 앞에)
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local stage = { scale = 5 }
MOCK("Client/lune/stage", stage)
local Real = req("Client/lune/sprite")

local last = {}
MOCK("Client/lune/sprite", {
	new = function(_, id)
		local s = { char = CHARS.chars[id] or { id = id }, label = { Visible = true } }
		function s.set(_, clip, f, x, y, dir)
			last[id] = { clip = clip, f = f, x = x, y = y, dir = dir }
		end
		function s.destroy() end
		return s
	end,
	frameAt = function(_, _, t)
		return 1 + math.floor(t * 12) % 6
	end,
	sizeOn = Real.sizeOn,
})
local RideView = req("Client/lune/rideView")

-- ① 크기
eq(RIDE.riderSize, 1, "탄 영웅은 원래 크기")
for _, k in { 3, 4, 5, 6 } do
	stage.scale = k
	local px = k * Real.sizeOn(RIDE.riderSize)
	expect(math.abs(px - math.floor(px + 0.5)) < 1e-9, ("배율 %d에서 탄 영웅의 한 점 %.2f화소 — 정수여야"):format(k, px))
end
stage.scale = 5
eq(Real.sizeOn(RIDE.riderSize), 1, "1080p: 원래 크기(한 점 5화소)")

-- (아래 ⑤의 WINTER_NEW와 같은 표 — 늑대 · 사슴 · 멧돼지의 id를 쓰지만 그림은 전용 시안의 새 탈것)
local WINTER_NEW0 = { mount_boar_frost = true, mount_wolf_snow = true, mount_wolf_aurora = true, mount_deer_ice = true, mount_deer_snow = true }
-- 윤슬 탈것 상자의 새 디자인(2026-12-31 S929) — 늑대 둘 · 사슴 둘 · 멧돼지 둘은 2027-01-01 S935에 그 전 그림으로(사용자 "윤슬시리즈에서 멧돼지, 사슴,늑대라인은 롤백해")
local LAKE_NEW = { mount_jelly = true, mount_whale = true, mount_serpent = true, mount_cloud = true }
for id, like in { mount_wolf_lake = "mount_wolf", mount_wolf_dusk = "mount_wolf", mount_deer_lake = "mount_deer", mount_deer_obsidian = "mount_deer", mount_boar_lake = "mount_boar", mount_boar_blossom = "mount_boar" } do
	local a, b = CHARS.chars[id], CHARS.chars[like]
	expect(a.fw == b.fw and a.fh == b.fh and a.ox == b.ox and a.oy == b.oy and a.size == b.size, id .. ": 되돌린 그림 = " .. like .. "의 장 그대로(색만)")
	for clip, c in b.clips do
		expect(a.clips[clip] ~= nil and #a.clips[clip].frames == #c.frames and a.clips[clip].fps == c.fps, id .. ": 동작 " .. clip)
	end
end
-- ② · ③ 자리와 크기
for _, m in RIDE.mounts do
	local rv = RideView.new({}, 4, nil)
	rv:setRide(m.id)
	local seen = {}
	for i = 0, 5 do
		local now = i / 12 + 0.001
		local x, y, s = rv:update(now, 1 / 60, 300, 200, 1, true, false, false)
		expect(x ~= nil and s ~= nil, m.id .. ": 탄 동안 영웅의 자리 · 크기를 돌려준다")
		local f = 1 + math.floor(now * 12) % 6
		local ms = Real.sizeOn(CHARS.chars[m.id].size or 1) -- 탈것은 size배로 그린다(영웅의 자리도 그 배)
		eq(y, 200 + (m.seat.dy + (m.bob.run[f] or 0)) * ms, m.id .. (": 달리기 %d장 — 발 = 기준점 + (seat + bob) x 탈것의 배"):format(f))
		eq(x, 300 + (m.seat.dx + ((m.bobx and m.bobx.run and m.bobx.run[f]) or 0)) * ms, m.id .. ": 안장의 열(x 탈것의 배)")
		eq(s, Real.sizeOn(RIDE.riderSize), m.id .. ": 줄여 그리는 배")
		seen[y] = true
		expect(m.seat.dy + (m.bob.run[f] or 0) < -8, m.id .. ": 영웅의 발은 탈것의 등 위(땅보다 8점 넘게 위)")
	end
	local kinds = 0
	for _ in seen do
		kinds += 1
	end
	-- 2026-10-21 사용자 "플레이어 흔들림 없애고" → 달리는 동안 영웅은 한 자리(높이 한 가지)
	eq(kinds, 1, m.id .. ": 달리는 동안 영웅이 흔들리지 않는다(높이 한 가지)")
	local x, y, s = rv:update(1, 1 / 60, 300, 200, 1, true, false, true)
	expect(x == nil and y == nil and s == nil, m.id .. ": 사다리 · 기술 중(감춤)에는 nil — 영웅은 제 크기 · 제 동작")
	-- ④ 질주 여섯 장 · 장마다 영웅 앞에 다시 그리는 등
	local c = CHARS.chars[m.id]
	-- (거대 탈것 「이끼 골렘」은 질주가 아니라 느린 걷기 네 장 — 2026-10-22 · 시험 80)
	-- (2026-12-10 S707: 이끼 골렘 · 황금 골렘의 걷기 = Aether 여덟 장 / 2026-12-11 S711 사용자 "당연한거아니야?" — 달빛 늑대 · 쇠 멧돼지의 달리기 = Aether 질주 여덟 장 ·
	--  수정 사슴 = 일곱 장(Aether 영상에서 한 걸음이 7장) — 색만 바꾼 늑대 · 사슴 · 멧돼지 · 황금 골렘도 같은 장. 그 전: 10-21 Codex 질주 여섯 장 · 골렘 걷기 네 장)
	-- (2026-12-11 S714: 이끼 골렘 · 황금 골렘의 걷기 = 새 Aether 한 걸음 열두 장 · 서리 비룡의 날기 = 날개가 등 위에서만 오르내리는 여덟 장
	--  — 사용자 "골렘 라이딩 엄청이상하거든?" · "빙룡 팔이없어져서" — 그 전: 골렘 여덟 장 · 비룡 여섯 장(날개를 배 아래로 내리칠 때 배 밑 발이 가려졌다))
	--  (같은 날 S714e 사용자 "비룡은 내가 팔요청 하기 이전으로 롤백" — 서리 비룡은 S714 전 그대로(날기 여섯 장 = 아래의 else). 골렘은 S714b 스무 장)
	local runN = if LAKE_NEW[m.id] then 24 -- (2026-12-31 S929 윤슬 탈것 상자의 새 디자인 — 장마다 통째로 그린 24장)
		elseif string.find(m.id, "^mount_golem") then 20
		elseif (string.find(m.id, "^mount_wolf") or string.find(m.id, "^mount_boar")) and not WINTER_NEW0[m.id] then 8
		elseif string.find(m.id, "^mount_deer") and not WINTER_NEW0[m.id] then 7
		elseif m.id == "mount_k100_duck" then 10 -- (2026-12-16 S782 보라 오리 — Aether 뒤뚱 걸음 두 걸음이 한 바퀴 = 열 장 전부)
		elseif m.id == "mount_remnant" then 24 -- (2026-12-31 S922 하드 잔재의 탈것 — sprite-gen + Astra가 장마다 그린 한 걸음 24장 · S910은 일곱 장)
		elseif string.find(m.id, "^mount_rb_") then 24 -- (질주 탈것 상자의 여덟 — sprite-gen + Astra가 장마다 그린 스물네 장: 2026-12-30 S919 · S917은 열두 장)
		elseif string.find(m.id, "^mount_top200_griffin") then 24 -- (2026-12-19 S804 Lv.200 달빛 그리폰 금 · 은 · 동 — Aether 날개 치며 달리기 24장 · 은 · 동은 금의 장 그대로)
		else 6
	eq(#c.clips.run.frames, runN, m.id .. (": 달리기 = %d장"):format(runN))
	eq(#c.clips.run_front.frames, runN, m.id .. ": 장마다 등(_front)")
	eq(#m.bob.run, runN, m.id .. ": 장마다 영웅의 높이")
	rv:destroy()
end

-- 겨울 이벤트의 새 탈것(2026-11-28 사용자 "이벤트 펫이나, 탈것 이런거 색깔칠하기만하는게아니라 아예새로운걸 만들어야지"): id는 그대로인데 그림은 전용 시안의 새 탈것
--  (눈썰매 · 배미끄럼 펭귄 · 오로라 가오리 — 늑대 · 멧돼지의 질주가 아니다 · 서리 비룡 · 눈꽃 스노보드) — 어깨 표식이 없고, 시안이 커서 도트 그대로의 크기(이무기와 같다)
local WINTER_NEW = { mount_boar_frost = true, mount_wolf_snow = true, mount_wolf_aurora = true, mount_deer_ice = true, mount_deer_snow = true, mount_xm_sleigh = true } -- (루돌프 썰매 2026-12-02 — 겨울의 새 탈것과 같은 도트 그대로)
-- ⑤ 질주에서 어깨가 서 있는 그림보다 뒤인 늑대 · 멧돼지는 영웅도 뒤로(2026-10-21 사용자 "늑대 탑승위치가 갑자기 앞쪽으로가서 엄청나게 이상함 · 돼지도 같은문제")
for _, m in RIDE.mounts do
	local sum = 0
	for _, v in m.bobx.run do
		sum += v
	end
	local mean = sum / #m.bobx.run
	-- (2026-12-11 S711: 늑대 · 멧돼지의 달리기가 Aether 질주 — 장마다 안장 둘레의 몸통을 서 있는 그림에 맞춰 그려 어깨가 뒤로 가지 않는다 → 영웅도 서 있을 때의 자리(1점 안).
	--  그 전 10-21 Codex 질주는 어깨가 서 있는 그림보다 3~4점 뒤라 영웅도 뒤로(평균 -2 아래)였다. 「영웅이 어깨를 따른다」는 뜻은 같다 — 빌드가 어깨 표식의 자리로 센다)
	expect(math.abs(mean) <= 1, ("%s: 달리는 동안 영웅은 어깨를 따라 서 있을 때의 자리(평균 %.1f점)"):format(m.id, mean))
	-- (2026-12-10 S707: 서기도 Aether 그림 — 어깨 표식이 기본 그림보다 1점 옮겨 그려진 탈것(쇠 멧돼지)은 영웅도 1점까지 따라간다)
	expect(math.abs(m.bobx.idle[1]) <= 1, ("%s: 서 있을 때는 서 있는 그림의 자리(1점 안 — %d)"):format(m.id, m.bobx.idle[1]))
end

-- ⑥ 탈것의 크기 · 빠르기(2026-10-21 사용자 "탈것들의 크기가 좀더 커야하고, 속도도 더 빨라야함")
local G = req("ReplicatedStorage/shared/lune/config/game")
for _, m in RIDE.mounts do
	local size = CHARS.chars[m.id].size
	-- (2026-12-31 S929: 윤슬 탈것 상자의 새 디자인 넷 — 점 그대로 · 서기 · 달리기 24장)
	-- (2026-11-25: the imugi is drawn at its own size 1 - the user: the design as it is, a little smaller; every other mount is drawn larger)
	-- (2026-12-19 S804: Lv.200 달빛 그리폰 금 · 은 · 동도 도트 그대로의 크기 — 91 x 66점으로 서리 비룡만큼 커서 · 사용자가 본 시험 탭 · gif의 크기)
	if LAKE_NEW[m.id] or m.id == "mount_remnant" or WINTER_NEW[m.id] or string.find(m.id, "^mount_top200_griffin") or string.find(m.id, "^mount_sl_") or string.find(m.id, "^mount_rb_") then -- (설날의 둘 — 2026-12-23 S846 · 질주 탈것 상자의 여덟 — 2026-12-30 S917)
		eq(size, 1, m.id .. ": drawn at the dots' own size")
	else
		expect(size ~= nil and size > 1, m.id .. ": 탈것은 원래보다 크게 그린다")
	end
	for _, k in { 3, 4, 5, 6 } do
		stage.scale = k
		local px = k * Real.sizeOn(size)
		expect(math.abs(px - math.floor(px + 0.5)) < 1e-9, ("%s: 배율 %d에서 한 점 %.2f화소 — 정수여야"):format(m.id, k, px))
	end
	stage.scale = 5
end
expect(RIDE.mountSpeed > 1, ("탄 동안 더 빠르다(%.2f배)"):format(RIDE.mountSpeed))
expect(G.RUN * RIDE.mountSpeed < 300, ("탄 동안의 빠르기 %.0f점/초 — 서버의 이동 몫(300점/초) 안"):format(G.RUN * RIDE.mountSpeed))

-- (2026-11-24 night) draw order: one person = one band (mount - hero - mount-back in a row); bands never interleave; the dash afterimages lie under every band.
--  The user: "라이딩 전체가 어떤 그림범위여야하는데 ... 캐릭터가 있는 아주 좁은범위만 가만히있고 대쉬가 이상하게 나오고 다 다른 라이딩탄사람이랑 겹치면 이미지가 엄청 이상하게잘려"
--  (2026-12-04 S613 — "탈것 탔을때 플레이어 있는 부분만 네모나게 잘리고 왜 다른부분이 z인덱스가 다른요소들이 우선이냐고": the Reaper's summons were drawn at hero + 1 and covered
--   the mount except the mount-back strip → the band gained a fourth, bottom level for that person's pets and summons — the whole mount is drawn over them)
do
	local Z = RideView.Z
	local function bandOf(hero: number)
		return { hero - RideView.BACK, hero - 1, hero, hero + 1 } -- (pets · summons = z - BACK · rideView: mount = z - 1 · mount-back = z + 1)
	end
	local bands = { bandOf(Z.me) }
	for k = 1, 30 do
		table.insert(bands, bandOf(RideView.zOther(k)))
	end
	expect(bands[1][1] > Z.ghost, "my pets and summons are drawn above the dash afterimages")
	for i = 1, #bands do
		expect(bands[i][1] < bands[i][2], ("band %d: pets · summons (%d) under the mount (%d)"):format(i, bands[i][1], bands[i][2]))
	end
	for i = 2, #bands do
		expect(bands[i][1] > bands[i - 1][4], ("band %d starts above the whole band before it (bottom %d > mount-back %d)"):format(i, bands[i][1], bands[i - 1][4]))
	end
	eq(RideView.freeBand({}), 1, "the first other player gets band 1")
	eq(RideView.freeBand({ [1] = true, [2] = true, [4] = true }), 3, "a new player takes the lowest free band")
	-- the mount, its back and the pet really use z - 1, z + 1 and z - BACK
	local made = {}
	local SpriteMock = req("Client/lune/sprite")
	local keep = SpriteMock.new
	SpriteMock.new = function(parent, id, z)
		table.insert(made, z)
		return keep(parent, id, z)
	end
	local rv = RideView.new({}, RideView.zOther(2), nil)
	rv:setRide(RIDE.mounts[1].id)
	rv:setPet(RIDE.pets[1].id)
	SpriteMock.new = keep
	eq(made[1], RideView.zOther(2) - 1, "the mount is one level under its rider")
	eq(made[2], RideView.zOther(2) + 1, "the mount's back is one level above its rider")
	eq(made[3], RideView.zOther(2) - RideView.BACK, "the pet is under the mount (before: the mount's own level — a pet made later was drawn over the mount)")
	eq(made[2], RideView.zOther(2) + 1, "the mount's back is one level above its rider")
end
