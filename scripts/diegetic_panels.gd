class_name DiegeticPanels
extends RefCounted

# Custom tactile diegetic Control classes for wood signboards with brass rivets,
# foreground shop counter planks, parchment speech bubbles with tails, and velvet drawers.


class CarvedSignboard extends Control:
	var wood_base: Color = Color("#4a2d1b")
	var wood_dark: Color = Color("#26150c")
	var wood_hi: Color = Color("#6b4428")
	var brass_col: Color = Color("#d4a24c")
	var brass_hi: Color = Color("#ffe08c")
	var brass_dark: Color = Color("#6e4c1d")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if r.size.x < 8 or r.size.y < 8:
			return
		# Outer dark frame
		draw_rect(r, wood_dark)
		# Main carved wood body
		var inner := r.grow(-3)
		draw_rect(inner, wood_base)
		# Top bevel highlight & bottom shadow
		draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, 3), wood_hi)
		draw_rect(Rect2(inner.position.x, inner.end.y - 4, inner.size.x, 4), Color("#331d11"))
		# Subtle horizontal wood grain streaks
		var grain_ys: Array[float] = [0.24, 0.48, 0.72]
		for gy in grain_ys:
			var y_pos: float = floor(r.size.y * gy)
			draw_line(Vector2(8, y_pos), Vector2(r.size.x - 8, y_pos), Color(0.18, 0.09, 0.05, 0.35), 2.0)
		# Inner carved brass trim line
		draw_rect(r.grow(-5), Color(brass_col.r, brass_col.g, brass_col.b, 0.45), false, 1.5)
		# Four corner brass rivets
		var pad: float = 11.0
		var rivets: Array[Vector2] = [
			Vector2(pad, pad),
			Vector2(r.size.x - pad, pad),
			Vector2(pad, r.size.y - pad),
			Vector2(r.size.x - pad, r.size.y - pad),
		]
		for pt in rivets:
			draw_circle(pt + Vector2(1, 1), 4.5, brass_dark)
			draw_circle(pt, 4.0, brass_col)
			draw_circle(pt + Vector2(-1, -1), 1.6, brass_hi)


class WoodenCounterEdge extends Control:
	var _tex_rect: TextureRect
	var _style_id: String = "countertop_worn_oak"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		_tex_rect = TextureRect.new()
		_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tex_rect.offset_top = 3
		_tex_rect.offset_bottom = -3
		_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tex_rect)
		set_countertop_style(_style_id)

	func set_countertop_style(style_id: String) -> void:
		_style_id = style_id
		if _tex_rect == null:
			return
		var path: String = InteriorLayers.get_texture_path(style_id)
		if not path.is_empty() and ResourceLoader.exists(path):
			_tex_rect.texture = load(path)
			_tex_rect.visible = true
		else:
			_tex_rect.texture = null
			_tex_rect.visible = false
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 4 or h < 4:
			return
		# Soft contact shadow cast onto shop floor behind counter
		draw_rect(Rect2(0, 0, w, 4), Color(0.05, 0.02, 0.01, 0.62))
		# Fallback painted wood when texture is not loaded
		if _tex_rect == null or not _tex_rect.visible:
			draw_rect(Rect2(0, 3, w, 3), Color("#8a5c38"))
			draw_rect(Rect2(0, 6, w, h * 0.52), Color("#633d24"))
			draw_line(Vector2(0, 12), Vector2(w, 12), Color(0.28, 0.15, 0.08, 0.45), 2.0)
			draw_line(Vector2(40, 20), Vector2(w - 60, 20), Color(0.49, 0.30, 0.18, 0.4), 2.0)
			var lip_y: float = floor(h * 0.58)
			draw_rect(Rect2(0, lip_y, w, 3), Color("#996942"))
			draw_rect(Rect2(0, lip_y + 3, w, h - lip_y - 6), Color("#3d2314"))
		# Deep shadow edge seamlessly transitioning into the workbench below
		draw_rect(Rect2(0, h - 4, w, 4), Color("#1b0f09"))



class SpeechBubbleFrame extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 24 or h < 24:
			return
		# Soft drop shadow
		var shadow_rect := Rect2(Vector2(3, 4), Vector2(w - 3, h - 4))
		draw_rect(shadow_rect, Color(0.06, 0.03, 0.02, 0.48))

		# Aged parchment body
		var body := Rect2(Vector2(0, 0), Vector2(w - 2, h - 2))
		draw_rect(body, Color("#ead6b0"))
		# Subtle inner darker warm edge
		draw_rect(body.grow(-2), Color("#d7bc8e"), false, 3.0)
		# Crisp ink outline
		draw_rect(body, Color("#573720"), false, 2.5)

		# Small corner parchment pin dots
		var pin_col := Color("#997349")
		for p in [Vector2(9, 9), Vector2(w - 11, 9), Vector2(9, h - 11), Vector2(w - 11, h - 11)]:
			draw_circle(p, 2.2, pin_col)

		# Left-pointing speech tail toward customer
		var ty: float = clampf(h * 0.42, 30.0, h - 30.0)
		var tail_outer := PackedVector2Array([
			Vector2(2, ty - 11),
			Vector2(-15, ty + 1),
			Vector2(2, ty + 13),
		])
		var tail_inner := PackedVector2Array([
			Vector2(4, ty - 8),
			Vector2(-11, ty + 1),
			Vector2(4, ty + 10),
		])
		draw_colored_polygon(tail_outer, Color("#573720"))
		draw_colored_polygon(tail_inner, Color("#ead6b0"))


class VelvetDrawerFrame extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 12 or h < 12:
			return
		# Outer mahogany drawer casing
		draw_rect(Rect2(0, 0, w, h), Color("#23130c"))
		draw_rect(Rect2(0, 0, w, 4), Color("#7d5232"))
		draw_rect(Rect2(3, 4, w - 6, h - 7), Color("#3b2216"))
		# Subtle brass drawer corner accents
		draw_rect(Rect2(6, 7, 10, 4), Color("#c89848"))
		draw_rect(Rect2(w - 16, 7, 10, 4), Color("#c89848"))
		# Inner dark velvet recess lining
		var inner := Rect2(8, 8, w - 16, h - 16)
		draw_rect(inner, Color("#1a1218"))
		# Velvet top inner shadow for depth
		draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, 6), Color(0.05, 0.03, 0.05, 0.72))
		# Soft velvet inner trim
		draw_rect(inner, Color("#5c3a28"), false, 2.0)
