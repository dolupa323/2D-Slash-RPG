-- 「달빛 동행」 — 친구 초대 이벤트의 서버(2026-12-18 S800 · 셈 = shared/lune/sim/invite.luau · 공방 js/lune/design/invite.js).
--  사용자 2026-12-18: "그리고 이 작업들 다 진행하고나서 친구초대이벤트 공부하고 기획한뒤에 만들어봐"
--  하는 일:
--   ① 들어온 길: 로블록스 초대 · 추천 링크로 들어왔으면 Player:GetJoinData()의 ReferredByPlayerId(또는 우리 초대 창의 LaunchData {"iv":번호})를 세션에 적는다(s.ivRef)
--      → 10초 틱에서 이 계정이 새 친구로 이어질 수 있으면 저절로 잇는다(초대한 사람의 기록 inv_<번호>에 나를 적고 · 내 기록에 by).
--   ② 코드: 창에 적은 코드 → 그 계정의 기록(me — 그 사람이 창을 연 적이 있어야 한다)이 있고 · 그 사람이 나를 초대한 사람이 아니면 잇는다.
--   ③ 이정표: 새 친구 계정의 가장 높은 레벨이 Lv.10 · 30 · 60 · 100을 넘으면 초대한 사람의 기록에 적고(iv.sent) 모든 서버에 알린다(그 사람이 있는 서버가 알림 · 판을 새로)
--   ④ 받기: 새 친구 칸 · 친구 칸(그때 기록을 다시 읽는다) · 모은 칭호
--   ⑤ 함께 사냥: world.luau의 10초 틱이 같은 파티 · 같은 방의 이어진 사람을 찾아 h.ivXp(sim/cash.luau Cash.expMul)
--  저장소에 닿지 못하면 그 일만 다음 틱에 다시 한다(받기는 「잠시 뒤에 다시」).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")

local lune = ReplicatedStorage.shared.lune
local Invite = require(lune.sim.invite)
local Format = require(lune.ui.format)
local Store = require(script.Parent.store)

local Ops = {}
Ops.TOPIC = "LuneInvite"
Ops.REFRESH = 15 -- 내 기록을 다시 읽는 가장 짧은 사이(초 — 창을 자주 열어도 저장소를 아끼게)
local W = Invite.WORDS

-- 그 사람의 지금(관리자의 「이벤트 미리 보기」면 옮긴 시계 — s.evShift · adminOps.luau)
local function nowOf(s): number
	return Invite.clock() + (s.evShift or 0)
end
Ops.nowOf = nowOf
local function clean(old)
	return Invite.clean(old)
end
local function readRec(uid: number): (boolean?, any)
	return Store.inviteUpdate(uid, function(rec)
		return false, rec
	end, clean)
end
Ops.readRec = readRec

-- ① 들어온 길(한 번 — 로블록스 문서: 몇 초 늦게 올 수 있어 1초마다 열 번까지 본다)
function Ops.readJoin(s)
	if s.ivJoin ~= nil then
		return
	end
	s.ivJoin = false
	task.spawn(function()
		for _ = 1, 10 do
			local ok, data = pcall(function()
				return s.player:GetJoinData()
			end)
			if ok and typeof(data) == "table" then
				local by = tonumber(data.ReferredByPlayerId)
				if (by == nil or by <= 0) and typeof(data.LaunchData) == "string" and data.LaunchData ~= "" then
					local okJ, j = pcall(HttpService.JSONDecode, HttpService, data.LaunchData)
					if okJ and typeof(j) == "table" then
						by = tonumber(j.iv)
					end
				end
				if by and by > 0 and by ~= s.player.UserId then
					s.ivRef = math.floor(by)
					return
				end
				if data.LaunchData ~= nil and data.LaunchData ~= "" then
					return
				end
			end
			task.wait(1)
		end
	end)
end

