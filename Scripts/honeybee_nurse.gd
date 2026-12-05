extends CharacterBody2D
class_name Nurse

const superDebug = false
const stateDebug = true
const selectPositionDebug = false
const taskDetectionDebug = false

signal beeBeingDespawned(theBee)

enum  NurseStates {Default, RandomPosition, TaskPosition, NearbyRandomPosition, GoForage}

var beeStats: BeeData = BeeData.new()

var currentState: NurseStates = NurseStates.Default


const MinimumTaskPointsToContributeToTask = 40
var canContributeToTask = true
var currentTaskPoints: float = 50

# The rotation distance a bee can start moving to the target in radians
const rotationThreshold = PI/8
# How many units the bee can be within to be at the target
const targetDistanceThreshold: int = 10

var currentSearchRadius = beeStats.getStartingSearchRadius() / 2

# Movement Necesities
const ExitHivePosition := Vector2(1000, 500)

var currentRotation: float = 0
var targetRotation: float = 0
var targetPosition: Vector2 = Vector2.ZERO

# Different Positions
var centerOfHive: Vector2 = Vector2.ZERO
# Position: Priority
var taskPositions: Dictionary = {}


func _ready():
	$TaskDetection.scale = Vector2(beeStats.getResourceDetectionRadius(), beeStats.getResourceDetectionRadius())
	EventHandler.expeditionMarkerUpdated.connect(updateExpedition)


func _process(delta):
	# Handle Longevity
	beeStats.reduceLongevity(delta) # Reduce the longevity by 1 every second
	if beeStats.currentLongevity <= 0:
		deathEffects()
	
	# Update Task Points
	currentTaskPoints += beeStats.getTaskPointGain() * delta
	currentTaskPoints = clamp(currentTaskPoints, 0, beeStats.getMaxTaskPoints())
	canContributeToTask = currentTaskPoints > MinimumTaskPointsToContributeToTask

	# State for target position
	#region AI handling
	match currentState:
		NurseStates.Default:
			pass # continuse going to current target position
		NurseStates.RandomPosition:
			selectNewSearchPosition(beeStats.startingSearchRadius, centerOfHive)
		NurseStates.TaskPosition:
			selectNextTask()
		NurseStates.NearbyRandomPosition:
			selectNewSearchPosition(150)
		NurseStates.GoForage:
			targetPosition = ExitHivePosition
	#endregion
	
	crawlingMovement(delta)
	


func crawlingMovement(delta):
	# Update the rotation of the bee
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
	
	
	rotationDifference = wrapf(targetRotation - currentRotation, -PI, PI)
	var targetDistance = (targetPosition-position).length()
	
	# The timer should run when the bee is close to its target
	$NoTaskFound.paused = not (targetDistance <= targetDistanceThreshold)
	
	
	if abs(rotationDifference) <= rotationThreshold and not targetDistance <= targetDistanceThreshold:
		# Handle moving the bee in the direction it's pointing.
		var movement = Vector2.from_angle(currentRotation).normalized()
		velocity = movement * beeStats.getMovementSpeed()
	else:
		# We have reached the target position
		velocity = Vector2.ZERO

	# Set the direction of the bee sprite to the direction its moving
	rotation = currentRotation + PI/2
	
	move_and_slide()


#region Select Positions
func selectNewSearchPosition(distance, fromLocation=position):
	var randomVector = Vector2(randi_range(-distance, distance), randi_range(-distance, distance))
	targetPosition = randomVector + fromLocation
	setState(NurseStates.Default, "Selected new search position")


func selectNextTask():
	var bestPosition
	
	if taskPositions.is_empty():
		if superDebug and selectPositionDebug:
			print("Bees task positions are empty")
		setState(NurseStates.RandomPosition, "Error: TaskPositionsEmpty")
		return
	
	
	var highestPriority = -INF
	var potentialTasks = []
	for task in taskPositions.keys():
		if taskPositions[task] > highestPriority: 
			highestPriority = taskPositions[task]
			potentialTasks = [task]
		elif taskPositions[task] == highestPriority:
			potentialTasks.append(task)
	
	
	
	bestPosition = potentialTasks[randi_range(0, len(potentialTasks)-1)]
	
	if bestPosition != null:
		targetPosition = bestPosition
		setState(NurseStates.Default, "Selected Task Positon: " + str(targetPosition))
	else:
		if superDebug and selectPositionDebug:
			print("Bee did not find task") 
			print("Best position: ", bestPosition)
			print("Highest Priority: ", highestPriority)
		setState(NurseStates.RandomPosition, "Error: Could not find position in taskPositions")


func _on_task_detection_area_entered(area: Area2D) -> void:
	if area.is_in_group("NurseTask"):
		if superDebug and taskDetectionDebug:
			print("Found Task!")
		taskPositions[area.global_position] = area.taskPriority
		if superDebug and taskDetectionDebug:
			print("Task Positions Remembered: ", taskPositions)
		resetNoTaskFound()
		setState(NurseStates.TaskPosition, "Found a task")


func removeTask(taskPosition: Vector2):
	taskPositions.erase(taskPosition)
#endregion


#region State Effects
func setState(nextState: NurseStates, reason=""):
	if superDebug and stateDebug:
		print("____________________________________")
		print("Bee: ", beeStats.beeName)
		print("Attempting State: ", nextState)
		if reason != "":
			print("Reason: ", reason)

	# Put in logic for valid state changes
	# Unsucessful State change
	if currentState == NurseStates.GoForage:
		if superDebug and stateDebug:
			print("Successful state Rejected!\nGoing to Forage")
	else:
		# Successful state change
		currentState = nextState
		if superDebug and stateDebug:
			print("Successful state Change!")
	
	if superDebug and stateDebug:
		print("____________________________________")


func deathEffects():
	EventHandler.currentBees -= 1
	cleanUpTasks()
	queue_free()
#endregion


func resetNoTaskFound(seconds=2):
	$NoTaskFound.start(seconds)
	

func _on_no_task_found_timeout() -> void:
	currentSearchRadius += 50
	if taskPositions.get(targetPosition) != null:
		taskPositions.erase(targetPosition)
		setState(NurseStates.TaskPosition, "No Task, forgot: "+ str(targetPosition))
		return
	
	setState(NurseStates.TaskPosition, "no task found")
	resetNoTaskFound()


#region Expedition Group
func updateExpedition(markerNumber: String, markerPosition: Vector2, gatheringPercentage: Vector4):
	if markerNumber == beeStats.beeSelectionGroup:
		beeStats.expeditionPosition = markerPosition
		beeStats.gatheringRatePercentage = gatheringPercentage


func changeExpeditionGroup(newBeeGroup: String, emitSignal:bool = true):
	# Needs to change which group it is apart of. 
	# Involves updating the beeSelectionGroup, its expeditionPosition,
	# and reassigning all resource node priorities relative to the new expedition
	# position
	if newBeeGroup == ExpeditionHandler.HiveDefault:
		return
	
	setState(NurseStates.GoForage, "Going to forage")
	beeStats.beeSelectionGroup = newBeeGroup
	if emitSignal:
		EventHandler.beeGroupChanged.emit(newBeeGroup)
#endregion

func beeGoesOutToForage():
	cleanUpTasks()
	queue_free()


func cleanUpTasks():
	beeBeingDespawned.emit(self)
