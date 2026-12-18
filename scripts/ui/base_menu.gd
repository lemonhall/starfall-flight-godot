class_name BaseMenu
extends CanvasLayer
## Programmatic base-services UI: Bar / Jobs, Commodity Trader,
## Equipment Dealer, Ship Dealer and Launch Pad. All actions call Game's
## career API; this layer only draws and gathers clicks.

var game: Node
var _root: Control
var _panel: PanelContainer
var _station_title: Label
var _station_code: Label
var _credit_label: Label
var _cargo_label: Label
var _ship_label: Label
var _rep_label: Label
var _content: VBoxContainer
var _scroll: ScrollContainer
var _status: Label
var _tab_buttons: Dictionary = {}
var _current_tab: String = "bar"
var _weapon_group: int = 0
var _status_ttl: float = 0.0
var _font_ui: Font
var _font_bold: Font
var _font_mono: Font

const AMBER := Color("#ffb454")
const CYAN := Color("#73e9ff")
const WHITE := Color("#edf7ff")
const MUTED := Color("#91aabd")
const GREEN := Color("#8af7c7")
const RED := Color("#ff5b4c")
const INK := Color("#07111d")
const TABS: Array[Array] = [
	["bar", "酒吧 / 任务", "B A R   //   J O B S"],
	["trade", "商品交易", "C O M M O D I T Y   T R A D E R"],
	["equipment", "装备商", "E Q U I P M E N T   D E A L E R"],
	["ship", "船商", "S H I P   D E A L E R"],
	["launch", "发射坪", "L A U N C H   P A D"],
]


func _ready() -> void:
	layer = 20
	visible = false
	_font_ui = game.hud.view.font_ui
	_font_bold = game.hud.view.font_bold
	_font_mono = game.hud.view.font_mono
	_build()


func _process(delta: float) -> void:
	if not visible:
		return
	if _status_ttl > 0.0:
		_status_ttl -= delta
		_status.modulate.a = clampf(_status_ttl / 0.5, 0.0, 1.0)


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


func _button(text: String, primary: bool = false, min_width: float = 118.0, height: float = 36.0, font_size: int = 15) -> Button:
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
		button.add_theme_stylebox_override("disabled", _box(Color(0.025, 0.05, 0.08, 0.5), Color(0.25, 0.38, 0.48, 0.2), 1, 9))
		button.add_theme_color_override("font_color", Color("#d6e9f7"))
		button.add_theme_color_override("font_hover_color", WHITE)
		button.add_theme_color_override("font_disabled_color", Color("#516675"))
	button.pressed.connect(func() -> void:
		if game != null and game.audio != null:
			game.audio.play("ui", 0.9, -8.0)
	)
	return button


func _label(text: String, font_size: int, color: Color, bold: bool = false, mono: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font_mono if mono else (_font_bold if bold else _font_ui))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


func _rule(color: Color) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(0, 1)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule


func _build() -> void:
	_root = Control.new()
	_root.name = "BaseRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.012, 0.026, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1300.0, 780.0)
	var panel_style := _box(Color(0.012, 0.03, 0.056, 0.985), Color(0.0, 0.0, 0.0, 0.0), 0, 0)
	panel_style.border_color = Color(AMBER, 0.72)
	panel_style.set_border_width_all(1)
	panel_style.border_width_top = 3
	panel_style.corner_radius_top_left = 3
	panel_style.corner_radius_top_right = 3
	panel_style.corner_radius_bottom_left = 3
	panel_style.corner_radius_bottom_right = 3
	_panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	_panel.add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	main.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)
	_station_code = _label("", 12, CYAN, false, true)
	title_box.add_child(_station_code)
	_station_title = _label("", 32, WHITE, true)
	title_box.add_child(_station_title)
	var summary := VBoxContainer.new()
	summary.custom_minimum_size = Vector2(360.0, 0.0)
	summary.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	summary.add_theme_constant_override("separation", 3)
	header.add_child(summary)
	_credit_label = _label("", 20, AMBER, true, true)
	summary.add_child(_credit_label)
	_cargo_label = _label("", 14, WHITE, false, true)
	summary.add_child(_cargo_label)
	_ship_label = _label("", 14, WHITE, false, false)
	summary.add_child(_ship_label)
	_rep_label = _label("", 12, MUTED, false, true)
	main.add_child(_rep_label)
	main.add_child(_rule(Color(0.35, 0.7, 0.86, 0.3)))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	main.add_child(body)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size = Vector2(190.0, 0.0)
	nav.add_theme_constant_override("separation", 9)
	body.add_child(nav)
	for tab: Array in TABS:
		var button := _button(String(tab[1]), false, 186.0, 46.0, 17)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_set_tab.bind(String(tab[0])))
		nav.add_child(button)
		_tab_buttons[String(tab[0])] = button
	var map_button := _button("星图导航  [M]", false, 186.0, 42.0, 16)
	map_button.pressed.connect(func() -> void: game.call("open_star_map"))
	nav.add_child(map_button)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(filler)
	var pad_note := _label("鼠标操作基地服务\nESC：离港", 12, MUTED, false, true)
	nav.add_child(pad_note)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(980.0, 0.0)
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(980.0, 0.0)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	_scroll.add_child(_content)

	main.add_child(_rule(Color(0.35, 0.7, 0.86, 0.25)))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	main.add_child(footer)
	_status = _label("", 14, Color("#cbdae7"))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_status)
	var leave := _button("离港 / 启动引擎  [ESC]", true, 280.0, 44.0, 17)
	leave.pressed.connect(func() -> void: game.call("leave_base"))
	footer.add_child(leave)


func open(station_id: String, tab: String = "bar") -> void:
	visible = true
	_current_tab = tab
	_status.text = ""
	_status_ttl = 0.0
	refresh()


func close() -> void:
	visible = false


func _set_tab(tab: String) -> void:
	_current_tab = tab
	_status.text = ""
	_status_ttl = 0.0
	refresh()


func _say(text: String, color: Color = Color("#cbdae7")) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
	_status.modulate.a = 1.0
	_status_ttl = 5.5


