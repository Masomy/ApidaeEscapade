extends Node2D

enum ControlDisplay {
	Selection,
	BuildHiveCells,
	BuildBee
}

const superDebug = true


var BuildPanelIndexToBuildingState = {
	0: EventHandler.Buildings.Honey,
	1: EventHandler.Buildings.Brood,
	#2: EventHandler.Buildings.Padding,
	2: EventHandler.Buildings.Delete,
}

var BuildPanelToolTips = {
	0: "Honey Comb:
		Used to store and refine resources over time
		Cost:
			Honey: %.2f
			Bee Bread: %.2f
			Propolis: %.2f" % vector3toArray(EventHandler.BuildingInformation[EventHandler.Buildings.Honey][1]),
	1: "Brood Comb:
		Used to make new bees
		Cost:
			Honey: %.2f
			Bee Bread: %.2f
			Propolis: %.2f" % vector3toArray(EventHandler.BuildingInformation[EventHandler.Buildings.Brood][1]),
	2: "Delete Comb:
		Deletes the clicked building and refunds some resources",
}


# Bee types
const BeeForager: PackedScene = preload("res://Scenes/honeybee_forager.tscn")
const BeeNurse: PackedScene = preload("res://Scenes/honeybee_nurse.tscn")

# Selected Jelly Amounts: Dandelion, Lavender, Poppy, Allium
var selectedJellyAmounts: Vector4i = Vector4i.ZERO

const BeeGroupDisplay: PackedScene = preload("res://Scenes/bee_group_display.tscn")
var expeditionGroupDisplays: Dictionary[String, ExpeditionGroupDisplay] = {
	
}
var beesByExpeditionGroup: Dictionary[String, Array] = {
	ExpeditionHandler.HiveDefault: [],
	ExpeditionHandler.WorldDefault: []
}
var beeNumber := 0

func _init() -> void:
	EventHandler.beeGoesToNurse.connect(buildBeeInHive)
	EventHandler.beeGoesToForage.connect(buildBeeInWorld)


func _ready():
	print("____________________________________")
	print("Game Setup")
	EventHandler.hiveCellSelected.connect(selectProperHivePanel)
	for x in range(EventHandler.StartingBees):
			buildBeeInHive(null, Vector2.ZERO)
	updateBeeResourceCostLabel()
	updateAllBeeDisplays()
	addToolTips()
	print("____________________________________")
	print("Game Start")
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	updateLabels()
	

func updateLabels():
	var updateText = "Nectar: %d, Water: %d, Pollen %d, Plant Resin: %d  "
	updateText += "\nHoney: %d, Bee Bread: %d, Propolis: %d  \n  Total Resources: %d/%d  "
	var labelInformation = EventHandler.getResourceLabelInformation()
	var rawResources = labelInformation[0]
	var refinedResources = labelInformation[1]
	updateText = updateText % [rawResources[0], rawResources[1], rawResources[2], 
								rawResources[3], refinedResources[0], refinedResources[1], 
								refinedResources[2], labelInformation[2], labelInformation[3]]
	$"%resourceLabel".text = updateText
	%"Time Tracking Label".text = "Time Till Winter:
		%d:%02d" % getTimeTillWinter()


func getTimeTillWinter():
	var totalTime = $Timer.time_left
	return [int(totalTime/60), int(fmod(totalTime, 60))]
	


func addToolTips():
	for x in range(%BuildPanel.item_count):
		%BuildPanel.set_item_tooltip(x, BuildPanelToolTips[x])


#region Manage Bees
func addBeeToGroup(group: String, bee: Node):
	if beesByExpeditionGroup.has(group):
		beesByExpeditionGroup[group].append(bee)
	else:
		beesByExpeditionGroup[group] = [bee]


func removeBeeFromGroup(group: String, bee: Node):
	if beesByExpeditionGroup.has(group):
		beesByExpeditionGroup[group].erase(bee)


func changeBeeGroup(newGroup: String, bee: Node):
	removeBeeFromGroup(bee.beeStats.beeSelectionGroup, bee)
	addBeeToGroup(newGroup, bee)


func beeBeingDespawned(bee: Node):
	var beeExpeditionGroup = bee.beeStats.beeSelectionGroup
	beesByExpeditionGroup[beeExpeditionGroup].erase(bee)
	updateBeeDisplay(beeExpeditionGroup)


