extends Node
## Arkadaşın kaydı (slot 8): kaçak, gece, kendi evine kapıdan gir, 25 sn bekle — çökme yeniden üretimi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	await main.load_slot(8)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	print("FH kacak %s koy %s" % [str(Orgs.is_rogue()), Game.profile.get("village", "")])
	if Interiors.inst and Interiors.inst.inside != "":
		print("FH icerde basladi %s" % Interiors.inst.inside)
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.92
	var door = null
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "home_player":
			door = it
	if door == null:
		print("FH ev kapisi yok")
		get_tree().quit()
		return
	print("FH kapi %s" % str(door["pos"]))
	pl.global_position = door["pos"] + Vector3(0, 0.5, 2.5)
	pl.reset_physics_interpolation()
	await _w(8.0)
	Hud.close_dialog()
	print("FH eve giriyor")
	Progress.interact(door)
	for k in 25:
		await _w(1.0)
		print("FH %d sn icerde %s kisi %d" % [k, Interiors.inst.inside, Interiors.inst.npcs.size()])
	print("FH bitti")
	get_tree().quit()
