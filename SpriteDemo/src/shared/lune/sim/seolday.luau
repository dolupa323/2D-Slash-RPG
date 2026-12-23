-- 설 연휴의 선물(2월 6일 ~ 9일 — 2026-12-23 S846 「설날 대축제」 · 공방 design/seol.js SEOL.day): 날마다 선물 하나 — 셈은 크리스마스와 같다(sim/giftDays.luau).
--  기록 = 계정의 겨울 기록 acct.wn의 sld · 서버 = 「Folk」 요청의 "day" · "dayTake"(modules/folkGame.luau) · 창 = client ui/seolWindow.luau
return require(script.Parent.giftDays).make(require(script.Parent.Parent.data["seol.generated"]).day, "sld")
