## Persistence, backup and isolation smoke tests. Never use the player's path.
extends SceneTree
const B=preload("res://core/battle.gd")
const Profile=preload("res://core/profile.gd")
const Pilot=preload("res://tests/pilot.gd")
var bad:=0
var checks:=0

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		print("FAIL ",what)
		bad+=1

func _initialize():
	var path:="user://automated-%d.save"%OS.get_process_id()
	var p:=Profile.new(path)
	check(p.open(0) and p.open(15,B.PRACTICE) and not p.open(1),"locked expedition")
	var b:=B.new(0)
	p.remember(b)
	var pilot:=Pilot.new()
	pilot.setup(b)
	pilot.prepare()
	p.remember(b)
	var copy:=Profile.new(path)
	var saved:=copy.resume_run()
	check(saved!=null and saved.towers.size()==b.towers.size(),"resume built")
	if saved!=null:
		saved.launch()
		check(saved.phase==B.LIVE,"launch")
		check(copy.checkpoint.phase==B.PREP,"snapshot isolated")
	b.launch()
	while b.phase!=B.GIFT and b.phase!=B.LOSE and pilot.ticks<2000: pilot.advance()
	check(b.phase==B.GIFT,"gift reached")
	p.remember(b)
	copy=Profile.new(path)
	saved=copy.resume_run()
	check(saved!=null and saved.phase==B.GIFT and saved.offers==b.offers,"resume identical offers")
	if saved!=null and saved.phase==B.GIFT:
		check(saved.pick(saved.offers[0]),"pick restored gift")
		p.remember(saved)
	var q:=B.new(15,B.PRACTICE)
	q.phase=B.WIN
	p.finish(q)
	p.remember(q)
	check(not p.checkpoint.is_empty() and p.checkpoint.level==0 and p.stars()==0,"practice isolation")
	var w:=FileAccess.open(path,FileAccess.WRITE)
	w.store_string("corrupt")
	w.close()
	copy=Profile.new(path)
	check(copy.recovered and not copy.checkpoint.is_empty(),"recover after interruption")
	check(copy.save(),"save after recovery")
	check(not Profile.new(path).recovered,"new main OK")
	pilot.run()
	check(b.stars()>0,"story won")
	p.finish(b)
	check(p.open(1) and p.open(0,B.HEROIC) and p.open(0,B.ENDLESS) and p.checkpoint.is_empty(),"unlock")
	p.finish(b)
	check(p.points()==b.stars() and p.new_stars==0,"replay")
	check(p.invest(2) and p.points()==b.stars()-1,"invest stars")
	p.refund()
	check(p.points()==b.stars(),"refund")
	check(not p.valid_run({"level":3}),"schema")
	for suffix in ["",".new",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("Profile checks ",checks,", failed ",bad)
	quit(int(bad>0))
