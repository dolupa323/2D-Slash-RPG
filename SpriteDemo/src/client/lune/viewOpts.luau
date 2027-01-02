-- 화면 설정(2026-10-18 — 메뉴 → 「설정」의 「화면」 두 줄 · 공방 ui.js의 UILAYOUT.sound.view): 다른 사람의 스킬 효과(fx) · 다른 사람의 피해 숫자(nums)를 보일지.
--  메이플 · 로스트아크의 「다른 캐릭터의 스킬 이펙트」처럼 — 사람이 많은 맵에서 폰이 버거울 때 끈다. 내 것은 늘 보인다. 몸의 움직임 · 몬스터의 맞는 모습 · 설치 · 소환은 그대로.
--  소리 설정과 함께 계정에 저장된다(shared/lune/sim/account.luau의 sound.fx · sound.nums — 없으면 켜짐 · sound.lang — 언어, 2026-10-27)
local ViewOpts = { fx = true, nums = true, myNums = true, lang = "auto", touch = "new", tagTitle = true, tagGuild = true, others = 0, pets = 0, summons = 0, dnum = 0, light = nil :: boolean? } -- light = 빛 효과(2026-12-29 S890 — nil = 아직 고르지 않았다: 기기마다의 처음 값) ·  tagTitle · tagGuild = 이름표의 칭호 · 길드를 보일지(2026-11-25 사용자 "설정에 칭호, 길드 이런거 보이게,안보이게 할수있는거 옵션에 넣고") -- myNums = 내가 때린 피해 숫자(2026-10-30 사용자 "자기 자신의 데미지 표기도 설정에서 끄기 켜기 할수있게") -- lang = 언어(2026-10-27 — "auto" · "ko" · "en": shared/lune/lang.luau) · touch = 폰 단추 배치(2026-10-28 — "new" · "old")

