-- 의자(2026-12-18 S799 — 공방 design/chair.js · 자리 표 shared/lune/sim/chair.luau)의 서버.
--  서버 하나에 자리 표 하나(Ops.book). 화면은 Net "Cash"("chair", { a = "open" | "join" | "stand" | "kick", … })로 「앉고 싶다」만 보낸다.
--  일어나는 때(어떤 까닭이든 Chair.stand 하나 — 아래 Ops.stand · fight · moved · forget): 움직이기 · 점프(자리 보고 world.onMove) · 기술(skillOps) ·
--   몬스터에게 맞기 · 쓰러짐(world의 Hurt) · 탈것 타기 · 달빛 상점 들어가기 · 의자를 경매장으로 꺼내기(cashOps) · 맵 옮기기(world.place) ·
--   캐릭터 고르기(world.leaveWorld) · 나가기(world.removePlayer) · 다른 의자 펴기 · 다른 자리에 같이 앉기(Chair.open · join이 먼저 일으킨다)
--  바뀐 방마다 사람 목록(Who — world.roster의 chair)을 다시 보낸다 → 모든 화면이 서버의 자리 그대로 그린다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TextChatService = game:GetService("TextChatService")

local lune = ReplicatedStorage.shared.lune
local Chair = require(lune.sim.chair)
local Cash = require(lune.sim.cash)
local Hero = require(lune.sim.hero)
local Physics = require(lune.sim.physics)
local SCENES = require(lune.data["scenes.generated"])

local W = Chair.WORDS
local Ops = { book = Chair.newBook() }
local World: any
local sendWho, sessions

-- 바뀐 방마다 사람 목록을 다시
local function flush(touched: any)
	if typeof(touched) ~= "table" then
		return
	end
	for key in touched do
		if typeof(key) == "string" then
			sendWho(key)
		end
	end
end

local function now(): number
	return World.now
end

-- 일어나기(까닭은 묻지 않는다 — 모든 길이 여기로)
function Ops.stand(s)
	if s and s.hero then
		flush(Chair.stand(Ops.book, s.hero.id))
	end
end
-- 싸웠다(기술 · 맞음 · 쓰러짐): 5초 동안 못 앉고 앉아 있었으면 내려온다
function Ops.fight(s)
	if s and s.hero then
		flush(Chair.fight(Ops.book, s.hero.id, now()))
	end
end
-- 서버가 받은 자리 보고: 앉은 곳에서 옮겼으면 내려온다
function Ops.moved(s, x: number, y: number)
	if s and s.hero then
		flush(Chair.moved(Ops.book, s.hero.id, x, y))
	end
end
-- 서버를 떠났다(s.hero가 이미 없을 수 있다 — 번호로)
function Ops.forget(s)
	if s and s.player then
		flush(Chair.forget(Ops.book, s.player.UserId))
	end
end
-- 방 사람 목록에 싣는 것(world.roster)
function Ops.whoOf(s): any
	if not s or not s.hero then
		return false
	end
	local w = Chair.whoOf(Ops.book, s.hero.id)
	-- 모험가 전광판: 앉은 사람의 지금 레벨 · 전투력(2026-12-23 S848 디스코드 제안 "모험가 전광판 길드 하우스에 배치하면 앉은사람 레벨이랑 전투력 나오게 하면 좋을거 같아요!" — 전에는 놓은 사람이 놓을 때의 값이었다)
	if w then
		local at = Ops.book.at[s.hero.id]
		local rec = at and Ops.book.chairs[at.owner]
		local q = rec and Chair.BY[rec.id]
		if q and q.board and (at.owner == s.hero.id or rec.placed) then
			w.info = { lv = s.hero.level, cp = Hero.power(s.hero) }
		elseif q and q.comic and rec.placed then
			w.info = { say = at.say or "" } -- 놓아 둔 만화 액자: 앉은 사람이 적은 대사(2026-12-24 S855)
		end
	end
	return w
end
-- 펴 둔 의자가 이제 가진 것이 아니면 접는다(경매장으로 꺼냄 · 관리자가 뺏음)
function Ops.recheck(s)
	if not s or not s.hero or not s.acct then
		return
	end
	local rec = Ops.book.chairs[s.hero.id]
	if rec and Cash.count(s.acct.bm, rec.id) <= 0 then
		Ops.stand(s)
	end
end

-- 길드 하우스에 놓아 둔 의자(2026-12-21 S831 — sim/guild.luau의 chairs · sim/chair.luau Chair.placeAll): scene = 그 길드의 하우스 방 · list = Guild.chairs(문서)
--  문서대로 맞춘다 — 없어진 것 · 옮긴 것 · 옛 방의 것은 걷고(앉은 사람은 내려온다) 새 것을 놓는다. 화면은 길드 화면(Guild.view의 chairs)으로 놓인 자리를, 사람 목록(Who)으로 앉은 사람을 받는다
function Ops.place(scene: string, gid: string, list: any)
	local Guild = require(lune.sim.guild)
	local rows = {}
	for _, c in list or {} do
		table.insert(rows, { key = Guild.chairKey(gid, c.k, c.n), id = c.id, x = c.x, y = c.y, dir = c.d, t = c.t, info = if c.lv then { lv = c.lv, cp = c.cp or 0 } else nil })
	end
	flush(Chair.placeAll(Ops.book, scene, Guild.chairKey(gid, ""), rows, now()))
end

