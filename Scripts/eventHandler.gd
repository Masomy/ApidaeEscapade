extends Node

var superDebug = false

#region signals
# These are signals that need to be passed between different views.
@warning_ignore("unused_signal")
signal newSelectedMarker(newMarker: String)
@warning_ignore("unused_signal")
signal newGatheringScalar(expeditionGroup: String, gatheringPercentage: Vector4)

# Signal between the expedition marker telling the bee the marker 
# position changed
@warning_ignore("unused_signal")
signal expeditionMarkerUpdated(expeditionGroup: String, markerPosition: Vector2, gatheringRate: Vector4)
# Signal between the bee and expedition marker asking for a position
# of an expedition marker
@warning_ignore("unused_signal")
signal beeGroupChanged(beeGroupNumber: String)
# Signal between the World Map Hive to the Gameport to deposit
# resources
@warning_ignore("unused_signal")
signal beeDepositedResources(beeBody)


# Both of these signals are used to make bees in their respective worlds.
@warning_ignore("unused_signal")
signal beeGoesToNurse(beeStats: BeeData, beePosition: Vector2)
@warning_ignore("unused_signal")
signal beeGoesToForage(beeStats: BeeData)

# Signal between the resource node and resource node generator (and maybe bees in future)
# that says a resource node at this position has died
# signal resourceNodeDied(nodePosition)
@warning_ignore("unused_signal")
signal hiveCellStorageChanged(amountChanged)

signal hiveCellSelected(cellType)

@warning_ignore("unused_signal")
signal requestGlobalTemperature(entity)
#endregion

#region Enums
# Mouse Mode is meant to only be updated from the UI elements. No game elements
# should be setting mouse mode.
enum MouseModes {Expedition, Menu, BuildMode, SelectionMode}
enum ActiveScenes {WorldMap, HiveMap}
enum Buildings {Honey, Brood, Padding, Delete, None}
enum BeeJelly {Dandelion, Lavender, Poppy, Allium}
#endregion

#region Types to costs
var BuildingInformation = {
	# Building Enum: rawResourceCost, refinedResourceCost
	Buildings.Honey: [Vector4(0, 0, 0, 0), Vector3(25, 0, 5)],
	Buildings.Brood: [Vector4(0, 0, 0, 0), Vector3(50, 0, 25)],
	Buildings.Padding: [Vector4(0, 0, 0, 0), Vector3(100, 0, 30)],
	Buildings.Delete: [Vector4(0, 0, 0, 0), Vector3(0, 0, 0)],
	Buildings.None: [Vector4(0, 0, 0, 0), Vector3(0, 0, 0)]
}

var BeeJellyCost = {
	# Refined Resources
	BeeJelly.Dandelion: Vector3(1, 2, 1),
	BeeJelly.Lavender:  Vector3(1, 1, 1),
	BeeJelly.Poppy: 	Vector3(1, 2, 1),
	BeeJelly.Allium: 	Vector3(1, 0, 2)
}

var RefinedResourceCost = {
	# 1 of given resource = Amount of raw resources
	"Honey": Vector4(2,0,0,0),
	"Bee Bread": Vector4(1, 0, 2, 0),
	"Propolis": Vector4(1, 1, 1, 2),
}
#endregion

#region Task Related Variables
# Refinement Vars/consts
const BaseRefinementRatio := Vector3(5,3,2) # Refinement ratio: Honey, Bee Bread, Propolis
var currentRefinementRatio := BaseRefinementRatio

const MaxRefinementOutput : int = 10

const BaseBeeCost := Vector3(75,25,5) # Base Bee Cost in Refined Resources


const BuildingRefundAmount: float = .5
var selectedBuilding: Buildings = Buildings.None

var selectedHiveCell: HiveCell = null
#endregion

var currentMouseMode: MouseModes = MouseModes.Expedition
var hiveMapActive: bool = false
var worldMapActive: bool = true



#region Resource Variables
# Nectar, Water, Pollen, Plant Resin
const StartingRawResources: Vector4 = Vector4(200, 25, 100, 50)

# Honey, Bee Bread, Propolis
const StartingRefinedResources: Vector3 = Vector3(100, 50, 30)

var maxResources = 100
var currentRawResources = StartingRawResources
var currentRefinedResources = StartingRefinedResources
#endregion

