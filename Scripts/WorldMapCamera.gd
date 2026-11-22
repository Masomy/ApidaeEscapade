extends Camera2D

const cameraSpeed = 10

@export var isWorldMap: bool

const maxZoomIn = 4
@export var maxZoomOut = 1.0 / 4.0
const zoomRate = 10

var targetZoom: float = 1
var targetPosition: Vector2 = Vector2.ZERO

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var debug = false
	
	if not (isWorldMap == EventHandler.isWorldMapActive()):
		return
	
	var currentZoom = zoom[0]
	if Input.is_action_just_released("zoom_in"):
		targetZoom += zoomRate * delta
	if Input.is_action_just_released("zoom_out"):
		targetZoom -= zoomRate * delta
	
	currentZoom = lerpf(currentZoom, targetZoom, .25)
	
	#currentZoom = targetZoom
	currentZoom = clamp(currentZoom, maxZoomOut, maxZoomIn)
	
	var cameraSize = get_viewport_rect().size
	
	var cameraSizeH = cameraSize[0] * .5
	var cameraSizeV = cameraSize[1] * .5
	
	targetPosition += Input.get_vector("left", "right","up", "down") * cameraSpeed *  (1 / currentZoom)
	targetPosition[0] = clamp(targetPosition[0], limit_left + cameraSizeH, limit_right - cameraSizeH)
	targetPosition[1] = clamp(targetPosition[1], limit_top + cameraSizeV, limit_bottom - cameraSizeV)
	if debug:
		print("____________________________________")
		print("Current Zoom: ", currentZoom)
		print("____________________________________")
	
	zoom = Vector2(currentZoom, currentZoom)
	position = targetPosition
	
	
	if Input.is_action_pressed("reset"):
		targetPosition = Vector2.ZERO
		targetZoom = 1
	
	
func inactiveCameraView(inactivePosition: Vector2, inactiveZoom: Vector2):
	position = inactivePosition
	zoom = inactiveZoom

	
