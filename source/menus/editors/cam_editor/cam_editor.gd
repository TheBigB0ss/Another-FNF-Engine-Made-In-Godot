extends Node2D

@onready var stageGrp = $stage;

var bf = Character.new();
var gf = Character.new();
var dad = Character.new();

@onready var voices = $'chart_voices';
@onready var inst = $'chart_inst';

var snap = 1;

var timeline_width = 0.0;
var isPlaying = false;

enum TRACK_ID{
	CAMERA = 0,
	ZOOM = 1,
	INVALID = 2
};
var curTrack = TRACK_ID.INVALID;

var camera_events = [];
var zoom_events = [];

var camsArray = [];
var zoomsArray = [];

var camEventsToDelete = [];
var zoomEventsToDelete = [];

@onready var hud = $CanvasLayer;

@onready var camEaseOpts = $CanvasLayer/camTab/cameraWindow/ease_options;
@onready var zoomEaseOpts = $CanvasLayer/camTab/zoomWindow/ease_options;
@onready var camEaseDirection = $CanvasLayer/camTab/cameraWindow/ease_dir_options;
@onready var zoomEaseDirection = $CanvasLayer/camTab/zoomWindow/ease_dir_options;

@onready var presetPosition = $CanvasLayer/camTab/cameraWindow/position;

@onready var timeLine = $CanvasLayer/timeLine;
@onready var selectionBox = $CanvasLayer/selectionBox;
@onready var positionCross = $cross;

@onready var camGrp = $CanvasLayer/timeLine/cam_events;
@onready var zoomGrp = $CanvasLayer/timeLine/zoom_events;

@onready var camera = $Camera2D;

@onready var timeBar = $CanvasLayer/infos/BarSlider;
@onready var chart_info = $CanvasLayer/infos/timeText;

@onready var events = $EventLoader;

var curselected_cam_event = null;
var curselected_zoom_event = null;

func _ready() -> void:
	MusicManager.stop();
	Discord.update_discord_info("camera editor", "Is in menus");
	
	Conductor.new_beat.connect(beat_hit);
	Conductor.new_step.connect(step_hit);
	
	for i in ["", "bf", "dad", "gf"]:
		presetPosition.add_item(i);
		
	for i in ["In", "Out", "InOut"]:
		zoomEaseDirection.add_item(i);
		camEaseDirection.add_item(i);
		
	camEaseDirection.select(2);
	zoomEaseDirection.select(2);
	
	for i in CamTween.EASES:
		camEaseOpts.add_item(i);
		zoomEaseOpts.add_item(i);
		
	if !SongData.week_songs.is_empty() && SongData.isPlaying:
		%song_name.text = SongData.week_songs[0];
		reload_scene(SongData.week_songs[0]);
		
	timeBar.value_changed.connect(_on_timebar_value_changed);
	
	zoomEaseOpts.item_selected.connect(func(_index): $CanvasLayer/camTab/zoomWindow/preview.play_preview());
	zoomEaseDirection.item_selected.connect(func(_index):$CanvasLayer/camTab/zoomWindow/preview.play_preview());
	
	camEaseOpts.item_selected.connect(func(_index): $CanvasLayer/camTab/cameraWindow/preview.play_preview());
	camEaseDirection.item_selected.connect(func(_index): $CanvasLayer/camTab/cameraWindow/preview.play_preview());
	
	for i in [camEaseOpts, zoomEaseOpts, zoomEaseDirection, camEaseDirection]:
		i.fit_to_longest_item = false;
		
func play_song():
	isPlaying = !isPlaying;
	inst.stream_paused = !isPlaying;
	voices.stream_paused = !isPlaying;
	
func delete_event(event, list):
	list.erase(event);
	#list = list.filter(func(event): return int(event["strumTime"]) != int(strumtime));
	
