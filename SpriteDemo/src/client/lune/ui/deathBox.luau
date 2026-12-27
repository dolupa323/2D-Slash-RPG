-- 쓰러졌을 때 묻는 상자 — 「쓰러졌다 · 마을로 돌아갈까요?」와 단추 하나(공방 js/lune/design/ui.js의 UILAYOUT.death → Layout.DEATH).
--  사용자 2026-10-08: "죽으면 비석 세우고, 모달띄워서 마을로 갈거냐고 물어보는 딜레이를 넣읍시다."
--  쓰러지고 조금 뒤(싸움의 규칙 reviveWait)에 화면 위쪽 가운데에 뜬다. 단추를 누를 때까지 떠 있고(저절로 마을로 가지 않는다), 파티원이 소생으로 일으켜 주면 사라진다.
--  파티 초대 알림(partyHud.luau)과 같은 부품으로 짓는다 — PC는 마우스로, 스마트폰은 손가락으로 누른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage.shared.lune.ui.layout)
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local D = Layout.DEATH

local DeathBox = {}
DeathBox.holder = nil :: Frame?

function DeathBox.shown(): boolean
	return DeathBox.holder ~= nil
end

function DeathBox.hide()
	if DeathBox.holder then
		DeathBox.holder:Destroy()
		DeathBox.holder = nil
	end
end

-- root = 늘 보이는 화면의 틀 · onReturn = 「마을로 돌아간다」를 눌렀을 때 · weakMin = 되살아난 뒤 약해짐이 남는 분(0이면 그 줄을 비운다 — Lv.10 아래는 벌칙이 없다)
--  lives = 주간 보스의 방에서 싸우는 동안의 내 남은 데스 카운트(2026-10-27 — 없으면 여느 상자): 묻는 글 「일어나면 데스 카운트 3 → 2」 · 단추 「일어나기」(1이면 「모두 썼다」 · 「나가기」) ·
--   안내 「파티원의 소생으로 일어나면 줄지 않는다」(글은 design/weekboss.js의 words — 자리는 이 상자 그대로)
--  here = 마을로 가지 않고 그 자리(그 방의 처음 자리)에서 일어난다(2026-12-11 S722 — 서버 onReturn과 같은 갈래: 주간 보스를 깬 뒤의 방 · 튜토리얼의 꿈):
--   묻는 글을 비우고 단추를 「일어나기」로(그 전에는 「마을로 돌아갈까요?」 · 「마을로 돌아가기」였지만 마을로 가지 않았다)
--  why = 안내 한 줄의 갈래(boot.luau state.deathHint — 2026-12-27 S868): "rift" 던전 · 토벌(문 앞으로 나간다) · "wait" 데스 카운트를 다 썼지만 파티원이 싸우는 중(나가면 보상을 못 받는다)
DeathBox.RIFT_TEXT, DeathBox.RIFT_YES = "문 앞으로 나갈까요? 오늘 횟수는 줄지 않는다", "문 앞으로 나가기"
DeathBox.WAIT = "기다리면 파티가 격파할 때 보상을 함께 받는다"
function DeathBox.show(root: Instance, onReturn: () -> (), weakMin: number?, lives: number?, here: boolean?, why: string?)
	DeathBox.hide()
	local holder = Stage.place(root, "DeathBox", D.at, D.x, D.y, D.w, D.h)
	holder.ZIndex = 40
	local panel = Ui.panel(holder, 0, 0, D.w, D.h)
	local inner = D.w - D.pad * 2
	local text, hint, yes = D.text, D.hint, D.yes
	if lives then
		local W = require(ReplicatedStorage.shared.lune.sim.weekly).DATA.words
		text = if lives > 1 then (string.gsub(string.gsub(W.deathText, "{n}", tostring(lives)), "{m}", tostring(lives - 1))) else W.deathLast
		hint, yes = W.deathHint, if lives > 1 then W.deathYes else W.deathOut
	elseif here then
		text, yes = "", require(ReplicatedStorage.shared.lune.sim.weekly).DATA.words.deathYes
	end
	if why == "rift" and not lives and not here then
		text, yes = DeathBox.RIFT_TEXT, DeathBox.RIFT_YES
	elseif why == "wait" then
		hint = DeathBox.WAIT
	end
	Ui.text(panel, D.title, D.pad, D.titleY, inner, { font = "body", color = C.gold })
	Ui.text(panel, text, D.pad, D.textY, inner)
	if weakMin and weakMin > 0 then -- 쓰러진 벌칙(2026-10-18 — 전에는 화면 어디에도 보이지 않았다)
		Ui.text(panel, (string.gsub(D.weak, "{m}", tostring(weakMin))), D.pad, D.weakY, inner, { color = C.red })
	end
	Ui.text(panel, hint, D.pad, D.hintY, inner, { color = C.dim })
	local sent = false
	Ui.button(panel, yes, D.pad, D.buttonY, inner, function()
		if not sent then
			sent = true -- 한 번만 보낸다(서버가 마을로 옮기면 이 상자는 사라진다)
			onReturn()
			task.delay(1.5, function()
				sent = false -- 받아들여지지 않았으면(너무 일렀다) 다시 누를 수 있다
			end)
		end
	end, { main = true }).frame.Name = "Return"
	DeathBox.holder = holder
end

return DeathBox
