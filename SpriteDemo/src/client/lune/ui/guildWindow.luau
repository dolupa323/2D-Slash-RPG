-- 길드 창(L · Lv.30부터 — 2026-11-24 사용자: "우리 길드시스템도 도입되어야하고 길드 하우스도 만들수있게하고 , 기존 ui 나 시스템과 충돌나서 고장나는일 없어야하고").
--  셈 = shared/lune/sim/guild.luau · 서버 = server/lune/modules/guild.luau(패킷 Guild — 돌려주는 것 { ok, why, view }) · 글 · 수 = 공방 js/lune/design/ui.js GUILD(data/ui.generated의 guild).
--  길드가 없을 때: 「길드가 없다」 + 받은 초대(받기 · 거절). 다솜 앞에서 열었으면(arg = "clerk") 이름 칸 + 「길드 만들기」.
--  길드가 있을 때: 이름 · 사람 수 · 공지(고칠 수 있는 직위면 「고치기」) · 탭 둘(길드원 / 초대) · 「길드 나가기」(한 번 더 눌러 확인).
--   길드원 줄을 누르면 그 사람에게 할 수 있는 일(내보내기 · 직위 바꾸기 · 길드장 넘기기 — 한 번 더 눌러 확인)이 아래에 뜬다.
--   다솜 앞에서 열었으면 맨 아래에 「길드 하우스 열기」(길드장 · 아직 없을 때) / 「길드 하우스로」.
--  탭 「보스」 「스킬」 「직급」(2026-11-24 저녁) = ui/guildWarTabs.luau — 탭 줄 아래를 다 쓴다(그 탭들에서는 「길드 나가기」 · 「길드 하우스로」가 없다).
--  이름 칸 · 공지 칸 · 직급 이름 칸은 한 번만 짓는다(다시 지으면 적던 글이 끊긴다 — 파티 찾기 창과 같다). 나머지는 그릴 때마다 다시 짓는다.
--  [창의 꼴 · 치수는 제가 정한 것]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local Format = require(lune.ui.format)
local Lang = require(lune.lang)
local Ui = require(script.Parent.ui)
local MarkView = require(script.Parent.markView) -- 길드 마크(2026-12-30 S908)
local MARK = require(lune.data["guildmark.generated"])
local WarTabs = require(script.Parent.guildWarTabs) -- 탭 「보스」 「스킬」 「직급」(2026-11-24 저녁 — 길드 보스 · 랭킹 · 스킬 · 직급)
local WAR = require(lune.data["guildwar.generated"])
local CLASSES = require(lune.data["classes.generated"]) -- 받은 가입 신청의 직업 이름(2026-11-30)

local C = Ui.COLOR
local G = UI.guild
local WORDS, ROLES, RULE = G.words, G.roles, G.rule
local W = 300
local ROW = 18 -- 길드원 · 초대할 사람 한 줄
local LIST_H = ROW * 6 -- 목록의 높이(여섯 줄 — 넘으면 스크롤)
local BTN = Ui.M.button
local POLL = 20 -- 열려 있는 동안 다시 읽는 간격(초)
local SURE = 6 -- 「한 번 더」가 살아 있는 시간(초 — 2026-11-24 밤: 3초는 읽고 다시 누르기에 짧았다)

local GuildWindow = {}
GuildWindow.W, GuildWindow.ROW, GuildWindow.LIST_H = W, ROW, LIST_H
GuildWindow.SURE = SURE
GuildWindow.tab = "members"
GuildWindow.NAME_W = 150 -- 「Lv.150 이름」의 폭
GuildWindow.ROLE_W = 56 -- 직위의 폭
GuildWindow.HERE_W = 60 -- 「접속 중」의 폭(영문 Online now)
-- 마지막 접속의 글(2026-12-01 밤): 1시간 아래 = 「n분 전」(1분 아래도 1분) · 하루 아래 = 「n시간 전」 · 그 위 = 「n일 전」
function GuildWindow.seenText(ago: number): string
	ago = math.max(0, ago)
	if ago < 3600 then
		return Format.fill(WORDS.seenMin, { n = math.max(1, math.floor(ago / 60)) })
	elseif ago < 86400 then
		return Format.fill(WORDS.seenHour, { n = math.floor(ago / 3600) })
	end
	return Format.fill(WORDS.seenDay, { n = math.floor(ago / 86400) })
end

