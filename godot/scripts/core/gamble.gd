extends Node
## Kumarhane masası (2026-12-07). Oyuncu masaya oturur; oyun köyün ülkesinden (GambleHouse.game_of):
##   chohan    : iki zar kapalı kapta (tsubo) yuvarlanır, kap kapandıktan SONRA bahis: Chō (çift) / Han (tek); kazanç 1:1, ev %5 alır
##   chobo     : tek zar kapta, 1-6 sayı tahmini; kazanç 4:1
##   chinchiro : üç zar kâseye ATILIR (gerçek fizik); el: 1-1-1 (x5), üçlü (x3), 4-5-6 (x2), çift+sayı, 1-2-3 (x2 kayıp),
##               kâseden taşan zar (shonben) / üç atışta el yok (menashi) kayıp; oyuncu dağıtıcıya karşı
##   oicho     : kabufuda (1-10 x 4) iki kart, 4-6'da çek / dur, toplamın birler basamağı; 9 Kabu en iyi, eşitlik evin
##   tehonbiki : dağıtıcı bezin altında 1-6 bir kart seçer, sayı tahmini; kazanç 4:1
## Zar sonucu önceden seçilmez: kâse / kap içinde gerçek fizikle yuvarlanır, yukarı bakan yüz okunur.
## Hile (eğri ev): Chō-han / Chobo'da kabın altından iğneyle zar dürtme (ikasama), Chinchiro'da yalnız 4-5-6 yazan zar (shigoro-sai),
## Oicho'da desteden alttan kart, Tehonbiki'de bahisten sonra kart değiştirme. Algı (chakra ustalığı), duyucu yeteneği, açık
## Sharingan fark ettirir; Byakugan açıkken masaya oturulmaz (kabın içini görür). İhbar: dürüst ev sahibi parayı geri verip
## kapı dışarı eder, sert ev fedailerini salar. Çok kazanan oyuncuyu kaybeden kumarbaz kapıda arkadaşlarıyla bekler.

const GH = preload("res://scripts/world/gamble_house.gd")
const BETS := [10, 20, 50, 100, 200, 300, 500, 1000, 2000]
const DIE_L := 512   # zar / masa fizik katmanı (oyuncu ve köylüler çarpmaz)
const FACE := {Vector3(0, 1, 0): 1, Vector3(0, -1, 0): 6, Vector3(1, 0, 0): 3, Vector3(-1, 0, 0): 4, Vector3(0, 0, 1): 2, Vector3(0, 0, -1): 5}
const FACE_SHIGORO := {Vector3(0, 1, 0): 4, Vector3(0, -1, 0): 4, Vector3(1, 0, 0): 5, Vector3(-1, 0, 0): 5, Vector3(0, 0, 1): 6, Vector3(0, 0, -1): 6}
const JP := ["", "Pin", "Ni", "San", "Shi", "Go", "Roku"]

static var cur: Node = null

var I: Interiors
var vid := ""
var game := ""
var house := {}
var T := Vector3.ZERO          # masa merkezi (dünya)
var cam: Camera3D
var poser: ScenePoser          # oyuncu minderde bağdaş (ortak sahne poz sistemi)
var tbody: StaticBody3D
var props: Node3D
var ui: CanvasLayer
var rows: Array = []
var row := 0
var bet_i := 2
var pick := 0
var busy := false
var phase := ""                # chinchiro / oicho ara adımları
var log_lines: Array = []
var log_lbl: Label
var info_lbl: Label
var act_btn: Button
var acc_btn: Button
var net := 0
var cheated_loss := 0
var cheated_any := false
var noticed := false
var rounds := 0
var grudge := {}
var dice: Array = []
var cup: MeshInstance3D
var bowl_r := 0.0
var cards: Array = []
var deck: Array = []
var hand_p: Array = []
var hand_d: Array = []
var last_tehon: Array = []
var throws := 0
var p_hand := {}


static func L(): return LazyFx.g("Lang")
static func t(s: String) -> String: return L().t(s)


# ================================================================== giriş / çıkış
static func sit(it: Dictionary) -> void:
	if cur != null and is_instance_valid(cur):
		return
	var I0: Interiors = Interiors.inst
	if I0 == null or I0.inside != "gamble":
		return
	var v := String(it.get("vid", I0._door_vid()))
	var pr := Game.profile
	var ban: Dictionary = pr.get("gamble_ban", {})
	if float(ban.get(v, -1.0)) > Aging.clock():
		Hud.dialog(t("Oyabun (Ev Sahibi)"), t("Sana kapımı kapattım. Bir süre bu masaya oturamazsın."), [])
		return
	if _eyes("byakugan"):
		Hud.dialog(t("Tsubofuri (Zarcı)"), t("Gözündeki damarlar... Byakugan açıkken bu masaya oturulmaz; kabın içini görürsün. Kapat da gel."), [])
		return
	if int(pr.get("ryo", 0)) < BETS[0]:
		Hud.dialog(t("Oyabun (Ev Sahibi)"), t("Kesen boş. Parası olmayan masaya oturmaz."), [])
		return
	var g := Node.new()
	g.set_script(load("res://scripts/core/gamble.gd"))
	I0.room.add_child(g)
	g.call("_begin", I0, v, String(it.get("game", GH.game_of(v))))


## Oyuncunun gözü açık mı (Sharingan / Byakugan)
static func _eyes(kind: String) -> bool:
	var pl = Game.player
	if pl == null or pl.combat == null or pl.combat.modes == null or pl.combat.modes.eyes == null:
		return false
	if not pl.combat.modes.eyes.active:
		return false
	return Progress.has_eye(kind)


## Evin karakteri: köyün kendi verisinden (Kage'li büyük köyde yasa sıkı, küçük / Kage'siz köyde eğri ve sert ev) + zamanla değişir
static func house_of(v: String) -> Dictionary:
	var vv: Dictionary = Game.village(v)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(v + "_ev_" + str(int(Aging.clock() / 1200.0)))
	var lawless := vv.get("kage") == null
	var crooked := rng.randf() < (0.55 if lawless else 0.3)
	var violent := rng.randf() < (0.65 if lawless else 0.35)
	var r := float(vv.get("r", 600))
	var mx := 2000 if r >= 1000.0 else (1000 if r >= 700.0 else 500)
	var lv := int(round(lerpf(10.0, 28.0, clampf((r - 500.0) / 1000.0, 0.0, 1.0)))) + rng.randi_range(-3, 4)
	return {"crooked": crooked, "violent": violent, "max": mx, "lv": lv}


