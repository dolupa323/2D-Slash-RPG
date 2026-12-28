-- 「달의 계승자」 — 새 소리가 제때 한 번만 나는가(2026-12-28 S879 — 사용자: "우리 효과음이랑 소리좀 Got아스트라 사용해서 뽑아볼래?" → "좋은데? 게임에 적용해")
--  진짜 화면으로: 창 여닫기 · 단추 · 월드맵 · 문 넘기 · 건물 문 · 탈것 · 물약 · 물건 일 · 강화(망치 셋 → 결과) · 뽑기 · 룬 · 알림 · 펫이 주움 · 역마차 · 뱃고동 · 워프 · 환경음
local g = SCREEN_GAME({ seed = 340, who = "riven", levels = { riven = 120 } })
local rig, state, World, Windows, Input, SCENES = g.rig, g.state, g.World, g.Windows, g.Input, g.SCENES
local ME = rig.player
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local Music, UiSound, Guide = g.creq("Client/lune/music"), g.creq("Client/lune/uiSound"), g.creq("Client/lune/guide")
local MUSIC = g.creq("ReplicatedStorage/shared/lune/data/music.generated")
local heard = {}
local sfx0 = Music.sfx
Music.sfx = function(key, ...)
	table.insert(heard, key)
	return sfx0(key, ...)
end
local function clear()
	table.clear(heard)
end
local function count(key: string): number
	local n = 0
	for _, k in heard do
		n += if k == key then 1 else 0
	end
	return n
end
-- 그 일에서 난 화면의 소리(ui_ · act_ · w_)가 이것뿐인가
local function only(list, why: string)
	local want, got = table.concat(list, " "), {}
	for _, k in heard do
		if string.match(k, "^ui_") or string.match(k, "^w_") or (string.match(k, "^act_") and k ~= "act_land" and k ~= "act_lowhp" and k ~= "act_downjump") then
			table.insert(got, k)
		end
	end
	eq(table.concat(got, " "), want, why)
	clear()
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
for _ = 1, 4 do -- 접속 뒤 저절로 뜨는 창(출석 · 이벤트 초읽기)이 다 지나가게
	rig.run(3)
	while Windows.closeTop() do
	end
end
rig.run(1)
clear()

-- ① 창: 키로 열고 닫는다 · 다른 창을 여느라 닫히는 창은 조용하다 · 월드맵은 지도 소리
Windows.toggle("bag")
rig.run(0.4)
only({ "ui_open" }, "가방을 열면 여는 소리 하나")
Windows.open("bag", nil)
rig.run(0.2)
only({}, "이미 열린 창을 또 열면 조용하다")
Windows.open("stat", nil)
Windows.open("skill", nil)
rig.run(0.4)
only({ "ui_open", "ui_open" }, "창 둘을 더 열면 여는 소리만(밀려 닫히는 창은 조용하다)")
Windows.open("map", nil)
rig.run(0.4)
only({ "ui_map" }, "월드맵은 지도를 펼치는 소리")
Windows.close("map")
rig.run(0.2)
only({ "ui_close" }, "닫으면 닫는 소리 하나")
-- 진짜 누름: 닫기(×)는 닫는 소리만(딸깍과 겹치지 않는다)
Windows.open("sound", nil)
rig.run(0.5)
clear()
local close = g.findButton("Close_sound")
expect(close ~= nil, "소리 설정 창의 닫기")
rig.press(close.x, close.y)
rig.run(0.5)
expect(not Windows.isOpen("sound"), "×로 닫혔다")
only({ "ui_close" }, "×를 누르면 닫는 소리 하나")
-- 단추: 딸깍 하나 · 흐린 단추: 안 된다는 소리
Windows.open("sound", nil)
rig.run(0.5)
clear()
local plus = g.findButton("Window_sound.Window.Body.Button")
expect(plus ~= nil, "소리 설정 창의 단추")
rig.press(plus.x, plus.y)
rig.run(0.3)
only({ "ui_click" }, "단추를 누르면 딸깍 하나")
Windows.close("sound")
rig.run(0.2)
clear()
Guide.toast("달돈이 모자라다", "bad")
rig.run(0.1)
only({ "ui_error" }, "안 되는 까닭이 뜨면 안 된다는 소리")
Guide.toast("친구가 됐다")
rig.run(0.1)
only({}, "좋은 알림에는 나지 않는다")

