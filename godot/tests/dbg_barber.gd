extends Node
## TAB > Ekipman > Saç (berber) yeni VRoid paneli: görüntü + saç takımı / parça değişince yüz sabit mi (VRoid öncesi kayıt dahil)
var main: Node
var M = preload("res://scripts/ui/menus.gd")


func _face(pl) -> String:
	return "%d" % hash(str(pl.model.look.get("vr")))


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "uzun", "hair": Color(0.85, 0.8, 0.5), "top": Color(0.3, 0.3, 0.35), "pants": Color(0.1, 0.1, 0.12), "skin": Color(1.0, 0.86, 0.72), "eye": Color(0.2, 0.4, 0.9)}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	# VRoid öncesi kayıt: yüz ayarı yok, yüz kimliği yok
	Game.profile["look"].erase("vr")
	Game.profile["look"].erase("face_id")
	Game.profile["look"]["hair_style"] = "uzun"
	LazyFx.g("Gear").apply_look(Game.profile)
	pl.rebuild_model()
	await get_tree().create_timer(1.0).timeout
	var f0 = _face(pl)
	print("BB basta yuz %s, kayitta vr %s" % [f0, str(Game.profile["look"].get("vr") is Dictionary)])
	M._eq_slot = "sac"
	M._hair_detail = true
	M.ninja_menu(main, "wardrobe")
	await get_tree().create_timer(1.5).timeout
	await main.shot("berber_1")
	var VF = preload("res://scripts/actors/vroid_face.gd")
	var hks: Array = VF.sets("HairSet").keys()
	hks.sort()
	for k in [hks[3], hks[10]]:
		Game.profile["look"]["hair_style"] = VF.hair_set(k)
		LazyFx.g("Gear").apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.0).timeout
		print("BB takim %s -> yuz %s (ayni: %s) sac %s" % [k, _face(pl), str(_face(pl) == f0), str(pl.model.look.get("hair_style")).substr(0, 50)])
	var hp: Dictionary = VF.hair_parts_of(String(Game.profile["look"]["hair_style"]))
	hp["Ahoge"] = VF.cat_parts_hair("Ahoge")[2]
	Game.profile["look"]["hair_style"] = VF.hair_style_of(hp)
	LazyFx.g("Gear").apply_look(Game.profile)
	pl.rebuild_model()
	M.ninja_menu(main, "wardrobe")
	await get_tree().create_timer(1.5).timeout
	print("BB parca -> yuz %s (ayni: %s) sac %s" % [_face(pl), str(_face(pl) == f0), str(pl.model.look.get("hair_style")).substr(0, 60)])
	await main.shot("berber_2")
	get_tree().quit()
