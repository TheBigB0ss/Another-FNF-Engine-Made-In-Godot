extends Node2D

@onready var voices = $chart_voices;
@onready var inst = $chart_inst;

@onready var iconP1 = $'grid_objs/icons/icon_player';
@onready var iconP2 = $'grid_objs/icons/icon_opponent';

@onready var chart_cam = $'Camera2D';
@onready var chart_bg = $bg;

@onready var event_text = $chart_UI/chart_objs/chartTab/eventsWindow/events_description;

@onready var grid = $'grid_objs/grid';
@onready var song_line = $'grid_objs/song_line';
@onready var selection = $'grid_objs/selection_box';
@onready var notes = $'grid_objs/notes';

@onready var player1Options = $chart_UI/chart_objs/chartTab/chartWindow/player1;
@onready var player2Options = $chart_UI/chart_objs/chartTab/chartWindow/player2;
@onready var gfOptions = $chart_UI/chart_objs/chartTab/chartWindow/gf;
@onready var stageOptions = $chart_UI/chart_objs/chartTab/chartWindow/stage;

@onready var note_type_button = $chart_UI/chart_objs/chartTab/notesWindow/note_type;
@onready var events_button = $chart_UI/chart_objs/chartTab/eventsWindow/event;

@onready var cool_file_save = $"FileDialog";
@onready var cool_events_save = $'FileDialogEvents';

@onready var chartBf = $chart_UI/chart_objs/chartTab/playerPreviewWindow/ChartBf;
@onready var chartEnemy = $chart_UI/chart_objs/chartTab/opponentPreviewWindow/EnemyChart;

@onready var chart_info = $chart_UI/chart_objs/infos/chart_info;
@onready var timeBar = $chart_UI/chart_objs/infos/BarSlider;

@onready var metronome1 = $metronome1;
@onready var metronome2 = $metronome2;
var last_metronome_beat = -1.0;

var curselected_note = [];
var curselected_event = []:
	set(value):
		if curselected_event == value:
			return;
			
		curselected_event = value;
		refresh_events_list();
		
var event_text_array = [];
var note_types = [
	"", 
	"gf sing", 
	"Hey!", 
	"No Animation", 
	"alt anim",
	"Echo Note",
	"Hurt Note"
];

@onready var noteVal1Text = $"chart_UI/chart_objs/chartTab/eventsWindow/value 1_text";
@onready var noteVal2Text = $"chart_UI/chart_objs/chartTab/eventsWindow/value 2_text";
@onready var currentNoteSelected = $chart_UI/chart_objs/chartTab/notesWindow/note_type;
@onready var notesEvents = $chart_UI/chart_objs/chartTab/eventsWindow/note_events;

var events = {
	"": "",
	"add cam zoom": "Value 1 = zoom value",
	"change character": "Value1 = character (0 = bf, 1 = dad, 2 = gf)\nValue2 = new character",
	"change bg": "Value1 = new Bg name",
	"play anim": "Value1 = character (0 = bf, 1 = dad, 2 = gf)\nValue2 = anim to play",
	"flash": "Value1 = flash speed\nValue2 = flash color (in hexa code)",
	"change song pitch": "Value 1 = new song pitch\nValue2 = instant change? (true or false)",
	"change song speed": "Value 1 = new song speed\nValue2 = instant change? (true or false)",
	"change song bpm": "Value 1 = new bpm",
	"set lyric": "Value 1 = Your Lyric Text \n(use :: if you want to split the text)\nValue 2 = steps (example: 10, 20, 30, 40...)"
};

var singAnims = [
	"singLeft",
	"singDown",
	"singUp",
	"singRight"
];

var grid_size = 40;

var free_Mouse = false;
var duet_notes = false;

var curSection = 0;
var is_playing = true;

var curSong = "";
var curStage = "stage";
var songDiff = "";

var characterList = [];
var stageList = [];

var chartBpm = 100;
var chartCrochet = (60.0 / chartBpm) * 1000.0;
var chartStepCrochet = chartCrochet / 4;

var snap = 1;

func get_characters():
	var charList = [];
	for i in Global.get_folder("assets/data/characters/"):
		if i.to_lower().contains("dead"):
			continue;
			
		if i.ends_with(".json"):
			charList.append(i);
			
	return charList;
	
func _ready():
	song_line.position.y = grid.position.y;
	iconP1.position.y = grid.position.y-50;
	iconP2.position.y = grid.position.y-50;
	chart_cam.position.y = grid.position.y;
	chart_bg.position.y = grid.position.y;
	
	for i in [player1Options, player2Options, gfOptions, stageOptions, notesEvents, note_type_button]:
		i.fit_to_longest_item = false;
		
	SongData.isOnChartMode = true;
	Discord.update_discord_info("chart menu", "Is in menus");
	
	%song_name.text = SongData.week_songs[0] if !SongData.week_songs.is_empty() else "test";
	songDiff = SongData.week_diffs;
	%song_difficulty.text = songDiff if !songDiff.is_empty() else "";
	
	characterList = get_characters();
	stageList = Global.get_folder("source/stages", true);
	
	for i in note_types:
		note_type_button.add_item(i);
		
	for i in events.keys():
		events_button.add_item(i);
		event_text_array.append(i);
		
	notesEvents.connect("item_selected", eventsChange);
	events_button.connect("item_selected", change_event_text);
	note_type_button.connect("item_selected", change_note_edit);
	
	for i in characterList:
		if i.contains(".json"):
			i = i.replace(".json", "");
			
		for j in [player1Options, player2Options, gfOptions]:
			j.add_item(i);
			
	for i in [player1Options, player2Options, gfOptions]:
		i.add_item("none");
		
	characterList.append("none.text");
	
	set_audio(%song_name.text, %song_difficulty.text);
	
	update_audio_volume();
	
	last_mute_inst = %mute_inst.button_pressed;
	last_mute_vocals = %mute_vocals.button_pressed;
	
	for i in stageList:
		stageOptions.add_item(i);
		
	loadJson(%song_name.text, %song_difficulty.text, SongData.updated_chart);
	load_section();
	
	grid.GRID_SIZE = grid_size;
	grid.grid_Y_size = SongData.songSections.size();
	
	grid._redraw_grid(9);
	grid.queue_redraw();
	song_line.size.x = 45;
	
	Conductor.reset();
	Conductor.changeBpm(SongData.songBpm);
	Conductor.bpm = SongData.songBpm;
	
	chartBpm = SongData.songBpm;
	
	%Bpm.value = SongData.songBpm;
	%song_speed.value = SongData.songSpeed;
	%is_pixel_stage.button_pressed = SongData.isPixelStage;
	
	for i in [player1Options, player2Options, gfOptions]:
		i.connect("item_selected", change_icons);
		
	play_song();
	update_chart_status();
	
