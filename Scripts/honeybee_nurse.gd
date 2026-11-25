extends CharacterBody2D
class_name Nurse

enum  NurseStates {Defualt}

var beeStats: BeeData = BeeData.new()

var currentState: NurseStates = NurseStates.Defualt

var maxTaskPoints: float = 30
var currentTaskPoints: float = 30

# Movement Necesities
var currentRotation: float = 0
var targetRotation: float = 0
var targetPosition: Vector2 = Vector2.ZERO

# The rotation distance a bee can start moving to the target in radians
const rotationThreshold = PI/8
# How many units the bee can be within to be at the target
const targetDistanceThreshold: int = 10



func _process(delta):
	beeStats.reduceLongevity(delta) # Reduce the longevity by 1 every second
	if beeStats.currentLongevity <= 0:
		deathEffects()
		
	crawlingMovement(delta)


func crawlingMovement(delta):
	# Update the rotation of the bee
	targetRotation = (targetPosition - position).angle()
	currentRotation = wrapf(currentRotation, -PI, PI)
	
	var rotationDifference = wrapf(targetRotation - currentRotation, -PI, PI)
	
	# If the bee is within the turn radius of the target rotation snap to it.
	if(abs(rotationDifference) < beeStats.getTurnRadius() * delta):
		currentRotation = targetRotation
	# If the bee's rotation is less than the target
	elif(rotationDifference < 0):
		currentRotation -= beeStats.getTurnRadius() * delta
	# If the bee's rotation is more than the target
	elif(rotationDifference > 0):
		currentRotation += beeStats.getTurnRadius() * delta
	
	
	rotationDifference = wrapf(targetRotation - currentRotation, -PI, PI)
	if abs(rotationDifference) <= rotationThreshold and not (targetPosition-position).length() <= targetDistanceThreshold:
		# Handle moving the bee in the direction it's pointing.
		var movement = Vector2.from_angle(currentRotation).normalized()
		velocity = movement * beeStats.getMovementSpeed()
	else:
		# We have reached the target position
		velocity = Vector2.ZERO

	# Set the direction of the bee sprite to the direction its moving
	rotation = currentRotation + PI/2
	
	move_and_slide()


func deathEffects():
	pass
