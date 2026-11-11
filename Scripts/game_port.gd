extends Node2D

const superDebug = true

# Nectar, Water, Pollen, Plant Resin
const StartingRawResources: Vector4 = Vector4(50, 25, 50, 25)
# Honey, Bee Bread, Propolis
const StartingRefinedResources: Vector3 = Vector3(50, 20, 10)

const StartingBees = 5
const MaxBees = 200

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

# Resource 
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

# Update Labels
func updateLabels():
	updateRawResources()
	updateRefinedResources()
	updateTotalResources()

func updateRawResources():
	var updateText = "Nectar: %d, Water: %d, Pollen %d, Plant Resin: %d"
	updateText = updateText % [currentRawResources[0], currentRawResources[1], currentRawResources[2], currentRawResources[3]]
	
	$"Main Scene/ResourceLabels/RawResources".text = updateText

func updateRefinedResources():
	var updateText = "Honey: %d, Bee Bread: %d, Propolis: %d" 
	updateText = updateText % [currentRefinedResources[0], currentRefinedResources[1], currentRefinedResources[2]]
	$"Main Scene/ResourceLabels/RefinedResources".text = updateText
	
func updateTotalResources():
	var updateText = "Total Resources: %d/%d"
	updateText = updateText % [getTotalStoredResources(), maxResources]
	$"Main Scene/ResourceLabels/TotalResources".text = updateText

func updateMaxResources(amountChanged):
	if superDebug:
		print("Max Resource Change: ", amountChanged)
		print("Before: ", maxResources)
		
	maxResources += amountChanged
	
	if superDebug:
		print("After: ", maxResources)

func getTotalStoredResources():
	return currentRawResources.dot(Vector4.ONE) + currentRefinedResources.dot(Vector3.ONE)

# Temperature Functions
func getCurrentTemperature(specificEntity):
	return currentGlobalTemperature
