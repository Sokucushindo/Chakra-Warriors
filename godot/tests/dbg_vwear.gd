extends Node
## Köy sivil kıyafetleri (2026-12-05, core/village_wear + set_el_ba): her köyün 10 seti yetişkin gövdede sıra, önden / arkadan / koşarken.
## VIDS=konoha,suna (boşsa hepsi). Görüntüler vw_<vid>_on / _arka / _kos / _yakin.
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Game.world.env.time_of_day = 0.45
	WorldDay.auto = false
	main.player.visible = false
	var VW = load("res://scripts/core/village_wear.gd")
	var vids: Array = VW.VILLAGE.keys()
	if OS.get_environment("VIDS") != "":
		vids = Array(OS.get_environment("VIDS").split(","))
	var base := Vector3(0, 900, 0)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.far = 200
	add_child(cam)
	cam.current = true
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.55, 0.52, 0.46)
	floor.material_override = fm
	add_child(floor)
	floor.global_position = base
	for vid in vids:
		var sets: Array = VW.VILLAGE[vid]
		var ms := []
		for i in sets.size():
			var lk: Dictionary = CharacterModel.default_look()
			lk["gender"] = "m" if i % 2 == 0 else "f"
			lk["age"] = "adult"
			lk["set_id"] = sets[i]
			lk["npc"] = true
			var m := CharacterModel.new()
			add_child(m)
			m.global_position = base + Vector3((i - 4.5) * 1.15, 0, 0)
			m.setup(lk)
			ms.append(m)
		for m in ms:
			var w := 0
			while not m.built and w < 300:
				await get_tree().process_frame
				w += 1
		await _w(0.8)
		cam.global_position = base + Vector3(0, 1.2, 9.5)
		cam.look_at(base + Vector3(0, 0.95, 0))
		await _w(0.3)
		await main.shot("vw_%s_on" % vid)
		for m in ms:
			m.rotation.y = PI
		await _w(0.3)
		await main.shot("vw_%s_arka" % vid)
		for m in ms:
			m.rotation.y = PI * 0.5
			m.play("run", 0.0)
		await _w(0.45)
		await main.shot("vw_%s_kos" % vid)
		for m in ms:
			m.rotation.y = 0.0
			m.play("idle", 0.0)
		cam.global_position = base + Vector3(-2.9, 1.3, 3.6)
		cam.look_at(base + Vector3(-2.9, 1.0, 0))
		await _w(0.4)
		await main.shot("vw_%s_yakin" % vid)
		print("VW %s %d set kuruldu" % [vid, ms.size()])
		for m in ms:
			m.queue_free()
		await _w(0.3)
	get_tree().quit()
