class_name ShopTooltip
extends PanelContainer

## Instant comic-styled item tooltip with iconified stats (HP, ATK, DEF, RPS, Coins).

const FONT_TITLE := preload("res://assets/fonts/DelaGothicOne-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/DaysOne-Regular.ttf")

const SHEET_PINK := preload("res://assets/icons/32x32/CuteRPG_Icons01.png")
const SHEET_BLUE := preload("res://assets/icons/32x32/CuteRPG_Icons03.png")
const SHEET_GREEN := preload("res://assets/icons/32x32/CuteRPG_Icons04.png")
const SHEET_RED := preload("res://assets/icons/32x32/CuteRPG_Icons05.png")
const SHEET_BLACK := preload("res://assets/icons/32x32/CuteRPG_Icons06.png")

const TEX_ROCK := preload("res://assets/ui/icons/icon_rock.png")
const TEX_SCISSORS := preload("res://assets/ui/icons/icon_scissors.png")
const TEX_PAPER := preload("res://assets/ui/icons/icon_paper.png")
const TEX_HEART := preload("res://assets/ui/icons/icon_heart_full.png")
const TEX_HEART_BROKEN := preload("res://assets/ui/icons/icon_heart_broken.png")
const TEX_SHOP_RING := preload("res://assets/shop/shop_ring_base.png")
const GLOVE_TEX := {
	"boxing": preload("res://assets/shop/shop_glove_boxing.png"),
	"medic": preload("res://assets/shop/shop_glove_medic.png"),
	"magician": preload("res://assets/shop/shop_glove_magician.png"),
	"iron": preload("res://assets/shop/shop_glove_iron.png"),
}

static var _atlas_cache: Dictionary = {}


static func glove_thumb(glove_id: String) -> Texture2D:
	return GLOVE_TEX.get(glove_id, stat_icon("glove"))


static func glove_stats_rows(g_def: GameCatalog.GloveDef) -> Array:
	if g_def == null:
		return []
	var gen_icon := "atk_up"
	var rock_icon := "rock"
	match g_def.id:
		"bare_hands":
			gen_icon = "coin"
		"iron":
			gen_icon = "atk"
			rock_icon = "def"
		"medic":
			gen_icon = "magic"
			rock_icon = "hp"
		"magician":
			gen_icon = "magic"
	return [
		{"icon": gen_icon, "text": g_def.general_desc},
		{"icon": rock_icon, "text": "Batu: %s" % g_def.rock_desc},
	]

var _thumb_bg: PanelContainer
var _thumb_tex: TextureRect
var _top_meta: HBoxContainer
var _cat_lbl: Label
var _title_lbl: Label
var _price_badge: PanelContainer
var _price_lbl: Label
var _sep: ColorRect
var _rows_vbox: VBoxContainer
var _anim_tw: Tween = null


static func rpg_icon(sheet_key: String, col: int, row: int) -> Texture2D:
	var k := "%s_%d_%d" % [sheet_key, col, row]
	if _atlas_cache.has(k):
		return _atlas_cache[k]
	var tex: Texture2D = SHEET_BLACK
	match sheet_key:
		"pink": tex = SHEET_PINK
		"blue": tex = SHEET_BLUE
		"green": tex = SHEET_GREEN
		"red": tex = SHEET_RED
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(col * 32.0, row * 32.0, 32.0, 32.0)
	_atlas_cache[k] = atlas
	return atlas


static func stat_icon(kind: String) -> Texture2D:
	match kind:
		"atk": return rpg_icon("red", 8, 3)
		"atk_up": return rpg_icon("red", 0, 2)
		"def": return rpg_icon("blue", 9, 6)
		"hp": return rpg_icon("green", 8, 2)
		"heart": return TEX_HEART
		"coin": return rpg_icon("black", 5, 8)
		"mult": return rpg_icon("pink", 10, 1)
		"magic": return rpg_icon("pink", 8, 1)
		"ring": return rpg_icon("blue", 15, 7)
		"glove": return rpg_icon("black", 14, 5)
		"rock": return TEX_ROCK
		"scissors": return TEX_SCISSORS
		"paper": return TEX_PAPER
	return rpg_icon("black", 15, 1)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 45
	custom_minimum_size = Vector2(276.0, 0.0)
	_build_ui()


