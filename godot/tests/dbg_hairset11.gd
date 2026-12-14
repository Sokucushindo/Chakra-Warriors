extends Node
## Discord 2026-12-14 hauw: Saç Takımı 11 arkadan saydam mı?
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	Menus.clear()
	var VF = load("res://scripts/actors/vroid_face.gd")
	var v = Game.village("konoha")
	var base = Game.from_map(Vector2(v["x"] + 20, v["y"] - 300))
	base.y = Game.terrain_height(base.x, base.z)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	for nm in ["011"]:
		var m = CharacterModel.new()
		main.add_child(m)
		m.setup({"gender": "m", "hair_style": VF.hair_set(nm), "hair": Color(0.08, 0.08, 0.1), "band": null})
		m.global_position = base
		m.play("idle")
		await get_tree().create_timer(1.0).timeout
		var k = 0
		for off in [Vector3(0, 1.75, -1.0), Vector3(0.9, 1.7, -0.6), Vector3(0, 2.3, -0.5), Vector3(0, 1.65, 1.0)]:
			cam.global_position = base + off
			cam.look_at(base + Vector3(0, 1.58, 0))
			await get_tree().create_timer(0.3).timeout
			await main.shot("hs_%s_%d" % [nm, k])
			k += 1
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			print("MI ", mi.name, " vis=", mi.visible, " aabb=", mi.get_aabb().size)
		for mi in m.find_children("VHair", "MeshInstance3D", true, false):
			mi.visible = false
		cam.global_position = base + Vector3(0, 1.65, 1.0)
		cam.look_at(base + Vector3(0, 1.58, 0))
		await get_tree().create_timer(0.3).timeout
		await main.shot("hs_%s_nohair" % nm)
		m.queue_free()
		await get_tree().process_frame
	get_tree().quit()
