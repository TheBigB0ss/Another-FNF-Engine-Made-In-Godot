extends Control

@export var mainScene: Node2D

@onready var fileTab = $file;
@onready var helpTab = $help;
@onready var animsWindow = $animation;
@onready var characterWindow = $character;

func onHelpPress(id: int) -> void:
	var popup = helpTab.get_popup()
	var index = popup.get_item_index(id)
	
	var enabled = !popup.is_item_checked(index);
	
	match id:
		0:
			$helpWindow.popup();
			
		1:
			popup.set_item_checked(index, enabled);
			mainScene.character_hitbox.visible = enabled;
			
		2:
			popup.set_item_checked(index, enabled);
			$"../../cross".show_camera_preview = enabled;
			
		3:
			popup.set_item_checked(index, enabled);
			$"../../cross".show_camera_line = enabled;
			
		4:
			popup.set_item_checked(index, enabled);
			$"../../ghost".visible = enabled;
			
func onCharacterSettingsPress(id: int) -> void:
	$characterWindow.popup();
	
func onAnimSettingsPress(id: int) -> void:
	$animationWindow.popup();
	
func onFilePress(id: int) -> void:
	match id:
		0:
			mainScene.fileDialog.popup_centered();
			
func _ready() -> void:
	var menus = [
		fileTab.get_popup(),
		helpTab.get_popup(),
		animsWindow.get_popup(),
		characterWindow.get_popup()
	];
	
	for i in menus:
		i.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
		i.add_theme_font_size_override("font_size", 16);
		
	fileTab.get_popup().add_item("save file", 0);
	
	load_character_menu();
	
	helpTab.get_popup().add_item("help", 0);
	animsWindow.get_popup().add_item("settings", 0);
	characterWindow.get_popup().add_item("settings", 0);
	
	fileTab.get_popup().id_pressed.connect(onFilePress);
	
	helpTab.get_popup().id_pressed.connect(onHelpPress);
	
	helpTab.get_popup().add_check_item("show hitbox", 1);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("show camera preview", 2);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("show camera line", 3);
	helpTab.get_popup().add_separator();
	
	helpTab.get_popup().add_check_item("show ghost", 4);
	
	helpTab.get_popup().set_item_checked(1, true);
	helpTab.get_popup().set_item_checked(2, true);
	helpTab.get_popup().set_item_checked(3, true);
	helpTab.get_popup().set_item_checked(4, false);
	
	animsWindow.get_popup().id_pressed.connect(onAnimSettingsPress);
	
	characterWindow.get_popup().id_pressed.connect(onCharacterSettingsPress);
	
func onCharacterFilePress(id: int) -> void:
	mainScene.change_character(id);
	
func load_character_menu() -> void:
	var popup = PopupMenu.new();
	popup.name = "pop up";
	popup.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
	popup.add_theme_font_size_override("font_size", 16);
	
	var characters = mainScene.addCharToList();
	
	for index in range(characters.size()):
		var character = characters[index];
		
		if character.contains(".json"):
			character = character.replace(".json", "");
			
		if character == "none":
			continue;
			
		popup.add_item(character, index);
		
	popup.id_pressed.connect(onCharacterFilePress);
	
	fileTab.get_popup().add_child(popup);
	fileTab.get_popup().add_submenu_item("open file", "pop up", 1);
	
func load_ghost_anims():
	var oldOption = helpTab.get_popup().get_node_or_null("ghost_animation");
	
	if oldOption:
		helpTab.get_popup().remove_child(oldOption);
		oldOption.queue_free();
		
	helpTab.get_popup().remove_item(helpTab.get_popup().get_item_index(5));
	
	var popup = PopupMenu.new();
	popup.name = "ghost_animation";
	
	popup.add_theme_font_override("font", preload("res://assets/fonts/Symtext.ttf"));
	popup.add_theme_font_size_override("font_size", 16);
	
	for i in range($"../../ghost".animList.size()):
		popup.add_item($"../../ghost".animList[i], i);
		
	popup.id_pressed.connect(func(id): $"../../ghost".set_ghost_pose($"../../ghost".animList[id]));
	
	helpTab.get_popup().add_child(popup);
	helpTab.get_popup().add_submenu_item("ghost animation", "ghost_animation", 5);