#region Manage bee display
## Resets the entire bee display instead of just adding a bee group
# Also updates it visually 
func updateAllBeeDisplays():
	for expeditionGroup in beesByExpeditionGroup.keys():
		updateBeeDisplay(expeditionGroup)
		


func updateBeeDisplay(expeditionGroup: String):
	if not expeditionGroupDisplays.has(expeditionGroup):
		makeExpeditionGroupDisplay(expeditionGroup)
	
	expeditionGroupDisplays[expeditionGroup].replaceBeeGroup(beesByExpeditionGroup[expeditionGroup])


func makeExpeditionGroupDisplay(expeditionGroup: String):
	var beeDisplay = BeeGroupDisplay.instantiate()
	expeditionGroupDisplays[expeditionGroup] = beeDisplay
	%BeeBoxContainer.add_child(beeDisplay)
	beeDisplay.setLabel(expeditionGroup)
	beeDisplay.bee_selected.connect(beeSelected)
	
	
#endregion
#endregion


#region Main Control Panel
func setControlPanel(activeControls: ControlDisplay):
	match activeControls:
		ControlDisplay.Selection:
			%BeeSelectionPanel.visible = true
			%BuildPanel.visible = false
			%MakeBeePanel.visible = false
			_on_build_panel_empty_clicked(Vector2.ZERO, 0)
		ControlDisplay.BuildHiveCells:
			%BuildPanel.visible = true
			%BeeSelectionPanel.visible = false
			%MakeBeePanel.visible = false
		ControlDisplay.BuildBee:
			%MakeBeePanel.visible = true
			%BeeSelectionPanel.visible = false
			%BuildPanel.visible = false


func selectProperHivePanel(selectedCellState: HiveCell.CellState):
	match selectedCellState:
		HiveCell.CellState.Brood:
			setControlPanel(ControlDisplay.BuildBee)
		_:
			setControlPanel(ControlDisplay.BuildHiveCells) 
	

#region Bee Selection Panel
func clearAllSelections():
	for expeditionGroup in expeditionGroupDisplays.keys():
		expeditionGroupDisplays[expeditionGroup].clearSelection()


func beeSelected():
	setControlPanel(ControlDisplay.Selection)


func _on_clear_selection_pressed() -> void:
	clearAllSelections()


func _on_add_bees_to_group_pressed() -> void:
	var newGroup = %BeeSelectionPanel/MarginContainer/HBoxContainer/LineEdit.text
	var creatingNewGroup = not expeditionGroupDisplays.has(newGroup)
	
	for expeditionGroup in expeditionGroupDisplays.keys():
		var selectedBees = expeditionGroupDisplays[expeditionGroup].getSelectedBees()
		for bee in selectedBees:
			changeBeeGroup(newGroup, bee)
			bee.changeExpeditionGroup(newGroup, false)
	
	clearAllSelections()
	updateAllBeeDisplays()
	
	
	if creatingNewGroup:
		updateResourceRatio()
	
	EventHandler.beeGroupChanged.emit(newGroup)


func _on_line_edit_text_changed(new_text: String) -> void:
	EventHandler.newSelectedMarker.emit(new_text)
	

func updateResourceRatio(_value:float=0):
	var group = %BeeSelectionPanel/MarginContainer/HBoxContainer/LineEdit.text
	var nectar = %BeeSelectionPanel/MarginContainer4/GridContainer/NectarInput.value
	var water = %BeeSelectionPanel/MarginContainer4/GridContainer/WaterInput.value
	var pollen = %BeeSelectionPanel/MarginContainer4/GridContainer/PollenInput.value
	var resin = %BeeSelectionPanel/MarginContainer4/GridContainer/ResinInput.value
	EventHandler.newGatheringScalar.emit(group, Vector4(nectar, water, pollen, resin))


#region Resource Ratio Input

#endregion


#endregion

#region Build Panel
func _on_build_panel_item_selected(index: int) -> void:
	#print("Panel Item Selected: ", index)
	EventHandler.setSelectedBuilding(BuildPanelIndexToBuildingState[index])
	EventHandler.setMouseMode(EventHandler.MouseModes.BuildMode)


func _on_build_panel_empty_clicked(_at_position: Vector2, _mouse_button_index: int) -> void:
	#print("Build Panel Empty Space Clicked: Deselecting Items")
	%BuildPanel.deselect_all()
	EventHandler.setSelectedBuilding(EventHandler.Buildings.None)
	EventHandler.setMouseMode(EventHandler.MouseModes.Expedition)
#endregion

