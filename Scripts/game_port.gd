extends Node2D

enum ControlDisplay {
	Selection,
	BuildHiveCells,
	BuildBee
}

const superDebug = true


const BuildPanelIndexToBuildingState = {
	0: EventHandler.Buildings.Honey,
	1: EventHandler.Buildings.Brood,
	2: EventHandler.Buildings.Padding,
	3: EventHandler.Buildings.Delete,
}


# Bee types
const beeForager: PackedScene = preload("res://Scenes/honeybee_forager.tscn")
const beeNurse: PackedScene = preload("res://Scenes/honeybee_nurse.tscn")

# Selected Jelly Amounts: Dandelion, Lavender, Poppy, Allium
var selectedJellyAmounts: Vector4i = Vector4i.ZERO

func _init() -> void:
	EventHandler.beeGoesToNurse.connect(buildBeeInHive)
	EventHandler.beeGoesToForage.connect(buildBeeInWorld)

func _ready():
	buildBeeInHive(null, Vector2.ZERO)
	EventHandler.hiveCellSelected.connect(selectProperHivePanel)
	updateBeeResourceCostLabel()
		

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

#region Main Control Panel
func setControlPanel(activeControls: ControlDisplay):
	match activeControls:
		ControlDisplay.Selection:
			%BuildPanel.visible = false
			%MakeBeePanel.visible = false
		ControlDisplay.BuildHiveCells:
			%BuildPanel.visible = true
			%MakeBeePanel.visible = false
		ControlDisplay.BuildBee:
			%MakeBeePanel.visible = true
			%BuildPanel.visible = false


func selectProperHivePanel(selectedCellState: HiveCell.CellState):
	match selectedCellState:
		HiveCell.CellState.Brood:
			setControlPanel(ControlDisplay.BuildBee)
		_:
			setControlPanel(ControlDisplay.BuildHiveCells) 
	
	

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
	var newBee: Nurse = beeNurse.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	var properMap
	# If the world map is active then the hive map is the inactive map
	if EventHandler.isWorldMapActive(): 
		properMap = %InactiveMap.get_children()[0] 
	else:
		properMap = %ActiveMap.get_children()[0]
	
	newBee.position = beePosition
	
	properMap.add_child(newBee)


func buildBeeInWorld(beeStats: BeeData):
	var newBee: Forager = beeForager.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	var properMap
	# If the world map is active then the world map is the active map
	if EventHandler.isWorldMapActive(): 
		properMap = %ActiveMap.get_children()[0]
	else:
		properMap = %InactiveMap.get_children()[0] 
	
	newBee.position = beeStats.homeHivePosition
	properMap.add_child(newBee)
#endregion
