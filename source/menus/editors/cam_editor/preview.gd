class_name TweenPreview extends Control

var easing_type
var easing_direction

var preview_progress = 0.0:
	set(value):
		preview_progress = clampf(value, 0.0, 1.0);
		queue_redraw();
		
func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color("1a1a1aff"));
	
	if easing_type != null or easing_direction != null:
		var points = PackedVector2Array();
		for i in range(101):
			var t = float(i) / 100.0;
			
			var value = CamTween.ease_value(t, CamTween.get_ease_name(easing_type, easing_direction));
			
			if value == null:
				value = t;
				
			var point = Vector2(t * (size.x - 32.0), size.y - float(value) * size.y);
			points.append(point);
			
		draw_polyline(points, Color.WHITE, 2.0, true);
		
	draw_rect(Rect2(size.x - 12.0, 0, 12, size.y), Color("#292929"));
	
	if easing_type != null or easing_direction != null:
		var t = preview_progress;
		var value = CamTween.ease_value(t, CamTween.get_ease_name(easing_type, easing_direction));
		
		if value == null:
			value = t;
			
		draw_circle(Vector2(size.x - 12.0 + 6.0, size.y * (1.0 - float(value))), 3.0, Color.WHITE_SMOKE);
		
func play_preview():
	var tween = create_tween();
	
	preview_progress = 0.0;
	queue_redraw();
	
	tween.tween_method(
		func(value):
			preview_progress = value
			queue_redraw(),
		0.0,
		1.0,
		1.0
	);
	
