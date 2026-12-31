## Coordinates scene, profile, presentation and the fixed-step simulation.
extends "res://ui/panels.gd"
const Audio=preload("res://audio/director.gd")
const Drills=preload("res://core/drills.gd")
var sound:=Audio.new()
var debt:=0.
var visual_time:=0.
var touch_id:=-1
var origin:=Vector2.ZERO
var dragged:=false
var seed_rng:=RandomNumberGenerator.new()
var test_profile:=""
var test_run:=false
var completed_outcome:=false
var transitioning:=0.
var held_hint:=false
var last_hud_size:=Vector2.ZERO
var forecast_stale:=true

func _ready():
	seed_rng.randomize()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	profile=Profile.new(test_profile) if test_run else Profile.new()
	wardrobe=profile.dress
	add_child(sound)
	sound.setup(profile.options)
	sound.song("home")
	apply_detail()
	layout()
	chapter=profile.frontier()/4
	if OS.get_name()=="Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	queue_redraw()

func apply_detail():
	var detail:bool=profile.options.detail
	get_viewport().msaa_3d=Viewport.MSAA_2X if detail else Viewport.MSAA_DISABLED
	if OS.has_feature("android"): Engine.max_fps=60 if detail else 30
	if board:
		board.set_detail(detail)
		fx.detail=detail

func _draw():
	layout()
	hits.clear()
	if not profile: return
	match scene:
		"title": title_screen()
		"world": map_screen()
		"battle": hud()
	if not pop.is_empty() and profile.options.motion and pop_age<.19:
		var amount:=pow(1.-pop_age/.19,3.)
		var offset:=Vector2.DOWN*amount*14.
		draw_set_transform(offset)
	overlay()
	draw_set_transform(Vector2.ZERO)
	if profile.options.motion and transitioning>0.:
		draw_rect(Rect2(0,0,W,H),alpha(INK,transitioning*.74))

func _process(delta:float):
	if not profile or backgrounded: return
	step(minf(.15,delta))

func step(delta:float):
	now+=delta
	scene_age+=delta
	pop_age+=delta
	tool_age+=delta
	transitioning=maxf(0.,transitioning-4.3*delta)
	notice_time=maxf(0.,notice_time-delta)
	sound.soft=scene=="battle" and pop not in ["","results","gift"]
	sound.update(delta)
	if pop=="closet" and showcase: showcase.pose(wardrobe,now if profile.options.motion else 0.)
	elif pop=="guide" and showcase: showcase.update(delta,profile.options.motion)
	if touch_id!=-1:
		held+=delta
		if held>.42 and not held_hint and last_press.begins_with("spell:") and not dragged and tool=="":
			held_hint=true
			var id:=int(last_press.get_slice(":",1))
			toast(A.MAGIC_HINTS[id],true,2.)
	if scene=="battle" and game:
		if size!=last_hud_size:
			layout()
			board.resize()
			last_hud_size=size
		simulate(delta)
	queue_redraw()

func simulate(delta:float):
	if result_delay>0.:
		result_delay=maxf(0.,result_delay-delta)
		if result_delay<=0: show_panel("results",false)
	var factor:=float(speed)
	if tool in ["build","tower","bell"]: factor=0.
	if tool in ["magic","move"]: factor=.18
	if not pop.is_empty(): factor=0.
	if game.phase!=B.LIVE: factor=1. if pop=="" else 0.
	var dt:=delta*factor
	if game.phase==B.PREP and next_timer>0. and pop=="" and tool=="":
		next_timer-=delta
		if next_timer<=0.: launch()
	if game.phase==B.LIVE and factor>0:
		debt+=dt
		while debt+.000001>=B.STEP and game.phase==B.LIVE:
			debt=maxf(0.,debt-B.STEP)
			game.tick()
			flush_events()
		if game.phase!=B.LIVE: debt=0.
	if not game.events.is_empty(): flush_events()
	visual_time+=dt
	var wall:=delta if pop=="" else 0.
	board.sync(dt,debt,wall)
	fx.sync(dt)
	streak_time-=dt
	if streak_time<=0: streak_count=0
	if forecast_stale and game.live(): refresh_forecast()
	if game.phase==B.LIVE and queue_size!=game.queue.size(): refresh_gate_counts()
	var desired:="patrol"
	if game.phase in [B.WIN,B.LOSE]: desired=""
	elif not game.lead_boss().is_empty(): desired="siege"
	sound.song(desired)

