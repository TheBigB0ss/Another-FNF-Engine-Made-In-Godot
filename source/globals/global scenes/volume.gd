extends CanvasLayer

@onready var volume_bar = $'Control/volume_bar';

var timer = 0.0;
var waiting = false;

func _ready():
	$Control.position = Vector2(
		(get_viewport().get_visible_rect().size.x - $Control.size.x) / 2.0,
		start_y
	);
	
	if GlobalOptions.volume < 0.1 or GlobalOptions.volume == 0:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true);
		
	elif GlobalOptions.volume >= 0.1:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false);
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), lerp(-20.0, 0.0, GlobalOptions.volume));
		
var muted = false;
var oldVolume = 0.0;
func _input(ev):
	if ev is InputEventKey:
		if ev.pressed:
			if ev.keycode in [GlobalOptions.get_key("equal")]:
				muted = false;
				set_volume(GlobalOptions.volume + 0.1);
				
			if ev.keycode in [GlobalOptions.get_key("minus")]:
				muted = false;
				set_volume(GlobalOptions.volume - 0.1);
				
			if ev.keycode in [KEY_0] || ev.keycode in [KEY_KP_0]:
				muted = !muted;
				set_volume(0.0 if muted else oldVolume);
				
var start_y = -110.0;
var target_y = -110.0;

var easeType = "";
var tweenTimer = 0.0;
var tweenStarted = false;

#i was challenge to doing this without using tween lmfao
func _process(delta):
	$Control.scale = lerp($Control.scale, Vector2.ONE, 1.0 - exp(-5.0 * delta));
	
	if !tweenStarted:
		return;
		
	tweenTimer += delta;
	
	var t = clampf(tweenTimer / 0.4, 0.0, 1.0);
	var eased = t;
	
	match easeType:
		"sine_out":
			eased = sin(t * PI / 2.0);
			
		"back_in":
			var c1 = 1.70158;
			var c3 = c1 + 1.0;
			eased = c3 * pow(t, 3) - c1 * pow(t, 2);
			
	$Control.position.y = lerpf(start_y, target_y, eased);
	
	if t >= 1.0:
		tweenStarted = false;
		
func set_volume(volume_value):
	timer = 100;
	
	if !waiting:
		waiting = true;
		hide_volume_button();
		
	show_volume_button();
	
	oldVolume = GlobalOptions.volume;
	
	GlobalOptions.volume = clamp(volume_value, 0.0, 1.0);
	
	if GlobalOptions.volume < 0.1 or GlobalOptions.volume == 0:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true);
		
	elif GlobalOptions.volume >= 0.1:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false);
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), lerp(-20.0, 0.0, GlobalOptions.volume));
		
	for i in volume_bar.get_children():
		if GlobalOptions.volume == 0.0 or GlobalOptions.volume == 1.0:
			$Control.scale = Vector2(1.15, 1.25);
			
		if i.value <= GlobalOptions.volume:
			i.modulate.a = 1;
		else:
			i.modulate.a = 0;
			
	GlobalOptions.set_setting("volume", "meta", GlobalOptions.volume);
	
func show_volume_button():
	set_tween(120.0, "sine_out");
	
func hide_volume_button():
	while timer > 0:
		await get_tree().create_timer(0.015).timeout;
		timer -= 1;
		
	set_tween(-110.0, "back_in");
	waiting = false;
	
func set_tween(value, ease_value):
	start_y = $Control.position.y;
	target_y = value;
	
	tweenTimer = 0.0;
	easeType = ease_value;
	tweenStarted = true;
	
