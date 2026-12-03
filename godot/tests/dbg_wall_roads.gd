extends Node
## Yolların sur çizgisini kestiği açılar ve en yakın kapı (WRX satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	for vid in ["konoha", "suna", "kiri", "kumo", "iwa", "kusa"]:
		var v = Game.village(vid)
		if v == null or v.is_empty():
			continue
		var c := Vector2(v["x"], v["y"])
		var r := float(v["r"])
		var gates: Array = v.get("gates", [])
		print("WRX %s r %.0f kapilar %s" % [vid, r, str(gates)])
		for ri in Game.roads.size():
			var rd: Dictionary = Game.roads[ri]
			var pts: PackedVector2Array = rd["pts"]
			for i in pts.size() - 1:
				var a: Vector2 = pts[i]; var e: Vector2 = pts[i + 1]
				var da := a.distance_to(c) - r; var de := e.distance_to(c) - r
				if signf(da) == signf(de):
					continue
				var t := da / (da - de)
				var x := a.lerp(e, t)
				var ang := fposmod(rad_to_deg(atan2(x.x - c.x, x.y - c.y)), 360.0)
				var bd := 999.0
				for g in gates:
					bd = minf(bd, absf(fposmod(ang - float(g) + 180.0, 360.0) - 180.0))
				print("WRX   %s yol#%d %s %s-%s aci %.1f en_yakin_kapi %.1f" % [vid, ri, rd["kind"], rd["a"], rd["b"], ang, bd])
	get_tree().quit()
