extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass
	
func setLabel(labelText: String):
	%ExpeditionLabel.text = labelText

func setVisibility(visibility: bool):
	visible = visibility
