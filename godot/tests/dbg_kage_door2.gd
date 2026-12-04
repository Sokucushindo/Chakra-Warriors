extends Node
## Kage kulesi içi: makam kapısı (Kiri "iki çizgi", bunudala.png) + makamdaki ANBU'lar köye özgü mü. VID=köy
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(cam: Camera3D, p: Vector3, t: Vector3, nm: String) -> void:
	cam.global_position = p
	cam.look_at(t)
	await _w(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/kd_%s.png" % nm)
func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "kiri"
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": vid, "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var dr: Dictionary = LazyFx.g("KageSummit").host_door(vid)
	main.player.respawn(dr["pos"])
	await _w(1.5)
	Interiors.inst.enter(dr)
	await _w(6.0)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	var gs = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is Villager and String(n.display).contains("Muhaf"))
	for g in gs:
		print("KD %s %s set=%s mask=%s" % [g.display, g.global_position, String(g.model.look.get("set_id", "")), String(g.model.look.get("face_style", ""))])
	var sis = gs.filter(func(n): return String(n.display).contains("Sis") or String(n.display).contains("Kum") or String(n.display).contains("Kaya") or String(n.display).contains("Şimşek"))
	if sis.size() >= 2:
		var a: Vector3 = (sis[0].global_position + sis[1].global_position) * 0.5
		var k := 0
		for o in [Vector3(0, 5, -3), Vector3(0, 5, 3), Vector3(3, 4, 0), Vector3(-3, 4, 0), Vector3(1, 2, -3), Vector3(1, 2, 3)]:
			for tz in [-2.0, 2.0]:
				await _shot(cam, a + o, a + Vector3(0, 0.5, tz), "v%d" % k)
				k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
