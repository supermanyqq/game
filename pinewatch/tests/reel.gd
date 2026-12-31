## Deterministic in-engine gameplay montage. Cue points cut between actual
## campaign waves. The pilot only buys towers or casts through public actions.
## Run with --fixed-fps 30 --write-movie build/crossroads.avi -s tests/reel.gd
extends SceneTree
const App=preload("res://main.gd")
const RootScene=preload("res://main.tscn")
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const Pilot=preload("res://tests/pilot.gd")
const FRAME:=1./30.
var app:App
var pilot:Pilot
var archive:=""
var limit:=1511+126+60+252+60
var reactions:={}
var spell_ids:={}
var bad:=false
var target:=Vector2.ZERO

func _initialize():
	record.call_deferred()

func record():
	var args:=OS.get_cmdline_user_args()
	if args.size()>=1: archive=args[0]
	if args.size()>=2: limit=mini(limit,int(args[1]))
	app=RootScene.instantiate()
	app.test_run=true
	root.add_child(app)
	app.set_process(false)
	app.profile.options.tips=false
	app.seed_rng.seed=174
	var audit:=archive=="--audit"
	if audit: app.sound.suspend(true)
	for frame in range(limit+1):
		direct(frame)
		app.step(FRAME)
		if app.fx:
			for track in app.fx.tracks:
				var e:Dictionary=track.e
				if e.type=="spell": spell_ids[e.id]=true
				elif e.type=="combo" and not reactions.has(e.kind):
					print("Reaction ",A.CHAINS[e.kind][1]," at ",frame)
					reactions[e.kind]=true
		if audit:
			if frame%75==0: await process_frame
			continue
		if not archive.is_empty():
			if frame%15!=0: continue
			await process_frame
			await RenderingServer.frame_post_draw
			var err:=root.get_texture().get_image().save_png(archive+"/f%04d.png"%frame)
			if err!=OK: bad=true
		else:
			await process_frame
		if frame%60==0:
			var b:=app.game
			if b: print(frame," / ",limit," map ",b.level+1," wave ",b.wave," mobs ",b.mobs.size()," casts ",b.casts," breaks ",b.counters," ",app.pop)
			else: print(frame," / ",limit," ",app.scene," ",app.pop)
	print("Montage complete. Frames: ",limit+1,". Spells ",spell_ids.size(),", chains ",reactions.size())
	if limit==2009 and (spell_ids.size()!=A.SPELL.size() or reactions.size()!=A.CHAINS.size()):
		printerr("Missing actions from reel: ",spell_ids.keys()," / ",reactions.keys())
		bad=true
	app.sound.stop_all()
	app.queue_free()
	if not archive.is_empty():
		await process_frame
		await process_frame
		await create_timer(.2).timeout
	quit(int(bad))

func prepare(stage:int,wave:int,risk:int,hand:Array,strategy:int,dress:int,start:=true):
	var b:=B.new(stage-1,B.STORY,risk,Pilot.upgrades(stage-1,0),hand,173+stage)
	pilot=Pilot.new()
	pilot.setup(b,strategy)
	# Save mana by deliberately holding spells on the preceding wave.
	pilot.run(wave-1)
	pilot.active=false
	pilot.run(wave)
	pilot.active=true
	pilot.prepare()
	b.events.clear()
	if b.phase!=B.PREP or b.wave!=wave-1:
		printerr("Could not reach stage ",stage," wave ",wave," via normal play")
		bad=true
		return
	app.profile.dress=dress
	app.enter_board(b)
	if start: app.launch()

func place(site:int,kind:int):
	app.field_tap(app.board.point(app.game.place(site)))
	if kind>=0: app.act("build:%d"%kind)

func group(gate:=-1) -> Vector2:
	var b:=app.game
	var best_score:=-1.
	var p:=b.trail.entries[0]
	for e in b.mobs.values():
		if gate>=0 and b.trail.gate_for(e.lane)!=gate: continue
		var score:=0.
		for other in b.mobs.values():
			if other.p.distance_to(e.p)<1.9: score+=1.
		if e.boss: score+=1.
		score+=clampf(1.-e.left/b.trail.lengths[e.lane],0.,1.)
		if score>best_score:
			best_score=score
			p=e.p+b.trail.heading(e.lane,e.dist)*.51
	return p

