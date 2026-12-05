extends Node2D

const topLeftBorder: Vector2 = Vector2(0,0)
const bottomRightBorder: Vector2 = Vector2(1200, 750)

var activeScene: bool = true

var honeyBee: PackedScene = preload("res://Scenes/honeybee_forager.tscn")
var beeCount: int = 0

@export var startingBees: int = 1


var seasonColors: Dictionary[SeasonTracker.Seasons, Color] = {
	SeasonTracker.Seasons.Spring: Color("32905f"),
	SeasonTracker.Seasons.Summer: Color("2d8c2e"),
	SeasonTracker.Seasons.Fall: Color("737d2f"),
	SeasonTracker.Seasons.Winter: Color("adbf97")
}


func _ready():
	pass
	

func _process(_delta: float) -> void:
	var currentSeason = $SeasonTracker.getCurrentSeason()
	var nextSeason = $SeasonTracker.getNextSeason()
	var currentSeasonProgress = $SeasonTracker.getSeasonProgress()
	var currentSeasonColor = (1 - currentSeasonProgress) * seasonColors[currentSeason]
	var nextSeasonColor = currentSeasonProgress * seasonColors[nextSeason]
	
	%SeasonRect.color = currentSeasonColor + nextSeasonColor


func spawnBees(numBees):
	for x in range(numBees):
		var currentBee = honeyBee.instantiate()
		beeCount += 1
		currentBee.beeStats.homeHivePosition = $WorldMapHive.position
		currentBee.beeStats.beeName = "Bee %d" % beeCount
		currentBee.beeStats.beeSelectionGroup = ExpeditionHandler.WorldDefault
		self.add_child(currentBee)


func inactiveCameraView():
	$Camera2D.inactiveCameraView(Vector2.ZERO, Vector2(.25, .25))
