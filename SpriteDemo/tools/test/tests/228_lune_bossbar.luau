-- 보스 체력 줄의 틀(2026-12-02 — 유저 의견 「보스마다 체력바 꾸미기」 → 사용자 "체력줄은 다 꾸며" · 공방 assetpack/lune/ui/bossbar)
--  ① 모든 보스(boss = true)에 틀이 있다 · PC · 폰 ② 그림판 안 · 안쪽 칸이 체력 줄의 폭과 높이 그대로 ③ 그림을 올렸다
--  ④ 화면(BossView.setFrame): 체력 줄 뒤에 그 자리로 · 이름 · 패턴 줄을 테만큼 비킨다 · 틀이 없는 보스는 감춘다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local BAR = req("ReplicatedStorage/shared/lune/data/bossbar.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local B = Layout.BOSS

expect(typeof(ASSETS[BAR.sheet]) == "string" and ASSETS[BAR.sheet] ~= "", "틀의 그림판을 올렸다(" .. BAR.sheet .. ")")
eq(BAR.h, B.h, "안쪽 칸의 높이 = 체력 줄의 높이")
local n = 0
for kind, def in COMBAT.mobs do
	if def.boss then
		n += 1
		local set = BAR.list[def.sprite]
		expect(set ~= nil, ("%s(%s): 틀이 있다"):format(def.name, kind))
		if set then
			for key, w in { pc = B.w, touch = B.wTouch or B.w } do
				local r = set[key]
				expect(r ~= nil and #r == 6, ("%s %s: 자리"):format(kind, key))
				expect(r[1] >= 0 and r[2] >= 0 and r[1] + r[3] <= 1024 and r[2] + r[4] <= 1024, ("%s %s: 그림판 안(한 변 1024)"):format(kind, key))
				expect(r[5] >= 0 and r[5] + w <= r[3] and r[6] >= 0 and r[6] + BAR.h <= r[4], ("%s %s: 체력 줄(%d x %d)이 틀 안에 든다"):format(kind, key, w, BAR.h))
				expect(r[3] - w <= 140 and r[4] <= 60, ("%s %s: 끝 장식이 너무 크지 않다(%d x %d)"):format(kind, key, r[3], r[4]))
			end
			expect(set.top >= 0 and set.top <= 16 and set.bot >= 0 and set.bot <= 14, kind .. ": 위 · 아래 테")
		end
	end
end
expect(n >= 10, ("보스 %d"):format(n))

-- ---- 화면 ----
do
	-- (화면 부품은 가짜 — 시험 24 · 110과 같게)
	local function label(name)
		return { Name = name, Visible = false, ZIndex = 1, Image = "", Destroy = function() end }
	end
	local any = setmetatable({}, { __index = function() return "c" end })
	MOCK("Client/lune/stage", { image = function(_, name) return label(name) end })
	MOCK("Client/lune/overlay", { x = function(v) return v end, y = function(v) return v end, len = function(v) return v end })
	MOCK("Client/lune/ui/ui", { COLOR = any, M = any, bar = function() return { frame = label("bar") } end, box = function() return label("box") end })
	MOCK("Client/lune/ui/kit", { COLOR = any, box = function() return label("box") end })
	MOCK("Client/lune/ui/itemCell", {})
	MOCK("Client/modules/ui/pixelText", {})
	local BossView = req("Client/lune/bossView")
	local function item()
		return { x = 0, y = 0, move = function(self, x, y) self.x, self.y = x, y end }
	end
	BossView.frame = { Visible = false }
	BossView.name, BossView.pat, BossView.week, BossView.lives = item(), item(), item(), item()
	BossView.imm = item() -- 바인드 면역 줄(2026-12-10 S699)
	BossView.layoutTouch = false
	BossView.setFrame("shadowarcher")
	local r, set = BAR.list.shadowarcher.pc, BAR.list.shadowarcher
	expect(BossView.frame.Visible == true and BossView.frame.Image == ASSETS[BAR.sheet], "그림자 사수의 틀을 놓는다")
	expect(BossView.frame.ImageRectOffset == Vector2.new(r[1], r[2]) and BossView.frame.ImageRectSize == Vector2.new(r[3], r[4]), "그림판 안의 자리")
	expect(BossView.frame.Position.X.Offset == -r[5] and BossView.frame.Position.Y.Offset == B.barY - r[6], "체력 줄(0, barY)이 틀의 안쪽 칸에 온다")
	-- 이름의 아래 끝(12점)이 위 테보다 위 · 패턴 줄이 아래 테보다 아래
	expect(BossView.name.y + 12 <= B.barY - set.top + 1, ("이름이 위 테에 걸리지 않는다(이름 y %d · 테 %d)"):format(BossView.name.y, set.top))
	expect(BossView.pat.y >= B.barY + B.h + set.bot, ("패턴의 이름이 아래 테에 걸리지 않는다(%d)"):format(BossView.pat.y))
	eq(BossView.week.y - Layout.WEEKLY.timeY, BossView.pat.y - B.patY, "남은 시간 줄도 같이 비킨다")
	eq(BossView.imm.y - Layout.WEEKLY.timeY - 16, BossView.week.y - Layout.WEEKLY.timeY, "바인드 면역 줄(남은 시간 줄의 16점 아래)도 같이 비킨다")
	-- 폰: 좁은 틀
	BossView.layoutTouch = true
	BossView.setFrame("lavagiant")
	eq(BossView.frame.ImageRectSize, Vector2.new(BAR.list.lavagiant.touch[3], BAR.list.lavagiant.touch[4]), "폰은 좁은 줄의 틀")
	-- 틀이 없는 것: 감추고 줄은 제자리
	BossView.setFrame("nobody")
	expect(BossView.frame.Visible == false and BossView.name.y == 0 and BossView.pat.y == B.patY, "틀이 없으면 맨 체력 줄 · 글 줄은 제자리")
	BossView.frame, BossView.name, BossView.pat, BossView.week, BossView.lives, BossView.imm = nil, nil, nil, nil, nil, nil
end
