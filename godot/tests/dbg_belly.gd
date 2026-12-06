extends Node
## Yandan göbek ölçümü (Discord 2026-12-06 "potbellies"): üst giysi çeşitleri yan yana, profil (dbg_outfit_parts vitrini kurgusu)
var main: Node
const STYLES := ["-", "tisort", "yakali_uzun", "uzun", "ceket", "kimono", "gi"]


func _ready() -> void:
	await get_tree().process_frame
	Menus.clear()
	main.world.env.time_of_day = 0.42
	var v = Game.village("konoha")
	var base = Game.from_map(Vector2(v["x"] + 20, v["y"] - 300))
	base.y = Game.terrain_height(base.x, base.z)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 40
	main.world.env.attach_post(cam)
	var sts: Array = STYLES
	if OS.get_environment("STY") != "":
		sts = Array(OS.get_environment("STY").split(","))
	var models = []
	for i in sts.size():
		var L := {}
		if sts[i].begins_with("s:"):
			Gear.preview_set_look(L, sts[i].substr(2))
		elif sts[i].begins_with("o:"):
			L["outer_style"] = sts[i].substr(2)
			L["outer"] = Color(0.08, 0.08, 0.09)
		elif sts[i] != "-":
			L["top_style"] = sts[i]
		if OS.get_environment("FAT") != "":
			L["fat"] = float(OS.get_environment("FAT"))
		var m = CharacterModel.new()
		main.add_child(m)
		m.setup(L)
		var p = base + Vector3((i - sts.size() * 0.5 + 0.5) * 0.95, 0, 0)
		p.y = Game.terrain_height(p.x, p.z)
		m.global_position = p
		m.rotation.y = PI * 0.5   # profil: yüz -x
		m.play("idle")
		models.append(m)
	cam.global_position = base + Vector3(0, 1.0, 6.4)
	cam.look_at(base + Vector3(0, 0.95, 0))
	await get_tree().create_timer(1.5).timeout
	for m in models:
		var si: int = m.skel.find_bone("Spine")
		print("BELLYS spine_scale=", m.skel.get_bone_pose_scale(si), " ov=", m.overlay.b_belly if m.overlay else null)
	await main.shot("belly_yan")
	for m in models:
		m.rotation.y = PI
	await get_tree().create_timer(0.5).timeout
	await main.shot("belly_on")
	get_tree().quit()
