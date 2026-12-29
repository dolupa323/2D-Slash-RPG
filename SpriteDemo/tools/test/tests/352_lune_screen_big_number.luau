-- 「달의 계승자」 — ① 처음 화면의 브금이 무엇보다 먼저 받아지고 화면과 같이 난다 ② 설정 「피해 숫자 모양」 [쌓이게 · 솟아오르게](2026-12-29 S906 · S907)
--  사용자: "그리고 게임 시작하면 왜 바로 로그인창 브금 안나오냐" · "데미지 출력방식 … pixelcore 웹에서 테스트 만들어줄때 거기서 보여주는 데미지 출력방식으로 만들어줄래? 그래서 설정창에서 지금데미지출력이랑 그방식이랑 선택할수있게"
--  ①: 전에는 그림판(chars_ 300여 장)을 다 받은 뒤에야 처음 화면이 뜨고 곡을 받기 시작했다. ②: 숫자의 수 = 타수 — 두 모양 모두 같다(S907 사용자 "타수=데미지 출력값이야 이게 변하면 안되는거야"). 솟는 숫자 = 새 숫자가 언제나 머리 바로 위 같은 자리에서 떠서 빠르게 솟았다 느려지고 비쳐 사라진다 · 먼저 뜬 숫자는 그 위로(공방 pixelcore/main.js와 같은 셈)
local loads = {} -- 받기를 부른 차례 { sound(곡의 주소)?, n(그림 수), at, done }
local soundAt, titleAt = nil, nil
local RIG
local g = SCREEN_GAME({ seed = 352, who = "riven", levels = { riven = 200, mooni = 200 }, before = function(rig)
	RIG = rig
	local was = rig.clientServices.ContentProvider.PreloadAsync
	rig.raw(rig.clientServices.ContentProvider, "PreloadAsync", function(self, list, fn)
		local first = list[1]
		local isSound = type(first) ~= "string" and first ~= nil and first.ClassName == "Sound"
		local rec = { sound = isSound and first.SoundId or nil, n = #list, at = clock.now }
		table.insert(loads, rec)
		was(self, list, fn)
		rec.done = clock.now
	end)
end })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ViewOpts = g.creq("Client/lune/viewOpts")
local Effects = g.creq("Client/lune/effects")
local Music = g.creq("Client/lune/music")
local MUSIC = g.creq("ReplicatedStorage/shared/lune/data/music.generated")
local KIT = g.creq("ReplicatedStorage/shared/lune/data/kit.generated")
local ASSETS = g.creq("ReplicatedStorage/shared/lune/data/assets.generated")
local Lines = g.creq("ReplicatedStorage/shared/lune/sim/lines")
local Kit = g.creq("Client/lune/ui/kit")
local Account = g.creq("ReplicatedStorage/shared/lune/sim/account")
local ME = rig.player

-- ---------- ① 브금 ----------
expect(#loads >= 3, "받기를 부른 수 " .. #loads)
eq(loads[1] and loads[1].sound, MUSIC.tracks[MUSIC.title].id, "맨 먼저 받는 것 = 처음 화면의 곡")
local chars = 0
for name in ASSETS do
	if string.sub(name, 1, 6) == "chars_" then
		chars += 1
	end
end
local early, all = nil, nil
for i = 2, #loads do
	if not loads[i].sound and loads[i].n > 1 then
		if early == nil then
			early = loads[i]
		elseif all == nil then
			all = loads[i]
		end
	end
end
expect(early ~= nil and early.n < chars / 3, ("처음 화면을 띄우기 전에 받는 그림 %d장 — 그림판 %d장을 다 기다리지 않는다"):format(early and early.n or -1, chars))
expect(all ~= nil and all.n > chars, "나머지는 로딩 화면이 받는다 " .. (all and all.n or -1))
expect(all ~= nil and loads[1].done ~= nil and loads[1].done <= all.at + 1e-6, "그림 천여 장보다 곡을 먼저 다 받는다")
do -- 바로 제 크기로(천천히 커지지 않는다) · 미리 받은 그 소리를 쓴다
	Music.play(nil)
	rig.run(3)
	Music.fetch(MUSIC.title)
	local got = nil
	rig.ctask.spawn(function()
		got = Music.fetched(MUSIC.title, 2)
	end)
	rig.run(1)
	expect(got == true, "다시 받아 둔다")
	Music.play(MUSIC.title, true)
	rig.run(0.05)
	local n, vol = 0, 0
	for _, s in rig.clientServices.SoundService:GetDescendants() do
		if s.ClassName == "Sound" and s.SoundId == MUSIC.tracks[MUSIC.title].id then
			n += 1
			vol = math.max(vol, s.Volume)
		end
	end
	eq(n, 1, "그 곡의 소리는 하나뿐(미리 받은 것을 그대로 쓴다)")
	expect(math.abs(vol - MUSIC.tracks[MUSIC.title].volume * Music.gain("music")) < 1e-3, "바로 제 크기 " .. vol)
	Music.scene(state.sceneKey)
	rig.run(2)
end

-- ---------- ② 셈 ----------
do
	-- 줄 하나씩 0.05초 사이로 여덟: 뜨는 자리는 모두 같고 · 언제나 새것이 아래 · 다 밀린 뒤에는 겹치지 않는다 · 오르기만 한다
	expect(Lines.merge == nil, "타를 하나로 합치는 셈은 없다")
	local P = Lines.POP
	local rows, prev = {}, {}
	for f = 0, 90 do
		for _, r in rows do
			r.t += 1 / 60
		end
		if f % 3 == 0 and f < 24 then
			table.insert(rows, { y = 100, x = 0, home = 0, t = 0, w = 60, h = 9 })
		end
		Lines.popStep(rows)
		eq(rows[#rows].t > 0 and rows[#rows].top <= 100 or rows[#rows].top, rows[#rows].t > 0 and true or 100, "갓 뜬 숫자는 언제나 머리 바로 위")
		for i = 1, #rows - 1 do
			expect(rows[i].top < rows[i + 1].top, "먼저 뜬 숫자가 위")
			if rows[i + 1].t >= P.push then
				expect(rows[i + 1].top - rows[i].top >= rows[i].h - P.lap - 1e-6, "겹치지 않는다")
			end
		end
		for r, was in prev do
			expect(r.top <= was + 1e-6, "내려오지 않는다")
		end
		for _, r in rows do
			prev[r] = r.top
		end
	end
	eq(#rows, 8, "여덟 줄 = 숫자 여덟")
	local one = { y = 100, x = 0, home = 0, t = 0.4, w = 60, h = 9 }
	Lines.popStep({ one })
	expect(math.abs((100 - one.top) - 12) < 1e-6, "0.4초에 12점(16점의 4분의 3) — 처음에 빠르게")
	-- 위아래 발판의 두 몬스터를 같이 여덟 줄씩: 다 밀린 뒤에는 어느 숫자도 겹치지 않는다 · 저마다 제 몬스터의 머리 위 세로줄에
	local two = { low = {}, up = {} }
	local worst, fallen = 0, {}
	for f = 0, 80 do
		for _, list in two do
			for i = #list, 1, -1 do
				list[i].t += 1 / 60
				if list[i].t >= P.life or list[i].cut then
					table.remove(list, i)
				end
			end
		end
		if f % 3 == 0 and f < 24 then
			table.insert(two.low, { y = 160, x = 100, home = 100, t = 0, w = 60, h = 9 })
			table.insert(two.up, { y = 100, x = 112, home = 112, t = 0, w = 60, h = 9 })
		end
		Lines.popAll(two)
		for _, list in two do
			for _, r in list do
				expect(fallen[r] == nil or r.top <= fallen[r] + 1e-6, "아래 숫자가 사라져도 내려오지 않는다")
				fallen[r] = r.top
			end
		end
		local all = {}
		for _, list in two do
			for _, r in list do
				table.insert(all, r)
			end
		end
		for i = 1, #all do
			for j = i + 1, #all do
				local a, b = all[i], all[j]
				if a.t > 0.12 and b.t > 0.12 then
					worst = math.max(worst, math.min(a.top + a.h, b.top + b.h) - math.max(a.top, b.top))
				end
			end
		end
	end
	expect(worst <= 1 + 1e-6, "위아래 발판의 숫자도 겹치지 않는다(가장 많이 겹친 점 " .. worst .. ")")
	-- 모여 있는 다른 몬스터의 숫자를 피한다 · 이어지는 줄은 같은 줄에
	local all = { a = { { x = 100, home = 100, y = 50, top = 50, t = 0.1, w = 60, h = 9 } } }
	local bx = Lines.popX(all, "b", 110, 60, 9, 50, 1)
	expect(math.abs(bx - 100) >= 62, "옆 몬스터의 숫자와 겹치지 않는다 " .. bx)
	eq(Lines.popX(all, "a", 104, 60, 9, 50, 1), 100, "이어지는 줄은 앞 숫자와 같은 줄")
	local part = KIT.parts.dmg_bold
	expect(part ~= nil and part.ch == 9 and #part.advs == 10 and part.advs[2] < part.advs[1], "굵은 숫자판: 높이 7 + 테두리 · 「1」은 좁다")
	local pool, layer = {}, state.view.topLayer
	local it = Kit.dmgTake(layer, "101", Effects.DEAL, nil, false, pool, true)
	eq(it.width, part.advs[2] * 2 + part.advs[1] + 1, "굵은 숫자의 폭")
	eq(it.height, 9, "굵은 숫자의 높이")
	it:alpha(0.5)
	expect(it.pairs[1].fill.ImageTransparency == 0.5 and it.pairs[1].line.ImageTransparency == 0.5, "비친다")
	Kit.dmgFree(it, pool)
	local again = Kit.dmgTake(layer, "7", Effects.DEAL, nil, false, pool, false)
	again.frame.Visible = false
	expect(again == it and again.pairs[1].fill.ImageTransparency == 0 and again.height == KIT.parts.dmg.ch, "다시 쓰면 또렷하게 · 작은 숫자로")
end

-- ---------- ② 설정 창 ----------
rig.run(2)
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.2)
end
closeAll()
local function press(text: string): boolean
	for fr, t in g.creq("Client/modules/ui/pixelText").Texts() do
		if t == text and fr.Parent then
			local ok, l = pcall(rig.layout, fr)
			if ok and l.ax > 0 then
				rig.press(l.ax + 4, l.ay + 4)
				rig.run(0.5)
				return true
			end
		end
	end
	return false
end
World.jump(ME, "r1a1")
rig.run(4)
closeAll()
World.session(ME).hero.god = true
eq(ViewOpts.dnum, 0, "처음에는 지금까지의 모양(쌓이는 숫자)")

-- 한 번에 네 줄 · 두 타를 맞혔다(서버가 보내는 꼴 그대로) → 떠 있던 숫자들
local function strike(): ({ any }, number)
	local mob = nil
	for _, m in state.mobs.mobs do
		if m.hp and m.hp > 0 then
			mob = m
			break
		end
	end
	expect(mob ~= nil, "맵에 몬스터가 있다")
	if not mob then
		return {}, 0
	end
	local seen, most = {}, 0
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Hits", ME, ME.UserId, { { mob = mob.info.id or mob.id, hp = mob.hp, dmg = 1000, lines = { 100, 200, 300, 400 }, crits = { false, false, true, true }, more = { 1, 2, 3, 4 }, moreCrits = { false, false, false, false } } })
	for _ = 1, 60 do
		rig.run(1 / 60)
		local n = 0
		for _, f in state.fx.floats do
			if f.num then
				n += 1
				if not seen[f] then
					seen[f] = true
					table.insert(seen, f)
				end
			end
		end
		most = math.max(most, n)
	end
	rig.run(1)
	return seen, most
end
local plain = strike()
eq(#plain, 8, "쌓이는 숫자: 네 줄 + 네 줄 = 숫자 여덟")
expect(plain[1] and plain[1].bold == false and plain[1].num.height == KIT.parts.dmg.ch, "작은 숫자판")
Windows.open("sound", nil, true)
rig.run(0.4)
expect(press("솟아오르게"), "단추 「솟아오르게」를 눌렀다")
eq(ViewOpts.dnum, 1, "설정이 바뀌었다")
rig.run(1)
eq(World.session(ME).acct.sound.dnum, 1, "계정에 저장된다")
closeAll()
local big = strike()
eq(#big, 8, "솟는 숫자도 여덟 — 숫자의 수는 타수 그대로")
local y0 = nil
for i = 1, #big do
	local f = big[i]
	y0 = y0 or f.y
	expect(math.abs(f.y - y0) < 3, "모두 머리 바로 위 같은 자리에서 뜬다 " .. f.y .. " " .. y0)
end
expect(plain[1].y - big[1].y > 6, "쌓이는 숫자보다 머리에서 조금 떨어진 자리(시험판의 14점)")
expect(big[1] and big[1].bold and big[1].life == 0.8 and big[1].num.height == 9, "시험판의 숫자 · 0.8초")
-- 오르는 셈 · 비쳐 사라지는 셈(하나만 띄워 장마다 본다)
do
	state.fx:number(204, 300, 100, Effects.DEAL, false, nil, nil, nil)
	local f = state.fx.floats[#state.fx.floats]
	local y0, last, clear = nil, nil, 0
	expect(math.abs(f.x - 300) < 1e-6, "좌우로 흔들리지 않는다")
	local half = nil
	while f.t < f.life - 1 / 30 do
		rig.run(1 / 60)
		local y = f.frame.Position.Y.Offset
		y0 = y0 or y
		expect(last == nil or y <= last, "오르기만 한다")
		last = y
		if half == nil and f.t >= 0.4 then
			half = y0 - y
		end
		local a = f.num.pairs[1].fill.ImageTransparency
		expect(a >= clear - 1e-6, "점점 비친다")
		clear = a
		expect(f.t < 0.55 or f.t < 0.57 or a > 0, ("%.2f초에는 비치기 시작했다"):format(f.t))
	end
	expect(y0 - last >= 14 and y0 - last <= 17, "모두 16점쯤 오른다 " .. (y0 - last))
	expect(half and half >= 10, "처음에 빠르게: 반이 지났을 때 이미 " .. tostring(half) .. "점")
	expect(clear > 0.6, "끝에는 거의 안 보인다 " .. clear)
end
-- 데미지 스킨을 낀 사람은 그 스킨의 숫자판으로(굵은 숫자의 움직임)
do
	local skin = nil
	for name, p in KIT.parts do
		if type(p) == "table" and p.rows == 3 then
			skin = name
			break
		end
	end
	state.fx:number(77, 300, 100, Effects.DEAL, false, skin, nil, nil)
	local f = state.fx.floats[#state.fx.floats]
	expect(f.bold and f.num.height == KIT.parts[skin].ch, "데미지 스킨은 그 스킨의 숫자판 그대로 " .. tostring(skin))
	rig.run(1.5)
end
-- 저장하는 꼴 · 모르는 값 · 되돌리기
local pk = ViewOpts.into({ music = 5, sfx = 5, on = true })
eq(pk.dnum, 1, "저장하는 표에 실린다")
eq(Account.cleanSound(pk).dnum, 1, "서버가 받는다")
pk.dnum = 9
eq(Account.cleanSound(pk).dnum, nil, "모르는 값은 버린다")
Windows.open("sound", nil, true)
rig.run(0.4)
expect(press("쌓이게"), "단추 「쌓이게」를 눌렀다")
eq(ViewOpts.dnum, 0, "되돌렸다")
closeAll()
eq(#strike(), 8, "다시 쌓이는 숫자")
eq(Lines.NUM.life, 0.7, "쌓이는 숫자의 셈은 그대로")
eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
