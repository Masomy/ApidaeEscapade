class_name HiveCell extends Area2D

# Debug Variables
const superDebug = false
const stateDebug = true
const animationDebug = false

var cellName: String = ""

signal stateChanged(cellPosition, activated)

#region Cell States
var currentState: CellState = CellState.Empty
var upcomingState: CellState = currentState

enum CellState {
	Empty,
	Honey,
	Brood,
	Padding
}

var BuildingStateToCellState = {
	EventHandler.Buildings.Delete: CellState.Empty,
	EventHandler.Buildings.None: CellState.Empty,
	EventHandler.Buildings.Honey: CellState.Honey,
	EventHandler.Buildings.Brood: CellState.Brood,
	EventHandler.Buildings.Padding: CellState.Padding
}

var CellStateToBuildingState = {
	CellState.Empty: EventHandler.Buildings.None,
	CellState.Honey: EventHandler.Buildings.Honey,
	CellState.Brood: EventHandler.Buildings.Brood,
	CellState.Padding: EventHandler.Buildings.Padding
}
#endregion

#region State Stats
# Values: storageCapacity, waxAmountNeeded, isActiveCell, animationFrame
const stateStats = {
	CellState.Empty: [0, 1,  false, 0],
	CellState.Honey: [50, 100, true, 1],
	CellState.Brood: [0, 100, true, 2],
	CellState.Padding: [50, 200, true, 4]
}
var currentStorageCapacity = 0
# Used for temperature handling
var isActiveCell: bool = false
#endregion

# Temperature variables
var currentTemperature: float = 0
const UpdateTemperatureTime: float = 5

# Input variables
var mouseIsHovering: bool = false

# Indicator variables
var isSelected:bool = false
var buildingSpriteIsVisible: bool = false
var visibleBuildingSpriteFrame: int = 2
const selectedBuildingSpriteFrame: int = 3

# Cell Task
const CellTask: PackedScene = preload("res://Scenes/nurseTask.tscn")
var currentCellTask: NurseTask

#Brood Task variables
var canSpawnBee: bool = false
var newBeeStats: BeeData = null

# Build Task Variables
var ableToBuild: bool = false
var waitingToBuild: bool = false

# Refinement Task Variables
var ableToRefine = false
const RefinementTaskMinTime = 7
const RefinementTaskMaxTime = 15

# Called when the node enters the scene tree for the first time.
func _ready():
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass

#region Input
func _on_mouse_entered():
	mouseIsHovering = true
	
	if EventHandler.getMouseMode() == EventHandler.MouseModes.BuildMode:
		$buildingSprite.visible = true
		# Check if we are able to build
		if not isAbleToBuild():
			if EventHandler.getSelectedBuilding() == EventHandler.Buildings.Delete and currentState==CellState.Empty:
				$buildingSprite.visible = false
			updateBuildingSprite(0, "Mouse entered empty cell")
		else:
			updateBuildingSprite(1, "Mouse entered and able to build")


func _on_mouse_exited():
	if isSelected:
		$buildingSprite.visible = true
		updateBuildingSprite(selectedBuildingSpriteFrame)
	else:
		$buildingSprite.visible = buildingSpriteIsVisible
		if buildingSpriteIsVisible:
			updateBuildingSprite(visibleBuildingSpriteFrame)
	mouseIsHovering = false
	ableToBuild = false
	

func _unhandled_input(event: InputEvent) -> void:
	
	if mouseIsHovering:
		# The event is a left mouse button click
		if event is InputEventMouseButton and event.button_index == MouseButton.MOUSE_BUTTON_LEFT and event.pressed:
			var selectedBuilding = EventHandler.getSelectedBuilding()
			# Handle Brood cell clicking
			if selectedBuilding == EventHandler.Buildings.None:
				# Add in functionality to pull up make bee menu
				EventHandler.updateSelectedHiveCell(self)
				
				
			# If the current cell is trying to build something cancel it
			elif waitingToBuild:
				print("Waiting to build")
				if selectedBuilding == EventHandler.Buildings.Delete:
					cancelCurrentTask()
				return
			
			# Otherwise determine if able to build
			# ableToBuild is check when the mouse enters the cell.
			elif ableToBuild:
				# Ensure there is enough resources then set state
				# Make building takes away the resources
				if EventHandler.makeBuilding(selectedBuilding):
					# If the selected building is a delete action refund some cost
					if selectedBuilding == EventHandler.Buildings.Delete:
						#print("Current State: ", currentState)
						EventHandler.buildingPartialRefund(CellStateToBuildingState[currentState])
					requestStateChange(BuildingStateToCellState[selectedBuilding])
