extends CharacterBody2D
class_name Forager

# Debugging Variables

const superDebug = true
const processDebug = false
const gatherResourcesDebug = false
const selectResourceNodeDebug = false
const flowerDetectionDebug = false
const stateDebugging = false

signal beeBeingDespawned(theBee)

enum BeeForagingStates {
	DefaultState,
	ReturnToHive,
	ReturnToExpedition,
	SelectRandomSearchPosition,
	SelectBestFlowerPosition, 
	GoIntoHive
}

var timePassed = 0

# State Machine
var currentState: BeeForagingStates = BeeForagingStates.DefaultState

var beeStats: BeeData = BeeData.new()


# What percentage of resources the bee should return home at.
const fullThreshold: float = 0.8

# Determines if the bee is able to gather.
var canGather = true
# Travel to expedition determiens whether the bee is doing passive foraging or 
# is going to an expedition point. Will be controlled by a UI in the future.
var initialExpeditionTravel = true

var currentSearchRadius = beeStats.getStartingSearchRadius()

# Different Positions
@export var homeHivePosition: Vector2
var resourceNodePositions: Dictionary = {}

const targetDistanceThreshold: int = 125

# Movement Necesities
var currentRotation: float = 0
var targetRotation: float = 0
var targetPosition: Vector2

# Called when the node enters the scene tree for the first time.
func _ready():
	targetPosition = position
	set_state(BeeForagingStates.SelectRandomSearchPosition, "Spawned In")
	$FlowerDetection.scale = Vector2(beeStats.getResourceDetectionRadius(), beeStats.getResourceDetectionRadius())
	EventHandler.expeditionMarkerUpdated.connect(updateExpedition)
	
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	beeStats.beeUpkeep(delta) # Reduce the longevity by 1 every second
	if beeStats.currentLongevity <= 0:
		deathEffects()
	
	timePassed += delta
	beeWingFlaps()
	
	#region AI handling
	match currentState:
		# Non 0 states set new positions
		
		BeeForagingStates.DefaultState: # Going to position
			pass
		BeeForagingStates.ReturnToHive: # Returning to the hive
			# This state can not be interrupted
			targetPosition = homeHivePosition
		BeeForagingStates.GoIntoHive:
			targetPosition = homeHivePosition
		BeeForagingStates.SelectRandomSearchPosition: # Go to a new random location.
			# If in expedition mode do it from the expedition position, otherwise the hive location
			select_new_search_position(currentSearchRadius, beeStats.expeditionPosition)
		BeeForagingStates.SelectBestFlowerPosition: # Selecting best flower location
			select_resource_node_target()
		BeeForagingStates.ReturnToExpedition: # Go to assigned expedition marker
			targetPosition = beeStats.expeditionPosition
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
		print("Turn Radius: ", beeStats.getTurnRadius()* delta)
		print("__________________________________________")
	#end region
	

