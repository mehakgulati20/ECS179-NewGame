## Between-wave shop.
class_name HarborMenu
extends MenuPanel

signal purchase_requested(upgrade: UpgradeDefinition)
signal set_sail_requested

var _wave := 0
var _restore := 0.0
var _shop: UpgradeShop
var _upgrades: Array[UpgradeDefinition] = []


func open(wave: int, purse: int, restore: float, shop: UpgradeShop, upgrades: Array[UpgradeDefinition]) -> void:
	_wave = wave
	_restore = restore
	_shop = shop
	_upgrades = upgrades
	refresh(purse)
	show_menu()


func refresh(purse: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var focused_index := column.get_children().find(focused) if focused else -1
	clear_column()
	add_label("Dawn breaks. Wave %d survived." % _wave, 30, Color(1, 0.85, 0.55))
	add_label("Embers to spend: %d       Setting sail restores %d light." % [purse, roundi(_restore)], 16)
	for upgrade in _upgrades:
		var level := _shop.level_of(upgrade)
		var text := ""
		if _shop.is_maxed(upgrade):
			text = "%s  (max)  -  %s" % [upgrade.display_name, upgrade.description]
		else:
			text = "%s  Lv %d -> %d   [%d embers]  -  %s" % [
				upgrade.display_name, level, level + 1, _shop.next_cost(upgrade), upgrade.description]
		var button := add_button(text, purchase_requested.emit.bind(upgrade))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 56)
		button.disabled = not _shop.can_buy(upgrade, purse)
	add_button("Set sail  (wave %d)" % (_wave + 1), _on_set_sail)
	if focused_index >= 0 and focused_index < column.get_child_count():
		var again := column.get_child(focused_index) as Button
		if again and not again.disabled:
			_focus_later.call_deferred(again)
			return
	_focus_first_button.call_deferred()


## The button may be gone by the time the deferred call runs (two refreshes in one frame), so check before focusing instead of trusting the reference.
func _focus_later(button: Button) -> void:
	if is_instance_valid(button) and button.is_inside_tree() and not button.disabled:
		button.grab_focus()


func _on_set_sail() -> void:
	hide_menu()
	set_sail_requested.emit()