func refresh() -> void:
	if not visible or game == null:
		return
	var sid: String = String(game.docked_station_id)
	_station_title.text = CareerCatalog.station_title(sid)
	_station_code.text = "%s  //  %s  //  BASE SERVICES" % [
		CareerCatalog.system_code(String(CareerCatalog.STATIONS[sid]["system_id"])), CareerCatalog.station_code(sid),
	]
	_credit_label.text = "CREDITS  %s CR" % _format_number(int(game.credits))
	_cargo_label.text = "货舱  %d / %d" % [int(game.call("cargo_used")), int(game.call("cargo_capacity"))]
	_ship_label.text = "%s  ·  %s" % [CareerCatalog.ship_name(String(game.ship_id)), String(CareerCatalog.ship(String(game.ship_id)).get("role", ""))]
	var parts: Array[String] = []
	for faction: String in CareerCatalog.FACTION_ORDER:
		var value: float = float((game.reputation as Dictionary).get(faction, 0.0))
		parts.append("%s %s (%+.2f)" % [String(CareerCatalog.FACTIONS[faction]["short"]), CareerCatalog.reputation_label(value), value])
	_rep_label.text = "声望  " + "   ·   ".join(PackedStringArray(parts))
	for tab: Array in TABS:
		var button: Button = _tab_buttons[String(tab[0])]
		button.text = ("▸ " if String(tab[0]) == _current_tab else "   ") + String(tab[1])
		button.add_theme_color_override("font_color", AMBER if String(tab[0]) == _current_tab else Color("#d6e9f7"))
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match _current_tab:
		"trade":
			_render_trade(sid)
		"equipment":
			_render_equipment(sid)
		"ship":
			_render_ships(sid)
		"launch":
			_render_launch(sid)
		_:
			_render_bar(sid)


func _format_number(value: int) -> String:
	var raw: String = str(maxi(0, value))
	var output: String = ""
	while raw.length() > 3:
		output = "," + raw.substr(raw.length() - 3) + output
		raw = raw.substr(0, raw.length() - 3)
	return raw + output


func _section(title: String, subtitle: String = "") -> void:
	_content.add_child(_label(title, 24, AMBER, true))
	if not subtitle.is_empty():
		_content.add_child(_label(subtitle, 14, MUTED, false, true))
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.22)))


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	return row


# ---------------------------------------------------------------------------
# Bar / jobs / reputation
# ---------------------------------------------------------------------------


