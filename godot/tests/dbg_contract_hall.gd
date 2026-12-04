extends Node
## Konoha Sözleşme Ustası salonu nerede: konum + yakın / havadan görüntü (CH satırları, _tmp/ch/*.png)
var main: Node


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/ch"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/ch/%s.png" % n))


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for w in 40:
		await get_tree().create_timer(0.5).timeout
		if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
			break
	Hud.close_dialog()
	Interiors.inst.exit()
	await get_tree().create_timer(3.0).timeout
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	var it: Dictionary = {}
	for x in Interact.items:
		if String(x.get("room", "")) == "contract_hall" and String(x.get("vid", "")) == "konoha":
			it = x
	var pl = Game.player
	var p: Vector3 = it["pos"]
	pl.respawn(p + Vector3(0, 1, 14))
	await get_tree().create_timer(4.0).timeout
	p = it["pos"]   # açık zemine taşınmış olabilir
	var v = Game.village("konoha")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var home = HomeLife.door_pos()
	var d = p - c
	print("CH salon=%s | merkezden doğu %.0f m, kuzey %.0f m (uzaklık %.0f) | evden %.0f m" % [p, d.x, -d.z, Vector2(d.x, d.z).length(), Vector2(p.x - home.x, p.z - home.z).length()])
	pl.respawn(p + Vector3(3, 1, -9))
	await get_tree().create_timer(3.0).timeout
	pl.look_at(Vector3(p.x, pl.global_position.y, p.z + 5.0), Vector3.UP)
	pl.rotate_y(PI)
	var lm = Interact.landmarks(p, 60.0)
	print("CH haritada=%s" % str(lm.map(func(e): return e["name"])))
	await get_tree().create_timer(2.0).timeout
	await _shot("yakin")
	var cam = Camera3D.new()
	cam.far = 4000.0
	get_tree().current_scene.add_child(cam)
	cam.global_position = p + Vector3(40, 60, 60)
	cam.look_at(p, Vector3.UP)
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await _shot("havadan")
	cam.global_position = c + Vector3(0, 700, 1)
	cam.look_at(c, Vector3.UP)
	await get_tree().create_timer(3.0).timeout
	var vp = cam.unproject_position(p)
	print("CH harita_pikseli=%s" % vp)
	await _shot("koy_ust")
	get_tree().quit()