-- ② 물건 일 · 물약(서버의 답이 왔을 때)
for action, key in UiSound.DONE do
	Net.FireClient("ItemDone", ME, { action = action, ok = true, result = if action == "sell" or action == "sellMany" or string.sub(action, 1, 9) == "dismantle" then 5 else nil })
	rig.run(0.6)
	only({ key }, action .. " → " .. key)
	Net.FireClient("ItemDone", ME, { action = action, ok = false, why = "안 된다" })
	rig.run(0.6)
	only({ "ui_error" }, action .. "이(가) 안 됐으면 안 된다는 소리만")
end
Net.FireClient("ItemDone", ME, { action = "potion", ok = true, wait = 3 })
rig.run(0.3)
only({ "act_potion_hp" }, "물약을 마시면 물약 소리")

-- ③ 강화: 망치 셋 → 결과마다의 소리(셈) — ★17부터는 큰 성공
eq(UiSound.forge("ok", 5), "ui_enh_ok", "성공")
eq(UiSound.forge("ok", 17), "ui_enh_star", "★17 성공")
eq(UiSound.forge("fail", 5), "ui_enh_fail", "실패")
eq(UiSound.forge("drop", 17), "ui_enh_drop", "별이 떨어짐")
eq(UiSound.forge("boom", 17), "ui_enh_boom", "파괴")
eq(UiSound.forge(nil, 3), nil, "결과가 없으면 조용하다")

-- 진짜 강화 창: 대장간에서 「강화」를 누른다 → 망치 소리 셋 → 결과 소리 하나(서버가 정한 결과 그대로)
do
	World.jump(ME, "in_forge")
	rig.run(4)
	local s = g.session()
	local smith = nil
	for _, n in SCENES.scenes.in_forge.npcs do
		smith = if n.id == "smith" or not smith then n else smith
	end
	s.trust, s.hero.god = true, true
	s.hero.x, s.hero.y, state.body.x, state.body.y = smith.x, smith.y, smith.x, smith.y
	s.hero.dust, s.hero.money = 1e9, 1e9
	rig.run(0.5)
	local item = nil
	for _, it in s.hero.gear do
		if typeof(it) == "table" and it.id then
			item = it
			break
		end
	end
	for _, it in s.hero.equip or {} do
		if not item and typeof(it) == "table" and it.id then
			item = it
		end
	end
	expect(item ~= nil, "강화할 장비")
	state.ui.forgeTarget = item.id
	Windows.open("forge", "enhance", true)
	rig.run(0.6)
	for round, want in { "full", "skip" } do
		clear()
		local seq = state.ui.forgeSeq or 0
		local go = g.findButton("Go")
		expect(go ~= nil, "「강화」 단추")
		rig.press(go.x, go.y)
		if want == "skip" then
			rig.run(0.25)
			go = g.findButton("Go")
			rig.press(go.x, go.y) -- 「건너뛰기」
		end
		rig.run(3)
		eq(state.ui.forgeSeq, seq + 1, "서버의 결과가 왔다(" .. want .. ")")
		local snd = UiSound.forge(state.ui.forgeResult, if state.ui.forgeResult == "ok" then 1 else 0)
		expect(snd ~= nil and count(snd) == 1, ("%s: 결과 「%s」의 소리 하나(%s)"):format(want, tostring(state.ui.forgeResult), table.concat(heard, " ")))
		local n = count("ui_enh_start")
		expect(if want == "full" then n == 3 else n >= 1 and n < 3, ("%s: 망치 소리 %d번"):format(want, n))
		rig.run(1)
	end
	while Windows.closeTop() do
	end
	rig.run(0.3)
	clear()