func _render_bar(sid: String) -> void:
	_section("酒吧与任务板", "JOB BOARD  //  完成签发基地的合同可获得信用点与声望")
	_content.add_child(_label(String(game.call("get_market_headline", sid)), 13, CYAN, false, true))
	if not String(game.last_market_event).is_empty():
		_content.add_child(_label("银河快讯 // " + String(game.last_market_event), 12, Color("#b58cff"), false, true))
	var wanted_status: Dictionary = game.call("get_wanted_status")
	var wanted_map: Dictionary = wanted_status.get("wanted", {})
	var any_wanted: bool = bool(wanted_status.get("any_wanted", false))
	_content.add_child(_label("通缉档案 // OFA %d/5  ·  HELIOS %d/5  ·  FRONTIER %d/5%s" % [
		int(wanted_map.get("ofa", 0)), int(wanted_map.get("helios", 0)), int(wanted_map.get("frontier", 0)),
		"  ·  高等级通缉会召来巡逻艇" if any_wanted else "  ·  无通缉",
	], 12, AMBER if any_wanted else MUTED, false, true))
	var local_issuer: String = String(CareerCatalog.STATIONS.get(sid, {}).get("issuer", "ofa"))
	var local_wanted: int = int(wanted_map.get(local_issuer, 0))
	if local_wanted > 0:
		var wanted_row := _row()
		var wanted_label := _label("本地 %s 通缉 Lv.%d：缴纳罚金 %s CR 可撤销（声望 +0.03）" % [
			CareerCatalog.faction_name(local_issuer), local_wanted, _format_number(CareerCatalog.wanted_clear_cost(local_wanted)),
		], 13, AMBER, true)
		wanted_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wanted_row.add_child(wanted_label)
		var clear_wanted_button := _button("缴纳罚金 · 撤销通缉", false, 190.0, 34.0, 14)
		clear_wanted_button.pressed.connect(_on_clear_wanted)
		wanted_row.add_child(clear_wanted_button)
		_content.add_child(wanted_row)
	var campaign: Dictionary = game.call("get_campaign_status")
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	if bool(campaign.get("completed", false)):
		_content.add_child(_label("主线档案 // 《失重回声》三幕已完成", 16, GREEN, true))
		_content.add_child(_label(String(campaign.get("brief", "")), 13, Color("#bfd3e2")))
	else:
		_content.add_child(_label("主线 // %s  [%d/%d]" % [String(campaign.get("act_title", "")), int(campaign.get("stage", 0)) + 1, int(campaign.get("total", 6))], 15, CYAN, true))
		_content.add_child(_label(String(campaign.get("title", "")), 18, WHITE, true))
		_content.add_child(_label(String(campaign.get("brief", "")), 14, Color("#bfd3e2")))
		var campaign_mission: Dictionary = campaign.get("mission", {})
		_content.add_child(_label("签发：%s  ·  奖励 %s CR  ·  声望 +%.2f" % [
			String(campaign.get("issuer_title", "")), _format_number(int(campaign_mission.get("reward", 0))),
			float(campaign_mission.get("rep_reward", 0.0)),
		], 13, MUTED, false, true))
		if bool(campaign.get("available_here", false)):
			var campaign_button := _button("接取主线合同", true, 220.0, 38.0, 16)
			campaign_button.pressed.connect(_on_accept.bind(campaign_mission))
			_content.add_child(campaign_button)
		elif not (game.active_mission as Dictionary).is_empty():
			_content.add_child(_label("当前合同进行中；完成后回签发基地查看下一段主线。", 13, MUTED))
		else:
			_content.add_child(_label("下一段主线需前往 %s 的酒吧接取；可先用星图规划航线。" % String(campaign.get("issuer_title", "")), 13, AMBER))
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	var endgame_status: Dictionary = game.call("get_endgame_status")
	if bool(endgame_status.get("unlocked", false)):
		_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
		_content.add_child(_label("终局行动 // 回声断层  [已通关 %d 次 · 最高 T%d]" % [int(endgame_status.get("clears", 0)), int(endgame_status.get("best_tier", 0))], 16, Color("#ffcf6a"), true))
		_content.add_child(_label(String(endgame_status.get("brief", "")), 14, Color("#bfd3e2")))
		var endgame_mission: Dictionary = endgame_status.get("mission", {})
		_content.add_child(_label("当前档位 T%d / 最高可挑战 T%d  ·  三波共10机（2→3→5）  ·  奖励 %s CR  ·  声望 +%.2f" % [
			int(endgame_status.get("tier", 1)), int(endgame_status.get("max_tier", 1)), _format_number(int(endgame_status.get("reward", 0))),
			float(endgame_mission.get("rep_reward", 0.0)),
		], 13, MUTED, false, true))
		if bool(endgame_status.get("available_here", false)):
			var tier_row := _row()
			var tier_label := _label("选择回声断层档位：T%d（通关奖励递增，敌人逐档增强；仅可挑战已解锁档）" % int(endgame_status.get("tier", 1)), 14, CYAN, true)
			tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tier_row.add_child(tier_label)
			var lower_button := _button("降档", false, 76.0, 34.0, 14)
			lower_button.disabled = int(endgame_status.get("tier", 1)) <= 1
			lower_button.pressed.connect(_on_endgame_tier.bind(-1))
			tier_row.add_child(lower_button)
			var higher_button := _button("升档", false, 76.0, 34.0, 14)
			higher_button.disabled = int(endgame_status.get("tier", 1)) >= int(endgame_status.get("max_tier", 1))
			higher_button.pressed.connect(_on_endgame_tier.bind(1))
			tier_row.add_child(higher_button)
			_content.add_child(tier_row)
			var start_endgame_button := _button("开始终局行动", true, 240.0, 40.0, 16)
			start_endgame_button.pressed.connect(_on_accept_endgame)
			_content.add_child(start_endgame_button)
		elif not (game.active_mission as Dictionary).is_empty():
			_content.add_child(_label("当前合同进行中；完成后回天顶塔城酒吧可开始/调整终局行动。", 13, MUTED))
		else:
			_content.add_child(_label("回声断层试炼仅在 Zenith Crown 的天顶塔城开放；完成主线后飞往新边疆。", 13, AMBER))
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	if not (game.active_mission as Dictionary).is_empty():
		var mission: Dictionary = game.active_mission
		_content.add_child(_label("当前合同  //  %s" % String(mission.get("title", "")), 20, CYAN, true))
		_content.add_child(_label(String(mission.get("brief", "")), 15, Color("#d6e5ef")))
		_content.add_child(_label("目标：%s    奖励 %s CR" % [String(game.call("get_mission_objective_text")), _format_number(int(mission.get("reward", 0)))], 15, AMBER, false, true))
		_content.add_child(_label("合同进行中：离港会从碎石带入口重新开始该合同，未完成进度重置；中途可在本基地交易/整备。", 13, MUTED))
		var abandon := _button("放弃当前合同（签发方声望 −0.06）", false, 360.0, 38.0, 15)
		abandon.pressed.connect(_on_abandon)
		_content.add_child(abandon)
	else:
		var issuer: String = String(CareerCatalog.STATIONS.get(sid, {}).get("issuer", "ofa"))
		var offers: Array = game.call("get_offers_for_station", sid)
		if offers.is_empty():
			_content.add_child(_label("任务板关闭：%s 拒绝与你合作。声望低于 %.2f；可以在下面打点关系。" % [String(CareerCatalog.FACTIONS[issuer]["name"]), CareerCatalog.MIN_JOB_REPUTATION], 16, RED))
		else:
			for offer: Dictionary in offers:
				_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
				var head := _row()
				var title := _label("%s  ·  %s" % [String(offer.get("title", "合同")), CareerCatalog.mission_type_label(String(offer.get("type", "clear")))], 19, WHITE, true)
				title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				head.add_child(title)
				head.add_child(_label("%s CR  ·  声望 +%.2f" % [_format_number(int(offer.get("reward", 0))), float(offer.get("rep_reward", 0.0))], 16, AMBER, false, true))
				_content.add_child(head)
				_content.add_child(_label(String(offer.get("brief", "")), 15, Color("#bfd3e2")))
				_content.add_child(_label("敌机槽位 %s  ·  目标 %s  ·  %s" % [str(offer.get("slots", [])), str(offer.get("target_slot", -1)), CareerCatalog.mission_target_text(offer)], 13, MUTED, false, true))
				var take := _button("接受并出击", true, 190.0, 38.0, 16)
				take.pressed.connect(_on_accept.bind(offer))
				_content.add_child(take)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	var bribe_row := _row()
	var bribe_text := _label("打点关系 / BRIBE   ·   让签发基地声望 +%.2f（花费 %s CR）" % [CareerCatalog.BRIBE_REPUTATION, _format_number(CareerCatalog.BRIBE_COST)], 14, Color("#bfd3e2"))
	bribe_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bribe_row.add_child(bribe_text)
	var bribe_button := _button("打点关系", false, 140.0, 36.0, 15)
	bribe_button.pressed.connect(_on_bribe)
	bribe_row.add_child(bribe_button)
	_content.add_child(bribe_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("酒吧传闻  //  “外环矿工缺水、药品和奢侈品；回工业区时带些舰船零件更赚钱。”", 13, MUTED))
	_content.add_child(_label("酒吧传闻  //  “装备商永远收维修费，别把护盾电池当零钱用。”", 13, MUTED))


func _on_accept(offer: Dictionary) -> void:
	if not bool(game.call("accept_mission", offer)):
		_say("无法接受合同：当前已有任务或不在基地。", AMBER)
		return


func _on_abandon() -> void:
	if bool(game.call("abandon_active_mission")):
		_say("合同已放弃，签发方声望 −0.06。", AMBER)
		refresh()
	else:
		_say("没有可放弃的合同。", AMBER)


func _on_bribe() -> void:
	if bool(game.call("base_bribe")):
		_say("关系已打点：签发基地声望 +%.2f，−%d CR。" % [CareerCatalog.BRIBE_REPUTATION, CareerCatalog.BRIBE_COST], GREEN)
	else:
		_say("打点关系失败：信用点不足，或你已经在基地。", AMBER)
	refresh()


