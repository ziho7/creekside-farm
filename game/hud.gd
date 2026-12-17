extends CanvasLayer

signal tool_chosen(index: int)
signal sleep_requested
signal seed_requested

const Fishing = preload("res://game/fishing.gd")
const FishingMeter = preload("res://game/fishing_meter.gd")
const TOOLS := ["锄头", "浇水壶", "种子", "斧头", "采收", "钓竿"]
const ICONS := ["hoe", "can", "seeds", "axe", "berry", "rod"]
const SUPPLIES := ["草莓", "卷心菜", "白菜", "木材", "苹果", "鲫鱼", "金币"]
const SUPPLY_ICONS := ["berry", "cabbage", "napa", "wood", "apple", "fish", "coin"]
const FARM_GUIDE := "WASD / 方向键 移动     ·     左键 / E 互动     ·     右键取消"
const FOREST := Color("#35584D")
const PINE := Color("#29493F")
const INK := Color("#35483C")
const MUTED := Color("#67735F")
const PAPER := Color("#FFF5DF")
const EDGE := Color("#B8A27E")
const GOLD := Color("#F4CF84")

var screen: Control
var day_label: Label
var seed_button: Button
var toast: Label
var hint: Label
var tray: HBoxContainer
var tool_panel: PanelContainer
var guide: Label
var rest: Button
var bite_prompt: Label
var meter := FishingMeter.new()
var buttons: Array[Button] = []
var captions: Array[Label] = []
var shortcuts: Array[Label] = []
var amounts: Array[Label] = []
var slots: Array[Dictionary] = []
var hud_font := SystemFont.new()
var bold_font := SystemFont.new()
var toast_left := 0.0
var selected := -1

func _ready() -> void:
	var families := PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Arial"])
	hud_font.font_names = families
	bold_font.font_names = families
	bold_font.font_weight = 650
	screen = Control.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_calendar()
	_make_inventory()
	_make_toolbar()
	_make_feedback()
	select(1)

func _make_calendar() -> void:
	var left := HBoxContainer.new()
	screen.add_child(left)
	left.position = Vector2(20, 16)
	left.add_theme_constant_override("separation", 7)
	var date := _panel(_surface(FOREST, PINE, 13, Vector2(12, 7), true))
	left.add_child(date)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	date.add_child(line)
	line.add_child(_icon("sun", 26))
	var season := _label(13, GOLD, true)
	season.text = "春"
	line.add_child(season)
	line.add_child(_divider(Color("#6C8775"), 16))
	day_label = _label(16, PAPER, true)
	line.add_child(day_label)
	seed_button = _command_button("seeds", "Q", "切换要播的种子（Q）")
	seed_button.pressed.connect(func(): seed_requested.emit())
	left.add_child(seed_button)

func _make_inventory() -> void:
	var right := HBoxContainer.new()
	screen.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -20
	right.offset_left = -20
	right.offset_top = 16
	right.add_theme_constant_override("separation", 7)
	var bag := _panel(_surface(PAPER, EDGE, 13, Vector2(9, 5), true))
	right.add_child(bag)
	var row := HBoxContainer.new()
	bag.add_child(row)
	row.add_theme_constant_override("separation", 9)
	var title := _label(12, MUTED, true)
	title.text = "背包"
	row.add_child(title)
	row.add_child(_divider(Color("#D8C9A8"), 16))
	for i in SUPPLIES.size():
		var item := HBoxContainer.new()
		item.tooltip_text = SUPPLIES[i]
		item.add_theme_constant_override("separation", 2)
		if i == SUPPLIES.size() - 1:
			var purse := _panel(_surface(Color("#F4D9A1"), Color("#DEC08B"), 8, Vector2(5, 0)))
			row.add_child(purse)
			purse.add_child(item)
		else:
			row.add_child(item)
		item.add_child(_icon(SUPPLY_ICONS[i], 21))
		var count := _label(14, INK, true)
		count.custom_minimum_size.x = 10
		item.add_child(count)
		amounts.append(count)
	rest = _command_button("moon", "N", "休息到明天并保存（N）")
	rest.text = "休息"
	rest.pressed.connect(func(): sleep_requested.emit())
	right.add_child(rest)

