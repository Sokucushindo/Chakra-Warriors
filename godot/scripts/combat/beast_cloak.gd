class_name BeastCloak
extends Node
## Jinchūriki modları (X):
##   X dokun: Sürüm 1 pelerin (1→4 kuyruk) → Sürüm 2 → Tam Kuyruklu Canavar dönüşümü; en üst seviyede X = Kuyruklu Canavar Topu
##   X basılı (açıkken): modu kapat   •   X basılı (kapalıyken, savaş dışında): zihin dünyası
##   Tam dönüşümde: sol tık canavara özgü pençe, sağ tık Kuyruklu Canavar Topu
##   Canavarın kendi teknikleri (BijuuArts): [R] 1. teknik (Sürüm 1), [T] 2. teknik (3+ kuyruk), [C] 3. teknik (Sürüm 2 ve üstü)
## Güven (bağ) düşükken üst seviyeler canavarın kontrolü ele geçirmesine (öfke krizi) yol açabilir.

const NAMES := ["", "Sürüm 1 — Tek Kuyruk", "Sürüm 1 — İki Kuyruk", "Sürüm 1 — Üç Kuyruk", "Sürüm 1 — Dört Kuyruk", "Sürüm 2", "Tam Dönüşüm"]
const SAFE_TRUST := [0.0, 0.0, 0.0, 20.0, 35.0, 55.0, 70.0]

var p: Player
var c: PlayerCombat
var level = 0
var held = -1.0
var bomb_cd = 0.0
var rampage_t = 0.0
var cloak_mesh: MeshInstance3D
var mat: ShaderMaterial
var tails: Array = []        # [Node3D segmentleri]
var ears: Node3D
var tail_root: Node3D
var rig: BeastRig            # tam dönüşüm modeli
var saved_cam = 5.5
var t = 0.0
var tech_cd := {}            # teknik anahtarı -> kalan bekleme
const TECH_KEYS := ["throw", "tool_next", "charge"]
const TECH_LABEL := ["R", "T", "C"]
const TECH_NEED := [1, 3, 5, 6, 6, 6]   # 4-5: Bijū Ōgi epik teknikler yalnız Tam Dönüşümde; 6: canavara özgü ek (Byōen Hōka) yalnız Tam Dönüşümde


func setup(combat: PlayerCombat) -> void:
	c = combat
	p = combat.p


func beast_id() -> String:
	return ride_id if ride_id != "" else TailedBeasts.player_jinchuriki()


## Mangekyō ile çağrılmış canavara binme (F): oyuncu o canavara tam dönüşür ve onu kendisi yönetir (pençe kombosu, Kuyruklu
## Canavar Topu, R/T/C teknikleri). Kalan çağırma süresi işler; F ile ya da süre / chakra bitince inilir, süre kaldıysa canavar
## yanında yeniden yapay zekâyla savaşır. Sharingan tuttuğu için güven düşüklüğünden kontrol kaybı ve pelerin yanığı yok.
var ride_id := ""
var ride_life := 0.0
var ride_phase := 1   # On Kuyruk: bindiğin formu (üçüncü formda insansı model) binişte ve inişte korur
var _ride_ending := false


func ride_start(b) -> void:
	if b == null or not is_instance_valid(b):
		return
	if level > 0:
		deactivate()   # kendi pelerinin açıksa önce kapanır (iki canavar aynı anda olmaz)
	# 2026-12-03 Discord: Susanoo açıkken binince Susanoo kalıyor, karakter canavarın üstünde yanlış yere oturuyordu.
	# Modlar üst üste binmez: binişte Susanoo dağılır
	var ey = c.modes.eyes if c and c.modes else null
	if ey != null and bool(ey.get("susanoo")):
		ey._end_susanoo()
	ride_id = String(b.id)
	ride_life = float(b.ally_life)
	ride_phase = int(b.get("phase")) if b.get("phase") != null else 1
	var at: Vector3 = b.global_position
	b.dead = true
	b.queue_free()
	p.global_position = Vector3(at.x, maxf(at.y, p.global_position.y), at.z)
	p.velocity = Vector3.ZERO
	set_level(6)
	Hud.banner("BİJŪ'YA BİNDİN", "%s artık senin kontrolünde (%d sn)  •  Sol tık: pençe  •  Sağ tık / X: Kuyruklu Canavar Topu  •  F: in" % [String(LazyFx.g("BeastModels").INFO[ride_id]["name"]).split(" — ")[0], int(ride_life)], chakra_col())


func ride_end(respawn := true) -> void:
	if ride_id == "" or _ride_ending:
		return
	_ride_ending = true
	_ride_cast_release()
	_ride_seat = Vector3.INF
	if is_instance_valid(p) and p.model:
		p.model.position = Vector3.ZERO
	var id := ride_id
	var life := ride_life
	set_level(0)
	ride_id = ""
	_ride_ending = false
	if respawn and life > 1.5 and is_instance_valid(p):
		var b = TailedBeast.new()
		b.setup(id)
		var q = Missions.open_ground(p.global_position + p.face_dir() * 12.0, 20.0)
		p.get_tree().current_scene.add_child(b)
		b.global_position = q
		b.home = q
		b.make_ally(p, life)
		if id == "jubi" and WorldJubi.is_mine():
			WorldJubi.actor = b   # Gedō Mazō ile diriltilmiş kendi On Kuyruk'un: dünya kaydı yine bu canavar (ikincisi doğmaz)
			b.display_name = "Jūbi (emrinde)"
			if ride_phase > 1:
				b.set_form(ride_phase)   # sırtından indiğin formda kalır
		Hud.msg("%s yanında savaşmaya devam ediyor (%d sn)." % [String(LazyFx.g("BeastModels").INFO[id]["name"]).split(" — ")[0], int(life)], chakra_col())
	else:
		Hud.msg("Sharingan bağı çözüldü: canavar geri döndü.", Color(0.85, 0.85, 0.9))


