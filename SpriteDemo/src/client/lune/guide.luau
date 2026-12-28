-- 길잡이 — 화면 가운데의 큰 알림 한 줄(「달이 부른다」 · 「2차 전직」)과, 처음 하는 사람에게 지금 누를 키를 알려 주는 안내 한 줄.
--  설계: 공방 js/lune/design/basics.js의 START("처음 쓰는 키는 화면 가운데에 크게 한 번 뜬다") · JOBFLOW("화면 가운데에 '달이 부른다'가 뜬다") · startplan.js의 차례 ②(첫 5분).
--  판 없이, 어두운 테두리를 두른 글씨를 화면 위쪽 가운데에 적는다(보스 체력 칸 아래 — 다른 늘 보이는 것과 겹치지 않는 자리). 글은 폭을 넘지 않는다(안내는 두 줄까지).
--  안내 글은 캐릭터의 지금 상태에서 그때그때 셈한다(Guide.pick) — 무엇을 봤는지 따로 저장하지 않는다: 할 일을 하면 그 안내는 저절로 사라지고, 레벨이 오르면 더 뜨지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local GuideText = require(lune.ui.guideText)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)
local UiSound = require(script.Parent.uiSound)

local C = Ui.COLOR

local Guide = {}
Guide.HINT_W, Guide.HINT_LINES = GuideText.W, GuideText.LINES -- 안내 글의 칸(자동 검사가 글이 이 안에 들어가는지 본다)
Guide.BANNER_W = 480
Guide.HINT_Y, Guide.BANNER_Y = 50, 86 -- 화면 틀의 기준 격자(960x540)에서의 높이 — 캐릭터 머리 위로 뜨는 글(「완료」 · 「레벨 업!」)보다 위

local hintBox: Frame, bannerBox: Frame
local hint, title, sub
local hintNow = ""
local bannerLeft = 0
local queue = {} -- 기다리는 큰 알림들 { head, line, seconds }(앞의 것이 사라지면 차례로 뜬다)
Guide.QUEUE_MAX = 4

function Guide.init(root: Frame)
	hintBox = Stage.place(root, "GuideHint", "tc", (Stage.REF_W - Guide.HINT_W) / 2, Guide.HINT_Y, Guide.HINT_W, 40)
	hint = Ui.text(hintBox, "", 0, 0, Guide.HINT_W, { align = "center", outline = true, color = C.accent, lines = Guide.HINT_LINES, line = Ui.M.small + 4 })
	hintBox.Visible = false
	bannerBox = Stage.place(root, "GuideBanner", "tc", (Stage.REF_W - Guide.BANNER_W) / 2, Guide.BANNER_Y, Guide.BANNER_W, Ui.M.body + 8 + Ui.M.smallLine * 2)
	title = Ui.text(bannerBox, "", 0, 0, Guide.BANNER_W, { font = "body", align = "center", outline = true, color = C.gold })
	sub = Ui.text(bannerBox, "", 0, Ui.M.body + 8, Guide.BANNER_W, { align = "center", outline = true, color = C.text, lines = 2 }) -- 두 줄까지(관리자의 확성기 — 2026-10-21)
	bannerBox.Visible = false
end

-- 위 가운데에 다른 판이 떠 있으면(보스 체력 바 — 패턴 이름 · 데스 카운트 줄까지) 그 아래로 내린다(2026-11-07 사용자 "z인덱스랑 다른요소 신경안쓰고 작업해서 이상하게 보이는것들":
--  안내 줄(50)이 패턴 이름 줄(56)에 · 큰 알림(86)이 보스 바 끝(88)에 걸쳤다). below = 그 판의 아랫 끝(기준 격자의 높이 · 없으면 nil)
local shownBelow: number? = nil
function Guide.setBelow(below: number?)
	if below == shownBelow or not hintBox then
		return
	end
	shownBelow = below
	local push = if below then math.max(0, below + 4 - Guide.HINT_Y) else 0
	Stage.move(hintBox, "tc", (Stage.REF_W - Guide.HINT_W) / 2, Guide.HINT_Y + push) -- (옮긴 자리 · 화면 안 — 2026-11-12)
	Stage.move(bannerBox, "tc", (Stage.REF_W - Guide.BANNER_W) / 2, Guide.BANNER_Y + push)
end

-- 안내 한 줄(없으면 nil · 빈 글)
function Guide.setHint(text: string?)
	local value = text or ""
	if value ~= hintNow then
		hintNow = value
		hint:set(value)
	end
	hintBox.Visible = value ~= ""
end

-- 큰 알림: 제목(노랑) + 한 줄. seconds 뒤에 사라진다
--  앞의 알림이 아직 떠 있으면 그 뒤에 줄을 세운다(덮어쓰지 않는다 — 같은 순간에 둘이 오면 뒤의 것만 보였다). 같은 제목이 이미 떠 있거나 기다리는 중이면 다시 넣지 않는다
local lineNow: string? = nil -- 지금 떠 있는 알림의 글(끼어든 알림 뒤에 다시 보인다)
local function show(head: string, line: string?, seconds: number?)
	lineNow = line
	title:set(head)
	sub:set(if line then require(script.Parent.input).upShow(line) else "") -- (글 속의 ↑ — WASD · 폰: 2026-12-27 S868)
	bannerLeft = seconds or 4
	bannerBox.Visible = true
	Guide.now = head
