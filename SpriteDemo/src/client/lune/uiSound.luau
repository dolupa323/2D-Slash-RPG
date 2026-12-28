-- 창 · 단추 · 물건 · 알림의 소리(2026-12-28 S879 — 사용자: "우리 효과음이랑 소리좀 Got아스트라 사용해서 뽑아볼래?" → "좋은데? 게임에 적용해")
--  소리를 내는 것은 boot가 단다(UiSound.sfx = Music.sfx). 달지 않은 곳(시험의 가짜 화면)에서는 조용하다.
--  UiSound.play(이름표) = 뜻이 또렷한 소리(창 열기 · 사기 · 강화 …) · UiSound.tap() = 단추를 눌렀다(가벼운 딸깍).
--  한 번 누른 것에 소리가 둘 겹치지 않게: 딸깍은 그 순간의 끝까지 기다렸다가, 그 사이 또렷한 소리가 났으면 내지 않는다(창을 여는 단추 = 창 여는 소리 하나)
local UiSound = {}
UiSound.sfx = nil :: ((string) -> any)?

local waiting = nil

function UiSound.play(key: string)
	waiting = nil
	if UiSound.sfx then
		UiSound.sfx(key)
	end
end

function UiSound.tap()
	if not UiSound.sfx or waiting then
		return
	end
	local me = {}
	waiting = me
	task.defer(function()
		if waiting == me then
			waiting = nil
			if UiSound.sfx then
				UiSound.sfx("ui_click")
			end
		end
	end)
end

-- 물건을 다룬 일(서버의 답 ItemDone — bagLink.luau)마다의 소리. 여기 없는 일은 조용하다
UiSound.DONE = {
	equip = "ui_equip", unequip = "ui_unequip", gemOn = "ui_equip", gemOff = "ui_unequip",
	buy = "ui_buy", buyback = "ui_buy", coinBuy = "ui_buy", coinMake = "ui_buy", sell = "ui_sell", sellMany = "ui_sell",
	dismantle = "ui_salvage", dismantleMany = "ui_salvage", dismantleGoods = "ui_salvage",
	restore = "ui_enh_ok", inherit = "ui_enh_ok", starTicket = "ui_enh_star", craft = "ui_enh_ok",
}
-- 강화의 결과(대장장이 창의 연출이 결과를 보이는 순간) → 소리. star = 그 뒤의 별 수(★17부터는 큰 성공 — 숫자는 제가 정한 것)
UiSound.BIG_STAR = 17
function UiSound.forge(result: string?, star: any): string?
	if result == "ok" then
		return if typeof(star) == "number" and star >= UiSound.BIG_STAR then "ui_enh_star" else "ui_enh_ok"
	elseif result == "fail" then
		return "ui_enh_fail"
	elseif result == "drop" then
		return "ui_enh_drop"
	elseif result == "boom" then
		return "ui_enh_boom"
	end
	return nil
end

return UiSound
