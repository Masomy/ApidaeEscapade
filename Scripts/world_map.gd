extends Node2D

const topLeftBorder: Vector2 = Vector2(0,0)
const bottomRightBorder: Vector2 = Vector2(1200, 750)

var activeScene: bool = true

var honeyBee: PackedScene = preload("res://Scenes/honeybee_forager.tscn")
var beeCount: int = 0

@export var startingBees: int = 1

# Called when the node enters the scene tree for the first time.
func _ready():
	spawnBees(startingBees)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func spawnBees(numBees):
	for x in range(numBees):
		var currentBee = honeyBee.instantiate()
		beeCount += 1
		currentBee.beeStats.homeHivePosition = $WorldMapHive.position
		currentBee.beeStats.beeName = "Bee %d" % beeCount
		self.add_child(currentBee)

func inactiveCameraView():
	$Camera2D.inactiveCameraView(Vector2.ZERO, Vector2(.25, .25))