-- 잇는다(byUid = 초대한 사람) → true / false, 까닭(sim의 까닭 · "loop" · "noOne" · "busy")
--  needMe = 코드로 잇는 길(그 사람이 창을 연 적이 있어야 한다 — 아무 번호나 적어 남을 잇지 못하게) · 로블록스 링크는 그 사람이 보낸 것이라 묻지 않는다
local function link(s, byUid: number, how: string, now: number): (boolean, string?, string?)
	local ok, why = Invite.canLink(s.acct, s.player.UserId, byUid, now)
	if not ok then
		return false, why, nil
	end
	local me = s.player.UserId
	local result, byName = nil, nil
	local wrote = Store.inviteUpdate(byUid, function(rec)
		if how == "code" and not rec.me then
			result = "noOne"
			return false, nil
		elseif rec.by == me then -- (그 사람을 내가 초대했다 — 서로 잇지 않는다)
			result = "loop"
			return false, nil
		end
		byName = rec.me
		local r = Invite.recAdd(rec, me, s.name or "", now)
		result = "ok"
		return r == "added", nil
	end, clean)
	if not wrote then
		return false, "busy", nil
	elseif result ~= "ok" then
		return false, result, nil
	end
	-- 내 기록에도(나를 초대한 사람 — 그 사람이 나를 다시 초대하지 못하게) · 실패해도 잇기는 계정 기록으로 된다(서로 잇기 검사만 약해진다)
	Store.inviteUpdate(me, function(rec)
		if rec.by == byUid then
			return false, nil
		end
		rec.by = byUid
		return true, nil
	end, clean)
	Invite.link(s.acct, byUid, how, now)
	return true, nil, byName
end
Ops.link = link

-- ③ 이정표를 초대한 사람의 기록에 적는다(한 번에 하나 · 저장소에 닿으면 iv.sent) → 닿았나 · 기록이 바뀌었나
--  기록이 바뀐 때만 모든 서버에 알린다(목록에 없는 친구 — keep명이 찼을 때 이어진 사람 · 이미 그 이정표로 적힌 친구는 알리지 않는다: 받을 칸이 없는데 「보상을 받으세요」가 가지 않게)
local function report(s, step: number): (boolean, boolean)
	local iv = s.acct.iv
	local me = s.player.UserId
	local name = s.name or ""
	local raised = false -- (이정표가 올랐나 — 이름만 바뀐 것은 알리지 않는다)
	local ok = Store.inviteUpdate(iv.by, function(rec)
		raised = false
		for _, e in rec.f do
			if e.u == me and step > e.lv then
				raised = true
			end
		end
		return Invite.recStep(rec, me, name, step), nil
	end, clean)
	if ok then
		iv.sent = step
		if raised then
			pcall(function()
				MessagingService:PublishAsync(Ops.TOPIC, { uid = iv.by, n = string.sub(name, 1, 40), lv = step })
			end)
		end
	end
	return ok == true, raised
end
Ops.report = report

