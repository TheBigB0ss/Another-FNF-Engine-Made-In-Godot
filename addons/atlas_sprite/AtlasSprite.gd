@tool
class_name AtlasSprite extends Node2D

var atlas_texture:Texture2D;

var canvas_root:RID;

var spriteStuff = {};

@export_group("shader")

@export var atlas_shader:ShaderMaterial;

@export_group("animation path", "")
@export_dir var path = "":
	set(value):
		path = value;
		spriteStuff = {
			"sprite": "%s/spritemap1.png"%[path],
			"animation": "%s/Animation.json"%[path],
			"spriteMap": "%s/spritemap1.json"%[path]
		};
		reload();
		
@export_group("playback")
@export var frame = 0;
@export var loop = false:
	set(value):
		loop = value
		
		anim_looped[current_animation] = value;
		
		notify_property_list_changed();
		
@export var playing = true;
@export_range(0.1, 5.0, 0.001) var speed = 1.0;

@export_group("limits")
@export var limit = 0;
@export var start_frame = 0;

@export_group("transform")
@export var flip_h = false:
	set(value):
		flip_h = value;
		update_flip();
		
@export var flip_v = false:
	set(value):
		flip_v = value;
		update_flip();
		
@export var centered = true:
	set(value):
		centered = value;
		symbol_centered = false;
		if centered:
			center_symbols();
		else:
			symbol_position = Vector2.ZERO;
			set_symbols_position();
			
@export var symbol_offset = Vector2.ZERO:
	set(value):
		symbol_offset = value;
		set_symbols_position();
		
var atlas = {};
var animationData = {};
var spriteData = {};
var symbol_data = {};
var symbols_elements = {};
var symbols_info = {};

var animation_layers = [];

var symbol_total_frames_cache = {};

var current_animation = "";

var total_frames = 0;
var spriteZIndex = 0;

@export_group("set animation")
var animation = 0:
	set(value):
		animation = value;
		symbol_centered = false;
		if !animationList.is_empty():
			current_animation = animationList[animation];
			
			play(animationList[animation]);
			
			loop = get_animation_loop(current_animation);
			
@export var anim_looped = {};

@export var visible_symbols = {}:
	set(value):
		visible_symbols = value;
		update_symbol_visibility();
		
var hidden_layers = [];

var animationList = [];
var animationCache = {};

var symbol_centered = false;
var symbol_position = Vector2.ZERO;

signal animation_finished;
signal animation_change(anim);

var on_symbol_create:Callable:
	set(value):
		on_symbol_create = value;
		
		if on_symbol_create.is_valid():
			for symbol in symbol_data.values():
				on_symbol_create.call(symbol);
				
func _ready() -> void:
	canvas_root = RenderingServer.canvas_item_create();
	RenderingServer.canvas_item_set_parent(canvas_root, get_canvas_item());
	
func update_flip():
	scale.x = abs(scale.x) * (-1.0 if flip_h else 1.0);
	scale.y = abs(scale.y) * (-1.0 if flip_v else 1.0);
	
