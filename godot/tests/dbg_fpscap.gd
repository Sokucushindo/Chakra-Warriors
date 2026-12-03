extends Node
## FPS sınırı: oyunda ayar (60), duraklatmada 30, odak dışı 10 (FPSCAP_REAL=1 ile koş)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _ready() -> void:
	await get_tree().process_frame
	print("FC menu max_fps=%d" % Engine.max_fps)
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Game._focused = true
	await _w(2.0)
	print("FC oyun max_fps=%d ayar=%s fps=%d" % [Engine.max_fps, str(Game.settings.get("max_fps")), Engine.get_frames_per_second()])
	main._toggle_panel(func(): Menus.ninja_menu(main, Menus.last_tab()))
	await _w(2.0)
	print("FC duraklat max_fps=%d fps=%d" % [Engine.max_fps, Engine.get_frames_per_second()])
	main.resume()
	Game._focused = false
	await _w(2.0)
	print("FC arkaplan max_fps=%d fps=%d" % [Engine.max_fps, Engine.get_frames_per_second()])
	Game._focused = true
	await _w(1.0)
	print("FC geri max_fps=%d" % Engine.max_fps)
	get_tree().quit()
