extends Node

signal money_changed(new_money: float)

var money: float = 5.0

func get_money() -> float:
	return money

func set_money(amount: float) -> void:
	money = amount

func add_money(add: float) -> void:
	if add <= 0:
		return
	money += add
	money_changed.emit(money)

func charge_money(amount: float) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true

func has_money(amount: float) -> bool:
	return money >= amount

func load_data(data: Dictionary) -> void:
	if data.has("money"):
		money = float(data["money"])

func save_data() -> Dictionary:
	return {"money": money}

func get_worth() -> float:
	return money
