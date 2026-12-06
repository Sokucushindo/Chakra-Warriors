extends RefCounted
## Köyün düşünce halk kampı (2026-12-06, Discord iyifiqirovic.png + kullanıcı: "köy yıkılınca oyuncuya ne olur"; karar: kanon
## Pain saldırısı sonrası Konoha gibi). Oyuncunun KENDİ köyünü bir başkası (NPC saldıran / canavar) yok edince oyuncu kaçak
## OLMAZ: köy harabedir, sağ kalanlar köyün kapısının dışında çadır kampı kurar. Kampta ateş başında oturan, gezinen gerçek köy
## halkı, uyuyabileceğin çadır (evin yıkıldı) ve köyün kenarında enkaz yığınları vardır: her yığını kaldırmak yeniden yapımı öne
## çeker. Yeni Kage kampta seçilir. Üç yol (bir kez sorulur): kampta kal / müttefik köye sığınmacı olarak geç / kendi isteğinle
## kaçak ol. Kampta kalınca köy CAMP_REGROW sonra (enkazla daha erken) VillageFall'ın yeniden kurma yoluyla dışından içine kurulur.
## Kayıt: Game.profile["fall_home"] = {vid, t, choice, help, cleared, by, asked}
const CAMP_REGROW := 450.0   # kampta: 1 yıl (dünya saati sn); kampsız (VillageFall.NPC_REGROW) 2 yıl
const HELP := 40.0           # her enkaz yığını yeniden yapımı bu kadar öne çeker
const PILES := 8

static var _node: WeakRef = null
static var _ask_cd := 0.0


static func fh() -> Dictionary:
	return Game.profile.get("fall_home", {}) if not Game.profile.is_empty() else {}


## Bu köy halkı şu an kampta mı (VillageFall sağ kalanları başka köylere dağıtmaz, kendi yeniden kurma sayacını işletmez)
static func holds(vid: String) -> bool:
	var f := fh()
	return not f.is_empty() and String(f.get("vid", "")) == vid and String(f.get("choice", "")) in ["", "camp"]


static func on_home_fallen(vid: String, by: String) -> void:
	Game.profile["fall_home"] = {"vid": vid, "t": Aging.clock(), "choice": "", "help": 0.0, "cleared": 0, "by": by, "asked": false}
	var vn := WorldPeople.vname(vid)
	# yeni Kage kampta seçilir (oyunun Kage halef sistemi); köy kurulunca yeniden seçim olmaz
	VF().rec(vid)["camp_kage"] = true
	Kage.succeed(vid, "köyün yıkılışından sonra kampta seçildi")
	var cp := camp_pos(vid)
	Game.profile["waypoint"] = [cp.x, cp.y, cp.z, Lang.t("Sağ kalanların kampı")]
	Game.profile["track"] = "waypoint"
	Hud.banner(Lang.t("%s DÜŞTÜ") % vn.to_upper(), Lang.t("%s köyü yerle bir etti. Sağ kalanlar kapının dışında kamp kurdu; yeni Kage: %s.") % [by, Kage.kage_name(vid)], Color(1.0, 0.45, 0.3))
	LazyFx.g("Journal").add(Lang.t("%s köyümü yerle bir etti. Sağ kalanlarla kapının dışındaki kampa sığındık.") % by, "milestone")


static func VF():
	return LazyFx.g("VillageFall")


## Kamp: köy kapısının dışında, köy yarıçapının biraz ötesinde açık arazi
static func camp_pos(vid: String) -> Vector3:
	var f := fh()
	if f.has("cp"):
		var a: Array = f["cp"]
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	var v: Dictionary = Game.village(vid)
	var gates: Array = v.get("gates", [180.0])
	var g := deg_to_rad(float(gates[0])) if not gates.is_empty() else 0.0
	var c := Vector2(float(v["x"]), float(v["y"])) + Vector2(sin(g), cos(g)) * (float(v["r"]) * 1.02 + 55.0)   # yıkıntının hemen dışı
	var p: Vector3 = Missions.open_ground(Game.from_map(c), 30.0)
	p.y = Game.ground_height(p.x, p.z)
	if not f.is_empty():
		f["cp"] = [p.x, p.y, p.z]
	return p


