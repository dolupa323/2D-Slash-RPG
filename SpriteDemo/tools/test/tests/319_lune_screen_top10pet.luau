-- Lv.200 1 ~ 10등의 펫 「아기 달빛 그리폰」을 진짜 게임 전체에서(2026-12-24 S854 사용자: "랭킹 200찍는 1~10등까지 별개로 보상하나더주려고 그리핀 미니미 버전으로 펫만들어서줄거야" → 후보 「1번」)
--  ① 기록의 7번째에 내 캐릭터가 적히면: 펫이 계정에 들어오고 · 「Lv.200 순위 선물」 알림이 뜨고 · 바로 꺼내져 따라다닌다 · 라이딩과 의자는 없다
--  ② 서 있으면 idle · 걸으면 run · 한참 서 있으면 flap(날개 파닥이기)
--     2026-12-25 S858 사용자 "자랑하기, 애교부리기 , 졸기 이런거 넣자 , 따라달릴때 때때로 허접하게 나는모션도": 서 있으면 proud · cute · doze도(졸기는 12초 넘게 서 있은 뒤부터) ·
--     달리는 동안 때때로 fly — 뜨고 나면 멈춰도 내려앉을 때까지 · 서 있을 때는 절대 뜨지 않는다 · 공중(뛰는 중)에서는 시작하지 않는다
--  ③ 1등이면 금 · 은 · 동 그리폰과 왕좌 · 펫을 저마다 알린다(전에는 Lv.200 보상은 받아도 아무 글이 없었다)
--  ④ 그림: 세 동작 · 발이 땅에 붙어 있다(모든 장) · 서 있을 때 머리 끝이 움직이지 않는다 · 주인공보다 작다
local PET = "pet_top200_griffin"
local function game319(rank: number)
	local g = SCREEN_GAME({ seed = 319, who = "riven", levels = { riven = 60 } })
	local list = {}
	for i = 1, rank - 1 do
		list[i] = { key = ("c%d_1"):format(5000 + i), name = "앞사람" .. i, class = "axion", at = i }
	end
	list[rank] = { key = ("c%d_%d"):format(g.rig.player.UserId, g.session().cid), name = "나", class = "riven", at = rank }
	g.storeOf("LuneWorld_v1").data.capThree = list
	local said = {}
	local Guide = g.creq("Client/lune/guide")
	local banner0 = Guide.banner
	Guide.banner = function(head, line, ...)
		table.insert(said, tostring(head) .. " / " .. tostring(line))
		return banner0(head, line, ...)
	end
	local c = g.session().acct.bm -- (시험 계정은 펫 · 탈것을 다 가지고 시작한다 — 비운다)
	c.pets, c.mounts, c.chairs, c.petsOut, c.petOut, c.mount = {}, {}, {}, {}, false, false
	g.World.jump(g.rig.player, "town")
	g.rig.run(66) -- (다른 서버가 적은 기록은 60초 안에 읽는다)
	Guide.banner = banner0
	return g, said
end
local function said(list, text: string): number
	local n = 0
	for _, t in list do
		n += if string.find(t, text, 1, true) then 1 else 0
	end
	return n
