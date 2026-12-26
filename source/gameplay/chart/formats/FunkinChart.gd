
class_name FunkinChart extends Node

static func apply(song_chart, meta_data, difficulty = "normal", events_path = ""):
	SongData.playerNotes.clear();
	SongData.opponentNotes.clear();
	SongData.songSections.clear();
	SongData.songEvents.clear();
	
	var notes_data = song_chart.get("notes", {});
	var difficulty_notes = notes_data.get(difficulty, []);
	
	var play_data = meta_data.get("playData", {});
	
	SongData.song = meta_data.get("songName", "bopeebo");
	SongData.stage = play_data.get("stage", "stage");
	
	SongData.player1 = play_data.get("characters", {}).get("player", "bf");
	SongData.player2 = play_data.get("characters", {}).get("opponent", "dad");
	SongData.gfPlayer = play_data.get("characters", {}).get("girlfriend", "gf");
	
	SongData.isPixelStage = false;
	SongData.needVoice = true;
	
	var scroll_speed = song_chart.get("scrollSpeed", 1.0);
	if scroll_speed is Dictionary:
		SongData.songSpeed = scroll_speed.get(difficulty, 1.0);
	else:
		SongData.songSpeed = scroll_speed;
		
	for i in difficulty_notes:
		var direction = int(i.get("d", 0));
		
		var note = [
			float(i.get("t", 0.0)),
			direction % 4,
			float(i.get("l", 0.0)),
			"",
			null,
			null
		];
		
		if direction >= 4:
			SongData.opponentNotes.append(note);
		else:
			SongData.playerNotes.append(note);
			
	SongData.playerNotes.sort_custom(func(a, b): return a[0] < b[0]);
	SongData.opponentNotes.sort_custom(func(a, b): return a[0] < b[0]);
	
	SongData.timeChanges = meta_data.get("timeChanges", []);
	
	if !SongData.timeChanges.is_empty():
		SongData.timeChanges.sort_custom(func(a, b): return float(a.get("t", 0)) < float(b.get("t", 0)))
		SongData.songBpm = float(SongData.timeChanges[0].get("bpm", 100.0))
	else:
		SongData.songBpm = 100.0
		
	load_events(song_chart, events_path);
	
static func load_events(song_chart, events_path = ""):
	var events = song_chart.get("events", []);
	
	if !events.is_empty():
		SongData.songEvents = events;
		return;
		
	if events_path.is_empty():
		return;
		
	if !FileAccess.file_exists(events_path):
		return;
		
	var file = FileAccess.open(events_path, FileAccess.READ);
	var json = JSON.new();
	var error = json.parse(file.get_as_text());
	file.close();
	
	if error != OK:
		return;
		
	SongData.eventsData = json.data;
	SongData.songEvents = json.data.get("song", {}).get("events", []);
	
static func generate_sections():
	SongData.songSections.clear();
	
	var max_time = 0.0;
	
	for note in SongData.playerNotes:
		max_time = maxf(max_time, note[0] + note[2]);
	for note in SongData.opponentNotes:
		max_time = maxf(max_time, note[0] + note[2]);
	for event in SongData.songEvents:
		max_time = maxf(max_time, float(event.get("t", 0)));
		
	print(max_time)
	#max_time = maxf(max_time, VocalManager.songLength);
	
	Conductor.mapBPMChanges()

	var total_sections = Conductor.get_section(max_time) + 1

	for i in range(total_sections):
		SongData.songSections.append({
			"altAnim": false,
			"bpm": 0.0,
			"changeBPM": false,
			"gfSection": false,
			"lengthInSteps": 16.0,
			"mustHitSection": i % 2 == 1
		})
