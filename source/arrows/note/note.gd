class_name Note extends Sprite2D

const QUANT_SHADER = preload("res://source/shaders/quant_notes.gdshader");

@onready var note = AnimatedSprite2D.new();
@onready var strumNote = AnimatedSprite2D.new();
@onready var line = AnimatedSprite2D.new();

@onready var noteLine = SustainLine.new();

var note_dir = "left";
var custom_note_dir = KEY_LEFT;

var strum_positions = Vector2.ZERO;
var strum_offsets = Vector2.ZERO;

var curNoteAnim = "";

var fileType = "res";
var type = "note";
var noteAnim = "purple";

var note_type = "default";
var note_skin = "notes";
var note_strum = "strums";
var note_lines = "notes";

var isPlayer = false;

var must_press = false;
var is_pressing = false;
var can_press = false;
var note_pressed = false;

var strumTime = 0;
var noteData = 0;
var isSustain = false;
var sustainLength = 0.0;
var ogSustain = 0.0;

var no_anim = false;
var is_hey_note = false;
var is_altAnim = false;
var isGfNote = false;
var is_a_bad_note = false;

var missed = false;
var release_time = 0.0;
var missedLongNote = false;
var missTimer = 0.0;

var isStrumNote = false;
var strumPressed = false;
var reset_arrow_anim = 0;
var tap = false;

var gotHit = false;
var hitTail = false;
var chart_player = false;
var isChartNote = false;
var ignoreNote = false;

var manyHits = 0;
var amount = 0;

var healthPerHit = 2.50;
var healthPerHolding = 7.50;

const MISS_LIMIT = 0.13;

var holdSplash = null;

signal opponentNotePressed(note);
signal notePressed(note);

signal noteMissed(note);
signal longNoteMissed(note);

signal noteCreated(note);

signal characterNotePressed(note, character);
signal playStrumAnim(note, is_opponent, anim_time, isCPU);

const NOTES_SETTINGS = {
	0:{
		"dir": "left",
		"anim": "purple"
	},
	1:{
		"dir": "down",
		"anim": "blue"
	},
	2:{
		"dir": "up",
		"anim": "green"
	},
	3:{
		"dir": "right",
		"anim": "red"
	}
};

const NOTES_ANIM = [
	"singLeft",
	"singDown",
	"singUp",
	"singRight"
];

const NOTES_TYPES = {
	"Hurt Note": {
		"normal": "res://assets/images/arrows/hurt note/HurtNote.res",
		"pixel": "res://assets/images/arrows/pixel/hurt note/HurtNote_assets_pixel.res",
		"is bad note": true,
		"sustain max": 0.0
	},
	"Echo Note":{
		"normal": "res://assets/images/arrows/echo note/notes.res",
		"pixel": "res://assets/images/arrows/pixel/echo note/echo_pixel.res",
		"is bad note": false,
		"sustain max": 0.0
	}
};

const QUANT_COLORS = [
	[
		Color(0.898, 0.098, 0.098, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.357, 0.039, 0.188, 1.0)
	],
	[
		Color(0.098, 0.231, 0.898, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.039, 0.231, 0.357, 1.0)
	],
	[
		Color(0.631, 0.098, 0.898, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.114, 0.039, 0.357, 1.0)
	],
	[
		Color(0.149, 0.851, 0.243, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.141, 0.337, 0.059, 1.0)
	],
	[
		Color(0.0, 0.0, 0.698, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.0, 0.133, 0.278, 1.0)
	],
	[
		Color(0.631, 0.098, 0.898, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.114, 0.039, 0.357, 1.0)
	],
	[
		Color(0.898, 0.765, 0.098, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.357, 0.165, 0.039, 1.0)
	],
	[
		Color(0.631, 0.098, 0.898, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.114, 0.039, 0.357, 1.0)
	],
	[
		Color(0.075, 0.925, 0.643, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.031, 0.365, 0.094, 1.0)
	],
	[
		Color(0.227, 0.227, 0.424, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.09, 0.125, 0.169, 1.0)
	],
	[
		Color(0.227, 0.227, 0.424, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.09, 0.125, 0.169, 1.0)
	]
];

var random_quant_color;

func reload_note_data():
	note_dir = NOTES_SETTINGS[int(noteData)%4]["dir"];
	noteAnim = NOTES_SETTINGS[int(noteData)%4]["anim"];
	custom_note_dir = GlobalOptions.keys[NOTES_SETTINGS[int(noteData)%4]["dir"]][1];
	
