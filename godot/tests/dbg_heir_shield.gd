extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/hs_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = ""
	d["slots"] = []
	WorldAkatsuki.world_tick()
	var v: Dictionary = Game.village("ame")
	var at: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	main.player.respawn(Missions.open_ground(at + Vector3(8, 0, 4), 20.0))
	await _w(6.0)
	var n = WorldAkatsuki.heir_node
	main.player.global_position = n.global_position + Vector3(4, 0, 4)
	main.player.max_hp = 6000.0
	main.player.hp = 6000.0
	await _w(1.0)
	var e = LazyFx.g("Crime").inst().attack(n)
	await _w(1.0)
	e.hp = e.max_hp * 0.55
	var t := 0.0
	while t < 15.0 and not e.has_meta("shields"):
		await _w(0.5)
		t += 0.5
		if int(t * 2) % 4 == 0:
			print("HS t=%.1f g1=%s zorla=%s döküm=%s durum=%s chakra=%.0f/%.0f bekleme=%s" % [t, e.has_meta("heir_g1"), e.get_meta("force_jutsu", "-"), e.get_meta("cast_id", "-"), e.state, e.chakra, e.jutsu_cost("kuchiyose_gedo_mazo"), (e.jcd as Dictionary).get("kuchiyose_gedo_mazo", 0)])
	await _w(4.0)
	var sh: Dictionary = (e.get_meta("shields", {}) as Dictionary).get("gedo_guard", {})
	print("HS kalkan=", sh)
	var hp0: float = e.hp
	for k in 5:
		e.take_hit({"dmg": 200.0, "attacker": main.player, "kind": "light"})
	print("HS 1000 hasar sonrası çocuk can %.0f -> %.0f, kalkan %.0f" % [hp0, e.hp, float((e.get_meta("shields", {}) as Dictionary).get("gedo_guard", {}).get("hp", -1))])
	var to: Vector3 = e.global_position - main.player.global_position
	main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	await _w(0.5)
	await _shot("kalkan")
	for k in 12:
		e.take_hit({"dmg": 300.0, "attacker": main.player, "kind": "light"})
	await _w(1.0)
	var gs = get_tree().current_scene.find_children("*", "GedoMazo", true, false)
	print("HS kalkan kırıldıktan sonra: çocuk can %.0f, kalkan=%s heykel sayısı=%d" % [e.hp, (e.get_meta("shields", {}) as Dictionary).get("gedo_guard", "yok"), gs.size()])
	await _w(4.0)
	var hp1: float = e.hp
	e.take_hit({"dmg": 150.0, "attacker": main.player, "kind": "light"})
	print("HS açıkta vuruş: %.0f -> %.0f" % [hp1, e.hp])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