#endregion


#region State Managing
func setState(state: CellState, reason=""):
	if superDebug and stateDebug:
		print("__________________________________________")
		print("Cell Name %s" % cellName)
		print("Attempting State: %s -> %s" % [currentState, state])
		if reason!="":
			print("Reason: %s" % reason)
		print("__________________________________________")
	
	# Where the logic to control state handling goes if necessary
	# Handle State Storage Difference
	var storageDifference = stateStats[state][1] - stateStats[currentState][1]
	if storageDifference != 0:
		if superDebug and stateDebug:
			print("Trying to update storage capacity")
		EventHandler.hiveCellStorageChanged.emit(storageDifference)
	
	# Update the state stats accordingly
	currentState = state
	updateStateStats(state)
	stateChanged.emit(position, currentState != CellState.Empty)
	
	if currentState == CellState.Empty:
		EventHandler.currentTiles -= 1
	else:
		EventHandler.currentTiles += 1
	
	if currentState == CellState.Honey:
		ableToRefine = true
		startRefinementTimer()
	else:
		ableToRefine = false
	
	
	waitingToBuild = false
	buildingSpriteIsVisible = false
	$buildingSprite.visible = false
	
	# Temperature Handling
	if isActiveCell:
		$UpdateTemperatureTimer.paused = true
		resetTemperatureTimer()
	else:
		$UpdateTemperatureTimer.paused = false

## The state requested should already go through a validation step before this
func requestStateChange(state: CellState):
	if superDebug and stateDebug:
		print("State Change Requested!")
		
	# Interrupt the current task to change state
	if currentCellTask != null:
		currentCellTask.cancel()
	
	currentCellTask = CellTask.instantiate()
	currentCellTask.taskHasFinished.connect(currentTaskFinished)
	
	var cellCosts = EventHandler.getCellBuildingCost(CellStateToBuildingState[state])
	
	currentCellTask.setTaskType(NurseTask.TaskTypes.BuildCell, cellCosts[0], cellCosts[1])
	currentCellTask.setTaskCompletionPoints(stateStats[state][1])
	
	if superDebug and stateDebug:
		print("Cell Completion Points: ", currentCellTask.completionTaskPoints)
	upcomingState = state
	
	add_child(currentCellTask)
	if superDebug and stateDebug:
		print("Upcoming State: ", CellState.Empty)
	var buildingFrame = 0
	if not upcomingState == CellState.Empty:
		buildingFrame = 2
		updateStateSprite(stateStats[upcomingState][3])
		
	waitingToBuild = true
	updateBuildingSprite(buildingFrame, "The cell has a building task", true)


func updateStateStats(state: CellState):
	var currentCellStats = stateStats[state]
	currentStorageCapacity = currentCellStats[0]
	isActiveCell = currentCellStats[2]
	updateStateSprite(currentCellStats[3])


#region Animation Fuctions
func updateStateSprite(spriteFrame: int, reason=""):
	if superDebug and animationDebug:
		print("__________________________________________")
		print("Cell Name %s" % cellName)
		print("Attempting Animation: %s -> %s" % [$CellStateSprite.frame, spriteFrame])
		if reason!="":
			print("Reason: %s" % reason)
		print("__________________________________________")
	
	$CellStateSprite.set_frame(spriteFrame)


func updateBuildingSprite(spriteFrame, reason="", buildingSpriteVisibility=false):
	if superDebug and animationDebug:
		print("__________________________________________")
		print("Cell Name %s" % cellName)
		print("Attempting Animation: %s -> %s" % [$buildingSprite.frame, spriteFrame])
		if reason!="":
			print("Reason: %s" % reason)
		print("__________________________________________")
	
	if buildingSpriteVisibility:
		buildingSpriteIsVisible = true
		$buildingSprite.visible = true
		visibleBuildingSpriteFrame = spriteFrame
	$buildingSprite.set_frame(spriteFrame)
	

func selectCell():
	isSelected = true
	
	
func deselectCell():
	$buildingSprite.visible = buildingSpriteIsVisible
	if buildingSpriteIsVisible:
		updateBuildingSprite(visibleBuildingSpriteFrame)
	isSelected = false
#endregion

#region State Validation Functions
func validStateChange(nextState: CellState) -> bool:
	# A state of empty to not empty is valid
	if currentState == CellState.Empty and nextState != currentState:
		return true
	# A state of not empty to empty is valid
	if currentState != CellState.Empty and nextState == CellState.Empty:
		return true
	
	# Any other change is invalid
	return false
	