func updateMovement(delta):
		# Update rotation of the bee
	targetRotation = (targetPosition - position).angle()
	currentRotation = wrapf(currentRotation, -PI, PI)
	
	var rotationDifference = wrapf(targetRotation - currentRotation, -PI, PI)
	
	# If the bee is within the turn radius of the target rotation snap to it.
	if(abs(rotationDifference) < beeStats.getTurnRadius() * delta):
		currentRotation = targetRotation
	# If the bee's rotation is less than the target
	elif(rotationDifference < 0):
		currentRotation -= beeStats.getTurnRadius() * delta
	# If the bee's rotation is more than the target
	elif(rotationDifference > 0):
		currentRotation += beeStats.getTurnRadius() * delta
	
	# Handle moving the bee in the direction it's pointing.
	var movement = Vector2.from_angle(currentRotation).normalized()
	velocity = movement * beeStats.getMovementSpeed()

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
	
	var resourcesToBeGathered = beeStats.gatheringRatePercentage * beeStats.getGatheringRateScalar()
	var rawResources = beeStats.rawResources
	
	if superDebug and gatherResourcesDebug:
		print("____________________________________")
		print("Bee: ", beeStats.beeName)
		print("Gathering attempt")
		print("Offered Resources(Nectar, Water, Pollen, Plant Resin)\n\t\t\t", offeredResources)
		print("Current Resources(Nectar, Water, Pollen, Plant Resin)\n\t\t\t", rawResources)
		print("Resources to be Gathered: ", resourcesToBeGathered)
	
	# Account for the resource node not having all of the resources that can be gathered.
	for x in range(4):
		resourcesToBeGathered[x] = min(resourcesToBeGathered[x], offeredResources[x])
	
	# Figure out the remaining capacities and amounts to be gathered
	# Crop capacities
	var remainingCropSpace = beeStats.getMaxCropSize() - (rawResources[0] + rawResources[1])
	var cropToBeGathered = resourcesToBeGathered[0] + resourcesToBeGathered[1]
	# Basket capacities
	var remainingBasketSpace = beeStats.getMaxPollenBasket() - (rawResources[2] + rawResources[3])
	var basketToBeGathered = resourcesToBeGathered[2] + resourcesToBeGathered[3]
	
	if superDebug and gatherResourcesDebug:
		print("Remaining Crop Space: ", remainingCropSpace)
		print("Remaining Basket Space: ", remainingBasketSpace)
	
	# Handle crop resources
	if(remainingCropSpace < cropToBeGathered): 
		# Reduce the amount of crop resources being gathered to fit the amount of space left.
		var cropScalar = remainingCropSpace / beeStats.getMaxCropSize()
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
		var basketScalar = remainingCropSpace / beeStats.getMaxPollenBasket()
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
	beeStats.rawResources = rawResources
	
	if superDebug and gatherResourcesDebug:
		print("Current Crop: ", rawResources[0] + rawResources[1], "/", beeStats.getMaxCropSize())
		print("Current Basket", rawResources[2] + rawResources[3], "/", beeStats.getMaxPollenBasket())
		print("Resources returned(N, W, Po, PR) ", offeredResources)
		print("____________________________________")
		
	# Handle timers
	# Allow the bee to gather again later
	$GatherTimer.start($GatherTimer.wait_time)
	reset_no_flowers_timer()
	currentSearchRadius = beeStats.startingSearchRadius
	
	# Return to the hive and deposit resources if resources are near full
	if rawResources.dot(Vector4.ONE) >= (beeStats.getMaxCropSize() + beeStats.getMaxPollenBasket()) * fullThreshold:
		set_state(BeeForagingStates.ReturnToHive, "Resources full")
		if superDebug and gatherResourcesDebug: print("Resources Full")
	else: # Or go foraging for flowers
		set_state(BeeForagingStates.SelectRandomSearchPosition, "Search for new flowers")
	
	# If the resource node has no resources it no longer exists.
	# So update the priority list accordingly
	if offeredResources == Vector4.ZERO:
		resourceNodePositions.erase(resourcePosition)
		return offeredResources
	
	# Add the resource priority back into the equation
	if resourceNodePositions.has(resourcePosition):
		resourceNodePositions[resourcePosition] += assignResourcePriority(offeredResources)
	
	return offeredResources

#region Selecting New Position
# Selects a new potential flower location.
func select_new_search_position(distance, fromLocation=position):
	var randomVector = Vector2(randi_range(-distance, distance), randi_range(-distance, distance))
	targetPosition = randomVector + fromLocation
	set_state(BeeForagingStates.DefaultState, "Selected new search position")
	reset_no_flowers_timer()

# Select which resource node to go to based on its priority
func select_resource_node_target(closest = false):
	var bestValue
	var bestPosition
	reset_no_flowers_timer()
	
	if resourceNodePositions.is_empty():
		if superDebug and selectResourceNodeDebug:
			print("Bees resource positions are empty")
		set_state(BeeForagingStates.SelectRandomSearchPosition, "Error: resourceNodePositionsEmpty")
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
			set_state(BeeForagingStates.DefaultState, "Selected Resource Positon: " + str(targetPosition))
	else:
		if superDebug and selectResourceNodeDebug:
			print("Bee did not find resource node") 
			print("Best position: ", bestPosition)
			print("Best value: ", bestValue)
		set_state(BeeForagingStates.SelectRandomSearchPosition, "Error: Could not find position in resourceNodePositions")

# Collisions

func _on_flower_detection_area_entered(area):
	# Colliding with resource nodes
	if area.is_in_group("ResourceNode"):
		if superDebug and flowerDetectionDebug:
			print("____________________________________")
			print("Bee: ", beeStats.beeName)
			print("Resources Detected")
			print("Resource Location: ", area.position)
		resourceNodePositions[area.position] = assignPriority(area)
		reset_no_flowers_timer()
		if superDebug and flowerDetectionDebug:
			print("Bee Remembers!: ", resourceNodePositions)
			print("____________________________________")
		# Let the bee decide which flower to go to on detection
		
		set_state(BeeForagingStates.SelectBestFlowerPosition, "resource_node_entered_detector")
#endregion
		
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
	var resourcePriority = resources.dot(Vector4.ONE) / beeStats.getGatheringRateScalar()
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
	var travelSeconds = (resourcePosition-beeStats.expeditionPosition).length() / beeStats.getMovementSpeed()
	var travelPriority = maxTravelDistance - travelSeconds
	travelPriority = clamp(remap(travelPriority, 0, 20, 0, 5), 0, 5)
	return travelPriority
#endregion

