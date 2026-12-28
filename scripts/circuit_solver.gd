class_name CircuitSolver
extends RefCounted

const GRID_SIZE := 4

# Evaluates a 4x4 grid of cells.
# Each cell is either {} (empty) or {"id": String, "rot": int}
# Returns a Dictionary with:
# - active_cells: Array[Vector2i] (all cells powered by a Source)
# - links: Array[Dictionary] ({"from": Vector2i, "to": Vector2i, "powered": bool, "dir": int})
# - packets: Array[Dictionary] (each completed Source->...->Effect signal)
# - paths: Array[Array] (Array of Array[Vector2i] for animated test pulse)
# - props: Dictionary (aggregated semantic properties for customer evaluation)
# - tags: Array[Dictionary] ({"text": String, "color": Color, "kind": String})
static func get_grid_dim(grid: Array) -> int:
	if grid.size() >= 36:
		return 6
	if grid.size() >= 25:
		return 5
	return GRID_SIZE

static func evaluate(grid: Array, is_stormy: bool = false) -> Dictionary:
	var dim: int = get_grid_dim(grid)
	var links: Array[Dictionary] = []
	var powered_set: Dictionary = {}
	var traversed_links: Dictionary = {}
	var packets: Array[Dictionary] = []
	var paths: Array = []

	# 1. Collect all structural links between adjacent cells
	for y in range(dim):
		for x in range(dim):
			var cell: Dictionary = _get_cell(grid, x, y)
			if cell.is_empty():
				continue
			var out_dirs: Array[int] = RuneData.get_output_dirs(String(cell["id"]), int(cell["rot"]))
			for d in out_dirs:
				var vec: Vector2i = RuneData.DIR_VECS[d]
				var nx: int = x + vec.x
				var ny: int = y + vec.y
				if nx < 0 or nx >= dim or ny < 0 or ny >= dim:
					continue
				var ncell: Dictionary = _get_cell(grid, nx, ny)
				if ncell.is_empty():
					continue
				var opp: int = RuneData.opposite_dir(d)
				var in_dirs: Array[int] = RuneData.get_input_dirs(String(ncell["id"]), int(ncell["rot"]))
				if opp in in_dirs:
					links.append({
						"from": Vector2i(x, y),
						"to": Vector2i(nx, ny),
						"dir": d,
						"powered": false,
					})

	# 2. Traverse from every Source cell
	for y in range(dim):
		for x in range(dim):
			var cell: Dictionary = _get_cell(grid, x, y)
			if cell.is_empty():
				continue
			var src_id: String = String(cell["id"])
			var rdata: Dictionary = RuneData.get_rune_by_id(src_id)
			if rdata.is_empty() or String(rdata["category"]) != RuneData.CAT_SOURCE:
				continue
			var start_pos := Vector2i(x, y)
			powered_set[start_pos] = true
			var init_pkt := {
				"source_id": src_id,
				"touch_triggered": src_id == "body_heat",
				"storm_charged": src_id == "storm_charge",
				"moon_powered": src_id == "moonlight",
				"voice_triggered": src_id == "voice_call",
				"periodic": src_id == "time_crystal",
				"motion_triggered": src_id == "motion_spark",
				"thermal_source": src_id == "ember_core",
				"power": 1,
				"silent": false,
				"delayed": false,
				"focused": false,
				"wide": false,
				"repeating": false,
				"gentle": src_id == "moonlight",
				"reflected": false,
				"precise": false,
				"split_signal": false,
				"effect": "",
			}
			_dfs(grid, start_pos, init_pkt, [start_pos], powered_set, traversed_links, packets, paths)

	# 3. Mark links as powered if actually traversed along a flow from a Source
	for i in range(links.size()):
		var lnk: Dictionary = links[i]
		var edge_key := "%d,%d>%d,%d" % [lnk["from"].x, lnk["from"].y, lnk["to"].x, lnk["to"].y]
		if traversed_links.has(edge_key):
			lnk["powered"] = true
			links[i] = lnk

	# 4. Aggregate semantic properties
	var props := {
		"has_source": not powered_set.is_empty(),
		"has_effect": not packets.is_empty(),
		"heat": 0,
		"kinetic": 0,
		"light": 0,
		"sound": 0,
		"water": 0,
		"electric": 0,
		"cold": 0,
		"wind": 0,
		"pull": 0,
		"aroma": 0,
		"illusion": 0,
		"power": 0,
		"focused": false,
		"silent": false,
		"delayed": false,
		"wide": false,
		"repeating": false,
		"gentle": false,
		"reflected": false,
		"precise": false,
		"split_signal": false,
		"touch_triggered": false,
		"storm_charged": false,
		"moon_powered": false,
		"voice_triggered": false,
		"periodic": false,
		"motion_triggered": false,
		"thermal_source": false,
		"loud": false,
		"destructive": false,
		"smoky": false,
		"blinding": false,
	}

	var tags: Array[Dictionary] = []
	var seen_tag_texts: Dictionary = {}

	for pkt in packets:
		var eff: String = String(pkt["effect"])
		var pwr: int = int(pkt["power"])
		var is_silent: bool = bool(pkt["silent"])
		var is_focused: bool = bool(pkt["focused"])
		var is_delayed: bool = bool(pkt["delayed"])
		var is_wide: bool = bool(pkt["wide"])
		var is_repeating: bool = bool(pkt["repeating"])
		var is_gentle: bool = bool(pkt["gentle"])
		var is_reflected: bool = bool(pkt["reflected"])
		var is_precise: bool = bool(pkt["precise"])
		var is_split: bool = bool(pkt["split_signal"])
		var is_touch: bool = bool(pkt["touch_triggered"])
		var is_storm: bool = bool(pkt["storm_charged"])
		var is_moon: bool = bool(pkt["moon_powered"])
		var is_voice: bool = bool(pkt["voice_triggered"])
		var is_periodic: bool = bool(pkt["periodic"])
		var is_motion: bool = bool(pkt["motion_triggered"])
		var is_thermal: bool = bool(pkt["thermal_source"])

		# Source synergies
		if is_storm and (eff == "water" or eff == "lightning"):
			pwr = mini(pwr + 1, 3)
		if is_thermal and eff == "fire":
			pwr = mini(pwr + 1, 3)

		var safe_control: bool = is_gentle or is_precise

		props["power"] = maxi(int(props["power"]), pwr)
		if is_focused:
			props["focused"] = true
		if is_silent:
			props["silent"] = true
		if is_delayed:
			props["delayed"] = true
		if is_wide:
			props["wide"] = true
		if is_repeating:
			props["repeating"] = true
		if is_gentle:
			props["gentle"] = true
		if is_reflected:
			props["reflected"] = true
		if is_precise:
			props["precise"] = true
		if is_split:
			props["split_signal"] = true
		if is_touch:
			props["touch_triggered"] = true
		if is_storm:
			props["storm_charged"] = true
		if is_moon:
			props["moon_powered"] = true
		if is_voice:
			props["voice_triggered"] = true
		if is_periodic:
			props["periodic"] = true
		if is_motion:
			props["motion_triggered"] = true
		if is_thermal:
			props["thermal_source"] = true

		match eff:
			"fire":
				props["heat"] = maxi(int(props["heat"]), pwr)
				if pwr >= 2 and not is_focused and not safe_control and not is_thermal:
					props["destructive"] = true
				if pwr >= 3 and not safe_control:
					props["destructive"] = true
				if pwr >= 2 and not is_silent and not is_gentle and not (is_thermal and pwr == 2):
					props["loud"] = true
				if not is_silent and not is_focused and not safe_control and not is_thermal:
					props["smoky"] = true
				var label := "Огненная вспышка"
				var col := Color("#ff7a45")
				if is_gentle:
					label = "Мягкое тепло"
					col = Color("#f5b878")
				elif is_focused and is_silent:
					label = "Тихий точечный нагрев"
					col = Color("#f5c84c")
				elif is_precise:
					label = "Выверенный жар"
					col = Color("#f5c84c")
				elif is_focused and pwr == 1:
					label = "Точечный нагрев"
					col = Color("#f5c84c")
				elif is_focused and pwr >= 2:
					label = "Режущий жар"
					col = Color("#ff884d")
				elif is_thermal:
					label = "Ровный угольный жар"
					col = Color("#ff8f45")
				elif is_silent:
					label = "Тихий жар без дыма"
					col = Color("#f0b860")
				elif is_wide:
					label = "Огненный веер"
					col = Color("#ff5c38")
				elif pwr >= 2:
					label = "Сильное пламя"
					col = Color("#ff4d4d")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"push":
				props["kinetic"] = maxi(int(props["kinetic"]), pwr)
				if pwr >= 2 and not is_focused and not safe_control:
					props["destructive"] = true
				if pwr >= 2 and not is_silent and not is_gentle:
					props["loud"] = true
				var label := "Толчок"
				var col := Color("#5ce1e6")
				if is_storm and pwr >= 2:
					label = "Грозовой импульс"
					col = Color("#4ecbff")
				elif is_silent and is_focused:
					label = "Бесшумный щелчок"
					col = Color("#6be8b8")
				elif is_gentle:
					label = "Мягкий сдвиг"
					col = Color("#7ae8c8")
				elif is_precise:
					label = "Точный толчок"
					col = Color("#7ad6f0")
				elif is_silent:
					label = "Бесшумный толчок"
					col = Color("#6be8b8")
				elif is_focused:
					label = "Точечный удар"
					col = Color("#5ce1e6")
				elif is_wide:
					label = "Ударная волна"
					col = Color("#4cb8ff")
				elif is_reflected:
					label = "Отражённый толчок"
					col = Color("#78e6d8")
				elif pwr >= 2:
					label = "Мощный импульс"
					col = Color("#ff884d")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"light":
				props["light"] = maxi(int(props["light"]), pwr)
				if pwr >= 2 and not is_focused and not is_silent and not safe_control:
					props["blinding"] = true
				var label := "Ровный свет"
				var col := Color("#ffe27a")
				if is_moon:
					label = "Лунное сияние"
					col = Color("#c4e0ff")
				elif is_reflected:
					label = "Отражённый луч"
					col = Color("#ffe885")
				elif is_focused:
					label = "Узкий луч света"
					col = Color("#ffe27a")
				elif is_wide and not bool(props["blinding"]):
					label = "Рассеянный свет"
					col = Color("#f5e396")
				elif is_silent or is_gentle:
					label = "Мягкое свечение"
					col = Color("#d9e8a8")
				elif pwr >= 2:
					label = "Ослепляющая вспышка"
					col = Color("#ffd15c")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"sound":
				if is_silent:
					_add_tag(tags, seen_tag_texts, "Заглушённый шёпот", Color("#9bb8c9"), "effect")
				else:
					props["sound"] = maxi(int(props["sound"]), pwr)
					if not is_gentle:
						props["loud"] = true
					var label := "Звуковой сигнал"
					var col := Color("#f5a642")
					if is_gentle:
						label = "Мягкий перезвон"
						col = Color("#d6c278")
					elif is_periodic or is_repeating:
						label = "Ритмичный звон"
						col = Color("#f5b642")
					elif (is_touch or is_motion) and pwr >= 2:
						label = "Громкая сигнализация"
						col = Color("#ff9f43")
					elif is_touch:
						label = "Тревога от касания"
						col = Color("#f5a642")
					elif is_motion:
						label = "Тревога от движения"
						col = Color("#ff9f43")
					elif is_reflected:
						label = "Гулкое эхо"
						col = Color("#f0b868")
					elif pwr >= 2:
						label = "Оглушительный звон"
						col = Color("#ff7a45")
					_add_tag(tags, seen_tag_texts, label, col, "effect")

			"water":
				props["water"] = maxi(int(props["water"]), pwr)
				if pwr >= 3 and not safe_control and not is_focused:
					props["destructive"] = true
				var label := "Поток воды"
				var col := Color("#38c6ff")
				if is_storm:
					label = "Грозовой ливень"
					col = Color("#38a8ff")
				elif is_gentle or is_silent:
					label = "Мягкая роса"
					col = Color("#7ae0ff")
				elif is_focused or is_precise:
					label = "Точечная струя"
					col = Color("#4cd4ff")
				elif is_wide:
					label = "Широкий дождь"
					col = Color("#48b8ff")
				elif is_periodic or is_repeating:
					label = "Мерный полив"
					col = Color("#5cd6f0")
				elif pwr >= 2:
					label = "Сильный ливень"
					col = Color("#2e9bff")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"lightning":
				props["electric"] = maxi(int(props["electric"]), pwr)
				if pwr >= 2 and not safe_control and not is_focused:
					props["destructive"] = true
				if not is_silent and not is_gentle:
					props["loud"] = true
				if pwr >= 2 and not is_silent and not is_gentle:
					props["blinding"] = true
				var label := "Электрическая искра"
				var col := Color("#d9ff4d")
				if is_storm:
					label = "Грозовой разряд"
					col = Color("#b8ff38")
				elif is_precise or is_focused:
					label = "Точный разряд"
					col = Color("#c8f566")
				elif is_gentle:
					label = "Лёгкий заряд"
					col = Color("#b8e880")
				elif is_silent:
					label = "Тихая дуга"
					col = Color("#a8e6b8")
				elif is_wide:
					label = "Цепная молния"
					col = Color("#e0ff5c")
				elif pwr >= 2:
					label = "Мощная молния"
					col = Color("#ffe838")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"ice":
				props["cold"] = maxi(int(props["cold"]), pwr)
				if pwr >= 3 and not safe_control:
					props["destructive"] = true
				var label := "Морозный холод"
				var col := Color("#99e6ff")
				if is_focused or is_precise:
					label = "Точечный лёд"
					col = Color("#8ce0ff")
				elif is_gentle or is_moon:
					label = "Лёгкая прохлада"
					col = Color("#bceeff")
				elif is_wide:
					label = "Ледяной покров"
					col = Color("#78d4ff")
				elif is_periodic or is_repeating:
					label = "Ровная стужа"
					col = Color("#94e0fa")
				elif pwr >= 2:
					label = "Глубокая заморозка"
					col = Color("#66ccff")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"wind":
				props["wind"] = maxi(int(props["wind"]), pwr)
				if pwr >= 3 and not safe_control:
					props["destructive"] = true
				if pwr >= 2 and not is_silent and not is_gentle:
					props["loud"] = true
				var label := "Порыв ветра"
				var col := Color("#9ef5e6")
				if is_gentle or is_silent:
					label = "Мягкий ветер"
					col = Color("#a8f2d8")
				elif is_thermal:
					label = "Тёплый обдув"
					col = Color("#f0c888")
				elif is_focused or is_precise:
					label = "Направленный поток"
					col = Color("#7ce8dc")
				elif is_wide:
					label = "Широкий ветер"
					col = Color("#88ebde")
				elif is_periodic or is_repeating:
					label = "Мерный бриз"
					col = Color("#a0f0e0")
				elif pwr >= 2:
					label = "Шквальный вихрь"
					col = Color("#68e0d8")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"pull":
				props["pull"] = maxi(int(props["pull"]), pwr)
				if pwr >= 3 and not safe_control:
					props["destructive"] = true
				var label := "Притяжение"
				var col := Color("#e070ff")
				if is_silent:
					label = "Бесшумное притяжение"
					col = Color("#c898f5")
				elif is_focused or is_precise:
					label = "Точный магнит"
					col = Color("#d884ff")
				elif is_gentle:
					label = "Бережный захват"
					col = Color("#d8a6f0")
				elif is_wide:
					label = "Широкое притяжение"
					col = Color("#cc66ff")
				elif pwr >= 2:
					label = "Сильный магнит"
					col = Color("#eb5cff")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"aroma":
				props["aroma"] = maxi(int(props["aroma"]), pwr)
				var label := "Травяной аромат"
				var col := Color("#e89cc8")
				if is_periodic or is_repeating:
					label = "Периодический аромат"
					col = Color("#eba8d0")
				elif is_wide:
					label = "Облако благоухания"
					col = Color("#f098cc")
				elif is_gentle or is_moon:
					label = "Тонкое благоухание"
					col = Color("#e8b8d8")
				elif is_thermal:
					label = "Тёплое благовоние"
					col = Color("#f0a890")
				elif pwr >= 2:
					label = "Насыщенный аромат"
					col = Color("#ff88c8")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

			"illusion":
				props["illusion"] = maxi(int(props["illusion"]), pwr)
				var label := "Зрительный мираж"
				var col := Color("#a88cff")
				if is_reflected:
					label = "Зеркальный мираж"
					col = Color("#b89eff")
				elif is_silent or is_gentle:
					label = "Тихая иллюзия"
					col = Color("#b8a8f0")
				elif is_wide:
					label = "Объёмный фантом"
					col = Color("#9878ff")
				elif is_periodic or is_repeating:
					label = "Мерцающий призрак"
					col = Color("#b094ff")
				elif pwr >= 2:
					label = "Живой фантом"
					col = Color("#c478ff")
				_add_tag(tags, seen_tag_texts, label, col, "effect")

	# Add contextual trigger/modifier/warning tags
	if bool(props["has_effect"]):
		if is_stormy and (int(props["water"]) >= 1 or int(props["electric"]) >= 1 or bool(props["storm_charged"])):
			_add_tag(tags, seen_tag_texts, "⛈ Грозовое усиление", Color("#5ae8ff"), "bonus")
		if bool(props["touch_triggered"]):
			_add_tag(tags, seen_tag_texts, "От прикосновения", Color("#ffb35c"), "trigger")
		if bool(props["voice_triggered"]):
			_add_tag(tags, seen_tag_texts, "По голосу", Color("#42f2d2"), "trigger")
		if bool(props["motion_triggered"]):
			_add_tag(tags, seen_tag_texts, "На движение", Color("#66e0ff"), "trigger")
		if bool(props["periodic"]):
			_add_tag(tags, seen_tag_texts, "Циклично", Color("#63e6e2"), "trigger")
		if bool(props["delayed"]):
			_add_tag(tags, seen_tag_texts, "Задержка 5 сек.", Color("#e8c86a"), "modifier")
		if bool(props["repeating"]):
			_add_tag(tags, seen_tag_texts, "Повтор импульса", Color("#f5b642"), "modifier")
		if bool(props["split_signal"]):
			_add_tag(tags, seen_tag_texts, "Двойной поток", Color("#ffdf5e"), "modifier")
		if bool(props["destructive"]):
			_add_tag(tags, seen_tag_texts, "Опасно!", Color("#ff5959"), "warning")
		if bool(props["smoky"]):
			_add_tag(tags, seen_tag_texts, "Дымит", Color("#d99a6c"), "warning")
		if bool(props["loud"]):
			_add_tag(tags, seen_tag_texts, "Шумно", Color("#f59e42"), "warning")
		if bool(props["blinding"]):
			_add_tag(tags, seen_tag_texts, "Слепит глаза", Color("#ffe066"), "warning")

	var active_cells: Array[Vector2i] = []
	for k in powered_set.keys():
		active_cells.append(k)

	return {
		"active_cells": active_cells,
		"links": links,
		"packets": packets,
		"paths": paths,
		"props": props,
		"tags": tags,
	}

