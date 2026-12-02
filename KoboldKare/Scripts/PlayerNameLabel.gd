extends Node

# PlayerNameLabel.gd
# Maps PhotonNetwork.NickName to Godot multiplayer peer name system (e.g., get_multiplayer().get_unique_id() or player data source)
func _ready():
	var text_label = self.get_node("PlayerNickname") as Label
	if get_child_count() > 0 and has_node(text_label):
		text_label.text = "Player" + str(get_multiplayer().get_unique_id())