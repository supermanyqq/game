## Hand-authored assault beats. Each beat picks squads for simultaneous gates.
## Preview and spawning consume the exact same immutable schedule.
extends RefCounted
const A = preload("res://core/atlas.gd")
const Trails = preload("res://core/trails.gd")
const ORDERS = [
	["aa","ar","ra","aa","ar"],
	["ar","ra","ah","rh","hr"],
	["haq","arh","rqa","qha","hqr","qqr"],
	["dah","aqr","drq","hqa","rhd","qda","hqd"],
	["fra","qfh","fdr","haf","rff","dhq","qfr"],
	["lg","fg","lh","qf","gd","rl","hl","fg"],
	["ter","lht","feg","ged","tlh","ftq","ret","dgl"],
	["hrt","ehd","lgf","hdf","etg","fdq","lhr","het"],
	["shi","sth","srh","she","fsd","lhg","rse","hts"],
	["isf","qsi","hie","rfu","uis","seg","tiu","ugi","sui"],
	["msuf","mihl","ehmf","fsir","ushl","mget","udis","fhmi","msuh"],
	["mif","efs","lgu","ith","mfs","rie","uil","hmg","sft","imu"],
	["puh","vms","pif","uge","svd","ipm","hvt","mpu","plv"],
	["civ","phu","cmi","shg","vge","pcl","fsc","cvm","ldp","cpu"],
	["vpci","cput","sfvg","emiv","fhmp","dvcp","icvu","gmls","vpci","sfpv"],
	["cmvg","ifpu","svmt","lhci","spfd","mvgi","cdpu","vfms","icpl","phcv","vmuc","vcpi"]]
const SQUADS = {
	"a":[0,0,0,0,0,0,0,0],
	"r":[1,0,0,1,0,1,1,0],
	"h":[2,0,0,2,0,1,2],
	"q":[3,1,0,3,0,3,1],
	"d":[0,11,0,1,0,2,1],
	"f":[4,0,4,1,4,4,2],
	"l":[2,5,3,0,2,5,1],
	"g":[12,4,12,0,4,1],
	"t":[13,1,13,11,1,13,1],
	"e":[15,2,0,15,3,15],
	"s":[6,2,0,6,5,2,6],
	"i":[6,14,1,5,0,14,2],
	"u":[17,2,11,17,1,2,17],
	"m":[18,4,19,18,6,19,1],
	"p":[20,1,2,19,11,6,5],
	"v":[22,4,12,19,22,4],
	"c":[17,21,6,13,2,21,1]}
const RHYTHM = ["齐袭","接力","潮涌","突围"]

static func cycle(level:int,wave:int) -> int:
	return (wave+level-1)%4

static func boss_for(level:int,wave:int,mode:int) -> int:
	if mode==2:
		return A.BOSSES[(wave/5+level/4-1)%4] if wave%5==0 else -1
	if level%4==3 and wave==A.WAVES[level]: return A.boss(level)
	if mode==1 and wave==A.WAVES[level]-1: return A.BOSSES[maxi(0,level/4-1)]
	return -1

static func formation(t:Trails,wave:int,mode:int,pact:int) -> Array:
	var level:=t.level
	var endless:=mode==2
	var hero:=mode==1
	var size:=t.entries.size()
	var tier:int=mini(15,level+wave/2) if endless else level
	var row:Array=ORDERS[tier]
	var beat:String=row[(wave-1)%row.size()]
	var count:=10+level+int(wave*1.55)+int(2.7*pact)
	if level==0: count=8+wave*2
	if hero: count+=4+level/4
	# Late rosters already contain heavy units. Let all gates open, but split
	# their first reinforcements across waves rather than front-loading the level.
	if wave<4 and level>=5:
		count-=roundi((4-wave)*(level/8.0+pact*0.62+(0.85 if hero else 0.)))
	if endless: count=mini(70,20+wave*2)
	var boss:=boss_for(level,wave,mode)
	var rhythm:=cycle(level,wave)
	var schedule:=[]
	var elite_every:=20 if level>=8 else 50
	if hero: elite_every=10
	if pact>0: elite_every=9 if pact==1 else 5
	if endless: elite_every=maxi(4,12-wave/3)
	var step:=clampf(1.04-0.012*level-0.021*wave,0.45,0.99)
	var clocks:=[]
	for gate in size:
		var rank:=(gate+wave-1)%size
		var offset:float=0.1+rank*[0.21,1.82,0.45,0.31][rhythm]
		clocks.append(offset)
	var branch:=(wave-1)%2
	for i in count:
		var group:=i/size
		var gate:=i%size
		var idx:=(gate+(wave-1)/2)%beat.length()
		var roster:Array=SQUADS[beat[idx]]
		var kind:int=roster[group%roster.size()]
		if level==0 and wave==1: kind=0
		if hero and group%6==4:
			kind=[11,13,14,21][level/4]
		if endless and group%7==3: kind=[6,11,13,19,17,22,5,21][(gate+wave)%8]
		var lane:=gate+1
		if gate==0:
			lane=branch
			branch=1-branch
		var elite:bool=((i+wave*2+1)%elite_every==0) and (level>2 or hero or endless or pact>0)
		schedule.append({"at":float(clocks[gate]),"kind":kind,"gate":gate,"lane":lane,"elite":elite,"order":i})
		var pace:float=step*[1.0,0.87,0.69,1.11][rhythm]
		if rhythm==2 and group%4==3: pace+=1.63
		if rhythm==3 and gate==wave%size: pace*=0.65
		if group%6==5: pace+=1.4
		clocks[gate]+=pace
	if boss>=0:
		var first_lane:=0 if t.lengths[0]>=t.lengths[1] else 1
		schedule.append({"at":1.15,"kind":boss,"gate":0,"lane":first_lane,"elite":false,"order":count})
	schedule.sort_custom(func(a,b): return a.at<b.at or (a.at==b.at and a.order<b.order))
	return schedule

static func summary(t:Trails,wave:int,mode:int,pact:int) -> Array:
	var groups:=[]
	for i in t.entries.size(): groups.append({})
	for e in formation(t,wave,mode,pact):
		var g:Dictionary=groups[e.gate]
		if not g.has(e.kind): g[e.kind]=[0,0]
		g[e.kind][0]+=1
		if e.elite: g[e.kind][1]+=1
	return groups