func _input(ev):
	if !ev is InputEventKey or !ev.pressed:
		return;
		
	if ev.keycode == KEY_ESCAPE:
		Global.update_cursor("default");
		
		if !SongData.isPlaying:
			MusicManager._play_song("freakyMenu", "music", true);
			Global.changeScene("menus/main_menu/MainMenu", true, false);
		else:
			Global.changeScene("gameplay/PlayState", true, false);
			
		return;
		
	if ev.keycode == KEY_DELETE:
		delete_selected_events();
		return;
		
	if ev.echo:
		match ev.keycode:
			KEY_UP:
				camera.offset.y -= 20;
			KEY_DOWN:
				camera.offset.y += 20;
			KEY_RIGHT:
				camera.offset.x += 20;
			KEY_LEFT:
				camera.offset.x -= 20;
				
		return;
		
	if ev.keycode == KEY_SPACE:
		play_song();
		
func delete_selected_events():
	for i in zoomEventsToDelete:
		if i == null:
			continue;
			
		if i == curselected_zoom_event:
			curselected_zoom_event = null;
			
		delete_event(i, zoom_events);
		
	for i in camEventsToDelete:
		if i == null:
			continue;
			
		if i == curselected_cam_event:
			curselected_cam_event = null;
			
		delete_event(i, camera_events);
		
	zoomEventsToDelete.clear();
	camEventsToDelete.clear();
	
	load_events();
	
var current_stage = null;

func reload_scene(song_name):
	reset_characters();
	
	Conductor.reset();
	
	isPlaying = false;
	Conductor.getSongTime = 0.0;
	
	camera_events.clear();
	zoom_events.clear();
	
	SongData.song = song_name.to_lower();
	SongData.loadJson(song_name, "");
	
	SongData.loadStageJson(SongData.stage);
	reload_stage();
	init_characters();
	
	load_camera_events(song_name);
	
	events.reload_events();
	camera.zoom = SongData.stageZoom;
	
	load_song(song_name);
	load_events();
	
func load_camera_events(song_name):
	var file = FileAccess.open("res://assets/songs/%s/chart/camera_events.json"%[song_name], FileAccess.READ);
	
	if file == null:
		%default_cam.button_pressed = true;
		%default_zoom.button_pressed = true;
		
		return;
		
	var content = file.get_as_text();
	file.close();
	
	var json = JSON.new();
	
	if json.parse(content) != OK:
		return;
		
	var data = json.data;
	
	if data.has("camera events") or data.has("zoom events"):
		camera_events = data.get("camera events", []);
		zoom_events = data.get("zoom events", []);
		
		%default_cam.button_pressed = data.get("ignore default cams events", false);
		%default_zoom.button_pressed = data.get("ignore default zooms events", false);
		
	elif data.has("events"):
		%default_cam.button_pressed = false;
		%default_zoom.button_pressed = false;
		
		for event in data["events"]:
			convert_fnf_event(event);
			
	camera_events.sort_custom(func(a, b): return a["strumTime"] < b["strumTime"]);
	zoom_events.sort_custom(func(a, b): return a["strumTime"] < b["strumTime"]);
	
func reload_stage():
	if is_instance_valid(current_stage):
		current_stage.queue_free();
		current_stage = null;
		
	var stage = load("res://source/stages/%s/%s.tscn"%[SongData.stage, SongData.stage]);
	
	if stage == null:
		return;
		
	current_stage = stage.instantiate();
	
	if current_stage == null:
		return;
		
	stageGrp.add_child(current_stage);
	
	if current_stage is Stage:
		current_stage.init_game(self);
		
func init_characters() -> void:
	bf = bf.init_character(self, SongData.player1StagePosition, SongData.player1Zindex, SongData.player1, 4);
	dad = dad.init_character(self, SongData.gfStagePosition if SongData.player2 == "gf" else SongData.player2StagePosition, SongData.player2Zindex, SongData.player2, 3);
	gf = gf.init_character(self, SongData.gfStagePosition, SongData.gfZindex, SongData.gfPlayer, 1);
	
	if is_instance_valid(bf):
		bf.update_character_side(true);
		
	if is_instance_valid(dad):
		dad.update_character_side(false);
		
	if is_instance_valid(dad):
		var target = dad.global_position + Vector2(
			dad.camera_pos[0],
			dad.camera_pos[1]
		);
		
		camera.global_position = target;
		positionCross.global_position = target;
		
