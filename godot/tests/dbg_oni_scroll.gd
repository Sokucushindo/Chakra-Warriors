extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Game.profile["level"] = 40
	Game.profile["rank"] = 3
	var its = Progress.scroll_shop_items(60)
	print("ONI parsomen var=", Data.items.has("scroll_katon_onidoro"), " dukkanda=", "scroll_katon_onidoro" in its, " fiyat=", Data.items.get("scroll_katon_onidoro", {}).get("price"))
	get_tree().quit()
