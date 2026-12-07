extends Node

func playAudio(sound, isPixelAudio = false, mode = Node.PROCESS_MODE_INHERIT, volume = 0.0):
	var sound_name = sound + ("-pixel" if isPixelAudio else "");
	
	var new_audio = AudioStreamPlayer.new();
	
	new_audio.stream = load("res://assets/sounds/%s.ogg"%[sound_name]);
	new_audio.volume_db = volume;
	new_audio.process_mode = mode;
	
	add_child(new_audio);
	
	new_audio.finished.connect(
		func():
			new_audio.queue_free()
	);
	
	new_audio.play();
	
	return new_audio;