func _build_ui() -> void:
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.08, 0.04, 0.12, 0.96)
	panel_sb.border_color = Color(0.76, 0.24, 1.0, 1.0)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(5)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.92)
	panel_sb.shadow_size = 0
	panel_sb.shadow_offset = Vector2(5, 5)
	panel_sb.content_margin_left = 10.0
	panel_sb.content_margin_right = 10.0
	panel_sb.content_margin_top = 8.0
	panel_sb.content_margin_bottom = 9.0
	add_theme_stylebox_override("panel", panel_sb)

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var hdr := HBoxContainer.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_constant_override("separation", 8)
	root.add_child(hdr)

	_thumb_bg = PanelContainer.new()
	_thumb_bg.custom_minimum_size = Vector2(40.0, 40.0)
	_thumb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.16, 0.07, 0.22, 1.0)
	tsb.border_color = Color.BLACK
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(4)
	_thumb_bg.add_theme_stylebox_override("panel", tsb)
	hdr.add_child(_thumb_bg)

	_thumb_tex = TextureRect.new()
	_thumb_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumb_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_thumb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_thumb_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_thumb_bg.add_child(_thumb_tex)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_theme_constant_override("separation", 1)
	hdr.add_child(title_box)

	_top_meta = HBoxContainer.new()
	_top_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_meta.add_theme_constant_override("separation", 6)
	title_box.add_child(_top_meta)

	_cat_lbl = Label.new()
	_cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cat_lbl.add_theme_font_override("font", FONT_BODY)
	_cat_lbl.add_theme_font_size_override("font_size", 10)
	_cat_lbl.add_theme_color_override("font_color", Color("d896ff"))
	_top_meta.add_child(_cat_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_meta.add_child(spacer)

	_price_badge = PanelContainer.new()
	_price_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_meta.add_child(_price_badge)
	_price_lbl = Label.new()
	_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_lbl.add_theme_font_override("font", FONT_TITLE)
	_price_lbl.add_theme_font_size_override("font_size", 11)
	_price_badge.add_child(_price_lbl)

	_title_lbl = Label.new()
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_lbl.add_theme_font_override("font", FONT_TITLE)
	_title_lbl.add_theme_font_size_override("font_size", 14)
	_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_box.add_child(_title_lbl)

	_sep = ColorRect.new()
	_sep.custom_minimum_size = Vector2(0.0, 2.0)
	_sep.color = Color(0.55, 0.22, 0.78, 0.5)
	_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_sep)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows_vbox.add_theme_constant_override("separation", 5)
	root.add_child(_rows_vbox)