# ---------------------------------------------------------------------------
# Commodity trader
# ---------------------------------------------------------------------------


func _render_trade(sid: String) -> void:
	_section("商品交易", "COMMODITY TRADER  //  %d 种本地货 · 市场周期 #%d；买卖推动库存/报价，跃迁或交付后回补；[禁运]品会被巡查哨扫描" % [CareerCatalog.market_items(sid).size(), int(game.market_ticks)])
	var header := _row()
	for text_width: Array in [["商品", 240.0], ["动态报价 / 库存", 200.0], ["持有", 60.0]]:
		var h := _label(String(text_width[0]), 12, MUTED, false, true)
		h.custom_minimum_size = Vector2(float(text_width[1]), 0.0)
		header.add_child(h)
	_content.add_child(header)
	for item_id: String in CareerCatalog.market_items(sid):
		var spec: Dictionary = CareerCatalog.COMMODITIES[item_id]
		var row := _row()
		var name_box := VBoxContainer.new()
		name_box.custom_minimum_size = Vector2(240.0, 0.0)
		var banned: bool = CareerCatalog.is_contraband(String(CareerCatalog.STATIONS[sid]["issuer"]), item_id)
		name_box.add_child(_label("%s  ·  %s  /  %s%s" % [String(spec["name"]), String(spec["code"]), String(spec.get("category", "商品")), "  [禁运]" if banned else ""], 15, RED if banned else WHITE, true))
		name_box.add_child(_label(String(spec["description"]), 12, MUTED))
		row.add_child(name_box)
		var price: Array = game.call("get_market_quote", sid, item_id)
		var baseline: Array = CareerCatalog.market_price(sid, item_id)
		var quote_color: Color = AMBER if int(price[0]) > int(baseline[0]) else (GREEN if int(price[0]) < int(baseline[0]) else Color("#d5eaff"))
		var price_label := _label("买 %d / 卖 %d · 存%d" % [int(price[0]), int(price[1]), int(game.call("market_stock", sid, item_id))], 14, quote_color, false, true)
		price_label.custom_minimum_size = Vector2(200.0, 0.0)
		price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(price_label)
		var held := _label("×%d" % int((game.cargo as Dictionary).get(item_id, 0)), 16, WHITE, true, true)
		held.custom_minimum_size = Vector2(48.0, 0.0)
		held.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(held)
		for action: Array in [["买 1", "buy", 1], ["买 5", "buy", 5], ["卖 1", "sell", 1], ["卖 5", "sell", 5]]:
			var btn := _button(String(action[0]), String(action[1]) == "buy" and int(action[2]) == 1, 68.0, 32.0, 13)
			btn.pressed.connect(_on_trade.bind(item_id, String(action[1]), int(action[2])))
			row.add_child(btn)
		_content.add_child(row)


func _on_trade(item_id: String, mode: String, qty: int) -> void:
	var ok: bool = false
	if mode == "buy":
		ok = bool(game.call("base_buy_commodity", item_id, qty))
		if ok:
			var buy_quote: Array = game.call("get_market_quote", game.docked_station_id, item_id)
			_say("已买入 %s ×%d · 现价 买%d/卖%d · 库存%d。" % [CareerCatalog.commodity_name(item_id), qty, int(buy_quote[0]), int(buy_quote[1]), int(game.call("market_stock", game.docked_station_id, item_id))], GREEN)
		else:
			_say("买入失败：信用点不足、本地库存不够，或货舱已满。", AMBER)
	else:
		ok = bool(game.call("base_sell_commodity", item_id, qty))
		if ok:
			var sell_quote: Array = game.call("get_market_quote", game.docked_station_id, item_id)
			_say("已卖出 %s ×%d · 现价 买%d/卖%d · 库存%d。" % [CareerCatalog.commodity_name(item_id), qty, int(sell_quote[0]), int(sell_quote[1]), int(game.call("market_stock", game.docked_station_id, item_id))], GREEN)
		else:
			_say("卖出失败：没有持有这么多 %s，或本地收购库存已达上限。" % CareerCatalog.commodity_name(item_id), AMBER)
	refresh()


# ---------------------------------------------------------------------------
# Equipment dealer
# ---------------------------------------------------------------------------


