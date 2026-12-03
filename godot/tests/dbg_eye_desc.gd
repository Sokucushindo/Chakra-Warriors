extends Node
## Göz yuvası açıklaması: Mangekyō / Ebedi Mangekyō sağ-sol göz teknikleri Türkçe + İngilizce (EDS satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	for gid in ["goz_mangekyo", "goz_ems"]:
		if Gear.item(gid).is_empty():
			print("EDS esya yok ", gid)
			continue
		Gear.grant(Game.profile, gid, "sag_goz", null, null, {"lvl": 3})
		Gear.grant(Game.profile, gid, "sol_goz", null, null, {"lvl": 3})
		for loc in ["tr", "en"]:
			TranslationServer.set_locale(loc)
			SpecialSlots.refresh(Game.profile)
			for id in SpecialSlots.EYE_IDS:
				var d: Dictionary = Data.jutsu.get(id, {})
				print("EDS %s %s | %s | %s" % [gid, loc, Lang.t(String(d.get("name", ""))), String(d.get("desc", "<yok>"))])
	TranslationServer.set_locale("tr")
	get_tree().quit()
