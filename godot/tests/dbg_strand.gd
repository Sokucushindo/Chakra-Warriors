extends Node
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	print("ST before inside=%s y=%.1f" % [Interiors.inst.inside, pl.global_position.y])
	Interiors.inst.inside = ""   # hata durumu: oda kaydı boş, oyuncu yukarıda
	await get_tree().create_timer(2.5).timeout
	var p: Vector3 = pl.global_position
	print("ST after inside=%s y=%.1f ground=%.1f" % [Interiors.inst.inside, p.y, Game.terrain_height(p.x, p.z)])
	get_tree().quit()
