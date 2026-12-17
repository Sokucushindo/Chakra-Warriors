class_name Ninken
extends CharacterBody3D
## Inuzuka ninken'i: sahibini takip eder, en yakın düşmana saldırır. Küçük kapsül hitbox.

var team = "player"
var radius = 0.45
var height = 1.0
var max_hp = 140.0
var hp = 140.0
var dead = false
var owner_f: Node3D = null
var tgt: Node3D = null
var cd = 0.0
var facing = 0.0
var vis: Node3D
var parts := {}
var gait := 0.0
var drill_t = 0.0
var anim: AnimationPlayer = null   # Blender köpeği (InuzukaModels.bl_dog): idle / walk / run / bite / howl / jump


func _ready() -> void:
	add_to_group("fighters")
	add_to_group("ninken")
	# kanon: Akamaru Part I'de (Akademi/Genin) ceketine sığan yavru, Chūnin'de orta boy, Part II'de (Jōnin+) dev köpek
	# boy sahibin rütbesinden: oyuncu kendi kaydı, NPC kendi rütbesi (eskiden NPC köpeği de oyuncunun rütbesini / rengini alıyordu)
	var rk = int(Game.profile.get("rank", 1)) if (owner_f == null or owner_f is Player) else 3
	if owner_f != null and not (owner_f is Player) and owner_f.get("rank") is String:
		rk = {"genin": 1, "chunin": 2}.get(String(owner_f.get("rank")), 3)
	var dog_h = 0.45 if rk <= 1 else (0.8 if rk == 2 else 1.3)
	radius = clampf(0.45 * dog_h / 1.3, 0.2, 0.45)
	height = dog_h / 1.3
	collision_layer = 4
	collision_mask = 1
	var cs = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(radius * 2.0, height)
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)
	vis = Node3D.new()
	add_child(vis)
	# referans (Akamaru, Part II): kabarık krem-beyaz dev köpek, sarkık kahve kulaklar, kısık gözler (InuzukaModels)
	# Blender modeli (2026-12-17): yavru (küçük) / binilebilir (büyük); rütbeyle büyür, renk sahibinin köpek renginden
	parts = InuzukaModels.bl_dog("small" if dog_h < 0.6 else "big", dog_h, InuzukaModels.coat_of(owner_f))
	anim = parts.get("anim")
	vis.add_child(parts["root"])


func is_dead() -> bool:
	return dead


func face_dir() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func apply_status(_n: String, _d: float) -> void:
	pass


func take_hit(info: Dictionary) -> void:
	if dead:
		return
	var dmg: float = info.get("dmg", 5.0)
	hp -= dmg
	Combat.damage_number(global_position + Vector3.UP * 1.4, dmg, Color(1, 0.6, 0.5))
	if hp <= 0.0:
		dead = true
		FX.smoke_puff(global_position + Vector3.UP * 0.5, 0.7, 10)
		Hud.msg("Ninken yaralandı ve çekildi. (Jutsu ile tekrar çağır)", Color(0.9, 0.7, 0.6))
		queue_free()


func gatsuga(t: Node3D) -> void:
	tgt = t
	drill_t = 0.9


