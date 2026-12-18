class_name HudView
extends Control
## Vector-drawn flight HUD. A single Control paints every readout so the HUD
## resolution-independent and has no image assets to go missing on import.

var game: Node
var font_ui: SystemFont
var font_bold: SystemFont
var font_mono: SystemFont
var font_display: SystemFont

const CYAN := Color("#73e9ff")
const CYAN_SOFT := Color("#3a9fb8")
const AMBER := Color("#ffb454")
const AMBER_HOT := Color("#ff7a36")
const GREEN := Color("#8af7c7")
const RED := Color("#ff5b4c")
const WHITE := Color("#edf7ff")
const MUTED := Color("#7f9bb2")
const DEEP := Color("#07111f")
const PANEL := Color(0.018, 0.037, 0.066, 0.8)
const PANEL_LINE := Color(0.35, 0.72, 0.86, 0.25)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font_ui = _system_font(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC"], 450)
	font_bold = _system_font(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC"], 700)
	font_mono = _system_font(["Bahnschrift", "Cascadia Mono", "Consolas", "Microsoft YaHei UI"], 500)
	font_display = _system_font(["Bahnschrift", "Microsoft YaHei UI", "Noto Sans CJK SC"], 700)
	set_process(true)


func _system_font(names: Array[String], weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.allow_system_fallback = true
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font.hinting = TextServer.HINTING_LIGHT
	return font


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var state: String = game.state
	if state == "title":
		_draw_title_backdrop()
		if game.help_open:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.015, 0.03, 0.58))
		return
	if state == "docked" or state == "star_map":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.004, 0.012, 0.026, 0.94))
		return
	if state == "paused" or state == "dead" or state == "victory":
		_draw_hud(false)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.015, 0.03, 0.63))
		return
	_draw_hud()


func _text(
		pos: Vector2,
		text: String,
		font_size: int,
		color: Color,
		font: Font = null,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
		width: float = -1.0,
		outlined: bool = false,
		outline_size: int = 4
) -> void:
	var use_font: Font = font_ui if font == null else font
	if outlined:
		draw_string_outline(use_font, pos, text, alignment, width, font_size, outline_size, Color(0.008, 0.02, 0.045, 0.9))
	draw_string(use_font, pos, text, alignment, width, font_size, color)


func _draw_title_backdrop() -> void:
	var w: float = size.x
	var h: float = size.y
	# A left-to-right ink fade protects the title without covering the ship.
	var left_edge: float = 0.0
	var fade_edge: float = w * 0.66
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(fade_edge, 0), Vector2(fade_edge, h), Vector2(0, h)]),
		PackedColorArray([Color(0.012, 0.025, 0.055, 0.97), Color(0.012, 0.025, 0.055, 0.0), Color(0.012, 0.025, 0.055, 0.0), Color(0.012, 0.025, 0.055, 0.97)])
	)
	# Fine grid rules on the text side give the layout a technical drawing feel.
	for i: int in 9:
		var y: float = 64.0 + float(i) * 100.0
		draw_line(Vector2(48.0, y), Vector2(w * 0.58, y), Color(0.39, 0.7, 0.9, 0.035), 1.0)
	draw_line(Vector2(64, 88), Vector2(64, h - 62), Color(AMBER, 0.48), 2.0)
	draw_line(Vector2(64, 88), Vector2(64 + 100, 88), AMBER, 2.0)
	draw_line(Vector2(64, h - 62), Vector2(64 + 58, h - 62), AMBER, 2.0)

	_text(Vector2(94, 116), "O R B I T A L   F R E I G H T   A U T H O R I T Y", 15, CYAN, font_mono)
	_text(Vector2(94, 144), "FLIGHT PERMIT 07  /  OUTER RIM SECTOR", 13, Color(MUTED, 0.9), font_mono)

	# Title shadow then face.
	var title_pos := Vector2(86, 286)
	_text(title_pos + Vector2(5, 6), "STARFALL", 152, Color(0, 0, 0, 0.5), font_display)
	_text(title_pos, "STARFALL", 152, Color("#f3fbff"), font_display)
	draw_line(Vector2(96, 323), Vector2(788, 323), Color(CYAN, 0.5), 1.5)
	draw_line(Vector2(96, 323), Vector2(250, 323), CYAN, 3.0)
	_text(Vector2(96, 380), "星 陨 航 线", 38, AMBER, font_bold)
	_text(Vector2(98, 410), "FREELANCE FLIGHT PROTOCOL  //  自由飞行协议", 15, Color(CYAN_SOFT, 0.95), font_mono)

	_text(Vector2(96, 478), "驾驶 KESTREL-IX 穿过碎石带，清除掠夺者，", 20, Color("#c8d8e6"), font_ui)
	_text(Vector2(96, 510), "再活着回到开普勒-7 中继站。", 20, Color("#c8d8e6"), font_ui)
	_text(Vector2(96, 560), "鼠标指向哪里，机头就追向哪里；压坡度、加减油门、靠港结算。", 15, Color(MUTED), font_ui)

	# Right-side flight-plan card sits over the far edge, away from the ship.
	var card_rect := Rect2(w - 256, h - 242, 200, 142)
	draw_rect(card_rect, Color(0.015, 0.035, 0.064, 0.66))
	draw_rect(card_rect, Color(CYAN, 0.25), false, 1.0)
	draw_line(card_rect.position + Vector2(0, 28), card_rect.position + Vector2(card_rect.size.x, 28), Color(CYAN, 0.22), 1.0)
	_text(card_rect.position + Vector2(14, 20), "GALACTIC MANIFEST", 11, CYAN, font_mono)
	_text(card_rect.position + Vector2(14, 55), "%02d" % UniverseCatalog.SYSTEM_ORDER.size(), 25, WHITE, font_display)
	_text(card_rect.position + Vector2(55, 55), "星域", 15, MUTED, font_ui)
	_text(card_rect.position + Vector2(14, 87), "%02d" % CareerCatalog.STATION_ORDER.size(), 25, AMBER, font_display)
	_text(card_rect.position + Vector2(55, 87), "基地", 15, MUTED, font_ui)
	_text(card_rect.position + Vector2(14, 119), "%02d" % CareerCatalog.SHIP_ORDER.size(), 25, CYAN, font_display)
	_text(card_rect.position + Vector2(55, 119), "舰船", 15, MUTED, font_ui)

	_text(Vector2(94, h - 38), "GODOT 4.7.2  //  PORTABLE FLIGHT PROTOTYPE  //  BUILD 1.0", 12, Color(CYAN_SOFT, 0.8), font_mono)
	# Crosshair registration marks in the open space between title and card.
	var rcx: float = w - 308.0
	var rcy: float = 88.0
	draw_arc(Vector2(rcx, rcy), 20.0, 0.0, TAU, 32, Color(CYAN, 0.45), 1.2, true)
	draw_line(Vector2(rcx - 33, rcy), Vector2(rcx - 9, rcy), Color(CYAN, 0.5), 1.2)
	draw_line(Vector2(rcx + 9, rcy), Vector2(rcx + 33, rcy), Color(CYAN, 0.5), 1.2)
	draw_line(Vector2(rcx, rcy - 33), Vector2(rcx, rcy - 9), Color(CYAN, 0.5), 1.2)
	draw_line(Vector2(rcx, rcy + 9), Vector2(rcx, rcy + 33), Color(CYAN, 0.5), 1.2)
	_text(Vector2(rcx + 42, rcy + 4), "KEPLER-7  /  INBOUND", 12, Color(CYAN, 0.75), font_mono)


