class_name GameHUD
extends CanvasLayer
## Menus, modals and button focus live here. The vector readouts are painted
## by HudView below them.

signal start_requested
signal new_career_requested
signal resume_requested
signal restart_requested
signal title_requested
signal quit_requested

var game: Node
var view: HudView

var _title_box: VBoxContainer
var _title_start_button: Button
var _pause_overlay: CenterContainer
var _result_overlay: CenterContainer
var _help_overlay: CenterContainer
var _result_title: Label
var _result_kicker: Label
var _result_subtitle: Label
var _result_stats: Label
var _result_note: Label
var _result_retry: Button
var _last_state: String = ""
var _last_help: bool = false
var _help_context: String = "title"

const AMBER := Color("#ffb454")
const CYAN := Color("#73e9ff")
const WHITE := Color("#edf7ff")
const MUTED := Color("#91aabd")
const INK := Color("#07111d")
const RED := Color("#ff5b4c")


func _ready() -> void:
	layer = 10
	view = HudView.new()
	view.name = "TacticalReadouts"
	view.game = game
	add_child(view)
	_build_title_controls()
	_build_pause_panel()
	_build_result_panel()
	_build_help_panel()
	_refresh_visibility()


func _process(_delta: float) -> void:
	if game == null:
		return
	_refresh_visibility()


func _style(bg: Color, border: Color, border_width: int = 1, accent_left: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 11.0
	style.content_margin_bottom = 11.0
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	if accent_left.a > 0.0:
		style.border_width_left = 4
		style.border_color = border
		style.bg_color = bg
	return style


func _panel_style(danger: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.027, 0.052, 0.96)
	style.border_color = Color(RED if danger else AMBER, 0.66)
	style.set_border_width_all(1)
	style.border_width_top = 3
	style.content_margin_left = 34.0
	style.content_margin_right = 34.0
	style.content_margin_top = 26.0
	style.content_margin_bottom = 28.0
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	return style


func _button(text: String, primary: bool = false, min_width: float = 380.0, height: float = 50.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, height)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", view.font_bold)
	button.add_theme_font_size_override("font_size", 18)
	if primary:
		button.add_theme_stylebox_override("normal", _style(Color("#ffb454"), Color("#ffd58a"), 1))
		button.add_theme_stylebox_override("hover", _style(Color("#ffd080"), Color("#fff2cf"), 1))
		button.add_theme_stylebox_override("pressed", _style(Color("#dc8c35"), Color("#ffe3a8"), 1))
		button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color("#ffffff"), 2))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", INK)
		button.add_theme_color_override("font_pressed_color", INK)
		button.add_theme_color_override("font_focus_color", INK)
	else:
		button.add_theme_stylebox_override("normal", _style(Color(0.035, 0.078, 0.118, 0.86), Color(0.35, 0.7, 0.86, 0.36), 1))
		button.add_theme_stylebox_override("hover", _style(Color(0.055, 0.14, 0.21, 0.96), AMBER, 1))
		button.add_theme_stylebox_override("pressed", _style(Color(0.035, 0.09, 0.14, 0.96), AMBER, 1))
		button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color("#d9f7ff"), 2))
		button.add_theme_color_override("font_color", Color("#d6e9f7"))
		button.add_theme_color_override("font_hover_color", WHITE)
		button.add_theme_color_override("font_pressed_color", AMBER)
		button.add_theme_color_override("font_focus_color", WHITE)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_entered.connect(func() -> void:
		if game != null and game.audio != null:
			game.audio.play("ui", 1.25, -12.0)
	)
	button.pressed.connect(func() -> void:
		if game != null and game.audio != null:
			game.audio.play("ui", 0.9, -6.0)
	)
	return button


