extends Node
## Büyük jutsu hazırlığındaki kamera yaklaşması geri dönüyor mu: art arda 8 büyük jutsu (üst üste + yarıda kesilen) sonrası
## oyuncunun mesafe ayarı (cam_dist) ve ekrandaki gerçek mesafe (cam_cur_dist) başlangıçtakiyle aynı olmalı. "CC" satırları
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var pl = main.player
	var big := ""
	for id in Data.jutsu:
		var j: Dictionary = Data.jutsu[id]
		if String(j.get("canon_rank", "")) in ["A", "S"] and (j.get("seals", []) as Array).size() >= 3 and not j.has("virtual"):
			big = id
			break
	await _w(1.0)
	print("CC jutsu %s | basta ayar %.2f ekran %.2f" % [big, pl.cam_dist, pl.cam_cur_dist])
	var d0: float = pl.cam_dist
	var c0: float = pl.cam_cur_dist
	var lo := 99.0
	for k in 8:
		var a = CastAnim.play(pl, big)
		await _w([0.25, 0.6, 0.1, 0.9, 0.3, 0.05, 0.7, 0.4][k])   # çoğu yarıda: yenisi eskisini keser
		lo = minf(lo, pl.cam_cur_dist)
		if k % 3 == 2 and is_instance_valid(a):
			a.queue_free()   # düzgün bitmeden silinen (kesinti) durumu
	await _w(2.5)
	print("CC en yakin %.2f | sonda ayar %.2f ekran %.2f | %s" % [lo, pl.cam_dist, pl.cam_cur_dist, "GERI DONDU" if absf(pl.cam_dist - d0) < 0.01 and absf(pl.cam_cur_dist - c0) < 0.15 else "ICERIDE KALDI"])
	get_tree().quit()
