## Paired test and control runs for each elemental interaction. Use real
## cooldowns, mana and cast timing. Spawn durable targets at the same point.
extends SceneTree
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
var failed:=0
var checks:=0

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",why)

func match_with(hand:Array) -> B:
	var b:=B.new(0,B.STORY,0,[0,0,0,0],hand,390)
	check(b.build(0,0) and b.launch(),"setup")
	return b

func chains(b:B,id:int) -> int:
	var count:=0
	for e in b.events:
		if e.type=="combo" and e.kind==id: count+=1
	return count

func _initialize():
	for i in A.SPELL.size():
		var id:int=A.FINISH[i]
		check(i==id or A.CHAINS[id][0]==i,"spell pair")
	for active in [false,true]:
		var n:=int(active)
		var b:=match_with([0,3,1,2])
		var p:=b.trail.point(0,2.62)
		var frog:=b.spawn(0,0,2.62,40.)
		if active: check(b.cast(3,p),"blizzard")
		b.tick()
		check(b.chain_available(0,p)==active and not b.chain_available(0,-p),"ice at target")
		# Offset the impact from the blizzard's own second damage tick.
		b.tick()
		check(b.cast(0,p),"meteor")
		for j in 9: b.tick()
		var hp:float=frog.hp
		b.tick()
		check(chains(b,0)==n and is_equal_approx(hp-frog.hp,118.*1.055*(1.52 if active else 1.)),"fire on ice")
		b=match_with([6,2,5,7])
		var swarm:=[]
		for i in 9: swarm.append(b.spawn(0,0,2.62,40.))
		if active: check(b.cast(6,p),"poison")
		b.tick()
		check(b.chain_available(2,p)==active,"poison available")
		hp=swarm[8].hp
		check(b.cast(2,p),"thunder")
		check(chains(b,2)==n and is_equal_approx(hp-swarm[8].hp,129.*1.055*(.3 if active else 0.)),"exactly one poison surge beyond six arcs")
		b=match_with([1,8,0,2])
		frog=b.spawn(0,0,2.62,40.)
		check(b.cast(8,p),"tree")
		check(b.chain_available(1,p) and not b.chain_available(1,-p),"tree radius")
		var edge:=p+Vector2.RIGHT*2.28
		check(b.cast(1,p if active else edge),"vines")
		hp=frog.hp
		b.tick()
		check(chains(b,1)==n and b.zones[0].tuned==active and b.chain_available(1,p)!=active,"do not double buff a tree")
		check(is_equal_approx(hp-frog.hp,30.*1.055*B.EXPOSE_DAMAGE*(1.25 if active else 1.)),"rooted stomp")
		b=match_with([4,9,5,0])
		check(b.cast(9,p),"mines")
		check(b.chain_available(4,p) and not b.chain_available(4,-p),"mine radius")
		if active: check(b.cast(4,p),"gust")
		var bat:=b.spawn(4,0,2.62,40.)
		hp=bat.hp
		b.tick()
		check(chains(b,4)==n and (hp-bat.hp>80.)==active,"aerial mine damage")
		var mines:=0
		for z in b.zones:
			if z.kind==9: mines+=1
		check(mines==3-n,"only the nearest mine discharges")
		b=match_with([5,7,0,2])
		check(not b.chain_available(5) and b.cast(7,p),"warp")
		if not active:
			for i in 85: b.tick()
		check(b.chain_available(5)==active,"echo window")
		var before:float=b.cd[7]
		check(b.cast(5,p),"prayer")
		check(chains(b,5)==n and b.shield==1,"normal prayer with or without echo")
		check(is_equal_approx(b.cd[5],A.CD[5]-6.*n) and is_equal_approx(b.cd[7],before-6.*n),"cooldown reduction")
	print("Spell chain checks ",checks,", failed ",failed)
	quit(int(failed>0))
