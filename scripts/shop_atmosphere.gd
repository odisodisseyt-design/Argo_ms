class_name ShopAtmosphere
extends Control

# Renders dynamic window weather (clear dusk, twilight, rain, thunderstorm with lightning
# flashes & wind-swaying trees) strictly clipped to the exterior glass panes of
# shop_interior_bg.png, plus interior warm hearth/candle flickering light pools,
# floating candlelit dust motes, and rising steam from potion bottles.

signal weather_changed(weather_id: String)
signal lightning_flashed()

const WEATHER_CLEAR := "clear"
const WEATHER_TWILIGHT := "twilight"
const WEATHER_RAIN := "rain"
const WEATHER_THUNDERSTORM := "thunderstorm"

# Exact native size of assets/backgrounds/shop_interior_bg.png (1376x768)
const BG_TEX_SIZE := Vector2(1376.0, 768.0)

# Exact normalized glass pane rects (u, v, uw, vh) inside shop_interior_bg.png
# so exterior rain, trees, tint, and window lightning are hardware-clipped strictly
# to the window/door glass openings and never leak inside the shop or onto wood frames.
const EXTERIOR_GLASS_PANES: Array[Rect2] = [
	# Bay window column 1 (leftmost narrow panes)
	Rect2(0.6920, 0.3490, 0.0155, 0.0820),
	Rect2(0.6930, 0.4490, 0.0145, 0.1100),
	Rect2(0.6940, 0.5755, 0.0135, 0.0840),
	# Bay window column 2
	Rect2(0.7166, 0.3359, 0.0196, 0.0911),
	Rect2(0.7166, 0.4401, 0.0189, 0.1224),
	Rect2(0.7166, 0.5781, 0.0189, 0.0951),
	# Bay window column 3
	Rect2(0.7456, 0.3242, 0.0116, 0.0951),
	Rect2(0.7456, 0.4336, 0.0116, 0.1289),
	Rect2(0.7456, 0.5820, 0.0116, 0.0990),
	# Bay window column 4
	Rect2(0.7667, 0.3138, 0.0116, 0.0990),
	Rect2(0.7667, 0.4297, 0.0116, 0.1367),
	Rect2(0.7667, 0.5859, 0.0116, 0.1068),
	# Bay window side return panes
	Rect2(0.8103, 0.2982, 0.0305, 0.1068),
	Rect2(0.8103, 0.4258, 0.0305, 0.1432),
	Rect2(0.8110, 0.5898, 0.0298, 0.1146),
	# Door top transom window
	Rect2(0.8874, 0.0573, 0.0930, 0.1914),
	# Door glass column 1
	Rect2(0.8997, 0.3216, 0.0203, 0.1133),
	Rect2(0.8997, 0.4518, 0.0203, 0.1367),
	Rect2(0.8997, 0.6068, 0.0203, 0.1081),
	# Door glass column 2
	Rect2(0.9310, 0.3021, 0.0349, 0.1250),
	Rect2(0.9310, 0.4440, 0.0349, 0.1471),
	Rect2(0.9310, 0.6120, 0.0349, 0.1224),
]

const CUSTOM_WINDOW_EXTERIOR_RECT := Rect2(0.672, 0.030, 0.328, 0.740)

var current_weather: String = WEATHER_CLEAR
var current_window_style: String = "windows_standard"
var current_ceiling_style: String = "ceiling_rough_beams"
var current_walls_style: String = "walls_warm_wood"
var current_countertop_style: String = "countertop_worn_oak"
var current_theme_id: String = "default"
var current_lighting_tier: int = 1
var dust_motes: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var steam_puffs: Array[Dictionary] = []
var ceiling_stars: Array[Dictionary] = []
var window_tint: Color = Color(0.95, 0.65, 0.32, 0.14)
var show_window_tint: bool = true

var _time: float = 0.0
var _lightning_alpha: float = 0.0
var _lightning_cooldown: float = 4.5
var _breeze_boost: float = 0.0
var _window_flash: float = 0.0
var _breeze_tween: Tween
var _weather_initialized: bool = false

