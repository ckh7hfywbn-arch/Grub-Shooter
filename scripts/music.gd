class_name Music
extends Node
## Background music and ambience (res://music, made by tools/make_music.py).
## Picks the track from where the camera is and whether a fight is on, and
## crossfades between them:
##   woods (outside), combat (a Grub Grabber is fighting you), home (Ryder's
##   cabin), lab (under the shack), intro (the opening night).

const MUSIC_DB := -9.0
const AMB_DB := {"amb_woods": -15.0, "amb_home": -11.0, "amb_lab": -18.0}
const FADE := 1.6
const COMBAT_HOLD := 4.0

var main: Node
var _streams := {}
var _mus: Array[AudioStreamPlayer] = []
var _amb: Array[AudioStreamPlayer] = []
var _mus_i := 0
var _amb_i := 0
var _track := ""
var _amb_track := ""
var _combat_t := 0.0
var forced := ""     # set to a track name to override (e.g. title screen); "none" = silence
var forced_amb := "" # same for the ambience


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["woods", "home", "lab", "combat", "intro", "memory", "hunt", "amb_woods", "amb_home", "amb_lab"]:
		var p := "res://music/%s.ogg" % n
		if ResourceLoader.exists(p):
			var s := load(p) as AudioStreamOggVorbis
			if s:
				s.loop = true
				_streams[n] = s
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.volume_db = -80.0
		a.bus = AudioServer.get_bus_name(GameSettings.bus("Music"))
		add_child(a)
		_mus.append(a)
		var b := AudioStreamPlayer.new()
		b.volume_db = -80.0
		b.bus = AudioServer.get_bus_name(GameSettings.bus("SFX"))   # ambience follows the effects slider
		add_child(b)
		_amb.append(b)


func _process(dt: float) -> void:
	var want := forced
	var amb := "amb_woods"
	if want == "":
		var cam := get_viewport().get_camera_3d()
		var x := cam.global_position.x if cam else 0.0
		if x > 2500.0:
			want = "lab"
			amb = "amb_lab"
		elif x > 1500.0:
			want = "home"
			amb = "amb_home"
		elif x > 500.0:
			want = "intro"
		else:
			want = "woods"
			if _fighting():
				_combat_t = COMBAT_HOLD
			_combat_t -= dt
			if _combat_t > 0.0:
				want = "combat"
	if forced_amb != "":
		amb = forced_amb
	_switch(_mus, want, MUSIC_DB, true)
	_switch(_amb, amb, AMB_DB.get(amb, -15.0), false)


func _fighting() -> bool:
	if main == null or not ("raider" in main):
		return false
	var r = main.raider
	return r != null and is_instance_valid(r) and r.alive and r.visible and r.state == "fight"


func _switch(pair: Array[AudioStreamPlayer], name: String, db: float, is_music: bool) -> void:
	var cur := _track if is_music else _amb_track
	if name == cur:
		return
	if name == "none":
		# fade whatever is playing down to silence
		for a in pair:
			if a.playing:
				var tf := create_tween()
				tf.tween_property(a, "volume_db", -60.0, FADE * 0.8).set_trans(Tween.TRANS_SINE)
				tf.tween_callback(a.stop)
		if is_music:
			_track = name
		else:
			_amb_track = name
		return
	if not _streams.has(name):
		return
	var i := (_mus_i if is_music else _amb_i)
	var old := pair[i]
	i = 1 - i
	var nxt := pair[i]
	if OS.is_debug_build():
		print("AUDIO -> ", name)
	nxt.stream = _streams[name]
	nxt.volume_db = -40.0
	nxt.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nxt, "volume_db", db, FADE).set_trans(Tween.TRANS_SINE)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, FADE).set_trans(Tween.TRANS_SINE)
		tw.chain().tween_callback(old.stop)
	if is_music:
		_mus_i = i
		_track = name
	else:
		_amb_i = i
		_amb_track = name