## Bindiğin canavarın kafasında ayakta durursun (kanon: çağıran, çağrısının başında durur): karakterin görünür, ayakları
## kafanın tepesine basar, kafa döndükçe onunla gider. Tekerlekle yakınlaşınca kamera karakterinin arkasına iner.
var _ride_seat := Vector3.INF
## Binici, canavar o karede hareket ettikten SONRA kafaya konur: eskiden canavarın dönüşünden ve kafa hareketinden önce
## konuyordu, karakter her kare kafanın bir önceki yerinde kalıp titriyor, dönüşlerde bir kare metrelerce uzağa düşüp
## görünüp kayboluyordu (ölçüm: tests/dbg_ride_flick.gd).
## FİZİK adımında yapılır: oyuncu ve çocukları fizik adımları arasında yumuşatılarak çizilir; çizim karesinde konunca fizik
## adımı görüntüyü her seferinde gövde merkezine (canavarın içine) geri alıyor, çizim ikisi arasında gidip geliyordu.
class RideLate extends Node:
	var bc
	func _physics_process(_dt: float) -> void:
		if is_instance_valid(bc) and bc.ride_id != "" and bc.level == 6:
			bc._ride_stand()


var _ride_late: Node = null
func _ride_late_ensure() -> void:
	if _ride_late == null or not is_instance_valid(_ride_late):
		_ride_late = RideLate.new()
		_ride_late.bc = self
		_ride_late.process_physics_priority = 5000
		add_child(_ride_late)


## Binerken kendi tekniğin (2026-11-28, kullanıcı: "tepesine binerken skill basarsak atabilelim, olduğu yerde dursun, yukarıdan
## aşağı sallasın"): gövden aslında canavarın merkezinde durur (yalnız görüntün kafadadır), teknikler karından çıkıyordu.
## Mühür başlayınca gövden gerçekten kafanın tepesine çıkar, canavar olduğu yerde kalır; teknik bitince geri iner.
var _cast_hold := 0.0
var _cast_anchor := Vector3.INF
func _ride_cast_release() -> void:
	if _cast_anchor != Vector3.INF:
		if is_instance_valid(p):
			p.global_position = _cast_anchor
			p.velocity = Vector3.ZERO
		if is_instance_valid(rig):
			rig.position = Vector3.ZERO
		if is_instance_valid(p):
			p.reset_physics_interpolation()
		_cast_anchor = Vector3.INF
	_cast_hold = 0.0


func _ride_stand() -> void:
	if not is_instance_valid(rig) or rig.head == null or p.model == null:
		return
	if _ride_seat == Vector3.INF:
		_ride_seat = Summon.head_top_of(rig.head)
		if _ride_seat == Vector3.INF:
			_ride_seat = Vector3.ZERO
		p.cam_range.x = 3.5
	rig.rotation.y = p.facing   # dönüş de aynı fizik adımında: yoksa dönerken binici kafanın bir önceki açısında kalır (kafa merkezden 35 m uzakta)
	var casting: bool = p.combat != null and String(p.combat.action) == "cast"
	if casting:
		_cast_hold = 1.3   # salınımdan sonra akış / alev sürerken de kafada kal
	else:
		_cast_hold = maxf(0.0, _cast_hold - get_physics_process_delta_time())
	var h := float(rig.get_meta("cam_h", 30.0))
	p.model.visible = true
	if _cast_hold > 0.0:
		var first := _cast_anchor == Vector3.INF
		if first:
			_cast_anchor = p.global_position
		rig.global_position = _cast_anchor
		var top2: Vector3 = rig.head.global_transform * _ride_seat
		p.global_position = top2
		rig.global_position = _cast_anchor   # gövde yukarı çıkınca canavar onunla kalkmasın
		p.velocity = Vector3.ZERO
		p.model.global_position = top2
		var d2: Vector3 = top2 - _cast_anchor
		p.ride_cam_lift(h * 0.8 - d2.y, 0.0, Vector3.ZERO)
		var kk := clampf((p.cam_dist - 7.0) / maxf(1.0, p.cam_range.y * 0.3 - 7.0), 0.0, 1.0)
		p.cam_shift = -Vector3(d2.x, 0, d2.z) * kk   # uzak kamerada hedef canavarın merkezinde kalsın (kamera sıçramasın)
		if first:
			p.reset_physics_interpolation()   # kafaya çıkış bir adımda: aradaki 35 m süpürülerek çizilmesin
		return
	if _cast_anchor != Vector3.INF:
		_ride_cast_release()
	var top: Vector3 = rig.head.global_transform * _ride_seat
	p.model.global_position = top
	if p.combat == null or not p.combat.busy():
		p.model.play("idle", 0.2)
	p.ride_cam_lift(h * 0.8, top.y - p.global_position.y, Vector3(top.x - p.global_position.x, 0, top.z - p.global_position.z))


