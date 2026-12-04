extends Node
## Ramen tezgâhı: oyuncu tezgâha dönük mü (oyuncu raporu 2026-12-05: sırtı dönük oturuyor). Tezgâh = item "back" yoksa ustanın yeri.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var it := {}
	for x in Interact.items:
		if String(x.get("kind", "")) == "ramen":
			it = x
	print("RF item ", not it.is_empty(), " seats ", (it.get("seats", []) as Array).size(), " face ", it.get("seat_face", "-"))
	var pl = Game.player
	pl.global_position = it["pos"]
	Progress.p()["ryo"] = 1000
	Progress._ramen(it)
	await get_tree().create_timer(2.0).timeout
	var fwd: Vector3 = pl.model.global_basis.z
	var to_c: Vector3 = (it["pos"] as Vector3) - pl.global_position
	print("RF model ileri ", fwd, " tezgaha (act noktasi) ", to_c.normalized(), " facing ", pl.facing)
	var cam: Camera3D = get_viewport().get_camera_3d()
	cam.global_position = pl.global_position + fwd * 3.5 + Vector3(0.6, 1.4, 0)
	cam.look_at(pl.global_position + Vector3(0, 0.8, 0))
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ramen_face_on.png")
	cam.global_position = pl.global_position - fwd * 3.5 + Vector3(0.6, 1.4, 0)
	cam.look_at(pl.global_position + Vector3(0, 0.8, 0))
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ramen_face_back.png")
	get_tree().quit()
