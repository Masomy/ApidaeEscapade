extends CharacterBody2D

# Debugging Variables
@export var beeName: String
const superDebug = false
const processDebug = false
const gatherResourcesDebug = false
const selectResourceNodeDebug = false
const flowerDetectionDebug = false
const stateDebugging = false

# Starting Stats, largely unchanging once established other than by aging.
# Movement Stats
var flightSpeed: float = 200 # Pixels per second
var turnRadius: float = PI # Turn radians per second

# Simulation Stats
var hunger = 100
var longevity = 100

# Resource Stats
var maxPollenBasket: int = 20
var maxCropSize: int = 20
var gatheringRateScalar: int = 15
var resourceNodeDetectionRadius: int = 30 # How large a radius a bee might detect a flower

# Resource Constants
const fullThreshold: float = 0.8

# Gathering Rate Percentage should always sum to 1
var gatheringRatePercentage: Vector4 = Vector4(.5, .1, .3, .1)
# Raw Resources
# Crop			 Basket
# Nectar, Water, Pollen, PlantResin
var rawResources: Vector4 = Vector4.ZERO

# State Machine
var currentState = 0
# Selection Group 0 is the standard forage selection group set to the hive
# All other selection groups are away from the hive
var beeSelectionGroup = 1
var canGather = true
# Travel to expedition determiens whether the bee is doing passive foraging or 
# is going to an expedition point. Will be controlled by a UI in the future.
var initialExpeditionTravel = false
const startingSearchRadius = 500
var searchRadius = 500

# Different Positions
@export var homeHivePosition: Vector2
var expeditionPosition: Vector2
var resourceNodePositions: Dictionary = {}

var targetDistanceThreshold: int = 125

# Movement Necesities
var currentRotation: float = 0
var targetRotation: float = 0
var targetPosition: Vector2


# Called when the node enters the scene tree for the first time.
func _ready():
	targetPosition = position
	set_state(-1, "Spawned In")
	$FlowerDetection.scale = Vector2(resourceNodeDetectionRadius, resourceNodeDetectionRadius)
	EventHandler.expeditionMarkerUpdated.connect(updateExpedition)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	#region AI handling
	match currentState:
		# Non 0 states set new positions
		-1: # Go to a new random location. This is the error handling state
			# If in expedition mode do it from the expedition position, otherwise the hive location
			select_new_search_position(searchRadius, expeditionPosition)
		0: # Going to position
			pass
		1: # Returning to the hive
			# This state can not be interrupted
			targetPosition = homeHivePosition
		2: # Selecting best flower location
			select_resource_node_target()
		3: # Go to assigned expedition marker
			targetPosition = expeditionPosition
			# End traveling to marker if within 50 pixels
			
		
	#endregion
	updateMovement(delta)
	
	#region Near Target Position
	var nearTargetPosition = (targetPosition - position).length() < targetDistanceThreshold
	if nearTargetPosition:
		initialExpeditionTravel = false
	# If you are near the target positioin run no flowers, otherwise don't.
	$NoFlowersFound.paused = not nearTargetPosition
	#endregion
	
	if superDebug and processDebug:
		print("__________________________________________")
		print("Bee Movement")
		print("Target Position: ", targetPosition)
		print("Current Position: ", position)
		print("Target Rotation: ", targetRotation)
		print("Current Rotation: ", currentRotation)
		print("Turn Radius: ", turnRadius* delta)
		print("__________________________________________")
	#end region

