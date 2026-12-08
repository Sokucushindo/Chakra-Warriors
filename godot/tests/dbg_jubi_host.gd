extends Node
## On Kuyruk: Kurama oyuncunun içinde + 8 canavar kapta → Gedō Mazō çağır → heykelin dibinde F binmek yerine diriltiyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Gear.grant(Game.profile, "goz_rinnegan", "sag_goz", null, null, {"lvl": 3, "origin": "uyanis"})
	if not "kuchiyose_gedo_mazo" in Game.profile["learned"]:
		Game.profile["learned"].append("kuchiyose_gedo_mazo")
	TailedBeasts.make_jinchuriki("kurama", true)
	for id in WorldJubi.NINE:
		if id != "kurama":
			TailedBeasts.beasts()[id] = {"state": "sealed_jar", "trust": 0.0}
	Hud.close_dialog()
	print("JH toplanan=", WorldJubi.gathered().size(), " dirilir mi=", WorldJubi.can_revive(), " içimde=", TailedBeasts.held())
	pl.chakra = pl.max_chakra
	if not pl.combat.modes.eyes.active:
		pl.combat.modes.eyes.toggle()
	await _w(1.0)
	pl.chakra = pl.max_chakra
	PathJutsu.get_pinst().p_kuchiyose_gedo_mazo(pl, null)
	await _w(7.0)
	var w = GedoWalker.active
	print("JH heykel=", w != null and is_instance_valid(w), " uzaklık=", snappedf(Vector2(pl.global_position.x - w.g.global_position.x, pl.global_position.z - w.g.global_position.z).length(), 0.1) if w else -1.0, " diriltme kaydı=", w.g.has_meta("revive") if w else false)
	var ev = InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	main._route(ev)
	await _w(3.0)
	print("JH F sonrası: binildi=", w != null and is_instance_valid(w) and w.rider != null, " aşama=", WorldJubi.stage(), " On Kuyruk=", is_instance_valid(WorldJubi.actor), " içimde=", TailedBeasts.held(), " jin=", Game.profile.get("jinchuriki", ""), " kurama durumu=", TailedBeasts.beasts()["kurama"]["state"])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
