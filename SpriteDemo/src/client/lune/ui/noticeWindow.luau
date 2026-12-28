-- 공지 창 — 메뉴 → 「공지」(2026-11-14 사용자: "인게임 내에서 메뉴탭에 공지탭이 있어야 하고 일반 다른 상용화 게임들처럼 인게임 안에서도 공지를 볼수 있어야해
--  공지는 내가 적은게 완성본 즉, 에고라이트로 확인해서 디스코드 에 올린 최종버전 공지가 올라가야한다").
--  글 = 디스코드 「달의 계승자」 📢공지 채널의 글 그대로(data/notices.generated.luau — 공방 design/notices.js · tools/lune_notices_from_discord.mjs) · 영문으로 바꾸지 않는다(raw).
--  왼쪽 = 목록(새것이 위 — 날짜 · 갈래 「업데이트」 · 「알림」 · 제목 두 줄까지 · 밀어서 본다) · 오른쪽 = 고른 공지의 본문(문단마다 줄을 바꿔 그대로 · 밀어서 본다)
--   본문의 첫 줄 「[Pixel RPG] 달의계승자 업데이트 안내」는 금빛 · 갈래 제목(「새로운 시스템」 · 「개선 및 수정 사항」 …)은 민트
--  창을 열면 가장 새 공지를 읽은 것으로 적는다(ctx.noticeSeen — 메뉴 칸의 노란 점이 꺼진다 · 계정에 저장)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local N = require(lune.data["notices.generated"])
local UI = require(lune.data["ui.generated"])
local Ui = require(script.Parent.ui)
local pixelText = require(script.Parent.Parent.Parent.modules.ui.pixelText)

local C = Ui.COLOR
local S = UI.noticeUi -- 창의 글 · 치수(영문으로 옮긴다 — 공지의 글은 옮기지 않는다)
local NoticeWindow = {}
NoticeWindow.TITLE = S.title
NoticeWindow.picked = nil :: number? -- 고른 공지(id — 창을 닫았다 열어도 남는다)
NoticeWindow.LIST = N.list
local SECTION = {} -- 민트로 적는 갈래 제목(공지 데이터의 sections)
for _, t in N.sections or {} do
	SECTION[t] = true
end

function NoticeWindow.size(): (number, number)
	return S.w, S.h
end
-- 가장 새 공지의 id(없으면 0)
function NoticeWindow.newest(): number
	local top = 0
	for _, n in N.list do
		top = math.max(top, n.id)
	end
	return top
end
-- 읽지 않은 공지가 있는가(seen = 계정에 적힌 마지막으로 본 id — 없으면 0)
function NoticeWindow.unread(seen: number?): boolean
	return NoticeWindow.newest() > (seen or 0)
end
-- 본문을 줄들로(셈만 — 시험이 본다): { { text, kind = "head" | "section" | "text" | "gap", lines } … } · 폭 width · 전체 높이
function NoticeWindow.layout(text: string, width: number): ({ any }, number)
	local out, y = {}, 0
	for para in (text .. "\n"):gmatch("(.-)\n") do
		local t = string.gsub(string.gsub(para, "^[ \t]+", ""), "[ \t]+$", "")
		if t == "" then
			table.insert(out, { kind = "gap", y = y })
			y += math.floor(S.line / 2)
		else
			local wrapped = pixelText.Wrap(t, width, "small", true)
			local n = 1
			for _ in string.gmatch(wrapped, "\n") do
				n += 1
			end
			-- 갈래 제목 앞의 표(2026-12-15 S764 — 12-03 뒤 공지는 「● 새로운 시스템」 · 「● 길드 보스」처럼 표를 붙여 적었다:
			--  표로 시작하는 줄은 모두 갈래 제목(본문의 항목은 「- 」로 적는다) · 글은 쓴 그대로)
			local marked = false
			for _, mark in { "● ", "■ " } do
				marked = marked or string.sub(t, 1, #mark) == mark
			end
			local kind = if string.find(t, "Pixel RPG", 1, true) then "head" elseif marked or SECTION[t] then "section" else "text" -- (머리 = 「[Pixel RPG] 달의계승자 업데이트 안내」 줄)
			table.insert(out, { text = t, kind = kind, lines = n, y = y })
			y += n * S.line + (if kind == "section" then 4 else 0)
		end
	end
	return out, y
end

local function shortDate(at: string): string
	local mo, d = string.match(at or "", "^%d+%-(%d+)%-(%d+)")
	return if mo then ("%d.%d"):format(tonumber(mo) or 0, tonumber(d) or 0) else (at or "")
end

function NoticeWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local listW = S.listW
	local bodyX = listW + S.gap
	local bodyW = w - bodyX
	local holder: Frame? = nil

	-- 창 틀이 부르는 것(me가 온다 — 서버가 내 상태를 보낼 때마다: 체력이 차는 동안은 1초에 스무 번까지)에는 다시 짓지 않는다: 공지의 글은 바뀌지 않는다
	--  (2026-12-29 S884 사용자: "공지에 버그있다는데 스크롤 내리면 좀있다 위로올라감" — 그때마다 속을 새로 지어 읽던 자리가 맨 위로 돌아갔다).
	--  다른 공지를 고르면(me 없이 부른다) 본문은 처음부터 · 왼쪽 목록은 보던 자리 그대로
	function view.refresh(me: any)
		if me ~= nil and holder then
			return
		end
		local listAt = nil
		if holder then
			local old = holder:FindFirstChild("List")
			listAt = if old then (old :: ScrollingFrame).CanvasPosition else nil
			holder:Destroy()
		end
		holder = Ui.group(body, 0, 0, w, h, "Notice")
		local list = N.list
		if #list == 0 then
			Ui.text(holder :: Frame, S.empty, 0, 10, w, { align = "center", color = C.dim })
			return
		end
		-- 처음 여는 공지 = 가장 새것(2026-12-27 S868: 전에는 목록의 첫 줄 — 맨 위에 붙여 둔 11-16 「매크로 사용 금지 안내」 — 이 늘 먼저 펼쳐져, 새 업데이트 글은 한 번 더 눌러야 보였다)
		local picked = NoticeWindow.picked or NoticeWindow.newest()
		-- 왼쪽 목록
		local lh = h - 16
		local scroll = Ui.scroll(holder :: Frame, 0, 0, listW, lh, #list * S.rowH, 3)
		scroll.Name = "List"
		if listAt then
			scroll.CanvasPosition = listAt
		end
		local cur = list[1]
		for i, n in list do
			local y = (i - 1) * S.rowH
			local row = Ui.group(scroll, 0, y, listW - 4, S.rowH - 2, "Row_" .. n.id)
			local on = n.id == picked
			if on then
				cur = n
				Ui.box(row, 0, 0, listW - 4, S.rowH - 2, C.accent, 0.82).Name = "Picked"
			end
			Ui.text(row, shortDate(n.at) .. "  " .. (if n.kind == "update" then S.update else S.notice), 4, 3, listW - 12, { color = if n.kind == "update" then C.gold else C.dim, raw = true })
			Ui.text(row, n.title, 4, 17, listW - 12, { color = if on then C.accent else C.text, raw = true, lines = 2, line = 13 }) -- (두 줄까지 — 2026-12-27 S868)
			Ui.line(row, 0, S.rowH - 3, listW - 4)
			local hit = Ui.hit(row)
			hit.Activated:Connect(function()
				NoticeWindow.picked = n.id
				view.refresh()
			end)
		end
		-- 오른쪽 본문
		Ui.box(holder :: Frame, listW + math.floor(S.gap / 2), 0, 1, lh, C.line)
		Ui.text(holder :: Frame, cur.at, bodyX, 0, bodyW, { color = C.dim, raw = true })
		local lines, total = NoticeWindow.layout(cur.text, bodyW - 8)
		local text = Ui.scroll(holder :: Frame, bodyX, 16, bodyW, lh - 16, total + 6, 3)
		text.Name = "Body"
		for _, l in lines do
			if l.kind ~= "gap" then
				Ui.text(text, l.text, 0, l.y, bodyW - 8, { lines = l.lines, line = S.line, raw = true, color = if l.kind == "head" then C.gold elseif l.kind == "section" then C.accent else C.text, font = "small" })
			end
		end
		Ui.text(holder :: Frame, S.note, 0, h - 12, w, { color = C.dim })
	end
	view.refresh()
	if ctx.noticeSeen then
		ctx.noticeSeen(NoticeWindow.newest()) -- 창을 열면 가장 새 공지까지 읽은 것으로(노란 점이 꺼진다)
	end
	return view
end

return NoticeWindow