func magic(spell:int,p:Vector2):
	if app.game.ready_spell(spell):
		app.act("spell:%d"%spell)
		if spell not in [5,7]: app.cast_at(p)
	else:
		bad=true
		printerr("Cannot cast spell ",spell," mana ",app.game.mana," cooldown ",app.game.cd[spell])

func parry(spells:Array):
	var b:=app.game
	var boss:=b.lead_boss()
	if boss.is_empty(): return
	if boss.windup>0. and boss.windup<1.12:
		for id in spells:
			if b.ready_spell(id):
				magic(id,boss.p)
				return

func direct(frame:int):
	# Insert a few short scenes without changing the timing of combat inputs.
	if frame>=81:
		if frame<207:
			match frame-81:
				0: app.act("guide")
				21: app.act("page:1")
				37: app.act("info:23")
				51: app.act("demo")
				118: app.go_back()
			return
		frame-=126
	if frame>=117:
		if frame<177:
			match frame-117:
				0: app.act("equip")
				51: app.go_back()
			return
		frame-=60
	# Root the tree at a bottleneck, then follow a poison cloud with lightning.
	if frame>=946:
		if frame<1198:
			match frame-946:
				0: prepare(12,4,0,[8,1,6,2],1,2)
				20: app.speed=2
				54:
					app.speed=1
					target=group()
					magic(8,target)
				85: magic(1,target)
				119: app.speed=2
				162:
					app.speed=1
					target=group()
					magic(6,target)
				181:
					var victim:=group()
					for e in app.game.mobs.values():
						if e.poison>0.:
							victim=e.p
							break
					magic(2,victim)
			return
		frame-=252
	if frame>=1138:
		if frame<1198:
			match frame-1138:
				0:
					prepare(16,12,0,[0,1,2,3],3,3,false)
					app.act("forecast")
				52: app.go_back()
			return
		frame-=60
	# A separate four-gate excerpt showcases movement and whole-map casting.
	if frame>=946 and frame<1138:
		match frame-946:
			0: prepare(15,5,0,[7,6,5,3],1,4)
			34: app.speed=2
			59: magic(6,group(2))
			132: app.speed=1
			102: magic(7,group())
			163: magic(5,group())
		return
	var i:=frame if frame<946 else frame-192
	match i:
		48: app.act("world")
		81: app.act("stage:0")
		117: app.act("enter")
		139: place(0,-1)
		157: app.build_info=0
		170: app.act("build:0")
		188: place(1,1)
		202: app.act("move")
		215: place(0,-1)
		227: app.act("bell")
		263: app.act("route:0")
		276: app.act("wave")
		335: prepare(3,3,1,[0,1,2,3],0,0)
		417:
			if app.game.ready_spell(3):
				target=group()
				app.arm_spell(3)
				app.update_target(app.board.point(target))
		439:
			if app.aim==3: app.cast_at(target)
		445: magic(0,target)
		488: magic(1,group())
		516: prepare(8,8,0,[0,1,2,3],0,1)
		578: magic(1,group(1))
		643: magic(3,group(2))
		742: prepare(11,4,0,[4,6,8,9],1,2)
		779: magic(9,app.game.trail.point(3,4.5))
		818: magic(4,app.game.trail.point(3,4.5))
		878: magic(8,group(3))
		946: app.launch()
		1008: magic(3,group(2))
		1053: magic(0,group(2))
		1156: magic(1,group(3))
		1200: end_battle()
	if i>=516 and i<742: parry([2,0])
	if i>=946 and i<1200: parry([2,1,0])
	if i==360 or i==755 or i==963: app.act("speed")
	if i==414 or i==775 or i==994: app.speed=1

func end_battle():
	# Play the rest of this wave off-camera rather than synthesizing a result.
	var b:=app.game
	var ticks:=0
	while b.phase==B.LIVE and ticks<2600:
		if ticks%12==0: pilot.react()
		if ticks%40==0: pilot.shop()
		b.tick()
		if b.phase==B.LIVE: b.events.clear()
		ticks+=1
	print("Finale ",b.stars()," stars, ",b.counters," counters and ",b.kills," defeats")
	if b.phase!=B.WIN:
		bad=true
		printerr("Final wave not won")
	app.flush_events()
	app.fx.tracks.clear()
	app.board.sync(.4)
	app.result_delay=.06