func max_level() -> int:
	var id = beast_id()
	if id == "":
		return 0
	if id == "raiju":
		return 2
	return 6


func chakra_col() -> Color:
	# Kurama ile tam bağ (Sürüm 2+): altın "Kurama Bağı" pelerini
	if beast_id() == "kurama" and level >= 5 and TailedBeasts.trust() >= 55.0:
		return Color(1.0, 0.82, 0.28)
	return LazyFx.g("BeastModels").INFO.get(beast_id(), LazyFx.g("BeastModels").INFO["kurama"])["chakra"]


func handle_input(e: InputEvent) -> bool:
	if e.is_action_pressed("beast"):
		if beast_id() == "":
			Hud.msg("İçinde mühürlü bir canavar yok. (Bir Kuyruklu Canavarı yenip kendine mühürle)", Color(0.7, 0.8, 1))
			return true
		held = 0.0
		return true
	if e.is_action_released("beast") and held >= 0.0:
		var h = held
		held = -1.0
		if h < 0.45 and rampage_t <= 0.0:
			_tap()
		return true
	if level == 6 and rampage_t <= 0.0:
		if e.is_action_pressed("attack"):
			_giant_swipe()
			return true
		if e.is_action_pressed("guard"):
			_bomb()
			return true
	return false


func _tap() -> void:
	if level < max_level():
		set_level(next_level(level, beast_tails(beast_id())))
	else:
		_bomb()


## Canavarın kuyruk sayısı
static func beast_tails(id: String) -> int:
	return int(LazyFx.g("BeastModels").INFO.get(id, {}).get("tails", 4))


## Anime: Sürüm 1 pelerin canavarın kendi kuyruk sayısını geçemez (en çok 4) — iki kuyruklu canavar 1 -> 2 kuyruk -> Sürüm 2;
## eskiden her canavar 4 kuyruğa kadar sayıyordu ("2 kuyruklu canavar 4 kuyruk açtı"). Oyuncu ve düşman jinchūriki ORTAK.
static func next_level(l: int, tails: int) -> int:
	var n = l + 1
	if n >= 1 and n <= 4 and n > mini(4, maxi(1, tails)):
		n = 5
	return n


## Teknik şartı (kuyruk sayısına göre): 3 kuyruk isteyen teknik iki kuyruklu canavarda Sürüm 2'de açılır
static func tech_need(i: int, tails: int) -> int:
	var n = int(TECH_NEED[i])
	if n >= 1 and n <= 4 and n > mini(4, maxi(1, tails)):
		n = 5
	return n


## Sürüm 2'nin koyu rengi: Kurama kara-kırmızı, diğer canavarlar kendi chakrasının koyusu (eskiden hepsi kırmızıya karışıp mor/kahve oluyordu)
static func v2_dark(id: String) -> Color:
	if id == "kurama":
		return Color(0.35, 0.02, 0.02)
	var cc: Color = LazyFx.g("BeastModels").INFO.get(id, LazyFx.g("BeastModels").INFO["kurama"])["chakra"]
	return cc.darkened(0.62)


## Seviye adı (kuyruk sayısıyla)
static func level_name(l: int) -> String:
	if l >= 1 and l <= 4:
		return "Sürüm 1 — %s Kuyruk" % ["Tek", "İki", "Üç", "Dört"][l - 1]
	return NAMES[clampi(l, 0, NAMES.size() - 1)]


func set_level(l: int) -> void:
	if l > 0 and level == 0 and c and c.modes and c.modes.has_method("exclusive"):
		c.modes.exclusive("beast")   # (etkisiz: modlar artık üst üste açılır, her biri chakra yer)
	var before = level
	if l <= 0:
		deactivate()
		return
	if l >= 1 and l <= 4 and l > mini(4, beast_tails(beast_id())):
		l = 5   # canavarın kuyruğundan fazla Sürüm 1 kuyruğu yok
	level = clampi(l, 0, max_level())
	var tr = TailedBeasts.trust()
	var col = chakra_col()
	Buffs.add("beast", 9999.0, {"melee": 1.1 + level * 0.08, "speed": 1.05 + level * 0.04, "armor": maxf(0.6, 1.0 - level * 0.06), "jutsu": 1.05 + level * 0.06})
	Hud.banner("JİNCHŪRİKİ: %s" % level_name(level).to_upper(), "Güven %d/100%s" % [int(tr), "  —  DİKKAT: canavar kontrolü ele geçirebilir!" if tr < SAFE_TRUST[level] else ""], col)
	var hint = tech_hint()
	if hint != "":
		Hud.msg(hint, col.lightened(0.3), 6.0)
	Sfx.play("roar", p.global_position, 1.3 - level * 0.08, 0.7)
	LazyFx.g("BeastFX").cloak_pulse(p.global_position, col, 6.0 + level * 3.0)
	if Game.world:
		Game.world.env.add_shake(0.3 + level * 0.15)
	if level == 6:
		_full_transform()
	else:
		if before == 6:
			_end_transform()
		_ensure_cloak()
		_set_tails(mini(level, int(LazyFx.g("BeastModels").INFO.get(beast_id(), {}).get("tails", 4))) if level <= 4 else int(LazyFx.g("BeastModels").INFO.get(beast_id(), {}).get("tails", 4)))   # iki kuyruklu canavar 4 kuyruklu pelerin çıkarmasın
		mat.set_shader_parameter("col", chakra_col())
		mat.set_shader_parameter("dark", 0.85 if level == 5 and chakra_col() == LazyFx.g("BeastModels").INFO.get(beast_id(), {}).get("chakra", Color.BLACK) else 0.0)
		mat.set_shader_parameter("dark_col", v2_dark(beast_id()))
		mat.set_shader_parameter("grow", 0.05 + level * 0.012)