static func tick(dt: float) -> void:
	var f := fh()
	if f.is_empty() or Game.player == null:
		return
	var vid := String(f["vid"])
	if not VF().down(vid):
		_end(vid)   # köy kuruldu (kampta kalınca ya da başka yoldan)
		return
	var choice := String(f.get("choice", ""))
	var pp: Vector3 = Game.player.global_position
	_ask_cd -= dt
	if choice == "" and _ask_cd <= 0.0 and not Hud.dialog_open() and Missions.active().is_empty() and Ceremony.calm():
		_ask_cd = 600.0
		_ask(vid)
	# kamp sahnesi: yakındaysan kurulur, uzaklaşınca kalkar
	var cp := camp_pos(vid)
	var near := cp.distance_to(pp) < 420.0
	var have := _node != null and _node.get_ref() != null
	if near and not have and choice in ["", "camp"]:
		var n := CampScene.new()
		n.vid = vid
		n.position = cp   # sahne kökü dünya ekseninde: _ready kurarken konumu bilsin (önce eklenince sıfırda kuruyordu)
		Game.get_tree().current_scene.add_child(n)
		_node = weakref(n)
	elif have and (not near or not choice in ["", "camp"]):
		_node.get_ref().queue_free()
		_node = null
	# yeniden yapım: kampta kalınca CAMP_REGROW (enkaz kaldırdıkça erken)
	if choice in ["", "camp"] and Aging.clock() - float(f["t"]) + float(f.get("help", 0.0)) >= CAMP_REGROW:
		VF()._npc_rebuild(vid)
		_end(vid)


static func _end(vid: String) -> void:
	var f := fh()
	Game.profile.erase("fall_home")
	if _node != null and _node.get_ref() != null:
		_node.get_ref().queue_free()
	_node = null
	if Game.profile.has("waypoint") and String(Game.profile["waypoint"][3]) == Lang.t("Sağ kalanların kampı"):
		Game.profile.erase("waypoint")
		Game.profile["track"] = ""
	if String(f.get("choice", "")) in ["", "camp"]:
		Hud.banner(Lang.t("%s YENİDEN KURULUYOR") % WorldPeople.vname(vid).to_upper(), Lang.t("Kamp kalkıyor: köy dışından içine doğru yeniden inşa ediliyor. Evine dönebilirsin."), Color(1.0, 0.85, 0.45))
		LazyFx.g("Journal").add(Lang.t("Kamptan köye döndük; %s yeniden kuruluyor.") % WorldPeople.vname(vid), "milestone")


## Sığınılacak köy: yıkık olmayan, savaşta olmadığın en yakın büyük köy
static func refuge_for(vid: String) -> String:
	var c0: Vector3 = VF().center(vid)
	var best := ""
	var bd := 1e18
	for id in Progress.HOME_VILLAGES:
		if id == vid or VF().down(id):
			continue
		if WorldRelations.at_war(vid, id):
			continue
		var d: float = VF().center(id).distance_to(c0)
		if d < bd:
			bd = d
			best = id
	return best


static func _ask(vid: String) -> void:
	var vn := WorldPeople.vname(vid)
	var rv := refuge_for(vid)
	var opts := [{"label": Lang.t("Kampta kal: köyün yeniden kurulmasına yardım et"), "cb": func(): _choose("camp")}]
	if rv != "":
		opts.append({"label": Lang.t("%s köyüne sığınmacı olarak geç") % WorldPeople.vname(rv), "cb": func(): _refuge(vid, rv)})
	opts.append({"label": Lang.t("Kendi isteğinle köyü terk et (kaçak ol)"), "cb": func(): _choose("rogue")})
	Hud.dialog(VF().remains_name(vn), Lang.t("Köyün yıkıldı ama sen kaçak değilsin: sağ kalanlar kapının dışında kamp kurdu, yeni Kage orada seçildi. Kampta kalıp yeniden yapıma yardım edebilir (enkaz kaldırmak işi hızlandırır), müttefik bir köye sığınabilir ya da bandını çizip kendi yoluna gidebilirsin."), opts)


