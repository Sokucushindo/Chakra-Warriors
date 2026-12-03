extends Node
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	Lang.apply("en")
	await get_tree().process_frame
	for s in ["Kule Muhafızı", "KULE MUHAFIZI", "Konuş: Kule Muhafızı", "Kule Muhafızı (ANBU)", Lang.upper("Kule Muhafızı"), "Muhafız", "Kule"]:
		print("LG [%s] -> [%s] | tr [%s]" % [s, Lang.t(s), tr(s)])
	get_tree().quit()