end
--  first(2026-12-24 S852 — 모두에게 가는 인사): 지금 바로 뜬다 — 떠 있던 알림은 그 뒤에 이어서 다시 보인다(12월 25일 0시에는 「산타의 선물이 도착했다」도 함께 떠서 인사가 6초 늦었다)
function Guide.banner(head: string, line: string?, seconds: number?, first: boolean?)
	if bannerLeft > 0 then
		if Guide.now == head then
			show(head, line, seconds) -- 같은 알림이 다시 왔다: 글과 시간을 새로
			return
		end
		if first then
			table.insert(queue, 1, { Guide.now, lineNow, math.max(bannerLeft, 4) })
			show(head, line, seconds)
			return
		end
		for _, q in queue do
			if q[1] == head then
				return
			end
		end
		if #queue < Guide.QUEUE_MAX then
			table.insert(queue, { head, line, seconds })
		end
		return
	end
	show(head, line, seconds)
end

-- 짧은 알림(2026-11-19 검토): 「안 된 까닭」(가방이 가득하다 · 달돈이 모자란다 …)을 화면 아래쪽 가운데에, 창 · 달빛 상점보다 위에 TOAST.seconds초.
--  그 전: 캐릭터 머리 위에 1.4초 떴는데, 그 글은 창(가방 · 상점 · 대장간)의 아래에 깔려 창을 열고 있는 사람은 왜 안 되는지 보지 못했다.
--  tone = "bad"(분홍 — 안 됐다) · 그 밖(민트 — 알림). 새 글이 오면 앞의 글을 바꾼다 · 글은 폭을 넘지 않게 두 줄까지
Guide.TOAST = { w = 380, h = 34, up = 168, seconds = 2.6, z = 520 }
local toastBox: Frame? = nil
local toastText = nil
local toastLeft = 0
-- 초대 · 신청을 묻는 상자(파티 · 길드 · 친구)가 놓이는 층: 창(150)과 손가락 단추(120) 위 · 닫기 ×(300) 아래(2026-12-27 S868).
--  전에는 늘 보이는 화면의 층(100)에 놓여, 스킬 · 월드맵 · 경매장 창을 열어 두었거나 대화 · 장면 중이면 보이지 않은 채 30초 뒤 사라졌다
function Guide.askLayer(): Frame
	if not Guide.asks or not Guide.asks.Parent then
		Guide.asks = Stage.group(Stage.ui, "Asks", 200)
	end
	return Guide.asks
end
Guide.asks = nil :: Frame?
function Guide.toast(text: string?, tone: string?)
	if typeof(text) ~= "string" or text == "" then
		return
	end
	if tone == "bad" then
		UiSound.play("ui_error") -- 안 된 까닭(2026-12-28 S879)
	end
	local T = Guide.TOAST
	if not toastBox then
		local layer = Stage.group(Stage.ui, "Toast", T.z) -- 창(150) · 달빛 상점(500) 위 · 룬(900) · 매크로 확인(950) 아래
		local box = Stage.place(layer, "ToastBox", "bc", (Stage.REF_W - T.w) / 2, Stage.REF_H - T.up, T.w, T.h)
		local back = Ui.box(box, 0, 0, T.w, T.h, C.ink)
		back.Name = "Back"
		back.BackgroundTransparency = 0.25
		Ui.box(box, 0, T.h - 1, T.w, 1, C.lineHot)
		toastText = Ui.text(box, "", 8, 5, T.w - 16, { align = "center", outline = true, color = C.text, lines = 2 })
		toastBox = box
	end
	text = require(script.Parent.input).upShow(text) -- (글 속의 ↑ — WASD · 폰: 2026-12-27 S868)
	toastText:set(text)
	toastText:color(if tone == "bad" then C.red else C.accent)
	-- one line or two: centre the text in the box (drawn with the engine on 2026-11-19 - a one-line message sat at the top of the 34-point box)
	pcall(function()
		local _, th = toastText:size()
		if typeof(th) == "number" and th > 0 then
			toastText:move(8, math.max(2, math.floor((T.h - th) / 2)))
		end
	end)
	;(toastBox :: Frame).Visible = true
	toastLeft = T.seconds
	Guide.toastNow = text -- (시험이 본다)
end

function Guide.step(dt: number)
	if toastLeft > 0 then
		toastLeft -= dt
		if toastLeft <= 0 and toastBox then
			toastBox.Visible = false
			Guide.toastNow = nil
		end
	end
	if bannerLeft > 0 then
		bannerLeft -= dt
		if bannerLeft <= 0 then
			bannerBox.Visible = false
			Guide.now = nil
			local nextOne = table.remove(queue, 1)
			if nextOne then
				show(nextOne[1], nextOne[2], nextOne[3])
			end
		end
	end
end

function Guide.clear()
	table.clear(queue)
	Guide.now = nil
	bannerLeft = 0
	bannerBox.Visible = false
	Guide.setHint(nil)
end

-- 지금 띄울 안내를 고른다(셈은 shared/lune/ui/guideText.luau)
Guide.pick = GuideText.pick

return Guide
