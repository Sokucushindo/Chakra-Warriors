extends Node
## Koruma rotası (Discord 2026-12-06 AYAYAYA.png: Rüzgâr Ülkesi'nde eskort kanyon duvarına yürüyüp %4'te kaldı).
## Her köyden VIDS birkaç eskort görevi: düz rota ile yol rotasında en dik geçiş (m yükselti / m) ve duvar sayısı.
## WALK=1: suna'da bir görevi gerçekten yürütür (zaman x4), ilerlemeyi yazar. Çıktı "ESC ..." satırları.
var main: Node


func _steep(path: Array) -> Array:
	var worst := 0.0
	var walls := 0
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var n := maxi(2, int(a.distance_to(b) / 1.5))
		var ph := Game.ground_height(a.x, a.z)
		var hit := false
		for q in range(1, n + 1):
			var p := a.lerp(b, float(q) / n)
			var h := Game.ground_height(p.x, p.z)
			var sl := absf(h - ph) / (a.distance_to(b) / n)
			worst = maxf(worst, sl)
			if sl > 1.6:
				hit = true
			ph = h
		if hit:
			walls += 1
	return [worst, walls]


func _len(path: Array) -> float:
	var t := 0.0
	for i in path.size() - 1:
		t += (path[i] as Vector3).distance_to(path[i + 1])
	return t


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "suna", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var vids := (OS.get_environment("VIDS") if OS.get_environment("VIDS") != "" else "suna,konoha,kiri,kumo,iwa,ame,taki,kusa").split(",")
	for vid in vids:
		for k in 4:
			var m: Dictionary = Missions._q_escort(vid, "B")
			var es: Dictionary = m["steps"][1]
			var a: Vector3 = Missions._w(es["from"])
			var b: Vector3 = Missions._w(es["to"])
			var p0: Array = Missions._path(a, b, 30.0)
			var inwall := 0
			for q in p0:
				if Game.in_village_wall(q.x, q.z):
					inwall += 1
			var leg: Array = Missions._path_leg(a, b, 30.0)
			var inwall0 := 0
			for q in leg:
				if Game.in_village_wall(q.x, q.z):
					inwall0 += 1
			var vv: Dictionary = Game.village(vid)
			var cc := Vector2(vv["x"], vv["y"])
			var rr: float = float(vv["r"]) * float(Game.CRAG_WALLS.get(vid, [1.0, 0.0])[0])
			print("ESCD %s r=%.0f sur=%.0f±%.0f a=%.0f b=%.0f kapılar=%s" % [vid, float(vv["r"]), rr, float(Game.CRAG_WALLS.get(vid, [1.0, 0.0])[1]), Game.to_map(a).distance_to(cc), Game.to_map(b).distance_to(cc), str(vv.get("gates", []))])
			print("ESC %s uzunluk=%.0fm (düz %.0fm) sur_içi_nokta: önce=%d şimdi=%d geçit=%d" % [vid, _len(p0), _len(leg), inwall0, inwall, Game.wall_waypoints(a, b).size()])
	if OS.get_environment("WALK") != "":
		var m2: Dictionary = Missions._q_escort("suna", "B")
		m2["steps"][1].erase("ambush")
		m2["steps"][1]["ambush"] = []
		m2["rank"] = "B"
		m2["village"] = "suna"
		m2["giver"] = "test"
		m2["hook"] = ""
		Game.profile.erase("active_mission")
		Missions.accept(m2)
		await get_tree().create_timer(0.5).timeout
		var npc = null
		for x in get_tree().get_nodes_in_group("fighters"):
			pass
		main.player.respawn(Missions._w(m2["steps"][0]["at"]) + Vector3(2, 1, 0))
		await get_tree().create_timer(2.0).timeout
		Missions.advance_talk("eskort") if Missions.has_method("advance_talk") else null
		var s = Missions._cur()
		if s.get("kind", "") != "escort":
			Game.profile["active_mission"]["step"] = 1
			Missions._begin_step()
		await get_tree().create_timer(0.5).timeout
		npc = Missions.npcs.get("eskort")
		Engine.time_scale = 4.0
		for t in 60:
			await get_tree().create_timer(2.0).timeout
			if npc == null or not is_instance_valid(npc):
				break
			print("ESCP önce dpl=%.1f pl=%s" % [npc.global_position.distance_to(main.player.global_position), str(Vector3i(main.player.global_position))])
			if npc.global_position.distance_to(main.player.global_position) > 12.0:
				main.player.respawn(npc.global_position + Vector3(3, 1, 0))
			print("ESCW t=%d i=%d/%d pos=%s mode=%s wait=%.1f dpl=%.1f hedef=%.1f phys=%s step=%s" % [t, npc.path_i, npc.path.size(), str(Vector3i(npc.global_position)), npc.mode, npc.wait, npc.global_position.distance_to(main.player.global_position), npc.global_position.distance_to(npc.path[mini(npc.path_i, npc.path.size() - 1)]), npc.is_physics_processing(), Missions.active().get("step")])
			if npc.path_i >= npc.path.size():
				break
		Engine.time_scale = 1.0
	get_tree().quit()
