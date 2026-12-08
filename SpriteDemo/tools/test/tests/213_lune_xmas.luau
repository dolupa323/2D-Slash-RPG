-- 크리스마스(2026-11-28 — 공방 js/lune/design/winter.js의 WINTER.xmas · design/ambient.js의 AMB.xmas · sim/xmas.luau · client ui/xmasWindow.luau · client ambient.luau).
--  사용자: "12월 24일부터 26일까지는 크리스마스 이벤트 별도로 마을에 트리같은거 생기고 산타할아버지 날아다니고, 이벤트에 크리스마스 이벤트 뜨면서
--   유저들한테 여러 선물주면된다. 코인도 조금주고 이런저런 크리스마스 선물도주고" · "펫,탈것 너무좋다 물품 더만들어서 눈꽃 상점에 더추가하고"
--  ① 자료(날 · 선물 · 새 펫 · 상점) ② 때 ③ 받기(그날부터 · 빠진 날은 뒤에 · 한 번씩) ④ 저장 ⑤ 관리자의 모두 받기 ⑥ 마을의 트리 · 산타 ⑦ 창
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Xmas = req("ReplicatedStorage/shared/lune/sim/xmas")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local D = WN.xmas
local COIN = WN.event.coin.id
local DAY = 86400

local function at(y, m, d, hour)
	return Xmas.at({ y, m, d }) + (hour or 0) * 3600
end
local function account()
	local acct = Account.new()
	local h = Hero.new(30, "riven")
	Account.add(acct, "산타", "riven", Hero.pack(h), 0)
	return acct, h, Winter.new()
end
local PETS = {}
for _, q in RIDE.pets do
	PETS[q.id] = q
end