func reload():
	symbol_centered = false;
	symbol_position = Vector2.ZERO;
	symbol_offset = Vector2.ZERO;
	
	total_frames = 0;
	spriteZIndex = 0;
	
	clear_canvas();
	
	symbol_data.clear();
	animationData.clear();
	spriteData.clear();
	atlas.clear();
	visible_symbols.clear();
	
	symbol_total_frames_cache.clear();
	animationCache.clear();
	
	animationList.clear();
	animationList.append("NONE");
	
	for i in self.get_children():
		i.queue_free();
		self.remove_child(i);
		
	atlas_texture = load(spriteStuff["sprite"])
	
	animationData = getJsonData(spriteStuff["animation"]);
	spriteData = getJsonData(spriteStuff["spriteMap"]);
	
	for i in spriteData["ATLAS"]["SPRITES"]:
		var frameData = i["SPRITE"];
		var sprite_name = str(frameData["name"]);
		
		atlas[sprite_name] = {
			"sprite_rect": Rect2(frameData["x"], frameData["y"], frameData["w"], frameData["h"]),
			"sprite_rotated": frameData["rotated"]
		};
		
	for i in animationData["AN"]["TL"]["L"]:
		for fr in i.get("FR", []):
			total_frames = max(total_frames, fr["I"] + fr["DU"]);
			
			var animName = fr.get("N", "");
			if !animationList.has(animName) && animName != "":
				animationList.append(animName);
				
			if !anim_looped.has(animName):
				anim_looped[animName] = loop;
				
	animation_layers = animationData["AN"]["TL"]["L"].duplicate();
	animation_layers.reverse();
	
	for i in animationData.get("SD", {}).get("S", []):
		var symbol_name = str(i.get("SN", ""));
		
		if symbol_name.is_empty():
			continue;
			
		i["layers"] = i.get("TL", {}).get("L", []);
		for layer in i["layers"]:
			layer["name"] = layer.get("LN", "");
			layer["visible"] = true;
			layer["scale"] = Vector2.ONE;
			
		symbol_data[symbol_name] = i;
		
		if on_symbol_create.is_valid():
			on_symbol_create.call(i);
			
		if !visible_symbols.has(symbol_name):
			visible_symbols[symbol_name] = true;
			
	for symbol_name in symbol_data:
		var symbol = symbol_data[symbol_name];
		var total = 0;
		
		for layer in symbol.get("TL", {}).get("L", []):
			for fr in layer.get("FR", []):
				total = maxi(total, int(fr["I"]) + int(fr["DU"]));
				
		symbol_total_frames_cache[symbol_name] = total;
		
	for layer in animationData["AN"]["TL"]["L"]:
		for fr in layer.get("FR", []):
			var anim_name = fr.get("N", "");
			
			if anim_name.is_empty():
				continue;
				
			animationCache[anim_name] = {
				"start": int(fr["I"]),
				"end": int(fr["I"]) + int(fr["DU"]) - 1
			};
			
	notify_property_list_changed();
	
func draw_symbol(element, layer, index, elementTransform, key = " ", current_frame = frame, starter_frame = start_frame, inherited_color = Color.WHITE):
	var elementData = element.get("SI", element.get("ASI", {}));
	if elementData.is_empty():
		return;
		
	var blendId = int(elementData.get("B", 10));
	var symbolColor = inherited_color * set_symbol_color(elementData.get("C", null));
	
	var trans = Transform2D.IDENTITY;
	if elementData.has("M3D"):
		var m = elementData["M3D"];
		trans = Transform2D(
			Vector2(m[0], m[1]),
			Vector2(m[4], m[5]),
			Vector2(m[12], m[13])
		);
		
	elif elementData.has("MX"):
		var m = elementData["MX"];
		trans = Transform2D(
			Vector2(m[0], m[1]),
			Vector2(m[2], m[3]),
			Vector2(m[4], m[5])
		);
		
	var finalTrans = elementTransform*trans;
	
	if element.has("ASI"):
		var keyID = str(key, "/", layer, "/", index);
		create_sprite(elementData, keyID, index, elementTransform, blendId, symbolColor, str(animationData.get("AN", {}).get("SN", "")));
		
		return;
		
	var symbol_name = str(elementData.get("SN", ""));
	
	if symbol_name.is_empty():
		return
		
	var symbolID = symbol_data.get(symbol_name, {});
	var symbolTimeline = symbolID.get("TL", {});
	
	if symbolTimeline.is_empty():
		return;
		
	var keyID = str(key, "/", symbol_name, "/", layer, "/", index);
	
	var symbol_frame = int(elementData.get("FF", 0));
	var symbol_total_frames = symbol_total_frames_cache.get(symbol_name, 0);
	
	var ff = int(elementData.get("FF", 0));
	var loop_mode = elementData.get("LP", "SF");
	
	match loop_mode:
		"LP":
			symbol_frame = wrapi(ff + (current_frame - starter_frame), 0, symbol_total_frames);
		"PO":
			var last_frame = int(elementData.get("LF", symbol_total_frames - 1))
			symbol_frame = mini(ff + (current_frame - starter_frame),last_frame)
		"SF":
			symbol_frame = ff;
		_:
			symbol_frame = ff;
			
	var symbolLayers = symbolTimeline.get("L", []).duplicate();
	symbolLayers.reverse();
	
	for i in symbolLayers:
		if !i.get("visible", true):
			continue
			
		if hide_layer(str(i.get("LN", ""))):
			continue;
			
		var layerTrans = finalTrans.scaled_local(i.get("scale", Vector2.ONE));
		
		for fr in i.get("FR", []):
			var fr_start = int(fr["I"]);
			var fr_end = fr_start + int(fr["DU"]);
			
			if symbol_frame >= fr_start && symbol_frame < fr_end:
				var newId = 0;
				
				for e in fr.get("E", []):
					var data = e.get("SI", e.get("ASI"));
					if data.has("N"):
						create_sprite(data, keyID, newId, layerTrans, blendId, symbolColor, str(symbolID["SN"]));
						
					elif data.has("SN"):
						draw_symbol(e, layer, newId, layerTrans, keyID, symbol_frame, ff, symbolColor);
						
					newId += 1;
					
