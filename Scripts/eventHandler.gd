extends Node

signal beeDepositedResources(beeBody)
signal RequestGlobalTemperature(cell)

# Mouse Mode is meant to only be updated from the UI elements. No game elements
# should be setting mouse mode.

# Mouse Modes: 
# 0: Setting down expedition points on the world map.
var mouseMode = 0

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

func getMouseMode():
	return mouseMode
	
func setMouseMode(nextMouseMode):
	mouseMode = nextMouseMode
