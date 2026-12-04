extends RefCounted
## Önizleme sarmalayıcı (dbg_bld_preview BLD=kiri_b/_preview_stadium): Kiri arenası, Kage locası kuzeyde (kdir 0)
static func build(b, _x: float, _n: float, _dn: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	load("res://scripts/world/kiri_b/stadium.gd").build(b, float(OS.get_environment("KDIR")) if OS.get_environment("KDIR") != "" else 0.0, rng)
	var m = Stadium.kage_box("kiri")
	print("BP kage_box ", m, " ", m.global_position if m else Vector3.ZERO, " koltuk ", m.get_meta("seats") if m else [])