func _render_equipment(_sid: String) -> void:
	_section("装备商与整备", "EQUIPMENT DEALER  //  付费维修、补给、一次性升级；靠港不自动补满")
	var repair_row := _row()
	var repair_cost: int = int(game.call("repair_cost"))
	var repair_text := "船体维修  ·  当前 %.0f / %.0f" % [float(game.player.hull), float(game.player.max_hull)]
	if repair_cost <= 0:
		repair_text += "  ·  船体完好"
	else:
		repair_text += "  ·  %s CR" % _format_number(repair_cost)
	var repair_label := _label(repair_text, 15, WHITE, true)
	repair_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	repair_row.add_child(repair_label)
	var repair_btn := _button("维修船体", false, 130.0, 36.0, 15)
	repair_btn.disabled = repair_cost <= 0
	repair_btn.pressed.connect(_on_repair)
	repair_row.add_child(repair_btn)
	_content.add_child(repair_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("补给与弹药  //  SUPPLIES", 17, CYAN, true))
	for supply_id: String in CareerCatalog.SUPPLY_ORDER:
		var spec: Dictionary = CareerCatalog.SUPPLIES[supply_id]
		var row := _row()
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_child(_label("%s  ·  %s CR" % [String(spec["name"]), _format_number(int(spec["price"]))], 15, WHITE, true))
		text_box.add_child(_label(String(spec["description"]), 12, MUTED))
		row.add_child(text_box)
		var held_count: int = _supply_held(supply_id)
		row.add_child(_label("%d / %d" % [held_count, int(spec["max"])], 15, GREEN if held_count < int(spec["max"]) else AMBER, false, true))
		var btn := _button("购买", false, 96.0, 34.0, 14)
		btn.pressed.connect(_on_supply.bind(supply_id))
		row.add_child(btn)
		_content.add_child(row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("系统升级  //  REFIT", 17, CYAN, true))
	for upgrade_id: String in CareerCatalog.UPGRADE_ORDER:
		var spec: Dictionary = CareerCatalog.UPGRADES[upgrade_id]
		var owned: bool = bool((game.upgrades as Dictionary).get(upgrade_id, false))
		var row := _row()
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_child(_label("%s  ·  %s CR" % [String(spec["name"]), _format_number(int(spec["price"]))], 15, WHITE if not owned else GREEN, true))
		var desc: String = String(spec["description"])
		var required: String = String(spec.get("requires", ""))
		if not required.is_empty():
			desc += "  ·  需先装 %s" % String(CareerCatalog.UPGRADES[required]["name"])
		text_box.add_child(_label(desc, 12, MUTED))
		row.add_child(text_box)
		var btn := _button("已安装" if owned else "安装", false, 96.0, 34.0, 14)
		btn.disabled = owned
		btn.pressed.connect(_on_upgrade.bind(upgrade_id))
		row.add_child(btn)
		_content.add_child(row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("武器商与硬点  //  WEAPONS & HARDPOINTS", 17, CYAN, true))
	_content.add_child(_label("每艘船硬点上限不同（Kestrel 8 / Peregrine 10 / Aegis 12…）；按 1–4 选火控组，组内每门炮按自身型号耗电、伤害与射速开火。先买炮入库，再装到空槽或替换已装炮；卸下/换船时炮回到库存。", 12, MUTED, false, true))
	for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
		var weapon_key: String = String(weapon_id)
		var weapon_tier: int = int((game.weapon_tiers as Dictionary).get(weapon_key, 1))
		var weapon_spec: Dictionary = CombatCatalog.weapon_spec(weapon_id, weapon_tier)
		var weapon_row := _row()
		var weapon_text := VBoxContainer.new()
		weapon_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		weapon_text.add_child(_label("%s %s  ·  %s CR  ·  库存 %d" % [
			CombatCatalog.weapon_display(weapon_id), CombatCatalog.weapon_grade_label(weapon_tier), _format_number(CombatCatalog.weapon_price(weapon_id)),
			int((game.weapon_inventory as Dictionary).get(weapon_key, 0)),
		], 15, WHITE, true))
		weapon_text.add_child(_label("船体 %.0f / 护盾 %.0f · 耗电 %.1f · 射速 %.2f/s · 射程 %.0fm" % [
			float(weapon_spec["hull_damage"]), float(weapon_spec["shield_damage"]), float(weapon_spec["power"]),
			float(weapon_spec["refire"]), float(weapon_spec["range"]),
		], 12, MUTED))
		weapon_row.add_child(weapon_text)
		var buy_button := _button("购买", false, 96.0, 34.0, 14)
		buy_button.pressed.connect(_on_buy_weapon.bind(weapon_key))
		weapon_row.add_child(buy_button)
		var sell_button := _button("卖回 1门", false, 108.0, 34.0, 14)
		sell_button.disabled = int((game.weapon_inventory as Dictionary).get(weapon_key, 0)) <= 0
		sell_button.pressed.connect(_on_sell_weapon.bind(weapon_key))
		weapon_row.add_child(sell_button)
		_content.add_child(weapon_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("武器调校  //  WEAPON MK GRADES I–X", 17, CYAN, true))
	_content.add_child(_label("同型号所有已安装硬点与炮塔同步升级。Mk I为旧基线；每升一档：船体/护盾伤害+25%基准、耗电+8%、射速+2%、弹速+2%、射程+3%。库存武器可按购买价60%卖回；强化不退费。", 12, MUTED, false, true))
	for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
		var weapon_key: String = String(weapon_id)
		var current_tier: int = int((game.weapon_tiers as Dictionary).get(weapon_key, 1))
		var tier_spec: Dictionary = CombatCatalog.weapon_spec(weapon_id, current_tier)
		var next_cost: int = CombatCatalog.weapon_upgrade_cost(weapon_id, current_tier)
		var grade_row := _row()
		var grade_text := VBoxContainer.new()
		grade_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var next_label: String = "已满级 Mk X" if next_cost < 0 else "强化费用 %s CR" % _format_number(next_cost)
		grade_text.add_child(_label("%s %s  ·  %s" % [CombatCatalog.weapon_display(weapon_id), CombatCatalog.weapon_grade_label(current_tier), next_label], 15, WHITE if next_cost >= 0 else GREEN, true))
		grade_text.add_child(_label("船体 %.1f / 护盾 %.1f · 耗电 %.2f · 射速 %.2f/s · 射程 %.0fm" % [
			float(tier_spec["hull_damage"]), float(tier_spec["shield_damage"]), float(tier_spec["power"]), float(tier_spec["refire"]), float(tier_spec["range"]),
		], 12, MUTED))
		grade_row.add_child(grade_text)
		var upgrade_button := _button("强化", false, 96.0, 34.0, 14)
		upgrade_button.disabled = next_cost < 0
		upgrade_button.pressed.connect(_on_upgrade_weapon.bind(weapon_key))
		grade_row.add_child(upgrade_button)
		_content.add_child(grade_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	var group_row := _row()
	var group_label := _label("安装目标火控组  [%d]  ·  当前 %s" % [_weapon_group + 1, CombatCatalog.weapon_display(StringName(game.player.group_weapon(_weapon_group)))], 14, CYAN, true)
	group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_row.add_child(group_label)
	for group_index: int in 4:
		var group_button := _button("组 %d" % (group_index + 1), _weapon_group == group_index, 68.0, 32.0, 14)
		group_button.pressed.connect(_on_select_weapon_group.bind(group_index))
		group_row.add_child(group_button)
	_content.add_child(group_row)
	for hardpoint_index: int in (game.weapon_loadout as Array).size():
		var hardpoint: Dictionary = (game.weapon_loadout as Array)[hardpoint_index]
		var installed_weapon: String = String(hardpoint.get("weapon", ""))
		var hardpoint_row := _row()
		var hardpoint_text := VBoxContainer.new()
		hardpoint_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not installed_weapon.is_empty():
			var installed_tier: int = int((game.weapon_tiers as Dictionary).get(installed_weapon, 1))
			var installed_spec: Dictionary = CombatCatalog.weapon_spec(StringName(installed_weapon), installed_tier)
			hardpoint_text.add_child(_label("硬点 %02d  ·  组 %d  ·  %s %s" % [
				hardpoint_index + 1, int(hardpoint.get("group", 0)) + 1, CombatCatalog.weapon_display(StringName(installed_weapon)), CombatCatalog.weapon_grade_label(installed_tier),
			], 15, WHITE, true))
			hardpoint_text.add_child(_label("船体 %.0f / 护盾 %.0f · 耗电 %.1f · 射速 %.2f/s" % [
				float(installed_spec["hull_damage"]), float(installed_spec["shield_damage"]), float(installed_spec["power"]), float(installed_spec["refire"]),
			], 12, MUTED))
			hardpoint_row.add_child(hardpoint_text)
			var cycle_button := _button("换组", false, 74.0, 32.0, 13)
			cycle_button.pressed.connect(_on_cycle_hardpoint_group.bind(hardpoint_index))
			hardpoint_row.add_child(cycle_button)
			var remove_button := _button("卸下", false, 74.0, 32.0, 13)
			remove_button.pressed.connect(_on_remove_weapon.bind(hardpoint_index))
			hardpoint_row.add_child(remove_button)
		else:
			hardpoint_text.add_child(_label("硬点 %02d  ·  空槽" % (hardpoint_index + 1), 15, AMBER, true))
			hardpoint_text.add_child(_label("从库存安装到组 %d（先在上方购买；无库存的型号按钮禁用）" % (_weapon_group + 1), 12, MUTED))
			hardpoint_row.add_child(hardpoint_text)
			for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
				var weapon_key: String = String(weapon_id)
				var owned_count: int = int((game.weapon_inventory as Dictionary).get(weapon_key, 0))
				var install_button := _button(String(CombatCatalog.WEAPONS[weapon_id]["display_name"]).replace("炮", ""), false, 64.0, 32.0, 13)
				install_button.disabled = owned_count <= 0
				install_button.pressed.connect(_on_install_weapon.bind(hardpoint_index, weapon_key))
				hardpoint_row.add_child(install_button)
		_content.add_child(hardpoint_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("炮塔位  //  TURRET SOCKETS", 17, CYAN, true))
	_content.add_child(_label("炮塔使用同一武器库存；装上后独立转向并自动锁定/提前量开火。射程为同型号×1.1、消耗主电容、不用鼠标瞄准；巡航、死亡或无目标时不射。Kestrel 1个炮塔位，重舰2–4个。", 12, MUTED, false, true))
	for turret_index: int in (game.turret_loadout as Array).size():
		var turret_weapon_id: String = String((game.turret_loadout as Array)[turret_index])
		var turret_row := _row()
		var turret_text := VBoxContainer.new()
		turret_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not turret_weapon_id.is_empty():
			var turret_tier: int = int((game.weapon_tiers as Dictionary).get(turret_weapon_id, 1))
			var turret_spec: Dictionary = CombatCatalog.weapon_spec(StringName(turret_weapon_id), turret_tier)
			turret_text.add_child(_label("炮塔位 %02d  ·  %s %s  ·  自动锁敌" % [
				turret_index + 1, CombatCatalog.weapon_display(StringName(turret_weapon_id)), CombatCatalog.weapon_grade_label(turret_tier),
			], 15, Color("#ffcf6a"), true))
			turret_text.add_child(_label("转塔独立旋转 · 自动提前量 · 射程 %.0fm（×1.1） · 耗电 %.1f · 射速 %.2f/s" % [
				float(turret_spec["range"]) * 1.1, float(turret_spec["power"]), float(turret_spec["refire"]),
			], 12, MUTED))
			turret_row.add_child(turret_text)
			var remove_turret_button := _button("卸下炮塔", false, 96.0, 32.0, 13)
			remove_turret_button.pressed.connect(_on_remove_turret.bind(turret_index))
			turret_row.add_child(remove_turret_button)
		else:
			turret_text.add_child(_label("炮塔位 %02d  ·  空槽" % (turret_index + 1), 15, AMBER, true))
			turret_text.add_child(_label("从武器库存装入门型炮；自动火力共享主电容，无需分到1–4组。", 12, MUTED))
			turret_row.add_child(turret_text)
			for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
				var weapon_key: String = String(weapon_id)
				var owned_count: int = int((game.weapon_inventory as Dictionary).get(weapon_key, 0))
				var install_turret_button := _button(String(CombatCatalog.WEAPONS[weapon_id]["display_name"]).replace("炮", ""), false, 64.0, 32.0, 13)
				install_turret_button.disabled = owned_count <= 0
				install_turret_button.pressed.connect(_on_install_turret.bind(turret_index, weapon_key))
				turret_row.add_child(install_turret_button)
		_content.add_child(turret_row)
	_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("导弹挂架  //  MISSILE PYLONS", 17, CYAN, true))
	var mounted_missiles: Array = game.missile_loadout
	_content.add_child(_label("本船 %d 个导弹挂架（2–3）：按 [5]…[%d] 选挂架，Q发射；只可使用已安装型号，弹药由装备商补给按型号共享。2挂架船可用“切换型号”换成另一个未装导弹；3挂架船默认装齐三种。" % [
		mounted_missiles.size(), 4 + mounted_missiles.size(),
	], 12, MUTED, false, true))
	for missile_index: int in mounted_missiles.size():
		var mounted_id: String = String(mounted_missiles[missile_index])
		var mounted_spec: Dictionary = CombatCatalog.MISSILES.get(StringName(mounted_id), {})
		var missile_row := _row()
		var missile_text := VBoxContainer.new()
		missile_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		missile_text.add_child(_label("挂架 %02d  ·  按键 [%d]  ·  %s  ·  弹药 %d/%d" % [
			missile_index + 1, missile_index + 5, CombatCatalog.missile_display(StringName(mounted_id)),
			int((game.missile_stock as Dictionary).get(StringName(mounted_id), 0)), int(mounted_spec.get("stock", 0)),
		], 15, WHITE, true))
		missile_text.add_child(_label("船体 %.0f / 护盾 %.0f · 追踪 %.2f · 最高速 %.0f · %s" % [
			float(mounted_spec.get("hull_damage", 0.0)), float(mounted_spec.get("shield_damage", 0.0)),
			float(mounted_spec.get("turn_rate", 0.0)), float(mounted_spec.get("speed_max", 0.0)), String(mounted_spec.get("note", "")),
		], 12, MUTED))
		missile_row.add_child(missile_text)
		var cycle_missile_button := _button("切换型号", false, 108.0, 34.0, 14)
		cycle_missile_button.disabled = mounted_missiles.size() >= CombatCatalog.MISSILE_ORDER.size()
		cycle_missile_button.pressed.connect(_on_cycle_missile_slot.bind(missile_index))
		missile_row.add_child(cycle_missile_button)
		_content.add_child(missile_row)


