## The paths in each row are complete walks on the same board. The first two
## share an entrance; at the bell they fork. Each remaining walk has its own gate.
##   A B C D E F G
##   H I J K L M N
##   O P Q R S T U
##   V W X Y Z a b
extends RefCounted
const A = preload("res://core/atlas.gd")
const WALKS = [
	["HIBCDKRYZaTMN","HIPQRYZaTMN","VWPQRYZaTMN"],
	["OPQJCDELSTU","OPQXYZSTU","ABIJCDELSTU"],
	["ABCJQRSLMTab","ABCJKLMTab","GFEDKLMTab","VWXQRSLMTab"],
	["VWPIJCDKLSTU","VWPIJQRYZSTU","AHIJCDKLSTU"],
	["NMLKDCBIPOV","NMLKRYXQPOV","baTSRYXQPOV","FEDCBIPOV"],
	["VWXQJIBCDEFMN","VWXQRKLSTabUN","OPQJKLEFMN"],
	["ABIPQJKDEFG","ABIPQRYZaTMFG","HIPQJKDEFG","bUTSLKDEFG"],
	["HIJKLMTSZYXWV","HIJQRSZYXWV","GFMTSZYXWV","EDKRSZYXWV"],
	["ABCJKRYZaTUN","ABCJKLEFMN","VWPQRYZaTUN","OPIJKLEFMN"],
	["baTSLKJIBAH","baTSRYXQPIH","GNMLKJIBAH","ZYXQPIH"],
	["OPQJCBAHI","OPQRKDCBAHI","UTSRKDCBAHI","FGNMLKJCBAHI","VWXQJCBAHI"],
	["NMFEDKRSZab","NMFEDCBIPQXYZab","AHIJKRSZab","VWPQXYZab"],
	["UTMLKJQXWPIBA","UTMLEDCBA","ZYXWPIBA","GNMLKJQXWPIBA"],
	["AHIPQJCDELMN","AHIPQRYZaTMN","VWXQJCDELMN","GFELSTUN"],
	["GFEDKJIPWXYZSTUN","GFEDKRYZSTUN","VWXYZSTUN","OPQRYZSTUN","ABCJQRYZSTUN"],
	["AHIPQJCDKR","AHIPWXYR","GNUTMFEDKR","baZSLEDKR","VWXQJCDKR"]
]

const NX = 7
const X_STEP = 3.14
const Y_STEP = 2.72
const CODES = "ABCDEFGHIJKLMNOPQRSTUVWXYZab"
var nodes := {}
var steps := []
var lanes: Array[Curve2D] = []
var lengths: Array[float] = []
var entries := PackedVector2Array()
var sites := PackedVector2Array()
var exit_pos: Vector2
var fork_pos: Vector2
var fork_dist: float
var fork_code: String
var edges := {}
var level: int

func _init(index:int):
	level=index
	# Shift whole grid-lines, so pads keep enough room on both sides.
	for i in 28:
		var x:=i%NX
		var y:=i/NX
		var px:float=(x-3)*X_STEP + (0.0 if x in [0,6] else 0.27*sin(x*2.4+level*1.29))
		var py:float=(y-1.5)*Y_STEP + (0.0 if y in [0,3] else 0.14*cos(y*2.56-level*1.5))
		nodes[CODES[i]]=Vector2(px,py)
	for walk in WALKS[level]:
		var s:String=walk.replace(" ","")
		steps.append(s)
		for j in s.length()-1:
			var a:=s[j]
			var b:=s[j+1]
			for v in [a,b]:
				if not edges.has(v): edges[v]=[]
			if b not in edges[a]: edges[a].append(b)
			if a not in edges[b]: edges[b].append(a)
	var match_count:=0
	while steps[0][match_count]==steps[1][match_count]:
		match_count+=1
	fork_code=steps[0][match_count-1]
	fork_pos=nodes[fork_code]
	for s in steps:
		var path:=_curve(s)
		lanes.append(path)
		lengths.append(path.get_baked_length())
		var p:Vector2=nodes[s[0]]
		if p not in entries: entries.append(p)
	exit_pos=nodes[steps[0][-1]]
	fork_dist=lanes[0].get_closest_offset(fork_pos)
	_place_pads()

func _curve(s:String) -> Curve2D:
	var curve:=Curve2D.new()
	curve.bake_interval=0.085
	for j in s.length():
		var p:Vector2=nodes[s[j]]
		if j==0 or j==s.length()-1 or edges[s[j]].size()>2:
			curve.add_point(p)
			continue
		var a:=p.move_toward(nodes[s[j-1]],0.81)
		var b:=p.move_toward(nodes[s[j+1]],0.81)
		for u in 9:
			var t:=u/8.0
			curve.add_point(a.lerp(p,t).lerp(p.lerp(b,t),t))
	return curve

func _place_pads():
	# A deterministic coverage score, then a spreading penalty to avoid clusters.
	var potentials:=[]
	for y in 3:
		for x in 6:
			var n:=x+y*7
			var p:Vector2=(nodes[CODES[n]]+nodes[CODES[n+8]])*0.5
			var w:=0.0
			for path in lanes:
				for j in range(0,int(path.get_baked_length()*2)):
					var d:=path.sample_baked(j*0.5).distance_to(p)
					if d<3.46:
						w+=0.37 if path!=lanes[1] else 0.29
			if w<0.01: continue
			potentials.append({"p":p,"w":w+0.02*sin((level+1)*(n+3))})
	for i in mini(potentials.size(),9+level/4+(1 if level%4==3 else 0)):
		var best:=-1
		var score:=-INF
		for j in potentials.size():
			var p:Vector2=potentials[j].p
			var w:float=potentials[j].w
			for other in sites:
				var d:=other.distance_to(p)
				if d<3.56: w-=3.1+level*0.19
				elif d<4.55: w-=0.46
			if w>score:
				best=j
				score=w
		sites.append(potentials.pop_at(best).p)

func point(lane:int,d:float) -> Vector2:
	return lanes[lane].sample_baked(clampf(d,0,lengths[lane]))

func heading(lane:int,d:float) -> Vector2:
	return (point(lane,d+0.27)-point(lane,d-0.27)).normalized()

func gate_for(lane:int) -> int:
	return maxi(0,lane-1)
