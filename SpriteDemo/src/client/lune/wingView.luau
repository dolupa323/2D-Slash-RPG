-- 풀려난 검은 날개의 기믹(2026-12-11 S719 — 서버 sim/winggim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · eye(폭풍의 눈): 날개가 화면 위로 솟은 동안(몸은 mobsView가 BossPat.soarAlt만큼 올린다) 방 전체가 검은 보랏빛 폭풍에 잠긴다 — 눈(반폭 r)만 맑다:
--    눈 밖 = 어두운 보랏빛 막 · 옆으로 날리는 바람 줄 · 눈의 양 끝 = 밝은 보랏빛 기둥 줄 · 눈의 바닥 = 밝은 띠. 눈은 화면이 같은 빠르기로 옮기고(벽 안쪽에서 되돌아온다) eyeAt마다 서버의 자리에 맞춘다 ·
--    바 아래 줄 「폭풍의 눈 — t초」 · storm(바람이 침): 맞은 사람마다 보랏빛 조각 · 내가 맞았으면 큰 말 「폭풍 — 눈 밖에 있었다」
--  · crash: 눈의 자리에 보랏빛 · 검은 깃 조각 · 큰 말 「폭풍이 걷혔다 — 검은 날개가 떨어져 휘청인다!」
--  · lane(검은 깃): 깃이 꽂힌 사람의 머리 위에 검은 깃(흔들린다) · 남은 초의 띠 · 지금 바람이 갈 길(날개의 가운데에서 그 사람 쪽으로 벽까지 · 높이 up)의 옅은 보랏빛 띠(사람이 움직이면 따라 바뀐다) ·
--    내가 꽂혔으면 바 아래 줄 「검은 깃 — 동료가 없는 쪽으로 t초」, 아니면 「검은 깃 — 깃이 꽂힌 동료와 다른 쪽으로!」
--  · gust: 그 길을 따라 검은 깃 · 보랏빛 조각 · 말 「검은 깃 바람길 — n명이 휩쓸렸다」 · unlane: 깃을 거둔다
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 남은 초 · {n} = 휩쓸린 사람 수
local floor, max, min = math.floor, math.max, math.min

local WingView = {}
-- 파편(fx.shards)에 넘기는 색 묶음에는 n · l이 꼭 있어야 한다(2026-12-11 S712 검은 뿔의 오류 — rootView.luau 위 줄)
local VIO = { k = 0x232931, d = 0x2d2440, u = 0x4a3a78, n = 0x6a4bc8, l = 0x9d7bff, i = 0xe2d6ff, w = 0xffffff }
local FEATHER = { k = 0x232931, c = 0x393e46, g = 0x515864, n = 0x393e46, l = 0x515864, w = 0xcfd4d8 }
WingView.TONES = { VIO = VIO, FEATHER = FEATHER } -- (시험 261이 본다)
local SKY = 200 -- 폭풍의 막이 바닥에서 위로 덮는 높이(화면은 바닥 위 150까지 보인다)

local function mobOf(bv, id)
	for _, b in bv.list do
		if b.m.id == id then
			return b.m
		end
	end
	return nil
end
local function posOf(m): (number, number)
	return m.x or 0, (m.info and m.info.y) or 0
end
local function hOf(m): number
	local S = m and m.def and m.def.story
	return (S and S.body and S.body[2]) or 70
end

local function fill(s: string, t: { [string]: string }): string
	for k, v in t do
		s = string.gsub(s, "{" .. k .. "}", v)
	end
	return s
end

-- 눈이 떠돈다(서버 sim/winggim.luau Wing.drift와 같은 셈)
local function drift(eye, dt: number)
	eye.x += eye.v * dt
	if eye.x < eye.lo then
		eye.x, eye.v = eye.lo + (eye.lo - eye.x), math.abs(eye.v)
	elseif eye.x > eye.hi then
		eye.x, eye.v = eye.hi - (eye.x - eye.hi), -math.abs(eye.v)
	end
end

-- 검은 깃 하나(머리 위 — 끝이 아래로 · sway = 흔들림)
local function feather(c, x: number, y: number, sway: number)
	local rows = { 1, 2, 3, 3, 4, 4, 4, 3, 3, 2, 1 }
	for j, w in rows do
		local sx = x + floor(sway * (j / #rows) + 0.5)
		c:style(FEATHER.k)
		c:rect(sx - w - 1, y + j, w * 2 + 3, 1)
		c:style(if j <= 2 then FEATHER.g else FEATHER.c)
		c:rect(sx - w, y + j, w * 2 + 1, 1)
		c:style(VIO.l)
		c:rect(sx, y + j, 1, 1) -- 깃대(보랏빛)
	end
	c:style(VIO.i)
	c:rect(x, y + #rows + 1, 1, 2)
end

-- ctx = { words · me = 내 번호 · span() → 방의 안쪽 lo, hi · float(글, x, y) · people() → { { id, x, y, me } … } }
function WingView.new(bv, ctx)
	local sv = { bv = bv, ctx = ctx, floorY = nil, eye = nil, lane = nil, noted = false, last = os.clock() }
	bv.fx.add(1e9, function(c)
		local W = sv.ctx.words or {}
		local now = os.clock()
		local dt = math.clamp(now - sv.last, 0, 0.1)
		sv.last = now
		local fy = sv.floorY
		local text = nil
		local e = sv.eye
		if e and now >= e.till then
			sv.eye, e = nil, nil
		end
		-- 폭풍의 눈
		if e and fy then
			drift(e, dt)
			local lo, hi = e.lo - e.r, e.hi + e.r
			if sv.ctx.span then
				lo, hi = sv.ctx.span()
			end
			local into = min(1, (now - e.at) / 0.6) -- (막이 0.6초에 걸쳐 짙어진다)
			local ex0, ex1 = floor(e.x - e.r), floor(e.x + e.r)
			local top = fy - SKY
			c:alpha(0.34 * into)
			c:style(VIO.d)
			c:rect(lo, top, max(0, ex0 - lo), SKY)
			c:rect(ex1, top, max(0, hi - ex1), SKY)
			-- 옆으로 날리는 바람 줄(눈 밖에서만)
			for j = 0, 13 do
				local y = top + 8 + (j * 37) % (SKY - 12)
				local len = 18 + (j * 13) % 22
				local x = lo + ((now * (160 + j * 9) + j * 71) % max(1, hi - lo))
				if x + len < ex0 or x > ex1 then
					c:alpha(0.5 * into)
					c:style(if j % 3 == 0 then VIO.n else VIO.u)
					c:rect(floor(x), y, len, 1)
				end
			end
			-- 눈의 양 끝 기둥 줄 · 바닥 띠
			c:alpha(0.55 + 0.2 * math.sin(now * 6))
			c:style(VIO.l)
			c:rect(ex0, top, 1, SKY)
			c:rect(ex1 - 1, top, 1, SKY)
			c:alpha(0.7)
			c:style(VIO.i)
			c:rect(ex0, fy - 2, ex1 - ex0, 2)
			c:alpha(0.12)
			c:rect(ex0 + 1, top, max(0, ex1 - ex0 - 2), SKY)
			if W.eyeNote then
				text = fill(W.eyeNote, { t = tostring(math.ceil(max(0, e.till - now))) })
			end
		end
		-- 검은 깃(바람길)
		local mk = sv.lane
		if mk then
			local left = mk.till - now
			if left > 0 then
				local people = if sv.ctx.people then sv.ctx.people() else {}
				local mine = tostring(mk.hero) == tostring(sv.ctx.me)
				local boss = mobOf(sv.bv, mk.mob)
				for _, p in people do
					if tostring(p.id) == tostring(mk.hero) or (p.me and mine) then
						local x, y = floor(p.x), floor(p.y)
						c:alpha(1)
						feather(c, x, y - 62, math.sin(now * 5) * 2)
						-- 남은 초의 띠
						c:style(VIO.k)
						c:rect(x - 13, y - 68, 27, 4)
						c:style(VIO.l)
						c:rect(x - 12, y - 67, max(1, floor(25 * max(0, left / mk.t) + 0.5)), 2)
						-- 지금 바람이 갈 길: 날개의 가운데에서 이 사람 쪽으로 벽까지
						if boss and fy then
							local bx = boss.x or 0
							local side = if math.abs(p.x - bx) < 1 then (if (boss.dir or 1) < 0 then -1 else 1) else (if p.x > bx then 1 else -1)
							local lo, hi = 0, bx + 2000
							if sv.ctx.span then
								lo, hi = sv.ctx.span()
							end
							local x0 = if side > 0 then floor(bx - 10) else lo
							local x1 = if side > 0 then hi else floor(bx + 10)
							c:alpha(0.14 + 0.08 * math.sin(now * 9))
							c:style(VIO.n)
							c:rect(x0, fy - mk.up, max(0, x1 - x0), mk.up)
							c:alpha(0.8)
							c:style(VIO.l)
							c:rect(x0, fy - mk.up, max(0, x1 - x0), 1)
							-- 바람이 가는 쪽을 가리키는 화살 셋
							for a = 0, 2 do
								local ax = floor(bx + side * (40 + a * 26 + (now * 40) % 26))
								if ax > lo and ax < hi then
									c:alpha(0.85)
									c:style(VIO.i)
									c:rect(ax, fy - floor(mk.up / 2), 1, 1)
									c:rect(ax - side, fy - floor(mk.up / 2) - 1, 1, 3)
									c:rect(ax - side * 2, fy - floor(mk.up / 2) - 2, 1, 5)
								end
							end
						end
					end
				end
				if mine and W.laneMe then
					text = text or fill(W.laneMe, { t = tostring(math.ceil(left)) })
				elseif W.laneIn then
					text = text or W.laneIn
				end
			else
				sv.lane = nil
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

function WingView.event(sv, e)
	local bv = sv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		x, y = posOf(m)
		sv.floorY = sv.floorY or y
	end
	if k == "eye" then
		local t = e.t or 9
		sv.eye = { x = e.x or x, v = e.v or 0, r = e.r or 40, lo = e.lo or 0, hi = e.hi or 900, at = os.clock(), till = os.clock() + t }
		sv.lane = nil
		say(sv, "eye", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("boss_boom")
		end
	elseif k == "eyeAt" then
		local ey = sv.eye
		if ey then
			ey.x, ey.v = e.x or ey.x, e.v or ey.v
			if e.t then
				ey.till = os.clock() + e.t
			end
		elseif e.r and e.lo and e.hi and (e.t or 0) > 0 then
			-- 폭풍 중에 「일어나기」로 방에 다시 들어왔다(이 화면이 새로 생겼다): 눈을 지금 자리에서 그린다(2026-12-11 S719 점검)
			sv.eye = { x = e.x or x, v = e.v or 0, r = e.r, lo = e.lo, hi = e.hi, at = os.clock(), till = os.clock() + e.t }
		end
	elseif k == "laneAt" then
		local mk = sv.lane
		if mk and tostring(mk.hero) == tostring(e.hero) then
			mk.till = os.clock() + (e.t or 0)
		elseif (e.t or 0) > 0 then
			-- (위와 같다 — 다시 들어온 사람의 화면에 깃 · 바람길을 그린다)
			sv.lane = { hero = e.hero, mob = e.mob, t = e.T or e.t, till = os.clock() + e.t, up = e.up or 80 }
		end
	elseif k == "calm" then
		sv.eye, sv.lane = nil, nil
	elseif k == "storm" then
		local me = false
		for _, p in (if sv.ctx.people then sv.ctx.people() else {}) do
			for _, id in e.hit or {} do
				if tostring(p.id) == tostring(id) or (p.me and tostring(id) == tostring(sv.ctx.me)) then
					bv.fx.shards(p.x, p.y - 10, 6, VIO, { kind = "mix", up = 50, speed = 80 })
					me = me or p.me == true
				end
			end
		end
		if me then
			say(sv, "out", x, (sv.floorY or y) - 120)
		end
	elseif k == "crash" then
		sv.eye = nil
		local cx = e.x or x
		bv.fx.shards(cx, (sv.floorY or y) - 10, 16, VIO, { kind = "mix", up = 110, speed = 80 })
		bv.fx.shards(cx, (sv.floorY or y) - 10, 10, FEATHER, { kind = "mix", up = 90, speed = 70 })
		say(sv, "crash", cx, (sv.floorY or y) - hOf(m) - 30)
		if bv.sound then
			bv:sound("boss_slam")
		end
	elseif k == "lane" then
		sv.lane = { hero = e.hero, mob = e.mob, t = e.t or 5, till = os.clock() + (e.t or 5), up = e.up or 80 }
		say(sv, "laneIn", x, y - hOf(m) - 30)
	elseif k == "gust" then
		sv.lane = nil
		local bx, side = e.x or x, e.side or 1
		local lo, hi = bx - 900, bx + 900
		if sv.ctx.span then
			lo, hi = sv.ctx.span()
		end
		local fy = sv.floorY or y
		local px = bx
		while (side > 0 and px < hi) or (side < 0 and px > lo) do
			bv.fx.shards(px, fy - 30, 3, VIO, { kind = "dot", up = 30, speed = 90 })
			bv.fx.shards(px, fy - 40, 1, FEATHER, { kind = "mix", up = 40, speed = 70 })
			px += side * 48
		end
		say(sv, "gust", bx + side * 120, fy - 90, { n = tostring(e.n or 0) })
		if bv.sound then
			bv:sound("boss_boom")
		end
	elseif k == "unlane" then
		sv.lane = nil
	end
end

return WingView
