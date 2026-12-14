extends Node
## Discord 2026-12-14 "iki gözde Ebedi Mangekyō var ama Susanoo 3'te kaldı": gözlerin her geliş yolunda kademe sınırı
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	var pr = Game.profile
	var G = LazyFx.g("Gear")
	var E = Eyes
	var S = load("res://scripts/combat/susanoo.gd")
	var show = func(tag: String):
		var r = G.equipped(pr, "sag_goz")
		var l = G.equipped(pr, "sol_goz")
		print("ST %s sag=%s sol=%s max_tier=%d mastery=%.0f" % [tag, str(r.get("id", "-")), str(l.get("id", "-")), S.max_tier(pr), float(S.config(pr).get("mastery", 0.0))])
	show.call("bas")
	# 1) hile: iki göz EMS
	Cheats.give_eye(4, 2, 0)
	show.call("hile EMS iki")
	# 2) MS iki göz + kavanozdaki MS'ler nakil
	Cheats.give_eye(3, 2, 1)
	show.call("hile MS iki")
	for side in ["sag_goz", "sol_goz"]:
		var uid = G.grant(pr, "goz_mangekyo", "", null, null, {"lvl": 3, "origin": "nakil", "ms_style": "itachi"})
		E.transplant(pr, uid, side)
		show.call("nakil " + side)
	S.config(pr)["mastery"] = 5169.0
	show.call("ustalik 5169")
	print("ST adimlar %s" % str(S.MASTERY_STEPS))
	get_tree().quit()
