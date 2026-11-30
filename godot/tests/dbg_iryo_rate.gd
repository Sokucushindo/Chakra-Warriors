extends Node
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	var M = LazyFx.g("Mastery")
	var by := {}
	for id in Data.jutsu:
		var j: Dictionary = Data.jutsu[id]
		if j.has("virtual"):
			continue
		var br: String = M.branch_of(j)
		if not by.has(br):
			by[br] = []
		by[br].append([id, float(j.get("cooldown", j.get("cd", 0.0))), int(j.get("tier", 2)), String(j.get("learn", ""))])
	for br in by:
		var l: Array = by[br]
		var free: Array = l.filter(func(x): return not (String(x[3]).begins_with("eye") or String(x[3]).begins_with("beast") or String(x[3]).begins_with("sage")))
		var cds: Array = free.map(func(x): return x[1])
		cds.sort()
		var low: Array = free.filter(func(x): return int(x[2]) <= 2)
		print("IR %s: toplam %d, erişilebilir %d, düşük rütbe %d, en kısa bekleme %s" % [br, l.size(), free.size(), low.size(), str(cds.slice(0, 5))])
		if br == "iryo":
			for x in l:
				print("IR   iryo: %s cd=%.0f tier=%d learn=%s" % x)
	get_tree().quit()
