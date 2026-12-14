extends Node
## Soy ağacı: iki kızın (Mio, Momo) eşleri ve çocukları doğru ebeveynin altında mı; yaş tutarlı mı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var F = LazyFx.g("Friends")
	var L = LazyFx.g("Lineage")
	Aging.set_years(Game.profile, 52.0)
	var kids := []
	for nm in ["Uchiha Mio", "Uchiha Momo", "Uchiha Kasumi"]:
		var id = F._make_friend(nm, "uchiha", {"gender": "f"}, 70, "Senin kızın")
		var f: Dictionary = F.all()[id]
		f["child"] = true
		f["village"] = "konoha"
		Aging.set_years(f, 24.0)
		kids.append(id)
	for i in 2:
		L.marry(kids[i])
		for q in 2 - i:
			L.birth(kids[i])
	for i in 2:
		for m in F.all()[kids[i]]["family"]:
			if String(m["rel"]) in ["Oğlu", "Kızı"]:
				m["born"] = 0.0
	L.graduate_all(Time.get_unix_time_from_system(), 1.0)
	# kullanıcının kaydındaki gibi bozuk yaşlar: anne 17, torun 17
	for id in F.all():
		var f: Dictionary = F.all()[id]
		if f.get("child", false):
			Aging.set_years(f, 17.0)
		elif int(f.get("gen", 0)) == 2:
			Aging.set_years(f, 17.0)
	Hud.close_dialog()
	Menus.ninja_menu(main, "family")
	await _w(3.0)
	for sc in get_tree().root.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 100000
	await _w(1.5)
	for id in F.all():
		var f: Dictionary = F.all()[id]
		if L.gen_of(f) >= 1:
			print("TR %s gen %d yas %.1f ebeveyn %s es %s" % [f["name"], L.gen_of(f), Aging.person_years(f), F.all().get(String(f.get("parent_fid", "")), {}).get("name", "-"), L.spouse_entry(f).get("name", "-")])
	get_viewport().get_texture().get_image().save_png("res://../_tmp/tr/agac.png")
	get_tree().quit()
