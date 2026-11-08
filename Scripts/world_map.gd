extends Node2D

const topLeftBorder: Vector2 = Vector2(0,0)
const bottomRightBorder: Vector2 = Vector2(1200, 750)

var activeScene: bool = true

# Called when the node enters the scene tree for the first time.
func _ready():
	$honeybee_forager.homeHivePosition = $WorldMapHive.position	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
	#var scalarTest = ($honeybee_worker.position - $resource_node.position).length()
#	scalarTest = 100/scalarTest
#e	$resource_node.scale = Vector2(scalarTest, scalarTest)
	#print(get_child_count())
	
