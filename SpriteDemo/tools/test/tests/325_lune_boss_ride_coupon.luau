-- 2026-12-26 S861의 넷을 진짜 게임 전체에서(tools/test/screen_game.luau):
--  ① 보스전에서는 탈것을 타지 못한다(사용자 "보스전에서 라이딩 탈수없어야해"): 탄 채 들어서면 내려진다 · N 키 · 요청을 직접 보내도 안 된다(까닭이 뜬다) · 나오면 다시 탄다 ·
--     길드 보스 · 산타 레이드 · 스토리 보스(보스가 서 있는 동안)도 · 마을 · 사냥터 · 연무장은 그대로
--  ② 얼어붙은 검은 발톱: 쓰러졌다가 그 방에서 다시 일어나도 화면의 켜진 화톳불이 서버와 같다(디스코드 「검은발톱」 "화롯불에 잇어도 안녹아요")
--  ③ 경험치 · 드롭률 쿠폰은 쓰기 전에 한 번 묻는다(사용자 "경쿠,드쿠 사용할때 확인문구한번띄워"): 퀵슬롯 · 가방 · 시퀀스 · 취소하면 줄지 않는다 · Enter = 사용
local g = SCREEN_GAME({ seed = 325, who = "riven", levels = { riven = 190 } })
local rig, state, World, Windows, Weekly = g.rig, g.state, g.World, g.Windows, g.Weekly
local session = g.session
local ME = rig.player
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local CountBox = g.creq("Client/lune/ui/countBox")
local BM = g.creq("ReplicatedStorage/shared/lune/data/bm.generated")
local floats = {}
do
	local old = state.fx.float
	local Effects = g.creq("Client/lune/effects")
	local f0 = Effects.float
	Effects.float = function(self, text, ...)
		table.insert(floats, text)
		return f0(self, text, ...)
	end
	local _ = old
	-- (까닭은 창 위의 한 줄 알림으로도 뜬다 — boot.luau cashInvoke · 2026-12-27 S868)
	local Guide = g.creq("Client/lune/guide")
	local t0 = Guide.toast
	Guide.toast = function(text, ...)
		table.insert(floats, text)
		return t0(text, ...)
	end
end
local function said(text: string): boolean
	for _, t in floats do
		if t == text then
			return true
		end
	end
	return false
end
local function tap(name: string)
	rig.key(name, true)
	rig.run(0.1)
	rig.key(name, false)
	rig.run(1.2)
end
local function closeAll()
	for _ = 1, 12 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.3)
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
closeAll()
local RIDE = g.Input.BIND.ride.Name
local bm = session().acct.bm
local mount = nil
for id in bm.mounts do
	mount = mount or id
end
expect(mount ~= nil, "가진 탈것이 있다 " .. tostring(mount))
bm.mount = mount
local function riding(): (boolean, boolean) -- 서버 · 화면
	return session().riding == true, state.ride ~= nil and state.ride:riding() == true
end
local function mountUp(why: string)
	if not session().riding then
		tap(RIDE)
	end
	local a, b = riding()
	expect(a and b, why .. ": N으로 탔다(서버 · 화면) " .. tostring(a) .. " " .. tostring(b))
end
local REFUSE = BM.shop.words.rideBoss
expect(typeof(REFUSE) == "string" and typeof(BM.shop.words.noMount) == "string", "글: 보스전에서는 못 탄다 · 가진 탈것이 없다")

-- ① 라이딩 ------------------------------------------------------------
mountUp("마을")
local claw = Weekly.boss("blackclaw")
session().hero.level = 190
World.enterWeekly({ session() }, claw, "normal", true)
rig.run(4)
expect(string.find(session().scene, "#w", 1, true) ~= nil, "보스 방에 들어섰다 " .. session().scene)
do
	local a, b = riding()
	expect(not a and not b, "탄 채 들어서면 내려진다 " .. tostring(a) .. " " .. tostring(b))
	floats = {}
	tap(RIDE)
	a, b = riding()
	expect(not a and not b, "보스 방: N 키로 못 탄다")
	expect(said(REFUSE), "까닭이 뜬다 — " .. table.concat(floats, " / "))
	local res = rig.from(ME, "Cash", "ride", mount)
	rig.run(0.5)
	expect(session().riding ~= true, "요청을 직접 보내도 안 탄다 " .. tostring(res and res.why))
	expect(state.rideDashTry() == false, "탄 채 대쉬도 없다")
