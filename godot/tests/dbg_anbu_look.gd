extends Node
## Kage makamı ANBU'su köye özgü mü: Interiors.anbu_look(.., vid) her köyde set + maske (2026-12-05)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	for vid in ["konoha", "suna", "kiri", "kumo", "iwa", "kusa", "ame", "oto", "taki", "yu", "shimo", "tani"]:
		var out := []
		for i in 2:
			var lk: Dictionary = Interiors.anbu_look("anbu_kedi", absi(hash(vid)) + i * 2, vid)
			out.append("%s/%s" % [lk.get("set_id", "-"), lk.get("face_style", "-")])
		print("AL %s :: %s" % [vid, ", ".join(out)])
	get_tree().quit()
