extends Node
## 2026-12-13 toplu doğrulama: kurulum geçişi, çocuk kalıtımı (doğa / KG / soyadı), akademide Henge sonrası konum
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uzumaki", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var p = Game.profile
	# --- kurulumlar
	var B = preload("res://scripts/core/builds.gd")
	var s0 = (p["slots"] as Array).duplicate()
	B.switch_to(1)
	var s1 = (p["slots"] as Array).duplicate()
	p["slots"][0] = ""
	B.switch_to(0)
	var back = (p["slots"] as Array).duplicate()
	B.switch_to(1)
	print("BLD s0=", s0.slice(0, 3), " b1_copy=", s1 == s0, " back_ok=", back == s0, " b1_slot0_empty=", String(p["slots"][0]) == "", " idx=", B.index())
	B.switch_to(0)
	# --- çocuk kalıtımı
	p["elements"] = ["katon", "hyoton"]
	var sid = "f_sp"
	Friends.all()[sid] = {"name": "Hyūga Hana", "clan": "hyuga", "element": "suiton", "kg_els": ["mokuton"], "look": Friends._ser(CharacterModel.default_look()), "bond": 80}
	p["spouse"] = sid
	var cnt := {}
	for i in 40:
		var kid = {"name": "Uzumaki Kenta%d" % i, "gender": "m", "born": 0.0}
		LazyFx.g("KidLife").ensure(kid)
		var key = "%s|%s|%s|%s" % [String(kid["name"]).split(" ")[0], ",".join(kid["clans"]), kid["element"], ",".join(kid["kg_els"])]
		cnt[key] = int(cnt.get(key, 0)) + 1
	for k in cnt:
		print("KID ", k, " x", cnt[k])
	# --- Henge (hikâye adımı 2): akademide hocanın yanında kullan, konum kaçıyor mu
	Progress.set_story(2)
	Progress.learn("henge")
	p["slots"][0] = "henge"
	var ac: Vector3 = Exams.find_point(["academy"])
	main.player.global_position = ac + Vector3(0, 1, 0)
	await get_tree().create_timer(4.0).timeout
	var before: Vector3 = main.player.global_position
	print("HG before=", before, " inside=", Interiors.inst.inside)
	main.player.combat.begin_cast("henge")
	for t in 8:
		await get_tree().create_timer(0.5).timeout
		print("HG t=%.1f pos=%s inside=%s henge=%s" % [t * 0.5, str(main.player.global_position), Interiors.inst.inside, str(Game.profile["flags"].get("henge_used", false))])
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/henge_after.png"))
	get_tree().quit()
