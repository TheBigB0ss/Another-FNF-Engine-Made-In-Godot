@tool
extends Control

var timeline_width = 0.0;

const TRACK_AMOUNT = 2;

var camera_position = Vector2.ZERO;
var camera_zoom = 1.0;

@onready var camEvents = $cam_events;
@onready var zoomEvents = $zoom_events;

func _notification(what):
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
		
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		
	queue_redraw();
	
func _draw() -> void:
	if Engine.is_editor_hint():
		return;
		
	draw_rect(Rect2(Vector2.ZERO, size), Color("#20232b"));
	draw_rect(Rect2(0, 0, size.x, 25.0), Color("#303541"));
	
	for i in range(TRACK_AMOUNT):
		var y = 25.0 + i * 40.0;
		
		draw_rect(
			Rect2(
				0,
				y,
				size.x,
				40.0
			),
			Color("#252932")
		);
		
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#454b59"));
		draw_line(Vector2(0, y + 40.0), Vector2(size.x, y + 40.0), Color("#454b59"));
		
	var first_index = 0;
	var last_index = 0;
	
	var last_change = [0, 0.0, SongData.songBpm];
	
	for change in Conductor.bpmChangeMap:
		if position_to_time(maxf(get_timeline_offset(), 0.0)) >= change[1]:
			last_change = change;
		else:
			break;
			
	first_index = int(last_change[0] + floor((position_to_time(maxf(get_timeline_offset(), 0.0)) - last_change[1]) / (60000.0 / (last_change[2] * 4.0))));
	
	last_change = [0, 0.0, SongData.songBpm];
	for change in Conductor.bpmChangeMap:
		if position_to_time(size.x) >= change[1]:
			last_change = change;
		else:
			break;
			
	last_index = int(last_change[0] + ceil((position_to_time(size.x) - last_change[1]) / (60000.0 / (last_change[2] * 4.0))));
	
	var grid_end_y = 25.0 + TRACK_AMOUNT * 40.0;
	
	for i in range(first_index, last_index + 1):
		var bpm_change = [0, 0.0, SongData.songBpm];
		
		for change in Conductor.bpmChangeMap:
			if i >= change[0]:
				bpm_change = change;
			else:
				break;
				
		var crochet = (60.0 / float(bpm_change[2])) * 1000.0;
		var step_crochet = crochet / 4.0;
		
		var time = bpm_change[1] + (i - bpm_change[0]) * step_crochet;
		var x = time_to_position(time);
		
		if x < 0.0 or x > size.x:
			continue;
			
		var color = Color("#353b47");
		
		if i % 16 == 0:
			color = Color.DARK_TURQUOISE;
		elif i % 4 == 0:
			color = Color.INDIAN_RED;
			
		draw_line(
			Vector2(x, 25.0),
			Vector2(x, grid_end_y),
			color,
			2.0
		);
		
	var totalPos = 0.0;
	var curBPM = SongData.songBpm;
	
	var font = preload("res://assets/fonts/vcr.ttf");
	
	for i in range(SongData.songSections.size()):
		if SongData.songSections[i]["changeBPM"]:
			curBPM = SongData.songSections[i]["bpm"];
			
		var sectionLength = SongData.songSections[i]["lengthInSteps"];
		var sectionDuration = ((60.0 / curBPM) * 1000.0 / 4.0) * sectionLength;
		
		if totalPos + sectionDuration < position_to_time(0.0):
			totalPos += sectionDuration;
			continue;
			
		if totalPos > position_to_time(size.x):
			break;
			
		var x = time_to_position(totalPos);
		
		if x >= 0.0 && x <= size.x:
			var label = str(i);
			var text_width = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x;
			
			draw_string(
				font,
				Vector2(x - text_width / 2.0, 17.0),
				label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
				Color.WHITE
			);
			
		totalPos += sectionDuration;
		
	draw_line(Vector2(size.x / 2.0, 25.0), Vector2(size.x / 2.0, grid_end_y), Color("#ff5555"), 2.0);
	
func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				zoom_timeline(1.1, event.position);
				
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				zoom_timeline(1.0 / 1.1, event.position);
				
		#if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
			#seek_song(event.position.x);
			#
		#if event is InputEventMouseMotion:
			#if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				#seek_song(event.position.x);
				#
#func seek_song(mouse_x):
	#Conductor.getSongTime = maxf(position_to_time(mouse_x), 0.0);
	#queue_redraw();
	
func zoom_timeline(factor, mouse_position):
	camera_zoom = clampf(camera_zoom * factor, 0.2, 5.0);
	camera_position.x = (mouse_position.x - size.x / 2.0 - ((position_to_time(mouse_position.x) - Conductor.getSongTime) / 1000.0) * 100.0 * camera_zoom);
	
	queue_redraw();
	
func get_track():
	var mouse_y = get_local_mouse_position().y;
	
	if mouse_y < 25.0:
		return -1;
		
	var track = int((mouse_y - 25.0) / 40.0);
	
	if track >= TRACK_AMOUNT:
		return -1;
		
	return track;
	
func get_timeline_offset():
	return (size.x / 2.0 - (Conductor.getSongTime / 1000.0) * 100.0 * camera_zoom + camera_position.x);
	
func position_to_time(val):
	return ((val - get_timeline_offset()) / (100.0 * camera_zoom)) * 1000.0;
	
func time_to_position(val):
	return ((val / 1000.0) * 100.0 * camera_zoom + get_timeline_offset());
	
func get_track_y(track):
	return global_position.y + 25.0 + track * 40.0 + 20.0;
	
func mouse_inside():
	return get_global_mouse_position().x >= get_timeline_offset() && get_global_mouse_position().x <= get_timeline_offset() + timeline_width;
	