-- 위에서부터의 자리. 공지 = 제목 한 줄(18) + 글 두 줄(32 ~ 58) → 탭은 62부터(시험 185가 겹치지 않는지 잰다)
local LIST_Y = 80
local Y = { head = 0, notice = 18, tabs = 62, list = LIST_Y, act = LIST_Y + LIST_H + 4, leave = LIST_Y + LIST_H + 4 + BTN + 4, clerk = LIST_Y + LIST_H + 4 + (BTN + 4) * 2, why = LIST_Y + LIST_H + 4 + (BTN + 4) * 3 }
GuildWindow.Y = Y
-- 길드가 없을 때의 자리(2026-11-24 — Studio에서 지어 보니 받은 초대의 단추가 「길드 만들기」 줄과 겹쳤다): 안내 두 줄(20 ~ 46) · 받은 초대 = 글 두 줄(54 ~ 80) + 단추(84 ~ 110)
--  · 다솜 앞 = 드는 값 한 줄(122) + 이름 칸과 「길드 만들기」(138 ~ 164). 초대가 없어도 자리는 그대로다(이름 칸은 한 번만 짓는다)
local NONE = { hint = 20, ask = 54, askBtn = 84, cost = 122, make = 138, find = 172 }
-- 길드 찾기 · 가입 신청(2026-11-25 사용자 "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게" · "메이플처럼 길드가입하지않은 유저가 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입이 되는 형식"): 줄 하나(172) · 제목 · 이름 칸과 「찾기」(186 ~) · 찾은 길드(이름 + 「가입 신청」 · 길드장과 길드원 수)
--  신청 중이면 이름 칸 대신 「○○에 가입 신청 중」 · 「신청 취소」. 다솜 앞의 「길드 만들기」 줄 = 이름 칸 · 「중복 확인」 · 「길드 만들기」(만들기는 확인을 통과한 이름일 때만)
GuildWindow.NONE = NONE
-- 추천 길드 · 찾은 길드의 목록(2026-11-30 — 디스코드 「길드 추천」의 의견: "추천 길드같은 시스템을 만들어서 어떤 이름의 길드들이 있는지 더 많이 알 수 있게" · "길드원 수나 보스전 랭킹 순위같은거 뜨면" → 사용자 "이 스크린샷 의견 반영해주고"):
--  길드가 없을 때 안내 두 줄 아래의 빈 띠에 — 제목 한 줄 + 줄들(스크롤). 띠의 위 = 안내 아래(52) · 다시 가입까지 남은 시간이 적혀 있으면 그 아래(82) · 받은 초대가 있으면 그 단추 아래(114)
--  · 띠의 아래 = 「길드 찾기」의 줄 위(168) · 다솜 앞이면 「길드 만들기」의 값 줄 위(118). 두 줄도 못 들어가면 그리지 않는다(다솜 앞에서 초대를 받고 있을 때).
--  줄 = 길드 이름(NAME) · 길드원 수(COUNT) · 길드 보스 순위(RANK) · 「신청」(BTN — 신청한 길드는 「신청함」 · 가득 찬 길드는 「가득」) [자리 · 폭은 제가 정한 것]
local LIST = { top = 52, topRejoin = 82, topAsk = 114, bottom = NONE.find - 4, bottomClerk = NONE.cost - 4, head = 13, name = { 0, 118 }, count = { 120, 36 }, rank = { 158, 70 }, btn = 62, min = 2 }
GuildWindow.LIST = LIST
-- 받은 가입 신청의 줄(2026-11-30 — 같은 글: "프로필같은 것도 넣어서 길드 가입 신청이 왔을때 직업군이나 레벨같은 걸 알 수 있으면"): 두 줄 — 「신청」 Lv · 이름 + 수락 · 거절 / 그 아래 직업 · 전투력
local APP_ROW = 30
GuildWindow.APP_ROW = APP_ROW
-- 그 띠에 들어가는 줄 수와 자리: 위 y · 보이는 줄 수(min보다 적으면 0)
function GuildWindow.listBand(clerk: boolean, asked: boolean, waiting: boolean): (number, number)
	local top = if asked then LIST.topAsk elseif waiting then LIST.topRejoin else LIST.top
	local bottom = if clerk then LIST.bottomClerk else LIST.bottom
	local rows = math.floor((bottom - (top + LIST.head)) / ROW)
	return top, if rows >= LIST.min then rows else 0
end
-- 받은 신청의 둘째 줄: 「직업 · 전투력 12,345」(전투력을 모르는 옛 신청은 직업만)
function GuildWindow.appInfo(class: any, power: any): string
	local c = CLASSES.classes[class]
	local name = Lang.t((c and c.name) or tostring(class))
	if typeof(power) ~= "number" or power <= 0 then
		return name
	end
	return GuildWindow.fill(WORDS.appInfo, { "c", "p" }, { name, Format.comma(power) })
end
-- 직급의 이름 칸(「직급」 탭 · 길드장 — 한 번만 짓는다): 직급의 줄 아래(ui/guildWarTabs.luau의 gradeTab과 같은 자리)
local GRADE_FIELD = { x = 0, y = WAR.layout.top + 14 + WAR.layout.gradeRows * WAR.layout.row + 4, w = 92, h = 20 }
GuildWindow.GRADE_FIELD = GRADE_FIELD

