## Only this object touches the player file. Store a new file before rotating
## the previous copy. Practice never consumes a campaign checkpoint.
extends RefCounted
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const DEFAULTS={"music":true,"effects":true,"vibrate":true,"detail":true,"motion":true,"auto":false,"tips":true}
const VERSION=2
var options:=DEFAULTS.duplicate()
var story:=[]
var heroic:=[]
var danger:=[]
var records:=[]
var talents:=[0,0,0,0]
var hand:=A.LOADOUT.duplicate()
var medals:=[]
var dress:=0
var checkpoint:={}
var file_path:String
var last_error:=OK
var recovered:=false
var new_medals:=[]
var new_stars:=0
var new_record:=false
var attempts:=0

func _init(path:="user://crossroads.save"):
	file_path=path
	for a in [story,heroic,danger,records]:
		a.resize(A.COUNT)
		a.fill(0)
	if path.is_empty(): return
	var failed:=false
	for suffix in ["",".new",".bak"]:
		var name:String=file_path+suffix
		if not FileAccess.file_exists(name): continue
		var f:=FileAccess.open(name,FileAccess.READ)
		if f and f.get_length()>=12 and f.get_length()<=512*1024:
			var data=f.get_var(false)
			f.close()
			if load_data(data):
				recovered=failed
				return
		failed=true
	if failed: last_error=ERR_FILE_CORRUPT

func valid_list(values,limit:int,count:=-1,unique:=false) -> bool:
	if not values is Array or (count>=0 and values.size()!=count): return false
	var set:={}
	for v in values:
		if not v is int or v<0 or v>=limit or (unique and set.has(v)): return false
		set[v]=true
	return true

func valid_run(s:Dictionary) -> bool:
	if s.is_empty(): return true
	if not valid_list([s.get("level")],A.COUNT) or not valid_list([s.get("mode"),s.get("pact")],3): return false
	if not valid_list(s.get("talents"),5,4) or not valid_list(s.get("hand"),10,4,true): return false
	if not valid_list(s.get("boons"),16,-1,true) or not valid_list(s.get("offers"),16,-1,true): return false
	var sample:=B.new(s.level,s.mode,s.pact,s.talents,s.hand)
	var shape:=sample.snapshot()
	for name in shape:
		if not s.has(name) or typeof(s[name])!=typeof(shape[name]): return false
	if s.phase not in [B.PREP,B.GIFT] or s.wave<0 or s.wave>10000: return false
	if s.phase==B.GIFT and (s.offers.is_empty() or s.offers.size()>3): return false
	if s.health<=0 or s.health>sample.maximum or s.coins<0: return false
	if s.cd.size()!=10 or s.bell not in [-1,0,1]: return false
	for v in s.cd:
		if not v is float or not is_finite(v): return false
	if s.captain!=-1 and not s.towers.has(s.captain): return false
	sample.build(0,0)
	var model:Dictionary=sample.towers[0]
	for i in s.towers:
		if not valid_list([i],sample.trail.sites.size()) or not s.towers[i] is Dictionary: return false
		var t:Dictionary=s.towers[i]
		for key in model:
			if not t.has(key) or typeof(t[key])!=typeof(model[key]): return false
		if t.site!=i or t.kind not in range(6) or t.tier not in [1,2,3] or t.focus not in range(5): return false
		if t.tier==3 and t.branch not in [0,1]: return false
		if t.tier<3 and t.branch!=-1: return false
	return true

func load_data(d) -> bool:
	if not d is Dictionary or d.get("version")!=VERSION: return false
	for key in ["story","heroic","danger"]:
		if not valid_list(d.get(key),4,A.COUNT): return false
	if not valid_list(d.get("records"),100000,A.COUNT): return false
	if not valid_list(d.get("talents"),5,4) or not valid_list(d.get("hand"),10,4,true): return false
	if not valid_list(d.get("medals"),A.MEDALS.size(),-1,true): return false
	if not valid_list([d.get("dress")],A.OUTFIT.size()) or not d.get("options") is Dictionary: return false
	if not d.get("checkpoint") is Dictionary or not valid_run(d.checkpoint): return false
	for key in DEFAULTS:
		if not d.options.get(key) is bool: return false
	for key in ["options","story","heroic","danger","records","talents","hand","medals","dress","checkpoint"]:
		set(key,d[key])
	if d.get("attempts") is int: attempts=d.attempts
	if not dressed(dress): dress=0
	if points()<0: talents=[0,0,0,0]
	return true

