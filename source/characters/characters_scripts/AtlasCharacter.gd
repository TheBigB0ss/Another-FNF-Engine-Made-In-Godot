@tool
class_name AtlasCharacter extends AtlasSprite

var charData = {};
var charPath = '';
var animList = [];
var posesList = [];

enum CHARACTER_STATES{
	IDLE = 1,
	SINGING = 2,
	HOLDING = 3,
	SPECIAL = 4
};

enum CHARACTER_ANIM_TYPE{
	FREEZE = 1,
	REPEAT = 2,
	NONE = 3
};

enum IDLE_MODE{
	DEFAULT = 1,
	BEAT = 2,
	STEP = 3
};

var curCharacter = "";

var curIcon = '';
var animatedIcon = false;
var cam_follow_pos = false;
var curAnim = "";
var special_anim = false;

var anim_offset = [];
var camera_pos = [];
var base_camera_pos = [];

var idleTimer = 0;

var characterState = CHARACTER_STATES.IDLE;

var have_death_animation = false:
	set(value):
		have_death_animation = value;
		notify_property_list_changed();
		
var anim_type:CHARACTER_ANIM_TYPE = CHARACTER_ANIM_TYPE.FREEZE:
	set(val):
		anim_type = val;
		notify_property_list_changed();
		
var idle_type:IDLE_MODE = IDLE_MODE.DEFAULT:
	set(val):
		idle_type = val;
		notify_property_list_changed();
		
var current_idle_type:IDLE_MODE;

var death_scene = "";
var frame_count = 2.4;

@export_group("character settings", "")

@export_file_path("*.json") var json_path = "";

@export var healthBar_Color = Color();
@export var is_player = false;

@export var anims_timer = {};

var anim_time = 5;
var anim_beat = 2;

var character = self;

var base_position = Vector2.ZERO;
var offset = Vector2.ZERO;

var forced_anim = false;
var forced_anim_timer = 0;

var characterScript:CharacterScript;

func _init() -> void:
	if Engine.is_editor_hint():
		return;
		
	Conductor.new_beat.connect(beat_hit);
	Conductor.new_step.connect(step_hit);
	
func beat_hit(beat):
	if current_idle_type != IDLE_MODE.BEAT:
		return;
		
	back_to_idle(beat);
	
func step_hit(step):
	if current_idle_type != IDLE_MODE.STEP:
		return;
		
	back_to_idle(step);
	
func init_json(char_json_path):
	var jsonFile = FileAccess.open(char_json_path, FileAccess.READ);
	var jsonData = JSON.new();
	jsonData.parse(jsonFile.get_as_text());
	charData = jsonData.get_data();
	jsonFile.close();
	
func init_character(parent, char_position, char_zIndex, char_path, child_id):
	if char_path == "none" or char_path == "":
		return;
		
	var new_char = load("res://source/characters/characters_scenes/" + char_path + ".tscn").instantiate();
	new_char.position = char_position;
	new_char.z_index = char_zIndex;
	parent.add_child(new_char);
	parent.move_child(new_char, child_id);
	
	return new_char;
	