var _exterior_root: Control
var _pane_nodes: Array[_ExteriorGlassPane] = []
var _custom_pane: _ExteriorGlassPane
var _window_frame_overlay: TextureRect
var _interior_fx_layer: _InteriorFxLayer
var _bg_draw_offset: Vector2 = Vector2.ZERO
var _bg_draw_size: Vector2 = BG_TEX_SIZE

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_init_motes()
	_init_rain()
	_init_steam()
	_init_ceiling_stars()
	_build_exterior_panes()
	call_deferred("_layout_exterior_panes")

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_exterior_panes()

func _build_exterior_panes() -> void:
	_exterior_root = Control.new()
	_exterior_root.name = "ExteriorWeatherClip"
	_exterior_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exterior_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exterior_root.clip_contents = true
	add_child(_exterior_root)

	_pane_nodes.clear()
	for i in range(EXTERIOR_GLASS_PANES.size()):
		var pane := _ExteriorGlassPane.new()
		pane.owner_atmo = self
		pane.clip_contents = true
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_exterior_root.add_child(pane)
		_pane_nodes.append(pane)

	# Single exterior pane used behind custom window frames (which mask rain pixel-accurately via alpha cutouts)
	_custom_pane = _ExteriorGlassPane.new()
	_custom_pane.owner_atmo = self
	_custom_pane.draw_opaque_sky = true
	_custom_pane.clip_contents = true
	_custom_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_custom_pane.visible = false
	_exterior_root.add_child(_custom_pane)

	# Custom Window & Door frame layer sits ABOVE exterior rain/trees/sky and BELOW interior dust/hearth glow
	_window_frame_overlay = TextureRect.new()
	_window_frame_overlay.name = "WindowFrameOverlay"
	_window_frame_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window_frame_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_window_frame_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_window_frame_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_window_frame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window_frame_overlay.visible = false
	add_child(_window_frame_overlay)

	# Interior dust motes, steam wisps, window light shafts, and warm hearth glow draw ABOVE the window frame
	_interior_fx_layer = _InteriorFxLayer.new()
	_interior_fx_layer.owner_atmo = self
	_interior_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_interior_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interior_fx_layer)

func set_window_style(style_id: String) -> void:
	current_window_style = style_id
	if _window_frame_overlay == null:
		return
	var tex_path: String = InteriorLayers.get_texture_path(style_id)
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		_window_frame_overlay.texture = load(tex_path)
		_window_frame_overlay.visible = true
	else:
		_window_frame_overlay.texture = null
		_window_frame_overlay.visible = false
	_layout_exterior_panes()
	_redraw_all()

func set_interior_lighting_context(
	walls_id: String,
	ceiling_id: String,
	countertop_id: String,
	theme_id: String,
	lighting_tier: int
) -> void:
	current_walls_style = walls_id
	current_ceiling_style = ceiling_id
	current_countertop_style = countertop_id
	current_theme_id = theme_id
	current_lighting_tier = clampi(lighting_tier, 1, 4)
	_redraw_all()

func _layout_exterior_panes() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	# Exact STRETCH_KEEP_ASPECT_COVERED transform of shop_interior_bg.png onto this Control
	var sx: float = size.x / BG_TEX_SIZE.x
	var sy: float = size.y / BG_TEX_SIZE.y
	var s: float = maxf(sx, sy)
	_bg_draw_size = BG_TEX_SIZE * s
	_bg_draw_offset = (size - _bg_draw_size) * 0.5
	var view_rect := Rect2(Vector2.ZERO, size)
	var exterior_active: bool = show_window_tint or current_weather == WEATHER_RAIN or current_weather == WEATHER_THUNDERSTORM
	var using_custom_window: bool = (_window_frame_overlay != null and _window_frame_overlay.visible)

	for i in range(_pane_nodes.size()):
		var uv: Rect2 = EXTERIOR_GLASS_PANES[i]
		var px: float = _bg_draw_offset.x + uv.position.x * _bg_draw_size.x
		var py: float = _bg_draw_offset.y + uv.position.y * _bg_draw_size.y
		var pw: float = maxf(1.0, uv.size.x * _bg_draw_size.x)
		var ph: float = maxf(1.0, uv.size.y * _bg_draw_size.y)
		var pane: _ExteriorGlassPane = _pane_nodes[i]
		pane.position = Vector2(px, py)
		pane.size = Vector2(pw, ph)
		pane.visible = (not using_custom_window) and exterior_active and view_rect.intersects(Rect2(pane.position, pane.size))
		if pane.visible:
			pane.queue_redraw()

	if _custom_pane != null:
		var uv_c: Rect2 = CUSTOM_WINDOW_EXTERIOR_RECT
		_custom_pane.position = Vector2(
			_bg_draw_offset.x + uv_c.position.x * _bg_draw_size.x,
			_bg_draw_offset.y + uv_c.position.y * _bg_draw_size.y
		)
		_custom_pane.size = Vector2(
			maxf(1.0, uv_c.size.x * _bg_draw_size.x),
			maxf(1.0, uv_c.size.y * _bg_draw_size.y)
		)
		_custom_pane.visible = using_custom_window
		if _custom_pane.visible:
			_custom_pane.queue_redraw()

