extends Node
# AlarmClockUpgrade.gd - Ported from Unity to Godot 4

func purchase():
	# Call the DayNightCycle autoload singleton
	DayNightCycle.bought_alarm_clock()