end

-- ④ 뽑기: 상자 → 나온 것(유니크면 큰 소리)
do
	local GachaView = g.creq("Client/lune/ui/gachaView")
	local BM = g.creq("ReplicatedStorage/shared/lune/data/bm.generated")
	local Gacha = g.creq("ReplicatedStorage/shared/lune/sim/gacha")
	local box, rareOf, plain = nil, nil, nil
	for _, p in BM.products do
		local b = Gacha.box(p.id)
		if b and b.rare and #b.rare > 0 and not box then
			box, rareOf = p.id, b.rare[1]
			for _, q in b.pool or b.list or {} do
				local id = if typeof(q) == "table" then (q.id or q[1]) else q
				if typeof(id) == "string" and not table.find(b.rare, id) then
					plain = id
				end
			end
		end
	end
	expect(box ~= nil, "유니크가 있는 상자(" .. tostring(box) .. ")")
	for _, c in { { rareOf, "ui_box_top" }, { false, "ui_box_common" } } do
		clear()
		GachaView.open(GachaView.specOf(box, c[1]))
		rig.run(6)
		GachaView.close()
		rig.run(0.2)
		expect(count("ui_box_open") == 1 and count(c[2]) == 1 and count("ui_box_top") + count("ui_box_common") == 1, ("뽑기 %s: 상자 1 · 나온 것 1(%s)"):format(tostring(c[1]), table.concat(heard, " ")))
	end
	clear()
end

-- ⑤ 룬 · 알림 · 역마차 말고 서버가 보내는 것들
do
	local RuneView = g.creq("Client/lune/runeView")
	RuneView.setMap({ rune = nil, curse = 0 })
	clear()
	RuneView.setMap({ rune = { x = 100, y = 100, id = 1 }, curse = 0 })
	RuneView.setMap({ rune = { x = 100, y = 100, id = 1 }, curse = 0 })
	rig.run(0.3)
	only({ "ui_rune_appear" }, "룬이 나타나면 한 번(같은 룬을 다시 알려도 한 번)")
	RuneView.setMap({ rune = nil, curse = 0 })
	Net.FireClient("Megaphone", ME, "시험 공지")
	rig.run(0.3)
	only({ "ui_notice" }, "서버 공지에 종소리 하나")
end

-- ⑥ 문 · 건물 문(키로 걸어 들어간다)
local function through(from: string, to: string)
	if state.sceneKey ~= from then
		World.jump(ME, from)
		rig.run(4)
	end
	local door = nil
	for _, p in SCENES.scenes[from].portals do
		if p.to == to then
			door = p
		end
	end
	local s = g.session()
	s.hero.god = true
	s.trust = true
	state.body.x, state.body.y, s.hero.x, s.hero.y = door.x, door.y - 2, door.x, door.y - 2
	rig.run(1.6)
	clear()
	rig.key(Input.BIND.up.Name, true)
	rig.run(0.1)
	rig.key(Input.BIND.up.Name, false)
	rig.run(5)
	eq(state.sceneKey, to, from .. " → " .. to)
end
through("town", "in_store")
expect(count("w_door") == 1 and count("act_portal") == 0, "가게로 들어가면 나무 문 소리 하나(" .. table.concat(heard, " ") .. ")")
through("in_store", "town")
expect(count("w_door") == 1 and count("act_portal") == 0, "가게에서 나와도 나무 문 소리 하나")
through("r2a1", "r2a2")
expect(count("act_portal") == 1 and count("w_door") == 0, "사냥터의 문은 포탈 소리 하나(" .. table.concat(heard, " ") .. ")")
clear()

-- ⑦ 탈것: 타고 내릴 때 한 번 · 기술을 써서 내리면 조용하다 · 장면을 옮겨도 다시 나지 않는다
state.rideHeard = nil
state.mountSound("wolf")
state.mountSound("wolf")
state.mountSound(nil)
state.mountSound(nil)
only({ "act_mount_on", "act_mount_off" }, "타면 한 번 · 내리면 한 번")

