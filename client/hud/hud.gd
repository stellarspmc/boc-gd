extends Control

@onready var mag_label: RichTextLabel = $Ammo/Magazine
@onready var reserve_label: RichTextLabel = $Ammo/Reserve
@onready var health_bar: ProgressBar = $HealthBar
@onready var damage_overlay: ColorRect = $Effects/DamageOverlay

var weapons_manager: WeaponManager = null
var jammed: = false

func _ready():
	SignalStates.UpdateHUD.connect(_on_hud_update)
	SignalStates.PlayerDamaged.connect(_on_player_damaged)
	SignalStates.WeaponJam.connect(_on_jam)
	
	if ClientState.local_player: weapons_manager = ClientState.local_player.get_node_or_null("WeaponsManager")
	
	_resolve_wm()
	_on_hud_update()
	health_bar.max_value = 100

func _resolve_wm() -> WeaponManager:
	if weapons_manager == null and ClientState.local_player != null:
		weapons_manager = ClientState.local_player.get_node_or_null("WeaponsManager")
	return weapons_manager

func _on_hud_update():
	var wm: = _resolve_wm()
	if wm == null or wm.current_weapon == null or not wm.current_weapon.weapon_id or not WeaponDB.is_weapon_gun(wm.current_weapon.weapon_id):
		mag_label.text = "[color=#c0c0c0]---"
		reserve_label.text = "[color=#c0c0c0]---"
		return
	
	mag_label.text = ammo_to_string(wm.get_current_mag(), true)
	reserve_label.text = ammo_to_string(wm.get_current_ammo())
	
func _on_jam(jam: bool): jammed = jam; _on_hud_update()
func _on_player_damaged(current: float, change: float, _type):
	health_bar.value = current
	if change != 0: 
		damage_overlay.color = Color(0, .5, 0, .5) if change > 0 else Color(.5, 0, 0, .5)
		overlay_timer = 0
		overlay = true
		damage_overlay.visible = true
		
	if current < 10:
		pass # screen turns progressively red

var overlay: = false
var overlay_timer: = .0
func _process(delta: float):
	if overlay:
		overlay_timer += delta
		damage_overlay.modulate.a = lerpf(.75, 0, clampf(overlay_timer / 1.25, 0 , 1))
	else: damage_overlay.visible = false

func ammo_to_string(ammo: int, is_mag: bool = false) -> String:
	if ammo == -1: return "[color=#c071e2]∞" # i dont need to close it off
	
	var clamped: = clampi(ammo, 0, 999)
	var ammo_str: = "%03d" % clamped
	var jam: = "[color=#ef5353]" if (jammed and is_mag) else ""
	
	if clamped == 0: return "[color=#c0c0c0]000"
	if clamped < 10: return "[color=#c0c0c0]00[/color]%s%s" % [jam, ammo_str[2]]
	if clamped < 100: return "[color=#c0c0c0]0[/color]%s%s" % [jam, ammo_str.substr(1)]
	return "%s%s" % [jam, ammo_str]
