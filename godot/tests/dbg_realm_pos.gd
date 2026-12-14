extends Node
## Gizli sözleşme diyarlarının gerçek yeri: en yakın köy / yer işareti ve yönü (Trello tarifi için)
var main: Node
func _dir(dx: float, dy: float) -> String:
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	var a := fposmod(rad_to_deg(atan2(dx, dy)), 360.0)
	return names[int((a + 22.5) / 45.0) % 8]
func _ready() -> void:
	await get_tree().process_frame
	for id in ["kurbağa", "yılan", "sümüklü"]:
		var p: Vector3 = ContractRealms.realm_pos(id)
		var m := Vector2(p.x, -p.z)
		var best := []
		for v in Game.world_info["villages"]:
			var vm := Vector2(float(v["x"]), float(v["y"]))
			best.append([vm.distance_to(m), String(v.get("name", v["id"])), _dir(m.x - vm.x, m.y - vm.y)])
		for l in Game.world_info.get("landmarks", []):
			var lm := Vector2(float(l["x"]), float(l["y"]))
			best.append([lm.distance_to(m), "LM " + String(l.get("name", l["id"])), _dir(m.x - lm.x, m.y - lm.y)])
		best.sort_custom(func(a, b): return a[0] < b[0])
		print("RP %s map=(%d,%d) h=%.0f bolge=%s yakin=%s" % [id, int(m.x), int(m.y), p.y, Game.region_name(p), str(best.slice(0, 4))])
	get_tree().quit()
