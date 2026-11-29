extends Node
## Yok edilen köyü yeniden kuran kaçak: parayı verince kaçaklık kalkar, köy onun olur; köy tamamlanınca köydeyse Kage töreni
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Kurucu", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var VF = LazyFx.g("VillageFall")
	Orgs._defect_apply()
	await _w(0.5)
	VF.destroy("suna")
	await _w(1.0)
	Game.profile["ryo"] = 999999
	print("FKG önce: kaçak=", Orgs.is_rogue(), " köy=", Progress.home(), " suna yıkık=", VF.down("suna"))
	VF.rebuild("suna")
	await _w(0.5)
	print("FKG kurunca: kaçak=", Orgs.is_rogue(), " köy=", Progress.home(), " yıkık=", VF.down("suna"), " ödül=", Orgs.state().get("bounty"))
	Game.profile["clock"] = float(VF.rec("suna").get("done_at", 0.0)) + 5.0
	Hud.close_dialog()
	pl_to_suna()
	await _w(3.0)
	for i in 12:
		await _w(1.0)
		if Kage.is_kage():
			break
	print("FKG tamamlanınca: crowned=", VF.rec("suna").get("crowned", false), " tören=", is_instance_valid(Ceremony.cur), " Kage=", Kage.is_kage(), " rütbe=", Game.profile.get("rank"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
func pl_to_suna() -> void:
	var c: Vector3 = LazyFx.g("VillageFall").center("suna")
	main.player.respawn(c + Vector3(6, 0, 6))
