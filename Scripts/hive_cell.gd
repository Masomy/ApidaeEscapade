class_name Tile extends Area2D

# Debug Variables
const superDebug = true
const stateDebug = true
const animationDebug = false

const ActiveCellStateThreshold = 3
const TempStateThreshold = 2

var cellName: String = ""

var currentState = 0

# Values: storageCapacity
const stateStats = {
	0: [0],
	3: [50],
	4: [0]
}
# Current stats
var currentStorageCapacity = 0

var currentTemperature = 0
const UpdateTemperatureTime = 5

# Called when the node enters the scene tree for the first time.
func _ready():
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func _on_mouse_entered():
	print("Mouse Entered")
	
	if currentState == 0:
		var nearbyThings = $TemperatureCircle.get_overlapping_areas()
		var hasNeighborCell = false
		
		for thing in nearbyThings:
			if thing.is_in_group("HiveCell") and thing.currentState >= ActiveCellStateThreshold:
				hasNeighborCell = true
				break

		updateSprite(2 if hasNeighborCell else 1, "Mouse entered empty cell")

func _on_mouse_exited():
	print("Mouse Exited")
	
	if currentState == 0:
		updateSprite(0, "Mouse exited empty cell")

func setState(state: int, reason=""):
	if superDebug and stateDebug:
		print("__________________________________________")
		print("Cell Name %s" % cellName)
		print("Attempting State: %s -> %s" % [currentState, state])
		print("Reason: %s" % reason)
	
	currentState = state
	
	# Calculate the difference between the new stats and the old stats
	# Adjust the current storage by that amount then emit that the storage
	# capacity changed and the amount it changed by
	var storageDifference = stateStats[currentState][0] - currentStorageCapacity
	currentStorageCapacity += storageDifference
	if storageDifference != 0:
		if superDebug and stateDebug:
			print("Trying to update storage capacity")
		EventHandler.hiveCellStorageChanged.emit(storageDifference)
	
	if superDebug and stateDebug:
		print("Updating Sprite")
		print("Updating Temperature Timer")
		print("__________________________________________")
	updateSprite(currentState)
	
	if currentState >= ActiveCellStateThreshold:
		$UpdateTemperatureTimer.paused = false
	else:
		$UpdateTemperatureTimer.paused = true
		resetTemperatureTimer()

func updateSprite(spriteFrame, reason=""):
	if superDebug and animationDebug:
		print("__________________________________________")
		print("Cell Name %s" % cellName)
		print("Attempting Animation: %s -> %s" % [$AnimatedSprite2D.frame, spriteFrame])
		print("Reason: %s" % reason)
		print("__________________________________________")
	
	$AnimatedSprite2D.set_frame(spriteFrame)

func getNeighborCells():
	var nearbyThings = $TemperatureCircle.get_overlapping_areas()

	var neighborCells = []
	for thing in nearbyThings:
		if thing.is_in_group("HiveCell"): 
			neighborCells.append(thing)
	return neighborCells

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
	
