extends Node
var main: Node
var bad := 0
var total := 0


func _state() -> Dictionary:
	return {"slot": 3, "name": "Test", "gender": "m", "clan": "hozuki", "element": "suiton", "village": "kiri", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}


func _check() -> void:
	var s = Missions._cur()
	var space = Game.world.get_world_3d().direct_space_state
	var pts := []
	if s["kind"] == "goto":
		pts.append(Missions.target_marker)
	for n in Missions.step_nodes:
		if is_instance_valid(n) and (n is Pickup or (n is Node3D and n.has_meta("it"))):
			pts.append((n as Node3D).global_position)
	var nb := 0
	for p in pts:
		total += 1
		if not Missions._og_ok(p, space):
			nb += 1
			bad += 1
	print("KM %-30s %-8s nokta=%d dolu=%d" % [String(Missions.active().get("title", "")).left(30), s["kind"], pts.size(), nb])


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = _state()
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	Game.profile["rank"] = 3
	Game.profile["level"] = 60
	# Hōzuki suyu: Kiri'deki kayıtlı su yüzeyleri (havuz / kanal) üstünde dolum hızı
	var kv = Game.village("kiri")
	var kc: Vector3 = Game.from_map(Vector2(float(kv["x"]), float(kv["y"])))
	var nw := 0
	for e in Game.water_list:
		if is_instance_valid(e[0]) and Vector2(e[1].x - kc.x, e[1].y - kc.z).length() < 300.0 and nw < 4:
			nw += 1
			var wp := Vector3(e[1].x, float(e[4]) + 0.05, e[1].y)
			print("HZ havuz y=%.1f arazi=%.1f dolum=%.1f (eski kural: %s)" % [float(e[4]), Game.terrain_height(wp.x, wp.z), LazyFx.g("ClanMech").su_refill(wp, false, false), str(Game.terrain_height(wp.x, wp.z) < -0.3)])
	var seen := {}
	var n := 0
	for k in 8:
		for sp in MissionGen.specs("kiri", ["D", "C", "B"], 40):
			if not String(sp.get("p", "")) in ["patrol", "collect"]:
				continue
			var sig = "%s/%s/%s" % [sp.get("p", ""), sp["r"], sp.get("t", "")]
			if seen.has(sig) or n >= 7:
				continue
			seen[sig] = true
			n += 1
			var m: Dictionary = Missions._from_spec("kiri", sp)
			m["rank"] = sp["r"]
			m["type"] = "quest"
			m["village"] = "kiri"
			m["giver"] = "Test"
			if not Missions.active().is_empty():
				Missions.abandon()
				await get_tree().create_timer(0.3).timeout
			Missions.accept(m)
			await get_tree().create_timer(0.4).timeout
			var guard := 0
			while not Missions.active().is_empty() and guard < 6:
				guard += 1
				var s = Missions._cur()
				if s["kind"] in ["goto", "collect"]:
					var at: Vector3 = Missions._w(s["at"])
					main.player.respawn(at + Vector3(30, 0.5, 30) + Vector3.UP * Game.ground_height(at.x + 30, at.z + 30))
					main.player.hp = main.player.max_hp
					await get_tree().create_timer(3.0).timeout
					if Missions.active().is_empty() or Missions._cur() != s:
						continue
					_check()
				Hud.close_dialog()
				Missions._next_step()
				await get_tree().create_timer(0.3).timeout
	print("KM OZET nokta=%d dolu=%d" % [total, bad])
	get_tree().quit()