func updateMovement(delta):
		# Update rotation of the bee
	targetRotation = (targetPosition - position).angle()
	currentRotation = wrapf(currentRotation, -PI, PI)
	
	# Bug, the bees get stuck going one direction because the angle keeps
	# oscilating between extremes, need to clamp it somehow.
	var rotationDifference = wrapf(targetRotation - currentRotation, -PI, PI)
	
	# If the bee is within the turn radius of the target rotation snap to it.
	if(abs(rotationDifference) < turnRadius * delta):
		currentRotation = targetRotation
	# If the bee's rotation is less than the target
	elif(rotationDifference < 0):
		currentRotation -= turnRadius * delta
	# If the bee's rotation is more than the target
	elif(rotationDifference > 0):
		currentRotation += turnRadius * delta
	
	# Handle moving the bee in the direction it's pointing.
	var movement = Vector2.from_angle(currentRotation).normalized()
	velocity = movement * flightSpeed

	# Set the direction of the bee sprite to the direction its moving
	# Set the position by how much the bee is moving.
	rotation = currentRotation + PI/2
	move_and_slide()

func gather_resources(offeredResources: Vector4, resourcePosition: Vector2):
	# Offered Resources is a vector of Nectar, Water, Pollen, PlantResin
	# Notes: Bees currently can undergather their gatheringRateScalar and in the future will
	# 		 need a way to handle undergathering.
	
	# Bees should only call this if they canGather
	canGather = false
	
	# Remove the resource priority of the resource node
	if resourceNodePositions.has(resourcePosition):
		resourceNodePositions[resourcePosition] -= assignResourcePriority(offeredResources)
	
	var resourcesToBeGathered = gatheringRatePercentage * gatheringRateScalar
	
	if superDebug and gatherResourcesDebug:
		print("____________________________________")
		print("Bee: ", beeName)
		print("Gathering attempt")
		print("Offered Resources(Nectar, Water, Pollen, Plant Resin)\n\t\t\t", offeredResources)
		print("Current Resources(Nectar, Water, Pollen, Plant Resin)\n\t\t\t", rawResources)
		print("Resources to be Gathered: ", resourcesToBeGathered)
	
	# Account for the resource node not having all of the resources that can be gathered.
	for x in range(4):
		resourcesToBeGathered[x] = min(resourcesToBeGathered[x], offeredResources[x])
	
	# Figure out the remaining capacities and amounts to be gathered
	# Crop capacities
	var remainingCropSpace = maxCropSize - (rawResources[0] + rawResources[1])
	var cropToBeGathered = resourcesToBeGathered[0] + resourcesToBeGathered[1]
	# Basket capacities
	var remainingBasketSpace = maxPollenBasket - (rawResources[2] + rawResources[3])
	var basketToBeGathered = resourcesToBeGathered[2] + resourcesToBeGathered[3]
	
	if superDebug and gatherResourcesDebug:
		print("Remaining Crop Space: ", remainingCropSpace)
		print("Remaining Basket Space: ", remainingBasketSpace)
	
	# Handle crop resources
	if(remainingCropSpace < cropToBeGathered): 
		# Reduce the amount of crop resources being gathered to fit the amount of space left.
		var cropScalar = remainingCropSpace / maxCropSize
		resourcesToBeGathered[0] *= cropScalar
		resourcesToBeGathered[1] *= cropScalar
			
	if superDebug and gatherResourcesDebug:
		print("Nectar Gathered: ", resourcesToBeGathered[0])
		print("Current Nectar: ", rawResources[0])
		print("Water Gathered: ", resourcesToBeGathered[1])
		print("Current Water: ", rawResources[1])
	
	# Handle Basket resources
	if(remainingBasketSpace < basketToBeGathered): 
		# Reduce the amount of basket resources being gathered to fit the amount of space left.
		var basketScalar = remainingCropSpace / maxCropSize
		resourcesToBeGathered[2] *= basketScalar
		resourcesToBeGathered[3] *= basketScalar
	
	if superDebug and gatherResourcesDebug:
		print("Pollen Gathered: ", resourcesToBeGathered[2])
		print("Current Pollen: ", rawResources[2])
		print("Plant Resins Gathered: ", resourcesToBeGathered[3])
		print("Current Plant Resin: ", rawResources[3])
		print("Total resources gathered: ", resourcesToBeGathered.dot(Vector4.ONE))
	
	# Add the collected resources to the bees stores, 
	# and remove the resources from the resource node.
	rawResources += resourcesToBeGathered
	offeredResources -= resourcesToBeGathered
	
	if superDebug and gatherResourcesDebug:
		print("Current Crop: ", rawResources[0] + rawResources[1], "/", maxCropSize)
		print("Current Basket", rawResources[2] + rawResources[3], "/", maxPollenBasket)
		print("Resources returned(N, W, Po, PR) ", offeredResources)
		print("____________________________________")
		
	# Handle timers
	# Allow the bee to gather again later
	$GatherTimer.start($GatherTimer.wait_time)
	reset_no_flowers_timer()
	searchRadius = startingSearchRadius
	
	# Return to the hive and deposit resources if resources are near full
	if rawResources.dot(Vector4.ONE) >= (maxCropSize + maxPollenBasket) * fullThreshold:
		set_state(1, "Resources full")
		if superDebug and gatherResourcesDebug: print("Resources Full")
	else: # Or go foraging for flowers
		set_state(-1, "Search for new flowers")
	
	# If the resource node has no resources it no longer exists.
	# So update the priority list accordingly
	if offeredResources == Vector4.ZERO:
		resourceNodePositions.erase(resourcePosition)
		return offeredResources
	
	# Add the resource priority back into the equation
	if resourceNodePositions.has(resourcePosition):
		resourceNodePositions[resourcePosition] += assignResourcePriority(offeredResources)
	
	return offeredResources
	