func _begin(I0: Interiors, v: String, g: String) -> void:
	cur = self
	I = I0
	vid = v
	game = g if g != "" else "chohan"
	house = house_of(vid)
	T = I.L(0, 0, GH.TABLE_D)
	var pl = Game.player
	# oyuncu minderine çöker, dağıtıcıya bakar
	pl.global_position = I.L(0, 0.05, GH.TABLE_D - 1.15)
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	var to: Vector3 = T - pl.global_position
	pl.facing = atan2(-to.x, -to.z)   # oyuncunun yön kuralı (player.gd): atan2(-d.x, -d.z)
	pl.model.rotation.y = pl.facing
	poser = ScenePoser.new()
	poser.st[pl] = {"k": "rest", "t": 0.0, "sit": "agura", "anim": "idle", "lift": 0.0}
	pl.input_locked = 9999.0
	Game.ui_open = true
	Game.mouse(false)
	Hud.show_game_hud(false)
	# masa kamerası: bağdaş kurmuş oyuncunun omzunun hemen arkasından (kendi başı / omzu alt kenarda), masa tam görünür
	cam = Camera3D.new()
	I.room.add_child(cam)
	cam.fov = 62.0
	cam.global_position = I.L(0.32, 1.32, GH.TABLE_D - 1.75)
	cam.look_at(T + Vector3(0, 0.12 if game in ["chohan", "chobo"] else 0.38, 0.1), Vector3.UP)
	cam.current = true
	props = Node3D.new()
	I.room.add_child(props)
	tbody = StaticBody3D.new()
	tbody.collision_layer = DIE_L
	tbody.collision_mask = 0
	props.add_child(tbody)
	_build_table()
	_build_ui()
	var intro := {"chohan": "Chō-han: zarcı iki zarı kaba atıp mindere kapatır; kap kapandıktan sonra bahis konur. Toplam çift ise Chō, tek ise Han. Kazanan bahsi kadar alır, ev %5 keser.",
		"chobo": "Chobo-ichi: zarcı tek zarı kaba atıp kapatır. 1 ile 6 arasında bir sayı seç; tutarsa bahsinin 4 katını kazanırsın.",
		"chinchiro": "Chinchirorin: üç zarı kâseye at. 4-5-6 iki kat, üçlü üç kat, 1-1-1 beş kat kazandırır; çift + tek zar sayı yapar. 1-2-3 iki kat kaybettirir, kâseden taşan zar kaybettirir. Üç atışta el yoksa kaybedersin. Sonra kâseci atar; yüksek el kazanır.",
		"oicho": "Oicho-Kabu: iki kart alırsın; toplamın birler basamağı puanındır (9 = Kabu en iyi, 8 = Oicho). 3 ve altında kart çekmek zorunlu, 7 ve üstünde durulur, 4-6 arası senin kararın. Eşitlikte ev kazanır.",
		"tehonbiki": "Tehonbiki: kartçı bezin altında 1 ile 6 arasında bir kart seçip kapalı koyar. Sayıyı tahmin et; tutarsa bahsinin 4 katını kazanırsın. İyi kartçının da alışkanlıkları vardır."}
	_log(t(intro[game]))
	if game in ["chohan", "chobo"]:
		_roll_cup()
	elif game == "tehonbiki":
		_tehon_pick()
	_refresh()


func leave() -> void:
	if busy and phase != "fight":
		return
	_close()
	if Interiors.inst and Interiors.inst.inside == "gamble":
		Hud.msg(t("Masadan kalktın.") + ("  " + (t("Bu gece +%d Ryō kazandın.") % net) if net > 0 else ("  " + t("Bu gece %d Ryō kaybettin.") % -net if net < 0 else "")), Color(1, 0.9, 0.6), 4.0)


func _process(dt: float) -> void:
	if poser != null:
		poser._apply_poses(dt)


func _close() -> void:
	var pl = Game.player
	if poser != null:
		poser._clear_pose(pl)   # bağdaştan kalk: bacak pozu, model yüksekliği, ayak IK geri
		poser.free()
		poser = null
	if is_instance_valid(cam):
		cam.queue_free()
	if pl and is_instance_valid(pl):
		pl.cam.current = true
		pl.model.visible = true
		pl.input_locked = 0.2
		pl.model.play("idle", 0.2)
	Game.ui_open = false
	Game.mouse(true)
	Hud.show_game_hud(true)
	if is_instance_valid(ui):
		ui.queue_free()
	if is_instance_valid(props):
		props.queue_free()
	if not grudge.is_empty():
		Game.profile["gamble_grudge"] = grudge
	cur = null
	queue_free()


func _exit_tree() -> void:
	if cur == self:
		cur = null
		Game.ui_open = false
		Hud.show_game_hud(true)


# ================================================================== masa eşyaları
func _build_table() -> void:
	match game:
		"chohan", "chobo":
			_slab(Vector3(0, 0.065, 0), Vector3(4.2, 0.02, 1.3))   # bez (zar üstünde durur)
			cup = _lathe_mesh([[0.0, 0.17], [0.1, 0.17], [0.115, 0.155], [0.12, 0.0]], Color(0.55, 0.4, 0.22), true)
			props.add_child(cup)
			cup.global_position = T + Vector3(0, 0.6, 0.35)
			cup.visible = true
			for k in (2 if game == "chohan" else 1):
				dice.append(_die(0.055, FACE))
		"chinchiro":
			_slab(Vector3(0, 0.34, 0), Vector3(2.2, 0.04, 2.2), true)
			var bowl := _lathe_mesh([[0.0, 0.0], [0.12, 0.005], [0.22, 0.05], [0.28, 0.15], [0.29, 0.16]], Color(0.92, 0.9, 0.86), false, true)
			props.add_child(bowl)
			bowl.global_position = T + Vector3(0, 0.365, 0)
			bowl_r = 0.27
			for k in 3:
				dice.append(_die(0.055, FACE))
		"oicho", "tehonbiki":
			pass