const StartingBees = 10
const MaxBees = 200
var currentBees = 0
var currentTiles = 2600 # Set to 2600 because thats the number of starting tiles which decrement by 1

#region Score Variables
const singleBeeScore = 200
const singleTileScore = 100
const unrefinedResourceScore = .5
const refinedResourceScore = 1
const neededHoneyStockPile = 1500
var hasWon
var totalScore = 0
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

func updateSelectedHiveCell(hiveCell):
	if selectedHiveCell != null:
		selectedHiveCell.deselectCell()
	
	selectedHiveCell = hiveCell
	selectedHiveCell.selectCell()
	hiveCellSelected.emit(hiveCell.currentState)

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
	if isWorldMapActive():
		print("World Map Active")
	else:
		print("Hive Map Active")
	
func setActiveScene(activeScene: ActiveScenes):
	hiveMapActive = activeScene == ActiveScenes.HiveMap
	worldMapActive = not hiveMapActive
#endregion

#region Resource Handling
#region External Sources Resource Handling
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
#endregion

#region Display resource handling
func getTotalStoredResources():
	return currentRawResources.dot(Vector4.ONE) + currentRefinedResources.dot(Vector3.ONE)

func getResourceLabelInformation():
	return [Vector4(currentRawResources), Vector3(currentRefinedResources), 
			getTotalStoredResources(), maxResources]
#endregion

#region General Purpose internal resource handling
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
#endregion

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

#region Resource Refinement functions
func refineCurrentRefinementRatio():
	var amountRefined: Vector3 = currentRefinementRatio.normalized() * MaxRefinementOutput
	var honeyCost = amountRefined[0] * RefinedResourceCost["Honey"]
	var beeBreadCost = amountRefined[1] * RefinedResourceCost["Bee Bread"]
	var propolisCost = amountRefined[2] * RefinedResourceCost["Propolis"]
	
	# Refinement order is based on the reverse of which resource is most likely to get stuck first
	# Aka which resource is dependent on the most types of raw resources
	
	# Note: You can make each of these functions smarter by including in the else
	# statements the reduced amount of resources you could make
	if hasResources(propolisCost):
		spendResources(propolisCost)
		currentRefinedResources[2] += amountRefined[2]
	
	if hasResources(honeyCost):
		spendResources(honeyCost)
		currentRefinedResources[0] += amountRefined[0]

	if hasResources(beeBreadCost):
		spendResources(beeBreadCost)
		currentRefinedResources[1] += amountRefined[1]
#endregion

#endregion

#region Temperature Handling
func updateGlobalTemp():
	currentGlobalTemperature = BaseLineTemperature

func setEntitiesTemperature(specificEntity):
	specificEntity.setTemperature(currentGlobalTemperature)
#endregion 


func endGame():
	hasWon = currentRefinedResources[0] >= neededHoneyStockPile
	#calculateScore()
	get_tree().change_scene_to_file("res://Scenes/score_screen.tscn")


func calculateScore():
	totalScore = 0
	totalScore += currentRawResources.dot(Vector4.ONE) * unrefinedResourceScore
	totalScore += currentRefinedResources.dot(Vector3.ONE) * refinedResourceScore
	totalScore -= refinedResourceScore * neededHoneyStockPile 
	totalScore += currentBees * singleBeeScore
	totalScore += currentTiles * singleTileScore
	

func getIndividualScores():
	var score = 0
	var rawResourceScoreTemp = currentRawResources.dot(Vector4.ONE) * unrefinedResourceScore
	score += rawResourceScoreTemp
	var refinedResourceScoreTemp = currentRefinedResources.dot(Vector3.ONE) * refinedResourceScore
	refinedResourceScoreTemp -= refinedResourceScore * neededHoneyStockPile 
	score += refinedResourceScoreTemp
	var beeScore = currentBees * singleBeeScore
	score += beeScore
	var hiveScore = currentTiles * singleTileScore
	score += hiveScore
	return [rawResourceScoreTemp, refinedResourceScoreTemp, beeScore, hiveScore, score]
	

var currentAudioTime = 0.0
func pauseAduio(status: bool):
	if not status:
		currentAudioTime = $AudioStreamPlayer.get_playback_position()
		$AudioStreamPlayer.playing = status	
	else:
		$AudioStreamPlayer.play(currentAudioTime)
	