end

-- ② 화톳불 ------------------------------------------------------------
do
	local room = World.room(session().scene)
	local mob = nil
	for _, m in room.bosses do
		if m.frost and not m.away then
			mob = m
		end
	end
	expect(mob ~= nil, "검은 발톱이 섰다")
	local f = mob.frost
	session().hero.god = true
	for _ = 1, 60 do -- 오른쪽 불로 바뀔 때까지(35초)
		if f.lit == 2 then
			break
		end
		rig.run(1)
	end
	rig.run(1)
	expect(f.lit == 2 and state.frost ~= nil and state.frost.lit == 2, "오른쪽 화톳불이 켜졌다(서버 · 화면)")
	f.swapT, f.coldT, f.prisonT = 25, 9, 99
	f.cold[session().hero.id] = 3
	-- 쓰러졌다가 「일어나기」
	session().hero.god = nil
	session().hero.hp = 1
	session().hero.invuln = 0
	local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
	Hero.hurt(session().hero, 1e9, true)
	expect(not session().hero.alive, "쓰러졌다")
	rig.run(4)
	rig.from(ME, "Return")
	rig.run(2.5)
	session().hero.god = true
	expect(session().hero.alive and string.find(session().scene, "#w", 1, true) ~= nil, "그 방에서 다시 일어났다 " .. tostring(session().hero.alive) .. " " .. session().scene)
	expect(f.lit == 2, "서버: 아직 오른쪽이 켜져 있다")
	expect(state.frost ~= nil and state.frost.lit == 2, "화면: 다시 일어나도 오른쪽이 켜진 것으로 보인다 — " .. tostring(state.frost and state.frost.lit))
	local mine = state.frost and state.frost.cold[tostring(session().hero.id)]
	expect((mine or 0) >= 3, "화면: 쌓인 추위도 그대로 보인다 — " .. tostring(mine))
	-- 화면에 켜진 불 곁에 2초 서면 녹는다
	local x = mob.def.story.gimmick.cold.fires[state.frost and state.frost.lit or 1]
	f.swapT, f.coldT = 25, 9
	session().hero.x = x
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, x, session().hero.y)
	rig.run(2.6)
	eq(f.cold[session().hero.id], 0, "화면에 켜진 화톳불 곁에 2초 → 녹는다")
	eq(state.frost.cold[tostring(session().hero.id)], 0, "화면의 추위 칸도 0")
end

-- 나오면 다시 탄다 · 다른 보스전 ----------------------------------------
World.jump(ME, "town")
rig.run(4)
mountUp("보스 방에서 나온 뒤")
do -- 스토리 보스: 보스가 서 있으면 내린다 · 없으면 탄다
	local key, kind = nil, nil
	for k, sc in g.SCENES.scenes do
		if sc.bosses and #sc.bosses > 0 and not string.find(k, "#", 1, true) and not (key and key < k) then
			key, kind = k, sc.bosses[1].kind
		end
	end
	World.jump(ME, key)
	rig.run(3)
	local room = World.room(session().scene)
	expect(not room:bossFight(), key .. ": 보스가 없는 방 " .. tostring(kind))
	if not session().riding then
		tap(RIDE)
	end
	expect(session().riding == true, "보스가 없는 보스 방에서는 탄다")
	local m = room.bosses[1]
	m.away, m.state, m.t = false, "idle", 0
	rig.run(0.6)
	local a, b = riding()
	expect(not a and not b, "타고 서 있는데 보스가 나타나면 내려진다")
	room:bossAway(m)
end
do -- 길드 보스 · 산타의 방 · 연무장
	for _, row in { { "in_gboss", false }, { "xm_santa", false }, { "in_dojo", true } } do
		World.jump(ME, "town")
		rig.run(3)
		mountUp("마을(" .. row[1] .. " 앞)")
		World.jump(ME, row[1])
		rig.run(3)
		eq(session().riding == true, row[2], row[1] .. (if row[2] then ": 탄 채 들어선다" else ": 내려진다"))
		if not row[2] then
			tap(RIDE)
			expect(session().riding ~= true, row[1] .. ": N 키로 못 탄다")
		end
	end
