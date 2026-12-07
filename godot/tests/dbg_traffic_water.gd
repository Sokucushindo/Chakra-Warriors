extends Node
## Yol trafiği ve köprüsüz su (Discord 2026-12-06: Son Vadi'de kervan suyun üstünde). Tüm "road" yollarında 10 m'de bir örnek:
## köprüsüz su sayılan noktalar (yakın landmark adıyla). Sonra Son Vadi'ye en yakın ıslak noktada trafik doğurup 40 sn izler:
## sivil grup suyun üstüne çıkıyor mu. Çıktı "TW ..." satırları.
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
	var TG = load("res://scripts/world/road_traffic.gd").TravelGroup
	var wets := []
	for ri in Game.roads.size():
		var rl: Dictionary = Game.roads[ri]
		if rl["kind"] != "road":
			continue
		var pts: PackedVector2Array = rl["pts"]
		for i in pts.size() - 1:
			var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 10.0))
			for q in n:
				var m: Vector2 = pts[i].lerp(pts[i + 1], float(q) / n)
				if TG.wet(m):
					wets.append([ri, i, m])
	var groups := {}
	for w in wets:
		var key := Vector2i(int(w[2].x / 300.0), int(w[2].y / 300.0))
		groups[key] = groups.get(key, []) + [w]
	for k in groups:
		var g: Array = groups[k]
		var m: Vector2 = g[0][2]
		var near := ""
		var bd := 1e18
		for l in Game.world_info.get("landmarks", []):
			var d := m.distance_to(Vector2(l["x"], l["y"]))
			if d < bd:
				bd = d
				near = String(l.get("id", ""))
		print("TW ıslak yol: %d nokta, yol %s-%s, yer=%s, en yakın=%s (%.0f m)" % [g.size(), Game.roads[g[0][0]]["a"], Game.roads[g[0][0]]["b"], str(Vector2i(m)), near, bd])
	var shown := 0
	for w in wets:
		if shown >= 14 or randf() > 0.08:
			continue
		shown += 1
		var pts1: PackedVector2Array = Game.roads[w[0]]["pts"]
		var f: Vector2 = (pts1[w[1] + 1] - pts1[w[1]]).normalized()
		var sd := Vector2(f.y, -f.x)
		var res := ""
		for sg in [1.0, -1.0]:
			var dry := -1.0
			for o in range(2, 80, 2):
				if not TG.wet(w[2] + sd * o * sg):
					dry = o
					break
			res += " %s=%.0fm" % ["sağ" if sg > 0 else "sol", dry]
		var mm: Vector2 = w[2]
		print("TWK %s su=%.1f zemin=%.1f kuru:%s" % [str(Vector2i(mm)), Game.water_level(mm.x, -mm.y, Game.terrain_height(mm.x, -mm.y)), Game.terrain_height(mm.x, -mm.y), res])
	if wets.is_empty():
		get_tree().quit()
		return
	# Son Vadi: en yakın landmark adı "end"/"final"/"shumatsu" içeren ıslak grup
	var pick = wets[0]
	for w in wets:
		for l in Game.world_info.get("landmarks", []):
			var id := String(l.get("id", "")).to_lower()
			if ("end" in id or "final" in id or "valley" in id or "shumatsu" in id) and (w[2] as Vector2).distance_to(Vector2(l["x"], l["y"])) < 400.0:
				pick = w
	var m0: Vector2 = pick[2]
	var pts0: PackedVector2Array = Game.roads[pick[0]]["pts"]
	main.player.respawn(Game.from_map(m0) + Vector3(0, 3, 0))
	await get_tree().create_timer(2.0).timeout
	var traffic = null
	for n in get_tree().current_scene.get_children():
		if n.get_script() == load("res://scripts/world/road_traffic.gd"):
			traffic = n
	if traffic == null:
		traffic = load("res://scripts/world/road_traffic.gd").new()
		get_tree().current_scene.add_child(traffic)
	# her yönden 60 m geride bir kervan + bir ninja kafilesi: suya doğru yürüsünler
	for kd in ["kervan", "ninja"]:
		for dr in [1, -1]:
			var g2 = TG.new()
			g2.road = pick[0]
			g2.seg = clampi(int(pick[1]) - dr, 0, pts0.size() - 2)
			g2.t = 0.5
			g2.dir = dr
			g2.kind = kd
			traffic.add_child(g2)
	main.player.respawn(Game.from_map(m0) + Vector3(0, 40, 0))
	for t in 20:
		await get_tree().create_timer(2.0).timeout
		main.player.global_position = Game.from_map(m0) + Vector3(90, 30, 0)   # 70 m'den uzak: kıyıdaki sivil geri dönüp gitsin
		main.player.velocity = Vector3.ZERO
		var line := ""
		for g3 in traffic.get_children():
			if not g3.has_method("talk") or g3.get("kind") == null:
				continue
			var p: Vector3 = g3.global_position
			var mm := Vector2(p.x, -p.z)
			line += " %s/%d:%s%s" % [g3.kind, g3.dir, "SU" if TG.wet(mm) else "kara", "(bitti)" if g3.done else ""]
		print("TW t=%d%s" % [t, line])
	get_tree().quit()
