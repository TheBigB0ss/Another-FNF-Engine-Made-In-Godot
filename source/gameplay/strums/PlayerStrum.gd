extends Node2D

var notes = ["left", "down", "up", "right"];
var strumArray = [];
var offSetShit = 0;
var coolOffset = 105;
var can_miss = false;

@export var song_multiplier = 0.45;
@export var note_data: Dictionary = {
	"Texture Folder": "default",
	"Note Texture": "notes",
	"Strum Texture": "strums",
	"Note Line Texture": "notes"
};
var strumNode = null;
var noteNode = null;
var strum_background:ColorRect;

var notesList = [];
var array_notes = [];
var playerNotes = [];
var notes_to_delete = [];

var skipIntro = false;

signal noteCreated(note, isOpponent);
signal noteHit(note, isOpponent);

func _ready() -> void:
	strumNode = Node2D.new();
	add_child(strumNode);
	
	noteNode = Node2D.new();
	add_child(noteNode);
	
	strum_background = ColorRect.new();
	strum_background.color = Color(0.0, 0.0, 0.0);
	strum_background.modulate.a = GlobalOptions.strum_background_alpha;
	strum_background.mouse_filter = Control.MOUSE_FILTER_IGNORE;
	add_child(strum_background);
	move_child(strum_background, 0);
	
	if GlobalOptions.quant_notes:
		note_data = {
			"Texture Folder": "default/quant",
			"Note Texture": "NOTE_assets",
			"Strum Texture": "NOTE_assets",
			"Note Line Texture": "NOTE_assets"
		};
		
	for i in notes.size():
		var strumNote = Note.new();
		strumNote.modulate.a = 0;
		strumNote.position.x = i * coolOffset;
		strumNote.isStrumNote = true;
		
		if !SongData.isPixelStage:
			strumNote.note_type = note_data["Texture Folder"];
			strumNote.note_skin = note_data["Note Texture"];
			strumNote.note_strum = note_data["Strum Texture"];
			strumNote.note_lines = note_data["Note Line Texture"];
			
		strumNote.noteData = i;
		
		strumNode.add_child(strumNote);
		strumArray.append(strumNote);
		
		strumNote.strumNote.play(str(notes[i], "Static"));
		
	update_strum_background();
	
	if !skipIntro:
		notesAppears();
	else:
		for i in strumNode.get_children():
			i.modulate.a = 1;
			
	for i in SongData.playerNotes:
		var noteData = [i[0], i[1], i[2], i[3], i[4], i[5]];
		if typeof(noteData[3]) != TYPE_STRING:
			noteData[3] = "";
			
		array_notes.insert(0, noteData);
		
	array_notes.sort_custom(func(a,b): return a[0]<b[0]);
	
func update_strum_background():
	var note_size = strumArray[0].get_rect().size * strumArray[0].scale;
	strum_background.position = Vector2((strumArray[0].position.x - note_size.x / 2) - 60, ((strumArray[0].position.y - note_size.y) - 120) - 600 if GlobalOptions.down_scroll else (strumArray[0].position.y - note_size.y) - 120);
	strum_background.size = Vector2((strumArray[strumArray.size() - 1].position.x - strumArray[0].position.x + note_size.x) + 120, 900);
	
