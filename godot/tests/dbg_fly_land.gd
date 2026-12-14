extends Node
## Kanatlı lanet mührü uçuşu: yere yakınken çift Ctrl iner mi, sonra Space ile yeniden havalanır mı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _press(pl, act: String) -> void:
	var ev = InputEventAction.new()
	ev.action = act
	ev.pressed = true
	pl._unhandled_input(ev)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(1.0)
	Buffs.add("juin2", 60.0, {})
	pl.set_meta("juin_wings_end", Game.now() + 60.0)
	pl.start_flight("juin", {"drain": 0.0, "speed": 18.0, "dur": 60.0, "name": "Lanetli Mühür kanatları"})
	await _w(1.0)
	var g = Game.ground_height(pl.global_position.x, pl.global_position.z)
	print("FL ucusta %s yukseklik %.2f" % [str(pl.is_flying()), pl.global_position.y - g])
	_press(pl, "leap")
	await _w(0.1)
	_press(pl, "leap")
	await _w(1.0)
	g = Game.ground_height(pl.global_position.x, pl.global_position.z)
	print("FL cift Ctrl sonrasi ucusta %s yukseklik %.2f grounded %s" % [str(pl.is_flying()), pl.global_position.y - g, str(pl.grounded)])
	pl.velocity.y = 8.0
	pl.grounded = false
	await _w(0.15)
	_press(pl, "jump")
	await _w(0.5)
	print("FL havada Space sonrasi ucusta %s kaynak %s" % [str(pl.is_flying()), pl.flight_source()])
	get_tree().quit()