func _make_toolbar() -> void:
	var dock := VBoxContainer.new()
	screen.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_top = -9
	dock.offset_bottom = -9
	dock.add_theme_constant_override("separation", 5)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = _label(13, PAPER, true)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal", _surface(Color("#304D42EF"), Color("#81957A"), 10, Vector2(12, 3), true))
	dock.add_child(hint)
	tool_panel = _panel(_surface(PAPER, EDGE, 15, Vector2(6, 4), true))
	tool_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dock.add_child(tool_panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 2)
	tool_panel.add_child(inner)
	tray = HBoxContainer.new()
	tray.alignment = BoxContainer.ALIGNMENT_CENTER
	tray.add_theme_constant_override("separation", 4)
	inner.add_child(tray)
	slots = [
		{"normal": _surface(Color("#F4E8CF"), Color("#D8C9AB"), 10),
		 "hover": _surface(Color("#FFEBC5"), Color("#B69768"), 10),
		 "pressed": _surface(Color("#F0D6A6"), EDGE, 10)},
		{"normal": _surface(FOREST, PINE, 10),
		 "hover": _surface(Color("#476C5B"), PINE, 10),
		 "pressed": _surface(PINE, PINE, 10)}
	]
	for i in TOOLS.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(61, 51)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "%d  %s" % [i+1, TOOLS[i]]
		button.pressed.connect(func(): tool_chosen.emit(i))
		tray.add_child(button)
		# The icon, number and title stay inside the button's one click area.
		var icon := _icon(ICONS[i], 32)
		button.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		icon.offset_left = -15
		icon.offset_right = 17
		icon.offset_top = 2
		icon.offset_bottom = 34
		var key := _label(10, MUTED, true)
		key.text = str(i+1)
		button.add_child(key)
		key.position = Vector2(6, 2)
		var caption := _label(11, INK, true)
		caption.text = TOOLS[i]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_top = -19
		caption.offset_bottom = -2
		buttons.append(button)
		shortcuts.append(key)
		captions.append(caption)
	guide = _label(11, MUTED)
	guide.text = FARM_GUIDE
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(guide)

func _make_feedback() -> void:
	var toast_line := CenterContainer.new()
	screen.add_child(toast_line)
	toast_line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_line.offset_top = 66
	toast_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast = _label(15, PAPER, true)
	toast.add_theme_stylebox_override("normal", _surface(FOREST, Color("#80977A"), 12, Vector2(15, 6), true))
	toast.modulate.a = 0
	toast_line.add_child(toast)
	screen.add_child(meter)
	meter.hide()
	bite_prompt = _label(24, INK, true)
	bite_prompt.text = "!"
	bite_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bite_prompt.add_theme_stylebox_override("normal", _surface(GOLD, Color("#A78650"), 13, Vector2(5, 2), true))
	bite_prompt.size = Vector2(36, 42)
	screen.add_child(bite_prompt)
	bite_prompt.hide()

