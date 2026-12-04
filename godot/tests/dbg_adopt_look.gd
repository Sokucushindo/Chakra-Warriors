extends Node
## 2026-12-05: evlat edinilen yetimin saç rengi korunuyor mu + karakter menüsü sekme rayı kaydırma
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var WK = LazyFx.g("WorldKin")
	var k := {"id": "tk1", "name": "Akimichi Nao", "female": true, "clan": "akimichi", "age": 0.4, "el": "katon", "village": "konoha", "orphan": false,
		"look": {"hair": "ffd040", "skin": "f0c8a0", "eye": "3060c0"}}
	WK.D()["kids"]["tk1"] = k
	var kid: Dictionary = Adoption.adopt(k)
	var lk: Dictionary = Friends.look_of(kid)
	print("AD hair=", lk.get("hair"), " skin=", lk.get("skin"), " eye=", lk.get("eye"))
	# eski bozuk kayıt (metin renk aile kaydında): onarılıyor mu
	var old := {"look": {"hair": "ffd040", "hair_style": "diken"}}
	print("AD eski kayit hair=", Friends.look_of(old).get("hair"))
	Hud.close_dialog()
	Menus.ninja_menu(main, "family")
	await get_tree().create_timer(1.0).timeout
	await main.shot("adopt_menu_ust")
	var sc: ScrollContainer = null
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		if n.offset_top == 92 and n.offset_left == 20:
			sc = n
	if sc:
		print("AD ray yukseklik=", sc.size.y, " icerik=", sc.get_child(0).size.y, " kaydirma_max=", sc.get_v_scroll_bar().max_value)
		sc.scroll_vertical = 9999
		await get_tree().create_timer(0.5).timeout
		await main.shot("adopt_menu_alt")
		print("AD kaydirma=", sc.scroll_vertical)
	get_tree().quit()
