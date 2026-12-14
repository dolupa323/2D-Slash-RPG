-- 묵은 세머리의 기믹 「세 머리 꺾기」(2026-11-14 — 서버 sim/headsgim.luau가 보내는 "Gim" 신호)를 화면에 그린다.
--  2026-11-27 다시(헛친 머리 — 사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"):
--  · 보스 체력 바 아래 줄(bv.note): 평소 「공격을 헛치게 하면 그 머리가 드러난다」 → 드러나면 「앞 머리 드러남 · 3초」 → 하나를 꺾으면 「남은 머리 · 27초」 → 셋 다 꺾으면 「쓰러졌다 · 12초」
--  · gape: 큰 말 「앞 머리가 드러났다 — 꺾어라!」 + 세머리 위에 연두 게이지(그 머리를 꺾기까지 · 남은 시간 띠)와 꺾인 머리 셋의 칸
--  · 큰 말: broke 「앞 머리를 꺾었다!」 · all 「세 머리를 모두 꺾었다!」 · regrow 「꺾인 머리가 다시 고개를 든다」 · last 「세 머리가 성 쪽을 보며 고개를 떨군다」
--  말은 설계의 gimmick.words(영문은 lang)
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local floor, max, min = math.floor, math.max, math.min

local HeadsView = {}
local LIME = { d = 0x5f9a14, n = 0xb6f03a, l = 0xe6ffa6, w = 0xffffff }

local mobOf = Kit.mobOf
local function hOf(m): number
	return Kit.hOf(m, 60)
end
local function nameOf(W, k: number?): string
	return (W.names or {})[k or 1] or ""
end

-- ctx = { words(설계의 gimmick.words) · float(글, x, y) }
function HeadsView.new(bv, ctx)
	local hv = { bv = bv, ctx = ctx, till = 0, slumpTill = 0, gape = nil, broken = { false, false, false }, mob = nil }
	bv.fx.add(1e9, function(c)
		local W = hv.ctx.words or {}
		local now = os.clock()
		local text
		local g = hv.gape
		if g and now >= g.till then
			hv.gape, g = nil, nil
		end
		if hv.slumpTill > now and W.down then
			text = string.gsub(W.down, "{t}", tostring(math.ceil(hv.slumpTill - now)))
		elseif g and W.gapeLeft then
			text = string.gsub(W.gapeLeft, "{name}", nameOf(W, g.head))
			text = string.gsub(text, "{t}", tostring(math.ceil(g.till - now)))
		elseif hv.till > now and W.left then
			text = string.gsub(W.left, "{t}", tostring(math.ceil(hv.till - now)))
		else
			text = W.target
		end
		bv.note = text
		-- 세머리 위: 머리 셋의 칸(꺾인 것 = 채움) · 드러난 머리의 게이지와 남은 시간
		local m = hv.mob and mobOf(bv, hv.mob)
		if m and (g or hv.till > now) and m.state ~= "dead" and m.state ~= "gone" then
			local x, y = m.x or 0, (m.info and m.info.y) or 0
			local top = y - hOf(m) - 22
			for i = 1, 3 do
				local bx = floor(x - 22 + (i - 1) * 16)
				c:alpha(1)
				c:style(0x232931)
				c:rect(bx, top - 10, 12, 7)
				c:style(if hv.broken[i] then LIME.n elseif g and g.head == i then LIME.w else 0x393e46)
				c:rect(bx + 1, top - 9, 10, 5)
			end
			if g then
				local w = 48
				c:style(0x232931)
				c:rect(floor(x - w / 2 - 1), top - 1, w + 2, 6)
				c:style(0x393e46)
				c:rect(floor(x - w / 2), top, w, 4)
				c:style(LIME.n)
				c:rect(floor(x - w / 2), top, max(1, floor(w * max(0, min(1, g.f)) + 0.5)), 3)
				c:style(LIME.l)
				c:rect(floor(x - w / 2), top + 3, max(1, floor(w * max(0, min(1, (g.till - now) / max(0.1, g.t))) + 0.5)), 1)
			end
		end
	end)
	return hv
end

local function say(hv, text: string?, m)
	if text and m and hv.ctx.float then
		hv.ctx.float(text, m.x or 0, ((m.info and m.info.y) or 0) - hOf(m) - 30)
	end
end

function HeadsView.event(hv, e)
	local W = hv.ctx.words or {}
	local m = mobOf(hv.bv, e.mob)
	hv.mob = e.mob
	local k = e.k
	if k == "gape" then
		hv.gape = { head = e.head or 1, t = e.t or 4, till = os.clock() + (e.t or 4), f = e.f or 0 }
		say(hv, W.gape and (string.gsub(W.gape, "{name}", nameOf(W, e.head))), m)
		if hv.bv.sound then
			hv.bv:sound("bs_olddragon_g_gape") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "shut" then
		hv.gape = nil
	elseif k == "broke" then
		hv.broken[e.head or 1] = true
		hv.gape = nil
		hv.till = os.clock() + (e.t or 30)
		say(hv, W.broke and (string.gsub(W.broke, "{name}", nameOf(W, e.head))), m)
		if hv.bv.sound then
			hv.bv:sound("bs_olddragon_g_broke") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "all" then
		hv.broken = { true, true, true }
		hv.gape, hv.till, hv.slumpTill = nil, 0, os.clock() + (e.t or 12)
		say(hv, W.all, m)
		if hv.bv.sound then
			hv.bv:sound("bs_olddragon_g_all") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_down)
		end
	elseif k == "regrow" then
		hv.broken, hv.gape, hv.till = { false, false, false }, nil, 0
		say(hv, W.regrow, m)
	elseif k == "up" then
		hv.broken, hv.gape, hv.till, hv.slumpTill = { false, false, false }, nil, 0, 0
	elseif k == "last" then
		hv.gape, hv.till, hv.slumpTill = nil, 0, 0
		say(hv, W.last, m)
	end
end

return HeadsView