func change_event_text(_item):
	event_text.text = "Event: %s\n\n%s"%[event_text_array[events_button.selected], events[event_text_array[events_button.selected]]];
	
func change_note_edit(_item):
	var selected_type = note_types[currentNoteSelected.selected];
	match selected_type:
		"Echo Note":
			setup_note_edit("many hits:", "strumTime offset:", true, 1.0, 0.01);
		_:
			setup_note_edit("value 1:", "value 2:", false);
			
func setup_note_edit(label1, label2, editable, value1 = 0.0, value2 = 0.0):
	noteVal1Text.text = label1;
	noteVal2Text.text = label2;
	
	%noteVal1.editable = editable;
	%noteVal2.editable = editable;
	
	%noteVal1.step = value1;
	%noteVal2.step = value2;
	
	if !editable:
		%noteVal1.value = 0;
		%noteVal2.value = 0;
		
	$chart_UI/chart_objs/chartTab/eventsWindow.set_height();
	
var icons_cache = {};
func get_icons(_char):
	if _char.contains(".json"):
		_char = _char.replace(".json", "");
		
	if _char == "none":
		return "no_icon";
		
	if icons_cache.has(_char):
		return icons_cache[_char];
		
	var path = "res://assets/data/characters/%s.json"%[_char];
	
	if !FileAccess.file_exists(path):
		return "no_icon";
		
	var file = FileAccess.open(path, FileAccess.READ);
	var data = JSON.parse_string(file.get_as_text());
	file.close();
	
	if !data.has("HealthIcon"):
		return "no_icon";
		
	icons_cache[_char] = data["HealthIcon"];
	return icons_cache[_char];
	
var last_iconP1 = "";
var last_iconP2 = "";
func change_icons(_char):
	var curIconP1 = characterList[player1Options.selected];
	var curIconP2 = characterList[player2Options.selected];
	
	if curIconP1 != last_iconP1:
		iconP1.reload_icon(get_icons(curIconP1), "idle");
		last_iconP1 = curIconP1;
		
	if curIconP2 != last_iconP2:
		iconP2.reload_icon(get_icons(curIconP2), "idle");
		last_iconP2 = curIconP2;
		
@onready var selectionRect = $grid_objs/SelectionBox;
var mouseBoxPos = Vector2.ZERO;
var isHolding = false;

var scroll_position = 0.0;
var new_scroll_position = 0.0;
var last_scroll_position = 0.0;

func _input(ev):
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				new_scroll_position += 250;
				
			MOUSE_BUTTON_WHEEL_UP:
				new_scroll_position -= 250;
				
	if ev is InputEventKey:
		if !ev.pressed:
			duet_notes = false;
			free_Mouse = false;
			return;
			
		if ev.ctrl_pressed:
			match ev.keycode:
				KEY_Z:
					undo();
					return;
					
				KEY_Y:
					redo();
					return;
					
		if %song_name.has_focus() or %song_difficulty.has_focus() or %"value 1".has_focus() or %"value 2".has_focus():
			return;
			
		match ev.keycode:
			KEY_DELETE:
				var notes_to_delete = selected_notes.duplicate();
				
				for note in notes_to_delete:
					if !is_instance_valid(note):
						continue;
						
					var lane = int(note.noteData) % 4;
					var note_array = SongData.get_note_array(note.noteData);
					
					for i in range(note_array.size() - 1, -1, -1):
						var data = note_array[i]
						if is_equal_approx(note.strumTime + Conductor.section_start_time(curSection), data[0]) && int(data[1]) == lane:
							note_array.remove_at(i);
							break;
							
				selected_notes.clear();
				notesSelected.clear();
				
				SongData.reload_section();
				refresh_section();
				
			KEY_Q:
				if !curselected_note.is_empty():
					change_selected_sustain(maxf(float(curselected_note[2]) - chartStepCrochet * 0.5, 0.0));
					
			KEY_E:
				if !curselected_note.is_empty():
					change_selected_sustain(maxf(float(curselected_note[2]) + chartStepCrochet * 0.5, 0.0));
					
			KEY_SHIFT:
				free_Mouse = true;
				
			KEY_CTRL:
				duet_notes = true;
				
			KEY_SPACE:
				play_song();
				
			KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER:
				if !ev.echo:
					changeSection(0);
					Conductor.getSongTime = Conductor.section_start_time(curSection);
					update_hud_position();
					
					Global.update_cursor("default");
					load_chart_stuff();
					
					inst.stream_paused = true;
					voices.stream_paused = true;
					
					SongData.week_songs = %song_name.text;
					SongData.week_diffs = %song_difficulty.text;
					
					var new_diff = %song_difficulty.text;
					var new_name = %song_name.text;
					
					var chart = {
						"strums": [{
							"player": SongData.playerNotes.duplicate(true),
							"opponent": SongData.opponentNotes.duplicate(true)
						}],
						"sections": SongData.songSections.duplicate(true),
						"events": SongData.songEvents.duplicate(true),
						"meta": {
							"song": SongData.song,
							"stage": SongData.stage,
							"player1": SongData.player1,
							"player2": SongData.player2,
							"gfVersion": SongData.gfPlayer,
							"needsVoices": SongData.needVoice,
							"speed": SongData.songSpeed,
							"bpm": SongData.songBpm,
							"isPixelStage": SongData.isPixelStage
						}
					};
					SongData.loadJson(new_name, new_diff, chart);
					Global.changeScene("gameplay/PlayState", true, false);
					SongData.isOnChartMode = true;
					
func change_selected_sustain(change):
	if curselected_note.is_empty():
		return;
		
	if is_equal_approx(float(curselected_note[2]), change):
		return;
		
	curselected_note[2] = change;
	%note_sustain_lenght.value = change;
	
	for note in arrayNotes:
		if !is_instance_valid(note):
			continue;
			
		if int(note.noteData) % 4 != int(curselected_note[1]):
			continue;
			
		if is_equal_approx(note.strumTime + Conductor.section_start_time(curSection), float(curselected_note[0])):
			note.sustainLength = change;
			spawn_sustain(note);
			return;
			