func _on_select_weapon_group(group_index: int) -> void:
	_weapon_group = clampi(group_index, 0, 3)
	refresh()


func _on_buy_weapon(weapon_id: String) -> void:
	if bool(game.call("base_buy_weapon", weapon_id)):
		_say("已购入 %s；库存 %d。" % [
			CombatCatalog.weapon_display(StringName(weapon_id)), int((game.weapon_inventory as Dictionary).get(weapon_id, 0)),
		], GREEN)
	else:
		_say("购买失败：信用点不足、型号未知或不在基地。", AMBER)
	refresh()


func _on_sell_weapon(weapon_id: String) -> void:
	if bool(game.call("base_sell_weapon", weapon_id)):
		_say("已卖回 1门 %s，回收 %d CR；库存 %d。" % [
			CombatCatalog.weapon_display(StringName(weapon_id)), CombatCatalog.weapon_sell_price(StringName(weapon_id)),
			int((game.weapon_inventory as Dictionary).get(weapon_id, 0)),
		], GREEN)
	else:
		_say("卖回失败：库存没有该武器或不在基地。", AMBER)
	refresh()


func _on_upgrade_weapon(weapon_id: String) -> void:
	if bool(game.call("base_upgrade_weapon", weapon_id)):
		var tier: int = int((game.weapon_tiers as Dictionary).get(weapon_id, 1))
		_say("%s 已强化到 %s；同型号硬点和炮塔同步生效。" % [
			CombatCatalog.weapon_display(StringName(weapon_id)), CombatCatalog.weapon_grade_label(tier),
		], GREEN)
	else:
		_say("强化失败：已达 Mk X、信用点不足、型号未知或不在基地。", AMBER)
	refresh()


