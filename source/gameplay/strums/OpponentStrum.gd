extends Node2D

var notes = ["left", "down", "up", "right"];
var strumArray = [];
var offSetShit = 105;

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

var chart = {};
var notesList = [];
var array_notes = [];
var opponentNotes = [];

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
		strumNote.position.x = i * offSetShit;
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
			
	for i in SongData.opponentNotes:
		var noteData = [i[0], i[1], i[2], i[3], i[4], i[5]];
		if typeof(noteData[3]) != TYPE_STRING:
			noteData[3] = "";
			
		array_notes.insert(0, noteData);
		
	array_notes.sort_custom(func(a,b): return a[0]<b[0]);
	
	self.visible = !Global.is_on_mobile;
	
func update_strum_background():
	var note_size = strumArray[0].get_rect().size * strumArray[0].scale;
	strum_background.position = Vector2((strumArray[0].position.x - note_size.x / 2) - 60, ((strumArray[0].position.y - note_size.y) - 120) - 600 if GlobalOptions.down_scroll else (strumArray[0].position.y - note_size.y) - 120);
	strum_background.size = Vector2((strumArray[strumArray.size() - 1].position.x - strumArray[0].position.x + note_size.x) + 120, 900);
	
var spawnId = 0;
var notes_to_delete = [];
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
			
		var note_y = strum_pos.y + (Conductor.getSongTime - note.strumTime) * song_multiplier * Conductor.songSpeed * scroll_direction;
		note.position.y = strum_pos.y if note.is_pressing else note_y;
		
		if note.isPlayer:
			continue;
			
		if note.sustainLength <= 0:
			if Conductor.getSongTime > note.strumTime + 320:
				notes_to_delete.append(note);
			elif !note.is_pressing && Conductor.getSongTime > note.strumTime + note.ogSustain + 335:
				notes_to_delete.append(note)
				
	for note in opponentNotes:
		if (!is_instance_valid(note) or note.isPlayer or note.is_a_bad_note or note.ignoreNote):
			continue;
			
		if Conductor.seekTime >= 0.0 && note.strumTime < Conductor.seekTime:
			notes_to_delete.append(note);
			continue;
			
		if Conductor.getSongTime < note.strumTime:
			continue;
			
		self.emit_signal("noteHit", note, true);
		
		if note.manyHits > 0:
			continue
			
		if note.sustainLength <= 0:
			note.is_pressing = false;
			notes_to_delete.append(note);
			continue;
			
		if is_instance_valid(note.note):
			note.note.queue_free();
			note.note = null;
			
		note.is_pressing = true;
		
	notesList = notesList.filter(func(note): return note != null);
	
	for i in strumNode.get_child_count():
		var note = strumArray[i];
		if note.reset_arrow_anim > 0:
			note.reset_arrow_anim = max(note.reset_arrow_anim - 4.0 * delta, 0.0);
		else:
			note.play_note_anim("static");
			
	for note in notes_to_delete:
		if !is_instance_valid(note):
			continue;
			
		opponentNotes.erase(note);
		notesList.erase(note);
		note.queue_free();
		
	notes_to_delete.clear();
	
func notesAppears():
	for i in strumNode.get_child_count():
		var strumNote = strumArray[i];
		strumNote.modulate.a = 0.0;
		
		var tw = get_tree().create_tween();
		tw.tween_property(strumNote, "modulate:a", 1.0, 1.0).set_delay(0.5 + (0.2 * i)).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT);
		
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
	note.must_press = note.isPlayer;
	note.visible = !GlobalOptions.middle_scroll;
	
	self.emit_signal("noteCreated", note, true);
	
	note.emit_signal("noteCreated", note);
	
	if value1 != null && value2 != null && note.type == "Echo Note":
		note.manyHits = value1;
		note.amount = value2;
		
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
		
	opponentNotes.append(note);
	notesList.append(note);
	notesList.sort_custom(Callable(self, "sort_notes"));
	
	noteNode.add_child(note);
	
func sort_notes(a, b):
	if a != null && b != null:
		return a.strumTime < b.strumTime;
		