var spawnId = 0;
func _process(delta):
	var scroll_direction = 1.0 if GlobalOptions.down_scroll else -1.0;
	var distance_offset = 4000 if GlobalOptions.down_scroll else 2200;
	
	while spawnId < array_notes.size():
		var distance = (array_notes[spawnId][0] - Conductor.getSongTime)*Conductor.songSpeed;
		
		if distance > distance_offset:
			break;
			
		spawnNote(array_notes[spawnId][0], array_notes[spawnId][1], array_notes[spawnId][2], array_notes[spawnId][3], array_notes[spawnId][4], array_notes[spawnId][5]);
		
		spawnId += 1;
		
	for note in notesList:
		if !is_instance_valid(note):
			continue;
			
		var strum = strumArray[note.noteData];
		var strum_pos = strum.position;
		
		note.position.x = strum_pos.x;
		note.rotation = strum.rotation;
		note.modulate.a = strum.modulate.a;
		note.scale = strum.scale;
		
		if is_instance_valid(note.holdSplash):
			note.holdSplash.global_position = strumNode.get_child(note.noteData).global_position;
			
		var note_y = strum_pos.y + (Conductor.getSongTime - note.strumTime) * song_multiplier* Conductor.songSpeed * scroll_direction;
		note.position.y = strum_pos.y if note.is_pressing else note_y;
		
		if note.missedLongNote or note.missTimer > 0:
			var release_diff = Conductor.getSongTime - note.release_time;
			note.position.y = (strum_pos.y + release_diff * song_multiplier * Conductor.songSpeed * scroll_direction);
			
		if !note.isPlayer:
			continue;
			
		if Conductor.seekTime >= 0 && note.strumTime < Conductor.seekTime:
			notes_to_delete.append(note);
			continue;
			
		if Conductor.getSongTime > note.strumTime + 155 && !note.is_pressing && !note.is_a_bad_note && !note.ignoreNote:
			note.missed = true;
			note.miss_note();
			
		if !note.isSustain:
			var delete_time = note.strumTime + note.ogSustain + 335 if note.ogSustain > 0 else note.strumTime + 320;
			
			if Conductor.getSongTime > delete_time && (note.missed or note.ignoreNote):
				notes_to_delete.append(note);
				
		if note.sustainLength > 0:
			if note.is_pressing && note.missTimer <= 0:
				self.emit_signal("noteHit", note, false);
				
	playerNotes = playerNotes.filter(func(note): return note != null);
	notesList = notesList.filter(func(note): return note != null);
	
	if GlobalOptions.isUsingBot:
		botInput();
	else:
		playerInput();
		
	for i in strumNode.get_child_count():
		var note = strumArray[i];
		if GlobalOptions.isUsingBot:
			if note.reset_arrow_anim > 0:
				note.reset_arrow_anim = max(note.reset_arrow_anim - 4.0 * delta, 0.0);
			else:
				note.play_note_anim("static");
				
		var key = "ui_%s"%GlobalOptions.keys[GlobalOptions.keys_list[i]][1];
		press_note(key, note);
		
	for note in notes_to_delete:
		if !is_instance_valid(note):
			continue;
			
		playerNotes.erase(note);
		notesList.erase(note);
		note.queue_free();
		
	notes_to_delete.clear();
	
func notesAppears():
	for i in strumNode.get_child_count():
		var strumNote = strumArray[i];
		strumNote.modulate.a = 0.0;
		
		var tw = get_tree().create_tween();
		tw.tween_property(strumNote, "modulate:a", 1.0, 1.0).set_delay(0.5 + (0.2 * i)).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT);
		
func playerInput():
	for note in notesList:
		if !is_instance_valid(note) or note.missed or !note.isPlayer:
			continue;
			
		var key = "ui_" + note.custom_note_dir;
		if (Input.is_action_just_pressed(key) && note.can_press && note.must_press):
			delete_note(note.custom_note_dir);
			
		if !note.is_pressing:
			continue;
			
		if Input.is_action_pressed(key):
			if note.missTimer <= note.MISS_LIMIT && note.missedLongNote:
				note.release_time = 0.0;
				note.missTimer = 0.0;
				
				strumArray[note.noteData].tap = false;
				note.missedLongNote = false;
				note.missed = false;
		else:
			note.missedLongNote = true;
			note.release_time = Conductor.getSongTime;
			
