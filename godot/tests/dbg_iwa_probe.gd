extends Node
## Iwa ölçüm: zemin yükseklik ızgarası, köy içi yollar, hikâye yapı yerleri; CAMS ile çekim (dbg_vshots biçimi)
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "iwa", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var v = Game.village("iwa")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	print("IWAP base=%.1f center_h=%.1f r=%s" % [float(v["base"]), Game.terrain_height(c.x, c.z), str(v["r"])])
	for nn in range(1300, -1400, -100):
		var row = ""
		for xx in range(-1300, 1400, 100):
			row += "%5d" % int(Game.terrain_height(c.x + xx, c.z - nn) - float(v["base"]))
		print("IWAP n=%5d %s" % [nn, row])
	for e in Game.road_segments_near(Vector2(v["x"], v["y"]), 1300.0):
		var rd: Dictionary = Game.roads[e.x]
		var pa: Vector2 = rd["pts"][e.y]
		print("IWAR %s %d %d %d" % [rd["kind"], e.x, int(pa.x - v["x"]), int(pa.y - v["y"])])
	var sites: Dictionary = BuildVillageStory._sites(v)
	for k in sites:
		print("IWAS %s %d %d" % [k, int(sites[k].x - v["x"]), int(sites[k].y - v["y"])])
	for it in Interact.items:
		var p: Vector3 = it["pos"]
		var m = Game.to_map(p)
		if m.distance_to(Vector2(v["x"], v["y"])) < 1300:
			print("IWAI %s %s %d %d y%.1f" % [it.get("kind", ""), String(it.get("label", "")).left(40), int(m.x - v["x"]), int(m.y - v["y"]), p.y - float(v["base"])])
	if OS.get_environment("CAMS") == "":
		get_tree().quit()
		return
	await get_tree().create_timer(20.0).timeout
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	get_tree().current_scene.add_child(cam)
	var i = 0
	for spec in OS.get_environment("CAMS").split(";", false):
		var f = spec.split(",")
		var p = Vector3(c.x + float(f[0]), 0, c.z - float(f[1]))
		var t = Vector3(c.x + float(f[3]), 0, c.z - float(f[4]))
		main.player.respawn(Vector3(p.x, Game.terrain_height(p.x, p.z) + 1.0, p.z))
		await get_tree().create_timer(2.0).timeout
		main.player.visible = false
		p.y = Game.terrain_height(p.x, p.z) + float(f[2])
		t.y = Game.terrain_height(t.x, t.z) + 4.0
		cam.global_position = p
		cam.look_at(t, Vector3.UP)
		cam.current = true
		await get_tree().create_timer(1.0).timeout
		await main.shot("ip_%02d" % i)
		i += 1
	get_tree().quit()
