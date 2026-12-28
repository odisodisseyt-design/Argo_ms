class_name ShopWorldAnimator
extends Control

# Animates the right-side shop door opening/closing with outside light spill,
# the hanging brass door bell swinging with AnimationPlayer + chime sparkles,
# and draws a cozy warm hearth/stove nook on the left where the cat hides during thunderstorms.

signal door_tapped()
signal door_bell_tapped()

var _door_light: ColorRect
var _door_panel: ColorRect
var _door_btn: Button
var _bell_pivot: Control
var _bell_sprite: TextureRect
var _bell_btn: Button
var _bell_anim: AnimationPlayer
var _bell_sparks: CPUParticles2D
var _hearth_nook: Control
var _door_tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_world_elements()

func _build_world_elements() -> void:
	# 1. Subtle warm stone hearth/stove nook tucked near the left wall (for cat thunderstorm shelter)
	_hearth_nook = _HearthNookDraw.new()
	_hearth_nook.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hearth_nook.offset_left = 4
	_hearth_nook.offset_right = 116
	_hearth_nook.offset_top = -126
	_hearth_nook.offset_bottom = -38
	_hearth_nook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hearth_nook)

	# 2. Door opening light spill & swinging door leaf overlay (aligned to right doorway in shop_interior_bg)
	_door_light = ColorRect.new()
	_door_light.anchor_left = 0.872
	_door_light.anchor_right = 0.985
	_door_light.anchor_top = 0.25
	_door_light.anchor_bottom = 0.92
	_door_light.color = Color(0.62, 0.78, 1.0, 0.0)
	_door_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_door_light)

	_door_panel = ColorRect.new()
	_door_panel.anchor_left = 0.872
	_door_panel.anchor_right = 0.985
	_door_panel.anchor_top = 0.25
	_door_panel.anchor_bottom = 0.92
	_door_panel.color = Color(0.24, 0.13, 0.08, 0.0)
	_door_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_door_panel)

	# Interactive shop door hotspot (tapping creaks door open briefly with breeze/light)
	_door_btn = Button.new()
	_door_btn.flat = true
	_door_btn.focus_mode = Control.FOCUS_NONE
	_door_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_door_btn.anchor_left = 0.872
	_door_btn.anchor_right = 0.988
	_door_btn.anchor_top = 0.30
	_door_btn.anchor_bottom = 0.88
	var empty_sb := StyleBoxEmpty.new()
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 0.86, 0.55, 0.10)
	hover_sb.set_corner_radius_all(4)
	_door_btn.add_theme_stylebox_override("normal", empty_sb)
	_door_btn.add_theme_stylebox_override("hover", hover_sb)
	_door_btn.add_theme_stylebox_override("pressed", hover_sb)
	_door_btn.pressed.connect(func() -> void:
		if get_viewport().gui_is_dragging():
			return
		SaveManager.trigger_haptic(16)
		door_tapped.emit()
	)
	add_child(_door_btn)

	# 3. Hanging brass shop door bell mounted above the door
	_bell_pivot = Control.new()
	_bell_pivot.anchor_left = 0.905
	_bell_pivot.anchor_right = 0.905
	_bell_pivot.anchor_top = 0.20
	_bell_pivot.anchor_bottom = 0.20
	_bell_pivot.offset_left = -24
	_bell_pivot.offset_right = 24
	_bell_pivot.offset_top = -6
	_bell_pivot.offset_bottom = 44
	_bell_pivot.pivot_offset = Vector2(24, 4)
	_bell_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bell_pivot)

	_bell_sprite = TextureRect.new()
	_bell_sprite.texture = UITheme.get_sheet_cell("res://assets/sprites/scroll_vfx_props_4x1.png", 4, 3)
	_bell_sprite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bell_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bell_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bell_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bell_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell_pivot.add_child(_bell_sprite)

	_bell_btn = Button.new()
	_bell_btn.flat = true
	_bell_btn.focus_mode = Control.FOCUS_NONE
	_bell_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_bell_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bell_btn.add_theme_stylebox_override("normal", empty_sb)
	_bell_btn.add_theme_stylebox_override("hover", empty_sb)
	_bell_btn.add_theme_stylebox_override("pressed", empty_sb)
	_bell_btn.mouse_entered.connect(func() -> void:
		_bell_sprite.modulate = Color(1.18, 1.14, 1.0, 1.0)
	)
	_bell_btn.mouse_exited.connect(func() -> void:
		_bell_sprite.modulate = Color(1, 1, 1, 1)
	)
	_bell_btn.pressed.connect(func() -> void:
		if get_viewport().gui_is_dragging():
			return
		play_bell_ring()
		SaveManager.trigger_haptic(18)
		door_bell_tapped.emit()
	)
	_bell_pivot.add_child(_bell_btn)

	_bell_sparks = CPUParticles2D.new()
	_bell_sparks.position = Vector2(24, 26)
	_bell_sparks.emitting = false
	_bell_sparks.one_shot = true
	_bell_sparks.amount = 10
	_bell_sparks.lifetime = 0.55
	_bell_sparks.explosiveness = 0.85
	_bell_sparks.direction = Vector2(0, 1)
	_bell_sparks.spread = 150.0
	_bell_sparks.initial_velocity_min = 24.0
	_bell_sparks.initial_velocity_max = 62.0
	_bell_sparks.gravity = Vector2(0, 28)
	_bell_sparks.scale_amount_min = 2.5
	_bell_sparks.scale_amount_max = 4.5
	_bell_sparks.color = UITheme.COL_GOLD
	_bell_pivot.add_child(_bell_sparks)

	# Build AnimationPlayer for brass bell swinging
	_bell_anim = AnimationPlayer.new()
	_bell_pivot.add_child(_bell_anim)
	var lib := AnimationLibrary.new()
	var swing := Animation.new()
	swing.length = 1.25
	var tr: int = swing.add_track(Animation.TYPE_VALUE)
	swing.track_set_path(tr, NodePath(".:rotation"))
	swing.track_insert_key(tr, 0.0, 0.0)
	swing.track_insert_key(tr, 0.14, 0.42)
	swing.track_insert_key(tr, 0.34, -0.36)
	swing.track_insert_key(tr, 0.54, 0.24)
	swing.track_insert_key(tr, 0.74, -0.15)
	swing.track_insert_key(tr, 0.94, 0.08)
	swing.track_insert_key(tr, 1.25, 0.0)
	lib.add_animation("ring", swing)
	_bell_anim.add_animation_library("", lib)