func botInput():
	for note in notesList:
		if !is_instance_valid(note) or note.missed or !note.isPlayer or note.is_a_bad_note or note.ignoreNote:
			continue;
			
		if (Conductor.getSongTime >= note.strumTime && note.can_press && note.must_press):
			delete_note(note.custom_note_dir);
			
			if note.manyHits > 0:
				continue;
				
			if note.sustainLength <= 0:
				note.is_pressing = false;
				notes_to_delete.append(note);
				continue;
				
			if !note.is_pressing:
				continue;
				
			note.is_pressing = true;
			note.missTimer = 0.0;
			
func press_note(key_to_press, strumNote):
	if GlobalOptions.isUsingBot:
		return;
		
	if Input.is_action_just_pressed(key_to_press) && !SongData.is_in_cutscene:
		if !strumNote.strumPressed:
			strumNote.play_note_anim("press");
			
			if strumNote.tap:
				strumNote.curNoteAnim = strumNote.NOTES_ANIM[strumNote.noteData];
				GlobalOptions.emit_signal("ghost_tapping_miss", strumNote);
				
	if !Input.is_action_pressed(key_to_press):
		strumNote.strumPressed = false;
		strumNote.play_note_anim("static");
		strumNote.tap = !GlobalOptions.ghost_tapping;
		
func spawnNote(strumTime, noteData, lenght, type, value1 = null, value2 = null):
	var data = int(noteData)%4;
	
	var note = Note.new();
	note.strumTime = strumTime;
	note.noteData = data;
	note.sustainLength = lenght;
	note.type = type;
	note.isGfNote = (type == "gf sing");
	note.is_altAnim = (type == "alt anim");
	note.no_anim = (type == "No Animation");
	note.is_hey_note = (type == "Hey!");
	note.isPlayer = true;
	note.must_press = note.isPlayer;
	
	if value1 != null && value2 != null && note.type == "Echo Note":
		note.manyHits = value1;
		note.amount = value2;
		
	self.emit_signal("noteCreated", note, false);
	
	note.emit_signal("noteCreated", note);
	
	var strum = strumArray[note.noteData];
	note.scale = strum.scale;
	note.rotation = strum.rotation;
	note.modulate.a = strum.modulate.a;
	note.strum_positions.y = strumNode.position.y + strum.position.y;
	note.position.x = strumNode.position.x + strum.position.x;
	
	note.note_type = strum.note_type;
	note.note_skin = strum.note_skin;
	note.note_strum = strum.note_strum;
	note.note_lines = strum.note_lines;
	note.fileType = strum.fileType;
	
	if note.note:
		note.note.offset = strum.note.offset;
		
	playerNotes.append(note);
	notesList.append(note);
	notesList.sort_custom(Callable(self, "sort_notes"));
	
	noteNode.add_child(note);
	
func delete_note(note_direction):
	var new_strumTime = INF;
	var new_note = null;
	
	playerNotes.sort_custom(Callable(self, "sort_notes"));
	notesList.sort_custom(Callable(self, "sort_notes"));
	
	notes_to_delete = notes_to_delete.filter(func(note): return note != null);
	
	for note in playerNotes:
		if !is_instance_valid(note):
			continue
			
		if note.custom_note_dir != note_direction or !note.can_press:
			continue;
			
		var distance = (note.strumTime - Conductor.getSongTime);
		if distance <= new_strumTime && note.can_press:
			new_strumTime = distance;
			new_note = note;
			
	if !is_instance_valid(new_note):
		return;
		
	self.emit_signal("noteHit", new_note, false);
	
	if new_note.manyHits > 0:
		return;
		
	if !new_note.isSustain:
		if new_note.is_a_bad_note:
			new_note.miss_note();
			
		new_note.queue_free();
		notes_to_delete.append(new_note);
		
		return;
		
	if is_instance_valid(new_note.note):
		new_note.note.queue_free();
		new_note.note = null;
		
	new_note.is_pressing = true;
	
func sort_notes(a, b):
	if a != null && b != null:
		return a.strumTime < b.strumTime;
		
