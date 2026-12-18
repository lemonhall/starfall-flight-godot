class_name StarMap
extends CanvasLayer
## Galactic navigation console: 8-system gate graph, route planner and base
## directory. Pure presentation; state and travel belong to Game.

var game: Node
var _root: Control
var _panel: PanelContainer
var _map_canvas: Control
var _system_buttons: Dictionary = {}
var _selected_system: String = "kepler"
var _summary_label: Label
var _location_label: Label
var _detail_title: Label
var _detail_code: Label
var _detail_desc: Label
var _detail_meta: Label
var _detail_route: Label
var _detail_bases: VBoxContainer
var _route_label: Label
var _status_label: Label
var _font_ui: Font
var _font_bold: Font
var _font_mono: Font

const AMBER := Color("#ffb454")
const CYAN := Color("#73e9ff")
const WHITE := Color("#edf7ff")
const MUTED := Color("#91aabd")
const GREEN := Color("#8af7c7")
const PURPLE := Color("#b58cff")
const INK := Color("#07111d")


func _ready() -> void:
	layer = 21
	visible = false
	_font_ui = game.hud.view.font_ui
	_font_bold = game.hud.view.font_bold
	_font_mono = game.hud.view.font_mono
	_build()


func _box(bg: Color, border: Color, width: int = 1, pad: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = maxi(4, pad - 3)
	style.content_margin_bottom = maxi(4, pad - 3)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	return style


func _button(text: String, primary: bool = false, min_width: float = 132.0, height: float = 38.0, font_size: int = 15) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, height)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _font_bold)
	button.add_theme_font_size_override("font_size", font_size)
	if primary:
		button.add_theme_stylebox_override("normal", _box(Color("#ffb454"), Color("#ffd58a"), 1, 9))
		button.add_theme_stylebox_override("hover", _box(Color("#ffd080"), Color("#fff2cf"), 1, 9))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", INK)
	else:
		button.add_theme_stylebox_override("normal", _box(Color(0.035, 0.078, 0.118, 0.86), Color(0.35, 0.7, 0.86, 0.36), 1, 9))
		button.add_theme_stylebox_override("hover", _box(Color(0.055, 0.14, 0.21, 0.96), AMBER, 1, 9))
		button.add_theme_color_override("font_color", Color("#d6e9f7"))
		button.add_theme_color_override("font_hover_color", WHITE)
	button.pressed.connect(func() -> void:
		if game != null and game.audio != null:
			game.audio.play("ui", 0.9, -8.0)
	)
	return button


func _label(text: String, font_size: int, color: Color, bold: bool = false, mono: bool = false, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font_mono if mono else (_font_bold if bold else _font_ui))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return label