func _draw_hud(show_transit_prompt: bool = true) -> void:
	if game == null or game.player == null:
		return
	var w: float = size.x
	var h: float = size.y
	var player: PlayerShip = game.player
	_draw_damage_vignette(player, w, h)
	_draw_mission_panel(w, h)
	_draw_compass(player, w)
	_draw_credits(w)
	_draw_notices(w)
	_draw_reticles(player, w, h)
	_draw_radar(player, w, h)
	_draw_player_status(player, w, h)
	_draw_throttle(player, w, h)
	_draw_station_marker(player, w, h)
	_draw_gate_markers(player, w, h)
	_draw_patrol_markers(player, w, h)
	if show_transit_prompt:
		_draw_dock_prompt(player, w, h)


func _draw_damage_vignette(player: PlayerShip, w: float, h: float) -> void:
	var low_hull: float = clampf(1.0 - player.hull / 38.0, 0.0, 1.0)
	var hit: float = clampf(float(game.damage_flash), 0.0, 1.0)
	var pulse: float = 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.008)
	var strength: float = clampf(hit * 0.34 + low_hull * 0.24 * pulse, 0.0, 0.52)
	if strength <= 0.002:
		return
	for i: int in 4:
		var inset: float = float(i) * 4.0
		var c: Color = Color(1.0, 0.13, 0.08, strength * (1.0 - float(i) / 4.0) * 0.42)
		draw_rect(Rect2(inset, inset, w - inset * 2.0, 6.0), c)
		draw_rect(Rect2(inset, h - inset - 6.0, w - inset * 2.0, 6.0), c)
		draw_rect(Rect2(inset, inset, 6.0, h - inset * 2.0), c)
		draw_rect(Rect2(w - inset - 6.0, inset, 6.0, h - inset * 2.0), c)
	if player.afterburning and player.alive:
		# A handful of radial streaks sell the speed without hiding the scene.
		var center := Vector2(w * 0.5, h * 0.46)
		for i: int in 26:
			var angle: float = float(i) * 2.399 + floorf(Time.get_ticks_msec() * 0.026 + float(i) * 0.71) * 0.13
			var direction := Vector2(cos(angle), sin(angle) * 0.68)
			var start_r: float = minf(w, h) * (0.46 + 0.08 * sin(float(i) * 4.3))
			var length: float = 36.0 + 44.0 * absf(sin(float(i) * 2.1 + Time.get_ticks_msec() * 0.013))
			draw_line(center + direction * start_r, center + direction * (start_r + length), Color(0.6, 0.87, 1.0, 0.16), 1.5, true)


func _draw_mission_panel(w: float, _h: float) -> void:
	var origin := Vector2(40, 34)
	draw_rect(Rect2(origin, Vector2(416, 116)), PANEL)
	draw_rect(Rect2(origin, Vector2(3, 116)), AMBER)
	draw_line(origin + Vector2(3, 0), origin + Vector2(416, 0), Color(PANEL_LINE, 0.75), 1.0)
	var data: Dictionary = game.call("get_mission_panel_data")
	var kills: int = int(data.get("progress", 0))
	var goal: int = int(data.get("goal", 0))
	var code_line: String = "C A R E E R  //  %s" % String(data.get("type", "FREE FLIGHT"))
	var mission_timer: float = float(data.get("timer", 0.0))
	if mission_timer > 0.0:
		code_line += "  //  T-%02d:%02d" % [int(floorf(mission_timer / 60.0)), int(floorf(fmod(mission_timer, 60.0)))]
	_text(origin + Vector2(18, 23), code_line, 12, CYAN, font_mono)
	_text(origin + Vector2(18, 52), String(data.get("title", "自由航行")), 22, WHITE, font_bold)
	_text(origin + Vector2(18, 79), "掠 夺 者 已 清 除" if goal > 0 else ("合 同 进 行 中" if bool(data.get("has_contract", false)) else "当 前 无 合 同"), 13, MUTED, font_ui)
	# Segmented kill tally.
	var tally_x: float = origin.x + 162.0
	for i: int in goal:
		var filled: bool = i < kills
		var pips_rect := Rect2(tally_x + float(i) * 24.0, origin.y + 68.0, 17.0, 10.0)
		draw_rect(pips_rect, AMBER if filled else Color(0.35, 0.52, 0.65, 0.25))
		if filled:
			draw_line(pips_rect.position + Vector2(3, 5), pips_rect.position + Vector2(7, 9), Color("#1b2530"), 2.0)
			draw_line(pips_rect.position + Vector2(7, 9), pips_rect.position + Vector2(14, 2), Color("#1b2530"), 2.0)
	if goal > 0:
		_text(origin + Vector2(306, 79), "%d / %d" % [kills, goal], 16, AMBER, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 92.0)
	_text(origin + Vector2(18, 103), String(data.get("objective", "")), 14, AMBER if goal > 0 and kills >= goal else Color("#c4d9e8"), font_ui)