func flush_events():
	var ended:=false
	for e in game.events:
		board.event(e)
		fx.event(e)
		sound.event(e)
		match e.type:
			"pop":
				if e.value>0:
					streak_count+=1
					best_streak=maxi(best_streak,streak_count)
					streak_time=1.61
			"wave":
				forecast_stale=true
				next_timer=-1.
			"clear":
				forecast_stale=true
				if game.phase==B.GIFT:
					show_panel("gift",false)
					sound.play("gift",-10.)
				else:
					toast("第 %d 波守住了   +%d 金币"%[game.wave,e.value],true,1.63)
					start_auto()
				end_tool()
				profile.remember(game)
			"bell":
				if game.phase==B.LIVE and tool=="bell": end_tool()
			"rush": toast("抢开成功   +%d 金币"%e.value,true,1.16)
			"boss": notice_time=0.
			"leak":
				if e.value>0: toast("灯塔受到攻击   -%d"%e.value,false,1.08)
			"counter": notice_time=0.
			"win","lose": ended=true
	game.events.clear()
	if ended and not completed_outcome:
		completed_outcome=true
		profile.finish(game)
		end_tool()
		close_all()
		notice_time=0.
		result_delay=1.06 if game.phase==B.WIN and profile.options.motion else .47

func toast(label:String,positive:=true,duration:=1.77):
	notice=label
	notice_good=positive
	notice_time=duration
	if not positive: sound.play("deny",-16.)
	queue_redraw()

func refresh_forecast():
	forecast_wave=game.wave+(1 if game.phase in [B.PREP,B.GIFT] else 0)
	forecast=Waves.summary(game.trail,forecast_wave,game.mode,game.pact)
	gate_totals.resize(forecast.size())
	gate_totals.fill(0)
	for i in forecast.size():
		for amount in forecast[i].values(): gate_totals[i]+=amount[0]
	refresh_gate_counts()
	forecast_stale=false

# Only scheduled reinforcements count. Children, illusions and summons
# appear on the field without consuming a slot in their parent's portal.
func refresh_gate_counts():
	queue_size=game.queue.size()
	gate_counts.resize(forecast.size())
	gate_counts.fill(0)
	for entry in game.queue: gate_counts[entry.gate]+=1

func open_forecast(gate:=-1):
	if forecast_stale: refresh_forecast()
	forecast_pick=gate
	browse_wave(false)
	show_panel("forecast")

func browse_wave(ahead:bool):
	if ahead and game.total>0 and forecast_wave>=game.total: return
	intel_wave=forecast_wave+int(ahead)
	intel_groups=Waves.summary(game.trail,intel_wave,game.mode,game.pact) if ahead else forecast
	gate_times.clear()
	for i in intel_groups.size(): gate_times.append([])
	last_arrival=1.
	for e in Waves.formation(game.trail,intel_wave,game.mode,game.pact):
		gate_times[e.gate].append(e)
		last_arrival=maxf(last_arrival,e.at)
	var ids:=forecast_kinds(intel_groups)
	forecast_detail=ids[0] if not ids.is_empty() else -1
	if forecast_pick>=0 and forecast_pick<intel_groups.size() and not intel_groups[forecast_pick].is_empty():
		forecast_detail=intel_groups[forecast_pick].keys()[0]
	queue_redraw()

func show_panel(key:String,push:=true):
	if not push:
		stack.clear()
	elif not pop.is_empty():
		stack.append(pop)
	pop=key
	pop_age=0.
	notice_time=0.
	next_timer=-1.
	touch_reset()
	if pop=="closet":
		wardrobe=profile.dress
		if not showcase:
			showcase=Showcase.new()
			add_child(showcase)
		showcase.pose(wardrobe,0.)
	if pop=="guide":
		guide_tab=0
		guide_id=0
		guide_page=0
		refresh_model()
	if pop=="licenses": load_licence(0)
	queue_redraw()

