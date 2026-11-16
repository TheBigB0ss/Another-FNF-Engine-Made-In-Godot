class_name SelectionBox extends Node2D

var selectionRect = Rect2();
var mouseBoxPos = Vector2.ZERO;
var isHolding = false;

var can_use = true;

func _draw() -> void:
	if !isHolding:
		return;
		
	if !can_use:
		return;
		
	draw_rect(selectionRect, Color(0.513, 0.908, 1.0, 0.3));
	draw_rect(selectionRect, Color(0.307, 0.711, 0.805, 0.5), false, 2.0);
	
func _input(ev):
	if ev is InputEventMouseMotion:
		if isHolding && can_use:
			selectionRect = Rect2(
				min(mouseBoxPos.x, to_local(get_global_mouse_position()).x),
				min(mouseBoxPos.y, to_local(get_global_mouse_position()).y),
				max(mouseBoxPos.x, to_local(get_global_mouse_position()).x) - min(mouseBoxPos.x, to_local(get_global_mouse_position()).x),
				max(mouseBoxPos.y, to_local(get_global_mouse_position()).y) - min(mouseBoxPos.y, to_local(get_global_mouse_position()).y)
			);
			
			queue_redraw();
			
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				isHolding = true;
				mouseBoxPos = to_local(get_global_mouse_position());
				queue_redraw();
			else:
				isHolding = false;
				selectionRect = Rect2();
				queue_redraw();
				
func obj_inside_block(obj):
	if !is_instance_valid(obj):
		return false;
		
	var texture = null;
	
	if obj is AnimatedSprite2D:
		if obj.sprite_frames == null:
			return false;
			
		texture = obj.sprite_frames.get_frame_texture(obj.animation, obj.frame);
	elif obj is Sprite2D:
		texture = obj.texture;
		
	if texture == null:
		return false;
		
	var obj_rect = Rect2(-texture.get_size() / 2.0, texture.get_size())
	
	if obj is Sprite2D or obj is AnimatedSprite2D:
		if !obj.centered:
			obj_rect.position = Vector2.ZERO;
			
	var obj_transform = global_transform.affine_inverse() * obj.global_transform;
	obj_rect = obj_transform * obj_rect;
	
	return selectionRect.intersects(obj_rect);
	