## Yalnız zarların çarptığı yassı yüzey (masa üstü / bez)
func _slab(o: Vector3, size: Vector3, round_ := false) -> void:
	var cs := CollisionShape3D.new()
	if round_:
		var cy := CylinderShape3D.new()
		cy.radius = size.x * 0.5
		cy.height = size.y
		cs.shape = cy
	else:
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
	tbody.add_child(cs)
	cs.global_position = T + o


## Döner profil gövde (kap, kâse): profil [yarıçap, y]; open_top=false -> ağız yukarı (kâse), true -> kap ağzı aşağı.
## Kâsenin çarpışması kendi şeklinden (ConcavePolygon)
func _lathe_mesh(prof: Array, col: Color, mouth_down: bool, collide := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	var faces := PackedVector3Array()
	for side in [1.0, -1.0]:   # dış ve iç yüz (iki yüzlü kalınlık hissi)
		var sh := 0.012 if side < 0.0 else 0.0
		for i in prof.size() - 1:
			for k in seg:
				var a0 := TAU * k / seg
				var a1 := TAU * (k + 1) / seg
				var r0 := float(prof[i][0]) - sh
				var r1 := float(prof[i + 1][0]) - sh
				var y0 := float(prof[i][1]) + (sh if not mouth_down else -sh)
				var y1 := float(prof[i + 1][1]) + (sh if not mouth_down else -sh)
				var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
				var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
				var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
				var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
				var tri := [p00, p10, p11, p00, p11, p01] if side > 0.0 else [p00, p11, p10, p00, p01, p11]
				for q in tri:
					st.add_vertex(q)
				if side < 0.0 and collide:
					for q in tri:
						faces.append(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = DIE_L
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cp := ConcavePolygonShape3D.new()
		cp.set_faces(faces)
		cp.backface_collision = true
		cs.shape = cp
		sb.add_child(cs)
		m.add_child(sb)
	return m


## Gerçek zar: fizikli küp + oyulmuş benekler (yüz eşlemesi: dürüst zar ya da shigoro hilesi)
func _die(s: float, map: Dictionary) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = DIE_L
	rb.collision_mask = DIE_L | 1
	rb.mass = 0.03
	rb.continuous_cd = true
	rb.linear_damp = 0.4
	rb.angular_damp = 0.6
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.25
	pm.friction = 0.7
	rb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3.ONE * s
	cs.shape = bs
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * s
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.94, 0.88)
	mat.roughness = 0.5
	mi.material_override = mat
	rb.add_child(mi)
	var pip := SphereMesh.new()
	pip.radius = s * 0.09
	pip.height = s * 0.18
	pip.radial_segments = 8
	pip.rings = 4
	var pm_b := StandardMaterial3D.new()
	pm_b.albedo_color = Color(0.06, 0.05, 0.05)
	var pm_r := StandardMaterial3D.new()
	pm_r.albedo_color = Color(0.8, 0.06, 0.06)
	for nrm in map:
		var n: int = map[nrm]
		var tt: Vector3 = nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var bt: Vector3 = nrm.cross(tt)
		for o in GH.pip_layout(n):
			var pi := MeshInstance3D.new()
			pi.mesh = pip
			pi.material_override = pm_r if n == 1 else pm_b
			pi.position = nrm * s * 0.5 + (tt * o.x + bt * o.y) * s * 0.27
			pi.scale = Vector3.ONE * (1.7 if n == 1 else 1.0) * (Vector3.ONE - nrm.abs() * 0.7)
			rb.add_child(pi)
	rb.set_meta("map", map)
	rb.freeze = true
	rb.visible = false
	props.add_child(rb)
	return rb


static func top_face(d: RigidBody3D) -> int:
	var map: Dictionary = d.get_meta("map", FACE)
	var best := 0
	var bd := -2.0
	for nrm in map:
		var dd: float = (d.global_transform.basis * nrm).normalized().dot(Vector3.UP)
		if dd > bd:
			bd = dd
			best = map[nrm]
	return best


## Zarlar durana kadar bekle (en çok 5 sn); eğik kalan (kenara yaslanan) zarı hafifçe dürt
func _settle(maxt := 5.0) -> void:
	var tt := 0.0
	await get_tree().create_timer(0.5).timeout
	while tt < maxt:
		var still := true
		for d in dice:
			if d.visible and not d.freeze and (d.linear_velocity.length() > 0.02 or d.angular_velocity.length() > 0.2):
				still = false
		if still:
			var lean := false
			for d in dice:
				if d.visible and not d.freeze:
					var best := 0.0
					for nrm in FACE:
						best = maxf(best, (d.global_transform.basis * nrm).normalized().dot(Vector3.UP))
					if best < 0.95:
						lean = true
						d.apply_central_impulse(Vector3.UP * d.mass * 0.6)
						d.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.0004)
			if not lean:
				return
		await get_tree().create_timer(0.15).timeout
		tt += 0.15


# ================================================================== Chō-han / Chobo-ichi: kap
## Zarcı zarı kaba atar, sallar, mindere kapatır: zarlar kabın içinde gerçek fizikle yuvarlanır (kabın çarpışma duvarları)
func _roll_cup() -> void:
	busy = true
	_refresh()
	_dealer_say(t("Haitta, haitta! (Zarlar kaba!)"))
	var top := T + Vector3(0, 0.6, 0.35)
	var tw := create_tween()
	for k in 4:   # sallama
		tw.tween_property(cup, "global_position", top + Vector3(0.08, 0.05, 0), 0.09)
		tw.tween_property(cup, "global_position", top + Vector3(-0.08, -0.03, 0), 0.09)
	tw.tween_property(cup, "global_position", T + Vector3(0, 0.075, 0), 0.16).set_ease(Tween.EASE_IN)
	await tw.finished
	Sfx.play("land", T, 1.6, 0.5)
	# kabın içi: halka duvar + tavan (yalnız zarlar)
	var walls := Node3D.new()
	walls.name = "kap"
	tbody.add_child(walls)
	for k in 12:
		var a := TAU * k / 12.0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.06, 0.2, 0.02)
		cs.shape = bs
		walls.add_child(cs)
		cs.global_transform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5), T + Vector3(cos(a) * 0.105, 0.17, sin(a) * 0.105))
	var cap := CollisionShape3D.new()
	var cb := BoxShape3D.new()
	cb.size = Vector3(0.24, 0.02, 0.24)
	cap.shape = cb
	walls.add_child(cap)
	cap.global_position = T + Vector3(0, 0.255, 0)
	for i in dice.size():
		var d: RigidBody3D = dice[i]
		d.visible = true
		d.freeze = false
		d.global_transform = Transform3D(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)), T + Vector3((i - 0.5 * (dice.size() - 1)) * 0.05, 0.19, randf_range(-0.02, 0.02)))
		d.linear_velocity = Vector3(randf_range(-0.6, 0.6), -0.8, randf_range(-0.6, 0.6))
		d.angular_velocity = Vector3(randf_range(-30, 30), randf_range(-30, 30), randf_range(-30, 30))
	await _settle()
	busy = false
	phase = "bet"
	_dealer_say(t("Sā, hatta! Hatta! (Bahisler!)"))
	_others_bet()
	_refresh()


