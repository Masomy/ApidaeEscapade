extends Node2D



var WinText = "You Won!"
var LossText = "You Lost"

var WinDescription = "You managed to collect enough honey for your bees to survive the winter!
Your bees will start harvesting more honey in early spring.\n"
var LossDescription = "You did not collect enough honey to feed your bees through winter.
The colony will shrink in numbers and begin to starve.
With luck some bees will survive but the colony will be weakened.\n"

var ScoreScreenText = "Raw Resource Score: %f
Refined Resource Score: %f
Bee Score: %f
Hive Score: %f

Total: %f"


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if EventHandler.hasWon: 
		%WinLossLabel.text = WinText
		%ColonyDescriptionLabel.text = WinDescription
	else:
		%WinLossLabel.text = LossText
		%ColonyDescriptionLabel.text = LossDescription
	
	%ScoreLabel.text = ScoreScreenText % EventHandler.getIndividualScores()


func _on_play_again_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Title Screen.tscn")
