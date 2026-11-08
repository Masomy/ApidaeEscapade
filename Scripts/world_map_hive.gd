class_name WorldHive extends Area2D

# Current Resources
# Raw Resources
# Nectar, Water, Pollen, Plant Resin
var rawResources: Vector4 = Vector4.ZERO
# Processed Resources
var honey: float = 0 # Made from nectar
var beeBread: float = 0 # Made from nectar and pollen
var propolis: float = 0 # Made from plant resin

signal resourcesDeposited(beeBody)

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

# Collisions
func _on_body_entered(body):
	if body.is_in_group("Bee") and body.currentState==1:
		EventHandler.beeDepositedResources.emit(body)
		

#
#		var debug = false
#		if debug:
#			print("____________________________________")
#			print("Hive storing resources")
#			print("Stored Nectar: ", body.rawResources[0])
#			print("Stored Water: ", body.rawResources[1])
#			print("Stored Pollen: ", body.rawResources[2])
#			print("Stored Plant Resin: ", body.rawResources[3])
#
#		rawResources += body.rawResources
#		body.rawResources = Vector4.ZERO
#		if debug:
#			print("Hive Resources: ", rawResources)
#			print("Bee Resources: ", body.rawResources)
#			print("____________________________________")
#
		