## Kabın altından iğneyle dürtme (ikasama): bir zarı yerinde çevirir; sonuç fizikten gelir, hep tutmaz
func _nudge(want_parity_even: bool) -> void:
	for tries in 4:
		var s := 0
		for d in dice:
			s += top_face(d)
		if game == "chohan" and (s % 2 == 0) == want_parity_even:
			return
		if game == "chobo" and s != pick + 1:
			return
		var d: RigidBody3D = dice[randi() % dice.size()]
		d.apply_central_impulse(Vector3.UP * d.mass * 1.1)
		d.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.0009)
		await _settle(2.5)


func _reveal_cup() -> void:
	var tw := create_tween()
	tw.tween_property(cup, "global_position", T + Vector3(0, 0.45, 0.3), 0.4).set_ease(Tween.EASE_OUT)
	await tw.finished
	var walls = tbody.get_node_or_null("kap")
	if walls:
		walls.queue_free()


# ================================================================== tur
func _act() -> void:
	if busy:
		return
	if _eyes("byakugan"):
		_dealer_say(t("Gözlerini kapat! Byakugan'la masaya oturulmaz."))
		return
	var bet := _bet()
	var pr := Game.profile
	match game:
		"chohan", "chobo":
			if phase != "bet":
				return
			if int(pr.get("ryo", 0)) < bet:
				_log(t("O kadar paran yok."))
				return
			busy = true
			_refresh()
			var cheat := _will_cheat(bet)
			if cheat:
				await _nudge(pick == 1 if game == "chohan" else false)   # oyuncu Chō dediyse tek'e çevirir
				_maybe_notice({"chohan": "Kabın kenarı bir an titredi; zarcının mindere bastırdığı parmağının dibinde ince bir iğne parladı.", "chobo": "Kabın kenarı bir an titredi; zarcının mindere bastırdığı parmağının dibinde ince bir iğne parladı."}[game])
			await _reveal_cup()
			var vals: Array = dice.map(func(d): return top_face(d))
			var s: int = vals.reduce(func(a, b): return a + b, 0)
			var won := false
			var gain := 0
			if game == "chohan":
				var even := s % 2 == 0
				_dealer_say("%s-%s no %s!" % [JP[vals[0]], JP[vals[1]], "Chō" if even else "Han"])
				won = even == (pick == 0)
				gain = int(bet * 0.95) if won else -bet
			else:
				_dealer_say(t("Zar: %d!") % s)
				won = s == pick + 1
				gain = bet * 4 if won else -bet
			_settle_round(gain, cheat, "%s %d" % [t("Toplam") if game == "chohan" else t("Zar"), s])
			await get_tree().create_timer(1.6).timeout
			for d in dice:
				d.freeze = true
				d.visible = false
			busy = false
			_roll_cup()
		"chinchiro":
			await _chinchiro_turn(bet)
		"oicho":
			await _oicho_step(bet)
		"tehonbiki":
			await _tehon_reveal(bet)
	_refresh()


func _bet() -> int:
	var mx := mini(int(house["max"]), int(Game.profile.get("ryo", 0)))
	var b: int = BETS[bet_i]
	return clampi(b, BETS[0], maxi(BETS[0], mx))


## Eğri ev, küçük bahiste uğraşmaz; büyük bahiste daha sık
func _will_cheat(bet: int) -> bool:
	if not house["crooked"]:
		return false
	return randf() < clampf(0.25 + float(bet) / float(house["max"]) * 0.6, 0.25, 0.8)


## Algı: chakra ustalığının sezgisi + duyucu yeteneği + açık Sharingan (hareketi yakalar)
func _perception() -> float:
	var pr := Game.profile
	var ch: float = 0.08 + LazyFx.g("Stats").skill(pr, "sense") * 1.2
	if LazyFx.g("Stats").has_unlock(pr, "sensor"):
		ch += 0.3
	if _eyes("sharingan"):
		ch = 0.97
	return clampf(ch, 0.0, 0.97)


func _maybe_notice(tell: String) -> void:
	cheated_any = true
	if randf() < _perception():
		noticed = true
		_log("[!] " + t(tell))
		Hud.msg(t("Hile sezdin! [R] ile açığa çıkarabilirsin."), Color(1, 0.6, 0.3), 4.0)


func _settle_round(gain: int, cheat: bool, what: String) -> void:
	rounds += 1
	var pr := Game.profile
	var before := int(pr.get("ryo", 0))
	pr["ryo"] = maxi(0, before + gain)
	var real := int(pr["ryo"]) - before
	net += real
	if cheat and real < 0:
		cheated_loss += -real
	if real > 0:
		Sfx.play("coin")
		_log(t("%s — kazandın: +%d Ryō") % [what, real])
	elif real == 0:
		_log(t("%s — berabere") % what)
	else:
		_log(t("%s — kaybettin: %d Ryō") % [what, real])
	var st: Dictionary = pr.get("gamble_stats", {})
	st["net"] = int(st.get("net", 0)) + real
	st["rounds"] = int(st.get("rounds", 0)) + 1
	pr["gamble_stats"] = st
	_check_grudge()