func _icon(asset: String, edge: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load("res://game/icons/%s.svg" % asset)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(edge, edge)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _divider(tint: Color, height: int) -> ColorRect:
	var line := ColorRect.new()
	line.color = tint
	line.custom_minimum_size = Vector2(1, height)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

func _panel(surface: StyleBoxFlat) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", surface)
	return panel

func _command_button(icon_name: String, shortcut: String, tooltip: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	button.custom_minimum_size.y = 39
	button.icon = load("res://game/icons/%s.svg" % icon_name)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 21)
	button.add_theme_constant_override("h_separation", 5)
	button.add_theme_font_override("font", bold_font)
	button.add_theme_font_size_override("font_size", 13)
	# expand_icon does not reserve a column in the button's minimum width.
	button.custom_minimum_size.x = 131 if shortcut == "Q" else 91
	for state in ["normal", "hover", "pressed"]:
		var fill := PAPER if state == "normal" else Color("#FFE7BA")
		var surface := _surface(fill, EDGE, 12, Vector2(8, 4), true)
		surface.content_margin_right = 28
		button.add_theme_stylebox_override(state, surface)
		button.add_theme_color_override("font_color" if state == "normal" else "font_"+state+"_color", INK)
	var cap := _label(10, MUTED, true)
	cap.text = shortcut
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_stylebox_override("normal", _surface(Color("#EFE5CE"), Color("#D9CBAE"), 5, Vector2(2, 0)))
	button.add_child(cap)
	cap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	cap.offset_left = -24
	cap.offset_right = -7
	cap.offset_top = -9
	cap.offset_bottom = 9
	return button

func _label(font_size: int, tint: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", bold_font if bold else hud_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _surface(fill: Color, edge: Color, radius: int, padding := Vector2.ZERO, shadow := false) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = fill
	surface.border_color = edge
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(radius)
	surface.content_margin_left = padding.x
	surface.content_margin_right = padding.x
	surface.content_margin_top = padding.y
	surface.content_margin_bottom = padding.y
	if shadow:
		surface.shadow_color = Color("#2C42353D")
		surface.shadow_size = 3
		surface.shadow_offset = Vector2(0, 2)
	return surface

func select(index: int) -> void:
	if selected == index:
		return
	selected = index
	for i in buttons.size():
		var active := i == selected
		for state in ["normal","hover","pressed"]:
			buttons[i].add_theme_stylebox_override(state, slots[int(active)][state])
		captions[i].add_theme_color_override("font_color", PAPER if active else INK)
		shortcuts[i].add_theme_color_override("font_color", GOLD if active else MUTED)

func sync(day: int, seed_name: String, berries: int, cabbages: int, coins: int, wood: int, fish: int, apples: int, napa: int = 0) -> void:
	day_label.text = "第 %d 天" % day
	seed_button.text = seed_name + "种子"
	var counts := [berries,cabbages,napa,wood,apples,fish,coins]
	for i in counts.size():
		amounts[i].text = str(counts[i])
		var item := amounts[i].get_parent() as Control
		item.tooltip_text = "%s ×%d" % [SUPPLIES[i],counts[i]]

func set_fishing_phase(phase: int) -> void:
	var active := phase != Fishing.Phase.IDLE
	tray.visible = not active
	seed_button.visible = not active
	rest.visible = not active
	hint.add_theme_font_size_override("font_size", 16 if active else 13)
	guide.text = "空格也可控制     ·     右键 / Esc 收竿" if active else FARM_GUIDE
	bite_prompt.visible = phase == Fishing.Phase.BITE
	meter.visible = phase == Fishing.Phase.REELING
	hint.visible = phase != Fishing.Phase.LANDING
	tool_panel.visible = phase != Fishing.Phase.LANDING
	match phase:
		Fishing.Phase.CASTING: hint.text = "抛竿"
		Fishing.Phase.WAITING: hint.text = "留意浮漂，等鱼咬钩"
		Fishing.Phase.BITE: hint.text = "鱼咬钩了！点左键提竿"
		Fishing.Phase.REELING: hint.text = "按住左键上升，松开下降，让绿框跟住鱼"

func update_fishing(fishing: Fishing, float_screen: Vector2, farmer_screen: Vector2) -> void:
	if bite_prompt.visible:
		var pos := float_screen - Vector2(bite_prompt.size.x * 0.5, 61 + sin(fishing.elapsed * 13) * 3)
		bite_prompt.position = pos.clamp(Vector2(8, 62), screen.size - bite_prompt.size - Vector2(8, 50))
	if meter.visible:
		var x := minf(float_screen.x, farmer_screen.x) - meter.size.x - 40.0
		if x < 12.0: x = maxf(float_screen.x, farmer_screen.x) + 40.0
		var pos := Vector2(x, float_screen.y - meter.size.y * 0.55)
		meter.position = pos.clamp(Vector2(12, 68), screen.size - meter.size - Vector2(12, 64))
		meter.display(fishing)

func show_feedback(message: String) -> void:
	toast.text = message
	toast_left = 2.8
	toast.modulate.a = 1.0

func _process(delta: float) -> void:
	if toast_left > 0:
		toast_left = maxf(0, toast_left - delta)
		toast.modulate.a = minf(toast_left*3, 1.0)