func _draw_compass(player: PlayerShip, w: float) -> void:
	var cx: float = w * 0.5
	var top: float = 36.0
	var half_width: float = 280.0
	var visible_degrees: float = 112.0
	var pixels_per_degree: float = half_width * 2.0 / visible_degrees
	var forward: Vector3 = player.get_forward()
	var heading_deg: float = rad_to_deg(atan2(forward.x, -forward.z))
	draw_line(Vector2(cx - half_width, top + 28.0), Vector2(cx + half_width, top + 28.0), Color(CYAN, 0.27), 1.0)
	draw_line(Vector2(cx - half_width, top + 28.0), Vector2(cx - half_width + 40.0, top + 28.0), Color(CYAN, 0.0), 1.0)
	for tick_degrees: int in range(0, 360, 15):
		var delta_degrees: float = wrapf(float(tick_degrees) - heading_deg, -180.0, 180.0)
		if absf(delta_degrees) > visible_degrees * 0.5:
			continue
		var x: float = cx + delta_degrees * pixels_per_degree
		var fade: float = 1.0 - absf(delta_degrees) / (visible_degrees * 0.5)
		fade = clampf(fade * 1.5, 0.0, 1.0)
		var major: bool = tick_degrees % 45 == 0
		draw_line(Vector2(x, top + (16.0 if major else 23.0)), Vector2(x, top + 30.0), Color(CYAN, (0.76 if major else 0.36) * fade), 1.5 if major else 1.0)
		if major:
			var label: String = str(tick_degrees)
			if tick_degrees == 0:
				label = "N"
			elif tick_degrees == 90:
				label = "E"
			elif tick_degrees == 180:
				label = "S"
			elif tick_degrees == 270:
				label = "W"
			_text(Vector2(x - 24.0, top + 8.0), label, 14, Color(CYAN if label.length() == 1 else MUTED, fade), font_mono, HORIZONTAL_ALIGNMENT_CENTER, 48.0)
	# Center notch.
	draw_colored_polygon(PackedVector2Array([Vector2(cx, top + 35.0), Vector2(cx - 5.0, top + 44.0), Vector2(cx + 5.0, top + 44.0)]), CYAN)
	_text(Vector2(cx - 68.0, top + 63.0), "HDG  %03d°" % int(roundf(wrapf(heading_deg, 0.0, 360.0))), 14, WHITE, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 136.0, true)

	# Bearing pips for station and locked target share the compass datum.
	var flat_forward: Vector3 = Vector3(forward.x, 0.0, forward.z)
	if flat_forward.length_squared() < 0.001:
		return
	flat_forward = flat_forward.normalized()
	var flat_right: Vector3 = flat_forward.cross(Vector3.UP).normalized()
	var station_offset: Vector3 = game.call("get_nav_target_info").position - player.global_position
	var station_bearing: float = rad_to_deg(atan2(station_offset.dot(flat_right), station_offset.dot(flat_forward)))
	var station_x: float = cx + clampf(station_bearing, -54.0, 54.0) * pixels_per_degree
	if absf(station_bearing) <= 54.0:
		_draw_diamond(Vector2(station_x, top + 39.0), 4.5, CYAN)
	var target = game.target
	if target != null and target.alive:
		var target_offset: Vector3 = target.global_position - player.global_position
		var target_bearing: float = rad_to_deg(atan2(target_offset.dot(flat_right), target_offset.dot(flat_forward)))
		if absf(target_bearing) <= 54.0:
			var target_x: float = cx + target_bearing * pixels_per_degree
			draw_colored_polygon(PackedVector2Array([Vector2(target_x, top + 34.0), Vector2(target_x + 5.0, top + 40.0), Vector2(target_x - 5.0, top + 40.0)]), AMBER)