end
World.jump(ME, "town")
rig.run(3)
if session().riding then
	tap(RIDE)
end

-- ③ 쿠폰 --------------------------------------------------------------
local h = session().hero
h.expLeft, h.dropLeft = 0, 0
for _, id in { "bm_exp", "bm_exp_nt", "bm_drop" } do
	local n = Bag.count(h, id)
	if n > 0 then
		Bag.take(h, id, n)
	end
end
Bag.give(h, "bm_exp", 5)
Bag.give(h, "bm_drop", 5)
rig.from(ME, "Item", "sort", "use")
rig.run(1)
closeAll()
state.slots[1] = "bm_exp"
g.Input.tap = g.Input.tap
local slotKey = g.Input.BIND["slot:1"]
expect(slotKey ~= nil, "첫 칸의 키")
local function slot1()
	tap(slotKey.Name)
end
slot1()
expect(CountBox.shown() and CountBox.owner() == "coupon", "퀵슬롯의 경험치 쿠폰: 묻는 상자가 뜬다")
eq(Bag.count(h, "bm_exp"), 5, "아직 쓰지 않았다")
local no = g.findButton("No.") or g.findButton("No")
expect(no ~= nil, "「취소」 단추")
if no then
	rig.press(no.x, no.y)
	rig.run(1)
end
expect(not CountBox.shown() and Bag.count(h, "bm_exp") == 5 and h.expLeft == 0, "취소: 줄지 않는다")
slot1()
local yes = g.findButton("Yes")
expect(yes ~= nil, "「사용」 단추")
if yes then
	rig.press(yes.x, yes.y)
	rig.run(1)