static func _choose(c: String) -> void:
	var f := fh()
	if f.is_empty():
		return
	f["choice"] = c
	if c == "camp":
		Hud.msg(Lang.t("Kamptasın: çadırda uyuyabilir, köyün kenarındaki enkaz yığınlarını [F] ile kaldırıp yeniden yapımı hızlandırabilirsin."), Color(1.0, 0.85, 0.45), 9.0)
	elif c == "rogue":
		var vid := String(f["vid"])
		Game.profile.erase("fall_home")
		VF().resettle(vid)   # halk dağılır (kamp sensiz sürmez)
		LazyFx.g("Orgs").defect()


static func _refuge(vid: String, rv: String) -> void:
	Game.profile.erase("fall_home")
	var r: Dictionary = VF().rec(vid)
	r["refuge"] = rv
	VF().resettle(vid)   # ailen, tanıdıkların seninle sığınır
	Game.profile["village"] = rv
	if not Game.profile.has("rep"):
		Game.profile["rep"] = {}
	Game.profile["rep"][rv] = maxi(0, int(Game.profile["rep"].get(rv, 0)))
	LazyFx.g("Gear").apply_look(Game.profile)
	if Game.player:
		Game.player.rebuild_model()
	var c: Vector3 = VF().center(rv)
	Game.profile["waypoint"] = [c.x, c.y, c.z, WorldPeople.vname(rv)]
	Game.profile["track"] = "waypoint"
	Hud.banner(Lang.t("SIĞINMACI"), Lang.t("%s seni ve köyünün sağ kalanlarını kabul etti. Artık burası evin.") % WorldPeople.vname(rv), Color(0.8, 0.9, 1.0))
	LazyFx.g("Journal").add(Lang.t("%s yıkılınca %s köyüne sığındım.") % [WorldPeople.vname(vid), WorldPeople.vname(rv)], "milestone")
	Game.save_game()


static func help_done() -> void:
	var f := fh()
	if f.is_empty():
		return
	f["help"] = float(f.get("help", 0.0)) + HELP
	f["cleared"] = int(f.get("cleared", 0)) + 1
	var pct := clampf((Aging.clock() - float(f["t"]) + float(f["help"])) / CAMP_REGROW, 0.0, 1.0)
	Hud.msg(Lang.t("Enkaz kaldırıldı. Yeniden yapıma hazırlık: %%%d") % int(pct * 100.0), Color(1.0, 0.85, 0.45), 5.0)


