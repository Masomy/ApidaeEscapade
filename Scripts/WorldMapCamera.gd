extends Camera2D

const cameraSpeed = 10

const maxZoomIn = 4
const maxZoomOut = 1.0 / 4.0
const zoomRate = 10

var targetZoom = 1

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var debug = false
	
	var currentZoom = zoom[0]
	
	if Input.is_action_just_released("zoom_in"):
		targetZoom += zoomRate * delta

		
	if Input.is_action_just_released("zoom_out"):

		targetZoom -= zoomRate * delta
	
	currentZoom = lerpf(currentZoom, targetZoom, .5)
	
	#currentZoom = targetZoom
	currentZoom = clamp(currentZoom, maxZoomOut, maxZoomIn)
	
	var cameraSize = get_viewport_rect().size
	
	var cameraSizeH = cameraSize[0] * .5
	var cameraSizeV = cameraSize[1] * .5
	
	position += Input.get_vector("left", "right","up", "down") * cameraSpeed *  (1 / currentZoom)
	position[0] = clamp(position[0], limit_left + cameraSizeH, limit_right - cameraSizeH)
	position[1] = clamp(position[1], limit_top + cameraSizeV, limit_bottom - cameraSizeV)
	if debug:
		print("____________________________________")
		print("Current Zoom: ", currentZoom)
		print("____________________________________")
	
	zoom = Vector2(currentZoom, currentZoom)
	
	if Input.is_action_pressed("reset"):
		position = Vector2.ZERO
		targetZoom = 1
	
	
	
	