func deactivate() -> void:
	if ride_id != "" and not _ride_ending:
		ride_end(true)
		return
	if level == 6:
		_end_transform()
	level = 0
	Buffs.remove("beast")
	if is_instance_valid(cloak_mesh):
		cloak_mesh.queue_free()
	if is_instance_valid(tail_root):
		var ba = tail_root.get_parent()
		if ba:
			ba.queue_free()
	if is_instance_valid(ears):
		ears.queue_free()
	tails.clear()
	cloak_mesh = null
	tail_root = null
	Hud.msg("Chakra pelerini söndü.", Color(0.7, 0.8, 1))


# ------------------------------------------------------------------ pelerin görseli
func _ensure_cloak() -> void:
	if is_instance_valid(cloak_mesh) and cloak_mesh.get_parent() != null and cloak_mesh.get_parent() == p.model.skel:
		return
	var d = build_cloak(p.model, chakra_col())
	mat = d["mat"]
	cloak_mesh = d["mesh"]
	ears = d["ears"]
	tail_root = d["tail_root"]


func _set_tails(n: int) -> void:
	for tl in tails:
		if is_instance_valid(tl[0]):
			tl[0].queue_free()
	tails = build_tails(tail_root, n, level, mat)


## Pelerin görseli (oyuncu ve düşman jinchūriki ORTAK): gövde kabuğu shader'ı, chakra kulakları, kuyruk kökü
static func build_cloak(m: CharacterModel, col: Color) -> Dictionary:
	var mt = ShaderMaterial.new()
	mt.shader = load("res://shaders/beast_cloak.gdshader")
	mt.set_shader_parameter("col", col)
	var cm = MeshInstance3D.new()
	cm.mesh = m.body_mesh.mesh
	m.skel.add_child(cm)
	cm.skin = m.body_mesh.skin
	cm.skeleton = cm.get_path_to(m.skel)
	cm.material_override = mt
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# chakra kulakları (kafaya bağlı)
	var hc = m._head_center()
	var eb = MB.new()
	for sx in [-1.0, 1.0]:
		eb.add("cone", Vector3(0.09 * sx, 0.16, -0.02), Vector3(0.09, 0.22, 0.06), Color.WHITE, Vector3(0, 0, -18 * sx), 6)
	var er = m._mesh_on("Head", eb.build(null), Transform3D(Basis.IDENTITY, hc))
	er.material_override = mt
	# kuyruk kökü (kalça, arkaya)
	var hp = m.skel.get_bone_global_rest(m.skel.find_bone("Hips")).origin
	var ba = m._attach("Hips", Transform3D(Basis.IDENTITY, hp + Vector3(0, 0.0, -0.16)))
	return {"mat": mt, "mesh": cm, "ears": er, "tail_root": ba.get_child(0)}


## n kuyruk (seviye 5+ uzun kuyruklar); [kök, segmentler...] listesi döner
static func build_tails(tail_root: Node3D, n: int, lvl: int, mt: Material) -> Array:
	var out = []
	var length = 1.3 if lvl <= 4 else 2.2
	for i in n:
		var yaw = 0.0 if n == 1 else lerpf(-55.0, 55.0, float(i) / (n - 1))
		var root = Node3D.new()
		tail_root.add_child(root)
		root.rotation = Vector3(deg_to_rad(-35.0), deg_to_rad(180.0 + yaw), 0)
		var segs = [root]
		var parent = root
		var nseg = 7
		for k in nseg:
			var sg = Node3D.new()
			sg.position = Vector3(0, 0, length / nseg) if k > 0 else Vector3.ZERO
			parent.add_child(sg)
			var mi = MeshInstance3D.new()
			var sm = SphereMesh.new()
			var r = lerpf(0.13, 0.2, sin(float(k) / nseg * PI)) * (1.0 - pow(float(k) / nseg, 3.0) * 0.8)
			sm.radius = r
			sm.height = length / nseg * 1.8
			sm.radial_segments = 8
			sm.rings = 4
			mi.mesh = sm
			mi.rotation.x = PI * 0.5
			mi.position = Vector3(0, 0, length / nseg * 0.5)
			mi.material_override = mt
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sg.add_child(mi)
			segs.append(sg)
			parent = sg
		out.append(segs)
	return out