const MAX_DFS_PACKETS := 64

static func _dfs(
	grid: Array,
	pos: Vector2i,
	pkt: Dictionary,
	path: Array,
	powered_set: Dictionary,
	traversed_links: Dictionary,
	packets: Array[Dictionary],
	paths: Array
) -> void:
	if packets.size() >= MAX_DFS_PACKETS:
		return
	var cell: Dictionary = _get_cell(grid, pos.x, pos.y)
	if cell.is_empty():
		return
	var out_dirs: Array[int] = RuneData.get_output_dirs(String(cell["id"]), int(cell["rot"]))
	var dim: int = get_grid_dim(grid)
	for d in out_dirs:
		if packets.size() >= MAX_DFS_PACKETS:
			return
		var vec: Vector2i = RuneData.DIR_VECS[d]
		var npos: Vector2i = pos + vec
		if npos.x < 0 or npos.x >= dim or npos.y < 0 or npos.y >= dim:
			continue
		if npos in path:
			continue
		var ncell: Dictionary = _get_cell(grid, npos.x, npos.y)
		if ncell.is_empty():
			continue
		var opp: int = RuneData.opposite_dir(d)
		var in_dirs: Array[int] = RuneData.get_input_dirs(String(ncell["id"]), int(ncell["rot"]))
		if not (opp in in_dirs):
			continue

		var nid: String = String(ncell["id"])
		var nrdata: Dictionary = RuneData.get_rune_by_id(nid)
		if nrdata.is_empty():
			continue

		powered_set[npos] = true
		var edge_key := "%d,%d>%d,%d" % [pos.x, pos.y, npos.x, npos.y]
		traversed_links[edge_key] = true
		var next_pkt: Dictionary = pkt.duplicate(true)
		var ncat: String = String(nrdata["category"])
		var next_path: Array = path.duplicate()
		next_path.append(npos)

		if ncat == RuneData.CAT_MODIFIER:
			match nid:
				"amplify":
					next_pkt["power"] = mini(int(next_pkt["power"]) + 1, 3)
				"silence":
					next_pkt["silent"] = true
				"delay":
					next_pkt["delayed"] = true
				"focus":
					next_pkt["focused"] = true
				"scatter":
					next_pkt["wide"] = true
				"repeat":
					next_pkt["repeating"] = true
				"gentleness":
					next_pkt["gentle"] = true
				"reflect":
					next_pkt["reflected"] = true
				"cold_calc":
					next_pkt["precise"] = true
				"split":
					next_pkt["split_signal"] = true
			_dfs(grid, npos, next_pkt, next_path, powered_set, traversed_links, packets, paths)
		elif ncat == RuneData.CAT_EFFECT:
			next_pkt["effect"] = nid
			packets.append(next_pkt)
			paths.append(next_path)