end
eq(Bag.count(h, "bm_exp"), 4, "사용: 하나 줄었다")
expect(h.expLeft > 1700, "사냥 경험치가 걸렸다 " .. tostring(h.expLeft))
slot1()
rig.key("Return", true)
rig.run(0.1)
rig.key("Return", false)
rig.run(1)
eq(Bag.count(h, "bm_exp"), 3, "Enter = 사용")
expect(not CountBox.shown(), "상자가 닫혔다")
-- 가방의 「사용」
g.Windows.open("bag", nil, true)
rig.run(1)
state.askCoupon("bm_drop")
rig.run(0.3)
expect(CountBox.owner() == "coupon", "드롭률 쿠폰도 묻는다")
CountBox.yes()
rig.run(1)
eq(Bag.count(h, "bm_drop"), 4, "드롭률 쿠폰 하나")
expect(h.dropLeft > 1700, "드롭률이 걸렸다")
closeAll()
-- 시퀀스에 둘을 넣었을 때: 하나씩 묻는다
h.expLeft, h.dropLeft = 0, 0
state.expLeft, state.dropLeft = 0, 0
state.askCoupon("bm_exp")
state.askCoupon("bm_drop")
state.askCoupon("bm_drop")
rig.run(0.2)
CountBox.yes()
rig.run(0.05)
expect(CountBox.owner() == "coupon", "앞의 것을 답하면 다음 것을 묻는다")
CountBox.yes()
rig.run(1.5)
expect(not CountBox.shown(), "둘을 다 물었다")
eq(Bag.count(h, "bm_exp"), 2, "시퀀스: 경험치 하나")
eq(Bag.count(h, "bm_drop"), 3, "시퀀스: 드롭률 하나")
-- 쓰러지면 상자가 걷힌다 · Lv.200은 묻지 않는다(서버가 쓰지 않는다)
session().hero.level = 200
state.me.level = 200
state.askCoupon("bm_exp")
rig.run(1)
expect(not CountBox.shown() and Bag.count(h, "bm_exp") == 2, "Lv.200: 묻지 않고 까닭만 · 줄지 않는다")
-- ④ 모래시계 의자(사용자 "모래시계의자 앉으면 플레이어가 모래가되서 모래시계안에 들어가는걸로만들어") ------------------------------------------
do
	local CH = g.creq("ReplicatedStorage/shared/lune/data/chair.generated")
	local CHARS = g.creq("ReplicatedStorage/shared/lune/data/chars.generated")
	local cb = session().acct.bm
	cb.chairs = cb.chairs or {}
	cb.chairs.chair_hourglass = true
	World.jump(ME, "town")
	rig.run(4)
	closeAll()
	local function rowsArea(s): number
		local n = 0
		for _, f in s.rows do
			if f.Visible and f.BackgroundColor3 == s.tones.main then
				n += f.Size.X.Offset
			end
		end
		return n
	end
	expect(#CHARS.chars.chair_hourglass.clips.empty.frames == 1, "빈 유리 그림")
	rig.ctask.spawn(state.toggleChair, "chair_hourglass")
	rig.run(0.2)
	expect(state.chairs:sitting(), "모래시계에 앉았다")
	rig.run(0.5)
	local k = state.sprite.melt
	expect(k ~= nil and k > 0 and k < 1 and state.sprite.label.Visible, "발부터 부서지는 중 " .. tostring(k))
	rig.run(1.4)
	expect(state.sprite.melt == 1 and not state.sprite.label.Visible, "몸은 다 모래가 됐다")
	local s = state.chairs.sands[ME.UserId].sand
	expect(s ~= nil, "유리 안의 모래")
	local V = CH.sand.volume
	expect(math.abs(rowsArea(s) - V) <= 14, ("모래의 양 %d(정한 %d)"):format(rowsArea(s), V))
	expect(s.face ~= nil and s.face.Visible, "모래 더미에 얼굴이 떠 있다")
	local top0 = s.upTop
	rig.run(9)
	expect(s.upTop > top0 and s.downTop ~= nil, "위에서 아래로 흘러내린다")
	expect(math.abs(rowsArea(s) - V) <= 14, "흘러도 양은 같다 " .. rowsArea(s))
	-- 모래가 유리 밖으로 나가지 않는다
	local row = {}
	local q = g.creq("Client/lune/chairView").BY.chair_hourglass
	for _, r in q.sand.rows do
		row[r[1]] = r
	end
	local out = 0
	for _ = 1, 40 do
		rig.run(0.5)
		for _, f in s.rows do
			if f.Visible then
				local x, y, w = f.Position.X.Offset, f.Position.Y.Offset, f.Size.X.Offset
				if s.flip then
					x = q.w - x - w
				end
				local r = row[y]
				if not r or x < r[2] or x + w - 1 > r[3] then
					out += 1
				end
			end
		end
	end
	eq(out, 0, "유리 밖으로 나간 모래 줄")
	-- 걸으면 바로 일어난다: 몸이 보이고 알갱이는 곧 사라진다
	local right = g.Input.BIND.right.Name
	rig.key(right, true)
	rig.run(0.15)
	expect(state.sprite.melt == nil and state.sprite.label.Visible, "걸으면 몸이 바로 돌아온다")
	rig.run(1)
	rig.key(right, false)
	eq(#state.chairs.puffs, 0, "모이는 알갱이가 다 걷혔다")
	expect(next(state.chairs.sands) == nil, "모래가 남지 않는다")
	-- 다른 사람이 앉아도 · 나중에 들어온 사람에게는 이미 유리 안에
	local o = g.addOther(77325, "axion", "모래")
	World.jump(o.p, "town")
	rig.run(1)
	local os_ = World.session(o.p)
	os_.acct.bm.chairs = os_.acct.bm.chairs or {}
	os_.acct.bm.chairs.chair_hourglass = true
	os_.loading = nil
	os_.hero.x, os_.hero.y = session().hero.x + 40, session().hero.y
	rig.from(o.p, "Cash", "chair", { a = "open", id = "chair_hourglass", d = -1 })
	rig.run(2.5)
	local osp = state.others.list[o.p.UserId].sprite
	expect(osp.melt == 1 and not osp.label.Visible, "다른 사람도 모래가 된다")
	World.jump(ME, "in_dojo")
	rig.run(3)
	World.jump(ME, "town")
	rig.run(4)
	local rec = state.chairs.sands[o.p.UserId]
	expect(rec ~= nil and state.chairs.born ~= nil and rec.t0 < state.chairs.born, "들어왔을 때 이미 앉아 있던 사람은 부서지는 모습 없이")
end
expect(#rig.order == 0, "오류 " .. #rig.order .. " — " .. tostring(rig.order[1]))
g.close()
