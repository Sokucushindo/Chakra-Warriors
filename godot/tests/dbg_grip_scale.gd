extends Node
## El %10 küçüldü: elde tutulan silahın dünya ölçeği ve tutuş noktası değişmedi mi (HAND_K telafisi)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Gear.grant(Game.profile, "tanto", "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await _w(1.5)
	pl.model.set_drawn(true, false)
	await _w(1.0)
	await get_tree().process_frame
	for w in pl.model.weapons:
		var n = w.get("node")
		if n is Node3D and is_instance_valid(n):
			var hp: Vector3 = pl.model.skel.global_transform * pl.model.skel.get_bone_global_pose(pl.model.skel.find_bone("RightHand")).origin
			print("GRIP silah=", w.get("id"), " dünya ölçeği=", n.global_transform.basis.get_scale(), " ele uzaklık=", snappedf(n.global_position.distance_to(hp), 0.001))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