func _draw_credits(w: float) -> void:
	var right: float = w - 42.0
	var width: float = 336.0
	var left: float = right - width
	_text(Vector2(left, 52.0), "CREDITS  //  账户余额", 12, CYAN, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	_text(Vector2(left, 96.0), "%s" % _format_number(int(game.credits)), 44, AMBER, font_display, HORIZONTAL_ALIGNMENT_RIGHT, width, true, 5)
	draw_line(Vector2(left, 108.0), Vector2(right, 108.0), Color(PANEL_LINE, 0.85), 1.0)
	var player: PlayerShip = game.player
	var weapon_spec: Dictionary = player.active_weapon()
	var armed_count: int = player.armed_hardpoints().size()
	var weapon_color: Color = weapon_spec["ui_color"] if armed_count > 0 else Color(MUTED)
	var weapon_title: String = "主炮 [%d] %s %s ×%d" % [player.selected_group + 1, CombatCatalog.weapon_display(player.selected_weapon), CombatCatalog.weapon_grade_label(int(player.weapon_tiers.get(String(player.selected_weapon), 1))), armed_count] if armed_count > 0 else "主炮 [%d] 空槽" % (player.selected_group + 1)
	_text(Vector2(left, 130.0), weapon_title, 15, weapon_color, font_bold, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	if armed_count > 0:
		_text(Vector2(left, 149.0), "船体 %.1f  ·  护盾 %.1f  ·  耗电 %.1f/发" % [
			float(weapon_spec["hull_damage"]), float(weapon_spec["shield_damage"]), float(weapon_spec["power"]),
		], 12, Color(MUTED, 0.95), font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	else:
		_text(Vector2(left, 149.0), "按 1–4 切组  ·  装备商可购买/安装/换组/卸下", 12, Color(MUTED, 0.95), font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	var missile_spec: Dictionary = CombatCatalog.MISSILES[game.selected_missile]
	var missile_slot: int = CombatCatalog.MISSILE_ORDER.find(game.selected_missile) + 5
	_text(Vector2(left, 172.0), "副武器 [%d] %s  ×%d" % [
		missile_slot, CombatCatalog.missile_display(game.selected_missile), int(game.missile_stock.get(game.selected_missile, 0)),
	], 14, WHITE, font_ui, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	_text(Vector2(left, 191.0), "弹库  标枪%d  抹除%d  潜行%d  ·  反制 C ×%d" % [
		int(game.missile_stock.get(CombatCatalog.JAVELIN, 0)), int(game.missile_stock.get(CombatCatalog.ERASER, 0)),
		int(game.missile_stock.get(CombatCatalog.STALKER, 0)), int(game.countermeasures),
	], 12, MUTED, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	_text(Vector2(left, 210.0), "航时 %s · 货舱 %d/%d · T %s" % [
		_format_time(float(game.mission_time)), int(game.call("cargo_used")), int(game.call("cargo_capacity")),
		String(game.call("get_nav_short_text")),
	], 12, MUTED, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)
	var turret_installed: int = player.installed_turrets().size()
	_text(Vector2(left, 229.0), "炮塔自动追踪  %d/%d 门%s" % [
		turret_installed, player.turret_loadout.size(), "  ·  锁敌中" if turret_installed > 0 and game.target != null else "  ·  装备商炮塔位",
	], 12, Color("#ffcf6a") if turret_installed > 0 else Color(MUTED, 0.9), font_mono, HORIZONTAL_ALIGNMENT_RIGHT, width, true)


func _draw_notices(w: float) -> void:
	var y: float = 252.0
	for notice: Dictionary in game.notices:
		var ttl: float = float(notice.ttl)
		var total: float = float(notice.get("total", 3.5))
		var alpha: float = clampf(ttl / 0.55, 0.0, 1.0) * clampf((total - ttl) / 0.2, 0.0, 1.0)
		var color: Color = notice.color
		var line_text: String = notice.text
		# Tiny accent pip to the right of right-aligned notice text.
		var text_width: float = font_mono.get_string_size(line_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
		draw_rect(Rect2(w - 42.0 - text_width - 14.0, y - 11.0, 5.0, 5.0), Color(color, alpha))
		_text(Vector2(w - 42.0 - 360.0, y), line_text, 15, Color(color, alpha), font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 360.0, true)
		y += 27.0


func _draw_reticles(player: PlayerShip, w: float, h: float) -> void:
	var mouse: Vector2 = game.effective_mouse_position()
	var camera: Camera3D = player.camera
	if camera == null:
		return
	var weapon_ratio: float = clampf(player.weapon_energy / maxf(player.max_weapon_energy, 1.0), 0.0, 1.0)
	var target = game.target
	var lead_pip: Vector2 = Vector2.ZERO
	var has_lead_pip: bool = false
	var cursor_on_lead: bool = false
	if target != null and target.alive:
		# The marker uses the ACTIVE gun's projectile speed; switch guns and the
		# required lead visibly changes. This marker is information only.
		var lead: Vector3 = CombatMath.lead_position(
			player.global_position, target.global_position, target.velocity,
			float(player.active_weapon()["speed"])
		)
		if not camera.is_position_behind(lead):
			var pip: Vector2 = camera.unproject_position(lead)
			if Rect2(Vector2.ZERO, Vector2(w, h)).has_point(pip):
				lead_pip = pip
				has_lead_pip = true
				cursor_on_lead = mouse.distance_to(pip) < 26.0
	# Mouse cursor = fly-by-wire steering AND gun convergence point. There is no
	# separate boresight reticle: the cursor itself is where the guns aim.
	var weapon_color: Color = player.active_weapon()["ui_color"]
	var reticle_color: Color = GREEN if cursor_on_lead else (weapon_color if weapon_ratio > 0.15 else AMBER)
	draw_arc(mouse, 17.0, deg_to_rad(-76.0), deg_to_rad(-14.0), 7, reticle_color, 2.0, true)
	draw_arc(mouse, 17.0, deg_to_rad(14.0), deg_to_rad(76.0), 7, reticle_color, 2.0, true)
	draw_arc(mouse, 17.0, deg_to_rad(104.0), deg_to_rad(166.0), 7, reticle_color, 2.0, true)
	draw_arc(mouse, 17.0, deg_to_rad(194.0), deg_to_rad(256.0), 7, reticle_color, 2.0, true)
	draw_circle(mouse, 2.0, reticle_color)
	for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(mouse + direction * 22.0, mouse + direction * 28.0, reticle_color, 2.0, true)
	# Weapon capacitor fills a thin arc around the steering cursor.
	draw_arc(mouse, 25.0, -PI * 0.5, -PI * 0.5 + TAU * weapon_ratio, 30, Color(CYAN, 0.56), 1.6, true)

	if target == null or not target.alive:
		return
	var target_pos: Vector3 = target.global_position
	var distance: float = target_pos.distance_to(player.global_position)
	if camera.is_position_behind(target_pos):
		_draw_edge_arrow(target_pos, AMBER_HOT, target.callsign, w, h)
		return
	var screen_pos: Vector2 = camera.unproject_position(target_pos)
	var focus_size: float = clampf(693.0 * float(target.collision_radius) / maxf(distance, 8.0) + 10.0, 19.0, 92.0)
	if screen_pos.x < -30.0 or screen_pos.x > w + 30.0 or screen_pos.y < -30.0 or screen_pos.y > h + 30.0:
		_draw_edge_arrow(target_pos, AMBER_HOT, target.callsign, w, h)
		return
	var lock_color: Color = AMBER if not target.is_ace else AMBER_HOT
	_draw_corner_bracket(screen_pos, focus_size, lock_color, 2.1)
	# Header above bracket: name then callsign on the right.
	var header_y: float = screen_pos.y - focus_size - 25.0
	_text(Vector2(screen_pos.x - 110.0, header_y), target.display_name, 16, lock_color, font_bold, HORIZONTAL_ALIGNMENT_CENTER, 220.0, true)
	_text(Vector2(screen_pos.x - 110.0, header_y - 18.0), "%s   /   %03d m" % [target.callsign, int(roundf(distance))], 12, WHITE, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 220.0, true)

	# Shield and hull bars are anchored beneath the bracket.
	var bar_width: float = maxf(focus_size * 2.35, 92.0)
	var bar_x: float = screen_pos.x - bar_width * 0.5
	var bar_y: float = screen_pos.y + focus_size + 9.0
	var target_shield_color: Color = CombatCatalog.shield_color(target.shield_type)
	if target.shield <= 0.0:
		target_shield_color = Color(MUTED, 0.65)
	_draw_bar(Rect2(bar_x, bar_y, bar_width, 4.0), target.shield / maxf(target.max_shield, 0.01), target_shield_color, 1)
	_draw_bar(Rect2(bar_x, bar_y + 7.0, bar_width, 5.0), target.hull / target.max_hull, RED, 1)
	var info_width: float = maxf(bar_width, 264.0)
	var info_x: float = screen_pos.x - info_width * 0.5
	var shield_state: String = CombatCatalog.shield_display(target.shield_type)
	if target.shield <= 0.0:
		shield_state += " · 离线"
	_text(Vector2(info_x, bar_y + 25.0), "%s  ·  弱 %s" % [shield_state, String(CombatCatalog.SHIELDS[target.shield_type]["weak_to"])], 11, target_shield_color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, info_width, true)
	_text(Vector2(info_x, bar_y + 40.0), "护盾 %d / %d  ·  船体 %d / %d" % [
		int(ceilf(target.shield)), int(target.max_shield), int(ceilf(target.hull)), int(target.max_hull),
	], 10, Color(MUTED, 0.95), font_mono, HORIZONTAL_ALIGNMENT_CENTER, info_width, true)

	# Manual lead marker. Place the mouse cursor on this pip yourself: when the
	# cursor is on it the ring turns green, and the bolts (fired toward the
	# cursor) should meet the target there. No automatic aim is applied.
	if has_lead_pip:
		var pip_color: Color = GREEN if cursor_on_lead else Color(AMBER, 0.95)
		_draw_diamond(lead_pip, 6.0, pip_color, false)
		draw_line(lead_pip + Vector2(-11, 0), lead_pip + Vector2(-5, 0), pip_color, 1.6, true)
		draw_line(lead_pip + Vector2(5, 0), lead_pip + Vector2(11, 0), pip_color, 1.6, true)
		draw_line(lead_pip + Vector2(0, -11), lead_pip + Vector2(0, -5), pip_color, 1.6, true)
		draw_line(lead_pip + Vector2(0, 5), lead_pip + Vector2(0, 11), pip_color, 1.6, true)
		if cursor_on_lead:
			draw_arc(mouse, 23.0, -PI * 0.5, PI * 0.5, 16, GREEN, 1.6, true)


func _hp_caption(target: RaiderShip) -> String:
	if target.shield > 0.0:
		return "护盾+船体"
	return "船体"


func _draw_corner_bracket(center: Vector2, half_size: float, color: Color, thickness: float) -> void:
	var arm: float = clampf(half_size * 0.34, 6.0, 17.0)
	var left: float = center.x - half_size
	var right: float = center.x + half_size
	var top: float = center.y - half_size
	var bottom: float = center.y + half_size
	draw_line(Vector2(left, top), Vector2(left + arm, top), color, thickness, true)
	draw_line(Vector2(left, top), Vector2(left, top + arm), color, thickness, true)
	draw_line(Vector2(right, top), Vector2(right - arm, top), color, thickness, true)
	draw_line(Vector2(right, top), Vector2(right, top + arm), color, thickness, true)
	draw_line(Vector2(left, bottom), Vector2(left + arm, bottom), color, thickness, true)
	draw_line(Vector2(left, bottom), Vector2(left, bottom - arm), color, thickness, true)
	draw_line(Vector2(right, bottom), Vector2(right - arm, bottom), color, thickness, true)
	draw_line(Vector2(right, bottom), Vector2(right, bottom - arm), color, thickness, true)


func _draw_diamond(center: Vector2, half_size: float, color: Color, filled: bool = true) -> void:
	var points := PackedVector2Array([
		center + Vector2(0, -half_size), center + Vector2(half_size, 0),
		center + Vector2(0, half_size), center + Vector2(-half_size, 0),
	])
	if filled:
		draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		draw_polyline(points, color, 1.5, true)


func _edge_direction(world_position: Vector3, camera: Camera3D) -> Vector2:
	var p: Vector2
	if camera.is_position_behind(world_position):
		var local: Vector3 = camera.global_basis.inverse() * (world_position - camera.global_position)
		p = Vector2(local.x, -local.y)
	else:
		p = camera.unproject_position(world_position) - size * 0.5
	if p.length_squared() < 0.001:
		return Vector2(0, 1)
	return p.normalized()


func _edge_point(direction: Vector2, w: float, h: float, margin: float = 94.0) -> Vector2:
	var center := Vector2(w * 0.5, h * 0.5)
	var tx: float = 100000.0
	var ty: float = 100000.0
	if absf(direction.x) > 0.001:
		tx = (w * 0.5 - margin) / absf(direction.x)
	if absf(direction.y) > 0.001:
		ty = (h * 0.5 - margin - 14.0) / absf(direction.y)
	return center + direction * minf(tx, ty)


func _draw_edge_arrow(world_position: Vector3, color: Color, label: String, w: float, h: float) -> void:
	var target = game.target
	if target == null:
		return
	var camera: Camera3D = game.player.camera
	var direction: Vector2 = _edge_direction(world_position, camera)
	var edge: Vector2 = _edge_point(direction, w, h)
	var perpendicular := Vector2(-direction.y, direction.x)
	var tip: Vector2 = edge + direction * 13.0
	var base: Vector2 = edge - direction * 10.0
	draw_colored_polygon(PackedVector2Array([tip, base + perpendicular * 8.0, base - perpendicular * 8.0]), color)
	var caption_pos: Vector2 = edge - direction * 30.0 - perpendicular * 0.0
	_text(Vector2(caption_pos.x - 84.0, caption_pos.y + 5.0), label, 13, color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 168.0, true)


func _draw_radar(player: PlayerShip, w: float, h: float) -> void:
	var center := Vector2(w * 0.5, h - 108.0)
	var radius: float = 78.0
	var radar_range: float = 520.0
	draw_circle(center, radius + 5.0, Color(0.012, 0.03, 0.055, 0.72))
	draw_circle(center, radius, Color(0.04, 0.105, 0.16, 0.36))
	for ring_ratio: float in [0.34, 0.67, 1.0]:
		draw_arc(center, radius * ring_ratio, 0.0, TAU, 56, Color(CYAN, 0.3 if ring_ratio < 1.0 else 0.65), 1.25, true)
	draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), Color(CYAN, 0.15), 1.0)
	draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), Color(CYAN, 0.15), 1.0)
	# A very faint sweep wedge behind the contacts.
	var sweep_angle: float = fmod(Time.get_ticks_msec() * 0.00048, TAU)
	for i: int in 8:
		var a: float = sweep_angle - float(i) * 0.055
		draw_line(center, center + Vector2(cos(a), sin(a)) * radius, Color(CYAN, 0.06 * (1.0 - float(i) / 8.0)), 2.0)
	draw_arc(center, radius + 1.5, deg_to_rad(-135.0), deg_to_rad(-45.0), 20, CYAN, 2.0, true)
	draw_arc(center, radius + 1.5, deg_to_rad(45.0), deg_to_rad(135.0), 20, CYAN, 2.0, true)
	for i: int in 12:
		var angle: float = TAU * float(i) / 12.0
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * (radius + 2.0), center + dir * (radius + (6.0 if i % 3 == 0 else 3.5)), Color(CYAN, 0.7), 1.2, true)
	_text(Vector2(center.x - 112.0, center.y - radius - 12.0), "RADAR  //  520 m", 11, Color(CYAN, 0.9), font_mono, HORIZONTAL_ALIGNMENT_CENTER, 224.0, true)

	var forward: Vector3 = player.get_forward()
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var scale: float = radius / radar_range

	# Nearby asteroid cross-section as grey grains.
	for obstacle: Dictionary in game.asteroid_field.obstacles:
		var offset: Vector3 = obstacle.position - player.global_position
		var local := Vector2(offset.dot(right), -offset.dot(forward)) * scale
		if local.length() <= radius - 4.0:
			var dot_radius: float = clampf(float(obstacle.get("visual_radius", 4.0)) * 0.08, 0.8, 2.6)
			draw_circle(center + local, dot_radius, Color(0.62, 0.72, 0.8, 0.34))

	# Navigation-point station diamond.
	var station_offset: Vector3 = game.call("get_nav_target_info").position - player.global_position
	var station_local := Vector2(station_offset.dot(right), -station_offset.dot(forward)) * scale
	var station_clamped: bool = station_local.length() > radius - 8.0
	if station_clamped:
		station_local = station_local.normalized() * (radius - 8.0)
	_draw_diamond(center + station_local, 4.8, CYAN if not station_clamped else Color(CYAN, 0.7), not station_clamped)
	if not station_clamped:
		draw_arc(center + station_local, 7.5, 0.0, TAU, 12, Color(CYAN, 0.55), 1.0, true)

	# Raider contacts: small heading triangles. Clamp off-range contacts to the rim.
	for enemy: RaiderShip in game.enemies:
		if not enemy.alive:
			continue
		var offset: Vector3 = enemy.global_position - player.global_position
		var local := Vector2(offset.dot(right), -offset.dot(forward)) * scale
		var clamped: bool = local.length() > radius - 9.0
		if clamped:
			local = local.normalized() * (radius - 9.0)
		var e_forward: Vector3 = enemy.get_forward()
		e_forward.y = 0.0
		var rel_angle: float = atan2(e_forward.dot(right), e_forward.dot(forward)) if e_forward.length_squared() > 0.001 else 0.0
		_draw_radar_triangle(center + local, 5.8 if enemy.is_ace else 4.5, rel_angle, RED if not enemy.is_ace else AMBER_HOT, clamped)
		if enemy == game.target:
			draw_arc(center + local, 9.5, 0.0, TAU, 16, AMBER, 1.5, true)

	# Player chevron at the centre.
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -9), center + Vector2(6, 6), center + Vector2(0, 3), center + Vector2(-6, 6),
	]), CYAN)
	_text(Vector2(center.x - 150.0, center.y + radius + 23.0), "前向", 11, Color(MUTED, 0.9), font_mono, HORIZONTAL_ALIGNMENT_LEFT, 60.0, true)
	_text(Vector2(center.x + 120.0, center.y + radius + 23.0), "近地扫描", 11, Color(MUTED, 0.8), font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 70.0, true)