-- 10초 틱(world.luau): with = 같은 파티 · 같은 방에 이어진 사람이 있나 · deps = { fire, saveSoon, sendSelf }
function Ops.tick(s, with: boolean, deps)
	local acct, h = s.acct, s.hero
	if not acct or not h then
		return
	end
	local now = nowOf(s)
	Ops.readJoin(s)
	local iv = Invite.ivOf(acct)
	-- ⑤ 함께 사냥
	local was = h.ivXp
	h.ivXp = Invite.togetherOf(with, now)
	if was ~= h.ivXp then
		deps.sendSelf(s)
	end
	if s.ivBusy then
		return
	end
	-- ① 로블록스 초대 · 추천 링크 → 저절로 잇기(한 번만 해 본다 — 이을 수 없는 계정이면 조용히)
	if s.ivRef and not iv.by and not s.ivRefTried and Invite.canLink(acct, s.player.UserId, s.ivRef, now) then
		s.ivRefTried, s.ivBusy = true, true
		task.spawn(function()
			local ok, _, byName = link(s, s.ivRef, "ref", now)
			s.ivBusy = false
			if ok then
				s.ivByName = byName
				s.dirty = true
				deps.saveSoon(s)
				deps.fire("Megaphone", s.player, Format.fill(W.autoLinked, { n = Invite.DATA.together }))
				deps.sendSelf(s)
			end
		end)
		return
	end
	-- ③ 이정표
	if iv.by and Invite.open(now) then
		local step = Invite.stepOf(require(lune.sim.cash).topLevel(acct, h.level))
		if step > iv.sent and (s.ivReportAt or 0) <= now then
			s.ivBusy = true
			task.spawn(function()
				local ok = report(s, step)
				s.ivBusy = false
				if ok then
					s.dirty = true
					deps.saveSoon(s)
				else
					s.ivReportAt = now + 60 -- (저장소에 닿지 못했다 — 1분 뒤에 다시)
				end
			end)
			return
		end
	end
	-- 내 기록(배너의 받기 수 · 창): 들어온 뒤 한 번 · 다른 서버의 소식이 오면 한 번
	if Invite.open(now) and not s.ivRecAt then
		s.ivRecAt, s.ivBusy = now, true
		task.spawn(function()
			local ok, rec = readRec(s.player.UserId)
			s.ivBusy = false
			if ok then
				s.ivRec = rec
				deps.sendSelf(s)
			else
				s.ivRecAt = nil
			end
		end)
	end
end

-- 배너의 받기 수(world.luau의 Self 판 — 이벤트가 열린 동안)
function Ops.ready(s): number
	if not s.acct or not s.hero then
		return 0
	end
	local top = require(lune.sim.cash).topLevel(s.acct, s.hero.level)
	local now = nowOf(s)
	return Invite.freshReady(s.acct, top, now) + Invite.friendReady(s.acct, s.ivRec, now)
end

-- 다른 서버의 소식(이정표) → 이 서버에 그 사람이 있으면 기록을 다시 읽고 알린다
function Ops.start(byUser, deps)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(Ops.TOPIC, function(msg)
				local d = msg and msg.Data
				if typeof(d) ~= "table" or typeof(d.uid) ~= "number" then
					return
				end
				local t = byUser[d.uid]
				if t and t.hero then
					t.ivRecAt = nil -- (다음 틱에 다시 읽는다)
					if typeof(d.n) == "string" and typeof(d.lv) == "number" then
						deps.fire("Megaphone", t.player, Format.fill(W.friendUp, { name = d.n, lv = d.lv }))
					end
				end
			end)
		end)
	end)
end