func play_bell_ring() -> void:
	if _bell_anim != null:
		_bell_anim.stop()
		_bell_anim.play("ring")
	if _bell_sparks != null:
		_bell_sparks.restart()
		_bell_sparks.emitting = true

func play_door_peek(is_stormy: bool = false) -> void:
	play_bell_ring()
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	var outside_col := Color(0.55, 0.76, 1.0, 0.34) if is_stormy else Color(1.0, 0.82, 0.50, 0.30)
	_door_light.color = Color(outside_col.r, outside_col.g, outside_col.b, 0.0)
	_door_panel.color = Color(0.18, 0.10, 0.06, 0.0)
	_door_panel.scale = Vector2(1.0, 1.0)
	_door_panel.pivot_offset = Vector2(_door_panel.size.x, _door_panel.size.y * 0.5)

	_door_tween = create_tween()
	_door_tween.parallel().tween_property(_door_light, "color:a", outside_col.a, 0.18).set_ease(Tween.EASE_OUT)
	_door_tween.parallel().tween_property(_door_panel, "color:a", 0.36, 0.16)
	_door_tween.parallel().tween_property(_door_panel, "scale:x", 0.62, 0.20).set_ease(Tween.EASE_OUT)
	_door_tween.tween_interval(0.24)
	_door_tween.parallel().tween_property(_door_light, "color:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	_door_tween.parallel().tween_property(_door_panel, "scale:x", 1.0, 0.28).set_ease(Tween.EASE_IN)
	_door_tween.parallel().tween_property(_door_panel, "color:a", 0.0, 0.28)

func play_door_open_close(is_stormy: bool = false) -> void:
	play_bell_ring()
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	var outside_col := Color(0.55, 0.76, 1.0, 0.45) if is_stormy else Color(1.0, 0.80, 0.48, 0.38)
	_door_light.color = Color(outside_col.r, outside_col.g, outside_col.b, 0.0)
	_door_panel.color = Color(0.18, 0.10, 0.06, 0.0)
	_door_panel.scale = Vector2(1.0, 1.0)
	_door_panel.pivot_offset = Vector2(_door_panel.size.x, _door_panel.size.y * 0.5)

	_door_tween = create_tween()
	# Door swings inward/open
	_door_tween.parallel().tween_property(_door_light, "color:a", outside_col.a, 0.28).set_ease(Tween.EASE_OUT)
	_door_tween.parallel().tween_property(_door_panel, "color:a", 0.52, 0.22)
	_door_tween.parallel().tween_property(_door_panel, "scale:x", 0.22, 0.32).set_ease(Tween.EASE_OUT)
	# Hold open while customer steps through
	_door_tween.tween_interval(0.55)
	# Door closes back
	_door_tween.parallel().tween_property(_door_light, "color:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	_door_tween.parallel().tween_property(_door_panel, "scale:x", 1.0, 0.35).set_ease(Tween.EASE_IN)
	_door_tween.parallel().tween_property(_door_panel, "color:a", 0.0, 0.35)


class _HearthNookDraw extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if size.x < 10 or size.y < 10:
			return
		var w: float = size.x
		var h: float = size.y
		# Cozy low stone stove/hearth arch tucked on the left edge
		draw_rect(Rect2(0, 6, w * 0.82, h - 6), Color("#3c2a21"))
		draw_rect(Rect2(0, 6, w * 0.82, 5), Color("#634636"))
		draw_rect(Rect2(0, 6, w * 0.82, h - 6), Color("#1e130e"), false, 2.0)
		# Warm dark recessed shelter under the stove
		var arch := Rect2(8, 22, w * 0.64, h - 24)
		draw_rect(arch, Color("#170c08"))
		# Flickering ember glow inside the hearth top slit
		var flick: float = 0.72 + 0.28 * sin(_t * 9.2)
		draw_rect(Rect2(14, 14, w * 0.50, 5), Color(1.0, 0.56, 0.16, 0.85 * flick))
		draw_rect(Rect2(12, 24, w * 0.54, 10), Color(1.0, 0.45, 0.12, 0.18 * flick))