# ------------------------------------------------------------------ tam dönüşüm
func _full_transform() -> void:
	if is_instance_valid(cloak_mesh):
		cloak_mesh.visible = false
	if is_instance_valid(ears):
		ears.visible = false
	for tl in tails:
		if is_instance_valid(tl[0]):
			tl[0].visible = false
	var id = beast_id()
	var h = maxf(22.0, float(LazyFx.g("BeastModels").INFO[id]["height"]) * 0.4)
	if ride_id != "":
		h = float(LazyFx.g("BeastModels").INFO[id]["height"])   # 2026-12-03 Discord: binilen canavar dışarıdaki boyuyla aynı (0.4'e küçülüyordu)
	if id == "jubi" and ride_id == "jubi" and ride_phase > 1:
		LazyFx.g("BeastModels").jubi_form = ride_phase
	rig = LazyFx.g("BeastModels").build(id, h)
	LazyFx.g("BeastModels").jubi_form = 1
	p.add_child(rig)
	rig.remove_colliders()   # oyuncunun kendi canavarı ona çarpmasın
	rig.show_weak(false)
	# kendi canavarın: kameraya yakın kısımlar (kuyruklar, sırt) noktalı şeffaflaşır, ekranı kapatmaz
	var fades := {}
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader and String((m as ShaderMaterial).shader.resource_path).ends_with("beast.gdshader"):
			if not fades.has(m):
				fades[m] = m.duplicate()
				fades[m].set_shader_parameter("near_fade", h * 1.1)
			mi.material_override = fades[m]
	p.model.visible = false
	rig.set_meta("cam_h", h)
	LazyFx.g("BeastSus").cam(p)   # kamera canavarın boyuna göre: omuz üstünden, tüm gövde ve önündeki alan görünür
	p.cam.far = maxf(p.cam.far, 6000.0)
	Buffs.add("beast", 9999.0, {"melee": 1.5, "speed": 1.5, "armor": 0.6, "jutsu": 1.2})
	LazyFx.g("BeastFX").erupt(p.global_position + Vector3.UP * h * 0.4, h, chakra_col())
	LazyFx.g("BeastSus").sync(p)   # Susanoo açıksa canavar onu zırh olarak giyer
	Hud.banner("KUYRUKLU CANAVAR", "%s ile tam dönüşüm!  Sol tık: pençe  •  Sağ tık / X: Kuyruklu Canavar Topu" % LazyFx.g("BeastModels").INFO[id]["name"].split(" — ")[0], chakra_col())


func _end_transform() -> void:
	if is_instance_valid(rig):
		LazyFx.g("BeastFX").vanish(p.global_position + Vector3.UP * 3.0, 8.0, chakra_col())
		rig.queue_free()
	rig = null
	LazyFx.g("BeastSus").sync(p)
	p.model.visible = true
	LazyFx.g("BeastSus").cam(p)
	if is_instance_valid(cloak_mesh):
		cloak_mesh.visible = true
	if is_instance_valid(ears):
		ears.visible = true


## Tam dönüşüm düz vuruş kombosu (kullanıcı 2026-11-11): sol pençe → sağ pençe → ısırık (dört ayaklı) / iki elle yere çakma (dik)
## → kuyruk savuruşu bitirişi (çevresindeki her şey savrulur). Basış aralığı 1.1 sn'yi geçerse baştan başlar.
var combo_i := 0
var combo_t := 0.0
var combo_busy := 0.0


func _giant_swipe() -> void:
	if not is_instance_valid(rig) or combo_busy > 0.0:
		return
	var now = Time.get_ticks_msec() * 0.001
	if now - combo_t > 1.1:
		combo_i = 0
	combo_t = now
	var step = combo_i
	combo_i = (combo_i + 1) % 4
	var h = rig.height_m
	var lt = c.lock_target
	var dir = p.cam_forward()
	if lt and is_instance_valid(lt) and not lt.is_dead():
		dir = (lt.global_position - p.global_position)
		dir.y = 0
		dir = dir.normalized()
		p.facing = atan2(-dir.x, -dir.z)
	var id = beast_id()
	var dmg = 60.0 * LazyFx.g("Stats").melee_mult(Game.profile)
	var acts = ["swipe_l", "swipe_r", "bite" if rig.quadruped else "slam", "tail"]
	var durs = [0.55, 0.55, 0.85, 0.9]
	var hit_at = [0.25, 0.25, 0.5 if rig.quadruped else 0.55, 0.3]
	rig.play_action(acts[step], durs[step])
	combo_busy = durs[step] * 0.7
	p.input_locked = maxf(p.input_locked, durs[step] * 0.5)
	get_tree().create_timer(hit_at[step]).timeout.connect(_combo_hit.bind(step, dir, h, id, dmg))


func _combo_hit(step: int, dir: Vector3, h: float, id: String, dmg: float) -> void:
	if not is_instance_valid(rig):
		return
	match step:
		0, 1:
			var pt = p.global_position + dir * h * 0.5 + Vector3.UP * h * 0.2
			var got = LazyFx.g("BijuuArts").melee(p, id, pt, h * 0.3, dmg, dir)
			Combat.hit_zone(p, p.global_position, dir, h * 0.85, 60.0, h * 1.1, {"dmg": dmg, "knock": 22.0, "launch": 4.0, "kind": "heavy", "dir": dir}, got)
			Sfx.play("whoosh", pt, 0.5)
		2:
			if rig.quadruped:
				var pt = rig.mouth_pos() + dir * h * 0.15
				LazyFx.g("BijuuArts").melee(p, id, pt, h * 0.32, dmg * 1.4, dir)
				Sfx.play("hit_heavy", pt, 0.6)
			else:
				var c2 = p.global_position + dir * h * 0.45
				c2.y = Game.ground_height(c2.x, c2.z)
				Combat.hit_sphere(p, c2 + Vector3.UP * 2.0, h * 0.5, {"dmg": dmg * 1.5, "knock": 28.0, "launch": 14.0, "kind": "heavy"})
				LazyFx.g("BijuuArts").melee(p, id, c2 + Vector3.UP * h * 0.05, h * 0.35, dmg * 0.3, dir)
				LazyFx.g("BeastFX").slam_cracks(c2, h * 0.25)
				rig.land_fx()
		3:
			# kuyruk savuruşu: 360° — etrafı süpürür, en çok savuran vuruş
			Combat.hit_sphere(p, p.global_position + Vector3.UP * h * 0.2, h * 0.8, {"dmg": dmg * 1.6, "knock": 45.0, "launch": 10.0, "kind": "heavy"})
			LazyFx.g("BeastFX").tail_sweep(p.global_position, chakra_col(), h * 1.6)
			Sfx.play("whoosh", p.global_position, 0.35)
			if Game.world:
				Game.world.env.add_shake(0.6)


