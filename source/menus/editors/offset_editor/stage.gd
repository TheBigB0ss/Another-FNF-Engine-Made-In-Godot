extends Control

@export var cell_size = 160.0;

func _ready() -> void:
	scale = Vector2.ONE;
	queue_redraw();
	
func _draw() -> void:
	var columns = ceili(size.x / cell_size);
	var rows = ceili(size.y / cell_size);
	
	for y in range(rows):
		for x in range(columns):
			var rect = Rect2(
				Vector2(x, y) * cell_size,
				Vector2(cell_size, cell_size)
			);
			draw_rect(rect, Color(0.852, 0.852, 0.852, 1.0) if (x + y) % 2 == 0 else Color.GRAY);
			