func _draw_radar_triangle(center: Vector2, half: float, angle: float, color: Color, outline_only: bool) -> void:
	var raw := PackedVector2Array([Vector2(0, -half * 1.35), Vector2(half, half), Vector2(0, half * 0.45), Vector2(-half, half)])
	var points := PackedVector2Array()
	for p: Vector2 in raw:
		points.append(center + p.rotated(angle))
	if outline_only:
		points.append(points[0])
		draw_polyline(points, color, 1.3, true)
	else:
		draw_colored_polygon(points, color)


func _draw_player_status(player: PlayerShip, _w: float, h: float) -> void:
	var origin := Vector2(42.0, h - 198.0)
	draw_rect(Rect2(origin, Vector2(326.0, 164.0)), PANEL)
	draw_rect(Rect2(origin, Vector2(326, 2)), Color(PANEL_LINE, 0.65))
	var ship_key: String = String(game.ship_id)
	_text(origin + Vector2(16, 24), CareerCatalog.ship_name(ship_key), 15, WHITE, font_display)
	_text(origin + Vector2(132, 24), "//  " + String(CareerCatalog.ship(ship_key).get("role", "")), 11, MUTED, font_ui, HORIZONTAL_ALIGNMENT_RIGHT, 178.0)
	var bar_left: float = origin.x + 16.0
	var bar_width: float = 294.0
	# Shield: type + capacity + offline reboot countdown.
	var shield_color: Color = CombatCatalog.shield_color(player.shield_type)
	if player.shield_online:
		_text(Vector2(bar_left, origin.y + 47.0), "护盾  " + CombatCatalog.shield_display(player.shield_type), 12, shield_color, font_ui)
		_text(Vector2(bar_left, origin.y + 47.0), "%03d / %03d" % [int(ceilf(player.shield)), int(ceilf(player.max_shield))], 14, shield_color, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, bar_width)
		_draw_bar(Rect2(bar_left, origin.y + 54.0, bar_width, 6.0), player.shield / maxf(player.max_shield, 1.0), shield_color, 16)
	else:
		_text(Vector2(bar_left, origin.y + 47.0), "护盾离线  //  %.1fs 后重启" % player.shield_reboot_remaining, 12, AMBER, font_ui)
		_draw_bar(Rect2(bar_left, origin.y + 54.0, bar_width, 6.0), 0.0, Color(AMBER, 0.4), 16)
	# Hull.
	var hull_ratio: float = player.hull / maxf(player.max_hull, 1.0)
	var hull_color: Color = GREEN if hull_ratio > 0.5 else (AMBER if hull_ratio > 0.25 else RED)
	_text(Vector2(bar_left, origin.y + 75.0), "船体  HULL", 12, Color(hull_color, 1.0), font_ui)
	_text(Vector2(bar_left, origin.y + 75.0), "%03d / %03d" % [int(ceilf(player.hull)), int(ceilf(player.max_hull))], 14, hull_color, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, bar_width)
	_draw_bar(Rect2(bar_left, origin.y + 82.0, bar_width, 6.0), hull_ratio, hull_color, 16)
	# Weapon capacitor.
	var energy_color: Color = player.active_weapon()["ui_color"]
	var energy_ratio: float = clampf(player.weapon_energy / maxf(player.max_weapon_energy, 1.0), 0.0, 1.0)
	_text(Vector2(bar_left, origin.y + 103.0), "武器电容  POWER", 12, energy_color, font_ui)
	_text(Vector2(bar_left, origin.y + 103.0), "%03d / %03d" % [int(ceilf(player.weapon_energy)), int(ceilf(player.max_weapon_energy))], 14, energy_color if energy_ratio > 0.15 else AMBER, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, bar_width)
	_draw_bar(Rect2(bar_left, origin.y + 110.0, bar_width, 5.0), energy_ratio, energy_color if energy_ratio > 0.2 else AMBER, 20)
	# Thruster charge.
	_text(Vector2(bar_left, origin.y + 131.0), "加力  THRUSTER", 11, Color(AMBER, 0.95), font_ui)
	_text(Vector2(bar_left, origin.y + 131.0), "%03d%%" % int(roundf(player.boost)), 12, AMBER, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, bar_width)
	_draw_bar(Rect2(bar_left, origin.y + 136.0, bar_width, 3.0), player.boost / PlayerShip.MAX_BOOST, AMBER, 1)
	# Limited defensive consumables.
	_text(Vector2(bar_left, origin.y + 154.0), "F 护盾电池 ×%d" % player.shield_batteries, 12, CYAN if player.shield_batteries > 0 else Color(MUTED, 0.55), font_ui)
	_text(Vector2(bar_left + 140.0, origin.y + 154.0), "G 纳米机器人 ×%d" % player.nanobots, 12, GREEN if player.nanobots > 0 else Color(MUTED, 0.55), font_ui)


