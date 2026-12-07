-- 「달의 계승자」 — 살라맨더 파공권의 화면 깨짐은 쓴 사람의 화면에만(2026-12-08 사용자 "살라맨더 광역기 주먹으로 화면부수는거 자기한테만 보여야하는데 맵에있는 모두에게 보여버려 버그야").
--  보는 것: 같은 맵의 다른 사람이 쓴 파공권 → 내 화면에 어두운 유리 · 금 · 주먹 자국 · 조각 · 주황 빛이 없다(맞은 적마다의 불기둥은 있다) · 내가 쓴 것 → 모두 있다 · 적은 둘 다 맞는다.
local Kit = req("ReplicatedStorage/shared/lune/kits/salamander")
local ev = nil
for _, sk in Kit.skills do
	if sk.id == "sl_wyrm" then
		ev = sk.segs[1].ev[4]
	end
end
expect(ev ~= nil, "파공권(sl_wyrm)의 주먹 4째 장 그림이 있다")

local function cast(own: boolean)
	local adds, plays, shards, hurts, timers = 0, {}, 0, 0, {}
	local tone = { d = 0x220000, n = 0x882200, l = 0xff8800, w = 0xffffff }
	local mobs = { { x = 300, y = 200, h = 16 }, { x = 500, y = 200, h = 16, boss = true } }
	local g = {
		own = own, x = 200, y = 200, dir = 1, tone = tone, s = {}, cam = { x = 0, y = 0 },
		rnd = function() return 0.5 end,
		fx = {
			add = function() adds += 1 end,
			shards = function() shards += 1 end,
		},
		play = function(who) table.insert(plays, who) end,
		after = function(d, fn) table.insert(timers, { d, fn }) end,
		stop = function() end, shake = function() end, invert = function() end,
		mobs = function() return mobs end,
		hurt = function() hurts += 1 end,
	}
	ev(g)
	table.sort(timers, function(a, b) return a[1] < b[1] end)
	for _, t in timers do
		t[2]()
	end
	return adds, plays, shards, hurts
end

local addsMine, playsMine, shardsMine, hurtsMine = cast(true)
local addsOther, playsOther, shardsOther, hurtsOther = cast(false)
eq(hurtsMine, 2, "내가 쓴 파공권: 맵의 적 둘이 맞는다")
eq(hurtsOther, 2, "남이 쓴 파공권도 판정은 그대로(적 둘)")
expect(table.find(playsMine, "pfx_sl_fistprint") ~= nil, "내가 쓴 것: 화면 가운데에 주먹 자국")
eq(table.find(playsOther, "pfx_sl_fistprint"), nil, "남이 쓴 것: 내 화면에 주먹 자국이 없다")
-- 불기둥(적마다 하나 = fx.add 둘) · 불티(적마다 하나 = shards 둘)는 둘 다 · 화면 그림(어두운 유리 · 조각 · 주황 빛 = fx.add 셋 · 가운데 불티 하나)은 내 것에만
eq(addsOther, 2, "남이 쓴 것: 그림은 맞은 적마다의 불기둥 둘뿐 (" .. addsOther .. ")")
eq(addsMine, addsOther + 3, "내가 쓴 것: 화면 그림 셋(어두운 유리 · 깨진 조각 · 주황 빛)이 더 있다 (" .. addsMine .. ")")
eq(shardsOther, 2, "남이 쓴 것: 적마다의 불티만")
eq(shardsMine, 3, "내가 쓴 것: 화면 가운데 불티가 하나 더")
