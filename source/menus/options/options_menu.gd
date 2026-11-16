extends Node2D

@onready var options_stuff = $'options';
@onready var settings_stuff = $'settings';
@onready var settings = $'settings/new_options';
@onready var description_text = $'settings/Label';
@onready var option_suffix_stuff = $'settings/option_suffix';
@onready var reset_menu = $reset_menu/reset_data_scene;

var coolKeyText = Alphabet;

var offSetShit = 0;
var coolOffset = 140;

var is_on_settings_mode = false;

var new_cur_option = 0;
var cur_option = 0;

var options_array = [];
var new_options_array = [];

var is_on_key_mode = false;
var is_on_reset_menu = false;
var options = {};

const mobile_forbidden_options = {
	"graphics": [
		"vsync",
		"fullscreen"
	],
	"gameplay": [
		"middle scroll",
		"r to restart"
	]
};

func reloadText():
	options = GlobalOptions.set_options();
	
	if Global.is_on_mobile:
		options.erase("controls");
		
		for i in mobile_forbidden_options.keys():
			for j in mobile_forbidden_options[i]:
				options[i].erase(j);
				
		options["clear data"] = {};
		
		if GlobalOptions.pause_options:
			Global.currentOptions = 0;
			get_tree().paused = false;
			
		return;
		
	if !GlobalOptions.pause_options:
		options["offset menu"] = {};
		options["cam editor menu"] = {};
		#options["stage editor"] = {};
		options["clear data"] = {};
	else:
		Global.currentOptions = 0;
		get_tree().paused = false;
		
func _ready() -> void:
	Discord.update_discord_info("options menu", "Is in menus");
	reloadText();
	
	for i in options.keys():
		var alphabet = Alphabet.new();
		alphabet.isCentered = true;
		alphabet._creat_word(i);
		alphabet.position.y += offSetShit;
		alphabet.position.x += 230;
		options_stuff.add_child(alphabet);
		offSetShit += coolOffset;
		options_array.append(i);
		
	options_stuff.position.y = float(480-coolOffset*cur_option);
	settings.position.y = float(480-coolOffset*new_cur_option);
	
	coolKeyText = Alphabet.new();
	coolKeyText.scale = Vector2(0.75, 0.75);
	coolKeyText.position = Vector2(30, 290);
	$keys.add_child(coolKeyText);
	
	change_option(Global.current_selected["options"]);
	