-- 다른 사람의 캐릭터를 얼마나 진하게 그리는가(1 = 그대로 — 2026-12-29 S885 사용자 "옵션에서 캐릭터를 타 캐릭터 희미하게 할수있는기능 넣어줄래? 내 캐릭터만 원래대로 보고
--  파티플레이할때 구분이 잘안가니까"): 몸 · 탈것 · 펫 · 앉은 의자 · 따라다니는 소환수 · 대쉬의 잔상. 이름표 · 스킬 효과 · 세워 둔 것(치유의 샘 …)은 그대로다(스킬 효과는 따로 끈다)
local VEIL = require(game:GetService("ReplicatedStorage").shared.lune.data["ui.generated"]).layout.sound.view.veil
function ViewOpts.veil(): number
	return VEIL[ViewOpts.others + 1] or 1
end
-- 펫 · 소환수(리퍼의 소환수 · 무니의 수호령)는 따로 — 내 것까지(2026-12-29 S888 사용자 "그리고 옵션에서 펫이랑, 소환수도 투명도 조절할수있게해줘")
function ViewOpts.petVeil(): number
	return VEIL[ViewOpts.pets + 1] or 1
end
function ViewOpts.summonVeil(): number
	return VEIL[ViewOpts.summons + 1] or 1
end

-- 빛 효과를 켰는가(lightView.luau): 고르지 않았으면 PC는 켬 · 폰은 끔(light.generated의 rule.first)
local FIRST = require(game:GetService("ReplicatedStorage").shared.lune.data["light.generated"]).rule.first
function ViewOpts.lightOn(): boolean
	if ViewOpts.light ~= nil then
		return ViewOpts.light
	end
	return if ViewOpts.kind() == "touch" then FIRST.touch else FIRST.pc
end

-- 저장된 설정을 얹는다(서버가 준 계정의 sound)
function ViewOpts.import(sound: any)
	if typeof(sound) == "table" then
		ViewOpts.fx = sound.fx ~= false
		ViewOpts.nums = sound.nums ~= false
		ViewOpts.myNums = sound.myNums ~= false
		ViewOpts.tagTitle = sound.tagTitle ~= false -- (이름표의 칭호 · 길드 — 2026-11-25)
		ViewOpts.tagGuild = sound.tagGuild ~= false
		ViewOpts.light = if typeof(sound.light) == "boolean" then sound.light else nil
		pcall(function()
			require(script.Parent.lightView).refresh()
		end)
		for _, key in { "others", "pets", "summons" } do
			ViewOpts[key] = if sound[key] == 1 or sound[key] == 2 then sound[key] else 0
		end
		ViewOpts.dnum = if sound.dnum == 1 then 1 else 0 -- 피해 숫자 모양(2026-12-29 S906): 0 쌓이는 숫자(지금까지) · 1 솟는 숫자
		ViewOpts.lang = if sound.lang == "ko" or sound.lang == "en" or sound.lang == "es" or sound.lang == "th" or sound.lang == "ja" or sound.lang == "zh" then sound.lang else "auto" -- (es · th — 2026-12-06 S663 · ja — S664)
		ViewOpts.touch = if sound.touch == "old" or sound.touch == "left" then sound.touch else "new" -- left = 왼손 배치(셋째 — 2026-11-14) · 2026-11-13의 bar(바로가기)는 새 배치로(바로가기 줄은 이제 세 배치 모두)
		ViewOpts.bar = if typeof(sound.bar) == "table" then table.clone(sound.bar) else nil -- 바로가기 줄에 놓은 것(2026-11-13 — touchBar.luau)
		ViewOpts.notice = if typeof(sound.notice) == "number" then sound.notice else 0 -- 마지막으로 본 공지(2026-11-14 — ui/noticeWindow.luau)
		ViewOpts.chat = if typeof(sound.chat) == "table" then sound.chat else nil -- 채팅 창을 옮긴 자리(2026-11-09 — chat.luau Chat.pos · PC)
		-- 화면 배치(2026-11-12 — ui/arrange.luau · 창의 제목 줄 끌기): 기기 종류마다 { [판의 이름] = { x, y } } · 폰의 채팅 창 자리는 그 안의 Chat
		ViewOpts.ui = { pc = {}, touch = {} }
		if typeof(sound.ui) == "table" then
			for _, kind in { "pc", "touch" } do
				if typeof(sound.ui[kind]) == "table" then
					ViewOpts.ui[kind] = table.clone(sound.ui[kind])
				end
			end
		end
		ViewOpts.applyUi()
		-- 채팅 창의 크기 · 최소화 · 퀘스트 알리미의 크기(2026-12-27 S868 — 전에는 들어올 때마다 처음 크기로 돌아갔다)
		pcall(function()
			local Chat = require(script.Parent.chat)
			Chat.setBig(sound.chatBig == true)
			Chat.setMin(sound.chatMin == true)
		end)
		local QuestHud = require(script.Parent.questHud)
		if typeof(sound.questSize) == "number" then
			QuestHud.size = math.clamp(math.floor(sound.questSize), 0, 2)
		end
	end
	ViewOpts.applyLang()
	ViewOpts.applyTouch()
end

-- 지금 기기 종류(PC · 폰)
function ViewOpts.kind(): string
	local ok, touch = pcall(function()
		return require(script.Parent.stage).touchLike()
	end)
	return if ok and touch then "touch" else "pc"
end
-- 저장된 화면 배치를 건다: 판 · 창의 옮긴 만큼(Stage.moved) · 채팅 창의 자리(PC = sound.chat · 폰 = ui.touch.Chat)
function ViewOpts.applyUi()
	local kind = ViewOpts.kind()
	local Stage = require(script.Parent.stage)
	table.clear(Stage.moved)
	for name, v in (ViewOpts.ui and ViewOpts.ui[kind]) or {} do
		if name ~= "Chat" and typeof(v) == "table" then
			-- gw · gh = 옮길 때의 격자(2026-12-21 S831 — stage.luau Stage.movedOffset). 그 전에 저장한 판(격자가 적혀 있지 않다)은 지금의 격자에서 옮긴 것으로 친다:
			--  지금 보이는 자리가 그대로이고, 이 뒤로 화면 크기가 바뀌어도 놓인 쪽(위 · 아래 · 왼쪽 · 오른쪽)에서의 거리를 지킨다. 창의 자리(Window_…)는 전 그대로
			local isWindow = string.sub(name, 1, 7) == "Window_"
			Stage.moved[name] = { x = v.x, y = v.y, gw = if isWindow then nil else v.gw or Stage.uiW, gh = if isWindow then nil else v.gh or Stage.uiH }
		end
	end
	local chatPos = if kind == "touch" then (ViewOpts.ui and ViewOpts.ui.touch.Chat) else ViewOpts.chat
	pcall(function()
		require(script.Parent.chat).setPos(chatPos)
	end)
	-- 이미 지어진 판(퀵슬롯 · 메뉴처럼 불러오기 전에 놓인 것)도 옮긴 자리로 다시 놓는다 · 열린 창도(2026-11-25 사용자 "ui위치 이것저것 건드려서 편집하고 게임을 나갔다가 들어오거나 ui 조정한게 다 원상복구되어버려" —
	--  그 전: Stage.moved만 채워서 접속 때 Hud.init이 먼저 놓은 퀵슬롯 · 메뉴 판이 처음 자리에 남았다)
	for name, rec in Stage.placed do
		if rec.frame and rec.frame.Parent and string.sub(name, 1, 7) ~= "Window_" then
			rec.frame.Position = Stage.movedPosition(name, rec.at, rec.x, rec.y, rec.frame.Size.X.Offset, rec.frame.Size.Y.Offset)
		end
	end
	pcall(function()
		require(script.Parent.ui.windows).relayout()
	end)
end
-- 지금의 화면 배치를 담는다(저장하기 전에): 지금 기기 종류의 것만 바꾼다
function ViewOpts.captureUi()
	local kind = ViewOpts.kind()
	ViewOpts.ui = ViewOpts.ui or { pc = {}, touch = {} }
	local Stage = require(script.Parent.stage)
	local out = {}
	for name, v in Stage.moved do
		out[name] = { x = math.floor(v.x + 0.5), y = math.floor(v.y + 0.5), gw = if v.gw then math.floor(v.gw + 0.5) else nil, gh = if v.gh then math.floor(v.gh + 0.5) else nil }
	end
	local ok, chatPos = pcall(function()
		return require(script.Parent.chat).pos
	end)
	chatPos = if ok then chatPos else nil
	if kind == "touch" then
		out.Chat = if chatPos then { x = chatPos.x, y = chatPos.y } else nil
	else
		ViewOpts.chat = chatPos
	end
	ViewOpts.ui[kind] = out
end

-- 고른 폰 단추 배치를 건다(예전 배치 = 상호작용 단추가 조이스틱 바로 옆 · 체력 막대도 그때의 자리 — 2026-10-28 ·
--  바로가기 = 오른쪽 위 바로가기 판 · 「전체」 묶음 메뉴 — 2026-11-13: touchBar.luau · 버프 · 퀘스트 알리미의 자리도)
function ViewOpts.applyTouch()
	if ViewOpts.touch == "bar" then
		ViewOpts.touch = "new" -- (2026-11-13의 「바로가기」 = 이제 새 배치와 같다 — 셋째 자리는 왼손 배치)
	end
	local old = ViewOpts.touch == "old"
	local bar = true -- 바로가기 줄 = 세 배치 모두(2026-11-14 사용자 — 「세 배치 모두 개편 메뉴로」 · 「전체 판 = 화면 가득」 — 전에는 「바로가기」만 · 새 · 예전 배치는 「메뉴」 단추 → 창 이름 목록)
	pcall(function()
		require(script.Parent.chat).setLeft(ViewOpts.touch == "left") -- (왼손 배치의 채팅 판 자리 — 2026-11-19)
	end)
	pcall(function()
		require(script.Parent.touch).setStyle(ViewOpts.touch)
		require(script.Parent.hud).setLegacy(old)
		require(script.Parent.hud).setLeft(ViewOpts.touch == "left") -- (왼손 배치 — 2026-11-14)
		require(script.Parent.gainLog).setLeft(ViewOpts.touch == "left")
		require(script.Parent.hud).setBar(bar)
		require(script.Parent.questHud).setBar(bar)
		require(script.Parent.touchBar).setItems(ViewOpts.bar)
		require(script.Parent.touchBar).setOn(bar)
	end)
end

-- 고른 언어를 화면에 건다(자동이면 로블록스의 언어 설정) — 바뀌었으면 그려 둔 글을 모두 다시 그린다
function ViewOpts.applyLang()
	local Lang = require(game:GetService("ReplicatedStorage").shared.lune.lang)
	local ok, locale = pcall(function()
		return game:GetService("LocalizationService").RobloxLocaleId
	end)
	local was = Lang.code
	Lang.set(Lang.pick(if ok then locale else nil, ViewOpts.lang))
	if Lang.code ~= was then
		require(script.Parent.Parent.modules.ui.pixelText).RefreshAll()
		pcall(function()
			require(script.Parent.chat).build() -- 채팅 창의 탭 자리는 글의 폭으로 놓는다(언어가 바뀌면 다시 — 2026-11-06)
		end)
		if ViewOpts.onLang then
			ViewOpts.onLang() -- 화면의 말로 바꿔 적어 둔 글(「↑ …」) · 떠 있는 주민의 말풍선(boot가 단다 — 2027-01-02 S949)
		end
	end
end

-- 저장할 꼴에 얹는다(소리 설정의 표에 fx · nums를 더한다)
function ViewOpts.into(t)
	t.fx, t.nums, t.myNums, t.lang, t.touch = ViewOpts.fx, ViewOpts.nums, ViewOpts.myNums, ViewOpts.lang, ViewOpts.touch
	t.tagTitle = if ViewOpts.tagTitle then nil else false -- (이름표의 칭호 · 길드 — 끈 것만 적는다 · 2026-11-25)
	t.tagGuild = if ViewOpts.tagGuild then nil else false
	t.light = ViewOpts.light -- (빛 효과 — 고른 적이 있을 때만 · 2026-12-29 S890)
	t.pets = if ViewOpts.pets > 0 then ViewOpts.pets else nil
	t.summons = if ViewOpts.summons > 0 then ViewOpts.summons else nil
	t.dnum = if ViewOpts.dnum > 0 then ViewOpts.dnum else nil -- (피해 숫자 모양 — 2026-12-29 S906)
	t.others = if ViewOpts.others > 0 then ViewOpts.others else nil -- (다른 사람의 캐릭터를 흐리게 — 2026-12-29 S885)
	t.chat = ViewOpts.chat -- (채팅 창을 옮긴 자리 — 2026-11-09)
	t.ui = ViewOpts.ui -- (화면 배치 — 2026-11-12)
	t.bar = ViewOpts.bar -- (바로가기 줄 — 2026-11-13)
	t.notice = ViewOpts.notice -- (마지막으로 본 공지 — 2026-11-14)
	local Chat, QuestHud = require(script.Parent.chat), require(script.Parent.questHud)
	t.chatBig = if Chat.big then true else nil -- (채팅 창 크게 · 최소화 · 퀘스트 알리미의 크기 — 2026-12-27 S868)
	t.chatMin = if Chat.min then true else nil
	t.questSize = QuestHud.size
	return t
end

function ViewOpts.toggle(key: string): boolean
	if key == "light" then
		ViewOpts.light = not ViewOpts.lightOn()
		pcall(function()
			require(script.Parent.lightView).refresh()
		end)
		return true
	end
	if key ~= "fx" and key ~= "nums" and key ~= "myNums" and key ~= "tagTitle" and key ~= "tagGuild" then
		return false
	end
	ViewOpts[key] = not ViewOpts[key]
	if (key == "tagTitle" or key == "tagGuild") and ViewOpts.onTags then
		ViewOpts.onTags() -- 이름표를 다시 그린다(boot가 단다 — 나 · 다른 사람 모두)
	end
	return true
end

return ViewOpts
