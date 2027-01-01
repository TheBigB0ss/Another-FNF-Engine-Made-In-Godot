extends Control

@export var mainScene:Node2D;

@onready var fileTab = $file
@onready var helpTab = $help;
@onready var chartTab = $chart;
@onready var previewTab = $preview;

var current_snap_index = 1;

func onFilePress(id):
	match id:
		1:
			mainScene.cool_file_save.popup_centered();
		2:
			mainScene.cool_events_save.popup_centered();
			
func onHelpPress(id):
	var popup = helpTab.get_popup();
	var index = popup.get_item_index(id);
	
	match id:
		0:
			$helpWindow.popup();
		1:
			%mute_inst.button_pressed = !%mute_inst.button_pressed;
		2:
			%mute_vocals.button_pressed = !%mute_vocals.button_pressed;
		3:
			%metronome.button_pressed = !%metronome.button_pressed;
		4:
			%player_sound_hit.button_pressed = !%player_sound_hit.button_pressed;
		5:
			%opponent_sound_hit.button_pressed = !%opponent_sound_hit.button_pressed;
		6:
			mainScene.undo();
		7:
			mainScene.redo();
			
	if id > 0 && id <= 5:
		var buttons = [
			%mute_inst,
			%mute_vocals,
			%metronome,
			%player_sound_hit,
			%opponent_sound_hit
		];
		popup.set_item_checked(index, buttons[id - 1].button_pressed);
		
func onChartPress(id):
	match id:
		0: $chartWindow.popup();
		1: $sectionWindow.popup();
		2: $notesWindow.popup();
		3: 
			if mainScene.events_button.item_count > 0:
				mainScene.eventsChange(0);
				
			$eventsWindow.popup();
			
func onPreviewPress(id):
	var popup = previewTab.get_popup();
	var index = popup.get_item_index(id);
	
	match id:
		0:
			$opponentPreviewWindow.visible = !$opponentPreviewWindow.visible;
		1:
			$playerPreviewWindow.visible = !$playerPreviewWindow.visible;
			
	popup.set_item_checked(index, [$opponentPreviewWindow, $playerPreviewWindow][id].visible);
	
func _ready():
	var menus = [
		fileTab.get_popup(),
		helpTab.get_popup(),
		chartTab.get_popup(),
		previewTab.get_popup()
	];
	
	for i in menus:
		i.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
		i.add_theme_font_size_override("font_size", 16);
		
	var songs_menu = PopupMenu.new();
	songs_menu.name = "SongsMenu";
	songs_menu.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
	songs_menu.add_theme_font_size_override("font_size", 16);
	
	fileTab.get_popup().add_child(songs_menu);
	
	var songs = get_song_charts();
	
	for i in songs:
		var difficulties_menu = PopupMenu.new();
		difficulties_menu.name = i + "Difficulties";
		difficulties_menu.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
		difficulties_menu.add_theme_font_size_override("font_size", 16);
		
		songs_menu.add_child(difficulties_menu);
		
		for difficulty in songs[i]:
			difficulties_menu.add_item(difficulty.capitalize() if difficulty != "" else "Normal");
			
		difficulties_menu.id_pressed.connect(func(id): open_song(i, songs[i][id]));
		songs_menu.add_submenu_item(i.capitalize(), difficulties_menu.name);
		
	fileTab.get_popup().add_submenu_item("Open Song", songs_menu.name, 0)
	
	fileTab.get_popup().add_item("save file", 1);
	fileTab.get_popup().add_item("save events", 2);
	
	helpTab.get_popup().add_item("about", 0);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("mute inst", 1);
	helpTab.get_popup().add_check_item("mute voices", 2);
	helpTab.get_popup().add_check_item("enable metronome", 3);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("play sound when player hits", 4);
	helpTab.get_popup().add_check_item("play sound when opponents hits", 5);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_item("Undo                         Ctrl + Z", 6);
	helpTab.get_popup().add_item("Redo                         Ctrl + Y", 7);
	
	chartTab.get_popup().add_item("metadata", 0);
	chartTab.get_popup().add_item("section", 1);
	chartTab.get_popup().add_item("notes", 2);
	chartTab.get_popup().add_item("events", 3);
	
	var chart_popup = chartTab.get_popup();
	
	var snap_menu = PopupMenu.new();
	snap_menu.name = "SnapMenu";
	snap_menu.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
	snap_menu.add_theme_font_size_override("font_size", 16);
	
	var snap_options = [
		"NONE",
		"4th",
		"8th",
		"12th",
		"16th",
		"20th",
		"24th",
		"32nd",
		"48th",
		"64th",
		"96th",
		"192nd"
	];
	
	for i in range(snap_options.size()):
		snap_menu.add_radio_check_item(snap_options[i], i);
		
	chart_popup.add_child(snap_menu);
	chart_popup.add_submenu_item("Snap", "SnapMenu", 4);
	
	snap_menu.set_item_checked(current_snap_index, true);
	mainScene.snap = snap_values[current_snap_index];
	
	snap_menu.id_pressed.connect(onSnapPress);
	
	previewTab.get_popup().add_check_item("opponent preview", 0);
	previewTab.get_popup().add_check_item("player preview", 1);
	
	fileTab.get_popup().id_pressed.connect(onFilePress);
	helpTab.get_popup().id_pressed.connect(onHelpPress);
	chartTab.get_popup().id_pressed.connect(onChartPress);
	previewTab.get_popup().id_pressed.connect(onPreviewPress);
	
var snap_values = [0, 4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192];

func onSnapPress(id):
	current_snap_index = id;
	mainScene.snap = snap_values[id];
	
	var snap_menu = chartTab.get_popup().get_node("SnapMenu");
	
	for i in range(snap_values.size()):
		snap_menu.set_item_checked(i, i == id);
		
func get_song_charts():
	var songs = {};
	var dir = DirAccess.open("res://assets/songs/");
	
	if dir == null:
		return songs;
		
	for song in dir.get_directories():
		var chart_path = "res://assets/songs/%s/chart/"%[song];
		var chart_dir = DirAccess.open(chart_path);
		
		if chart_dir == null:
			continue;
			
		var difficulties = [];
		
		for file in chart_dir.get_files():
			if !file.ends_with(".json"):
				continue;
				
			if file.ends_with("-events.json"):
				continue;
				
			var chart_name = file.trim_suffix(".json");
			
			if chart_name == song:
				difficulties.append("");
				
			elif chart_name.begins_with(song + "-"):
				difficulties.append(chart_name.trim_prefix(song + "-"));
				
		if !difficulties.is_empty():
			songs[song] = difficulties;
			
	return songs;
	
func open_song(song, difficulty = ""):
	var path = "res://assets/songs/%s/chart/%s"%[song, song];
	
	if difficulty != "" && difficulty.to_lower() != "normal":
		path += "-" + difficulty.to_lower();
		
	path += ".json";
	
	if !FileAccess.file_exists(path):
		return;
		
	Conductor.getSongTime = Conductor.section_start_time(0);
	
	mainScene.is_playing = false;
	
	mainScene.loadJson(song, difficulty);
	mainScene.set_audio(song, difficulty);
	
	mainScene.changeSection(0);
	
	mainScene.update_hud_position();
	mainScene.grid.queue_redraw();
	
