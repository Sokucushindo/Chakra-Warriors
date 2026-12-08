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
	var bid := OS.get_environment("BEAST") if OS.get_environment("BEAST") != "" else "kurama"
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 100.0
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 24.0
	for t in [0, 1, 2]:
		if t > 0:
			LazyFx.g("BijuModes").start(t)
			await _w(6.0)
			print("YZ eye=%s" % str(pl.model.get_meta("beast_eye", "-")))
		pl.facing = 0.0
		pl.model.rotation.y = 0.0
		await _w(0.3)
		print("YZ t=%d pl=%s fl=%s mind=%s" % [t, str(pl.global_position), str(fl.global_position), str(TailedBeasts.mind)])
		var fd := Vector3(sin(pl.facing), 0, cos(pl.facing))
		var side := fd.cross(Vector3.UP)
		for k in 2:
			var dir := -fd if k == 0 else (-fd * 0.6 + side * 0.8).normalized()
			cam.global_position = pl.global_position + Vector3.UP * 1.5 + dir * 2.8
			cam.look_at(pl.global_position + Vector3.UP * 1.45, Vector3.UP)
			cam.current = true
			await _w(0.15)
			await _shot("yz_%s_%d_%d" % [bid, t, k])
		if t > 0:
			LazyFx.g("BijuModes").stop()
			await _w(1.0)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
