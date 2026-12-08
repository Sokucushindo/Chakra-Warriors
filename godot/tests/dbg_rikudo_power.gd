extends Node
## Rikudō güçlendirme (2026-12-08): uçuş (havada Space), düşmanlık algısı (marked), toplar sırtta modelle döner, Altı Yol teknik kilidi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/rp_%s.jpg" % n, 0.85)
func _key(act: String) -> void:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.05)
	var ev2 := InputEventAction.new()
	ev2.action = act
	ev2.pressed = false
	Input.parse_input_event(ev2)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 400)
	cs.shape = bx
	fl.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	fl.add_child(mi)
	get_tree().current_scene.add_child(fl)
	fl.global_position = pl.global_position + Vector3(0, 400, 0)
	pl.respawn(fl.global_position + Vector3(0, 1.5, 0))
	await _w(1.0)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(30, 0.5, 0)
	print("RP kilit_once gudodama: %s" % str(Buffs.has("rikudo_sennin")))
	var pj = LazyFx.g("PathJutsu").get_pinst()
	pj.call("p_rikudo_sennin_modo", pl, null)
	await _w(3.0)
	print("RP buff=%s kalan=%.0f marked=%s" % [str(Buffs.has("rikudo_sennin")), float(Buffs.active["rikudo_sennin"]["t"]) if Buffs.has("rikudo_sennin") else -1.0, str(e.has_status("marked")) if e.has_method("has_status") else "?"])
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	for yaw in [0.0, 90.0, 180.0]:
		pl.facing = deg_to_rad(yaw)
		pl.model.rotation.y = pl.facing
		await _w(0.4)
		var p: Vector3 = pl.global_position
		var fd := Vector3(sin(pl.facing), 0, cos(pl.facing))
		cam.global_position = p - fd * 3.0 + fd.cross(Vector3.UP) * 1.2 + Vector3.UP * 1.6
		cam.look_at(p + Vector3.UP * 1.2, Vector3.UP)
		cam.current = true
		await _shot("arka_%d" % int(yaw))
	await _key("jump")
	await _w(0.25)
	await _key("jump")
	await _w(0.3)
	print("RP ucus=%s" % pl.flight_source())
	Input.action_press("jump")
	await _w(1.5)
	Input.action_release("jump")
	print("RP yukseklik=%.1f m ucus=%s" % [pl.global_position.y - fl.global_position.y, pl.flight_source()])
	var p2: Vector3 = pl.global_position
	cam.global_position = p2 + Vector3(4, 0.5, 4)
	cam.look_at(p2 + Vector3.UP, Vector3.UP)
	await _shot("ucus")
	Buffs.remove("rikudo_sennin")
	await _w(2.5)
	print("RP mod_kapandi ucus=%s" % pl.flight_source())
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