var cur_array_option = 0;
var ignore_key = false;
func _input(ev):
	if ev is InputEventKey && ev.pressed && Global.can_use_menus:
		if !is_on_settings_mode:
			if !is_on_reset_menu:
				if ev.keycode in [GlobalOptions.get_key("ui_down")] && !ev.echo:
					change_option(1);
					
				if ev.keycode in [GlobalOptions.get_key("ui_up")] && !ev.echo:
					change_option(-1);
					
				if (ev.keycode in [GlobalOptions.get_key("enter")] || ev.keycode in [KEY_KP_ENTER]) && !ev.echo:
					choice_shit_opt(options_array[cur_option]);
					
				if ev.keycode in [GlobalOptions.get_key("escape")] && !ev.echo:
					go_back();
					
			return;
			
		if ev.keycode in [GlobalOptions.get_key("escape")] && !ev.echo:
			if !is_on_key_mode:
				new_cur_option = 0;
				$settings/ColorRect.hide();
				is_on_settings_mode = false;
				is_on_key_mode = false;
				settings_stuff.hide();
				options_stuff.show();
				$reset.show();
				
				for i in settings.get_children():
					settings.remove_child(i);
					i.queue_free();
					
				$keys.hide();
				
			else:
				is_on_key_mode = false;
				$keys.hide();
				for i in [$settings/ColorRect, $settings/Label]:
					i.show();
					
		if ev.keycode in [GlobalOptions.get_key("ui_down")] && !ev.echo && !is_on_key_mode:
			change_new_option(1);
			
		if ev.keycode in [GlobalOptions.get_key("ui_up")] && !ev.echo && !is_on_key_mode:
			change_new_option(-1);
			
		var curSetting = settings.get_child(new_cur_option);
		if curSetting == null:
			return;
			
		var category = options_array[cur_option];
		var opt_name = curSetting.opt_name;
		
		var rightKey = (ev.keycode == GlobalOptions.get_key("ui_right"));
		var leftKey = (ev.keycode == GlobalOptions.get_key("ui_left"));
		var enterKey = (ev.keycode == GlobalOptions.get_key("enter") or ev.keycode == KEY_KP_ENTER);
		
		match typeof(curSetting.opt_type):
			TYPE_INT:
				if is_on_key_mode:
					return;
					
				var dir = int(rightKey) - int(leftKey);
				if dir != 0:
					GlobalOptions.change_int_opt(opt_name, category, int(dir), curSetting.minVal, curSetting.maxVal);
					curSetting.update_text("<%s>"%[int(GlobalOptions.get_value(opt_name, category))], -80, false);
					
			TYPE_FLOAT:
				if is_on_key_mode:
					return;
					
				var dir = int(rightKey) - int(leftKey);
				if dir != 0:
					GlobalOptions.change_int_opt(opt_name, category, float(dir*0.1), curSetting.minVal, curSetting.maxVal);
					curSetting.update_text("<%s>"%[GlobalOptions.get_value(opt_name, category)], -80, false);
					
			TYPE_BOOL:
				if is_on_key_mode:
					return;
					
				if enterKey && !ev.echo:
					GlobalOptions.change_bool_opt(opt_name, category);
					curSetting.update_bool_spr(curSetting.check_sprite, GlobalOptions.get_value(opt_name, category));
					
			TYPE_ARRAY:
				if is_on_key_mode:
					return;
					
				var dir = int(rightKey) - int(leftKey);
				if dir != 0:
					GlobalOptions.change_array_opt(opt_name, dir, category);
					curSetting.update_text("<%s>"%[GlobalOptions.get_option_value(opt_name)], -20, false);
					
			TYPE_STRING:
				if (ev.keycode in [GlobalOptions.get_key("enter")] || ev.keycode in [KEY_KP_ENTER]) && !ev.echo && !is_on_key_mode:
					if curSetting.opt_name.ends_with("Key:"):
						var coolID = GlobalOptions.keys_list[new_cur_option];
						
						$keys.show();
						coolKeyText._creat_word("%s %s"%[curSetting.opt_name, GlobalOptions.keys[coolID][1]]);
						is_on_key_mode = true;
						ignore_key = true;
						for i in [$settings/ColorRect, $settings/Label]:
							i.hide();
							
				if !is_on_key_mode:
					return;
					
				if ev.pressed:
					if ignore_key:
						ignore_key = false;
						return;
						
					var coolID = GlobalOptions.keys_list[new_cur_option];
					var new_code = OS.get_keycode_string(ev.keycode).to_lower();
					if GlobalOptions.check_key_bind(ev.keycode, GlobalOptions.keys[coolID][2]):
						Sound.playAudio("cancelMenu");
						return;
						
					if InputMap.has_action("ui_%s"%[new_code]):
						InputMap.erase_action("ui_%s"%[new_code]);
						
					InputMap.add_action("ui_%s"%[new_code]);
					InputMap.action_add_event("ui_%s"%[new_code], ev);
					
					GlobalOptions.keys[coolID][0] = ev.keycode;
					GlobalOptions.keys[coolID][1] = new_code;
					
					curSetting.update_text(GlobalOptions.keys[coolID][1]);
					coolKeyText._creat_word("%s %s"%[curSetting.opt_name, GlobalOptions.keys[coolID][1]]);
					GlobalOptions.rebind_keys(coolID, GlobalOptions.keys[coolID][1], GlobalOptions.keys[coolID][0]);
					