func mouse_inside(spr):
	var frame_texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	var sprite_rect = Rect2(-frame_texture.get_size() * spr.scale / 2.0, frame_texture.get_size() * spr.scale)
	return sprite_rect.has_point(spr.to_local(spr.get_global_mouse_position()));
	
func mouse_inside_sustain(note):
	var mouse_y = notes.get_local_mouse_position().y;
	var end_y = note.position.y + note.sustainLength * grid_size / chartStepCrochet;
	return absf(mouse_y - end_y) <= 12.0;
	
func update_song(scroll, update_time = false):
	if scroll == 0:
		return;
		
	if selectionRect.selectionRect != Rect2():
		selectionRect.selectionRect = Rect2();
		selectionRect.queue_redraw();
		
	if update_time:
		Conductor.getSongTime = scroll;
	else:
		Conductor.getSongTime += scroll;
		
	Conductor.getSongTime = clampf(Conductor.getSongTime, 0.0, VocalManager.songLength * 1000.0);
	
	var new_section = clamp(Conductor.get_section(Conductor.getSongTime), 0, SongData.songSections.size() - 1);
	
	if new_section != curSection:
		curSection = new_section;
		load_section();
		update_chart_status();
		
	if inst.playing or voices.playing:
		seek_audio(Conductor.getSongTime / 1000.0);
		
	is_playing = false;
	
	check_song_progress();
	update_hud_position();
	
func seek_audio(song_time):
	if inst.playing:
		inst.seek(song_time);
	else:
		inst.play(song_time);
		
	if voices.playing:
		voices.seek(song_time);
	else:
		voices.play(song_time);
		
	inst.stream_paused = true;
	voices.stream_paused = true;
	
func check_song_progress():
	if floor(Conductor.getSongTime/1000) >= VocalManager.songLength:
		changeSection(0);
		
		Conductor.reset();
		Conductor.changeBpm(SongData.songBpm);
		Conductor.bpm = SongData.songBpm;
		
		inst.play(0.0);
		voices.play(0.0);
		
var notesSelected = {};
func update_selected_notes():
	if selectionRect.selectionRect == Rect2():
		return;
		
	for note in arrayNotes:
		if !is_instance_valid(note):
			continue;
			
		var id = note.name;
		
		if selectionRect.obj_inside_block(note.note):
			if notesSelected.has(id):
				continue;
				
			notesSelected[id] = true;
			selected_notes.append(note);
			note.modulate = Color(0.151, 0.574, 1.0, 1.0);
			
		elif !selectionRect.obj_inside_block(note.note):
			notesSelected.erase(id);
			selected_notes.erase(note);
			note.modulate = Color.WHITE;
			
func update_selected_events():
	var found_event = false;
	
	var eventSelected = {};
	
	for i in range(SongData.songEvents.size()):
		var event = SongData.songEvents[i];
		var key = "%s_%s" % [float(event[0]), int(event[1])];
		eventSelected[key] = i;
		
	for note in arrayEventNotes:
		if !is_instance_valid(note):
			continue;
			
		if selectionRect.obj_inside_block(note.event_note):
			note.modulate = Color(0.151, 0.574, 1.0, 1.0);
			
			var key = "%s_%s" % [float(note.strumTime + Conductor.section_start_time(curSection)), int(note.noteData)];
			
			if eventSelected.has(key):
				event_index = eventSelected[key];
				curselected_event = SongData.songEvents[event_index];
				found_event = true;
				
		elif selectionRect.selectionRect != Rect2():
			note.modulate = Color.WHITE;
			
	if !found_event:
		event_index = -1;
		curselected_event = [];
		
var last_timebar_value = 0.0;
var last_song_seek = 0.0;

var grab_notes = false;

var arrayNotes = [];
var arrayEventNotes = [];
var selected_notes = [];

var resizing_note_sustain = false;
var resized_note = null;
var resized_note_pos = 0.0;