func _on_gather_timer_timeout():
	canGather = true
	if not initialExpeditionTravel:
		set_state(BeeForagingStates.SelectBestFlowerPosition, "can_gather_timeout")

func _on_no_flowers_timeout():
	currentSearchRadius += 100
	# If there are no resources found at the current target position
	# remove the resource node from the list
	if resourceNodePositions.get(targetPosition) != null:
		resourceNodePositions.erase(targetPosition)
		set_state(BeeForagingStates.SelectBestFlowerPosition, "no_flowers, forgot: "+ str(targetPosition))
		return
	
	set_state(BeeForagingStates.SelectBestFlowerPosition, "no_flowers_timeout")
	
func reset_no_flowers_timer():
	# Set the flower timer to 2 when running. Should only be running when
	# gotten to an expedition or flower point.
	$NoFlowersFound.start(2)
	
## Attempt to set the state of the bee
func set_state(state: BeeForagingStates, reason=""):
	if superDebug and stateDebugging:
		print("____________________________________")
		print("Bee: ", beeStats.beeName)
		print("Attempting State: ", state)
		if !reason=="":
			print("Reason: ", reason)
	
	# The bee is returning to the hive and can not switch state
	if state == BeeForagingStates.GoIntoHive:
		currentState = state
		if superDebug and stateDebugging:
			print("Success: Bee entering Hive")
	elif currentState != BeeForagingStates.ReturnToHive and currentState != BeeForagingStates.GoIntoHive:
		currentState = state
		if superDebug and stateDebugging:
			print("Success")
	else: 
		if superDebug and stateDebugging:
			print("Failure: The bee is depositing resources")
	
	
			
	if superDebug and stateDebugging:
		print("Current State: %d" % currentState)
		print("____________________________________")

## Called when a state that must finish has finished.
func reset_state(reason=""):
	currentState=BeeForagingStates.DefaultState
	if superDebug and stateDebugging and reason != "":
		print("Reset State Reason: ", reason)

func deathEffects():
	EventHandler.currentBees -= 1
	cleanUpTasks()
	queue_free()
	
func beeGoesIntoTheHive():
	EventHandler.beeDeposited(self)
	cleanUpTasks()
	queue_free()

func getStats():
	return beeStats

#region Handling Hive Resource Interaction
## The bee determines what resources it wants to deposit at a hive and returns them
func depositResourceAmount():
	# Here is where the logic of how many resources to deposit will go
	var depositingResources = beeStats.rawResources
	beeStats.rawResources = Vector4.ZERO
	
	# Handle the bees state
	reset_state()
	# Need to integrate this with clicking
	set_state(BeeForagingStates.SelectBestFlowerPosition, "Bee deposited resources at hive")
	
	return depositingResources
	
func giveResources(resourcesGiven: Vector4):
	# This could cause bugs in the future. The resources given will
	# need to not exceed the max crop and basket space.
	beeStats.rawResources += resourcesGiven
#endregion

#region Expedition changes and movement
func updateExpedition(markerNumber: String, markerPosition: Vector2, gatheringPercentage: Vector4):
	if markerNumber == beeStats.beeSelectionGroup:
		reassignPriorities(markerPosition)
		beeStats.expeditionPosition = markerPosition
		beeStats.gatheringRatePercentage = gatheringPercentage
		initialExpeditionTravel = true


func changeExpeditionGroup(newBeeGroup: String, emitSignal: bool = true):
	# Needs to change which group it is apart of. 
	# Involves updating the beeSelectionGroup, its expeditionPosition,
	# and reassigning all resource node priorities relative to the new expedition
	# position
	if newBeeGroup == ExpeditionHandler.HiveDefault:
		print("Setting State to go into hive")
		set_state(BeeForagingStates.GoIntoHive, "Expedition Group now is nursing")
	
	beeStats.beeSelectionGroup = newBeeGroup
	if emitSignal:
		EventHandler.beeGroupChanged.emit(newBeeGroup)

func reassignPriorities(nextExpeditionPosition):
	resourceNodePositions = {}
	for key in resourceNodePositions.keys():
		resourceNodePositions[key] -= assignDistancePriority(beeStats.expeditionPosition)
		resourceNodePositions[key] += assignDistancePriority(nextExpeditionPosition)
#endregion

func beeWingFlaps():
	const minRotation = -7
	const maxRotation = 45
	const BeeWingFlapsPerSecond = 30
	const rightWingRotation = -1
	
	var wingRotation = fmod(timePassed* BeeWingFlapsPerSecond * 30, (maxRotation-minRotation)) - 7
	$BeeWingLeft.rotation_degrees = wingRotation
	$BeeWingRight.rotation_degrees = wingRotation * rightWingRotation


func cleanUpTasks():
	beeBeingDespawned.emit(self)
