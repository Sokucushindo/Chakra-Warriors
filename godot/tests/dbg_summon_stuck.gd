extends Node
## Dev yılan çağrısı oyuncunun TAM ÜSTÜNE doğar: oyuncu gövdenin içinde sıkışmamalı, yürüyüp çıkabilmeli (SST satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	var v = Game.village("konoha")
	pl.respawn(Game.from_map(Vector2(v["x"] + 2600.0, v["y"] + 600.0)))
	await get_tree().create_timer(2.0).timeout
	var tiers: Dictionary = Contracts.DEFS["yılan"]["tiers"]
	var ti: int = tiers.keys().max()
	var s = Summon.new()
	s.contract = "yılan"
	s.tier = ti
	s.def = tiers[ti]
	s.owner_f = pl
	s.team = pl.team
	get_tree().current_scene.add_child(s)
	s.global_position = pl.global_position
	s.life = 999.0
	await get_tree().create_timer(1.5).timeout
	print("SST cagri boy %.1f yaricap %.1f kati parca %d | oyuncu icinde=%s hayalet=%s" % [s.height, s.radius, s._solids.size(), s._inside(pl), s._ghost.has(pl)])
	var p0: Vector3 = pl.global_position
	var dir := Vector3(1, 0, 0)
	for k in 120:   # 2 sn boyunca dışarı yürü (oyuncu girişi yerine hız)
		pl.velocity.x = dir.x * 9.0
		pl.velocity.z = dir.z * 9.0
		await get_tree().physics_frame
	var moved: float = Vector2(pl.global_position.x - p0.x, pl.global_position.z - p0.z).length()
	await get_tree().create_timer(1.0).timeout
	print("SST 2 sn yurudu (beklenen ~18): %.1f m | simdi icinde=%s hayalet=%s" % [moved, s._inside(pl), s._ghost.has(pl)])
	get_tree().quit()