# Selects a new potential flower location.
func select_new_search_position(distance, fromLocation=position):
	var randomVector = Vector2(randi_range(-distance, distance), randi_range(-distance, distance))
	targetPosition = randomVector + fromLocation
	set_state(0, "Selected new search position")
	reset_no_flowers_timer()

# Select which resource node to go to based on its priority
func select_resource_node_target(closest = false):
	var bestValue
	var bestPosition
	reset_no_flowers_timer()
	
	if resourceNodePositions.is_empty():
		if superDebug and selectResourceNodeDebug:
			print("Bees resource positions are empty")
		set_state(-1, "Error: resourceNodePositionsEmpty")
		return
	
	if closest:
		bestValue = INF
		for candidatePosition in resourceNodePositions.keys():
			if (position - candidatePosition).length() < bestValue:
				bestPosition = candidatePosition
	
	else: 	
		bestValue = -INF
		for value in resourceNodePositions.values():
			if value > bestValue: bestValue = value
		
		bestPosition = resourceNodePositions.find_key(bestValue)
	
	if bestPosition != null:
			targetPosition = bestPosition
			set_state(0, "Selected Resource Positon: " + str(targetPosition))
	else:
		if superDebug and selectResourceNodeDebug:
			print("Bee did not find resource node") 
			print("Best position: ", bestPosition)
			print("Best value: ", bestValue)
		set_state(-1, "Error: Could not find position in resourceNodePositions")

# Collisions

func _on_flower_detection_area_entered(area):
	# Colliding with resource nodes
	if area.is_in_group("ResourceNode"):
		if superDebug and flowerDetectionDebug:
			print("____________________________________")
			print("Bee: ", beeName)
			print("Resources Detected")
			print("Resource Location: ", area.position)
		resourceNodePositions[area.position] = assignPriority(area)
		reset_no_flowers_timer()
		if superDebug and flowerDetectionDebug:
			print("Bee Remembers!: ", resourceNodePositions)
			print("____________________________________")
		# Let the bee decide which flower to go to on detection
		
		set_state(2, "resource_node_entered_detector")
#region flower priority
func assignPriority(resourceNode):
	if resourceNode == null:
		return 0
	var priority = 0
	priority += assignDistancePriority(resourceNode.position)
	priority += assignResourcePriority(resourceNode.offeredResources)
	return priority
	
