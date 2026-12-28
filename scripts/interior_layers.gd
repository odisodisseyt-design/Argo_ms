class_name InteriorLayers
extends RefCounted

# Modular 5-layer architectural customization catalog for the shop interior:
# 1. walls      — Стены
# 2. ceiling    — Потолок и балки
# 3. windows    — Окна и дверь
# 4. cabinets   — Шкафы и полки
# 5. countertop — Столешница прилавка
# All UI strings are in Russian.

const LAYER_WALLS := "walls"
const LAYER_CEILING := "ceiling"
const LAYER_WINDOWS := "windows"
const LAYER_CABINETS := "cabinets"
const LAYER_COUNTERTOP := "countertop"

const DEFAULT_EQUIPPED := {
	LAYER_WALLS: "walls_warm_wood",
	LAYER_CEILING: "ceiling_rough_beams",
	LAYER_WINDOWS: "windows_standard",
	LAYER_CABINETS: "cabinets_simple",
	LAYER_COUNTERTOP: "countertop_worn_oak",
}

const DEFAULT_OWNED := {
	"walls_warm_wood": true,
	"ceiling_rough_beams": true,
	"windows_standard": true,
	"cabinets_simple": true,
	"countertop_worn_oak": true,
}

static func make_default_equipped() -> Dictionary:
	return DEFAULT_EQUIPPED.duplicate(true)

static func make_default_owned() -> Dictionary:
	return DEFAULT_OWNED.duplicate(true)

static func get_categories() -> Array[Dictionary]:
	return [
		{"id": LAYER_WALLS, "short": "Стены", "title": "Стены"},
		{"id": LAYER_CEILING, "short": "Потолок", "title": "Потолок и балки"},
		{"id": LAYER_WINDOWS, "short": "Окна", "title": "Окна и дверь"},
		{"id": LAYER_CABINETS, "short": "Шкафы", "title": "Шкафы и полки"},
		{"id": LAYER_COUNTERTOP, "short": "Прилавок", "title": "Столешница прилавка"},
	]

