extends Node

var superDebug = false

# These are signals that need to be passed between different views.
# Signal between the expedition marker telling the bee the marker 
# position changed
signal expeditionMarkerUpdated(expeditionGroup: String, markerPosition: Vector2, gatheringRate: Vector4)
# Signal between the bee and expedition marker asking for a position
# of an expedition marker
signal beeGroupChanged(beeGroupNumber: String)
# Signal between the World Map Hive to the Gameport to deposit
# resources
signal beeDepositedResources(beeBody)


# Both of these signals are used to make bees in their respective worlds.
signal beeGoesToNurse(beeStats: BeeData, beePosition: Vector2)
signal beeGoesToForage(beeStats: BeeData)

# Signal between the resource node and resource node generator (and maybe bees in future)
# that says a resource node at this position has died
# signal resourceNodeDied(nodePosition)
signal hiveCellStorageChanged(amountChanged)

signal hiveCellSelected(cellType)



signal requestGlobalTemperature(entity)

# Mouse Mode is meant to only be updated from the UI elements. No game elements
# should be setting mouse mode.
enum MouseModes {Expedition, Menu, BuildMode, SelectionMode}
enum ActiveScenes {WorldMap, HiveMap}
enum Buildings {Honey, Brood, Padding, Delete, None}
enum BeeJelly {Dandelion, Lavender, Poppy, Allium}


const BuildingInformation = {
	# Building Enum: rawResourceCost, refinedResourceCost
	Buildings.Honey: [Vector4(0, 0, 0, 0), Vector3(50, 0, 10)],
	Buildings.Brood: [Vector4(0, 0, 0, 0), Vector3(50, 0, 25)],
	Buildings.Padding: [Vector4(0, 0, 0, 0), Vector3(100, 0, 30)],
	Buildings.Delete: [Vector4(0, 0, 0, 0), Vector3(0, 0, 0)],
	Buildings.None: [Vector4(0, 0, 0, 0), Vector3(0, 0, 0)]
}


const BeeJellyCost = {
	# Refined Resources
	BeeJelly.Dandelion: Vector3(2, 2, 1),
	BeeJelly.Lavender:  Vector3(2, 1, 1),
	BeeJelly.Poppy: 	Vector3(2, 2, 1),
	BeeJelly.Allium: 	Vector3(2, 0, 2)
}
# Refined Resources
const BaseBeeCost = Vector3(100,50,5)

const BuildingRefundAmount: float = .5
const BeeRefundAmount: float = 1

var currentMouseMode: MouseModes = MouseModes.Expedition
var selectedBuilding = Buildings.None

var hiveMapActive: bool = false
var worldMapActive: bool = true

var selectedHiveCell: HiveCell = null

#region Resource Variables
# Nectar, Water, Pollen, Plant Resin
# const StartingRawResources: Vector4 = Vector4.INF 
const StartingRawResources: Vector4 = Vector4(50, 25, 50, 25)

# Honey, Bee Bread, Propolis
# const StartingRefinedResources: Vector3 = Vector3.INF
# const StartingRefinedResources: Vector3 = Vector3(50, 20, 10)
const StartingRefinedResources: Vector3 = Vector3(1000, 500, 100)

const StartingBees = 5
const MaxBees = 200
var currentBees = 5

var maxResources = 100
var currentRawResources = StartingRawResources
var currentRefinedResources = StartingRefinedResources
#endregion

# Temperature variables and controls
const BaseLineTemperature = 24
var currentGlobalTemperature = BaseLineTemperature


#region Mouse Mode Functions
func getMouseMode():
	return currentMouseMode
	
func setMouseMode(nextMouseMode):
	currentMouseMode = nextMouseMode
#endregion

#region Building Functions
func setSelectedBuilding(building: Buildings):
	selectedBuilding = building

func getSelectedBuilding():
	return selectedBuilding
#endregion

#region Active Scene Functions
func isWorldMapActive():
	return worldMapActive
	