var notes_cache = {};
func get_note_texture(path):
	if notes_cache.has(path):
		return notes_cache[path];
		
	var frames = load(path);
	
	if frames != null:
		notes_cache[path] = frames;
		
	return frames;
	
func reload_note():
	if SongData.isPixelStage:
		note_type = "pixel/default";
		note_strum = "NOTE_assets";
		note_lines = "arrowEnds";
		fileType = "tres";
		
		if GlobalOptions.quant_notes:
			note_type = "pixel/default/quant";
			note_strum = "NOTE_assets";
			note_lines = "arrowEnds";
			
		note.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
		strumNote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
		noteLine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
		
	var base_path = "res://assets/images/arrows/%s/%s.%s";
	var note_path = base_path%[note_type, note_skin, fileType];
	var strum_path = base_path%[note_type, note_strum, fileType];
	var line_path = base_path%[note_type, note_lines, fileType];
	
	note.sprite_frames = get_note_texture(note_path);
	strumNote.sprite_frames = get_note_texture(strum_path);
	line.sprite_frames = get_note_texture(line_path);
	
	noteLine.lineTex = line.sprite_frames.get_frame_texture("%s hold"%[noteAnim], 0);
	noteLine.noteEndTex = line.sprite_frames.get_frame_texture("%s hold end"%[noteAnim], 0);
	
func reload_note_type():
	var data = NOTES_TYPES.get(type, {});
	
	if data.is_empty():
		manyHits = 0;
		amount = 0;
		return;
		
	note.sprite_frames = load(data["pixel" if SongData.isPixelStage else "normal"]);
	
	is_a_bad_note = data.get("bad", false);
	sustainLength = data.get("sustain", sustainLength);
	
var quant_note_material: ShaderMaterial;
var quant_strum_material: ShaderMaterial;

func _ready():
	ogSustain = sustainLength;
	isSustain = (sustainLength > 0.0);
	
	scale = Vector2.ONE * (0.25 if isChartNote else 0.65);
	 
	add_child(strumNote);
	add_child(noteLine);
	add_child(note);
	
	if isSustain:
		noteLine.length = sustainLength;
		
	note.visible = !isStrumNote;
	noteLine.visible = !isStrumNote;
	strumNote.visible = isStrumNote;
	
	reload_note_data();
	reload_note();
	reload_note_type();
	
	if SongData.isPixelStage:
		note.scale = Vector2.ONE * 9;
		strumNote.scale = Vector2.ONE * 9;
		noteLine.scale = Vector2.ONE * 1.2;
		
	var noteAlpha = 1.0;
	if !isChartNote && GlobalOptions.updated_hud != "classic hud":
		noteAlpha = 0.75;
		
	noteLine.modulate.a = noteAlpha;
	
	if GlobalOptions.quant_notes && !isChartNote:
		apply_quant_color();
		
	note.play(noteAnim);
	
func _process(delta: float) -> void:
	if isChartNote:
		return;
		
	if self != null:
		var ms = strumTime - (Conductor.getSongTime + Conductor.offset);
		can_press = ms <= 175.0 && ms >= -150.0 && isPlayer;
		
	if missed && !ignoreNote:
		self.modulate.a = 0.3;
		
	if isSustain && is_instance_valid(noteLine):
		noteLine.length = sustainLength;
		
		noteLine.scale.y = Conductor.songSpeed/1.5;
		if GlobalOptions.down_scroll:
			noteLine.scale.y *= -1;
			
	if is_pressing:
		sustainLength = maxf(ogSustain - max(Conductor.getSongTime - strumTime, 0.0), 0.0);
		if isSustain && noteLine != null:
			noteLine.length = sustainLength;
			
			if isPlayer:
				if sustainLength <= 0 && (GlobalOptions.splash_type != 'disable' && GlobalOptions.splash_type != 'splashes'):
					if is_instance_valid(holdSplash):
						if GlobalOptions.isUsingBot:
							holdSplash.queue_free();
						else:
							holdSplash.play_splash(holdSplash.position.x, holdSplash.position.y, ("finishpixelCover" if SongData.isPixelStage else "finishCover%s"%[noteAnim]));
							
						holdSplash = null;
			else:
				if sustainLength <= 0:
					if is_instance_valid(holdSplash):
						holdSplash.queue_free();
						holdSplash = null;
						
			if sustainLength <= 0:
				missed = false;
				noteLine.queue_free();
				
	if missedLongNote:
		missTimer += delta;
		
	if missed or missedLongNote && sustainLength > 0.0:
		if missTimer > MISS_LIMIT:
			can_press = false;
			is_pressing = false;
			
			if is_instance_valid(holdSplash):
				holdSplash.queue_free();
				holdSplash = null;
				
			miss_note();
			
