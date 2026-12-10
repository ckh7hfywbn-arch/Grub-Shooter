class_name Sfx
extends Node
## Plays the game's sounds. Every sound lives in res://sfx and was made from
## scratch for Grub Shooter (see tools/make_sfx.py).
##   play("launch")                  -> flat, plays in your ears
##   play_at("shatter", position)    -> 3D, comes from a spot in the world
##   guppy("happy")                  -> one of Guppy's voice lines

const NAMES := [
	"launch", "hatch", "shatter", "shatter_big", "burst", "lockin",
	"raider_hit", "raider_down", "rock_launch", "rock_impact", "player_hurt",
	"power_ready", "alert", "victory", "ui_tick", "charge", "muzzle", "obsidian",
	"guppy_launch_0", "guppy_launch_1", "guppy_launch_2", "guppy_happy_0", "guppy_happy_1",
	"guppy_hurt", "guppy_lockin", "guppy_power", "guppy_cheer",
	"step_grass_0", "step_grass_1", "step_grass_2", "step_grass_3",
	"step_wood_0", "step_wood_1", "step_wood_2", "step_wood_3",
	"step_stone_0", "step_stone_1", "step_stone_2", "step_stone_3",
	"mask_breath", "clip_chirp", "memory_flash", "lamp_on", "guppy_alarm",
	"metal_clank", "cage_slam", "wild_squeak", "radio", "windup", "ko_impact", "branch_snap",
	"ui_hover", "ui_confirm", "ui_back", "ui_open", "ui_close", "ui_tab", "ui_error", "ui_reward",
]

var _streams := {}
var _flat: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _voice: AudioStreamPlayer
var _flat_i := 0
var _spatial_i := 0
var _voice_ready_at := 0


func _ready() -> void:
	for n in NAMES:
		var path := "res://sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	var sfx_bus := AudioServer.get_bus_name(GameSettings.bus("SFX"))
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus
		add_child(p)
		_flat.append(p)
	for i in 12:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 6.0
		p3.max_distance = 70.0
		p3.attenuation_filter_cutoff_hz = 9000.0
		p3.bus = sfx_bus
		add_child(p3)
		_spatial.append(p3)
	# Guppy gets his own channel so he never talks over himself
	_voice = AudioStreamPlayer.new()
	_voice.bus = sfx_bus
	add_child(_voice)


func play(n: String, vol_db: float = 0.0, pitch_var: float = 0.06) -> void:
	if not _streams.has(n):
		return
	var p := _flat[_flat_i]
	_flat_i = (_flat_i + 1) % _flat.size()
	p.stream = _streams[n]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func play_at(n: String, pos: Vector3, vol_db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not _streams.has(n):
		return
	var p := _spatial[_spatial_i]
	_spatial_i = (_spatial_i + 1) % _spatial.size()
	p.stream = _streams[n]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	if not p.is_inside_tree():
		return
	p.global_position = pos
	p.play()


## kind: launch, happy, hurt, lockin, power, cheer.
## Returns true if he actually said something (he has a short cooldown).
func guppy(kind: String, force: bool = false, vol_db: float = -2.0) -> bool:
	var now := Time.get_ticks_msec()
	if not force and now < _voice_ready_at:
		return false
	var options: Array[String] = []
	for n: String in _streams.keys():
		if n == "guppy_" + kind or n.begins_with("guppy_%s_" % kind):
			options.append(n)
	if options.is_empty():
		return false
	_voice.stream = _streams[options.pick_random()]
	_voice.volume_db = vol_db
	_voice.pitch_scale = 1.0 + randf_range(-0.07, 0.07)
	_voice.play()
	_voice_ready_at = now + int(_voice.stream.get_length() * 1000.0) + 250
	return true


static func buzz(ms: int) -> void:
	## Little phone vibration for hits and shots.
	if OS.get_name() in ["iOS", "Android"]:
		Input.vibrate_handheld(ms)
