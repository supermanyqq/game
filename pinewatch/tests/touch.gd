## Real screen touch events injected through the root viewport with persistence disabled.
## Run with a renderer. Pass an existing directory after -- to capture the tour.
extends SceneTree
const App=preload("res://main.gd")
const RootScene=preload("res://main.tscn")
const B=preload("res://core/battle.gd")
const Pilot=preload("res://tests/pilot.gd")
var app:App
var bad:=0
var checks:=0
var out:=""

func _initialize():
	render.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		printerr("FAIL ",what,"   screen=",app.scene," pop=",app.pop," tool=",app.tool)
		bad+=1

func snap(label:=""):
	app.transitioning=0.
	app.pop_age=.72
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if not out.is_empty() and label!="":
		var err:=root.get_texture().get_image().save_png(out+"/"+label+".png")
		check(err==OK,"screenshot "+label)
		print(label," ",app.scene," ",app.pop," ",app.tool)
	for hit in app.hits:
		check(Rect2(0,0,app.W,app.H).has_point(hit[1].get_center()),"offscreen "+hit[0])

func touch(p:Vector2,on:bool,id:=0):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.pressed=on
	e.position=p
	root.push_input(e,true)

func drag(p:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=0
	e.position=p
	root.push_input(e,true)

func tap(p:Vector2):
	touch(p,true)
	touch(p,false)

func click(id:String):
	var rect:=app.rect_for(id)
	check(rect.has_area(),id+" target")
	if not rect.has_area(): return
	check(app.at(rect.get_center())==id,"unique "+id)
	tap(rect.get_center())

func flow(steps:Array):
	for item in steps:
		click(item[0])
		await snap(item[1] if item.size()>1 else "")

func run_time(duration:float):
	for j in roundi(duration*20.): app.step(.05)

func render():
	var args:=OS.get_cmdline_user_args()
	if args.size()>0: out=args[0]
	app=RootScene.instantiate()
	app.test_run=true
	if "safe" in args: app.test_insets=Vector4(61,0,33,25)
	root.add_child(app)
	app.set_process(false)
	app.step(.01)
	await snap("01-title")
	await flow([["settings","02-settings"],["opt:vibrate"],["licenses","03-legal"],["back"],["back"],["world","04-world"],["next","05-autumn"],["next","06-snow"],["next","07-desert"],["stage:15","08-practice"]])
	check(app.mode==B.PRACTICE,"locked campaign can practice")
	await flow([["back"],["prev"],["prev"],["prev"],["closet","09-outfit"],["costume:3","10-dark"],["wear"],["back"],["medals","11-medals"],["back"],["talents","12-garden"],["back"],["guide","13-foes"],["page:1"],["info:23","14-dragon"]])
	check(app.showcase.actor.kind==23 and not app.showcase.tower,"dragon model")
	click("demo")
	run_time(.94)
	await snap("14-attack")
	check(app.showcase.charge>0. and app.showcase.performing=="夜袭","boss attack preview")
	var model:=app.rect_for("inspect").get_center()
	var yaw:=app.showcase.yaw
	touch(model,true)
	drag(model+Vector2(68,0))
	touch(model+Vector2(68,0),false)
	run_time(1.)
	await snap("14-turn")
	check(absf(app.showcase.yaw-yaw)>.7 and app.showcase.attacks==1,"drag rotates without re-casting")
	await flow([["turn"],["inspect"]])
	check(app.showcase.performing=="震地","alternating attack preview")
	await flow([["tab:1","14-base"],["variant:1"],["variant:2","14-hawk"],["variant:3","14-double"]])
	check(app.showcase.tower.kind==0 and app.showcase.tower.tier==3 and app.showcase.tower.branch==1,"branch model")
	await flow([["info:5"],["variant:3","14-sun"],["inspect"],["tab:2"]])
	check(not app.showcase,"viewport discarded on spell tab")
	await flow([["tab:3"],["info:3","15-help"],["back"],["stage:0","16-launch"],["equip","17-book"],["learn:9","18-mines"],["learn:0"],["apply"],["enter"]])
	check(app.game!=null,"entered battle")
	if not app.game:
		quit(1)
		return
	app.step(.08)
	await snap("19-prep")
	var b:=app.game
	await flow([["forecast","20-forecast"],["flipwave","20-next"]])
	check(app.intel_wave==2 and app.forecast_wave==1,"future preview leaves current HUD intact")
	check(app.intel_groups!=app.forecast and b.wave==0,"no early spawns")
	await flow([["flipwave"],["back"]])
	tap(app.board.point(b.place(0)))
	await snap("21-build")
	await flow([["build:0"]])
	check(b.towers.has(0),"built")
	if not b.towers.has(0):
		quit(1)
		return
	tap(app.board.point(b.place(0)))
	await snap("22-selected")
	await flow([["focus"],["upgrade"]])
	tap(app.board.point(b.place(0)))
	await snap("23-special")
	await flow([["sell","24-sell"],["back"],["cancel"],["move","25-move"]])
	tap(app.board.point(b.place(0)))
	app.step(.51)
	await snap()
	check(b.captain==0,"station")
	await flow([["bell","26-bell"],["route:0","27-route"],["wave"]])
	check(b.phase==B.LIVE and b.bell==0,"launch with fork")
	run_time(3.3)
	await snap("28-live")
	var queued:=0
	for count in app.gate_counts: queued+=count
	check(queued==b.queue.size(),"gate pips match pending spawns")
	var paused_at:=b.clock
	await flow([["forecast:1","28-incoming"],["flipwave","28-next"]])
	run_time(.8)
	check(app.forecast_pick==1 and app.intel_wave==2 and b.clock==paused_at,"portal preview freezes combat")
	await flow([["back"]])
	var spot:=app.board.point(b.trail.point(0,5.))
	touch(app.rect_for("spell:0").get_center(),true)
	drag(spot)
	app.step(.083)
	await snap("29-aim")
	check(app.aiming and app.aim_valid,"drag targeting")
	touch(spot,false)
	check(b.casts==1,"cast by dragging")
	run_time(.54)
	await snap("30-impact")
	touch(app.rect_for("spell:1").get_center(),true)
	drag(spot)
	drag(Vector2(50,app.H-18))
	touch(Vector2(50,app.H-18),false)
	check(b.casts==1 and app.tool=="","cancel drag")
	click("spell:3")
	await snap()
	tap(spot)
	check(b.casts==2,"tap targeting")
	run_time(.47)
	await snap("31-ice")
	var before:=b.clock
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	run_time(.6)
	check(app.pop=="pause" and is_equal_approx(before,b.clock),"background freeze")
	await snap("32-pause")
	await flow([["settings"],["opt:motion"],["opt:detail"],["back"],["back","32-economy"]])
	check(not app.board.light.shadow_enabled and not app.fx.detail and root.msaa_3d==Viewport.MSAA_DISABLED,"economy mode in place")
	check(not app.board.island.accents[0].visible and app.game==b,"no board reload")
	await flow([["pause"],["settings"],["opt:detail"],["back"],["leave","33-checkpoint"],["resume","34-fresh"]])
	check(app.board.light.shadow_enabled and app.fx.detail and root.msaa_3d==Viewport.MSAA_2X,"quality restored")
	check(app.game.wave==0 and app.game.towers.has(0) and app.game.captain==0,"resume prep")
	await flow([["pause"],["leave"],["home"],["practice"],["pact:2"],["enter","35-four-gates"]])
	check(app.game.mode==B.PRACTICE and app.game.pact==2,"four gate drill")
	await flow([["forecast:2","35-arrivals"],["flipwave","35-coming"],["back"],["pause"],["leave"],["yes"]])
	check(not app.profile.checkpoint.is_empty() and app.profile.checkpoint.level==0,"practice preserved run")
	await flow([["home"],["practice","35-training"],["drill","35-defense"]])
	check(app.game.final_drill and app.game.wave==11 and app.game.towers.size()==11,"dragon rehearsal preset")
	await flow([["forecast","35-final"]])
	check(app.forecast_wave==12 and not app.rect_for("flipwave").has_area(),"no phantom post-finale wave")
	await flow([["back"],["wave"]])
	run_time(5.25)
	await snap("35-dragon")
	check(app.game.lead_boss().get("kind",-1)==23,"dragon enters battle")
	await flow([["pause"],["restart"],["yes"]])
	check(app.game.final_drill and app.game.wave==11 and app.game.phase==B.PREP,"repeat only the finale")
	await flow([["pause"],["leave"],["yes"]])
	check(app.profile.checkpoint.level==0 and app.profile.checkpoint.towers.has(0),"training did not use campaign slot")
	# Continue a real campaign from a legal wave break prepared by public actions.
	var first:=B.new(0)
	var pilot:=Pilot.new()
	pilot.setup(first)
	while first.phase!=B.GIFT and pilot.ticks<1800: pilot.advance()
	check(first.phase==B.GIFT,"gift earned")
	app.enter_board(first)
	await snap("36-gift")
	app.go_back()
	await snap()
	await flow([["forecast"],["flipwave"],["back"],["back"]])
	check(app.pop=="gift" and app.forecast_wave==first.wave+1,"nested pause returns to pending gift")
	click("gift:%d"%first.offers[0])
	await snap("37-gifted")
	check(first.phase==B.PREP and first.boons.size()==1,"gift choice")
	while first.phase not in [B.LOSE,B.WIN] and pilot.ticks<6000: pilot.advance(true)
	check(first.phase==B.WIN,"story cleared")
	app.flush_events()
	run_time(2.5)
	await snap("38-win")
	check(app.pop=="results" and app.profile.open(1),"victory route")
	await flow([["advance","39-advance"],["back"],["talents"],["talent:0","40-invest"],["refund"],["yes"]])
	check(app.profile.talents==[0,0,0,0],"refund")
	await flow([["back"],["stage:0"],["mode:1"],["pact:2"],["suggest","41-suggestion"]])
	check(app.loadout==app.A.DECKS[app.A.recommend(0,1,2)][1],"suggested deck")
	await flow([["deck:5"],["apply"],["enter","42-hero"]])
	check(app.game.hand==app.A.DECKS[5][1] and app.game.mode==B.HEROIC,"preset equipped")
	await flow([["pause"],["leave"],["home"],["guide"],["tab:2"],["info:9","43-glyphs"],["back"]])
	app.sound.stop_all()
	for voice in app.sound.decks+app.sound.players:
		check(not voice.playing and voice.stream==null,"released audio")
	print("Touch checks ",checks,", failed ",bad)
	app.queue_free()
	# Allow the audio thread to retire stopped voices before the engine exits.
	# A long last render can consume the timer in one frame. First let the
	# queued scene removal run, then drain two mixer buffers across frames.
	await process_frame
	await process_frame
	await create_timer(maxf(.2,AudioServer.get_output_latency()*2.)).timeout
	await process_frame
	quit(int(bad>0))