## Kuyruklu Canavar Topu (pelerin seviyesine göre boy/hasar)
func _bomb() -> void:
	if bomb_cd > 0.0:
		Hud.msg("Kuyruklu Canavar Topu hazırlanıyor (%.1f)" % bomb_cd, chakra_col())
		return
	if level < 2:
		Hud.msg("Top için en az iki kuyruklu pelerin gerekir.", chakra_col())
		return
	var cost = 25.0 + level * 8.0
	if p.chakra < cost:
		Hud.msg("Yeterli chakra yok!", Color(0.6, 0.8, 1))
		return
	p.chakra -= cost
	bomb_cd = 8.0 - level * 0.6
	var from: Vector3
	var size: float
	var epic = level == 6 and is_instance_valid(rig) and beast_id() != "gyuki"
	if level == 6 and is_instance_valid(rig):
		if not epic:
			rig.play_action("ball", 1.2)
		from = rig.mouth_pos()
		size = rig.height_m * 0.07
	else:
		from = p.global_position + Vector3.UP * 1.6 + p.face_dir() * 1.2
		size = 0.6 + level * 0.25
	var aim_b = p.aim_point()
	var lt = c.lock_target
	if lt and is_instance_valid(lt) and not lt.is_dead():
		aim_b = lt.global_position + Vector3.UP * float(lt.height) * 0.5   # kilitliyse hedefe (teknikler gibi)
	var dir = (aim_b - from).normalized()
	var dmg = (40.0 + level * 15.0) * LazyFx.g("Stats").jutsu_mult(Game.profile)
	if epic:
		# anime Bijūdama: yere basar, top ağzının önünde başı kadar büyür, yutar, fırlatır — dev patlama
		var D = rig.height_m * 0.34
		var T = 2.4 * 0.86
		rig.play_action("bijudama", 2.4)
		bomb_cd = 10.0
		LazyFx.g("BijudamaFX").charge(rig.mouth, D, T)
		get_tree().create_timer(T).timeout.connect(func():
			if not is_instance_valid(rig) or level != 6 or p.is_dead():
				return
			var f2 = LazyFx.g("BijudamaFX").muzzle(rig.mouth, D * 0.4)
			var a2 = p.aim_point()
			if lt and is_instance_valid(lt) and not lt.is_dead():
				a2 = lt.global_position + Vector3.UP * float(lt.height) * 0.5
			TailedBeasts.fire_ball(p, f2, (a2 - f2).normalized(), D * 0.5, chakra_col(), dmg * 2.2, 85.0))
		return
	var delay = 0.9 if level == 6 else 0.4
	if beast_id() == "gyuki":
		# Gyūki: Renzoku Bijūdama — art arda dört küçük top
		for i in 4:
			get_tree().create_timer(delay + i * 0.28).timeout.connect(func():
				var f3 = rig.mouth_pos() if (level == 6 and is_instance_valid(rig)) else p.global_position + Vector3.UP * 1.6 + p.face_dir() * 1.2
				var d3 = (aim_b - f3).normalized()
				TailedBeasts.fire_ball(p, f3, d3, size * 0.6, chakra_col(), dmg * 0.45, 90.0))
		return
	LazyFx.g("BijudamaFX").gather(from, size, delay)
	get_tree().create_timer(delay).timeout.connect(func():
		var f2 = rig.mouth_pos() if (level == 6 and is_instance_valid(rig)) else from
		TailedBeasts.fire_ball(p, f2, dir, size, chakra_col(), dmg, 80.0))


# ------------------------------------------------------------------ canavarın kendi teknikleri (BijuuArts)
## HUD ipucu: açık teknikler ve tuşları
func tech_hint() -> String:
	var l = LazyFx.g("BijuuArts").techs(beast_id())
	var parts = []
	for i in l.size():
		if level >= tech_need(i, beast_tails(beast_id())):
			parts.append(l[i]["name"])
	if parts.is_empty():
		return ""
	return "Slottan kullanılabilir: " + "  •  ".join(parts) + ("  •  [Sol] pençe  [Sağ] Kuyruklu Canavar Topu" if level == 6 else "")


func _scale() -> float:
	if level == 6 and is_instance_valid(rig):
		return rig.height_m / 7.0
	return 1.0 + level * 0.12