func create_sprite(data, keyID, index, spriteTransform, blendID = 0, color = null, symbol_name = ""):
	var id = "%s-%s-%d-%d"%[keyID, data["N"], index, spriteZIndex];
	
	var imgId = data["N"];
	var rect = atlas[imgId]["sprite_rect"];
	var rotated = atlas[imgId]["sprite_rotated"];
	
	var rid:RID;
	if !symbols_elements.has(id):
		rid = RenderingServer.canvas_item_create();
		RenderingServer.canvas_item_set_parent(rid, canvas_root);
		RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(Vector2.ZERO, rect.size), atlas_texture.get_rid(), rect);
		
		symbols_elements[id] = rid;
	else:
		rid = symbols_elements[id];
		
	RenderingServer.canvas_item_set_visible(rid, visible_symbols.get(symbol_name, true));
	
	var symbol_material = atlas_shader if atlas_shader != null else apply_blend(blendID);
	var symbol_color = set_symbol_color(color);
	
	RenderingServer.canvas_item_set_material(rid, symbol_material.get_rid() if symbol_material != null else RID())
	RenderingServer.canvas_item_set_modulate(rid, symbol_color)
	
	var trans = Transform2D.IDENTITY;
	if data.has("M3D"):
		var m = data["M3D"];
		trans = Transform2D(
			Vector2(m[0], m[1]),
			Vector2(m[4], m[5]),
			Vector2(m[12], m[13])
		);
		
	elif data.has("MX"):
		var m = data["MX"];
		trans = Transform2D(
			Vector2(m[0], m[1]),
			Vector2(m[2], m[3]),
			Vector2(m[4], m[5])
		);
		
	var finalTrans = spriteTransform * trans;
	
	if rotated:
		var rotatedTransform = Transform2D(deg_to_rad(-90.0),Vector2(0, rect.size.x));
		finalTrans = finalTrans * rotatedTransform;
		
	RenderingServer.canvas_item_set_transform(rid, finalTrans);
	RenderingServer.canvas_item_set_draw_index(rid, spriteZIndex);
	
	spriteZIndex += 1;
	
	symbols_info[id] = {
		"rect": Rect2(Vector2.ZERO, rect.size),
		"transform": finalTrans,
		"symbol_name": symbol_name
	};
	
func _process(delta: float) -> void:
	atlas_process(delta);
	
