extends Node2D

var defaultResourceNodes: Array[ResourceNode]
var spawnRange: int = 600


# Default timer ticks
var spawnLikelihood: float = 1
@export var resourceNodeScene: PackedScene


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func _resource_node_spawner_timeout():
	var resourceNode = resourceNodeScene.instantiate()
	#print("Instantiated")
	var randVector = Vector2(randf_range(-spawnRange, spawnRange), randf_range(-spawnRange, spawnRange))
	resourceNode.position = randVector
	
	resourceNode.resourceGain = Vector4(.5, .1, .25, .1)
	
	#print("Set position randomly to", randVector)
	get_parent().add_child(resourceNode)