func _label(text: String, size: int, color: Color, bold: bool = false, mono: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", view.font_mono if mono else (view.font_bold if bold else view.font_ui))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _rule(color: Color, height: float = 1.0) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(0.0, height)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule


func _build_title_controls() -> void:
	_title_box = VBoxContainer.new()
	_title_box.name = "TitleControls"
	_title_box.position = Vector2(94.0, 574.0)
	_title_box.size = Vector2(392.0, 236.0)
	_title_box.add_theme_constant_override("separation", 10)
	add_child(_title_box)
	_title_start_button = _button("启动引擎   [ ENTER ]", true, 392.0, 54.0)
	_title_start_button.pressed.connect(func() -> void: start_requested.emit())
	_title_box.add_child(_title_start_button)
	var new_button := _button("新建航程   [ N ]", false, 392.0, 44.0)
	new_button.pressed.connect(func() -> void: new_career_requested.emit())
	_title_box.add_child(new_button)
	var help_button := _button("操控简报   [ H ]", false, 392.0, 46.0)
	help_button.pressed.connect(func() -> void: _show_help("title"))
	_title_box.add_child(help_button)
	var quit_button := _button("退出星域   [ ESC ]", false, 392.0, 46.0)
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	_title_box.add_child(quit_button)


func _make_center_overlay(node_name: String) -> CenterContainer:
	var center := CenterContainer.new()
	center.name = node_name
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return center


func _build_pause_panel() -> void:
	_pause_overlay = _make_center_overlay("PauseOverlay")
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	_pause_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_label("F L I G H T   S U S P E N D E D", 12, CYAN, false, true))
	box.add_child(_label("航程暂停", 36, WHITE, true))
	var subtitle := _label("引擎保持怠速。你的合同进度已保存在当前航程中。", 15, MUTED)
	subtitle.custom_minimum_size = Vector2(0.0, 34.0)
	box.add_child(subtitle)
	box.add_child(_rule(Color(0.35, 0.7, 0.86, 0.25), 1.0))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 4.0)
	box.add_child(spacer)
	var resume_button := _button("继续飞行   [ ESC ]", true, 512.0, 48.0)
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	box.add_child(resume_button)
	var help_button := _button("查看操控简报   [ H ]", false, 512.0, 44.0)
	help_button.pressed.connect(func() -> void: _show_help("pause"))
	box.add_child(help_button)
	var retry_button := _button("重新开始当前合同", false, 512.0, 44.0)
	retry_button.pressed.connect(func() -> void: restart_requested.emit())
	box.add_child(retry_button)
	var title_button := _button("返回标题界面", false, 512.0, 44.0)
	title_button.pressed.connect(func() -> void: title_requested.emit())
	box.add_child(title_button)