# ------------------------------------------------------------------ sahne
class CampScene extends Node3D:
	var vid := ""
	var people: Array = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(vid)
		var mb := MB.new()
		var cols: Array = []
		var o: Vector3 = global_position
		var cloths := [Color(0.62, 0.58, 0.5), Color(0.5, 0.45, 0.36), Color(0.56, 0.5, 0.42), Color(0.45, 0.5, 0.42), Color(0.6, 0.54, 0.46)]
		# ateşin çevresinde halka çadırlar, kapıları ateşe dönük
		for k in 6:
			var a := TAU * k / 6.0 + 0.3
			var p := Vector3(cos(a), 0, sin(a)) * 8.5
			p.y = Game.ground_height(o.x + p.x, o.z + p.z) - o.y
			var t := Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p)
			CampKit.tent(mb, t, cloths[k % cloths.size()], 2.6 + rng.randf() * 0.4, 1.9 + rng.randf() * 0.3, 3.2 + rng.randf() * 0.5, rng, 0.0, cols)
		var fy := Game.ground_height(o.x, o.z) - o.y
		CampKit.campfire(mb, Transform3D(Basis(), Vector3(0, fy, 0)), true)
		for k in 4:   # kurtarılan eşya: sandık, çuval, fıçı
			var a := TAU * k / 4.0 + 1.1
			var p := Vector3(cos(a), 0, sin(a)) * 5.2
			p.y = Game.ground_height(o.x + p.x, o.z + p.z) - o.y
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
			match k % 3:
				0: CampKit.crate(mb, t, 0.8)
				1: CampKit.sack(mb, t)
				2: CampKit.barrel(mb, t, 0.9)
		var mi := MeshInstance3D.new()
		mi.mesh = mb.build(LazyFx.g("Props").toon())
		add_child(mi)
		var body := StaticBody3D.new()
		add_child(body)
		for c in cols:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = c[1]
			cs.shape = sh
			cs.transform = c[0]
			body.add_child(cs)
		CampKit.fire_fx(self, global_position + Vector3(0, fy, 0))
		# uyuma çadırı (evin yıkıldı)
		var bed := CampSpot.new()
		bed.kind = "bed"
		bed.catch_label = Lang.t("Kamp çadırı: uyu")
		add_child(bed)
		var bp := Vector3(cos(0.3), 0, sin(0.3)) * 6.6
		bed.global_position = global_position + bp + Vector3(0, Game.ground_height(o.x + bp.x, o.z + bp.z) - o.y, 0)
		_piles()
		_folk.call_deferred()

	## Enkaz yığınları: yıkık köyün kampa bakan kenarı ile kamp arasında (yıkıntıdan çıkarılmış moloz)
	func _piles() -> void:
		var f: Dictionary = LazyFx.g("VillageCamp").fh()
		var left: int = 8 - int(f.get("cleared", 0))
		var c: Vector3 = LazyFx.g("VillageFall").center(vid)
		var vr := float(Game.village(vid)["r"])
		var out: Vector3 = global_position - c
		out.y = 0.0
		out = out.normalized()
		var side := out.cross(Vector3.UP)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(vid) + 7
		var ss := get_world_3d().direct_space_state
		for k in maxi(0, left):
			# yıkık köyün kampa bakan kenarı (yıkıntı bölgesinin içinde, kamptan yürüme mesafesinde); üstü açık yer: yere inmiş
			# yıkık çatı levhalarının altına düşmesin (yukarıdan ışın: ilk değen yer zemin olmalı)
			var p := Vector3.ZERO
			for _try in 14:
				p = c + out * (vr * 1.03 + rng.randf() * 18.0) + side * rng.randf_range(-40.0, 40.0)   # yıkık kenar ile kamp arası: bina kalıntılarının (çarpışmasız levhalar) dışı
				p = Missions.open_ground(p, 14.0)
				p.y = Game.ground_height(p.x, p.z)
				var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 25.0, p + Vector3.DOWN * 0.5)
				var h := ss.intersect_ray(q)
				if h.is_empty() or float(h["position"].y) < p.y + 0.4:
					break
			var s := CampSpot.new()
			s.kind = "pile"
			s.catch_label = Lang.t("Enkaz yığını: kaldır")
			add_child(s)
			s.global_position = p
			s.build_pile(rng)

	## Kamptaki gerçek köy halkı: ateş başında oturanlar ve gezinenler (köyün yaşayan dünya ninjaları)
	func _folk() -> void:
		var pool: Array = WorldPeople.all().values().filter(func(q): return String(q["village"]) == vid and WorldPeople.alive(q) and not WorldPeople.is_rogue(q))
		pool.shuffle()
		var n := 0
		for q in pool.slice(0, 7):
			var vg := Villager.new()
			vg.role = "sitter" if n < 4 else "walker"
			var wd: Dictionary = WorldDay.dress(q, "bank")
			for k in wd:
				vg.set(k, wd[k])
			vg.lines_override = [Lang.t("Evimiz gitti... ama hepimiz buradayız."), Lang.t("Yeni Kage yeniden kuracağımıza söz verdi."), Lang.t("Enkazı kaldırmaya yardım eder misin?"), Lang.t("Çocuklar korkuyor, geceleri ateşi söndürmüyoruz.")]
			var a := TAU * n / 7.0
			var p := global_position + Vector3(cos(a), 0, sin(a)) * (2.4 if n < 4 else 5.5)
			p.y = Game.ground_height(p.x, p.z)
			if vg.role == "walker":
				vg.points = [p, global_position + Vector3(-cos(a), 0, -sin(a)) * 6.0]
			add_child(vg)
			vg.global_position = p
			vg.home = p
			vg.goal = p
			vg.facing = atan2(global_position.x - p.x, global_position.z - p.z)
			vg.fixed_face = vg.role == "sitter"
			WorldDay.on_stage(q, vg, "bank")
			people.append(vg)
			n += 1


