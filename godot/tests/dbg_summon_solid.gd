extends Node
## Büyük çağrı katı mı (dünya katmanında gövdeye ışın çarpıyor mu, oyuncu içinden yürüyebiliyor mu) + yılan ısırırken baş hedefe iniyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 500)))
	await _w(2.0)
	pl.max_hp = 1e9
	pl.hp = 1e9
	var a = Enemy.archetype("rogue", 0)
	a["level"] = 58
	var e = Enemy.new()
	e.setup(a)
	e.set_meta("contract", "yılan")
	e.set_meta("contract_tier", 2)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(0, 0, -30)
	e.set_physics_process(false)
	Contracts.summon(e, {"id": "kuchiyose"})
	await _w(1.5)
	var sn = null
	for s in get_tree().get_nodes_in_group("summons"):
		if s.owner_f == e:
			sn = s
	if sn == null:
		print("SOLID çağrı yok"); get_tree().quit(); return
	print("SOLID katı gövde sayısı=", sn._solids.size(), " boy=", snappedf(sn.height, 0.1))
	var space = pl.get_world_3d().direct_space_state
	var hitn := 0
	var tot := 0
	for ang in [0.0, 1.2, 2.4, 3.6, 4.8]:
		var from: Vector3 = sn.global_position + Vector3(cos(ang), 0, sin(ang)) * 25.0 + Vector3.UP * 1.5
		from.y = Game.ground_height(from.x, from.z) + 1.5
		var to: Vector3 = sn.global_position + Vector3.UP * 1.5
		var q = PhysicsRayQueryParameters3D.create(from, to, 1)
		var r = space.intersect_ray(q)
		tot += 1
		if not r.is_empty() and r["collider"] is AnimatableBody3D and r["collider"].get_parent() == sn:
			hitn += 1
	print("SOLID ışın gövdeye çarptı ", hitn, "/", tot)
	# oyuncu yılana doğru yürür: içinden geçemez
	var start: Vector3 = sn.global_position + Vector3(0, 0, 18)
	start.y = Game.ground_height(start.x, start.z) + 0.2
	pl.respawn(start)
	await _w(0.5)
	var d0 = pl.global_position.distance_to(sn.global_position)
	for i in 120:
		var dirv: Vector3 = (sn.global_position - pl.global_position)
		dirv.y = 0
		pl.velocity = Vector3(dirv.normalized().x * 9.0, pl.velocity.y - 0.5, dirv.normalized().z * 9.0)
		pl.move_and_slide()
		await get_tree().physics_frame
	print("SOLID yürüyüş: başta ", snappedf(d0, 0.1), " m, sonda ", snappedf(pl.global_position.distance_to(sn.global_position), 0.1), " m (merkeze)")
	# ısırık: yılan oyuncuyu hedefler; yandan kareler
	sn.tgt = pl
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 50
	cam.current = true
	var mid: Vector3 = (pl.global_position + sn.global_position) * 0.5
	var side: Vector3 = (sn.global_position - pl.global_position).cross(Vector3.UP).normalized()
	cam.global_position = pl.global_position - (sn.global_position - pl.global_position).normalized() * 14.0 + side * 22.0 + Vector3.UP * 10.0
	cam.look_at(pl.global_position + Vector3.UP * 4.0)
	var sa = sn.parts["root"].find_child("SnakeAnim", true, false)
	for k in 8:
		sn.cd = 0.0
		await _w(0.25)
		if sa != null:
			print("SOLID baş eğimi=", snappedf(sa.head.x, 0.01), " ısırık=", snappedf(sa.strike, 0.01))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/solid_%d.png" % k)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
