extends CanvasLayer
## Minimal combat HUD displaying player HP, Spirit Energy, Flow indicator, and Ability Slot 1 readiness.

@export var ability_1_cost: float = 20.0

var _current_spirit: float = 0.0
var _is_flow_active: bool = false
var _slot1_cooldown_remaining: float = 0.0
var _hp_fill_style: StyleBoxFlat = null
var _spirit_fill_style: StyleBoxFlat = null
var _flow_panel_style: StyleBoxFlat = null
var _slot1_panel_style: StyleBoxFlat = null
var _weapon_panel_style: StyleBoxFlat = null

@onready var status_panel: PanelContainer = $StatusPanel
@onready var hp_bar: ProgressBar = $StatusPanel/Margin/Rows/HpRow/HpBar
@onready var hp_value_label: Label = $StatusPanel/Margin/Rows/HpRow/HpValueLabel
@onready var spirit_bar: ProgressBar = $StatusPanel/Margin/Rows/SpiritRow/SpiritBar
@onready var spirit_value_label: Label = $StatusPanel/Margin/Rows/SpiritRow/SpiritValueLabel
@onready var flow_badge: PanelContainer = $FlowBadge
@onready var flow_badge_label: Label = $FlowBadge/Margin/FlowBadgeLabel
@onready var slot_1_panel: PanelContainer = $Slot1Panel
@onready var slot_1_cost_label: Label = $Slot1Panel/Margin/Slot1Box/Slot1CostLabel
@onready var weapon_panel: PanelContainer = $WeaponPanel
@onready var weapon_name_label: Label = $WeaponPanel/Margin/WeaponBox/WeaponNameLabel


func _ready() -> void:
	_setup_styles()
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.player_spirit_changed.connect(_on_player_spirit_changed)
	EventBus.flow_window_changed.connect(_on_flow_window_changed)
	EventBus.ability_used.connect(_on_ability_used)
	EventBus.ability_cooldowns_reset.connect(_on_ability_cooldowns_reset)
	EventBus.weapon_equipped.connect(_on_weapon_equipped)

	# Sync initial values cleanly regardless of scene-tree node ready order.
	var player := get_tree().get_first_node_in_group("players")
	if is_instance_valid(player):
		_on_player_health_changed(player, int(player.get("current_health")), int(player.get("max_health")))
		_on_player_spirit_changed(player, float(player.get("current_spirit_energy")), float(player.get("max_spirit_energy")))
		_on_flow_window_changed(bool(player.get("is_flow_active")), StringName(player.get("flow_source")), 0.0)
		if player.has_method("get_ability_1_cooldown_remaining"):
			_slot1_cooldown_remaining = maxf(0.0, float(player.call("get_ability_1_cooldown_remaining")))
			_refresh_slot_1_display()
		_on_weapon_equipped(player, player.get("equipped_weapon") as Resource)


func _process(delta: float) -> void:
	if _slot1_cooldown_remaining <= 0.0:
		return
	_slot1_cooldown_remaining = maxf(0.0, _slot1_cooldown_remaining - delta)
	_refresh_slot_1_display()


func _setup_styles() -> void:
	status_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.12, 0.88), Color(0.28, 0.34, 0.45, 0.9), 1))
	_flow_panel_style = _make_box(Color(0.08, 0.12, 0.16, 0.90), Color(0.42, 0.96, 1.0, 0.95), 1)
	flow_badge.add_theme_stylebox_override("panel", _flow_panel_style)
	_slot1_panel_style = _make_box(Color(0.07, 0.08, 0.12, 0.88), Color(0.28, 0.34, 0.45, 0.9), 1)
	slot_1_panel.add_theme_stylebox_override("panel", _slot1_panel_style)
	_weapon_panel_style = _make_box(Color(0.07, 0.08, 0.12, 0.88), Color(0.45, 0.92, 1.0, 0.95), 1)
	weapon_panel.add_theme_stylebox_override("panel", _weapon_panel_style)

	hp_bar.add_theme_stylebox_override("background", _make_box(Color(0.11, 0.13, 0.18, 1.0)))
	_hp_fill_style = _make_box(Color(0.32, 0.85, 0.48, 1.0))
	hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)

	spirit_bar.add_theme_stylebox_override("background", _make_box(Color(0.11, 0.13, 0.18, 1.0)))
	_spirit_fill_style = _make_box(Color(0.22, 0.68, 0.92, 1.0))
	spirit_bar.add_theme_stylebox_override("fill", _spirit_fill_style)