end
do
	local g, words = game319(7)
	local c = g.session().acct.bm
	expect(c.pets[PET] == true, "7등: 펫이 계정에 들어왔다")
	eq(said(words, "Lv.200 순위 선물"), 1, "7등: 알림 하나 — " .. table.concat(words, " · "))
	eq(said(words, "아기 달빛 그리폰"), 1, "펫의 이름이 적힌다")
	expect(next(c.mounts) == nil and not (c.chairs and next(c.chairs)), "7등: 라이딩 · 의자는 없다")
	eq(g.creq("ReplicatedStorage/shared/lune/sim/cash").petsOut(c)[1], PET, "바로 꺼내졌다")
	-- ② 동작
	local RideView = g.creq("Client/lune/rideView")
	local CH = g.creq("ReplicatedStorage/shared/lune/data/chars.generated").chars
	local char = CH[PET]
	for _, name in { "idle", "run", "flap", "proud", "cute", "doze", "fly" } do
		expect(char ~= nil and char.clips[name] ~= nil, "동작이 있다: " .. name)
	end
	local rv = setmetatable({}, { __index = RideView })
	local b = { x = 0, ground = true }
	local t = 0
	local function step(dx: number): (string, number)
		t += 1 / 60
		b.x += dx
		return rv:petClip(t, 1 / 60, char, b)
	end
	-- 서 있기 5분: 네 가지가 모두 나오고 · 저마다 첫 장부터 끝 장까지 · 뜨지 않는다 · 졸기는 12초가 지난 뒤
	local seen, firstDoze, last = {}, nil, "idle"
	local ends = {}
	for _ = 1, 60 * 300 do
		local clip, f = step(0)
		if clip ~= last then
			if clip ~= "idle" then
				eq(f, 1, clip .. ": 첫 장부터")
			end
			if last ~= "idle" then
				ends[last] = true
			end
		end
		if clip ~= "idle" then
			seen[clip] = math.max(seen[clip] or 0, f)
		end
		if clip == "doze" then
			firstDoze = firstDoze or t
		end
		last = clip
	end
	for _, name in { "flap", "proud", "cute", "doze" } do
		eq(seen[name], #char.clips[name].frames, "서 있으면 " .. name .. "이 끝 장까지 나온다")
	end
	expect(not seen.run and not seen.fly, "서 있을 때는 달리지도 뜨지도 않는다")
	expect((firstDoze or 0) >= 12, "졸기는 12초 넘게 서 있은 뒤부터 — " .. tostring(firstDoze))
	-- 2초씩 섰다 달리기를 되풀이: 졸지 않는다
	for _ = 1, 60 do
		for i = 1, 60 * 11 do
			expect((step(if i <= 6 then 1.6 else 0)) ~= "doze", "방금 멈췄는데 존다")
		end
	end
	-- 달리기 60초: 거의 run · 가끔 fly(6 ~ 14초 달릴 때마다 — 뜬 동안 2.4초는 세지 않는다)
	rv = setmetatable({}, { __index = RideView })
	local n, flies, prev, prevF = { run = 0, fly = 0 }, 0, "idle", 0
	for i = 1, 60 * 60 do
		local clip, f = step(1.6)
		n[clip] = (n[clip] or 0) + 1
		if clip == "fly" then
			if prev ~= "fly" then
				flies += 1
				eq(f, 1, "날기: 첫 장부터")
			else
				expect(f == prevF or f == prevF + 1, "날기: 장을 건너뛰지 않는다")
			end
		elseif prev == "fly" then
			eq(prevF, #char.clips.fly.frames, "날기: 내려앉을 때까지")
		end
		prev, prevF = clip, f
	end
	expect(flies >= 3 and flies <= 8, "60초 달리면 세 ~ 여덟 번 뜬다 — " .. flies)
	expect(n.run > n.fly * 2 and (n.idle or 0) <= 1, ("달리기가 더 길다(run %d · fly %d)"):format(n.run, n.fly))
	-- 뜬 뒤 바로 멈춰도 끝 장까지 · 그다음은 idle
	repeat
		local clip, f = step(1.6)
	until clip == "fly" and f == 5
	local lastF = 5
	while true do
		local clip, f = step(0)
		if clip ~= "fly" then
			eq(clip, "idle", "내려앉은 뒤 서 있다")
			break
		end
		lastF = f
	end
	eq(lastF, #char.clips.fly.frames, "멈춰도 내려앉을 때까지 이어 그린다")
	-- 공중(뛰는 중)에서는 시작하지 않는다
	b.ground = false
	for _ = 1, 60 * 30 do
		expect((step(1.6)) == "run", "공중에서는 날기를 시작하지 않는다")
	end
	b.ground = true
	-- 나는 도중 펫을 바꾸면: 그 펫에 없는 동작은 그리지 않는다
	repeat
		local clip = step(1.6)
	until clip == "fly"
	expect(CH.pet_chick.clips.fly == nil, "(병아리는 날기가 없다)")
	t += 1 / 60
	expect((rv:petClip(t, 1 / 60, CH.pet_chick, b)) ~= "fly", "바꾼 펫에 없는 동작은 그리지 않는다")
	g.close()
end
do
	local g, words = game319(1)
	local c = g.session().acct.bm
	expect(c.pets[PET] and c.mounts.mount_top200_griffin and c.mounts.mount_top200_griffin_s and c.mounts.mount_top200_griffin_b and c.mounts.mount_top200_griffin_r and c.mounts.mount_top200_griffin_p, "1등: 펫 + 금 · 은 · 동 · 루비 · 사파이어 그리폰")
	eq(said(words, "Lv.200 순위 선물"), 9, "1등: 아홉 가지를 저마다 알린다(그리폰 다섯 · 왕좌 셋 · 펫) — " .. table.concat(words, " · "))
	g.close()
end
-- ④ 그림(장 = { 판, x, y, w, h, 왼쪽, 위 })
do
	local CH = req("ReplicatedStorage/shared/lune/data/chars.generated").chars
	local char = CH[PET]
	for name, clip in char.clips do
		for i, f in clip.frames do
			if name ~= "fly" then
				eq(f[7] + f[5], char.fh, ("%s %d장: 발이 땅에 붙어 있다"):format(name, i))
			end
		end
	end
	local top = char.clips.idle.frames[1][7]
	for i, f in char.clips.idle.frames do
		eq(f[7], top, ("서 있기 %d장: 머리 끝이 그대로다"):format(i))
	end
	local riven = CH.riven.clips.idle.frames[1]
	expect((char.fh - top) * char.size <= riven[5] + 1, ("주인공보다 작다(%.1f · %d)"):format((char.fh - top) * char.size, riven[5]))
	eq(#char.clips.idle.frames, 12, "서 있기 열두 장")
	eq(#char.clips.run.frames, 8, "달리기 여덟 장")
	eq(#char.clips.flap.frames, 30, "파닥이기 서른 장")
	eq(#char.clips.proud.frames, 27, "자랑하기 스물일곱 장")
	eq(#char.clips.cute.frames, 26, "애교부리기 스물여섯 장")
	eq(#char.clips.doze.frames, 34, "졸기 서른네 장")
	-- 날기: 첫 장과 끝 장은 땅 · 가운데는 떠 있다(열 점까지) · 땅 밑으로는 안 간다
	local fly = char.clips.fly.frames
	eq(#fly, 29, "날기 스물아홉 장")
	local up = 0
	for _, f in fly do
		local h = char.fh - (f[7] + f[5])
		expect(h >= 0, "날기: 땅 밑으로 안 간다")
		up = math.max(up, h)
	end
	eq(char.fh - (fly[1][7] + fly[1][5]), 0, "날기: 첫 장은 땅")
	eq(char.fh - (fly[29][7] + fly[29][5]), 0, "날기: 끝 장은 땅")
	expect(up >= 8 and up <= 10, "날기: 여덟 ~ 열 점 뜬다 — " .. up)
end