GuildWindow.MARK_W = 48 -- 「마크」 단추의 폭
function GuildWindow.size(): (number, number)
	return W, Y.why + 14
end

-- 초대의 글 「○○ 님이 길드 「△△」에 초대했다」: 틀을 먼저 그 사람의 언어로 바꾸고 이름을 넣는다 — 이름은 사람이 지은 것이라 바꾸지 않는다(그리는 쪽은 raw로 그린다).
--  영문 틀의 자리는 {1} · {2}(틀에 나온 차례 = 사람 · 길드 — shared/lune/lang.luau)
-- 틀의 글을 그 사람의 언어로 바꾼 뒤 자리를 채운다(이름처럼 사람이 지은 글은 바꾸지 않는다 — askText와 같은 셈): keys = 틀의 자리 이름(차례 = 영문의 {1} · {2} …)
function GuildWindow.fill(t: string, keys: { string }, vals: { any }): string
	local out = Lang.t(t)
	for i, key in keys do
		local v = tostring(vals[i])
		out = string.gsub(out, "{" .. key .. "}", function()
			return v
		end)
		out = string.gsub(out, "{" .. i .. "}", function()
			return v
		end)
	end
	return out
end
function GuildWindow.askText(name: any, guild: any): string
	local t = Lang.t(WORDS.ask)
	local who, what = tostring(name), tostring(guild)
	for _, slot in { "{name}", "{1}" } do
		t = string.gsub(t, slot, function()
			return who
		end)
	end
	for _, slot in { "{guild}", "{2}" } do
		t = string.gsub(t, slot, function()
			return what
		end)
	end
	return t
end

function GuildWindow.line(level: number, name: string): string
	return ("Lv.%d %s"):format(level, name)
end

