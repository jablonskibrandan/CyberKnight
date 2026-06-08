extends Node
class_name CurrencyWallet

# Static wallet used by pickups/HUD without requiring an Autoload.
# Gems persist while the game is running because these are static variables.
static var gems: int = 0
static var lifetime_gems: int = 0

static func add_gems(amount: int) -> int:
	amount = maxi(amount, 0)
	if amount <= 0:
		return gems
	gems += amount
	lifetime_gems += amount
	return gems

static func remove_gems(amount: int) -> int:
	amount = maxi(amount, 0)
	gems = maxi(gems - amount, 0)
	return gems

static func try_spend_gems(amount: int) -> bool:
	amount = maxi(amount, 0)
	if gems < amount:
		return false
	gems -= amount
	return true

static func can_afford(amount: int) -> bool:
	return gems >= maxi(amount, 0)

static func get_gems() -> int:
	return gems

static func reset_for_new_run() -> void:
	gems = 0
	lifetime_gems = 0

# Compatibility wrappers for older scripts that still say currency/chrome.
static func add_currency(amount: int) -> int:
	return add_gems(amount)

static func remove_currency(amount: int) -> int:
	return remove_gems(amount)

static func try_spend(amount: int) -> bool:
	return try_spend_gems(amount)

static func get_currency() -> int:
	return get_gems()
