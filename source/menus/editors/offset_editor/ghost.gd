extends Node2D

@export var mainScene: Node2D;

var animList = [];

func create_ghost_anim(ID = 0):
	for i in get_children():
		remove_child(i);
		i.queue_free();
		
	var ghost_character = load("res://source/characters/characters_scenes/%s.tscn"%[mainScene.character_list[ID]]).instantiate();
	ghost_character.position = mainScene.characterGrp.position;
	ghost_character.modulate.a = 0.4;
	add_child(ghost_character);
	
	#if mainScene.characterGrp.get_child(0).character is AnimatedSprite2D or mainScene.characterGrp.get_child(0).character is SparrowCharacter or mainScene.characterGrp.get_child(0).character is DeadSparrowCharacter:
	#	ghost_character.character.offset = mainScene.characterGrp.get_child(0).character.offset;
	#elif mainScene.characterGrp.get_child(0).character is Sprite2D or mainScene.characterGrp.get_child(0).character is AtlasCharacter or mainScene.characterGrp.get_child(0).character is DeadAtlasCharacter:
	#	ghost_character.character.position = mainScene.characterGrp.get_child(0).character.position;
	
func set_ghost_pose(pose_name):
	if get_child_count() == 0:
		return;
		
	var sprite = get_child(0).character;
	
	if sprite is Sprite2D:
		get_child(0).character_anim.play(pose_name);
		get_child(0).character_anim.pause();
		
	elif sprite is AnimatedSprite2D:
		sprite.play(pose_name);
		sprite.pause();
		
	elif sprite is AtlasCharacter or sprite is SparrowCharacter or sprite is DeadAtlasCharacter or sprite is DeadSparrowCharacter:
		sprite.play(pose_name);
		sprite.playing = false;
		sprite.queue_redraw();
		
	if sprite is AnimatedSprite2D or sprite is SparrowCharacter or sprite is DeadSparrowCharacter:
		get_child(0).character.offset = sprite.offset
		
	elif sprite is Sprite2D or sprite is AtlasCharacter or sprite is DeadAtlasCharacter:
		get_child(0).character.position = sprite.position;
