## Focused checks of combat invariants, roles, pacts and skills.
extends SceneTree
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
const W=preload("res://core/waves.gd")
var total:=0
var bad:=0

func verify(ok:bool,why:String):
	total+=1
	if not ok:
		bad+=1
		printerr("FAIL: ",why)

func _initialize():
	for i in A.COUNT:
		var b:=B.new(i)
		verify(not b.launch(),"cannot start without tower")
		verify(not b.build(-1,1) and not b.build(0,-1) and not b.build(0,6),"build bounds")
		verify(b.build(0,0) and not b.build(0,0),"one tower per pad")
		verify(b.coins==A.GOLD[i]-A.COST[0],"payment")
		verify(b.sell(0) and b.coins==A.GOLD[i],"prep refund")
		verify(not b.equip([0,1,2,2]) and not b.equip([0,1,2,10]),"legal loadout")
		for risk in 3:
			for rule in 4:
				var deck:Array=A.DECKS[A.recommend(i,rule,risk)][1]
				verify(b.equip(deck),"recommended deck")
				for wave in range(1,1+(15 if rule==2 else b.total)):
					var groups:=W.summary(b.trail,wave,rule,risk)
					for info in W.formation(b.trail,wave,rule,risk):
						groups[info.gate][info.kind][0]-=1
						if info.elite: groups[info.gate][info.kind][1]-=1
					for group in groups:
						for v in group.values():
							verify(v==[0,0],"forecast agrees with formation")
		verify(b.build(0,1) and b.launch() and not b.equip([1,2,3,4]),"cannot change live hand")
		var early:=b.spawn(0,1,0.,1.)
		var past:=b.spawn(0,1,b.trail.fork_dist+.3,1.)
		var air:=b.spawn(4,1,0.,1.)
		var boss:=b.spawn(7,1,0.,1.)
		var other:=b.spawn(0,2,0.,1.)
		verify(b.ring(0) and not b.ring(1),"one ring per wave")
		verify(early.lane==0 and past.lane==1 and air.lane==1 and boss.lane==1 and other.lane==2,"bell exemptions")
		var late:=b.spawn(2,1,0.,1.)
		verify(late.lane==0,"fresh units redirected")
		verify(not b.cast(2,Vector2(0,100)) and not b.cast(2,Vector2(NAN,0)),"reject invalid points")
		verify(b.mana==100. and b.cd[2]==0.,"invalid casts cost nothing")
	towers()
	spells()
	specials()
	print("Rule checks ",total,", failed ",bad)
	quit(int(bad>0))

func towers():
	for kind in A.TOWERS.size():
		for branch in 2:
			var b:=B.new(15,B.PRACTICE)
			verify(b.build(0,kind) and b.upgrade(0),"build and upgrade")
			verify(not b.upgrade(0) and b.upgrade(0,branch) and not b.upgrade(0,branch),"exclusive branch")
			verify(not b.forge(0),"only forge in endless")
			var close:=-1
			for j in b.trail.sites.size():
				if j>0 and b.place(j).distance_to(b.place(0))<A.LINK:
					close=j
					break
			var power:float=b.towers[0].power
			verify(close>=0 and b.build(close,(kind+1)%6),"nearby pad")
			verify(b.towers[0].linked and b.towers[close].linked and is_equal_approx(b.towers[0].power,power*1.15),"resonance")
			verify(b.station(close) and b.launch(),"captain starts free")
			b.towers[0].stun=3.
			verify(b.station(0) and not b.station(close) and is_zero_approx(b.towers[0].stun),"move dispels and cools")
			verify(b.sell(0) and b.captain==-1,"remove captain anchor")
			var wallet:=b.coins
			verify(b.build(0,0) and b.sell(0) and b.coins==wallet-A.COST[0]+int(.72*A.COST[0]),"live sale")
	var endless:=B.new(7,B.ENDLESS)
	endless.coins=3000
	endless.build(1,0)
	endless.upgrade(1)
	endless.upgrade(1,0)
	for i in 5: verify(endless.forge(1),"forge")
	verify(not endless.forge(1),"forge limit")

