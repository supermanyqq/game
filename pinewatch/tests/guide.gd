## Every model in the handbook comes from the same cache as a live wave.
## Cycle all variants over a paused board and check for state cross-talk.
extends SceneTree
const App=preload("res://main.gd")
const Scene=preload("res://main.tscn")
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
var app:App
var output:=""
var checks:=0
var failed:=0

func _initialize():
	run.call_deferred()

func verify(ok:bool,msg:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",msg)

func snap(name:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var tex:=app.showcase.get_texture().get_image()
	var rect:=tex.get_used_rect()
	verify(rect.size.x>tex.get_width()*.32 and rect.size.y>tex.get_height()*.3,"empty model "+name)
	verify(rect.position.x>0 and rect.end.x<tex.get_width() and rect.position.y>0 and rect.end.y<tex.get_height(),"cropped model "+name)
	if output!="":
		var err:=root.get_texture().get_image().save_png(output+"/"+name+".png")
		verify(err==OK,"capture "+name)

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): output=args[0]
	app=Scene.instantiate()
	app.test_run=true
	root.add_child(app)
	app.set_process(false)
	app.sound.suspend(true)
	app.mode=B.PRACTICE
	app.level=15
	app.start_fresh(true)
	app.launch()
	for i in 32: app.step(.1)
	var time:=app.game.clock
	var towers:=app.game.towers.duplicate(true)
	var count:=app.game.mobs.size()
	app.act("guide")
	for id in A.FOES.size():
		if id==12: app.act("page:1")
		app.act("info:%d"%id)
		app.step(.27)
		verify(app.showcase.actor.kind==id,"enemy model "+str(id))
		await snap("foe-%02d"%id)
		app.act("demo")
		for j in 14: app.step(.1)
		if A.is_boss(id): await snap("boss-%02d"%id)
		for j in 11: app.step(.1)
		verify(app.showcase.charge==0. and app.showcase.actor.transform.is_finite(),"attack finishes")
	app.profile.options.motion=false
	app.profile.options.detail=false
	app.act("tab:1")
	for kind in A.TOWERS.size():
		app.act("info:%d"%kind)
		for variant in 4:
			app.act("variant:%d"%variant)
			var t:=app.showcase.tower
			verify(t.kind==kind and t.tier==mini(variant+1,3) and t.branch==maxi(-1,variant-2),"variant")
			app.step(.2)
			await snap("tower-%d-%d"%[kind,variant])
	app.go_back()
	verify(not app.showcase and app.pop=="","discard preview")
	verify(time==app.game.clock and towers==app.game.towers and count==app.game.mobs.size(),"game remains unchanged")
	print("Handbook checks ",checks,", failed ",failed)
	app.sound.stop_all()
	app.queue_free()
	await process_frame
	await process_frame
	await create_timer(.2).timeout
	quit(int(failed>0))
