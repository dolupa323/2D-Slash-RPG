-- 게임 안에서 언어를 바꾼 뒤의 화면(2027-01-02 S949 — 디스코드 버그 제보 「칭호 낀 채로 언어 바꾸면 칭호 위치가 약간 삐뚤어져요」)
--  까닭: 글은 그 자리에서 새 말로 다시 그려지지만(pixelText.RefreshAll), 폭으로 놓은 자리는 그것을 맡은 곳이 다시 놓아야 한다(label.Placed).
--  ① 칭호가 이름의 가운데에 있다 ② 레벨 글이 이름 왼쪽에 붙어 있다 ③ 마을 축포 상자의 「↑ 불꽃 쏘기」가 새 말로 바뀐다 ④ 떠 있는 주민의 말풍선에 글이 든다
local g = SCREEN_GAME({ seed = 949, who = "riven", locale = "ko-kr" })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local Ui = g.creq("Client/lune/ui/ui")
local Talk = g.creq("Client/lune/ui/talk")
local ViewOpts = g.creq("Client/lune/viewOpts")
local PixelText = g.creq("Client/modules/ui/pixelText")
local Lang = g.creq("ReplicatedStorage/shared/lune/lang")
rig.run(3)
local s = World.session(ME)
s.hero.titles = s.hero.titles or {}
s.hero.titles.max10 = true
s.hero.title = "max10"
World.jump(ME, "town")
rig.run(3)
for _ = 1, 8 do
	if not Windows.closeTop() then
		break
	end
end
rig.run(0.5)
local tag = state.tag
expect(tag ~= nil and tag.title ~= nil and tag.title.Frame.Visible, "내 이름표에 칭호가 보인다")
local crate = nil
for _, t in state.view.tags do
	if t.up then
		crate = t
	end
end
expect(crate ~= nil, "마을에 「↑ …」로 시작하는 이름표(축포 상자)가 있다")
local npc = state.view.npcs[1]
local LONG = "이 문을 지나면 마을 어귀예요."

local function check(where)
	local off = math.abs((tag.title.Frame.Position.X.Offset + tag.title.Width / 2) - tag.Width / 2)
	expect(off <= 1, ("%s: 칭호가 이름의 가운데 — %.1f점 벗어남"):format(where, off))
	local leadEnd = tag.lead.Frame.Position.X.Offset + tag.lead.Width + Ui.TAG_LEAD_GAP + (tag.leadShift or 0)
	expect(leadEnd <= 0 and leadEnd >= -12, ("%s: 레벨 글이 이름 왼쪽에 붙어 있다 — %d"):format(where, leadEnd))
end
check("처음(한국어)")
local last = nil
for _, code in { "en", "es", "th", "ja", "zh", "ko", "en", "ko" } do
	Talk.hush()
	Talk.say(npc.def, LONG, 30)
	ViewOpts.lang = code
	ViewOpts.applyLang()
	expect(Lang.code == code, code .. ": 언어가 바뀌었다")
	check(code)
	-- 축포 상자: 그 언어로 처음부터 놓았을 때와 같은 글
	local want = g.creq("Client/lune/input").upFix(crate.up)
	expect(PixelText.Texts()[crate.label.Frame] == want, ("%s: 축포 상자의 글 — %s (바라는 것 %s)"):format(code, tostring(PixelText.Texts()[crate.label.Frame]), want))
	expect(want ~= last, code .. ": 앞 언어의 글과 다르다")
	last = want
	-- 말풍선: 그 언어로 새로 말했을 때와 같은 크기 · 시간은 늘지 않는다
	local function size()
		for fr, t in PixelText.Texts() do
			if t == LONG and fr.Parent and fr.Parent.Name == "Chat" then
				return fr.Parent.Size.X.Offset, fr.Parent.Size.Y.Offset
			end
		end
		return nil
	end
	local w, h = size()
	expect(Talk.saying() == npc.def, code .. ": 혼잣말이 그대로 떠 있다")
	Talk.hush()
	Talk.say(npc.def, LONG, 30)
	local w2, h2 = size()
	expect(w ~= nil and w == w2 and h == h2, ("%s: 말풍선의 크기가 글에 맞는다 — %s x %s · 바라는 것 %s x %s"):format(code, tostring(w), tostring(h), tostring(w2), tostring(h2)))
end
-- 혼잣말이 없을 때 언어를 바꿔도 말풍선이 생기지 않는다
Talk.hush()
ViewOpts.lang = "en"
ViewOpts.applyLang()
expect(Talk.saying() == nil, "혼잣말이 없으면 말풍선이 생기지 않는다")
for _, key in rig.order do
	expect(false, "화면 오류: " .. string.sub(tostring(key), 1, 200))
end
g.close()
