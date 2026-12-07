extends Node
## Son Vadi duvarına tırmanma (Discord 2026-12-06 zzz.png): oyuncu nehrin üstünde (su yürüyüşü), en yakın kaya yarına döner,
## ileri basar; duvara yapışıyor mu, yükseliyor mu. Ayrıca koşarak (Shift) ve zıplayarak dener. Çıktı "VC ..." satırları; OUT verilirse görüntü.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var l = {}
	for x in Game.world_info.get("landmarks", []):
		if String(x.get("id", "")) == "valley_end":
			l = x
	var pts := [Vector2(l["x"], l["y"]) + Vector2(0, -200), Vector2(l["x"], l["y"]) + Vector2(0, -400), Vector2(l["x"], l["y"]) + Vector2(40, -300)]
	for k in pts.size():
		var w := Game.from_map(pts[k])
		w.y = Game.ground_height(w.x, w.z) + 0.5
		pl.respawn(w)
		pl.chakra = pl.max_chakra
		await get_tree().create_timer(3.0).timeout
		# en yakın duvar: 36 yönde yatay ışın
		var space = pl.get_world_3d().direct_space_state
		var best := Vector3.ZERO
		var bd := 1e9
		for i in 36:
			var a := TAU * i / 36.0
			var d := Vector3(sin(a), 0, cos(a))
			var o: Vector3 = pl.global_position + Vector3.UP * 1.0
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 150.0, 1))
			if not hit.is_empty() and o.distance_to(hit["position"]) < bd:
				bd = o.distance_to(hit["position"])
				best = d
		var tn = Game.terrain_height(pl.global_position.x + best.x * bd, pl.global_position.z + best.z * bd)
		print("VC %d konum=%s su_ustu=%s yuzme=%s duvar=%.0fm yon=%s duvar_dibi_arazi=%.1f" % [k, str(Vector3i(pl.global_position)), pl.on_water, pl.swimming, bd, str(best.snapped(Vector3.ONE * 0.1)), tn])
		if best == Vector3.ZERO:
			continue
		pl.yaw = rad_to_deg(atan2(-best.x, -best.z))
		for mode in ["yürü", "koş"]:
			if mode == "koş":
				Input.action_press("sprint")
			Input.action_press("forward")
			var y0: float = pl.global_position.y
			var stuck := 0
			for t in 72:
				await get_tree().create_timer(0.25).timeout
				pl.yaw = rad_to_deg(atan2(-best.x, -best.z))
				if t % 12 == 11:
					print("VC %d %s t=%.1f y=%.1f (+%.1f) wall_n=%s terrain_wall=%s grounded=%s on_water=%s swim=%s chakra=%.0f" % [k, mode, t * 0.25, pl.global_position.y, pl.global_position.y - y0, str(pl.wall_n.snapped(Vector3.ONE * 0.1)), pl.terrain_wall, pl.grounded, pl.on_water, pl.swimming, pl.chakra])
			Input.action_release("forward")
			Input.action_release("sprint")
			pl.respawn(w)
			await get_tree().create_timer(1.5).timeout
	get_tree().quit()
