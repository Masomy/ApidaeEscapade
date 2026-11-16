extends Node

# These are signals that need to be passed between different views.

# Signal between the World Map Hive to the Gameport to deposit
# resources
signal beeDepositedResources(beeBody)
# Signal between the expedition marker telling the bee the marker 
# position changed
signal expeditionMarkerUpdated(markerNumber, markerPosition)
# Signal between the bee and expedition marker asking for a position
# of an expedition marker
signal beeGroupChanged(beeGroupNumber)

# Signal between the resource node and resource node generator (and maybe bees in future)
# that says a resource node at this position has died
# signal resourceNodeDied(nodePosition)
signal hiveCellStorageChanged(amountChanged)

signal requestGlobalTemperature(entity)

# Mouse Mode is meant to only be updated from the UI elements. No game elements
# should be setting mouse mode.
enum mouseModes {expedition, Menu, BuildMode, SelectionMode}
enum activeScenes {worldMap, hiveMap}

var currentMouseMode = mouseModes.expedition

var hiveMapActive = false
var worldMapActive = true

#region Mouse Mode Functions
func getMouseMode():
	return currentMouseMode
	
func setMouseMode(nextMouseMode):
	currentMouseMode = nextMouseMode
#endregion

#region Active Scene Functions
func getHiveMapActive():
	return hiveMapActive
	
func getWorldMapActive():
	return worldMapActive
	
func toggleActiveScene():
	hiveMapActive = not hiveMapActive
	worldMapActive = not worldMapActive
	
func setActiveScene(activeScene: activeScenes):
	hiveMapActive = activeScene == activeScenes.hiveMap
	worldMapActive = not hiveMapActive
#endregion

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.
	
	