-- 「Invite」 요청(eventOps.luau): "view" · "link"(코드) · "fresh"(lv) · "friend"({ u, lv }) · "cum"(n)
--  deps = { fire, saveSoon, sendSelf, sendBag, markName, sendWho, band = 상자의 레벨대 }
function Ops.request(s, action: string, a: any, deps)
	local h, acct = s.hero, s.acct
	local now = nowOf(s)
	local me = s.player.UserId
	local ok, msg, titles = false, nil, {}
	local function why(code: string?): string
		return if code == "off" then W.off elseif code == "had" then W.had elseif code == "low" then W.low elseif code == "bad" then W.bad
			elseif code == "capped" then Format.fill(W.capped, { max = Invite.DATA.cap }) elseif code == "not" then W.notLinked
			elseif code == "busy" then W.codeBusy else W.full
	end
	local function fresh()
		if s.ivRecAt == nil or now - s.ivRecAt >= Ops.REFRESH then
			local okR, rec = readRec(me)
			if okR then
				s.ivRec, s.ivRecAt = rec, now
			end
		end
		return s.ivRec
	end
	if s.ivBusy and action ~= "view" then
		return { ok = false, msg = W.codeBusy, view = Invite.view(acct, require(lune.sim.cash).topLevel(acct, h.level), { rec = s.ivRec, byName = s.ivByName, uid = me, together = h.ivXp ~= nil }, now) }
	end
	s.ivBusy = true
	local okCall, err = pcall(function()
		if action == "view" then
			if Invite.open(now) then
				fresh()
				-- 내 이름을 기록에 적는다(코드를 쓸 수 있게 · 친구 목록의 이름) — 다를 때만
				local name = s.name or ""
				if name ~= "" and (not s.ivRec or s.ivRec.me ~= name) and s.ivMeAt ~= name then
					s.ivMeAt = name
					local wrote = Store.inviteUpdate(me, function(rec)
						if rec.me == name then
							return false, rec
						end
						rec.me = name
						return true, rec
					end, clean)
					if wrote and s.ivRec then
						s.ivRec.me = name
					end
				end
				-- 나를 초대한 사람의 이름(한 번)
				local by = Invite.ivOf(acct).by
				if by and not s.ivByName then
					local okB, rec = readRec(by)
					if okB and rec then
						s.ivByName = rec.me
					end
				end
			end
			ok = true
		elseif action == "link" then
			local byUid = Invite.decode(a)
			if not byUid then
				msg = W.codeBad
				return
			end
			local done, code, byName = link(s, byUid, "code", now)
			if done then
				ok = true
				s.ivByName = byName
				msg = if byName then Format.fill(W.linked, { name = byName }) else W.linkedNoName
				s.dirty = true
				deps.saveSoon(s)
			else
				msg = if code == "self" then W.codeSelf elseif code == "loop" then W.codeLoop elseif code == "had" then W.codeHad elseif code == "noOne" then W.codeNoOne
					elseif code == "notNew" then Format.fill(W.notNew, { m = Invite.DATA.from[2], d = Invite.DATA.from[3] })
					elseif code == "late" then Format.fill(W.late, { d = Invite.DATA.linkDays }) elseif code == "bad" then W.codeBad else why(code)
			end
		elseif action == "fresh" or action == "friend" or action == "cum" then
			local top = require(lune.sim.cash).topLevel(acct, h.level)
			local n, bad, got = 0, "bad", {}
			if action == "fresh" then
				n, bad, got = Invite.takeFresh(acct, h, a, top, deps.band, now)
			else
				local rec = fresh()
				if not rec then
					n, bad = 0, "busy"
				elseif action == "friend" then
					n, bad, got = Invite.takeFriend(acct, h, rec, typeof(a) == "table" and a.u or nil, typeof(a) == "table" and a.lv or nil, deps.band, now)
				else
					n, bad, got = Invite.takeCum(acct, h, rec, a, deps.band, now)
				end
			end
			ok, titles = n > 0, got
			if ok then
				local give
				if action == "fresh" then
					give = (Invite.FRESH[a] or {}).give
				elseif action == "friend" then
					give = (Invite.FRIEND[a.lv] or {}).give
				else
					give = (Invite.CUM[a] or {}).give
				end
				msg = Format.fill(W.got, { what = require(lune.sim.winter).giftText(give or {}) })
				s.dirty = true
				deps.saveSoon(s)
				deps.sendBag(s)
				if #titles > 0 then
					deps.fire("TitleGot", s.player, titles)
					deps.markName(s)
					task.defer(deps.sendWho, s.scene)
				end
			else
				msg = why(bad)
			end
		end
	end)
	s.ivBusy = false
	if not okCall then
		warn("[lune] 달빛 동행: " .. tostring(err))
		msg = W.codeBusy
	end
	deps.sendSelf(s)
	local top = require(lune.sim.cash).topLevel(acct, h.level)
	return { ok = ok, msg = msg, view = Invite.view(acct, top, { rec = s.ivRec, byName = s.ivByName, uid = me, together = h.ivXp ~= nil }, now) }
end

return Ops
