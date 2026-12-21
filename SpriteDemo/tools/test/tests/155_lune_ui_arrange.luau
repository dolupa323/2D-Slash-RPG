-- 「달의 계승자」 — 화면 배치(2026-11-12 사용자: "지금 채팅창처럼 모든 ui 가 끌어서 자리를 옮길수 있어야해 지금 모바일에서 잘려보이는경우 엄청많아").
--  client stage.luau Stage.fit · movedPosition · place · move(옮긴 만큼 · 화면 안) · shared sim/account.luau cleanSound의 ui(기기 종류마다 판의 자리 — 꼴이 틀린 것은 버린다)
--  보는 것: ① 폰의 작은 격자(768x432)에서 기준 격자(960x540)로 놓은 판이 화면 밖으로 나가면 안으로 민다 · 화면보다 큰 판은 그대로 · 화면 안의 판은 그대로
--   ② 옮긴 만큼(Stage.moved)이 놓을 때 더해지고, 다시 놓아도(Stage.move) 지켜진다 · 너무 멀리 옮겨도 화면 안에서 멈춘다 ③ 저장의 꼴 검사
local Stage = req("Client/lune/stage")
local Account = req("ReplicatedStorage/shared/lune/sim/account")

local function px(u: UDim2, W: number): number
	return u.X.Scale * W + u.X.Offset
end
local function py(u: UDim2, H: number): number
	return u.Y.Scale * H + u.Y.Offset
end

-- ① 폰 격자
Stage.uiW, Stage.uiH, Stage.insetTop = 768, 432, 0
eq(Stage.REF_W, 960, "기준 격자의 폭")
do
	local x, y = Stage.fit("tl", 700, 10, 200, 40)
	eq(x, 568, "왼쪽 위에 붙은 판이 오른쪽으로 잘리면 안으로(700 → 568)")
	eq(y, 10, "세로는 그대로")
	local x2, y2 = Stage.fit("tl", 10, 10, 200, 40)
	expect(x2 == 10 and y2 == 10, "화면 안의 판은 그대로")
	local bx, by = Stage.fit("bl", 10, 540 - 30, 200, 60)
	local top = Stage.uiH + by - Stage.REF_H
	expect(top + 60 <= Stage.uiH and top >= 0, "아래에 붙은 판의 아래 끝이 화면 안(위 " .. top .. ")")
	eq(bx, 10, "가로는 그대로")
	local wx = Stage.fit("tc", 0, 0, 960, 540)
	eq(wx, 0, "화면보다 큰 판(덮개)은 그대로")
end

-- ①-2 창 끌기는 느슨하게(2026-11-12 사용자: "모바일에서 어느정도 터치보정이 되어야해 영역밖으로 끌어다놓는다고하면 바로 제자리로 돌아가는게 너무판정이 빡세다"):
--  왼쪽 · 아래로는 화면 밖으로 나가도 된다(왼쪽은 90점 · 제목 줄 30점은 남는다) · 오른쪽 끝(닫기 X)과 위(제목 줄)는 화면 안
do
	local W, H, keepW, keepH = 300, 300, 90, 30
	local function leftTop(at, x, y)
		local u = Stage.atPosition(at, x, y)
		return px(u, Stage.uiW), py(u, Stage.uiH)
	end
	local x, y = Stage.fitLoose("tl", -150, 300, W, H, keepW, keepH)
	local l, tp = leftTop("tl", x, y)
	eq(l, -150, "왼쪽으로 반쯤 나간 창은 그대로(전에는 화면 안으로 밀려 돌아왔다)")
	expect(tp + H > Stage.uiH and tp <= Stage.uiH - keepH, "아래로 나가도 제목 줄은 화면 안(" .. tp .. ")")
	x = Stage.fitLoose("tl", -400, 10, W, H, keepW, keepH)
	l = leftTop("tl", x, 10)
	eq(l, -(W - keepW), "너무 멀리 끌어도 90점은 화면 안에 남는다")
	x = Stage.fitLoose("tl", 700, 10, W, H, keepW, keepH)
	l = leftTop("tl", x, 10)
	eq(l + W, Stage.uiW, "오른쪽 끝(닫기 X)은 화면 안")
	local _, y2 = Stage.fitLoose("tl", 10, -50, W, H, keepW, keepH)
	local _, t2 = leftTop("tl", 10, y2)
	eq(t2, 0, "제목 줄은 화면 위로 나가지 않는다")
end

-- ② 옮긴 만큼
table.clear(Stage.moved)
Stage.moved.Vitals = { x = -40, y = -20 }
local fake = { Name = "Vitals", Size = UDim2.fromOffset(200, 40), Position = UDim2.fromOffset(0, 0) }
local pos = Stage.movedPosition("Vitals", "bc", 380, 480, 200, 40)
eq(px(pos, Stage.uiW), Stage.uiW * 0.5 + 380 - 40 - 480, "옮긴 만큼 왼쪽으로 40")
eq(py(pos, Stage.uiH), Stage.uiH + 480 - 20 - 540, "옮긴 만큼 위로 20")
Stage.move(fake :: any, "bc", 380, 480)
eq(px(fake.Position, Stage.uiW), px(pos, Stage.uiW), "다시 놓아도(Stage.move) 옮긴 만큼을 지킨다")
Stage.moved.Vitals = { x = 5000, y = 0 }
local far = Stage.movedPosition("Vitals", "bc", 380, 480, 200, 40)
expect(px(far, Stage.uiW) <= Stage.uiW - 200, "너무 멀리 옮겨도 화면 안에서 멈춘다")
table.clear(Stage.moved)