func load_song(songName):
	VocalManager.load_audio(songName, '', inst, voices);
	
	inst.play(0.0);
	voices.play(0.0);
	
	inst.stream_paused = true;
	voices.stream_paused = true;
	
	timeLine.timeline_width = VocalManager.songLength * 100;
	timeLine.queue_redraw();
	
	timeBar.newMinVal = 0;
	timeBar.newMaxVal = VocalManager.songLength * 1000;
	
func update_events_position(grp, list):
	var id = 0;
	for i in grp.get_children():
		if id >= list.size():
			break;
			
		var event = list[id];
		var start_x = timeLine.time_to_position(event["strumTime"]);
		
		if i is Panel:
			var end_x = timeLine.time_to_position(event["strumTime"] + event["duration"])
			i.position.x = start_x;
			i.size.x = end_x - start_x;
		else:
			i.position.x = start_x;
			id += 1;
			
func update_song(scroll):
	if scroll == 0:
		return;
		
	isPlaying = false;
	
	Conductor.getSongTime += 70.0 * scroll;
	
	var song_duration = VocalManager.songLength * 1000.0;
	
	Conductor.getSongTime = clampf(Conductor.getSongTime,0.0,song_duration);
	
	inst.seek(Conductor.getSongTime / 1000.0);
	voices.seek(Conductor.getSongTime / 1000.0);
	
	inst.stream_paused = true;
	voices.stream_paused = true;
	
var last_song_seek = 0.0;
var last_timebar_value = 0.0;

func update_audio_sync():
	if !isPlaying:
		return;
		
	var current_time = Conductor.getSongTime / 1000.0;
	if abs(inst.get_playback_position() - current_time) > 0.03:
		var time = Time.get_ticks_msec();
		
		if time - last_song_seek > 500:
			inst.seek(current_time);
			voices.seek(current_time);
			last_song_seek = time;
			
