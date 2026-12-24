extends Node

@warning_ignore_start("unused_signal")

# LOCAL INPUT SIGNALS
# These are emitted by c-input nodes. They only affect the local process.
# Networked inputs (fire/reload/aim/etc.) should go through NetworkManager.request_*()
# which re-emits these signals on the server (or receiving peer).

signal FireInput(held: bool)
signal ReloadInput
signal InspectInput
signal AimInput(aim: bool)
signal FMInput(change: WeaponData.FireMode)
signal SwitchWeapon(type: WeaponType)

signal ChangeLoadout(primary: String, secondary: String, melee: String, grenade: String)
signal PlayerDeploy(peer_id: int)
signal PlayerRunning(run: bool)
signal PlayerHeadRot(vec: Vector3, rot: Quaternion)
signal WeaponPurchase(wep_id: String)

signal GameStarted

# LOCAL PRESENTATION SIGNALS
# c-side listeners only, never networked

signal WeaponRecoil(vec: Vector2)      # camera kick + crosshair spread
signal UpdateHUD
signal WeaponJam(jammed: bool)          # HUD color
signal PlayerDamaged(current: float, change: float, type: DamagedType)
signal PlayerSuppressed(bullet_distance: float)
signal PlayerExploiting(kick: bool)
signal PlayerDead(enemy)
signal PlayerJoined(player)

signal PlayerSwitchedToLoadout
signal PlayerSwitchedToBrowser # server browser exclusive

@warning_ignore_restore("unused_signal")

enum DamagedType { FALL, ENEMY, TEAM }
enum WeaponType { PRIMARY, SECONDARY, MELEE, GRENADE, OTHER }