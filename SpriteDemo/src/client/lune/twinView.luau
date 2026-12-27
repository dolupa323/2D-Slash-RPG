-- 쌍둥이 보스(2026-11-14 「쌍둥이 수문장」 — 서버 sim/twingim.luau가 보내는 "Gim" 신호)를 화면에 그린다.
--  · alone: 짝을 잃은 수문장의 머리 위에 물빛 시계 띠(남은 초만큼 줄어든다) + 큰 말 「짝을 잃었다 — 15초 안에!」 · 보스 체력 바 아래 줄에 남은 초(bossView가 bv.twinTill을 읽는다)
--  · revive: 일어선 짝의 자리에 물기둥 · 「다시 일어선다!」 / twinclear: 「…달의 아이. 늦었구나.」
--  2026-11-27 더했다(사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"):
--  · clash(맞부딪히는 물막이): 물러서는 동안 · 웅크린 동안 바닥에 양쪽 벽에서 가운데로 오는 물빛 띠(가운데가 비어 있다 — 뛰어넘을 자리) + 「가운데에서 뛰어넘어라!」 · 달릴 때 띠가 번쩍
--  · clashed: 맞부딪힌 자리에 물보라 · 「맞부딪혔다! 한 무릎을 꿇었다」 / stop: 사람에게 부딪혀 섰다(띠를 거둔다)
--  · lock: 쓰러진 수문장 발밑에 잠그는 자리(물빛 칸)와 머리 위 게이지 · 「수문을 잠그는 중」 / locked: 「수문이 잠겼다 — 다시 일어서지 못한다」(그 뒤 그 자리에 잠긴 표시)
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 초
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local floor, max, min = math.floor, math.max, math.min

local TwinView = {}
local CYAN = { d = 0x128a9e, n = 0x2fd3e6, l = 0xa6f3fb, w = 0xffffff }

local mobOf = Kit.mobOf
local posOf = Kit.posOf
local function hOf(m): number
	return Kit.hOf(m, 60)
end

local function bar(c, x: number, top: number, w: number, f: number, color: number)
	c:alpha(1)
	c:style(0x232931)
	c:rect(floor(x - w / 2 - 1), floor(top - 1), w + 2, 5)
	c:style(0x393e46)
	c:rect(floor(x - w / 2), floor(top), w, 3)
	c:style(color)
	c:rect(floor(x - w / 2), floor(top), max(1, floor(w * max(0, min(1, f)) + 0.5)), 3)
	c:style(CYAN.l)
	c:rect(floor(x - w / 2), floor(top), max(1, floor(w * max(0, min(1, f)) + 0.5)), 1)
end

-- ctx = { words(설계의 gimmick.words) · float(글, x, y) }
function TwinView.new(bv, ctx)
	local tv = { bv = bv, ctx = ctx, alone = nil, till = 0, total = 1, clash = nil, lock = nil, locked = nil }
	bv.fx.add(1e9, function(c)
		local now = os.clock()
		-- 맞부딪히는 물막이: 양쪽 벽에서 가운데로 오는 물빛 띠(가운데 32점은 비운다 — 뛰어넘을 자리)
		local cl = tv.clash
		if cl and now < cl.till then
			local fy = cl.y
			local mid = (cl.l + cl.r) / 2
			local run = cl.phase == "run"
			local blink = run or (cl.till - now < 0.6 and floor(now * 10) % 2 == 0)
			c:alpha(if run then 0.42 else 0.26)
			c:style(if blink then CYAN.l else CYAN.n)
			c:rect(floor(cl.l), fy - 30, max(0, floor(mid - 16 - cl.l)), 30)
			c:rect(floor(mid + 16), fy - 30, max(0, floor(cl.r - mid - 16)), 30)
			-- 가운데의 뛰어넘을 자리: 흰 테두리
			c:alpha(0.9)
			c:style(CYAN.w)
			c:rect(floor(mid - 16), fy - 1, 32, 1)
			c:rect(floor(mid - 16), fy - 31, 1, 30)
			c:rect(floor(mid + 15), fy - 31, 1, 30)
			-- 띠 위의 화살표(가운데를 향한다)
			c:style(CYAN.l)
			for i = 0, 3 do
				local k = (now * 2 + i / 4) % 1
				local lx = cl.l + (mid - 16 - cl.l) * k
				local rx = cl.r - (cl.r - mid - 16) * k
				c:rect(floor(lx), fy - 16, 4, 2)
				c:rect(floor(rx) - 4, fy - 16, 4, 2)
			end
		end
		-- 홀로 남은 쪽의 시계 띠 · 바 아래 줄
		local W = tv.ctx.words or {}
		local m = tv.alone and mobOf(bv, tv.alone)
		local left = tv.till - now
		if m and left > 0 and m.state ~= "dead" and m.state ~= "gone" then
			if W.left then
				tv.noted, bv.note = true, (string.gsub(W.left, "{t}", tostring(math.ceil(left))))
			end
			local x, y = posOf(m)
			bar(c, x, y - hOf(m) - 16, 36, left / tv.total, if left < 5 and (now * 6) % 2 < 1 then CYAN.w else CYAN.n)
		elseif tv.noted then
			tv.noted, bv.note = false, nil
		end
		-- 수문 잠그기: 쓰러진 수문장의 발밑(잠그는 자리) · 머리 위 게이지
		local lk = tv.lock
		local fm = lk and mobOf(bv, lk.mob)
		if lk and fm and tv.alone then
			local x, y = posOf(fm)
			local r = lk.r
			c:alpha(0.22 + 0.1 * math.sin(now * 6))
			c:style(CYAN.n)
			c:rect(floor(x - r), y - 26, floor(r * 2), 26)
			c:alpha(0.9)
			c:style(CYAN.l)
			c:rect(floor(x - r), y - 1, floor(r * 2), 1)
			bar(c, x, y - 40, 40, lk.p, CYAN.l)
		end
		-- 잠긴 수문장: 그 자리에 잠긴 표시(쇠고리)
		local lm = tv.locked and mobOf(bv, tv.locked)
		if lm and lm.state ~= "gone" then
			local x, y = posOf(lm)
			c:alpha(0.95)
			c:style(CYAN.l)
			c:rect(floor(x - 5), y - 34, 10, 7)
			c:rect(floor(x - 3), y - 39, 1, 5)
			c:rect(floor(x + 2), y - 39, 1, 5)
			c:rect(floor(x - 3), y - 40, 6, 1)
			c:style(CYAN.d)
			c:rect(floor(x - 1), y - 32, 2, 3)
		end
	end)
	return tv
end

local function say(tv, key: string, x: number, y: number, t: number?)
	local W = tv.ctx.words or {}
	local text = W[key]
	if text and tv.ctx.float then
		if t then
			text = string.gsub(text, "{t}", tostring(math.ceil(t)))
		end
		tv.ctx.float(text, x, y)
	end
end

function TwinView.event(tv, e)
	local bv = tv.bv
	local k = e.k
	if k == "alone" then
		tv.alone, tv.total, tv.till = e.mob, max(0.1, e.T or e.t or 15), os.clock() + (e.t or 15) -- (T = 전체 초: 되살아나 다시 받은 것 — S870)
		tv.clash = nil
		bv.twinTill = tv.till -- (bossView의 바 아래 줄)
		local m = mobOf(bv, e.mob)
		local fm = mobOf(bv, e.down)
		local r = (fm and fm.def and fm.def.story and fm.def.story.gimmick and fm.def.story.gimmick.lock and fm.def.story.gimmick.lock.r) or 30
		tv.lock = if e.down then { mob = e.down, p = 0, r = r } else nil
		if m then
			local x, y = posOf(m)
			say(tv, "alone", x, y - hOf(m) - 30, e.t)
		end
	elseif k == "revive" then
		tv.alone, tv.till, tv.lock = nil, 0, nil
		bv.twinTill = nil
		local m = mobOf(bv, e.mob)
		if m then
			local x, y = posOf(m)
			bv.fx.shards(x, y - 10, 10, CYAN, { kind = "dot", up = 90, speed = 80 })
			say(tv, "revive", x, y - hOf(m) - 30)
		end
		if bv.sound then
			bv:sound("bs_sluicekeeper_g_revive") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	elseif k == "twinclear" then
		tv.alone, tv.till, tv.lock, tv.clash = nil, 0, nil, nil
		bv.twinTill = nil
		local m = mobOf(bv, e.mob)
		if m then
			local x, y = posOf(m)
			say(tv, "clear", x, y - hOf(m) - 30)
		end
	elseif k == "clash" then
		local a = mobOf(bv, e.mob)
		local y = if a then select(2, posOf(a)) else 176
		local left = if e.phase == "run" then 1.2 else (e.t or 2.6)
		tv.clash = { phase = e.phase, l = e.l or 0, r = e.r or 768, y = y, till = os.clock() + left }
		if e.phase == "back" and a then
			local x = ((e.l or 0) + (e.r or 768)) / 2
			say(tv, "clash", x, y - hOf(a) - 34)
		end
	elseif k == "stop" then
		tv.clash = nil
	elseif k == "clashed" then
		tv.clash = nil
		local a = mobOf(bv, e.mob)
		local y = if a then select(2, posOf(a)) else 176
		bv.fx.shards(e.x or 0, y - 24, 16, CYAN, { kind = "dot", up = 110, speed = 110 })
		say(tv, "clashed", e.x or 0, y - (if a then hOf(a) else 60) - 34, e.t)
		if bv.sound then
			bv:sound("bs_sluicekeeper_g_clashed") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "lock" then
		if tv.lock and tv.lock.mob == e.mob then
			tv.lock.p = e.p or 0
		end
		local m = mobOf(bv, e.mob)
		if m and not tv.lockSaid then
			tv.lockSaid = true
			local x, y = posOf(m)
			say(tv, "locking", x, y - 54)
		end
	elseif k == "locked" then
		tv.lock, tv.alone, tv.till, tv.locked, tv.lockSaid = nil, nil, 0, e.mob, nil
		bv.twinTill = nil
		local m = mobOf(bv, e.mob)
		if m then
			local x, y = posOf(m)
			if not e.again then
				bv.fx.shards(x, y - 20, 12, CYAN, { kind = "dot", up = 80, speed = 70 })
			end
			say(tv, "locked", x, y - 54)
		end
		if bv.sound then
			bv:sound("bs_sluicekeeper_g_locked") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	end
end

return TwinView
