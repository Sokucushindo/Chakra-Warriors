extends Node
## Kemik parçası birleştirme (CharacterModel._merge_rigid) görsel denetimi: aynı görünüşlü iki model yan yana —
## SOL birleşik (yeni), SAĞ eski (her parça kendi kemik takısında). Durma + koşu, tam boy / ayak / kol yakın.
## Çıktı _tmp/shots/merge/*.png + "MC" satırları (parça / takı sayısı)
var main: Node
var OUT := (ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir() + "/_tmp/shots/merge/")


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "s2", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.2), "village": "konoha", "eye": Color(0.2, 0.3, 0.6), "skin": Color(1.0, 0.86, 0.72)}
	await main._start_new_game()
	Game.world.env.time_of_day = 0.45
	WorldDay.auto = false
	await _w(4.0)
	Hud.close_dialog()
	Hud.visible = false
	var cam = Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.current = true
	cam.fov = 35.0
	var pl = main.player
	var base: Vector3 = pl.global_position + Vector3(0, 0, -10)
	base.y = Game.ground_height(base.x, base.z)
	pl.global_position += Vector3(0, 0, 30)
	var looks := []
	for vid in ["kumo", "konoha", "suna"]:
		var e: Enemy = Kage._ninja_of(vid, 3, 25, "enemy")
		get_tree().current_scene.add_child(e)
		e.global_position = base + Vector3(0, -50, 0)
		var t0 := Time.get_ticks_msec()
		while (e.model == null or not e.model.built) and Time.get_ticks_msec() - t0 < 8000:
			await get_tree().process_frame
		looks.append(e.model.look.duplicate(true))
		e.queue_free()
	var k := 0
	for lk in looks:
		var ms := []
		for off in [false, true]:
			CharacterModel.rm_off = off
			var m = CharacterModel.new()
			get_tree().current_scene.add_child(m)
			m.global_position = base + Vector3(-0.6 if not off else 0.6, 0, 0)
			m.setup(lk)
			var t1 := Time.get_ticks_msec()
			while not m.built and Time.get_ticks_msec() - t1 < 8000:
				await get_tree().process_frame
			ms.append(m)
		CharacterModel.rm_off = false
		await get_tree().process_frame
		for m in ms:
			var nba := 0
			for c in m.skel.get_children():
				if c is BoneAttachment3D:
					nba += 1
			print("MC model %d %s | mesh %d | kemik takisi %d | birlesik %s" % [k, "yeni" if m == ms[0] else "eski", m.find_children("*", "MeshInstance3D", true, false).size(), nba, str(m.skel.get_node_or_null("RigidMerge") != null)])
			if m == ms[0]:
				for mi in m.find_children("*", "MeshInstance3D", true, false):
					var bap: Node = mi.get_parent()
					while bap != null and not (bap is BoneAttachment3D) and bap != m:
						bap = bap.get_parent()
					print("MC   %-24s kemik %-14s deri %s sc %s" % [String(mi.name).left(24), String(bap.bone_name) if bap is BoneAttachment3D else "-", str(mi.skin != null), str(mi.get_script() != null or mi.get_parent().get_script() != null)])
		for clip in ["idle", "run"]:
			for m in ms:
				m.play(clip, 0.0)
			await _w(1.2)
			var c0: Vector3 = base + Vector3(0, 0.95, 0)
			for v in [["boy", Vector3(0, 0.1, 4.2), Vector3.ZERO], ["yan", Vector3(4.2, 0.2, 0.6), Vector3.ZERO], ["ayak", Vector3(0, -0.45, 2.2), Vector3(0, -0.8, 0)],
					["ayak_yan", Vector3(1.8, -0.5, 1.2), Vector3(0, -0.8, 0)], ["kol", Vector3(0, 0.0, 2.0), Vector3(0, 0.0, 0)], ["arka", Vector3(0, 0.3, -4.2), Vector3.ZERO]]:
				cam.global_position = c0 + v[1]
				cam.look_at(c0 + v[2])
				for m in ms:
					m.process_mode = Node.PROCESS_MODE_DISABLED   # iki model aynı karede donsun
				await get_tree().process_frame
				await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(OUT + "m%d_%s_%s.png" % [k, clip, v[0]])
				for m in ms:
					m.process_mode = Node.PROCESS_MODE_INHERIT
		for m in ms:
			m.queue_free()
		k += 1
	print("MC bitti")
	get_tree().quit()