func _draw_throttle(player: PlayerShip, w: float, h: float) -> void:
	var right: float = w - 42.0
	var bar_left: float = right - 322.0
	var base_y: float = h - 54.0
	draw_rect(Rect2(bar_left - 14.0, h - 162.0, 336.0, 126.0), PANEL)
	draw_rect(Rect2(bar_left - 14.0, h - 162.0, 336.0, 2.0), Color(PANEL_LINE, 0.65))
	_text(Vector2(bar_left, h - 135.0), "速度  VELOCITY", 12, CYAN_SOFT, font_ui)
	var drive_text: String = ""
	var drive_color: Color = AMBER
	if player.lane_boost > 0.0:
		drive_text = "贸易航道 BOOST"
		drive_color = CYAN
	elif player.cruise_blend > 0.02:
		drive_text = "巡航 CRUISE ×%.1f" % lerpf(1.0, PlayerShip.CRUISE_SPEED_MULTIPLIER, player.cruise_blend)
	if not drive_text.is_empty():
		_text(Vector2(bar_left + 150.0, h - 135.0), drive_text, 12, drive_color, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 172.0, true)
	var speed: float = player.get_speed()
	_text(Vector2(bar_left, h - 77.0), "%03d" % int(roundf(speed)), 58, WHITE if not player.afterburning else Color("#bbf4ff"), font_display, HORIZONTAL_ALIGNMENT_RIGHT, 225.0, true, 4)
	_text(Vector2(right - 76.0, h - 83.0), "m/s", 16, MUTED, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 74.0)
	_text(Vector2(bar_left, h - 50.0), "油门  THROTTLE", 11, MUTED, font_ui)
	_text(Vector2(bar_left, h - 50.0), "%03d%%" % int(roundf(player.flight.throttle * 100.0)), 12, WHITE, font_mono, HORIZONTAL_ALIGNMENT_RIGHT, 322.0)
	_draw_bar(Rect2(bar_left, base_y - 13.0, 322.0, 5.0), player.flight.throttle, CYAN, 20)
	# Throttle gate ticks.
	for i: int in 5:
		var tick_x: float = bar_left + 322.0 * float(i) / 4.0
		draw_line(Vector2(tick_x, base_y - 6.0), Vector2(tick_x, base_y - 2.0), Color(CYAN, 0.45), 1.0)
	if player.afterburning:
		_text(Vector2(bar_left + 136.0, h - 78.0), "AFTERBURN", 12, AMBER, font_mono, HORIZONTAL_ALIGNMENT_LEFT, 150.0, true)