func _build_result_panel() -> void:
	_result_overlay = _make_center_overlay("ResultOverlay")
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	_result_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_result_kicker = _label("", 13, CYAN, false, true)
	box.add_child(_result_kicker)
	_result_title = _label("", 48, AMBER, true)
	box.add_child(_result_title)
	_result_subtitle = _label("", 17, Color("#cbdae7"))
	_result_subtitle.custom_minimum_size = Vector2(0.0, 34.0)
	box.add_child(_result_subtitle)
	box.add_child(_rule(Color(0.35, 0.7, 0.86, 0.25)))
	var stats_label := _label("", 12, MUTED, false, true)
	box.add_child(stats_label)
	_result_stats = _label("", 20, WHITE, true, true)
	_result_stats.custom_minimum_size = Vector2(0.0, 68.0)
	box.add_child(_result_stats)
	_result_note = _label("", 14, MUTED)
	_result_note.custom_minimum_size = Vector2(0.0, 36.0)
	box.add_child(_result_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_result_retry = _button("再次出击   [ R ]", true, 310.0, 50.0)
	_result_retry.pressed.connect(func() -> void: restart_requested.emit())
	row.add_child(_result_retry)
	var title_button := _button("返回标题界面", false, 310.0, 50.0)
	title_button.pressed.connect(func() -> void: title_requested.emit())
	row.add_child(title_button)


func _build_help_panel() -> void:
	_help_overlay = _make_center_overlay("HelpOverlay")
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(800.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	_help_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	box.add_child(_label("K E S T R E L - I X   /   F L I G H T   M A N U A L", 12, CYAN, false, true))
	box.add_child(_label("操控简报", 36, WHITE, true))
	box.add_child(_label("鼠标既是指路也是炮口汇聚点：飞控追光标，子弹也射向光标所在的世界点。", 17, Color("#d6e5ef")))
	box.add_child(_rule(Color(0.35, 0.7, 0.86, 0.25)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var rows: Array = [
		["鼠标移动", "机头追向光标；同时决定压坡度"],
		["W / S", "加油门 / 收油门（滚轮微调）"],
		["A / D", "左右横移喷口"],
		["鼠标右键", "主炮开火（空格为辅助开火键）"],
		["1 / 2 / 3 / 4", "切换炮组：光子 / 脉冲 / 粒子 / 快子"],
		["5 / 6 / 7", "切换导弹：标枪 / 抹除者 EMP / 潜行者"],
		["Shift", "加力冲刺，消耗蓝色加力槽"],
		["X", "巡航引擎：约4倍极速、武器离线；受击/靠港自动解除"],
		["Q", "发射当前导弹（各自独立库存）"],
		["C", "投放反制，使来袭导弹丢失制导"],
		["F / G", "护盾电池 / 纳米机器人（数量有限）"],
		["B", "牵引 220m 内掉落的商品 / 合同黑匣"],
		["T", "切换当前星域内的导航基地 / 取消跨星域航线"],
		["M", "打开星图：跨星域航线规划 / 当前星域基地导航"],
		["Tab", "切换最近的掠夺者目标"],
		["E", "基地 92m 内靠港 / 跳跃门 140m 内跃迁"],
		["H", "打开或关闭本简报"],
		["Esc", "暂停 / 返回标题界面"],
	]
	for row: Array in rows:
		var key_label := _label(row[0], 16, AMBER, true, true)
		key_label.custom_minimum_size = Vector2(112.0, 0.0)
		key_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(key_label)
		var description := _label(row[1], 16, Color("#d8e8f3"))
		description.custom_minimum_size = Vector2(580.0, 0.0)
		grid.add_child(description)
	box.add_child(_rule(Color(0.35, 0.7, 0.86, 0.18)))
	var tip := _label("光标就是炮口汇聚点：压到琥珀色提前量标记（变绿）再按右键；PULSE 只破盾，破盾后换高船体伤害的炮。靠港后：酒吧接合同、商品商买卖、装备商维修补给、船商换船。", 15, MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(736.0, 0.0)
	box.add_child(tip)
	var close_button := _button("明白，返回   [ H ]", true, 736.0, 48.0)
	close_button.pressed.connect(func() -> void: _hide_help())
	box.add_child(close_button)


func _show_help(context: String) -> void:
	_help_context = context
	game.help_open = true
	game.call("_on_help_opened", context)
	_refresh_visibility()


func _hide_help() -> void:
	if not game.help_open:
		return
	game.help_open = false
	game.call("_on_help_closed", _help_context)
	_refresh_visibility()


func close_help() -> void:
	_hide_help()


func _refresh_visibility() -> void:
	if game == null or view == null:
		return
	var state: String = game.state
	var help_open: bool = game.help_open
	if state == "title" and _title_start_button != null:
		_title_start_button.text = "继续航程   [ ENTER ]" if bool(game.call("has_save")) else "启动引擎   [ ENTER ]"
	_title_box.visible = state == "title" and not help_open
	_pause_overlay.visible = state == "paused" and not help_open
	_result_overlay.visible = (state == "victory" or state == "dead") and not help_open
	_help_overlay.visible = help_open
	if state == _last_state and help_open == _last_help:
		return
	_last_state = state
	_last_help = help_open
	view.queue_redraw()
	if state == "victory" or state == "dead":
		_fill_result(state == "victory")


func _fill_result(victory: bool) -> void:
	var stats: Dictionary = game.call("get_result_stats")
	if victory:
		_result_kicker.text = "C A R E E R   //   C O N T R A C T   C L O S E D"
		_result_title.text = String(stats.get("mission_title", "合同完成")).to_upper()
		_result_title.add_theme_color_override("font_color", Color("#ffd485"))
		_result_subtitle.text = "签发基地已接收飞行日志，合同结清。奖励 %s CR；货舱保留，靠港后进入基地服务。" % _format_number(int(stats.get("mission_reward", 0)))
		_result_note.text = "提示：进入基地后可在酒吧接新合同、商品商跑价差、装备商维修和买补给、船商换船。已装升级与信用点随生涯自动保存。"
		var completed: Dictionary = game.get("last_mission_result")
		if bool(completed.get("campaign_complete", false)):
			_result_note.text = "主线《失重回声》三幕全部完成：失真的遥测、灰烬回执与远星门都已归档。船、升级、信用点与货舱保留；之后仍可自由接合同。"
		if bool(completed.get("endgame_clear", false)):
			_result_note.text = "终局行动「回声断层」T%d 已结算：累计通关 %d 次，最高 T%d；%s。奖励已入账，船、升级与信用点保留。" % [
				int(completed.get("endgame_cleared_tier", 1)), int(game.get("endgame_clears")), int(game.get("endgame_best_tier")),
				"新一档 T%d 已解锁，可在天顶塔城酒吧调整难度" % int(game.get("endgame_tier")) if bool(completed.get("endgame_first_clear", false)) else "可在天顶塔城酒吧重选档位再战",
			]
		_result_retry.text = "进入基地   [ R ]"
	elif not bool((game.get("player") as PlayerShip).alive):
		_result_kicker.text = "C A R E E R   //   T E L E M E T R Y   L O S T"
		_result_title.text = "信号丢失"
		_result_title.add_theme_color_override("font_color", RED)
		_result_subtitle.text = "%s 的信标在碎石带内熄灭。船体、已装升级与信用点保留；货舱丢失，当前合同失败。" % String(CareerCatalog.ship_name(String(game.ship_id)))
		_result_note.text = "你将在最近停靠的基地重新整备；船体与护盾会恢复，但消耗品/导弹不会免费补满。提示：先看盾型用 1–4 换炮，脉冲破盾。"
		_result_retry.text = "在基地重新整备   [ R ]"
	else:
		var failed: Dictionary = game.get("last_mission_result")
		var reason: String = String(failed.get("failure_reason", "合同条件未满足"))
		_result_kicker.text = "C A R E E R   //   C O N T R A C T   F A I L E D"
		_result_title.text = "合同失败"
		_result_title.add_theme_color_override("font_color", AMBER)
		_result_subtitle.text = "%s。当前合同失效，签发方声望 −0.12；货舱丢失，信用点、船与升级保留。" % reason
		_result_note.text = "船体没有爆炸：你仍活着，返回最近停靠的基地时不会免费维修或补满消耗品。再次出发前可在酒吧/装备商重新整备。"
		_result_retry.text = "返回最近基地   [ R ]"
	var accuracy: float = 0.0
	if int(stats.get("shots_fired", 0)) > 0:
		accuracy = float(stats.get("shots_hit", 0)) / float(stats.get("shots_fired", 1)) * 100.0
	_result_stats.text = "击毁 %d / %d     命中率 %02d%%     航时 %s\n账户余额 %s CR     导弹发射 %d" % [
		int(stats.get("kills", 0)), int(stats.get("kill_goal", 5)), int(roundf(accuracy)),
		_format_time(float(stats.get("mission_time", 0.0))), _format_number(int(stats.get("credits", 0))),
		_stats_missiles_fired(stats)
	]
	_result_note.add_theme_font_override("font", view.font_ui)


func _stats_missiles_fired(stats: Dictionary) -> int:
	return int(stats.get("missiles_fired", 0))


func _format_time(seconds: float) -> String:
	var total: int = maxi(0, int(seconds))
	return "%02d:%02d" % [total / 60, total % 60]


func _format_number(value: int) -> String:
	var raw: String = str(maxi(0, value))
	var output: String = ""
	while raw.length() > 3:
		output = "," + raw.substr(raw.length() - 3) + output
		raw = raw.substr(0, raw.length() - 3)
	return raw + output