func spells():
	for id in 10:
		var b:=B.new(15,B.HEROIC)
		var deck:=[id,(id+1)%10,(id+2)%10,(id+3)%10]
		verify(b.equip(deck) and not b.cast(id,Vector2.ZERO),"cannot cast in preparation")
		b.build(1,0)
		b.launch()
		if id==2:
			verify(not b.cast(id,Vector2.ZERO) and b.mana==100.,"no empty lightning")
		var boss:=b.spawn(23,1,3.,36.)
		var creep:=b.spawn(2,1,4.,12.)
		b._warning(boss,"夜袭")
		verify(b.cast(id,boss.p),"valid spell")
		verify(b.casts==1 and b.mana==100.-b.mana_cost(id) and not b.cast(id,boss.p),"cost and cooldown")
		if id in [5,7]:
			verify(b.counters==0 and boss.windup>0,"global effects do not counter")
		else:
			verify(boss.windup==0. and boss.shield==0. and b.counters==1,"boss parry")
		match id:
			0: verify(b.shots.size()==1,"meteor flight")
			1: verify(creep.root>3. and creep.vulnerable>0.,"root")
			2: verify(creep.hp<creep.maxhp,"lightning chain")
			3,4,6,8: verify(b.zones.size()==1 and b.zones[0].kind==id,"zone creation")
			5: verify(b.shield==1,"full health barrier")
			7: verify(creep.dist<1. and b.time_warp>0.,"rewind")
			9: verify(b.zones.size()==3,"three mines")
		for frame in 25:
			b.tick()
		if id==0: verify(creep.hp<creep.maxhp,"meteor strike")
		if id==6: verify(creep.poison>0.,"poison fog")
		verify(b.mana<=100. and b.mana>=0.,"mana limits")

func specials():
	var b:=B.new(4)
	b.build(1,0)
	b.launch()
	var egg:=b.spawn(3,0,0.,1.)
	b._hurt(egg,500.,B.PURE)
	verify(b.mobs.size()==3,"spore splits on death")
	var bee:=b.spawn(12,0,1.,1.)
	b._hurt(bee,500.,B.MAGIC)
	verify(b.mobs.size()==5,"hive releases two")
	var armor:=b.spawn(2,1,1.,10.)
	b._hurt(armor,100.,B.PHYSICAL)
	verify(is_equal_approx(armor.maxhp-armor.hp,32.),"plated resists physical")
	b._venom(armor,.14,0)
	var hp:float=armor.hp
	b._hurt(armor,100.,B.PHYSICAL)
	verify(hp-armor.hp>89.,"corrosion strips plate")
	var healer:=b.spawn(5,1,1.,1.)
	healer.action="治疗"
	hp=armor.hp
	b._skill(healer)
	verify(hp==armor.hp,"poison stops healing")
	var v:=b.spawn(15,1,2.,1.)
	v.hidden=1.7
	b._venom(v,1.,-1)
	verify(v.hidden==0,"hidden revealed")
	var skater:=b.spawn(6,0,1.,4.)
	var shield:float=skater.shield
	b._hurt(skater,10.,B.STORM)
	verify(is_equal_approx(shield-skater.shield,20.),"storm damage to shields")
	b.shield=1
	b._leak(v)
	verify(b.health==b.maximum and b.shield==0,"safe leak")
	var big:=b.spawn(7,1,0.,1.)
	b.shield=3
	b._leak(big)
	verify(b.phase==B.LOSE and b.health==0,"boss cannot leak")
	for i in range(1,55):
		verify((W.boss_for(4,i,2)>=0)==(i%5==0),"endless bosses")
	var c:=B.new(0)
	c.build(0,0)
	c.launch()
	while not c.queue.is_empty(): c.tick()
	var coins:=c.coins
	var amount:=c.rush_gold()
	verify(c.can_rush() and c.launch() and c.coins==coins+amount and c.wave==2,"overlap waves")
	verify(c.next_gift() and not c.can_rush(),"cannot skip gift")