var resizing_cam_event = false;
var resizing_zoom_event = false;
func _process(delta: float) -> void:
	$CanvasLayer/camTab/cameraWindow/preview.easing_type = get_list_cur_item(camEaseOpts);
	$CanvasLayer/camTab/cameraWindow/preview.easing_direction = get_list_cur_item(camEaseDirection);
	
	$CanvasLayer/camTab/zoomWindow/preview.easing_type = get_list_cur_item(zoomEaseOpts);
	$CanvasLayer/camTab/zoomWindow/preview.easing_direction = get_list_cur_item(zoomEaseDirection);
	
	if isPlaying:
		Conductor.getSongTime += delta * 1000.0;
		update_audio_sync();
		
	update_events_position(camGrp, camera_events);
	update_events_position(zoomGrp, zoom_events);
	
	selectionBox.can_use = !get_viewport().gui_get_hovered_control() is BarSlider;
	
	if %default_zoom.button_pressed && SongData.stageZoom != Vector2.ZERO:
		camera.zoom = lerp(camera.zoom, SongData.stageZoom, 1.0 - exp(-8.0 * delta));
		
	if isPlaying:
		selectionBox.selectionRect = Rect2();
		camera.offset = camera.offset.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta));
		positionCross.global_position = positionCross.global_position.lerp(camera.global_position, 1.0 - exp(-8.0 * delta));
		
	elif Input.is_action_pressed("mouse_right_click"):
		positionCross.global_position = get_global_mouse_position();
		%x_value.value = positionCross.global_position.x;
		%y_value.value = positionCross.global_position.y;
		
	resizing_cam_event = update_event_resize(curselected_cam_event, camsArray, resizing_cam_event);
	resizing_zoom_event = update_event_resize(curselected_zoom_event, zoomsArray, resizing_zoom_event);
	
	if !is_instance_valid(inst) or inst.stream == null:
		return;
		
	var song_duration = VocalManager.songLength * 1000.0;
	if song_duration > 0.0:
		Conductor.getSongTime = wrapf(Conductor.getSongTime, 0.0, song_duration);
		
	var current = maxf(Conductor.getSongTime / 1000.0, 0.0);
	
	chart_info.text = "  Section: %s      Step: %s      Beat: %s                                                                                                                                                   %d:%02d / %d:%02d        BPM: %s" % [
		Conductor.curSection,
		Conductor.curStep,
		Conductor.curBeat,
		int(current) / 60,
		int(current) % 60,
		int(VocalManager.songLength) / 60,
		int(VocalManager.songLength) % 60,
		Conductor.get_section_bpm(Conductor.curSection)
	];
	
	match timeLine.get_track():
		0:
			curTrack = TRACK_ID.CAMERA;
		1:
			curTrack = TRACK_ID.ZOOM;
		_:
			curTrack = TRACK_ID.INVALID;
			
	timeBar.value = Conductor.getSongTime;
	
	if Input.is_action_just_pressed("mouse_click") && curTrack != TRACK_ID.INVALID && timeLine.mouse_inside():
		var strumTime = timeLine.position_to_time(timeLine.get_local_mouse_position().x);
		strumTime = snap_convert(strumTime, snap);
		
		match curTrack:
			TRACK_ID.CAMERA:
				var newPosition = Vector2.ZERO;
				var newTarget = null;
				match presetPosition.get_selected():
					0:
						newPosition = Vector2(
							%x_value.value, 
							%y_value.value
						);
					1:
						newTarget = bf;
					2:
						newTarget = dad;
					3:
						newTarget = gf;
						
				if presetPosition.get_selected() != 0:
					newPosition = newTarget.global_position + Vector2(
						newTarget.camera_pos[0],
						newTarget.camera_pos[1]
					);
					
				curselected_cam_event = add_event(camera_events, {
					"strumTime": strumTime,
					"targetX": newPosition.x,
					"targetY": newPosition.y,
					"duration": %duration.value,
					"easing": CamTween.EASES[camEaseOpts.selected]
				});
				
			TRACK_ID.ZOOM:
				curselected_zoom_event = add_event(zoom_events, {
					"strumTime": strumTime,
					"target": %zoomValue.value,
					"duration": %zoomDuration.value,
					"easing": CamTween.EASES[zoomEaseOpts.selected]
				});
				
		load_events();
		
	if Input.is_action_pressed("input_A"):
		update_song(-1);
		
	if Input.is_action_pressed("input_D"):
		update_song(1);
		
	update_event_selection(zoomsArray, zoomEventsToDelete);
	update_event_selection(camsArray, camEventsToDelete);
	
	if selectionBox.selectionRect != Rect2():
		Global.update_cursor("crosshair");
	else:
		Global.update_cursor("pointer" if curTrack != TRACK_ID.INVALID && timeLine.mouse_inside() else "default");
		
	play_character_anim(SongData.playerNotes, bf);
	play_character_anim(SongData.opponentNotes, dad);
	
	update_cam_event();
	update_zoom_event();
	
func update_event_resize(event, icons, is_resizing):
	if Input.is_action_just_released("mouse_right_click"):
		return false;
		
	if event == null:
		return false;
		
	for icon in icons:
		if !is_instance_valid(icon):
			continue;
			
		if icon.get_meta("event") != event:
			continue;
			
		if mouse_inside(icon) && Input.is_action_just_pressed("mouse_right_click"):
			is_resizing = true;
			
		if is_resizing && Input.is_action_pressed("mouse_right_click"):
			var mouse_x = timeLine.get_local_mouse_position().x;
			event["duration"] = maxf(timeLine.position_to_time(mouse_x) - event["strumTime"], 0.0);
			
			load_events();
			
		break;
		
	return is_resizing;
	