func _process(delta):
	var editing_text = (%song_name.has_focus() or %song_difficulty.has_focus() or %"value 1".has_focus() or %"value 2".has_focus());
	var dialogs_open = $FileDialog.visible or $FileDialogEvents.visible;
	
	update_audio_volume();
	
	scroll_position = lerpf(scroll_position, new_scroll_position, 1.0 - exp(-18.0 * delta));
	
	var scroll_delta = scroll_position - last_scroll_position;
	if absf(scroll_delta) > 0.01:
		update_song(scroll_delta, false);
		
		inst.volume_db = -80.0;
		voices.volume_db = -80.0;
	else:
		inst.volume_db = -80.0 if %mute_inst.button_pressed else 0.0;
		voices.volume_db = -80.0 if %mute_vocals.button_pressed else 0.0;
		
	last_scroll_position = scroll_position;
	
	selection.visible = grid.mouse_inside_grid();
	
	selectionRect.can_use = !grab_notes && !is_playing && !editing_text && !dialogs_open;
	
	if !is_mouse_inside_ui() && !dialogs_open:
		if selectionRect.selectionRect != Rect2():
			update_selected_notes();
			update_selected_events();
			
		var strumTime = number_to_time(selection.position.y-20) + Conductor.section_start_time(curSection);
		var note_pos = floor(grid.get_local_mouse_position().x / grid_size);
		
		if note_pos >= 0 && note_pos <= 8:
			if Input.is_action_just_pressed("mouse_click") && grid.mouse_inside_grid() && !grab_notes:
				if note_pos < 8:
					var found = false;
					for i in SongData.get_note_array(int(note_pos)):
						if is_equal_approx(i[0], strumTime) && int(i[1]) == int(note_pos) % 4:
							delete_note(note_pos, i);
							found = true;
							break;
							
					if !found:
						add_note(selection.position.y - 20, note_pos, 0, note_types[note_type_button.selected]);
				else:
					var found = false;
					for i in SongData.songEvents:
						if is_equal_approx(i[0], strumTime) && int(i[1]) == int(note_pos):
							delete_event_note(i);
							found = true;
							break;
							
					if !found:
						add_event_note(selection.position.y - 20, note_pos);
						
	%add_event.disabled = curselected_event.is_empty();
	%remove_event.disabled = curselected_event.is_empty();
	notesEvents.disabled = curselected_event.is_empty();
	
	if Input.is_action_just_pressed("copy") && !selected_notes.is_empty():
		copy_section(selected_notes);
		
	if Input.is_action_just_pressed("paste") && !copyNotes.is_empty():
		paste_section();
		
	if is_playing:
		Conductor.getSongTime += (delta*1000);
		
		if abs(inst.get_playback_position() - Conductor.getSongTime / 1000) > 0.03 && Time.get_ticks_msec() - last_song_seek > 500:
			inst.seek(Conductor.getSongTime / 1000);
			voices.seek(Conductor.getSongTime / 1000);
			last_song_seek = Time.get_ticks_msec();
			
		update_metronome();
		
		var new_section = Conductor.get_section(Conductor.getSongTime);
		
		if new_section != curSection:
			curSection = clampi(new_section, 0, SongData.songSections.size() - 1);
			
			load_section()
			update_chart_status();
			
		check_song_progress();
		update_hud_position();
	else:
		if !dialogs_open && !editing_text:
			if Input.is_action_just_pressed("input_D"):
				changeSection(1);
				Conductor.getSongTime = Conductor.section_start_time(curSection);
				update_hud_position();
				
			if Input.is_action_just_pressed("input_A"):
				changeSection(-1);
				Conductor.getSongTime = Conductor.section_start_time(curSection);
				update_hud_position();
				
	if !editing_text && !dialogs_open:
		if Input.is_action_pressed("input_S"):
			update_song(1*110);
			
		if Input.is_action_pressed("input_W"):
			update_song(-1*110);
			
	update_chart_info();
	
	if grid.mouse_inside_grid() && !is_mouse_inside_ui():
		var snapped_y = grid.get_local_mouse_position().y;
		
		if snap != 0:
			var snap_size = (grid_size * 4.0) / float(snap);
			snapped_y = floor(grid.get_local_mouse_position().y / snap_size) * snap_size;
			
		selection.global_position.x = grid.global_position.x + floor(grid.get_local_mouse_position().x / grid_size) * grid_size + 20;
		selection.global_position.y = grid.global_position.y + snapped_y + 20;
		
		if selectionRect.selectionRect == Rect2():
			Global.update_cursor("cell");
	else:
		Global.update_cursor(("pointer" if is_mouse_inside_ui() else "default") if selectionRect.selectionRect == Rect2() else "crosshair");
		
	if !is_playing:
		if !is_equal_approx(timeBar.value, last_timebar_value):
			curSection = min(Conductor.get_section(Conductor.getSongTime), SongData.songSections.size() - 1);
			curSection = clamp(curSection, 0, SongData.songSections.size() - 1);
			
			update_song(timeBar.value, true);
			load_section();
			
		last_timebar_value = timeBar.value;
		
	if !is_equal_approx(timeBar.value, Conductor.getSongTime):
		timeBar.value = Conductor.getSongTime;
		
	if is_playing:
		for note in arrayNotes:
			if !is_instance_valid(note):
				continue
				
			var force_play = false;
			
			if note.sustainLength > 0.0:
				force_play = (Conductor.getSongTime - sectionStartTime - note.strumTime) >= 0.0 && (Conductor.getSongTime - sectionStartTime - note.strumTime) < note.sustainLength;
			else:
				force_play = abs(Conductor.getSongTime - sectionStartTime - note.strumTime) <= 10.0;
				
			if force_play:
				var character = chartBf if note.chart_player else chartEnemy;
				character._playAnim(singAnims[note.noteData % 4]);
				
			var is_hit = (Conductor.getSongTime - sectionStartTime - note.strumTime) >= 0.0;
			
			if note.gotHit != is_hit:
				note.gotHit = is_hit;
				note.modulate.a = 0.5 if is_hit else 1.0;
				
			if abs(Conductor.getSongTime - sectionStartTime - note.strumTime) <= 10.0:
				if note.chart_player:
					if %player_sound_hit.button_pressed:
						Sound.playAudio("hitNotePlayer", false, Node.PROCESS_MODE_ALWAYS);
						
				elif %opponent_sound_hit.button_pressed:
					Sound.playAudio("hitNoteOpponent", false, Node.PROCESS_MODE_ALWAYS);
					
	if !curselected_note.is_empty():
		if !resizing_note_sustain:
			for note in arrayNotes:
				if !is_instance_valid(note):
					continue;
					
				if Input.is_action_just_pressed("mouse_right_click"):
					if mouse_inside_sustain(note) or mouse_inside(note.note):
						resizing_note_sustain = true;
						resized_note = note;
						resized_note.ogSustain = note.sustainLength;
						resized_note_pos = get_viewport().get_mouse_position().y;
		else:
			if !is_instance_valid(resized_note):
				resizing_note_sustain = false;
			else:
				if Input.is_action_pressed("mouse_right_click"):
					var mouse_y = get_viewport().get_mouse_position().y;
					
					var difference = mouse_y - resized_note_pos;
					difference = roundf(difference / grid_size) * grid_size;
					
					var new_sustain = maxf(resized_note.ogSustain + difference * chartStepCrochet / grid_size, 0.0);
					change_selected_sustain(new_sustain);
					
				if Input.is_action_just_released("mouse_right_click"):
					resizing_note_sustain = false;
					resized_note = null;
					
func update_metronome():
	if !%metronome.button_pressed:
		return;
		
	if SongData.songSections.is_empty():
		return;
		
	var section = clampi(Conductor.get_section(Conductor.getSongTime), 0, SongData.songSections.size() - 1);
	
	var crochet = 60000.0 / Conductor.get_section_bpm(section);
	var beat = floori((Conductor.getSongTime - Conductor.section_start_time(section)) / crochet);
	
	var beat_time = Conductor.section_start_time(section) + beat * crochet;
	
	if beat_time > last_metronome_beat:
		last_metronome_beat = beat_time;
		
		if beat % 4 == 0:
			metronome1.play();
		else:
			metronome2.play();
			
func update_chart_info():
	var currentPosition = maxf(Conductor.getSongTime / 1000.00, 0.0);
	
	var curMinutes = str(int(currentPosition) / 60).pad_zeros(1);
	var curSeconds = str(int(currentPosition) % 60).pad_zeros(2);
	var maxMinutes = str(int(VocalManager.songLength) / 60).pad_zeros(1);
	var maxSeconds = str(int(VocalManager.songLength) % 60).pad_zeros(2);
	
	var chartCurStep = (curSection * 16) + floor(number_to_time(time_to_number(Conductor.getSongTime - Conductor.section_start_time(curSection))) / chartStepCrochet);
	var chartCurBeat = floor(chartCurStep / 4);
	
	chart_info.text = "Section: %s      Step: %s      Beat: %s                                                                 %s        BPM: %s"%[curSection, int(chartCurStep), int(chartCurBeat), str(curMinutes, ":", curSeconds, " / ", maxMinutes, ":", maxSeconds), Conductor.get_section_bpm(curSection)];
	
