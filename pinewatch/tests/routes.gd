extends SceneTree
const Trails=preload("res://core/trails.gd")
const A=preload("res://core/atlas.gd")
const Waves=preload("res://core/waves.gd")
var checks:=0
var failures:=0
func check(ok:bool,info:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(info)
func _initialize():
	var seen:={}
	for level in A.COUNT:
		var t:=Trails.new(level)
		var id:String=A.NAMES[level]+" "
		print("%s %d gates %d pads fork %.1f  "%[id,t.entries.size(),t.sites.size(),t.fork_dist], t.lengths.map(func(d):return snappedf(d,0.1)))
		check(t.entries.size()>=2 and t.entries.size()<5,id+"portal count")
		check(t.fork_dist>1 and t.lanes[1].get_closest_offset(t.fork_pos)-t.fork_dist<0.02,id+"fork")
		check(t.edges[t.fork_code].size()>=3,id+"junction")
		check(t.sites.size()>=8,id+"tower slots")
		for i in t.lanes.size():
			check(t.lengths[i]>15,id+"short path")
			check(t.point(i,0).is_equal_approx(t.entries[t.gate_for(i)]),id+"spawn")
			check(t.point(i,t.lengths[i]).distance_to(t.exit_pos)<0.01,id+"exit")
			for e in t.entries:
				if t.gate_for(i)!=t.entries.find(e): check(t.lanes[i].get_closest_point(e).distance_to(e)>1.5,id+"gate on route")
			for p in t.sites:
				check(t.lanes[i].get_closest_point(p).distance_to(p)>1.14,id+"pad too close "+str(p))
		for segment in 10:
			var d:=t.fork_dist*segment/10.0
			check(t.point(0,d).distance_to(t.point(1,d))<0.01,id+"divergent paths")
		for mode in 3:
			for wave in range(1,(18 if mode==2 else A.WAVES[level])+1):
				var schedule:=Waves.formation(t,wave,mode,0)
				var last:=-1.
				var gates:={}
				var choices:={}
				for e in schedule:
					check(e.at>=last and e.at<30,id+"schedule")
					last=e.at
					check(t.gate_for(e.lane)==e.gate,id+"lane mismatch")
					if mode==0: seen[e.kind]=true
					if e.gate==0: choices[e.lane]=true
					gates[e.gate]=true
				check(choices.size()==2 and gates.size()==t.entries.size(),id+"gate idle")
	for i in A.FOES.size():
		check(i in [10,16] or i in seen,"Never spawned: "+A.FOES[i])
	print("Route checks: %d, %d failures"%[checks,failures])
	quit(1 if failures else 0)
