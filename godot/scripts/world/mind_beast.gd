extends Fighter
## Zihin dünyasında canavarın KENDİSİ (2026-12-08 kullanıcı: "kontrol konuşmayla değil, canavarla gerçek dövüşle"; sonra: "demirleri kaldır,
## yaratık yerin dibinde, arena büyük olsun kaçabileyim, Susanoo On Kuyruk'tan büyük olmasın"). Kanon: Bee, Gyūki ile içeride
## yumruk yumruğa dövüşür; Naruto mührü açınca Kurama kafesten çıkıp saldırır. Kafes yok: zihnin derinliğindeki geniş su düzlüğü
## (Mindscape.arena), canavar GERÇEK boyunda, yere basar, döner, yürür, saldırır. Kaçıp uzaktan teknikle de dövüşülür.
## Saldırıları: önündekine pençe / ezme, ineceği yer önceden parlayan kuyruk darbesi, canavarın kendi teknikleri (BijuuArts,
## oyundaki aynıları). Her %25'te chakrası çekilir: daha öfkeli, daha sık.

const TECHS := {
	"shukaku": ["renkudan", "sabaku_taiso", "renkudan_rensha"],
	"matatabi": ["aobi_dama", "kaen_breath", "byoen_hoka", "aobi_rinkaku"],
	"isobu": ["sango", "kiri_genjutsu", "suiro_kyudan"],
	"son_goku": ["kakogan", "funkatsu", "yoton_funka"],
	"kokuo": ["futton_boil", "steam_burst", "futton_mojo"],
	"saiken": ["fukuso", "slime", "acid_mist"],
	"chomei": ["rinpun", "mushi_swarm", "rinpun_kosen"],
	"gyuki": ["sumi", "tako_ude", "sumi_nami"],
	"kurama": ["chakra_kaina", "biju_hoko", "bijudama_rasengan"],
	"jubi": ["jubi_bijudama", "biju_hoko", "tenpenchii", "jubi_gowan", "shinju_ne"],
}

var bid := "kurama"
var mind: Node3D
var rig: BeastRig
var display_name := ""
var level := 50
var cd := 3.0
var act := ""
var act_t := 0.0
var act_at := Vector3.ZERO
var pulled := 0          # çekilen chakra çeyrekleri (0..3)
var on_pull: Callable
var _mark: Node3D = null


func setup_beast(id: String, m: Node3D, lv: int) -> void:
	bid = id
	mind = m
	level = lv
	look = null
	team = "enemy"
	height = float(BeastModels.INFO.get(id, BeastModels.INFO["kurama"])["height"])
	radius = height * 0.2
	display_name = String(BeastModels.INFO.get(id, {}).get("name", id)).split(" — ")[0]
	var pl = Game.player
	max_hp = maxf(900.0, float(pl.max_hp) * 6.0)   # zor: senin canının altı katı
	hp = max_hp
	set_meta("mind_beast", true)


func _ready() -> void:
	add_to_group("fighters")
	collision_layer = 0
	collision_mask = 0
	rig = BeastModels.build(bid, height)
	add_child(rig)
	rig.aggro = true


func is_dead() -> bool:
	return dead


func apply_status(_n: String, _d: float) -> void:
	pass   # dev canavar: bağlama / sersemletme işlemez


func has_status(_n: String) -> bool:
	return false


## gövde kapsülü + modelin parça kutuları (TailedBeast.hit_test ile aynı yol)
func hit_test(point: Vector3, extra: float) -> bool:
	var base := global_position
	var r: float = height * 0.2
	var y: float = clampf(point.y, base.y + r, base.y + height * 0.6)
	if point.distance_to(Vector3(base.x, y, base.z)) <= r + extra:
		return true
	# ayaklar / alt gövde: yerdeki savaşçı canavarın bacağına, karnının altına vurur (yere basan dikey silindir)
	var hz := Vector2(point.x - base.x, point.z - base.z).length()
	if hz <= height * 0.15 + extra and point.y < base.y + height * 0.6:
		return true
	if rig:
		for mk in rig.colliders:
			if not is_instance_valid(mk):
				continue
			var sz: Vector3 = (mk.get_meta("size") as Vector3) * rig.design_scale() * 0.5 + Vector3.ONE * (extra + 1.0)
			var lp = mk.global_transform.orthonormalized().affine_inverse() * point
			if absf(lp.x) <= sz.x and absf(lp.y) <= sz.y and absf(lp.z) <= sz.z:
				return true
	return false


func take_hit(info: Dictionary) -> void:
	if dead:
		return
	var d := float(info.get("dmg", 0.0))
	if d <= 0.0:
		return
	hp = maxf(0.0, hp - d)
	Combat.popup_text(global_position + Vector3(randf_range(-4, 4), height * 0.4 + randf() * 6.0, 0.0), str(int(d)), Color(1, 0.85, 0.5))
	var q := int((1.0 - hp / max_hp) * 4.0)
	while pulled < mini(q, 3):
		pulled += 1
		if on_pull.is_valid():
			on_pull.call(pulled)
	if hp <= 0.0:
		dead = true
		if rig:
			rig.play_action("kneel", 3.0)