func changeSection(sec):
	if SongData.songSections.is_empty():
		return;
		
	curSection = 0 if sec == 0 else curSection + sec;
	
	if (curSection + 1 >= SongData.songSections.size() && floor(Conductor.getSongTime/1000.0) < VocalManager.songLength):
		add_null_section();
		
	curSection = wrapi(curSection, 0, SongData.songSections.size());
	
	load_section();
	update_chart_status();
	
@onready var option_buttons = [
	player1Options,
	player2Options,
	gfOptions,
	stageOptions,
	notesEvents,
	note_type_button,
	events_button
];

@onready var editor_windows = [
	$chart_UI/chart_objs/chartTab/helpWindow,
	$chart_UI/chart_objs/chartTab/soundWindow,
	$chart_UI/chart_objs/chartTab/chartWindow,
	$chart_UI/chart_objs/chartTab/sectionWindow,
	$chart_UI/chart_objs/chartTab/notesWindow,
	$chart_UI/chart_objs/chartTab/eventsWindow,
	$chart_UI/chart_objs/chartTab/opponentPreviewWindow,
	$chart_UI/chart_objs/chartTab/playerPreviewWindow
];

func is_mouse_inside_ui() -> bool:
	var hovered = get_viewport().gui_get_hovered_control();
	
	if hovered is TabBar or hovered is SpinBox or hovered is CheckBox or hovered is Button or hovered is OptionButton or hovered is TextureProgressBar or hovered is Label or hovered is BarSlider:
		return true;
		
	if hovered == $chart_UI/chart_objs/topBar or hovered == $chart_UI/chart_objs/bottomBar:
		return true;
		
	for option in option_buttons:
		if option.get_popup().visible:
			return true;
			
	for window in editor_windows:
		if window.mouse_inside:
			return true;
			
	return false;
	
func play_song():
	is_playing = !is_playing;
	inst.stream_paused = !is_playing;
	voices.stream_paused = !is_playing;
	
	selectionRect.selectionRect = Rect2();
	selectionRect.queue_redraw();
	
var loadSec = {};
var sectionStartTime = 0.0;
var sectionLoaded = false;

func load_section():
	if SongData.songSections.is_empty():
		return;
		
	curSection = clampi(curSection, 0, SongData.songSections.size() - 1);
	
	chartBpm = Conductor.get_section_bpm(curSection);
	chartCrochet = (60.0 / chartBpm) * 1000.0;
	chartStepCrochet = chartCrochet / 4.0;
	
	var newStartTime = Conductor.section_start_time(curSection);
	
	if sectionLoaded:
		reload_section(sectionStartTime, newStartTime);
		
	sectionStartTime = newStartTime;
	
	if SongData.songSections[curSection]["gfSection"]:
		if SongData.songSections[curSection]["mustHitSection"]:
			iconP1.reload_icon("gf", "idle");
		else:
			iconP2.reload_icon("gf", "idle");
			
	change_icons(0);
	
	var start_sec = max(curSection - 2, 0);
	var end_sec = min(curSection + 2, SongData.songSections.size() - 1);
	
	for sec in loadSec.keys().duplicate():
		if sec < start_sec or sec > end_sec:
			unload_section(sec);
			
	for sec in range(start_sec, end_sec + 1):
		if !loadSec.has(sec):
			load_new_section(sec);
			
	sectionLoaded = true;
	
func refresh_section():
	var sections = loadSec.keys();
	
	for sec in sections:
		unload_section(sec);
		load_new_section(sec);
		
func reload_section(end, start):
	var timeDiference = end - start;
	
	for i in loadSec.keys():
		var section_data = loadSec[i];
		
		for note in section_data["notes"]:
			if !is_instance_valid(note):
				continue;
				
			note.strumTime += timeDiference;
			note.position.y = grid_size + floor(time_to_number(note.strumTime)) - 20;
			
			spawn_sustain(note);
			
		for note in section_data["event"]:
			if !is_instance_valid(note):
				continue;
				
			note.strumTime += timeDiference;
			note.position.y = grid_size + floor(time_to_number(note.strumTime)) - 20;
			
func load_new_section(sec):
	if SongData.songSections.is_empty():
		return;
		
	if sec < 0 or sec >= SongData.songSections.size():
		return
		
	if loadSec.has(sec):
		return;
		
	var section_data = {
		"notes": [],
		"event": []
	};
	
	loadSec[sec] = section_data;
	
	var section_start = Conductor.section_start_time(curSection);
	
	for note_data in SongData.player_section_notes[sec]:
		var strumTime = note_data[0] - section_start;
		var lane = int(note_data[1]);
		
		if lane < 4:
			lane += 4;
			
		var new_note = spawn_note(strumTime, lane, note_data[2], floor(time_to_number(strumTime)), note_data[3]);
		section_data["notes"].append(new_note);
		
	for note_data in SongData.opponent_section_notes[sec]:
		var strumTime = note_data[0] - section_start;
		var lane = int(note_data[1]);
		
		if lane > 3:
			lane -= 4;
			
		var new_note = spawn_note(strumTime, lane, note_data[2], floor(time_to_number(strumTime)), note_data[3]);
		section_data["notes"].append(new_note);
		
	for event_data in SongData.section_events[sec]:
		var strumTime = event_data[0] - section_start;
		var new_event = spawn_event_note(strumTime, event_data[1], floor(time_to_number(strumTime)));
		
		section_data["event"].append(new_event);
		
func unload_section(sec):
	if !loadSec.has(sec):
		return
		
	var notes_to_remove = loadSec[sec]["notes"];
	var events_to_remove = loadSec[sec]["event"];
	
	var removedNotes = {};
	
	for note in notes_to_remove:
		if is_instance_valid(note):
			removedNotes[note] = true;
			note.queue_free();
			
	for event in events_to_remove:
		if is_instance_valid(event):
			removedNotes[event] = true;
			event.queue_free();
			
	arrayNotes = arrayNotes.filter(func(note): return !removedNotes.has(note));
	arrayEventNotes = arrayEventNotes.filter(func(event): return !removedNotes.has(event));
	
	loadSec.erase(sec);
	