function GuildWindow.build(body: Frame, ctx, w: number, _h: number, arg: any)
	local view = {}
	local alive = true
	local clerk = arg == "clerk"
	local holder: Frame? = nil
	local selected: string? = nil -- 고른 길드원의 열쇠
	local editing = false -- 공지를 고치는 중
	local armed = { key = "", at = -99 } -- 「한 번 더」: 어느 단추를 언제 눌렀나
	local sentAt = {} -- [사람 번호] = 초대를 보낸 때
	local listScroll: any, listPos = nil, 0 -- 추천 길드의 목록(다시 지어도 넘겨 보던 자리를 지킨다 — 열려 있는 동안 20초마다 다시 받는다)
	-- 늘 있는 것: 직급 이름 칸(「직급」 탭 · 길드장) · 이름 칸 · 공지 칸 · 까닭 줄
	local findBox = Ui.field(body, 0, NONE.find + 14, w - 64, BTN, WORDS.findName) -- 길드 찾기(2026-11-25)
	findBox.Parent.Visible = false
	local gradeBox = Ui.field(body, GRADE_FIELD.x, GRADE_FIELD.y, GRADE_FIELD.w, GRADE_FIELD.h, WAR.words.gradeField)
	gradeBox.Parent.Visible = false
	local nameBox = Ui.field(body, 0, NONE.make, w - 158, BTN, WORDS.clerkName)
	local makeBtn = nil -- 「길드 만들기」(중복 확인을 통과한 이름일 때만 눌린다)
	local checked = "" -- 서버가 통과시킨 이름(got.checked)
	local noticeBox = Ui.field(body, 0, Y.notice + 14, w - 112, 18, WORDS.notice)
	local why = Ui.text(body, "", 0, Y.why, w, { color = C.red })

	local function act(action: string, a: any, b: any)
		if ctx.guildDo then
			ctx.guildDo(action, a, b)
		end
	end
	-- 한 번 더 눌러야 하는 단추: 처음 누르면 글이 「한 번 더」로 바뀌고 SURE초 안에 다시 누르면 한다
	local function sure(key: string, fn: () -> ()): boolean
		if armed.key == key and os.clock() - armed.at < SURE then
			armed.key, armed.at = "", -99
			fn()
			view.refresh()
			return true
		end
		armed.key, armed.at = key, os.clock()
		task.delay(SURE + 0.1, function()
			if alive and armed.key == key and os.clock() - armed.at >= SURE then
				armed.key = ""
				pcall(view.refresh)
			end
		end)
		view.refresh()
		return false
	end
	local function label(key: string, text: string): string
		return if armed.key == key and os.clock() - armed.at < SURE then WORDS.sure else text
	end

	-- 길드가 없을 때
	local function none(p: Frame, got)
		Ui.text(p, WORDS.none, 0, Y.head, w, { font = "body", color = C.gold })
		Ui.text(p, WORDS.noneHint, 0, NONE.hint, w, { color = C.dim, lines = 2 })
		-- 길드를 나온 뒤 하루는 다시 가입하지 못한다(2026-11-24 밤 — 서버 modules/guild.luau의 rejoin): 남은 시간을 받은 초대의 자리에 적는다(그동안은 초대가 오지 않는다)
		if typeof(got.rejoin) == "number" and got.rejoin > 0 and not got.ask then
			local minutes = math.ceil(got.rejoin / 60)
			Ui.text(p, Format.fill(G.why.rejoin, { a = minutes // 60, b = minutes % 60 }), 0, NONE.ask, w, { color = C.gold, lines = 2 })
		end
		if got.ask then
			Ui.text(p, GuildWindow.askText(got.ask.name, got.ask.guild), 0, NONE.ask, w, { lines = 2, raw = true })
			local bw = math.floor((w - 8) / 2)
			Ui.button(p, WORDS.yes, 0, NONE.askBtn, bw, function()
				act("accept")
			end, { main = true }).frame.Name = "Accept"
			Ui.button(p, WORDS.no, bw + 8, NONE.askBtn, bw, function()
				act("decline")
			end).frame.Name = "Decline"
		end
		-- 추천 길드 · 찾은 길드(위 LIST — 2026-11-30)
		local waiting = typeof(got.rejoin) == "number" and got.rejoin > 0
		local top, rowsN = GuildWindow.listBand(clerk, got.ask ~= nil and got.ask ~= false, waiting)
		local gl = got.list
		listScroll = nil
		if rowsN > 0 and typeof(gl) == "table" and typeof(gl.rows) == "table" then
			Ui.text(p, if gl.found then WORDS.listFound else WORDS.listHead, 0, top, w, { color = C.accent })
			if #gl.rows == 0 then
				Ui.text(p, WORDS.listEmpty, 0, top + LIST.head + 3, w, { color = C.dim })
			else
				local scroll = Ui.scroll(p, 0, top + LIST.head, w, rowsN * ROW, #gl.rows * ROW, 3)
				scroll.Name = "GuildList"
				listScroll = scroll
				pcall(function()
					scroll.CanvasPosition = Vector2.new(0, math.min(listPos, math.max(0, (#gl.rows - rowsN) * ROW)))
				end)
				local mine = got.apply and got.apply.gid
				local mw = MarkView.column(gl.rows) -- (길드 마크의 칸 — S908)
				for i, r in gl.rows do
					local y = (i - 1) * ROW
					local full = r.n >= r.max
					MarkView.inColumn(scroll, r.mark, LIST.name[1], y + ROW / 2 - 1)
					Ui.text(scroll, tostring(r.name), LIST.name[1] + mw, y + 3, LIST.name[2] - mw, { raw = true, color = if r.gid == mine then C.gold else C.text })
					Ui.text(scroll, GuildWindow.fill(WORDS.listCount, { "n", "max" }, { r.n, r.max }), LIST.count[1], y + 3, LIST.count[2], { raw = true, align = "right", color = if full then C.red else C.dim })
					if r.rank then
						Ui.text(scroll, GuildWindow.fill(WORDS.listRank, { "r" }, { r.rank }), LIST.rank[1], y + 3, LIST.rank[2], { raw = true, align = "right", color = if r.rank <= 3 then C.gold else C.dim })
					end
					local text = if r.gid == mine then WORDS.listApplied elseif full then WORDS.listFull else WORDS.listApply
					local b = Ui.button(scroll, text, w - 5 - LIST.btn, y, LIST.btn, function()
						act("apply", r.gid)
					end, { h = ROW - 2, font = "small", main = r.gid ~= mine and not full })
					b.frame.Name = "ListApply" .. i
					b:setEnabled(r.gid ~= mine and not full and not waiting)
				end
			end
		end
		makeBtn = nil
		if clerk then
			local cost = string.gsub(string.gsub(WORDS.clerkMakeCost, "{n}", Format.comma(RULE.cost)), "{lv}", tostring(RULE.from))
			Ui.text(p, cost, 0, NONE.cost, w, { color = C.dim })
			checked = if typeof(got.checked) == "string" then got.checked else ""
			Ui.button(p, WORDS.check, w - 152, NONE.make, 64, function()
				local name = nameBox.Text
				if name ~= "" then
					act("check", name)
				end
			end, { font = "small" }).frame.Name = "Check"
			makeBtn = Ui.button(p, WORDS.clerkMake, w - 84, NONE.make, 84, function()
				local name = nameBox.Text
				if name ~= "" and name == checked then
					act("create", name)
				elseif name ~= "" then
					why:set(G.why.needCheck) -- (확인한 뒤 이름을 고쳤다 — 다시 확인해야 한다)
				end
			end, { main = true })
			makeBtn.frame.Name = "Make"
			makeBtn:setEnabled(checked ~= "") -- (중복 확인을 통과한 이름이 있을 때 — 누를 때 그 이름인지 다시 본다)
		end
		-- 길드 찾기 · 가입 신청(2026-11-25 사용자 "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게" · "메이플처럼 길드가입하지않은 유저가 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입이 되는 형식")
		local fy = NONE.find
		Ui.box(p, 0, fy, w, 1, C.line)
		Ui.text(p, WORDS.findHead, 0, fy + 3, w, { color = C.dim })
		local ap = got.apply
		findBox.Parent.Visible = not ap
		if ap then
			Ui.text(p, GuildWindow.fill(WORDS.applying, { "name" }, { ap.name }), 0, fy + 16, w, { lines = 2, raw = true })
			Ui.button(p, WORDS.unapply, w - 90, fy + 46, 90, function()
				act("unapply")
			end, { h = 20, font = "small" }).frame.Name = "Unapply"
			return
		end
		Ui.button(p, WORDS.find, w - 58, fy + 14, 58, function()
			act("find", findBox.Text) -- (빈 칸으로 누르면 찾기를 거두고 추천 길드로 돌아간다 — 2026-11-30 · 이름의 한 토막만 적어도 된다)
		end, { font = "small" }).frame.Name = "Find"
		local f = got.found
		if f then
			local ry = fy + 14 + BTN + 6
			local mw = MarkView.at(p, f.mark, 0, ry + 8)
			Ui.text(p, tostring(f.name), mw, ry + 2, w - 96 - mw, { font = "body", color = C.gold, raw = true })
			local line = GuildWindow.fill(WORDS.card, { "m", "n", "max" }, { f.master, f.n, f.max })
			Ui.text(p, line, 0, ry + 18, w - 96, { color = C.dim, raw = true })
			if f.rank then -- 길드 보스 순위(2026-11-30 — 이번 주의 판에 든 길드만)
				Ui.text(p, GuildWindow.fill(WORDS.cardRank, { "r" }, { f.rank }), 0, ry + 31, w - 96, { color = C.gold, raw = true })
			end
			local can = typeof(got.rejoin) ~= "number" or got.rejoin <= 0
			local ab = Ui.button(p, WORDS.apply, w - 90, ry, 90, function()
				act("apply", f.gid)
			end, { main = true })
			ab.frame.Name = "Apply"
			ab:setEnabled(can and f.n < f.max)
		end
	end

	-- 길드원 목록
	local function members(p: Frame, g)
		local scroll = Ui.scroll(p, 0, Y.list, w, LIST_H, #g.members * ROW, 3)
		scroll.Name = "Members"
		for i, m in g.members do
			local y = (i - 1) * ROW
			local on = selected == m.key
			if on then
				Ui.box(scroll, 0, y, w - 5, ROW - 1, C.panelHot or C.panel2)
			end
			Ui.text(scroll, ROLES[m.role] or "", 0, y + 3, GuildWindow.ROLE_W, { color = if m.role == "master" then C.gold elseif m.role == "officer" then C.accent else C.dim })
			Ui.text(scroll, GuildWindow.line(m.level, m.name), GuildWindow.ROLE_W + 4, y + 3, GuildWindow.NAME_W, { raw = true, color = if m.key == g.me then C.accent else C.text })
			if m.here then
				Ui.text(scroll, WORDS.here, w - 5 - GuildWindow.HERE_W, y + 3, GuildWindow.HERE_W, { align = "right", color = C.green or C.accent })
			elseif (m.seen or 0) > 0 then -- 마지막 접속(2026-12-01 밤 유저 의견 "길드원 최근 접속 시각같은 것도 추가해서 길드 관리하기 편하게"): 「3분 전」 · 「5시간 전」 · 「2일 전」
				Ui.text(scroll, GuildWindow.seenText(os.time() - m.seen), w - 5 - GuildWindow.HERE_W, y + 3, GuildWindow.HERE_W, { align = "right", color = C.dim })
			end
			local hit = Ui.group(scroll, 0, y, w - 5, ROW, "Row" .. i)
			Ui.hit(hit).Activated:Connect(function()
				selected = if selected == m.key then nil else m.key
				armed.key = ""
				view.refresh()
			end)
		end
		-- 고른 사람에게 할 수 있는 일
		local target = nil
		for _, m in g.members do
			if m.key == selected then
				target = m
			end
		end
		if target and target.key ~= g.me then
			local x = 0
			local function button(key: string, text: string, bw: number, fn: () -> ())
				local b = Ui.button(p, label(key, text), x, Y.act, bw, function()
					sure(key, fn)
				end)
				b.frame.Name = key
				x += bw + 4
			end
			local canKick = g.role == "master" or (g.role == "officer" and target.role == "member")
			if canKick then
				button("Kick", WORDS.kick, 76, function()
					act("kick", target.key)
				end)
			end
			if g.can.master and target.role ~= "master" then
				button("Role", if target.role == "officer" then WORDS.down else WORDS.up, 104, function()
					act("role", target.key, if target.role == "officer" then "member" else "officer")
				end)
				button("Give", WORDS.give, 108, function()
					act("master", target.key)
				end)
			end
		end
	end

	-- 초대할 사람 목록(이 서버의 사람 가운데 길드가 없고 레벨이 되는 사람)
	local function invites(p: Frame, got)
		local who = got.who or {}
		local apps = got.apps or {}
		local scroll = Ui.scroll(p, 0, Y.list, w, LIST_H, #apps * APP_ROW + #who * ROW, 3)
		scroll.Name = "Who"
		-- 받은 가입 신청(2026-11-25 사용자 "길드이름도 닉네임처럼 중복확인을 누르고 통과되면 만들수있게" · "메이플처럼 길드가입하지않은 유저가 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입이 되는 형식"): 「신청」 표 · Lv · 이름 · 수락 · 거절
		for i, a in apps do
			local y = (i - 1) * APP_ROW
			Ui.text(scroll, WORDS.appTag, 0, y + 3, 30, { color = C.green or C.accent }) -- (그 전의 Ui.GUILD_TINT는 11-25 이름표 롤백 때 없어진 칸이라 색이 비어 있었다 — 2026-11-30)
			Ui.text(scroll, GuildWindow.line(a.level, a.name), 32, y + 3, w - 32 - 100, { raw = true })
			Ui.text(scroll, GuildWindow.appInfo(a.class, a.power), 32, y + 16, w - 32 - 8, { raw = true, color = C.dim }) -- 직업 · 전투력(2026-11-30 — 누굴 받을지 고르게)
			Ui.button(scroll, WORDS.approve, w - 5 - 96, y, 46, function()
				act("approve", a.key)
			end, { h = ROW - 2, font = "small", main = true }).frame.Name = "Approve" .. i
			Ui.button(scroll, WORDS.reject, w - 5 - 48, y, 46, function()
				act("reject", a.key)
			end, { h = ROW - 2, font = "small" }).frame.Name = "Reject" .. i
		end
		for i0, o in who do
			local i = i0
			local y = #apps * APP_ROW + (i0 - 1) * ROW
			Ui.text(scroll, GuildWindow.line(o.level, o.name), 0, y + 3, w - 70, { raw = true })
			local sent = sentAt[o.id] ~= nil and os.clock() - sentAt[o.id] < SURE
			local b = Ui.button(scroll, if sent then WORDS.sent else WORDS.invite, w - 5 - 56, y, 56, function()
				sentAt[o.id] = os.clock()
				act("invite", o.id)
			end, { h = ROW - 2, font = "small" })
			b:setEnabled(not sent)
			b.frame.Name = "Invite" .. i
		end
		if #who == 0 and #apps == 0 then
			Ui.text(p, WORDS.inviteHead, 0, Y.list + 4, w, { color = C.dim })
		end
	end

	local function guild(p: Frame, got)
		local g = got.guild
		-- 길드 마크(S908): 이름 왼쪽 · 만들고 바꿀 수 있는 사람(길드장 · 부길드장)에게는 사람 수 왼쪽에 「마크」 단추 → 「길드 마크」 창(ui/markWindow.luau)
		local mw = MarkView.at(p, g.mark, 0, Y.head + 6)
		local canMark = g.can.mark == true and ctx.openMark ~= nil
		Ui.text(p, g.name, mw, Y.head, w - 84 - mw - (if canMark then GuildWindow.MARK_W + 4 else 0), { font = "body", color = C.gold, raw = true })
		if canMark then
			Ui.button(p, MARK.words.open, w - 84 - GuildWindow.MARK_W, Y.head - 2, GuildWindow.MARK_W, function()
				ctx.openMark()
			end, { h = 18, font = "small" }).frame.Name = "MarkOpen"
		end
		Ui.text(p, (string.gsub(string.gsub(WORDS.members, "{n}", tostring(g.count)), "{max}", tostring(g.max))), w - 80, Y.head + 2, 80, { align = "right", color = C.dim })
		-- 공지
		Ui.text(p, WORDS.notice, 0, Y.notice, 60, { color = C.accent })
		if editing and g.can.notice then
			Ui.button(p, WORDS.save, w - 108, Y.notice + 14, 52, function()
				editing = false
				act("notice", noticeBox.Text)
			end, { h = 18, font = "small", main = true }).frame.Name = "Save"
			Ui.button(p, WORDS.cancel, w - 52, Y.notice + 14, 52, function()
				editing = false
				view.refresh()
			end, { h = 18, font = "small" }).frame.Name = "Cancel"
		else
			Ui.text(p, if g.notice ~= "" then g.notice else WORDS.noticeEmpty, 0, Y.notice + 14, if g.can.notice then w - 60 else w, { color = if g.notice ~= "" then C.text else C.dim, lines = 2, raw = g.notice ~= "" })
			if g.can.notice then
				Ui.button(p, WORDS.edit, w - 52, Y.notice + 14, 52, function()
					editing = true
					noticeBox.Text = g.notice
					view.refresh()
				end, { h = 18, font = "small" }).frame.Name = "Edit"
			end
		end
		-- 탭
		local tx = 0
		local function tab(id: string, text: string)
			local t = Ui.tab(p, text, tx, Y.tabs, function()
				GuildWindow.tab = id
				selected = nil
				WarTabs.rankOn = false
				if WarTabs.IDS[id] and ctx.warFetch then
					ctx.warFetch()
				end
				view.refresh()
			end)
			t:setOn(GuildWindow.tab == id)
			tx += t.width + 18
		end
		tab("members", WORDS.tabMembers)
		if g.can.invite then
			tab("invite", if got.apps and #got.apps > 0 then WORDS.tabInvite .. " " .. #got.apps else WORDS.tabInvite) -- (받은 가입 신청의 수 — 2026-11-25)
		elseif GuildWindow.tab == "invite" then
			GuildWindow.tab = "members"
		end
		-- 보스 · 스킬 · 직급(2026-11-24 저녁 — ui/guildWarTabs.luau): 이 탭들은 탭 줄 아래를 다 쓴다(「길드 나가기」 · 「길드 하우스로」는 앞의 두 탭에만)
		for _, id in WarTabs.LIST do
			tab(id, WAR.words.tabs[id])
		end
		if WarTabs.IDS[GuildWindow.tab] then
			WarTabs.draw(GuildWindow.tab, p, ctx, w, {
				war = ctx.war and ctx.war() or nil,
				board = ctx.warBoard and ctx.warBoard() or nil,
				act = function(action: string, a: any, b: any)
					if ctx.warDo then
						ctx.warDo(action, a, b)
					end
				end,
				refresh = function()
					view.refresh()
				end,
				sure = sure,
				label = label,
				gradeBox = gradeBox,
			})
			return
		end
		if GuildWindow.tab == "invite" and g.can.invite then
			invites(p, got)
		else
			members(p, g)
		end
		-- 나가기
		Ui.button(p, label("Leave", WORDS.leave), 0, Y.leave, w, function()
			sure("Leave", function()
				act("leave")
			end)
		end).frame.Name = "Leave"
		-- 길드 하우스(2차 — 2026-11-24 사용자: "마을이라면 어디서든길드 탭을 통해서 길드하우스에 들어갈수 있어야해" — 그 전: 다솜 앞에서 연 창에만 단추가 있었다):
		--  하우스가 있으면 어디서 열었든 「길드 하우스로」(마을에서만 눌린다 · 하우스 안에서는 꺼져 있다 — 단추의 글이 까닭을 말한다).
		--  하우스가 없으면: 다솜 앞의 길드장 = 「길드 하우스 열기」 · 그 밖 = 글
		if g.house then
			local inside = ctx.inGuildHouse ~= nil and ctx.inGuildHouse() == true
			local town = ctx.inTown == nil or ctx.inTown() == true
			local can = town and not inside
			if inside then
				-- 하우스 안(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야"): 「하우스 꾸미기」 하나 → 꾸미기 창(ui/decorWindow.luau — 길드 창은 닫힌다)
				--  전(S831): 「내 의자 놓기」(먼저 그 의자에 앉아 있어야 했다 — 앉지 않고 누르면 아무 일도 없었다) · 「내 의자 치우기」
				Ui.button(p, WORDS.decor, 0, Y.clerk, w, function()
					if ctx.openDecor then
						ctx.openDecor()
					end
				end, { main = true }).frame.Name = "Decor"
			else
				local b = Ui.button(p, if town then WORDS.clerkGo else WORDS.houseTown, 0, Y.clerk, w, function()
					act("enter")
				end, { main = can })
				b:setEnabled(can)
				b.frame.Name = "HouseGo"
			end
		elseif clerk then
			if g.can.house then
				local text = WORDS.clerkBuy .. " — " .. Format.comma(RULE.house)
				Ui.button(p, label("HouseBuy", text), 0, Y.clerk, w, function()
					sure("HouseBuy", function()
						act("house")
					end)
				end).frame.Name = "HouseBuy"
			else
				Ui.text(p, WORDS.house .. " — " .. WORDS.houseNo, 0, Y.clerk + 6, w, { color = C.dim })
			end
		else
			Ui.text(p, WORDS.house .. " — " .. (if g.can.house then WORDS.houseOpenAt else WORDS.houseNo), 0, Y.clerk + 6, w, { color = C.dim })
		end
	end

	-- 다시 짓는다. 지은 것의 바탕(서버의 대답들 · 마을인가 · 하우스 안인가)을 적어 둔다 — 아래 view.refresh가 견준다
	local drawn = nil
	local function basis()
		return {
			got = ctx.guild and ctx.guild() or nil,
			war = ctx.war and ctx.war() or nil,
			board = ctx.warBoard and ctx.warBoard() or nil,
			why = ctx.warWhy and ctx.warWhy() or nil,
			town = ctx.inTown ~= nil and ctx.inTown() == true,
			inside = ctx.inGuildHouse ~= nil and ctx.inGuildHouse() == true,
			busy = ctx.guildBusy and ctx.guildBusy() or nil,
		}
	end
	local function rebuild()
		drawn = basis()
		if listScroll then
			pcall(function()
				listPos = listScroll.CanvasPosition.Y -- (추천 길드의 목록을 넘겨 보던 자리 — 다시 지은 뒤 none()이 되돌린다)
			end)
			listScroll = nil
		end
		if holder then
			holder:Destroy()
		end
		local p = Ui.group(body, 0, 0, w, Y.why, "Guild")
		holder = p
		local got = ctx.guild and ctx.guild() or nil
		local has = got ~= nil and got.guild ~= nil and got.guild ~= false
		nameBox.Parent.Visible = got ~= nil and not has and clerk
		findBox.Parent.Visible = false -- (길드가 없을 때 none()이 켠다 — 2026-11-25)
		noticeBox.Parent.Visible = has and editing and got.guild.can.notice == true
		local war = ctx.war and ctx.war() or nil
		gradeBox.Parent.Visible = has and GuildWindow.tab == "grade" and war ~= nil and war.isMaster == true
		if not got then
			Ui.text(p, "…", 0, Y.head, w, { color = C.dim })
			why:set("")
			return
		end
		if has then
			guild(p, got)
		else
			none(p, got)
		end
		local warWhy = if has and WarTabs.IDS[GuildWindow.tab] and ctx.warWhy then ctx.warWhy() else nil
		why:set(warWhy or got.why or "")
		-- 서버의 대답을 기다리는 중(2026-11-24 밤 — 사용자: "누르고 한번더 뜨고 아무 피드백이 없으니까 한번더만 계속누르고 … 로딩창을 넣던가 해야될거아니야"):
		--  창의 속을 어둡게 덮고 가운데에 무슨 일을 하는 중인지 적는다(「길드 하우스를 여는 중…」) — 덮개가 누름을 받아, 그동안 아래의 단추는 눌리지 않는다
		local busy = drawn and drawn.busy
		if busy then
			local cover = Ui.group(p, 0, 0, w, Y.why, "Busy")
			cover.ZIndex = 50
			Ui.box(cover, 0, 0, w, Y.why, C.ink, 0.2)
			Ui.hit(cover)
			local mid = math.floor(Y.why / 2)
			Ui.box(cover, 20, mid - 22, w - 40, 44, C.panel2 or C.panel)
			Ui.text(cover, busy, 24, mid - 6, w - 48, { align = "center", font = "body", color = C.gold })
			why:set("")
		end
	end
	-- (보던 자리를 지킨다 — 20초마다 다시 묻고 · 줄을 고를 때마다 다시 지어 목록이 맨 위로 돌아갔다: 2026-12-29 S884)
	local function redraw()
		Ui.holdScroll(body, GuildWindow.tab .. tostring(WarTabs.rankOn) .. tostring(WarTabs.rankLast), rebuild)
	end
	-- 창 틀이 부른다(Windows.refresh(me) — 서버가 내 상태를 보낼 때마다: 체력이 차는 동안은 1초에 스무 번까지). 2026-11-24 밤 사용자: "길드하우스 만드는것도 한번더 뜨면서 안되고, 숲의수호목입장도 한번더 뜨면서 안되고"
	--  전에는 그때마다 창의 속을 통째로 다시 지었다 → 누르고 있던 단추가 떼기 전에 사라져 눌림이 버려졌고, 그러는 사이 「한 번 더」의 시간이 지났다.
	--  이제 보여 주는 것(서버의 대답 · 마을인가 · 하우스 안인가)이 바뀌었을 때만 다시 짓는다. 창 안에서 부르는 것(탭 · 줄 고르기 · 「한 번 더」 — me 없이 부른다)은 늘 다시 짓는다
	function view.refresh(me: any)
		if me ~= nil and drawn then
			local b = basis()
			if b.got == drawn.got and b.war == drawn.war and b.board == drawn.board and b.why == drawn.why and b.town == drawn.town and b.inside == drawn.inside and b.busy == drawn.busy then
				return
			end
		end
		redraw()
	end
	function view.destroy()
		alive = false
	end
	view.refresh()
	if ctx.warFetch then
		ctx.warFetch() -- 보스 · 스킬 · 직급의 판(길드가 없으면 서버가 빈 판을 준다)
	end
	if ctx.guildFetch then
		ctx.guildFetch()
		task.spawn(function()
			while alive do
				task.wait(POLL)
				if alive then
					ctx.guildFetch()
					if ctx.warFetch and WarTabs.IDS[GuildWindow.tab] then
						ctx.warFetch()
					end
				end
			end
		end)
	end
	return view
end

return GuildWindow