-- ②-2 화면 크기가 바뀌어도 옮겨 둔 판끼리 겹치지 않는다(2026-12-21 S831 — 디스코드 제보 「화면 크게하면 두개가 겹쳐보여요!」:
--  아래에 붙는 메뉴 단추 줄을 맨 위로, 위에 붙는 버프 줄을 그 아래로 옮겨 둔 계정 — 최대화한 창(격자 1152x606)에서는 안 겹치는데 전체 화면(1152x648)에서 메뉴 줄만 42점 내려와 겹쳤다)
do
	local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local M, B = UI.hud.menu, UI.hud.buffs
	local function tops(W, H)
		Stage.uiW, Stage.uiH = W, H
		return py(Stage.movedPosition("Menu", M.at, M.x, M.y, M.w, M.h), H), py(Stage.movedPosition("Buffs", B.at, B.x, B.y, B.w, B.h), H)
	end
	-- 창(1152x606)에서 옮긴 것: 메뉴 = 맨 위 · 버프 = 위에서 50점
	Stage.moved.Menu = { x = 0, y = -(606 - (540 - M.y)), gw = 1152, gh = 606 }
	Stage.moved.Buffs = { x = 0, y = 50 - B.y, gw = 1152, gh = 606 }
	local m1, b1 = tops(1152, 606)
	expect(m1 == 0 and b1 == 50, "옮긴 격자에서는 옮긴 그대로(메뉴 " .. m1 .. " · 버프 " .. b1 .. ")")
	local m2, b2 = tops(1152, 648)
	eq(m2, 0, "전체 화면: 위로 옮겨 둔 메뉴 줄은 위에서의 거리를 지킨다(전: 42점 내려왔다)")
	eq(b2, 50, "전체 화면: 버프 줄은 그대로")
	expect(m2 + M.h <= b2, "전체 화면에서 메뉴 줄과 버프 줄이 겹치지 않는다")
	local m3, b3 = tops(768, 432)
	expect(m3 == 0 and b3 == 50, "작은 격자에서도 위에서의 거리가 같다(메뉴 " .. m3 .. " · 버프 " .. b3 .. ")")
	-- 붙는 구석 쪽에 그대로 둔 판(조금만 옮긴 것)은 전과 같다: 아래에 붙는 메뉴를 위로 30점만
	Stage.moved.Menu = { x = -10, y = -30, gw = 1152, gh = 606 }
	local m4 = tops(1152, 648)
	eq(m4, 648 - (540 - M.y) - 30, "아래쪽에 둔 판은 아래에서의 거리를 지킨다")
	eq(px(Stage.movedPosition("Menu", M.at, M.x, M.y, M.w, M.h), 1152), 1152 - (960 - M.x) - 10, "가로도 오른쪽에서의 거리를 지킨다")
	-- 격자가 적혀 있지 않은 것(창의 자리 · 옛 저장을 그대로 건 것)은 전의 셈 그대로
	Stage.moved.Menu = { x = 0, y = -546 }
	eq((tops(1152, 648)), 42, "격자가 없는 옮긴 만큼은 전 그대로(붙는 구석에서의 거리)")
	-- 가운데에 붙는 판을 왼쪽 끝으로 옮긴 것: 왼쪽에서의 거리를 지킨다
	local S = UI.hud.skills
	Stage.uiW, Stage.uiH = 1152, 606
	Stage.moved.Skills = { x = -(1152 / 2 + S.x - 480) + 8, y = 0, gw = 1152, gh = 606 }
	eq(px(Stage.movedPosition("Skills", S.at, S.x, S.y, S.w, S.h), 1152), 8, "스킬 칸을 왼쪽 끝에서 8점에")
	Stage.uiW, Stage.uiH = 960, 540
	eq(px(Stage.movedPosition("Skills", S.at, S.x, S.y, S.w, S.h), 960), 8, "격자가 달라져도 왼쪽 끝에서 8점")
	-- 게임 중에 격자가 바뀐다(2026-12-21 S832 — S831의 검토에서 찾은 것: 「놓인 쪽에서의 거리」를 판을 놓는 순간에만 셈해, 창을 키우는 그 순간에는 고쳐지지 않았다):
	--  화면 틀이 격자를 바꾼 뒤 Stage.replaceMoved가 옮겨 둔 판을 그 자리에서 다시 놓는다
	do
		table.clear(Stage.moved)
		local function panel(name, def)
			local f = { Name = name, Parent = {}, Size = UDim2.fromOffset(def.w, def.h) }
			f.Position = Stage.movedPosition(name, def.at, def.x, def.y, def.w, def.h)
			Stage.placed[name] = { frame = f, at = def.at, x = def.x, y = def.y, w = def.w, h = def.h }
			return f
		end
		Stage.uiW, Stage.uiH = 1152, 606
		Stage.moved.Menu = { x = 0, y = -(606 - (540 - M.y)), gw = 1152, gh = 606 }
		Stage.moved.Buffs = { x = 0, y = 50 - B.y, gw = 1152, gh = 606 }
		Stage.moved.Skills = { x = 5, y = -7 } -- (격자가 적히지 않은 것 — 건드리지 않는다)
		local was = { Menu = Stage.placed.Menu, Buffs = Stage.placed.Buffs, Skills = Stage.placed.Skills, Vitals = Stage.placed.Vitals }
		local menu, buffs, skills, vitals = panel("Menu", M), panel("Buffs", B), panel("Skills", S), panel("Vitals", UI.hud.vitals)
		expect(py(menu.Position, 606) == 0 and py(buffs.Position, 606) == 50, "(준비) 창에서 메뉴 0 · 버프 50")
		local keepS, keepV = skills.Position, vitals.Position
		Stage.uiW, Stage.uiH = 1152, 648 -- 창을 키웠다(전체 화면)
		eq(py(menu.Position, 648), 42, "(앞의 일) 다시 놓기 전: 메뉴 줄은 아래 구석을 따라 42점 내려와 있다")
		Stage.replaceMoved()
		eq(py(menu.Position, 648), 0, "창을 키운 그 자리에서: 메뉴 줄이 위에서 0점으로 다시 놓인다")
		eq(py(buffs.Position, 648), 50, "버프 줄은 그대로")
		expect(py(menu.Position, 648) + M.h <= py(buffs.Position, 648), "게임 중에 창을 키워도 겹치지 않는다")
		expect(skills.Position == keepS and vitals.Position == keepV, "격자가 적히지 않은 판 · 옮기지 않은 판은 건드리지 않는다")
		Stage.uiW, Stage.uiH = 1152, 606 -- 다시 창으로
		Stage.replaceMoved()
		eq(py(menu.Position, 606), 0, "다시 줄여도 화면 밖(-42)으로 나가지 않는다")
		Stage.uiW, Stage.uiH = 768, 432
		Stage.replaceMoved()
		expect(py(menu.Position, 432) == 0 and py(buffs.Position, 432) == 50, "작은 격자로 바뀌어도 위에서의 거리가 같다")
		menu.Parent = nil
		Stage.uiW, Stage.uiH = 1152, 648
		Stage.replaceMoved()
		eq(py(menu.Position, 432), 0, "화면에서 뗀 판은 건드리지 않는다")
		for _, name in { "Menu", "Buffs", "Skills", "Vitals" } do
			Stage.placed[name] = was[name]
		end
	end
	table.clear(Stage.moved)
	Stage.uiW, Stage.uiH = 768, 432
