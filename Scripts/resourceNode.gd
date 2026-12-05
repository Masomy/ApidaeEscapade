class_name ResourceNode extends Area2D

const superDebug = false

signal resourceNodeDied(location)

const ResourceModification = 3

const maxSize = 3 # Equates to about 300 resources
const minSize = .1 # Equates to 10 resources
const maxSizeResouces = 700.0 * ResourceModification
const minSizeResources = 10.0


# Old Age threshold, the percentage of its life lived
const physicalDeclineThreshold = .25


# Stats to be assigned on generation
var startingLongevity: float # Amount of seconds to live
var offeredResources: Vector4 = Vector4.ZERO # Resources in the node
var totalStartingResources: float = 0
var resourceGain: Vector4 # Resources gained per second
# position

var currentLongevity: float
var longevityScalar: float

# Called when the node enters the scene tree for the first time.
func _ready():
	pass
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var debugging = false
	
	# Go down in life over time
	currentLongevity -= 1.0 * delta
	# Start reducing the resource production of the node when it gets to old age
	longevityScalar = 1 + min(0, currentLongevity/startingLongevity-physicalDeclineThreshold)
	
	# Resource nodes acquire resources over time.
	offeredResources += resourceGain * delta * longevityScalar
	
	# Scale the resource node by size based on the amount of resources compared
	# to the starting resource amount
	var tempScale = offeredResources.dot(Vector4.ONE)
	tempScale = remap(tempScale, minSizeResources, maxSizeResouces, minSize, maxSize)
	tempScale = clamp(tempScale, minSize, maxSize)
	scale = Vector2(tempScale, tempScale)
	
	if currentLongevity <= 0:
		nodeDied()
	
	if debugging:
		print("____________________________________")
		print("Current Longevity: ", currentLongevity)
		print("Current Longevity Scalar: ", longevityScalar)
		print("Resource Gain: ", resourceGain * delta * longevityScalar)
		print("Remaining Resources: ", offeredResources)
		print("Current Scale: ", scale)
		print("____________________________________")

func _on_body_entered(body):
	# Handle bee colisions
	if body.is_in_group("Bee") && body.canGather:
		#The bee gathers resources
		offeredResources = body.gather_resources(offeredResources, position)
		if offeredResources == Vector4.ZERO:
			resourceNodeDied.emit(position)
			nodeDied()

func nodeDied():
	#EventHandler.resourceNodeDied.emit(position) #Used for if I make bees detect flower death
	resourceNodeDied.emit(position)
	if superDebug:
		printStats()
	queue_free()

func printStats():
	print("____________________________________")
	print("Resources: %v" % offeredResources)
	print("Gain: %v" % resourceGain)
	print("Longevity: %f" % currentLongevity)
	print("Longevity Scalar: %f" % longevityScalar)
	print("____________________________________")