-- ---- ① 자료 ----
do
	eq(D.from[1] * 10000 + D.from[2] * 100 + D.from[3], 20261224, "12월 24일에 시작한다(사용자)")
	eq(D.to[1] * 10000 + D.to[2] * 100 + D.to[3], 20261226, "12월 26일에 끝난다(사용자)")
	eq(#D.gifts, 3, "선물 셋(날마다 하나)")
	local coins, seen = 0, {}
	for i, g in D.gifts do
		eq(g.day[3], 23 + i, g.id .. ": 날마다 하나(24 · 25 · 26일)")
		expect(not seen[g.id], g.id .. ": 이름표가 겹치지 않는다")
		seen[g.id] = true
		for _, r in g.give do
			if r.k == "coin" then
				coins += r.n
			elseif r.k == "pet" then
				expect(PETS[r.id] ~= nil, g.id .. ": 펫이 있다 " .. r.id)
			elseif r.k == "title" then
				local known = false
				for _, q in WN.event.titles or {} do
					known = known or q.id == r.id
				end
				expect(known, g.id .. ": 겨울 이벤트의 칭호 " .. r.id)
			end
			local icon = Winter.partIcon(r)
			if r.k ~= "title" then
				expect(icon ~= nil and KIT.parts.pics.icons[icon] ~= nil, ("%s: 보상의 그림이 UI 키트에 있다(%s · %s)"):format(g.id, r.k, tostring(icon)))
			end
		end
	end
	expect(coins >= 300, "눈꽃(코인)을 조금 준다(사용자 「코인도 조금주고」)")
	-- 12월 25일의 선물 = 꼬마 루돌프(새 펫)
	local d25 = Xmas.GIFT.d25
	local hasRudolph = false
	for _, r in d25.give do
		hasRudolph = hasRudolph or (r.k == "pet" and r.id == "pet_xm_rudolph")
	end
	expect(hasRudolph, "12월 25일의 선물에 꼬마 루돌프")
	-- 새 펫 셋: 그림(서기 8장) · 18 · 24점 아이콘 · 이벤트 펫(뽑기 상자에 섞이지 않는다)
	for _, id in { "pet_xm_rudolph", "pet_xm_ginger", "pet_xm_penguin" } do
		local p = PETS[id]
		expect(p ~= nil and p.free == "event", id .. ": 이벤트 펫")
		local c = CHARS.chars[id]
		expect(c ~= nil and c.clips.idle ~= nil and #c.clips.idle.frames == 8, id .. ": 서 있는 그림 여덟 장")
		expect(KIT.parts.icons.icons["ride_" .. id] ~= nil and KIT.parts.pics.icons["ride_" .. id] ~= nil, id .. ": 아이콘(18 · 24점)")
	end
	-- 눈꽃 상점에 새 펫 둘
	local inShop = {}
	for _, item in WN.event.shop do
		if item.kind == "pet" then
			inShop[item.ride] = item.cost
		end
	end
	expect(inShop.pet_xm_ginger ~= nil and inShop.pet_xm_penguin ~= nil, "눈꽃 상점에 진저브레드 쿠키 · 꼬마 산타 펭귄")
end

-- ---- ② 때 ----
do
	expect(not Xmas.on(at(2026, 12, 23, 23)), "12월 23일 밤: 아직")
	expect(Xmas.on(at(2026, 12, 24)), "12월 24일 0시: 시작")
	expect(Xmas.on(at(2026, 12, 26, 23)), "12월 26일 밤: 아직 크리스마스")
	expect(not Xmas.on(at(2026, 12, 27)), "12월 27일 0시: 끝")
	expect(Xmas.FROM >= Winter.FROM and Xmas.END <= Winter.END, "크리스마스는 겨울 이벤트 안에 있다(눈이 오는 동안)")
	eq(Xmas.END - Xmas.FROM, 3 * DAY, "사흘")
end

-- ---- ③ 받기 ----
do
	local acct, h, t = account()
	local n, why = Xmas.claim(t, acct, h, at(2026, 12, 23, 12))
	expect(n == 0 and why == "off", "크리스마스 전에는 받지 못한다")
	eq(Xmas.ready(t, at(2026, 12, 23, 12)), 0, "12월 23일: 받을 것 0")
	eq(Xmas.ready(t, at(2026, 12, 24, 1)), 1, "12월 24일: 받을 것 1")
	n, why = Xmas.claim(t, acct, h, at(2026, 12, 24, 1))
	expect(n == 1 and why == nil, "12월 24일: 하나 받는다")
	eq(Bag.count(h, COIN), 300, "눈꽃 300이 가방에")
	expect(acct.bm.bubbles.bub_xmas == true, "크리스마스 말풍선을 가진다")
	n, why = Xmas.claim(t, acct, h, at(2026, 12, 24, 2))
	expect(n == 0 and why == "none", "같은 날 다시 받지 못한다")
	local v = Xmas.view(t, at(2026, 12, 24, 2))
	expect(v.on and v.gifts[1].got and not v.gifts[2].open and not v.gifts[3].open, "판: 24일 받음 · 25 · 26일은 아직")
	-- 25일을 건너뛰고 26일에 들어와도 둘 다 받는다
	eq(Xmas.ready(t, at(2026, 12, 26, 10)), 2, "12월 26일: 빠진 25일 + 26일 = 2")
	local titles
	n, why, titles = Xmas.claim(t, acct, h, at(2026, 12, 26, 10))
	expect(n == 2 and why == nil, "빠진 날의 선물까지 둘 받는다")
	expect(acct.bm.pets.pet_xm_rudolph == true, "꼬마 루돌프를 가진다")
	expect(acct.bm.ntags.ntag_xmas == true and acct.bm.dskins.dsk_candy == true, "크리스마스 이름표 · 사탕 데미지 스킨을 가진다")
	expect(table.find(titles, "merryxmas") ~= nil and table.find(Titles.owned(h), "merryxmas") ~= nil, "칭호 「메리 크리스마스」(받은 캐릭터에)")
	eq(Bag.count(h, COIN), 300 + 500 + 300, "눈꽃 모두 1,100")
	eq(Xmas.ready(t, at(2026, 12, 26, 12)), 0, "다 받으면 0")
	n, why = Xmas.claim(t, acct, h, at(2026, 12, 27, 1))
	expect(n == 0 and why == "off", "12월 27일: 끝나서 받지 못한다")
	-- 가방이 차면(Winter.give가 거절) 기록하지 않는다 — 다음에 다시 받는다
	local acct2, h2, t2 = account()
	local realGive = Winter.give
	Winter.give = function() return nil, Bag.FULL end
	local n2, why2 = Xmas.claim(t2, acct2, h2, at(2026, 12, 24, 1))
	Winter.give = realGive
	expect(n2 == 0 and why2 == Bag.FULL, "가방이 차면 받지 못한다(까닭 = 가방)")
	eq(Xmas.ready(t2, at(2026, 12, 24, 1)), 1, "받지 못한 선물은 그대로 남는다")
	n2 = Xmas.claim(t2, acct2, h2, at(2026, 12, 24, 2))
	eq(n2, 1, "가방을 비우면 다시 받는다")
end

-- ---- ④ 저장 ----
do
	local t = Winter.new()
	t.xm.got.d24, t.xm.got.d26 = true, true
	local back = Winter.unpack(Winter.pack(t))
	expect(back.xm.got.d24 and back.xm.got.d26 and not back.xm.got.d25, "겨울 기록과 같이 저장된다")
	local u = Xmas.unpack({ "d25", "nope", 7 })
	expect(u.got.d25 and u.got.nope == nil, "모르는 이름표는 버린다")
	local old = Winter.unpack({})
	expect(old.xm ~= nil and next(old.xm.got) == nil, "옛 저장(크리스마스 전) = 받은 것 없음")
end

-- ---- ⑤ 관리자의 「이벤트 물품 모두 받기」: 크리스마스의 펫 · 꾸밈 · 칭호도 ----
do
	local acct, h = account()
	local rides, looks, titles = Winter.grantAll(acct, h, Xmas.allGoods())
	expect(rides > 0 and looks > 0 and titles > 0, "모두 받기가 무엇인가를 준다")
	for _, id in { "pet_xm_rudolph", "pet_xm_ginger", "pet_xm_penguin" } do
		expect(acct.bm.pets[id] == true, "모두 받기: " .. id)
	end
	expect(acct.bm.bubbles.bub_xmas and acct.bm.ntags.ntag_xmas and acct.bm.dskins.dsk_candy, "모두 받기: 크리스마스 꾸밈")
	expect(table.find(Titles.owned(h), "merryxmas") ~= nil, "모두 받기: 칭호 「메리 크리스마스」")
	local r2, l2, t2 = Winter.grantAll(acct, h, Xmas.allGoods())
	expect(r2 == 0 and l2 == 0 and t2 == 0, "두 번째는 새로 주는 것 없음")
end

-- ---- ⑥ 마을의 트리 · 산타 ----
do
	for _, id in { "amb_xmas_tree", "amb_santa" } do
		local c = CHARS.chars[id]
		expect(c ~= nil and c.clips.idle ~= nil and #c.clips.idle.frames == 4, id .. ": 그림 네 장")
	end
	local trees, santas = 0, 0
	for key, sc in SCENES.scenes do
		for _, q in (sc.amb and sc.amb.list) or {} do
			if q.art == "amb_xmas_tree" then
				expect(q.xmas == true and q.k == "loop", key .. ": 트리는 크리스마스 동안만")
				expect(q.z == "mid" or q.z == "water", key .. ": 트리는 캐릭터 뒤(mid · water 층)")
				trees += #q.pts
				expect(sc.amb.snow == true or sc.sky ~= nil, key .. ": 트리가 선 맵")
			elseif q.art == "amb_santa" then
				expect(q.xmas == true and q.k == "cross" and (q.margin or 0) >= 60, key .. ": 산타는 크리스마스 동안만 · 화면 밖에서 들어온다")
				expect(sc.amb.snow == true, key .. ": 산타는 눈이 오는 마을의 하늘")
				santas += 1
			end
		end
	end
	expect(trees >= 4, ("마을에 트리(%d)"):format(trees))
	expect(santas >= 4, ("산타가 나는 마을(%d)"):format(santas))
	local town = SCENES.scenes.town.amb
	local hasTree, hasSanta = false, false
	for _, q in town.list do
		hasTree = hasTree or q.art == "amb_xmas_tree"
		hasSanta = hasSanta or q.art == "amb_santa"
	end
	expect(hasTree and hasSanta, "초승달 마을에 트리 · 산타")
end

-- ---- ⑦ 창 ----
do
	local texts, buttons, boxes, groups, pics = {}, {}, {}, {}, {}
	local function frame(name)
		local f = { Name = name, Visible = true, ZIndex = 1 }
		function f:Destroy()
			f.gone = true
		end
		return f
	end
	local COLOR = setmetatable({}, { __index = function(_, k) return k end })
	MOCK("Client/lune/ui/ui", {
		COLOR = COLOR,
		M = { small = 10, smallLine = 14, body = 12, button = 26 },
		measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
		text = function(parent, value, x, y, width, opts)
			local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
			function it.set(_, v) it.value = v end
			function it.color(_, c) it.tint = c end
			table.insert(texts, it)
			return it
		end,
		group = function(parent, x, y, w, h, name)
			local f = frame(name or "Group")
			f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
			table.insert(groups, f)
			return f
		end,
		box = function(parent, x, y, w, h, color)
			local f = frame("Box")
			f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
			table.insert(boxes, f)
			return f
		end,
		hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
		pic = function(parent, name, x, y)
			local p = { parent = parent, name = name, x = x, y = y }
			table.insert(pics, p)
			return p
		end,
		button = function(parent, text, x, y, w, onClick, opts)
			local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
			function b.setEnabled(_, on) b.enabled = on end
			function b.setText(_, v) b.text = v end
			table.insert(buttons, b)
			return b
		end,
	})
	MOCK("Client/lune/ui/winterScene", {
		new = function()
			return { rowWidth = function() return 120 end, row = function() end, step = function() end }
		end,
	})
	local bound = {}
	SERVICE("RunService", { BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
	local XW = req("Client/lune/ui/xmasWindow")
	local L = D.look
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local acct, h, t = account()
		local now = at(2026, 12, 25, 9)
		local did = 0
		-- 루돌프 레이싱의 줄(2026-12-08 S680): 서버가 준 판 · 줄에 선 동안의 q · 그 시계
		local RACE_W = req("ReplicatedStorage/shared/lune/sim/race").WORDS
		local rv = { on = true, queued = false, racing = false, today = 2, daily = 5, best = 10520 } :: any
		local rq = nil :: any
		local raceDid = {}
		local ctx = {
			xmas = function() return Xmas.view(t, now) end,
			xmasDo = function(what)
				did += 1
				local n = Xmas.claim(t, acct, h, now)
				return { ok = n > 0, msg = if n > 0 then D.words.done else D.words.none, what = what }
			end,
			race = function() return rv, rq, 100 end,
			raceFetch = function() end,
			raceDo = function(what)
				table.insert(raceDid, what)
				if what == "join" then
					rq = { n = 8, max = 8, leftAt = 120, at = 1 }
					rv.queued = true
					return { ok = true, msg = RACE_W.joined, view = rv }
				end
				rq = nil
				rv.queued = false
				return { ok = true, msg = RACE_W.left, view = rv }
			end,
		}
		table.clear(texts)
		table.clear(buttons)
		table.clear(boxes)
		table.clear(pics)
		local w, hh = XW.size()
		expect(w + 36 <= 768 and hh + 44 + 20 <= 432, ("%s: 스마트폰의 화면 틀에 들어간다(%d x %d)"):format(code, w, hh))
		local view = XW.build(frame("Body"), ctx, w, hh)
		local cards = {}
		for _, b in boxes do
			if type(b.Name) == "string" and string.sub(b.Name, 1, 5) == "Gift_" and not (b.parent and b.parent.gone) then
				cards[b.Name] = b
			end
		end
		expect(cards.Gift_d24 and cards.Gift_d25 and cards.Gift_d26, code .. ": 선물 칸 셋")
		local take = nil
		for _, b in buttons do
			if b.frame.Name == "Take" then
				take = b
			end
		end
		expect(take ~= nil and take.enabled, code .. ": 25일 = 24 · 25일의 선물을 받을 수 있다(「받기」 켜짐)")
		-- 글이 칸에 든다 · 영문 화면에 한글이 없다
		local function fits(tag)
			for _, it in texts do
				if type(it.value) == "string" and it.value ~= "" and not (it.parent and it.parent.gone) and not (it.parent and it.parent.parent and it.parent.parent.gone) then
					local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
					local lines = it.opts.lines or 1
					local wrapped = pixelText.Wrap(it.value, it.width, font)
					local n = select(2, string.gsub(wrapped, "\n", "")) + 1
					expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
					if lines == 1 then
						expect(pixelText.Measure(it.value, font) <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), pixelText.Measure(it.value, font), it.width))
					end
					expect(not (code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
				end
			end
			for _, b in buttons do
				expect(pixelText.Measure(b.text, "body") <= b.w - 6, ("%s: 단추의 글이 든다 「%s」"):format(tag, Lang.t(b.text)))
			end
		end
		fits(code .. " 25일")
		-- 루돌프 레이싱의 줄: 이름 · 오늘 n/5판 · 내 최고 기록 · 「참가」 → 「그만」(출발까지의 초) → 「참가」 · 닫힘 · 달리는 중
		local raceRow, raceBtn = nil, nil
		for _, b in boxes do
			if b.Name == "RudolphRace" then
				raceRow = b
			end
		end
		for _, b in buttons do
			if b.frame.Name == "RaceJoin" then
				raceBtn = b
			end
		end
		expect(raceRow ~= nil and raceBtn ~= nil, code .. ": 크리스마스 창에 루돌프 레이싱의 줄 · 「참가」")
		local function raceText()
			for _, it in texts do
				if it.parent == raceRow and it.value ~= RACE_W.name then
					return it.value
				end
			end
			return nil
		end
		local function has(text, part)
			return type(text) == "string" and string.find(text, part, 1, true) ~= nil
		end
		expect(has(raceText(), "2/5") and has(raceText(), "1:45.20") and raceBtn.text == RACE_W.join and raceBtn.enabled, code .. ": 오늘 2/5판 · 내 최고 기록 1:45.20 · 「참가」 켜짐 — " .. tostring(raceText()))
		raceBtn.click()
		eq(raceDid[1], "join", code .. ": 「참가」 = 서버에 join")
		expect(raceBtn.text == RACE_W.cancel and raceBtn.enabled and has(raceText(), "8/8") and has(raceText(), "20"), code .. ": 줄에 서면 「그만」 · 기다리는 사람 8/8 · 출발까지 20초 — " .. tostring(raceText()))
		fits(code .. " 레이스 줄에 섬")
		rq.leftAt = 105
		bound.LuneXmasWindow()
		expect(has(raceText(), "5"), code .. ": 출발까지의 초가 줄어든다(그림마다) — " .. tostring(raceText()))
		raceBtn.click()
		eq(raceDid[2], "cancel", code .. ": 「그만」 = 서버에 cancel")
		expect(raceBtn.text == RACE_W.join, code .. ": 그만두면 다시 「참가」")
		rv.on = false
		view.refresh()
		expect(not raceBtn.enabled and raceText() == RACE_W.closed, code .. ": 크리스마스가 아니면 「참가」 꺼짐 · 크리스마스에만 열린다")
		fits(code .. " 레이스 닫힘")
		rv.on, rv.racing = true, true
		view.refresh()
		expect(not raceBtn.enabled and raceText() == RACE_W.racing, code .. ": 달리는 동안 「참가」 꺼짐")
		fits(code .. " 레이스 달리는 중")
		rv.racing = false
		view.refresh()
		-- 칸 안의 자리: 보상 그림 한 줄이 보상 글 위에서 끝난다 · 칸 밖으로 나가지 않는다
		for _, p in pics do
			local card = p.parent
			if card and type(card.Name) == "string" and string.sub(card.Name, 1, 5) == "Gift_" then
				expect(p.x >= 0 and p.x + 24 <= card.w and p.y + 24 <= XW.GIFTY, ("%s: 보상 그림이 칸 안 · 보상 글 위에(%s %d,%d)"):format(code, p.name, p.x, p.y))
			end
		end
		for _, it in texts do
			local card = it.parent
			if card and type(card.Name) == "string" and string.sub(card.Name, 1, 5) == "Gift_" and not card.gone then
				expect(it.y + (it.opts.lines or 1) * 11 <= L.cardH, code .. ": 칸 안의 글이 칸 안에 「" .. Lang.t(tostring(it.value)) .. "」")
			end
		end
		expect(bound.LuneXmasWindow ~= nil, code .. ": 그림 띠가 움직인다")
		-- 받기 → 둘 받고 다시 그린다(「받음」 · 「받기」 꺼짐)
		take.click()
		eq(did, 1, code .. ": 「받기」 = 서버에 한 번")
		expect(not take.enabled, code .. ": 다 받으면 「받기」 꺼짐")
		local gotWords = 0
		for _, it in texts do
			if it.value == D.words.got and not (it.parent and it.parent.parent and it.parent.parent.gone) then
				gotWords += 1
			end
		end
		eq(gotWords, 2, code .. ": 「받음」 둘(24 · 25일)")
		fits(code .. " 받은 뒤")
		view.destroy()
		expect(bound.LuneXmasWindow == nil, code .. ": 창을 닫으면 멈춘다")
	end
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
end