var timer = 0.0;
func atlas_process(delta: float) -> void:
	if animationData.is_empty():
		return;
		
	if playing:
		timer += delta * animationData["MD"]["FRT"] * speed;
		
		var max_frame = limit if limit > 0 else total_frames;
		
		if timer >= max_frame:
			animation_finished.emit();
			timer = start_frame if get_animation_loop(current_animation) else max_frame - 1;
			
		frame = int(timer);
		
	var looping = get_animation_loop(current_animation);
	var max_frame = limit if limit > 0 else total_frames;
	
	if max_frame <= 0:
		return;
		
	frame = wrapi(frame, 0, max_frame) if looping else clampi(frame, 0, max_frame - 1);
	
	spriteZIndex = 0;
	
	for id in symbols_elements:
		RenderingServer.canvas_item_set_visible(symbols_elements[id], false);
		
	symbols_info.clear();
	
	for i in range(animation_layers.size()):
		var layer = animation_layers[i];
		
		for fr in layer.get("FR", []):
			if frame >= fr["I"] && frame < fr["I"] + fr["DU"]:
				for id in fr.get("E", []).size():
					draw_symbol(fr["E"][id], i, id, Transform2D.IDENTITY, " ", frame, fr["I"]);
					
	update_symbol_visibility();
	
	if centered:
		center_symbols();
		
	elif symbol_position != Vector2.ZERO:
		symbol_position = Vector2.ZERO;
		set_symbols_position();
		
func getJsonData(data):
	var new_animationFile = FileAccess.open(data, FileAccess.READ);
	var jsonData = JSON.new();
	jsonData.parse(new_animationFile.get_as_text());
	new_animationFile.close();
	
	return jsonData.get_data();
	
func play(anim):
	if anim.is_empty() or anim == "NONE":
		start_frame = 0;
		timer = 0;
		frame = 0;
		limit = 0;
		
		symbol_centered = false;
		symbol_position = Vector2.ZERO;
		
		set_symbols_position();
		
		return;
		
	var anim_data = animationCache.get(anim);
	
	if anim_data == null:
		return;
		
	if centered:
		center_symbols();
		
	animation_change.emit(anim);
	
	current_animation = anim;
	loop = get_animation_loop(anim);
	
	symbol_centered = false;
	playing = true;
	
	start_frame = anim_data["start"];
	timer = float(start_frame);
	frame = start_frame;
	limit = anim_data["end"];
	
func hide_layer(layer):
	if hidden_layers == null:
		return false;
		
	for i in hidden_layers:
		if layer.begins_with(i):
			return true;
			
	return false;
	
func set_symbols_position():
	if !canvas_root.is_valid():
		return;
		
	RenderingServer.canvas_item_set_transform(canvas_root, Transform2D(0.0, symbol_position + symbol_offset));
	
func set_symbol_offset(value):
	symbol_offset = value;
	set_symbols_position();
	
func set_animation_loop(anim_name, value):
	anim_looped[anim_name] = value;
	
func get_animation_loop(anim):
	return anim_looped.get(anim, loop);
	
func get_rect():
	var rect = Rect2();
	var found = false;
	
	for i in symbols_info:
		if !visible_symbols.get(symbols_info[i]["symbol_name"], true):
			continue;
			
		var local_rect = symbols_info[i]["rect"];
		if !found:
			rect = local_rect;
			found = true;
		else:
			rect = rect.merge(local_rect);
			
	return rect if found else Rect2();
	
func get_local_rect():
	var rect = Rect2();
	var found = false;
	
	for i in symbols_info:
		if !visible_symbols.get(symbols_info[i]["symbol_name"], true):
			continue;
			
		var local_rect = symbols_info[i]["rect"];
		var points = [
			local_rect.position,
			Vector2(local_rect.end.x, local_rect.position.y),
			Vector2(local_rect.position.x, local_rect.end.y),
			local_rect.end
		];
		
		for j in points:
			j = symbols_info[i]["transform"] * j + (symbol_position + symbol_offset);
			
			if !found:
				rect = Rect2(j, Vector2.ZERO);
				found = true;
			else:
				rect = rect.expand(j);
				
	return rect;
	
