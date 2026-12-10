extends Node
## 2026-12-10 FPS: çoklu klon (Tajū Kage Bunshin) kare başı maliyeti — kurulum mu, model mi, mantık mı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _fps(sec: float) -> float:
	var t0 = Time.get_ticks_usec()
	var n = 0
	while Time.get_ticks_usec() - t0 < int(sec * 1e6):
		await get_tree().process_frame
		n += 1
	return n / ((Time.get_ticks_usec() - t0) / 1e6)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 93, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Game.set_meta("arena", true)
	var pl = main.player
	pl.max_chakra = 9999999.0
	pl.chakra = pl.max_chakra
	var at = Missions.open_ground(pl.global_position + Vector3(900.0, 0, 1400.0), 80.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await _w(12.0)
	print("CF taban %.0f" % await _fps(3.0))
	var cl := []
	var t0 = Time.get_ticks_usec()
	for k in 8:
		var d = ShadowClone.new()
		d.team = "player"
		d.look = pl.model.look.duplicate()
		get_tree().current_scene.add_child(d)
		d.global_position = at + Vector3(cos(k * 0.8), 0, sin(k * 0.8)) * 3.0
		cl.append(d)
	print("CF kurulum 8 klon %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _w(1.0)
	print("CF 8 klon %.0f" % await _fps(3.0))
	for d in cl:
		d.model.process_mode = Node.PROCESS_MODE_DISABLED
	print("CF model kapali %.0f" % await _fps(3.0))
	for d in cl:
		d.model.process_mode = Node.PROCESS_MODE_INHERIT
		d.process_mode = Node.PROCESS_MODE_DISABLED
	print("CF klon mantigi kapali %.0f" % await _fps(3.0))
	for d in cl:
		d.process_mode = Node.PROCESS_MODE_INHERIT
		d.visible = false
	print("CF gorunmez %.0f" % await _fps(3.0))
	for d in cl:
		d.visible = true
		var ov = d.model.get("overlay")
		if ov:
			ov.process_mode = Node.PROCESS_MODE_DISABLED
	print("CF overlay kapali %.0f" % await _fps(3.0))
	var nd := 0
	for d in cl:
		nd += d.model.find_children("*", "", true, false).size()
	print("CF klon basi dugum %d" % (nd / 8))
	get_tree().quit()
