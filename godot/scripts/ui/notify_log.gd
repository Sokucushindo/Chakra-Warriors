extends Control
## Bildirim kutusu (Discord 2026-12-08, World of Warcraft sohbet kutusu gibi): ekranın sol altında kalıcı küçük kutu. Oyundaki her
## bildirim (Hud.msg kısa mesajları, Hud.banner afişleri, WorldNews haberleri) saatiyle ve türünün renkli etiketiyle sırayla yazılır;
## en yenisi altta. Ortadaki kısa mesaj yine çıkar, kutu onun kalıcı kaydıdır.
## [X] (Tuşlar > Menüler): kutu büyür, fare açılır, geçmiş kaydırılır, ◀ ▶ ile tür süzülür ("Gizli" küçük kutuyu kapatır). X / Esc kapatır.
## Önemli bildirimler (afişler) altın renkte, kalın.

const MAX := 400                 # tutulan kayıt
const COMPACT_LINES := 7
const DIM_AFTER := 25.0          # küçük kutuda bu kadar saniyeden eski satırlar söner
const CATS := ["all", "important", "combat", "item", "relation", "mission", "news", "system", "hidden"]
const CAT_NAME := {"all": "Tümü", "important": "Önemli", "combat": "Çatışma", "item": "Eşya", "relation": "İlişki", "mission": "Görev",
	"news": "Haber", "system": "Sistem", "hidden": "Gizli"}
const CAT_COL := {"important": Color(1.0, 0.8, 0.3), "combat": Color(1.0, 0.45, 0.38), "item": Color(0.55, 0.9, 0.5), "relation": Color(1.0, 0.55, 0.8),
	"mission": Color(1.0, 0.92, 0.45), "news": Color(0.6, 0.8, 1.0), "system": Color(0.75, 0.78, 0.84)}
# Türkçe kaynak metinden tür (kısa mesajlar türsüz çağrılıyor; sözcükten çıkarılır). Sıra önemli: ilk tutan kazanır.
const KEYS := [
	["mission", ["görev", "ilan", "teslim", "hedef:", "av listesi", "bingo"]],
	["item", ["ryō", "ryo", "öğrenildi", "kazandın", "aldın", "ödül", "eşya", "envanter", "satın", "sattın", "hediye", "ganimet", "efsanevi",
		"parşömen", "kuşandın", "silah ver", "merhem", "hap"]],
	["relation", ["bağ", "dost", "ilişki", "itibar", "sevgili", "evlen", "arkadaş", "aile", "küstü", "güven", "tanıdık", "takıma", "öğrencin", "hocan"]],
	["combat", ["hasar", "kırdı", "sersem", "yenildi", "yendin", "öldü", "saldır", "dövüş", "kalkan", "kaçtı", "düşman", "kawarimi", "mühür",
		"chakra", "can ", "kör", "zehir", "bağlandı", "kurtuldu"]],
]

static var inst = null
static var entries: Array = []   # {"time": "14:05", "text": çevrilmiş, "cat": tür, "col": Color, "n": tekrar, "at": sn}

var cat_i := 0
var expanded := false
var box: PanelContainer
var head: HBoxContainer
var head_lbl: Label
var body: RichTextLabel
var _dirty := true
var _tick := 0.0


static func attach(parent: Control) -> Control:
	var n = load("res://scripts/ui/notify_log.gd").new()
	n.name = "NotifyLog"
	parent.add_child(n)
	inst = n
	return n


static func now_s() -> float:
	return Time.get_ticks_msec() / 1000.0


## Türü kaynak metinden çıkar (Türkçe, çevrilmeden önce)
static func classify(text: String) -> String:
	var low := LazyFx.g("Lang")._low(text) as String
	if low.begins_with("haber:") or low.begins_with("news:"):
		return "news"
	for row in KEYS:
		for w in row[1]:
			if low.contains(LazyFx.g("Lang")._low(String(w))):
				return String(row[0])
	return "system"


## Kayda ekle (Hud.msg / Hud.banner çağırır). Art arda aynı yazı tek satırda "×n" olur.
static func add(text: String, col: Color, cat := "") -> void:
	var raw := text.strip_edges()
	if raw == "":
		return
	if cat == "":
		cat = classify(raw)
	var shown := String(LazyFx.g("Lang").t(raw)) if LazyFx.g("Lang").is_en() else raw
	if not entries.is_empty():
		var last: Dictionary = entries[-1]
		if String(last["text"]) == shown and now_s() - float(last["at"]) < 30.0:
			last["n"] = int(last["n"]) + 1
			last["at"] = now_s()
			if inst:
				inst._dirty = true
			return
	var tm := Time.get_time_dict_from_system()
	entries.append({"time": "%02d:%02d" % [int(tm["hour"]), int(tm["minute"])], "text": shown, "cat": cat, "col": col, "n": 1, "at": now_s()})
	while entries.size() > MAX:
		entries.pop_front()
	if inst:
		inst._dirty = true


