extends Node
## Alt-tab kafa çökmesi (2026-12-06, qwe.png): pencere arka plandayken oyun 10 FPS'e iner. Oyuncu Ō-Kama ile savaş duruşunda;
## önce 60 FPS, sonra 10 FPS (arka plan), sonra yine 60. Her 0.25 sn kafa-kalça yüksekliği (BoneAttachment, son poz) +
## kemik başına dinlenmeden sapma açısı. Çıktı "ALT <fps> ..." / "ALTB ..."; OUT verilirse alt_<n>.jpg. OFF=dangle,overlay,ik ile sistem kapat.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var wid := OS.get_environment("W") if OS.get_environment("W") != "" else "kama"
	if wid != "none":
		Gear.grant(Game.profile, wid, "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.5).timeout
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
	if OS.get_environment("FIGHT") != "0":
		pl.fight_until = Game.now() + 999.0
	var sk: Skeleton3D = pl.model.skel
	var at := {}
	var names := ["Head", "Neck", "Chest", "Hips", "Spine", "UpperChest"]
	for b in names:
		if sk.find_bone(b) < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.bone_name = b
		sk.add_child(ba)
		at[b] = ba
	var out := OS.get_environment("OUT")
	var n := 0
	for ph in [[60, 3.0], [10, 8.0], [60, 4.0]]:
		Engine.max_fps = ph[0]
		var el := 0.0
		var nxt := 0.0
		while el < ph[1]:
			await get_tree().process_frame
			el += get_process_delta_time()
			if el >= nxt:
				nxt += 0.25
				var hh: float = at["Head"].global_position.y - at["Hips"].global_position.y
				var nc: float = at["Neck"].global_position.distance_to(at["Chest"].global_position)
				var ang := ""
				for pr in [["Hips", "Spine"], ["Spine", "Chest"], ["Chest", "UpperChest"], ["UpperChest", "Neck"], ["Chest", "Neck"], ["Neck", "Head"]]:
					if not at.has(pr[0]) or not at.has(pr[1]):
						continue
					var rel: Basis = at[pr[0]].global_basis.orthonormalized().inverse() * at[pr[1]].global_basis.orthonormalized()
					var lp: Vector3 = at[pr[0]].global_basis.orthonormalized().inverse() * (at[pr[1]].global_position - at[pr[0]].global_position)
					ang += " %s=%.0f/%.2f" % [pr[1], rad_to_deg(Quaternion(rel).get_angle()), lp.length()]
				print("ALT %d %.2f kafa_kalca=%.3f boyun_gogus=%.3f |%s" % [ph[0], el, hh, nc, ang])
				if out != "" and int(el * 4.0) % 8 == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg(out + "/alt_%02d.jpg" % n, 0.7)
					n += 1
	get_tree().quit()