func _tech(i: int) -> void:
	var l = LazyFx.g("BijuuArts").techs(beast_id())
	if i >= l.size():
		return
	var tdef: Dictionary = l[i]
	if level < tech_need(i, beast_tails(beast_id())):
		Hud.msg("%s için en az: %s" % [tdef["name"], level_name(tech_need(i, beast_tails(beast_id())))], chakra_col())
		return
	var key: String = tdef["key"]
	# kanon (Naruto): Bijūdama Rasengan, Rasenshuriken'in şekil dönüşümünü çözmüş olanın işi
	if key == "bijudama_rasengan" and not (Game.profile.get("learned", []) as Array).any(func(j): return "rasenshuriken" in String(j) or "rasenrenshuriken" in String(j)):
		Hud.msg("Bijūdama Rasengan için önce Rasenshuriken'i öğrenmelisin.", chakra_col())
		return
	if float(tech_cd.get(key, 0.0)) > 0.0:
		Hud.msg("%s hazırlanıyor (%.1f)" % [tdef["name"], float(tech_cd[key])], chakra_col())
		return
	var cost = float(tdef["cost"]) * (1.6 if level == 6 else 1.0)
	if p.chakra < cost:
		Hud.msg("Yeterli chakra yok!", Color(0.6, 0.8, 1))
		return
	p.chakra -= cost
	tech_cd[key] = float(tdef["cd"]) * (0.75 if level == 6 else 1.0)
	var aim = p.aim_point()
	var lt = c.lock_target
	if lt and is_instance_valid(lt) and not lt.is_dead():
		aim = lt.global_position + Vector3.UP * float(lt.height) * 0.5   # kilitliyse hedefe
	var v = aim - p.global_position
	p.facing = atan2(-v.x, -v.z)
	var giant = level == 6 and is_instance_valid(rig)
	var an: Array = LazyFx.g("BijuuArts").anim(key)   # [hareket, süre, etkinin çıktığı an]
	var s = _scale()
	var from = rig.mouth_pos() if giant else p.global_position + Vector3.UP * 1.4 + p.face_dir() * 1.0
	# nişan ışını kameradan çıkar; çıkış noktası (ağız / el) kameranın çok önünde olduğundan ışın araya giren bir şeye (kendi
	# gövden, yakındaki dal, ayak dibindeki zemin) çarparsa nişan noktası çıkışın gerisinde ya da dibinde kalıyor, top oraya
	# dönüp rastgele havaya / yana gidiyordu. Nokta çıkışın en az 8 m önünde değilse top bakış yönünde uzağa atılır.
	if not (lt and is_instance_valid(lt) and not lt.is_dead()):
		var ar = p.aim_ray()
		var vd: Vector3 = ar[1]
		if (aim - from).dot(vd) < 8.0 * maxf(1.0, s * 0.5):
			aim = from + vd * 220.0
		# dev gövde (On Kuyruk: ağız onlarca metre yukarıda): nişan ışını 220 m içinde yere değmezse nokta havada kalıyor,
		# top ufka / göğe gidiyordu ("tam dönüşümde havaya sıkıyor"). Atış düz ya da yukarı çıkacaksa bakış yönünde
		# ilerideki ZEMİNE indirilir (kilitli hedef varsa bu dal çalışmaz: havadaki hedefe yine atılır).
		if giant and (aim - from).normalized().y > -0.03:
			var fd2 = Vector3(vd.x, 0.0, vd.z)
			fd2 = fd2.normalized() if fd2.length() > 0.01 else p.face_dir()
			var far2 = clampf(30.0 * s, 70.0, 420.0)
			var gp2: Vector3 = Vector3(from.x, 0.0, from.z) + fd2 * far2
			gp2.y = Game.terrain_height(gp2.x, gp2.z)
			aim = gp2
	if giant:
		rig.rotation.y = p.facing
		rig.play_action(String(an[0]), float(an[1]))
	else:
		p.model.play("throw", 0.05, 1.6, true)
	var dmg = (30.0 + level * 8.0) * LazyFx.g("Stats").jutsu_mult(Game.profile) * (1.3 if giant else 1.0)
	var ctx = {"s": s, "dmg": dmg, "from": from, "aim": aim, "tgt": c.lock_target, "col": chakra_col()}
	if giant:
		ctx["base_h"] = rig.height_m * 0.45
		ctx["from_fn"] = func() -> Vector3: return rig.mouth_pos() if is_instance_valid(rig) else p.global_position + Vector3.UP * 2.0
	var wait = float(an[1]) * float(an[2]) if giant else 0.0
	if wait > 0.02:
		# dev canavar: teknik, hareketin vuruş anında çıkar (şaha kalkıp yere çakınca, başını öne atınca...)
		get_tree().create_timer(wait).timeout.connect(func():
			if not is_instance_valid(rig) or level != 6 or p.is_dead():
				return
			ctx["from"] = rig.mouth_pos()
			LazyFx.g("BijuuArts").use(p, beast_id(), key, ctx)
			if Game.world:
				Game.world.env.add_shake(0.55))
		return
	LazyFx.g("BijuuArts").use(p, beast_id(), key, ctx)
	if Game.world:
		Game.world.env.add_shake(0.15 + (0.4 if giant else 0.0))


