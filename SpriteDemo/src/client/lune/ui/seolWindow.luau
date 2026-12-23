-- 설 연휴의 선물 창(이벤트 창의 배너 「설날」 → 이 창 — 2026-12-23 S846 「설날 대축제」 · 공방 js/lune/design/seol.js SEOL.day).
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어"
--  크리스마스 창(ui/xmasWindow.luau)과 같은 틀: 위 = 그림 띠(붉은 저녁 하늘 · 청사초롱 기둥 · 복양이 · 복까치 · 아기 호랑이) · 큰 제목 · D-n /
--  가운데 = 날마다의 선물 칸 넷(2월 6 ~ 9일 — XmasWindow.drawGifts) / 아래 = 「받기」(열린 선물을 모두 — 서버가 준다: ctx.seoldayDo("dayTake")) · 결과 한 줄. 셈 = shared/lune/sim/seolday.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Seolday = require(lune.sim.seolday)
local Winter = require(lune.sim.winter)
local EventTab = require(lune.sim.eventTab)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)
local XmasWindow = require(script.Parent.xmasWindow)

local SeolWindow = {}
local C = Ui.COLOR
local D = Seolday.DATA
local W = Seolday.WORDS
local L = D.look
local LOOK = require(lune.data["winter.generated"]).event.look
local TONE = EventTab.DATA.tones.seolday or {}
local BIND = "LuneSeolWindow"
SeolWindow.STAND = { "amb_fk_lamp", "pet_sl_lamb", "pet_sl_magpie", "pet_sl_tiger" } -- 그림 띠에 서는 것(그림이 있는 것만)

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

function SeolWindow.size()
	return L.w, L.headH + 8 + L.cardH + 8 + Ui.M.button + 4 + Ui.M.small
end

function SeolWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local note, noteTone = nil, nil
	local holder: Frame? = nil
	local t0 = os.clock()
	-- 그림 띠
	local headF = Ui.group(body, 0, 0, w, L.headH, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, L.headH, { ground = L.ground, sky = TONE.sky, dot = 1.5 })
	local rowX = w - 24 - scene.rowWidth(SeolWindow.STAND, 3)
	scene.row(SeolWindow.STAND, rowX, 3)
	local textW = math.max(120, math.min(210, rowX - 12 - 6))
	local titleW = Ui.measure(W.title, "title")
	Ui.text(headF, W.title, 13, 9, 180, { font = "title", color = hex(LOOK.titleShade) })
	Ui.text(headF, W.title, 12, 8, 180, { font = "title", color = hex(LOOK.title) })
	Ui.text(headF, W.line, 12, 32, textW, { color = hex(LOOK.purse), lines = 2, line = 12, outline = true })
	local dLeft = Ui.text(headF, "", 12 + math.min(titleW, 180) + 8, 14, math.max(40, textW - math.min(titleW, 180) - 8), { color = hex(LOOK.purse) })
	-- 아래 줄: 「받기」 · 결과
	local by = L.headH + 8 + L.cardH + 8
	local take = Ui.button(body, W.take, w - 90, by, 90, function()
		if ctx.seoldayDo then
			local res = ctx.seoldayDo("dayTake")
			if res then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			end
		end
		view.refresh()
	end, { main = true })
	take.frame.Name = "Take"
	local noteText = Ui.text(body, "", 0, by + math.floor((Ui.M.button - Ui.M.small) / 2), w - 98, { color = C.dim })

	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	function view.refresh()
		local v = ctx.seolday and ctx.seolday()
		if holder then
			holder:Destroy()
		end
		holder = Ui.group(body, 0, L.headH + 8, w, L.cardH, "Gifts")
		if not v then
			take:setEnabled(false)
			noteText:set(note or "")
			return
		end
		dLeft:set(if v.on then Format.fill(Winter.WORDS.dLeft, { n = math.floor(v.left / 86400) }) else W.off) -- (「설날 대축제」 창과 같은 셈 — 마지막 날 = D-0)
		XmasWindow.drawGifts(holder :: Frame, v.gifts, w, { h = L.cardH, gap = L.gap, words = W, pics = 3 })
		take:setEnabled(v.ready > 0)
		noteText:set(note or (if v.on then "" else W.off))
		noteText:color(noteTone or C.dim)
	end
	if ctx.seoldayFetch then
		ctx.seoldayFetch()
	end
	view.refresh()
	return view
end

return SeolWindow
