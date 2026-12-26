extends Node2D

@export_enum("Type1:1", "Type2:2") var spectrumType = 1;
@export var amount = 0.03;

@onready var vizu = $vizu;
@onready var speaker = $speaker;

var max_freq = 20000;
var min_db = -55;
var max_db = -3;
var song_spectrum:AudioEffectSpectrumAnalyzerInstance;

@export_range(1,20) var power = 7;

var spectrum_values = [];

func _ready() -> void:
	Conductor.connect("new_beat", beat_hit);
	
	var analyzer = AudioEffectSpectrumAnalyzer.new();
	AudioServer.add_bus_effect(0, analyzer);
	song_spectrum = AudioServer.get_bus_effect_instance(0, 0);
	
	var index = 0;
	while (index < 6):
		vizu.get_child(index).play('VIZ%s'%[index+1])
		index += 1;
		
		spectrum_values.append(0.0);
		
func beat_hit(beat):
	if beat % 2 == 0:
		speaker.play("ANIM_SPEAKER_Idle");
		
func _process(delta: float) -> void:
	if !song_spectrum:
		return;
		
	var count = vizu.get_child_count();
	for i in range(count):
		var ratio = float(i) / count;
		
		var low = lerpf(20.0, float(max_freq), float(pow(ratio, power)));
		var high = lerpf(20.0, float(max_freq), float(pow(float(i + 1) / count, power)));
		
		var freq = song_spectrum.get_magnitude_for_frequency_range(low, high);
		var energy = freq.length();
		
		var db = linear_to_db(energy);
		
		var value = clampf((db - min_db) / (max_db - min_db), 0.0, 1.0);
		value = clampf(value * 1.3, 0.0, 1.0)
		
		if ratio < 0.25:
			value *= 1.4;
			
		value += ratio * amount;
		value = clampf(value, 0.0, 1.0);
		
		spectrum_values[i] = lerpf(spectrum_values[i], value, 1.0 - exp(-(25.0 if value > spectrum_values[i] else 12.0) * delta));
		
		match spectrumType:
			1:
				vizu.get_child(i).frame = 5 - int(round(spectrum_values[i] * 5.0));
			2:
				vizu.get_child(i).frame = int(round(spectrum_values[i] * 5.0));
				
