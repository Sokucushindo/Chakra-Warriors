extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": (OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"), "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == (OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"):
			door = it
	pl.global_position = door["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	await Interiors.inst.enter(door)
	await _w(4.0)
	var IN = Interiors.inst
	var best = null
	for n in IN.npcs:
		if is_instance_valid(n) and (best == null or n.global_position.y > best.global_position.y + 0.5 or (absf(n.global_position.y - best.global_position.y) < 0.5 and String(n.get("display_override")).find("Kazekage") >= 0)):
			best = n
	var kp: Vector3 = best.global_position
	print("SO kage=", best.get("display_override"), " y=", kp.y)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var fwd: Vector3 = IN.L(0, 0, 10.0) - IN.L(0, 0, 17.5)   # makam koltuğundan oda merkezine (yerel d ekseni)
	var side: Vector3 = (IN.L(1, 0, 10.0) - IN.L(0, 0, 10.0)).normalized()
	var c: Vector3 = kp + fwd + Vector3(0, 1.0, 0)
	var back: Vector3 = kp - fwd.normalized() * 2.0 + Vector3(0, 0.6, 0)
	var shots = [["on", c + fwd.normalized() * 3.0, back], ["sol", c, c - side * 9.0 - fwd.normalized() * 3.0 + Vector3(0, -0.6, 0)], ["sag", c, c + side * 9.0 - fwd.normalized() * 3.0 + Vector3(0, -0.6, 0)]]
	for s in shots:
		cam.global_position = s[1]
		cam.look_at(s[2])
		cam.make_current()
		await _w(0.6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../_tmp/so_%s_%s.png" % [OS.get_environment("VID"), s[0]])
	get_tree().quit()
