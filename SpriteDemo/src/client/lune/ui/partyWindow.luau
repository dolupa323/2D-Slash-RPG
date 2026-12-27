-- 파티 창(O · 처음부터 — 2026-10-13에 Lv.10의 문턱을 없앴다) — 위에 파티원(넷까지: 이름 · 레벨 · 파티장 표시 · 어디에 있는지 · 「길찾기」)과 「나가기」, 아래에 이 서버의 사람들과 「초대」.
--  초대 · 나가기는 서버에 부탁한다(Party). 화면 오른쪽의 옆 판(ui/windows.luau).
--  2026-11-21 플레이어의 의견(사용자 "스크린샷에 파티의견 반영해주고"): 「파티 초대를 같은 서버에 있는 사람이면 다 보낼 수 있게 바꿔 주셨으면 좋겠어요! 그리고 파티원 위치도 표시해 주셨으면
--   좋을 것 같아요. 같은 맵에 있고 없고로만 파티원 찾아 다니기는 빡세네요」 →
--   · 아래 목록 = 「이 서버의 사람」(그 전: 같은 맵의 사람) — 줄마다 이름 아래 작은 글로 맵 이름(사냥 맵이면 「 · 채널 n」) · 나와 같은 맵의 사람이 먼저(ctx.who — 서버의 Party "who" · 아직 못 받았으면 같은 맵의 사람 ctx.others)
--   · 파티원 줄 = 이름 아래 어디에 있는지(같은 방이면 「같은 맵」) + 다른 맵이면 「길찾기」(지도 창과 같은 머리 위 화살표 — ctx.setNavi · 다시 누르면 끈다). 걸어갈 수 없는 곳(따로 들어가는 방 · 던전 …)은 단추가 없다
--   맵 이름 · 길찾기 이름표의 셈 = shared/lune/ui/partyPlace.luau. [줄의 꼴 · 치수는 제가 정한 것]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Party = require(lune.sim.party)
local Place = require(lune.ui.partyPlace)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local W = 300
local LINE = Ui.M.button + 4 -- 파티원 한 줄(이름 + 그 아래 맵 이름 · 오른쪽에 「길찾기」 단추 — 2026-11-21: 18 → 30)
local ROW = Ui.M.button + 4 -- 이 서버의 사람 한 줄(이름 + 맵 이름 · 초대 단추)

local PartyWindow = {}
-- 맵 이름 줄을 칸에 맞춘다(2026-11-24 영문 — 「Moonshadow Hunting Ground · Ch. 2」가 칸 130점을 넘어 채널이 잘렸다):
--  화면의 말로 바꾼 글이 칸을 넘으면 맵 이름을 지도의 짧은 이름(사전의 열쇠 「@map 이름」 — 월드맵의 이름표와 같은 것)으로 바꾼다. 한국어 이름은 모두 칸에 든다
function PartyWindow.placeShown(text: string, width: number): string
	return Place.fit(text, width, Ui.measure)
end
PartyWindow.NAME_W = W - 80 -- 「Lv.150 이름(열두 자)」가 들어가는 폭 — 넘으면 줄여 적는다
PartyWindow.NEAR = 4 -- 이 서버의 사람을 한 번에 몇 줄 보이나(넘으면 스크롤 — 2026-11-19)
PartyWindow.BAR = 5 -- 스크롤 막대의 자리(점)
PartyWindow.SENT, PartyWindow.SENT_WAIT = "보냄", 3 -- 「초대」를 누른 뒤 그 단추의 글 · 그 시간(초)
PartyWindow.LINE, PartyWindow.ROW = LINE, ROW
PartyWindow.TITLE = "이 서버의 사람"
PartyWindow.NAVI_ON, PartyWindow.NAVI_OFF, PartyWindow.NAVI_W = "길찾기", "길찾기 끄기", 66 -- (지도 창의 길찾기 단추와 같은 글 · 폭)
PartyWindow.MARK_W = 70 -- 「파티장」
PartyWindow.PLACE_W = W - PartyWindow.NAVI_W - 6 -- 파티원 줄의 맵 이름이 쓰는 폭
PartyWindow.NEAR_PLACE_W = W - 64 - PartyWindow.BAR - 6 -- 아래 목록의 맵 이름이 쓰는 폭
PartyWindow.PATH_KEEP = 3 -- 길이 있는지 본 것을 이만큼(초) 그대로 쓴다(창을 다시 그릴 때마다 맵 사이의 길을 다시 찾지 않게)

