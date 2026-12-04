extends Node
## Kiri 2B harita dökümü (köy yerel x doğu, n kuzey) -> _tmp/kiri/map.json : köy verisi, kapılar, yapı alanları, arazi yüksekliği
## ızgarası (20 m), sokaklar. MAPONLY=1 köy kurmadan (oyun başlatmadan yalnız veri).
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var v = Game.village("kiri")
	var vc = Vector2(float(v["x"]), float(v["y"]))
	var out := {"v": v}
	var sites: Dictionary = LazyFx.g("BuildVillageStory")._sites(v)
	var sl := {}
	for k in sites:
		var s: Vector2 = sites[k]
		sl[k] = [s.x - vc.x, s.y - vc.y]
	out["sites"] = sl
	var grid: Array = []
	var R := 1400.0
	var st := 20.0
	var n := -R
	while n <= R:
		var row: Array = []
		var x := -R
		while x <= R:
			row.append(snappedf(Game.terrain_height(vc.x + x, -(vc.y + n)) - float(v["base"]), 0.1))
			x += st
		grid.append(row)
		n += st
	out["grid"] = grid
	out["step"] = st
	out["R"] = R
	var roads: Array = []
	for rd in Game.roads:
		var pts: PackedVector2Array = rd["pts"]
		var near = false
		var arr: Array = []
		for pp in pts:
			var lp = pp - vc
			arr.append([snappedf(lp.x, 0.1), snappedf(lp.y, 0.1)])
			if lp.length() < 1400.0:
				near = true
		if near:
			roads.append({"kind": rd["kind"], "pts": arr})
	out["roads"] = roads
	var f := FileAccess.open("res://../_tmp/kiri/map.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("KMAP ok sites=", sl, " gates=", v.get("gates"))
	get_tree().quit()
