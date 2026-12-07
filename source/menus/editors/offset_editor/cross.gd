extends Node2D

@export var mainScene: Node2D;

var cross_size = Vector2(60, 20);

var preview_size = Vector2(1280, 720);

var show_camera_preview = true;
var show_camera_line = true;

func _draw():
	if mainScene.characterGrp.get_child_count() == 0:
		return;
		
	var character = mainScene.characterGrp.get_child(0).character;
	var start_global = character.global_position;
	
	if character is AnimatedSprite2D or character is SparrowCharacter or character is DeadSparrowCharacter:
		start_global = character.global_transform * character.offset;
		
	elif character is AtlasCharacter or character is DeadAtlasCharacter:
		start_global = character.global_position;
		
	if show_camera_line:
		draw_line(to_local(start_global), to_local(mainScene.cross_position.global_position), Color.CYAN, 6.0, true);
		
	draw_set_transform(to_local(mainScene.cross_position.global_position));
	
	draw_rect(Rect2(-cross_size / 2.0, cross_size), Color.WHITE);
	draw_rect(Rect2(-Vector2(cross_size.y, cross_size.x) / 2.0, Vector2(cross_size.y, cross_size.x)), Color.GHOST_WHITE);
	
	draw_set_transform(Vector2.ZERO);
	
	if show_camera_preview:
		draw_rect(Rect2(to_local(mainScene.cross_position.global_position) - preview_size / 2.0, preview_size), Color(0.513, 0.908, 1.0, 0.3));
		draw_rect(Rect2(to_local(mainScene.cross_position.global_position) - preview_size / 2.0, preview_size), Color(0.307, 0.711, 0.805, 0.5), false, 2.0);
		
func _process(_delta: float) -> void:
	queue_redraw();
	