func save() -> bool:
	if file_path.is_empty(): return true
	var data:={"version":VERSION}
	for key in ["options","story","heroic","danger","records","talents","hand","medals","dress","checkpoint","attempts"]:
		data[key]=get(key)
	var temp:=file_path+".new"
	var backup:=file_path+".bak"
	var out:=FileAccess.open(temp,FileAccess.WRITE)
	if not out:
		last_error=FileAccess.get_open_error()
		return false
	out.store_var(data,false)
	out.flush()
	last_error=out.get_error()
	out.close()
	if last_error!=OK: return false
	if FileAccess.file_exists(file_path) and not recovered:
		last_error=DirAccess.rename_absolute(file_path,backup)
		if last_error!=OK: return false
	last_error=DirAccess.rename_absolute(temp,file_path)
	if last_error==OK: recovered=false
	return last_error==OK

func remember(b:B):
	if b.mode==B.PRACTICE or b.phase not in [B.PREP,B.GIFT]: return
	checkpoint=b.snapshot()
	if b.mode==B.ENDLESS: records[b.level]=maxi(records[b.level],b.completed)
	save()

func resume_run() -> B:
	if checkpoint.is_empty(): return null
	var s:=checkpoint
	var game:=B.new(s.level,s.mode,s.pact,s.talents,s.hand)
	game.restore(s.duplicate(true))
	return game

func stars() -> int:
	var n:=0
	for v in story: n+=v
	return n

func frontier() -> int:
	for i in A.COUNT:
		if story[i]==0: return i
	return A.COUNT-1

func open(level:int,mode:int=0) -> bool:
	if level<0 or level>=A.COUNT: return false
	if mode==B.PRACTICE: return true
	if mode==B.STORY: return level==0 or story[level-1]>0
	return story[level]>0

func points() -> int:
	var n:=stars()
	for v in talents:
		for i in v: n-=A.FEES[i]
	return n

func invest(i:int) -> bool:
	if i<0 or i>=talents.size() or talents[i]>=4 or points()<A.FEES[talents[i]]: return false
	talents[i]+=1
	save()
	return true

func refund():
	talents=[0,0,0,0]
	save()

func dressed(i:int) -> bool:
	return i==0 or (i>0 and i<A.OUTFIT.size() and story[i*4-1]>0)

func medal(id:int,earned:bool):
	if earned and id not in medals:
		medals.append(id)
		new_medals.append(id)

func finish(b:B):
	new_medals.clear()
	new_stars=0
	new_record=false
	if b.mode==B.PRACTICE or b.phase not in [B.WIN,B.LOSE]: return
	checkpoint={}
	var win:=b.phase==B.WIN
	var i:=b.level
	if b.mode==B.ENDLESS:
		new_record=b.completed>0 and b.completed>=records[i]
		records[i]=maxi(records[i],b.completed)
	if win:
		if b.mode==B.STORY:
			new_stars=maxi(0,b.stars()-story[i])
			story[i]=maxi(story[i],b.stars())
		elif b.mode==B.HEROIC: heroic[i]=maxi(heroic[i],b.stars())
		danger[i]=maxi(danger[i],b.pact+1)
	var count:=0
	for t in b.towers.values():
		if t.linked: count+=1
	medal(0,win and b.mode==B.STORY)
	medal(1,win and b.health==b.maximum)
	medal(2,win and count>=4)
	medal(3,b.redirects>=10)
	medal(4,b.rushes>=3)
	medal(5,b.casts>=12)
	medal(6,win and b.mode==B.HEROIC)
	medal(7,b.mode==B.ENDLESS and b.completed>=15)
	medal(8,win and i==15)
	medal(9,stars()==48)
	medal(10,win and b.pact==2)
	medal(11,b.swaps>=6)
	save()
