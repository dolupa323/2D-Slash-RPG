-- 키 설정 창(넓은 창) — 하는 일마다 지금 키가 적힌 단추가 있다. 단추를 누른 뒤 새 키를 누르면 바뀐다.
--  이미 쓰는 키면 둘이 자리를 바꾼다. 「기본으로」는 처음 세팅으로 돌린다. 바꾼 것은 서버에 저장된다 — 계정의 모든 캐릭터가 같이 쓴다(2026-11-07 사용자: "지금 키세팅을 캐릭터별로 해줘야하는 불편함이있어" · 그 전에는 캐릭터마다).
--  사용자 결정(2026-10-06): 기본 키를 주되 유저가 자유롭게 바꾼다. 화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.shared.lune.ui.format)
local Ui = require(script.Parent.ui)
local Input = require(script.Parent.Parent.input)

local C = Ui.COLOR
local ROW = Ui.M.button + 4
local PER_COLUMN = 11 -- (10 → 11: 2026-11-24 길드 창(L)이 창을 여는 키에 하나 늘어 서른 칸이 넘는다 — 넘치면 「퀵슬롯 14」가 잘렸다)
local COLUMNS = 3 -- 세 단: 기본 동작 · 창을 여는 키 · 퀵슬롯의 키 차례로 채운다
local COL_W, GAP = 190, 16 -- 한 단의 폭 · 단 사이
local KEY_W = 70 -- 키가 적힌 단추의 폭

local KT = require(ReplicatedStorage.shared.lune.data["ui.generated"]).keyType -- 조작 타입(2026-11-24 저녁 — 공방 design/ui.js의 KEYTYPE)
local TYPE_H = 30 -- 맨 아래의 조작 타입 줄
local KeysWindow = { wide = true }

function KeysWindow.size(): (number, number)
	return COL_W * COLUMNS + GAP * (COLUMNS - 1), 34 + PER_COLUMN * ROW + TYPE_H
end

