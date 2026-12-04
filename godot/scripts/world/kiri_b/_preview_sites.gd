extends RefCounted
## Önizleme sarmalayıcı (dbg_bld_preview BLD=kiri_b/_preview_sites): akademi, hastane, gözetleme kulesi, antrenman alanı yan yana
static func build(b, _x: float, _n: float, _dn: float) -> void:
	var v := {"id": "kiri", "name": "Kirigakure"}
	var par: Node = b.root.get_parent()
	var specs := [["academy", -42.0, 32.0, 0.0], ["hospital", 30.0, 32.0, 0.0], ["lookout", -42.0, -40.0, 0.0], ["training", 32.0, -40.0, 1.0]]
	for s in specs:
		var sb = Builder.new(par, b.origin.x + float(s[1]), -b.origin.z + float(s[2]), b.origin.y, "Onizleme_" + String(s[0]))
		sb.yoff = 0.0
		var arg = 0.0
		if float(s[3]) > 0.5:
			arg = func(_px: float, _pn: float) -> float:
				return 0.0
		load("res://scripts/world/kiri_b/%s.gd" % s[0]).build_site(sb, v, arg)
		if String(s[0]) == "academy":
			load("res://scripts/world/kiri_b/academy.gd").academy_gate(sb, 0.0, -16.0, 0.0, 3.6)
		sb.finish()
