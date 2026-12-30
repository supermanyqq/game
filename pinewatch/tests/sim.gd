extends SceneTree
const B=preload("res://core/battle.gd")
const Pilot=preload("res://tests/pilot.gd")

func _initialize():
	var opts:=OS.get_cmdline_user_args()
	var mode:=int(opts[0]) if opts.size()>0 else 0
	var pact:=int(opts[1]) if opts.size()>1 else 0
	var styles:=(opts[2] if opts.size()>2 else "012")
	var seed_n:=int(opts[3]) if opts.size()>3 else 174
	var spells:=(opts[4] if opts.size()>4 else "0123")
	var hand:=[]
	for c in spells: hand.append(int(c))
	var start:=int(opts[5])-1 if opts.size()>5 else 0
	var end:=int(opts[6]) if opts.size()>6 else 16
	for level in range(start,end):
		var out:="%02d "%(level+1)
		for c in styles:
			var pro:bool=c!="x"
			var u:=Pilot.upgrades(level,mode) if pro else [0,0,0,0]
			var b:=B.new(level,mode,pact,u,hand,seed_n+level)
			var p:=Pilot.new()
			p.setup(b,int(c),pro)
			var result=p.run()
			if result[0]==0 and mode!=2:
				out+=" | %s LOSE w%d/%d %s"%( [c,b.wave,b.total,str(result)] )
			else: out+=" | "+c+" "+str(result)
		print(out)
	quit()
