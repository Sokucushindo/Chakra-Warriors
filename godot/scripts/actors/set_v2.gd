extends RefCounted
## Hazır setlere özel 3B ayrıntılar: look["set_id"] kayıtlıysa kıyafet kurulduktan sonra çalışır
const EL = preload("res://scripts/actors/set_el.gd")   # elle modellenmiş setler önce
const PARTS := [preload("res://scripts/actors/set_v2_a.gd"), preload("res://scripts/actors/set_v2_b.gd"), preload("res://scripts/actors/set_v2_c.gd"), preload("res://scripts/actors/set_v2_d.gd"), preload("res://scripts/actors/set_v2_e.gd")]


static func build(m, g: Dictionary) -> void:
	var sid = m.look.get("set_id")
	if sid == null or String(sid) == "":
		return
	if EL.has(String(sid)):
		# yeni model açıkken (varsayılan) set yeni bedenin ölçüsünden ayrıca kurulur (proto_body._wear_set); eski bedenin kıyafeti
		# kurulup hemen gizleniyordu: her kişide çift yükleme, pakette 1.4 GB kullanılmayan kayıt (2026-12-12)
		if EL.tag == "" and load("res://scripts/actors/proto_body.gd").mode != 0 and not load("res://scripts/actors/proto_body.gd").head_only and OS.get_environment("PB_OLDSET") == "":
			return
		EL.build(m, String(sid), g)
		return
	for p in PARTS:
		if String(sid) in p.SETS:
			p.build(m, String(sid), g)
			return