func _on_install_weapon(hardpoint_index: int, weapon_id: String) -> void:
	if bool(game.call("base_install_weapon", hardpoint_index, weapon_id, _weapon_group)):
		_say("硬点 %02d 已安装 %s（火控组 %d）。" % [
			hardpoint_index + 1, CombatCatalog.weapon_display(StringName(weapon_id)), _weapon_group + 1,
		], GREEN)
	else:
		_say("安装失败：该硬点无效、库存没有这门炮或不在基地。", AMBER)
	refresh()


func _on_remove_weapon(hardpoint_index: int) -> void:
	if bool(game.call("base_remove_weapon", hardpoint_index)):
		_say("已卸下硬点 %02d 的武器，返回库存。" % (hardpoint_index + 1), GREEN)
	else:
		_say("卸下失败：硬点为空或不在基地。", AMBER)
	refresh()


func _on_cycle_hardpoint_group(hardpoint_index: int) -> void:
	if bool(game.call("base_cycle_hardpoint_group", hardpoint_index)):
		var slot: Dictionary = (game.weapon_loadout as Array)[hardpoint_index]
		_say("硬点 %02d 已换到火控组 %d。" % [hardpoint_index + 1, int(slot.get("group", 0)) + 1], GREEN)
	else:
		_say("换组失败：硬点为空或不在基地。", AMBER)
	refresh()


func _on_install_turret(socket_index: int, weapon_id: String) -> void:
	if bool(game.call("base_install_turret", socket_index, weapon_id)):
		_say("炮塔位 %02d 已安装 %s，自动跟踪已启用。" % [
			socket_index + 1, CombatCatalog.weapon_display(StringName(weapon_id)),
		], GREEN)
	else:
		_say("炮塔安装失败：空槽无效、库存没有这门炮或不在基地。", AMBER)
	refresh()


func _on_remove_turret(socket_index: int) -> void:
	if bool(game.call("base_remove_turret", socket_index)):
		_say("炮塔位 %02d 已卸下，炮回到武器库存。" % (socket_index + 1), GREEN)
	else:
		_say("炮塔卸下失败：该位为空或不在基地。", AMBER)
	refresh()


func _on_endgame_tier(delta: int) -> void:
	if bool(game.call("endgame_adjust_tier", delta)):
		_say("终局行动档位已切到 T%d。" % int(game.endgame_tier), GREEN)
	else:
		_say("不能调整档位：已到当前可挑战的边界，或尚未解锁终局行动。", AMBER)
	refresh()


func _on_accept_endgame() -> void:
	var status: Dictionary = game.call("get_endgame_status")
	if not bool(status.get("available_here", false)) or not bool(game.call("accept_mission", status.get("mission", {}))):
		_say("无法开始终局行动：需完成主线、在天顶塔城且当前没有其他合同。", AMBER)
		refresh()


func _on_clear_wanted() -> void:
	if bool(game.call("base_clear_wanted")):
		_say("已缴纳罚金并撤销本地通缉；签发方声望 +0.03。", GREEN)
	else:
		_say("无法撤销通缉：本地没有通缉、信用点不足或不在基地。", AMBER)
	refresh()


func _on_cycle_missile_slot(slot_index: int) -> void:
	if bool(game.call("base_cycle_missile_slot", slot_index)):
		var mounted_id: String = String((game.missile_loadout as Array)[slot_index])
		_say("导弹挂架 %02d 已切换到 %s；飞行中按 [%d] 选择。" % [
			slot_index + 1, CombatCatalog.missile_display(StringName(mounted_id)), slot_index + 5,
		], GREEN)
	else:
		_say("无法切换导弹挂架：此船挂架已装齐三种、槽位无效或不在基地。", AMBER)
	refresh()


func _supply_held(supply_id: String) -> int:
	var spec: Dictionary = CareerCatalog.SUPPLIES[supply_id]
	if String(spec["kind"]) == "consumable":
		return int(game.player.shield_batteries if supply_id == "shield_battery" else game.player.nanobots)
	if String(spec["kind"]) == "countermeasure":
		return int(game.countermeasures)
	return int((game.missile_stock as Dictionary).get(StringName(supply_id), 0))


