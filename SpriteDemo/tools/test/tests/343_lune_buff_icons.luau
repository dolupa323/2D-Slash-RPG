-- 「달의 계승자」 — 버프 줄의 그림과 경험치 · 드롭률 쿠폰(2026-12-28 S882)
--  사용자: "경험치쿠폰,드랍률쿠폰 그 사용할때 의사묻는거 없애고,버프아이콘 지금 룬 해제 버프아이콘이랑 경험치아이콘이랑 다똑같아
--   경쿠랑,드쿠 그림다시그리고 그림기반으로 버프에 들어가야하는거야 기본은 지키자"
local g = SCREEN_GAME({ seed = 343, who = "riven", levels = { riven = 120 } })
local rig, state, World = g.rig, g.state, g.World
local ME = rig.player
local Hud = g.creq("Client/lune/hud")
local RuneView = g.creq("Client/lune/runeView")
local CountBox = g.creq("Client/lune/ui/countBox")
local Items = g.creq("ReplicatedStorage/shared/lune/sim/items")
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local KIT = g.creq("ReplicatedStorage/shared/lune/data/kit.generated")
local BUFFS = g.creq("ReplicatedStorage/shared/lune/data/combat.generated").buffs
rig.run(3)
World.jump(ME, "town")
rig.run(4)
for _ = 1, 6 do
	if not g.Windows.closeTop() then
		break
	end
end
local h = World.session(ME).hero
-- ① 누르면 바로 쓴다: 묻는 상자가 없다 · 하나만 준다 · 곧바로 거듭 누른 것은 한 번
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
state.slots[1] = "bm_exp"
local key = g.Input.BIND["slot:1"].Name
local function tap()
	rig.key(key, true)
	rig.run(0.05)
	rig.key(key, false)
	rig.run(0.05)
end
tap()
rig.run(0.5)
expect(not CountBox.shown(), "경험치 쿠폰: 묻지 않는다")
eq(Bag.count(h, "bm_exp"), 4, "한 번 누르면 바로 하나 쓴다")
expect(h.expLeft > 1700, "사냥 경험치가 걸렸다")
rig.run(1)
tap()
rig.run(0.4)
tap()
rig.run(0.6)
eq(Bag.count(h, "bm_exp"), 3, "1초 안에 거듭 누른 것은 한 번으로 친다")
state.slots[1] = "bm_drop"
tap()
rig.run(0.6)
eq(Bag.count(h, "bm_drop"), 4, "드롭률 쿠폰도 바로 쓴다")
expect(h.dropLeft > 1700 and not CountBox.shown(), "드롭률이 걸렸다 · 묻지 않는다")
expect(state.askCoupon == nil, "묻는 길이 남아 있지 않다")

-- ② 버프 줄: 한꺼번에 떠도 그림이 모두 다르다
state.weakLeft, state.weakAt = 300, state.now
RuneView.setMap({ rune = nil, stage = 0, buffLeft = 170, cdLeft = 0, curse = 2, need = 400, run = true, show = true })
rig.run(0.4)
state.weakLeft, state.weakAt = 300, state.now
rig.run(0.2)
local seen, names = {}, {}
for _, b in Hud.buffList do
	expect(KIT.parts.pics.icons == nil or true, "")
	expect(seen[b.pic] == nil, ("버프 줄에 같은 그림이 둘 뜨지 않는다: %s = %s · %s"):format(b.pic, tostring(seen[b.pic]), b.tip and b.tip.title or "?"))
	seen[b.pic] = b.tip and b.tip.title or "?"
	table.insert(names, b.pic)
end
local all = table.concat(names, " ")
print("[343] 버프 줄", all)
for _, want in { "bm_exp", "bm_drop", "buff_runepower", "buff_runecurse", "buff_death", "buff_rune" } do
	expect(seen[want] ~= nil, "버프 줄에 " .. want .. " (" .. all .. ")")
end
-- 쿠폰의 버프 그림 = 가방의 쿠폰 그림
eq(Items.goods("bm_exp").icon, "bm_exp", "가방의 경험치 쿠폰 그림이 버프에 그대로")
eq(Items.goods("bm_drop").icon, "bm_drop", "가방의 드롭률 쿠폰 그림이 버프에 그대로")

-- ③ 자료: 쿠폰 · 룬 · 벌칙 · 길드 · 보스 기믹의 버프가 서로 다른 그림을 쓴다
local used = { bm_exp = "경험치 쿠폰", bm_drop = "드롭률 쿠폰", buff_runepower = "룬의 힘", buff_runecurse = "룬의 저주", buff_death = "약해짐", buff_rune = "다음 룬", bm_passxp = "경험치 패스", bm_passdrop = "드롭률 패스" }
for id, b in BUFFS do
	if b.gim and b.icon then
		expect(used[b.icon] == nil, ("버프 %s의 그림 %s가 「%s」와 같다"):format(b.name or id, b.icon, tostring(used[b.icon])))
		used[b.icon] = b.name or id
	end
end