func choice_shit_opt(opt):
	match opt:
		"offset menu":
			Global.changeScene("/menus/editors/offset_editor/offset_menu", true, false);
		"stage editor":
			Global.changeScene("/menus/editors/stage_editor/stage_editor", true, false);
		"cam editor menu":
			Global.changeScene("/menus/editors/cam_editor/cam_editor", true, false);
		"clear data":
			reset_menu.visible = true;
		_:
			update_options();
			
func update_options():
	reloadText();
	
	for i in settings.get_children():
		i.new_options = [];
		settings.remove_child(i);
		i.queue_free();
		
	is_on_settings_mode = true;
	
	offSetShit = 0;
	coolOffset = 140;
	
	new_options_array = options[options_array[cur_option]].keys();
	
	settings_stuff.show();
	options_stuff.hide();
	$reset.hide();
	$settings/ColorRect.show();
	
	var id = 0;
	for i in new_options_array:
		var new_option = Option.new();
		new_option.opt_name = i;
		new_option.opt_type = options[options_array[cur_option]][i]["value"];
		new_option.option_new_x = 190;
		new_option.opt_id = id;
		new_option.maxVal = options[options_array[cur_option]][i].get("max val", 1.0);
		new_option.minVal = options[options_array[cur_option]][i].get("min val", 0.0);
		new_option.cur_option = options[options_array[cur_option]][i].get("ID", null);
		new_option.position.y += offSetShit;
		new_option.scale = Vector2(0.8, 0.8);
		
		new_option.new_options.append(new_option);
		settings.add_child(new_option);
		
		offSetShit += coolOffset;
		id += 1;
		
	change_new_option(0);
	
func go_back():
	if GlobalOptions.pause_options:
		SongData.loadJson(SongData.week_songs[0], SongData.week_diffs, SongData.updated_chart);
		Global.changeScene("gameplay/PlayState", true, false);
		GlobalOptions.pause_options = false;
		SongData.restartSong = true;
	else:
		Global.changeScene("menus/main_menu/MainMenu", true, false);
		
func _process(delta):
	is_on_reset_menu = reset_menu.visible;
	options_stuff.position.y = lerp(float(options_stuff.position.y), float(480-coolOffset*cur_option), 1.0 - exp(-12.0 * delta));
	settings.position.y = lerp(float(settings.position.y), float(480-coolOffset*new_cur_option), 1.0 - exp(-12.0 * delta));
	
func change_option(change):
	Sound.playAudio("scrollMenu");
	
	cur_option += change;
	cur_option = wrapi(cur_option, 0, len(options));
	Global.currentOptions = cur_option;
	
	for j in options.size():
		options_stuff.get_child(j).modulate.a = 0.4;
		if j == cur_option:
			options_stuff.get_child(j).modulate.a = 1;
			
var description_tween = null;
func change_new_option(change):
	Sound.playAudio("scrollMenu");
	
	description_text.modulate.a = 0.0;
	description_text.position.y = 700;
	$settings/ColorRect.modulate.a = 0.0;
	$settings/ColorRect.position.y = 700;
	
	if description_tween && description_tween.is_valid():
		description_tween.kill();
		
	new_cur_option += change;
	new_cur_option = wrapi(new_cur_option, 0, len(new_options_array));
	
	description_text.text = options[options_array[cur_option]][new_options_array[new_cur_option]]["description"];
	$settings/ColorRect.size = description_text.get_minimum_size();
	$settings/ColorRect.position.x = description_text.position.x + (description_text.size.x - description_text.get_minimum_size().x) / 2.0;
	
	description_tween = create_tween();
	description_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS);
	description_tween.set_parallel(true);
	description_tween.tween_property(description_text, "position:y", 670, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT);
	description_tween.tween_property(description_text, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT);
	description_tween.tween_property($settings/ColorRect, "position:y", 670, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT);
	description_tween.tween_property($settings/ColorRect, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT);
	
	for j in new_options_array.size():
		settings.get_child(j).modulate.a = 0.4;
		if j == new_cur_option:
			settings.get_child(j).modulate.a = 1;
			
