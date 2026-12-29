-- 길드 창의 탭 셋 「보스」 「스킬」 「직급」(2026-11-24 저녁 — 사용자: "길드보스가 있고 … 길드랭킹 게시판이 또 생겨서 … 길드스킬을 길드원들은 버프스킬로 사용할수있어 …
--  길드 마스터는 길드 ui 에서 여러가지 직급을 만들수 있어야해 … 각각 길드원이 이번주에 컨텐츠 참여를 했는지, 점수는 몇이 나왔는지 볼수있어야하고
--  길드 스킬을 허용하는직급, 혀용하지않는직급, 부마스터, 마스터 등등 길드 관리권한이나 이런거 조절할수있는 ui 도 다 있어야하고").
--  셈 = shared/lune/sim/guildWar.luau · 서버 = server/lune/modules/guildWar.luau(패킷 GuildWar — { ok, why, war = 판, board? }) · 글 · 수 = 공방 js/lune/design/guildwar.js(data/guildwar.generated).
--  판(war — sim/guildWar.luau의 GW.view): total 이번 주 길드 점수 · joined/count 참여한 수 · entered/mine 내가 들어갔는가 · 내 기록(이번 주의 가장 높은 것) · blocked 이번 주에 다른 길드의 기록을 냈다(입장이 꺼진다 — 서버가 단다, S614) · rows 길드원 줄{ key, name, role, grade, gname, done, d } ·
--   pts 이번 주의 포인트 · rank 지난주의 순위 · used 찍은 수 · sk 스킬마다 찍은 수 · power 스킬마다 { lv, p } · grades 직급{ id, name, base, skill, manage } · canSkill · canManage · isMaster
--  이 탭들은 길드 창의 탭 줄 아래(L.top) ~ 까닭 줄 위(L.bottom)를 쓴다 — 「길드 나가기」 · 「길드 하우스로」는 「길드원」 「초대」 탭에만 있다. [창의 꼴 · 치수는 제가 정한 것]
--  env = { war 판, board 랭킹의 판, act(action, a, b) 서버에 부탁, refresh() 다시 그린다, sure(key, fn) · label(key, text) 한 번 더 눌러 확인, gradeBox 직급 이름 칸(한 번만 지은 것) }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local D = require(lune.data["guildwar.generated"])
local Format = require(lune.ui.format)
local Lang = require(lune.lang)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local W, L = D.words, D.layout
local ROW, RANK_ROW = L.row, L.rankRow
local SMALL = 20 -- 작은 단추의 높이

local Tabs = {}
Tabs.rankOn = false -- 「보스」 탭에서 길드 랭킹의 판을 보는 중
Tabs.rankLast = false -- 지난주의 판
Tabs.grade = nil :: number? -- 「직급」 탭에서 고른 직급의 번호
Tabs.IDS = { boss = true, skill = true, grade = true }
Tabs.LIST = { "boss", "skill", "grade" }

-- 직급의 이름: 처음의 이름(부길드장 · 길드원 · 수습 · 길드장)은 그 사람의 언어로 · 길드장이 지은 이름은 그대로(그리는 쪽은 raw로 그린다)
local START = { [D.grades.master] = true }
for _, g in D.grades.start do
	START[g.name] = true
end
function Tabs.gradeText(name: any): string
	local s = tostring(name or "")
	return if START[s] then Lang.t(s) else s
end

-- 스킬의 값(%): 소수 둘째 자리까지 · 뒤의 0은 뗀다(0.75% · 7.5% · 15%)
function Tabs.num(v: number): string
	return (string.gsub(string.gsub(("%.2f"):format(v), "0+$", ""), "%.$", ""))
end

-- ---------- 보스 ----------
-- 길드 랭킹의 판: 「이번 주」 「지난주」 「돌아가기」 · 칸 이름 · 줄(순위 · 길드 · 점수 · 그 순위가 받는 포인트)
function Tabs.rank(p: Frame, _ctx, w: number, env)
	local y = L.top
	local function week(last: boolean, text: string, x: number)
		local b = Ui.button(p, text, x, y, 72, function()
			Tabs.rankLast = last
			env.act("rank", if last then "last" else nil)
			env.refresh()
		end, { h = SMALL, font = "small", main = Tabs.rankLast == last })
		b.frame.Name = if last then "RankLast" else "RankThis"
	end
	week(false, W.rankThis, 0)
	week(true, W.rankLast, 76)
	Ui.button(p, W.rankBack, w - 84, y, 84, function()
		Tabs.rankOn = false
		env.refresh()
	end, { h = SMALL, font = "small" }).frame.Name = "RankBack"
	local hy = y + SMALL + 6
	local nameW = w - 5 - 40 - 64 - 52 - 8
	Ui.text(p, W.colRank, 0, hy, 38, { color = C.dim })
	Ui.text(p, W.colGuild, 40, hy, nameW, { color = C.dim })
	Ui.text(p, W.colScore, 40 + nameW + 4, hy, 64, { color = C.dim, align = "right" })
	Ui.text(p, W.colPts, w - 5 - 52, hy, 52, { color = C.dim, align = "right" })
	local ly = hy + 14
	local board = env.board
	local rows = if board and (board.last == true) == Tabs.rankLast then board.rows else nil
	local scroll = Ui.scroll(p, 0, ly, w, L.bottom - ly, (if rows then #rows else 0) * RANK_ROW, 3)
	scroll.Name = "Rank"
	if not rows then
		Ui.text(scroll, "…", 0, 2, w - 5, { color = C.dim })
		return
	end
	if #rows == 0 then
		Ui.text(scroll, W.rankEmpty, 0, 2, w - 5, { color = C.dim })
		return
	end
	local MarkView = require(script.Parent.markView) -- 길드 마크(2026-12-30 S908)
	local mw = MarkView.column(rows)
	for i, r in rows do
		local ry = (i - 1) * RANK_ROW
		local color = if r.mine then C.accent else C.text
		Ui.text(scroll, tostring(r.r), 0, ry + 2, 38, { color = if r.r <= 3 then C.gold else color, raw = true })
		MarkView.inColumn(scroll, r.mark, 40, ry + RANK_ROW / 2 - 1)
		Ui.text(scroll, tostring(r.name), 40 + mw, ry + 2, nameW - mw, { color = color, raw = true })
		Ui.text(scroll, Format.short(r.score), 40 + nameW + 4, ry + 2, 64, { color = color, align = "right", raw = true })
		Ui.text(scroll, tostring(r.pts), w - 5 - 52, ry + 2, 52, { color = if r.pts > 0 then C.gold else C.dim, align = "right", raw = true })
	end
end

function Tabs.boss(p: Frame, ctx, w: number, env)
	if Tabs.rankOn then
		Tabs.rank(p, ctx, w, env)
		return
	end
	local war = env.war
	local y = L.top
	Ui.text(p, D.boss.name, 0, y, w - 114, { font = "body", color = C.gold })
	-- 참여 n/max명: n = 지금 길드원 가운데 이번 주에 들어간 수(2026-12-11 S722 — joined는 나간 사람의 이번 주 기록도 세어(길드 점수에는 들어간다) 「4/3명」처럼 max를 넘었다)
	local joinedNow = 0
	for _, r in war.rows or {} do
		if r.done then
			joinedNow += 1
		end
	end
	Ui.text(p, Format.fill(W.joined, { n = joinedNow, max = war.count }), w - 110, y + 2, 110, { align = "right", color = C.dim })
	Ui.text(p, Format.fill(W.bossHead, { n = Format.short(war.total) }), 0, y + 18, w, {})
	Ui.text(p, if war.entered then Format.fill(W.bossMine, { n = Format.short(war.mine) }) else W.bossNone, 0, y + 32, w, { color = if war.entered then C.accent else C.dim })
	local town = ctx.inTown == nil or ctx.inTown() == true
	local inside = ctx.inGuildHouse ~= nil and ctx.inGuildHouse() == true
	local can = not war.blocked and town and not inside -- (2026-12-04 S614: 몇 번이든 들어간다 — 이번 주에 다른 길드의 기록을 냈을 때만 꺼진다)
	local bw = math.floor((w - 8) / 2)
	local enter = Ui.button(p, env.label("BossEnter", W.enter), 0, y + 48, bw, function()
		env.sure("BossEnter", function()
			env.act("enter")
		end)
	end, { main = can })
	enter:setEnabled(can)
	enter.frame.Name = "BossEnter"
	Ui.button(p, W.rankOpen, bw + 8, y + 48, bw, function()
		Tabs.rankOn = true
		env.act("rank", if Tabs.rankLast then "last" else nil)
		env.refresh()
	end).frame.Name = "RankOpen"
	local hint = if war.blocked then W.enterDone elseif not can then W.enterTown else Format.fill(W.bossTime, { n = D.boss.time })
	Ui.text(p, hint, 0, y + 48 + Ui.M.button + 3, w, { color = C.dim })
	-- 길드원마다: 직급 · 이름 · 이번 주 기록(들어가지 않았으면 —)
	local ly = y + 48 + Ui.M.button + 18
	local scroll = Ui.scroll(p, 0, ly, w, L.bottom - ly, #war.rows * ROW, 3)
	scroll.Name = "BossRows"
	for i, m in war.rows do
		local ry = (i - 1) * ROW
		Ui.text(scroll, Tabs.gradeText(m.gname), 0, ry + 3, 82, { color = if m.role == "master" then C.gold else C.dim, raw = true })
		Ui.text(scroll, tostring(m.name), 86, ry + 3, w - 5 - 86 - 74, { raw = true })
		Ui.text(scroll, if m.done then Format.short(m.d) else W.memberNot, w - 5 - 70, ry + 3, 70, { align = "right", raw = true, color = if m.done then C.accent else C.dim })
	end
end

-- ---------- 스킬 ----------
function Tabs.skill(p: Frame, _ctx, w: number, env)
	local war = env.war
	local y = L.top
	Ui.text(p, Format.fill(W.points, { n = war.used, max = war.pts }), 0, y, w - 114, { font = "body", color = C.gold })
	Ui.text(p, if war.rank > 0 then Format.fill(W.pointsFrom, { n = war.rank }) else W.pointsNone, w - 110, y + 2, 110, { align = "right", color = C.dim })
	local any = false
	for i, q in D.skills do
		local ry = y + 22 + (i - 1) * L.skillRow
		local lv = war.sk[q.id] or 0
		local pw = war.power[q.id] or { lv = 0, p = 0 }
		any = any or pw.lv > 0
		Ui.pic(p, q.icon, 0, ry)
		Ui.text(p, q.name, 30, ry, 120, {})
		Ui.text(p, Format.fill(W.level, { n = lv, max = q.max }), 154, ry, 50, { color = C.accent, raw = true })
		Ui.text(p, Format.fill(q.text, { p = Tabs.num(pw.p) }), 30, ry + 13, 180, { color = C.dim })
		if war.canManage then
			local left = war.pts - war.used
			local down = Ui.button(p, W.down, w - 64, ry, 30, function()
				env.act("skill", q.id, -1)
			end, { h = 24 })
			down:setEnabled(lv > 0)
			down.frame.Name = "Down_" .. q.id
			local up = Ui.button(p, W.up, w - 30, ry, 30, function()
				env.act("skill", q.id, 1)
			end, { h = 24, main = left > 0 and lv < q.max })
			up:setEnabled(left > 0 and lv < q.max)
			up.frame.Name = "Up_" .. q.id
		end
	end
	local hy = y + 22 + #D.skills * L.skillRow + 2
	Ui.text(p, W.skillHint, 0, hy, w, { color = C.dim, lines = 2 })
	if not war.canManage then
		Ui.text(p, W.noManage, 0, hy + 30, w, { color = C.dim, lines = 2 })
	end
	local by = L.bottom - Ui.M.button - 16
	local can = war.canSkill and any
	local use = Ui.button(p, W.use, 0, by, w, function()
		env.act("use")
	end, { main = can })
	use:setEnabled(can)
	use.frame.Name = "SkillUse"
	if not war.canSkill then
		Ui.text(p, W.useNo, 0, by + Ui.M.button + 2, w, { color = C.dim })
	elseif not any then
		Ui.text(p, W.useZero, 0, by + Ui.M.button + 2, w, { color = C.dim })
	end
end

-- ---------- 직급 ----------
-- 위: 직급의 줄(길드장 = 모든 권한 · 그 아래 직급마다 이름 · 「스킬 사용」 · 「관리」 — 길드장은 눌러 켜고 끈다). 줄을 누르면 그 직급을 고른다.
-- 가운데: 길드장 = 이름 칸 + 「직급 추가」 「이름 고치기」 「삭제」(고친 이름 · 지우는 것은 고른 직급)
-- 아래: 직급 주기 — 길드원(길드원 자리의 사람)마다 지금의 직급 · 「주기」(위에서 고른 직급을 준다 — 길드장 · 관리 직급)
function Tabs.gradeTab(p: Frame, _ctx, w: number, env)
	local war = env.war
	local y = L.top
	local PW = L.permW
	local xManage = w - 5 - PW
	local xSkill = xManage - PW - 4
	Ui.text(p, W.gradeHead, 0, y, 80, { color = C.dim })
	Ui.text(p, W.permSkill, xSkill - 14, y, PW + 14, { color = C.dim, align = "right" })
	Ui.text(p, W.permManage, xManage, y, PW, { color = C.dim, align = "right" })
	local picked = nil
	for _, g in war.grades do
		if g.id == Tabs.grade then
			picked = g
		end
	end
	if not picked then
		Tabs.grade = nil
	end
	local ly = y + 14
	local n = #war.grades + 1
	local scroll = Ui.scroll(p, 0, ly, w, L.gradeRows * ROW, n * ROW, 3)
	scroll.Name = "Grades"
	Ui.text(scroll, Tabs.gradeText(D.grades.master), 0, 3, 110, { color = C.gold, raw = true })
	Ui.text(scroll, W.masterAll, xSkill - 14, 3, PW * 2 + 18, { color = C.gold, align = "right" })
	for i, g in war.grades do
		local ry = i * ROW
		if Tabs.grade == g.id then
			Ui.box(scroll, 0, ry, w - 5, ROW - 1, C.panelHot or C.panel2)
		end
		Ui.text(scroll, Tabs.gradeText(g.name), 0, ry + 3, xSkill - 4, { raw = true, color = if g.base == "officer" then C.accent else C.text })
		local hit = Ui.group(scroll, 0, ry, xSkill - 4, ROW, "Grade" .. g.id)
		Ui.hit(hit).Activated:Connect(function()
			Tabs.grade = if Tabs.grade == g.id then nil else g.id
			env.refresh()
		end)
		for _, perm in { { "skill", xSkill }, { "manage", xManage } } do
			local on = g[perm[1]] == true
			if war.isMaster then
				local b = Ui.button(scroll, if on then W.permOn else W.permOff, perm[2], ry, PW, function()
					env.act("gradePerm", g.id, perm[1])
				end, { h = ROW - 1, font = "small", main = on })
				b.frame.Name = ("Perm_%s_%d"):format(perm[1], g.id)
			else
				Ui.text(scroll, if on then W.permOn else W.permOff, perm[2], ry + 3, PW, { align = "right", color = if on then C.accent else C.dim })
			end
		end
	end
	-- 길드장: 이름 칸 + 단추 셋
	local fy = ly + L.gradeRows * ROW + 4
	if war.isMaster then
		local box = env.gradeBox
		local fx = 96
		local function named(fn: (string) -> ())
			local text = if box then box.Text else ""
			if text ~= "" then
				fn(text)
				if box then
					box.Text = ""
				end
			end
		end
		Ui.button(p, W.add, fx, fy, 66, function()
			named(function(text)
				env.act("gradeAdd", text)
			end)
		end, { h = SMALL, font = "small" }).frame.Name = "GradeAdd"
		local rename = Ui.button(p, W.renameBtn, fx + 70, fy, 76, function()
			named(function(text)
				if picked then
					env.act("gradeName", picked.id, text)
				end
			end)
		end, { h = SMALL, font = "small" })
		rename:setEnabled(picked ~= nil)
		rename.frame.Name = "GradeName"
		local canDel = picked ~= nil and picked.base == "member"
		local del = Ui.button(p, env.label("GradeDel", W.del), fx + 150, fy, w - fx - 150, function()
			env.sure("GradeDel", function()
				if picked then
					env.act("gradeDel", picked.id)
				end
			end)
		end, { h = SMALL, font = "small" })
		del:setEnabled(canDel)
		del.frame.Name = "GradeDel"
	else
		Ui.text(p, W.masterOnly, 0, fy + 4, w, { color = C.dim })
	end
	-- 직급 주기
	local ay = fy + SMALL + 6
	-- (제목과 안내를 한 줄에 — 직급의 줄을 다섯 줄 보이게 하느라 줄 하나를 아꼈다: Studio에서 지어 보니 넷째 뒤의 직급이 목록 아래로 숨었다)
	local headW = Ui.measure(W.assignHead)
	Ui.text(p, W.assignHead, 0, ay, headW, { color = C.accent })
	if war.canManage then
		Ui.text(p, W.assignHint, headW + 8, ay, w - headW - 8, { color = C.dim })
	end
	local my = ay + 14
	local list = {}
	for _, m in war.rows do
		if m.role == "member" then
			table.insert(list, m)
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	local members = Ui.scroll(p, 0, my, w, L.bottom - my, #list * ROW, 3)
	members.Name = "Assign"
	local canGive = war.canManage and picked ~= nil and picked.base == "member"
	for i, m in list do
		local ry = (i - 1) * ROW
		Ui.text(members, tostring(m.name), 0, ry + 3, 120, { raw = true })
		Ui.text(members, Tabs.gradeText(m.gname), 124, ry + 3, w - 5 - 124 - L.giveW - 4, { raw = true, color = C.dim })
		if war.canManage then
			local b = Ui.button(members, W.giveBtn, w - 5 - L.giveW, ry, L.giveW, function()
				if picked then
					env.act("assign", m.key, picked.id)
				end
			end, { h = ROW - 1, font = "small" })
			b:setEnabled(canGive and picked ~= nil and m.grade ~= picked.id)
			b.frame.Name = "Give" .. i
		end
	end
end

-- 그 탭을 그린다(판이 아직 없으면 「…」)
function Tabs.draw(id: string, p: Frame, ctx, w: number, env)
	if not env.war then
		Ui.text(p, "…", 0, L.top, w, { color = C.dim })
		return
	end
	if id == "boss" then
		Tabs.boss(p, ctx, w, env)
	elseif id == "skill" then
		Tabs.skill(p, ctx, w, env)
	else
		Tabs.gradeTab(p, ctx, w, env)
	end
end

return Tabs
