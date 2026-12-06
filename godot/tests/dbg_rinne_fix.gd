extends Node
## 2026-12-06 zort.png: (1) Tengai Shinsei düşerken oyun 5 sn duraklatılır → sonunda sahnede kaya kalıyor mu (TGK satırı);
## (2) Rinbo: Hengoku gölgeleri kullanıcının kopyası mı (görüntü _tmp/hgk_*.png)
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.8, 0.3, 0.12), "top": Color(0.9, 0.9, 0.92), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 700.0, float(v["y"]))) + Vector3(0, 1, 0))
	await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	Game.profile["look"]["eye_r"] = {"kind": 6, "lvl": 3, "id": "goz_rinnegan", "origin": "uyanis"}
	Game.profile["look"]["eye_l"] = {"kind": 6, "lvl": 3, "id": "goz_rinnegan", "origin": "uyanis"}
	var pj = PathJutsu.get_pinst()
	var e = Enemy.new()
	e.setup(Enemy.archetype("rogue", 0))
	get_tree().current_scene.add_child(e)
	e.max_hp = 99999.0
	e.hp = 99999.0
	e.global_position = pl.global_position + pl.face_dir() * 4.0
	e.home = e.global_position
	e.blind_t = 30.0
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.far = 3000.0
	cam.current = true
	var fd: Vector3 = pl.face_dir()
	var side := fd.cross(Vector3.UP)
	cam.global_position = pl.global_position - fd * 3.5 + side * 2.5 + Vector3.UP * 2.2
	cam.look_at(pl.global_position + fd * 2.0 + Vector3.UP * 1.0)
	# Hengoku
	pj.p_rinbo_hengoku(pl, e)
	for i in 3:
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/hgk_%d.png" % i)
	await get_tree().create_timer(4.0).timeout
	# Tengai: atan DÜŞMAN, kaya düşerken ölüp silinir
	var e2 = Enemy.new()
	e2.setup(Enemy.archetype("rogue", 0))
	get_tree().current_scene.add_child(e2)
	e2.global_position = pl.global_position - pl.face_dir() * 30.0
	e2.set_physics_process(false)
	pj.p_tengai_shinsei(e2, pl)
	await get_tree().create_timer(2.5).timeout
	var r0 := 0
	for n in get_tree().get_nodes_in_group("tengai_fx"):
		if is_instance_valid(n) and n is Node3D and n.get_child_count() >= 15:
			r0 += 1
	print("TGK silmeden önce göktaşı=%d" % r0)
	e2.queue_free()
	await get_tree().create_timer(16.0).timeout
	var roots := 0
	for n in get_tree().get_nodes_in_group("tengai_fx"):
		if is_instance_valid(n) and n is Node3D and n.get_child_count() >= 15:
			roots += 1
	print("TGK kalan göktaşı=%d" % roots)
	get_tree().quit()
