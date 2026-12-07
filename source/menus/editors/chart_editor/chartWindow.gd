class_name ChartWindow extends Window

var mouse_inside = false;

var scroll_offset = 0.0;
var content_height = 0.0;

var itensPosition = {};

@export var allow_scroll = true;

func _ready():
	unresizable = true;
	minimize_disabled = true;
	maximize_disabled = true;
	
	about_to_popup.connect(_on_open_requested);
	close_requested.connect(_on_close_requested);
	
	mouse_entered.connect(func(): mouse_inside = true);
	mouse_exited.connect(func(): mouse_inside = false);
	
	for i in get_children():
		itensPosition[i] = i.position;
		
		if i is Control:
			if !i.resized.is_connected(set_height):
				i.resized.connect(set_height);
				
	set_height();
	
func _input(event):
	if !allow_scroll:
		return;
		
	if !mouse_inside:
		return
		
	if event is InputEventMouseButton && event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_offset += 40.0;
			
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_offset -= 40.0;
		else:
			return;
			
		scroll_offset = clampf(scroll_offset, 0.0, maxf(0.0, content_height - size.y));
		
		update_children_position();
		get_viewport().set_input_as_handled();
		
func _on_close_requested():
	hide();
	
func _on_open_requested():
	scroll_offset = 0.0;
	set_height();
	update_children_position();
	
func update_children_position():
	for i in get_children():
		i.position = itensPosition[i] - Vector2(0, scroll_offset);
		
func set_height():
	content_height = 0.0;
	
	for i in get_children():
		if i is Control:
			content_height = maxf(content_height, itensPosition[i].y + i.size.y);
			
	content_height += 5.0;