func _physics_process(dt: float) -> void:
	if Game.paused or dead:
		return
	cd -= dt
	velocity.y -= 30.0 * dt
	if owner_f == null or not is_instance_valid(owner_f):
		queue_free()
		return
	var cmd = Summon.command_of(owner_f)
	if cmd == "takip" and drill_t <= 0.0:
		tgt = null
	elif cmd == "koru" and (tgt == null or not is_instance_valid(tgt) or tgt.is_dead() or tgt.global_position.distance_to(owner_f.global_position) > 10.0):
		tgt = Combat.nearest_enemy(owner_f, 8.0)
	elif cmd == "bekle" and has_meta("hold_pos") and (tgt == null or not is_instance_valid(tgt) or tgt.is_dead()):
		tgt = null
		var hp0: Vector3 = get_meta("hold_pos")
		for f in get_tree().get_nodes_in_group("fighters"):
			if Combat.hostile(owner_f, f) and not f.is_dead() and f.global_position.distance_to(hp0) < 9.0:
				tgt = f
				break
	elif cmd == "saldir" and owner_f is Player and owner_f.combat and owner_f.combat.lock_target and is_instance_valid(owner_f.combat.lock_target) and not owner_f.combat.lock_target.is_dead():
		tgt = owner_f.combat.lock_target
	elif tgt == null or not is_instance_valid(tgt) or tgt.is_dead():
		tgt = Combat.nearest_enemy(self, 25.0)
		if tgt and tgt.global_position.distance_to(owner_f.global_position) > 30.0:
			tgt = null
	var wish = Vector3.ZERO
	if drill_t > 0.0 and tgt:
		drill_t -= dt
		var v = tgt.global_position - global_position
		v.y = 0
		wish = v.normalized() * 24.0
		vis.rotation.z += dt * 30.0
		if Combat.hit_sphere(self, global_position + Vector3.UP * 0.6 + v.normalized() * 0.8, 1.2, {"dmg": 10.0 * Stats.melee_mult(Game.profile), "knock": 10.0, "launch": 4.0, "kind": "heavy"}).size() > 0:
			drill_t = 0.0
	else:
		vis.rotation.z = 0.0
		if tgt:
			var v = tgt.global_position - global_position
			v.y = 0
			var d = v.length() - tgt.radius - radius
			facing = atan2(-v.x, -v.z)
			if d > 0.9:
				wish = v.normalized() * 14.0
			elif cd <= 0.0:
				cd = 0.6
				var pt = global_position + Vector3.UP * 0.7 + v.normalized() * 0.9
				if anim and is_instance_valid(anim) and anim.is_inside_tree():
					anim.play("bite", 0.08)
					anim.speed_scale = 1.8
				if not Combat.hit_sphere(self, pt, 0.8, {"dmg": 6.0 * Stats.melee_mult(Game.profile), "knock": 2.0, "kind": "light"}).is_empty():
					FX.hit_spark(pt, Color(1, 0.9, 0.7), 0.5)
					Sfx.play("punch", pt, 1.4, 0.6)
		elif cmd == "bekle" and has_meta("hold_pos"):
			# Bekle: nöbet yerinde durur (sahibinin peşinden gitmez)
			var v: Vector3 = get_meta("hold_pos") - global_position
			v.y = 0
			if v.length() > 1.0:
				wish = v.normalized() * minf(10.0, v.length() * 3.0)
				facing = atan2(-v.x, -v.z)
		else:
			var v = owner_f.global_position + owner_f.global_transform.basis.x * 1.8 - global_position
			v.y = 0
			if v.length() > 2.5:
				wish = v.normalized() * minf(16.0, v.length() * 3.0)
				facing = atan2(-v.x, -v.z)
			if v.length() > 60.0:
				global_position = owner_f.global_position + Vector3(2, 0, 0)
	velocity.x = wish.x; velocity.z = wish.z
	move_and_slide()
	# yürüyüş: hızla orantılı çapraz bacak salınımı, kuyruk sallanır
	var spd = Vector2(velocity.x, velocity.z).length()
	gait += dt * (3.0 + spd * 1.2)
	var mv = clampf(spd / 6.0, 0.0, 1.0)
	if anim and is_instance_valid(anim) and anim.is_inside_tree():
		InuzukaModels.bl_dog_move(anim, spd, 14.0)
	if parts.has("legs"):
		for i in parts["legs"].size():
			(parts["legs"][i] as Node3D).rotation.x = sin(gait) * 0.6 * mv * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i < 2 else -1.0)
	if parts.get("tail"):
		(parts["tail"] as Node3D).rotation.z = sin(gait * 1.7) * 0.35
	var g = Game.ground_height(global_position.x, global_position.z)
	if global_position.y < g:
		global_position.y = g
		velocity.y = 0
	vis.rotation.y = facing
	if wish.length() > 1.0 and anim == null:   # el yapımı eski köpek (gardiyan tazısı): zıplayarak koşu; Blender köpeğinde koşu klibi
		vis.position.y = absf(sin(Time.get_ticks_msec() * 0.02)) * 0.12