## Masadaki öbür kumarbazlar da oynar (bahislerini söyler); büyük kazanç onların cebinden çıkar
func _others_bet() -> void:
	var opts := {"chohan": ["Chō!", "Han!"], "chobo": ["Bir!", "İki!", "Üç!", "Dört!", "Beş!", "Altı!"]}
	for n in _seated():
		if randf() < 0.6 and opts.has(game):
			var o: Array = opts[game]
			_say(n, t(o[randi() % o.size()]) + " " + str([10, 20, 50, 100][randi() % 4]) + " Ryō")


func _seated() -> Array:
	var out := []
	for n in I.npcs:
		if is_instance_valid(n) and n.has_meta("gamble_seat"):
			out.append(n)
	return out


## Çok kazanan: en çok kaybeden kumarbaz ters ters bakıp kalkar; dışarıda arkadaşlarıyla bekleyecek
func _check_grudge() -> void:
	if not grudge.is_empty() or net < maxi(400, int(house["max"]) * 2):
		return
	var s := _seated()
	if s.is_empty():
		return
	var n: Node3D = s[randi() % s.size()]
	var nm := String(n.get("display")) if n.get("display") != null else t("Bakuto (Kumarbaz)")
	_say(n, t("Bu kadar şans olmaz... Kapıda görüşürüz."))
	_log(t("Kumarbazlardan biri sana ters ters bakıp kalktı ve dışarı çıktı."))
	grudge = {"vid": vid, "name": nm, "n": 1 + int(net >= int(house["max"]) * 5) + int(net >= int(house["max"]) * 10), "lv": int(house["lv"]), "ryo": net, "t": Aging.clock()}
	var tw := n.create_tween()
	tw.tween_interval(1.5)
	tw.tween_callback(n.queue_free)


# ================================================================== Chinchirorin
func _chinchiro_turn(bet: int) -> void:
	var pr := Game.profile
	if phase == "":
		if int(pr.get("ryo", 0)) < bet:
			_log(t("O kadar paran yok."))
			return
		phase = "p"
		throws = 0
		set_meta("bet", bet)
	busy = true
	_refresh()
	if phase == "p":
		throws += 1
		var h := await _throw3(true, false)
		_log(t("Senin atışın (%d/3): %s") % [throws, _hand_text(h)])
		if h["kind"] == "shonben" or (h["kind"] == "none" and throws >= 3) or h["kind"] != "none":
			p_hand = h if h["kind"] != "none" else {"kind": "menashi", "rank": -1, "mult": 1, "point": 0}
			if h["kind"] == "shonben":
				p_hand = {"kind": "shonben", "rank": -1, "mult": 1, "point": 0}
			phase = "d"
			await get_tree().create_timer(1.0).timeout
		else:
			busy = false
			_refresh()
			return
	# kâseci atar (eğri evde yalnız 4-5-6 yazan zarla)
	var bet2: int = get_meta("bet", bet)
	var cheat: bool = _will_cheat(bet2) and int(p_hand.get("rank", -1)) < 5
	var dh := {}
	for k in 3:
		dh = await _throw3(false, cheat)
		_dealer_say(t("Kâseci: %s") % _hand_text(dh))
		if dh["kind"] != "none":
			break
		await get_tree().create_timer(0.6).timeout
	if dh["kind"] == "none":
		dh = {"kind": "menashi", "rank": -1, "mult": 1, "point": 0}
	if cheat:
		_maybe_notice("Kâsecinin zarları elinden çıkarken bir an gördün: yüzlerinde hiç 1, 2, 3 yok — hep 4, 5, 6. Shigoro-sai!")
	var gain := 0
	var pr_rank: float = float(p_hand["rank"]) + float(p_hand.get("point", 0)) * 0.01
	var dr_rank: float = float(dh["rank"]) + float(dh.get("point", 0)) * 0.01
	if p_hand["kind"] == "hifumi":
		gain = -bet2 * 2
	elif dh["kind"] == "hifumi" and pr_rank >= 0.0:
		gain = bet2 * 2
	elif pr_rank > dr_rank:
		gain = bet2 * int(p_hand["mult"])
	elif pr_rank < dr_rank:
		gain = -bet2 * int(dh["mult"])
	_settle_round(gain, cheat, "%s / %s" % [_hand_text(p_hand), _hand_text(dh)])
	await get_tree().create_timer(1.2).timeout
	for d in dice:
		d.freeze = true
		d.visible = false
	phase = ""
	busy = false


## Üç zar kâseye: atan tarafın kenarından kâseye doğru gerçek atış; kâseden taşan = shonben
func _throw3(player: bool, shigoro: bool) -> Dictionary:
	for i in 3:
		var d: RigidBody3D = dice[i]
		if shigoro and d.get_meta("map") != FACE_SHIGORO:
			d.queue_free()
			d = _die(0.055, FACE_SHIGORO)
			dice[i] = d
		elif not shigoro and d.get_meta("map") != FACE:
			d.queue_free()
			d = _die(0.055, FACE)
			dice[i] = d
		var sz := -0.42 if player else 0.42
		d.global_transform = Transform3D(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)), T + Vector3(-0.06 + i * 0.06, 0.62, sz))
		d.visible = true
		d.freeze = false
		# balistik atış: kâsenin içine (rastgele sapma, bazen kenara çarpıp taşar — shonben gerçekten olabilir)
		var aim := T + Vector3(randf_range(-0.09, 0.09), 0.4, randf_range(-0.09, 0.09))
		var hv := aim - d.global_position
		var dy := hv.y
		hv.y = 0.0
		var vy := randf_range(0.15, 0.5)
		var tf := (vy + sqrt(vy * vy + 2.0 * 9.8 * -dy)) / 9.8
		d.linear_velocity = hv / tf * randf_range(0.85, 1.0) + Vector3.UP * vy
		d.angular_velocity = Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))
	Sfx.play("click", T, 0.7, 0.4)
	await _settle(4.0)
	for d in dice:
		var off := Vector2(d.global_position.x - T.x, d.global_position.z - T.z).length()
		if off > bowl_r or d.global_position.y < T.y + 0.36:
			return {"kind": "shonben", "rank": -1, "mult": 1, "point": 0}
	return hand_of(dice.map(func(d): return top_face(d)))


