extends Node
## Can darbe dışı yoldan (zehir, bedel) 0'a inince ölüm sahnesi başlar ve hastanede uyanılır mı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var p0: Vector3 = pl.global_position
	pl.hp = 0.0   # zehir / bedel gibi: hasar işlevinden geçmeden
	var seen := false
	for i in 14:
		await _w(1.0)
		seen = seen or is_instance_valid(DeathScene.cur)
		print("DOT t=%d hp=%.0f sahne=%s dying=%s anim=%s" % [i + 1, pl.hp, is_instance_valid(DeathScene.cur), pl.has_meta("dying"), pl.model.current])
	print("DOT SONUC sahne_basladi=%s hp=%.0f yer_degisti=%.0f m" % [seen, pl.hp, pl.global_position.distance_to(p0)])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
