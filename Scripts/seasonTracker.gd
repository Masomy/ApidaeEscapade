extends Node
class_name SeasonTracker

const superDebug = false

enum Seasons {
	Spring,
	Summer,
	Fall,
	Winter
}


var SeasonSeconds: Dictionary[Seasons, float] = {
	Seasons.Spring: 300.0,
	Seasons.Summer: 300.0,
	Seasons.Fall: 300.0,
	Seasons.Winter: 10.0
}

var currentSeason: Seasons = Seasons.Spring
var currentSeconds: float = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	currentSeconds += delta
	
	if currentSeconds >= SeasonSeconds[currentSeason]:
		nextSeason()


func getSeasonProgress() -> float:
	return currentSeconds / SeasonSeconds[currentSeason]
	

func getCurrentSeason() -> Seasons:
	return currentSeason
	
	
func getNextSeason() -> Seasons:
	if currentSeason == Seasons.Winter:
		return Seasons.Winter
	return (currentSeason + 1) as Seasons


func nextSeason():
	if currentSeason == Seasons.Winter:
		if superDebug:
			print("Game end")
		endGame()
		return
	
	if superDebug:
		print("Next Season!")
	
	currentSeason = (currentSeason + 1) as Seasons
	currentSeconds = 0


func endGame():
	# Check if the victory conditions are met, 5000 honey
	# Then calculate score and store it in Event Handler 
	# to be referenced in the score screen
	EventHandler.endGame()
