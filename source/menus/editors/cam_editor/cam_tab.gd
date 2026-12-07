extends Control

@export var mainScene: Node2D

@onready var fileTab = $file;
@onready var helpTab = $help;
@onready var zoomTab = $zoom;
@onready var camTab = $camera;
@onready var timelineTab = $timeline;

func onFilePress(id: int) -> void:
	match id:
		1:
			mainScene.save_camera_events();
		2:
			mainScene.load_events();
			
func onHelpPress(id: int) -> void:
	$helpWindow.popup();
	
func onCameraPress(id: int) -> void:
	match id:
		0:
			$cameraWindow.popup();
		1:
			%default_cam.button_pressed = !%default_cam.button_pressed;
			
func onZoomPress(id: int) -> void:
	match id:
		0:
			$zoomWindow.popup();
		1:
			%default_zoom.button_pressed = !%default_zoom.button_pressed;
			
func _ready() -> void:
	var menus = [
		fileTab.get_popup(),
		helpTab.get_popup(),
		zoomTab.get_popup(),
		camTab.get_popup(),
		timelineTab.get_popup()
	];
	
	for i in menus:
		i.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
		i.add_theme_font_size_override("font_size", 16);
		
	var popup = PopupMenu.new();
	popup.name = "SongMenu";
	popup.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
	popup.add_theme_font_size_override("font_size", 16);
	
	var folders = DirAccess.get_directories_at("res://assets/songs/");
	
	folders.sort();
	
	for i in range(folders.size()):
		popup.add_item(folders[i], i);
		
	popup.id_pressed.connect(onSongPress);
	
	fileTab.get_popup().add_child(popup);
	fileTab.get_popup().add_submenu_item("open song", "SongMenu", 0);
	
	fileTab.get_popup().add_item("save camera events", 1);
	fileTab.get_popup().add_item("reload events", 2);
	
	helpTab.get_popup().add_item("help", 0);
	
	camTab.get_popup().add_item("set camera event", 0);
	camTab.get_popup().add_check_item("keep default camera", 1);
	
	zoomTab.get_popup().add_item("set zoom event", 0);
	zoomTab.get_popup().add_check_item("keep zoom camera", 1);
	
	var chart_popup = timelineTab.get_popup();
	
	var snap_menu = PopupMenu.new();
	snap_menu.name = "SnapMenu";
	
	snap_menu.add_check_item("1/4", 0);
	snap_menu.add_check_item("1/8", 1);
	snap_menu.add_check_item("1/16", 2);
	snap_menu.add_check_item("1/32", 3);
	
	chart_popup.add_child(snap_menu);
	chart_popup.add_submenu_item("Snap", "SnapMenu", 4);
	
	snap_menu.id_pressed.connect(onSnapPress);
	
	fileTab.get_popup().id_pressed.connect(onFilePress);
	helpTab.get_popup().id_pressed.connect(onHelpPress);
	camTab.get_popup().id_pressed.connect(onCameraPress);
	zoomTab.get_popup().id_pressed.connect(onZoomPress);
	
func onSnapPress(id):
	mainScene.snap = [1, 2, 4, 8][id];
	
	var snap_menu = timelineTab.get_popup().get_node("SnapMenu");
	
	for i in range(4):
		snap_menu.set_item_checked(i, i == id);
		
func _process(_delta: float) -> void:
	camTab.get_popup().set_item_checked(camTab.get_popup().get_item_index(1), %default_cam.button_pressed);
	zoomTab.get_popup().set_item_checked(zoomTab.get_popup().get_item_index(1), %default_zoom.button_pressed);
	
func onSongPress(id: int) -> void:
	var popup = fileTab.get_popup().get_node("SongMenu");
	var song_name = popup.get_item_text(id);
	
	mainScene.reload_scene(song_name);
	
