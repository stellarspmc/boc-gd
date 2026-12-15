extends Control

@onready var mp_state: Label = $MultiplayerState
@onready var mag_label: Label = $Ammo/Magazine
@onready var reserve_label: Label = $Ammo/Reserve
@onready var health_bar: ProgressBar = $HealthBar
@onready var damage_overlay: ColorRect = $Effects/DamageOverlay

var weapons_manager: WeaponManager = null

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
	if wm == null or wm.current_weapon == null:
		mag_label.text = "---"
		reserve_label.text = "---"
		return

	var w_id: = wm.current_weapon.weapon_id
	if w_id == "" or not WeaponDB.is_weapon_gun(w_id):
		mag_label.text = "---"
		reserve_label.text = "---"
		return
	
	#print("hud: %d/%d", [wm.get_current_mag(), wm.get_current_ammo()])

	mag_label.text = "%03d" % wm.get_current_mag()
	var ammo: = wm.get_current_ammo()
	reserve_label.text = "999" if ammo == -1 else "%03d" % ammo
	if NetworkManager.is_server: mp_state.text = "hosting"
func _on_player_damaged(current: float, change: float, _type):
	health_bar.value = current
	if change != 0: 
		damage_overlay.color = Color(0, .5, 0, .5) if change > 0 else Color(.5, 0, 0, .5)
		overlay_timer = 0
		overlay = true
		damage_overlay.visible = true
		
	if current < 10:
		pass # screen turns progressively red

func _on_jam(jammed: bool):
	if jammed: mag_label.add_theme_color_override("font_color", Color.RED)
	else: mag_label.add_theme_color_override("font_color", Color.WHITE)

var overlay: bool = false
var overlay_timer: float = 0
func _process(delta: float):
	if overlay:
		overlay_timer += delta
		damage_overlay.modulate.a = lerpf(.75, 0, clampf(overlay_timer / 1.25, 0 , 1))
	else: damage_overlay.visible = false
