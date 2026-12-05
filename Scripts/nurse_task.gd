extends Area2D
class_name NurseTask

const superDebug = false
const beeEnteredDebug = false


enum TaskTypes {RefineResources, TendToBrood, BuildCell} #Future: CoolHive, RemoveMite

@export var taskType: TaskTypes = TaskTypes.RefineResources
var taskPriority: float = 0

# Tend to brood is 300 points,
# Build cell is 150 points,
# Refine Resources is 10 points,
@export var completionTaskPoints: float = 10
var currentTaskPoints: float = 0

# Stats used for keeping track of costs
var rawResourceCost: Vector4 = Vector4.ZERO
var refinedResourceCost: Vector3 = Vector3.ZERO

# Stats used for refining resources
var refinedResourcesGained: Vector3 = Vector3.ZERO


signal taskHasFinished(finishedTaskType: TaskTypes)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Bee"):
		if superDebug and beeEnteredDebug:
			print("____________________________________")
		if body.canContributeToTask:
			var taskPointsToCompletion = completionTaskPoints-currentTaskPoints
			if superDebug and beeEnteredDebug:
				print("Total Needed Task Points: ", completionTaskPoints)
				print("Current Task Points: ", currentTaskPoints)
			
			if body.currentTaskPoints >= taskPointsToCompletion:
				if superDebug and beeEnteredDebug:
					print("Enough points to finish the task!")
					print("Bee points before: ", body.currentTaskPoints)
				
				body.currentTaskPoints -= taskPointsToCompletion
				currentTaskPoints += taskPointsToCompletion
				
				if superDebug and beeEnteredDebug:
					print("Bee points after: ", body.currentTaskPoints)
				
				body.removeTask(position)
				body.setState(Nurse.NurseStates.TaskPosition, "Bee Completed Task")
				taskCompleted()
			else: 
				if superDebug and beeEnteredDebug:
					print("Not Enough points to finish task :(")
					print("Bee points before: ", body.currentTaskPoints)
				# Change animation of task to represent progress
				currentTaskPoints += body.currentTaskPoints
				body.currentTaskPoints = 0
				
				if superDebug and beeEnteredDebug:
					print("Bee points after: ", body.currentTaskPoints)
					print("New Current Points: ", currentTaskPoints)
					
				body.setState(Nurse.NurseStates.NearbyRandomPosition, "Bee at task and didn't finish")
				
		else:
			if superDebug and beeEnteredDebug:
				print("Bee can't contribute :(")
			body.setState(Nurse.NurseStates.NearbyRandomPosition, "Bee at task and can't contribute")
		if superDebug and beeEnteredDebug:
			print("____________________________________")


func setTaskType(newTaskType: TaskTypes, newRawCost:=Vector4.ZERO, newRefinedCost:=Vector3.ZERO, refinedGain:=Vector3.ZERO):
	taskType = newTaskType
	match taskType:
		TaskTypes.RefineResources:
			completionTaskPoints = 10
			taskPriority = 1
			$AnimatedSprite2D.frame = 1
		TaskTypes.TendToBrood:
			completionTaskPoints = 300
			taskPriority = 6
			$AnimatedSprite2D.frame = 0
		TaskTypes.BuildCell:
			completionTaskPoints = 150
			taskPriority = 3
			$AnimatedSprite2D.frame = 1
	rawResourceCost = newRawCost
	refinedResourceCost = newRefinedCost
	refinedResourcesGained = refinedGain


func taskCompleted():
	taskHasFinished.emit(taskType)
	queue_free()


func cancel():
	EventHandler.gainResources(rawResourceCost, refinedResourceCost)
	queue_free()


func setTaskCompletionPoints(amountTaskPoints: float):
	completionTaskPoints = amountTaskPoints