func update_event_selection(list, deleteList):
	if $FileDialog.visible:
		return;
		
	for i in list:
		if !is_instance_valid(i):
			continue;
			
		var event = i.get_meta("event");
		if selectionBox.obj_inside_block(i):
			i.modulate = Color(0.151, 0.574, 1.0);
			
			if !deleteList.has(event):
				deleteList.append(event);
				
		elif selectionBox.selectionRect != Rect2():
			i.modulate = Color.WHITE;
			deleteList.erase(event);
			
var start_zoom = Vector2.ZERO;
var start_pos = Vector2.ZERO;

var cur_cam_event_index = -1;
var cur_zoom_event_index = -1;
func update_cam_event():
	var id = -1;
	
	for index in camera_events.size():
		var event = camera_events[index];
		var strumTime = float(event["strumTime"]);
		var duration = float(event["duration"]);
		
		if duration <= 0.0:
			if Conductor.getSongTime >= strumTime:
				camera.global_position = Vector2(
					event["targetX"],
					event["targetY"]
				);
				
			continue;
			
		if Conductor.getSongTime < strumTime:
			continue;
			
		if Conductor.getSongTime >= strumTime + duration:
			continue;
			
		id = index;
		
		if cur_cam_event_index != index:
			cur_cam_event_index = index;
			start_pos = camera.global_position;
			
		var target = Vector2(event["targetX"], event["targetY"]);
		var t = clampf(float(Conductor.getSongTime - strumTime) / float(duration), 0.0, 1.0);
		var eased = CamTween.ease_value(t, event.get("easing", "linear"));
		
		if eased == null:
			eased = t;
			
		camera.global_position = start_pos.lerp(target, float(eased));
		positionCross.global_position = camera.global_position;
		
		break;
		
	if id == -1:
		cur_cam_event_index = -1;
		
func update_zoom_event():
	var id = -1;
	
	for index in zoom_events.size():
		var event = zoom_events[index];
		var strumTime = float(event["strumTime"]);
		var duration = float(event["duration"]);
		
		if Conductor.getSongTime < strumTime:
			continue;
			
		var target_zoom = Vector2.ONE * float(event.get("target", 1.0));
		
		match str(event.get("mode", "direct")):
			"stage":
				target_zoom *= SongData.stageZoom;
				
			"direct":
				pass;
				
		var target = Vector2.ONE * target_zoom;
		
		if duration <= 0.0:
			camera.zoom = target;
			continue;
			
		if Conductor.getSongTime >= strumTime + duration:
			camera.zoom = target;
			continue;
			
		id = index;
		
		if cur_zoom_event_index != index:
			cur_zoom_event_index = index;
			start_zoom = camera.zoom;
			
		var t = clampf(float(Conductor.getSongTime - strumTime) / float(duration), 0.0, 1.0);
		var eased = CamTween.ease_value(t, event.get("easing", "linear"));
		
		if eased == null:
			eased = t;
			
		camera.zoom = start_zoom.lerp(target_zoom, float(eased));
		
		break;
		
	if id == -1:
		cur_zoom_event_index = -1;
		
