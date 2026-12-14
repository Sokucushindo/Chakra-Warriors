extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	await main.load_slot(8)
	await _w(4.0)
	for rel in ["anne", "baba"]:
		var id = LazyFx.g("Kin").id_of(rel)
		Game.profile.erase("waypoint")
		LazyFx.g("Friends").show_on_map(id)
		print("FM %s %s ok %s kapi %s" % [rel, id, str(Game.profile.get("waypoint", "yok")), str(HomeLife.door_pos())])
	get_tree().quit()
