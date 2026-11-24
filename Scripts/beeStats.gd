extends RefCounted
class_name BeeData

# Starting Stats, largely unchanging once established other than by aging.

# Things of note, bees forget their gathering positions when they enter the hive

@export var beeName: String

# Simulation Stats
const maxHunger = 100
var hunger: float = 100
@export var startingLongevity: float = 900
var currentLongevity: float = startingLongevity
var physicalDeclineThreshold: float = .25
var longevityScalar: float = 1

# Movement Stats
var movementSpeed: float = 200 # Pixels per second, Longevity Scalar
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

# Raw Resources
# Crop			 Basket
# Nectar, Water, Pollen, PlantResin
var rawResources: Vector4 = Vector4.ZERO
#endregion


#region Foraging Specifics
@export var homeHivePosition: Vector2 = Vector2.ZERO

var startingSearchRadius = 500

# Selection Group 0 is the standard forage selection group set to the hive
# All other selection groups are away from the hive
var beeSelectionGroup: int = 1
#endregion

#region Nursing Specifics

#endregion

# Different Positions


## Reduces the bees current longevity by the given amount
func reduceLongevity(amount: float):
	currentLongevity -= amount
	updateLongeveityScalar()

func updateLongeveityScalar():
	longevityScalar = 1 + min(0, currentLongevity/startingLongevity - physicalDeclineThreshold)
