extends Node
## Işınlanma inişi (Discord 111.png): Hōzuki-jō ve Demir Ülkesi'ne haritadan ışınlan; oyuncu suda / göl yatağında / yapının
## içinde mi. Çıktı "TL ..." satırları; OUT verilirse son konumun görüntüsü (OUT_<i>.png).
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
	var targets := []
	for l in Game.world_info.get("landmarks", []):
		if "zuki" in String(l["name"]):
			targets.append([float(l["x"]), float(l["y"]), String(l["name"])])
	for c in Game.world_info.get("countries", []):
		if "Demir" in String(c["name"]) or "Tetsu" in String(c["name"]) or "Iron" in String(c["name"]):
			targets.append([float(c["x"]), float(c["y"]), String(c["name"])])
	if targets.is_empty() or not targets.any(func(t): return "zuki" in String(t[2])):
		var HZ = preload("res://scripts/world/hozuki_castle.gd")
		targets.push_front([HZ.MAP.x, HZ.MAP.y, "Hōzuki-jō (site)"])
	var i := 0
	for t in targets:
		main.travel_to_map(t[0], t[1], t[2])
		await get_tree().create_timer(14.0).timeout
		var p: Vector3 = pl.global_position
		var ter := Game.terrain_height(p.x, p.z)
		var wl := Game.water_level(p.x, p.z, ter)
		var space = pl.get_world_3d().direct_space_state
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 150.0, p + Vector3.UP * 0.3, 1))
		var over := float(hit["position"].y) - p.y if not hit.is_empty() else -1.0
		print("TL %s: oyuncu y=%.1f arazi=%.1f su=%.1f su_ustu=%s yuzme=%s ustunde_yapi=%.1f m (yatay kayma %.0f m)" % [t[2], p.y, ter, wl, pl.on_water, pl.swimming, over, Vector2(p.x, p.z).distance_to(Vector2(Game.from_map(Vector2(t[0], t[1])).x, Game.from_map(Vector2(t[0], t[1])).z))])
		if OS.has_environment("OUT"):
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_%d.png" % i)
		i += 1
	get_tree().quit()
