extends CharacterScript

func on_ready():
	if game == null:
		return;
		
	if game.curSong == "winter-horrorland":
		return;
		
	if parent.character is AtlasSprite:
		parent.character.on_symbol_create = func(symbol):
			for layer in symbol.layers:
				if layer.name.begins_with("HAT"):
					layer.visible = false;
					
