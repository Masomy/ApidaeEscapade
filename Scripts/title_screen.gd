extends Node2D

enum Modes {Main, Instructions, Credits}

var instructionsButtonText = "Close Instructions"
var creditsButtonText = "Close Credits"

var instructionsText = "The goal of Apidae Escapade is to get 1,500 honey to survive the winter.
Bees will collect raw resources they find and bring them back to the hive.
Bees in the hive will then refine those resources to build up your hive and bee count.

Controls:
Use WASD to move the camera around and tab to reset it.
Clicking on the bottom left swaps between 2 views, the world view and the hive view.

World View:
While on the world view you can select bees displayed on the bottom screen and change their expedition groups.
Bees will automatically go and search for flowers around their expediton marker.
Clicking in the world will put your selected expedition marker down.

Hive View:
While in the hive view you can build new cells by selecting a build type and clicking on an adjacent cell.
While not building you can click on brood cells to build new bees. Select the jelly upgrades you want to infuse into the bee."

var creditsText = "Background Music: Spring Breeze (Beautiful Inspiring Piano Background Music by TwoTwice)
	https://pixabay.com/music/solo-piano-spring-breeze-beautiful-inspiring-piano-background-music-493254/"


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func _on_game_instructions_button_pressed() -> void:
	toggleInstructions(Modes.Instructions)


func _on_credits_button_pressed() -> void:
	toggleInstructions(Modes.Credits)


func _on_close_instructions_button_pressed() -> void:
	toggleInstructions(Modes.Main)


func _on_start_game_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/game_port.tscn")
	
	
func toggleInstructions(currentMode: Modes):
	match currentMode:
		Modes.Main:
			%NormalButtons.visible = true
			%InstructionsPanel.visible = false
		Modes.Instructions:
			%Label.text = instructionsText
			%CloseInstructionsButton.text = instructionsButtonText
			%NormalButtons.visible = false
			%InstructionsPanel.visible = true
		Modes.Credits:
			%Label.text = creditsText
			%CloseInstructionsButton.text = creditsButtonText
			%NormalButtons.visible = false
			%InstructionsPanel.visible = true