func isAbleToBuild() -> bool:
	ableToBuild = false
	
	# Check the mouse is hovering over the cell
	if not mouseIsHovering:
		return ableToBuild
	
	# Check we are in build mode
	if not EventHandler.getMouseMode() == EventHandler.MouseModes.BuildMode:
		return ableToBuild
	
	# Check the selected building is a valid building to move to
	var selectedBuilding = EventHandler.getSelectedBuilding()
	if not validStateChange(BuildingStateToCellState[selectedBuilding]):
		return ableToBuild
	
	# Check we have the resources
	if not EventHandler.hasSelectedBuildingResources():
		return ableToBuild
	
	# Check there is a non empty cell nearby
	var nearbyThings = $TemperatureCircle.get_overlapping_areas()
	for thing in nearbyThings:
		if thing.is_in_group("HiveCell") and thing.currentState != CellState.Empty:
			if thing != self:
				ableToBuild = true
				break
	
	return ableToBuild
#endregion
#endregion

#region Task Management
func currentTaskFinished(taskType: NurseTask.TaskTypes):
	match taskType:
		NurseTask.TaskTypes.BuildCell:
			setState(upcomingState, "Build Task Finished")
		NurseTask.TaskTypes.TendToBrood:
			progressBeeSpawn()
		NurseTask.TaskTypes.RefineResources:
			EventHandler.refineCurrentRefinementRatio()
			
			


func cancelCurrentTask():
	if currentCellTask == null:
		return
	var currentTaskType = currentCellTask.taskType
	match currentTaskType:
		NurseTask.TaskTypes.BuildCell:
			upcomingState = currentState
			setState(currentState, "Task type cancelled")
		NurseTask.TaskTypes.TendToBrood:
			$BeeCanSpawn.stop()
			canSpawnBee = false
	
	currentCellTask.cancel()
	
	
#region Refinement Task Management
func startRefinementTimer():
	if not ableToRefine:
		return
	
	var randomTime = randi_range(RefinementTaskMinTime, RefinementTaskMaxTime)
	$SpawnRefinementTask.start(randomTime)

func _on_spawn_refinement_task_timeout() -> void:
	# This task should not overwrite other tasks going on
	if currentCellTask != null:
		return
		
	currentCellTask = CellTask.instantiate()
	currentCellTask.taskHasFinished.connect(currentTaskFinished)
	currentCellTask.setTaskType(NurseTask.TaskTypes.RefineResources)
	add_child(currentCellTask)
	
	startRefinementTimer()

#endregion
	
#region Brood Cell management
func buildBee(jellyAmounts: Vector4):
	# Check you don't have a task going on already
	if currentCellTask != null or not $BeeCanSpawn.is_stopped():
		print("There is a task going already")
		return
	
	# Check if you have the resources, if you don't stop
	if not EventHandler.makeBee(jellyAmounts):
		return
	
	var beeCost = EventHandler.costOfBee(jellyAmounts)
	
	
	newBeeStats = BeeData.new()
	newBeeStats.jellyStatModification(jellyAmounts)
	
	currentCellTask = CellTask.instantiate()
	currentCellTask.taskHasFinished.connect(currentTaskFinished)
	
	currentCellTask.setTaskType(NurseTask.TaskTypes.TendToBrood, Vector4.ZERO, beeCost)
	
	add_child(currentCellTask)
	
	$BeeCanSpawn.start(10)


func cancelBee():
	cancelCurrentTask()


func _on_bee_can_spawn_timeout() -> void:
	progressBeeSpawn()

func progressBeeSpawn():
	if canSpawnBee:
		print("Bee Spawned")
		EventHandler.beeGoesToNurse.emit(newBeeStats, global_position)
		canSpawnBee = false
	else:
		canSpawnBee = true
#endregion	

#endregion


func getNeighborCells():
	$TemperatureCircle/TempCircleCollision.disabled = false
	var nearbyThings = $TemperatureCircle.get_overlapping_areas()
	$TemperatureCircle/TempCircleCollision.disabled = true

	var neighborCells = []
	for thing in nearbyThings:
		if thing.is_in_group("HiveCell"): 
			neighborCells.append(thing)
	return neighborCells

#region temperature control
func getSetToGlobaltemperature():
	EventHandler.RequestGlobalTemperature.emit(self)

# Used by the game port to set the temperature
func setTemperature(temperature):
	currentTemperature = temperature
	
func updateTemperature():
	match currentState:
		0: getSetToGlobaltemperature()

func resetTemperatureTimer():
	$UpdateTemperatureTimer.start(UpdateTemperatureTime)

func _on_update_temperature_timer_timeout():
	pass # Replace with function body.
	
#endregion
