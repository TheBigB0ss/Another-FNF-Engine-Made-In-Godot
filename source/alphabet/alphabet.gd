class_name Alphabet extends Node2D

var coolText = "";
var wordArray = [];

var lettersData = {
	"Default": [],
	"Waving": [],
	"Shaking": [],
	"Rainbow": [],
	"Alpha": []
};

var alphabet_variables = {
	"is shaking": false,
	"is waving": false,
	"rainbow text": false,
	"alpha": 1.0
};

var letters = [];

var isBold = true;
var isCentered = false;
var useSymbols = true;

var shakingX:float = 0.0;
var shakingY:float = 0.0;
var shaking = false;

var wave = false;
var waveSpeed:float = 0.0;
var waveIntensity:float = 0.0;
var waveTimer:float = 0.0;

var rainbow = false;
var rainbowSpeed: float = 0.65;
var rainbowTimer: float = 0.0;

var enable_commands = true;

var letter_index = 0;

const ALPHABET_FRAMES = preload("res://assets/images/alphabet/alphabet.res");

var visible_characters:
	set(val):
		val = clamp(val, 0, coolText.length());
		visible_characters = val;
		
		visible = visible_characters > 0;
		
		_clear_word();
		do_a_word();
		
func _init():
	lettersData = {
		"Default": [],
		"Waving": [],
		"Shaking": [],
		"Rainbow": [],
		"Alpha": []
	}

	alphabet_variables = {
		"is shaking": false,
		"is waving": false,
		"rainbow text": false,
		"alpha": 1.0
	}

	letters = []
		
func _creat_word(text = ""):
	coolText = text.to_upper();
	visible_characters = coolText.length();
	
	_clear_word();
	do_a_word();
	
func detect_command(command, variable, value = null):
	if !enable_commands:
		return false;
		
	var tag = "[%s]"%[command];
	var end_tag = "[/%s]"%[command];
	
	var tag_end = wordArray.find("]", letter_index);
	if tag_end == -1:
		return false;
		
	var tag_word = "".join(wordArray.slice(letter_index, tag_end + 1));
	
	if tag_word == tag:
		alphabet_variables[variable] = 1.0 if variable == "alpha" else (true if value == null else value)
		letter_index += tag_word.length();
		return true;
		
	if tag_word.begins_with("[%s=" % command):
		alphabet_variables[variable] = clampf(float(tag_word.substr(command.length() + 2, tag_word.length() - command.length() - 3)), 0.0, 1.0);
		letter_index += tag_word.length();
		return true;
		
	if tag_word == end_tag:
		alphabet_variables[variable] = 1.0 if variable == "alpha" else (false if value == null else value)
		letter_index += tag_word.length();
		return true;
		
	return false;
	
func do_a_word():
	if coolText.is_empty():
		return;
		
	var visible_letters = coolText.substr(0, visible_characters);
	wordArray = visible_letters.split("");
	
	letter_index = 0;
	
	while letter_index < wordArray.size():
		if detect_command("SHAKING", "is shaking"):
			continue;
			
		if detect_command("WAVE", "is waving"):
			continue;
			
		if detect_command("RAINBOW", "rainbow text"):
			continue;
			
		if detect_command("ALPHA", "alpha"):
			continue;
			
		if letter_index+1 < wordArray.size():
			if wordArray[letter_index] == "\\" && wordArray[letter_index+1] == "N":
				lettersData["Default"].append("\\n");
				
				lettersData["Shaking"].append(alphabet_variables["is shaking"]);
				lettersData["Waving"].append(alphabet_variables["is waving"]);
				lettersData["Rainbow"].append(alphabet_variables["rainbow text"]);
				lettersData["Alpha"].append(alphabet_variables["alpha"]);
				
				letter_index += 2;
				
				continue;
				
		if wordArray[letter_index] == ":" && useSymbols:
			var symbol_end = wordArray.find(":", letter_index + 1);
			if symbol_end != -1:
				var symbolName = coolText.substr(letter_index + 1, symbol_end - letter_index - 1);
				var newSymbol = set_letter(symbolName);
				lettersData["Default"].append(newSymbol);
				
				lettersData["Shaking"].append(alphabet_variables["is shaking"]);
				lettersData["Waving"].append(alphabet_variables["is waving"]);
				lettersData["Rainbow"].append(alphabet_variables["rainbow text"]);
				lettersData["Alpha"].append(alphabet_variables["alpha"]);
				
				letter_index = symbol_end + 1;
				
				continue;
				
		if wordArray[letter_index] == " ":
			lettersData["Default"].append(" ");
		else:
			lettersData["Default"].append(set_letter(wordArray[letter_index]));
			
		lettersData["Shaking"].append(alphabet_variables["is shaking"]);
		lettersData["Waving"].append(alphabet_variables["is waving"]);
		lettersData["Rainbow"].append(alphabet_variables["rainbow text"]);
		lettersData["Alpha"].append(alphabet_variables["alpha"]);
		
		letter_index += 1;
		
	_create_a_letter(lettersData["Default"], isCentered);
	
