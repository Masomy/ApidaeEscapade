extends Node2D

@export var expeditionIndicator: PackedScene

#Key: integer that is gotten from UI, Value [position, UI element showing position]
var expeditionMarkers: Dictionary = {}

var selectedExpeditionMarker = 1

func _ready():
	addExpeditionMarker(0)
	expeditionMarkers[0][1].setVisibility(false)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if not EventHandler.isWorldMapActive() or selectedExpeditionMarker == 0:
		return
	if event.is_action_released("left_mouse_button"):
		if EventHandler.getMouseMode() == EventHandler.mouseModes.expedition:
			print("Succesful Event")
			
			var mousePosition = get_global_mouse_position()
			
			# Ensure that the mouse position is in the viewport.
			#Todo: Make this happen
			
			if not expeditionMarkers.has(selectedExpeditionMarker):
				addExpeditionMarker(selectedExpeditionMarker)
			
			expeditionMarkers[selectedExpeditionMarker][0] = mousePosition
			expeditionMarkers[selectedExpeditionMarker][1].position = mousePosition
			EventHandler.expeditionMarkerUpdated.emit(selectedExpeditionMarker, expeditionMarkers[selectedExpeditionMarker][0])



func assignBeeGroup(beeGroupNumber):
	if not expeditionMarkers.has(beeGroupNumber):
		addExpeditionMarker(beeGroupNumber)
		
	EventHandler.expeditionMarkerUpdated.emit(beeGroupNumber, expeditionMarkers[beeGroupNumber][0])

func addExpeditionMarker(markerNumber: int, markerPosition=Vector2.ZERO):
	var indicator = expeditionIndicator.instantiate()
	indicator.setLabel(str(markerNumber))
	expeditionMarkers[markerNumber] = [markerPosition, indicator]
	self.add_child(indicator)
	
func updateSelectedExpeditionMarker(newSelection):
	pass
	
