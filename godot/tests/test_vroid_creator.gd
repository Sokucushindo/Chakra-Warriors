extends Node
## VRoid karakter yaratıcısı (2026-12-13): her bölüm açılır, ayar değişir, önizleme yenilenir; sonra oyun başlar ve
## oyuncunun yüzü / saçı / bedeni yaratıcıdakiyle aynı mı bakılır.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.to_main_menu()
	await get_tree().create_timer(1.0).timeout
	Menus._ctab = "gorunum"
	Menus._cfocus = ""
	main.start_creator(3)
	var st: Dictionary = main.creator_state
	var VF = preload("res://scripts/actors/vroid_face.gd")
	var g := OS.get_environment("G") if OS.get_environment("G") != "" else "f"
	st["gender"] = g
	var redraw = func(): Menus.creator(main, st, main._update_preview, main._start_new_game.bind(true))
	for sec in Menus.VR_SECTIONS:
		Menus._cvsec = sec
		Menus._cfocus = "vr_" + sec
		main._update_preview()
		redraw.call()
		await get_tree().create_timer(0.8).timeout
		match sec:
			"Hazır Takımlar":
				st["vr_set_FaceSet"] = "012"
				VF.apply_set(st["vr"], "FaceSet", "012")
				st["hair_style"] = VF.hair_set("020")
			"Göz":
				VF.set_pair(st["vr"], "eyeSizeY", "eyeSizeYShrink", 0.6)
				st["vr"]["p"]["Iris"] = VF.parts("Iris")[20]
			"Kaş":
				VF.set_pair(st["vr"], "eyebrowUp", "eyebrowDown", 0.8)
			"Burun":
				VF.set_pair(st["vr"], "noseBig", "noseSmall", 1.0)
			"Ağız":
				VF.set_pair(st["vr"], "mouthWide", "mouthNarrow", 0.8)
			"Kulak":
				VF.set_pair(st["vr"], "earScaleMag", "earScaleShrink", 1.0)
			"Beden":
				st["vr"]["b"] = {"h": 1.0, "sh": 1.0, "arm": 1.0, "leg": 1.0, "waist": -1.0, "neck": 0.5}
			"Saç":
				var hp = VF.hair_parts_of(String(st["hair_style"]))
				hp["Ahoge"] = "Ahoge/503"
				st["hair_style"] = VF.hair_style_of(hp)
		main._update_preview()
		redraw.call()
		await get_tree().create_timer(1.0).timeout
		print("VRC ", sec, " hair=", st["hair_style"], " p=", JSON.stringify(st["vr"].get("p", {})).length())
		await main.shot("vrc_%s_%s" % [g, sec])
	main._start_new_game(true)
	await get_tree().create_timer(8.0).timeout
	var pl = Game.player
	print("VRC oyunda look.vr=", pl.model.look.has("vr") if pl and pl.model else "yok", " hair=", pl.model.look.get("hair_style", "") if pl and pl.model else "")
	print("VRC kayıt vr=", Game.profile["look"].has("vr"), " b=", Game.profile["look"].get("vr", {}).get("b", {}))
	await main.shot("vrc_%s_oyun" % g)
	get_tree().quit()
