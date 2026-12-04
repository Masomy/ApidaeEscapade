extends Node2D
class_name ExpeditionHandler

@export var expeditionIndicator: PackedScene

#Key: integer that is gotten from UI, Value [position, UI element showing position, 
# 											 Resource Gathering Rate Percentage]
var expeditionMarkers: Dictionary[String, Array] = {}

var selectedExpeditionMarker: String = "0"

const DefaultResourceGatheringPercentage = Vector4(.5, .1, .3, .1)
# Protected Groups
const WorldDefault = "World Default"
const HiveDefault = "Hive Default"


func _ready():
	EventHandler.beeGroupChanged.connect(assignBeeGroup)
	EventHandler.newSelectedMarker.connect(newSelectedMarker)
	EventHandler.newGatheringScalar.connect(updateGatheringPercentage)
	addExpeditionMarker(WorldDefault)
	addExpeditionMarker(HiveDefault)
	expeditionMarkers[WorldDefault][1].setVisibility(false)
	expeditionMarkers[HiveDefault][1].setVisibility(false)
	

func _unhandled_input(event: InputEvent) -> void:
	if not EventHandler.isWorldMapActive() or selectedIsProtectedGroup():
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


func selectedIsProtectedGroup() -> bool:
	return selectedExpeditionMarker == WorldDefault or selectedExpeditionMarker == HiveDefault


func assignBeeGroup(beeGroupNumber: String):
	if not expeditionMarkers.has(beeGroupNumber):
		addExpeditionMarker(beeGroupNumber)
	
	var beeGroupMarker = expeditionMarkers[beeGroupNumber]
	EventHandler.expeditionMarkerUpdated.emit(beeGroupNumber, beeGroupMarker[0], beeGroupMarker[2])


func addExpeditionMarker(markerNumber: String, markerPosition=Vector2.ZERO):
	var indicator = expeditionIndicator.instantiate()
	indicator.setLabel(markerNumber)
	expeditionMarkers[markerNumber] = [markerPosition, indicator, DefaultResourceGatheringPercentage]
	self.add_child(indicator)


#region Gathering Rate Percentage Handling
func updateGatheringPercentage(expeditionGroup: String, gatheringPercentage: Vector4):
	if not expeditionMarkers.has(expeditionGroup):
		addExpeditionMarker(expeditionGroup)
		
	if validateGatheringPercentage(gatheringPercentage):
		expeditionMarkers[expeditionGroup][2] = gatheringPercentage
	else:
		# print("Gathering Percentage Invalid, scaling to appropriate percentage")
		expeditionMarkers[expeditionGroup][2] = gatheringPercentage.normalized()
	
	assignBeeGroup(expeditionGroup)


func validateGatheringPercentage(gatheringPercentage: Vector4) -> bool:
	return gatheringPercentage.dot(Vector4.ONE) == 1
#endregion


func newSelectedMarker(newMarker:String):
	selectedExpeditionMarker = newMarker
