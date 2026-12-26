class_name ChartLoader extends Node

static var vSliceChart = false;

func load_chart(song_chart, song_name, events_path = "", difficulty = "normal", meta_data = {}):
	vSliceChart = false;
	if song_chart.has("codenameChart"):
		CodenameChart.apply(song_chart, song_name);
		CodenameChart.convert_codenameChart(song_chart, events_path);
		
	elif song_chart.has("song"):
		PsychChart.apply(song_chart);
		PsychChart.convert_pyschChart(song_chart, events_path);
		
	elif song_chart.has("notes") && song_chart.has("scrollSpeed"):
		vSliceChart = true;
		FunkinChart.apply(song_chart, meta_data, difficulty, events_path);
		FunkinChart.generate_sections();
		
	else:
		DefaultChart.apply(song_chart, events_path);
