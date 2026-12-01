extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "shiranui", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	print("SHIR silahlar=", LazyFx.g("Gear").owned_ids(Game.profile).filter(func(x): return x in ["senbon", "amagasa"]), " sag=", LazyFx.g("Gear").equipped(Game.profile, "sag").get("id", ""))
	var KI = LazyFx.g("KageInvest")
	Game.profile["ryo"] = 20000
	var f0 = int(Kage.st().get("funds", 0))
	KI._deposit("x", 5000)
	KI._deposit("x", 2500)
	print("DEP fon ", f0, " -> ", int(Kage.st()["funds"]), " cep ", Game.profile["ryo"], " kalan bugün ", KI.deposit_left())
	Hud.close_dialog()
	get_tree().quit()