func _uv_to_local(uv: Vector2) -> Vector2:
	return _bg_draw_offset + Vector2(uv.x * _bg_draw_size.x, uv.y * _bg_draw_size.y)

func _init_motes() -> void:
	dust_motes.clear()
	for i in range(38):
		dust_motes.append({
			"nx": randf_range(0.03, 0.96),
			"ny": randf_range(0.06, 0.84),
			"vx": randf_range(-0.008, 0.012),
			"vy": randf_range(-0.015, -0.004),
			"phase": randf() * TAU,
			"speed": randf_range(1.2, 2.8),
			"sz": 2.0 if randf() < 0.65 else 3.0,
			"warm": randf() < 0.78,
		})

func _init_ceiling_stars() -> void:
	ceiling_stars.clear()
	for i in range(18):
		ceiling_stars.append({
			"nx": randf_range(0.06, 0.82),
			"ny": randf_range(0.02, 0.19),
			"phase": randf() * TAU,
			"speed": randf_range(1.5, 3.6),
			"sz": 2.0 if (i % 3 != 0) else 3.0,
		})

func _init_rain() -> void:
	rain_drops.clear()
	for i in range(56):
		rain_drops.append({
			"nx": randf_range(0.68, 1.02),
			"ny": randf_range(0.04, 0.76),
			"spd": randf_range(0.55, 0.98),
			"len": randf_range(10.0, 19.0),
			"alpha": randf_range(0.36, 0.74),
		})

func _init_steam() -> void:
	steam_puffs.clear()
	# Origin normalized positions matching the counter potion vials & shelf bottles
	var origins: Array[Vector2] = [
		Vector2(0.67, 0.74),
		Vector2(0.71, 0.76),
		Vector2(0.28, 0.45),
		Vector2(0.53, 0.42),
	]
	for i in range(16):
		var o: Vector2 = origins[i % origins.size()]
		steam_puffs.append({
			"ox": o.x + randf_range(-0.018, 0.018),
			"oy": o.y,
			"age": randf(),
			"spd": randf_range(0.26, 0.42),
			"phase": randf() * TAU,
			"cyan": (i % 2 == 0),
		})

func set_day_phase(day_num: int) -> void:
	var cycle: int = (day_num - 1) % 4
	if cycle == 0:
		set_weather(WEATHER_CLEAR)
	elif cycle == 1:
		set_weather(WEATHER_TWILIGHT)
	elif cycle == 2:
		set_weather(WEATHER_RAIN)
	else:
		set_weather(WEATHER_THUNDERSTORM)

func set_weather(weather_id: String) -> void:
	if _weather_initialized and current_weather == weather_id:
		return
	_weather_initialized = true
	current_weather = weather_id
	match current_weather:
		WEATHER_CLEAR:
			window_tint = Color(0.95, 0.64, 0.28, 0.14)
		WEATHER_TWILIGHT:
			window_tint = Color(0.30, 0.40, 0.78, 0.22)
		WEATHER_RAIN:
			window_tint = Color(0.20, 0.46, 0.62, 0.28)
		WEATHER_THUNDERSTORM:
			window_tint = Color(0.12, 0.22, 0.38, 0.42)
			_lightning_cooldown = randf_range(2.2, 4.8)
	_layout_exterior_panes()
	weather_changed.emit(current_weather)
	_redraw_all()