func close_panel():
	if pop in ["closet","guide"] and showcase:
		showcase.queue_free()
		showcase=null
	pop="" if stack.is_empty() else stack.pop_back()
	pop_age=0.
	notice_time=0.
	touch_reset()
	if pop=="" and scene=="battle" and game.phase==B.PREP and tool=="": start_auto()
	queue_redraw()

func close_all():
	stack.clear()
	close_panel()

func change_scene(next:String):
	end_tool()
	scene=next
	scene_age=0.
	transitioning=1.
	close_all()
	notice_time=0.
	touch_reset()
	queue_redraw()

func go_map(review:=false):
	var id:=level
	var rule:=mode
	var risk:=pact
	if game:
		if game.phase in [B.PREP,B.GIFT]: profile.remember(game)
		remove_board()
		chapter=id/4
	else: chapter=profile.frontier()/4
	change_scene("world")
	sound.song("home")
	if review: open_mission(id,rule,risk)

func open_mission(id:int,rule:=-1,risk:=0):
	if scene!="world": go_map()
	level=id
	chapter=id/4
	preview=Trails.new(id)
	mode=rule if rule>=0 else (B.STORY if profile.open(id) else B.PRACTICE)
	pact=risk
	show_panel("mission",false)

func begin():
	if not profile.open(level,mode):
		toast("先通关前置关卡，或选择演练",false)
		return
	if not profile.checkpoint.is_empty() and mode!=B.PRACTICE:
		show_panel("confirm_start")
	else: start_fresh()

func start_fresh(final_wave:=false):
	var passives:Array=profile.talents if mode!=B.PRACTICE else [0,0,0,0]
	var b:=B.new(level,mode,pact,passives,profile.hand,seed_rng.randi())
	if final_wave and not Drills.prepare(b):
		toast("这份演练阵容暂不可用",false)
		return
	if mode!=B.PRACTICE: profile.attempts+=1
	enter_board(b)
	profile.remember(b)

func resume_run():
	var b:=profile.resume_run()
	if b: enter_board(b)
	else: open_mission(profile.frontier())

func enter_board(b:B):
	if game: remove_board()
	game=b
	level=b.level
	mode=b.mode
	pact=b.pact
	chapter=level/4
	change_scene("battle")
	board=Board.new()
	add_child(board)
	board.setup(b,profile.options.detail,profile.dress,profile.options.motion)
	board.sync(.43)
	fx=Magic.new()
	fx.z_index=-1
	add_child(fx)
	fx.setup(board)
	fx.sync(0.)
	completed_outcome=false
	result_delay=0.
	debt=0.
	speed=1
	next_timer=-1.
	streak_time=0.
	streak_count=0
	best_streak=0
	last_hud_size=size
	refresh_forecast()
	if game.phase==B.GIFT: show_panel("gift",false)
	sound.song("patrol")
	if b.final_drill: toast("末波演练   ·   备战时可全额拆改预设防线",true,2.6)
	elif mode==B.PRACTICE: toast("自由演练   ·   额外 600 金币   ·   不计入进度",true,2.)

func remove_board():
	if fx:
		remove_child(fx)
		fx.queue_free()
		fx=null
	if board:
		remove_child(board)
		board.queue_free()
		board=null
	game=null
	forecast=[]
	intel_groups=[]
	forecast_stale=true

func end_tool():
	tool=""
	site=-1
	aim=-1
	build_info=-1
	bell_view=-1
	aiming=false
	aim_valid=false
	tool_age=0.
	queue_redraw()

func select_tool(id:String,where:=-1):
	end_tool()
	next_timer=-1.
	tool=id
	site=where
	notice_time=0.

func start_auto():
	next_timer=4. if profile.options.auto and game.phase==B.PREP and not game.towers.is_empty() and game.wave>0 else -1.

func remember():
	flush_events()
	if game.phase==B.PREP: profile.remember(game)
	queue_redraw()

func launch():
	if game.phase==B.PREP:
		if game.towers.is_empty():
			toast("先点空地建一座塔",false)
			return
		profile.remember(game)
	if game.launch():
		end_tool()
		notice_time=0.
		flush_events()
		refresh_forecast()

func touch_reset():
	over=""
	touch_id=-1
	dragged=false
	held_hint=false
	last_press=""
	held=0.
	build_info=-1
	bell_view=-1
