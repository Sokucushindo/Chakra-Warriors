extends Node
## Böcek kaplaması üst üste binen darbelerden sonra temizleniyor mu (SWL satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	var base := {}
	for mi in pl.model.find_children("*", "MeshInstance3D", true, false):
		base[mi] = mi.material_overlay
	var cj = LazyFx.g("ClanJutsu").get_inst()
	for d in [1.6, 4.5, 1.6, 2.2, 1.6, 6.0]:
		cj.swarm_body(pl, d, 0.45, 0.02)
		await get_tree().create_timer(0.5).timeout
	var mid := 0
	for mi in base.keys():
		if is_instance_valid(mi) and mi.material_overlay != base[mi]:
			mid += 1
	await get_tree().create_timer(8.0).timeout
	var left := 0
	for mi in base.keys():
		if is_instance_valid(mi) and mi.material_overlay != base[mi]:
			left += 1
	print("SWL mesh %d | darbe surerken farkli %d | bittikten sonra kalan %d (beklenen 0)" % [base.size(), mid, left])
	get_tree().quit()