func play_note_anim(anim, note_material:Material = null):
	if GlobalOptions.quant_notes:
		if anim == "confirm":
			strumNote.material = note_material;
		else:
			strumNote.material = null;
			
	strumNote.play(str(note_dir, anim.substr(0, 1).to_upper(), anim.substr(1, len(anim))));
	
var pressed_emit = false;
func pressed(character = null):
	if missed:
		return;
		
	curNoteAnim = NOTES_ANIM[noteData];
	
	if !character.is_player or character.curCharacter == "tankman":
		curNoteAnim = swap_sing_anims("singLeft", "singRight");
		
	var altAnim = "-alt" if ((is_altAnim or SongData.songSections[Conductor.curSection]["altAnim"]) && character.animList.has(curNoteAnim + "-alt")) else "";
	curNoteAnim += altAnim;
	
	character.curNote = self;
	
	emitPress(false);
	if sustainLength <= 0:
		if is_a_bad_note:
			miss_note();
			
		destroy_note();
	else:
		if is_instance_valid(note):
			note.queue_free();
			
	if missTimer > 0:
		return;
		
	var anim_time = 0.45 if GlobalOptions.isUsingBot else 0.0;
	characterNotePressed.emit(self, character);
	playStrumAnim.emit(self, false, anim_time, GlobalOptions.isUsingBot);
	
func opponent_pressed(character = null):
	curNoteAnim = NOTES_ANIM[noteData];
	
	if character.is_player && character.curCharacter != "tankman" && character.curCharacter != "pico":
		curNoteAnim = swap_sing_anims("singLeft", "singRight");
		
	var altAnim = "-alt" if ((is_altAnim or SongData.songSections[Conductor.curSection]["altAnim"]) && character.animList.has(curNoteAnim + "-alt")) else "";
	curNoteAnim += altAnim;
	
	character.curNote = self;
	
	emitPress(true);
	
	if sustainLength <= 0:
		destroy_note();
		
	characterNotePressed.emit(self, character);
	playStrumAnim.emit(self, true, 0.45, true);
	
func emitPress(is_opponent):
	if pressed_emit:
		return;
		
	if GlobalOptions.playNoteHitSound:
		Sound.playAudio("hitNotePlayer" if !is_opponent else "hitNoteOpponent");
		
	if !is_opponent:
		emit_signal("notePressed", self);
	else:
		emit_signal("opponentNotePressed", self);
		
	pressed_emit = true;
	
var emit_miss = false;
func miss_note():
	if ignoreNote:
		return;
		
	if emit_miss:
		return;
		
	curNoteAnim = NOTES_ANIM[noteData];
	
	if isSustain:
		emit_signal("longNoteMissed", self);
	else:
		emit_signal("noteMissed", self);
		
	missed = true;
	emit_miss = true;
	
func destroy_note():
	if manyHits > 0 && type == "Echo Note":
		var tween = create_tween();
		tween.tween_property(self, "strumTime", strumTime + (amount * Conductor.crochet), Conductor.crochet / 1000.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT);
		
		manyHits -= 1;
		
		if manyHits <= 0:
			queue_free();
			
		pressed_emit = false;
		note_pressed = false;
		
		return;
		
	queue_free();
	
var quant_material:ShaderMaterial;
func apply_quant_color():
	random_quant_color = QUANT_COLORS.pick_random();
	
	quant_material = ShaderMaterial.new();
	quant_material.shader = QUANT_SHADER;
	
	quant_material.set_shader_parameter("r_color", random_quant_color[0]);
	quant_material.set_shader_parameter("g_color", random_quant_color[1]);
	quant_material.set_shader_parameter("b_color", random_quant_color[2]);
	
	note.material = quant_material;
	noteLine.set_quant_material(quant_material);
	
func swap_sing_anims(pos1, pos2):
	return {
		pos1: pos2,
		pos2: pos1
	}.get(curNoteAnim, curNoteAnim);