func toggleActiveScene():
	hiveMapActive = not hiveMapActive
	worldMapActive = not worldMapActive
	
func setActiveScene(activeScene: ActiveScenes):
	hiveMapActive = activeScene == ActiveScenes.HiveMap
	worldMapActive = not hiveMapActive
#endregion

#region Resource Handling
#region Overall Resource Handling
func beeDeposited(beeBody):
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

func getResourceLabelInformation():
	return [Vector4(currentRawResources), Vector3(currentRefinedResources), 
			getTotalStoredResources(), maxResources]


func hasResources(rawResources=Vector4.ZERO, refinedResources=Vector3.ZERO) -> bool:
	var rawAfterCost = currentRawResources - rawResources
	
	for x in range(4):
		if rawAfterCost[x] < 0:
			return false
	
	var refinedAfterCost = currentRefinedResources - refinedResources
	
	for x in range(3):
		if refinedAfterCost[x] < 0:
			return false
	
	return true


func spendResources(rawResources=Vector4.ZERO, refinedResources=Vector3.ZERO) -> bool:
	if not hasResources(rawResources, refinedResources):
		return false
	currentRawResources -= rawResources
	currentRefinedResources -= refinedResources
	return true


func gainResources(rawResources: Vector4= Vector4.ZERO, refinedResources: Vector3= Vector3.ZERO):
	currentRawResources += rawResources
	currentRefinedResources += refinedResources


#region Bee Making Resource Functions
func costOfBee(jellyAmounts: Vector4) -> Vector3:
	var totalRefinedResourceCost = BaseBeeCost
	totalRefinedResourceCost += jellyAmounts[0] * BeeJellyCost[BeeJelly.Dandelion]
	totalRefinedResourceCost += jellyAmounts[1] * BeeJellyCost[BeeJelly.Lavender]
	totalRefinedResourceCost += jellyAmounts[2] * BeeJellyCost[BeeJelly.Poppy]
	totalRefinedResourceCost += jellyAmounts[3] * BeeJellyCost[BeeJelly.Allium]
	return totalRefinedResourceCost
	
	
func makeBee(jellyAmounts: Vector4) -> bool:
	var beeCost = costOfBee(jellyAmounts)
	if hasResources(Vector4.ZERO, beeCost):
		spendResources(Vector4.ZERO, beeCost)
		return true
	return false
#endregion

#region Building Resource Functions
func getCellBuildingCost(building: Buildings) -> Array:
	return BuildingInformation[building]


func hasSelectedBuildingResources() -> bool:
	
	if selectedBuilding == Buildings.None or selectedBuilding == Buildings.Delete:
		return true
	
	var specificBuildingInformation = BuildingInformation[selectedBuilding]
	return hasResources(specificBuildingInformation[0], specificBuildingInformation[1])


func makeBuilding(building: Buildings) -> bool:
	var specificBuildingInformation = BuildingInformation[building]
	return spendResources(specificBuildingInformation[0], specificBuildingInformation[1])

func cancelBuilding(building: Buildings):
	var specificBuildingInformation = BuildingInformation[building]
	currentRawResources += specificBuildingInformation[0]
	currentRefinedResources += specificBuildingInformation[1]

func buildingPartialRefund(refundedBuilding: Buildings):
	var specificBuildingInformation = BuildingInformation[refundedBuilding]
	currentRawResources += specificBuildingInformation[0] * BuildingRefundAmount
	currentRefinedResources += specificBuildingInformation[1] * BuildingRefundAmount
#endregion

#endregion

#region Temperature Handling
func updateGlobalTemp():
	currentGlobalTemperature = BaseLineTemperature

func setEntitiesTemperature(specificEntity):
	specificEntity.setTemperature(currentGlobalTemperature)
#endregion 


func updateSelectedHiveCell(hiveCell):
	if selectedHiveCell != null:
		selectedHiveCell.deselectCell()
	
	selectedHiveCell = hiveCell
	selectedHiveCell.selectCell()
	hiveCellSelected.emit(hiveCell.currentState)
	
	


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.
	
