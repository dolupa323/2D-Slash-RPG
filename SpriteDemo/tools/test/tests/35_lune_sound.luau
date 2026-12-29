-- 「달의 계승자」 — 소리 설정(배경 음악 · 효과음의 크기 · 모두 끄기).
--  사용자 2026-10-13: "소리조절 있어야합니다."
--  셈(shared/lune/sim/account.luau의 sound · client/lune/music.luau의 크기)과 창(client/lune/ui/soundWindow.luau)을 화면 없이 돌려 본다.
--  서버에 저장되고 다시 들어와도 남는지는 34_lune_keys_persist.luau의 끝이 본다.
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local L = req("ReplicatedStorage/shared/lune/ui/layout")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local S = L.SOUND

local function same(a, b): boolean
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- ---- 1) 치수: 창의 목록에 있다 · 줄이 창의 폭에 든다 ----
local listed = false
for _, w in UI.windows do
	listed = listed or (w.id == "sound" and w.key == false)
end
expect(listed, "소리 설정 창이 창의 목록에 있다(여는 키는 없다 — 메뉴에서 연다)")
eq(#S.rows, 2, "줄은 둘(배경 음악 · 효과음)")
eq(S.rows[1][1], "music", "첫 줄은 배경 음악")
eq(S.rows[2][1], "sfx", "둘째 줄은 효과음")
expect(S.steps == 10 and S.start >= 1 and S.start <= S.steps, "열 칸 · 처음 크기는 그 안")
expect(S.btn >= 22 and S.seg + S.gap >= 12, "손가락으로도 누를 만한 크기(단추 22 · 칸 12 이상)")

-- ---- 2) 계정의 소리 설정 ----
local acct = Account.new()
expect(same(acct.sound, { music = S.start, sfx = S.start, on = true, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" }), "새 계정은 처음 크기 · 모두 켬 · 화면도 모두 켜짐")
-- 화면(2026-10-18 — fx · nums): 받으면 언제나 실린다(없으면 켜짐)
expect(Account.setSound(acct, { music = 3, sfx = 0, on = false }) == true and same(acct.sound, { music = 3, sfx = 0, on = false, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" }), "설정을 받는다(화면은 없으면 켜짐)")
expect(Account.setSound(acct, { music = 3, sfx = 0, on = false, fx = false, nums = true }) == true and acct.sound.fx == false and acct.sound.nums == true, "화면 설정도 받는다")
expect(Account.setSound(acct, { music = 3, sfx = 0, on = false, fx = true, nums = true, myNums = false }) == true and acct.sound.myNums == false, "내 피해 숫자 끄기도 받는다(2026-10-30)")
expect(Account.setSound(acct, { music = 3, sfx = 0, on = false, myNums = "no" }) == false and acct.sound.myNums == false, "내 피해 숫자가 참거짓이 아니면 받지 않는다")
local given = { music = 5, sfx = 5, on = true, extra = "x" }
expect(Account.setSound(acct, given) and acct.sound ~= given and acct.sound.extra == nil, "받은 표를 그대로 쥐지 않는다(다른 것이 딸려 오지 않는다)")
for _, bad in { "x", 3, { music = 5 }, { music = 5, sfx = 5, on = "true" }, { music = S.steps + 1, sfx = 0, on = true }, { music = 0, sfx = -1, on = true }, { music = 2.5, sfx = 1, on = true }, { music = 5, sfx = 5, on = true, fx = "no" }, { music = 5, sfx = 5, on = true, nums = 0 } } do
	expect(Account.setSound(acct, bad) == false and same(acct.sound, { music = 5, sfx = 5, on = true, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" }), "말이 안 되는 설정은 받지 않는다")
end
-- 언어(2026-10-27 영문): 자동 · 한국어 · English만 받는다
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true, lang = "en" }) == true and acct.sound.lang == "en", "언어 English를 받는다")
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true, lang = "jp" }) == false and acct.sound.lang == "en", "모르는 언어는 받지 않는다")
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true }) == true and acct.sound.lang == "auto", "언어가 없으면 자동")
-- 폰 단추 배치(2026-10-28 사용자 "모바일 ui … 이전 구조가 더 익숙한 사람들은 전버전으로도 쓸수있게 설정창에서 바꿀수있게"): "new" · "old" · 없으면 "new" · 모르는 값은 받지 않는다
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true, touch = "old" }) == true and acct.sound.touch == "old", "예전 배치를 받는다")
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true, touch = "upside" }) == false and acct.sound.touch == "old", "모르는 배치는 받지 않는다") -- (left는 2026-11-14부터 왼손 배치)
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true, touch = "left" }) == true and acct.sound.touch == "left", "왼손 배치를 받는다(2026-11-14)")
expect(Account.setSound(acct, { music = 5, sfx = 5, on = true }) == true and acct.sound.touch == "new", "배치가 없으면 새 배치")
local back = Account.unpack(Account.pack(acct))
expect(back ~= nil and same(back.sound, acct.sound), "싸고 풀어도 그대로다")
local raw = Account.pack(acct)
raw.sound = nil
expect(same(Account.unpack(raw).sound, { music = S.start, sfx = S.start, on = true, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" }), "설정이 없던 저장은 처음 크기")
raw.sound = { music = 99, sfx = 1, on = true }
expect(same(Account.unpack(raw).sound, { music = S.start, sfx = S.start, on = true, fx = true, nums = true, myNums = true, lang = "auto", touch = "new" }), "망가진 설정도 처음 크기")
expect(same(Account.view(acct).sound, acct.sound), "캐릭터 고르기 화면이 받는 것에 소리 설정이 있다")

-- ---- 3) 크기의 셈(client/lune/music.luau) ----
SERVICE("RunService", { Heartbeat = { Connect = function() end } })
local Music = req("Client/lune/music")
eq(Music.MAX, S.steps, "칸 수")
expect(Music.on and Music.level.music == S.start and Music.level.sfx == S.start, "처음에는 모두 켬 · 처음 크기")
eq(Music.gain("music"), S.start / S.steps, "처음 크기의 배경 음악")
expect(Music.setLevel("music", 7) == true and Music.level.music == 7 and math.abs(Music.gain("music") - 0.7) < 1e-9, "배경 음악을 7칸으로 = 70%")
eq(Music.gain("sfx"), S.start / S.steps, "효과음은 그대로다(따로 다룬다)")
expect(Music.setLevel("sfx", 0) == true and Music.gain("sfx") == 0, "효과음을 0칸으로 = 나지 않는다")
expect(Music.sfx("coin") == false, "효과음이 0이면 효과음을 내지 않는다")
for _, bad in { -1, S.steps + 1, 2.5, 0 / 0 } do
	expect(Music.setLevel("music", bad) == false and Music.level.music == 7, "범위 밖의 크기는 받지 않는다")
end
expect(Music.setLevel("music", "3" :: any) == false and Music.setLevel("music", nil :: any) == false and Music.setLevel("voice", 3) == false, "숫자가 아닌 것 · 없는 갈래는 받지 않는다")
expect(Music.setLevel("music", 7) == false, "같은 값이면 바뀌지 않았다고 알린다(저장하지 않게)")
expect(Music.toggle() == false and Music.gain("music") == 0 and Music.gain("sfx") == 0, "모두 끄면 둘 다 0")
eq(Music.level.music, 7, "모두 꺼도 맞춰 둔 크기는 남는다")
expect(Music.toggle() == true and math.abs(Music.gain("music") - 0.7) < 1e-9, "다시 켜면 그 크기로")
expect(same(Music.export(), { music = 7, sfx = 0, on = true }), "저장할 꼴")
Music.import({ music = 2, sfx = 9, on = false })
expect(same(Music.export(), { music = 2, sfx = 9, on = false }), "저장된 것을 얹는다")
Music.import(nil)
Music.import({ music = 4 })
expect(same(Music.export(), { music = 4, sfx = 9, on = true }), "모자란 것은 있는 것만 얹는다(없는 on은 켬)")
expect(Account.cleanSound(Music.export()) ~= nil, "화면이 보내는 꼴을 계정이 받는다")

-- ---- 3b) 어느 소리를 내는가(2026-10-14) ----
--  사용자: "플레이어랑 몬스터 때릴 때 나는 소리랑 맞을때 나는 소리 전부 빼겠습니다. 대쉬 소리 빼겠습니다." · "모든 브금 디폴트 소리 줄이세요"
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	-- 게임이 내는 효과음 · 트는 징글은 모두 자료에 있고 올린 번호가 있다(없으면 그 자리는 조용하다)
	for _, k in { "coin", "pick", "gameover", "success", "secret2", "secret3", "secret4" } do
		local d = MUSIC.sfx[k]
		expect(d ~= nil and d.id ~= "" and d.volume > 0 and d.volume <= 1 and d.gap > 0, "효과음 " .. k)
	end
	-- 데미지 소리(사용자: "출력되는 데미지는 이소리를 아주 짧게 재생합니다. 한 틱당 한번재생"): 타마다 · 마리마다 한 번씩 — 같은 순간에 여럿이 떠도 하나도 거르지 않는다(틈 0)
	local dmg = MUSIC.sfx.damage
	expect(dmg ~= nil and dmg.id == "rbxassetid://140612589056574" and dmg.gap == 0, "데미지 소리: 사용자의 Sound 「DOD Punch 4」 · 틈 0")
	-- "이 음성파일의 절반 만 재생합니다"(0.3425초) → "데미지 소리 출력 더짧게, 소리 줄이고" → 0.2초 · 크기 0.3(Sound의 0.5에서)
	expect(dmg.upto ~= nil and dmg.upto < 0.3425 and dmg.volume < 0.5, "데미지 소리는 절반보다 짧게 · 0.5보다 작게")
	-- 싸움의 소리(때릴 때 · 맞을 때 · 쓰러뜨림 · 대쉬)는 없다 — 자료에도, 화면 코드에도(Music.hit · Music.swing이 없다)
	for _, k in { "slash", "whoosh", "whoosh2", "hit1", "hit2", "hit3", "hitBig", "kill", "hurt", "dash", "jump" } do
		eq(MUSIC.sfx[k], nil, "효과음 " .. k .. "는 없다")
	end
	expect(Music.hit == nil and Music.swing == nil, "때리는 소리를 내는 함수가 없다")
	for _, k in { "victory", "jobup" } do
		expect(MUSIC.jingles[k] ~= nil and MUSIC.jingles[k].id ~= "", "징글 " .. k)
	end
	for _, k in { "complete", "death", "strange" } do
		eq(MUSIC.jingles[k], nil, "징글 " .. k .. "는 없다(퀘스트 완료 · 사망 · 숨은 방은 효과음만)")
	end
	eq(MUSIC.tracks.boss, nil, "보스의 곡은 하나(lair) — 망루의 부관 · 정찰대장이 같은 방")
	eq(MUSIC.scene.dream, "dream", "튜토리얼 꿈은 제 곡")
	-- 배경 음악의 크기: 2026-10-14 "줄이세요" → "여기서 다시 절반으로"(field_a 1.03 → 0.26) → 2026-10-28 "데미지에비해 나머지소리가 너무작아 다른 마을배경음들도 마찬가지":
	--  이제 곡마다 잰 크기를 같은 목표(데미지보다 9dB 작게)로 맞춘다 — 조용한 곡(field_a −35dB)은 크게 · 큰 곡(field_b · dark −16dB)은 작게. 그 어느 것도 1을 넘지 않는다
	--  2026-10-29 "다른 효과음에 비해 브금이 거의안들려" → 목표를 효과음보다 1dB 작게(−32dB): 아주 조용한 곡(field_a −35dB)은 1을 넘는다 — 로블록스의 Sound.Volume은 10까지 받는다(공방 volOf는 4에서 막는다)
	--  (2026-12-04: 옛 팩 곡 field_a · field_b를 Aether 곡으로 바꿔 둘의 크기가 비슷해졌다 — 「조용한 곡일수록 크게」는 가장 조용한 곡과 가장 큰 곡으로 본다)
	do
		local lo, hi = nil, nil
		for _, t in MUSIC.tracks do
			lo = if lo == nil or t.volume < lo then t.volume else lo
			hi = if hi == nil or t.volume > hi then t.volume else hi
		end
		expect(lo ~= nil and hi ~= nil and hi > lo and hi <= 4, "배경 음악은 곡마다 잰 크기로 맞춘다(곡마다 배수가 다르다)")
	end
	for k, t in MUSIC.tracks do
		expect(t.volume > 0 and t.volume <= 4, "배경 음악의 크기 " .. k)
	end
	-- (2026-12-04: 마을 곡을 Aether 곡으로 바꿨다 — 파일이 −27.6dB → −11.6dB로 커서 배수는 0.603 → 0.095. 들리는 크기는 같은 목표(효과음보다 1dB 작게) — 「배수 > 0.5」는 옛 파일의 것)
	expect(MUSIC.tracks.town.volume > 0.05 and MUSIC.tracks.town.id ~= "", "마을 곡이 있고 크기 배수가 있다(들리는 크기는 다른 곡과 같은 목표)")
	for k, t in MUSIC.sfx do
		expect(t.volume > 0 and t.volume <= 1, "효과음의 크기 " .. k)
	end
	expect(math.abs(MUSIC.sfx.damage.volume - 0.05) < 0.005, "데미지 소리는 사용자가 맞춘 크기 그대로(기준)")
	-- 보스의 소리(2026-10-28 밤 — Sonniss GDC 2024에서 고른 셋을 사용자가 듣고 "다좋아 다 적용해봐"): 여덟 자리마다 셋 · 모두 올린 번호가 있다
	for _, k in { "boss_swing", "boss_slam", "boss_shot", "boss_boom", "boss_roar", "boss_down", "boss_glass", "boss_smoke" } do
		local d = MUSIC.sfx[k]
		expect(d and d.vars and #d.vars == 3, "보스의 소리 " .. k .. ": 셋을 돌려 낸다")
		for i, v in (d and d.vars) or {} do
			expect(string.match(v.id, "^rbxassetid://%d+$") ~= nil and v.volume > 0 and v.volume <= 1, ("보스의 소리 %s의 %d번: 올린 번호 · 크기"):format(k, i))
		end
	end
end

-- ---- 3c) 사용자가 가져온 소리 30개(2026-11-24 — "C:\YJS\Roblox\sprite-gen\SpriteDemo\assets\lune\sound 여기에 소리 가져왔어 이거 적용해") ----
--  배경 음악 20곡(지역마다 제 곡 · 보스 다섯 · 던전 · 길드 하우스 · 달빛 상점) + 캐릭터 동작 10(점프 · 착지 · 아래 점프 · 되살아남 · 체력 낮음 · 직업마다의 대쉬)
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	local BGM = { "bgm_city", "bgm_r2", "bgm_r2_dark", "bgm_sea", "bgm_r3_lava", "bgm_r4_in", "bgm_r5", "bgm_r5_town", "bgm_r6", "bgm_r6_town", "bgm_r7", "bgm_r7_town",
		"bgm_dungeon", "bgm_guild", "bgm_shop", "bgm_boss_sluice", "bgm_boss_bell", "bgm_boss_olddragon", "bgm_boss_firstdragon", "bgm_boss_lava" }
	eq(#BGM, 20, "곡 스물")
	for _, k in BGM do
		local t = MUSIC.tracks[k]
		expect(t ~= nil and string.match(t.id, "^rbxassetid://%d+$") ~= nil and t.volume > 0 and t.volume <= 1, "가져온 곡 " .. k .. ": 올린 번호 · 크기")
	end
	local ACT = { "act_jump", "act_land", "act_downjump", "act_revive", "act_lowhp", "act_dash_axion", "act_dash_riven", "act_dash_reaper", "act_dash_mooni", "act_dash_salamander" }
	for _, k in ACT do
		local d = MUSIC.sfx[k]
		expect(d ~= nil and string.match(d.id, "^rbxassetid://%d+$") ~= nil and d.volume > 0 and d.volume <= 1 and d.gap > 0, "가져온 소리 " .. k .. ": 올린 번호 · 크기 · 틈")
		expect(d ~= nil and d.upto ~= nil and d.upto > 0.2 and d.upto <= 2, "소리 " .. k .. ": 조용한 꼬리는 틀지 않는다(upto)")
	end
	expect(MUSIC.sfx.act_dash_salamander.from ~= nil and MUSIC.sfx.act_dash_salamander.from > 0.2, "불꽃 대쉬: 앞의 조용한 곳을 건너뛴다(from)")
	expect(MUSIC.sfx.act_lowhp.gap >= 1, "심장 소리의 박자(틈 1초 넘게)")
	-- 직업 다섯의 대쉬 소리가 다 있다
	local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
	-- (숨김 직업 — 궁수 — 도 다른 직업과 똑같이 제 대쉬 소리가 있다: 2026-12-23 S845 사용자 "당연히만들어야지 신캐릭터가 게임 진행하는데 다똑같이가능해야하는거아")
	for id in CLASSES.classes do
		local d = MUSIC.sfx["act_dash_" .. id]
		expect(d ~= nil and string.match(d.id, "^rbxassetid://%d+$") ~= nil and d.volume > 0 and d.volume <= 1 and d.gap > 0, "대쉬 소리 " .. id .. ": 올린 번호 · 크기 · 틈")
	end
	eq((Music.sfx("act_dash_nobody")), false, "없는 소리는 조용히 넘어간다(오류 없이)")
	-- 장면마다의 곡: 지역마다 제 곡 · 아직 오지 않은 곡의 자리는 전과 같다 · 1지역은 그대로
	local want = {
		ct = "bgm_city", ct_inn = "bgm_city", port = "bgm_city", air_out = "bgm_city", ct_guild = "bgm_guild",
		dg1 = "bgm_dungeon", dg2 = "bgm_dungeon", rf1 = "bgm_dungeon",
		r2a1 = "bgm_r2", r2b1 = "bgm_r2_dark", r2c1 = "bgm_r2_dark", r2c3 = "bgm_r2_dark", r2af = "town",
		-- (2026-12-04 Aether의 새 곡: 화롯골의 굴 · 광산 = bgm_r3 · 만월성의 바깥 = bgm_r4 · 바닷속 = bgm_seabed — 그 앞: 굴 곡 · 옛 망루 곡 · 굴 곡)
		r3b1 = "bgm_r3_lava", r3c1 = "bgm_r3_lava", r3d1 = "bgm_r3_lava", r3a1 = "bgm_r3", r3a3 = "bgm_r3",
		r4c2 = "bgm_r4_in", r4d1 = "bgm_r4_in", r4b3 = "bgm_r4_in", r4a1 = "bgm_r4", r4b1 = "bgm_r4",
		sea1 = "bgm_sea", seat = "bgm_sea", ship_out = "bgm_sea", sea3 = "bgm_seabed", sea6 = "bgm_seabed",
		-- 8 · 9지역(그 앞: 초승달 마을 곡 · 달그림자 사냥터 곡) · 길드 보스의 방(그 앞: 초승달 마을 곡) · 탈것의 갑판(가는 곳의 곡)
		r8t = "bgm_r8_town", r8a1 = "bgm_r8", r8_fame = "bgm_r8_town", r9t = "bgm_r9_town", r9a1 = "bgm_r9", r9_fame = "bgm_r9_town", in_gboss = "bgm_boss_guild",
		sand_south = "bgm_r9", whale_out = "bgm_r5", canal_out = "bgm_r6",
		r5a1 = "bgm_r5", r5t = "bgm_r5_town", r6a1 = "bgm_r6", r6t = "bgm_r6_town", r7a1 = "bgm_r7", r7t = "bgm_r7_town",
		town = "town", r1a1 = "field_a", r1b1 = "field_b", r1c1 = "field_c", in_cellar = "dark", dream = "dream", r1c4 = "lair", r2b5 = "lair", r3d5 = "lair",
	}
	for key, track in want do
		eq(MUSIC.scene[key], track, "장면 " .. key .. "의 곡")
	end
	for key, track in MUSIC.scene do
		expect(MUSIC.tracks[track] ~= nil and MUSIC.tracks[track].id ~= "", ("장면 %s의 곡 %s이 있고 올린 번호가 있다"):format(key, tostring(track)))
	end
	-- 보스와 싸우는 동안의 곡(용암 거인 — 공개된 보스)
	local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
	local lava = 0
	for _, m in COMBAT.mobs do
		if m.story and m.story.music == "bgm_boss_lava" then
			lava += 1
		end
	end
	expect(lava >= 1, "용암 거인의 싸움 곡 = bgm_boss_lava")
	-- 2026-12-04: 다른 보스의 곡을 빌려 쓰던 넷이 제 곡을 갖는다(Aether)
	local own = {}
	for _, m in COMBAT.mobs do
		if m.story and m.story.music then
			own[m.story.music] = (own[m.story.music] or 0) + 1
		end
	end
	for _, k in { "bgm_boss_claw", "bgm_boss_tail", "bgm_boss_whale", "bgm_boss_colossus" } do
		expect((own[k] or 0) >= 1 and MUSIC.tracks[k] ~= nil and MUSIC.tracks[k].id ~= "", "보스의 제 싸움 곡 " .. k)
	end
	-- 뛰고 내려서는 소리의 셈(Music.moveSound — 화면을 모른다)
	local function mv(wg, wy, wa, ng, ny, na, jump, drop, takeoff)
		return Music.moveSound({ ground = wg, y = wy, air = wa }, { ground = ng, y = ny, air = na }, jump, drop, takeoff)
	end
	local key, takeoff = mv(true, 100, 0, false, 96, 0, true, false, nil)
	expect(key == nil and takeoff == 100, "땅에서 뛰어도 소리는 없다(사용자 2026-11-24 「점프 소리는 빼자 거슬린다」) · 떠난 자리는 적는다")
	key, takeoff = mv(true, 100, 0, false, 102, 0, true, true, nil)
	expect(key == "act_downjump" and takeoff == 100, "얇은 발판에서 ↓ + 점프 = 아래 점프 소리")
	key, takeoff = mv(true, 100, 0, false, 101, 0, false, false, nil)
	expect(key == nil and takeoff == 100, "걸어서 떨어지면 소리는 없고 떠난 자리만 적는다")
	key, takeoff = mv(false, 80, 0, false, 78, 1, true, false, 100)
	expect(key == nil and takeoff == 100, "공중에서 한 번 더 굴러도 소리는 없다")
	key, takeoff = mv(false, 99, 0, true, 100, 0, false, false, 100)
	expect(key == nil and takeoff == nil, "제자리 점프의 착지에는 소리가 없다")
	key, takeoff = mv(false, 119, 0, true, 100 + Music.LAND_DROP + 1, 0, false, false, 100)
	expect(key == "act_land" and takeoff == nil, "떠난 자리보다 20점 넘게 낮은 곳을 디디면 착지 소리")
	key, takeoff = mv(false, 61, 0, true, 60, 0, false, false, 100)
	expect(key == nil and takeoff == nil, "더 높은 발판에 올라서면 소리가 없다")
	key, takeoff = mv(true, 100, 0, true, 100, 0, true, false, nil)
	expect(key == nil and takeoff == nil, "땅에 그대로 있으면 아무 소리도 없다")
	-- 체력 낮음: 25% 아래이고 살아 있을 때만(효과음이 0칸 · 쓰러짐 · 높은 체력 · 이상한 값이면 내지 않는다)
	eq(Music.LOW_HP, 0.25, "체력 낮음의 문턱 25%")
	expect(Music.lowHp(100, 100, false) == false and Music.lowHp(26, 100, false) == false, "체력이 25%보다 많으면 심장 소리가 없다")
	expect(Music.lowHp(10, 100, true) == false and Music.lowHp(0, 100, false) == false, "쓰러졌으면 없다")
	expect(Music.lowHp(nil, 100, false) == false and Music.lowHp(10, 0, false) == false, "이상한 값이면 없다")
	local sfxWas = Music.level.sfx
	Music.setLevel("sfx", 0)
	expect(Music.lowHp(10, 100, false) == false, "효과음이 0칸이면 없다")
	Music.setLevel("sfx", sfxWas)
end

-- ---- 4) 소리 설정 창을 화면 없이 지어 본다 ----
do
	local refreshed = 0
	MOCK("Client/modules/ui/pixelText", { RefreshAll = function() refreshed += 1 end }) -- 언어가 바뀌면 그려 둔 글을 다시 그린다(viewOpts.applyLang)
	local made = {}
	local function frame(name: string?)
		return { Name = name or "Frame", Visible = true }
	end
	local any = setmetatable({}, { __index = function(_, k) return "color:" .. tostring(k) end })
	MOCK("Client/lune/ui/ui", {
		COLOR = any,
		M = L.M,
		group = function(parent, x, y, w, h, name)
			local f = frame(name)
			f.kind, f.parent, f.x, f.y, f.w, f.h = "group", parent, x, y, w, h
			table.insert(made, f)
			return f
		end,
		box = function(parent, x, y, w, h, color)
			local f = frame("Box")
			f.kind, f.parent, f.x, f.y, f.w, f.h, f.BackgroundColor3 = "box", parent, x, y, w, h, color
			table.insert(made, f)
			return f
		end,
		hit = function(parent)
			local h = { Activated = {} }
			function h.Activated:Connect(fn) parent.click = fn end
			return h
		end,
		text = function(parent, text, x, y, width, opts)
			local font = if opts and opts.font then opts.font else "small"
			local item = { kind = "text", parent = parent, value = text, x = x, y = y, w = width, h = if font == "body" then L.M.body else L.M.small, font = font, align = if opts and opts.align then opts.align else "left" }
			function item.set(_, v) item.value = v end
			function item.color(_, c) item.tint = c end
			table.insert(made, item)
			return item
		end,
		button = function(parent, text, x, y, w, onClick, opts)
			local item = { kind = "button", parent = parent, value = text, x = x, y = y, w = w, h = if opts and opts.h then opts.h else L.M.button, font = if opts and opts.font then opts.font elseif opts and opts.h and opts.h < L.M.button then "small" else "body", click = onClick, frame = frame("Button"), enabled = true, main = false }
			function item.setEnabled(_, on) item.enabled = on end
			function item.setText(_, v) item.value = v end
			function item.setMain(_, on) item.main = on end
			table.insert(made, item)
			return item
		end,
	})
	local SoundWindow = req("Client/lune/ui/soundWindow")
	local w, h = SoundWindow.size()
	do -- 폰(격자 432): 창은 화면에 들어가고 넘치는 줄은 밀어서 본다(2026-12-29 S906 — 「피해 숫자 모양」 줄이 늘었다) · PC(540)에서는 밀지 않고 다 보인다
		local Stage = req("Client/lune/stage")
		local was = Stage.uiH
		Stage.uiH = 432
		local pw, ph = SoundWindow.size()
		expect(pw + 36 <= 768 and ph + 64 <= 432, "소리 설정 창이 스마트폰의 화면 틀(768x432)에 들어간다")
		expect(SoundWindow.full() - ph <= 44, "폰에서 미는 것은 두 줄 안쪽")
		Stage.uiH = 540
		local _, full = SoundWindow.size()
		eq(full, SoundWindow.full(), "PC에서는 한 번에 다 보인다")
		Stage.uiH = was
	end
	Music.import({ music = 7, sfx = 3, on = true })
	local saved = 0
	local body = frame("Body")
	local view = SoundWindow.build(body, { saveSound = function() saved += 1 end }, w, h)

	local function of(kind: string, value: string?)
		local out = {}
		for _, e in made do
			if e.kind == kind and e.parent == body and (value == nil or e.value == value) then
				table.insert(out, e)
			end
		end
		table.sort(out, function(a, b) return if a.y ~= b.y then a.y < b.y else a.x < b.x end)
		return out
	end
	local minus, plus = of("button", "-"), of("button", "+")
	eq(#minus, 2, "「−」 단추 둘")
	eq(#plus, 2, "「+」 단추 둘")
	local segs = {} -- [줄] = 칸들(왼쪽부터)
	for _, e in of("box") do
		local row = e.y // S.row + 1
		segs[row] = segs[row] or {}
		table.insert(segs[row], e)
	end
	eq(#segs[1], S.steps, "배경 음악의 칸 열 개")
	eq(#segs[2], S.steps, "효과음의 칸 열 개")
	local hits = of("group")
	eq(#hits, S.steps * 2, "칸마다 누르는 자리")
	local function filled(row: number): number
		local n = 0
		for _, e in segs[row] do
			if e.BackgroundColor3 == any.accent or e.BackgroundColor3 == any.off then
				n += 1
			end
		end
		return n
	end
	local function pctOf(row: number): string
		local list = {}
		for _, e in of("text") do
			if e.align == "right" and e.y // S.row + 1 == row and e.y < #S.rows * S.row then
				table.insert(list, e)
			end
		end
		return list[1].value
	end
	eq(filled(1), 7, "배경 음악 7칸이 차 있다")
	eq(filled(2), 3, "효과음 3칸이 차 있다")
	eq(pctOf(1), "70%", "배경 음악 70%")
	eq(pctOf(2), "30%", "효과음 30%")

	-- 겹치지 않고 창 안이다: 글(실제 폭) · 단추 · 칸
	local shown = {}
	for _, e in made do
		if e.parent == body and e.kind ~= "group" and not (e.kind == "text" and e.value == "") then
			local x0, x1 = e.x, e.x + e.w
			if e.kind == "text" then
				local tw = pixelText.Measure(e.value, e.font)
				expect(tw <= e.w, ("글이 제 칸에 든다 「%s」(%d / %d)"):format(e.value, tw, e.w))
				x0, x1 = if e.align == "right" then e.x + e.w - tw else e.x, if e.align == "right" then e.x + e.w else e.x + tw
			elseif e.kind == "button" then
				expect(pixelText.Measure(e.value, e.font) <= e.w - 6, "단추의 글 " .. e.value)
			end
			table.insert(shown, { x0 = x0, x1 = x1, y0 = e.y, y1 = e.y + e.h, name = tostring(e.value or e.Name) })
		end
	end
	for i, a in shown do
		expect(a.x0 >= 0 and a.x1 <= w and a.y0 >= 0 and a.y1 <= h, ("창 안이다 %s(%d~%d, %d~%d / %dx%d)"):format(a.name, a.x0, a.x1, a.y0, a.y1, w, h))
		for j = i + 1, #shown do
			local b = shown[j]
			expect(a.x1 <= b.x0 or b.x1 <= a.x0 or a.y1 <= b.y0 or b.y1 <= a.y0, ("겹친다: %s(%d~%d, %d~%d) · %s(%d~%d, %d~%d)"):format(a.name, a.x0, a.x1, a.y0, a.y1, b.name, b.x0, b.x1, b.y0, b.y1))
		end
	end
	-- 가장 넓은 글(100% · 꺼 둠)도 제 칸에 든다
	expect(pixelText.Measure("100%", "small") <= S.pctW and pixelText.Measure(S.off, "small") <= S.pctW, "% 글이 제 칸에 든다")
	for _, m in S.mute do
		expect(pixelText.Measure(m, "body") <= S.muteW - 6, "「모두 끄기 / 켜기」의 글")
	end

	-- 누른다: + · − · 칸 · 모두 끄기
	plus[1].click()
	expect(Music.level.music == 8 and saved == 1 and filled(1) == 8 and pctOf(1) == "80%", "「+」 = 한 칸 크게 · 저장한다")
	minus[2].click()
	expect(Music.level.sfx == 2 and saved == 2 and filled(2) == 2, "「−」 = 한 칸 작게")
	hits[5].click() -- 배경 음악의 다섯째 칸
	expect(Music.level.music == 5 and saved == 3 and filled(1) == 5 and pctOf(1) == "50%", "칸을 누르면 그 칸까지")
	hits[5].click()
	eq(saved, 3, "같은 칸을 다시 눌러도 다시 저장하지 않는다")
	hits[S.steps + S.steps].click() -- 효과음의 마지막 칸
	expect(Music.level.sfx == S.steps and plus[2].enabled == false and minus[2].enabled == true, "끝까지 올리면 「+」가 꺼진다")
	plus[2].click()
	eq(Music.level.sfx, S.steps, "끝에서 더 올라가지 않는다")
	for _ = 1, S.steps + 2 do
		minus[1].click()
	end
	expect(Music.level.music == 0 and minus[1].enabled == false and filled(1) == 0 and pctOf(1) == "0%", "0까지 내리면 「−」가 꺼진다 · 그 아래로 가지 않는다")
	local mute = of("button", S.mute[1])
	eq(#mute, 1, "「모두 끄기」 단추")
	local before = saved
	mute[1].click()
	expect(Music.on == false and saved == before + 1 and mute[1].value == S.mute[2] and mute[1].main == true, "모두 끄면 단추가 「모두 켜기」(민트)로 바뀌고 저장한다")
	expect(pctOf(2) == S.off and filled(2) == S.steps and segs[2][1].BackgroundColor3 == any.off, "꺼 둔 동안은 % 대신 「꺼 둠」 · 칸은 흐리게(맞춰 둔 크기는 보인다)")
	mute[1].click()
	expect(Music.on == true and mute[1].value == S.mute[1] and pctOf(2) == "100%" and segs[2][1].BackgroundColor3 == any.accent, "다시 켜면 그대로 돌아온다")
	view.refresh()
	-- 화면(2026-10-18): 다른 사람의 스킬 효과 · 피해 숫자 — 켜짐 / 꺼짐 단추가 둘, 누르면 바뀌고 저장한다
	local ViewOpts = req("Client/lune/viewOpts")
	local V = S.view
	local toggles = of("button", V.on)
	eq(#toggles, 6, "화면의 단추 여섯(처음은 켜짐 — 둘째 = 다른 사람의 피해 숫자 · 셋째 = 내 피해 숫자 · 넷째 = 빛 효과(PC는 처음에 켬 — 2026-12-29 S890) · 다섯째 · 여섯째 = 이름표의 칭호 · 길드)")
	toggles[3].click()
	expect(ViewOpts.myNums == false and toggles[3].value == V.off, "「내 피해 숫자」를 누르면 꺼짐")
	expect(ViewOpts.into(Music.export()).myNums == false, "저장하는 표에 실린다")
	toggles[3].click()
	expect(ViewOpts.myNums == true, "다시 누르면 켜짐")
	local saved0 = saved
	toggles[1].click()
	expect(ViewOpts.fx == false and saved == saved0 + 1 and toggles[1].value == V.off and toggles[1].main == false, "누르면 꺼짐 · 저장한다")
	local packed = ViewOpts.into(Music.export())
	expect(packed.fx == false and packed.nums == true and Account.setSound(Account.new(), packed), "저장하는 표에 화면 설정이 실리고 서버가 받는다")
	toggles[1].click()
	expect(ViewOpts.fx == true and toggles[1].value == V.on, "다시 누르면 켜짐")
	ViewOpts.import({ music = 1, sfx = 1, on = true, nums = false })
	expect(ViewOpts.fx == true and ViewOpts.nums == false, "저장된 것을 얹는다(없는 값은 켜짐)")
	expect(ViewOpts.myNums == true, "내 피해 숫자도 없으면 켜짐")
	ViewOpts.import({ music = 1, sfx = 1, on = true, myNums = false })
	expect(ViewOpts.myNums == false and ViewOpts.toggle("myNums") and ViewOpts.myNums == true, "내 피해 숫자를 얹고 · 켜고 끈다")
	ViewOpts.import({ music = 1, sfx = 1, on = true })
	-- 폰 단추 배치(2026-10-28): 「새 배치」 · 「예전 배치」 — 처음은 새 배치 · 누르면 바뀌고 저장 · 저장하는 표에 실린다 · 제목과 한 줄(창이 폰에 들어간다)
	view.refresh()
	local P = S.touch
	local newB, oldB = of("button", P.choices[1][2])[1], of("button", P.choices[2][2])[1]
	expect(newB ~= nil and oldB ~= nil and newB.main == true and oldB.main == false and ViewOpts.touch == "new", "폰 단추 배치: 처음은 새 배치")
	expect(newB.y == oldB.y and of("text", P.head)[1] ~= nil and math.abs(of("text", P.head)[1].y - newB.y) <= 8, "제목과 단추가 한 줄")
	local s0 = saved
	oldB.click()
	expect(ViewOpts.touch == "old" and saved == s0 + 1 and oldB.main == true and newB.main == false, "「예전 배치」를 누르면 바뀌고 저장한다")
	local packed2 = ViewOpts.into(Music.export())
	expect(packed2.touch == "old" and Account.setSound(Account.new(), packed2), "저장하는 표에 폰 단추 배치가 실리고 서버가 받는다")
	ViewOpts.import({ music = 1, sfx = 1, on = true })
	eq(ViewOpts.touch, "new", "저장된 것에 없으면 새 배치")
end

-- ---- 3d) Aether로 만든 소리(2026-12-04 사용자: "aether 도구사용해서 브금중에 옛날 래거시 소리들 … 초승달마을 브금같은거 다교체하고 / 브금안들어간소리 넣고 / 스킬효과음같은거 넣고") ----
--  ① 옛 팩 곡 11 + 곡이 없던 곳 12 = 23곡이 올린 번호를 갖는다 ② 직업 다섯의 쓰는 기술(패시브 · 힘 모으기 · 대쉬 빼고)마다 쓸 때의 소리 sk_<기술>
--  ③ 소리는 짧게(조용한 꼬리는 틀지 않는다 — upto) · 크기 1 아래 · 같은 소리 사이의 틈
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	local NEW = { "title", "dream", "town", "field_a", "field_b", "field_c", "dark", "lair", "boss_thief", "boss_vice", "boss_archer",
		"bgm_r3", "bgm_r4", "bgm_seabed", "bgm_r8", "bgm_r8_town", "bgm_r9", "bgm_r9_town", "bgm_boss_claw", "bgm_boss_tail", "bgm_boss_whale", "bgm_boss_colossus", "bgm_boss_guild" }
	eq(#NEW, 23, "Aether 곡 스물셋")
	for _, k in NEW do
		local t = MUSIC.tracks[k]
		expect(t ~= nil and string.match(t.id, "^rbxassetid://%d+$") ~= nil and t.volume > 0 and t.volume <= 4, "Aether 곡 " .. k .. ": 올린 번호 · 크기")
	end
	local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
	local n, seen = 0, {}
	local function one(s)
		if s.type ~= "passive" and s.type ~= "core" and s.type ~= "move" and not seen[s.id] then
			seen[s.id] = true
			n += 1
			local d = MUSIC.sfx["sk_" .. s.id]
			expect(d ~= nil and string.match(d.id, "^rbxassetid://%d+$") ~= nil and d.volume > 0 and d.volume <= 1 and d.gap > 0, "스킬의 소리 sk_" .. s.id .. "(" .. s.name .. "): 올린 번호 · 크기 · 틈")
			expect(d ~= nil and (d.upto == nil or (d.upto > 0.1 and d.upto <= 3)), "스킬의 소리 sk_" .. s.id .. ": 조용한 꼬리는 틀지 않는다(upto — 2026-12-28 S879부터 새 파일은 꼬리를 잘라 올려 upto가 없다)")
		end
	end
	for _, c in CLASSES.classes do -- (숨김 직업 — 궁수 — 의 스킬도 다른 직업과 똑같이 제 소리가 있다: 2026-12-23 S845)
		for _, tier in c.tiers do
			for _, s in tier.skills do
				one(s)
			end
		end
		if c.awaken then
			one(c.awaken) -- 각성기(5차)
		end
		for _, s in c.faces or {} do
			one(s) -- 무니 「가호」의 얼굴(같은 키의 다른 스킬 <이름표>_g)
		end
	end
	eq(n, 123, "쓰는 기술 123(직업 다섯 · 공통 둘 112 — 2026-12-12 S730 리퍼 「사신의 시간」 +1 · 궁수 11 — 2026-12-23 S845)")
	-- 효과음이 0칸이면 스킬의 소리도 나지 않는다
	local was = Music.level.sfx
	Music.setLevel("sfx", 0)
	expect(Music.sfx("sk_ax_slam") == false, "효과음 0칸이면 스킬의 소리도 없다")
	Music.setLevel("sfx", was)
end

-- ---- 3e) 액시온의 모으는 소리(2026-12-05 사용자 "엑시온 차징하는 소리가없고 너무 날렵한소리가 나는데 대형도끼를들고 차징하는직업의 묵직한소리가나야해"):
--  ① 모으는 동안 ax_charge · 끝까지 모였을 때 ax_charged — 올린 번호 · 크기 1 아래 ② Music.sfx가 그 소리를 돌려주고 Music.stopSfx로 끊는다(키를 떼면)
--  ③ 액시온의 모으는 기술 여덟의 소리는 「모은 뒤 내려찍을 때」(공방 aetherSound.js의 when)
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	for _, k in { "ax_charge", "ax_charged" } do
		local d = MUSIC.sfx[k]
		expect(d ~= nil and string.match(d.id, "^rbxassetid://%d+$") ~= nil and d.volume > 0 and d.volume <= 1 and d.gap > 0, "모으기의 소리 " .. k .. ": 올린 번호 · 크기 · 틈")
	end
	-- (소리를 실제로 내는 것은 보지 않는다 — 시험의 가짜 Sound에는 Ended가 없다)
	expect(typeof(Music.stopSfx) == "function" and pcall(Music.stopSfx, nil), "없는 소리를 끊어도 멈추지 않는다")
	local was = Music.level.sfx
	Music.setLevel("sfx", 0)
	local ok0, snd0 = Music.sfx("ax_charge", true)
	expect(ok0 == false and snd0 == nil, "효과음 0칸이면 모으는 소리도 없다(돌려주는 소리도 없다)")
	Music.setLevel("sfx", was)
	-- (③ 「모은 뒤 내려찍을 때」는 화면 boot.luau의 hasCharge · startKit — 화면을 돌리는 시험이 없어 숫자로만: 모으는 기술 여덟에 소리가 있다)
	for _, id in { "ax_slam", "ax_combo", "ax_crescent", "ax_rend", "ax_whirl", "ax_wheel", "ax_moonfall", "ax_execute" } do
		expect(MUSIC.sfx["sk_" .. id] ~= nil, "모으는 기술 " .. id .. "의 소리")
	end
end
