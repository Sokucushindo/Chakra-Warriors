extends Node
## Görüntü yükseltme: kapalı / FSR 1.0 / FSR 2.2 ayarı görüntü alanına uygulanıyor mu, görüntü + FPS
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(5.0)
	Hud.close_dialog()
	var cfgs := [["yerel", 1.0, 0], ["bilinear67", 0.67, 0], ["fsr1_67", 0.67, 1], ["fsr2_67", 0.67, 2]]
	for c in cfgs:
		Game.settings["res_scale"] = c[1]
		Game.settings["upscale"] = c[2]
		Game.apply_settings()
		await _w(2.5)
		var vp := get_viewport()
		var acc := 0.0
		for q in 20:
			await _w(0.1)
			acc += Engine.get_frames_per_second()
		print("FSR %s mod=%d olcek=%.2f msaa=%d fps=%.0f" % [c[0], vp.scaling_3d_mode, vp.scaling_3d_scale, vp.msaa_3d, acc / 20.0])
		await main.shot("fsr_%s" % c[0])
	get_tree().quit()
