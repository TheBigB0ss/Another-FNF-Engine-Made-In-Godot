extends Node

var coolArray = [];
var no_spam = false;

var coolOffset = 0;

@onready var gf = $'tiltle stuff/Gf';
@onready var new_logo = $'tiltle stuff/new logo';
@onready var enterText = $"tiltle stuff/enterText";
@onready var touchText = $"tiltle stuff/touchText";
@onready var newGroundsLogo = $'tiltle stuff/NG Logo';
@onready var alphabets = $'alphabet_grp';

var hasSkippedIntro = false;
var gfDanceLeft = false;
var random_text_arr = [];

var datetime = Time.get_datetime_dict_from_system();

func _ready():
	Conductor.reset();
	Conductor.getSongTime = 0.0;
	Conductor.connect("new_beat", beat_hit);
	
	Discord.update_discord_info("title menu", "Is in menus");
	
	if !Global.finished_intro:
		hide_guys();
		MusicManager._play_song("freakyMenu", "music", true);
	else:
		show_guys();
		Flash.flashAppears(1.3);
		
	if !Global.is_on_mobile:
		enterText.play("Idle");
	else:
		touchText.play("Idle");
		
	random_text_arr = [getTxt()];
	
func _process(delta):
	new_logo.scale = lerp(new_logo.scale, Vector2(0.3, 0.3), 1.0 - exp(-8.0 * delta));
	Conductor.getSongTime += delta*1000;
	
func show_guys():
	gf.visible = true;
	new_logo.show();
	
	if !Global.is_on_mobile:
		enterText.show();
	else:
		touchText.show();
		
func hide_guys():
	gf.hide();
	new_logo.hide();
	enterText.hide();
	touchText.hide();
	
func _input(ev):
	if Global.finished_intro:
		hasSkippedIntro = true;
		
	if hasSkippedIntro && !no_spam:
		if ev is InputEventKey && ev.pressed && (ev.keycode in [KEY_ENTER] || ev.keycode in [KEY_KP_ENTER]):
			no_spam = true;
			if !Global.is_on_mobile:
				enterText.play("Confirm");
			else:
				touchText.play("Confirm");
				
			Sound.playAudio('confirmMenu');
			Global.finished_intro = true;
			
			await get_tree().create_timer(1.5).timeout
			Global.changeScene("menus/main_menu/MainMenu", true, false);
			
	if ev is InputEventKey && ev.pressed && (ev.keycode in [KEY_ENTER] || ev.keycode in [KEY_KP_ENTER]) && !hasSkippedIntro && !Global.finished_intro:
		skipIntro();
		
func skipIntro():
	Flash.flashAppears(0.5);
	hideText();
	show_guys();
	newGroundsLogo.hide();
	hasSkippedIntro = true;
	
func getTxt():
	var readTxt = FileAccess.open("res://assets/data/IntroTexts.txt", FileAccess.READ);
	var txtData = readTxt.get_as_text().split("\n");
	var txtTexts = [];
	
	for i in txtData:
		if i.strip_edges() == "":
			continue;
			
		var coolest_split = i.split("--");
		txtTexts.append(coolest_split);
		
	if !txtTexts:
		return ["no", "text"];
		
	var text = txtTexts.pick_random();
	return text;
	
func create_text(text):
	var intro_texts = [];
	intro_texts.append(text);
	
	for i in intro_texts:
		var alphabet = Alphabet.new();
		alphabet.isCentered = true;
		alphabet._creat_word(i);
		alphabet.position.y += alphabets.get_child_count()*70;
		alphabet.position.x += 610;
		alphabets.add_child(alphabet);
		
func hideText():
	if alphabets.get_child_count() > 0:
		for i in alphabets.get_children():
			i.queue_free();
			
func beat_hit(beat):
	gfDanceLeft = !gfDanceLeft;
	new_logo.scale = Vector2(0.35, 0.35);
	gf.play("dance_right" if gfDanceLeft else "dance_left");
	
	if !hasSkippedIntro && !Global.finished_intro:
		match beat:
			1:
				create_text("ninjamuffin99");
				create_text("phantomArcade");
				create_text("kawaisprite");
				create_text("evilsk8er");
			3:
				create_text("present");
			4:
				hideText();
			5:
				create_text("not association");
				create_text("with");
			7:
				create_text("newgrounds");
				newGroundsLogo.show();
			8:
				hideText();
				newGroundsLogo.hide();
			9:
				create_text(random_text_arr[0][0]);
			10:
				create_text(random_text_arr[0][1]);
			11:
				hideText();
				newGroundsLogo.hide();
			12:
				create_text("another");
			13:
				create_text("fnf engine");
			14:
				create_text("made in godot");
			16:
				hideText();
				skipIntro();
				
