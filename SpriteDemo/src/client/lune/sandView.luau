-- 모래에 묻힌 검은 꼬리의 기믹(2026-12-03 — 서버 sim/sandgim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · 물길 돌 둘(방 양쪽 끝 — 늘 보인다): 샘이 마른 동안(dry)은 물길이 마른 모래빛 · 밟은 돌은 물빛으로 빛나고 위에 찬 몫의 띠 · 바 아래 줄 「샘이 마른다 — 양쪽 물길 돌을 함께 밟아라 n초」
--  · wet: 두 돌에서 물이 솟는다(물빛 조각) · 큰 말 「물이 돌아왔다 — 꼬리가 드러났다!」 · flood: 사람마다 모래 조각 · 큰 말 「샘이 말랐다 — 바닥이 꺼진다!」
--  · mark: 표식이 붙은 사람의 머리 위에 검은 모래 고리(남은 초의 띠 — 그 사람을 따라간다) · 내가 붙었으면 바 아래 줄 「검은 모래 표식 — 동료에게서 떨어져라 n초」
--  · spike: 그 자리에 검은 가시 조각 · unmark: 표식을 거둔다
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 남은 초 · {n} · {need} = 밟은 돌 · 필요한 돌
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local Format = require(game:GetService("ReplicatedStorage").shared.lune.ui.format) -- 글 속의 {이름} 채우기(한 곳)
local floor, max, min = math.floor, math.max, math.min

local SandView = {}
local SAND = { k = 0x232931, c = 0x393e46, g = 0x515864, d = 0x9a8f80, n = 0xbfb4a2, l = 0xddd4c4, w = 0xffffff }
local WATER = { d = 0x3f9a94, n = 0x86d2c6, l = 0xd8f4ee, w = 0xffffff }
local GOLD = { d = 0xb8862a, n = 0xf6c062, l = 0xffe7a3, w = 0xffffff }

local mobOf = Kit.mobOf
local posOf = Kit.posOf
local hOf = Kit.hOf

local fill = Format.fill

-- ctx = { words · stones = { 왼 x, 오른 x } · r(돌의 반폭) · float(글, x, y) · me = 내 번호 · people() → { { id, x, y, me } … } }
function SandView.new(bv, ctx)
	local sv = { bv = bv, ctx = ctx, floorY = nil, dry = nil, on = {}, n = 0, need = 2, mark = nil, noted = false }
	bv.fx.add(1e9, function(c)
		local W = sv.ctx.words or {}
		local now = os.clock()
		local fy = sv.floorY
		local text = nil
		local dry = sv.dry
		if dry and now >= dry.till then
			sv.dry, dry = nil, nil
		end
		-- 물길 돌 둘
		if fy then
			for i, sx in sv.ctx.stones or {} do
				local x = floor(sx)
				local lit = dry ~= nil and sv.on[i] == true
				-- 돌(둥근 모래 돌 — 가운데 물길)
				c:alpha(1)
				c:style(SAND.k)
				c:rect(x - 10, fy - 10, 21, 10)
				c:rect(x - 8, fy - 12, 17, 2)
				c:style(SAND.d)
				c:rect(x - 9, fy - 9, 19, 8)
				c:rect(x - 7, fy - 11, 15, 2)
				c:style(SAND.n)
				c:rect(x - 7, fy - 9, 15, 3)
				-- 물길(활 무늬처럼 휜 홈)
				local ch = if dry == nil then WATER.n elseif lit then WATER.l else SAND.g
				c:style(ch)
				c:rect(x - 5, fy - 6, 11, 1)
				c:rect(x - 6, fy - 7, 1, 1)
				c:rect(x + 6, fy - 7, 1, 1)
				c:rect(x, fy - 9, 1, 5)
				if dry then
					-- 밟을 자리(반폭 r)의 띠 · 밟았으면 물빛이 오른다
					local r = sv.ctx.r or 24
					c:alpha(if lit then 0.28 + 0.06 * math.sin(now * 8) else 0.12)
					c:style(if lit then WATER.n else SAND.l)
					c:rect(x - r, fy - 40, r * 2, 40)
					c:alpha(0.95)
					c:style(if lit then WATER.l else SAND.l)
					c:rect(x - r, fy - 1, r * 2, 1)
					if lit then
						c:alpha(0.9)
						c:style(WATER.n)
						for j = 0, 2 do
							local up = (now * 30 + j * 7) % 18
							c:rect(x - 3 + j * 3, floor(fy - 12 - up), 1, 2)
						end
					end
				end
			end
			-- 찬 몫의 띠(두 돌 사이 가운데 — 바의 아래 줄 글과 함께)
			if dry then
				c:alpha(1)
				c:style(SAND.k)
				local st = sv.ctx.stones or {}
				for i, sx in st do
					local x = floor(sx)
					c:style(SAND.k)
					c:rect(x - 13, fy - 50, 27, 6)
					c:style(WATER.n)
					c:rect(x - 12, fy - 49, max(0, floor(25 * min(1, sv.n) + 0.5)), 2)
					c:style(GOLD.n)
					c:rect(x - 12, fy - 47, max(1, floor(25 * max(0, (dry.till - now) / dry.t) + 0.5)), 2)
					if sv.on[i] then
						c:style(WATER.w)
						c:rect(x - 1, fy - 55, 3, 3)
					end
				end
				if W.dryNote then
					text = fill(W.dryNote, { t = tostring(math.ceil(max(0, dry.till - now))), n = tostring(sv.count or 0), need = tostring(sv.need) })
				end
			end
		end
		-- 검은 모래 표식
		local mk = sv.mark
		if mk then
			local left = mk.till - now
			if left > 0 then
				local people = if sv.ctx.people then sv.ctx.people() else {}
				for _, p in people do
					if tostring(p.id) == tostring(mk.hero) or (p.me and tostring(mk.hero) == tostring(sv.ctx.me)) then
						local x, y = floor(p.x), floor(p.y)
						-- 머리 위의 검은 모래 고리(돌아가는 점 여덟) · 가운데 금빛 점
						for j = 0, 7 do
							local a = now * 3 + j * 0.785
							c:alpha(0.95)
							c:style(if j % 2 == 0 then SAND.k else SAND.g)
							c:rect(floor(x + math.cos(a) * 7), floor(y - 46 + math.sin(a) * 3), 2, 2)
						end
						c:style(GOLD.n)
						c:rect(x - 1, y - 47, 3, 3)
						-- 남은 초의 띠
						c:style(SAND.k)
						c:rect(x - 13, y - 56, 27, 4)
						c:style(GOLD.n)
						c:rect(x - 12, y - 55, max(1, floor(25 * max(0, left / mk.t) + 0.5)), 2)
						-- 맞는 자리(반폭 r)의 바닥 띠
						c:alpha(0.18 + 0.08 * math.sin(now * 10))
						c:style(SAND.k)
						c:rect(x - mk.r, y - 4, mk.r * 2, 4)
						if p.me and W.markMe then
							text = text or fill(W.markMe, { t = tostring(math.ceil(left)) })
						end
					end
				end
			else
				sv.mark = nil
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

local function isMe(sv, id): boolean
	return id ~= nil and tostring(id) == tostring(sv.ctx.me)
end

function SandView.event(sv, e)
	local bv = sv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		x, y = posOf(m)
		sv.floorY = sv.floorY or y
	end
	if k == "dry" then
		sv.dry = { t = e.t or 10, till = os.clock() + (e.t or 10) }
		sv.on, sv.n, sv.count, sv.need = {}, 0, 0, e.need or 2
		if e.stones then
			sv.ctx.stones = e.stones
		end
		sv.ctx.r = e.r or sv.ctx.r
		say(sv, "dry", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blacktail_g_dry") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_boom)
		end
	elseif k == "spring" then
		if not sv.dry and (e.t or 0) > 0 then
			-- 샘이 마르는 중에 「일어나기」로 방에 다시 들어왔다(이 화면이 새로 생겼다): 남은 초로 다시 그린다(2026-12-11 S719 점검 — 날개와 같은 실수)
			sv.dry = { t = e.T or e.t, till = os.clock() + e.t }
			sv.on, sv.n, sv.count, sv.need = {}, 0, 0, e.need or 2
		end
		if sv.dry then
			sv.on, sv.n, sv.need = e.on or {}, e.n or 0, e.need or sv.need
			local cnt = 0
			for _, v in sv.on do
				if v then
					cnt += 1
				end
			end
			sv.count = cnt
			if e.t then
				sv.dry.till = os.clock() + e.t
			end
		end
	elseif k == "wet" then
		sv.dry = nil
		for _, sx in sv.ctx.stones or {} do
			bv.fx.shards(sx, (sv.floorY or y) - 10, 14, WATER, { kind = "dot", up = 120, speed = 70 })
		end
		say(sv, "wet", x, y - hOf(m) - 30)
	elseif k == "flood" then
		sv.dry = nil
		for _, p in (if sv.ctx.people then sv.ctx.people() else {}) do
			bv.fx.shards(p.x, p.y - 6, 10, SAND, { kind = "dot", up = 60, speed = 90 })
		end
		say(sv, "flood", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blacktail_g_flood") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "mark" then
		sv.mark = { hero = e.hero, t = e.T or e.t or 4, till = os.clock() + (e.t or 4), r = e.r or 40 }
		if isMe(sv, e.hero) then
			say(sv, "markIn", x, y - hOf(m) - 30)
		end
	elseif k == "spike" then
		sv.mark = nil
		bv.fx.shards(e.x or x, (e.y or y) - 8, 14, SAND, { kind = "mix", up = 130, speed = 60 })
		bv.fx.shards(e.x or x, (e.y or y) - 8, 6, GOLD, { kind = "dot", up = 100, speed = 50 })
		if bv.sound then
			bv:sound("bs_blacktail_g_mark") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "unmark" then
		sv.mark = nil
	end
end

return SandView
