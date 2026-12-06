extends VBoxContainer
class_name ExpeditionGroupDisplay

signal bee_selected()

var beeGroupText: String
var beesInGroup: Array

var BeeIcon: Texture2D = preload("res://Images/HoneyBeeIcon.png")

func _ready():
	pass


func setLabel(newText: String):
	$Label.text = newText


func replaceBeeGroup(newBees: Array, updateDisplay: bool = true):
	beesInGroup = newBees
	
	if updateDisplay:
		displayBees()


func displayBees():
	if len(beesInGroup) > $ItemList.max_columns:
		$ItemList.custom_minimum_size = Vector2(0,180)
	elif len(beesInGroup) == 0:
		$ItemList.custom_minimum_size = Vector2(0,0)
	else:
		$ItemList.custom_minimum_size = Vector2(0,90)
		
	$ItemList.clear()
	
	for bee in beesInGroup:
		if bee != null:
			var index = $ItemList.add_item(bee.beeStats.beeName, BeeIcon)
			$ItemList.set_item_tooltip(index, bee.beeStats.tooltip)


func getSelectedBees():
	var beeArray = []
	for item in $ItemList.get_selected_items():
		beeArray.append(beesInGroup[item])
	
	return beeArray


func _on_item_list_empty_clicked(_at_position: Vector2, _mouse_button_index: int) -> void:
	$ItemList.deselect_all()


func clearSelection():
	$ItemList.deselect_all()
	

func _on_item_list_multi_selected(_index: int, _selected: bool) -> void:
	bee_selected.emit()
