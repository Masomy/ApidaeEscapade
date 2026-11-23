extends RefCounted
class_name BeeData

# Starting Stats, largely unchanging once established other than by aging.

# Things of note, bees forget their gathering positions when they enter the hive

# Simulation Stats
const maxHunger = 100
var hunger: float = 100
var startingLongevity: float = 100
var currentLongevity: float = startingLongevity

# Movement Stats
var movementSpeed: float = 200 # Pixels per second, Longevity Scalar
var turnRadius: float = PI # Turn radians per second, Longevity Scalar

#region Resource Stats
var maxPollenBasket: float = 20 # Longevity Scalar
var maxCropSize: float = 20
var gatheringRateScalar: float = 15
var resourceNodeDetectionRadius: float = 30 # How large a radius a bee might detect a flower

# Raw Resources
# Crop			 Basket
# Nectar, Water, Pollen, PlantResin
var rawResources: Vector4 = Vector4.ZERO
#endregion


#region Foraging Specifics
var startingSearchRadius = 500

# Selection Group 0 is the standard forage selection group set to the hive
# All other selection groups are away from the hive
var beeSelectionGroup = 1
#endregion

#region Nursing Specifics

#endregion

# Different Positions
@export var homeHivePosition: Vector2 = Vector2.ZERO
