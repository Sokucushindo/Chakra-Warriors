extends Node
## Kazekage kapısı (kullanıcı DUZELTamk.png): kapının çevresini birkaç açıdan çek
var main: Node


func _cam(cam: Camera3D, p: Vector3, t: Vector3, nm: String) -> void:
	cam.global_position = p
	cam.look_at(t, Vector3.UP)
	cam.current = true
	await get_tree().create_timer(0.4).timeout
	await main.shot(nm)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "suna", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("vid", "")) == "suna" and String(it.get("room", "")) in ["kage", "hokage"]:
			door = it
	if door.is_empty():
		for it in Interact.items:
			if String(it.get("text", "")).contains("Kazekage"):
				door = it
	print("KZ door=%s" % str(door.get("pos", "-")) + " room=" + str(door.get("room", "-")) + " text=" + str(door.get("text", "-")))
	var p: Vector3 = door["pos"]
	var pl = main.player
	pl.respawn(p + Vector3(0, 1, 0))
	await get_tree().create_timer(12.0).timeout
	print("KZ pl=%s floor=%.2f" % [pl.global_position, Game.jutsu_floor_at(p).y])
	for dz in range(-8, 24, 2):
		for dx in [-14, -9, 0, 9, 14]:
			var q := p + Vector3(dx, 0, dz)
			var rq = PhysicsRayQueryParameters3D.create(q + Vector3(0, 60, 0), q - Vector3(0, 30, 0), 1)
			var hit = get_viewport().world_3d.direct_space_state.intersect_ray(rq)
			print("KZH dz=%d dx=%d isin=%s arazi=%.2f" % [dz, dx, ("%.2f" % hit["position"].y) if not hit.is_empty() else "-", Game.terrain_height(q.x, q.z)])
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	get_tree().current_scene.add_child(cam)
	# kapının dışa bakan yönü: kuleden kapıya
	var out := Vector3(p.x - door.get("c", p - Vector3(0, 0, 1)).x, 0, p.z - door.get("c", p - Vector3(0, 0, 1)).z)
	var k := 0
	for e in [[Vector3(10, 9, 14), Vector3.ZERO], [Vector3(-10, 9, 14), Vector3.ZERO], [Vector3(0, 4, 18), Vector3(0, 3, 0)], [Vector3(14, 3, 4), Vector3(0, 2, 0)], [Vector3(-14, 3, 4), Vector3(0, 2, 0)], [Vector3(4, 20, 6), Vector3(0, 0, 0)]]:
		for dz in [1.0, -1.0]:
			var o: Vector3 = e[0]
			await _cam(cam, p + Vector3(o.x, o.y, o.z * dz), p + e[1], "kz_%d" % k)
			k += 1
	get_tree().quit()