func _on_repair() -> void:
	if bool(game.call("base_repair_hull")):
		_say("船体已修复。", GREEN)
	else:
		_say("无需维修，或信用点不足。", AMBER)
	refresh()


func _on_supply(supply_id: String) -> void:
	if bool(game.call("base_buy_supply", supply_id)):
		_say("已购买 %s。" % String(CareerCatalog.SUPPLIES[supply_id]["name"]), GREEN)
	else:
		_say("购买失败：已达上限，或信用点不足。", AMBER)
	refresh()


func _on_upgrade(upgrade_id: String) -> void:
	if bool(game.call("base_buy_upgrade", upgrade_id)):
		_say("已安装 %s，容量已按新配置回满。" % String(CareerCatalog.UPGRADES[upgrade_id]["name"]), GREEN)
	else:
		_say("安装失败：已安装、缺少前置、信用点不足或不在基地。", AMBER)
	refresh()


# ---------------------------------------------------------------------------
# Ship dealer
# ---------------------------------------------------------------------------


func _render_ships(_sid: String) -> void:
	_section("船商", "SHIP DEALER  //  %d 艘座驾：轻型/重型战机、货船、旗舰；旧船折价换购，容量与操控倍率真实生效" % CareerCatalog.SHIP_ORDER.size())
	for ship_key: String in CareerCatalog.SHIP_ORDER:
		var spec: Dictionary = CareerCatalog.SHIPS[ship_key]
		var is_current: bool = ship_key == String(game.ship_id)
		var row := _row()
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_child(_label("%s  ·  %s / %s%s" % [String(spec["name"]), String(spec.get("class", "")), String(spec["role"]), "   [当前座驾]" if is_current else ""], 17, GREEN if is_current else WHITE, true))
		text_box.add_child(_label("船体 %.0f  ·  引力盾 %.0f  ·  电容 %.0f  ·  盾回充 +%.1f/s  ·  电回充 +%.1f/s  ·  货舱 %d" % [float(spec["hull"]), float(spec["shield"]), float(spec["power"]), float(spec["shield_regen"]), float(spec["power_regen"]), int(spec["cargo"])], 13, Color("#c6d8e6"), false, true))
		text_box.add_child(_label("%s  ·  %s  ·  航速 ×%.2f  ·  转向 ×%.2f" % [String(spec.get("manufacturer", "")), CareerCatalog.ship_family_label(CareerCatalog.ship_family(ship_key)), float(spec.get("speed_scale", 1.0)), float(spec.get("turn_scale", 1.0))], 12, Color("#91aabd"), false, true))
		if is_current:
			text_box.add_child(_label("旧船折价 %s CR  ·  当前已驾驶" % _format_number(int(spec["trade_in"])), 12, MUTED, false, true))
		else:
			var net_cost: int = int(spec["price"]) - int(CareerCatalog.ship(String(game.ship_id))["trade_in"])
			var net_text: String = "换购价 %s CR" % _format_number(net_cost) if net_cost >= 0 else "旧船折价超出，返还 %s CR" % _format_number(-net_cost)
			text_box.add_child(_label("新船 %s CR  −  旧船折价 %s CR  =  %s" % [_format_number(int(spec["price"])), _format_number(int(CareerCatalog.ship(String(game.ship_id))["trade_in"])), net_text], 12, MUTED, false, true))
		row.add_child(text_box)
		var btn := _button("当前座驾" if is_current else "换购", true if not is_current else false, 132.0, 38.0, 15)
		btn.disabled = is_current
		btn.pressed.connect(_on_buy_ship.bind(ship_key))
		row.add_child(btn)
		_content.add_child(row)
		_content.add_child(_rule(Color(0.35, 0.7, 0.86, 0.15)))
	_content.add_child(_label("说明：Kestrel基准飞控与镜头不变；21艘分4种舰体架构（截击/突击/货船/旗舰）各有不同结构几何、色板/比例、4–12硬点与1–4炮塔位；不是21套完全独立模型。", 13, MUTED, false, true))


func _on_buy_ship(ship_key: String) -> void:
	if bool(game.call("base_buy_ship", ship_key)):
		_say("已换装 %s，船体/护盾/电容已满。" % CareerCatalog.ship_name(ship_key), GREEN)
	else:
		_say("换购失败：这正是当前座驾，或信用点不足。", AMBER)
	refresh()


# ---------------------------------------------------------------------------
# Launch pad summary
# ---------------------------------------------------------------------------


func _render_launch(sid: String) -> void:
	_section("发射坪", "LAUNCH PAD  //  %s" % CareerCatalog.station_title(sid))
	_content.add_child(_label("座驾：%s" % CareerCatalog.ship_name(String(game.ship_id)), 18, WHITE, true))
	_content.add_child(_label("船体 %.0f / %.0f  ·  护盾 %.0f / %.0f  ·  武器电容 %.0f / %.0f" % [float(game.player.hull), float(game.player.max_hull), float(game.player.shield), float(game.player.max_shield), float(game.player.weapon_energy), float(game.player.max_weapon_energy)], 15, Color("#cbdae7"), false, true))
	_content.add_child(_label("护盾电池 ×%d  ·  纳米机器人 ×%d  ·  反制 ×%d" % [int(game.player.shield_batteries), int(game.player.nanobots), int(game.countermeasures)], 15, MUTED))
	if (game.active_mission as Dictionary).is_empty():
		_content.add_child(_label("当前没有合同：离港进入自由航行。在另一基地的酒吧或本基地酒吧接取合同后再出击。", 15, Color("#cbdae7")))
	else:
		_content.add_child(_label("当前合同：%s\n%s" % [String((game.active_mission as Dictionary).get("title", "")), String(game.call("get_mission_objective_text"))], 15, AMBER))
	_content.add_child(_label("离港会从碎石带入口起飞，初始油门为 0；若持有未完成合同，离港后该合同从进度 0 重开。", 13, MUTED))
	var big_leave := _button("离港 / 启动引擎", true, 300.0, 48.0, 18)
	big_leave.pressed.connect(func() -> void: game.call("leave_base"))
	_content.add_child(big_leave)
