extends Node
## On Kuyruk (ve BID ile başka canavar) chakra modları: her kademe önden / arkadan / yandan + koşarken yandan (pelerin, kuyruk)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/jm_%s.jpg" % n, 0.85)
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
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		Game.profile["mastery"][k] = 230.0   # Güç ~180: tüm kademeler açılsın
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var p0: Vector3 = pl.global_position
	cam.global_position = p0 + pl.face_dir() * 2.3 + Vector3.UP * 1.2
	cam.look_at(p0 + Vector3.UP * 1.0, Vector3.UP)
	cam.current = true
	await _shot("t0_kiyafet")
	for t in [1, 2, 3]:
		pl.max_chakra = 900.0
		pl.chakra = 900.0
		pl.hp = pl.max_hp
		M.select(["", "biju_chakra", "biju_link", "biju_baryon"][t])
		M.tap()
		await _w(2.0)
		print("JM tier=%d on=%d style=%s" % [t, BM.tier, M.player_style()])
		var p: Vector3 = pl.global_position
		var f: Vector3 = pl.face_dir()
		var views := [f, -f, f.cross(Vector3.UP).normalized()]
		for v in 3:
			cam.global_position = p + views[v] * 2.3 + Vector3.UP * 1.2
			cam.look_at(p + Vector3.UP * 1.0, Vector3.UP)
			cam.current = true
			await _shot("t%d_%d" % [t, v])
		Input.action_press("forward")
		await _w(0.8)
		p = pl.global_position
		cam.global_position = p + pl.face_dir().cross(Vector3.UP).normalized() * 4.0 + Vector3.UP * 1.3
		cam.look_at(p + Vector3.UP * 1.0, Vector3.UP)
		await _shot("t%d_kosu" % t)
		Input.action_release("forward")
		await _w(0.5)
	BM.stop()
	await _w(1.5)
	var p1: Vector3 = pl.global_position
	cam.global_position = p1 + pl.face_dir() * 2.3 + Vector3.UP * 1.2
	cam.look_at(p1 + Vector3.UP * 1.0, Vector3.UP)
	await _shot("t9_geri")
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
