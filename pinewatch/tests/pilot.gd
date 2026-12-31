## Reproducible public-action driver. Never edits live resources or enemy stats.
extends RefCounted
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
const SETS=[
	[0,1,2,3,5,4,3,0,5,3,0,1,2],
	[3,2,5,4,0,3,3,5,4,3,1,5,0],
	[5,0,3,2,4,1,3,5,5,0,4,1,3],
	[3,0,3,5,2,3,4,3,5,0,3,5,3],
	[0,0,0,0,0,0,0,0,0,0,0,0,0],
	[1,1,1,1,1,1,1,1,1,1,1,1,1,1]]
const ORDER=[0,1,2,0,3,1,0,4,1,2,5,3,2,3,4,6,4,5,5,6,7,6,7,8,7,8,8,9,10,9,9,10,11,12,10,11,12,11,12]
var b:B
var layout:=[]
var pos:=0
var style:=0
var active:=true
var ticks:=0
var min_dist:=1.
var decision:=0
var guided:=0
var scarcity:=1.0

func setup(game:B,strategy:=0,use_spells:=true):
	b=game
	pos=0
	ticks=0
	decision=0
	min_dist=1.
	guided=0
	active=use_spells
	style=strategy
	layout=placement()

func placement() -> Array:
	# Reward long sightlines and spread subsequent shots across uncovered lanes.
	var t=b.trail
	var coverage:=[]
	var orders:=[]
	var totals:=[]
	var points:=[]
	for i in t.lanes.size():
		var samples:=[]
		for j in int(t.lengths[i]*3):
			samples.append(t.point(i,j/3.))
		points.append(samples)
		totals.append(1.)
	for p in t.sites:
		var row:=[]
		for i in t.lanes.size():
			var score:=0.
			for k in points[i].size():
				if p.distance_to(points[i][k])<3.38:
					score+=0.31+0.07*k/points[i].size()
			row.append(score)
		coverage.append(row)
	for j in t.sites.size():
		var best:=-INF
		var index:=-1
		for site in t.sites.size():
			if site in orders: continue
			var score:=0.
			for i in totals.size():
				var weight:=0.60 if i<2 else 1.
				score+=coverage[site][i]*weight/sqrt(totals[i])
			if not orders.is_empty() and b.place(site).distance_to(b.place(orders[0]))<A.LINK:
				score+=0.6 if j==1 else 0.08
			if score>best:
				best=score
				index=site
		for i in totals.size():
			totals[i]+=coverage[index][i]
		orders.append(index)
	guided=0 if coverage[orders[0]][0]+t.lengths[0]*0.3>=coverage[orders[0]][1]+t.lengths[1]*0.3 else 1
	return orders

func shop():
	while pos<ORDER.size():
		var slot:int=ORDER[pos]
		if slot>=layout.size():
			pos+=1
			continue
		var site:int=layout[slot]
		if not b.towers.has(site):
			if not b.build(site,SETS[style][slot]): return
		else:
			var t:Dictionary=b.towers[site]
			var branch:int=[1,0,0,0,0,1 if slot>1 else 0][t.kind] if style!=2 else [0,1,1,1,1,0][t.kind]
			if not b.upgrade(site,branch if t.tier==2 else -1): return
		pos+=1
	if b.mode==B.ENDLESS:
		for grade in 5:
			for s in layout:
				if b.towers.has(s) and b.towers[s].forge==grade:
					if not b.forge(s): return

func prepare():
	shop()
	if active:
		if b.captain<0: b.station(layout[0])
		if b.bell!=guided: b.ring(guided)

func bless():
	for p in [7,0,1,2,6,10,8,15,3,4,5,11,9,12,13,14]:
		if p in b.offers:
			b.pick(p)
			return

func react():
	if not active or b.mobs.is_empty(): return
	var leader:=b.lead_boss()
	if not leader.is_empty() and leader.windup>0:
		for spell in [1,2,9,8,0,3,4,6]:
			if b.ready_spell(spell) and b.cast(spell,leader.p): return
	if not leader.is_empty() and leader.skill<2.6 and b.mana<66: return
	var front:Dictionary=b.mobs.values()[0]
	var pack:Dictionary=front
	var count:=0
	for e in b.mobs.values():
		if e.left<front.left: front=e
		var density:=0
		for other in b.mobs.values():
			if e.p.distance_squared_to(other.p)<3.3: density+=1
		if density>count:
			pack=e
			count=density
	var gap:float=front.left/b.trail.lengths[front.lane]
	min_dist=minf(min_dist,gap)
	if gap<0.45 and b.move_cd<=0:
		for site in b.towers:
			if site!=b.captain and b.place(site).distance_to(front.p)<2.63:
				b.station(site)
				break
	if b.health<b.maximum-1 and b.ready_spell(5): b.cast(5,front.p)
	if gap<0.33:
		for id in [7,1,8,2,0,3,4,6,9]:
			if b.ready_spell(id) and b.cast(id,front.p): return
	if gap<0.59 or count>=5 or (front.boss and gap<0.83):
		for id in [3,0,6,2,8,1,4,9]:
			if b.ready_spell(id) and b.cast(id,pack.p if count>2 else front.p): return

func advance(preserve_result:=false):
	ticks+=1
	if b.phase==B.GIFT:
		bless()
	if b.phase==B.PREP:
		prepare()
		b.launch()
	if b.phase==B.LIVE:
		if ticks%40==0 and active: shop()
		if ticks%12==0: react()
		b.tick()
	if not preserve_result or b.phase not in [B.LOSE,B.WIN]: b.events.clear()

func run(stop_before:=0):
	while (b.live() or b.phase==B.GIFT) and ticks<32000:
		if b.phase==B.GIFT and b.wave+1==stop_before: bless()
		if b.phase==B.PREP and b.wave+1==stop_before:
			prepare()
			b.events.clear()
			break
		advance()
	return [b.stars(),b.completed,b.health,int(100*min_dist),b.kills,int(b.elapsed),b.casts,b.coins]

static func upgrades(stage:int,rule:int) -> Array:
	if rule!=0: return [4,4,4,4]
	return [mini(4,stage/3),mini(4,stage/3),mini(3,stage/4),mini(3,stage/5)]