func assignResourcePriority(resources: Vector4):
	# Assign resource priority based on the number of gathers 
	# it would take to clear out the node
	var resourcePriority = resources.dot(Vector4.ONE) / gatheringRateScalar
	# Change the resource value to be scaled between 0 and 10
	resourcePriority = clamp(remap(resourcePriority, 0, 20, 0, 10), 0, 10)
	return resourcePriority
	
func assignDistancePriority(resourcePosition: Vector2):
	# Assign distance priority based on the number of seconds it would take to fly to from the hive.
	# The more seconds the less priority it has.
	# Priority is from 0 to 5
	# 20 Seconds is the farthest to travel for resources, 20 distance = 0 priority
	# 0 Seconds is the best, 0 distance = 5 priority
	var maxTravelDistance = 20
	var travelSeconds = (resourcePosition-expeditionPosition).length() / flightSpeed
	var travelPriority = maxTravelDistance - travelSeconds
	travelPriority = clamp(remap(travelPriority, 0, 20, 0, 5), 0, 5)
	return travelPriority
#endregion

func _on_gather_timer_timeout():
	canGather = true
	if not initialExpeditionTravel:
		set_state(2, "can_gather_timeout")

func _on_no_flowers_timeout():
	searchRadius += 100
	# If there are no resources found at the current target position
	# remove the resource node from the list
	if resourceNodePositions.get(targetPosition):
		resourceNodePositions.erase(targetPosition)
		set_state(2, "no_flowers, forgot: "+ str(targetPosition))
		return
	
	set_state(2, "no_flowers_timeout")
	
func reset_no_flowers_timer():
	# Set the flower timer to 2 when running. Should only be running when
	# gotten to an expedition or flower point.
	$NoFlowersFound.start(2)
	
## Attempt to set the state of the bee
func set_state(state: int, reason=""):
	if superDebug and stateDebugging:
		print("____________________________________")
		print("Bee: ", beeName)
		print("Attempting State: ", state)
		if !reason=="":
			print("Reason: ", reason)
	
	# The bee is returning to the hive and can not switch state
	if currentState != 1:	
		currentState = state
		if superDebug and stateDebugging:
			print("Success")
	elif superDebug and stateDebugging:
		print("Failure: Returning to Hive")
			
	if superDebug and stateDebugging:
		print("Current State: %d" % currentState)
		print("____________________________________")

## Called when a state that must finish has finished.
func reset_state(reason=""):
	currentState=0
	if superDebug and stateDebugging and reason != "":
		print("Reset State Reason: ", reason)

#region Handling Hive Resource Interaction
## The bee determines what resources it wants to deposit at a hive and returns them
func depositResourceAmount():
	# Here is where the logic of how many resources to deposit will go
	var depositingResources = rawResources
	rawResources = Vector4.ZERO
	
	# Handle the bees state
	reset_state()
	# Need to integrate this with clicking
	set_state(2, "Bee deposited resources at hive")
	
	return depositingResources
	
func giveResources(resourcesGiven: Vector4):
	# This could cause bugs in the future. The resources given will
	# need to not exceed the max crop and basket space.
	rawResources += resourcesGiven
#endregion

#region Expedition changes and movement
func updateExpedition(markerNumber, markerPosition):
	if markerNumber == beeSelectionGroup:
		reassignPriorities(markerPosition)
		expeditionPosition = markerPosition
		initialExpeditionTravel = true

func changeExpeditionGroup(newBeeGroup):
	# Needs to change which group it is apart of. 
	# Involves updating the beeSelectionGroup, its expeditionPosition,
	# and reassigning all resource node priorities relative to the new expedition
	# position
	EventHandler.beeGroupChanged.emit(newBeeGroup)

func reassignPriorities(nextExpeditionPosition):
	for key in resourceNodePositions.keys():
		resourceNodePositions[key] -= assignDistancePriority(expeditionPosition)
		resourceNodePositions[key] += assignDistancePriority(nextExpeditionPosition)
#endregion
