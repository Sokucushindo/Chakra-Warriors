extends Node
## Zihin dünyasında tam kontrol için iç savaş (kanon: Naruto Gerçeğin Şelalesi'nde Karanlık Naruto'yu yener, sonra kafesin önünde
## Kurama'nın chakrasıyla halat çekişmesine girer; Bee de Gyūki ile içeride dövüşerek uyum kurar). Konuşmak tam kontrol vermez.
##   1. aşama: canavarın nefreti senin kılığına girer (senin görünüşün, senin teknikleri, canavar chakrasıyla kararmış): onu yen.
##   2. aşama: kafesin önünde canavarın chakrasını çek — [sol tık] art arda çeker, canavar geri asılır; ara ara nefret dalgası
##      gelir: [sağ tık] ile karşıla, yoksa çekişin bir kısmını kaybedersin. Direnç sıfırlanınca chakra senin, tam kontrol.
##   Kaybetmek (can %15 altı ya da süre biter): zihin dünyasından atılırsın, güven düşer, bir süre yeniden deneyemezsin.

const RETRY_S := 600.0   # kaybedince gerçek 10 dakika bekleme
const PULL_TIME := 50.0

var bid := ""
var mind: Node3D
var stage := 0
var dark: Node = null
var beast: Node = null
var bar: Node = null
var resist := 100.0
var pull_t := 0.0
var wave_t := 4.0
var wave_win := -1.0
var rope: Array = []
var rope_mat: StandardMaterial3D
var rig_z0 := 0.0
var t := 0.0
var _ending := false
var _atk_was := false
var _grd_was := false


class Bar extends Node:
	var display_name := ""
	var max_hp := 100.0
	var hp := 100.0


static func can_try(id: String) -> String:
	var b: Dictionary = TailedBeasts.beasts().get(id, {})
	if bool(b.get("unbound", false)):
		return "done"
	var left := float(b.get("mind_fail_t", 0.0)) + RETRY_S - Time.get_unix_time_from_system()
	if left > 0.0:
		return "wait:%d" % int(ceil(left / 60.0))
	return ""


func start(id: String, m: Node3D) -> void:
	bid = id
	mind = m
	name = "MindBattle"
	# Kurama: önce Karanlık Naruto gibi kendi nefretin (kanon); sonra hepsinde canavarın kendisi (Bee - Gyūki)
	if id == "kurama":
		_stage1()
	else:
		_stage_beast()


func _bname() -> String:
	return String(BeastModels.INFO.get(bid, {}).get("name", bid)).split(" — ")[0]


func _col() -> Color:
	return BeastModels.INFO.get(bid, BeastModels.INFO["kurama"])["chakra"]


# ------------------------------------------------------------------ 1. aşama: nefretin kılığı
func _stage1() -> void:
	stage = 1
	var pl = Game.player
	var lv := maxi(10, LazyFx.g("Mastery").power(Game.profile))
	var a := Enemy.archetype("rogue", 0)
	LazyFx.g("Stats").npc_ninja(a, lv)
	a["name"] = "Nefretin"
	a["no_world"] = true
	a["respawn"] = false
	a["xp"] = 0
	a["ryo"] = 0
	a["aggr"] = 0.9
	a["guard"] = 0.35
	a["faction"] = "mind"
	a["look"] = (pl._look_with_age() if pl.has_method("_look_with_age") else (Game.profile.get("look", {}) as Dictionary)).duplicate(true)
	var js := []
	for s in Game.profile.get("slots", []):
		if s != null and String(s) != "" and Data.jutsu.has(String(s)) and js.size() < 4:
			js.append(String(s))
	a["jutsu"] = js
	a.erase("auto_jutsu")
	var e := Enemy.new()
	e.setup(a)
	e.team = "enemy"
	e.set_meta("spar", true)        # tek vuruşta öldürmez: kaybetmeyi bu betik yönetir
	e.set_meta("mind_dark", true)
	mind.add_child(e)
	var at: Vector3 = mind.global_position + Vector3(0, 0.2, 14.0)
	e.global_position = at
	e.home = at
	e.facing = 0.0
	e.display_name = "Nefretin — %s" % _bname()
	dark = e
	# canavar chakrası seni kaplamış: koyu pelerin (oyuncunun Sürüm 2 rengi)
	LazyFx.g("CloakLook").apply(e.model, {}, bid, 5)   # canavarın Sürüm 2 pelerini
	e.target = pl
	pl.global_position = mind.global_position + Vector3(0, 0.6, 34.0)
	pl.velocity = Vector3.ZERO
	pl.facing = 0.0
	pl.yaw = 0.0   # kamera kafese (-Z) baksın
	Hud.boss_bar(e)
	Hud.banner("NEFRETİN", "%s nefretini senin kılığına soktu. Kendini yen." % _bname(), _col())
	Sfx.play("roar", mind.global_position + Vector3(0, 10, -60), 0.7, 0.8)


