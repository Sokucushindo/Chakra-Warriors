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
	e.queue_free()
	var pj = LazyFx.g("PathJutsu").get_pinst()
	pj.call("p_barion_modo", pl, null)
	await _w(2.0)
	var sk = pl.model.skel
	var hi = sk.find_bone("Head")
	var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(hi)
	print("BH head_bone y=%.3f basis_y=%s scale=%s" % [hg.origin.y - pl.global_position.y, str(hg.basis.y.normalized()), str(hg.basis.get_scale())])
	var top := -99.0
	for n in pl.model.find_children("*", "MeshInstance3D", true, false):
		if n.get_parent() is BoneAttachment3D:
			continue
		var ab: AABB = n.global_transform * n.get_aabb()
		top = maxf(top, ab.end.y)
	print("BH model_top=%.3f" % (top - pl.global_position.y))
	for ba in sk.get_children():
		if ba is BoneAttachment3D and ba.bone_name == "Head":
			for m in ba.get_children():
				if m is MeshInstance3D:
					var ab2: AABB = m.global_transform * m.get_aabb()
					print("BH petal lo=%.3f hi=%.3f x=%.3f" % [ab2.position.y - pl.global_position.y, ab2.end.y - pl.global_position.y, ab2.get_center().x - pl.global_position.x])
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	for k in 2:
		var fd := Vector3(sin(pl.facing), 0, cos(pl.facing))
		var side := fd.cross(Vector3.UP)
		var hp2: Vector3 = (sk.global_transform * sk.get_bone_global_pose(hi)).origin + Vector3.UP * 0.25
		cam.global_position = hp2 + (fd * 1.3 if k == 0 else side * 1.3) + Vector3.UP * 0.1
		cam.look_at(hp2, Vector3.UP)
		cam.current = true
		await _w(0.2)
		await _shot("bh_%d" % k)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