func spawn_note(strumtime = 0.0, noteData = 0, sustain = 0.0, cool_y = null, note_type = ""):
	return create_note(false, strumtime, noteData, sustain, cool_y, note_type);
	
func spawn_event_note(strumtime = 0.0, noteData = 0, cool_y = null):
	return create_note(true, strumtime, noteData, 0.0, cool_y, "");
	
func create_note(event_note = false, strumtime = 0.0, noteData = 0, sustain = 0.0, cool_y = null, note_type = ""):
	var new_note:Node;
	
	if event_note:
		new_note = EventNote.new();
	else:
		new_note = Note.new();
		
	new_note.strumTime = strumtime;
	new_note.noteData = noteData;
	new_note.sustainLength = sustain;
	new_note.isChartNote = true;
	new_note.type = note_type;
	new_note.chart_player = noteData > 3 && noteData < 8;
	
	var y_position = selection.position.y;
	
	if cool_y != null:
		y_position = grid_size + float(cool_y) - 20.0;
		
	new_note.position = Vector2(floori(noteData * grid_size) + 380, y_position);
	
	notes.add_child(new_note);
	
	if event_note:
		arrayEventNotes.append(new_note);
	else:
		arrayNotes.append(new_note);
		
	spawn_sustain(new_note);
	return new_note;
	
func spawn_sustain(note:Note):
	if !is_instance_valid(note.noteLine):
		return;
		
	note.noteLine.length = note.sustainLength;
	var line = note.noteLine.sustainLine;
	
	if !is_instance_valid(line):
		return;
		
	line.texture = note.noteLine.get_texture(note.noteLine.lineTex);
	line.texture_mode = Line2D.LINE_TEXTURE_TILE;
	
	if line.get_point_count() < 2:
		line.clear_points();
		line.add_point(Vector2.ZERO);
		line.add_point(Vector2.ZERO);
		
	line.set_point_position(0, Vector2.ZERO);
	line.set_point_position(1, Vector2(0.0, maxf(0.0, note.sustainLength - note.noteLine.note_end_height)));
	
func add_event_note(strumtime, noteData):
	save_history();
	
	var note_strumtime = number_to_time(strumtime) + Conductor.section_start_time(curSection);
	var note_data = noteData;
	
	var new_note = [note_strumtime, note_data];
	
	SongData.songEvents.append(new_note);
	curselected_event = new_note;
	SongData.reload_section();
	refresh_section();
	
func add_note(strumtime, noteData, _sustain, type):
	save_history();
	
	var note_strumtime = number_to_time(strumtime) + Conductor.section_start_time(curSection);
	var note_data = noteData;
	var note_sustain = 0;
	var note_type = type;
	
	var new_note = [note_strumtime, int(note_data)%4, note_sustain, note_type, null, null]; 
	if note_types[currentNoteSelected.selected] == "Echo Note":
		new_note[4] = %noteVal1.value;
		new_note[5] = %noteVal2.value;
		
	SongData.get_note_array(noteData).append(new_note);
	if duet_notes:
		var duet = new_note.duplicate(true);
		duet[1] = int(duet[1] + 4) % 8;
		SongData.get_note_array(duet[1]).append(duet);
		
	curselected_note = new_note;
	%note_sustain_lenght.value = curselected_note[2];
	
	SongData.reload_section();
	refresh_section();
	
func delete_note(noteData, note):
	save_history();
	
	if note == curselected_note:
		curselected_note = [];
		
	SongData.get_note_array(noteData).erase(note);
	
	SongData.reload_section();
	refresh_section();
	
func delete_event_note(note):
	save_history();
	
	if note == curselected_event:
		curselected_event = [];
		
	SongData.songEvents.erase(note);
	
	SongData.reload_section();
	refresh_section();
	
func loadJson(song, difficulty = "", new_chart = null):
	%song_name.text = song;
	%song_difficulty.text = difficulty;
	
	for sec in loadSec.keys().duplicate():
		unload_section(sec);
		
	sectionLoaded = false;
	sectionStartTime = 0.0;
	curSection = 0;
	
	var difficultyPath = ("res://assets/songs/%s/chart/%s.json"%[song, song]) if difficulty == "" or difficulty == "normal" else ("res://assets/songs/%s/chart/%s-%s.json"%[song, song, difficulty]);
	if !FileAccess.file_exists(difficultyPath):
		return
		
	var data = null;
	
	if new_chart != null:
		data = new_chart;
	else:
		var jsonFile = FileAccess.open(difficultyPath, FileAccess.READ);
		var jsonData = JSON.new();
		var error = jsonData.parse(jsonFile.get_as_text());
		jsonFile.close();
		
		if error != OK:
			return;
			
		data = jsonData.data;
		
	var eventsPath = difficultyPath.replace(".json", "-events.json");
	
	var loader = ChartLoader.new();
	loader.load_chart(data, song, eventsPath);
	
	Conductor.changeBpm(SongData.songBpm);
	Conductor.reset();
	
	chartBpm = SongData.songBpm;
	chartCrochet = (60.0 / chartBpm) * 1000.0;
	chartStepCrochet = chartCrochet / 4.0;
	
	%Bpm.value = SongData.songBpm;
	%is_pixel_stage.button_pressed = SongData.isPixelStage;
	%song_speed.value = SongData.songSpeed;
	
	SongData.reload_section();
	
	if SongData.stage.contains(" "):
		SongData.stage = SongData.stage.replace(" ", "_");
		
	var character_option_selected = {
		player1Options: SongData.player1,
		player2Options: SongData.player2,
		gfOptions: SongData.gfPlayer,
		stageOptions: SongData.stage
	};
	
	for opt in character_option_selected.keys():
		select_option(opt, character_option_selected[opt]);
		
	change_icons(0);
	
func select_option(curCharacterOption, curCharacter):
	if curCharacter.contains("dead") or curCharacter.contains("DEAD") or curCharacter.contains("Dead"):
		curCharacter = "none";
		
	for i in curCharacterOption.get_item_count():
		if curCharacterOption.get_item_text(i) == curCharacter:
			curCharacterOption.select(i);
			
		if curCharacter == null or curCharacter == "":
			curCharacterOption.select(characterList.size()-1);
			