static func hand_of(v: Array) -> Dictionary:
	var s := v.duplicate()
	s.sort()
	if s == [1, 1, 1]:
		return {"kind": "pinzoro", "rank": 9, "mult": 5, "point": 0}
	if s[0] == s[2]:
		return {"kind": "zoro", "rank": 8, "mult": 3, "point": s[0]}
	if s == [4, 5, 6]:
		return {"kind": "shigoro", "rank": 7, "mult": 2, "point": 0}
	if s == [1, 2, 3]:
		return {"kind": "hifumi", "rank": -2, "mult": 2, "point": 0}
	if s[0] == s[1]:
		return {"kind": "me", "rank": 1, "mult": 1, "point": s[2]}
	if s[1] == s[2]:
		return {"kind": "me", "rank": 1, "mult": 1, "point": s[0]}
	return {"kind": "none", "rank": -1, "mult": 1, "point": 0}


static func _hand_text(h: Dictionary) -> String:
	match String(h.get("kind", "")):
		"pinzoro": return t("Pinzoro (1-1-1)")
		"zoro": return t("Arashi (üçlü %d)") % int(h["point"])
		"shigoro": return t("Shigoro (4-5-6)")
		"hifumi": return t("Hifumi (1-2-3)")
		"me": return t("Sayı %d") % int(h["point"])
		"shonben": return t("Shonben (zar kâseden taştı)")
		"menashi": return t("Menashi (el yok)")
	return t("el yok, yeniden")


# ================================================================== Oicho-Kabu
func _oicho_step(bet: int) -> void:
	var pr := Game.profile
	if phase == "":
		if int(pr.get("ryo", 0)) < bet:
			_log(t("O kadar paran yok."))
			return
		set_meta("bet", bet)
		busy = true
		_clear_cards()
		deck = []
		for n in range(1, 11):
			for k in 4:
				deck.append(n)
		deck.shuffle()
		hand_p = [deck.pop_back(), deck.pop_back()]
		hand_d = [deck.pop_back(), deck.pop_back()]
		for i in 2:
			await _deal(hand_p[i], Vector3(-0.15 + i * 0.12, 0, -0.35), true)
		for i in 2:
			await _deal(hand_d[i], Vector3(-0.15 + i * 0.12, 0, 0.35), false)
		var sc := _kabu(hand_p)
		_log(t("Kartların: %s — puan %d") % [str(hand_p), sc])
		if sc <= 3:
			_log(t("3 ve altı: kart çekmek zorunlu."))
			hand_p.append(deck.pop_back())
			await _deal(hand_p[2], Vector3(0.09, 0, -0.35), true)
			phase = "dealer"
		elif sc >= 7:
			phase = "dealer"
		else:
			phase = "choose"
			busy = false
			_refresh()
			return
	elif phase == "choose":
		busy = true
		if pick == 0:
			hand_p.append(deck.pop_back())
			await _deal(hand_p[2], Vector3(0.09, 0, -0.35), true)
		phase = "dealer"
	# kartçı: kapalı kartlarını açar, 5 ve altında çeker (eğri evde alttan, kendine iyi kart)
	var bet2: int = get_meta("bet", bet)
	var cheat := _will_cheat(bet2)
	for c in cards:
		if is_instance_valid(c) and not c.get_meta("up"):
			await _flip(c)
	if _kabu(hand_d) <= 5:
		var card: int = deck.pop_back()
		if cheat:
			var best := -1
			for n in range(1, 11):
				if deck.has(n) and (best < 0 or (_kabu(hand_d + [n]) > _kabu(hand_d + [best]))):
					best = n
			card = best
			deck.erase(best)
			_maybe_notice("Kartçı destenin altına başparmağını kaydırdı; çektiği kart üstten değil alttan geldi.")
		hand_d.append(card)
		await _deal(card, Vector3(0.09, 0, 0.35), false, true)
	var ps := _kabu(hand_p)
	var ds := _kabu(hand_d)
	_dealer_say(t("Kartçı: %d — %s") % [ds, _kabu_name(ds)])
	var gain := bet2 if ps > ds else -bet2
	_settle_round(gain, cheat, "%d (%s) / %d (%s)" % [ps, _kabu_name(ps), ds, _kabu_name(ds)])
	phase = ""
	busy = false


static func _kabu(h: Array) -> int:
	var s := 0
	for c in h:
		s += int(c)
	return s % 10


static func _kabu_name(s: int) -> String:
	return {9: "Kabu", 8: "Oicho", 0: "Buta"}.get(s, str(s))


func _clear_cards() -> void:
	for c in cards:
		if is_instance_valid(c):
			c.queue_free()
	cards.clear()


## 3B kart: sırtı kızıl desenli, yüzü krem üstüne kanji rakam; desteden masaya kayar, oyuncununki açık düşer
func _deal(n: int, at: Vector3, face_up: bool, flip_now := false) -> void:
	var c := Node3D.new()
	props.add_child(c)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.075, 0.003, 0.115)
	back.mesh = bm
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.6, 0.1, 0.1)
	back.material_override = mb
	c.add_child(back)
	var front := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.069, 0.002, 0.109)
	front.mesh = fm
	var mf := StandardMaterial3D.new()
	mf.albedo_color = Color(0.95, 0.92, 0.84)
	front.material_override = mf
	front.position = Vector3(0, -0.0016, 0)
	c.add_child(front)
	var lb := Label3D.new()
	lb.text = "一二三四五六七八九十".substr(n - 1, 1)
	lb.font_size = 72
	lb.pixel_size = 0.0009
	lb.modulate = Color(0.1, 0.06, 0.05)
	lb.outline_size = 0
	lb.double_sided = false
	lb.rotation_degrees = Vector3(90, 0, 0)   # aşağı bakar (kart ters çevrilince yukarı)
	lb.position = Vector3(0, -0.0032, 0)
	c.add_child(lb)
	c.rotation_degrees = Vector3(0, 0, 0)
	c.set_meta("up", false)
	c.set_meta("n", n)
	cards.append(c)
	var deck_at := T + Vector3(0.55, 0.4, 0.3)
	var to := T + Vector3(at.x, 0.395 if game in ["oicho", "tehonbiki"] else 0.08, at.z)
	c.global_position = deck_at
	var tw := create_tween()
	tw.tween_property(c, "global_position", to, 0.25)
	await tw.finished
	Sfx.play("click", to, 1.4, 0.3)
	if face_up or flip_now:
		await _flip(c)