func _ready():
	super._ready();
	
	reload();
	
	if Engine.is_editor_hint():
		return;
		
	notify_property_list_changed();
	
	curCharacter = json_path.get_file().get_basename();
	
	init_json(json_path);
	
	healthBar_Color = Color(charData.get("HealthBarColor", healthBar_Color));
	
	character.scale = Vector2(charData["scale"][0], charData["scale"][1]);
	character.flip_h = charData["FlipX"];
	character.flip_v = charData["FlipY"];
	
	is_player = charData.get("isPlayer", is_player);
	cam_follow_pos = charData.get("camera follow pos", cam_follow_pos);
	curIcon = charData.get("HealthIcon", "no_icon");
	anim_type = charData.get("anim type", anim_type);
	animatedIcon = charData.get("AnimatedIcon", animatedIcon);
	
	camera_pos = charData.get("cameraPos", [0,0]);
	base_camera_pos = camera_pos.duplicate();
	
	for i in charData["Poses"].size():
		animList.append(charData["Poses"][i]["Anim"]);
		posesList.append(charData["Poses"][i]["Name"]);
		
	anims_timer = {};
	for i in animList.size():
		anims_timer[animList[i]] = [
			int(charData["Poses"][i].get("anim beat", 2)),
			int(charData["Poses"][i].get("Anim Time", 5)),
			charData["Poses"][i].get("special anim", false)
		];
		
	current_idle_type = idle_type;
	if current_idle_type == IDLE_MODE.DEFAULT:
		match GlobalOptions.idleMode:
			"beat":
				current_idle_type = IDLE_MODE.BEAT;
			"step":
				current_idle_type = IDLE_MODE.STEP;
			_:
				current_idle_type = IDLE_MODE.BEAT;
				
	base_position = character.position;
	
	characterScript = CharacterScript.init_character_script(curCharacter, self);
	characterScript.call_func("on_ready");
	
	dance();
	
func _process(delta):
	super(delta);
	
	if !Engine.is_editor_hint():
		characterScript.call_func("on_process", [delta]);
		character_process(delta);
		
var prevState = null;
var curNote:Note = null;
var sing_timer = 0;
func update_character_state(delta):
	prevState = characterState;
	
	if !curAnim.contains("sing"):
		return;
		
	if !is_instance_valid(curNote):
		characterState = CHARACTER_STATES.IDLE;
		return;
		
	if curNote.isSustain:
		characterState = CHARACTER_STATES.HOLDING if (curNote.is_pressing && curNote.sustainLength > 0) else CHARACTER_STATES.IDLE;
		
		if sing_timer > 0:
			sing_timer -= delta;
			sing_timer = max(sing_timer, 0.0);
			return;
			
		if characterState == CHARACTER_STATES.HOLDING && curAnim != curNote.curNoteAnim:
			_playAnim(curNote.curNoteAnim);
			
func character_process(delta):
	if Engine.is_editor_hint():
		return;
		
	loop_anim();
	
	update_character_state(delta);
	
	if forced_anim:
		forced_anim_timer -= delta;
		
		if forced_anim_timer <= 0.0:
			forced_anim = false;
			forced_anim_timer = 0.0;
			
			idleTimer = 0;
			dance();
			
		return;
		
	if (curAnim.begins_with("sing") or curAnim.contains("sing") or special_anim) && characterState != CHARACTER_STATES.HOLDING:
		idleTimer += delta;
		
	if !SongData.is_in_cutscene && !Global.is_on_video:
		if idleTimer >= Conductor.stepCrochet * anim_time * 0.001:
			if curAnim.contains("sing") or special_anim:
				dance();
				idleTimer = 0;
				
var can_dance = false;
var have_anims = false;
func dance():
	characterScript.call_func("on_dance");
	
	have_anims = animList.has("danceRight") && animList.has("danceLeft");
	if have_anims:
		can_dance = !can_dance;
		_playAnim("danceRight" if can_dance else "danceLeft");
		characterState = CHARACTER_STATES.IDLE;
		
	if animList.has("idle dance"):
		_playAnim("idle dance");
		
