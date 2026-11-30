extends RefCounted
class_name BeeData

# Starting Stats, largely unchanging once established other than by aging.

# Things of note, bees forget their gathering positions when they enter the hive

@export var beeName: String
# Selection Group 0 is the standard forage selection group set to the hive
# All other selection groups are away from the hive
var beeSelectionGroup: String = "0"


# Simulation Stats
var maxHunger = 100
var currentHunger: float = 100
var hungerUsage: float = 1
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
	return amount * (1 + (scalar * JellyStatModification))


func dandelionJelly(amount):
	# Downsides
	hungerUsage *= statModification(amount, -1)
	taskPointGain *= statModification(amount, -2)
	
	# Upsides
	gatheringRateScalar *= statModification(amount, 1)
	movementSpeed *= statModification(amount, 3)
	turnRadius *= statModification(amount, 3)
	
	
func lavenderJelly(amount):
	# Downsides
	taskPointGain *= statModification(amount, -1)
	movementSpeed *= statModification(amount, -2)
	turnRadius *= statModification(amount, -2)
	
	# Upsides
	gatheringRateScalar *= statModification(amount, 1)
	maxCropSize *= statModification(amount, 3)
	maxPollenBasket *= statModification(amount, 3)
	

func poppyJelly(amount):
	# Downsides
	hungerUsage *= statModification(amount, -1)
	gatheringRateScalar *= statModification(amount, -2)

	# Upsides
	resourceNodeDetectionRadius *= statModification(amount, 1)
	taskPointGain *= statModification(amount, 3)


func alliumJelly(amount):
	# Downsides
	movementSpeed *= statModification(amount, -1)
	turnRadius *= statModification(amount, -1)

	maxCropSize *= statModification(amount, -1)
	maxPollenBasket *= statModification(amount, -1)
	gatheringRateScalar *= statModification(amount, -1)
	resourceNodeDetectionRadius *= statModification(amount, -1)
	taskPointGain *= statModification(amount, -1)
	
	# Upsides
	startingLongevity *= statModification(amount ,1)
	currentLongevity *= statModification(amount ,1)
	physicalDeclineThreshold *= statModification(amount , -1)
	
	maxHunger *= statModification(amount, 1)
	currentHunger *= statModification(amount, 1)
	hungerUsage *= statModification(amount, -1)



	