func _make_box(bg_color: Color, border_color: Color = Color.TRANSPARENT, border_px: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	if border_px > 0:
		style.border_color = border_color
		style.border_width_left = border_px
		style.border_width_top = border_px
		style.border_width_right = border_px
		style.border_width_bottom = border_px
	return style


func _on_player_health_changed(_player: Node, current_hp: int, max_hp: int) -> void:
	var safe_max: int = maxi(1, max_hp)
	hp_bar.max_value = float(safe_max)
	hp_bar.value = float(clampi(current_hp, 0, safe_max))
	hp_value_label.text = "%d/%d" % [current_hp, safe_max]

	var ratio: float = float(current_hp) / float(safe_max)
	if ratio <= 0.25:
		_hp_fill_style.bg_color = Color(0.92, 0.28, 0.28, 1.0)
	elif ratio <= 0.50:
		_hp_fill_style.bg_color = Color(0.96, 0.74, 0.24, 1.0)
	else:
		_hp_fill_style.bg_color = Color(0.32, 0.85, 0.48, 1.0)


func _on_player_spirit_changed(_player: Node, current_spirit: float, max_spirit: float) -> void:
	var safe_max: float = maxf(1.0, max_spirit)
	_current_spirit = clampf(current_spirit, 0.0, safe_max)
	spirit_bar.max_value = safe_max
	spirit_bar.value = _current_spirit
	spirit_value_label.text = "%d/%d" % [int(round(_current_spirit)), int(round(safe_max))]
	_refresh_slot_1_display()


func _on_flow_window_changed(active: bool, source: StringName, _duration: float) -> void:
	_is_flow_active = active
	flow_badge.visible = active
	if active:
		if source == &"perfect_parry":
			flow_badge_label.text = "FLOW · PARRY"
			flow_badge_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42, 1.0))
			_flow_panel_style.border_color = Color(1.0, 0.90, 0.35, 0.95)
		else:
			flow_badge_label.text = "FLOW · DODGE"
			flow_badge_label.add_theme_color_override("font_color", Color(0.48, 0.96, 1.0, 1.0))
			_flow_panel_style.border_color = Color(0.42, 0.96, 1.0, 0.95)
	_refresh_slot_1_display()


func _on_ability_used(_player: Node, slot_index: int, _ability_id: StringName, cooldown: float) -> void:
	if slot_index != 1:
		return
	_slot1_cooldown_remaining = maxf(0.0, cooldown)
	_refresh_slot_1_display()


func _on_ability_cooldowns_reset(_player: Node) -> void:
	_slot1_cooldown_remaining = 0.0
	_refresh_slot_1_display()


func _on_weapon_equipped(_player: Node, weapon_data: Resource) -> void:
	if weapon_data == null:
		return
	var weapon_name: String = String(weapon_data.get("display_name"))
	var accent_raw: Variant = weapon_data.get("hud_accent_color")
	var accent_color: Color = accent_raw as Color if accent_raw is Color else Color(0.45, 0.92, 1.0, 1.0)
	weapon_name_label.text = weapon_name
	weapon_name_label.add_theme_color_override("font_color", accent_color)
	_weapon_panel_style.border_color = accent_color


func _refresh_slot_1_display() -> void:
	var cost_int: int = int(round(ability_1_cost))
	var has_spirit: bool = _current_spirit >= ability_1_cost
	var on_cooldown: bool = _slot1_cooldown_remaining > 0.0
	var slot_ready: bool = has_spirit and not on_cooldown

	_spirit_fill_style.bg_color = Color(0.38, 0.94, 1.0, 1.0) if has_spirit else Color(0.22, 0.68, 0.92, 1.0)

	if on_cooldown:
		slot_1_cost_label.text = "%.1fs" % _slot1_cooldown_remaining
		slot_1_panel.modulate = Color(0.68, 0.72, 0.80, 0.85)
		_slot1_panel_style.border_color = Color(0.55, 0.40, 0.82, 0.9)
		slot_1_cost_label.add_theme_color_override("font_color", Color(0.82, 0.68, 1.0, 1.0))
	elif slot_ready and _is_flow_active:
		slot_1_cost_label.text = "%d SP · ECHO" % cost_int
		slot_1_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_slot1_panel_style.border_color = Color(0.78, 0.50, 1.0, 1.0)
		slot_1_cost_label.add_theme_color_override("font_color", Color(0.88, 0.66, 1.0, 1.0))
	elif slot_ready:
		slot_1_cost_label.text = "%d SP" % cost_int
		slot_1_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_slot1_panel_style.border_color = Color(0.38, 0.94, 1.0, 1.0)
		slot_1_cost_label.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0))
	else:
		slot_1_cost_label.text = "%d SP" % cost_int
		slot_1_panel.modulate = Color(0.68, 0.72, 0.80, 0.85)
		_slot1_panel_style.border_color = Color(0.28, 0.34, 0.45, 0.9)
		slot_1_cost_label.add_theme_color_override("font_color", Color(0.62, 0.68, 0.78, 1.0))
