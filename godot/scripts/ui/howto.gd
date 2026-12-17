## Ayarlar > Nasıl Yapılır (2026-12-16, kullanıcı: "Trello'daki her şeyi oyuna how to olarak ekle, Hileler'in altına,
## Trello'daki tarzın aynısı olsun, kartlı"): Trello panosu oyunun içinde. Yan yana liste sütunları, sütunda kartlar;
## karta tıklayınca kart penceresi (liste adı, başlık, açıklama). Kaynak: data/howto/board_<tr|en>.json
## (tools/howto_export.py Trello panosundan okur). Türkçesi yoksa İngilizcesi.
extends RefCounted

const COL_W := 300.0
const BOARD_BG := Color(0.0, 0.31, 0.47)        # Trello mavi pano
const LIST_BG := Color(0.92, 0.93, 0.95)
const CARD_BG := Color(1.0, 1.0, 1.0)
const CARD_HOVER := Color(0.96, 0.97, 0.99)
const INK := Color(0.09, 0.17, 0.3)
const SUB := Color(0.37, 0.42, 0.52)
static var _board := {}
static var _scroll := Vector2.ZERO
static var _board_sc: ScrollContainer = null
static var _drag := false
static var _moved := 0.0


static func _lang() -> String:
	return "en" if LazyFx.g("Lang").is_en() else "tr"


static func _load() -> Array:
	var lg := _lang()
	if _board.has(lg):
		return _board[lg]
	var path := "res://data/howto/board_%s.json" % lg
	if not FileAccess.file_exists(path):
		path = "res://data/howto/board_en.json"
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	_board[lg] = d if d is Array else []
	return _board[lg]


static func _style(bg: Color, radius := 8, pad := 8.0, shadow := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	if shadow:
		sb.shadow_color = Color(0.04, 0.12, 0.25, 0.25)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, 1)
	return sb


static func _lbl(t: String, size: int, col: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold and LazyFx.g("UI")._font_bold:
		l.add_theme_font_override("font", LazyFx.g("UI")._font_bold)
	return l


static func build_tab(body: Control, lw: float, _pick: Callable, _redraw: Callable) -> void:
	var board := _load()
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", _style(BOARD_BG, 10, 12.0))
	wrap.custom_minimum_size = Vector2(lw, 0)
	body.add_child(wrap)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	wrap.add_child(v)
	var head := HBoxContainer.new()
	var bt := _lbl("Chakra Warriors", 26, Color.WHITE, true)
	bt.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(bt)
	var hint := _lbl(LazyFx.g("Lang").t("Karta tıkla: ayrıntısı açılır. Sağa kaydırarak bütün listeleri gör."), 15, Color(1, 1, 1, 0.75))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(hint)
	v.add_child(head)
	# pano kendi çerçevesinde her yöne kayar (2026-12-17 kullanıcı: "aşağı inilmiyor, her yere hareket ettirilebilir yap"):
	# tekerlek aşağı-yukarı, Shift+tekerlek yana, fareyle tutup sürükle (kartın üstünden de); kısa tık kartı açar
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var vs := body.get_viewport().get_visible_rect().size
	sc.custom_minimum_size = Vector2(lw - 24.0, maxf(360.0, vs.y * 0.66))
	sc.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_sc = sc
	sc.gui_input.connect(func(e): _pan_input(e))
	v.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	sc.add_child(row)
	for li in board:
		var col := PanelContainer.new()
		col.add_theme_stylebox_override("panel", _style(LIST_BG, 10, 8.0))
		col.custom_minimum_size = Vector2(COL_W, 0)
		col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(col)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		col.add_child(cv)
		var lt := _lbl(String(li.get("list", "")), 17, INK, true)
		lt.custom_minimum_size = Vector2(COL_W - 16.0, 0)
		cv.add_child(lt)
		for c in li.get("cards", []):
			cv.add_child(_card(c, String(li.get("list", "")), body))
	# kaydırma yeri yeniden çizimde korunsun
	sc.ready.connect(func():
		sc.scroll_horizontal = int(_scroll.x)
		sc.scroll_vertical = int(_scroll.y))
	sc.get_h_scroll_bar().value_changed.connect(func(x): _scroll.x = x)
	sc.get_v_scroll_bar().value_changed.connect(func(y): _scroll.y = y)


## Panoda sürükleme / tekerlek (kartlardan da gelir)
static func _pan_input(e: InputEvent) -> bool:
	var sc := _board_sc
	if sc == null or not is_instance_valid(sc):
		return false
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_drag = true
				_moved = 0.0
			else:
				_drag = false
			return false
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			var d := 90.0 * (-1.0 if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] else 1.0)
			if mb.shift_pressed or mb.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
				sc.scroll_horizontal += int(d * 1.5)
			else:
				sc.scroll_vertical += int(d)
			sc.accept_event()
			return true
	elif e is InputEventMouseMotion and _drag:
		var mm := e as InputEventMouseMotion
		if mm.button_mask == 0:
			_drag = false
			return false
		_moved += mm.relative.length()
		sc.scroll_horizontal -= int(mm.relative.x)
		sc.scroll_vertical -= int(mm.relative.y)
		sc.accept_event()
		return true
	return false


