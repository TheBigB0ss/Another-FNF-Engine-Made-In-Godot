extends Control

@export var mainScene:Node2D;

@onready var fileTab = $file
@onready var helpTab = $help;
@onready var chartTab = $chart;
@onready var previewTab = $preview;

func onFilePress(id):
	match id:
		0:
			Conductor.reset();
			Conductor.changeBpm(SongData.songBpm);
			
			mainScene.loadJson(%song_name.text, %song_difficulty.text);
			mainScene.set_audio();
			
			%Bpm.value = SongData.songBpm;
			%is_pixel_stage.button_pressed = SongData.isPixelStage;
			%song_speed.value = SongData.songSpeed;
			
			mainScene.changeSection(0);
			Conductor.getSongTime = Conductor.section_start_time();
			mainScene.update_hud_position();
			
			mainScene.is_playing = false;
			mainScene.load_section();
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
			%player_sound_hit.button_pressed = !%player_sound_hit.button_pressed;
		4:
			%opponent_sound_hit.button_pressed = !%opponent_sound_hit.button_pressed;
			
	if id != 0:
		var buttons = [
			%mute_inst,
			%mute_vocals,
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
		
	fileTab.get_popup().add_item("open file", 0);
	fileTab.get_popup().add_item("save file", 1);
	fileTab.get_popup().add_item("save events", 2);
	
	helpTab.get_popup().add_item("about", 0);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("mute inst", 1);
	helpTab.get_popup().add_check_item("mute voices", 2);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("play sound when player hits", 3);
	helpTab.get_popup().add_check_item("play sound when opponents hits", 4);
	
	chartTab.get_popup().add_item("metadata", 0);
	chartTab.get_popup().add_item("section", 1);
	chartTab.get_popup().add_item("notes", 2);
	chartTab.get_popup().add_item("events", 3);
	
	#var chart_popup = chartTab.get_popup();
	
	#var snap_menu = PopupMenu.new();
	#snap_menu.name = "SnapMenu";
	
	#snap_menu.add_check_item("1/4", 0);
	#snap_menu.add_check_item("1/8", 1);
	#snap_menu.add_check_item("1/16", 2);
	#snap_menu.add_check_item("1/32", 3);
	
	#chart_popup.add_child(snap_menu);
	#chart_popup.add_submenu_item("Snap", "SnapMenu", 4);
	
	#snap_menu.id_pressed.connect(onSnapPress);
	
	previewTab.get_popup().add_check_item("opponent preview", 0);
	previewTab.get_popup().add_check_item("player preview", 1);
	
	fileTab.get_popup().id_pressed.connect(onFilePress);
	helpTab.get_popup().id_pressed.connect(onHelpPress);
	chartTab.get_popup().id_pressed.connect(onChartPress);
	previewTab.get_popup().id_pressed.connect(onPreviewPress);
	
var old_song_text = "";
var old_diff_text = "";
func _process(_delta: float) -> void:
	var song_text = %song_name.text;
	var diff_text = %song_difficulty.text;
	
	if old_song_text == song_text && old_diff_text == diff_text:
		return;
		
	var display_diff = diff_text if diff_text != "" else "normal";
	
	fileTab.get_popup().set_item_text(0, "open file: %s/%s" % [song_text, display_diff]);
	
	old_song_text = song_text;
	old_diff_text = diff_text;
	
func onSnapPress(id):
	mainScene.snap = [1, 2, 4, 8][id];
	
	var snap_menu = chartTab.get_popup().get_node("SnapMenu");
	
	for i in range(4):
		snap_menu.set_item_checked(i, i == id);
		
