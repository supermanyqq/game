extends SceneTree
const B=preload("res://core/battle.gd")
const P=preload("res://tests/pilot.gd")
func _initialize():
	for m in [[0,0],[1,0],[0,2]]:
		for style in 4:
			var sim:=B.new(15,m[0],m[1],P.upgrades(15,m[0]),([0,2,8,6] if m[1]>0 else [0,1,2,3]),189)
			var pilot:=P.new()
			pilot.setup(sim,style,true)
			var hp:=-1.
			var shields:=0.
			while (sim.live() or sim.phase==B.GIFT) and pilot.ticks<22000:
				var leader:=sim.lead_boss()
				if not leader.is_empty():
					hp=leader.hp/leader.maxhp
					shields=leader.shield/leader.maxhp
				pilot.advance()
			print(m," strat ",style," stars ",sim.stars()," w",sim.wave," missed ",sim.leaked_kind," counters ",sim.counters," boss ",snappedf(hp,.01)," barrier ",snappedf(shields,.01))
	quit()
