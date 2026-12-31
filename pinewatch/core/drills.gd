## A one-wave practice scenario per island. Start with a real, editable
## layout, never with weakened foes. Match the economy of a late campaign.
extends RefCounted
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
# Sites in order of investment. The first tower is also the captain's post.
const FORMATIONS=[
	[1],[0],[0,1],[0,1,2,3,5],
	[0,6,1,2,3],[1,3,2,0,5,9],[1,0,2,3,8,6],[0,1,3,5,2,6],
	[0,8,1,3,4,2],[1,0,9,8,4,2,10],[0,1,3,4,2,6,5],[0,1,4,2,9,11,7,3],
	[0,1,7,2,4,9,11],[0,6,2,8,1,10,11,3,9],[0,1,3,2,8,4,11,5,6],[1,0,2,3,10,8,5,7,4,6,9]]
const TIERS=[
	[1],[1],[1,1],[2,2,1,1,1],
	[1,1,1,1,1],[2,1,1,1,1,1],[2,2,1,1,1,1],[2,2,2,2,1,1],
	[2,2,1,1,1,1],[2,2,2,2,2,2,1],[2,2,2,2,2,1,1],[3,3,3,2,2,2,2,1],
	[2,2,2,2,2,2,2],[3,2,2,2,2,2,2,2,1],[2,2,2,2,2,2,2,1,1],[3,3,3,3,3,3,3,3,3,3,1]]
# On the most expensive late maps the denser elite formation also
# arrives with a small reinforcement to the starting defense.
const VETERAN={12:[3,2,2,2,2,2,2]}
const INFERNO={9:[3,3,2,2,2,2,1],12:[3,3,3,2,2,2,2],13:[3,3,3,2,2,2,2,2,1],14:[3,3,3,2,2,2,2,2,1]}
const TOWERS=[0,1,2,3,5,4,3,0,5,3,0]
const ICE_LINE=[3,2,5,4,0,3]
const BLESSINGS=[
	[10],[7,1],[15,7],[10,7],
	[5,6],[7,2],[0,7],[2,1],
	[6,10],[0,6,1],[6,7,2],[7,0,6],
	[1,2,0],[5,0,1],[6,7,1],[9,2,6,0]]

static func prepare(game:B) -> bool:
	if game.mode!=B.PRACTICE or game.phase!=B.PREP or game.wave!=0 or not game.towers.is_empty():
		return false
	var n:=game.level
	game.final_drill=true
	game.wave=game.total-1
	game.boons=BLESSINGS[n].duplicate()
	# Buy with ordinary preparation rules so selling a supplied building
	# always refunds its exact cost. Only the spendable reserve is fixed.
	var tiers:Array=TIERS[n]
	if game.pact>=1 and VETERAN.has(n): tiers=VETERAN[n]
	if game.pact==2 and INFERNO.has(n): tiers=INFERNO[n]
	game.coins=100+5*n
	for i in FORMATIONS[n].size():
		var site:int=FORMATIONS[n][i]
		var kind:int=ICE_LINE[i] if n==8 else TOWERS[i]
		game.coins+=A.COST[kind]
		if not game.build(site,kind): return false
		for grade in range(2,tiers[i]+1):
			game.coins+=game.price(game.towers[site])
			var branch:=1 if kind in [0,5] else 0
			if not game.upgrade(site,branch if grade==3 else -1): return false
	game.station(FORMATIONS[n][0])
	game.ring(1 if n in [7,10,11] else 0)
	game.events.clear()
	return true
