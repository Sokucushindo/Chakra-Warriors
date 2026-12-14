extends Node
## Köylüler neden koşuyor: Konoha'da 40 sn, koşan (anim run / hız > 4) her köylünün rolü, hızı, kan alarmı, kaçak, yaklaşma. Satırlar "VR".
var main: Node


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33),
		"bottom": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _wait(3.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _wait(1.0)
	pl.respawn(Vector3(-500, 9, 760))
	await _wait(4.0)
	print("VR oyuncu=", pl.global_position, " kan=", Orgs.blood_on(), " kacak=", Orgs.is_rogue())
	var seen := {}
	var last := {}
	for k in 100:
		await _wait(0.5)
		for v in get_tree().current_scene.find_children("*", "CharacterBody3D", true, false):
			if v == pl or not is_instance_valid(v) or v.get("model") == null:
				continue
			var d = v.global_position.distance_to(pl.global_position)
			if d > 60.0:
				continue
			var an = String(v.model.anim.current_animation) if v.model.get("anim") != null else ""
			var id = v.get_instance_id()
			var p: Vector3 = v.global_position
			var sp = 0.0
			if last.has(id):
				sp = Vector2(p.x - last[id].x, p.z - last[id].z).length() / 0.5
			last[id] = p
			if an.contains("run") or sp > 4.0:
				var key = "%s|%s|%s|%s" % [v.get_script().resource_path.get_file(), v.get("role"), v.get("arch"), an]
				seen[key] = seen.get(key, 0) + 1
				if seen[key] <= 3:
					print("VR kosan arch=%s state=%s rol=%s disp=%s anim=%s hiz=%.1f speed=%s d=%.0f yas=%s goal=%s going_home=%s approach=%s script=%s" % [v.get("arch"), v.get("state"), v.get("role"), v.get("display"), an, sp, v.get("speed"), d,
						v.get("look").get("age", "") if v.get("look") is Dictionary else "", v.get("goal"), v.get("going_home"), v.get("approach"), v.get_script().resource_path.get_file()])
	print("VR ozet ", seen)
	print("VR BITTI")
	get_tree().quit()
