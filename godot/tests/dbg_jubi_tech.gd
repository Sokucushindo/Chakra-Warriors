extends Node
## On Kuyruk (ve BID ile başka canavar) chakra modları: her kademe önden / arkadan / yandan + koşarken yandan (pelerin, kuyruk)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/jt_%s.jpg" % n, 0.85)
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
	var bid := OS.get_environment("BID") if OS.get_environment("BID") != "" else "jubi"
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
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 100.0
	var M = LazyFx.g("Modes")
	var BM = LazyFx.g("BijuModes")
	Hud.show_game_hud(false)
	pl.max_chakra = 900.0
	pl.chakra = 900.0
	M.select("biju_chakra")
	M.tap()
	await _w(1.5)
	var pc = pl.combat
	print("JC style=%s" % M.player_style())
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + pl.face_dir() * 5.0)
	e.max_hp = 9999.0
	e.hp = 9999.0
	e.set_physics_process(false)
	e.global_position = pl.global_position + pl.face_dir() * 5.0
	await _w(0.5)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var p: Vector3 = pl.global_position
	var f: Vector3 = pl.face_dir()
	cam.global_position = p + f * 2.5 + f.cross(Vector3.UP).normalized() * 7.0 + Vector3.UP * 4.0
	cam.look_at(p + f * 3.0 + Vector3.UP * 0.6, Vector3.UP)
	cam.current = true
	var e2: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + pl.face_dir() * 7.0)
	e2.set_physics_process(false)
	e2.global_position = pl.global_position + pl.face_dir() * 7.0 + pl.face_dir().cross(Vector3.UP) * 3.0
	await _w(0.3)
	var BA = LazyFx.g("BijuuArts")
	var c0: float = e.chakra
	BA.use(pl, "jubi", "shinju_ne", {"s": 1.0, "dmg": 40.0})
	await _w(0.5)
	await _shot("root_a")
	await _w(1.2)
	await _shot("root_b")
	print("JT root bind=%s chakra %.0f -> %.0f" % [e.has_status("bind"), c0, e.chakra])
	await _w(2.5)
	var h0: float = e.hp
	BA.use(pl, "jubi", "jubi_gowan", {"s": 1.0, "dmg": 40.0, "aim": e.global_position})
	await _w(0.35)
	await _shot("arm_a")
	await _w(0.3)
	await _shot("arm_b")
	print("JT arm dmg=%.0f" % (h0 - e.hp))
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
