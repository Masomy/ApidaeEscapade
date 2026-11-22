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

# Called when the node enters the scene tree for the first time.
func _ready():
	makeHiveCellGrid(GridStartingPosition, GridLength, GridHeight)
	initStartingCells()
	inactiveCameraView()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func spawnHorizontalLine(startingPosition: Vector2, amount: int):
	var spawnPosition = startingPosition
	for x in range(amount):
		var newHiveCell = hiveCell.instantiate()
		newHiveCell.cellName = "Cell %d" % cellsGenerated 
		newHiveCell.position = spawnPosition
		spawnPosition += NextHorizontalCell
		cells.append(newHiveCell)
		add_child(newHiveCell)
		cellsGenerated += 1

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

func inactiveCameraView():
	$Camera2D.inactiveCameraView(Vector2.ZERO, Vector2(.25, .25))
