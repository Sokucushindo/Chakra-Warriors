extends Node
## Discord: duvarda chakra doldurduktan sonra eller mühürde takılı (WC satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(9.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = Game.player
	var pc = pl.combat
	for on_wall in [false, true]:
		Input.action_press("charge")
		for k in 40:
			if on_wall:
				pl.wall_n = Vector3(0, 0, 1)
			await get_tree().physics_frame
		var during = float(pl.model.overlay.targets.get("cast", 0.0))
		Input.action_release("charge")
		for k in 20:
			if on_wall:
				pl.wall_n = Vector3(0, 0, 1)
			await get_tree().physics_frame
		print("WC duvar=%s: dolarken cast=%.1f eylem=%s | birakinca cast=%.1f eylem='%s'" % [on_wall, during, "charge", float(pl.model.overlay.targets.get("cast", 0.0)), pc.action])
	get_tree().quit()
