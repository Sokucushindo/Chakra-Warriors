extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	# oyuncuyu köyün kalabalık sokağına koy (pazar)
	var mk: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) in ["shop", "ramen", "weapon_shop"])
	if not mk.is_empty():
		main.player.respawn(mk[0]["pos"] + Vector3(4, 0.5, 4))
	await _w(10.0)
	var pos0 := {}
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.visible and not v.get("interior"):
			pos0[v] = v.global_position
	await _w(20.0)
	var still := {}
	var moved := 0
	var samples := []
	for v in pos0.keys():
		if not is_instance_valid(v):
			continue
		var d: float = (v.global_position - pos0[v]).length()
		if d < 0.3 and v.global_position.distance_to(main.player.global_position) < 70.0:
			var key := "%s|%s" % [v.role, "goal%.0f" % (v.goal - v.global_position).length()]
			var r := String(v.role)
			still[r] = int(still.get(r, 0)) + 1
			if samples.size() < 14:
				samples.append("uzaklık=%.0f fizik=%s işlem=%s | %s rol=%s bekle=%.1f hedef=%.1f m takip=%s anim=%s dünya=%s sabit=%s" % [v.global_position.distance_to(main.player.global_position), v.is_physics_processing(), v.is_processing(), String(v.display) if "display" in v else v.name, r, float(v.wait), (v.goal - v.global_position).length(), v.follow != null, v.model.current if v.model else "-", v.has_meta("world_person"), WorldDay.still(v) if v.has_meta("world_person") else false])
		else:
			moved += 1
	print("IN toplam=%d hareket eden=%d hareketsiz roller=%s" % [pos0.size(), moved, still])
	for s in samples:
		print("IN  ", s)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