func _draw_station_marker(player: PlayerShip, w: float, h: float) -> void:
	var camera: Camera3D = player.camera
	var pulse: float = 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.004)
	var nav_info: Dictionary = game.call("get_nav_target_info")
	for entry: Dictionary in game.call("get_current_bases"):
		var station_id: String = String(entry.id)
		var station_node: RelayStation = entry.node
		var station_pos: Vector3 = station_node.global_position
		var distance: float = player.global_position.distance_to(station_pos)
		if distance < 70.0:
			continue
		var selected: bool = String(nav_info.kind) == "base" and station_id == String(nav_info.id)
		var ready: bool = bool(game.call("is_mission_ready_at", station_id))
		var color: Color = AMBER if ready else (CYAN if selected else Color(CYAN, 0.62))
		var label: String = career_station_title(station_id)
		if camera.is_position_behind(station_pos):
			_draw_station_edge(station_pos, color, distance, w, h, label if selected else "")
			continue
		var point: Vector2 = camera.unproject_position(station_pos)
		if point.x < 36.0 or point.x > w - 36.0 or point.y < 150.0 or point.y > h - 145.0:
			_draw_station_edge(station_pos, color, distance, w, h, label if selected else "")
			continue
		_draw_diamond(point, 8.0 + pulse * 2.0, Color(color, 0.95), false)
		draw_arc(point, 15.0, 0.0, TAU, 20, Color(color, 0.35), 1.0, true)
		if selected:
			_text(Vector2(point.x - 110.0, point.y - 19.0), "◆ " + label, 12, color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 220.0, true)
			_text(Vector2(point.x - 80.0, point.y + 31.0), "%03d m" % int(roundf(distance)), 12, WHITE, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)


func _draw_gate_markers(player: PlayerShip, w: float, h: float) -> void:
	var camera: Camera3D = player.camera
	var nav_info: Dictionary = game.call("get_nav_target_info")
	for gate_info: Dictionary in game.gates:
		var target_system: String = String(gate_info.target_system_id)
		var gate_pos: Vector3 = gate_info.position
		var distance: float = player.global_position.distance_to(gate_pos)
		var selected: bool = String(nav_info.kind) == "gate" and String(nav_info.id) == target_system
		var color: Color = AMBER if selected else Color("#b58cff")
		color.a = 0.95 if selected or distance < 900.0 else 0.5
		if camera.is_position_behind(gate_pos):
			if selected:
				_draw_station_edge(gate_pos, color, distance, w, h, "JUMP → " + CareerCatalog.system_title(target_system))
			continue
		var point: Vector2 = camera.unproject_position(gate_pos)
		if point.x < 36.0 or point.x > w - 36.0 or point.y < 150.0 or point.y > h - 145.0:
			if selected:
				_draw_station_edge(gate_pos, color, distance, w, h, "JUMP → " + CareerCatalog.system_title(target_system))
			continue
		draw_arc(point, 7.0, 0.0, TAU, 16, color, 2.0, true)
		draw_line(point + Vector2(-11, 0), point + Vector2(-7, 0), color, 2.0, true)
		draw_line(point + Vector2(7, 0), point + Vector2(11, 0), color, 2.0, true)
		draw_line(point + Vector2(0, -11), point + Vector2(0, -7), color, 2.0, true)
		draw_line(point + Vector2(0, 7), point + Vector2(0, 11), color, 2.0, true)
		if selected:
			_text(Vector2(point.x - 130.0, point.y - 22.0), "跃迁门 → " + CareerCatalog.system_title(target_system), 12, color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 260.0, true)
			_text(Vector2(point.x - 80.0, point.y + 27.0), "%03d m" % int(roundf(distance)), 12, WHITE, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)


func _draw_patrol_markers(player: PlayerShip, w: float, h: float) -> void:
	var camera: Camera3D = player.camera
	for post: Dictionary in game.patrol_posts:
		var post_position: Vector3 = post.position
		var distance: float = player.global_position.distance_to(post_position)
		if distance > 1500.0:
			continue
		var accent: Color = Color("#ffb454") if String(post.faction) == "ofa" else (Color("#8af7c7") if String(post.faction) == "helios" else Color("#ff9be0"))
		var color: Color = Color(accent, 0.86 if distance <= float(post.radius) else 0.62)
		if camera.is_position_behind(post_position):
			continue
		var point: Vector2 = camera.unproject_position(post_position)
		if point.x < 30.0 or point.x > w - 30.0 or point.y < 150.0 or point.y > h - 145.0:
			continue
		_draw_diamond(point, 6.0, color, false)
		draw_arc(point, 11.0, 0.0, TAU, 12, Color(color, 0.5), 1.0, true)
		_text(Vector2(point.x - 95.0, point.y - 23.0), "巡查哨 · %03dm" % int(roundf(distance)), 11, color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 190.0, true)
	for patrol_ship: Dictionary in game.faction_patrols:
		var patrol_node: Node = patrol_ship.get("node")
		if not patrol_node is Node3D or not is_instance_valid(patrol_node):
			continue
		var patrol_position: Vector3 = (patrol_node as Node3D).global_position
		var patrol_distance: float = player.global_position.distance_to(patrol_position)
		if patrol_distance > 1500.0 or camera.is_position_behind(patrol_position):
			continue
		var patrol_faction: String = String(patrol_ship.get("faction", "ofa"))
		var patrol_accent: Color = Color("#ffb454") if patrol_faction == "ofa" else (Color("#8af7c7") if patrol_faction == "helios" else Color("#ff9be0"))
		var patrol_color: Color = Color(patrol_accent, 0.92 if patrol_distance <= float(patrol_ship.get("radius", 260.0)) else 0.72)
		var patrol_screen: Vector2 = camera.unproject_position(patrol_position)
		if patrol_screen.x < 30.0 or patrol_screen.x > w - 30.0 or patrol_screen.y < 150.0 or patrol_screen.y > h - 145.0:
			continue
		_draw_diamond(patrol_screen, 7.0, patrol_color, false)
		draw_arc(patrol_screen, 13.0, 0.0, TAU, 16, Color(patrol_color, 0.65), 1.2, true)
		var faction_short: String = String(CareerCatalog.FACTIONS.get(patrol_faction, {}).get("short", patrol_faction.to_upper()))
		_text(Vector2(patrol_screen.x - 105.0, patrol_screen.y + 24.0), "%s 巡逻艇 · %03dm" % [faction_short, int(roundf(patrol_distance))], 11, patrol_color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 210.0, true)


