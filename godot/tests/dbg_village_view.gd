extends Node
## Köy görünüş denetimi: VID köyüne ışınlan, köy merkezine göre CAMS="ox,oy,oz>lx,ly,lz;..." noktalarından görüntü (köy merkezi = 0)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Cheats.set_on("god", true)
	if OS.get_environment("WEATHER") != "":
		Cheats.weather = OS.get_environment("WEATHER")
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "kusa"
	await main.fast_travel(vid)
	await _w(8.0)
	Game.world.env.time_of_day = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	var v: Dictionary = {}
	for vv in Game.world_info["villages"]:
		if String(vv["id"]) == vid:
			v = vv
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	c.y = Game.ground_height(c.x, c.z)
	print("VV merkez=%s oyuncu=%s" % [c, main.player.global_position])
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 62
	cam.far = 4000
	cam.current = true
	var cams := OS.get_environment("CAMS")
	if cams == "":
		cams = "180,140,180>0,0,0;0,40,-300>0,10,0;-40,2,-60>0,8,0;60,2,40>0,6,-20;0,25,0>0,0,-120"
	var i := 0
	if OS.get_environment("MUSH") != "":   # Kusa dev mantar korusu: köy dışında açık alana kurulur (yerel 0,700), yakından iki açı
		var mb = Builder.new(get_tree().current_scene, v["x"], v["y"], v["base"], "MushTest")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		mb.yoff = Game.ground_height(c.x, c.z - 700) - mb.origin.y
		BuildSites._giant_mushroom(mb, 0, 700, 40, rng)
		BuildSites._giant_mushroom(mb, 14, 690, 14, rng)
		BuildSites._giant_mushroom(mb, -10, 712, 9, rng)
		BuildSites._giant_mushroom(mb, 8, 716, 18, rng)
		mb.finish()
		await _w(1.5)
		var o := Vector3(0, 0, -700)
		print("VV mantar zemin=%.1f koy_taban=%.1f" % [Game.ground_height(c.x, c.z - 700), c.y])
		cams = "%f,4,%f>%f,18,%f;%f,52,%f>%f,38,%f;%f,1.7,%f>%f,30,%f" % [o.x + 45, o.z + 40, o.x, o.z, o.x + 25, o.z + 25, o.x, o.z, o.x + 6, o.z + 5, o.x, o.z]
	if OS.get_environment("STELE") != "":   # Kusa kapı taşları: dikey "草" yazılı Label3D'lerin önüne
		var cs2 := ""
		for l in get_tree().current_scene.find_children("*", "Label3D", true, false):
			if String(l.text).begins_with("草" + String.chr(10)):
				var lp: Vector3 = l.global_position
				var f: Vector3 = l.global_transform.basis.z
				var o := lp - c
				cs2 += "%f,%f,%f>%f,%f,%f;" % [o.x + f.x * 7.0 + 2.0, lp.y - Game.ground_height(lp.x + f.x * 7.0, lp.z + f.z * 7.0) - 0.5, o.z + f.z * 7.0, o.x, lp.y - c.y - 0.5, o.z]
		print("VV tas sayisi ", cs2.count(";"))
		if cs2 != "":
			cams = cs2
	if OS.get_environment("SIGNS") != "":   # tabela yazıları (virgüllü): ilk 4'ünün önüne, sokak hizasından
		var want := OS.get_environment("SIGNS").split(",")
		var cs3 := ""
		var n3 := 0
		for l in get_tree().current_scene.find_children("*", "Label3D", true, false):
			if n3 >= 4:
				break
			if String(l.text) in want and (l.global_position - c).length() < 900.0:
				var lp: Vector3 = l.global_position
				var f: Vector3 = l.global_transform.basis.z
				var o := lp - c
				var fx := o.x + f.x * 12.0 + 3.0
				var fz := o.z + f.z * 12.0
				cs3 += "%f,1.8,%f>%f,%f,%f;" % [fx, fz, o.x, lp.y - c.y - 2.0, o.z]
				n3 += 1
		if cs3 != "":
			cams = cs3
	for cs in cams.split(";", false):

		var pr := cs.split(">")
		var a := pr[0].split(","); var l := pr[1].split(",")
		var from := c + Vector3(float(a[0]), 0, float(a[2]))
		from.y = Game.ground_height(from.x, from.z) + float(a[1])
		var to := c + Vector3(float(l[0]), float(l[1]), float(l[2]))
		to.y += Game.ground_height(to.x, to.z) - c.y
		main.player.global_position = from + Vector3(0, 0, 0)
		cam.global_position = from
		cam.look_at(to)
		await _w(2.5)
		await main.shot("vv_%s_%d" % [vid, i])
		i += 1
	get_tree().quit()
