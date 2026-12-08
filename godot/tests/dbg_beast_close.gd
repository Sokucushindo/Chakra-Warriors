extends Node
## Dev canavar oyuncunun dibine giriyor mu: her canavar düşman olarak 20 sn saldırır; gövde kutularının oyuncuya en yakın mesafesi
var main: Node
func _box_d(b: Node3D, p: Vector3) -> float:
	var best := 1e9
	for c in b.rig.colliders:
		var body = c.get_meta("body") if c.has_meta("body") else c
		if not (body is Node3D) or body.get_child_count() == 0:
			continue
		var sh = body.get_child(0).shape if body.get_child(0) is CollisionShape3D else null
		if not (sh is BoxShape3D):
			continue
		var l: Vector3 = body.global_transform.affine_inverse() * p
		var h: Vector3 = sh.size * 0.5
		var q := Vector3(clampf(l.x, -h.x, h.x), clampf(l.y, -h.y, h.y), clampf(l.z, -h.z, h.z))
		best = minf(best, (body.global_transform * q).distance_to(p))
	return best
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await get_tree().create_timer(1.5).timeout
	var pl = main.player
	pl.max_hp = 1e7; pl.hp = 1e7
	var ids := OS.get_environment("IDS").split(",") if OS.get_environment("IDS") != "" else PackedStringArray(["shukaku", "matatabi", "isobu", "son_goku", "kokuo", "saiken", "chomei", "gyuki", "kurama"])
	var base := Missions.open_ground(pl.global_position + Vector3(400, 0, 0), 80.0)
	for id in ids:
		pl.respawn(base)
		await get_tree().create_timer(1.0).timeout
		var b = TailedBeast.new()
		b.setup(id)
		get_tree().current_scene.add_child(b)
		var p := base + Vector3(0, 0, -60)
		p.y = Game.ground_height(p.x, p.z)
		b.global_position = p
		b.home = p
		var mn := 1e9
		var cam_in := 0
		var t := 0.0
		var acts := {}
		while t < 22.0:
			await get_tree().create_timer(0.1).timeout
			t += 0.1
			pl.hp = 1e7
			if t < 0.3:
				pl.global_position = base
			if b.atk != "":
				acts[b.atk] = true
			var d := _box_d(b, pl.global_position + Vector3.UP)
			mn = minf(mn, d)
			if d < 0.5:
				cam_in += 1
				var nm := ""
				var bd := 1e9
				for c in b.rig.colliders:
					var g: float = (c.global_position - pl.global_position).length()
					if g < bd:
						bd = g; nm = String(c.get_parent().name)
				print("BCI %s t=%.1f atk=%s parca=%s merkez=%.1f oyuncu_y=%.1f" % [id, t, b.atk, nm, (b.global_position - pl.global_position).length(), pl.global_position.y - Game.ground_height(pl.global_position.x, pl.global_position.z)])
		var dc: float = (b.global_position - pl.global_position).length()
		print("BC %s boy=%.0f en_yakin_govde=%.1f m icinde=%d kare merkez=%.1f saldirilar=%s" % [id, b.height, mn, cam_in, dc, str(acts.keys())])
		b.queue_free()
		TailedBeasts.spawned.erase(id)
		await get_tree().create_timer(0.5).timeout
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
