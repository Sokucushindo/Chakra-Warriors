extends Node
## Yeni oyun evde başlar (her köy): içeride mi, çıkınca kapının önünde mi, zeminde mi, sıkışık mı (HS satırları + _tmp/home_start/*.png)
var main: Node


func _shot(n: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/home_start"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/home_start/%s.png" % n))


func _ready() -> void:
	await get_tree().process_frame
	var vids = OS.get_environment("VIDS").split(",") if OS.get_environment("VIDS") != "" else Progress.HOME_VILLAGES.keys()
	for vid in vids:
		main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
		main._start_new_game()
		for w in 40:
			await get_tree().create_timer(0.5).timeout
			if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
				break
		Hud.close_dialog()
		var inside = Interiors.inst.inside
		var door = HomeLife.door_pos()
		await _shot("%s_ic" % vid)
		Interiors.inst.exit()
		await get_tree().create_timer(4.0).timeout
		var pl = Game.player
		var p0 = pl.global_position
		var gy = Game.ground_height(p0.x, p0.z)
		pl.velocity = Vector3.ZERO
		# 2 sn ileri yürü: sıkışık mı
		var fw = -pl.global_transform.basis.z
		for k in 60:
			pl.global_position += Vector3(fw.x, 0, fw.z).normalized() * 0.0
			await get_tree().physics_frame
		await _shot("%s_dis" % vid)
		print("HS %s: ev_ici=%s | kapi=%s | cikis=%s | kapiya=%.1f m | zemin farki=%.2f | koy=%s" % [vid, inside, door, p0, Vector2(p0.x - door.x, p0.z - door.z).length() if door != Vector3.INF else -1.0, p0.y - gy, LazyFx.g("VillageFall").vid_at(p0, 1.1)])
	get_tree().quit()
