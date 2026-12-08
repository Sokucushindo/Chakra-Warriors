extends Node
var main: Node


func _state() -> Dictionary:
	return {"slot": 3, "name": "Test", "gender": "m", "clan": "hozuki", "element": "suiton", "village": "kiri", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = _state()
	main._start_new_game()
	await get_tree().create_timer(4.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var kv = Game.village("kiri")
	var kc: Vector3 = Game.from_map(Vector2(float(kv["x"]), float(kv["y"])))
	var best = 1e9
	var bw = null
	for e in Game.water_list:
		if is_instance_valid(e[0]):
			var d = Vector2(e[1].x - pl.global_position.x, e[1].y - pl.global_position.z).length()
			if d < best:
				best = d
				bw = e
	print("HZ su_kaydi=%d en_yakin=%.0f m kiri_merkez_uzak=%.0f" % [Game.water_list.size(), best, pl.global_position.distance_to(kc)])
	if bw != null:
		var wp := Vector3(bw[1].x, float(bw[4]) + 0.05, bw[1].y)
		pl.respawn(wp + Vector3.UP * 0.3)
		await get_tree().create_timer(1.5).timeout
		print("HZ havuz_ustu on_water=%s dolum=%.1f arazi=%.1f su_y=%.1f oyuncu_y=%.1f" % [str(pl.on_water), LazyFx.g("ClanMech").su_refill(pl.global_position, pl.swimming, false), Game.terrain_height(wp.x, wp.z), float(bw[4]), pl.global_position.y])
		var s0 = float(Game.profile.get("su", 0.0))
		Game.profile["su"] = 10.0
		await get_tree().create_timer(2.0).timeout
		print("HZ 2 sn sonra su %.0f -> %.0f" % [10.0, float(Game.profile.get("su", -1.0))])
	get_tree().quit()
