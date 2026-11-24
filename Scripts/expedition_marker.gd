extends Node2D

@export var expeditionIndicator: PackedScene

#Key: integer that is gotten from UI, Value [position, UI element showing position, 
# 											 Resource Gathering Rate Percentage]
var expeditionMarkers: Dictionary = {}

var selectedExpeditionMarker = 1

const DefaultResourceGatheringPercentage = Vector4(.5, .1, .3, .1)

func _ready():
	EventHandler.beeGroupChanged.connect(assignBeeGroup)
	addExpeditionMarker(0)
	expeditionMarkers[0][1].setVisibility(false)
	

func _unhandled_input(event: InputEvent) -> void:
	if not EventHandler.isWorldMapActive() or selectedExpeditionMarker == 0:
		return
	if event.is_action_released("left_mouse_button"):
		if EventHandler.getMouseMode() == EventHandler.MouseModes.Expedition:
			print("Succesful Event")
			
			var mousePosition = get_global_mouse_position()
			
			# Ensure that the mouse position is in the viewport.
			#Todo: Make this happen
			
			if not expeditionMarkers.has(selectedExpeditionMarker):
				addExpeditionMarker(selectedExpeditionMarker)
			
			expeditionMarkers[selectedExpeditionMarker][0] = mousePosition
			expeditionMarkers[selectedExpeditionMarker][1].position = mousePosition
			assignBeeGroup(selectedExpeditionMarker)


func assignBeeGroup(beeGroupNumber):
	if not expeditionMarkers.has(beeGroupNumber):
		addExpeditionMarker(beeGroupNumber)
	
	var beeGroupMarker = expeditionMarkers[beeGroupNumber]
	EventHandler.expeditionMarkerUpdated.emit(beeGroupNumber, beeGroupMarker[0], beeGroupMarker[2])


func addExpeditionMarker(markerNumber: int, markerPosition=Vector2.ZERO):
	var indicator = expeditionIndicator.instantiate()
	indicator.setLabel(str(markerNumber))
	expeditionMarkers[markerNumber] = [markerPosition, indicator, DefaultResourceGatheringPercentage]
	self.add_child(indicator)


#region Gathering Rate Percentage Handling
func updateGatheringPercentage(markerNumber: int, gatheringPercentage: Vector4):
	if validateGatheringPercentage(gatheringPercentage):
		expeditionMarkers[markerNumber][2] = gatheringPercentage
	else:
		print("Gathering Percentage Invalid, scaling to appropriate percentage")
		expeditionMarkers[markerNumber][2] = gatheringPercentage.normalized()
	
	assignBeeGroup(markerNumber)


func validateGatheringPercentage(gatheringPercentage: Vector4) -> bool:
	return gatheringPercentage.dot(Vector4.ONE) == 1
#endregion
