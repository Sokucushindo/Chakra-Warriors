extends Node
## Cephe (Discord olabluuur/qweqweqwe.png): Konoha–Suna savaşı ilan et, cephe köyünün merkezine ve kampa ışınlan;
## kamp + çatışma kuruluyor mu. Görev açıkken de dene (MIS=1). Çıktı "WF ..." satırları; OUT verilirse görüntü.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = main.player
	for i in 40:
		if WorldPeople.data().get("init", false):
			break
		await get_tree().create_timer(0.5).timeout
	WorldRelations.declare_war("konoha", "suna")
	var k = WorldRelations.key("konoha", "suna")
	var w: Dictionary = WorldRelations.D()["war"].get(k, {})
	var fr := String(w.get("front", ""))
	var vf: Dictionary = Game.village(fr)
	var c: Vector3 = LazyFx.g("WarFront").center_of(k)
	var fc := Game.from_map(Vector2(float(vf["x"]), float(vf["y"])))
	print("WF savaş=%s cephe=%s köy_r=%.0f merkez=%s kamp=%s uzaklık=%.0f m" % [k, fr, float(vf.get("r", 0)), str(Vector3i(fc)), str(Vector3i(c)), Vector2(c.x - fc.x, c.z - fc.z).length()])
	print("WF insan konoha=%d suna=%d" % [WorldRelations._people("konoha", 1).size(), WorldRelations._people("suna", 1).size()])
	if OS.has_environment("MIS"):
		Hud.close_dialog()
		print("WF görev açık mı: ", not Missions.active().is_empty(), " quiet=", Missions.quiet())
	for spot in [["köy_merkezi", fc], ["kamp", c]]:
		var p: Vector3 = spot[1]
		pl.respawn(Vector3(p.x, Game.ground_height(p.x, p.z) + 1.0, p.z))
		await get_tree().create_timer(6.0).timeout
		var cur: Dictionary = LazyFx.g("WarFront").cur
		var na := 0
		var nb := 0
		if not cur.is_empty():
			na = (cur["nodes"]["konoha"] as Array).size()
			nb = (cur["nodes"]["suna"] as Array).size()
		print("WF %s: cephe kuruldu=%s konoha=%d suna=%d quiet=%s" % [spot[0], str(not cur.is_empty()), na, nb, Missions.quiet()])
	if OS.has_environment("OUT"):
		await get_tree().create_timer(8.0).timeout
		pl.yaw = 0.0
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