class CampSpot extends Node3D:
	var kind := ""
	var catch_label := ""
	var busy := false

	func _ready() -> void:
		add_to_group("catchables")

	func build_pile(rng: RandomNumberGenerator) -> void:
		var mb := MB.new()
		var stone := Color(0.5, 0.47, 0.43)
		var wood := Color(0.4, 0.29, 0.19)
		for k in 7:
			var p := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.1, 0.5), rng.randf_range(-1.2, 1.2))
			mb.add("boulder", p, Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.35, 0.6), rng.randf_range(0.5, 0.9)), stone.darkened(rng.randf() * 0.2), Vector3(0, rng.randf() * 360.0, 0), k)
		for k in 5:   # kırık kirişler
			mb.add("box", Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.3, 0.8), rng.randf_range(-1.0, 1.0)), Vector3(rng.randf_range(1.4, 2.4), 0.16, 0.16), wood.darkened(rng.randf() * 0.25), Vector3(rng.randf_range(-25, 25), rng.randf() * 360.0, rng.randf_range(-20, 20)))
		var mi := MeshInstance3D.new()
		mi.mesh = mb.build(LazyFx.g("Props").toon())
		add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 1.3
		sh.height = 0.9
		cs.shape = sh
		cs.position = Vector3(0, 0.45, 0)
		body.add_child(cs)
		add_child(body)

	func catch() -> void:
		if busy:
			return
		if kind == "bed":
			Progress._sleep(0, Lang.t("Kamp çadırında, ateşin çıtırtısıyla uyudun... Sabah oldu. (Oyun kaydedildi)"))
			return
		var pl = Game.player
		if pl == null:
			return
		busy = true
		remove_from_group("catchables")
		# gerçek iş: diz çöküp taşları, kirişleri tek tek kenara taşırsın (yığın gözünün önünde erir)
		pl.velocity = Vector3.ZERO
		var to: Vector3 = global_position - pl.global_position
		to.y = 0.0
		if to.length() > 0.1:
			var dn := to.normalized()
			pl.facing = atan2(-dn.x, -dn.z)   # yığına döner (face_dir = (-sin, 0, -cos))
			if to.length() > 1.3:   # yığının dibine adım (yalnız yakınken: F menzili 2,5 m)
				pl.global_position = Vector3(global_position.x, pl.global_position.y, global_position.z) - dn * 1.2
		var t := 0.0
		pl.scene_hold = true   # kilitliyken duruş sahneye bırakılır (oyuncunun kendi bekleme animasyonu diz çökmeyi eziyordu)
		while t < 4.0 and is_instance_valid(pl):
			pl.input_locked = 0.6
			if pl.model.current != "a/Fixing_Kneeling":
				pl.model.play("a/Fixing_Kneeling", 0.15, 1.0, true)
			scale = Vector3.ONE * lerpf(1.0, 0.25, t / 4.0)
			await get_tree().create_timer(0.25).timeout
			t += 0.25
		if is_instance_valid(pl):
			pl.input_locked = 0.0
			pl.scene_hold = false
		LazyFx.g("VillageCamp").help_done()
		queue_free()