func save_json(json):
	load_chart_stuff();
	for i in SongData.songEvents.size():
		if SongData.songEvents[i] == [] or SongData.songEvents[i] == null:
			SongData.songEvents = [];
			
	var chartPath = json.replace(".json", "");
	var file = FileAccess.open(chartPath + ".json", FileAccess.WRITE);
	file.store_string(JSON.stringify({
		"strums": [{
			"player": SongData.playerNotes,
			"opponent": SongData.opponentNotes
		}],
		"sections": SongData.songSections,
		"events": SongData.songEvents,
		"meta": {
			"song": SongData.song,
			"stage": SongData.stage,
			"player1": SongData.player1,
			"player2": SongData.player2,
			"gfVersion": SongData.gfPlayer,
			"needsVoices": SongData.needVoice,
			"speed": SongData.songSpeed,
			"bpm": SongData.songBpm,
			"isPixelStage": SongData.isPixelStage
		}
	}, "\t"));
	file.close();
	
func _on_file_dialog_events_file_selected(path):
	if !SongData.songEvents.is_empty():
		var file = FileAccess.open(path, FileAccess.WRITE);
		file.store_string(JSON.stringify({
			"song": {
				"events": SongData.songEvents
			}
		}, "\t"));
		file.close();
		
func load_chart_stuff():
	load_selected_option(player1Options, characterList, "player1");
	load_selected_option(player2Options, characterList, "player2");
	load_selected_option(gfOptions, characterList, "gfVersion");
	load_selected_option(stageOptions, stageList, "stage");
	
	SongData.needVoice = %have_voice_track.button_pressed;
	SongData.isPixelStage = %is_pixel_stage.button_pressed;
	SongData.songSpeed = %song_speed.value;
	SongData.songBpm = %Bpm.value;
	
func update_chart_status():
	%must_hit.button_pressed = SongData.songSections[curSection]["mustHitSection"];
	%gf_section.button_pressed = SongData.songSections[curSection]["gfSection"];
	%alt_section.button_pressed = SongData.songSections[curSection]["altAnim"];
	%bpm_change.button_pressed = SongData.songSections[curSection]["changeBPM"];
	if SongData.songSections[curSection]["changeBPM"]:
		%new_bpm.value = SongData.songSections[curSection]["bpm"];
		
func load_selected_option(opt, list, variable):
	match variable:
		"player1":
			SongData.player1 = list[opt.selected].substr(0, list[opt.selected].length() - 5);
		"player2":
			SongData.player2 = list[opt.selected].substr(0, list[opt.selected].length() - 5);
		"gfVersion":
			SongData.gfPlayer = list[opt.selected].substr(0, list[opt.selected].length() - 5);
		"stage":
			SongData.stage = list[opt.selected];
			
var copyNotes = [];
var copySection = 0;
func copy_section(cool_array):
	copyNotes = [];
	copySection = curSection;
	for i in cool_array:
		if i == null:
			continue;
			
		copyNotes.append([i.strumTime, i.noteData, i.sustainLength, "", null, null]);
		
func paste_section():
	if copyNotes == []:
		return;
		
	var side = grid.get_side();
	for i in copyNotes:
		var note = i.duplicate();
		note[0] += Conductor.section_start_time(curSection);
		
		var ogLane = int(note[1]);
		var lane = (ogLane % 4) + side * 4;
		
		note[1] = ogLane % 4;
		
		var noteArray = SongData.get_note_array(lane);
		if noteArray.has(note):
			continue;
			
		noteArray.append(note);
		
	SongData.reload_section();
	refresh_section();
	
func set_audio(song_name, diff = ""):
	VocalManager.load_audio(song_name.to_lower(), diff.to_lower(), inst, voices);
	
	inst.play(0.0);
	voices.play(0.0);
	
	inst.stream_paused = true;
	voices.stream_paused = true;
	
	timeBar.newMinVal = 0;
	timeBar.newMaxVal = VocalManager.songLength * 1000;
	
func _on_must_hit_pressed():
	SongData.songSections[curSection]["mustHitSection"] = %must_hit.button_pressed;
	load_section();
	
func _on_gf_section_pressed():
	SongData.songSections[curSection]["gfSection"] = %gf_section.button_pressed;
	load_section();
	
func _on_alt_section_pressed():
	SongData.songSections[curSection]["altAnim"] = %alt_section.button_pressed;
	load_section();
	
func _on_bpm_change_pressed():
	SongData.songSections[curSection]["changeBPM"] = %bpm_change.button_pressed;
	%new_bpm.editable = %bpm_change.button_pressed;
	load_section();
	
func _on_section_step_value_changed(value):
	SongData.songSections[curSection]["lengthInSteps"] = value;
	load_section();
	
func _on_new_bpm_value_changed(value):
	SongData.songSections[curSection]["bpm"] = value;
	load_section();
	
func _on_clear_section_pressed() -> void:
	SongData.clear_section(curSection);
	refresh_section();
	
func _on_add_section_pressed() -> void:
	add_null_section();
	
func _on_play_pressed() -> void:
	play_song();
	
func _on_previous_section_pressed() -> void:
	changeSection(-1);
	Conductor.getSongTime = Conductor.section_start_time(curSection);
	
	update_hud_position();
	
func _on_next_section_pressed() -> void:
	changeSection(1);
	Conductor.getSongTime = Conductor.section_start_time(curSection);
	
	update_hud_position();
	
func _on_last_section_pressed() -> void:
	curSection = SongData.songSections.size() - 1;
	Conductor.getSongTime = Conductor.section_start_time(curSection);
	
	load_section();
	update_chart_status();
	update_hud_position();
	
func _on_first_section_pressed() -> void:
	changeSection(0);
	Conductor.getSongTime = Conductor.section_start_time(curSection);
	
	update_hud_position();
	
func _on_note_sustain_lenght_value_changed(value: float) -> void:
	if curselected_note.is_empty():
		return;
		
	curselected_note[2] = value;
	
	for note in arrayNotes:
		if !is_instance_valid(note):
			continue;
			
		if int(note.noteData) % 4 == int(curselected_note[1]):
			if is_equal_approx(note.strumTime + Conductor.section_start_time(curSection), float(curselected_note[0])):
				note.sustainLength = value;
				spawn_sustain(note);
				return;
				
