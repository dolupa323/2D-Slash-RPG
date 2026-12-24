-- Lv.200 1 ~ 10등의 펫 「아기 달빛 그리폰」을 진짜 게임 전체에서(2026-12-24 S854 사용자: "랭킹 200찍는 1~10등까지 별개로 보상하나더주려고 그리핀 미니미 버전으로 펫만들어서줄거야" → 후보 「1번」)
--  ① 기록의 7번째에 내 캐릭터가 적히면: 펫이 계정에 들어오고 · 「Lv.200 순위 선물」 알림이 뜨고 · 바로 꺼내져 따라다닌다 · 라이딩과 의자는 없다
--  ② 서 있으면 idle · 걸으면 run · 한참 서 있으면 flap(날개 파닥이기)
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
	expect(char ~= nil and char.clips.idle ~= nil and char.clips.run ~= nil and char.clips.flap ~= nil, "세 동작이 있다")
	local rv = setmetatable({}, { __index = RideView })
	local seen = {}
	local b = { x = 0 }
	for i = 1, 60 * 90 do
		seen[(rv:petClip(i / 60, 1 / 60, char, b))] = true
	end
	expect(seen.idle and seen.flap and not seen.run, "서 있으면 idle · 가끔 flap")
	local ran = false
	for i = 1, 60 do
		b.x += 1.2
		ran = ran or (rv:petClip(100 + i / 60, 1 / 60, char, b)) == "run"
	end
	expect(ran, "걸으면 run")
	g.close()
end
do
	local g, words = game319(1)
	local c = g.session().acct.bm
	expect(c.pets[PET] and c.mounts.mount_top200_griffin and c.mounts.mount_top200_griffin_s and c.mounts.mount_top200_griffin_b, "1등: 펫 + 금 · 은 · 동 그리폰")
	eq(said(words, "Lv.200 순위 선물"), 7, "1등: 일곱 가지를 저마다 알린다(그리폰 셋 · 왕좌 셋 · 펫) — " .. table.concat(words, " · "))
	g.close()
end
-- ④ 그림(장 = { 판, x, y, w, h, 왼쪽, 위 })
do
	local CH = req("ReplicatedStorage/shared/lune/data/chars.generated").chars
	local char = CH[PET]
	for name, clip in char.clips do
		for i, f in clip.frames do
			eq(f[7] + f[5], char.fh, ("%s %d장: 발이 땅에 붙어 있다"):format(name, i))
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
end
