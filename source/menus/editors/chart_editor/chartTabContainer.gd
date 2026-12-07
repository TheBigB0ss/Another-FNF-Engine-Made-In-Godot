
extends TabContainer

var scroll_offset = 0.0;
var content_height = 0.0;

var tabsPosition = {};
var tabs = {};

func _ready():
	tabsPosition = {};
	tabs = {};
	
	for i in get_children():
		if i == get_tab_bar():
			continue;
			
		i.clip_contents = true;
		
		tabs[i] = {
			"offset": 0.0,
			"height": 0.0
		};
		
		tabsPosition[i] = {};
		
		for child in i.get_children():
			tabsPosition[i][child] = child.position;
			
			if !child.resized.is_connected(set_height):
				child.resized.connect(set_height);
				
	set_height();
	
func _gui_input(event):
	var curTab = get_current_tab_control();
	if event is InputEventMouseButton && event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			tabs[curTab]["offset"] += 40.0;
			
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			tabs[curTab]["offset"] -= 40.0;
			
		tabs[curTab]["offset"] = clampf(tabs[curTab]["offset"], 0.0, maxf(0.0, tabs[curTab]["height"] - curTab.size.y));
		
		update_children_position(curTab);
		accept_event();
		
func update_children_position(curTab):
	for i in curTab.get_children():
		i.position = (tabsPosition[curTab][i] - Vector2(0, tabs[curTab]["offset"]))
		
func _on_tab_changed(tab: int):
	update_children_position(get_current_tab_control());
	
func set_height():
	for page in tabs:
		var height = 0.0;
		
		for child in page.get_children():
			height = maxf(height, tabsPosition[page][child].y + child.size.y);
			
		tabs[page]["height"] = height + 5;
