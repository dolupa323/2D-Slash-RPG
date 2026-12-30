-- 이름에 쓸 수 있는 글자의 갈래(2026-12-07 S666 사용자 "영어,일본어도 닉네임 지을수있게해주자").
--  한글(완성된 글자 가~힣) · 영문(A~Z a~z) · 숫자(0~9) · 일본어:
--   히라가나(ぁ~ゖ) · 가타카나(ァ~ヺ) · 길게 늘이는 「ー」 · 한자 되풀이 「々」 · 한자(게임 글꼴의 덧붙인 글자판에 있는 것만 — 글꼴에 없는 한자는 이름표에 그릴 수 없다).
--  일본어의 「・」(가운뎃점) · 「゛゜」(낱자로 떨어진 탁점) · 「ゝゞヽヾ」(되풀이 부호) · 반각 가타카나(ｱ) · 전각 영숫자(Ａ)는 안 된다(제가 정한 것 — 한글의 기호 · 낱자와 같게).
--  폭: 한글 · 일본어 한 글자 = 2칸, 영문 · 숫자 = 1칸(가나 · 한자도 도트 글꼴에서 한글과 폭이 같다 — 본문 12점 · 작은 글씨 10점).
--  sim/account.luau(이름의 꼴) · ui/format.luau(이름표에 그대로 적어도 되는 이름인가)가 같이 쓴다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KIT = require(ReplicatedStorage.shared.lune.data["kit.generated"])

local NameChars = {}

local KANJI: { [number]: boolean } = {}
do
	local more = KIT.font and KIT.font.more
	local list = more and more.small and more.small.chars or {}
	for _, ch in list do
		local code = utf8.codepoint(ch)
		if code >= 0x4E00 and code <= 0x9FFF then
			KANJI[code] = true
		end
	end
	-- 번체 중국어의 상용한자(2026-12-30 S918 — 대만 · 싱가포르 사람이 제 글자로 이름을 짓게): 글자판 font.hant에 있는 한자
	local hant = KIT.font and KIT.font.hant
	for _, code in utf8.codes(hant and hant.chars or "") do
		if code >= 0x4E00 and code <= 0x9FFF then
			KANJI[code] = true
		end
	end
end

-- 글자 하나의 갈래: "ko" · "ja" · "en" · "digit" · nil(쓸 수 없는 글자)
function NameChars.kind(code: number): string?
	if code >= 0xAC00 and code <= 0xD7A3 then
		return "ko"
	elseif (code >= 65 and code <= 90) or (code >= 97 and code <= 122) then
		return "en"
	elseif code >= 48 and code <= 57 then
		return "digit"
	elseif (code >= 0x3041 and code <= 0x3096) or (code >= 0x30A1 and code <= 0x30FA) or code == 0x30FC or code == 0x3005 or KANJI[code] then
		return "ja"
	end
	return nil
end

-- 일본어로 치는 글자인가(가나 · 「ー」 · 「々」 · 글꼴에 있는 한자)
function NameChars.isJa(code: number): boolean
	return NameChars.kind(code) == "ja"
end

return NameChars