function PartyWindow.size(): (number, number)
	return W, 20 + Party.MAX * LINE + 8 + Ui.M.button + 12 + 22 + PartyWindow.NEAR * ROW
end

function PartyWindow.line(level: number, name: string): string
	return ("Lv.%d %s"):format(level, name)
end

function PartyWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	Ui.text(body, "파티원", 0, 0, 120, { color = C.gold })
	local count = Ui.text(body, "", w - 60, 0, 60, { align = "right", color = C.dim })
	-- 문을 따라 그 맵까지 가는 길이 있는가(ctx.pathTo — 없으면 「있다」로 본다)
	local pathSeen = {}
	local function pathOk(from: string, to: string): boolean
		if not ctx.pathTo then
			return true
		end
		local key = from .. ">" .. to
		local seen = pathSeen[key]
		if not seen or os.clock() - seen.at > PartyWindow.PATH_KEEP then
			seen = { at = os.clock(), ok = ctx.pathTo(from, to) == true }
			pathSeen[key] = seen
		end
		return seen.ok
	end
	local members = {}
	for i = 1, Party.MAX do
		local y = 20 + (i - 1) * LINE
		local row = {
			name = Ui.text(body, "", 0, y + 1, PartyWindow.NAME_W, { font = "body" }),
			place = Ui.text(body, "", 0, y + 15, PartyWindow.PLACE_W, { color = C.dim, lines = 1 }),
			mark = Ui.text(body, "", w - PartyWindow.MARK_W, y + 1, PartyWindow.MARK_W, { align = "right", color = C.accent }),
			key = nil :: string?,
		}
		row.navi = Ui.button(body, PartyWindow.NAVI_ON, w - PartyWindow.NAVI_W, y + 13, PartyWindow.NAVI_W, function()
			if row.key and ctx.setNavi then
				ctx.setNavi(row.key)
				view.refresh()
			end
		end, { h = 16, font = "small", pad = { 4, 4, 4, 2 } }) -- (the map window's navi button: 16 high, small font -- the hit area is a little larger)
		row.navi.frame.Name = "Navi" .. i
		row.navi.frame.Visible = false
		members[i] = row
	end
	local y = 20 + Party.MAX * LINE + 8
	-- (2026-11-19 검토: 「파티 나가기」가 한 번 누르면 바로 나갔다 — 토벌 · 보스 방에서 잘못 누르면 되돌릴 수 없다. 누르면 「한 번 더 눌러 확인」으로 바뀌고 3초 안에 다시 눌러야 나간다)
	local leaveArmed = -99
	local leave
	leave = Ui.button(body, "파티 나가기", 0, y, w, function()
		if os.clock() - leaveArmed < 3 then
			leaveArmed = -99
			leave:setText("파티 나가기")
			ctx.send("Party", "leave")
		else
			leaveArmed = os.clock()
			leave:setText("한 번 더 눌러 확인")
			task.delay(3.1, function()
				if os.clock() - leaveArmed >= 3 then
					pcall(function()
						leave:setText("파티 나가기")
					end)
				end
			end)
		end
	end)
	y += Ui.M.button + 10
	Ui.line(body, 0, y, w)
	Ui.text(body, PartyWindow.TITLE, 0, y + 8, 160, { color = C.gold })
	y += 26
	-- (2026-11-19 검토: 같은 맵의 사람이 넷을 넘으면 다섯째부터는 보이지 않아 초대할 수 없었다 — 네 줄 높이의 스크롤 틀에 모두(휠 · 끌기).
	--  「초대」를 누르면 그 단추가 SENT_WAIT초 동안 「보냄」 — 그 전에는 눌러도 아무 표시가 없어 여러 번 눌렀다)
	local near = {}
	local sentAt = {} -- [사람 번호] = 초대를 보낸 때
	local nearScroll = Ui.scroll(body, 0, y, w, PartyWindow.NEAR * ROW, PartyWindow.NEAR * ROW)
	local function nearRow(i: number)
		local row = near[i]
		if row then
			return row
		end
		local ry = (i - 1) * ROW
		row = {
			name = Ui.text(nearScroll, "", 0, ry + 1, PartyWindow.NAME_W, { font = "body" }),
			place = Ui.text(nearScroll, "", 0, ry + 15, PartyWindow.NEAR_PLACE_W, { color = C.dim, lines = 1 }),
			id = nil :: any,
		}
		row.button = Ui.button(nearScroll, "초대", w - 64 - PartyWindow.BAR, ry, 64, function()
			if row.id then
				ctx.send("Party", "invite", row.id)
				sentAt[row.id] = os.clock()
				row.button:setText(PartyWindow.SENT)
				row.button:setEnabled(false)
				task.delay(PartyWindow.SENT_WAIT + 0.1, function()
					if body.Parent == nil then
						return -- (그 사이 창을 닫았다 — 없어진 칸에 글을 그리지 않는다: 2026-12-27 S868)
					end
					pcall(function()
						view.refresh()
					end)
				end)
			end
		end)
		near[i] = row
		return row
	end
	for i = 1, PartyWindow.NEAR do
		nearRow(i)
	end

	function view.refresh()
		local me, party, myId = ctx.me(), ctx.party(), ctx.myId()
		if not me then
			return
		end
		local mine = if ctx.scene then ctx.scene() else nil -- 내가 있는 방
		local naviNow = if ctx.navi then ctx.navi() else nil
		local list = (party and party.members) or {}
		local inParty = {}
		for i, row in members do
			local m = list[i]
			row.key = nil
			if m then
				inParty[m.id] = true
				row.name:set(PartyWindow.line(m.level, m.name))
				row.name:color(if m.id == myId then C.text else C.accent)
				row.mark:set(if m.id == party.leader then "파티장" else "")
				local same = m.id == myId or Place.same(m.scene, mine)
				row.place:set(if m.id == myId then "" else PartyWindow.placeShown(Place.text(m.scene, mine), PartyWindow.PLACE_W))
				row.place:color(if same then C.accent else C.dim)
				-- 다른 맵의 파티원: 그 맵까지 길찾기(걸어갈 수 있는 맵만)
				if not same and ctx.setNavi and mine then
					row.key = Place.naviKey(m.scene, mine, pathOk)
				end
			else
				row.name:set(if i == 1 and #list == 0 then "파티가 없다" else "")
				row.name:color(C.dim)
				row.mark:set("")
				row.place:set("")
			end
			row.navi.frame.Visible = row.key ~= nil
			row.navi:setText(if row.key ~= nil and naviNow == row.key then PartyWindow.NAVI_OFF else PartyWindow.NAVI_ON)
		end
		count:set(("%d / %d"):format(#list, Party.MAX))
		leave:setEnabled(#list > 0)
		-- 초대할 수 있는 사람: 내가 파티장이거나 파티가 없을 때, 자리가 남았을 때
		local canInvite = (#list == 0 or party.leader == myId) and #list < Party.MAX
		-- 이 서버의 사람(서버가 알려 준 것 — 나와 파티원은 뺀다 · 같은 맵의 사람이 먼저). 아직 못 받았으면 같은 맵의 사람들로 대신한다
		local others = {}
		local who = if ctx.who then ctx.who() else nil
		if who then
			for _, o in who do
				if o.id ~= myId and not inParty[o.id] then
					table.insert(others, o)
				end
			end
			Place.sort(others, mine)
		else
			for _, o in ctx.others() do
				if not inParty[o.id] then
					table.insert(others, { id = o.id, name = o.name, level = o.level, scene = mine })
				end
			end
		end
		local long = #others > PartyWindow.NEAR
		nearScroll.CanvasSize = UDim2.fromOffset(0, math.max(PartyWindow.NEAR, #others) * ROW)
		nearScroll.ScrollingEnabled = long
		nearScroll.ScrollBarThickness = if long then PartyWindow.BAR - 2 else 0
		for i = 1, math.max(#near, #others) do
			local row = nearRow(i)
			local o = others[i]
			local sent = o ~= nil and sentAt[o.id] ~= nil and os.clock() - sentAt[o.id] < PartyWindow.SENT_WAIT
			row.id = if o then o.id else nil
			row.name:set(if o then PartyWindow.line(o.level, o.name) elseif i == 1 then "아무도 없다" else "")
			row.name:color(if o then C.text else C.dim)
			row.place:set(if o then PartyWindow.placeShown(Place.text(o.scene, mine), PartyWindow.NEAR_PLACE_W) else "")
			row.place:color(if o and Place.same(o.scene, mine) then C.accent else C.dim)
			row.button.frame.Visible = o ~= nil
			row.button:setText(if sent then PartyWindow.SENT else "초대")
			row.button:setEnabled(canInvite and not sent)
		end
	end
	return view
end

return PartyWindow