static func get_all_styles() -> Array[Dictionary]:
	return [
		# 1. Стены (Walls)
		{
			"id": "walls_warm_wood",
			"layer": LAYER_WALLS,
			"name": "Тёплое дерево",
			"price": 0,
			"is_default": true,
			"desc": "Уютная обшивка из медовых деревянных досок и тёплых панелей.",
			"texture": "res://assets/interior/walls_warm_wood.png",
			"icon": "res://assets/interior/icons/walls_warm_wood.png",
		},
		{
			"id": "walls_stone",
			"layer": LAYER_WALLS,
			"name": "Каменная кладка",
			"price": 110,
			"is_default": false,
			"desc": "Старинная кладка из тёсаного камня с мягкими отблесками свечей.",
			"texture": "",
			"icon": "res://assets/interior/icons/walls_stone.png",
		},
		{
			"id": "walls_carved_oak",
			"layer": LAYER_WALLS,
			"name": "Резной дуб",
			"price": 175,
			"is_default": false,
			"desc": "Благородные тёмно-дубовые панели с резными филёнками и позолотой.",
			"texture": "res://assets/interior/walls_carved_oak.png",
			"icon": "res://assets/interior/icons/walls_carved_oak.png",
		},
		{
			"id": "walls_night_silk",
			"layer": LAYER_WALLS,
			"name": "Ночной шёлк",
			"price": 240,
			"is_default": false,
			"desc": "Глубокие индиговые обои из ночного шёлка с тонким золотым узором.",
			"texture": "res://assets/interior/walls_night_silk.png",
			"icon": "res://assets/interior/icons/walls_night_silk.png",
		},

		# 2. Потолок и балки (Ceiling & Beams)
		{
			"id": "ceiling_rough_beams",
			"layer": LAYER_CEILING,
			"name": "Грубые балки",
			"price": 0,
			"is_default": true,
			"desc": "Крепкие тёсаные балки из старого дерева с привычной связкой трав.",
			"texture": "",
			"icon": "res://assets/interior/icons/ceiling_rough_beams.png",
		},
		{
			"id": "ceiling_vaulted_stone",
			"layer": LAYER_CEILING,
			"name": "Сводчатый камень",
			"price": 130,
			"is_default": false,
			"desc": "Старинные каменные своды с резными рёбрами и глубокими тенями.",
			"texture": "res://assets/interior/ceiling_vaulted_stone.png",
			"icon": "res://assets/interior/icons/ceiling_vaulted_stone.png",
		},
		{
			"id": "ceiling_star_dome",
			"layer": LAYER_CEILING,
			"name": "Звёздный купол",
			"price": 210,
			"is_default": false,
			"desc": "Расписной небесный свод с золотыми созвездиями и серпом луны.",
			"texture": "res://assets/interior/ceiling_star_dome.png",
			"icon": "res://assets/interior/icons/ceiling_star_dome.png",
		},
		{
			"id": "ceiling_green_pergola",
			"layer": LAYER_CEILING,
			"name": "Зелёная пергола",
			"price": 180,
			"is_default": false,
			"desc": "Деревянная пергола, увитая живым плющом и крошечными огоньками.",
			"texture": "res://assets/interior/ceiling_green_pergola.png",
			"icon": "res://assets/interior/icons/ceiling_green_pergola.png",
		},

		# 3. Окна и дверь (Windows & Door)
		{
			"id": "windows_standard",
			"layer": LAYER_WINDOWS,
			"name": "Обычная рама",
			"price": 0,
			"is_default": true,
			"desc": "Классическое деревянное эркерное окно и остеклённая входная дверь.",
			"texture": "",
			"icon": "res://assets/interior/icons/windows_standard.png",
		},
		{
			"id": "windows_pointed",
			"layer": LAYER_WINDOWS,
			"name": "Стрельчатое окно",
			"price": 150,
			"is_default": false,
			"desc": "Изящные готические стрельчатые арки в каменном и дубовом переплёте.",
			"texture": "res://assets/interior/windows_pointed.png",
			"icon": "res://assets/interior/icons/windows_pointed.png",
		},
		{
			"id": "windows_stained",
			"layer": LAYER_WINDOWS,
			"name": "Витраж",
			"price": 230,
			"is_default": false,
			"desc": "Разноцветный свинцовый витраж, сквозь который сияют закат и гроза.",
			"texture": "res://assets/interior/windows_stained.png",
			"icon": "res://assets/interior/icons/windows_stained.png",
		},
		{
			"id": "windows_porthole",
			"layer": LAYER_WINDOWS,
			"name": "Круглый иллюминатор",
			"price": 190,
			"is_default": false,
			"desc": "Латунный морской иллюминатор с заклёпками и массивной дубовой дверью.",
			"texture": "res://assets/interior/windows_porthole.png",
			"icon": "res://assets/interior/icons/windows_porthole.png",
		},

		# 4. Шкафы и полки (Cabinets & Shelves)
		{
			"id": "cabinets_simple",
			"layer": LAYER_CABINETS,
			"name": "Простые полки",
			"price": 0,
			"is_default": true,
			"desc": "Открытые деревянные полки с повседневными склянками и книгами.",
			"texture": "",
			"icon": "res://assets/interior/icons/cabinets_simple.png",
		},
		{
			"id": "cabinets_oak",
			"layer": LAYER_CABINETS,
			"name": "Дубовые шкафы",
			"price": 145,
			"is_default": false,
			"desc": "Солидные резные дубовые шкафы со стеклянными дверцами и кристаллами.",
			"texture": "res://assets/interior/cabinets_oak.png",
			"icon": "res://assets/interior/icons/cabinets_oak.png",
		},
		{
			"id": "cabinets_apothecary",
			"layer": LAYER_CABINETS,
			"name": "Аптекарский стеллаж",
			"price": 195,
			"is_default": false,
			"desc": "Десятки подписанных ящичков для трав, корней и янтарных настоек.",
			"texture": "res://assets/interior/cabinets_apothecary.png",
			"icon": "res://assets/interior/icons/cabinets_apothecary.png",
		},
		{
			"id": "cabinets_archive",
			"layer": LAYER_CABINETS,
			"name": "Архивные полки",
			"price": 225,
			"is_default": false,
			"desc": "Высокие стеллажи с ячейками для свитков, печатей и старых фолиантов.",
			"texture": "res://assets/interior/cabinets_archive.png",
			"icon": "res://assets/interior/icons/cabinets_archive.png",
		},

		# 5. Столешница прилавка (Countertop)
		{
			"id": "countertop_worn_oak",
			"layer": LAYER_COUNTERTOP,
			"name": "Тёртый дуб",
			"price": 0,
			"is_default": true,
			"desc": "Привычная дубовая столешница, отполированная годами работы со свитками.",
			"texture": "res://assets/interior/countertop_worn_oak.png",
			"icon": "res://assets/interior/icons/countertop_worn_oak.png",
		},
		{
			"id": "countertop_dark_slate",
			"layer": LAYER_COUNTERTOP,
			"name": "Тёмный сланец",
			"price": 120,
			"is_default": false,
			"desc": "Прохладная плита из тёмного резного сланца с тонкими прожилками.",
			"texture": "res://assets/interior/countertop_dark_slate.png",
			"icon": "res://assets/interior/icons/countertop_dark_slate.png",
		},
		{
			"id": "countertop_brass_inlay",
			"layer": LAYER_COUNTERTOP,
			"name": "Инкрустация латунью",
			"price": 190,
			"is_default": false,
			"desc": "Тёмный орех с сияющей латунной рунической инкрустацией и заклёпками.",
			"texture": "res://assets/interior/countertop_brass_inlay.png",
			"icon": "res://assets/interior/icons/countertop_brass_inlay.png",
		},
		{
			"id": "countertop_leather",
			"layer": LAYER_COUNTERTOP,
			"name": "Кожаная обивка",
			"price": 165,
			"is_default": false,
			"desc": "Тиснёная бордовая кожа с золотой строчкой и рядами латунных гвоздиков.",
			"texture": "res://assets/interior/countertop_leather.png",
			"icon": "res://assets/interior/icons/countertop_leather.png",
		},
	]

