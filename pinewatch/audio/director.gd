## Independent music and polyphonic effect channels with per-cue rate limiting.
extends Node
const SHOOT=["bolt","cannon","chill","","poison","","","bolt"]
const SPELL=["wind","wood","zap","chill","wind","heal","poison","rewind","jump","build"]
const TRACKS=["home","patrol","siege"]
var rng:=RandomNumberGenerator.new()
var songs:={}
var effects:={}
var players:=[]
var decks:=[]
var fade:=[0.,0.]
var next:=0
var music:=""
var options:Dictionary
var time:=0.
var muted:=false
var soft:=false
var waits:={}

func setup(settings:Dictionary):
	rng.randomize()
	options=settings
	for song in TRACKS:
		var stream:=load("res://audio/"+song+".ogg") as AudioStreamOggVorbis
		if stream:
			stream.loop=true
			songs[song]=stream
	for id in ["click","okay","coins","clear","bell","gift","win","lose","boss","heal","counter","go","build","chill","deny","pop","bolt","poison","laser","wood","cannon","zap","jump","leak","wind","boom","rewind"]:
		effects[id]=load("res://audio/"+id+".wav")
	for i in 16:
		var player:=AudioStreamPlayer.new()
		add_child(player)
		if i<2:
			decks.append(player)
			player.volume_db=-74.
		else: players.append(player)

func song(id:String):
	if music==id: return
	music=id
	if id=="" or not songs.has(id): return
	next=1-next
	var deck:AudioStreamPlayer=decks[next]
	deck.stream=songs[id]
	deck.volume_db=-80.
	fade[next]=0.
	if options.music: deck.play()

func update(delta:float):
	time+=delta
	for i in 2:
		var deck:AudioStreamPlayer=decks[i]
		if muted:
			deck.stream_paused=true
			continue
		deck.stream_paused=false
		var want:=next==i and music!="" and bool(options.music)
		if want and not deck.playing: deck.play()
		fade[i]=move_toward(fade[i],(.48 if soft else 1.) if want else 0.,delta*1.18)
		deck.volume_db=linear_to_db(maxf(.0001,fade[i]))-14.
		if fade[i]<=0 and deck.playing: deck.stop()

func suspend(on:bool):
	muted=on
	for deck in decks: deck.stream_paused=on
	if on:
		for p in players: p.stop()

# Explicitly detach streams on shutdown. AudioServer may still be mixing
# the previous buffer after a fast exit or the end of a test.
func stop_all():
	muted=true
	for voice in decks+players:
		voice.stop()
		voice.stream=null

func vibration(duration:=21):
	if not muted and options.vibrate and OS.get_name()=="Android":
		Input.vibrate_handheld(duration,.42)

func play(id:String,db:=-11.,space:=.045,varied:=false):
	if muted or not options.effects or not effects.has(id) or time<waits.get(id,-1.): return
	waits[id]=time+space
	var low:=db< -15.
	var start:=3 if low else 0
	var end:=players.size() if low else 3
	var choice:=start
	var oldest:=0.
	for i in range(start,end):
		if not players[i].playing:
			choice=i
			break
		var d:float=players[i].get_playback_position()
		if d>oldest:
			choice=i
			oldest=d
	if players[choice].playing and low and oldest<.07: return
	var output:AudioStreamPlayer=players[choice]
	output.volume_db=db
	output.stream=effects[id]
	output.pitch_scale=rng.randf_range(.9,1.13) if varied else 1.
	output.play()

func event(e:Dictionary):
	match e.type:
		"shoot": play(SHOOT[e.kind],-23. if e.kind!=1 else -18.,.135,true)
		"arc":
			if not e.spell: play("zap",-23.,.165,true)
		"laser": play("laser",-27.,.38,true)
		"blast":
			if e.kind!=1:
				play("boom",-10.,.19,true)
				vibration(34)
			else: play("boom",-20.,.17,true)
		"pop":
			if e.boss: play("gift",-9.)
			else: play("pop",-23.,.11,true)
		"build": play("build")
		"sell","rush": play("coins")
		"rally": play("jump")
		"bell": play("bell",-14.)
		"wave": play("go",-13.)
		"spell": play(SPELL[e.id],-11.,.035)
		"combo": play("okay",-16.,.2,true)
		"stomp": play("wood",-16.,.178,true)
		"boss": play("boss",-8.)
		"bless","clear": play("clear",-13.)
		"leak":
			play("leak",-10.)
			vibration(57)
		"counter":
			play("counter",-7.)
			vibration(38)
		"win","lose":
			play(e.type,-8.)
			vibration(63)
		"warning":
			if e.boss: play("boss",-13.)
