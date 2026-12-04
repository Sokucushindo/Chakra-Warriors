extends Node
## Rütbe kıyafeti köy denetimi (2026-12-05): her köyde chūnin + jōnin terfisinde verilen set, ayrıca eski kayıt düzeltmesi (Kusa'ya Konoha takımı)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "kusa"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": vid, "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	var pr: Dictionary = Game.profile
	Progress.promote(2)
	print("RS %s chunin -> %s" % [vid, Gear.equipped(pr, "set").get("id", "")])
	Progress.promote(3)
	print("RS %s jonin -> %s" % [vid, Gear.equipped(pr, "set").get("id", "")])
	# eski kayıt taklidi: Konoha chūnin takımı giyili, düzeltme bayrağı yok
	pr["rank"] = 2
	pr["flags"].erase("rank_outfit_minor_fix")
	Gear.grant(pr, "set_chunin", "set")
	Progress.ensure_rank_outfit()
	print("RS %s eski kayit -> %s" % [vid, Gear.equipped(pr, "set").get("id", "")])
	get_tree().quit()