-- 만화 액자의 대사: 다듬기(앞뒤 빈칸 · 다스림 글자를 뺀다 · R.comicLen자까지)
local function cleanSay(text: any): string
	if typeof(text) ~= "string" then
		return ""
	end
	text = string.gsub(text, "[%c]", "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	local n = utf8.len(text)
	if not n then
		return ""
	end
	if n > Chair.RULES.comicLen then
		text = string.sub(text, 1, utf8.offset(text, Chair.RULES.comicLen + 1) - 1)
	end
	return text
end
-- 대사를 로블록스 글 거르기로(시간이 걸린다 — 의자는 먼저 펴고 빈 말풍선 → 거른 글이 오면 다시 알린다). 채팅이 막힌 계정은 빈 말풍선
local function filterSay(s, uid: number, t0: number, text: string)
	if text == "" then
		return
	end
	task.spawn(function()
		local ok, out = pcall(function()
			if not TextChatService:CanUserChatAsync(s.player.UserId) then
				return ""
			end
			return TextService:FilterStringAsync(text, s.player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		local rec = Ops.book.chairs[uid]
		if rec and rec.t0 == t0 then
			rec.info = rec.info or {}
			rec.info.say = if ok and typeof(out) == "string" then out else ""
			flush({ [rec.scene] = true })
		end
	end)
end

-- 놓아 둔 만화 액자에 앉은 사람의 대사(2026-12-24 S855): 의자가 아니라 앉은 자리(book.at)에 적는다 — 일어나면 사라진다. 거르기는 위와 같다
local function filterSeatSay(s, uid: number, text: string)
	local at = Ops.book.at[uid]
	if text == "" or not at then
		return
	end
	task.spawn(function()
		local ok, out = pcall(function()
			if not TextChatService:CanUserChatAsync(s.player.UserId) then
				return ""
			end
			return TextService:FilterStringAsync(text, s.player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		local rec = Ops.book.at[uid] == at and Ops.book.chairs[at.owner]
		if rec then -- (그사이 일어났거나 다른 자리로 갔으면 버린다)
			at.say = if ok and typeof(out) == "string" then out else ""
			flush({ [rec.scene] = true })
		end
	end)
end

-- 화면의 요청: b = { a = "open", id, d = 보는 쪽, say? } · { a = "join", owner, seat, say?(놓아 둔 만화 액자) } · { a = "stand" } · { a = "kick", who }
--  → { ok, why?, left?(싸운 뒤 남은 초) }
function Ops.onCash(s, b: any): any
	if typeof(b) ~= "table" or typeof(b.a) ~= "string" then
		return { ok = false, why = W.noHave }
	end
	local h = s.hero
	if not h then
		return { ok = false, why = W.noHave }
	end
	local book = Ops.book
	local uid = h.id
	if b.a == "stand" then
		Ops.stand(s)
		return { ok = true }
	elseif b.a == "kick" then
		local ok, touched = Chair.kick(book, uid, b.who, now())
		flush(touched)
		return { ok = ok }
	end
	if b.a ~= "open" and b.a ~= "join" then
		return { ok = false, why = W.noHave }
	end
	-- 펴기 · 같이 앉기의 공통 검사: 살아 있다 · 달빛 상점 밖 · 앉을 수 있는 맵 · 산타가 내려온 마을이 아니다 · 땅 위(사다리 · 공중이 아니다) · 싸운 지 5초
	if not h.alive then
		return { ok = false, why = W.noFight }
	end
	if s.shop then
		return { ok = false, why = W.noHave }
	end
	local okScene, whyScene = Chair.sceneOk(s.scene)
	if not okScene then
		return { ok = false, why = whyScene }
	end
	local scene = SCENES.scenes[s.scene]
	if not scene or Physics.ladderAt(scene, h.x, h.y) ~= nil or not World.grounded(scene, h.x, h.y) then
		return { ok = false, why = W.noAir }
	end
	local left = Chair.fightLeft(book, uid, now())
	if left > 0 then
		return { ok = false, why = (string.gsub(W.wait, "{n}", tostring(math.ceil(left)))), left = math.ceil(left) } -- 「n초 뒤에 앉을 수 있습니다」
	end
	local ok, why, touched
	if b.a == "open" then
		if typeof(b.id) ~= "string" or Cash.count(s.acct.bm, b.id) <= 0 or not Chair.BY[b.id] then
			return { ok = false, why = W.noHave }
		end
		local q = Chair.BY[b.id]
		local info = nil
		if q.board then
			info = { lv = h.level, cp = Hero.power(h) } -- 전광판: 앉을 때의 레벨 · 전투력
		elseif q.comic then
			info = { say = "" } -- 만화 액자: 거른 대사가 오면 채운다
		end
		ok, why, touched = Chair.open(book, uid, s.scene, b.id, h.x, h.y, if b.d == -1 then -1 else 1, now(), info)
		if ok and q.comic then
			filterSay(s, uid, book.chairs[uid].t0, cleanSay(b.say))
		end
	else
		ok, why, touched = Chair.join(book, uid, s.scene, b.owner, b.seat, h.x, h.y, now())
		local rec = if ok then book.chairs[b.owner] else nil
		local q = rec and Chair.BY[rec.id]
		if q and rec.placed and q.comic then
			filterSeatSay(s, uid, cleanSay(b.say))
		end
	end
	if ok and s.riding then
		s.riding = false -- 의자에 앉으면 탈것에서 내린다(한 사람은 한 자리만)
	end
	flush(touched)
	return { ok = ok == true, why = why }
end

function Ops.install(w, d)
	World = w
	sendWho, sessions = d.sendWho, d.sessions
	for _, name in { "sendWho", "sessions" } do
		assert(d[name] ~= nil, "chairOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	return Ops
end

return Ops