func face_dir() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func _physics_process(_dt: float) -> void:
	pass


func _reach() -> float:
	return height * 0.55


func _process(dt: float) -> void:
	if dead or Game.paused or rig == null:
		return
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	var to: Vector3 = pl.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	rig.look_yaw = wrapf(atan2(-to.x, -to.z) - facing, -PI, PI)
	facing = lerp_angle(facing, atan2(-to.x, -to.z), minf(1.0, dt * (0.9 if act == "" else 0.25)))
	rig.rotation.y = facing
	var rage := 1.0 + pulled * 0.28   # chakrası çekildikçe öfkelenir
	# yaklaş (yavaş, ağır): oyuncu kaçabilir, uzaktan teknik yer
	var walk := act == "" and dist > _reach() * 0.8
	if walk:
		var sp: float = minf(height * 0.07, 7.0) * (1.0 + pulled * 0.12)
		global_position += to.normalized() * sp * dt
		_clamp_arena()
	rig.move_speed = move_toward(rig.move_speed, 1.0 if walk else 0.0, dt * 2.0)
	if act != "":
		act_t -= dt
		if act_t <= 0.0:
			_strike(pl)
		return
	cd -= dt * rage
	if cd > 0.0:
		return
	var r := randf()
	if dist < _reach() and r < 0.6:
		_begin("claw", 0.8, pl)
	elif dist < height * 1.1 and r < 0.8:
		_begin("tail", 1.1, pl)
	else:
		_begin("tech", 0.6, pl)


func _clamp_arena() -> void:
	var c: Vector3 = mind.arena_center()
	var lp := global_position - c
	var R: float = mind.ARENA_R - height * 0.3
	if Vector2(lp.x, lp.z).length() > R:
		var v := Vector2(lp.x, lp.z).normalized() * R
		global_position = c + Vector3(v.x, 0.0, v.y)


func _begin(kind: String, wind: float, pl: Node3D) -> void:
	act = kind
	act_t = wind
	act_at = pl.global_position
	match kind:
		"claw":
			rig.play_action("swipe_l" if randf() < 0.5 else "swipe_r", 1.2)
			Sfx.play("roar", global_position + Vector3.UP * height * 0.6, 0.55, 1.1)
		"tail":
			rig.play_action("tail", 1.5)
			_warn(act_at, _tail_r())
		"tech":
			rig.play_action("ball", 1.0)


func _tail_r() -> float:
	return clampf(height * 0.09, 5.0, 11.0)


## kuyruğun ineceği yer: zeminde canavar renginde parlayan halka (kaçış payı)
func _warn(at: Vector3, r: float) -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.05
	cm.radial_segments = 40
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(_col(), 0.2)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mind.add_child(mi)
	mi.global_position = Vector3(at.x, global_position.y + 0.08, at.z)
	_mark = mi


func _strike(pl: Node3D) -> void:
	var k := act
	act = ""
	match k:
		"claw":
			var c := global_position + face_dir() * _reach() * 0.75 + Vector3.UP * 2.0
			Combat.hit_sphere(self, c, height * 0.22, {"dmg": float(pl.max_hp) * 0.12, "knock": 18.0, "launch": 5.0, "kind": "heavy", "attacker": self})
			if bid == "kurama" or bid == "matatabi":   # yalnız kendi pençe izi olanlar
				LazyFx.g("BijuuArts")._claw_marks(Vector3(c.x, global_position.y + 0.05, c.z), face_dir().cross(Vector3.UP), height * 0.05, "blue" if bid == "matatabi" else "red")
			if Game.world:
				Game.world.env.add_shake(0.6)
			cd = randf_range(2.2, 3.2)
		"tail":
			Combat.hit_sphere(self, act_at + Vector3.UP, _tail_r(), {"dmg": float(pl.max_hp) * 0.1, "knock": 10.0, "launch": 9.0, "kind": "heavy", "attacker": self})
			Sfx.play("earth", act_at, 0.6)
			if Game.world:
				Game.world.env.add_shake(0.8)
			if is_instance_valid(_mark):
				_mark.queue_free()
			cd = randf_range(2.0, 3.0)
		"tech":
			var keys: Array = TECHS.get(bid, [])
			if not keys.is_empty():
				LazyFx.g("BijuuArts").use(self, bid, String(keys.pick_random()), {"from": rig.mouth_pos(), "aim": pl.global_position + Vector3.UP,
					"target": pl, "s": clampf(height / 20.0, 2.0, 6.0), "dmg": float(pl.max_hp) * 0.09})
			cd = randf_range(3.0, 4.2)


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()


func _col() -> Color:
	return BeastModels.INFO.get(bid, BeastModels.INFO["kurama"])["chakra"]
