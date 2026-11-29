extends Node
## Yol NPC'leri: gezen takım yolun üstünde mi yürüyor; olayı biten tüccar yola çıkıp yürüyor mu (yola uzaklık ölçümü)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _road_d(p: Vector3) -> float:
	var m = Vector2(p.x, -p.z)
	var best := 9999.0
	for e in Game.road_segments_near(m, 300.0):
		var pts: PackedVector2Array = Game.roads[e.x]["pts"]
		if Game.roads[e.x]["kind"] != "road":
			continue
		best = minf(best, Geometry2D.get_closest_point_to_segment(m, pts[e.y], pts[e.y + 1]).distance_to(m))
	return best
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	# köy dışında bir yol noktası bul
	var v = Game.village("konoha")
	var vc = Vector2(float(v["x"]), float(v["y"]))
	var spot = Vector2.INF
	for rl in Game.roads:
		if rl["kind"] != "road":
			continue
		for q in rl["pts"]:
			var d = (q as Vector2).distance_to(vc)
			if d > float(v["r"]) + 500.0 and d < float(v["r"]) + 1400.0:
				spot = q
				break
		if spot != Vector2.INF:
			break
	var w = Game.from_map(spot)
	pl.respawn(Vector3(w.x + 6.0, Game.ground_height(w.x, w.z) + 1.0, w.z + 6.0))
	await _w(6.0)
	print("YOLW oyuncunun yola uzaklığı ", snappedf(_road_d(pl.global_position), 0.1))
	var at = get_tree().current_scene.get_node_or_null("AmbientTeams")
	if at == null:
		at = get_tree().current_scene.find_child("AmbientTeams", true, false)
	for tm in at.teams.duplicate():
		for n in tm["nodes"]:
			if is_instance_valid(n):
				n.queue_free()
	at.teams.clear()
	at.t = 999.0
	await at._spawn(pl.global_position)
	await _w(1.0)
	if at.teams.is_empty():
		print("TMH takım yok"); get_tree().quit(); return
	var n0 = at.teams[0]["nodes"][0]
	pl.respawn(n0.global_position + Vector3(0, 0.3, 1.0))
	await _w(0.3)
	Combat.hit_sphere(pl, n0.global_position + Vector3.UP * 0.9, 1.5, {"dmg": 40.0, "attacker": pl, "melee": true})
	await _w(1.0)
	print("TMH bağlıyken: takım düşman mı=", at.teams[0].get("hostile", false), " aranma=", int(Game.profile["flags"].get("crime_heat", 0)))
	Game.profile["flags"]["rogue"] = true
	print("TMH kaçak mı=", Orgs.is_rogue())
	if Orgs.is_rogue() and is_instance_valid(n0):
		Combat.hit_sphere(pl, n0.global_position + Vector3.UP * 0.9, 1.5, {"dmg": 40.0, "attacker": pl, "melee": true})
		await _w(1.0)
		print("TMH kaçakken: takım düşman mı=", at.teams[0].get("hostile", false))
	get_tree().quit()
