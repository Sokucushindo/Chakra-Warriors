extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/gd_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = ""
	d["slots"] = []
	WorldAkatsuki.world_tick()
	var hid := String(Game.profile.get("aka_heir", ""))
	var h: Dictionary = WorldPeople.get_p(hid)
	print("GD yetim=", h.get("name", "-"), " göz=", h.get("eye"), " yaş=%.1f" % Aging.person_years(h) if not h.is_empty() else "", " köy=", h.get("village"), " örgüt var=", WorldAkatsuki.exists())
	# Amegakure meydanı
	var v: Dictionary = Game.village("ame")
	var at: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	main.player.respawn(Missions.open_ground(at + Vector3(8, 0, 4), 20.0))
	await _w(6.0)
	var n = WorldAkatsuki.heir_node
	print("GD yetim sahnede=", is_instance_valid(n))
	if is_instance_valid(n):
		var to: Vector3 = n.global_position - main.player.global_position
		main.player.global_position = n.global_position - to.normalized() * 3.0
		main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
		await _w(2.0)
		await _shot("yetim")
		# dövüş: saldır, can %55 -> Gedō Mazō
		main.player.max_hp = 4000.0
		main.player.hp = 4000.0
		var e = LazyFx.g("Crime").inst().attack(n)
		await _w(1.0)
		print("GD yetim düşman=", e != null, " jutsu=", e.arch.get("jutsu") if e else [])
		if e:
			e.hp = e.max_hp * 0.55
			var t := 0.0
			var seen := false
			while t < 25.0:
				await _w(0.5)
				t += 0.5
				var g = get_tree().current_scene.find_children("*", "GedoMazo", true, false)
				if not seen and (String(e.get_meta("cast_id", "")) == "kuchiyose_gedo_mazo" or not g.is_empty()):
					seen = true
					print("GD Gedō çağrıldı t=%.1f" % t)
					await _w(3.5)
					main.player.yaw = rad_to_deg(atan2(-(e.global_position - main.player.global_position).x, -(e.global_position - main.player.global_position).z))
					await _w(0.5)
					await _shot("dovus_gedo")
			print("GD dövüş sonu: oyuncu can=%.0f/%.0f yetim can oran=%.2f gedo görüldü=%s" % [main.player.hp, main.player.max_hp, e.hp / e.max_hp if is_instance_valid(e) else -1.0, seen])
			if is_instance_valid(e):
				e.queue_free()
	# boş mağara + çağırma
	Game.profile["level"] = 300
	var gp: Vector3 = AkatsukiCave.gate_pos()
	main.player.respawn(Missions.open_ground(gp, 8.0))
	await _w(6.0)
	var en: Array = Interact.items.filter(func(it): return String(it.get("room", "")) == "akatsuki_cave")
	print("GD boş mağara girişi=", en.size())
	var to2: Vector3 = WorldAkatsuki.cave_pos() - main.player.global_position
	main.player.yaw = rad_to_deg(atan2(-to2.x, -to2.z))
	await _w(1.0)
	await _shot("bos_disari")
	Interiors.inst.enter(en[0])
	await _w(5.0)
	var sm: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) == "gedo_summon")
	print("GD çağırma noktası=", sm.size(), " heykel=", is_instance_valid(AkatsukiCave.statue))
	AkatsukiCave.summon(Interiors.inst)
	print("GD Rinnegan'sız: ", Hud.last_dialog.substr(0, 70))
	Hud.close_dialog()
	LazyFx.g("Gear").grant(Game.profile, "goz_rinnegan", "sag_goz")
	LazyFx.g("Gear").grant(Game.profile, "goz_rinnegan", "sol_goz")
	print("GD has rinnegan=", Progress.has_eye("rinnegan"))
	main.player.max_chakra = 2500.0
	main.player.chakra = 2500.0
	main.player.global_position = Interiors.inst.L(0, 0.2, AkatsukiCave.STATUE_D - 40.0)
	main.player.yaw = 0.0
	AkatsukiCave.summon(Interiors.inst)
	await _w(3.0)
	await _shot("cagirma")
	await _w(5.0)
	print("GD örgüt=", WorldAkatsuki.exists(), " lider oyuncu=", WorldAkatsuki.player_leads(), " heykel=", is_instance_valid(AkatsukiCave.statue), " pano=", Interact.items.filter(func(it): return String(it.get("kind", "")) in ["aka_panel", "aka_leader"]).size())
	await _shot("heykel")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
