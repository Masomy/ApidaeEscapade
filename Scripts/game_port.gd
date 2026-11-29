extends Node2D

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

func _init() -> void:
	EventHandler.beeGoesToNurse.connect(buildBeeInHive)
	EventHandler.beeGoesToForage.connect(buildBeeInWorld)

func _ready():
	buildBeeInHive(null)
		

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


func _on_build_panel_item_selected(index: int) -> void:
	#print("Panel Item Selected: ", index)
	EventHandler.setSelectedBuilding(BuildPanelIndexToBuildingState[index])
	EventHandler.setMouseMode(EventHandler.MouseModes.BuildMode)


func _on_build_panel_empty_clicked(_at_position: Vector2, _mouse_button_index: int) -> void:
	#print("Build Panel Empty Space Clicked: Deselecting Items")
	%BuildPanel.deselect_all()
	EventHandler.setSelectedBuilding(EventHandler.Buildings.None)
	EventHandler.setMouseMode(EventHandler.MouseModes.Expedition)


func buildBeeInHive(beeStats: BeeData):
	var newBee = beeNurse.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	var properMap
	# If the world map is active then the hive map is the inactive map
	if EventHandler.isWorldMapActive(): 
		properMap = %InactiveMap.get_children()[0] 
	else:
		properMap = %ActiveMap.get_children()[0]
	
	properMap.add_child(newBee)


func buildBeeInWorld(beeStats: BeeData):
	var newBee = beeForager.instantiate()
	if beeStats != null:
		newBee.beeStats = beeStats
	
	var properMap
	# If the world map is active then the world map is the active map
	if EventHandler.isWorldMapActive(): 
		properMap = %ActiveMap.get_children()[0]
	else:
		properMap = %InactiveMap.get_children()[0] 
	
	properMap.add_child(newBee)