var current_anim = "";
var newLimit = 0;
var newFrame = 0;
func _playAnim(anim = "", special = false):
	characterScript.call_func("on_sing", [anim]);
	
	playing = true;
	
	symbol_centered = false;
	
	for i in animList.size():
		if animList[i] != anim:
			continue;
			
		for j in animationData["AN"]["TL"]["L"]:
			for k in j["FR"]:
				if k.get("N", "") == posesList[i]:
					start_frame = int(k["I"]);
					timer = float(k["I"]);
					newFrame = k["I"];
					newLimit = (k["I"] + k["DU"])-1;
					
		anim_beat = anims_timer[anim][0];
		anim_time = anims_timer[anim][1];
		special_anim = anims_timer[anim][2];
		
		if special_anim or special:
			characterState = CHARACTER_STATES.SPECIAL;
			forced_anim = true;
			forced_anim_timer = Conductor.stepCrochet * anim_time * 0.001;
			
		if curAnim == "idle dance":
			sing_timer = 0;
			characterState = CHARACTER_STATES.IDLE;
			frame = newFrame;
			
		if animList[i].begins_with("sing") && is_instance_valid(curNote):
			characterState = CHARACTER_STATES.SINGING;
			
		if characterState != CHARACTER_STATES.IDLE:
			match characterState:
				CHARACTER_STATES.HOLDING:
					sing_timer = 0;
					if prevState == CHARACTER_STATES.HOLDING:
						frame = newFrame;
						
					frame = newFrame;
					
				CHARACTER_STATES.SINGING, CHARACTER_STATES.SPECIAL:
					sing_timer = 0.060;
					frame = newFrame;
					
		if animList[i].begins_with("sing") or charData["Poses"][i].has("Anim Time") or characterState == CHARACTER_STATES.SPECIAL:
			idleTimer = 0;
			
		if current_anim == posesList[i] && animList[i].begins_with("sing") && characterState != CHARACTER_STATES.SINGING:
			return;
			
		set_offset(i);
		
		current_anim = posesList[i];
		limit = newLimit;
		
	curAnim = anim;
	
func set_offset(animID):
	var pose_offset = Vector2.ZERO;
	
	if charData["Poses"][animID].has("Offset"):
		pose_offset = Vector2(
			charData["Poses"][animID]["Offset"][0],
			charData["Poses"][animID]["Offset"][1]
		);
		
	if !Engine.is_editor_hint():
		set_symbol_offset(pose_offset);
		
func loop_anim():
	if characterState != CHARACTER_STATES.HOLDING:
		return;
		
	match anim_type:
		CHARACTER_ANIM_TYPE.FREEZE:
			frame = newFrame;
			timer = newFrame;
			
		CHARACTER_ANIM_TYPE.REPEAT:
			if frame > (newFrame + frame_count):
				frame = newFrame;
				timer = newFrame;
				
func _get_property_list() -> Array[Dictionary]:
	var properties: Array[Dictionary] = super._get_property_list();
	
	properties.append({
		"name": "anim_type",
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": "FREEZE:1,REPEAT:2,NONE:3",
		"usage": PROPERTY_USAGE_DEFAULT
	});
	
	properties.append({
		"name": "have_death_animation",
		"type": TYPE_BOOL,
		"usage": PROPERTY_USAGE_DEFAULT
	});
	
	properties.append({
		"name": "idle_type",
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": "DEFAULT:1,BEAT:2,STEP:3",
		"usage": PROPERTY_USAGE_DEFAULT
	});
	
	if anim_type == CHARACTER_ANIM_TYPE.REPEAT:
		properties.append({
			"name": "frame_count",
			"type": TYPE_FLOAT,
			"usage": PROPERTY_USAGE_DEFAULT
		});
		
	if have_death_animation:
		properties.append({
			"name": "death_scene",
			"type": TYPE_STRING,
			"hint": PROPERTY_HINT_FILE,
			"hint_string": "*.tscn",
			"usage": PROPERTY_USAGE_DEFAULT
		});
		
	return properties;
	
func back_to_idle(idle_timer):
	if (idle_timer % int(anim_beat) == 0) && !curAnim.begins_with("sing") && !special_anim && !forced_anim:
		dance();
		
func update_character_side(isPlayer) -> void:
	var invert = isPlayer != is_player;
	
	if character != null:
		character.flip_h = invert;
		
	camera_pos = base_camera_pos.duplicate();
	
	if invert:
		camera_pos[0] = -camera_pos[0];
		
