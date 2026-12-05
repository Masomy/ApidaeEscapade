extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.





func _on_game_instructions_button_pressed() -> void:
	%NormalButtons.visible = false
	%InstructionsPanel.visible = true


func _on_close_instructions_button_pressed() -> void:
	%NormalButtons.visible = true
	%InstructionsPanel.visible = false
