extends Node2D

const superDebug = true


const BuildPanelIndexToBuildingState = {
	0: EventHandler.Buildings.Honey,
	1: EventHandler.Buildings.Brood,
	2: EventHandler.Buildings.Padding,
	3: EventHandler.Buildings.Delete,
}

# Temperature variables and controls
const BaseLineTemperature = 24
var currentGlobalTemperature = BaseLineTemperature

# Called when the node enters the scene tree for the first time.
func _ready():
	EventHandler.beeTransferSuccessProgram.connect()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	updateLabels()

#region Temperature Handling
func updateGlobalTemp():
	currentGlobalTemperature = BaseLineTemperature

func setEntitiesTemperature(specificEntity):
	specificEntity.setTemperature(currentGlobalTemperature)
#endregion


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
	print("Panel Item Selected: ", index)
	EventHandler.setSelectedBuilding(BuildPanelIndexToBuildingState[index])
	EventHandler.setMouseMode(EventHandler.MouseModes.BuildMode)


func _on_build_panel_empty_clicked(at_position: Vector2, mouse_button_index: int) -> void:
	print("Build Panel Empty Space Clicked: Deselecting Items")
	%BuildPanel.deselect_all()
	EventHandler.setSelectedBuilding(EventHandler.Buildings.None)
	EventHandler.setMouseMode(EventHandler.MouseModes.Expedition)
	