-- 화면에 적을 "하는 일"의 차례와 이름. ctx.actions() = { { action, name } … }
function KeysWindow.build(body: Frame, ctx, w: number, _h: number)
	local actions = ctx.actions()
	local buttons = {}
	local waiting: string? = nil
	local note = Ui.text(body, "바꿀 단추를 누른 뒤 새 키를 누른다", 0, 5, w - 110, { color = C.dim })

	local function redraw()
		for _, item in actions do
			local key = Input.BIND[item.action]
			local b = buttons[item.action]
			if b then
				b:setText(if waiting == item.action then "…" else Format.key(if key then key.Name else "-"))
				b:setMain(waiting == item.action)
			end
		end
		note:set(if waiting then "새 키를 누른다(같은 단추를 다시 누르면 그만둔다)" else "바꿀 단추를 누른 뒤 새 키를 누른다")
	end

	for i, item in actions do
		if i > PER_COLUMN * COLUMNS then
			break -- 세 단에 들어가는 만큼만
		end
		local col = (i - 1) // PER_COLUMN
		local row = (i - 1) % PER_COLUMN
		local x, y = col * (COL_W + GAP), 34 + row * ROW
		Ui.text(body, item.name, x, y + 7, COL_W - KEY_W - 8, { font = "body" })
		buttons[item.action] = Ui.button(body, "", x + COL_W - KEY_W, y, KEY_W, function()
			if waiting == item.action then
				waiting = nil
				Input.capture(nil)
				redraw()
				return
			end
			local okRune, runeUp = pcall(function()
				return require(script.Parent.Parent.runeView).prompting()
			end)
			if okRune and runeUp then
				return -- 룬 해방 판이 떠 있다: 그 판이 화살표를 받는 중이다(여기서 키를 기다리면 다음 화살표가 이 일의 키로 바뀌어 저장됐다 — 검토 ⑤)
			end
			waiting = item.action
			redraw()
			Input.capture(function(key: Enum.KeyCode)
				Input.rebind(item.action, key)
				waiting = nil
				redraw()
				ctx.saveKeys()
			end)
		end)
	end
	-- (2026-11-19 검토: 한 번 누르면 바꿔 둔 키가 모두 처음으로 돌아갔다 — 누르면 「한 번 더 눌러 확인」으로 바뀌고 3초 안에 다시 눌러야 되돌린다)
	local resetArmed = -99
	local resetBtn
	resetBtn = Ui.button(body, "기본으로", w - 100, 0, 100, function()
		if os.clock() - resetArmed < 6 then -- (글이 「한 번 더 눌러 확인」인 동안은 늘 — 2026-12-27 S868: 3초 뒤에 누르면 다시 처음부터 셌다)
			resetArmed = -99
			resetBtn:setText("기본으로")
			waiting = nil
			Input.capture(nil)
			ctx.resetKeys()
			redraw()
			ctx.saveKeys()
		else
			resetArmed = os.clock()
			resetBtn:setText("한 번 더 눌러 확인")
			task.delay(6.1, function() -- (2026-11-24 night: 3 s was too short to read and press again - 6 s like the guild window)
				if os.clock() - resetArmed >= 6 then
					pcall(function()
						resetBtn:setText("기본으로")
					end)
				end
			end)
		end
	end, { h = 22, font = "small" })
	-- 조작 타입(2026-11-24 저녁 — 사용자: "wasd 가 익숙한 키타입, 방향키가 익숙한 키타입 나누어서"): 맨 아래 줄에 타입마다 단추 — 지금 타입은 민트.
	--  다른 타입을 누르면 「한 번 더 눌러 확인」(3초) → 그 타입의 기본 키가 깔린다(바꿔 둔 키는 그 타입의 기본으로 돌아간다)
	local typeY = 34 + PER_COLUMN * ROW + 6
	Ui.line(body, 0, typeY - 3, w)
	Ui.text(body, KT.words.label, 0, typeY + 6, 90, { font = "body" })
	local typeBtns, armed, armedAt = {}, nil, -99
	local typeNote = Ui.text(body, "바꿔 둔 키는 모두 처음으로 돌아간다", 0, 17, w - 108, { color = C.red })
	typeNote:show(false)
	local function drawTypes()
		local now = if ctx.keyType then ctx.keyType() else "arrow"
		for _, q in KT.list do
			local b = typeBtns[q.id]
			b:setMain(q.id == now)
			b:setText(if armed == q.id and os.clock() - armedAt < 6 then KT.words.sure else q.name)
		end
		-- 바꾸면 따로 바꿔 둔 키가 모두 사라진다는 것을 확인할 때 적는다(2026-12-27 S868 — 전에는 「한 번 더 눌러 확인」뿐이라 바꾸고 나서야 알았다)
		if typeNote then
			typeNote:show(armed ~= nil and os.clock() - armedAt < 6)
		end
	end
	for i, q in KT.list do
		local b
		b = Ui.button(body, q.name, 96 + (i - 1) * 136, typeY, 130, function()
			local now = if ctx.keyType then ctx.keyType() else "arrow"
			if q.id == now then
				return
			end
			if armed == q.id and os.clock() - armedAt < 6 then
				armed = nil
				waiting = nil
				Input.capture(nil)
				if ctx.setKeyType then
					ctx.setKeyType(q.id)
				end
				redraw()
			else
				armed, armedAt = q.id, os.clock()
				task.delay(6.1, function() -- (2026-11-24 night: 3 s was too short to read and press again - 6 s like the guild window)
					pcall(drawTypes)
				end)
			end
			drawTypes()
		end, { h = 22, font = "small" })
		b.frame.Name = "KeyType_" .. q.id
		typeBtns[q.id] = b
	end
	drawTypes()
	redraw()

	return {
		refresh = function() end,
		destroy = function()
			if waiting then -- 내가 키를 기다리던 중일 때만 가로채기를 푼다(2026-11-19 검토 ③ — 그 전에는 창을 닫으면 룬 해방 판이 걸어 둔 가로채기까지 지워 화살표가 먹지 않았다)
				Input.capture(nil)
			end
		end,
	}
end

return KeysWindow