var player_note_id = -1;
var opponent_note_id = -1;
func play_character_anim(list, new_char):
	if !is_instance_valid(new_char):
		return;
		
	var noteID = -1;
	var holding = false;
	
	for i in list.size():
		var strum_time = float(list[i][0]);
		var sustain_length = float(list[i][2]);
		
		if Conductor.getSongTime < strum_time:
			continue;
			
		if sustain_length <= 0.0:
			if absf(Conductor.getSongTime - strum_time) <= 10.0:
				noteID = i;
				break;
				
		elif Conductor.getSongTime >= strum_time && Conductor.getSongTime < strum_time + sustain_length:
			noteID = i;
			holding = true;
			break;
			
	var is_player = new_char == bf;
	var last_id = player_note_id if is_player else opponent_note_id;
	
	if noteID == -1:
		if is_player:
			player_note_id = -1;
		else:
			opponent_note_id = -1;
			
		return;
		
	var direction = int(list[noteID][1])
	if direction < 0 or direction >= 4:
		return;
		
	if noteID != last_id:
		new_char.characterState = (new_char.CHARACTER_STATES.HOLDING if holding else new_char.CHARACTER_STATES.SINGING);
		new_char._playAnim(["singLeft", "singDown", "singUp", "singRight"][direction]);
	else:
		if holding:
			new_char.characterState = new_char.CHARACTER_STATES.HOLDING;
			new_char.idleTimer = 0;
			
	if is_player:
		player_note_id = noteID;
	else:
		opponent_note_id = noteID;
		
func add_event(arr, data):
	for i in arr.size():
		if is_equal_approx(arr[i]["strumTime"], data["strumTime"]):
			arr.remove_at(i);
			return null;
			
	arr.append(data);
	return data;
	
func load_events():
	camsArray.clear();
	zoomsArray.clear();
	
	for i in camGrp.get_children():
		i.queue_free();
		
	for i in zoomGrp.get_children():
		i.queue_free();
		
	create_icon(camera_events, camGrp, camsArray, "assets/images/editors/cam_editor/camera_icon", 0, 80, Color(0.34, 0.879, 1.0, 0.271));
	create_icon(zoom_events, zoomGrp, zoomsArray, "assets/images/editors/cam_editor/zoom_icon", 1, 80, Color(0.341, 0.878, 0.0, 0.271));
	
func create_icon(event, grp, sprite_array, iconPath, track, offset, color):
	for i in event:
		var start_x = timeLine.time_to_position(i["strumTime"]);
		var end_x = timeLine.time_to_position(i["strumTime"] + i["duration"]);
		
		var duration_box = Panel.new();
		var style = StyleBoxFlat.new();
		
		style.bg_color = color;
		style.set_corner_radius_all(8);
		
		duration_box.add_theme_stylebox_override("panel", style);
		duration_box.size = Vector2(end_x - start_x, 40 * timeLine.TRACK_AMOUNT);
		duration_box.position = Vector2(start_x, (timeLine.get_track_y(track) - 20) + offset);
		duration_box.scale.y = 0.5;
		
		var icon = Sprite2D.new();
		icon.texture = load(str("res://", iconPath, ".png"));
		icon.position = Vector2(start_x, timeLine.get_track_y(track) + offset);
		icon.scale = Vector2(0.3, 0.3);
		icon.set_meta("event", i);
		
		grp.add_child(duration_box);
		grp.add_child(icon);
		
		sprite_array.append(icon);
		
var cam_target = null;
func step_hit(_step: int) -> void:
	if SongData.songSections.is_empty():
		return;
		
	if !%default_cam.button_pressed:
		return;
		
	if is_on_event(curselected_cam_event):
		return;
		
	var section = SongData.songSections[Conductor.curSection];
	
	if section.get("gfSection", false):
		cam_target = gf;
	elif section.get("mustHitSection", false):
		cam_target = bf;
	else:
		cam_target = dad;
		
	if !is_instance_valid(cam_target):
		return;
		
	var target_position = cam_target.global_position + Vector2(
		cam_target.camera_pos[0],
		cam_target.camera_pos[1]
	);
	
	camera.global_position = target_position;
	positionCross.global_position = target_position;
	
func beat_hit(beat: int) -> void:
	if !%default_zoom.button_pressed:
		return;
		
	if beat % 4 != 0:
		return;
		
	camera.zoom = SongData.stageZoomBeat;
	
func is_on_event(event):
	if event == null:
		return false;
		
	var strumTime = float(event["strumTime"]);
	var duration = float(event["duration"]);
	
	return duration > 0.0 && Conductor.getSongTime >= strumTime && Conductor.getSongTime < strumTime + duration;
	
