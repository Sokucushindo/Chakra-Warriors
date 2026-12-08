extends Node
## Can basan teknikler: basılı tutulduğu kadar doldurur (2026-12-08 kullanıcı: "can basma skillerini de öyle yapalım, basılı
## tuttuğu kadar doldursun ama chakrayı iyi yesin; can basarken hasar alırsa cooldown girer"). Her iyileştirme tekniği (shape
## "heal") kendi görseli ve ilk etkisiyle başlar; ardından bu kanal açılır: tuş (NPC: canı dolana / en çok 4 sn) basılı kaldıkça
## kendine ve 5 m içindeki dostlarına sn'de azami canın %7'si, buna karşılık sn'de güçlü chakra (teknik bedelinin yarısı, en az
## azami chakranın %8'i). Tuş bırakılınca, chakra / can dolunca biter. Kanal sürerken hasar alırsa kesilir ve teknik CEZALI
## bekleme süresine girer (normal bitişte yarısı). Oyuncu kanal sırasında yavaş yürür. Oyuncu ve NPC aynı kural.

const HEAL_FRAC := 0.07
const DRAIN_COST := 0.5
const DRAIN_MIN_FRAC := 0.08
const NPC_MAX := 4.0

var c: Node3D
var jid := ""
var cd := 10.0
var drain := 10.0
var t := 0.0
var hp_prev := 0.0
var key := ""
var _tick := 0.0


static func start(caster: Node3D, id: String, jd: Dictionary) -> void:
	if caster == null or not is_instance_valid(caster) or caster.get("hp") == null:
		return
	for n in caster.get_tree().get_nodes_in_group("heal_channel"):
		if n.c == caster:
			n.queue_free()
	var h = load("res://scripts/combat/heal_channel.gd").new()
	h.c = caster
	h.jid = id
	h.cd = maxf(3.0, float(jd.get("cd", 10.0)))
	var mx: float = float(caster.get("max_chakra")) if caster.get("max_chakra") != null else 100.0
	h.drain = maxf(float(jd.get("cost", 30.0)) * DRAIN_COST, mx * DRAIN_MIN_FRAC)
	h.hp_prev = float(caster.hp)
	if caster == Game.player:
		var slots: Array = Game.profile.get("slots", [])
		var i := slots.find(id)
		if i < 0:
			return   # yuvadan atılmadı (ör. menü / betik): kanal yok, eski tek seferlik davranış
		h.key = "slot%d" % (i + 1)
	h.add_to_group("heal_channel")
	caster.get_tree().current_scene.add_child(h)
	h._set_cd(9999.0)   # kanal sürerken yeniden atılamaz


func _set_cd(v: float) -> void:
	if c == Game.player and c.get("combat") != null:
		c.combat.cooldowns[jid] = v
	elif c.get("jcd") is Dictionary:
		c.jcd[jid] = Game.now() + v


func _end(hit: bool) -> void:
	if not is_queued_for_deletion():
		_set_cd(cd * (1.5 if hit else 0.5))
		if c == Game.player:
			Buffs.remove("heal_channel")
			if hit:
				Combat.popup_text(c.global_position + Vector3.UP * 2.4, "İyileştirme kesildi!", Color(1.0, 0.5, 0.4))
		queue_free()


func _process(dt: float) -> void:
	if Game.paused:
		return
	if not is_instance_valid(c) or (c.has_method("is_dead") and c.is_dead()):
		queue_free()
		return
	t += dt
	# hasar: can, kanalın en son bıraktığı değerin altına düştüyse kesilir
	if float(c.hp) < hp_prev - 0.01:
		_end(true)
		return
	var held: bool
	if c == Game.player:
		held = Input.is_action_pressed(key)
		if held:
			Buffs.add("heal_channel", 0.3, {"speed": 0.4, "_name": "İyileştiriyor", "_desc": "tuş basılı kaldıkça can dolar, chakra erir"})
	else:
		held = t < NPC_MAX and float(c.hp) < float(c.max_hp) * 0.95
	var ch = c.get("chakra")
	if not held or ch == null or float(ch) < drain * dt:   # chakra bitti: yenilenen kırıntıyla bedava iyileştirme yok
		_end(false)
		return
	var need := float(c.hp) < float(c.max_hp) - 0.01
	var allies := []
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != c and not f.is_dead() and not Combat.hostile(c, f) and f.get("hp") != null and not f is ShadowClone \
				and f.global_position.distance_to(c.global_position) < 5.0 and float(f.hp) < float(f.max_hp):
			allies.append(f)
	if not need and allies.is_empty():
		_end(false)
		return
	c.chakra = maxf(0.0, float(ch) - drain * dt)
	var amt := float(c.max_hp) * HEAL_FRAC * dt
	c.hp = minf(float(c.max_hp), float(c.hp) + amt)
	for f in allies:
		f.hp = minf(float(f.max_hp), float(f.hp) + float(f.max_hp) * HEAL_FRAC * dt)
	hp_prev = float(c.hp)
	_tick += dt
	if _tick >= 0.5:
		_tick = 0.0
		Combat.popup_text(c.global_position + Vector3.UP * 2.2, "+%d" % int(round(float(c.max_hp) * HEAL_FRAC * 0.5)), Color(0.5, 1.0, 0.6))
