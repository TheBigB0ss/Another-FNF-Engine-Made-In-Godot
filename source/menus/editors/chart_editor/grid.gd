extends Node2D

var GRID_SIZE = 40;
var grid_Y_size = 40;

var keyAmount = 5;
var tileSize = 32;

var tiles = 0;

@export var mainScene:Node2D;
@export var camera:Camera2D;

var font = preload("res://assets/fonts/vcr.ttf");

var last_section = -1;
var section_text = "";

var start_row = 0.0;
var end_row = 0.0;

func _process(_delta):
	queue_redraw();
	
func _redraw_grid(new_tile):
	GRID_SIZE = 40;
	tiles = new_tile;
	queue_redraw();
	
func _draw():
	if camera == null or mainScene == null:
		return;
		
	var grid_width = GRID_SIZE * tiles;
	var viewport_size = get_viewport_rect().size;
	
	var start_y = floori((camera.global_position.y - viewport_size.y * 0.5 - GRID_SIZE * 4) / GRID_SIZE) * GRID_SIZE;
	var end_y = ceili((camera.global_position.y + viewport_size.y * 0.5 + GRID_SIZE * 4) / GRID_SIZE) * GRID_SIZE;
	
	if mainScene.curSection == 0:
		start_y = maxi(0, start_y);
		
	start_row = floori(float(start_y) / GRID_SIZE);
	end_row = ceili(float(end_y) / GRID_SIZE);
	
	for i in range(start_row, end_row + 1):
		var y = i * GRID_SIZE;
		
		if y + GRID_SIZE < start_y || y > end_y:
			continue;
			
		for j in range(tiles):
			var color = Color(0.20, 0.20, 0.20) if (i + j) % 2 == 0 else Color(0.12, 0.12, 0.12);
			draw_rect(Rect2(j * GRID_SIZE, y, GRID_SIZE, GRID_SIZE), color);
			
		if i % 16 == 0:
			draw_line(Vector2(0, y), Vector2(grid_width, y), Color.DARK_TURQUOISE, 3.0)
			draw_section_label(y)
			
		elif i % 4 == 0:
			draw_line(Vector2(0, y), Vector2(grid_width, y), Color.INDIAN_RED, 3.0)
			
	draw_line(Vector2(tileSize * keyAmount, start_y), Vector2(tileSize * keyAmount, end_y), Color.BLACK, 3.0);
	
	if tiles > 8:
		draw_line(Vector2(tileSize * keyAmount * 2, start_y), Vector2(tileSize * keyAmount * 2, end_y), Color.BLACK, 3.0);
		
func draw_section_label(y):
	var section_height = GRID_SIZE * 16;
	var section_index = mainScene.curSection + floori(float(y) / section_height);
	
	var label_position = Vector2(GRID_SIZE * tiles + 12, y);
	var label_rect = Rect2(
		label_position,
		Vector2(42, 30)
	);
	
	draw_rect(label_rect, Color(0.12, 0.12, 0.16, 0.9));
	draw_rect(label_rect, Color(0.4, 0.4, 0.45, 0.8), false, 1.0);
	
	draw_string(font, label_position + Vector2(9, 21), "%02d" % [section_index], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE);
	
func mouse_inside_grid():
	if camera == null:
		return false;
		
	var mouse = get_local_mouse_position();
	
	return (
		mouse.x >= 0.0 &&
		mouse.y >= start_row * GRID_SIZE &&
		mouse.x < GRID_SIZE * tiles &&
		mouse.y < end_row * GRID_SIZE
	);
	
func get_side():
	var column = int(get_local_mouse_position().x / GRID_SIZE);
	return int(column / 4);
	
