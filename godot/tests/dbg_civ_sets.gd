extends Node
## Yeni sistem kıyafet geçişi: köydeki NPC'lerin set dağılımı (setsiz kalan var mı) + kalabalık görüntüsü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha"
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.world.env.time_of_day = 0.45
	await _w(20.0)
	var pl = main.player
	var cnt := {}
	var none := 0
	var near: Array = []
	for n in get_tree().get_nodes_in_group("talkers") + get_tree().get_nodes_in_group("fighters"):
		var m = n.get("model")
		if m == null or not is_instance_valid(m) or n == pl:
			continue
		var sid := String(m.look.get("set_id", ""))
		if sid == "":
			none += 1
			print("CS SETSIZ ", n.name, " ", String(m.look.get("top_style", "")), " vest=", m.look.get("vest"))
		cnt[sid] = int(cnt.get(sid, 0)) + 1
		near.append(n)
	near.sort_custom(func(a, b): return (a as Node3D).global_position.distance_to(pl.global_position) < (b as Node3D).global_position.distance_to(pl.global_position))
	near = near.filter(func(n): return String(n.model.look.get("set_id", "")) in ["set_heimin_m", "set_heimin_f", "set_shonin", "set_rojin", "set_hyakusho", "set_rodosha", "set_kodomo"])
	print("CS setler=", cnt, " setsiz=", none, " yakin=", near.size())
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 50
	var tgt: Vector3 = pl.global_position
	if not near.is_empty():
		tgt = (near[0] as Node3D).global_position
	cam.global_position = tgt + Vector3(7, 3.2, 7)
	cam.look_at(tgt + Vector3(0, 1.0, 0))
	await _w(1.0)
	await main.shot("cs_kalabalik")
	if not near.is_empty():
		var n0: Node3D = near[0]
		cam.global_position = n0.global_position + n0.global_transform.basis.z * 3.0 + Vector3(0, 1.4, 0)
		cam.look_at(n0.global_position + Vector3(0, 1.0, 0))
		await _w(0.6)
		await main.shot("cs_yakin")
	get_tree().quit()
