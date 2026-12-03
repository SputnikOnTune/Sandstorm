extends Node
## Autoload "GameState": the player's progress between scenes (XMR, scrap,
## cargo, current town, car armour), saved on the device.

signal changed

const SAVE_PATH := "user://savegame.json"
const START_XMR := 100
const CARGO_SLOTS := 4
const MAX_HEALTH := 100.0
## One crate breaks for every this much damage taken during a mission.
const DAMAGE_PER_BROKEN_CRATE := 40.0

var xmr: int = START_XMR
var scrap: int = 0
var cargo: Dictionary = {}          # good id -> crates
var cargo_slots: int = CARGO_SLOTS
var town: String = TradeData.START_TOWN
var car_health: float = MAX_HEALTH
var best_stars: Dictionary = {}     # road town id -> best stars
## Summary of the last road, shown once on arrival (empty = nothing to show).
var last_arrival: Dictionary = {}


func _ready() -> void:
	load_game()


func new_game(save := true) -> void:
	xmr = START_XMR
	scrap = 0
	cargo = {}
	cargo_slots = CARGO_SLOTS
	town = TradeData.START_TOWN
	car_health = MAX_HEALTH
	best_stars = {}
	last_arrival = {}
	if save:
		save_game()
	changed.emit()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": 1, "xmr": xmr, "scrap": scrap, "cargo": cargo, "cargo_slots": cargo_slots,
		"town": town, "car_health": car_health, "best_stars": best_stars, "last_arrival": last_arrival,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save the game: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		push_warning("Save file is damaged; starting a new game.")
		return false
	xmr = int(data.get("xmr", START_XMR))
	scrap = int(data.get("scrap", 0))
	cargo = {}
	var saved_cargo: Dictionary = data.get("cargo", {})
	for good in saved_cargo:
		if TradeData.GOODS.has(good) and int(saved_cargo[good]) > 0:
			cargo[good] = int(saved_cargo[good])
	cargo_slots = int(data.get("cargo_slots", CARGO_SLOTS))
	var saved_town: String = data.get("town", TradeData.START_TOWN)
	town = saved_town if TradeData.TOWNS.has(saved_town) else TradeData.START_TOWN
	car_health = clampf(float(data.get("car_health", MAX_HEALTH)), 1.0, MAX_HEALTH)
	best_stars = data.get("best_stars", {})
	last_arrival = data.get("last_arrival", {})
	changed.emit()
	return true


# --- Trading -----------------------------------------------------------------

func cargo_count() -> int:
	var n := 0
	for good in cargo:
		n += int(cargo[good])
	return n


func crates_of(good_id: String) -> int:
	return int(cargo.get(good_id, 0))


func can_buy(good_id: String) -> bool:
	return cargo_count() < cargo_slots and xmr >= TradeData.price(town, good_id)


func buy(good_id: String) -> bool:
	if not can_buy(good_id):
		return false
	xmr -= TradeData.price(town, good_id)
	cargo[good_id] = crates_of(good_id) + 1
	_changed()
	return true


func sell(good_id: String) -> bool:
	if crates_of(good_id) <= 0:
		return false
	xmr += TradeData.price(town, good_id)
	cargo[good_id] = crates_of(good_id) - 1
	if cargo[good_id] <= 0:
		cargo.erase(good_id)
	_changed()
	return true


func sell_scrap() -> int:
	var earned := scrap * TradeData.SCRAP_PRICE
	xmr += earned
	scrap = 0
	_changed()
	return earned


## XMR for a full repair.
func repair_cost() -> int:
	return int(ceil((MAX_HEALTH - car_health) * TradeData.REPAIR_PRICE))


## Repairs as much as the player can afford. Returns the XMR spent.
func repair() -> int:
	var points := minf(MAX_HEALTH - car_health, floor(xmr / TradeData.REPAIR_PRICE))
	if points <= 0.0:
		return 0
	var cost := int(ceil(points * TradeData.REPAIR_PRICE))
	xmr -= cost
	car_health = minf(car_health + points, MAX_HEALTH)
	_changed()
	return cost


# --- Roads -------------------------------------------------------------------

func current_road() -> Dictionary:
	return TradeData.ROADS[town]


## Break `count` random crates in `goods` (weighted by how many of each good
## there are). Returns the good ids that broke.
static func break_crates(goods: Dictionary, count: int) -> Array[String]:
	var broken: Array[String] = []
	for i in count:
		var total := 0
		for good in goods:
			total += int(goods[good])
		if total == 0:
			break
		var pick := randi() % total
		for good in goods.keys():
			pick -= int(goods[good])
			if pick < 0:
				goods[good] = int(goods[good]) - 1
				if goods[good] <= 0:
					goods.erase(good)
				broken.append(good)
				break
	return broken


## Called when a road's mission is won. `result`: scrap, xmr_bonus, stars,
## time, car_health, cargo (what's left), crates_lost (good ids).
func complete_road(result: Dictionary) -> void:
	var road := current_road()
	var from := town
	scrap += int(result.get("scrap", 0))
	xmr += int(result.get("xmr_bonus", 0))
	car_health = clampf(float(result.get("car_health", car_health)), 1.0, MAX_HEALTH)
	cargo = result.get("cargo", cargo)
	var stars := int(result.get("stars", 0))
	best_stars[from] = maxi(int(best_stars.get(from, 0)), stars)
	town = road["to"]
	last_arrival = {
		"road": road["name"], "from": from, "scrap": int(result.get("scrap", 0)),
		"xmr_bonus": int(result.get("xmr_bonus", 0)), "stars": stars,
		"time": float(result.get("time", 0.0)), "crates_lost": result.get("crates_lost", []),
	}
	_changed()


## Prototype: travel along a road that has no mission yet.
func skip_road() -> void:
	var road := current_road()
	last_arrival = {"road": road["name"], "from": town, "skipped": true}
	town = road["to"]
	_changed()


func clear_arrival() -> void:
	last_arrival = {}
	_changed()


func _changed() -> void:
	save_game()
	changed.emit()
