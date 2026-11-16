extends Control

var minimap_width = 80.0;
var minimap_gap = 10.0;

var colors = [
	Color(0.52, 0.236, 0.809, 1.0),
	Color(0.38, 0.752, 1.0, 1.0),
	Color(0.125, 0.895, 0.0, 1.0),
	Color(0.953, 0.0, 0.075, 1.0)
];

func _ready():
	queue_redraw();
	
func _process(_delta):
	queue_redraw();
	
func _draw():
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x - 2.0, size.y)), Color("#20232b"));
	draw_line(Vector2(size.x / 2.0, 0), Vector2(size.x / 2.0, size.y), Color.WHITE, 2.0);
	
	var song_length = VocalManager.songLength * 1000.0;
	
	if song_length <= 0:
		return;
		
	for sec in range(SongData.player_section_notes.size()):
		for note in SongData.player_section_notes[sec]:
			var strumTime = note[0];
			var lane = int(note[1]);
			
			if lane < 4:
				lane += 4;
				
			draw_minimap_note(strumTime, lane, size.x / 8.0, song_length);
			
	for sec in range(SongData.opponent_section_notes.size()):
		for note in SongData.opponent_section_notes[sec]:
			var strumTime = note[0];
			var lane = int(note[1]);
			
			if lane > 3:
				lane -= 4;
				
			draw_minimap_note(strumTime, lane, size.x / 8.0, song_length);
			
	draw_rect(Rect2(0, (float(Conductor.getSongTime) / song_length) * size.y - 3, size.x, 6), Color("4bffff75"));
	
func draw_minimap_note(time, lane, lane_width, song_length):
	var x = lane * lane_width;
	var y = (float(time) / song_length) * size.y - 3;
	
	if y < 0 or y > size.y:
		return;
		
	draw_line(Vector2(x, y), Vector2(x + lane_width * 0.8, y), colors[int(lane)%4], 2.0);
	
func seek_song(mouse_y):
	Conductor.getSongTime = clampf(mouse_y / size.y, 0.0, 1.0) * VocalManager.songLength * 1000.0;
	queue_redraw();
	
func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
			seek_song(event.position.y);
			
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			seek_song(event.position.y);
			
func mouse_inside_map():
	return get_global_rect().has_point(get_global_mouse_position());
	