func show_item(data: Dictionary, anchor_rect: Rect2) -> void:
	for ch in _rows_vbox.get_children():
		ch.queue_free()

	var compact := bool(data.get("compact", false))
	var stats: Array = data.get("stats", [])
	custom_minimum_size = Vector2.ZERO if compact else Vector2(276.0, 0.0)
	_thumb_bg.visible = not compact
	_top_meta.visible = not compact
	_sep.visible = not compact and not stats.is_empty()
	_rows_vbox.visible = not compact and not stats.is_empty()
	_title_lbl.add_theme_font_size_override("font_size", 13 if compact else 14)

	_thumb_tex.texture = data.get("thumb", null)
	_thumb_tex.modulate = data.get("thumb_tint", Color.WHITE)
	_cat_lbl.text = String(data.get("category", "ITEM")).to_upper()
	_cat_lbl.add_theme_color_override("font_color", data.get("accent", Color("d896ff")))
	_title_lbl.text = String(data.get("title", ""))

	var badge_text := String(data.get("badge", ""))
	_price_badge.visible = (not compact) and not badge_text.is_empty()
	if _price_badge.visible:
		_price_lbl.text = badge_text
		_price_lbl.add_theme_color_override("font_color", data.get("badge_col", UiTheme.COL_GOLD))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = data.get("badge_bg", Color(0.18, 0.12, 0.04, 1.0))
		bsb.border_color = data.get("badge_col", UiTheme.COL_GOLD)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(3)
		bsb.content_margin_left = 5.0
		bsb.content_margin_right = 5.0
		bsb.content_margin_top = 1.0
		bsb.content_margin_bottom = 1.0
		_price_badge.add_theme_stylebox_override("panel", bsb)

	var panel_sb := get_theme_stylebox("panel") as StyleBoxFlat
	if panel_sb != null:
		panel_sb.border_color = data.get("accent", Color(0.76, 0.24, 1.0))
		panel_sb.content_margin_top = 5.0 if compact else 8.0
		panel_sb.content_margin_bottom = 6.0 if compact else 9.0

	for st in ([] if compact else stats):
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 7)

		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(20.0, 20.0)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = stat_icon(String(st.get("icon", "magic")))
		row.add_child(ico)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.custom_minimum_size = Vector2(226.0, 0.0)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", FONT_BODY)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", st.get("color", Color(0.94, 0.92, 0.98)))
		lbl.text = String(st.get("text", ""))
		row.add_child(lbl)

		_rows_vbox.add_child(row)

	visible = true
	reset_size()
	call_deferred("_reposition_near", anchor_rect)

	if _anim_tw != null:
		_anim_tw.kill()
	if DisplayServer.get_name() == "headless":
		scale = Vector2.ONE
		modulate.a = 1.0
		return
	pivot_offset = size * 0.5
	scale = Vector2(0.92, 0.92)
	modulate.a = 0.88
	_anim_tw = create_tween().set_parallel(true)
	_anim_tw.tween_property(self, "scale", Vector2.ONE, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tw.tween_property(self, "modulate:a", 1.0, 0.06).set_trans(Tween.TRANS_QUAD)


func _reposition_near(anchor_rect: Rect2) -> void:
	if not visible:
		return
	reset_size()
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var gap := 12.0
	var pos := Vector2(anchor_rect.end.x + gap, anchor_rect.position.y + (anchor_rect.size.y - size.y) * 0.5)
	if pos.x + size.x > vp_size.x - 10.0:
		pos.x = anchor_rect.position.x - size.x - gap
	if pos.x < 10.0:
		pos.x = clampf(anchor_rect.position.x + (anchor_rect.size.x - size.x) * 0.5, 10.0, vp_size.x - size.x - 10.0)
		pos.y = anchor_rect.position.y - size.y - gap
	if pos.y < 10.0:
		pos.y = anchor_rect.end.y + gap
	pos.y = clampf(pos.y, 10.0, vp_size.y - size.y - 10.0)
	global_position = pos


func hide_tooltip() -> void:
	if _anim_tw != null:
		_anim_tw.kill()
		_anim_tw = null
	visible = false


static func make_ring_drag_preview(ring_id: String, badge_text: String = "") -> Control:
	var anchor := Control.new()
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.rotation = deg_to_rad(-6.0)
	var def := GameCatalog.get_ring(ring_id)
	var col: Color = GameCatalog.RING_COLORS.get(ring_id, UiTheme.COL_GOLD)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.04, 0.16, 0.94)
	sb.border_color = col.lightened(0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.shadow_color = Color(0, 0, 0, 0.9)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(4, 4)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	card.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)
	card.add_child(hbox)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(30.0, 30.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = TEX_SHOP_RING
	icon.modulate = col
	hbox.add_child(icon)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", FONT_TITLE)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	var short_name := def.display_name.replace("Cincin ", "")
	lbl.text = short_name if badge_text.is_empty() else "%s  %s" % [short_name, badge_text]
	hbox.add_child(lbl)

	anchor.add_child(card)
	var card_size := card.get_combined_minimum_size()
	card.size = card_size
	card.pivot_offset = card_size * 0.5
	card.position = -card_size * 0.5
	return anchor