# ------------------------------------------------------------------ öfke krizi (güven düşükken)
func _rampage() -> void:
	rampage_t = 4.0
	p.input_locked = maxf(p.input_locked, 4.0)
	TailedBeasts.add_trust(-2.0)
	Hud.banner("KONTROLÜ KAYBEDİYORSUN!", "Canavarın öfkesi bedenini ele geçirdi...", Color(1, 0.15, 0.1))
	Sfx.play("roar", p.global_position, 0.8)
	if Game.world:
		Game.world.env.set_tint(Color(0.8, 0.05, 0.0, 0.25))
	for i in 4:
		get_tree().create_timer(0.6 + i * 0.8).timeout.connect(func():
			if level == 0: return
			Combat.hit_sphere(p, p.global_position + Vector3.UP, 8.0 + level * 2.0, {"dmg": 30.0 + level * 10.0, "knock": 20.0, "launch": 6.0, "kind": "heavy"})
			LazyFx.g("BeastFX").cloak_pulse(p.global_position, chakra_col(), 10.0 + level * 3.0)
			p.hp -= 4.0)


func _process(dt: float) -> void:
	if Game.paused or p == null:
		return
	t += dt
	bomb_cd = maxf(0.0, bomb_cd - dt)
	for k in tech_cd.keys():
		tech_cd[k] = float(tech_cd[k]) - dt
		if tech_cd[k] <= 0.0:
			tech_cd.erase(k)
	if held >= 0.0:
		held += dt
		if held >= 0.45 and level > 0:
			held = -1.0
			set_level(0)
		elif held >= 1.0 and level == 0:
			held = -1.0
			if Combat.nearest_enemy(p, 40.0) == null:
				TailedBeasts.enter_mindscape()
			else:
				Hud.msg("Savaşın ortasında zihin dünyasına giremezsin.", Color(0.8, 0.8, 0.8))
	if rampage_t > 0.0:
		rampage_t -= dt
		if rampage_t <= 0.0 and Game.world:
			Game.world.env.set_tint(Color(0, 0, 0, 0))
	if level == 0:
		return
	if ride_id != "":
		ride_life -= dt
		if ride_life <= 0.0:
			ride_end(false)
			return
		_ride_late_ensure()
	# chakra / beden
	var free_modes = Cheats.on("nomodecost")   # hile: mod bedelleri yok
	if level == 6 and not free_modes:
		p.chakra -= 5.0 * dt
		if p.chakra <= 0.0:
			p.chakra = 0.0
			Hud.msg("Chakra tükendi, dönüşüm çözüldü.", chakra_col())
			if ride_id != "":
				ride_end(true)
				return
			set_level(4 if max_level() >= 4 else 1)
			return
	else:
		p.chakra = minf(p.max_chakra, p.chakra + (2.0 + level * 2.0) * dt)
	var tr = TailedBeasts.trust()
	var unbound = bool(TailedBeasts.beasts().get(beast_id(), {}).get("unbound", false))
	if level >= 5 and tr < 55.0 and not unbound and not free_modes and ride_id == "":
		p.hp -= 1.5 * dt   # pelerin bedeni yakıyor
	var risk = maxf(0.0, SAFE_TRUST[level] - tr) / 100.0
	if unbound or free_modes or ride_id != "":
		risk = 0.0
	if risk > 0.0 and rampage_t <= 0.0 and randf() < risk * 0.12 * dt:
		_rampage()
	# kuyruk dalgası
	for i in tails.size():
		var segs: Array = tails[i]
		for k in range(1, segs.size()):
			segs[k].rotation.y = sin(t * 3.0 - k * 0.6 + i) * 0.22
			segs[k].rotation.x = sin(t * 2.3 - k * 0.5 + i * 1.7) * 0.15
	# tam dönüşüm modeli oyuncuyu izler
	if level == 6 and is_instance_valid(rig):
		rig.rotation.y = p.facing
		var hs = Vector2(p.velocity.x, p.velocity.z).length()
		rig.move_speed = clampf(hs / 15.0, 0.0, 1.0)
		rig.run_target = clampf((hs - 16.0) / 14.0, 0.0, 1.0)   # koşarken dörtnal / iri adım
		var was_air = rig.airborne
		# engebeli zeminde is_on_floor anlık kopar: ancak 0.3 sn kesintisiz havadaysa havada say (yoksa yürürken uçar gibi görünür)
		# arazi çarpışma gövdesi değil yükseklik fonksiyonu: is_on_floor çimende HEP false → oyuncunun kendi grounded bayrağı
		if p.grounded or p.is_on_floor() or p.swimming or _cast_anchor != Vector3.INF:   # teknik için kafaya çıkan gövde "havada" sayılmasın (canavar sıçrama pozuna giriyordu)
			set_meta("air_t", 0.0)
		else:
			set_meta("air_t", float(get_meta("air_t", 0.0)) + get_process_delta_time())
		rig.airborne = float(get_meta("air_t", 0.0)) > 0.3
		if was_air and not rig.airborne:
			rig.land_fx()
		var lt2 = c.lock_target
		rig.aggro = combo_busy > -2.0 or (lt2 != null and is_instance_valid(lt2))
		if lt2 and is_instance_valid(lt2):
			var tv = lt2.global_position - p.global_position
			rig.look_yaw = wrapf(atan2(-tv.x, -tv.z) - p.facing, -PI, PI)
		else:
			rig.look_yaw = 0.0
		combo_busy -= dt
