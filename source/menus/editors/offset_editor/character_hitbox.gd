extends Node2D

var rect = Rect2();

func _draw():
	draw_rect(rect, Color(0.0, 0.978, 0.043, 1.0), false, 3.0);
	
func update_hitbox(character):
	var spr = character.character;
	
	if spr is AnimatedSprite2D or spr is Sprite2D:
		var texture:Texture2D;
		
		if spr is AnimatedSprite2D:
			texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame);
		else:
			texture = spr.texture;
			
		if texture == null:
			return;
			
		var size = texture.get_size();
		rect = Rect2(-size / 2.0, size);
		
		if spr is AnimatedSprite2D:
			rect.position += spr.offset;
			
	elif spr is SparrowCharacter or spr is DeadSparrowCharacter or spr is AtlasCharacter or spr is DeadAtlasCharacter:
		rect = spr.get_local_rect();
		
	global_position = spr.global_position;
	scale = spr.global_scale;
	
	queue_redraw();
	
func mouse_inside():
	return rect.has_point(get_local_mouse_position());
	
