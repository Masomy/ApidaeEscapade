extends Node2D

const superDebug = false

const spawnRangeSize: int = 500

const ResourceModification = 3

const seasonStatistics: Dictionary = {
	"Spring": {
		# Timing Specifics
		# pass
		# Cluster Specifics
		# How far apart the resource nodes can be from the cluster center
		"clusterMagnitudeRange": [100, 500], 
		# The amount of resource nodes to spawn in a cluster
		# Uses a gaussian distribution: mean, deviation, min, max
		"numResourceNodeRange": [3, 3, 1, 10], 
		
		# Resource Node Specifics
		# Offered Resources: Nectar, Water, Pollen, Plant Resin
		"offeredResources": Vector4(125, 18.75, 37.5, 18.75),
		"offeredResourcesVariation": [[.8, 1.2], [.8, 1.2], [.8, 1.2], [.8, 1.2]],
		"gain": Vector4(.5, .1, .25, .1),
		"gainVariation": [[1, 1], [1, 1], [1, 1], [1, 1]],
		"longevity": 120,
		"longevityVariation": [.8, 1.2]
	}, 
	"Summer": null,
	"Fall": null
}

var currentSeasonStatistics = seasonStatistics["Spring"]

var resourceNodeTracker: Dictionary = {
	# Key: The spawn increment of the resource cluster
	# Value: The amount of resource nodes in that spawn increment
}

# Default timer ticks
var spawnLikelihood: float = 1
@export var resourceNodeScene: PackedScene = preload("res://Scenes/resource_node.tscn")


# Called when the node enters the scene tree for the first time.
func _ready():
	spawnCluster(3)
	
func _resource_node_spawner_timeout():
	var randSpawnIncrement = randi_range(0, 6)
	spawnCluster(randSpawnIncrement)

func spawnCluster(spawnIncrement):
	# Set up the cluster center and move it to the proper range increment
	var clusterCenter = randomVector2(spawnRangeSize, spawnRangeSize)
	
	var rangeIncrementVector = Vector2.ZERO.direction_to(clusterCenter)
	rangeIncrementVector *= spawnRangeSize * spawnIncrement
	
	clusterCenter += rangeIncrementVector
	
	var seasonMagnitude = currentSeasonStatistics["clusterMagnitudeRange"]
	var randomClusterMagnitude = randf_range(seasonMagnitude[0], seasonMagnitude[1])
	var seasonNodeAmount = currentSeasonStatistics["numResourceNodeRange"]
	var nodeSpawnAmount = clamp(floor(randfn(seasonNodeAmount[0], seasonNodeAmount[1])), seasonNodeAmount[2], seasonNodeAmount[3])
	
	for x in range(nodeSpawnAmount):
		var nodeVector = randomVector2(randomClusterMagnitude, randomClusterMagnitude)
		createResourceNode(nodeVector + clusterCenter)
		
	if superDebug:
		print("____________________________________")
		print("Cluster Center %v" % clusterCenter)
		print("Spawn Increment: %d" % spawnIncrement)
		print("Number of resource nodes: %d" % nodeSpawnAmount)
		
		print("Resource Node Tracker:")
		for key in resourceNodeTracker.keys():
			print(str(key) + ": " + str(resourceNodeTracker[key]))
		print("____________________________________")
	
func createResourceNode(nodePosition: Vector2):
	var currentNode = resourceNodeScene.instantiate()
	currentNode.position = nodePosition
	
	var givenResources = randomizeVector4(
		currentSeasonStatistics["offeredResources"], 
		currentSeasonStatistics["offeredResourcesVariation"]
	)
	currentNode.offeredResources = givenResources * ResourceModification
	currentNode.totalStartingResources = givenResources.dot(Vector4.ONE)
	
	var resourceGain = randomizeVector4(
		currentSeasonStatistics["gain"],
		currentSeasonStatistics["gainVariation"]
	)
	currentNode.resourceGain = resourceGain * ResourceModification
	
	var longevity = currentSeasonStatistics["longevity"]
	var longevityVariation = currentSeasonStatistics["longevityVariation"]
	longevity *= randf_range(longevityVariation[0], longevityVariation[1])
	currentNode.startingLongevity = longevity
	currentNode.currentLongevity = longevity
	
	var spawnIncrement = int(floor(nodePosition.length() / spawnRangeSize))
	if not resourceNodeTracker.has(spawnIncrement):
		resourceNodeTracker[spawnIncrement] = 0
	
	resourceNodeTracker[spawnIncrement] += 1
	
	currentNode.resourceNodeDied.connect(nodeDied)
	
	if superDebug:
		currentNode.printStats()
	
	self.add_child(currentNode)

func randomizeVector4(targetVector: Vector4, ranges):
	for x in range(4):
		targetVector[x] = targetVector[x] * randf_range(ranges[x][0], ranges[x][1])
	
	return targetVector
	
func randomVector2(vectorRange: int, maxMagnitude=-1):
	var randVector = Vector2(randf_range(-vectorRange, vectorRange), randf_range(-vectorRange, vectorRange))
	
	if maxMagnitude > 0:
		randVector = randVector.limit_length(maxMagnitude)
	
	return randVector

func nodeDied(nodePosition: Vector2):
	var nodeSpawnIncrement = int(floor(nodePosition.length() / spawnRangeSize))
	if resourceNodeTracker.has(nodeSpawnIncrement): 
		if superDebug: print("Node Died in spawn range: %d" % nodeSpawnIncrement)
		resourceNodeTracker[nodeSpawnIncrement] -= 1
