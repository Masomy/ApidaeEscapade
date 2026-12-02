class_name WorldHive extends Area2D

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

# Collisions
func _on_body_entered(body):
	if body.is_in_group("Bee"):
		if body.currentState == Forager.BeeForagingStates.GoIntoHive:
			EventHandler.beeGoesToNurse.emit(body.beeStats, Vector2(1000, 500))
			body.beeGoesIntoTheHive()
		else: 
			EventHandler.beeDepositedResources.emit(body)
