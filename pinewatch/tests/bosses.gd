## Sample actual attacks and counters at several points in their animation.
## These run a public-action, one-wave drill without overriding the AI.
extends SceneTree
const App=preload("res://main.gd")
const Scene=preload("res://main.tscn")
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const Rig=preload("res://view/creatures.gd")
var app:App
var failures:=0
var checks:=0
var dir:=""
var cue:=""

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		printerr("FAIL ",cue," ",what)
		failures+=1

func _initialize():
	run.call_deferred()

func snap(name:String):
	await process_frame
	await RenderingServer.frame_post_draw
	if dir!="":
		var path:=dir+"/"+cue+"-"+name+".png"
		check(root.get_texture().get_image().save_png(path)==OK,path)

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): dir=args[0]
	app=Scene.instantiate()
	app.test_run=true
	root.add_child(app)
	app.set_process(false)
	app.profile.options.motion=true
	app.profile.options.tips=false
	app.seed_rng.seed=814
	for stage in [3,7,11,15]:
		await play(stage,false)
		await play(stage,true)
	print("Boss animation checks ",checks,", failed ",failures)
	app.sound.stop_all()
	app.queue_free()
	# A long last render can consume the timer in one frame. First let the
	# queued scene removal run, then drain two mixer buffers across frames.
	await process_frame
	await process_frame
	await create_timer(maxf(.2,AudioServer.get_output_latency()*2.)).timeout
	await process_frame
	quit(int(failures>0))

func pose(rig:Rig) -> Array:
	var joints:Array=[rig,rig.body,rig.mask_node]
	joints.append_array(rig.arms)
	joints.append_array(rig.feet)
	if rig.tail: joints.append(rig.tail)
	var transforms:=[]
	for part:Node3D in joints:
		var t:=part.transform
		check(t.is_finite() and t.basis.determinant()>.0000001,"valid joint")
		transforms.append(t)
	return transforms

func play(stage:int,interrupt:bool):
	cue="%02d-%s"%[stage+1,"parry" if interrupt else "release"]
	app.level=stage
	app.mode=B.PRACTICE
	app.pact=0
	app.start_fresh(true)
	app.launch()
	var b:=app.game
	var foe:Dictionary
	var act:=""
	var early:=[]
	var tick:=0
	var count:=0
	var target:=2 if stage==15 and not interrupt else 1
	while b.phase==B.LIVE and tick<450 and count<target:
		app.step(B.STEP)
		tick+=1
		foe=b.lead_boss()
		if foe.is_empty(): continue
		var rig:Rig=app.board.agents[foe.id]
		if foe.windup<=0.: continue
		if act=="":
			act=foe.action
			check(foe.kind==A.BOSSES[stage/4],"chapter leader")
			check(act==(["召唤","震地","夜袭","夜袭"][stage/4] if count==0 else "震地"),"move order")
			early=pose(rig)
			continue
		if foe.windup>.48: continue
		var armed:=pose(rig)
		check(not early[3].is_equal_approx(armed[3]),"telegraph uses shoulder joint")
		app.act("pause")
		var time:float=foe.windup
		app.step(.15)
		var held:=pose(rig)
		for i in held.size(): check(held[i].is_equal_approx(armed[i]),"paused animation")
		check(foe.windup==time and app.pop=="pause","pause freezes telegraph")
		app.go_back()
		await snap("tell-%d"%count)
		if interrupt:
			app.act("spell:2")
			app.cast_at(foe.p)
			app.step(.11)
			check(foe.windup<=0. and foe.root>0. and foe.shield==0. and b.counters==1,"exposed")
			check(rig.stagger>1.8 and rig.power_left<=0.,"interrupted motion")
		else:
			while foe.windup>0. and tick<480 and b.mobs.has(foe.id) and b.phase==B.LIVE:
				app.step(B.STEP)
				tick+=1
			app.step(.1)
			check(rig.power_name==act and rig.power_left>0.,"follow-through "+act)
		check(not pose(rig)[1].is_equal_approx(armed[1]),"torso release")
		await snap("impact-%d"%count)
		for i in 13: app.step(B.STEP)
		if interrupt: check(rig.stagger>0. and rig.mask_node.scale.y<.3,"stagger held")
		else: check(rig.power_left<=0.,"returned to gait")
		count+=1
		act=""
	check(count==target,"attack count %d/%d"%[count,target])
	print(cue," counts ",count," at ",tick)
