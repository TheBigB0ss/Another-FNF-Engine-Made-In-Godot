class_name Lyric extends RichTextLabel

var steps = [];
var syllables = [];

var new_curStep = 0.0;
var syllablesLenght = 0.0;

var base_pos = Vector2.ZERO;
var new_text = "";

var isSrtText = false;

var blackBg:ColorRect;
var font:FontFile = preload("res://assets/fonts/vcr.ttf");

func _ready() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	modulate = Color(1, 1, 1);
	visible = true;
	bbcode_enabled = true;
	
	add_theme_font_override("normal_font", font);
	add_theme_color_override("default_color", Color.WHITE);
	
	blackBg = ColorRect.new();
	blackBg.z_index = -1;
	blackBg.color = Color(0, 0, 0, 0.6);
	add_child(blackBg);
	
	update_background(text);
	
	var dir = DirAccess.open("res://assets/songs/%s/chart/subtitles/" % SongData.song);
	
	isSrtText = false;
	
	if dir != null:
		isSrtText = dir.file_exists("song-lyrics.srt");
		
func load_lyrics() -> void:
	var path = "res://assets/songs/%s/chart/subtitles/song-lyrics.srt" % SongData.song;
	
	if !FileAccess.file_exists(path):
		return;
		
	var file = FileAccess.open(path, FileAccess.READ);
	
	if file == null:
		return;
		
	var data = file.get_as_text();
	file.close();
	
	set_str_text(data);
	
var space_split = false;
func set_new_text(cool_text, new_steps):
	if cool_text == "":
		clearLyrics();
		return;
		
	new_text = cool_text;
	text = new_text;
	
	if new_text.contains("::"):
		syllables = new_text.split("::");
		space_split = false;
	else:
		syllables = new_text.split(" ");
		space_split = true;
		
	steps = new_steps;
	syllablesLenght = syllables.size()-1;
	
var srt_lyrics = [];
var srtId = -1;
func set_str_text(cool_text):
	srt_lyrics.clear();
	srtId = 0;
	
	cool_text = cool_text.replace("\r\n", "\n").replace("\r", "\n");
	var content = cool_text.strip_edges().split("\n\n", false);
	
	for i in content:
		var lines = i.strip_edges().split("\n", false);
		
		if lines.size() < 2:
			continue;
			
		var id = -1;
		
		for j in lines.size():
			if lines[j].contains("-->"):
				id = j;
				break;
				
		if id == -1:
			continue;
			
		var timestamps = lines[id].split("-->");
		
		if timestamps.size() != 2:
			continue;
			
		var start = convert_srt_time(timestamps[0].strip_edges());
		var end = convert_srt_time(timestamps[1].strip_edges());
		
		if start < 0 or end <= start:
			continue;
			
		var lyric_text = "\n".join(lines.slice(id + 1));
		
		if lyric_text.is_empty():
			continue
			
		srt_lyrics.append({
			"start_time": start,
			"end_time": end,
			"text": lyric_text
		});
		
	srt_lyrics.sort_custom(func(a, b): return a["start_time"] < b["end_time"]);
	
func convert_srt_time(coolText):
	var time1 = coolText.split(":");
	var time2 = time1[2].split(",");
	return (float(time1[0]) * 3600000 + float(time1[1]) * 60000 + float(time2[0]) * 1000 + float(time2[1]));
	
var lastText = "";
func _process(_delta: float) -> void:
	if isSrtText:
		if srt_lyrics.is_empty():
			return;
			
		while srtId < srt_lyrics.size():
			if Conductor.getSongTime >= srt_lyrics[srtId]["end_time"]:
				srtId += 1;
			else:
				break;
				
		var newText = "";
		
		if srtId < srt_lyrics.size():
			if Conductor.getSongTime >= srt_lyrics[srtId]["start_time"] && Conductor.getSongTime < srt_lyrics[srtId]["end_time"]:
				newText = srt_lyrics[srtId]["text"];
				
		if lastText != newText:
			text = newText;
			lastText = newText;
			update_background(newText);
			
		visible = !newText.is_empty();
		
		return;
		
	new_curStep = Conductor.curStep;
	if steps.is_empty():
		return;
		
	var step = 0;
	for i in steps.size():
		if new_curStep >= steps[i]:
			step += 1;
			
	var updated_text = "";
	for j in syllables.size(): 
		var separator = " " if space_split else "";
		if j == step:
			updated_text += "[color=red]" + syllables[j] + "[/color]"+separator; 
		else:
			updated_text += syllables[j]+separator;
			
	text = updated_text;
	update_background(text);
	
	if step > syllablesLenght:
		clearLyrics();
		
func clearLyrics():
	steps = [];
	syllables = [];
	syllables = 0.0;
	new_curStep = 0.0;
	self.queue_free();
	
func update_background(newText):
	var new_text_size = font.get_string_size(newText);
	blackBg.size = new_text_size + Vector2(40, 20);
	blackBg.position = (size / 2) - (blackBg.size / 2);
	blackBg.position.y -= 50;
	