static func get_styles_for_layer(layer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in get_all_styles():
		if String(item["layer"]) == layer_id:
			out.append(item)
	return out

static func get_style_by_id(style_id: String) -> Dictionary:
	for item in get_all_styles():
		if String(item["id"]) == style_id:
			return item
	return {}

static func get_texture_path(style_id: String) -> String:
	var item: Dictionary = get_style_by_id(style_id)
	return String(item.get("texture", ""))

static func get_icon_path(style_id: String) -> String:
	var item: Dictionary = get_style_by_id(style_id)
	return String(item.get("icon", ""))

static func sanitize_owned(raw: Variant) -> Dictionary:
	var owned: Dictionary = make_default_owned()
	if raw is Dictionary:
		for k in raw.keys():
			var sid: String = String(k)
			if bool(raw[k]) and not get_style_by_id(sid).is_empty():
				owned[sid] = true
	return owned

static func sanitize_equipped(raw: Variant, owned: Dictionary) -> Dictionary:
	var eq: Dictionary = make_default_equipped()
	if raw is Dictionary:
		for layer_id in eq.keys():
			if raw.has(layer_id):
				var sid: String = String(raw[layer_id])
				var def: Dictionary = get_style_by_id(sid)
				if not def.is_empty() and String(def["layer"]) == layer_id and bool(owned.get(sid, false)):
					eq[layer_id] = sid
	return eq
