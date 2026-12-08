extends Node
## Gizli birlik karargâhı nöbetçileri: SecretUnits.look(vid, i) — iki nöbetçi (0, 1) + komutan (2) aynı takımda mı (görüntü + set adları)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	var at0 = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 80.0)
	at0.y = Game.ground_height(at0.x, at0.z) + 0.3
	pl.respawn(at0 + Vector3(0, 0, 30))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 40
	var vids = OS.get_environment("VIDS").split(",", false) if OS.get_environment("VIDS") != "" else PackedStringArray(["oto", "konoha"])
	for vid in vids:
		for rep in 2:   # iki kez kur: rastgelelik var mı
			var nodes = []
			var line = "AG %s #%d:" % [vid, rep]
			for i in 3:
				var lk: Dictionary = SecretUnits.look(vid, i)
				line += "  [%d set=%s maske=%s]" % [i, lk.get("set_id"), lk.get("face_style")]
				var m = CharacterModel.new()
				get_tree().current_scene.add_child(m)
				m.setup(lk)
				var q = at0 + Vector3((i - 1) * 1.6, 0, 0)
				q.y = Game.ground_height(q.x, q.z)
				m.global_position = q
				m.rotation.y = 0.0
				nodes.append(m)
			print(line)
			await _w(1.2)
			var c0 = at0 + Vector3(0, 1.0, 0)
			cam.global_position = c0 + Vector3(0, 0.5, -5.2)
			cam.look_at(c0)
			await _w(0.3)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/anbu_%s_%d.png" % [vid, rep])
			for n in nodes:
				n.queue_free()
			await _w(0.3)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
