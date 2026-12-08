extends Node
## Modlar görüntüde üst üste binmesin (2026-12-08): A modu açılır, sonra B açılır (Modes.tap) → A'nın görünüşü kalktı mı.
## Çiftler PAIRS env ("a>b,c>d"). MS satırı: A açıkken düğüm, B açılınca düğüm, B'nin tek başına düğümü, A buff açık mı.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/ms_%s.jpg" % n, 0.85)
func _count(pl) -> int:
	var n: int = pl.get_child_count() + pl.model.get_child_count()
	if pl.model.skel:
		n += pl.model.skel.get_child_count()
	return n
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
	TailedBeasts.make_jinchuriki(OS.get_environment("JIN") if OS.get_environment("JIN") != "" else "gyuki", true)
	await _w(0.5)
	Cheats.full_bond()
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		Game.profile["mastery"][k] = 230.0
	var M = LazyFx.g("Modes")
	for j in M.MODE_JUTSU:
		if not j in Game.profile["learned"]:
			Game.profile["learned"].append(j)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var pairs := OS.get_environment("PAIRS") if OS.get_environment("PAIRS") != "" else "sennin_modo>biju_chakra,biju_link>tenseigan_chakura_modo,raiton_chakura_modo>cho_modo"
	for pr in pairs.split(","):
		var ab = pr.split(">")
		pl.hp = pl.max_hp
		pl.max_chakra = 900.0
		pl.chakra = 900.0
		var base := _count(pl)
		M.select(ab[0])
		M.tap()
		await _w(3.0)
		var na := _count(pl)
		var p: Vector3 = pl.global_position
		cam.global_position = p + pl.face_dir() * 2.5 + Vector3.UP * 1.2
		cam.look_at(p + Vector3.UP * 1.0, Vector3.UP)
		cam.current = true
		await _shot(ab[0])
		M.select(ab[1])
		M.tap()
		await _w(3.5)
		var nb := _count(pl)
		await _shot(ab[0] + "_sonra_" + ab[1])
		print("MS %s -> %s: taban=%d A=%d A+B=%d  A_acik=%s B_acik=%s  kilit_B='%s'" % [ab[0], ab[1], base, na, nb, str(M.is_on(ab[0])), str(M.is_on(ab[1])), M.lock_reason(ab[1])])
		for id in M.all_ids():
			if M.is_on(id):
				M._close(M._kur(id))
		Buffs.clear_modes()
		M._reopen.clear()
		await _w(2.5)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