# ------------------------------------------------------------------ canavarın kendisi (kafesin ardından)
func _stage_beast() -> void:
	stage = 3
	var pl = Game.player
	var lv := maxi(10, LazyFx.g("Mastery").power(Game.profile))
	var b = LazyFx.g("MindBeast").new()
	b.setup_beast(bid, mind, lv)
	b.on_pull = func(n: int):
		LazyFx.g("BeastFX").cloak_pulse(pl.global_position, _col(), 3.0)
		Hud.msg(["", "%s'in chakrasından bir parça koparıp çektin! Öfkesi büyüyor...", "Chakrasının yarısı sende! Daha sık saldırıyor...", "Son çeyrek! Direnci kırılmak üzere."][n].replace("%s", _bname()), _col(), 3.0)
		if Game.world:
			Game.world.env.add_shake(0.5)
	var c: Vector3 = mind.build_arena()
	mind.add_child(b)
	b.global_position = c + Vector3(0, 0, -mind.ARENA_R * 0.25)
	beast = b
	var keep_hp: float = pl.hp
	pl.respawn(c + Vector3(0, 0.6, mind.ARENA_R * 0.15 + b.height * 0.5))
	pl.hp = keep_hp
	pl.facing = 0.0
	pl.yaw = 0.0
	if pl.cam and pl.cam.environment:
		pl.cam.environment.fog_density = 0.0025   # dev beden ufukta görünsün
	Hud.boss_bar(b)
	Hud.banner(_bname().to_upper(), "Canavar karşında, arada kafes yok. Kaç, yaklaş, vur. Kuyruğun ineceği yer önceden parlar.", _col())
	Sfx.play("roar", mind.global_position + Vector3(0, 10, -60), 1.0, 0.85)


# ------------------------------------------------------------------ 2. aşama: chakra çekişmesi
func _stage2() -> void:
	stage = 2
	var pl = Game.player
	resist = 100.0
	pull_t = PULL_TIME
	wave_t = 3.5
	Hud.boss_bar(null)
	if not is_instance_valid(beast):
		pl.global_position = mind.global_position + Vector3(0, 0.6, -40.0)
		pl.velocity = Vector3.ZERO
		pl.facing = 0.0   # kafese dönük (yüz -Z)
		pl.yaw = 0.0
		pl.pitch = -4.0
	else:   # arenada: yenik düşen canavarın karşısına geç (bütün bedeni görünsün), chakrasını oradan çek
		# yüzünün karşısı (yanından bakınca kuyruğu / kabuğu görüşü kapatıyordu)
		var away: Vector3 = beast.face_dir()
		away.y = 0.0
		away = away.normalized() if away.length() > 0.5 else Vector3.BACK
		var keep_hp: float = pl.hp
		pl.respawn(beast.global_position + away * (beast.height * 0.9 + 10.0) + Vector3.UP * 0.6)
		pl.hp = keep_hp
		var to: Vector3 = beast.global_position - pl.global_position
		pl.velocity = Vector3.ZERO
		pl.pitch = 12.0
		pl.facing = atan2(-to.x, -to.z)
		pl.yaw = rad_to_deg(pl.facing)
	bar = Bar.new()
	bar.display_name = "%s'in direnci" % _bname()
	add_child(bar)
	Hud.boss_bar(bar)
	if is_instance_valid(mind.get("rig")):
		rig_z0 = (mind.rig as Node3D).position.z
	rope_mat = StandardMaterial3D.new()
	rope_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope_mat.albedo_color = _col().lightened(0.15)
	rope_mat.emission_enabled = true
	rope_mat.emission = _col()
	rope_mat.emission_energy_multiplier = 2.0
	for i in 22:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm
		mi.material_override = rope_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mind.add_child(mi)
		rope.append(mi)
	Hud.banner("CHAKRASINI ÇEK", "[Sol tık] art arda: çek  •  nefret dalgası gelince [Sağ tık]: karşıla", _col())
	Sfx.play("roar", mind.global_position + Vector3(0, 10, -60), 0.6, 1.0)


