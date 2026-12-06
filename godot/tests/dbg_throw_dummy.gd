extends Node
## Yalnız atış kuklası: oyuncunun kunai'si isabet edip devriliyor mu, kalkınca "downed" kalıyor mu (THR satırı)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
	await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var v = Game.village("konoha")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 400)))
	await get_tree().create_timer(4.0).timeout
	var res := []
	for k in 3:
		var dm = TrainingDummy.new()
		dm.set_meta("throw_only", true)
		get_tree().current_scene.add_child(dm)
		var p: Vector3 = pl.global_position + Vector3(-4.0 + k * 4.0, 0, -8.0)
		p.y = Game.ground_height(p.x, p.z)
		dm.global_position = p
		await get_tree().create_timer(0.3).timeout
		var from: Vector3 = pl.global_position + Vector3.UP * 1.3
		var to: Vector3 = dm.global_position + Vector3.UP * 1.1
		var pr = Projectile.tool(pl, from, (to - from).normalized(), "kunai" if k != 1 else "shuriken", dm)
		var space = get_viewport().get_world_3d().direct_space_state
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		print("THR yer terrain=%.2f ground=%.2f ray=%s" % [Game.terrain_height(-650.0, 651.9), Game.ground_height(-650.0, 651.9), str(hit.get("position", "-")) + " " + str(hit.get("collider"))])
		print("THR atis from=%s dm=%s hostile=%s" % [str(from), str(dm.global_position), str(Combat.hostile(pl, dm))])
		for s in 6:
			await get_tree().create_timer(0.05).timeout
			print("THR  pr=%s" % (str(pr.global_position) if is_instance_valid(pr) else "yok"))
		await get_tree().create_timer(0.7).timeout
		res.append([dm.dead, dm.has_meta("downed")])
	await get_tree().create_timer(5.0).timeout
	print("THR isabet=%s" % str(res))
	get_tree().quit()