func _rule(color: Color) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(0, 1)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.003, 0.009, 0.022, 0.965)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1320.0, 790.0)
	var panel_style := _box(Color(0.010, 0.027, 0.052, 0.99), Color(CYAN, 0.55), 1, 0)
	panel_style.border_width_top = 3
	_panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	_panel.add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 9)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	main.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)
	title_box.add_child(_label("ORBITAL CARTOGRAPHY  //  NEURAL NAVIGATION NET", 12, CYAN, false, true))
	title_box.add_child(_label("星图与航线规划", 32, WHITE, true))
	var info_box := VBoxContainer.new()
	info_box.custom_minimum_size = Vector2(540.0, 0.0)
	info_box.add_theme_constant_override("separation", 3)
	header.add_child(info_box)
	_summary_label = _label("", 15, AMBER, true, true)
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_box.add_child(_summary_label)
	_location_label = _label("", 14, WHITE, false, true)
	_location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_box.add_child(_location_label)
	main.add_child(_rule(Color(0.35, 0.7, 0.86, 0.3)))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main.add_child(body)
	var map_panel := PanelContainer.new()
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_panel.add_theme_stylebox_override("panel", _box(Color(0.008, 0.022, 0.043, 0.84), Color(0.35, 0.7, 0.86, 0.22), 1, 0))
	body.add_child(map_panel)
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(850.0, 560.0)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.draw.connect(_draw_map_canvas)
	map_panel.add_child(_map_canvas)
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var node_button := Button.new()
		node_button.focus_mode = Control.FOCUS_NONE
		node_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		node_button.add_theme_font_override("font", _font_bold)
		node_button.add_theme_font_size_override("font_size", 13)
		node_button.custom_minimum_size = Vector2(142.0, 54.0)
		node_button.size = Vector2(142.0, 54.0)
		node_button.pressed.connect(_select_system.bind(system_id))
		_map_canvas.add_child(node_button)
		_system_buttons[system_id] = node_button

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(372.0, 0.0)
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	_detail_code = _label("", 12, CYAN, false, true)
	side.add_child(_detail_code)
	_detail_title = _label("", 25, WHITE, true)
	side.add_child(_detail_title)
	_detail_desc = _label("", 14, Color("#bfd3e2"), false, false, true)
	_detail_desc.custom_minimum_size = Vector2(360.0, 0.0)
	side.add_child(_detail_desc)
	_detail_meta = _label("", 13, MUTED, false, true)
	side.add_child(_detail_meta)
	_detail_route = _label("", 13, AMBER, false, true)
	_detail_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_route.custom_minimum_size = Vector2(360.0, 0.0)
	side.add_child(_detail_route)
	side.add_child(_rule(Color(0.35, 0.7, 0.86, 0.2)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(360.0, 260.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_detail_bases = VBoxContainer.new()
	_detail_bases.custom_minimum_size = Vector2(352.0, 0.0)
	_detail_bases.add_theme_constant_override("separation", 6)
	scroll.add_child(_detail_bases)

	main.add_child(_rule(Color(0.35, 0.7, 0.86, 0.25)))
	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 5)
	main.add_child(footer)
	_route_label = _label("", 14, GREEN, false, true)
	footer.add_child(_route_label)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	footer.add_child(bottom)
	_status_label = _label("W/S 不用，选星域后用右侧按钮规划。合同进行中不能跃迁；先交付或放弃。", 13, MUTED)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_status_label)
	var close_button := _button("关闭星图  [M / ESC]", true, 250.0, 40.0, 16)
	close_button.pressed.connect(func() -> void: game.call("close_star_map"))
	bottom.add_child(close_button)


func open() -> void:
	visible = true
	_selected_system = String(game.current_system_id)
	_status_label.text = "点击星域查看基地；当前星域可直接设导航，远端可用航线按钮规划。合同进行中不能跃迁。"
	refresh()
	call_deferred("_layout_map_buttons")


func close() -> void:
	visible = false


func _select_system(system_id: String) -> void:
	if not UniverseCatalog.SYSTEMS.has(system_id):
		return
	_selected_system = system_id
	_status_label.text = "已选择 %s。规划航线后在太空中跟随琥珀色跃迁门标记，进入 140m 按 E。" % CareerCatalog.system_title(system_id)
	refresh()


func refresh() -> void:
	if not visible or game == null:
		return
	_summary_label.text = "%d 星域  ·  %d 基地  ·  %d 商品  ·  %d 舰船" % [
		UniverseCatalog.SYSTEM_ORDER.size(), CareerCatalog.STATION_ORDER.size(),
		CareerCatalog.COMMODITY_ORDER.size(), CareerCatalog.SHIP_ORDER.size(),
	]
	_location_label.text = "当前位置  //  %s  ·  %s" % [
		CareerCatalog.system_title(String(game.current_system_id)),
		CareerCatalog.station_title(String(game.last_station_id)),
	]
	_route_label.text = "航线  //  " + String(game.call("get_route_summary"))
	_layout_map_buttons()
	_refresh_map_buttons()
	_refresh_detail()
	_map_canvas.queue_redraw()


func _map_pos(system_id: String) -> Vector2:
	var spec: Dictionary = UniverseCatalog.SYSTEMS.get(system_id, {})
	var normalized: Vector2 = spec.get("map_pos", Vector2(0.5, 0.5))
	return Vector2(normalized.x * _map_canvas.size.x, (1.0 - normalized.y) * _map_canvas.size.y)


func _layout_map_buttons() -> void:
	if _map_canvas == null or _map_canvas.size.x < 200.0:
		return
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var button: Button = _system_buttons[system_id]
		var point: Vector2 = _map_pos(system_id)
		button.position = point - Vector2(71.0, 27.0)
		var spec: Dictionary = UniverseCatalog.SYSTEMS[system_id]
		button.text = "%s\n%s" % [String(spec["title"]), String(spec["code"])]


func _refresh_map_buttons() -> void:
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var button: Button = _system_buttons[system_id]
		var is_current: bool = system_id == String(game.current_system_id)
		var is_selected: bool = system_id == _selected_system
		var bg: Color = Color(0.07, 0.14, 0.21, 0.96) if is_selected else Color(0.025, 0.06, 0.10, 0.92)
		var border: Color = AMBER if is_selected else (CYAN if is_current else Color(0.3, 0.55, 0.7, 0.55))
		button.add_theme_stylebox_override("normal", _box(bg, border, 2 if is_selected else 1, 5))
		button.add_theme_stylebox_override("hover", _box(Color(0.065, 0.13, 0.19, 0.98), AMBER, 1, 5))
		button.add_theme_color_override("font_color", AMBER if is_selected else (CYAN if is_current else Color("#c7d9e7")))
		button.add_theme_color_override("font_hover_color", WHITE)
		button.tooltip_text = "%s · %d 基地 · 点击查看" % [String(UniverseCatalog.SYSTEMS[system_id]["title"]), UniverseCatalog.bases_in_system(system_id).size()]


func _draw_map_canvas() -> void:
	if game == null:
		return
	var drawn_links: Dictionary = {}
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		for neighbor_value: Variant in UniverseCatalog.SYSTEMS[system_id]["neighbors"]:
			var neighbor: String = String(neighbor_value)
			var a: String = system_id if system_id < neighbor else neighbor
			var b: String = neighbor if system_id < neighbor else system_id
			var key: String = a + "|" + b
			if drawn_links.has(key):
				continue
			drawn_links[key] = true
			var active: bool = false
			var route: Array[String] = game.travel_route
			for index: int in range(route.size() - 1):
				var r1: String = route[index]
				var r2: String = route[index + 1]
				if (r1 == system_id and r2 == neighbor) or (r1 == neighbor and r2 == system_id):
					active = true
					break
			var color: Color = AMBER if active else Color(0.25, 0.42, 0.56, 0.62)
			_map_canvas.draw_line(_map_pos(system_id), _map_pos(neighbor), color, 3.0 if active else 1.5, true)
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var point: Vector2 = _map_pos(system_id)
		var is_current: bool = system_id == String(game.current_system_id)
		var is_selected: bool = system_id == _selected_system
		var color: Color = AMBER if is_selected else (CYAN if is_current else Color(0.55, 0.72, 0.86, 0.8))
		_map_canvas.draw_circle(point, 42.0, Color(color, 0.06))
		if is_current:
			_map_canvas.draw_arc(point, 45.0, 0.0, TAU, 32, Color(CYAN, 0.55), 1.5, true)
		_map_canvas.draw_circle(point, 5.0, color)
	# Legend, top-left of the chart.
	_map_canvas.draw_circle(Vector2(34, 28), 5.0, CYAN)
	_map_canvas.draw_string(_font_mono, Vector2(46, 33), "CURRENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(CYAN, 0.9))
	_map_canvas.draw_circle(Vector2(148, 28), 5.0, AMBER)
	_map_canvas.draw_string(_font_mono, Vector2(160, 33), "SELECTED / ROUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(AMBER, 0.9))
	_map_canvas.draw_string(_font_mono, Vector2(22, _map_canvas.size.y - 20), "GALACTIC GATE GRAPH  //  %02d SYSTEMS  //  CLICK A NODE" % UniverseCatalog.SYSTEM_ORDER.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.68, 0.8, 0.75))


func _refresh_detail() -> void:
	var spec: Dictionary = UniverseCatalog.SYSTEMS.get(_selected_system, {})
	_detail_title.text = String(spec.get("title", _selected_system))
	_detail_code.text = String(spec.get("code", "")) + "  //  " + ("CURRENT SYSTEM" if _selected_system == String(game.current_system_id) else "REMOTE SYSTEM")
	_detail_desc.text = String(spec.get("description", ""))
	var neighbor_titles: Array[String] = []
	for neighbor_value: Variant in spec.get("neighbors", []):
		neighbor_titles.append(CareerCatalog.system_title(String(neighbor_value)))
	_detail_meta.text = "控制势力  %s\n基地数    %d    ·    跳跃门  %d\n连通      %s" % [
		CareerCatalog.faction_name(String(spec.get("faction", "ofa"))),
		UniverseCatalog.bases_in_system(_selected_system).size(),
		(spec.get("neighbors", []) as Array).size(),
		" / ".join(PackedStringArray(neighbor_titles)),
	]
	var path: Array[String] = []
	if _selected_system == String(game.current_system_id):
		_detail_route.text = "当前所在星域；右侧每个基地可直接设为导航点。"
	else:
		path = UniverseCatalog.find_route(String(game.current_system_id), _selected_system)
		_detail_route.text = "航线  //  " + (" → ".join(PackedStringArray(path)) if not path.is_empty() else "不可达")
	for child: Node in _detail_bases.get_children():
		_detail_bases.remove_child(child)
		child.queue_free()
	var route_button := _button("规划航线到 %s" % String(spec.get("title", "")), true, 352.0, 38.0, 15)
	route_button.pressed.connect(_on_route_to_selected)
	_detail_bases.add_child(route_button)
	_detail_bases.add_child(_rule(Color(0.35, 0.7, 0.86, 0.18)))
	for base_id: String in UniverseCatalog.bases_in_system(_selected_system):
		var base: Dictionary = CareerCatalog.STATIONS[base_id]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var head := HBoxContainer.new()
		row.add_child(head)
		var title_label := _label("%s  ·  %s" % [String(base["title"]), String(base["kind"])], 15, WHITE, true)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title_label)
		var action := _button("设导航" if _selected_system == String(game.current_system_id) else "飞往", false, 78.0, 30.0, 13)
		action.pressed.connect(_on_base_pressed.bind(_selected_system, base_id))
		head.add_child(action)
		row.add_child(_label("%s  ·  %s  ·  商品 %d 种" % [String(base["code"]), CareerCatalog.faction_name(String(base["issuer"])), CareerCatalog.market_items(base_id).size()], 11, MUTED, false, true))
		_detail_bases.add_child(row)
		_detail_bases.add_child(_rule(Color(0.35, 0.7, 0.86, 0.10)))


func _on_route_to_selected() -> void:
	if not bool(game.call("plan_route_to_system", _selected_system)):
		_status_label.text = "无法规划航线：星域不可达。"
		return
	_status_label.text = "航线已规划。离开星图后跟随琥珀色门标，进入 140m 按 E 跃迁。"
	refresh()


func _on_base_pressed(system_id: String, base_id: String) -> void:
	if system_id == String(game.current_system_id):
		game.call("plan_route_to_system", system_id, base_id)
		game.call("close_star_map")
		return
	if bool(game.call("plan_route_to_system", system_id, base_id)):
		_status_label.text = "航线已规划到 %s；终点导航：%s。" % [CareerCatalog.system_title(system_id), CareerCatalog.station_title(base_id)]
		refresh()
	else:
		_status_label.text = "无法规划航线。"