func _flip(c: Node3D) -> void:
	var p0 := c.global_position
	var tw := create_tween().set_parallel(true)
	tw.tween_property(c, "rotation:z", c.rotation.z + PI, 0.25)
	tw.tween_property(c, "global_position", p0 + Vector3(0, 0.05, 0), 0.12)
	tw.chain().tween_property(c, "global_position", p0, 0.12)
	await tw.finished
	c.set_meta("up", true)


# ================================================================== Tehonbiki
## Kartçı bezin altında bir kart seçer (dürüst kartçının alışkanlığı: son seçtiğini hemen tekrarlamaz) ve kapalı koyar
func _tehon_pick() -> void:
	busy = true
	_clear_cards()
	var opts := [1, 2, 3, 4, 5, 6]
	if not last_tehon.is_empty() and randf() < 0.85:
		opts.erase(last_tehon[-1])
	var n: int = opts[randi() % opts.size()]
	set_meta("tehon", n)
	_dealer_say(t("Kartçı ellerini bezin altına soktu... seçti."))
	await _deal(n, Vector3(0, 0, 0.1), false)
	if last_tehon.size() >= 3 and _perception() > 0.35:
		_log("[?] " + t("Kartçının son seçtikleri: %s. Aynı sayıyı üst üste iki kez seçmiyor.") % str(last_tehon.slice(-3)))
	phase = "bet"
	busy = false
	_refresh()


func _tehon_reveal(bet: int) -> void:
	if phase != "bet":
		return
	if int(Game.profile.get("ryo", 0)) < bet:
		_log(t("O kadar paran yok."))
		return
	busy = true
	var n: int = get_meta("tehon", 1)
	var cheat := _will_cheat(bet) and n == pick + 1
	if cheat:   # bahisten sonra kart değişir (bez altında ikinci kart)
		var opts := [1, 2, 3, 4, 5, 6]
		opts.erase(pick + 1)
		n = opts[randi() % opts.size()]
		var c: Node3D = cards[0]
		var lb: Label3D = c.get_child(2)
		lb.text = "一二三四五六".substr(n - 1, 1)
		_maybe_notice("Bahsini koyar koymaz kartçının eli bezin altında bir kez daha kıpırdadı; kart bir parmak kaydı.")
	await _flip(cards[0])
	last_tehon.append(n)
	_dealer_say(t("Kart: %d!") % n)
	var gain := bet * 4 if n == pick + 1 else -bet
	_settle_round(gain, cheat, t("Kart %d") % n)
	await get_tree().create_timer(1.4).timeout
	busy = false
	_tehon_pick()


# ================================================================== ihbar
func accuse() -> void:
	if busy:
		return
	busy = true
	phase = "fight"
	var boss := _role_node("gamble_boss")
	var dealer := _role_node("gamble_dealer")
	if dealer:
		_say(dealer, t("Ne? Benim elime mi laf ediyorsun?"))
	await get_tree().create_timer(1.2).timeout
	if not cheated_any:
		# dürüst masaya iftira: ev sahibi kapı dışarı eder
		_ban(900.0)
		_close()
		Hud.dialog(t("Oyabun (Ev Sahibi)"), t("Benim masamda hile yok. İftira atanın yeri kapının dışı. Bir süre buraya gelme."), [{"label": t("Çık"), "cb": func(): Interiors.inst.exit()}])
		return
	if not house["violent"]:
		var back := cheated_loss
		Game.profile["ryo"] = int(Game.profile.get("ryo", 0)) + back
		net += back
		_ban(600.0)
		if dealer:
			dealer.queue_free()
		_close()
		Hud.dialog(t("Oyabun (Ev Sahibi)"), (t("...Doğru söylüyorsun. Bu adam benim adımı da kirletmiş. Kaybettiğin %d Ryō geri; şimdi git, bu gece başka masa yok.") % back) if back > 0 else t("...Doğru söylüyorsun. Bu adam benim adımı da kirletmiş. Şimdi git, bu gece başka masa yok."), [{"label": t("Çık"), "cb": func(): Interiors.inst.exit()}])
		return
	# sert ev: zarcı ve fedailer saldırır
	if boss:
		_say(boss, t("Ağzını açmamalıydın. Yakalayın!"))
	var foes := []
	for key in ["gamble_dealer", "gamble_guard"]:
		for n in I.npcs.duplicate():
			if is_instance_valid(n) and n.has_meta(key):
				foes.append([n.global_position, String(n.get("display")), n])
	_close()
	for f in foes:
		_spawn_foe(f[0], f[1], int(house["lv"]))
		f[2].queue_free()
	Hud.msg(t("Kumarhanenin adamları üstüne geliyor!"), Color(1, 0.4, 0.3), 4.0)


func _ban(sec: float) -> void:
	var ban: Dictionary = Game.profile.get("gamble_ban", {})
	ban[vid] = Aging.clock() + sec
	Game.profile["gamble_ban"] = ban


func _role_node(key: String) -> Node3D:
	for n in I.npcs:
		if is_instance_valid(n) and n.has_meta(key):
			return n
	return null


static func _spawn_foe(at: Vector3, nm: String, lv: int, ryo := 0) -> Enemy:
	var a := Enemy.archetype("bandit", randi() % 3)
	a["name"] = nm
	a["ryo"] = 40 + lv * 6 + ryo
	LazyFx.g("Stats").npc_ninja(a, lv, 1.0)
	a["skill"] = clampf(0.15 + lv * 0.01, 0.15, 0.45)
	var e := Enemy.new()
	e.setup(a)
	e.set_meta("faction", "bandit")
	Game.player.get_tree().current_scene.add_child(e)
	e.global_position = at
	e.home = at
	e.team = "enemy"
	e.target = Game.player
	e.state = "chase"
	return e


