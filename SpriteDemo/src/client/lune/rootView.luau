-- 깨어난 검은 뿔의 기믹(2026-12-10 S710 — 서버 sim/rootgim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · 뿌리 자리 셋(sprouts — 늘 보인다: 바닥의 잘린 뿌리 그루터기): 뿔이 울부짖는 동안(bind)은 그 자리에서 뿌리가 솟고(붉은 금) · 밟을 자리(반폭 r)의 띠 · 위에 찬 몫의 띠 ·
--    감긴 뿌리는 붉게 빛나며 위로 감아 오른다 · 바 아래 줄 「뿌리 다시 감기 — 뿌리 n/need · t초」
--  · bound: 세 뿌리에서 붉은 조각 · 큰 말 「뿌리가 뿔을 다시 감았다 — 검은 뿔이 휘청인다!」 · cry: 사람마다 검은 잎 조각 · 큰 말 「검은 울음 — 뿌리가 끊겼다!」
--  · brand: 낙인이 붙은 사람의 머리 위에 붉은 낙인(돌아가는 점 여덟 · 가운데 흰 점 · 남은 초의 띠 — 그 사람을 따라간다) · 발밑에 터질 자리(반폭 r)의 붉은 띠 ·
--    내가 붙었으면 바 아래 줄 「붉은 낙인 — 동료와 함께 맞아라 n초」, 아니면 「붉은 낙인 — 낙인 찍힌 동료 곁으로 모여라!」
--  · burst: 그 자리에 붉은 조각 · 검은 잎 조각 · 말 「붉은 낙인 — n명이 나눠 맞았다」 · unbrand: 낙인을 거둔다
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 남은 초 · {n} · {need} = 감긴 뿌리 · 필요한 뿌리(burst의 {n} = 나눠 맞은 사람 수)
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local Format = require(game:GetService("ReplicatedStorage").shared.lune.ui.format) -- 글 속의 {이름} 채우기(한 곳)
local floor, max, min = math.floor, math.max, math.min

local RootView = {}
-- 파편(fx.shards · fx.rise)에 넘기는 색 묶음은 n(조각 셋 중 둘) · l(셋 중 하나)이 꼭 있어야 한다 — 2026-12-11 S712: ROOT에 n이 · LEAF에 l이 없어
--  뿌리가 솟을 때(bind)와 뿌리가 끊길 때(cry)의 조각 색이 비어 Play에서 매 장 「canvas:60 rshift … got nil」 오류가 났다(사용자 "오류가 몇개가터지는거야")
local ROOT = { k = 0x232931, c = 0x393e46, g = 0x515864, r = 0x5a3530, m = 0x7a4a3a, n = 0x7a4a3a, l = 0x9c6a4c, w = 0xffffff }
local RED = { d = 0x8e1e2a, n = 0xe0443a, l = 0xffb09a, w = 0xffffff }
local LEAF = { k = 0x232931, c = 0x393e46, g = 0x515864, d = 0x232931, n = 0x393e46, l = 0xe0443a, w = 0xffb09a } -- 검은 잎(셋 중 둘) · 붉은 잎(셋 중 하나)
RootView.TONES = { ROOT = ROOT, RED = RED, LEAF = LEAF } -- (시험 260이 본다)

local mobOf = Kit.mobOf
local posOf = Kit.posOf
local hOf = Kit.hOf

local fill = Format.fill

-- 잘린 뿌리 그루터기(늘) · 솟은 뿌리(울부짖는 동안 — up = 솟은 높이 · lit = 감겼다)
local function stump(c, x: number, fy: number, up: number, lit: boolean, now: number)
	c:alpha(1)
	c:style(ROOT.k)
	c:rect(x - 9, fy - 5, 19, 5)
	c:style(ROOT.r)
	c:rect(x - 8, fy - 4, 17, 4)
	c:style(ROOT.m)
	c:rect(x - 6, fy - 4, 13, 2)
	c:style(ROOT.l)
	c:rect(x - 4, fy - 4, 9, 1)
	-- 잘린 자리의 나이테(검은 진)
	c:style(ROOT.k)
	c:rect(x - 2, fy - 4, 5, 1)
	if up <= 0 then
		return
	end
	-- 솟은 뿌리: 굵은 줄기가 위로 휘어 오른다(감기면 붉은 금이 빛난다)
	local h = floor(up)
	for j = 0, h - 1, 1 do
		local sway = floor(math.sin(j * 0.35 + now * (if lit then 0 else 2)) * 2 + 0.5)
		local w = max(2, 6 - floor(j / 6))
		c:style(ROOT.k)
		c:rect(x - floor(w / 2) - 1 + sway, fy - 5 - j, w + 2, 1)
		c:style(if j % 7 == 3 then ROOT.l else ROOT.m)
		c:rect(x - floor(w / 2) + sway, fy - 5 - j, w, 1)
		if lit and j % 5 ~= 0 then
			c:style(if j % 2 == 0 then RED.n else RED.l)
			c:rect(x + sway, fy - 5 - j, 1, 1)
		end
	end
end

-- ctx = { words · sprouts = { x … } · r(뿌리 자리의 반폭) · hold · float(글, x, y) · me = 내 번호 · people() → { { id, x, y, me } … } }
function RootView.new(bv, ctx)
	local sv = { bv = bv, ctx = ctx, floorY = nil, bind = nil, on = {}, n = {}, done = 0, need = 1, brand = nil, noted = false }
	bv.fx.add(1e9, function(c)
		local W = sv.ctx.words or {}
		local now = os.clock()
		local fy = sv.floorY
		local text = nil
		local b = sv.bind
		if b and now >= b.till then
			sv.bind, b = nil, nil
		end
		-- 뿌리 자리 셋
		if fy then
			local r = sv.ctx.r or 24
			for i, sx in sv.ctx.sprouts or {} do
				local x = floor(sx)
				local f = (b and sv.n[i]) or 0
				local lit = b ~= nil and f >= 1
				local up = if b then 14 + floor(26 * min(1, f)) else 0
				stump(c, x, fy, up, lit, now)
				if b then
					-- 밟을 자리(반폭 r)의 띠 · 누가 섰으면 붉은빛이 오른다
					local on = sv.on[i] == true
					c:alpha(if lit then 0.3 elseif on then 0.26 + 0.06 * math.sin(now * 8) else 0.12)
					c:style(if lit or on then RED.n else ROOT.l)
					c:rect(x - r, fy - 40, r * 2, 40)
					c:alpha(0.95)
					c:style(if lit or on then RED.l else ROOT.l)
					c:rect(x - r, fy - 1, r * 2, 1)
					-- 찬 몫의 띠
					c:alpha(1)
					c:style(ROOT.k)
					c:rect(x - 13, fy - 56, 27, 6)
					c:style(if lit then RED.l else RED.n)
					c:rect(x - 12, fy - 55, max(0, floor(25 * min(1, f) + 0.5)), 2)
					c:style(ROOT.l)
					c:rect(x - 12, fy - 53, max(1, floor(25 * max(0, (b.till - now) / b.t) + 0.5)), 2)
					if lit then
						c:style(RED.w)
						c:rect(x - 1, fy - 61, 3, 3)
					end
				end
			end
			if b and W.bindNote then
				text = fill(W.bindNote, { t = tostring(math.ceil(max(0, b.till - now))), n = tostring(sv.done), need = tostring(sv.need) })
			end
		end
		-- 붉은 낙인
		local mk = sv.brand
		if mk then
			local left = mk.till - now
			if left > 0 then
				local people = if sv.ctx.people then sv.ctx.people() else {}
				local mine = tostring(mk.hero) == tostring(sv.ctx.me)
				for _, p in people do
					if tostring(p.id) == tostring(mk.hero) or (p.me and mine) then
						local x, y = floor(p.x), floor(p.y)
						-- 머리 위의 붉은 낙인(돌아가는 점 여덟) · 가운데 흰 점
						for j = 0, 7 do
							local a = now * 3 + j * 0.785
							c:alpha(0.95)
							c:style(if j % 2 == 0 then RED.n else RED.d)
							c:rect(floor(x + math.cos(a) * 8), floor(y - 46 + math.sin(a) * 3), 2, 2)
						end
						c:style(RED.w)
						c:rect(x - 1, y - 47, 3, 3)
						-- 남은 초의 띠
						c:style(ROOT.k)
						c:rect(x - 13, y - 56, 27, 4)
						c:style(RED.n)
						c:rect(x - 12, y - 55, max(1, floor(25 * max(0, left / mk.t) + 0.5)), 2)
						-- 터질 자리(반폭 r)의 바닥 띠 — 이 안으로 모인다
						c:alpha(0.2 + 0.1 * math.sin(now * 10))
						c:style(RED.n)
						c:rect(x - mk.r, y - 6, mk.r * 2, 6)
						c:alpha(0.9)
						c:style(RED.l)
						c:rect(x - mk.r, y - 1, 1, 1)
						c:rect(x + mk.r - 1, y - 1, 1, 1)
						c:rect(x - mk.r, y - 7, 1, 6)
						c:rect(x + mk.r - 1, y - 7, 1, 6)
					end
				end
				if mine and W.brandMe then
					text = text or fill(W.brandMe, { t = tostring(math.ceil(left)) })
				elseif W.brandIn then
					text = text or W.brandIn
				end
			else
				sv.brand = nil
			end
		end
		if text then
			sv.noted, bv.note = true, text
		elseif sv.noted then
			sv.noted, bv.note = false, nil
		end
	end)
	return sv
end

local function say(sv, key: string, x: number, y: number, t: { [string]: string }?)
	local W = sv.ctx.words or {}
	local s = W[key]
	if s and sv.ctx.float then
		sv.ctx.float(fill(s, t or {}), x, y)
	end
end

function RootView.event(sv, e)
	local bv = sv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		x, y = posOf(m)
		sv.floorY = sv.floorY or y
	end
	if k == "bind" then
		sv.bind = { t = e.t or 10, till = os.clock() + (e.t or 10) }
		sv.on, sv.n, sv.done, sv.need = {}, {}, 0, e.need or 1
		if e.sprouts then
			sv.ctx.sprouts = e.sprouts
		end
		sv.ctx.r = e.r or sv.ctx.r
		for _, sx in sv.ctx.sprouts or {} do
			bv.fx.shards(sx, (sv.floorY or y) - 6, 8, ROOT, { kind = "mix", up = 70, speed = 50 })
		end
		say(sv, "bind", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blackhorn_g_bind") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_boom)
		end
	elseif k == "roots" then
		if not sv.bind and (e.t or 0) > 0 then
			-- 뿌리 감기 중에 「일어나기」로 방에 다시 들어왔다(이 화면이 새로 생겼다): 남은 초로 다시 그린다(2026-12-11 S719 점검 — 날개와 같은 실수)
			sv.bind = { t = e.T or e.t, till = os.clock() + e.t }
			sv.on, sv.n, sv.done, sv.need = {}, {}, 0, e.need or 1
		end
		if sv.bind then
			sv.on, sv.n, sv.done, sv.need = e.on or {}, e.n or {}, e.done or 0, e.need or sv.need
			if e.t then
				sv.bind.till = os.clock() + e.t
			end
		end
	elseif k == "bound" then
		sv.bind = nil
		for _, sx in sv.ctx.sprouts or {} do
			bv.fx.shards(sx, (sv.floorY or y) - 20, 12, RED, { kind = "dot", up = 120, speed = 70 })
		end
		say(sv, "bound", x, y - hOf(m) - 30)
	elseif k == "cry" then
		sv.bind = nil
		for _, p in (if sv.ctx.people then sv.ctx.people() else {}) do
			bv.fx.shards(p.x, p.y - 10, 10, LEAF, { kind = "mix", up = 70, speed = 90 })
		end
		say(sv, "cry", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blackhorn_g_cry") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "brand" then
		sv.brand = { hero = e.hero, t = e.T or e.t or 5, till = os.clock() + (e.t or 5), r = e.r or 48 }
		say(sv, "brandIn", x, y - hOf(m) - 30)
	elseif k == "burst" then
		sv.brand = nil
		bv.fx.shards(e.x or x, (e.y or y) - 10, 16, RED, { kind = "mix", up = 120, speed = 70 })
		bv.fx.shards(e.x or x, (e.y or y) - 10, 8, LEAF, { kind = "mix", up = 90, speed = 60 })
		say(sv, "burst", e.x or x, (e.y or y) - 60, { n = tostring(e.n or 1) })
		if bv.sound then
			bv:sound("bs_blackhorn_g_burst") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "unbrand" then
		sv.brand = nil
	end
end

return RootView