static func _get_cell(grid: Array, x: int, y: int) -> Dictionary:
	var dim: int = get_grid_dim(grid)
	var idx: int = y * dim + x
	if idx < 0 or idx >= grid.size():
		return {}
	return grid[idx]

static func _add_tag(tags: Array[Dictionary], seen: Dictionary, text: String, color: Color, kind: String) -> void:
	if seen.has(text):
		return
	seen[text] = true
	tags.append({"text": text, "color": color, "kind": kind})

# Suggests a smart initial rotation when placing a rune at (x, y)
static func suggest_rotation(grid: Array, x: int, y: int, rune_id: String) -> int:
	var dim: int = get_grid_dim(grid)
	var rdata: Dictionary = RuneData.get_rune_by_id(rune_id)
	if rdata.is_empty():
		return 0
	var cat: String = String(rdata["category"])
	if cat == RuneData.CAT_EFFECT:
		return 0
	# Prefer pointing toward an adjacent Modifier or Effect that accepts input from us
	var order := [RuneData.DIR_E, RuneData.DIR_S, RuneData.DIR_W, RuneData.DIR_N]
	for rot_candidate in order:
		var out_dirs: Array[int] = RuneData.get_output_dirs(rune_id, rot_candidate)
		for d in out_dirs:
			var vec: Vector2i = RuneData.DIR_VECS[d]
			var nx: int = x + vec.x
			var ny: int = y + vec.y
			if nx < 0 or nx >= dim or ny < 0 or ny >= dim:
				continue
			var ncell: Dictionary = _get_cell(grid, nx, ny)
			if ncell.is_empty():
				continue
			var nr: Dictionary = RuneData.get_rune_by_id(String(ncell["id"]))
			if nr.is_empty():
				continue
			var ncat: String = String(nr["category"])
			if ncat == RuneData.CAT_MODIFIER or ncat == RuneData.CAT_EFFECT:
				var opp: int = RuneData.opposite_dir(d)
				if opp in RuneData.get_input_dirs(String(ncell["id"]), int(ncell["rot"])):
					return rot_candidate
	# Avoid pointing off the right edge if placed in last column
	if x == dim - 1:
		return RuneData.DIR_S if y < dim - 1 else RuneData.DIR_W
	return RuneData.DIR_E

# Preset serialization helpers for saving/loading scroll layouts
static func serialize_grid(grid: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(grid.size()):
		var cell: Dictionary = grid[i]
		if cell.is_empty():
			out.append({})
		else:
			out.append({"id": String(cell["id"]), "rot": int(cell["rot"])})
	return out

static func deserialize_grid(data: Array, target_dim: int = 4) -> Array:
	var total: int = target_dim * target_dim
	var grid: Array = []
	grid.resize(total)
	for i in range(total):
		grid[i] = {}
		if i < data.size() and data[i] is Dictionary:
			var entry: Dictionary = data[i]
			if entry.has("id") and not RuneData.get_rune_by_id(String(entry["id"])).is_empty():
				grid[i] = {"id": String(entry["id"]), "rot": posmod(int(entry.get("rot", 0)), 4)}
	return grid
