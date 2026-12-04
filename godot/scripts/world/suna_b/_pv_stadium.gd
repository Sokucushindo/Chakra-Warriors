extends RefCounted
## önizleme sarmalayıcısı (BLD=suna_b/_pv_stadium): arena kdir 0 (Kage locası kuzeyde)
static func build(b, x: float, n: float, dn: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	load("res://scripts/world/suna_b/stadium.gd").build(b, 0.0, rng)
	var m = Stadium.kage_box("suna")
	print("BP kage_box %s koltuk %d" % [m != null, (m.get_meta("seats") as Array).size() if m else 0])
