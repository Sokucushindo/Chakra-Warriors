extends Node
## Discord 2026-12-14: Akatsuki lideri (gözüyle canavar bağlamış) kendi örgütünden kovuldu, mağaraya giremedi
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	var WA = WorldAkatsuki
	print("AL var=%s uye=%s lider=%s" % [str(WA.exists()), str(WA.player_in()), str(WA.D().get("leader", ""))])
	if not WA.exists():
		Cheats.give_eye(5, 2, 0)
		Aging.set_years(Game.profile, 30.0)
		WA.found_by_player()
	if not WA.exists():
		print("AL kurulamadi yas=%.0f" % Aging.player_years())
		get_tree().quit()
		return
	if String(WA.D().get("leader", "")) != "player":
		WA._take_lead()
	Game.profile["beast_ms"] = ["kurama"]
	for i in 3:
		WA._rule_t = 0.0
		WA.tick(0.5)
	print("AL lider+canavar: uye=%s lider=%s traitor=%s" % [str(WA.player_in()), str(WA.D().get("leader", "")), str(WA.D().get("traitor", false))])
	# v0.610'da kovulmuş lider durumu
	var d = WA.D()
	d["slots"][0] = ""
	d["me"] = {}
	d["traitor"] = true
	Exams.flags()["akatsuki_member"] = false
	print("AL kovulmus: uye=%s" % str(WA.player_in()))
	for i in 3:
		WA._rule_t = 0.0
		WA.tick(0.5)
	print("AL onarim: uye=%s lider=%s traitor=%s flag=%s" % [str(WA.player_in()), str(WA.D().get("leader", "")), str(WA.D().get("traitor", false)), str(Exams.flags().get("akatsuki_member", false))])
	# lider olmayan üye + jinchūriki yine kovulur
	get_tree().quit()
