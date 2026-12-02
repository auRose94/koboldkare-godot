extends Button

func _ready():
	# Connect the pressed signal to our handler
	pressed.connect(_on_pressed)

func _on_pressed():
	# Call the popup handler singleton
	PopupHandler.instance.spawn_popup("JoinPrivateGame")
