-- 자동 생성 파일 — 직접 고치지 말 것(dino-workshop/tools/export_lune_game.mjs).
-- 포탈: 사냥터의 끝에서 끝으로 가는 간이 포탈의 그림 + beam = 다른 맵 · 건물로 가는 문의 그림(솟아오르는 빛 · foot = 그림 위에서 땅 줄까지). img = 그림(가로로 frames장) · w · h = 한 장 · fps = 초당 장 수 · near = 이만큼(도트) 안에 서면 문 위에 「↑ 어디로」를 적는다.
return {
	img = "portal.png",
	w = 22,
	h = 34,
	frames = 8,
	fps = 10,
	near = { x = 30, y = 40 },
	beam = { img = "portal_beam.png", w = 30, h = 48, foot = 44, frames = 20, fps = 12 },
}
