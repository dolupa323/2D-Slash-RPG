-- 모든 서버 · 이 서버에서 오는 알림의 화면 이음매: 관리자의 확성기(Net "Megaphone") · 매크로 운영 경고("MacroWarn") · 칭호("TitleGot") · 만렙 달성("FirstMax") ·
--  보스의 출현 시각("Reveal") · 떡밥 알림과 출현("RevealNews") · 보스의 최초 격파("FirstClear") · 경매장에서 팔렸다("Sold") — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Chat = require(script.Parent.chat)
local Format = require(lune.ui.format)
local GainLog = require(script.Parent.gainLog) -- 얻은 것을 줄로 쌓는 획득 알림(2026-10-18)
local Guide = require(script.Parent.guide)
local UiSound = require(script.Parent.uiSound) -- 알림의 종소리(2026-12-28 S879)
local HallStones = require(script.Parent.hallStones) -- 명예의 전당: 비석에 새긴 순위(2026-10-15)
local Hud = require(script.Parent.hud)
local Market = require(lune.sim.market) -- 경매장의 글(「팔림」 알림 — 2026-10-18)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local Ui = require(script.Parent.ui.ui)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local phoneMark, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	phoneMark, state = d.phoneMark, d.state
	for _, name in { "phoneMark", "state" } do
		assert(d[name] ~= nil, "noticeLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 경매장에 올린 것이 팔렸다(2026-10-18 — 다른 서버의 구매도 서버가 옮겨 준다): 획득 알림 한 줄 · 「경매」 단추의 점(경매장을 열면 꺼진다)
	-- 관리자의 확성기(2026-10-21 — 모든 서버의 모두에게): 화면 위 큰 알림 「공지」(8초 · 두 줄까지) + 채팅 알림 글(다 보인다)
	--  head(2026-12-24 S852 — 크리스마스 인사 · server greet.luau): 큰 알림의 제목을 「공지」 대신 이것으로(12초) · 채팅은 「[공지] 제목 글」
	Net.OnClient("Megaphone", function(text, head)
		if typeof(text) ~= "string" then
			return
		end
		UiSound.play("ui_notice")
		if typeof(head) == "string" and head ~= "" then
			local T = require(lune.lang).t
			pcall(Guide.banner, head, text, 12, true)
			Chat.note(T("[공지] ") .. T(head) .. " " .. T(text))
			return
		end
		pcall(Guide.banner, "공지", text, 8)
		Chat.note(require(lune.lang).t("[공지] ") .. text) -- (꼬리표만 영문 — 글은 관리자가 쓴 그대로: 2026-10-27)
	end)
	-- 만렙 최초 달성(2026-10-24 사용자 "150만렙 맨 처음 찍는 유저 나타나면 바로 전서버에 축하알림뜨면서 레벨 랭킹 1위 실시간 박제되게"):
	--  모든 서버의 모두에게 화면 위 큰 알림 「축하」(10초) + 채팅 알림 글 · 명예의 전당 비석을 바로 다시 받는다(레벨 판 1위에 고정 — 서버의 rankBoards)
	-- 매크로 운영 경고(2026-11-09 사용자 "심각한 유저의 경우 채팅창에 경고 주고"): 화면 위 알림 「운영 경고」(10초) + 채팅 알림 글 「[운영 경고] …」 — server macroGuard.luau Guard.warn
	Net.OnClient("MacroWarn", function(text)
		if typeof(text) ~= "string" then
			return
		end
		UiSound.play("ui_notice")
		local head = require(lune.data["macro.generated"]).record.words.warnHead
		pcall(Guide.banner, head, text, 10)
		Chat.note(("[%s] %s"):format(require(lune.lang).t(head), require(lune.lang).t(text)))
	end)
	-- 칭호를 받았다(2026-10-26): 화면 위 알림 「칭호 획득 · 「이름」 칭호를 받았습니다」 + 채팅 알림 글
	Net.OnClient("TitleGot", function(ids, lost)
		if typeof(ids) ~= "table" then
			return
		end
		local Titles = require(lune.sim.titles)
		local W = Titles.WORDS
		for _, id in ids do
			local t = Titles.def(id)
			if t then
				-- lost = 잃었다(황금왕이 다른 계정으로 넘어갔다 — 2026-10-29)
				local head = if lost == true then W.lostBanner else W.banner
				local text = Format.fill(if lost == true then W.lost else W.got, { name = t.name })
				pcall(Guide.banner, head, text, 6)
				Chat.note(("[%s] %s"):format(head, text))
			end
		end
	end)
	Net.OnClient("FirstMax", function(e)
		if typeof(e) ~= "table" or typeof(e.name) ~= "string" then
			return
		end
		UiSound.play("ui_notice")
		local Rank = require(lune.sim.rank)
		local rank = tonumber(e.rank) or 1 -- Lv.200에 오른 차례(2026-11-11 — 둘째 · 셋째는 「n번째로」)
		local text = Format.fill(if rank > 1 then Rank.CAP_TEXT else Rank.FIRST_TEXT, { name = e.name, level = tonumber(e.level) or 150, rank = rank })
		pcall(Guide.banner, Rank.FIRST_TITLE, text, 10)
		Chat.note(("[%s] %s"):format(Rank.FIRST_TITLE, text))
		HallStones.soon()
		require(script.Parent.rankStatues).soon()
	end)
	-- 보스의 출현(2026-11-05 — server modules/reveal.luau · sim/reveal.luau): 출현 시각을 받아 적는다(왼쪽 아래의 빨간 남은 시간은 Hud.step이 그린다 · 보스 퀘스트의 「!!」를 다시 그린다)
	--  시계가 서버와 어긋나도 남은 시간이 맞게 서버의 지금(now)으로 맞춘다
	Net.OnClient("Reveal", function(v)
		if typeof(v) ~= "table" or typeof(v.at) ~= "table" then
			return
		end
		local Reveal = require(lune.sim.reveal)
		local off = (tonumber(v.now) or os.time()) - os.time()
		Reveal.clock = function()
			return os.time() + off
		end
		for id, at in v.at do
			if typeof(id) == "string" and typeof(at) == "number" then
				Reveal.at[id] = at
			end
		end
		if state.drawQuests then
			state.drawQuests()
		end
	end)
	-- 떡밥 알림 · 출현(모든 서버가 같은 때 — 화면 위 큰 알림 + 채팅): tease = 「용암 거인 출현까지 30:00」 + 말 한 줄 · open = 「용암 거인 출현!」 + 「… 아궁 할멈을 찾아가자(Lv.120부터)」
	Net.OnClient("RevealNews", function(e)
		if typeof(e) ~= "table" or typeof(e.name) ~= "string" then
			return
		end
		local Reveal = require(lune.sim.reveal)
		local WW = require(lune.sim.weekly).DATA.words
		local head, sub
		if e.kind == "open" then
			head = Format.fill(WW.openHead, { name = e.name })
			local def = Reveal.def(e.boss) -- (2026-11-26 보스마다의 안내 글 — 없으면 용암 거인의 것)
			sub = Format.fill((def and def.open) or WW.openSub, { lv = tonumber(e.lv) or 1 })
			Music.sfx("success")
		else
			head = Format.fill(WW.revealHead, { name = e.name, t = Reveal.clockText(tonumber(e.left) or 0) })
			sub = tostring(e.line or "")
			UiSound.play("ui_notice")
		end
		pcall(Guide.banner, head, sub, if e.kind == "open" then 12 else 9)
		Chat.note(("[%s] %s"):format(head, sub))
		if e.kind == "open" and state.drawQuests then
			state.drawQuests() -- 보스 퀘스트의 「!!」가 생긴다
		end
	end)
	-- 보스의 최초 격파(2026-11-05 — server modules/firstClear.luau): 어느 서버에서든 자리를 얻은 파티가 나오면 화면 위 큰 알림 「최초 격파 1/3 — 용암 거인」 + 이름들 · 채팅 알림 글
	Net.OnClient("FirstClear", function(e)
		if typeof(e) ~= "table" or typeof(e.boss) ~= "string" or typeof(e.names) ~= "string" then
			return
		end
		local WW = require(lune.sim.weekly).DATA.words
		local boss = if e.mode == "hard" and WW.firstHard then Format.fill(WW.firstHard, { boss = e.boss }) else e.boss -- (하드만 세는 보스 — 「하드 검은 심장의 잔재」 · 2026-11-27)
		local head = Format.fill(WW.firstHead, { n = tonumber(e.n) or 1, max = tonumber(e.max) or 3, boss = boss })
		pcall(Guide.banner, head, e.names, 10)
		Chat.note(("[%s] %s"):format(head, e.names))
	end)
	-- 보스의 탈것이 나왔다(2026-12-30 S910 — server modules/rideNews.luau): 어느 서버에서든 모두에게 화면 위 큰 알림 + 채팅
	Net.OnClient("RideDrop", function(e)
		local WD = require(lune.sim.weekly)
		local def = if typeof(e) == "table" then WD.rideDef(e.ride) else nil
		if not def or typeof(e.name) ~= "string" then
			return
		end
		local WW = WD.DATA.words
		local boss = tostring(e.boss or "")
		local head = Format.fill(WW.rideHead, { boss = if e.hard and WW.firstHard then Format.fill(WW.firstHard, { boss = boss }) else boss })
		local sub = Format.fill(WW.rideNews, { name = e.name, item = def.name })
		pcall(Guide.banner, head, sub, 10)
		Chat.note(("[%s] %s"):format(head, sub))
	end)
	Net.OnClient("Sold", function(e)
		if typeof(e) ~= "table" then
			return
		end
		-- 누가 샀는가(2026-12-21 S831): 산 사람의 닉네임이 오면 「— 구매자 이름」까지
		local by = if typeof(e.by) == "string" and e.by ~= "" then e.by else nil
		GainLog.add("note", Format.fill(if by then Market.WORDS.soldNoteBy else Market.WORDS.soldNote, { name = tostring(e.name), n = tonumber(e.n) or 1, by = by }), Ui.COLOR.gold)
		state.auctionSold = true -- 경매장 창의 「완료」 탭에 노란 점(그 탭을 열 때까지 — 2026-10-31)
		if not Windows.isOpen("auction") then
			Hud.markMenu("auction", true)
			phoneMark()
		end
	end)
	-- 달돈 마켓(2026-12-23 S847): 걸어 둔 주문이 거래됐다 · 들어왔을 때 받을 것이 있다 — 획득 알림 한 줄 + 채팅
	Net.OnClient("MoonFill", function(e)
		if typeof(e) ~= "table" then
			return
		end
		local MM = require(lune.sim.moonMarket)
		local text = if e.ready then MM.WORDS.noteReady else Format.fill(MM.WORDS.noteFill, { money = Format.short((tonumber(e.q) or 0) * MM.UNIT) })
		GainLog.add("note", text, Ui.COLOR.gold)
		Chat.note(text)
	end)
end

return Ops
