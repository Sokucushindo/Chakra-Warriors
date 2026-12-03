extends Node
## Suna kulesi: sarmal merdiven kat çıkışları + makam kapısı görüntüleri (_tmp/suna_st/*.png)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(cam: Camera3D, eye: Vector3, at: Vector3, name: String) -> void:
	cam.global_position = eye
	cam.look_at(at, Vector3.UP)
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png("res://../_tmp/suna_st/" + name + ".png")


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "suna", "element": "futon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/suna_st"))
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"] and String(it.get("vid", "")) == "suna":
			dr = it
	print("SS kapi ", dr.get("room", "YOK"))
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(5.0)
	var I = Interiors.inst
	main.player.global_position = I.L(0, 4.7, 16.0 - 9.0)
	var cam := Camera3D.new()
	cam.fov = 70.0
	get_tree().current_scene.add_child(cam)
	cam.make_current()
	Hud.visible = false
	var FH := 4.6
	for lv in [1, 2]:
		var y: float = FH * float(lv)
		var a1 := deg_to_rad(222.0)
		var a2 := deg_to_rad(276.0)
		await _shot(cam, I.L(cos(a1) * 2.8, y - 0.6 + 1.6, 16.0 + sin(a1) * 2.8), I.L(cos(a2) * 5.5, y + 0.6, 16.0 + sin(a2) * 5.5), "d%d_basamaktan_cikis" % lv)
		await _shot(cam, I.L(cos(a2) * 8.0, y + 1.7, 16.0 + sin(a2) * 8.0), I.L(cos(a2) * 2.5, y, 16.0 + sin(a2) * 2.5), "e%d_kattan_merdiven" % lv)
	get_tree().quit()