func set_letter(letter):
	match letter:
		"A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z":
			return letter + (" bold" if isBold else " capital");
		"0","1","2","3","4","5","6","7","8","9":
			return ("bold" + letter if isBold else letter);
		"(":
			return "bold (" if isBold else "(";
		")":
			return "bold )" if isBold else ")";
		"*":
			return "bold *" if isBold else "*";
		"-":
			return "bold -" if isBold else "-";
		">":
			return "bold >" if isBold else ">";
		"<":
			return "bold <" if isBold else "<";
		"!":
			return "EXCLAMATION POINT bold" if isBold else "exclamation point";
		"?":
			return "QUESTION MARK bold" if isBold else "question mark";
		"\'":
			return "APOSTRAPHIE bold" if isBold else "apostraphie";
		"&":
			return "bold &" if isBold else "amp";
		"$":
			return "dollarsign";
		"/":
			return "forward slash";
		"#":
			return "hashtag";
		".":
			return "PERIOD bold" if isBold else "period";
		"❤️", "HEART":
			return "heart";
		"←", "LEFT":
			return "left arrow";
		"→", "RIGHT":
			return "right arrow";
		"↑", "UP":
			return "up arrow";
		"↓", "DOWN":
			return "down arrow";
		"ANGRY FACE":
			return "angry faic";
		_:
			return letter;
			
func _create_a_letter(letter, isCentredLetter):
	var letter_width = 50;
	var line_height = 70;
	var space = 35;
	
	var line_total_width = 0;
	var lines_total_width = [];
	
	if isCentredLetter:
		for i in letter.size():
			if letter[i] == "\\n":
				lines_total_width.append(line_total_width);
				line_total_width = 0;
				
			elif letter[i] == " ":
				line_total_width += space;
				
			else:
				line_total_width += letter_width;
				
	lines_total_width.append(line_total_width);
	
	var offsetX = 0;
	var offsetY = 0;
	var line_id = 0;
	
	if isCentredLetter:
		offsetX = -lines_total_width[line_id] / 2;
		
	for i in letter.size():
		var character = letter[i];
		
		if character == "\\n":
			line_id += 1;
			
			offsetY += line_height;
			offsetX = 0;
			
			if isCentredLetter:
				offsetX = -lines_total_width[line_id] / 2;
				
			continue;
			
		elif character == " ":
			offsetX += space;
			
			continue;
			
		var new_word = AnimatedSprite2D.new();
		new_word.sprite_frames = ALPHABET_FRAMES;
		new_word.name = character;
		new_word.position = Vector2(offsetX, offsetY);
		new_word.visible = ALPHABET_FRAMES.has_animation(character);
		
		if ALPHABET_FRAMES.has_animation(character):
			new_word.play(character);
			
		new_word.set_meta("shaking", lettersData["Shaking"][i]);
		new_word.set_meta("waving", lettersData["Waving"][i]);
		new_word.set_meta("rainbow", lettersData["Rainbow"][i]);
		new_word.set_meta("alpha", lettersData["Alpha"][i]);
		
		add_child(new_word);
		
		offsetX += letter_width;
		
		letters.append(new_word);
		
func _process(delta: float) -> void:
	waveTimer += delta;
	rainbowTimer += delta;
	
	for i in letters.size():
		var letter = letters[i];
		
		if shaking or letter.get_meta("shaking", false):
			letter.offset = Vector2(randf_range(-shakingX, shakingX), randf_range(-shakingY, shakingY));
			
		elif wave or letter.get_meta("waving", false):
			letter.offset = Vector2(0.0, sin(waveTimer * waveSpeed - i * 0.5) * waveIntensity);
		else:
			letter.offset = Vector2.ZERO;
			
		if rainbow or letter.get_meta("rainbow", false):
			var hue = fposmod(rainbowTimer * rainbowSpeed - i * 0.04, 1.0);
			letter.modulate = Color.from_hsv(hue, 1.0, 1.0);
		else:
			letter.modulate = Color.WHITE;
			
		letter.modulate.a = letter.get_meta("alpha", 1.0);
		
func _clear_word():
	letters.clear();
	
	for key in lettersData:
		lettersData[key].clear();
		
	for i in get_children():
		remove_child(i);
		i.queue_free();
		
func get_letter(letterId):
	return letters[letterId];
	
func get_last_letter():
	return letters[letters.size()-1];
	
func get_first_letter():
	return letters[0];
	