static func _card(c: Dictionary, list_name: String, body: Control) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.focus_mode = Control.FOCUS_ALL
	var n := _style(CARD_BG, 8, 10.0, true)
	var h := _style(CARD_HOVER, 8, 10.0, true)
	h.border_color = Color(0.2, 0.45, 0.85)
	h.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", n)
	p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", h))
	p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", n))
	p.focus_entered.connect(func(): p.add_theme_stylebox_override("panel", h))
	p.focus_exited.connect(func(): p.add_theme_stylebox_override("panel", n))
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 2)
	var t := _lbl(String(c.get("t", "")), 16, INK)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = Vector2(COL_W - 36.0, 0)
	inner.add_child(t)
	if String(c.get("d", "")) != "":
		var ic := _lbl("≡", 15, SUB)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(ic)
	p.add_child(inner)
	p.gui_input.connect(func(e):
		var click: bool = e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _drag and _moved < 8.0
		if _pan_input(e):
			p.accept_event()
			return
		if click or (e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER, KEY_SPACE]) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A):
			p.accept_event()
			_open(c, list_name, body))
	return p


## Kart penceresi: Trello kart ayrıntısı gibi (liste adı, başlık, açıklama); boşluğa ya da Kapat'a basınca kapanır
static func _open(c: Dictionary, list_name: String, body: Control) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS   # oyun içi ayarlar duraklatılmış oyunda açılır: yoksa Kapat / boşluk tıklaması hiç gelmiyordu
	body.get_tree().root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	var vs := body.get_viewport().get_visible_rect().size
	var pw := minf(900.0, vs.x * 0.8)
	var ph := vs.y * 0.82
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(LIST_BG, 12, 22.0))
	panel.position = Vector2((vs.x - pw) * 0.5, (vs.y - ph) * 0.5)
	panel.size = Vector2(pw, ph)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var top := HBoxContainer.new()
	var ln := _lbl(LazyFx.g("Lang").t("Liste: %s") % list_name, 15, SUB)
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ln)
	var close := Button.new()
	close.text = LazyFx.g("Lang").t("Kapat")
	close.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	close.pressed.connect(func(): layer.queue_free())
	top.add_child(close)
	v.add_child(top)
	v.add_child(_lbl(String(c.get("t", "")), 28, INK, true))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.custom_minimum_size = Vector2(pw - 60.0, 0)
	rt.add_theme_font_size_override("normal_font_size", 18)
	rt.add_theme_font_size_override("bold_font_size", 18)
	rt.add_theme_color_override("default_color", INK)
	if LazyFx.g("UI")._font_bold:
		rt.add_theme_font_override("bold_font", LazyFx.g("UI")._font_bold)
	rt.text = _bb(String(c.get("d", "")))
	sc.add_child(rt)
	close.grab_focus()


## Markdown -> BBCode (kalın, başlık, madde, tablo) — Trello açıklamaları markdown
static func _bb(md: String) -> String:
	var out: Array = []
	var bold := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	var ital := RegEx.create_from_string("(?<![*\\w])\\*([^*\\n]+?)\\*(?![*\\w])")
	for raw in md.replace("\r\n", "\n").split("\n"):
		var l: String = String(raw).strip_edges(false, true)
		var hd := ""
		if l.strip_edges() == "---":
			out.append("")
			continue
		if l.begins_with("|"):
			var cells := l.strip_edges().trim_prefix("|").trim_suffix("|").split("|")
			var sep := true
			for cc in cells:
				if cc.strip_edges().replace("-", "").replace(":", "") != "":
					sep = false
			if sep:
				continue
			var cs: Array = []
			for cc in cells:
				cs.append(cc.strip_edges())
			l = "  " + "   ·   ".join(cs)
		elif l.begins_with("### "):
			hd = "20"
			l = l.substr(4)
		elif l.begins_with("## "):
			hd = "22"
			l = l.substr(3)
		elif l.begins_with("# "):
			hd = "24"
			l = l.substr(2)
		elif l.strip_edges().begins_with("- ") or l.strip_edges().begins_with("* "):
			var ind := l.length() - l.strip_edges(true, false).length()
			l = " ".repeat(ind + 2) + "•  " + l.strip_edges().substr(2)
		l = l.replace("[", "[lb]")
		l = bold.sub(l, "[b]$1[/b]", true)
		l = ital.sub(l, "[i]$1[/i]", true)
		if hd != "":
			l = "\n[b][font_size=%s]%s[/font_size][/b]" % [hd, l]
		out.append(l)
	return "\n".join(out)
