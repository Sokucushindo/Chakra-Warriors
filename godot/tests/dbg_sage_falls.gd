extends Node
## Discord: Gizli Şelale sennin eğitimi sayacı 1/3'te takılıyor (kurbağa sözleşmesi yokken). C basılı tutup %85-100'de bırakmayı 3 kez dener.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	print("SF sözleşmeler=", Game.profile.get("contracts", {}).keys())
	var m = pl.combat.modes
	m.start_sage_training("kurbağa")
	for k in 3:
		Input.action_press("charge")
		for i in 900:
			await get_tree().physics_frame
			if m.train_energy >= 0.9:
				break
		print("SF enerji bırakmadan önce=", snappedf(m.train_energy, 0.01))
		Input.action_release("charge")
		await get_tree().physics_frame
		await get_tree().physics_frame
		print("SF deneme ", k + 1, ": eğitimde=", m.training, " sayaç=", Game.profile.get("sage_free", {}).get("kurbağa", {}).get("sage_trials", -1), " sage=", "sage" in Game.profile["skills"])
		await _w(0.3)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
