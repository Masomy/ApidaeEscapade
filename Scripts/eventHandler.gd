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

signal requestGlobalTemperature(cell)



# Mouse Mode is meant to only be updated from the UI elements. No game elements
# should be setting mouse mode.
# Mouse Modes: 
# 0: Setting down expedition points on the world map.
var mouseMode = 0

func getMouseMode():
	return mouseMode
	
func setMouseMode(nextMouseMode):
	mouseMode = nextMouseMode

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.
