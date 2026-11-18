extends Node2D

const superDebug = true

# Nectar, Water, Pollen, Plant Resin
const StartingRawResources: Vector4 = Vector4(50, 25, 50, 25)
# Honey, Bee Bread, Propolis
const StartingRefinedResources: Vector3 = Vector3(50, 20, 10)

const StartingBees = 5
const MaxBees = 200
var currentBees = 5

var maxResources = 100
var currentRawResources = StartingRawResources
var currentRefinedResources = StartingRefinedResources

# Temperature variables and controls
const BaseLineTemperature = 24
var currentGlobalTemperature = BaseLineTemperature

func _init() -> void:
	EventHandler.beeDepositedResources.connect(beeDepositedResources)
	EventHandler.hiveCellStorageChanged.connect(updateMaxResources)

# Called when the node enters the scene tree for the first time.
func _ready():
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	updateLabels()

#region Resource Handling
func beeDepositedResources(beeBody):
	var addedRawResources = beeBody.depositResourceAmount()
	
	if addedRawResources == Vector4.ZERO:
		return
	
	var remainingHiveSpace = maxResources - getTotalStoredResources()
	
	if remainingHiveSpace < 0:
		beeBody.giveResources(addedRawResources)
		return

	var resourceSpaceRatio = remainingHiveSpace / addedRawResources.dot(Vector4.ONE)
	# If there is space left in the hive for resoruces then add all given resoruces
	if  resourceSpaceRatio > 1:
		currentRawResources += addedRawResources
	else:
		# There is no space in the hive so take an even amount of the maximum
		# and return the leftovers to the bee.
		currentRawResources += addedRawResources * resourceSpaceRatio
		beeBody.giveResources(addedRawResources * (1 - resourceSpaceRatio))

func updateMaxResources(amountChanged):
	if superDebug:
		print("Max Resource Change: ", amountChanged)
		print("Before: ", maxResources)
		
	maxResources += amountChanged
	
	if superDebug:
		print("After: ", maxResources)

func getTotalStoredResources():
	return currentRawResources.dot(Vector4.ONE) + currentRefinedResources.dot(Vector3.ONE)

#endregion

#region Temperature Handling
func updateGlobalTemp():
	currentGlobalTemperature = BaseLineTemperature

func setEntitiesTemperature(specificEntity):
	specificEntity.setTemperature(currentGlobalTemperature)
#endregion

#region Update Labels
func updateLabels():
	updateRawResources()
	#updateRefinedResources()
	#updateTotalResources()

func updateRawResources():
	#var updateText = "Nectar: %d, Water: %d, Pollen %d, Plant Resin: %d"
	#updateText = updateText % [currentRawResources[0], currentRawResources[1], currentRawResources[2], currentRawResources[3]]
	var updateText = "Nectar: %d, Water: %d, Pollen %d, Plant Resin: %d  "
	updateText += "\nHoney: %d, Bee Bread: %d, Propolis: %d  \n  Total Resources: %d/%d  "
	updateText = updateText % [currentRawResources[0], currentRawResources[1], currentRawResources[2], 
								currentRawResources[3], currentRefinedResources[0], currentRefinedResources[1], 
								currentRefinedResources[2], getTotalStoredResources(), maxResources]
	$"Main Scene/ResourceLabels/RawResources".text = updateText

#endregion

#region Swapping Maps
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
	
func _unhandled_input(event: InputEvent) -> void:
	# fix by ArdaE https://github.com/godotengine/godot/issues/17326#issuecomment-431186323
	if event is InputEventMouse:
		var mouseEvent = event.duplicate()
		mouseEvent.position = get_global_transform_with_canvas().affine_inverse() * event.position
		%ActiveMap._unhandled_input(mouseEvent)
	else:
		%ActiveMap._unhandled_input(event)


#endregion