end

-- ③ 저장의 꼴(sim/account.luau cleanSound)
local base = { music = 5, sfx = 5, on = true }
local function with(ui)
	local v = table.clone(base)
	v.ui = ui
	return Account.cleanSound(v)
end
local ok1 = with({ pc = { Vitals = { x = 10, y = -5 }, Window_bag = { x = -100, y = 0 } }, touch = { Chat = { x = 3, y = 4 } } })
expect(ok1 and ok1.ui.pc.Vitals.x == 10 and ok1.ui.pc.Window_bag.x == -100 and ok1.ui.touch.Chat.y == 4, "바른 자리는 받는다")
local bad = with({ pc = { ["a b"] = { x = 1, y = 1 }, Long = { x = 9999, y = 0 }, Frac = { x = 1.5, y = 0 }, Fine = { x = 1, y = 2 } } })
expect(bad and bad.ui.pc["a b"] == nil and bad.ui.pc.Long == nil and bad.ui.pc.Frac == nil and bad.ui.pc.Fine ~= nil, "꼴이 틀린 줄만 버린다(이름 · 범위 · 정수)")
local many = {}
for i = 1, 80 do
	many["P" .. i] = { x = i, y = 0 }
end
local m = with({ pc = many })
local n = 0
for _ in m.ui.pc do
	n += 1
end
eq(n, 60, "기기마다 60개까지")
local g = with({ pc = { Menu = { x = 0, y = -546, gw = 1152, gh = 606 }, Buffs = { x = 0, y = 36, gw = 1152.5, gh = 606 }, Party = { x = 1, y = 1, gw = 1152 } } })
expect(g and g.ui.pc.Menu.gw == 1152 and g.ui.pc.Menu.gh == 606, "옮길 때의 격자(gw · gh)를 같이 받는다(S831)")
expect(g and g.ui.pc.Buffs.x == 0 and g.ui.pc.Buffs.gw == nil and g.ui.pc.Party.gw == nil, "격자의 꼴이 틀리면 격자만 버린다(자리는 받는다)")
local none = Account.cleanSound(base)
expect(none and none.ui == nil, "ui가 없는 옛 저장은 그대로(처음 자리)")
