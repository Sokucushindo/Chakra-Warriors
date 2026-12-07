extends Node
## Kanal suyu kayboluyor (YARRAK.png): kanal su / taban mesh'lerinin görünürlük ayarları + kanal boyunca 3 noktada görüntü. OUT=klasör
var main: Node


func _ready() -> void:
	var out := OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	# kanal suyunun sahibi düğümler (Game.water_list[0]) — benzersiz
	var owners := {}
	for e in Game.water_list:
		if e[0] != null and is_instance_valid(e[0]):
			owners[e[0]] = owners.get(e[0], 0) + 1
	for o in owners:
		var info := "%s n=%d vis=%s" % [o.get_class(), owners[o], o.visible]
		if o is GeometryInstance3D:
			info += " menzil=%.0f-%.0f parent=%s aabb=%s" % [o.visibility_range_begin, o.visibility_range_end, o.visibility_parent, o.get_aabb()]
		info += " yol=%s" % o.get_path()
		print("KANAL sahip: ", info)
	# kanal şeritleri: küçük genişlikli parçalar, köy merkezine 300 / 900 / 1500 m
	var vc: Vector3 = Game.from_map(Vector2(float(Game.village("konoha")["x"]), float(Game.village("konoha")["y"])))
	var picks := {}
	for e in Game.water_list:
		var sz: Vector2 = e[2]
		if sz.x > 7.0:
			continue
		var c: Vector2 = e[1]
		var d := Vector2(c.x - vc.x, c.y - vc.z).length()
		for t in [300.0, 900.0, 1400.0]:
			if not picks.has(t) or absf(d - t) < absf(float(picks[t][0]) - t):
				picks[t] = [d, e]
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	for t in picks:
		var e: Array = picks[t][1]
		var c: Vector2 = e[1]
		var wy: float = e[4]
		main.player.respawn(Vector3(c.x + 8.0, Game.terrain_height(c.x + 8.0, c.y) + 1.5, c.y + 8.0))
		await get_tree().create_timer(4.0).timeout
		cam.global_position = Vector3(c.x + 7.0, wy + 4.0, c.y + 7.0)
		cam.look_at(Vector3(c.x, wy, c.y))
		cam.current = true
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		im.resize(800, 450)
		im.save_jpg(out + "/kanal_%d.jpg" % int(t), 0.85)
		print("KANAL nokta %d m: %s su y=%.2f zemin=%.2f" % [int(picks[t][0]), c, wy, Game.terrain_height(c.x, c.y)])
	get_tree().quit()
