extends RefCounted
class_name BeeData

# Starting Stats, largely unchanging once established other than by aging.

# Things of note, bees forget their gathering positions when they enter the hive

@export var beeName: String
# Selection Group 0 is the standard forage selection group set to the hive
# All other selection groups are away from the hive
#var beeSelectionGroup: String = ExpeditionHandler.HiveDefault
var beeSelectionGroup: String = ExpeditionHandler.HiveDefault
var beeAccountedFor: bool = false

# Simulation Stats
var maxHunger = 100
var currentHunger: float = 100
var hungerUsage: float = 1
@export var startingLongevity: float = 900
var currentLongevity: float = startingLongevity
var physicalDeclineThreshold: float = .25
var longevityScalar: float = 1

# Movement Stats
var movementSpeed: float = 500#200 # Pixels per second, Longevity Scalar
var turnRadius: float = PI # Turn radians per second, Longevity Scalar

func getMovementSpeed():
	return movementSpeed * longevityScalar

func getTurnRadius():
	return turnRadius * longevityScalar

#region Resource Stats
var maxPollenBasket: float = 20 # Longevity Scalar
var maxCropSize: float = 20
var gatheringRateScalar: float = 15
var resourceNodeDetectionRadius: float = 30 # How large a radius a bee might detect a flower

func getMaxPollenBasket():
	return maxPollenBasket * longevityScalar

func getMaxCropSize():
	return maxCropSize * longevityScalar

func getGatheringRateScalar():
	return gatheringRateScalar * longevityScalar
	
func getResourceDetectionRadius():
	return resourceNodeDetectionRadius * longevityScalar

#endregion


#region Nursing Stats
var maxTaskPoints: float = 50 # Maximum number of task points held
var taskPointGain: float = 10 # Number of task points gained per second

func getMaxTaskPoints():
	return maxTaskPoints * longevityScalar
	
func getTaskPointGain():
	return taskPointGain * longevityScalar
#endregion

# General Specifics not related to stats
var startingSearchRadius = 500

func getStartingSearchRadius():
	return startingSearchRadius
	
# Raw Resources
# Crop			 Basket
# Nectar, Water, Pollen, PlantResin
var rawResources: Vector4 = Vector4.ZERO



#region Foraging Specifics
@export var homeHivePosition: Vector2 = Vector2.ZERO

# Gathering Rate Percentage should always sum to 1,
# Determined by bee selection group
var gatheringRatePercentage: Vector4 = Vector4(.5, .1, .3, .1)
var expeditionPosition: Vector2 = Vector2.ZERO
#endregion


func beeUpkeep(delta: float):
	reduceLongevity(delta)
	# Address Hunger


## Reduces the bees current longevity by the given amount
func reduceLongevity(amount: float):
	currentLongevity -= amount
	updateLongeveityScalar()

func updateLongeveityScalar():
	longevityScalar = 1 + min(0, currentLongevity/startingLongevity - physicalDeclineThreshold)


const JellyStatModification = 0.01

func statModification(amount, scalar):
	return (scalar * JellyStatModification * amount)


func jellyStatModification(jellyAmounts: Vector4):
	var dandelion = jellyAmounts[0]
	var lavender = jellyAmounts[1]
	var poppy = jellyAmounts[2]
	var allium = jellyAmounts[3]
	
	# Longevity Modification
	startingLongevity *= 1 + statModification(allium ,3)
	currentLongevity *= 1 + statModification(allium ,3)
	physicalDeclineThreshold *= 1 + statModification(allium, -3)
	
	# Hunger Modification
	maxHunger *= 1 + statModification(allium, 1)
	currentHunger *= 1 + statModification(allium, 1)
	hungerUsage *= 1 + statModification(dandelion, 1) + statModification(poppy, 1) + statModification(allium, -1)
	
	# Movement Modification
	movementSpeed *= 1 + statModification(dandelion, 3) + statModification(lavender, -2) + statModification(allium ,-.5)
	turnRadius *= 1 + statModification(dandelion, 3) + statModification(lavender, -2) + statModification(allium ,-.5)
	
	# Resource Storage Modification
	maxCropSize *= 1 + statModification(lavender, 3) + statModification(allium ,-.5)
	maxPollenBasket *= 1 + statModification(lavender, 3) + statModification(allium ,-.5)
	
	# Gathering Rate Modification
	gatheringRateScalar *= 1 + statModification(dandelion, 1) + statModification(lavender, 1) + statModification(poppy, -2) + statModification(allium ,-.5)
	
	# Vision Modification
	resourceNodeDetectionRadius *= 1 + statModification(poppy, 1) + statModification(allium ,-.5)
	
	# Task Focus Modification
	taskPointGain *= 1 + statModification(dandelion, -2) + statModification(lavender, -1) + statModification(poppy, 3) + statModification(allium ,-.5)
