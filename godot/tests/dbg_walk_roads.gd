extends Node
## Köylüler yolu takip ediyor mu: Konoha'da 40 sn boyunca hareket eden sivillerin yol üstünde olma oranı (WR satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var v = Game.village("konoha")
	main.player.respawn(Game.from_map(Vector2(v["x"] + 40.0, v["y"] + 10.0)))   # çarşı caddesi (köy merkezi)
	await get_tree().create_timer(25.0).timeout
	var on := 0; var near := 0; var tot := 0; var roles := {}
	var last := {}
	for k in 80:
		await get_tree().create_timer(0.5).timeout
		for n in get_tree().get_nodes_in_group("talkers"):
			if not n is Villager or not is_instance_valid(n) or not n.visible:
				continue
			var r := String(n.get("role"))
			if r in ["kid", "ball", "spar", "roof", "guard", "teacher", "nurse", "shopper", "job", "work"]:
				continue
			var p: Vector3 = n.global_position
			var moved: bool = last.has(n) and Vector2(p.x - last[n].x, p.z - last[n].z).length() > 0.4
			last[n] = p
			if not moved:
				continue
			tot += 1
			roles[r] = int(roles.get(r, 0)) + 1
			var d: float = Game.road_edge_dist(p.x, p.z)
			if d <= 0.0:
				on += 1
			elif d <= 3.0:
				near += 1
	print("WR yuruyen ornek %d | yol ustunde %%%.0f | yola 3 m %%%.0f | roller %s" % [tot, 100.0 * on / maxf(1, tot), 100.0 * near / maxf(1, tot), str(roles)])
	get_tree().quit()