func _process(dt: float) -> void:
	if _ending or Game.paused:
		return
	var pl = Game.player
	if pl == null or mind == null or not is_instance_valid(mind):
		queue_free()
		return
	t += dt
	if pl.hp < pl.max_hp * 0.15:
		_lose()
		return
	if stage == 1:
		if dark == null or not is_instance_valid(dark) or dark.dead or dark.hp <= dark.max_hp * 0.06:
			if is_instance_valid(dark):
				LazyFx.g("BeastFX").cloak_pulse(dark.global_position, _col(), 6.0)
				dark.queue_free()
			dark = null
			Hud.msg("Nefretin dağıldı... kafesin ardında %s uyandı." % _bname(), _col(), 4.0)
			_stage_beast()
		elif is_instance_valid(dark):
			dark.target = pl
		return
	if stage == 3:
		if beast == null or not is_instance_valid(beast) or beast.dead:
			Hud.msg("%s yere çöktü... şimdi chakrasını çek!" % _bname(), _col(), 4.0)
			_stage2()
		return
	if stage != 2:
		return
	pl.input_locked = maxf(pl.input_locked, 0.2)
	pl.velocity = Vector3.ZERO
	var atk := Input.is_action_pressed("attack")
	var grd := Input.is_action_pressed("guard")
	if atk and not _atk_was:
		resist -= 2.6
		LazyFx.g("BeastFX").cloak_pulse(pl.global_position + Vector3(0, 1.2, -0.6), _col(), 1.6)
	_atk_was = atk
	resist += (4.5 + (100.0 - resist) * 0.03) * dt   # canavar geri asılır (zayıfladıkça daha sert)
	pull_t -= dt
	wave_t -= dt
	if wave_t <= 0.0 and wave_win < 0.0:
		wave_win = 0.9
		Hud.msg("NEFRET DALGASI — [Sağ tık]!", Color(1, 0.25, 0.15), 1.0)
		Sfx.play("roar", mind.global_position + Vector3(0, 10, -60), 0.85, 0.9)
		if Game.world:
			Game.world.env.add_shake(0.4)
	if wave_win >= 0.0:
		wave_win -= dt
		if grd and not _grd_was:
			wave_win = -1.0
			wave_t = randf_range(3.5, 6.0)
			resist -= 6.0
			Hud.msg("Karşıladın!", Color(0.9, 1, 0.9), 1.0)
		elif wave_win < 0.0:
			wave_t = randf_range(3.5, 6.0)
			resist += 14.0
			pl.hp -= pl.max_hp * 0.07
			Hud.msg("Nefret seni sarstı!", Color(1, 0.4, 0.3), 1.2)
	_grd_was = grd
	resist = clampf(resist, 0.0, 100.0)
	bar.hp = resist
	_rope_tick(pl)
	if resist <= 0.0:
		_win()
	elif pull_t <= 0.0:
		_lose()


