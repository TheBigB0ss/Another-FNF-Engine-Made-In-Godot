extends CharacterScript

func on_ready():
	if game == null:
		return;
		
	if game.curSong == "winter-horrorland":
		return;
		
	if parent.character is AtlasSprite:
		parent.character.hidden_layers = ["HAT"];
		
