extends "res://ui/actions.gd"

# Touch on device and a mouse on the development desktop share this input path.
func _input(event:InputEvent):
	if not profile or backgrounded: return
	if event is InputEventScreenTouch:
		if event.pressed: press(event.index,event.position)
		elif event.canceled:
			if event.index==touch_id:
				touch_reset()
				end_tool()
		else: release(event.index,event.position)
	elif event is InputEventScreenDrag: move(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: press(-2,event.position)
		else: release(-2,event.position)
	elif event is InputEventMouseMotion: move(-2,event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		go_back()

func press(id:int,p:Vector2):
	if touch_id!=-1 or result_delay>0. or (pop=="results" and pop_age<.27): return
	touch_id=id
	origin=p
	pos=p
	held=0.
	last_press=at(p)
	over=last_press
	if last_press.begins_with("build:"): build_info=int(last_press.get_slice(":",1))
	if last_press.begins_with("route:"): bell_view=int(last_press.get_slice(":",1))
	if tool=="magic" and pop=="" and last_press.is_empty(): update_target(p)
	queue_redraw()

func move(id:int,p:Vector2):
	if touch_id!=id: return
	var dx:=p.x-pos.x
	pos=p
	over=at(p)
	if p.distance_to(origin)>16.: dragged=true
	if not pop.is_empty():
		if dragged and pop=="guide" and last_press=="inspect" and showcase: showcase.turn(dx*.019)
		return
	if tool=="build":
		build_info=int(over.get_slice(":",1)) if over.begins_with("build:") else -1
	if tool=="bell":
		bell_view=int(over.get_slice(":",1)) if over.begins_with("route:") else -1
	if dragged and last_press.begins_with("spell:") and tool=="" and game and game.phase==B.LIVE:
		var choice:=int(last_press.get_slice(":",1))
		if choice not in [5,7]:
			if not arm_spell(choice):
				touch_reset()
				return
	if tool=="magic" and (last_press.is_empty() or last_press.begins_with("spell:")): update_target(p)
	queue_redraw()

func release(id:int,p:Vector2):
	if touch_id!=id: return
	move(id,p)
	if touch_id!=id: return
	var first:=last_press
	var last:=over
	var is_drag:=dragged
	var had_tip:=held_hint
	touch_reset()
	if first=="inspect" and is_drag: return
	if pop=="" and tool=="magic" and aiming and (first.is_empty() or first.begins_with("spell:")):
		if aim_valid: cast_at(aim_world)
		else: end_tool()
	elif first==last and not first.is_empty():
		if not had_tip or is_drag: act(first)
	elif pop=="" and tool=="build" and last.begins_with("build:") and first.begins_with("build:"):
		act(last)
	elif first.is_empty() and last.is_empty() and pop=="":
		if scene=="world" and absf(origin.x-p.x)>126. and absf(origin.y-p.y)<114.:
			act("next" if origin.x>p.x else "prev")
		elif not is_drag: field_tap(p)
	queue_redraw()

func _notification(what:int):
	if not is_node_ready() or not profile: return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST: go_back()
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if backgrounded: return
			backgrounded=true
			touch_reset()
			sound.suspend(true)
			if game and game.live():
				if pop.is_empty():
					end_tool()
					show_panel("pause")
				if game.phase==B.PREP: profile.remember(game)
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			backgrounded=false
			sound.suspend(false)