func _rope_tick(pl: Node3D) -> void:
	var g: Vector3 = mind.global_position
	var a: Vector3 = g + Vector3(0, 9.0, -60.0)   # kafesin ardındaki karanlık: canavarın ağzı
	if is_instance_valid(beast) and beast.rig:
		a = beast.rig.mouth_pos()
		var bt: Vector3 = pl.global_position - beast.global_position
		bt.y = 0.0
		var want: float = beast.height * 0.8 + 8.0 + resist * 0.12   # en çok ~0.8 boy: dev gövde kameranın içine girip canavar kayboluyordu (2026-12-08)
		if bt.length() > want:   # çektikçe canavar sana doğru sürüklenir
			beast.global_position += bt.normalized() * minf(bt.length() - want, 4.0 * get_process_delta_time())
	elif is_instance_valid(mind.get("rig")):
		var rg: Node3D = mind.rig
		rg.position.z = rig_z0 + (100.0 - resist) * 0.06   # çektikçe canavar parmaklıklara yaklaşır
	var b: Vector3 = pl.global_position + Vector3(0, 1.15, -0.45)
	var n := rope.size()
	for i in n:
		var u := float(i) / float(n - 1)
		var p: Vector3 = a.lerp(b, u)
		p.y += sin(u * PI) * 2.5 - u * u * 1.0
		var w := sin(t * 9.0 - u * 14.0) * (0.35 + resist * 0.006) * sin(u * PI)
		p.x += w
		p.y += cos(t * 7.0 - u * 11.0) * 0.18 * sin(u * PI)
		var mi: MeshInstance3D = rope[i]
		mi.global_position = p
		var s := lerpf(1.6, 0.35, u) * (1.0 + 0.15 * sin(t * 13.0 + i))
		mi.scale = Vector3(s, s, s)


func _clear_rope() -> void:
	for mi in rope:
		if is_instance_valid(mi):
			mi.queue_free()
	rope.clear()


func _win() -> void:
	_ending = true
	var b: Dictionary = TailedBeasts.beasts().get(bid, {})
	b["unbound"] = true
	TailedBeasts.add_trust(5.0, bid)
	Game.player.input_locked = 0.0
	Hud.boss_bar(null)
	_clear_rope()
	if is_instance_valid(beast):
		beast.rig.play_action("roar", 2.0)
	Hud.banner("TAM KONTROL", "%s'in chakrasını kafesten çekip aldın: pelerin artık bedenini yakmaz, öfke krizi yok." % _bname(), Color(1, 0.8, 0.35))
	if bid == "kurama":
		Hud.msg("Kyūbi Chakra Modu açıldı. Kurama ile tam güvene (100) ulaşınca Kurama Bağ Modu.", Color(1, 0.82, 0.3), 8.0)
		TailedBeasts.teach_beast_arts()
	Sfx.play("roar", mind.global_position + Vector3(0, 10, -60), 1.0, 1.0)
	get_tree().create_timer(4.0).timeout.connect(func():
		TailedBeasts.exit_mindscape()
		queue_free())


func _lose() -> void:
	_ending = true
	var pl = Game.player
	var b: Dictionary = TailedBeasts.beasts().get(bid, {})
	b["mind_fail_t"] = Time.get_unix_time_from_system()
	TailedBeasts.add_trust(-3.0, bid)
	pl.hp = maxf(1.0, pl.max_hp * 0.12)
	pl.input_locked = 0.0
	Hud.boss_bar(null)
	_clear_rope()
	if is_instance_valid(dark):
		dark.queue_free()
	if is_instance_valid(beast):
		beast.queue_free()
	Hud.banner("NEFRET SENİ YUTTU", "%s zihninden seni dışarı itti. Bir süre sonra yeniden dene." % _bname(), Color(1, 0.2, 0.15))
	get_tree().create_timer(2.5).timeout.connect(func():
		TailedBeasts.exit_mindscape()
		queue_free())
