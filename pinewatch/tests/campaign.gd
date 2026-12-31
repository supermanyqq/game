## Play through all maps using public actions and a known seed per level.
## This verifies existence of a successful line, not human success rates.
extends SceneTree
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const Pilot=preload("res://tests/pilot.gd")
var failures:=0
var stages:=0
var attempts:=0

func _initialize():
	var full:="full" in OS.get_cmdline_user_args()
	var first:=0
	if "hard" in OS.get_cmdline_user_args(): first=2
	for rule in [B.STORY,B.HEROIC]:
		for risk in range(first,3 if full or first==2 else 1):
			var stars:=0
			var countered:=0
			for i in A.COUNT:
				var result:=clear_map(i,rule,risk)
				if result.is_empty():
					failures+=1
					printerr("Could not clear ",A.name_at(i)," ",A.MODE[rule],A.PACTS[risk])
				else:
					stars+=result[0]
					countered+=result[1]
					print("OK ",i+1," deck ",result[2]," strategy ",result[3]," stars ",result[0])
				stages+=1
			print(A.MODE[rule]," ",A.PACTS[risk]," verified stars ",stars," counters ",countered)
	if full:
		for i in A.COUNT:
			stages+=1
			if clear_map(i,B.ENDLESS,0).is_empty():
				failures+=1
				printerr("Could not reach endless wave 6 at ",A.name_at(i))
	print("Map/mode checks ",stages,", failed ",failures,", playthroughs ",attempts)
	quit(int(failures!=0))

func clear_map(i:int,rule:int,risk:int) -> Array:
	var upgrades:=Pilot.upgrades(i,rule)
	var decks:=[A.recommend(i,rule,risk)]
	for id in A.DECKS.size():
		if id not in decks: decks.append(id)
	for preset in decks:
		for plan in [0,1,3,2]:
			var game:=B.new(i,rule,risk,upgrades,A.DECKS[preset][1],174+i)
			var pilot:=Pilot.new()
			pilot.setup(game,plan)
			pilot.run(6 if rule==B.ENDLESS else 0)
			attempts+=1
			if rule==B.ENDLESS and game.phase==B.PREP and game.completed>=5:
				return [0,game.counters,preset,plan]
			if rule!=B.ENDLESS and game.phase==B.WIN and (risk>0 or game.stars()==3):
				return [game.stars(),game.counters,preset,plan]
	return []