-- ⑧ 줍기: 펫이 물어 온 것은 펫 소리 · 내가 주우면 전과 같다
do
	local room = World.room(g.session().field)
	local b = state.body
	for i, pet in { true, false } do
		local id = 990000 + i
		Net.FireClient("DropAdd", ME, { id = id, kind = "money", amount = 3, x = b.x, y = b.y, owner = ME.UserId })
		rig.run(0.2)
		clear()
		Net.FireClient("DropGone", ME, id, ME.UserId, 3, nil, pet or nil)
		rig.run(0.2)
		expect(if pet then count("act_pet_pick") == 1 and count("coin") == 0 else count("coin") == 1 and count("act_pet_pick") == 0, (if pet then "펫이 주움" else "내가 주움") .. ": " .. table.concat(heard, " "))
	end
	expect(room ~= nil, "사냥터의 방")
end

-- ⑨ 배: 뱃고동 한 번 · 비행선은 프로펠러
for _, c in { { "ship_out", "w_ship_horn" }, { "air_out", "w_airship" } } do
	if SCENES.scenes[c[1]] then
		World.jump(ME, c[1])
		rig.run(4)
		clear()
		Net.FireClient("Voyage", ME, { left = 20, dest = "어딘가" })
		rig.run(1.2)
		expect(count(c[2]) == 1, c[1] .. " → " .. c[2] .. "(" .. table.concat(heard, " ") .. ")")
	end
end

-- ⑩ 환경음: 장면의 곡이 흐를 때만 · 장면마다 제 것 · 보스의 곡 · 처음 화면에서는 끈다
if next(MUSIC.ambScene or {}) ~= nil then
	for _, key in { "town", "r2a1", "r2a2", "ct" } do
		World.jump(ME, key)
		rig.run(4)
		eq(Music.amb, MUSIC.ambScene[key], key .. "의 환경음")
	end
	expect(Music.amb ~= nil, "은달 항구의 환경음")
	Music.play("lair")
	eq(Music.amb, nil, "보스의 곡이 나면 환경음은 잦아든다")
	Music.scene("ct")
	eq(Music.amb, MUSIC.ambScene.ct, "곡이 돌아오면 환경음도")
	for key, a in MUSIC.ambScene do
		expect(MUSIC.amb[a] ~= nil and MUSIC.amb[a].id ~= "" and MUSIC.amb[a].volume > 0 and MUSIC.amb[a].volume <= 10, key .. "의 환경음 " .. a .. ": 올린 번호 · 크기")
		expect(SCENES.scenes[key] ~= nil and (SCENES.scenes[key].indoor ~= true or key == "ct_guild"), key .. ": 건물 안에는 깔지 않는다")
	end
end
-- 게임이 내는 새 소리는 모두 자료에 있고 올린 번호가 있다(없으면 그 자리는 조용하다)
if MUSIC.sfx.ui_click then
	local need = { "ui_click", "ui_open", "ui_close", "ui_error", "ui_map", "ui_notice", "ui_enh_start", "ui_enh_fail", "ui_enh_drop", "ui_enh_boom", "ui_box_open", "ui_box_top", "ui_box_common", "ui_rune_appear", "ui_rune_ok", "ui_rune_fail",
		"act_potion_hp", "act_portal", "act_warp", "act_mount_on", "act_mount_off", "act_pet_pick", "w_door", "w_coach", "w_ship_horn", "w_airship" }
	for _, k in UiSound.DONE do
		table.insert(need, k)
	end
	for _, k in need do
		local d = MUSIC.sfx[k]
		expect(d ~= nil and string.match(d.id, "^rbxassetid://%d+$") ~= nil and d.volume > 0 and d.volume <= 1, "소리 " .. k .. ": 올린 번호 · 크기")
	end
end
Music.sfx = sfx0
g.close()
