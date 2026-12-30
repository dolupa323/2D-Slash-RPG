-- 소리 설정 창 — 메뉴 → 「소리 설정」. 배경 음악과 효과음의 크기를 따로 열 칸으로(한 칸 10%).
--  사용자 2026-10-13: "소리조절 있어야합니다." — 그 앞에는 메뉴에 「소리 끄기 / 켜기」뿐이었다.
--  줄마다: 이름 · 「−」 · 칸 열 개(찬 칸 = 민트 — 눌러서 그 칸까지 · 모두 껐으면 흐린 회색) · 「+」 · %. 아래에 「모두 끄기 / 켜기」와 안내 글.
--  바꾸면 바로 그 크기로 나고(music.luau), 계정에 저장된다(ctx.saveSound → 서버의 Sound). 모양은 공방 시험 탭의 js/lune/ui/paint.js(paintSound)와 같다.
--  화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage.shared.lune.ui.layout)
local Ui = require(script.Parent.ui)
local Music = require(script.Parent.Parent.music)
local Stage = require(script.Parent.Parent.stage)
local ViewOpts = require(script.Parent.Parent.viewOpts) -- 화면(다른 사람의 스킬 효과 · 피해 숫자 — 2026-10-18)
local Lang = require(ReplicatedStorage.shared.lune.lang) -- (태국어 화면이면 언어 안내 자리에 태국 글자 글꼴의 출처 — S663)

local C = Ui.COLOR
local S = Layout.SOUND

local SoundWindow = {}

-- 속의 온 높이
function SoundWindow.full(): number
	local V = S.view
	local G = S.lang
	local P = S.touch
	return #S.rows * S.row + S.muteY + Ui.M.button + V.gap + V.headH + #V.rows * (V.rowH or S.row) + G.gap + G.headH + S.btn + G.foot -- (안내 글은 제목 줄의 오른쪽에 — 2026-12-29 S888) -- (언어 — 2026-10-27 · 화면의 줄 높이 rowH — 2026-10-30 「내 피해 숫자」를 더하며 34 → 28: 폰 틀 432에 들게)
		+ P.gap + P.rowH + Ui.M.small -- (폰 단추 배치 — 2026-10-28: 제목과 단추가 한 줄)
end
SoundWindow.FRAME = 64 -- 창의 테두리 · 제목 · 화면 위아래의 틈
-- 창의 속: 화면이 낮으면(폰 — 격자 432) 그만큼만 — 넘치는 것은 밀어서 본다(2026-12-29 S888: 「펫」 · 「소환수」 두 줄이 늘었다)
function SoundWindow.size(): (number, number)
	return S.w, math.min(SoundWindow.full(), Stage.uiH - SoundWindow.FRAME)
end

-- 줄 안에서의 자리: 첫 칸의 x · 「+」의 x
function SoundWindow.bar(): (number, number)
	local x = S.labelW + S.btn + S.barGap
	return x, x + S.steps * S.seg + (S.steps - 1) * S.gap + S.barGap
end

function SoundWindow.pct(v: number): string
	return ("%d%%"):format(math.floor(v / S.steps * 100 + 0.5))
end

function SoundWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local full = SoundWindow.full()
	if full > h then
		body = Ui.scroll(body, 0, 0, w + 6, h, full, 3) :: any
	end
	local rows = {}
	local barX, plusX = SoundWindow.bar()
	local function set(kind: string, v: number)
		if Music.setLevel(kind, v) then
			ctx.saveSound()
			view.refresh()
		end
	end
	for i, def in S.rows do
		local kind, name = def[1], def[2]
		local y = (i - 1) * S.row
		local row = { kind = kind, segs = {} }
		Ui.text(body, name, 0, y + math.floor((S.btn - Ui.M.body) / 2), S.labelW - 6, { font = "body" })
		row.minus = Ui.button(body, "-", S.labelW, y, S.btn, function()
			set(kind, Music.level[kind] - 1)
		end, { h = S.btn, font = "body" })
		local by = y + math.floor((S.btn - S.barH) / 2)
		for k = 1, S.steps do
			local x = barX + (k - 1) * (S.seg + S.gap)
			-- 칸: 한 점 테두리(빈 칸) + 속 — 찬 칸은 둘 다 한 색
			local edge = Ui.box(body, x, by, S.seg, S.barH, C.line)
			edge.Name = "Seg" .. k
			local fill = Ui.box(edge, 1, 1, S.seg - 2, S.barH - 2, C.panel2)
			-- 누르는 자리는 칸보다 넓게(사이의 틈까지 · 줄의 높이만큼) — 손가락으로도 누른다
			Ui.hit(Ui.group(body, x, y, S.seg + S.gap, S.btn, "SegHit" .. k)).Activated:Connect(function()
				set(kind, k)
			end)
			row.segs[k] = { edge = edge, fill = fill }
		end
		row.plus = Ui.button(body, "+", plusX, y, S.btn, function()
			set(kind, Music.level[kind] + 1)
		end, { h = S.btn, font = "body" })
		row.pct = Ui.text(body, "", w - S.pctW, y + math.floor((S.btn - Ui.M.small) / 2), S.pctW, { align = "right" })
		rows[i] = row
	end
	local my = #S.rows * S.row + S.muteY
	local mute = Ui.button(body, "", 0, my, S.muteW, function()
		Music.toggle()
		ctx.saveSound()
		view.refresh()
	end)
	Ui.text(body, S.note, S.muteW + 8, my + math.floor((Ui.M.button - Ui.M.small) / 2), w - S.muteW - 8, { align = "right", color = C.dim })
	-- 화면(2026-10-18 — 공방 시험 탭의 paintSound와 같은 모양): 가로줄 · 「화면」 · 줄마다 이름과 오른쪽 끝의 켜짐 / 꺼짐 단추 · 맨 아래 안내
	local V = S.view
	local vy = my + Ui.M.button + V.gap
	Ui.box(body, 0, vy, w, 1, C.line)
	Ui.text(body, V.head, 0, vy + 6, w, { color = C.dim })
	local toggles = {}
	local picks = {} -- 고르는 단추 { b, key, v }(다른 사람의 캐릭터 — 2026-12-29 S885)
	local bh = V.btnH or S.btn
	local function flip(key)
		return function()
			if ViewOpts.toggle(key) then
				ctx.saveSound()
				view.refresh()
			end
		end
	end
	for j, def in V.rows do
		local key, name = def[1], def[2]
		local y = vy + V.headH + (j - 1) * (V.rowH or S.row)
		local ty = y + math.floor((bh - Ui.M.body) / 2)
		if key == "pick" then -- 고르는 단추 여럿: 「다른 사람의 캐릭터」 [그대로] [흐리게] [더 흐리게] — 오른쪽 끝에 붙인다
			local id = def[4]
			local x0 = w - #name * V.pickW - (#name - 1) * V.pickGap
			for k, c in name do
				local v = c[1]
				local b = Ui.button(body, c[2], x0 + (k - 1) * (V.pickW + V.pickGap), y, V.pickW, function()
					if ViewOpts[id] ~= v then
						ViewOpts[id] = v
						ctx.saveSound()
						view.refresh()
					end
				end, { h = bh })
				table.insert(picks, { b = b, key = id, v = v })
			end
			Ui.text(body, def[3], 0, ty, x0 - 6, { font = "body" })
		elseif key == "pair" then -- 한 줄에 둘(2026-11-25 사용자 "설정에 칭호, 길드 이런거 보이게,안보이게 할수있는거 옵션에 넣고"): 「이름표」 · 칭호 [켜짐] · 길드 [켜짐] — 오른쪽 끝부터 놓는다
			local x = w
			local bw, tw = def[5] or V.btnW, def[4] or V.pairW -- (이 줄만의 단추 폭 · 글 폭 — 「피해 숫자」: 2026-12-29 S890)
			for k = #name, 1, -1 do
				local it = name[k]
				x -= bw
				toggles[it[1]] = Ui.button(body, V.on, x, y, bw, flip(it[1]), { h = bh })
				x -= 4 + tw
				Ui.text(body, it[2], x, ty, tw, { font = "body", align = "right" })
				x -= 8
			end
			Ui.text(body, def[3], 0, ty, x, { font = "body" })
		else
			Ui.text(body, name, 0, ty, w - V.btnW - 8, { font = "body" })
			toggles[key] = Ui.button(body, V.on, w - V.btnW, y, V.btnW, flip(key), { h = bh })
		end
	end
	Ui.text(body, V.note, 40, vy + 5, w - 40, { color = C.dim, align = "right" })
	-- 언어(2026-10-27 — 공방 paintSound와 같은 모양): 줄 위에 「언어」 · 자동 / 한국어 / English(고른 것이 강조) · 안내. 고르면 바로 화면의 글이 바뀌고 계정에 저장된다
	local G = S.lang
	local gy = vy + V.headH + #V.rows * (V.rowH or S.row) + G.gap
	Ui.box(body, 0, gy, w, 1, C.line)
	Ui.text(body, G.head, 0, gy + 6, w, { color = C.dim })
	local langs = {}
	local lx = 0
	for _, def in G.choices do
		local id, bw = def[1], def[3] or G.btnW -- (단추마다 제 폭 — 번체 중국어까지 일곱이 한 줄에: 2026-12-30 S918)
		langs[id] = Ui.button(body, def[2], lx, gy + G.headH, bw, function()
			if ViewOpts.lang ~= id then
				ViewOpts.lang = id
				ViewOpts.applyLang()
				ctx.saveSound()
				view.refresh()
			end
		end, { h = S.btn })
		lx += bw + (G.btnGap or 8)
	end
	-- (2026-12-06 S663) 태국어 화면에서는 이 자리에 태국 글자 글꼴의 출처(G.credit — 「Plain Pixel」은 CC BY 4.0: 출처를 밝혀야 한다 · 창은 폰 틀에 맞춰 줄을 더할 수 없다)
	local langNote = Ui.text(body, G.note, 30, gy + 5, w - 30, { color = C.dim, align = "right" })
	-- 폰 단추 배치(2026-10-28 — 공방 paintSound와 같은 모양): 새 배치 / 예전 배치(상호작용 단추가 조이스틱 바로 옆) · 고르면 바로 단추가 옮겨지고 계정에 저장된다
	local P = S.touch
	local py = gy + G.headH + S.btn + G.foot + P.gap
	local px = w - #P.choices * P.btnW - (#P.choices - 1) * 8 -- 단추는 오른쪽 끝에 붙인다(제목과 한 줄 — 창이 폰의 가장 작은 격자에 들어가게)
	Ui.box(body, 0, py, w, 1, C.line)
	Ui.text(body, P.head, 0, py + 4 + math.floor((S.btn - Ui.M.small) / 2), px - 6, { color = C.dim })
	local layouts = {}
	for j, def in P.choices do
		local id = def[1]
		layouts[id] = Ui.button(body, def[2], px + (j - 1) * (P.btnW + 8), py + 4, P.btnW, function()
			if ViewOpts.touch ~= id then
				ViewOpts.touch = id
				ViewOpts.applyTouch()
				ctx.saveSound()
				view.refresh()
			end
		end, { h = S.btn })
	end
	Ui.text(body, P.note, 0, py + P.rowH, w, { color = C.dim })

	function view.refresh()
		for _, row in rows do
			local v = Music.level[row.kind]
			for k, seg in row.segs do
				local color = if k <= v then (if Music.on then C.accent else C.off) else nil
				seg.edge.BackgroundColor3 = color or C.line
				seg.fill.BackgroundColor3 = color or C.panel2
			end
			row.minus:setEnabled(v > 0)
			row.plus:setEnabled(v < S.steps)
			row.pct:set(if Music.on then SoundWindow.pct(v) else S.off)
			row.pct:color(if Music.on and v > 0 then C.text else C.dim)
		end
		mute:setText(S.mute[if Music.on then 1 else 2])
		mute:setMain(not Music.on)
		for key, b in toggles do
			local on = if key == "light" then ViewOpts.lightOn() else ViewOpts[key] == true
			b:setText(if on then V.on else V.off)
			b:setMain(on)
		end
		for _, p in picks do
			p.b:setMain(ViewOpts[p.key] == p.v)
		end
		for id, b in langs do
			b:setMain(ViewOpts.lang == id)
		end
		langNote:set(if Lang.code == "th" and G.credit then G.credit else G.note)
		for id, b in layouts do
			b:setMain(ViewOpts.touch == id)
		end
	end
	view.refresh()
	return view
end

return SoundWindow