func career_station_title(station_id: String) -> String:
	# Kept as a tiny formatting passthrough so this view has no gameplay logic.
	return CareerCatalog.station_title(station_id)


func _draw_station_edge(world_position: Vector3, color: Color, distance: float, w: float, h: float, label: String = "KEPLER-7 RELAY") -> void:
	var camera: Camera3D = game.player.camera
	var direction: Vector2 = _edge_direction(world_position, camera)
	var edge: Vector2 = _edge_point(direction, w, h, 118.0)
	# Do not place a station arrow on top of the compass or radar.
	if edge.y < 112.0:
		edge.y = 112.0
	var perpendicular := Vector2(-direction.y, direction.x)
	_draw_diamond(edge, 7.0, color, false)
	draw_line(edge, edge + direction * 14.0, color, 2.0, true)
	var label_pos: Vector2 = edge - direction * 14.0 - perpendicular * 20.0
	if not label.is_empty():
		_text(Vector2(label_pos.x - 140.0, label_pos.y + 4.0), "%s  //  %03d m" % [label, int(roundf(distance))], 12, color, font_mono, HORIZONTAL_ALIGNMENT_CENTER, 280.0, true)


func _draw_dock_prompt(player: PlayerShip, _w: float, h: float) -> void:
	var in_zone: bool = false
	var dock_id: String = ""
	for entry: Dictionary in game.call("get_current_bases"):
		var station_id: String = String(entry.id)
		var station_node: RelayStation = entry.node
		var d: float = player.global_position.distance_to(station_node.global_position)
		if d <= RelayStation.DOCK_RADIUS:
			in_zone = true
			dock_id = station_id
			break
	if not in_zone:
		for entry: Dictionary in game.call("get_current_bases"):
			var station_id: String = String(entry.id)
			var station_node: RelayStation = entry.node
			var d: float = player.global_position.distance_to(station_node.global_position)
			if bool(game.call("is_mission_ready_at", station_id)) and d < 300.0:
				_text(Vector2(size.x * 0.5 - 240.0, h - 242.0), "已进入 %s 进近航道  ·  距离靠港 %.0f m" % [CareerCatalog.station_title(station_id), d], 14, Color(AMBER, 0.9), font_ui, HORIZONTAL_ALIGNMENT_CENTER, 480.0, true)
		for gate_info: Dictionary in game.gates:
			if player.global_position.distance_to(gate_info.position) <= 140.0:
				_draw_gate_prompt(String(gate_info.target_system_id), h)
				return
		return
	var rect := Rect2(size.x * 0.5 - 186.0, h - 252.0, 372.0, 49.0)
	draw_rect(rect, Color(0.055, 0.045, 0.028, 0.88))
	draw_rect(rect, Color(AMBER, 0.82), false, 1.5)
	# Keycap.
	var key_rect := Rect2(rect.position + Vector2(12.0, 10.0), Vector2(30.0, 28.0))
	draw_rect(key_rect, AMBER)
	_text(key_rect.position + Vector2(0, 21.0), "E", 18, DEEP, font_display, HORIZONTAL_ALIGNMENT_CENTER, 30.0)
	var ready: bool = bool(game.call("is_mission_ready_at", dock_id))
	var prompt: String = "靠港交付合同 · %s" % CareerCatalog.station_title(dock_id) if ready else "靠港 · %s" % CareerCatalog.station_title(dock_id)
	_text(Vector2(rect.position.x + 54.0, rect.position.y + 31.0), prompt, 18, Color("#ffe8c4"), font_bold)


func _draw_gate_prompt(target_system: String, h: float) -> void:
	var rect := Rect2(size.x * 0.5 - 186.0, h - 252.0, 372.0, 49.0)
	draw_rect(rect, Color(0.035, 0.03, 0.07, 0.92))
	draw_rect(rect, Color("#b58cff"), false, 1.5)
	var key_rect := Rect2(rect.position + Vector2(12.0, 10.0), Vector2(30.0, 28.0))
	draw_rect(key_rect, Color("#b58cff"))
	_text(key_rect.position + Vector2(0, 21.0), "E", 18, DEEP, font_display, HORIZONTAL_ALIGNMENT_CENTER, 30.0)
	var prompt: String = "跃迁 → " + CareerCatalog.system_title(target_system)
	if not (game.active_mission as Dictionary).is_empty():
		prompt += "（合同进行中）"
	_text(Vector2(rect.position.x + 54.0, rect.position.y + 31.0), prompt, 18, Color("#efe6ff"), font_bold)


func _draw_bar(rect: Rect2, ratio: float, color: Color, segments: int) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	draw_rect(rect, Color(0.08, 0.16, 0.24, 0.9))
	if clamped > 0.0:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamped, rect.size.y)), color)
		# Bright leading pixel and subtle top highlight.
		if clamped > 0.025:
			var lead_x: float = rect.position.x + rect.size.x * clamped
			draw_line(Vector2(lead_x - 1.5, rect.position.y), Vector2(lead_x - 1.5, rect.end.y), Color(1, 1, 1, 0.75), 1.0)
			draw_line(rect.position + Vector2(0, 0.5), rect.position + Vector2(rect.size.x * clamped, 0.5), Color(1, 1, 1, 0.22), 1.0)
	if segments > 1:
		for i: int in range(1, segments):
			var x: float = rect.position.x + rect.size.x * float(i) / float(segments)
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(DEEP, 0.72), 1.0)
	draw_rect(rect, Color(color, 0.28), false, 1.0)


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
