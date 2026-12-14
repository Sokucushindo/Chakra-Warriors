extends Node
## TAB > Ekipman > Saç: saç stili değişince yüz (VRoid yüz ayarları / yüz kimliği) değişiyor mu
var main: Node


func _snap(pl) -> String:
	var L: Dictionary = Game.profile["look"]
	var ml: Dictionary = pl.model.look
	return "profil vr=%s | model vr=%s face_id=%s hair=%s" % [str(L.has("vr")), str(hash(str(ml.get("vr")))), str(ml.get("face_id")), str(ml.get("hair_style")).substr(0, 40)]


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "uzun", "hair": Color(0.85, 0.8, 0.5), "top": Color(0.3, 0.3, 0.35), "pants": Color(0.1, 0.1, 0.12), "skin": Color(1.0, 0.86, 0.72), "eye": Color(0.2, 0.4, 0.9)}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	if OS.has_environment("HF_OLD"):
		Game.profile["look"].erase("vr")   # VRoid öncesi kayıt
		pl.rebuild_model()
		await get_tree().create_timer(1.0).timeout
	print("HF basta   ", _snap(pl))
	var keys = CharacterModel.hair_styles_for("m")
	for k in keys.slice(0, 3):
		Game.profile["look"]["hair_style"] = k
		LazyFx.g("Gear").apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.0).timeout
		print("HF %-8s " % k, _snap(pl))
	get_tree().quit()
