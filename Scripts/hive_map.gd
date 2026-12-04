extends Node2D

var activeScene: bool = false

# Cell management variables
@export var hiveCell: PackedScene

const NextHorizontalCell: Vector2 = Vector2(70, 0)
const NextVerticalCell: Vector2 = Vector2(-35, 60)

var cells: Array = []
const StartingCells = {
	# Base Hive Cells
	HiveCell.CellState.Honey : [
	686, 687, 688,
	737, 739, 740,
	789, 792, 793,
	841, 842, 843, 844,
	894,895, 896
	], 
	HiveCell.CellState.Brood: [
		738,
		790, 791,
	]
	}
const GridLength = 52
const GridHeight = 50
const GridStartingPosition = Vector2(-900, -1000)
var cellsGenerated = 0
var numActiveCells = 0
var activePositions: Array[Vector2] = []
var centerOfHive = Vector2.ZERO

# Called when the node enters the scene tree for the first time.
func _ready():
	makeHiveCellGrid(GridStartingPosition, GridLength, GridHeight)
	numActiveCells = 0
	initStartingCells()
	inactiveCameraView()
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass


#region Hive Cell Spawning
func spawnHiveCell(cellPosition: Vector2, cellType = HiveCell.CellState.Empty):
	var newHiveCell = hiveCell.instantiate()
	newHiveCell.cellName = "Cell %d" % cellsGenerated 
	newHiveCell.position = cellPosition
	newHiveCell.stateChanged.connect(updateCenterOfHive)
	newHiveCell.setState(cellType, "Hive Set State")
	cells.append(newHiveCell)
	add_child(newHiveCell)
	cellsGenerated += 1


func spawnHorizontalLine(startingPosition: Vector2, amount: int):
	var spawnPosition = startingPosition
	for x in range(amount):
		spawnHiveCell(spawnPosition)
		spawnPosition += NextHorizontalCell


func makeHiveCellGrid(startingPosition: Vector2, horizontalLength: int, verticalLength: int):
	var spawnPosition = startingPosition
	
	for x in range(verticalLength):
		spawnHorizontalLine(spawnPosition, horizontalLength)
		spawnPosition += NextVerticalCell
		if x % 2 == 1:
			spawnPosition += NextHorizontalCell
		
	print("Cells Generated: %d" % cellsGenerated)


func initStartingCells():
	for type in StartingCells:
		for cell in StartingCells[type]:
			cells[cell].setState(type, "Starting Hive Position")

#endregion


func updateCenterOfHive(cellPosition: Vector2, added=true):
	if added:
		numActiveCells += 1
		activePositions.append(cellPosition)
		recalculateCenter()
	else:
		numActiveCells -= 1
		activePositions.erase(cellPosition)
		recalculateCenter()


func recalculateCenter():
	centerOfHive = Vector2.ZERO
	for activeCellPosition in activePositions:
		centerOfHive += activeCellPosition
	centerOfHive /= numActiveCells
	for child in get_children():
		if child.is_in_group("Bee"):
			child.centerOfHive = centerOfHive


func inactiveCameraView():
	$Camera2D.inactiveCameraView(Vector2.ZERO, Vector2(.25, .25))


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("Bee"):
		if body.currentState == Nurse.NurseStates.GoForage:
			EventHandler.beeGoesToForage.emit(body.beeStats)
			body.beeGoesOutToForage()