static func toggle() -> void:
	if inst and is_instance_valid(inst):
		inst._set_expanded(not inst.expanded)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pf = Game.profile.get("notify_cat", "all") if not Game.profile.is_empty() else "all"
	cat_i = maxi(0, CATS.find(String(pf)))
	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.025, 0.04, 0.42)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8; sb.content_margin_right = 8; sb.content_margin_top = 4; sb.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vb)
	head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vb.add_child(head)
	var prev := LazyFx.g("UI").button("◀", func(): _step(-1), 34) as Button
	head.add_child(prev)
	head_lbl = LazyFx.g("UI").label("", 15, Color(0.95, 0.9, 0.75), HORIZONTAL_ALIGNMENT_CENTER) as Label
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_lbl)
	var next := LazyFx.g("UI").button("▶", func(): _step(1), 34) as Button
	head.add_child(next)
	var close := LazyFx.g("UI").button("X", func(): _set_expanded(false), 34) as Button
	head.add_child(close)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = false
	body.scroll_following = true
	body.selection_enabled = false
	body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # yazılar eklenirken çevrildi (yarım çeviri olmasın)
	body.add_theme_font_override("normal_font", LazyFx.g("UI").font(false))
	body.add_theme_font_override("bold_font", LazyFx.g("UI").font(true))
	body.add_theme_constant_override("outline_size", 4)
	body.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)
	_set_expanded(false)


var _lay_w := -1.0


func _layout() -> void:
	# küçük: sol alt, kısayol çubuğunun solunda; büyük: sol alttan yukarı geniş pano
	box.anchor_left = 0.0; box.anchor_right = 0.0; box.anchor_top = 1.0; box.anchor_bottom = 1.0
	var w := 640.0 if expanded else 300.0
	var h := 430.0 if expanded else 158.0
	var bottom := -12.0
	if not expanded:
		# kısayol çubuğunun (kunai / araç yuvaları) soluna sığdır (2026-12-08 kullanıcı: kunai yuvasının üstüne biniyordu);
		# sığmıyorsa çubuğun üstüne çık. Çubuk ölçüleri Hud._build_slots ile aynı hesap.
		var sw: float = Hud.SLOT_COUNT * Hud.SLOT_PX + (Hud.SLOT_COUNT - 1) * Hud.SLOT_GAP
		var half: float = sw * 0.5 + Hud.GROUP_GAP + 2.0 * Hud.SLOT_PX + Hud.SLOT_GAP + Hud.PAD
		var avail: float = size.x * 0.5 - half - 8.0 - 24.0
		if avail >= 200.0:
			w = minf(w, avail)
		else:
			bottom = -(Hud.SLOT_PX + Hud.PAD * 2.0 + Hud.DOCK_BOTTOM + 22.0)
	box.offset_left = 12.0
	box.offset_right = 12.0 + w
	box.offset_bottom = bottom
	box.offset_top = bottom - h
	_lay_w = size.x
	body.add_theme_font_size_override("normal_font_size", 16 if expanded else 13)
	body.add_theme_font_size_override("bold_font_size", 16 if expanded else 13)


func _set_expanded(on: bool) -> void:
	if on and (Game.paused or Game.ui_open):
		return
	var was := expanded
	expanded = on
	head.visible = on
	body.scroll_active = on
	body.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	(box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(0.02, 0.025, 0.04, 0.82 if on else 0.42)
	_layout()
	if on:
		Game.ui_open = true
		Game.mouse(false)
	elif was:
		Game.ui_open = false
		Game.mouse(true)
	_dirty = true


func _step(d: int) -> void:
	cat_i = (cat_i + d + CATS.size()) % CATS.size()
	if not Game.profile.is_empty():
		Game.profile["notify_cat"] = CATS[cat_i]
	_dirty = true


func _input(e: InputEvent) -> void:
	if not expanded:
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("notify_log"):
		_set_expanded(false)
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	var parent_vis := get_parent() is CanvasItem and (get_parent() as CanvasItem).is_visible_in_tree()
	var cat := String(CATS[cat_i])
	box.visible = parent_vis and (expanded or cat != "hidden")
	if not box.visible:
		return
	if not expanded and absf(size.x - _lay_w) > 1.0:   # pencere boyu değişti
		_layout()
	_tick -= dt
	if not _dirty and _tick > 0.0:
		return
	_tick = 1.0   # küçük kutuda sönme saniyede bir güncellenir
	_dirty = false
	var L = LazyFx.g("Lang")
	head_lbl.text = "%s: %s" % [L.t("Bildirimler"), L.t(String(CAT_NAME[cat]))]
	var show_cat := cat if cat != "hidden" else "all"
	var list := entries.filter(func(x): return show_cat == "all" or String(x["cat"]) == show_cat)
	if not expanded:
		list = list.slice(maxi(0, list.size() - COMPACT_LINES))
	var t := now_s()
	var out := PackedStringArray()
	for x in list:
		var a := 1.0
		if not expanded:
			a = 1.0 if t - float(x["at"]) < DIM_AFTER else 0.45
		var cc: Color = CAT_COL.get(String(x["cat"]), CAT_COL["system"])
		var tc: Color = x["col"]
		if tc.get_luminance() < 0.25:
			tc = Color(0.85, 0.85, 0.85)
		var txt := String(x["text"]).replace("[", "[lb]")
		if int(x["n"]) > 1:
			txt += "  ×%d" % int(x["n"])
		var line := "[color=#%s]%s[/color] [color=#%s][lb]%s[rb][/color] [color=#%s]%s[/color]" % [
			Color(0.6, 0.62, 0.68, a).to_html(), x["time"], Color(cc, a).to_html(), L.t(String(CAT_NAME[String(x["cat"])])).replace("[", "[lb]"),
			Color(tc, a).to_html(), txt]
		if String(x["cat"]) == "important":
			line = "[b]%s[/b]" % line
		out.append(line)
	body.text = "\n".join(out)
