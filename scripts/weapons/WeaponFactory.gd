extends Node
class_name WeaponFactory

static func fuse_weapon(a: String, b: String) -> String:
	var tags := [get_weapon_element(a), get_weapon_element(b)]
	tags.sort()
	var key: String = "%s+%s" % [tags[0], tags[1]]

	match key:
		"arcane+arcane": return "black_hole"
		"lightning+lightning": return "homing_lightning_charge"
		"fire+fire": return "fire_spreader"
		"ice+ice": return "ice_shot"
		"arcane+lightning": return "arc_rail"
		"arcane+ice": return "crystal_seeker"
		"arcane+fire": return "will_o_the_wisp"
		"fire+lightning": return "plasma_cannon"
		"fire+ice": return "steam_lance"
		"ice+lightning": return "magnetic_javelin"
		_: return WeaponDatabase.normalize_weapon_id(a)

static func get_weapon_element(weapon_id: String) -> String:
	weapon_id = WeaponDatabase.normalize_weapon_id(weapon_id)
	match weapon_id:
		"arcana_shot", "black_hole": return "arcane"
		"lightning_bolt", "homing_lightning_charge": return "lightning"
		"fire_blast", "fire_spreader": return "fire"
		"ice_shard", "ice_shot": return "ice"
		"arc_rail", "crystal_seeker", "will_o_the_wisp": return "arcane"
		"plasma_cannon": return "fire"
		"steam_lance": return "fire"
		"magnetic_javelin": return "lightning"

	if weapon_id.contains("arc") or weapon_id.contains("black_hole") or weapon_id.contains("crystal") or weapon_id.contains("wisp"):
		return "arcane"
	if weapon_id.contains("lightning") or weapon_id.contains("magnetic"):
		return "lightning"
	if weapon_id.contains("fire") or weapon_id.contains("plasma") or weapon_id.contains("steam"):
		return "fire"
	if weapon_id.contains("ice") or weapon_id.contains("frost"):
		return "ice"
	return "arcane"