#region Make bee Panel
func updateBeeResourceCostLabel():
	var refinedResourceCost = EventHandler.costOfBee(selectedJellyAmounts)
	var labelText = "Cost:\nHoney: %3d, Bee Bread: %3d, Propolis: %3d"
	labelText = labelText % [refinedResourceCost[0], refinedResourceCost[1], refinedResourceCost[2] ]
	%MakeBeePanel/BeeResourceCostLabel.text = labelText


func _on_build_bee_pressed() -> void:
	print("Build Bee Button Pressed")
	EventHandler.selectedHiveCell.buildBee(selectedJellyAmounts)


func _on_cancel_bee_pressed() -> void:
	EventHandler.selectedHiveCell.cancelBee()


#region Text Input changed
func _on_dandelion_input_value_changed(value: float) -> void:
	@warning_ignore("narrowing_conversion")
	selectedJellyAmounts[0] = value
	updateBeeResourceCostLabel()


func _on_lavender_input_value_changed(value: float) -> void:
	@warning_ignore("narrowing_conversion")
	selectedJellyAmounts[1] = value
	updateBeeResourceCostLabel()


func _on_poppy_input_value_changed(value: float) -> void:
	@warning_ignore("narrowing_conversion")
	selectedJellyAmounts[2] = value
	updateBeeResourceCostLabel()


func _on_allium_input_value_changed(value: float) -> void:
	@warning_ignore("narrowing_conversion")
	selectedJellyAmounts[3] = value
	updateBeeResourceCostLabel()
#endregion


#endregion



#endregion

func changeMainScenes():
	# Determine the active and inactive map by the current active scene
	var activeMapSwap = %ActiveMap.get_children()[0]
	var inactiveMapSwap = %InactiveMap.get_children()[0]
	
	activeMapSwap.inactiveCameraView()
	
	# Remove the children
	%ActiveMap.remove_child(activeMapSwap)
	%InactiveMap.remove_child(inactiveMapSwap)
	# Add the children
	%ActiveMap.add_child(inactiveMapSwap)
	%InactiveMap.add_child(activeMapSwap)
	
	# Swap which scene is considered active(used in interaction in other code)
	EventHandler.toggleActiveScene()
	
	if EventHandler.isWorldMapActive():
		setControlPanel(ControlDisplay.Selection)
	else:
		setControlPanel(ControlDisplay.BuildHiveCells)
	

#region Build Bees
func buildBeeInHive(beeStats: BeeData, beePosition: Vector2):
	var newBee: Nurse = BeeNurse.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	var beeGroup = newBee.beeStats.beeSelectionGroup
	addBeeToGroup(beeGroup, newBee)
	newBee.beeBeingDespawned.connect(beeBeingDespawned)
		
	if not newBee.beeStats.beeAccountedFor:
		newBee.beeStats.beeAccountedFor = true
		newBee.beeStats.beeName = "Bee %d" % beeNumber
		beeNumber += 1
		EventHandler.currentBees += 1
		updateBeeDisplay(beeGroup)
	
	var properMap
	# If the world map is active then the hive map is the inactive map
	if EventHandler.isWorldMapActive(): 
		properMap = %InactiveMap.get_children()[0] 
	else:
		properMap = %ActiveMap.get_children()[0]
	
	newBee.position = beePosition
	properMap.add_child(newBee)


func buildBeeInWorld(beeStats: BeeData):
	var newBee: Forager = BeeForager.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	addBeeToGroup(newBee.beeStats.beeSelectionGroup, newBee)
	newBee.beeBeingDespawned.connect(beeBeingDespawned)
	
	if not newBee.beeStats.beeAccountedFor:
		newBee.beeStats.beeAccountedFor = true
		newBee.beeStats.beeName = "Bee %d" % beeNumber
		EventHandler.currentBees += 1
		beeNumber += 1
	
	var properMap
	# If the world map is active then the world map is the active map
	if EventHandler.isWorldMapActive(): 
		properMap = %ActiveMap.get_children()[0]
	else:
		properMap = %InactiveMap.get_children()[0] 
	
	newBee.position = beeStats.homeHivePosition
	properMap.add_child(newBee)
	
	 
#endregion


func _on_end_game_button_pressed() -> void:
	EventHandler.endGame()


func vector3toArray(theVector: Vector3):
	var finished = []
	for x in range(3):
		finished.append(theVector[x])
	return finished


func _on_audio_button_toggled(toggled_on: bool) -> void:
	EventHandler.pauseAduio(toggled_on)
