class_name ResourceNode extends Area2D

# An amount of seconds to live
var startingLongevity: float = 120.0
var currentLongevity: float
var longevityScalar: float

@export var offeredResources: Vector4 = Vector4(100, 25, 50, 25) * .75
var totalStartingResources;

# How many resources of each type are added every frame
@export var resourceGain: Vector4 

# Called when the node enters the scene tree for the first time.
func _ready():
	for x in range(4):
		offeredResources[x] *= randf_range(.8, 1.2)
	totalStartingResources = offeredResources.dot(Vector4.ONE)
	
	startingLongevity *= randf_range(.8, 1.2)
	currentLongevity = startingLongevity
	longevityScalar = currentLongevity/startingLongevity


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var debugging = false
	
	# Go down in life over time
	currentLongevity -= 1.0 * delta
	longevityScalar = currentLongevity/startingLongevity
	# Resource nodes acquire resources over time.
	offeredResources += resourceGain * delta * longevityScalar
	# Scale the resource node by size based on the amount of resources compared
	# to the starting resource amount
	var tempScale = offeredResources.dot(Vector4.ONE) /totalStartingResources * .75
	scale = Vector2(tempScale, tempScale)
	
	if currentLongevity <= 0:
		queue_free()
	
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
			queue_free()
	
