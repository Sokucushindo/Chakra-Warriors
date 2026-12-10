class_name ShadowClone
extends Fighter
## Kage Bunshin: tek darbede kaybolan, en yakın düşmana saldıran klon.
## 2026-12-08 kullanıcı: "bunshin jutsuları süreli olmasın, chakra yesin, chakra bitince veya düşman vurunca yok olsun; NPC için de,
## hepsi için". Bütün klon türleri (Kage / element / kâğıt / decoy...) bu sınıftan doğar: süre yok; açık kaldıkça sahibinin
## chakrasını klon başına saniyede eritir; sahibin chakrası biterse, sahibi ölürse ya da klon vurulursa dağılır.
## Sahip doğuran kodda verilmediyse doğduğu yerin dibindeki aynı taraftan (klon olmayan) savaşçıdır.

const DRAIN_BASE := 0.7       # klon başına sn'de sabit chakra (2026-12-09 kullanıcı: "biraz azalt"; eski 1.2)
const DRAIN_FRAC := 0.005     # + azami chakranın bu kadarı (eski 0.008)

var life = 15.0               # yalnız sahibi bulunamayan klonda yedek süre
var owner_f: Node3D = null
var drain_k := 1.0            # chakra tüketim çarpanı (Tajū: chakra klonlar arasında bölünür, klon başına 1/4)
var timed := false            # klon olmayan kısa kopya (Suiton ayna yansıması): eski süreli davranış
var _own_looked := false
var tgt: Node3D = null
var cd = 0.0


func _init() -> void:
	team = "player"   # varsayılan; kullanan kendi tarafını yazar (düşmanın klonu düşmanın yanında)


func _ready() -> void:
	max_hp = 1.0
	hp = 1.0
	super._ready()
	# 2026-12-10 FPS: çok klonlu tekniklerde (Tajū: 16 klon) her klonun gölgesi üçgeni ikiye katlıyordu; sahnede 4 klondan
	# sonrakiler gölge düşürmez (yakındaki ilk klonlar yere basar görünür, kalabalığın gölgesi fark edilmez)
	var n_cl := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is ShadowClone and f != self and not f.dead:
			n_cl += 1
	if n_cl >= 4:
		_no_shadow.call_deferred()


func _no_shadow() -> void:
	if model and is_instance_valid(model):
		for mi in model.find_children("*", "GeometryInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _find_owner() -> Node3D:
	if team == "player" and is_instance_valid(Game.player) and Game.player.global_position.distance_to(global_position) < 25.0:
		return Game.player
	var best: Node3D = null
	var bd := 25.0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == self or f is ShadowClone or f.get("team") != team or f.get("chakra") == null:
			continue
		var d: float = f.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = f
	return best


## 2026-12-09 kullanıcı: "bunshinleri tekrar basınca yok etme getir… basa basa birsürü çıkarıyordum". Sahibin yaşayan klonları
## (süreli kopyalar hariç). Oyuncu klon jutsusuna yeniden basınca hepsi dağılır; NPC klonu varken yenisini çıkarmaz.
static func live_of(c: Node3D) -> Array:
	var out: Array = []
	if c == null or not c.is_inside_tree():
		return out
	for f in c.get_tree().get_nodes_in_group("fighters"):
		if f is ShadowClone and not f.dead and not f.timed and is_instance_valid(f):
			var o = f.owner_f if f.owner_f != null else f._find_owner()
			if o == c:
				out.append(f)
	return out


static func dismiss_of(c: Node3D) -> int:
	var l := live_of(c)
	for f in l:
		f.vanish()
	return l.size()


func take_hit(_info: Dictionary) -> void:
	vanish()


func vanish() -> void:
	if dead:
		return
	dead = true
	if not has_meta("no_smoke"):   # kâğıt klon (Kami Bunshin) kâğıda dağılır, duman çıkarmaz
		LazyFx.g("AcademyFX").poof(global_position + Vector3.UP, 0.9)   # kanon klon dumanı (kendi topakları; hazır duman yok)
	queue_free()


func _physics_process(dt: float) -> void:
	if Game.paused:
		return
	cd -= dt
	if not _own_looked:
		_own_looked = true
		if owner_f == null and not timed:
			owner_f = _find_owner()
	if owner_f != null:
		if not is_instance_valid(owner_f) or (owner_f.has_method("is_dead") and owner_f.is_dead()):
			vanish()
			return
		var ch = owner_f.get("chakra")
		var mx = owner_f.get("max_chakra")
		if ch != null and mx != null:
			owner_f.set("chakra", maxf(0.0, float(ch) - (DRAIN_BASE + float(mx) * DRAIN_FRAC) * drain_k * dt))
			if float(owner_f.get("chakra")) <= 0.0:
				vanish()
				return
	else:
		life -= dt
		if life <= 0.0:
			vanish()
			return
	if tgt == null or not is_instance_valid(tgt) or tgt.is_dead():
		tgt = Combat.nearest_enemy(self, 30.0)
	if tgt:
		var v = tgt.global_position - global_position
		v.y = 0
		var d = v.length() - tgt.radius - radius
		facing = atan2(-v.x, -v.z)
		if d > 1.3:
			step_move(v.normalized() * 13.0, dt, false)
			model.play("run", 0.1, 1.3)
			model.overlay.set_pose("ninja_run", 1.0)
		else:
			step_move(Vector3.ZERO, dt, false)
			model.overlay.set_pose("ninja_run", 0.0)
			if cd <= 0.0:
				cd = 0.45
				model.play(["jab", "cross", "hook"].pick_random(), 0.05, 1.5, true)
				var pt = global_position + Vector3.UP * 1.1 + face_dir() * (radius + 0.8)
				if has_meta("illusion"):
					pass   # Bunshin (kanon): yalnız yanılsama — savurur ama gövdesi yok, hasar vermez
				elif not Combat.hit_sphere(self, pt, 0.8, {"dmg": 2.6 * LazyFx.g("Stats").melee_mult(Game.profile) * (1.0 + LazyFx.g("Stats").skill(Game.profile, "squad")), "knock": 1.5, "kind": "light", "flinch": randf() < 0.4}).is_empty():
					FX.hit_spark(pt, Color(1, 0.85, 0.5), 0.6)
					Sfx.play("punch", pt)
	elif Game.player:
		var v = Game.player.global_position - global_position
		v.y = 0
		if v.length() > 4.0:
			step_move(v.normalized() * 12.0, dt)
			model.play("run", 0.15)
		else:
			step_move(Vector3.ZERO, dt)
			model.play("idle", 0.2)