func _on_remove_event_pressed() -> void:
	var selected_id = notesEvents.get_selected();
	
	if selected_id < 0:
		return;
		
	var metadata = notesEvents.get_item_metadata(selected_id);
	
	if metadata == null:
		return;
		
	var index = int(metadata);
	
	if index < 0 or index >= SongData.songEvents.size():
		return;
		
	SongData.songEvents.remove_at(index);
	
	event_index = -1;
	
	refresh_events_list();
	
	if notesEvents.item_count > 0:
		notesEvents.select(0);
		eventsChange(0);
	else:
		%"value 1".text = "";
		%"value 2".text = "";
		
func _on_add_event_pressed() -> void:
	if curselected_event.size() < 2:
		return;
		
	if events_button.selected < 0:
		return;
		
	var new_event = [float(curselected_event[0]), int(curselected_event[1]), event_text_array[events_button.selected], %"value 1".text, %"value 2".text];
	
	SongData.songEvents.append(new_event);
	
	refresh_events_list(SongData.songEvents.size() - 1);
	
	if notesEvents.get_selected() >= 0:
		eventsChange(notesEvents.get_selected());
		
var event_index = -1;

func eventsChange(index) -> void:
	if index < 0 or index >= notesEvents.item_count:
		event_index = -1;
		return;
		
	var metadata = notesEvents.get_item_metadata(index);
	
	if metadata == null:
		event_index = -1;
		return;
		
	var id = int(metadata);
	
	if id < 0 or id >= SongData.songEvents.size():
		event_index = -1;
		return;
		
	event_index = id;
	var event = SongData.songEvents[event_index];
	
	if event.size() < 3:
		return;
		
	var type_index = event_text_array.find(event[2]);
	if type_index >= 0:
		events_button.select(type_index);
		
	%"value 1".text = str(event[3]) if event.size() > 3 else "";
	%"value 2".text = str(event[4]) if event.size() > 4 else "";
	
func select_event(index):
	if index < 0 or index >= SongData.songEvents.size():
		event_index = -1;
		return;
		
	event_index = index;
	
func refresh_events_list(select_index = -1):
	notesEvents.clear();
	event_index = -1;
	
	if curselected_event.size() < 2:
		%"value 1".text = "";
		%"value 2".text = "";
		return;
		
	var selected_item = -1;
	
	for i in range(SongData.songEvents.size()):
		var event = SongData.songEvents[i];
		
		if event.size() < 3:
			continue;
			
		if is_equal_approx(float(event[0]), float(curselected_event[0])) && int(event[1]) == int(curselected_event[1]):
			notesEvents.add_item(str(event[2]));
			
			var item_index = notesEvents.item_count - 1;
			notesEvents.set_item_metadata(item_index, i);
			
			if i == select_index:
				selected_item = item_index;
				
	if selected_item >= 0:
		notesEvents.select(selected_item);
		
	notesEvents.fit_to_longest_item = false;
	
	if selected_item >= 0:
		notesEvents.select(selected_item);
		eventsChange(selected_item);
		
	elif notesEvents.item_count > 0:
		notesEvents.select(0);
		eventsChange(0);
		
	else:
		%"value 1".text = "";
		%"value 2".text = "";
		
func _on_value_1_text_changed(new_text):
	if event_index < 0 or event_index >= SongData.songEvents.size():
		return;
		
	SongData.songEvents[event_index][3] = new_text;
	
func _on_value_2_text_changed(new_text):
	if event_index < 0 or event_index >= SongData.songEvents.size():
		return;
		
	SongData.songEvents[event_index][4] = new_text;
	
func add_null_section():
	SongData.songSections.append({
		"altAnim": false,
		"bpm": 0.0,
		"changeBPM": false,
		"gfSection": false,
		"lengthInSteps": 16.0,
		"mustHitSection": !SongData.songSections[curSection-1]["mustHitSection"],
	});
	
var last_mute_inst = false;
var last_mute_vocals = false;

func update_audio_volume():
	if %mute_inst.button_pressed != last_mute_inst:
		inst.volume_db = -80.0 if %mute_inst.button_pressed else 0.0;
		last_mute_inst = %mute_inst.button_pressed;
		
	if %mute_vocals.button_pressed != last_mute_vocals:
		voices.volume_db = -80.0 if %mute_vocals.button_pressed else 0.0;
		last_mute_vocals = %mute_vocals.button_pressed;
		
func update_hud_position():
	var song_y = time_to_number(Conductor.getSongTime - Conductor.section_start_time(curSection));
	for i in [song_line, chart_cam, chart_bg]:
		i.position.y = song_y;
		
	iconP1.position.y = song_y - 50.0;
	iconP2.position.y = song_y - 50.0;
	
var undo_array = [];
var redo_array = [];

func save_history():
	var snapshot = {
		"player": SongData.playerNotes.duplicate(true),
		"opponent": SongData.opponentNotes.duplicate(true),
		"events": SongData.songEvents.duplicate(true)
	};
	
	undo_array.append(snapshot);
	
	while undo_array.size() > 30:
		undo_array.pop_front();
		
	redo_array.clear();
	
func restore_history(newHistory):
	SongData.playerNotes = newHistory["player"].duplicate(true);
	SongData.opponentNotes = newHistory["opponent"].duplicate(true);
	SongData.songEvents = newHistory["events"].duplicate(true);
	
	selected_notes.clear();
	notesSelected.clear();
	curselected_note = [];
	
	SongData.reload_section();
	refresh_section();
	
func undo():
	if undo_array.is_empty():
		return;
		
	redo_array.append({
		"player": SongData.playerNotes.duplicate(true),
		"opponent": SongData.opponentNotes.duplicate(true),
		"events": SongData.songEvents.duplicate(true)
	});
	
	var previous_state = undo_array.pop_back();
	restore_history(previous_state);
	
func redo():
	if redo_array.is_empty():
		return;
		
	undo_array.append({
		"player": SongData.playerNotes.duplicate(true),
		"opponent": SongData.opponentNotes.duplicate(true),
		"events": SongData.songEvents.duplicate(true)
	});
	
	while undo_array.size() > 30:
		undo_array.pop_front();
		
	var next_state = redo_array.pop_back();
	restore_history(next_state);
	
func number_to_time(pos_Y = 0.0):
	return remap(pos_Y, grid.position.y, grid.position.y + (16 * grid_size), 0, 16 * chartStepCrochet);
	
func time_to_number(pos = 0):
	return remap(pos, 0, 16 * chartStepCrochet, grid.position.y, grid.position.y + (16 * grid_size));
	
