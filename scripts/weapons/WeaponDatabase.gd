extends Node
class_name WeaponDatabase

static func get_weapon_data(weapon_id: String) -> Dictionary:
	weapon_id = normalize_weapon_id(weapon_id)
	match weapon_id:
		"arcana_shot":
			return {"id": weapon_id, "display_name": "Arcana Shot", "scene": "res://scenes/projectiles/ArcanaShotProjectile.tscn", "mana_cost": 4.0, "cooldown": 0.12}
		"lightning_bolt":
			return {"id": weapon_id, "display_name": "Lightning Bolt", "scene": "res://scenes/projectiles/LightningBoltProjectile.tscn", "mana_cost": 7.0, "cooldown": 0.22}
		"fire_blast":
			return {"id": weapon_id, "display_name": "Fire Blast", "scene": "res://scenes/projectiles/FireBlastProjectile.tscn", "mana_cost": 5.0, "cooldown": 0.18}
		"ice_shard":
			return {"id": weapon_id, "display_name": "Ice Shard", "scene": "res://scenes/projectiles/IceShardProjectile.tscn", "mana_cost": 3.0, "cooldown": 0.14}
		"black_hole":
			return {"id": weapon_id, "display_name": "Black Hole", "scene": "res://scenes/projectiles/BlackHoleProjectile.tscn", "mana_cost_fraction": 0.3333333, "cooldown": 0.2, "exclusive_until_destroyed": true}
		"homing_lightning_charge":
			return {"id": weapon_id, "display_name": "Homing Lightning Charge", "scene": "res://scenes/projectiles/HomingLightningChargeProjectile.tscn", "mana_cost": 10.0, "cooldown": 0.38}
		"fire_spreader":
			return {"id": weapon_id, "display_name": "Fire Spreader", "scene": "res://scenes/projectiles/FireSpreaderProjectile.tscn", "mana_cost": 14.0, "cooldown": 0.36, "spawn_pattern": "spread"}
		"ice_shot":
			return {"id": weapon_id, "display_name": "Ice Shot", "scene": "res://scenes/projectiles/IceShotProjectile.tscn", "mana_cost": 16.0, "cooldown": 0.65, "spawn_pattern": "shotgun"}
		"arc_rail":
			return {"id": weapon_id, "display_name": "Arc Rail", "scene": "res://scenes/projectiles/ArcRailProjectile.tscn", "mana_cost": 13.0, "cooldown": 0.42, "weak_point_bonus_multiplier": 1.75, "bonus_damage_tags": ["weak_point", "opened_armor"]}
		"crystal_seeker":
			return {"id": weapon_id, "display_name": "Crystal Seeker", "scene": "res://scenes/projectiles/CrystalSeekerProjectile.tscn", "mana_cost": 9.0, "cooldown": 0.32, "weak_point_bonus_multiplier": 1.35, "bonus_damage_tags": ["weak_point"]}
		"will_o_the_wisp":
			return {"id": weapon_id, "display_name": "Will-o-the-Wisp", "scene": "res://scenes/projectiles/WillOWispProjectile.tscn", "mana_cost": 9.0, "cooldown": 0.28}
		"plasma_cannon":
			return {"id": weapon_id, "display_name": "Plasma Cannon", "scene": "res://scenes/projectiles/PlasmaCannonProjectile.tscn", "mana_cost_fraction": 0.5, "cooldown": 1.2, "charge_time": 3.0}
		"steam_lance":
			return {"id": weapon_id, "display_name": "Steam Lance", "scene": "res://scenes/projectiles/SteamLanceProjectile.tscn", "mana_cost": 13.0, "cooldown": 0.45}
		"magnetic_javelin":
			return {"id": weapon_id, "display_name": "Magnetic Javelin", "scene": "res://scenes/projectiles/MagneticJavelinProjectile.tscn", "mana_cost": 11.0, "cooldown": 0.36, "weak_point_bonus_multiplier": 1.6, "bonus_damage_tags": ["weak_point", "opened_armor", "cyber"]}
		_:
			return {"id": "arcana_shot", "display_name": "Arcana Shot", "scene": "res://scenes/projectiles/ArcanaShotProjectile.tscn", "mana_cost": 4.0, "cooldown": 0.12}

static func normalize_weapon_id(weapon_id: String) -> String:
	match weapon_id:
		"arcane_shot", "arcane_bolt": return "arcana_shot"
		"ice_shards", "ice_lance": return "ice_shard"
		"fire_bolt": return "fire_blast"
		"black_hole_orb": return "black_hole"
		"homing_chain_bolts", "homing_chain_bolt": return "homing_lightning_charge"
		"crystal_lance": return "crystal_seeker"
		"chain_lance": return "arc_rail"
		"steam_burst": return "steam_lance"
		"thunderstorm_bolt": return "plasma_cannon"
		_: return weapon_id

static func get_display_name(weapon_id: String) -> String:
	return String(get_weapon_data(weapon_id).get("display_name", weapon_id.replace("_", " ").capitalize()))

static func get_combine_tag(weapon_id: String) -> String:
	return WeaponFactory.get_weapon_element(weapon_id)
