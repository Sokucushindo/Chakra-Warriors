extends Node
## Alın bandı kafada değilken saç sıkışmamalı: alında / belde / bantsız aynı saç (2026-12-02 kullanıcı)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var base: Vector3 = main.player.global_position + Vector3(0, 0, 8)
	var hs := String(OS.get_environment("HAIR")) if OS.get_environment("HAIR") != "" else "naruto"
	var ms := []
	for i in 3:
		var m = CharacterModel.new()
		main.add_child(m)
		var lk := {"gender": "m", "hair_style": hs, "hair": Color(0.95, 0.75, 0.2), "village": "konoha", "set_id": "set_shinobi", "band": Color(0.15, 0.22, 0.55), "band_style": "head", "band_wear": ["alin", "bel", "alin"][i]}
		if i == 2:
			lk["band"] = null
			lk["band_style"] = "none"
		m.setup(lk)
		m.global_position = base + Vector3(-1.0 + i * 1.0, 0, 0)
		ms.append(m)
		print("BH %d banded=%s wear=%s" % [i, CharacterModel.band_on_head(m.look), lk["band_wear"]])
	await _w(6.0)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 30
	cam.global_position = base + Vector3(0, 1.6, -3.4)
	cam.look_at(base + Vector3(0, 1.45, 0))
	await _w(1.0)
	await main.shot("bh_kafalar")
	get_tree().quit()