func center_symbols():
	if symbol_centered:
		return;
		
	var rect = Rect2();
	var found = false;
	
	for i in symbols_info:
		if !visible_symbols.get(symbols_info[i]["symbol_name"], true):
			continue;
			
		var local_rect = symbols_info[i]["rect"];
		var points = [
			symbols_info[i]["transform"] * local_rect.position,
			symbols_info[i]["transform"] * Vector2(local_rect.end.x, local_rect.position.y),
			symbols_info[i]["transform"] * Vector2(local_rect.position.x, local_rect.end.y),
			symbols_info[i]["transform"] * local_rect.end
		];
		
		for j in points:
			if !found:
				rect = Rect2(j, Vector2.ZERO);
				found = true;
			else:
				rect = rect.expand(j);
				
	symbol_position = -rect.get_center() if found else Vector2.ZERO;
	
	set_symbols_position();
	
	symbol_centered = true;
	
var blend_materials = {};
const BLEND_SHADER = preload("res://addons/atlas_sprite/shaders/blends/blend_modes.gdshader");
func apply_blend(blend_id):
	if blend_id == 10:
		return null;
		
	if blend_materials.has(blend_id):
		return blend_materials[blend_id];
		
	var symbolMaterial = ShaderMaterial.new();
	symbolMaterial.shader = BLEND_SHADER;
	symbolMaterial.set_shader_parameter("blend_mode", blend_id);
	
	blend_materials[blend_id] = symbolMaterial;
	return symbolMaterial;
	
func set_symbol_color(color):
	if color is Color:
		return color;
		
	if color is Dictionary:
		return Color(
			float(color.get("RM", 1.0)),
			float(color.get("GM", 1.0)),
			float(color.get("BM", 1.0)),
			float(color.get("AM", 1.0))
		);
		
	if color is Array:
		return Color(
			float(color[0]),
			float(color[1]),
			float(color[2]),
			float(color[3])
		);
		
	return Color.WHITE;
	
func get_symbol_info(symbol_name, only_visible = false):
	for i in symbols_info:
		if symbols_info[i]["symbol_name"] != symbol_name:
			continue
			
		if only_visible && !visible_symbols.get(symbols_info[i]["symbol_name"]):
			continue;
			
		return {
			"symbol": symbols_elements[i],
			"symbol rect": symbols_info[i]["rect"],
			"symbol transform": symbols_info[i]["transform"],
			"symbol visible": visible_symbols.get(symbols_info[i]["symbol_name"])
		};
		
	return null;
	
func set_symbol_visible(symbol_name, value):
	visible_symbols[symbol_name] = value;
	update_symbol_visibility();
	
func get_layer(layer_name, symbol_name = ""):
	var layers = [];
	
	if symbol_name.is_empty():
		layers = animationData["AN"]["TL"]["L"];
	else:
		var symbolID = symbol_data.get(symbol_name, {});
		var symbolTimeline = symbolID.get("TL", {});
		layers = symbolTimeline.get("L", []);
		
	for newLayer in layers:
		if newLayer.get("LN", "") == layer_name:
			return newLayer;
			
	return {};
	
func update_symbol_visibility():
	for id in symbols_info:
		RenderingServer.canvas_item_set_visible(symbols_elements[id], visible_symbols.get(symbols_info[id]["symbol_name"], true));
		
func clear_canvas():
	for rid in symbols_elements.values():
		if rid.is_valid():
			RenderingServer.free_rid(rid);
			
	symbols_elements.clear();
	symbols_info.clear();
	
func _exit_tree():
	clear_canvas();
	if canvas_root.is_valid():
		RenderingServer.free_rid(canvas_root);
		
func _get_property_list():
	var properties: Array[Dictionary] = [];
	
	properties.append({
		"name": "animation",
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": ",".join(animationList),
		"usage": PROPERTY_USAGE_DEFAULT
	});
	
	return properties;