## Interiors.exit'ten: kapının önüne çıkınca kaybeden kumarbaz (ve arkadaşları) bekliyorsa saldırır. Görevde olay yok.
static func outside(p: Vector3) -> void:
	var g: Dictionary = Game.profile.get("gamble_grudge", {})
	if g.is_empty():
		return
	Game.profile.erase("gamble_grudge")
	if Missions.quiet() or Aging.clock() - float(g.get("t", 0.0)) > 900.0:
		return
	var n := int(g.get("n", 1))
	var lv := int(g.get("lv", 12))
	for i in n + 1:
		var a := TAU * float(i) / float(n + 1) + 0.6
		var q: Vector3 = Missions.open_ground(p + Vector3(cos(a), 0, sin(a)) * 6.0, 3.0)
		_spawn_foe(q, String(g.get("name", t("Bakuto (Kumarbaz)"))) if i == 0 else t("Kumarbazın Arkadaşı"), lv + (2 if i == 0 else 0), int(g.get("ryo", 0)) / 2 if i == 0 else 0)
	Hud.msg(t("%s kapıda bekliyormuş: \"Paramı geri ver!\"") % String(g.get("name", "")), Color(1, 0.45, 0.35), 5.0)


# ================================================================== arayüz
func _build_ui() -> void:
	var UI = LazyFx.g("UI")
	ui = CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.ink_panel(0.88, 18))
	box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	box.position = Vector2(-560, -330)
	box.custom_minimum_size = Vector2(520, 0)
	ui.add_child(box)
	var v = UI.vbox(10)
	box.add_child(v)
	v.add_child(UI.label(t("Kumarhane — %s") % GH.NAME[game], 26, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	info_lbl = UI.label("", 17, UI.TEXT)
	v.add_child(info_lbl)
	rows.clear()
	for k in 2:
		var h = UI.hbox(8)
		v.add_child(h)
		var l := Button.new()
		l.text = "◀"
		l.pressed.connect(func(): row = k; _shift(-1))
		var lab = UI.label("", 18, UI.TEXT)
		lab.custom_minimum_size = Vector2(380, 0)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var r := Button.new()
		r.text = "▶"
		r.pressed.connect(func(): row = k; _shift(1))
		h.add_child(l)
		h.add_child(lab)
		h.add_child(r)
		rows.append([h, lab])
	act_btn = Button.new()
	act_btn.custom_minimum_size = Vector2(480, 44)
	act_btn.pressed.connect(func(): _act())
	v.add_child(act_btn)
	acc_btn = Button.new()
	acc_btn.custom_minimum_size = Vector2(480, 40)
	acc_btn.text = t("Hileyi açığa çıkar [R]")
	acc_btn.pressed.connect(func(): accuse())
	v.add_child(acc_btn)
	var lv := Button.new()
	lv.custom_minimum_size = Vector2(480, 40)
	lv.text = t("Masadan kalk [Esc]")
	lv.pressed.connect(func(): leave())
	v.add_child(lv)
	log_lbl = UI.label("", 16, UI.MUTED)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_lbl.custom_minimum_size = Vector2(480, 220)
	v.add_child(log_lbl)


func _choices() -> Array:
	match game:
		"chohan": return [t("Chō (çift)"), t("Han (tek)")]
		"chobo", "tehonbiki": return ["1", "2", "3", "4", "5", "6"]
		"oicho": return [t("Kart çek"), t("Dur")] if phase == "choose" else []
	return []


func _shift(s: int) -> void:
	if busy and phase != "choose":
		return
	if row == 0 and not (game in ["chinchiro", "oicho"] and phase != ""):
		bet_i = clampi(bet_i + s, 0, BETS.size() - 1)
		while bet_i > 0 and BETS[bet_i] > mini(int(house["max"]), int(Game.profile.get("ryo", 0))):
			bet_i -= 1
	elif row == 1:
		var c := _choices()
		if not c.is_empty():
			pick = (pick + s + c.size()) % c.size()
	Sfx.play("click")
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(ui):
		return
	var pr := Game.profile
	info_lbl.text = t("Kesende: %d Ryō   ·   Bu gece: %s%d   ·   Masa sınırı: %d") % [int(pr.get("ryo", 0)), "+" if net >= 0 else "", net, int(house["max"])]
	rows[0][1].text = t("Bahis:  %d Ryō") % _bet()
	var c := _choices()
	rows[1][0].visible = not c.is_empty()
	if not c.is_empty():
		pick = clampi(pick, 0, c.size() - 1)
		rows[1][1].text = (t("Seçim:  %s") % c[pick]) if game != "oicho" else c[pick]
	for k in 2:
		rows[k][1].modulate = Color(1, 0.85, 0.3) if k == row else Color(1, 1, 1)
	var a := ""
	match game:
		"chohan", "chobo", "tehonbiki":
			a = t("Bahsi koy [Boşluk]") if phase == "bet" else t("Bekle...")
		"chinchiro":
			a = t("Zarları kâseye at [Boşluk]") if phase in ["", "p"] else t("Kâseci atıyor...")
		"oicho":
			a = t("Kartları dağıt [Boşluk]") if phase == "" else (t("Karar ver [Boşluk]") if phase == "choose" else t("Bekle..."))
	act_btn.text = a
	act_btn.disabled = busy and phase != "choose"
	acc_btn.modulate = Color(1, 0.6, 0.35) if noticed else Color(1, 1, 1, 0.75)
	log_lbl.text = "\n".join(log_lines.slice(-7))


func _log(s: String) -> void:
	log_lines.append(s)
	_refresh()


func _dealer_say(s: String) -> void:
	_log("— " + s)
	var d := _role_node("gamble_dealer")
	if d:
		_say(d, s)


func _say(n: Node, s: String) -> void:
	if n and is_instance_valid(n) and n.has_method("say"):
		n.call("say", s)


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_ESCAPE:
			leave()
		KEY_SPACE, KEY_ENTER:
			_act()
		KEY_R:
			accuse()
		KEY_UP:
			row = 0
			_refresh()
		KEY_DOWN:
			row = 1 if not _choices().is_empty() else 0
			_refresh()
		KEY_LEFT:
			_shift(-1)
		KEY_RIGHT:
			_shift(1)
		_:
			return
	get_viewport().set_input_as_handled()
