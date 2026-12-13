-- 보스 기믹 화면(client/lune/*View.luau — 수레 · 시계 · 서리 · 머리 · 용암 · 뿌리 · 모래 · 봉인 · 도둑 · 쌍둥이 · 고래 · 날개)이 같이 쓰는 작은 셈 — 한 곳
--  (2026-12-13 S744 · 사용자 "코드도 여러군데 계속 중복수정하지않게 최적화를진행해"). 전에는 파일마다 같은 몇 줄이 따로 있었다:
--  번호로 보스 찾기(mobOf — 열 곳) · 자리(posOf — 아홉 곳) · 키(hOf — 열한 곳) · 첫 보스(bossOf · whoOf — 네 곳).
local BossViewKit = {}

-- 보스 막대(bossView)의 목록에서 그 번호의 몬스터
function BossViewKit.mobOf(bv, id)
	for _, b in bv.list do
		if b.m.id == id then
			return b.m
		end
	end
	return nil
end

-- 몬스터의 발 자리(x, 바닥 y)
function BossViewKit.posOf(m): (number, number)
	return m.x or 0, (m.info and m.info.y) or 0
end

-- 몬스터 그림의 키(설계의 body[2]) — 없으면 tall(보스마다 다른 기본 키)
function BossViewKit.hOf(m, tall: number?): number
	local S = m and m.def and m.def.story
	return (S and S.body and S.body[2]) or tall or 70
end

-- 보스 막대의 첫 보스 · 그 그림의 이름
function BossViewKit.bossOf(bv)
	local b = bv.list[1]
	return b and b.m
end
function BossViewKit.whoOf(bv): string?
	local m = BossViewKit.bossOf(bv)
	return m and m.sprite and m.sprite.who or nil
end

return BossViewKit