func _on_load_song_pressed() -> void:
	reload_scene(%song_name.text);
	
func _on_save_json_pressed() -> void:
	$FileDialog.show();
	
func _on_file_dialog_file_selected(json) -> void:
	var chartPath = json.replace(".json", "");
	var file = FileAccess.open(chartPath + ".json", FileAccess.WRITE);
	file.store_string(JSON.stringify(
		{
			"camera events": camera_events,
			"zoom events": zoom_events,
			"ignore default cams events": %default_cam.button_pressed,
			"ignore default zooms events": %default_zoom.button_pressed
		}, "\t"));
	file.close();
	
func seek_song(value):
	Conductor.getSongTime = clampf(value, 0.0, VocalManager.songLength * 1000.0);
	
	if inst.stream != null:
		inst.seek(Conductor.getSongTime / 1000.0);
		
	if voices.stream != null:
		voices.seek(Conductor.getSongTime / 1000.0);
		
func _on_timebar_value_changed(value: float):
	if !isPlaying:
		seek_song(value);
		
func convert_fnf_event(event):
	var value = event.get("v", {});
	
	var strum_time = float(event.get("t", event.get("strumTime", 0.0)));
	var duration = float(value.get("duration", 0.0));
	
	var easing = str(value.get("ease", "linear"));
	
	var duration_ms = Conductor.beats_to_ms(duration / 4.0);
	
	if easing == "INSTANT":
		duration_ms = 0.0;
		easing = "linear";
		
	var easing_name = CamTween.get_ease_name(easing, str(value.get("easeDir", "InOut")));
	
	match event.get("e", ""):
		"FocusCamera":
			var character = null;
			var char_id = int(value.get("char", -1));
			
			match char_id:
				0:
					character = bf;
				1:
					character = dad;
				2:
					character = gf;
					
			var target = Vector2(
				float(value.get("x", global_position.x)),
				float(value.get("y", global_position.y))
			);
			
			if is_instance_valid(character):
				var camera_offset = Vector2.ZERO;
				
				if character.camera_pos.size() >= 2:
					camera_offset = Vector2(
						character.camera_pos[0],
						character.camera_pos[1]
					);
					
				target = character.global_position + camera_offset;
				
				target += Vector2(
					float(value.get("x", 0.0)),
					float(value.get("y", 0.0))
				);
				
			camera_events.append({
				"strumTime": strum_time,
				"duration": duration_ms,
				"targetX": target.x,
				"targetY": target.y,
				"easing": easing_name
			});
			
		"ZoomCamera":
			zoom_events.append({
				"strumTime": strum_time,
				"duration": duration_ms,
				"target": float(value.get("zoom", 1.0)),
				"mode": str(value.get("mode", "direct")),
				"easing": easing_name
			});
			
func get_list_cur_item(optionList):
	return optionList.get_item_text(optionList.selected);
	
func snap_convert(strumTime, newSnap = 1):
	var grid_size = ((60.0 / SongData.songBpm) * 1000.0 / 4.0) / newSnap;
	return round(strumTime / grid_size) * grid_size;
	
func mouse_inside(spr, offset = 1):
	if spr.texture == null or !spr.visible:
		return false;
		
	var size = spr.texture.get_size() * spr.scale
	var mouse = spr.get_global_mouse_position();
	
	return (
		mouse.x > spr.global_position.x - size.x / offset && 
		mouse.x < spr.global_position.x + size.x / offset && 
		mouse.y > spr.global_position.y - size.y / offset && 
		mouse.y < spr.global_position.y + size.y / offset
	);
	
func reset_characters():
	for child in stageGrp.get_children():
		stageGrp.remove_child(child);
		child.queue_free();
		
	for character in [dad, bf, gf]:
		if is_instance_valid(character):
			var parent = character.get_parent();
			
			if parent:
				parent.remove_child(character);
				
			character.queue_free();
			
	dad = Character.new();
	bf = Character.new();
	gf = Character.new();
	
