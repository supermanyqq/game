## Verify every practice finale with public actions and the suggested hand.
## Compare with a no-input control using the identical starting defenses.
extends SceneTree
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const D=preload("res://core/drills.gd")
const Profile=preload("res://core/profile.gd")
const Pilot=preload("res://tests/pilot.gd")
var profile:=Profile.new("")
var bad:=0
var runs:=0
var counters:=0

func check(ok:bool,condition:String):
	if not ok:
		printerr("FAIL ",condition)
		bad+=1

func _initialize():
	var story:=B.new(0)
	story.build(0,0)
	profile.remember(story)
	var initial:=profile.checkpoint.duplicate(true)
	for rule in [B.STORY,B.HEROIC,B.ENDLESS]:
		var main:=B.new(15,rule)
		check(not D.prepare(main) and main.wave==0 and main.towers.is_empty(),"drills never enter campaign")
	var passive:=0
	var active:=0
	var perfect:=0
	for i in A.COUNT:
		for risk in 3:
			if risk==0:
				var control:=play(i,risk,false)
				passive+=int(control>0)
				check(control<3,"free perfect victory on "+A.name_at(i))
			var stars:=play(i,risk,true)
			active+=int(stars>0)
			if risk==0: perfect+=int(stars==3)
			check(stars>0,A.name_at(i)+" / "+A.PACTS[risk])
			check(profile.stars()==0 and profile.checkpoint==initial,"no star or checkpoint changes")
	check(passive<4,"too many no-input wins")
	check(perfect==A.COUNT,"standard drills can be perfected")
	print("Drills cleared ",active,"/48, standard 3-stars ",perfect,"/16, idle victories ",passive,
		"/16, counters ",counters,", runs ",runs,", failed ",bad)
	quit(int(bad>0))

func play(i:int,risk:int,active:bool) -> int:
	var hand:Array=A.DECKS[A.recommend(i,B.PRACTICE,risk)][1]
	var b:=B.new(i,B.PRACTICE,risk,[0,0,0,0],hand,174+i)
	check(D.prepare(b) and b.final_drill and b.wave+1==b.total and b.waves_defended()==0,"drill selection")
	check(not D.prepare(b) and b.boons.size()==b.total/3,"drill guard")
	check(b.captain>=0 and b.towers.has(b.captain) and b.towers.size()==D.FORMATIONS[i].size(),"formations")
	for t in b.towers.values(): check(t.paid==t.refund,"editable formations")
	profile.remember(b)
	var pilot:=Pilot.new()
	pilot.setup(b)
	var ticks:=0
	check(b.launch() and b.wave==b.total,"start final wave")
	while b.phase==B.LIVE and ticks<2400:
		if active and ticks%12==0: pilot.react()
		b.tick()
		b.events.clear()
		ticks+=1
	check(b.phase in [B.LOSE,B.WIN] and b.waves_defended()==int(b.phase==B.WIN),"only count the played wave")
	if active and i%4==3:
		check(b.counters>0,"interrupt "+A.name_at(i))
		counters+=b.counters
	profile.finish(b)
	runs+=1
	return b.stars()