func is_stormy() -> bool:
	return current_weather == WEATHER_THUNDERSTORM

func get_weather_label_ru() -> String:
	match current_weather:
		WEATHER_CLEAR:
			return "Ясный закат"
		WEATHER_TWILIGHT:
			return "Тихие сумерки"
		WEATHER_RAIN:
			return "Грибной дождь"
		WEATHER_THUNDERSTORM:
			return "Гроза"
	return "Закат"

func trigger_lightning_flash() -> void:
	_lightning_alpha = 0.85
	lightning_flashed.emit()

func trigger_window_breeze() -> void:
	if _breeze_tween != null and _breeze_tween.is_valid():
		_breeze_tween.kill()
	_breeze_boost = 1.0
	_window_flash = 0.42
	_breeze_tween = create_tween()
	_breeze_tween.parallel().tween_property(self, "_breeze_boost", 0.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_breeze_tween.parallel().tween_property(self, "_window_flash", 0.0, 0.65).set_ease(Tween.EASE_OUT)
	if current_weather == WEATHER_THUNDERSTORM and _lightning_alpha <= 0.05:
		_lightning_alpha = 0.48

func _process(delta: float) -> void:
	_time += delta

	# Dust motes (stirred gently when window breeze is triggered)
	var breeze_push: float = -0.055 * _breeze_boost
	for m in dust_motes:
		var nx: float = float(m["nx"]) + (float(m["vx"]) + breeze_push + sin(_time * 0.7 + float(m["phase"])) * 0.004) * delta
		var ny: float = float(m["ny"]) + (float(m["vy"]) - 0.014 * _breeze_boost) * delta
		if ny < 0.05:
			ny = 0.85
			nx = randf_range(0.05, 0.95)
		if nx < 0.02:
			nx = 0.96
		elif nx > 0.98:
			nx = 0.04
		m["nx"] = nx
		m["ny"] = ny

	# Rain drops during rain or thunderstorm (in shop_interior_bg texture UV space)
	if current_weather == WEATHER_RAIN or current_weather == WEATHER_THUNDERSTORM:
		var wind_dx: float = (-0.22 if current_weather == WEATHER_THUNDERSTORM else -0.11) - 0.18 * _breeze_boost
		var spd_mult: float = (1.45 if current_weather == WEATHER_THUNDERSTORM else 1.0) + 0.55 * _breeze_boost
		for d in rain_drops:
			var ny: float = float(d["ny"]) + float(d["spd"]) * spd_mult * delta
			var nx: float = float(d["nx"]) + wind_dx * delta
			if ny > 0.76 or nx < 0.67:
				ny = randf_range(0.02, 0.28)
				nx = randf_range(0.69, 1.04)
			d["nx"] = nx
			d["ny"] = ny

	# Periodic lightning in thunderstorm
	if current_weather == WEATHER_THUNDERSTORM:
		_lightning_cooldown -= delta
		if _lightning_cooldown <= 0.0:
			trigger_lightning_flash()
			_lightning_cooldown = randf_range(5.5, 11.0)

	if _lightning_alpha > 0.0:
		_lightning_alpha = maxf(0.0, _lightning_alpha - delta * 3.4)

	# Rising steam from potion bottles
	for s in steam_puffs:
		var age: float = float(s["age"]) + float(s["spd"]) * delta
		if age >= 1.0:
			age = 0.0
		s["age"] = age

	_redraw_all()

func _redraw_all() -> void:
	for pane in _pane_nodes:
		if pane.visible:
			pane.queue_redraw()
	if _custom_pane != null and _custom_pane.visible:
		_custom_pane.queue_redraw()
	if _interior_fx_layer != null:
		_interior_fx_layer.queue_redraw()

func _get_exterior_base_sky_color() -> Color:
	match current_weather:
		WEATHER_CLEAR:
			return Color("#4e5694")
		WEATHER_TWILIGHT:
			return Color("#313a6e")
		WEATHER_RAIN:
			return Color("#273b56")
		WEATHER_THUNDERSTORM:
			return Color("#162338")
	return Color("#424b82")

func _draw_exterior_pane(pane: _ExteriorGlassPane) -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var origin: Vector2 = pane.position

	# When using a custom window frame with transparent glass cutouts, paint the sky gradient behind it
	if pane.draw_opaque_sky:
		var base_sky: Color = _get_exterior_base_sky_color()
		pane.draw_rect(Rect2(Vector2.ZERO, pane.size), base_sky)
		# Subtle horizon glow strip in lower half of window opening
		var horiz_col: Color = base_sky.lightened(0.16)
		horiz_col.a = 0.55
		pane.draw_rect(Rect2(0.0, pane.size.y * 0.52, pane.size.x, pane.size.y * 0.48), horiz_col)

	# 1. Exterior sky tint & swaying outside tree silhouettes (strictly clipped to glass pane)
	if show_window_tint:
		pane.draw_rect(Rect2(Vector2.ZERO, pane.size), window_tint)

		var wind_strength: float = 1.0
		if current_weather == WEATHER_RAIN:
			wind_strength = 2.0
		elif current_weather == WEATHER_THUNDERSTORM:
			wind_strength = 3.4
		wind_strength += _breeze_boost * 2.4
		var sway: float = sin(_time * (1.8 * wind_strength)) * (4.0 * wind_strength)
		var tree_col := Color(0.09, 0.11, 0.18, 0.42 if current_weather == WEATHER_THUNDERSTORM else 0.24)
		var base_pt: Vector2 = _uv_to_local(Vector2(0.735, 0.66)) - origin
		pane.draw_line(base_pt, base_pt + Vector2(14.0 + sway, -46.0), tree_col, 4.0)
		pane.draw_line(base_pt + Vector2(8.0 + sway * 0.6, -24.0), base_pt + Vector2(28.0 + sway * 1.2, -36.0), tree_col, 3.0)
		pane.draw_circle(base_pt + Vector2(15.0 + sway, -48.0), 11.0, tree_col)
		pane.draw_circle(base_pt + Vector2(29.0 + sway * 1.2, -36.0), 8.0, tree_col)

		if _window_flash > 0.01:
			var shift_col := Color(0.74, 0.90, 1.0, _window_flash * 0.42) if (current_weather == WEATHER_RAIN or current_weather == WEATHER_THUNDERSTORM) else Color(1.0, 0.86, 0.56, _window_flash * 0.38)
			pane.draw_rect(Rect2(Vector2.ZERO, pane.size), shift_col)

	# 2. Exterior rain streaks (strictly clipped to this glass pane by clip_contents = true)
	if current_weather == WEATHER_RAIN or current_weather == WEATHER_THUNDERSTORM:
		var rain_col := Color(0.74, 0.88, 1.0, 0.58)
		var dx: float = (-6.0 if current_weather == WEATHER_THUNDERSTORM else -3.0) - 4.0 * _breeze_boost
		for d in rain_drops:
			var world_p1: Vector2 = _uv_to_local(Vector2(float(d["nx"]), float(d["ny"])))
			var p1 := Vector2(floor(world_p1.x - origin.x), floor(world_p1.y - origin.y))
			var p2 := p1 + Vector2(dx, float(d["len"]))
			# Quick reject if completely outside this glass pane
			if p2.y < -4.0 or p1.y > pane.size.y + 4.0 or p1.x < -12.0 or p2.x > pane.size.x + 12.0:
				continue
			var c := rain_col
			c.a = float(d["alpha"])
			pane.draw_line(p1, p2, c, 2.0)

	# 3. Bright exterior lightning flash strictly inside glass panes
	if _lightning_alpha > 0.01:
		pane.draw_rect(Rect2(Vector2.ZERO, pane.size), Color(0.86, 0.95, 1.0, _lightning_alpha * 0.82))

func _draw_interior_fx(canvas: Control) -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return

	# 0. Subtle atmospheric mood grading & cozy dark-fantasy corner vignette
	# (keeps center bright and crisp while framing the shop edges in warm shadow)
	var mood_col := Color(0.06, 0.03, 0.015, 0.08)
	if current_weather == WEATHER_TWILIGHT:
		mood_col = Color(0.05, 0.07, 0.18, 0.14)
	elif current_weather == WEATHER_RAIN:
		mood_col = Color(0.04, 0.09, 0.15, 0.16)
	elif current_weather == WEATHER_THUNDERSTORM:
		mood_col = Color(0.03, 0.06, 0.14, 0.22)
	if current_walls_style == "walls_night_silk" or current_theme_id == "theme_observatory":
		mood_col = mood_col.lerp(Color(0.04, 0.05, 0.18, mood_col.a + 0.04), 0.45)
	elif current_theme_id == "theme_herbalist":
		mood_col = mood_col.lerp(Color(0.05, 0.10, 0.04, mood_col.a), 0.35)
	elif current_theme_id == "theme_capital_study":
		mood_col = mood_col.lerp(Color(0.12, 0.04, 0.04, mood_col.a + 0.02), 0.35)
	canvas.draw_rect(Rect2(Vector2.ZERO, size), mood_col)

	# Soft top & side shadow vignette bands for cozy candlelit depth
	var vig_h: float = size.y * 0.18
	for v in range(4):
		var va: float = 0.09 * (1.0 - float(v) / 4.0)
		canvas.draw_rect(Rect2(0.0, float(v) * (vig_h * 0.25), size.x, vig_h * 0.25), Color(0.03, 0.015, 0.01, va))

	# 1. Soft feathered diagonal window light shafts entering from the bay window
	var shaft_col := Color(1.0, 0.78, 0.40, 0.022)
	if current_weather == WEATHER_TWILIGHT:
		shaft_col = Color(0.62, 0.76, 1.0, 0.020)
	elif current_weather == WEATHER_RAIN:
		shaft_col = Color(0.50, 0.72, 0.88, 0.016)
	elif current_weather == WEATHER_THUNDERSTORM:
		shaft_col = Color(0.55, 0.78, 1.0, 0.014 + _lightning_alpha * 0.05)
	var shaft_sway: float = sin(_time * 0.6) * 5.0 + _breeze_boost * 10.0
	for si in range(3):
		var spread: float = float(si) * 0.032
		var sc: Color = shaft_col
		sc.a = shaft_col.a * (1.0 - float(si) * 0.25)
		var shaft_poly := PackedVector2Array([
			Vector2(size.x * (0.69 - spread), size.y * 0.26),
			Vector2(size.x * (0.87 + spread), size.y * 0.22),
			Vector2(size.x * (0.64 + spread * 1.4) + shaft_sway, size.y * 0.94),
			Vector2(size.x * (0.38 - spread * 1.4) + shaft_sway, size.y * 0.94),
		])
		canvas.draw_colored_polygon(shaft_poly, sc)

	# Stained-glass jewel prism highlights when "Витраж" window layer is equipped
	if current_window_style == "windows_stained":
		var prism_pulse: float = 0.75 + 0.25 * sin(_time * 1.4)
		var prism_cols := [
			Color(1.0, 0.42, 0.36, 0.06 * prism_pulse),
			Color(0.36, 0.78, 1.0, 0.06 * prism_pulse),
			Color(1.0, 0.84, 0.32, 0.06 * prism_pulse),
		]
		for pi in range(prism_cols.size()):
			var pc := Vector2(size.x * (0.50 + float(pi) * 0.075) + shaft_sway * 0.5, size.y * (0.74 + float(pi) * 0.035))
			canvas.draw_circle(pc, 28.0, prism_cols[pi])

	# 2. Silky warm hearth / fireplace flickering bounce light on left wooden floor & wall
	var hearth_flicker: float = 0.84 + 0.12 * sin(_time * 7.8) + 0.06 * sin(_time * 17.3) + 0.03 * sin(_time * 26.5)
	var hearth_boost: float = 1.24 if (current_weather == WEATHER_THUNDERSTORM or current_weather == WEATHER_RAIN) else 1.05
	var hearth_center := Vector2(size.x * 0.06, size.y * 0.80)
	var h_rings := 16
	for i in range(h_rings, 0, -1):
		var frac: float = float(i) / float(h_rings)
		var hc := Color(1.0, 0.54, 0.18, 0.055 * pow(1.0 - frac, 1.7) * hearth_flicker * hearth_boost)
		canvas.draw_circle(hearth_center, 175.0 * frac * hearth_flicker, hc)

	# 3. Soft warm ambient pool over the wooden counter & potion shelf accents
	var counter_flicker: float = 0.90 + 0.10 * sin(_time * 5.6 + 1.2)
	var counter_glow_r: float = 150.0 + float(current_lighting_tier - 1) * 18.0
	var counter_pool_center := Vector2(size.x * 0.46, size.y * 0.90)
	var c_rings := 14
	for ci in range(c_rings, 0, -1):
		var cfrac: float = float(ci) / float(c_rings)
		var ccol := Color(1.0, 0.72, 0.30, 0.032 * pow(1.0 - cfrac, 1.8) * counter_flicker)
		canvas.draw_circle(counter_pool_center, counter_glow_r * cfrac, ccol)

	# Subtle brass specular glint along counter edge when brass inlay countertop is equipped
	if current_countertop_style == "countertop_brass_inlay":
		var glint_x: float = size.x * (0.28 + 0.44 * (0.5 + 0.5 * sin(_time * 1.1)))
		canvas.draw_circle(Vector2(glint_x, size.y * 0.92), 16.0, Color(1.0, 0.88, 0.48, 0.14 * counter_flicker))

	# Twinkling starlight sparkles under the ceiling when "Звёздный купол" or Observatory theme is active
	if current_ceiling_style == "ceiling_star_dome" or current_theme_id == "theme_observatory":
		for st in ceiling_stars:
			var twk: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * float(st["speed"]) + float(st["phase"])))
			var spx: float = floor(float(st["nx"]) * size.x)
			var spy: float = floor(float(st["ny"]) * size.y)
			var ssz: float = float(st["sz"])
			canvas.draw_rect(Rect2(Vector2(spx, spy), Vector2(ssz, ssz)), Color(1.0, 0.93, 0.64, 0.62 * twk))

	# 4. Rising pixel-art steam wisps from glowing potion vials
	for s in steam_puffs:
		var age: float = float(s["age"])
		var px: float = floor((float(s["ox"]) + sin(_time * 2.2 + float(s["phase"]) + age * 4.0) * 0.012) * size.x)
		var py: float = floor((float(s["oy"]) - age * 0.13) * size.y)
		var alpha: float = sin(age * PI) * 0.46
		var col: Color = Color(0.65, 0.96, 1.0, alpha) if bool(s["cyan"]) else Color(1.0, 0.90, 0.68, alpha)
		var sz: float = 3.0 if age < 0.5 else 4.0
		canvas.draw_rect(Rect2(Vector2(px, py), Vector2(sz, sz)), col)

	# 5. Floating candlelit dust motes
	for m in dust_motes:
		var pulse: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * float(m["speed"]) + float(m["phase"])))
		var base_col: Color = Color(1.0, 0.88, 0.56, 0.62 * pulse) if bool(m["warm"]) else Color(0.62, 0.94, 0.98, 0.48 * pulse)
		var px: float = floor(float(m["nx"]) * size.x)
		var py: float = floor(float(m["ny"]) * size.y)
		var sz: float = float(m["sz"])
		canvas.draw_rect(Rect2(Vector2(px, py), Vector2(sz, sz)), base_col)

	# 6. Crisp interior lightning ambience bounce during storms
	if _lightning_alpha > 0.01:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.90, 1.0, _lightning_alpha * 0.18))


class _ExteriorGlassPane extends Control:
	var owner_atmo: ShopAtmosphere
	var draw_opaque_sky: bool = false

	func _draw() -> void:
		if owner_atmo != null:
			owner_atmo._draw_exterior_pane(self)


class _InteriorFxLayer extends Control:
	var owner_atmo: ShopAtmosphere

	func _draw() -> void:
		if owner_atmo != null:
			owner_atmo._draw_interior_fx(self)
